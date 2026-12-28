extends RefCounted
## The voxel models of the meteorite that lies in its crater (resources/stone, Meteor): blocks of rock broken along flat
## faces, black from its flight as the burning stone that flew over (tools/art/meteor/meteor.py). One stands on each of its
## cells in place of the cube (the material's `models`, ModelCells) and is wider than its cell, so a heap of them reads as one
## craggy stone, smaller with every cell broken off. Hot, its cracks glow; cold, green crystals show in its sides. And the
## things made of its iron. Drawn for tools/art/make_models.gd (VoxelArt); not loaded by the game.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

## The crust burnt black in its flight, from the edges that catch the light to its deepest dents.
const CRUST := ["9a8480", "6f5a5a", "4e3e44", "372b35", "261d29", "191320"]
## Rust, where its iron meets the air, light and dark.
const RUST := ["8a4f36", "623429"]
## The crystals that show in its sides (olivine), from their middle out.
const OLIVINE := ["ccd07a", "a0ae4a", "70883a", "4c622e"]
## The seams of a hot one, from their middle out, and the crust beside them.
const EMBER := ["ffe08a", "ffa632", "f0641c", "b8361a"]
const HEATED := "6e2a22"
## The bright iron its things are made of, from the light to the dark.
const IRON := ["b6c1cc", "7a8492", "555b69", "3d404e", "2b2a35", "1d1b25"]

## The lumps by their model's name: [half sizes (voxels), seed, sides, dents].
const LUMPS := {
	"meteorite_1": [Vector3(10.4, 13.5, 9.6), 23, 6, 2],
	"meteorite_2": [Vector3(9.4, 11.5, 10.0), 5, 7, 2],
	"meteorite_3": [Vector3(10.2, 10.0, 8.8), 31, 6, 1],
	"meteorite_4": [Vector3(8.8, 12.6, 10.4), 47, 5, 2],
}
## How near to the edge between two faces and to a crack a hot lump glows where it glows most (voxels), and how far beside
## it the crust is heated through.
const SEAM := 0.5
const CRACK := 0.75
const BESIDE := 0.8


## The lump `name` (LUMPS; `meteorite_hot_1` the hot one of the same shape), centred on the middle of its cell, the floor at
## 0; null for none. A block of rock broken along flat faces, its sides steep and its top all but level, for a slope of
## voxels is a ladder of light and dark; cracked, with the thumb marks of its flight in its sides.
static func lump(name: String) -> VoxelModel:
	var hot := name.begins_with("meteorite_hot_")
	var key := name.replace("_hot", "")
	if not LUMPS.has(key):
		return null
	var l: Array = LUMPS[key]
	var half: Vector3 = l[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = l[1]
	# The faces: planes round it, [normal, how far from the middle of its foot].
	var faces: Array = []
	for i in int(l[2]):
		var a := (i + rng.randf_range(-0.3, 0.3)) * TAU / int(l[2])
		_face(faces, Vector3(cos(a), rng.randf_range(-0.05, 0.22), sin(a)), half, rng.randf_range(0.82, 1.0))
	var from := rng.randf() * TAU
	for i in 3:
		var a := from + i * TAU / 3.0 + rng.randf_range(-0.4, 0.4)
		var tilt := rng.randf_range(0.1, 0.4)
		_face(faces, Vector3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt)), half, rng.randf_range(0.84, 1.0))
		_face(faces, Vector3(cos(a + 1.0), 1.0, sin(a + 1.0)), half, rng.randf_range(0.8, 0.92))
	# The cracks right through it: planes that wander, [normal, how far, where the wandering starts].
	var cracks: Array = []
	for i in 2:
		var a := rng.randf() * PI
		cracks.append([Vector3(cos(a), rng.randf_range(-0.7, 0.7), sin(a)).normalized(), rng.randf_range(-2.5, 6.0), rng.randf() * TAU])
	# The thumb marks and the crystals, in its sides and on its shoulders: [middle, radius].
	var dents: Array = []
	for i in int(l[3]):
		var a := from + (i + 0.4) * TAU / int(l[3])
		dents.append([Vector3(cos(a) * half.x, half.y * rng.randf_range(0.35, 0.8), sin(a) * half.z), rng.randf_range(2.8, 4.0)])
	var spots: Array = []
	for i in 4:
		var a := from + (i + rng.randf()) * TAU / 4.0
		spots.append([Vector3(cos(a) * half.x * 0.8, half.y * rng.randf_range(0.5, 0.95), sin(a) * half.z * 0.8), rng.randf_range(1.3, 2.1)])
	var m := VoxelModel.new()
	var reach := Vector3i(half.ceil()) + Vector3i.ONE
	for y in range(0, reach.y):
		for z in range(-reach.z, reach.z + 1):
			for x in range(-reach.x, reach.x + 1):
				var v := Vector3(x + 0.5, y + 0.5, z + 0.5)
				if not _within(v, faces, dents):
					continue
				var c := _tone(v, faces, cracks, dents, spots, hot)
				m.set_voxel(Vector3i(x, y, z), Color.html(c), false, c in EMBER if hot else c in OLIVINE)
	return m


## Adds the face looking along `n` to `faces`: `share` of the way to where an ellipsoid of the sizes `half` would touch it.
static func _face(faces: Array, n: Vector3, half: Vector3, share: float) -> void:
	n = n.normalized()
	faces.append([n, share * (n * half).length()])


static func _within(v: Vector3, faces: Array, dents: Array) -> bool:
	for f: Array in faces:
		if v.dot(f[0]) > f[1]:
			return false
	for d: Array in dents:
		if v.distance_to(d[0]) < d[1]:
			return false
	return true


## The colour of the stone at `v`: flat over each face, the light on them the same from each of the four sides one may look
## from (as the druses', voxel_gem_art.gd); of a hot one the cracks glow, and the seams between its faces along a part of
## their length.
static func _tone(v: Vector3, faces: Array, cracks: Array, dents: Array, spots: Array, hot: bool) -> String:
	var near := -INF
	var next := -INF
	var face := 0
	for i in faces.size():
		var k := v.dot(faces[i][0]) - float(faces[i][1])
		if k > near:
			next = near
			near = k
			face = i
		elif k > next:
			next = k
	var n: Vector3 = faces[face][0]
	var dent := false
	for d: Array in dents:
		if v.distance_to(d[0]) < d[1] + 1.0:
			dent = true
			n = ((d[0] as Vector3) - v).normalized()
	var side := Vector2(n.x, n.z).length()
	var lit := n.y * 0.72 + side * (0.26 - 0.36 * sin(4.0 * atan2(n.x, n.z)))
	var tone := 1 if lit > 0.66 else (2 if lit > 0.34 else (3 if lit > 0.02 else 4))
	var seam := near - next
	var crack := INF
	for c: Array in cracks:
		crack = minf(crack, absf(v.dot(c[0]) - float(c[1]) + sin(v.y * 0.55 + v.x * 0.3 + float(c[2])) * 1.1 + sin(v.z * 0.8 + float(c[2])) * 0.6))
	if hot:
		# A seam glows along a part of its length, here wide and there thin; a crack along most of it.
		var glow := 0.5 + 0.5 * sin(v.x * 0.42 + face * 1.7) * sin(v.y * 0.5 + face) + 0.35 * sin(v.z * 0.6 + 1.0)
		var off := minf(seam - SEAM * clampf((glow - 0.5) * 2.4, -2.0, 1.0) if not dent else INF, crack - CRACK * clampf(glow * 1.5, 0.0, 1.0))
		if off < 0.0:
			return EMBER[0 if off < -0.6 else (1 if off < -0.25 else 2)]
		if off < BESIDE:
			return EMBER[3] if off < BESIDE * 0.5 else HEATED
	else:
		for s: Array in spots:
			var off := v.distance_to(s[0])
			if off < s[1]:
				return OLIVINE[clampi(int(off / float(s[1]) * 2.2) + (1 if lit < 0.2 else 0), 0, 3)]
			if off < s[1] + 0.9:
				return CRUST[4]
		if crack < 0.7:
			return CRUST[5]
	# The edge between two faces catches the light on top, below it is a line of dark.
	if not dent and seam < 0.7:
		return CRUST[0] if lit > 0.5 else (CRUST[tone - 1] if lit > 0.1 else CRUST[5])
	# Rust in clots on the upper faces of a cold one.
	if not hot and sin(v.x * 0.55 + face) + sin(v.z * 0.62 + 2.0 * face) + sin(v.y * 0.7) > 1.7:
		return RUST[0 if tone <= 2 else 1]
	return CRUST[mini(tone, 5)]


# --- What its metal gives -----------------------------------------------------------------------------------------

const WOOD := ["8c5a38", "6b4028", "4c2b1c"]
const BRASS := ["e8c468", "b08838"]
const CLOTH := ["c4413c", "9a2a32", "701c28"]
## The crystals of a cut and polished piece, the bright ones first.
const CRYSTAL := ["f6ee9c", "d3cb55", "9ea63c", "66752c"]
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
		"sky_knife":
			_knife(m)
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
				m.set_voxel(Vector3i(x, y, z), Color.html(CRYSTAL[1] if gem else IRON[k]), false, gem)


## A slab of the stone cut thin and set in an iron frame: the light behind it shines through its crystals.
static func _lamp(m: VoxelModel) -> void:
	_box(m, Vector3i(-3, 0, -2), Vector3i(2, 0, 1), IRON[3])
	_box(m, Vector3i(-2, 1, -1), Vector3i(1, 1, 0), IRON[2])
	for y in range(2, 11):
		for x in range(-4, 4):
			var edge := x == -4 or x == 3 or y == 2 or y == 10
			if edge and (absi(2 * x + 1) == 7 and (y == 2 or y == 10)):
				continue
			for z in range(-1, 1):
				var p := Vector3i(x, y, z)
				if edge:
					m.set_voxel(p, Color.html(IRON[1] if y == 10 else IRON[2]))
					continue
				# Crystals of two or three voxels in a net of iron.
				var luck := _crystal_at(Vector3i(x, y, 0), 5, 1.7)
				if luck < 0.26:
					m.set_voxel(p, Color.html(IRON[2]))
				else:
					m.set_voxel(p, Color.html(["fff8b8", "ece06a", "c8cc4c", "a0b03a"][clampi(int((luck - 0.26) * 5.4), 0, 3)]), false, true)
	_box(m, Vector3i(-1, 11, -1), Vector3i(0, 11, 0), IRON[1])


## A knife lying flat, as the others (VoxelArt._knife): bright and dark bars cross on its blade, a crystal ends its haft.
static func _knife(m: VoxelModel) -> void:
	for x in range(0, 5):
		m.set_voxel(Vector3i(x, 0, 0), Color.html("dfe9ef" if x % 2 == 0 else IRON[1]))
		if x < 3:
			m.set_voxel(Vector3i(x, 0, 1), Color.html(IRON[0] if x % 2 == 1 else IRON[2]))
	for x in range(-4, 0):
		m.set_voxel(Vector3i(x, 0, 0), Color(0.3, 0.2, 0.12))
		m.set_voxel(Vector3i(x, 0, 1), Color(0.36, 0.24, 0.14))
	m.set_voxel(Vector3i(-5, 0, 0), Color.html(CRYSTAL[1]))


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
				m.set_voxel(Vector3i(x, y, z), Color.html(ETCHED[k] if y > 2 else (IRON[4] if d < r - 0.6 else ETCHED[2])))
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
				var c: String = IRON[3] if rim else (CRYSTAL[1] if gem else (ETCHED[0] if bars else ETCHED[1]))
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
