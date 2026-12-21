extends ScrollContainer
## A row of the UI kit (kit.gd) that scrolls sideways when its cells do not fit the width it
## is given, rather than widening the window or wrapping onto more lines: the crafting tab's
## «Краситель» colours. Put the cells into `cells`. A finger (or the mouse) dragged along the
## row moves it, over its cells too, and a turn of the wheel over it does; a thin bar under
## the cells (BAR_GAP below them) shows only while the row scrolls. Once the finger drags, the
## press of every button in the row is let go (DragScroll._let_go), so the lift presses none.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")

## How far a finger goes before the touch is a drag, in UI pixels (as DragScroll's).
const DEADZONE := 8.0
## How far one notch of the wheel moves the row, in UI pixels.
const WHEEL_STEP := 24

## The owner's cells go here.
var cells: HBoxContainer
## Whether the last touch dragged the row.
var dragged := false
## The finger (or -2 for the mouse) holding the row, -1 for none; its x where it took hold
## and the scroll then.
var _finger := -1
var _from := 0.0
var _scroll_from := 0
var _room: MarginContainer


func _init(gap := 4) -> void:
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room = MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_room.add_theme_constant_override(side, 0)
	add_child(_room)
	cells = HBoxContainer.new()
	cells.add_theme_constant_override("separation", gap)
	_room.add_child(cells)
	var bar := get_h_scroll_bar()
	bar.visibility_changed.connect(_on_bar)
	gui_input.connect(_on_input)


## Whether the row's cells are more than its width (the bar shows); never out of sight.
func scrolls() -> bool:
	return is_visible_in_tree() and get_h_scroll_bar().visible


## Scrolls the row so that cell `i` is in sight (as little as it takes).
func show_cell(i: int) -> void:
	if i < 0 or i >= cells.get_child_count():
		return
	var cell := cells.get_child(i) as Control
	if cell == null:
		return
	var left := roundi(cell.position.x)
	var right := roundi(cell.position.x + cell.size.x)
	if left < scroll_horizontal:
		scroll_horizontal = left
	elif right > scroll_horizontal + roundi(size.x):
		scroll_horizontal = right - roundi(size.x)


func _on_bar() -> void:
	# BAR_GAP between the cells and the bar, only while it shows.
	_room.add_theme_constant_override("margin_bottom", UiStyle.BAR_GAP if get_h_scroll_bar().visible else 0)


## The wheel over the row moves it (up and down as well as sideways); the engine's own touch
## drag is turned off (this one does it).
func _on_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b == null:
		return
	if b.button_index == MOUSE_BUTTON_LEFT:
		if DisplayServer.is_touchscreen_available():
			accept_event()
		return
	if not b.pressed or not scrolls():
		return
	var by := 0
	match b.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
			by = -1
		MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
			by = 1
		_:
			return
	accept_event()
	scroll_horizontal += roundi(by * WHEEL_STEP * (b.factor if b.factor > 0.0 else 1.0))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_finger = -1
		return
	var index := -1
	var pos := Vector2.ZERO
	var press := false
	var release := false
	if event is InputEventScreenTouch:
		index = event.index
		pos = event.position
		press = event.pressed
		release = not event.pressed
	elif event is InputEventScreenDrag:
		index = event.index
		pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		index = -2
		pos = event.position
		press = event.pressed
		release = not event.pressed
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		index = -2
		pos = event.position
	else:
		return
	var x := (get_global_transform_with_canvas().affine_inverse() * pos).x
	if press:
		if _finger == -1 and scrolls() and _on(pos) and not DragScroll._held_by_control(self, pos):
			_finger = index
			_from = x
			_scroll_from = scroll_horizontal
			dragged = false
	elif release:
		if index == _finger:
			_finger = -1
	elif index == _finger:
		if not dragged and absf(x - _from) > DEADZONE:
			dragged = true
			DragScroll._let_go(self)
			# The drag starts where the finger is, not with a jump of the deadzone.
			_from = x
		if dragged:
			scroll_horizontal = _scroll_from - roundi(x - _from)


func _on(pos: Vector2) -> bool:
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * pos
	return Rect2(Vector2.ZERO, size).has_point(p)
