extends RefCounted
## Voxel models of the pies (plants/pies), as they lie on the ground and stand on a table (`drop`, centred on the origin, the
## front to the south). Called by `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const CRUST := Color(0.66, 0.4, 0.17)
const BAKED := Color(0.8, 0.54, 0.24)
const GLAZE := Color(0.88, 0.65, 0.32)
const BERRY := Color(0.74, 0.1, 0.24)
const BERRY_DARK := Color(0.34, 0.16, 0.42)
const APPLE := Color(0.92, 0.78, 0.36)
const APPLE_SKIN := Color(0.76, 0.2, 0.15)
const MUSHROOM := Color(0.42, 0.25, 0.15)
const EYE := Color(0.16, 0.1, 0.1)


static func thing(model: String) -> VoxelModel:
	match model:
		"berry_pie":
			return _berry()
		"apple_pie":
			return _apple()
		"mushroom_pie":
			return _mushroom()
		"fish_pie":
			return _fish()
	return null


static func _far(x: int, z: int) -> float:
	return Vector2(x + 0.5, z + 0.5).length()


## The case of an open pie: a bottom and a rim one higher than what lies in it, crimped.
static func _case(m: VoxelModel) -> void:
	for z in range(-4, 4):
		for x in range(-4, 4):
			var d := _far(x, z)
			if d < 3.4:
				m.set_voxel(Vector3i(x, 0, z), CRUST * 0.9)
			if d > 2.9 and d < 3.8:
				m.set_voxel(Vector3i(x, 1, z), GLAZE if (x + z) % 2 == 0 else BAKED)


## Berries between the strips of a lattice of dough.
static func _berry() -> VoxelModel:
	var m := VoxelModel.new()
	_case(m)
	for z in range(-3, 3):
		for x in range(-3, 3):
			if _far(x, z) >= 2.9:
				continue
			var c := (BERRY if posmod(x * 5 + z * 3, 4) != 0 else BERRY_DARK) * (1.12 if (x + z) % 2 == 0 else 0.95)
			if x in [-2, 1] or z in [-2, 1]:
				c = GLAZE
			m.set_voxel(Vector3i(x, 1, z), c)
	return m


## Slices of apple laid round like a rose, the red skin on their backs.
static func _apple() -> VoxelModel:
	var m := VoxelModel.new()
	_case(m)
	for z in range(-3, 3):
		for x in range(-3, 3):
			var d := _far(x, z)
			if d >= 2.9:
				continue
			var skin: bool = posmod(x - z, 3) == 0 if d > 2.0 else (x == -1 and z == 0) or (x == 0 and z == -1)
			m.set_voxel(Vector3i(x, 1, z), APPLE_SKIN if skin else APPLE * (1.08 if d > 1.0 else 0.95))
	return m


## A closed round pie, a mushroom of darker dough on its lid.
static func _mushroom() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-4, 4):
		for x in range(-4, 4):
			var d := _far(x, z)
			if d < 3.4:
				m.set_voxel(Vector3i(x, 0, z), CRUST * 0.9)
			if d < 3.8:
				m.set_voxel(Vector3i(x, 1, z), CRUST if (x + z) % 2 == 0 else BAKED)
			if d < 3.0:
				m.set_voxel(Vector3i(x, 2, z), GLAZE if x < 1 else GLAZE * 0.94)
	for x in range(-2, 2):
		m.set_voxel(Vector3i(x, 2, -2), MUSHROOM * (1.25 if x < 0 else 1.0))
	for x in range(-3, 3):
		m.set_voxel(Vector3i(x, 2, -1), MUSHROOM * (1.25 if x < -1 else 1.0))
	for z in 2:
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, 2, z), CRUST * 1.05)
	return m


## A closed pie baked in the shape of a fish, scales cut in its back.
static func _fish() -> VoxelModel:
	var m := VoxelModel.new()
	# Half the width of the fish at each x from its nose to its tail.
	var half := [1, 2, 3, 3, 2, 1, 2, 3]
	for i in half.size():
		var x: int = i - 4
		for z in range(-half[i], half[i]):
			var edge: bool = z == -half[i] or z == half[i] - 1
			var c := BAKED if edge else GLAZE
			if i > 5:
				c = GLAZE if posmod(z, 2) == 0 else BAKED
			elif i == 2 and not edge:
				c = CRUST
			elif i > 2 and not edge and (i + z) % 2 == 0:
				c = CRUST * 1.1
			m.set_voxel(Vector3i(x, 0, z), CRUST * 0.9)
			m.set_voxel(Vector3i(x, 1, z), c)
	m.set_voxel(Vector3i(-3, 1, -1), EYE)
	return m
