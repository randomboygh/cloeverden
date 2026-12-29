extends RefCounted
## The model of an ivy on a wall: its stems climb from the root over the wall's open face and its leaves lie on them, a
## voxel or two out. Worked out from the root's seed, the wall and the ivy's age alone, so one that grows keeps every
## stem and leaf it had. Drawn in the wall's own axes: x along it, y up, z out of it.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const CELL := 8
## What a cell of the wall is to the ivy: nothing it may touch (a window, a door), the open air beside the wall, the wall.
enum { SHUT, AIR, WALL }
## How long the longest stem grows, in voxels, and how far off a stem its leaves lie.
const LONGEST := 74.0
const LEAF_OFF := 3
## Shades of the leaves: outline, dark, middle, light, glint.
const GREEN: Array[Color] = [Color("24402a"), Color("34592f"), Color("4a7a38"), Color("6c9d47"), Color("98be5f")]
const TURNING: Array[Color] = [Color("4a3018"), Color("7d4a1e"), Color("b06a26"), Color("d18f38"), Color("e8b757")]
const RED: Array[Color] = [Color("451522"), Color("701f2a"), Color("9c2f30"), Color("c24a35"), Color("e07a48")]
const DRY: Array[Color] = [Color("3a2219"), Color("5b3322"), Color("7a452b"), Color("94593a"), Color("a86c48")]
const STEM: Array[Color] = [Color("5d4937"), Color("7b6249")]
## A leaf's voxels: [x, y, shade], from its stalk down.
const LEAVES := [
	[[0, 0, 4], [1, 0, 3], [0, -1, 3], [1, -1, 2], [0, -2, 1]],
	[[-1, 0, 3], [0, 0, 4], [1, 0, 2], [-1, -1, 2], [0, -1, 3], [1, -1, 1], [0, -2, 1]],
	[[0, 0, 3], [1, 0, 2], [0, -1, 2], [1, -1, 1]],
	[[-1, 0, 4], [0, 0, 3], [-1, -1, 3], [0, -1, 2], [-1, -2, 1]],
]


## The stems and leaves of the ivy of `salt` rooted at voxel `root` of a wall, `open` telling of a cell of it (along, up)
## whether the ivy may lie there: {"stems": [[x, y, born, thick]], "leaves": [[x, y, born, kind, out, chance]]}.
static func plan(salt: int, root: int, open: Callable) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var stems := []
	var leaves := []
	# [x, y, way (radians from up), born, thick]
	var tips := []
	for i in 5:
		tips.append([float(root) + rng.randf_range(-2.0, 2.0), 0.0, lerpf(-1.15, 1.15, i / 4.0) + rng.randf_range(-0.2, 0.2), i % 2 * 3.0, true])
	while not tips.is_empty() and stems.size() < 1600:
		var tip: Array = tips.pop_back()
		var x: float = tip[0]
		var y: float = tip[1]
		var way: float = tip[2]
		var born: float = tip[3]
		var lean := way
		while born < LONGEST:
			way = lerpf(way, lean * 0.8, 0.1) + rng.randf_range(-0.35, 0.35)
			var nx := x + sin(way)
			var ny := y + cos(way)
			if not _free(open, nx, ny):
				# Round what is in the way: along the wall's top, beside a window.
				var turned := false
				for t: float in [0.7, -0.7, 1.4, -1.4]:
					if _free(open, x + sin(way + t), y + cos(way + t)):
						way += t
						lean = clampf(way, -1.5, 1.5)
						turned = true
						break
				if not turned:
					break
				born += 0.5
				continue
			x = nx
			y = ny
			born += 1.0
			stems.append([floori(x), floori(y), born, tip[4]])
			if rng.randf() < 0.075:
				tips.append([x, y, clampf(way + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 1.1), -1.7, 1.7), born + 4.0, false])
			for k in 2:
				if rng.randf() < 0.62:
					var lx := x + rng.randf_range(-LEAF_OFF, LEAF_OFF)
					var ly := y + rng.randf_range(-LEAF_OFF, LEAF_OFF)
					leaves.append([floori(lx), floori(ly), born + rng.randf_range(3.0, 12.0), rng.randi() % LEAVES.size(), rng.randf(), rng.randf()])
	return {"stems": stems, "leaves": leaves}




static func _free(open: Callable, x: float, y: float) -> bool:
	return y >= 0.0 and open.call(floori(x / CELL), floori(y / CELL)) == WALL


## Whether a leaf's voxel may lie at `x`, `y`: over the wall, or hanging over its edge.
static func _over(open: Callable, x: int, y: int) -> bool:
	return y >= 0 and open.call(floori(x / float(CELL)), floori(y / float(CELL))) != SHUT


## The ivy of `p` (plan) at `age` (0 just planted, 1 grown): `turned` of its leaves red (0 to 1), `fallen` of them gone.
static func grown(p: Dictionary, open: Callable, age: float, turned := 0.0, fallen := 0.0, full := 1.0):
	var m := VoxelModel.new()
	var reach := lerpf(5.0, LONGEST + 12.0, age)
	for s: Array in p.stems:
		# (Bare tips would run ahead of the leaves; without leaves only the older stems read as stems.)
		if s[2] <= reach - 7.0 and (s[3] or fallen < 0.5):
			m.set_voxel(Vector3i(s[0], s[1], 0), STEM[1 if (s[0] + s[1]) % 3 == 0 else 0])
	var leaves: Array = p.leaves.filter(func(l: Array) -> bool: return l[2] <= reach)
	# The lower lie over the upper, so each shows its lit top; one that has another right beside it is left out.
	leaves.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] or a[1] == b[1] and a[0] < b[0])
	var taken := {}
	for l: Array in leaves:
		var at := Vector2i(l[0], l[1])
		var chance: float = l[5]
		if not _free(open, at.x, at.y) or taken.has(at):
			continue
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			taken[at + d] = true
		if chance < fallen or l[4] * 7.0 - floorf(l[4] * 7.0) > full:
			continue
		# The leaves of a patch turn together: a slow wave over the wall and each leaf's own chance.
		var patch := 0.5 + 0.28 * sin(l[0] * 0.17 + l[1] * 0.11) + 0.22 * sin(l[1] * 0.31 - l[0] * 0.07)
		var when := clampf(patch * 0.7 + l[4] * 0.3, 0.0, 1.0)
		var tones := GREEN
		if fallen > 0.6:
			tones = DRY
		elif turned > when + 0.12:
			tones = RED
		elif turned > when:
			tones = TURNING
		# A leaf in three lies deeper, in the shade of the others.
		var deep := 1 if l[4] < 0.35 else 0
		for v: Array in LEAVES[l[3]]:
			var x: int = l[0] + v[0]
			var y: int = l[1] + v[1]
			if _over(open, x, y):
				m.set_voxel(Vector3i(x, y, 1), tones[maxi(v[2] - deep, 0)])
				m.voxels.erase(Vector3i(x, y, 0))
	return m
