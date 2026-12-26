extends VBoxContainer
## What a page on a load is made of, the server's (LoadPage) and the game's own (StatsPage): a lamp with a verdict and a number,
## the graph of the last minutes, lines of a name and a number, the bars of what the time goes on, the list of what took
## longest. The rows stand where they are whatever the numbers, so nothing jumps while they are looked at.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")

const WIDTH := Kit.ROW
const LINE_H := 15
const LINE_GAP := 2
## Between the parts.
const GAP := 6
## The width of a bar's number and the least of the bar, which has the room between its name and the number.
const NUMBER_WIDTH := 40
const BAR_WIDTH := 60
const LAMP := 8
## The minutes of the graph.
const MINUTES := 5
## Parts of what took long that are named.
const LONG_PARTS := 2

var _lamp: ColorRect
var _state: Label
var _number: Label
var _graph: Graph
var _values := {}
## Where the next part of the page goes: the page itself, or a column of it.
var _into: Control = self


func _init() -> void:
	add_theme_constant_override("separation", GAP)


## The last seconds, a column each, the newest on the right: how tall (of 1, the whole height), in what colour, how much taller
## it was for a moment (paler over the column) and whether a red mark stands over it. `lines` go across it: [how high, what is
## written under it].
class Graph extends Control:
	const HIGH := 58
	const PAD := 4
	const SECONDS := MINUTES * 60
	var lines: Array = []
	var _columns := PackedFloat32Array()
	var _over := PackedFloat32Array()
	var _colors: Array = []
	var _marks: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(WIDTH, HIGH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_columns(columns: PackedFloat32Array, colors: Array, marks: Array, over := PackedFloat32Array()) -> void:
		_columns = columns
		_colors = colors
		_marks = marks
		_over = over
		queue_redraw()

	func _draw() -> void:
		draw_style_box(UiStyle.well(), Rect2(Vector2.ZERO, size))
		var high := size.y - 2 * PAD - 4
		var foot := size.y - PAD
		for l: Array in lines:
			draw_rect(Rect2(PAD + 2, foot - roundf(high * l[0]), size.x - 2 * PAD - 4, 1), Color(UiStyle.MUTED, 0.18))
		var step := (size.x - 2 * PAD - 4) / SECONDS
		var first := SECONDS - _columns.size()
		for i in _columns.size():
			var tall := maxf(1.0, roundf(high * minf(1.0, _columns[i])))
			var x := floorf((first + i) * step)
			var wide := floorf((first + i + 1) * step) - x
			if not _over.is_empty():
				var more := roundf(high * minf(1.0, _over[i])) - tall
				if more > 0.0:
					draw_rect(Rect2(PAD + 2 + x, foot - tall - more, wide, more), Color(_colors[i], 0.35))
			draw_rect(Rect2(PAD + 2 + x, foot - tall, wide, tall), _colors[i])
			if _marks[i]:
				draw_rect(Rect2(PAD + 1 + x, foot - high - 2, 3, 3), UiStyle.DANGER)
		var f := UiStyle.font()
		for l: Array in lines:
			if l[1] != "":
				var at := Vector2(PAD + 6, foot - roundf(high * l[0]) + 2 + f.get_ascent(UiStyle.FONT_SIZE))
				draw_string_outline(f, at, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.WELL)
				draw_string(f, at, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.MUTED)


## A bar of what a part takes.
class Bar extends Control:
	var _part := 0.0
	var _color := UiStyle.ACCENT

	func _init(color := UiStyle.ACCENT) -> void:
		_color = color
		custom_minimum_size.x = BAR_WIDTH
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_part(part: float) -> void:
		_part = clampf(part, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var y := floorf((size.y - 6) * 0.5)
		draw_rect(Rect2(0, y, size.x, 6), UiStyle.WELL)
		draw_rect(Rect2(0, y, ceilf(size.x * _part), 6), _color)


## The head of the page: the lamp, the verdict and the number, `words` till the first is known; the graph under it with its
## minutes.
func _head(words: String) -> void:
	_into.add_child(Kit.gap(2.0))
	var head := Kit.row(8)
	_lamp = lamp()
	head.add_child(_lamp)
	_state = UiStyle.label(words)
	_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# However long in some language, it does not make the page wider.
	_state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_state)
	_number = UiStyle.label("")
	head.add_child(_number)
	_into.add_child(head)
	_graph = Graph.new()
	_into.add_child(_graph)
	var axis := Kit.row(4)
	var from := Kit.caption(Lang.f("[load_ago]", [MINUTES]))
	from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	axis.add_child(from)
	axis.add_child(Kit.caption("[load_now]"))
	_into.add_child(axis)


## Lines of [key, name], each with the number `key` on its right (`_put`).
func _group(lines: Array) -> void:
	var box := Kit.column(LINE_GAP)
	for l: Array in lines:
		_line(l[0], l[1], box)
	_into.add_child(box)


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
	g.add_theme_constant_override("v_separation", LINE_GAP)
	return g


## The first cell of a table's row, which makes it as tall as the other lines are.
static func _first(text: String) -> Label:
	var l := Kit.caption(text)
	l.custom_minimum_size.y = LINE_H
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## A row of `table` with a bar: its [bar, number].
static func _bar(text: String, table: GridContainer, color := UiStyle.ACCENT) -> Array:
	table.add_child(_first(text))
	var bar := Bar.new(color)
	table.add_child(bar)
	var number := UiStyle.label("", UiStyle.INK)
	number.custom_minimum_size.x = NUMBER_WIDTH
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	table.add_child(number)
	return [bar, number]


## Shows `numbers` on the rows `bars` (`_bar`), each bar as long as its part of the greatest number, or of `least` when none is
## as great; `written` says a number.
static func _show_bars(bars: Array, numbers: Array, least: float, written: Callable) -> void:
	for i in bars.size():
		(bars[i][0] as Bar).show_part(numbers[i] / maxf(least, numbers.max()))
		(bars[i][1] as Label).text = written.call(numbers[i])


static func _sum(of: Dictionary, keys: Array) -> float:
	return keys.reduce(func(sum: float, key: String) -> float: return sum + of.get(key, 0.0), 0.0)


## Fills `table` with what took long, a row of `rows` each: [unix time, ms, others soon after it, what took most of it (names,
## the most first)]. Of the names stand those that fit the row whole, the first in any case.
static func _show_long_rows(table: GridContainer, rows: Array) -> void:
	Kit.clear(table)
	if rows.is_empty():
		table.add_child(_first("[load_no_long]"))
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	var times := rows.map(func(r: Array) -> String: return Measure.clock_at(int(r[0]) + bias))
	var longs := rows.map(func(r: Array) -> String: return Lang.f("[load_ms]", [roundi(r[1])]) + (" ×%d" % (r[2] + 1) if r[2] > 0 else ""))
	var room := WIDTH - 2 * table.get_theme_constant("h_separation")
	for column: Array in [times, longs]:
		room -= ceili(column.map(UiStyle.text_width).max() if not column.is_empty() else 0.0)
	for i in rows.size():
		table.add_child(_first(times[i]))
		table.add_child(UiStyle.label(longs[i], UiStyle.DANGER))
		var why := ""
		for part: String in rows[i][3].slice(0, LONG_PARTS):
			var more := why + (", " if why != "" else "") + Lang.t(part)
			if why == "" or UiStyle.text_width(more) <= room:
				why = more
		var words := Kit.caption(why)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.clip_text = true
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		table.add_child(words)


## The lines on the saves: `s` as ServerStore.told and SaveGame.told say them, {} for a world not saved.
func _show_save(s: Dictionary) -> void:
	_put("saved", "[load_not_saved]" if s.is_empty() else ("–" if s.ago < 0.0 else Lang.f("[load_save_ago]", [span(s.ago), s.ms])))
	var failed: int = s.get("failed", 0)
	_put("saves", str(s.get("count", 0)) if failed == 0 else Lang.f("[load_saves_failed]", [s.count, failed]),
		UiStyle.DANGER if failed > 0 else UiStyle.INK)


## A square that is lit in the colour of how it goes.
static func lamp() -> ColorRect:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(LAMP, LAMP)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func percent(share: float) -> String:
	return "<1%" if share > 0.0 and share < 0.005 else "%d%%" % roundi(share * 100.0)


## `n` bytes a second.
static func speed(n: float) -> String:
	return Lang.f("[load_kb_s]", [str(roundi(n / 1024.0))])


## `n` bytes.
static func volume(n: int) -> String:
	return Lang.f("[world_file_mb]", [str(roundi(n / 1048576.0))]) if n >= 1048576 else Lang.f("[load_kb]", [str(ceili(n / 1024.0))])


## `s` seconds in words.
static func span(s: float) -> String:
	return Lang.f("[s]", [int(s)]) if s < 60.0 else Lang.f("[min]", [int(s / 60.0)])
