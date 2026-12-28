extends RefCounted
## Voxel models of the seasonal crafts (backlog 2г item 6): the carved pumpkin lantern of autumn and the floating
## lantern of summer (lights, drawn centred like a drop, the ground at y 0; their glowing voxels shine by
## themselves, VoxelModel.glowing), the spruce wreath and the spruce garland of winter (hung on a wall: one cell is
## 8 voxels, the wall to the north at z 0, z grows to the viewer). Called by `VoxelArt.prop` and `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const RIND := Color(0.86, 0.47, 0.16)
const RIND_DARK := Color(0.66, 0.32, 0.12)
const RIND_LIGHT := Color(0.95, 0.6, 0.24)
const STEM := Color(0.36, 0.42, 0.2)
## The candlelight through a carved face or a cloth: bright at the middle, deeper at its edges.
const GLOW := Color(1.0, 0.84, 0.4)
const GLOW_DEEP := Color(0.98, 0.6, 0.18)
## The dark inside of a carved pumpkin whose candle has burned down.
const HOLLOW := Color(0.22, 0.12, 0.07)
const BARK := Color(0.52, 0.42, 0.32)
const BARK_LIGHT := Color(0.86, 0.82, 0.72)
const STICK := Color(0.42, 0.3, 0.18)
const CLOTH := Color(1.0, 0.88, 0.6)
const CLOTH_EDGE := Color(0.96, 0.72, 0.36)
const SPRUCE := Color(0.16, 0.34, 0.22)
const SPRUCE_LIGHT := Color(0.24, 0.45, 0.28)
const SPRUCE_DARK := Color(0.11, 0.25, 0.17)
const CONE := Color(0.5, 0.32, 0.18)
const CONE_DARK := Color(0.36, 0.22, 0.12)
const ROWAN := Color(0.86, 0.22, 0.12)
const ROWAN_DARK := Color(0.64, 0.14, 0.1)
const CORD := Color(0.74, 0.62, 0.42)


## A pumpkin with a face carved in its front (south, +z), a candle burning inside: a ribbed round body nine
## voxels across and six high, a short stem on its cut lid; the eyes, the nose and the toothy mouth glow;
## `lit` false: burned down, the face dark holes.
static func pumpkin_lantern(lit := true) -> VoxelModel:
	var m := VoxelModel.new()
	var face := {}
	# Eyes (triangles), a nose and a mouth with two teeth, on the front, as [x, y] (x -4..4, y 0..5).
	for p: Vector2i in [Vector2i(-3, 4), Vector2i(-2, 4), Vector2i(-2, 3), Vector2i(2, 4), Vector2i(3, 4),
			Vector2i(2, 3), Vector2i(0, 3), Vector2i(-3, 2), Vector2i(-2, 1), Vector2i(-1, 1), Vector2i(0, 2),
			Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 2), Vector2i(0, 1)]:
		face[p] = true
	for y in range(0, 6):
		var r := 4.6 if y > 0 and y < 5 else 3.7
		for z in range(-4, 5):
			for x in range(-4, 5):
				# A little flattened front to back, as a pumpkin sits.
				var d := Vector2(x, z * 1.08).length()
				if d > r:
					continue
				if y > 0 and y < 5 and d < r - 1.3:
					continue
				if z >= 3 and face.has(Vector2i(x, y)):
					if lit:
						m.set_voxel(Vector3i(x, y, z), GLOW if absi(x) < 3 and y > 1 else GLOW_DEEP, false, true)
					else:
						m.set_voxel(Vector3i(x, y, z), HOLLOW)
					continue
				# Ribs: darker grooves round the body, lighter on its upper half.
				var angle := atan2(float(z), float(x))
				var rib := posmod(int(round(angle / (TAU / 10.0))), 2) == 0 and d > 1.5
				var c := RIND_DARK if rib else RIND
				if y >= 4 and not rib:
					c = RIND_LIGHT
				if y == 0:
					c = RIND_DARK
				m.set_voxel(Vector3i(x, y, z), c)
	# The lid's cut ring and the stem.
	for p: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0),
			Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
		m.set_voxel(Vector3i(p.x, 5, p.y), RIND_DARK * 0.85)
	m.set_voxel(Vector3i(0, 6, 0), STEM)
	m.set_voxel(Vector3i(0, 7, 0), STEM * 0.85)
	m.set_voxel(Vector3i(1, 7, 0), STEM * 0.75)
	return m


## A floating lantern: a little raft of birch bark six voxels square, four sticks at its corners holding a square
## of thin cloth round a candle, open at the top; the cloth glows with the flame inside.
static func floating_lantern() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-3, 3):
		for x in range(-3, 3):
			var edge := x == -3 or x == 2 or z == -3 or z == 2
			m.set_voxel(Vector3i(x, 0, z), BARK if edge else BARK_LIGHT * (0.92 if (x + z) % 2 == 0 else 1.0))
	for y in range(1, 6):
		for z in range(-2, 2):
			for x in range(-2, 2):
				var corner := (x == -2 or x == 1) and (z == -2 or z == 1)
				if corner:
					m.set_voxel(Vector3i(x, y, z), STICK)
					continue
				var side := x == -2 or x == 1 or z == -2 or z == 1
				if not side:
					continue
				var c := CLOTH if y >= 2 and y <= 4 else CLOTH_EDGE
				m.set_voxel(Vector3i(x, y, z), c, false, true)
	# The candle low inside, seen from over the top.
	m.set_voxel(Vector3i(-1, 1, -1), Color(0.94, 0.88, 0.66))
	m.set_voxel(Vector3i(0, 1, 0), Color(0.94, 0.88, 0.66))
	m.set_voxel(Vector3i(-1, 2, 0), GLOW, false, true)
	m.set_voxel(Vector3i(0, 6, 0), STICK)
	m.set_voxel(Vector3i(-1, 6, -1), STICK)
	return m


## A spruce wreath for a wall: a thick ring of spruce twigs eight voxels across at the height of the eyes, with
## cones and bunches of rowan berries round it and a cord loop on top.
static func spruce_wreath() -> VoxelModel:
	var m := VoxelModel.new()
	var mid := Vector2(4.0, 10.5)
	for y in range(6, 16):
		for x in range(0, 8):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(mid)
			if d > 4.1 or d < 1.7:
				continue
			var c := SPRUCE
			if (x * 5 + y * 3) % 7 == 0:
				c = SPRUCE_LIGHT
			elif (x + y * 2) % 5 == 0:
				c = SPRUCE_DARK
			m.set_voxel(Vector3i(x, y, 1), c)
			# Twigs stick out in front here and there, thicker in the middle of the ring.
			if d > 2.4 and d < 3.6 and (x * 3 + y) % 4 != 0:
				m.set_voxel(Vector3i(x, y, 2), c * 1.08)
	# Cones (two voxels, hanging) and rowan bunches on the front.
	for p: Vector2i in [Vector2i(1, 11), Vector2i(6, 9), Vector2i(4, 7)]:
		m.set_voxel(Vector3i(p.x, p.y, 3), CONE)
		m.set_voxel(Vector3i(p.x, p.y - 1, 3), CONE_DARK)
	for p: Vector2i in [Vector2i(2, 13), Vector2i(3, 14), Vector2i(6, 12), Vector2i(5, 13), Vector2i(1, 8),
			Vector2i(2, 7), Vector2i(6, 7)]:
		m.set_voxel(Vector3i(p.x, p.y, 3), ROWAN if (p.x + p.y) % 2 == 0 else ROWAN_DARK)
	m.set_voxel(Vector3i(3, 15, 1), CORD)
	m.set_voxel(Vector3i(4, 15, 1), CORD)
	return m


## A spruce garland along a wall two cells wide: twigs bound on a cord in two swags hung from three ties under the
## ceiling's height, with cones at the ties and rowan berries along it; its ends hang down a little.
static func spruce_garland() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(0, 16):
		# Two swags, each from tie to tie (x 0, 8, 15), sagging three voxels in its middle.
		var t := fmod(x, 8.0) / 8.0 if x < 15 else 1.0
		var sag := int(round(sin(t * PI) * 3.0))
		var y := 14 - sag
		for dy in range(-1, 1):
			var c := SPRUCE if (x + dy) % 3 != 0 else SPRUCE_LIGHT
			if (x * 2 + dy) % 5 == 0:
				c = SPRUCE_DARK
			m.set_voxel(Vector3i(x, y + dy, 1), c)
		if x % 2 == 0:
			m.set_voxel(Vector3i(x, y, 2), SPRUCE * 1.08)
		if x % 4 == 2:
			m.set_voxel(Vector3i(x, y - 1, 2), ROWAN if x % 8 == 2 else ROWAN_DARK)
		if x % 4 == 0 and sag > 0:
			m.set_voxel(Vector3i(x, y - 2, 1), SPRUCE_DARK)
	# The ties: a cord knot, a cone hanging under it, and at the two ends a twig hanging down.
	for x: int in [0, 8, 15]:
		m.set_voxel(Vector3i(x, 15, 1), CORD)
		m.set_voxel(Vector3i(x, 12, 2), CONE)
		m.set_voxel(Vector3i(x, 11, 2), CONE_DARK)
	for x: int in [0, 15]:
		for y in range(9, 12):
			m.set_voxel(Vector3i(x, y, 1), SPRUCE_DARK if y % 2 == 0 else SPRUCE)
	return m
