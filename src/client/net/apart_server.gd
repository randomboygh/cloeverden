extends Node
## The server of its own on this computer as the game sees it (2ю item 5): a process without a window, which the menu
## started (`launch`, LocalHost.launch) or which was left running, by the game or by the start scripts, and goes on when
## the game is closed. The game finds it by the note it leaves (ServerNote) and asks at the door of its world (Knock, Door;
## the answers are HostDoor's) how it stands: in short for the menu, all of it while its window is open (`watched`). For
## that window it has the fields of the server made in the game that HostScreen reads (ServerMain: `config`, `server`,
## `session`, `tunnel`, `log_lines`, `store`), filled with what it told last, and `command` and `apply_settings`, which
## go to it and show with the next answer. The game plays there over a socket, as on any server.
##
## There is one of it a run of the game (`one`), under the tree's root over the game's scenes, on a computer alone. Nothing
## heavy is loaded with this script: the menu's own scene has it there too.

const Door := preload("res://src/shared/world/door.gd")
const Knock := preload("res://src/shared/world/knock.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ServerNote := preload("res://src/shared/world/server_note.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const Journal := preload("res://src/shared/log/journal.gd")
## Loaded when the window asks for them: the world's content comes with them.
const LOCAL_HOST := "res://src/client/net/local_host.gd"
const FIGHT_LOG := "res://src/shared/game/people/fight_log.gd"

## Seconds between two looks for a server that is not known of, and between two asks of one that is: for the menu, for
## its window.
const FIND_EVERY := 2.0
const ASK_EVERY := 2.0
const WATCH_EVERY := 0.5
## Seconds between two looks whether what the game alone keeps of the host's character (`own_parts`) is another than told.
const OWN_EVERY := 3.0
## Seconds a server is given to stop where the game waits for it (ServerLink.stop_apart).
const GONE_WITHIN := 15.0

enum {NONE, ASKING, UP}

## That of this run of the game, null where there is none: on a phone, in a browser, in tests and tools (`watch`).
static var one: Node = null

## It was found, it is gone, or what the menu shows of it is another (its name, how many are on it).
signal changed
## It has stopped: the connections closed, its world saved and let go.
signal stopped

var state := NONE
## What it said of itself last (HostDoor), {} while there is none.
var told := {}
## Why the one started here did not start, "" when it did or none was; whether it is starting, and its process.
var failed := ""
var starting := false
var pid := -1
## It was asked to stop here (`stop`), true till another is found: the game's connection to it closing is no failure.
var stopping := false
## Its window is open: all of it is asked for, and often; the game is on it: all of it too, as the settings tell of it.
var watched := false:
	set(value):
		watched = value
		if value:
			_next = 0.0
var joined := false:
	set(value):
		joined = value
		if value:
			_next = 0.0
## Asks the game for what it alone keeps of the host's own character (SaveGame.own_parts); not valid while the player is
## not on this server as that character.
var own_parts := Callable()

## For the window: as ServerMain has them, `config` null till all of it was told.
var config = null
var server := Players.new()
var session := Fights.new()
var tunnel: Way = null
var log_lines: Array = []
var store := Folder.new()
## Not null while it saves its world (ServerMain.saves).
var saves: Variant = null
var _knock: Knock = null
## The note it was looked for by (ServerNote).
var _note := {}
## What is done with the answers that are on their way, in the order they were asked for.
var _asked: Array[Callable] = []
var _next := 0.0
var _own_at := 0.0
var _own_told := 0
## The keys it was told its host goes by, and whether it has answered (knows).
var _keys := []
var _known := false


## The world it plays: its folder (WorldStore.dir).
class Folder extends RefCounted:
	var dir := ""


## The players on the server, and who may come in (Server).
class Players extends RefCounted:
	var access := {"banned_keys": {}, "banned_names": [], "listed_only": false, "listed": [], "cheaters": {}, "owners": {}}
	var stopping := false
	var _players: Array = []
	var _online := 0

	func players() -> Array:
		return _players

	func online() -> int:
		return _online

	func is_host(key: String) -> bool:
		return _players.any(func(p: Player) -> bool: return p.key == key and p.host)


## One of them (Server.Account): `peer` is not null while they are connected.
class Player extends RefCounted:
	var id := 0
	var name := ""
	var key := ""
	var peer: Variant = null
	var bot := false
	var host := false


## Its fights (Session.fight_log), made when the window asks for them.
class Fights extends RefCounted:
	var fight_log:
		get:
			if fight_log == null:
				fight_log = load(FIGHT_LOG).new()
				fight_log.stamp = -1
			return fight_log
	## The stamp of the journal it has, null for none yet.
	var stamp: Variant = null


## Its way from the internet (Tunnel).
class Way extends RefCounted:
	var url := ""
	var links := 0
	var _told := {}

	func link() -> String:
		return str(_told.get("link", ""))

	func told() -> Dictionary:
		return _told


func _init() -> void:
	name = "ApartServer"
	process_mode = PROCESS_MODE_ALWAYS


## Has the game know of a server of its own from now on, found or started: called by each scene, `tree_root` the tree's root.
static func watch(tree_root: Node) -> void:
	if one == null and OS.has_feature("pc"):
		one = new()
		tree_root.add_child.call_deferred(one)


## Whether a server of its own runs and has said how it stands.
func up() -> bool:
	return state == UP and not told.is_empty()


## Whether it runs the code of this game: one of another version, left running as the game was updated, lets it not in.
func same() -> bool:
	return told.get("code") == Protocol.code_version()


## The folder of the world it plays, "" while none is known.
func world_dir() -> String:
	return store.dir


## Whether it plays the world of folder `dir`.
func plays(dir: String) -> bool:
	return up() and dir != "" and world_dir().simplify_path() == dir.simplify_path()


## Its window is about to open: true once all that is shown there is known, false when the server is gone first.
func look_all() -> bool:
	watched = true
	while up() and config == null:
		await get_tree().process_frame
	return up()


## Goes on from `knock`, which found a server of its own at the door of a world: one the note does not name (a server started
## with settings kept elsewhere) is known by it too.
func adopt(knock: Knock) -> void:
	if state == UP:
		knock.close()
		return
	_forget()
	_knock = knock
	state = ASKING


## The address the game of this computer joins it at.
func url() -> String:
	var bind := str(told.get("bind", "*"))
	return "ws://%s:%d" % [bind if bind.is_valid_ip_address() and bind.contains(".") and bind != "0.0.0.0" else Door.HERE, int(told.get("port", 0))]


## Starts the server with the settings `values` as a process of its own (LocalHost.launch); `up` once it listens, or
## `failed` says why it did not start.
func launch(values: Dictionary, own_keys: Array, other_keys: Array = []) -> void:
	_forget()
	failed = ""
	stopping = false
	ServerNote.clear()
	pid = load(LOCAL_HOST).launch(values, own_keys, other_keys)
	starting = true
	_next = 0.0
	Journal.info("server", "started apart from the game: process %d" % pid, true)


## Asks it to stop, told first what it is to save of the host's character; `stopped` once it has.
func stop() -> void:
	stopping = true
	tell_own()
	command("stop")


## Does the host's command `line`; what it says of it comes with the log.
func command(line: String) -> String:
	_ask({"ask": Door.RUN, "line": line})
	_next = 0.0
	return ""


## How it keeps up (ServerLoad.told), as told last; {} while only the short look came (`watched`).
func load_told() -> Dictionary:
	return told.get("load", {})


## The copies of its world (WorldBackups.told), as told last.
func backups_told() -> Dictionary:
	return told.get("backups", {})


## A line for its log: it writes the commands and their answers into it itself.
func say(_text: String) -> void:
	pass


## Settings of its own changed while it runs (ServerMain.apply_settings).
func apply_settings(values: Dictionary) -> void:
	_ask({"ask": Door.SET, "values": values})
	_next = 0.0


## Whether it knows that the player of this computer goes by `keys` (ServerLink.own_keys), their other characters by `others`
## (ServerLink.other_keys): it is told the first time. The game
## waits for that before it says hello there: whose the world's own character is follows from it (Server.owned_by).
func knows(keys: Array, others := []) -> bool:
	if not up():
		return true
	if keys != _keys:
		_keys = keys.duplicate()
		_known = false
		_ask({"ask": Door.KEYS, "keys": keys, "others": others}, _on_known)
	return _known


func _on_known(said: Dictionary) -> void:
	_known = true
	told.own = said.get("own", "")


## Player `id` on it is its host: the one of this computer.
func make_host(id: int) -> void:
	_ask({"ask": Door.HOST, "id": id})


func _ask(what: Dictionary, done := Callable()) -> void:
	if state == UP and _knock.line != null:
		_knock.line.put(what)
		_asked.append(done)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	match state:
		NONE:
			if now >= _next:
				_next = now + (0.2 if starting else FIND_EVERY)
				_find()
		ASKING:
			if _knock.poll() == Knock.TAKEN and _knock.card.get("who") == WorldHold.SERVER and _knock.line != null:
				state = UP
				stopping = false
				_look(now)
			elif _knock.state != Knock.ASKING:
				if not _knock.card.get("busy", false) and not _note.is_empty() and ServerNote.read() == _note:
					# Whoever left the note is no more: it is not asked after again.
					ServerNote.clear()
				_forget()
		UP:
			_talk(now)


## Looks for the note of a server; of one started here, whether it is still on its way.
func _find() -> void:
	var note := ServerNote.read()
	if note.get("world") is String:
		_note = note
		_knock = Knock.new(note.world)
		state = ASKING
	elif starting and (note.has("failed") or pid <= 0 or not OS.is_process_running(pid)):
		starting = false
		failed = str(note.get("failed", "")) if str(note.get("failed", "")) != "" else "[server_did_not_start]"
		Journal.warn("server", "the server apart did not start: %s" % failed, true)
		ServerNote.clear()


## Hears what it answers and asks how it stands, one ask at a time.
func _talk(now: float) -> void:
	if not _knock.line.poll():
		Journal.info("server", "the server apart is gone")
		_forget()
		changed.emit()
		stopped.emit()
		return
	var said: Variant = _knock.line.take()
	while said != null:
		var done: Callable = _asked.pop_front() if not _asked.is_empty() else Callable()
		if done.is_valid():
			done.call(said)
		if state != UP:
			return
		said = _knock.line.take()
	if own_parts.is_valid() and now >= _own_at:
		_own_at = now + OWN_EVERY
		tell_own()
	if _asked.is_empty() and now >= _next:
		_look(now)


func _look(now: float) -> void:
	_next = now + (WATCH_EVERY if watched else ASK_EVERY)
	_ask({"ask": Door.LOOK, "all": watched or joined, "stamp": session.stamp}, _heard)


## Tells it what the game alone keeps of the host's own character, when it is another than told last: it is saved with
## them (ServerStore.own_parts).
func tell_own() -> void:
	if state != UP or not own_parts.is_valid():
		return
	var parts: Dictionary = own_parts.call()
	if hash(parts) != _own_told:
		_own_told = hash(parts)
		_ask({"ask": Door.OWN, "parts": parts})
		_knock.line.poll()


func _forget() -> void:
	if _knock != null:
		_knock.close()
		_knock = null
	state = NONE
	_note = {}
	told = {}
	_asked.clear()
	_own_told = 0
	_keys = []
	_known = false
	config = null
	server = Players.new()
	session = Fights.new()
	tunnel = null
	log_lines = []
	store = Folder.new()
	saves = null


## Takes how it stands, `said` (HostDoor).
func _heard(said: Dictionary) -> void:
	if not said.get("world") is String:
		return
	var was := [told.get("title"), told.get("online"), told.get("max_players"), told.get("world")]
	told = said
	starting = false
	store.dir = said.world
	saves = true if said.get("saved") == true else null
	server.stopping = said.get("stopping") == true
	server._online = int(said.get("online", 0))
	if said.get("settings") is Dictionary:
		_heard_all(said)
	if was != [told.get("title"), told.get("online"), told.get("max_players"), told.get("world")]:
		changed.emit()


## What its window shows besides.
func _heard_all(said: Dictionary) -> void:
	config = load(LOCAL_HOST).config_of(said.settings)
	log_lines = said.get("log", [])
	server.access.merge(said.get("access", {}), true)
	server._players = said.get("players", []).map(func(d: Dictionary) -> Player:
		var p := Player.new()
		p.id = int(d.get("id", 0))
		p.name = str(d.get("name", ""))
		p.key = str(d.get("key", ""))
		p.peer = true if d.get("here") == true else null
		p.bot = d.get("bot") == true
		p.host = d.get("host") == true
		return p)
	tunnel = null
	if said.get("tunnel") is Dictionary:
		tunnel = Way.new()
		tunnel.url = str(said.tunnel.get("url", ""))
		tunnel.links = int(said.tunnel.get("links", 0))
		tunnel._told = said.tunnel
	if said.get("fights") is Array and said.fights.size() == 2:
		session.fight_log.from_saved(said.fights[0], said.fights[1])
		session.stamp = said.get("stamp")
