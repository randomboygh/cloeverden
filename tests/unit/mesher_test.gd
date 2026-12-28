extends "res://tests/unit/test_case.gd"
## The chunk meshes: cells, slopes and cut caps.

const Water := preload("res://src/client/world/water_mesher.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const WoodShade := preload("res://src/client/world/wood_shade.gd")
const Forms := preload("res://src/client/world/form_mesher.gd")


func run() -> void:
	_test_mesher()
	_test_cap()
	_test_built()
	_test_uncovered()
	_test_bank_trunk()
	_test_slope_by_trunk()
	_test_closed()
	_test_own_corners()
	_test_diagonal_step()
	_test_patch()
	_test_patch_lying()
	_test_patch_water()
	_test_way_order()
	_test_surf_out()
	_test_parts()
	_test_form_sides()


func _test_mesher() -> void:
	var w := WorldData.new(4, Vector2i(4, 4))
	w.set_cell(1, 1, 1, Mat.STONE)
	var meshes: Array = ChunkMesher.build_chunk(w, 0, 0, 16)
	var arrays: Array = (meshes[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_check(verts.size() == 24 and indices.size() == 36, "single cube has 6 faces")
	_check(meshes[1] == null, "no water mesh without water")
	# Godot treats clockwise triangles as front faces.
	var clockwise := true
	for t in range(0, indices.size(), 3):
		var p0 := verts[indices[t]]
		var p1 := verts[indices[t + 1]]
		var p2 := verts[indices[t + 2]]
		if (p1 - p0).cross(p2 - p0).dot(normals[indices[t]]) >= 0.0:
			clockwise = false
	_check(clockwise, "faces are wound clockwise")
	# UV2.x holds the material and the sides' tile as a flag bit; the shader takes the
	# underside's tile for a face looking down (see MeshFaces.pack, world.gdshader).
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var tiles_right := true
	for v in verts.size():
		var tile := _shader_tile(uv2[v].x, normals[v])
		var want := Mat.STONE * 3 + (0 if normals[v].y > 0.5 else (2 if normals[v].y < -0.5 else 1))
		tiles_right = tiles_right and tile == want
	_check(tiles_right, "each face of a cube draws its material's top, side or underside tile")
	_check(_shader_tile(ChunkMesher.pack(62 * 3 + 1, 255, 0), Vector3.FORWARD) == 62 * 3 + 1
		and _shader_tile(ChunkMesher.pack(62 * 3 + 2, 0, ChunkMesher.DIAG), Vector3.DOWN) == 62 * 3 + 2
		and _shader_tile(ChunkMesher.pack(40 * 3, 0, ChunkMesher.SLOPE), Vector3(0.6, 0.4, 0.0)) == 40 * 3
		and _shader_tile(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, ChunkMesher.FOLIAGE_VOXEL), Vector3.UP) == -1
		and ChunkMesher.pack(62 * 3 + 1, 255, 511) < float(1 << 24),
		"the last of %d materials packs, a voxel has no tile, UV2.x stays a whole float" % PixelTextures.MOST_MATERIALS)
	w.set_cell(2, 1, 1, Mat.STONE)
	meshes = ChunkMesher.build_chunk(w, 0, 0, 16)
	verts = (meshes[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(verts.size() == 40, "shared face between neighbours is culled")
	w.set_cell(0, 0, 0, Mat.WATER)
	meshes = ChunkMesher.build_chunk(w, 0, 0, 16)
	_check(meshes[1] != null, "water gets its own mesh")
	_check(verts[0].distance_to(verts[2]) < 0.75, "meshes are in world units, half a unit per cell")
	# A flat floor: its tops away from the edges are merged into rows.
	var f := WorldData.new(4, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			f.set_cell(x, 0, z, Mat.STONE)
	var tops := 0
	var rows := ChunkMesher.build_chunk(f, 0, 0, 16)[0] as ArrayMesh
	for n in rows.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
		tops += int(n.y > 0.9)
	# 28 tops on the rim have edges; the 6 rows of 6 inside are one quad each.
	_check(tops == (28 + 6) * 4, "plain tops in a row are drawn as one quad")
	# A pond: water away from the shore is merged into rows too, foam stays per cell.
	var pond := WorldData.new(3, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			pond.set_cell(x, 0, z, Mat.STONE)
			pond.set_cell(x, 1, z, Mat.STONE if x == 0 or z == 0 or x == 7 or z == 7 else Mat.WATER)
	var surface := ChunkMesher.build_chunk(pond, 0, 0, 16)[1] as ArrayMesh
	tops = 0
	for n in surface.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
		tops += int(n.y > 0.9)
	_check(tops == (20 + 4) * 4, "open water in a row is drawn as one quad")


func _test_cap() -> void:
	var w := WorldData.new(4, Vector2i(4, 4))
	w.set_cell(1, 0, 1, Mat.STONE)
	w.set_cell(1, 1, 1, Mat.STONE)
	w.set_cell(2, 0, 1, Mat.STONE)
	var cap := ChunkMesher.build_cap(w, 0)
	_check(cap != null and cap.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() == 4,
		"cap closes only cells covered from above")
	# The cap built chunk by chunk has the same tops as the one built at once.
	w = WorldData.new(4, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			for y in 3:
				if (x * 7 + z * 3) % 5 != 0 or y == 0:
					w.set_cell(x, y, z, Mat.STONE if (x + z) % 3 else Mat.DIRT)
	var whole := _mesh_area(ChunkMesher.build_cap(w, 1))
	var parts := 0.0
	for z0 in [0, 4]:
		for x0 in [0, 4]:
			parts += _mesh_area(ChunkMesher.build_cap(w, 1, x0, z0, 4))
	_check(whole > 0.0 and absf(parts - whole) < 0.001, "cap built chunk by chunk covers the same area")
	# West and north of the origin too: a row of whole tops there is one run.
	w = WorldData.new(4)
	w.add_chunk(WorldData.chunk_key(-6, -5))
	for x in range(-6, -2):
		w.set_cell(x, 0, -5, Mat.STONE)
		w.set_cell(x, 1, -5, Mat.STONE)
	var key := WorldData.chunk_key(-6, -5)
	var west := _mesh_area(ChunkMesher.build_cap(w, 0, key.x * WorldData.CHUNK, key.y * WorldData.CHUNK))
	_check(absf(west - 4.0 * WorldData.CELL * WorldData.CELL) < 0.001, "cap closes whole tops at negative x as well")
	# In the corners of a pit it ends at their walls, which are rounded as the ground a level up (soil under sand here).
	var pit := ["33333", "30003", "30003", "30003", "33333"]
	var mixed := _mesh_area(ChunkMesher.build_cap(_ground(pit, [Mat.DIRT, Mat.DIRT, Mat.BEACH]), 1))
	var sand := _mesh_area(ChunkMesher.build_cap(_ground(pit, [Mat.DIRT, Mat.BEACH]), 1))
	_check(absf(mixed - sand) < 0.001, "a cap over a filled corner is rounded as the wall under it")


## Whether world.gdshader takes a face of vertex colour `color` for a built cell's: its blue counts up from
## ChunkMesher.BUILT_BLUE, a natural one's down from 1 (MeshFaces.shaded).
static func _marked(color: Color) -> bool:
	return color.b < 0.3


## The build cut of the floors (ChunkStreamer.build_cut) leaves out only built cells: their
## faces are marked in the blue of their colours, the generator's (WorldData.WILD) are not; plain tops
## of the two are never one quad; a cap of the cut closes only what was built.
func _test_built() -> void:
	var w := WorldData.new(4, Vector2i(8, 8))
	w.set_cell(1, 1, 1, Mat.STONE)
	w.set_natural(1, 1, 1, true)
	w.set_cell(4, 1, 1, Mat.STONE)
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var marked := true
	for v in verts.size():
		var built := verts[v].x > 1.0 * WorldData.CELL * 3.0
		marked = marked and _marked(colors[v]) == built and colors[v].r == 1.0
	_check(verts.size() == 48 and marked, "a built cell's faces are marked, a natural one's not")
	# A floor of 8 × 8, its middle rows natural in the west half and built in the east one.
	var f := WorldData.new(4, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			f.set_cell(x, 0, z, Mat.STONE)
			f.set_natural(x, 0, z, x > 0 and x < 4 and z > 0 and z < 7)
	var rows := (ChunkMesher.build_chunk(f, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var tops := 0
	var built_tops := 0
	for k in rows[Mesh.ARRAY_NORMAL].size():
		if rows[Mesh.ARRAY_NORMAL][k].y > 0.9:
			tops += 1
			built_tops += int(_marked(rows[Mesh.ARRAY_COLOR][k]))
	# 28 tops on the rim, then each of the 6 rows inside in two quads: 3 natural, 3 built.
	_check(tops == (28 + 6 * 2) * 4 and built_tops == (28 + 6) * 4,
		"plain tops of built and natural cells are merged apart (%d tops, %d built)" % [tops, built_tops])
	# A cut over level 0 of two solid levels 8 × 8, the upper natural in the west half: the
	# build cut's caps close only the built east half (32), and the natural half's side
	# toward the built cells left out (8, see _test_uncovered).
	var c := WorldData.new(4, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			c.set_cell(x, 0, z, Mat.STONE)
			c.set_cell(x, 1, z, Mat.STONE)
			c.set_natural(x, 1, z, x < 4)
	var built_area := _mesh_area(ChunkMesher.build_cap(c, 0, 0, 0, WorldData.CHUNK, true))
	var all_area := _mesh_area(ChunkMesher.build_cap(c, 0))
	_check(absf(built_area - 40.0 * WorldData.CELL * WorldData.CELL) < 0.001 and all_area > built_area * 1.5,
		"the build cut's caps close only built cells (%.2f of %.2f)" % [built_area, all_area])


## The ground a building stood on or in, uncovered by the build cut of the floors under
## it, is closed by dark caps (ChunkMesher._uncovered, the user's ask 2026-11-27), not left
## open to the sky: the tops of natural cells under the built cells left out, and their
## sides toward them.
func _test_uncovered() -> void:
	var CELL := WorldData.CELL
	for sunk in [false, true]:
		# Natural ground three levels deep, 8 × 8, and a floor of 3 × 3 on it (level 3) or in
		# place of its top cells (level 2).
		var w := WorldData.new(6, Vector2i(8, 8))
		for z in 8:
			for x in 8:
				for y in 3:
					w.set_cell(x, y, z, Mat.STONE)
					w.set_natural(x, y, z, true)
		var floor_y := 2 if sunk else 3
		for z in range(2, 5):
			for x in range(2, 5):
				w.set_cell(x, floor_y, z, Mat.STONE)
		var mesh := ChunkMesher.build_cap(w, 0, 0, 0, WorldData.CHUNK, true)
		var tops := 0
		var sides := 0
		var top_y := true
		var toward := true
		if mesh != null:
			var arrays := mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for v in verts.size():
				if normals[v].y > 0.9:
					tops += 1
					top_y = top_y and absf(verts[v].y - (floor_y - ChunkMesher.CAP_SINK) * CELL) < 0.001
				else:
					sides += 1
					# A side faces the floor's middle column, from the ring of cells round it.
					var mid := Vector3(3.5, 0.0, 3.5) * CELL
					var out := Vector3(verts[v].x, 0.0, verts[v].z) - mid
					toward = toward and out.dot(normals[v]) < 0.0
		# On the ground: the tops under the floor only. In it: those, and the sides of the
		# ring of natural cells round the hole, three a side.
		_check(tops == 9 * 4 and top_y and sides == (12 * 4 if sunk else 0) and toward,
			"the ground under a floor %s it left out shows dark tops and sides (%d tops, %d sides)"
				% ["in" if sunk else "on", tops / 4, sides / 4])
		# The cut over the floor uncovers nothing.
		_check(_mesh_area(ChunkMesher.build_cap(w, floor_y, 0, 0, WorldData.CHUNK, true)) == 0.0,
			"a cut over the floor %s the ground uncovers nothing" % ["in" if sunk else "on"])


## A tree's foot against a bank a level higher on its west and north, as by a river: its
## bark goes down to the ground (cut corners, not a block of wood), and the bank's face
## towards it shows round the bark.
func _test_bank_trunk() -> void:
	var w := WorldData.new(8, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			w.set_cell(x, 0, z, Mat.DIRT)
			if z < 3 or x < 3 and z == 3:
				w.set_cell(x, 1, z, Mat.DIRT)
	for y in range(1, 4):
		w.set_cell(3, y, 3, Mat.LOG)
	w.set_cell(3, 4, 3, Mat.LEAVES)
	w.trees[Vector2i(3, 3)] = 0
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cut := false
	var bank := false
	var plain := true
	var c := WorldData.CELL
	for v in verts.size():
		var p := verts[v] / c
		var n := normals[v]
		var foot := p.y >= 1.0 and p.y < 1.75 and p.x >= 3.0 and p.x <= 4.0 and p.z >= 3.0 and p.z <= 4.0
		cut = cut or foot and absf(n.x) > 0.3 and absf(n.z) > 0.3
		bank = bank or n.x > 0.9 and absf(p.x - 3.0) < 0.001 and p.z >= 3.0 and p.z <= 4.0 and p.y >= 1.0
		if absf(n.x) > 0.3 and absf(n.z) > 0.3:
			plain = plain and _marked(colors[v]) and colors[v].b < 1.0 / 255.0
	_check(cut, "a tree's foot against a bank is bark with cut corners, not a block of wood")
	_check(bank, "the bank beside a tree's foot draws its face towards the trunk")
	_check(plain, "the tone of the bark of a tree that grew is not taken for the code of a contact shadow")


## A tree beside a slope down to the west, in the slope's level: the slope's side towards the trunk is
## drawn, since the trunk is thinner than its cell (left out, a hole showed in the hillside
## beside every trunk, 2026-12-02).
func _test_slope_by_trunk() -> void:
	var w := WorldData.new(8, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			w.set_cell(x, 0, z, Mat.DIRT)
			if x >= 4:
				w.set_cell(x, 1, z, Mat.DIRT)
	# The tree stands at the foot of the edge, in the higher ground's level, south of a
	# cell sloping down to the west.
	for y in range(1, 4):
		w.set_cell(4, y, 4, Mat.LOG)
	w.set_cell(4, 4, 4, Mat.LEAVES)
	w.trees[Vector2i(4, 4)] = 0
	(w.chunks[Vector2i.ZERO] as WorldData.Chunk).natural.fill(WorldData.WILD)
	w.rebuild_columns()
	w.refresh_shapes()
	_check(w.shape_now(4, 1, 3) & 15 != 0, "the edge of the higher ground beside the tree slopes")
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var side := false
	for v in verts.size():
		var p := verts[v] / WorldData.CELL
		side = side or normals[v].z > 0.9 and absf(p.z - 4.0) < 0.001 and p.x > 4.0 and p.x < 5.0 and p.y > 1.001
	_check(side, "a slope draws its side towards a tree's trunk beside it")


## Nothing shows through the ground: where corners of other shapes are cut one over another (on a column of clay over
## sand a slit let the lit ground behind it through, the user's report, 2026-12-23), and round a steep slope going on
## down past its level: beside a wall, beside a filled corner, at its end.
func _test_closed() -> void:
	# Each of a sharp, a soft and a round corner over each other one.
	var layers := [Mat.DIRT, Mat.DIRT, Mat.BEACH, Mat.DIRT, Mat.STONE, Mat.BEACH, Mat.STONE, Mat.DIRT]
	var w := _ground(["000", "070", "000"], layers)
	_check(w.shape_now(7, 7, 7) >> 4 == 15 and w.shape_now(7, 1, 7) >> 4 == 15, "a lone column is cut at every corner")
	_check(_looked_into(w, Vector3(7.5, 4.5, 7.5), Vector2(1.5, 4.0)) == 0,
		"no slit between the layers of a column whose corners are shaped otherwise")
	# Bits of the hills where such holes were (worlds 14 and 751530791).
	w = _ground(["22244444", "22244444", "12245444", "12224444", "11424344", "44444334"], [Mat.DIRT], 3)
	_check(w.shape_now(7, 3, 7) & 15 == 13 and _looked_into(w, Vector3(8.0, 4.0, 8.0), Vector2(2.5, 2.5)) == 0,
		"a wall beside a slope going on down past its foot is drawn")
	w = _ground(["666555555", "665545544", "555555344", "555533344", "555533334", "553322333", "333222334"], [Mat.DIRT], 4)
	_check(w.shape_now(6, 4, 7) & 15 == 4 and w.shape_now(7, 4, 7) >> 4 == 1
		and _looked_into(w, Vector3(7.5, 4.0, 7.5), Vector2(2.5, 2.5)) == 0, "the side of a filled corner beside one is drawn")
	w = _ground(["221111111", "322111111", "432211111", "544321111", "654422111", "665442211", "766544221", "776654322"],
		[Mat.DIRT])
	_check(_looked_into(w, Vector3(7.5, 3.0, 8.0), Vector2(3.5, 3.5)) == 0, "the end of a slope is closed up to its surface")


## A face tells across which of its corners its own ground goes on where another lies beside (OWN_CORNERS): the shader turns
## the border there. A patch's corner is in another cell than those beside it, on level ground, on a slope and on a wall.
func _test_own_corners() -> void:
	# Clay in the south-east of sand and of a hill of soil, its corner at the cell (8, 8) and on the slope at (8, 7).
	for hill in [false, true]:
		var z0 := 7 if hill else 8
		var w := _ground(["2", "2", "1", "1"] if hill else ["1"], [Mat.DIRT if hill else Mat.BEACH])
		var y := 2 if hill else 1
		for z in range(z0, 16):
			for x in range(8, 16):
				w.set_cell(x, w.surface_y(x, z) - 1, z, Mat.BANK)
		w.rebuild_columns()
		w.refresh_shapes()
		_check((w.shape_now(7, y, z0) & 15 != 0) == hill, "the ground beside the clay's corner slopes on the hill alone")
		var tops := _corners_at(w, Vector3.UP)
		# (North-east of the cell west of it, south-west of the one north of it.)
		_check(tops.get(Vector3i(7, y, z0)) == 2 and tops.get(Vector3i(8, y, z0 - 1)) == 4,
			"the ground goes on round a corner of clay: %s, %s" % [tops.get(Vector3i(7, y, z0)), tops.get(Vector3i(8, y, z0 - 1))])
		_check(tops.get(Vector3i(8, y, z0)) == 0 and tops.get(Vector3i(7, 1, 11)) == 0 and tops.get(Vector3i(8, 1, 11)) == 0,
			"clay ends at its corner, and a straight border turns nowhere")
	# A wall of rock that looks east, basalt in the upper south of it.
	var cliff := _ground(["4444444411111111"], [Mat.STONE])
	for z in range(8, 16):
		for y in [3, 4]:
			cliff.set_cell(7, y, z, Mat.index("resources:basalt"))
	cliff.rebuild_columns()
	cliff.refresh_shapes()
	var sides := _corners_at(cliff, Vector3.RIGHT)
	_check(int(sides.get(Vector3i(7, 3, 7), 0)) & 10 == 8 and int(sides.get(Vector3i(7, 2, 8), 0)) & 3 == 1
		and int(sides.get(Vector3i(7, 3, 8), -1)) & 5 == 0, "and rock on a wall: %s, %s, %s" % [sides.get(Vector3i(7, 3, 7)),
			sides.get(Vector3i(7, 2, 8)), sides.get(Vector3i(7, 3, 8))])


## The corners (OWN_CORNERS, 1 << 0..3) the faces of the chunk at the origin that look `way` tell of, by cell.
func _corners_at(w: WorldData, way: Vector3) -> Dictionary:
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var words: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := {}
	for t in range(0, indices.size(), 3):
		var a := indices[t]
		var flag := int(words[a].x) >> 14
		if normals[a].dot(way) > 0.6 and flag & ChunkMesher.DIAG == 0:
			var mid := (verts[a] + verts[indices[t + 1]] + verts[indices[t + 2]]) / 3.0 / WorldData.CELL - way * 0.25
			out[Vector3i(mid.floor())] = flag / ChunkMesher.OWN_CORNERS & 15
	return out


## A chunk of natural ground: `rows` of heights (the level of a column's top, a digit each) amid it, going on from their
## edges, of the materials `layers` from the bottom up (the last goes on), with water up to level `wet`.
func _ground(rows: Array, layers: Array, wet := 0) -> WorldData:
	var side := WorldData.CHUNK
	var w := WorldData.new(12, Vector2i(side, side))
	var wide := String(rows[0]).length()
	for z in side:
		var row := String(rows[clampi(z - (side - rows.size()) / 2, 0, rows.size() - 1)])
		for x in side:
			var top := int(row[clampi(x - (side - wide) / 2, 0, wide - 1)])
			for y in maxi(top, wet) + 1:
				w.set_cell(x, y, z, layers[mini(y, layers.size() - 1)] if y <= top else Mat.WATER)
	(w.chunks[Vector2i.ZERO] as WorldData.Chunk).natural.fill(WorldData.WILD)
	w.rebuild_columns()
	w.refresh_shapes()
	return w


## At how many points of the game's view the ground of the chunk at the origin can be looked into, from the eight turns
## of the camera: what a ray meets there first is the back of a face (it is not drawn) with no other right behind it, or
## nothing at all. Looks at the points round `at` (in cells), `half` of the picture's width and height to each side.
func _looked_into(w: WorldData, at: Vector3, half: Vector2) -> int:
	const FINE := 12.0
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, WorldData.CHUNK)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var size := Vector2i((half * 2.0 * FINE).ceil())
	var out := 0
	for turn in 8:
		var up := Vector2(0.0, -1.0).rotated(turn * PI / 4.0)
		var right := Vector2(-up.y, up.x)
		# The height of the highest face on each point: those that show their front, and their back.
		var front := PackedFloat32Array()
		front.resize(size.x * size.y)
		front.fill(-INF)
		var back := front.duplicate()
		for t in range(0, idx.size(), 3):
			var p := PackedVector2Array()
			var ys := PackedFloat32Array()
			for j in 3:
				var v := verts[idx[t + j]] / WorldData.CELL
				var s := Vector2(v.x - at.x, v.z - at.z) + up * (v.y - at.y)
				p.append((Vector2(s.dot(right), -s.dot(up)) + half) * FINE - Vector2(0.5, 0.5))
				ys.append(v.y)
			var area := (p[1] - p[0]).cross(p[2] - p[0])
			if absf(area) < 0.000001:
				continue
			var faces := front if area > 0.0 else back
			var from := p[0].min(p[1]).min(p[2]).ceil().max(Vector2.ZERO)
			var to := p[0].max(p[1]).max(p[2]).floor().min(Vector2(size) - Vector2.ONE)
			for y in range(int(from.y), int(to.y) + 1):
				for x in range(int(from.x), int(to.x) + 1):
					var q := Vector2(x, y) - p[0]
					var b := q.cross(p[2] - p[0]) / area
					var c := (p[1] - p[0]).cross(q) / area
					if b > -0.0001 and c > -0.0001 and b + c < 1.0001:
						var i := y * size.x + x
						faces[i] = maxf(faces[i], ys[0] + b * (ys[1] - ys[0]) + c * (ys[2] - ys[0]))
		for i in front.size():
			out += int(back[i] > front[i] + 0.15 or front[i] == -INF)
	return out


## A step of a river running diagonally: the upper water's lip runs straight across it
## (its corners cut, the corners of the air beside filled) and falls over it diagonally,
## not in stairs of sheets one side of a cell each.
func _test_diagonal_step() -> void:
	var w := WorldData.new(4, Vector2i(10, 10))
	for z in 10:
		for x in 10:
			w.set_cell(x, 0, z, Mat.STONE)
			if x + z <= 9:
				w.set_cell(x, 1, z, Mat.STONE)
				w.set_cell(x, 2, z, Mat.WATER)
			else:
				w.set_cell(x, 1, z, Mat.WATER)
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[1] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var c := WorldData.CELL
	var diagonal := 0
	var square := 0
	var off_line := 0
	for v in verts.size():
		var p := verts[v] / c
		var n := normals[v]
		if p.x < 3.0 or p.x > 7.0 or p.z < 3.0 or p.z > 7.0:
			continue
		if colors[v].a < 0.15:
			# A sheet's normal leans out mostly up (WaterMesher.sheet_normal); the tongue over
			# the lip faces straight up.
			var out := Vector2(n.x, n.z)
			if out.length() < 0.01:
				continue
			out = out.normalized()
			if absf(out.x) > 0.3 and absf(out.y) > 0.3:
				diagonal += 1
			else:
				square += 1
		elif n.y > 0.9 and absf(p.y - 2.5) < 0.01 and absf(p.x + p.z - 10.5) > 0.06 and p.x + p.z > 10.0:
			# Upper water's surface beyond the straight line through the middles of the
			# sides of the stairs.
			off_line += 1
	_check(diagonal > 0 and square == 0, "a diagonal step falls over a straight diagonal lip, not in stairs (%d, %d)"
		% [diagonal, square])
	_check(off_line == 0, "the water of a diagonal step's lip ends on a straight line (%d off it)" % off_line)


## Total area of the triangles of a mesh (0 for none).
func _mesh_area(mesh: ArrayMesh) -> float:
	if mesh == null:
		return 0.0
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var area := 0.0
	for i in range(0, idx.size(), 3):
		area += (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length() * 0.5
	return area


## The tile world.gdshader draws for a face with UV2.x `packed` and normal `normal`
## (-1 for none: the vertex colour).
static func _shader_tile(packed: float, normal: Vector3) -> int:
	var a := int(packed + 0.5)
	var code := a % 64
	var flag := a / 16384
	if code == ChunkMesher.NO_MATERIAL:
		return -1
	return code * 3 + (1 if flag & 1 != 0 else (2 if normal.y < -0.5 else 0))


## A chunk rebuilt only where its cells changed (ChunkMesher.patch, Foliage.patch, as
## ChunkStreamer does after an edit) is what building it whole again makes, buffer for
## buffer: after a tree is felled in a forest, and after a top is dug in its clearing.
func _test_patch() -> void:
	for place in ["forest", "taiga", "jungle"]:
		_patch_place(place)


func _patch_place(place: String) -> void:
	var gen := WorldGen.new(42)
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	var at: Vector2i = gen.find_place(place, near)
	# A top dug beside a wood (a crown within WOODS_EDGE, none over it): the plants of the
	# woods round it follow the crowns, which did not change (Foliage.part_columns). In a wood grown close a chunk may have
	# none: the ones beside it are looked at too.
	var w: WorldData = gen.world
	var key := Vector2i.ZERO
	var edge := Vector3i(1 << 20, 0, 0)
	for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		key = WorldData.chunk_key(at.x, at.y) + off
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				_ensure_stage(gen, key + Vector2i(dx, dz), WorldGen.SHAPED)
		edge = _top_where(w, key.x * 16, key.y * 16, func(x: int, z: int) -> bool:
			return w.leaf_col(x, z) == 0 and w.log_col(x, z) == 0 and Grass._near_crown(w, x, z))
		if edge.x != 1 << 20:
			break
	var x0 := key.x * 16
	var z0 := key.y * 16
	var built := _built(w, key, Rect2i())
	_check(edge.x != 1 << 20, "%s: a top beside a wood" % place)
	if edge.x != 1 << 20:
		w.set_cell(edge.x, edge.y, edge.z, Mat.AIR)
		var patched := _patch_matches(w, key, built, [edge] as Array[Vector3i])
		_check(not patched.is_empty() and patched[2] == "", "%s: a top dug beside a wood patched into the chunk: %s" % [place,
			patched[2] if not patched.is_empty() else "nothing to patch"])
		if not patched.is_empty():
			built = patched
	# Every tree standing in the chunk or beside it, one after another, each patched into
	# the chunk as patched after the one before.
	var trunks: Array[Vector2i] = []
	for col: Vector2i in w.trees:
		if col.x >= x0 - 4 and col.x < x0 + 20 and col.y >= z0 - 4 and col.y < z0 + 20 and w.log_col(col.x, col.y) != 0:
			trunks.append(col)
	_check(trunks.size() >= 2, "the %s chunk has trees around (%d)" % [place, trunks.size()])
	var all_same := true
	for trunk in trunks:
		var logs := w.log_col(trunk.x, trunk.y)
		# A log or a fallen trunk shades more ground than round its cell (the streamer asks its chunk's kept job).
		var lay := WoodShade.lying_rect(w, trunk)
		var gone: Array[Vector3i] = Felling.fell(w, Vector3i(trunk.x, WorldData.level_of(logs & -logs), trunk.y), Vector2(1, 0))
		# The client hears of each column once, at its lowest cell (WorldActions.fell).
		var lowest := {}
		for c in gone:
			if not lowest.has(Vector2i(c.x, c.z)) or c.y < lowest[Vector2i(c.x, c.z)].y:
				lowest[Vector2i(c.x, c.z)] = c
		var cells: Array[Vector3i] = []
		cells.assign(lowest.values())
		var patched := _patch_matches(w, key, built, cells, lay)
		if patched.is_empty():
			continue
		all_same = all_same and patched[2] == ""
		if patched[2] != "":
			printerr("  felled %s in the %s: %s" % [trunk, place, patched[2]])
		built = patched
	_check(all_same, "%s: each of %d trees felled, the chunk patched where it changed is what building it whole again makes" % [place, trunks.size()])
	# A top dug where nothing grows above it.
	var dug := Vector3i(1 << 20, 0, 0)
	for z in range(z0 + 2, z0 + 14):
		for x in range(x0 + 2, x0 + 14):
			var y := w.surface_y(x, z)
			if dug.x == 1 << 20 and y > 1 and w.get_cell(x, y - 1, z) != Mat.AIR and w.leaf_col(x, z) == 0 and w.log_col(x, z) == 0:
				dug = Vector3i(x, y - 1, z)
	if dug.x != 1 << 20:
		w.set_cell(dug.x, dug.y, dug.z, Mat.AIR)
		var patched := _patch_matches(w, key, built, [dug] as Array[Vector3i])
		_check(not patched.is_empty() and patched[2] == "", "%s: a dug top patched into the chunk: %s" % [place, patched[2] if not patched.is_empty() else "nothing to patch"])


## A fallen trunk lying over the border of two chunks: laid by a storm, then chopped up, each time what is built again of
## both (ChunkMesher.around, told of it by the job kept of its own chunk) is what building them whole makes.
func _test_patch_lying() -> void:
	var w := WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.GRASS)
			w.set_natural(x, 0, z, true)
	var kind := Trees.index("plants:oak")
	var here := Vector2i(1, 1)
	var beside := Vector2i(2, 1)
	# A column by the border whose trunk lies out east over it.
	var col := Vector2i.ZERO
	for i in 32:
		var at := Vector2i(28 + i % 4, 20 + i / 4)
		if col == Vector2i.ZERO and Growth.piece_dir(at).x > 0.8:
			col = at
	_check(col != Vector2i.ZERO, "a trunk lies east over the border")
	var built := {here: _built(w, here, Rect2i()), beside: _built(w, beside, Rect2i())}
	for laid in 2:
		var cell := Vector3i(col.x, 1, col.y)
		if laid == 0:
			Growth.place_piece(w, cell.x, cell.y, cell.z, kind, Growth.PIECE_FALLEN)
		else:
			Felling.fell(w, cell, Vector2(1, 0))
		var around := ChunkMesher.around(w, cell, built[here][0])
		var what := "chopped up" if laid == 1 else "laid there"
		_check(around.encloses(Rect2i(26, col.y, 12, 1)), "%s, the ground along it is drawn again (%s)" % [what, around])
		for key: Vector2i in built:
			var rect := around.intersection(Rect2i(key * 16, Vector2i(16, 16)))
			var patched := _rect_matches(w, key, built[key], rect, false)
			_check(patched[2] == "", "a fallen trunk %s, chunk %s patched is what building it whole makes: %s" % [what, key, patched[2]])
			built[key] = patched
		_check(built[here][0].lying.has(col) == (laid == 0) and built[beside][0].lying.is_empty(),
			"the job of its chunk alone keeps where it lies")


## The ground cell under the top of the first column of the chunk at x0, z0 (two cells in
## from its edges) where `fits` holds, Vector3i(1 << 20, 0, 0) for none.
func _top_where(w: WorldData, x0: int, z0: int, fits: Callable) -> Vector3i:
	for z in range(z0 + 2, z0 + 14):
		for x in range(x0 + 2, x0 + 14):
			var y := w.surface_y(x, z)
			if y > 1 and w.get_cell(x, y - 1, z) != Mat.AIR and w.get_cell(x, y - 1, z) != Mat.WATER and fits.call(x, z):
				return Vector3i(x, y - 1, z)
	return Vector3i(1 << 20, 0, 0)


## By water (a swamp's pools, a river's banks): a top dug within a few cells of it, a
## block put in place of a water cell at its edge (the plants growing near water look
## farther: Foliage.WET_REACH), a plant picked (only its column, ChunkStreamer.regrow_cell).
func _test_patch_water() -> void:
	var most := 0
	for r: Array in Grass._rules:
		most = maxi(most, r[5])
	_check(most <= 3 + Foliage.WET_REACH, "plants grow at most 3 + WET_REACH cells from water (%d)" % most)
	for place in ["lake", "river"]:
		var gen := WorldGen.new(42)
		var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
		var at: Vector2i = gen.find_place(place, near)
		var key := WorldData.chunk_key(at.x, at.y)
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				_ensure_stage(gen, key + Vector2i(dx, dz), WorldGen.SHAPED)
		var w: WorldData = gen.world
		# Of the chunks round it, the one whose water is nearest half its columns: a shore;
		# and one with none, for pools of one cell.
		var best := 1 << 30
		var dry := Vector2i(1 << 20, 0)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := key + Vector2i(dx, dz)
				var nw := 0
				for z in range(k.y * 16, k.y * 16 + 16):
					for x in range(k.x * 16, k.x * 16 + 16):
						nw += 1 if w.water_col(x, z) != 0 else 0
				if nw == 0 and dry.x == 1 << 20:
					dry = k
				if nw > 0 and absi(nw - 128) < best:
					best = absi(nw - 128)
					key = k
		var x0 := key.x * 16
		var z0 := key.y * 16
		var built := _built(w, key, Rect2i())
		var wet_by := func(x: int, z: int, r: int) -> bool:
			for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
				if w.water_col(x + d.x, z + d.y) != 0:
					return true
			return false
		var dug := _top_where(w, x0, z0, func(x: int, z: int) -> bool:
			return w.water_col(x, z) == 0 and w.leaf_col(x, z) == 0 and (wet_by.call(x, z, 2) or wet_by.call(x, z, 4)))
		_check(dug.x != 1 << 20, "%s: a top near water" % place)
		if dug.x != 1 << 20:
			w.set_cell(dug.x, dug.y, dug.z, Mat.AIR)
			var patched := _patch_matches(w, key, built, [dug] as Array[Vector3i])
			_check(not patched.is_empty() and patched[2] == "", "%s: a top dug near water patched into the chunk: %s" % [place,
				patched[2] if not patched.is_empty() else "nothing to patch"])
			if not patched.is_empty():
				built = patched
		# The water cells at the edge of the pool: a block in each in turn.
		var filled := 0
		var same := true
		for z in range(z0 + 1, z0 + 15):
			for x in range(x0 + 1, x0 + 15):
				var bits := w.water_col(x, z)
				if bits == 0 or filled >= 4 or not (wet_by.call(x, z, 1) and (w.water_col(x + 1, z) == 0 or w.water_col(x - 1, z) == 0)):
					continue
				var y := WorldData.level_of(_top_bit(bits))
				w.set_cell(x, y, z, Mat.DIRT)
				var patched := _patch_matches(w, key, built, [Vector3i(x, y, z)] as Array[Vector3i])
				if patched.is_empty():
					continue
				filled += 1
				if patched[2] != "":
					same = false
					printerr("  filled %s in the %s: %s" % [Vector3i(x, y, z), place, patched[2]])
				built = patched
		_check(filled > 0 and same, "%s: %d water cells at its edge filled, each patched as building the chunk whole makes" % [place, filled])
		# A lone pool of one cell on the grass far from other water, filled: the sedge round
		# it (near_water 5) goes.
		var pools := 0
		var pools_same := true
		if dry.x != 1 << 20:
			var dried := _built(w, dry, Rect2i())
			for z in range(dry.y * 16 + 3, dry.y * 16 + 13, 3):
				for x in range(dry.x * 16 + 3, dry.x * 16 + 13, 3):
					var y := w.surface_y(x, z) - 1
					if y < 1 or w.get_cell(x, y, z) != Mat.GRASS or w.leaf_col(x, z) != 0:
						continue
					w.set_cell(x, y, z, Mat.WATER)
					dried = _built(w, dry, Rect2i())
					w.set_cell(x, y, z, Mat.DIRT)
					var patched := _patch_matches(w, dry, dried, [Vector3i(x, y, z)] as Array[Vector3i])
					pools += 1
					if patched[2] != "":
						pools_same = false
						printerr("  pool %s in the %s: %s" % [Vector3i(x, y, z), place, patched[2]])
					dried = patched
		_check(pools > 0 and pools_same, "%s: %d pools of one cell filled, each patched as building the chunk whole makes" % [place, pools])
		# A plant picked: its column alone (ChunkStreamer.regrow_cell).
		var picked := _top_where(w, x0, z0, func(x: int, z: int) -> bool:
			return w.get_cell(x, w.surface_y(x, z) - 1, z) == Mat.GRASS)
		if picked.x != 1 << 20:
			w.set_turf(picked, "")
			var patched := _rect_matches(w, key, built, Rect2i(picked.x, picked.z, 1, 1), false)
			_check(patched[2] == "", "%s: a plant picked patched into the chunk: %s" % [place, patched[2]])


static func _top_bit(bits: int) -> int:
	var top := bits
	while top & (top - 1):
		top &= top - 1
	return top


## The mesh and plant jobs of chunk `key`, built whole (an empty `rect`) or only the
## columns of `rect` (as parts), and finished: [mesh job, plant job, meshes, plants].
func _built(w: WorldData, key: Vector2i, rect: Rect2i, wet := false) -> Array:
	var part := rect.has_area()
	var jp: Foliage.Job
	if part:
		jp = Foliage.start_part(w, key.x * 16, key.y * 16, 16, Foliage.part_columns(w, key.x * 16, key.y * 16, 16, rect, wet))
	else:
		rect = Rect2i(key * 16, Vector2i(16, 16))
		jp = Foliage.start(w, key.x * 16, key.y * 16, 16)
	var jm := ChunkMesher.start_rect(w, rect.position.x, rect.position.y, rect.end.x, rect.end.y, part)
	while not (ChunkMesher.step(jm, 1 << 20) and Foliage.step(jp, 1 << 20)):
		pass
	return [jm, jp]


## Patches `built` for `cells` changed (and columns `more`) and compares it with the chunk built whole again:
## [mesh job, plant job, "" or what differs], [] if no cell is near the chunk.
func _patch_matches(w: WorldData, key: Vector2i, built: Array, cells: Array[Vector3i], more := Rect2i()) -> Array:
	var whole := Rect2i(key * 16, Vector2i(16, 16))
	var rect := more.intersection(whole)
	var wet := false
	for c in cells:
		var r := ChunkMesher.around(w, c).intersection(whole)
		if r.has_area():
			rect = r if not rect.has_area() else rect.merge(r)
			# A block where water may have been (ChunkStreamer._remesh_around).
			var m := w.get_cell(c.x, c.y, c.z)
			wet = wet or m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != Mat.LOG
	if not rect.has_area():
		return []
	return _rect_matches(w, key, built, rect, wet)


## Patches `built` for the columns of `rect` (Foliage.part_columns with `wet`) and compares it
## with the chunk built whole again: [mesh job, plant job, "" or what differs].
func _rect_matches(w: WorldData, key: Vector2i, built: Array, rect: Rect2i, wet: bool) -> Array:
	var part := _built(w, key, rect, wet)
	var jm := ChunkMesher.patch(built[0], part[0])
	var jp := Foliage.patch(built[1], part[1])
	while not (ChunkMesher.step(jm, 1 << 20) and Foliage.step(jp, 1 << 20)):
		pass
	var fresh := _built(w, key, Rect2i())
	var diff := ""
	for k in 2:
		var a = jm.solid if k == 0 else jm.water
		var b = fresh[0].solid if k == 0 else fresh[0].water
		if not (a.verts == b.verts and a.normals == b.normals and a.uvs == b.uvs and a.uv2s == b.uv2s
				and a.colors == b.colors and a.indices == b.indices):
			diff += "%s mesh in %s (%d vertices, whole %d); " % ["solid" if k == 0 else "water", rect, a.verts.size(), b.verts.size()]
	if jm.ends != fresh[0].ends:
		diff += "mesh ends; "
	var fp: Foliage.Job = fresh[1]
	if not (jp.grass == fp.grass and jp.ends == fp.ends and jp.ng == fp.ng):
		diff += "grass (%d, whole %d); " % [jp.ng, fp.ng]
	if not (jp.clumps == fp.clumps and jp.nc == fp.nc):
		diff += "leaf cards in %s (%d, whole %d); " % [rect, jp.nc, fp.nc]
	if not (jp.shadows == fp.shadows and jp.ns == fp.ns):
		diff += "shadows (%d, whole %d); " % [jp.ns, fp.ns]
	# The glowing mushrooms, in any order (GlowLights).
	var glows := jp.glows.duplicate()
	var fresh_glows := fp.glows.duplicate()
	glows.sort()
	fresh_glows.sort()
	if glows != fresh_glows:
		diff += "glowing mushrooms (%d, whole %d); " % [glows.size(), fresh_glows.size()]
	return [jm, jp, diff]


## The order chunks are built in (ChunkStreamer._way_score): walking north from the middle
## of chunk (0, 0), the row along the way first, from the player's onwards and ahead
## before behind, then the rows beside it; standing, ring by ring round the player.
func _test_way_order() -> void:
	var CS := load("res://src/client/world/chunk_streamer.gd")
	var size: float = CS.CHUNK * CS.CELL
	var at := Vector2(0.5, 0.5) * size
	var north := Vector2(0, -1)
	var keys: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -4), Vector2i(0, 1), Vector2i(1, 0),
		Vector2i(-1, -3), Vector2i(2, -1)]
	var order := keys.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return CS._way_score(a, at, north) < CS._way_score(b, at, north))
	_check(order == [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(0, -4), Vector2i(1, 0), Vector2i(-1, -3),
		Vector2i(2, -1)], "chunks along the way first, then the rows beside it: %s" % [order])
	_check(CS._way_score(Vector2i(1, 1), at, Vector2.ZERO) < CS._way_score(Vector2i(0, 2), at, Vector2.ZERO),
		"standing, ring by ring round the player")


## The sea's water near sand level with it carries how far out from the waterline it
## lies (WaterMesher.swash_map below 0; surf_corners over SURF_OUT in its top's vertex
## green), for the surf's waves coming in over it: a beach along x 0..7 at the sea's level,
## the sea from x 8 on, but a lake's water by the sand at z 0 and 1. The sand's distances
## stay as they were, the lake's water by the sand takes none, and the sea past SURF_OUT
## lies in plain rows again.
func _test_surf_out() -> void:
	var w := WorldData.new(8, Vector2i(48, 32))
	w.sea_level = 2
	for z in 32:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.STONE)
			w.set_cell(x, 2, z, Mat.STONE if x < 8 else Mat.WATER)
			if x >= 8 and z >= 2:
				w.chunk_at(x, z).natural[(2 << 8) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] \
					|= WorldData.SEA_WATER
	var sw := Water.swash_map(w, 0, 0, 48, 16)
	var sw_w := 50
	var row := 8
	var wrong := []
	for x in 48:
		var v := sw[(row + 1) * sw_w + x + 1]
		var want := INF
		if x < 8 and 7.5 - x <= Water.SWASH_REACH + 1.0:
			want = 7.5 - x
		elif x >= 8 and x - 7.5 <= Water.SURF_OUT + 1.0:
			want = 7.5 - x
		if absf(v - want) > 0.01 and not (is_inf(v) and is_inf(want)):
			wrong.append([x, v, want])
	_check(wrong.is_empty(), "the surf's map runs up the sand and out over the sea from the waterline: %s" % [wrong])
	_check(is_inf(sw[(0 + 1) * sw_w + 8 + 1]) and is_inf(sw[(1 + 1) * sw_w + 8 + 1]),
		"a lake's water by the sand takes no distance out (%s, %s)" % [sw[sw_w + 9], sw[2 * sw_w + 9]])
	# The water of the chunk x 16..31, z 0..15 (the sea goes on past it): its sea's top
	# carries the distance out at each corner up to SURF_OUT (x 20 from the waterline
	# at 8), and beyond lies in plain rows, one quad from x 21 to the chunk's edge.
	var arrays: Array = (ChunkMesher.build_chunk(w, 16, 0, 16)[1] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var near := 0
	var off := []
	var row_ends := 0
	var inside := 0
	for i in verts.size():
		var p := verts[i] / WorldData.CELL
		if p.z < 3.0 or absf(p.y - 3.0) > 0.01 or normals[i].y < 0.9:
			continue
		if p.x <= 20.0:
			near += 1
			var want := clampf((p.x - 8.0) / Water.SURF_OUT, 0.0, 1.0)
			if absf(colors[i].g - want) > 0.01 or absf(colors[i].a - Water.SURF_ALPHA) > 0.01:
				off.append([p, colors[i]])
		elif p.x > 31.5:
			row_ends += int(colors[i].g > 0.99)
		elif p.x > 21.5:
			inside += 1
	_check(near > 0 and off.is_empty(), "the sea's top near the surf carries its distance out (%d, %s)" % [near, off])
	_check(row_ends > 0 and inside == 0,
		"the sea farther out lies in plain rows (%d row ends, %d corners inside them)" % [row_ends, inside])


## A rectangle meshed in two parts of its levels (Job.levels: the body and the foot of a copy held, CopyGhost) has the
## very triangles of one meshed at once, the ones where the parts meet too; and the forms of one more than two chunks
## wide are all drawn, those in its middle chunks as well.
func _test_parts() -> void:
	var w := WorldData.new(12, Vector2i(48, 16))
	var planks := Mat.index("materials:planks")
	# A long house on posts: a floor at level 4, walls with a door's gap, eaves of slopes along both sides.
	for x in range(2, 40):
		for z in range(2, 9):
			w.set_cell(x, 4, z, Mat.STONE)
			if x in [2, 39] or z in [2, 8] and x != 20:
				for y in [5, 6]:
					w.set_cell(x, y, z, planks)
			if z in [2, 8]:
				w.set_cell(x, 7, z, planks)
				w.set_form(x, 7, z, WorldData.FORM_RAMP | (0 if z == 8 else 2) << 2)
			else:
				w.set_cell(x, 7, z, planks)
			if x % 6 == 2 and z in [2, 8]:
				for y in range(1, 4):
					w.set_cell(x, y, z, Mat.STONE)
	var whole := _triangles(_part(w, -1))
	var foot := (1 << 5) - 1
	var parts := _triangles(_part(w, foot))
	var high := _triangles(_part(w, ~foot))
	_check(not parts.is_empty() and not high.is_empty(), "both parts have faces")
	for t: String in high:
		parts[t] = int(parts.get(t, 0)) + high[t]
	_check(parts == whole, "the two parts have the triangles of the whole: %d and %d" % [parts.size(), whole.size()])
	# The slopes' tops chunk by chunk: 0–15, 16–31, 32–47.
	var slopes := [0, 0, 0]
	var mesh := _part(w, -1)
	var arrays := mesh.surface_get_arrays(0)
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var n: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
		if n.y > 0.1 and n.y < 0.95:
			slopes[mini(int(arrays[Mesh.ARRAY_VERTEX][i].x / WorldData.CELL) / WorldData.CHUNK, 2)] += 1
	_check(slopes[0] > 0 and slopes[1] >= slopes[0] and slopes[2] > 0, "the slopes of every chunk are drawn: %s" % [slopes])


## The solid mesh of the first 41 × 11 cells of `w`, its cells of `levels` only.
func _part(w: WorldData, levels: int) -> ArrayMesh:
	var job := ChunkMesher.start_rect(w, 0, 0, 41, 11)
	job.levels = levels
	while not ChunkMesher.step(job, 1 << 20):
		pass
	return ChunkMesher.finish(job)[0]


## How many times each triangle is in `mesh`, by all its corners hold.
func _triangles(mesh: ArrayMesh) -> Dictionary:
	var out := {}
	var a := mesh.surface_get_arrays(0)
	var corners: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, corners.size(), 3):
		var key := ""
		for i in corners.slice(t, t + 3):
			key += "%s %s %s %s %s;" % [a[Mesh.ARRAY_VERTEX][i], a[Mesh.ARRAY_NORMAL][i], a[Mesh.ARRAY_TEX_UV][i],
				a[Mesh.ARRAY_TEX_UV2][i], a[Mesh.ARRAY_COLOR][i]]
		out[key] = int(out.get(key, 0)) + 1
	return out


## Two blocks that are no whole cubes hide the sides they touch with where the outlines of those are one (a ramp by a
## ramp, a hipped roof's corner by the ramps on both its sides): drawn, they show in single dark pixels along the edge the
## two tops share. Every other pair keeps its sides.
func _test_form_sides() -> void:
	var wrong := []
	for turns in 4:
		var aside := Forms.turn_dir(0, turns)
		var ahead := Forms.turn_dir(5, turns)
		for kind: int in [WorldData.FORM_RAMP, WorldData.FORM_UPPER, WorldData.FORM_STAIRS, WorldData.FORM_NOTCH]:
			var form := kind | turns << 2
			if _sides_between(form, form, aside) != 0:
				wrong.append("two of form %d side by side" % form)
			if _sides_between(form, -1, aside) == 0:
				wrong.append("form %d alone" % form)
			if _sides_between(form, kind | (turns + 2) % 4 << 2, aside) == 0:
				wrong.append("form %d by one turned round" % form)
		var ramp := WorldData.FORM_RAMP | turns << 2
		if _sides_between(ramp, WorldData.FORM_STAIRS | turns << 2, aside) == 0:
			wrong.append("ramp %d by stairs" % ramp)
		var hip := WorldData.FORM_HIP | turns << 2
		if _sides_between(hip, ramp, aside) != 0 or _sides_between(hip, WorldData.FORM_RAMP | (turns + 1) % 4 << 2, ahead) != 0:
			wrong.append("hip corner %d by its ramps" % hip)
		if _sides_between(hip, hip, aside) == 0:
			wrong.append("hip corner %d by one like it" % hip)
	_check(wrong.is_empty(), "blocks of forms hide the sides of one outline and no others: %s" % [wrong])


## How many triangles lie between a block of form `form` and one of form `beside` (-1: none) on its side `d` (DIRS).
func _sides_between(form: int, beside: int, d: int) -> int:
	var w := WorldData.new(4, Vector2i(16, 16))
	var at := Vector3i(5, 2, 5)
	var next: Vector3i = at + Forms.DIRS[d]
	w.set_cell(at.x, at.y, at.z, Mat.STONE)
	w.set_form(at.x, at.y, at.z, form)
	if beside >= 0:
		w.set_cell(next.x, next.y, next.z, Mat.STONE)
		w.set_form(next.x, next.y, next.z, beside)
	var arrays: Array = (ChunkMesher.build_chunk(w, 0, 0, 16)[0] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var axis := 0 if d <= 1 else 2
	var plane := maxi(at[axis], next[axis]) * WorldData.CELL
	var count := 0
	for t in range(0, indices.size(), 3):
		var inside := true
		for k in 3:
			inside = inside and absf(verts[indices[t + k]][axis] - plane) < 0.01
		count += int(inside)
	return count
