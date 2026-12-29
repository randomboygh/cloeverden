extends RefCounted
## Voxel models of the sunken boats (content/tools/sunken_boats, the user's pick of 2026-12-29: all three) and of the chest in
## them. Called by `VoxelArt.prop`; one cell is 8 voxels, the bow to the south (z grows to the viewer), y up. A hull is made
## upright (hull), then laid over on its side and nose, sunk into the sand and overgrown (lay).

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const HULL := Color(0.45, 0.37, 0.28)
const SIDE := Color(0.62, 0.52, 0.39)
const RIM := Color(0.8, 0.7, 0.53)
const INSIDE := Color(0.33, 0.27, 0.21)
const RIB := Color(0.66, 0.57, 0.43)
const WEED := [Color(0.25, 0.5, 0.28), Color(0.36, 0.62, 0.3), Color(0.2, 0.4, 0.26)]
const SHELL := [Color(0.72, 0.7, 0.62), Color(0.58, 0.57, 0.52)]


## The model by its name.
static func prop(model: String) -> VoxelModel:
	match model:
		"sunken_rowboat":
			return _squared(rowboat(), 5)
		"sunken_longboat":
			return _squared(longboat(), 8)
		"sunken_ribs":
			return _squared(ribs(), 7)
		"sunken_chest":
			return _squared(chest(), 2)
	return null


## Model `m`, made round 0, in the middle of a square of `n` cells a side.
static func _squared(m: VoxelModel, n: int) -> VoxelModel:
	var out := VoxelModel.new()
	for p: Vector3i in m.voxels:
		var at := p + Vector3i(n * 4, 0, n * 4)
		if at.x >= 0 and at.z >= 0 and at.x < n * 8 and at.z < n * 8:
			out.set_voxel(at, m.voxels[p])
	return out


## A number 0..1 of its own for voxel `p`.
static func rnd(p: Vector3i, salt: int) -> float:
	return absf(float(hash([p, salt]) % 10007)) / 10007.0


## A hull `long` voxels, `wide` to each side, `high`. `holes`: [from, to, on the left, how high its planks are left] along it, the
## ribs bare there.
static func hull(long: int, wide: int, high: int, holes: Array, thick := 1) -> Dictionary:
	var v := {}
	for z in long:
		# The bow at the south end, the stern square with cut corners.
		var bow := long - 1 - z
		var w := wide
		if bow < wide * 1.5:
			w = maxi(1, roundi(wide * sqrt(clampf((bow + 1) / (wide * 1.5), 0.0, 1.0))))
		if z < 3:
			w = wide - 2 + z / 2
		var up := high + (2 if bow < 7 else (1 if bow < 13 or z < 4 else 0))
		var rib := z % 7 in [3, 4]
		for x in range(-w, w):
			var side := x < -w + thick or x >= w - thick or bow < thick or z < thick
			var left := x < 0
			for y in up:
				# The bilge: narrower at the keel.
				var inset := 0 if y > 1 else 2 - y
				if x < -w + inset or x >= w - inset:
					continue
				side = x < -w + inset + thick or x >= w - inset - thick or bow < thick or z < thick
				var c := Vector3i(x, y, z)
				if y == 0:
					v[c] = HULL if (x + 64) % 4 else HULL * 0.8
					continue
				if side:
					var gone := false
					for h: Array in holes:
						var edge: float = h[3] + (rnd(Vector3i(0, 0, z), 3) * 3.0 - 1.0)
						if z >= h[0] and z < h[1] and left == h[2] and y > edge:
							gone = true
					if gone and not (rib and y < up - 1):
						continue
					v[c] = (RIM if y == up - 1 else SIDE * (0.84 if y % 3 == 0 else 1.0)) if not gone else RIB
				elif y == 1:
					v[c] = INSIDE if (x + 60) % 4 else INSIDE * 0.72
				elif rib and (y == 2 or x < -w + 2 + inset or x >= w - 2 - inset) and y < up - 1:
					v[c] = RIB
	return v


## Benches across hull `v` at the rows `rows`.
static func benches(v: Dictionary, rows: Array, y: int, wide: int) -> void:
	for z: int in rows:
		for x in range(-wide + 1, wide - 1):
			for d in 2:
				v[Vector3i(x, y, z + d)] = RIM * 0.9


## Turned by roll (round its length) and pitch, lifted, and what is under the sand left out; then weed and shells.
static func lay(v: Dictionary, roll: float, pitch: float, lift: float, middle: Vector3, salt: int, weeds := 0.1) -> VoxelModel:
	var m := VoxelModel.new()
	var b := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	var inv := b.inverse()
	var out := {}
	for z in range(-60, 60):
		for x in range(-30, 30):
			for y in range(0, 60):
				var p := inv * (Vector3(x, y - lift, z) + Vector3(0.5, 0.5, 0.5)) + middle
				var c := Vector3i(p.floor())
				if v.has(c):
					out[Vector3i(x, y, z)] = v[c]
	for p: Vector3i in out:
		m.set_voxel(p, (out[p] as Color) * (0.93 + 0.14 * rnd(p / 2, salt)))
	if weeds <= 0.0:
		return m
	for p: Vector3i in out:
		if out.has(p + Vector3i.UP):
			continue
		var patch := rnd(Vector3i(floori(p.x / 4.0), 0, floori(p.z / 4.0)), salt + 1)
		var r := rnd(p, salt + 2)
		if patch < weeds * 2.4 and r < 0.75:
			m.set_voxel(p, WEED[int(r * 100) % 3])
			if r < 0.16:
				for k in 1 + int(r * 25):
					m.set_voxel(p + Vector3i(0, k + 1, 0), WEED[(k + int(r * 100)) % 3])
		elif patch > 0.9 and r < 0.3:
			m.set_voxel(p, SHELL[int(r * 100) % 2])
	return m


## The stump of a mast.
static func mast(v: Dictionary, z: int, y0: int, tall: int) -> void:
	for y in range(y0, y0 + tall):
		for x in range(-1, 1):
			for d in 2:
				if y == y0 + tall - 1 and (x + d) % 2:
					continue
				v[Vector3i(x, y, z + d)] = RIB if x < 0 else SIDE


## A rowing boat, its side stove in.
static func rowboat() -> VoxelModel:
	var v := hull(38, 9, 7, [[8, 17, false, 2]])
	benches(v, [9, 21], 4, 8)
	return lay(v, 0.3, 0.1, -1.2, Vector3(0, 0, 19), 11)


## A fishing boat, the largest: a side gone, the ribs bare in the hole, a stump of the mast.
static func longboat() -> VoxelModel:
	var v := hull(62, 13, 10, [[16, 30, false, 3], [40, 46, true, 5]])
	benches(v, [12, 44], 6, 12)
	mast(v, 34, 1, 17)
	return lay(v, -0.24, -0.09, -1.5, Vector3(0, 0, 31), 23)


## What is left of an old boat: the keel, the ribs, the planks of the bow.
static func ribs() -> VoxelModel:
	var v := hull(54, 11, 11, [[0, 42, false, 2], [8, 40, true, 4]])
	for c: Vector3i in v.keys():
		if c.z % 7 not in [3, 4] and c.y > 1 and c.z < 42 and rnd(Vector3i(c.x / 30, c.y / 2, c.z / 7), 8) < 0.55:
			v.erase(c)
	return lay(v, 0.14, 0.05, -2.0, Vector3(0, 0, 27), 37, 0.16)


## The chest: old boards, rusty bands, shells on the lid.
static func chest(roll := 0.12) -> VoxelModel:
	var v := {}
	var wood := Color(0.72, 0.48, 0.27)
	var iron := Color(0.42, 0.4, 0.38)
	for y in 9:
		for z in range(-4, 5):
			for x in range(-7, 7):
				if y == 8 and (z == -4 or z == 4):
					continue
				var c := wood * (1.12 if y >= 6 else (0.84 if y % 3 == 0 else 1.0))
				if x in [-5, 4]:
					c = iron
				if y == 5:
					c = wood * 0.55
				if z == 4 and x in [-1, 0] and y in [4, 5, 6]:
					c = Color(1.0, 0.82, 0.32)
				v[Vector3i(x, y, z)] = c
	return lay(v, roll, 0.0, -0.5, Vector3.ZERO, 53, 0.09)
