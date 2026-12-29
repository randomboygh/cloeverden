extends RefCounted
## Voxel models of the furniture woven of twigs ("Tools", the "Wicker furniture" bundle): an armchair and a folding
## screen. Called by `VoxelArt.prop`; one cell is 8 voxels, the front to the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Peeled twigs: the two strands of the weave, a rim or a post lit from above, the hollow under a thing.
const TWIG := Color(0.8, 0.62, 0.36)
const TWIG_DARK := Color(0.66, 0.48, 0.26)
const RIM := Color(0.9, 0.74, 0.47)
const POST := Color(0.5, 0.34, 0.19)
const CLOTH := Color("5c856b")
const CLOTH_LIGHT := Color("759e80")
const LINEN := Color(0.88, 0.84, 0.72)


static func prop(kind: String) -> VoxelModel:
	match kind:
		"wicker_chair":
			return chair()
		"wicker_screen":
			return screen()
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


## A deep round armchair: its woven side goes round the seat, high behind and lower to the front as arms.
static func chair() -> VoxelModel:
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


## A folding screen two cells long: three leaves set at angles so that they stand, posts between them; each of upright twigs
## with two bands of cloth woven through.
static func screen() -> VoxelModel:
	var m := VoxelModel.new()
	const HIGH := 14
	# How deep each column of the plan stands: three leaves, a zigzag.
	const DEEP := [2, 2, 3, 4, 5, 5, 5, 4, 3, 2, 2, 2, 3, 4, 5, 5]
	for x in 16:
		var post := x % 5 == 0
		for y in range(0 if post else 1, HIGH):
			var c := TWIG if x % 2 else TWIG_DARK
			if post:
				c = POST
			elif y == HIGH - 1 or y == 1:
				c = RIM
			elif y in [3, 4, 10, 11]:
				c = CLOTH if y % 2 else LINEN
			m.set_voxel(Vector3i(x, y, DEEP[x]), c)
		if post:
			m.set_voxel(Vector3i(x, HIGH, DEEP[x]), RIM)
	return m
