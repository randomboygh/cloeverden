extends RefCounted
## Voxel models of the traps for large beasts (backlog 2ав line 8): the cover laid over a pit, what is left of it once a
## beast fell through, and the big snare, set and sprung. Called by `VoxelArt.prop`; one cell is 8 voxels, the front to
## the south (z grows to the viewer), y up. Flat tones, lit from the west.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const STICK := Color(0.58, 0.43, 0.27)
const STICK_LIT := Color(0.7, 0.54, 0.35)
const STICK_DARK := Color(0.4, 0.28, 0.17)
const CORD := Color(0.78, 0.67, 0.45)
const CORD_DARK := Color(0.57, 0.45, 0.28)
const LEAF := [Color(0.42, 0.5, 0.2), Color(0.5, 0.58, 0.25), Color(0.34, 0.42, 0.17)]
const DRY := [Color(0.66, 0.5, 0.24), Color(0.55, 0.4, 0.19)]

## The shapes of the leaves strewn over a cover.
const SHAPES := [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)],
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
]

## The cells a side of the pit and of its cover.
const PIT := 3


static func prop(model: String):
	match model:
		"pit_cover":
			return pit_cover()
		"pit_cover_sprung":
			return pit_cover(true)
		"big_snare":
			return big_snare()
		"big_snare_sprung":
			return big_snare(true)
	return null


## A number 0 to 99 for voxel (x, z), always the same.
static func _at(x: int, z: int, salt := 0) -> int:
	return posmod((x * 73856093) ^ (z * 19349663) ^ (salt * 83492791), 9973) % 100


## The cover of a pit: long sticks laid across it both ways, ends resting on the rim, strewn with leaves in clumps so
## that it is nearly the ground's own colour, the sticks showing between. Its top is level with the ground. Broken, a hole
## gapes in the middle, stubs of the sticks round it.
static func pit_cover(broken := false) -> VoxelModel:
	var m := VoxelModel.new()
	var side := 8 * PIT
	var mid := (side - 1) * 0.5
	for z in side:
		for x in side:
			var off := Vector2(x - mid, z - mid).length()
			# How far in the stub of the stick on this line reaches, each its own.
			var along := z % 6 == 2 or z % 6 == 3 and _at(0, z / 6) < 40
			var across := x % 6 == 2
			if broken:
				var stub := 8.6 + (_at(x / 6 if across else 0, z / 6 if along else 0, 7) % 4) * 0.7
				var edge := 10.6 + (_at(x / 2, z / 2, 3) % 3) * 0.8
				if off < (stub if along or across else edge):
					continue
			if along:
				m.set_voxel(Vector3i(x, 6, z), STICK_LIT if _at(x / 5, z, 5) < 55 else STICK)
			if across:
				m.set_voxel(Vector3i(x, 6 if not along else 5, z), STICK if _at(x, z / 5, 6) < 60 else STICK_DARK)
			if not along and not across:
				# What closes the gaps under the leaves.
				m.set_voxel(Vector3i(x, 5, z), STICK_DARK * 0.8)
	# Leaves strewn over it, each a small shape of one tone, thinner along the sticks, which lie bare in places.
	for i in 130:
		var at := Vector2i(_at(i, 3, 11) * side / 100, _at(i, 5, 12) * side / 100)
		if _at(i, 7, 13) < 45 and (at.x % 6 == 2 or at.y % 6 == 2):
			continue
		var kind := _at(i, 9, 14)
		var tone: Color = DRY[kind % 2] if kind < 16 else LEAF[kind % 3]
		for off: Vector2i in SHAPES[i % SHAPES.size()]:
			var p := at + off
			if p.x < side and p.y < side and (m.voxels.has(Vector3i(p.x, 5, p.y)) or m.voxels.has(Vector3i(p.x, 6, p.y))):
				m.set_voxel(Vector3i(p.x, 7, p.y), tone)
	return m


## The big snare on two by two cells: a stout stake driven in at the back, a springy young stem bent over from it to the
## front, held down by a peg, and a wide noose of rope lying open on the ground under its tip. Sprung, the stem stands up
## again; the rope to the beast is drawn by the game from its top (SNARE_TIP).
static func big_snare(sprung := false) -> VoxelModel:
	var m := VoxelModel.new()
	# The stake, a cut top, rope wound round it.
	for y in 7:
		for x in [2, 3]:
			for z in [3, 4]:
				m.set_voxel(Vector3i(x, y, z), STICK_LIT if x == 2 else STICK_DARK)
	for x in [2, 3]:
		for z in [3, 4]:
			m.set_voxel(Vector3i(x, 7, z), Color(0.84, 0.68, 0.46))
			for y in [3, 4]:
				m.set_voxel(Vector3i(x, y, z), CORD if x == 2 else CORD_DARK)
	if sprung:
		for y in range(0, 15):
			var x := 4 + (1 if y > 9 else 0)
			m.set_voxel(Vector3i(x, y, 4), STICK if y % 5 != 4 else STICK_DARK)
			m.set_voxel(Vector3i(x + 1, y, 4), STICK_DARK if y < 10 else STICK)
		m.set_voxel(Vector3i(5, 14, 4), CORD)
		m.set_voxel(Vector3i(5, 13, 5), CORD)
		for p: Vector3i in [Vector3i(6, 12, 4), Vector3i(3, 10, 4), Vector3i(3, 11, 4)]:
			m.set_voxel(p, LEAF[1])
		return m
	# The stem bent over to the east in an arc.
	var arc: Array[Vector2i] = [Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(4, 5), Vector2i(4, 6),
			Vector2i(5, 7), Vector2i(5, 8), Vector2i(6, 9), Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 9), Vector2i(11, 8), Vector2i(12, 7)]
	for i in arc.size():
		m.set_voxel(Vector3i(arc[i].x, arc[i].y, 4), STICK if i % 5 != 4 else STICK_DARK)
	# Two leaves left on it.
	m.set_voxel(Vector3i(7, 11, 4), LEAF[1])
	m.set_voxel(Vector3i(8, 11, 4), LEAF[0])
	m.set_voxel(Vector3i(12, 8, 4), LEAF[1])
	# The rope from its tip down to the peg.
	for y in range(2, 7):
		m.set_voxel(Vector3i(12, y, 4), CORD if y % 2 == 0 else CORD_DARK)
	for y in 2:
		m.set_voxel(Vector3i(12, y, 4), STICK_DARK)
		m.set_voxel(Vector3i(13, y, 4), STICK)
	# The noose on the ground before it, a ring.
	for z in range(5, 15):
		for x in range(4, 15):
			var d := Vector2((x - 9.0) / 5.0, (z - 9.5) / 4.4).length()
			if d > 0.8 and d <= 1.06:
				m.set_voxel(Vector3i(x, 0, z), CORD if (x + z) % 3 != 0 else CORD_DARK)
	m.set_voxel(Vector3i(12, 0, 5), CORD)
	return m
