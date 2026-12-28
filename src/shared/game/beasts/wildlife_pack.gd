extends "res://src/shared/game/beasts/wildlife_fight.gd"
## Wildlife, the pack in winter (plan/backlog.md 2ав item 2, idea 12): a hungry flock of meat eaters, PACK_LEAST of them or
## more, hunts anybody, not the wounded alone. It gives them time: its lead howls and they go round the person, out of reach
## (`stalk`), for STALK seconds, then close in (`circle`) and leap one after another (WildlifeStrikes). A fire, the water and
## a shut room keep them at that distance, for SIEGE seconds; then they go. With the lead killed or run, all run. At dusk of
## a winter day the lead of a hungry flock near people howls (howled), heard far off.

## Seconds a pack goes round before it closes in, and how far from the person (world units).
const STALK := 9.0
const STALK_RING := 6.0
## How long it waits for one it cannot come at (seconds).
const SIEGE := 45.0
## Seconds the fury of a pack lasts.
const PACK_RAGE := 60.0
## How far past the reach of a fire it stands (world units).
const FIRE_CLEAR := 0.6
## The share of its speed it goes round at, and the seconds the lead stands howling first.
const STALK_PACE := 0.4
const HOWLS := 2.4
## Seconds a flock without its lead lets the people be, and how hungry it is then.
const ROUTED := 90.0
const ROUTED_HUNGER := 0.3
## How far a howl is heard (world units), how hungry a flock howls at dusk, and seconds between two looks for one.
const HOWL_REACH := 70.0
const HOWL_HUNGER := 0.5
const HOWL_EVERY := 2.0

## The lead `a` of a hungry flock howls; `on`: the person it is at now, null at dusk.
signal howled(a: Animal, on)

## The shut rooms (Rooms): one in one is not come at; null in tests.
var rooms
var _howl_timer := 0.0


## Whether `a` is of a pack on the hunt in winter.
func _packs(a: Animal) -> bool:
	return a.hunting and clock != null and clock.season == clock.WINTER and _lead(a) != null


## Whether person `who` is in the world and alive.
func _alive(who) -> bool:
	return who in people and not (who.has_method("is_dead") and who.is_dead())


## Whether person `who` is where a pack does not go: by a fire, in the water or a boat, in a shut room.
func _guarded(a: Animal, spec: Dictionary, who) -> bool:
	if _fire_near(a, spec, who.position) != null or not _reachable(a, who):
		return true
	var room = rooms.ask(who.position) if rooms != null else null
	return room != null and room.shut


## Animal `a` goes for `who` as a hunter: with a pack about it in winter all of them, round them first.
func _set_upon(a: Animal, spec: Dictionary, who) -> void:
	var pack := _pack_of(a)
	if clock == null or clock.season != clock.WINTER or pack.size() < PACK_LEAST:
		_go_for(a, who, true)
		return
	var lead := _lead(a)
	var anew := pack.all(func(o: Animal) -> bool: return o.foe != who)
	for i in pack.size():
		var o := pack[i]
		if o.foe != null or o.hurt > 0.0 or o.calm > 0.0 or o.state in STRIKES:
			continue
		_go_for(o, who, true)
		o.rage = PACK_RAGE
		o.stalk = STALK
		o.siege = 0.0
		o.spin = 1.0
		o.state = "stalk"
		o.pace = STALK_PACE
		if o == lead:
			o.idle = HOWLS
	if not anew:
		return
	if lead != null and lead.foe != null:
		howled.emit(lead, who)
	if who.has_method("nag"):
		who.nag("pack", "[wolves_surround_you]")


## Pack beast `a` keeps round the one it hunts, `dt` seconds more; false once it closes in (or gives up).
func _stalk_step(a: Animal, spec: Dictionary, dt: float) -> bool:
	var guarded := _guarded(a, spec, a.foe)
	a.stalk = maxf(0.0, a.stalk - dt)
	a.idle = maxf(0.0, a.idle)
	if guarded:
		a.siege += dt
		if a.siege > SIEGE:
			_calm_down(a)
			a.calm = ROUTED
			return true
	elif a.stalk <= 0.0:
		return false
	a.state = "stalk"
	a.pace = STALK_PACE if Vector2(a.pos.x - a.foe.position.x, a.pos.z - a.foe.position.z).length() < STALK_RING * 1.4 else 1.0
	_go_round(a, a.foe.position, STALK_RING)
	_clear_of_fire(a, spec)
	return true


## Animal `a` heads on round `middle` at `ring` world units from it, keeping apart from the others that go round the same one.
func _go_round(a: Animal, middle: Vector3, ring: float) -> void:
	var off := Vector2(a.pos.x - middle.x, a.pos.z - middle.z)
	var way := off.angle() if off.length() > 0.01 else float(a.id)
	for o: Animal in _kin().get(a.kind, []):
		if o == a or o.gone or o.foe != a.foe:
			continue
		var gap := wrapf(Vector2(o.pos.x - middle.x, o.pos.z - middle.z).angle() - way, -PI, PI)
		if absf(gap) < PI / 4.0 and gap * a.spin > 0.0 and o.spin == a.spin:
			# Another is right ahead: this one waits till it is farther round.
			way -= a.spin * 0.35
			break
	way += a.spin * 0.45
	a.target = middle + Vector3(cos(way), 0.0, sin(way)) * ring
	a.target.y = a.pos.y
	if not a.near or not is_finite(a.target.x):
		return
	var there := ground(a.target.x, a.target.z)
	if there <= 0.0 or absf(there - a.pos.y) > MAX_STEP * 3.0:
		# Water or a cliff that way: back round the other way.
		a.spin = -a.spin


## The target of `a` pushed out of the reach of the fires it fears.
func _clear_of_fire(a: Animal, spec: Dictionary) -> void:
	for f: Array in _fires:
		if f[2] or spec.get("fire_wariness", 1.0) < 0.5:
			continue
		var off := Vector2(a.target.x - f[0].x, a.target.z - f[0].z)
		var least: float = f[1] + FIRE_CLEAR
		if off.length() < least:
			off = (off.normalized() if off.length() > 0.01 else Vector2.RIGHT) * least
			a.target.x = f[0].x + off.x
			a.target.z = f[0].z + off.y


## The pack of `a`, its lead gone or run, runs too and hunts nobody for a while.
func _rout(pack: Array[Animal], from: Vector3) -> void:
	for o in pack:
		if o.gone or o.owner >= 0:
			continue
		_calm_down(o)
		o.calm = ROUTED
		o.hunger = minf(o.hunger, ROUTED_HUNGER)
		o.hurt = HURT_FLEE
		o.hurt_from = from
		o.think = rng.randf_range(0.1, 0.5)


func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	var pack: Array[Animal] = []
	if by != null and _packs(a) and _lead(a) == a:
		pack = _pack_of(a)
		pack.erase(a)
	var died := super(a, power, from, by, lands)
	if not pack.is_empty() and (died or a.foe == null):
		_rout(pack, from)
	return died


## At dusk in winter the lead of a hungry flock near people howls, once a day.
func _step_howls(delta: float) -> void:
	_howl_timer -= delta
	if _howl_timer > 0.0:
		return
	_howl_timer = HOWL_EVERY
	if clock.season != clock.WINTER or clock.day_part() != "dusk" or people.is_empty():
		return
	for a in animals:
		if a.lead != null or a.owner >= 0 or a.howled == clock.day or a.hunger < HOWL_HUNGER or a.foe != null:
			continue
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		if spec.flock[1] <= 1 or not _fighter(a, spec) or not "meat" in spec.diet or not _near_people(a.pos, HOWL_REACH) \
				or _pack_of(a).size() < PACK_LEAST:
			continue
		a.howled = clock.day
		howled.emit(a, null)
