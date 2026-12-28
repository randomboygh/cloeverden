extends "res://tests/unit/test_case.gd"
## The contour round the things of voxels (VoxelContour): its strips read as world.gdshader reads them (vertex, «A strip
## of a thing's contour»; `_strip` here is that block at the usual tilt), laid on a picture of the thing a pixel a voxel,
## in the eight views the camera rests at.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PropMeshes := preload("res://src/client/game/prop_meshes.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

## Things of all sorts: a plain box, legs, a back, a round one, one of many small parts, a tall one.
const KINDS := ["chest", "table", "wooden_chair", "fermenting_barrel", "wooden_bench", "cupboard"]
## No voxel's corner lies on the middle of a pixel in a view aslant with the picture's grid moved so.
const GRID := Vector2(0.137, 0.291)


func run() -> void:
	_test_closed()
	_test_switch()
	_test_each()
	_test_turned()
	_test_lying()
	_test_ends()


## The picture's ways up and right on the ground in the view turned `turn` eighths (0 looks north).
static func _view(turn: int) -> Array[Vector2]:
	var up := Vector2(0.0, -1.0).rotated(-turn * PI * 0.25).snapped(Vector2.ONE * 0.00001)
	return [up, Vector2(-up.y, up.x)]


## Where point `p` (in voxels) is on the picture of view `v`: right and up, in pixels.
static func _at(p: Vector3, v: Array[Vector2]) -> Vector2:
	var ground := Vector2(p.x, p.z)
	return Vector2(ground.dot(v[1]), ground.dot(v[0]) + p.y)


## Puts into `into` the pixels whose middles lie in the parallelogram from `p` along `a` and `b`, the grid moved by `grid`.
static func _fill(p: Vector2, a: Vector2, b: Vector2, grid: Vector2, into: Dictionary) -> void:
	var det := a.cross(b)
	if absf(det) < 0.001:
		return
	p -= grid
	var lo := p.min(p + a).min(p + b).min(p + a + b)
	var hi := p.max(p + a).max(p + b).max(p + a + b)
	for y in range(floori(lo.y), ceili(hi.y)):
		for x in range(floori(lo.x), ceili(hi.x)):
			var q := Vector2(x + 0.5, y + 0.5) - p
			var s := q.cross(b) / det
			var t := a.cross(q) / det
			if s > -0.001 and s < 0.999 and t > -0.001 and t < 0.999:
				into[Vector2i(x, y)] = true


static func _grid(turn: int) -> Vector2:
	return GRID if turn % 2 == 1 else Vector2.ZERO


## The pixels of `model` in the view turned `turn` eighths.
static func _picture(model, turn: int) -> Dictionary:
	var v := _view(turn)
	var out := {}
	for p: Vector3i in model.voxels:
		var at := Vector3(p)
		if not model.voxels.has(p + Vector3i.UP):
			_fill(_at(at + Vector3.UP, v), _at(Vector3.RIGHT, v), _at(Vector3.BACK, v), _grid(turn), out)
		for side: Vector3i in [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]:
			if Vector2(side.x, side.z).dot(v[0]) < -0.01 and not model.voxels.has(p + side):
				var along := Vector3(side).cross(Vector3.UP)
				var corner := at + Vector3(side).max(Vector3.ZERO) + (-along).max(Vector3.ZERO)
				_fill(_at(corner, v), _at(along, v), _at(Vector3.UP, v), _grid(turn), out)
	return out


## The way a line a pixel wide goes out of the thing on the picture (contour_way).
static func _way(along: Vector3, unseen: Vector3, v: Array[Vector2]) -> Vector2:
	var run := _at(along, v)
	var away := _at(unseen, v)
	var o := Vector2(run.y, -run.x)
	if o.dot(away) < 0.0:
		o = -o
	return Vector2(0.0, signf(o.y)) if absf(o.y) > absf(o.x) * 0.99 else Vector2(signf(o.x), 0.0)


## Where the four corners of strip `q` of `arrays` go in view `v`: empty when it is not shown there.
static func _strip(arrays: Array, q: int, v: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var word := int(arrays[Mesh.ARRAY_TEX_UV2][q].y + 0.5)
	var foot := word & VoxelContour.DOWN != 0
	var way := float(word & 7) * PI * 0.25
	var seen: Vector3 = arrays[Mesh.ARRAY_NORMAL][q]
	var unseen := Vector3.DOWN if foot else Vector3(sin(way), 0.0, -cos(way))
	var to_eye := Vector3(-v[0].x, 1.0, -v[0].y)
	var top := seen.y > 0.5
	var over := Vector2(unseen.x, unseen.z) if top else -Vector2(seen.x, seen.z)
	var most := 2.0 if top else 1.0
	var look := clampf(roundf(atan2(over.dot(v[1]), over.dot(v[0])) / (PI * 0.25)), -most, most)
	if word & (VoxelContour.LOOKS << int(look + 2.5)) == 0 or seen.dot(to_eye) <= 0.02 or unseen.dot(to_eye) >= 0.02:
		return out
	var along := seen.cross(unseen)
	var o := _way(along, unseen, v)
	for k in range(q, q + 4):
		var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][k]
		var end := along * uv.y
		var next := _way(seen, unseen, v) if end.dot(to_eye) > 0.02 else _way(unseen, end, v)
		var at := _at(arrays[Mesh.ARRAY_VERTEX][k], v) + o * uv.x
		if next != o:
			at += _at(along, v).normalized() * uv.y * 0.45
		out.append(at)
	return out


## Whether vertex `k` of `arrays` is a strip's.
static func _is_strip(arrays: Array, k: int) -> bool:
	var word := int(arrays[Mesh.ARRAY_TEX_UV2][k].x)
	return word % 64 == ChunkMesher.NO_MATERIAL and (word / 16384) & ChunkMesher.CONTOUR != 0


## The first vertices of the strips of mesh `arrays`.
static func _strips(arrays: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in range(0, arrays[Mesh.ARRAY_VERTEX].size(), 4):
		if _is_strip(arrays, k):
			out.append(k)
	return out


## The pixels of the contour in `arrays` in the view turned `turn` eighths.
static func _line(arrays: Array, turn: int) -> Dictionary:
	var v := _view(turn)
	var out := {}
	for q in _strips(arrays):
		var at := _strip(arrays, q, v)
		if not at.is_empty():
			_fill(at[0], at[1] - at[0], at[3] - at[0], _grid(turn), out)
	return out


## [The bare pixels beside the thing that its line leaves open, those beside it in all, the line's pixels off it that
## do not touch it]: `body` and `line` of one view. A gap of a pixel or two between two parts of the thing needs none.
static func _judge(body: Dictionary, line: Dictionary) -> Array[int]:
	var open := 0
	var round := 0
	for p: Vector2i in body:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if body.has(p + d):
				continue
			round += 1
			if not line.has(p + d) and not body.has(p + d * 2) and not body.has(p + d * 3):
				open += 1
	var stray := 0
	for p: Vector2i in line:
		if not body.has(p):
			var near := false
			for y in range(-1, 2):
				for x in range(-1, 2):
					near = near or body.has(p + Vector2i(x, y))
			stray += 0 if near else 1
	return [open, round, stray]


## Seen along the voxels' rows the line runs unbroken all round a thing, a pixel wide; aslant it may miss a pixel or two
## at a corner. A bottle thrown or lying has it as well.
func _test_closed() -> void:
	var models := {}
	for kind: String in KINDS:
		models[kind] = VoxelProps.prop(kind)
	models["a bottle"] = VoxelProps.drop(Items.get_item("resources:message_bottle"))
	var straight := []
	var aslant := []
	var strays := []
	var sum := [0, 0]
	for name: String in models:
		var arrays: Array = models[name].build_merged_mesh().surface_get_arrays(0)
		_check(_strips(arrays).size() > 8, "%s has a contour" % name)
		for turn in 8:
			var told := _judge(_picture(models[name], turn), _line(arrays, turn))
			if turn % 2 == 0 and told[0] > 0:
				straight.append([name, turn, told])
			elif told[0] > 3:
				aslant.append([name, turn, told])
			if turn % 2 == 1:
				sum = [sum[0] + told[0], sum[1] + told[1]]
			if told[2] > 0:
				strays.append([name, turn, told])
	_check(straight.is_empty(), "the line round a thing is unbroken: %s" % [straight])
	_check(aslant.is_empty() and sum[0] * 50 < sum[1], "aslant it is all but unbroken (%s): %s" % [sum, aslant])
	_check(strays.is_empty(), "it runs along the thing, a pixel wide: %s" % [strays])


## With the setting off a mesh is made as if there were no contour, and so is one that asks for none.
func _test_switch() -> void:
	var model = VoxelProps.prop("chest")
	var none: Array = model.build_mesh(null, VoxelContour.NONE).surface_get_arrays(0)
	var merged: Array = model.build_merged_mesh(false, VoxelContour.NONE).surface_get_arrays(0)
	_check(_strips(none).is_empty() and _strips(merged).is_empty(), "a mesh that asks for no contour has none")
	_check(_strips(model.build_merged_mesh(true).surface_get_arrays(0)).is_empty(), "nor has a caster of the sun's shadow")
	var with: Array = model.build_mesh().surface_get_arrays(0)
	var faces: int = none[Mesh.ARRAY_VERTEX].size()
	_check(with[Mesh.ARRAY_VERTEX].slice(0, faces) == none[Mesh.ARRAY_VERTEX] and _strips(with)[0] == faces,
		"the contour comes after the faces, which are as without it")
	VoxelContour.on = false
	_check(model.build_mesh().surface_get_arrays(0) == none and model.build_merged_mesh().surface_get_arrays(0) == merged,
		"switched off, nothing of it is made")
	VoxelContour.on = true
	_check(Settings.DEFAULTS.contour and not Settings.QUALITIES.any(func(q: Dictionary) -> bool: return q.has("contour")),
		"it is on by default, and no preset of the quality switches it")


## In the heat a thing sways row by row: its strips are a voxel long there and draw the same line.
func _test_each() -> void:
	var model = VoxelProps.prop("wooden_chair")
	var long: Array = model.build_mesh().surface_get_arrays(0)
	var each: Array = model.build_mesh(null, VoxelContour.EACH).surface_get_arrays(0)
	var over := 0
	for q in _strips(each):
		if each[Mesh.ARRAY_VERTEX][q].distance_to(each[Mesh.ARRAY_VERTEX][q + 1]) > 1.001:
			over += 1
	_check(over == 0 and _strips(each).size() > _strips(long).size(), "strips of a voxel each: %d longer" % over)
	var other := []
	for turn in range(0, 8, 2):
		if _line(each, turn) != _line(long, turn):
			other.append(turn)
	_check(other.is_empty(), "they draw the line the long ones draw: %s" % [other])


## What lies on the ground has its corners turned by hand, its strips' words with them (VoxelContour.turned): a thing
## turned a quarter clockwise has the line it had in the view turned a quarter the other way.
func _test_turned() -> void:
	var arrays: Array = VoxelProps.prop("chest").build_mesh().surface_get_arrays(0)
	var turned := arrays.duplicate(true)
	turned[Mesh.ARRAY_TEX_UV2] = VoxelContour.turned(arrays[Mesh.ARRAY_TEX_UV2], 2)
	for k in arrays[Mesh.ARRAY_VERTEX].size():
		for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var p: Vector3 = arrays[what][k]
			turned[what][k] = Vector3(-p.z, p.y, p.x)
	var other := []
	for turn in 8:
		if _line(turned, turn) != _line(arrays, (turn + 2) % 8):
			other.append(turn)
	_check(other.is_empty(), "turned a quarter, its line turns with it: %s" % [other])


## A thing lying on the ground is laid of the faces one set down has (PropMeshes.lying): merged, in the heat whole with
## strips a voxel long; many in one mesh, four corners a face and the triangles by their numbers (mesh_of).
func _test_lying() -> void:
	var meshes = PropMeshes.new()
	var apple = VoxelProps.drop(Items.get_item("plants:apple"))
	var branch = VoxelProps.drop(Items.get_item("resources:branch"))
	var alone := func(model) -> Array: return meshes.mesh_of(meshes.lying(model)).surface_get_arrays(0)
	_check(alone.call(apple) == apple.build_merged_mesh().surface_get_arrays(0), "a thing lying has the faces of one set down")
	var one: Array = meshes.lying(branch)
	var heap := one.map(func(part: Variant) -> Variant: return part.duplicate())
	while heap[0].size() < 20000:
		for i in heap.size():
			heap[i].append_array(one[i])
	var mesh: ArrayMesh = meshes.mesh_of(heap)
	var index: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var wrong := 0
	for face in heap[0].size() / 4:
		for k in 6:
			if index[face * 6 + k] != face * 4 + [0, 1, 2, 0, 2, 3][k]:
				wrong += 1
	_check(wrong == 0 and index.size() * 4 == heap[0].size() * 6 and heap[0].size() > one[0].size() * 9,
		"a heap of them is one mesh, each face its two triangles: %d of %d wrong" % [wrong, index.size()])
	_check(alone.call(branch) == branch.build_merged_mesh().surface_get_arrays(0), "one after a heap has no more than its own")
	_check(meshes.of(branch).surface_get_arrays(0) == alone.call(branch) and meshes.lying_turned(branch, 3) == VoxelContour.turned(one[3], 3),
		"taken up it flies as it lay, lying turned its strips' words are turned")
	meshes.hot = true
	_check(alone.call(branch) == branch.build_mesh(null, VoxelContour.EACH).surface_get_arrays(0)
		and meshes.lying_turned(branch, 3) == VoxelContour.turned(meshes.lying(branch)[3], 3), "in the heat it is laid of whole faces")
	meshes.hot = false
	VoxelContour.on = false
	meshes.recontour()
	_check(alone.call(branch) == branch.build_merged_mesh(false, VoxelContour.NONE).surface_get_arrays(0)
		and _strips(meshes.of(branch).surface_get_arrays(0)).is_empty(), "the contour switched off, it is laid without")
	VoxelContour.on = true


## No line where the thing goes on past its cells (a fence's rails) nor under the water a vessel stands in; the strips
## carry the thing's own marks.
func _test_ends() -> void:
	var box = VoxelModel.new()
	for x in 6:
		for y in 6:
			for z in 6:
				box.set_voxel(Vector3i(x, y, z), Color(0.5, 0.4, 0.3))
	var whole: Array = box.build_mesh().surface_get_arrays(0)
	_check(_strips(whole).size() == 16, "a box has a strip a side of each of its edges but those over its bottom: %d" % _strips(whole).size())
	var dry: Array = box.build_mesh(null, VoxelContour.LONG, 2).surface_get_arrays(0)
	var low := 100.0
	for q in _strips(dry):
		low = minf(low, dry[Mesh.ARRAY_VERTEX][q].y)
	_check(low == 2.0 and _strips(dry).size() == 16, "a vessel's ends at the water: %s" % low)
	box = box.marked(ChunkMesher.ROOM_VOXEL)
	box.goes_on = 1 << 2
	var on: Array = box.build_mesh().surface_get_arrays(0)
	var south := 0
	var marks := {}
	for q in _strips(on):
		marks[(int(on[Mesh.ARRAY_TEX_UV2][q].x) / 16384) & ~ChunkMesher.CONTOUR] = true
		if [0, 1, 2, 3].all(func(k: int) -> bool: return on[Mesh.ARRAY_VERTEX][q + k].z == 6.0):
			south += 1
	_check(south == 0 and _strips(on).size() < 16, "none where it goes on to the south: %d" % south)
	_check(marks.keys() == [ChunkMesher.ROOM_VOXEL], "the strips have the thing's marks: %s" % [marks.keys()])
