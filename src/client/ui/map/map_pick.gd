extends PanelContainer
## What is marked under a finger on the whole map when it is more than one thing (MapView.tap): a row for each, its picture,
## its name and a word of what is known of it, and last a new marker there. `picked` tells the row's number.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const MapSearch := preload("res://src/client/ui/map/map_search.gd")

## The most rows: the topmost ones.
const MOST := 40

signal picked(i: int)

var _list: VBoxContainer
var _scroll: ScrollContainer
var _head: HBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := Kit.column(4)
	add_child(box)
	_head = Kit.section("map_layers", "", "[several_things_here]")
	box.add_child(_head)
	_list = Kit.column(2)
	_scroll = Kit.scroll(_list, false)
	box.add_child(_scroll)


## Shows rows `rows` ([picture, name, a note] each) and the new marker's.
func open(rows: Array) -> void:
	Kit.clear(_list)
	for i in mini(rows.size(), MOST):
		_list.add_child(MapSearch.row_of(rows[i].slice(0, 3), func() -> void: picked.emit(i)))
	_list.add_child(MapSearch.row_of([UiStyle.icon("plus"), "[new_marker_here]", ""], func() -> void: picked.emit(-1)))
	_scroll.scroll_vertical = 0
	visible = true


## The list as high as its rows, `tall` for the whole window at the most.
func fit_in(tall: float) -> void:
	var rest := _head.get_combined_minimum_size().y + 4 + get_theme_stylebox("panel").get_minimum_size().y
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, tall - rest)
