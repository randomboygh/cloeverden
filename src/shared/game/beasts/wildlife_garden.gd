extends "res://src/shared/game/beasts/wildlife_caves.gd"
## Wildlife, the guests of a garden (decision 401, backlog 2аг line 14; Gardens says who settles where; docs/systems/wildlife/gardens.md):
## how one with an Animal.garden lives. A flyer goes from one plant it likes to another and sits on it (Gardens.spots), a walker goes
## about among them and sleeps by one; by night a walker that eats meat goes for the mice near.
## Nobody hurts a guest: a walker struck or frightened curls up, and no beast hunts one, and none fears one either. They let people nearer than the wild ones do.

const Gardens := preload("res://src/shared/game/beasts/gardens.gd")

## How much nearer than a wild one of its kind a guest lets people come.
const GUEST_NOTICE := 0.3
## The seconds a guest stays at a plant, from and to, one that sits still (a butterfly) that many times as long.
const VISITS := Vector2(4.0, 12.0)
const FLUTTERS := 0.5
## How far from its plant a walker stands (world units), and how near it has come to it.
const BY_PLANT := 0.7
const CAME := 0.3
## How many plants are tried for one that is free, and how near (world units) to it another one takes it.
const SPOT_TRIES := 4
const SPOT_TAKEN := 0.3
## The mice: from how far (world units) one goes for them and never farther than that from the middle of its garden, how many
## times its speed it runs, how near it catches.
const MICE_FROM := 10.0
const MICE_PACE := 1.8
const MICE_CATCH := 0.5
## The seconds one curled up stays so.
const CURLED := 5.0

## A guest was caught (a butterfly in a net).
signal guest_taken(a: Animal)


## Whether `a` lives in a garden.
static func is_guest(a: Animal) -> bool:
	return not a.garden.is_empty()


## A guest of kind `kind` and look `tint` comes to live in garden `g`: to its plants where nobody sees them, else a flyer from the
## air out of sight and a walker from the ground there. Null when there is no room for it now.
func settle_guest(g: Dictionary, kind: String, tint: int) -> Animal:
	var spec: Dictionary = AiRules.SPECIES[kind]
	var spot: Variant = _spot_for(g, kind, tint)
	if spot == null:
		return null
	var at: Vector3 = spot
	if _seen_from(at):
		var way: Variant = _from_afar(spec, at)
		if way == null:
			return null
		at = way
	elif not spec.flies:
		at.y = _floor(spec, at.x, at.z)
	var a := _add(kind, at, tint)
	a.garden = g
	a.hunger = 0.0
	if spec.flies and at != spot:
		a.target = spot
		_lift_off(a)
	else:
		a.target = at
		a.perched = spec.flies and at.y > _floor(spec, at.x, at.z) + 0.3
	return a


## A place out of sight a guest of species `spec` comes to `at` from, null for none.
func _from_afar(spec: Dictionary, at: Vector3) -> Variant:
	for i in Gardens.COMES_TRIES:
		var way := Vector2.from_angle(_garden_dice.randf() * TAU) * _garden_dice.randf_range(Gardens.COMES_FROM.x, Gardens.COMES_FROM.y)
		var from := Vector3(at.x + way.x, at.y, at.z + way.y)
		if world.chunk_at(floori(from.x / CELL), floori(from.z / CELL)) == null or _seen_from(from):
			continue
		if spec.flies:
			from.y = _canopy(from.x, from.z) + CRUISE
			return from
		from.y = _floor(spec, from.x, from.z)
		if from.y > 0.0:
			return from
	return null


## A plant of garden `g` for one of `kind` and look `tint` (Gardens.spots_for), by chance one that nobody else of the garden is at
## or on the way to; null for none.
func _spot_for(g: Dictionary, kind: String, tint: int) -> Variant:
	var spots: Array = Gardens.spots_for(g, kind, tint)
	if spots.is_empty():
		return null
	var spot: Vector3
	for i in SPOT_TRIES:
		spot = spots[_garden_dice.randi() % spots.size()]
		var free := true
		for other: String in g.guests:
			for o: Animal in _kin().get(other, []):
				if is_same(o.garden, g) and o.target.distance_to(spot) < SPOT_TAKEN:
					free = false
		if free:
			break
	return spot


## Its own dice, taken with the first guest: a world with no garden rolls as it did.
var _garden_dice: RandomNumberGenerator:
	get:
		if _garden_dice == null:
			_garden_dice = Dice.fresh()
		return _garden_dice


## Guest `a` lives in no garden any more: it goes, and is out of the world once nobody sees it (Gardens.step).
func leave_garden(a: Animal) -> void:
	a.garden = {}
	a.idle = 0.0
	if AiRules.SPECIES[a.kind].flies:
		var way := Vector2.from_angle(_garden_dice.randf() * TAU) * NEAR
		a.target = Vector3(a.pos.x + way.x, a.pos.y, a.pos.z + way.y)
		a.target.y = _canopy(a.target.x, a.target.z)
		_lift_off(a)


## What a guest awake and in peace does.
func _own_way(a: Animal, spec: Dictionary) -> bool:
	if not is_guest(a):
		return super(a, spec)
	if not spec.flies and _goes_for_mice(a, spec):
		return true
	a.state = "wander"
	a.cause = "garden"
	if a.flying or a.idle > 0.0:
		return true
	var still := a.perched or a.pos.distance_to(a.target) < CAME
	if spec.flies or still or a.strolls <= 0.0:
		var to: Variant = _spot_for(a.garden, a.kind, a.tint)
		if to == null:
			a.target = a.pos
			return true
		a.idle = _garden_dice.randf_range(VISITS.x, VISITS.y) * (FLUTTERS if sits_still(spec) else 1.0)
		if spec.flies:
			a.target = to
			_lift_off(a)
		else:
			a.target = _stands_by(a, spec, to)
			a.strolls = VISITS.y * 2.0
	return true


## The ground by plant `at` where walker `a` stands, where it is when there is none.
func _stands_by(a: Animal, spec: Dictionary, at: Vector3) -> Vector3:
	var way := Vector2.from_angle(_garden_dice.randf() * TAU) * BY_PLANT
	var y := _floor(spec, at.x + way.x, at.z + way.y)
	return a.pos if y <= 0.0 else Vector3(at.x + way.x, y, at.z + way.y)


## A walker goes to one of its plants at the hour it sleeps, and sleeps there.
func _goes_home(a: Animal, spec: Dictionary) -> bool:
	if not is_guest(a) or spec.flies or AiRules.is_active(a.kind, _daylight):
		return super(a, spec)
	var near := INF
	var to := a.pos
	for s: Vector3 in Gardens.spots_for(a.garden, a.kind, a.tint):
		var d := _flat(s, a.pos)
		if d < near:
			near = d
			to = s
	if near == INF or near < BY_PLANT + CAME or a.strolls <= 0.0 and a.state == "wander":
		return false
	if a.state == "rest":
		a.strolls = VISITS.y * 2.0
	a.state = "wander"
	a.cause = "garden"
	a.idle = 0.0
	a.target = Vector3(to.x, a.pos.y, to.z)
	return true


## Guest `a` runs up to the nearest mouse near and eats it; false with none about.
func _goes_for_mice(a: Animal, spec: Dictionary) -> bool:
	if not "meat" in spec.diet or AiRules.NIBBLERS.is_empty():
		return false
	var best: Animal = null
	var best_d := MICE_FROM
	var middle := Vector3(a.garden.cell) * CELL
	for kind: String in AiRules.NIBBLERS:
		for o: Animal in _kin().get(kind, []):
			var d := _flat(o.pos, a.pos)
			if not o.gone and d < best_d and absf(o.pos.y - a.pos.y) < 1.5 and _flat(o.pos, middle) < MICE_FROM:
				best = o
				best_d = d
	if best == null:
		return false
	a.idle = 0.0
	a.cause = "mouse"
	a.think = minf(a.think, WAY_THINK)
	if best_d < MICE_CATCH:
		_remove(best)
		a.hunger = 0.0
		a.state = "wander"
		a.target = a.pos
		a.idle = VISITS.x
		return true
	a.state = "heel"
	a.pace = MICE_PACE
	a.target = Vector3(best.pos.x, a.pos.y, best.pos.z)
	return true


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	super(a, spec, dt)
	if is_guest(a):
		a.strolls = maxf(0.0, a.strolls - dt)
		# It finds its food and its water among the plants.
		a.hunger = minf(a.hunger, 0.3)
		a.thirst = 0.0


func notice(a: Animal, sight: float, who) -> float:
	return super(a, sight, who) * (GUEST_NOTICE if is_guest(a) else 1.0)


## A guest on foot curls up where it is, from whatever frightens it but a fire.
func _freezes(a: Animal, spec: Dictionary, d: float, what: String) -> bool:
	if not is_guest(a) or spec.flies or what == "fire":
		return super(a, spec, d, what)
	_curl(a, what)
	return true


func _curl(a: Animal, what: String) -> void:
	a.state = "freeze"
	a.cause = what
	a.idle = CURLED
	a.target = a.pos
	a.vel = Vector2.ZERO


func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if not is_guest(a):
		return super(a, power, from, by, lands)
	if a.gone:
		return false
	if AiRules.SPECIES[a.kind].flies:
		a.hurt = HURT_FLEE
		a.hurt_from = from
		a.idle = 0.0
		a.think = clampf(lands, 0.0, LANDS_MOST)
	else:
		_curl(a, "hurt")
	return false


func take(a: Animal) -> void:
	if a.gone or not is_guest(a):
		super(a)
		return
	# Not one of the land's: none of the wild is the fewer for it.
	guest_taken.emit(a)
	_remove(a)


## The guests are none of the wild ones a land has its share of.
func _count_near(kind: String, around: Vector3) -> int:
	var n := super(kind, around)
	for a: Animal in _kin().get(kind, []):
		if is_guest(a) and a.owner < 0 and a.run == "" and _within(a.pos, around, ROAM):
			n -= 1
	return n


func _thin(kind: String, n: int, around: Vector3) -> void:
	for a: Animal in animals.duplicate():
		if n <= 0:
			return
		if a.kind == kind and not is_guest(a) and not a.near and a.owner < 0 and a.run == "" and a.den == null and _within(a.pos, around, ROAM):
			_remove(a)
			n -= 1
