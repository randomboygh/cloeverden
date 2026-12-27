extends "res://tests/unit/test_case.gd"
## How the game keeps up on the device, the page a tap on the statistics opens (decision 315): the seconds and the parts of a
## frame FrameLoad keeps, the freezes PerfPanel gathers for the page, the server's steps told to it and the tap; the page
## itself (StatsPage) alone and in another's world.

const FrameLoad := preload("res://src/client/ui/debug/frame_load.gd")
const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")
const ServerLoad := preload("res://src/server/server_load.gd")
const StatsPage := preload("res://src/client/ui/debug/stats_page.gd")

## A frame's parts as PerfPanel._parts tells them: the game's code, the engine, the drawing (RENDERED of it the renderer's own
## work, the rest a wait for the GPU), before the frame, the wait, its end.
const SIX := [5.0, 2.0, 5.0, 1.0, 6.0, 1.0]
const RENDERED := 3.0
const WORK := {"chunks": 3000, "hud": 1500, "server animals": 500}


func run() -> void:
	_test_seconds()
	_test_parts()
	_test_late()
	_test_freezes()
	_test_server_steps()
	_test_tap()
	_test_verdict()
	_test_rows()
	_test_columns()


## `seconds` of frames of `ms` each go by.
func _play(meter: FrameLoad, seconds: float, ms: float, work := {}, took := {}) -> void:
	for i in roundi(seconds * 1000.0 / ms):
		meter.rules(took)
		meter.note(ms, PackedFloat32Array(SIX), work, RENDERED)


func _test_seconds() -> void:
	var meter := FrameLoad.new()
	_play(meter, 0.9, 20.0)
	_check(meter.told().graph.is_empty() and meter.told().average == 0.0, "nothing is known before the first second is over")
	_play(meter, 1.1, 20.0)
	meter.note(132.0, PackedFloat32Array(SIX), {}, RENDERED)
	_play(meter, 0.88, 20.0)
	var t := meter.told()
	_check(t.graph.size() == 3 and is_equal_approx(t.graph[0], 20.0) and is_equal_approx(t.peaks[1], 20.0) and is_equal_approx(t.peaks[2], 132.0)
		and is_equal_approx(t.most, 132.0) and t.graph[2] > 20.0 and t.average > 45.0 and t.average < 50.0,
		"a column a second, the average frame and the longest one: %s" % [t])
	_check(t.fps == 0.0 and t.work.is_empty(), "nobody looks at the statistics: what a frame went on is not added up")
	_play(meter, FrameLoad.KEPT + 5, 100.0)
	t = meter.told()
	_check(t.graph.size() == FrameLoad.KEPT and is_equal_approx(t.most, 100.0) and is_equal_approx(t.average, 10.0), "only the last %d s are kept" % FrameLoad.KEPT)
	meter.reset()
	_check(meter.told().graph.is_empty(), "the world built, all begins anew")


func _test_parts() -> void:
	var meter := FrameLoad.new()
	meter.parts = true
	var sent := [0, 0]
	meter.counts = func() -> Array:
		sent[0] += 2048
		sent[1] += 10240
		return sent.duplicate()
	_play(meter, 5.0, 10.0, {"sky": 9000}, {"storms": 5000})
	_play(meter, FrameLoad.NOW, 20.0, WORK, {"wildlife": 500, "clock": 100})
	var t := meter.told()
	_check(is_equal_approx(t.ms, 20.0) and is_equal_approx(t.fps, 50.0) and is_equal_approx(t.engine, 4.0) and is_equal_approx(t.drawing, 3.0)
		and is_equal_approx(t.wait, 8.0) and is_equal_approx(t.busy, 0.6), "an ordinary frame of the last %d s: %s" % [FrameLoad.NOW, t])
	_check(t.work.keys() == WORK.keys() and is_equal_approx(t.work.chunks, 3.0) and is_equal_approx(t.work["server animals"], 0.5), "its parts, ms a frame: %s" % [t.work])
	_check(t.rules.keys() == ["wildlife", "clock"] and is_equal_approx(t.rules.wildlife, 0.025) and is_equal_approx(t.rules.clock, 0.005),
		"the world's rules, shares of the time: %s" % [t.rules])
	_check(is_equal_approx(t.sent, 2048.0) and is_equal_approx(t.got, 10240.0) and t.sent_all == 15 * 2048, "the bytes a second and in all: %s" % [t])
	var kept: int = t.graph.size()
	meter.parts = false
	_check(meter.told().fps == 0.0 and meter.told().graph.size() == kept, "the statistics hidden, the minutes stay, the parts do not")


## The renderer tells what it worked some frames later (5 on GL): a shader built in one frame's drawing is its work all the
## same, not a wait; it never works longer than the drawing took, and where nothing times it all of the drawing is work.
func _test_late() -> void:
	var meter := FrameLoad.new()
	meter.parts = true
	for i in 100:
		var long := 300.0 if i == 40 else 0.0
		meter.note(20.0 + long, PackedFloat32Array([5.0, 2.0, 5.0 + long, 1.0, 6.0, 1.0]), {}, 303.0 if i == 45 else 3.0)
	var t := meter.told()
	_check(is_equal_approx(t.wait, 8.0) and is_equal_approx(t.drawing, (90 * 3.0 + 303.0) / 91), "a long drawing told late: %s" % [t])
	for told: float in [5.0, 9.0]:
		meter.reset()
		for i in 100:
			meter.note(20.0, PackedFloat32Array(SIX), {}, told)
		t = meter.told()
		_check(is_equal_approx(t.wait, 6.0) and is_equal_approx(t.drawing, 5.0), "all of the drawing is work, told as %d of 5 ms: %s" % [told, t])


func _test_freezes() -> void:
	var perf := PerfPanel.new()
	perf.reset()
	_check(perf.freezes(5).is_empty(), "no freeze yet")
	perf.freeze_log = [[10.0, 60.0, [["chunks", 40.0]], [], 1, ""], [12.0, 132.0, [["save", 90.0], ["drawing", 20.0]], ["mesh"], 1, ""],
		[20.0, 55.0, [["hud", 9.0]], [], 1, ""], [25.0, 900.0, [["drawing", 800.0]], [PerfPanel.PAUSE], 1, ""], [100.0, 84.0, [["chunks", 52.0]], [], 1, ""]]
	var told := perf.freezes(5)
	_check(told.size() == 2 and told[0].ms == 84.0 and told[0].more == 0 and told[1].ms == 132.0 and told[1].more == 2 and told[1].parts == ["save", "drawing"],
		"the newest first, those close by as one, the longest told, none of the paused game: %s" % [told])
	_check(told[0].at - told[1].at == 88, "each at its own time: %s" % [told])
	_check(perf.freezes(1).size() == 1 and perf.freezes(1)[0].ms == 84.0, "as many as asked for")
	perf.free()


func _test_server_steps() -> void:
	var perf := PerfPanel.new()
	perf.meter.parts = true
	perf.add_server({"clock": 100, "wildlife": 200, "world": 300})
	_check(perf.work == {"server clock": 100, "server animals": 200, "world": 300}, "a step of the server's is a part of its own: %s" % [perf.work])
	perf.meter.note(1000.0, PackedFloat32Array(SIX), perf.work, RENDERED)
	_check(is_equal_approx(perf.meter.told().rules.wildlife, 0.0002), "and one of the world's rules: %s" % [perf.meter.told().rules])
	perf.free()
	# The last three steps of the load are of a server's scene, which single player has none of.
	for step: String in ServerLoad.STEPS.slice(0, -3):
		_check(PerfPanel.SERVER_PARTS.has(step) and StatsPage.name_of(PerfPanel.SERVER_PARTS[step]) != StatsPage.REST, "the step %s has a name on the page" % step)
		_check(step == "world" or StatsPage.RULES.any(func(r: Array) -> bool: return step in r[1]), "the step %s is one of the rules told" % step)


func _test_tap() -> void:
	var perf := PerfPanel.new()
	perf.size = Vector2(300, 100)
	var opened := [0]
	perf.opened.connect(func() -> void: opened[0] += 1)
	var press := func(finger: bool, down: bool, at: Vector2) -> void:
		var e: InputEvent = InputEventScreenTouch.new() if finger else InputEventMouseButton.new()
		if not finger:
			e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		perf._gui_input(e)
	press.call(false, true, Vector2(20, 20))
	_check(opened[0] == 0, "nothing opens under the finger")
	press.call(false, false, Vector2(30, 20))
	_check(opened[0] == 1, "the page opens as it comes up")
	press.call(false, true, Vector2(20, 20))
	press.call(false, false, Vector2(20, 140))
	press.call(false, false, Vector2(20, 20))
	_check(opened[0] == 1, "a finger dragged off the panel opens nothing")
	# A phone's tap comes as a touch and as the mouse made of it.
	for down: bool in [true, false]:
		press.call(true, down, Vector2(20, 20))
		press.call(false, down, Vector2(20, 20))
	_check(opened[0] == 2, "a finger's tap opens it once: %d" % opened[0])
	perf.free()


## What StatsWindow.told says of a game of `fps` frames a second, a frame of the parts `work` (ms).
func _told(fps: float, work := {}, freezes: Array = []) -> Dictionary:
	var ms := 1000.0 / fps if fps > 0.0 else 0.0
	return {"ms": ms, "fps": fps, "busy": 0.6, "work": work, "engine": 1.0, "drawing": 2.0, "wait": 3.0, "rules": {"wildlife": 0.05, "storms": 0.001},
		"sent": 2048.0, "got": 4096.0, "sent_all": 5 << 20, "got_all": 2000, "average": fps, "most": 132.0, "graph": PackedFloat32Array([ms] if fps > 0.0 else []),
		"peaks": PackedFloat32Array([132.0] if fps > 0.0 else []), "freezes": freezes, "save": {"count": 34, "failed": 0, "ago": 12.0, "ms": 35}, "ping": 43,
		"calls": 412, "triangles": 126400, "video": 127 << 20, "memory": 452 << 20, "free": 2 << 30, "chunks": 169, "animals": 6, "things": 2}


func _freeze(at: int, ms: float, more := 0) -> Dictionary:
	return {"at": at, "ms": ms, "more": more, "parts": ["save", "drawing", "chunks"]}


func _test_verdict() -> void:
	var page := StatsPage.new()
	page.show_load(_told(0.0))
	_check(page._state.text == "[load_measuring]" and page._number.text == "", "the first second is not over: nothing is said yet")
	var limit := Engine.max_fps
	for c: Array in [[0, 60.0, StatsPage.SMOOTH], [0, 54.0, StatsPage.SMOOTH], [0, 42.0, StatsPage.UNEVEN], [0, 23.0, StatsPage.SLOW], [0, 118.0, StatsPage.SMOOTH],
			[30, 29.0, StatsPage.SMOOTH], [30, 20.0, StatsPage.UNEVEN], [30, 14.0, StatsPage.SLOW], [120, 60.0, StatsPage.SMOOTH]]:
		Engine.max_fps = c[0]
		page.show_load(_told(c[1]))
		_check(page._state.text == StatsPage.WORDS[c[2]] and page._lamp.color == StatsPage.COLORS[c[2]] and page._graph._colors == [StatsPage.COLORS[c[2]]]
			and page._number.text == Lang.f("[stats_fps]", [roundi(c[1])]), "%s frames a second at a limit of %d: %s" % [c[1], c[0], page._state.text])
	Engine.max_fps = limit
	_check(page._graph._marks == [true], "a freeze has its red mark")
	page.free()


func _texts(page: StatsPage) -> Array:
	return page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return Lang.t(l.text))


func _test_rows() -> void:
	# What no row names («mod files») stands in the one of the rest, so the rows make the frame up.
	var work := {"chunks": 1.1, "world": 0.5, "server animals": 0.3, "server storms": 0.1, "animals": 0.4, "others": 0.2, "sound": 0.2, "music": 0.1, "mod files": 0.7}
	var alone := StatsPage.new()
	alone.show_load(_told(60.0, work, [_freeze(1000, 132.0, 2)]))
	var number := func(page: StatsPage, name: String) -> String: return page._bars[page._parts.find_custom(func(p: Array) -> bool: return p[0] == name)][1].text
	for c: Array in [["[stats_land]", 1.1], ["[load_world]", 0.5], ["[stats_rules]", 0.4], ["[stats_beings]", 0.6], ["[stats_sound]", 0.3], ["[stats_rest]", 0.7],
			["[stats_drawing]", 2.0], ["[stats_engine]", 1.0], ["[stats_wait]", 3.0], ["[load_saving]", 0.0]]:
		_check(number.call(alone, c[0]) == Lang.f("[stats_ms]", [c[1]]), "%s takes %.1f ms: %s" % [c[0], c[1], number.call(alone, c[0])])
	var all := _texts(alone)
	for want: String in ["5%", "<1%", "412", Lang.f("[stats_thousand]", [126]), "169", "34", "132 ms ×3", "%s, %s" % [Lang.t("[load_saving]"), Lang.t("[stats_drawing]")]]:
		_check(all.has(want), "alone the page says «%s»: %s" % [want, all])
	_check(not all.has(Lang.t("[stats_ping]")) and not all.has(Lang.t("[stats_net]")), "and nothing of a connection")
	var row := alone._freezes.get_child(0)
	alone.show_load(_told(60.0, work, [_freeze(1000, 132.0, 2)]))
	_check(alone._freezes.get_child(0) == row, "the same freezes are not laid out again")
	alone.free()
	var guest := StatsPage.new(false)
	guest.show_load(_told(60.0, {"net": 0.3}))
	all = _texts(guest)
	_check(number.call(guest, "[stats_net]") == Lang.f("[stats_ms]", [0.3]) and all.has("43 ms") and all.has(Lang.t("[load_no_long]")), "in another's world the connection: %s" % [all])
	for none: String in ["[stats_rules]", "[load_saving]", "[load_world]", "[load_last_save]"]:
		_check(not all.has(Lang.t(none)), "and nothing of what its server does: %s" % none)
	var t := _told(60.0)
	t.ping = -1
	t.memory = -1
	guest.show_load(t)
	all = _texts(guest)
	_check(all.has("–") and all.has(Lang.t("[load_memory_free]")), "no ping known yet; where the game's memory is not known, the computer's: %s" % [all])
	guest.free()


## In two columns fewer freezes are told, so the second is no taller than the first (the window keeps its size whatever comes:
## save_test `_game_stats`).
func _test_columns() -> void:
	var page := StatsPage.new()
	for double: bool in [false, true, false]:
		page.set_double(double)
		_check(page._halves.vertical != double and page._freezes_shown.size() == mini(page._freezes_told.size(), page._most_freezes()), "the halves side by side: %s" % double)
		for n in [0, 2, 7]:
			page.show_load(_told(60.0, {}, range(n).map(func(i: int) -> Dictionary: return _freeze(i, 60.0 + i))))
			_check(page._freezes_shown.size() == mini(n, StatsPage.FREEZES_BESIDE if double else StatsPage.FREEZES) and page._freezes.get_child_count() == maxi(1, 3 * page._freezes_shown.size()),
				"of %d freezes as many as there is room for: %d" % [n, page._freezes_shown.size()])
	page.free()
