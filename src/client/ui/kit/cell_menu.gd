extends "res://src/client/ui/kit/hold_menu.gd"
## The menu a held cell opens (the user's pick of 2026-12-29): a stack of the bag or of a chest, a slot of the hotbar, a
## recipe. It is a HoldMenu that stands by the cell. The window whose cell it is says what the menu holds (`says`: [head,
## rows] as HoldMenu's, [] once the thing is gone) and does what is picked (`does`, the row's id). It lies over every window
## and closes as its cell goes out of sight.

const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")

var _cell: Control
var _says := Callable()
var _does := Callable()
var _now := []
var _mode := false


## Opens the menu by `cell`, the finger `finger` still down on it (-1 none).
func show_by(cell: Control, says: Callable, does: Callable, finger := -1) -> void:
	close()
	_says = says
	_does = does
	_now = says.call()
	if _now.is_empty():
		return
	_cell = cell
	_mode = game.controls.mode().on
	move_to_front()
	open_menu(cell.get_global_transform_with_canvas() * (cell.size * 0.5), finger)
	list.home = cell.get_global_rect()
	# The list the cell stands in scrolls no more with this finger: it slides over the menu now.
	var over := cell.get_parent()
	while finger != -1 and over != null:
		var drag = DragScroll.of(over) if over is ScrollContainer else null
		if drag != null:
			drag.drop_finger()
		over = over.get_parent()


func close() -> void:
	super()
	_cell = null


func _in_mode() -> bool:
	return _mode


func stands() -> bool:
	if not is_instance_valid(_cell) or not _cell.is_visible_in_tree():
		return false
	_now = _says.call()
	return not _now.is_empty()


func head() -> Array:
	return _now[0]


func rows() -> Array:
	return _now[1]


func act(id: String) -> void:
	_does.call(id)


func _place() -> void:
	var hud: Control = get_parent()
	var at := hud.get_global_transform().affine_inverse() * _cell.get_global_rect()
	list.stand(at, Rect2(Vector2.ZERO, hud.size).grow(-EDGE), [HoldList.OVER, HoldList.UNDER, HoldList.RIGHT, HoldList.LEFT])
