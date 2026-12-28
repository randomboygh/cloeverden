extends RefCounted
## The voxel model of the scarecrow (backlog 2г item 19, prop `scarecrow`): it keeps the crows off the ripe beds round
## it. Called by `VoxelArt.prop`; one cell is 8 voxels, 16 a world unit, the front to the south (z grows to the
## viewer). Two by two cells: the pole stands in the square's middle, the arms span it all. Kept apart from the straw
## dummy of the training things (a sack on a post, one cell): taller, a coloured patched shirt with its arms out
## wide, a wide straw hat.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.6, 0.44, 0.27)
const WOOD_DARK := Color(0.42, 0.3, 0.18)
const STRAW := Color(0.86, 0.74, 0.42)
const STRAW_LIGHT := Color(0.94, 0.84, 0.52)
const STRAW_DARK := Color(0.7, 0.57, 0.3)
const SHIRT := Color(0.34, 0.46, 0.62)
const SHIRT_DARK := Color(0.26, 0.35, 0.5)
const PATCH := Color(0.72, 0.3, 0.22)
const PATCH_2 := Color(0.78, 0.66, 0.36)
const STITCH := Color(0.2, 0.15, 0.12)
const SACK := Color(0.8, 0.7, 0.52)
const SACK_DARK := Color(0.66, 0.56, 0.4)
const BAND := Color(0.4, 0.26, 0.16)
const PUMPKIN := Color(0.88, 0.5, 0.16)
const PUMPKIN_DARK := Color(0.72, 0.38, 0.12)
const STALK := Color(0.36, 0.42, 0.2)

## The top of the pole and the level of the arms, in voxels.
const POLE_TOP := 25
const ARMS := 19


## A scarecrow on two by two cells, facing south: a pole with a crossbar, an old blue shirt with two patches hung on
## them, its sleeves out along the crossbar with straw sticking out of the cuffs and from under its hem; a head (a
## stuffed sack with a stitched face, or a pumpkin with `pumpkin`) under a wide straw hat with a red band.
static func scarecrow(pumpkin := false) -> VoxelModel:
	var m := VoxelModel.new()
	# A few stones round the foot of the pole, where it is dug in.
	for p: Vector3i in [Vector3i(6, 0, 6), Vector3i(9, 0, 7), Vector3i(7, 0, 9), Vector3i(9, 0, 9), Vector3i(6, 0, 8)]:
		m.set_voxel(p, Color(0.5, 0.49, 0.47))
	# The pole, two by two voxels in the square's middle.
	for y in range(0, POLE_TOP):
		for x in range(7, 9):
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), WOOD if (x + z + y / 3) % 2 == 0 else WOOD_DARK)
	# The crossbar the arms hang on, its ends showing past the cuffs.
	for x in range(0, 16):
		m.set_voxel(Vector3i(x, ARMS, 7), WOOD_DARK)
		m.set_voxel(Vector3i(x, ARMS, 8), WOOD)
	# The body of the shirt: from the hem (ragged) to the shoulders, round the pole.
	for y in range(11, ARMS + 2):
		for x in range(5, 11):
			for z in range(6, 10):
				var edge := x == 5 or x == 10 or z == 6 or z == 9
				if not edge:
					continue
				# A ragged hem: some voxels of the lowest row left out.
				if y == 11 and (x * 3 + z) % 4 == 0:
					continue
				m.set_voxel(Vector3i(x, y, z), _shirt(x, y, z))
	# The shoulders closed over.
	for x in range(5, 11):
		for z in range(6, 10):
			m.set_voxel(Vector3i(x, ARMS + 2, z), _shirt(x, ARMS + 2, z))
	# Buttons down the front.
	for y in [13, 15, 17]:
		m.set_voxel(Vector3i(7, y, 9), STITCH)
	# The patches: a red one on the belly (stitched round), a yellow one on the left shoulder.
	for x in range(8, 10):
		for y in range(12, 15):
			m.set_voxel(Vector3i(x, y, 9), PATCH if x != 9 or y != 14 else STITCH)
	for x in range(2, 4):
		for y in range(ARMS, ARMS + 2):
			m.set_voxel(Vector3i(x, y, 8), PATCH_2)
	# The sleeves out along the crossbar, a voxel round it, drooping a little at the ends.
	for x in range(0, 16):
		if x >= 5 and x <= 10:
			continue
		var droop := 1 if x <= 1 or x >= 14 else 0
		for y in range(ARMS - droop, ARMS + 2 - droop):
			for z in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), _shirt(x, y, z))
	# Straw out of the cuffs, hanging.
	for e: int in [0, 15]:
		for y in range(ARMS - 5, ARMS - 1):
			m.set_voxel(Vector3i(e, y, 7), STRAW if y % 2 == 0 else STRAW_LIGHT)
			m.set_voxel(Vector3i(e, y, 8), STRAW_DARK if y == ARMS - 5 else STRAW)
		m.set_voxel(Vector3i(e + (1 if e == 0 else -1), ARMS - 3, 8), STRAW_LIGHT)
	# Straw from under the hem.
	for p: Vector3i in [Vector3i(6, 10, 9), Vector3i(7, 9, 9), Vector3i(9, 10, 9), Vector3i(10, 9, 8), Vector3i(5, 10, 7),
			Vector3i(8, 10, 6), Vector3i(6, 9, 9)]:
		m.set_voxel(p, STRAW if p.y == 10 else STRAW_DARK)
	# The neck: straw bound round the pole's top.
	for x in range(6, 10):
		for z in range(6, 10):
			m.set_voxel(Vector3i(x, ARMS + 3, z), STRAW_DARK)
	# The head, round, from ARMS + 4.
	var mid := Vector3(7.5, ARMS + 6.5, 7.5)
	for x in range(4, 12):
		for y in range(ARMS + 4, ARMS + 10):
			for z in range(4, 12):
				var d := Vector3((x - mid.x), (y - mid.y) * 1.15, z - mid.z).length()
				if d > 3.4:
					continue
				var c: Color
				if pumpkin:
					c = PUMPKIN_DARK if x % 3 == 1 else PUMPKIN
				else:
					c = SACK if (x + y * 2 + z) % 5 != 0 else SACK_DARK
				m.set_voxel(Vector3i(x, y, z), c)
	# The face on the front.
	var face := 10
	if pumpkin:
		# Cut eyes and a toothed grin, dark.
		for p: Vector3i in [Vector3i(5, ARMS + 7, face), Vector3i(6, ARMS + 7, face), Vector3i(9, ARMS + 7, face),
				Vector3i(10, ARMS + 7, face), Vector3i(5, ARMS + 5, face), Vector3i(7, ARMS + 5, face),
				Vector3i(8, ARMS + 5, face), Vector3i(10, ARMS + 5, face), Vector3i(6, ARMS + 5, face)]:
			m.set_voxel(p, STITCH)
	else:
		# Stitched cross eyes and a wide sewn smile.
		for p: Vector3i in [Vector3i(5, ARMS + 7, face), Vector3i(10, ARMS + 7, face), Vector3i(6, ARMS + 5, face),
				Vector3i(7, ARMS + 5, face), Vector3i(8, ARMS + 5, face), Vector3i(9, ARMS + 5, face),
				Vector3i(5, ARMS + 6, face), Vector3i(10, ARMS + 6, face)]:
			m.set_voxel(p, STITCH)
		m.set_voxel(Vector3i(6, ARMS + 8, face), STITCH)
		m.set_voxel(Vector3i(9, ARMS + 8, face), STITCH)
	# The hat of a sack head: a straw brim a little over the head's top, set back so the face shows, a crown with a band.
	var brim := ARMS + 9
	for x in (range(2, 14) if not pumpkin else range(0)):
		for z in range(0, 12):
			var d := Vector2(x - 7.5, z - 6.0).length()
			var y := brim
			if d <= 3.9:
				m.set_voxel(Vector3i(x, y, z), STRAW_DARK if d > 3.2 else (STRAW if (x + z) % 3 != 0 else STRAW_LIGHT))
			if d <= 2.4:
				m.set_voxel(Vector3i(x, y + 1, z), BAND if x <= 5 or x >= 10 else STRAW)
				m.set_voxel(Vector3i(x, y + 2, z), STRAW if (x * z) % 4 != 0 else STRAW_LIGHT)
	# A pumpkin wears no hat: its stalk and a leaf on top.
	if pumpkin:
		m.set_voxel(Vector3i(7, ARMS + 10, 7), STALK)
		m.set_voxel(Vector3i(7, ARMS + 11, 7), STALK)
		m.set_voxel(Vector3i(8, ARMS + 10, 8), STALK * 1.2)
		m.set_voxel(Vector3i(9, ARMS + 10, 8), STALK * 1.2)
	return m


## The colour of the shirt at a voxel: blue cloth with a darker weave, the sleeves' undersides darker.
static func _shirt(x: int, y: int, z: int) -> Color:
	return SHIRT_DARK if (x * 5 + y * 3 + z) % 6 == 0 or z == 5 else SHIRT
