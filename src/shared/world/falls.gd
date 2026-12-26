extends RefCounted
## The waterfalls of a world: where a river's open water drops over a step into water below. Found from the water's levels
## of the columns (WorldCells.water_col), so a look round costs little and a dammed or drained river has none.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
## The least drop, in levels, that throws up spray enough.
const DROP := 2
## How far above or below the one who looks the pool may lie, in levels.
const HIGH := 12
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The feet of the falls within `reach` cells of `cell` under the open sky: [the middle of the pool's cell on its water
## (world units), the way out from the step], for each side the water falls over.
static func near(world, cell: Vector3i, reach: int) -> Array:
	var out: Array = []
	look(world, cell, reach, -reach, reach + 1, out)
	return out


## A part of `near`: the rows `from` to `to` (that one left out) from the cell's own, their falls added to `out`, for a look
## spread over frames.
static func look(world, cell: Vector3i, reach: int, from: int, to: int, out: Array) -> void:
	for z in range(cell.z + from, cell.z + to):
		for x in range(cell.x - reach, cell.x + reach + 1):
			var bits: int = world.water_col(x, z)
			if bits == 0:
				continue
			var top := -1
			for s: Vector2i in SIDES:
				var below: int = world.water_col(x + s.x, z + s.y)
				# Water whose top is not two levels lower is told by the bits alone: nearly all of it.
				if below == 0 or below > bits >> 1:
					continue
				if top < 0:
					top = WorldData.top_level(bits)
				var y := WorldData.top_level(below)
				if top - y < DROP or absi(y - cell.y) > HIGH:
					continue
				if world.get_cell(x + s.x, top, z + s.y) != Mat.AIR or world.get_cell(x + s.x, y + 1, z + s.y) != Mat.AIR \
						or world.roof_level(x + s.x, z + s.y) > y:
					continue
				out.append([Vector3(x + s.x + 0.5, y + 0.5, z + s.y + 0.5) * CELL, Vector3(s.x, 0.0, s.y)])
