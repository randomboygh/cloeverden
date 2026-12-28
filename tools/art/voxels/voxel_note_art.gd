extends RefCounted
## The voxel models of the players' notes (tools/notes, backlog 2о item 4): a written note
## lying rolled up and tied, a few blank sheets lying in a heap, and a note hung flat on a wall
## or a trunk; and of a collectible card (core): lying on its back, and the board it hangs as, whose picture the
## client paints on (CardModel). Drawn for tools/art/voxels/voxel_art.gd (drop, prop); not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const PAPER := Color(0.92, 0.88, 0.76)
const SHADE := Color(0.74, 0.69, 0.56)
const INK := Color(0.2, 0.18, 0.2)
const CORD := Color(0.72, 0.2, 0.18)
## A hung note's lower and right edges against its paper (the user's pick Б, 2026-12-22).
const EDGE := Color(0.62, 0.53, 0.43)
const CARD_BACK := Color(0.23, 0.2, 0.32)
const CARD_EDGE := Color(0.72, 0.62, 0.44)
const CARD_MARK := Color(0.86, 0.68, 0.36)


## A written note lying rolled up along x and tied in the middle with a red cord: 7 voxels long,
## 2 across and high (16 a world unit), the rolled ends a shade darker, centred on the origin.
static func note() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 4):
		for y in range(0, 2):
			for z in range(-1, 1):
				var c := PAPER * (0.9 if z == 0 or y == 0 else 1.0)
				if absi(x) == 3:
					c = SHADE * (1.05 if y == 1 else 0.95)
				if x == 0:
					c = CORD * (0.85 if z == 0 else 1.0)
				m.set_voxel(Vector3i(x, y, z), c)
	# The cord's knot on top and the sheet's free edge curling on the side.
	m.set_voxel(Vector3i(0, 2, -1), CORD * 0.9)
	m.set_voxel(Vector3i(1, 0, 1), PAPER * 0.86)
	m.set_voxel(Vector3i(2, 0, 1), PAPER * 0.86)
	return m


## Blank notes lying: two sheets one over the other a little askew, a stick of charcoal on top.
static func blank_note() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 3):
		for z in range(-2, 2):
			m.set_voxel(Vector3i(x, 0, z), PAPER * 0.88)
	for x in range(-2, 4):
		for z in range(-2, 3):
			m.set_voxel(Vector3i(x, 1, z), PAPER * (0.96 if (x + z) % 4 else 1.0))
	for x in range(-1, 3):
		m.set_voxel(Vector3i(x, 2, 1 - (x + 1) / 2), INK * 1.3)
	return m


## A note hung on a wall or a trunk: a sheet a voxel thick against the back (north) of its cell,
## five voxels wide and six high from the middle of the cell's height, its lower and right edges dark,
## lines of charcoal on it, a signature's stroke at the bottom right, its lower corner curling off, a red pin at its top.
static func note_hung() -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(2, 8):
		for x in range(2, 7):
			var c := PAPER * (0.95 if (x + y) % 3 == 0 else 1.0)
			# Its lower and right edges are darker: on the white bark of a birch the sheet stood out by its writing only.
			if y == 2 or x == 6:
				c = PAPER * EDGE
			m.set_voxel(Vector3i(x, y, 0), c)
	# The lines: thin grey strokes of charcoal with gaps, the signature's short stroke at the bottom right.
	for p: Vector2i in [Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(3, 5), Vector2i(5, 5),
			Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 3)]:
		m.set_voxel(Vector3i(p.x, p.y, 0), PAPER.lerp(INK, 0.55 if p.y > 3 else 0.7))
	# The corner curling off the wall, and the pin.
	m.set_voxel(Vector3i(6, 2, 1), SHADE)
	m.set_voxel(Vector3i(4, 7, 1), CORD)
	return m


## A collectible card lying on the ground, its back up: a dark sheet with a pale border and a mark in the middle.
static func card() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-2, 3):
		for z in range(-3, 4):
			var edge := absi(x) == 2 or absi(z) == 3
			m.set_voxel(Vector3i(x, 0, z), CARD_EDGE if edge else CARD_MARK if absi(x) + absi(z) < 2 else CARD_BACK)
	return m


## A collectible card hung on a wall: a blank board of two cells by three, a voxel thick.
static func card_hung() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 24:
		for x in 16:
			m.set_voxel(Vector3i(x, y, 0), CARD_EDGE if x == 0 or x == 15 or y == 0 or y == 23 else CARD_BACK)
	return m
