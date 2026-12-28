extends "res://src/shared/game/beasts/wildlife_shore.gd"
## Wildlife, what the beasts of the mountains do (decision 375, backlog 2ав line 13; docs/systems/wildlife/mountains.md), each by a field of its species:
##   - `aloof` (the snow leopard): it walks off from people and goes only for one who is alone, and only hungry.
##   - `soars` (the eagle): it circles high over its land for a while and comes down on its prey from there. One that flies and
##     `guards_den` comes flying to its nest when somebody walks up to it, and sleeps there.
##   - `sentry` (the marmot): the first of a family to see somebody stands up and whistles (the state "whistle"), then all of
##     them run home and stay in it for a while.
##   - `hoards` (the pika): it carries what it `lays` (hay) into its home by the mouthful (the state "carry").
##   - `spars` (the ibex): two males stand up to each other in autumn and clash their horns (the state "spar").

## A person with another one so near (world units) is not alone.
const ALONE := 14.0
## An aloof one minds a person within this share of its sight, and walks off so far at a time (world units).
const ASIDE := 0.8
const ASIDE_STEPS := 5.0
## Soaring: how often one starts as it thinks, for how many seconds, how far round and how high over the crowns (world units),
## at what share of its pace, and how far ahead on the ring it steers (radians).
const SOAR_CHANCE := 0.08
const SOARS := Vector2(18.0, 40.0)
const SOAR_RING := 5.0
const SOAR_HIGH := 2.5
const SOAR_PACE := 0.55
const SOAR_AHEAD := 0.45
## From how far a flyer comes to its nest when somebody is within NEST_NEARS of it, and how near them it comes down.
const NEST_SEES := 40.0
const NEST_NEARS := 5.0
const NEST_LANDS := 2.4
## The seconds a sentry whistles, how near a threat leaves it no time to, how long it runs home at most, how long it hides,
## and how much longer while somebody is within HIDES_FROM of the home.
const WHISTLES := 1.3
const NO_TIME := 2.2
const TO_GROUND := 12.0
const HIDES := Vector2(10.0, 18.0)
const HIDES_ON := 4.0
const HIDES_FROM := 6.0
## How often one that hoards goes for a mouthful as it thinks, how far from its home, and the seconds it picks it.
const GATHERS := 0.3
const GATHER_REACH := 5.0
const PICKS := 2.5
## How often a male starts a bout as it thinks, how near the other is, how long it lasts and how long both rest after it
## (seconds), how far past both bodies they stand.
const SPAR_CHANCE := 0.1
const SPAR_NEAR := 9.0
const SPAR_TIME := Vector2(9.0, 15.0)
const SPAR_RESTS := Vector2(40.0, 90.0)
const SPAR_GAP := 0.15
const SPAR_WALK := 6.0
## Of so many ways one that goes up the steepest ledges strolls the one that brings it highest.
const LEDGE_WAYS := 4


## What `a`, awake and in peace, does in its kind's own way; true when that took its decision.
func _own_way(a: Animal, spec: Dictionary) -> bool:
	return spec.aloof and _keeps_aside(a, spec) or spec.soars and _soars(a) or spec.hoards and _gathers(a, spec) or spec.spars != "" and _spars(a, spec)


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	a.hide = maxf(0.0, a.hide - dt)
	a.spar = maxf(0.0, a.spar - dt)
	super(a, spec, dt)


## An aloof one is a match for whoever is alone, however strong, and for nobody else.
func _strong_enough(a: Animal, spec: Dictionary, who) -> bool:
	if not spec.aloof:
		return super(a, spec, who)
	for o in people:
		if o != who and o.position.distance_to(who.position) < ALONE and not (o.has_method("is_dead") and o.is_dead()):
			return false
	return true


## Animal `a` walks off from the nearest person it sees.
func _keeps_aside(a: Animal, spec: Dictionary) -> bool:
	var near := Vector3.INF
	for who in people:
		if who.position.distance_to(a.pos) < minf(float(spec.sight) * ASIDE, near.distance_to(a.pos)):
			near = who.position
	if not near.is_finite():
		return false
	var away := Vector3(a.pos.x - near.x, 0.0, a.pos.z - near.z)
	if a.cause != "aside" or a.state != "wander" or a.pos.distance_to(a.target) < 0.5:
		# Stopped by a ledge it turns along it.
		var turn := 0.0 if a.cause != "aside" else rng.randf_range(-1.2, 1.2)
		a.target = a.pos + (away.normalized() if away.length() > 0.01 else Vector3.RIGHT).rotated(Vector3.UP, turn) * ASIDE_STEPS
	a.state = "wander"
	a.cause = "aside"
	a.idle = 0.0
	return true


## Flyer `a` circles high up for a while, now and then.
func _soars(a: Animal) -> bool:
	if a.flying and a.soar > 0.0:
		a.state = "wander"
		return true
	if a.flying or a.flock > 0 or rng.randf() > SOAR_CHANCE:
		return false
	a.soar = rng.randf_range(SOARS.x, SOARS.y)
	a.round_at = a.pos
	a.state = "wander"
	a.cause = "soar"
	_lift_off(a)
	return true


func _fly(a: Animal, spec: Dictionary, delta: float) -> void:
	if a.soar <= 0.0 or a.state != "wander":
		a.soar = 0.0
		super(a, spec, delta)
		return
	a.soar -= delta
	var here := Vector2(a.pos.x, a.pos.z)
	var middle := Vector2(a.round_at.x, a.round_at.z)
	var out := here - middle
	var to := middle + (out.normalized() if out.length() > 0.1 else Vector2.RIGHT).rotated(SOAR_AHEAD if a.id % 2 == 0 else -SOAR_AHEAD) * SOAR_RING
	a.vel = a.vel.move_toward((to - here).normalized() * float(spec.speed) * SOAR_PACE, float(spec.speed) * AIR_GRIP * delta)
	a.pos += Vector3(a.vel.x, 0.0, a.vel.y) * delta
	if absf(a.vel.x) > 0.15 * float(spec.speed) + 0.05:
		a.facing = signf(a.vel.x)
	var cell := Vector2i(floori(a.pos.x / CELL), floori(a.pos.z / CELL))
	if cell != a.over:
		a.over = cell
		a.below = _canopy(a.pos.x, a.pos.z)
	a.pos.y = move_toward(a.pos.y, a.below + SOAR_HIGH, a.vel.length() * CLIMB * delta)
	if a.soar <= 0.0:
		var spot: Variant = _place(spec, a.pos, float(spec.flight) * CELL, false)
		if spot == null:
			a.soar = HIDES_ON
			return
		a.from = a.pos
		a.target = spot
		a.cause = ""


## A flyer keeps its nest from farther off than a walker its home.
func _kept_home(a: Animal) -> Vector3:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if not spec.flies or not spec.guards_den or a.owner >= 0:
		return super(a)
	var e := home_of(a)
	if e.is_empty() or e.get("items") == null or e.items.is_empty():
		return Vector3.INF
	var at := Placed.center(e)
	return at if Vector2(at.x - a.pos.x, at.z - a.pos.z).length() < NEST_SEES else Vector3.INF


## A flyer in the air or far from its nest comes down by who walks up to it; on the ground it warns and strikes as any other.
func _fights(a: Animal, spec: Dictionary, fire: Variant) -> bool:
	if spec.flies and spec.guards_den and fire == null and a.foe == null and a.calm <= 0.0 and a.hurt <= 0.0 and _fighter(a, spec):
		var home := _kept_home(a)
		var who = _nearest_to(home, NEST_NEARS) if home.is_finite() else null
		if who != null and (a.flying or a.pos.distance_to(who.position) > GUARDS):
			var off := Vector3(home.x - who.position.x, 0.0, home.z - who.position.z)
			var spot: Vector3 = who.position + (off.normalized() if off.length() > 0.3 else Vector3.RIGHT) * NEST_LANDS
			spot.y = _floor(spec, spot.x, spot.z)
			if spot.y > 0.0:
				a.soar = 0.0
				a.state = "wander"
				a.cause = "home"
				a.target = spot
				_lift_off(a)
				a.from = a.pos
				return true
	return super(a, spec, fire)


## The nearest of the people, alive, within `reach` world units of `at`, null for none.
func _nearest_to(at: Vector3, reach: float) -> Variant:
	var best: Variant = null
	for who in people:
		var d: float = who.position.distance_to(at)
		if d < reach and not (who.has_method("is_dead") and who.is_dead()):
			best = who
			reach = d
	return best


## A flyer flies home to sleep.
func _goes_home(a: Animal, spec: Dictionary) -> bool:
	if not spec.flies or spec.den == "" or clock == null or not _sleeps(a, spec):
		return super(a, spec)
	var e := home_of(a)
	if e.is_empty():
		return false
	var to := Placed.center(e)
	to.y = ground(to.x, to.z)
	if to.y <= 0.0 or not a.flying and Vector2(to.x - a.pos.x, to.z - a.pos.z).length() < 1.0:
		return super(a, spec)
	a.soar = 0.0
	a.state = "wander"
	a.cause = "home"
	a.target = to
	_lift_off(a)
	return true


## Sentry `a` frightened by one at `threat` (world units), `d` off (`what`: Animal.cause): it whistles first, if nobody of its
## family did, then runs home. False: it has no home, and flees as any other.
func _takes_cover(a: Animal, spec: Dictionary, threat: Vector3, d: float, what: String) -> bool:
	if not spec.sentry or what == "fire" or home_of(a).is_empty():
		return false
	a.fear = threat
	if a.state != "flee" and what != "hurt" and what != "alarm" and d > NO_TIME and not _roused(a):
		a.state = "whistle"
		a.cause = what
		a.idle = WHISTLES
		a.target = a.pos
		if absf(threat.x - a.pos.x) > 0.01:
			a.facing = signf(threat.x - a.pos.x)
		return true
	a.state = "flee"
	a.cause = what
	a.idle = 0.0
	a.hide = TO_GROUND
	return _to_ground(a)


## Whether one of the family of `a` whistles, runs or hides already.
func _roused(a: Animal) -> bool:
	for o in _family(a.lead if a.lead != null else a):
		if o != a and (o.state in ["whistle", "flee"] or o.hide > 0.0):
			return true
	return false


## Sentry `a` that began to whistle or to run home goes on with it, whatever is about: true while it does.
func _to_ground(a: Animal) -> bool:
	if a.state == "whistle" and a.idle > 0.0:
		a.target = a.pos
		return true
	if a.hide <= 0.0 or a.state != "flee":
		return false
	var e := home_of(a)
	if e.is_empty():
		a.hide = 0.0
		return false
	var to := Placed.center(e)
	var off := Vector2(to.x - a.pos.x, to.z - a.pos.z)
	if off.length() < Placed.size_of(e.item) * CELL * 0.5 + a.radius + HOME_ENTER:
		_lie_in(a, e)
		a.hurt = 0.0
		a.hide = rng.randf_range(HIDES.x, HIDES.y)
		return true
	a.target = Vector3(to.x, a.pos.y, to.z)
	if a.vel == Vector2.ZERO and not a.moving and a.hide < TO_GROUND - 1.0:
		# Stopped by a step or a trunk: round it.
		var aside := off.normalized().rotated(1.2 if a.id % 2 == 0 else -1.2) * 1.5
		a.target = a.pos + Vector3(aside.x, 0.0, aside.y)
	return true


## One that hides stays in its home till the time is over and nobody stands by it.
func _stays_in(a: Animal, spec: Dictionary) -> bool:
	if spec.sentry and not home_of(a).is_empty() and not _sleeps(a, spec):
		if a.hide <= 0.0 and _nearest_to(a.pos, HIDES_FROM) != null:
			a.hide = HIDES_ON
		if a.hide > 0.0:
			a.target = a.pos
			a.idle = 0.0
			return true
	return super(a, spec)


## One that hoards has some in its home already as it is new to the world, and gathers the rest itself where it is seen.
func _lay_in(a: Animal, spec: Dictionary) -> void:
	if spec.hoards and a.near:
		var e: Dictionary = placed.named(spec.den, a.den)
		if e.has("laid"):
			e.laid = clock.now()
			return
	super(a, spec)


## Animal `a` goes for a mouthful of what it hoards, picks it and carries it home.
func _gathers(a: Animal, spec: Dictionary) -> bool:
	var e := home_of(a)
	if e.is_empty() or e.get("items") == null or not Items.has(spec.lays):
		a.carries = ""
		return false
	var to := Placed.center(e)
	if a.carries != "":
		a.state = "carry"
		a.cause = "gather"
		if Vector2(to.x - a.pos.x, to.z - a.pos.z).length() > Placed.size_of(e.item) * CELL * 0.5 + a.radius + HOME_ENTER:
			if a.vel == Vector2.ZERO and not a.moving and a.errand <= 0.0:
				a.errand = PICKS
				a.target = a.pos + Vector3(rng.randf_range(-1.5, 1.5), 0.0, rng.randf_range(-1.5, 1.5))
			elif a.errand <= 0.0 or a.pos.distance_to(a.target) < 0.3:
				a.target = Vector3(to.x, a.pos.y, to.z)
			return true
		if e.items.count(spec.lays) < int(spec.clutch):
			e.items.add(spec.lays, 1)
		a.carries = ""
		a.state = "wander"
		a.cause = ""
		a.target = a.pos
		a.idle = rng.randf_range(LINGER.x, LINGER.y)
		return true
	if a.cause == "gather":
		if a.state == "drink":
			if a.errand <= 0.0:
				a.carries = spec.lays
			return true
		if a.state == "wander" and a.pos.distance_to(a.target) >= 0.3 and a.errand > 0.0:
			return true
		if a.state == "wander" and a.pos.distance_to(a.target) < 0.3:
			# Its head down in the grass.
			a.state = "drink"
			a.errand = PICKS
			return true
		a.cause = ""
	if clock == null or clock.season == clock.WINTER or a.state != "wander" or a.idle > 0.0 or e.items.count(spec.lays) >= int(spec.clutch) \
			or a.pos.distance_to(to) > GATHER_REACH * 3.0 or rng.randf() > GATHERS:
		return false
	var spot: Variant = _place(spec, to, GATHER_REACH, false)
	if spot == null:
		return false
	a.cause = "gather"
	a.target = spot
	a.errand = HOME_WALK
	return true


## Male `a` stands up to another one near it in autumn.
func _spars(a: Animal, spec: Dictionary) -> bool:
	if a.rival != null:
		var o: Animal = a.rival
		if a.spar <= 0.0 or o.gone or o.rival != a or not o.state in ["spar", "wander"]:
			a.rival = null
			a.spar = rng.randf_range(SPAR_RESTS.x, SPAR_RESTS.y)
			a.state = "wander"
			a.cause = ""
			a.target = a.pos
			return false
		_stand_up_to(a, o)
		return true
	if clock == null or clock.season != clock.AUTUMN or a.spar > 0.0 or a.state != "wander" or AiRules.breed_of(spec, a.tint) != spec.spars \
			or rng.randf() > SPAR_CHANCE:
		return false
	for o: Animal in _kin().get(a.kind, []):
		if o == a or o.gone or o.rival != null or o.spar > 0.0 or o.state != "wander" or o.owner >= 0 or o.trap != null \
				or AiRules.breed_of(spec, o.tint) != spec.spars or o.pos.distance_to(a.pos) > SPAR_NEAR or absf(o.pos.y - a.pos.y) > MAX_STEP:
			continue
		a.rival = o
		o.rival = a
		a.spar = rng.randf_range(SPAR_TIME.x, SPAR_TIME.y) + SPAR_WALK
		o.spar = a.spar
		_stand_up_to(a, o)
		_stand_up_to(o, a)
		return true
	return false


## Male `a` goes to its side of the middle between it and `o` and turns to it: one stands west of it, the other east.
func _stand_up_to(a: Animal, o: Animal) -> void:
	var side := -1.0 if a.id < o.id else 1.0
	var middle := (a.pos + o.pos) * 0.5
	var spot := Vector3(middle.x + side * ((a.radius + o.radius) * 0.5 + SPAR_GAP), a.pos.y, middle.z)
	a.idle = 0.0
	a.cause = "spar"
	if Vector2(spot.x - a.pos.x, spot.z - a.pos.z).length() > 0.25:
		# On its way there yet.
		a.state = "wander"
		a.target = spot
		return
	a.target = a.pos
	a.facing = -side
	a.state = "spar"


## Where `a` strolls to: one that goes up ledges no other does, to the highest of a few places round it.
func _stroll(a: Animal, spec: Dictionary) -> Vector3:
	var to := super(a, spec)
	if int(spec.step_cells) < 3:
		return to
	var best := -INF
	for i in LEDGE_WAYS:
		var at := super(a, spec)
		var y := _floor(spec, at.x, at.z)
		if y > best:
			best = y
			to = at
	return to
