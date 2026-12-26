extends RefCounted
## The voxel models of the meteorite that lies in its crater (resources/stone, Meteor): lumps of iron and yellow-green
## crystals with the dents of its flight all over it, as real ones have. One lump stands on each of its cells in place of the
## cube (the material's `models`, ModelCells) and is wider than its cell, so a heap of them reads as one craggy stone, smaller
## with every cell broken off. Hot, its cracks glow; cold, the crystals glimmer in its dents. Drawn for tools/make_models.gd;
## not loaded by the game.

const VoxelModel := preload("res://src/client/view/voxel_model.gd")

## The crust from the shine on its edges to its deepest dents: the blue of burnt iron.
const CRUST := ["b6c1cc", "7a8492", "555b69", "3d404e", "2b2a35", "1d1b25"]
## The crystals in the dents (olivine), the bright ones first.
const CRYSTAL := ["f6ee9c", "d3cb55", "9ea63c", "66752c"]
## The cracks of a hot one, from their middle out, and the crust beside them.
const EMBER := ["fff2b4", "ffc04e", "ff8128", "dc4a1e"]
const HEATED := ["9a4a34", "6e2f2a", "4a2328"]

## The lumps by their model's name: [half sizes (voxels), how high its middle stands, seed, dents, cracks, spots of crystal].
const LUMPS := {
	"meteorite_1": [Vector3(10.0, 9.0, 9.0), 5.6, 3, 11, 3, 5],
	"meteorite_2": [Vector3(9.0, 7.6, 8.8), 4.4, 12, 10, 2, 5],
	"meteorite_3": [Vector3(9.4, 6.4, 8.0), 3.4, 29, 9, 2, 4],
}
## How wide the dents are (voxels) and how far out of the stone's face their middles stand, a share of that.
const DENT := Vector2(4.0, 5.6)
const DENT_OUT := Vector2(0.55, 0.8)
## How near to the edge between two dents a voxel shines (voxels).
const EDGE := 0.55
## How wide a crack glows and how far beside it the crust is heated through (voxels).
const CRACK := 0.62
const BESIDE := 1.7


## The lump `name` (LUMPS; `meteorite_hot_1` the hot one of the same shape), centred on the middle of its cell, the floor at
## 0; null for none.
static func lump(name: String) -> VoxelModel:
	var hot := name.begins_with("meteorite_hot_")
	var key := name.replace("_hot", "")
	if not LUMPS.has(key):
		return null
	var l: Array = LUMPS[key]
	var half: Vector3 = l[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = l[2]
	# The dents: thumb marks all round it, [middle, radius].
	var dents: Array = []
	for i in int(l[3]):
		var y := 1.0 - 1.45 * (i + 0.5) / float(l[3])
		var a := i * 2.399963 + rng.randf() * 0.5
		var r := sqrt(1.0 - y * y)
		var out := Vector3(cos(a) * r, y, sin(a) * r)
		var wide := rng.randf_range(DENT.x, DENT.y)
		dents.append([out * half + out * wide * rng.randf_range(DENT_OUT.x, DENT_OUT.y), wide])
	# The cracks: planes through it that waver, [normal, how far from its middle].
	var cracks: Array = []
	for i in int(l[4]):
		var turn := PI * (i + 0.3 + rng.randf() * 0.4) / float(l[4])
		cracks.append([Vector3(cos(turn), rng.randf_range(-0.3, 0.3), sin(turn)).normalized(), rng.randf_range(-2.0, 2.0)])
	# Where the crystals show: in the middle of some dents.
	var spots: Array = []
	for i in int(l[5]):
		var d: Array = dents[(i * 3 + 1) % dents.size()]
		spots.append([d[0] - (d[0] as Vector3).normalized() * d[1], rng.randf_range(2.0, 3.1)])
	var mid := Vector3(0.0, l[1], 0.0)
	var m := VoxelModel.new()
	var reach := Vector3i(half.ceil()) + Vector3i.ONE
	for y in range(0, reach.y * 2):
		for z in range(-reach.z, reach.z + 1):
			for x in range(-reach.x, reach.x + 1):
				var v := Vector3(x + 0.5, y + 0.5, z + 0.5) - mid
				var at := _depth(v, half, dents)
				if at.x > 0.0:
					continue
				m.set_voxel(Vector3i(x, y, z), _tone(v, half, dents, at, hot, cracks, spots), false, _glows(v, hot, cracks, spots, at))
	return m


## How deep in the stone point `v` lies: (its distance to the nearest face of it, below 0 within; to the next one).
static func _depth(v: Vector3, half: Vector3, dents: Array) -> Vector2:
	var most := ((v / half).length() - 1.0) * minf(half.x, half.y)
	var next := -INF
	for d: Array in dents:
		var k: float = d[1] - v.distance_to(d[0])
		if k > most:
			next = most
			most = k
		elif k > next:
			next = k
	return Vector2(most, next)


static func _crack(v: Vector3, cracks: Array) -> float:
	var near := INF
	for c: Array in cracks:
		near = minf(near, absf(v.dot(c[0]) - c[1] + 1.3 * sin(v.y * 0.7 + c[1] * 3.0) + 0.8 * sin((v.x + v.z) * 0.9 + c[1])))
	return near


static func _in_spot(v: Vector3, spots: Array) -> bool:
	for s: Array in spots:
		if v.distance_to(s[0]) < s[1]:
			return true
	return false


static func _glows(v: Vector3, hot: bool, cracks: Array, spots: Array, at: Vector2) -> bool:
	return at.x > -1.2 and (_crack(v, cracks) < CRACK if hot else _in_spot(v, spots))


static func _tone(v: Vector3, half: Vector3, dents: Array, at: Vector2, hot: bool, cracks: Array, spots: Array) -> Color:
	var grain := posmod(hash(Vector3i((v * 2.0).round())), 100) / 100.0
	if hot:
		var c := _crack(v, cracks)
		if c < CRACK:
			# White in the depth of it, red where it comes out on top.
			return Color.html(EMBER[clampi(roundi(v.y / half.y * 1.6 + 1.1 + (grain - 0.5) * 1.2), 0, 3)])
		if c < BESIDE:
			return Color.html(HEATED[clampi(int((c - CRACK) / (BESIDE - CRACK) * 3.0), 0, 2)])
	elif _in_spot(v, spots) and at.x > -1.2:
		return Color.html(CRYSTAL[clampi(int(grain * 3.4 + (0.0 if v.y > 0.0 else 0.6)), 0, 3)])
	# The light on its faces, the same from each of the four sides one may look from (as the druses', voxel_gem_art.gd).
	var n := Vector3(_depth(v + Vector3.RIGHT, half, dents).x - _depth(v - Vector3.RIGHT, half, dents).x,
		_depth(v + Vector3.UP, half, dents).x - _depth(v - Vector3.UP, half, dents).x,
		_depth(v + Vector3.BACK, half, dents).x - _depth(v - Vector3.BACK, half, dents).x).normalized()
	var side := Vector2(n.x, n.z).length()
	var lit := n.y * 0.68 + side * (0.3 - 0.36 * sin(4.0 * atan2(n.x, n.z)))
	var tone := 1 if lit > 0.62 else (2 if lit > 0.28 else (3 if lit > -0.1 else 4))
	# The edge where two dents meet shines on top and is a shade lighter below.
	if at.x - at.y < EDGE and at.x > -1.0:
		return Color.html(CRUST[0 if lit > 0.45 else maxi(tone - 1, 1)])
	return Color.html(CRUST[clampi(tone + (1 if grain > 0.93 else 0), 1, 5)])


# --- What its metal gives -----------------------------------------------------------------------------------------

const WOOD := ["8c5a38", "6b4028", "4c2b1c"]
const BRASS := ["e8c468", "b08838"]
const CLOTH := ["c4413c", "9a2a32", "701c28"]
## The etched pattern of its iron (Widmanstätten): bright and dull bars that cross.
const ETCHED := ["dfe7ea", "aab6c0", "76828f", "535c6b"]


## The thing `name` set down or lying (a lump of the metal, the lamp, the singing bowl, the piece on its stand), centred on
## the origin, the floor at 0; null for none.
static func thing(name: String) -> VoxelModel:
	var m := VoxelModel.new()
	match name:
		"meteoric_iron":
			_lump_small(m)
		"pallasite_lamp":
			_lamp(m)
		"singing_bowl":
			_bowl(m)
		"sky_shard":
			_shard(m)
		_:
			return null
	return m


static func _box(m: VoxelModel, from: Vector3i, to: Vector3i, c: String, glow := false) -> void:
	for y in range(from.y, to.y + 1):
		for z in range(from.z, to.z + 1):
			for x in range(from.x, to.x + 1):
				m.set_voxel(Vector3i(x, y, z), Color.html(c), false, glow)


static func _lump_small(m: VoxelModel) -> void:
	for y in 4:
		for z in range(-3, 3):
			for x in range(-3, 4):
				var v := Vector3(x + 0.0, y - 1.0, z + 0.5) / Vector3(3.4, 2.6, 2.8)
				if v.length() + 0.18 * sin(x * 2.1 + z * 1.3 + y) > 1.0:
					continue
				var k := clampi(3 - y + int(posmod(x * 5 + z * 3, 4) == 0), 0, 4)
				var gem := posmod(x * 7 + z * 11 + y * 5, 13) < 2
				m.set_voxel(Vector3i(x, y, z), Color.html(CRYSTAL[1] if gem else CRUST[k]), false, gem)


## A slab of the stone cut thin and set in an iron frame: the light behind it shines through its crystals.
static func _lamp(m: VoxelModel) -> void:
	_box(m, Vector3i(-3, 0, -2), Vector3i(2, 0, 1), CRUST[3])
	_box(m, Vector3i(-2, 1, -1), Vector3i(1, 1, 0), CRUST[2])
	for y in range(2, 11):
		for x in range(-4, 4):
			var edge := x == -4 or x == 3 or y == 2 or y == 10
			if edge and (absi(2 * x + 1) == 7 and (y == 2 or y == 10)):
				continue
			for z in range(-1, 1):
				var p := Vector3i(x, y, z)
				if edge:
					m.set_voxel(p, Color.html(CRUST[1] if y == 10 else CRUST[2]))
					continue
				# Crystals of two or three voxels in a net of iron.
				var luck := _crystal_at(Vector3i(x, y, 0), 5, 1.7)
				if luck < 0.26:
					m.set_voxel(p, Color.html(CRUST[2]))
				else:
					m.set_voxel(p, Color.html(["fff8b8", "ece06a", "c8cc4c", "a0b03a"][clampi(int((luck - 0.26) * 5.4), 0, 3)]), false, true)
	_box(m, Vector3i(-1, 11, -1), Vector3i(0, 11, 0), CRUST[1])


## A bowl of the etched iron on a flat red cushion, its striker over the rim.
static func _bowl(m: VoxelModel) -> void:
	for z in range(-4, 4):
		for x in range(-5, 5):
			var corner := absi(2 * x + 1) == 9 and absi(2 * z + 1) == 7
			if not corner:
				m.set_voxel(Vector3i(x, 0, z), Color.html(CLOTH[0 if absi(2 * x + 1) < 7 and z < 3 else 1]))
	for y in range(1, 6):
		var r: float = [0.0, 2.2, 3.1, 3.7, 4.1, 4.3][y]
		for z in range(-5, 5):
			for x in range(-5, 5):
				var d := Vector2(x + 0.5, z + 0.5).length()
				if d > r or (y > 2 and d < r - 1.1):
					continue
				var k := 0 if y == 5 else (1 if posmod(x + y, 3) == 0 or posmod(z - y, 3) == 0 else 2)
				# Dark within.
				m.set_voxel(Vector3i(x, y, z), Color.html(ETCHED[k] if y > 2 else (CRUST[4] if d < r - 0.6 else ETCHED[2])))
	# The striker lies across the rim.
	for i in 7:
		m.set_voxel(Vector3i(i - 1, 6, 0 - i / 2), Color.html(WOOD[0] if i < 5 else CLOTH[0]))


## A cut and etched piece on a stand of dark wood, with a brass plate that says when it fell.
static func _shard(m: VoxelModel) -> void:
	_box(m, Vector3i(-4, 0, -2), Vector3i(3, 1, 1), WOOD[2])
	_box(m, Vector3i(-3, 2, -2), Vector3i(2, 2, 1), WOOD[1])
	_box(m, Vector3i(-2, 0, 2), Vector3i(1, 1, 2), BRASS[0])
	var tops := [6, 8, 11, 12, 10, 9, 7]
	for i in 7:
		var x := i - 4
		for y in range(3, tops[i] + 1):
			for z in range(-1, 1):
				var bars := posmod(x + y, 4) == 0 or posmod(x - y, 5) == 0
				var gem := _crystal_at(Vector3i(x, y, 0), 9, 1.8) < 0.22
				var rim: bool = y == tops[i] or i == 0 or i == 6
				var c: String = CRUST[3] if rim else (CRYSTAL[1] if gem else (ETCHED[0] if bars else ETCHED[1]))
				m.set_voxel(Vector3i(x, y, z), Color.html(c), false, gem and not rim)


## Which crystal voxel `p` is of, as a number 0..1: grains `size` voxels wide, `s` which cut of the stone.
static func _crystal_at(p: Vector3i, s: int, size: float) -> float:
	var best := INF
	var luck := 0.0
	var g := Vector3i((Vector3(p) / size).floor())
	for d in 27:
		var c := g + Vector3i(d % 3 - 1, d / 3 % 3 - 1, d / 9 - 1)
		var h := hash(c + Vector3i(s, s * 3, 0))
		var at := (Vector3(c) + Vector3(posmod(h, 97) / 97.0, posmod(h / 97, 89) / 89.0, posmod(h / 8633, 83) / 83.0)) * size
		var off := at.distance_to(Vector3(p))
		if off < best:
			best = off
			luck = posmod(h / 7, 101) / 101.0
	return luck
