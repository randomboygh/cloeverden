extends "res://src/shared/game/hands/actions_water.gd"
## The rules of the hands, part five (world_actions.gd): what a tap on a cell does with
## the hand in use (dig_at), digging cells, and cutting the grass.

const Grass := preload("res://src/shared/world/grass.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const PlacedData := preload("res://src/shared/game/placed/placed.gd")
const ClockScript := preload("res://src/shared/game/nature/clock.gd")
const Shellfish := preload("res://src/shared/game/nature/shellfish.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const Ashfall := preload("res://src/shared/game/nature/ashfall.gd")

## Snow lying at least this deep (Clock.snow, or WorldCells.peak_snow on the heights) is
## gathered by hand off the top of any open ground, as the fibre is off the grass.
const SNOW_GATHER := 0.3
## Seconds burying a chest takes the hands (bury).
const BURY_SWING := 1.0

## The grass cell each one last stood on (tread), by their instance id, so a plant
## underfoot is crushed once.
var _trod := {}
## The world's generator (WorldGen), which knows the kinds of the caves (found_here); null in a client's copy.
var gen = null


## The water surface a tap on `cell` (on its face `normal`) drinks from (or fills a vessel at)
## with the hand in use of `who` (wants_water), INF for none.
func water_tapped(who, cell: Vector3i, normal := Vector3i.UP) -> Vector3:
	var met: Variant = _water_met(who, cell, normal) if _drinks_with(who) else null
	if met == null or world.water_frozen and world.frozen_at(met.x, met.z):
		return Vector3.INF
	var water := (Vector3(met) + Vector3(0.5, 1.0, 0.5)) * CELL
	return water if wants_water(who, water) else Vector3.INF


## Whether a tap on `cell` (on its face `normal`) with the hand in use of `who` meets ice
## where it would drink or fill (water_tapped): once all of it is frozen, water is not
## drunk (frozen_ahead).
func ice_tapped(who, cell: Vector3i, normal := Vector3i.UP) -> bool:
	if not world.water_frozen or not _drinks_with(who):
		return false
	var met: Variant = _water_met(who, cell, normal)
	return met != null and world.frozen_at(met.x, met.z)


## The water a tap on `cell` (on its face `normal`) with the pan in the hand of `who` washes at
## (pan_wash), INF for a lake's, the sea's or ice, null where the finger met no water.
func pan_tapped(who, cell: Vector3i, normal: Vector3i) -> Variant:
	var met: Variant = _water_met(who, cell, normal) if pans(who) else null
	if met == null:
		return null
	var water := (Vector3(met) + Vector3(0.5, 1.0, 0.5)) * CELL
	return water if river_water(water) and not world.frozen_at(met.x, met.z) else Vector3.INF


## The top cell of the water the finger of `who` met at `cell` (on its face
## `normal`), null for none: the water itself, or the bed under it or the ice on it (the cell before the face is
## water, or the cell itself), its surface, not the bed, within the reach of a drink (reaches_water). The bank's
## side under water, in a column with none, is dug, and so is a ceiling (met from below).
func _water_met(who, cell: Vector3i, normal: Vector3i) -> Variant:
	if world.water_col(cell.x, cell.z) == 0:
		return null
	var at := cell
	if world.get_cell(cell.x, cell.y, cell.z) != Mat.WATER:
		if normal == Vector3i.DOWN:
			return null
		at += normal
	var met: Variant = _water_top(who, at)
	return met if met != null and reaches_water(who.position, who.feet().y, met) else null


## The top cell of the water that holds cell `at`, null for none and for a surface out of reach whatever the distance:
## the one over a tunnel under a lake or a passage flooded to its ceiling, with `who` in it (WorldCells.roof_under_water).
## Any cell under water counted as water there, and no tap over the head dug up (the user's report 2026-12-23).
func _water_top(who, at: Vector3i) -> Variant:
	var top := _water_level(at)
	var feet: Vector3i = who.feet()
	return null if top < 0 or world.roof_under_water(feet.x, feet.z, feet.y, top) else Vector3i(at.x, top, at.z)


## The most cells water fills at once when a pit or a trench is dug into it (decision 214,
## the user's pick «А» 2026-12-18): a bigger hollow (a cave under a lake) is not dug.
const FLOOD_MOST := 256
## How many times the level of the water a hollow fills is raised to that of other water
## the hollow meets (flood_cells).
const FLOOD_ROUNDS := 3


## Whether water holds `cell` in place, so it may not be dug: digging it would open a
## hollow of more than FLOOD_MOST cells under the level of the water beside it, or one the
## water would spill out of (over other water lower down, off the kept world).
func water_holds(cell: Vector3i) -> bool:
	return flood_cells(cell) == null


## The cells water fills once `cell` is dug (with the cells of `open` dug too): every open
## cell joined to it under the level of the water it touches (beside it or over it), that
## level the top of that water; lakes, rivers and the sea do not sink. Empty when it
## touches no water; null when the hollow is bigger than FLOOD_MOST or spills.
func flood_cells(cell: Vector3i, open := {}) -> Variant:
	var none: Array[Vector3i] = []
	var level := -1
	for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.UP]:
		level = maxi(level, _water_level(cell + d))
	if level < cell.y:
		return none
	for _round in FLOOD_ROUNDS:
		var out: Array[Vector3i] = []
		var seen := {cell: true}
		var todo: Array[Vector3i] = [cell]
		var higher := level
		while not todo.is_empty():
			var c: Vector3i = todo.pop_back()
			out.append(c)
			if out.size() > FLOOD_MOST:
				return null
			for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN, Vector3i.UP]:
				var n: Vector3i = c + d
				if seen.has(n) or n.y > level:
					continue
				var m: int = Mat.AIR if open.has(n) else world.get_cell(n.x, n.y, n.z)
				if m == Mat.WATER:
					higher = maxi(higher, _water_level(n))
					continue
				if m != Mat.AIR or not _floods(n):
					continue
				if not world.in_bounds(n.x, n.y, n.z) or n.y <= 0:
					return null
				# Open over water that is not its own: it would spill down there.
				if world.get_cell(n.x, n.y - 1, n.z) == Mat.WATER and not open.has(n + Vector3i.DOWN):
					return null
				seen[n] = true
				todo.append(n)
		if higher == level:
			return out
		level = higher
	return null


## The top level of the water in cell `c` (its column's water run), -1 for none.
func _water_level(c: Vector3i) -> int:
	if world.get_cell(c.x, c.y, c.z) != Mat.WATER:
		return -1
	var y := c.y
	while world.get_cell(c.x, y + 1, c.z) == Mat.WATER:
		y += 1
	return y


## Whether open cell `c` takes water: nothing stands in it (a thing set down, a bush, a
## ladder), which stays dry as a wall would.
func _floods(c: Vector3i) -> bool:
	return world.blocker_top(c.x, c.y, c.z) <= 0.0 and not world.bushes.has(c) and not world.ladders.has(c)


## Fills with water the hollows the cells `dug` opened (flood_cells), as the pit fills at
## once: the client gets the cells as it does any dug cell. The water is of the kind it came from (_kind_beside),
## and what grows on it and by it comes only in spring (_bare_banks).
func _flood(dug: Array[Vector3i]) -> void:
	for c in dug:
		if world.get_cell(c.x, c.y, c.z) != Mat.AIR:
			continue
		var cells: Variant = flood_cells(c)
		if cells == null or cells.is_empty():
			continue
		var kind := _kind_beside(cells)
		var bed := _bed_beside(cells)
		var banks := _bank_plants(cells)
		for n: Vector3i in cells:
			world.set_cell(n.x, n.y, n.z, Mat.WATER)
			world.set_water_kind(n.x, n.y, n.z, kind)
			_changed(n)
		_silt(cells, bed)
		_bare_banks(cells, banks)


## The kind (WorldCells.water_kind) of the water that runs into the open cells `cells`: that of the water beside them,
## of several a river's first, then a lake's, a swamp's, a bog's and the sea's last.
func _kind_beside(cells: Array[Vector3i]) -> int:
	var best := KINDS_FIRST.size()
	for c in cells:
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN, Vector3i.UP]:
			var n: Vector3i = c + d
			if world.get_cell(n.x, n.y, n.z) == Mat.WATER:
				var at := KINDS_FIRST.find(world.water_kind(n.x, n.y, n.z))
				best = mini(best, at if at >= 0 else best)
	return KINDS_FIRST[best] if best < KINDS_FIRST.size() else 0


const KINDS_FIRST: Array[int] = [WorldData.RIVER_WATER, 0, WorldData.SWAMP, WorldData.BOG, WorldData.SEA_WATER]


## The loose ground (Mat.can_slope) the water beside the open cells `cells` lies on, that of the most of them, -1 for none.
func _bed_beside(cells: Array[Vector3i]) -> int:
	var count := {}
	for c in cells:
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			var n: Vector3i = c + d
			while n.y > 0 and world.get_cell(n.x, n.y, n.z) == Mat.WATER:
				n.y -= 1
			var m: int = world.get_cell(n.x, n.y, n.z)
			if n.y < c.y and Mat.can_slope(m):
				count[m] = count.get(m, 0) + 1
	var best := -1
	for m: int in count:
		if best < 0 or count[m] > count[best]:
			best = m
	return best


## The water run into `cells` brings the bed `bed` (_bed_beside) of where it came from over the bare earth under it: dark
## earth showed through the shallow water of a ditch as a patch at a river's sandy bank.
func _silt(cells: Array[Vector3i], bed: int) -> void:
	if bed < 0:
		return
	for c in cells:
		var g := c + Vector3i.DOWN
		var m: int = world.get_cell(g.x, g.y, g.z)
		if m != bed and m == Mat.DIRT and world.is_natural(g.x, g.y, g.z):
			world.set_material(g.x, g.y, g.z, bed)
			_changed(g)


## What grows now on the ground water in the open cells `cells` would bring plants to (Grass._near_water: sedge, reeds):
## ground cell -> its plants. Asked before the water comes, for _bare_banks.
func _bank_plants(cells: Array[Vector3i]) -> Dictionary:
	var out := {}
	var reach := 0
	for id: String in Plants.BY_ID:
		reach = maxi(reach, int(Plants.BY_ID[id].get("near_water", 0)))
	var tops := {}
	for c in cells:
		var col := Vector2i(c.x, c.z)
		tops[col] = maxi(tops.get(col, 0), c.y)
	var seen := {}
	for col: Vector2i in tops:
		var top: int = tops[col]
		for way: Vector2i in Grass.NEAR_WAYS:
			for r in range(1, reach + 1):
				var at := col + way * r
				if seen.has(at) or tops.has(at):
					continue
				seen[at] = true
				for y in range(maxi(top - 1, 1), top + 3):
					var g := Vector3i(at.x, y, at.y)
					if world.get_cell(g.x, y + 1, g.z) == Mat.AIR and Mat.can_slope(world.get_cell(g.x, y, g.z)) \
							and world.turf_at(g) == null and world.field_at(g) == null:
						out[g] = Grass.plants_on(world, g.x, y, g.z)
	return out


## The water just run into `cells` has no lilies on it, nor its banks (`banks`: _bank_plants before it came) the plants
## it brings, till spring, as if they were picked: they stood there full grown the moment a ditch was dug.
func _bare_banks(cells: Array[Vector3i], banks: Dictionary) -> void:
	for c in cells:
		if not Grass.plants_on(world, c.x, c.y, c.z).is_empty():
			world.set_turf(c, "")
			grass_changed.emit(c)
	for g: Vector3i in banks:
		var had: Array = banks[g]
		if Grass.plants_on(world, g.x, g.y, g.z).any(func(id: String) -> bool:
				return not id in had and int(Plants.BY_ID.get(id, {}).get("near_water", 0)) > 0):
			world.set_turf(g, "")
			grass_changed.emit(g)


## Works at `cell`, tapped on its face `normal`, with the hand in use: an axe chops the
## tree whose trunk or crown it is, bare hands gather from that tree, hands, a sword or a
## scythe cut the grass on top of it, else the tool digs as many cells around it as it
## takes in a swing.
func dig_at(who, cell: Vector3i, normal: Vector3i) -> Dictionary:
	if Tools.shoots(Tools.weapon(who.held())):
		return shoot(who, (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)
	if Tools.can_fish(who.tool()):
		return fish(who, (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)
	var dummy: Dictionary = placed.training_at(cell) if placed != null else {}
	if not dummy.is_empty() and not PlacedData.is_target(dummy):
		# A straw dummy tapped is struck (strike: an animal in the way first).
		var to: Vector3 = Placed.center(dummy) - who.position
		return strike(who, true, Vector2(to.x, to.z))
	if Tools.cuts_ice(who.tool()):
		return cut_ice(who, (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)
	var water := water_tapped(who, cell, normal)
	if water.is_finite():
		return drink(who, water)
	if ice_tapped(who, cell, normal):
		who.nag("ice", "[the_water_is_frozen]")
		return {"swing": IDLE_SWING}
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if cell.y == 0 or m == Mat.AIR:
		return {}
	if m == Mat.WATER:
		# Asked for only to drink or to fill at (water_tapped): too far for the hands, or the thirst is gone meanwhile.
		if _water_met(who, cell, normal) == null:
			who.nag("far", "[too_far]")
		return {}
	var t: Dictionary = who.tool()
	var tree: Variant = tree_of(cell)
	# An axe and the hands must be near the trunk, wherever the crown was tapped (the user's asks 2026-12-20: the axe
	# reaches the cells next to the body only, 2026-12-28: a tree is not shaken from afar).
	if too_far(who, worked_cell(who, cell, t), t.reach):
		who.nag("far", "[too_far]")
		return {}
	if tree != null:
		if Tools.can_chop(t):
			return chop(who, trunk_cell(who, tree))
		if Tools.can_gather(t):
			if gather(who, {"tree": tree}):
				var done := _work(skilled(who, "gather", t.swing), "reach", (Vector3(trunk_cell(who, tree)) + Vector3(0.5, 0.5, 0.5)) * CELL, Mat.LEAVES)
				done.shake = true
				return done
			return {}
		if m == Mat.LOG:
			who.nag("tool", "[trees_are_chopped_with_an]")
			return {}
	if Tools.mows(t) and can_mow(cell, t):
		return mow_swing(who, mow_targets(who, [cell], t))
	var digs := works(t, cell)
	if digs and deposit_at(cell) == "" and water_holds(cell):
		who.nag("water", "[water_would_flood_too_far]")
		return {}
	if not digs:
		# A sword digs nothing: at the ground it swings all the same, as at the air.
		if t.tool == "sword":
			miss(who)
			return swing_air(who, (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)
		who.nag("tool", Tools.lacking(t, dug_record(cell)))
		return {}
	return crewed(dig(who, dig_targets(who, Tools.area_cells(cell, normal), t), cell_swing(t, cell)), "dig")


## The cell tool `t` of `who` must be near to work `cell`: the trunk of the tree it is part of for an axe and bare hands,
## else the cell itself.
func worked_cell(who, cell: Vector3i, t: Dictionary) -> Vector3i:
	var tree: Variant = tree_of(cell) if Tools.can_chop(t) or Tools.can_gather(t) else null
	return trunk_cell(who, tree) if tree != null else cell


## The deposit lying on cell `cell` (a plant with `breaks_to`: obsidian on basalt, sulphur by a hot spring), "" for none
## (nor for one gone for the winter, in_season: a golden root). A tool strong enough breaks it off (dig) and leaves the
## ground under it, where it grows again in spring (WorldCells.spring_reset); any other leaves both be, and so does the
## cutting of the grass round it (can_mow). Kept DEPOSIT_KEPT_MS a cell, as _mow_rank keeps its: the action button looks
## over the ground round the body several times a second.
func deposit_at(cell: Vector3i) -> String:
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if not Grass.deposit_ground(m, world.biome_at(cell.x, cell.z)) or world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR \
			or world.turf_at(cell) != null:
		return ""
	var now := Time.get_ticks_msec()
	var kept: Array = _deposits.get(cell, [])
	if not kept.is_empty() and now - int(kept[0]) < DEPOSIT_KEPT_MS and kept[1] == m:
		return kept[2]
	var found := ""
	for id: String in Grass.plants_on(world, cell.x, cell.y, cell.z):
		if is_deposit(id) and not in_season([id], cell).is_empty():
			found = id
			break
	if _deposits.size() >= DEPOSITS_KEPT:
		_deposits.clear()
	_deposits[cell] = [now, m, found]
	return found


const DEPOSIT_KEPT_MS := 2000
const DEPOSITS_KEPT := 1024
## What deposit_at keeps: cell -> [msec, material, the deposit's id].
var _deposits := {}


## Whether plant `id` is a deposit (deposit_at), broken off with a tool rather than cut.
static func is_deposit(id: String) -> bool:
	return not Plants.BY_ID.get(id, {}).get("breaks_to", {}).is_empty()


## The record of what a tool works at `cell`: the deposit on it (deposit_at), else the cell's material; both say
## what digs them (`dig`, `hardness`).
func dug_record(cell: Vector3i) -> Dictionary:
	var deposit := deposit_at(cell)
	return Plants.BY_ID[deposit] if deposit != "" else Mat.RECORDS[world.get_cell(cell.x, cell.y, cell.z)]


## Whether tool `t` digs `cell`, or breaks off the deposit on it (which keeps the ground under it from a tool too weak).
func works(t: Dictionary, cell: Vector3i) -> bool:
	var deposit := deposit_at(cell)
	return Tools.can_break(t, Plants.BY_ID[deposit]) if deposit != "" else Tools.can_dig(t, world.get_cell(cell.x, cell.y, cell.z))


## The first cells of `order` the tool `t` of `who` can dig, as many as it takes in a
## swing (`n` when given: the action button's, which goes for a deposit in reach before the ground round it).
func dig_targets(who, order: Array[Vector3i], t: Dictionary, n := -1) -> Array[Vector3i]:
	var limit: int = t.area if n < 0 else n
	var out: Array[Vector3i] = []
	# A cell holding a shellfish today (Shellfish) is dug before plain sand beside it.
	var shelled: Array[Vector3i] = []
	var by_day: bool = clock is ClockScript and Shellfish.burrowers().most > 0.0
	for c in order:
		var full: bool = out.size() >= limit and (not by_day or not shelled.is_empty())
		if full and n < 0:
			break
		var m: int = world.get_cell(c.x, c.y, c.z)
		if c.y <= 0 or m == Mat.AIR or full and not Grass.deposit_ground(m, world.biome_at(c.x, c.z)):
			continue
		var deposit := deposit_at(c)
		if full and deposit == "":
			continue
		if works(t, c) and tree_of(c) == null and not too_far(who, c, t.reach) and (deposit != "" or not water_holds(c)) \
				and world.blocker_top(c.x, c.y + 1, c.z) <= 0.0 and world.blocker_top(c.x, c.y, c.z) <= 0.0:
			if deposit != "" and n >= 0:
				return [c]
			if by_day and not world.is_cracked(c.x, c.y, c.z) and Shellfish.at(world, c.x, c.y, c.z, clock.day) != "":
				if not _built.has(c):
					shelled.append(c)
					continue
			if out.size() < limit:
				out.append(c)
	if not shelled.is_empty():
		shelled.append_array(out)
		shelled.resize(mini(shelled.size(), limit))
		return shelled
	return out


## Digs `cells` in one swing of `swing` seconds; what they give (their item, now and
## then their bonus) falls under them. The tool in hand wears, or tool `wear` of the bag
## when given (flattening digs with the best tool there, Plans.best_tool). With `to_bag` the
## cells' item goes into the bag of `who` (laid down when it is full) instead: a block the
## eraser marked taken down (Plans.build).
func dig(who, cells: Array[Vector3i], swing: float, wear: Variant = null, to_bag := false) -> Dictionary:
	# Cells water would flood past FLOOD_MOST once dug with the rest of the swing are left
	# (flood_cells); what the cells water fills give falls at the feet.
	var dry: Array[Vector3i] = _allowed(who, cells, "build").duplicate()
	# A deposit (deposit_at) the hands' tool works on is broken off and its ground stays, so no water comes in there;
	# levelled (`wear`), the ground goes with it.
	var used: Dictionary = who.tool() if wear == null else Tools.of(wear)
	var broken: Array[Vector3i] = []
	for c: Vector3i in dry.duplicate():
		if wear == null and deposit_at(c) != "":
			dry.erase(c)
			if works(used, c):
				broken.append(c)
	var opened := {}
	for c in dry:
		opened[c] = true
	var wet := {}
	var again := true
	while again:
		again = false
		wet.clear()
		for c in dry:
			var fills: Variant = flood_cells(c, opened)
			if fills == null:
				dry.erase(c)
				opened.erase(c)
				again = true
				break
			for n: Vector3i in fills:
				wet[n] = true
	cells = dry
	if cells.is_empty() and broken.is_empty() or not who.act("dig", "dig"):
		return {}
	var keys := {}
	var at_first: Vector3i = cells[0] if not cells.is_empty() else broken[0]
	var first: int = world.get_cell(at_first.x, at_first.y, at_first.z)
	var fresh := broken.size()
	var q := _got(who, "dig")
	for c in broken:
		var gives := _deposit_gives(who, used, c)
		_pull_plants(c, [deposit_at(c)])
		for id: String in gives:
			Specimens.lay(world, id, floor_under(c + Vector3i.UP), gives[id], q)
		keys[WorldData.chunk_key(c.x, c.z)] = true
	for c in cells:
		var was: int = world.get_cell(c.x, c.y, c.z)
		# A cracked cell (building decay) is rubble: its item only now and then.
		var rubble: bool = world.is_cracked(c.x, c.y, c.z) and Dice.unit() >= CRACKED_YIELD
		var grown := not _built.has(c)
		if not grown:
			_built.erase(c)
			_undone[c] = true
			_bound(_undone)
		else:
			fresh += 1
		# What grows on the cell with a root to dig up (madder) gives it too, and a deposit levelled with its ground.
		var roots := _deposit_gives(who, used, c)
		for id: String in in_season(Grass.plants_on(world, c.x, c.y, c.z), c):
			var root: Dictionary = Plants.BY_ID.get(id, {}).get("root", {})
			for item: String in root:
				roots[item] = roots.get(item, 0) + root[item]
		# Read before the cell is cleared: the world grew it (WorldData.is_natural, kept in the save).
		var wild: bool = world.is_natural(c.x, c.y, c.z)
		# Sand at the water's edge breathing bubbles today holds a shellfish (Shellfish).
		var shell := Shellfish.at(world, c.x, c.y, c.z, clock.day) if grown and clock is ClockScript else ""
		if wild and Mat.is_laid(was):
			# A road taken up leaves the earth it was laid into, in its slope.
			world.set_material(c.x, c.y, c.z, Mat.DIRT)
			world.mend(c)
		else:
			world.set_cell(c.x, c.y, c.z, Mat.AIR)
		_changed(c)
		if wild:
			_lay_bare(c + Vector3i.DOWN)
		var at := floor_under(c) if not wet.has(c) else floor_under(who.feet())
		for id: String in roots:
			world.heap_drop(Items.get_item(id).get("id", id), at, roots[id], Dice.angle(), q)
			keys[WorldData.chunk_key(c.x, c.z)] = true
		var rec: Dictionary = Mat.RECORDS[was]
		# A skilled digger now and then gets one more piece of ore from a vein the world grew
		# (decision 202: the digging skill's `yield`).
		var more := "" if rubble or not grown or rec.get("role", "none") != "ore" or not _extra(who, "dig") else Items.dug[was]
		var bonus: String = rec.bonus if who.finds.found(rec.bonus, rec.bonus_chance) else ""
		for id in ["" if rubble else Items.dug[was], bonus, more]:
			if id != "" and to_bag:
				Inventory.give_or_lay(who, id, 1, 0, Inventory.NORMAL, "", true)
			elif id != "" and grown and wild:
				Specimens.lay(world, id, at, 1, q)
			elif id != "":
				world.heap_drop(id, at, 1, Dice.angle(), q)
				keys[WorldData.chunk_key(c.x, c.z)] = true
		# A find now and then in a cell the world grew (an ammonite in stone), never in
		# one a player put there, this session or before a reload (2026-12-03 audit SIM-110:
		# stone put back into a pit was rolled again after a restart).
		# A find with `found.lands` comes out only in those biomes (chalk on the shore).
		var finds: Dictionary = rec.get("finds", {}) if grown and wild else {}
		for id: String in finds:
			if found_here(id, c, used) and who.finds.found(id, finds[id]):
				Specimens.lay(world, Items.get_item(id).get("id", id), at, 1, q)
				keys[WorldData.chunk_key(c.x, c.z)] = true
				did.emit(who, "found", Items.get_item(id).get("id", id))
		if shell != "":
			var n: Array = Items.get_item(shell).get("burrows", {}).get("count", [1, 1])
			world.heap_drop(shell, at, int(n[0]) + Dice.below(int(n[1]) - int(n[0]) + 1), Dice.angle(), q)
			keys[WorldData.chunk_key(c.x, c.z)] = true
		# Where a piece of a map in the bag marks the spot, the traveller's chest comes up (Treasure).
		var chest := Treasure.dug(who, c, world, at, clock.now() if clock is ClockScript else -1.0)
		if chest != "":
			keys[WorldData.chunk_key(c.x, c.z)] = true
			did.emit(who, "found", chest)
	_flood(cells)
	for key in keys:
		drops_changed.emit(key)
	var done := _work(skilled(who, "dig", swing, float(fresh) / (cells.size() + broken.size())), "",
		(Vector3(at_first) + Vector3(0.5, 0.5, 0.5)) * CELL, first)
	if wear == null:
		who.use_tool()
	elif wear is String and wear != "" and rules.tool_wear \
			and who.inventory.wear_tool(wear, Items.get_item(wear).get("durability", 0)):
		who.say(Lang.line("[broke]", [Items.title(wear)]))
	return done


## `who` buries the chest in slot `i` of their bag under them (OwnTreasure): one stroke of the shovel out of the bag,
## and grass there is left trodden bare (wear), so the spot shows until it grows over. What the hands did (_work), {}
## with a word to them when it cannot be done here.
func bury(who, i: int) -> Dictionary:
	var why := OwnTreasure.why_not(who, i, world)
	if why != "":
		who.nag("bury", why)
		return {}
	var c := OwnTreasure.ground_under(who, world)
	if not _may(who, c, "build") or not who.act("dig", "dig"):
		return {}
	var spade := OwnTreasure.shovel(who)
	var now: float = clock.now() if clock is ClockScript else 0.0
	OwnTreasure.put(who, i, world, now)
	if rules.tool_wear and who.inventory.wear_tool(spade, Items.get_item(spade).get("durability", 0)):
		who.say(Lang.line("[broke]", [Items.title(spade)]))
	var m: int = world.get_cell(c.x, c.y, c.z)
	var bare: int = Mat.tread_to[m]
	if bare >= 0 and deposit_at(c) == "" and world.get_cell(c.x, c.y + 1, c.z) == Mat.AIR:
		world.set_turf(c, null)
		world.set_material(c.x, c.y, c.z, bare)
		world.set_wear(Vector2i(c.x, c.z), [0.0, now, Mat.IDS[m]])
		_changed(c)
	who.say("[treasure_is_buried]")
	return _work(BURY_SWING, "dig", (Vector3(c) + Vector3(0.5, 1.0, 0.5)) * CELL, m)


## What tool `t` of `who` breaks off the deposit on `cell` (deposit_at): item -> how many, now and then one more by the
## digging skill (as from a vein); {} when there is none or the tool is too weak.
func _deposit_gives(who, t: Dictionary, cell: Vector3i) -> Dictionary:
	var out := {}
	var deposit := deposit_at(cell)
	if deposit == "" or not Tools.can_break(t, Plants.BY_ID[deposit]):
		return out
	var gives: Dictionary = Plants.BY_ID[deposit].breaks_to
	for id: String in gives:
		out[Items.get_item(id).get("id", id)] = int(gives[id]) + (1 if out.is_empty() and _extra(who, "dig") else 0)
	return out


## Ground `cell` was opened from above or laid by hand: a deposit there (deposit_at) and a plant of bare ground (wild_on)
## come only in spring, or a pit dug in basalt would turn up another deposit every few cells, and sand dug or laid where a
## cactus grows another cactus each time.
func _lay_bare(cell: Vector3i) -> void:
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if world.turf_at(cell) != null or world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR:
		return
	if Grass.deposit_ground(m, world.biome_at(cell.x, cell.z)) and world.is_natural(cell.x, cell.y, cell.z) \
			or Tools.mown(m) < 0 and m != Mat.WATER and world.field_at(cell) == null \
			and not Grass.plants_on(world, cell.x, cell.y, cell.z).is_empty():
		world.set_turf(cell, "")
		grass_changed.emit(cell)


## Thing of snow `e` (a record of Placed) melted away: its item's `melts_to` (a snowman's
## twigs, coal and carrot) are left where it stood (Placed.melted).
func leave_melted(e: Dictionary) -> void:
	leave_ashes(e, "melts_to")


## Fire `e` (a record of Placed) burnt down: its item's `ashes` (or the items of its
## field `field`) are left beside it, on the cell south of it if that is open ground,
## else on its own (Placed.burnt_down).
func leave_ashes(e: Dictionary, field := "ashes") -> void:
	var ashes: Dictionary = Items.get_item(e.item).get(field, {})
	if ashes.is_empty():
		return
	var n: int = PlacedData.size_of(e.item)
	var c: Vector3i = e.cell + Vector3i(0, 0, n)
	if world.get_cell(c.x, c.y, c.z) != Mat.AIR or world.blockers.has(c) or not world.is_solid(c.x, c.y - 1, c.z):
		c = e.cell
	var at := floor_under(c)
	for id: String in ashes:
		world.heap_drop(Items.get_item(id).get("id", id), at, ashes[id], Dice.angle())
	drops_changed.emit(WorldData.chunk_key(c.x, c.z))


## Whether find `id` (a material's `finds`) may come out of `cell`: anywhere, or only in
## the biomes of its `found.lands` (a kind of cave: in the rock round its halls), only as deep as its `found.below` (a
## fossil), and only under a tool `t` with the power of its `found.power` (any when not given).
func found_here(id: String, cell: Vector3i, t := {}) -> bool:
	var item := Items.get_item(id)
	if depth(cell) < int(item.get("found", {}).get("below", 0)) or not t.is_empty() and int(t.get("power", 0)) < int(item.get("found", {}).get("power", 0)):
		return false
	var only: Array = item.get("found", {}).get("lands", [])
	if only.is_empty():
		return true
	var b: int = world.biome_at(cell.x, cell.z)
	if b < Biomes.IDS.size() and Biomes.IDS[b] in only:
		return true
	var cave: int = gen.cave_kind_at(cell.x, cell.y, cell.z) if gen != null else Biomes.NONE
	return cave != Biomes.NONE and cave < Biomes.IDS.size() and Biomes.IDS[cave] in only


## Whether the grass on top of `cell` can be cut: a material with a top to cut (see
## Tools.mown), stone with moss on it (Grass.stone_moss) or bare ground with a plant on it
## (wild_on: a cactus on sand), open to the air above, with no bush on it; by tool `t` when given, which may cut only what grows tall on it (see
## Tools.mows_low).
func can_mow(cell: Vector3i, t := {}) -> bool:
	# Air, or a cell under another (most of the cells the action button looks over, at
	# the head and the waist or under the ground) has no top to cut, nor snow on it.
	var up := cell + Vector3i.UP
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if m == Mat.AIR or world.get_cell(up.x, up.y, up.z) != Mat.AIR:
		return false
	if snow_gathered(cell, t) != "":
		return true
	if m == Mat.WATER:
		# A water lily is picked off the still water it floats on (Grass.floating).
		return not Grass.floating(world, cell.x, cell.y, cell.z).is_empty()
	if world.bushes.has(up) or world.blocker_top(up.x, up.y, up.z) > 0.0:
		return false
	if Tools.mown(m) < 0 and not Grass.stone_moss(world, cell.x, cell.y, cell.z):
		return wild_on(cell) and deposit_at(cell) == ""
	# A deposit in the grass is broken off with its tool (deposit_at), not cut down with it.
	return (t.is_empty() or Tools.mows_low(t) or Grass.has_tall(world, cell)) and deposit_at(cell) == ""


## Whether a wild plant stands now on ground `cell` that has no grass to cut (a cactus on sand, morels on an old burn,
## reeds on clay): it is cut off and the ground stays, its turf "" until spring. Not on a bed or where something was sown
## (reap). Kept WILD_KEPT_MS a cell, as deposit_at keeps its.
func wild_on(cell: Vector3i) -> bool:
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if not Mat.can_slope(m) and not Grass.rock_ground(m) or Mat.is_bed(m) or world.turf_at(cell) != null or world.field_at(cell) != null:
		return false
	var now := Time.get_ticks_msec()
	var season: int = clock.season
	var kept: Array = _wild.get(cell, [])
	if not kept.is_empty() and now - int(kept[0]) < WILD_KEPT_MS and kept[1] == m and kept[2] == season:
		return kept[3]
	var found := not in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell).is_empty()
	if _wild.size() >= WILD_KEPT:
		_wild.clear()
	_wild[cell] = [now, m, season, found]
	return found


const WILD_KEPT_MS := 2000
const WILD_KEPT := 1024
## What wild_on keeps: cell -> [msec, material, season, whether a plant stands there].
var _wild := {}


## The item bare hands (tool `t`, any when not given) gather off the top of `cell`
## instead of its grass, "" for none: snow (the item of the material with the role
## "snow") where snow lies SNOW_GATHER deep or the ground is snow itself, the cell open
## to the sky with nothing standing on it. The snow lying is not used up, like the
## ground's fibre in a meadow. Hail lying as deep (Clock.hail_lies) is gathered as snow too, but where a flower or a crop
## grows the hands take that; so is the ash fallen by a volcano (Ashfall), as the thing it is.
func snow_gathered(cell: Vector3i, t := {}) -> String:
	if not t.is_empty() and t.get("tool", "") != "hand":
		return ""
	var snow := Mat.of_role("snow", -1)
	var up := cell + Vector3i.UP
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if m == Mat.AIR or world.get_cell(up.x, up.y, up.z) != Mat.AIR or world.bushes.has(up) \
			or world.blocker_top(up.x, up.y, up.z) > 0.0 or world.surface_y(cell.x, cell.z) != up.y:
		return ""
	if snow < 0 or Mat.RECORDS[snow].item == "":
		return _ash_gathered(cell)
	if m != snow:
		# (A test's clock may be a Dictionary or missing.)
		var lying = clock.get("snow") if clock != null else null
		var deep := maxf(float(lying) if lying != null else 0.0, world.peak_snow(up.y, cell.x, cell.z))
		if deep < SNOW_GATHER and not _hail_gathered(cell):
			return _ash_gathered(cell)
	return Mat.RECORDS[snow].item


## Whether hail lies deep enough on open ground `cell` to gather a handful of, with nothing to pick there but grass.
func _hail_gathered(cell: Vector3i) -> bool:
	var lying = clock.get("hail_lies") if clock != null else null
	if lying == null or float(lying) < SNOW_GATHER or Biomes.sandstorms(world.biome_at(cell.x, cell.z)):
		return false
	return _only_grass(cell)


## The ash lying on open ground `cell` deep enough to gather a handful of (Ashfall.item), "" for none.
func _ash_gathered(cell: Vector3i) -> String:
	if not clock is ClockScript:
		return ""
	var lying := Ashfall.lying(clock)
	if lying < SNOW_GATHER or lying * Ashfall.near(world, cell.x, cell.z) < SNOW_GATHER or not _only_grass(cell):
		return ""
	return Ashfall.item()


## Whether nothing grows on `cell` for the hands to pick but grass.
func _only_grass(cell: Vector3i) -> bool:
	return world.field_at(cell) == null and in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell).all(
		func(id: String) -> bool: return id == Plants.TUFT)


## Plants `ids` of grass cell `cell` without those that are not there now: gone in
## winter (mushrooms; a plant with `winter` off), or come up only after rain, in autumn's wave or with a rare
## phenomenon and not grown there (Plants `after_rain`, `autumn`, `phenomenon`; Clock.shroom_size, Clock.autumn_wave,
## Clock.bloom_size, Calendar.bloom).
func in_season(ids: Array, cell: Vector3i) -> Array:
	# Winter reaches only the open ground: in a cave nothing is gone with the season.
	var winter: bool = clock.season == WINTER and world.surface_y(cell.x, cell.z) == cell.y + 1
	# (A test's clock may be a Dictionary without it: none grown then.)
	var shrooms = clock.get("shrooms")
	var grown := ClockScript.shroom_size(float(shrooms) if shrooms != null else 0.0, cell.x, cell.z) > 0.0
	var wave := ClockScript.autumn_wave(clock.season, clock.season_part()) if clock is ClockScript else 0.0
	var autumn := ClockScript.shroom_size(wave, cell.x, cell.z) > 0.0
	var bloom: float = clock.calendar.bloom(clock) if clock is ClockScript else 0.0
	var called := ClockScript.bloom_size(bloom, cell.x, cell.z) > 0.0
	return ids.filter(func(id: String) -> bool:
		var p: Dictionary = Plants.BY_ID.get(id, {})
		return (not winter or p.get("winter", true)) and (grown or not p.get("after_rain", false)) \
			and (autumn or not p.get("autumn", false)) and (called or not p.get("phenomenon", false)))


## The name of what is picked by hand on grass cell `cell` (moss, mushrooms; a plant with
## `pick`), "" when nothing there is: cutting the cell picks it first.
func picking(cell: Vector3i) -> String:
	for id in in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell):
		var p: Dictionary = Plants.BY_ID.get(id, {})
		if p.get("pick", false):
			return p.title
	return ""


## The cells tool `t` of `who` cuts the grass of when it swings at the first of `order`
## it can cut: that one, and for a scythe the ones beside it in an arc in front of the body.
func mow_targets(who, order: Array[Vector3i], t: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for c in order:
		if can_mow(c, t) and not too_far(who, c, t.reach):
			for s in (Tools.sweep(c, who.facing_step()) if t.area > 1 else [c]):
				if out.size() < t.area and can_mow(s, t) and not too_far(who, s, t.reach):
					out.append(s)
			break
	return out


## Cuts the grass on top of `cells` in one swing of the tool in use (see mow); `area` stands for the tool's own (a
## sword's strong blow, WorldActions.strong_blow).
func mow_swing(who, cells: Array[Vector3i], area := 0) -> Dictionary:
	var t: Dictionary = who.tool()
	# A scythe's arc knocks the berries off the ripe bushes in it too.
	# (Not `x if c else []`: an untyped [] put into a typed array is a script error.)
	var arc: Array[Vector3i] = []
	if not cells.is_empty() and (area if area > 0 else int(t.area)) > 1:
		arc = Tools.sweep(cells[0], who.facing_step())
	if cells.is_empty():
		return {}
	var was: int = world.get_cell(cells[0].x, cells[0].y, cells[0].z)
	var stuff := Mat.GRASS if was != Mat.STONE else Mat.LEAVES
	var lies := snow_gathered(cells[0], t)
	if lies != "":
		stuff = Ashfall.material() if lies == Ashfall.item() else Mat.of_role("snow", stuff)
	if not mow(who, cells, arc):
		return {}
	var done := _work(skilled(who, "gather", t.swing), "", (Vector3(cells[0]) + Vector3(0.5, 1.0, 0.5)) * CELL, stuff)
	who.use_tool()
	return done


## Cuts the grass on top of `cells` (see can_mow) in two stages: first what grows tall
## on it (tall grass, flowers, ears, reeds; see Grass), and the cell stays grass cut
## short until spring (WorldData.turf); grass with nothing tall on it is cut down to the
## material under it (its `mow`) and gives its `mow_gives` with what the low grass had.
## What is cut falls on the cell, and the berries of ripe bushes on the grass cells
## `knock` (a scythe's arc) fall beside them. True if anything was cut.
func mow(who, cells: Array[Vector3i], knock: Array[Vector3i] = []) -> bool:
	var asked := not cells.is_empty()
	cells = _allowed(who, cells, "harvest")
	knock = _allowed(who, knock, "harvest")
	if asked and cells.is_empty() or not who.act("cut", "gather"):
		return false
	var keys := {}
	var q := _got(who, "gather")
	var t: Dictionary = who.tool()
	for c in cells:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c, clock.day])
		# Where snow lies the hands take a handful of it and leave the grass under it.
		var snow := snow_gathered(c, t)
		if snow != "":
			var handful := 2 if _extra(who, "gather") else 1
			world.heap_drop(Items.get_item(snow).get("id", snow), floor_under(c + Vector3i.UP), handful, rng.randf() * TAU, q)
			keys[WorldData.chunk_key(c.x, c.z)] = true
			continue
		var m: int = world.get_cell(c.x, c.y, c.z)
		var to := Tools.mown(m)
		var plants := in_season(Grass.plants_on(world, c.x, c.y, c.z), c)
		var tall := plants.filter(func(id: String) -> bool: return id != Plants.TUFT)
		if tall.is_empty() and to < 0:
			# Nothing to cut on moss picked bare, on water or on bare ground.
			continue
		var gives := {}
		for id: String in tall:
			met.emit(who, "plants", id, "gathered")
		# Seeds are found more often by a herbalist (SkillSet.seed_luck); a find with `found.lands` comes only in those
		# biomes (white and red flowers' seeds).
		var luck: float = who.skills.seed_luck() if who.get("skills") != null else 1.0
		var found := func(id: String, p: float) -> bool: return found_here(id, c) and who.finds.found(id, p)
		if not tall.is_empty():
			gives = Plants.harvest(tall, rng, luck, found)
			_pull_plants(c, tall)
		else:
			gives = Plants.harvest(plants, rng, luck, found)
			var own: Dictionary = Mat.RECORDS[m].mow_gives
			for id in own:
				gives[id] = gives.get(id, 0) + own[id]
			world.set_turf(c, null)
			world.set_material(c.x, c.y, c.z, to)
			_changed(c)
		if not gives.is_empty() and _extra(who, "gather"):
			var first: String = gives.keys()[0]
			gives[first] += 1
		var at: Vector3 = floor_under(c + Vector3i.UP)
		for id in gives:
			# A berry picked after the frost is its sweeter `frosted` (cranberries from under the snow, backlog 2д.4).
			world.heap_drop(frosted(Items.get_item(id).get("id", id), c), at, gives[id], rng.randf() * TAU, q)
		keys[WorldData.chunk_key(c.x, c.z)] = true
	for c in knock:
		var at := c + Vector3i.UP
		if not world.bushes.has(at):
			continue
		var b: Dictionary = Bushes.TYPES[world.bushes[at]]
		if not ripe(at, b):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([at, clock.day])
		var p := (Vector3(at) + Vector3(0.5, 0.0, 0.5)) * CELL
		world.heap_drop(frosted(b.fruit, at), p + Vector3(rng.randf_range(-SCATTER, SCATTER), 0.0, rng.randf_range(-SCATTER, SCATTER)),
			berry_count(at, b), rng.randf() * TAU, q)
		world.bush_picked[at] = true
		world.note_bush(at)
		looks_changed.emit(WorldData.chunk_key(at.x, at.z))
		keys[WorldData.chunk_key(floori(p.x / CELL), floori(p.z / CELL))] = true
	for key in keys:
		drops_changed.emit(key)
	return true


## Takes plants `ids` off grass cell `cell`, which stays grass cut short: drawn again at
## once (grass_changed), and a puffball among them breathes out its spores (spores).
func _pull_plants(cell: Vector3i, ids: Array) -> void:
	world.set_turf(cell, "")
	grass_changed.emit(cell)
	for id: String in ids:
		if Plants.BY_ID.get(id, {}).get("puff", false):
			spores.emit((Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL)
			break


## Crushes what gives way underfoot (a plant with `crush`, a puffball) on the grass cell
## `who` stands on, once as they step onto it (Session.step_players): it is gone, and
## its spores make the picture swim and blur for its `crush` seconds (Vitals.spores_in).
func tread(who) -> void:
	if who.body == null or who.body.world == null or who.is_dead() or who.riding != "":
		return
	var p: Vector3 = who.position
	var cell := Vector3i(floori(p.x / CELL), floori(p.y / CELL - 0.5), floori(p.z / CELL))
	var whose: int = who.get_instance_id()
	if _trod.has(whose) and _trod[whose] == cell or not who.body.standing(p):
		return
	_trod[whose] = cell
	wear(cell)
	var plants := in_season(Grass.plants_on(world, cell.x, cell.y, cell.z), cell)
	var seconds := 0.0
	var crushed := []
	for id: String in plants:
		var k: float = Plants.BY_ID.get(id, {}).get("crush", 0.0)
		if k > 0.0:
			seconds = maxf(seconds, k)
			crushed.append(id)
	if crushed.is_empty():
		return
	_pull_plants(cell, crushed)
	who.vitals.spores_in(seconds)
	var gives: Dictionary = Plants.BY_ID[crushed[0]].get("gives", {})
	who.sources.spores = "" if gives.is_empty() else gives.keys()[0]
	who.nag("spores", "[spores_in_the_eyes]")


## A step onto ground cell `cell` (tread) wears it: natural ground whose material has a
## `tread` (grass, moss) open to the sky counts the steps, which fade over the
## `overgrow_days` of what it becomes (WorldData.wear); at half its `tread_steps` the
## grass is cut short (turf ""), at all of them the top becomes a trodden path (Mat.paces:
## quicker to walk), which remembers what it was. A path walked over again keeps fresh;
## one nobody walks grows over (ActionsNature.regrow_row). What was sown is not trodden, nor
## the ground under a deposit (deposit_at), which would go with the grass.
func wear(cell: Vector3i) -> void:
	if not clock is ClockScript:
		return
	var col := Vector2i(cell.x, cell.z)
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	var r: Variant = world.wear_at(col)
	var now: float = clock.now()
	if r != null and r[2] != "":
		if m == _path_of(r[2]):
			r[1] = now
			world.set_wear(col, r)
			return
		# Dug away or built over since: the ground there starts afresh.
		r = null
		world.set_wear(col, null)
	var to: int = Mat.tread_to[m] if m >= 0 and m < Mat.tread_to.size() else -1
	if to < 0 or not world.is_natural(cell.x, cell.y, cell.z) or world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR:
		return
	var grown: Variant = world.turf_at(cell)
	if grown != null and grown != "" or world.field_at(cell) != null or deposit_at(cell) != "":
		return
	var steps: float = Mat.RECORDS[m].tread_steps
	var days: float = Mat.RECORDS[to].overgrow_days
	var w := 0.0
	if r != null:
		w = r[0] if days <= 0.0 else maxf(0.0, r[0] - (now - r[1]) * steps / days)
	w += 1.0
	if w >= steps:
		world.set_turf(cell, null)
		world.set_material(cell.x, cell.y, cell.z, to)
		world.set_wear(col, [0.0, now, Mat.IDS[m]])
		_changed(cell)
		return
	world.set_wear(col, [w, now, ""])
	if w >= steps * 0.5 and grown == null and m == Mat.GRASS:
		world.set_turf(cell, "")
		grass_changed.emit(cell)


## The path material `from` (a material's id) becomes trodden (its `tread`), -1 for none.
static func _path_of(from: String) -> int:
	var m := Mat.index(from)
	return Mat.tread_to[m] if m >= 0 else -1


# --- Placing blocks -------------------------------------------------------------------


## How deep `cell` lies, in levels: under the sea's level, or under the highest ground
## the world grew in its column (a gallery into a hill, a cave; what was dug or built
## there does not count), whichever is more; 0 at the top.
func depth(cell: Vector3i) -> int:
	var cover: int = world.wild_top(cell.x, cell.z) - cell.y
	return maxi(maxi(world.sea_level - cell.y, cover), 0)


## Forgets what is kept of player `who`, who left (Session.remove_player; audit GAME-112).
func forget_player(who) -> void:
	_trod.erase(who.get_instance_id())
