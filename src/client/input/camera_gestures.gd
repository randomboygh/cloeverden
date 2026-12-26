extends RefCounted
## Two fingers on the world move the camera (queue 2м item 1): turned round each other they
## turn the view with them (CameraRig.twist_start … twist_end), and once one is lifted it
## glides on to the nearest step of 45°; pinched or spread they step the scale setting
## (CameraRig.zoom_by) each time the way between them grows or shrinks PINCH_STEP times.
## Only while the setting `camera_gestures` is on (off by default). Then a finger pressed on
## the world waits WAIT_MS before it acts (hold … due, let_go): a second finger in that time
## makes it a gesture, and the first does nothing, nor after the gesture until a new press.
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
## How long a finger pressed on the world waits before it acts, msec, while the gestures are on:
## the time for a second finger to come (fingers of a pinch land some 50–100 ms apart).
const WAIT_MS := 150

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
## The press on the world that waits WAIT_MS before it acts: {"pos", "at"} (msec), else {}.
var _held := {}


func _init(g) -> void:
	game = g


## Whether two fingers move the camera now (Controls leaves their taps and strokes).
func active() -> bool:
	return _on


## Whether two fingers may move the camera: the setting on and the view from above.
func enabled() -> bool:
	return bool(game.settings.value("camera_gestures", false)) and not game.view.perspective


## A finger's press on the world at `pos` (the mouse's emulation of the first finger,
## Controls.unhandled_input): true when it waits WAIT_MS before it acts (due, let_go).
func hold(pos: Vector2) -> bool:
	if not enabled():
		return false
	_held = {"pos": pos, "at": Time.get_ticks_msec()}
	return true


## The waiting press's finger moved to `pos`.
func held_move(pos: Vector2) -> void:
	if not _held.is_empty():
		_held.pos = pos


## Where the waiting press acts now that WAIT_MS passed without a second finger (each frame,
## Controls.update); null while it waits or there is none.
func due() -> Variant:
	if _held.is_empty() or Time.get_ticks_msec() - int(_held.at) < WAIT_MS:
		return null
	return let_go()


## Where the waiting press acts as its finger lifts before WAIT_MS (a quick tap acts at once
## then); null when there is none.
func let_go() -> Variant:
	if _held.is_empty():
		return null
	var at: Vector2 = _held.pos
	_held = {}
	return at


## A finger pressed on the world (Controls.unhandled_input: the interface did not take it).
## True when it is the second: the camera is its own from now.
func press(event: InputEventScreenTouch) -> bool:
	if not enabled() or game.hud.covers(event.position):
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


## The fingers are heard elsewhere from now on (Controls.let_go): no gesture goes on, no press waits.
func forget() -> void:
	_held = {}
	_stop()


func _start() -> void:
	_on = true
	_angle = _way().angle()
	_pinch_from = _way().length()
	_turned = 0.0
	_twisting = false
	# The first finger's waiting press never acts.
	_held = {}
	# Nor does a thing under the first finger act as it lifts.
	game.controls.cancel_stroke()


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
