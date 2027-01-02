extends "res://tests/unit/test_case.gd"
## The protocol between the client and the server (plan/architecture/server.md): the
## shape of a message on the wire, the server list, the remote copies (workshop, cells, felled
## trees), the playtest page and the animals' glide. A player's requests over the loop of single
## player are in net_requests_test.

const Protocol := preload("res://src/shared/net/protocol.gd")
const ServerPlayer := preload("res://src/server/player.gd")
const Connection := preload("res://src/client/net/connection.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const RemoteWorkshop := preload("res://src/client/net/remote_workshop.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const RemoteGen := preload("res://src/client/net/remote_gen.gd")
const Playtest := preload("res://src/client/net/playtest.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")
const Bot := preload("res://src/client/input/pilot/bot.gd")
const Socket := preload("res://src/client/net/socket.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const PlayerLinkScript := preload("res://src/server/player_link.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Lan := preload("res://src/shared/net/lan.gd")
const LanBeacon := preload("res://src/server/lan_beacon.gd")
const LanFinder := preload("res://src/client/net/lan_finder.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const ServerAsker := preload("res://src/client/net/server_asker.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const Server := preload("res://src/server/server.gd")
const Config := preload("res://src/server/config.gd")


func run() -> void:
	_test_protocol()
	_test_server_list()
	_test_remote_workshop()
	_test_cells()
	_test_held_cells()
	_test_broken_chunks()
	_test_felled_tree()
	_test_playtest()
	_test_glide()
	_test_socket_silence()
	_test_people_split()
	_test_lan()
	_test_asker()
	_test_motd_told()
	_test_versions()
	_test_events_shared_out()


## Mirror._on_event shares the events out among its parts by lists: one that a part takes and no list names would be dropped
## without a word.
func _test_events_shared_out() -> void:
	var code := FileAccess.get_file_as_string("res://src/client/net/mirror.gd")
	var from := code.find("func _on_event(")
	var to := code.find("\nfunc ", from)
	var shared := code.substr(from, to - from)
	var taken := RegEx.create_from_string("(?m)^\\t\\t(Protocol\\.[A-Z_]+):$").search_all(code.substr(to))
	var lost := []
	for m in taken:
		if RegEx.create_from_string(m.get_string(1).replace(".", "\\.") + "\\b").search(shared) == null:
			lost.append(m.get_string(1))
	_check(taken.size() > 50 and lost.is_empty(), "every event a part of the client's copy takes gets there: %d, lost %s" % [taken.size(), lost])


## Builds play together by the code they share, not by their numbers (decision 227): a
## build_info.json with the hash plays with any build of the same hash, one of before it
## keeps its build's version; a refusal tells who of the two is to update.
func _test_versions() -> void:
	var kept: Variant = Protocol._build_info
	Protocol._build_info = {"version": "0.6.1600", "code": "abc", "merged": "2026-12-21T10:00:00Z"}
	_check(Protocol.code_version() == "abc" and Protocol.build_version() == "0.6.1600", "the shared code's hash is the version to match")
	var older := ServerLink.version_note({"why": Protocol.WHY_VERSION, "build": "0.6.1500", "merged": "2026-12-20T10:00:00Z", "protocol": Protocol.VERSION})
	_check(older == Lang.line("[the_server_s_game_is_older_s]", ["0.6.1500", "0.6.1600"]), "a server merged before is the older: %s" % older)
	var newer := ServerLink.version_note({"why": Protocol.WHY_VERSION, "build": "0.6.1700", "merged": "2026-12-22T10:00:00Z", "protocol": Protocol.VERSION})
	_check(newer == Lang.line("[your_game_is_older_s_s]", ["0.6.1600", "0.6.1700"]), "a server merged after: this game updates: %s" % newer)
	var by_protocol := ServerLink.version_note({"why": Protocol.WHY_VERSION, "build": "dev", "merged": "", "protocol": Protocol.VERSION + 1})
	_check(by_protocol == Lang.line("[your_game_is_older_s_s]", ["0.6.1600", "dev"]), "without a merge time the protocols tell: %s" % by_protocol)
	_check(ServerLink.version_note({"why": Protocol.WHY_VERSION}) == "[the_server_s_game_is_older]",
		"a server that tells no version is one of before")
	_check(ServerLink.version_note({"why": Protocol.WHY_VERSION, "build": "x", "merged": 5, "protocol": "y"})
		== Lang.line("[another_game_version_s_s]", ["0.6.1600", "x"]), "a refusal of odd fields still says the versions")
	Protocol._build_info = {"version": "0.6.1400"}
	_check(Protocol.code_version() == "build:0.6.1400", "a build_info.json of before the hash plays only with its own build")
	Protocol._build_info = kept


## Servers of the home network found by themselves (queue 2ж item 6): a game's question
## is answered with the server's card, the card names the server's address, players and
## password, the server's own broadcast is heard too, and a server not heard for a while
## leaves the list. On loopback ports of the test's own, so a real server is not asked.
func _test_lan() -> void:
	var beacon := LanBeacon.new()
	beacon.ask_port = 7791
	beacon.hear_port = 7792
	beacon.targets = PackedStringArray(["127.0.0.1"])
	_check(beacon.open(), "the beacon binds its question port")
	var finder := LanFinder.new()
	finder.ask_port = 7791
	finder.hear_port = 7792
	finder.targets = PackedStringArray(["127.0.0.1"])
	finder.open()
	var card := func() -> PackedByteArray: return Lan.card(7777, ServerFacts.of("Home\nworld", 2, 8, true, "all", 60))
	var t0 := Time.get_ticks_msec()
	var now := 100.0
	beacon._next_announce = INF
	while Time.get_ticks_msec() - t0 < 2000 and finder.found.is_empty():
		finder.poll(now)
		OS.delay_msec(5)
		beacon.poll(card, now)
		OS.delay_msec(5)
		finder.poll(now)
	var list := finder.servers()
	_check(list.size() == 1 and list[0].url == "ws://127.0.0.1:7777", "the question is answered with the server's address: %s" % [list])
	if list.size() == 1:
		_check(list[0].title == "Home world" and list[0].online == 2 and list[0].most == 8 and list[0].password
			and list[0].same and list[0].pvp == "all" and list[0].newcomer == 60,
			"the card carries the name, the players, the password and the fights: %s" % [list[0]])
	_check(beacon.answers == 1, "one question, one answer: %d" % beacon.answers)
	# Forgotten after a while unheard, then heard again by the server's own broadcast.
	_check(finder.poll(now + Lan.FORGET_AFTER + 1.0) and finder.found.is_empty(), "a server unheard for a while leaves the list")
	finder._next_ask = INF
	beacon._next_announce = 0.0
	beacon.poll(card, now + 20.0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000 and finder.found.is_empty():
		OS.delay_msec(5)
		finder.poll(now + 20.0)
	_check(finder.found.size() == 1, "the server's broadcast is heard without a question")
	finder.close()
	beacon.close()


## A server asked before anyone joins it (Protocol.ABOUT) tells its facts, to a game with slow frames too; one of
## before the question (it closes with «hello first») and an address nobody listens on are told apart; an address half
## typed is not asked, a whole one only once it stands still, an answered one not again at once.
func _test_asker() -> void:
	var cfg := Config.new()
	cfg.title = "Дача"
	cfg.port = 7797
	cfg.bind = "127.0.0.1"
	cfg.max_players = 5
	cfg.password = "тайна"
	cfg.pvp = "off"
	cfg.motd = "Только для своих"
	var server := Server.new(null, cfg, {"mods": []})
	var old := TCPServer.new()
	if server.listen() != OK or old.listen(7798, "127.0.0.1") != OK:
		_check(false, "the test's servers listen")
		return
	var asker := ServerAsker.new()
	var there := "ws://127.0.0.1:7797"
	var before := "ws://127.0.0.1:7798"
	var nobody := "ws://127.0.0.1:7799"
	_check(asker.state(there) == ServerAsker.NONE and asker.facts(there).is_empty(), "nothing is known of a server not asked")
	asker.ask(there, 100.0)
	asker.ask(before, 100.0)
	asker.ask(nobody, 100.0)
	_check(asker.state(there) == ServerAsker.ASKING, "a server is being asked")
	var left: Array[WebSocketPeer] = []
	var answer: Array = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000 and [there, before, nobody].any(func(u: String) -> bool: return asker.state(u) == ServerAsker.ASKING):
		asker.poll(100.0 + (Time.get_ticks_msec() - t0) / 1000.0)
		server.poll()
		if old.is_connection_available():
			var peer := WebSocketPeer.new()
			peer.accept_stream(old.take_connection())
			left.append(peer)
		for peer in left:
			peer.poll()
			while peer.get_available_packet_count() > 0:
				answer.append(Protocol.decode(peer.get_packet()))
				peer.close(4000, "hello first")
		OS.delay_msec(5)
	var f := asker.facts(there)
	_check(asker.state(there) == ServerAsker.TOLD and f.get("title") == "Дача" and f.get("online") == 0 and f.get("most") == 5
		and f.get("password") == true and f.get("same") == true and f.get("pvp") == "off", "a server asked tells what it is: %s" % [f])
	_check(not str(f).contains("свои") and not str(server.facts()).contains("свои"), "but not its message of the day")
	_check(asker.state(before) == ServerAsker.OLD and answer == [[Protocol.ABOUT, 1, []]], "one that wants a hello first is of a version of before: %s" % [answer])
	_check(asker.state(nobody) == ServerAsker.SILENT, "nobody there: no answer")
	_check(server.accounts.is_empty(), "nobody came in by the question")
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000 and not server.peers.is_empty():
		server.poll()
		OS.delay_msec(5)
	_check(server.peers.is_empty(), "the connection is closed after the answer")
	# A phone draws a few frames a second while the menu opens: the answer is not lost to a close right behind it.
	var slow := ServerAsker.new()
	slow.ask(there, 0.0)
	t0 = Time.get_ticks_msec()
	var looked := t0 - 300
	while Time.get_ticks_msec() - t0 < 5000 and slow.state(there) == ServerAsker.ASKING:
		if Time.get_ticks_msec() - looked >= 300:
			looked = Time.get_ticks_msec()
			slow.poll((looked - t0) / 1000.0)
		server.poll()
		OS.delay_msec(5)
	_check(slow.state(there) == ServerAsker.TOLD and slow.facts(there) == f, "a game with slow frames hears the answer: %d" % slow.state(there))
	slow.close()
	# One that keeps its connection after the answer goes as any that says no hello.
	var stays := WebSocketPeer.new()
	stays.connect_to_url(there)
	var asked := false
	var told: Array = []
	var held := false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000 and stays.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		server.poll()
		stays.poll()
		if stays.get_ready_state() == WebSocketPeer.STATE_OPEN and not asked:
			asked = true
			stays.put_packet(Protocol.encode(Protocol.request(Protocol.ABOUT, 1, [])))
		while stays.get_available_packet_count() > 0:
			told.append(Protocol.decode(stays.get_packet()))
			held = server._pending("127.0.0.1") == 1
			for peer in server.peers:
				peer.since -= Server.HELLO_WAIT
		OS.delay_msec(5)
	_check(told.size() == 1 and held and stays.get_close_reason() == Protocol.HELLO_FIRST and server.accounts.is_empty(),
		"one that stays after the answer is put out as any that says no hello: %s, %s" % [told.size(), stays.get_close_reason()])
	# Asked again only after AGAIN seconds; meanwhile what it told stays.
	asker.ask(there, 101.0)
	_check(not asker.poll(101.0) and asker.state(there) == ServerAsker.TOLD, "one just answered is not asked again at once")
	asker.ask(there, 200.0)
	_check(asker.poll(200.0) and asker.state(there) == ServerAsker.TOLD and asker.facts(there) == f, "asked again later, it stands as it told before")
	asker.close()
	# Typed letter by letter: only a whole address that stands still is asked.
	var worth := {"ws://192.168.1:7777": false, "ws://192.168.1.5:7777": true, "ws://1:7777": false, "wss://quiet": false,
		"wss://quiet.t": false, "wss://quiet.trycloudflare.com": true, "ws://localhost:7777": true, "wss://": false, "": false,
		"ws://[::1]:7777": true}
	var wrong := worth.keys().filter(func(u: String) -> bool: return asker.may_ask(u) != worth[u])
	_check(wrong.is_empty(), "only a whole address is asked: %s" % [wrong])
	asker.typed("ws://127.0.0.1:7796", 300.0)
	asker.poll(300.0 + ServerAsker.STILL * 0.5)
	_check(asker._asks.get("ws://127.0.0.1:7796") == null and asker.state("ws://127.0.0.1:7796") == ServerAsker.ASKING, "an address being typed waits")
	asker.poll(300.0 + ServerAsker.STILL * 1.1)
	_check(asker._asks.get("ws://127.0.0.1:7796") != null, "and is asked once it stands still")
	asker.close()
	asker.secure = true
	_check(not asker.may_ask("ws://192.168.1.5:7777") and asker.may_ask("wss://quiet.trycloudflare.com"),
		"a page over https asks only over wss")
	server.tcp.stop()
	old.stop()


## The server's message of the day comes to the game safe, whatever the server sent, and a later one is said in
## the chat, the first (it comes with the welcome) is not.
func _test_motd_told() -> void:
	var said: Array = []
	var hud := Chat.new()
	hud.said = said
	var link := ServerLink.new(null)
	link.game = {"hud": hud}
	link.take_motd("Добро пожаловать\nhttp://evil.example/x [bag_is_full]")
	_check(link.motd == "Добро пожаловать\n%s [bag_is_full]" % Motd.CUT and said.is_empty(), "the message is kept, made safe: %s" % link.motd)
	link.take_motd("Сегодня ярмарка\nу моста")
	_check(said == [[0, "[server_name]", "Сегодня ярмарка у моста"]], "a new one is said in the chat on one line: %s" % [said])
	link.take_motd("Сегодня ярмарка\nу моста")
	link.take_motd("")
	_check(said.size() == 1 and link.motd == "", "the same again, or none, is not")
	hud.free()


## Stands for the HUD: keeps what the chat is told.
class Chat extends Node:
	var said: Array

	func hear(id: int, who: String, text: String, _team := false) -> void:
		said.append([id, who, text])


## A client welcomed says PING when it has sent nothing for a while, and takes a server it
## hears nothing from for a while for lost: `closed` with -1, which the game joins again
## after (2026-11-27 audit NET-14).
func _test_socket_silence() -> void:
	var tcp := TCPServer.new()
	if tcp.listen(7796, "127.0.0.1") != OK:
		_check(false, "the test's quiet server listens")
		return
	var sock := Socket.new()
	# Welcomed, so sealed (Seal).
	var secret := Seal.random(Seal.SECRET)
	sock.seal = Seal.new(secret, secret, false)
	var seal := Seal.new(secret, secret, true)
	sock.ping_every = 0.2
	sock.dead_after = 0.8
	var codes: Array = []
	sock.closed.connect(func(code: int, _why: String) -> void: codes.append(code))
	sock.open("ws://127.0.0.1:7796")
	var peer: WebSocketPeer = null
	var heard: Array = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and not sock.ended:
		if peer == null and tcp.is_connection_available():
			peer = WebSocketPeer.new()
			peer.accept_stream(tcp.take_connection())
		if peer != null:
			peer.poll()
			while peer.get_available_packet_count() > 0:
				heard.append(Protocol.decode(seal.open(peer.get_packet())))
		sock.poll()
		if sock._open and not sock.watching:
			sock.watch()
		OS.delay_msec(10)
	_check(heard.any(func(m: Array) -> bool: return m == [Protocol.PING, []]), "a quiet client pings: %s" % [heard])
	_check(sock.ended and codes == [-1] and sock.close_code == -1 and Time.get_ticks_msec() - t0 < 3000,
		"a server heard nothing from is taken for lost: %s" % [codes])
	_check(ServerLink.lost(-1) and ServerLink.lost(1006) and ServerLink.lost(Protocol.CLOSE_SILENT)
		and ServerLink.lost(Protocol.CLOSE_SLOW) and ServerLink.lost(Protocol.CLOSE_SEAL) and not ServerLink.lost(1000) and not ServerLink.lost(4001),
		"the game joins again after a connection lost, not after a goodbye or a kick")
	if peer != null:
		peer.close()
	tcp.stop()


## Who another player is (PERSON) goes when it changes, how they move (PEOPLE, a compact
## entry) while they move; the game puts the two together into the whole entry the
## figures read. The bag goes in YOU only when it changed (2026-11-27 audit NET-12).
func _test_people_split() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var a := PlayerLinkScript.new(s)
	var b := PlayerLinkScript.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	b.who.id = 2
	b.who.player_name = "Боря"
	a.who.teleport(Vector3(4.0, 1.0, 4.0))
	b.who.teleport(Vector3(5.0, 1.0, 4.0))
	var first := _events(a.flush())
	var persons: Array = first.filter(func(e: Array) -> bool: return e[0] == Protocol.PERSON)
	var moves: Array = first.filter(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE)
	_check(persons.size() == 1 and persons[0][1] == [[2, "Боря", b.who.inventory.gear, false, b.who.looks, b.who.inventory.gear_dye, "", 0.0, 0]]
		and moves.size() == 1 and moves[0][1][0].size() == 17 and first.find(persons[0]) < first.find(moves[0]),
		"a player is told who another is, then how they move: %s" % [persons])
	var you: Array = first.filter(func(e: Array) -> bool: return e[0] == Protocol.YOU)
	_check(you.size() == 1 and you[0][1].has("inventory") and you[0][1].has("state"), "joining brings the bag and the state")
	# Whether one looks at the game goes with who they are, not with every move (Presence).
	Presence.tell(b.who, "menu", 0.0, 10.0)
	var looked := _events(a.flush())
	_check(looked.any(func(e: Array) -> bool: return e[0] == Protocol.PERSON and e[1][0][6] == "menu" and e[1][0][7] == 10.0)
		and not looked.any(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE), "a window opened is told as who they are: %s" % [looked])
	Presence.tell(b.who, "", 0.0, 11.0)
	_events(a.flush())
	b.who.teleport(Vector3(6.0, 1.0, 4.0))
	var walked := _events(a.flush())
	_check(walked.any(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE and e[1][0][1] == Vector3(6.0, 1.0, 4.0))
		and not walked.any(func(e: Array) -> bool: return e[0] == Protocol.PERSON), "a step tells only the move")
	a.who.inventory.add("resources:branch", 1)
	you = _events(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.YOU)
	_check(you.size() == 1 and you[0][1].has("inventory") and not you[0][1].has("state"), "a bag changed sends the bag alone: %s" % [you])
	var m := Mirror.new(null)
	_check(m.take_moves(moves[0][1]).is_empty(), "a move of one not known yet waits for who they are")
	var whole: Array = m.take_persons(persons[0][1])
	_check(whole.size() == 1 and whole[0].size() == 33 and not whole[0][24] and not whole[0][25] and whole[0][26] and whole[0][1] == "Боря" and whole[0][2] == moves[0][1][0][1]
		and whole[0][8] == (moves[0][1][0][5] & Protocol.ON_GROUND != 0), "the game puts who and how together: %s" % [whole])
	# A helper of another one's felling is told as one (HELPING): their blows leave the way the tree falls
	# to the lead's (TreeHits.hit `leads`).
	s.crews.helps[b.who.id] = a.who.id
	var helping := _events(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE)
	_check(helping.size() == 1 and helping[0][1][0][5] & Protocol.HELPING != 0
		and m.take_moves(helping[0][1])[0][24] == true, "a helper is told as helping: %s" % [helping])
	# Their line in the water: where its float lies, which float it is, and that a fish bites at it.
	b.who.line = Vector3(6.0, 1.0, 2.0)
	b.who.line_float = 3
	b.who.bite = true
	var cast: Array = m.take_moves(_events(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE)[0][1])
	_check(cast[0][15] == b.who.line and cast[0][27] == true and cast[0][28] == 3, "another's float is told with its bite: %s" % [cast])
	b.who.bite = false
	cast = m.take_moves(_events(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.PEOPLE)[0][1])
	_check(cast[0][15] == b.who.line and cast[0][27] == false, "and with its end")
	var own: Array = _events(b.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.LINE)
	_check(own.size() == 1 and own[0][1] == [b.who.line, false, 3], "the angler is told of their own: %s" % [own])
	a.leave()
	b.leave()


static func _events(list: Array) -> Array:
	return list.map(func(b: PackedByteArray) -> Array: return Protocol.decode(b))


## Over a socket the animals glide between the server's snapshots; a far one is put
## there at once; over the loop each snapshot is taken as it is.
func _test_glide() -> void:
	var kind: String = AiRules.SPECIES.keys()[0]
	var wild := RemoteWildlife.new()
	wild.smooth = true
	wild.take_born([1, kind, 0, Vector3.ZERO])
	var a = wild.by_id(1)
	wild.take_snap([[1, Vector3(1.0, 0.0, 0.0), 0.0, 1.0, false, false, true, 0.0, false, true, "wander", false]])
	_check(a.pos == Vector3.ZERO and a.gliding, "a snapshot near starts a glide from where the animal is drawn")
	var steps: Array[float] = []
	var half := INF
	for i in 120:
		var was: float = a.pos.x
		if half == INF and wild.clock - a.since >= a.span * 0.5:
			half = was
		wild.glide(1.0 / 60.0)
		steps.append(a.pos.x - was)
	_check(half > 0.05 and half < 0.8, "half way through it is on its way (%.2f)" % half)
	_check(steps[0] < steps.max() * 0.5 and steps.min() >= -0.02, "it starts off gently and does not swing back (%.3f, %.3f at most, %.3f at least)" % [steps[0], steps.max(), steps.min()])
	_check(a.pos == Vector3(1.0, 0.0, 0.0) and not a.gliding, "and then there: %s" % a.pos)
	wild.take_snap([[1, Vector3(10.0, 0.0, 0.0), 0.0, 1.0, false, false, true, 0.0, false, true, "wander", false]])
	_check(a.pos == Vector3(10.0, 0.0, 0.0) and not a.gliding, "a far one is put there at once")
	var loop := RemoteWildlife.new()
	loop.take_born([1, kind, 0, Vector3.ZERO])
	loop.take_snap([[1, Vector3(1.0, 0.0, 0.0), 0.0, 1.0, false, false, true, 0.0, false, true, "wander", true]])
	_check(loop.by_id(1).pos == Vector3(1.0, 0.0, 0.0), "over the loop a snapshot is taken as it is")


## The playtest server's address read out of the link its workflow leaves (a status), and
## the bot's weapon one it strikes with, not throws.
func _test_playtest() -> void:
	_check(Playtest.address_of("https://randomboygh.github.io/cloeverden/?server=wss://quiet-river.trycloudflare.com")
		== "wss://quiet-river.trycloudflare.com", "the playtest link gives the server's address")
	_check(Playtest.address_of("https://x/?a=1&server=wss%3A%2F%2Fa.b&c=2") == "wss://a.b", "a coded address among others")
	_check(Playtest.address_of("https://x/") == "", "no address in a link without one")
	var arm: String = Bot.best_weapon()
	_check(arm == "" or Tools.weapon(arm).tool in ["sword", "knife"], "the bot hunts with a blade: %s" % arm)


## A cell the server changed, on the client's copy of the world: a bed watered keeps its
## crop; ground dug out loses it.
func _test_cells() -> void:
	var w := WorldData.new(16, Vector2i(16, 16))
	var bed := Vector3i(4, 1, 4)
	w.set_cell(bed.x, bed.y, bed.z, Mat.BED)
	w.set_field(bed, ["plants:wheat", 1.0, 0.0])
	Mirror.take_cell(w, bed, Mat.BED_WET)
	_check(w.get_cell(bed.x, bed.y, bed.z) == Mat.BED_WET and w.field_at(bed) == ["plants:wheat", 1.0, 0.0],
		"a bed watered on the server keeps its crop on the client: %s" % [w.field_at(bed)])
	Mirror.take_cell(w, bed, Mat.AIR)
	_check(w.field_at(bed) == null, "a bed dug out loses it")


## A cell changed and things dropped while the client still restores the chunk's record
## (it waits in RemoteGen.packs) go in after the record, not under it.
func _test_held_cells() -> void:
	var server := WorldGen.new(7, 48)
	var key := Vector2i(1, 1)
	server.generate_area(key, key + Vector2i.ONE)
	var raw := var_to_bytes(server.pack(key))
	var client := RemoteGen.new(7, 48)
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	_check(not client.take_chunk(key, RemoteGen.CHUNK_MOST + 1, packed) and not client.take_chunk(key, -1, packed)
		and raw.size() < RemoteGen.CHUNK_MOST / 8, "a chunk the server says is huge is not unpacked (audit NET-16; this one %d bytes)" % raw.size())
	_check(client.take_chunk(key, raw.size(), packed), "the client takes the chunk")
	var cell := Vector3i(key.x * WorldData.CHUNK + 3, 2, key.y * WorldData.CHUNK + 3)
	var dug := Vector3i(cell.x, 1, cell.z)
	_check(client.hold_cell(cell, Mat.AIR) and client.hold_cell(dug, Mat.STONE | 2 << 8),
		"cells of a chunk still to be restored wait")
	var drops := [{"item": "resources:branch", "count": 1}]
	_check(client.hold_drops(key, drops), "things on its ground wait too")
	_check(not client.hold_cell(Vector3i(0, 1, 0), Mat.AIR), "a chunk never sent holds nothing")
	client.make_chunk(key)
	_check(client.world.has_chunk(key) and client.world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR
		and client.world.get_cell(dug.x, dug.y, dug.z) == Mat.STONE and client.world.form_at(dug.x, dug.y, dug.z) == 2,
		"the cells changed while it waited are in after the restore")
	_check(client.world.drops.get(key) == drops and client.held.is_empty(), "and so are the things on its ground")
	_check(not client.hold_cell(cell, Mat.STONE), "a chunk restored takes its cells at once")


## A chunk of a server that would hang the restore or the mesher (a number no material has, a level over the top, no tree
## among those planted) is not taken.
func _test_broken_chunks() -> void:
	var server := WorldGen.new(7, 48)
	var key := Vector2i(1, 1)
	server.generate_area(key, key + Vector2i.ONE)
	var whole: Dictionary = server.pack(key)
	var client := RemoteGen.new(7, 48)
	var take := func(d: Dictionary) -> bool:
		var raw := var_to_bytes(d)
		return client.take_chunk(key, raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD))
	_check(take.call(whole), "a whole chunk is taken")
	var cells: PackedByteArray = whole.cells.duplicate()
	cells[5] = Mat.COUNT
	var air: PackedInt64Array = whole.air.duplicate()
	air[3] |= 1 << 48
	var below: PackedInt64Array = whole.water.duplicate()
	below[3] = -1
	var broken := {"cells": cells, "air": air, "water": below, "key": key + Vector2i.ONE, "drops": [1], "turf": 5,
		"planted": [7], "trees": [[Vector2i(20, 20), Trees.SPECIES.size()]], "bushes": {"bushes": [[Vector3i(0, 2, 0), 0]]},
		"tree_records": {"tree_cut": 1e18}}
	for part: String in broken:
		var d := whole.duplicate()
		d[part] = broken[part]
		_check(not take.call(d), "a chunk with its `%s` broken is not taken" % part)
	client.material_map = PackedByteArray(range(Mat.COUNT + 1).map(func(m: int) -> int: return mini(m, Mat.COUNT - 1)))
	var other := whole.duplicate()
	other.cells = cells
	_check(take.call(other), "in the server's own numbers a chunk may name what it numbered")


## A tree felled on the server goes from the client's copy too: every cell of its trunk
## and crown comes in CELLS, not only each column's lowest (which the server's own chunks
## are drawn again from).
func _test_felled_tree() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, 15, 1, 15, Trees.first(Trees.BROAD))
	var s := Session.new(w, null, Clock.new(), Rules.of({}), Placed.new())
	var host := LocalHost.new(s)
	var net := host.join()
	var a = host.player
	host.link.send_world = true
	for z in 32:
		for x in 32:
			host.link._sent[WorldData.chunk_key(x, z)] = true
	host.flush(net)
	var cells: Array = []
	net.event.connect(func(kind: String, args: Variant) -> void:
		if kind == Protocol.CELLS:
			cells.append_array(args))
	var trunk := Vector3i(15, 1, 15)
	var solid := 0
	for z in 32:
		for x in 32:
			for y in range(1, 40):
				if w.get_cell(x, y, z) != Mat.AIR:
					solid += 1
	a.position = Vector3(12.5, 1.0, 15.5) * WorldData.CELL
	_check(s.actions.fell(a, trunk), "the tree is felled on the server")
	host.flush(net)
	var gone := cells.filter(func(c: Array) -> bool: return c[1] & 255 == Mat.AIR)
	var cols := {}
	for c: Array in gone:
		cols[Vector2i(c[0].x, c[0].z)] = true
	_check(gone.size() >= solid / 2 and gone.size() > cols.size() and gone.any(func(c: Array) -> bool: return c[0] == trunk + Vector3i.UP * 2),
		"every cell of its trunk and crown goes to the client, not only each column's lowest: %d cells in %d columns of %d" \
			% [gone.size(), cols.size(), solid])


## The client's copy of the workshop counts the first job down between the server's
## events (sent only when the queue changes), so its time and bar move; it finishes
## nothing itself and stands still while paused.
func _test_remote_workshop() -> void:
	var r := Crafting.get_recipe("materials:cord")
	var copy := RemoteWorkshop.new(ServerPlayer.new(), Placed.new(), Rules.new())
	copy.take({"queue": {"jobs": [{"recipe": "materials:cord", "left": r.time, "n": 0}], "serial": 1}, "paused": false})
	_check(copy.queue.progress() == 0.0, "a job the server has just started shows no progress")
	copy.update(r.time / 2.0)
	_check(is_equal_approx(copy.queue.progress(), 0.5), "half its time later the copy shows it half done")
	copy.update(r.time * 2.0)
	_check(copy.queue.jobs.size() == 1 and copy.queue.progress() == 1.0, "the copy never finishes a job: the server tells")
	copy.take({"queue": {"jobs": [{"recipe": "materials:cord", "left": r.time, "n": 1}], "serial": 2}, "paused": true})
	copy.update(r.time / 2.0)
	_check(copy.queue.progress() == 0.0, "paused, the copy stands still")


## An address typed by hand as the socket takes it, what is wrong with one, and what
## the device keeps of the servers joined: the recent ones newest first (at most
## ServerList.RECENT), the player's name, the keys servers gave before protocol 16.
func _test_server_list() -> void:
	var typed := {
		"192.168.1.5": "ws://192.168.1.5:7777",
		" 192.168.1.5:8000/ ": "ws://192.168.1.5:8000",
		"localhost": "ws://localhost:7777",
		"ws://10.0.0.2": "ws://10.0.0.2:7777",
		"https://quiet-river.trycloudflare.com/": "wss://quiet-river.trycloudflare.com",
		"quiet-river.trycloudflare.com": "wss://quiet-river.trycloudflare.com",
		"http://box:7000": "ws://box:7000",
		"wss://a.b": "wss://a.b",
		"wss://a.b\n\tx": "wss://a.bx",
		"": "",
	}
	var wrong := []
	for t: String in typed:
		if ServerList.normalize(t) != typed[t]:
			wrong.append("%s -> %s" % [t, ServerList.normalize(t)])
	_check(wrong.is_empty(), "addresses typed by hand are read as the socket takes them: %s" % [wrong])
	_check(ServerList.problem("", false) != "" and ServerList.problem("wss://", false) != ""
		and ServerList.problem(ServerList.normalize("wss:///"), false) != "" and ServerList.problem(ServerList.normalize("//"), false) != ""
		and ServerList.problem("ws://192.168.1.5:7777", true) != "" and ServerList.problem("ws://192.168.1.5:7777", false) == ""
		and ServerList.problem("ws://localhost:7777", true) == "" and ServerList.problem("wss://a.b", true) == "",
		"no address, or ws:// from a page over https, is said to be wrong")
	var was := ServerList.path
	ServerList.path = "user://servers_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ServerList.path))
	_check(ServerList.old_keys("ws://a:1").is_empty() and ServerList.recent().is_empty() and ServerList.player_name() == "",
		"nothing is kept before the first server")
	for i in ServerList.RECENT + 2:
		ServerList.remember("ws://s%d:1" % i, "Сервер %d" % i)
		# The recent ones are told apart by the second they were joined.
		var cfg := ConfigFile.new()
		cfg.load(ServerList.path)
		cfg.set_value("recent", "ws://s%d:1" % i, ["Сервер %d" % i, 1000 + i])
		cfg.save(ServerList.path)
	ServerList.remember("ws://s9:1", "Девятый")
	var recent := ServerList.recent()
	_check(recent.size() == ServerList.RECENT and recent[0].url == "ws://s9:1" and recent[0].title == "Девятый"
		and recent[1].url == "ws://s%d:1" % (ServerList.RECENT + 1),
		"the recent servers newest first, at most %d" % ServerList.RECENT)
	# As a game of before protocol 16 left them.
	var old := ConfigFile.new()
	old.load(ServerList.path)
	var given: Array[String] = []
	for i in OldKeys.MOST + 2:
		given.append(("key%d" % i).md5_text())
		old.set_value("keys", "ws://s%d:1" % i, given[i])
	old.set_value("keys", "ws://same:1", given[1])
	old.set_value("keys", "ws://junk:1", "not a key")
	old.save(ServerList.path)
	ServerList.forget("ws://s9:1")
	ServerList.set_player_name("Аня")
	_check(ServerList.recent()[0].url != "ws://s9:1" and ServerList.player_name() == "Аня", "a server forgotten leaves the list; the name is kept")
	var here := ServerList.old_keys("ws://s9:1")
	_check(here.size() == OldKeys.MOST and here[0] == given[9] and here[1] == given[1] and here[2] == given[-1] and here.count(given[1]) == 1
		and not "not a key" in here, "the keys servers gave are kept: this address's first, then the last given, each once, at most %d" % OldKeys.MOST)
	_check(ServerList.old_keys("ws://new:1")[0] == given[1], "at a new address the last given first")
	# What a recent server told of its fights stays till it leaves the list; what its card showed stays longer.
	var told: String = ServerList.recent()[0].url
	_check(ServerList.facts(told).is_empty() and ServerList.seen(told) == "", "of a server of before nothing is known yet")
	ServerList.set_facts(told, "all", 60)
	ServerList.set_facts("ws://never:1", "all", 60)
	ServerList.set_facts(told, "junk", 5)
	ServerList.set_seen(told, "abc")
	_check(ServerList.facts(told) == {"pvp": "all", "newcomer": 60} and ServerList.facts("ws://never:1").is_empty()
		and ServerList.seen(told) == "abc", "what a recent server told is kept: %s" % [ServerList.facts(told)])
	ServerList.forget(told)
	_check(ServerList.facts(told).is_empty() and ServerList.seen(told) == "abc", "forgotten, it leaves only what its card showed")
	_test_lives()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ServerList.path))
	ServerList.path = was
	# A name the game gave (none set) goes to the server in words, which lets no key in
	# as a name: the host's as it is, a player's with the same number for the same key.
	var host := ServerLink.sent_name("[host]", "", true)
	var player := ServerLink.sent_name("[player_n2]", "key1", false)
	_check(host == Lang.t("[host]") and not Lang.is_key(host) and not Lang.is_key(player)
		and player.begins_with(Lang.t("[player_n2]") + " ") and player == ServerLink.sent_name("[player_n2]", "key1", false)
		and ServerLink.sent_name("Аня", "", true) == "Аня",
		"a name the game gave is sent in words: %s, %s" % [host, player])


## What each character had on a server as it left last (ServerList.life), in the file of the test above.
func _test_lives() -> void:
	var me := "h:" + "a".repeat(64)
	var other := "b".repeat(64)
	var home := "ws://home:1"
	ServerList.remember(home, "Дача")
	_check(not ServerList.new_to(home, [me]) and ServerList.new_to("ws://never:1", [me]), "of a server joined by a game of before it is not known who was there")
	ServerList.set_met(home, other)
	_check(ServerList.new_to(home, [me]) and not ServerList.new_to(home, [me, other]), "one server, met by another character alone")
	ServerList.set_life(home, "Дача", me, 12, 18)
	ServerList.set_life(home, "Дача", other, 3, 2)
	_check(ServerList.life(home, "", [me]) == {"title": "Дача", "day": 12, "skills": 18} and ServerList.life(home, "Дача", [other]).day == 3
		and ServerList.life("ws://else:1", "Дача", [me]).is_empty(), "each has its own life there, and none at another address")
	# A quick tunnel's server comes back at another address: by its name.
	var tunnel := "wss://one-two.trycloudflare.com"
	ServerList.set_life(tunnel, "У Миши", me, 5, 7)
	_check(ServerList.life("wss://three-four.trycloudflare.com", "У Миши", [me]).get("day") == 5
		and ServerList.life("wss://three-four.trycloudflare.com", "У Бори", [me]).is_empty() and ServerList.life("wss://three-four.trycloudflare.com", "", [me]).is_empty()
		and ServerList.life("ws://else:1", "У Миши", [me]).is_empty(), "a tunnel's server is known by its name at a new address")
	ServerList.set_life("wss://three-four.trycloudflare.com", "У Миши", me, 6, 8)
	_check(ServerList.life("wss://five.trycloudflare.com", "У Миши", [me]).day == 6 and ServerList.life(tunnel, "У Миши", [me]).day == 5, "the last life there, its own address first")
	ServerList.forget(home)
	_check(ServerList.life(home, "Дача", [me]).is_empty(), "a server forgotten is forgotten whole")
	for i in ServerList.LIVES:
		ServerList.set_life("ws://l%d:1" % i, "С", me, 1, i)
	_check(ServerList.life(tunnel, "У Миши", [me]).is_empty() and ServerList.life("ws://l0:1", "С", [me]).skills == 0, "only the last %d servers are kept" % ServerList.LIVES)
	var cfg := ConfigFile.new()
	cfg.load(ServerList.path)
	cfg.set_value("lives", "ws://l0:1", {me.trim_prefix("h:").left(ServerList.MET): ["С", "x", 1]})
	cfg.set_value("lives", "ws://l1:1", 5)
	cfg.save(ServerList.path)
	_check(ServerList.life("ws://l0:1", "С", [me]).is_empty() and ServerList.life("ws://l1:1", "С", [me]).is_empty(), "a broken file tells nothing")


func _test_protocol() -> void:
	var req := Protocol.request(Protocol.DIG, 7, [Vector3i(1, 2, 3), Vector3i.UP])
	_check(Protocol.decode(Protocol.encode(req)) == req, "a request goes through the wire as it was")
	var rep := Protocol.reply(7, {"swing": 0.5, "at": Vector3(1.5, 2.0, 3.5), "stuff": 3})
	_check(Protocol.decode(Protocol.encode(rep)) == rep, "a reply with a dictionary of a rule goes through as it was")
	_check(Protocol.decode(var_to_bytes("x")) == [] and Protocol.decode(var_to_bytes({})) == [],
		"bytes that are not a message decode to nothing")
	_check(Protocol.decode(Protocol.encode([Protocol.BAG_MOVE, 1, [null, 3, Vector3i(4, 5, 6)]]))[2][0] == null,
		"a null in the args (the player's own bag) goes through")
	_check(Protocol.decode(Protocol.encode(Protocol.event(Protocol.SAY, ["Привет"]))) == [Protocol.SAY, ["Привет"]],
		"an event goes through as it was")
