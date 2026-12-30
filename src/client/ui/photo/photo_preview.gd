extends Control
## The picture a photo will hang as (PhotoWindow): its points as large as the room lets, in the frame chosen, on a
## strip of dark wall. A finger or the mouse dragged over it moves the part of the photo (`moved`, in points), two
## fingers pinched or the wheel bring it nearer or farther (`nearer`, a step up or down).

signal moved(by: Vector2)
signal nearer(by: int)

const WALL := Color("#2b2320")
const PINCH_STEP := 1.25

## The points (PhotoPoints.cut) and the frame's colour.
var points := Vector2i(48, 32)
var frame := Color("#5c3820")
var _tex: Texture2D
var _fingers := {}
var _pinch_from := 0.0
var _pressed := false
var _last_touch_ms := -100000


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func show_points(img: Image) -> void:
	points = img.get_size()
	_tex = ImageTexture.create_from_image(img)
	queue_redraw()


## A point's side in UI px, its frame a point wide round the picture and a point of the wall round that.
func side() -> float:
	var s := minf(size.x / (points.x + 4), size.y / (points.y + 4))
	return floorf(s) if s >= 2.0 else s


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WALL)
	if _tex == null:
		return
	var c := side()
	var s := Vector2(points) * c
	var at := ((size - s) * 0.5).floor()
	draw_rect(Rect2(at - Vector2(c, c), s + Vector2(c, c) * 2.0), frame)
	draw_rect(Rect2(at - Vector2(c, c), Vector2(s.x + 2.0 * c, c)), frame.lightened(0.22))
	draw_rect(Rect2(at + Vector2(-c, s.y), Vector2(s.x + 2.0 * c, c)), frame.darkened(0.25))
	draw_texture_rect(_tex, Rect2(at, s), false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_last_touch_ms = Time.get_ticks_msec()
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		_pinch_from = _spread()
	elif event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		if _fingers.has(event.index):
			_fingers[event.index] = event.position
			if _fingers.size() == 1:
				moved.emit(event.relative / side())
			elif _pinch_from > 0.0:
				var now := _spread()
				if now / _pinch_from >= PINCH_STEP or now / _pinch_from <= 1.0 / PINCH_STEP:
					nearer.emit(1 if now > _pinch_from else -1)
					_pinch_from = now
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION \
			and Time.get_ticks_msec() - _last_touch_ms > 600:
		_mouse(event)
	accept_event()


func _mouse(event: InputEventMouse) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_pressed = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					nearer.emit(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					nearer.emit(-1)
	elif event is InputEventMouseMotion and _pressed:
		moved.emit(event.relative / side())


## The distance between the first two fingers down, 0 with fewer.
func _spread() -> float:
	var at: Array = _fingers.values()
	return (at[0] as Vector2).distance_to(at[1]) if at.size() >= 2 else 0.0
