extends "res://src/shared/game/hands/actions_leister.gd"
## Fish ponds (backlog 2г item 18, decision 213; the user's picks 2026-12-17): a pit dug in the ground is filled
## with water a full bucket at a time (an item with `fills_ponds`): the action button pours it into the pit in front,
## and a level of the pit turns to water at once when as many buckets are poured into it as it has cells (water has
## no physics, so a level fills whole and never stands as a wall beside air). A fish caught a little while ago (a
## creature's `catch` item, alive for ALIVE_DAYS of its spoiling, not a trophy) held in the hand is let out into the
## water in front by the action button: it swims
## there as the player's own (`Animal.owner`, staying where it was let out, saved with the tame ones) and bites at
## any hour (Fishing.hours_chance); a net scoops it out again (net_swing). A fish of the sea goes only into the sea,
## a river's or a lake's only into fresh water; a dug pond's water is fresh. In spring and summer a pair of one kind
## in one pond has a young one every POND_BREED_DAYS, no more than one fish for POND_ROOM cells of its water; in
## water that froze less than two cells deep the pond's fish die (step_ponds).


## The most cells one level of a pit may have to be filled with water, and how far under the feet its bottom is
## looked for.
const POND_MOST := 64
const POND_DEEP := 4
## The water cells (of a pond's surface) each fish of it wants: no young past one fish for this many.
const POND_ROOM := 4.0
## The most surface cells of the water counted for the room (a lake counts as this big).
const POND_COUNT := 256
## Game days between two young of one fish, and the seasons (Clock.season) they come in.
const POND_BREED_DAYS := 3.0
const POND_SEASONS := [0, 1]
## How long a caught fish stays alive in the bag, in game days of its spoiling (Inventory.spoil: slower in the cold
## and under a roof): a quarter of a day (a minute of play) to carry it to a pond (the user's pick 2Б).
const ALIVE_DAYS := 0.25
## Seconds of play between two looks at the ponds' fish.
const POND_EVERY := 5.0
## Water under the ice shallower than this many cells: the fish of a pond die there.
const POND_WINTER_DEEP := 2
## How far before the feet (cells) a bucket's water reaches a hot stone fallen from the sky (hot_ahead).
const DOUSE_REACH := 3
## The buckets poured so far into each level of a pit not full yet, by its least cell (not saved: a level
## half poured when the server stops starts again).
var _poured := {}
var _pond_wait := 0.0
## When each fish of a pond last had a young one (or was let out), by Animal.id.
var _spawned := {}


## What the action button does with a pond for `who`: "pour" (a full vessel into a pit in front, or over a hot stone
## fallen from the sky), "release" (a live fish in the hand into the water in front), "" for nothing.
func pond_kind(who) -> String:
	var held: String = who.held()
	if held == "":
		return ""
	if Items.get_item(held).get("fills_ponds", false):
		return "pour" if not hot_ahead(who).is_empty() or not pit_cells(who).is_empty() else ""
	if fish_kind(held) != "" and live_slot(who.inventory, held) >= 0 and release_water(who).is_finite():
		return "release"
	return ""


## The action button's work with a pond (see pond_kind): the swing done, {} for none.
func pond_work(who) -> Dictionary:
	match pond_kind(who):
		"pour":
			return pour(who)
		"release":
			return release_fish(who)
	return {}


# --- Filling a pit ----------------------------------------------------------------------


## The cells of the level of the pit in front of `who` that a bucket poured there fills: the lowest open cells of
## the pit's column in front and every air cell joined to it on that level, each on solid ground or water, the
## level closed all round by solid ground or water; empty when there is no such pit, it is too big, it leaks or
## something stands in it.
func pit_cells(who) -> Array[Vector3i]:
	var none: Array[Vector3i] = []
	var feet: Vector3i = who.feet()
	var step: Vector2i = who.facing_step()
	if step == Vector2i.ZERO:
		return none
	var x := feet.x + step.x
	var z := feet.z + step.y
	var y := feet.y - 1
	if world.get_cell(x, y, z) != Mat.AIR:
		return none
	while y - 1 >= 0 and y > feet.y - POND_DEEP and world.get_cell(x, y - 1, z) == Mat.AIR:
		y -= 1
	if world.get_cell(x, y - 1, z) == Mat.AIR:
		return none
	var out: Array[Vector3i] = []
	var seen := {Vector3i(x, y, z): true}
	var todo: Array[Vector3i] = [Vector3i(x, y, z)]
	while not todo.is_empty():
		var c: Vector3i = todo.pop_back()
		if not _pit_cell(who, c):
			return none
		out.append(c)
		if out.size() > POND_MOST:
			return none
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			var n: Vector3i = c + d
			if seen.has(n):
				continue
			var m: int = world.get_cell(n.x, n.y, n.z)
			if m == Mat.AIR:
				seen[n] = true
				todo.append(n)
			elif m != Mat.WATER and not world.is_solid(n.x, n.y, n.z):
				return none
	return out


## Whether air cell `c` of a pit takes water: on solid ground or water, nothing standing in it, `who` not in it.
func _pit_cell(who, c: Vector3i) -> bool:
	if not world.in_bounds(c.x, c.y, c.z) or world.get_cell(c.x, c.y - 1, c.z) == Mat.AIR:
		return false
	return not who.overlaps_cell(c) and world.blocker_top(c.x, c.y, c.z) <= 0.0 and world.blocker_top(c.x, c.y - 1, c.z) <= 0.0 \
		and not world.bushes.has(c) and not world.ladders.has(c)


## The hot stone fallen from the sky (Meteorites) that water poured forward reaches: all its cells, joined, empty for none.
func hot_ahead(who) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var hot: int = Mat.BY_ROLE.get("meteorite_hot", -1)
	var step: Vector2i = who.facing_step()
	if hot < 0 or not Mat.BY_ROLE.has("meteorite") or step == Vector2i.ZERO:
		return out
	var feet: Vector3i = who.feet()
	var todo: Array[Vector3i] = []
	for far in range(1, DOUSE_REACH + 1):
		for side: int in [0, -1, 1]:
			for up: int in [0, 1, -1]:
				var c := feet + Vector3i(step.x * far - step.y * side, up, step.y * far + step.x * side)
				if todo.is_empty() and world.get_cell(c.x, c.y, c.z) == hot:
					todo.append(c)
	var seen := {}
	while not todo.is_empty() and out.size() < POND_MOST:
		var c: Vector3i = todo.pop_back()
		if seen.has(c) or world.get_cell(c.x, c.y, c.z) != hot:
			continue
		seen[c] = true
		out.append(c)
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.UP, Vector3i.DOWN]:
			todo.append(c + d)
	return out


## Pours the full vessel in the hand of `who` over the hot stone in front (see hot_ahead), which is cold at once, or into the
## pit there (see pit_cells): it becomes its `empties_to`, and the level fills with water once as many are poured as it has
## cells. The swing done.
func pour(who) -> Dictionary:
	var held: String = who.held()
	var hot := hot_ahead(who)
	var cells := hot if not hot.is_empty() else pit_cells(who)
	if cells.is_empty():
		who.nag("pond", "[dig_a_pit_to_pour_water]")
		return {"swing": IDLE_SWING}
	var slot := -1
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s != null and s[0] == held and Inventory.water_left(s) >= Items.holds(held):
			slot = i
			break
	if slot < 0:
		who.nag("pond", "[fill_the_bucket_up_first]")
		return {"swing": IDLE_SWING}
	if _allowed(who, cells, "build").size() < cells.size() or not who.act("swing"):
		return {"swing": IDLE_SWING}
	who.inventory.use_slot(slot, 1)
	var empty: String = Items.get_item(held).get("empties_to", "")
	if empty != "" and not who.inventory.endless:
		who.give(empty, 1)
	var key: Vector3i = cells[0]
	for c in cells:
		if c.x < key.x or c.x == key.x and c.z < key.z:
			key = c
	var poured: int = _poured.get(key, 0) + 1
	var mid := Vector3.ZERO
	for c in cells:
		mid += Vector3(c) + Vector3(0.5, 0.5, 0.5)
	mid = mid / cells.size() * CELL
	if not hot.is_empty():
		lay_natural(hot, Mat.BY_ROLE.meteorite)
		who.say("[the_stone_hisses_and_goes_dark]")
		return _work(DRINK_SWING, "", mid, Mat.WATER)
	if poured < cells.size():
		_poured[key] = poured
		who.say(Lang.line("[the_pit_is_filling_n]", [poured, cells.size()]))
		return _work(DRINK_SWING, "", mid, Mat.WATER)
	_poured.erase(key)
	for c in cells:
		world.set_cell(c.x, c.y, c.z, Mat.WATER)
		_changed(c)
	who.say("[the_pond_fills_with_water]")
	return _work(DRINK_SWING, "", mid, Mat.WATER)


## Whether the water cell at x, y, z was poured by a player (a pond: always fresh), not left by the generator.
func made_water(x: int, y: int, z: int) -> bool:
	return world.get_cell(x, y, z) == Mat.WATER and not world.is_natural(x, y, z) and not world.sea(x, y, z)


# --- Fish in a pond ---------------------------------------------------------------------


## The kind of fish item `id` is caught off (a swimming creature's `catch`), "" for none.
static func fish_kind(id: String) -> String:
	if id == "":
		return ""
	for kind: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if spec.get("swims", false) and spec.get("catch", "") == id:
			return kind
	return ""


## Whether fish `kind` lives in the sea: one of its biomes lies on the sea.
static func sea_fish(kind: String) -> bool:
	for b in AiRules.SPECIES[kind].get("biomes", []):
		var i := Biomes.IDS.find(b)
		if i >= 0 and Biomes.RECORDS[i].get("where", "") == "sea":
			return true
	return false


## The open water in front of `who` a fish is let out into, INF for none.
func release_water(who) -> Vector3:
	var dir := Vector2(who.facing_step())
	if dir == Vector2.ZERO:
		return Vector3.INF
	return water_ahead(who.position, dir.normalized(), DRINK_REACH, true)


## Lets the fish in the hand of `who` out into the water in front: it swims there as theirs. A trophy is not let
## out, nor a sea fish into fresh water or the other way round. The swing done, {} for nothing done.
func release_fish(who) -> Dictionary:
	var held: String = who.held()
	var kind := fish_kind(held)
	var water := release_water(who)
	if kind == "" or not water.is_finite() or wildlife == null or who.is_dead():
		return {}
	var c := Vector3i(floori(water.x / CELL), floori(water.y / CELL) - 1, floori(water.z / CELL))
	var fresh := made_water(c.x, c.y, c.z) or fresh_water(water)
	if sea_fish(kind) == fresh:
		who.nag("pond", "[this_fish_lives_in_the_sea]" if fresh else "[this_fish_lives_in_fresh_water]")
		return {"swing": IDLE_SWING}
	if not _take_plain(who, held):
		who.nag("pond", "[the_fish_is_no_longer_alive]")
		return {"swing": IDLE_SWING}
	var a = wildlife.release(kind, water, owner_id(who))
	a.stay = a.pos
	a.target = a.pos
	if clock != null:
		_spawned[a.id] = clock.now()
	who.say(Lang.line("[swims_in_the_water_now]", [AiRules.SPECIES[kind].title]))
	return _work(DRINK_SWING, "", water, Mat.WATER)


## The slot of a live fish `id` in bag `inv` (see ALIVE_DAYS), not a trophy, the last first; -1 for none.
static func live_slot(inv, id: String) -> int:
	var lasts := Items.spoils(id)
	for i in range(inv.slots.size() - 1, -1, -1):
		var s = inv.slots[i]
		if s == null or s[0] != id or Inventory.held(s) != null or Inventory.is_trophy(s):
			continue
		var age: int = s[2] if s.size() > 2 else 0
		if lasts <= 0.0 or age < Inventory.ROTTEN * ALIVE_DAYS / lasts:
			return i
	return -1


## Takes one live fish `id` (live_slot) out of the bag of `who`; false if there is none.
static func _take_plain(who, id: String) -> bool:
	var i := live_slot(who.inventory, id)
	if i < 0:
		return false
	who.inventory.use_slot(i, 1)
	return true


## Whether animal `a` is a fish of a pond: a swimmer some player let out (it has an owner).
static func pond_fish(a) -> bool:
	return a.owner >= 0 and not a.gone and FishingScript.catch_of(a) != ""


## The fish of a pond in front of `who` along `way` that a net scoops out, the nearest; null for none.
func scooped(who, way: Vector2):
	if wildlife == null:
		return null
	var mid: Vector3 = who.position
	var best = null
	var best_d := INF
	for a in wildlife.animals:
		if not pond_fish(a):
			continue
		var d := Vector2(a.pos.x - mid.x, a.pos.z - mid.z)
		if d.length() > NET_REACH + a.radius or absf(a.pos.y - mid.y) > NET_HIGH * 1.5:
			continue
		if d.length() > 0.2 and d.normalized().dot(way) < NET_CONE:
			continue
		if d.length() < best_d:
			best_d = d.length()
			best = a
	return best


## The fish of the ponds over `seconds` of play, looked at every POND_EVERY: those in water frozen shallower than
## POND_WINTER_DEEP die; in spring and summer a pair of one kind and owner in one pond has a young one when the
## pond has room (POND_ROOM).
func step_ponds(seconds: float) -> void:
	_pond_wait -= seconds
	if _pond_wait > 0.0 or wildlife == null:
		return
	_pond_wait = POND_EVERY
	var fish := []
	for a in wildlife.animals:
		if pond_fish(a):
			fish.append(a)
	if _spawned.size() > fish.size() * 2 + 16:
		var alive := {}
		for a in fish:
			alive[a.id] = true
		for id in _spawned.keys():
			if not alive.has(id):
				_spawned.erase(id)
	for a in fish.duplicate():
		var x := floori(a.pos.x / CELL)
		var z := floori(a.pos.z / CELL)
		if world.frozen_at(x, z) and _water_deep(x, z) < POND_WINTER_DEEP:
			wildlife.take(a)
			fish.erase(a)
	if clock == null or not clock.season in POND_SEASONS:
		return
	var now: float = clock.now()
	for a in fish:
		if now - _spawned.get(a.id, -INF) < POND_BREED_DAYS:
			continue
		var mate = null
		for o in fish:
			if o != a and o.kind == a.kind and o.owner == a.owner and o.pos.distance_to(a.pos) <= HERD_REACH \
					and now - _spawned.get(o.id, -INF) >= POND_BREED_DAYS:
				mate = o
				break
		if mate == null:
			continue
		var pond := pond_columns(floori(a.pos.x / CELL), floori(a.pos.z / CELL))
		var living := 0
		for o in fish:
			if pond.has(Vector2i(floori(o.pos.x / CELL), floori(o.pos.z / CELL))):
				living += 1
		if living + 1 > floori(pond.size() / POND_ROOM):
			continue
		_spawned[a.id] = now
		_spawned[mate.id] = now
		var young = wildlife.breed(a)
		_spawned[young.id] = now


## How many cells deep the water of column x, z is.
func _water_deep(x: int, z: int) -> int:
	var bits: int = world.water_col(x, z)
	if bits == 0:
		return 0
	var top := WorldData.top_level(bits)
	var deep := 0
	while top - deep >= 0 and bits & (1 << (top - deep)):
		deep += 1
	return deep


## The columns of the water whose surface column x, z is part of, joined on the same level (POND_COUNT at most).
func pond_columns(x: int, z: int) -> Dictionary:
	var out := {}
	var bits: int = world.water_col(x, z)
	if bits == 0:
		return out
	var top := WorldData.top_level(bits)
	var todo: Array[Vector2i] = [Vector2i(x, z)]
	out[Vector2i(x, z)] = true
	while not todo.is_empty() and out.size() < POND_COUNT:
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if out.has(n):
				continue
			var nb: int = world.water_col(n.x, n.y)
			if nb != 0 and WorldData.top_level(nb) == top:
				out[n] = true
				todo.append(n)
	return out


## A swing of the net of `who` (see ActionsCatch.net_swing): a fish of a pond in front is scooped out first, as
## its catch, else the net swings after insects.
func net_swing(who, dir := Vector2.ZERO) -> Dictionary:
	var way := Vector2(who.facing_step()) if dir == Vector2.ZERO else dir
	way = way.normalized() if way != Vector2.ZERO else Vector2(0.0, 1.0)
	var fish = scooped(who, way)
	if fish == null:
		return super(who, dir)
	if not who.act("swing", "hunt"):
		return {"swing": IDLE_SWING}
	if who.give(FishingScript.catch_of(fish), 1) < 1:
		who.nag("full", "[the_bag_is_full]")
	else:
		wildlife.take(fish)
		who.use_tool()
	return _work(skilled(who, "hunt", who.tool().swing, NET_LEARN), "", fish.pos)
