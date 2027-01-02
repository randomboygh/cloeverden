extends "res://tests/unit/test_case.gd"
## How the server keeps up (2п item 5, decision 227): the shares, the long ticks and the seconds kept of ServerLoad by a clock
## of the test's, what it tells of the players, the journal's lines; the line and the page that show it (LoadRow, LoadPage);
## the terminal's lines out of the bytes that come in (Console).

const ServerLoad := preload("res://src/server/server_load.gd")
const Console := preload("res://src/server/console.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const LinkMark := preload("res://src/client/ui/hud/link_mark.gd")
const LinkCard := preload("res://src/client/ui/hud/link_card.gd")
const LoadRow := preload("res://src/client/ui/server/load_row.gd")
const LoadPage := preload("res://src/client/ui/server/load_page.gd")

const SECOND := 1000000


## A player of the server's: with a connection unless `far`.
class Account:
	var id := 0
	var name := ""
	var peer: Variant = null
	var link := {"requests": {"ping": -1.0}}
	var sent := 0
	var spent := 0.0

	func _init(i: int, title: String, ping := -1.0, there := true) -> void:
		id = i
		name = title
		peer = {} if there else null
		link.requests.ping = ping


class Net:
	var sent := 0
	var got := 0
	var accounts: Array = []

	func players() -> Array:
		return accounts

	func online() -> int:
		return accounts.filter(func(a: Account) -> bool: return a.peer != null).size()


## The server's scene as ServerLoad asks of it.
class Scene:
	var server := Net.new()
	var saves: Variant = null
	var hosted := false
	var runner := {"waiting": false}
	var session := {"world": {"chunks": {1: 0, 2: 0}}, "wildlife": {"animals": [0, 0, 0]}, "placed": {"things": {1: 0}, "lairs": [0]}}
	## The clock, us.
	var at := SECOND

	## `seconds` of `ticks` a second that take `took` each.
	func run(meter: ServerLoad, seconds: float, took: Dictionary, ticks := 50) -> void:
		for i in roundi(seconds * ticks):
			at += SECOND / ticks
			meter.note(took, self, at)


func run() -> void:
	_test_shares()
	_test_long_ticks()
	_test_kept()
	_test_players()
	_test_words()
	_test_memory()
	_test_row()
	_test_link_mark()
	_test_page()
	_test_console()


func _test_shares() -> void:
	var s := Scene.new()
	var meter := ServerLoad.new()
	meter.note({}, s, s.at)
	_check(meter.now().ticks == 0.0 and meter.told(s).graph.is_empty(), "nothing is known before the first second is over")
	s.run(meter, 5.0, {"wildlife": 2000, "players": 1000})
	var t := meter.now()
	_check(is_equal_approx(t.load, 0.15) and is_equal_approx(t.steps.wildlife, 0.1) and is_equal_approx(t.steps.players, 0.05) and is_equal_approx(t.ticks, 50.0),
		"the load is the work over the time, and so is each step's: %s" % [t])
	# Ten seconds on, the old ones no longer count as now.
	s.run(meter, ServerLoad.NOW + 1, {"requests": 10000})
	t = meter.now()
	_check(is_equal_approx(t.load, 0.5) and t.steps.keys() == ["requests"], "now is the last %d s alone: %s" % [ServerLoad.NOW, t])
	for i in 200:
		s.server.sent += 1024
		s.server.got += 256
		s.run(meter, 0.05, {}, 20)
	t = meter.now()
	_check(is_equal_approx(t.sent, 20480.0) and is_equal_approx(t.got, 5120.0), "the bytes a second: %s" % [t])


func _test_long_ticks() -> void:
	var s := Scene.new()
	var meter := ServerLoad.new()
	var lines := func() -> Array: return Journal.entries(true, 0, "I").filter(func(e: Array) -> bool: return Journal.line(e).contains("slow tick"))
	var before: int = lines.call().size()
	s.run(meter, 2.0, {"wildlife": 49000}, 10)
	_check(meter.slow.is_empty(), "a tick of 49 ms is none of the long ones")
	s.run(meter, 0.1, {"clock": 1000, "wildlife": 31000, "world": 74000, "players": 26000}, 10)
	_check(meter.slow.size() == 1 and meter.slow[0].parts == [["world", 74.0], ["wildlife", 31.0], ["players", 26.0]] and roundi(meter.slow[0].ms) == 132,
		"a long one is kept with what took it, the most first: %s" % [meter.slow])
	var told: Array = lines.call()
	_check(told.size() == before + 1 and Journal.line(told[-1]).ends_with("slow tick: 132 ms (world 74, wildlife 31, players 26)"),
		"the journal has it at once: %s" % Journal.line(told[-1]))
	s.run(meter, 1.0, {"wildlife": 60000}, 10)
	s.run(meter, 0.1, {"saving": 200000}, 10)
	_check(meter.slow.size() == 1 and meter.slow[0].more == 11 and roundi(meter.slow[0].ms) == 200 and lines.call().size() == before + 1,
		"those soon after it are counted into it, the longest is told: %s" % [meter.slow])
	s.run(meter, ServerLoad.SLOW_EVERY, {})
	told = lines.call()
	_check(told.size() == before + 2 and Journal.line(told[-1]).contains("slow ticks: 11 more within 30 s, the longest 200 ms (saving 200)"),
		"the journal sums them up: %s" % Journal.line(told[-1]))
	meter.slowest = ["dig", 80000]
	s.run(meter, 0.1, {"requests": 90000}, 10)
	_check(Journal.line(lines.call()[-1]).ends_with("slow tick: 90 ms (requests 90; dig 80)"), "the message that took it is named: %s" % Journal.line(lines.call()[-1]))
	meter.slowest = ["", 0]
	s.run(meter, ServerLoad.SLOW_EVERY + 1.0, {}, 2)
	for i in ServerLoad.SLOW_KEPT + 2:
		s.run(meter, 0.1, {"world": 100000 + i}, 10)
		s.run(meter, ServerLoad.SLOW_EVERY + 1.0, {}, 2)
	_check(meter.slow.size() == ServerLoad.SLOW_KEPT and meter.slow[-1].ms > meter.slow[0].ms and meter.slow.all(func(x: Dictionary) -> bool: return x.more == 0),
		"the last %d are kept" % ServerLoad.SLOW_KEPT)


func _test_kept() -> void:
	var s := Scene.new()
	var meter := ServerLoad.new()
	meter.note({}, s, s.at)
	s.run(meter, 20.0, {"world": 5000}, 20)
	var t := meter.told(s)
	_check(t.graph.size() == 20 and t.ticks_ms.size() == 20 and t.graph[19] == 26 and t.ticks_ms[19] == 5 and is_equal_approx(t.most, 0.1),
		"a column a second: %d" % t.graph.size())
	# The process stood still, or one tick took so long: as many columns as the seconds that went.
	s.at += 3 * SECOND
	meter.note({"world": 3 * SECOND}, s, s.at)
	t = meter.told(s)
	_check(t.graph.size() == 23 and t.graph.slice(20) == PackedByteArray([255, 255, 255]) and t.ticks_ms[22] == 255 and roundi(t.gap) == 3000
		and roundi(t.longest) == 3000, "one of three seconds takes three of them: %s" % [t.graph])
	s.run(meter, ServerLoad.KEPT, {"world": 1000}, 10)
	t = meter.told(s)
	_check(t.graph.size() == ServerLoad.KEPT and t.most < 0.02 and is_equal_approx(t.longest, 1.0), "only the last %d s are kept" % ServerLoad.KEPT)
	s.at += 2 * ServerLoad.KEPT * SECOND
	meter.note({}, s, s.at)
	_check(meter.told(s).graph.size() == ServerLoad.KEPT, "a sleep longer than them leaves them whole")
	# A phone's game put aside for a minute: the server did not fall behind, how it keeps up is measured anew.
	s.run(meter, 20.0, {"world": 5000}, 50)
	s.at += 60 * SECOND
	meter.note({"world": 5000}, s, s.at)
	t = meter.told(s)
	_check(not LoadRow.known(t) and LoadRow.state_of(t) == LoadRow.PLENTY and t.graph[-1] == 1 and t.graph[-61] > 60, "after a sleep it is not known how it keeps up")
	s.run(meter, 2.0, {"world": 5000}, 50)
	_check(is_equal_approx(meter.now().ticks, 50.0) and is_equal_approx(meter.now().load, 0.25), "till the next second: %s" % [meter.now()])


func _test_players() -> void:
	var s := Scene.new()
	var meter := ServerLoad.new()
	s.server.accounts = [Account.new(1, "Вова", 0.0212), Account.new(2, "Гена", -1.0), Account.new(3, "Мария", 0.4, false)]
	var vova: Account = s.server.accounts[0]
	meter.note({}, s, s.at)
	for i in 600:
		vova.sent += 1000
		vova.spent += 0.004
		s.run(meter, 0.1, {}, 10)
	var players: Array = meter.told(s).players
	_check(players[0].slice(0, 3) == [1, "Вова", 21] and absf(players[0][3] - 10000.0) < 100.0 and absf(players[0][4] - 0.04) < 0.001,
		"a player's ping, traffic and cost: %s" % [players[0]])
	_check(players[1] == [2, "Гена", -1, 0.0, 0.0] and players[2][2] == -1, "no ping before it is known, nor of one whose connection is lost: %s" % [players])
	s.server.accounts = [Account.new(1, "Вова", 0.03)]
	s.run(meter, 1.0, {}, 10)
	_check(meter.told(s).players.size() == 1 and meter.told(s).players[0][3] >= 0.0, "come in anew, their counts from the start again, they cost no less than nothing")


func _test_words() -> void:
	var s := Scene.new()
	var meter := ServerLoad.new()
	var lines := func() -> int: return Journal.entries(true, 0, "I").filter(func(e: Array) -> bool: return Journal.line(e).contains("load: ")).size()
	var before: int = lines.call()
	meter.note({}, s, s.at)
	s.run(meter, ServerLoad.KEPT + 5, {"wildlife": 10000}, 10)
	_check(lines.call() == before, "of an empty world the journal is told nothing")
	s.server.accounts = [Account.new(1, "Вова", 0.02), Account.new(2, "Гена", 0.18)]
	s.run(meter, ServerLoad.KEPT + 5, {"wildlife": 10000}, 10)
	_check(lines.call() == before + 1, "with somebody in, once in %d s" % ServerLoad.KEPT)
	var words := meter.words(s)
	_check(words.size() == 3 and words[0].begins_with("load: 10.0% now, 10.0% on average and 10.0% at most in 300 s; 10 ticks a second, the longest 10 ms")
		and words[0].ends_with("players 2") and words[1].contains("wildlife 10.0%") and words[2].contains("ping 20 to 180 ms"), "the words: %s" % "\n".join(words))
	_check(ServerLoad.STEPS.all(func(step: String) -> bool: return words[1].contains(step + " ")), "every step is named")


func _test_memory() -> void:
	var held := ServerLoad.memory()
	if OS.get_name() == "Linux":
		_check(held > 20 << 20 and held < 64 << 30, "the memory of this process: %d" % held)
	var t := ServerLoad.new().told(Scene.new())
	_check(t.memory == -1 and t.free != 0 if held < 0 else not t.has("free"), "where it is not known, the computer's is told: %s" % [t.get("free")])


## What `told` says of a server of `share` of its time at work and `ticks` a second, with players of the pings `pings`.
func _told(share: float, ticks := 60.0, pings: Array = []) -> Dictionary:
	var graph := PackedByteArray()
	graph.resize(30)
	graph.fill(roundi(share * 255.0))
	return {"load": share, "ticks": ticks, "steps": {"wildlife": share}, "sent": 2048.0, "got": 0.0, "graph": graph, "ticks_ms": graph,
		"slow": [], "sent_all": 5 << 20, "got_all": 2000, "save": {}, "memory": 300 << 20, "shared": false, "waits": false, "most": share,
		"longest": 10.0, "gap": 20.0, "chunks": 5, "animals": 6, "things": 7,
		"players": range(pings.size()).map(func(i: int) -> Array: return [i + 1, "Вова %d" % i, pings[i], 1024.0, 0.01])}


func _test_row() -> void:
	var row := LoadRow.new(Callable(self, "run"))
	for t: Dictionary in [{}, _told(0.0, 0.0)]:
		row.show_load(t)
		_check(row._text.text == Lang.f("[load_row]", ["…"]) and row._lamp.color == LoadRow.COLORS[LoadRow.PLENTY], "nothing told yet, or the first second not over: %s" % row._text.text)
	for c: Array in [[0.12, 60.0, LoadRow.PLENTY], [0.6, 60.0, LoadRow.NEAR], [0.95, 60.0, LoadRow.BEHIND], [0.3, 20.0, LoadRow.NEAR], [0.3, 9.0, LoadRow.BEHIND]]:
		var t := _told(c[0], c[1], [21, -1, 187])
		row.show_load(t)
		_check(LoadRow.state_of(t) == c[2] and row._lamp.color == LoadRow.COLORS[c[2]] and row._text.text == Lang.f("[load_row_ping]", [LoadPage.percent(c[0]), 187]),
			"the load, the worst ping and how it stands: %s, %s" % [c, row._text.text])
	row.show_load(_told(0.12, 60.0, [-1]))
	_check(row._text.text == Lang.f("[load_row]", ["12%"]), "no ping while none is known: %s" % row._text.text)
	_check(LoadPage.percent(0.0) == "0%" and LoadPage.percent(0.001) == "<1%" and LoadPage.percent(0.006) == "1%" and LoadPage.percent(1.0) == "100%", "shares in words")
	row.free()


## The mark of the connection and its card judge a ping as the host's window does (LoadRow).
func _test_link_mark() -> void:
	for c: Array in [[-1, 0.0, LinkMark.UNKNOWN], [48, 0.2, LinkMark.GOOD], [99, 0.2, LinkMark.GOOD], [100, 0.2, LinkMark.SLOW], [250, 0.2, LinkMark.BAD],
			[48, 2.0, LinkMark.LOST], [-1, 5.0, LinkMark.LOST]]:
		_check(LinkMark.state_of(c[0], c[1]) == c[2], "how a connection stands: %s, %s" % [c, LinkMark.state_of(c[0], c[1])])
		var words := Lang.t(LinkCard.words({"ms": c[0], "quiet": c[1], "state": c[2]}))
		_check(not words.contains("[") and (c[2] in [LinkMark.UNKNOWN, LinkMark.LOST] or words.contains(str(c[0]))), "said in words: %s" % words)
	_check(LinkMark.COLORS[LinkMark.SLOW] == LoadRow.ping_color(100) and LinkMark.COLORS[LinkMark.BAD] == LoadRow.ping_color(250), "in the host's colours")
	var mark := LinkMark.new()
	mark.show_link({"ms": 48, "quiet": 0.0, "state": LinkMark.GOOD})
	_check(mark.visible and mark.state == LinkMark.GOOD, "shown on a server")
	mark.show_link({})
	_check(not mark.visible, "gone where there is no connection")
	mark.free()


func _test_page() -> void:
	_check(LoadPage.MINUTES * 60 == ServerLoad.KEPT and LoadPage.LONG * 1000 == ServerLoad.SLOW_US, "the page and the meter mean the same by a graph and a long tick")
	_check(ServerLoad.STEPS.all(func(step: String) -> bool: return LoadPage.name_of(step) != step), "every step has a name for the player")
	var page := LoadPage.new()
	page.show_load({})
	_check(page._state.text == "[load_measuring]", "a page with nothing told yet says so")
	var t := _told(0.97, 11.0, [21, 300])
	t.slow = [{"at": 1000, "ms": 132.0, "more": 6, "parts": [["world", 74.0], ["wildlife", 31.0], ["players", 20.0]]}, {"at": 2000, "ms": 60.0, "more": 0, "parts": [["storms", 50.0]]}]
	t.save = {"count": 12, "failed": 1, "every": 30.0, "ago": 75.0, "ms": 48, "held": 3.0}
	page.show_load(t)
	var texts := func() -> Array: return page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return Lang.t(l.text))
	var all: Array = texts.call()
	for want: String in ["97%", "11", "Вова 1", Lang.f("[load_ms]", [300]), "132 ms ×7", Lang.t("[load_weather]"), Lang.t("[load_behind]"),
			"%s, %s" % [Lang.t("[load_world]"), Lang.t("[load_wildlife]")], Lang.f("[load_saves_failed]", [12, 1])]:
		_check(all.has(want), "the page says «%s»: %s" % [want, all])
	var first: Node = page._long.get_child(0)
	page.show_load(t)
	_check(page._long.get_child(0) == first, "the same long ticks are not laid out again")
	page.show_load(_told(0.1))
	all = texts.call()
	_check(all.has(Lang.t("[load_no_long]")) and all.has(Lang.t("[nobody_yet]")) and all.has(Lang.t("[load_not_saved]")), "nobody, no long tick, no save: %s" % [all])
	t.memory = -1
	t.free = 2 << 30
	page.show_load(t)
	_check(texts.call().has(Lang.t("[load_memory_free]")), "where the server's memory is not known, the computer's is shown")
	page.free()


func _test_console() -> void:
	var c := Console.new()
	var typed := "say Привет\r\n\r\nwho\nsto".to_utf8_buffer()
	for b in typed:
		_check(not c._take(PackedByteArray([b])), "a byte at a time")
	_check(c.lines() == PackedStringArray(["say Привет", "who"]) and c.lines().is_empty(), "the lines out of single bytes, empty ones left out")
	var room := "p\nban Вова\n".to_utf8_buffer()
	room.resize(Console.BUFFER)
	_check(c._take(room) and c.lines() == PackedStringArray(["stop", "ban Вова"]), "a line in a buffer filled with zeros; one that stops the server ends the reading")
