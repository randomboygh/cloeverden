extends "res://src/shared/game/beasts/wildlife_pack.gd"
## Wildlife, how each kind strikes (plan/backlog.md 2ав item 2, ideas 8 and 13): its data name the way (`strike`) and the
## seconds it makes ready (`windup`, its picture's first `rears` frames of the attack), in plain sight before the blow goes. Its
## way is fixed LOCKS before that: whoever is out of it by then is whole.
##   - `rush` (a boar, a bull): paws the ground, then runs straight on, past the one it aimed at; what stops it stuns it.
##   - `sweep` (a bear): rears up, coming on slowly, and strikes all before it.
##   - `leap` (a wolf): goes round the person (`circle`) and leaps at them from there; of a flock one at a time.
##   - `lunge` (a crocodile): throws itself straight at the person, as in a leap, with no going round.
##   - "" (any other): bites where it stands.
## After its blow it stands out of breath (`spent`). One who stands with a spear drawn and turned to it stops a rush or a leap
## (spitted: ActionsFight wounds it, a client shows it).

## The part of the wind-up's end in which the blow's way is fixed (seconds), and how far ahead of a walker it aims (seconds).
const LOCKS := 0.2
const LEADS := 0.25
## A rush: from how far it is begun, its pace, how far past the one aimed at it goes and the longest it is (seconds); the
## seconds it is out of breath, and stunned when something stopped it.
const RUSH_FROM := 5.0
const RUSH_PACE := 1.55
const RUSH_PAST := 2.6
const RUSH_MOST := 1.6
const RUSH_SPENT := 0.9
const STUNNED := 1.8
## How near a body in the way of a rush or a leap is met past the two radii (world units), and past them by a spear.
const MEETS := 0.08
const SPEAR_LONG := 0.7
## A sweep: how far past both bodies one is begun and one lands, how wide (the cosine of the half angle), its seconds, the
## moment it lands (a share of them), the pace it comes on at while it rears up and as it strikes (_sweep_pace), its breath after.
const SWEEP_FROM := 0.7
const SWEEP_REACH := 1.0
const SWEEP_CONE := 0.35
const SWEEP_TIME := 0.42
const SWEEP_LANDS := 0.3
const SWEEP_NEARS := 0.4
## How far past both bodies from its foe it stops coming on: it does not push them before it.
const SWEEP_STOPS := 0.3
const SWEEP_SPENT := 0.8
## A leap: the ring it goes round at and the pace there, from how far it leaps, its speed (world units a second) and seconds,
## its breath after, and the seconds between two leaps (of a flock each waits by itself, and one at a time leaps).
const RING := 2.3
const RING_PACE := 0.62
const POUNCE_FROM := 3.2
const POUNCE_SPEED := 9.0
const POUNCE_TIME := 0.34
const POUNCE_SPENT := 0.55
const POUNCE_EVERY := Vector2(1.3, 2.4)
const NEXT_POUNCE := 0.7
## A bite where it stands: its seconds, how far past both bodies it reaches, the seconds between two.
const BITE_TIME := 0.2
const BITE_REACH := 0.35
const BITE_EVERY := 1.4
## Seconds a spear is drawn before it stops anybody, and how straight at the beast it is turned (a cosine).
const SPEAR_SET := 0.35
const SPEAR_TURNED := 0.5

## Beast `a` ran upon the spear of `who`.
signal spitted(a: Animal, who)


## Animal `a`'s fight with the people, when it thinks (from _decide): true when it
## took the decision (it goes for a person, keeps on at one, or warns one off). `fire`
## is the fire that keeps it off, if any: it breaks off then.
func _fights(a: Animal, spec: Dictionary, fire: Variant) -> bool:
	var packs := a.foe != null and _packs(a)
	if not _fighter(a, spec) or fire != null and not packs or a.flying or a.perched:
		if a.foe != null or a.state == "warn":
			_calm_down(a)
		return false
	if packs and a.rage > 0.0 and _alive(a.foe) and a.foe.riding == "" \
			and (a.state == "stalk" or _guarded(a, spec, a.foe)) and _stalk_step(a, spec, 0.0):
		return true
	if a.foe != null:
		if a.rage > 0.0 and _reachable(a, a.foe) and not _driven_off(a):
			a.idle = 0.0
			if spec.get("patient", false) and not a.state in AiRules.ATTACKS:
				_warn_off(a, spec, a.foe)
				return true
			if a.warn > 0.0:
				# Not yet: a patient one that was hit still warns.
				_face_off(a, a.foe)
				return true
			_close_in(a, spec)
			return true
		if a.hunting and a.foe in people and a.foe.has_method("is_dead") and a.foe.is_dead():
			# It got its prey.
			a.hunger = 0.0
		_calm_down(a)
		return false
	if a.calm > 0.0 or a.hurt > 0.0:
		return false
	var hungry: bool = "meat" in spec.diet and a.hunger > BOLD_HUNGER and AiRules.is_active(a.kind, _daylight)
	var bold: bool = spec.human_wariness < 0.5 and not spec.get("patient", false)
	var near_d := INF
	var near_who = null
	var guarded := INF
	var from_young = null
	var keeps := _guards(a)
	for who in people:
		if not _reachable(a, who):
			continue
		var d := a.pos.distance_to(who.position)
		# (One with a scent over their own is not made out, Vitals.masked.)
		if d < near_d and float(who.vitals.get("masked")) <= 0.0:
			near_d = d
			near_who = who
		if keeps:
			# A mother keeps them off her young, a family off its nest, whoever they fear.
			var off := _from_young(a, who.position)
			if off < GUARDS and off < guarded:
				guarded = off
				from_young = who
	if from_young != null:
		near_who = from_young
		near_d = 0.0
		hungry = false
		bold = true
	if spec.ambush > 0.0 and from_young == null:
		# It lies still in the water and gives no warning: whoever comes in or right up to it is thrown at.
		if near_who == null or near_d > spec.sight:
			return false
		_go_for(a, near_who, false)
		return true
	if near_who != null and hungry and near_d < spec.sight and _strong_enough(a, spec, near_who):
		_set_upon(a, spec, near_who)
		return true
	if near_who != null and bold and near_d < spec.sight * CLOSE:
		if a.state == "warn" and a.warn <= 0.0:
			_go_for(a, near_who, false)
			return true
		if a.state != "warn":
			_warn_off(a, spec, near_who)
		_face_off(a, near_who)
		return true
	if a.state == "warn":
		# They went away: it lets them be.
		a.state = "wander"
		a.warn = 0.0
	return false


## The seconds the blow itself of a kind of `spec` takes (a rush is drawn as a run).
static func blow_time(spec: Dictionary) -> float:
	match str(spec.get("strike", "")):
		"sweep":
			return SWEEP_TIME
		"leap", "lunge":
			return POUNCE_TIME
	return BITE_TIME


## Animal `a` gets near the one it goes for: round them where its kind leaps, else straight at them.
func _close_in(a: Animal, spec: Dictionary) -> void:
	var at: Vector3 = a.foe.position
	if spec.strike == "leap" and Vector2(at.x - a.pos.x, at.z - a.pos.z).length() < RING * 1.7:
		if a.state != "circle":
			a.spin = 1.0 if a.id % 2 == 0 else -1.0
			a.bite_wait = maxf(a.bite_wait, rng.randf_range(0.4, POUNCE_EVERY.x))
		a.state = "circle"
		a.pace = RING_PACE
		_go_round(a, at, RING)
		return
	a.state = "charge"
	a.target = at


## The timers of a fight, every step of animal `a`: its warning, its fury and its calm run out; one going for a person
## runs at them or round them, makes ready and strikes in its kind's way.
func _fight_step(a: Animal, spec: Dictionary, dt: float) -> void:
	a.warn = maxf(0.0, a.warn - dt)
	a.calm = maxf(0.0, a.calm - dt)
	a.rage = maxf(0.0, a.rage - dt)
	a.bite_wait = maxf(0.0, a.bite_wait - dt)
	if a.foe == null:
		a.bite = 0.0
		if a.state in STRIKES:
			a.state = "wander"
			a.target = a.pos
		return
	_watch_foe(a, dt)
	match a.state:
		"windup":
			_make_ready(a, spec, dt)
		"rush":
			_rush_step(a, spec, dt)
		"bite":
			_strike_step(a, spec, dt)
		"spent":
			a.bite -= dt
			if a.bite <= 0.0:
				a.state = "charge"
				a.target = a.foe.position
				a.think = 0.0
		"stalk":
			if _packs(a) and not _stalk_step(a, spec, dt):
				_close_in(a, spec)
		"circle":
			a.target.y = a.pos.y
			_go_round(a, a.foe.position, RING)
			if a.bite_wait <= 0.0 and _far_from_foe(a) < POUNCE_FROM and _reachable(a, a.foe) and _its_turn(a):
				_wind_up(a, spec)
		"charge":
			if not _reachable(a, a.foe):
				return
			a.target = a.foe.position
			if _begins(a, spec):
				if a.bite_wait <= 0.0:
					_wind_up(a, spec)
				else:
					# Near enough: it waits there.
					a.target = a.pos


## Notes how the one `a` goes for moves.
func _watch_foe(a: Animal, dt: float) -> void:
	var at: Vector3 = a.foe.position
	if a.foe_was.is_finite() and dt > 0.0:
		var v := Vector2(at.x - a.foe_was.x, at.z - a.foe_was.z) / dt
		a.foe_vel = a.foe_vel.lerp(v.limit_length(6.0), minf(1.0, dt * 8.0))
	else:
		a.foe_vel = Vector2.ZERO
	a.foe_was = at


## How far over the ground the one `a` goes for is.
func _far_from_foe(a: Animal) -> float:
	return Vector2(a.foe.position.x - a.pos.x, a.foe.position.z - a.pos.z).length()


## Whether `a` is where its kind's blow is begun from.
func _begins(a: Animal, spec: Dictionary) -> bool:
	var d := _far_from_foe(a)
	if absf(a.foe.position.y - a.pos.y) > BITE_HIGH:
		return false
	match str(spec.strike):
		"rush":
			return d < RUSH_FROM
		"sweep":
			return d < a.radius + PERSON_RADIUS + SWEEP_FROM
		"leap":
			return false
		"lunge":
			return d < POUNCE_FROM
	return _in_reach(a, a.foe)


## Whether no other of its kind is at the same one now: they leap by turns.
func _its_turn(a: Animal) -> bool:
	for o: Animal in _kin().get(a.kind, []):
		if o != a and not o.gone and o.foe == a.foe and o.state in ["windup", "bite"]:
			return false
	for o: Animal in _kin().get(a.kind, []):
		if o != a and o.foe == a.foe:
			o.bite_wait = maxf(o.bite_wait, float(AiRules.SPECIES[a.kind].windup) + POUNCE_TIME + NEXT_POUNCE)
	return true


## Animal `a` makes ready to strike: it stands (a bear comes on), turned to its foe.
func _wind_up(a: Animal, spec: Dictionary) -> void:
	a.state = "windup"
	a.bite = float(spec.windup)
	a.struck = false
	a.idle = 0.0
	a.pace = _sweep_pace(a) if spec.strike == "sweep" else 0.0
	_aim_at(a)


## Turns the blow of `a` to where its foe will be.
func _aim_at(a: Animal) -> void:
	var to: Vector3 = a.foe.position
	var way := Vector2(to.x - a.pos.x, to.z - a.pos.z) + a.foe_vel * LEADS
	if way.length() > 0.01:
		a.aim = way.normalized()
	if absf(a.aim.x) > 0.05:
		a.facing = signf(a.aim.x)
	a.target = to


## The pace at which `a` comes on as it rears up and strikes: none once it is right before its foe.
func _sweep_pace(a: Animal) -> float:
	return SWEEP_NEARS if _far_from_foe(a) > a.radius + PERSON_RADIUS + SWEEP_STOPS else 0.0


func _make_ready(a: Animal, spec: Dictionary, dt: float) -> void:
	a.bite -= dt
	if a.bite > LOCKS:
		_aim_at(a)
	if spec.strike == "sweep":
		a.pace = _sweep_pace(a)
	if a.bite > 0.0:
		return
	match str(spec.strike):
		"rush":
			a.state = "rush"
			a.pace = RUSH_PACE
			a.bite = minf(RUSH_MOST, (_far_from_foe(a) + RUSH_PAST) / (float(spec.speed) * RUSH_PACE))
		"sweep":
			a.state = "bite"
			a.pace = _sweep_pace(a)
			a.bite = SWEEP_TIME
		"leap", "lunge":
			a.state = "bite"
			a.pace = POUNCE_SPEED / float(spec.speed)
			a.bite = POUNCE_TIME
		_:
			a.state = "bite"
			a.pace = 0.0
			a.bite = BITE_TIME
	a.vel = Vector2.ZERO
	_head_on(a)


## Its way goes on along its blow.
func _head_on(a: Animal) -> void:
	a.target = a.pos + Vector3(a.aim.x, 0.0, a.aim.y) * 3.0


func _rush_step(a: Animal, spec: Dictionary, dt: float) -> void:
	# It ran against something: `_move` stopped it.
	var stopped := a.vel == Vector2.ZERO and a.bite < RUSH_MOST and a.target == a.pos
	a.bite -= dt
	if stopped or a.bite <= 0.0:
		_out_of_breath(a, STUNNED if stopped else RUSH_SPENT, 0.0)
		return
	_head_on(a)
	_meet(a, spec)


func _strike_step(a: Animal, spec: Dictionary, dt: float) -> void:
	var was := a.bite
	a.bite -= dt
	match str(spec.strike):
		"sweep":
			var lands := SWEEP_TIME * (1.0 - SWEEP_LANDS)
			_head_on(a)
			a.pace = _sweep_pace(a)
			if was > lands and a.bite <= lands:
				for who in _struck_by(a):
					var off := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z)
					if a.foe != null and off.length() < a.radius + PERSON_RADIUS + SWEEP_REACH and absf(who.position.y - a.pos.y) <= BITE_HIGH \
							and (off.length() < a.radius or off.normalized().dot(a.aim) > SWEEP_CONE) and _reachable(a, who):
						_land_bite(a, spec, who)
			if a.foe != null and a.bite <= 0.0:
				_out_of_breath(a, SWEEP_SPENT, 0.3)
		"leap", "lunge":
			_head_on(a)
			_meet(a, spec)
			if a.foe != null and a.state == "bite" and a.bite <= 0.0:
				_out_of_breath(a, POUNCE_SPENT, rng.randf_range(POUNCE_EVERY.x, POUNCE_EVERY.y))
		_:
			if a.bite <= 0.0:
				if _reachable(a, a.foe) and _in_reach(a, a.foe, 1.3):
					_land_bite(a, spec, a.foe)
				if a.foe != null:
					_out_of_breath(a, 0.2, BITE_EVERY)


## Animal `a` stands out of breath for `seconds`; `wait`: more before its next blow.
func _out_of_breath(a: Animal, seconds: float, wait: float) -> void:
	a.state = "spent"
	a.bite = seconds
	a.bite_wait = seconds + wait
	a.vel = Vector2.ZERO
	a.target = a.pos


## Whom the blow of `a` may land on.
func _struck_by(_a: Animal) -> Array:
	return people


## Whoever is in the way of the rush or the leap of `a` now is hit, once; or stops it with a spear.
func _meet(a: Animal, spec: Dictionary) -> void:
	if a.struck:
		return
	for who in _struck_by(a):
		var off := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z)
		var d := off.length() - a.radius - PERSON_RADIUS
		if d > SPEAR_LONG or absf(who.position.y - a.pos.y) > BITE_HIGH or not _reachable(a, who):
			continue
		if off.dot(a.aim) > 0.0 and absf(off.cross(a.aim)) < a.radius + PERSON_RADIUS and _spear_set(who, a):
			a.struck = true
			_out_of_breath(a, STUNNED, 0.4)
			spitted.emit(a, who)
			return
		if d <= MEETS:
			a.struck = true
			_land_bite(a, spec, who)
			if a.state == "rush":
				a.bite = minf(a.bite, 0.3)
			return


## Whether `who` stands with a spear drawn, turned to `a`.
static func _spear_set(who, a: Animal) -> bool:
	var from: Variant = who.get("draw_from")
	if from == null or not is_finite(float(from)) or Time.get_ticks_msec() / 1000.0 - float(from) < SPEAR_SET or who.moving() \
			or Tools.weapon(str(who.held())).get("tool", "") != "spear":
		return false
	var off := Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).normalized()
	return off.dot(Vector2(who.facing_step()).normalized()) > SPEAR_TURNED


## Whether `who` is within the bite of animal `a` (BITE_REACH past both bodies, `more`
## times as far).
func _in_reach(a: Animal, who, more := 1.0) -> bool:
	var at: Vector3 = who.position
	var d := Vector2(at.x - a.pos.x, at.z - a.pos.z).length()
	return d <= (a.radius + PERSON_RADIUS + BITE_REACH) * more and absf(at.y - a.pos.y) <= BITE_HIGH


## Whether animal `a` is after `who` now: warns them off, goes for them, strikes. One at a beast (a cat at a mouse) or at
## somebody else is not.
func after(a: Animal, who) -> bool:
	return AiRules.attacks(a) and (a.foe == who or a.foe == null and a.state in ["warn", "stalk"])


## Animal `a` bites `who`: they lose its kind's `bite` of health, less what a raised shield takes (Guards), and are thrown back;
## one that hunts is furious anew, one that defends is done after DEFEND_BITES, one with venom after one bite.
func _land_bite(a: Animal, spec: Dictionary, who) -> void:
	var kept: float = guards.take(who, a.pos) if guards != null else 0.0
	who.vitals.wound(float(spec.bite) * (1.0 - kept), "animal:" + a.kind)
	if spec.get("bite_ill", "") != "" and kept < 1.0 and who.has_method("fall_ill"):
		who.fall_ill(spec.bite_ill)
	var away := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z)
	if away.length() > 0.01 and "body" in who and who.body != null:
		who.body.knock(away, KNOCK * (1.0 - kept), KNOCK_HOP * (1.0 - kept))
	if who.has_method("nag"):
		who.nag("beast_bite", Lang.line("[attacks]", [spec.title]))
	a.bites += 1
	bit.emit(a, who)
	if kept < 1.0:
		mauled.emit(a, who, float(spec.bite) * (1.0 - kept))
	if a.hunting:
		a.rage = maxf(a.rage, HUNT_RAGE)
	elif a.bites >= DEFEND_BITES or spec.get("bite_ill", "") != "":
		_calm_down(a)
