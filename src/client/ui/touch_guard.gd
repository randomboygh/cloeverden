extends RefCounted
## Keeps the engine's GUI from touching a control taken out of the tree while a finger is
## still on it. On a touch screen a tap is a mouse click made from the touch (emulated)
## and the touch itself: the click comes first, so a button that rebuilds its page
## (menu_pages, a list) has its own node removed before the touch's release reaches the
## GUI, which then asks the removed control `can_process()`: «Condition "!is_inside_tree()"
## is true» in the engine's log at each such tap (Viewport keeps the control per touch,
## gui.touch_focus, Godot 4.5.1). Main hands every event here first (_input runs before
## the GUI): a touch's release or drag whose control left the tree is marked handled, so
## the GUI skips it (it would do nothing with it anyway).

## The index the mouse is kept under (no finger has it).
const MOUSE_INDEX := -2

## The control under each finger when it went down: touch index → its instance id.
var _held := {}


## Call from Main._input with every event; `vp` is the main viewport.
func input(event: InputEvent, vp: Viewport) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton:
		if held(event, vp.gui_get_hovered_control()):
			vp.set_input_as_handled()


## Whether touch `event` is to be kept from the GUI; `over` is the GUI's control under the
## pointer now (taken as the finger's at a press: the emulated click came first).
func held(event: InputEvent, over: Control) -> bool:
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if click != null:
		# The mouse (a real one, or the click made of a touch) is finger MOUSE_INDEX.
		if click.pressed:
			if over != null:
				_held[MOUSE_INDEX] = over.get_instance_id()
			else:
				_held.erase(MOUSE_INDEX)
			return false
		if not _held.has(MOUSE_INDEX):
			return false
		var m := instance_from_id(_held[MOUSE_INDEX]) as Node
		_held.erase(MOUSE_INDEX)
		return m != null and not m.is_inside_tree()
	if touch != null and touch.pressed:
		if over != null:
			_held[touch.index] = over.get_instance_id()
		else:
			_held.erase(touch.index)
		return false
	var index := -1
	if touch != null:
		index = touch.index
	elif event is InputEventScreenDrag:
		index = (event as InputEventScreenDrag).index
	if index < 0 or not _held.has(index):
		return false
	var c := instance_from_id(_held[index]) as Node
	if touch != null:
		_held.erase(index)
	return c != null and not c.is_inside_tree()
