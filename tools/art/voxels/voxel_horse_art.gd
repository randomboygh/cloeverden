extends RefCounted
## Voxel models of a horse's saddle and saddlebags lying on the ground (backlog 2x item 13; `drop`, centred on the origin).
## Called by `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const LEATHER := Color(0.66, 0.38, 0.22)
const LEATHER_DARK := Color(0.45, 0.26, 0.15)
const CLOTH := Color(0.72, 0.28, 0.24)
const TRIM := Color(0.86, 0.68, 0.36)
const IRON := Color(0.56, 0.58, 0.64)
const SACK := Color(0.68, 0.53, 0.33)
const SACK_DARK := Color(0.54, 0.41, 0.24)
const FLAP := Color(0.48, 0.58, 0.4)


static func drop(model: String):
	match model:
		"saddle":
			return saddle()
		"saddlebags":
			return saddlebags()
	return null


## The saddle as it stands on the ground: an arch of cloth, the leather seat over it, the pommel and the higher back, a
## stirrup at each side.
static func saddle() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-4, 4):
		for y in 4:
			for z in [-3, 2]:
				m.set_voxel(Vector3i(x, y, z), TRIM if y == 0 or x in [-4, 3] else CLOTH)
		for z in range(-2, 2):
			m.set_voxel(Vector3i(x, 4, z), CLOTH)
	for x in range(-3, 3):
		for z in range(-2, 2):
			m.set_voxel(Vector3i(x, 5, z), LEATHER if (x + z) % 3 != 0 else LEATHER * 1.1)
		for z in [-3, 2]:
			m.set_voxel(Vector3i(x, 4, z), LEATHER_DARK)
	for z in range(-2, 2):
		m.set_voxel(Vector3i(-3, 6, z), LEATHER)
		m.set_voxel(Vector3i(-4, 7, z), LEATHER_DARK)
		m.set_voxel(Vector3i(-4, 6, z), LEATHER_DARK)
	for z in range(-1, 1):
		m.set_voxel(Vector3i(3, 6, z), LEATHER_DARK)
		m.set_voxel(Vector3i(3, 5, z), LEATHER_DARK)
	for z in [-4, 3]:
		m.set_voxel(Vector3i(0, 2, z), LEATHER_DARK)
		m.set_voxel(Vector3i(0, 1, z), IRON)
		m.set_voxel(Vector3i(0, 0, z), IRON)
	return m


## Two sacks side by side, joined by a strap of cloth.
static func saddlebags() -> VoxelModel:
	var m := VoxelModel.new()
	for side in [-1, 1]:
		for x in range(-2, 2):
			for y in 5:
				for z in range(-2, 2):
					if (y == 0 or y == 4) and x in [-2, 1] and z in [-2, 1]:
						continue
					m.set_voxel(Vector3i(x + side * 3, y, z), SACK_DARK if x == 1 or (x + y + z) % 5 == 0 else SACK)
		for x in range(-2, 2):
			m.set_voxel(Vector3i(x + side * 3, 3, 2), FLAP)
		m.set_voxel(Vector3i(side * 3, 2, 2), LEATHER_DARK)
	for x in range(-4, 4):
		for z in range(-1, 1):
			m.set_voxel(Vector3i(x, 5, z), FLAP if x % 2 == 0 else FLAP * 0.9)
	return m
