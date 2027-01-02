extends "res://tests/unit/test_case.gd"
## A world played by one process of this computer alone (WorldHold, RunMark), how another finds it out (Knock at its Door),
## what a server of its own answers the game there (HostDoor), and how the game sees that server (ApartServer). The two ends
## of a door are of one process here, polled by turns; a server started as a process of its own: server_test.gd.

const Door := preload("res://src/shared/world/door.gd")
const Knock := preload("res://src/shared/world/knock.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const ServerNote := preload("res://src/shared/world/server_note.gd")
const HostDoor := preload("res://src/server/host_door.gd")
const Config := preload("res://src/server/config.gd")
const FightLog := preload("res://src/shared/game/people/fight_log.gd")
const ApartServer := preload("res://src/client/net/apart_server.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")

const DIR := "user://test_door"
const SETTINGS := "user://test_door.cfg"
const BUILD := "v1 · test"


func run() -> void:
	WorldStore.erase_dir(DIR)
	_test_nobody()
	_test_held()
	_test_through_the_door()
	_test_strangers_come()
	_test_a_strangers_door()
	_test_mark()
	_test_host_door()
	_test_note()
	_test_settings()
	_test_settings_kept()
	_test_apart()
	WorldStore.erase_dir(DIR)
	DirAccess.remove_absolute(SETTINGS)


## Lets the lines go on by turns till `done` says so, a second at most; whether it did.
func _till(done: Callable, doors: Array = []) -> bool:
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 1000:
		for d: Door in doors:
			d.poll()
		if done.call():
			return true
		OS.delay_msec(1)
	return false


## The world in DIR is saved there with the mark `mark` of who played it last (null: none).
func _world(mark: Variant) -> void:
	WorldStore.erase_dir(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	WorldStore.write_json_at(DIR + "/" + WorldStore.WORLD, {"seed": 7})
	if mark != null:
		var f := FileAccess.open(DIR + "/" + RunMark.FILE, FileAccess.WRITE)
		f.store_string(mark if mark is String else JSON.stringify(mark))


## A guest's end of a line to `door`, connected; not said yet.
func _guest(door: Door) -> Door.Line:
	var stream := StreamPeerTCP.new()
	stream.connect_to_host(Door.HERE, door.port)
	_till(func() -> bool:
		stream.poll()
		return stream.get_status() == StreamPeerTCP.STATUS_CONNECTED, [door])
	return Door.Line.new(stream, Door.ANSWER_MOST)


# --- Who plays a world -----------------------------------------------------------------------------

func _test_nobody() -> void:
	for mark: Variant in [null, {"started": "2026-12-21 10:00:00", "build": BUILD, "pid": 4}, {"port": 4000.0, "word": "short"},
			{"port": "4000", "word": "a".repeat(Door.WORD)}, {"port": 0.0, "word": "a".repeat(Door.WORD)}]:
		_world(mark)
		var knock := Knock.new(DIR)
		_check(knock.poll() == Knock.FREE and knock.card.is_empty(), "nobody plays a world whose mark names no door: %s" % [mark])
	WorldStore.erase_dir(DIR)
	_check(Knock.new(DIR).poll() == Knock.FREE and not WorldHold.taken(DIR), "nor one that is not there")
	for torn: String in ["{\"port\": 40", "", "[1, 2]"]:
		_world(torn)
		var knock := Knock.new(DIR)
		_check(knock.poll() == Knock.ASKING, "a mark cut short is given a while, it is being written: %s" % torn)
		knock._since -= int(Knock.WRITTEN * 1000.0) + 1
		_check(knock.poll() == Knock.FREE, "then it is nobody's")


func _test_held() -> void:
	WorldStore.erase_dir(DIR)
	var hold := WorldHold.new(DIR, WorldHold.GAME, BUILD)
	_check(hold.door != null and hold.mark.found.is_empty() and RunMark.read(DIR).get("port") == float(hold.door.port),
		"who plays a world names the door in its mark: %s" % [RunMark.read(DIR)])
	var knock := Knock.new(DIR)
	_check(knock.poll() == Knock.TAKEN and knock.card == {"who": "game", "pid": OS.get_process_id(), "build": BUILD},
		"a world this very process plays is known at once: %s" % [knock.card])
	_check(WorldHold.taken(DIR) and Knock.new(DIR).wait(), "and is not to be deleted")
	var word := hold.door.word
	hold.release()
	_check(Door.here(word).is_empty() and not DirAccess.dir_exists_absolute(DIR),
		"let go: the door is shut, and a new world nothing was saved into leaves no folder")
	_check(Knock.new(DIR).poll() == Knock.FREE, "and another may have it")
	hold.release()
	hold.free()


## What another process sees: the doors of this one are forgotten.
func _test_through_the_door() -> void:
	_world(null)
	var asked := []
	var hold := WorldHold.new(DIR, WorldHold.SERVER, BUILD, func(what: Dictionary) -> Dictionary:
		asked.append(what)
		return {"done": what.get("n", 0), "much": "x".repeat(int(what.get("much", 0)))})
	Door._open.clear()
	var knock := Knock.new(DIR)
	_check(knock.poll() == Knock.ASKING, "another process asks at the door")
	_check(_till(func() -> bool: return knock.poll() != Knock.ASKING, [hold.door]) and knock.state == Knock.TAKEN
		and knock.card.who == "server" and knock.card.build == BUILD, "and is told who plays the world: %s" % [knock.card])
	_check(asked.is_empty(), "who that is any door says by itself")
	for n in range(1, 4):
		knock.line.put({"ask": Door.LOOK, "n": n, "much": 300000 if n == 2 else 0})
	var said := []
	_check(_till(func() -> bool:
		knock.line.poll()
		var got: Variant = knock.line.take()
		if got != null:
			said.append(got)
		return said.size() == 3, [hold.door]), "the line stays: three asks, three answers")
	_check(said.map(func(d: Dictionary) -> int: return d.done) == [1, 2, 3] and said[1].much.length() == 300000,
		"in the order asked, a long one whole")
	hold.release()
	_check(_till(func() -> bool: return not knock.line.poll()), "the line is over once the world is let go")
	_check(DirAccess.dir_exists_absolute(DIR) and not FileAccess.file_exists(DIR + "/" + RunMark.FILE),
		"a saved world keeps its folder, without the mark")
	knock.close()
	hold.free()


# --- The door and those who come -------------------------------------------------------------------

func _test_strangers_come() -> void:
	var door := Door.new()
	door.patience = 0.05
	_check(door.open("server", BUILD) and door.word.length() == Door.WORD, "a door with a word of its own")
	var asked := []
	door.answer = func(what: Dictionary) -> Dictionary:
		asked.append(what)
		return {"done": true}
	# Without the word nothing is heard.
	var g := _guest(door)
	g.put_bytes("b".repeat(Door.WORD).to_ascii_buffer())
	g.put({"ask": Door.RUN, "line": "stop"})
	_check(_till(func() -> bool: return not g.poll(), [door]) and asked.is_empty(), "who says another word is put out unheard")
	g = _guest(door)
	_check(_till(func() -> bool: return not g.poll(), [door]), "who says nothing, after a while")
	# With it: what is no ask, and what is too much.
	door.patience = Door.SAY_WITHIN
	g = _guest(door)
	g.known = true
	g.put_bytes(door.word.to_ascii_buffer())
	for body: PackedByteArray in [var_to_bytes([1, 2]), var_to_bytes("stop"), PackedByteArray()]:
		var size := PackedByteArray([0, 0, 0, 0])
		size.encode_u32(0, body.size())
		g.put_bytes(size + body)
	var said := []
	_check(_till(func() -> bool:
		g.poll()
		var got: Variant = g.take()
		if got != null:
			said.append(got)
		return said.size() == 3, [door]) and asked == [{}, {}, {}], "what is no dictionary is an ask for nothing: %s" % [asked])
	var many := PackedByteArray([0, 0, 0, 0])
	many.encode_u32(0, Door.ASK_MOST + 1)
	g.put_bytes(many)
	_check(_till(func() -> bool: return not g.poll(), [door]), "who asks for more than an ask may be is put out")
	# So many at once and no more.
	var guests := []
	for i in Door.GUESTS + 2:
		guests.append(_guest(door))
		_till(func() -> bool: return not door._tcp.is_connection_available(), [door])
	_check(door._guests.size() == Door.GUESTS, "%d stand at the door at most: %d" % [Door.GUESTS, door._guests.size()])
	guests.clear()
	door.close()
	_check(Door.here(door.word).is_empty() and door._guests.is_empty(), "a shut door lets nobody stand")


## A mark whose writer is dead: its port is shut, or another program's by now.
func _test_a_strangers_door() -> void:
	var tcp := TCPServer.new()
	tcp.listen(0, Door.HERE)
	var mark := {"port": tcp.get_local_port(), "word": "c".repeat(Door.WORD), "who": "server"}
	var taken := func(fresh: float, answer: Callable) -> Array:
		_world(mark)
		var knock := Knock.new(DIR)
		knock.patience = 0.1
		knock.fresh = fresh
		var seen: Array = []
		_till(func() -> bool:
			if tcp.is_connection_available():
				seen.append(tcp.take_connection())
			for s: StreamPeerTCP in seen:
				s.poll()
				if s.get_status() == StreamPeerTCP.STATUS_CONNECTED and answer.is_valid():
					answer.call(s)
			return knock.poll() != Knock.ASKING)
		return [knock.state, knock.card]
	_check(taken.call(60.0, func(s: StreamPeerTCP) -> void: s.disconnect_from_host()) == [Knock.FREE, {}],
		"one who lets in and shuts the door at once does not play the world")
	_check(taken.call(60.0, func(s: StreamPeerTCP) -> void: s.put_data("HTTP/1.1 400 Bad Request\r\n\r\n".to_ascii_buffer()))[0] == Knock.FREE,
		"nor one who talks of something else")
	_check(taken.call(60.0, func(s: StreamPeerTCP) -> void:
			var body := var_to_bytes({"hello": 1})
			var size := PackedByteArray([0, 0, 0, 0])
			size.encode_u32(0, body.size())
			s.put_data(size + body))[0] == Knock.FREE, "nor one who does not say who they are")
	_check(taken.call(60.0, Callable()) == [Knock.TAKEN, {"who": "server", "busy": true}],
		"one who says nothing is busy when their mark is new: a server making its world")
	_check(taken.call(-1.0, Callable())[0] == Knock.FREE, "and a stranger when it is old")
	tcp.stop()
	_world(mark)
	var knock := Knock.new(DIR)
	_check(_till(func() -> bool: return knock.poll() != Knock.ASKING) and knock.state == Knock.FREE,
		"nobody is behind the door of one who crashed")


func _test_mark() -> void:
	_world({"started": "2026-12-21 10:00:00", "build": "v0", "pid": 4, "who": "server", "port": 1, "word": "d".repeat(Door.WORD)})
	_check(RunMark.age(DIR) < 5.0 and RunMark.age(DIR + "/none") == INF, "how old a mark is")
	var first := RunMark.new(DIR)
	_check(first.begin(BUILD, {"who": "game"}) == {"started": "2026-12-21 10:00:00", "build": "v0", "pid": 4},
		"the mark of a run cut short is told: %s" % [first.found])
	_check(RunMark.read(DIR).get("who") == "game" and RunMark.read(DIR).get("build") == BUILD, "and this run's is in its place")
	if OS.get_name() == "Linux":
		_check(int(FileAccess.get_unix_permissions(DIR + "/" + RunMark.FILE)) & 63 == 0, "nobody else of this computer reads the word")
	var second := RunMark.new(DIR)
	second.begin(BUILD, {"who": "server"})
	first.end()
	_check(RunMark.read(DIR).get("who") == "server", "a run that ends leaves another's mark")
	DirAccess.remove_absolute(DIR + "/" + RunMark.FILE)
	second.touch()
	_check(RunMark.read(DIR).get("who") == "server", "a mark is written again")
	second.end()
	_check(RunMark.read(DIR).is_empty() and FileAccess.file_exists(DIR + "/" + WorldStore.WORLD), "and goes with its run")
	var none := RunMark.new("")
	none.begin(BUILD)
	none.end()


# --- What a server of its own answers ----------------------------------------------------------------

## ServerMain and its Server, as HostDoor knows them.
class Main extends RefCounted:
	var server := Net.new()
	var config := Config.new()
	var store := {"dir": DIR}
	var runner := {"waiting": true}
	var session := {"fight_log": FightLog.new(), "rules": Rules.of({"tool_wear": false})}
	var saves: Variant = Saves.new()
	var seed_value := 7
	var mods := ["core"]
	var started_ms := 0
	var log_lines: Array[String] = ["one"]
	var tunnel = null
	var ran := []
	var set_to := {}
	var owner := []
	var other_keys := []

	func command(line: String) -> String:
		ran.append(line)
		return "first\nsecond"

	func say(text: String) -> void:
		log_lines.append(text)

	func apply_settings(values: Dictionary) -> void:
		set_to = values

	func know_owner(keys: Array, others := []) -> void:
		owner = keys
		other_keys = others
		saves.own.key = keys[0]

	func load_told() -> Dictionary:
		return {"ticks": 60.0}

	func backups_told() -> Dictionary:
		return {"keep": 7}


class Saves extends RefCounted:
	var own := {"key": "h:mine"}
	var own_parts := Callable()


class Net extends RefCounted:
	var access := {"listed_only": true}
	var stopping := false
	var hosts := []

	func online() -> int:
		return 1

	func players() -> Array:
		return [{"id": 3, "name": "Аня", "key": "h:a", "peer": null, "bot": false}, {"id": 4, "name": "Боря", "key": "h:b", "peer": 1, "bot": false}]

	func is_host(key: String) -> bool:
		return key == "h:b"

	func make_host(id: int) -> void:
		hosts.append(id)


func _test_host_door() -> void:
	var m := Main.new()
	m.config.title = "Дача"
	m.config.password = "тайна"
	var door := HostDoor.new(m)
	var brief := door.answer({"ask": Door.LOOK})
	_check(brief.title == "Дача" and brief.world == DIR and brief.online == 1 and brief.waits and brief.own == "h:mine"
		and brief.port == m.config.port and brief.password == "тайна" and brief.saved, "a server says how it stands: %s" % [brief])
	_check(not brief.has("settings") and not brief.has("log"), "in short for the menu")
	var whole := door.answer({"ask": Door.LOOK, "all": true})
	_check(whole.settings.title == "Дача" and whole.log == ["one"] and whole.access.listed_only and not whole.has("tunnel")
		and whole.players[1] == {"id": 4, "name": "Боря", "key": "h:b", "here": true, "bot": false, "host": true},
		"all of it for its window: %s" % [whole.players])
	_check(whole.rules.tool_wear == false and whole.settings.rules.tool_wear, "the rules as they work now beside those of its settings")
	_check(whole.fights.size() == 2 and not door.answer({"ask": Door.LOOK, "all": true, "stamp": whole.stamp}).has("fights"),
		"the journal of the fights only when it is another")
	_check(door.answer({"ask": Door.RUN, "line": "say hi"}).done and m.ran == ["say hi"]
		and m.log_lines == ["one", "> say hi", "first", "second"], "a command goes into the log with its answer: %s" % [m.log_lines])
	_check(door.answer({"ask": Door.SET, "values": {"motd": "привет"}}).done and m.set_to == {"motd": "привет"}, "settings are changed")
	_check(door.answer({"ask": Door.KEYS, "keys": ["h:new", "h:old"]}) == {"done": true, "own": "h:new"} and m.owner == ["h:new", "h:old"],
		"it hears by which keys the player of this computer goes, and says whose the world's own character is then")
	_check(door.answer({"ask": Door.KEYS, "keys": ["h:new", "h:old"], "others": [["h:second"], 5]}).done and m.other_keys == [["h:second"]],
		"and by which their other characters go")
	_check(door.answer({"ask": Door.HOST, "id": 4}).done and m.server.hosts == [4], "and which of the players they are: its host")
	_check(door.answer({"ask": Door.OWN, "parts": {"hands": {"left": 1}}}).done and m.saves.own_parts.call() == {"hands": {"left": 1}},
		"what the game alone keeps of the host's character")
	for bad: Dictionary in [{}, {"ask": 5}, {"ask": "none"}, {"ask": Door.RUN}, {"ask": Door.RUN, "line": 5}, {"ask": Door.SET, "values": []},
			{"ask": Door.HOST, "id": "4"}, {"ask": Door.KEYS}, {"ask": Door.KEYS, "keys": []}, {"ask": Door.KEYS, "keys": [1, 2]},
			{"ask": Door.OWN, "parts": 1}]:
		_check(door.answer(bad) == {}, "nothing is done for %s" % [bad])
	_check(m.owner == ["h:new", "h:old"] and m.server.hosts == [4], "nobody else is the host for it")
	m.saves = null
	_check(door.answer({"ask": Door.OWN, "parts": {}}) == {} and not door.answer({"ask": Door.LOOK}).saved, "a server that does not save")
	m.server = null
	_check(door.answer({"ask": Door.LOOK}) == {}, "and one that is not up yet says nothing")


func _test_note() -> void:
	var at := ServerNote.beside(SETTINGS)
	_check(at == "user://test_door_run.json" and ServerNote.beside("/etc/server.cfg") == "", "the note lies beside the settings, here alone")
	ServerNote.write(at, {"world": DIR})
	_check(ServerNote.read(at).world == DIR and ServerNote.read(at).pid == float(OS.get_process_id()), "it says which world and whose it is")
	WorldStore.write_json_at(at, {"world": DIR, "pid": 1})
	ServerNote.clear(at, false)
	_check(ServerNote.read(at).get("world") == DIR, "a server takes away only its own")
	ServerNote.clear(at)
	_check(ServerNote.read(at).is_empty() and not FileAccess.file_exists(at), "the game any")
	ServerNote.write("", {"world": DIR})


# --- The settings -----------------------------------------------------------------------------------

func _test_settings() -> void:
	var c := Config.new()
	c.file = SETTINGS
	_check(c.wait_empty and not c.apart, "a world waits for its players unless told not to, the server is in the game")
	c.take({"title": "Дача", "wait_empty": false, "rules": {"pvp": "land"}, "password": "тайна"})
	c.owner.assign(["h:new", "h:old"])
	_check(c.title == "Дача" and not c.wait_empty and c.rules.pvp == "land", "the window's settings are taken")
	_check(c.write(SETTINGS), "and written")
	var again := Config.new()
	again.read(SETTINGS)
	_check(not again.wait_empty and again.owner == ["h:new", "h:old"] and again.read_from() == SETTINGS, "read back: %s" % [again.owner])
	var shown := again.shown()
	_check(shown.title == "Дача" and not shown.wait_empty and shown.rules.pvp == "land" and shown.rules.size() > 5 and shown.password == "тайна"
		and not shown.has("owner"), "the window shows them, every rule too")
	_check(LocalHost.config_of(shown).shown() == shown, "and the game reads them from a server's word")
	again.take_args(PackedStringArray(["--server", "--wait-empty", "--no-console"]))
	_check(again.wait_empty and not again.console, "and from the words it is started with")
	again.take_args(PackedStringArray(["--server", "--no-wait-empty"]))
	_check(not again.wait_empty, "the other way too")


# --- The server as the game sees it -----------------------------------------------------------------

## What is changed while a server runs goes into the file it was started with, and nothing of the arguments of that run.
func _test_settings_kept() -> void:
	var file := FileAccess.open(SETTINGS, FileAccess.WRITE)
	file.store_string("[server]\ntitle=\"Дача\"\nport=7001\nplayers=5\n[rules]\npvp=\"all\"\n")
	file.close()
	var c := Config.new()
	c.take_args(PackedStringArray(["--config", SETTINGS, "--port", "9000", "--password", "x"]))
	c.max_players = 3
	c.wait_empty = false
	c.rules.death_loss = "bag"
	_check(c.port == 9000 and c.keep_all(["max_players", "wait_empty", "rules"]), "settings changed on a server from the terminal are kept")
	var again := Config.new()
	again.read(SETTINGS)
	_check(again.title == "Дача" and again.port == 7001 and again.password == "" and again.max_players == 3 and not again.wait_empty
		and again.pvp == "all" and again.death_loss == "bag", "with what the file said, and without that run's arguments: %s" % [again.shown()])


func _test_apart() -> void:
	var a := ApartServer.new()
	_check(not a.up() and not a.plays(DIR) and not a.plays(""), "no server is known at first")
	a.state = ApartServer.UP
	a._heard({"title": "Дача", "world": DIR, "port": 7801, "bind": "*", "online": 2, "max_players": 8, "saved": true, "password": ""})
	_check(a.up() and a.plays(DIR + "/") and not a.plays(DIR + "2") and a.server.online() == 2 and a.url() == "ws://127.0.0.1:7801",
		"it says what it plays and where it is joined: %s" % a.url())
	for bind: Array in [["192.168.1.5", "192.168.1.5"], ["0.0.0.0", "127.0.0.1"], ["::1", "127.0.0.1"], ["::", "127.0.0.1"], ["", "127.0.0.1"]]:
		a.told.bind = bind[0]
		_check(a.url() == "ws://%s:7801" % bind[1], "listening on %s it is joined at %s: %s" % [bind[0], bind[1], a.url()])
	var m := Main.new()
	m.config.title = "Дача"
	m.session.fight_log.stamp = 4
	var changes := [0]
	a.changed.connect(func() -> void: changes[0] += 1)
	a._heard(HostDoor.new(m).answer({"ask": Door.LOOK, "all": true}))
	_check(changes[0] == 1 and a.config.title == "Дача" and a.log_lines == ["one"] and a.server.access.listed_only
		and a.server.access.has("banned_keys"), "its window has what the one made in the game has")
	_check(a.server.players().size() == 2 and a.server.players()[0].peer == null and a.server.players()[1].peer != null
		and a.server.is_host("h:b") and not a.server.is_host("h:a"), "its players too")
	_check(a.session.stamp == 4 and a.tunnel == null and a.saves != null and a.load_told() == {"ticks": 60.0}
		and a.backups_told() == {"keep": 7}, "and its fights, how it keeps up and the copies of its world")
	_check(not HostDoor.new(m).answer({"ask": Door.LOOK}).has("load"), "which the short look leaves out")
	m.tunnel = load("res://src/server/tunnel.gd").new()
	m.tunnel.url = "wss://a.trycloudflare.com"
	m.tunnel.links = 2
	a._heard(HostDoor.new(m).answer({"ask": Door.LOOK, "all": true, "stamp": 4}))
	_check(changes[0] == 1 and a.session.stamp == 4, "nothing new, nothing told")
	_check(a.tunnel.links == 2 and a.tunnel.link().ends_with("?server=wss://a.trycloudflare.com") and a.tunnel.told() == m.tunnel.told(),
		"its way from the internet is told whole")
	a._forget()
	_check(not a.up() and a.world_dir() == "" and a.server.online() == 0 and a.server.players().is_empty(), "gone, it is forgotten")
	a.free()
