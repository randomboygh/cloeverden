extends RefCounted
## The look of a rope with a grappling hook left hanging (Ropes, Placed.is_rope): a twisted cord a voxel thick at
## the back of its cells (against the cliff's face, as a ladder leans), `n` cells from its own cell (the lowest) up
## to the cliff's top, where it bends back over the edge and runs to the hook, three copper claws lying on the ground
## behind the edge, their tips turned up. Drawn turned 0 (its back to the north, the claws in the cell north of its top); Props turns it
## as its record is turned. A knot every few voxels, its loose end curled a little at the foot.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

## The cord's two shades (the twist) and its knots; the copper hook and its lit edge.
const CORD := Color(0.66, 0.5, 0.3)
const CORD_DARK := Color(0.5, 0.36, 0.2)
const KNOT := Color(0.42, 0.3, 0.17)
const HOOK := Color(0.55, 0.3, 0.18)
const HOOK_LIT := Color(0.85, 0.52, 0.3)
## Voxels between two knots along the cord.
const KNOT_EVERY := 6
## The column of the cord across its cell (x) and how far from the back of the cell (z).
const X := 4
const Z := 0

## The models drawn, by "<cells>/<turn>".
static var _drawn := {}


## The model of a rope hanging `n` cells, turned `turn` quarters (Placed.turn_voxels about its cell).
static func model(n: int, turn: int) -> VoxelModel:
	var key := "%d/%d" % [n, turn]
	if _drawn.has(key):
		return _drawn[key]
	var flat := drawn(n)
	var m := VoxelModel.new()
	for p: Vector3i in flat.voxels:
		m.set_voxel(Placed.turn_voxels([p], 8, turn)[0], flat.voxels[p])
	_drawn[key] = m
	return m


## The rope hanging `n` cells, turned 0.
static func drawn(n: int) -> VoxelModel:
	var m := VoxelModel.new()
	var top := n * 8
	# The cord down the face, twisted light and dark, a knot to hold by now and then.
	for y in range(1, top):
		var c := CORD if (y / 2) % 2 == 0 else CORD_DARK
		if y % KNOT_EVERY == 3:
			m.set_voxel(Vector3i(X - 1, y, Z), KNOT)
			m.set_voxel(Vector3i(X + 1, y, Z), KNOT)
			c = KNOT
		m.set_voxel(Vector3i(X, y, Z), c)
	# The loose end at the foot, curled out from the face.
	m.set_voxel(Vector3i(X, 0, Z + 1), CORD_DARK)
	m.set_voxel(Vector3i(X + 1, 0, Z + 1), CORD)
	# Over the edge and back along the cliff's top to the hook (z under 0: the cell behind).
	m.set_voxel(Vector3i(X, top, Z), CORD)
	m.set_voxel(Vector3i(X, top, -1), CORD_DARK)
	m.set_voxel(Vector3i(X, top, -2), CORD)
	m.set_voxel(Vector3i(X, top, -3), HOOK_LIT)
	# The hook: a shank and three claws spread over the ground, their tips turned up.
	m.set_voxel(Vector3i(X, top, -4), HOOK)
	m.set_voxel(Vector3i(X, top + 1, -4), HOOK_LIT)
	for claw: Vector3i in [Vector3i(-2, 0, -1), Vector3i(2, 0, -1), Vector3i(0, 0, -2)]:
		var tip := Vector3i(X, top, -4) + claw
		var mid := Vector3i(X + claw.x / 2, top, -4 + mini(claw.z, -1))
		m.set_voxel(mid, HOOK)
		m.set_voxel(tip, HOOK_LIT)
		m.set_voxel(tip + Vector3i(0, 1, 0), HOOK)
	return m
