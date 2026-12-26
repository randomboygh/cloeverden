extends VBoxContainer
## «Нагрузка сервера»: how the server keeps up, a page of its window (HostScreen; 2п item 5, decision 227) opened by its line
## on the tab «Сервер» (LoadRow), as ServerLoad.told says it: the last minutes second by second with the long ticks marked,
## what the time goes on, the long ticks and what took them, the players (ping, traffic, what they cost), the traffic, the
## memory and the world held, the saves. The rows stand where they are whatever the numbers, so nothing jumps; HostScreen
## gives it the numbers at every look (`show_load`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LoadRow := preload("res://src/client/ui/load_row.gd")

const WIDTH := Kit.ROW
## How the server stands, by LoadRow.state_of.
const WORDS := ["[load_plenty]", "[load_near]", "[load_behind]"]
## A tick from which on it is a long one, ms (ServerLoad.SLOW_US).
const LONG := 50
## The steps of a tick as they are named here: [name, ServerLoad.STEPS it is of].
const STEPS := [["[load_wildlife]", ["wildlife"]], ["[load_players]", ["players"]], ["[load_requests]", ["requests"]],
	["[load_sending]", ["sending"]], ["[load_world]", ["world"]], ["[load_things]", ["things"]],
	["[load_weather]", ["clock", "storms", "fires"]], ["[load_saving]", ["saving"]]]
## The columns of the players' table: [head, width].
const COLUMNS := [["[load_ping]", 58], ["[load_traffic]", 72], ["[load_share]", 76]]
## Parts of a long tick that are named.
const LONG_PARTS := 2
## The minutes of the graph (ServerLoad.KEPT).
const KEPT_MINUTES := 5
const LINE_H := 15
const PLAYER_H := 18
## The width of a step's number and the least of its bar, which has the room between its name and the number.
const NUMBER_WIDTH := 40
const BAR_WIDTH := 60
## A step's bar is as long as its share of the greatest one, or of this much when none takes as much.
const BAR_LEAST := 0.1

var _lamp: ColorRect
var _state: Label
var _load: Label
var _graph: Graph
var _bars: Array[Bar] = []
var _numbers: Array[Label] = []
var _long: GridContainer
var _long_shown: Variant = null
var _players: VBoxContainer
var _players_shown: Variant = null
var _values := {}


## The last seconds, a column each, the newest on the right: how much of it the server worked, in the colour of that; red over
## it where a tick was a long one. The columns stand on a scale of a quarter, a half or the whole, as the greatest asks.
class Graph extends Control:
	const HIGH := 58
	const PAD := 4
	const SCALES := [0.25, 0.5, 1.0]
	const SECONDS := KEPT_MINUTES * 60
	var _shares := PackedByteArray()
	var _ticks := PackedByteArray()

	func _init() -> void:
		custom_minimum_size = Vector2(WIDTH, HIGH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_load(t: Dictionary) -> void:
		_shares = t.graph
		_ticks = t.ticks_ms
		queue_redraw()

	func _draw() -> void:
		draw_style_box(UiStyle.well(), Rect2(Vector2.ZERO, size))
		var most := 0.0
		for v in _shares:
			most = maxf(most, v / 255.0)
		var top: float = SCALES[SCALES.find_custom(func(s: float) -> bool: return most <= s)]
		var high := size.y - 2 * PAD - 4
		var foot := size.y - PAD
		for part in [0.5, 1.0]:
			draw_rect(Rect2(PAD + 2, foot - roundf(high * part), size.x - 2 * PAD - 4, 1), Color(UiStyle.MUTED, 0.18))
		var step := (size.x - 2 * PAD - 4) / SECONDS
		var first := SECONDS - _shares.size()
		for i in _shares.size():
			var share := _shares[i] / 255.0
			var tall := maxf(1.0, roundf(high * share / top))
			var x := floorf((first + i) * step)
			draw_rect(Rect2(PAD + 2 + x, foot - tall, floorf((first + i + 1) * step) - x, tall), LoadRow.COLORS[LoadRow.of_load(share)])
			if _ticks[i] >= LONG:
				draw_rect(Rect2(PAD + 1 + x, foot - high - 2, 3, 3), UiStyle.DANGER)
		var f := UiStyle.font()
		var at := Vector2(PAD + 6, PAD + 4 + f.get_ascent(UiStyle.FONT_SIZE))
		draw_string_outline(f, at, LoadRow.percent(top), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.WELL)
		draw_string(f, at, LoadRow.percent(top), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.MUTED)


## A step's bar.
class Bar extends Control:
	var _part := 0.0

	func _init() -> void:
		custom_minimum_size.x = BAR_WIDTH
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_part(part: float) -> void:
		_part = clampf(part, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var y := floorf((size.y - 6) * 0.5)
		draw_rect(Rect2(0, y, size.x, 6), UiStyle.WELL)
		draw_rect(Rect2(0, y, ceilf(size.x * _part), 6), UiStyle.ACCENT)


func _init() -> void:
	add_theme_constant_override("separation", 6)
	add_child(Kit.gap(2.0))
	var head := Kit.row(8)
	_lamp = LoadRow.lamp()
	head.add_child(_lamp)
	_state = UiStyle.label("[load_measuring]")
	_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_state)
	_load = UiStyle.label("")
	head.add_child(_load)
	add_child(head)
	_graph = Graph.new()
	add_child(_graph)
	var axis := Kit.row(4)
	var from := Kit.caption(Lang.f("[load_ago]", [KEPT_MINUTES]))
	from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	axis.add_child(from)
	axis.add_child(Kit.caption("[load_now]"))
	add_child(axis)
	_group([["most", "[load_most]"], ["ticks", "[load_ticks]"]])
	add_child(Kit.section("gauge", "", "[load_at_what]"))
	var steps := _table(6)
	for s: Array in STEPS:
		_step(s[0], steps)
	add_child(steps)
	add_child(Kit.section("warning", "", "[load_long_ticks]"))
	add_child(Kit.note("[load_tick_note]", WIDTH))
	_long = _table(8)
	add_child(_long)
	add_child(Kit.section("person", "", "[players]"))
	_players = Kit.column(0)
	add_child(_players)
	add_child(Kit.section("server", "", "[load_net]"))
	_group([["sent", "[load_sent]"], ["got", "[load_got]"]])
	add_child(Kit.section("map_layers", "", "[load_world_memory]"))
	_group([["memory", ""], ["chunks", "[load_chunks]"], ["animals", "[load_animals]"], ["things", "[load_things_set]"]])
	add_child(Kit.section("chest", "", "[load_saving]"))
	_group([["saved", "[load_last_save]"], ["saves", "[load_saves]"]])


func _group(lines: Array) -> void:
	var box := Kit.column(2)
	for l: Array in lines:
		_line(l[0], l[1], box)
	add_child(box)


## A line of `box`: name `text`, and the number `key` on the right (`_put`).
func _line(key: String, text: String, box: Control) -> void:
	var row := Kit.row(6)
	row.custom_minimum_size.y = LINE_H
	var name_label := Kit.caption(text)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	var value := UiStyle.label("", UiStyle.INK)
	row.add_child(value)
	box.add_child(row)
	_values[key] = [name_label, value]


func _put(key: String, text: String, color := UiStyle.INK) -> void:
	var l: Label = _values[key][1]
	l.text = text
	l.add_theme_color_override("font_color", color)


## Rows of three columns, each as wide as it needs, `gap` between them.
static func _table(gap: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", 2)
	return g


## The first cell of a table's row, which makes it as tall as the other lines are.
static func _first(text: String) -> Label:
	var l := Kit.caption(text)
	l.custom_minimum_size.y = LINE_H
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _step(text: String, table: GridContainer) -> void:
	table.add_child(_first(text))
	var bar := Bar.new()
	table.add_child(bar)
	_bars.append(bar)
	var number := UiStyle.label("", UiStyle.INK)
	number.custom_minimum_size.x = NUMBER_WIDTH
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	table.add_child(number)
	_numbers.append(number)


## Shows `t` (ServerLoad.told); with {}, nothing told, what it showed stays.
func show_load(t: Dictionary) -> void:
	if t.is_empty():
		return
	var state := LoadRow.state_of(t)
	_lamp.color = LoadRow.COLORS[state]
	_state.text = WORDS[state] if LoadRow.known(t) else "[load_measuring]"
	_load.text = LoadRow.percent(t.load) if LoadRow.known(t) else ""
	_graph.show_load(t)
	_put("most", LoadRow.percent(t.most))
	_put("ticks", str(roundi(t.ticks)), LoadRow.COLORS[LoadRow.of_ticks(t.ticks)] if LoadRow.known(t) and LoadRow.of_ticks(t.ticks) != LoadRow.PLENTY else UiStyle.INK)
	var shares := STEPS.map(func(s: Array) -> float:
		return s[1].reduce(func(sum: float, step: String) -> float: return sum + t.steps.get(step, 0.0), 0.0))
	for i in STEPS.size():
		_bars[i].show_part(shares[i] / maxf(BAR_LEAST, shares.max()))
		_numbers[i].text = LoadRow.percent(shares[i])
	_show_long(t)
	_show_players(t.players)
	_put("sent", Lang.f("[load_speed_all]", [speed(t.sent), volume(t.sent_all)]))
	_put("got", Lang.f("[load_speed_all]", [speed(t.got), volume(t.got_all)]))
	(_values.memory[0] as Label).text = "[load_memory_free]" if t.memory < 0 else ("[load_memory_shared]" if t.shared else "[load_memory]")
	_put("memory", volume(t.memory if t.memory >= 0 else t.get("free", 0)))
	for key: String in ["chunks", "animals", "things"]:
		_put(key, str(t[key]))
	var s: Dictionary = t.save
	_put("saved", "[load_not_saved]" if s.is_empty() else ("–" if s.ago < 0.0 else Lang.f("[load_save_ago]", [span(s.ago), s.ms])))
	var failed: int = s.get("failed", 0)
	_put("saves", str(s.get("count", 0)) if failed == 0 else Lang.f("[load_saves_failed]", [s.count, failed]),
		UiStyle.DANGER if failed > 0 else UiStyle.INK)


func _show_long(t: Dictionary) -> void:
	if t.slow == _long_shown:
		return
	_long_shown = t.slow.duplicate(true)
	Kit.clear(_long)
	if t.slow.is_empty():
		_long.add_child(Kit.caption("[load_no_long]"))
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	for i in range(t.slow.size() - 1, -1, -1):
		var tick: Dictionary = t.slow[i]
		var at := int(tick.at) + bias
		_long.add_child(_first("%02d:%02d" % [at / 3600 % 24, at / 60 % 60]))
		_long.add_child(UiStyle.label(Lang.f("[load_ms]", [roundi(tick.ms)]) + (" ×%d" % (tick.more + 1) if tick.more > 0 else ""), UiStyle.DANGER))
		var why := Kit.caption(", ".join(tick.parts.slice(0, LONG_PARTS).map(func(p: Array) -> String: return Lang.t(name_of(p[0])))))
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.clip_text = true
		why.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_long.add_child(why)


func _show_players(players: Array) -> void:
	var rows := players.map(func(p: Array) -> Array:
		return [p[1], p[2], speed(p[3]), LoadRow.percent(p[4])])
	if rows == _players_shown:
		return
	_players_shown = rows
	Kit.clear(_players)
	if rows.is_empty():
		_players.add_child(Kit.caption("[nobody_yet]"))
		return
	var head := Kit.row(0)
	head.alignment = BoxContainer.ALIGNMENT_END
	for c: Array in COLUMNS:
		head.add_child(_cell(c[0], UiStyle.MUTED, c[1]))
	_players.add_child(head)
	for r: Array in rows:
		var row := Kit.row(0)
		row.custom_minimum_size.y = PLAYER_H
		var l := UiStyle.label(r[0])
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(_cell(Lang.f("[load_ms]", [r[1]]) if r[1] >= 0 else "–", LoadRow.ping_color(r[1]), COLUMNS[0][1]))
		row.add_child(_cell(r[2], UiStyle.INK, COLUMNS[1][1]))
		row.add_child(_cell(r[3], UiStyle.INK, COLUMNS[2][1]))
		_players.add_child(row)


static func _cell(text: String, color: Color, width: float) -> Label:
	var l := UiStyle.label(text, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = width
	return l


## The name here of step `step` (ServerLoad.STEPS).
static func name_of(step: String) -> String:
	for s: Array in STEPS:
		if step in s[1]:
			return s[0]
	return step


## `n` bytes a second.
static func speed(n: float) -> String:
	return Lang.f("[load_kb_s]", [str(roundi(n / 1024.0))])


## `n` bytes.
static func volume(n: int) -> String:
	return Lang.f("[world_file_mb]", [str(roundi(n / 1048576.0))]) if n >= 1048576 else Lang.f("[load_kb]", [str(ceili(n / 1024.0))])


## `s` seconds in words.
static func span(s: float) -> String:
	return Lang.f("[s]", [int(s)]) if s < 60.0 else Lang.f("[min]", [int(s / 60.0)])
