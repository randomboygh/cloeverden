extends RefCounted
## Snowdrifts: where they lie and how high (shared by the server and the client). Low
## mounds on open level ground, banks along the foot of walls and collars round the
## trees' trunks; the client draws them (src/client/world/drifts.gd) and the bodies stand
## and walk on them (Body._drift). Both take the same mounds from `build`, so a drift is
## as high where it is drawn as where it is walked on.
##
## A drift is a faceted low dome (see the client's _make_mound) one unit across and one
## high, placed by a transform: [count, buffer] of MultiMesh transforms in world units.
## It shows and holds with the snow cover: its height times `size` (drift_size in the
## terrain shader), and only out to the share `size` of its base round its middle, so it
## sinks and shrinks as the snow melts.
##
## What a body stands on is kept in the world (`WorldData.drift_state`): the mounds of a
## chunk ("mounds", built a band of rows a call) and a grid of their tops over it
## ("grids", SAMPLES a cell each way), each made only near a body (`prepare`, one piece
## of work a frame) and marked stale by an edit near it (WorldData._drifts_stale), when
## the old one serves until the new one is made.

const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const CHUNK := WorldData.CHUNK
## One candidate column in this many, on a grid of every other column.
const SPARSITY := 12

## How big the drifts are for snow cover `snow` (Clock.snow): none below 0.3, full from
## 0.8 (drift_size in shaders/world.gdshader).
static func size_for(snow: float) -> float:
	return clampf((snow - 0.3) / 0.5, 0.0, 1.0)


# --- What a body stands on -----------------------------------------------------------


## Samples of a grid a cell, each way.
const SAMPLES := 2
const SIDE := CHUNK * SAMPLES
## Floats a sample: the level of the drift's foot (NAN for none), its height there at full
## size (cells), the sample's share of the way from the drift's middle to its rim.
const STRIDE := 3
## Grids kept at most (the least lately wanted go first); a body wants the 3 by 3 round it.
const GRIDS_MOST := 96
## prepare does a piece of work at most this often (ms), however many bodies ask.
const PREPARE_GAP := 15


## The drift at (x, z) (cells) of `size` (size_for): Vector2(level of its foot, level of
## its top), the top interpolated between the samples round; Vector2.INF where none is,
## its chunk's grid is not made yet, or the ground was dug from under it: the old grid
## serves for up to seconds after an edit (prepare), and it held a body in the air over the hole.
static func top_at(w, x: float, z: float, size: float) -> Vector2:
	if size <= 0.0 or w.drift_state.is_empty():
		return Vector2.INF
	var key := Vector2i(floori(x) >> WorldData.SHIFT, floori(z) >> WorldData.SHIFT)
	var g: PackedFloat32Array = w.drift_state.grids.get(key, PackedFloat32Array())
	if g.is_empty():
		return Vector2.INF
	var fx := clampf((x - key.x * CHUNK) * SAMPLES - 0.5, 0.0, SIDE - 1.001)
	var fz := clampf((z - key.y * CHUNK) * SAMPLES - 0.5, 0.0, SIDE - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var k := (iz * SIDE + ix) * STRIDE
	var base := NAN
	var v := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var at := [k, k + STRIDE, k + SIDE * STRIDE, k + (SIDE + 1) * STRIDE]
	for i in 4:
		var j: int = at[i]
		if is_nan(g[j]) or g[j + 2] > size:
			continue
		base = g[j] if is_nan(base) else maxf(base, g[j])
		v[i] = g[j + 1] * size
	if is_nan(base) or not Mat.is_solid(w.get_cell(floori(x), roundi(base) - 1, floori(z))):
		return Vector2.INF
	var tx := fx - ix
	var tz := fz - iz
	return Vector2(base, base + lerpf(lerpf(v[0], v[1], tx), lerpf(v[2], v[3], tx), tz))


## Makes, a piece a call and nearest first, what the bodies at `p` (cells) need: the
## grids of the 3 by 3 chunks round it and the mounds those are drawn from. Called by a
## body's step while drifts show; does nothing more often than PREPARE_GAP.
static func prepare(w, p: Vector3) -> void:
	var st := _state(w)
	var now := Time.get_ticks_msec()
	if now < st.next:
		return
	st.next = now + PREPARE_GAP
	st.tick += 1
	var c := Vector2i(floori(p.x) >> WorldData.SHIFT, floori(p.z) >> WorldData.SHIFT)
	var wanted: Array[Vector2i] = [c]
	for d: Vector2i in WorldData.AROUND:
		wanted.append(c + d)
	for k in wanted:
		if st.grids.has(k):
			st.used[k] = st.tick
	for k in wanted:
		if st.grids.has(k) and not st.grid_stale.has(k):
			continue
		if _work_for(w, st, k):
			return
	if st.grids.size() > GRIDS_MOST:
		_forget_old(st)


## One piece of the work the grid of chunk `key` waits on: a band of the mounds of a
## chunk round it, or the grid itself once they are all there. False when there is
## nothing to do for it now (its chunks are not all made yet).
static func _work_for(w, st: Dictionary, key: Vector2i) -> bool:
	var ready := true
	for d: Vector2i in [Vector2i.ZERO] + WorldData.AROUND:
		var k: Vector2i = key + d
		if st.mounds.has(k) and not st.stale.has(k):
			continue
		if not _chunks_made(w, k):
			if not st.mounds.has(k):
				ready = false
			continue
		_mound_band(w, st, k)
		return true
	if not ready:
		return false
	if _grid_band(st, key):
		st.grid_stale.erase(key)
		st.used[key] = st.tick
	return true


## Whether chunk `key` and the eight round it are made and final (the mounds look at
## the ground round each column).
static func _chunks_made(w, key: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.ZERO] + WorldData.AROUND:
		var c = w.chunks.get(key + d)
		if c == null or not c.final:
			return false
	return true


## The world's drift_state, made on first need.
static func _state(w) -> Dictionary:
	if w.drift_state.is_empty():
		w.drift_state = {"mounds": {}, "band_ends": {}, "bands": {}, "grids": {}, "grid_parts": {}, "stale": {}, "grid_stale": {},
			"used": {}, "next": 0, "tick": 0}
	return w.drift_state


## Builds the first band of the mounds of chunk `key` not built yet (shared_band).
static func _mound_band(w, st: Dictionary, key: Vector2i) -> void:
	var parts: Array = st.bands.get(key, [])
	shared_band(w, key, 0 if parts.is_empty() else maxi(0, parts.find(null)))


## Band `b` of the mounds of chunk `key` ([count, buffer] as build_band, not to be
## changed), built once for the bodies (prepare) and the client's drawing alike: that
## band of the chunk's mounds when they are made and fresh (`band_ends` keeps where each
## band ends in them), else the band built now or by whichever asked first. With the last band the
## mounds are the chunk's (when the chunks round it are made, as prepare needs), and the
## grids drawn from the old ones are stale.
static func shared_band(w, key: Vector2i, b: int) -> Array:
	var st := _state(w)
	if st.mounds.has(key) and not st.stale.has(key):
		var all: PackedFloat32Array = st.mounds[key]
		var ends: PackedInt32Array = st.band_ends[key]
		var part := all.slice(0 if b == 0 else ends[b - 1], ends[b])
		return [part.size() / 12, part]
	var parts: Array = st.bands.get(key, [])
	if parts.is_empty():
		parts = [null, null, null, null]
		st.bands[key] = parts
	if parts[b] == null:
		parts[b] = build_band(w, key.x * CHUNK, key.y * CHUNK, CHUNK, b)
	var out: Array = parts[b]
	if not parts.has(null):
		st.bands.erase(key)
		if _chunks_made(w, key):
			var buf := PackedFloat32Array()
			var ends := PackedInt32Array()
			for part: Array in parts:
				buf.append_array(part[1])
				ends.append(buf.size())
			st.stale.erase(key)
			st.mounds[key] = buf
			st.band_ends[key] = ends
			for d: Vector2i in [Vector2i.ZERO] + WorldData.AROUND:
				if st.grids.has(key + d):
					st.grid_stale[key + d] = true
	return out


## Rows of a grid drawn a call (prepare): a grid is GRID_BANDS pieces of work.
const GRID_BANDS := 4


## Draws the next band of rows of the grid of chunk `key` from the mounds of it and of
## the chunks round it; with the last band the grid replaces the chunk's old one. True
## when the grid is done.
static func _grid_band(st: Dictionary, key: Vector2i) -> bool:
	var part: Array = st.grid_parts.get(key, [])
	if part.is_empty():
		var fresh := PackedFloat32Array()
		fresh.resize(SIDE * SIDE * STRIDE)
		for i in range(0, fresh.size(), STRIDE):
			fresh[i] = NAN
		part = [0, fresh]
	var b: int = part[0]
	var g: PackedFloat32Array = part[1]
	var rows := SIDE / GRID_BANDS
	var x0 := key.x * CHUNK
	var z0 := key.y * CHUNK
	for d: Vector2i in [Vector2i.ZERO] + WorldData.AROUND:
		var buf: PackedFloat32Array = st.mounds.get(key + d, PackedFloat32Array())
		for i in range(0, buf.size(), 12):
			_raster(g, buf, i, x0, z0, b * rows, (b + 1) * rows)
	if b + 1 < GRID_BANDS:
		st.grid_parts[key] = [b + 1, g]
		return false
	st.grid_parts.erase(key)
	st.grids[key] = g
	return true


## Draws the mound at `i` of `buf` into rows za..zb of grid `g` of the chunk at x0, z0:
## where its top is the highest yet, the sample takes its foot, height and share of the
## way to its rim.
static func _raster(g: PackedFloat32Array, buf: PackedFloat32Array, i: int, x0: int, z0: int, za: int, zb: int) -> void:
	# The transform: columns bx, by (the height, and the top's lean), bz (bx and bz lie
	# flat), origin o; to the dome's own base (radius 0.5) by the inverse of bx, bz.
	var bxx := buf[i] / CELL
	var bxz := buf[i + 8] / CELL
	var bzx := buf[i + 2] / CELL
	var bzz := buf[i + 10] / CELL
	var lx := buf[i + 1] / CELL
	var lz := buf[i + 9] / CELL
	var ox := buf[i + 3] / CELL
	var oz := buf[i + 11] / CELL
	var foot := buf[i + 7] / CELL
	var high := buf[i + 5] / CELL
	var det := bxx * bzz - bzx * bxz
	if absf(det) < 0.000001:
		return
	# Twice the inverse: a point's share of the way to the rim straight away.
	var ia := 2.0 * bzz / det
	var ib := -2.0 * bzx / det
	var ic := -2.0 * bxz / det
	var id := 2.0 * bxx / det
	var leans := absf(lx) + absf(lz) > 0.001
	var reach := (absf(bxx) + absf(bzx) + absf(bxz) + absf(bzz)) * 0.5
	var ax := maxi(0, floori((ox - reach - x0) * SAMPLES))
	var ae := mini(SIDE - 1, ceili((ox + reach - x0) * SAMPLES))
	var az := maxi(za, floori((oz - reach - z0) * SAMPLES))
	var ze := mini(zb - 1, ceili((oz + reach - z0) * SAMPLES))
	var step := 1.0 / SAMPLES
	for sz in range(az, ze + 1):
		var qz := z0 + (sz + 0.5) * step - oz
		for sx in range(ax, ae + 1):
			var qx := x0 + (sx + 0.5) * step - ox
			var u := ia * qx + ib * qz
			var v := ic * qx + id * qz
			var r := sqrt(u * u + v * v)
			if r >= 1.0:
				continue
			var up := profile(r)
			if leans:
				# The point of the dome over q: where its top leans, its height and its place
				# on the base depend on each other; two rounds settle them.
				for n in 2:
					var px := qx - lx * up
					var pz := qz - lz * up
					u = ia * px + ib * pz
					v = ic * px + id * pz
					r = sqrt(u * u + v * v)
					if r >= 1.0:
						break
					up = profile(r)
				if r >= 1.0:
					continue
			var top := high * up
			var j := (sz * SIDE + sx) * STRIDE
			if is_nan(g[j]) or foot + top > g[j] + g[j + 1]:
				g[j] = foot
				g[j + 1] = top
				g[j + 2] = r


## The dome's height (share of the whole) at the share `r` of its base's radius from the
## middle: straight between the rings of the client's _make_mound (radius 0.5, 0.4, 0.22, 0
## at height 0, 0.5, 0.85, 1).
static func profile(r: float) -> float:
	if r >= 0.8:
		return (1.0 - r) * 2.5
	if r >= 0.44:
		return 0.5 + (0.8 - r) * (0.35 / 0.36)
	return 0.85 + (0.44 - r) * (0.15 / 0.44)


## Drops the grids no body wanted lately, down to GRIDS_MOST.
static func _forget_old(st: Dictionary) -> void:
	var keys: Array = st.grids.keys()
	keys.sort_custom(func(a, b): return st.used.get(a, 0) < st.used.get(b, 0))
	for i in keys.size() - GRIDS_MOST:
		st.grids.erase(keys[i])
		st.grid_stale.erase(keys[i])
		st.used.erase(keys[i])


# --- Where the drifts lie ---------------------------------------------------------------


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
	var p := centre * CELL
	buf.append_array([basis.x.x, basis.y.x, basis.z.x, p.x, basis.x.y, basis.y.y, basis.z.y, p.y,
		basis.x.z, basis.y.z, basis.z.z, p.z])
