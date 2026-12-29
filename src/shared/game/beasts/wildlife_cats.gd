extends "res://src/shared/game/beasts/wildlife_dog.gd"
## Wildlife, the house cat (decision 401, backlog 2аг line 6): how a tame one of a `homely` species lives (Cats has the mice, its
## coming home and what it does for a sleeper; docs/systems/wildlife/cats.md). It is won over as a wild cat, which `tames_to`
## another species (won_over).
##
## Told to stay it lives at home by itself, by the part of the day: at dusk it lies down by a burning fire near, at night on a
## bed, by day it walks about, washes and naps (_pastime). Called, it goes with its owner as a dog does, and lies down by them
## when they sleep. No fence and no door stops it.
## One that `mouses` leaves whatever it does for a mouse (a wild kind that `nibbles`) within so far: it runs up, creeps, crouches
## and springs, and carries the mouse to its owner.
## It never dies: struck, it runs off (Animal.leaves "heal"), hides, and Cats brings it back.

const CatWay := preload("res://src/shared/game/beasts/cat_way.gd")

## How far (world units) from the spot it stays at its fire and its bed may be.
const HOME_SPAN := 14.0
## How far from the middle of a fire it lies, how many places round one are tried, and how near two cats lie.
const BY_FIRE := 1.35
const FIRE_SIDES := 8
const CATS_APART := 0.55
## How near (world units) to the place it goes to it has come.
const COME := 0.2
## From how near (world units) it springs onto a bed, not walking through its side.
const HOPS_UP := 1.0
## Where on a bed the cats lie, in shares of its half size from its middle: at the feet, then beside the head.
const BED_SPOTS: Array[Vector2] = [Vector2(0.62, 0.95), Vector2(-0.62, 0.95)]
## How many times a day of the game it takes up another pastime.
const PASTIMES := 40.0
## The hunt: from how far it creeps and springs (world units), how fast it creeps, the seconds of its spring, how near it
## catches, and the seconds it runs after one.
const CREEPS := 3.5
const SPRINGS := 1.5
const CREEP_PACE := 0.3
const SPRING_TIME := 0.42
const CATCHES := 0.35
## From how far (world units) its owner is brought a mouse; farther, it is laid down at home.
const BRINGS := 32.0
const LAYS_BY := 1.0
## The seconds a struck one runs before it is out of sight wherever it is.
const BOLTS := 14.0
## The seconds it stands stroked.
const PETTED := 2.6

## Cat `a` caught mouse `mouse`.
signal caught(a: Animal, mouse: Animal)
## Cat `a` laid a mouse down by its owner.
signal brought(a: Animal)

## The cats whose way is looked for, one after another.
var _seeking: Array[Animal] = []


func step_fares() -> void:
	super()
	while not _seeking.is_empty():
		var a := _seeking[0]
		if a.gone or a.way == null or a.way.state != WayIn.LOOKING:
			_seeking.pop_front()
			continue
		a.way.look(FARE_LOOKS)
		return


## No fence and no door stops a cat of somebody's: it goes under the one and round the other.
func _floor_for(a: Animal, spec: Dictionary, x: float, z: float, from: float) -> float:
	if a.owner < 0 or not spec.homely:
		return super(a, spec, x, z, from)
	var y := _floor(spec, x, z)
	if y - from <= MAX_STEP:
		return y
	var under := _under_roof(x, z, from)
	return under if under > 0.0 else y


## Wild animal `a` is tame now and one of `kind` (its species' `tames_to`) from here on, of a look by chance: that one.
func won_over(a: Animal, kind: String) -> Animal:
	var at := a.pos
	var tame := _add(kind, at, _home_dice.randi() % looks(AiRules.SPECIES[kind]))
	tame.facing = a.facing
	tame.trust = a.trust
	_remove(a)
	return tame


func _dog(a: Animal, spec: Dictionary) -> void:
	if spec.homely:
		_cat(a, spec)
	else:
		super(a, spec)


## What cat `a` does (from _decide, which it never gets past).
func _cat(a: Animal, spec: Dictionary) -> void:
	if a.leaves == "heal":
		_bolt(a)
		return
	var owner: Variant = owner_of(a)
	if owner != null and owner.is_dead():
		owner = null
	if a.carries != "":
		_brings(a, owner)
		return
	if _mouses(a, spec, owner):
		return
	if clock != null and _now() - a.stroked_at < clock.days(PETTED) and not a.lies_on.is_finite():
		a.state = "wander"
		a.cause = "stroked"
		a.target = a.pos
		return
	if a.going.is_finite():
		_gets_up(a)
		_keep_by_owner(a)
		return
	if owner != null and not a.stay.is_finite():
		if owner.has_method("asleep") and owner.asleep() and _lies_on_bed(a, placed.bed_under(owner.position) if placed != null else {}):
			return
		_gets_up(a)
		_heel(a, spec, owner)
		return
	if _at_home(a, owner):
		return
	_gets_up(a)
	_pastime(a)


## Cat `a` at dusk by a fire, at night on a bed near where it stays: true while it lies there or is on its way.
func _at_home(a: Animal, owner) -> bool:
	if placed == null or clock == null or not a.stay.is_finite():
		return false
	match clock.day_part():
		"night":
			if owner != null and owner.has_method("asleep") and owner.asleep() and _flat(owner.position, a.stay) < HOME_SPAN \
					and _lies_on_bed(a, placed.bed_under(owner.position)):
				return true
			return _lies_on_bed(a, placed.nearest_bed(a.stay, HOME_SPAN / CELL)) or _lies_by_fire(a)
		"dusk":
			return _lies_by_fire(a)
	return false


## Cat `a` goes to bed `e` and lies down on it; false when it has no room for it or no way there.
func _lies_on_bed(a: Animal, e: Dictionary) -> bool:
	if e.is_empty():
		return false
	var top: Vector3 = placed.lying_spot(e)
	var half: float = Placed.size_of(e.item) * 0.5 * CELL
	for spot: Vector2 in BED_SPOTS:
		var at := top + Vector3(spot.x * half, 0.0, spot.y * half)
		if _taken(a, at):
			continue
		return _lies_at(a, Vector3(at.x, e.cell.y * CELL, at.z), at, "bed")
	return false


## Cat `a` goes to the nearest burning fire near where it stays and lies down by it.
func _lies_by_fire(a: Animal) -> bool:
	var best := {}
	var best_d := HOME_SPAN
	for e: Dictionary in placed.fires:
		if e.lit and absf(e.cell.y * CELL - a.stay.y) < 2.0:
			var d := _flat(Placed.center(e), a.stay)
			if d < best_d:
				best_d = d
				best = e
	if best.is_empty():
		return false
	if a.lies_on.is_finite() and a.cause == "fireside" and _flat(a.lies_on, Placed.center(best)) < BY_FIRE + CELL:
		return _lies_at(a, a.lies_on, a.lies_on, "fireside")
	var c := Placed.center(best)
	var y: float = best.cell.y * CELL
	for i in FIRE_SIDES:
		# The sides seen first: before the fire, then round it.
		var off := Vector2.DOWN.rotated((i + 1) / 2 * (1 if (i + a.id) % 2 == 0 else -1) * TAU / FIRE_SIDES) * BY_FIRE
		var at := Vector3(c.x + off.x, y, c.z + off.y)
		var on := stands(a, at.x, at.z, y)
		at.y = on
		if on > 0.0 and absf(on - y) < 0.3 and not _taken(a, at) and has_room(a, at) and _lies_at(a, at, at, "fireside"):
			return true
	return false


## Whether another cat lies at `at`.
func _taken(a: Animal, at: Vector3) -> bool:
	for o: Animal in animals:
		if o != a and o.lies_on.is_finite() and _flat(o.lies_on, at) < CATS_APART:
			return true
	return false


## Cat `a` goes to `foot` on the floor and lies down over it at `at`, `why`; false when there is no way there.
func _lies_at(a: Animal, foot: Vector3, at: Vector3, why: String) -> bool:
	if a.lies_on.is_finite():
		if _flat(a.lies_on, at) < CATS_APART and absf(a.pos.y - at.y) < 0.05:
			a.state = "rest"
			a.cause = why
			a.target = a.pos
			return true
		_gets_up(a)
	if not _goes_to(a, foot):
		return false
	a.cause = why
	var off := _flat(a.pos, foot)
	if off < COME or why == "bed" and off < HOPS_UP and walks_to(a, foot) > 0.0:
		a.lies_on = at
		a.foot_at = a.pos
		a.pos = at
		a.target = at
		a.vel = Vector2.ZERO
		a.way = null
		a.state = "rest"
	return true


## Cat `a` is on its feet, on the floor again.
func _gets_up(a: Animal) -> void:
	if not a.lies_on.is_finite():
		return
	a.lies_on = Vector3.INF
	a.pos = a.foot_at
	a.target = a.pos
	a.looked = Vector3(INF, 0.0, INF)
	a.idle = 0.0


## Cat `a` walks to `at`, straight or by a way looked for; false when there is none.
func _goes_to(a: Animal, at: Vector3, pace := TROT * 0.6) -> bool:
	a.idle = 0.0
	a.state = "heel"
	a.pace = pace
	if a.way != null and not a.way.leads_to(at):
		a.way = null
	if a.way == null:
		if walks_to(a, at) > 0.0:
			a.target = Vector3(at.x, a.pos.y, at.z)
			return true
		if a.lost_way.is_finite() and a.lost_way.distance_to(at) < COME and a.lost_till > _now():
			return false
		a.way = CatWay.new(self, a, at)
		_seeking.append(a)
	a.think = WAY_THINK
	match a.way.state:
		WayIn.LOOKING:
			if not a in _seeking:
				_seeking.append(a)
			a.target = a.pos
			return true
		WayIn.OPEN:
			var to: Vector3 = a.way.next(a.pos, at)
			a.target = Vector3(to.x, a.pos.y, to.z)
			return true
	# No way: it asks again in a while.
	a.way = null
	a.lost_way = at
	a.lost_till = _now() + 0.02
	a.target = a.pos
	return false


## What cat `a` does at home by day, another thing PASTIMES times a day, by its number: it walks about, washes, naps.
func _pastime(a: Animal) -> void:
	# Far from home it goes back first, by the same way till it is there.
	if a.stay.is_finite() and _flat(a.pos, a.stay) > TAME_ROAM * 1.5 and _goes_to(a, a.stay):
		a.cause = "home"
		return
	a.way = null
	var what := absi(hash(Vector2i(a.id, floori(_now() * PASTIMES + a.id * 0.37)))) % 5
	if what < 2 or a.stay.is_finite() and _flat(a.pos, a.stay) > TAME_ROAM * 1.5:
		_keep_by_owner(a)
		return
	a.cause = "wash" if what < 4 else "nap"
	a.state = "sit" if what < 4 else "rest"
	a.target = a.pos


# --- The mice --------------------------------------------------------------

## Cat `a` hunts the nearest mouse near its post (its home, its owner): true while it does.
func _mouses(a: Animal, spec: Dictionary, owner) -> bool:
	var reach := float(spec.mouses)
	if reach <= 0.0:
		return false
	var post: Vector3 = a.stay if a.stay.is_finite() else owner.position if owner != null else a.pos
	var m := a.prey
	if m == null or m.gone or _flat(post, m.pos) > reach * 1.5:
		m = null
		var best := reach
		for o in animals:
			if o.owner < 0 and not o.gone and AiRules.NIBBLERS.has(o.kind) and absf(o.pos.y - a.pos.y) < 2.0 and _flat(post, o.pos) < best:
				best = _flat(post, o.pos)
				m = o
		a.prey = m
	if m == null:
		return false
	_gets_up(a)
	a.cause = "mouse"
	a.idle = 0.0
	var d := _flat(a.pos, m.pos)
	if d > CREEPS:
		if not _goes_to(a, m.pos, 1.0):
			a.prey = null
			return false
		a.state = "hunt" if a.way == null or a.way.state == WayIn.OPEN else "heel"
		return true
	a.way = null
	a.think = minf(a.think, 0.15)
	if d > SPRINGS or m.state == "flee" and d > CATCHES:
		a.state = "hunt" if m.state == "flee" else "heel"
		a.pace = CREEP_PACE
		a.target = Vector3(m.pos.x, a.pos.y, m.pos.z)
		if m.state == "flee" and d < SPRINGS * 0.7:
			_pounce_at(a, m)
		return true
	a.state = "windup"
	a.bite = float(spec.windup)
	a.target = a.pos
	a.pace = 0.0
	if absf(m.pos.x - a.pos.x) > 0.05:
		a.facing = signf(m.pos.x - a.pos.x)
	return true


func _pounce_at(a: Animal, m: Animal) -> void:
	a.state = "bite"
	a.bite = SPRING_TIME
	a.pace = clampf(_flat(a.pos, m.pos) / (SPRING_TIME * 0.8) / float(AiRules.SPECIES[a.kind].speed), 0.1, 1.5)
	a.target = Vector3(m.pos.x, a.pos.y, m.pos.z)


## The crouch and the spring of a cat at a mouse; the blows of every other beast as ever.
func _fight_step(a: Animal, spec: Dictionary, dt: float) -> void:
	if a.owner < 0 or not spec.homely:
		super(a, spec, dt)
		return
	var m := a.prey
	a.bite = maxf(0.0, a.bite - dt)
	if m == null or m.gone and a.state != "bite":
		a.state = "wander"
		a.bite = 0.0
		return
	if a.state == "windup":
		if a.bite <= 0.0:
			_pounce_at(a, m)
	elif a.state == "bite":
		if not m.gone:
			a.target = Vector3(m.pos.x, a.pos.y, m.pos.z)
			if _flat(a.pos, m.pos) < CATCHES + a.radius:
				caught.emit(a, m)
				a.carries = AiRules.SPECIES[m.kind].carcass
				_remove(m)
				kept_otherwise.emit(a)
		else:
			a.target = a.pos
		if a.bite <= 0.0:
			if m.gone:
				a.prey = null
			a.state = "wander"
			a.think = 0.0


## Cat `a` with a mouse in its mouth takes it to its owner, or home when they are away, and lays it down.
func _brings(a: Animal, owner) -> void:
	var at: Vector3 = a.stay if a.stay.is_finite() else a.pos
	var to_owner: bool = owner != null and _flat(owner.position, a.pos) < BRINGS and absf(owner.position.y - a.pos.y) < 4.0
	if to_owner:
		at = owner.position
	if _flat(a.pos, at) < LAYS_BY or not _goes_to(a, at, TROT):
		a.way = null
		if at.distance_to(a.pos) > 0.05:
			a.facing = signf(at.x - a.pos.x) if absf(at.x - a.pos.x) > 0.05 else a.facing
		var given := _flat(a.pos, at) < LAYS_BY and to_owner
		lay_prey(a)
		a.state = "sit"
		a.target = a.pos
		if given:
			brought.emit(a)
		return
	a.cause = "prey"


# --- Blows -----------------------------------------------------------------

func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if a.gone or a.owner < 0 or not AiRules.SPECIES[a.kind].homely:
		return super(a, power, from, by, lands)
	if a.leaves == "heal":
		return false
	if by != null and not by is Animal:
		Bonds.struck(a)
	lay_prey(a)
	_gets_up(a)
	a.way = null
	a.prey = null
	a.bite = 0.0
	a.going = Vector3.INF
	a.leaves = "heal"
	a.trip = BOLTS
	a.fear = from
	a.idle = 0.0
	a.think = 0.0
	a.state = "flee"
	kept_otherwise.emit(a)
	_say_owner(a, "[cat_ran_off]", [Bonds.called(a)])
	return false


## Struck cat `a` runs till nobody sees it, and is hidden then for its species' `heals_days`.
func _bolt(a: Animal) -> void:
	a.state = "flee"
	a.cause = "hurt"
	a.wind = STAMINA
	var away := Vector2(a.pos.x - a.fear.x, a.pos.z - a.fear.z)
	away = away.normalized() if away.length() > 0.05 else Vector2.from_angle(a.id * 2.4)
	if a.vel == Vector2.ZERO and a.trip < BOLTS - 1.0:
		# Something stands in its way: aside.
		away = away.rotated(1.1 if int(a.trip) % 4 < 2 else -1.1)
	a.target = a.pos + Vector3(away.x, 0.0, away.y) * FLEE_FAR
	if a.trip <= 0.0 or not _seen_from(a.pos):
		a.back_at = _now() + float(AiRules.SPECIES[a.kind].heals_days)
		house(a, null)


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	super(a, spec, dt)
	if a.leaves != "" and a.owner >= 0 and spec.homely:
		a.trip -= dt
