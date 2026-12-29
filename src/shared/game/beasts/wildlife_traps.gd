extends "res://src/shared/game/beasts/wildlife_cats.gd"
## Wildlife, the traps for large beasts (decision 375, backlog 2ав line 8; items with `big_trap`, Placed.big_traps): the cover
## laid over a pit and the big snare. A wild one heavy enough (AiRules.is_large) that sets foot on one, come for its bait
## (ActionsTame.step_traps) or by chance, on its way, in flight or after somebody, is caught; no person nor tame one is.
##
## A caught one (Animal.trap; its state "pit" or "held") decides nothing: it stands at the bottom of the pit or tugs at the rope, faster with somebody
## near, and one of a kind that bites strikes whoever comes right up to it, made ready for in plain sight as any blow. No beast
## hunts it. It is out of the trap when its days are over (the item's `holds_days`; of a snare the creature's `tears_days`),
## when it is tamed, or when the pit is filled up under it, and runs. The trap has gone off then: a pit wants a new cover, a
## snare is set again by laying bait into it (Placed.set_again).
##
## The trap keeps its beast (`held`, Placed.held_of), saved with it: where the land is forgotten the beast is gone from the
## world and stands there again when somebody comes back, and one caught far from everybody (ActionsTame.step_far_traps) is only
## in that record till then. Its days run from when it stands there.

## Seconds between two looks at the traps that hold a beast.
const TRAPS_EVERY := 0.5
## How far (world units) a spring frightens the others, and for how many seconds; how long one let out runs.
const SPRUNG_SCARES := 8.0
const SPRUNG_SECONDS := 6.0
const LET_OUT_RUNS := 8.0
## Where in the pit a beast stands (cells from its north-west corner): near the north side, in sight over the south edge; how
## far about there it treads, and how far onto the cover it comes before that breaks.
const PIT_SPOT := Vector2(1.5, 1.05)
const PIT_TREADS := Vector2(0.45, 0.15)
const PIT_EDGE := 0.3
## The ring round a snare's stem its beast tugs in (world units), how far (radians) from due east or west, the seconds it stands between two tugs, with nobody near and
## with somebody within TUG_NEAR, and its pace then.
const ROPE_LONG := Vector2(0.95, 1.3)
const ROPE_SWING := 0.7
const TUGS := Vector2(1.6, 4.0)
const TUGS_NEAR := Vector2(0.3, 1.1)
const TUG_NEAR := 5.0
const TUG_PACE := 0.4
## How far past both bodies (world units) a caught one strikes, how far up or down, and the seconds between two blows.
const HELD_REACH := 0.45
const HELD_HIGH := 1.3
const HELD_EVERY := 2.2
## How far (world units) whoever set the trap is told of a catch.
const TOLD_WITHIN := 40.0

var _traps_timer := 0.0
## The beasts in the traps, by the trap's cell.
var _trapped := {}


## Looks after the beasts the traps hold: one that died is out of its trap, one gone with its land comes back with it.
func step_big_traps(delta: float) -> void:
	_traps_timer -= delta
	if _traps_timer > 0.0 or placed == null or placed.big_traps.is_empty() and _trapped.is_empty():
		return
	_traps_timer = TRAPS_EVERY
	for cell: Vector3i in _trapped.keys():
		if not _trapped[cell].gone and trap_of(_trapped[cell]).is_empty():
			# Taken away under it.
			_let_out(_trapped[cell])
	for e: Dictionary in placed.big_traps:
		if e.held.is_empty():
			continue
		var a: Animal = _trapped.get(e.cell)
		if a != null and not a.gone:
			e.held.health = a.health
			continue
		_trapped.erase(e.cell)
		if a != null and a.health <= 0 or not AiRules.SPECIES.has(e.held.kind) or e.held.until >= 0.0 and _now() >= e.held.until:
			e.held = {}
		elif world.chunk_at(e.cell.x, e.cell.z) != null:
			_put_back(e)


## The trap beast `a` is in as it is now, {} when it is gone.
func trap_of(a: Animal) -> Dictionary:
	if placed == null or a.trap == null or a.gone:
		return {}
	for e: Dictionary in placed.big_traps:
		if e.cell == a.trap and not e.held.is_empty():
			return e
	return {}


## The beast trap `e` keeps stands in it again.
func _put_back(e: Dictionary) -> void:
	var held: Dictionary = e.held
	var at := _spot_in(e, 0.0)
	at.y = _bottom(e)
	var a := _add(held.kind, at, held.tint)
	a.health = clampi(held.health, 1, maxi(1, a.health))
	_hold(a, e)


## Whether beast `a` that came to where it is now set foot on a trap: it is caught then.
func _treads_on(a: Animal) -> bool:
	if placed == null or placed.set_traps.is_empty() or a.trap != null or a.owner >= 0 or a.gone or a.aloft():
		return false
	var e: Dictionary = placed.set_traps.get(Vector2i(floori(a.pos.x / CELL), floori(a.pos.z / CELL)), {})
	if e.is_empty() or Placed.is_pit(e) and not _well_on(e, a.pos) or absf(a.pos.y - _level(e)) > MAX_STEP or not AiRules.is_large(a.kind, AiRules.SPECIES[a.kind]):
		return false
	catch_in(e, a)
	return true


## Whether `at` is PIT_EDGE inside the edges of the cover `e`.
static func _well_on(e: Dictionary, at: Vector3) -> bool:
	var x: float = at.x / CELL - e.cell.x
	var z: float = at.z / CELL - e.cell.z
	return minf(x, z) >= PIT_EDGE and maxf(x, z) <= Placed.PIT_WIDE - PIT_EDGE


## The height (world units) of the ground round trap `e`, and of where its beast stands.
static func _level(e: Dictionary) -> float:
	return (e.cell.y + (1 if Placed.is_pit(e) else 0)) * CELL


func _bottom(e: Dictionary) -> float:
	return ground((e.cell.x + 1.5) * CELL, (e.cell.z + 1.5) * CELL) if Placed.is_pit(e) else _level(e)


## Trap `e` goes off with beast `a` in it: it eats the bait if there is one it eats, the others near take fright, whoever set
## the trap is told of it if they are about.
func catch_in(e: Dictionary, a: Animal) -> void:
	_eat_bait(e, AiRules.SPECIES[a.kind])
	e = placed.spring(e, {"kind": a.kind, "tint": a.tint, "health": a.health, "until": -1.0})
	if a.foe != null:
		_calm_down(a)
	if Placed.is_pit(e):
		# It slides down to where it treads.
		var spot := (Vector2(e.cell.x, e.cell.z) + PIT_SPOT) * CELL
		var about := PIT_TREADS * CELL
		a.pos = Vector3(clampf(a.pos.x, spot.x - about.x, spot.x + about.x), _bottom(e), clampf(a.pos.z, spot.y - about.y, spot.y + about.y))
	_hold(a, e)
	var mid := Placed.center(e)
	startle(Vector2(mid.x, mid.z), SPRUNG_SCARES, SPRUNG_SECONDS)
	for who in people:
		if who.get("id") is int and who.id == int(e.get("by", -1)) and who.has_method("say") and mid.distance_to(who.position) < TOLD_WITHIN:
			who.say(Lang.line("[s_is_in_your_pit]" if Placed.is_pit(e) else "[s_is_in_your_snare]", [AiRules.SPECIES[a.kind].title]))


## A beast of `kind` is caught in trap `e` far from everybody.
func catch_far(e: Dictionary, kind: String) -> void:
	var spec: Dictionary = AiRules.SPECIES[kind]
	_eat_bait(e, spec)
	placed.spring(e, {"kind": kind, "tint": 0, "health": int(spec.health), "until": -1.0})


## Takes one of what lures a beast of species `spec` out of trap `e`.
static func _eat_bait(e: Dictionary, spec: Dictionary) -> void:
	for food: String in bait_of(spec):
		if e.items != null and e.items.remove(food, 1) > 0:
			return


## What lures animals of species `spec` to a trap: its `trap_bait`, else its `tame_food`.
static func bait_of(spec: Dictionary) -> Array:
	var bait: Array = spec.get("trap_bait", [])
	return bait if not bait.is_empty() else spec.get("tame_food", [])


## Beast `a` is held by trap `e` from now on.
func _hold(a: Animal, e: Dictionary) -> void:
	if e.held.until < 0.0:
		e.held.until = _now() + (float(Items.get_item(e.item).holds_days) if Placed.is_pit(e) else float(AiRules.SPECIES[a.kind].tears_days))
	a.trap = e.cell
	_trapped[e.cell] = a
	leave_flock(a)
	a.fare = null
	a.meal = []
	a.state = "pit" if Placed.is_pit(e) else "held"
	a.cause = ""
	a.prey = null
	a.raid = null
	a.bait = Vector3.INF
	a.climb = false
	a.hurt = 0.0
	a.warn = 0.0
	a.bite = 0.0
	a.bite_wait = 1.0
	a.idle = 0.0
	a.vel = Vector2.ZERO
	a.looked = Vector3(INF, 0.0, INF)
	a.target = a.pos
	if not Placed.is_pit(e):
		# The first tug at once, away from the stem.
		a.target = _spot_in(e, 1.0, signf(a.pos.x - Placed.rope_from(e).x))
		a.target.y = a.pos.y
		a.pace = TUG_PACE


## A step of `dt` seconds of beast `a` in its trap.
func _held_step(a: Animal, spec: Dictionary, dt: float) -> void:
	var e := trap_of(a)
	if e.is_empty() or a.owner >= 0 or _now() >= e.held.until or Placed.is_pit(e) and a.pos.y > _level(e) - (Placed.PIT_DEEP - 0.5) * CELL:
		_let_out(a)
		return
	a.bite_wait = maxf(0.0, a.bite_wait - dt)
	match a.state:
		"windup":
			a.bite -= dt
			if a.foe != null and a.bite > LOCKS:
				_aim_at(a)
			a.target = a.pos
			if a.bite <= 0.0:
				a.state = "bite"
				a.pace = 0.0
				a.bite = blow_time(spec)
		"bite":
			a.bite -= dt
			if a.bite <= 0.0:
				for who in people:
					if _reachable(a, who) and _within_blow(a, who):
						_land_bite(a, spec, who)
				_rest_held(a, e)
		_:
			var near: Variant = null
			var near_d := INF
			for who in people:
				var d := a.pos.distance_to(who.position)
				if d < near_d:
					near = who
					near_d = d
			if near != null and a.bite_wait <= 0.0 and _within_blow(a, near) and _reachable(a, near) and _fighter(a, spec):
				a.foe = near
				a.foe_vel = Vector2.ZERO
				_wind_up(a, spec)
				a.pace = 0.0
				a.target = a.pos
			elif a.idle <= 0.0 and a.pos.distance_to(a.target) < 0.12:
				var wait := TUGS_NEAR if near_d < TUG_NEAR else TUGS
				a.idle = rng.randf_range(wait.x, wait.y)
				a.target = _spot_in(e, 1.0)
				a.target.y = a.pos.y
			a.pace = TUG_PACE if a.idle <= 0.0 else 0.0
	_move(a, spec, dt)


## Beast `a` is done with a blow from trap `e`.
func _rest_held(a: Animal, e: Dictionary) -> void:
	a.foe = null
	a.hunting = false
	a.rage = 0.0
	a.calm = 0.0
	a.bites = 0
	a.bite = 0.0
	a.bite_wait = HELD_EVERY
	a.idle = 0.0
	a.state = "pit" if Placed.is_pit(e) else "held"


## Whether beast `a` in a trap strikes as far as `who`: at the edge of its pit too.
static func _within_blow(a: Animal, who) -> bool:
	var off := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z)
	return off.length() <= a.radius + PERSON_RADIUS + HELD_REACH and absf(who.position.y - a.pos.y) <= HELD_HIGH


## Somewhere the beast of trap `e` stands (`about` 0: the middle of it), on the level it is on. The one in a snare keeps to the
## east or the west of the stem (`side` 1, -1; 0: either), where the rope is in sight.
func _spot_in(e: Dictionary, about: float, side := 0.0) -> Vector3:
	var corner := Vector3(e.cell) * CELL
	if Placed.is_pit(e):
		var off := PIT_SPOT + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * PIT_TREADS * about
		return corner + Vector3(off.x, 0.0, off.y) * CELL
	var stem := Placed.rope_from(e)
	var mid := Placed.center(e)
	var way := Vector2(mid.x - stem.x, mid.z - stem.z).normalized() if about == 0.0 else Vector2.from_angle(rng.randf_range(-ROPE_SWING, ROPE_SWING))
	if about != 0.0 and (side < 0.0 or side == 0.0 and rng.randf() < 0.5):
		way.x = -way.x
	var at := stem + Vector3(way.x, 0.0, way.y) * rng.randf_range(ROPE_LONG.x, ROPE_LONG.y)
	at.y = corner.y
	return at


## Beast `a` is out of its trap: up over the edge of a pit, on the side nobody is at, and off.
func _let_out(a: Animal) -> void:
	var e := trap_of(a)
	_trapped.erase(a.trap)
	a.trap = null
	a.state = "wander"
	a.foe = null
	a.bite = 0.0
	a.idle = 0.0
	a.think = 0.0
	a.looked = Vector3(INF, 0.0, INF)
	a.target = a.pos
	var mid := a.pos
	if not e.is_empty():
		e.held = {}
		mid = Placed.center(e)
		if Placed.is_pit(e) and a.pos.y < _level(e) - MAX_STEP:
			_climb_out(a, e, mid)
	if a.owner < 0 and not a.gone:
		a.calm = CALM
		a.hurt = LET_OUT_RUNS
		a.hurt_from = Vector3(mid.x, a.pos.y, mid.z)


## Beast `a` climbs out of the pit of trap `e` (its middle `mid`): to the side farthest from the people it can stand on.
func _climb_out(a: Animal, e: Dictionary, mid: Vector3) -> void:
	var best := -INF
	var to := a.pos
	for i in 8:
		var way := Vector2.from_angle(i * TAU / 8.0) * (Placed.PIT_WIDE * 0.5 + 0.9) * CELL
		var at := Vector3(mid.x + way.x, 0.0, mid.z + way.y)
		at.y = _floor(AiRules.SPECIES[a.kind], at.x, at.z)
		if absf(at.y - _level(e)) > MAX_STEP * 1.5:
			continue
		var clear := 10.0 - i * 0.01
		for who in people:
			clear = minf(clear, at.distance_to(who.position))
		if clear > best:
			best = clear
			to = at
	a.pos = to
	a.target = to
