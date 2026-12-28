extends "res://src/shared/game/beasts/wildlife_run.gd"
## Wildlife, the flight of the flocks: the birds a rare phenomenon brings overhead (its record's `flocks`, Phenomena; geese,
## cranes and swans going north in spring and south in autumn). While it runs, a wedge of them comes over the people nought
## to two times a day (its `flocks_a_day`, the same times for everyone) from beyond their screens, goes over by a line of
## its own and is gone; of the kinds one of those whose land it is (a creature's `biomes`). Some come down: onto water near
## the way (a kind that swims) or onto open grass, rest there a while as any bird of their kind, and rise together, when
## they have rested or when one of them takes fright, to go on their way. One that hears a bird call blown (call_flock)
## turns round and comes down near the one who blew it. Where a flock rested lies what its kind sheds (a creature's
## `sheds`: down). They are beside the numbers of the land, as the fish of a run.

## What a flock left lies in chunk `key`.
signal strewn(key: Vector2i)

const Gestures := preload("res://src/shared/game/people/gestures.gd")

## Seconds between two looks at whether a flock is due and which are to be let go.
const FLOCK_LOOK := 1.0
## A wedge starts so far from the one it goes over (world units), its line passes them no farther than FLOCK_ASIDE, and it
## is gone past FLOCK_KEEP from everyone.
const FLOCK_FROM := 46.0
## The flocks of a day come between these shares of it: from the dawn till late in the evening, the last of them by the moon.
const FLOCK_HOURS := Vector2(0.24, 0.96)
## On the day the phenomenon begins one comes for certain, or on the next when less than this of the day is left.
const FLOCK_FIRST := 0.2
## A look so much later than the last one (days) finds them gone by: a night slept through.
const FLOCK_MISSED := 0.02
## People this near one another (world units) have one flock, not one each; one so far under the ground has none.
const FLOCK_SHARED := 24.0
const FLOCK_UNDER := 6.0
## While the playtest page holds the phenomenon (Calendar.PINNED) one comes every so many seconds, the first of them so
## soon, and comes down only while none rests.
const FLOCK_PINNED := 20.0
const FLOCK_PINNED_FIRST := 3.0
const FLOCK_ASIDE := 4.0
const FLOCK_KEEP := 52.0
## The way it goes differs from straight north or south by so much at most (radians).
const FLOCK_SWAY := 0.5
## How each bird stands to the one ahead of it: a length of its species' `rank` behind it and so much of one aside (each
## wedge is as wide open as it happens to be); how far it drifts about that place.
const RANK_DRIFT := 0.14
const WEDGE_OPEN := Vector2(0.72, 0.95)
## How high over the highest ground and crowns under it a wedge goes (world units), how far ahead it looks for them, and
## how fast it rises and sinks to that height.
const FLOCK_HIGH := 6.0
const FLOCK_AHEAD: Array[float] = [0.0, 4.0, 8.0, 12.0]
const FLOCK_RISE := 1.6
## A bird in the air is looked at (Animal.near) from so many of its heights off a screen's edge: it is drawn as far up the
## screen as it is high, and its shadow falls about as far from it.
const FLOCK_SEEN := 2.0
## A bird comes down over the last so many units of its way, slowing to this share of its speed; over the last BRAKE_LEN it
## brakes, its feet out, and over the last SKID_LEN they are on the ground or in the water and it all but stops. How far its
## place is from the one it had in the wedge, at most, so they come down in no order.
const DOWN_LEN := 15.0
const DOWN_SLOW := 0.5
const DOWN_CURVE := 1.1
const BRAKE_LEN := 2.1
const SKID_LEN := 1.1
const SKID_SLOW := 0.16
const DOWN_ASTRAY := 0.9
## Two of them are given places no nearer than this to each other.
const DOWN_APART := 0.6
## The place a flock comes down on lies this near the way of its wedge, has room for this many of FLOCK_SPOTS round it, all
## within DOWN_LEVEL of its height, and is this much farther from everyone than one who walks would frighten it from (world
## units, Wildlife.notice).
const DOWN_NEAR := 14.0
const DOWN_ROOM := 9
const DOWN_LEVEL := 1.0
const DOWN_OFF := 0.8
## So many places are tried for it, and so many for one that a bird call brings; there a place is taken for on the screen this
## far inside the edge told (world units), which the client tells 4 farther out than it is (Mirror.SEEN_MARGIN).
const DOWN_TRIES := 40
const CALL_TRIES := 160
const DOWN_INSIDE := 5.0
const FLOCK_SPOTS := 12
## The angle from each place looked at for a flock that was called to the next, as the seeds of a sunflower lie: evenly all round.
const SEEDS_APART := PI * (3.0 - sqrt(5.0))
## It rests this long (seconds), by night till the morning.
const FLOCK_REST := Vector2(150.0, 320.0)
## A flock a bird call called turns no faster than this (radians a second) and takes to a turn so fast (a second more); it comes
## down once it flies at its place, no more than CALL_STRAIGHT off it (radians) and no nearer to it than this share of DOWN_LEN:
## one too near flies on and comes round.
const CALL_TURN := 0.5
const CALL_EASE := 0.5
const CALL_STRAIGHT := 0.3
const CALL_NEAR := 0.7
## Every bird of a flock that rested this long (seconds) leaves what it sheds by this chance, fewer the sooner it was
## frightened off; the thing lies on dry ground no farther than so many world units from where the bird was.
const SHED_REST := 60.0
const SHED_CHANCE := 0.5
const SHED_FAR := 12.0
## Over the water a bird that brakes or runs to rise goes so high (its middle, world units): its feet are in it.
const FEET_HIGH := 0.34
## Rising: the birds start one after another within so many seconds, run so long on the water (a step or two on the
## ground), climb so many world units a second and take so many seconds to come into the wedge; the flock starts at this
## speed (world units a second) and gains so much of it a second.
const RISE_SPREAD := 1.6
const RISE_RUN := 1.15
const RISE_STEP := 0.3
const RISE_CLIMB := 1.5
const RISE_TIME := 5.5
const RISE_FROM := 1.4
const RISE_GAIN := 1.1


## A flock of one kind a phenomenon brought: a wedge on its way, one coming down, resting or rising.
class Flock:
	var run := ""
	var kind := ""
	## "pass", "down", "rest" or "up".
	var state := "pass"
	## Its leader's place over the ground, its way and the height it goes at (world units).
	var at := Vector2.ZERO
	var way := Vector2.UP
	var high := 0.0
	var speed := 0.0
	## The way it is going to in the end, and how fast it turns now (radians a second).
	var course := Vector2.UP
	var turn := 0.0
	## Whether a bird call called it: to `to`, and only once.
	var called := false
	## Its birds in the order of the wedge, and each one's place in it behind the leader (x aside, y back).
	var birds: Array = []
	var places: Array[Vector2] = []
	## Where it comes down (world units), INF for one that goes over.
	var to := Vector3.INF
	var age := 0.0
	## Seconds it rests yet, and those it rested.
	var rest := 0.0
	var rested := 0.0
	## World units its leader went since it rose.
	var gone := 0.0


## The flocks there are, by their numbers (Animal.flock), and the last number given.
var flocks := {}
var _flock_last := 0
## By a phenomenon's id: when its flocks were looked at last (Clock.now), and the seconds till the next one of one held.
var _flown := {}
var _held := {}
var _flock_wait := 0.0


## The birds of the flocks in the air are looked at by where they are drawn (FLOCK_SEEN), not by the ground under them.
func look_from(from: Array) -> void:
	super(from)
	if flocks.is_empty() or from.is_empty():
		return
	var low: float = from.map(func(view: Array) -> float: return view[0].y).min()
	for f: Flock in flocks.values():
		for a in f.birds:
			if a.flying and not a.near and _on_screen(a.pos, maxf(0.0, a.pos.y - low) * FLOCK_SEEN):
				a.near = true
				a.out = false


## The flocks' step: each on its way, and once a FLOCK_LOOK those sent and let go.
func step_flocks(delta: float) -> void:
	for f: Flock in flocks.values():
		_step_flock(f, delta)
	_flock_wait -= delta
	if _flock_wait > 0.0 or clock == null or not "calendar" in clock:
		return
	_flock_wait = FLOCK_LOOK
	var on: Array = clock.calendar.running.filter(func(p: Array) -> bool: return not Phenomena.get_record(p[0]).get("flocks", []).is_empty())
	for n: int in flocks.keys():
		var f: Flock = flocks[n]
		f.birds = f.birds.filter(func(a) -> bool: return not a.gone)
		if f.birds.is_empty():
			flocks.erase(n)
		elif f.state == "pass" and not _near_people(Vector3(f.at.x, 0.0, f.at.y), FLOCK_KEEP):
			for a in f.birds.duplicate():
				_remove(a)
			flocks.erase(n)
	if on.is_empty():
		_flown.clear()
		_held.clear()
		return
	for p: Array in on:
		if _flock_due(Phenomena.get_record(p[0]), p[1]):
			var full: bool = p[1] == clock.calendar.PINNED and flocks.values().any(func(f: Flock) -> bool: return f.state == "rest")
			for who in _watchers():
				send_flock(Phenomena.get_record(p[0]), who, "", 0, 0 if full else -1)


## Whether a flock of `record`, begun at share `began` of the season, comes now: its time of the day passed since the last look.
func _flock_due(record: Dictionary, began: float) -> bool:
	if began == clock.calendar.PINNED:
		_held[record.id] = float(_held.get(record.id, FLOCK_PINNED_FIRST)) - FLOCK_LOOK
		if _held[record.id] > 0.0:
			return false
		_held[record.id] = FLOCK_PINNED
		return true
	var now: float = clock.now()
	var last: float = _flown.get(record.id, now)
	_flown[record.id] = now
	if now <= last or now - last > FLOCK_MISSED:
		return false
	var start: float = now - (clock.season_part() - began) * clock.season_days
	var day := floori(now)
	var first := day == floori(start) and 1.0 - fposmod(start, 1.0) >= FLOCK_FIRST \
		or day == floori(start) + 1 and 1.0 - fposmod(start, 1.0) < FLOCK_FIRST
	for t: float in flights_of(record, gen.world_seed if gen != null else 0, day, 1 if first else 0, start - day):
		if day + t > last and day + t <= now:
			return true
	return false


## When the flocks of `record` come on day `day` in the world of `seed_value`, as shares of it: as many as its `flocks_a_day`
## says and no fewer than `least`, none before `from_`, each in a part of the day of its own.
static func flights_of(record: Dictionary, seed_value: int, day: int, least := 0, from_ := 0.0) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_value, record.id, day])
	var n := maxi(least, r.randi_range(record.flocks_a_day[0], record.flocks_a_day[1]))
	var out := PackedFloat32Array()
	for i in n:
		out.append(lerpf(maxf(FLOCK_HOURS.x, from_), FLOCK_HOURS.y, (i + r.randf()) / n))
	return out


## Those of the people a flock comes over: one of each FLOCK_SHARED near one another, none deep under the ground.
func _watchers() -> Array:
	var out := []
	for who in people:
		var p := Vector2(who.position.x, who.position.z)
		if who.position.y > ground(p.x, p.y) - FLOCK_UNDER \
				and not out.any(func(o) -> bool: return Vector2(o.position.x, o.position.z).distance_to(p) < FLOCK_SHARED):
			out.append(who)
	return out


## Sends a flock of phenomenon `record` over `who`; `kind` and `n` are drawn when not given, and whether it comes down.
func send_flock(record: Dictionary, who, kind := "", n := 0, lands := -1) -> Flock:
	var land: int = world.biome_at(floori(who.position.x / CELL), floori(who.position.z / CELL))
	var kinds: Array = record.flocks.filter(func(k: String) -> bool: return AiRules.SPECIES.has(k) and lives_in(AiRules.SPECIES[k], land) > 0.0)
	if kinds.is_empty() and kind == "":
		return null
	var f := Flock.new()
	f.run = record.id
	f.kind = kind if kind != "" else kinds[rng.randi() % kinds.size()]
	var spec: Dictionary = AiRules.SPECIES[f.kind]
	var size: Array = spec.flock
	if n <= 0:
		n = rng.randi_range(size[0], size[1])
	f.way = (Vector2.UP if record.flies == "north" else Vector2.DOWN).rotated(rng.randf_range(-FLOCK_SWAY, FLOCK_SWAY))
	f.course = f.way
	f.speed = spec.speed
	var over := Vector2(who.position.x, who.position.z)
	var aside := Vector2(-f.way.y, f.way.x) * rng.randf_range(-FLOCK_ASIDE, FLOCK_ASIDE)
	f.at = over + aside - f.way * FLOCK_FROM
	f.high = _over_ground(f) + FLOCK_HIGH
	if lands != 0 and (lands > 0 or rng.randf() < record.flock_lands):
		f.to = _down_spot(spec, over + aside)
	f.places = wedge(n, spec.rank, rng.randi())
	_flock_last += 1
	for i in n:
		var p := _in_rank(f, i)
		var a := _add(f.kind, p)
		a.run = record.id
		a.flock = _flock_last
		a.flying = true
		a.near = false
		a.state = "wedge"
		a.away = rng.randf() * FAR_STEP
		f.birds.append(a)
	flocks[_flock_last] = f
	return f


## The places of `n` birds in a wedge behind its leader, who is the first (x aside, y back): turn about on its two arms, one
## of them longer now and then, `rank` world units apart.
static func wedge(n: int, rank: float, seed_value: int) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2.ZERO]
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var arms := [0, 0]
	# How many more birds the longer arm has.
	var longer := r.randi_range(0, maxi(0, n / 4))
	var first := r.randi() % 2
	var open := r.randf_range(WEDGE_OPEN.x, WEDGE_OPEN.y)
	for i in range(1, n):
		var side := (i + first) % 2 if i < n - longer else first
		arms[side] += 1
		var k: int = arms[side]
		out.append(Vector2((-1.0 if side == 0 else 1.0) * k * rank * open, k * rank) + Vector2(r.randf_range(-0.1, 0.1), r.randf_range(-0.12, 0.12)) * rank)
	return out


## The highest ground or crown under flock `f` and ahead of it, in world units.
func _over_ground(f: Flock) -> float:
	var top := 0.0
	for d: float in FLOCK_AHEAD:
		var p := f.at + f.way * d
		if world.chunk_at(floori(p.x / CELL), floori(p.y / CELL)) != null:
			top = maxf(top, _canopy(p.x, p.y))
	return top if top > 0.0 else f.high - FLOCK_HIGH if f.high > 0.0 else people[0].position.y if not people.is_empty() else 0.0


## Where bird `i` of flock `f` flies now: its place in the wedge and a slow drift about it.
func _in_rank(f: Flock, i: int) -> Vector3:
	var place: Vector2 = f.places[i]
	var t := f.age
	var drift := Vector2(sin(t * 0.7 + i * 2.1), sin(t * 0.53 + i * 1.3)) * RANK_DRIFT
	place += drift
	var across := Vector2(-f.way.y, f.way.x)
	var back := -f.way * place.y
	if absf(f.turn) > 0.01:
		# In a turn those behind come by the arc their leader flew.
		var round_ := f.speed / f.turn
		var bent := place.y / round_
		back = (across * (1.0 - cos(bent)) - f.way * sin(bent)) * round_
		across = across.rotated(-bent)
	var p := f.at + back + across * place.x
	return Vector3(p.x, f.high + sin(t * 0.61 + i * 0.9) * RANK_DRIFT, p.y)


## A step of flock `f`: its leader goes on over the ground; one that comes down begins to when its leader is near the
## place; one that rested long enough, or of which one took fright, rises.
func _step_flock(f: Flock, delta: float) -> void:
	f.age += delta
	if f.state == "rest":
		f.rest -= delta
		f.rested += delta
		var scared := f.birds.any(func(a) -> bool: return a.flying or a.state == "flee")
		if scared or f.rest <= 0.0 and _daylight > 0.4:
			_rise_flock(f, scared)
		return
	if f.state == "up":
		f.speed = move_toward(f.speed, AiRules.SPECIES[f.kind].speed, delta * RISE_GAIN)
		for a in f.birds:
			if not a.flying and f.age >= a.leap_time:
				a.flying = true
				a.leap_from = a.pos
				a.leap_far = f.gone
	_steer(f, delta)
	f.gone += f.speed * delta
	f.at += f.way * f.speed * delta
	f.high = move_toward(f.high, _over_ground(f) + FLOCK_HIGH, FLOCK_RISE * delta)
	if f.state == "pass" and f.to.is_finite():
		var to := Vector2(f.to.x, f.to.z) - f.at
		if not f.called and to.dot(f.way) < DOWN_LEN or f.called and to.length() < DOWN_LEN \
				and to.length() > DOWN_LEN * CALL_NEAR and absf(f.way.angle_to(to)) < CALL_STRAIGHT:
			_bring_down(f)
	elif f.state == "down" and not f.birds.any(func(a) -> bool: return a.flying):
		f.state = "rest"
		f.rest = rng.randf_range(FLOCK_REST.x, FLOCK_REST.y)
	elif f.state == "up" and f.age > RISE_TIME + RISE_SPREAD + 0.5:
		f.state = "pass"


## Flock `f`, called, turns to its place; one too near to come round to it in a turn flies straight on till it is not.
func _steer(f: Flock, delta: float) -> void:
	var want := 0.0
	if f.called and f.state == "pass" and f.to.is_finite():
		var to := Vector2(f.to.x, f.to.z) - f.at
		var off := f.way.angle_to(to)
		var round_ := f.speed / CALL_TURN
		# How much of a straight way is left to the place past the turn that ends facing it: enough to come down by, or none.
		var left := to.distance_squared_to(Vector2(-f.way.y, f.way.x) * signf(off) * round_) - round_ * round_
		if left > DOWN_LEN * DOWN_LEN or absf(off) < CALL_STRAIGHT and to.length() > DOWN_LEN * CALL_NEAR:
			want = clampf(off, -CALL_TURN, CALL_TURN)
	f.turn = move_toward(f.turn, want, CALL_EASE * delta)
	f.way = f.way.rotated(f.turn * delta)


## `who` blows the bird call in their hand at `now` (seconds; Gestures.BIRD_CALL) and is told what comes of it. A bird call within the
## one still sounding is no new one, and no one blows it asleep.
func blow_bird_call(who, now: float) -> void:
	var reach := Gestures.bird_call_of(who)
	if reach <= 0 or who.is_dead() or who.vitals.asleep or now < who.whistling_until:
		return
	who.whistling_until = now + float(Gestures.BIRD_CALL.time)
	who.say(call_flock(who, reach * CELL))


## `who` blew a bird call heard `reach` world units off: the nearest flock on its way within that turns to come down near them,
## each flock once. Returns what they are told (a text's key).
func call_flock(who, reach: float) -> String:
	var here := Vector2(who.position.x, who.position.z)
	var heard := ""
	var best: Flock = null
	for f: Flock in flocks.values():
		var d := f.at.distance_to(here)
		if d > reach:
			continue
		if f.state != "pass" or f.called:
			heard = "[the_flock_is_here]" if f.state in ["down", "rest"] else "[the_flock_is_coming]" if f.called and f.to.is_finite() \
					else "[the_flock_goes_on]"
		elif best == null or d < best.at.distance_to(here):
			best = f
	if best == null:
		return heard if heard != "" else "[none_hears_the_bird_call]"
	var to := _call_spot(AiRules.SPECIES[best.kind], here)
	if not to.is_finite():
		return "[nowhere_to_come_down]"
	best.to = to
	best.called = true
	return "[the_flock_is_coming]"


## Open water, or open grass for a kind that does not swim, near `over` where a flock of species `spec` can come down: of
## DOWN_TRIES places the one with the most room; INF where there is none.
func _down_spot(spec: Dictionary, over: Vector2) -> Vector3:
	var best := Vector3.INF
	var best_room := 0
	for i in DOWN_TRIES:
		var p := over + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * DOWN_NEAR
		var room := 0 if _by_people(spec, p, DOWN_OFF) else _room_at(spec, p)
		if room > best_room:
			best_room = room
			best = Vector3(p.x, _floor(spec, p.x, p.y), p.y)
			if room == FLOCK_SPOTS:
				break
	return best


## As _down_spot for a flock called to `over`: the nearest place with room enough, one on the screen first (a phone held
## upright shows little to its sides).
func _call_spot(spec: Dictionary, over: Vector2) -> Vector3:
	var from := rng.randf() * TAU
	var unseen: Array[Vector2] = []
	for i in CALL_TRIES:
		var p := over + Vector2.from_angle(from + i * SEEDS_APART) * DOWN_NEAR * sqrt((i + 0.5) / CALL_TRIES)
		if _by_people(spec, p, DOWN_OFF):
			continue
		if not _on_screen(Vector3(p.x, 0.0, p.y), -DOWN_INSIDE):
			unseen.append(p)
		elif _room_at(spec, p) > 0:
			return Vector3(p.x, _floor(spec, p.x, p.y), p.y)
	for p in unseen:
		if _room_at(spec, p) > 0:
			return Vector3(p.x, _floor(spec, p.x, p.y), p.y)
	return Vector3.INF


## How many of FLOCK_SPOTS round `p` a flock of species `spec` that comes down there has room at, all about as high as it;
## 0 for fewer than DOWN_ROOM.
func _room_at(spec: Dictionary, p: Vector2) -> int:
	if not _can_rest(spec, p):
		return 0
	var y := _floor(spec, p.x, p.y)
	var none := 0
	for k in FLOCK_SPOTS:
		var q := p + Vector2.from_angle(TAU * k / FLOCK_SPOTS) * (1.4 if k % 2 == 0 else 2.8)
		if not _can_rest(spec, q) or absf(_floor(spec, q.x, q.y) - y) > DOWN_LEVEL:
			none += 1
			if none > FLOCK_SPOTS - DOWN_ROOM:
				return 0
	return FLOCK_SPOTS - none


## Whether `p` is where one of species `spec` would take fright of a person who walks up, or so many world units `more` off.
func _by_people(spec: Dictionary, p: Vector2, more: float) -> bool:
	var off: float = spec.sight * WARY + more
	return people.any(func(who) -> bool: return Vector2(who.position.x, who.position.z).distance_to(p) < off)


## Whether a bird of species `spec` can come down at `p`: water with room under it for one that swims, else open ground.
func _can_rest(spec: Dictionary, p: Vector2) -> bool:
	var x := floori(p.x / CELL)
	var z := floori(p.y / CELL)
	if world.chunk_at(x, z) == null or world.frozen_at(x, z):
		return false
	if spec.swims:
		return water_top(p.x, p.y) > -INF and water_room(p.x, p.y) >= CELL * 0.8
	# The land as it grew: no roof, no floor.
	var y: int = world.surface_y(x, z)
	return y > 0 and world.leaf_col(x, z) >> y == 0 and world.wild_top(x, z) == y - 1


## Flock `f` breaks its wedge to come down: each bird is given a place of its own round the flock's, nearer it than in the
## wedge, and none by a person.
func _bring_down(f: Flock) -> void:
	f.state = "down"
	var spec: Dictionary = AiRules.SPECIES[f.kind]
	for i in f.birds.size():
		var a = f.birds[i]
		var place: Vector2 = f.places[i] * 0.66 + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * DOWN_ASTRAY
		var want := Vector2(f.to.x, f.to.z) + Vector2(-f.way.y, f.way.x) * place.x - f.way * place.y
		var spot := want
		for k in 24:
			if _can_rest(spec, spot) and not _by_people(spec, spot, DOWN_OFF * 0.5) \
					and f.birds.slice(0, i).all(func(b) -> bool: return Vector2(b.target.x, b.target.z).distance_to(spot) >= DOWN_APART):
				break
			spot = want.lerp(Vector2(f.to.x, f.to.z), minf(1.0, k / 12.0)) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 2.2)
		a.target = Vector3(spot.x, _floor(spec, spot.x, spot.y), spot.y)
		a.from = Vector3.INF


## Bird `a` of flock `f` a step on in the air: in its place in the wedge, on its way down, or up into the wedge again.
func _fly_flock(a: Animal, spec: Dictionary, delta: float) -> void:
	var f: Flock = flocks[a.flock]
	var i := f.birds.find(a)
	if i < 0 or f.state == "rest":
		return
	if f.state == "down" and _glide_down(a, f, delta):
		return
	var to := _in_rank(f, i)
	a.state = "wedge"
	if f.state == "up":
		# Up from where it rested: a run with its wings beating, then a climb, and the wedge gathers round it.
		var since := f.age - a.leap_time
		var on_foot := RISE_RUN if spec.swims else RISE_STEP
		var from: Vector3 = a.leap_from + Vector3(f.way.x, 0.0, f.way.y) * (f.gone - a.leap_far)
		from.y = maxf(a.leap_from.y, _floor(spec, from.x, from.z)) + FEET_HIGH + maxf(0.0, since - on_foot) * RISE_CLIMB
		if since < on_foot:
			a.state = "patter"
			to = from
		else:
			var k := smoothstep(0.0, 1.0, clampf((since - on_foot) / (RISE_TIME - on_foot), 0.0, 1.0))
			to = from.lerp(to, k)
	a.vel = f.way * f.speed
	a.pos = to
	a.moving = true
	if absf(f.way.x) > 0.1:
		a.facing = signf(f.way.x)


## Bird `a` of flock `f`, which comes down: straight to its place, lower and slower as it nears, its feet out at the end.
## False while it is still far from it and keeps its rank.
func _glide_down(a: Animal, f: Flock, delta: float) -> bool:
	var to := Vector2(a.target.x - a.pos.x, a.target.z - a.pos.z)
	var d := to.length()
	if a.from == Vector3.INF:
		if d > DOWN_LEN:
			return false
		a.from = a.pos
		a.leap_far = d
	var part := clampf(d / maxf(a.leap_far, 0.1), 0.0, 1.0)
	var pace := f.speed * lerpf(DOWN_SLOW, 1.0, smoothstep(0.0, 0.5, part)) * lerpf(SKID_SLOW / DOWN_SLOW, 1.0, minf(d / SKID_LEN, 1.0))
	var step := minf(d, pace * delta)
	if d > 0.001:
		a.vel = to / d * pace
		a.pos.x += to.x / d * step
		a.pos.z += to.y / d * step
	var air := clampf((d - SKID_LEN) / maxf(a.leap_far - SKID_LEN, 0.1), 0.0, 1.0)
	a.pos.y = a.target.y + FEET_HIGH + (a.from.y - a.target.y - FEET_HIGH) * pow(air, DOWN_CURVE)
	a.state = "brake" if d < BRAKE_LEN else "glide"
	a.moving = true
	if absf(a.vel.x) > 0.3:
		a.facing = signf(a.vel.x)
	if d - step < 0.02:
		a.pos = a.target
		a.flying = false
		a.state = "wander"
		a.home = a.pos
		# On a little the way it came, each its own, then it is about its own business.
		a.idle = 0.0
		a.target = a.pos + Vector3(a.vel.x, 0.0, a.vel.y).normalized().rotated(Vector3.UP, rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.7, 2.4)
		a.lead = f.birds[0] if f.birds[0] != a else null
		a.spot = a.pos - Vector3(f.to.x, a.pos.y, f.to.z)
	return true


## Flock `f` rises from where it rests, all of it: in a fright at once, else one bird after another.
func _rise_flock(f: Flock, scared: bool) -> void:
	_shed_flock(f)
	f.way = f.course
	f.turn = 0.0
	# One that has rested hears no bird call.
	f.called = true
	f.rested = 0.0
	f.state = "up"
	f.age = 0.0
	f.to = Vector3.INF
	var middle := Vector2.ZERO
	var low := INF
	for a in f.birds:
		middle += Vector2(a.pos.x, a.pos.z) / f.birds.size()
		low = minf(low, a.pos.y)
	f.at = middle + f.way * 2.0
	f.high = low + 1.0
	f.speed = RISE_FROM
	f.gone = 0.0
	var spec: Dictionary = AiRules.SPECIES[f.kind]
	f.places = wedge(f.birds.size(), spec.rank, rng.randi())
	for a in f.birds:
		a.lead = null
		a.leap_from = a.pos
		# The one that took fright (it is `flying` already) goes first.
		a.leap_time = 0.0 if a.flying else rng.randf_range(0.0, RISE_SPREAD * (0.4 if scared else 1.0))
		a.flying = false


## What flock `f` leaves where it rested: its kind's `sheds`, on the dry ground nearest to its birds, for as long as such a
## thing of nature's lies.
func _shed_flock(f: Flock) -> void:
	var id: String = AiRules.SPECIES[f.kind].sheds
	if id == "" or not Items.has(id):
		return
	var until: float = clock.now() + Items.get_item(id).lies_days if clock != null else -1.0
	var chance := SHED_CHANCE * minf(1.0, f.rested / SHED_REST)
	for a in f.birds:
		var at := _dry_near(Vector2(a.pos.x, a.pos.z)) if rng.randf() < chance else Vector3.INF
		if at.is_finite():
			world.heap_drop(id, at, 1, Dice.angle(), Items.NORMAL_QUALITY, until)
			strewn.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))


## Open dry ground nearest to `p`, no farther than SHED_FAR; INF for none.
func _dry_near(p: Vector2) -> Vector3:
	for ring in ceili(SHED_FAR / CELL):
		var from := rng.randf() * TAU
		for k in 8:
			var q := p + Vector2.from_angle(from + TAU * k / 8.0) * (ring + rng.randf()) * CELL
			if _can_rest({"swims": false}, q):
				return Vector3(q.x, ground(q.x, q.y), q.y)
	return Vector3.INF
