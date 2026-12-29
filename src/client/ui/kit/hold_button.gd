extends Button
## A button that does its one thing by a tap and offers a list by a hold (UI kit, the owner's ask 2026-12-22): the
## finger (or the mouse's left button) held still on it for HOLD_MS opens a HoldList over it, slides to a row and lets
## go there, or lets go on the button and taps a row. A press anywhere else, or on the button again, closes the list,
## and so does the button's going out of sight. The bag's «Бросить» (how many); its states' button is a StateButton.
##
## The owner gives `rows` (asked each time the list opens) and `layer`, the control over its window the list lies in
## (the HUD), and hears `tapped` in place of `pressed`, which a hold ends with too.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Press := preload("res://src/client/common/press.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")

## The button was tapped, not held.
signal tapped
## The list's row `i` was picked.
signal chosen(i: int)

## How long a finger rests on the button before its list opens, ms (as the hotbar's hands, HandTools).
const HOLD_MS := Press.HOLD_MS
## The room between the button and its list, UI px.
const GAP := 4

## What the list offers now: [picture, name] each, the last nearest the finger; a third part, true, is what is on now.
var rows := Callable()
var layer: Control
## The list, null while it is closed.
var list: HoldList
## The finger down on the button (a touch's index, HoldList.MOUSE, -1 none), where and when it went down.
var _finger := -1
var _down_at := Vector2.ZERO
var _down_ms := 0
## This press opened or closed the list: its end is no tap.
var _used := false


func _init(picture: Texture2D = null, tip := "") -> void:
	icon = UiStyle.centred(picture) if picture != null else null
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_NONE
	tooltip_text = tip
	custom_minimum_size = Vector2(30, 30)
	set_meta(ButtonTips.OWN_HOLD, true)
	TabRow.frame(self)
	TabRow.light(self, false)
	visibility_changed.connect(_hidden)
	tree_exiting.connect(close)
	pressed.connect(_on_pressed)
	set_process(false)


func _hidden() -> void:
	if not is_visible_in_tree():
		close()


## The finger's own press starts the hold, not the mouse's one the engine makes of it: the list follows that finger.
func _gui_input(event: InputEvent) -> void:
	var real: bool = event.device != InputEvent.DEVICE_ID_EMULATION
	if event is InputEventScreenTouch or event is InputEventMouseButton and real and event.button_index == MOUSE_BUTTON_LEFT:
		_finger = -1
		Press.end(self)
		if event.pressed and not disabled:
			_used = list != null
			if list != null:
				close()
			else:
				_finger = event.index if event is InputEventScreenTouch else HoldList.MOUSE
				_down_at = event.position
				_down_ms = Time.get_ticks_msec()
				Press.begin(self, get_global_transform_with_canvas() * event.position)
		set_process(_finger != -1)
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion and real) and _finger != -1 \
			and event.position.distance_to(_down_at) > Press.SLIP:
		_finger = -1
		Press.end(self)
		set_process(false)


func _process(_delta: float) -> void:
	if _finger != -1 and Time.get_ticks_msec() - _down_ms >= HOLD_MS:
		var finger := _finger
		_finger = -1
		open()
		Press.end(self)
		if list != null:
			Press.done(self, layer.get("game"))
			_used = true
			list.follow(finger, self)
	if _finger == -1:
		set_process(false)


func _on_pressed() -> void:
	if not _used:
		tapped.emit()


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
	var given: Array = rows.call() if rows.is_valid() else []
	if given.is_empty() or layer == null:
		return
	list = HoldList.new()
	for i in given.size():
		list.add_row(given[i][0], given[i][1], i, given[i].size() > 2 and given[i][2])
	list.picked.connect(_picked)
	list.left.connect(close)
	layer.add_child(list)
	# As large as the button is drawn (a window that does not fit its screen is drawn smaller).
	list.scale = get_global_transform().get_scale() / layer.get_global_transform().get_scale()
	list.reset_size()
	# Over the button from its left edge, within the layer.
	var at := layer.get_global_transform().affine_inverse() * get_global_rect().position
	at.y -= (list.size.y + GAP) * list.scale.y
	list.position = at.clamp(Vector2.ZERO, (layer.size - list.size * list.scale).max(Vector2.ZERO)).floor()


func close() -> void:
	if list != null:
		list.queue_free()
		list = null


func _picked(i: int) -> void:
	close()
	chosen.emit(i)
