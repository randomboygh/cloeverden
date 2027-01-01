extends Control
## One level of a voxel sheet (VoxelSheet) as a grid to paint on with a finger or the
## mouse (stage 2 item 3, step 5): the level's voxels, the level under it faint (to build
## on), lines between the cells and a stronger one every 8 (a cell of the world is 16
## voxels, a placed thing's squares are 8). A press and a drag use the tool chosen.

const VoxelSheet := preload("res://src/client/ui/editor/voxel_sheet.gd")
const PictureGrid := preload("res://src/client/ui/things/picture_grid.gd")

## The painter's tools (PictureGrid), its brush and shapes: every editor draws alike (PaintTools).
const Tool := PictureGrid.Tool

## A level's voxels were changed (a stroke's first change was remembered for «Undo»).
signal painted
## The colour under the finger was taken (the TAKE tool): its colour, whether a leaf.
signal taken(color: Color, is_leaf: bool)

const UNDER := Color(1, 1, 1, 0.16)
const LINE := Color(0, 0, 0, 0.35)
const LINE_8 := Color(0, 0, 0, 0.7)
const CHECK_A := Color(0.17, 0.17, 0.19)
const CHECK_B := Color(0.21, 0.21, 0.23)

var sheet: VoxelSheet
## The level shown.
var level := 0
var tool: int = Tool.PAINT
var brush := 1
var solid := false
## The colour painted and whether it makes leaves.
var color := Color(0.55, 0.4, 0.24)
var leafy := false
var _stroke := false
var _from := Vector2i(-1, -1)
var _last := Vector2i(-1, -1)
## The sheet as it was when the stroke began, and whether the stroke changed it yet.
var _before: Image
var _changed := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


## The side of a voxel's square, in UI px.
func cell() -> float:
	return floorf(minf(size.x, size.y) / maxi(sheet.side, 1)) if sheet != null else 1.0


func _origin() -> Vector2:
	var c := cell()
	return ((size - Vector2.ONE * c * sheet.side) * 0.5).floor()


func _draw() -> void:
	if sheet == null:
		return
	var c := cell()
	var o := _origin()
	var n := sheet.side
	for z in n:
		for x in n:
			var r := Rect2(o + Vector2(x, z) * c, Vector2(c, c))
			draw_rect(r, CHECK_A if (x + z) & 1 == 0 else CHECK_B)
			var v := sheet.at(x, level, z)
			if v.a > 0.0:
				draw_rect(r, Color(v, 1.0))
				if v.a8 <= VoxelSheet.VoxelModel.FOLIAGE_ALPHA and c >= 6:
					# A leaf: a light dot in its corner.
					draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, 0.55))
			elif level > 0 and sheet.at(x, level - 1, z).a > 0.0:
				var u := sheet.at(x, level - 1, z)
				draw_rect(r, Color(Color(u, 1.0).lerp(CHECK_A, 0.6), 1.0))
				draw_rect(r.grow(-maxf(1.0, floorf(c / 3.0))), UNDER)
	for i in n + 1:
		var line := LINE_8 if i % 8 == 0 or i == n else LINE
		draw_line(o + Vector2(i * c, 0), o + Vector2(i * c, n * c), line)
		draw_line(o + Vector2(0, i * c), o + Vector2(n * c, i * c), line)


## The voxel under point `p` of the grid (-1, -1 outside).
func voxel_at(p: Vector2) -> Vector2i:
	var c := cell()
	var q := ((p - _origin()) / c).floor()
	var v := Vector2i(int(q.x), int(q.y))
	return v if v.x >= 0 and v.y >= 0 and v.x < sheet.side and v.y < sheet.side else Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	if sheet == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_stroke = true
			use(voxel_at(event.position), true)
		else:
			_stroke = false
	elif event is InputEventMouseMotion and _stroke:
		accept_event()
		use(voxel_at(event.position), false)


## Uses the tool on voxel `v` of the level shown; `first`: a stroke's first touch. A
## stroke is remembered once for «Undo», before its first change; a line, a rectangle or an oval is drawn anew from
## its first touch to `v`.
func use(v: Vector2i, first: bool) -> void:
	if first:
		_before = sheet.img.duplicate()
		_changed = false
		_last = Vector2i(-1, -1)
		_from = v
	if v.x < 0 or v == _last:
		return
	var done := false
	match tool:
		Tool.TAKE:
			_last = v
			var c := sheet.at(v.x, level, v.y)
			if c.a > 0.0:
				taken.emit(Color(c, 1.0), sheet.leaf(v.x, level, v.y))
			return
		Tool.FILL:
			done = first and sheet.fill(v.x, level, v.y, _ink())
		Tool.LINE, Tool.RECT, Tool.OVAL:
			if _from.x < 0:
				_from = v
			sheet.img = _before.duplicate()
			_shape(v)
			done = true
		_:
			for q in PictureGrid.line_points(_last if _last.x >= 0 else v, v):
				done = _dab(q) or done
	_last = v
	if not done:
		return
	if not _changed:
		_changed = true
		sheet.keep(_before)
	queue_redraw()
	painted.emit()


## The shape from the stroke's first touch to voxel `v`.
func _shape(v: Vector2i) -> void:
	if tool == Tool.LINE:
		for q in PictureGrid.line_points(_from, v):
			_dab(q)
		return
	if tool == Tool.OVAL:
		for q in PictureGrid.oval_points(_from, v, solid):
			_dab(q, not solid)
		return
	var lo := _from.min(v)
	var hi := _from.max(v)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if solid or x == lo.x or x == hi.x or z == lo.y or z == hi.y:
				_dab(Vector2i(x, z), not solid)


## Paints voxel `v` with the brush (one voxel when not `wide`). Whether anything changed.
func _dab(v: Vector2i, wide := true) -> bool:
	var n := brush if wide else 1
	var lo := v - Vector2i.ONE * ((n - 1) / 2)
	var done := false
	for z in range(lo.y, lo.y + n):
		for x in range(lo.x, lo.x + n):
			done = sheet.put(x, level, z, _ink()) or done
	return done


## Takes the last change back, or does it again; the level shown stays within the model.
func undo() -> void:
	_step(sheet.undo())


func redo() -> void:
	_step(sheet.redo())


func _step(done: bool) -> void:
	if done:
		level = clampi(level, 0, sheet.levels - 1)
		queue_redraw()
		painted.emit()


func _ink() -> Color:
	return Color(0, 0, 0, 0) if tool == Tool.ERASE else VoxelSheet.ink(color, leafy)
