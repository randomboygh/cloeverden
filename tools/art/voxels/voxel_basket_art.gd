extends RefCounted
## Voxel models of the hanging baskets of flowers (bundle plants/hanging_basket): a wicker bowl on three cords with moss
## at its rim, flowers over it and stems trailing down. Called by `VoxelArt.drop`; one cell is 8 voxels, the middle at 0
## (the light things' way: VoxelProps.standing, hung), z grows to the viewer.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const WICKER := Color(0.68, 0.48, 0.27)
const WICKER_LIGHT := Color(0.82, 0.62, 0.38)
const WICKER_DARK := Color(0.47, 0.31, 0.17)
const CORD := Color(0.62, 0.52, 0.36)
const CORD_DARK := Color(0.46, 0.37, 0.25)
const MOSS := Color(0.36, 0.46, 0.2)
const LEAF := Color(0.27, 0.5, 0.2)
const LEAF_LIGHT := Color(0.42, 0.65, 0.27)
const LEAF_DARK := Color(0.17, 0.36, 0.17)

## Petals, their shaded side and the eye of the flower, by the colour's name.
const PETALS := {
	"yellow": [Color(0.98, 0.82, 0.25), Color(0.86, 0.6, 0.14), Color(0.6, 0.36, 0.12)],
	"white": [Color(0.97, 0.96, 0.92), Color(0.78, 0.8, 0.86), Color(0.97, 0.78, 0.22)],
	"red": [Color(0.88, 0.22, 0.2), Color(0.65, 0.12, 0.17), Color(0.98, 0.8, 0.3)],
	"pink": [Color(0.96, 0.6, 0.72), Color(0.82, 0.38, 0.55), Color(0.99, 0.9, 0.6)],
	"orange": [Color(0.97, 0.56, 0.18), Color(0.8, 0.37, 0.1), Color(0.5, 0.24, 0.1)],
	"violet": [Color(0.66, 0.45, 0.86), Color(0.46, 0.28, 0.68), Color(0.98, 0.86, 0.45)],
	"blue": [Color(0.38, 0.55, 0.93), Color(0.23, 0.36, 0.74), Color(0.98, 0.92, 0.7)],
}
const PIED := ["pink", "white", "violet", "yellow"]

## The kinds of baskets: how wide the bowl is and how deep, how high the flowers stand over the rim, how many of them,
## how many stems trail and how far down.
const KINDS := {
	"a": {"r": 5.0, "deep": 6, "dome": 2.6, "blooms": 13, "stems": [0.05, 0.45, 2.5, 3.0, 3.6, 4.4, 5.6], "trail": [7, 4, 5, 8, 4, 3, 5], "stem_blooms": 2},
	"b": {"r": 4.5, "deep": 6, "dome": 4.4, "blooms": 24, "stems": [0.1, 0.6, 2.4, 3.1, 3.9, 4.7, 5.5], "trail": [2, 1, 1, 2, 2, 2, 2], "stem_blooms": 1},
	"c": {"r": 4.5, "deep": 6, "dome": 1.8, "blooms": 5, "stems": [0.0, 0.45, 0.8, 2.45, 2.85, 3.2, 4.0, 5.4], "trail": [9, 12, 5, 4, 13, 8, 6, 6], "stem_blooms": 6},
}
## The rim's level: the bowl is under it.
const RIM := 15


static func basket(kind := "a", colours: Array = PIED) -> VoxelModel:
	var k: Dictionary = KINDS[kind]
	var m := VoxelModel.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + kind.unicode_at(0)
	var r: float = k.r
	var deep: int = k.deep
	# The bowl: rows of wicker, over and under by turns, a lighter plait at the rim.
	for y in deep:
		var ry := r * sqrt(1.0 - pow(float(deep - 1 - y) / (deep + 0.4), 3.0))
		for v: Vector2i in _disc(ry):
			var edge := Vector2(v).length() > ry - 1.5
			if not edge and y > 0:
				continue
			var a := int(round(Vector2(v).angle() / TAU * 20.0))
			var c := WICKER_LIGHT if y == deep - 1 else (WICKER if posmod(a + y, 2) == 0 else WICKER_DARK)
			m.set_voxel(Vector3i(v.x, RIM - deep + 1 + y, v.y), c)
	# Moss and leaves in a dome over the rim.
	var skin := []
	var dome: float = k.dome
	for y in range(0, ceili(dome) + 1):
		var ry := (r - 0.3) * sqrt(maxf(0.0, 1.0 - pow(y / (dome + 0.6), 2.0)))
		var up := (r - 0.3) * sqrt(maxf(0.0, 1.0 - pow((y + 1) / (dome + 0.6), 2.0)))
		for v: Vector2i in _disc(ry):
			var p := Vector3i(v.x, RIM + 1 + y, v.y)
			m.set_voxel(p, MOSS if y == 0 else _leaf(p, rng))
			if Vector2(v).length() > up - 0.7:
				skin.append(p)
	# Stems over the rim and down, most at the sides, so the wicker is seen between them (angle PI / 2 is to the viewer).
	for i in k.stems.size():
		var a: float = k.stems[i]
		var long: int = k.trail[i]
		var out := r + 0.8
		for d in range(-1, long + 1):
			var sway := a + 0.1 * sin(d * 0.8 + i)
			var p := Vector3i(roundi(cos(sway) * out), RIM - d, roundi(sin(sway) * out))
			m.set_voxel(p, LEAF_LIGHT if d % 3 == 0 else (LEAF if d < long else LEAF_DARK))
			if posmod(d, 3) == 1 and d < long:
				var side := Vector3i(1, 0, 0) if absf(cos(sway)) < 0.75 else Vector3i(0, 0, 1)
				m.set_voxel(p + side * (1 if d % 2 == 0 else -1), LEAF_DARK)
			if not colours.is_empty() and d >= 1 and (d + i) % int(k.stem_blooms) == 0 and d >= long - 3 and d % 2 == long % 2:
				var pet: Array = PETALS[colours[(i + d) % colours.size()]]
				m.set_voxel(p, pet[0])
				m.set_voxel(p + Vector3i.DOWN, pet[1])
	# Blooms over the dome, kept apart: petals about an eye, lying on the dome's top and standing on its steep side.
	var taken := []
	for tries in 2500:
		if colours.is_empty() or taken.size() >= int(k.blooms):
			break
		var p: Vector3i = skin[rng.randi() % skin.size()]
		var near := false
		for t: Vector3i in taken:
			near = near or Vector3(t - p).length() < (3.2 if tries < 1200 else 2.6)
		if near:
			continue
		taken.append(p)
		var pet: Array = PETALS[colours[taken.size() % colours.size()]]
		var steep := p.z > r * 0.5
		var eye := p + (Vector3i(0, 0, 1) if steep else Vector3i.UP)
		var under := Vector3i.DOWN if steep else Vector3i(0, 0, 1)
		m.set_voxel(eye, pet[2])
		for o: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), -under]:
			m.set_voxel(eye + o, pet[0])
		m.set_voxel(eye + under, pet[1])
	# Three cords from the rim to the knot over the middle.
	var top := RIM + 9
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0 + 0.35
		for y in range(RIM, top + 1):
			var out := (r - 0.4) * (1.0 - float(y - RIM) / (top - RIM))
			var p := Vector3i(roundi(cos(a) * out), y, roundi(sin(a) * out))
			m.set_voxel(p, CORD if y % 3 != 0 else CORD_DARK)
	m.set_voxel(Vector3i(0, top, 0), CORD_DARK)
	return m


static func _leaf(p: Vector3i, rng: RandomNumberGenerator) -> Color:
	var x := rng.randf() * 0.5 - p.x * 0.04 - p.z * 0.03 + (p.y - RIM) * 0.08
	return LEAF_LIGHT if x > 0.5 else (LEAF_DARK if x < 0.12 else LEAF)


## The points of a round of radius `r` about the middle voxel.
static func _disc(r: float) -> Array:
	var out := []
	var most := ceili(r)
	for z in range(-most, most + 1):
		for x in range(-most, most + 1):
			if Vector2(x, z).length() <= r:
				out.append(Vector2i(x, z))
	return out
