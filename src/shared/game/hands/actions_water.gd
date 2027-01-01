extends "res://src/shared/game/hands/actions_fight.gd"
## The rules of the hands, part four (world_actions.gd): drinking and filling a vessel
## at the water, fishing with a rod (in winter through a hole in the ice), cutting holes
## in the ice, and the water and the biome ahead of the body.

const Biomes := preload("res://src/shared/content/biomes.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
## The fishing lines cast (Fishing): a rod casts and pulls them.
var fishing
## The holes in the ice (Ice): a tool of class `ice` cuts them, a rod is cast into them.
var ice
## Water a gulp at fresh water gives, how long it takes, and how far off the water can be
## (cells; a tap on it reaches one more).
const DRINK := 25.0
const DRINK_SWING := 0.8
const DRINK_REACH := 2


## Drinks from, or fills a vessel at, the water at world point `water`: an empty hand
## drinks (Vitals.drink), an empty vessel in the hand (an item with `fills_to`) becomes
## a full one. Only fresh water (fresh_water) is drunk: the sea is salty, and a vessel
## filled there becomes its `fills_salty_to` (sea water, boiled at a campfire).
func drink(who, water: Vector3) -> Dictionary:
	var fresh := fresh_water(water)
	if who.held() != "" and not _drinks_bare(who):
		var to := vessel_to_fill(who, fresh)
		if to.is_empty():
			who.nag("salty" if not fresh else "full", "[this_cannot_hold_sea_water]" if not fresh else "[the_vessel_is_full]")
			return {"swing": IDLE_SWING}
		if who.inventory.pour(to[0], to[1], 1 << 20) <= 0:
			return {"swing": IDLE_SWING}
		return _work(DRINK_SWING, "", water, Mat.WATER)
	if not fresh:
		who.nag("salty", "[sea_water_is_salty_you]")
		return {"swing": IDLE_SWING}
	if not who.vitals.drink(DRINK):
		who.nag("not_thirsty", "[not_thirsty]")
		return {"swing": IDLE_SWING}
	who.note("drunk")
	# Raw water may make one ill (Illnesses), a swamp's more often; a spring's never.
	if who.has_method("fall_ill") and not spring_water(water):
		var ill := Illnesses.from_water(marsh_water(water), randf, who.skills.guard())
		if ill != "":
			who.fall_ill(ill)
	return _work(DRINK_SWING, "", water, Mat.WATER)


## How many connected made-water cells _made_fresh looks through.
const MADE_WATER_REACH := 600


## Whether water cell `c` was left by a player (a pit or a trench flooded, a pond), not by the generator.
func _made(c: Vector3i) -> bool:
	return world.get_cell(c.x, c.y, c.z) == Mat.WATER and not world.is_natural(c.x, c.y, c.z) and not world.sea(c.x, c.y, c.z)


## Whether the made water at `cell` is fresh: it takes the kind of the natural water it joins (a
## pit dug from the sea is salty, one from a lake or a river is fresh, a pond poured alone is
## fresh). The kind is not stored: it is read from the water beside, so older saves are right too.
func _made_fresh(cell: Vector3i) -> bool:
	var seen := {cell: true}
	var todo: Array[Vector3i] = [cell]
	var sea := false
	while not todo.is_empty() and seen.size() <= MADE_WATER_REACH:
		var c: Vector3i = todo.pop_back()
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN, Vector3i.UP]:
			var n: Vector3i = c + d
			if seen.has(n) or world.get_cell(n.x, n.y, n.z) != Mat.WATER:
				continue
			seen[n] = true
			if _made(n):
				todo.append(n)
			elif world.sea(n.x, n.y, n.z):
				sea = true
			else:
				return true  # a lake or a river
	return not sea


## Whether the water at world point `water` is fresh: a lake, a river, the pools of a
## swamp, a spring; not the sea. Fresh without a layout of the land (tests).
func fresh_water(water: Vector3) -> bool:
	var cell := Vector3i(floori(water.x / CELL), floori(water.y / CELL) - 1, floori(water.z / CELL))
	if _made(cell):
		return _made_fresh(cell)
	if world.sea(cell.x, cell.y, cell.z) and not world.is_natural(cell.x, cell.y, cell.z):
		return false
	if wildlife == null or wildlife.gen == null:
		return true
	var gen = wildlife.gen
	var w: Dictionary = gen.lay_out(floori(water.x / CELL), floori(water.z / CELL), 1, 1)
	return w.feature[0] == gen.LAKE or w.feature[0] == gen.RIVER or w.flags[0] & (gen.MARSH | gen.MIRE) != 0 \
		or spring_water(water)


## Whether the water at world point `water` is a spring's (LandLayout.spring_at, the world
## setting springs 1): clean, raw water from it never makes one ill.
func spring_water(water: Vector3) -> bool:
	if wildlife == null or wildlife.gen == null:
		return false
	var x := floori(water.x / CELL)
	var z := floori(water.z / CELL)
	return world.get_cell(x, floori(water.y / CELL) - 1, z) == Mat.WATER and wildlife.gen.spring_at(x, z)


## Whether the fresh water at world point `water` is a swamp's pools (not a lake or a
## river): raw water there makes one ill more often (Illnesses).
func marsh_water(water: Vector3) -> bool:
	if wildlife == null or wildlife.gen == null:
		return false
	var gen = wildlife.gen
	var w: Dictionary = gen.lay_out(floori(water.x / CELL), floori(water.z / CELL), 1, 1)
	return w.feature[0] != gen.LAKE and w.feature[0] != gen.RIVER and w.flags[0] & (gen.MARSH | gen.MIRE) != 0


## Whether the hand in use of `who` drinks or fills at water: empty, an empty vessel, or
## a vessel of water.
func _drinks_with(who) -> bool:
	return "vitals" in who and (who.held() == "" or _drinks_bare(who) or _fills(who) != "" or _fills_salty(who) != "" or Items.holds(who.held()) > 0)


## Whether `who` holds something that drinks like an empty hand at fresh water (backlog 2н.2):
## a tool or any other thing of the hand, not a vessel, a bow, food or what is set down, nor a
## gold pan, which washes there. Rods, nets and ice picks never get here: their own work comes first.
func _drinks_bare(who) -> bool:
	if not "vitals" in who or pans(who):
		return false
	var held: String = who.held()
	if held == "" or _fills(who) != "" or _fills_salty(who) != "" or Items.holds(held) > 0:
		return false
	if Tools.shoots(Tools.weapon(held)):
		return false
	return Tools.use_of(held) in ["tool", "hand"]


## Whether `who` is thirsty enough to drink from the water with a tool in hand (water_first, wants_water): half a gulp
## goes in at least.
func thirsty(who) -> bool:
	return who.vitals.water < who.vitals.MAX - DRINK * 0.5


## Whether a tap on the water at world point `water` is for the water with the hand in use of `who` (decision 293, the
## user's pick 2026-12-25): a vessel is filled, an empty hand and a light drink, or hear why not. With a tool one drinks
## there only while thirsty and only fresh water, else it works the bed, as by the action button (water_first). A skin
## that takes no more is drunk from instead.
func wants_water(who, water: Vector3) -> bool:
	if not _drinks_with(who):
		return false
	if _drinks_bare(who) and who.tool().tool != "hand":
		return thirsty(who) and fresh_water(water)
	return Tools.use_of(who.held()) != "eat" or _fillable(who, water)


## Whether the hands of a body whose feet are at world point `from`, in level `feet`, reach the water whose top cell is
## `met`: within `reach` cells, or that far across the ground and lower down where it lies open to the feet, as the action
## button drinks off a high bank (WorldCells.open_water).
func reaches_water(from: Vector3, feet: int, met: Vector3i, reach := DRINK_REACH + 1.0) -> bool:
	var to := Vector3(met) + Vector3(0.5, -0.5, 0.5) - from / CELL
	return to.length() <= reach or Vector2(to.x, to.z).length() <= reach and world.open_water(met.x, met.z, feet) == met.y


## Whether the vessel in the hand in use of `who` takes the water at world point `water`.
func _fillable(who, water: Vector3) -> bool:
	return not vessel_to_fill(who, fresh_water(water)).is_empty()


## The vessel in the hand in use of `who` that takes water, fresh (`fresh`) or of the sea
## (Inventory.vessel_for): [its slot, what it becomes], [] for none.
static func vessel_to_fill(who, fresh: bool) -> Array:
	return who.inventory.vessel_for(who.held(), fresh)


## What the vessel in the hand in use of `who` becomes filled, "" for none.
func _fills(who) -> String:
	var held: String = who.held()
	return Items.get_item(held).get("fills_to", "") if held != "" else ""


## What the vessel in the hand in use of `who` becomes filled at the sea, "" for none.
func _fills_salty(who) -> String:
	var held: String = who.held()
	return Items.get_item(held).get("fills_salty_to", "") if held != "" else ""


# --- Fireflies -------------------------------------------------------------------------

## How long a swing of the jar after fireflies takes, in seconds.
const CATCH_SWING := 0.9
## How long the answer of fireflies_near holds for the same spot and hand, msec: the action button's label asks it
## every frame.
const CATCH_CACHE_MS := 500
var _catch_key: Array = []
var _catch_until := 0
var _catch_was := false


## Swings the empty jar in the hand of `who` after the fireflies (fireflies_near): `catch_chance` of the swings it
## becomes its full one (Items.catches_to), the rest of them the fireflies slip away.
func catch_fireflies(who) -> Dictionary:
	var held: String = who.held()
	var into := Items.catches_to(held)
	if into == "" or not who.act("swing"):
		return {"swing": IDLE_SWING}
	var at: Vector3 = who.position + Vector3(Vector2(who.facing_step()).x, 1.0, Vector2(who.facing_step()).y) * CELL * 0.6
	if Dice.unit() < float(Items.get_item(held).get("catch_chance", 0.4)):
		if not who.inventory.turn_one(held, into):
			who.nag("bag_full", "[the_bag_is_full]")
			return {"swing": IDLE_SWING}
		_catch_key = []
		# The last empty jar became the full one: the hand that held it keeps it (the client does the same,
		# Controls._check_hands).
		if who.inventory.count(held) == 0 and "hands" in who:
			for h in 2:
				if who.hands[h] == held:
					who.hands[h] = into
		var done := _work(CATCH_SWING, "", at)
		done.caught = into
		return done
	return _work(CATCH_SWING, "", at)


## Whether `who` holds an empty jar (Items.catches_to) where the fireflies fly now: they are out
## (Clock.fireflies_out), the body is on land, and within FIREFLY_REACH cells there is ground they fly over
## (WorldData.firefly_ground), as the client draws them (Effects._place_fireflies).
func fireflies_near(who) -> bool:
	var held: String = who.held()
	if Items.catches_to(held) == "" or clock == null or not clock.has_method("fireflies_out"):
		return false
	var feet := Vector3i((who.position / CELL).floor())
	var key := [feet, held]
	var now := Time.get_ticks_msec()
	if key == _catch_key and now < _catch_until:
		return _catch_was
	_catch_key = key
	_catch_until = now + CATCH_CACHE_MS
	_catch_was = clock.fireflies_out() and world.water_col(feet.x, feet.z) == 0 and _fireflies_round(feet)
	return _catch_was


## How far round the body fireflies must fly for a jar to catch them, cells.
const FIREFLY_REACH := 2


## Whether fireflies fly over some column within FIREFLY_REACH cells of cell `feet` (WorldData.firefly_ground).
func _fireflies_round(feet: Vector3i) -> bool:
	for dz in range(-FIREFLY_REACH, FIREFLY_REACH + 1):
		for dx in range(-FIREFLY_REACH, FIREFLY_REACH + 1):
			if world.firefly_ground(feet.x + dx, feet.z + dz):
				return true
	return false


# --- Fishing ---------------------------------------------------------------------------

## How long a cast and a pull take, in seconds; how fast a catch flies to the angler, in
## world units a second.
const CAST_SWING := 0.9
const PULL_SWING := 0.6
const CATCH_SPEED := 8.0


## The rod in hand of `who`: with no line in the water, casts it toward `aim` (ahead if
## not finite) into the nearest open water within the rod's `range`, one of its `ammo`
## from the bag on the hook (Fishing.cast; the reply's "line" is where the float lies);
## with a line out, pulls it: a fish biting goes into the bag, its flight to the angler
## in `shot` (Fishing.pull). On frozen water only into an open hole in the ice within
## HOLE_REACH (hole_near); nothing with no water there.
func fish(who, aim := Vector3.INF) -> Dictionary:
	if fishing == null:
		return {"swing": IDLE_SWING}
	if fishing.has_line(who):
		return _pull(who)
	var rod: Dictionary = who.tool()
	var at: Vector3 = who.position
	var dir := Vector2(who.facing_step()).normalized()
	if aim.is_finite() and Vector2(aim.x - at.x, aim.z - at.z).length() > 0.05:
		dir = Vector2(aim.x - at.x, aim.z - at.z).normalized()
	if world.water_frozen:
		return _fish_hole(who, aim)
	var water := water_ahead(at, dir, maxi(2, rod.get("range", 0)), true)
	if water == Vector3.INF and world.icy():
		# Ice ahead while the water freezes: an open hole is fished as in a frozen world.
		return _fish_hole(who, aim)
	if water == Vector3.INF:
		who.nag("fish", "[a_rod_is_cast_into]")
		return {"swing": IDLE_SWING}
	if not who.act("swing"):
		return {}
	who.use_tool()
	water = _cast_out(at, dir, water, maxi(2, rod.get("range", 0)))
	# The float lies on the water's surface, not at the top of its cell.
	water.y -= (1.0 - world.water_top(floori(water.y / CELL) - 1)) * CELL
	return _cast_at(who, water)


## Lays the float of the rod in hand of `who` at `water` (see fish), with the rod's bait
## and lure.
func _cast_at(who, water: Vector3) -> Dictionary:
	var item := Items.get_item(who.held())
	# A skilled angler gets bites sooner (decision 202: the fishing skill's `speed`).
	var sk = who.get("skills")
	fishing.cast(who, water, item.get("ammo", ""), item.get("lure", 1.0) * (1.0 if sk == null else sk.boost("fish")))
	if fishing.fish_near(water) == null:
		who.nag("no_fish", "[no_fish_to_be_seen]")
	elif item.get("ammo", "") != "" and fishing.lines[who].bait == "":
		who.nag("bait", Lang.line("[without_bait_bites_are_rare]", [Items.title(item.ammo)]))
	var done := _work(CAST_SWING, "", water)
	done.line = water
	return done


## How far past the shore a cast lays the float, in cells, where the water goes on.
const CAST_OUT := 3.0
## How far from the body a hole in the ice is fished, and its ice cut, in cells.
const HOLE_REACH := 2.5


## The rod in hand of `who` in a frozen world: cast into the open hole nearest `aim` (or
## the body) within HOLE_REACH, the float on the water in the middle of the hole.
func _fish_hole(who, aim: Vector3) -> Dictionary:
	var col: Variant = hole_near(who, aim)
	if col == null:
		who.nag("fish", "[cut_a_hole_in_the]")
		return {"swing": IDLE_SWING}
	if not who.act("swing"):
		return {}
	who.use_tool()
	var top := WorldData.top_level(world.water_col(col.x, col.y))
	return _cast_at(who, Vector3(col.x + 0.5, top + world.water_top(top), col.y + 0.5) * CELL)


## The open hole in the ice nearest `aim` (else the body of `who`) within HOLE_REACH cells
## of the body, null for none.
func hole_near(who, aim := Vector3.INF) -> Variant:
	if ice == null or world.ice_holes.is_empty():
		return null
	var from: Vector3 = who.position / CELL
	var to: Vector3 = aim / CELL if aim.is_finite() else from
	var best = null
	var best_d := INF
	for col: Vector2i in world.ice_holes:
		if not ice.is_open(col):
			continue
		var mid := Vector2(col.x + 0.5, col.y + 0.5)
		if mid.distance_to(Vector2(from.x, from.z)) > HOLE_REACH:
			continue
		var d := mid.distance_to(Vector2(to.x, to.z))
		if d < best_d:
			best_d = d
			best = col
	return best


## The column of ice a tool of class `ice` in hand of `who` cuts: the one at `aim` (a tap,
## world units) or else ahead of the body, one or two cells off, frozen water within
## HOLE_REACH; null for none.
func ice_ahead(who, aim := Vector3.INF) -> Variant:
	if not world.icy():
		return null
	var from: Vector3 = who.position / CELL
	var cols: Array[Vector2i] = []
	if aim.is_finite():
		cols.append(Vector2i(floori(aim.x / CELL), floori(aim.z / CELL)))
	else:
		var dir := Vector2(who.facing_step()).normalized()
		for i in [2, 3, 4]:
			var p: Vector2 = Vector2(from.x, from.z) + dir * (i * 0.5)
			cols.append(Vector2i(floori(p.x), floori(p.y)))
	var feet := Vector2i(floori(from.x), floori(from.z))
	for col in cols:
		if col == feet or Vector2(col.x + 0.5, col.y + 0.5).distance_to(Vector2(from.x, from.z)) > HOLE_REACH:
			continue
		if world.water_col(col.x, col.y) != 0 and (world.frozen_at(col.x, col.y) or world.ice_holes.has(col)):
			return col
	return null


## A blow of the ice tool in hand of `who` at the ice ahead (or at `aim`): it cuts a hole
## there in a few blows, or breaks the crust over one (Ice.cut).
func cut_ice(who, aim := Vector3.INF) -> Dictionary:
	var t: Dictionary = who.tool()
	var col: Variant = ice_ahead(who, aim)
	if ice == null or col == null:
		who.nag("ice", "[stand_by_the_ice_to]")
		return {"swing": IDLE_SWING}
	var why: String = ice.why_not(col)
	if why != "":
		who.nag("ice", why)
		return {"swing": IDLE_SWING}
	if ice.is_open(col):
		who.nag("ice", "[the_hole_is_open]")
		return {"swing": IDLE_SWING}
	var top := WorldData.top_level(world.water_col(col.x, col.y))
	if _allowed(who, [Vector3i(col.x, top, col.y)] as Array[Vector3i], "build").is_empty() or not who.act("dig", "dig"):
		return {}
	ice.cut(col, int(t.get("power", 1)))
	who.use_tool()
	return _work(skilled(who, "fish", t.swing), "",
		Vector3(col.x + 0.5, top + world.water_top(top), col.y + 0.5) * CELL, Mat.WATER)


## Where a cast from `at` along `dir` lands past `water`, the first open water ahead: up
## to CAST_OUT cells on while the water goes on open at its level, within `reach` cells.
func _cast_out(at: Vector3, dir: Vector2, water: Vector3, reach: int) -> Vector3:
	var level := floori(water.y / CELL)
	var best := water
	for i in range(1, int(CAST_OUT * 2.0) + 1):
		var p := Vector2(water.x, water.z) / CELL + dir * (i * 0.5)
		if (p - Vector2(at.x, at.z) / CELL).length() > reach:
			break
		var bits: int = world.water_col(floori(p.x), floori(p.y))
		if bits == 0 or WorldData.top_level(bits) + 1 != level or world.get_cell(floori(p.x), level, floori(p.y)) != Mat.AIR:
			break
		best = Vector3(p.x, level, p.y) * CELL
	return best


## Pulls the line of `who` out of the water (see fish).
func _pull(who) -> Dictionary:
	var r: Dictionary = fishing.pull(who)
	var done := _work(PULL_SWING, "", r.from)
	done.line = Vector3.INF
	if r.caught != "":
		# The client feels it come out (Vibration "catch").
		done.caught = true
		_landed(who, r)
		var to: Vector3 = who.position + Vector3(0.0, 0.6, 0.0)
		done.shot = [r.caught, r.from, to, r.from.distance_to(to) / CATCH_SPEED]
	elif r.full:
		who.nag("full", "[the_bag_is_full_the]")
	elif not r.bit:
		who.nag("bite", "[no_bite]")
	else:
		who.nag("bite", "[it_got_away]")
	return done


## `who` has a fish in the bag (Fishing.land's `r`): it is learned from and its weight told, a trophy apart (backlog 2г
## item 16), the angler's best of the kind kept in the book; a skilled one now and then lands two.
func _landed(who, r: Dictionary) -> void:
	who.note("fished")
	_learn_each(who, "fish")
	if int(r.grams) > 0:
		if not r.trophy or Specimens.unit(r.caught) == "":
			# (A trophy of a kind with a card is told of by that: Protocol.FINDS.)
			who.say(Lang.line("[caught_trophy_fish]" if r.trophy else "[caught_fish_weighs]", [Items.title(r.caught), r.grams / 1000.0]))
		met.emit(who, "records", r.caught, str(r.grams))
	if _extra(who, "fish"):
		Inventory.give_or_lay(who, r.caught, 1)


## The top of the nearest open water from `at` along `dir` (x, z), from a cell out to
## `reach` cells, as a world point; INF when there is none. Open is as WorldCells.open_water
## says, and not from under a roof lower than it (WorldCells.roof_under_water: a tunnel beside
## a lake). `no_ice`: frozen columns are passed over (a rod is cast past the ice).
func water_ahead(at: Vector3, dir: Vector2, reach: int, no_ice := false) -> Vector3:
	var from := Vector2(at.x, at.z) / CELL
	var feet := floori(at.y / CELL)
	for i in range(2, reach * 2 + 1):
		var p := from + dir * (i * 0.5)
		var x := floori(p.x)
		var z := floori(p.y)
		var top: int = world.open_water(x, z, feet)
		if top >= 0 and not (no_ice and world.frozen_at(x, z)) and not world.roof_under_water(floori(from.x), floori(from.y), feet, top):
			return Vector3(p.x, top + 1.0, p.y) * CELL
	return Vector3.INF



# --- Gold panning ----------------------------------------------------------------------

## How far in front a pan reaches the river's water, cells; the side of a stretch of river
## (cells, a square of the columns) that gives its pan's `pan.spot` of the lode a game day.
const PAN_REACH := 2
const PAN_STRETCH := 8
## The lode's chance at the sea's level against the one where the water stands `pan.rise`
## over it (doubled there; between them it grows along a line, past it no more).
const PAN_LOW := 0.5
const PAN_HIGH := 2.0
## The lode found today by stretch of river (Vector2i, the column / PAN_STRETCH): {stretch:
## count}; forgotten when the game day turns (_pan_day). Not saved: a server started again
## lets a stretch give its day's lode once more, no more than a day's turn would.
var _pan_found := {}
var _pan_day := -1


## Whether the hand in use of `who` holds a pan (a tool of class `pan`).
static func pans(who) -> bool:
	return Tools.of(who.held()).get("tool", "") == "pan"


## The river's water in front of `who` holding a pan that it washes the sand at, INF for none:
## open, unfrozen water within PAN_REACH cells, of a river (river_water).
func pan_water(who) -> Vector3:
	if not pans(who):
		return Vector3.INF
	var water := water_ahead(who.position, Vector2(who.facing_step()).normalized(), PAN_REACH, true)
	return water if water.is_finite() and river_water(water) else Vector3.INF


## Whether the water at world point `water` is a river's (the layout of the land's RIVER): not
## a lake, a swamp or the sea. Any water without a layout of the land (tests).
func river_water(water: Vector3) -> bool:
	if wildlife == null or wildlife.gen == null:
		return true
	var gen = wildlife.gen
	var w: Dictionary = gen.lay_out(floori(water.x / CELL), floori(water.z / CELL), 1, 1)
	return w.feature[0] == gen.RIVER


## A wash of the pan in the hand of `who` at river's water `water` (a tap on it, pan_tapped), or at the
## river in front when none is given (pan_water): a swing of the pan's
## `swing` seconds (quicker with Digging, which it teaches) that finds each of the pan's `pans` by
## its chance (pan_chance, Finds) into the bag; one the bag has no room for comes with the next wash.
## With no river in front only a word to say so.
func pan_wash(who, water := Vector3.INF) -> Dictionary:
	if not water.is_finite():
		water = pan_water(who)
	if not water.is_finite():
		who.nag("pan", "[pan_in_a_river]")
		return {"swing": IDLE_SWING}
	if not who.act("swing", "dig"):
		return {"swing": IDLE_SWING}
	var pan := Items.get_item(who.held())
	var swing := skilled(who, "dig", float(pan.swing))
	var found := []
	for id: String in (pan.get("pan", {}).get("finds", {}) as Dictionary).keys():
		if not who.finds.found(id, pan_chance(who, pan, id, water)):
			continue
		if who.give(id, 1) < 1:
			who.finds.lost(id)
			who.nag("bag_full", "[the_bag_is_full]")
			break
		found.append(id)
		did.emit(who, "found", Items.get_item(id).get("id", id))
		if id == pan.get("pan", {}).get("lode", ""):
			var s := pan_stretch(water)
			_pan_found[s] = int(_pan_found.get(s, 0)) + 1
	who.use_tool()
	var done := _work(swing, "", water, Mat.WATER)
	done.wash = true
	if not found.is_empty():
		done.panned = found
	return done


## The chance a wash of pan record `pan` by `who` at world point `water` finds item `id` (one of
## its `pans`): its share, more with Digging's `yield` (SkillSet.extra_chance); for the pan's
## `pan.lode` also by the water's height over the sea (PAN_LOW at it, PAN_HIGH at `pan.rise` over
## it) and none once the stretch gave its `pan.spot` today.
func pan_chance(who, pan: Dictionary, id: String, water: Vector3) -> float:
	var p := float((pan.get("pan", {}).get("finds", {}) as Dictionary).get(id, 0.0))
	var sk = who.get("skills")
	if sk != null:
		p *= 1.0 + sk.extra_chance("dig")
	if id != pan.get("pan", {}).get("lode", ""):
		return p
	_pan_turn_day()
	if int(_pan_found.get(pan_stretch(water), 0)) >= int(pan.get("pan", {}).get("spot", 3)):
		return 0.0
	var rise := float(roundi(water.y / CELL) - 1 - (world.sea_level if "sea_level" in world else 0))
	var k := clampf(rise / float(pan.get("pan", {}).get("rise", 24)), 0.0, 1.0)
	return p * lerpf(PAN_LOW, PAN_HIGH, k)


## The stretch of river world point `water` lies in (see PAN_STRETCH).
static func pan_stretch(water: Vector3) -> Vector2i:
	return Vector2i(floori(water.x / CELL / PAN_STRETCH), floori(water.z / CELL / PAN_STRETCH))


## Forgets the lode found on the days before (_pan_found) once the game day turns.
func _pan_turn_day() -> void:
	var day: int = int(clock.day) if clock != null and "day" in clock else 0
	if day != _pan_day:
		_pan_day = day
		_pan_found.clear()
