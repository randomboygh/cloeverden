extends RefCounted
## The first part of the yard (yard.gd is the last and tells how the tame animals that are kept
## live): whether one is kept, its food and its water, the land round it that feeds it, how well it
## does by them and what the players are told of it. The chain: yard_base ← yard_flock ← yard; a part
## calls only itself and the parts before it.
##
## A kept animal eats its species' `eats` portions of its `tame_food` a game day. Told to stay
## (Animal.stay), it lives off what lies within REACH of that spot: the food of the feeders set down
## there (an item's `feeder`, a store) and the water of the rain catchers (an item's `rain_water`: a
## waterer, a barrel) or open fresh water. A share of its food (its species' `grazes`) it finds itself
## outside winter, as much as there is grass round it. It carries a day of each (Animal.food, drink: the
## days it still has enough for) and goes for more at PECKISH.
## With nothing to eat it gives nothing, and one whose species `starves_days` dies after so many days of it
## (thirst alone never kills). Only the days one of its owner's team is in the world count (attended): a server
## goes on with nobody in it, and a night away is half a week there. Its owner is told STARVING days before.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PlacedScript := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Natures := preload("res://src/shared/content/natures.gd")

const CELL := WorldData.CELL
## Seconds between two looks at an animal of the yard.
const EVERY := 2.0
## How far from the spot an animal stays at its feeder and its water may stand (world units).
const REACH := 6.0
## The days of food and of water an animal carries at most, and at how many left it goes for more.
const CARRIES := 1.0
const PECKISH := 0.5
## At how many days of food or water left the animal is marked as wanting it (needs).
const WANTS := 0.25
## For how many days a stroke is remembered, and how much faster what it gives grows then.
const STROKED_DAYS := 1.0
const STROKED_PACE := 1.2
## How many days before it dies of hunger the owner of an animal is told, at most once in WARN_EVERY days.
const STARVING := 2.0
const WARN_EVERY := 1.0
## How much slower it grows the day after a night in the open (Animal.rough).
const ROUGH_PACE := 0.5
## The longest stretch of days lived at one go (live), and the most a look makes up for.
const SLICE := 0.25
const DAYS_MOST := 30.0
## Seconds an animal seen by someone walks to its feeder or water before it is served where it
## stands (a fence in the way), and how near (world units) counts as there.
const COMES := 12.0
const THERE := 0.4
## A look that makes up for more days than this (a night slept through) waits for no one's walk.
const NO_WALK := 0.05
## Days the look of the land round an animal holds (its grass, its water); the cells to each
## side looked at and between two of them; the share of them in grass that feeds it whole.
const LAND_DAYS := 1.0
const LAND_CELLS := 8
const LAND_STEP := 2
const GRASS_FULL := 0.5

## The keeping of tame animal `a` changed in a way that is shown (its food, its water, what it wants,
## what it gives ready, whose it is, whether it stays): told to the players near (PlayerLink).
signal changed(a)
## The water in thing `e` changed (an animal drank): as Placed.water_changed.
signal drunk(e: Dictionary)
## Something of an animal's lies on the ground in chunk `key`: as WorldActions.drops_changed.
signal dropped(key: Vector2i)

var world
var placed
var clock
var wildlife
## The players' deeds (WorldActions), asked whether water is fresh.
var actions
var _rng := Dice.fresh()
## What each tame animal was last told as (tell), by its id.
var _told := {}
## When each owner was last told that an animal of theirs starves (days of the clock).
var _warned := {}


## Whether animal `a` is kept in a yard: a tame one whose species `eats`.
static func kept(a) -> bool:
	return a.owner >= 0 and float(AiRules.SPECIES[a.kind].get("eats", 0.0)) > 0.0


## Whether animal `a` is a tame one its owner tends (its species has `tame_food`): the players near are
## told how it is (changed), kept in a yard or not.
static func tended(a) -> bool:
	return a.owner >= 0 and not AiRules.SPECIES[a.kind].tame_food.is_empty()


## Whether the players near are told how animal `a` is: a tended one, or a wild one that begins to trust people (Bonds).
static func told_of(a) -> bool:
	return tended(a) or (a.trust > 0.0 and Bonds.tameable(a))


## Whether thing `e` is a feeder (its item's `feeder`).
static func is_feeder(e: Dictionary) -> bool:
	return e.get("items") != null and Items.get_item(e.get("item", "")).get("feeder", false)


## The days of food an animal of species `spec` carries when full: a portion eaten at PECKISH is
## not wasted, however long it lasts.
static func full(spec: Dictionary) -> float:
	return maxf(CARRIES, PECKISH + 1.0 / float(spec.eats))


## The share of its food kept animal `a` finds itself now (Animal.pasture, none in winter).
func finds(a) -> float:
	return float(AiRules.SPECIES[a.kind].get("grazes", 0.0)) * a.pasture * (0.0 if clock.season == clock.WINTER else 1.0)


## How fast what animal `a` gives grows (1: looked after) at the moment `at` (days; now by default): not at
## all hungry or thirsty, faster for a while after it was stroked, slower after a night in the open; a friend faster, and by
## its nature (Bonds.gives).
func pace_of(a, at := INF) -> float:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if a.food <= 0.0 or (float(spec.get("drinks", 0.0)) > 0.0 and a.drink <= 0.0):
		return 0.0
	var pace := STROKED_PACE if minf(at, clock.now()) - a.stroked_at < STROKED_DAYS else 1.0
	return pace * Bonds.gives(a) * (ROUGH_PACE if a.rough and spec.roost == "coop" else 1.0)


## What animal `a` wants most now: "food", "water", a "roof" over its head at night, to "heal" (a beaten dog,
## Dogs.lies), or "" for nothing.
static func needs(a) -> String:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if a.lies_till >= 0.0:
		return "heal"
	var dry: float = a.drink if float(spec.get("drinks", 0.0)) > 0.0 else INF
	if minf(a.food, dry) > WANTS:
		return "roof" if a.rough and spec.roost == "coop" else ""
	return "water" if dry < a.food else "food"


## `portions` of its food go into animal `a` (out of a hand, ActionsTame.tend; out of a feeder).
func feed(a, portions := 1) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	a.fed_at = clock.now()
	if float(spec.get("eats", 0.0)) > 0.0:
		a.food = minf(a.food + portions / float(spec.eats), full(spec))
	tell(a)


## Someone stroked animal `a`: it gives faster for STROKED_DAYS.
func stroke(a) -> void:
	a.stroked_at = clock.now()
	tell(a)


## Peckish, animal `a` eats out of a feeder near where it stays that has its food.
func _eat(a, spec: Dictionary, walks: bool) -> void:
	if a.food > PECKISH or not a.stay.is_finite() or placed == null:
		return
	var best := {}
	var food := ""
	var best_d := INF
	for e: Dictionary in placed.feeders:
		var d := _off(a.stay, e)
		if d > REACH or d >= best_d:
			continue
		for id: String in spec.tame_food:
			if e.items.count(id) > 0:
				best = e
				food = id
				best_d = d
				break
	if best.is_empty() or (walks and not _comes(a, best)):
		return
	while a.food <= PECKISH and best.items.remove(food, 1) > 0:
		feed(a)


## Thirsty, animal `a` drinks: open fresh water near where it stays, or a rain catcher there.
func _drink(a, spec: Dictionary, walks: bool) -> void:
	var day := float(spec.get("drinks", 0.0))
	# As much as it drinks at once lasts it `dry_days`: a camel comes seldom and drinks for all of them.
	day *= float(spec.get("dry_days", 1.0))
	if day <= 0.0 or a.drink > PECKISH:
		return
	if a.by_water:
		a.drink = CARRIES
		return
	if not a.stay.is_finite() or placed == null:
		return
	var best := {}
	var best_d := INF
	for e: Dictionary in placed.catchers:
		var d := _off(a.stay, e)
		if d <= REACH and d < best_d and float(e.water) >= day * PECKISH * 0.5:
			best = e
			best_d = d
	if best.is_empty() or (walks and not _comes(a, best)):
		return
	var took := minf(float(best.water), (CARRIES - a.drink) * day)
	best.water = float(best.water) - took
	a.drink += took / day
	drunk.emit(best)


## Whether animal `a`, which the players see, has come to thing `e` it goes to eat or drink at, to lay or to
## sleep (or has walked long enough); sent there otherwise, once it is through with where it goes now.
func _comes(a, e: Dictionary) -> bool:
	return _comes_to(a, _beside(e, a.pos, a.radius), e.cell)


## As _comes, to the point `at` (world units) of the place at `cell`, or as `near` it as that, in `seconds` at most.
func _comes_to(a, at: Vector3, cell: Vector3i, seconds := COMES, near := THERE) -> bool:
	if a.going.is_finite() and a.going_to != cell and a.going_left > 0.0:
		return false
	if not a.going.is_finite() or a.going_to != cell:
		a.going = at
		a.going_to = cell
		a.going_left = seconds
		a.idle = 0.0
		return false
	if a.going_left > 0.0 and Vector2(a.pos.x - a.going.x, a.pos.z - a.going.z).length() > near:
		return false
	a.going = Vector3.INF
	a.idle = 2.0
	a.target = a.pos
	return true


## How far (world units over the ground) thing `e` stands from `at`: INF on another storey.
static func _off(at: Vector3, e: Dictionary) -> float:
	var c := PlacedScript.center(e)
	if absf(e.cell.y * CELL - at.y) > 2.0:
		return INF
	return Vector2(c.x - at.x, c.z - at.z).length()


## The point beside thing `e` nearest to point `at` for a body `radius` wide each way, where an animal stands to
## eat out of it.
static func _beside(e: Dictionary, at: Vector3, radius: float) -> Vector3:
	var c := PlacedScript.center(e)
	var half: float = PlacedScript.size_of(e.item) * 0.5 * CELL + radius
	var off := Vector2(at.x - c.x, at.z - c.z)
	var most := maxf(absf(off.x), absf(off.y))
	off = Vector2(0.0, half) if most < 0.01 else off / most * half
	return Vector3(c.x + off.x, at.y, c.z + off.y)


## Whether the land at world point `at` is in memory.
func _known(at: Vector3) -> bool:
	return world != null and world.chunk_at(floori(at.x / CELL), floori(at.z / CELL)) != null


## Tells the owner of animal `a` a line, when they are in the world.
func _tell_owner(a, line: String) -> void:
	var owner = wildlife.owner_of(a)
	if owner != null and owner.has_method("say"):
		owner.say(line)


## Whether anyone who may look after animal `a` is in the world: its owner or one of their team.
func attended(a) -> bool:
	for who in wildlife.people:
		if _together(int(who.get("id") if "id" in who else 0), a.owner):
			return true
	return false


## Kept animal `a` went `days` more with nothing in it: true when it was the last it could bear (see the top).
func _starves(a, spec: Dictionary, days: float) -> bool:
	var most := float(spec.get("starves_days", 0.0))
	if a.food > 0.0 or most <= 0.0:
		a.hungry = 0.0
		return false
	if not attended(a):
		return false
	a.hungry += days
	if a.hungry >= most:
		return true
	if a.hungry >= most - STARVING and clock.now() - float(_warned.get(a.owner, -INF)) >= WARN_EVERY:
		_warned[a.owner] = clock.now()
		_tell_owner(a, Lang.line("[starving_in_the_yard]", [Bonds.called(a)]))
	return false


## In how many days kept animal `a` dies of hunger, once its owner is warned of it (STARVING); -1 while it does not.
static func dies_in(a) -> float:
	var most := float(AiRules.SPECIES[a.kind].get("starves_days", 0.0))
	return maxf(0.0, most - a.hungry) if most > 0.0 and a.food <= 0.0 and a.hungry >= most - STARVING else -1.0


## Whether players `a` and `b` (their numbers) are one, or of one team: their animals keep together.
func _together(a: int, b: int) -> bool:
	return a == b or (actions != null and actions.territory != null and actions.territory.teams != null \
			and actions.territory.teams.together(a, b))


## Looks at the land round where animal `a` stays once in LAND_DAYS, when it is in memory: how
## much of it is grass (Animal.pasture) and whether there is open fresh water (by_water).
func _look_round(a) -> void:
	var now: float = clock.now()
	if now - a.land_at < LAND_DAYS or world == null:
		return
	var at: Vector3 = a.stay if a.stay.is_finite() else a.pos
	var cx := floori(at.x / CELL)
	var cz := floori(at.z / CELL)
	if world.chunk_at(cx, cz) == null:
		return
	a.land_at = now
	var seen := 0
	var grass := 0
	a.by_water = false
	for dz in range(-LAND_CELLS, LAND_CELLS + 1, LAND_STEP):
		for dx in range(-LAND_CELLS, LAND_CELLS + 1, LAND_STEP):
			var x := cx + dx
			var z := cz + dz
			if world.chunk_at(x, z) == null:
				continue
			seen += 1
			var y: int = world.surface_y(x, z)
			if y > 0 and world.get_cell(x, y - 1, z) == Mat.GRASS:
				grass += 1
			elif y == -1 and not a.by_water:
				var top := WorldData.top_level(world.water_col(x, z)) + 1
				a.by_water = absf(top * CELL - at.y) <= 2.0 and (actions == null \
						or actions.fresh_water(Vector3((x + 0.5) * CELL, top * CELL, (z + 0.5) * CELL)))
	a.pasture = clampf(float(grass) / maxi(1, seen) / GRASS_FULL, 0.0, 1.0)


## How tame animal `a` is shown (Protocol.TAME): [its food and its water, the shares of what it carries in
## tenths (-1: it needs none), what it wants (needs), whether it was stroked lately, how far what it gives
## has grown in tenths: its wool or its milk, its next egg, a young one itself (-1 for one that gives nothing), how far
## the eggs it sits on are brooded or its next young one is carried in tenths (-1: neither), in how many days it dies of
## hunger (-1: it has something in it, or bears any hunger), what it wears or has in its beak (Tack.look), what binds it to its owner
## (Bonds.shown)].
func shown(a) -> Array:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var gives := -1.0
	if AiRules.grown(spec) != "":
		gives = maxf(0.0, clock.now() - a.shorn_at) / AiRules.grown_days(spec)
	elif not spec.grows_to.is_empty():
		gives = a.good / float(spec.grows_days)
	elif spec.lays != "":
		gives = 1.0 if a.due else fposmod(a.good / float(spec.lays_days), 1.0)
	if not kept(a):
		return [-1, -1, "", false, tenths(gives), -1, -1, Tack.look(a), Bonds.shown(a)]
	return [ceili(a.food / full(spec) * 10.0), ceili(a.drink / CARRIES * 10.0) if float(spec.get("drinks", 0.0)) > 0.0 else -1,
		needs(a), clock.now() - a.stroked_at < STROKED_DAYS, tenths(gives),
		tenths(a.brooded / float(spec.broods_days)) if a.brood != null else (tenths(a.bears / float(spec.bears_days)) if a.bears > 0.0 else -1),
		ceili(float(spec.starves_days) - a.hungry) if a.food <= 0.0 and float(spec.get("starves_days", 0.0)) > 0.0 else -1,
		Tack.look(a), Bonds.shown(a)]


## Share `x` (0..1, more is the whole) in whole tenths, -1 for one below none.
static func tenths(x: float) -> int:
	return -1 if x < 0.0 else floori(minf(x, 1.0) * 10.0 + 0.001)


## Tells (changed) when tame animal `a` is shown otherwise than when it was last told, or is another's, or
## was told to stay or to follow; its owner's name is kept as they go by now.
func tell(a) -> void:
	var owner = wildlife.owner_of(a) if wildlife != null else null
	if owner != null and "player_name" in owner and owner.player_name != "":
		a.owner_name = owner.player_name
	var now := shown(a) + [a.owner, a.owner_name, a.stay.is_finite()]
	if _told.get(a.id) == now:
		return
	_told[a.id] = now
	changed.emit(a)
