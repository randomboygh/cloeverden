extends RefCounted
## Voxel models of the sheep's things (backlog 2x item 11): the haystack, the spinning wheel. Called by `VoxelArt.prop`; one
## cell is 8 voxels, the front to the south (z grows to the viewer), y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const HAY := Color(0.65, 0.55, 0.29)
const HAY_LIGHT := Color(0.74, 0.65, 0.38)
const HAY_DARK := Color(0.51, 0.41, 0.2)
const HAY_GREEN := Color(0.5, 0.52, 0.27)
const POLE := Color(0.42, 0.3, 0.2)
const POLE_CUT := Color(0.8, 0.63, 0.42)
const WOOD := Color(0.66, 0.42, 0.24)
const WOOD_LIGHT := Color(0.8, 0.56, 0.34)
const WOOD_DARK := Color(0.45, 0.27, 0.16)
const IRON := Color(0.5, 0.52, 0.58)
const WOOL := Color(0.96, 0.93, 0.85)
const WOOL_DARK := Color(0.82, 0.77, 0.67)
const DOWN := Color(0.61, 0.58, 0.61)
const DOWN_DARK := Color(0.49, 0.46, 0.5)
const CORD := Color(0.86, 0.79, 0.62)


static func prop(model: String):
	match model:
		"haystack":
			return haystack(0)
		"haystack_1":
			return haystack(1)
		"haystack_2":
			return haystack(2)
		"haystack_3":
			return haystack(3)
		"spinning_wheel":
			return spinning_wheel()
	return null


## The things lying on the ground: a heap of wool, the shears.
static func drop(model: String):
	match model:
		"sheep_wool":
			return _wool(WOOL, WOOL_DARK)
		"goat_down":
			return _wool(DOWN, DOWN_DARK)
		"bronze_shears":
			return _shears(Color(0.72, 0.5, 0.26))
		"iron_shears":
			return _shears(IRON)
		"steel_shears":
			return _shears(Color(0.68, 0.72, 0.8))
	return null


## A flat armful of curly wool.
static func _wool(light: Color, dark: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 4:
		for x in range(-5, 6):
			for z in range(-4, 5):
				var d := Vector3(x / 4.8, y / 3.6, z / 3.9).length()
				var n := posmod(hash(Vector3i(x, y, z)), 100)
				if d > (1.0 if n < 70 else 0.86):
					continue
				var curl := posmod(hash(Vector2i(floori((x + y) / 2.0), floori((z + y) / 2.0))), 100)
				m.set_voxel(Vector3i(x, y, z), dark if curl < 34 or y == 0 else light)
	return m


## Sheep shears of metal `c` lying flat: one bent piece, its spring to the west, two blades that meet in a point.
static func _shears(c: Color) -> VoxelModel:
	var m := VoxelModel.new()
	var rows := [
		".sss.......",
		"s..shhbb...",
		"s......bbb.",
		"s......lbbb",
		"s..shhll...",
		".sss.......",
	]
	var inks := {"s": c * 0.8, "h": Color(0.36, 0.24, 0.14), "b": c * 1.12, "l": c * 0.92}
	for z in rows.size():
		for x in rows[z].length():
			if inks.has(rows[z][x]):
				m.set_voxel(Vector3i(x - 5, 0, z - 3), inks[rows[z][x]])
	return m


## A haystack two cells across round its pole: `full` 0 the pole over a bed of branches, 3 heaped up to the pole's top.
static func haystack(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	var high: float = [0.0, 6.0, 11.0, 15.0][full]
	var wide: float = [0.0, 6.4, 7.4, 8.0][full]
	for y in 17:
		for x in [7, 8]:
			for z in [7, 8]:
				if y < 14 or (x + z) % 2 == 0 or y == 14:
					m.set_voxel(Vector3i(x, y, z), POLE_CUT if y == 16 else POLE)
	# The branches it stands on, so that it does not lie on the wet ground.
	for i in 14:
		for k in [3, 8, 12]:
			m.set_voxel(Vector3i(i + 1, 0, k), POLE)
			m.set_voxel(Vector3i(k, 0, i + 1), WOOD_DARK)
	if full == 0:
		for p: Vector2i in [Vector2i(4, 5), Vector2i(5, 5), Vector2i(10, 6), Vector2i(11, 10), Vector2i(10, 10), Vector2i(5, 11), Vector2i(6, 11), Vector2i(9, 4)]:
			m.set_voxel(Vector3i(p.x, 1, p.y), HAY if (p.x + p.y) % 2 == 0 else HAY_DARK)
		return m
	for y in ceili(high):
		var t := (y + 0.5) / high
		# Narrow at the ground, widest a little over it, then a dome drawn up to a point.
		var r := wide * (0.86 + 0.14 * minf(1.0, y / 2.0)) * pow(1.0 - pow(t, 2.1), 0.62)
		for x in 16:
			for z in 16:
				var d := Vector2(x - 7.5, z - 7.5)
				var n := posmod(hash(Vector3i(x, y, z)), 100)
				if d.length() > r + (0.35 if n < 18 else 0.0):
					continue
				# Combed down the sides: streaks that keep their tone for a few voxels of height, a darker layer here and there.
				var streak := posmod(hash(Vector2i(roundi(atan2(d.y, d.x) * 7.0), (y + roundi(d.length())) / 3)), 100)
				var c := HAY
				if streak < 26:
					c = HAY_LIGHT
				elif streak < 48:
					c = HAY_DARK
				elif streak < 55:
					c = HAY_GREEN
				if y % 5 == 4 and streak > 60:
					c = HAY_DARK
				m.set_voxel(Vector3i(x, y, z), c)
	return m


## A spinning wheel two cells long: a bench on splayed legs, the wheel on its two posts at the left, the spindle and the
## distaff with a tuft of wool at the right, the driving cord between them.
static func spinning_wheel() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(1, 15):
		for z in range(3, 6):
			m.set_voxel(Vector3i(x, 3, z), WOOD if (x + z) % 5 > 0 else WOOD_LIGHT)
	for leg: Vector2i in [Vector2i(2, 2), Vector2i(2, 6), Vector2i(13, 2), Vector2i(13, 6)]:
		for y in 3:
			m.set_voxel(Vector3i(leg.x, y, leg.y), WOOD_DARK)
	# The wheel: a rim, eight spokes, a hub on an iron axle.
	var mid := Vector2(5.5, 9.5)
	for x in range(0, 12):
		for y in range(3, 16):
			var d := Vector2(x + 0.5, y + 0.5) - mid - Vector2(0.0, 0.0)
			var r := d.length()
			if r <= 5.6 and r > 4.5:
				m.set_voxel(Vector3i(x, y, 4), WOOD_LIGHT if d.y > 0.0 else WOOD)
			elif r <= 4.5 and (absf(d.x) < 0.6 or absf(d.y) < 0.6 or absf(absf(d.x) - absf(d.y)) < 0.5):
				m.set_voxel(Vector3i(x, y, 4), WOOD_DARK)
	for z in range(2, 7):
		m.set_voxel(Vector3i(5, 9, z), IRON)
	for z in [3, 5]:
		for y in range(4, 10):
			m.set_voxel(Vector3i(5, y, z), WOOD)
	# The spindle on its post, the yarn wound on it, the distaff and its tuft.
	for y in range(4, 8):
		m.set_voxel(Vector3i(12, y, 4), WOOD)
	for x in range(11, 15):
		m.set_voxel(Vector3i(x, 8, 4), IRON)
	for x in [12, 13]:
		for q: Vector2i in [Vector2i(7, 4), Vector2i(8, 3), Vector2i(8, 5), Vector2i(9, 4), Vector2i(8, 4)]:
			m.set_voxel(Vector3i(x, q.x, q.y), WOOL if q.x > 7 else WOOL_DARK)
	for y in range(4, 11):
		m.set_voxel(Vector3i(14, y, 3), WOOD_DARK)
	for x in range(13, 16):
		for y in range(10, 14):
			for z in range(2, 5):
				if absi(x - 14) + absi(z - 3) + (1 if y in [10, 13] else 0) < 3:
					m.set_voxel(Vector3i(x, y, z), WOOL if (x + y * 2 + z) % 4 > 0 else WOOL_DARK)
	# The cord from the rim's top to the spindle.
	for x in range(8, 12):
		m.set_voxel(Vector3i(x, 14 - (x - 7), 5), CORD)
	return m
