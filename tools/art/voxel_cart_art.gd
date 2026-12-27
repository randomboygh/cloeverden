extends RefCounted
## Voxel models of the cart a donkey draws: its body with the shafts, one wheel, and what it carries, in rows by how full it is.
## Along its length (z, front to the south), the ground at y 0 and the axle at z 0; 8 voxels a cell.
## Called by `VoxelArt.prop`.

const VoxelModel := preload("res://src/client/view/voxel_model.gd")

const PLANK := Color(0.62, 0.45, 0.28)
const PLANK_LIGHT := Color(0.7, 0.53, 0.34)
const BEAM := Color(0.46, 0.32, 0.2)
const DARK := Color(0.33, 0.22, 0.14)
const RIM := Color(0.4, 0.28, 0.18)
const SPOKE := Color(0.68, 0.51, 0.32)
const IRON := Color(0.42, 0.42, 0.47)
const SACK := Color(0.76, 0.64, 0.44)
const SACK_DARK := Color(0.6, 0.48, 0.31)
const CRATE := Color(0.55, 0.38, 0.23)
const HAY := Color(0.82, 0.68, 0.32)

## Half its bed's width, its back and front ends, the bed's height, the wheel's radius and how far it stands from the middle,
## the shafts' distance from the middle and how far ahead they reach.
const HALF := 7
const BACK := -10
const FRONT := 8
const BED := 6
const WHEEL := 6
const WHEEL_X := 9
const SHAFT_X := 6
const SHAFT_TO := 22


## The body: the bed of planks, boarded sides with posts, the seat across at the front, the axle, the shafts and the bar
## between them.
static func body() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(BACK, FRONT + 1):
		for x in range(-HALF, HALF):
			m.set_voxel(Vector3i(x, BED, z), DARK if (z - BACK) % 3 == 2 else PLANK)
	for x: int in [-HALF, HALF - 1]:
		for z in range(BACK, FRONT - 2):
			var post := (z - BACK) % 5 == 0
			for y in range(BED + 1, BED + 5):
				if post or y != BED + 3:
					m.set_voxel(Vector3i(x, y, z), BEAM if post else (PLANK_LIGHT if y == BED + 4 else PLANK * 0.95))
	for x in range(-HALF + 1, HALF - 1):
		for y in range(BED + 1, BED + 5):
			m.set_voxel(Vector3i(x, y, BACK), DARK if y == BED + 3 else (PLANK_LIGHT if y == BED + 4 else PLANK * 0.95))
	for x in range(-HALF, HALF):
		for z in range(FRONT - 4, FRONT - 1):
			m.set_voxel(Vector3i(x, BED + 4, z), PLANK_LIGHT if z != FRONT - 4 else PLANK)
		m.set_voxel(Vector3i(x, BED + 1, FRONT), PLANK_LIGHT)
	for x in range(-WHEEL_X, WHEEL_X):
		m.set_voxel(Vector3i(x, WHEEL - 1, 0), BEAM)
	for x: int in [-SHAFT_X - 1, SHAFT_X]:
		for z in range(BACK + 2, SHAFT_TO + 1):
			var y := BED - 1 if z < FRONT else BED - 1 + mini(3, (z - FRONT) / 3)
			m.set_voxel(Vector3i(x, y, z), IRON if z == SHAFT_TO else PLANK)
			if z < FRONT + 8:
				m.set_voxel(Vector3i(x, y - 1, z), BEAM)
	for x in range(-SHAFT_X, SHAFT_X):
		m.set_voxel(Vector3i(x, BED, FRONT + 2), BEAM)
	return m


## A wheel about the origin, its axle along x: an iron tyre, a rim, spokes and a hub, a voxel thick.
static func wheel() -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(-WHEEL, WHEEL):
		for z in range(-WHEEL, WHEEL):
			var at := Vector2(z + 0.5, y + 0.5)
			var far := at.length()
			var c := Color.TRANSPARENT
			if far <= WHEEL + 0.1 and far > WHEEL - 1.0:
				c = RIM
			elif far < 1.6:
				c = IRON
			elif far <= WHEEL - 1.0 and (absf(at.x) < 0.8 or absf(at.y) < 0.8):
				c = SPOKE
			if c.a > 0.0:
				m.set_voxel(Vector3i(0, y, z), c)
	return m


## What lies in the bed: `full` 1 two sacks, 2 sacks and a crate, 3 heaped over the sides.
static func load(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	_sack(m, Vector3i(-6, BED + 1, BACK + 1))
	_sack(m, Vector3i(1, BED + 1, BACK + 2))
	if full > 1:
		for x in range(-6, 0):
			for y in range(BED + 1, BED + 7):
				for z in range(BACK + 7, BACK + 13):
					var edge := int(x in [-6, -1]) + int(y in [BED + 1, BED + 6]) + int(z in [BACK + 7, BACK + 12])
					m.set_voxel(Vector3i(x, y, z), BEAM if edge >= 2 else (CRATE if (y + x) % 3 != 0 else CRATE * 0.88))
		_sack(m, Vector3i(1, BED + 1, BACK + 8))
	if full > 2:
		_sack(m, Vector3i(-3, BED + 5, BACK + 2))
		for x in range(0, 6):
			for y in range(BED + 5, BED + 9):
				for z in range(BACK + 7, BACK + 13):
					m.set_voxel(Vector3i(x, y, z), HAY * (0.86 if (x * 3 + y * 5 + z * 7) % 4 == 0 else 1.0))
	return m


static func _sack(m: VoxelModel, at: Vector3i) -> void:
	for x in 5:
		for y in 4:
			for z in 5:
				if int(x in [0, 4]) + int(y in [0, 3]) + int(z in [0, 4]) < 2:
					m.set_voxel(at + Vector3i(x, y, z), SACK if (x + y * 2 + z) % 5 != 0 else SACK * 0.92)
	m.set_voxel(at + Vector3i(2, 4, 2), SACK_DARK)
	m.set_voxel(at + Vector3i(2, 5, 2), SACK)
