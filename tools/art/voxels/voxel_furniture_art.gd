extends RefCounted
## Voxel models of the furniture of the "Furniture" bundle made of stone and iron, and
## the small interior things (a chair, a bench, a hide rug, a brine tub, a brick stove, a
## hide, a frame and a wreath for a wall). Called by `VoxelArt.prop`; one cell is 8 voxels,
## the front to the south (z grows to the viewer), the bed's head to the west.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.64, 0.47, 0.29)
const WOOD_DARK := Color(0.42, 0.29, 0.17)
const STONE := Color(0.6, 0.6, 0.62)
const STONE_DARK := Color(0.42, 0.42, 0.45)
const IRON := Color(0.34, 0.36, 0.41)
const IRON_LIGHT := Color(0.5, 0.53, 0.58)
const CANVAS := Color(0.86, 0.82, 0.7)
const RED := Color(0.62, 0.25, 0.2)
const BLUE := Color(0.3, 0.38, 0.52)


static func prop(model: String):
	match model:
		"wooden_chair":
			return chair(WOOD, WOOD_DARK, false)
		"iron_chair":
			return chair(IRON, IRON_LIGHT, true)
		"wooden_bench":
			return bench(WOOD, WOOD_DARK, false)
		"stone_bench":
			return bench(STONE, STONE_DARK, true)
		"hide_rug":
			return hide_rug()
		"pillow":
			return pillow()
		"brine_tub":
			return brine_tub()
		"fermenting_barrel":
			return fermenting_barrel()
		"quern":
			return quern()
		"compost_bin":
			return compost_bin()
		"brick_stove":
			return brick_stove()
		"wall_hide":
			return wall_hide()
		"mirror_bronze", "mirror_silver", "mirror_glass", "mirror_obsidian":
			return mirror(model)
		"flower_frame":
			return flower_frame()
		"door_wreath":
			return door_wreath()
		"stone_bed":
			return bed(STONE, STONE_DARK, BLUE, true)
		"iron_bed":
			return bed(IRON, IRON_LIGHT, RED, false)
		"stone_table":
			return stone_table()
		"iron_safe":
			return iron_safe()
		"bookcase":
			return bookcase(1)
		"wide_bookcase":
			return bookcase(2)
		"wall_shelf":
			return wall_shelf()
		"note_board":
			return note_board(true)
		"wall_note_board":
			return note_board(false)
		"log_hive":
			return log_hive()
		"frame_hive":
			return frame_hive()
	return null


static func _box(m: VoxelModel, a: Vector3i, b: Vector3i, c: Color, shade := true) -> void:
	for y in range(a.y, b.y):
		for z in range(a.z, b.z):
			for x in range(a.x, b.x):
				var k := 1.0
				if shade:
					k = 1.08 if y == b.y - 1 else (0.92 if (x + z + y) % 5 == 0 else 1.0)
				m.set_voxel(Vector3i(x, y, z), c * k)


## A chair on one cell facing south: a seat half a cell high on four legs, a back at the north edge of two
## posts and two rails; the iron one has bars and a red cushion.
static func chair(body: Color, dark: Color, metal: bool) -> VoxelModel:
	var m := VoxelModel.new()
	for p: Vector2i in [Vector2i(1, 1), Vector2i(6, 1), Vector2i(1, 6), Vector2i(6, 6)]:
		_box(m, Vector3i(p.x, 0, p.y), Vector3i(p.x + 1, 3, p.y + 1), dark)
	_box(m, Vector3i(1, 3, 1), Vector3i(7, 4, 7), body)
	if metal:
		_box(m, Vector3i(2, 4, 2), Vector3i(6, 5, 6), RED)
	for y in range(4, 9):
		for x in [1, 6]:
			m.set_voxel(Vector3i(x, y, 1), dark)
	if metal:
		for y in range(5, 9):
			for x in [2, 4, 5]:
				m.set_voxel(Vector3i(x if x != 4 else 3, y, 1), body * 0.9)
		for x in range(1, 7):
			m.set_voxel(Vector3i(x, 8, 1), body)
	else:
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 5, 1), body)
			m.set_voxel(Vector3i(x, 7, 1), body * 1.08)
	return m


## A bench on two cells long, one deep: a thick seat on legs (wooden planks) or on two blocks (stone).
static func bench(body: Color, dark: Color, solid: bool) -> VoxelModel:
	var m := VoxelModel.new()
	if solid:
		_box(m, Vector3i(2, 0, 1), Vector3i(5, 3, 7), dark)
		_box(m, Vector3i(11, 0, 1), Vector3i(14, 3, 7), dark)
		_box(m, Vector3i(0, 3, 0), Vector3i(16, 5, 8), body)
	else:
		for x in [1, 14]:
			_box(m, Vector3i(x, 0, 1), Vector3i(x + 1, 3, 7), dark)
		_box(m, Vector3i(0, 3, 1), Vector3i(16, 4, 7), body)
		for x in range(0, 16, 4):
			for z in range(1, 7):
				m.set_voxel(Vector3i(x, 3, z), body * 0.85)
	return m


## A hide laid out on two by two cells, one voxel thick: a body, four legs, a head and a tail, a lighter
## belly, dark patches.
static func hide_rug() -> VoxelModel:
	var m := VoxelModel.new()
	var fur := Color(0.5, 0.36, 0.22)
	var pale := Color(0.68, 0.55, 0.38)
	var dark := Color(0.34, 0.24, 0.15)
	for z in range(0, 16):
		for x in range(0, 16):
			var u := (x - 8.0 + 0.5) / 5.5
			var v := (z - 8.0 + 0.5) / 4.6
			var inside := u * u + v * v <= 1.0
			# Legs at the four corners, a head at the south-east and a tail at the north-west.
			if (x in [2, 3] or x in [12, 13]) and (z in [2, 3, 4, 12, 13, 14]):
				inside = true
			if x >= 12 and x <= 14 and z >= 7 and z <= 9 and x != 12:
				inside = true
			if x == 1 and z in [8, 9]:
				inside = true
			if not inside:
				continue
			var c := fur
			if u * u + v * v < 0.35:
				c = pale
			if (x * 7 + z * 3) % 11 == 0:
				c = dark
			m.set_voxel(Vector3i(x, 0, z), c)
	return m


## A floor cushion stuffed with feathers on one cell: plump, its corners rounded, a braid of two tones sewn round its
## edge and one tuft drawn in at the middle.
static func pillow() -> VoxelModel:
	const HIGH := ["........", ".222222.", "23333332", "23333332", "23333332", "23333332", "23333332", ".222222."]
	var cloth := Color(0.86, 0.82, 0.71)
	var m := VoxelModel.new()
	for z in 8:
		for x in 8:
			var n := int(HIGH[z][x]) if HIGH[z][x] != "." else 0
			for y in n:
				var k := 0.72
				if n == 2 and y == 1:
					k = 0.8 if (x + z) % 2 == 1 else 0.97
				elif y == 1:
					k = 0.92
				elif y == 2:
					# The light lies on the side turned to it.
					k = 1.08 if x + z <= 6 else 1.0
				m.set_voxel(Vector3i(x, y, z), cloth * k)
	for x in [3, 4]:
		m.set_voxel(Vector3i(x, 2, 4), cloth * 0.8)
	return m


## A brine tub on one cell: a wide low tub of staves with a salt rim, a round wooden lid with a stone on it.
static func brine_tub() -> VoxelModel:
	var m := VoxelModel.new()
	var hoop := Color(0.3, 0.26, 0.22)
	for y in 5:
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > 3.9:
					continue
				var c := WOOD * (0.86 if (x + z * 3) % 4 == 0 else 1.0)
				if y == 1 or y == 3:
					c = hoop
				if y == 4:
					c = Color(0.9, 0.9, 0.86) if d > 3.0 else WOOD * (1.1 if x % 3 else 0.9)
				m.set_voxel(Vector3i(x, y, z), c)
	for z in range(3, 5):
		for x in range(3, 5):
			m.set_voxel(Vector3i(x, 5, z), STONE)
	m.set_voxel(Vector3i(3, 6, 3), STONE * 1.1)
	m.set_voxel(Vector3i(4, 6, 4), STONE * 1.1)
	return m


## A fermenting barrel on one cell (the "Fermenting" bundle of "Plants"): a tall barrel of staves, wider in the
## middle, on three pale willow hoops; a lid of planks with a grey stone on it, a wooden tap at the front low down.
static func fermenting_barrel() -> VoxelModel:
	var m := VoxelModel.new()
	var hoop := Color(0.4, 0.33, 0.22)
	for y in 10:
		var r := 3.7 if y >= 3 and y <= 6 else (3.4 if y >= 1 and y <= 8 else 3.1)
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > r:
					continue
				var c := WOOD * (0.84 if (x + z * 3) % 4 == 0 else 0.94)
				if y == 1 or y == 5 or y == 8:
					c = hoop
				if y == 9:
					c = WOOD * (1.12 if x % 3 != 0 else 0.86)
				m.set_voxel(Vector3i(x, y, z), c)
	for z in range(3, 6):
		for x in range(2, 5):
			m.set_voxel(Vector3i(x, 10, z), STONE * (0.9 if (x + z) % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(3, 11, 4), STONE * 1.1)
	m.set_voxel(Vector3i(4, 2, 7), WOOD_DARK)
	return m


## A hand quern on one cell: a plank board, on it the wide bed stone and the runner stone over it, low round
## slabs with a dark seam between; a feed eye in the runner with grain in it, a wooden handle
## standing near its rim, a little flour spilled on the board in front.
static func quern() -> VoxelModel:
	var m := VoxelModel.new()
	var board := WOOD * 0.95
	var flour := Color(0.92, 0.89, 0.8)
	var grain := Color(0.82, 0.66, 0.36)
	for z in 8:
		for x in 8:
			m.set_voxel(Vector3i(x, 0, z), board * (0.84 if z == 2 or z == 5 else (0.94 if (x * 5 + z) % 7 == 0 else 1.0)))
	for y in range(1, 5):
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > (3.95 if y < 3 else 3.7):
					continue
				var c := STONE * (0.9 if (x * 3 + z + y) % 5 == 0 else 1.0)
				if y == 1:
					c *= 0.9
				elif y == 2:
					if d > 3.3:
						c = STONE_DARK * 0.85
				elif y == 4:
					c *= 1.1
					if d < 1.2:
						c = grain * (1.1 if (x + z) % 2 else 0.95)
				m.set_voxel(Vector3i(x, y, z), c)
	for y in range(5, 8):
		m.set_voxel(Vector3i(6, y, 4), WOOD_DARK if y < 7 else WOOD)
	for p: Vector3i in [Vector3i(0, 1, 7), Vector3i(1, 1, 7), Vector3i(6, 1, 7), Vector3i(7, 1, 7), Vector3i(7, 1, 6)]:
		m.set_voxel(p, flour)
	return m


## A compost bin on one cell in flat tones lit from the west: four corner stakes standing a voxel over the walls, two
## rows of planks a side with a gap between them where the dark mass inside shows, the west side lit, the east one
## shaded; inside a heap of dark compost humped over the rim, its west side lighter, a few flecks of green and straw.
static func compost_bin() -> VoxelModel:
	var m := VoxelModel.new()
	var lit := Color(0.72, 0.54, 0.33)
	var wood := Color(0.6, 0.43, 0.26)
	var shade := Color(0.44, 0.31, 0.18)
	var post := Color(0.36, 0.25, 0.14)
	var mass := Color(0.3, 0.21, 0.13)
	var crumb := Color(0.37, 0.27, 0.17)
	var green := Color(0.36, 0.48, 0.22)
	var straw := Color(0.66, 0.57, 0.34)
	# The mass inside, up to the walls' top.
	for y in range(0, 4):
		for z in range(1, 7):
			for x in range(1, 7):
				m.set_voxel(Vector3i(x, y, z), mass)
	# The walls: planks at 0-1 and 3, a gap at 2 where the mass shows; each side its own tone.
	for y in [0, 1, 3]:
		for i in range(1, 7):
			var seam: bool = y == 1
			m.set_voxel(Vector3i(0, y, i), lit if not seam else wood)
			m.set_voxel(Vector3i(7, y, i), shade if not seam else post)
			m.set_voxel(Vector3i(i, y, 7), wood if not seam else shade)
			m.set_voxel(Vector3i(i, y, 0), shade)
	# The stakes at the corners, a voxel over the walls.
	for x in [0, 7]:
		for z in [0, 7]:
			for y in range(0, 5):
				m.set_voxel(Vector3i(x, y, z), post if x == 7 or y == 4 else shade)
	# The heap humped over the rim, its lit west side lighter, a few flecks.
	for z in range(1, 7):
		for x in range(1, 7):
			var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
			if d < 2.9:
				m.set_voxel(Vector3i(x, 4, z), crumb if x < 4 else mass)
			if d < 1.5:
				m.set_voxel(Vector3i(x, 5, z), crumb if x < 4 else mass)
	m.set_voxel(Vector3i(2, 4, 3), green)
	m.set_voxel(Vector3i(5, 4, 5), green)
	m.set_voxel(Vector3i(4, 5, 3), straw)
	m.set_voxel(Vector3i(3, 4, 5), straw)
	return m


## A handful of compost lying on the ground: a low dark heap, a fleck of green and of straw.
static func compost_heap() -> VoxelModel:
	var m := VoxelModel.new()
	var mass := Color(0.22, 0.16, 0.1)
	var crumb := Color(0.31, 0.22, 0.14)
	for x in range(-2, 2):
		for z in range(-2, 2):
			if absi(x * 2 + 1) + absi(z * 2 + 1) <= 6:
				m.set_voxel(Vector3i(x, 0, z), crumb if (x + z) % 2 == 0 else mass)
	for x in range(-1, 1):
		for z in range(-1, 1):
			m.set_voxel(Vector3i(x, 1, z), mass if x == z else crumb)
	m.set_voxel(Vector3i(-2, 0, 0), Color(0.38, 0.54, 0.22))
	m.set_voxel(Vector3i(0, 1, -1), Color(0.76, 0.66, 0.38))
	return m


## Compost put on a bed (Props.show_fed): crumbs a voxel high scattered over the bed's 8 by 8 voxels between the
## crop's two rows (at -2 and 2 each way), near-black and dark with a few flecks of straw and green, so a fertilised
## bed reads darker and speckled beside a bare one.
static func compost_crumbs() -> VoxelModel:
	var m := VoxelModel.new()
	var black := Color(0.13, 0.09, 0.06)
	var dark := Color(0.2, 0.14, 0.09)
	var straw := Color(0.74, 0.64, 0.37)
	var green := Color(0.4, 0.55, 0.23)
	for p: Vector3i in [Vector3i(-4, 0, -4), Vector3i(-3, 0, -4), Vector3i(0, 0, -4), Vector3i(1, 0, -3), Vector3i(3, 0, -4),
			Vector3i(-4, 0, 0), Vector3i(-1, 0, -1), Vector3i(0, 0, -1), Vector3i(0, 0, 0), Vector3i(-1, 0, 1), Vector3i(3, 0, 0), Vector3i(3, 0, 1),
			Vector3i(-4, 0, 3), Vector3i(-3, 0, 3), Vector3i(0, 0, 3), Vector3i(1, 0, 3), Vector3i(3, 0, 3)]:
		m.set_voxel(p, black if (p.x + p.z) % 2 == 0 else dark)
	m.set_voxel(Vector3i(-1, 0, 0), straw)
	m.set_voxel(Vector3i(1, 0, -4), straw)
	m.set_voxel(Vector3i(-4, 0, 1), straw)
	m.set_voxel(Vector3i(0, 1, 0), dark)
	m.set_voxel(Vector3i(2, 0, 3), green)
	m.set_voxel(Vector3i(-3, 0, -3), green)
	return m


## Volcanic ash strewn on a bed (Props.show_fed), as compost_crumbs: a pale grey dust between the crop's two rows, so a
## bed fed with ash reads light where one with compost reads dark.
static func ash_crumbs() -> VoxelModel:
	var m := VoxelModel.new()
	var pale := Color(0.72, 0.7, 0.67)
	var grey := Color(0.55, 0.53, 0.51)
	for p: Vector3i in [Vector3i(-4, 0, -4), Vector3i(-3, 0, -4), Vector3i(-1, 0, -4), Vector3i(0, 0, -4), Vector3i(1, 0, -3), Vector3i(3, 0, -4),
			Vector3i(-4, 0, 0), Vector3i(-3, 0, -1), Vector3i(-1, 0, -1), Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, 0, 0),
			Vector3i(1, 0, 0), Vector3i(-1, 0, 1), Vector3i(3, 0, 0), Vector3i(3, 0, 1), Vector3i(-4, 0, 3), Vector3i(-3, 0, 3), Vector3i(-1, 0, 3),
			Vector3i(0, 0, 3), Vector3i(1, 0, 3), Vector3i(3, 0, 3), Vector3i(-2, 0, 0), Vector3i(1, 0, -1)]:
		m.set_voxel(p, pale if (p.x * 3 + p.z) % 4 != 0 else grey)
	return m


## Pumice in a bed (Props.show_fed), as compost_crumbs: pale lumps full of holes between the crop's two rows, where
## neither compost nor ash lies.
static func pumice_crumbs() -> VoxelModel:
	var m := VoxelModel.new()
	var pale := Color(0.84, 0.8, 0.73)
	var hole := Color(0.6, 0.56, 0.5)
	for lump: Array in [[Vector3i(2, 0, -1), Vector3i(2, 0, 0), Vector3i(2, 1, 0)], [Vector3i(-2, 0, -4), Vector3i(-2, 0, -3), Vector3i(-2, 1, -4)],
			[Vector3i(-3, 0, 1), Vector3i(-2, 0, 1), Vector3i(-3, 1, 1)], [Vector3i(-2, 0, 3)]]:
		for i in lump.size():
			m.set_voxel(lump[i], hole if i == 1 else pale)
	return m


## A brick stove ("Dutch") on one cell, two cells tall: a brick body with a whitewashed band, an iron firebox
## door and a small ash door on its front, a chimney pipe of iron on top.
static func brick_stove() -> VoxelModel:
	var m := VoxelModel.new()
	var brick := Color(0.66, 0.33, 0.24)
	var mortar := Color(0.74, 0.68, 0.6)
	var white := Color(0.86, 0.84, 0.78)
	for y in 13:
		for z in range(1, 7):
			for x in range(1, 7):
				var c := brick * (0.9 if (x + z + y / 2) % 3 == 0 else 1.0)
				if y % 3 == 2:
					c = mortar * 0.95
				if y >= 9 and y <= 11:
					c = white * (0.95 if (x + y) % 4 == 0 else 1.0)
				if y == 12:
					c = mortar
				m.set_voxel(Vector3i(x, y, z), c)
	# The iron doors on the south face.
	for y in range(5, 9):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, y, 7), IRON_LIGHT if y == 8 or x == 2 else IRON)
	m.set_voxel(Vector3i(4, 6, 7), Color(0.8, 0.7, 0.3))
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 1, 7), IRON)
		m.set_voxel(Vector3i(x, 2, 7), IRON_LIGHT)
	for y in range(13, 16):
		for z in range(3, 5):
			for x in range(3, 5):
				m.set_voxel(Vector3i(x, y, z), IRON * (1.2 if x == 3 else 1.0))
	return m


## A hide stretched on a frame of sticks for a wall: a thin sheet on the cell's north edge, tied with cords at
## the corners, from three voxels over the floor to two cells up.
static func wall_hide() -> VoxelModel:
	var m := VoxelModel.new()
	var fur := Color(0.55, 0.4, 0.25)
	var pale := Color(0.72, 0.6, 0.43)
	for y in range(1, 12):
		for x in range(0, 8):
			var half := 3.5 - 0.5 * absf(y - 6.0) * 0.35 if y > 2 and y < 10 else 2.5
			if absf(x + 0.5 - 4.0) > half + 0.5 and y > 2 and y < 10:
				continue
			var c := fur
			if (x + y * 2) % 5 == 0:
				c = pale
			m.set_voxel(Vector3i(x, y + 3, 1), c)
	for x in range(0, 8):
		m.set_voxel(Vector3i(x, 15, 0), WOOD_DARK)
		m.set_voxel(Vector3i(x, 3, 0), WOOD_DARK)
	for p: Vector2i in [Vector2i(1, 11), Vector2i(6, 11), Vector2i(1, 1), Vector2i(6, 1)]:
		m.set_voxel(Vector3i(p.x, p.y + 3, 0), Color(0.82, 0.72, 0.5))
	return m


## A framed dried flower on the cell's north edge, at the height of the eyes: a plank frame, a pale sheet, a flower
## with a stem.
static func flower_frame() -> VoxelModel:
	var m := VoxelModel.new()
	var paper := Color(0.9, 0.86, 0.74)
	for y in range(6, 14):
		for x in range(1, 7):
			var rim := x == 1 or x == 6 or y == 6 or y == 13
			m.set_voxel(Vector3i(x, y, 1), WOOD_DARK * 1.2 if rim else paper)
	for y in range(7, 11):
		m.set_voxel(Vector3i(3, y, 1), Color(0.35, 0.55, 0.28))
	m.set_voxel(Vector3i(2, 8, 1), Color(0.3, 0.5, 0.25))
	for p: Vector2i in [Vector2i(3, 11), Vector2i(2, 11), Vector2i(4, 11), Vector2i(3, 12)]:
		m.set_voxel(Vector3i(p.x, p.y, 1), Color(0.55, 0.3, 0.6))
	m.set_voxel(Vector3i(3, 11, 1), Color(0.95, 0.8, 0.25))
	return m


## A wreath of fir with berries for a door: a ring six voxels across, one voxel thick, a red bow at the bottom.
static func door_wreath() -> VoxelModel:
	var m := VoxelModel.new()
	for y in range(1, 9):
		for x in range(0, 8):
			var d := Vector2(x + 0.5 - 4.0, y + 0.5 - 4.5).length()
			if d > 3.8 or d < 1.9:
				continue
			var c := Color(0.2, 0.42, 0.24) * (1.15 if (x + y) % 3 == 0 else 1.0)
			if (x * 3 + y) % 7 == 0:
				c = Color(0.75, 0.15, 0.15)
			m.set_voxel(Vector3i(x, y, 1), c)
	m.set_voxel(Vector3i(3, 1, 2), RED)
	m.set_voxel(Vector3i(4, 1, 2), RED)
	m.set_voxel(Vector3i(2, 0, 2), RED * 0.8)
	m.set_voxel(Vector3i(5, 0, 2), RED * 0.8)
	return m


## A bed on two by two cells, the head to the west: a frame, a headboard, a pale mattress, a pillow and a
## blanket on the foot half. Stone: a slab on a plinth; iron: a rail with bars at the head and foot.
static func bed(body: Color, dark: Color, blanket: Color, solid: bool) -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(2, 14):
		for x in range(0, 16):
			var edge := x == 0 or x == 15 or z == 2 or z == 13
			if solid:
				m.set_voxel(Vector3i(x, 0, z), dark)
				m.set_voxel(Vector3i(x, 1, z), body * (1.1 if edge else 1.0))
			else:
				m.set_voxel(Vector3i(x, 0, z), dark if edge else body * 0.8)
				m.set_voxel(Vector3i(x, 1, z), body if edge else CANVAS * 0.92)
	for z in range(3, 13):
		for x in range(1, 15):
			var top := CANVAS * 0.95
			if x >= 8:
				top = blanket * (0.85 if z == 3 or z == 12 else (1.08 if (x + z) % 5 == 0 else 1.0))
			if solid:
				m.set_voxel(Vector3i(x, 2, z), top)
			else:
				m.set_voxel(Vector3i(x, 2, z), top)
	for z in range(4, 12):
		for x in range(2, 5):
			m.set_voxel(Vector3i(x, 3, z), CANVAS * (1.08 if (x + z) % 3 else 1.0))
	if solid:
		for z in range(2, 14):
			for y in range(2, 5):
				m.set_voxel(Vector3i(0, y, z), body * (1.1 if y == 4 else 1.0))
	else:
		for y in range(2, 7):
			for z in [2, 13]:
				m.set_voxel(Vector3i(0, y, z), dark)
				m.set_voxel(Vector3i(15, y, z), dark if y < 5 else body)
		for z in range(2, 14):
			m.set_voxel(Vector3i(0, 6, z), dark)
			if z % 3 != 0:
				for y in range(2, 6):
					m.set_voxel(Vector3i(0, y, z), body * 0.9)
		for z in range(2, 14):
			m.set_voxel(Vector3i(15, 4, z), dark)
	return m


## A stone table on two by two cells: a slab of cut stone on two thick pillars, seams across the slab.
static func stone_table() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for z in range(2, 14):
			for x in list_range(2, 5) + list_range(11, 14):
				m.set_voxel(Vector3i(x, y, z), STONE_DARK * (1.1 if x in [2, 11] else 1.0))
	for z in range(1, 15):
		for x in range(0, 16):
			var c := STONE * (0.86 if x % 5 == 0 else 1.0)
			if x == 0 or x == 15 or z == 1 or z == 14:
				c = STONE * 1.12
			m.set_voxel(Vector3i(x, 4, z), c)
			m.set_voxel(Vector3i(x, 5, z), c * 1.04)
	return m


static func list_range(a: int, b: int) -> Array:
	var r := []
	for i in range(a, b):
		r.append(i)
	return r


## A safe on one cell, two cells tall: a riveted iron body, a heavy door with a wheel handle and hinges, a
## plinth.
static func iron_safe() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 14:
		for z in range(1, 7):
			for x in range(0, 8):
				var c := IRON * (1.15 if y == 13 or x == 0 else (0.9 if (x + y) % 6 == 0 else 1.0))
				if y == 0 or y == 1:
					c = IRON * 0.7
				m.set_voxel(Vector3i(x, y, z), c)
	# The door on the south face: a lighter plate, rivets at its corners, a wheel in the middle.
	for y in range(3, 12):
		for x in range(1, 7):
			m.set_voxel(Vector3i(x, y, 7), IRON_LIGHT * (0.9 if x == 1 or x == 6 else 1.0))
	for p: Vector2i in [Vector2i(2, 4), Vector2i(5, 4), Vector2i(2, 10), Vector2i(5, 10)]:
		m.set_voxel(Vector3i(p.x, p.y, 7), IRON * 0.7)
	var gold := Color(0.85, 0.7, 0.3)
	for p: Vector2i in [Vector2i(3, 7), Vector2i(4, 7), Vector2i(3, 8), Vector2i(4, 8)]:
		m.set_voxel(Vector3i(p.x, p.y, 8), gold)
	for p: Vector2i in [Vector2i(3, 6), Vector2i(4, 6), Vector2i(3, 9), Vector2i(4, 9), Vector2i(2, 7), Vector2i(2, 8), Vector2i(5, 7), Vector2i(5, 8)]:
		m.set_voxel(Vector3i(p.x, p.y, 7), gold * 0.85)
	return m


## Things set on a table (the table's top is at level 5, so they stand from level 6, its `tabletop`): each on
## one cell of the table, drawn in the cell's 8 by 8 voxels and given centred on the origin, standing on it
## (as a thing lying on the ground: the item's model, VoxelProps.drop; Props stands it on the table).
const CLAY := Color(0.72, 0.42, 0.26)
const GLAZE := Color(0.86, 0.83, 0.74)
const GLAZE_BLUE := Color(0.32, 0.45, 0.66)
const BREAD := Color(0.74, 0.52, 0.28)
const WAX := Color(0.92, 0.88, 0.72)
const GOLD := Color(0.89, 0.68, 0.29)
const SILVER := Color(0.72, 0.75, 0.82)


static func table_thing(model: String) -> VoxelModel:
	var m := _table_thing(model)
	if m == null:
		return null
	var centred := VoxelModel.new()
	for p: Vector3i in m.voxels:
		centred.set_voxel(p - Vector3i(4, 0, 4), m.voxels[p], m.foliage.has(p))
	return centred


static func _table_thing(model: String) -> VoxelModel:
	match model:
		"table_jug":
			return table_jug()
		"table_cups":
			return table_cups()
		"table_bread":
			return table_bread()
		"table_vase":
			return table_vase()
		"table_coral":
			return table_coral()
		"wilted_vase":
			return wilted_vase()
		"table_candle":
			return table_candle()
		"gold_goblet":
			return goblet(GOLD)
		"silver_goblet":
			return goblet(SILVER)
	return null


## A round layer of voxels round (cx, cz) of radius r at level y, lit from the north-west.
static func _ring(m: VoxelModel, y: int, cx: float, cz: float, r: float, c: Color, hollow := 0.0) -> void:
	for z in 8:
		for x in 8:
			var d := Vector2(x + 0.5 - cx, z + 0.5 - cz).length()
			if d > r or d < hollow:
				continue
			var k := 1.1 if x + 0.5 < cx and z + 0.5 < cz else (0.86 if x + 0.5 > cx + 0.6 else 1.0)
			m.set_voxel(Vector3i(x, y, z), c * k)


## A clay jug: a round belly, a narrow neck, a lip with a spout to the west and a handle to the east.
static func table_jug() -> VoxelModel:
	var m := VoxelModel.new()
	var radii := [1.4, 2.0, 2.2, 1.9, 1.2, 1.0, 1.3]
	for y in radii.size():
		_ring(m, y, 4.0, 4.0, radii[y], CLAY * (0.85 if y == 0 else 1.0), 0.0 if y < 5 else 0.6)
	m.set_voxel(Vector3i(5, 6, 3), CLAY * 0.7)
	m.set_voxel(Vector3i(2, 6, 4), CLAY * 1.1)
	m.set_voxel(Vector3i(6, 5, 3), CLAY * 0.8)
	m.set_voxel(Vector3i(6, 4, 3), CLAY * 0.8)
	m.set_voxel(Vector3i(6, 3, 3), CLAY * 0.8)
	m.set_voxel(Vector3i(6, 2, 3), CLAY * 0.8)
	# A pale band round the belly.
	for p: Vector3i in m.voxels.keys():
		if p.y == 2:
			m.voxels[p] = GLAZE * 0.9
	return m


## Two glazed mugs, one with a blue band, each with a handle.
static func table_cups() -> VoxelModel:
	var m := VoxelModel.new()
	for cup: Array in [[Vector2i(1, 2), GLAZE], [Vector2i(4, 4), GLAZE_BLUE]]:
		var at: Vector2i = cup[0]
		for y in 3:
			for dz in 2:
				for dx in 2:
					var c: Color = GLAZE if y != 1 else cup[1]
					m.set_voxel(Vector3i(at.x + dx, y, at.y + dz), c * (1.1 if dx == 0 else 0.92))
		m.set_voxel(Vector3i(at.x + 1, 2, at.y + 1), Color(0.3, 0.2, 0.12))
		m.set_voxel(Vector3i(at.x + 2, 1, at.y), GLAZE * 0.85)
	return m


## A wooden bowl with a round loaf in it.
static func table_bread() -> VoxelModel:
	var m := VoxelModel.new()
	_ring(m, 0, 4.0, 4.0, 2.2, WOOD_DARK)
	_ring(m, 1, 4.0, 4.0, 3.2, WOOD, 2.3)
	_ring(m, 1, 4.0, 4.0, 2.3, BREAD)
	_ring(m, 2, 4.0, 4.0, 2.2, BREAD * 1.08)
	_ring(m, 3, 4.0, 4.0, 1.4, BREAD * 1.15)
	# Cuts across the crust.
	m.set_voxel(Vector3i(3, 3, 3), BREAD * 0.8)
	m.set_voxel(Vector3i(4, 3, 4), BREAD * 0.8)
	return m


## A goblet of a precious metal: a round foot, a thin stem and a wide bowl, dark inside.
static func goblet(metal: Color) -> VoxelModel:
	var m := VoxelModel.new()
	_ring(m, 0, 4.0, 4.0, 2.2, metal * 0.8)
	for y in [1, 2, 3]:
		_ring(m, y, 4.0, 4.0, 0.75, metal * 0.75)
	_ring(m, 4, 4.0, 4.0, 2.3, metal * 0.95)
	_ring(m, 5, 4.0, 4.0, 3.1, metal)
	_ring(m, 5, 4.0, 4.0, 2.3, metal * 0.4)
	_ring(m, 6, 4.0, 4.0, 3.5, metal * 1.12, 2.4)
	return m


## A blue vase with a few field flowers.
static func table_vase() -> VoxelModel:
	var m := VoxelModel.new()
	var radii := [1.2, 1.6, 1.6, 1.0]
	for y in radii.size():
		_ring(m, y, 4.0, 4.0, radii[y], GLAZE_BLUE, 0.0)
	var stem := Color(0.3, 0.5, 0.24)
	for p: Vector3i in [Vector3i(3, 4, 3), Vector3i(4, 4, 4), Vector3i(4, 5, 4), Vector3i(3, 5, 3), Vector3i(5, 4, 3)]:
		m.set_voxel(p, stem, true)
	m.set_voxel(Vector3i(2, 6, 3), Color(0.86, 0.25, 0.22))
	m.set_voxel(Vector3i(4, 6, 4), Color(0.95, 0.85, 0.3))
	m.set_voxel(Vector3i(5, 5, 2), Color(0.95, 0.95, 0.92))
	m.set_voxel(Vector3i(3, 6, 5), Color(0.62, 0.42, 0.8))
	return m


## A branch of coral on a small wooden stand: a flat plank foot, a stout trunk and arms forking up, pink with
## paler tips (materials/coral).
static func table_coral() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.6, 0.4, 0.22)
	for x in range(2, 7):
		for z in range(3, 6):
			m.set_voxel(Vector3i(x, 0, z), wood)
	var coral := Color(0.88, 0.38, 0.47)
	var tip := Color(0.97, 0.66, 0.7)
	for p: Vector3i in [Vector3i(4, 1, 4), Vector3i(4, 2, 4), Vector3i(4, 3, 4), Vector3i(3, 3, 4), Vector3i(5, 3, 4),
			Vector3i(3, 4, 4), Vector3i(2, 4, 4), Vector3i(5, 4, 4), Vector3i(6, 4, 4), Vector3i(4, 4, 5), Vector3i(4, 5, 5),
			Vector3i(4, 4, 3), Vector3i(2, 5, 4), Vector3i(6, 5, 4), Vector3i(4, 5, 3)]:
		m.set_voxel(p, coral, true)
	for p: Vector3i in [Vector3i(2, 6, 4), Vector3i(6, 6, 4), Vector3i(4, 6, 5), Vector3i(4, 6, 3), Vector3i(3, 5, 4)]:
		m.set_voxel(p, tip, true)
	return m


## The vase of flowers gone over (its `wilts_to`): the stems bent out over the rim, the heads hanging dull and
## brown, two petals fallen on the table at its foot.
static func wilted_vase() -> VoxelModel:
	var m := VoxelModel.new()
	var radii := [1.2, 1.6, 1.6, 1.0]
	for y in radii.size():
		_ring(m, y, 4.0, 4.0, radii[y], GLAZE_BLUE, 0.0)
	var stem := Color(0.42, 0.4, 0.22)
	for p: Vector3i in [Vector3i(4, 4, 4), Vector3i(3, 4, 3), Vector3i(2, 4, 3), Vector3i(5, 4, 4), Vector3i(6, 4, 4),
			Vector3i(4, 5, 4), Vector3i(4, 5, 5)]:
		m.set_voxel(p, stem, true)
	m.set_voxel(Vector3i(1, 3, 3), Color(0.55, 0.3, 0.24))
	m.set_voxel(Vector3i(7, 3, 4), Color(0.66, 0.56, 0.32))
	m.set_voxel(Vector3i(4, 6, 5), Color(0.5, 0.4, 0.5))
	m.set_voxel(Vector3i(4, 4, 6), Color(0.7, 0.66, 0.56))
	m.set_voxel(Vector3i(6, 0, 6), Color(0.6, 0.34, 0.26))
	m.set_voxel(Vector3i(1, 0, 6), Color(0.72, 0.62, 0.36))
	return m


## An iron candlestick with a wax candle, the wick dark (lit, Effects draws its flame over it).
static func table_candle() -> VoxelModel:
	var m := VoxelModel.new()
	_ring(m, 0, 4.0, 4.0, 2.0, IRON)
	m.set_voxel(Vector3i(4, 1, 4), IRON_LIGHT)
	m.set_voxel(Vector3i(3, 1, 3), IRON)
	m.set_voxel(Vector3i(3, 2, 3), IRON_LIGHT)
	_ring(m, 3, 4.0, 4.0, 1.2, IRON_LIGHT)
	for y in range(4, 7):
		m.set_voxel(Vector3i(3, y, 3), WAX * 1.05)
		m.set_voxel(Vector3i(4, y, 3), WAX * 0.9)
		m.set_voxel(Vector3i(3, y, 4), WAX)
		m.set_voxel(Vector3i(4, y, 4), WAX * 0.85)
	m.set_voxel(Vector3i(3, 7, 3), Color(0.2, 0.16, 0.12))
	# The handle ring to the east.
	m.set_voxel(Vector3i(6, 1, 4), IRON)
	m.set_voxel(Vector3i(6, 0, 4), IRON)
	return m


## Colours of book spines: muted cloth and leather.
const SPINES := [Color(0.55, 0.22, 0.18), Color(0.25, 0.32, 0.5), Color(0.3, 0.42, 0.25), Color(0.7, 0.55, 0.25),
	Color(0.45, 0.3, 0.2), Color(0.26, 0.22, 0.24), Color(0.78, 0.72, 0.58), Color(0.42, 0.24, 0.36)]


## A row of books standing on a shelf from voxel `x0` to `x1` (not counting it), their feet at `y`, their spines
## facing south at `front`, at most `tall` voxels high; `seed` varies the colours, heights and gaps of the row.
static func _books(m: VoxelModel, x0: int, x1: int, y: int, front: int, tall: int, seed: int) -> void:
	for x in range(x0, x1):
		var h := (x * 7 + seed * 13 + x * x * 3) % 11
		if h == 0:
			continue
		var c: Color = SPINES[(x * 5 + seed * 3 + h) % SPINES.size()]
		var top := y + tall - (h % 3 if tall > 2 else 0)
		for yy in range(y, top):
			for z in range(front - 2, front + 1):
				var k := 1.0 if z == front else 0.8
				if z == front and yy == top - 2 and top - y >= 3:
					k = 1.35
				m.set_voxel(Vector3i(x, yy, z), c * k)


## A bookcase `w` cells wide, two cells tall, facing south: plank sides and back, three shelves with books with
## coloured spines set a voxel in from the front (the lower two mostly empty, for books written in the game), a cornice on top; the wide one has a post down the middle.
static func bookcase(w: int) -> VoxelModel:
	var m := VoxelModel.new()
	var n := w * 8
	# The cupboard's wood and shade (VoxelArt.cupboard, FURNITURE_SHADE): the two stand side by side.
	var wood := Color(0.58, 0.41, 0.25) * 0.85
	_box(m, Vector3i(0, 0, 1), Vector3i(n, 15, 2), Color(0.36, 0.24, 0.14) * 0.8, false)
	for x in [0, n - 1]:
		_box(m, Vector3i(x, 0, 1), Vector3i(x + 1, 15, 7), wood)
	if w > 1:
		_box(m, Vector3i(n / 2 - 1, 0, 1), Vector3i(n / 2 + 1, 15, 7), wood)
	for y in [0, 5, 10]:
		_box(m, Vector3i(0, y, 1), Vector3i(n, y + 1, 7), wood * (0.85 if y == 0 else 1.0), false)
	_box(m, Vector3i(0, 15, 0), Vector3i(n, 16, 8), wood * 1.18, false)
	for x in n:
		m.set_voxel(Vector3i(x, 15, 0), Color(0.36, 0.24, 0.14) * 0.9)
	# The top shelf full of books; on the two lower ones a few at the left, the rest of each left for the books
	# written in the game (the items' `book_spots`, drawn by Props).
	for s in 3:
		var y: int = [1, 6, 11][s]
		var full := s == 2
		if w > 1:
			_books(m, 1, n / 2 - 1 if full else 3, y, 5, 4, s)
			_books(m, n / 2 + 1, n - 1 if full else n / 2 + 3, y, 5, 4, s + 5)
		else:
			_books(m, 1, n - 1 if full else 3, y, 5, 4, s)
	return m


## A shelf on a wall: a plank on two brackets on the cell's north edge at the height of the chest, a book leaning
## on it and a clay jug.
static func wall_shelf() -> VoxelModel:
	var m := VoxelModel.new()
	_box(m, Vector3i(0, 9, 0), Vector3i(8, 10, 4), WOOD, false)
	for x in [1, 6]:
		m.set_voxel(Vector3i(x, 8, 0), WOOD_DARK)
		m.set_voxel(Vector3i(x, 8, 1), WOOD_DARK)
		m.set_voxel(Vector3i(x, 7, 0), WOOD_DARK)
	# One book at the jug; the room left of it for the books written in the game (`book_spots`).
	_books(m, 4, 6, 10, 2, 3, 4)
	var clay := Color(0.68, 0.42, 0.28)
	_box(m, Vector3i(6, 10, 1), Vector3i(8, 12, 3), clay, false)
	m.set_voxel(Vector3i(6, 12, 2), clay * 0.8)
	m.set_voxel(Vector3i(7, 12, 1), clay * 1.1)
	return m


## A board for the notes of anyone passing (the items' `note.spots`, drawn by Props), two cells wide, facing south: pale
## planks in a dark frame, empty; on two posts under a little plank roof (`posts`), or flat on a wall.
static func note_board(posts: bool) -> VoxelModel:
	var m := VoxelModel.new()
	var dark := Color(0.4, 0.27, 0.15)
	var wood := Color(0.58, 0.41, 0.25)
	var back := 3 if posts else 0
	for y in range(3, 14):
		for x in range(1, 15):
			var frame := y == 3 or y == 13 or x == 1 or x == 14
			m.set_voxel(Vector3i(x, y, back), dark)
			# Upright planks, every third a seam.
			var plank := Color(0.7, 0.55, 0.36) * (0.88 if x % 4 == 1 else 1.0 + 0.04 * (x / 4 % 2))
			m.set_voxel(Vector3i(x, y, back + 1), wood if frame else plank)
	if not posts:
		for x in range(0, 16):
			m.set_voxel(Vector3i(x, 14, back), wood * 1.15)
			m.set_voxel(Vector3i(x, 14, back + 1), wood * 1.15)
		return m
	for x in [0, 15]:
		_box(m, Vector3i(x, 0, 3), Vector3i(x + 1, 15, 5), dark * 1.15)
	# The roof: two slopes of planks and a ridge.
	for x in 16:
		var k := 0.86 if x % 4 == 3 else 1.0
		for z in range(1, 7):
			m.set_voxel(Vector3i(x, 14, z), wood * 0.8 * k)
		for z in range(2, 6):
			m.set_voxel(Vector3i(x, 15, z), wood * 1.1 * k)
	return m


## A log hive on one cell (the "Beekeeping" bundle of "Plants"): a hollowed log standing up, its bark in rough
## rings, a lid of two planks on it with a grey stone, a dark entrance at the front a third of the way up and a
## little landing ledge under it.
static func log_hive() -> VoxelModel:
	var m := VoxelModel.new()
	var bark := Color(0.5, 0.37, 0.24)
	var bark_dark := Color(0.34, 0.24, 0.15)
	for y in 12:
		var r := 3.6 if y % 4 != 3 else 3.4
		for z in 8:
			for x in 8:
				var d := Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length()
				if d > r:
					continue
				var c := bark * (0.86 if (x * 5 + z * 3 + y) % 7 == 0 else 1.0)
				if (x + y * 3) % 6 == 0 or y % 4 == 3:
					c = bark_dark
				m.set_voxel(Vector3i(x, y, z), c)
	# The entrance and the ledge under it.
	for x in range(3, 5):
		m.set_voxel(Vector3i(x, 4, 7), Color(0.08, 0.06, 0.05))
		m.set_voxel(Vector3i(x, 4, 6), Color(0.08, 0.06, 0.05))
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 3, 7), WOOD)
	# The lid: a round slab of two planks, the seam between them dark, a grey stone on it.
	for z in 8:
		for x in 8:
			if Vector2(x + 0.5 - 4.0, z + 0.5 - 4.0).length() > 3.9:
				continue
			var c := WOOD_DARK * (1.3 if x < 4 else 1.12)
			if x == 4:
				c = WOOD_DARK * 0.8
			m.set_voxel(Vector3i(x, 12, z), c)
	for z in range(3, 5):
		for x in range(2, 4):
			m.set_voxel(Vector3i(x, 13, z), STONE * (0.9 if (x + z) % 2 == 0 else 1.0))
	m.set_voxel(Vector3i(2, 14, 3), STONE * 1.1)
	return m


## A frame hive on one cell: a box of pale planks on four short legs, the seams between the planks darker, a
## slit of an entrance low at the front over a landing board, a roof of darker planks over the box.
static func frame_hive() -> VoxelModel:
	var m := VoxelModel.new()
	var pale := Color(0.78, 0.62, 0.4)
	for y in 3:
		for p: Vector2i in [Vector2i(1, 1), Vector2i(6, 1), Vector2i(1, 6), Vector2i(6, 6)]:
			m.set_voxel(Vector3i(p.x, y, p.y), WOOD_DARK)
	for y in range(3, 11):
		for z in range(0, 8):
			for x in range(0, 8):
				if x > 0 and x < 7 and z > 0 and z < 7:
					continue
				var c := pale * (0.84 if (y - 3) % 3 == 2 else (1.06 if (x + z) % 5 == 0 else 1.0))
				m.set_voxel(Vector3i(x, y, z), c)
	# Its floor, under the frames.
	for z in range(1, 7):
		for x in range(1, 7):
			m.set_voxel(Vector3i(x, 3, z), pale * 0.8)
	for x in range(2, 6):
		m.set_voxel(Vector3i(x, 4, 7), Color(0.08, 0.06, 0.05))
		m.set_voxel(Vector3i(x, 3, 7), WOOD)
	# The roof: a lid a voxel over the box all round at the front and the sides, a ridge on it.
	for z in range(0, 8):
		for x in range(0, 8):
			m.set_voxel(Vector3i(x, 11, z), WOOD_DARK * (1.12 if x < 4 else 1.0))
	for z in range(1, 7):
		for x in range(2, 6):
			m.set_voxel(Vector3i(x, 12, z), WOOD_DARK * (1.3 if x < 4 else 1.05) if x != 4 else WOOD_DARK * 0.8)
	return m


## A mirror hung on a wall (the "Mirrors" bundle), two cells wide, against the back (north, z 0): its glass (the
## item's `mirror` [left, bottom, width, height], an oval for `mirror.round`) a voxel out from the wall, its frame round
## it a voxel further out. The glass is drawn as it looks with nothing in front of it: a polished bronze warm with a
## pale streak, silver cold and bright, glass the palest with two slanting glints; what stands in front is put on
## it in the game (WallMirrors).
static func mirror(model: String) -> VoxelModel:
	var m := VoxelModel.new()
	match model:
		"mirror_bronze":
			_mirror_glass(m, Rect2i(3, 4, 10, 16), true, Color(0.72, 0.52, 0.3), Color(0.9, 0.74, 0.5))
			var rim := Color(0.5, 0.34, 0.18)
			var rim_light := Color(0.66, 0.46, 0.26)
			# The rim: the voxels round the oval, two thick, lighter on its upper left.
			for y in range(2, 22):
				for x in range(1, 15):
					if _in_oval(Rect2i(3, 4, 10, 16), x, y):
						continue
					if _in_oval(Rect2i(2, 3, 12, 18), x, y) or _in_oval(Rect2i(1, 4, 14, 16), x, y) or _in_oval(Rect2i(3, 2, 10, 20), x, y):
						var c := rim_light if x + (21 - y) < 16 else rim
						m.set_voxel(Vector3i(x, y, 0), rim * 0.8)
						m.set_voxel(Vector3i(x, y, 1), c)
						m.set_voxel(Vector3i(x, y, 2), c * (1.08 if (x + y) % 3 == 0 else 1.0))
			# A knob it hangs by at the top.
			for x in range(7, 9):
				m.set_voxel(Vector3i(x, 22, 0), rim * 0.8)
				m.set_voxel(Vector3i(x, 22, 1), rim_light)
		"mirror_obsidian":
			# A round of polished black glass in a rim of dark wood, hung by a loop of cord.
			var glass := Rect2i(2, 5, 12, 12)
			_mirror_glass(m, glass, true, Color(0.13, 0.12, 0.2), Color(0.36, 0.35, 0.5))
			for y in range(3, 19):
				for x in range(0, 16):
					if _in_oval(glass, x, y) or not _in_oval(Rect2i(0, 3, 16, 16), x, y):
						continue
					var c := WOOD * (0.95 if x + (21 - y) < 15 else 0.7)
					m.set_voxel(Vector3i(x, y, 0), WOOD_DARK * 0.8)
					m.set_voxel(Vector3i(x, y, 1), c)
					m.set_voxel(Vector3i(x, y, 2), c * (1.1 if (x + y) % 4 == 0 else 1.0))
			for p: Vector2i in [Vector2i(6, 19), Vector2i(9, 19), Vector2i(7, 20), Vector2i(8, 20)]:
				m.set_voxel(Vector3i(p.x, p.y, 1), Color(0.72, 0.6, 0.4))
		"mirror_silver":
			_mirror_glass(m, Rect2i(3, 3, 10, 18), false, Color(0.7, 0.75, 0.8), Color(0.93, 0.95, 0.98))
			var frame := Color(0.74, 0.76, 0.8)
			var dark := Color(0.5, 0.52, 0.58)
			for y in range(1, 23):
				for x in range(1, 15):
					if x >= 3 and x < 13 and y >= 3 and y < 21:
						continue
					var edge := x == 1 or x == 14 or y == 1 or y == 22
					var c := dark if edge else frame * (1.1 if (x + y) % 4 == 0 else 1.0)
					m.set_voxel(Vector3i(x, y, 0), dark * 0.8)
					m.set_voxel(Vector3i(x, y, 1), c)
					m.set_voxel(Vector3i(x, y, 2), c)
			# A crest on the top and little balls in the corners.
			for x in range(6, 10):
				m.set_voxel(Vector3i(x, 23, 1), frame)
			m.set_voxel(Vector3i(7, 24, 1), frame * 1.1)
			m.set_voxel(Vector3i(8, 24, 1), frame * 1.1)
			for c: Vector2i in [Vector2i(1, 1), Vector2i(14, 1), Vector2i(1, 22), Vector2i(14, 22)]:
				m.set_voxel(Vector3i(c.x, c.y, 3), frame * 1.15)
		_:
			_mirror_glass(m, Rect2i(3, 2, 10, 20), false, Color(0.68, 0.78, 0.82), Color(0.94, 0.98, 1.0))
			var wood := WOOD
			var dark := WOOD_DARK
			for y in range(0, 24):
				for x in range(1, 15):
					if x >= 3 and x < 13 and y >= 2 and y < 22:
						continue
					var edge := x == 1 or x == 14 or y == 0 or y == 23
					var c := dark if edge else wood * (0.94 if (x * 3 + y) % 5 == 0 else 1.0)
					m.set_voxel(Vector3i(x, y, 0), dark * 0.85)
					m.set_voxel(Vector3i(x, y, 1), c)
					m.set_voxel(Vector3i(x, y, 2), c)
	return m


## Whether voxel `x`, `y` is in the oval `r` fills.
static func _in_oval(r: Rect2i, x: int, y: int) -> bool:
	var c := Vector2(r.position) + Vector2(r.size) * 0.5
	var d := (Vector2(x + 0.5, y + 0.5) - c) / (Vector2(r.size) * 0.5)
	return d.length_squared() <= 1.0


## The glass of a mirror in `r` (an oval for `round`), a voxel out from the wall: `dark` low, `light` high, a pale
## slanting glint across it.
static func _mirror_glass(m: VoxelModel, r: Rect2i, round: bool, dark: Color, light: Color) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if round and not _in_oval(r, x, y):
				continue
			var t := float(y - r.position.y) / maxf(r.size.y - 1, 1)
			var c := dark.lerp(light, t * 0.7)
			var slant := (x - r.position.x) + (y - r.position.y)
			if slant % 13 == 9 or slant % 13 == 10 or slant % 13 == 7 and y > r.position.y + r.size.y / 2:
				c = c.lerp(Color.WHITE, 0.45)
			m.set_voxel(Vector3i(x, y, 0), c * 0.6)
			m.set_voxel(Vector3i(x, y, 1), c)
