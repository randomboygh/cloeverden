extends "res://src/shared/game/hands/actions_catch.gd"
## Taking fish with a leister, a fish spear (late game, group Б item 6; the user's picks 2026-12-22: a tool of its own, not
## the thrown spear): the action button with one (a tool of class `leister`) in the hand, or a tap on the water with it,
## thrusts it at a fish in shallow water or up in a leap, the one nearest the spot tapped, else the nearest ahead
## (Fishing.leister_fish). It is taken as the points come down (step_thrusts, as a net's butterfly is), by the chance of its
## kind (`speared`: the salmon of the run goes by in a crowd and minds no one, others are hit less often) and by the skill of
## Fishing (Fishing.leister_chance), into the bag as off a rod (Fishing.land, _landed). Hit or missed, the fish round the
## thrust take fright and swim off, so an ordinary one is stalked (Character.quiet) and struck once. A thrust costs a
## swing's stamina; one at a fish wears the tool and teaches Fishing its time, one at water with none in it does neither.


## How far round a thrust the fish take fright (world units), and for how many seconds.
const LEISTER_SCARES := 1.6
const LEISTER_FRIGHT := 1.2
## The share of a thrust at which the points are in the water.
const LEISTER_LANDS := 0.5
## Seconds more till the next thrust, a fish taken off the points.
const LEISTER_OFF := 0.7
## The thrusts whose points are on their way to a fish: [who, the fish, seconds left till they are there, whether they hit].
var _thrusts: Array = []


## Whether the hand in use of `who` holds a leister.
static func leisters(who) -> bool:
	return Tools.spears_fish(Tools.of(who.held()))


## A thrust of the leister of `who` at the fish by world point `aim` (INF: ahead of them), or into the water there: the
## swing done, its "at" on the water's surface where the points come down, no farther than the tool's `reach`; one at a fish
## has its number in "fish", and "caught" when it hits. {"swing"} with no water in reach or no strength left.
func thrust(who, aim := Vector3.INF) -> Dictionary:
	var t: Dictionary = who.tool()
	var way := Vector2(who.facing_step()).normalized()
	var fish = null if wildlife == null else FishingScript.leister_fish(wildlife.animals, world, who.position, t.reach * CELL, way, aim)
	var at := _thrust_water(who, int(t.reach), way, aim) if fish == null else _surface(fish.pos)
	if not at.is_finite() or not who.act("swing", "fish"):
		return {"swing": IDLE_SWING}
	var swing := skilled(who, "fish", t.swing, 0.0 if fish == null else 1.0)
	var lands := swing * LEISTER_LANDS
	if fish != null:
		# Where it will be as the points come down.
		var ahead := _surface(_drawn_in(who, fish.pos + Vector3(fish.vel.x, 0.0, fish.vel.y) * lands, t.reach))
		at = ahead if ahead.is_finite() else at
	var done := _work(swing, "", at, Mat.WATER)
	if fish != null:
		who.use_tool()
		var sk = who.get("skills")
		var hits := Dice.unit() < FishingScript.leister_chance(fish, 1.0 if sk == null else sk.aim("fish"))
		_thrusts.append([who, fish, lands, hits])
		done.fish = fish.id
		if hits:
			done.caught = true
			done.swing += LEISTER_OFF
	_frighten(who, at, lands)
	return done


## The thrusts whose points come down after `seconds` more: the fish hit goes into the bag of the one thrusting, flying
## there as a thing picked up (`taken`), if it is there still and the bag has room for it.
func step_thrusts(seconds: float) -> void:
	for i in range(_thrusts.size() - 1, -1, -1):
		var n: Array = _thrusts[i]
		n[2] -= seconds
		if n[2] > 0.0:
			continue
		_thrusts.remove_at(i)
		var who = n[0]
		var fish = n[1]
		if wildlife == null or who.is_dead():
			continue
		if fish.gone or not n[3]:
			who.nag("bite", "[the_fish_dodged]")
			continue
		var r := FishingScript.land(who, fish, Dice.unit())
		if r.caught == "":
			who.nag("full", "[the_bag_is_full_the]")
			continue
		var from: Vector3 = fish.pos + Vector3(0.0, fish.lift, 0.0)
		wildlife.take(fish)
		taken.emit(r.caught, from, who)
		_landed(who, r)


## Where a thrust of `who` with no fish to go for meets the water: at `aim` within `reach` cells (at their end when it is less
## than half a cell past them), else the nearest open water ahead along `way`; INF for none, a word to them why.
func _thrust_water(who, reach: int, way: Vector2, aim: Vector3) -> Vector3:
	if aim.is_finite() and Vector2(aim.x - who.position.x, aim.z - who.position.z).length() > (reach + 0.5) * CELL:
		who.nag("far", "[too_far]")
		return Vector3.INF
	var at := water_ahead(who.position, way, reach) if not aim.is_finite() else _drawn_in(who, aim, reach)
	if not at.is_finite() or not world.water_open(floori(at.x / CELL), floori(at.z / CELL), who.feet().y):
		who.nag("fish", "[a_fish_spear_is_thrust]")
		return Vector3.INF
	if world.frozen_at(floori(at.x / CELL), floori(at.z / CELL)):
		who.nag("ice", "[the_water_is_frozen]")
		return Vector3.INF
	return _surface(at)


## World point `at` drawn in to `reach` cells from the feet of `who` over the ground.
static func _drawn_in(who, at: Vector3, reach: float) -> Vector3:
	var off := Vector2(at.x - who.position.x, at.z - who.position.z).limit_length(reach * CELL)
	return Vector3(who.position.x + off.x, at.y, who.position.z + off.y)


## The point of the water's surface over world point `at`, INF with no water there.
func _surface(at: Vector3) -> Vector3:
	var bits: int = world.water_col(floori(at.x / CELL), floori(at.z / CELL))
	if bits == 0:
		return Vector3.INF
	var top := WorldData.top_level(bits)
	return Vector3(at.x, (top + world.water_top(top)) * CELL, at.z)


## The fish round a thrust of `who` that comes down at `at` in `lands` seconds take fright then and swim off from them.
func _frighten(who, at: Vector3, lands: float) -> void:
	if wildlife == null:
		return
	for a in wildlife.animals:
		if a.gone or FishingScript.catch_of(a) == "" or Vector2(a.pos.x - at.x, a.pos.z - at.z).length() > LEISTER_SCARES:
			continue
		a.hurt = maxf(a.hurt, LEISTER_FRIGHT + lands)
		a.hurt_from = who.position
		a.think = lands
