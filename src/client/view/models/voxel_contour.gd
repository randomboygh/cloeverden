extends RefCounted
## The contour round a model of voxels (VoxelModel): a dark line one pixel of the picture wide where the thing ends
## on the screen. It is part of the model's own mesh, so a thing with its contour is still one draw call with one
## material: no second pass, no texture, no shader of its own, and what is not a thing of voxels pays nothing.
##
## The outline of voxels on the screen runs only along their sharp edges, where a face that is seen meets one that
## is not. Each such edge is laid as a strip of no width, its four corners two by two on the edge: NORMAL is the seen
## face's, UV.x 1 on the two outer corners, UV.y which way along the edge a corner may go a little past the thing's
## end, UV2.x the word of the flag CONTOUR, UV2.y the way the unseen face looks and from where the strip may be shown
## (see `add`). world.gdshader moves the outer corners a pixel out of the thing when, in the view shown, the one face
## is seen and the other is not; else the strip keeps no width and draws nothing. Other shaders (the blueprint's
## ghosts, the editor) draw nothing of it either.
##
## Whether the thing itself goes on close behind an edge (a lid's rim, a barrel's hoops, a step of a voxel or two:
## no line there) is looked up here once a model, along the lines of sight past the edge (_sight) of the eight views
## the camera rests at, at its usual tilt.

const TableLock := preload("res://src/shared/content/table_lock.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")

## How a mesh takes the contour of its model: not at all, in strips as long as their edge goes, or in strips a voxel
## long each (the heat's sway shifts a thing row by row, see PropMeshes).
enum { NONE, LONG, EACH }

## The thing's own surface less than this many voxels lower behind an edge keeps the line off it.
const STEP := 4
## The free voxels kept round the model's box, so no lookup needs a bound (a line of sight goes STEP + 1 out).
const PAD := 6

## The ways a face looks, in eighths of a turn from the north as seen from above (N 0, E 2, S 4, W 6), and down.
const DOWN := 8
## The first of the five bits that say from where a strip may be shown: the view looks away over the edge (the way
## the unseen side of a top looks, or against a seen side) or up to two eighths of a turn off it, from the left (the
## first bit) to the right.
const LOOKS := 16
## A strip over another a step out and down (or in and down, under a side), which draws the same pixels at the usual
## tilt: shown neither where the view is steeper (a top's) nor where it is lower (a side's foot).
const STEPPED := 512

## Whether the models built from now on take a contour (set_on). Without it a mesh is as if there were none: nothing of
## it is built or drawn.
static var on := true
## The cells that must be free of the thing for a strip to be shown, from its voxel: by kind of the edge (`add`) and
## look, [the look's bit, Array of Vector3i]; as steps in a grid by its strides (_steps). Filled under TableLock.memo:
## PropMeshes' worker asks too.
static var _cells := []
static var _steps_by := {}


## The contour on or off (Settings `contour`); true when it changed, what is drawn then to be made anew
## (Props.recontour, Boats.recontour).
static func set_on(value: bool) -> bool:
	if on == value:
		return false
	on = value
	return true


## The way `way` as steps of a voxel.
static func _dir(way: int) -> Vector3i:
	match way:
		0: return Vector3i(0, 0, -1)
		2: return Vector3i(1, 0, 0)
		4: return Vector3i(0, 0, 1)
		6: return Vector3i(-1, 0, 0)
	return Vector3i(0, -1, 0)


## The seen face's way and the unseen's of the edges of kind `kind`: a top's with each side, then each side's with
## the bottom and with the sides next to it.
static func _edge(kind: int) -> Array:
	if kind < 4:
		return [Vector3i.UP, 2 * kind]
	var side := 2 * (kind & 3)
	return [_dir(side), DOWN if kind < 8 else (side + (2 if kind < 12 else 6)) & 7]


## The cells, from a voxel, that the thing must leave free for the edge of its faces `seen` and `unseen` to have a
## line in the view looking (up the screen) along `look`: those the line of sight just past the edge goes through
## until it is STEP lower, and a pixel or two farther out at the edge's height (no line fills so narrow a gap).
static func _sight(seen: Vector3i, unseen: Vector3i, look: Vector2) -> Array[Vector3i]:
	var up := Vector3(look.x, 0.0, look.y)
	var right := Vector3(-look.y, 0.0, look.x)
	var run := Vector3(seen).cross(Vector3(unseen))
	run += up * run.y
	var away := Vector3(unseen) + up * unseen.y
	# The way out over the edge on the picture, as the shader takes it: up or down, or aside if the edge is steep.
	var out := Vector2(run.dot(up), -run.dot(right))
	if out.dot(Vector2(away.dot(right), away.dot(up))) < 0.0:
		out = -out
	var side := up * signf(out.y) if absf(out.y) > absf(out.x) * 0.99 else right * signf(out.x)
	var edge := (Vector3.ONE + Vector3(seen) + Vector3(unseen)) * 0.5
	var down := up + Vector3.DOWN
	var own := [Vector3i.ZERO, seen, unseen, seen + unseen]
	var cells: Array[Vector3i] = []
	# How far out, and from where to where along the line of sight (voxels of height).
	var lines := [[0.5, 0.0, float(STEP)], [1.5, -0.5, 0.5], [2.5, -0.5, 0.5]]
	if look.x != 0.0 and look.y != 0.0:
		lines.append([0.1, 0.0, float(STEP)])
	for line: Array in lines:
		var t: float = line[1] + 0.0625
		while t < line[2]:
			var cell := Vector3i((edge + side * line[0] + down * t).floor())
			if not own.has(cell) and not cells.has(cell):
				cells.append(cell)
			t += 0.125
	# Nor is there one in the gap between a shelf and the next, up to four voxels high.
	var shut := unseen if unseen == Vector3i.DOWN else seen
	if shut == Vector3i.DOWN or (shut == Vector3i.UP and look.is_equal_approx(Vector2(unseen.x, unseen.z))):
		cells.append_array([shut * 2, shut * 3, shut * 4, shut * 5 - (seen + unseen - shut)])
	return cells


## `_sight` of every kind of edge and look the edge is an outline in, worked out once.
static func _all_cells() -> Array:
	if _cells.is_empty():
		for kind in 16:
			var edge := _edge(kind)
			var seen: Vector3i = edge[0]
			var unseen := _dir(edge[1])
			# The look over the edge, and how far off it the edge is still an outline: a top's two eighths, a side's one,
			# with the unseen side turned away.
			var over := Vector2(unseen.x, unseen.z) if kind < 4 else -Vector2(seen.x, seen.z)
			var looks := []
			for k in range(-2, 3):
				var look := over.rotated(-k * PI * 0.25).snapped(Vector2.ONE * 0.0001)
				if absi(k) < 2 or kind < 4:
					if kind < 8 or look.dot(Vector2(unseen.x, unseen.z)) > -0.01:
						looks.append([LOOKS << (k + 2), _sight(seen, unseen, look)])
			_cells.append(looks)
	return _cells


## `_all_cells` as steps in a grid whose next voxels along x, y and z are `strides` apart: by kind [the looks' bits,
## the steps by look].
static func _steps(strides: Vector3i) -> Array:
	TableLock.memo.lock()
	if not _steps_by.has(strides):
		var all := []
		for looks: Array in _all_cells():
			var bits := PackedInt32Array()
			var lists: Array[PackedInt32Array] = []
			for look: Array in looks:
				var steps := PackedInt32Array()
				for c: Vector3i in look[1]:
					steps.append(c.x * strides.x + c.y * strides.y + c.z * strides.z)
				bits.append(look[0])
				lists.append(steps)
			all.append([bits, lists])
		_steps_by[strides] = all
	var found: Array = _steps_by[strides]
	TableLock.memo.unlock()
	return found


## Adds the contour of `model` to `buf` while there is one (`on`), as `lay` does; returns how many strips it took.
static func add(model, buf: MeshBuffers, how := LONG, sunk := 0) -> int:
	return lay(model, buf, how, sunk) if on and how != NONE and not model.no_contour else 0


## Lays the contour of `model` (VoxelModel) into `buf` in strips as `how` says (LONG, EACH), switched on or not (the glow
## round a storage found is of them too, FoundGlow); returns how many it took. It
## has none where the thing goes on past its cells (VoxelModel.goes_on), and its strips carry the thing's own flags
## (VoxelModel.marks). `sunk`: how many of its lowest rows stand in the water (a boat's): on the picture it ends at the
## water. It writes nothing of its own but the table kept by _steps, so a worker thread may do it.
static func lay(model, buf: MeshBuffers, how := LONG, sunk := 0) -> int:
	var voxels: Dictionary = model.voxels
	if voxels.is_empty():
		return 0
	var goes_on: int = model.goes_on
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
	# The box in steps of 16 voxels, so that the models share a few tables of steps (_steps).
	var size := hi - lo + Vector3i.ONE * (1 + 2 * PAD)
	var sx := (size.x + 15) & ~15
	var sy := sx * ((size.z + 15) & ~15)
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
	# The voxels by their open faces: the top, then the north, east, south and west.
	var faces: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array(),
		PackedInt32Array()]
	for i in at:
		if not solid[i + sy]:
			faces[0].append(i)
		if not solid[i - sx]:
			faces[1].append(i)
		if not solid[i + 1]:
			faces[2].append(i)
		if not solid[i + sx]:
			faces[3].append(i)
		if not solid[i - 1]:
			faces[4].append(i)
	var marks := PackedInt32Array()
	marks.resize(solid.size())
	var word := float(ChunkMesher.pack(ChunkMesher.NO_TILE, 0, ChunkMesher.CONTOUR | model.marks))
	var sights := _steps(strides)
	var count := 0
	for kind in 16:
		var edge := _edge(kind)
		var seen: Vector3i = edge[0]
		var way: int = edge[1]
		var unseen := _dir(way)
		var s := seen.x * strides.x + seen.y * strides.y + seen.z * strides.z
		var u := unseen.x * strides.x + unseen.y * strides.y + unseen.z * strides.z
		var su := s + u
		var bits: PackedInt32Array = sights[kind][0]
		var lists: Array[PackedInt32Array] = sights[kind][1]
		var found := PackedInt32Array()
		for i in faces[0 if kind < 4 else 1 + (kind & 3)]:
			if solid[i + u] or solid[i + su]:
				continue
			var m := 0
			for k in bits.size():
				var free := true
				for d in lists[k]:
					if solid[i + d]:
						free = false
						break
				if free:
					m |= bits[k]
			if m:
				if kind < 8 and solid[i + u - s]:
					m |= STEPPED
				marks[i] = m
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
			if how == LONG and marks[i - step] == m:
				continue
			var long := 0
			var sum := Color(0.0, 0.0, 0.0, 0.0)
			var j := i
			while marks[j] == m and (long == 0 or how == LONG):
				sum += cols[which[j]]
				long += 1
				j += step
			var col := sum / float(long)
			col.a = 0.5
			var p := Vector3(i % sx, i / sy, (i % sy) / sx) + corner
			var q := p + along * long
			# Past the ends where the thing ends too (the way cross(seen, unseen) goes is 1).
			var turn := -1.0 if back else 1.0
			var past_p := 0.0 if solid[i - step] or solid[i - step + u] else -turn
			var past_q := 0.0 if solid[j] or solid[j + u] else turn
			if back:
				buf.quad4(q, p, p, q, Vector3(seen), Vector2(0.0, past_q), Vector2(0.0, past_p), Vector2(1.0, past_p),
					Vector2(1.0, past_q), col, Vector2(word, float(way + m)))
			else:
				buf.quad4(p, q, q, p, Vector3(seen), Vector2(0.0, past_p), Vector2(0.0, past_q), Vector2(1.0, past_q),
					Vector2(1.0, past_p), col, Vector2(word, float(way + m)))
			count += 1
		for i in found:
			marks[i] = 0
	return count


## The UV2s of a model's mesh with the thing turned `eighths` of a turn clockwise as seen from above, its corners and
## normals turned with it by hand (what lies on the ground, Props.show_drops: one mesh a chunk).
static func turned(uv2s: PackedVector2Array, eighths: int) -> PackedVector2Array:
	var out := uv2s.duplicate()
	for i in out.size():
		var word := int(out[i].x)
		if word % 64 == ChunkMesher.NO_MATERIAL and (word / 16384) & ChunkMesher.CONTOUR:
			var v := int(out[i].y)
			if (v & 15) < DOWN:
				out[i].y = float((v & ~7) | ((v + eighths) & 7))
	return out
