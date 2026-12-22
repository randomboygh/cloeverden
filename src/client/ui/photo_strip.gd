extends Control
## The photo mode's strip of filters (PhotoMode): a row of small square pictures, each the middle
## of the world's image now in the look of one filter (photo_thumb.gdshader, the live image, so
## they change as the camera moves), the chosen one framed; the chosen one's name stands in
## `caption` (a section strip's line over the strip, Kit.section) as «title: name», as the icon
## tabs show only the chosen one's name. A finger or the
## mouse dragged along it scrolls it (and it glides on after a flick, slowing down), the wheel
## too; a tap on a picture picks it (`picked`). Its own input, not a ScrollContainer's: the
## pictures are no buttons that would take the drag.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const ThumbShader := preload("res://shaders/photo_thumb.gdshader")

signal picked(index: int)

## UI pixels: a picture's side (`side`, SIDE unless set before fill), the gap between two.
const SIDE := 52.0
const GAP := 6.0
## How far a press goes before it is a drag; how fast a flick slows down (e times in 1/FRICTION s).
const DEADZONE := 6.0
const FRICTION := 4.0
const WHEEL_STEP := 60.0

var side := SIDE
var _tiles: Array[Control] = []
var _mats: Array[ShaderMaterial] = []
var _marks: Array[Panel] = []
var chosen := 0
## The line naming the chosen picture (a Label, null: none) and the strip's title in it.
var caption: Label = null
var title := ""
var _names: Array[String] = []
var offset := 0.0
var _speed := 0.0
var _press_x := INF
var _dragging := false
var _last_touch_ms := -100000


func _init(tile_side := SIDE) -> void:
	side = tile_side
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0.0, side + 4.0)


## Makes a picture for each of `looks` ([name, the uniforms of its look (PhotoMode.look_uniforms)]),
## all of `image` (the world's image); an entry [name, Texture2D] shows that picture instead.
func fill(looks: Array, image: Texture2D) -> void:
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	_mats.clear()
	_marks.clear()
	_names.clear()
	for i in looks.size():
		_names.append(looks[i][0])
		var tile := Control.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.size = Vector2(side, side)
		var pic := TextureRect.new()
		var own: bool = looks[i][1] is Texture2D
		pic.texture = looks[i][1] if own else image
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.size = Vector2(side, side)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not own:
			var m := ShaderMaterial.new()
			m.shader = ThumbShader
			var u: Dictionary = looks[i][1]
			for k: String in u:
				m.set_shader_parameter(k, u[k])
			pic.material = m
			_mats.append(m)
		tile.add_child(pic)
		var mark := Panel.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.set_border_width_all(2)
		box.border_color = UiStyle.ACCENT
		mark.add_theme_stylebox_override("panel", box)
		mark.size = Vector2(side, side)
		tile.add_child(mark)
		add_child(tile)
		_tiles.append(tile)
		_marks.append(mark)
	choose(chosen)


## Its pictures `px` UI pixels a side from now on.
func set_side(px: float) -> void:
	if side == px:
		return
	side = px
	custom_minimum_size.y = side + 4.0
	for tile in _tiles:
		tile.size = Vector2(side, side)
		for part: Control in tile.get_children():
			part.size = tile.size
	_place()


## Frames picture `i` and scrolls it into sight.
func choose(i: int) -> void:
	chosen = i
	for k in _marks.size():
		_marks[k].visible = k == i
	if caption != null and i >= 0 and i < _names.size():
		caption.text = Lang.line("[photo_pick]", [title, _names[i]])
	var x := i * (side + GAP)
	if x - offset < 0.0:
		offset = x
	elif x + side - offset > size.x:
		offset = x + side - size.x
	_place()


## Which part of the world's image the pictures show (UV: x, y, width, height).
func set_region(r: Vector4) -> void:
	for m in _mats:
		m.set_shader_parameter("region", r)


func _length() -> float:
	return maxf(0.0, _tiles.size() * (side + GAP) - GAP)


func _place() -> void:
	offset = clampf(offset, 0.0, maxf(0.0, _length() - size.x))
	var left := 0.0
	for i in _tiles.size():
		_tiles[i].position = Vector2(roundf(left + i * (side + GAP) - offset), 2.0)


func _process(delta: float) -> void:
	if _speed != 0.0 and not _dragging:
		offset -= _speed * delta
		_speed *= exp(-FRICTION * delta)
		if absf(_speed) < 5.0:
			_speed = 0.0
		_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		if event is InputEventScreenTouch:
			_press(event.pressed, event.position.x)
		else:
			_drag(event.position.x, event.relative.x, event.velocity.x)
	elif event is InputEventMouse:
		# A finger also comes as the mouse: the touches handle it.
		if event.device == InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_msec() - _last_touch_ms < 600:
			accept_event()
			return
		if event is InputEventMouseButton:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_press(event.pressed, event.position.x)
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
					if event.pressed:
						offset -= WHEEL_STEP
						_place()
				MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
					if event.pressed:
						offset += WHEEL_STEP
						_place()
		elif event is InputEventMouseMotion and _press_x != INF:
			_drag(event.position.x, event.relative.x, event.velocity.x)
	accept_event()


func _press(down: bool, x: float) -> void:
	if down:
		_press_x = x
		_dragging = false
		_speed = 0.0
		return
	if _press_x == INF:
		return
	if not _dragging:
		var left := 0.0
		var at := x - left + offset
		var i := floori(at / (side + GAP))
		if i >= 0 and i < _tiles.size() and at - i * (side + GAP) <= side:
			choose(i)
			picked.emit(i)
	_press_x = INF
	_dragging = false


func _drag(x: float, by: float, speed: float) -> void:
	if _press_x == INF:
		return
	if not _dragging and absf(x - _press_x) > DEADZONE:
		_dragging = true
	if _dragging:
		offset -= by
		_speed = speed
		_place()
