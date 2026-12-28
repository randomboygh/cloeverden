extends RefCounted
## Voxel models of the cart a donkey or a horse draws (`drop`, centred on the origin): its body with the shafts, one wheel, and
## what it carries by how full it is, along its length (z, front to the south), the ground at y 0 and the axle at z 0, 8 voxels
## a cell, put together by the game (src/client/game/carts.gd); the cart whole as it lies on the ground; and a donkey's packs.
## Called by `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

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
const STRAP := Color(0.45, 0.26, 0.15)
const BLANKET := Color(0.42, 0.55, 0.36)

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


static func drop(model: String):
	match model:
		"cart":
			return whole()
		"cart_body":
			return body()
		"cart_wheel":
			return wheel()
		"cart_load_1", "cart_load_2", "cart_load_3":
			return cargo(int(model.right(1)))
		"packs":
			return packs()
	return null


## The cart on its wheels, nothing in it.
static func whole() -> VoxelModel:
	var m := body()
	var round := wheel()
	for x: int in [-WHEEL_X, WHEEL_X - 1]:
		for p: Vector3i in round.voxels:
			m.set_voxel(p + Vector3i(x, 0, 0), round.voxels[p])
	return m


## Two pack bags joined by the blanket that lies on the donkey's back, strapped twice each.
static func packs() -> VoxelModel:
	var m := VoxelModel.new()
	for side in [-1, 1]:
		for x in range(-2, 2):
			for y in 5:
				for z in range(-4, 4):
					if (y == 0 or y == 4) and (x in [-2, 1] and z in [-4, 3]):
						continue
					var strap := z in [-2, 1]
					m.set_voxel(Vector3i(x + side * 4, y, z), STRAP if strap else (SACK_DARK if y == 0 else SACK))
	for x in range(-5, 5):
		for z in range(-3, 3):
			m.set_voxel(Vector3i(x, 5 if absi(x * 2 + 1) > 4 else 4, z), BLANKET if z not in [-3, 2] else BLANKET * 0.85)
	return m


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


## A wheel standing on the ground, its axle along x: a rim, spokes and a hub, a voxel thick.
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
				m.set_voxel(Vector3i(0, y + WHEEL, z), c)
	return m


## What lies in the bed: `full` 1 two sacks, 2 sacks and a crate, 3 heaped over the sides.
static func cargo(full: int) -> VoxelModel:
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
