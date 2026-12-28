extends "res://tests/unit/test_case.gd"
## The contact shadow of the things set down: the creases of their own faces (VoxelShade, multiplied into the colours by
## VoxelModel) and the shade they throw on the floor round them (VoxelShade.floor_of, laid by chunks by FloorShade and read
## back here as floor_shade.gdshader reads it).

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PropMeshes := preload("res://src/client/game/prop_meshes.gd")
const Props := preload("res://src/client/game/props.gd")
const FloorShade := preload("res://src/client/game/floor_shade.gd")
const FloorShadeMesh := preload("res://src/client/view/light/floor_shade_mesh.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")

const GREY := Color(0.5, 0.5, 0.5)
const CHEST := "tools:chest"
const STEPS := VoxelShade.STEPS


## What the drawing of things asks the game for here.
class _Game:
	var world
	var placed
	var props
	var chunks := _Chunks.new()
	var world_root := Node3D.new()


## The chunks drawn.
class _Chunks:
	var shown := {}

	func is_shown(key: Vector2i) -> bool:
		return shown.has(key)


## The things drawn, each by the model of its kind as Props makes it; `gone` are not.
class _Drawn:
	var maker
	var meshes := PropMeshes.new()
	var gone := {}
	var fitted := 0

	func shade_of(e: Dictionary) -> Dictionary:
		return {} if gone.has(e.cell) else meshes.floor_of(maker._model(e.item.get_slice(":", 1), int(e.get("turn", 0))))

	func fit(_node: Node3D) -> void:
		fitted += 1


func run() -> void:
	_test_depth()
	_test_depth_every_way()
	_test_foot()
	_test_colours()
	_test_kinds()
	_test_floor_by_wall()
	_test_floor_by_legs()
	_test_floor_reach()
	_test_rows()
	_test_mesh()
	_test_laid()
	_test_laid_on_floors()
	_test_laid_across_chunks()
	_test_laid_as_chunks_come()


## A model of boxes, each [its lowest voxel, its size].
func _model(boxes: Array, creases := VoxelShade.HUNG) -> VoxelModel:
	var m := VoxelModel.new()
	for b: Array in boxes:
		for x in b[1].x:
			for y in b[1].y:
				for z in b[1].z:
					m.set_voxel(b[0] + Vector3i(x, y, z), GREY)
	m.creases = creases
	return m


## The side of a voxel that looks along `way` (ChunkMesher.DIRS).
func _side(way: Vector3i) -> int:
	return ChunkMesher.DIRS.find(way)


# --- The creases -----------------------------------------------------------------


## A floor darkens toward a wall over three voxels, the wall toward the floor; a step of one voxel hardly shows, a voxel at
## the corner alone as little; two walls add up.
func _test_depth() -> void:
	var up := _side(Vector3i.UP)
	var south := _side(Vector3i.BACK)
	var room := VoxelShade.new(_model([[Vector3i.ZERO, Vector3i(12, 1, 12)], [Vector3i(0, 1, 0), Vector3i(12, 4, 1)]]))
	var out := range(1, 6).map(func(z: int) -> int: return room.depth(Vector3i(6, 0, z), up))
	_check(out == [3, 2, 1, 0, 0], "a floor off a wall: %s" % [out])
	out = range(1, 5).map(func(y: int) -> int: return room.depth(Vector3i(6, y, 0), south))
	_check(out == [3, 2, 1, 0], "the wall up from the floor: %s" % [out])
	_check(room.depth(Vector3i(6, 4, 0), up) == 0 and room.depth(Vector3i(6, 0, 11), south) == 0, "nothing on what stands out")
	var ledge := VoxelShade.new(_model([[Vector3i.ZERO, Vector3i(12, 1, 12)], [Vector3i(0, 1, 0), Vector3i(12, 1, 1)]]))
	out = range(1, 4).map(func(z: int) -> int: return ledge.depth(Vector3i(6, 0, z), up))
	_check(out == [1, 0, 0], "a step of one voxel: %s" % [out])
	var corner := VoxelShade.new(_model([[Vector3i.ZERO, Vector3i(12, 1, 12)], [Vector3i(0, 1, 0), Vector3i(5, 6, 5)]]))
	out = [corner.depth(Vector3i(5, 0, 5), up), corner.depth(Vector3i(6, 0, 5), up), corner.depth(Vector3i(5, 0, 4), up)]
	_check(out == [1, 0, 3], "round a corner: %s" % [out])
	var nook := VoxelShade.new(_model([[Vector3i.ZERO, Vector3i(12, 1, 12)], [Vector3i(0, 1, 0), Vector3i(12, 4, 1)],
		[Vector3i(0, 1, 1), Vector3i(1, 4, 11)]]))
	out = [nook.depth(Vector3i(1, 0, 1), up), nook.depth(Vector3i(2, 0, 2), up), nook.depth(Vector3i(3, 0, 3), up)]
	_check(out == [VoxelShade.TONES.size() - 1, 3, 2], "in a corner of two walls: %s" % [out])
	var pane := _model([[Vector3i.ZERO, Vector3i(12, 1, 12)]])
	for x in 12:
		for y in 4:
			pane.set_voxel(Vector3i(x, y + 1, 0), GREY, false, false, true)
	_check(VoxelShade.new(pane).depth(Vector3i(6, 0, 1), up) == 0, "glass darkens nothing")
	var tones := VoxelShade.TONES
	var falls := true
	for i in range(1, tones.size()):
		falls = falls and tones[i] < tones[i - 1]
	_check(tones[0] == 1.0 and falls and VoxelShade.DEPTHS.max() == tones.size() - 1, "the deeper the darker: %s" % [tones])


## The same crease laid every way round reads alike; what looks down has none.
func _test_depth_every_way() -> void:
	var odd := []
	for floor_way: Vector3i in ChunkMesher.DIRS:
		for wall_way: Vector3i in ChunkMesher.DIRS:
			var along := floor_way.abs() + wall_way.abs()
			if along.x + along.y + along.z != 2 or along[along.max_axis_index()] != 1:
				continue
			# A slab across `floor_way`, a wall five high at its end against `wall_way`.
			var third := (Vector3i.ONE - along) * 12
			var slab := AABB(Vector3.ZERO, Vector3(third + floor_way.abs() + wall_way.abs() * 12))
			var m := VoxelModel.new()
			for x in int(slab.size.x):
				for y in int(slab.size.y):
					for z in int(slab.size.z):
						m.set_voxel(Vector3i(x, y, z), GREY)
						var off: int = Vector3i(x, y, z)[wall_way.abs().max_axis_index()]
						if off == (0 if wall_way[wall_way.abs().max_axis_index()] > 0 else 11):
							for k in range(1, 6):
								m.set_voxel(Vector3i(x, y, z) + floor_way * k, GREY)
			m.creases = VoxelShade.HUNG
			var shade := VoxelShade.new(m)
			var start := (Vector3i.ONE - along) * 6 + wall_way.abs() * (0 if wall_way[wall_way.abs().max_axis_index()] > 0 else 11)
			var got := range(1, 5).map(func(k: int) -> int: return shade.depth(start + wall_way * k, _side(floor_way)))
			if got != ([0, 0, 0, 0] if floor_way == Vector3i.DOWN else [3, 2, 1, 0]):
				odd.append([floor_way, wall_way, got])
	_check(odd.is_empty(), "a crease reads alike every way round: %s" % [odd])


## What stands on a floor darkens at its foot on all four sides, what hangs does not.
func _test_foot() -> void:
	var post := [[Vector3i.ZERO, Vector3i(6, 9, 6)]]
	var stands := VoxelShade.new(_model(post, VoxelShade.STANDS))
	var hangs := VoxelShade.new(_model(post))
	var alike := true
	for way: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var at := Vector3i(3, 0, 3) + way * 3
		at = at.clamp(Vector3i.ZERO, Vector3i(5, 8, 5))
		for y in 9:
			var p := Vector3i(at.x, y, at.z)
			alike = alike and stands.depth(p, _side(way)) == maxi(VoxelShade.REACH - y, 0) and hangs.depth(p, _side(way)) == 0
	_check(alike, "the foot of what stands is darker by three voxels, of what hangs it is not")
	_check(stands.depth(Vector3i(3, 8, 3), _side(Vector3i.UP)) == 0, "its top is as it was")


## The colours the faces are drawn with: the same merged and one by one, never lighter than without the creases, the alpha
## (a face's board) and what glows left alone.
func _test_colours() -> void:
	var game := _Game.new()
	var props = Props.new(game)
	for kind: String in ["chest", "table", "wooden_chair", "barrel", "mirror_glass"]:
		var model = props._model(kind)
		var plain = model.marked(model.marks)
		plain.creases = VoxelShade.NONE
		var merged := _faces(model.build_merged_mesh(false, VoxelContour.NONE))
		var whole := _faces(model.build_mesh(null, VoxelContour.EACH))
		var without := _faces(plain.build_mesh(null, VoxelContour.EACH))
		var same := merged.size() == whole.size() and without.size() == whole.size()
		var lighter := 0
		var darker := 0
		for at: Array in whole:
			var c: Color = whole[at]
			var was: Color = without.get(at, Color.BLACK)
			same = same and merged.get(at, Color.BLACK) == c and is_equal_approx(was.a, c.a)
			lighter += int(c.r > was.r or c.g > was.g or c.b > was.b)
			darker += int(c.r < was.r)
			if at[1] == Vector3i.DOWN:
				same = same and c == was
		_check(same, "%s: a face has the same colour merged and not" % kind)
		_check(lighter == 0 and darker > 0 and darker < whole.size(), "%s: %d of %d faces darker, %d lighter" % [kind, darker, whole.size(), lighter])
	var hearth := _model([[Vector3i.ZERO, Vector3i(8, 1, 8)], [Vector3i(0, 1, 0), Vector3i(8, 4, 1)]])
	hearth.set_voxel(Vector3i(3, 0, 1), GREY, false, true)
	var faces := _faces(hearth.build_merged_mesh(false, VoxelContour.NONE))
	# (A face's place is its lowest corner: that of a top is a voxel up.)
	var coal: Color = faces[[Vector3i(3, 1, 1), Vector3i.UP]]
	var beside: Color = faces[[Vector3i(4, 1, 1), Vector3i.UP]]
	_check(absf(coal.r - GREY.r) < 0.01 and beside.r < GREY.r * 0.8, "what glows keeps its own light: %s, beside it %s" % [coal, beside])
	_check(hearth.marked(0).creases == VoxelShade.HUNG and hearth.cut_below(3).creases == VoxelShade.HUNG, "a copy has them too")
	game.world_root.free()


## Each voxel's face of `mesh` (a merged quad's one by one, the contour left out): [its corner, its way] -> its colour.
static func _faces(mesh: ArrayMesh) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var words: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var out := {}
	for q in pts.size() / 4:
		if int(words[q * 4].x) >> 14 & ChunkMesher.CONTOUR != 0:
			continue
		var box := AABB(pts[q * 4], Vector3.ZERO)
		for k in range(1, 4):
			box = box.expand(pts[q * 4 + k])
		var size := Vector3i(box.size.round())
		for x in maxi(size.x, 1):
			for y in maxi(size.y, 1):
				for z in maxi(size.z, 1):
					out[[Vector3i(box.position.round()) + Vector3i(x, y, z), Vector3i(ways[q * 4].round())]] = colours[q * 4]
	return out


## What has which: what stands its creases and a floor in shade, what hangs or lies in water its creases alone, a picture
## and a rug neither, nor what is held in the hands or drawn as an icon.
func _test_kinds() -> void:
	var game := _Game.new()
	var props = Props.new(game)
	var want := {"chest": VoxelShade.STANDS, "workbench": VoxelShade.STANDS, "fence": VoxelShade.STANDS, "stairs": VoxelShade.STANDS,
		"mirror_glass": VoxelShade.HUNG, "wall_shelf": VoxelShade.HUNG, "ladder": VoxelShade.HUNG,
		"rug": VoxelShade.NONE, "canvas_small": VoxelShade.NONE, "card": VoxelShade.NONE}
	var got := {}
	for kind: String in want:
		got[kind] = props._model(kind).creases
	_check(got == want, "who has a shade: %s" % [got])
	_check(VoxelProps.prop("chest").creases == VoxelShade.NONE, "the model things are held and drawn small by has none")
	game.world_root.free()


# --- The shade on the floor ------------------------------------------------------


## The step of the shade `tiles` (VoxelShade.floor_of) at texel x, z off the model's corner; 0 for none. As the shader reads
## it, out of the numbers of FloorShadeMesh.rows_of.
func _step(tiles: Dictionary, x: int, z: int) -> int:
	var planes: Variant = tiles.get(Vector2i(x >> 3, z >> 3))
	if planes == null:
		return 0
	return _step_of(FloorShadeMesh.rows_of(planes)[z & 7], x & 7)


## Step `x` of a row of texels, as floor_shade.gdshader takes it.
static func _step_of(row: float, x: int) -> int:
	var bits := int(row + 0.5) >> x
	return bits & 1 | bits >> 7 & 2 | bits >> 14 & 4


## By a long wall the shade is the deepest and falls a step a texel, gone a cell away, along all its length alike; nothing
## lies under what stands on the floor itself.
func _test_floor_by_wall() -> void:
	var tiles := VoxelShade.floor_of(_model([[Vector3i(0, 0, 0), Vector3i(64, 12, 8)]], VoxelShade.STANDS))
	var off := range(8, 18).map(func(z: int) -> int: return _step(tiles, 32, z))
	_check(off == [7, 6, 5, 4, 3, 2, 1, 0, 0, 0], "off a wall: %s" % [off])
	var north := range(8, 18).map(func(z: int) -> int: return _step(tiles, 32, 7 - z))
	_check(north == off, "the same to its other side: %s" % [north])
	var alike := range(12, 52).all(func(x: int) -> bool: return range(8, 18).all(func(z: int) -> bool: return _step(tiles, x, z) == off[z - 8]))
	_check(alike, "and all along it")
	_check(range(64).all(func(x: int) -> bool: return range(8).all(func(z: int) -> bool: return _step(tiles, x, z) == 0)), "none under it")
	var low := VoxelShade.floor_of(_model([[Vector3i(0, 0, 0), Vector3i(64, 2, 8)]], VoxelShade.STANDS))
	var by_low := range(8, 18).map(func(z: int) -> int: return _step(low, 32, z))
	_check(by_low[0] < off[0] and by_low[0] > 0 and by_low[9] == 0, "by a plank lying on the floor it is weaker: %s" % [by_low])
	var tall := VoxelShade.floor_of(_model([[Vector3i(0, 0, 0), Vector3i(64, 40, 8)]], VoxelShade.STANDS))
	_check(range(8, 18).all(func(z: int) -> bool: return _step(tall, 32, z) == off[z - 8]), "by a taller one it is the same")
	# Each plane holds the next: so an OR of two shades is the deeper of them.
	var nested := true
	for t: Vector2i in tiles:
		for k in range(1, STEPS):
			nested = nested and tiles[t][k] & ~tiles[t][k - 1] == 0
	_check(nested, "a deeper step is over all the lesser ones")
	_check(VoxelShade.floor_of(VoxelModel.new()).is_empty(), "a model of nothing throws none")


## A table: its floor in shade under the top, more than beside it, and by each leg; what hangs higher shades less.
func _test_floor_by_legs() -> void:
	var legs := [Vector3i(0, 0, 0), Vector3i(14, 0, 0), Vector3i(0, 0, 14), Vector3i(14, 0, 14)].map(
		func(at: Vector3i) -> Array: return [at, Vector3i(2, 10, 2)])
	var table := VoxelShade.floor_of(_model(legs + [[Vector3i(0, 10, 0), Vector3i(16, 2, 16)]], VoxelShade.STANDS))
	var middle := _step(table, 8, 8)
	_check(middle > 0 and _step(table, 8, 17) <= middle and _step(table, 8, 24) == 0, "under a table %d, beside it %d" % [middle, _step(table, 8, 17)])
	_check(_step(table, 2, 1) >= VoxelShade.BY_LEG[0] and _step(table, 0, 0) == 0, "by its leg %d, none under it" % _step(table, 2, 1))
	var high := VoxelShade.floor_of(_model([[Vector3i(0, 24, 0), Vector3i(16, 2, 16)]], VoxelShade.STANDS))
	_check(_step(high, 8, 8) < middle, "a board hung higher shades less: %d" % _step(high, 8, 8))
	var pole := VoxelShade.floor_of(_model([[Vector3i(4, 0, 4), Vector3i(1, 12, 1)]], VoxelShade.STANDS))
	var by := range(5, 9).map(func(x: int) -> int: return _step(pole, x, 4))
	_check(by[0] == VoxelShade.BY_LEG[0] and by[1] == VoxelShade.BY_LEG[1] and by[3] <= 1, "by a thin pole: %s" % [by])
	var pane := _model([], VoxelShade.STANDS)
	for x in 16:
		for y in 8:
			pane.set_voxel(Vector3i(x, y, 0), GREY, false, false, true)
	_check(VoxelShade.floor_of(pane).is_empty(), "glass throws none")


## The shade of every kind of thing stays within a cell of the cells it stands on (FloorShade looks no farther for whose
## shade a chunk has).
func _test_floor_reach() -> void:
	var game := _Game.new()
	_placed(_flat(16))
	var props = Props.new(game)
	var far := []
	var stand := 0
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		if item.get("prop", "none") == "none" or item.get("picture", "") != "" or Placed.is_fire({"item": id}):
			continue
		var model = props._model(item.prop)
		if model.creases != VoxelShade.STANDS:
			continue
		stand += 1
		var size := Placed.size_of(id)
		for t: Vector2i in VoxelShade.floor_of(model):
			if t.x < -1 or t.y < -1 or t.x > size or t.y > size:
				far.append([id, t])
				break
	_check(stand > 50 and far.is_empty(), "%d kinds of things throw their shade a cell round them: %s" % [stand, far])
	game.world_root.free()


## Eight steps a row in one number (FloorShadeMesh.rows_of) come out as they went in.
func _test_rows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var steps := PackedByteArray()
	var planes := PackedInt64Array()
	planes.resize(STEPS)
	for i in 64:
		steps.append(rng.randi_range(0, STEPS))
		for k in steps[i]:
			planes[k] |= 1 << i
	var rows := FloorShadeMesh.rows_of(planes)
	var back := PackedByteArray()
	for i in 64:
		back.append(_step_of(rows[i / 8], i % 8))
	_check(rows.size() == 8 and back == steps, "a row's steps go into a number and back")
	var whole := true
	for row in rows:
		# A float holds a whole number up to 2^24.
		whole = whole and row >= 0.0 and row < 1 << 24 and row == floorf(row)
	_check(whole, "each of them a whole number a float holds")


## A quad a cell on its floor, its texels in UV (natural ground told apart), its rows at every corner.
func _test_mesh() -> void:
	var planes := PackedInt64Array()
	planes.resize(STEPS)
	planes[0] = 0x0123456789abcdef
	planes[1] = 0x0000000000abcd00
	var other := planes.duplicate()
	other[0] = 0xff
	other[1] = 0
	var cells := {Vector3i(3, 5, 7): planes, Vector3i(-4, 1, -2): other}
	var mesh := FloorShadeMesh.mesh_of(cells, {Vector3i(-4, 1, -2): true})
	var a := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var near: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var far: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	_check(pts.size() == 8 and near.size() == 32 and far.size() == 32 and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() == 12, "a quad a cell")
	var fits := true
	for q in 2:
		var cell: Vector3i = cells.keys()[q]
		var rows := FloorShadeMesh.rows_of(cells[cell])
		var wild := FloorShadeMesh.WILD_UV if q == 1 else 0
		for k in 4:
			var i := q * 4 + k
			var at := pts[i] / WorldData.CELL - Vector3(cell)
			fits = fits and at.y == 0.0 and uvs[i] == Vector2(at.x * 8.0 + wild, at.z * 8.0) \
				and near.slice(i * 4, i * 4 + 4) == rows.slice(0, 4) and far.slice(i * 4, i * 4 + 4) == rows.slice(4)
	_check(fits, "its texels and rows at each corner of its cell")
	var node := FloorShadeMesh.sample()
	_check(node.layers == PixelView.LAYER_UNLIT and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and node.material_override is ShaderMaterial and node.mesh.get_surface_count() == 1, "drawn unlit, throwing no shadow of its own")
	node.free()


# --- Laid on the land ------------------------------------------------------------


## A land of `size` cells each way with its floor under level 1 and the things of it drawn, every chunk shown.
func _yard(size := 48) -> _Game:
	var game := _Game.new()
	game.world = _flat(size)
	game.world.refresh_shapes()
	game.placed = _placed(game.world)
	var drawn := _Drawn.new()
	drawn.maker = Props.new(game)
	game.props = drawn
	for key: Vector2i in game.world.chunks:
		game.chunks.shown[key] = true
	return game


## The shade laid by `floor_shade`: cell -> its eight rows, off the meshes it put into the world.
func _laid(floor_shade) -> Dictionary:
	var out := {}
	for key: Vector2i in floor_shade._nodes:
		var node: MeshInstance3D = floor_shade._nodes[key]
		if node == null:
			continue
		var a := node.mesh.surface_get_arrays(0)
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var near: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var far: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
		for q in pts.size() / 4:
			var cell := Vector3i((pts[q * 4] / WorldData.CELL).round())
			_check(not out.has(cell) and WorldData.chunk_key(cell.x, cell.z) == key, "a cell is laid once, by its own chunk")
			out[cell] = near.slice(q * 16, q * 16 + 4) + far.slice(q * 16, q * 16 + 4)
	return out


## The shade thing `e` throws by its own, as `_laid` gives it.
func _alone(game: _Game, e: Dictionary) -> Dictionary:
	var out := {}
	var tiles: Dictionary = game.props.shade_of(e)
	for t: Vector2i in tiles:
		out[Vector3i(e.cell.x + t.x, e.cell.y, e.cell.z + t.y)] = FloorShadeMesh.rows_of(tiles[t])
	return out


## Lays all that waits, frame by frame.
func _lay_all(floor_shade) -> Dictionary:
	while not floor_shade._stale.is_empty():
		floor_shade.update()
	return _laid(floor_shade)


## A thing set down throws its shade, two side by side the deeper of theirs, one gone none.
func _test_laid() -> void:
	var game := _yard()
	var floor_shade = FloorShade.new(game)
	var chest: Dictionary = game.placed.put(CHEST, Vector3i(5, 1, 5))
	floor_shade.changed(chest)
	_check(_laid(floor_shade).is_empty(), "nothing before its turn comes")
	var one := _lay_all(floor_shade)
	_check(not one.is_empty() and one == _alone(game, chest), "a chest throws its shade")
	_check(game.props.fitted == 1 and game.world_root.get_child_count() == 1, "in one mesh, its box fitted to the view")
	var table: Dictionary = game.placed.put("tools:table", Vector3i(6, 1, 5) + Vector3i(Placed.size_of(CHEST) - 1, 0, 0))
	floor_shade.changed(table)
	var both := _lay_all(floor_shade)
	var a := _alone(game, chest)
	var b := _alone(game, table)
	var deeper := both.size() > one.size()
	var shared := 0
	for cell: Vector3i in both:
		for z in 8:
			for x in 8:
				var of_a := _step_of(a[cell][z], x) if a.has(cell) else 0
				var of_b := _step_of(b[cell][z], x) if b.has(cell) else 0
				shared += int(of_a > 0 and of_b > 0)
				deeper = deeper and _step_of(both[cell][z], x) == maxi(of_a, of_b)
	_check(deeper and shared > 0, "where the shades of two things meet the deeper one stays (%d texels)" % shared)
	# A thing not drawn throws none (Props.shade_of).
	game.props.gone[table.cell] = true
	floor_shade.changed(table)
	_check(_lay_all(floor_shade) == one, "one gone takes its shade with it")
	game.props.gone[chest.cell] = true
	floor_shade.changed(chest)
	_check(_lay_all(floor_shade).is_empty() and floor_shade._nodes.is_empty(), "and the last one all of it")
	game.world_root.free()


## It lies on flat whole floors in the open alone: not over a hole or a slope, in a wall or in water; as the ground changes
## it is laid anew.
func _test_laid_on_floors() -> void:
	var game := _yard()
	var w: WorldData = game.world
	var floor_shade = FloorShade.new(game)
	var cell := Vector3i(5, 1, 5)
	floor_shade.changed(game.placed.put(CHEST, cell))
	var whole := _lay_all(floor_shade)
	var size := Placed.size_of(CHEST)
	var east := cell + Vector3i(size, 0, 0)
	var south := cell + Vector3i(0, 0, size)
	var west := cell - Vector3i(1, 0, 0)
	_check(whole.has(east) and whole.has(south) and whole.has(west), "a chest's shade reaches the cells beside it")
	w.set_cell(east.x, 0, east.z, Mat.AIR)
	w.set_cell(south.x, 1, south.z, Mat.STONE)
	w.set_cell(west.x, 1, west.z, Mat.WATER)
	for c: Vector3i in [east - Vector3i(0, 1, 0), south, west]:
		floor_shade.on_cell_changed(c)
	var now := _lay_all(floor_shade)
	_check(not now.has(east) and not now.has(south) and not now.has(west) and now.size() == whole.size() - 3,
		"none over a hole, in a wall, in water: %d of %d cells" % [now.size(), whole.size()])
	w.set_cell(east.x, 0, east.z, Mat.STONE)
	w.set_cell(south.x, 1, south.z, Mat.AIR)
	w.set_cell(west.x, 1, west.z, Mat.AIR)
	floor_shade.on_cell_changed(east)
	_check(_lay_all(floor_shade) == whole, "back with the floor")
	# Natural ground: the cell by a hole two cells off slopes down to it, and is told apart for the snow of the heights.
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.of_role("ground", Mat.STONE))
			w.set_natural(x, 0, z, true)
	floor_shade.on_cell_changed(cell)
	_check(_lay_all(floor_shade) == whole, "natural ground is a floor too")
	var mesh: Mesh = floor_shade._nodes[Vector2i.ZERO].mesh
	var uvs: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	_check(Array(uvs).all(func(uv: Vector2) -> bool: return uv.x >= FloorShadeMesh.WILD_UV), "and marked as such")
	game.world_root.free()


## A thing by the edge of its chunk: its shade goes on over the next one, each laid by its own mesh; one chunk a frame in
## play, all at once in its first.
func _test_laid_across_chunks() -> void:
	var game := _yard()
	var floor_shade = FloorShade.new(game)
	var chest: Dictionary = game.placed.put(CHEST, Vector3i(WorldData.CHUNK - Placed.size_of(CHEST), 1, WorldData.CHUNK - Placed.size_of(CHEST)))
	floor_shade.changed(chest)
	floor_shade.update()
	_check(floor_shade._nodes.size() == 4, "the four chunks it reaches are all laid in the first frame: %d" % floor_shade._nodes.size())
	for key: Vector2i in floor_shade._nodes.keys():
		floor_shade.on_freed(key)
	# (The chunks beside have none of it: they are passed over in the same frame.)
	for key: Vector2i in game.chunks.shown:
		floor_shade.on_shown(key)
	var laid := []
	for i in 5:
		floor_shade.update()
		laid.append(floor_shade._nodes.size())
	_check(laid == [1, 2, 3, 4, 4] and floor_shade._stale.is_empty(), "later one a frame: %s" % [laid])
	_check(_laid(floor_shade) == _alone(game, chest), "its whole shade over all of them")
	# A hole dug over the border may slope the ground on this side.
	floor_shade.on_cell_changed(Vector3i(WorldData.CHUNK + 1, 0, 3))
	_check(floor_shade._stale.has(Vector2i.ZERO) and floor_shade._stale.has(Vector2i(1, 0)), "a hole by the border counts for both sides")
	floor_shade._stale.clear()
	floor_shade.on_cell_changed(Vector3i(WorldData.CHUNK + 9, 0, WorldData.CHUNK * 2 + 3))
	_check(floor_shade._stale.is_empty(), "one where no thing throws a shade for none")
	game.world_root.free()


## The things of the whole world are known before their land is: the shade comes with its chunk and goes with it.
func _test_laid_as_chunks_come() -> void:
	var game := _yard()
	game.chunks.shown.clear()
	var floor_shade = FloorShade.new(game)
	var chest: Dictionary = game.placed.put(CHEST, Vector3i(5, 1, 5))
	floor_shade.changed(chest)
	_check(floor_shade._stale.is_empty() and _lay_all(floor_shade).is_empty(), "where the land is not drawn there is none")
	game.chunks.shown[Vector2i.ZERO] = true
	floor_shade.on_shown(Vector2i.ZERO)
	_check(_lay_all(floor_shade) == _alone(game, chest), "drawn, it has the shades of the things there")
	var node: Node = floor_shade._nodes[Vector2i.ZERO]
	game.chunks.shown.clear()
	floor_shade.on_freed(Vector2i.ZERO)
	_check(node.is_queued_for_deletion() and floor_shade._nodes.is_empty(), "drawn no more, it has none")
	game.world_root.free()
