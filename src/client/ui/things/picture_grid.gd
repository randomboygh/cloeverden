extends Control
## A canvas's picture (Picture) as a grid to paint on with a finger or the mouse, as the voxel
## editor's level (SliceGrid): its points in their colours, bare linen where none, lines between
## them and a stronger one every 8 (a cell of the world), its frame round it. A press and a drag
## use the tool chosen: paint and wipe (back to bare linen) with a brush 1–3 points wide, a strip
## of points between the touches of a drag, so a quick finger leaves no gaps; fill a patch of one
## colour; take a colour; a line, a rectangle or an oval from the press to where the finger is,
## shown as it moves and laid down where it lifts, outlined with the brush or filled (`solid`).
## Points are bytes as Picture.read gives them, but of the game's whole palette (Picture.palette):
## 0 bare, else 1 + 3 × the dye's place + its shade. Each stroke can be undone and redone.

const Picture := preload("res://src/shared/game/people/picture.gd")
const PaintingModel := preload("res://src/client/view/models/painting_model.gd")

enum Tool { PAINT, ERASE, FILL, TAKE, LINE, RECT, OVAL }

## The picture was changed (a stroke, an undo, a redo).
signal painted
## The colour under the finger was taken (the TAKE tool): its byte.
signal taken(point: int)

const LINE := Color(0, 0, 0, 0.22)
const LINE_8 := Color(0, 0, 0, 0.6)
## The most strokes «Undo» takes back.
const MOST_UNDO := 60
## The widest brush, in points.
const MOST_BRUSH := 3

## The points across and down, the points, the palette's dyes.
var size_points := Vector2i(16, 16)
var points := PackedByteArray()
var palette: PackedStringArray = []
var tool := Tool.PAINT
## The byte painted, the brush's width in points, whether a rectangle or an oval is filled.
var ink := 0
var brush := 1
var solid := false
## The frame's colour round the grid.
var frame := Color("#5c3820")
## The canvas painted: a mosaic's pebbles each have a shade of their own by their place (Picture.point_colour).
var item := ""
## Whether lines are drawn between the points (off: the picture only, a book's cover read).
var lines := true
## The pictures before each stroke, the last last (`undo`); those undone (`redo`).
var history: Array[PackedByteArray] = []
var future: Array[PackedByteArray] = []
var _stroke := false
var _from := Vector2i(-1, -1)
var _last := Vector2i(-1, -1)
var _before := PackedByteArray()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


## Shows picture `p` (bytes of `palette_`) of `size_` points.
func show_picture(size_: Vector2i, p: PackedByteArray, palette_: PackedStringArray) -> void:
	size_points = size_
	points = p
	palette = palette_
	history.clear()
	future.clear()
	queue_redraw()


## The side of a point's square, in UI px.
func cell() -> float:
	return maxf(1.0, floorf(minf((size.x - 4.0) / size_points.x, (size.y - 4.0) / size_points.y)))


func _origin() -> Vector2:
	return ((size - Vector2(size_points) * cell()) * 0.5).floor()


## The colour of byte `p`.
func colour_of(p: int) -> Color:
	return Picture.colour_of(p, palette, PaintingModel.BARE)


func _draw() -> void:
	var c := cell()
	var o := _origin()
	draw_rect(Rect2(o - Vector2.ONE * 2, Vector2(size_points) * c + Vector2.ONE * 4), frame)
	for y in size_points.y:
		for x in size_points.x:
			draw_rect(Rect2(o + Vector2(x, y) * c, Vector2(c, c)), Picture.point_colour(item, points[y * size_points.x + x], palette, Vector2i(x, y), PaintingModel.BARE))
	if c < 4 or not lines:
		return
	for i in size_points.x + 1:
		draw_line(o + Vector2(i * c, 0), o + Vector2(i * c, size_points.y * c), LINE_8 if i % 8 == 0 else LINE)
	for i in size_points.y + 1:
		draw_line(o + Vector2(0, i * c), o + Vector2(size_points.x * c, i * c), LINE_8 if i % 8 == 0 else LINE)


## The point under `p` of the grid, held inside it when `inside` (a shape dragged past the edge).
func point_at(p: Vector2, inside := false) -> Vector2i:
	var q := ((p - _origin()) / cell()).floor()
	var v := Vector2i(int(q.x), int(q.y))
	if inside:
		return v.clamp(Vector2i.ZERO, size_points - Vector2i.ONE)
	return v if v.x >= 0 and v.y >= 0 and v.x < size_points.x and v.y < size_points.y else Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			press(point_at(event.position))
		elif _stroke:
			lift(point_at(event.position, true))
	elif event is InputEventMouseMotion and _stroke:
		accept_event()
		drag(point_at(event.position, _shape()))


func _shape() -> bool:
	return tool in [Tool.LINE, Tool.RECT, Tool.OVAL]


## A press on point `v` (-1, -1 off the grid): the stroke begins.
func press(v: Vector2i) -> void:
	if v.x < 0:
		return
	_before = points.duplicate()
	_stroke = true
	_from = v
	_last = v
	match tool:
		Tool.TAKE:
			_stroke = false
			taken.emit(points[v.y * size_points.x + v.x])
		Tool.FILL:
			_stroke = false
			fill(v, ink)
			_end()
		Tool.PAINT, Tool.ERASE:
			_dab(v, _ink())
			queue_redraw()
		_:
			_draw_shape(v)


## The finger moved to point `v`.
func drag(v: Vector2i) -> void:
	if not _stroke or v == _last:
		return
	if _shape():
		_last = v
		_draw_shape(v)
		return
	if v.x < 0:
		_last = v
		return
	if _last.x >= 0:
		for q in line_points(_last, v):
			_dab(q, _ink())
	else:
		_dab(v, _ink())
	_last = v
	queue_redraw()


## The finger lifted at point `v`: the stroke is laid down.
func lift(v: Vector2i) -> void:
	if not _stroke:
		return
	if _shape():
		_draw_shape(v)
	_stroke = false
	_end()


## The stroke ends: remembered for «Undo» if it changed the picture.
func _end() -> void:
	if points == _before:
		return
	history.append(_before)
	if history.size() > MOST_UNDO:
		history.pop_front()
	future.clear()
	queue_redraw()
	painted.emit()


func _ink() -> int:
	return 0 if tool == Tool.ERASE else ink


## The shape from the press to point `v`, drawn over the picture as it was at the press.
func _draw_shape(v: Vector2i) -> void:
	points = _before.duplicate()
	match tool:
		Tool.LINE:
			for q in line_points(_from, v):
				_dab(q, ink)
		Tool.RECT:
			var lo := _from.min(v)
			var hi := _from.max(v)
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					if solid or x == lo.x or x == hi.x or y == lo.y or y == hi.y:
						_dab(Vector2i(x, y), ink, not solid)
		Tool.OVAL:
			for q in oval_points(_from, v, solid):
				_dab(q, ink, not solid)
	queue_redraw()


## Paints byte `p` on point `v` with the brush (one point when not `wide`).
func _dab(v: Vector2i, p: int, wide := true) -> void:
	var n := brush if wide else 1
	var lo := v - Vector2i.ONE * ((n - 1) / 2)
	for y in range(lo.y, lo.y + n):
		for x in range(lo.x, lo.x + n):
			if x >= 0 and y >= 0 and x < size_points.x and y < size_points.y:
				points[y * size_points.x + x] = p


## The points of a straight line from `a` to `b`, both ends in.
static func line_points(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := (b - a).abs()
	var s := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var err := d.x - d.y
	var p := a
	while true:
		out.append(p)
		if p == b:
			break
		var e2 := 2 * err
		if e2 > -d.y:
			err -= d.y
			p.x += s.x
		if e2 < d.x:
			err += d.x
			p.y += s.y
	return out


## Whether point (x, y) lies in the oval of middle `mid` and half-sides `r`.
static func _in_oval(x: int, y: int, mid: Vector2, r: Vector2) -> bool:
	return Vector2((x - mid.x) / r.x, (y - mid.y) / r.y).length_squared() <= 1.0


## The points of the oval in the box from corner `a` to `b`: its edge, or all of it when `filled`.
static func oval_points(a: Vector2i, b: Vector2i, filled: bool) -> Array[Vector2i]:
	var lo := a.min(b)
	var hi := a.max(b)
	var mid := Vector2(lo + hi) * 0.5
	var r := Vector2(hi - lo + Vector2i.ONE) * 0.5
	var out: Array[Vector2i] = []
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if not _in_oval(x, y, mid, r):
				continue
			if filled or not (_in_oval(x - 1, y, mid, r) and _in_oval(x + 1, y, mid, r) and _in_oval(x, y - 1, mid, r)
					and _in_oval(x, y + 1, mid, r)):
				out.append(Vector2i(x, y))
	return out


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


## Puts picture `p` in place of the one shown, a stroke «Undo» takes back (a paste, clearing).
func replace(p: PackedByteArray) -> void:
	_before = points.duplicate()
	points = p
	_end()


## Takes the last stroke back; false when there is none.
func undo() -> bool:
	if history.is_empty():
		return false
	future.append(points)
	points = history.pop_back()
	queue_redraw()
	painted.emit()
	return true


## Does the last stroke undone again; false when there is none.
func redo() -> bool:
	if future.is_empty():
		return false
	history.append(points)
	points = future.pop_back()
	queue_redraw()
	painted.emit()
	return true
