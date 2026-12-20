extends Control
## The floating stick's part of the screen (the setting «Стик» «Плавающий», queue 2м item 4):
## a finger pressed anywhere in it brings the stick under itself, centred where it
## touched, and moves it from there; let go, the stick goes back to its place (`home`).
## It lies under the HUD's other controls, so the hotbar, the chat and the buttons over it
## keep their own touches; it takes the world's taps in its part. `stick` is the TouchStick,
## a child of the same Control.

var stick
## Where the stick stands untouched, in the HUD's pixels (Hud._place sets it).
var home := Vector2.ZERO


func _init(s) -> void:
	stick = s
	mouse_filter = Control.MOUSE_FILTER_STOP
	stick.released.connect(_go_home)


func _gui_input(event: InputEvent) -> void:
	var starts: bool = not stick.held() and _presses(event)
	if starts:
		# Centred on the finger, but whole on the screen.
		var full: Vector2 = stick.size * stick.scale
		var at: Vector2 = position + event.position - full * 0.5
		stick.position = at.clamp(Vector2.ZERO, (get_parent().size - full).max(Vector2.ZERO)).floor()
	var pos := Vector2.ZERO
	if "position" in event:
		pos = (position + event.position - stick.position) / stick.scale
	if stick.take(event, pos):
		accept_event()
	# A press the stick did not take (a browser's own click after a tap) leaves it home.
	if starts and not stick.held():
		stick.position = home


## Whether `event` starts a press (a finger down, or the mouse's left button).
static func _presses(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed \
		and event.device != InputEvent.DEVICE_ID_EMULATION


func _go_home() -> void:
	stick.position = home


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		stick.position = home
