extends RefCounted
## Voxel models of the yard for farm animals (backlog 2х item 10): the feeder, the waterer, the nest and the hens' coops,
## and of what lies on the ground (drop): eggs, what is cooked of them, a bird carried alive and let fall, the droppings.
## Called by `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, the front to the south (z grows to the viewer), y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const PLANK := Color(0.72, 0.53, 0.33)
const PLANK_MID := Color(0.61, 0.43, 0.26)
const PLANK_DARK := Color(0.44, 0.3, 0.18)
const POST := Color(0.34, 0.23, 0.14)
const BARK := Color(0.42, 0.3, 0.2)
const BARK_DARK := Color(0.3, 0.21, 0.14)
const CUT := Color(0.8, 0.63, 0.42)
const CUT_RING := Color(0.64, 0.46, 0.28)
const STRAW := Color(0.86, 0.73, 0.4)
const STRAW_MID := Color(0.74, 0.6, 0.3)
const STRAW_DARK := Color(0.56, 0.43, 0.21)
const GRAIN := Color(0.93, 0.74, 0.32)
const GRAIN_DARK := Color(0.76, 0.55, 0.2)
const HAY := Color(0.72, 0.7, 0.34)
const HAY_DARK := Color(0.52, 0.52, 0.24)
const WATER := Color(0.3, 0.5, 0.66)
const EGG := Color(0.97, 0.91, 0.8)
const EGG_BROWN := Color(0.87, 0.67, 0.48)
const HOLE := Color(0.1, 0.07, 0.05)
const WHITE := Color(0.98, 0.96, 0.9)
const YOLK := Color(0.97, 0.7, 0.2)
const COMB := Color(0.82, 0.18, 0.16)
const BEAK := Color(0.95, 0.72, 0.26)
const DUNG := Color(0.42, 0.3, 0.17)
const DUNG_LIGHT := Color(0.52, 0.38, 0.22)
const DUNG_DARK := Color(0.33, 0.23, 0.13)
const DUNG_STRAW := Color(0.78, 0.65, 0.36)
const DUNG_STRAW_DIM := Color(0.62, 0.5, 0.26)


static func prop(model: String):
	match model:
		"feeder":
			return feeder()
		"feeder_grain":
			return feeder("grain")
		"feeder_hay":
			return feeder("hay")
		"waterer":
			return waterer()
		"waterer_full":
			return waterer(true)
		"nest":
			return nest(0)
		"nest_1":
			return nest(1)
		"nest_2":
			return nest(2)
		"nest_3":
			return nest(3)
		"coop_hut":
			return coop_hut()
		"coop_house":
			return coop_house()
	return null


## A thing lying on the ground by model name, centred on the origin; null for a name not drawn here.
static func drop(model: String):
	match model:
		"egg":
			return egg()
		"boiled_egg":
			return boiled_egg()
		"fried_eggs":
			return fried_eggs()
		"omelette":
			return omelette()
		"live_hen":
			return bird(HEN)
		"live_rooster":
			return bird(ROOSTER)
		"live_chick":
			return chick()
		"live_pup":
			return pup()
		"live_kitten":
			return kitten()
		"caught_mouse":
			return mouse()
		"live_pigling":
			return pigling()
		"pig_carcass":
			return pig_down()
		"lard", "salted_lard", "smoked_lard":
			return lard(model)
		"truffle":
			return truffle()
		"truffle_roast":
			return truffle_roast()
		"manure":
			return manure(1)
		"manure_2":
			return manure(2)
		"manure_3":
			return manure(3)
		"manure_bed":
			return manure_crumbs()
	return null


## An egg lying on its side.
static func egg() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-1, 2):
		for z in 2:
			for y in 2:
				if x == 1 and y == 1 and z == 0:
					continue
				m.set_voxel(Vector3i(x, y, z), EGG * (1.0 if y == 1 else 0.9))
	return m


## A boiled egg cut in half: the white round the yolk, twice.
static func boiled_egg() -> VoxelModel:
	var m := VoxelModel.new()
	for at: Vector2i in [Vector2i(-3, -1), Vector2i(1, 0)]:
		for x in 3:
			for z in 3:
				var middle: bool = x == 1 and z == 1
				if not middle and x != 1 and z != 1:
					m.set_voxel(Vector3i(at.x + x, 0, at.y + z), WHITE * 0.92)
					continue
				m.set_voxel(Vector3i(at.x + x, 0, at.y + z), WHITE * 0.9)
				m.set_voxel(Vector3i(at.x + x, 1, at.y + z), YOLK if middle else WHITE)
	return m


## Two eggs fried: a flat ragged white with two yolks up on it.
static func fried_eggs() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-4, 4):
		for z in range(-2, 3):
			if (x in [-4, 3] and z in [-2, 2]) or (x == 0 and z == 2) or (x == -1 and z == -2):
				continue
			m.set_voxel(Vector3i(x, 0, z), WHITE * (0.93 if x in [-4, 3] or z in [-2, 2] else 1.0))
	for at: Vector2i in [Vector2i(-3, -1), Vector2i(1, 0)]:
		for x in 2:
			for z in 2:
				m.set_voxel(Vector3i(at.x + x, 1, at.y + z), YOLK * (1.12 if x == 0 and z == 0 else 1.0))
	return m


## An omelette folded over: gold, browned at its edge, bits of mushroom and green in it.
static func omelette() -> VoxelModel:
	var m := VoxelModel.new()
	var gold := Color(0.95, 0.77, 0.34)
	for x in range(-4, 4):
		for z in range(-2, 3):
			if x in [-4, 3] and z in [-2, 2]:
				continue
			m.set_voxel(Vector3i(x, 0, z), gold * 0.82)
			if x > -4 and x < 3:
				var bit := (x * 5 + z * 7) % 11
				var c := Color(0.36, 0.58, 0.24) if bit == 3 else (Color(0.6, 0.38, 0.22) if bit == 6 else gold)
				m.set_voxel(Vector3i(x, 1, z), c * (0.86 if z == 2 else 1.0))
	return m


## The colours of a wild bird carried alive, as its picture's: body, its shade, breast, tail, legs' and beak's yellow.
const HEN := {"body": Color(0.49, 0.35, 0.22), "shade": Color(0.36, 0.25, 0.16), "breast": Color(0.79, 0.63, 0.29),
	"tail": Color(0.18, 0.13, 0.09), "tail_high": 1}
const ROOSTER := {"body": Color(0.85, 0.47, 0.17), "shade": Color(0.54, 0.23, 0.11), "breast": Color(0.37, 0.16, 0.08),
	"tail": Color(0.18, 0.35, 0.28), "tail_high": 3}


## A hen or a rooster crouching, its head to the south.
static func bird(look: Dictionary) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for z in range(-3, 3):
			for x in range(-2, 2):
				var edge: bool = x in [-2, 1]
				if edge and (y in [0, 3] or z in [-3, 2]):
					continue
				var c: Color = look.breast if z >= 1 and y < 3 else (look.shade if edge or y == 0 else look.body)
				m.set_voxel(Vector3i(x, y, z), c)
	# The tail up behind.
	for y in range(3, 4 + int(look.tail_high)):
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, y, -4 if y < 5 else -5), look.tail)
			m.set_voxel(Vector3i(x, y, -3), look.tail)
	# The neck, the head, the comb, the eyes, the beak and the wattles.
	for y in range(3, 6):
		for z in range(1, 3):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(x, y, z), look.breast if y == 3 else look.body)
	for z in range(0, 3) if look.tail_high > 1 else range(1, 3):
		m.set_voxel(Vector3i(-1, 6, z), COMB)
		m.set_voxel(Vector3i(0, 6, z), COMB * 0.9)
	m.set_voxel(Vector3i(-1, 5, 2), HOLE)
	m.set_voxel(Vector3i(0, 5, 2), HOLE)
	m.set_voxel(Vector3i(-1, 4, 3), BEAK)
	m.set_voxel(Vector3i(0, 4, 3), BEAK * 0.92)
	m.set_voxel(Vector3i(-1, 3, 3), COMB)
	m.set_voxel(Vector3i(0, 3, 3), COMB * 0.9)
	return m


## A chick: a ball of yellow down.
static func chick() -> VoxelModel:
	var m := VoxelModel.new()
	var down := Color(0.97, 0.79, 0.3)
	for y in 2:
		for z in range(-2, 1):
			for x in range(-1, 1):
				m.set_voxel(Vector3i(x, y, z), down * (0.86 if y == 0 else 1.0))
	for y in range(1, 3):
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, y, 1), down * 1.04)
	m.set_voxel(Vector3i(-1, 2, 0), down)
	m.set_voxel(Vector3i(0, 2, 0), down)
	m.set_voxel(Vector3i(-1, 2, 1), HOLE)
	m.set_voxel(Vector3i(0, 2, 1), HOLE)
	m.set_voxel(Vector3i(-1, 1, 2), BEAK)
	return m


const PIG_SKIN := Color(0.85, 0.62, 0.57)
const PIG_FAT := Color(0.93, 0.89, 0.82)
const PIG_LEAN := Color(0.76, 0.36, 0.38)
const TRUFFLE := Color(0.23, 0.17, 0.18)


## A boar's young one in the arms, brown, its snout to the viewer.
static func pigling() -> VoxelModel:
	var m := VoxelModel.new()
	var coat := Color(0.42, 0.32, 0.26)
	_box(m, Vector3i(-2, 1, -3), Vector3i(2, 4, 2), coat)
	for at in [Vector3i(-2, 0, -3), Vector3i(1, 0, -3), Vector3i(-2, 0, 1), Vector3i(1, 0, 1)]:
		m.set_voxel(at, coat * 0.7)
	_box(m, Vector3i(-2, 2, 2), Vector3i(2, 5, 3), coat * 1.1)
	_box(m, Vector3i(-1, 2, 3), Vector3i(1, 3, 4), PIG_SKIN)
	m.set_voxel(Vector3i(-2, 5, 1), coat * 0.75)
	m.set_voxel(Vector3i(1, 5, 1), coat * 0.75)
	m.set_voxel(Vector3i(-2, 3, 3), HOLE)
	m.set_voxel(Vector3i(1, 3, 3), HOLE)
	return m


## A pig on its side, its legs to the viewer, its snout to the east.
static func pig_down() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for z in range(-3, 3):
			for x in range(-6, 5):
				if Vector3((x + 1.0) / 6.0, (y - 1.0) / 3.2, (z + 0.5) / 3.2).length() <= 1.02:
					m.set_voxel(Vector3i(x, y, z), PIG_SKIN * (1.08 if y >= 2 else 0.92))
	for x in [-4, 2]:
		for z in [3, 4]:
			m.set_voxel(Vector3i(x, 0, z), PIG_SKIN * (0.8 if z == 3 else 0.55))
	_box(m, Vector3i(5, 0, -2), Vector3i(7, 3, 1), PIG_SKIN)
	_box(m, Vector3i(7, 0, -1), Vector3i(8, 2, 1), PIG_SKIN * 0.85)
	m.set_voxel(Vector3i(5, 3, 0), PIG_SKIN * 0.75)
	return m


## A slab of lard: white over lean streaks, smoked brown outside, or with grains of salt on it.
static func lard(kind: String) -> VoxelModel:
	var m := VoxelModel.new()
	var crust := Color(0.62, 0.37, 0.2)
	for y in 4:
		var layer: Color = [PIG_SKIN, PIG_FAT, PIG_LEAN, PIG_FAT][y]
		for z in range(-2, 2):
			for x in range(-3, 3):
				var c := layer
				if kind == "smoked_lard" and (y == 3 or y == 0 or z == -2):
					c = crust * (1.15 if (x + z) % 2 == 0 else 1.0)
				elif kind == "salted_lard" and y == 3 and posmod(x * 3 + z * 5, 4) == 0:
					c = Color(1.0, 1.0, 1.0)
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## Two black lumps, one cut open.
static func truffle() -> VoxelModel:
	var m := VoxelModel.new()
	_box(m, Vector3i(-3, 0, -2), Vector3i(0, 2, 1), TRUFFLE)
	_box(m, Vector3i(-2, 2, -1), Vector3i(0, 3, 1), TRUFFLE * 1.4)
	m.set_voxel(Vector3i(-3, 1, 0), TRUFFLE * 1.7)
	_box(m, Vector3i(1, 0, 0), Vector3i(3, 1, 2), TRUFFLE)
	m.set_voxel(Vector3i(1, 1, 0), PIG_FAT * 0.75)
	m.set_voxel(Vector3i(2, 1, 1), PIG_FAT * 0.75)
	m.set_voxel(Vector3i(2, 1, 0), TRUFFLE * 1.6)
	m.set_voxel(Vector3i(1, 1, 1), TRUFFLE * 1.6)
	return m


## A clay bowl of roast meat, slices of truffle on it.
static func truffle_roast() -> VoxelModel:
	var m := VoxelModel.new()
	var bowl := Color(0.52, 0.46, 0.42)
	var meat := Color(0.6, 0.34, 0.18)
	_box(m, Vector3i(-2, 0, -2), Vector3i(2, 1, 2), bowl * 0.8)
	_box(m, Vector3i(-3, 1, -3), Vector3i(3, 2, 3), bowl)
	_box(m, Vector3i(-2, 2, -2), Vector3i(2, 3, 2), meat)
	m.set_voxel(Vector3i(-2, 3, -1), meat * 1.25)
	m.set_voxel(Vector3i(0, 3, -2), meat * 1.25)
	m.set_voxel(Vector3i(-1, 3, 0), TRUFFLE)
	m.set_voxel(Vector3i(1, 3, 0), TRUFFLE)
	m.set_voxel(Vector3i(0, 3, 1), PIG_FAT * 0.75)
	return m


## A pup sitting: a grey coat, a white breast and muzzle, its collar.
static func pup() -> VoxelModel:
	var m := VoxelModel.new()
	var coat := Color(0.43, 0.45, 0.49)
	var pale := Color(0.92, 0.89, 0.83)
	_box(m, Vector3i(-2, 0, -2), Vector3i(1, 3, 1), coat)
	_box(m, Vector3i(-1, 0, 0), Vector3i(0, 2, 1), pale)
	m.set_voxel(Vector3i(-1, 1, -3), coat * 0.8)
	_box(m, Vector3i(-2, 3, -1), Vector3i(1, 5, 2), coat)
	_box(m, Vector3i(-2, 2, 0), Vector3i(1, 3, 1), COMB)
	m.set_voxel(Vector3i(-2, 5, 0), coat * 0.7)
	m.set_voxel(Vector3i(0, 5, 0), coat * 0.7)
	m.set_voxel(Vector3i(-1, 3, 2), pale)
	m.set_voxel(Vector3i(-1, 4, 1), pale)
	m.set_voxel(Vector3i(-2, 4, 1), HOLE)
	m.set_voxel(Vector3i(0, 4, 1), HOLE)
	return m


## A kitten sitting: a round head as big as its body, its ears up, its tail round its paws.
static func kitten() -> VoxelModel:
	var m := VoxelModel.new()
	var coat := Color(0.6, 0.58, 0.55)
	var dark := Color(0.38, 0.37, 0.36)
	var pale := Color(0.94, 0.92, 0.87)
	_box(m, Vector3i(-2, 0, -2), Vector3i(1, 3, 1), coat)
	m.set_voxel(Vector3i(-1, 2, -2), dark)
	_box(m, Vector3i(-1, 0, 0), Vector3i(0, 2, 1), pale)
	m.set_voxel(Vector3i(1, 0, -1), dark)
	m.set_voxel(Vector3i(1, 0, 0), coat)
	_box(m, Vector3i(-2, 3, -1), Vector3i(1, 5, 1), coat)
	m.set_voxel(Vector3i(-2, 5, 0), dark)
	m.set_voxel(Vector3i(0, 5, 0), dark)
	m.set_voxel(Vector3i(-1, 3, 0), pale)
	m.set_voxel(Vector3i(-2, 4, 0), Color(0.62, 0.7, 0.24))
	m.set_voxel(Vector3i(0, 4, 0), Color(0.62, 0.7, 0.24))
	return m


## A mouse a cat caught, on its side.
static func mouse() -> VoxelModel:
	var m := VoxelModel.new()
	var fur := Color(0.56, 0.52, 0.47)
	_box(m, Vector3i(-1, 0, 0), Vector3i(2, 1, 2), fur)
	_box(m, Vector3i(-1, 1, 0), Vector3i(1, 2, 2), fur * 1.08)
	m.set_voxel(Vector3i(2, 0, 0), fur * 1.05)
	m.set_voxel(Vector3i(1, 1, 0), Color(0.79, 0.6, 0.56))
	for x in range(-4, -1):
		m.set_voxel(Vector3i(x, 0, 1 if x > -4 else 0), Color(0.72, 0.54, 0.5))
	return m


static func _box(m: VoxelModel, a: Vector3i, b: Vector3i, c: Color) -> void:
	for y in range(a.y, b.y):
		for z in range(a.z, b.z):
			for x in range(a.x, b.x):
				m.set_voxel(Vector3i(x, y, z), c)


## A feeder two cells long: a trough of planks on two end boards, open at the top, its long sides leaning out;
## `feed` in it: "" nothing, "grain", "hay" (heaped over the rim).
static func feeder(feed := "") -> VoxelModel:
	var m := VoxelModel.new()
	# The end boards, down to the ground.
	for x in [0, 15]:
		for y in range(0, 6):
			var lo := 2 if y < 3 else 1
			for z in range(lo, 8 - lo):
				m.set_voxel(Vector3i(x, y, z), PLANK_DARK if y < 5 else PLANK_MID)
		for y in range(0, 1):
			for z in [1, 6]:
				m.set_voxel(Vector3i(x, y, z), POST)
	# The floor and the two long sides, a seam at every fifth voxel of the front board.
	for x in range(1, 15):
		for z in range(2, 6):
			m.set_voxel(Vector3i(x, 2, z), PLANK_DARK)
		for y in [3, 4]:
			m.set_voxel(Vector3i(x, y, 1), PLANK_MID if y == 3 else PLANK)
			m.set_voxel(Vector3i(x, y, 6), PLANK_MID if y == 3 else PLANK)
	for y in [3, 4]:
		for x in [5, 10]:
			m.set_voxel(Vector3i(x, y, 6), PLANK_MID if y == 4 else PLANK_DARK)
	if feed == "grain":
		for x in range(1, 15):
			for z in range(2, 6):
				m.set_voxel(Vector3i(x, 3, z), GRAIN_DARK)
				var c := GRAIN if (x * 3 + z * 5) % 7 > 1 else GRAIN_DARK
				if x > 1 and x < 14 and (z in [3, 4] or (x + z) % 3 > 0):
					m.set_voxel(Vector3i(x, 4, z), c)
	elif feed == "hay":
		for x in range(1, 15):
			for z in range(2, 6):
				m.set_voxel(Vector3i(x, 3, z), HAY_DARK)
				m.set_voxel(Vector3i(x, 4, z), HAY if (x + z * 2) % 3 > 0 else HAY_DARK)
				if x > 1 and x < 14 and (x * 5 + z * 3) % 7 > 2:
					m.set_voxel(Vector3i(x, 5, z), HAY if (x * 2 + z) % 5 > 1 else HAY_DARK)
		for x in [3, 8, 12]:
			m.set_voxel(Vector3i(x, 4, 7), HAY)
			m.set_voxel(Vector3i(x + 1, 3, 7), HAY_DARK)
	return m


## A waterer two cells long: a log hollowed out, its cut ends showing their rings, on two short sleepers;
## `full` with water standing under its rim.
static func waterer(full := false) -> VoxelModel:
	var m := VoxelModel.new()
	for x in [2, 3, 12, 13]:
		for z in range(0, 8):
			m.set_voxel(Vector3i(x, 0, z), POST)
	for x in 16:
		for y in range(1, 6):
			for z in 8:
				var d := Vector2(y + 0.5 - 4.6, z + 0.5 - 4.0).length()
				if d > 3.9:
					continue
				var hollow: bool = x > 1 and x < 14 and y > 2 and z > 1 and z < 6
				if hollow:
					continue
				var c := BARK if (x * 3 + y * 5) % 7 > 1 else BARK_DARK
				if x == 0 or x == 15:
					c = CUT if d > 1.6 and d < 3.0 else CUT_RING
					if d >= 3.0:
						c = BARK
				elif y == 5:
					# The rim, cut flat: pale wood.
					c = CUT if (x + z) % 5 > 0 else CUT_RING
				elif y == 2 and z > 1 and z < 6:
					c = PLANK_DARK
				m.set_voxel(Vector3i(x, y, z), c)
	if full:
		for x in range(2, 14):
			for z in range(2, 6):
				for y in [3, 4]:
					m.set_voxel(Vector3i(x, y, z), WATER * (1.25 if (x == 4 or x == 5) and z == 2 or x == 10 and z == 3 else 1.0))
	return m


## A nest on one cell: a low box of boards full of straw, a hollow in its middle, `eggs` in it (up to three).
static func nest(eggs := 0) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		for z in range(1, 8):
			for x in 8:
				var rim: bool = x == 0 or x == 7 or z == 1 or z == 7
				if rim:
					var c := PLANK if y == 2 else (PLANK_MID if y == 1 else PLANK_DARK)
					if y == 2 and (x == 0 or x == 7) and (z == 1 or z == 7):
						c = PLANK_DARK
					m.set_voxel(Vector3i(x, y, z), c)
				elif y == 0:
					m.set_voxel(Vector3i(x, y, z), STRAW_DARK)
				elif y == 1:
					m.set_voxel(Vector3i(x, y, z), STRAW_MID if (x * 3 + z * 5) % 7 > 2 else STRAW_DARK)
				elif x == 1 or x == 6 or z == 2 or z == 6:
					# The straw heaped up round the hollow.
					if (x * 5 + z * 3) % 7 > 0:
						m.set_voxel(Vector3i(x, y, z), STRAW if (x + z) % 3 > 0 else STRAW_MID)
	for p: Vector3i in [Vector3i(2, 1, 8), Vector3i(5, 2, 8), Vector3i(0, 3, 3), Vector3i(7, 3, 5)]:
		if p.z < 8:
			m.set_voxel(p, STRAW)
	# The eggs stand in the hollow, two voxels wide and high, the third in front of the two.
	var spots := [Vector2i(3, 4), Vector2i(1, 4), Vector2i(5, 4)] if eggs < 3 else [Vector2i(3, 5), Vector2i(1, 3), Vector2i(5, 3)]
	if eggs == 2:
		spots = [Vector2i(2, 5), Vector2i(4, 4)]
	for i in mini(eggs, 3):
		var c := EGG_BROWN if i == 1 else EGG
		for dx in 2:
			for y in [2, 3]:
				m.set_voxel(Vector3i(spots[i].x + dx, y, spots[i].y), c * (1.0 if y == 3 else 0.95))
	return m


## The first coop, a hut on two by two cells: walls of withes woven round stakes, a low doorway to the south, straw on
## its floor and a thatched roof, its ridge west to east.
static func coop_hut() -> VoxelModel:
	var m := VoxelModel.new()
	var withe := Color(0.66, 0.49, 0.3)
	var withe_dark := Color(0.47, 0.33, 0.2)
	var stake := Color(0.34, 0.23, 0.14)
	var n := 16
	var wall := 9
	# The straw floor.
	for z in range(2, 15):
		for x in range(2, 14):
			m.set_voxel(Vector3i(x, 0, z), STRAW_MID if (x * 3 + z) % 5 > 0 else STRAW_DARK)
	# The walls: withes in and out round stakes at every third voxel.
	for y in range(0, wall):
		for i in range(1, n - 1):
			for side in 4:
				var p := [Vector3i(i, y, 1), Vector3i(i, y, n - 2), Vector3i(1, y, i), Vector3i(n - 2, y, i)][side] as Vector3i
				if side == 1 and i >= 5 and i <= 10 and y < 7:
					continue
				var c := withe if (i / 2 + y) % 2 == 0 else withe_dark
				if i % 4 == 1 and (i / 2 + y) % 2 == 1:
					c = stake
				m.set_voxel(p, c)
	# The doorway: its posts and lintel, the dark inside behind it.
	for y in range(0, 8):
		m.set_voxel(Vector3i(4, y, n - 2), stake)
		m.set_voxel(Vector3i(11, y, n - 2), stake)
	for x in range(4, 12):
		m.set_voxel(Vector3i(x, 7, n - 2), PLANK_MID)
	for x in range(5, 11):
		for y in range(1, 7):
			m.set_voxel(Vector3i(x, y, n - 5), HOLE)
	# The gables of withes under the roof.
	for z in range(1, n - 1):
		for y in range(wall, _slope_y(mini(z, n - 1 - z), wall - 1, 5, n / 2)):
			for x in [1, n - 2]:
				m.set_voxel(Vector3i(x, y, z), withe_dark if (z + y) % 2 == 0 else withe)
	_thatch(m, n, n, wall - 1, 5)
	return m


## The height of a roof's sheet `i` voxels in from its eaves (of `half` to the ridge), from `low`, rising `rise` in all.
static func _slope_y(i: int, low: int, rise: int, half: int) -> int:
	return low + roundi(float(i) * rise / (half - 1))


## A thatched roof over `w` by `d` voxels, its eaves at height `low`, its ridge west to east `rise` higher: courses of
## straw, each with a dark ragged edge, the ridge bound with a roll held by crossed sticks.
static func _thatch(m: VoxelModel, w: int, d: int, low: int, rise: int) -> void:
	var half := d / 2
	for z in d:
		var i := mini(z, d - 1 - z)
		var y := _slope_y(i, low, rise, half)
		for x in w:
			var c := STRAW
			var ragged := (x * 5 + i * 3) % 7
			if i % 4 == 0:
				c = STRAW_DARK if ragged > 1 else STRAW_MID
			elif i % 4 == 1:
				c = STRAW_MID if ragged > 3 else STRAW
			elif (x * 3 + i * 5) % 11 == 0:
				c = STRAW_MID
			m.set_voxel(Vector3i(x, y, z), c)
			m.set_voxel(Vector3i(x, y - 1, z), STRAW_DARK if i == 0 else c)
			if i == 0 and ragged in [0, 3, 5]:
				m.set_voxel(Vector3i(x, y - 2, z), STRAW_MID)
	var top := low + rise + 1
	for x in w:
		for z in [half - 1, half]:
			m.set_voxel(Vector3i(x, top, z), STRAW if x % 5 != 2 else STRAW_DARK)
	for x in [3, w - 5]:
		for k in 2:
			m.set_voxel(Vector3i(x + k, top + 1, half - 1 + k), POST)
			m.set_voxel(Vector3i(x + 1 - k, top + 1, half - 1 + k), POST)
		m.set_voxel(Vector3i(x - 1, top, half + 1), POST)
		m.set_voxel(Vector3i(x + 2, top, half + 1), POST)


## The bigger coop on three by three cells: a house of planks on four legs, a doorway to the south with a ramp of slats
## down to the ground, a small window, a nesting box with a lid on its east side, a roof of shingles, its ridge west to east.
static func coop_house() -> VoxelModel:
	var m := VoxelModel.new()
	var wall := Color(0.72, 0.5, 0.31)
	var wall_dark := Color(0.6, 0.4, 0.24)
	var trim := Color(0.9, 0.78, 0.56)
	var roof := Color(0.5, 0.3, 0.23)
	var roof_lit := Color(0.62, 0.38, 0.28)
	var roof_dark := Color(0.36, 0.21, 0.17)
	var x0 := 1
	var x1 := 19
	var z0 := 1
	var z1 := 15
	var y0 := 3
	var y1 := 14
	var rise := 5
	# The legs and the floor.
	for y in range(0, y0):
		for x in [x0, x0 + 1, x1 - 2, x1 - 1]:
			for z in [z0, z0 + 1, z1 - 2, z1 - 1]:
				m.set_voxel(Vector3i(x, y, z), POST if x in [x0, x1 - 1] else PLANK_DARK)
	_box(m, Vector3i(x0, y0, z0), Vector3i(x1, y0 + 1, z1), PLANK_DARK)
	# The walls: upright planks, pale posts at the corners.
	for y in range(y0 + 1, y1):
		for x in range(x0, x1):
			for z in [z0, z1 - 1]:
				var c := wall_dark if x % 3 == 0 else wall
				if x == x0 or x == x1 - 1:
					c = trim
				m.set_voxel(Vector3i(x, y, z), c)
		for z in range(z0 + 1, z1 - 1):
			for x in [x0, x1 - 1]:
				m.set_voxel(Vector3i(x, y, z), wall_dark if z % 3 == 0 else wall)
	# The gables under the roof.
	for z in range(z0, z1):
		for y in range(y1, _slope_y(mini(z, 15 - z), y1 - 1, rise, 8)):
			for x in [x0, x1 - 1]:
				m.set_voxel(Vector3i(x, y, z), wall_dark if z % 3 == 0 else wall)
	# The doorway in its pale frame, dark inside, straw on the sill.
	for x in range(3, 11):
		for y in range(y0 + 1, y1 - 2):
			if x == 3 or x == 10 or y == y1 - 3:
				m.set_voxel(Vector3i(x, y, z1 - 1), trim)
			else:
				m.voxels.erase(Vector3i(x, y, z1 - 1))
				m.set_voxel(Vector3i(x, y, z1 - 4), HOLE)
	for x in range(4, 10):
		for z in range(z1 - 2, z1):
			m.set_voxel(Vector3i(x, y0 + 1, z), STRAW if (x + z) % 3 > 0 else STRAW_MID)
	# The window: two dark panes in a pale frame.
	for x in range(12, 17):
		for y in range(6, 11):
			var frame: bool = x == 12 or x == 16 or y == 6 or y == 10 or x == 14
			m.set_voxel(Vector3i(x, y, z1 - 1), trim if frame else HOLE)
	# The ramp down to the ground, a slat across it at every other voxel.
	for i in range(0, 8):
		var y := y0 - (i + 1) / 2
		for x in range(4, 10):
			m.set_voxel(Vector3i(x, maxi(y, 0), z1 + i), PLANK if i % 2 == 0 else PLANK_DARK)
	# The nesting box on the east side under its slanting lid.
	for y in range(y0 + 2, y0 + 7):
		for z in range(4, 13):
			for x in range(x1, x1 + 4):
				if x == x1 + 3 or z == 4 or z == 12 or y == y0 + 2:
					m.set_voxel(Vector3i(x, y, z), wall_dark if (z + x) % 3 == 0 else wall)
	for z in range(3, 14):
		for i in 5:
			m.set_voxel(Vector3i(x1 + i, y0 + 8 - (i + 1) / 2, z), roof_dark if z == 3 or z == 13 or i == 4 else (roof_lit if z % 3 > 0 else roof))
	# The roof: rows of shingles two voxels deep, the lower edge of each dark, a pale ridge.
	for z in range(0, 16):
		var i := mini(z, 15 - z)
		var y := _slope_y(i, y1 - 1, rise, 8)
		for x in range(0, x1 + 1):
			var joint := (x + (i / 2) * 2) % 4 == 0
			var c := roof_dark if i % 2 == 0 else roof_lit
			if joint:
				c = roof if i % 2 == 0 else roof_dark
			elif i % 2 == 1 and (x * 5 + i * 7) % 9 == 0:
				c = roof
			m.set_voxel(Vector3i(x, y, z), c)
			m.set_voxel(Vector3i(x, y - 1, z), c)
	for x in range(0, x1 + 1):
		for z in [7, 8]:
			m.set_voxel(Vector3i(x, y1 + rise, z), PLANK_MID if x % 5 > 0 else PLANK_DARK)
	return m


## Droppings with straw, a heap that grows (an item's `heap_models`): `size` 1 a clod, 2 a heap, 3 a big one. Of round
## lumps, so it reads from any side: a thing lying is turned as it falls.
static func manure(size: int) -> VoxelModel:
	var m := VoxelModel.new()
	match size:
		1:
			_lump(m, Vector2(0.0, 0.0), 2.6, 2.0, DUNG)
			_specks(m, 3, 0.4)
			_lay_straws(m, [[-2, 1, true, 2]], [[1, -2, false, 2]])
		2:
			_lump(m, Vector2(0.0, 0.0), 4.6, 2.6, DUNG)
			_lump(m, Vector2(-2.8, 1.8), 2.4, 1.6, DUNG_DARK)
			_lump(m, Vector2(3.0, -0.8), 2.6, 2.0, DUNG_DARK)
			_lump(m, Vector2(0.2, -0.6), 2.6, 1.4, DUNG, 2)
			_specks(m, 5, 0.26)
			_lay_straws(m, [[-4, 3, true, 3], [0, 2, true, 3], [-2, -1, false, 2]], [[3, 1, false, 3], [4, -3, true, 2], [-5, -1, false, 2]])
		_:
			_lump(m, Vector2(0.0, 0.0), 6.4, 3.2, DUNG)
			_lump(m, Vector2(-4.4, 1.0), 3.0, 2.2, DUNG_DARK)
			_lump(m, Vector2(4.4, 0.4), 3.0, 2.2, DUNG_DARK)
			_lump(m, Vector2(0.8, -4.2), 3.2, 2.4, DUNG_DARK)
			_lump(m, Vector2(-0.4, 4.4), 3.0, 1.8, DUNG_DARK)
			_lump(m, Vector2(-1.4, -0.6), 3.4, 1.8, DUNG, 2)
			_lump(m, Vector2(2.2, 0.6), 2.6, 1.4, DUNG, 2)
			_lump(m, Vector2(-1.0, -0.8), 1.8, 1.0, DUNG_LIGHT, 4)
			_specks(m, 7, 0.22)
			_lay_straws(m, [[-6, 3, true, 3], [-1, 5, true, 4], [6, 0, false, 3], [-3, 1, true, 3], [2, 2, false, 2], [-4, -4, true, 2]],
				[[4, 4, true, 2], [1, -2, true, 3], [-7, -1, false, 3], [4, -4, false, 2]])
	return m


## Droppings put on a bed (Props.show_fed), as the compost's crumbs (VoxelFurnitureArt.compost_crumbs): light brown
## clods and much straw between the crop's two rows, where compost is near-black.
static func manure_crumbs() -> VoxelModel:
	var m := VoxelModel.new()
	for p: Vector3i in [Vector3i(-4, 0, -4), Vector3i(-3, 0, -4), Vector3i(-3, 0, -3), Vector3i(0, 0, -4), Vector3i(1, 0, -4), Vector3i(1, 0, -3),
			Vector3i(-4, 0, 0), Vector3i(-4, 0, 1), Vector3i(-1, 0, -1), Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, 0, 0), Vector3i(0, 1, 0),
			Vector3i(3, 0, 0), Vector3i(3, 0, 1), Vector3i(-3, 0, 3), Vector3i(-1, 0, 3), Vector3i(2, 0, 3), Vector3i(3, 0, 3)]:
		m.set_voxel(p, DUNG_LIGHT if posmod(p.x * 3 + p.z, 4) != 0 else DUNG)
	for p: Vector3i in [Vector3i(-2, 0, 0), Vector3i(-2, 0, 1), Vector3i(3, 0, -4), Vector3i(3, 0, -3), Vector3i(0, 0, 3), Vector3i(1, 0, 3), Vector3i(1, 0, 1)]:
		m.set_voxel(p, DUNG_STRAW)
	return m


## A round lump of a heap with its middle over `at`, `r` voxels wide each way and `high`, standing at height `y0`.
static func _lump(m: VoxelModel, at: Vector2, r: float, high: float, base: Color, y0 := 0) -> void:
	for y in ceili(high):
		var here := r * sqrt(maxf(0.0, 1.0 - pow((y + 0.35) / high, 2.0)))
		for x in range(floori(at.x - r) - 1, ceili(at.x + r) + 1):
			for z in range(floori(at.y - r) - 1, ceili(at.y + r) + 1):
				if Vector2(x + 0.5 - at.x, z + 0.5 - at.y).length() <= here:
					m.set_voxel(Vector3i(x, y + y0, z), base)


## Turns the share `share` of the droppings' voxels a tone lighter or darker, by a noise of its own for each `seed`.
static func _specks(m: VoxelModel, seed: int, share: float) -> void:
	for p: Vector3i in m.voxels.keys():
		var n := posmod(hash(Vector4i(p.x, p.y, p.z, seed)), 100) / 100.0
		if n < share:
			m.set_voxel(p, DUNG_LIGHT if n < share * 0.5 else DUNG_DARK)


## Straws lying on the droppings and by them, bright ones and `dim` ones: each [x, z, along x (else z), voxels long].
static func _lay_straws(m: VoxelModel, bright: Array, dim: Array) -> void:
	for straw: Array in bright + dim:
		for i: int in straw[3]:
			var x: int = straw[0] + (i if straw[2] else 0)
			var z: int = straw[1] + (0 if straw[2] else i)
			var y := 12
			while y > 0 and not m.voxels.has(Vector3i(x, y, z)):
				y -= 1
			m.set_voxel(Vector3i(x, y, z), DUNG_STRAW if straw in bright else DUNG_STRAW_DIM)
