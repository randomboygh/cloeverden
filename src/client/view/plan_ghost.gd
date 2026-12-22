extends RefCounted
## Plain see-through bodies of cells (user 2026-11-22): the faces of the cells merged into
## one body per kind, no face between two cells of the same kind, so a wall of five
## blocks is one wall. For the blueprint (PlanView: `build`) the ground to dig out
## (Plans.CUT), red, drawn through the ground over it, fences, cold blue, a post with
## rails to the fence cells beside it, and roads, a cold blue sheet on the ground they go
## into (its blocks are PlanBlocks'); blocks to build here
## are cold blue, a form (Plans.forms: a ramp, an upturned ramp, stairs) as FormMesher lays
## it out, a face against a solid block of the world left out (it would only flicker
## against it). For the build mode's strokes (Cursor.show_boxes: `bodies`) whole cubes.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Forms := preload("res://src/client/world/form_mesher.gd")
const Plans := preload("res://src/shared/game/plans.gd")
const ThroughShader := preload("res://shaders/plan_through.gdshader")

const CELL := WorldData.CELL
const DIRS := Forms.DIRS
## The tints and how much they hide what is behind (alpha).
const BUILD := Color(0.45, 0.72, 1.0, 0.5)
const CUT := Color(1.0, 0.2, 0.16, 0.32)
## A road's sheet (_road): bluer and denser than a block's, as it is a sheet, not a body.
const ROAD := Color(0.45, 0.72, 1.0, 0.6)
## The build mode's strokes (stroke_material): the cells that fit white, less see-through than the blueprint (user
## 2026-11-23), those that do not red.
const FIT := Color(1.0, 1.0, 1.0, 0.55)
const BAD := Color(1.0, 0.22, 0.18, 0.5)
## How finely a road's sheet follows the ground (quads a side) and how far over it it lies, in cells.
const ROAD_STEPS := 4
const ROAD_LIFT := 1.0 / 32.0
## The light of a face by the way it faces (DIRS order: E, W, up, down, S, N), so the
## body reads as a solid.
const SHADE := [0.8, 0.8, 1.0, 0.6, 0.9, 0.9]
## A fence's half thickness round the middle of its cell and its height, in cells.
const FENCE_HALF := 0.125
const FENCE_HIGH := 0.75
## A quad's corners on its face, for the rim (see _face).
const QUAD_UV := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
## The six faces of a cube cell in DIRS order, corners 0..1 per axis.
const CUBE := [
	[Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)],
	[Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)],
	[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)],
	[Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)],
]
## What `bodies` appends for a face, made once: its six vertices in the cell at 0, 0, 0 and their places on the face by
## its side (DIRS), their marks by its open edges (_rims).
static var _quads := _made_quads()
static var _quad_uvs := _made_uvs()
static var _quad_marks := _made_marks()
## The way from a cell to the one across edge k of its face on side d (DIRS): 4 * d + k.
static var _across := _made_across()


## The ghost of the blueprint cells `cells` (cell -> item, Plans.cells) that `pick` lets
## through, with forms `forms`, against world `world` (null: no world): a surface of what
## is built in material `built`, one of the ground dug out in `dug`; null when there is
## nothing to draw.
static func build(cells: Dictionary, forms: Dictionary, world, pick: Callable, built: Material, dug: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var cut_verts := PackedVector3Array()
	var cut_colors := PackedColorArray()
	# The kind of work in each cell drawn: 0 build, 1 dig out, 2 fence.
	var work := {}
	for c: Vector3i in cells:
		if pick.call(c):
			var v: String = cells[c]
			work[c] = 1 if v == Plans.CUT else (2 if Plans.is_fence(v) else (3 if Plans.is_road(v) else 0))
	for c: Vector3i in work:
		match work[c]:
			0:
				_block(verts, colors, c, int(forms.get(c, 0)), work, forms, world)
			1:
				_cut(cut_verts, cut_colors, c, work)
			2:
				_fence(verts, colors, c, work)
			3:
				_road(verts, colors, c, world)
	if verts.is_empty() and cut_verts.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for part: Array in [[verts, colors, built], [cut_verts, cut_colors, dug]]:
		if part[0].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = part[0]
		arrays[Mesh.ARRAY_COLOR] = part[1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[2])
	return mesh


## The look of the build mode's strokes (bodies, sheets): over everything, whole over the level cut and the build cut
## (user 2026-12-07).
static func stroke_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ThroughShader
	material.set_shader_parameter("cut", false)
	material.render_priority = 1
	return material


## The plain bodies of cubes `parts` ([cells, tint] each, a body per part) in material
## `mat`, a light rim along the edges of each body (user 2026-11-23: as the ground's
## edges are lit), none where two of its cells' faces meet flat; null when there are no
## cells. A stroke goes on to another cell at every few pixels of the finger, so its faces
## are appended ready made.
static func bodies(parts: Array, mat: Material) -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var marks := PackedVector2Array()
	for part: Array in parts:
		var cells := {}
		for c: Vector3i in part[0]:
			cells[c] = true
		var tints: Array[PackedColorArray] = []
		for d in 6:
			var tint := PackedColorArray()
			tint.resize(6)
			tint.fill(_lit(part[1], SHADE[d]))
			tints.append(tint)
		for c: Vector3i in cells:
			var place := Transform3D(Basis.IDENTITY, Vector3(c) * CELL)
			for d in 6:
				if not cells.has(c + DIRS[d]):
					verts.append_array(place * _quads[d])
					colors.append_array(tints[d])
					uvs.append_array(_quad_uvs[d])
					marks.append_array(_quad_marks[_rims(cells, c, d)])
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = marks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


static func _made_quads() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for d in 6:
		var verts := PackedVector3Array()
		_face(verts, PackedColorArray(), Vector3i.ZERO, CUBE[d], DIRS[d], FIT, d)
		out.append(verts)
	return out


static func _made_uvs() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for d in 6:
		var uvs := PackedVector2Array()
		_face(PackedVector3Array(), PackedColorArray(), Vector3i.ZERO, CUBE[d], DIRS[d], FIT, d, uvs, PackedVector2Array(), 0)
		out.append(uvs)
	return out


static func _made_marks() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for rims in 16:
		var marks := PackedVector2Array()
		marks.resize(6)
		marks.fill(Vector2(rims, 0))
		out.append(marks)
	return out


static func _made_across() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for d in 6:
		var pts: Array = CUBE[d]
		for k in 4:
			var way: Vector3 = pts[k] + pts[(k + 1) % 4] - pts[0] - pts[2]
			out.append(Vector3i(way.round()))
	return out


## Flat sheets on the tops of ground cells `parts` ([cells, tint] each, a sheet per part)
## in material `mat`, as a road's ghost lies (_road: a hair over the ground, following its
## slope in world `world`, a flat top with no world), a light rim along the outer edges of
## each sheet: the farming mode's strokes, cells with no height (user 2026-12-19: a flat
## frame as a road's marking, until then whole cubes); null when there are no cells.
static func sheets(parts: Array, mat: Material, world) -> ArrayMesh:
	var arrays := sheet_arrays()
	for part: Array in parts:
		var cells := {}
		for c: Vector3i in part[0]:
			cells[c] = true
		for c: Vector3i in cells:
			lay_sheet(arrays, c, cells, part[1], world)
	return sheet_mesh(arrays, mat)


## The empty arrays lay_sheet lays sheets into, a few cells a frame where there are many.
static func sheet_arrays() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
	return arrays


## Lays the sheet over the top of cell `c` of sheet `cells` (cell -> true) into `arrays`: one quad where the top is
## flat, ROAD_STEPS × ROAD_STEPS where it slopes.
static func lay_sheet(arrays: Array, c: Vector3i, cells: Dictionary, tint: Color, world) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	if world != null:
		world.refresh_shapes()
	var flat: bool = world == null or world.shape_now(c.x, c.y, c.z) & 15 == 0
	var n := 1 if flat else ROAD_STEPS
	var rims := _rims(cells, c, 2)
	var h := PackedFloat32Array()
	for j in n + 1:
		for i in n + 1:
			var top: float = 1.0 if flat else world.surface_height(c.x, c.y, c.z, float(i) / n, float(j) / n)
			h.append(top + ROAD_LIFT)
	for j in n:
		for i in n:
			# Two triangles wound clockwise seen from above (Godot's front), UV the
			# place on the top for the rim: x along z, y along x (as CUBE[2]'s corners).
			for k: int in [0, 2, 1, 0, 3, 2]:
				var q: Vector2i = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)][k]
				var fx := float(i + q.x) / n
				var fz := float(j + q.y) / n
				verts.append((Vector3(c) + Vector3(fx, h[(j + q.y) * (n + 1) + i + q.x], fz)) * CELL)
				colors.append(tint)
				uvs.append(Vector2(fz, fx))
				marks.append(Vector2(rims, 0))


## The mesh of the sheets laid into `arrays`, in material `mat`; null when there are none.
static func sheet_mesh(arrays: Array, mat: Material) -> ArrayMesh:
	if arrays[Mesh.ARRAY_VERTEX].is_empty():
		return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


## The edges of the face of cell `c` on side `d` (CUBE's corners) that are edges of the
## body (bit k: from corner k to the next): the face goes on flat into the cell beside
## across it only when that cell is there and open on side `d` too.
static func _rims(cells: Dictionary, c: Vector3i, d: int) -> int:
	var out: Vector3i = DIRS[d]
	var rims := 0
	for k in 4:
		var across := c + _across[4 * d + k]
		if not cells.has(across) or cells.has(across + out):
			rims |= 1 << k
	return rims


## A block to build at `c` of form `form`.
static func _block(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, form: int, work: Dictionary,
		forms: Dictionary, world) -> void:
	var kind := WorldData.form_kind(form)
	if kind == WorldData.FORM_CUBE:
		for d in 6:
			if not _hidden(c, d, -1, work, forms, world):
				_face(verts, colors, c, CUBE[d], DIRS[d], BUILD, d)
		return
	var turns := form >> 2 & 3
	for f: Array in Forms.SHAPES[kind]:
		var d := Forms.turn_dir(f[0], turns)
		if d >= 0 and _hidden(c, d, form if f[0] <= 1 else -1, work, forms, world):
			continue
		var pts: Array = []
		for p: Vector3 in f[2]:
			pts.append(Forms.turn(p, turns))
		var n: Vector3 = f[1]
		for k in turns:
			n = Vector3(-n.z, n.y, n.x)
		_face(verts, colors, c, pts, n, BUILD, d)


## Whether the face of block `c` on side `d` is hidden: a block to build beside it closes
## that side (or, `same` a form, the same form lies beside, its side the same face), or
## the world has a solid block there that is not to be dug out.
static func _hidden(c: Vector3i, d: int, same: int, work: Dictionary, forms: Dictionary, world) -> bool:
	var n: Vector3i = c + DIRS[d]
	var w: int = work.get(n, -1)
	if w == 0:
		var nf: int = forms.get(n, 0)
		return nf == same or Forms.covers_side(nf, d ^ 1)
	return w == -1 and world != null and world.is_solid(n.x, n.y, n.z)


## Ground to dig out at `c`: the faces not against more of it.
static func _cut(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, work: Dictionary) -> void:
	for d in 6:
		if work.get(c + DIRS[d], -1) != 1:
			_face(verts, colors, c, CUBE[d], DIRS[d], CUT, d)


## A road to lay into ground cell `c`: a flat sheet a hair over the top of the ground there,
## following its slope (WorldData.surface_height, ROAD_STEPS × ROAD_STEPS quads), as the
## road will lie; a flat top with no world.
static func _road(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, world) -> void:
	var n := ROAD_STEPS
	var h := PackedFloat32Array()
	for j in n + 1:
		for i in n + 1:
			var top: float = 1.0 if world == null else world.surface_height(c.x, c.y, c.z, float(i) / n, float(j) / n)
			h.append(top + ROAD_LIFT)
	for j in n:
		for i in n:
			var pts := []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				pts.append(Vector3(float(i + k.x) / n, h[(j + k.y) * (n + 1) + i + k.x], float(j + k.y) / n))
			_face(verts, colors, c, pts, Vector3.UP, ROAD, -1)


## A fence at `c`: a post in the middle with rails to the fence cells on each side (both
## ways along x when there are none).
static func _fence(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, work: Dictionary) -> void:
	var arms := []
	for d in [0, 1, 4, 5]:
		arms.append(work.get(c + DIRS[d], -1) == 2)
	if not arms.has(true):
		arms[0] = true
		arms[1] = true
	var lo := 0.5 - FENCE_HALF
	var hi := 0.5 + FENCE_HALF
	# The post, its sides where no rail goes on.
	_box(verts, colors, c, Vector3(lo, 0, lo), Vector3(hi, FENCE_HIGH, hi), [arms[0], arms[1], false, false, arms[2], arms[3]])
	# The rails: x from the post to the cell's side, open toward the post and toward the
	# next fence cell.
	var spans := [[Vector3(hi, 0, lo), Vector3(1, FENCE_HIGH, hi), 0], [Vector3(0, 0, lo), Vector3(lo, FENCE_HIGH, hi), 1],
		[Vector3(lo, 0, hi), Vector3(hi, FENCE_HIGH, 1), 4], [Vector3(lo, 0, 0), Vector3(hi, FENCE_HIGH, lo), 5]]
	for i in 4:
		if not arms[i]:
			continue
		var d: int = spans[i][2]
		var open := [false, false, false, false, false, false]
		open[d] = work.get(c + DIRS[d], -1) == 2
		open[d ^ 1] = true
		_box(verts, colors, c, spans[i][0], spans[i][1], open)


## A box from `a` to `b` (0..1 in cell `c`) without the sides `open` (DIRS order).
static func _box(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, a: Vector3, b: Vector3,
		open: Array) -> void:
	for d in 6:
		if open[d]:
			continue
		var pts: Array = []
		for p: Vector3 in CUBE[d]:
			pts.append(Vector3(lerpf(a.x, b.x, p.x), lerpf(a.y, b.y, p.y), lerpf(a.z, b.z, p.z)))
		_face(verts, colors, c, pts, DIRS[d], BUILD, d)


## Adds the face with corners `pts` (0..1 in cell `c`, 3 or 4) facing `n` (zero: worked
## out from the corners, away from the middle of the cell), as triangles wound so that
## it faces out, in tint `tint` lit as side `d` (DIRS; -1 inside the cell: by its normal).
## With `rims` 0 or more (a quad), each vertex also gets its place on the face (0..1, corner 0 at
## 0, 0, corner 1 at 1, 0) there and the face's open edges `rims` (bit k: from corner k
## to the next) in `marks`, for the light rim of plan_through.gdshader.
static func _face(verts: PackedVector3Array, colors: PackedColorArray, c: Vector3i, pts: Array, n: Vector3, tint: Color,
		d: int, uvs := PackedVector2Array(), marks := PackedVector2Array(), rims := -1) -> void:
	var a: Vector3 = pts[0]
	var b: Vector3 = pts[1]
	var e: Vector3 = pts[2]
	var cross := (b - a).cross(e - a)
	if n == Vector3.ZERO:
		var mid := Vector3.ZERO
		for p: Vector3 in pts:
			mid += p
		n = cross if cross.dot(mid / pts.size() - Vector3(0.5, 0.5, 0.5)) > 0.0 else -cross
	var shade: float
	if d >= 0:
		shade = SHADE[d]
	else:
		# A slope or a step inside the cell: lit as a top the more it faces up.
		var u := n.normalized()
		shade = lerpf(0.85, 1.0, maxf(u.y, 0.0)) if u.y >= 0.0 else 0.6
	var col := _lit(tint, shade)
	# Godot's front faces wind clockwise as seen from the front.
	var flip: bool = cross.dot(n) > 0.0
	var base := Vector3(c)
	for i in range(1, pts.size() - 1):
		var tri := [0, i + 1, i] if flip else [0, i, i + 1]
		for k: int in tri:
			verts.append((base + pts[k]) * CELL)
			colors.append(col)
			if rims >= 0:
				uvs.append(QUAD_UV[k])
				marks.append(Vector2(rims, 0))


## Tint `tint` in light `shade`, as see-through as it was.
static func _lit(tint: Color, shade: float) -> Color:
	return Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a)
