extends "res://tests/scene_case.gd"
## The server over the network (plan/architecture/server.md, С3): the headless server's
## scene in this process, listening on a port of its own, and bots that come in over
## WebSockets with the client's socket: hello and the welcome, the refusals (the
## version, the password, a full server, no hello), the events of joining, a request
## answered after its events, a connection lost and the character waiting for the key
## to come back, a goodbye, the host's commands (who, say, kick, stop); then the game
## itself joins (Main over a socket): the world comes from the server as chunks, the
## cells dug by anyone change in its copy, the things dropped come with their list;
## then the server is started again over the world it saved (С4).
## Run: godot --headless --path . --script res://tests/server_test.gd

const Looks := preload("res://src/shared/content/looks.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const Socket := preload("res://src/client/net/socket.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const Tunnel := preload("res://src/server/tunnel.gd")
const TunnelFetch := preload("res://src/server/tunnel_fetch.gd")
const SharePage := preload("res://src/client/ui/server/share_page.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const Config := preload("res://src/server/config.gd")
const Server := preload("res://src/server/server.gd")
const OthersScript := preload("res://src/client/view/figures/others.gd")
const Footfalls := preload("res://src/client/world/footfalls.gd")
const LandingMark := preload("res://src/client/world/landing_mark.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const TestMod := preload("res://src/server/test_mod.gd")
const ModCache := preload("res://src/client/net/mod_cache.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const MainScript := preload("res://src/client/main.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")
const ServerAsker := preload("res://src/client/net/server_asker.gd")
const ServerCard := preload("res://src/client/ui/server/server_card.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const OwnMods := preload("res://src/shared/content/own_mods.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const LinkMark := preload("res://src/client/ui/hud/link_mark.gd")
const HostScreen := preload("res://src/client/ui/server/host_screen.gd")
const LeaveServer := preload("res://src/client/ui/server/leave_server.gd")
const ApartServer := preload("res://src/client/net/apart_server.gd")
const ServerNote := preload("res://src/shared/world/server_note.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")

const ROOT := "user://test_saves/server"
## The land of the test's world: round its start the ground is level, and the players here walk straight on at one height.
const LEVEL_LAND := WorldOptions.DEFAULT_SETTINGS
const PORT := 7791
## The port the saved world is opened at again: another address, as a tunnel's is at each start.
const MOVED := PORT + 2
## The port of the server a game makes of its own world. The unit tests, which play beside this one, open 7795 to 7799.
const HOME := PORT - 1
const PASSWORD := "пароль"
## Seconds to wait for a reply or an event.
const WAIT := 15.0

var server: Node
## The sockets polled every frame.
var sockets: Array = []
## _apart_falls is over.
var fallen := false


## A player over a socket: what the server sent it, their device's key pair and who it makes them to servers
## (Account.key).
class Bot extends RefCounted:
	var socket
	var name := ""
	var device: CryptoKey
	var key := ""
	var events: Array = []
	var welcome: Dictionary = {}
	var reply

	func _init(s, n: String) -> void:
		socket = s
		name = n
		socket.net.event.connect(_on_event)

	func _on_event(kind: String, args: Variant) -> void:
		events.append([kind, args])

	func kinds() -> Array:
		return events.map(func(e: Array) -> String: return e[0])

	func of(kind: String) -> Array:
		return events.filter(func(e: Array) -> bool: return e[0] == kind)


func _initialize() -> void:
	_test_settings()
	Config.file = "user://test_server.cfg"
	ModCache.dir = "user://test_saves/mod_cache"
	WorldStore.erase_dir(ModCache.dir)
	PlayerKey.path = "user://test_player.key"
	ServerList.path = "user://test_servers.cfg"
	for file: String in [PlayerKey.path, PlayerCode.path(), ServerList.path]:
		DirAccess.remove_absolute(file)
	_run()


## Polls the sockets each frame until `cond` holds or `timeout` seconds pass.
func _until(cond: Callable, timeout := WAIT) -> bool:
	var t0 := Time.get_ticks_msec()
	while true:
		for s in sockets:
			s.poll()
		if cond.call():
			return true
		if Time.get_ticks_msec() - t0 > timeout * 1000.0:
			return false
		await process_frame
	return false


## A player comes in from `device` (a new one when null) with the `old` keys servers gave them.
func _bot(name: String, device: CryptoKey = null, password := PASSWORD, port := PORT, looks := {}, old: Array[String] = []) -> Bot:
	var s = Socket.new()
	sockets.append(s)
	var b := Bot.new(s, name)
	b.device = device if device != null else Seal.make_key()
	b.key = Server.KEPT + CharacterCode.name_of(CharacterCode.public_of(CharacterCode.key_of(CharacterCode.of_device(b.device))))
	s.open("ws://127.0.0.1:%d" % port)
	b.reply = s.hello(b.device, name, password, "", looks, old)
	return b


func _input_at(b: Bot, at: Vector3, hands := ["", ""], work := ["", 0.0, 0, Vector3.INF], way := Vector2i(0, 1), ground := true) -> void:
	var cell := Vector3i((at / WorldData.CELL).floor())
	var input: Array = [at, cell, way, hands, 0, 0, false, false, false, false,
		Vector3.INF, Vector2(1.0, 0.0), Vector2(12.0, 8.0), ground, work[0], work[1], work[2], work[3], 1.0]
	assert(input.size() == Protocol.INPUT_SIZE, "the bots' INPUT follows Protocol.INPUT")
	b.socket.net.send(Protocol.INPUT, input)


## Боря walks to `to` and is seen there, at six cells a second: the server has a body of its own go after what he tells, at a
## body's pace, and refuses a place too far ahead of it (Player._take_claim).
func _walks(to: Vector3) -> void:
	var who = server.session.players[1]
	for i in 200:
		_input_at(borya, who.position.move_toward(to, 0.3 * WorldData.CELL))
		await _wait(0.05)
		if main.others.people[2].figure.position.distance_to(to) < 0.5 * WorldData.CELL:
			return
	_check(false, "Боря walks to %s: he is at %s" % [to, who.position])


## Polls the sockets for `seconds`.
func _wait(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seconds * 1000.0:
		for s in sockets:
			s.poll()
		await process_frame


## Polls the sockets for `n` frames.
func _frames(n: int) -> void:
	for i in n:
		for s in sockets:
			s.poll()
		await process_frame


## What the parts of _run() share, set as they run.
var net
var anya: Bot
var w: Dictionary
var borya: Bot
var ground: Vector3i
var order: Array
var back: Bot
var main: Node
## The chest Боря set down in the game's sight, and the piece of the map it is on (_run_map_kept).
var their_chest := Vector3i.ZERO
var their_chunk := Vector2i.ZERO


func _run() -> void:
	_run_clean()
	await _run_ready()
	_run_missing_bundle()
	await _run_hello()
	await _run_refusals()
	await _run_request()
	await _run_late_events()
	await _run_rejoin()
	await _run_rejoin_copy()
	await _run_snowball()
	# Beside the parts after it, till `fallen`: it only waits for processes to start.
	_apart_falls()
	await _run_slow_and_silent()
	await _run_game_joins()
	await _run_game_cheats()
	await _run_fights_tab()
	await _run_load_page()
	await _run_link_mark()
	await _run_owner_tab()
	await _run_map_kept()
	await _run_game_leaves()
	await _run_goodbye()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	net = null
	anya = null
	borya = null
	back = null
	main = null


func _run_clean() -> void:
	WorldStore.root = ROOT
	# Every world of an earlier run goes, whatever its folder is called.
	WorldStore.erase_dir(ROOT)
	WorldStore.erase_dir(ROOT + "_maps")
	server = load("res://scenes/server.tscn").instantiate()
	server.config.port = PORT
	server.config.max_players = 2
	server.config.password = PASSWORD
	server.config.console = false
	server.config.seed_value = 5
	server.config.settings = LEVEL_LAND.duplicate()
	server.config.world = ""
	server.quit_on_stop = false
	server.config.autosave = 2.0
	root.add_child(server)


func _run_ready() -> void:
	# The scene is readied with the first frame.
	await _until(func() -> bool: return server.server != null)
	net = server.server
	# Every player of the test is kept at once (a newcomer's record waits otherwise: keeps).
	net.newcomer_kept = 0.0
	_check(net != null and net.listening and server.session != null and server.runner.playing and not server.had_save,
		"the server opens a new world, makes the ground round the spawn and listens")
	_check(server.session.players.is_empty() and server.session.wildlife.animals.is_empty(),
		"nobody is in the world yet, and no animals: they come with the first player")
	_check(FileAccess.file_exists(server.store.dir.path_join(RunMark.FILE)) and server.run_mark.found.is_empty(),
		"the run is marked as going in the world's folder; a new world has no run before it cut short")


func _run_missing_bundle() -> void:
	# A world whose bundle is gone is not opened (audit DATA-3): the server names it and
	# leaves the save alone; nor does it move to such a world.
	var gone_dir := ROOT + "/gone"
	WorldStore.write_json_at(gone_dir + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 9.0,
		"mods": server.mods + ["gone/away"]})
	var gone_text := FileAccess.get_file_as_string(gone_dir + "/" + WorldStore.WORLD)
	var refused = load("res://scenes/server.tscn").instantiate()
	refused.hosted = true
	refused.config.world = gone_dir
	_check(not refused.start() and "gone/away" in refused.failed and refused.session == null,
		"a world whose bundle is gone is not opened, the bundle named: %s" % refused.failed)
	refused.free()
	_check(not server.renew(0, "gone") and server.server.listening, "the server does not move to a world whose bundle is gone")
	_check(FileAccess.get_file_as_string(gone_dir + "/" + WorldStore.WORLD) == gone_text, "its save is left as it was")


func _run_hello() -> void:
	# Hello and the welcome; the events of joining follow it.
	anya = _bot("Аня")
	_check(await _until(func() -> bool: return anya.reply.done), "the hello is answered over the socket")
	w = anya.reply.value if anya.reply.value is Dictionary else {}
	_check(w.get("ok") == true and w.get("id") == 1 and w.get("name") == "Аня" and not w.has("key") and net.accounts.has(anya.key),
		"the welcome names the player, known by the code of their character: %s" % [w.keys()])
	_check(w.get("seed") == 5 and w.get("settings") is Dictionary and w.get("mods") is Array and not w.mods.is_empty()
		and w.get("materials") == Array(Mat.IDS) and w.get("spawn") is Vector3 and w.get("at") == w.get("spawn"),
		"and tells the world: its seed, settings, bundles, materials and the spawn")
	_check(w.get("map") == net.map_name(Seal.name_of(Seal.public_of(anya.device))) and WorldStore.is_number(w.map) and w.map != net.map_name("another")
		and not str(w).contains(server.saves.world_id()), "and what to keep its map under: this device's name for it, not the world's number")
	_check(server.session.players.size() == 1 and server.session.players[0].position == w.spawn,
		"the character stands at the spawn on the server")
	_check(await _until(func() -> bool: return anya.kinds().has(Protocol.ANIMAL)), "the animals come with the first player")
	var kinds: Array = anya.kinds()
	_check(kinds.has(Protocol.YOU) and kinds.has(Protocol.CLOCK) and kinds.has(Protocol.PROPS) and kinds.has(Protocol.TELEPORT)
		and kinds.find(Protocol.YOU) < kinds.find(Protocol.ANIMAL), "joining brings the player's state, the clock, the things and the body's place")
	var you: Dictionary = anya.of(Protocol.YOU)[0][1]
	_check(you.inventory.slots is Array and you.inventory.slots == server.session.players[0].inventory.to_dict().slots,
		"a new character's bag is told as it is (the start's, empty by the data)")
	var link = net.accounts[anya.key].link
	_check(await _until(func() -> bool: return _known_animals(anya) == link._beasts.keys() and not link._beasts.is_empty()),
		"every animal near is told once: %s of %s" % [_known_animals(anya), link._beasts.keys()])
	var camp := func() -> Array: return anya.of(Protocol.PROPS).slice(1).reduce(func(all: Array, e: Array) -> Array: return all + e[1][0], [])
	_check(await _until(func() -> bool: return not camp.call().is_empty()) and anya.of(Protocol.PROPS)[0][1] == [[], true]
		and camp.call().all(func(d: Dictionary) -> bool: return not d.has("far")),
		"the camp of a new world is placed at the spawn, and told with its chunks")


## The animals player `b` was told of (ANIMAL) and not since that they went (ANIMAL_GONE), by id; one told twice is there twice.
func _known_animals(b: Bot) -> Array:
	var known := []
	for e: Array in b.events:
		if e[0] == Protocol.ANIMAL:
			known.append(e[1][0])
		elif e[0] == Protocol.ANIMAL_GONE:
			known.erase(e[1][0])
	return known


func _run_refusals() -> void:
	# Refusals: another version, the wrong password, a full server, no hello.
	var old = Socket.new()
	sockets.append(old)
	old.open("ws://127.0.0.1:%d" % PORT)
	var old_reply = old.hello(Seal.make_key(), "Дед", PASSWORD)
	# As a game of before protocol 16 says it: the key a server gave, the password, the mods' files, the looks.
	old.say_hello([Protocol.VERSION - 1, Protocol.code_version(), "Дед", "", PASSWORD, "", {}])
	_check(await _until(func() -> bool: return old_reply.done and old.ended),
		"a hello of another protocol version is answered and the socket closed")
	_check(old_reply.value is Dictionary and old_reply.value.get("ok") == false and old_reply.value.get("why") == Protocol.WHY_VERSION
		and old.close_code == 4000, "with the refusal 'version': %s, code %d" % [old_reply.value, old.close_code])
	_check(old_reply.value is Dictionary and old_reply.value.get("build") == Protocol.build_version()
		and old_reply.value.get("protocol") == Protocol.VERSION and old_reply.value.get("merged") is String,
		"the refusal 'version' tells the server's build, merge time and protocol: %s" % [old_reply.value])
	var wrong := _bot("Боря", null, "не тот")
	_check(await _until(func() -> bool: return wrong.reply.done and wrong.socket.ended)
		and wrong.reply.value.get("why") == Protocol.WHY_PASSWORD, "the wrong password is refused")
	borya = _bot("Боря", null, PASSWORD, PORT, {"hair": "mohawk", "skin": 7, "face": "nope"})
	_check(await _until(func() -> bool: return borya.reply.done) and borya.reply.value.get("ok") == true
		and borya.reply.value.get("id") == 2, "the right password lets the second player in")
	var third := _bot("Вася")
	_check(await _until(func() -> bool: return third.reply.done) and third.reply.value.get("why") == Protocol.WHY_FULL,
		"a third player is refused: the server is full")
	var mute := WebSocketPeer.new()
	mute.connect_to_url("ws://127.0.0.1:%d" % PORT)
	var mute_sent := false
	_check(await _until(func() -> bool:
		mute.poll()
		if mute.get_ready_state() == WebSocketPeer.STATE_OPEN and not mute_sent:
			mute_sent = true
			mute.put_packet(Protocol.encode(Protocol.event(Protocol.INPUT, [])))
		return mute.get_ready_state() == WebSocketPeer.STATE_CLOSED) and mute.get_close_code() == 4000,
		"a connection that speaks before its hello is closed")


func _run_request() -> void:
	# The body and a request: the events of what changed come before the reply.
	_input_at(anya, w.spawn)
	var feet := Vector3i((w.spawn / WorldData.CELL).floor())
	_check(await _until(func() -> bool: return server.session.players[0].feet() == feet),
		"the server's character takes the body from the input")
	ground = feet + Vector3i(0, -1, 1)
	var was: int = server.session.world.get_cell(ground.x, ground.y, ground.z)
	var dig = anya.socket.net.request(Protocol.DIG, [ground, Vector3i.UP])
	_check(await _until(func() -> bool: return dig.done), "a dig request is answered over the socket")
	_check(dig.value is Dictionary and dig.value.has("swing") and was != Mat.AIR
		and server.session.world.get_cell(ground.x, ground.y, ground.z) != was, "and the cell is dug on the server")
	order = []
	anya.socket.net.event.connect(func(kind: String, _args: Variant) -> void: order.append(kind))
	var pause = anya.socket.net.request(Protocol.CRAFT_PAUSE, [true]).then(func(_v: Variant) -> void: order.append("reply"))
	_check(await _until(func() -> bool: return pause.done) and pause.value == true, "the queue is paused over the socket")


func _run_late_events() -> void:
	# Events the server sends later (the clock's) may come after the reply before the test looks.
	_check(order.has(Protocol.SHOP) and order.find(Protocol.SHOP) < order.find("reply"),
		"the state changed comes before the reply: %s" % [order])
	_check(await _until(func() -> bool: return anya.of(Protocol.SNAP).size() > 2), "the animals' snapshots keep coming")
	_check(await _until(func() -> bool: return anya.of(Protocol.CLOCK).size() > 2), "and the clock's")


func _run_rejoin() -> void:
	# The connection lost: the character waits for the key; the player comes back to it.
	var who: String = server.command("who")
	_check(who.contains("Аня (1)") and who.contains("Боря (2)") and who.contains("2 of 2"), "who lists the players: %s" % who)
	var on_server = server.session.players[0]
	on_server.inventory.add("resources:branch", 3)
	# A switch of «Тестирование» the character kept.
	on_server.haste = 4.0
	anya.socket.ws.close()
	_check(await _until(func() -> bool: return net.online() == 1), "the server sees the connection lost")
	_check(server.session.players.size() == 2 and net.accounts.has(anya.key), "the character waits in the world")
	back = _bot("Аня", anya.device)
	_check(await _until(func() -> bool: return back.reply.done) and back.reply.value.get("ok") == true
		and back.reply.value.get("id") == 1, "the device's key brings the player back as the same one")
	_check(await _until(func() -> bool: return back.of(Protocol.YOU).size() > 0)
		and back.of(Protocol.YOU)[0][1].inventory == on_server.inventory.to_dict()
		and back.of(Protocol.YOU)[0][1].inventory.slots.any(func(s: Variant) -> bool: return s is Array and s[0] == "resources:branch"),
		"with the character as it was, the branches in the bag")
	_check(server.session.players.size() == 2 and net.online() == 2, "and nobody new in the world")
	_check(on_server.haste == 1.0, "and none of its switches of «Тестирование»: the game sends its own")


func _run_rejoin_copy() -> void:
	# Its world copy starts empty: a rejoin is told all a join is (2026-11-27 audit NET-5).
	var join_kinds := [Protocol.YOU, Protocol.TEAM, Protocol.INVITES, Protocol.CLAIMS, Protocol.SQUARES, Protocol.KNOWLEDGE,
		Protocol.SKILLS, Protocol.SHOP, Protocol.CLOCK, Protocol.PHENOMENA, Protocol.PROPS, Protocol.PLANS, Protocol.VESSELS,
		Protocol.CHEATS_MAY, Protocol.ALBUM]
	_check(await _until(func() -> bool: return join_kinds.all(func(k: String) -> bool: return back.kinds().has(k))),
		"and is told all a new player is: %s" % [join_kinds.filter(func(k: String) -> bool: return not back.kinds().has(k))])
	var again = back.socket.net.request(Protocol.CRAFT_PAUSE, [false])
	_check(await _until(func() -> bool: return again.done) and again.value == false, "requests count from one again on the new connection")
	var chunk_events: Array = anya.of(Protocol.CHUNK)
	var record: Variant = null
	if not chunk_events.is_empty() and chunk_events[0][1].size() == 3:
		record = bytes_to_var(chunk_events[0][1][2].decompress(chunk_events[0][1][1], FileAccess.COMPRESSION_ZSTD))
	_check(record is Dictionary and record.get("key") == chunk_events[0][1][0] and server.session.world.can_unpack(record),
		"the chunks round the body come to a player over a socket, each a record of the world (%d)" % chunk_events.size())


## Аня throws a snowball at Боря, a newcomer nobody may strike: it reaches him, wet and unhurt, and both hear of it.
func _run_snowball() -> void:
	const BALL := "resources:snowball"
	var thrower = server.session.players[0]
	var target = server.session.players[1]
	thrower.inventory.add(BALL, 2)
	target.teleport(thrower.position + Vector3(0.6, 0.0, 0.0))
	_input_at(back, thrower.position, [BALL, ""], ["", 0.0, 0, Vector3.INF], Vector2i(1, 0))
	_check(await _until(func() -> bool: return thrower.held() == BALL), "a snowball is taken in the hand")
	var health: float = target.vitals.health
	var wet: float = target.vitals.wet
	back.socket.net.request(Protocol.DRAW, [true])
	await _wait(0.5)
	var shot = back.socket.net.request(Protocol.SHOOT, [target.position])
	_check(await _until(func() -> bool: return shot.done) and shot.value is Dictionary and shot.value.has("shot") and shot.value.shot[0] == BALL,
		"thrown over the socket, its flight comes back")
	_check(await _until(func() -> bool: return target.vitals.wet > wet, 3.0) and target.vitals.health == health
		and server.session.fights.tags.is_empty(), "the one it hits is wet and unhurt, and there is no fight")
	_check(await _until(func() -> bool: return borya.events.any(func(e: Array) -> bool: return str(e[1]).contains("a_snowball_from")), 3.0),
		"and is told who threw it")
	_check(thrower.inventory.count(BALL) == 1, "one is gone from the bag")
	thrower.inventory.remove(BALL, 1)
	_input_at(back, thrower.position)


func _run_slow_and_silent() -> void:
	# A newcomer who made nothing their own is not kept yet; one met before is (audit NET-17).
	net.newcomer_kept = Server.NEWCOMER_KEPT
	var newcomer = net.accounts.values().filter(func(x) -> bool: return x.came_at >= 0.0)
	_check(newcomer.size() == 2 and not net.keeps(newcomer[0]), "a newcomer's record is not kept in their first minutes")
	net.newcomer_kept = 0.0
	_check(net.keeps(newcomer[0]), "and is once they stayed")
	# A player who sends nothing only pings and stays; one heard nothing from is put out,
	# the character waiting for the key (2026-11-27 audit NET-14).
	for b: Bot in [borya, back]:
		b.socket.ping_every = 0.3
		b.socket.watch()
	await _wait(0.6)
	net.dead_after = 2.0
	await _wait(4.0)
	_check(net.online() == 2, "players who only ping stay (%d online)" % net.online())
	sockets.erase(back.socket)
	_check(await _until(func() -> bool: return net.online() == 1, 8.0) and net.accounts.has(anya.key)
		and net.accounts[anya.key].peer == null and server.session.players.size() == 2,
		"one heard nothing from is put out, the character waits for the key")
	_check(net.security_log.any(func(e: Dictionary) -> bool: return e.what == "silent"), "the host's security log says why")
	net.dead_after = Protocol.DEAD_AFTER
	# A slow link: while much waits to go out, only what changed goes, the world's
	# stream (chunks, snapshots) waits (audit NET-1).
	net.stream_room = 0
	back = _bot("Аня", anya.device)
	_check(await _until(func() -> bool: return back.reply.done) and back.reply.value.get("ok") == true, "the player comes back")
	await _wait(1.0)
	_check(back.of(Protocol.CLOCK).size() > 1 and back.of(Protocol.YOU).size() >= 1 and back.of(Protocol.CHUNK).is_empty()
		and back.of(Protocol.SNAP).is_empty() and back.of(Protocol.PEOPLE).is_empty(),
		"a connection with no room gets the clock and what changed, not the world's stream: %d chunks, %d snapshots"
		% [back.of(Protocol.CHUNK).size(), back.of(Protocol.SNAP).size()])
	net.stream_room = Server.STREAM_ROOM
	_check(await _until(func() -> bool: return back.of(Protocol.CHUNK).size() > 2 and back.of(Protocol.SNAP).size() > 0),
		"with room again the stream goes on")
	# A frame the connection cannot take: closed as too slow (the game joins again).
	var a = net.accounts[anya.key]
	a.peer.room = 1
	_check(await _until(func() -> bool: return back.socket.ended) and back.socket.close_code == Protocol.CLOSE_SLOW
		and ServerLink.lost(back.socket.close_code),
		"a connection that cannot take a frame is closed as too slow (%d)" % back.socket.close_code)
	_check(await _until(func() -> bool: return net.online() == 1) and net.accounts.has(anya.key), "and the character waits")
	back = _bot("Аня", anya.device)
	_check(await _until(func() -> bool: return back.reply.done) and back.reply.value.get("ok") == true
		and await _until(func() -> bool: return back.of(Protocol.CHUNK).size() > 2), "and comes back with the world")
	back.socket.watch()


## The game's hands work before the server's answer (HandsAhead): what they foresee at the cells round `feet` is what the
## server answers, and the body swings with the ask, once.
func _run_hands_ahead(feet: Vector3i) -> void:
	var hands = main.controls
	hands.put_in_hand("", 0, false)
	var tried := 0
	for o: Vector3i in [Vector3i(1, -1, 1), Vector3i(-1, -1, 1), Vector3i(0, -1, 1), Vector3i(1, -1, -1), Vector3i(-1, -1, -1)]:
		await _until(func() -> bool: return hands.cooldown <= 0.0 and hands.ahead.waiting.is_empty())
		var seen: Dictionary = hands.ahead.foresight.at(feet + o, Vector3i.UP)
		if seen.is_empty():
			continue
		tried += 1
		var n: int = main.player.work_n
		var got := []
		var heard := func(kind: String, _args: Array, value: Variant) -> void:
			if kind == Protocol.DIG:
				got.append(value)
		main.net.answered.connect(heard)
		hands.dig_at(feet + o, Vector3i.UP)
		_check(main.player.work_n == n + 1 and got.is_empty(), "the body swings before the server's answer")
		await _until(func() -> bool: return not got.is_empty())
		main.net.answered.disconnect(heard)
		var done: Dictionary = got[0] if not got.is_empty() and got[0] is Dictionary else {}
		_check(main.player.work_n == n + 1 and done.get("work") == seen.work and done.get("stuff") == seen.stuff and done.get("at") == seen.at
			and absf(done.get("time", 0.0) - seen.time) < 0.02, "and once; the work is the one foreseen: %s, %s" % [seen, done])
	_check(tried > 0, "the hands foresee a work at a cell by the body")


## The game itself, over a socket to the server at `port`; what it keeps on the disk is apart (save_root).
func _game_at(port: int) -> Node:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.skip_setup = true
	game.save_root = ROOT
	game.link.join_url = "ws://127.0.0.1:%d" % port
	game.link.player_name = "Клиент"
	game.link.join_password = PASSWORD
	root.add_child(game)
	return game


func _run_game_joins() -> void:
	# The game itself joins: the world comes from the server.
	server.config.max_players = 3
	server.config.motd = "Добро пожаловать\nСклад у моста"
	main = _game_at(PORT)
	_check(await _until(func() -> bool: return main.ready_to_play or main.link.join_error != "", 180.0) and main.link.join_error == "",
		"the game joins the server and builds the world it sends: %s" % main.link.join_error)
	if main.ready_to_play:
		_check(main.host == null and main.session == null and main.link.socket != null and main.link.welcome.get("id") == 3
			and main.character.id == 3 and main.world_seed == 5, "over a socket the game has no server inside, and the world is the server's")
		var recent: Array = main.link.ServerList.recent()
		_check(not recent.is_empty() and recent[0].url == main.link.join_url and recent[0].title == server.config.title
			and net.accounts.has(main.link.own_keys()[0]) and PlayerCode.known() != "" and FileAccess.file_exists(PlayerCode.path()) and FileAccess.file_exists(PlayerKey.path),
			"the server joined goes first in the recent ones, under its name, and knows the player by the code of their character: %s" % [recent])
		_check(PlayerCode.not_met().is_empty(), "a server that let the player in has met them by their code: %s" % [PlayerCode.not_met()])
		_check(main.link.motd == server.config.motd, "the game is told the server's message of the day: %s" % main.link.motd)
		var at: Vector3 = main.link.welcome.at
		var spawn_key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
		_check(main.player.position.distance_to(at) < WorldData.CELL and main.world.has_chunk(spawn_key) and main.chunks.chunk_nodes.has(spawn_key)
			and main.chunks.chunk_nodes.size() >= 9, "the body stands where the server put it (%s vs %s), on chunks the server sent (%d built, spawn %s)"
			% [main.player.position, at, main.chunks.chunk_nodes.size(), main.chunks.chunk_nodes.has(spawn_key)])
		_check(main.world.get_cell(floori(at.x / WorldData.CELL), floori(at.y / WorldData.CELL) - 1, floori(at.z / WorldData.CELL))
			== server.session.world.get_cell(floori(at.x / WorldData.CELL), floori(at.y / WorldData.CELL) - 1, floori(at.z / WorldData.CELL)),
			"the cells are the server's")
		_check(main.land.peace.on() and main.land.peace.spots == server.session.peace.spots,
			"the peaceful circle of the game goes round the server's start and its camp: %s" % [main.land.peace.spots])
		# The ring at LOAD_RANGE never comes (the server sends its zone): waited for, the
		# best of it on the screen kept every other chunk from being built (2026-11-10, a
		# phone held upright stood at half the loading).
		# Round where the body stands: it steps out of the others at the spawn (Body.parting),
		# which may take it into the next chunk.
		var inner := func() -> bool:
			var p: Vector3 = main.player.position
			var key := WorldData.chunk_key(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))
			for dz in range(-ChunkStreamer.LOAD_RANGE + 1, ChunkStreamer.LOAD_RANGE):
				for dx in range(-ChunkStreamer.LOAD_RANGE + 1, ChunkStreamer.LOAD_RANGE):
					if not main.chunks.chunk_nodes.has(key + Vector2i(dx, dz)):
						return false
			return true
		_check(await _until(inner, 60.0), "every chunk inside the server's zone is built, the edge never sent waits aside (%d built)"
			% main.chunks.chunk_nodes.size())
		var link = net.players().filter(func(a) -> bool: return a.id == main.link.welcome.id)[0].link
		var whole := func(e: Dictionary) -> bool:
			var own: Dictionary = main.placed.at(e.cell)
			return not own.is_empty() and own.item == e.item and own.lit == e.lit and (e.items == null or own.items.slots == e.items.slots)
		# A beast's home (WildlifeHomes) is told of with its chunk alone: the server may lay one where the client has no land.
		var told := func() -> Array:
			var placed = server.session.placed
			return placed.things.filter(func(e: Dictionary) -> bool: return not placed.lairs.has(e) \
				or main.world.chunk_at(e.cell.x, e.cell.z) != null or not main.placed.at(e.cell).is_empty())
		var full := func() -> bool:
			var things: Array = told.call()
			return main.placed.things.size() == things.size() and things.all(whole) and main.wildlife.animals.size() == link._beasts.size()
		_check(await _until(full) and main.placed.things.size() > 0 and main.clock.season == server.session.clock.season,
			"the copies of the things, the animals near and the clock are full (%d things of %d, %d animals of %d)" % [main.placed.things.size(),
			told.call().size(), main.wildlife.animals.size(), link._beasts.size()])
		var one: Vector3i = Vector3i((at / WorldData.CELL).floor()) + Vector3i(1, -1, 0)
		var before: int = main.world.get_cell(one.x, one.y, one.z)
		var dug = back.socket.net.request(Protocol.DIG, [one, Vector3i.UP])
		_check(await _until(func() -> bool: return dug.done) and dug.value is Dictionary and dug.value.has("swing")
			and before != Mat.AIR, "another player digs beside the character")
		_check(await _until(func() -> bool: return main.world.get_cell(one.x, one.y, one.z) != before),
			"and the cell changes in the game's copy (%d -> %d)" % [before, main.world.get_cell(one.x, one.y, one.z)])
		var two: Vector3i = Vector3i((at / WorldData.CELL).floor()) + Vector3i(-1, -1, 0)
		var two_was: int = main.world.get_cell(two.x, two.y, two.z)
		var mine = main.net.request(Protocol.DIG, [two, Vector3i.UP])
		_check(await _until(func() -> bool: return mine.done) and mine.value is Dictionary, "the game digs through the socket")
		# What `two` gives falls in its own chunk, which may not be the spawn's (the spawn
		# can stand on a chunk's west edge); the other player's drop may be picked up.
		var two_key := WorldData.chunk_key(two.x, two.z)
		_check(await _until(func() -> bool: return main.world.get_cell(two.x, two.y, two.z) != two_was and not main.world.drops.get(two_key, []).is_empty()),
			"the cell changes and what it gave lies on the ground in the copy")
		await _run_hands_ahead(Vector3i((at / WorldData.CELL).floor()))
		# The other players (С3.3): Боря steps aside and shows on the game's screen, a
		# figure with his name, where the server says; the game's own body passes the
		# server's check (3А) with no correction.
		var fixes: Array = []
		main.net.event.connect(func(kind: String, _a: Variant) -> void: fixes.append(kind))
		var aside: Vector3 = at + Vector3(1.5 * WorldData.CELL, 0.0, 0.0)
		_input_at(borya, aside)
		_check(await _until(func() -> bool: return main.others.people.has(2) and main.others.people[2].figure.position.distance_to(aside) < 0.5 * WorldData.CELL),
			"another player's figure stands where the server says (%s)" % [main.others.people.get(2, {}).get("figure", null)])
		_check(main.others.people.has(2) and main.others.people[2].label.text == "Боря" and main.others.people.has(1)
			and not main.others.people.has(3), "with his name over his head; the game itself is not among the others (%s)" % [main.others.people.keys()])
		# Nobody may hit a newcomer: a shield by his name and the blue line round his figure say so.
		var line_on := func() -> bool:
			var him: Dictionary = main.others.people[2]
			return him.safe and him.shield.visible and him.contour != null and him.contour.visible \
				and him.contour.mesh == him.figure.sprite.mesh and him.contour.global_position == him.figure.sprite.global_position
		_check(await _until(line_on), "one nobody may hit has a shield and a line round him (%s)" % [main.others.people[2].safe])
		server.session.fights.give_up(2)
		_check(await _until(func() -> bool: return not main.others.people[2].shield.visible and main.others.people[2].contour == null),
			"which go once he gives his protection up")
		_check(back.of(Protocol.PERSON).any(func(e: Array) -> bool: return e[1].any(func(p: Array) -> bool: return p[0] == 3 and p[1] == "Клиент")),
			"the game's player is told to the others")
		# His looks (the hello's, made sound) go to the others, and his figure wears them.
		var borya_looks: Dictionary = main.others.people[2].figure.looks if main.others.people.has(2) else {}
		_check(borya_looks.get("hair") == "mohawk" and borya_looks.get("skin") == 7 and borya_looks.get("face") == ""
			and main.others.people[2].figure.look.has("hair/mohawk"),
			"another player shows in the looks they came with (%s)" % [borya_looks])
		# Walking on, he leaves boot prints on the game's screen and, in deep snow, his
		# trail in the game's copy of the world, which eases the game's own walking there.
		var snow_was: float = server.session.clock.snow
		server.session.clock.snow = 1.0
		await _until(func() -> bool: return main.clock.snow > 0.9, 5.0)
		var print_was: Vector3 = main.others.people[2].feet.at
		var on: Vector3 = aside
		for i in 3:
			on += Vector3(1.5 * WorldData.CELL, 0.0, 0.0)
			_input_at(borya, on)
			var there := on
			await _until(func() -> bool: return main.others.people[2].figure.position.distance_to(there) < 0.5 * WorldData.CELL, 5.0)
		var row := floori(aside.z / WorldData.CELL)
		var from := floori(aside.x / WorldData.CELL)
		var to := floori(on.x / WorldData.CELL)
		var walked_cols := func() -> bool:
			for c: Vector2i in main.world.trodden:
				if c.y == row and c.x >= from and c.x < to:
					return true
			return false
		_check(main.others.people[2].feet.at.distance_to(print_was) >= Footfalls.STRIDE,
			"another player walking leaves boot prints (%s -> %s)" % [print_was, main.others.people[2].feet.at])
		_check(await _until(walked_cols, 5.0), "and his trail in the snow (%s)" % [main.world.trodden.keys()])
		# He hops on the spot: both his feet leave a mark where he comes down, a hollow in the snow (Tracks.land).
		await _wait(0.3)
		var printed: int = main.tracks._living_snow.size()
		for high: float in [0.6, 1.1, 1.4, 1.2, 0.7, 0.0]:
			_input_at(borya, on + Vector3(0.0, high * WorldData.CELL, 0.0), ["", ""], ["", 0.0, 0, Vector3.INF], Vector2i(0, 1), high == 0.0)
			await _wait(0.07)
		var hollow := func() -> bool:
			for i in range(printed, main.tracks._living_snow.size()):
				for packed: int in main.tracks._living_snow[i][2]:
					if roundi(main.tracks.image.get_pixel(packed % Tracks.MAP, packed / Tracks.MAP).b * 255.0) == Tracks.LAND - 1 + LandingMark.BOWL:
						return true
			return false
		_check(await _until(hollow, 3.0), "another player's jump leaves its mark where he comes down (%d prints before, %d now)" % [printed, main.tracks._living_snow.size()])
		server.session.clock.snow = snow_was
		await _walks(aside)
		# A torch in his hand burns there and lights round him on the game's screen too.
		server.session.players[1].inventory.add("tools:torch", 1)
		_input_at(borya, aside, ["tools:torch", ""])
		var lit := func() -> bool: return main.others.people.has(2) and main.others.people[2].light == "tools:torch" and main.others.people[2].figure.torch.visible
		_check(await _until(lit),
			"a torch in another player's hand lights round him (%s)" % [main.others.people.get(2, {}).get("light", null)])
		_check(main.others.people[2].flames.size() == 2 and main.others.people[2].figure.torch.omni_range > 0.0,
			"with its flames in his hand")
		_input_at(borya, aside)
		var out := func() -> bool: return main.others.people[2].light == "" and not main.others.people[2].figure.torch.visible and not main.others.people[2].flames.any(func(f: CPUParticles3D) -> bool: return f.emitting)
		_check(await _until(out),
			"put away, its light and flames go")
		# He throws a bottle into the sea: on the game's screen he turns there and swings the arm, the bottle in his
		# hand until the strike, then it flies there (Others, Props.cast); a throw past all reach is not shown.
		var his = main.others.people[2].figure
		var sea: Vector3 = aside + Vector3(4.0 * WorldData.CELL, 0.0, 0.0)
		var flies := func() -> bool: return main.props._flying.any(func(f: Array) -> bool:
			return f[0] == "resources:sealed_bottle" and Vector2(f[1].x - sea.x, f[1].z - sea.z).length() < 0.01)
		var works: int = main.others.people[2].work_n
		_input_at(borya, aside, ["", ""], ["throw", 0.7, 1, sea + Vector3(100.0, 0.0, 0.0)], Vector2i(1, 0))
		await _until(func() -> bool: return main.others.people[2].work_n != works)
		_check(main.others.people[2].work_n == works + 1 and his.work_kind == "", "a bottle thrown past all reach is not shown")
		_input_at(borya, aside, ["", ""], ["throw", 0.7, 2, sea], Vector2i(1, 0))
		_check(await _until(func() -> bool: return his.work_kind == his.THROW and his.anim == his.THROW and his.sheet != his.whole)
			and his.facing == "e" and not flies.call(), "another player's bottle shows in his hand as he swings it, turned to the sea (%s, %s)" % [his.work_kind, his.facing])
		_check(await _until(flies), "and flies into the sea from there")
		_check(await _until(func() -> bool: return his.work_kind == "" and his.sheet == his.whole), "then he stands as before")
		_input_at(borya, aside)
		await _run_dance()
		await _run_thought()
		await _run_name_at_tilts()
		await _run_dark(aside)
		await _run_hidden()
		await _run_follow(aside)
		# A leap across the land is refused: the server's body walks instead, and the
		# client is put where it is.
		var leaps: int = borya.of(Protocol.TELEPORT).size()
		var far: Vector3 = at + Vector3(200.0 * WorldData.CELL, 0.0, 0.0)
		for i in 12:
			_input_at(borya, far)
			await _frames(1)
		_check(await _until(func() -> bool: return borya.of(Protocol.TELEPORT).size() > leaps),
			"a body claimed far away is put back by the server")
		var put: Vector3 = borya.of(Protocol.TELEPORT)[-1][1][0] if borya.of(Protocol.TELEPORT).size() > leaps else Vector3.INF
		_check(put.is_finite() and put.distance_to(far) > 100.0 * WorldData.CELL and server.session.players[1].position.distance_to(far) > 100.0 * WorldData.CELL,
			"to where its body got walking (%s from %s)" % [put, aside])
		# A walk at the body's pace is taken as told.
		leaps = borya.of(Protocol.TELEPORT).size()
		var walked: Vector3 = server.session.players[1].position
		# Along flat ground (a claim inside a slope is not taken), at six cells a second,
		# under the body's eight: the server runs its body for the time that passed, never
		# more, whatever the frame rate.
		var land = server.session.world
		var flat := Vector3.ZERO
		for d: Vector3 in [Vector3(0.0, 0.0, 0.3), Vector3(0.0, 0.0, -0.3), Vector3(0.3, 0.0, 0.0), Vector3(-0.3, 0.0, 0.0)]:
			var level := true
			for i in range(1, 12):
				var c: Vector3 = walked / WorldData.CELL + d * i
				level = level and absf(land.ground_height(c.x, c.z) - walked.y / WorldData.CELL) < 0.01 \
					and not server.session.players[1].body.blocked(c * WorldData.CELL)
			if level:
				flat = d
				break
		_check(flat != Vector3.ZERO, "there is flat open ground beside the body to walk on")
		for i in 10:
			walked += flat * WorldData.CELL
			_input_at(borya, walked)
			await _wait(0.05)
		_check(server.session.players[1].position == walked and borya.of(Protocol.TELEPORT).size() == leaps,
			"a walk at the body's pace is taken as told (%s vs %s)" % [server.session.players[1].position, walked])
		_check(fixes.count(Protocol.TELEPORT) == 0, "the game's own body is not put back")
		await _run_carry()
	if main.ready_to_play:
		await _greeted()
		await _run_bag_order()
		await _told_in_full()
		await _reload_reaches(main)


## Боря and the game's own player dance to one melody: on the game's screen both are on the same frame of it; stopped,
## he stands again.
func _run_dance() -> void:
	var his = main.others.people[2].figure
	var asked = borya.socket.net.request(Protocol.GESTURE, ["dance_squat"])
	main.hud.make_gesture("dance_squat")
	_check(await _until(func() -> bool: return his.anim == "dance_squat" and main.player.anim == "dance_squat" and his.sheet.dances_made)
		and asked.value == true, "another player's dance is seen, and one's own (%s, %s)" % [his.anim, main.player.anim])
	_check(his.dance_beat < 0.0, "with no melody at their own pace")
	main.instruments.heard(2, "tools:lyre", {"title": "", "beat": 0.25, "steps": 400, "tracks": {"main": [[0, 0, 1]]}}, "main", 0.0)
	_check(await _until(func() -> bool: return his.dance_beat > 0.0 and main.player.dance_beat > 0.0), "a melody gives them its beat")
	var apart := 0
	for i in 20:
		await process_frame
		if absf(his.anim_time - main.player.anim_time) > 0.2:
			apart += 1
	_check(apart == 0, "both dance in step: %d frames of 20 apart" % apart)
	main.instruments.stopped(2)
	borya.socket.net.request(Protocol.GESTURE, [""])
	main.hud.make_gesture("")
	_check(await _until(func() -> bool: return his.gesture == "" and his.anim == "idle"), "the dance over, he stands")


## The walk by itself of Боря's game looks for its way (Gestures.THINK): on the game's screen a cloud comes over him and goes,
## and his body makes no gesture.
func _run_thought() -> void:
	var his = main.others.people[2].figure
	var asked = borya.socket.net.request(Protocol.GESTURE, ["think"])
	_check(await _until(func() -> bool: return asked.done and his.thinking() and his.thought.visible) and asked.value == true and his.gesture == "",
		"another player's walk looks for its way: a thought over him (%s)" % [asked.value])
	_check(await _until(func() -> bool: return not his.thinking() and not his.thought.visible), "gone once it was thought over")


## The name over Боря, and where a thought would hang over it, are as many pixels over his feet at every tilt of the camera
## (PixelView.up_drawn): his picture is as tall at any of them.
func _run_name_at_tilts() -> void:
	var one: Dictionary = main.others.people[2]
	var tilt: int = main.settings.values.camera_tilt
	var gaps := []
	for steps: int in [-4, 0, 3]:
		main.settings.values.camera_tilt = steps
		main.view.look_at_player()
		await _frames(3)
		var feet: Vector2 = main.view.screen_of(one.figure.position)
		gaps.append([snappedf((feet.y - one.label.get_global_rect().end.y) / main.view.view_scale, 0.1),
			snappedf(one.figure.name_top * main.view.PixelView.slope * main.view.PixelView.PIXELS_PER_UNIT, 0.1)])
	_check(one.label.visible and gaps[0][0] > 10.0 and gaps.all(func(g: Array) -> bool: return absf(g[0] - gaps[0][0]) <= 1.0 and g[1] == gaps[0][1]),
		"the name over him stands as high at every tilt of the camera (%s)" % [gaps])
	main.settings.values.camera_tilt = tilt
	main.view.look_at_player()


## A night with no moon (Sight): Боря, who stood at `aside`, is not shown far off; near he is a shape with no name, whom a tap
## does not find; by the player he is himself again, the same figure.
func _run_dark(aside: Vector3) -> void:
	var clock = server.session.clock
	var was := [clock.time_of_day, clock.moon_pin]
	clock.time_of_day = 0.0
	clock.moon_pin = 0.0
	var his = server.session.players[1]
	var here: Vector3 = main.player.position
	his.teleport(here + Vector3(20.0 * WorldData.CELL, 0.0, 0.0))
	_check(await _until(func() -> bool: return not main.others.people.has(2) and main.others._leaving.is_empty()),
		"in the dark a stranger far off is not shown (%s)" % [main.others.people.keys()])
	his.teleport(here + Vector3(8.0 * WorldData.CELL, 0.0, 0.0))
	var shape := func() -> Array: return main.others.people.keys().filter(func(id: int) -> bool: return id >= PlayerLink.ALIAS)
	_check(await _until(func() -> bool: return shape.call().size() == 1), "near he is a shape, whose the game is not told (%s)" % [main.others.people.keys()])
	if shape.call().size() == 1:
		var one: Dictionary = main.others.people[shape.call()[0]]
		await _until(func() -> bool: return one.figure.unseen == 0.0)
		_check(not one.known and not one.label.visible and one.label.text == "" and one.figure.unseen == 0.0 and not one.figure.xray.visible,
			"drawn whole, with no name over him nor a silhouette behind what hides him")
		main.controls.aim.target = {"person": shape.call()[0]}
		his.teleport(here + Vector3(2.0 * WorldData.CELL, 0.0, 0.0))
		_check(await _until(func() -> bool: return main.others.people.has(2) and one.label.visible) and is_same(main.others.people.get(2), one)
			and one.label.text == "Боря" and shape.call().is_empty(), "by the player he is known, the same figure (%s)" % [main.others.people.keys()])
		_check(main.controls.aim.target == {"person": 2}, "a weapon aimed at the shape stays on him (%s)" % [main.controls.aim.target])
		main.controls.aim.target = {}
	clock.time_of_day = was[0]
	clock.moon_pin = was[1]
	his.teleport(aside)
	_check(await _until(func() -> bool: return main.others.people.has(2) and main.others.people[2].figure.position.distance_to(aside) < 0.5 * WorldData.CELL),
		"by day he stands where he stood")


## Row `id` of menu `menu` (HoldMenu) picked.
func _pick(menu, id: String) -> void:
	var found: Array = menu.list.rows.filter(func(r: Array) -> bool: return r[1] == id) if menu.is_open() else []
	_check(found.size() == 1, "the menu has the row %s" % id)
	if not found.is_empty():
		found[0][0].pressed.emit()


## A player hidden by this one (Hidden, decision 243): the card of a tap on them does it, their name goes pale with a sign before it,
## and what they say, show and ask no longer reaches the screen; the tab «Команда» shows them again, with the ask the
## server still holds. Боря stands near, seen and heard.
func _run_hidden() -> void:
	var hud = main.hud
	var him: Dictionary = main.others.people[2]
	var heard := func(part: String) -> int:
		return hud.chat.lines.filter(func(l: Dictionary) -> bool: return l.text.contains(part)).size()
	# The button of `of` that says `text`, in words or as its tip; null for none.
	var button := func(of: Node, text: String) -> Button:
		var found: Array = of.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text or b.tooltip_text == text)
		return found[0] if not found.is_empty() else null
	var said = borya.socket.net.request(Protocol.CHAT, ["раз слово"])
	_check(await _until(func() -> bool: return said.done and heard.call("раз слово") == 1 and him.line.visible), "a player near is heard, in the chat and over his head")
	hud.show_person(2, "Боря", Vector2(300, 300))
	_check(not main.hidden.has(2), "he is not hidden yet")
	_pick(hud.person, "hide")
	# The name's colour, however much of it shows now.
	var ink := func() -> Color: return Color(him.label.modulate, 1.0)
	_check(await _until(func() -> bool: return him.hush.visible) and main.hidden.has(2) and him.label.visible
		and ink.call().is_equal_approx(OthersScript.HUSHED), "hidden, his name is pale with a sign before it: %s" % [him.label.modulate])
	_check(heard.call("раз слово") == 0, "and what he said is gone from the chat: %s" % [hud.chat.lines])
	said = borya.socket.net.request(Protocol.CHAT, ["два слова"])
	var waves = borya.socket.net.request(Protocol.GESTURE, ["wave"])
	var asks = borya.socket.net.request(Protocol.TEAM_INVITE, [3])
	_check(await _until(func() -> bool: return said.done and waves.done and asks.done and not main.team.invites.is_empty()) and waves.value == true and asks.value == true,
		"he speaks, waves and invites into his team")
	await _wait(0.3)
	_check(heard.call("два слова") == 0 and him.figure.gesture == "" and hud.asks.waiting().is_empty() and not hud.asks.missed(),
		"and none of it is shown: %s, %s" % [him.figure.gesture, hud.asks.waiting()])
	hud.show_person(2, "Боря", Vector2(300, 300))
	_check(hud.person.rows().any(func(o: Dictionary) -> bool: return o.id == "hide" and o.text == "[show_player_again]"), "his menu shows him again")
	hud.person.close()
	hud.bag.show_tab("team")
	hud.toggle_bag()
	await _frames(3)
	var page = hud.bag.team_page
	var tags := func() -> Array: return page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	_check(tags.call().has(Lang.t("[player_is_hidden]")) and Lang.keys_shown(page).is_empty(), "the tab «Команда» says he is hidden: %s" % [tags.call()])
	var show_him: Button = button.call(page, "[show_player_again]")
	_check(show_him != null, "and has the button to show him")
	if show_him != null:
		show_him.pressed.emit()
	await _frames(3)
	_check(not main.hidden.has(2) and button.call(page, "[show_player_again]") == null and button.call(page, "[hide_player]") != null
		and hud.asks.waiting() == [["team", 2, "Боря"]], "shown again, with the invitation the server still holds: %s" % [hud.asks.waiting()])
	hud.toggle_bag()
	hud.asks.answer(false, "team", 2)
	said = borya.socket.net.request(Protocol.CHAT, ["три слова"])
	_check(await _until(func() -> bool: return said.done and heard.call("три слова") == 1 and not him.hush.visible) and ink.call().is_equal_approx(Color.WHITE),
		"and he is heard as before")
	_check(await _until(func() -> bool: return main.team.invites.is_empty()), "the invitation turned down is off his list at once")


## One player on another's back (Carries) in the game itself: Боря asks and takes the game's player up, who goes where he goes
## till a step gets off; then the game's player asks him by his card, carries him and puts him down by the action button.
func _run_carry() -> void:
	var hud = main.hud
	var him: Dictionary = main.others.people[2]
	var me: int = main.link.my_id()
	await _walks(main.player.position + Vector3(2.0 * WorldData.CELL, 0.0, 0.0))
	var asked = borya.socket.net.request(Protocol.CARRY_ASK, [me])
	_check(await _until(func() -> bool: return asked.done and hud.asks.waiting().has(["carry", 2, "Боря"])) and asked.value == true,
		"a player not of the team is asked: %s, %s" % [asked.value, hud.asks.waiting()])
	hud.asks.answer(true, "carry", 2)
	_check(await _until(func() -> bool: return main.character.carried_by == 2 and main.player.mount == him.figure), "agreed, and is on his back")
	var from: Vector3 = main.player.position
	await _walks(from + Vector3(4.0 * WorldData.CELL, 0.0, 0.0))
	_check(await _until(func() -> bool: return main.player.position.distance_to(from) > 3.0 * WorldData.CELL) and main.player.anim == "idle",
		"goes where he goes, with still legs: %.1f cells" % (main.player.position.distance_to(from) / WorldData.CELL))
	_check(main.controls.action_name() == "[get_off]", "the action button gets off: %s" % main.controls.action_name())
	main.carry.ride(Vector2.ZERO, false)
	main.carry.ride(Vector2.RIGHT, false)
	_check(await _until(func() -> bool: return main.character.carried_by == 0 and main.player.mount == null), "a step gets off")
	hud.show_person(2, "Боря", Vector2(300, 300))
	_pick(hud.person, "carry")
	_check(await _until(func() -> bool: return borya.of(Protocol.CARRY).any(func(e: Array) -> bool: return e[1][0].size() == 1)), "he is asked")
	borya.socket.net.request(Protocol.CARRY_ANSWER, [me, true])
	_check(await _until(func() -> bool: return main.character.carries == 2 and him.figure.mount == main.player), "and is on the player's back")
	_check(main.character.carry_pace() < 1.0 and main.controls.action_name() == "[put_down]", "who goes slower, and the action button puts him down")
	main.carry.put_down()
	_check(await _until(func() -> bool: return main.character.carries == 0 and him.figure.mount == null), "put down")


## «Идти следом» on the card of another player (FollowWalk): Боря goes off from `aside`, the game's body goes after him by
## itself, the panel in the corner says after whom, and its cross ends it.
func _run_follow(aside: Vector3) -> void:
	var hud = main.hud
	var walk = main.controls.tap_walk
	hud.show_person(2, "Боря", Vector2(300, 300))
	_pick(hud.person, "follow")
	await _frames(2)
	_check(walk.following() and hud.walk_panel.visible and hud.walk_panel._title.text == Lang.f("[following_s]", ["Боря"]),
		"it is begun, and the panel says after whom: %s" % hud.walk_panel._title.text)
	var from: Vector3 = main.player.position
	var on := aside + Vector3(9.0 * WorldData.CELL, 0.0, 0.0)
	await _walks(on)
	var behind := func() -> float: return Vector2(main.player.position.x - on.x, main.player.position.z - on.z).length() / WorldData.CELL
	_check(await _until(func() -> bool: return behind.call() < walk.AWAY + 0.2) and main.player.position.distance_to(from) > 3.0 * WorldData.CELL,
		"the body went after him by itself: %.1f cells behind, %.1f gone" % [behind.call(), main.player.position.distance_to(from) / WorldData.CELL])
	hud.walk_panel._stop()
	_check(not walk.following() and not hud.walk_panel.visible, "the cross ends it")
	# Back to where he stood, for the parts after this one; the game's body stays by where he turned.
	await _walks(aside)


## The window of a server made in the game (HostScreen), as if this one were: its tab «Бои» has the journal of the fights
## with the numbers the server counts for each player here (FightsPage).
func _run_fights_tab() -> void:
	if not main.ready_to_play:
		return
	var ses = server.session
	var him = ses.players[1]
	var me = net.players().filter(func(a) -> bool: return a.id == main.link.welcome.id)[0].link.who
	_check(await _until(func() -> bool: return ses.fight_log.counts.get(3, {}).get("time", 0.0) > 0.0 and ses.fight_log.counts.has(2)),
		"the server counts the time of each player here: %s" % [ses.fight_log.counts])
	ses.fights.hit.emit(me, him, 10.0, "tools:wooden_sword")
	him.vitals.wound(1000.0, "player:Клиент")
	_check(await _until(func() -> bool: return not ses.fight_log.deaths.is_empty()) and ses.fight_log.deaths[0].by == 3 and ses.fight_log.deaths[0].to == 2,
		"one the game's player struck down is in the journal: %s" % [ses.fight_log.deaths])
	var back_up = borya.socket.net.request(Protocol.REVIVE, [him.home])
	_check(await _until(func() -> bool: return back_up.done and not him.is_dead()), "and comes back")
	main.link.hosted = server
	var window = HostScreen.new(main)
	main.hud.add_child(window)
	window.show_tab(3)
	await _frames(3)
	var texts: Array = window._fights.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(
		func(l: Label) -> String: return Lang.t(l.text))
	_check(["Клиент", "Боря", Lang.t("[players]"), Lang.t("[who_killed_whom]")].all(func(t: String) -> bool: return texts.has(t))
		and texts.any(func(t: String) -> bool: return t.begins_with(Lang.t(Items.title("tools:wooden_sword")))) and Lang.keys_shown(window).is_empty(),
		"the tab «Бои» shows it and the players: %s" % [texts])
	window.queue_free()
	main.link.hosted = null
	await _frames(2)


## «Нагрузка» of the same window (2п item 5): the line on its first tab tells how the server keeps up, as its meter counted it
## with the game and a bot in, and opens the page with the rest in the same window, no wider and no taller; «Назад» shuts the
## page first.
func _run_load_page() -> void:
	if not main.ready_to_play:
		return
	var mine := func() -> Array: return server.load_told().players.filter(func(p: Array) -> bool: return p[0] == main.link.welcome.id)
	_check(await _until(func() -> bool: return mine.call().size() == 1 and mine.call()[0][2] >= 0), "the game's ping comes to the server with its questions")
	var t: Dictionary = server.load_told()
	_check(t.load > 0.0 and t.ticks > 0.0 and ["clock", "players", "wildlife", "world", "requests", "sending", "saving"].all(func(step: String) -> bool: return t.steps.has(step))
		and absf(t.load - t.steps.values().reduce(func(sum: float, x: float) -> float: return sum + x)) < 0.001, "the load is counted by step: %s" % [t.steps])
	_check(t.sent_all > 0 and t.got_all > 0 and t.sent > 0.0 and mine.call()[0][3] > 0.0 and t.chunks > 0 and t.save.count > 0 and t.save.ago >= 0.0 and not t.shared
		and (t.memory > 0 or t.has("free")), "with the traffic, the world held, the saves and the memory: %s" % [[t.sent_all, t.got_all, t.sent, t.save, t.memory]])
	main.link.hosted = server
	var window = HostScreen.new(main)
	main.hud.add_child(window)
	var shut := [0]
	window.cancelled.connect(func() -> void: shut[0] += 1)
	await _frames(3)
	_check(window._load_row.is_visible_in_tree() and window._load_row._text.text.contains("%") and window._load == null and Lang.keys_shown(window).is_empty(),
		"the line is on the first tab: %s" % window._load_row._text.text)
	var was: Rect2 = window.panel.get_global_rect()
	window._load_row.pressed.emit()
	await _frames(3)
	_check(window._load != null and window._load.is_visible_in_tree() and not window._tabs.visible and not window._load_row.is_visible_in_tree()
		and window.head_title.text == "[load_title]" and window.arrow.visible and Lang.keys_shown(window).is_empty(), "it opens the page: %s" % [Lang.keys_shown(window)])
	_check(window.panel.get_global_rect() == was, "the window stays as it was: %s, %s" % [window.panel.get_global_rect(), was])
	window.back()
	await _frames(3)
	_check(window._load == null and window._tabs.visible and window._load_row.is_visible_in_tree() and window.head_title.text == "[server_running]" and not window.arrow.visible
		and window.panel.get_global_rect() == was and shut[0] == 0, "«Назад» leads back to the tab")
	window.back()
	_check(shut[0] == 1, "and from there out of the window")
	window.queue_free()
	main.link.hosted = null
	await _frames(2)


## The mark of the connection by the clock (2п item 6): in the game on a server of another's it shows by the ping, a tap on the
## clock opens its numbers and one more puts them away; a server gone silent is told; none on the server made here, whose
## window has the ping beside each player, and «Скопировать всё» has it too.
func _run_link_mark() -> void:
	if not main.ready_to_play:
		return
	var hud = main.hud
	_check(await _until(func() -> bool: return hud.link_mark.visible and hud.link_mark.state != LinkMark.UNKNOWN), "the mark shows on a server")
	_check(hud.link_mark.state == LinkMark.told(main).state and LinkMark.told(main).ms >= 0, "by the ping: %s" % [LinkMark.told(main)])
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	hud._on_clock_input(tap)
	await _frames(2)
	_check(hud.link_card.visible and hud.link_card.card.head().text == hud.link_card.HEADS[LinkMark.told(main).state] and Lang.keys_shown(hud.link_card).is_empty(),
		"a tap on the clock opens the numbers: %s" % hud.link_card.card.head().text)
	hud._on_clock_input(tap)
	_check(not hud.link_card.visible, "one more puts them away")
	_check(load("res://src/client/ui/debug/diag_report.gd").new(main).text("system").contains("Ping: "), "the ping goes with the copied details")
	main.link.hosted = server
	_check(LinkMark.told(main).is_empty(), "no mark on the server made here")
	var window = HostScreen.new(main)
	main.hud.add_child(window)
	await _frames(3)
	var id: int = main.link.welcome.id
	_check(window._pings.has(id) and window._pings[id].text.contains(Lang.t("[load_ms]").get_slice(" ", 1)), "the host sees the ping beside the player: %s" % [window._pings.keys()])
	window.queue_free()
	main.link.hosted = null
	await _frames(2)


## «Доступ» of the same window: who owns the server, and with two taps whoever of those here owns it from then on (the
## command `owner`).
func _run_owner_tab() -> void:
	if not main.ready_to_play:
		return
	var was: Dictionary = net.access.duplicate(true)
	net.make_host(main.link.welcome.id)
	main.link.hosted = server
	var window = HostScreen.new(main)
	main.hud.add_child(window)
	# «Настройки» while it runs: the rules as «Тестирование» has switched them, one setting changed and no other; the name.
	window.show_tab(1)
	var rules = server.session.rules
	var wore: bool = rules.tool_wear
	var called: String = server.config.title
	rules.tool_wear = not wore
	_check(await _until(func() -> bool: return window._set.rules.tool_wear == not wore), "the window shows a rule switched elsewhere")
	window._put("duels", not rules.duels)
	window._title.text = " Новое имя "
	window._title.focus_exited.emit()
	_check(server.config.title == "Новое имя" and window._title.text == "Новое имя" and rules.tool_wear == not wore
		and rules.duels == window._set.rules.duels and server.config.password == PASSWORD, "what is changed there goes alone, the name too")
	window._title.text = ""
	window._title.focus_exited.emit()
	_check(server.config.title == "Новое имя" and window._title.text == "Новое имя", "an empty name is none")
	window._put("duels", not rules.duels)
	window._put("title", called)
	rules.tool_wear = wore
	window.show_tab(2)
	await _frames(3)
	# With nobody to give the role to, and with a row for one: a row wider than the page would widen the window, and it
	# would be drawn smaller on a phone.
	var wide := []
	for others: Array in [[], [["Боря", 1]]]:
		window._fill_owner([], others)
		await _frames(3)
		wide.append(window._pages[2].get_combined_minimum_size().x)
	_check(wide.all(func(w: float) -> bool: return w == HostScreen.WIDTH), "«Доступ» is as wide as the window's rows: %s" % [wide])
	window._shown_owner = null
	window._refresh()
	await _frames(3)
	# The names with a button beside them.
	var heirs := func() -> Array: return window._heirs.get_children().map(func(r: Node) -> String: return r.get_child(0).text)
	_check(window._owner.text == "Клиент (%s)" % Lang.t("[you]") and heirs.call().has("Боря") and not heirs.call().has("Клиент") and Lang.keys_shown(window).is_empty(),
		"the tab «Доступ» tells who the owner is and who may be: %s, %s, %s" % [window._owner.text, heirs.call(), Lang.keys_shown(window)])
	var give: Button = window._heirs.get_child(heirs.call().find("Боря")).get_child(1)
	give.pressed.emit()
	_check(net.role_of(borya.key) == Server.ROLE_PLAYER, "one tap gives nothing away")
	give.pressed.emit()
	_check(net.role_of(borya.key) == Server.ROLE_OWNER and net.access.owners.size() == 1, "the second gives the server to the one tapped")
	_check(await _until(func() -> bool: return window._owner.text == "Боря" and heirs.call().has("Клиент") and not heirs.call().has("Боря")),
		"the tab shows it: %s, %s" % [window._owner.text, heirs.call()])
	_check(await _until(func() -> bool: return borya.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1].slice(0, 3) == [0, "", "[you_own_the_server_now]"])),
		"and they are told")
	window.queue_free()
	main.link.hosted = null
	net.access = was
	net._save_access()
	await _frames(2)


## The server's setting «Читы» (Config.cheats) in the game that joined: «Тестирование» comes and goes with
## the leave, out of the developer mode; what is switched there reaches the server, what another
## switched for everyone shows on the page and is not undone; its owner's page of the same setting
## names the players.
func _run_game_cheats() -> void:
	if not main.ready_to_play:
		return
	var s = main.settings
	var hud = main.hud
	var link = main.link
	var ses = server.session
	var me = net.players().filter(func(a) -> bool: return a.id == link.welcome.id)[0].link.who
	var pace: float = ses.clock.time_speed
	_check(not s.may_cheat() and not s.testing_here() and not hud._test_button.visible and link.cheats == "off",
		"as a server comes a player has no «Тестирование» on it")
	var refused = main.net.request(Protocol.CHEATS, [{"speed": 4.0, "free_build": true}])
	_check(await _until(func() -> bool: return refused.done) and refused.value == false and me.haste == 1.0
		and not ses.rules.free_build, "and a switch sent all the same is refused")
	server.command("cheats listed")
	server.command("cheats add Клиент")
	_check(await _until(func() -> bool: return s.may_cheat()) and s.testing_here() and hud._test_button.visible,
		"named by the owner, they have it at once, out of the developer mode")
	# Every option of the tabs, not the main ones alone (MainOptions).
	s.set_value("all_settings", true)
	hud.toggle_test()
	await _frames(2)
	var menu = hud.settings_window
	_check(menu.visible and menu.tab_buttons.keys() == menu.CHEAT_TABS and not menu._keep.visible,
		"with the tabs of the switches alone, nothing to save: %s" % [menu.tab_buttons.keys()])
	for tab: String in menu.CHEAT_TABS:
		menu.show_section(tab)
		await _frames(1)
		_check(Lang.keys_shown(menu).is_empty(), "its tab %s: no key left untranslated: %s" % [tab, Lang.keys_shown(menu)])
	s.set_player_speed(4.0)
	s.set_free_build(true)
	s.set_time_boost(10.0)
	_check(await _until(func() -> bool: return me.haste == 4.0 and ses.rules.free_build and is_equal_approx(ses.clock.time_speed, pace * 10.0)),
		"what is switched there takes effect on the server: %s %s %s" % [me.haste, ses.rules.free_build, ses.clock.time_speed])
	# Another one who may cheat (here on the server itself) changes what is everyone's.
	ses.rules.instant_craft = true
	ses.clock.air_pin = s.AIR_TEMPS[2]
	_check(await _until(func() -> bool: return s.instant_craft and s.air_temp == 2), "what another switched for everyone shows on the page")
	s.set_skill_rate(10.0)
	_check(await _until(func() -> bool: return me.skills.rate == 10.0) and ses.rules.instant_craft and ses.rules.free_build
		and ses.clock.air_pin == s.AIR_TEMPS[2] and is_equal_approx(ses.clock.time_speed, pace * 10.0), "and the next switch undoes none of it")
	# The owner's page, as if this game had made the server: the setting, a switch for each player.
	link.hosted = server
	s.testing_unlocked = true
	hud.open_settings("test")
	menu.show_section("server")
	await _frames(1)
	var players: Array = link.cheat_players()
	_check(players.any(func(p: Array) -> bool: return p[0] == "Клиент" and p[2] and p[3])
		and players.any(func(p: Array) -> bool: return p[0] == "Боря" and not p[2]), "the owner sees who is here and who may: %s" % [players])
	var named: Array = menu._cheats_rows().filter(func(r: Variant) -> bool: return r is Dictionary and r.has("player"))
	_check(named.size() == players.size() and Lang.keys_shown(menu).is_empty(), "each with a switch: %s" % [Lang.keys_shown(menu)])
	for r: Dictionary in named:
		if r.player == "Боря":
			r.turns.call(1)
			_check(r.shows.call() == 1 and net.may_cheat(net.accounts.values().filter(func(a) -> bool: return a.name == "Боря")[0].key),
				"a switch turned on lets that player")
			r.turns.call(0)
	link.hosted = null
	s.testing_unlocked = false
	hud.show_testing()
	hud.open_settings("test")
	await _frames(1)
	# Taken away: the window goes, their own switches with it; the world's once nobody may.
	server.command("cheats remove Клиент")
	_check(await _until(func() -> bool: return not s.may_cheat()) and not hud._test_button.visible and not menu.visible
		and me.haste == 1.0 and me.skills.rate == 1.0, "taken away, the window closes and their own switches go")
	_check(ses.rules.free_build, "the world's stay while others may")
	server.command("cheats off")
	_check(await _until(func() -> bool: return not main.rules.free_build and not main.rules.instant_craft) and is_equal_approx(ses.clock.time_speed, pace)
		and ses.clock.air_pin == ses.clock.FREE_AIR, "once nobody may, the world is as the server has it")
	# Permitted again: the page keeps this game's own switches and shows the server's of the world.
	server.command("cheats all")
	_check(await _until(func() -> bool: return me.haste == 4.0 and me.skills.rate == 10.0), "permitted again, their own switches work at once")
	await _wait(0.5)
	_check(await _until(func() -> bool: return not s.free_build and s.time_boost == 1.0) and not ses.rules.free_build
		and is_equal_approx(ses.clock.time_speed, pace), "the world's wait for a tap: %s %s, %s %s"
		% [s.free_build, s.time_boost, ses.rules.free_build, ses.clock.time_speed / pace])
	s.reset_test()
	_check(await _until(func() -> bool: return me.haste == 1.0) and s.player_speed == 1.0, "«По умолчанию» puts them back")
	server.command("cheats off")
	await _until(func() -> bool: return not s.may_cheat())


## Things known from afar (Placed.far_record) and then told in full are drawn as they are, each in its place, still and
## silent (RemotePlaced.renewed, Props._follow_renewed); what looks as it did is not drawn again.
func _told_in_full() -> void:
	var feet := Vector3i((main.player.position / WorldData.CELL).floor())
	var store := Placed.new()
	store.world = WorldData.new(40, Vector2i(16, 16))
	store.read_footprints()
	var door: Dictionary = store.put("tools:door", feet + Vector3i(5, 6, 0), {"open": true})
	var fire: Dictionary = store.put("core:campfire", feet + Vector3i(5, 6, 4), {"lit": true, "fuel": 40.0})
	var table: Dictionary = store.put("tools:table", feet + Vector3i(9, 6, 0), {"top": ["tools:gold_goblet"]})
	var post: Dictionary = store.put("tools:sign", feet + Vector3i(9, 6, 4), {"text": "Yard"})
	var torch: Dictionary = store.put_light("tools:torch", feet + Vector3i(12, 6, 0))
	var things := [door, fire, table, post]
	main.placed.take_props(things.map(func(e: Dictionary) -> Dictionary: return Placed.far_record(e, false)), false)
	_check(await _until(func() -> bool: return main.props._renewed.is_empty(), 10.0), "what comes with its land is drawn in a few frames")
	var node := func(e: Dictionary) -> Node: return main.props._nodes.get(e.cell)
	var model := func(e: Dictionary) -> bool: return node.call(e).get_meta("cut_model") == main.props._model_of(e, int(e.turn))
	var own: Array = things.map(func(e: Dictionary) -> Dictionary: return main.placed.at(e.cell))
	_check([door, table, post].all(func(e: Dictionary) -> bool: return node.call(e) != null) and not own[0].open and model.call(own[0])
		and not model.call(door) and main.props._fires[fire.cell].fire == null and main.placed.lights.all(func(e: Dictionary) -> bool: return e.cell != torch.cell),
		"what is known from afar is drawn: a shut door, a bare table, a cold fire, no torch")
	var was: Array = [door, table, post].map(node)
	main.placed.take_props((things + [torch]).map(Placed.record), false)
	_check(await _until(func() -> bool: return main.props._renewed.is_empty(), 10.0), "what was told in full is drawn in a few frames")
	_check(own[0].open and model.call(own[0]) and model.call(own[2]) and own[2].top[0] == "tools:gold_goblet"
		and main.props._fires[fire.cell].fire != null and main.placed.lights.any(func(e: Dictionary) -> bool: return e.cell == torch.cell),
		"told in full, the door stands open, the goblet is on the table, the fire burns and the torch is there")
	_check(node.call(door) != was[0] and node.call(table) != was[1] and node.call(post) == was[2]
		and [door, table, post].all(func(e: Dictionary) -> bool: return node.call(e).position.is_equal_approx(main.props._rest(e))),
		"each at once in its place, the sign, which looked so before, is not drawn again")
	# A mat by a double door has its north-west cell (Placed.key_at): each has its own picture, and one taken leaves the other's.
	var wide: Dictionary = store.put("tools:door_2x2", feet + Vector3i(5, 6, 8), {"turn": 1})
	var mat: Dictionary = store.put("tools:stool", wide.cell)
	main.placed.take_props([wide, mat].map(Placed.record), false)
	var drawn := func(e: Dictionary) -> String:
		var n: Node = main.props._nodes.get(e.key)
		return n.get_meta("thing", "") if n != null else ""
	_check(await _until(func() -> bool: return main.props._renewed.is_empty(), 10.0) and drawn.call(wide) == wide.item and drawn.call(mat) == mat.item,
		"a stool by a double door is drawn beside it")
	main.placed.take_open(wide.key, true)
	main.placed.take_gone(mat.key, mat.item)
	_check(main.placed.by_key(wide.key).open and drawn.call(wide) == wide.item and drawn.call(mat) == "", "taken, it leaves the door, open, on the screen")
	main.placed.take_gone(wide.key, wide.item)
	# A beast's home told to be filled: drawn anew when its turn comes, not in the frame that tells of it.
	var heap: Dictionary = store.put("animals:bat_guano", feet + Vector3i(5, 6, 8))
	main.placed.take_props([Placed.record(heap)], false)
	_check(await _until(func() -> bool: return main.props._renewed.is_empty(), 10.0) and drawn.call(heap) == heap.item, "a bats' heap is drawn")
	var bare: Node = node.call(heap)
	heap.items.add("animals:guano", 6)
	main.placed.take_chest(heap.key, Placed.told_items(heap))
	_check(node.call(heap) == bare and not main.props._renewed.is_empty(), "told to be full, it waits its turn")
	_check(await _until(func() -> bool: return main.props._renewed.is_empty(), 10.0) and node.call(heap) != bare
		and main.props._held_look(main.placed.by_key(heap.key))[0] == 3 and node.call(heap).get_meta("cut_model") == main.props._model_of(main.placed.by_key(heap.key), int(heap.turn)),
		"and is drawn full")
	main.placed.take_gone(heap.key, heap.item)
	# The contour switched off and on in the settings: things, lights, a fire's logs and what lies on the ground take meshes
	# without it and with it.
	var near: Vector3 = main.player.position + Vector3(1.0, 0.0, 1.0)
	var key := WorldData.chunk_key(floori(near.x / WorldData.CELL), floori(near.z / WorldData.CELL))
	var apple: Array = main.world.add_drop("plants:apple", near, PI / 4.0)
	main.props.show_drops(key, true)
	var lying := func() -> MeshInstance3D: return main.props.drop_nodes[key][-1]
	var lines := func() -> Array:
		return [node.call(door), node.call(table), node.call(torch), main.props._fires[fire.cell].model, lying.call()].map(func(n: MeshInstance3D) -> bool:
			return Array(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]).any(func(uv2: Vector2) -> bool:
				return (int(uv2.x) / 16384) & MeshFaces.CONTOUR != 0))
	var before: Array = lines.call()
	main.settings.set_value("contour", false)
	_check(await _until(func() -> bool: return not main.props.redressing(), 10.0) and before == [true, true, true, true, true]
		and lines.call() == [false, false, false, false, false], "the contour switched off, what is drawn is drawn without it: %s" % [lines.call()])
	main.settings.set_value("contour", true)
	_check(await _until(func() -> bool: return not main.props.redressing(), 10.0) and lines.call() == before and own[0].open and model.call(own[0]),
		"and with it once it is on again")
	# In the heat all of it is drawn of whole faces, then of merged ones again.
	var corners := func() -> Array:
		return [node.call(door), node.call(table), lying.call()].map(func(n: MeshInstance3D) -> int: return n.mesh.surface_get_array_len(0))
	var merged: Array = corners.call()
	main.props.unmerged = true
	_check(await _until(func() -> bool: return not main.props.redressing(), 10.0)
		and range(3).all(func(i: int) -> bool: return corners.call()[i] > merged[i]), "in the heat it is drawn unmerged: %s, %s" % [merged, corners.call()])
	main.props.unmerged = false
	_check(await _until(func() -> bool: return not main.props.redressing(), 10.0) and corners.call() == merged, "and merged once it is over")
	main.world.drops_at(key).erase(apple)
	main.props.show_drops(key, true)
	for e: Dictionary in things + [torch]:
		main.placed.take_gone(e.cell, e.item)
	await _frames(2)
	_check(things.all(func(e: Dictionary) -> bool: return node.call(e) == null), "taken out of the world they are gone from the screen")


## Play begins on the server joined (Hud.greet; save_test sees the main menu's closing call it, there is no menu
## here): its card comes by itself with its message and its rules (EntryCards), then only when one of them changed; else
## the message is a line of the chat. A change made while the player is here is told in the chat at once.
func _greeted() -> void:
	var hud = main.hud
	var list = main.link.ServerList
	var url: String = main.link.join_url
	# A run of before may have left this address seen.
	list.set_seen(url, "")
	var heard := func(part: String) -> int:
		return hud.chat.lines.filter(func(l: Dictionary) -> bool: return l.text.contains(part)).size()
	# As if the loading had just gone once more.
	var again := func() -> void:
		hud._greeted = false
		hud.greet()
	# The card that comes over the game, null with none waiting.
	var shown := func() -> Control:
		await _until(func() -> bool: return hud.cards.card != null or not hud.cards.waits("server_rules"))
		return hud.cards.card
	_check(await _until(func() -> bool: return main.team.protected > 0), "the player is told how long they are safe as a newcomer")
	hud.greet()
	var card = await shown.call()
	_check(card is ServerCard and card.title == server.config.title and card.motd == server.config.motd and card.rules and not card.fresh
		and card.pvp == server.session.rules.pvp and card.newcomer == server.session.rules.newcomer_minutes and card.mine,
		"the first time its card comes: the name, the message and the rules")
	_check(list.seen(url) == "", "which is not seen until the player closes it")
	hud.toggle_bag()
	await _frames(3)
	_check(hud.cards.card == null and list.seen(url) == "", "a window over it puts it away unread")
	hud.toggle_bag()
	card = await shown.call()
	_check(card is ServerCard and card.rules, "and it comes back after")
	card.close()
	var says := ServerCard.stamp(server.config.title, card.pvp, card.newcomer, card.motd, card.circle)
	_check(hud.cards.card == null and list.seen(url) == says, "closed, it is kept as seen")
	_check(hud._toasts_due.has("[server_rules_again]"), "and the first time a toast says where it is")
	hud.greet()
	_check(await shown.call() == null and heard.call("Склад у моста") == 0, "it greets once a game")
	again.call()
	_check(await shown.call() == null and heard.call("Добро пожаловать Склад у моста") == 1,
		"come back with nothing new, the player has the message in the chat")
	# A quick tunnel started anew: another address, the same words.
	list.set_seen(url, "")
	list.set_seen("wss://of-before.trycloudflare.com:443", says)
	again.call()
	_check(await shown.call() == null and list.seen(url) == says, "nor does it come at a new address of the same server")
	list.set_seen("wss://of-before.trycloudflare.com:443", "")
	main.link.returned = true
	again.call()
	_check(heard.call("Добро пожаловать Склад у моста") == 2, "the message is not told again when the connection was only lost for a while")
	main.link.returned = false
	server.config.motd = "Склад переехал"
	_check(await _until(func() -> bool: return heard.call("Склад переехал") == 1), "a message changed meanwhile is told in the chat")
	again.call()
	card = await shown.call()
	_check(card is ServerCard and not card.rules and card.fresh and card.motd == "Склад переехал", "and comes on the card next time, without the rules")
	card.close()
	_check(not hud._toasts_due.has("[server_rules_again]"), "where it is, is said once")
	var was: String = server.session.rules.pvp
	server.session.rules.pvp = "all" if was != "all" else "land"
	var line := Lang.f("[server_rules_changed]", [Lang.t(ServerWords.heading(server.session.rules.pvp))])
	_check(await _until(func() -> bool: return heard.call(line) == 1 and main.rules.pvp == server.session.rules.pvp), "other rules of the fights are told in the chat")
	again.call()
	card = await shown.call()
	_check(card is ServerCard and card.rules and not card.fresh and card.pvp == server.session.rules.pvp, "and come on the card next time")
	card.close()
	server.session.rules.pvp = was
	server.config.motd = "Добро пожаловать\nСклад у моста"
	await _until(func() -> bool: return main.rules.pvp == was and main.link.motd == server.config.motd)
	# What a death takes (Rules.death_loss) is a rule of the card too.
	server.session.rules.death_loss = "nothing"
	line = Lang.f("[server_loss_changed]", [Lang.t(ServerWords.LOSSES.nothing)])
	_check(await _until(func() -> bool: return heard.call(line) == 1 and main.rules.death_loss == "nothing"), "another loss at a death is told in the chat")
	again.call()
	card = await shown.call()
	_check(card is ServerCard and card.rules and card.loss == "nothing", "and comes on the card next time")
	card.close()
	server.session.rules.death_loss = "bag"
	await _until(func() -> bool: return main.rules.death_loss == "bag")
	# The button that opens it by hand, on every door of the way to it a dot while it is new (kit.md, «Dots»).
	NewsMarks.path = "user://test_news.cfg"
	NewsMarks.marks = {"team/server_rules": ["new", Time.get_date_string_from_system(true)]}
	var file := ConfigFile.new()
	file.set_value("news", "start", "2026-01-01")
	file.save(NewsMarks.path)
	NewsMarks.forget()
	hud.paint_news()
	_check(Dot.shown(hud._bag_button) == ["new"], "what is new on the tab «Команда»: a dot on the bag's button")
	hud.bag.show_tab("bag")
	hud.toggle_bag()
	_check(Dot.shown(hud._bag_button).is_empty() and Dot.shown(hud.bag._team_tab) == ["new"], "the bag open, it stands on the tab")
	hud.bag.show_tab("team")
	var button: Button = hud.bag.team_page.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == "[server_rules_and_message]")[0]
	_check(Dot.shown(hud.bag._team_tab).is_empty() and Dot.lit_in(button) == "new", "the tab open, the button itself is lit")
	button.pressed.emit()
	card = await shown.call()
	_check(card is ServerCard and card.rules and not hud.bag.visible, "the button of the tab «Команда» opens it whole, the bag gone")
	_check(Dot.shown(hud._bag_button).is_empty(), "pressed, nothing leads to it any more")
	hud.cards.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NewsMarks.path))
	NewsMarks.path = NewsMarks.PATH
	NewsMarks.marks = NewsMarks.MARKS
	NewsMarks.forget()


## The bag keeps itself in order over a socket too (InventoryWindow.sort_bag): the game sorts its copy at once and names
## the slots as the server has them by the time it hears of them. What the server told before it did the sort is put in
## order as it comes, and the chosen stack is found in it.
func _run_bag_order() -> void:
	var hud = main.hud
	var bag = hud.bag
	var who = server.session.players.filter(func(p) -> bool: return p.id == main.character.id)[0]
	var inv = who.inventory
	var own = main.character.inventory
	var had: Dictionary = inv.to_dict()
	var row: int = inv.HOTBAR
	var last: int = inv.slots.size() - 1
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	var pick := "tools:stone_pickaxe"
	hud.bag.show_tab("bag")
	if not bag.visible:
		hud.toggle_bag()
	inv.slots.fill(null)
	inv.slots[row + 2] = [stone, 9]
	inv.changed.emit()
	var same := func() -> bool: return own.slots == inv.slots and bag._sorts == 0
	_check(await _until(func() -> bool: return same.call() and inv.slots[row] == [stone, 9]), "the server sorts the bag as the game asks: %s" % [inv.slots])
	bag.tap_slot(row)
	# A tool comes, and as soon as the game has it in its place, another, told before the server hears of the sort.
	inv.slots[last] = [axe, 1]
	inv.changed.emit()
	await _until(func() -> bool: return bag._sorts > 0)
	_check(own.slots[row][0] == axe and own.slots[row + 1] == [stone, 9] and bag._at == row + 1 and inv.slots[row] == [stone, 9],
		"the game has it in its place before the server does: %s, there %s" % [own.slots, inv.slots])
	inv.slots[last - 1] = [pick, 1]
	inv.changed.emit()
	net.flush()
	var told: Array = inv.slots.duplicate(true)
	await _until(func() -> bool: return own.count(pick) == 1)
	_check(told[row] == [stone, 9] and own.slots[row + 2] == [stone, 9] and bag._at == row + 2 and own.slots.slice(row, row + 2).has([pick, 1]),
		"and what was told before the sort is put in order as it comes, the chosen stack found: %s, told as %s" % [own.slots, told])
	_check(await _until(same) and bag._at == row + 2 and own.slots[row + 2] == [stone, 9], "the server's bag comes to the same: %s" % [inv.slots])
	# Asked right behind a sort, a slot is the one the player sees.
	inv.slots[last] = ["tools:chest", 1]
	inv.changed.emit()
	await _until(func() -> bool: return bag._sorts > 0)
	bag._throw(2)
	_check(await _until(func() -> bool: return inv.count(stone) == 7 and same.call()) and inv.count("tools:chest") == 1 and inv.count(axe) == 1 and inv.count(pick) == 1,
		"two of the chosen stack go, asked right behind the sort: %s" % [inv.slots])
	bag.let_go()
	# What comes right behind the server's sort is told with it, out of its place.
	inv.slots[last] = ["materials:cord", 2]
	inv.changed.emit()
	await _until(func() -> bool: return bag._sorts > 0)
	inv.changed.connect(func() -> void: inv.slots[last] = ["resources:flint", 3], CONNECT_ONE_SHOT)
	_check(await _until(func() -> bool: return inv.count("resources:flint") == 3 and same.call()) and inv.slots[last] == null,
		"what comes with the sort is put in its place on both sides: %s, there %s" % [own.slots, inv.slots])
	# Laid by hand right behind a sort, a stack is not sorted away again.
	inv.slots[last] = ["resources:fiber", 5]
	inv.changed.emit()
	await _until(func() -> bool: return bag._sorts > 0)
	var laid: Array = own.slots[row]
	bag._put(own, row, own, last)
	_check(await _until(func() -> bool: return inv.slots[last] == laid and same.call()) and not bag.switches.sorts() and inv.slots[row] == null,
		"a stack laid by hand right behind a sort stays where it was laid: %s, there %s" % [own.slots, inv.slots])
	main.settings.set_bag_switch("auto", 1)
	hud.toggle_bag()
	inv.from_dict(had)
	await _until(same)


## The map of a server's world is kept on the player's device (MapKeeper; decision 245): on this first visit it is
## empty and fills as the land comes; what another set down in sight is told with its chunk, and the chunk is told whole.
func _run_map_kept() -> void:
	if not main.ready_to_play:
		return
	var keeper = main.map_keeper
	_check(keeper.store != null and keeper.store.dir == ROOT + "_maps/" + net.map_name(Seal.name_of(Seal.public_of(PlayerKey.mine()))),
		"the game keeps its map under the name the server gave: %s" % (keeper.store.dir if keeper.store != null else ""))
	their_chest = Vector3i((main.player.position / WorldData.CELL).floor()) + Vector3i(4, 3, 4)
	their_chunk = WorldData.chunk_key(their_chest.x, their_chest.z)
	_check(await _until(func() -> bool: return main.seen._told.has(their_chunk) and main.hud.minimap.has_chunk(their_chunk)),
		"the land round the player is told whole and is on the map")
	server.session.placed.put("tools:chest", their_chest, {"by": 2})
	_check(await _until(func() -> bool: return not main.placed.at(their_chest).is_empty()), "another player's chest is told of")
	main.markers.add(Vector2i(their_chest.x, their_chest.z), 2, "home", "Дом")
	main.markers.set_shared(0, true)
	_check(await _until(func() -> bool: return server.session.teams.shared.has(3)), "a marker shown to the team is told to the server")
	_check(main.seen.things.is_empty(), "nothing is remembered of earlier visits on the first one")


## The game in the same world again, its server started anew at another address: the map is there before the server
## tells anything of the world, with the chest Боря took away meanwhile, until the land it stood on is told whole.
func _map_back() -> void:
	server.session.placed._forget(server.session.placed.at(their_chest))
	var game := _game_at(MOVED)
	var again := func() -> bool: return not ServerLink.pending_mods.is_empty()
	var joined := func() -> bool: return game.map_keeper.store != null or game.link.join_error != ""
	await _until(func() -> bool: return joined.call() or again.call(), 60.0)
	if again.call():
		# The saved world lists its bundles in its own way: the scene starts again with them (Main.restart, no scene here).
		root.remove_child(game)
		game.free()
		game = _game_at(MOVED)
	_check(await _until(func() -> bool: return game.map_keeper.store != null or game.link.join_error != "", 60.0) and game.link.join_error == "",
		"the game joins at the new address: %s" % game.link.join_error)
	var minimap = game.hud.minimap
	_check(minimap.has_chunk(their_chunk) and game.world == null and game.trail.cells.size() > 0,
		"the land explored is on the map before any comes: %d regions" % minimap.regions.size())
	_check(game.markers.count() == 1 and game.markers.list[0].name == "Дом" and game.markers.list[0].shared, "the player's marker too")
	_check(game.seen.things.get(their_chunk, []).any(func(t: Array) -> bool: return t == ["tools:chest", their_chest, 2]),
		"and the chest another set down there: %s" % [game.seen.things.get(their_chunk)])
	_check(await _until(func() -> bool: return game.ready_to_play or game.link.join_error != "", 180.0) and game.link.join_error == "", "the world is laid out")
	_check(await _until(func() -> bool: return game.seen._told.has(their_chunk)) and not game.seen.things.has(their_chunk)
		and not game.seen.shown()[0].any(func(m: Array) -> bool: return m[0] == Vector2i(their_chest.x + 1, their_chest.z + 1)),
		"which is gone from the map once its land is told: %s" % [game.seen.things.get(their_chunk)])
	await _until(func() -> bool: return game.team._shared_sent != null)
	await _frames(5)
	_check(server.session.teams.shared.get(3, []).size() == 1, "the marker is still shown to the team: %s" % [server.session.teams.shared])
	game.link.socket.leave()
	await _until(func() -> bool: return game.link.socket.ended)
	root.remove_child(game)
	game.free()


func _run_game_leaves() -> void:
	# The game leaves as the menu's exit does: a goodbye, then the scene goes.
	var maps: WorldStore = main.map_keeper.store
	if maps != null:
		DirAccess.remove_absolute(maps.dir + "/" + MapKeeper.MARKS)
	main.link.socket.leave()
	_check(await _until(func() -> bool: return main.link.socket.ended and net.online() == 2), "the game's goodbye closes its connection")
	_check(maps != null and not maps.read_json(MapKeeper.MARKS).is_empty() and maps.read_var(MapKeeper.SEEN) is Dictionary,
		"its map is written by then")
	var game_account = net.accounts.values().filter(func(a) -> bool: return a.id == 3)
	_check(game_account.size() == 1 and game_account[0].linger == net.LINGER, "out of its land its character waits")
	game_account[0].left_at -= net.LINGER
	_check(await _until(func() -> bool: return server.session.players.size() == 2), "and then leaves the world")
	_check(await _until(func() -> bool: return back.of(Protocol.PERSON_GONE).any(func(e: Array) -> bool: return e[1] == [3])),
		"and the others are told it went")
	root.remove_child(main)
	main.free()


func _run_goodbye() -> void:
	# A goodbye: out of their land the character waits; the host's say, kick and stop.
	borya.socket.leave()
	_check(await _until(func() -> bool: return net.online() == 1), "a goodbye closes the connection")
	var borya_account = net.accounts.values().filter(func(a) -> bool: return a.id == 2)
	_check(borya_account.size() == 1 and borya_account[0].linger == net.LINGER, "after a goodbye out of their land the character waits")
	borya_account[0].left_at -= net.LINGER
	_check(await _until(func() -> bool: return server.session.players.size() == 1), "and so does Боря's")
	server.command("say всем привет")
	_check(await _until(func() -> bool: return back.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1].slice(0, 3) == [0, "[server_name]", "всем привет"])),
		"say reaches the players' chat from the server")
	server.session.players[0].finds.left = {"resources:flint": 1.25}
	server.session.players[0].album.add_parts("core:bear", 5, 3)
	server.session.players[0].album.make("core:bear", 0)
	_check(server.command("kick Аня").contains("Аня"), "kick names the player")
	_check(await _until(func() -> bool: return back.socket.ended) and back.socket.close_code == 4001
		and back.of(Protocol.KICK).size() == 1 and server.session.players.is_empty(),
		"a kicked player is told, closed with 4001 and out of the world (code %d, kicks %d, players %d)"
		% [back.socket.close_code, back.of(Protocol.KICK).size(), server.session.players.size()])
	_check(server.command("nothing").contains("help"), "an unknown command says where the list is")
	# A leave is not a save of its own: the record waits for the next one, soon (NET-4).
	var saves_then: int = server.saves.saves
	_check(server.saves.read_player(anya.key).get("name") == "Аня", "a player who left is kept as they left until the next save")
	_check(await _until(func() -> bool: return server.saves.saves > saves_then), "which comes soon after the leave")
	_check(server.saves != null and server.saves.saves > 0, "the world is saved as it goes (%d saves)" % (server.saves.saves if server.saves != null else 0))
	var anya_file := ServerStore.player_file(anya.key)
	_check(server.store.read_json(anya_file).get("name") == "Аня", "a player who leaves is saved")
	var anya_looks: Variant = server.store.read_json(anya_file).get("character", {}).get("looks")
	_check(anya_looks is Dictionary and Looks.clean(anya_looks) == Looks.default_look(),
		"their looks are saved with them, the default's when they came with none (%s)" % [anya_looks])
	var dug_at: int = server.session.world.get_cell(ground.x, ground.y, ground.z)
	var things: int = server.session.placed.things.size() - server.session.placed.lairs.size()
	var dir: String = server.store.dir
	server.command("stop")
	_check(net.stopping and not net.listening, "stop closes the port")
	_check(await _until(func() -> bool: return net.done()), "and the connections")
	_check(await _until(func() -> bool: return not FileAccess.file_exists(dir.path_join(RunMark.FILE))),
		"a stop takes the mark of the run away (backlog 2п item 2)")
	var late := _bot("Поздний")
	_check(await _until(func() -> bool: return late.socket.ended, 5.0) and not late.reply.done,
		"nobody comes in after stop")
	root.remove_child(server)
	server.free()
	await _restart(ground, dug_at, things, dir)
	await _typed()
	await _tunnel()
	await _hosted()
	await _own_world(dir)
	# That world is the one chosen in the menu from here on.
	WorldStore.erase_dir(dir)
	DirAccess.rename_absolute(dir + "-own", dir)
	_check(await _until(func() -> bool: return fallen, 90.0), "the servers that fail have failed by now (_apart_falls)")
	await _apart(dir)
	await _handed_over(dir)
	root.remove_child(ApartServer.one)
	ApartServer.one.free()
	ApartServer.one = null
	await _game_takes_mods()
	_check(Lang.missed.is_empty(), "every text shown has its English: %s" % [Lang.missed])
	_finish()


## The server again over the world it saved (С4): a save cut off (files left beside
## their place) is cleaned away, the world is the one left (the cell dug, the things
## placed), and Аня comes back to her character as it was, with the same number, though the
## address is another one now (decision 245); Боря, whose record is named after the key a server
## of before protocol 16 gave him, comes back too; a new player gets the next number, even after
## a single player's save of the world lost "next_player".
func _restart(ground: Vector3i, dug_at: int, things: int, dir: String) -> void:
	# Saved in single player before WA-020 was fixed: the next player's number was lost.
	_check(FileAccess.file_exists(dir + "/" + WorldStore.BACKUP), "a save keeps the world.json before it (world.json.bak)")
	var meta := WorldStore.read_json_at(dir + "/" + WorldStore.WORLD)
	meta.erase("next_player")
	# world.json cut off, its backup good (audit DATA-4): the world opens from the backup.
	WorldStore.write_json_at(dir + "/" + WorldStore.BACKUP, meta)
	var cut := FileAccess.open(dir + "/" + WorldStore.WORLD, FileAccess.WRITE)
	cut.store_string("{\"format\": 1, \"seed")
	cut.close()
	WorldStore.write_json_beside(dir + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 99})
	WorldStore.write_json_beside(dir + "/" + ServerStore.player_file(anya.key), {"format": 1, "id": 7, "name": "ложь"})
	var given := "0123456789abcdef0123456789abcdef"
	var old_file := dir + "/" + ServerStore.player_file(Server.kept(given))
	_check(DirAccess.rename_absolute(dir + "/" + ServerStore.player_file(borya.key), old_file) == OK, "Боря's record is there to come back to")
	# The run before crashed: its mark is still there.
	var mark := FileAccess.open(dir.path_join(RunMark.FILE), FileAccess.WRITE)
	mark.store_string(JSON.stringify({"started": "2026-12-21 10:00:00", "build": "0.6.1", "pid": 1.0}))
	mark.close()
	server = load("res://scenes/server.tscn").instantiate()
	server.config.port = MOVED
	server.config.password = PASSWORD
	server.config.console = false
	server.config.seed_value = 5
	server.config.settings = LEVEL_LAND.duplicate()
	server.config.world = ""
	server.quit_on_stop = false
	root.add_child(server)
	await _until(func() -> bool: return server.server != null)
	var net = server.server
	_check(server.had_save and server.seed_value == 5 and not FileAccess.file_exists(dir + "/" + WorldStore.WORLD + ".tmp"),
		"the server opens the world it saved, from world.json.bak when world.json is cut off; what a save cut off left is cleaned away")
	_check(server.run_mark.found.get("started") == "2026-12-21 10:00:00"
		and server.log_lines.any(func(l: String) -> bool: return l.contains("2026-12-21 10:00:00") and l.contains("without a stop"))
		and server.log_lines.any(func(l: String) -> bool: return l.contains("as it was saved at")),
		"a mark left by the run before says it was cut short, in the log and the window, and when the world was saved")
	_check(FileAccess.get_file_as_string(dir.path_join(RunMark.FILE)).contains(str(OS.get_process_id())),
		"and this run's mark takes its place")
	_check(server.session.world.get_cell(ground.x, ground.y, ground.z) == dug_at and server.session.placed.things.size() - server.session.placed.lairs.size() == things,
		"the cell dug and the things placed, but for the homes of beasts, are as they were (%d things)" % server.session.placed.things.size())
	var fight_log = server.session.fight_log
	_check(fight_log.deaths.size() == 1 and fight_log.deaths[0].whom == "Боря" and fight_log.counts[3].killed == 1 and fight_log.counts[3].time > 0.0,
		"so is the journal of the fights: %s" % [fight_log.deaths])
	var start: Vector2 = server.session.peace.spots[0]
	_check(meta.get("start") == [start.x, start.y] and Vector2(server.spawn.x, server.spawn.z).distance_to(start * WorldData.CELL) < 1.0
		and server.session.peace.spots.size() == 3, "the world starts where it did, its campfire and chest known for the start's: %s" % [meta.get("start")])
	var p: Array = WorldStore.read_json_at(dir + "/" + ServerStore.player_file(anya.key)).get("position", [0, 0, 0])
	var left_at := Vector3(p[0], p[1], p[2])
	var again := _bot("Аня", anya.device, PASSWORD, MOVED)
	_check(await _until(func() -> bool: return again.reply.done) and again.reply.value.get("ok") == true
		and again.reply.value.get("id") == 1, "Аня comes back after the restart, at another address: %s" % [again.reply.value])
	var who = server.session.players[0] if not server.session.players.is_empty() else null
	_check(who != null and who.inventory.count("resources:branch") >= 3 and again.reply.value.get("at") == left_at,
		"to her character as it was: the branches in the bag, the body where it was left (%s, %s)"
		% [who.inventory.count("resources:branch") if who != null else -1, again.reply.value.get("at")])
	_check(who != null and who.finds.left == {"resources:flint": 1.25}, "with what was left until the next finds")
	_check(who != null and who.album.of("core:bear") == [1, 1, 0, 0, 0, 0, 1, 3], "with their album of cards: %s" % [
		who.album.of("core:bear") if who != null else []])
	# The key was given at an address long gone, and others at other servers.
	var moved := _bot("Боря", null, PASSWORD, MOVED, {}, ["f".repeat(32), given])
	_check(await _until(func() -> bool: return moved.reply.done) and moved.reply.value.get("ok") == true and moved.reply.value.get("id") == 2,
		"Боря comes back to his character by the key a server gave him before protocol 16: %s" % [moved.reply.value])
	_check(FileAccess.file_exists(dir + "/" + ServerStore.player_file(moved.key)) and not FileAccess.file_exists(old_file),
		"which is his device's from now on")
	var late := _bot("Чужой", null, PASSWORD, MOVED, {}, [given])
	_check(await _until(func() -> bool: return late.reply.done) and late.reply.value.get("ok") == true and late.reply.value.get("id") == 4,
		"and no other's: whoever comes with that key later is new (%s)" % [late.reply.value.get("id")])
	var newcomer := _bot("Новый", null, PASSWORD, MOVED)
	_check(await _until(func() -> bool: return newcomer.reply.done) and newcomer.reply.value.get("id") == 5,
		"a new player gets the next number, past every player saved even when the world lost it (%s)" % [newcomer.reply.value.get("id")])
	_check(net.role_of(anya.key) == Server.ROLE_PLAYER, "nobody made this server in the game")
	net.make_host(1)
	_check(net.role_of(anya.key) == Server.ROLE_OWNER, "whoever did is its owner")
	await _crafts_away(again, who)
	await _map_back()
	server.command("stop")
	await _until(func() -> bool: return net.done())
	root.remove_child(server)
	server.free()
	await _copied(dir)


## The craft queue goes on without its player (AwayWork, decision 245): `b` leaves with cords begun, the server runs on
## for a minute, and they are made when the player is back, told in one line. `who` is their character.
func _crafts_away(b: Bot, who) -> void:
	var net = server.server
	var cord := "materials:cord"
	var had: int = who.inventory.count(cord)
	who.inventory.add("resources:fiber", 9)
	var asked = b.socket.net.request(Protocol.CRAFT, [cord, 3])
	_check(await _until(func() -> bool: return asked.done) and asked.value == 3, "three cords are queued: %s" % [asked.value])
	b.socket.leave()
	var account = net.accounts[b.key]
	_check(await _until(func() -> bool: return account.peer == null), "their player leaves")
	account.left_at -= net.LINGER
	_check(await _until(func() -> bool: return not server.session.players.has(who)), "and is out of the world")
	var clock = server.session.clock
	var kept: Dictionary = server.saves.read_player(b.key).get("crafting", {})
	_check(not kept.get("jobs", []).is_empty() and absf(kept.get("up_to", -1.0) - clock.ran) < 1.0,
		"the queue is kept with the second it was worked on: %s, the world's %.2f" % [kept.get("up_to"), clock.ran])
	clock.ran += 60.0
	var back := _bot("Аня", b.device, PASSWORD, MOVED)
	_check(await _until(func() -> bool: return back.of(Protocol.SAY).any(func(e: Array) -> bool: return e[1][0].contains("[made_while_away]"))),
		"back, they are told what was made: %s" % [back.of(Protocol.SAY).map(func(e: Array) -> String: return Lang.t(e[1][0]))])
	var again = server.session.players.filter(func(p) -> bool: return p.id == 1)
	_check(again.size() == 1 and again[0].inventory.count(cord) == had + 3 and back.of(Protocol.SHOP)[-1][1].queue.jobs.is_empty()
		and back.of(Protocol.MADE).is_empty(), "and have it in the bag, the queue done, with no sound of each: %s" % [back.of(Protocol.MADE)])


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))


## A copy of the world's folder `dir`, opened by a friend on another computer (decision 245): Аня comes in to her
## own character there too.
func _copied(dir: String) -> void:
	var copy := dir + "-copy"
	_copy_dir(dir, copy)
	server = load("res://scenes/server.tscn").instantiate()
	server.config.port = MOVED + 1
	server.config.password = ""
	server.config.console = false
	server.config.world = copy
	server.quit_on_stop = false
	root.add_child(server)
	await _until(func() -> bool: return server.server != null)
	var again := _bot("Аня", anya.device, "", MOVED + 1)
	_check(server.had_save and server.store.dir == copy and await _until(func() -> bool: return again.reply.done)
		and again.reply.value.get("ok") == true and again.reply.value.get("id") == 1
		and server.session.players[0].inventory.count("resources:branch") >= 3,
		"in a copy of the world Аня comes in to her own character: %s" % [again.reply.value])
	_check(again.reply.value.get("map") == w.map, "and her game finds its map of the world there")
	_check(server.server.role_of(anya.key) == Server.ROLE_OWNER, "and as its owner")
	var net = server.server
	server.command("stop")
	await _until(func() -> bool: return net.done())
	root.remove_child(server)
	server.free()


## A copy of the world's folder `dir` with two characters of this game's player, of before a world had one (decision 245,
## OwnPlayer): the one played alone, whose record says nothing of whose it is, and the one the server kept. Once it is
## said who goes on, the game makes a server of the world and comes in as that one, by one number for the land of both
## and with the hands it had alone; what the game did with them there goes home with the character.
func _own_world(dir: String) -> void:
	var own := dir + "-own"
	_copy_dir(dir, own)
	# The server of before protocol 32 kept them by this device's key, not by the code this game joined it with above.
	var before := Server.KEPT + Seal.name_of(Seal.public_of(PlayerKey.mine()))
	var me: String = PlayerCode.names()[0]
	DirAccess.remove_absolute(own + "/" + ServerStore.player_file(me))
	var kept := WorldStore.read_json_at(own + "/" + ServerStore.player_file(anya.key))
	kept.merge({"id": 3, "name": "Клиент"}, true)
	WorldStore.write_json_at(own + "/" + ServerStore.player_file(before), kept)
	var alone := kept.duplicate(true)
	for part: String in ["id", "name", "saved"]:
		alone.erase(part)
	alone.inventory.slots = [["tools:stone_axe", 1], ["resources:branch", 7]]
	alone.hands = {"hands": ["tools:stone_axe", ""], "active": 0}
	WorldStore.write_json_at(own + "/" + OwnPlayer.FILE, alone)
	var world := WorldStore.read_json_at(own + "/" + WorldStore.WORLD)
	var at: Array = alone.position.map(func(v: float) -> int: return floori(v / WorldData.CELL))
	world.territory = {"claims": [{"id": 1, "center": at, "by": 0, "name": ""}, {"id": 2, "center": [at[0] + 40, at[1], at[2]], "by": 3, "name": "Клиент"}], "next": 3}
	WorldStore.write_json_at(own + "/" + WorldStore.WORLD, world)
	_check(OwnPlayer.look(own, [me, before]).ask and OwnPlayer.choose(own, [me, before], "single"), "of two characters the one played alone goes on")
	ServerLink.host_ask = {"title": "Дача", "port": HOME, "max_players": 4, "password": "", "world": own, "player": "Вика", "lan": false}
	main = load("res://scenes/main.tscn").instantiate()
	main.skip_setup = true
	root.add_child(main)
	_check(await _until(func() -> bool: return main.ready_to_play or main.link.join_error != "", 180.0) and main.link.join_error == "",
		"the game makes a server of the world and comes in: %s %s" % [main.link.host_error, main.link.join_error])
	var node: Node = ServerLink.hosted
	if node == null or not main.ready_to_play:
		return
	_check(main.link.my_id() == 3 and node.server.next_id > 5 and node.server.is_host(me), "as the world's own character, by the number met there: %d" % main.link.my_id())
	_check(main.character.count("resources:branch") == 7 and main.controls.held() == "tools:stone_axe",
		"with the bag and the hands they had alone (%s)" % [main.controls.to_dict()])
	var claims: Array = main.land.copy.claims.values()
	_check(claims.size() == 2 and claims.all(func(c: Dictionary) -> bool: return main.land.own(c) and c.name == "Вика"),
		"the land of both characters is theirs, under their name: %s" % [claims])
	main.controls.hands[0] = "resources:branch"
	root.remove_child(main)
	main.free()
	var said := [false]
	node.stopped.connect(func() -> void: said[0] = true)
	node.command("stop")
	await _until(func() -> bool: return said[0])
	root.remove_child(node)
	node.free()
	ServerLink.hosted = null
	ServerLink.join = {}
	ServerLink.show_host = false
	var home := WorldStore.read_json_at(own + "/" + OwnPlayer.FILE)
	_check(home.get("key") == me and home.get("id") == 3 and home.get("name") == "Вика" and home.get("hands", {}).get("hands") == ["resources:branch", ""],
		"their record goes home with the name and the hands of the server: %s" % [home.keys()])
	_check(FileAccess.file_exists(own + "/players/aside_1.json")
		and [me, before].all(func(k: String) -> bool: return not FileAccess.file_exists(own + "/" + ServerStore.player_file(k))),
		"the other character stays in the folder, and the server kept no second one")


## A stand-in for GitHub: answers each GET with what `gives` has for its path, a turn a `poll`.
class Pages extends RefCounted:
	var gives := {}
	var asked := []
	var _tcp := TCPServer.new()
	var _lines := []

	func _init(port: int) -> void:
		_tcp.listen(port, "127.0.0.1")

	func poll() -> void:
		if _tcp.is_connection_available():
			_lines.append([_tcp.take_connection(), ""])
		for l: Array in _lines.duplicate():
			l[0].poll()
			if l[0].get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_lines.erase(l)
				continue
			var n: int = l[0].get_available_bytes()
			if n > 0:
				l[1] += l[0].get_utf8_string(n)
			if l[1].contains("\r\n\r\n"):
				var path: String = l[1].get_slice(" ", 1)
				asked.append(path)
				var body: PackedByteArray = gives.get(path, PackedByteArray())
				l[0].put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
					% ["200 OK" if gives.has(path) else "404 Not Found", body.size()]).to_utf8_buffer() + body)
				l[1] = ""

	func close() -> void:
		_tcp.stop()


## cloudflared downloaded with the host's word (TunnelFetch), from a stand-in for GitHub: only what its checksum fits is kept
## and run; a tunnel that falls is raised again with another address, and the game is told of each (ServerLink.tunnel_news).
func _tunnel() -> void:
	_check(Tunnel.url_in('failed to request quick Tunnel: Post "https://api.trycloudflare.com/tunnel": no such host') == "",
		"where cloudflared asks for a tunnel is no address of one")
	var lost := 'ERR Register tunnel error from server side error="Unauthorized: Tunnel not found"\n'
	_check(Tunnel.refused(Tunnel.CONNECTED + "\n" + lost) and not Tunnel.refused(lost + Tunnel.CONNECTED) and not Tunnel.refused(""),
		"a tunnel Cloudflare has forgotten is told from one connected again")
	var sent := SharePage.invitation("Дача", true, "https://a.b/?server=wss://c.d")
	_check(sent.contains("Дача") and sent.contains(Lang.t("[invitation_password]")) and sent.ends_with("\nhttps://a.b/?server=wss://c.d")
		and not SharePage.invitation("Дача", false, "x").contains(Lang.t("[invitation_password]")),
		"an invitation says where, that a password is asked, and the link: %s" % sent)
	var near := SharePage.invitation("Дача", false, "ws://192.168.0.5:7777", true)
	_check(near.contains("Дача") and near.ends_with("\nws://192.168.0.5:7777") and near != SharePage.invitation("Дача", false, "ws://192.168.0.5:7777"),
		"one into the home network says how to join there: %s" % near)
	if not OS.has_feature("linux"):
		return
	var program := ("#!/bin/sh\nd=$(dirname \"$0\")\necho x >> \"$d/runs\"\nn=$(wc -l < \"$d/runs\" | tr -d ' ')\n"
		+ "echo \"INF |  https://river-$n-test.trycloudflare.com  |\" 1>&2\necho \"INF Registered tunnel connection connIndex=0\" 1>&2\n"
		+ "[ $n = 1 ] && sleep 1 && exit 1\nexec sleep 120\n").to_utf8_buffer()
	var hashed := HashingContext.new()
	hashed.start(HashingContext.HASH_SHA256)
	hashed.update(program)
	var sha := hashed.finish().hex_encode()
	var here := "http://127.0.0.1:%d/" % (PORT + 3)
	var asset := {"name": TunnelFetch.asset(), "browser_download_url": here + "files/cf", "size": program.size(), "digest": "sha256:" + sha}
	var good := {"assets": [{"name": "other"}, asset]}
	_check(TunnelFetch.read(good, asset.name).get("why", "").contains("not Cloudflare's"), "a program from elsewhere is not taken")
	TunnelFetch.dir = "user://test_cloudflared"
	TunnelFetch.release = here + "latest"
	TunnelFetch.files = here + "files/"
	WorldStore.erase_dir(TunnelFetch.dir)
	_check(TunnelFetch.read(good, asset.name) == {"url": asset.browser_download_url, "size": program.size(), "sha": sha}, "the release tells what to download")
	for bad: Array in [[null, "sense"], [{"assets": [1, {}]}, "has no"], [{"assets": [asset.merged({"digest": null}, true)]}, "checksum"],
			[{"assets": [asset.merged({"digest": "sha256:12"}, true)]}, "checksum"], [{"assets": [asset.merged({"size": 1e12}, true)]}, "size"],
			[{"assets": [asset.merged({"browser_download_url": here + "files/../x"}, true)]}, "address"]]:
		_check(TunnelFetch.read(bad[0], asset.name).get("why", "").contains(bad[1]), "an answer that is not to be trusted is refused: %s" % bad[1])
	var pages := Pages.new(PORT + 3)
	sockets.append(pages)
	pages.gives = {"/latest": JSON.stringify(good).to_utf8_buffer(), "/files/cf": program.get_string_from_utf8().replace("120", "121").to_utf8_buffer()}
	var said := []
	var fetch := TunnelFetch.new()
	fetch.done.connect(func(path: String, why: String) -> void: said.assign([path, why]))
	root.add_child(fetch)
	_check(await _until(func() -> bool: return not said.is_empty()) and said[0] == "" and said[1].contains("checksum"),
		"a program changed on the way is not kept: %s" % [said])
	fetch.free()
	_check(DirAccess.get_files_at(TunnelFetch.dir).is_empty(), "nothing of it is left")
	var alone := Tunnel.new()
	_check(not alone.start(PORT) and alone.state == Tunnel.MISSING and pages.asked == ["/latest", "/files/cf"],
		"nothing is downloaded without the host's word")
	_check(Tunnel.must_ask() and not Tunnel.must_ask("/opt/cf"), "which the window asks for")
	pages.gives["/files/cf"] = program
	var t := Tunnel.new()
	t.fetches = true
	t.host = root
	_check(t.start(PORT) and t.state == Tunnel.FETCHING, "with it the program is downloaded")
	var up := func() -> bool:
		t.poll()
		return t.state == Tunnel.UP
	_check(await _until(up) and t.url == "wss://river-1-test.trycloudflare.com" and t.links == 1
		and t.program == TunnelFetch.path() and not Tunnel.must_ask(), "checked and run: %s %s" % [t.told(), t.failed])
	_check(await _until(func() -> bool:
		t.poll()
		return t.state == Tunnel.AGAIN) and t.url == "" and t.link() == "" and t.wait() > 0, "a tunnel that falls has no address: %s" % t.failed)
	_check(await _until(up) and t.url == "wss://river-2-test.trycloudflare.com" and t.links == 2 and pages.asked.size() == 4,
		"and is raised again with another, the program not downloaded twice: %s" % [t.told()])
	var pid := t.pid
	t.stop()
	_check(await _until(func() -> bool: return not OS.is_process_running(pid)), "stopped, it is gone")
	sockets.erase(pages)
	pages.close()
	WorldStore.erase_dir(TunnelFetch.dir)
	TunnelFetch.dir = "user://cloudflared"
	TunnelFetch.release = TunnelFetch.RELEASE
	TunnelFetch.files = TunnelFetch.FILES


## The server the menu makes on a computer (С5.2, LocalHost.host): started at once with
## the settings given, listening, under the tree's root at the end of the frame and
## going on while the game is paused, its settings written for the terminal; a second
## one on the same port says the port is taken; stopped, it says so and stays (the
## game frees it).
func _hosted() -> void:
	# The tunnel (С7): cloudflared's address read from what it prints; a stand-in
	# cloudflared that prints it the way the real one does, run beside the server.
	_check(Tunnel.url_in("2026 INF |  https://brave-lions-test.trycloudflare.com  |") == "wss://brave-lions-test.trycloudflare.com"
		and Tunnel.url_in("INF Requesting new quick Tunnel on trycloudflare.com...") == "", "the tunnel's address is read from cloudflared's lines")
	var args := Config.new()
	args.take_args(PackedStringArray(["--tunnel", "--port", "8000"]))
	var named := Config.new()
	named.take_args(PackedStringArray(["--cloudflared", "/opt/cf"]))
	_check(args.tunnel and args.cloudflared == "" and named.tunnel and named.cloudflared == "/opt/cf", "--tunnel and --cloudflared turn the tunnel on")
	var weather := Config.new()
	weather.take_args(PackedStringArray(["--real-weather"]))
	_check(weather.real_weather and not args.real_weather, "--real-weather asks for the weather of the street")
	var fake := ""
	if not OS.has_feature("windows"):
		fake = ProjectSettings.globalize_path("user://fake_cloudflared")
		var f := FileAccess.open(fake, FileAccess.WRITE)
		f.store_string("#!/bin/sh\necho \"INF Requesting new quick Tunnel on trycloudflare.com...\" 1>&2\nsleep 1\n"
			+ "echo \"INF |  https://quiet-river-test.trycloudflare.com  |\" 1>&2\necho \"INF Registered tunnel connection connIndex=0\" 1>&2\nexec sleep 120\n")
		f.close()
		OS.execute("chmod", ["+x", fake])
	var values := {"title": "Дача", "port": PORT + 1, "max_players": 4, "password": "", "world": "",
		"seed_value": 6, "settings": {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1},
		"tunnel": fake != "", "cloudflared": fake, "real_weather": true}
	var node: Node = LocalHost.host(values, root)
	# The weather of the street is the server's (decision 168): on its world clock, which
	# the players' copies follow; off at once, so the test does not wait on the network.
	_check(node.real_weather != null and node.real_weather.enabled and node.real_weather.clock == node.session.clock,
		"a server set to the real weather asks for it itself, for the world's clock")
	node.real_weather.enabled = false
	_check(node.failed == "" and node.server.listening and node.hosted and node.config.title == "Дача"
		and node.config.max_players == 4, "a server made in the game starts at once: %s" % node.failed)
	await process_frame
	_check(node.get_parent() == root and node.process_mode == Node.PROCESS_MODE_ALWAYS,
		"it lives under the tree's root and goes on while the game is paused")
	var cfg := ConfigFile.new()
	_check(cfg.load(Config.file) == OK and cfg.get_value("server", "title") == "Дача"
		and cfg.get_value("server", "port") == PORT + 1 and cfg.get_value("server", "real_weather") == true, "its settings are written for the server from the terminal")
	# «Настройки» of the running server's window: they take effect at once and are written.
	node.apply_settings({"max_players": 16, "day_minutes": 80.0, "real_weather": false,
		"rules": {"pvp": "all", "territory_radius": 32, "death_loss": "all"}})
	_check(node.config.max_players == 16 and node.session.rules.pvp == "all" and node.session.rules.territory_radius == 32
		and node.session.rules.death_loss == "all"
		and is_equal_approx(node.session.clock.time_speed, node.config.day_speed()) and not node.real_weather.enabled,
		"settings changed while it runs take effect at once")
	_check(cfg.load(Config.file) == OK and cfg.get_value("server", "players") == 16 and cfg.get_value("rules", "pvp") == "all"
		and cfg.get_value("rules", "death_loss") == "all", "and go into its settings file")
	# «Тестирование» switched some otherwise: a change of another setting leaves that as it is.
	node.session.rules.animal_attacks = false
	node.session.rules.instant_craft = true
	node.session.clock.time_speed *= 10.0
	node.apply_settings({"season_days": 6.0, "rules": {"duels": false}})
	_check(not node.session.rules.animal_attacks and node.session.rules.instant_craft and not node.session.rules.duels
		and node.config.rules.get("animal_attacks", true) and is_equal_approx(node.session.clock.time_speed, node.config.day_speed() * 10.0),
		"what the testing page changed stays as another setting changes")
	node.apply_settings({"day_minutes": 40.0, "rules": {"animal_attacks": true}})
	_check(node.session.rules.animal_attacks and node.session.rules.instant_craft
		and is_equal_approx(node.session.clock.time_speed, node.config.day_speed() * 10.0), "till the window changes that very one")
	node.session.rules.instant_craft = false
	node.apply_settings({"day_minutes": 80.0})
	node.session.clock.time_speed = node.config.day_speed()
	node.apply_settings({"title": "  Дача у реки ", "password": "тайна"})
	_check(node.config.title == "Дача у реки" and node.config.password == "тайна" and node.server.facts().name == "Дача у реки"
		and node.server.facts().pw and cfg.load(Config.file) == OK and cfg.get_value("server", "title") == "Дача у реки"
		and cfg.get_value("server", "password") == "тайна", "the name and the password change while it runs, and are written")
	node.apply_settings({"title": " "})
	_check(node.config.title == "Дача у реки", "a server always has a name")
	node.apply_settings({"title": "Дача", "password": ""})
	_check(node.config.cheats == "off" and node.command("cheats all").begins_with("cheats: all")
		and cfg.load(Config.file) == OK and cfg.get_value("server", "cheats") == "all" and cfg.get_value("server", "players") == 16
		and LocalHost.server_settings().cheats == "all", "who may cheat too, by the command; the window reads it there")
	node.command("cheats off")
	if fake != "":
		_check(await _until(func() -> bool: return node.tunnel != null and node.tunnel.url != "")
			and node.tunnel.url == "wss://quiet-river-test.trycloudflare.com"
			and node.log_lines.any(func(l: String) -> bool: return l.contains("link for friends: " + Tunnel.PAGE + "?server=wss://quiet-river-test")),
			"with the tunnel on, cloudflared runs beside the server and its address goes into the log as a link for friends")
	var missing := Tunnel.new()
	_check(not missing.start(PORT, "/nowhere/cloudflared") and missing.failed.contains("cloudflared not found"),
		"a cloudflared that is not there says where to get it")
	var twin_values := values.duplicate()
	twin_values.tunnel = false
	var twin: Node = LocalHost.host(twin_values, root)
	_check(twin.failed == "[world_played_already]", "a second server of the world played says it is: %s" % twin.failed)
	twin.free()
	# One that writes nothing does not mind who plays the world.
	twin_values.save = false
	twin = LocalHost.host(twin_values, root)
	_check(Lang.t(twin.failed) == "Port %d is taken" % (PORT + 1), "on the same port, that it is taken: %s" % twin.failed)
	twin.free()
	var host := _bot("Host", null, "", PORT + 1)
	_check(await _until(func() -> bool: return host.reply.done) and host.reply.value.get("ok") == true
		and host.reply.value.get("title") == "Дача", "a player comes in, told the server's name")
	_check(node.load_told().shared, "its memory is the game's too")
	var pair: Array = await _commands(node, host)
	await _chat(node, pair[0], pair[1])
	await _about(node, pair[0], pair[1])
	await _trades(node, pair[0], pair[1])
	await _security(node)
	await _mod_put(node)
	await _mods(node)
	await _renew(node)
	var said := [false]
	node.stopped.connect(func() -> void: said[0] = true)
	node.command("stop")
	var cf_pid: int = node.tunnel.pid if node.tunnel != null else 0
	_check(await _until(func() -> bool: return said[0]) and node.is_inside_tree() and node.log_lines.size() > 3,
		"stopped, it says so and keeps its log; the game frees it")
	if cf_pid > 0:
		_check(node.tunnel == null and not OS.is_process_running(cf_pid), "and the tunnel is closed with it")
	root.remove_child(node)
	node.free()


## A server from the terminal, a process of its own that reads what is typed into it: each line is done as it comes, not once
## thousands of letters came after it (Console), and `stop` ends it with no error. Without a terminal Windows gives no input.
func _typed() -> void:
	if OS.has_feature("windows"):
		return
	var run := OS.execute_with_pipe(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--server",
		"--port", str(HOME), "--seed", str(WorldStore.TEST_SEED), "--no-save", "--no-lan", "--config", ProjectSettings.globalize_path(ROOT + "/typed.cfg")], false)
	var out := [""]
	var says := func(text: String) -> bool:
		out[0] += run.stdio.get_buffer(1 << 16).get_string_from_utf8()
		return out[0].contains(text)
	_check(await _until(says.bind("listening on port"), 60.0), "a server from the terminal starts: %s" % out[0].right(600))
	run.stdio.store_string("who\n")
	_check(await _until(says.bind("Players")), "a command typed into it is done at once: %s" % out[0].right(300))
	run.stdio.store_string("load\n")
	_check(await _until(says.bind("load by step now: clock")), "so is the next, how it keeps up: %s" % out[0].right(300))
	run.stdio.store_string("stop\n")
	_check(await _until(func() -> bool: return not OS.is_process_running(run.pid)) and OS.get_process_exit_code(run.pid) == 0, "and `stop` ends it")
	if OS.is_process_running(run.pid):
		OS.kill(run.pid)


## The game's scene in its menu, the world of the test's saves chosen.
func _in_menu() -> Node:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	return scene


## The scene that came after the one of number `last`: once it is in a world (`in_world`), or could not get there; else at once.
func _scene_after(last: int, in_world: bool) -> Node:
	await _until(func() -> bool:
		var now := current_scene
		if now == null or now.get_instance_id() == last or now.menu == null:
			return false
		return not in_world or now.ready_to_play or now.link.join_error != "" or now.link.host_error != "", 180.0)
	return current_scene


## The world chosen in the menu, in folder `own`, on a server of its own: a process apart from the game (2ю item 5,
## LocalHost.launch). The game's menu starts it and comes in as the world's own character, with the hands the save has; its
## window is told of it through the door of the world (ApartServer, HostDoor), which nobody else here opens meanwhile. The
## game off it, the menu tells of it still, and «Продолжить» leads into the world through it. Stopped, it leaves nothing but
## the world saved.
func _apart(own: String) -> void:
	ServerNote.path = ServerNote.beside(Config.file)
	var world := WorldStore.read_json_at(own + "/" + WorldStore.WORLD)
	WorldStore.write_current(int(world.seed), world.settings)
	PlayerCode.mine()
	var me: String = PlayerCode.names()[0]
	main = _in_menu()
	_check(main.save.world_dir() == own and not main.save.asks, "the world is the one chosen in the menu: %s" % main.save.world_dir())
	var asked := {"title": "Дача", "port": HOME, "max_players": 4, "password": "", "world": own, "player": "Вика", "lan": false}
	main.link.host_apart(asked)
	_check(ApartServer.one != null and ApartServer.one.starting and ApartServer.one.pid > 0, "the game starts a server as a process of its own")
	var process: int = ApartServer.one.pid
	main.link.host_apart(asked)
	_check(ApartServer.one.pid == process and OS.is_process_running(process), "asked again while it is on its way, no second one is started")
	main = await _scene_after(main.get_instance_id(), true)
	_check(main.ready_to_play and main.link.join_error == "" and main.link.host_error == "",
		"starts again once it listens and comes in: %s" % [[main.link.join_error, main.link.host_error]])
	var apart: ApartServer = ApartServer.one
	if not main.ready_to_play or not apart.up():
		return
	_check(apart.plays(own) and main.link.mine() == apart and main.link.made_here() == apart and ServerLink.hosted == null
		and OS.is_process_running(apart.pid) and apart.pid != OS.get_process_id() and apart._knock.card.pid == apart.pid,
		"it is the server made here, in another process: %d, %s" % [apart.pid, apart._knock.card])
	_check(main.link.my_id() == 3 and apart.told.own == me and main.controls.hands[0] == "resources:branch",
		"the host comes in as the world's own character, with the hands kept in the save: %d, %s" % [main.link.my_id(), main.controls.to_dict()])
	var window = main.menu.setup_screen
	_check(await _until(func() -> bool: return apart.server.is_host(me)) and window is HostScreen and apart.config.title == "Дача"
		and apart.server.online() == 1 and apart.config.max_players == 4, "its window is open and knows its settings, its players and who the host is: %s" % [
		apart.told.get("players")])
	window._refresh()
	_check(Lang.t("[runs_apart_for]").get_slice("%s", 0) in window._state.text and window._people.get_child_count() == 1 and not window._port.editable,
		"it says that it runs apart from the game: %s" % window._state.text)
	_check(await _until(func() -> bool: return apart.load_told().get("ticks", 0.0) > 0.0 and window._load_row._text.text.contains("%")) and not apart.load_told().shared
		and window._load_row.is_visible_in_tree(), "and how it keeps up, told through the door: %s, %s" % [window._load_row._text.text, apart.load_told().get("steps")])
	window.back()
	_check(main.menu.page_now == "multi" and main.menu.buttons.has("server") and main.menu.buttons.has("leave")
		and main.menu.buttons.host.text.begins_with("[server_running]"), "on its page the game may leave it: %s" % [main.menu.buttons.keys()])
	main.link.host_command("motd Привет")
	_check(await _until(func() -> bool: return main.link.motd == "Привет" and "> motd Привет" in "\n".join(apart.log_lines)),
		"a command of the host's goes there and into its log")
	_check(apart.config.wait_empty, "a world waits for its players unless told not to")
	main.link.apply_host_settings({"max_players": 6, "wait_empty": false})
	_check(await _until(func() -> bool: return apart.config.max_players == 6 and not apart.config.wait_empty), "so do settings")
	# As the settings file has it for the next server (_handed_over).
	main.link.apply_host_settings({"wait_empty": true})
	# Nobody else on this computer opens the world, nor deletes it.
	_check(WorldHold.taken(own) and main.save.taken(own), "the world is held")
	var second: Node = LocalHost.host({"world": own, "port": PORT + 1}, root, [me])
	_check(second.failed == "[world_played_already]" and second.session == null, "no second server opens it: %s" % second.failed)
	second.free()
	var url: String = main.link.join_url
	main.menu.buttons.leave.pressed.emit()
	main = await _scene_after(main.get_instance_id(), false)
	var menu = main.menu
	var life := ServerList.life(url, "Дача", [me])
	_check(life.get("title") == "Дача" and life.get("day", 0) >= 1 and life.get("skills", -1) >= 0, "what the character has there is kept for «Присоединиться»: %s" % [life])
	_check(apart.up() and main.link.join_url == "" and main.link.mine() == null and Lang.f("[server_players]", [apart.server.online()]) in menu.buttons.multi.text
		and _tag_of(menu.buttons.quit) == "[server_stays]", "the game off it, the menu tells of it: %s" % menu.buttons.multi.text)
	menu.fill_page("multi")
	_check(menu.buttons.server.text.contains("Дача") and not menu.buttons.join.disabled and not menu.buttons.has("leave"),
		"it may be joined again, and so may others: %s" % menu.buttons.server.text)
	menu.fill_page("top")
	_check(menu.buttons.play.text.contains("Дача") and not menu.buttons.play.disabled, "«Продолжить» names it: %s" % menu.buttons.play.text)
	menu.open_worlds()
	_check(menu.setup_screen._play.text == "[play_on_the_server]", "the world chosen in «Мир» is said to be there")
	menu.setup_screen.hand()
	_check(menu.setup_screen.visible and menu.setup_screen._told.text == "[world_played_already]", "and is not given away from under its players")
	menu.close_setup()
	# The game started anew, its menu there before the rest of it (start.gd): it finds the server by the note that one left.
	var pid := apart.pid
	var at := apart.url()
	current_scene = null
	main.free()
	apart.free()
	ApartServer.one = null
	var start: Node = load("res://scenes/start.tscn").instantiate()
	root.add_child(start)
	current_scene = start
	apart = ApartServer.one
	menu = start.menu
	_check(await _until(func() -> bool: return apart.up()) and apart.plays(own) and apart.url() == at and menu.buttons.play.text.contains("Дача")
		and await _until(func() -> bool: return Lang.f("[n_of_n]", [0, apart.told.max_players]) in menu.buttons.play.text),
		"a game started later finds it, and its menu tells of it at once: %s" % menu.buttons.play.text)
	# A menu told anew takes no press at once (MenuPages.STEADY_MS).
	await _until(func() -> bool: return Time.get_ticks_msec() >= menu._steady_at)
	menu.buttons.play.pressed.emit()
	# The rest of the game first, which goes to the server in a scene of its own.
	await _scene_after(start.get_instance_id(), false)
	_check(await _until(func() -> bool: return current_scene != null and current_scene.link.join_url != ""), "the rest of the game asks for the server")
	main = await _scene_after(-1, true)
	_check(main.ready_to_play and main.link.mine() == apart and main.link.my_id() == 3 and main.save.hold == null,
		"«Продолжить» leads into it through the server, as the same character: %s" % [[main.ready_to_play, main.link.my_id(), main.link.join_error]])
	# The code of the player's character is another now: the world's own is theirs still.
	main.link.leave_server()
	main.restart(false)
	main = await _scene_after(main.get_instance_id(), false)
	PlayerCode.change()
	me = PlayerCode.names()[0]
	main.menu.buttons.play.pressed.emit()
	main = await _scene_after(main.get_instance_id(), true)
	var cfg := ConfigFile.new()
	cfg.load(Config.file)
	_check(main.ready_to_play and main.link.my_id() == 3 and apart.told.own == me and main.link._own_apart() and cfg.get_value("server", "owner") == main.link.own_keys()
		and await _until(func() -> bool: return apart.server.is_host(me)),
		"by another code they are the world's own character and the host still, and the settings say so for the next start: %s" % [
		[main.link.my_id(), main.link.join_error]])
	main = await _another_of_ones_own(main, apart)
	main.controls.hands[0] = "tools:stone_axe"
	main.link.stop_server()
	main = await _scene_after(main.get_instance_id(), false)
	_check(not apart.up() and main.link.join_url == "" and not main.link.server_stopping(), "stopped, the game is back in its menu, on no server")
	_check(not FileAccess.file_exists(own.path_join(RunMark.FILE)) and not WorldHold.taken(own) and ServerNote.read().is_empty()
		and await _until(func() -> bool: return not OS.is_process_running(pid)), "the world is let go, the note and the process are gone")
	var home := WorldStore.read_json_at(own + "/" + OwnPlayer.FILE)
	_check(home.get("key") == me and home.get("id") == 3 and home.get("hands", {}).get("hands", [""])[0] == "tools:stone_axe",
		"the host's character is saved with the hands they had last: %s" % [home.get("hands")])
	_check(not PlayerCode.entered(), "the character of this device plays")


## Another character of the player's (PlayerCode.add) comes in to the server `apart` from the game: a new one there, its host all
## the same, and the world's own character stays the first one's, who comes back to it. The scene after.
func _another_of_ones_own(main: Node, apart: ApartServer) -> Node:
	var me: String = PlayerCode.names()[0]
	var ids := []
	for i in 2:
		main.link.leave_server()
		main.restart(false)
		main = await _scene_after(main.get_instance_id(), false)
		if i == 0:
			PlayerCode.add("Вова", {})
		else:
			PlayerCode.go_back(0, "Вова")
		main.menu.buttons.play.pressed.emit()
		main = await _scene_after(main.get_instance_id(), true)
		ids.append(main.link.my_id())
		var now: String = PlayerCode.names()[0]
		_check(main.ready_to_play and apart.told.own == me and main.link._own_apart() == (i == 1) and await _until(func() -> bool: return apart.server.is_host(now)),
			"another character of the host's comes in, its host too, the world's own stays the first one's: %s %s" % [ids, main.link.join_error])
	_check(ids[0] > 3 and ids[1] == 3, "each is the one they were there: %s" % [ids])
	PlayerCode.remove(0)
	return main


## The word at the right end of the menu's button `b`, "" for none.
func _tag_of(b: Button) -> String:
	return b.get_child(-1).text if b.get_child_count() > 0 and b.get_child(-1) is Label else ""


## The game is closed while the server made in it plays the world of folder `own`: asked whether it is to go on, it has one
## apart from it take the world over at the same port, and a friend's game is told to come in again (ServerLink.hand_over).
func _handed_over(own: String) -> void:
	var node := LocalHost.host({"title": "Дача", "port": HOME, "password": "", "world": own, "lan": false}, root, main.link.own_keys())
	ServerLink.hosted = node
	# One who has only come is kept too (Server.keeps).
	node.server.newcomer_kept = 0.0
	var friend := _bot("Анна", null, "", HOME)
	_check(await _until(func() -> bool: return friend.reply.done) and friend.reply.value.get("ok") == true, "a friend is on the server made in the game")
	var menu = main.menu
	menu.ask_to_quit()
	var ask = menu.setup_screen
	_check(ask is LeaveServer and ask._asked.text == Lang.f("[players_on_it_1]", ["Дача", 1]), "leaving, the game asks whether the server goes on")
	ask.back()
	_check(menu.setup_screen == null and menu.page_now == "top" and ServerLink.hosted == node and not node.server.stopping, "«Отмена» changes nothing")
	var closed := []
	friend.socket.closed.connect(func(code: int, why: String) -> void: closed.append_array([code, why]))
	var done := [null]
	(func() -> void: done[0] = await main.link.hand_over()).call()
	_check(await _until(func() -> bool: return done[0] != null, 60.0) and done[0] and ServerLink.hosted == null and ApartServer.one.plays(own),
		"one apart from the game takes the world over: %s" % ApartServer.one.failed)
	_check(closed == [Protocol.CLOSE_RENEW, Protocol.STARTS_AGAIN], "the friend's game is told to come in again: %s" % [closed])
	_check(await _until(func() -> bool: return ApartServer.one.told.get("waits") == true), "with nobody in, the world waits")
	var again := _bot("Анна", friend.device, "", HOME)
	_check(await _until(func() -> bool: return again.reply.done) and again.reply.value.get("ok") == true and again.reply.value.id == friend.reply.value.id
		and await _until(func() -> bool: return ApartServer.one.told.get("waits") == false), "the friend comes in as before, and it goes on")
	# The game is of another version from here on, as after an update.
	Protocol._build_info = {"version": "0.0.2", "code": "another"}
	menu.fill_page("multi")
	menu.buttons.server.pressed.emit()
	_check(await _until(func() -> bool: return menu.setup_screen is HostScreen) and menu.setup_screen._again != null and main.link.join_url == "",
		"a server that another version of the game runs is not joined: its window tells and starts it again")
	Protocol._build_info = null
	var last: int = ApartServer.one.pid
	menu.setup_screen._again.pressed.emit()
	main = await _scene_after(main.get_instance_id(), true)
	menu = main.menu
	_check(main.ready_to_play and ApartServer.one.up() and ApartServer.one.pid != last and ApartServer.one.plays(own) and ApartServer.one.told.title == "Дача"
		and main.link.my_id() == 3, "started again by this one, of the same name and world, it is joined: %s" % [[main.link.join_error, main.link.host_error]])
	menu.close_setup()
	menu.open_host()
	_check(menu.setup_screen is HostScreen and menu.setup_screen._again == null, "its window opens from the menu")
	await _give_apart(menu.setup_screen, friend.device)
	menu.setup_screen._stop_server()
	main = await _scene_after(main.get_instance_id(), false)
	main.menu.fill_page("multi")
	_check(not ApartServer.one.up() and main.link.join_url == "" and main.menu.buttons.host.text == "[create_a_server]", "stopped there, the game is off it")
	_check(not WorldHold.taken(own), "and the world is let go")
	current_scene = null
	root.remove_child(main)
	main.free()
	ServerLink.join = {}
	ServerLink.show_host = false


## «Доступ» in the window `window` of a server apart from the game: the one of `device`, here as a guest, owns it after two
## taps, and the player of this computer, its host till then, does no more, though they come in by the door again.
func _give_apart(window: HostScreen, device: CryptoKey) -> void:
	var apart: ApartServer = ApartServer.one
	var me: String = PlayerCode.names()[0]
	var owners := func() -> Array: return apart.server.access.owners.values()
	_check(await _until(func() -> bool: return apart.server.access.owners.keys() == [me]), "whoever's computer it is owns it: %s" % [owners.call()])
	var friend := _bot("Анна", device, "", HOME)
	window.show_tab(2)
	var give := func() -> Array: return window._heirs.get_children().filter(func(r: Node) -> bool: return r.get_child_count() > 1 and r.get_child(0).text == "Анна")
	_check(await _until(func() -> bool: return friend.reply.done and give.call().size() == 1), "a guest may be made its owner: %s" % [friend.reply.value])
	for i in 2:
		give.call()[0].get_child(1).pressed.emit()
	_check(await _until(func() -> bool: return owners.call() == ["Анна"]) and not apart.server.is_host(me), "and is, by its window: %s" % [owners.call()])
	apart.make_host(main.link.my_id())
	main.link.host_command("owner")
	_check(await _until(func() -> bool: return "owner: Анна" in "\n".join(apart.log_lines)), "whoever comes in from this computer next does not take it back")


## A server of its own that fails: it cannot listen, and says why; it is killed, and keeps nobody out of its world (`own`).
## Nearly all of it is waiting for two processes to start, so it goes beside other parts (_run): `own` is the world of the
## test's server with none of its chunks, and the settings, the note and the watcher (ApartServer) are its own too.
func _apart_falls() -> void:
	var own := ROOT + "_falls/world"
	WorldStore.erase_dir(own)
	var meta := [{}]
	_check(await _until(func() -> bool:
		meta[0] = server.store.read_json(WorldStore.WORLD)
		return not meta[0].is_empty()), "the world of the test's server is read for another one")
	WorldStore.write_json_at(own.path_join(WorldStore.WORLD), meta[0])
	var settings := "user://test_falls.cfg"
	ServerNote.path = ServerNote.beside(settings)
	var apart := ApartServer.new()
	root.add_child(apart)
	var launch := func(values: Dictionary) -> void:
		var file := Config.file
		Config.file = settings
		apart.launch(values, [])
		Config.file = file
	launch.call({"title": "Дача", "port": PORT, "password": "", "world": own, "lan": false})
	_check(await _until(func() -> bool: return not apart.starting, 60.0) and not apart.up() and apart.failed == Lang.line("[port_is_taken]", [PORT]),
		"a server whose port is taken says so: %s" % apart.failed)
	_check(not WorldHold.taken(own), "and lets the world go")
	launch.call({"port": HOME})
	_check(await _until(func() -> bool: return apart.up(), 60.0) and WorldHold.taken(own), "started again it is up")
	OS.kill(apart.pid)
	_check(await _until(func() -> bool: return not apart.up()) and not apart.stopping, "killed, it is gone")
	_check(FileAccess.file_exists(own.path_join(RunMark.FILE)) and not WorldHold.taken(own), "its mark is left, and the world is free")
	_check(await _until(func() -> bool: return ServerNote.read().is_empty()) and not apart.up(), "the game takes its note away")
	root.remove_child(apart)
	apart.free()
	WorldStore.erase_dir(own.get_base_dir())
	DirAccess.remove_absolute(settings)
	fallen = true


## The mods copied to a folder of the test's with the wolf's mass changed to `mass`: a
## server's files that are not the game's own.
func _changed_mods(mass: int) -> String:
	var dir := ProjectSettings.globalize_path("user://test_saves/mods_%d/content" % mass)
	WorldStore.erase_dir(dir)
	_copy_mods("res://content", dir)
	var path := dir.path_join("animals/wolf/data/creatures.yaml")
	var text := FileAccess.get_file_as_string(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text.replace("mass: 40", "mass: %d" % mass))
	f.close()
	return dir


func _copy_mods(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		if f.get_extension() in ModFiles.KINDS:
			DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_mods(from.path_join(d), to.path_join(d))


## The host's `reload` reaches a game in the world (decision 189): the server's files are
## others now, the game is told, takes the one that changed over its connection and plays
## with it without leaving; then the server's files are the game's own again.
func _reload_reaches(main: Node) -> void:
	var net = server.server
	net.content.ready()
	var was: String = net.content.digest
	_check(not Content.serving() and Content.playing() == was, "the game and the server play with the same mod files")
	net.content.root = _changed_mods(41)
	_check(server.command("reload").contains("mod data read again"), "the host reloads the mods' data")
	_check(net.content.digest != was, "the server's files are others now")
	_check(await _until(func() -> bool: return main.mod_reload.served == 1 and main.mod_reload.fetch == null, 30.0),
		"the game in the world takes what changed and reads its data again")
	_check(Content.serving() and Content.playing() == net.content.digest and AiRules.SPECIES["animals:wolf"].mass == 41.0
		and ServerLink.server_mods.get("digest") == net.content.digest,
		"it plays with the server's files: the wolf weighs %s" % AiRules.SPECIES["animals:wolf"].mass)
	_check(main.ready_to_play and not main.link.socket.ended and main.link.join_error == "", "without leaving the world")
	net.content.root = Content.ROOT
	server.command("reload")
	_check(await _until(func() -> bool: return main.mod_reload.served == 2 and main.mod_reload.fetch == null, 30.0)
		and Content.playing() == was and AiRules.SPECIES["animals:wolf"].mass == 40.0, "and with the first ones again after the next reload")
	# The test mod of a server for checking (TestMod): files of the server's own making put
	# over its mods'; the game takes them like any reload.
	var answer: String = server.command("test mod on")
	_check(await _until(func() -> bool: return main.mod_reload.served == 3 and main.mod_reload.fetch == null, 30.0)
		and net.content.digest != was and Content.playing() == net.content.digest and Items.has(TestMod.ITEM)
		and str(Content.served.get(TestMod.MARK, "")).begins_with(ModCache.dir) and main.settings.test_mod(),
		"«test mod on»: the server plays with files of its own making and the game takes them: %s" % answer)
	var holders: int = net.players().filter(func(a) -> bool: return a.link.who.inventory.count(TestMod.ITEM) == 1).size()
	_check(holders == net.players().size() and holders > 0 and Lang.phrases("en").get("[core.items.test_mod]") == "Test mod token 1",
		"the mod's new item is given to everyone, and named")
	var first: String = net.content.digest
	server.command("test mod next")
	_check(await _until(func() -> bool: return main.mod_reload.served == 4 and main.mod_reload.fetch == null, 30.0)
		and not net.content.digest in [was, first] and Content.playing() == net.content.digest
		and Lang.phrases("en").get("[core.items.test_mod]") == "Test mod token 2", "«test mod next»: other files, taken again")
	# The server is in the game's process here, and its files are the game's again at once.
	server.command("test mod off")
	await _wait(0.5)
	_check(main.mod_reload.fetch == null and net.content.digest == was and Content.playing() == was and not Items.has(TestMod.ITEM) and not main.settings.test_mod()
		and net.players().all(func(a) -> bool: return a.link.who.inventory.count(TestMod.ITEM) == 0),
		"«test mod off»: the server's own files again, the item gone")
	_check(main.ready_to_play and not main.link.socket.ended, "all without leaving the world")
	Content.serve({})
	ServerLink.server_mods = {}
	Content.live = false
	Mods.rescan()


## The mods' files over a socket (decision 189): an ENTER naming other files than the
## server's is told the server's set and stays connected without a character; the list
## and files asked for come; an ENTER naming the server's files is welcome on the same
## connection; a reload that changes the files is told to the players, one that changes
## nothing is not.
func _mods(node: Node) -> void:
	var net = node.server
	net.content.ready()
	var players: int = node.session.players.size()
	var s = Socket.new()
	sockets.append(s)
	var guest := Bot.new(s, "Модник")
	s.open("ws://127.0.0.1:%d" % (PORT + 1))
	guest.reply = s.hello(Seal.make_key(), "Модник", "", "0".repeat(ModFiles.HASH_LEN))
	_check(await _until(func() -> bool: return guest.reply.done) and guest.reply.value.get("ok") == false
		and guest.reply.value.get("why") == Protocol.WHY_MODS and guest.reply.value.get("mods") == net.content.bundles
		and guest.reply.value.get("content") == net.content.digest and guest.reply.value.get("size") == net.content.size,
		"a game with other mod files is told the server's set: %s" % [guest.reply.value.get("why")])
	await _wait(0.3)
	_check(not s.ended and node.session.players.size() == players, "and stays connected, with no character in the world")
	_check(net._fetching() == 1 and net._pending() == 0, "counted apart from the connections that said no hello")
	var idle = Socket.new()
	sockets.append(idle)
	var idler := Bot.new(idle, "Соня")
	idle.open("ws://127.0.0.1:%d" % (PORT + 1))
	idler.reply = idle.hello(Seal.make_key(), "Соня", "", "0".repeat(ModFiles.HASH_LEN))
	await _until(func() -> bool: return idler.reply.done)
	# The connection made last is the last of the server's.
	net.peers[-1].fetched_at -= net.FETCH_IDLE - 0.3
	_check(await _until(func() -> bool: return idle.ended) and not s.ended, "one that asks for no file for long is put out")
	s.net.send(Protocol.MOD_LIST, [])
	_check(await _until(func() -> bool: return guest.of(Protocol.MOD_LIST).size() == 1), "the list of the server's files comes when asked")
	var packed: Array = guest.of(Protocol.MOD_LIST)[0][1]
	var list := ModFiles.unpack(packed[0], packed[1])
	_check(ModFiles.digest(list) == net.content.digest and list.has("animals/wolf/data/creatures.yaml"), "it is the set named (%d files)" % list.size())
	var wanted := ["animals/wolf/data/creatures.yaml", "animals/wolf/sprites/creatures/wolf.png", "sounds/nature/sounds/fire.wav"].filter(
		func(rel: String) -> bool: return list.has(rel))
	s.net.send(Protocol.MOD_FILES, [wanted.map(func(rel: String) -> String: return list[rel][0])])
	var got := {}
	var whole := func() -> bool:
		got.clear()
		for e: Array in guest.of(Protocol.MOD_DATA):
			for part: Array in e[1]:
				var piece: PackedByteArray = part[4] if part[3] == 0 else part[4].decompress(part[3], FileAccess.COMPRESSION_ZSTD)
				got[part[0]] = got.get(part[0], PackedByteArray()) + piece
		return wanted.all(func(rel: String) -> bool: return got.get(list[rel][0], PackedByteArray()).size() == list[rel][1])
	_check(wanted.size() >= 2 and await _until(whole), "the files asked for come in pieces")
	var right := 0
	for rel: String in wanted:
		var bytes: PackedByteArray = got.get(list[rel][0], PackedByteArray())
		right += 1 if ModFiles.hash_of(bytes) == list[rel][0] and bytes == FileAccess.get_file_as_bytes("res://content/" + rel) else 0
	_check(right == wanted.size(), "each with the bytes its hash names (%d of %d)" % [right, wanted.size()])
	var again = s.enter("", net.content.digest)
	_check(await _until(func() -> bool: return again.done) and again.value.get("ok") == true and node.session.players.size() == players + 1,
		"asked again with the server's files the player is let in on the same connection: %s" % [again.value])
	var was: String = net.content.digest
	node.command("reload")
	await _wait(0.3)
	_check(guest.of(Protocol.MODS).is_empty(), "a reload that changes no file tells the players' games nothing")
	net.content.root = _changed_mods(42)
	node.command("reload")
	_check(await _until(func() -> bool: return guest.of(Protocol.MODS).size() == 1), "one that changes a file tells them")
	var told: Array = guest.of(Protocol.MODS)[0][1]
	_check(told.size() == 3 and told[0] == net.content.digest and told[0] != was and told[1] == net.content.size and told[2] == net.content.bundles,
		"the hash of the files now, their size and the bundles")
	s.net.send(Protocol.MOD_FILES, ["x"])
	s.net.send(Protocol.MOD_FILES, [[5, "zz"]])
	await _wait(0.2)
	_check(not s.ended and net.security_log.any(func(e: Dictionary) -> bool: return e.what == "malformed" and e.detail.contains("mod files")),
		"files asked for the wrong way are not sent, and noted")
	net.content.root = Content.ROOT
	node.command("reload")
	Content.live = false
	s.leave()
	await _until(func() -> bool: return s.ended)


## The game joins a server whose mods' files are not its own (decision 189): told so at
## its hello, it takes the files it lacks over the connection, starts its scene again
## with them and comes into the world playing with the server's data; back in a world of
## its own it plays with its own.
func _game_takes_mods() -> void:
	# The settings the server made in the game wrote for the terminal's are not this one's.
	DirAccess.remove_absolute(Config.file)
	server = load("res://scenes/server.tscn").instantiate()
	server.config.port = PORT
	server.config.password = ""
	server.config.console = false
	server.config.seed_value = 7
	server.config.world = ""
	server.config.save = false
	server.quit_on_stop = false
	root.add_child(server)
	await _until(func() -> bool: return server.server != null)
	var net = server.server
	net.content.root = _changed_mods(44)
	net.content.read()
	_check(net.content.digest != Content.playing(), "a server with files of its own")
	ServerLink.join = {"url": "ws://127.0.0.1:%d" % PORT, "name": "Модник", "password": ""}
	MainScript.play_at_once = true
	var first: Node = load("res://scenes/main.tscn").instantiate()
	first.skip_setup = true
	root.add_child(first)
	current_scene = first
	# The game starts again with the server's files and frees `first`: the check keeps its
	# number, not the node, or every poll after the restart reads a freed capture.
	var first_id := first.get_instance_id()
	var in_world := func() -> bool:
		var now := current_scene
		return now != null and now.get_instance_id() != first_id and (now.ready_to_play or now.link.join_error != "")
	_check(await _until(in_world, 240.0) and current_scene.link.join_error == "",
		"the game takes the server's files and comes in with them: %s" % [current_scene.link.join_error if current_scene != null else "no scene"])
	var main: Node = current_scene
	_check(Content.serving() and Content.playing() == net.content.digest and AiRules.SPECIES["animals:wolf"].mass == 44.0,
		"it plays with the server's data: the wolf weighs %s" % AiRules.SPECIES["animals:wolf"].mass)
	_check(ModCache.size() > 0 and not ModCache.set_of(net.content.digest).is_empty() and net.online() == 1,
		"the file taken and the set's list are kept on the device (%d bytes)" % ModCache.size())
	main.link.socket.leave()
	await _until(func() -> bool: return main.link.socket.ended)
	ServerLink.join = {}
	ServerLink.server_mods = {}
	current_scene = null
	root.remove_child(main)
	main.free()
	Content.serve({})
	Mods.rescan()
	_check(not Content.serving() and AiRules.SPECIES["animals:wolf"].mass == 40.0, "and with its own again afterwards")
	server.command("stop")
	await _until(func() -> bool: return net.done())
	root.remove_child(server)
	server.free()


## «/test» on a server that is not a playtest one (TestCommands): a host's only; it goes
## over to another world (saved first, the players put out with Protocol.CLOSE_RENEW to
## come in again, who may come in kept) and back to a saved one by its folder's name,
## never by a path.
func _renew(node: Node) -> void:
	var a := _bot("Гость", null, "", PORT + 1)
	_check(await _until(func() -> bool: return a.reply.done) and a.reply.value.get("ok") == true, "a guest comes in before the world changes: %s" % [a.reply.value])
	node.server.access.hosts[a.key] = "Гость"
	var first: int = node.seed_value
	var folder: String = node.store.dir.get_file()
	var listed: Array = node.server.access.listed.duplicate()
	node.server.access.authors[Server.kept("renew-author")] = "Автор"
	node.server.access.hosts[Server.kept("renew-host")] = "Хозяин"
	var authors: Dictionary = node.server.access.authors.duplicate()
	var hosts: Dictionary = node.server.access.hosts.duplicate()
	_check(Lang.t(node.server.command("test bot-", Server.ROLE_PLAYER)).contains("host"), "a player may not give «test» there")
	_check(node.command("test bot-") == "There are no bots", "a host may: no bots yet")
	_check(node.command("test world ../%s" % folder).begins_with("No such world") and node.command("test world nowhere").begins_with("No such world"),
		"a world is named only by its folder under the saves")
	_check(node.command("test new 9").contains("world 9"), "a new world of a seed is asked for")
	_check(await _until(func() -> bool: return node.seed_value == 9 and node.server.listening and a.socket.ended)
		and a.socket.close_code == Protocol.CLOSE_RENEW, "the server goes over to it and the players are told to come again (%d)" % a.socket.close_code)
	_check(node.server.access.listed == listed and node.saves != null, "who may come in stays, and the new world is saved too")
	var kept: Dictionary = node.server.store.read_access() if node.server.store != null else {}
	_check(node.server.access.authors == authors and kept.get("authors") == authors
		and kept.get("hosts") == hosts, "the authors and the hosts stay too, written into the new world's access: %s %s, %s %s" % [authors, kept.get("authors"), hosts, kept.get("hosts")])
	# The guest comes back: known in the new world too, with the role, past the newcomers'
	# count (2026-12-03 audit NET-105).
	var guest := _bot("Гость", a.device, "", PORT + 1)
	_check(await _until(func() -> bool: return guest.reply.done) and node.server.moved_keys.has(a.key)
		and guest.reply.value.get("host") == true, "a player comes into the new world with their role: %s" % [guest.reply.value.get("host")])
	var back := _bot("Host", null, "", PORT + 1)
	_check(await _until(func() -> bool: return back.reply.done) and back.reply.value.get("seed") == 9
		and back.reply.value.get("playtest") == false and back.reply.value.has("host"), "a player comes into the new world: %s" % [back.reply.value.get("seed")])
	await _server_bot(node, back)
	_check(node.command("test worlds").contains(folder), "the saved worlds are listed by their folders")
	node.command("test world " + folder)
	_check(await _until(func() -> bool: return node.seed_value == first and node.server.listening and node.had_save),
		"and the server goes back to the first one, as it was saved")
	await _goes_back(node)


## The world of `node` put back to a copy of its own (WorldBackups, 2п item 3): what was dug since is whole again, the players
## come in again, and the world as it was before is a copy too.
func _goes_back(node: Node) -> void:
	var copies := func() -> Array: return node.saves.backups.list
	await _until(func() -> bool: return not node.saves.backups.busy())
	var had: int = copies.call().size()
	node.command("backup")
	_check(await _until(func() -> bool: return not node.saves.backups.busy()) and copies.call().size() == had + 1 and copies.call()[0].why == "asked",
		"the host has a copy of the world made: %s" % [copies.call()])
	var name: String = copies.call()[0].name
	var world = node.session.world
	var at := Vector3i(floori(node.spawn.x / WorldData.CELL), 0, floori(node.spawn.z / WorldData.CELL))
	at.y = world.surface_y(at.x, at.z) - 1
	var ground: int = world.get_cell(at.x, at.y, at.z)
	world.set_cell(at.x, at.y, at.z, Mat.AIR)
	node.server.access.banned_names.append("griefer")
	node.server._save_access()
	var here := _bot("Гость", null, "", PORT + 1)
	_check(await _until(func() -> bool: return here.reply.done) and here.reply.value.get("ok") == true, "a player is there")
	var ago = node.server
	_check(node.command("restore 1").contains(name), "it goes back to the copy")
	_check(await _until(func() -> bool: return node.server != ago and node.server.listening and here.socket.ended) and here.socket.close_code == Protocol.CLOSE_RENEW,
		"the players are told to come again (%d)" % here.socket.close_code)
	_check(node.session.world != world and node.session.world.get_cell(at.x, at.y, at.z) == ground and ground != Mat.AIR, "the ground dug since is whole again")
	_check("griefer" in node.server.access.banned_names, "who was banned since stays so")
	_check(copies.call().size() == had + 2 and copies.call()[0].why == "before" and copies.call()[1].name == name, "the world as it was before is a copy too: %s" % [copies.call()])
	var again := _bot("Гость", here.device, "", PORT + 1)
	_check(await _until(func() -> bool: return again.reply.done) and again.reply.value.get("ok") == true, "and they come in: %s" % [again.reply.value.get("ok")])
	node.server.access.banned_names.erase("griefer")
	node.server._save_access()


## A bot the server plays itself (ServerBot: where no process of the game can be
## started, a phone): it comes into the world with no connection, the others see it, it
## takes tasks and walks by the world's rules, and «test bot-» takes it away.
func _server_bot(node: Node, seen_by: Bot) -> void:
	var before: int = node.session.players.size()
	var n: int = node.test_commands.add_bot(true)
	var entry: Array = node.test_commands.bots.back()
	var bot = entry[2]
	_check(n == 1 and bot != null and node.session.players.size() == before + 1 and bot.account.bot
		and node.server.online() == before, "a bot of the server comes in without a connection: %d" % n)
	_check(await _until(func() -> bool: return seen_by.of(Protocol.PERSON).any(func(e: Array) -> bool:
			return e[1].any(func(p: Array) -> bool: return p[1] == "Bot1"))), "a player sees it")
	_check(await _until(func() -> bool: return bot.tasks > 0), "it takes tasks by itself")
	var from: Vector3 = bot.account.link.who.position
	bot.task = ""
	bot._start("walk")
	_check(await _until(func() -> bool: return bot.account.link.who.position.distance_to(from) > 0.5 * WorldData.CELL),
		"and walks by the world's rules")
	node.server.store.save(node.server)
	_check(not FileAccess.file_exists(node.store.dir + "/" + ServerStore.player_file(bot.account.key)),
		"it is not saved with the players")
	_check(node.command("test bot-") == "Bot1 left" and node.session.players.size() == before
		and not node.server.accounts.has(bot.account.key), "«test bot-» takes it out of the world")


## The host's commands (С5.3): give into a bag (by the item's id, its end or its
## name), tp to cells or to another player, ban (the player put out, the key and the
## name refused, kept in the world's save), unban, whitelist (only the names on it).
func _commands(node: Node, host: Bot) -> Array:
	var who = node.session.players[0]
	var before: int = who.inventory.count("resources:branch")
	var out: String = node.command("/give Host branch 3")
	_check(who.inventory.count("resources:branch") == before + 3 and out.begins_with("given"),
		"give puts the item into the player's bag: %s" % out)
	_check(node.command("give Host nothing_like_it").begins_with("no such item"), "give names a missing item")
	out = node.command("tp 1 4 30 -5")
	_check(who.position.distance_to(Vector3(4.5, 30, -4.5) * WorldData.CELL) < 0.01 and out.contains("4, 30, -5"),
		"tp puts the player at the cells: %s" % out)
	out = node.command("ban Host")
	_check(await _until(func() -> bool: return host.socket.ended) and node.server.accounts.is_empty(),
		"ban puts the player out: %s" % out)
	var again := _bot("Host", host.device, "", PORT + 1)
	var renamed := _bot("Другой", host.device, "", PORT + 1)
	var by_name := _bot("host", null, "", PORT + 1)
	_check(await _until(func() -> bool: return again.reply.done and renamed.reply.done and by_name.reply.done)
		and [again, renamed, by_name].all(func(b: Bot) -> bool: return b.reply.value.get("why") == Protocol.WHY_BANNED),
		"a banned player is refused by their device's key, under another name too, and by the name")
	var kept: Dictionary = node.saves.read_access()
	_check(kept.get("banned_keys", {}).has(host.key) and node.command("bans").contains("host"), "bans are kept in the world's save")
	node.command("unban Host")
	var back := _bot("Host", host.device, "", PORT + 1)
	_check(await _until(func() -> bool: return back.reply.done) and back.reply.value.get("ok") == true, "unban lets them in again")
	node.command("whitelist on")
	var stranger := _bot("Чужой", null, "", PORT + 1)
	_check(await _until(func() -> bool: return stranger.reply.done) and stranger.reply.value.get("why") == Protocol.WHY_LIST,
		"with the list on, a name not on it is refused (those here were put on it)")
	node.command("whitelist add чужой")
	var friend := _bot("Чужой", null, "", PORT + 1)
	_check(await _until(func() -> bool: return friend.reply.done) and friend.reply.value.get("ok") == true,
		"a name added to the list comes in")
	node.command("whitelist off")
	return [back, friend]


## The chat (С6): a line is heard by the players near, the speaker too, not by one far
## away; "/" is a command for a host only (op makes one), answered in the chat.
func _chat(node: Node, a: Bot, b: Bot) -> void:
	var server = node.server
	var spawn: Vector3 = a.reply.value.spawn
	var pa = server._find("Host").link.who
	var pb = server._find("Чужой").link.who
	pa.teleport(spawn)
	pb.teleport(spawn + Vector3(2.0, 0.0, 0.0))
	var hi = a.socket.net.request(Protocol.CHAT, ["  привет  "])
	var heard := func(bot: Bot, what: Array) -> bool: return bot.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1].slice(0, 3) == what)
	var id_a: int = a.reply.value.id
	_check(await _until(func() -> bool: return hi.done and heard.call(a, [id_a, "Host", "привет"]) and heard.call(b, [id_a, "Host", "привет"]))
		and hi.value == true, "a line of chat is heard by the player near and by the speaker, trimmed")
	_check(node.log_lines.any(func(l: String) -> bool: return l.contains("Host (%d): привет" % id_a)), "and written to the server's log")
	pb.teleport(spawn + Vector3(server.CHAT_RANGE + 5.0, 0.0, 0.0))
	var far = a.socket.net.request(Protocol.CHAT, ["too far"])
	_check(await _until(func() -> bool: return far.done and heard.call(a, [id_a, "Host", "too far"])), "the speaker hears their own line")
	await _frames(10)
	_check(not heard.call(b, [id_a, "Host", "too far"]), "a player beyond the chat's reach does not hear it")
	# A team: one near is invited and accepts; a line to the team reaches them far away.
	var id_b: int = b.reply.value.id
	pb.teleport(spawn + Vector3(2.0, 0.0, 0.0))
	var inv = a.socket.net.request(Protocol.TEAM_INVITE, [id_b])
	_check(await _until(func() -> bool: return inv.done and b.of(Protocol.INVITES).any(func(e: Array) -> bool: return e[1][0] == [[id_a, "Host"]]))
		and inv.value == true, "a player near is invited to a team, and told so")
	var yes = b.socket.net.request(Protocol.TEAM_ACCEPT, [id_a])
	_check(await _until(func() -> bool: return yes.done and a.of(Protocol.TEAM).any(func(e: Array) -> bool: return not e[1][0].is_empty() and e[1][0].members.size() == 2)),
		"accepts, and the team is told to its lead")
	pb.teleport(spawn + Vector3(server.CHAT_RANGE + 5.0, 0.0, 0.0))
	var ours = a.socket.net.request(Protocol.TEAM_CHAT, ["свои"])
	_check(await _until(func() -> bool: return ours.done and b.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1] == [id_a, "Host", "свои", true])),
		"a line to the team is heard by a member far away")
	var bye = b.socket.net.request(Protocol.TEAM_LEAVE, [])
	_check(await _until(func() -> bool: return bye.done) and bye.value == true and server.session.teams.teams.is_empty(), "the member leaves, and the team of one is gone")
	_check(b.of(Protocol.RULES).any(func(e: Array) -> bool: return e[1][0] is Dictionary and e[1][0].has("free_items")),
		"a player is told the server's rules of play after the welcome")
	server.session.rules.free_items = true
	_check(await _until(func() -> bool: return b.of(Protocol.RULES).any(func(e: Array) -> bool: return e[1][0].get("free_items") == true)),
		"and told them again when they change")
	server.session.rules.free_items = false
	var cmd = b.socket.net.request(Protocol.CHAT, ["/who"])
	_check(await _until(func() -> bool: return cmd.done and b.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1][0] == 0 and Lang.t(str(e[1][2])).contains("host"))),
		"a command from a player who is not a host is refused in the chat")
	_check(node.command("op Чужой").contains("Чужой") and server.is_host(b.key)
		and node.saves.read_access().get("hosts", {}).has(b.key),
		"op makes a host, kept in the world's save by the hash of their device's key")
	var who = b.socket.net.request(Protocol.CHAT, ["/who"])
	_check(await _until(func() -> bool: return who.done and b.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1][0] == 0 and str(e[1][2]).begins_with("Players online"))),
		"a host's command in the chat is done and answered there")
	_check(not a.of(Protocol.HEARD).any(func(e: Array) -> bool: return str(e[1][2]).begins_with("Players online")), "to them alone")
	# The hosts are told who comes, who is not let in and who is put out (NOTED); the
	# players are not. (The server's lines read in English here.)
	var noted := func(bot: Bot, what: String) -> bool: return bot.of(Protocol.NOTED).any(func(e: Array) -> bool:
		return e[1].size() == 1 and Lang.t(str(e[1][0])) == what)
	var guest := _bot("Гость", null, "", PORT + 1)
	_check(await _until(func() -> bool: return guest.reply.done and noted.call(b, "Гость joined the server for the first time")),
		"a host is told that a player came in for the first time")
	var reserved := _bot("Server", null, "", PORT + 1)
	_check(await _until(func() -> bool: return reserved.reply.done and noted.call(b, "Not let in: Server (the name is taken)")),
		"and that one was not let in, and why")
	node.command("kick Гость")
	_check(await _until(func() -> bool: return noted.call(b, "The host disconnected Гость")), "and that the host put one out")
	_check(not a.of(Protocol.NOTED).any(func(_e: Array) -> bool: return true) and not guest.of(Protocol.NOTED).any(func(_e: Array) -> bool: return true),
		"a player who is not a host is told none of it")
	node.command("deop Чужой")
	_check(not server.is_host(b.key), "deop takes it back")
	_check(not (await _said(b, "")) and not (await _said(b, "   ")), "an empty line is not said")


## What the server tells of itself to one who has not joined (Protocol.ABOUT): its name, players and fights as they
## are now, to no more questions than it should. Its message of the day: told with the welcome and when the host
## changes it (the window, `/motd` in the chat), the settings file keeps it; a player may not write it.
func _about(node: Node, a: Bot, b: Bot) -> void:
	var server = node.server
	var url := "ws://127.0.0.1:%d" % (PORT + 1)
	var asker := ServerAsker.new()
	asker.ask(url, 0.0)
	var heard := func() -> bool:
		asker.poll(1.0)
		return asker.state(url) != ServerAsker.ASKING
	_check(await _until(heard) and asker.state(url) == ServerAsker.TOLD, "a running server tells what it is before the hello")
	var f := asker.facts(url)
	_check(f.get("title") == "Дача" and f.get("online") == server.online() and f.get("most") == 16 and f.get("password") == false
		and f.get("pvp") == "all" and f.get("newcomer") == node.session.rules.newcomer_minutes, "as it runs now, the window's changes too: %s" % [f])
	var flood := {}
	for i in server.ABOUT_ASKS_LOCAL + 6:
		var ws := WebSocketPeer.new()
		ws.connect_to_url(url)
		flood[ws] = [false, null]
		# A few at a time: no more than PENDING_MAX may wait for their turn.
		await _until(func() -> bool:
			ws.poll()
			if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and not flood[ws][0]:
				flood[ws][0] = true
				ws.put_packet(Protocol.encode(Protocol.request(Protocol.ABOUT, 1, [])))
			if ws.get_available_packet_count() > 0:
				flood[ws][1] = Protocol.decode(ws.get_packet())
				ws.close()
			return ws.get_ready_state() == WebSocketPeer.STATE_CLOSED)
	var told: int = flood.values().filter(func(v: Array) -> bool: return v[1] != null).size()
	_check(told < flood.size() and told >= server.ABOUT_ASKS_LOCAL - 1 and node.log_lines.any(func(l: String) -> bool: return l.contains("security") and l.contains("too often")),
		"a flood of questions is not answered past the limit (%d of %d), and noted" % [told, flood.size()])
	server._asked.clear()
	_check(a.of(Protocol.MOTD).map(func(e: Array) -> Variant: return e[1]) == [[""]], "a player is told the message of the day with the welcome, none here")
	node.apply_settings({"motd": "Не бить новичков\nhttp://evil.example"})
	_check(await _until(func() -> bool: return [a, b].all(func(x: Bot) -> bool: return x.of(Protocol.MOTD).back()[1] == ["Не бить новичков\n…"])),
		"written in the host's window it is told to those here, its link cut")
	var cfg := ConfigFile.new()
	_check(cfg.load(Config.file) == OK and cfg.get_value("server", "motd") == "Не бить новичков\n…", "and kept in the settings file")
	var text := "Правила: " + "не бить новичков, ".repeat(14).strip_edges()
	node.server._find("Чужой").link.requests._chat_times.clear()
	var no = b.socket.net.request(Protocol.CHAT, ["/motd взлом"])
	_check(await _until(func() -> bool: return no.done) and node.config.motd == "Не бить новичков\n…", "a player's command does not write it")
	node.command("op Чужой")
	var yes = b.socket.net.request(Protocol.CHAT, ["/motd " + text])
	_check(await _until(func() -> bool: return yes.done and a.of(Protocol.MOTD).back()[1] == [text]) and text.length() > 160,
		"a host's does, longer than a line of chat (%d letters)" % text.length())
	node.command("deop Чужой")
	var late := _bot("Поздний", null, "", PORT + 1)
	_check(await _until(func() -> bool: return late.reply.done and not late.of(Protocol.MOTD).is_empty()) and late.of(Protocol.MOTD)[0][1] == [text]
		and not late.reply.value.has("motd"), "one who comes later is told it with the welcome")
	node.command("motd -")
	_check(await _until(func() -> bool: return late.of(Protocol.MOTD).back()[1] == [""]), "taken away, those here are told too")
	node.command("kick Поздний")
	await _until(func() -> bool: return late.socket.ended)


func _said(b: Bot, text: String) -> bool:
	var r = b.socket.net.request(Protocol.CHAT, [text])
	await _until(func() -> bool: return r.done)
	return r.value == true


## Things moved between players and a chest (С6): two players taking the same stack at
## once, a request sent twice, a connection lost while a transfer is on its way: the
## things are never more than they were. A chest out of reach is as none.
func _trades(node: Node, a: Bot, b: Bot) -> void:
	var server = node.server
	var spawn: Vector3 = a.reply.value.spawn
	var pa = server._find("Host").link.who
	var pb = server._find("Чужой").link.who
	pa.teleport(spawn)
	pb.teleport(spawn + Vector3(0.5, 0.0, 0.0))
	var stone := "resources:stone"
	pa.inventory.remove(stone, pa.inventory.count(stone))
	pb.inventory.remove(stone, pb.inventory.count(stone))
	var cell := Vector3i((spawn / WorldData.CELL).floor()) + Vector3i(2, 0, 2)
	var e: Dictionary = node.session.placed.put("tools:chest", cell)
	var chest = e.items
	chest.add(stone, 10)
	var total := func() -> int: return pa.inventory.count(stone) + pb.inventory.count(stone) + chest.count(stone)
	var slot: int = chest.slots.find([stone, 10])
	# Both ask in the same frame: the server does one request whole, then the other.
	var ra = a.socket.net.request(Protocol.BAG_MOVE, [cell, slot, null])
	var rb = b.socket.net.request(Protocol.BAG_MOVE, [cell, slot, null])
	_check(await _until(func() -> bool: return ra.done and rb.done), "two players take the same stack at once")
	_check(total.call() == 10 and chest.count(stone) == 0 and (pa.inventory.count(stone) == 10) != (pb.inventory.count(stone) == 10)
		and [ra.value, rb.value].count(10) == 1, "one gets it all, the other nothing: %s, %s (total %d)" % [ra.value, rb.value, total.call()])
	var holder = pa if pa.inventory.count(stone) == 10 else pb
	var bot: Bot = a if holder == pa else b
	var other: Bot = b if holder == pa else a
	# The same request twice, as a client sends it again after no answer.
	var from: int = holder.inventory.slots.find([stone, 10])
	var twice := Protocol.encode(Protocol.request(Protocol.BAG_PUT, 1 << 20, [null, from, cell, 0]))
	bot.socket.seal.put(bot.socket.ws, twice)
	bot.socket.seal.put(bot.socket.ws, twice)
	_check(await _until(func() -> bool: return chest.count(stone) > 0) and total.call() == 10,
		"a request sent twice moves the stack once (chest %d, total %d)" % [chest.count(stone), total.call()])
	await _frames(10)
	_check(total.call() == 10 and chest.count(stone) == 10, "and nothing more comes of it (chest %d)" % chest.count(stone))
	# Far from the chest it is as none: nothing goes in or out.
	pb.teleport(spawn + Vector3(30.0, 0.0, 0.0))
	pa.teleport(spawn + Vector3(30.0, 0.0, 0.0))
	var reach = other.socket.net.request(Protocol.BAG_MOVE, [cell, chest.slots.find([stone, 10]), null])
	var take = other.socket.net.request(Protocol.PROP_TAKE, [cell])
	_check(await _until(func() -> bool: return reach.done and take.done) and reach.value == null and take.value == false
		and chest.count(stone) == 10 and node.session.placed.at(cell) == e, "a chest out of reach is as none: nothing moves, it stays")
	# The connection lost right after a request: the stack is either moved or not, never both.
	pa.teleport(spawn)
	pb.teleport(spawn + Vector3(0.5, 0.0, 0.0))
	var lost: Bot = other
	var lost_who = pa if lost == a else pb
	lost.socket.net.request(Protocol.BAG_MOVE, [cell, chest.slots.find([stone, 10]), null])
	lost.socket.ws.poll()
	lost.socket.ws.close()
	_check(await _until(func() -> bool: return server.online() == 1), "the connection is lost mid-transfer")
	_check(total.call() == 10, "the stack is in one place: bag %d, chest %d" % [lost_who.inventory.count(stone), chest.count(stone)])
	var again := _bot(lost.name, lost.device, "", PORT + 1)
	_check(await _until(func() -> bool: return again.reply.done and again.of(Protocol.YOU).size() > 0) and again.reply.value.get("ok") == true,
		"the player comes back")
	var told: Dictionary = again.of(Protocol.YOU)[0][1].inventory if again.of(Protocol.YOU).size() > 0 else {}
	_check(told == lost_who.inventory.to_dict() and total.call() == 10, "to the bag as the server keeps it, the stones %d in all" % total.call())


## The server's guard over a socket (stage 7, docs/security/): a name in the world or the
## server's own is not taken, a connection sending far more than a client does is put
## out (4003) and noted in the log, a host made by op may not stop the server.
func _security(node: Node) -> void:
	var server = node.server
	var twin := _bot("Чужой", null, "", PORT + 1)
	var fake := _bot("server", null, "", PORT + 1)
	_check(await _until(func() -> bool: return twin.reply.done and fake.reply.done)
		and twin.reply.value.get("why") == Protocol.WHY_TAKEN and fake.reply.value.get("why") == Protocol.WHY_TAKEN,
		"a name in the world, or the server's own, is not taken: %s, %s" % [twin.reply.value, fake.reply.value])
	var loud := _bot("Шумный", null, "", PORT + 1)
	_check(await _until(func() -> bool: return loud.reply.done) and loud.reply.value.get("ok") == true, "a third player comes in")
	var noise := Protocol.encode(Protocol.event("noise", []))
	for i in 8:
		if loud.socket.ended:
			break
		for j in 900:
			loud.socket.seal.put(loud.socket.ws, noise)
		await _frames(1)
	_check(await _until(func() -> bool: return loud.socket.ended) and loud.socket.close_code == server.CLOSE_FLOOD,
		"a connection that floods the server is put out (code %d)" % loud.socket.close_code)
	_check(node.log_lines.any(func(l: String) -> bool: return l.contains("security") and l.contains("flood")),
		"and the security log says why")
	var quiet := _bot("Тихий", null, "", PORT + 1)
	_check(await _until(func() -> bool: return quiet.reply.done) and quiet.reply.value.get("ok") == true, "another comes in")
	node.command("op Тихий")
	var stop = quiet.socket.net.request(Protocol.CHAT, ["/stop"])
	_check(await _until(func() -> bool: return stop.done and quiet.of(Protocol.HEARD).any(func(e: Array) -> bool: return str(e[1][2]).contains("owner")))
		and server.listening and not server.stopping, "a host made by op may not stop the server: the owner's command")
	node.command("deop Тихий")
	var line = quiet.socket.net.request(Protocol.CHAT, ["раз\nдва\u202E"])
	_check(await _until(func() -> bool: return line.done and quiet.of(Protocol.HEARD).any(func(e: Array) -> bool: return e[1][2] == "раз два")),
		"a line of chat comes out on one line, its hidden marks gone")
	await _overload(server, quiet)


## A hacked client that draws and undoes a big floor of the blueprint over and over: its
## requests wait for their turn (Server.WORK_SHARE), the others are answered meanwhile.
func _overload(server, quiet: Bot) -> void:
	var heavy := _bot("Тяжёлый", null, "", PORT + 1)
	_check(await _until(func() -> bool: return heavy.reply.done) and heavy.reply.value.get("ok") == true, "one more comes in")
	var peer = server.accounts[heavy.key].peer
	var who = peer.account.link.who
	who.inventory.add("materials:planks", 5)
	_input_at(heavy, who.at, ["materials:planks", ""])
	var c := Vector3i((who.at / WorldData.CELL).floor())
	var asked: Array = []
	for i in 80:
		asked.append(heavy.socket.net.request(Protocol.PLAN,
			["plane", c - Vector3i(15, 0, 15), c + Vector3i(15, 0, 15), 1, 1, false, 0]))
		asked.append(heavy.socket.net.request(Protocol.PLAN_UNDO, []))
	_check(await _until(func() -> bool: return peer.waiting.size() > 0), "%d dear requests of one player at once: some wait" % asked.size())
	_input_at(heavy, who.at, ["", ""])
	var light = quiet.socket.net.request(Protocol.TIME, [])
	_check(await _until(func() -> bool: return light.done and who.hands == ["", ""]) and peer.waiting.size() > 0,
		"another's request is answered, and that player's body heard, while %d of them wait" % peer.waiting.size())
	var done := asked.filter(func(r) -> bool: return r.done).size()
	var next := asked.slice(done, done + 4)
	_check(await _until(func() -> bool: return next.all(func(r) -> bool: return r.done)) and not heavy.socket.ended
		and next.any(func(r) -> bool: return r.value is int and r.value > 0),
		"they are done in their turn, the player stays")
	heavy.socket.leave()
	await _until(func() -> bool: return heavy.socket.ended)


## A host's own mod put on the server over the socket (Protocol.MOD_PUT, stage 2 item 3
## step 7): refused to a host by op alone, then, named an author by the owner, taken in pieces under the server's inbound buffer; its
## bundle joins the world's and the players are told the new files (MODS).
func _mod_put(node: Node) -> void:
	var server = node.server
	var dir := "user://test_mod_put"
	ModZip.erase(dir)
	ModFiles.extra_dir = dir
	OwnMods.make("mine", "Mine")
	OwnMods.put("mine", "items", {"id": "pebble", "title": "[mine.items.pebble]", "weight": 0.1, "stack": 10})
	# A picture of noise, so the zip is more than one piece.
	var noise := Image.create(300, 300, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in 300:
		for x in 300:
			noise.set_pixel(x, y, Color(rng.randf(), rng.randf(), rng.randf(), 1.0))
	DirAccess.make_dir_recursive_absolute(dir.path_join("mine/icons"))
	noise.save_png(dir.path_join("mine/icons/noise.png"))
	var bytes := ModZip.pack(dir.path_join("mine"))
	var n := ceili(bytes.size() / float(Protocol.MOD_PIECE))
	ModZip.erase(dir.path_join("mine"))
	ModFiles.read_extra()
	var author := _bot("Автор", null, "", PORT + 1)
	_check(await _until(func() -> bool: return author.reply.done) and author.reply.value.get("ok") == true, "an author comes in")
	var first = author.socket.net.request(Protocol.MOD_PUT, ["mine", 0, n, bytes.slice(0, Protocol.MOD_PIECE)])
	node.command("op Автор")
	_check(await _until(func() -> bool: return first.done) and first.value is Dictionary and first.value.error == "[editor_server_authors_only]"
		and not DirAccess.dir_exists_absolute(dir.path_join("mine")), "a player who is no author puts no mod on the server")
	var as_host = author.socket.net.request(Protocol.MOD_PUT, ["mine", 0, n, bytes.slice(0, Protocol.MOD_PIECE)])
	_check(await _until(func() -> bool: return as_host.done) and as_host.value is Dictionary and as_host.value.error == "[editor_server_authors_only]",
		"nor a host made by op alone")
	node.command("author Автор")
	_check(await _until(func() -> bool: return author.of(Protocol.HEARD).any(func(e: Array) -> bool: return str(e[1][2]) == "[you_may_put_your_mods]")),
		"the owner's «author» lets them, and tells them so")
	var reply = null
	for i in n:
		var r = author.socket.net.request(Protocol.MOD_PUT, ["mine", i, n, bytes.slice(i * Protocol.MOD_PIECE, (i + 1) * Protocol.MOD_PIECE)])
		await _until(func() -> bool: return r.done)
		reply = r.value
	_check(n >= 2 and reply is Dictionary and reply.get("error") == "" and reply.get("files") == 4
		and FileAccess.file_exists(dir.path_join("mine/icons/noise.png")), "a host's mod comes in %d pieces and is unpacked: %s" % [n, reply])
	_check("mine" in server.world_info.mods and server.content.list.has("mine/icons/noise.png") and Items.has("mine:pebble")
		and await _until(func() -> bool: return author.of(Protocol.MODS).any(func(e: Array) -> bool: return e[1][0] == server.content.digest)),
		"its bundle joins the world's and the players are told its files")
	_check(not author.socket.ended, "the connection stays")
	node.command("unauthor Автор")
	node.command("deop Автор")
	server.world_info.mods.erase("mine")
	Content.BUNDLES = server.world_info.mods.duplicate()
	ModZip.erase(dir)
	ModFiles.extra_dir = ""
	ModFiles.read_extra()
	node.command("reload")
	author.socket.leave()
	await _until(func() -> bool: return author.socket.ended)
