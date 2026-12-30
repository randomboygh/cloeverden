extends RefCounted
## Voxel models of the little fruit trees in tubs ("Plants", the "Fruit trees in tubs" bundle): the three empty tubs
## (VoxelArt.prop, their corner at 0) and each fruit's tree at each of its stages (TubTrees.look), drawn apart from them about
## its own middle, as its crown reaches past the tub (VinesView.in_tub puts the two together). One cell is 8 voxels, the front to
## the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")

const WOOD := [Color(0.76, 0.57, 0.36), Color(0.62, 0.44, 0.27), Color(0.44, 0.29, 0.18)]
const CLAY := [Color(0.88, 0.55, 0.38), Color(0.76, 0.42, 0.28), Color(0.56, 0.28, 0.2)]
const IRON := [Color(0.5, 0.52, 0.56), Color(0.36, 0.38, 0.43)]
const SOIL := [Color(0.25, 0.17, 0.13), Color(0.31, 0.21, 0.15), Color(0.2, 0.14, 0.11)]
const BARK := {"apple": [Color(0.5, 0.39, 0.3), Color(0.36, 0.27, 0.22)], "pear": [Color(0.48, 0.41, 0.33), Color(0.34, 0.29, 0.24)], "plum": [Color(0.44, 0.32, 0.31), Color(0.31, 0.22, 0.23)], "cherry": [Color(0.55, 0.31, 0.27), Color(0.38, 0.21, 0.2)], "lemon": [Color(0.56, 0.47, 0.33), Color(0.4, 0.33, 0.24)]}
## The leaves in summer and in autumn and those of a young tree, light, middle and dark; the blossom; the fruit and its shape.
const GREEN := {"apple": [Color(0.55, 0.75, 0.3), Color(0.36, 0.6, 0.24), Color(0.22, 0.43, 0.2)], "pear": [Color(0.6, 0.78, 0.36), Color(0.4, 0.62, 0.3), Color(0.25, 0.45, 0.25)], "plum": [Color(0.5, 0.7, 0.34), Color(0.33, 0.55, 0.28), Color(0.2, 0.39, 0.23)], "cherry": [Color(0.5, 0.72, 0.28), Color(0.32, 0.56, 0.24), Color(0.2, 0.4, 0.2)], "lemon": [Color(0.4, 0.66, 0.26), Color(0.23, 0.5, 0.22), Color(0.13, 0.35, 0.2)]}
const GOLD := {"apple": [Color(0.95, 0.76, 0.28), Color(0.85, 0.55, 0.18), Color(0.64, 0.34, 0.16)], "pear": [Color(0.96, 0.66, 0.26), Color(0.86, 0.44, 0.18), Color(0.62, 0.26, 0.16)], "plum": [Color(0.93, 0.56, 0.3), Color(0.76, 0.34, 0.24), Color(0.5, 0.2, 0.22)], "cherry": [Color(0.96, 0.5, 0.24), Color(0.82, 0.28, 0.18), Color(0.55, 0.16, 0.16)]}
const YOUNG := [Color(0.68, 0.84, 0.38), Color(0.5, 0.71, 0.3), Color(0.33, 0.54, 0.24)]
const BLOOM := {"apple": [Color(1, 0.96, 0.96), Color(0.97, 0.78, 0.83)], "pear": [Color(1, 1, 0.97), Color(0.88, 0.9, 0.84)], "plum": [Color(1, 0.98, 1), Color(0.88, 0.84, 0.93)], "cherry": [Color(0.99, 0.84, 0.9), Color(0.93, 0.6, 0.74)], "lemon": [Color(1, 1, 0.96), Color(0.9, 0.86, 0.9)]}
const FRUIT := {"apple": [Color(0.98, 0.5, 0.4), Color(0.85, 0.2, 0.18), Color(0.58, 0.1, 0.14)], "pear": [Color(1, 0.9, 0.42), Color(0.93, 0.72, 0.2), Color(0.76, 0.42, 0.16)], "plum": [Color(0.66, 0.56, 0.9), Color(0.42, 0.29, 0.66), Color(0.26, 0.16, 0.44)], "cherry": [Color(0.98, 0.42, 0.42), Color(0.8, 0.1, 0.18), Color(0.5, 0.05, 0.12)], "lemon": [Color(1, 0.96, 0.5), Color(0.98, 0.82, 0.2), Color(0.8, 0.58, 0.1)]}
const SHAPE := {"apple": ["lm.", "mmd"], "pear": [".l.", "lmm", "mmd"], "plum": ["lm", "md"], "cherry": ["lm"], "lemon": ["lmm", "mmd"]}
## The middle of the tub the tree is drawn over.
const MIDDLE := 8
## A tree stays under a ceiling three cells up.
const HIGH := 24
const SEED := 5
## The drawing of each of the stages (TubTrees.ENDS).
const DRAWN := {"_planted": "planted", "_young": "young", "_sprig": "sprig", "_bloom": "bloom", "_green": "green", "_ripe": "ripe",
	"_gold": "gold", "_winter": "winter"}

var m := VoxelModel.new()
var rng := RandomNumberGenerator.new()


## Tub `kind` ("fruit_tub", "fruit_tub_clay", "fruit_tub_box") with its soil, null for another name.
static func prop(kind: String) -> VoxelModel:
	var forms := {"fruit_tub": "wood", "fruit_tub_clay": "clay", "fruit_tub_box": "box"}
	if not forms.has(kind):
		return null
	var art = new()
	art.rng.seed = SEED
	art._tub(forms[kind])
	return art.m


## What is taken off the lemon lying: the fruit, a pointed oval with a leaf; null for another name.
static func drop(model: String) -> VoxelModel:
	if model != "lemon":
		return null
	var out := VoxelModel.new()
	for x in range(-2, 2):
		for y in 3:
			for z in range(-1, 2):
				var edge := int(x == -2 or x == 1) + int(y != 1) + int(z != 0)
				if edge < 3:
					out.set_voxel(Vector3i(x, y, z), FRUIT.lemon[0 if y == 2 else (1 if y == 1 else 2)])
	out.set_voxel(Vector3i(-3, 1, 0), FRUIT.lemon[1])
	out.set_voxel(Vector3i(2, 1, 0), BARK.lemon[0])
	out.set_voxel(Vector3i(2, 2, 0), GREEN.lemon[1])
	out.set_voxel(Vector3i(3, 2, 0), GREEN.lemon[0])
	return out


## The tree of model `model` ("tub_tree_<fruit><stage's end>") about its own middle, null for another name.
static func tree(model: String) -> VoxelModel:
	for end: String in DRAWN:
		var fruit := model.trim_prefix(TubTrees.MODEL + "_").trim_suffix(end)
		if not model.begins_with(TubTrees.MODEL) or not model.ends_with(end) or not GREEN.has(fruit):
			continue
		var stage: String = DRAWN[end]
		if fruit == "lemon":
			# An evergreen: flowers beside its ripe fruit, its plain leaves in winter.
			stage = {"ripe": "both", "winter": "leaves"}.get(stage, stage)
		var art = new()
		art.rng.seed = SEED
		art._tree(fruit, stage)
		var out := VoxelModel.new()
		for p: Vector3i in art.m.voxels:
			out.set_voxel(p - Vector3i(MIDDLE, 0, MIDDLE), art.m.voxels[p])
		return out
	return null


func _v(x: int, y: int, z: int, c: Color) -> void:
	m.set_voxel(Vector3i(x, y, z), c)


## The columns within `r` of the middle.
func _disc(r: float) -> Array:
	var o := []
	for x in range(-9, 9):
		for z in range(-9, 9):
			if Vector2(x + 0.5, z + 0.5).length() <= r:
				o.append(Vector2i(x, z))
	return o


## The tub of form `kind`, its soil in it.
func _tub(kind: String) -> void:
	match kind:
		"wood":
			for y in 7:
				var r := 6.0 + y * 0.12
				for p: Vector2i in _disc(r):
					var rim := Vector2(p.x + 0.5, p.y + 0.5).length() > r - 1.3
					if not rim and y > 0:
						continue
					var st := posmod(int(floor((Vector2(p).angle() + PI) / TAU * 18.0)), 3)
					var c: Color = WOOD[1] if st != 0 else WOOD[2]
					if st == 1:
						c = WOOD[1].lerp(WOOD[0], 0.45)
					if y == 1 or y == 4:
						c = IRON[0 if st == 1 else 1]
					if y == 6:
						c = WOOD[0]
					_v(8 + p.x, y, 8 + p.y, c)
			for s in [-1, 1]:
				for z in [7, 8]:
					_v(8 + (6 if s > 0 else -7), 7, z, WOOD[1])
		"clay":
			for y in 7:
				var r: float = [5.0, 5.3, 5.7, 6.0, 6.2, 7.0, 7.0][y]
				for p: Vector2i in _disc(r):
					var rim := Vector2(p.x + 0.5, p.y + 0.5).length() > r - 1.6
					if not rim and y > 0:
						continue
					var c: Color = CLAY[1]
					if y == 6:
						c = CLAY[0]
					elif y == 4:
						c = CLAY[2]
					elif y == 2:
						c = Color(0.93, 0.82, 0.66) if posmod(p.x, 2) == 0 else CLAY[1]
					elif p.x < -2:
						c = CLAY[0].lerp(CLAY[1], 0.5)
					elif p.x > 2:
						c = CLAY[2].lerp(CLAY[1], 0.4)
					_v(8 + p.x, y, 8 + p.y, c)
		"box":
			for y in 8:
				for x in range(2, 14):
					for z in range(2, 14):
						var ex := x <= 3 or x >= 12
						var ez := z <= 3 or z >= 12
						var post := ex and ez
						if y == 0 and not post:
							continue
						if y == 7 and not post:
							continue
						if not (ex or ez) and y > 1:
							continue
						var c: Color = WOOD[2] if post else (WOOD[1] if y % 3 != 0 else WOOD[2])
						if y == 6 and not post:
							c = WOOD[0]
						if post and y == 7:
							c = WOOD[0]
						_v(x, y, z, c)
	for p: Vector2i in _disc(5.0):
		_v(8 + p.x, 5, 8 + p.y, SOIL[rng.randi() % 3])


## The tree of fruit `sp` at `stage`, over a tub.
func _tree(sp: String, stage: String) -> void:
	var b: Array = BARK[sp].map(func(c: Color): return c.lightened(0.16))
	if stage == "planted":
		for y in range(5, 12):
			_v(8, y, 8, b[0])
		for o in [[7, 11, 0], [9, 12, 0], [8, 12, 0], [7, 12, 1], [9, 11, 1], [8, 13, 0], [8, 10, 1], [9, 10, 1]]:
			_v(o[0], o[1], 8 + (o[1] % 2), YOUNG[o[2]])
		return
	var small := stage in ["young", "sprig"]
	var ty := 13 if not small else 11
	for y in range(5, ty + (3 if small else 5)):
		var bend := 1 if y > 9 and y < 13 else 0
		for dx in 2:
			for dz in 2:
				_v(7 + dx + bend, y, 7 + dz, b[dx])
	var cl := []
	if small:
		cl = [[Vector3(8, 16, 8), Vector3(4.2, 3, 3)]]
	else:
		cl = [[Vector3(2.6, 17.4, 8.6), Vector3(4.6, 2.9, 3.5)],
			[Vector3(13.6, 18.1, 8.4), Vector3(4.4, 3, 3.5)],
			[Vector3(7.6, 20.8, 7), Vector3(5.6, 3, 3.7)],
			[Vector3(8.6, 16.6, 10), Vector3(3.8, 2.3, 2.6)]]
	if stage == "sprig":
		for e: Array in [[4, 16, 8], [6, 18, 7], [11, 18, 7], [12, 16, 9]]:
			_line(Vector3(8, 12, 8), Vector3(e[0], e[1], e[2]), b[e[0] % 2])
		return
	if stage == "winter":
		_twigs(b)
		return
	var pal: Array = GREEN[sp]
	if small:
		pal = YOUNG
	var skin := []
	for x in range(-3, 20):
		for y in range(9, 26):
			for z in range(-2, 19):
				var best := 9.0
				var who := 0
				for i in cl.size():
					var q: Vector3 = (Vector3(x + 0.5, y + 0.5, z + 0.5) - cl[i][0] - Vector3(0.5, 0.5, 0.5)) / cl[i][1]
					var d := q.length() + _h(x / 2, y / 2, z / 2) * 0.16
					if d < best:
						best = d
						who = i
				if best > 1.0:
					continue
				if best > 0.86 and _h(x, y, z) > 0.8:
					continue
				var c0: Vector3 = cl[who][0]
				var up: float = (y - c0.y) / cl[who][1].y * 0.62 + (z - c0.z) / cl[who][1].z * 0.12 - (x - c0.x) / cl[who][1].x * 0.22
				var t := up + (_h(int(floor((x + y) / 2.0)), y / 2, z / 2) - 0.5) * 0.75
				var p: Array = pal
				if stage == "gold":
					p = GREEN[sp] if _h(x / 3 + 7, y / 3, z / 3) < 0.16 else GOLD[sp]
				_v(x, y, z, p[0] if t > 0.3 else (p[2] if t < -0.28 else p[1]))
				if best > 0.7:
					skin.append(Vector3i(x, y, z))
	if stage == "bloom":
		_dots(skin, 20, 2.7, func(p: Vector3i): _flower(p, sp))
	elif stage == "green":
		_dots(skin, 8, 3.8, func(p: Vector3i): _fruit(p, sp, true))
	elif stage == "ripe":
		_dots(skin, {"cherry": 13, "plum": 10}.get(sp, 7), {"cherry": 3.6, "plum": 3.7}.get(sp, 4.6), func(p: Vector3i): _fruit(p, sp, false))
	elif stage == "both":
		_dots(skin, 5, 5.0, func(p: Vector3i): _fruit(p, sp, false))
		_dots(skin, 7, 3.6, func(p: Vector3i): _flower(p, sp))


## An even noise of a place, 0..1.
func _h(a: int, b: int, c: int) -> float:
	return absf(fposmod(sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453, 1.0))


## Calls `f` for `n` of the voxels `skin` the view from above and the south sees, `gap` apart on the picture.
func _dots(skin: Array, n: int, gap: float, f: Callable) -> void:
	var seen := {}
	for p: Vector3i in skin:
		var k := Vector2i(p.x, p.z - p.y)
		if not seen.has(k) or seen[k].z + seen[k].y < p.z + p.y:
			seen[k] = p
	var all := seen.values()
	var taken := []
	for t in 4000:
		if taken.size() >= n:
			return
		var p: Vector3i = all[rng.randi() % all.size()]
		if p.x < 0 or p.x > 16:
			continue
		var ok := true
		for q: Vector2 in taken:
			ok = ok and (q - Vector2(p.x, p.z - p.y)).length() >= gap
		if not ok:
			continue
		taken.append(Vector2(p.x, p.z - p.y))
		f.call(p)


## A blossom on the crown.
func _flower(p: Vector3i, sp: String) -> void:
	var b: Array = BLOOM[sp]
	var o := Vector3i(0, 0, 1)
	m.set_voxel(p + o, b[0])
	m.set_voxel(p + o + Vector3i(1, 0, 0), b[1])
	if rng.randf() < 0.4:
		m.set_voxel(p + o + Vector3i(-1, 0, 0), b[0])


## A fruit on the crown, one voxel deep.
func _fruit(p: Vector3i, sp: String, unripe: bool) -> void:
	var pal: Array = FRUIT[sp] if not unripe else [Color(0.78, 0.88, 0.48), Color(0.58, 0.74, 0.32), Color(0.4, 0.56, 0.25)]
	var rows: Array = SHAPE[sp] if not unripe else ["lm", "md"]
	for r in rows.size():
		for i in rows[r].length():
			var c: String = rows[r][i]
			if c == "." or p.y + 1 - r >= HIGH:
				continue
			m.set_voxel(p + Vector3i(i - 1, 1 - r, 1), pal["lmd".find(c)])


## The bare boughs of winter: they reach up, so the snow lies on few of them.
func _twigs(b: Array) -> void:
	var f := Vector3(8, 11, 8)
	for e: Array in [[1, 17, 9], [4, 21, 7], [8, 23, 8], [12, 22, 7], [15.5, 17.5, 9], [6, 17, 11], [11, 17, 11]]:
		var t := Vector3(e[0], e[1], e[2])
		var mid := f.lerp(t, 0.55) + Vector3(0, -1, 0)
		_line(f, mid, b[1])
		_line(mid, t, b[0])
		_line(mid, mid + Vector3(signf(t.x - 8.1) * -1.5, 4, 0), b[1])
		_line(mid.lerp(t, 0.5), mid.lerp(t, 0.5) + Vector3(signf(t.x - 7.9) * 2, 1.5, 0), b[0])


## A bough from `a` to `c`.
func _line(a: Vector3, c: Vector3, col: Color) -> void:
	var n := int(ceil((c - a).length() * 1.4))
	for i in n + 1:
		var p := a.lerp(c, float(i) / maxi(1, n))
		m.set_voxel(Vector3i(p.round()), col)
