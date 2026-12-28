extends RefCounted
## What sticks in a straw target (Placed.stick, its `stuck`) drawn into its model (Props._model): an arrow juts out
## of the mat's face, its feathered half out, a stone sits in it. The mat is found in the model itself: the columns
## of voxels at least MAT_DEEP deep front to back, their middle and their front face.

const Items := preload("res://src/shared/content/items.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

## How deep (voxels, front to back) a column of the model is to be the mat's.
const MAT_DEEP := 3
## Where each thing stuck goes, in voxels from the mat's middle (x to the east, y up), in the order they stuck.
const SPOTS := [Vector2i(0, 0), Vector2i(2, 2), Vector2i(-3, 1), Vector2i(1, -3), Vector2i(-2, -2), Vector2i(3, -1),
	Vector2i(-1, 3), Vector2i(4, 1), Vector2i(-4, -1), Vector2i(2, -4), Vector2i(-2, 4), Vector2i(0, -5)]
## The share of a long thing's length (an arrow) that juts out, its tail.
const OUT_SHARE := 0.4
## Farther than any voxel.
const FAR := 1 << 20


## Model `m` (a target's, unturned) with the things of `stuck` (item ids) in its mat's face.
static func with_stuck(m, stuck: Array):
	var front := {}
	var back := {}
	for p: Vector3i in m.voxels:
		var k := Vector2i(p.x, p.y)
		front[k] = maxi(front.get(k, -FAR), p.z)
		back[k] = mini(back.get(k, FAR), p.z)
	var mid := Vector2.ZERO
	var n := 0
	for k: Vector2i in front:
		if front[k] - back[k] + 1 >= MAT_DEEP:
			mid += Vector2(k)
			n += 1
	if n == 0:
		return m
	mid /= n
	var out = m.get_script().new()
	for p: Vector3i in m.voxels:
		out.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for i in mini(stuck.size(), SPOTS.size()):
		var at: Vector2i = Vector2i(roundi(mid.x), roundi(mid.y)) + SPOTS[i]
		if not front.has(at) or front[at] - back[at] + 1 < MAT_DEEP:
			continue
		_stick(out, Items.get_item(str(stuck[i])), Vector3i(at.x, at.y, front[at] + 1), 1 if SPOTS[i].x >= 0 else -1)
	return out


## Thing `item` (its model as it lies on the ground, its length along x, the head to the east) stuck at voxel `at`
## of model `out`, jutting south: a long one by its tail part, leaning up and to side `side` (1 east, -1 west) a voxel
## every second one out, so it reads as a slanted stroke from above; a short one as a lump in the face.
static func _stick(out, item: Dictionary, at: Vector3i, side: int) -> void:
	var w = VoxelProps.drop(item)
	if w == null or w.voxels.is_empty():
		return
	var lo := Vector3i(FAR, FAR, FAR)
	var hi := -lo
	for p: Vector3i in w.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	var length := hi.x - lo.x + 1
	if length < 5:
		# A stone: its colours in a small lump half in the straw.
		var k := 0
		for p: Vector3i in w.voxels:
			if k >= 4:
				break
			out.set_voxel(at + Vector3i(k % 2, k / 2, -1 + (k % 2)), w.voxels[p])
			k += 1
		return
	var cut := lo.x + int(length * OUT_SHARE)
	var my := (lo.y + hi.y) / 2
	var mz := (lo.z + hi.z) / 2
	for p: Vector3i in w.voxels:
		if p.x > cut:
			continue
		var k := cut - p.x
		out.set_voxel(at + Vector3i(p.z - mz + side * (k / 2), p.y - my + k / 2, k), w.voxels[p])
