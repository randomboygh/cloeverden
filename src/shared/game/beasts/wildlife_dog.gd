extends "res://src/shared/game/beasts/wildlife_company.gd"
## Wildlife, the dog raised from a wolf's pup (decision 375, backlog 2ав line 7). A dog is any walker whose species
## `heals_days` (Dogs.goes); what more it does are data of its species:
##   - `guards`: round its owner, or round the spot it was told to stay on, it goes for a beast that is at one of theirs, that
##     comes for a tame one, and, told to stay, for any that `raids`. One no heavier than it `dares` it bites, and that one
##     turns on it; round a heavier one it runs barking, so that beast minds the dog and not its owner. Told to stay it barks
##     at strangers, and never bites a person. A hungry one does none of it.
##   - `watches`: it barks once at a beast that goes for people near its owner.
##   - `searches`: told to (seek), it leads its owner to the nearest wild beast that leaves a trail, and waits for them.
##   - `fetches`: it brings the owner's kill no heavier than that to their feet, and sits barking by a heavier one.
## It flees from nobody. Beaten it does not die: it lies where it fell for `heals_days` days, less for each time it is fed.
## A beast fights a dog as it fights a person (Animal.foe is either; WildlifeStrikes).
## The pup is one of a wild family's young whose species is `raised` into another: taken up at its home or by its mother (rob),
## and then the whole family goes for who took it.

const DogWay := preload("res://src/shared/game/beasts/dog_way.gd")

## How far (world units) from its owner a dog is still by them, from how far it runs after them, and past how far, nobody
## seeing it, it comes to them by a way of its own.
const BESIDE_OWNER := 1.8
const SIDE_TURN := 1.1
const RUNS_AFTER := 3.6
const LEFT_BEHIND := 24.0
const COMES_AT := Vector2(12.0, 16.0)
## The share of its speed it trots at.
const TROT := 0.5
## Seconds before one that found no way to its owner looks for one again.
const LOOKS_AGAIN := 4.0
## Seconds its owner stands before it sits down by them.
const SITS_AFTER := 4.0
## Seconds of its fury, how much farther than it `guards` it goes after a beast it is at.
const DOG_RAGE := 14.0
const GOES_ON := 1.6
## The ring it runs round a beast too heavy for it at (world units), and how likely at a thought that one turns to it.
const BAIT_RING := 2.6
const BAIT_PACE := 0.75
const BAITS := 0.4
## The seconds between two barks: at a beast it is at, at a stranger, by a kill; how near a stranger is barked at (world units).
const BARKS := Vector2(2.0, 3.2)
const BARKS_AT := 7.0
## A search: its seconds, how far ahead of its owner it goes (world units), how near the beast it stops and barks.
const SEEKS := 120.0
const LEADS_BY := 4.5
const FOUND := 7.0
## How far from its owner a kill is brought from (world units), from how far it is worth it, how near them it is laid down,
## and the seconds a dog sits by one too heavy.
const FETCH_FAR := 24.0
const FETCH_LEAST := 2.5
const GIVES := 1.3
const BY_KILL := 40.0
## The share of the days it lies that a feeding takes off.
const FED_HEALS := 0.25
## Seconds the family of a pup taken away goes after who has it.
const ROBBED := 40.0

## Dog `a` barks, at `beast` (null: at a stranger or by a kill).
signal barked(a: Animal, beast)
## How tame animal `a` is kept, or what it holds, changed otherwise than in the yard (Yard.tell).
signal kept_otherwise(a: Animal)
## Something lies on the ground in chunk `key`: as WorldActions.drops_changed.
signal laid(key: Vector2i)
## Animal `a` bit animal `other`: a dog a beast, or a beast a dog.
signal nipped(a: Animal, other: Animal)

## The last kill of each person by their number: [chunk key, the drop (WorldData.drops), seconds a dog sits by it yet] (felled).
var _kills := {}


## The dogs and cats whose way is looked for, one after another.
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


## Person number `owner` killed the beast whose body is drop `d` of chunk `key`: a dog of theirs near brings it.
func felled(owner: int, key: Vector2i, d: Array) -> void:
	if not d.is_empty():
		_kills[owner] = [key, d, BY_KILL]


## What tame dog `a` does (from _decide, which it never gets past).
func _dog(a: Animal, spec: Dictionary) -> void:
	if Dogs.lies(a):
		if _now() < a.lies_till:
			a.state = "rest"
			a.cause = "hurt"
			a.target = a.pos
			return
		a.lies_till = -1.0
		a.health = int(spec.health)
		a.state = "wander"
		kept_otherwise.emit(a)
		_say_owner(a, "[dog_is_up]", [Bonds.called(a)])
	var owner: Variant = owner_of(a)
	if owner != null and owner.is_dead():
		owner = null
	if _dog_fights(a, spec, owner):
		return
	if a.seeks != null and _leads_on(a, owner):
		return
	if _fetches(a, spec, owner):
		return
	if a.going.is_finite():
		_keep_by_owner(a)
		return
	if not a.stay.is_finite() and owner != null:
		_heel(a, spec, owner)
		return
	if _barks_at_strangers(a, spec):
		return
	_keep_by_owner(a)
	if a.idle > 0.0 and a.id % 3 != 0:
		a.state = "sit"


## Dog `a` goes with its `owner`: after them at a trot or a run, beside them it stands and by and by sits down.
func _heel(a: Animal, spec: Dictionary, owner) -> void:
	a.cause = "owner"
	a.idle = 0.0
	var at: Vector3 = owner.position
	var d := _flat(a.pos, at)
	if d > LEFT_BEHIND and _comes_round(a, spec, at):
		a.way = null
		return
	if d <= BESIDE_OWNER and (a.way == null or walks_to(a, at) > 0.0):
		a.way = null
		if a.state != "sit":
			if a.state != "wander":
				a.sat_for = 0.0
			a.state = "sit" if a.sat_for > SITS_AFTER else "wander"
		a.target = a.pos
		return
	if _round_to(a, at, d > RUNS_AFTER):
		return
	# Several of one owner's come each to its own side of them, not in one heap.
	var off := Vector2(a.pos.x - at.x, a.pos.z - at.z).normalized().rotated((a.id % 3 - 1) * SIDE_TURN) * BESIDE_OWNER * 0.6
	_trot_to(a, at + Vector3(off.x, 0.0, off.y), d > RUNS_AFTER)


## Dog `a`, stopped by a fence or a wall on its way to its owner at `at`, goes round by the open gate or door, looked for a few
## cells a tick (DogWay); false while nothing stops it or there is no way.
func _round_to(a: Animal, at: Vector3, runs: bool) -> bool:
	if a.way == null:
		if not (a.state in ["heel", "gallop"] and a.target == a.pos) or a.lost_till > _now() or walks_to(a, at) > 0.0:
			return false
		a.way = DogWay.new(self, a, at)
		_seeking.append(a)
	a.think = WAY_THINK
	if a.way.state == WayIn.LOOKING:
		if not a in _seeking:
			_seeking.append(a)
		a.state = "heel"
		a.target = a.pos
		return true
	if a.way.state != WayIn.OPEN:
		a.way = null
		a.lost_till = _now() + (clock.days(LOOKS_AGAIN) if clock != null else 0.0)
		return false
	if a.way.inside() or walks_to(a, at) > 0.0:
		# The end of it, or its owner in plain sight: straight on, or another way from here.
		a.way = null
		return false
	a.state = "gallop" if runs else "heel"
	a.pace = TROT
	var to: Vector3 = a.way.next(a.pos, a.way.leads)
	a.target = Vector3(to.x, a.pos.y, to.z)
	return true


## Dog `a` walks to `at`, or `runs`; stopped by a step or a trunk it goes round by the same side each time.
func _trot_to(a: Animal, at: Vector3, runs: bool) -> void:
	var stopped := a.state in ["heel", "gallop"] and a.target == a.pos and _flat(a.pos, at) > 0.6
	a.state = "gallop" if runs else "heel"
	a.pace = TROT
	a.idle = 0.0
	a.target = Vector3(at.x, a.pos.y, at.z)
	if stopped:
		var aside := Vector2(at.x - a.pos.x, at.z - a.pos.z).normalized().rotated(1.2 if a.id % 2 == 0 else -1.2) * 2.0
		a.target = a.pos + Vector3(aside.x, 0.0, aside.y)


## Dog `a`, left far behind (over water, up a cliff), is near `at` again, out of everybody's sight; false where it cannot be.
func _comes_round(a: Animal, spec: Dictionary, at: Vector3) -> bool:
	if _seen_from(a.pos):
		return false
	for i in 6:
		var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(COMES_AT.x, COMES_AT.y)
		var to := Vector3(at.x + way.x, at.y, at.z + way.y)
		var y := _floor(spec, to.x, to.z)
		if y <= 0.0 or absf(y - at.y) > 3.0 or _seen_from(to):
			continue
		a.pos = Vector3(to.x, y, to.z)
		a.target = a.pos
		a.vel = Vector2.ZERO
		a.looked = Vector3(INF, 0.0, INF)
		return true
	return false


# --- The guard -------------------------------------------------------------

## The fight of dog `a` for its `owner` (null: away) and theirs: true while it is at a beast.
func _dog_fights(a: Animal, spec: Dictionary, owner) -> bool:
	var reach := float(spec.get("guards", 0.0))
	if reach <= 0.0:
		return false
	var post: Vector3 = a.stay if a.stay.is_finite() else (owner.position if owner != null else a.pos)
	if a.foe != null:
		# One that runs away is seen off as far as the dog guards, no farther.
		var far := reach if a.foe is Animal and a.foe.state == "flee" else reach * GOES_ON
		if a.rage > 0.0 and _reachable(a, a.foe) and _flat(post, a.foe.position) < far:
			_at_beast(a, spec, a.foe)
			return true
		_calm_down(a)
		a.calm = 0.0
	if a.food <= 0.0 and float(spec.get("eats", 0.0)) > 0.0:
		return false
	var b := _intruder(a, spec, post, reach)
	if b == null:
		_warns_once(a, spec, post)
		return false
	_go_for(a, b, false)
	a.rage = DOG_RAGE
	a.seeks = null
	_bark(a, b)
	_at_beast(a, spec, b)
	return true


## Dog `a` is at beast `b`: bites one it dares, else runs round it so that it minds the dog.
func _at_beast(a: Animal, spec: Dictionary, b: Animal) -> void:
	a.idle = 0.0
	if a.bark_wait <= 0.0:
		_bark(a, b)
	if float(AiRules.SPECIES[b.kind].mass) <= float(spec.get("dares", 0.0)):
		_close_in(a, spec)
		return
	# It never leaps from this ring.
	a.bite_wait = maxf(a.bite_wait, 3.0)
	if _flat(a.pos, b.pos) > BAIT_RING * 1.7:
		a.state = "charge"
		a.target = b.pos
		return
	if a.state != "circle":
		a.spin = 1.0 if a.id % 2 == 0 else -1.0
	a.state = "circle"
	a.pace = BAIT_PACE
	_go_round(a, b.pos, BAIT_RING)
	if b.foe != a and not b.state in STRIKES and rng.randf() < BAITS:
		b.raid = null
		_go_for(b, a, false)


## The nearest wild beast within `reach` of `post` dog `a` goes for, null for none; one caught in a trap it lets be.
func _intruder(a: Animal, _spec: Dictionary, post: Vector3, reach: float) -> Animal:
	var best: Animal = null
	var best_d := reach
	for b in animals:
		if b.owner >= 0 or b.gone or b.health <= 0 or b.aloft() or b.hurt > 0.0 or b.trap != null or AiRules.BORN.has(b.kind):
			continue
		var d := _flat(post, b.pos)
		if d >= best_d or not _reachable(a, b):
			continue
		var at_us: bool = b.foe != null and _with(a.owner, b.foe.owner if b.foe is Animal else _number(b.foe))
		if at_us or b.raid != null or a.stay.is_finite() and AiRules.SPECIES[b.kind].get("raids", false):
			best = b
			best_d = d
	return best


## Dog `a` barks once at a beast that goes for people within its species' `watches` of `post`.
func _warns_once(a: Animal, spec: Dictionary, post: Vector3) -> void:
	var reach := float(spec.get("watches", 0.0))
	if reach <= 0.0 or a.bark_wait > 0.0:
		return
	for b in animals:
		if b.id == a.warned_of or b.owner >= 0 or b.gone or b.inside() or _flat(post, b.pos) > reach:
			continue
		var bs: Dictionary = AiRules.SPECIES[b.kind]
		if _fighter(b, bs) and not bs.get("patient", false):
			a.warned_of = b.id
			_bark(a, b)
			return


## Dog `a` told to stay barks at a person near who is not of its owner's; true while one is there.
func _barks_at_strangers(a: Animal, spec: Dictionary) -> bool:
	if float(spec.get("guards", 0.0)) <= 0.0 or a.food <= 0.0 and float(spec.get("eats", 0.0)) > 0.0:
		return false
	for who in people:
		if _with(a.owner, _number(who)) or not _alive(who) or _flat(a.pos, who.position) > BARKS_AT or absf(a.pos.y - who.position.y) > 3.0:
			continue
		a.state = "wander"
		a.cause = "stranger"
		_face_off(a, who)
		if a.bark_wait <= 0.0:
			_bark(a, null)
		return true
	return false


func _bark(a: Animal, beast) -> void:
	a.bark_wait = rng.randf_range(BARKS.x, BARKS.y)
	barked.emit(a, beast)


## The number of person `who` (as owner_of).
static func _number(who) -> int:
	return int(who.id) if "id" in who else 0


## Whether people number `one` and `other` are the same or of one team.
func _with(one: int, other: int) -> bool:
	if one == other:
		return true
	var land = placed.territory if placed != null else null
	return land != null and land.teams != null and land.teams.together(one, other)


# --- The search ------------------------------------------------------------

## Dog `a` is told to search: whether it took up a trail, that of the nearest wild beast it smells.
func seek(a: Animal) -> bool:
	var reach := float(AiRules.SPECIES[a.kind].get("searches", 0.0))
	if reach <= 0.0 or Dogs.lies(a) or a.foe != null or a.carries != "":
		return false
	a.seeks = null
	for b in animals:
		if b.owner >= 0 or b.gone or b.health <= 0 or b.aloft() or AiRules.BORN.has(b.kind) or AiRules.SPECIES[b.kind].track == "":
			continue
		var d := _flat(a.pos, b.pos)
		if d < reach:
			reach = d
			a.seeks = b
	if a.seeks == null:
		return false
	a.seek_left = SEEKS
	a.stay = Vector3.INF
	a.idle = 0.0
	a.think = 0.0
	return true


## Dog `a` leads its `owner` on to the beast it smelt; false once that is over.
func _leads_on(a: Animal, owner) -> bool:
	var b: Animal = a.seeks
	if owner == null or b.gone or b.owner >= 0 or a.seek_left <= 0.0 or _flat(a.pos, owner.position) > LEFT_BEHIND:
		a.seeks = null
		if owner != null:
			_say_owner(a, "[dog_lost_the_trail]", [Bonds.called(a)])
		return false
	a.cause = "trail"
	var d := _flat(a.pos, b.pos)
	if d < FOUND:
		a.seeks = null
		a.warned_of = b.id
		_face_at(a, b.pos)
		a.state = "sit"
		_bark(a, b)
		_say_owner(a, "[dog_found]", [Bonds.called(a), AiRules.SPECIES[b.kind].title])
		return true
	if _flat(a.pos, owner.position) > LEADS_BY and _flat(owner.position, b.pos) > d:
		# It waits for them.
		a.state = "sit"
		_face_at(a, owner.position)
		return true
	_trot_to(a, b.pos, _flat(a.pos, owner.position) < LEADS_BY * 0.4)
	return true


func _face_at(a: Animal, at: Vector3) -> void:
	a.target = a.pos
	if absf(at.x - a.pos.x) > 0.1:
		a.facing = signf(at.x - a.pos.x)


# --- The kill --------------------------------------------------------------

## Dog `a` that goes with its `owner` sees to their kill: true while it does.
func _fetches(a: Animal, spec: Dictionary, owner) -> bool:
	var most := float(spec.get("fetches", 0.0))
	if most <= 0.0:
		return false
	if a.carries != "":
		if owner == null or _flat(a.pos, owner.position) < GIVES or _flat(a.pos, owner.position) > FETCH_FAR * 1.5:
			lay_prey(a)
			return false
		a.cause = "prey"
		_trot_to(a, owner.position, _flat(a.pos, owner.position) > RUNS_AFTER)
		return true
	if owner == null or a.stay.is_finite() or not _kills.has(a.owner):
		return false
	var kill: Array = _kills[a.owner]
	var at: Vector3 = kill[1][1]
	var off := _flat(at, owner.position)
	if not _lies(kill) or off > FETCH_FAR or off < FETCH_LEAST or kill[2] <= 0.0 or absf(at.y - a.pos.y) > 4.0:
		_kills.erase(a.owner)
		return false
	a.cause = "prey"
	var heavy := float(AiRules.SPECIES.get(str(kill[1][3].body), {}).get("mass", INF)) > most
	if _flat(a.pos, at) > (1.2 if heavy else 0.6):
		_trot_to(a, at, true)
		# One it cannot come at is let be in the end.
		kill[2] -= 0.5
		return true
	if heavy:
		a.state = "sit"
		_face_at(a, owner.position)
		kill[2] -= 0.5
		if a.bark_wait <= 0.0:
			_bark(a, null)
		return true
	_kills.erase(a.owner)
	var list: Array = world.drops.get(kill[0], [])
	for i in list.size():
		if is_same(list[i], kill[1]):
			var d: Array = world.take_drop(kill[0], i)
			a.carries = d[0]
			a.carries_q = int(d[3].get("q", Items.NORMAL_QUALITY))
			laid.emit(kill[0])
			kept_otherwise.emit(a)
			break
	return true


## Dog `a` lays down what is in its mouth.
func lay_prey(a: Animal) -> void:
	if a.carries == "":
		return
	var item := a.carries
	a.carries = ""
	if Items.has(item):
		world.heap_drop(item, a.pos + Vector3(a.facing * 0.4, 0.0, 0.0), 1, _home_dice.randf() * TAU, a.carries_q)
		laid.emit(LandWorld.chunk_key(floori(a.pos.x / CELL), floori(a.pos.z / CELL)))
	kept_otherwise.emit(a)


# --- Blows -----------------------------------------------------------------

func _reachable(a: Animal, who) -> bool:
	if not who is Animal:
		return super(a, who)
	return not who.gone and who.health > 0 and not who.aloft() and not Dogs.lies(who) and absf(who.pos.y - a.pos.y) <= MAX_STEP * 3.0


## Beast `a` that fights a dog strikes it too.
func _struck_by(a: Animal) -> Array:
	return people + [a.foe] if a.foe is Animal else people


## Two beasts at each other keep their eyes on one another: a leap follows the one it is aimed at (a person has to dodge it,
## a beast does not).
func _strike_step(a: Animal, spec: Dictionary, dt: float) -> void:
	if a.foe is Animal and not a.struck and spec.strike == "leap":
		_aim_at(a)
		if a.pos.distance_to(a.foe.pos) <= _catch_reach(a, a.foe):
			# Their bodies keep them farther apart than a person's would.
			a.struck = true
			_land_bite(a, spec, a.foe)
	if a.foe != null:
		super(a, spec, dt)


func _land_bite(a: Animal, spec: Dictionary, who) -> void:
	if not who is Animal:
		if a.owner < 0:
			super(a, spec, who)
		return
	var power := roundi(float(spec.bite))
	if who.owner < 0 and who.health <= power:
		_died(who, true)
		die(who)
	else:
		hurt(who, power, a.pos, a)
	nipped.emit(a, who)
	a.bites += 1
	if a.owner >= 0:
		a.rage = maxf(a.rage, DOG_RAGE * 0.5)
	elif a.bites >= DEFEND_BITES:
		_calm_down(a)


func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if a.gone or not Dogs.is_one(a):
		return super(a, power, from, by, lands)
	if Dogs.lies(a):
		return false
	if by != null and not by is Animal:
		Bonds.struck(a)
	a.health -= maxi(1, power)
	if a.health > 0:
		return false
	a.health = 1
	lay_prey(a)
	_calm_down(a)
	a.calm = 0.0
	a.seeks = null
	a.going = Vector3.INF
	a.lies_till = _now() + float(AiRules.SPECIES[a.kind].heals_days)
	a.state = "rest"
	a.target = a.pos
	a.vel = Vector2.ZERO
	kept_otherwise.emit(a)
	_say_owner(a, "[dog_is_beaten]", [Bonds.called(a)])
	return false


## Dog `a` was fed: wounded, it gets up the sooner.
func nursed(a: Animal) -> void:
	if Dogs.lies(a):
		a.lies_till = maxf(0.0, a.lies_till - float(AiRules.SPECIES[a.kind].heals_days) * FED_HEALS)


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	super(a, spec, dt)
	if a.owner < 0 or not Dogs.goes(spec):
		return
	a.bark_wait = maxf(0.0, a.bark_wait - dt)
	a.seek_left = maxf(0.0, a.seek_left - dt)
	a.sat_for += dt
	if a.health < int(spec.health) and not Dogs.lies(a) and a.foe == null and clock != null:
		# Whole again in the days it would lie.
		a.mend += clock.days(dt) / float(spec.heals_days) * float(spec.health)
		if a.mend >= 1.0:
			a.health = mini(int(spec.health), a.health + int(a.mend))
			a.mend = 0.0


# --- The pup ---------------------------------------------------------------

## The young one `who` can take up: of a kind `raised` into another, in its home by them or itself within `reach` world units;
## null for none. `list`: the animals or a client's copies of them.
static func pup_by(list: Array, who, reach: float) -> Variant:
	var best: Variant = null
	var best_d := reach
	for a in list:
		if a.owner >= 0 or a.gone or AiRules.SPECIES[a.kind].raised == "" or absf(a.pos.y - who.position.y) > 1.5:
			continue
		var d: float = Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length() - (HOME_SIDE if a.inside() else a.radius)
		if d < best_d:
			best = a
			best_d = d
	return best


## The half of a home's side, for one inside it (world units).
const HOME_SIDE := 1.0


## `who` takes up young one `pup`: it is out of the world, and its family wakes and goes for them.
func rob(pup: Animal, who) -> void:
	var e := home_of(pup)
	var family: Array[Animal] = []
	var lead := pup.lead if pup.lead != null else pup.dam
	for a in animals:
		if a != pup and not AiRules.BORN.has(a.kind) and lead != null and (a == lead or a.lead == lead or a == pup.dam):
			family.append(a)
	_remove(pup)
	for a in family:
		if a.inside():
			_come_out(a, e, who.position)
		elif a.pos.distance_to(who.position) > YOUNG_NEAR * 2.0:
			continue
		a.woken = WOKEN
		if _fighter(a, AiRules.SPECIES[a.kind]) and _reachable(a, who):
			a.calm = 0.0
			a.hurt = 0.0
			_go_for(a, who, false)
			a.rage = ROBBED


# --------------------------------------------------------------------------

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _say_owner(a: Animal, line: String, values: Array) -> void:
	var owner: Variant = owner_of(a)
	if owner != null and owner.has_method("say"):
		owner.say(Lang.line(line, values))
