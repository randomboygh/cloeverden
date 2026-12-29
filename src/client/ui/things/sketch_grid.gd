extends "res://src/client/ui/things/picture_grid.gd"
## The points of a drawing on a wall or a floor (SketchDesk) as they are drawn: a board of BLOCKS by BLOCKS faces laid over
## the surface itself, its middle the face tapped, of which `window` (in points) is under the finger. The wall is seen through
## it; round the window it is a little darker, a face in it that takes no drawing darker still. What is drawn is shown in the
## tones it will have on the wall, past the window too. Its bytes: 0 bare, else the ink (Drawings).

const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const DrawingsView := preload("res://src/client/game/drawings_view.gd")
const DIM := Color(0, 0, 0, 0.42)
const SHUT := Color(0, 0, 0, 0.5)
const EDGE := Color("f0b44c")
const DOTS := Drawings.DOTS
## Faces from the one tapped to the board's edge, and across it.
const HALF := 18
const BLOCKS := HALF * 2 + 1
const SIDE := BLOCKS * DOTS

## The part of the board under the finger, in points, and where it is on this control.
var window := Rect2i(HALF * DOTS, HALF * DOTS, DOTS, DOTS)
var area := Rect2()
## Whether the wall is before the camera yet: the grid shows and takes the finger.
var open := false
## By face of the board: 1 for one that may be drawn on; the stage of what was there; its material's colour.
var takes := PackedByteArray()
var stages := PackedByteArray()
var under := PackedColorArray()
## Where the board lies on the endless plane its tones go by (DrawingsView.plane_of), by face.
var planes: Array[Vector3i] = []
## The faces a stroke has been over, and those with anything on them: place on the board -> true.
var touched := {}
var inked := {}


func _init() -> void:
	super()
	size_points = Vector2i(SIDE, SIDE)
	points.resize(SIDE * SIDE)
	takes.resize(BLOCKS * BLOCKS)
	stages.resize(BLOCKS * BLOCKS)
	under.resize(BLOCKS * BLOCKS)
	planes.resize(BLOCKS * BLOCKS)


func cell() -> float:
	return area.size.x / window.size.x


func _origin() -> Vector2:
	return area.position - Vector2(window.position) * cell()


func point_at(p: Vector2, inside := false) -> Vector2i:
	var v := Vector2i(((p - _origin()) / cell()).floor())
	if inside:
		return v.clamp(window.position, window.end - Vector2i.ONE)
	return v if open and window.has_point(v) else Vector2i(-1, -1)


static func block_of(v: Vector2i) -> int:
	return v.y / DOTS * BLOCKS + v.x / DOTS


func _dab(v: Vector2i, p: int, wide := true) -> void:
	var n := brush if wide else 1
	var lo := v - Vector2i.ONE * ((n - 1) / 2)
	for y in range(lo.y, lo.y + n):
		for x in range(lo.x, lo.x + n):
			var q := Vector2i(x, y)
			if window.has_point(q):
				var b := block_of(q)
				if takes[b] != 0:
					points[y * SIDE + x] = p
					touched[b] = true
					if p != 0:
						inked[b] = true


func fill(v: Vector2i, p: int) -> bool:
	var was := points[v.y * SIDE + v.x]
	if was == p:
		return false
	var todo: Array[Vector2i] = [v]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if not window.has_point(q) or points[q.y * SIDE + q.x] != was or takes[block_of(q)] == 0:
			continue
		_dab(q, p, false)
		todo.append_array([q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN])
	return true


func _draw() -> void:
	if not open or area.size.x <= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), DIM)
		return
	draw_rect(Rect2(0, 0, size.x, area.position.y), DIM)
	draw_rect(Rect2(0, area.end.y, size.x, size.y - area.end.y), DIM)
	draw_rect(Rect2(0, area.position.y, area.position.x, area.size.y), DIM)
	draw_rect(Rect2(area.end.x, area.position.y, size.x - area.end.x, area.size.y), DIM)
	var c := cell()
	var o := _origin()
	for b: int in inked:
		_draw_block(b, o, c)
	for y in range(window.position.y / DOTS, window.end.y / DOTS):
		for x in range(window.position.x / DOTS, window.end.x / DOTS):
			if takes[y * BLOCKS + x] == 0:
				draw_rect(Rect2(o + Vector2(x, y) * DOTS * c, Vector2.ONE * DOTS * c), SHUT)
	for i in window.size.x + 1:
		var x := area.position.x + i * c
		draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(0, 0, 0, 0.4 if i % DOTS == 0 else 0.13))
	for i in window.size.y + 1:
		var y := area.position.y + i * c
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(0, 0, 0, 0.4 if i % DOTS == 0 else 0.13))
	draw_rect(area, EDGE, false, 2.0)


## Face `b` of the board: runs of a tone along each row.
func _draw_block(b: int, o: Vector2, c: float) -> void:
	var at := Vector2i(b % BLOCKS, b / BLOCKS) * DOTS
	var plane := planes[b]
	var keep: float = DrawingsView.KEEP[stages[b]]
	for y in DOTS:
		var from := 0
		var run := Color.TRANSPARENT
		for x in DOTS + 1:
			var ink := points[(at.y + y) * SIDE + at.x + x] if x < DOTS else 0
			var t := DrawingsView.tone(ink, plane.x + x, plane.y + y, plane.z, keep, under[b]) if ink != 0 else Color.TRANSPARENT
			if t != run:
				if run.a > 0.0:
					draw_rect(Rect2(o + Vector2(at.x + from, at.y + y) * c, Vector2(x - from, 1) * c), run)
				from = x
				run = t
