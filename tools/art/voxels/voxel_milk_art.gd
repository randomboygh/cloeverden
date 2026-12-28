extends RefCounted
## Voxel models of the milk's things (backlog 2x item 12): the churn and the cheese press (`prop`; one cell is 8 voxels, the
## front to the south, z grows to the viewer, y up), butter, cheeses and dishes lying on the ground (`drop`, centred on the
## origin). Called by `VoxelArt.prop` and `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.66, 0.42, 0.24)
const WOOD_LIGHT := Color(0.8, 0.56, 0.34)
const WOOD_DARK := Color(0.45, 0.27, 0.16)
const HOOP := Color(0.42, 0.44, 0.5)
const HOOP_LIGHT := Color(0.56, 0.58, 0.64)
const CHEESE := Color(0.93, 0.88, 0.72)
const CHEESE_RIPE := Color(0.88, 0.66, 0.26)
const CLOTH := Color(0.86, 0.83, 0.76)
const MILK := Color(0.95, 0.94, 0.9)
const CLAY := Color(0.62, 0.32, 0.2)
const CLAY_DARK := Color(0.45, 0.22, 0.15)
const RIND := Color(0.62, 0.38, 0.18)
const BUTTER := Color(0.94, 0.84, 0.42)
const CRUST := Color(0.72, 0.46, 0.2)
const BAKED := Color(0.88, 0.66, 0.34)


static func prop(model: String):
	match model:
		"churn":
			return churn()
		"cheese_press":
			return cheese_press(0)
		"cheese_press_1":
			return cheese_press(1)
		"cheese_press_2":
			return cheese_press(2)
	return null


## A thing lying on the ground by model name; null for a name not drawn here.
static func drop(model: String):
	match model:
		"butter":
			return butter()
		"young_cheese":
			return wheel(CLOTH, CHEESE * 1.04)
		"cheese":
			return wheel(CHEESE_RIPE * 0.86, CHEESE_RIPE * 1.08)
		"aged_cheese":
			return wheel(RIND, RIND * 1.22, CHEESE_RIPE)
		"pancakes":
			return pancakes()
		"syrniki":
			return syrniki()
		"cheese_flatbread":
			return cheese_flatbread()
	return null


## A churn on one cell: a tall tub of staves narrower at the top, two hoops, a lid, the staff of the dasher out of it.
static func churn() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 11:
		var r := 3.7 - 0.09 * y
		for x in 8:
			for z in 8:
				var d := Vector2(x - 3.5, z - 3.5)
				if d.length() > r:
					continue
				var c := WOOD
				if y == 2 or y == 7:
					c = HOOP_LIGHT if x < 4 else HOOP
				elif (x * 2 + z) % 3 == 0:
					c = WOOD_LIGHT
				elif (x + z) % 4 == 1:
					c = WOOD_DARK
				if y == 10:
					c = WOOD_LIGHT if d.length() < 2.6 else WOOD
				m.set_voxel(Vector3i(x, y, z), c)
	for y in range(11, 16):
		m.set_voxel(Vector3i(3, y, 3), WOOD_LIGHT)
		m.set_voxel(Vector3i(4, y, 3), WOOD)
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 15, 3), WOOD_LIGHT)
	m.set_voxel(Vector3i(5, 11, 4), MILK)
	return m


## A cheese press two cells long: a bench on four legs, two posts with a beam, a screw that presses a board on the
## round form; `full`: 0 nothing in it, 1 a young cheese, 2 a ripe one. The whey runs off by a groove into a clay bowl.
static func cheese_press(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(1, 15):
		for z in range(1, 8):
			m.set_voxel(Vector3i(x, 4, z), WOOD_LIGHT if (z + x / 5) % 3 == 0 else WOOD)
	for leg: Vector2i in [Vector2i(1, 1), Vector2i(1, 7), Vector2i(14, 1), Vector2i(14, 7)]:
		for y in 4:
			m.set_voxel(Vector3i(leg.x, y, leg.y), WOOD_DARK)
	for x in [2, 13]:
		for y in range(5, 15):
			for z in [3, 4]:
				m.set_voxel(Vector3i(x, y, z), WOOD if z == 4 else WOOD_DARK)
	for x in range(1, 15):
		for z in [3, 4]:
			m.set_voxel(Vector3i(x, 15, z), WOOD_LIGHT)
			m.set_voxel(Vector3i(x, 14, z), WOOD)
	# The form: a hoop of wood, the cheese standing a little out of it.
	for y in range(5, 10):
		for x in range(4, 12):
			for z in range(0, 8):
				var d := Vector2(x - 7.5, z - 3.5).length()
				if d <= 3.9 and (d > 2.9 or y == 5) and y < 8:
					m.set_voxel(Vector3i(x, y, z), WOOD_DARK if y == 6 else WOOD_LIGHT)
				elif full > 0 and d <= 3.0:
					m.set_voxel(Vector3i(x, y, z), CHEESE if full == 1 else CHEESE_RIPE)
	# The board pressed down by the screw, or raised over an empty form.
	var down := 10 if full > 0 else 12
	for x in range(5, 11):
		for z in range(1, 7):
			if Vector2(x - 7.5, z - 3.5).length() <= 2.6:
				m.set_voxel(Vector3i(x, down, z), WOOD)
	for y in range(down + 1, 18):
		for x in [7, 8]:
			m.set_voxel(Vector3i(x, y, 4), HOOP_LIGHT if y % 2 == 0 else HOOP)
	for x in range(5, 11):
		m.set_voxel(Vector3i(x, 17, 4), WOOD_DARK)
	# The bowl for the whey under the bench's edge.
	for x in range(10, 14):
		for z in range(5, 9):
			var corner: bool = (x in [10, 13]) and (z in [5, 8])
			if not corner:
				m.set_voxel(Vector3i(x, 0, z), CLAY_DARK)
				m.set_voxel(Vector3i(x, 1, z), CLAY if (x in [10, 13]) or (z in [5, 8]) else MILK)
	return m


## A lump of butter on a little board.
static func butter() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-3, 4):
		for z in range(-2, 3):
			m.set_voxel(Vector3i(x, 0, z), WOOD_LIGHT if z % 2 == 0 else WOOD)
	for y in range(1, 4):
		for x in range(-2, 3):
			for z in range(-1, 2):
				if y == 3 and (x == 2 or z == 1):
					continue
				m.set_voxel(Vector3i(x, y, z), BUTTER * (1.08 if y == 3 or x == -2 else (0.88 if x == 2 else 1.0)))
	return m


## A head of cheese, its side of colour `side`, its top of `top`; with `cut`, a wedge is cut out of it and shows that inside.
static func wheel(side: Color, top: Color, cut := Color.TRANSPARENT) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for x in range(-4, 4):
			for z in range(-4, 4):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > (4.0 if y < 3 else 3.7):
					continue
				if cut.a > 0.0 and x >= 0 and z >= 0 and x <= 2 * z + 1:
					# The wedge is out: its floor and the cut sides show.
					if y == 0 and x > 0 and z > 0:
						continue
					if x > 0 and z > 0:
						continue
					m.set_voxel(Vector3i(x, y, z), cut * (0.86 if (x + y + z) % 3 == 0 else 1.0))
					continue
				var c := top if y == 3 else side
				if y == 3 and posmod(hash(Vector2i(x, z)), 7) == 0:
					c = top * 0.92
				m.set_voxel(Vector3i(x, y, z), c * (0.86 if y < 3 and x > 1 else 1.0))
	return m


## A stack of thin pancakes, a pat of butter melting on it.
static func pancakes() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for x in range(-4, 4):
			for z in range(-3, 4):
				var d := Vector2((x + 0.5) * 0.9, z).length()
				if d > (3.6 if y % 2 == 0 else 3.3):
					continue
				var edge := d > 2.6
				m.set_voxel(Vector3i(x, y, z), CRUST if edge and y % 2 == 0 else BAKED * (1.0 if y < 3 else 1.06))
	for x in range(-1, 1):
		m.set_voxel(Vector3i(x, 4, 0), BUTTER * (1.1 if x == -1 else 0.96))
	return m


## Three round cakes of cottage cheese, browned, sugar-white where the crust is thin.
static func syrniki() -> VoxelModel:
	var m := VoxelModel.new()
	for at: Vector2i in [Vector2i(-4, 0), Vector2i(1, 1), Vector2i(-1, -4)]:
		for x in 4:
			for z in 4:
				if x in [0, 3] and z in [0, 3]:
					continue
				var middle: bool = x in [1, 2] and z in [1, 2]
				m.set_voxel(Vector3i(at.x + x, 0, at.y + z), CRUST * (1.0 if x < 2 else 0.88))
				m.set_voxel(Vector3i(at.x + x, 1, at.y + z), (CHEESE * 0.96 if x == 1 and z == 1 else BAKED) if middle else CRUST)
	return m


## A flatbread with cheese melted over it.
static func cheese_flatbread() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-4, 4):
		for x in range(-4, 4):
			var d := Vector2(x + 0.5, z + 0.5).length()
			if d > 4.0:
				continue
			m.set_voxel(Vector3i(x, 0, z), CRUST * (1.0 if x < 1 else 0.88))
			if d < 3.3 or (posmod(hash(Vector2i(x, z)), 5) == 0):
				m.set_voxel(Vector3i(x, 1, z), CHEESE_RIPE * (1.16 if (x * 3 + z) % 4 == 0 else 1.04))
	return m
