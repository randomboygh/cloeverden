extends "res://src/client/ui/debug/load_sheet.gd"
## «Статистика игры»: how the game keeps up on this device, as the server's page says it of the server (LoadPage): the last
## minutes second by second with the freezes marked, what an ordinary frame goes on, the freezes and what took them, the
## world's rules (single player, whose server is in the game) or the connection (another's world), the picture, the memory and
## the world held, the saves. StatsWindow gives it the numbers at every second (`show_load`).

const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")

enum {SMOOTH, UNEVEN, SLOW}
const WORDS := ["[stats_smooth]", "[stats_uneven]", "[stats_slow]"]
const COLORS := [UiStyle.GOOD, UiStyle.ACCENT, UiStyle.DANGER]
## The game is smooth at FAST of the frames it should draw and slow under HALF of them: 60 a second, or as many as the
## player's own limit lets.
const FULL := 60.0
const FAST := 0.9
const HALF := 0.5
## The frame at the top of the graph, ms: a longer one is a freeze (PerfPanel.FREEZE_MS).
const TOP := PerfPanel.FREEZE_MS
## The parts of a frame as they are named here: [name, the parts of it noted (PerfPanel.work, ENGINE, DRAW…)]; what no row
## names goes to REST. Those of ALONE are there with the server in the game, that of a connection (NET) in another's world.
const REST := "[stats_rest]"
const WAIT := "[stats_wait]"
const NET := ["[stats_net]", ["net"]]
const ALONE := ["[load_world]", "[stats_rules]", "[load_saving]"]
const PARTS := [["[stats_drawing]", [PerfPanel.DRAW]], ["[stats_engine]", [PerfPanel.ENGINE, PerfPanel.INPUT, PerfPanel.AFTER]],
	["[stats_land]", ["chunks"]], ["[load_world]", ["world"]],
	["[stats_rules]", ["server clock", "server players", "server things", "server animals", "server storms", "server fires"]], NET,
	["[stats_beings]", ["animals", "others"]], ["[stats_person]", ["player", "body", "character", "controls", "gathering", "hands", "figure"]],
	["[stats_sky]", ["sky", "sun rays", "fire shadows", "wind and tracks"]], ["[stats_interface]", ["hud", "maps", "camera", "land"]],
	["[stats_sound]", ["sound", "music", "steps", "animal voices", "nature sounds", "sound loads"]], ["[load_saving]", ["save"]], [REST, []], [WAIT, [PerfPanel.REST]]]
## The steps of the world's rules as they are named here: [name, Runner.took_us it is of].
const RULES := [["[load_wildlife]", ["wildlife"]], ["[stats_body]", ["players"]], ["[load_things]", ["things"]],
	["[load_weather]", ["clock", "storms", "fires"]]]
const MS_WIDTH := 52
## The most freezes told: in one column and in two, where the other half is as tall.
const FREEZES := 5
const FREEZES_BESIDE := 3
## A bar is as long as its part of the longest one, or of this much when none is as long: ms of a frame, share of the time.
const LEAST_MS := 2.0
const LEAST_SHARE := 0.02

## What an ordinary frame is like and goes on; the freezes and all that is counted apart, `_top` over it beside the first.
var _halves := BoxContainer.new()
var _top := Kit.gap(2.0)
## The parts of a frame that have a row, and their rows.
var _parts := []
var _bars := []
var _rules := []
var _freezes: GridContainer
var _freezes_told := []
var _freezes_shown := []


## `alone`: the server is in the game (single player).
func _init(alone := true) -> void:
	super()
	add_child(_halves)
	for i in 2:
		var half := Kit.column(GAP)
		half.custom_minimum_size.x = WIDTH
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_halves.add_child(half)
	_into = _halves.get_child(0)
	_head("[load_measuring]")
	_graph.lines = [[1000.0 / 30.0 / TOP, Lang.f("[stats_fps]", [30])], [1000.0 / 60.0 / TOP, Lang.f("[stats_fps]", [60])]]
	_group([["average", "[stats_average]"], ["most", "[stats_longest]"], ["ms", "[stats_frame]"], ["busy", "[stats_busy]"]])
	_into.add_child(Kit.section("gauge", "", "[stats_at_what]"))
	var frame := _table(6)
	_parts = PARTS.filter(func(p: Array) -> bool: return not (p == NET if alone else p[0] in ALONE))
	for p: Array in _parts:
		_bars.append(_bar(p[0], frame, UiStyle.MUTED if p[0] == WAIT else UiStyle.ACCENT))
		(_bars[-1][1] as Label).custom_minimum_size.x = MS_WIDTH
	_into.add_child(frame)
	_into = _halves.get_child(1)
	_into.add_child(_top)
	_into.add_child(Kit.section("warning", "", "[stats_freezes]"))
	_into.add_child(Kit.note("[stats_freeze_note]", WIDTH))
	_freezes = _table(8)
	_into.add_child(_freezes)
	if alone:
		_into.add_child(Kit.section("clock", "", "[stats_rules]"))
		var steps := _table(6)
		for r: Array in RULES:
			_rules.append(_bar(r[0], steps))
		_into.add_child(steps)
	else:
		_into.add_child(Kit.section("server", "", "[stats_net]"))
		_group([["ping", "[stats_ping]"], ["sent", "[load_sent]"], ["got", "[load_got]"]])
	_into.add_child(Kit.section("device", "", "[stats_picture]"))
	_group([["calls", "[stats_calls]"], ["triangles", "[stats_triangles]"], ["video", "[stats_video]"]])
	_into.add_child(Kit.section("map_layers", "", "[load_world_memory]"))
	_group([["memory", ""], ["chunks", "[load_chunks]"], ["animals", "[load_animals]"], ["things", "[load_things_set]"]])
	if alone:
		_into.add_child(Kit.section("chest", "", "[load_saving]"))
		_group([["saved", "[load_last_save]"], ["saves", "[load_saves]"]])
	set_double(false)


## The two halves side by side, on a screen with room for them, or one under the other.
func set_double(on: bool) -> void:
	_halves.vertical = not on
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if on else GAP)
	_top.visible = on
	_show_freezes(_freezes_told)


## How tall the page is with as many freezes told as there may be, so a new one does not move the window it stands in.
func tall() -> float:
	var rows := maxi(_freezes_shown.size(), 1)
	var row := (_freezes.get_combined_minimum_size().y + LINE_GAP) / rows
	var one: float = _halves.get_child(0).get_combined_minimum_size().y
	var two: float = _halves.get_child(1).get_combined_minimum_size().y + (_most_freezes() - rows) * row
	return one + GAP + two if _halves.vertical else maxf(one, two)


## Shows `t`: what FrameLoad.told says and StatsWindow adds to it.
func show_load(t: Dictionary) -> void:
	var known: bool = t.fps > 0.0
	var state := state_of(t.fps)
	_lamp.color = COLORS[state if known else SMOOTH]
	_state.text = WORDS[state] if known else "[load_measuring]"
	_number.text = Lang.f("[stats_fps]", [roundi(t.fps)]) if known else ""
	var over: Array = Array(t.peaks).map(func(ms: float) -> bool: return ms > TOP)
	_graph.show_columns(_of_top(t.graph), Array(t.graph).map(func(ms: float) -> Color: return COLORS[state_of(1000.0 / ms)]), over, _of_top(t.peaks))
	_put("ms", _ms(t.ms))
	_put("most", _ms(t.most), UiStyle.DANGER if t.most > TOP else UiStyle.INK)
	_put("average", Lang.f("[stats_fps]", [roundi(t.average)]))
	_put("busy", percent(t.busy))
	_show_parts(t)
	_show_freezes(t.freezes)
	if not _rules.is_empty():
		_show_bars(_rules, RULES.map(func(r: Array) -> float: return _sum(t.rules, r[1])), LEAST_SHARE, percent)
		_show_save(t.save)
	else:
		_put("ping", Lang.f("[load_ms]", [t.ping]) if t.ping >= 0 else "–")
		_put("sent", Lang.f("[load_speed_all]", [speed(t.sent), volume(t.sent_all)]))
		_put("got", Lang.f("[load_speed_all]", [speed(t.got), volume(t.got_all)]))
	_put("calls", str(t.calls))
	_put("triangles", Lang.f("[stats_thousand]", [roundi(t.triangles / 1000.0)]))
	_put("video", volume(t.video))
	(_values.memory[0] as Label).text = "[load_memory_free]" if t.memory < 0 else "[stats_memory]"
	_put("memory", volume(t.memory if t.memory >= 0 else t.get("free", 0)))
	for key: String in ["chunks", "animals", "things"]:
		_put(key, str(t[key]))


func _show_parts(t: Dictionary) -> void:
	var all: Dictionary = t.work.duplicate()
	all[PerfPanel.DRAW] = t.drawing
	all[PerfPanel.ENGINE] = t.engine
	all[PerfPanel.REST] = t.wait
	var named := _parts.map(func(p: Array) -> float: return _sum(all, p[1]))
	var rest: float = all.values().reduce(func(sum: float, ms: float) -> float: return sum + ms, 0.0) \
		- named.reduce(func(sum: float, ms: float) -> float: return sum + ms, 0.0)
	named[_parts.find_custom(func(p: Array) -> bool: return p[0] == REST)] = maxf(rest, 0.0)
	_show_bars(_bars, named, LEAST_MS, _ms)


func _most_freezes() -> int:
	return FREEZES if _halves.vertical else FREEZES_BESIDE


## The freezes `list` (PerfPanel.freezes), as many as there is room for; laid out anew only when they are others.
func _show_freezes(list: Array) -> void:
	_freezes_told = list
	var shown := list.slice(0, _most_freezes())
	if shown == _freezes_shown and _freezes.get_child_count() > 0:
		return
	_freezes_shown = shown.duplicate(true)
	_show_long_rows(_freezes, shown.map(func(f: Dictionary) -> Array: return [f.at, f.ms, f.more, f.parts.map(name_of)]))


static func _of_top(ms: PackedFloat32Array) -> PackedFloat32Array:
	var out := ms.duplicate()
	for i in out.size():
		out[i] /= TOP
	return out


static func _ms(n: float) -> String:
	return Lang.f("[load_ms]", [roundi(n)]) if n >= 20.0 else Lang.f("[stats_ms]", [n])


## The name here of part `part` of a frame.
static func name_of(part: String) -> String:
	for p: Array in PARTS:
		if part in p[1]:
			return p[0]
	return REST


## How a game of `fps` frames a second goes.
static func state_of(fps: float) -> int:
	var full := minf(FULL, Engine.max_fps) if Engine.max_fps > 0 else FULL
	return SMOOTH if fps >= full * FAST else (UNEVEN if fps >= full * HALF else SLOW)
