extends Control
## A canvas's picture (Picture) as a grid to paint on with a finger or the mouse, as the voxel
## editor's level (SliceGrid): its points in their colours, bare linen where none, lines between
## them and a stronger one every 8 (a cell of the world). A press and a drag use the tool chosen:
## paint, wipe back to bare linen, fill a patch of one colour, take a colour. Points are bytes as
## Picture.read gives them, but of the game's whole palette (Picture.palette): 0 bare, else
## 1 + 3 × the dye's place + its shade.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Picture := preload("res://src/shared/game/picture.gd")
const PaintingModel := preload("res://src/client/view/painting_model.gd")

enum Tool { PAINT, ERASE, FILL, TAKE }

## The picture was changed (a stroke's first change was remembered for «Undo»).
signal painted
## The colour under the finger was taken (the TAKE tool): its byte.
signal taken(point: int)

const LINE := Color(0, 0, 0, 0.22)
const LINE_8 := Color(0, 0, 0, 0.6)
## The most strokes «Undo» takes back.
const MOST_UNDO := 40

## The points across and down, the points, the palette's dyes.
var size_points := Vector2i(16, 16)
var points := PackedByteArray()
var palette: PackedStringArray = []
var tool := Tool.PAINT
## The byte painted.
var ink := 0
## The pictures before each stroke, the last last.
var history: Array[PackedByteArray] = []
var _stroke := false
var _last := Vector2i(-1, -1)
var _before := PackedByteArray()
var _changed := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


## Shows picture `p` (bytes of `palette_`) of `size_` points.
func show_picture(size_: Vector2i, p: PackedByteArray, palette_: PackedStringArray) -> void:
	size_points = size_
	points = p
	palette = palette_
	history.clear()
	queue_redraw()


## The side of a point's square, in UI px.
func cell() -> float:
	return maxf(1.0, floorf(minf(size.x / size_points.x, size.y / size_points.y)))


func _origin() -> Vector2:
	return ((size - Vector2(size_points) * cell()) * 0.5).floor()


## The colour of byte `p`.
func colour_of(p: int) -> Color:
	return Picture.colour_of(p, palette, PaintingModel.BARE)


func _draw() -> void:
	var c := cell()
	var o := _origin()
	draw_rect(Rect2(o - Vector2.ONE * 2, Vector2(size_points) * c + Vector2.ONE * 4), PaintingModel.FRAME)
	for y in size_points.y:
		for x in size_points.x:
			draw_rect(Rect2(o + Vector2(x, y) * c, Vector2(c, c)), colour_of(points[y * size_points.x + x]))
	if c < 4:
		return
	for i in size_points.x + 1:
		draw_line(o + Vector2(i * c, 0), o + Vector2(i * c, size_points.y * c), LINE_8 if i % 8 == 0 else LINE)
	for i in size_points.y + 1:
		draw_line(o + Vector2(0, i * c), o + Vector2(size_points.x * c, i * c), LINE_8 if i % 8 == 0 else LINE)


## The point under `p` of the grid (-1, -1 outside).
func point_at(p: Vector2) -> Vector2i:
	var q := ((p - _origin()) / cell()).floor()
	var v := Vector2i(int(q.x), int(q.y))
	return v if v.x >= 0 and v.y >= 0 and v.x < size_points.x and v.y < size_points.y else Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_stroke = true
			_last = Vector2i(-1, -1)
			use(point_at(event.position), true)
		else:
			_stroke = false
	elif event is InputEventMouseMotion and _stroke:
		accept_event()
		use(point_at(event.position), false)


## Uses the tool on point `v`; `first`: a stroke's first touch. A stroke is remembered once
## for «Undo», before its first change.
func use(v: Vector2i, first: bool) -> void:
	if first:
		_before = points.duplicate()
		_changed = false
	if v.x < 0 or v == _last:
		return
	_last = v
	var i := v.y * size_points.x + v.x
	var done := false
	match tool:
		Tool.TAKE:
			taken.emit(points[i])
			return
		Tool.FILL:
			done = first and fill(v, ink)
		Tool.ERASE:
			done = points[i] != 0
			points[i] = 0
		_:
			done = points[i] != ink
			points[i] = ink
	if not done:
		return
	if not _changed:
		_changed = true
		history.append(_before)
		if history.size() > MOST_UNDO:
			history.pop_front()
	queue_redraw()
	painted.emit()


## Fills the patch of one colour round point `v` (its four sides) with byte `p`; false when
## it is that colour already.
func fill(v: Vector2i, p: int) -> bool:
	var w := size_points.x
	var was := points[v.y * w + v.x]
	if was == p:
		return false
	var todo: Array[Vector2i] = [v]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= size_points.y or points[q.y * w + q.x] != was:
			continue
		points[q.y * w + q.x] = p
		todo.append_array([q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN])
	return true


## Takes the last stroke back; false when there is none.
func undo() -> bool:
	if history.is_empty():
		return false
	points = history.pop_back()
	queue_redraw()
	painted.emit()
	return true
