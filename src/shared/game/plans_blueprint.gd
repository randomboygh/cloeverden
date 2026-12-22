extends "res://src/shared/game/plans_things.gd"
## The blueprint, part 4 (see plans.gd): drawing and taking off shapes (draw), replacing blocks,
## the earthwork under a floor, levelling the ground, the order cells are built in (sort, near)
## and building them (build).


## Draws shape `kind` from `a` to `b` (see shape) with the block `who` holds, or takes
## the ghost off the box round it (`erase`, see erase_box); only where `who` may build
## and a block could go (fits: in the world, not this block already, open air or water,
## a floor's ground), by the rules over the world `actions` (WorldActions, which holds
## the plans: passed, not kept, so the two make no cycle). With `replace_it` the blocks
## in the box are marked to be rebuilt of the block held instead (replace). Returns how
## many cells changed. The eraser touches only what `only` names (ONLY_BLOCKS, ONLY_THINGS;
## ONLY_ALL both) and of the things and fences only those of palette tab `tab` (TABS, "" for
## any): the build mode's tab chosen.
func draw(actions, who, kind: String, a: Vector3i, b: Vector3i, height: int, thick := 1, erase_it := false,
		form := 0, level := false, replace_it := false, only := ONLY_ALL, tab := "") -> int:
	var item: String = who.held()
	if too_big(kind, a, b, height, thick, form & 15):
		who.nag("plan_big", "[the_blueprint_is_too_big]")
		return 0
	if not within_reach(who, a) or not within_reach(who, b):
		return 0
	if replace_it and not erase_it:
		# A road is laid into natural ground, never in place of a block built.
		return 0 if is_road(item) else replace(actions, who, kind, a, b, height, thick)
	var p: Vector3 = who.position
	if erase_it:
		return _erase_drawn(actions, who, kind, a, b, height, thick, level, only, tab)
	if kind == "flatten":
		return _flatten(actions, who, a, b)
	var block := Mat.index(Items.get_item(item).get("place", ""))
	if block < 0 and is_fence(item):
		# A fence is one segment high and thick, along a line or round a square.
		if kind not in ["line", "square"]:
			who.nag("plan_fence", "[a_fence_is_drawn_as]")
			return 0
		height = 1
		thick = 1
		form = 0
	elif block < 0:
		who.nag("plan_block", "[choose_a_block_for_the]")
		return 0
	elif Mat.is_laid(block):
		# A road lies flat in the ground as it is: no height, form or levelling (road_cells).
		if kind not in ROADS:
			who.nag("plan_road", "[a_road_is_drawn_as_a]")
			return 0
		return _add_drawn(who, item, road_cells(actions, who, kind, a, b, thick, Vector2(p.x, p.z)), {}, {})
	if kind == "roof":
		# A roof (backlog 2з item 6) rests on the walls under it: no earthwork, nothing told hanging.
		var tops := roof(a, b, form & 15)
		var all_tops: Array[Vector3i] = []
		all_tops.assign(tops.keys())
		return _add_drawn(who, item, sort(actions, who, kind, a, all_tops, block, true), {}, tops)
	form &= 15 | BAND
	if form & 3 == 0 or kind not in FLIGHTS:
		form = 0
	var steps := flight(kind, a, b, height, Vector2(p.x, p.z), thick, form)
	var all := shape(kind, a, b, height, Vector2(p.x, p.z), thick, form)
	# A fence is set on the ground as it lies; a figure of blocks cuts into it or stands on legs with `level`.
	var work := earthwork(actions, who, kind, a, b, all, form, block) if level and block >= 0 else {}
	var sorted := sort(actions, who, kind, a, all, block, hangs_by_shape(form), work)
	return _add_drawn(who, item, sorted, work, steps)

## The ghost of a door set into a room just drawn (draw «cube» from `a` to `b`, `height`
## high; the build mode's setting «Дверь в комнате», backlog 2з item 3): the smallest door in
## the bag of `who` that the walls are high enough for, in the middle of the wall on their
## side (the one they stand before, or the nearest from inside), its face outward, as
## put_thing would set it there. Nothing where the bag holds no door, the wall is too short
## for a door between its corners or no door fits. True if one was set.
func room_door(actions, who, a: Vector3i, b: Vector3i, height: int, thick := 1) -> bool:
	var placed = who.get("placed")
	if placed == null or things.size() >= MAX_THINGS:
		return false
	var walls := maxi(clampi(height, MIN_HEIGHT, MAX_HEIGHT), MIN_ROOM) - 2
	var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z))
	var p: Vector3 = who.position / CELL
	# How far the player stands out past each side (SIDES order: north, east, south, west):
	# the wall they stand before, or from inside the nearest one.
	var past := [lo.y - p.z, p.x - (hi.x + 1), p.z - (hi.y + 1), lo.x - p.x]
	var face := 0
	for i in 4:
		if past[i] > past[face]:
			face = i
	var along_x := face % 2 == 0
	var length := (hi.x - lo.x if along_x else hi.y - lo.y) + 1
	var inner := length - 2 * clampi(thick, MIN_THICK, MAX_THICK)
	if inner < 1:
		return false
	var mid := (lo.x + hi.x) / 2 if along_x else (lo.y + hi.y) / 2
	var row: int = [lo.y, hi.x, hi.y, lo.x][face]
	var aim := Vector3i(mid, a.y + 1, row) if along_x else Vector3i(row, a.y + 1, mid)
	# The doors of the bag, the smallest first (a gate or double doors only where it fits).
	var doors: Array = []
	for s in who.inventory.slots:
		if s == null or doors.has(s[0]):
			continue
		var rec := Items.get_item(s[0])
		if rec.get("door", false) and not rec.get("hatch", false) and not rec.get("fence", false) \
				and rec.get("prop", "none") != "none":
			doors.append(s[0])
	var cells_of := func(id: String) -> Array: return placed.volume_of(id, Vector3i.ZERO, 0)
	doors.sort_custom(func(x: String, y: String) -> bool: return cells_of.call(x).size() < cells_of.call(y).size())
	for id: String in doors:
		var cells: Array = cells_of.call(id)
		var high := 0
		var wide := 0
		for c: Vector3i in cells:
			high = maxi(high, c.y + 1)
		wide = cells.size() / maxi(high, 1)
		if high > walls or wide > inner:
			continue
		var found: Array = placed.ghost_spot(who, self, id, aim, -1, false, face)
		if found[0] != null and not _set_thing(actions, who, placed, id, found[0], found[1]).is_empty():
			return true
	return false


## The eraser of draw: the ghost cells and things in the box round the figure go, and the
## blocks players built there with no ghost on them are marked to be taken down (CUT);
## `only` keeps it to the blocks or to the things, `tab` to the things of a tab (draw). How many
## cells changed.
func _erase_drawn(actions, who, kind: String, a: Vector3i, b: Vector3i, height: int, thick: int, level: bool,
		only := ONLY_ALL, tab := "") -> int:
	var p: Vector3 = who.position
	# The farming mode's marks stay; the ghost things in the box go with the blocks.
	var box: Array = []
	var things_gone := 0
	var near := Vector2(p.x, p.z)
	# With `level` the box reaches under the figure as far as its earthwork, but there
	# takes only the ghost of the earth (soil): a floor drawn below stays.
	var figure := erase_box(kind, a, b, height, near, thick)
	var ys := Vector2i(figure[0].y, figure[-1].y) if not figure.is_empty() else Vector2i.ZERO
	# Blocks players built in the box with no ghost on them are marked to be taken down
	# (CUT: the action button digs them out into the bag, from the top; the user's ask,
	# 2026-11-30: the eraser takes off the blueprint and what is built alike).
	var down: Array = []
	for c in erase_box(kind, a, b, height, near, thick, level):
		var over := c.y < ys.x or c.y > ys.y
		if cells.has(c) and not is_mark(cells[c]) and (not over or is_earth(cells[c])) and erases(only, cells[c]) \
				and (not is_fence(cells[c]) or in_tab(cells[c], tab)):
			box.append(c)
		if over:
			continue
		if only != ONLY_THINGS and not cells.has(c) and takes_down(actions, who, c):
			down.append(c)
		if c.y == ys.x and only != ONLY_THINGS:
			# The legs of the figure whose lowest level this is go with it.
			box.append_array(legs_under(c))
			# The road in the ground under the figure's bottom (road_under): its ghost goes,
			# a road laid is marked to be taken up.
			for r: Vector3i in road_under(actions, who, c):
				if cells.has(r):
					box.append(r)
				elif not down.has(r):
					down.append(r)
		var t := thing_at(c) if only != ONLY_BLOCKS else {}
		if not t.is_empty() and in_tab(t.item, tab) and (actions == null or actions.territory_allows(who, t.cell, "build")):
			drop_thing(t)
			things_gone += 1
	var gone := erase(actions, who, box) + things_gone
	var room := MAX_CELLS - cells.size()
	if down.size() > room:
		who.nag("plan_full", "[too_many_blueprints]")
		down = down.slice(0, maxi(0, room))
	for c: Vector3i in down:
		cells[c] = CUT
		forms.erase(c)
	if not down.is_empty():
		changed.emit(down, CUT)
	return gone + down.size()


## The cells that fit of draw (`sorted`: sort) become ghosts of `item` (with the forms of their flight's
## `steps`), its legs too, and the earthwork `work` under them is marked to dig (CUT) and fill (the
## soil), as far as MAX_CELLS lets. How many cells changed.
func _add_drawn(who, item: String, sorted: Dictionary, work: Dictionary, steps: Dictionary) -> int:
	var added: Array = []
	var full := false
	for c: Vector3i in sorted.fit:
		if cells.size() + added.size() >= MAX_CELLS:
			full = true
			break
		added.append(c)
	var figure := added.size()
	for c: Vector3i in sorted.get("legs", []) if figure > 0 else []:
		if cells.size() + added.size() >= MAX_CELLS:
			full = true
			break
		added.append(c)
	# The earth is dug out and filled in only under a figure that goes on.
	var cut: Array = []
	var fill: Array = []
	if not added.is_empty():
		for c: Vector3i in work.get("cut", []):
			if cells.size() + added.size() + cut.size() >= MAX_CELLS:
				full = true
				break
			cut.append(c)
		for c: Vector3i in work.get("fill", []):
			if cells.size() + added.size() + cut.size() + fill.size() >= MAX_CELLS:
				full = true
				break
			fill.append(c)
	if full:
		who.nag("plan_full", "[too_many_blueprints]")
	for i in added.size():
		var c: Vector3i = added[i]
		cells[c] = item
		var form: int = LEG if i >= figure else int(steps.get(c, 0))
		if form != 0:
			forms[c] = form
		else:
			forms.erase(c)
	var soil := soil_item()
	for c: Vector3i in cut:
		cells[c] = CUT
		forms.erase(c)
	for c: Vector3i in fill:
		cells[c] = soil
		forms.erase(c)
	if not added.is_empty():
		changed.emit(added, item)
	if not cut.is_empty():
		changed.emit(cut, CUT)
	if not fill.is_empty():
		changed.emit(fill, soil)
	return added.size() + cut.size() + fill.size()


## Replacing the material (the build mode's «заменить», the user's idea 6 and picks,
## 2026-11-26): in the box round shape `kind` from `a` to `b` (erase_box) every block
## players built of another material than the block `who` holds becomes a ghost cell of
## that block, keeping its form (a slope stays a slope, turned as it was), and the ghost
## blocks there of another material are repainted with it (their forms kept too); natural
## ground, trees, the earth to dig or fill and the farming marks stay. Built by the action
## button as any ghost (build), from the bottom: once the new block is in the bag the old
## one is knocked out with the bag's best tool for it (into the bag, as dug) and the new
## one put in its place in the same work, so no hole is left.
## Only where `who` may build. How many cells changed.
func replace(actions, who, kind: String, a: Vector3i, b: Vector3i, height: int, thick := 1) -> int:
	var item: String = who.held()
	var block := Mat.index(Items.get_item(item).get("place", ""))
	if block < 0:
		who.nag("plan_block", "[choose_a_block_for_the]")
		return 0
	var p: Vector3 = who.position
	var added: Array = []
	var fresh := 0
	var full := false
	for c in with_legs(erase_box(kind, a, b, height, Vector2(p.x, p.z), thick)):
		var was: String = cells.get(c, "")
		if was == item or is_mark(was) or is_earth(was) or was != "" and not Items.get_item(was).has("place"):
			continue
		if was == "" and not replaceable(actions, c, block):
			continue
		if actions != null and not actions.territory_allows(who, c, "build"):
			continue
		if was == "":
			if cells.size() + fresh >= MAX_CELLS:
				full = true
				break
			fresh += 1
		added.append(c)
	if full:
		who.nag("plan_full", "[too_many_blueprints]")
	for c: Vector3i in added:
		if not cells.has(c) and actions != null:
			var f: int = actions.world.form_at(c.x, c.y, c.z)
			if f != 0:
				forms[c] = f
			else:
				forms.erase(c)
		cells[c] = item
	if not added.is_empty():
		changed.emit(added, item)
	return added.size()


## Whether the block in cell `c` may be replaced by `block` (replace): one players built
## (not natural ground, not a tree's), of another material, with no thing in its cell.
func replaceable(actions, c: Vector3i, block: int) -> bool:
	if actions == null or _thing_cells.has(c):
		return false
	var w = actions.world
	if not w.in_bounds(c.x, c.y, c.z) or c.y < 1:
		return false
	var m: int = w.get_cell(c.x, c.y, c.z)
	return m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != block and not w.is_natural(c.x, c.y, c.z) \
			and not w.blockers.has(c) and not w.ladders.has(c) and actions.tree_of(c) == null


## Whether ghost block `item` at cell `c` stands where a block players built of another
## material is to be dug out first (replace); soft ground (a built heap of earth) is not:
## the new block takes its place at once, as a floor's (build).
func _replaced(actions, c: Vector3i, item: String) -> bool:
	var block := Mat.index(Items.get_item(item).get("place", ""))
	return block >= 0 and replaceable(actions, c, block) \
			and not _soft(actions.world.get_cell(c.x, c.y, c.z))


## The item of the soil a dip is filled with (flattening, earthwork): what dirt gives.
static func soil_item() -> String:
	return Mat.RECORDS[Mat.DIRT].item


## Whether the eraser keeping to `only` (draw) takes the ghost cell of `v` off: a fence's
## ghost is a thing's, the rest (blocks, the earthwork's marks) are blocks'.
static func erases(only: int, v: String) -> bool:
	return only == ONLY_ALL or (only == ONLY_THINGS) == is_fence(v)


## Whether ghost item `v` is the earth's: a cell to dig out or soil to fill a dip with.
static func is_earth(v: String) -> bool:
	return v == CUT or v == soil_item()


## The earthwork under figure `kind` drawn from `a` to `b` (its cells `all`, of `form`: see
## shape, flight; of `block`) on uneven ground (the user's item 11 of 2026-11-26 and picks of 2026-12-22,
## decision 238). Into a slope the ground is cut: under its footprint (a line's columns, the whole rectangle of a plane,
## a square, a box) the natural ground from its lowest level up is dug out, whole where it stands at most FLAT_UP
## levels over the figure's level, only as high as the figure under a higher hill (_cut_to) and under a line, which cuts
## only its own cells. Out from a slope the figure stands on legs of its own block (LEG) down to the ground, through
## water too, at most DOWN_MOST levels (a deeper drop is left and the figure hangs there): solid under walls, posts
## under the edges of a floor (_footing). A figure of loose ground (earth, sand) stands on a heap of soil instead,
## FLAT_DOWN levels high at the most. A flight of slopes or stairs has only its legs, under the columns that reach down
## to the figure's level (what hangs by its shape, a band's underside or an upturned slope, stays open): a flight up a
## hill stays on the hill. A figure laid on a structure (_on_structure: a ceiling over walls) has none, the room under it stays. Trees,
## what players built and ghost cells stay; only where `who` may build. {"cut": cells to dig out (not the figure's),
## "dig": the figure's cells in natural ground → true (its blocks go there once it is dug), "legs": cells of the legs,
## "fill": cells of soil, "under": the cells right under the figure that hold it so → true}; {} with no world, or a
## footprint over MAX_FLAT columns.
func earthwork(actions, who, kind: String, a: Vector3i, b: Vector3i, all: Array[Vector3i], form := 0,
		block := -1) -> Dictionary:
	if actions == null or all.is_empty():
		return {}
	var flight_of := form & 3 != 0 and kind in FLIGHTS
	var mine := {}
	# Each column's level: the lowest cell of the figure there.
	var cols := {}
	var top: int = all[0].y
	for c in all:
		mine[c] = true
		top = maxi(top, c.y)
		var col := Vector2i(c.x, c.z)
		cols[col] = mini(cols.get(col, c.y), c.y)
	if flight_of:
		for col: Vector2i in cols.keys():
			if cols[col] > a.y:
				cols.erase(col)
	var legs := {} if block >= 0 and Mat.can_slope(block) else _footing(kind, a, b, cols, flight_of)
	if not flight_of and kind in ["plane", "square", "cube"]:
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				cols[Vector2i(x, z)] = a.y
	if cols.size() > MAX_FLAT:
		return {}
	var tops := {}
	if not flight_of:
		for col: Vector2i in cols:
			tops[col] = top if kind == "line" else _cut_to(actions, col, a.y, top)
	return _level_columns(actions, who, cols, tops, mine, legs)


## How high the natural ground of column `col` is dug out for a figure or a copy on level `ground` reaching up to
## `top`: to its surface where that stands at most FLAT_UP levels over `ground`, to `top` under a higher hill, which
## stays over it.
func _cut_to(actions, col: Vector2i, ground: int, top: int) -> int:
	var bump := top
	while bump <= ground + FLAT_UP and _natural_ground(actions, Vector3i(col.x, bump, col.y)):
		bump += 1
	return maxi(top, bump - 1) if bump <= ground + FLAT_UP else top


## What stands on legs of a figure (_footing): a wall, a post of a floor, or the floor's rim between two posts, which
## only closes a gap one level high.
enum { WALL, POST, RIM }


## The columns of figure `kind` from `a` to `b` whose blocks run down to the ground where it drops away (its legs, see
## earthwork), of `own`, those its cells take, by column → WALL, POST or RIM. Walls stand on all their columns (a line,
## a square, a flight of either), a room and a flight across a rectangle on their rim, a floor on posts under its rim:
## at the corners and at most POST_STEP cells apart.
static func _footing(kind: String, a: Vector3i, b: Vector3i, own: Dictionary, flight_of: bool) -> Dictionary:
	var out := {}
	var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z))
	var posts := kind == "plane" and not flight_of
	var at_x := _posts(lo.x, hi.x) if posts else {}
	var at_z := _posts(lo.y, hi.y) if posts else {}
	for col: Vector2i in own:
		var side := col.x == lo.x or col.x == hi.x
		var end := col.y == lo.y or col.y == hi.y
		if kind in ["line", "square"] or not posts and (side or end):
			out[col] = WALL
		elif side or end:
			out[col] = POST if side and at_z.has(col.y) or end and at_x.has(col.x) else RIM
	return out


## Where the posts of a floor's edge from cell `lo` to cell `hi` stand (_footing): at its ends and evenly between them,
## at most POST_STEP cells apart.
static func _posts(lo: int, hi: int) -> Dictionary:
	var parts := maxi(1, ceili(float(hi - lo) / POST_STEP))
	var out := {}
	for i in parts + 1:
		out[lo + roundi(float(i * (hi - lo)) / parts)] = true
	return out


## The earthwork (see it) over columns `cols` (column → the lowest level of a figure or a copy there; at most MAX_FLAT)
## of one whose blocks' cells are `mine`: the natural ground from there up to the column's level in `tops` (none
## there: nothing) is dug out; where the ground drops away, legs under the columns of `legs` (_footing), or with none
## soil in the dips.
func _level_columns(actions, who, cols: Dictionary, tops: Dictionary, mine: Dictionary, legs := {}) -> Dictionary:
	var w = actions.world
	# A figure laid on what players built (a ceiling over walls, a floor of an upper storey,
	# a roof) fills no dips: the room under it stays open (the user's report of 2026-11-26).
	var held := _on_structure(actions, cols)
	var deepest := FLAT_DOWN if legs.is_empty() else DOWN_MOST
	var out := {"cut": [], "dig": {}, "legs": [], "fill": [], "under": {}}
	for col: Vector2i in cols:
		var base: int = cols[col]
		for y in range(base, mini(int(tops.get(col, base - 1)) + 1, w.size_y)):
			var up := Vector3i(col.x, y, col.y)
			if not _natural_ground(actions, up) or cells.has(up) \
					or not actions.territory_allows(who, up, "build"):
				continue
			if mine.has(up):
				out.dig[up] = true
			else:
				out.cut.append(up)
		if held:
			continue
		if not legs.is_empty() and not legs.has(col):
			# The middle of a floor is held by its rim.
			out.under[Vector3i(col.x, base - 1, col.y)] = true
			continue
		var hole: Array = []
		var floor := false
		for i in deepest + 1:
			var down := Vector3i(col.x, base - 1 - i, col.y)
			if down.y < 0:
				break
			var m: int = w.get_cell(down.x, down.y, down.z)
			if m != Mat.AIR and m != Mat.WATER or cells.has(down) or _thing_cells.has(down) or w.blockers.has(down) \
					or w.ladders.has(down):
				floor = true
				break
			if i == deepest:
				break
			hole.append(down)
		# A drop deeper than that is left: the figure hangs over it.
		if not floor or hole.is_empty():
			continue
		if not legs.is_empty():
			out.under[hole[0]] = true
			if legs[col] == RIM and hole.size() > 1 or _joined(actions, cols, col, legs[col] == WALL):
				continue
		for c: Vector3i in hole:
			if not actions.territory_allows(who, c, "build"):
				break
			if legs.is_empty():
				out.fill.append(c)
				out.under[c] = true
			else:
				out.legs.append(c)
	return out


## Whether a figure over columns `cols` (column → its lowest level) is held in column `col` by what stands there and
## needs no legs (_level_columns): its cell is built already or, but for a `wall`'s, joins a structure beside the figure
## (a terrace its house, a floor the walls round it).
func _joined(actions, cols: Dictionary, col: Vector2i, wall: bool) -> bool:
	var at := Vector3i(col.x, cols[col], col.y)
	if _built(actions, at):
		return true
	for side in ROW_SIDES:
		if not wall and not cols.has(Vector2i(col.x + side.x, col.y + side.z)) and _built(actions, at + side):
			return true
	return false


## Whether a figure over columns `cols` (column → its lowest level) rests on a structure:
## under one of them is a block players built or the ghost of one (_built) that does not
## stand on the ground (_ground), as a wall, a pillar or a beam does. A paved path or a
## floor laid on the ground is none, nor is a wall the figure's own cell is in (a room drawn on from
## the wall of a house on its foundation: it is beside the house, not over it).
func _on_structure(actions, cols: Dictionary) -> bool:
	for col: Vector2i in cols:
		var base: int = cols[col]
		if base >= 2 and _built(actions, Vector3i(col.x, base - 1, col.y)) \
				and not _ground(actions, Vector3i(col.x, base - 2, col.y)) \
				and not _built(actions, Vector3i(col.x, base, col.y)):
			return true
	return false


## Whether cell `c` holds a block players built, not of loose ground (dirt, sand: a dip
## filled is ground), or the ghost of one (not the earth's: CUT, soil).
func _built(actions, c: Vector3i) -> bool:
	if cells.has(c):
		return not is_earth(cells[c])
	var w = actions.world
	var m: int = w.get_cell(c.x, c.y, c.z)
	return m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and not Mat.can_slope(m) \
			and not w.is_natural(c.x, c.y, c.z) and actions.tree_of(c) == null


## Whether the eraser marks the block in cell `c` to be taken down (draw with `erase_it`): a
## block players built (_built: not loose ground, not natural, not a tree's) with no ghost
## on it, not a thing's cell (a door's, a ladder's: things are left), where `who` may build.
func takes_down(actions, who, c: Vector3i) -> bool:
	if actions == null or cells.has(c) or c.y < 1 or not actions.world.in_bounds(c.x, c.y, c.z):
		return false
	var w = actions.world
	if w.blockers.has(c) or w.ladders.has(c) or not _built(actions, c):
		return false
	return actions.territory_allows(who, c, "build")


## The shapes whose stroke begins at the foot of what it begins on (stroke_base): walls are
## drawn from where the walls under the finger stand; a floor or a ceiling goes on top.
const ON_BASE := ["line", "square", "cube"]


## The cell a stroke of walls (ON_BASE) begins at when it begins on face `normal` of cell
## `c` (the user's ask, 2026-12-07: unfinished walls are finished by a stroke round them; a
## blueprint drawn over another one begins on its plane; one over blocks marked to be taken
## down at their height). On a block players built, a ghost block or a block marked to be
## taken down (_stands) with more of them under it, the stroke begins at the lowest of them,
## the foot of the wall; on a floor laid in the ground or a ceiling (the foot beside natural
## ground or over air: _plate) one cell over the foot. Else, on the ground, a floor, a lone
## block, the cell over the face tapped (c + normal) as ever.
func stroke_base(actions, c: Vector3i, normal: Vector3i) -> Vector3i:
	if not _stands(actions, c) or not _stands(actions, c + Vector3i.DOWN):
		return c + normal
	var foot := c + Vector3i.DOWN
	while foot.y > 1 and _stands(actions, foot + Vector3i.DOWN):
		foot += Vector3i.DOWN
	return foot + Vector3i.UP if _plate(actions, foot) else foot


## Whether cell `c` holds part of a structure for stroke_base: a block players built (_built),
## the ghost of one, or a built block marked to be taken down (CUT, not natural ground).
func _stands(actions, c: Vector3i) -> bool:
	if not actions.world.in_bounds(c.x, c.y, c.z):
		return false
	if cells.has(c):
		var v: String = cells[c]
		if v == CUT:
			return actions.world.get_cell(c.x, c.y, c.z) != Mat.AIR and not actions.world.is_natural(c.x, c.y, c.z)
		return not is_earth(v) and not is_mark(v)
	return _built(actions, c)


## Whether the foot `c` of a column of a structure (stroke_base) is a floor or a ceiling, not
## the lowest block of a wall: open below it (a ceiling over a room), or beside natural ground
## on its level (a floor laid in place of the top ground cell).
func _plate(actions, c: Vector3i) -> bool:
	var w = actions.world
	var under := c + Vector3i.DOWN
	if not cells.has(under) and not w.is_solid(under.x, under.y, under.z):
		return true
	for side in ROW_SIDES:
		if _natural_ground(actions, c + side):
			return true
	return false


## Whether the action button of `who` takes a block down now (the eraser's mark on a block
## players built within reach, takes_down; build digs those first): its label «Разобрать».
func taking_down(actions, who) -> bool:
	for c: Vector3i in near(who):
		if cells[c] == CUT and actions != null and not actions.world.is_natural(c.x, c.y, c.z) \
				and actions.world.get_cell(c.x, c.y, c.z) != Mat.AIR:
			return true
	return false


## Whether cell `c` is ground: natural ground, loose ground players put (a dip filled), or
## the ghost of the soil filling a dip.
func _ground(actions, c: Vector3i) -> bool:
	if cells.get(c, "") == soil_item():
		return true
	var m: int = actions.world.get_cell(c.x, c.y, c.z)
	return m != Mat.AIR and m != Mat.WATER and Mat.can_slope(m) or _natural_ground(actions, c)


## Whether cell `c` is natural ground a flattening digs out: not air, water or leaves, not
## built by players, not a tree's.
static func _natural_ground(actions, c: Vector3i) -> bool:
	var w = actions.world
	var m: int = w.get_cell(c.x, c.y, c.z)
	return m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and w.is_natural(c.x, c.y, c.z) \
			and actions.tree_of(c) == null


## Flattening (the build mode's «выровнять») the rectangle from `a` to `b` to the top of
## the level of `a`: the natural ground over it (FLAT_UP levels) becomes ghost cells to
## dig out (CUT), the holes in it down to solid ground (FLAT_DOWN levels) ghost cells of
## soil (the item dirt gives) to fill, where `who` may build. Trees are left standing,
## and so is what players built. How many cells changed.
func _flatten(actions, who, a: Vector3i, b: Vector3i) -> int:
	if actions == null:
		return 0
	var w = actions.world
	var soil := soil_item()
	var cut: Array = []
	var fill: Array = []
	for c: Vector3i in shape("flatten", a, b, 1):
		for y in range(c.y + 1, mini(c.y + 1 + FLAT_UP, w.size_y)):
			var up := Vector3i(c.x, y, c.z)
			var m: int = w.get_cell(up.x, up.y, up.z)
			if m == Mat.AIR or m == Mat.WATER or m == Mat.LEAVES or not w.is_natural(up.x, up.y, up.z) \
					or actions.tree_of(up) != null or cells.has(up):
				continue
			if actions.territory_allows(who, up, "build"):
				cut.append(up)
		for y in range(c.y, maxi(c.y - FLAT_DOWN, 0), -1):
			var down := Vector3i(c.x, y, c.z)
			var m: int = w.get_cell(down.x, down.y, down.z)
			if m != Mat.AIR and m != Mat.WATER:
				break
			if not cells.has(down) and actions.territory_allows(who, down, "build"):
				fill.append(down)
	var room := MAX_CELLS - cells.size()
	if cut.size() + fill.size() > room:
		who.nag("plan_full", "[too_many_blueprints]")
		cut = cut.slice(0, room)
		fill = fill.slice(0, maxi(0, room - cut.size()))
	for c: Vector3i in cut:
		cells[c] = CUT
		forms.erase(c)
	for c: Vector3i in fill:
		cells[c] = soil
		forms.erase(c)
	if not cut.is_empty():
		changed.emit(cut, CUT)
	if not fill.is_empty():
		changed.emit(fill, soil)
	if cut.is_empty() and fill.is_empty():
		who.nag("plan_flat", "[its_already_level_here]")
	return cut.size() + fill.size()


## The tool in the bag of `who` that digs material `m` fastest (its item, "" for bare
## hands), or null when nothing there digs it.
static func best_tool(who, m: int) -> Variant:
	var best: Variant = null
	var time := INF
	if Tools.can_dig(Tools.of(""), m):
		best = ""
		time = Tools.swing_time(Tools.of(""), m)
	for s in who.inventory.slots:
		if s == null or not Tools.is_tool_item(s[0]):
			continue
		var t := Tools.of(s[0])
		if Tools.can_dig(t, m) and Tools.swing_time(t, m) < time:
			best = s[0]
			time = Tools.swing_time(t, m)
	return best


## The ground cells a road (is_road: paving, a boardwalk; decision 210, the user's picks of
## 2026-12-16: 1А a flat strip in the ground, 3А no height and no levelling) drawn as shape
## `kind` (ROADS) from `a` to `b` goes into: the shape one level high and `thick` wide at the
## level of `a` (the air over the ground, where a floor's stroke begins), each of its cells
## into the ground under it (WorldActions.lay_spot, out of reach too: the builder walks), so
## the road follows the ground's slopes. {"fit": those ground cells, each once, but where a
## ghost lies already, "blocked": the shape's cells no ground takes a road under (stone,
## water, ground players built, a road, a bush, a tree, a thing, a crop), "hanging": none}.
func road_cells(actions, who, kind: String, a: Vector3i, b: Vector3i, thick := 1, near := Vector2.INF) -> Dictionary:
	var out := {"fit": [], "blocked": [], "hanging": []}
	if kind not in ROADS:
		return out
	var seen := {}
	for c in shape(kind, a, b, 1, near, thick):
		var spot: Variant = c
		if actions != null:
			spot = actions.lay_spot(who, c, actions.world.size_y, false)
			if spot == null or not actions.territory_allows(who, spot, "build"):
				out.blocked.append(c)
				continue
		if seen.has(spot) or cells.has(spot) or _thing_cells.has(spot + Vector3i.UP):
			continue
		seen[spot] = true
		out.fit.append(spot)
	return out


## The road cells under cell `c` of the bottom of an eraser's box (draw with `erase_it`),
## where a road's stroke would have put them (road_cells): the ghost of a road a level or
## two down, and a road laid a level down (to be taken up: the action button digs it out,
## it gives its item back and leaves earth), where `who` may build.
func road_under(actions, who, c: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for r: Vector3i in [c + Vector3i.DOWN, c + Vector3i.DOWN * 2]:
		if cells.has(r):
			if is_road(cells[r]) and (actions == null or actions.territory_allows(who, r, "build")):
				out.append(r)
			continue
		if r == c + Vector3i.DOWN and actions != null and r.y >= 1 \
				and Mat.is_laid(actions.world.get_cell(r.x, r.y, r.z)) and actions.territory_allows(who, r, "build"):
			out.append(r)
	return out


## The cells `all` of shape `kind` drawn from `a` with `block` (see shape), sorted:
## {"fit": those the ghost goes on, "blocked": those it cannot (inside other blocks, a
## floor buried under ground, where `who` may not build), "hanging": those of «fit»
## with nothing under them yet (uneven ground: a wall over a dip; none with `hangs`, an
## upturned flight, which hangs by its shape, nor a figure resting on a structure: a ceiling
## over walls, whose middle is held by them, _on_structure)}. Ghost cells there already and cells
## built of `block` already are in none.
## With the figure's earthwork `work` (see earthwork) its cells in natural ground fit (dug
## first), those over its legs or soil to fill do not hang, and "legs" are the legs that go on: none under a cell
## that does not. The client shows the same before the stroke ends.
func sort(actions, who, kind: String, a: Vector3i, all: Array[Vector3i], block: int, hangs := false,
		work := {}) -> Dictionary:
	var dig: Dictionary = work.get("dig", {})
	var under: Dictionary = work.get("under", {})
	var out := {"fit": [], "blocked": [], "hanging": [], "legs": work.get("legs", [])}
	var mine := {}
	# The lowest cell of the shape in each column: only those can hang (a ceiling rests
	# on the walls).
	var lowest := {}
	for c in all:
		mine[c] = true
		var col := Vector2i(c.x, c.z)
		lowest[col] = mini(lowest.get(col, c.y), c.y)
	# A figure laid on what players built hangs nowhere: a ceiling over walls is held by
	# them (the user's report of 2026-11-27: the room under it was told as uneven ground).
	if actions != null and not hangs and _on_structure(actions, lowest):
		hangs = true
	# The columns whose lowest cell does not go on.
	var barred := {}
	for c in all:
		if cells.has(c):
			continue
		if dig.has(c):
			out.fit.append(c)
			continue
		if block >= 0 and actions != null and actions.world.get_cell(c.x, c.y, c.z) == block:
			# Built already of that block: a stroke round an unfinished wall finishes it.
			continue
		var ok := fits(actions, c, block, is_floor(kind, a, c))
		if ok and actions != null:
			var w = actions.world
			var up := c + Vector3i.UP
			# A floor takes the place of the top ground cell, not of one buried under more.
			if is_floor(kind, a, c) and _soft(w.get_cell(c.x, c.y, c.z)) and w.is_solid(up.x, up.y, up.z) \
					and not mine.has(up):
				ok = false
			elif not actions.territory_allows(who, c, "build"):
				ok = false
		if not ok:
			out.blocked.append(c)
			if lowest[Vector2i(c.x, c.z)] == c.y:
				barred[Vector2i(c.x, c.z)] = true
			continue
		out.fit.append(c)
		var down := c + Vector3i.DOWN
		if actions != null and not hangs and lowest[Vector2i(c.x, c.z)] == c.y and not cells.has(down) \
				and not under.has(down) and not actions.world.is_solid(down.x, down.y, down.z):
			out.hanging.append(c)
	if not barred.is_empty():
		out.legs = out.legs.filter(func(c: Vector3i) -> bool: return not barred.has(Vector2i(c.x, c.z)))
	return out


## Whether cell `c` of shape `kind` drawn from `a` is a floor's lowest level: it may take
## the place of a bump of soft ground there (a plane, the bottom of a box).
static func is_floor(kind: String, a: Vector3i, c: Vector3i) -> bool:
	return kind in ["plane", "cube"] and c.y == a.y


## Takes every ghost cell off within PLAN_REACH of `who` where they may build (the
## farming mode's marks with `farm`, the blueprint's and its ghost things without); how many.
func clear(actions, who, farm := false) -> int:
	var near_cells: Array = []
	for c: Vector3i in cells:
		if is_mark(cells[c]) == farm and within_reach(who, c):
			near_cells.append(c)
	var gone := erase(actions, who, near_cells)
	if not farm:
		for t: Dictionary in things.duplicate():
			if within_reach(who, t.cell) and (actions == null or actions.territory_allows(who, t.cell, "build")):
				drop_thing(t)
				gone += 1
	return gone


## Takes the ghost off `of` (the cells that are ghost cells) where `who` may build.
func erase(actions, who, of: Array) -> int:
	var gone: Array = []
	for c: Vector3i in of:
		if cells.has(c) and (actions == null or actions.territory_allows(who, c, "build")):
			cells.erase(c)
			forms.erase(c)
			gone.append(c)
	if not gone.is_empty():
		changed.emit(gone, "")
	return gone.size()


## The blueprint's ghost cells of the column at `c` joined to it up and down (no gap
## between), `c` first; none when `c` is no ghost of a block (a mark, nothing).
func column_of(c: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if not cells.has(c) or is_mark(cells[c]):
		return out
	out.append(c)
	for dir: Vector3i in [Vector3i.UP, Vector3i.DOWN]:
		var at: Vector3i = c + dir
		while cells.has(at) and not is_mark(cells[at]) and out.size() < 2 * PLAN_REACH:
			out.append(at)
			at += dir
	return out


## Whether the ghost column at `c` (column_of) holds a slope or stairs: a double tap on it
## in the build mode turns them (turn_form).
func formed_at(c: Vector3i) -> bool:
	for at in column_of(c):
		if form_at(at) != 0:
			return true
	return false


## Turns the slopes and stairs of the ghost column at `c` (column_of) a quarter clockwise
## seen from above, each formed cell of it alike, so a band's underside turns with its top
## (the build mode's double tap on a ghost; the user's pick, 2026-11-26: the turn button is
## gone, a lone column rises away from the player and a double tap turns it), within reach
## of `who` (PLAN_REACH) and where they may build. How many cells turned.
func turn_form(actions, who, c: Vector3i) -> int:
	if not within_reach(who, c):
		return 0
	var turned := {}
	for at in column_of(c):
		if form_at(at) == 0 or actions != null and not actions.territory_allows(who, at, "build"):
			continue
		var f: int = forms[at]
		forms[at] = (f & ~12) | (((f >> 2 & 3) + 1) % 4) << 2
		if not turned.has(cells[at]):
			turned[cells[at]] = []
		turned[cells[at]].append(at)
	var count := 0
	for item: String in turned:
		count += turned[item].size()
		changed.emit(turned[item], item)
	return count


## Whether `block` could go in cell `c` some day: in the world, not that block already, and
## open (air, water), or a floor's ground (a cell the hands or a shovel dig); not where a
## ghost thing stands (a wall drawn through a ghost door goes round it).
func fits(actions, c: Vector3i, block: int, floor: bool) -> bool:
	if _thing_cells.has(c):
		return false
	if actions == null:
		return true
	var w = actions.world
	if not w.in_bounds(c.x, c.y, c.z) or c.y < 1:
		return false
	var m: int = w.get_cell(c.x, c.y, c.z)
	if m == block or w.blockers.has(c) or w.ladders.has(c):
		return false
	if block < 0:
		# A fence: in the air on the ground.
		return m == Mat.AIR
	return m == Mat.AIR or m == Mat.WATER or floor and _soft(m)


## Ground a floor takes the place of: dug by the hands or a shovel.
static func _soft(m: int) -> bool:
	return m != Mat.AIR and m != Mat.WATER and Mat.RECORDS[m].dig in ["hand", "shovel"]


## The ghost cells within reach of `who` (the farming mode's marks with `farm`, the
## blueprint's without), the lowest first, then the nearest.
func near(who, farm := false) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if cells.is_empty():
		return out
	var p: Vector3 = who.position / CELL
	var r := Tools.PLACE_REACH
	for c: Vector3i in cells:
		if is_mark(cells[c]) != farm:
			continue
		if absf(c.x + 0.5 - p.x) <= r and absf(c.z + 0.5 - p.z) <= r and absf(c.y - p.y) <= r:
			if (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(p + Vector3(0.0, 0.5 / CELL, 0.0)) <= r:
				out.append(c)
	out.sort_custom(func(x: Vector3i, y: Vector3i) -> bool:
		if x.y != y.y:
			return x.y < y.y
		return Vector3(x).distance_squared_to(p) < Vector3(y).distance_squared_to(p))
	return out


## Whether the action button of `who` builds now: a block in hand and a ghost cell within
## reach.
func builds(who) -> bool:
	return drawn_with(who.held()) and not near(who).is_empty()


## The action button builds one ghost cell within reach of `who` (near: the lowest, the
## nearest) whose block is in the bag or a chest near (stock_of; the one in hand first), at any level (not only
## below the level cut: inside a house the cut lies under its ceiling), where
## it stands on something (or is a floor's ground), clear of bodies and things, by the
## rules over the world `actions` (see draw). The swing of the work, {"swing"} alone
## when nothing could be built.
func build(actions, who) -> Dictionary:
	var stock = stock_of(who)
	var pick := _pick_ready(actions, who, stock)
	var missing: String = pick.missing
	var missing_tool := -1
	for c: Vector3i in pick.ready:
		var done := _build_cell(actions, who, c, pick, stock)
		if done.has("tool"):
			missing_tool = done.tool if missing_tool < 0 else missing_tool
		elif not done.is_empty():
			# Others near may join the building (Crews).
			return actions.crewed(done, "build")
	# Then the ghost things whose cells and ground are ready now (the user's pick,
	# 2026-11-26, 1А: the blocks first, then the things).
	var missing_thing := ""
	for t in near_things(who):
		if who.inventory.count(t.item) == 0:
			missing_thing = t.item if missing_thing == "" else missing_thing
			continue
		var set_down := _build_thing(actions, who, t)
		if not set_down.is_empty():
			return actions.crewed(set_down, "build")
	if missing != "":
		who.nag("no_block", Lang.line("[not_in_the_bag_or_chests]", [Items.title(missing)]))
	elif missing_thing != "":
		who.nag("no_block", Lang.line("[not_in_the_bag]", [Items.title(missing_thing)]))
	elif missing_tool >= 0:
		who.nag("tool", Tools.why_not(Tools.of(""), missing_tool))
	else:
		who.nag("plan_wait", "[blueprint_first_what_to_stand]")
	return {"swing": actions.IDLE_SWING}


## The ghost cells within reach of `who` the action button may build now (see build), in the
## order it builds them: {"ready": [cell], "to_dig": {cell: true} those to dig out first,
## "swap": {cell: true} blocks to replace, "missing": the first block the bag and the
## chests near (`stock`, stock_of) lack}.
func _pick_ready(actions, who, stock) -> Dictionary:
	var free: bool = actions.rules.free_build
	var held: String = who.held()
	var missing := ""
	var ready: Array[Vector3i] = []
	# The cells to dig out: those to cut, and the figure's cells in natural ground a block
	# cannot take the place of at once (see earthwork; soft ground it can, as a floor's).
	var to_dig := {}
	var swap := {}
	for c in near(who):
		var item: String = cells[c]
		if item == CUT:
			to_dig[c] = true
			ready.append(c)
			continue
		if _buried(actions, c, item):
			to_dig[c] = true
			ready.append(c)
			continue
		if not free and stock.count(item) == 0:
			missing = item if missing == "" else missing
			continue
		if _replaced(actions, c, item):
			# A block to replace is swapped for the new one in one work, in the order the
			# ghost is built (from the bottom), only with the new one in the bag.
			swap[c] = true
		ready.append(c)
	# What is to be dug out first, from the top; then the block in hand first, the lowest
	# level first; on a level one cell after another (the user's ask, 2026-11-26): the end
	# of a row first (the fewest ghost cells beside it on its level, so a row is not split
	# in two), the one nearest the cell built last, else nearest the builder.
	var last: Variant = _last_built.get(who.get_instance_id())
	var p: Vector3 = who.position / CELL
	var from: Vector3 = Vector3(last) if last is Vector3i and Vector3(last).distance_to(p) <= Tools.PLACE_REACH else p
	var beside := {}
	for c in ready:
		var n := 0
		for d: Vector3i in ROW_SIDES:
			var v: String = cells.get(c + d, CUT)
			if v != CUT and not is_mark(v):
				n += 1
		beside[c] = n
	ready.sort_custom(func(x: Vector3i, y: Vector3i) -> bool:
		if to_dig.has(x) != to_dig.has(y):
			return to_dig.has(x)
		if to_dig.has(x):
			return x.y > y.y
		if (cells[x] == held) != (cells[y] == held):
			return cells[x] == held
		if x.y != y.y:
			return x.y < y.y
		if beside[x] != beside[y]:
			return beside[x] < beside[y]
		var dx := Vector3(x).distance_squared_to(from)
		var dy := Vector3(y).distance_squared_to(from)
		if dx != dy:
			return dx < dy
		return x < y)
	return {"ready": ready, "to_dig": to_dig, "swap": swap, "missing": missing}


## Builds (or digs out) ghost cell `c` of `pick` (_pick_ready) for `who`, its block taken
## from `stock` (stock_of: the bag, then the chests near): the work done,
## {"swing"} when the hands are busy, {"tool": the material} when the bag has no tool to
## knock out the block it replaces, {} when it cannot be built yet.
func _build_cell(actions, who, c: Vector3i, pick: Dictionary, stock) -> Dictionary:
	var w = actions.world
	var free: bool = actions.rules.free_build
	var item: String = cells[c]
	if pick.to_dig.has(c):
		return _dig_out(actions, who, c, item != CUT)
	var block := Mat.index(Items.get_item(item).get("place", ""))
	var m: int = w.get_cell(c.x, c.y, c.z)
	var form := form_at(c)
	if block < 0 and is_fence(item):
		return _put_fence(actions, who, c, item, free, stock)
	if block < 0 or m == block:
		cells.erase(c)
		forms.erase(c)
		changed.emit([c], "")
		return {}
	# A road goes into natural loose ground open to the air, keeping its slope; anywhere else (a bridge's deck over
	# the water, a dip filled, under a wall built before it) it stands as any block does.
	if Mat.is_laid(block) and actions.can_lay(who, c, w.size_y):
		return _lay_road(actions, who, c, item, block, free, stock)
	var ground := _soft(m)
	var swapped: bool = pick.swap.has(c) and _replaced(actions, c, item)
	if not ground and not swapped and m != Mat.AIR and m != Mat.WATER:
		return {}
	if not ground and not swapped and not actions.can_put(who, c, w.size_y, true):
		return {}
	# The old block of one replaced is knocked out with the bag's best tool for it.
	var tool: Variant = best_tool(who, m) if swapped else null
	if swapped and tool == null:
		return {"tool": m}
	if not actions.territory_allows(who, c, "build"):
		return {}
	if not who.act("place", "build"):
		return {"swing": actions.IDLE_SWING}
	if not free:
		stock.remove(item, 1)
	if ground or swapped:
		var back: String = Mat.RECORDS[m].item if ground else Items.dug[m]
		# The ground taken out is dug, so it is given back even when building is free;
		# the block replaced goes into the bag as dug.
		if back != "":
			Inventory.give_or_lay(who, back, 1, 0, Inventory.NORMAL, "", true)
	var seconds := BUILD_SWING
	if swapped:
		seconds += actions.cell_swing(Tools.of(tool), c)
		if tool != "" and actions.rules.tool_wear \
				and who.inventory.wear_tool(tool, Items.get_item(tool).get("durability", 0)):
			who.say(Lang.line("[broke]", [Items.title(tool)]))
	var fresh: bool = actions.build_cell(c, block, form)
	cells.erase(c)
	forms.erase(c)
	_last_built[who.get_instance_id()] = c
	changed.emit([c], "")
	var done: Dictionary = actions.work(actions.skilled(who, "build", seconds, 1.0 if fresh else 0.0), "reach",
		(Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL, block)
	done.placed = 1
	return done


## Lays road `item` (its material `block`) from `stock` of `who` (stock_of; none when
## building is `free`) into ghost cell `c` of the ground, which takes one now (WorldActions.can_lay,
## lay_cell), where they may build. The
## work done, {} when it cannot go there yet, {"swing"} when the hands are busy.
func _lay_road(actions, who, c: Vector3i, item: String, block: int, free: bool, stock) -> Dictionary:
	if not actions.territory_allows(who, c, "build"):
		return {}
	if not who.act("place", "build"):
		return {"swing": actions.IDLE_SWING}
	if not free:
		stock.remove(item, 1)
	actions.lay_cell(c, block)
	cells.erase(c)
	forms.erase(c)
	_last_built[who.get_instance_id()] = c
	changed.emit([c], "")
	var done: Dictionary = actions.work(actions.skilled(who, "build", BUILD_SWING, 1.0), "reach",
		(Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL, block)
	done.placed = 1
	return done


## Sets fence `item` from `stock` of `who` (stock_of; none when building is `free`) down in ghost
## cell `c` (Placed.put, facing them) when it stands there: air on solid ground, nothing
## else there, clear of them, where they may build. The work done, {} when it cannot go
## there yet, {"swing"} when the hands are busy.
func _put_fence(actions, who, c: Vector3i, item: String, free: bool, stock) -> Dictionary:
	var w = actions.world
	var placed = who.get("placed")
	if placed == null or w.get_cell(c.x, c.y, c.z) != Mat.AIR or not w.is_solid(c.x, c.y - 1, c.z) \
			or w.blockers.has(c) or w.ladders.has(c) or who.overlaps_cell(c) or who.overlaps_cell(c + Vector3i.UP):
		return {}
	if not actions.territory_allows(who, c, "build"):
		return {}
	if not who.act("place", "build"):
		return {"swing": actions.IDLE_SWING}
	if not free:
		stock.remove(item, 1)
	var by: Variant = who.get("id")
	placed.put(item, c, {"by": by if by is int else 0, "turn": placed.turn_facing(who.facing_step())})
	w.note_edit(c.x, c.z)
	cells.erase(c)
	forms.erase(c)
	changed.emit([c], "")
	var done: Dictionary = actions.work(actions.skilled(who, "build", BUILD_SWING, 1.0), "reach",
		(Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL, -1)
	done.placed = 1
	return done


## Whether ghost block `item` at cell `c` stands in natural ground to be dug out before it
## is built (a figure's cell under its earthwork, see earthwork): ground no block takes the
## place of at once (not soft, _soft), not a tree's.
func _buried(actions, c: Vector3i, item: String) -> bool:
	if not Items.get_item(item).has("place"):
		return false
	var w = actions.world
	var m: int = w.get_cell(c.x, c.y, c.z)
	return not _soft(m) and m != Mat.index(Items.get_item(item).place) and _natural_ground(actions, c)


## Digs ghost cell `c` to be dug out (CUT) with the tool of the bag of `who` that digs
## it fastest; the work done, {} when it could not be dug (no tool for it, not allowed),
## {"swing"} when the hands are busy. With `keep` (a figure's block in the ground, _buried)
## its ghost stays, to be built once the cell is open.
func _dig_out(actions, who, c: Vector3i, keep := false) -> Dictionary:
	var w = actions.world
	var m: int = w.get_cell(c.x, c.y, c.z)
	if m == Mat.AIR or m == Mat.WATER or actions.tree_of(c) != null:
		if not keep:
			cells.erase(c)
			changed.emit([c], "")
		return {}
	if actions.water_holds(c):
		# Digging it would flood a hollow too big (WorldActions.water_holds, flood_cells): it stays.
		who.nag("water", "[water_would_flood_too_far]")
		if not keep:
			cells.erase(c)
			changed.emit([c], "")
		return {}
	var tool: Variant = best_tool(who, m)
	if tool == null:
		who.nag("tool", Tools.why_not(Tools.of(who.held()), m))
		return {}
	if not actions.territory_allows(who, c, "build"):
		return {}
	var swing: float = actions.cell_swing(Tools.of(tool), c)
	# A block players built (marked by the eraser) goes into the bag; the ground dug falls.
	var done: Dictionary = actions.dig(who, [c] as Array[Vector3i], swing, tool, not w.is_natural(c.x, c.y, c.z))
	if done.is_empty():
		return {"swing": actions.IDLE_SWING}
	if not keep:
		cells.erase(c)
		changed.emit([c], "")
	return done
