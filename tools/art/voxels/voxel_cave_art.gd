extends RefCounted
## Voxel models of the beasts of the caves (backlog 2ав line 13): the heap that grows under a flock of bats and the
## mole's heap of loose earth. Called by `VoxelArt.prop`; one cell is 8 voxels, y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")

const DROPPINGS: Array[Color] = [Color(0.31, 0.24, 0.19), Color(0.24, 0.18, 0.15), Color(0.4, 0.32, 0.25)]
const CHALK := Color(0.66, 0.62, 0.55)
const EARTH: Array[Color] = [Color(0.34, 0.24, 0.19), Color(0.27, 0.19, 0.15), Color(0.43, 0.32, 0.25)]
const PEBBLE := Color(0.52, 0.51, 0.54)


## The model by its name, null for one not drawn here; `<name>_snow`: under the winter's snow (none falls in a cave).
static func prop(model: String) -> VoxelModel:
	match model:
		"bat_guano":
			return droppings(0)
		"bat_guano_1", "bat_guano_2", "bat_guano_3":
			return droppings(int(model.right(1)))
		"molehill":
			return molehill()
	return null


## The heap under the bats: a stain with a few droppings when it is empty, a higher heap streaked with white the fuller it is.
static func droppings(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	var reach := 4.6 + full * 0.8
	for x in 16:
		for z in 16:
			var h := DenArt._hill(x, z, Vector2(8, 8), reach, reach, reach, 1.0 + full * 1.5)
			if full == 0 and DenArt._dice(x, z, 5) > 0.45:
				h = 0
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(DROPPINGS, x, y, z) if y < h - 1 or DenArt._dice(x, z, 9) > 0.13 else CHALK)
	# What fell past it.
	for at: Vector2i in [Vector2i(1, 9), Vector2i(13, 3), Vector2i(4, 1), Vector2i(14, 11), Vector2i(3, 13)]:
		m.set_voxel(Vector3i(at.x, 0, at.y), DROPPINGS[1] if at.x % 2 == 0 else CHALK)
	return m


## A heap of crumbled earth with a dent on its top, a few clods and a pebble rolled off it.
static func molehill() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 16:
		for z in 16:
			var h := DenArt._hill(x, z, Vector2(8, 8), 6.6, 6.0, 6.4, 5.6)
			if h > 4 and Vector2(x - 8, z - 8).length() < 1.8:
				h -= 1
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(EARTH, x, y, z))
	for at: Vector2i in [Vector2i(1, 5), Vector2i(14, 9), Vector2i(4, 14), Vector2i(12, 2), Vector2i(11, 14)]:
		m.set_voxel(Vector3i(at.x, 0, at.y), EARTH[at.x % 3])
	DenArt._box(m, Vector3i(13, 0, 12), Vector3i(2, 1, 2), PEBBLE)
	return m
