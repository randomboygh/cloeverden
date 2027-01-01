extends RefCounted
## How the player plays (user's picks 2026-12-27; docs/systems/logs.md «How it is played»): what their time goes to, what
## they do again and again, tried and left or never tried, when each thing was done first, what is refused them, what they
## die of and how each visit ended. Counted over all worlds on this device, only while «Help improve the game» is on
## (Settings.improve, docs/PRIVACY.md); taken back, all of it is erased (`forget`). It leaves the device by the player's own
## hand alone: the tab «Game» of «Detailed data» (DiagReport) and the player's page «How I play» (PlayWindow) show it.
##
## It asks nothing of the server: it hears what this client asks and what is answered (Connection.answered), what is said on
## the screen (MessageLog.told) and looks at the player each frame (`step`). A refusal is a message said within SAID_MS of an
## ask answered with nothing. Names, places and the player's own words are not in it.
##
## Beside the numbers it keeps the journal's lines on the player's actions of the last half an hour or more on the disk
## (Journal.detail_sink; FILES files, a new one each PART_S), so that they outlive a crash. `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const DIR := "user://play"
const VERSION := 1
## What may be done, in the order of the page; the last three are no asks but how the time goes between them.
const DEEDS := ["gather", "craft", "build", "blueprint", "farm", "fish", "fight", "animals", "boat", "rope", "music", "kite",
	"write", "cards", "looks", "sleep", "others", "bag", "walk", "stand"]
const BETWEEN := ["bag", "walk", "stand"]
## The deed an ask is; the action button's and the blow's go by what the hand holds (HELD), else they gather.
const ASKS := {
	Protocol.GATHER: "gather", Protocol.PLACE: "build", Protocol.PLAN: "build", Protocol.PLAN_THING: "build",
	Protocol.PLAN_COPY: "blueprint", Protocol.PLAN_BLUEPRINT: "blueprint", Protocol.BUILD: "build",
	Protocol.PROP_PUT: "build", Protocol.PROP_PUT_AT: "build", Protocol.PROP_MOVE: "build", Protocol.LIGHT_PUT: "build",
	Protocol.FARM: "farm", Protocol.FARM_WORK: "farm", Protocol.PLANT: "farm", Protocol.PLANT_AT: "farm",
	Protocol.CRAFT: "craft", Protocol.REPAIR: "craft", Protocol.SHARPEN: "craft", Protocol.REDYE: "craft",
	Protocol.REDYE_THING: "craft", Protocol.DRAW: "fight", Protocol.GUARD: "fight", Protocol.SHOOT: "fight", Protocol.TEND: "animals",
	Protocol.NAME_ANIMAL: "write",
	Protocol.VESSEL_BOARD: "boat", Protocol.VESSEL_LAUNCH: "boat", Protocol.ROPE_THROW: "rope", Protocol.ZIP_TAP: "rope", Protocol.ZIP_TAKE: "rope", Protocol.KITE: "kite",
	Protocol.PLAY_MELODY: "music", Protocol.PLAY_JOIN: "music", Protocol.PLAY_NOTE: "music", Protocol.MELODY_SAVE: "music",
	Protocol.BOOK_WRITE: "write", Protocol.BOOK_SIGN: "write", Protocol.NOTE_WRITE: "write", Protocol.SIGN_WRITE: "write",
	Protocol.PAINT: "write", Protocol.PHOTO_PRINT: "write", Protocol.CARVE: "build", Protocol.HEDGE_TRIM: "farm", Protocol.ALBUM_MAKE: "cards", Protocol.ALBUM_TAKE: "cards", Protocol.MIRROR_LOOKS: "looks",
	Protocol.SLEEP: "sleep", Protocol.LIE_IN: "sleep", Protocol.CHAT: "others", Protocol.TEAM_CHAT: "others",
	Protocol.TEAM_INVITE: "others", Protocol.TEAM_ACCEPT: "others", Protocol.TRADE_ASK: "others",
	Protocol.DUEL_ASK: "others", Protocol.CARRY_ASK: "others", Protocol.CREW_JOIN: "others",
	Protocol.CARD_BEGIN: "others", Protocol.CARD_JOIN: "others", Protocol.CARD_ACT: "others",
}
const BY_HAND := [Protocol.DIG, Protocol.FRONT]
const HELD := {"sword": "fight", "bow": "fight", "sling": "fight", "spear": "fight", "rod": "fish", "net": "fish",
	"leister": "fish", "cast_net": "fish", "hoe": "farm", "can": "farm", "sickle": "farm", "shears": "animals"}
## What is worth telling when it was done first.
const FIRSTS := ["tool", "fire", "block", "farm", "fish", "bed", "death"]
## An ask keeps its deed going so long, s; walking counts from this pace, world units a second.
const GOES_ON := 12.0
const WALKS := 0.5
## A message this soon after a refused ask tells why, ms.
const SAID_MS := 700
## Or so soon before it: the server says why, then answers.
const BEFORE_MS := 100
## Tried and left: at most this many times, the last so long ago, s of play.
const FEW := 2
const LEFT_S := 1800.0
## The visits kept; one goes on when the game is opened again within so many seconds.
const VISITS := 20
const SAME_VISIT := 300
## The most kinds of refusal kept: each thing it is about is one.
const MOST := 200
## What stands in a refusal for a name, which is not kept: a player's, or a dog's in a line of DOGS.
const SOMEONE := "[player_n2]"
const A_DOG := "[core.cards.dog]"
const DOGS := "[dog_"
## Refusals with the name of somebody's land: told without it.
const LANDS := ["[territory_no_entry]", "[territory_not_allowed_here]"]
const A_LAND := "[this_is_someone_elses_territory]"
## Seconds of play between the writes of the numbers; of the lines, on the disk and in the browser's store.
const EVERY := 30.0
const LINES_EVERY := 10.0
const LINES_EVERY_WEB := 60.0
## The files of the lines: each holds so many seconds, and no more letters than this.
const FILES := 3
const PART_S := 900
const PART_MOST := 262144

var game
## Everything counted (_empty).
var data := {}
var _net = null
var _messages = null
var _shop = null
var _deed := ""
var _deed_left := 0.0
var _refused_at := -SAID_MS - 1
## The last message said that no refusal is known for yet (`nameless`) and when.
var _said := ""
var _said_at := 0
var _was := Vector3.INF
var _was_dead := false
var _wait := 0.0
var _lines_wait := 0.0
var _lines: PackedStringArray = []
var _dir := DIR


func _init(g = null, dir := DIR) -> void:
	game = g
	_dir = dir
	data = _read()


## The log of `g`, or in the main menu's own scene, which has none, one that reads what the disk holds.
static func of(g) -> RefCounted:
	return g.play_log if g.play_log != null else load("res://src/client/game/play_log.gd").new(g)


static func _empty() -> Dictionary:
	return {"version": VERSION, "since": int(Time.get_unix_time_from_system()), "time": {}, "n": {}, "last": {}, "first": {},
		"refused": {}, "died": {}, "crafts": 0, "dropped": 0, "together": false, "visits": []}


# --- Counting --------------------------------------------------------------------------------------

## A frame of play went by; `playing`: the player is at the game, not at its menus.
func step(delta: float, playing: bool) -> void:
	if not _counts():
		return
	_listen()
	var dead: bool = game.character.is_dead()
	if dead and not _was_dead:
		_died(game.character.died_of())
	_was_dead = dead
	if playing:
		_spend(delta)
	_wait += delta
	if _wait >= EVERY:
		_wait = 0.0
		save()
	_lines_wait += delta
	if _lines_wait >= (LINES_EVERY_WEB if OS.has_feature("web") else LINES_EVERY):
		_lines_wait = 0.0
		write_lines()


## Whether this game counts: agreed to, and played by the player.
func _counts() -> bool:
	return game != null and game.settings.improve and game.bot == null and game.world_seed != WorldStore.BENCH_SEED


func _listen() -> void:
	if game.net != _net:
		_net = game.net
		if _net != null:
			_net.answered.connect(heard)
	if game.hud.messages != _messages:
		_messages = game.hud.messages
		_messages.told.connect(_on_told)
	if game.workshop != _shop:
		_shop = game.workshop
		_shop.made.connect(func(r: Dictionary) -> void:
			if Tools.is_tool_item(r.get("makes", "")):
				first("tool"))
	if game.host == null:
		data.together = true
	if not Journal.detail_sink.is_valid():
		Journal.detail_sink = _on_line
		_lines.append("# %s, started %s" % [Protocol.build_version(), Journal.started_at])


func _spend(delta: float) -> void:
	var at: Vector3 = game.player.position
	var pace := 0.0 if not _was.is_finite() or delta <= 0.0 else Vector2(at.x - _was.x, at.z - _was.z).length() / delta
	_was = at
	_deed_left -= delta
	var now := _deed
	if _deed_left <= 0.0:
		now = "bag" if game.hud.bag_open() else ("walk" if pace > WALKS else "stand")
	_add("time", now, delta)
	var v := _visit()
	v.s += delta
	v.at = int(Time.get_unix_time_from_system())
	if now != "stand":
		v.end = now


## The server answered ask `kind` with `value` (Connection.answered).
func heard(kind: String, args: Array, value: Variant) -> void:
	if not _counts():
		return
	# A blow at nothing answers with its swing alone (WorldActions.IDLE_SWING).
	if not value or value is Dictionary and value.size() == 1 and value.has("swing"):
		if _said != "" and Time.get_ticks_msec() - _said_at <= BEFORE_MS:
			_refuse(_said)
		else:
			_refused_at = Time.get_ticks_msec()
		return
	if kind == Protocol.CRAFT:
		data.crafts += 1
	elif kind in [Protocol.CRAFT_CANCEL, Protocol.CRAFT_CANCEL_ALL]:
		data.dropped += 1
	var deed: String = ASKS.get(kind, "")
	if kind in BY_HAND:
		deed = HELD.get(Tools.of(game.character.held()).get("tool", ""), "gather")
	if deed == "" or kind == Protocol.SLEEP and args == [false]:
		return
	_deed = deed
	_deed_left = GOES_ON
	_add("n", deed, 1)
	data.last[deed] = played()
	match deed:
		"build":
			first("fire" if kind in [Protocol.PROP_PUT, Protocol.PROP_PUT_AT] and _burns(str(args[0])) else "block")
		"sleep":
			first("bed")
		"farm", "fish":
			first(deed)


func _burns(item: String) -> bool:
	return Items.get_item(item).get("fire", {}).get("here", false)


## What was done for the first time, when it was.
func first(what: String) -> void:
	if not data.first.has(what):
		data.first[what] = played()


func _on_told(e: Dictionary) -> void:
	if e.kind != MessageLog.SAID or not _counts():
		return
	var said := nameless(e.text)
	if said == "":
		return
	if Time.get_ticks_msec() - _refused_at <= SAID_MS:
		_refuse(said)
	else:
		_said = said
		_said_at = Time.get_ticks_msec()


## Message `text` (a key or a Lang.line) with the game's own words and the numbers in it, but no name; "" for what is no key,
## which may hold anything.
static func nameless(text: String) -> String:
	var parts := MessageLog.parts_of(text)
	var key: String = parts[0]
	if not Lang.is_key(key):
		return ""
	if key in LANDS:
		return A_LAND
	var values := []
	for v: Variant in parts.slice(1):
		if v is String and v != "":
			v = nameless(v)
			if v == "":
				v = A_DOG if key.begins_with(DOGS) else SOMEONE
		values.append(v)
	return Lang.line(key, values)


## An ask was refused, `said` (`nameless`) says why; the message and the refusal are each taken once. One with other
## numbers is the same refusal, told with the last ones.
func _refuse(said: String) -> void:
	_said = ""
	_refused_at = -SAID_MS - 1
	var n: float = 1
	if not data.refused.has(said):
		var kind := _numberless(said)
		for other: String in data.refused.keys():
			if MessageLog.parts_of(other).size() > 1 and _numberless(other) == kind:
				n += data.refused[other]
				data.refused.erase(other)
	if data.refused.size() < MOST or data.refused.has(said):
		_add("refused", said, n)
	_visit().refused = said


static func _numberless(said: String) -> Array:
	return MessageLog.parts_of(said).filter(func(v: Variant) -> bool: return v is String)


func _died(cause: String) -> void:
	# Of a player only that it was one.
	cause = "player:" if cause.begins_with("player:") else cause
	_add("died", cause, 1)
	first("death")
	_visit().died = int(_visit().get("died", 0)) + 1


func _add(what: String, key: String, n: float) -> void:
	data[what][key] = data[what].get(key, 0) + n


## The visit going on: the last one, or a new one after a while away.
func _visit() -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	if data.visits.is_empty() or now - int(data.visits.back().at) > SAME_VISIT:
		data.visits.append({"from": now, "at": now, "s": 0.0, "end": "", "refused": "", "died": 0})
		if data.visits.size() > VISITS:
			data.visits.pop_front()
	return data.visits.back()


# --- What it tells ---------------------------------------------------------------------------------

## Seconds played.
func played() -> float:
	return data.time.values().reduce(func(sum: float, s: float) -> float: return sum + s, 0.0)


## [deed, seconds], the longest first.
func times() -> Array:
	return _sorted(data.time)


## What was done a time or two, long ago.
func left() -> Array:
	return DEEDS.filter(func(d: String) -> bool:
		return data.n.has(d) and data.n[d] <= FEW and played() - data.last.get(d, 0.0) >= LEFT_S)


## What was never done; what takes others only once they have played with some.
func untried() -> Array:
	return DEEDS.filter(func(d: String) -> bool:
		return not d in BETWEEN and not data.n.has(d) and (d != "others" or data.together))


func refused() -> Array:
	return _sorted(data.refused)


func died() -> Array:
	return _sorted(data.died)


static func _sorted(of: Dictionary) -> Array:
	var out := of.keys().map(func(k: String) -> Array: return [k, of[k]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


# --- The files -------------------------------------------------------------------------------------

func save() -> void:
	DirAccess.make_dir_recursive_absolute(_dir)
	var path := _dir.path_join("play.json")
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)


## What the file holds, each part of it checked by its kind; a new one for none.
func _read() -> Dictionary:
	var out := _empty()
	var path := _dir.path_join("play.json")
	if not FileAccess.file_exists(path):
		return out
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or json.data.get("version") != VERSION:
		return out
	for k: String in ["since", "crafts", "dropped"]:
		if json.data.get(k) is float:
			out[k] = int(json.data[k])
	out.together = json.data.get("together") == true
	for k: String in ["time", "n", "last", "first", "refused", "died"]:
		var d: Variant = json.data.get(k)
		for key: String in d if d is Dictionary else {}:
			if d[key] is float:
				out[k][key] = d[key]
	for v: Variant in json.data.visits if json.data.get("visits") is Array else []:
		if v is Dictionary and v.get("from") is float and v.get("at") is float and v.get("s") is float:
			out.visits.append({"from": int(v.from), "at": int(v.at), "s": v.s, "end": str(v.get("end", "")),
				"refused": str(v.get("refused", "")), "died": int(v.get("died", 0))})
	return out


func _on_line(e: Array) -> void:
	if e[2] in ["act", "ui", "report"] and _counts():
		_lines.append("%s %s" % [Time.get_time_string_from_system(), Journal.line(e)])


## Puts the lines not written yet into the newest file, a new one in the oldest's place once it is full.
func write_lines() -> void:
	if _lines.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	var files := line_files()
	var path: String = files.back() if not files.is_empty() else ""
	var now := int(Time.get_unix_time_from_system())
	if path == "" or now - int(path.get_file()) > PART_S or FileAccess.open(path, FileAccess.READ).get_length() > PART_MOST:
		while files.size() >= FILES:
			DirAccess.remove_absolute(files.pop_front())
		path = _dir.path_join("%d.log" % now)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	_lines.clear()


## The files of the lines, the oldest first (each named by the moment it began).
func line_files() -> Array:
	if not DirAccess.dir_exists_absolute(_dir):
		return []
	var out := Array(DirAccess.get_files_at(_dir)).filter(func(f: String) -> bool: return f.ends_with(".log"))
	out.sort()
	return out.map(func(f: String) -> String: return _dir.path_join(f))


## The last actions, the oldest first, those of the run before a crash too.
func lines() -> Array:
	write_lines()
	var out := []
	for p: String in line_files():
		out.append_array(Array(FileAccess.get_file_as_string(p).split("\n", false)))
	return out


## The consent taken back, or «Clear tab»: nothing of it stays.
func forget() -> void:
	data = _empty()
	_lines.clear()
	if DirAccess.dir_exists_absolute(_dir):
		for f in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir.path_join(f))
