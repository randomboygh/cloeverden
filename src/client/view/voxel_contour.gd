extends RefCounted
## The contour round a model of voxels (VoxelModel): a dark line one pixel of the picture wide where the thing ends
## on the screen. It is part of the model's own mesh, so a thing with its contour is still one draw call with one
## material: no second pass, no texture, no shader of its own, and what is not a thing of voxels pays nothing.
##
## The outline of voxels on the screen runs only along their sharp edges, where a face that is seen meets one that
## is not. Each such edge is laid as a strip of no width, its four corners two by two on the edge: NORMAL is the seen
## face's, UV.x 1 on the two outer corners, UV2.x the word WORD (the flag CONTOUR), UV2.y the way the unseen face
## looks and from where the strip may be shown (see `add`). world.gdshader moves the outer corners a pixel out of the
## thing when, in the view shown, the one face is seen and the other is not; else the strip keeps no width and draws
## nothing. Other shaders (the blueprint's ghosts, the editor) draw nothing of it either.
##
## Whether the thing itself goes on close behind an edge (a lid's rim, a barrel's hoops, a step of a voxel or two:
## no line there) is looked up here once a model, along the line of sight past the edge at the camera's usual tilt.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")

## The thing's own surface less than this many voxels lower behind an edge keeps the line off it.
const STEP := 4
## The free voxels kept round the model's box, so no lookup needs a bound (STEP + 1 and one).
const PAD := 6

## The ways a face looks, in eighths of a turn from the north as seen from above (N 0, E 2, S 4, W 6), and down.
const DOWN := 8
## From where a strip along a top's edge may be shown: the edge behind the top (the viewer looks the way the unseen
## side looks), beside it with that side on the right, on the left. A side's edges have all three.
const BEHIND := 16
const RIGHT := 32
const LEFT := 64
const ALL := BEHIND | RIGHT | LEFT

## Whether the models built from now on take a contour.
static var on := true


## The way `way` as steps of a voxel.
static func _dir(way: int) -> Vector3i:
	match way:
		0: return Vector3i(0, 0, -1)
		2: return Vector3i(1, 0, 0)
		4: return Vector3i(0, 0, 1)
		6: return Vector3i(-1, 0, 0)
	return Vector3i(0, -1, 0)


## Adds the contour of the model with `voxels` (Vector3i -> Color) to `buf`; returns how many strips it took.
## `goes_on`: where the thing goes on past its cells, so has no end there (VoxelModel.goes_on). `sunk`: how many of
## its lowest rows stand in the water (a boat's): on the picture it ends at the water.
static func add(voxels: Dictionary, buf: MeshBuffers, goes_on := 0, sunk := 0) -> int:
	if not on or voxels.is_empty():
		return 0
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	if sunk > 0:
		var dry := {}
		for p: Vector3i in voxels:
			if p.y >= lo.y + sunk:
				dry[p] = voxels[p]
		lo.y += sunk
		voxels = dry
		if voxels.is_empty():
			return 0
	var size := hi - lo + Vector3i.ONE * (1 + 2 * PAD)
	var sx := size.x
	var sy := size.x * size.z
	var strides := Vector3i(1, sy, sx)
	var solid := PackedByteArray()
	solid.resize(sy * size.y)
	var which := PackedInt32Array()
	which.resize(solid.size())
	var at := PackedInt32Array()
	var cols := PackedColorArray()
	at.resize(voxels.size())
	cols.resize(voxels.size())
	var n := 0
	for p: Vector3i in voxels:
		var i := (p.x - lo.x + PAD) + (p.z - lo.z + PAD) * sx + (p.y - lo.y + PAD) * sy
		solid[i] = 1
		which[i] = n
		at[n] = i
		cols[n] = voxels[p]
		n += 1
	for t in 5:
		if goes_on & (1 << t):
			var d := _dir(2 * t)
			var step := d.x * strides.x + d.y * strides.y + d.z * strides.z
			var end := lo if d.x + d.y + d.z < 0 else hi
			for p: Vector3i in voxels:
				if (d.x != 0 and p.x == end.x) or (d.y != 0 and p.y == end.y) or (d.z != 0 and p.z == end.z):
					var i := (p.x - lo.x + PAD) + (p.z - lo.z + PAD) * sx + (p.y - lo.y + PAD) * sy
					for k in range(1, PAD + 1):
						solid[i + step * k] = 1
	# Only a voxel with an open side can have an edge.
	var rim := PackedInt32Array()
	for i in at:
		if not (solid[i + 1] and solid[i - 1] and solid[i + sy] and solid[i - sy] and solid[i + sx] and solid[i - sx]):
			rim.append(i)
	var marks := PackedInt32Array()
	marks.resize(solid.size())
	var none := [Vector2.ZERO, Vector2.ZERO, Vector2(1.0, 0.0), Vector2(1.0, 0.0)]
	var word := float(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, ChunkMesher.CONTOUR))
	var count := 0
	# The edges by the way their unseen face looks: a top's with each side, then each side's with the bottom and
	# with the sides next to it.
	for kind in 16:
		var seen := Vector3i.UP if kind < 4 else _dir(2 * (kind & 3))
		var way: int = 2 * kind if kind < 4 else (DOWN if kind < 8 else (2 * (kind & 3) + (2 if kind < 12 else 6)) & 7)
		var unseen := _dir(way)
		var s := seen.x * strides.x + seen.y * strides.y + seen.z * strides.z
		var u := unseen.x * strides.x + unseen.y * strides.y + unseen.z * strides.z
		marks.fill(0)
		var found := PackedInt32Array()
		if kind < 4:
			# The two ways along the edge: the viewer's up with the unseen side on the right, on the left.
			var r := unseen.z * strides.x - unseen.x * strides.z
			for i in rim:
				if solid[i + s] or solid[i + u] or solid[i + s + u]:
					continue
				var j := i + u
				var m := 0
				if not (solid[j + u] or solid[j + 2 * u]):
					# Beside: free along the line of sight, and no other part of it a pixel or two on.
					if not (solid[j + r] or solid[j + r - sy] or solid[j + 2 * r - sy] or solid[j + 2 * r - 2 * sy]
							or solid[j + 3 * r - 2 * sy] or solid[j + 3 * r - 3 * sy] or solid[j + 4 * r - 3 * sy]):
						m |= RIGHT
					if not (solid[j - r] or solid[j - r - sy] or solid[j - 2 * r - sy] or solid[j - 2 * r - 2 * sy]
							or solid[j - 3 * r - 2 * sy] or solid[j - 3 * r - 3 * sy] or solid[j - 4 * r - 3 * sy]):
						m |= LEFT
				if not (solid[j + u] or solid[j + u - sy] or solid[j + 2 * u - sy] or solid[j + 2 * u - 2 * sy]
						or solid[j + 3 * u - 2 * sy] or solid[j + 3 * u - 3 * sy] or solid[j + 4 * u - 3 * sy]
						or solid[i + 2 * sy] or solid[i + 3 * sy] or solid[i + 4 * sy] or solid[i - u + 5 * sy]):
					m |= BEHIND
				if m:
					marks[i] = m
					found.append(i)
		else:
			for i in rim:
				if solid[i + s] or solid[i + u] or solid[i + s + u]:
					continue
				var j := i + u
				# The line of sight goes down and in under the seen face.
				if (solid[j - sy] or solid[j - sy - s] or solid[j - 2 * sy - s] or solid[j - 2 * sy - 2 * s]
						or solid[j - 3 * sy - 2 * s] or solid[j - 3 * sy - 3 * s] or solid[j - 4 * sy - 3 * s]):
					continue
				if solid[j + u] or solid[j + 2 * u] or (way == DOWN and (solid[j + 3 * u] or solid[j + 4 * u - s])):
					continue
				marks[i] = ALL
				found.append(i)
		# The axis the edge runs along, and the way along it that winds the strip to face the viewer.
		var axis := 1 if kind >= 8 else (2 if (unseen.x if kind < 4 else seen.x) != 0 else 0)
		var step := strides[axis]
		var along := Vector3.ZERO
		along[axis] = 1.0
		var back := along.cross(Vector3(unseen)).dot(Vector3(seen)) > 0.0
		var corner := (Vector3(seen) + Vector3(unseen)).max(Vector3.ZERO) + Vector3(lo) - Vector3.ONE * PAD
		for i in found:
			var m := marks[i]
			if marks[i - step] == m:
				continue
			var long := 0
			var sum := Color(0.0, 0.0, 0.0, 0.0)
			var j := i
			while marks[j] == m:
				sum += cols[which[j]]
				long += 1
				j += step
			var col := sum / float(long)
			col.a = 0.5
			var p := Vector3(i % sx, i / sy, (i % sy) / sx) + corner
			var q := p + along * long
			buf.quad([q, p, p, q] if back else [p, q, q, p], Vector3(seen), none, col, Vector2(word, float(way + m)))
			count += 1
	return count


## The UV2s of a model's mesh with the thing turned `eighths` of a turn clockwise as seen from above, its corners and
## normals turned with it by hand (what lies on the ground, Props.show_drops: one mesh a chunk).
static func turned(uv2s: PackedVector2Array, eighths: int) -> PackedVector2Array:
	var word := float(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, ChunkMesher.CONTOUR))
	var out := uv2s.duplicate()
	for i in out.size():
		if out[i].x == word:
			var v := int(out[i].y)
			if (v & 15) < DOWN:
				out[i].y = float((v & ~7) | ((v + eighths) & 7))
	return out
