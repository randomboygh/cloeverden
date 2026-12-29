extends RefCounted
## The echo of a cave (docs/systems/audio.md «Echo in caves»): while the player stands in one, the one-off sounds of the
## world and the players' instruments go through a bus with an echo, a short one in a grotto, a long one in a hall.
## The echoes themselves are the effects of those buses in default_bus_layout.tres; a browser makes them of its own nodes
## (tools/web_echo.js). `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const GROTTO := "Grotto"
const HALL := "Hall"
## The ways looked along for the walls, level with the head, and how far, in cells.
const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0),
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
const SIGHT := 16
## The walls this many cells off on the average make a hall; a hall is left only under HALL_LEFT, so the echo does not
## change to and fro at the edge.
const HALL_FROM := 7.0
const HALL_LEFT := 5.5

var game
## The bus the world's sounds go through now, "" outside a cave.
var bus := ""
var _cell := Vector3i(0, -1000, 0)


func _init(g) -> void:
	game = g


## Looks again round the player once they stand in another cell; out of a cave at once (a roof broken over them).
func update() -> void:
	if not in_cave(game):
		bus = ""
		_cell = Vector3i(0, -1000, 0)
		return
	var p: Vector3 = game.player.position
	var cell := Vector3i(floori(p.x / WorldData.CELL), game.player.level(), floori(p.z / WorldData.CELL))
	if cell == _cell:
		return
	_cell = cell
	bus = bus_for(walls(game.world, cell.x, cell.y, cell.z), bus)


## The bus of a cave whose walls are `far` cells off, where the sounds went through `now` till now.
static func bus_for(far: float, now: String) -> String:
	return HALL if far >= (HALL_LEFT if now == HALL else HALL_FROM) else GROTTO


## How many cells off the walls are on the average for one standing on `level` at column (x, z), up to SIGHT each way.
static func walls(world, x: int, level: int, z: int) -> float:
	var sum := 0.0
	for way in WAYS:
		var step := 1.0 if way.x == 0 or way.y == 0 else sqrt(2.0)
		var i := 1
		while i * step < SIGHT and not world.is_solid(x + way.x * i, level + 2, z + way.y * i):
			i += 1
		sum += minf(i * step, SIGHT)
	return sum / WAYS.size()


## The player of `g` is in a cave: the first roof over their head is natural ground.
static func in_cave(g) -> bool:
	if not g.chunks.indoor:
		return false
	var world = g.world
	var p: Vector3 = g.player.position
	var x := floori(p.x / WorldData.CELL)
	var z := floori(p.z / WorldData.CELL)
	for y in range(g.player.level() + 2, world.size_y):
		if Mat.is_roof(world.get_cell(x, y, z)):
			return world.is_natural(x, y, z)
	return false
