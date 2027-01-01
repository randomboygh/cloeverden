extends RefCounted
## Shellfish in the sand (decision 213, backlog 2г.1): on the wet sand at the water's edge
## a few cells breathe little bubbles each game day; dug up, such a cell gives its shellfish
## (an item with `burrows`) along with its sand. A sea clam lives by the sea's water, a
## freshwater mussel by a lake's or a river's (`burrows.by`), never by a swamp's pools.
## Which cells breathe, and what lives in each, follows from the cell and the day alone (no
## state to keep or send): the server gives the find when the cell is dug (ActionsDig.dig),
## the client draws the bubbles over the same cells (src/client/game/clam_bubbles.gd).
## A cell is the edge's when it is natural sand of the role beach (as the world grew it,
## never sand put back into a pit), open to the air, with water at its level or a level below
## within WET cells of it (the wet sand the surf runs over), yet not right beside it (the
## water there holds the ground: it is not dug, ActionsDig.water_holds). Each shellfish's `burrows` is the chance such a cell breathes
## with it on a given day; a frozen edge (ice for the water) breathes none.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## How far from the water (cells, each way) the sand of the edge reaches.
const WET := 4


## The shellfish (items with `burrows`) by the water they live by: {"sea": [[id, chance]...],
## "fresh": [...], "most": the larger sum of their chances}, in load order. Built anew when the items are (Items.refresh makes a new
## BY_ID; compared by identity, as this is asked for many cells a frame).
static var _by := {}
static var _of = null


static func burrowers() -> Dictionary:
	if not is_same(_of, Items.BY_ID):
		_of = Items.BY_ID
		_by = {"sea": [], "fresh": [], "most": 0.0}
		var sums := {"sea": 0.0, "fresh": 0.0}
		for id: String in Items.IDS:
			var item := Items.get_item(id)
			var p := float(item.get("burrows", {}).get("share", 0.0))
			if p > 0.0:
				var by := str(item.get("burrows", {}).get("by", "sea"))
				_by[by].append([id, p])
				sums[by] += p
		_by.most = maxf(sums.sea, sums.fresh)
	return _by


## The water at the edge by sand cell x, y, z: "sea", "fresh", or "" when the cell is not
## the edge's (see the head of this file; never a cell the water beside it holds, _held).
static func edge(world, x: int, y: int, z: int) -> String:
	if not _sand(world, x, y, z) or _held(world, x, y, z):
		return ""
	return _water_near(world, x, y, z)


## Whether cell x, y, z is natural sand open to the air.
static func _sand(world, x: int, y: int, z: int) -> bool:
	return Mat.BEACH >= 0 and world.get_cell(x, y, z) == Mat.BEACH and world.get_cell(x, y + 1, z) == Mat.AIR \
			and world.is_natural(x, y, z)


## The water at level `y` or a level below within WET cells of column (x, z), nearest rings
## first: "sea", "fresh" (a lake's or a river's), or "" for none or a swamp's.
static func _water_near(world, x: int, y: int, z: int) -> String:
	for r in range(1, WET + 1):
		for d in range(-r, r + 1):
			for c: Vector2i in [Vector2i(x + d, z - r), Vector2i(x + d, z + r), Vector2i(x - r, z + d), Vector2i(x + r, z + d)]:
				for w in [y, y - 1]:
					if world.get_cell(c.x, w, c.y) == Mat.WATER:
						if world.sea(c.x, w, c.y):
							return "sea"
						return "fresh" if world.murk(c.x, w, c.y) == 0 else ""
	return ""


## Whether the water beside cell x, y, z holds it (ActionsDig.water_holds: water at its level
## or higher in a column round it): such a cell is not dug, so it breathes no bubbles.
static func _held(world, x: int, y: int, z: int) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var bits: int = world.water_col(x + dx, z + dz)
			if bits != 0 and WorldData.top_level(bits) >= y:
				return true
	return false


## The shellfish living in cell x, y, z on game day `day`, "" for none: a cell of the edge
## (edge) breathes with one of those of its water by their `burrows`, the same for everyone
## all that day. The day's roll comes before the look for the water (most cells are out at
## once: this is asked for many cells a frame).
static func at(world, x: int, y: int, z: int, day: int) -> String:
	if not _sand(world, x, y, z):
		return ""
	var all := burrowers()
	var roll := roll_of(x, y, z, day)
	if roll >= all.most:
		return ""
	var water := "" if _held(world, x, y, z) else _water_near(world, x, y, z)
	if water == "":
		return ""
	for pair: Array in all[water]:
		roll -= float(pair[1])
		if roll < 0.0:
			return pair[0]
	return ""


## A number in 0..1 for cell x, y, z on day `day`, the same on every machine (an integer
## hash, not the engine's: the client and the server must agree).
static func roll_of(x: int, y: int, z: int, day: int) -> float:
	var h := (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (day * 2654435761)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / float(0x1000000)
