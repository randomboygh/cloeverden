extends RefCounted
## The voxel models of the message bottle (resources/bottle, backlog 2г item 29): the bottle a
## storm washes up, lying on the sand, and the traveller's little chest dug up where the map
## shows. Drawn for tools/art/voxels/voxel_art.gd (drop, prop); not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Green bottle glass, the cork and the note's paper seen through the glass.
const GLASS := Color(0.4, 0.64, 0.5)
const CORK := Color(0.66, 0.48, 0.3)
const PAPER := Color(0.88, 0.84, 0.7)


## A bottle lying on its side along x, its neck and cork to the east (+x), a rolled note
## inside showing pale through the glass on top: 9 voxels long, 3 across (16 a world unit).
static func message_bottle(note := true) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-4, 2):
		for y in range(0, 3):
			for z in range(-1, 2):
				# Rounded: the corners of the square cross-section are left out.
				if (y == 0 or y == 2) and z != 0 and (x == -4 or x == 1):
					continue
				var c := GLASS * (0.82 if y == 0 or z == 1 else 1.0)
				if y == 2 and z == -1:
					c = GLASS.lerp(Color.WHITE, 0.3)
				if note and y == 2 and z == 0 and x > -4 and x < 1:
					c = GLASS.lerp(PAPER, 0.75)
				m.set_voxel(Vector3i(x, y, z), c)
	# The shoulder and the neck, then the cork.
	for x in range(2, 4):
		m.set_voxel(Vector3i(x, 1, 0), GLASS * 1.08)
	m.set_voxel(Vector3i(2, 2, 0), GLASS * 0.95)
	m.set_voxel(Vector3i(4, 1, 0), CORK)
	return m


## The traveller's little chest (prop treasure_box, on two by two cells, the front to the
## south): dark old wood, a rounded lid, iron on the corners and a brass lock on the front;
## half the chest's size; a player's own (cache_box) of new light planks (`wood`, `seam`). The same model lies on the ground where it was dug up.
static func treasure_box(wood := Color(0.42, 0.27, 0.16), seam := Color(0.26, 0.16, 0.09)) -> VoxelModel:
	var m := VoxelModel.new()
	var iron := Color(0.3, 0.3, 0.33)
	var brass := Color(0.88, 0.7, 0.3)
	var x0 := 3
	var x1 := 12
	var z0 := 4
	var z1 := 11
	for y in range(0, 4):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if x > x0 and x < x1 and z > z0 and z < z1 and y > 0:
					continue
				var c := wood * (0.94 + 0.06 * float((x * 7 + y * 5 + z * 3) % 3))
				if y == 2:
					c = seam
				m.set_voxel(Vector3i(x, y, z), c)
	# The lid: a low half round over the box.
	for z in range(z0, z1 + 1):
		var t := (z - (z0 + z1) * 0.5) / ((z1 - z0) * 0.5 + 0.5)
		var top := 4 + int(round(1.6 * sqrt(maxf(0.0, 1.0 - t * t))))
		for y in range(4, top + 1):
			for x in range(x0, x1 + 1):
				if not (x == x0 or x == x1 or y == top or z == z0 or z == z1):
					continue
				m.set_voxel(Vector3i(x, y, z), wood * (1.1 if (z + y) % 2 == 0 else 1.0))
	# Iron down the four corners and across the lid's ends.
	for y in range(0, 6):
		for c in [Vector3i(x0, y, z0), Vector3i(x1, y, z0), Vector3i(x0, y, z1), Vector3i(x1, y, z1)]:
			if m.voxels.has(c):
				m.set_voxel(c, iron)
	# Two iron bands over the lid.
	for x in [x0 + 2, x1 - 2]:
		for z in range(z0, z1 + 1):
			var t := (z - (z0 + z1) * 0.5) / ((z1 - z0) * 0.5 + 0.5)
			var top := 4 + int(round(1.6 * sqrt(maxf(0.0, 1.0 - t * t))))
			m.set_voxel(Vector3i(x, top, z), iron)
	# The brass lock in the middle of the front, under the lid's edge.
	for x in [7, 8]:
		m.set_voxel(Vector3i(x, 3, z1), brass)
		m.set_voxel(Vector3i(x, 4, z1), brass * 0.85)
	m.set_voxel(Vector3i(7, 2, z1), brass * 0.7)
	return m
