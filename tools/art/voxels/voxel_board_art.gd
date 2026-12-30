extends RefCounted
## Voxel models of the "Board games" bundle of the "Tools" mod: the game table and the board for a table, bare, the card
## table and the pack of cards. Called by `VoxelArt.prop`; the pieces and the cards are set on them by the party played
## there (src/client/view/models/board_model.gd, card_table_model.gd).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const LIGHT := Color8(206, 164, 108)
const DARK := Color8(120, 78, 46)
const EDGE := Color8(92, 58, 34)
## The level of the table's squares, over its top.
const HIGH := 6
const RIM := Color8(134, 86, 50)
const CLOTH := Color8(52, 104, 70)
const CLOTH_DARK := Color8(46, 94, 63)
const PAPER := Color8(236, 224, 196)
const BACK := Color8(40, 84, 120)


static func prop(kind: String) -> VoxelModel:
	match kind:
		"game_table":
			return table()
		"game_board":
			var m := VoxelModel.new()
			_squares(m, 0, 1)
			return m
		"card_table":
			return card_table()
		"card_deck":
			# In the hand; on a table the party's cards lie in its place (CardTableModel).
			var m := VoxelModel.new()
			for x in 3:
				for z in 4:
					m.set_voxel(Vector3i(2 + x, 0, 2 + z), PAPER)
					m.set_voxel(Vector3i(2 + x, 1, 2 + z), BACK)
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


## A table four cells wide for six at cards, its corners cut, green cloth within a wooden rim.
static func card_table() -> VoxelModel:
	const WIDE := 32
	var m := VoxelModel.new()
	for x in WIDE:
		for z in WIDE:
			var a := mini(x, WIDE - 1 - x)
			var b := mini(z, WIDE - 1 - z)
			if a + b < 6:
				continue
			m.set_voxel(Vector3i(x, HIGH - 1, z), EDGE)
			var cloth := CLOTH if (x * 7 + z * 3) % 5 else CLOTH_DARK
			m.set_voxel(Vector3i(x, HIGH, z), RIM if mini(a, b) < 2 or a + b < 9 else cloth)
	for x: int in [8, 9, 22, 23]:
		for z: int in [8, 9, 22, 23]:
			for y in HIGH - 1:
				m.set_voxel(Vector3i(x, y, z), EDGE if x % 2 == 0 else EDGE.darkened(0.15))
	return m
