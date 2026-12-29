extends RefCounted
## The way through the air of a cave from where a flock hangs to the open sky (WildlifeCaves, the bats): looked for a few places
## at a time, over a grid of STEP cells, the nearest first. `found` is the points of it, world units, empty when there is none.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
const STEP := 2
## The most places looked at: past that the cave has no way out the flock knows of.
const MOST := 9000
const SIDES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]

var done := false
var found := PackedVector3Array()
var _world
var _from: Vector3i
var _came := {}
var _row: Array[Vector3i] = []
var _next := 0


func _init(world, from: Vector3) -> void:
	_world = world
	_from = Vector3i(floori(from.x / CELL), floori(from.y / CELL + 0.2), floori(from.z / CELL))
	_came[_from] = _from
	_row.append(_from)


## Looks at `most` places more.
func look(most: int) -> void:
	for i in most:
		if _next >= _row.size() or _row.size() > MOST:
			done = true
			return
		var at := _row[_next]
		_next += 1
		if _open(at):
			_trace(at)
			return
		for side in SIDES:
			var to := at + side * STEP
			if not _came.has(to) and _clear(at + side) and _clear(to):
				_came[to] = at
				_row.append(to)


## Whether nothing is over cell `at`.
func _open(at: Vector3i) -> bool:
	return _world.roof_level(at.x, at.z) < at.y and at.y < _world.size_y - 2


## Whether a bat has room in cell `at`: it and the one over it are air, of a chunk that is there.
func _clear(at: Vector3i) -> bool:
	return at.y > 0 and at.y < _world.size_y - 1 and _world.chunk_at(at.x, at.z) != null \
		and _world.get_cell(at.x, at.y, at.z) == Mat.AIR and _world.get_cell(at.x, at.y + 1, at.z) == Mat.AIR


func _trace(at: Vector3i) -> void:
	done = true
	while true:
		found.append((Vector3(at) + Vector3(0.5, 0.3, 0.5)) * CELL)
		if at == _from:
			break
		at = _came[at]
	found.reverse()
