extends RefCounted
## Voxel models of the "Music box" bundle of the "Tools" mod (backlog 2аг item 16): a box shut, `_open` its lid up over a
## gold round while it plays, and `_turns` the bluebird that turns on it (MusicBoxView).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color8(104, 52, 58)
const WOOD_LIGHT := Color8(142, 76, 72)
const GOLD := Color8(232, 186, 84)
const GOLD_DARK := Color8(180, 130, 52)
const VELVET := Color8(150, 44, 58)
const CREAM := Color8(246, 234, 208)
const BLUE := Color8(86, 142, 196)
const BLUE_DARK := Color8(52, 92, 144)
const BEAK := Color8(240, 160, 60)
## The top of the lid up, and the level the bird stands at, on the gold round.
const LID_TOP := 9
const ROUND := 2


static func drop(model: String) -> VoxelModel:
	var m := VoxelModel.new()
	if model == "music_box_turns":
		_bluebird(m)
		return m
	_body(m)
	if model == "music_box_open":
		_fill(m, Vector3i(1, 3, 1), Vector3i(6, LID_TOP, 1), WOOD_LIGHT)
		_fill(m, Vector3i(2, 3, 1), Vector3i(5, LID_TOP - 1, 1), VELVET)
		_fill(m, Vector3i(2, ROUND, 3), Vector3i(5, ROUND, 5), GOLD)
	else:
		# The lid shut, a gold round inlaid in it.
		_fill(m, Vector3i(1, 3, 2), Vector3i(6, 3, 6), WOOD_LIGHT)
		_fill(m, Vector3i(3, 3, 3), Vector3i(4, 3, 5), GOLD)
	return m


## A box of colour `c` from voxel `a` to `b` of the thing's cell, whose middle is the model's.
static func _fill(m: VoxelModel, a: Vector3i, b: Vector3i, c: Color) -> void:
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				m.set_voxel(Vector3i(x - 4, y, z - 4), c)


## The box's body, 6 wide and 5 deep, gold at its corners, a lock in front.
static func _body(m: VoxelModel) -> void:
	_fill(m, Vector3i(1, 0, 2), Vector3i(6, 2, 6), WOOD)
	for x in [1, 6]:
		for z in [2, 6]:
			for y in 3:
				_fill(m, Vector3i(x, y, z), Vector3i(x, y, z), GOLD_DARK if y == 1 else GOLD)
	_fill(m, Vector3i(3, 1, 6), Vector3i(4, 1, 6), GOLD)


## A bluebird looking east over the round, turning about the middle of the cell.
static func _bluebird(m: VoxelModel) -> void:
	var y := ROUND + 1
	_fill(m, Vector3i(1, y + 1, 3), Vector3i(1, y + 1, 4), BLUE_DARK)
	_fill(m, Vector3i(2, y, 3), Vector3i(2, y + 1, 4), BLUE_DARK)
	_fill(m, Vector3i(3, y, 3), Vector3i(3, y + 3, 4), BLUE)
	_fill(m, Vector3i(4, y, 3), Vector3i(4, y + 1, 4), CREAM)
	_fill(m, Vector3i(4, y + 2, 3), Vector3i(4, y + 3, 4), BLUE)
	_fill(m, Vector3i(5, y + 2, 3), Vector3i(5, y + 2, 4), BEAK)
