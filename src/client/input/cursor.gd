extends MeshInstance3D
## The cursor frame: one-pixel strips round one square of each cell a tap, a click or
## the action button would work on (plan/design/ui.md, "рамка-курсор"), light when it
## can be done, red when not (too far, the wrong tool). The square is the face that
## shows: the top of a solid cell open above, else its side toward the camera; for an
## open cell (a bush, a block to put) the floor it stands on. Controls tells it what to
## frame.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const CursorShader := preload("res://shaders/cursor.gdshader")
const PlanGhost := preload("res://src/client/view/marks/plan_ghost.gd")

const CELL := WorldData.CELL
## Lines run half a pixel inside the cell's edges, through the middle of its border
## pixels (16 pixels per world unit).
const INSET := 0.5 / 16.0
## A side's strip: two triangles, (end, edge) of each vertex, -1 the start or one edge,
## 1 the other.
const STRIP: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
## The faces a frame goes round.
enum { TOP, SIDE, FLOOR }

## The WorldData, to see which face of a cell shows (main sets it).
var world

var _lines := ImmediateMesh.new()
var _material := ShaderMaterial.new()
var _shown: Array = []
var _ok := true
## The build mode's strokes (show_boxes): see-through bodies over everything, beside the
## frame (its parent's child, so hiding the frame leaves them).
var _bodies := MeshInstance3D.new()
var _boxes_shown: Array = []
## The box round what a stroke takes off (the cells that fit and those that do not: PlanGhost.FIT, BAD).
const BOX_TINT := Color(1.0, 0.3, 0.25, 0.22)
## The edge of the ground the locked action button digs (show_site), beside the frame as the strokes' bodies are.
var _site := MeshInstance3D.new()
var _site_shown: Array = []
const SITE_ALPHA := 0.75


func _init() -> void:
	mesh = _lines
	_material.shader = CursorShader
	_material.set_shader_parameter("strips", true)
	# Over the blueprint's ghost (PlanView).
	_material.render_priority = 1
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16.0
	visible = false
	_bodies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bodies.extra_cull_margin = 16.0
	_bodies.visible = false
	_site.mesh = ImmediateMesh.new()
	_site.material_override = _material.duplicate()
	_site.material_override.set_shader_parameter("color", Vector4(1, 1, 1, SITE_ALPHA))
	_site.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_site.visible = false


func _ready() -> void:
	get_parent().add_child.call_deferred(_bodies)
	get_parent().add_child.call_deferred(_site)


## What the frame goes round now (the cells framed with their faces, show_cells), empty when it is hidden: the hint
## by the pointer waits while this stays the same (Controls.update_tip).
func framed() -> Array:
	return _shown if visible else []


## Frames `cells` (none hides the frame); `ok` false draws them red, `tops` round their
## tops though another cell stands on them (the dark slice over a tunnel's wall,
## Controls.pick_work). A stroke's bodies (show_boxes) go: the frame takes their place, as
## when both were the same lines (a stroke let go ends with show_cells([]), user 2026-11-23).
func show_cells(cells: Array, ok: bool, tops := false) -> void:
	show_boxes([], [])
	var faces := []
	for c: Vector3i in cells:
		var side := _side()
		faces.append([c, TOP if tops else _face(c, side), side])
	if faces == _shown and ok == _ok:
		return
	_shown = faces
	_ok = ok
	_lines.clear_surfaces()
	visible = not cells.is_empty()
	if cells.is_empty():
		return
	_material.set_shader_parameter("color", Vector4(1, 1, 1, 0.9))
	# Each side a strip of two triangles from corner to corner, laid on whole pixels by the
	# shader (cursor.gdshader `strips`): UV says which end (x) and edge (y) a vertex is, the
	# normal the side's way. GL lines ran a corner's pixel past it on a phone's GPU (#1307
	# overshot them by 0.4 px so none went missing: the frame grew a pixel at its bottom-left
	# corner, 2026-12-15); a triangle covers a pixel by its middle on every GPU.
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_lines.surface_set_color(UiStyle.INK if ok else UiStyle.DANGER)
	for f: Array in faces:
		var c: Vector3i = f[0]
		var a := Vector3(c) * CELL + Vector3(INSET, INSET, INSET)
		var b := Vector3(c + Vector3i.ONE) * CELL - Vector3(INSET, INSET, INSET)
		var corners: Array
		match f[1]:
			TOP:
				corners = [Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
			SIDE:
				# The side's square: x or z at the side's edge of the cell.
				var s: Vector2i = f[2]
				var lo := Vector3(a.x if s.x <= 0 else b.x, 0.0, a.z if s.y <= 0 else b.z)
				var hi := Vector3(b.x if s.x >= 0 else a.x, 0.0, b.z if s.y >= 0 else a.z)
				corners = [Vector3(lo.x, b.y, lo.z), Vector3(hi.x, b.y, hi.z), Vector3(hi.x, a.y, hi.z), Vector3(lo.x, a.y, lo.z)]
			_:
				corners = [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)]
		for i in 4:
			_strip(_lines, corners[i], corners[(i + 1) % 4])
	_lines.surface_end()
	extra_cull_margin = _margin(faces)


## A line one pixel wide from `from` to `to`, for the shader's `strips`.
static func _strip(lines: ImmediateMesh, from: Vector3, to: Vector3) -> void:
	lines.surface_set_normal((to - from).normalized())
	for v: Vector2 in STRIP:
		lines.surface_set_uv(v)
		lines.surface_add_vertex(from if v.x < 0.0 else to)


## The cull margin for lines round `faces` (each a cell first): the shaders draw them their height times PixelView.slope
## north, so without it they went high up in a low view.
static func _margin(faces: Array) -> float:
	var top := 0.0
	for f: Array in faces:
		top = maxf(top, absf(f[0].y + 1) * CELL)
	return 16.0 + top * maxf(PixelView.slope, 1.0)


## Marks the ground the locked action button digs by dashes round it, whole ones at its corners. `rim` (WorkDig.rim) is
## the cells beside it, each with its side toward it (a unit across the ground) and whether its dash is whole; [] hides it.
func show_site(rim: Array) -> void:
	if rim == _site_shown:
		return
	_site_shown = rim
	var lines: ImmediateMesh = _site.mesh
	lines.clear_surfaces()
	_site.visible = not rim.is_empty()
	if rim.is_empty():
		return
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	lines.surface_set_color(UiStyle.INK)
	for r: Array in rim:
		var a := Vector3(r[0]) * CELL + Vector3(INSET, INSET, INSET)
		var b := Vector3(r[0] + Vector3i.ONE) * CELL - Vector3(INSET, INSET, INSET)
		var s: Vector2i = r[1]
		var from := Vector3(a.x if s.x <= 0 else b.x, b.y, a.z if s.y <= 0 else b.z)
		var to := Vector3(b.x if s.x >= 0 else a.x, b.y, b.z if s.y >= 0 else a.z)
		_strip(lines, from if r[2] else from.lerp(to, 0.25), to if r[2] else from.lerp(to, 0.75))
	lines.surface_end()
	_site.extra_cull_margin = _margin(rim)


## Which face of `c` the frame goes round: one square on the screen, the one that shows.
func _face(c: Vector3i, side: Vector2i) -> int:
	if world == null:
		return TOP
	if not world.is_solid(c.x, c.y, c.z):
		return FLOOR
	if world.is_solid(c.x, c.y + 1, c.z) and not world.is_solid(c.x + side.x, c.y, c.z + side.y):
		return SIDE
	return TOP


## The side of a cell that faces the camera most (south in the default view; of two
## as near on a diagonal, the north or south one).
static func _side() -> Vector2i:
	var toward := -PixelView.up
	if absf(toward.y) >= absf(toward.x) - 0.01:
		return Vector2i(0, 1 if toward.y > 0.0 else -1)
	return Vector2i(1 if toward.x > 0.0 else -1, 0)


## Shows whole cells as see-through bodies over everything, each group merged (no faces
## between its cells, a light rim along its edges): `good` white, `bad` red, the box `box`
## faint red (what a stroke takes the ghost off), `cut` the ground a figure cuts away. The build mode's strokes (user
## 2026-11-23, until then frames), whole over the level cut and the build cut (user 2026-12-07).
func show_boxes(good: Array, bad: Array, box: Array = [], cut: Array = []) -> void:
	var key := [good, bad, box, cut]
	if _boxes_shown == key:
		return
	_boxes_shown = key
	_bodies.mesh = PlanGhost.bodies([[box, BOX_TINT], [cut, PlanGhost.CUT], [bad, PlanGhost.BAD], [good, PlanGhost.FIT]],
		PlanGhost.stroke_material())
	_bodies.visible = _bodies.mesh != null


## Whether a stroke's bodies show now (show_boxes, show_sheets).
func shows_boxes() -> bool:
	return _bodies.visible


## Shows ground cells as flat sheets on their tops over everything, as show_boxes does
## bodies (PlanGhost.sheets): `good` white, `bad` red. The farming mode's strokes, which
## mark the ground, not a volume (user 2026-12-19: a flat frame as a road's marking).
func show_sheets(good: Array, bad: Array) -> void:
	var key := ["sheets", good, bad]
	if _boxes_shown == key:
		return
	_boxes_shown = key
	_bodies.mesh = PlanGhost.sheets([[bad, PlanGhost.BAD], [good, PlanGhost.FIT]], PlanGhost.stroke_material(), world)
	_bodies.visible = _bodies.mesh != null
