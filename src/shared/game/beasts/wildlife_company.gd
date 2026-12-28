extends "res://src/shared/game/beasts/wildlife_homes.gd"
## Wildlife, the birds that keep their owner company (the raven; decision 375, backlog 2ав line 12): how one is won over
## and how it moves once tame. A companion is a flyer whose species `brings` things, `watches` for beasts or `heals_days`
## (data; Companions has what it brings, what it warns of and how it heals).
##
## A wild one that sees somebody quiet hold its food comes down by them out of the crowns and stays there (_lured), so it can
## be fed at all. A tame one never sits on a person: it stands and hops on the ground near its owner, on a crown or a roof
## where there is no open ground, flies after them once they are FAR off, and circles over them where there is nothing to
## stand on (water) and while it warns (Animal.alarm). It flees from nobody: one that is caught or struck gets away wounded.

## How far (world units) from its owner a companion follows, how near it comes down by them, and how near it does not.
const FAR := 3.5
const BESIDE := 2.4
const APART := 0.9
## The ring it circles in: how wide, how high over them (world units), how far ahead on it it heads (radians), and the
## seconds between two thoughts then.
const CIRCLE := 2.5
const RING_HIGH := 2.5
const RING_AHEAD := 1.5
const RING_THINK := 0.2
## How near (world units) one with its food must be for a wild one to stay by them, and where it comes down by them.
const LURED := 5.0
const LURE_AT := 1.6


## Whether wild flyer `a` minds nothing but the food somebody quiet near holds: it comes to them and waits.
func _lured(a: Animal, spec: Dictionary) -> bool:
	if not Companions.keeps_company(spec) or a.owner >= 0 or a.flying or a.hurt > 0.0:
		return false
	for who in people:
		if not who.held() in spec.tame_food or who.is_dead() or not who.has_method("quiet") or not who.quiet():
			continue
		var off := Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length()
		if off > float(spec.sight):
			continue
		a.state = "wander"
		a.cause = "food"
		if a.perched or off > LURED:
			_come_down(a, spec, who.position, LURE_AT, 0.5)
		elif off > LURE_AT:
			a.target = Vector3(who.position.x, a.pos.y, who.position.z)
		else:
			a.target = a.pos
		return true
	return false


## Flyer `a` flies to open ground within `reach` of `at`, no nearer to it than `least`; with none there onto the crown or
## the roof. False where there is nothing to stand on.
func _come_down(a: Animal, spec: Dictionary, at: Vector3, reach: float, least: float) -> bool:
	var to: Variant = null
	for i in 4:
		var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(least, reach)
		var p := Vector3(at.x + way.x, at.y, at.z + way.y)
		var y := _floor(spec, p.x, p.z)
		if y <= 0.0:
			continue
		var bare: bool = world.leaf_col(floori(p.x / CELL), floori(p.z / CELL)) == 0
		if to == null or bare:
			to = Vector3(p.x, y, p.z) if bare else _settle(spec, p, true)
		if bare and absf(y - at.y) < 1.0:
			break
	if to == null:
		return false
	a.target = to
	_lift_off(a)
	return true


func _keep_by_owner(a: Animal) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if not Companions.keeps_company(spec):
		super(a)
		return
	a.state = "wander"
	a.cause = "owner"
	if a.leaves != "":
		# On its way off or back (Companions says where to).
		a.cause = a.leaves
		if a.leaves != "back":
			_lift_off(a)
		return
	var owner: Variant = owner_of(a)
	if owner == null and not a.stay.is_finite():
		a.stay = _settle(spec, a.pos, true)
	var home: bool = a.stay.is_finite()
	var at: Vector3 = a.stay if home else owner.position
	var off := Vector2(a.pos.x - at.x, a.pos.z - at.z)
	if a.alarm > 0.0:
		if a.alarm > Companions.CRIES and not a.flying:
			# Cries first where it stands.
			a.target = a.pos
			a.think = minf(a.think, a.alarm - Companions.CRIES)
		else:
			_circle(a, at, off)
		return
	if a.flying and a.target.y > at.y + RING_HIGH - 0.5 and not _stands_on(spec, a.target):
		# It circled: down again, or round once more.
		if not _come_down(a, spec, at, BESIDE, APART):
			_circle(a, at, off)
		return
	if a.flying:
		if Vector2(a.target.x - at.x, a.target.z - at.z).length() > FAR and not _come_down(a, spec, at, BESIDE, APART):
			_circle(a, at, off)
		return
	var hangs: bool = not a.perched and absf(_floor(spec, a.pos.x, a.pos.z) - a.pos.y) > MAX_STEP
	if hangs or off.length() > (TAME_ROAM if home else FAR):
		if not _come_down(a, spec, at, BESIDE, APART):
			_circle(a, at, off)
		return
	if not a.perched and not home and off.length() < APART and absf(at.y - a.pos.y) < 1.0:
		# Out from under their feet.
		var aside := off.normalized() if off.length() > 0.05 else Vector2.RIGHT
		a.target = Vector3(at.x + aside.x * APART * 1.2, a.pos.y, at.z + aside.y * APART * 1.2)
		return
	if not a.perched and a.idle <= 0.0 and a.pos.distance_to(a.target) < 0.1 and rng.randf() < 0.25:
		# Steps about and pecks, but not under their feet.
		var to := a.pos + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		if Vector2(to.x - at.x, to.z - at.z).length() > APART:
			a.target = to


## Whether point `at` is on the ground, a roof or a crown.
func _stands_on(spec: Dictionary, at: Vector3) -> bool:
	return absf(_settle(spec, at, true).y - at.y) < 0.3 and _floor(spec, at.x, at.z) > 0.0


## Flyer `a`, `off` from `at` over the ground, flies on round it in its ring.
func _circle(a: Animal, at: Vector3, off: Vector2) -> void:
	_lift_off(a)
	var way := off.angle() + RING_AHEAD if off.length() > 0.1 else 0.0
	var to := Vector2.from_angle(way) * CIRCLE
	a.target = Vector3(at.x + to.x, maxf(at.y, _canopy(at.x, at.z)) + RING_HIGH, at.z + to.y)
	a.think = RING_THINK


## A companion caught by a beast gets away wounded (Companions.wound).
func _catch(a: Animal, spec: Dictionary) -> void:
	if a.state == "hunt" and a.prey != null and not a.prey.gone and Companions.heals(a.prey) \
			and a.pos.distance_to(a.prey.pos) < _catch_reach(a, a.prey):
		wound(a.prey, a.pos)
		a.prey = null
		a.hunger = maxf(a.hunger - 0.5, 0.0)
		a.state = "wander"
		return
	super(a, spec)


func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if a.gone or a.health <= 0 or not Companions.heals(a):
		return super(a, power, from, by, lands)
	if by != null:
		Bonds.struck(a)
	if a.leaves != "heal":
		wound(a, from)
	return false


## Tame `a`, struck or caught from `from`, never dies of it: it flies away (`wounded`: Companions brings it back healed).
func wound(a: Animal, from: Vector3) -> void:
	a.alarm = 0.0
	a.idle = 0.0
	a.leaves = "heal"
	var away := Vector2(a.pos.x - from.x, a.pos.z - from.z)
	away = away.normalized() if away.length() > 0.05 else Vector2.from_angle(rng.randf() * TAU)
	a.target = Companions.off_there(self, a.pos, away.angle())
	_lift_off(a)
	wounded.emit(a)
