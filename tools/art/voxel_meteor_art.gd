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
