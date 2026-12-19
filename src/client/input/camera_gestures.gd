extends RefCounted
## Two fingers on the world move the camera (queue 2м item 1): turned round each other they
## turn the view with them (CameraRig.twist_start … twist_end), and once one is lifted it
## glides on to the nearest step of 45°; pinched or spread they zoom it a step
## (CameraRig.zoom_by) each time the way between them grows or shrinks PINCH_STEP times.
## Only fingers pressed on the world count, not on the interface (Hud.covers) nor a window
## (those take their own touches before Controls.unhandled_input). The first finger's stroke
## (a held dig) is dropped once the second comes. Not in the first-person or perspective
## view (CameraRig.perspective), nor while the build mode turns a carried thing with its
## second finger (BuildMode.second_finger). `game` is the Main node.

## How many times the way between the fingers grows or shrinks for a step of zoom (as
## PhotoMode.PINCH_STEP).
const PINCH_STEP := 1.25
## How far the fingers turn round each other, in radians, before the view follows: a pinch
## turns them a little too.
const TURN_SLOP := deg_to_rad(10.0)

var game
## The fingers pressed on the world: index → where they are now.
var _fingers := {}
## While two of them are down: the angle and the way between them (where the last zoom step
## was taken), how far they turned before the view followed, whether it follows.
var _on := false
var _angle := 0.0
var _pinch_from := 0.0
var _turned := 0.0
var _twisting := false


func _init(g) -> void:
	game = g


## Whether two fingers move the camera now (Controls leaves their taps and strokes).
func active() -> bool:
	return _on


## A finger pressed on the world (Controls.unhandled_input: the interface did not take it).
## True when it is the second: the camera is its own from now.
func press(event: InputEventScreenTouch) -> bool:
	if game.view.perspective or game.hud.covers(event.position):
		return false
	if game.build != null and game.build.on and not game.controls.dragging().is_empty():
		return false
	_fingers[event.index] = event.position
	if _fingers.size() == 2 and not _on:
		_start()
		return true
	return _on


## Moves and lifts of the fingers (Controls.input, before the interface: a finger lifted over a
## button still counts). True for the gesture's own.
func input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and not event.pressed:
		if not _fingers.has(event.index):
			return false
		_fingers.erase(event.index)
		if _on and _fingers.size() < 2:
			_stop()
			return true
		return false
	if event is InputEventScreenDrag and _fingers.has(event.index):
		_fingers[event.index] = event.position
		if _on:
			_move()
			return true
	return false


func _start() -> void:
	_on = true
	_angle = _way().angle()
	_pinch_from = _way().length()
	_turned = 0.0
	_twisting = false
	game.controls.cancel_stroke()
	# Nor does a thing set on the ground under the first finger act as it lifts.
	game.controls.prop_press = {}


func _move() -> void:
	var way := _way()
	var angle := way.angle()
	var by := wrapf(angle - _angle, -PI, PI)
	_angle = angle
	if _twisting:
		game.view.twist_by(by)
	else:
		_turned += by
		if absf(_turned) >= TURN_SLOP:
			_twisting = true
			game.view.twist_start()
			game.view.twist_by(_turned)
	var spread := way.length()
	if _pinch_from > 0.0 and spread / _pinch_from >= PINCH_STEP:
		game.view.zoom_by(1)
		_pinch_from = spread
	elif _pinch_from > 0.0 and spread / _pinch_from <= 1.0 / PINCH_STEP:
		game.view.zoom_by(-1)
		_pinch_from = spread


func _stop() -> void:
	_on = false
	if _twisting:
		game.view.twist_end()
	_twisting = false
	# The finger left down moves nothing more until it is lifted too.
	_fingers.clear()


## The way from the first finger to the second.
func _way() -> Vector2:
	var at: Array = _fingers.values()
	if at.size() < 2:
		return Vector2.ZERO
	return at[1] - at[0]
