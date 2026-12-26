extends Button
## A button that works under any finger, not only the first one: Godot turns only the
## first touch into mouse clicks, which a plain Button needs, so jumping while the other
## thumb holds the joystick would do nothing. `held` reports pressing and letting go. One that
## `pulls` (the action button) is pulled down too, held: past PULL it tells so once (`pulled`, WorkLock).

signal held(on: bool)
signal pulled

const NONE := -1
const MOUSE := -2
## How far down the finger goes for `pulled`, in the button's own pixels, and how much of that it may wander aside.
const PULL := 30.0
const ASIDE := 1.0

## The touch index holding the button, MOUSE for a real mouse, or NONE.
var _finger := NONE
var _touch_ms := -100000
## The button stays pressed down after it is let go (the action button while a fishing
## line is out: the second press pulls it).
var latched := false
## Whether the button may be pulled down now, how far the finger has pulled it (0 to 1), where it was pressed and is now.
var pulls := false:
	set(may):
		var begins := may and not pulls
		pulls = may
		if begins:
			_pull_to(_at)
var pull := 0.0
var _from := Vector2.ZERO
var _at := Vector2.ZERO


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	# Toggle mode only shows the pressed look while held; presses are handled below.
	toggle_mode = true
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_ms = Time.get_ticks_msec()
		if event.pressed and _finger == NONE:
			_press_at(event.position)
			_set_held(event.index)
		elif not event.pressed and event.index == _finger:
			_set_held(NONE)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# The first finger also arrives as a mouse click, and browsers may add clicks of
		# their own after a tap; the touch above already counted it.
		if event.device != InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec() - _touch_ms > 1000:
			if event.pressed and _finger == NONE:
				_press_at(event.position)
				_set_held(MOUSE)
			elif not event.pressed and _finger == MOUSE:
				_set_held(NONE)
	elif event is InputEventScreenDrag and event.index == _finger or event is InputEventMouseMotion and _finger == MOUSE:
		_pull_to(event.position)
	else:
		return
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		let_go()


## Its finger is let go of, though it may be down still: it presses again to hold the button (Hud._let_go).
func let_go() -> void:
	if _finger != NONE:
		_set_held(NONE)


## Whether a finger or the mouse holds the button.
func down() -> bool:
	return _finger != NONE


func _press_at(at: Vector2) -> void:
	_from = at
	_at = at


## The finger holding the button is at `at` now: how far down it has pulled.
func _pull_to(at: Vector2) -> void:
	_at = at
	if not pulls or pull >= 1.0:
		return
	var by := at - _from
	pull = clampf((by.y - absf(by.x) * ASIDE) / PULL, 0.0, 1.0)
	if pull >= 1.0:
		pulled.emit()


func _set_held(finger: int) -> void:
	_finger = finger
	pull = 0.0
	set_pressed_no_signal(finger != NONE or latched)
	held.emit(finger != NONE)


## Keeps the button pressed down, or lets it come up (see latched).
func latch(on: bool) -> void:
	latched = on
	set_pressed_no_signal(_finger != NONE or latched)
