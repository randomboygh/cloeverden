extends SceneTree
## Light players for the server's nightly run (tools/long_server.py; docs/testing/CI_PIPELINE.md, «The nightly run»): many of
## them in this one process, each over a socket of its own as a game's (src/client/net/socket.gd), with no picture and no
## copy of the world but the land under its feet. The bots of a playtest are whole games (src/client/input/pilot/bot.gd), and
## sixteen of those would take the machine from the server they are to load.
##
## Each is put down at a camp of its own (CAMPS_APART), so that everyone's land is the server's to make and keep, and lives
## there by laps of `--lap` seconds, all the same: round a square of land in WALK seconds of it, then at the camp, where it lights a
## fire and puts it out, sets up a sign, writes on it and takes it back, swings its axe, talks and waves, leaving nothing.
## The bots begin their laps one after another, so that at any moment as many of them walk, and the end of a lap finds
## everyone where the last one did. They walk through everything (Cheats «noclip»): a way round each cliff and lake would
## take another time each night. Nothing hurts them, and no storm breaks the trees at their camps.
##
##     godot --headless --path . --script res://tools/server_bots.gd -- --url ws://127.0.0.1:7777 --stages 4:1,8:5,16:1 [--lap 360]
##
## `--stages`: so many players for so many laps, one after another; those of a stage before stay. The server lets everyone
## cheat (Config.cheats = "all") and has room for them. Lines for the caller begin with BOTS: «stage <players>» once they
## are all at their camps, «{…}» each TELL seconds (`_tell`), «failed: …» when one could not come in or was put out (the
## exit code is 1 then) and «done» at the end.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const Socket := preload("res://src/client/net/socket.gd")
const ServerTime := preload("res://src/client/net/server_time.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Brain := preload("res://src/shared/game/player/bot_brain.gd")

const CELL := WorldData.CELL
## Cells between two camps: a lap's square and the land the server keeps round a player (Session.DROP) on both sides fit in.
const CAMPS_APART := 640
## Camps in a row of their grid.
const CAMPS_ROW := 4
## Seconds a lap's square is walked in, but half of the lap at most: each side is 240 cells, past the land the server keeps
## round the camp (Session.DROP), so that it is made anew every lap.
const WALK := 120.0
## Seconds between two of a bot's INPUT: a phone's frames.
const INPUT_EVERY := 1.0 / 30.0
## Half of the screen it says it has, world units: a phone's held sideways.
const SCREEN := Vector2(18.0, 9.0)
## Seconds between two things done at the camp, and between two lines told.
const ACT_EVERY := 3.0
const TELL := 10.0
## The longest waits, seconds: for the welcome, and for the land of the camp after it.
const JOIN_MOST := 30.0
const LAND_MOST := 60.0
const FPS := 60
## The switches each bot asks for (src/server/cheats.gd).
const SWITCHES := {"noclip": true, "hunger": false, "thirst": false, "illnesses": false, "fatigue": false, "cold": false,
	"falls": false, "harm": false, "wind": 0.3, "free_items": true}


## One player.
class Bot extends RefCounted:
	var socket := Socket.new()
	var time := ServerTime.new()
	var number := 0
	var welcomed := false
	var refusal := ""
	## Chunks as they came (Protocol.CHUNK), unpacked only once it steps on them.
	var chunks := {}
	var world := WorldData.new(48)
	var body := Body.new()
	var at := Vector3.ZERO
	var camp := Vector3.ZERO
	## At its camp, its laps begun `began` (seconds) ago less its own turn.
	var living := false
	var facing := Vector2i(0, 1)
	var hand := ""
	var moving := false
	## The things it set down, by item: their cells, null till the server tells of one.
	var put := {}
	var walked := 0.0
	var acts := 0
	## Things done that the server refused; places it put the bot back at; seconds it stood before land not come yet.
	var refused := 0
	var put_back := 0
	var waited := 0.0
	var _input_in := 0.0
	var _act_in := 0.0
	var _act := 0

	func _init(n: int, url: String) -> void:
		number = n
		body.world = world
		body.noclip = true
		socket.net.event.connect(_on_event)
		socket.open(url)

	func join() -> void:
		socket.hello(Seal.make_key(), "Bot %d" % number).then(_on_welcome)

	func _on_welcome(v: Variant) -> void:
		if not v is Dictionary or v.get("ok") != true:
			refusal = "not let in: %s" % [v]
			return
		if Array(v.materials) != Array(Mat.IDS):
			refusal = "the server numbers its materials in another way"
			return
		welcomed = true
		socket.watch()
		at = v.at
		var place := Vector2i(number % CAMPS_ROW, number / CAMPS_ROW)
		camp = v.spawn + Vector3(place.x - (CAMPS_ROW - 1) * 0.5, 0.0, place.y - (CAMPS_ROW - 1) * 0.5) * CAMPS_APART * CELL
		socket.net.request(Protocol.CHEATS, [SWITCHES.merged({"at": camp})])
		for item: String in [Items.with_prop("sign"), Items.with_prop("campfire"), Items.with_tool("axe")]:
			for r: Dictionary in Crafting.RECIPES:
				if r.makes == item:
					_ask(Protocol.CRAFT_FREE, [r.id])
					break

	func _on_event(kind: String, args: Variant) -> void:
		match kind:
			Protocol.CHUNK:
				world.remove_chunk(args[0])
				chunks[args[0]] = args
			Protocol.FORGET:
				world.remove_chunk(args[0])
				chunks.erase(args[0])
			Protocol.TELEPORT:
				if living:
					put_back += 1
				at = args[0]
			Protocol.PROP:
				var c: Array = args[0].cell
				if put.has(args[0].item) and put[args[0].item] == null and Vector2(c[0], c[2]).distance_to(Vector2(at.x, at.z) / CELL) < 4.0:
					put[args[0].item] = Vector3i(c[0], c[1], c[2])

	## The land round `p` (world units) unpacked; false while the server has not sent it.
	func land(p: Vector3) -> bool:
		for dz in [-1, 1]:
			for dx in [-1, 1]:
				var key := WorldData.chunk_key(floori(p.x / CELL) + dx, floori(p.z / CELL) + dz)
				if world.has_chunk(key):
					continue
				if not chunks.has(key):
					return false
				var c: Array = chunks[key]
				world.unpack_chunk(bytes_to_var(c[2].decompress(c[1], FileAccess.COMPRESSION_ZSTD)))
		return true

	## Lives `delta` seconds, `into` seconds into a lap of `lap`.
	func live(delta: float, into: float, lap: float) -> void:
		var walk := minf(WALK, lap * 0.5)
		var way := Vector2.ZERO
		if into < walk:
			way = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][int(into / walk * 4.0)]
		elif Vector2(at.x - camp.x, at.z - camp.z).length() > CELL:
			# What the walk fell short of (land that came late).
			way = Vector2(camp.x - at.x, camp.z - at.z).normalized()
		moving = way != Vector2.ZERO
		if moving:
			if land(at + Vector3(way.x, 0.0, way.y) * CELL):
				facing = Vector2i(roundi(way.x), roundi(way.y))
				body.move_input = way
				var was := at
				at = body.step(at, delta, false)
				walked += Vector2(at.x - was.x, at.z - was.z).length() / CELL
			else:
				waited += delta
		else:
			_act_in -= delta
			if _act_in <= 0.0:
				_act_in = ACT_EVERY
				_do()
		_input_in -= delta
		if _input_in <= 0.0:
			_input_in = maxf(0.0, _input_in + INPUT_EVERY)
			tell_input()

	func tell_input() -> void:
		socket.net.send(Protocol.INPUT, [at, Vector3i((at / CELL).floor()), facing, [hand, ""], 0, 0, moving, false, false, false,
			Vector3.INF, Vector2(1.0, 0.0), SCREEN, true, "", 0.0, 0, Vector3.INF, 1.0])

	## The next thing done at the camp, in turn.
	func _do() -> void:
		var sign := Items.with_prop("sign")
		var fire := Items.with_prop("campfire")
		_act = (_act + 1) % 10
		acts += 1
		match _act:
			0:
				_ask(Protocol.CHAT, [Brain.LINES[number % Brain.LINES.size()]])
			1:
				_set_down(fire)
			2, 3, 4:
				hand = Items.with_tool("axe")
				tell_input()
				_ask(Protocol.FRONT, [world.size_y])
			5:
				# A campfire is not carried off: what is over with it is destroyed.
				_with(fire, func(cell: Vector3i) -> void: _ask(Protocol.PROP_FIRE, [cell, false]))
				_with(fire, func(cell: Vector3i) -> void: _ask(Protocol.PROP_DESTROY, [cell]))
				put.erase(fire)
			6:
				_set_down(sign)
			7:
				_with(sign, func(cell: Vector3i) -> void: _ask(Protocol.SIGN_WRITE, [cell, Brain.SIGN_LINES[0]]))
			8:
				_with(sign, func(cell: Vector3i) -> void: _ask(Protocol.PROP_TAKE, [cell]))
				put.erase(sign)
			9:
				_ask(Protocol.GESTURE, ["wave"])

	func _ask(kind: String, args: Array) -> void:
		socket.net.request(kind, args).then(func(v: Variant) -> void:
			if v == null or v is bool and not v:
				refused += 1)

	func _set_down(item: String) -> void:
		put[item] = null
		_ask(Protocol.PROP_PUT, [item, -1, world.size_y])

	func _with(item: String, then: Callable) -> void:
		if put.get(item) != null:
			then.call(put[item])


var _url := ""
var _lap := 360.0
var _stages: Array = []
var _bots: Array[Bot] = []
## When the laps began (seconds), INF before.
var _began := INF
var _last := 0.0
var _tell_in := TELL


func _initialize() -> void:
	Engine.max_fps = FPS
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		match args[i]:
			"--url":
				_url = args[i + 1]
			"--lap":
				_lap = float(args[i + 1])
			"--stages":
				for s in args[i + 1].split(","):
					_stages.append([int(s.get_slice(":", 0)), int(s.get_slice(":", 1))])
	Mods.activate(Mods.resolve(Mods.all()).order)
	_play()


static func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _play() -> void:
	_last = _now()
	for stage: Array in _stages:
		while _bots.size() < stage[0]:
			if not await _come_in(Bot.new(_bots.size(), _url)):
				return
		if _began == INF:
			_began = _now()
		print("BOTS stage %d" % stage[0])
		var end: float = _now() + stage[1] * _lap
		while _now() < end:
			if not await _frame():
				return
	for b in _bots:
		b.socket.leave()
	print("BOTS done")
	for i in FPS:
		await _frame(true)
	quit(0)


## Lets `b` in and has it at its camp, the others living on; false when it could not.
func _come_in(b: Bot) -> bool:
	_bots.append(b)
	b.join()
	var till := _now() + JOIN_MOST
	while not b.welcomed:
		if not await _frame():
			return false
		if b.refusal != "" or _now() > till:
			return _fail(b, b.refusal if b.refusal != "" else "no welcome in %d s" % JOIN_MOST)
	till = _now() + LAND_MOST
	while b.at.distance_to(b.camp) > CELL or not b.land(b.at):
		if not await _frame():
			return false
		if _now() > till:
			return _fail(b, "no land at the camp in %d s" % LAND_MOST)
	# Down onto the ground there, or up out of it, as the server's own body of it went.
	for i in FPS:
		b.at = b.body.step(b.at, 1.0 / FPS, false)
	b.living = true
	return true


func _fail(b: Bot, why: String) -> bool:
	print("BOTS failed: bot %d: %s" % [b.number, why])
	quit(1)
	return false


## A frame of every bot; false when one was put out (not once they are `leaving`).
func _frame(leaving := false) -> bool:
	await process_frame
	var now := _now()
	var delta := minf(now - _last, 0.1)
	_last = now
	for b in _bots:
		b.socket.poll()
		if leaving:
			continue
		if b.socket.ended:
			return _fail(b, "the connection was lost (%d %s)" % [b.socket.close_code, b.socket.close_reason])
		if b.living:
			b.time.update(b.socket.net)
			var into := fposmod((now - _began if _began < INF else 0.0) + _lap * b.number * 0.381966, _lap)
			b.live(delta, into, _lap)
	_tell_in -= delta
	if _tell_in <= 0.0:
		_tell_in = TELL
		_tell()
	return true


func _tell() -> void:
	var pings := _bots.filter(func(b: Bot) -> bool: return b.time.known()).map(func(b: Bot) -> int: return roundi(b.time.ping() * 1000.0))
	var sum := func(field: String) -> float: return _bots.reduce(func(n: float, b: Bot) -> float: return n + b.get(field), 0.0)
	print("BOTS ", JSON.stringify({"players": _bots.size(), "pings": pings, "walking": _bots.filter(func(b: Bot) -> bool: return b.moving).size(),
		"walked": roundi(sum.call("walked")), "waited": snappedf(sum.call("waited"), 0.1), "acts": sum.call("acts"), "refused": sum.call("refused"),
		"put_back": sum.call("put_back"), "chunks": _bots.reduce(func(n: int, b: Bot) -> int: return n + b.chunks.size(), 0),
		"fps": Engine.get_frames_per_second()}))
