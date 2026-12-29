extends RefCounted
## Voxel models of the furniture woven of twigs ("Tools", the "Wicker furniture" bundle): an armchair and a folding
## screen. Called by `VoxelArt.prop`; one cell is 8 voxels, the front to the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Peeled twigs: the two strands of the weave, a rim or a post lit from above, the hollow under a thing.
const TWIG := Color(0.8, 0.62, 0.36)
const TWIG_DARK := Color(0.66, 0.48, 0.26)
const RIM := Color(0.9, 0.74, 0.47)
const POST := Color(0.5, 0.34, 0.19)
const CLOTH := Color(0.36, 0.52, 0.42)
const CLOTH_LIGHT := Color(0.46, 0.62, 0.5)
const LINEN := Color(0.88, 0.84, 0.72)


static func prop(kind: String) -> VoxelModel:
	match kind:
		"wicker_chair_a":
			return chair_fan()
		"wicker_chair_b":
			return chair_tub()
		"wicker_chair_c":
			return chair_hood()
		"wicker_screen_a":
			return screen(0)
		"wicker_screen_b":
			return screen(1)
		"wicker_screen_c":
			return screen(2)
	return null


## The strand of the weave at `u` along it and `y` up.
static func _weave(u: int, y: int) -> Color:
	return TWIG if (u + y) % 2 == 0 else TWIG_DARK


## Whether column (x, z) of a cell is in its round of 8 voxels less `inset`.
static func _in_round(x: int, z: int, inset := 0.0) -> bool:
	return Vector2(x - 3.5, z - 3.5).length() <= 4.2 - inset


## A woven drum for a seat, `high` voxels, a cushion on it.
static func _seat(m: VoxelModel, high: int) -> void:
	for z in 8:
		for x in 8:
			if not _in_round(x, z):
				continue
			for y in high:
				if not _in_round(x, z, 1.0) or y == high - 1:
					m.set_voxel(Vector3i(x, y, z), RIM if y == high - 1 else (POST if y == 0 else _weave(x + z, y)))
			if _in_round(x, z, 1.0) and z > 1:
				m.set_voxel(Vector3i(x, high, z), CLOTH_LIGHT if z >= 5 else CLOTH)


## A tall back like a peacock's tail over a round seat, its ribs fanning out, open work near its rim.
static func chair_fan() -> VoxelModel:
	var m := VoxelModel.new()
	_seat(m, 3)
	for y in range(3, 15):
		for x in 8:
			var off := Vector2((x - 3.5) / 4.0, (y - 8.5) / 6.4)
			if off.length() > 1.02 and y > 8 or (y < 6 and absf(x - 3.5) > 1.0 + (y - 2)):
				continue
			var rim := Vector2((absf(x - 3.5) + 1.0) / 4.0, (y + 1 - 8.5) / 6.4).length() > 1.02 and y > 7
			var c := RIM if rim or x == 0 or x == 7 else _weave(x, y)
			# Hollow as a shell: its sides come forward; open work between the ribs under the rim.
			if not rim and y >= 10 and x > 0 and x < 7 and (x + y) % 2 == 0 and y < 13:
				continue
			m.set_voxel(Vector3i(x, y, 2 if x == 0 or x == 7 else (1 if x == 1 or x == 6 or y < 7 else 0)), c)
	for x: int in [0, 7]:
		for z in range(2, 6):
			m.set_voxel(Vector3i(x, 6, z), RIM)
		for y in range(3, 6):
			m.set_voxel(Vector3i(x, y, 5), POST)
	return m


## A deep round armchair: its woven side goes round the seat, high behind and lower to the front as arms.
static func chair_tub() -> VoxelModel:
	var m := VoxelModel.new()
	_seat(m, 3)
	for z in 7:
		for x in 8:
			if not _in_round(x, z) or _in_round(x, z, 1.0):
				continue
			var top := 10 if z < 2 else (9 if z == 2 else (7 if z < 5 else 6))
			for y in range(3, top + 1):
				m.set_voxel(Vector3i(x, y, z), RIM if y == top else _weave(x + z, y))
	return m


## The tub armchair with a woven hood over its back half.
static func chair_hood() -> VoxelModel:
	var m := chair_tub()
	for z in 5:
		for x in 8:
			if not _in_round(x, z):
				continue
			if not _in_round(x, z, 1.0):
				for y in range(7, 13):
					m.set_voxel(Vector3i(x, y, z), _weave(x + z, y))
			m.set_voxel(Vector3i(x, 13 if _in_round(x, z, 1.0) else 12, z), RIM if z == 4 else _weave(x + z, 14))
	return m


## A folding screen two cells long: three leaves set at angles to stand, posts between them. `look`: 0 leaves woven close,
## 1 arched leaves with open work above, 2 leaves of upright twigs with bands of coloured cloth.
static func screen(look: int) -> VoxelModel:
	var m := VoxelModel.new()
	const HIGH := 14
	# How deep each column of the plan stands: three leaves, a zigzag.
	const DEEP := [2, 2, 3, 4, 5, 5, 5, 4, 3, 2, 2, 2, 3, 4, 5, 5]
	const POSTS := [0, 5, 10, 15]
	for x in 16:
		var z: int = DEEP[x]
		if x in POSTS:
			for y in HIGH + (1 if look == 1 else 0) - (2 if look == 1 else 0):
				m.set_voxel(Vector3i(x, y, z), POST)
			m.set_voxel(Vector3i(x, HIGH - (1 if look == 1 else 0), z), RIM if look != 1 else POST)
			continue
		var k := x % 5
		var top := HIGH - 1
		if look == 1:
			top = HIGH if k == 2 or k == 3 else HIGH - 1
		for y in range(1, top + 1):
			var c := _weave(x, y)
			if y == top or y == 1:
				c = RIM
			elif look == 1 and y >= 9:
				if y == 9:
					c = RIM
				elif (x + y) % 2:
					continue
			elif look == 2:
				c = TWIG if x % 2 else TWIG_DARK
				if y in [3, 4, 10, 11]:
					c = CLOTH if y % 2 else LINEN
			m.set_voxel(Vector3i(x, y, z), c)
	return m
