extends RefCounted
## The voxel models of what the steppe in bloom gives (biomes/steppe, decision 239): a handful of feather grass, the
## dry bouquet of it that stands on a table, the bulbs of its tulips, a poppy head with its seeds; and the roll baked
## with them (plants/poppy_baking). See voxel_art.gd.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const PLUME := Color(0.8, 0.72, 0.52)
const PLUME_SHADE := Color(0.62, 0.52, 0.33)
const STALK := Color(0.72, 0.6, 0.32)
const BAND := Color(0.6, 0.38, 0.22)
const BULB := Color(0.72, 0.46, 0.22)
const HEAD := Color(0.76, 0.64, 0.36)
const SEEDS := Color(0.2, 0.19, 0.25)
const DOUGH := Color(0.8, 0.52, 0.24)
## The colours of the tulips' buds (tools/art/plants/steppe_bloom.py TULIP, its middle tone).
const TULIPS := {"red": Color8(214, 52, 48), "yellow": Color8(238, 200, 72), "white": Color8(244, 240, 230), "pink": Color8(230, 134, 166)}


## The model `name` of these, null for another.
static func thing(name: String) -> VoxelModel:
	if name.begins_with("tulip_bulb_"):
		return _bulb(TULIPS[name.trim_prefix("tulip_bulb_")])
	match name:
		"feather_grass":
			return _feather_grass()
		"dry_bouquet":
			return _dry_bouquet()
		"poppy_seeds":
			return _poppy_seeds()
		"poppy_bun":
			return _poppy_bun()
	return null


## A handful of feather grass lying on the ground: straw stalks to the west, long pale plumes bent to the south-east.
static func _feather_grass() -> VoxelModel:
	var m := VoxelModel.new()
	for s: Array in [[-1, 0], [0, 0], [1, 1]]:
		for x in range(-6, 0):
			m.set_voxel(Vector3i(x, 0, s[0]), STALK * (0.9 if (x + s[0]) % 2 == 0 else 1.0))
	for s: Array in [[-1, 0, 0.0], [0, 1, 0.5], [1, 0, 0.9]]:
		for i in 8:
			var z: int = s[0] + int(round(pow(i / 7.0, 2.0) * 3.0 + s[2]))
			m.set_voxel(Vector3i(i, s[1] if i < 6 else 0, z), PLUME if i % 3 != 1 else PLUME_SHADE)
			if i > 1 and i < 6:
				m.set_voxel(Vector3i(i, 0, z + 1), PLUME_SHADE)
	return m


## A dry bouquet standing on its spread stalks: tied at the waist, the plumes a fountain over it, the inner ones upright,
## the outer ones bent over and hanging at their tips, every other one darker so that they show apart.
static func _dry_bouquet() -> VoxelModel:
	var m := VoxelModel.new()
	for i in 8:
		var a := i * TAU / 8.0 + 0.3
		for y in 3:
			var r := 1.7 - y * 0.55
			m.set_voxel(_at(a, r, y), STALK * (0.8 if i % 2 == 0 else 0.96))
	for z in range(-1, 1):
		for x in range(-1, 1):
			m.set_voxel(Vector3i(x, 3, z), BAND * (1.08 if x < 0 else 0.92))
			m.set_voxel(Vector3i(x, 4, z), STALK * 0.9)
	# Each: how far out it goes, how high, how far its tip hangs.
	var plumes := [[1.0, 11.0, 0.0], [3.0, 9.4, 1.4], [4.0, 7.6, 2.6]]
	for i in 15:
		var p: Array = plumes[i % 3]
		var a := i * TAU / 15.0 + 0.2
		for k in 11:
			var t := k / 10.0
			var y: float = 4.0 + (p[1] - 4.0) * sin(minf(1.0, t * 1.4) * PI * 0.5) - p[2] * maxf(0.0, t - 0.6) / 0.4
			var c := STALK.lerp(PLUME, smoothstep(0.1, 0.45, t)) if i % 2 == 0 else STALK.lerp(PLUME_SHADE, smoothstep(0.1, 0.45, t))
			m.set_voxel(_at(a, 0.3 + p[0] * t, roundi(y)), c)
	return m


## The voxel at angle `a` and `r` out of the middle at level `y`.
static func _at(a: float, r: float, y: int) -> Vector3i:
	return Vector3i(floori(cos(a) * r), y, floori(sin(a) * r))


## A tulip's bulb: a brown drop with a green sprout and a bud of `colour` at its tip.
static func _bulb(colour: Color) -> VoxelModel:
	var m := VoxelModel.new()
	for y in 3:
		var r: float = [1.5, 2.1, 1.3][y]
		for z in range(-2, 2):
			for x in range(-2, 2):
				if Vector2(x + 0.5, z + 0.5).length() <= r:
					m.set_voxel(Vector3i(x, y, z), BULB * (1.12 if x < 0 and z < 0 else (0.84 if x > 0 or y == 0 else 1.0)))
	m.set_voxel(Vector3i(-1, 3, -1), Color(0.42, 0.62, 0.26))
	m.set_voxel(Vector3i(0, 3, -1), Color(0.34, 0.52, 0.22))
	m.set_voxel(Vector3i(-1, 4, -1), colour)
	m.set_voxel(Vector3i(0, 4, -1), colour * 0.88)
	m.set_voxel(Vector3i(-1, 5, -1), colour * 1.06)
	return m


## A dry poppy head lying on its side with its crown to the west, its seeds spilt beside it.
static func _poppy_seeds() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(-2, 2):
		var r: float = [1.2, 1.7, 1.7, 1.0][x + 2]
		for y in 3:
			for z in range(-3, 1):
				if Vector2(y - 1.0, z + 1.0).length() <= r:
					m.set_voxel(Vector3i(x, y, z), HEAD * (1.1 if y == 2 else (0.84 if z == 0 else 1.0)))
	for p: Vector3i in [Vector3i(-3, 0, -1), Vector3i(-3, 2, -1), Vector3i(-3, 1, -2), Vector3i(-3, 1, 0)]:
		m.set_voxel(p, HEAD * 1.14)
	m.set_voxel(Vector3i(2, 1, -1), STALK)
	m.set_voxel(Vector3i(3, 1, -1), STALK * 0.9)
	for p: Vector3i in [Vector3i(-1, 0, 2), Vector3i(0, 0, 2), Vector3i(1, 0, 2), Vector3i(0, 0, 3), Vector3i(2, 0, 1), Vector3i(-2, 0, 3),
			Vector3i(0, 1, 2)]:
		m.set_voxel(p, SEEDS * (1.4 if (p.x + p.z) % 3 == 0 else 1.0))
	return m


## A round roll with poppy seeds wound in it: a dark spiral on its brown top.
static func _poppy_bun() -> VoxelModel:
	var m := VoxelModel.new()
	for z in range(-4, 4):
		for x in range(-4, 4):
			var d := Vector2(x + 0.5, z + 0.5).length()
			if d > 3.7:
				continue
			m.set_voxel(Vector3i(x, 0, z), DOUGH * 0.8)
			var shade := 1.1 if x < 0 and z < 0 else (0.92 if x > 1 or z > 1 else 1.0)
			if d <= 3.3:
				# The spiral: one turn and a half of it.
				var turn := fposmod(d - atan2(z + 0.5, x + 0.5) / TAU * 2.0, 2.0)
				m.set_voxel(Vector3i(x, 1, z), SEEDS * 1.2 if turn < 0.8 and d < 3.1 else DOUGH * shade)
	return m
