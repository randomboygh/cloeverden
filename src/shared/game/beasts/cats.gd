extends RefCounted
## The house cats and the mice (decision 401, backlog 2аг line 6; how a cat moves and hunts is WildlifeCats', what a mouse eats
## WildlifeForage's; docs/systems/wildlife/cats.md):
##
## The mice (wild kinds that `nibble`) come by night, while a player near is awake, to the ripe beds under the open sky and to
## the feeders with something in them, on average once in VISIT_DAYS days of darkness for a player, at most MOST at a time;
## each eats a little and runs off, and is gone out of sight. Things in chests they never touch.
##
## A cat struck and hidden (Animal.leaves "heal", back_at) comes home whole: to where it stays, or to its owner.
##
## A player asleep on a bed with a cat of theirs or their team's on it has a longer rested morning (Vitals.purred).
## A rule of the server, a step of the session.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Seconds between two looks.
const LOOK := 1.0
## The days of darkness that go by on average between two visits of a mouse to one player's food, how near them it is (world
## units), and how many mice may be about there.
const VISIT_DAYS := 0.09
const FOOD_NEAR := 18.0
const MOST := 3
## How near its food a mouse comes from at most, and how near a person at least (world units).
const COMES_FROM := 14.0
const OFF_PEOPLE := 9.0
## The seconds a mouse is about at most, and how long and how far it runs when it is done.
const ABOUT := 70.0
const RUNS_OFF := 4.0
const GONE_AT := 11.0
## From how far (world units) a cat that hid comes home; how many places are tried for it, as for a mouse.
const BACK_FROM := Vector2(9.0, 14.0)
const TRIES := 16

var world
var clock
var wildlife
var yard
var placed
## The deeds with the beds (ActionsFarm).
var farm
var _rng := Dice.fresh()
var _look := 0.0
## The mice about: the mouse -> the seconds left to it.
var _mice := {}
## The night (its number) each player was last told of the mice, by their number.
var _told := {}


func step(seconds: float) -> void:
	if wildlife == null or clock == null:
		return
	_look -= seconds
	if _look > 0.0:
		return
	var gone := LOOK - _look
	_look = LOOK
	_step_mice(gone)
	for a in wildlife.housed.duplicate():
		if a.leaves == "heal" and a.coop == null and AiRules.SPECIES[a.kind].homely and clock.now() >= a.back_at:
			_comes_back(a)
	if not AiRules.HOMELY.is_empty():
		_purr()


# --- The mice ----------------------------------------------------------------

func _step_mice(seconds: float) -> void:
	for m in _mice.keys():
		_mice[m] -= seconds
		if m.gone:
			_mice.erase(m)
		elif m.fare == null and m.full > 0.0 or _mice[m] <= 0.0 or clock.day_part() != "night":
			_runs_off(m)
	if AiRules.NIBBLERS.is_empty() or clock.day_part() != "night":
		return
	var chance := 1.0 - exp(-clock.days(seconds) / VISIT_DAYS)
	for who in wildlife.people:
		if who.is_dead() or who.has_method("asleep") and who.asleep() or _rng.randf() >= chance:
			continue
		if _mice.keys().filter(func(m) -> bool: return m.pos.distance_to(who.position) < FOOD_NEAR * 2.0).size() < MOST:
			var at: Variant = food_near(who.position)
			if at != null:
				call_mouse(at)


## The point (world units) of food for the mice near `at`: a feeder with something in it or a ripe bed, null for none.
func food_near(at: Vector3) -> Variant:
	var best: Variant = null
	var best_d := FOOD_NEAR
	if placed != null:
		for e: Dictionary in placed.feeders:
			var c: Vector3 = Placed.center(e)
			if c.distance_to(at) < best_d and wildlife.in_crib(e) != "":
				best = c
				best_d = c.distance_to(at)
	if farm != null and (best == null or _rng.randf() < 0.5):
		var bed: Variant = farm.bird_bed(at, FOOD_NEAR, func(_cell: Vector3i) -> bool: return false)
		if bed != null:
			best = (Vector3(bed) + Vector3(0.5, 1.0, 0.5)) * CELL
	return best


## A mouse comes to the food at `at`: that one, null with no room for it.
func call_mouse(at: Vector3) -> Variant:
	var kind: String = AiRules.NIBBLERS.keys()[_rng.randi() % AiRules.NIBBLERS.size()]
	var from: Variant = _hole(AiRules.SPECIES[kind], at)
	if from == null:
		return null
	var m = wildlife._add(kind, from)
	m.sniff = 0.0
	m.full = 0.0
	m.think = 0.0
	_mice[m] = ABOUT
	return m


## Where a mouse of species `spec` comes to `at` from: any ground off the people, null for none.
func _hole(spec: Dictionary, at: Vector3) -> Variant:
	for i in TRIES:
		var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(COMES_FROM * 0.5, COMES_FROM)
		var from := Vector3(at.x + way.x, at.y, at.z + way.y)
		if not _known(from) or wildlife._near_people(from, OFF_PEOPLE):
			continue
		from.y = wildlife.walked(spec, from.x, from.z)
		if from.y > 0.0 and absf(from.y - at.y) < 3.0:
			return from
	return null


## Mouse `m` is done: it runs off from the people and is out of the world once it is far from them or out of sight.
func _runs_off(m) -> void:
	var near: Variant = null
	var off := INF
	for who in wildlife.people:
		var d: float = who.position.distance_to(m.pos)
		if d < off:
			off = d
			near = who
	if not m.near or off > GONE_AT and _mice[m] < ABOUT - 5.0 or _mice[m] < -20.0:
		_mice.erase(m)
		wildlife.send_off(m)
		return
	if m.hurt <= 1.0:
		m.hurt = RUNS_OFF
		m.hurt_from = near.position if near != null else m.pos + Vector3(1.0, 0.0, 0.0)
		m.think = 0.0


## Mouse `m` ate at a bed or a feeder (Wildlife.nibbled): the players near are told of the mice, once a night.
func nibbled(m) -> void:
	var night := floori(clock.now() + 0.5)
	for who in wildlife.people:
		var id: int = who.id if "id" in who else 0
		if who.position.distance_to(m.pos) < FOOD_NEAR and _told.get(id, -1) != night and who.has_method("say"):
			_told[id] = night
			who.say("[mice_at_the_food]")


# --- The cats ----------------------------------------------------------------

## Cat `a` that hid is whole and on its way home, once the land there is in memory.
func _comes_back(a) -> void:
	var owner: Variant = wildlife.owner_of(a)
	var home: Vector3 = a.stay if a.stay.is_finite() else owner.position if owner != null and not owner.is_dead() else Vector3.INF
	if not home.is_finite() or not _known(home):
		return
	a.pos = home
	var from := home
	for i in TRIES:
		var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(BACK_FROM.x, BACK_FROM.y)
		var at := Vector3(home.x + way.x, home.y, home.z + way.y)
		if not _known(at):
			continue
		var y: float = wildlife.stands(a, at.x, at.z, home.y)
		if y > 0.0 and absf(y - home.y) < 1.5:
			from = Vector3(at.x, y, at.z)
			break
	a.leaves = ""
	a.back_at = -1.0
	a.health = int(AiRules.SPECIES[a.kind].health)
	wildlife.let_out(a, from)
	if yard != null:
		yard.tell(a)
	if owner != null and owner.has_method("say"):
		owner.say(Lang.line("[companion_is_back]", [Bonds.called(a)]))


## The sleepers with a cat of theirs on the bed have it by them (Vitals.purred).
func _purr() -> void:
	for who in wildlife.people:
		if not who.has_method("asleep") or not who.asleep() or who.vitals.purred:
			continue
		var bed: Dictionary = placed.bed_under(who.position) if placed != null else {}
		if bed.is_empty():
			continue
		for a in wildlife.animals:
			if a.lies_on.is_finite() and a.cause == "bed" and wildlife._with(a.owner, wildlife._number(who)) and is_same(placed.bed_under(a.pos), bed):
				who.vitals.purred = true
				break


## Cat `a` laid a mouse down by its owner (Wildlife.brought).
func brought(a) -> void:
	var owner: Variant = wildlife.owner_of(a)
	if owner != null and owner.has_method("say"):
		owner.say(Lang.line("[cat_brings_a_mouse]", [Bonds.called(a)]))


func _known(at: Vector3) -> bool:
	return world != null and world.chunk_at(floori(at.x / CELL), floori(at.z / CELL)) != null
