extends "res://tests/unit/test_case.gd"
## The contact shadow (ambient occlusion) the chunk mesher bakes into the faces: their CONTACT edges and the code in the
## blue of their colours (MeshFaces.SHADE_SHAPE), read back from the meshes as world.gdshader reads them. Small worlds by
## a map of heights, natural ground (its corners cut, its steps sloping) or built (whole cubes).

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const ModelCells := preload("res://src/client/view/models/model_cells.gd")

## Which way a face looks: the directions of DIRS, then a sloping top and a wall across a cut corner.
const EAST := 0
const WEST := 1
const TOP := 2
const SOUTH := 4
const NORTH := 5
const SLOPING := 6
const ACROSS := 7
const EDGE_NAMES := "NSWE"
## The corners in a code, clockwise from the north-west.
const NW := 1
const NE := 2
const SE := 4
const SW := 8
const SHAPE := 1 << MeshFaces.SHADE_SHAPE

var sand: int = Mat.of_role("beach", Mat.STONE)


func run() -> void:
	_test_code()
	_test_corner()
	_test_overhang()
	_test_cliffs()
	_test_ledge()
	_test_wall_by_slope()
	_test_slope_by_wall()
	_test_ramps()
	_test_models()
	_test_trees()
	_test_masks()


## A world by its heights, a row of digits for each z, all of material `m`; natural ground, or built; `tall` levels high.
func _relief(rows: Array, m: int, natural := true, tall := 10) -> WorldData:
	var w := WorldData.new(tall, Vector2i(String(rows[0]).length(), rows.size()))
	for z in rows.size():
		for x in String(rows[z]).length():
			for y in int(String(rows[z])[x]):
				w.set_cell(x, y, z, m)
	if natural:
		for key: Vector2i in w.chunks:
			(w.chunks[key] as WorldData.Chunk).natural.fill(WorldData.WILD)
		w.rebuild_columns()
	w.refresh_shapes()
	return w


## The code in colour `color` of a face, as world.gdshader takes it.
static func _code(color: Color) -> int:
	return int((color.b if color.b < 0.3 else 1.0 - color.b) * 255.0 + 0.5) & 63


## The faces of the chunk at the origin by cell and way: what each of them carries, as [edges, code]: the edges with a
## contact shadow as capitals of EDGE_NAMES, those with an outline as small letters. `materials` is filled with the
## materials they are drawn in, by the same keys.
func _faces(w: WorldData, materials := {}) -> Dictionary:
	var arrays := (ChunkMesher.build_chunk(w, 0, 0, WorldData.CHUNK)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var words: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := {}
	for t in range(0, indices.size(), 3):
		var v := indices[t]
		var n := normals[v]
		var mid := (verts[v] + verts[indices[t + 1]] + verts[indices[t + 2]]) / (3.0 * WorldData.CELL) - n * 0.02
		var word := int(words[v].x + 0.5)
		var way := ChunkMesher.DIRS.find(Vector3i(n.round())) if n.abs()[n.abs().max_axis_index()] > 0.99 else ACROSS
		if word >> 14 & ChunkMesher.SLOPE and n.y > 0.1:
			way = SLOPING
		var edges := ""
		for e in 4:
			var line := word >> 6 + 2 * e & 3
			if line != 0:
				edges += EDGE_NAMES[e] if line == ChunkMesher.CONTACT else EDGE_NAMES[e].to_lower()
		var key := [Vector3i(mid.floor()), way]
		var face := [edges, _code(colors[v])]
		if not out.has(key):
			out[key] = []
			materials[key] = []
		if not face in out[key]:
			out[key].append(face)
		if not word & 63 in materials[key]:
			materials[key].append(word & 63)
	return out


## What the faces of `cell` looking `way` carry.
func _shows(faces: Dictionary, cell: Vector3i, way: int, want: Array, what: String) -> void:
	var got: Array = faces.get([cell, way], [])
	_check(got == [want], "%s: %s, not %s" % [what, want, got])


## Every code reaches the shader whole, natural and built, however the renderer turns a colour into bytes.
func _test_code() -> void:
	var buf := MeshBuffers.new()
	var square := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]
	var uvs := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for built in 2:
		for code in 64:
			var from := buf.colors.size()
			buf.quad(square, Vector3.UP, uvs, MeshFaces.shaded(Color(1, 1, 1), code), Vector2.ZERO)
			if built == 1:
				ChunkMesher.mark_built(buf, from, 5)
	var colors: PackedColorArray = buf.to_mesh(1.0).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var wrong := []
	for k in 128:
		var color := colors[4 * k]
		if _code(color) != k % 64 or (color.b < 0.3) != (k >= 64) or color.r != 1.0 or color.g != 1.0:
			wrong.append([k, color])
	_check(wrong.is_empty(), "each code of a natural and of a built face comes back as it was put (%s)" % [wrong])


## Round a lone block: the tops along its sides, and those at its corners by the corner alone; its walls by their foot.
func _test_corner() -> void:
	for natural: bool in [false, true]:
		# Natural stone has its corners cut straight: the shadow goes round the cut.
		var alone := SHAPE if natural else 0
		var faces := _faces(_relief(["1111111", "1111111", "1111111", "1112111", "1111111", "1111111", "1111111"], Mat.STONE, natural))
		var shaded := {}
		for key: Array in faces:
			if key[1] == TOP and key[0].y == 0 and key[0].x in range(1, 6) and key[0].z in range(1, 6) and faces[key] != [["", 0]]:
				shaded[key[0]] = faces[key]
		if not natural:
			_check(shaded == {Vector3i(3, 0, 2): [["S", 0]], Vector3i(3, 0, 4): [["N", 0]], Vector3i(2, 0, 3): [["E", 0]],
				Vector3i(4, 0, 3): [["W", 0]], Vector3i(2, 0, 2): [["", SE]], Vector3i(4, 0, 2): [["", SW]],
				Vector3i(2, 0, 4): [["", NE]], Vector3i(4, 0, 4): [["", NW]]},
				"the eight tops round a block are shaded by its sides and corners, no other (%s)" % [shaded])
			for way: int in [EAST, WEST, SOUTH, NORTH]:
				_shows(faces, Vector3i(3, 1, 3), way, ["Swe", 0], "the wall of a lone block by the ground at its foot")
		else:
			_check(shaded.get(Vector3i(2, 0, 2)) == [["", SE | alone]] and shaded.get(Vector3i(4, 0, 4)) == [["", NW | alone]]
				and shaded.get(Vector3i(3, 0, 2)) == [["S", SE | SW | alone]] and shaded.get(Vector3i(2, 0, 3)) == [["E", NE | SE | alone]],
				"the shadow goes round the cut corners of a natural block (%s)" % [shaded])


## What hangs over the cell in front shades the wall under it, and round its corners the wall beside.
func _test_overhang() -> void:
	var w := _relief(["1111111", "1111111", "4444444", "1111111", "1111111", "1111111"], Mat.STONE, false)
	w.set_cell(3, 3, 3, Mat.STONE)
	var faces := _faces(w)
	_shows(faces, Vector3i(3, 2, 2), SOUTH, ["N", 0], "the wall under a block that comes out of it")
	_shows(faces, Vector3i(2, 2, 2), SOUTH, ["", NE], "the wall beside, by the block's lower corner")
	_shows(faces, Vector3i(4, 2, 2), SOUTH, ["", NW], "the wall on its other side")
	_shows(faces, Vector3i(2, 3, 2), SOUTH, ["E", 0], "the wall the block comes out beside")
	_shows(faces, Vector3i(4, 3, 2), SOUTH, ["W", 0], "the same on its other side")
	_shows(faces, Vector3i(3, 1, 2), SOUTH, ["S", 0], "the wall two levels under it, by its foot alone")


## A cliff on the diagonal casts its shadow at its foot, not at every level on the way up (dark squares on the walls, the
## user's picture of 2026-12-22); a corner of it goes by the material's shape.
func _test_cliffs() -> void:
	for m: int in [Mat.STONE, Mat.DIRT, sand]:
		var rows := []
		for z in 10:
			var row := ""
			for x in 10:
				row += "5" if x + z < 9 else "1"
			rows.append(row)
		var faces := _faces(_relief(rows, m))
		var above := []
		for key: Array in faces:
			if key[0].y > 1 and key[1] != TOP and key[0].x in range(1, 9) and key[0].z in range(1, 9):
				for face: Array in faces[key]:
					if face[1] != 0 or face[0] != face[0].to_lower():
						above.append([key, face])
		_check(above.is_empty(), "nothing shades a diagonal cliff of %s over its first level (%s)" % [Mat.RECORDS[m].id, above])
		_shows(faces, Vector3i(4, 1, 4), ACROSS, ["S", 0], "the foot of that cliff")
		_shows(faces, Vector3i(4, 0, 5), TOP, ["NW", SHAPE | NW | NE | SW], "the ground in a corner of its stairs, filled on the diagonal")
		_shows(faces, Vector3i(4, 0, 6), TOP, ["", SHAPE | NW], "the ground before one of its corners")
		# A corner of a plateau and one between two walls.
		var shape: int = (1 + Mat.corner_shape[m]) * SHAPE
		faces = _faces(_relief(["3333111", "3333111", "3333111", "3333111", "1111111", "1111111", "1111111"], m))
		_shows(faces, Vector3i(4, 0, 4), TOP, ["", shape | NW], "the ground at the corner of a plateau")
		_shows(faces, Vector3i(4, 0, 3), TOP, ["W", shape | SW], "the ground beside it, where the wall is cut back")
		faces = _faces(_relief(["3333333", "3333333", "3333333", "3331111", "3331111", "3331111", "3331111"], m))
		_shows(faces, Vector3i(3, 0, 3), TOP, ["NW", shape | NW], "the ground in the corner between two walls")
	_check(Mat.corner_shape[Mat.STONE] != Mat.corner_shape[Mat.DIRT] and Mat.corner_shape[Mat.DIRT] != Mat.corner_shape[sand],
		"stone, soil and sand have corners of their own")


## Where a corner is cut on one level and whole under it (another column stands beyond it), the bit of ground between is a
## ledge: no lines on it, and over it a shadow as short.
func _test_ledge() -> void:
	var faces := _faces(_relief(["11111", "11111", "11411", "11131", "11111"], Mat.STONE))
	var walls: Array = faces.get([Vector3i(2, 3, 2), ACROSS], [])
	_check(walls.size() == 2 and ["S", MeshFaces.FOOT_LEDGE] in walls and ["", 0] in walls,
		"over a ledge the shadow is short, the other corners go on down (%s)" % [walls])
	_shows(faces, Vector3i(2, 2, 2), TOP, ["", SHAPE], "a ledge under a cut corner has no lines along its edges")


## The wall over a slope that begins beside it is shaded along the slope, with no upright band where the slope begins (the
## user's picture of 2026-12-22).
func _test_wall_by_slope() -> void:
	for east: bool in [true, false]:
		var rows := ["44444444", "44444444", "44444444", "11112222", "11112222", "11112222", "11112222"]
		if not east:
			for z in rows.size():
				rows[z] = String(rows[z]).reverse()
		var w := _relief(rows, Mat.DIRT)
		var x := func(at: int) -> int: return at if east else 7 - at
		_check(w.shape_now(x.call(4), 1, 3) & 15 != 0, "the step beside the cliff slopes")
		var faces := _faces(w)
		var rises := MeshFaces.FOOT_RISES_E if east else MeshFaces.FOOT_RISES_W
		_shows(faces, Vector3i(x.call(3), 1, 2), SOUTH, ["S", 0], "the wall before the slope begins")
		_shows(faces, Vector3i(x.call(4), 1, 2), SOUTH, ["S", rises], "the wall over the slope")
		_shows(faces, Vector3i(x.call(4), 2, 2), SOUTH, ["", rises], "the wall on the level over it")
		_shows(faces, Vector3i(x.call(5), 2, 2), SOUTH, ["S", 0], "the wall past the slope")


## A slope by a wall is shaded along it, out toward the end where the wall gets no higher than the slope; each cell of it
## by what stands beside itself and in its own material, though all of one shape are one surface made once. The level
## ground at the foot of a curved slope is not shaded (the user's pick, 2026-12-18).
func _test_slope_by_wall() -> void:
	for high in [4, 2]:
		var wall := str(high).repeat(8)
		var w := _relief([wall, wall, wall, "11112222", "11112222", "11112222", "11112222"], Mat.DIRT)
		for z in 3:
			for x in 8:
				for y in range(1, high):
					w.set_cell(x, y, z, Mat.STONE)
					w.set_natural(x, y, z, true)
		w.set_cell(4, 1, 4, sand)
		w.set_natural(4, 1, 4, true)
		w.refresh_shapes()
		var materials := {}
		var faces := _faces(w, materials)
		_shows(faces, Vector3i(4, 1, 3), SLOPING, ["N", 0 if high == 4 else NE], "a slope by a wall %d high" % high)
		_shows(faces, Vector3i(4, 1, 4), SLOPING, ["", 0], "the slope a cell farther")
		_check(materials[[Vector3i(4, 1, 3), SLOPING]] == [Mat.DIRT] and materials[[Vector3i(4, 1, 4), SLOPING]] == [sand],
			"each cell of a slope is drawn in its own material")
		_shows(faces, Vector3i(3, 0, 5), TOP, ["", 0], "the level ground at the foot of a slope")


## A built ramp stands there as what it is: the wall along it is shaded along its slope, the wall it goes up to as by a
## whole block, the ground beside it out toward its low end.
func _test_ramps() -> void:
	var rows := ["1111111", "1111111", "4444444", "1111111", "1111111", "1111111"]
	for turn in 4:
		var w := _relief(rows, Mat.STONE, false)
		w.set_cell(3, 1, 3, Mat.STONE)
		w.set_form(3, 1, 3, WorldData.FORM_RAMP | turn << 2)
		var faces := _faces(w)
		var over := Vector3i(3, 2, 2)
		if turn == 0:
			_shows(faces, Vector3i(2, 1, 2), SOUTH, ["SE", 0], "the wall beside a ramp that goes up to it")
			_shows(faces, Vector3i(4, 1, 2), SOUTH, ["SW", 0], "the same on its other side")
			_shows(faces, over, SOUTH, ["S", 0], "the wall over that ramp")
			_shows(faces, Vector3i(3, 1, 3), EAST, ["SW", 0], "the side of the ramp, by the ground and the wall")
			_shows(faces, Vector3i(3, 1, 3), SLOPING, ["N", 0], "the top of the ramp, by the wall")
			_shows(faces, Vector3i(2, 0, 3), TOP, ["NE", SE], "the ground beside the ramp")
			_shows(faces, Vector3i(4, 0, 3), TOP, ["NW", SW], "the same on its other side")
		elif turn == 2:
			_shows(faces, Vector3i(3, 1, 2), SOUTH, ["S", 0], "the wall at the low end of a ramp")
			_shows(faces, Vector3i(2, 1, 2), SOUTH, ["S", 0], "the wall beside that ramp")
		else:
			var rises := MeshFaces.RAMP_RISES_E if turn == 1 else MeshFaces.RAMP_RISES_W
			_shows(faces, Vector3i(3, 1, 2), SOUTH, ["S", rises], "the wall along a ramp")
			_shows(faces, over, SOUTH, ["", rises], "the wall on the level over it")
			_shows(faces, Vector3i(3, 0, 4), TOP, ["N", NW if turn == 1 else NE], "the ground beside that ramp")


## A voxel model standing in its cell (a crystal's druse) casts no cube's shadow. What it and a ramp are for the shadow
## (Job.lean) is for the shadow alone: the rest of the mesh goes by the world's shapes.
func _test_models() -> void:
	var kept := MeshFaces.model_cells
	var ways := ModelCells.ways(MeshBuffers.new())
	var w := _relief(["11111", "11111", "11111", "11111", "11111"], Mat.DIRT, false)
	w.set_cell(2, 1, 2, Mat.STONE)
	var cube := _shaded_tops(w)
	MeshFaces.model_cells = {Mat.STONE: ways}
	var model := _shaded_tops(w)
	w.set_cell(3, 1, 3, Mat.DIRT)
	w.set_form(3, 1, 3, WorldData.FORM_RAMP)
	var job := ChunkMesher.start(w, 0, 0, WorldData.CHUNK)
	while job.prep > 0:
		ChunkMesher.step(job, 1)
	MeshFaces.model_cells = kept
	_check(cube == 8 and model == 0, "a block shades the eight tops round it, a voxel model in its place none (%d, %d)" % [cube, model])
	var at := 2 * job.dy + (2 + ChunkMesher.PAD) * (job.dz + 1)
	var ramp := at + job.dz + 1
	_check(job.lean[at] == 15 and job.lean[ramp] == 12 and job.sh[at] == 0 and job.sh[ramp] == 0,
		"the shapes of the shadow are its own (%d, %d; the world's %d, %d)" % [job.lean[at], job.lean[ramp], job.sh[at], job.sh[ramp]])


## The wood that draws a body of its own is no wall (its shadow goes by its bark, wood_shade_test): with trees set among
## blocks and ramps every face keeps the shadow and the outlines it had without them. (Natural ground takes other shapes
## beside a tree.)
func _test_trees() -> void:
	reseed("_test_trees")
	var rows := []
	for z in 16:
		var row := ""
		for x in 16:
			row += str(1 + randi() % 3)
		rows.append(row)
	var w := _relief(rows, Mat.DIRT, false, 40)
	for k in 24:
		# Between the trees' columns.
		var x := randi() % 8 * 2
		var z := randi() % 16
		w.set_cell(x, w.surface_y(x, z), z, Mat.STONE)
		w.set_form(x, w.surface_y(x, z) - 1, z, WorldData.FORM_RAMP | k % 4 << 2)
	w.refresh_shapes()
	var bare := _faces(w)
	for k in 16:
		var col := Vector2i(1 + k % 4 * 4, 1 + k / 4 * 4 + k % 3)
		Growth.place(w, col.x, w.surface_y(col.x, col.y), col.y, Trees.index("plants:birch"))
	w.refresh_shapes()
	var wooded := _faces(w)
	var nothing := [["", 0]]
	var wrong := []
	var shaded := 0
	for key: Array in bare.merged(wooded):
		shaded += int(bare.get(key, nothing) != nothing)
		# (The foot of a trunk walled in on all sides is a block of wood: it has faces, and hides those toward it.)
		var cell: Vector3i = key[0]
		var by: Vector3i = cell + ChunkMesher.DIRS[key[1]] if key[1] < 6 else cell
		var wood := w.get_cell(cell.x, cell.y, cell.z) == Mat.LOG or w.get_cell(by.x, by.y, by.z) == Mat.LOG
		if bare.get(key, nothing) != wooded.get(key, nothing) and not (wood and bare.has(key) != wooded.has(key)):
			wrong.append([key, bare.get(key), wooded.get(key)])
	_check(shaded > 300 and wrong.is_empty(), "trees change the shadow or the outline of no face of %d (%d: %s)" % [shaded,
		wrong.size(), wrong.slice(0, 5)])


## How many tops of level 0 carry a contact shadow.
func _shaded_tops(w: WorldData) -> int:
	var faces := _faces(w)
	var out := 0
	for key: Array in faces:
		if key[1] == TOP and key[0].y == 0:
			out += int(faces[key].any(func(face: Array) -> bool: return face[1] != 0 or face[0] != face[0].to_lower()))
	return out


## The masks of the columns (Job.open_cols, whole_cols) only spare work: with something beside every cell by them the meshes
## come out the same.
func _test_masks() -> void:
	reseed("_test_masks")
	for natural: bool in [true, false]:
		var rows := []
		for z in 16:
			var row := ""
			for x in 16:
				row += str(1 + randi() % 3 if x < 8 else clampi((x + z) / 4 + randi() % 2 - 2, 1, 7))
			rows.append(row)
		var w := _relief(rows, Mat.DIRT, natural)
		for k in 60:
			var cell := Vector3i(randi() % 16, randi() % 8, randi() % 16)
			w.set_cell(cell.x, cell.y, cell.z, [Mat.STONE, sand, Mat.AIR, Mat.WATER, Mat.LEAVES][k % 5])
			w.set_natural(cell.x, cell.y, cell.z, natural and k % 3 != 0)
		for k in 20:
			var x := randi() % 16
			var z := randi() % 16
			var y: int = w.surface_y(x, z)
			w.set_cell(x, y, z, Mat.STONE)
			w.set_form(x, y, z, WorldData.FORM_RAMP | k % 4 << 2)
		w.refresh_shapes()
		var spared := _built_by(w, false)
		var full := _built_by(w, true)
		_check(spared.verts.size() > 1000 and spared.verts == full.verts and spared.uv2s == full.uv2s and spared.colors == full.colors
			and spared.indices == full.indices, "the column masks spare work only, %s ground" % ["natural" if natural else "built"])


## The buffers of the chunk at the origin; `full`: as if something rose beside every cell.
func _built_by(w: WorldData, full: bool) -> MeshBuffers:
	var job := ChunkMesher.start(w, 0, 0, WorldData.CHUNK)
	while job.prep > 0:
		ChunkMesher.step(job, 1)
	if full:
		job.open_cols.fill(0)
		job.whole_cols.fill(-1)
	while not ChunkMesher.step(job, 1 << 30):
		pass
	return job.solid
