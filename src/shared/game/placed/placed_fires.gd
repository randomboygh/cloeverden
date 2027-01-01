extends "res://src/shared/game/placed/placed_build.gd"
## Placed things, part 5 (see placed.gd): fires and their fuel, the rain on them and in the rain
## catchers, snow things melting, what chests hold spoiling, and the time passing for every thing
## and light set down (step).

const Body := preload("res://src/shared/game/player/body.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Ropes := preload("res://src/shared/game/placed/ropes.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
## How close (in cells) a body pushing into a burning campfire, or over it, comes to be
## burnt.
const SINGE := 0.02
## The flames burn what touches the logs (FIRE_BOXES, half a cell each way of the fire's
## middle): a body whose side comes within SINGE of them, walking into them or standing
## on them, is burnt; one standing on the ring of stones round them warms (Warmth).
const FLAMES_HALF := 0.5
## A fire burning under the open sky goes out after this many seconds of a heavy rain
## (of strength RAIN_HEAVY or more: a downpour, a storm; a light rain does not), and dries
## as fast once it stops.
const RAIN_OUT := 60.0
## A campfire in the open in a full wind (Body.WIND_FULL; felt from Body.WIND_FELT) burns
## its fuel this many times faster, and a downpour wets it this many times faster.
const WIND_BURN := 2.0
const WIND_WET := 2.0
const RAIN_HEAVY := 0.9
## A fire is not fed while it has room for less than this many seconds.
const FUEL_ROOM := 30.0
## How many cells down a light that fell looks for ground to lie on (_fall_light).
const FALL_DEPTH := 64
## How many tiles of the floor a step looks at for the floor under them (_fall_tiles), and the last one looked at.
const TILES_A_STEP := 32
var _tile_next := 0
## Those who copy the world learn what a fire has left this often, in seconds of it
## (fuel_changed), besides when it is fed.
const FUEL_TELL := 10.0
## A hearth of a stone that takes the heat in (an item with `fire.keeps_heat`: a soapstone stove) gathers this many seconds of
## warming on with no fire for each second it burns (_burn_fire, stone_warmth).
const STONE_TAKES := 2.0
## Water (Vitals units) a rain catcher (an item with `rain_water`) under the open sky
## gathers a second in a downpour (rain 1; less in a lighter rain), and how much more
## of it runs in before it is told (water_changed). Drawn from it: a gulp of an empty
## hand (WorldActions.DRINK), a vessel's `drink` (CATCH_FILL for one that is no drink).
const RAIN_CATCH := 1.0
## One set under the edge of a roof (Eaves) gathers as much again off it, and this share of it while the roof still
## drips after the rain (Clock.dripping).
const EAVE_AFTER := 0.3
const WATER_TELL := 5.0
const CATCH_GULP := 25.0
const CATCH_FILL := 60.0
## A thing of snow (an item with `melts`, a snowman) melts its `melts` days in air this
## warm (Warmth.air with the fires near, degrees), faster in warmer, not at all at 0 and
## below; it is drawn in MELT_STAGES stages (melt_stage), the first whole, and those who
## copy the world learn of each new stage (melt_changed).
const MELT_WARM := 10.0
## What the chests near a player (within SPOIL_NEAR cells each way) hold spoils every
## time the session spoils it; the other chests a share at a time, all of them once in
## SPOIL_FAR seconds, each with the days gone by since its last time (GAME-10).
const SPOIL_NEAR := 48
const SPOIL_FAR := 30.0
const Sweep := preload("res://src/shared/game/sweep.gd")
## The game days gone by in all and in the last step, and the count each chest's Inventory
## last spoiled at (Inventory -> it).
var _spoil_days := 0.0
var _spoil_step := 0.0
var _spoiled := {}
var _spoil_walk := Sweep.new(SPOIL_FAR)
## What is laid into a quick station (Items.quick: a campfire) within QUICK_NEAR cells of a player goes on every
## QUICK_STEP seconds, not with the chests' spoiling only: a roast is done in twenty. The game days it had so since its
## chest's last turn of the spoiling (_spoil_since), by its Inventory.
const QUICK_STEP := 1.0
const QUICK_NEAR := 16
var _quick_wait := 0.0
var _quick_days := 0.0
var _ahead := {}


## True when a body with its feet at `p` (world units) touches a burning campfire (see
## burning).
func burns(p: Vector3) -> bool:
	return not burning(p).is_empty()


## The burning campfire a body with its feet at `p` (world units) touches the flames
## of, {} for none: its box against or over the logs (FLAMES_HALF, the same box bodies
## stop at), at the fire's height or on top of it; standing on its stones warms (Warmth)
## without burning.
func burning(p: Vector3) -> Dictionary:
	var c := p / CELL
	var reach_x := FLAMES_HALF + Body.HALF_WIDTH + SINGE
	var reach_z := FLAMES_HALF + Body.HALF_DEPTH + SINGE
	for e: Dictionary in role_round("fires", c, maxf(reach_x, reach_z) + 1.0):
		if not e.lit or is_hearth(e):
			continue
		var at: Vector3i = e.cell
		if c.y < at.y - Body.HEIGHT or c.y > at.y + 1.0 + SINGE:
			continue
		if absf(c.x - (at.x + 1.0)) <= reach_x and absf(c.z - (at.z + 1.0)) <= reach_z:
			return e
	return {}


## `who` puts out campfire `e`, where the land lets them build (feeding helps anyone's fire,
## putting one out in a claim is the builders'). True if it was put out.
func douse(who, e: Dictionary) -> bool:
	if not is_fire(e) or not e.lit or not lets(who, e, "build"):
		return false
	put_out(e)
	return true


## Puts out campfire `e`: it no longer burns, warms (but for what its stone holds, stone_warmth) or lets anything be
## made at it.
func put_out(e: Dictionary) -> void:
	if not is_fire(e) or not e.lit:
		return
	e.lit = false
	e.out_at = _ran()
	lit_changed.emit(e)
	if e.has("warm"):
		fuel_changed.emit(e)
	world.note_edit(e.cell.x, e.cell.z)


## `who` lights campfire `e` again for one piece of fuel (_take_fuel: an item with
## `fuel`, a branch), which it then burns on, with what it had left; true if it burns.
func light(who, e: Dictionary) -> bool:
	if not is_fire(e) or e.lit:
		return e.lit
	var fuel := _take_fuel(who, e.item)
	if fuel == "":
		who.nag("light", "[to_light_it_you_need_coal]" if _hot(e) else "[to_light_it_you_need]")
		return false
	_add_fuel(e, fuel)
	_kindle(e)
	world.note_edit(e.cell.x, e.cell.z)
	return true


## How many cells up from its floor a cold fire is met by a burning shot.
const SHOT_HIGH := 2


## The cold fire with fuel left in it that a burning shot through cell `c` meets, {} for none.
func cold_fire_at(c: Vector3i) -> Dictionary:
	for e: Dictionary in near(Vector2i(c.x, c.z), Vector2i(c.x, c.z)):
		if is_fire(e) and not e.lit and e.get("fuel", 1.0) > 0.0 and c.y >= e.cell.y and c.y < e.cell.y + SHOT_HIGH:
			return e
	return {}


## A burning shot of `who` came down in cell `c`: the cold fire there takes light (cold_fire_at), where the land lets
## them build. True if one did.
func light_by_shot(who, c: Vector3i) -> bool:
	var e := cold_fire_at(c)
	if e.is_empty() or not lets(who, e, "build"):
		return false
	_kindle(e)
	world.note_edit(e.cell.x, e.cell.z)
	return true


## Fire `e`, cold till now, burns from this moment on (burned).
func _kindle(e: Dictionary) -> void:
	e.wet = 0.0
	e.lit = true
	e.lit_at = _ran()
	e.erase("out_at")
	lit_changed.emit(e)


## `who` puts one piece of fuel on campfire `e` that burns (see _take_fuel): it burns
## that much longer, up to its `fire.most`; true if it was fed. One put out is lit (see
## light).
func feed(who, e: Dictionary) -> bool:
	if not is_fire(e):
		return false
	if not e.lit:
		return light(who, e)
	var most: float = Items.get_item(e.item).fire.most
	if most <= 0.0:
		return false
	if most - e.fuel < FUEL_ROOM:
		who.nag("fuel", "[the_campfire_is_already_burning]")
		return false
	var fuel := _take_fuel(who, e.item)
	if fuel == "":
		who.nag("fuel", "[nothing_to_add_needs_coal]" if _hot(e) else "[nothing_to_add_needs_a]")
		return false
	_add_fuel(e, fuel)
	world.note_edit(e.cell.x, e.cell.z)
	return true


## `who` puts the fuel lying in slot `i` of bag `from` on fire `e`, the first piece lighting a cold one, then as many
## more as it has room for whole; returns how many (StationLoads.lay: charcoal dropped into a forge).
func feed_from(who, e: Dictionary, from, i: int) -> int:
	var s = from.slots[i]
	if not is_fire(e) or s == null or not Items.feeds(s[0], e.item):
		return 0
	var fuel: String = s[0]
	var most: float = Items.get_item(e.item).fire.most
	if e.lit and most - e.get("fuel", 0.0) < FUEL_ROOM:
		who.nag("fuel", "[the_campfire_is_already_burning]")
		return 0
	var n := 0
	while (n == 0 or most - e.get("fuel", 0.0) >= Items.fuel_time(fuel)) and from.use_slot(i, 1) != null:
		_add_fuel(e, fuel)
		n += 1
		if not e.lit:
			_kindle(e)
	world.note_edit(e.cell.x, e.cell.z)
	return n


## Takes one piece of fuel that fire `fire` (an item id) burns from the bag of `who`, or when
## there is none from the chests near they may open, as crafting does (Stock, decision 236): the
## shortest burning there (fuel_for). Its item id, "" for none.
func _take_fuel(who, fire: String) -> String:
	var from = Stock.of(who, self)
	var fuel := fuel_for(who.inventory, fire)
	if fuel == "":
		fuel = fuel_for(from, fire)
	return fuel if fuel != "" and from.remove(fuel, 1) > 0 else ""


## `who` refills empty light `e` set down (Items.refills_to: an empty lantern) where it
## stands or hangs with one lamp oil from the bag (Items.lamp_oil_in: tar, fat): it is there full
## and lit. True if it was refilled.
func refuel_light(who, e: Dictionary) -> bool:
	var full := Items.refills_to(e.get("item", ""))
	if not is_light(e) or full == "":
		return false
	if not lets(who, e, "build"):
		return false
	var oil := Items.lamp_oil_in(who.inventory, e.item)
	if oil == "" or who.inventory.remove(oil, 1) < 1:
		who.nag("oil", Items.no_refill(e.item))
		return false
	var c: Vector3i = e.cell
	_remove(e)
	put_light(full, c, 0.0, int(e.get("turn", 0)), hang_of(e))
	world.note_edit(c.x, c.z)
	who.say(Lang.line("[refilled_with]", [Items.title(full), Items.title(oil)]))
	return true


## True for fire `e` that burns only hot fuel (Items.feeds: a forge, charcoal).
static func _hot(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("fire", {}).get("hot", false)


func _add_fuel(e: Dictionary, fuel: String) -> void:
	var most: float = Items.get_item(e.item).fire.most
	if most > 0.0:
		e.fuel = minf(most, float(e.get("fuel", 0.0)) + Items.fuel_time(fuel))
		fuel_changed.emit(e)


## True when nothing keeps the rain off thing `e` (a fire, a rain catcher): a column of its cells has no roof above
## it (WorldData.roof_level), its chunk in memory, out of a desert feeling its own dry
## weather (Clock.dry_in).
func _in_rain(e: Dictionary) -> bool:
	var c: Vector3i = e.cell
	if world.chunk_at(c.x, c.z) == null:
		return false
	if clock != null and clock.dry_in(world.biome_at(c.x, c.z)):
		return false
	for k: Vector3i in cells_of(e):
		if world.roof_level(k.x, k.z) < c.y:
			return true
	return false


## How many times the weather's rain falls on `e` now, by the front of a downpour (RainFront).
func _rain_share(e: Dictionary) -> float:
	return RainFront.rain_share(clock, center(e)) if clock != null else 1.0


## The lights and the fires burn `delta` seconds in a rain of strength `rain` (0 for
## none, 1 a downpour; Clock.WEATHERS): a light that has burned its Items.burns is gone
## (one with Items.burns_to, a lantern, stands empty in its place),
## and so is one whose cell was filled or the ground under it dug (one floating: its water
## gone or frozen over; it goes out); a fire
## goes out once its fuel has burned, or after RAIN_OUT seconds in the rain under the
## open sky in a heavy rain (see _in_rain); a campfire in the open in a wind of `wind`
## (Clock.storm_wind) burns faster and goes out in a downpour sooner (WIND_BURN, WIND_WET;
## a hearth keeps the wind off). The session's step (only where the chunk is in memory are
## cells asked).
func step(delta: float, rain := 0.0, wind := 0.0) -> void:
	for e: Dictionary in fires.duplicate():
		if e.lit and e.has("fuel"):
			_burn_fire(e, delta, rain, wind)
		elif e.get("warm", 0.0) > 0.0:
			_cool_stone(e, delta)
	if rain > 0.0 or clock != null and clock.dripping > 0.0:
		for e: Dictionary in catchers.duplicate():
			if not (e.lit and e.has("fuel")):
				_catch_rain(e, delta, rain)
	for e: Dictionary in lights.duplicate():
		var lasts := Items.burns(e.item)
		# An empty one (a lantern burned down) stands cold, with nothing to burn.
		if Items.refills_to(e.item) == "" and not hangs_only(e.item):
			e.burnt += delta
		var c: Vector3i = e.cell
		if lasts > 0.0 and e.burnt >= lasts:
			_remove(e)
			if Items.burns_to(e.item) != "":
				# A lantern burned down stands empty where it was, refilled there (refuel_light).
				put_light(Items.burns_to(e.item), c, 0.0, int(e.get("turn", 0)), hang_of(e))
			continue
		# Only a chunk made whole is asked: one still being generated reads air under it.
		var chunk = world.chunk_at(c.x, c.z)
		if chunk != null and chunk.final and not stands_light(c, floats_light(e), hang_of(e)):
			_fall_light(e)
	if not ropes.is_empty():
		Ropes.fall_loose(self)
	_fall_tiles()


## The tiles of the floor (is_tile) whose floor was dug, cut or washed away come loose and lie there to be picked up, their
## pattern kept. A floor may hold thousands: TILES_A_STEP of them are looked at a step, in turn.
func _fall_tiles() -> void:
	for k in mini(TILES_A_STEP, tiles.size()):
		_tile_next = (_tile_next + 1) % tiles.size()
		var e: Dictionary = tiles[_tile_next]
		for c: Vector3i in cells_of(e):
			# Only a chunk made whole is asked, as for the lights (step).
			var chunk = world.chunk_at(c.x, c.z)
			if chunk != null and chunk.final and not world.is_solid(c.x, c.y, c.z):
				_remove(e)
				var text: String = e.get("text", "")
				_lay_fallen(e.item, c, {"n": 1, "text": text} if text != "" else 1)
				break
		if tiles.is_empty():
			return


## Light `e` that lost what it stood on or hung by (its ground, wall or ceiling dug or taken)
## falls: it is gone from its cell and lies on the ground below as a thing to pick up, what it
## had burned lost (backlog 2з item 4, user's pick 4А); one that floats, or with no ground
## within FALL_DEPTH cells under it, is just gone.
func _fall_light(e: Dictionary) -> void:
	_remove(e)
	if not floats_light(e):
		_lay_fallen(e.item, e.cell, 1)


## Thing `item` that lost its hold in cell `c` lies on the ground below as a thing to pick up (`data`: WorldData.drops), if
## there is any within FALL_DEPTH cells under it and no water.
func _lay_fallen(item: String, c: Vector3i, data: Variant) -> void:
	for y in range(c.y, maxi(c.y - FALL_DEPTH, 0), -1):
		if world.get_cell(c.x, y, c.z) != Mat.AIR and world.get_cell(c.x, y, c.z) != Mat.WATER:
			return
		if world.is_solid(c.x, y - 1, c.z):
			world.add_drop(item, Vector3(c.x + 0.5, y, c.z + 0.5) * CELL, Dice.angle(), data)
			drops_changed.emit(WorldData.chunk_key(c.x, c.z))
			return


## The things of snow (`melt`) melt `days` of game time in the air round them as warm
## as Warmth.air says with the fires near (MELT_WARM): a new stage is told (melt_changed),
## one melted through is gone (melted, then removed). The session's step.
func melt(days: float, clock) -> void:
	for e: Dictionary in snows.duplicate():
		var c: Vector3i = e.cell
		var p := center(e)
		var roofed: bool = world.chunk_at(c.x, c.z) != null and world.roof_level(c.x, c.z) > c.y
		var warm := Warmth.air(world, clock, p, roofed) + Warmth.fire_heat(self, p)
		if warm <= 0.0:
			continue
		var was := melt_stage(e)
		e.melt = minf(1.0, e.melt + days * warm / MELT_WARM / Items.get_item(e.item).melts)
		if e.melt >= 1.0:
			melted.emit(e)
			_remove(e)
		elif melt_stage(e) != was:
			melt_changed.emit(e)


## What the things that store hold spoils `days` of game time (Inventory.spoil), slower
## in winter and under a roof: a chest in a cellar or a cave keeps food longest. Every
## chest at once.
func spoil(days: float, winter: bool) -> void:
	for e: Dictionary in stores:
		_spoil_chest(e, days, Inventory.spoil_rate(winter, false))


## The session's step of spoil over `seconds` of play, `days` of game time: the chests
## near `players` spoil now, the others a share at a time with the days gone by since
## their last time (SPOIL_FAR).
func step_spoil(days: float, winter: bool, seconds: float, players: Array) -> void:
	var rate := Inventory.spoil_rate(winter, false)
	_spoil_days += days
	_spoil_step = days
	var done := {}
	for who in players:
		var at := Vector3i((who.position / CELL).floor())
		var reach := Vector2i(SPOIL_NEAR, SPOIL_NEAR)
		for e: Dictionary in near(Vector2i(at.x, at.z) - reach, Vector2i(at.x, at.z) + reach):
			if e.items != null and not done.has(e.items):
				done[e.items] = true
				_spoil_since(e, days, rate)
	for e: Dictionary in _spoil_walk.take(_spoil_list, seconds):
		if not done.has(e.items) and stands(e):
			done[e.items] = true
			_spoil_since(e, days, rate)


## The session's step of the quick stations near `players` over `seconds` of play, `days` of game time (QUICK_STEP).
func step_quick(days: float, seconds: float, players: Array) -> void:
	_quick_wait += seconds
	_quick_days += days
	if _quick_wait < QUICK_STEP:
		return
	var done := {}
	var reach := Vector2i(QUICK_NEAR, QUICK_NEAR)
	for who in players:
		var at := Vector3i((who.position / CELL).floor())
		for e: Dictionary in near(Vector2i(at.x, at.z) - reach, Vector2i(at.x, at.z) + reach):
			# An empty one too: what is laid into it next has had none of the time before.
			if e.items != null and not done.has(e.items) and Items.quick(e.item):
				done[e.items] = true
				_ahead[e.items] = float(_ahead.get(e.items, 0.0)) + _quick_days
				_work_in(e, _quick_days)
	_quick_wait = 0.0
	_quick_days = 0.0


## The chests for a walk of the far ones (_spoil_walk): those that have not spoiled yet
## count from the step before this one (the chests of a world just read, from its start);
## those gone are forgotten.
func _spoil_list() -> Array:
	var kept := {}
	for e: Dictionary in stores:
		kept[e.items] = _spoiled.get(e.items, _spoil_days - _spoil_step)
	_spoiled = kept
	for gone in _ahead.keys().filter(func(items) -> bool: return not kept.has(items)):
		_ahead.erase(gone)
	return stores.duplicate()


## Chest `e` spoils the days gone by since its last time (`step`, one step's, for one that
## has not spoiled yet) at the season's pace `rate`.
func _spoil_since(e: Dictionary, step: float, rate: float) -> void:
	var since: float = _spoiled.get(e.items, _spoil_days - step)
	_spoiled[e.items] = _spoil_days
	_spoil_chest(e, _spoil_days - since, rate)


## What chest `e` holds spoils `days` of game time at the season's pace `rate`
## (Inventory.spoil_rate), slower under a roof and deeper under the ground (keep_rate).
## The work laid into a station to go on by itself (Items.alone: a smokehouse, a kiln) goes on the
## same days whatever the season (as what ferments does), a fire's only while it burns, faster with
## bellows blowing into it (Inventory.work); what it makes that no slot is free for lies beside it.
func _spoil_chest(e: Dictionary, days: float, rate: float) -> void:
	_work_in(e, maxf(0.0, days - float(_ahead.get(e.items, 0.0))))
	_ahead.erase(e.items)
	e.items.spoil(days, rate * keep_rate(e))


## The work laid into station `e` goes on `days` of game time (_spoil_chest, step_quick).
func _work_in(e: Dictionary, days: float) -> void:
	if not e.items.works.is_empty() and (e.lit or not is_fire(e)):
		e.items.work(days * blown(e))
		lay_beside(e, e.items.take_spilt())
	if not e.items.finished.is_empty():
		worked.emit(e)


## The pace what chest `e` holds spoils at, as a share of the full pace of the season:
## under cover (a roof, a cave's vault, a hatch over a pit) Inventory.ROOF_RATE, and the
## deeper in the ground (cellar_depth) the colder, down to Inventory.DEEP_RATE at
## Inventory.CELLAR_DEPTH; by its item's `keeps` too. The window of a chest shows it.
func keep_rate(e: Dictionary) -> float:
	var c: Vector3i = e.cell
	var keeps: float = Items.get_item(e.item).get("keeps", 1.0)
	if world == null or world.chunk_at(c.x, c.z) == null or not covered(c):
		return keeps
	return Inventory.cellar_rate(cellar_depth(c)) * keeps


## True when something keeps rain and sun off cell `c`: a cell over it (a roof, the vault
## of a cave or a cellar) or a hatch over the pit it stands in, within twice
## Inventory.CELLAR_DEPTH cells.
func covered(c: Vector3i) -> bool:
	if world.roof_level(c.x, c.z) > c.y:
		return true
	for y in range(c.y + 1, c.y + 1 + 2 * Inventory.CELLAR_DEPTH):
		# A hatch of two cells by two names its north-west cell.
		for d: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var h := at(Vector3i(c.x + d.x, y, c.z + d.y))
			if not h.is_empty() and Items.get_item(h.item).get("hatch", false):
				return true
	return false


## How deep in the ground cell `c` lies, in cells up to Inventory.CELLAR_DEPTH: the earth
## and rock over it (a cave's vault), or as high as the earth rises round it on two sides at
## least, the walls of the pit or the room it stands in (the first cell that is not air each
## way, within Inventory.CELLAR_ROOM cells). One side only is a slope or a cliff; a house's
## walls are built, not earth.
func cellar_depth(c: Vector3i) -> int:
	var most := Inventory.CELLAR_DEPTH
	var sides := []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var high := 0
		for k in range(1, Inventory.CELLAR_ROOM + 1):
			var x := c.x + d.x * k
			var z := c.z + d.y * k
			if world.get_cell(x, c.y, z) != Mat.AIR:
				high = world.earth_above(x, z, c.y - 1, most)
				break
		sides.append(high)
	sides.sort()
	return maxi(world.earth_above(c.x, c.z, c.y, most), sides[2])


## Whether water off a roof's edge falls on thing `e` (Eaves), in a land it rains in.
func _under_eave(e: Dictionary) -> bool:
	if Biomes.sandstorms(world.biome_at(e.cell.x, e.cell.z)):
		return false
	for k: Vector3i in cells_of(e):
		if Eaves.over(world, k.x, k.y, k.z):
			return true
	return false


## Rain catcher `e` gathers `delta` seconds of a rain of strength `rain` under the open
## sky (RAIN_CATCH) and off the roof whose edge it stands under, up to its item's `rain_water`.
func _catch_rain(e: Dictionary, delta: float, rain: float) -> void:
	var most: float = Items.get_item(e.item).rain_water
	var was: float = e.water
	if was >= most or not _in_rain(e):
		return
	var falls := rain * _rain_share(e)
	if clock != null and clock.dripping > 0.0 and _under_eave(e):
		falls += clock.dripping * maxf(rain, EAVE_AFTER)
	if falls <= 0.0:
		return
	e.water = minf(most, was + RAIN_CATCH * falls * delta)
	if floori(e.water / WATER_TELL) != floori(was / WATER_TELL) or e.water >= most:
		water_changed.emit(e)


## `who` draws from rain catcher `e` with the hand in use: an empty hand drinks a gulp
## (CATCH_GULP, what it holds if less), an empty vessel or one of fresh water not full is
## filled with what it holds (Inventory.pour; a vessel that keeps no amount, a watering
## can, takes CATCH_FILL and only when that much is there). False, told why, when
## nothing was done.
func draw_water(who, e: Dictionary) -> bool:
	if not is_catcher(e) or not "vitals" in who:
		return false
	# Rain water caught in a claim is taken as from its chests.
	if not lets(who, e, "chests"):
		return false
	var held: String = who.held()
	if e.water < 1.0 and not (takes_water(e) and pours_into(who, held)):
		who.nag("catch", "[too_little_rain_water_here]")
		return false
	if held == "":
		var gulp := minf(CATCH_GULP, e.water)
		if not who.vitals.drink(gulp):
			who.nag("not_thirsty", "[not_thirsty]")
			return false
		who.note("drunk")
		e.water = maxf(0.0, e.water - gulp)
		water_changed.emit(e)
		return true
	if takes_water(e) and pours_into(who, held):
		return _pour_in(who, e, held)
	var to: Array = who.inventory.vessel_for(held, true)
	if to.is_empty():
		who.nag("catch", "[empty_hand_or_vessel_for_rain_water]")
		return false
	var keeps_amount := Items.holds(to[1]) > 0
	if not keeps_amount and e.water < CATCH_FILL:
		who.nag("catch", "[too_little_rain_water_here]")
		return false
	var poured: int = who.inventory.pour(to[0], to[1], floori(e.water) if keeps_amount else int(CATCH_FILL))
	if poured <= 0:
		return false
	e.water = maxf(0.0, e.water - poured)
	water_changed.emit(e)
	return true


## Whether the vessel `held` (in the hand of `who`) has fresh water to pour into a drip barrel or a waterer:
## one of fresh water that keeps an amount (a bucket, a waterskin) or a full watering can.
static func pours_into(who, held: String) -> bool:
	if held == "" or who.inventory.count(held) <= 0:
		return false
	if Items.holds(held) > 0:
		return Items.drink(held) > 0.0
	return Items.get_item(held).get("empties_to", "") != "" and Items.get_item(held).get("tool", "") == "can"


## `who` pours the water of the vessel `held` into `e` (takes_water), as much as it has room
## for (a watering can all its uses left, CATCH_FILL when full): an emptied vessel becomes its
## `empties_to`. False, told why, when it is full.
func _pour_in(who, e: Dictionary, held: String) -> bool:
	var room: float = Items.get_item(e.item).rain_water - float(e.water)
	if room < 1.0:
		who.nag("catch", "[the_barrel_is_full]" if is_drip(e) else "[the_waterer_is_full]")
		return false
	var slot := -1
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s != null and s[0] == held:
			slot = i
			break
	var s: Array = who.inventory.slots[slot]
	var keeps := Items.holds(held) > 0
	var uses: int = Inventory.Quality.durability(Items.get_item(held).get("durability", 0), Inventory.quality(s))
	var worn: int = s[2] if s.size() > 2 else 0
	var left: float = float(Inventory.water_left(s)) if keeps \
			else CATCH_FILL * (1.0 - float(worn) / uses if uses > 0 else 1.0)
	var poured := minf(left, room)
	if poured < 1.0:
		return false
	e.water = float(e.water) + poured
	water_changed.emit(e)
	if keeps and left - poured >= 1.0:
		who.inventory.set_water(slot, roundi(left - poured))
		return true
	who.inventory.use_slot(slot, 1)
	var empty: String = Items.get_item(held).get("empties_to", "")
	if empty != "" and not who.inventory.endless:
		Inventory.give_or_lay(who, empty, 1)
	return true


## `who` draws from well `e` with its `draws_with` item (empty or filled: what it
## `fills_to`) in the bag: drinks its fill and tops up every vessel of fresh water in the
## bag, the empty ones filled (as the rain does, Character._rain_into_bag; a watering
## can as at a lake). The well never runs dry. False, told why, when nothing was done.
func draw_from_well(who, e: Dictionary) -> bool:
	if not is_well(e) or not "vitals" in who:
		return false
	if not lets(who, e, "chests"):
		return false
	var bucket: String = Items.get_item(e.item).draws_with
	if who.inventory.count(bucket) <= 0 and who.inventory.count(Items.get_item(bucket).get("fills_to", "")) <= 0:
		who.nag("well", "[a_bucket_in_the_bag_is_needed_to_draw_water]")
		return false
	var done := false
	if who.vitals.drink(Vitals.MAX):
		who.note("drunk")
		done = true
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s == null:
			continue
		var full: String = s[0] if Items.holds(s[0]) > 0 and Items.drink(s[0]) > 0.0 else Items.get_item(s[0]).get("fills_to", "")
		if full == "" or full == s[0] and Inventory.water_left(s) >= Items.holds(full):
			continue
		if who.inventory.pour(i, full, 1 << 20) > 0:
			done = true
	if not done:
		who.nag("not_thirsty", "[not_thirsty_and_every_vessel_is_full]")
	return done


## How many seconds of its fuel fire `e` burns a second out of the wind: 1, less with bellows
## beside it (a forge's), which make it last longer.
func _fuel_rate(e: Dictionary) -> float:
	var blower := blower_of(e)
	return 1.0 if blower.is_empty() else float(blower.bellows.fuel)


## The seconds fire `e` burns on with the fuel it holds, out of the wind and the rain; INF for one that
## burns for ever.
func burns_on(e: Dictionary) -> float:
	return e.fuel / _fuel_rate(e) if Items.get_item(e.item).fire.most > 0.0 else INF


func _burn_fire(e: Dictionary, delta: float, rain: float, wind := 0.0) -> void:
	if Items.get_item(e.item).fire.most <= 0.0:
		return
	var fan := clampf((wind - Body.WIND_FELT) / (Body.WIND_FULL - Body.WIND_FELT), 0.0, 1.0)
	if fan > 0.0 and (is_hearth(e) or not _in_rain(e)):
		fan = 0.0
	var was: float = e.fuel
	e.fuel = maxf(0.0, was - delta * _fuel_rate(e) * (1.0 + WIND_BURN * fan))
	if e.has("warm"):
		e.warm = minf(Items.get_item(e.item).fire.keeps_heat, e.warm + delta * STONE_TAKES)
	var share := _rain_share(e)
	if rain * share >= RAIN_HEAVY and _in_rain(e):
		# In the thick of a front it goes out as much sooner.
		e.wet += delta * (1.0 + WIND_WET * fan) * maxf(share, 1.0)
	else:
		e.wet = maxf(0.0, e.wet - delta)
	if e.fuel <= 0.0 or e.wet >= RAIN_OUT:
		e.wet = 0.0
		put_out(e)
		fuel_changed.emit(e)
		if e.fuel <= 0.0:
			burnt_down.emit(e)
	elif floori(e.fuel / FUEL_TELL) != floori(was / FUEL_TELL):
		fuel_changed.emit(e)


## The stone of hearth `e` gone out gives the heat it took in back for `delta` seconds (stone_warmth), told as its fuel
## is while it burns.
func _cool_stone(e: Dictionary, delta: float) -> void:
	var was: float = e.warm
	e.warm = maxf(0.0, was - delta)
	if e.warm <= 0.0 or floori(e.warm / FUEL_TELL) != floori(was / FUEL_TELL):
		fuel_changed.emit(e)
