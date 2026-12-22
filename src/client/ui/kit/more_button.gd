extends Button
## The button «…» of a row of buttons (UI kit, the owner's pick 2026-12-22): the rarer things to do, which would crowd
## the row, each with its name in a HoldList over the button. The list opens as the button is pressed: the finger
## slides to a row and lets go there, or lets go on the button, and a tap picks one. What cannot be undone asks first:
## the row turns red, the list stays, and the next tap on that row does it. A press anywhere else, or on the button
## again, closes the list, and so does the button's going out of sight.
##
## The owner gives `rows` (asked each time the list opens) and the HUD's layer the list lies in, over its window
## (`layer`). In the gallery's «Lists».

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const ButtonTips := preload("res://src/client/ui/button_tips.gd")

## The list opened.
signal opened

## The room between the button and its list, UI px.
const GAP := 4

## What the list offers now: [picture, name, what it does (a Callable)] each, the last nearest the finger; a fourth
## part, words, makes the row ask for a second tap with them.
var rows := Callable()
var layer: Control
## The list, null while it is closed.
var list: HoldList
## The rows the list shows, as `rows` gave them.
var _given := []


func _init() -> void:
	icon = UiStyle.centred(UiStyle.icon("more"))
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "[more_to_do]"
	custom_minimum_size = Vector2(30, 30)
	# A finger held on it holds the list open, not the button's tip.
	set_meta(ButtonTips.OWN_HOLD, true)
	TabRow.light(self, false)
	visibility_changed.connect(_hidden)
	tree_exiting.connect(close)


func _hidden() -> void:
	if not is_visible_in_tree():
		close()


## The finger's own press opens the list, not the mouse's one the engine makes of it: the list follows that finger.
func _gui_input(event: InputEvent) -> void:
	var finger := -1
	if event is InputEventScreenTouch and event.pressed:
		finger = event.index
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		finger = HoldList.MOUSE
	if finger == -1 or disabled:
		return
	if list != null:
		close()
		return
	open()
	if list != null:
		list.follow(finger, self)


## A press off the list and the button closes the list.
func _input(event: InputEvent) -> void:
	if list == null or not (event is InputEventScreenTouch or event is InputEventMouseButton) or not event.pressed:
		return
	for c: Control in [list, self]:
		if Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform_with_canvas().affine_inverse() * event.position):
			return
	close()


func open() -> void:
	close()
	_given = rows.call() if rows.is_valid() else []
	if _given.is_empty() or layer == null:
		return
	list = HoldList.new()
	for i in _given.size():
		list.add_row(_given[i][0], _given[i][1], i)
	list.picked.connect(_picked)
	list.left.connect(close)
	layer.add_child(list)
	# As large as the button is drawn (a window that does not fit its screen is drawn smaller), over it from its left edge.
	var drawn := get_global_transform().get_scale() / layer.get_global_transform().get_scale()
	list.scale = drawn
	list.reset_size()
	_place()
	_light(true)
	opened.emit()


## Over the button from its left edge, within the layer.
func _place() -> void:
	var at := layer.get_global_transform().affine_inverse() * get_global_rect().position
	var room := layer.size - list.size * list.scale
	at.y -= (list.size.y + GAP) * list.scale.y
	list.position = at.clamp(Vector2.ZERO, room.max(Vector2.ZERO)).floor()


func close() -> void:
	if list == null:
		return
	list.queue_free()
	list = null
	_light(false)


func _light(on: bool) -> void:
	TabRow.light(self, on)
	TabRow.dark_icon(self, on)


## Row `i` was picked: done at once, or (one that asks) the second time.
func _picked(i: int) -> void:
	if _given[i].size() > 3 and list.asked != i:
		list.ask_row(i, _given[i][3])
		list.reset_size()
		_place()
		return
	var action: Callable = _given[i][2]
	close()
	action.call()
