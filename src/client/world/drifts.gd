extends RefCounted
## Snowdrifts: low mounds on open level ground, banks along the foot of walls and
## collars round the trees' trunks, that show up with the snow cover and
## sink and shrink as it melts (drift_size in the terrain shader). They are drawn
## with the terrain shader, so they take the snow colour and the stepped
## light, and they are never walked on: the body passes through them.

const Mat := preload("res://src/shared/content/materials.gd")
const Mesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## The mound's own colour where the snow pattern leaves a texel bare: a snow tone.
const SHADE := Color(0.68, 0.71, 0.79)
## One candidate column in this many, on a grid of every other column.
const SPARSITY := 12
## A mound is lit like the flat ground around it (its normals point up, so the toon
## light gives it no hard band); its relief is a soft shade baked into COLOR.a, the cap
## brighter than the field. The side turned from the sun or the moon is shaded by the
## terrain shader (DRIFT_UNLIT in world.gdshader), wherever the light is now; the mound
## also casts its own thin shadow.
## The body has to be visibly lighter than the field: a shadow crescent alone, with
## no body to belong to, reads as a hollow.
const RELIEF := 0.16


## A faceted low dome one unit across and one high, flat shaded, with the vertex data
## the terrain shader expects.
static func mound_mesh() -> ArrayMesh:
	var sides := 8
	# Rings from the base up: radius and height as fractions.
	var rings := [Vector2(0.5, 0.0), Vector2(0.4, 0.5), Vector2(0.22, 0.85)]
	var verts := PackedVector3Array()
	# The outward normal of each vertex's facet, with the shade of that facet in w.
	var normals := PackedVector4Array()
	for i in rings.size():
		var lower: Vector2 = rings[i]
		var upper: Vector2 = rings[i + 1] if i + 1 < rings.size() else Vector2(0.0, 1.0)
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var p00 := Vector3(cos(a0) * lower.x, lower.y, sin(a0) * lower.x)
			var p01 := Vector3(cos(a1) * lower.x, lower.y, sin(a1) * lower.x)
			var p10 := Vector3(cos(a0) * upper.x, upper.y, sin(a0) * upper.x)
			var p11 := Vector3(cos(a1) * upper.x, upper.y, sin(a1) * upper.x)
			_triangle(verts, normals, p00, p10, p01)
			if upper.x > 0.0:
				_triangle(verts, normals, p01, p10, p11)
	var n := verts.size()
	# UV marks a drift for the terrain shader, which shrinks it as the snow melts:
	# 4 plus the vertex's place on the round base.
	var uvs := PackedVector2Array()
	uvs.resize(n)
	for i in n:
		uvs[i] = Vector2(4.0, 4.0) + Vector2(verts[i].x, verts[i].z)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	# No tile (see Mesher.pack): colour from COLOR only, shaded by COLOR.a.
	uv2.fill(Vector2(Mesher.pack(Mesher.NO_TILE, 0, 0), 0.0))
	var colors := PackedColorArray()
	colors.resize(n)
	for i in n:
		var c := SHADE
		# Vertex colours are stored in 8 bits, so a shade above 1 would be clamped:
		# it travels halved and the shader doubles it.
		c.a = normals[i].w * 0.5
		colors[i] = c
	var flat := PackedVector3Array()
	flat.resize(n)
	flat.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = flat
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _triangle(verts: PackedVector3Array, normals: PackedVector4Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	# Godot's front faces wind clockwise, which puts the right-hand cross product on
	# the inside: a triangle whose cross product points outward is turned around, and
	# `nrm` is kept as the outward normal either way.
	if nrm.dot(a + b + c) > 0.0:
		var t := b
		b = c
		c = t
	else:
		nrm = -nrm
	var shade := 1.0 + RELIEF * 0.6 * nrm.y
	var v := Vector4(nrm.x, nrm.y, nrm.z, shade)
	verts.append_array([a, b, c])
	normals.append_array([v, v, v])


## Mound transforms for the cells x0..x0+size, z0..z0+size (a chunk from the origin
## by default): [count, MultiMesh buffer]. Mounds lie on level loose ground under the
## open sky with level open ground all around, a few cells apart, each of its own
## size and shape (one mound, a ridge, a heap), drawn out west to east as the
## prevailing wind leaves them; banks lie along the foot of walls (_walls) and collars
## round the trees' trunks (_trunks).
static func build(w, x0 := 0, z0 := 0, size := WorldData.CHUNK) -> Array:
	return _build_rows(w, x0, z0, size, z0, z0 + size)


## A chunk's drifts are built a band of rows at a time (REND-101: the whole chunk was
## 1.4 ms on a PC, 5-9 ms at worst, one frame of a phone's 14-90 ms): band `b` of BANDS,
## [count, buffer] as `build`; the bands of a chunk joined in order are its drifts.
const BANDS := 4


static func build_band(w, x0: int, z0: int, size: int, b: int) -> Array:
	var rows := ceili(size / float(BANDS))
	return _build_rows(w, x0, z0, size, z0 + b * rows, mini(z0 + size, z0 + (b + 1) * rows))


## The drifts of the chunk of `size` at x0, z0 whose cells lie in rows za..zb.
static func _build_rows(w, x0: int, z0: int, size: int, za: int, zb: int) -> Array:
	var buf := PackedFloat32Array()
	var count := 0
	var rng := RandomNumberGenerator.new()
	var sea: int = w.sea_level
	var x1: int = x0 + size
	for z in range((za + 1) & ~1, zb, 2):
		for x in range((x0 + 1) & ~1, x1, 2):
			if hash(Vector2i(x, z)) % SPARSITY != 0:
				continue
			var y: int = w.surface_y(x, z)
			if y <= sea or y >= w.size_y - 1 or not Mat.can_slope(w.get_cell(x, y - 1, z)) \
					or w.slope_mask(x, y - 1, z) != WorldData.FULL or w.roof_level(x, z) != y - 1:
				continue
			var flat := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if w.surface_y(x + dx, z + dz) != y or w.get_cell(x + dx, y, z + dz) != Mat.AIR:
						flat = false
			if not flat:
				continue
			rng.seed = hash(Vector3i(x, y, z))
			var turn := Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
			var centre := Vector3(x + 0.5 + rng.randf_range(-0.3, 0.3), y, z + 0.5 + rng.randf_range(-0.3, 0.3))
			# Some drifts are a ridge of two humps drawn out downwind, some a heap of
			# three, the rest one mound (MOUND_SHAPES).
			var shape := rng.randf()
			var more := 0 if shape < MOUND_SHAPES.x else (1 if shape < MOUND_SHAPES.y else 2)
			# Most are small, a few big (up to MOUND_MAX): as big as the level ground
			# round them lets them be.
			var grow := pow(rng.randf(), MOUND_SKEW)
			var r := lerpf(MOUND_MIN, MOUND_MAX, grow)
			var reach := 1.0 if more == 0 else 2.0
			r = minf(r, (_flat_radius(w, x, y, z, ceili(r * reach)) + 1.0) / reach)
			var h := rng.randf_range(0.16, 0.4) * lerpf(1.0, 2.0, inverse_lerp(MOUND_MIN, MOUND_MAX, maxf(r, MOUND_MIN)))
			_mound(buf, rng, turn, centre, r, h)
			count += 1
			for i in more:
				var along := turn.x * (rng.randf_range(0.45, 0.8) * r * (1.0 if i == 0 else -0.8))
				var aside := turn.z * rng.randf_range(-0.25, 0.25) * r
				_mound(buf, rng, turn, centre + along + aside, r * rng.randf_range(0.45, 0.75), h * rng.randf_range(0.55, 0.9))
				count += 1
	count += _walls(w, buf, rng, x0, za, x1, zb)
	count += _trunks(w, buf, rng, x0, za, x1, zb)
	return [count, buf]


## Shares of the drifts that are one mound (x), a ridge of two (y - x), a heap of three.
const MOUND_SHAPES := Vector2(0.4, 0.75)
## A mound's length in world units, the smallest and the biggest, and how rare the big
## ones are (the power a random share is raised to).
const MOUND_MIN := 0.9
const MOUND_MAX := 6.0
const MOUND_SKEW := 2.2


## How many rings of cells round (x, z), up to `most`, are level ground at `y` under
## the open sky, past the 3 by 3 already checked (1 if only those). Each ring is checked
## at every other cell.
static func _flat_radius(w, x: int, y: int, z: int, most: int) -> int:
	for k in range(2, most + 1):
		for t in range(-k, k + 1, 2):
			for c in [Vector2i(x + t, z - k), Vector2i(x + t, z + k), Vector2i(x - k, z + t), Vector2i(x + k, z + t)]:
				if w.surface_y(c.x, c.y) != y or w.get_cell(c.x, y, c.y) != Mat.AIR or w.roof_level(c.x, c.y) != y - 1:
					return k - 1
	return maxi(most, 1)


## One mound at `centre` (cells), `r` world units long, `h` high, turned by `turn`, drawn out
## along it and leaning its top a little downwind (east, as the wind leaves it) or,
## now and then, the other way.
static func _mound(buf: PackedFloat32Array, rng: RandomNumberGenerator, turn: Basis, centre: Vector3, r: float, h: float) -> void:
	var lean := rng.randf_range(-0.12, 0.3) * r
	var shape := Basis(Vector3(r, 0.0, 0.0), Vector3(lean, h, rng.randf_range(-0.08, 0.08) * r),
		Vector3(0.0, 0.0, r * rng.randf_range(0.4, 0.8)))
	_put(buf, turn * shape, centre)


## Banks of snow the wind heaps against a wall (a building's, a cliff's, a step of the
## land a level or more high): the open level ground at its foot takes a long low mound
## along it in one column of WALL_SPARSITY, half sunk in the wall. The prevailing wind
## blows from the west, so the banks on a wall's lee (east of it) are the biggest and the
## ones it blows against the smallest; each is as long as the wall runs on both sides of
## it and as deep as the open ground in front lets it be.
const WALL_SPARSITY := 2
## The sides a wall may stand on from the open column, the lee first: west, north, south, east.
const WALL_SIDES := [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)]
## A bank's size on each of those sides against the lee's.
const WALL_SIZE := [1.0, 0.8, 0.8, 0.6]
## A bank's length along the wall in world units, the smallest and the biggest.
const BANK_MIN := 1.2
const BANK_MAX := 2.6
## How far a bank reaches out from the wall in world units, the most (on the lee).
const BANK_OUT := 0.8
## A bank's height in world units, the most (below a cell, as every drift: see drift_size).
const BANK_HIGH := 0.46


static func _walls(w, buf: PackedFloat32Array, rng: RandomNumberGenerator, x0: int, z0: int, x1: int, z1: int) -> int:
	var count := 0
	for z in range(z0, z1):
		for x in range(x0, x1):
			if hash(Vector3i(x, z, 7)) % WALL_SPARSITY != 0:
				continue
			var y: int = w.surface_y(x, z)
			if not _open_ground(w, x, y, z):
				continue
			for k in WALL_SIDES.size():
				var d: Vector2i = WALL_SIDES[k]
				var high := _wall_height(w, x + d.x, y, z + d.y)
				if high == 0:
					continue
				var along := Vector2i(absi(d.y), absi(d.x))
				# How far the wall runs on each side with open ground at its foot, and how
				# far the open ground reaches out from it.
				var run := mini(_wall_run(w, x, y, z, d, along), _wall_run(w, x, y, z, d, -along))
				var room := 0
				while room < 2 and _level_open(w, x - d.x * (room + 1), y, z - d.y * (room + 1)):
					room += 1
				rng.seed = hash(Vector3i(x, y, z) * 3 + Vector3i(k, 0, 0))
				var size: float = WALL_SIZE[k]
				var length := minf(lerpf(BANK_MIN, BANK_MAX, pow(rng.randf(), 1.5)) * size, (run * 2 + 1.6) * CELL)
				var out := minf(rng.randf_range(0.55, 1.0) * BANK_OUT * size, (room + 0.9) * CELL)
				var h := minf(rng.randf_range(0.6, 1.0) * BANK_HIGH * size, high * CELL * 0.9)
				# The middle on the wall's face, a little into the open, and a little along it.
				var centre := Vector3(x + 0.5 + d.x * 0.45, y, z + 0.5 + d.y * 0.45) \
					+ Vector3(along.x, 0.0, along.y) * rng.randf_range(-0.3, 0.3)
				# A mound one unit across: the scale along the wall is its length, out of
				# it twice its reach (the half of it inside the wall is hidden).
				var sx := length if along.x != 0 else out * 2.0
				var sz := length if along.y != 0 else out * 2.0
				_put(buf, Basis(Vector3(sx, 0.0, 0.0), Vector3(0.0, h, 0.0), Vector3(0.0, 0.0, sz)), centre)
				count += 1
				break
	return count


## Collars of snow round the foot of the trees' trunks in cells x0..x1, z0..z1 standing on
## level open ground (the crown lets the snow through), drawn out to the trunk's lee.
static func _trunks(w, buf: PackedFloat32Array, rng: RandomNumberGenerator, x0: int, z0: int, x1: int, z1: int) -> int:
	var count := 0
	for col: Vector2i in w.trees_in(WorldData.chunk_key(x0, z0)):
		if col.x < x0 or col.y < z0 or col.x >= x1 or col.y >= z1:
			continue
		var y: int = w.surface_y(col.x, col.y) - 1
		while y > 0 and w.get_cell(col.x, y, col.y) == Mat.LOG:
			y -= 1
		y += 1
		if y <= w.sea_level or not Mat.can_slope(w.get_cell(col.x, y - 1, col.y)):
			continue
		var level := true
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			if not _level_open(w, col.x + d.x, y, col.y + d.y):
				level = false
		if not level:
			continue
		rng.seed = hash(Vector3i(col.x, y, col.y) * 5)
		var r := rng.randf_range(0.9, 1.4)
		var h := rng.randf_range(0.16, 0.28)
		var centre := Vector3(col.x + 0.5 + rng.randf_range(0.15, 0.35), y, col.y + 0.5 + rng.randf_range(-0.1, 0.1))
		_put(buf, Basis(Vector3(r * rng.randf_range(1.1, 1.35), 0.0, 0.0), Vector3(0.0, h, 0.0), Vector3(0.0, 0.0, r)), centre)
		count += 1
	return count


## Whether column (x, z) is loose level ground at `y` under the open sky, above the sea.
static func _open_ground(w, x: int, y: int, z: int) -> bool:
	return y > w.sea_level and y < w.size_y - 1 and Mat.can_slope(w.get_cell(x, y - 1, z)) \
		and w.slope_mask(x, y - 1, z) == WorldData.FULL and w.roof_level(x, z) == y - 1


## Whether column (x, z) is level open ground at `y` (any ground, leaves count as sky).
static func _level_open(w, x: int, y: int, z: int) -> bool:
	return w.surface_y(x, z) == y and w.roof_level(x, z) == y - 1 and w.slope_mask(x, y - 1, z) == WorldData.FULL


## How many cells of wall stand in column (x, z) from level `y` up (up to 3): full blocks,
## neither a slope's top nor a tree's trunk nor water; 0 for none.
static func _wall_height(w, x: int, y: int, z: int) -> int:
	var high := 0
	while high < 3:
		var m: int = w.get_cell(x, y + high, z)
		if m == Mat.AIR or m == Mat.WATER or m == Mat.LEAVES or not Mat.is_solid(m) or w.slope_mask(x, y + high, z) != WorldData.FULL \
				or m == Mat.LOG and w.tree_at(Vector2i(x, z)) >= 0:
			break
		high += 1
	return high


## How many columns (up to 3) past (x, z) along `step` are open level ground at `y` with
## a wall at their side `d`.
static func _wall_run(w, x: int, y: int, z: int, d: Vector2i, step: Vector2i) -> int:
	for i in range(1, 4):
		var cx := x + step.x * i
		var cz := z + step.y * i
		if not _level_open(w, cx, y, cz) or _wall_height(w, cx + d.x, y, cz + d.y) == 0:
			return i - 1
	return 3


## One mound shaped by `basis` (world units) with its middle at `centre` (cells).
static func _put(buf: PackedFloat32Array, basis: Basis, centre: Vector3) -> void:
	var p := PixelView.snap(centre * CELL)
	buf.append_array([basis.x.x, basis.y.x, basis.z.x, p.x, basis.x.y, basis.y.y, basis.z.y, p.y,
		basis.x.z, basis.y.z, basis.z.z, p.z])
