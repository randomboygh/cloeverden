extends "res://src/shared/game/plans/plans_farm.gd"
## The blueprint, part 6 (see plans.gd): the copy of a building (backlog 2з item 7, decision 219). The build
## mode's shape «copy» takes what stands in a box (capture: the blocks players built and the ghost blocks, with
## their forms, the fences, the things set down and the ghost things) as plain data off its lowest corner; the
## copy turns a quarter at a time (turned) and is laid into the blueprint as a ghost elsewhere (paste,
## Protocol.PLAN_COPY), built as any ghost is. A light is taken as a ghost light (how it hangs fifth in its entry);
## a grave, a collectible card, a fire but a hearth or what no one sets down (`prop`: a drum lying in the demo world) is not. The client takes
## and keeps the copy (its world's copy has what the server's has); the server trusts nothing of it but what read_copy lets
## through.
##
## A copy: {"blocks": [[offset, item, form], …], "things": [[item, offset of the north-west cell, turn,
## [offsets of its cells], (a light's hang, Placed.HANG_*)], …], "size": Vector3i (columns across x, levels, columns across z), "sunk": 1 when
## its lowest level lay in the ground (a floor in place of the top ground cell), else 0}.

## Most blocks a copy holds (a house of two storeys 10×10 with a roof is some 600), most columns across it and
## most levels up.
const COPY_BLOCKS := 1000
const COPY_SIDE := 48
const COPY_HIGH := 32
## Levels over the box's level a copy looks up to for a roof.
const COPY_UP := 24
## A side (0 north, 1 east, 2 south, 3 west) mirrored east for west (mirrored).
const MIRROR_SIDE: Array[int] = [0, 3, 2, 1]


## What stands in the box of columns from `a` to `b` (cells: the surface tapped), from the level under the lower
## of the two up COPY_UP levels: in `world` the cells players built (not the generator's ground, water, a tree;
## not a road in the ground nor soil a dip was filled with), over them the ghost blocks of blueprint `ghosts`
## (not the farm's marks, ground to dig, the earth's soil), the fences, things and ghost things of `placed` and
## `ghosts` whose cells all lie in the box (not a grave, a card, a fire but a hearth, what no one sets down). {} when nothing is there,
## {"big": true} when the box is wider than COPY_SIDE, what stands in it higher than COPY_HIGH or more than COPY_BLOCKS
## blocks: whatever is taken the server reads back (read_copy).
static func capture(world, placed, ghosts, a: Vector3i, b: Vector3i) -> Dictionary:
	var lo := Vector3i(mini(a.x, b.x), maxi(1, mini(a.y, b.y) - 1), mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x), mini(world.size_y - 1, maxi(a.y, b.y) + COPY_UP), maxi(a.z, b.z))
	if hi.x - lo.x >= COPY_SIDE or hi.z - lo.z >= COPY_SIDE:
		return {"big": true}
	var soil := Mat.index(Items.get_item(soil_item()).get("place", ""))
	var blocks := {}
	var things: Array = []
	var cells_of := {}
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.z, hi.z + 1):
			for y in range(lo.y, hi.y + 1):
				var c := Vector3i(x, y, z)
				var v: String = ghosts.cells.get(c, "") if ghosts != null else ""
				if v != "" and v != CUT and not is_mark(v) and not is_earth(v) and drawn_with(v) and not is_road(v):
					blocks[c] = [v, ghosts.form_at(c)]
					continue
				var m: int = world.get_cell(x, y, z)
				if m <= Mat.AIR or m == Mat.WATER or m == soil or Mat.is_laid(m) or world.is_natural(x, y, z) \
						or m >= Items.placed_by.size():
					continue
				var id: String = Items.placed_by[m]
				if id == "" or not drawn_with(id):
					continue
				blocks[c] = [id, world.form_at(x, y, z)]
				if blocks.size() > COPY_BLOCKS:
					return {"big": true}
	var inside := func(cs: Array) -> bool:
		for c: Vector3i in cs:
			if c.x < lo.x or c.x > hi.x or c.z < lo.z or c.z > hi.z or c.y < lo.y or c.y > hi.y:
				return false
		return not cs.is_empty()
	if placed != null:
		for e: Dictionary in placed.near(Vector2i(lo.x, lo.z), Vector2i(hi.x, hi.z)):
			if Placed.is_light(e) or Placed.is_grave(e) or Placed.is_lair(e) or Placed.is_wreck(e) or Placed.is_card(e) or Placed.is_pit(e) or Placed.is_tile(e) or Placed.is_fire(e) and not Placed.is_hearth(e) \
					or Items.get_item(e.item).get("prop", "none") == "none":
				continue
			# A door standing open is solid nowhere: it is taken by the cells it fills shut.
			var mine: Array = placed.cells_of(e.merged({"open": false}, true) if e.get("open", false) else e)
			if is_fence(e.item):
				if inside.call([e.cell]) and not blocks.has(e.cell):
					blocks[e.cell] = [e.item, 0]
				continue
			if inside.call(mine) and not cells_of.has(e.key):
				cells_of[e.key] = true
				# (A large statue is copied as the block it is cut of: Statues.)
				things.append([Placed.taken_down_as(e.item) if Placed.is_carved(e) else e.item, e.cell, int(e.get("turn", 0)), mine])
		# The lights, as ghost lights hung as they hang.
		for e: Dictionary in placed.lights:
			if inside.call([e.cell]) and not Placed.is_fire(e) and not cells_of.has(e.cell):
				cells_of[e.cell] = true
				things.append([e.item, e.cell, int(e.get("turn", 0)), [e.cell], Placed.hang_of(e)])
	if ghosts != null:
		for t: Dictionary in ghosts.things:
			if inside.call(t.cells) and not cells_of.has(t.key):
				cells_of[t.key] = true
				things.append([t.item, t.cell, int(t.turn), t.cells, int(t.get("hang", 0))])
	if blocks.size() > COPY_BLOCKS or things.size() > MAX_THINGS:
		return {"big": true}
	if blocks.is_empty() and things.is_empty():
		return {}
	# Off the lowest corner of what was found.
	var low := Vector3i(hi.x, hi.y, hi.z)
	var top := Vector3i(lo.x, lo.y, lo.z)
	for c: Vector3i in blocks:
		low = low.min(c)
		top = top.max(c)
	for t: Array in things:
		for c: Vector3i in t[3]:
			low = low.min(c)
			top = top.max(c)
	if top.y - low.y >= COPY_HIGH:
		return {"big": true}
	var out := {"blocks": [], "things": [], "size": top - low + Vector3i.ONE, "sunk": 0}
	var keys := blocks.keys()
	keys.sort()
	for c: Vector3i in keys:
		out.blocks.append([c - low, blocks[c][0], blocks[c][1]])
	for t: Array in things:
		var offs: Array = []
		for c: Vector3i in t[3]:
			offs.append(c - low)
		out.things.append([t[0], t[1] - low, t[2], offs] + ([t[4]] if t.size() > 4 else []))
	out.sunk = 1 if _sunk(world, blocks, low.y) else 0
	return out


## Whether the lowest level `y` of the blocks `blocks` (cell → …) lay in the ground: most of the cells along its
## edge have the generator's ground beside them on the same level (those inside a floor have none, however big it is).
static func _sunk(world, blocks: Dictionary, y: int) -> bool:
	var edge := 0
	var in_ground := 0
	for c: Vector3i in blocks:
		if c.y != y:
			continue
		var beside: Array = WorldData.SIDES.map(func(s: Vector2i) -> Vector3i: return Vector3i(c.x + s.x, y, c.z + s.y)) \
			.filter(func(n: Vector3i) -> bool: return not blocks.has(n))
		edge += int(not beside.is_empty())
		in_ground += int(beside.any(func(n: Vector3i) -> bool:
			return world.is_natural(n.x, n.y, n.z) and world.is_solid(n.x, n.y, n.z)))
	return in_ground * 2 > edge


## Copy `copy` (capture) turned `turns` quarters clockwise seen from above, still off its lowest corner: the
## blocks' forms turned with it (the side a slope rises toward, a hip's two sides), each thing turned and set
## by the north-west cell of its turned cells in `placed` (Placed.cells_of a probe).
static func turned(copy: Dictionary, turns: int, placed) -> Dictionary:
	turns = posmod(turns, 4)
	if turns == 0 or not copy.has("blocks"):
		return copy
	var size: Vector3i = copy.size
	var out := {"blocks": [], "things": [], "size": Vector3i(size.z, size.y, size.x) if turns % 2 == 1 else size,
		"sunk": copy.get("sunk", 0)}
	for e: Array in copy.blocks:
		var f: int = e[2]
		if WorldData.form_kind(f) != WorldData.FORM_CUBE:
			f = (f & ~12) | (((f >> 2 & 3) + turns) % 4) << 2
		out.blocks.append([turn_offset(e[0], size, turns), e[1], f])
	if copy.has("down"):
		out.down = copy.down.map(func(e: Array) -> Array: return [turn_offset(e[0], size, turns), e[1], e[2]])
	for t: Array in copy.things:
		var offs: Array = []
		var low := Vector3i(COPY_SIDE * 4, COPY_HIGH * 4, COPY_SIDE * 4)
		for o: Vector3i in t[3]:
			var n := turn_offset(o, size, turns)
			offs.append(n)
			low = low.min(n)
		var turn := (int(t[2]) + turns) % 4
		# The north-west cell is where the thing's own cells turned so begin (its offsets off it); a light hung on a
		# wall hangs on the wall turned.
		var hang: int = t[4] if t.size() > 4 else 0
		if hang >= 1 and hang <= 4:
			hang = (hang - 1 + turns) % 4 + 1
		out.things.append([t[0], low - _probe_low(placed, t[0], turn), turn, offs, hang])
	return out


## Copy `copy` (capture) mirrored east for west (x across), still off its lowest corner: a block's form faces the
## side mirrored (a hip's two sides swap, so its side is the mirror of the next one), a thing is set at its cells
## mirrored, turned east for west (its model is not mirrored: a chair faces the other way, as a mirror shows it; one
## whose own cells are not the same from both sides, a coop with its ladder at one end, stands in its own).
static func mirrored(copy: Dictionary, placed) -> Dictionary:
	if not copy.has("blocks"):
		return copy
	var size: Vector3i = copy.size
	var out := {"blocks": [], "things": [], "size": size, "sunk": copy.get("sunk", 0)}
	for e: Array in copy.blocks:
		var f: int = e[2]
		var kind := WorldData.form_kind(f)
		if kind != WorldData.FORM_CUBE:
			var side := f >> 2 & 3
			side = MIRROR_SIDE[(side + 1) % 4] if kind == WorldData.FORM_HIP else MIRROR_SIDE[side]
			f = (f & ~12) | side << 2
		var o: Vector3i = e[0]
		out.blocks.append([Vector3i(size.x - 1 - o.x, o.y, o.z), e[1], f])
	if copy.has("down"):
		out.down = copy.down.map(func(e: Array) -> Array: return [Vector3i(size.x - 1 - e[0].x, e[0].y, e[0].z), e[1], e[2]])
	for t: Array in copy.things:
		var offs: Array = []
		var low := Vector3i(COPY_SIDE * 4, COPY_HIGH * 4, COPY_SIDE * 4)
		for o: Vector3i in t[3]:
			var n := Vector3i(size.x - 1 - o.x, o.y, o.z)
			offs.append(n)
			low = low.min(n)
		var turn: int = MIRROR_SIDE[int(t[2]) % 4]
		var hang: int = t[4] if t.size() > 4 else 0
		if hang >= 1 and hang <= 4:
			hang = MIRROR_SIDE[hang - 1] + 1
		var at: Vector3i = low - _probe_low(placed, t[0], turn)
		if placed != null and offs.size() > 1 and not is_fence(t[0]) and not Placed.is_light_item(t[0]):
			var own: Array = placed.cells_of({"item": t[0], "cell": at, "turn": turn})
			if own.any(func(c: Vector3i) -> bool: return not c in offs):
				offs = own
		out.things.append([t[0], at, turn, offs, hang])
	return out


## The lowest corner of the cells of thing `item` turned `turn` set at the origin (Placed.cells_of a probe): its
## north-west cell is that much under the lowest corner of its cells.
static func _probe_low(placed, item: String, turn: int) -> Vector3i:
	if Placed.is_light_item(item):
		return Vector3i.ZERO
	var probe: Array = placed.cells_of({"item": item, "cell": Vector3i.ZERO, "turn": turn}) if placed != null else []
	if probe.is_empty():
		return Vector3i.ZERO
	var low: Vector3i = probe[0]
	for o: Vector3i in probe:
		low = low.min(o)
	return low


## Offset `o` of a copy `size` across turned `turns` quarters clockwise seen from above (north -z to east +x),
## off the turned copy's lowest corner.
static func turn_offset(o: Vector3i, size: Vector3i, turns: int) -> Vector3i:
	var x := o.x
	var z := o.z
	var w := size.x
	var d := size.z
	for i in posmod(turns, 4):
		var nx := d - 1 - z
		z = x
		x = nx
		var s := w
		w = d
		d = s
	return Vector3i(x, o.y, z)


## Copy `copy` as plain data (the player's save, JSON): {"blocks": [[x, y, z, item, form], …], "things": [[item,
## x, y, z, turn, [x, y, z, …], (a light's hang)], …], "size": [x, y, z], "sunk"}; {} for none.
static func copy_to_plain(copy: Dictionary) -> Dictionary:
	if not copy.has("blocks"):
		return {}
	var blocks: Array = []
	for e: Array in copy.blocks:
		blocks.append([e[0].x, e[0].y, e[0].z, e[1], e[2]])
	var things: Array = []
	for t: Array in copy.things:
		var offs: Array = []
		for o: Vector3i in t[3]:
			offs.append_array([o.x, o.y, o.z])
		things.append([t[0], t[1].x, t[1].y, t[1].z, t[2], offs] + ([t[4]] if t.size() > 4 and int(t[4]) != 0 else []))
	var size: Vector3i = copy.size
	return {"blocks": blocks, "things": things, "size": [size.x, size.y, size.z], "sunk": int(copy.sunk)}


## The copy kept as plain data `d` (copy_to_plain), the items no longer known left out; {} for none or a broken one.
static func copy_from_plain(d: Variant) -> Dictionary:
	if not d is Dictionary or not d.get("blocks") is Array or not d.get("things") is Array or not d.get("size") is Array \
			or d.size.size() != 3:
		return {}
	var out := {"blocks": [], "things": [], "size": Vector3i(int(d.size[0]), int(d.size[1]), int(d.size[2])),
		"sunk": 1 if int(d.get("sunk", 0)) == 1 else 0}
	for e in d.blocks:
		if e is Array and e.size() == 5 and e[3] is String and Items.has(e[3]):
			out.blocks.append([Vector3i(int(e[0]), int(e[1]), int(e[2])), e[3], int(e[4])])
	for t in d.things:
		if not t is Array or t.size() < 6 or t.size() > 7 or not t[0] is String or not Items.has(t[0]) or not t[5] is Array:
			continue
		var offs: Array = []
		for k in t[5].size() / 3:
			offs.append(Vector3i(int(t[5][3 * k]), int(t[5][3 * k + 1]), int(t[5][3 * k + 2])))
		out.things.append([t[0], Vector3i(int(t[1]), int(t[2]), int(t[3])), int(t[4]), offs, int(t[6]) if t.size() > 6 else 0])
	if out.blocks.is_empty() and out.things.is_empty():
		return {}
	return out


## Copy `copy` as the args of Protocol.PLAN_COPY after the cell it goes to: [items (PackedStringArray), the blocks
## as five numbers each (offset x, y, z, the item's index, form; PackedInt32Array), the things as
## [item, offset of the north-west cell, turn, hang (a light's, else 0)] each].
static func pack(copy: Dictionary) -> Array:
	var items := PackedStringArray()
	var nums := PackedInt32Array()
	for e: Array in copy.blocks:
		var i := items.find(e[1])
		if i < 0:
			i = items.size()
			items.append(e[1])
		var o: Vector3i = e[0]
		nums.append_array([o.x, o.y, o.z, i, e[2]])
	var things: Array = []
	for t: Array in copy.things:
		things.append([t[0], t[1], t[2], int(t[4]) if t.size() > 4 else 0])
	return [items, nums, things]


## The copy in args `items`, `nums`, `things` of Protocol.PLAN_COPY (pack) as {"blocks": offset → [item, form],
## "things": [[item, offset, turn, hang]]}, every item one the blueprint takes (drawn_with, not a road; a thing set
## down or a light hung as it may hang), offsets within COPY_SIDE × COPY_HIGH, forms a world's (WorldData.forms), at most COPY_BLOCKS blocks and
## MAX_THINGS things; {} when anything does not fit. A thing lies where its own cells begin (_probe_low in `placed`), not
## at its north-west cell: one wider than deep (a double window, a bench) fills the east or the south side of its
## square in two of its turns, so set at the west or the north edge of the copy its north-west cell is outside it.
static func read_copy(items: PackedStringArray, nums: PackedInt32Array, things: Array, placed) -> Dictionary:
	if items.size() > COPY_BLOCKS or nums.size() % 5 != 0 or nums.size() / 5 > COPY_BLOCKS \
			or things.size() > MAX_THINGS or nums.is_empty() and things.is_empty():
		return {}
	for id: String in items:
		if not Items.has(id) or not drawn_with(id) or is_road(id):
			return {}
	var out := {"blocks": {}, "things": []}
	for k in nums.size() / 5:
		var o := Vector3i(nums[5 * k], nums[5 * k + 1], nums[5 * k + 2])
		var i := nums[5 * k + 3]
		var f := nums[5 * k + 4]
		if not _offset_fits(o) or i < 0 or i >= items.size() or f < 0 or f & ~(15 | WorldData.FORM_NOTCH) != 0 \
				or f != 0 and is_fence(items[i]):
			return {}
		out.blocks[o] = [items[i], f]
	for t in things:
		if not t is Array or t.size() < 3 or t.size() > 4 or not t[0] is String or not t[1] is Vector3i or not t[2] is int \
				or t.size() == 4 and not t[3] is int:
			return {}
		var hang: int = t[3] if t.size() == 4 else 0
		var light := Items.has(t[0]) and Placed.is_light_item(t[0])
		if not Items.has(t[0]) or Items.get_item(t[0]).get("prop", "none") == "none" and not light or is_fence(t[0]) \
				or t[2] < 0 or t[2] > 3 or not _offset_fits(t[1] + _probe_low(placed, t[0], t[2])) \
				or hang < 0 or hang > Placed.HANG_CEILING or hang != 0 and (not light or not Placed.hangs_on(t[0], hang)):
			return {}
		out.things.append([t[0], t[1], t[2], hang])
	return out


static func _offset_fits(o: Vector3i) -> bool:
	return o.x >= 0 and o.x < COPY_SIDE and o.z >= 0 and o.z < COPY_SIDE and o.y >= 0 and o.y < COPY_HIGH


## Lays copy `copy` (read_copy) into the blueprint with its lowest corner at cell `at` for `who`
## (Protocol.PLAN_COPY): each block as a ghost of its item and form where one could go (fits; its `sunk` lowest
## levels in place of soft ground, as a floor: one, true, of a copy taken of a house with its floor in the ground),
## where `who` may build and not built of it already; with
## `level` the ground under it levelled as under a room (_level_copy); then each thing as a
## ghost thing where its cells are clear (an opening may take ghost blocks into its wall). Nothing outside
## PLAN_REACH, past MAX_CELLS or MAX_THINGS. How many cells and things it laid.
func paste(actions, who, at: Vector3i, copy: Dictionary, level := false, sunk := 0) -> int:
	var placed = who.get("placed")
	var size := Vector3i.ZERO
	for o: Vector3i in copy.blocks:
		size = size.max(o + Vector3i.ONE)
	var filled: Array[Vector3i] = []
	for t: Array in copy.things:
		for o: Vector3i in _cells_filled(placed, t[0], t[1], t[2]):
			size = size.max(o + Vector3i.ONE)
			filled.append(at + o)
	if not within_reach(who, at) or not within_reach(who, at + size - Vector3i.ONE):
		who.nag("plan_far", "[the_copy_is_too_far]")
		return 0
	var all: Array[Vector3i] = []
	var item_of := {}
	var form_of := {}
	for o: Vector3i in copy.blocks:
		var c: Vector3i = at + o
		all.append(c)
		item_of[c] = copy.blocks[o][0]
		form_of[c] = copy.blocks[o][1]
	var work := {}
	if level and actions != null:
		work = _level_copy(actions, who, at, size, all, filled, sunk)
	var dig: Dictionary = work.get("dig", {})
	var fit: Array[Vector3i] = []
	var blocked := 0
	for c: Vector3i in all:
		if cells.has(c):
			continue
		var item: String = item_of[c]
		var block := Mat.index(Items.get_item(item).get("place", ""))
		if block >= 0 and actions != null and actions.world.get_cell(c.x, c.y, c.z) == block \
				and actions.world.form_at(c.x, c.y, c.z) == form_of[c]:
			continue
		if not dig.has(c) and not fits(actions, c, block, c.y < at.y + sunk) \
				or actions != null and not actions.territory_allows(who, c, "build"):
			blocked += 1
			continue
		fit.append(c)
	var room := MAX_CELLS - cells.size()
	var cut: Array = work.get("cut", [])
	var fill: Array = work.get("fill", []).filter(func(c: Vector3i) -> bool: return not item_of.has(c))
	if fit.size() + cut.size() + fill.size() > room:
		who.nag("plan_full", "[too_many_blueprints]")
		return 0
	var by_item := {}
	for c: Vector3i in fit:
		cells[c] = item_of[c]
		if form_of[c] != 0:
			forms[c] = form_of[c]
		else:
			forms.erase(c)
		if not by_item.has(item_of[c]):
			by_item[item_of[c]] = []
		by_item[item_of[c]].append(c)
	for item: String in by_item:
		changed.emit(by_item[item], item)
	var soil := soil_item()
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
	var count := fit.size() + cut.size() + fill.size()
	if placed != null:
		for t: Array in copy.things:
			if things.size() >= MAX_THINGS:
				who.nag("plan_full", "[too_many_blueprints]")
				break
			if not _set_copied(actions, who, placed, t[0], at + t[1], t[2], int(t[3]) if t.size() > 3 else 0).is_empty():
				count += 1
			else:
				blocked += 1
	if blocked > 0:
		who.nag("plan_copy", "[part_of_the_copy_does_not_fit]")
	return count


## The cells the blocks of copy `copy` cannot go on for `who` laid with its lowest corner at `at`, as paste finds them
## without its earthwork: no room there (fits; the same block there already is no bar), someone's land, past PLAN_REACH.
## The build mode asks at every cell the finger goes to, and a big copy has a thousand blocks: the land and the reach
## are asked of the whole of it first, and the cells in the open air (any block fits there) told by their columns' masks.
func unfit(actions, who, at: Vector3i, copy: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var world: WorldData = actions.world
	var size: Vector3i = copy.size
	var end := at + size - Vector3i.ONE
	var claimed: bool = actions.territory != null and actions.territory.any_claimed(at, end)
	var p: Vector3 = who.position / CELL
	var far := Vector2(maxf(absf(at.x - p.x), absf(end.x + 1 - p.x)), maxf(absf(at.z - p.z), absf(end.z + 1 - p.z)))
	var near := far.length() <= PLAN_REACH
	var air := PackedInt64Array()
	air.resize(size.x * size.z)
	for z in size.z:
		for x in size.x:
			var chunk := world.chunk_at(at.x + x, at.z + z)
			if chunk != null:
				air[z * size.x + x] = chunk.air[WorldData.col_of(at.x + x, at.z + z)] & ~1
	var blockers := world.blockers
	var ladders := world.ladders
	var high := world.size_y
	# Its `sunk` lowest levels take the place of soft ground.
	var ground := at.y + int(copy.get("sunk", 0))
	var block_of := {}
	for e: Array in copy.blocks:
		var o: Vector3i = e[0]
		var c := at + o
		var ok: bool = c.y >= 0 and c.y < high and air[o.z * size.x + o.x] >> c.y & 1 \
			and not _thing_cells.has(c) and not blockers.has(c) and not ladders.has(c)
		if not ok:
			var block: int = block_of.get(e[1], -2)
			if block == -2:
				block = Mat.index(Items.get_item(e[1]).get("place", ""))
				block_of[e[1]] = block
			if world.get_cell(c.x, c.y, c.z) == block:
				continue
			ok = fits(actions, c, block, c.y < ground)
		if not ok or claimed and not actions.territory_allows(who, c, "build") \
				or not near and Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() > PLAN_REACH:
			out.append(c)
	return out


## The earthwork (see it) under a copy of `size` laid with its lowest corner at `at`, its blocks' cells `all`, those its
## things fill `filled` (paste): as under a box over its rectangle, but only under its own cells does it go into the
## ground (its `sunk` lowest levels): a column with none of them there (the lawn under the eaves, round the legs of a
## tower) is levelled at the ground's top. A bump reaching through the copy's top goes whole when it is at most FLAT_UP
## levels over the ground (a street, a fence: low ones would be left under a crust of earth); a higher hill stays over
## it. {} over MAX_FLAT columns.
func _level_copy(actions, who, at: Vector3i, size: Vector3i, all: Array[Vector3i], filled: Array[Vector3i], sunk: int) -> Dictionary:
	if size.x * size.z > MAX_FLAT:
		return {}
	var ground := at.y + sunk
	var cols := {}
	for x in size.x:
		for z in size.z:
			cols[Vector2i(at.x + x, at.z + z)] = ground
	var mine := {}
	for c in all:
		mine[c] = true
	for c: Vector3i in all + filled:
		var col := Vector2i(c.x, c.z)
		cols[col] = mini(cols[col], c.y)
	var tops := {}
	var top := maxi(at.y + size.y, ground) - 1
	for col: Vector2i in cols:
		var bump := top
		while bump < ground + FLAT_UP and _natural_ground(actions, Vector3i(col.x, bump, col.y)):
			bump += 1
		tops[col] = maxi(top, bump - 1) if bump < ground + FLAT_UP else top
	return _level_columns(actions, who, cols, tops, mine)


## The cells a thing `item` of a copy at north-west cell `spot` turned `turn` fills: a light its one cell.
static func _cells_filled(placed, item: String, spot: Vector3i, turn: int) -> Array:
	return [spot] if placed == null or Placed.is_light_item(item) else placed.volume_of(item, spot, turn)


## Sets ghost thing `item` copied at north-west cell `spot` turned `turn` where its cells are clear: open in
## the world (air, water) or to be dug out (CUT: a room in the ground), no thing or light set down there, no other
## ghost thing, no ghost block but where an
## opening goes (it takes them into its wall). The thing, {} when it was not set.
func _set_copied(actions, who, placed, item: String, spot: Vector3i, turn: int, hang := 0) -> Dictionary:
	var opening := Placed.is_opening(item)
	for c: Vector3i in _cells_filled(placed, item, spot, turn):
		var dug: bool = cells.get(c, "") == CUT
		if _thing_cells.has(c) or block_at(c) and not opening or cells.has(c) and not block_at(c) and not dug:
			return {}
		if actions != null:
			var m: int = actions.world.get_cell(c.x, c.y, c.z)
			if not dug and m != Mat.AIR and m != Mat.WATER or not placed.at(c).is_empty() or not placed.light_at(c).is_empty():
				return {}
	return _set_thing(actions, who, placed, item, spot, turn, hang)
