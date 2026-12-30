extends "res://tests/unit/test_case.gd"
## The board of the drawing desk (SketchGrid) and the look of a drawing on its wall (DrawingsView): the tools keep to the
## frame and to the faces that take chalk, what is drawn stays as the frame moves and shrinks, tones go on from face to face.

const SketchGrid := preload("res://src/client/ui/things/sketch_grid.gd")
const DrawingsView := preload("res://src/client/game/drawings_view.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const H := SketchGrid.HALF


func run() -> void:
	_test_board()
	_test_looks()


func _at(p: Vector2i) -> int:
	return p.y * SketchGrid.SIDE + p.x


func _test_board() -> void:
	var g := SketchGrid.new()
	g.window = Rect2i(H * 8, H * 8, 16, 8)
	g.takes[H * SketchGrid.BLOCKS + H] = 1
	g.open = true
	g.area = Rect2(100, 50, 320, 160)
	g.ink = 2
	var o := g.window.position
	_check(g.point_at(Vector2(101, 51)) == o and g.point_at(Vector2(99, 51)) == Vector2i(-1, -1) and g.point_at(Vector2(9999, 0), true) == Vector2i(g.window.end.x - 1, o.y),
		"the finger is over the frame's points")
	g.press(o + Vector2i(2, 2))
	g.drag(o + Vector2i(12, 2))
	g.lift(o + Vector2i(12, 2))
	_check(g.points[_at(o + Vector2i(7, 2))] == 2 and g.points[_at(o + Vector2i(8, 2))] == 0 and g.history.size() == 1, "a stroke stays off a face that takes no chalk")
	g.tool = SketchGrid.Tool.FILL
	g.press(o + Vector2i(4, 5))
	_check(g.points[_at(o + Vector2i(0, 0))] == 2 and g.points[_at(o + Vector2i(7, 7))] == 2 and g.points[_at(o + Vector2i(3, 8))] == 0
		and g.points[_at(o - Vector2i(1, 0))] == 0, "a fill keeps to the frame")
	g.window = Rect2i(o + Vector2i(8, 0), Vector2i(8, 8))
	_check(g.points[_at(o)] == 2 and g.point_at(Vector2(101, 51)) == o + Vector2i(8, 0), "what is drawn stays as the frame moves")
	g.undo()
	g.undo()
	_check(g.points.count(0) == g.points.size() and g.touched.size() == 1, "undone to the bare wall, wherever the frame is")
	g.free()


func _test_looks() -> void:
	for way in Drawings.WAYS.size():
		var r: Vector3i = DrawingsView.RIGHT[way]
		var d: Vector3i = DrawingsView.DOWN[way]
		var a := DrawingsView.plane_of(Vector4i(3, 5, -7, way))
		var beside := DrawingsView.plane_of(Vector4i(3 + r.x, 5 + r.y, -7 + r.z, way))
		var under := DrawingsView.plane_of(Vector4i(3 + d.x, 5 + d.y, -7 + d.z, way))
		_check(beside - a == Vector3i(8, 0, 0) and under - a == Vector3i(0, 8, 0), "the tones of way %d go on from face to face" % way)
	var left := []
	for keep: float in DrawingsView.KEEP:
		var n := 0
		for i in 1000:
			n += 1 if DrawingsView.tone(1, i % 50, i / 50, 3, keep, Color.BLACK).a > 0.0 else 0
		left.append(n)
	_check(left[0] > 850 and left[0] > left[1] and left[1] > left[2] and left[2] > 250, "a washed drawing has lost points: %s" % [left])
