extends RefCounted
## The contact shadow (baked ambient occlusion) of a thing of voxels set down, as the ground and the walls have theirs in the
## chunks' mesh (MeshFaces.shaded). A thing has it in two places:
## - on its own faces, darker toward their creases: under a rim, between the shelves, by the legs of a chair, at its foot. It is
##   multiplied into the voxels' colours (VoxelModel.creases), so the world shader does nothing for it;
## - on the floor round it and under it (`floor_of`): the shade of the whole model laid out by cells, which FloorShade puts
##   together with that of the things beside it into one mesh a chunk.
## Worked out once a model from its voxels alone, so a worker thread may do it (PropMeshes): no wall and no other thing
## darkens a thing, as all things of a kind share one mesh.


## VoxelModel.creases: no shade of its own; its creases (what hangs on a wall); its creases and a floor under it.
const NONE := 0
const HUNG := 1
const STANDS := 2

## The side of a voxel that looks down (ChunkMesher.DIRS).
const BOTTOM := 3
## How far off (voxels along the face) something standing up from a face still darkens it.
const REACH := 3
## The tone of a face by how deep in a crease it is (the user's pick, 2026-12-25).
const TONES := [1.0, 0.91, 0.81, 0.72, 0.63]
## That depth by what stands round a face, all its ways added up (`depth`).
const DEPTHS := [0, 1, 2, 3, 3, 4]

## The steps of the shade on the floor (3 bits a texel), the deepest beside a wall of the thing: the steps of the ground's
## own (CONTACT_REACH of world.gdshader), so it falls off from a chest as from a wall.
const STEPS := 7
## A thing taller than this (voxels) darkens the floor beside it no more.
const TALL := 7
## Over how many voxels to each side the shade of a voxel's column spreads on the floor: a cell, twice (`_spread`).
const SPREAD := 8
## The shade of a column the floor is under, in the units of TALL's: of one that hangs `h` voxels over the floor as much as
## half a table's width at that height takes of the sky.
const OVER := 14.0
const OVER_WIDE := 64.0
## The least step by a leg, right beside it and a voxel off, however thin: the spread shade of one is next to nothing.
const BY_LEG := [4, 2]

## A byte a voxel of a box round the model: 1 solid (glass is not), the floor under it too.
var _solid := PackedByteArray()
var _lo := Vector3i.ZERO
## The model's last voxels along each axis, the way up it and the way down.
var _ends := [Vector3i.ZERO, Vector3i.ZERO]
## What a voxel further along x, y and z adds to an index in `_solid`.
var _step := Vector3i.ZERO
var _stands := false


func _init(model) -> void:
	_stands = model.creases == STANDS
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in model.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	if hi.x < lo.x:
		return
	_ends = [hi, lo]
	# Room for a look REACH voxels past any face.
	var room := Vector3i.ONE * (REACH + 1)
	_lo = lo - room
	var size := hi - lo + Vector3i.ONE + room * 2
	_step = Vector3i(1, size.x * size.z, size.x)
	_solid.resize(size.x * size.y * size.z)
	for p: Vector3i in model.voxels:
		if not model.glass.has(p):
			var q := p - _lo
			_solid[q.x + q.y * _step.y + q.z * _step.z] = 1


## How deep in a crease side `d` (ChunkMesher.DIRS) of voxel `p` is, 0 to the last of TONES (`_deep`). A bottom is never seen.
func depth(p: Vector3i, d: int) -> int:
	if d == BOTTOM:
		return 0
	var q := p - _lo
	var ways := _ways(d)
	return _deep(q.x + q.y * _step.y + q.z * _step.z + ways.x, ways, 0 if ways.x == _step.y else _foot(p.y))


## The faces of a side `d` lying in one plane, `cells` as VoxelModel.merged_faces has them (by their places along the plane,
## the plane at `layer`) darkened by how deep in a crease each is; those `glowing` keep their own light.
func darken(cells: Dictionary, d: int, layer: int, glowing: Dictionary) -> void:
	if d == BOTTOM:
		return
	var axis := d / 2
	# Half of all faces are the model's outermost ones: nothing stands over them, only the floor is at their foot.
	var outer: bool = layer == _ends[d % 2][axis]
	if outer and (axis == 1 or not _stands):
		return
	var u := 1 if axis == 0 else 0
	var v := 1 if axis == 2 else 2
	var ways := _ways(d)
	var first := (layer - _lo[axis]) * _step[axis] - _lo[u] * ways.y - _lo[v] * ways.z + ways.x
	var p := Vector3i.ZERO
	p[axis] = layer
	for at: Vector2i in cells:
		var y := at.x if axis == 0 else at.y
		if outer and y >= REACH:
			continue
		var foot := 0 if axis == 1 else _foot(y)
		var deep: int = DEPTHS[foot] if outer else _deep(first + at.x * ways.y + at.y * ways.z, ways, foot)
		if deep == 0:
			continue
		p[u] = at.x
		p[v] = at.y
		if not glowing.has(p):
			var c: Color = cells[at]
			var tone: float = TONES[deep]
			cells[at] = Color(c.r * tone, c.g * tone, c.b * tone, c.a)


## What a step out of a face of side `d` adds to an index in `_solid`, and a step each of the two ways along it.
func _ways(d: int) -> Vector3i:
	var axis := d / 2
	return Vector3i(_step[axis] if d % 2 == 0 else -_step[axis], _step.y if axis == 0 else _step.x, _step.y if axis == 2 else _step.z)


## How much deeper the floor a thing stands on makes a side of a voxel `y` high.
func _foot(y: int) -> int:
	return REACH - y if _stands and y >= 0 and y < REACH else 0


## How deep in a crease the face is that looks into place `at` of `_solid`: each way along it (`ways`) by how many voxels what
## stands there rises over it (REACH at most) less how far off it is, so a step of one voxel (a round barrel's staves, the
## shingles of a roof) hardly shows; `foot` more by the floor.
func _deep(at: int, ways: Vector3i, foot: int) -> int:
	var over := ways.x
	var u := ways.y
	var v := ways.z
	var sum := foot
	var beside := 0
	var side := 1
	for way: int in [u, -u, v, -v]:
		var i := at
		var most := 0
		for k in REACH:
			i += way
			if _solid[i] != 0:
				var rises := 1
				var j := i + over
				while rises < REACH and _solid[j] != 0:
					rises += 1
					j += over
				if rises - k > most:
					most = rises - k
				if rises == REACH:
					break
		if most > 0:
			sum += most
			beside |= side
		side <<= 1
	# A voxel at the corner of the face alone.
	if beside & 5 == 0 and _solid[at + u + v] != 0 or beside & 9 == 0 and _solid[at + u - v] != 0 \
			or beside & 6 == 0 and _solid[at - u + v] != 0 or beside & 10 == 0 and _solid[at - u - v] != 0:
		sum += 1
	return DEPTHS[mini(sum, DEPTHS.size() - 1)]


## The shade `model` standing on a floor throws on it, by cells (Vector2i(x, z) from its own corner): planes of 64 bits,
## a bit a texel (8 a row, the rows along z), plane k set where the shade is deeper than k steps. So the shades of two things
## over one cell are put together by OR, the deeper one stays (FloorShade).
static func floor_of(model) -> Dictionary:
	var out := {}
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in model.voxels:
		lo = lo.min(Vector2i(p.x, p.z))
		hi = hi.max(Vector2i(p.x, p.z))
	if hi.x < lo.x:
		return out
	lo -= Vector2i.ONE * SPREAD
	var wide := hi.x - lo.x + 1 + SPREAD
	var deep := hi.y - lo.y + 1 + SPREAD
	# The lowest voxel over each texel, and how many of those by the floor stand on it.
	var low := PackedInt32Array()
	low.resize(wide * deep)
	low.fill(1 << 20)
	var high := PackedInt32Array()
	high.resize(wide * deep)
	for p: Vector3i in model.voxels:
		if p.y < 0 or model.glass.has(p) or model.foot > 0 and (mini(p.x, p.z) < 0 or maxi(p.x, p.z) >= model.foot):
			continue
		var i := (p.z - lo.y) * wide + p.x - lo.x
		if p.y < low[i]:
			low[i] = p.y
		if p.y < TALL:
			high[i] += 1
	var shade := PackedInt32Array()
	shade.resize(wide * deep)
	var legs := PackedInt32Array()
	for i in shade.size():
		if low[i] == 0:
			shade[i] = high[i] * 2
			legs.append(i)
		elif low[i] < 1 << 20:
			shade[i] = roundi(OVER * OVER_WIDE / (OVER_WIDE + low[i] * low[i]))
	shade = _spread(_spread(shade, wide, deep, 1), wide, deep, wide)
	var steps := PackedByteArray()
	steps.resize(wide * deep)
	# Beside a straight wall 28 of the 64 parts of the spread lie on it: STEPS there, a step less a texel.
	var k := STEPS * STEPS / (TALL * 2.0 * 28.0 * SPREAD * SPREAD)
	for i in shade.size():
		if shade[i] > 0:
			steps[i] = mini(int(sqrt(shade[i] * k) + 0.5), STEPS)
	for i in legs:
		for way: int in [1, -1, wide, -wide]:
			for j in BY_LEG.size():
				var least: int = mini(BY_LEG[j], high[i])
				if steps[i + way * (j + 1)] < least:
					steps[i + way * (j + 1)] = least
	for i in shade.size():
		if steps[i] == 0 or low[i] == 0:
			continue
		var x := lo.x + i % wide
		var z := lo.y + i / wide
		var cell := Vector2i(x >> 3, z >> 3)
		if not out.has(cell):
			var planes := PackedInt64Array()
			planes.resize(STEPS)
			out[cell] = planes
		var bit := 1 << ((z & 7) * 8 + (x & 7))
		for j in steps[i]:
			out[cell][j] |= bit
	return out


## `map` (`wide` by `deep`) spread along its rows (`step` 1) or its columns (`step` wide): each value over SPREAD places
## twice, once to each side, so it falls off evenly to nothing SPREAD places away; SPREAD * SPREAD times as much.
static func _spread(map: PackedInt32Array, wide: int, deep: int, step: int) -> PackedInt32Array:
	var lines := deep if step == 1 else wide
	var long := wide if step == 1 else deep
	var across := wide if step == 1 else 1
	var half := PackedInt32Array()
	half.resize(map.size())
	var out := PackedInt32Array()
	out.resize(map.size())
	for line in lines:
		var first := line * across
		var sum := 0
		for i in long:
			var at := first + i * step
			sum += map[at]
			if i >= SPREAD:
				sum -= map[at - SPREAD * step]
			half[at] = sum
		sum = 0
		for i in range(long - 1, -1, -1):
			var at := first + i * step
			sum += half[at]
			if i + SPREAD < long:
				sum -= half[at + SPREAD * step]
			out[at] = sum
	return out
