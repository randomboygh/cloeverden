extends PanelContainer
## A part of a page that answers a tap though it is no button by its look (a chip of the character's state, a skill's
## bar): `tapped` as the finger or the mouse lifts over it, so its owner can ask the page's DragScroll first whether that
## touch scrolled (take_tap). A finger held on it shows its hint as over a button (ButtonTips, by `cancel_tap`); the lift
## then does nothing. The wheel goes on to the page.

signal tapped

## How far past its edges it answers, in UI pixels: the gaps between chips or bars standing side by side are half the one's
## and half the other's, so a finger that comes down between two is not lost.
const REACH := 1.5

## The finger that went down on it (-2 the mouse), -1 for none or one forgotten.
var _down := -1
var _touch_ms := -100000


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


## Forgets the press on it: its lift does nothing.
func cancel_tap() -> void:
	_down = -1


func _has_point(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(REACH).has_point(at)


func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if touch != null:
		_touch_ms = Time.get_ticks_msec()
		_press(touch.index, touch.pressed, touch.position)
	elif click != null and click.button_index == MOUSE_BUTTON_LEFT:
		# The click the engine makes of a touch is the touch's.
		if click.device != InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec() - _touch_ms > 1000:
			_press(-2, click.pressed, click.position)
	else:
		return
	accept_event()


func _press(finger: int, down: bool, at: Vector2) -> void:
	if down:
		_down = finger
	elif finger == _down:
		_down = -1
		if _has_point(at):
			tapped.emit()
