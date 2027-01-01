extends PanelContainer
## The search of the whole map (queue 2аг line 21), a small window opened by the glass down its right side (MapView): the
## deposits seen (Deposits), a row for each kind with how many places are known and how far the nearest is, then the
## player's markers, the places discovered and the names of the land, the nearest first. The field over them leaves
## the rows whose name has the words (PullSearch.haystack: in the language of the game, in English). `picked` tells the row
## pressed; MapView shows it: a kind of deposit is then alone on both maps (Minimap.find), of anything else its window opens.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")

const ROW_W := 216
const ROW_H := 28
const PIC := 18
## The kinds of rows, in the window's order: [kind, its strip's icon, its strip's title].
const PARTS := [["deposit", "map_ore", "[map_shows_deposits]"], ["marker", "flag", "[map_shows_markers]"],
	["place", "map_place", "[map_shows_places]"], ["name", "map_name", "[map_shows_names]"]]
## The most rows made of one kind: the nearest.
const ROWS_MOST := 40

## The row of `kind` (PARTS) that stands for `what` was pressed.
signal picked(kind: String, what: Variant)

## What may be found: {kind: [[picture, name, a note, cells away, what]…]}.
var _all := {}
var _field: LineEdit
var _list: VBoxContainer
var _scroll: ScrollContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := Kit.column(4)
	add_child(box)
	_field = Kit.field("[search]", ROW_W)
	_field.clear_button_enabled = true
	_field.add_theme_icon_override("clear", UiStyle.icon("close"))
	_field.text_changed.connect(func(_t: String) -> void: _fill())
	_field.text_submitted.connect(func(_t: String) -> void: _field.release_focus())
	box.add_child(_field)
	_list = Kit.column(4)
	_scroll = Kit.scroll(_list, false)
	box.add_child(_scroll)


## Shows the window over `all` (see `_all`), the field empty.
func open(all: Dictionary) -> void:
	_all = all
	for kind: String in _all:
		_all[kind].sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	_field.text = ""
	visible = true
	_fill()


func close() -> void:
	visible = false
	if _field.has_focus():
		_field.release_focus()


## The list as high as its rows, `tall` for the whole window at the most.
func fit_in(tall: float) -> void:
	var rest := Kit.FIELD_H + 4 + get_theme_stylebox("panel").get_minimum_size().y
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, tall - rest)


## The words changed: the rows are made anew. MapView lays the window out again (`resized` tells it).
func _fill() -> void:
	Kit.clear(_list)
	var words := _field.text.strip_edges().to_lower()
	var none := true
	for part: Array in PARTS:
		var rows: Array = _all.get(part[0], []).filter(func(r: Array) -> bool:
			return words == "" or PullSearch.haystack(r[1]).contains(words))
		if rows.is_empty():
			continue
		none = false
		_list.add_child(Kit.section(part[1], "", part[2]))
		for r: Array in rows.slice(0, ROWS_MOST):
			_list.add_child(_row(part[0], r))
	if none:
		_list.add_child(Kit.note("[nothing_found]" if words != "" else "[deposits_come_once_seen]", ROW_W))
	filled.emit()


## The rows were made anew: the window is to be laid out (MapView).
signal filled


func _row(kind: String, r: Array) -> Button:
	var b := row_of(r, func() -> void: picked.emit(kind, r[4]))
	b.set_meta("what", r[4])
	return b


## A row of [picture, name, a note, cells away (none: not told)], `action` done by a press.
static func row_of(r: Array, action: Callable) -> Button:
	var b := Kit.button("", action, ROW_W, ROW_H)
	var row := Kit.row(5)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -7
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic := TextureRect.new()
	pic.texture = r[0]
	pic.custom_minimum_size = Vector2(PIC, 0)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var name := UiStyle.label(r[1], UiStyle.INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# A player's own words are no key.
	if not Lang.is_key(r[1]):
		name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(name)
	if r[2] != "":
		row.add_child(UiStyle.label(r[2], UiStyle.MUTED))
	if r.size() > 3:
		row.add_child(UiStyle.label(Measure.distance(r[3] * WorldData.CELL), UiStyle.ACCENT))
	return b


## The rows of the deposits' marks `marks` (Deposits.marks) for a player at column `from`: one a kind.
static func deposit_rows(marks: Array, from: Vector2i) -> Array:
	var by := {}
	for m: Dictionary in marks:
		var far := Vector2(m.cell.x, m.cell.z).distance_to(Vector2(from))
		var r: Array = by.get(m.item, [])
		if r.is_empty():
			by[m.item] = [ItemIcons.of_item(m.item), Items.title(m.item), 1, far, m.item]
		else:
			r[2] += 1
			r[3] = minf(r[3], far)
	for r: Array in by.values():
		r[2] = "×%d" % r[2]
	return by.values()
