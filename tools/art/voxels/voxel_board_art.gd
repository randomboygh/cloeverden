extends RefCounted
## Voxel models of the "Board games" bundle of the "Tools" mod: the game table and the board for a table, bare. Called by
## `VoxelArt.prop`; the pieces are set on them by the party played there (src/client/view/models/board_model.gd).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const LIGHT := Color8(206, 164, 108)
const DARK := Color8(120, 78, 46)
const EDGE := Color8(92, 58, 34)
## The level of the table's squares, over its top.
const HIGH := 6


static func prop(kind: String) -> VoxelModel:
	match kind:
		"game_table":
			return table()
		"game_board":
			var m := VoxelModel.new()
			_squares(m, 0, 1)
			return m
	return null


## The squares, `step` voxels each, at level `y`: light in the corner of the north and the west, as "a8" is.
static func _squares(m: VoxelModel, y: int, step: int) -> void:
	for z in 8 * step:
		for x in 8 * step:
			m.set_voxel(Vector3i(x, y, z), LIGHT if (x / step + z / step) % 2 == 0 else DARK)


## A low table two cells wide on four square legs, the whole of its top the board.
static func table() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 16:
		for z in 16:
			m.set_voxel(Vector3i(x, HIGH - 1, z), EDGE)
			if x % 14 < 2 and z % 14 < 2:
				for y in HIGH - 1:
					m.set_voxel(Vector3i(x, y, z), EDGE if x % 2 == 0 else EDGE.darkened(0.15))
	_squares(m, HIGH, 2)
	return m
