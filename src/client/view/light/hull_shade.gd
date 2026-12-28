extends RefCounted
## The shadow a vessel's model throws on itself in the sun or the moon (Boats), worked out a voxel face at a time: a
## face turned to the light is in shade where a ray from its middle toward the light meets a voxel of the model. The
## vessel's own mesh carries it as ChunkMesher.SHADED_VOXEL (world.gdshader's light() takes such a face as in the
## sun's shadow), so the shadows of the seats and the sides on the floor move with the hull to the voxel. The sun's
## shadow map could not draw them: laid on the world's texels, the shadows of a hull gliding over them came and went
## as dark spots, so the hull casts into the map only from copies that cannot reach its inside (Boats._casters).
##
## Made once a model: its voxels as a box of bytes, its mesh's faces in order, and those that something of the model
## stands before (the rest are never shaded: the hull's outside, the gunwale's top). The faces shaded by a way of the
## light are worked out once a quantized way (key_of, way_of) and kept (CACHE ways).

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")

## The light's way is taken in this many steps round (azimuth) and up (elevation, from the horizon to straight up):
## a turn of the vessel or of the sun shades again only at a new step.
const AZ_STEPS := 64
const EL_STEPS := 32
## The ways of the light kept worked out, at most.
const CACHE := 96
## Farther than any voxel of a model.
const FAR := 1 << 20
## The ways worked out at once, at most (others started are dropped).
const JOBS := 4

## The model (a VoxelModel) and how many of its lowest rows stand in the water.
var model
var sunk := 0
## The model's mesh with no face shaded.
var mesh: ArrayMesh
## Its arrays (Mesh.ARRAY_*), the faces' UV2 as built (no face shaded).
var arrays: Array
var _uv2: PackedVector2Array
## The model's box of voxels: its lowest corner, its size and a byte a voxel (1 for one that blocks the light).
var _lo := Vector3i.ZERO
var _size := Vector3i.ZERO
var _grid := PackedByteArray()
## The mesh's faces (a quad each, in order): the voxel and its side (ChunkMesher.DIRS index) in w.
var _faces: Array[Vector4i] = []
## The faces some voxel of the model stands before, the only ones it may shade: their indices.
var _open := PackedInt32Array()
## The shaded faces' indices (PackedInt32Array) by a way's key (key_of).
var _cache := {}
## The ways being worked out: by key, {"next": the next of _open to look at, "out": the shaded faces so far}.
var _jobs := {}
## How high the middle of the lowest face it may shade sits over the water (voxels of the model; INF for none) and
## the top of its box: a copy of the model moved away from the light until its top is below that face, along the
## light, casts nothing on it (Boats._casters).
var low := INF
var top := 0.0


## `of` a VoxelModel; `waterline` how high the water stands on it (voxels from its lowest): the faces under it
## do not count for `low`.
func _init(of, waterline := 0.0) -> void:
	model = of
	sunk = roundi(waterline)
	var faces := []
	mesh = model.build_mesh(faces, VoxelContour.LONG, sunk)
	arrays = mesh.surface_get_arrays(0)
	_uv2 = arrays[Mesh.ARRAY_TEX_UV2]
	for f: Vector4i in faces:
		_faces.append(f)
	if model.voxels.is_empty():
		return
	var lo := Vector3i(FAR, FAR, FAR)
	var hi := -lo
	for p: Vector3i in model.voxels:
		lo = Vector3i(mini(lo.x, p.x), mini(lo.y, p.y), mini(lo.z, p.z))
		hi = Vector3i(maxi(hi.x, p.x), maxi(hi.y, p.y), maxi(hi.z, p.z))
	_lo = lo
	_size = hi - lo + Vector3i.ONE
	top = float(hi.y + 1)
	_grid.resize(_size.x * _size.y * _size.z)
	# The highest voxel at each x and at each z (glass lets the light through).
	var top_x := PackedInt32Array()
	top_x.resize(_size.x)
	top_x.fill(-FAR)
	var top_z := PackedInt32Array()
	top_z.resize(_size.z)
	top_z.fill(-FAR)
	for p: Vector3i in model.voxels:
		if model.glass.has(p):
			continue
		var q := p - lo
		_grid[(q.y * _size.z + q.z) * _size.x + q.x] = 1
		top_x[q.x] = maxi(top_x[q.x], p.y)
		top_z[q.z] = maxi(top_z[q.z], p.y)
	# A face may be shaded only by a voxel before it and not lower than it (the light comes from above): a top by
	# any voxel higher up, a side by one past it along its normal.
	var high := -FAR
	for y in top_x:
		high = maxi(high, y)
	for i in _faces.size():
		var f := _faces[i]
		var d := f.w
		var q := Vector3i(f.x, f.y, f.z) - lo
		var before := false
		if d == ChunkMesher.FACE_TOP:
			before = high > f.y
		elif d == ChunkMesher.FACE_BOTTOM:
			before = false
		else:
			var dir: Vector3i = ChunkMesher.DIRS[d]
			var along: PackedInt32Array = top_x if dir.x != 0 else top_z
			var c := q.x if dir.x != 0 else q.z
			var step := dir.x + dir.z
			var k := c + step
			while k >= 0 and k < along.size() and not before:
				before = along[k] >= f.y
				k += step
		if before:
			_open.append(i)
			var middle := f.y + (1.0 if d == ChunkMesher.FACE_TOP else 0.5)
			if middle >= lo.y + waterline:
				low = minf(low, middle)


## The key of the quantized way toward the light `way` (the model's own space, its length 1): -1 for none (the light
## at or under the horizon).
static func key_of(way: Vector3) -> int:
	if way.y <= 0.01:
		return -1
	var az := posmod(roundi(atan2(way.x, way.z) / TAU * AZ_STEPS), AZ_STEPS)
	var el := clampi(roundi(asin(clampf(way.y, 0.0, 1.0)) / (PI * 0.5) * EL_STEPS), 1, EL_STEPS)
	return az * (EL_STEPS + 1) + el


## The way toward the light that key `key` (key_of) stands for, its length 1.
static func way_of(key: int) -> Vector3:
	var az := float(key / (EL_STEPS + 1)) / AZ_STEPS * TAU
	var el := float(key % (EL_STEPS + 1)) / EL_STEPS * PI * 0.5
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


## The faces (indices into the mesh's quads) the model shades itself on with the light the way of key `key`
## (key_of; none for -1), worked out by at most `faces` faces a call: null until done (a phone's browser works a
## way out over a few frames, a hull turning picks up the newest way after it).
func shaded(key: int, faces := FAR):
	if key < 0:
		return PackedInt32Array()
	if _cache.has(key):
		return _cache[key]
	var job: Dictionary = _jobs.get(key, {})
	if job.is_empty():
		if _jobs.size() >= JOBS:
			_jobs.clear()
		job = {"next": 0, "out": PackedInt32Array()}
		_jobs[key] = job
	var way := way_of(key)
	var out: PackedInt32Array = job.out
	var next: int = job.next
	var stop := mini(_open.size(), next + faces)
	while next < stop:
		var i := _open[next]
		next += 1
		var f := _faces[i]
		var n: Vector3i = ChunkMesher.DIRS[f.w]
		if Vector3(n).dot(way) <= 0.0:
			# Turned from the light: dark anyway.
			continue
		var from := Vector3(f.x - _lo.x, f.y - _lo.y, f.z - _lo.z) + Vector3(0.5, 0.5, 0.5) + Vector3(n) * 0.51
		if _blocked(from, way):
			out.append(i)
	job.next = next
	job.out = out
	if next < _open.size():
		return null
	_jobs.erase(key)
	if _cache.size() >= CACHE:
		_cache.clear()
	_cache[key] = out
	return out


## The arrays of the model's mesh with faces `faces` (shaded) shaded.
func shaded_arrays(faces: PackedInt32Array) -> Array:
	var uv2 := _uv2.duplicate()
	var add := 16384.0 * ChunkMesher.SHADED_VOXEL
	for i: int in faces:
		for v in range(i * 4, i * 4 + 4):
			var u := uv2[v]
			u.x += add
			uv2[v] = u
	var out := arrays.duplicate()
	out[Mesh.ARRAY_TEX_UV2] = uv2
	return out


## Whether a ray from `from` (the model's box, in voxels from its lowest corner) the way `way` meets a voxel that
## blocks the light before it leaves the box (cell by cell, Amanatides and Woo).
func _blocked(from: Vector3, way: Vector3) -> bool:
	var cell := Vector3i(floori(from.x), floori(from.y), floori(from.z))
	var step := Vector3i(1 if way.x > 0.0 else -1, 1 if way.y > 0.0 else -1, 1 if way.z > 0.0 else -1)
	var next := Vector3(INF, INF, INF)
	var each := Vector3(INF, INF, INF)
	for a in 3:
		if absf(way[a]) > 1e-6:
			each[a] = absf(1.0 / way[a])
			next[a] = (float(cell[a] + (1 if step[a] > 0 else 0)) - from[a]) / way[a]
	while cell.x >= 0 and cell.y >= 0 and cell.z >= 0 and cell.x < _size.x and cell.y < _size.y and cell.z < _size.z:
		if _grid[(cell.y * _size.z + cell.z) * _size.x + cell.x] != 0:
			return true
		if next.x < next.y and next.x < next.z:
			cell.x += step.x
			next.x += each.x
		elif next.y < next.z:
			cell.y += step.y
			next.y += each.y
		else:
			cell.z += step.z
			next.z += each.z
	return false
