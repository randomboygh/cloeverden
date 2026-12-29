extends "res://tests/unit/test_case.gd"
## The flight of the flocks (WildlifeFlight): how many wedges a day has and when they come, the same in every session; a
## wedge comes from beyond the screen, goes over the one it was sent over high above the ground and is gone; each kind over
## its own lands. One that comes down is on open water, or on the grass where it does not swim, each bird in a place of its
## own; it rises when it has rested or one of it takes fright, and geese leave down on the shore. A bird call turns the
## nearest one to come down by the one who blew it, each flock once.

const SOUTH := "animals:flight_south"
const GOOSE := "animals:goose"
const CRANE := "animals:crane"
const SWAN := "animals:swan"
const DOWN := "animals:goose_down"
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")

const SIZE := 288
const MIDDLE := SIZE / 2
## The ground's top cell; the lake is so many cells to each side of LAKE, its water as high as the ground.
const GROUND := 10
const LAKE := Vector2i(MIDDLE + 26, MIDDLE)
const LAKE_HALF := 14


func run() -> void:
	_test_plan()
	_test_due()
	_test_wedge()
	var w := _plain("biomes:meadow")
	_test_over(w)
	_test_lands()
	_test_down(w)
	_test_grass(w)
	_test_fright(w)
	_test_call(w)
	_test_call_far(w)
	_test_call_on_screen(w)
	_test_seen(w)
	_test_met(w)


## A level meadow with a lake in it.
func _plain(land: String, lake := true) -> WorldData:
	var biome := Biomes.index(land)
	var w := WorldData.new(16, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			var wet := lake and absi(x - LAKE.x) < LAKE_HALF and absi(z - LAKE.y) < LAKE_HALF
			for y in [1, GROUND - 5, GROUND - 4, GROUND - 3, GROUND - 2, GROUND - 1, GROUND]:
				w.set_cell(x, y, z, Mat.WATER if wet and y > GROUND - 5 else Mat.DIRT)
			var c := w.chunk_at(x, z)
			c.biome[WorldData.col_of(x, z)] = biome
			# The land as it grew.
			c.wild[WorldData.col_of(x, z)] = (1 << (GROUND + 1)) - 1
	return w


func _life(w: WorldData, at := Vector2(MIDDLE, MIDDLE)) -> Wildlife:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.season = 2
	life.clock.time_of_day = 0.45
	life.density = 0.0
	life.rng.seed = 11
	var who := Who.new()
	who.position = Vector3(at.x, GROUND + 1.0, at.y) * WorldData.CELL
	life.people = [who]
	life.look_from([[who.position, Vector2.RIGHT, Vector2(9.0, 9.0)]])
	return life


## Sends a flock of `n` birds of `kind` over the one there, `down` to have it come down.
func _send(life: Wildlife, kind: String, n: int, down: bool) -> Wildlife.Flock:
	return life.send_flock(Phenomena.get_record(SOUTH), life.people[0], kind, n, 1 if down else 0)


## Steps the world so many seconds, or till `till` says so; returns the seconds.
func _run_for(life: Wildlife, seconds: float, till := Callable()) -> float:
	var t := 0.0
	while t < seconds:
		life.update(0.05)
		t += 0.05
		if till.is_valid() and till.call():
			break
	return t


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## The day's plan: none to two a day, each at an hour of its own, the same for the same world and day; one for certain on the
## day it begins.
func _test_plan() -> void:
	var record := Phenomena.get_record(SOUTH)
	var many := {}
	var early := 0
	for day in 200:
		var at := Wildlife.flights_of(record, 77, day)
		many[at.size()] = many.get(at.size(), 0) + 1
		_check(at == Wildlife.flights_of(record, 77, day), "the plan of day %d is the same when asked again" % day)
		for i in at.size():
			early += 1 if at[i] < Wildlife.FLOCK_HOURS.x or at[i] > Wildlife.FLOCK_HOURS.y or i > 0 and at[i] <= at[i - 1] else 0
	_check(many.size() == 3 and many.get(0, 0) > 30 and many.get(1, 0) > 30 and many.get(2, 0) > 30, "a day has none, one or two: %s" % many)
	_check(early == 0, "each at its hour, from the dawn to the late evening")
	var first := range(60).map(func(day: int) -> PackedFloat32Array: return Wildlife.flights_of(record, 77, day, 1, 0.7))
	_check(first.all(func(at: PackedFloat32Array) -> bool: return at.size() >= 1 and at[0] >= 0.7), "one at least on the day it begins, none before it")


## The clock brings one for certain on the day the flight begins and none to two on each other; a night slept through none.
func _test_due() -> void:
	var life := _life(_plain("biomes:meadow", false), Vector2(40, 40))
	var clock: Clock = life.clock
	var record := Phenomena.get_record(SOUTH)
	clock.time_of_day = 0.0
	clock.season_clock = record.from * clock.season_days
	clock.calendar.running = [[SOUTH, record.from, 1.0]]
	var looks := 1000
	var came := [0, 0, 0, 0]
	for day in came.size():
		for i in looks:
			life._flock_wait = 0.0
			life.step_flocks(0.0)
			came[day] += life.flocks.size()
			life.flocks.clear()
			life.animals.clear()
			clock.time_of_day += 1.0 / looks
			clock.season_clock += 1.0 / looks
		clock.time_of_day = 0.0
		clock.day += 1
	_check(came[0] >= 1 and came.all(func(n: int) -> bool: return n <= 2), "a flock on the first day, none to two on each: %s" % [came])
	var plan := range(came.size()).map(func(day: int) -> int: return Wildlife.flights_of(record, 0, 1 + day, 1 if day == 0 else 0).size())
	_check(came == plan, "as many as its plan has: %s, %s" % [came, plan])
	life._flown[SOUTH] = clock.now()
	clock.time_of_day = 0.99
	life._flock_wait = 0.0
	life.step_flocks(0.0)
	_check(life.flocks.is_empty(), "a day slept through brings none")


## A wedge: its leader ahead, the others behind on two arms, none in another's place.
func _test_wedge() -> void:
	for n: int in [5, 7, 9]:
		var near := INF
		var sides := [0, 0]
		var places := Wildlife.wedge(n, 1.1, n)
		for i in places.size():
			for k in i:
				near = minf(near, places[i].distance_to(places[k]))
			if i > 0:
				sides[0 if places[i].x < 0.0 else 1] += 1
		_check(places.size() == n and places[0] == Vector2.ZERO and range(1, n).all(func(i: int) -> bool: return places[i].y > 0.5), "%d birds behind their leader" % n)
		_check(near > 0.8 and mini(sides[0], sides[1]) >= 1, "on two arms, none on another: %.2f, %s" % [near, sides])


## One that goes over: from beyond the screen, over the person, high, on its way south, and gone past them.
func _test_over(w: WorldData) -> void:
	var life := _life(w)
	var who: Who = life.people[0]
	var ground := (GROUND + 1.0) * WorldData.CELL
	var f := _send(life, GOOSE, 7, false)
	_check(f.birds.size() == 7 and f.birds.all(func(a) -> bool: return a.flying and not life._on_screen(a.pos, 0.0)), "it comes from beyond the screen")
	_check(not f.to.is_finite() and f.way.y > 0.8, "in autumn it goes south: %s" % f.way)
	var least := {"off": INF, "high": INF}
	var numbers := life.numbers(GOOSE, Wildlife.district_of(who.position))
	_run_for(life, 60.0, func() -> bool:
		least.off = minf(least.off, f.at.distance_to(_xz(who.position)))
		for a in f.birds:
			least.high = minf(least.high, a.pos.y - ground)
		return life.flocks.is_empty())
	_check(least.off < Wildlife.FLOCK_ASIDE + 0.5, "it passes over the one it was sent over: %.1f off" % least.off)
	_check(least.high > Wildlife.FLOCK_HIGH - 0.6, "never lower than its height: %.2f" % least.high)
	_check(life.flocks.is_empty() and life.animals.is_empty(), "past them it is gone")
	_check(life.numbers(GOOSE, Wildlife.district_of(who.position)) == numbers, "and nothing of the land's own animals with it")


## Each kind goes over its own lands: geese over any, cranes over the open ones and the bogs, swans over the woods and the tundra.
func _test_lands() -> void:
	var over := func(land: String) -> Array:
		var life := _life(_plain(land, false))
		var kinds := {}
		for i in 40:
			var f = life.send_flock(Phenomena.get_record(SOUTH), life.people[0])
			kinds[f.kind] = true
			for a in f.birds:
				life._remove(a)
		var out := kinds.keys()
		out.sort()
		return out
	_check(over.call("biomes:steppe") == [CRANE, GOOSE], "geese and cranes over the steppe")
	_check(over.call("biomes:taiga") == [GOOSE, SWAN], "geese and swans over the taiga")
	_check(over.call("biomes:desert") == [GOOSE], "geese alone over the desert")


## How near each other the two nearest of `birds` are, over the ground.
func _nearest(birds: Array) -> float:
	var near := INF
	for i in birds.size():
		for k in i:
			near = minf(near, _xz(birds[i].pos).distance_to(_xz(birds[k].pos)))
	return near


## One that comes down: onto the lake, a place to each, there it rests and then goes on; down lies on the dry shore.
func _test_down(w: WorldData) -> void:
	var life := _life(w)
	var f := _send(life, GOOSE, 9, true)
	_check(f.to.is_finite() and life._can_rest(AiRules.SPECIES[GOOSE], _xz(f.to)), "its place is on the lake: %s" % f.to)
	_run_for(life, 60.0, func() -> bool: return f.state == "rest")
	_check(f.state == "rest" and f.birds.size() == 9, "it came down, all of it: %s" % f.state)
	var water: float = life.water_top(LAKE.x * WorldData.CELL, LAKE.y * WorldData.CELL)
	_check(f.birds.all(func(a) -> bool: return not a.flying and life._can_rest(AiRules.SPECIES[GOOSE], _xz(a.pos)) and absf(a.pos.y - water) < 0.3),
		"every bird is on the water: %s" % [f.birds.map(func(a) -> float: return a.pos.y)])
	# Two of one flock may come down side by side: a little later their bodies have pushed them apart, once somebody looks at them
	# (off every screen nothing pushes them, WildlifeMove._jostle).
	var near := []
	for roll in range(12, 15):
		var other := _life(w)
		other.rng.seed = roll
		var g := _send(other, GOOSE, 9, true)
		_run_for(other, 60.0, func() -> bool: return g.state == "rest")
		other.look_from([[g.to, Vector2.RIGHT, Vector2(9.0, 9.0)]])
		_run_for(other, 3.0)
		near.append(snappedf(_nearest(g.birds), 0.01))
	_check(near.min() > 0.2, "each in a place of its own: %s" % [near])
	var way := f.course
	_run_for(life, 30.0)
	_check(f.state == "rest", "it rests a while")
	f.rested = Wildlife.SHED_REST
	f.rest = 0.0
	var strewn := []
	life.strewn.connect(func(key: Vector2i) -> void: strewn.append(key))
	_run_for(life, 20.0, func() -> bool: return f.state == "pass")
	_check(f.state == "pass" and f.birds.all(func(a) -> bool: return a.flying), "rested, all of it rises into its wedge: %s" % f.state)
	_check(f.way.dot(way) > 0.999 and is_finite(f.at.x), "and goes on the way it was going: %s, %s" % [f.way, f.at])
	var lie := _lying(w, DOWN)
	# A piece let fall by another makes a heap with it (WorldCells.heap_drop).
	var left := _pieces(w, DOWN)
	_check(left >= 1 and left <= 9 and strewn.size() == left, "it left down: %d in %d places, told of %d" % [left, lie.size(), strewn.size()])
	# The lake is a square: its corner alone is 1.41 of its half away, and a piece lies up to some 2 m past the shore.
	var by_shore := func(p: Vector3) -> bool:
		return life._can_rest({"swims": false}, _xz(p)) and _xz(p).distance_to(Vector2(LAKE) * WorldData.CELL) < LAKE_HALF * WorldData.CELL * 1.8
	_check(lie.all(by_shore), "on the dry shore of the lake: %s" % [lie])
	_run_for(life, 60.0, func() -> bool: return life.flocks.is_empty())
	_check(life.flocks.is_empty() and life.animals.is_empty(), "and is gone")
	w.drops.clear()


## Where things of `id` lie on the ground of `w`.
func _lying(w: WorldData, id: String) -> Array:
	var out := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				out.append(d[1])
	return out


## How many pieces of `id` lie about, those of a heap each.
func _pieces(w: WorldData, id: String) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				n += d[3] if d[3] is int else d[3].n
	return n


## Cranes do not swim: they come down on the grass, a lake or not, and leave nothing.
func _test_grass(w: WorldData) -> void:
	var life := _life(w)
	var f := _send(life, CRANE, 5, true)
	_run_for(life, 60.0, func() -> bool: return f.state == "rest")
	var ground := (GROUND + 1.0) * WorldData.CELL
	_check(f.state == "rest" and f.birds.all(func(a) -> bool: return absf(a.pos.y - ground) < 0.05 and life._can_rest({"swims": false}, _xz(a.pos))),
		"cranes come down on the grass: %s" % f.state)
	f.rested = Wildlife.SHED_REST
	f.rest = 0.0
	_run_for(life, 20.0, func() -> bool: return f.state == "pass")
	_check(f.state == "pass" and _lying(w, DOWN).is_empty(), "and leave no down")


## One of them frightened, all of them rise; one that hardly rested leaves next to nothing.
func _test_fright(w: WorldData) -> void:
	var life := _life(w)
	var f := _send(life, GOOSE, 7, true)
	_run_for(life, 60.0, func() -> bool: return f.state == "rest")
	life.people[0].position = f.birds[3].pos + Vector3(1.0, 0.0, 0.0)
	_run_for(life, 4.0, func() -> bool: return f.state == "up")
	_check(f.state == "up", "one who walks up to them frightens them off: %s" % f.state)
	_run_for(life, 12.0, func() -> bool: return f.state == "pass")
	_check(f.birds.size() == 7 and f.birds.all(func(a) -> bool: return a.flying), "all of them")
	_check(_pieces(w, DOWN) <= 2, "having hardly rested they leave next to nothing: %d" % _pieces(w, DOWN))
	w.drops.clear()


## A bird call: the flock turns, no faster than it can, and comes down near the one who blew it, though its way was another;
## it hears one only once.
func _test_call(w: WorldData) -> void:
	for kind: String in [GOOSE, CRANE, SWAN]:
		var life := _life(w)
		var who: Who = life.people[0]
		_check(life.call_flock(who, 48.0) == "[none_hears_the_bird_call]", "with no flock about none hears it")
		var f := _send(life, kind, 6, false)
		_check(life.call_flock(who, 20.0) == "[none_hears_the_bird_call]", "one too far off does not")
		# It has gone past already when it is called.
		_run_for(life, 30.0, func() -> bool: return f.way.dot(_xz(who.position) - f.at) < -6.0)
		_check(life.call_flock(who, 48.0) == "[the_flock_is_coming]" and f.called, "called, it turns")
		_check(life.call_flock(who, 48.0) == "[the_flock_is_coming]", "called again, it is coming")
		var turn := {"most": 0.0, "last": f.way}
		var gaps := []
		var t := _run_for(life, 60.0, func() -> bool:
			turn.most = maxf(turn.most, absf((turn.last as Vector2).angle_to(f.way)) / 0.05)
			turn.last = f.way
			if f.state == "pass":
				for i in f.birds.size():
					for k in i:
						gaps.append(f.birds[i].pos.distance_to(f.birds[k].pos))
			return f.state == "rest")
		_check(f.state == "rest", "%s: it came down after %.1f s: %s" % [kind, t, f.state])
		var by_them := func(a) -> bool:
			return _xz(a.pos).distance_to(_xz(who.position)) < Wildlife.DOWN_NEAR + 4.0
		_check(_xz(f.to).distance_to(_xz(who.position)) <= Wildlife.DOWN_NEAR and f.birds.all(by_them),
			"near the one who called it: %.1f" % _xz(f.to).distance_to(_xz(who.position)))
		_check(turn.most <= Wildlife.CALL_TURN + 0.01, "turning no faster than it can: %.2f" % turn.most)
		_check(gaps.min() > 0.35, "no bird through another in the turn: %.2f" % gaps.min())
		_check(life.call_flock(who, 48.0) == "[the_flock_is_here]", "blown again, it is there")
		f.rest = 0.0
		_run_for(life, 20.0, func() -> bool: return f.state == "pass")
		_check(life.call_flock(who, 48.0) == "[the_flock_goes_on]", "one that has rested hears none")
		_run_for(life, 1.0)
		_check(is_finite(f.at.x) and f.way.is_normalized(), "and goes its way: %s" % f.at)
		w.drops.clear()


## A swan where there is no water has nowhere to come down, whoever calls it; the nearer of two flocks comes.
func _test_call_far(w: WorldData) -> void:
	var life := _life(_plain("biomes:taiga", false))
	_send(life, SWAN, 4, false)
	_check(life.call_flock(life.people[0], 48.0) == "[nowhere_to_come_down]" and not life.flocks.values()[0].called, "with no water near a swan does not come")
	life = _life(w)
	var far := _send(life, GOOSE, 5, false)
	_run_for(life, 3.0)
	var near := _send(life, GOOSE, 5, false)
	near.at = _xz(life.people[0].position) + Vector2(0.0, -12.0)
	_check(life.call_flock(life.people[0], 48.0) == "[the_flock_is_coming]" and near.called and not far.called, "the nearer of two comes")
	_check(life.call_flock(life.people[0], 48.0) == "[the_flock_is_coming]" and far.called, "blown again, the other one too")


## A flock called comes down on the screen of the one who called it where there is water on it, a phone's held upright too;
## else by them all the same.
func _test_call_on_screen(w: WorldData) -> void:
	var spec: Dictionary = AiRules.SPECIES[GOOSE]
	# A phone's screen is told so large (half of it, with the margin).
	var phone := Vector2(9.5, 16.0)
	var life := _life(w, Vector2(LAKE.x, LAKE.y + LAKE_HALF + 2))
	var here := _xz(life.people[0].position)
	life.look_from([[life.people[0].position, Vector2.RIGHT, phone]])
	var off := 0
	for i in 12:
		var to: Vector3 = life._call_spot(spec, here)
		off += 0 if to.is_finite() and absf(to.x - here.x) < phone.x - 4.0 and absf(to.z - here.y) < phone.y - 4.0 else 1
	_check(off == 0, "a lake up the screen: the flock comes down on it in sight: %d of 12 off the screen" % off)
	life = _life(w, Vector2(LAKE.x - LAKE_HALF - 4, LAKE.y))
	here = _xz(life.people[0].position)
	life.look_from([[life.people[0].position, Vector2.RIGHT, phone]])
	var to: Vector3 = life._call_spot(spec, here)
	_check(to.is_finite() and _xz(to).distance_to(here) < Wildlife.DOWN_NEAR + 0.1, "a lake beside the screen will do as well")
	# Only the edge of the lake within reach: a place there is found each time, not now and then.
	life = _life(w, Vector2(LAKE.x - LAKE_HALF - 8, LAKE.y))
	here = _xz(life.people[0].position)
	life.look_from([[life.people[0].position, Vector2.RIGHT, phone]])
	var found := 0
	for i in 12:
		found += 1 if life._call_spot(spec, here).is_finite() else 0
	_check(found == 12, "nor is a small one far off missed: %d of 12" % found)


## The birds in the air are looked at (Animal.near) by where they are drawn, high over the ground under them.
func _test_seen(w: WorldData) -> void:
	var life := _life(w)
	var who: Who = life.people[0]
	var half := Vector2(5.0, 9.0)
	var f := _send(life, GOOSE, 5, false)
	life.update(0.05)
	var a = f.birds[0]
	var high: float = a.pos.y - who.position.y
	_check(high > 5.0, "a wedge is high over the one it passes: %.1f" % high)
	var look := func(off: Vector2) -> bool:
		a.pos = Vector3(who.position.x + off.x, a.pos.y, who.position.z + off.y)
		life.look_from([[who.position, Vector2.RIGHT, half]])
		return a.near
	_check(look.call(Vector2(0.0, half.y + high)), "a bird is looked at while its picture is on the screen, the ground under it below the edge")
	_check(look.call(Vector2(half.x + high, 0.0)), "or its shadow beside it")
	_check(not look.call(Vector2(0.0, half.y + high * 3.0)) and not look.call(Vector2(half.x + high * 3.0, 0.0)), "farther off it is not")
	a.flying = false
	_check(not look.call(Vector2(0.0, half.y + high)), "one come down is looked at by where it is")


## The phenomenon is met by seeing one of its birds, in any land; its article opens then.
func _test_met(w: WorldData) -> void:
	var life := _life(w)
	life.clock.calendar.pin = SOUTH
	life.clock.calendar.step(life.clock, 1)
	var who: Who = life.people[0]
	var knows := Knowledge.new()
	var notice := Notice.new()
	notice._animals(who, knows, life)
	Notice._phenomena(who, knows, w, life.clock)
	_check(not knows.events.has(SOUTH), "with none of its birds in sight the flight is not met")
	var f := _send(life, GOOSE, 5, false)
	_run_for(life, 30.0, func() -> bool: return f.at.distance_to(_xz(who.position)) < 5.0)
	life.look_from([[who.position, Vector2.RIGHT, Vector2(9.0, 9.0)]])
	notice._animals(who, knows, life)
	Notice._phenomena(who, knows, w, life.clock)
	var articles := Content.records("guide").filter(func(r: Dictionary) -> bool: return SOUTH in r.get("phenomena", []))
	_check(knows.events.has(SOUTH) and articles.size() == 1 and knows.reads(articles[0]), "a wedge seen, it is met and its article opens")
