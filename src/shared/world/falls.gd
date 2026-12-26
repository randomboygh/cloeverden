extends RefCounted
## The waterfalls of a world: where a river's water drops over a step into water below.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
## The least drop, in levels, that throws up spray enough.
const DROP := 2
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The feet of the falls within `reach` cells of `cell` across and some levels up and down: [the middle of the pool's cell on
## its water (world units), the way out from the step], for each side the water falls over.
static func near(world, cell: Vector3i, reach: int) -> Array:
	var out: Array = []
	for z in range(cell.z - reach, cell.z + reach + 1):
		for x in range(cell.x - reach, cell.x + reach + 1):
			var top := top_water(world, x, z, cell.y)
			if top < 0:
				continue
			for s: Vector2i in SIDES:
				var y := top
				while y > top - 12 and y > 0 and world.get_cell(x + s.x, y, z + s.y) == Mat.AIR:
					y -= 1
				if top - y >= DROP and world.get_cell(x + s.x, y, z + s.y) == Mat.WATER:
					out.append([Vector3(x + s.x + 0.5, y + 0.5, z + s.y + 0.5) * CELL, Vector3(s.x, 0.0, s.y)])
	return out


## The level of the open water of column `x`, `z` within 8 of level `y`, or -1.
static func top_water(world, x: int, z: int, y: int) -> int:
	for level in range(mini(y + 8, world.size_y - 1), maxi(y - 8, 0), -1):
		var m: int = world.get_cell(x, level, z)
		if m == Mat.WATER:
			return level
		if m != Mat.AIR:
			return -1
	return -1
