extends RefCounted
## Voxel models of what the jungle gives (backlog 2х item 3) and of what is made of it: a cocoa pod and its beans, hot
## cocoa and chocolate, rubber and the cup it drips into, a ball, a feather bed stuffed with the fluff of a ceiba's pods,
## mahogany, its furniture and a dugout canoe, the seeds of the jungle's trees. Called by `VoxelArt.prop` and
## `VoxelArt.drop`; one cell is 8 voxels, the front to the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## Polished mahogany: its body, its lit side and its shade.
const WOOD := Color(0.4, 0.17, 0.11)
const WOOD_LIGHT := Color(0.55, 0.27, 0.17)
const WOOD_DARK := Color(0.25, 0.1, 0.07)
const BRASS := Color(0.9, 0.7, 0.3)
const LINEN := Color(0.93, 0.89, 0.79)
const LINEN_DARK := Color(0.78, 0.72, 0.6)
const RED := Color(0.72, 0.24, 0.2)
const BLUE := Color(0.27, 0.42, 0.58)
const GREEN := Color(0.3, 0.5, 0.36)
const YELLOW := Color(0.9, 0.68, 0.28)
const CHOCOLATE := Color(0.29, 0.16, 0.1)
## The shell of a coconut, the hevea's sap, its bark freshly cut.
const SHELL := Color(0.42, 0.27, 0.17)
const SAP := Color(0.98, 0.97, 0.92)
const CUT := Color(0.9, 0.74, 0.5)
const POD := Color(0.88, 0.5, 0.16)


## The model of a thing of prop `kind` set down; `model`: the cup on its trunk with so much in it (`fill_models`).
static func prop(kind: String, model := "") -> VoxelModel:
	match kind:
		"latex_cup":
			return cup_on_trunk(model.get_slice("hung_", 1).to_int() if model.contains("hung_") else 0)
		"rubber_ball":
			return ball()
		"rocking_chair":
			return rocking_chair()
		"canopy_bed":
			return canopy_bed()
		"tall_clock":
			return tall_clock()
		"feather_bed":
			return feather_bed()
	return null


static func drop(kind: String) -> VoxelModel:
	match kind:
		"canoe":
			return canoe()
		"tall_clock_swing":
			return pendulum()
		"rubber_ball":
			return ball(4)
		"latex_cup":
			return half_shell(false)
		"latex":
			return half_shell(true)
		"hevea_seed":
			return hevea_seed()
		"mahogany_seed":
			return mahogany_seed()
		"mahogany_planks":
			return red_planks()
		"cocoa_pod":
			return cocoa_pod()
		"cocoa_beans":
			return cocoa_beans()
		"hot_cocoa":
			return hot_cocoa()
		"milk_cocoa":
			return hot_cocoa(Color(0.66, 0.45, 0.29))
		"chocolate":
			return chocolate()
		"rubber":
			return rubber()
	return null


## Fills a box [a, b) with colour `c`, its top a little lighter.
static func _box(m: VoxelModel, a: Vector3i, b: Vector3i, c: Color, top := 1.12) -> void:
	for y in range(a.y, b.y):
		for z in range(a.z, b.z):
			for x in range(a.x, b.x):
				m.set_voxel(Vector3i(x, y, z), c * (top if y == b.y - 1 else 1.0))


## A rocking chair on one cell: a seat with a cushion on four legs, its rockers curved up at both ends, arms, and a back of
## slats that leans away.
static func rocking_chair() -> VoxelModel:
	var m := VoxelModel.new()
	for x: int in [1, 6]:
		for z in 8:
			m.set_voxel(Vector3i(x, 1 if z == 0 or z == 7 else 0, z), WOOD_DARK if z % 7 else WOOD)
		for z: int in [2, 5]:
			for y in range(1, 4):
				m.set_voxel(Vector3i(x, y, z), WOOD)
		# The arm and its post.
		for y in range(5, 7):
			m.set_voxel(Vector3i(x, y, 6), WOOD)
		for z in range(2, 7):
			m.set_voxel(Vector3i(x, 7, z), WOOD_LIGHT)
		# The back's post, leaning.
		for y in range(5, 13):
			m.set_voxel(Vector3i(x, y, 2 if y < 7 else (1 if y < 11 else 0)), WOOD)
	_box(m, Vector3i(1, 4, 2), Vector3i(7, 5, 7), WOOD, 1.0)
	for x in range(1, 7):
		m.set_voxel(Vector3i(x, 4, 6), WOOD_LIGHT)
	for z in range(3, 6):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 5, z), LINEN if (x + z) % 2 else RED)
	for x in range(2, 6):
		for y in range(6, 11):
			if x == 2 or x == 5 or y == 6 or y == 10:
				m.set_voxel(Vector3i(x, y, 2 if y < 7 else 1), WOOD_LIGHT if y == 10 else WOOD)
			else:
				m.set_voxel(Vector3i(x, y, 1), WOOD_DARK)
		for y in range(11, 13):
			m.set_voxel(Vector3i(x, y, 0), WOOD_LIGHT if y == 12 else WOOD)
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 13, 0), WOOD_LIGHT)
	return m


## A canopy bed on two by two cells, its head to the west: four posts with brass tips carry a frame hung with a scalloped
## cloth, curtains tied back at the posts; a thick feather bed, two pillows, a blanket turned down. Open at the top, so
## that the one asleep is seen.
static func canopy_bed() -> VoxelModel:
	var m := VoxelModel.new()
	const HIGH := 17
	for z in range(1, 15):
		for x in 16:
			var edge := x == 0 or x == 15 or z == 1 or z == 14
			if edge:
				m.set_voxel(Vector3i(x, 1, z), WOOD)
				m.set_voxel(Vector3i(x, 2, z), WOOD_LIGHT)
			else:
				m.set_voxel(Vector3i(x, 1, z), WOOD_DARK)
	# The feather bed, its upper edge round, and the blanket turned down at the pillows.
	for y in range(2, 5):
		for z in range(2, 14):
			for x in range(1, 15):
				if y == 4 and (z == 2 or z == 13 or x == 14):
					continue
				var c := LINEN * (0.9 if (z == 2 or z == 13) else 1.0)
				if x >= 6:
					c = GREEN * (1.1 if (x + z) % 4 == 0 else 1.0)
					if x == 6:
						c = LINEN
					elif x == 8 or x == 12:
						c = YELLOW
				m.set_voxel(Vector3i(x, y, z), c)
	for side: int in [3, 8]:
		for z in range(side, side + 5):
			for x in range(1, 5):
				if (z == side or z == side + 4) and (x == 1 or x == 4):
					continue
				m.set_voxel(Vector3i(x, 5, z), LINEN * (1.05 if (x + z) % 3 else 0.97))
	# The headboard, carved, higher in its middle.
	for z in range(2, 14):
		var high := 9 if z < 4 or z > 11 else (10 if z < 6 or z > 9 else 11)
		for y in range(3, high):
			m.set_voxel(Vector3i(0, y, z), WOOD_LIGHT if y == high - 1 or (z == 7 or z == 8) and y in [7, 8] else WOOD)
	for x: int in [0, 15]:
		for z: int in [1, 14]:
			for y in range(0, HIGH):
				m.set_voxel(Vector3i(x, y, z), WOOD_DARK if y % 6 == 5 else WOOD)
			m.set_voxel(Vector3i(x, HIGH, z), WOOD_LIGHT)
			m.set_voxel(Vector3i(x, HIGH + 1, z), BRASS)
	for i in range(1, 15):
		for z: int in [1, 14]:
			m.set_voxel(Vector3i(i, HIGH - 1, z), WOOD_LIGHT)
			m.set_voxel(Vector3i(i, HIGH - 2, z), LINEN)
			if i % 3 != 1:
				m.set_voxel(Vector3i(i, HIGH - 3, z), GREEN)
	for z in range(2, 14):
		for x: int in [0, 15]:
			m.set_voxel(Vector3i(x, HIGH - 1, z), WOOD_LIGHT)
			m.set_voxel(Vector3i(x, HIGH - 2, z), LINEN)
			if z % 3 != 1:
				m.set_voxel(Vector3i(x, HIGH - 3, z), GREEN)
	# The curtains, tied back half way down.
	for z: int in [1, 14]:
		for y in range(3, HIGH - 2):
			var wide := 1 if y == 8 or y == 9 else (2 if y < 12 else 3)
			for i in wide:
				for x: int in [1 + i, 14 - i]:
					m.set_voxel(Vector3i(x, y, z), BRASS if y == 8 else LINEN * (0.92 if i == 1 else 1.0))
	return m


## A grandfather clock on one cell: a base, a narrow case with a window in which its pendulum swings (pendulum), a hood
## with a white dial and its two hands.
static func tall_clock() -> VoxelModel:
	var m := VoxelModel.new()
	_box(m, Vector3i(0, 0, 1), Vector3i(8, 1, 7), WOOD_DARK)
	_box(m, Vector3i(1, 1, 1), Vector3i(7, 5, 6), WOOD)
	_box(m, Vector3i(1, 5, 1), Vector3i(7, 6, 6), WOOD_LIGHT)
	_box(m, Vector3i(2, 6, 2), Vector3i(6, 14, 5), WOOD, 1.0)
	for y in range(7, 13):
		for x in range(3, 5):
			m.voxels.erase(Vector3i(x, y, 4))
			m.set_voxel(Vector3i(x, y, 3), Color(0.2, 0.24, 0.27))
	_box(m, Vector3i(0, 14, 1), Vector3i(8, 15, 6), WOOD_LIGHT, 1.0)
	_box(m, Vector3i(1, 15, 1), Vector3i(7, 21, 6), WOOD, 1.0)
	for y in range(15, 20):
		for x in range(2, 6):
			var corner := (x == 2 or x == 5) and (y == 15 or y == 19)
			m.set_voxel(Vector3i(x, y, 5), BRASS if corner else Color(0.97, 0.95, 0.88))
	for at: Vector2i in [Vector2i(3, 17), Vector2i(3, 18), Vector2i(4, 17)]:
		m.set_voxel(Vector3i(at.x, at.y, 5), Color(0.13, 0.1, 0.1))
	_box(m, Vector3i(0, 21, 1), Vector3i(8, 22, 6), WOOD_LIGHT, 1.05)
	_box(m, Vector3i(2, 22, 2), Vector3i(6, 23, 5), WOOD_LIGHT, 1.05)
	for x in range(3, 5):
		m.set_voxel(Vector3i(x, 23, 3), BRASS)
	return m


## The tall clock's pendulum, hung from the top of the window of its case (GardenDecor.PENDULUM_HOOK): a thin rod, a
## brass bob under it.
static func pendulum() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 6:
		m.set_voxel(Vector3i(0, y, 0), BRASS if y < 2 else BRASS * 0.8)
	return m


## A feather bed laid on the floor, two by two cells: a thick quilted mattress of kapok, a pillow, a blanket turned down.
static func feather_bed() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		for z in range(1, 15):
			for x in 16:
				var out_x := x == 0 or x == 15
				var out_z := z == 1 or z == 14
				if out_x and out_z or y != 1 and (out_x or out_z):
					continue
				var c := LINEN
				if y == 0 or y == 1 and (out_x or out_z):
					c = LINEN_DARK if (x + z) % 4 == 0 else LINEN * 0.92
				elif x % 4 == 3 or z % 4 == 0:
					c = LINEN * 0.9
				m.set_voxel(Vector3i(x, y, z), c)
	for z in range(1, 15):
		for x in range(7, 16):
			var rim := z == 1 or z == 14 or x == 15
			var c := BLUE * (1.12 if (x + z) % 4 == 0 else (0.92 if (x - z + 16) % 4 == 0 else 1.0))
			if x == 7:
				c = LINEN * 1.04
			m.set_voxel(Vector3i(x, 2 if rim else 3, z), c)
	for z in range(4, 12):
		for x in range(1, 5):
			m.set_voxel(Vector3i(x, 3, z), LINEN * 0.97)
			if z != 4 and z != 11 and x != 1 and x != 4:
				m.set_voxel(Vector3i(x, 4, z), LINEN * 1.06)
	return m


## A cup of half a coconut hung on a rubber tree under its slanting cuts, the white sap in it: none, half (`full` 1) or to
## its rim (2). Its back, the layer z 0, lies on the bark (BarkHang puts it there); not wider than its cell.
static func cup_on_trunk(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	for row: int in [9, 12, 15]:
		# The cuts: three slants down to the channel, the lowest one still running; narrow enough for a slender trunk.
		for i in range(1, 5):
			m.set_voxel(Vector3i(i, row + (4 - i) / 2, 0), SAP if row == 9 and i > 1 else CUT)
	for y in range(6, 16):
		m.set_voxel(Vector3i(5, y, 0), SAP if y < 10 else CUT)
	for y in range(2, 6):
		for z in 5:
			for x in range(2, 8):
				var rim := x == 2 or x == 7 or z == 0 or z == 4
				if (x == 2 or x == 7) and z == 4 or y == 2 and rim:
					continue
				if rim or y == 2:
					m.set_voxel(Vector3i(x, y, z), SHELL * (1.35 if y == 5 else (1.0 if y > 2 else 0.8)))
				elif y == 3:
					# What is in it: a pool in its middle, or white to the edge a voxel under the rim.
					m.set_voxel(Vector3i(x, y, z), SAP if full > 1 or full == 1 and x > 3 and x < 6 else SHELL * 0.6)
				elif y == 4 and full > 1:
					m.set_voxel(Vector3i(x, y, z), SAP)
	return m


## Half a coconut's shell lying on the ground, a hollow in it: empty (the cup before it is hung) or with a portion of sap.
static func half_shell(full: bool) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		for z in range(-3, 3):
			for x in range(-3, 3):
				var rim := x == -3 or x == 2 or z == -3 or z == 2
				if (x == -3 or x == 2) and (z == -3 or z == 2) or y == 0 and rim:
					continue
				if rim:
					m.set_voxel(Vector3i(x, y, z), SHELL * (1.45 if y == 2 else 1.0))
				elif y == 0:
					m.set_voxel(Vector3i(x, y, z), SHELL * (0.75 if z < 0 else 0.55))
				elif full and y == 1:
					m.set_voxel(Vector3i(x, y, z), SAP)
	return m


## A few of the hevea's seeds: plump, shining, mottled brown on grey.
static func hevea_seed() -> VoxelModel:
	var m := VoxelModel.new()
	for at: Vector3i in [Vector3i(-2, 0, -1), Vector3i(1, 0, -2), Vector3i(0, 0, 1)]:
		for x in 2:
			for z in 2:
				m.set_voxel(at + Vector3i(x, 0, z), Color(0.62, 0.52, 0.42) if x == z else Color(0.4, 0.26, 0.17))
		m.set_voxel(at + Vector3i(0, 1, 0), Color(0.74, 0.65, 0.54))
	return m


## A mahogany's seed: a papery brown wing, the seed at its end.
static func mahogany_seed() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 3):
		for z in 2 if x < 0 else 1:
			m.set_voxel(Vector3i(x, 0, z - 1), Color(0.76, 0.52, 0.3) * (0.88 if (x + z) % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(3, 0, -1), WOOD_DARK)
	m.set_voxel(Vector3i(2, 0, -1), WOOD_DARK)
	m.set_voxel(Vector3i(2, 1, -1), WOOD)
	return m


## A few red planks in a heap, one laid across the others.
static func red_planks() -> VoxelModel:
	var m := VoxelModel.new()
	for z: int in [-3, -1, 1]:
		for x in range(-5, 5):
			for k in 2:
				var end := x == -5 or x == 4
				m.set_voxel(Vector3i(x, 0, z + k), WOOD_LIGHT if end else WOOD * (0.86 if (x + z * 2) % 4 == 0 and k == 0 else 1.1))
	for x in range(-4, 4):
		for k in 2:
			m.set_voxel(Vector3i(x, 1, -1 + k + (1 if x > 0 else 0)), WOOD_LIGHT * (0.88 if (x + k) % 4 == 0 else 1.0))
	return m


## The dugout canoe of a mahogany trunk: long and narrow, both ends raised, its hull thin, two thwarts, a carved band of
## ochre and white near each end. Its length lies north to south, the bow to the south, as a boat's.
static func canoe() -> VoxelModel:
	var m := VoxelModel.new()
	const HALF := 21
	for z in range(-HALF, HALF):
		var t := absf(z + 0.5) / HALF
		var w := maxi(1, roundi(4.4 * pow(1.0 - pow(t, 2.6), 0.75)))
		var keel := roundi(2.6 * pow(t, 7.0))
		var rim := 4 + roundi(3.2 * pow(t, 5.0))
		for x in range(-w, w):
			var side := x == -w or x == w - 1
			for y in range(keel, rim + 1):
				var low := y == keel
				if not (side or low or t > 0.95):
					continue
				var c := WOOD
				if low:
					c = WOOD_DARK if side else WOOD_LIGHT * 0.86
				elif y == rim:
					c = WOOD_LIGHT
				elif side and absi(z * 2 + 1) in range(27, 36) and y > keel:
					c = [Color(0.94, 0.88, 0.72), YELLOW][posmod(z + y, 2)]
				elif posmod(z * 3 + y * 5, 13) == 0:
					c = WOOD_DARK
				m.set_voxel(Vector3i(x, y, z), c)
				# Its bottom two voxels thick, the grain of the wood along it.
				if low and not side and t < 0.8:
					m.set_voxel(Vector3i(x, y + 1, z), WOOD_LIGHT * (0.9 if posmod(x * 5 + z / 3, 4) == 0 else 1.0))
	for z: int in [-10, -9, 9, 10]:
		for x in range(-3, 3):
			m.set_voxel(Vector3i(x, 4, z), WOOD_LIGHT * 1.1)
	return m


## A rubber ball, painted: red, a wide cream belt, a yellow one across it. It fills its cell. Lying as a thing dropped it is
## only `tall` 4 voxels high, or the view, drawing heights at their full length, makes it an egg; one set down is pressed
## as it is drawn, however it has rolled (BallView).
static func ball(tall := 8) -> VoxelModel:
	var m := VoxelModel.new()
	const R := 3.6
	for y in range(-tall / 2, tall / 2):
		for z in range(-4, 4):
			for x in range(-4, 4):
				var p := Vector3(x + 0.5, (y + 0.5) * 8.0 / tall, z + 0.5)
				if p.length() > R:
					continue
				var c := RED
				if absf(p.x + p.y * 0.4) < 1.1:
					c = LINEN
				elif absf(p.z - p.y * 0.3) < 0.8:
					c = YELLOW
				if p.y > 2.0 and p.x < 0.0:
					c = c * 1.15
				elif p.y < -1.5:
					c = c * 0.8
				m.set_voxel(Vector3i(x + 4, y + tall / 2, z + 4), Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)))
	return m


## A ripe cocoa pod lying on its side: ribbed, pointed, a stub of its stalk.
static func cocoa_pod() -> VoxelModel:
	var m := VoxelModel.new()
	# How many voxels wide it is along its length, its ribs light and dark by turns; two voxels high, the ends one.
	var wide := [2, 4, 4, 4, 4, 4, 4, 2, 2, 1]
	for i in wide.size():
		for k: int in wide[i]:
			var z: int = k - wide[i] / 2
			var side: bool = wide[i] == 4 and (k == 0 or k == 3)
			var c := POD * (0.76 if side else (1.16 if k % 2 else 0.98))
			m.set_voxel(Vector3i(i - 5, 0, z), c * 0.8)
			if not side:
				m.set_voxel(Vector3i(i - 5, 1, z), c)
	m.set_voxel(Vector3i(-6, 0, 0), Color(0.4, 0.27, 0.17))
	return m


## A handful of cocoa beans.
static func cocoa_beans() -> VoxelModel:
	var m := VoxelModel.new()
	for b: Array in [[-3, 0, 0, 1], [0, 0, -2, 0], [1, 0, 1, 1], [-1, 0, 2, 0], [-1, 1, 0, 1], [3, 0, -1, 0]]:
		for i in 2:
			var at := Vector3i(b[0] + (i if b[3] else 0), b[1], b[2] + (0 if b[3] else i))
			m.set_voxel(at, Color(0.47, 0.27, 0.17) * (1.15 if i == 0 else 0.85))
	return m


## A clay mug of hot cocoa (of colour `drink`, lighter with milk), a spot of froth on it.
static func hot_cocoa(drink := Color(0.42, 0.23, 0.14)) -> VoxelModel:
	var m := VoxelModel.new()
	var clay := Color(0.86, 0.6, 0.4)
	for y in 4:
		for z in range(-2, 3):
			for x in range(-2, 3):
				if absi(x) == 2 and absi(z) == 2:
					continue
				var wall := absi(x) == 2 or absi(z) == 2
				if wall or y == 0:
					m.set_voxel(Vector3i(x, y, z), clay * (1.12 if y == 3 else (0.95 if x < 1 else 0.8)))
				elif y == 3:
					var froth := x == 0 and z == 0 or x == -1 and z == 0 or x == 0 and z == 1
					m.set_voxel(Vector3i(x, 2, z), LINEN if froth else drink)
	for y in range(1, 3):
		m.set_voxel(Vector3i(3, y, 0), clay * 0.9)
	return m


## A bar of chocolate, half unwrapped: its squares, a wrapper of cloth.
static func chocolate() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-2, 3):
		for x in range(-4, 4):
			if x >= 1:
				for y in 2:
					m.set_voxel(Vector3i(x, y, z), LINEN * (0.9 if (x + z) % 3 == 0 else 1.0))
			else:
				m.set_voxel(Vector3i(x, 0, z), CHOCOLATE)
				if posmod(x, 2) == 0 and z % 2 == 0:
					m.set_voxel(Vector3i(x, 1, z), CHOCOLATE * 1.5)
	return m


## Smoked rubber: a folded sheet, amber brown.
static func rubber() -> VoxelModel:
	var m := VoxelModel.new()
	var c := Color(0.36, 0.25, 0.17)
	for y in 3:
		for z in range(-2, 2):
			for x in range(-3, 3):
				if y == 2 and x > 1:
					continue
				m.set_voxel(Vector3i(x, y, z), c * (1.3 if y == 2 or z == 1 and y == 1 else 0.9 + 0.1 * (y % 2)))
	return m
