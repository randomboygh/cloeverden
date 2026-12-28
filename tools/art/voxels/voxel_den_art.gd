extends RefCounted
## Voxel models of where the wild beasts live (backlog 2ав line 4): the wolf's den, the fox's burrow, the hare's hole, the
## bear's winter den, the deer's lay and the boar's bed. Called by `VoxelArt.prop`; one cell is 8 voxels, the mouth to the
## south (z grows to the viewer), y up.
## A mound is a hill of `size` voxels whose height falls from its middle to its rim (_hill), its skin grass or bare earth
## by patches, and a mouth cut into its south side.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const TURF: Array[Color] = [Color(0.38, 0.52, 0.24), Color(0.33, 0.46, 0.21), Color(0.44, 0.58, 0.28)]
const MOSS: Array[Color] = [Color(0.34, 0.44, 0.2), Color(0.28, 0.38, 0.18), Color(0.42, 0.5, 0.24)]
const EARTH: Array[Color] = [Color(0.47, 0.34, 0.22), Color(0.4, 0.28, 0.18), Color(0.54, 0.4, 0.27)]
const SAND: Array[Color] = [Color(0.66, 0.51, 0.33), Color(0.58, 0.44, 0.28), Color(0.73, 0.58, 0.39)]
const STONE: Array[Color] = [Color(0.55, 0.54, 0.52), Color(0.46, 0.45, 0.44), Color(0.62, 0.61, 0.58)]
const STRAW: Array[Color] = [Color(0.66, 0.6, 0.32), Color(0.56, 0.5, 0.26), Color(0.74, 0.68, 0.4)]
const LEAF: Array[Color] = [Color(0.55, 0.37, 0.18), Color(0.46, 0.3, 0.16), Color(0.63, 0.46, 0.22)]
const BARK := Color(0.4, 0.28, 0.18)
const BARK_DARK := Color(0.29, 0.2, 0.13)
const CUT := Color(0.76, 0.6, 0.4)
const HOLE := Color(0.07, 0.05, 0.05)
const BONE := Color(0.9, 0.87, 0.76)
const SNOW := Color(0.93, 0.96, 1.0)
const SNOW_DIM := Color(0.85, 0.9, 0.98)
const BONE_DIM := Color(0.74, 0.7, 0.58)


## The model by its name; `<name>_snow`: under the winter's snow.
static func prop(model: String) -> VoxelModel:
	if model.ends_with("_snow"):
		var bare := prop(model.trim_suffix("_snow"))
		return _snowed(bare) if bare != null else null
	match model:
		"wolf_den":
			return wolf_den()
		"fox_den":
			return fox_den()
		"hare_hole":
			return hare_hole()
		"bear_den":
			return bear_den()
		"deer_lay":
			return deer_lay()
		"boar_bed":
			return boar_bed()
	return null


## A number 0..1 of its own for voxel column x, z.
static func _dice(x: int, z: int, salt := 0) -> float:
	return float(hash(Vector3i(x, salt, z)) & 0xffff) / 65535.0


static func _of(tones: Array[Color], x: int, y: int, z: int) -> Color:
	var r := _dice(x, z, y + 31)
	return tones[0] if r < 0.6 else (tones[1] if r < 0.82 else tones[2])


## The height of a hill `high` with its middle at `mid`, `reach` voxels to its rim east and west, `back` to the north and
## `front` to the south, over column x, z; 0 past the rim. It runs out gently to the back and the sides and falls steeply at
## the front, where its mouth is: from above it is a swell of the ground, not a ball.
static func _hill(x: int, z: int, mid: Vector2, reach: float, back: float, front: float, high: float) -> int:
	var off := Vector2((x + 0.5 - mid.x) / reach, (z + 0.5 - mid.y) / (back if z + 0.5 < mid.y else front))
	var angle := off.angle()
	var d := off.length() * (1.0 + 0.08 * sin(angle * 3.0 + 1.0) + 0.06 * sin(angle * 5.0))
	if d >= 1.0:
		return 0
	var steep := lerpf(1.25, 0.45, clampf(off.y * 1.6, 0.0, 1.0))
	return maxi(1, roundi(high * pow(1.0 - d * d, steep)))


## The model with snow lying on it: a layer on every column but the dark of the mouth and the ground trodden before it.
static func _snowed(m: VoxelModel) -> VoxelModel:
	var tops := {}
	for p: Vector3i in m.voxels:
		var c := Vector2i(p.x, p.z)
		tops[c] = maxi(tops.get(c, 0), p.y)
	for c: Vector2i in tops:
		if tops[c] == 0 and m.voxels[Vector3i(c.x, 0, c.y)].get_luminance() < 0.36:
			continue
		m.set_voxel(Vector3i(c.x, tops[c] + 1, c.y), SNOW if _dice(c.x, c.y, 12) < 0.8 else SNOW_DIM)
	return m


static func _box(m: VoxelModel, at: Vector3i, size: Vector3i, c: Color) -> void:
	for x in size.x:
		for y in size.y:
			for z in size.z:
				m.set_voxel(at + Vector3i(x, y, z), c * (1.0 if _dice(at.x + x, at.z + z, y) > 0.25 else 0.88))


## A mouth `wide` across and `high`, round at the top, cut into the hill from its south side at column `x` back to `deep`:
## dark within, a rim of `rim` round it.
static func _mouth(m: VoxelModel, x: int, wide: int, high: int, deep: int, south: int, rim: Array[Color]) -> void:
	var half := wide / 2.0
	for i in range(-1, wide + 1):
		for y in high + 1:
			var side: float = absf(i + 0.5 - half) / half
			var top: float = high * sqrt(maxf(0.0, 1.0 - side * side * 0.7))
			var inside := i >= 0 and i < wide and y < roundi(top)
			for z in range(deep, south + 1):
				var at := Vector3i(x + i, y, z)
				if not m.voxels.has(at):
					continue
				if inside:
					if z > deep:
						m.voxels.erase(at)
					else:
						m.set_voxel(at, HOLE)
				elif y <= roundi(high * sqrt(maxf(0.0, 1.0 - minf(1.0, side * side) * 0.7))) + 1:
					m.set_voxel(at, _of(rim, at.x, at.y, at.z))
			if inside and y == 0:
				for z in range(deep + 1, south + 1):
					m.set_voxel(Vector3i(x + i, 0, z), HOLE.lerp(rim[1], clampf((z - deep - 2) / 8.0, 0.0, 0.8)))


## A bone lying from `at`, `long` voxels east (or south), its ends knobbed.
static func _bone(m: VoxelModel, at: Vector3i, long: int, south := false) -> void:
	for i in long:
		var p := at + (Vector3i(0, 0, i) if south else Vector3i(i, 0, 0))
		m.set_voxel(p, BONE)
		if i == 0 or i == long - 1:
			m.set_voxel(p + (Vector3i(1, 0, 0) if south else Vector3i(0, 0, 1)), BONE_DIM)


## A den dug under a hillock: trodden earth before the mouth, stones by it, old bones.
static func wolf_den() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 32:
		for z in 24:
			var h := _hill(x, z, Vector2(16, 14), 15.5, 13.5, 6.5, 10.0)
			for y in h:
				var bare := y < 3 and z > 14 or _dice(x / 2, z / 2, 5) < 0.12
				m.set_voxel(Vector3i(x, y, z), _of(EARTH if bare else TURF, x, y, z))
			if h == 0 and Vector2((x - 16) / 11.0, (z - 19) / 5.0).length() < 1.0:
				m.set_voxel(Vector3i(x, 0, z), _of(EARTH, x, 0, z))
	_mouth(m, 11, 10, 7, 13, 21, EARTH)
	_box(m, Vector3i(7, 0, 17), Vector3i(4, 4, 4), STONE[0])
	_box(m, Vector3i(8, 4, 17), Vector3i(3, 1, 3), STONE[2])
	_box(m, Vector3i(21, 0, 18), Vector3i(4, 3, 3), STONE[1])
	_box(m, Vector3i(22, 3, 18), Vector3i(2, 1, 2), STONE[2])
	_bone(m, Vector3i(12, 1, 21), 5)
	_bone(m, Vector3i(19, 1, 20), 3, true)
	return m


## The fox's burrow: a low rise with a small mouth and the sand it threw out lying before it; a second hole beside.
static func fox_den() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 24:
		for z in 24:
			var h := _hill(x, z, Vector2(12, 11), 11.5, 10.5, 5.5, 6.5)
			for y in h:
				m.set_voxel(Vector3i(x, y, z), _of(SAND if y < 2 and z > 11 else TURF, x, y, z))
			var fan := _hill(x, z, Vector2(12, 17), 8.5, 6.0, 6.0, 2.0)
			for y in fan:
				if y >= h:
					m.set_voxel(Vector3i(x, y, z), _of(SAND, x, y, z))
	_mouth(m, 9, 6, 4, 11, 17, SAND)
	return m


## A hare's hole: a ring of thrown-up earth round a dark pit.
static func hare_hole() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 14:
		for z in 14:
			var off := Vector2((x + 0.5 - 7) / 6.5, (z + 0.5 - 6.5) / 6.0)
			var d := off.length()
			if d >= 1.0 + 0.1 * sin(off.angle() * 3.0):
				continue
			if d < 0.5 and off.y > -0.45:
				m.set_voxel(Vector3i(x, 0, z), HOLE)
				continue
			var high := 1 if d > 0.82 else (4 if off.y < -0.1 else (1 if off.y > 0.35 else 2))
			for y in high:
				m.set_voxel(Vector3i(x, y, z), _of(TURF if y == 3 else SAND, x, y, z))
	return m


## The bear's den: a great mossy mound of earth under a fallen trunk, branches over the mouth.
static func bear_den() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 40:
		for z in 32:
			var h := _hill(x, z, Vector2(20, 19), 19.5, 18.5, 8.0, 14.0)
			for y in h:
				var bare := y < 4 and z > 20 or _dice(x / 3, z / 3, 9) < 0.14
				m.set_voxel(Vector3i(x, y, z), _of(EARTH if bare else MOSS, x, y, z))
			if h == 0 and Vector2((x - 20) / 13.0, (z - 26) / 5.5).length() < 1.0:
				m.set_voxel(Vector3i(x, 0, z), _of(LEAF if _dice(x, z, 3) < 0.4 else EARTH, x, 0, z))
	_mouth(m, 14, 13, 9, 18, 28, EARTH)
	# A fallen trunk lies over the brow of the mouth, its root end up on the mound, its broken end on the ground to the east.
	for i in 37:
		var mid := Vector3(2 + i, 15.0 - i * 0.32, 21.0 + i * 0.12)
		for y in range(-2, 3):
			for z in range(-2, 3):
				if absi(y) == 2 and absi(z) == 2:
					continue
				var c := BARK if _dice(i / 3, z, y + 5) > 0.35 else BARK_DARK
				if i == 36:
					c = CUT * (0.8 if (y + z) % 2 == 0 else 1.0)
				elif y == 2 and _dice(i / 2, z, 77) < 0.5:
					c = _of(MOSS, i, y, z)
				m.set_voxel(Vector3i(roundi(mid.x), roundi(mid.y) + y, roundi(mid.z) + z), c)
	# Its roots at the upper end.
	for r: Vector3i in [Vector3i(-1, 1, 0), Vector3i(-1, 0, 1), Vector3i(-1, -1, 1), Vector3i(0, 1, -1), Vector3i(-1, 1, 1)]:
		for i in 5:
			m.set_voxel(Vector3i(2 + r.x * i / 2, 15 + r.y * i, 21 + r.z * i), BARK_DARK if i > 2 else BARK)
	# Thin roots hang into the mouth.
	for r: Vector2i in [Vector2i(16, 3), Vector2i(18, 2), Vector2i(22, 3), Vector2i(24, 2)]:
		for i in r.y:
			m.set_voxel(Vector3i(r.x, 8 - i, 25), BARK_DARK)
	_box(m, Vector3i(5, 0, 24), Vector3i(4, 3, 4), STONE[1])
	_box(m, Vector3i(33, 0, 23), Vector3i(4, 4, 4), STONE[0])
	return m


## Where a deer lies: an oval of grass pressed flat, a rim of blades round it.
static func deer_lay() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 22:
		for z in 16:
			var off := Vector2((x + 0.5 - 11) / 10.5, (z + 0.5 - 8) / 7.5)
			var d := off.length() * (1.0 + 0.08 * sin(off.angle() * 4.0))
			if d >= 1.0:
				continue
			m.set_voxel(Vector3i(x, 0, z), _of(STRAW if d < 0.8 else TURF, x + z / 2, 0, z))
			if d > 0.78 and _dice(x, z, 8) < 0.6:
				for y in range(1, 2 + int(_dice(x, z, 9) * 3.0)):
					m.set_voxel(Vector3i(x, y, z), _of(TURF if _dice(x, z, 4) < 0.6 else STRAW, x, y, z))
	return m


## The boar's bed: a hollow in a heap of twigs, dry grass and leaves.
static func boar_bed() -> VoxelModel:
	var m := VoxelModel.new()
	for x in 28:
		for z in 22:
			var off := Vector2((x + 0.5 - 14) / 13.5, (z + 0.5 - 11) / 10.5)
			var d := off.length() * (1.0 + 0.08 * sin(off.angle() * 3.0 + 2.0))
			if d >= 1.0:
				continue
			var high := 1 if d < 0.55 else maxi(1, roundi(5.0 * sin((d - 0.45) / 0.55 * PI)))
			for y in high:
				var tones := LEAF if _dice(x / 3, z / 2, 6) < 0.3 or y < 2 else STRAW
				m.set_voxel(Vector3i(x, y, z), _of(tones, x, y, z) * (0.62 if d < 0.55 else 1.0))
	# Twigs sticking out of the heap.
	for t: Array in [[Vector3i(2, 3, 5), Vector2i(1, -1)], [Vector3i(22, 3, 4), Vector2i(-1, 0)], [Vector3i(4, 3, 16), Vector2i(1, 0)],
			[Vector3i(19, 3, 17), Vector2i(1, -1)], [Vector3i(11, 4, 2), Vector2i(1, 0)]]:
		for i in 6:
			m.set_voxel(t[0] + Vector3i(t[1].x * i, i / 3, t[1].y * i / 2), BARK_DARK if i % 3 == 0 else BARK)
	return m
