extends RefCounted
## Voxel models of the grape vine ("Plants", the "Grapes" bundle): the row trellis, the lattice on a wall and the arbour, bare
## and with a vine at each of its stages (Vines.ENDS, the bunches in each grape's colour), and what is taken off it lying.
## Called by `VoxelArt.prop` and `VoxelArt.drop`; one cell is 8 voxels, the front to the south (z grows to the viewer).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WOOD := Color(0.62, 0.44, 0.27)
const WOOD_L := Color(0.76, 0.57, 0.36)
const WOOD_D := Color(0.44, 0.29, 0.18)
const CORD := Color(0.72, 0.62, 0.43)
const VINE := Color(0.42, 0.29, 0.2)
const VINE_D := Color(0.31, 0.21, 0.16)
const SOIL := [Color(0.36, 0.25, 0.17), Color(0.43, 0.3, 0.2), Color(0.3, 0.2, 0.15)]
## The leaves, light, middle and dark: in summer, in autumn, in spring and on a young vine.
const GREEN := [Color(0.55, 0.75, 0.3), Color(0.36, 0.6, 0.24), Color(0.22, 0.43, 0.2)]
const GOLD := [Color(0.95, 0.76, 0.28), Color(0.85, 0.5, 0.18), Color(0.62, 0.26, 0.16)]
const YOUNG := [Color(0.68, 0.84, 0.38), Color(0.5, 0.71, 0.3), Color(0.33, 0.54, 0.24)]
## The berries of each grape and the unripe ones, light, middle and dark.
const BERRY := {
	"grape": [Color(0.66, 0.52, 0.86), Color(0.4, 0.26, 0.62), Color(0.24, 0.14, 0.4)],
	"white_grape": [Color(0.95, 0.96, 0.62), Color(0.78, 0.83, 0.36), Color(0.56, 0.63, 0.22)],
	"pink_grape": [Color(0.98, 0.68, 0.68), Color(0.85, 0.36, 0.44), Color(0.6, 0.18, 0.32)],
	"unripe": [Color(0.72, 0.85, 0.45), Color(0.52, 0.7, 0.32), Color(0.36, 0.53, 0.25)],
}
const FORMS := ["grape_trellis", "grape_lattice", "grape_arbour"]
## The arbour: how wide, deep and high its posts are.
const ARBOUR := Vector3i(32, 30, 24)

var m := VoxelModel.new()
var rng := RandomNumberGenerator.new()


## Trellis `model`, "<form><stage's end>" (Vines.ENDS), null for a name not drawn here.
static func prop(model: String) -> VoxelModel:
	for form: String in FORMS:
		if model == form or model.begins_with(form + "_"):
			var stage := model.trim_prefix(form).trim_prefix("_")
			var kind := ""
			for grape: String in BERRY:
				if stage in ["ripe_" + grape, "ripe_gold_" + grape]:
					stage = stage.trim_suffix("_" + grape)
					kind = grape
			var art = new()
			match form:
				"grape_trellis":
					art.trellis(stage, kind)
				"grape_lattice":
					art.lattice(stage, kind)
				_:
					art.arbour(stage, kind)
			return art.m
	return null


## Grapes and cuttings lying, null for a name not drawn here.
static func drop(model: String) -> VoxelModel:
	var art = new()
	if BERRY.has(model):
		art.heaped(BERRY[model])
	elif BERRY.has(model.trim_suffix("_cutting")) and model.ends_with("_cutting"):
		art.cutting(BERRY[model.trim_suffix("_cutting")])
	else:
		return null
	return art.m


## The leaves' colours at `stage`, some still green as they turn.
func _pal(stage: String) -> Array:
	if stage in ["gold", "ripe_gold"]:
		return GREEN if rng.randf() < 0.25 else GOLD
	return YOUNG if stage in ["young", "leaves"] else GREEN


## The bunches at `spots` (each its top, z of its face) as `stage` has them: small green ones, ripe ones of grape `kind`, none.
func _bunches(stage: String, kind: String, spots: Array) -> void:
	for p: Vector3i in spots:
		if stage == "green":
			_bunch(p.x, p.y - 1, p.z, "unripe", true)
		elif kind != "":
			_bunch(p.x, p.y, p.z, kind)


## A bunch of grapes lying, a leaf at its stalk.
func heaped(p: Array) -> void:
	var rows := ["..mlm.", ".lmdml", "mdmlmd", ".mlmd.", "..md.."]
	for z in rows.size():
		for x in rows[z].length():
			var c: String = rows[z][x]
			if c != ".":
				_v(x - 3, 0, z - 2, p[2])
				if z > 0 and z < 4 and x > 0:
					_v(x - 3, 1, z - 2, p["lmd".find(c)])
				else:
					_v(x - 3, 0, z - 2, p["lmd".find(c)])
	_v(-1, 1, -3, VINE)
	_v(0, 0, -3, GREEN[1])
	_v(1, 0, -3, GREEN[0])
	_v(1, 1, -2, GREEN[0])


## A cutting lying: a woody stick with two leaves, a tie in the grape's colour.
func cutting(p: Array) -> void:
	for x in range(-5, 5):
		_v(x, 0, 0 if x < 0 else -1, VINE if x % 2 == 0 else VINE_D)
	_v(-4, 0, 0, p[1])
	_v(-3, 0, 0, p[0])
	for at: Vector2i in [Vector2i(0, 1), Vector2i(3, -3)]:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0)]:
			_v(at.x + d.x, 1 if d == Vector2i(0, 0) else 0, at.y + d.y, GREEN[0] if d.y == 0 else GREEN[1])


func _v(x: int, y: int, z: int, c: Color) -> void:
	m.set_voxel(Vector3i(x, y, z), c)


func _post(x: int, z: int, h: int) -> void:
	for y in h:
		for dx in 2:
			for dz in 2:
				_v(x + dx, y, z + dz, WOOD_L if y == h - 1 else (WOOD_D if dx == 1 or y == 0 else WOOD))


## A leaf of the vine: a lobed plate leaning to the viewer, lighter at its top.
func _leaf(x: int, y: int, z: int, pal: Array, small := false) -> void:
	_v(x, y + 1, z, pal[0])
	_v(x, y, z, pal[1])
	_v(x + 1, y, z, pal[1])
	_v(x, y - 1, z, pal[2])
	if not small:
		_v(x - 1, y, z, pal[1])
		_v(x - 1, y + 1, z, pal[0])
		_v(x + 1, y + 1, z, pal[1])
		_v(x + 1, y - 1, z, pal[2])


## A bunch: `y` its top, its berries told apart by their light and dark points.
func _bunch(x: int, y: int, z: int, kind: String, small := false) -> void:
	var p: Array = BERRY[kind]
	var rows := ["mlm", "lmd", ".m."] if small else ["mlmd", "lmdm", "mlmd", ".md.", ".d.."]
	_v(x + 1, y + 1, z - 1, VINE)
	for r in rows.size():
		for i in rows[r].length():
			var c: String = rows[r][i]
			if c == ".":
				continue
			_v(x + i, y - r, z, p["lmd".find(c)])
			if r < 3:
				_v(x + i, y - r, z - 1, p[2])


func _foot(x: int, z: int, wide: int) -> void:
	for dx in range(-wide, wide + 1):
		for dz in range(-1, 2):
			if absi(dx) < wide or dz == 0:
				_v(x + dx, 0, z + dz, SOIL[posmod(dx * 7 + dz * 5 + dx * dz, 3)])


func _trunk(x: int, z: int, top: int) -> void:
	for y in top:
		var s := roundi(sin(y * 0.55) * 0.8)
		_v(x + s, y, z, VINE)
		if y < top * 0.6:
			_v(x + s + 1, y, z, VINE_D)


## A cutting just planted at `x`, `z`.
func _planted(x: int, z: int) -> void:
	_trunk(x, z, 6)
	_leaf(x - 1, 6, z + 1, YOUNG, true)
	_leaf(x + 1, 4, z + 1, YOUNG, true)
	_leaf(x + 1, 7, z, YOUNG, true)


## Bare shoots standing up from `y` at `x`, `z`.
func _twig(x: int, y: int, z: int) -> void:
	for k in rng.randi_range(2, 3):
		_v(x + k / 2, y + k, z, VINE_D)


## Two posts, two cords and a lath over them, set side by side into a row.
func trellis(stage: String, kind: String) -> void:
	rng.seed = 7
	_post(0, 3, 26)
	_post(14, 3, 26)
	for y: int in [8, 16, 23]:
		for x in 16:
			_v(x, y, 4 if y < 23 else 5, CORD if y < 23 else WOOD_L)
	for x in 16:
		_v(x, 22, 5, WOOD)
	_foot(7, 5, 3)
	if stage == "":
		return
	if stage == "planted":
		_planted(7, 5)
		return
	var young := stage in ["young", "sprig"]
	_trunk(7, 5, 14 if young else 23)
	var levels: Array = [8] if young else [8, 16, 23]
	for y: int in levels:
		for x in range(3 if young else 0, 12 if young else 16):
			_v(x, y + 1 + roundi(sin(x * 0.9 + y) * 0.6), 5, VINE)
	if stage in ["winter", "sprig"]:
		for i in 9 if stage == "winter" else 3:
			_twig(rng.randi_range(1, 14) if stage == "winter" else 4 + i * 3, levels[i % levels.size()] + 2, 5)
		return
	for y: int in levels:
		for x: int in range(3, 12, 3) if young else range(0, 16, 2):
			for k in 1 if young else 2:
				_leaf(clampi(x + rng.randi_range(-1, 1), 1, 14), y + rng.randi_range(0, 4) - k,
					5 + (rng.randi_range(0, 2) if k == 0 else 1), _pal(stage), stage == "leaves" and k == 1)
	if young:
		_leaf(7, 14, 6, YOUNG)
		_leaf(5, 12, 6, YOUNG, true)
	_bunches(stage, kind, [Vector3i(2, 22, 7), Vector3i(9, 21, 7), Vector3i(5, 14, 7), Vector3i(12, 15, 7), Vector3i(2, 8, 7), Vector3i(11, 7, 7)])


## A lattice of laths on a wall, two cells wide; its back is the north.
func lattice(stage: String, kind: String) -> void:
	rng.seed = 11
	for y in range(2, 24):
		for x in 16:
			var a := posmod(x + y, 6) == 0
			if x in [0, 15] or y in [2, 23]:
				_v(x, y, 1, WOOD_L if y == 23 else WOOD)
			elif a or posmod(x - y, 6) == 0:
				_v(x, y, 1, WOOD_L if a else WOOD)
	_foot(4, 2, 2)
	if stage == "":
		return
	if stage == "planted":
		_planted(4, 2)
		return
	var young := stage in ["young", "sprig"]
	for y in 14 if young else 23:
		var x := 4 + roundi(sin(y * 0.4) * 1.5) + y / 5
		_v(x, y, 2, VINE)
		if y < (7 if young else 14):
			_v(x + 1, y, 2, VINE_D)
	if not young:
		for x in range(2, 14):
			_v(x, 12 + roundi(sin(x * 0.8)) + x / 4, 2, VINE)
			_v(x, 20 + roundi(sin(x * 0.7)), 2, VINE)
	if stage in ["winter", "sprig"]:
		for i in 7 if stage == "winter" else 2:
			_twig(2 + i * 5 % 12, [14, 20, 9][i % 3] if stage == "winter" else 8 + i * 4, 2)
		return
	for i in 7 if young else 26:
		var y := rng.randi_range(6, 14) if young else rng.randi_range(8, 22)
		var x := rng.randi_range(2, 9) if young else rng.randi_range(1, 14)
		if x < 12 or y > 12:
			_leaf(x, y, 2 + rng.randi_range(0, 1), _pal(stage), stage == "leaves" and i % 2 == 0)
	_bunches(stage, kind, [Vector3i(2, 20, 4), Vector3i(9, 21, 4), Vector3i(6, 13, 4), Vector3i(11, 15, 4)])


## An arbour four cells wide and three deep, walked under: a vine up each of its front posts and over the rafters.
func arbour(stage: String, kind: String) -> void:
	rng.seed = 5
	var w := ARBOUR.x
	var h := ARBOUR.y
	var d := ARBOUR.z
	for x: int in [0, w - 2]:
		for z: int in [2, d - 4]:
			_post(x, z, h)
	for z: int in [2, d - 4]:
		for x in w:
			for dz in 2:
				_v(x, h, z + dz, WOOD)
				_v(x, h + 1, z + dz, WOOD_L)
	for x in range(1, w, 6):
		for z in d:
			_v(x, h + 2, z, WOOD_L)
			_v(x + 1, h + 2, z, WOOD_L)
	for x: int in [0, w - 2]:
		for y: int in [10, 20]:
			for z in range(4, d - 4):
				_v(x, y, z, CORD)
		_foot(clampi(x, 1, w - 2), d - 2, 1)
	if stage == "":
		return
	if stage == "planted":
		_planted(2, d - 2)
		_planted(w - 4, d - 2)
		return
	var young := stage in ["young", "sprig"]
	var bare := stage in ["winter", "sprig"]
	var top := 17 if young else h + 2
	for x: int in [1, w - 2]:
		for y in top:
			_v(clampi(x + roundi(sin(y * 0.5) * 0.8), 0, w - 1), y, d - 2, VINE)
		for y in range(3, top, 3):
			if bare:
				if y % 2 == 0:
					_v(clampi(x + 1 if x == 1 else x - 1, 0, w - 1), y, d - 1, VINE_D)
			else:
				_leaf(clampi(x + rng.randi_range(-1, 1), 1, w - 2), y + rng.randi_range(0, 1), d - 1, _pal(stage), stage == "leaves" or rng.randf() < 0.3)
	if young:
		return
	# The shoots over the rafters.
	for z in range(3, d - 1, 5):
		for x in range(1, w - 1):
			_v(x, h + 3, z + roundi(sin(x * 0.6 + z)), VINE)
	if bare:
		for i in 14:
			_twig(rng.randi_range(2, w - 4), h + 2, rng.randi_range(2, d - 2))
		return
	for i in 60 if stage == "leaves" else 95:
		var x := rng.randi_range(1, w - 2)
		var z := rng.randi_range(1, d - 2)
		# Leaves lying on the rafters, a gap here and there.
		if (x / 6 + z / 5) % 5 == 3:
			continue
		var y := h + 3 + rng.randi_range(0, 1)
		var pal := _pal(stage)
		_v(x, y, z, pal[0])
		_v(x - 1, y, z, pal[1])
		_v(x + 1, y, z, pal[1])
		_v(x, y, z + 1, pal[1])
		_v(x + 1, y - 1, z, pal[2])
		_v(x, y, z - 1, pal[0])
	for x in range(2, w - 1, 2):
		_leaf(clampi(x + rng.randi_range(-1, 1), 1, w - 2), h + rng.randi_range(-1, 3), d - 1, _pal(stage), stage == "leaves")
	var spots := []
	for x: int in [4, 10, 15, 21, 26]:
		spots.append(Vector3i(x, h - 2 - x % 3, d - 1))
	_bunches(stage, kind, spots)
