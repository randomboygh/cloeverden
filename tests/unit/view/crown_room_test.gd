extends "res://tests/unit/test_case.gd"
## Crowns make room for each other (CrownRoom, TreeVolumes.limits_at): of two trees close by none reaches past the plane
## between them, a tree alone is drawn as its look is, a fallen neighbour's room is taken back.

const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const CrownRoom := preload("res://src/client/world/crown_room.gd")
const WorldCells := preload("res://src/shared/world/world_cells.gd")
const OAK := Vector2i(21, 21)
const MAPLE := Vector2i(27, 21)


func run() -> void:
	TreeVolumes.setup()
	var w := WorldData.new(48, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	Growth.place(w, OAK.x, 2, OAK.y, Trees.index("plants:oak"), 1.0)
	var alone := _clumps(w)
	_check(TreeVolumes.limits_at(w, OAK).is_empty(), "a tree alone keeps its whole crown")
	Growth.place(w, MAPLE.x, 2, MAPLE.y, Trees.index("plants:maple"), 1.0)
	var limits := TreeVolumes.limits_at(w, OAK)
	_check(not limits.is_empty() and limits.size() % 2 == 0, "a crown beside another is drawn in")
	# The two share the way between their trunks: what one may reach and the other make no more than it.
	var apart := Vector2(MAPLE - OAK).length() * WorldCells.CELL
	var a := _least(limits) * TreeVolumes.grown_at(OAK)
	var b := _least(TreeVolumes.limits_at(w, MAPLE)) * TreeVolumes.grown_at(MAPLE)
	_check(a > 0.0 and b > 0.0 and a + b <= apart + 0.01, "two crowns meet and do not cross: %.2f + %.2f of %.2f" % [a, b, apart])
	var beside := _clumps(w)
	var moved := 0
	var grown := 0
	var trunk := (Vector2(OAK) + Vector2(0.5, 0.5)) * WorldCells.CELL
	for i in mini(alone.size(), beside.size()):
		var was := Vector2(alone[i].x, alone[i].z).distance_to(trunk)
		var now := Vector2(beside[i].x, beside[i].z).distance_to(trunk)
		moved += int(now < was - 0.01)
		grown += int(now > was + 0.01)
	_check(alone.size() == beside.size() and moved > 0 and moved < alone.size() and grown == 0,
		"only the side toward the other tree is drawn in: %d of %d corners, %d out" % [moved, alone.size(), grown])
	w.remove_tree(MAPLE.x, MAPLE.y)
	_check(_clumps(w) == alone, "with the other tree gone the crown is whole again, its look not changed")


## The corners of the oak's crown as its chunk draws it.
func _clumps(w) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mesh := TreeVolumes.build(w, 16, 16)
	var arrays := mesh.surface_get_arrays(0)
	var feet: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var at := (Vector2(OAK) + Vector2(0.5, 0.5)) * WorldCells.CELL
	for i in feet.size():
		if feet[i].distance_to(at) < 0.01:
			out.append(arrays[Mesh.ARRAY_VERTEX][i])
	return out


func _least(limits: PackedFloat32Array) -> float:
	var least := INF
	for i in range(1, limits.size(), 2):
		least = minf(least, limits[i])
	return least
