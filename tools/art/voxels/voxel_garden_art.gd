extends RefCounted
## Voxel models of the garden decor by a house (backlog 2г item 4): the wind chime (prop `chime`) and the sundial
## (prop `sundial`), with the parts Props moves apart from them: the chime's hanging tubes (`chime_swing`, swung
## by the wind) and the sundial's shadow (`sundial_shadow`, turned with the sun). Called by `VoxelArt.prop` and
## `VoxelArt.drop`; one cell is 8 voxels, the north at z 0 (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.6, 0.44, 0.27)
const WOOD_DARK := Color(0.4, 0.28, 0.16)
const CORD := Color(0.36, 0.3, 0.24)
const COPPER := Color(0.82, 0.52, 0.3)
const COPPER_LIGHT := Color(0.95, 0.7, 0.45)
const COPPER_DARK := Color(0.6, 0.35, 0.2)
const STONE := Color(0.58, 0.57, 0.55)
const STONE_DARK := Color(0.5, 0.5, 0.5)
const PLATE := Color(0.64, 0.61, 0.54)
const MARK := Color(0.62, 0.38, 0.2)
const SHADOW := Color(0.22, 0.22, 0.27)

## Where the chime's tubes hang from, in the post's voxels (the hook under the arm's end): Props turns
## `chime_swing` about this point; the part's top is at its own height CHIME_DROP.
const CHIME_HOOK := Vector3(5.0, 24.0, 4.0)
const CHIME_DROP := 17
## The sundial's middle, where its shadow starts (on the plate, at the gnomon's foot, between its two voxels).
const DIAL_MIDDLE := Vector3(8.0, 9.0, 8.0)
## The hours the plate is marked at (the time of the sun, Clock.sun_time: 6 the sunrise, 18 the sunset), and
## how the sky lays the sun's way (Sky: azimuth (sun_time - 0.5) * 180 - 25 degrees, 0 to the south).
const DIAL_HOURS := [6, 8, 10, 12, 14, 16, 18]
const SUN_AZIMUTH_SHIFT := -25.0


## A wind chime on one cell: a post of planks on a cross foot at the west side with an arm out east at the top,
## braced; the tubes hang from a hook under the arm's end (chime_swing, drawn apart).
static func chime() -> VoxelModel:
	var m := VoxelModel.new()
	for i in range(0, 5):
		if i != 1 and i != 2:
			m.set_voxel(Vector3i(i, 0, 4), WOOD_DARK)
		m.set_voxel(Vector3i(1, 0, 2 + i), WOOD_DARK)
	for y in range(0, 26):
		for x in range(1, 3):
			for z in range(3, 5):
				m.set_voxel(Vector3i(x, y, z), WOOD if (x + z + y / 5) % 2 == 0 else WOOD * 0.9)
	# The arm over the post's top, out to the east, and a brace under it.
	for x in range(1, 8):
		m.set_voxel(Vector3i(x, 25, 4), WOOD_DARK)
		m.set_voxel(Vector3i(x, 25, 3), WOOD_DARK * 1.1)
	for p: Vector3i in [Vector3i(3, 23, 4), Vector3i(4, 24, 4)]:
		m.set_voxel(p, WOOD_DARK)
	# The hook the cord is tied to.
	m.set_voxel(Vector3i(5, 24, 4), CORD)
	return m


## The hanging part of a wind chime, its top (the cord at the hook) at y CHIME_DROP over its middle: a cord to a
## wooden bar lying east-west, four copper tubes of different lengths under it on short cords, a voxel apart, a
## wooden clapper among them on the middle cord and a small sail at its end that the wind catches.
static func chime_swing() -> VoxelModel:
	var m := VoxelModel.new()
	var top := CHIME_DROP
	for y in range(top - 2, top):
		m.set_voxel(Vector3i(0, y, 0), CORD)
	for x in range(-4, 5):
		m.set_voxel(Vector3i(x, top - 3, 0), WOOD if absi(x) < 4 else WOOD_DARK)
	var tubes := [[-4, 8], [-2, 6], [2, 7], [4, 5]]
	for t: Array in tubes:
		var x: int = t[0]
		m.set_voxel(Vector3i(x, top - 4, 0), CORD)
		for k in t[1]:
			var c := COPPER_LIGHT if k == 0 or (k == 1 and x > 0) else (COPPER if k < t[1] - 1 else COPPER_DARK)
			m.set_voxel(Vector3i(x, top - 5 - k, 0), c)
	# The clapper on the middle cord, and the sail at its end.
	for y in range(top - 8, top - 3):
		m.set_voxel(Vector3i(0, y, 0), CORD)
	for x in range(-1, 2):
		m.set_voxel(Vector3i(x, top - 9, 0), WOOD_DARK)
	for y in range(4, top - 9):
		m.set_voxel(Vector3i(0, y, 0), CORD)
	for y in range(0, 4):
		for x in range(-1, 2):
			m.set_voxel(Vector3i(x, y, 0), WOOD if (y + x) % 2 else WOOD * 0.88)
	return m


## A sundial on 2x2 cells: a stone step, a column with a capital, a round pale plate with copper hour marks round its
## north half (where the shadow goes from sunrise to sunset, as the sky lays the sun's way: DIAL_HOURS), noon
## longer, and a copper gnomon on the north-south line rising to the north. It is never turned (Props), so the
## gnomon stays to the north.
static func sundial() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(1, 15):
		for z in range(1, 15):
			if absi(2 * x - 15) + absi(2 * z - 15) < 24:
				m.set_voxel(Vector3i(x, 0, z), STONE_DARK if (x + z) % 3 else STONE_DARK * 0.92)
	for y in range(1, 8):
		var r := 3 if y < 2 or y > 6 else 2
		for x in range(8 - r, 8 + r):
			for z in range(8 - r, 8 + r):
				m.set_voxel(Vector3i(x, y, z), STONE if (x + z + y) % 2 == 0 else STONE * 0.93)
	# The plate, round, fourteen across.
	for x in range(0, 16):
		for z in range(0, 16):
			if _on_plate(x, z):
				m.set_voxel(Vector3i(x, 8, z), PLATE if (x * 3 + z) % 7 else PLATE * 0.95)
	# The marks: a tick where the shadow points at each hour, on the plate's rim; noon's is longer.
	for h: int in DIAL_HOURS:
		var d := shadow_way(h / 24.0)
		for r: float in ([6.2, 5.2, 4.2] if h == 12 else [6.2, 5.2]):
			var p := Vector3i(floori(DIAL_MIDDLE.x + d.x * r), 8, floori(DIAL_MIDDLE.z + d.y * r))
			if _on_plate(p.x, p.z):
				m.set_voxel(p, MARK)
	# The gnomon: a copper fin on the north-south line from the middle to near the north rim, rising to the north.
	for z in range(3, 8):
		for y in range(9, 9 + (8 - z)):
			for x in range(7, 9):
				m.set_voxel(Vector3i(x, y, z), (COPPER if y < 11 else COPPER_LIGHT) * (1.0 if x == 8 else 0.85))
	return m


## The sundial's shadow: a dark strip two voxels wide from the origin along +x (Props turns it to where the shadow
## falls and stretches it as the sun goes down).
static func sundial_shadow() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(0, 6):
		for z in range(-1, 1):
			m.set_voxel(Vector3i(x, 0, z), SHADOW)
	return m


## Where on the ground a shadow falls at sun time `sun` (0..1) as the sky lays the sun's way: x east, y south.
static func shadow_way(sun: float) -> Vector2:
	var az := deg_to_rad((sun - 0.5) * 180.0 + SUN_AZIMUTH_SHIFT)
	# To the sun (Sky._aim_sun): (-sin az, cos az); the shadow away from it.
	return Vector2(sin(az), -cos(az))


static func _on_plate(x: int, z: int) -> bool:
	return Vector2(x + 0.5 - DIAL_MIDDLE.x, z + 0.5 - DIAL_MIDDLE.z).length() <= 7.2


## The wood and the brass knob of a banner's pole.
const POLE := Color(0.52, 0.36, 0.22)
const POLE_DARK := Color(0.38, 0.26, 0.15)
const KNOB := Color(0.86, 0.68, 0.3)
const KNOB_DARK := Color(0.62, 0.46, 0.2)
## The top voxels of the banners' poles (their items' `banner_hoist` in the game hold the cloth one over them).
const BANNER_TOP := 29
const BANNER_LARGE_TOP := 37


## A team's banner on one cell (backlog 2г item 26): a pole of two by two voxels in the cell's middle up to voxel
## `top`, a brass knob on top, and a heap of stones at its foot; the cloth is drawn apart in the game (BannerModel),
## hung from the pole's top on the side the wind blows to.
static func banner(top := BANNER_TOP) -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(0, top + 1):
		for x in range(3, 5):
			for z in range(3, 5):
				m.set_voxel(Vector3i(x, y, z), POLE if (x + z + y / 4) % 2 == 0 else POLE_DARK)
	for x in range(3, 5):
		for z in range(3, 5):
			m.set_voxel(Vector3i(x, top + 1, z), KNOB)
			m.set_voxel(Vector3i(x, top + 2, z), KNOB)
	for p: Vector3i in [Vector3i(2, 1, 3), Vector3i(2, 1, 4), Vector3i(5, 1, 3), Vector3i(5, 1, 4),
			Vector3i(3, 1, 2), Vector3i(4, 1, 2), Vector3i(3, 1, 5), Vector3i(4, 1, 5)]:
		m.set_voxel(p + Vector3i(0, top, 0), KNOB_DARK)
	# The stones heaped round its foot.
	for p: Vector3i in [Vector3i(1, 0, 3), Vector3i(2, 0, 2), Vector3i(2, 0, 4), Vector3i(2, 0, 5), Vector3i(3, 0, 1),
			Vector3i(4, 0, 1), Vector3i(5, 0, 2), Vector3i(6, 0, 3), Vector3i(6, 0, 4), Vector3i(5, 0, 5),
			Vector3i(3, 0, 6), Vector3i(4, 0, 6), Vector3i(5, 0, 6), Vector3i(1, 0, 5), Vector3i(2, 1, 3),
			Vector3i(5, 1, 4), Vector3i(4, 1, 5), Vector3i(3, 1, 2)]:
		if not m.voxels.has(p):
			m.set_voxel(p, STONE if (p.x + p.z) % 2 == 0 else STONE_DARK)
	return m


## A small flag on a wall (a `wall` banner): an iron plate on the wall (north, z 0) with a rod of wood out of it,
## slanting up to the south; the cloth hangs from a brass knob at the rod's end (item `banner_hoist`).
static func wall_flag() -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(15, 20):
		for x in range(3, 5):
			m.set_voxel(Vector3i(x, y, 0), STONE_DARK)
	for i in 7:
		var p := Vector3i(3, 17 + (i + 1) / 2, 1 + i)
		m.set_voxel(p, POLE if i % 2 == 0 else POLE_DARK)
		m.set_voxel(p + Vector3i(1, 0, 0), POLE_DARK if i % 2 == 0 else POLE)
	for x in range(3, 5):
		m.set_voxel(Vector3i(x, 21, 7), KNOB)
		m.set_voxel(Vector3i(x, 22, 7), KNOB)
	return m
