extends RefCounted
## Voxel models of the beasts of the caves (backlog 2ав line 13): the heap that grows under a flock of bats, the
## mole's heap of loose earth and the web of a cave spider. Called by `VoxelArt.prop`; one cell is 8 voxels, y up.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const DenArt := preload("res://tools/art/voxels/voxel_den_art.gd")

const DROPPINGS: Array[Color] = [Color(0.31, 0.24, 0.19), Color(0.24, 0.18, 0.15), Color(0.4, 0.32, 0.25)]
const CHALK := Color(0.66, 0.62, 0.55)
const EARTH: Array[Color] = [Color(0.34, 0.24, 0.19), Color(0.27, 0.19, 0.15), Color(0.43, 0.32, 0.25)]
const PEBBLE := Color(0.52, 0.51, 0.54)
const SILK := Color(0.83, 0.84, 0.87)
const SILK_DIM := Color(0.62, 0.64, 0.7)
const SILK_DEEP := Color(0.45, 0.47, 0.54)


## The model by its name, null for one not drawn here; `<name>_snow`: under the winter's snow (none falls in a cave).
static func prop(model: String) -> VoxelModel:
	match model:
		"bat_guano":
			return droppings(0)
		"bat_guano_1", "bat_guano_2", "bat_guano_3":
			return droppings(int(model.right(1)))
		"molehill":
			return molehill()
		"spider_web":
			return web()
	return null


## The heap under the bats: a stain with a few droppings when it is empty, a higher heap streaked with white the fuller it is.
static func droppings(full: int) -> VoxelModel:
	var m := VoxelModel.new()
	var reach := 4.6 + full * 0.8
	for x in 16:
		for z in 16:
			var h := DenArt._hill(x, z, Vector2(8, 8), reach, reach, reach, 1.0 + full * 1.5)
			if full == 0 and DenArt._dice(x, z, 5) > 0.45:
				h = 0
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(DROPPINGS, x, y, z) if y < h - 1 or DenArt._dice(x, z, 9) > 0.13 else CHALK)
	# What fell past it.
	for at: Vector2i in [Vector2i(1, 9), Vector2i(13, 3), Vector2i(4, 1), Vector2i(14, 11), Vector2i(3, 13)]:
		m.set_voxel(Vector3i(at.x, 0, at.y), DROPPINGS[1] if at.x % 2 == 0 else CHALK)
	return m


## A heap of crumbled earth with a dent on its top, a few clods and a pebble rolled off it.
static func molehill() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 16:
		for z in 16:
			var h := DenArt._hill(x, z, Vector2(8, 8), 6.6, 6.0, 6.4, 5.6)
			if h > 4 and Vector2(x - 8, z - 8).length() < 1.8:
				h -= 1
			for y in h:
				m.set_voxel(Vector3i(x, y, z), DenArt._of(EARTH, x, y, z))
	for at: Vector2i in [Vector2i(1, 5), Vector2i(14, 9), Vector2i(4, 14), Vector2i(12, 2), Vector2i(11, 14)]:
		m.set_voxel(Vector3i(at.x, 0, at.y), EARTH[at.x % 3])
	DenArt._box(m, Vector3i(13, 0, 12), Vector3i(2, 1, 2), PEBBLE)
	return m


## The web over 3 by 3 cells: threads from its middle out to stones round it and rings across them, sagging to a funnel in the middle.
static func web() -> VoxelModel:
	var m := VoxelModel.new()
	var middle := Vector2(11.5, 11.5)
	var ends: Array[Vector2] = []
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		ends.append(middle + Vector2.from_angle(a) * (11.2 if i % 2 == 0 else 9.8))
	for r: float in [2.2, 4.2, 6.2, 8.4]:
		for i in ends.size():
			var p := middle + (ends[i] - middle).normalized() * r
			var q := middle + (ends[(i + 1) % ends.size()] - middle).normalized() * r
			# Each piece sags to the middle; a few are torn.
			if DenArt._dice(i, int(r * 10.0), 2) < 0.12:
				continue
			_thread(m, p, p.lerp(q, 0.5).lerp(middle, 0.08), middle, SILK_DIM)
			_thread(m, p.lerp(q, 0.5).lerp(middle, 0.08), q, middle, SILK_DIM)
	for e in ends:
		_thread(m, middle, e, middle, SILK)
	for x in range(10, 14):
		for z in range(10, 14):
			m.set_voxel(Vector3i(x, 0, z), SILK_DEEP)
	for i in range(0, ends.size(), 2):
		var at := Vector3i(clampi(roundi(ends[i].x) - 1, 0, 21), 0, clampi(roundi(ends[i].y) - 1, 0, 21))
		DenArt._box(m, at, Vector3i(3, 2 + i / 2 % 2, 2), DenArt.STONE[i / 2 % DenArt.STONE.size()])
	return m


## A thread from `p` to `q`, higher the farther from the middle.
static func _thread(m: VoxelModel, p: Vector2, q: Vector2, middle: Vector2, colour: Color) -> void:
	var n := maxi(1, ceili(maxf(absf(q.x - p.x), absf(q.y - p.y))))
	for i in n + 1:
		var at := p.lerp(q, float(i) / n)
		m.set_voxel(Vector3i(clampi(roundi(at.x), 0, 23), 1 if at.distance_to(middle) > 5.0 else 0, clampi(roundi(at.y), 0, 23)), colour)
