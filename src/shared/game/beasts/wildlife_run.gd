extends "res://src/shared/game/beasts/wildlife_hulls.gd"
## Wildlife, the runs: the creatures a rare phenomenon brings up the rivers (its record's `runs`, Phenomena; the salmon
## going to spawn). While it runs, shoals of them come into the river near each of the people from where no one looks,
## swim against its current (Currents), leap out of the water now and then, gather under a rapid or a fall and leap up it,
## some falling back to try again, and mill about where the river begins. They are beside the numbers of the land
## (WildlifeHerds): however many of them are caught, its own fish stay as many as they were. Of a run's several kinds each
## goes up the rivers of its own lands (a creature's `biomes`), so they are other fish in other places.

const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")

## Seconds between two looks at how many of a run are about, and at those to let go.
const RUN_LOOK := 1.0
## The way of the river by one of the people (Way): points RUN_STRIDE cells apart on its middle, as far as RUN_REACH cells
## from them; a river whose middle is farther than RUN_NEAREST cells is not looked at, and the way is looked at again once
## they went RUN_AGAIN cells from where it was.
const RUN_STRIDE := 8.0
const RUN_REACH := 80.0
const RUN_NEAREST := 60.0
const RUN_AGAIN := 14.0
## Where no water of a river is by the one's own place (past where it begins, a bank of another that ran dry), it is asked for
## in rings of RUN_AROUND ways so many cells round them, a place a step.
const RUN_ROUND: Array[float] = [16.0, 32.0, 48.0]
const RUN_AROUND := 8
## Steps a point waits for the current there (Currents looks for the ends of a river over many frames), and how many places
## by the first, where the water stands (a lake, a wide bend), are looked at for one.
const RUN_WAIT := 600
const RUN_STILL := 16
## A run goes up a river one of its lands lies this near, in cells: rings of SHORE_WAYS round its middle.
const RUN_SHORE: Array[int] = [8, 16, 24, 36]
## Past this many world units from everyone those of a run are gone, and past this many from a screen's edge a shoal comes.
const RUN_KEEP := 46.0
const RUN_MARGIN := 2.0
## Fish this many cells from the river's middle or more are drawn back to it, by this much of their way.
const RUN_WIDE := 7.0
const RUN_BACK := 0.4
## This share of them keep to the shallows by one bank or the other, in water so many cells deep, turning so much to it.
const RUN_BANKS := 0.35
const BANK_DEEP := Vector2i(2, 3)
const BANK_TURN := 0.6
## A river's middle this near (cells): the water is that river's, not a lake's by it.
const RUN_IN := 18.0
## The share of their speed they swim up at, and how much one differs from another.
const RUN_PACE := 0.34
const RUN_SPREAD := 0.14
## How far around the water ahead is looked at, in world units, and the ways tried round what stands in it (radians).
const RUN_AHEAD := 0.55
## It looks at the water ahead of it each time it swam this far.
const RUN_LOOK_EACH := 0.1
const RUN_TURNS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]
## Water this much higher ahead (world units: a level is half of one) is a step to leap.
const LEAP_STEP := 0.4
## A fall higher than this (world units) is too much for any of them: they leap at it and fall back.
const LEAP_MOST := 2.6
## The chance to get up a fall and up a rapid (one level), and to leap out of flat water each time it thinks.
const FALL_LUCK := 0.35
const RAPID_LUCK := 0.8
const LEAP_PLAY := 0.035
## Seconds a leap takes on flat water, and more for each world unit it climbs; how high over the higher end it goes.
const LEAP_TIME := 0.7
const LEAP_CLIMB_TIME := 0.22
const LEAP_HIGH := 0.6
const LEAP_OVER := 0.35
## Seconds of rest before the next leap: under a step it came to, and after one that fell back.
const LEAP_GATHER := Vector2(0.6, 3.6)
const LEAP_AGAIN := Vector2(1.6, 5.0)
## Seconds one stays where the river begins before it goes down again.
const TOP_STAY := Vector2(30.0, 100.0)


## The way of a river by one of the people: points on its middle from down the river up, where a shoal may come and by
## which those of a run swim.
class Way:
	## Where the one was (cells) when it was last looked at.
	var from := Vector2.INF
	## [cells, the way up there, the kinds of each run that go there by the run's id: _runs_there].
	var points: Array = []
	## Its two ends still followed: [the point to look at next, the way up before it (zero for the first), 1 up or -1 down
	## (for the first how far along the line from `mid` it is, in cells), steps waited].
	var ends: Array = []
	## The places round the one where a river is to be asked for still, none being by their own (RUN_ROUND).
	var asks: Array = []
	## The river's middle it was first looked at, the line's way and the level of the water there, and how many places by it
	## were looked at for the way up, its water standing.
	var mid := Vector2.INF
	var line := Vector2.ZERO
	var level := 0
	var still := 0
	## The river begins past its last point (or its first is by the sea), so there is nothing more to follow there.
	var top := false
	var mouth := false


## The rivers' currents (Currents), null for none: no runs then.
var currents
## Each of the people's river (Way), by their instance.
var _ways := {}
## The kinds of a run that go by a column of water far from everyone (run_kinds): [column, the run] -> their list.
var _far := {}
## Where the people's screens were last looked from (look_from).
var _screens: Array = []
var _run_wait := 0.0
## Whether some of a run may be about still, its phenomenon over (step_runs).
var _left := false


func look_from(from: Array) -> void:
	_screens = from
	super(from)


## The runs' step: a little of the ways of the rivers near the people, and once a RUN_LOOK shoals brought and let go.
func step_runs(delta: float) -> void:
	if currents == null or clock == null or not "calendar" in clock:
		return
	var on: Array = clock.calendar.running.filter(func(p: Array) -> bool: return not Phenomena.get_record(p[0]).get("runs", []).is_empty())
	if on.is_empty() and not _left:
		return
	if not on.is_empty():
		_find_ways()
	_run_wait -= delta
	if _run_wait > 0.0:
		return
	_run_wait = RUN_LOOK
	_left = _let_go(on) or not on.is_empty()
	if on.is_empty():
		_ways.clear()
		_far.clear()
		return
	for p: Array in on:
		_bring(Phenomena.get_record(p[0]), clock.calendar.wave(p[0], clock))


## Follows the river by one of the people a point on: one point a call, a dear one on a phone.
func _find_ways() -> void:
	for id: int in _ways.keys():
		if not people.any(func(who) -> bool: return who.get_instance_id() == id):
			_ways.erase(id)
	for who in people:
		var at := Vector2(who.position.x, who.position.z) / CELL
		var way: Way = _ways.get(who.get_instance_id())
		if way == null:
			way = Way.new()
			_ways[who.get_instance_id()] = way
		if way.from.distance_to(at) > RUN_AGAIN:
			_aim_way(way, at)
			return
		if not way.asks.is_empty():
			_start_way(way, _river_by(way.asks.pop_front(), at))
			return
		if not way.ends.is_empty():
			_follow_way(way)
			return


## Looks at way `way` again from `at` (cells): the points of the same river within reach stay and it is followed on from
## them, another river nearer now is followed from its middle. Where none is told of here, the one followed so far goes on
## while it is by, else one is asked for round about.
func _aim_way(way: Way, at: Vector2) -> void:
	way.from = at
	way.ends = []
	way.asks = []
	var here := _river_by(at, at)
	var near := INF
	for q: Array in way.points:
		near = minf(near, (q[0] as Vector2).distance_to(here.get("at", at)))
	if near > (RUN_NEAREST if here.is_empty() else RUN_STRIDE * 1.5):
		way.points = []
		_start_way(way, here)
		if here.is_empty():
			for r: float in RUN_ROUND:
				for i in RUN_AROUND:
					way.asks.append(at + Vector2.from_angle(TAU * i / RUN_AROUND) * r)
		return
	while (way.points[-1][0] as Vector2).distance_to(at) > RUN_REACH + RUN_STRIDE:
		way.points.pop_back()
		way.top = false
	while (way.points[0][0] as Vector2).distance_to(at) > RUN_REACH + RUN_STRIDE:
		way.points.pop_front()
		way.mouth = false
	_go_on(way, 1.0)
	_go_on(way, -1.0)


## Way `way` is followed anew from the river's middle `here` (_river_by), if there is one.
func _start_way(way: Way, here: Dictionary) -> void:
	way.top = false
	way.mouth = false
	way.still = 0
	if here.is_empty():
		return
	way.asks = []
	way.mid = here.at
	way.line = here.tangent
	way.level = here.water
	way.ends = [[way.mid, Vector2.ZERO, 0.0, 0]]


## The river's middle by `place` (cells; Currents.middle), {} for none, or none near one who stands at `at`.
func _river_by(place: Vector2, at: Vector2) -> Dictionary:
	var here: Dictionary = currents.middle(place)
	if here.is_empty() or int(here.water) < 0 or (here.at as Vector2).distance_to(at) > RUN_NEAREST:
		return {}
	return here


## Way `way` is followed on from its last point up the river (`sign` 1) or its first down it (-1), if the river does not
## end there and it is not far enough yet.
func _go_on(way: Way, sign: float) -> void:
	if way.top if sign > 0.0 else way.mouth:
		return
	var q: Array = way.points[-1 if sign > 0.0 else 0]
	if (q[0] as Vector2).distance_to(way.from) < RUN_REACH:
		way.ends.append([q[0] + q[1] * sign * RUN_STRIDE, q[1], sign, 0])


## One step of way `way` along its first end: the point of the river's middle there with the way up, against its current
## (where the water stands, in a lake or a wide bend, on along the river's line), or the river's end.
func _follow_way(way: Way) -> void:
	var end: Array = way.ends[0]
	var was: Vector2 = end[1]
	var here: Dictionary = currents.middle(end[0])
	var p: Vector2 = here.get("at", Vector2.ZERO)
	var ended := here.is_empty() or int(here.water) < 0
	var up := Vector2.ZERO
	if not ended:
		up = -(currents.at(floori(p.x), floori(p.y)) as Vector2).normalized()
		if up == Vector2.ZERO and int(end[3]) < RUN_WAIT and currents.waits(floori(p.x), floori(p.y)):
			end[3] += 1
			return
	way.ends.pop_front()
	if was == Vector2.ZERO:
		if up == Vector2.ZERO:
			up = _way_up(way, end[2], {} if ended else here)
		if up != Vector2.ZERO:
			way.points = [[p, up, {}]]
			_go_on(way, 1.0)
			_go_on(way, -1.0)
		return
	if not ended and up == Vector2.ZERO:
		up = here.tangent
		if up.dot(was) < 0.0:
			up = -up
	var upward: bool = end[2] > 0.0
	if ended or was.dot(up) < 0.0 or p.distance_to(way.points[-1 if upward else 0][0]) < 1.0:
		# No water farther, or from here it runs the other way (a ridge it comes down on both sides of).
		if upward:
			way.top = true
		else:
			way.mouth = true
		return
	var q := [p, up, {}]
	if upward:
		way.points.append(q)
	else:
		way.points.push_front(q)
		way.mouth = int(here.feature) == LandLayout.OCEAN
	_go_on(way, end[2])


## The way up the river where the water of way `way` stands at its first point, by the place looked at now, `far` cells along
## its line (`here` its middle there, {} for no water): toward higher water, away from lower. Zero to look a little farther,
## one way and the other in turn, for that or a current; with neither in RUN_STILL places the river comes from farther off
## the sea, told where it was first looked at.
func _way_up(way: Way, far: float, here: Dictionary) -> Vector2:
	if not here.is_empty():
		if way.still > RUN_STILL:
			return currents.rises(here.at, here.tangent)
		var rise := (int(here.water) - way.level) * far * way.line.dot(here.tangent)
		if rise != 0.0:
			return here.tangent * signf(rise)
	way.still += 1
	if way.still > RUN_STILL + 1:
		return Vector2.ZERO
	far = RUN_STRIDE * ceilf(way.still / 2.0) * (1.0 if way.still % 2 == 1 else -1.0) if way.still <= RUN_STILL else 0.0
	way.ends = [[way.mid + way.line * far, Vector2.ZERO, far, 0]]
	return Vector2.ZERO


## Whether world point `p` is on someone's screen or within `margin` world units of it.
func _on_screen(p: Vector3, margin: float) -> bool:
	for view: Array in _screens:
		var d := Vector2(p.x - view[0].x, p.z - view[0].z)
		var half: Vector2 = view[2]
		if half == Vector2.ZERO:
			if d.length() < NEAR + margin:
				return true
			continue
		var right: Vector2 = view[1]
		if absf(d.dot(right)) < minf(half.x, NEAR) + margin and absf(d.y * right.x - d.x * right.y) < minf(half.y, NEAR) + margin:
			return true
	return false


## Those of a run no one sees any more are gone: far from everyone, at the top of the river or past it, or its phenomenon
## over. Whether some stay.
func _let_go(on: Array) -> bool:
	var stay := false
	for a in animals.duplicate():
		if a.run == "" or a.owner >= 0 or a.flock > 0:
			continue
		var over := not on.any(func(p: Array) -> bool: return p[0] == a.run)
		if not a.near and ((over or a.at_top or a.down) and not _on_screen(a.pos, RUN_MARGIN) or not _near_people(a.pos, RUN_KEEP)):
			_remove(a)
		else:
			stay = true
	return stay


## Brings a shoal of run `record` into the river by each of the people short of them: its `run_most` at the height of
## `wave`, one shoal a look.
func _bring(record: Dictionary, wave: float) -> void:
	var most := float(record.run_most) * wave
	var shoal: Array = record.shoal
	for who in people:
		var way: Way = _ways.get(who.get_instance_id())
		if way == null or way.points.is_empty() or not way.ends.is_empty():
			continue
		var have := 0
		for a in animals:
			if a.run == record.id and _within(a.pos, who.position, RUN_KEEP):
				have += 1
		var n := rng.randi_range(shoal[0], shoal[1])
		if have + n > most:
			continue
		# From down the river, as they come from the sea; from up it only where no other place is out of sight.
		var at := Vector2(who.position.x, who.position.z) / CELL
		var nearest := INF
		var below := []
		var above := []
		for q: Array in way.points:
			var p: Vector2 = q[0]
			if p.distance_to(at) < nearest:
				# The nearest so far: all before it lie down the river.
				nearest = p.distance_to(at)
				below.append_array(above)
				above.clear()
			var spot := Vector3(p.x, 0.0, p.y) * CELL
			if world.chunk_at(floori(p.x), floori(p.y)) != null and water_top(spot.x, spot.z) > -INF and not _on_screen(spot, RUN_MARGIN):
				above.append(q)
		if below.is_empty():
			below = above
		if below.is_empty():
			continue
		var from: Array = below[rng.randi() % below.size()]
		var kinds := _runs_by(record, way, from)
		if kinds.is_empty():
			continue
		_bring_shoal(record, kinds, from, n)
		return


## The kinds of run `record` a shoal at point `q` of way `way` is of: those that go there (_runs_there), or where none of
## its lands lies by, those of the way's nearest point that has some; [] where the river runs by none of them.
func _runs_by(record: Dictionary, way: Way, q: Array) -> Array:
	var i := way.points.find(q)
	for far in way.points.size():
		for j: int in [i + far, i - far]:
			if j >= 0 and j < way.points.size():
				var kinds := _runs_there(record, way.points[j])
				if not kinds.is_empty():
					return kinds
	return []


## The kinds of run `record` that go up the river at point `q` of its way (Way.points): those of the run's land nearest it,
## of several as near the one with the most ground there; [] where none lies by it. Only land kept is asked (laying out a
## column is dear), and what is found stays with the point.
func _runs_there(record: Dictionary, q: Array) -> Array:
	if record.biomes.is_empty():
		return record.runs
	var known: Dictionary = q[2]
	if known.has(record.id):
		return known[record.id]
	var x := floori(q[0].x)
	var z := floori(q[0].y)
	if world.chunk_at(x, z) == null:
		return []
	var land := Biomes.NONE
	for r: int in RUN_SHORE:
		var met := {}
		for d: Vector2i in SHORE_WAYS:
			var b: int = world.biome_at(x + d.x * r / 2, z + d.y * r / 2)
			if b != Biomes.NONE and Biomes.IDS[b] in record.biomes:
				met[b] = met.get(b, 0) + 1
				land = b if land == Biomes.NONE or met[b] > met.get(land, 0) else land
		if land != Biomes.NONE:
			break
	known[record.id] = _kinds_of(record, land)
	return known[record.id]


## The kinds of run `record` that go up the rivers of biome `land` (an index, Biomes.NONE for none).
static func _kinds_of(record: Dictionary, land: int) -> Array:
	if record.biomes.is_empty():
		return record.runs
	if land == Biomes.NONE or not Biomes.IDS[land] in record.biomes:
		return []
	return record.runs.filter(func(kind: String) -> bool:
		var own: Array = AiRules.SPECIES[kind].biomes
		return own.is_empty() or Biomes.IDS[land] in own)


## The kinds the runs bring by the water at `cell` now, by how many of each come: a fish trap far from everyone catches of
## them (ActionsTame.far_fish_kinds). None out of a river, or by lands no run comes to.
func run_kinds(cell: Vector3i) -> Dictionary:
	var out := {}
	if currents == null or clock == null or not "calendar" in clock:
		return out
	for p: Array in clock.calendar.running:
		var record := Phenomena.get_record(p[0])
		if record.get("runs", []).is_empty():
			continue
		var key := [cell.x, cell.z, record.id]
		if not _far.has(key):
			var land: int = water_biome(cell.x, cell.z) if gen != null else world.biome_at(cell.x, cell.z)
			var kinds := _kinds_of(record, land)
			var river: Dictionary = {} if kinds.is_empty() else _river_by(Vector2(cell.x, cell.z), Vector2(cell.x, cell.z))
			_far[key] = kinds if not river.is_empty() and Vector2(cell.x, cell.z).distance_to(river.at) <= RUN_IN else []
		for kind: String in _far[key]:
			out[kind] = maxf(1.0, record.run_most * clock.calendar.wave(p[0], clock) / _far[key].size())
	return out


## A shoal of `n` of run `record`, of its kinds `kinds`, at point `q` of a river's way (Way.points).
func _bring_shoal(record: Dictionary, kinds: Array, q: Array, n: int) -> void:
	var up: Vector2 = q[1]
	var side := Vector2(-up.y, up.x)
	for i in n:
		for attempt in 6:
			var off: Vector2 = up * rng.randf_range(-8.0, 8.0) + side * rng.randf_range(-6.0, 6.0)
			var at: Vector2 = ((q[0] as Vector2) + off) * CELL
			# The shoal is out of sight, but wide: none of it comes on a screen's edge.
			if world.chunk_at(floori(at.x / CELL), floori(at.y / CELL)) == null or water_room(at.x, at.y) < CELL \
					or water_top(at.x, at.y) == -INF or _on_screen(Vector3(at.x, 0.0, at.y), RUN_MARGIN * 0.5):
				continue
			var kind: String = kinds[rng.randi() % kinds.size()]
			var a := _add(kind, Vector3(at.x, _floor(AiRules.SPECIES[kind], at.x, at.y), at.y))
			a.run = record.id
			a.course = up
			a.pace = RUN_PACE * (1.0 + rng.randf_range(-RUN_SPREAD, RUN_SPREAD))
			a.dip_to = rng.randf_range(DIP, 1.0) * CELL
			a.leap_rest = rng.randf_range(0.0, 3.0)
			a.bank = (1 if rng.randf() < 0.5 else -1) if rng.randf() < RUN_BANKS else 0
			a.near = false
			a.state = "run"
			break


## What `a` of a run does now (Wildlife._decide): up the river while its current runs at it, a leap out of the water now
## and then. False once the current turned or the water ended: it has come to the top and mills about there as any fish.
func _run_on(a: Animal) -> bool:
	if a.hop > 0.0:
		return true
	if a.at_top:
		if a.leap_rest > 0.0:
			return false
		# It has spawned: down the river again, its water carries it over the falls, till no one sees it.
		a.at_top = false
		a.down = true
	if not _aim(a):
		_at_top(a)
		return false
	a.state = "run"
	a.cause = ""
	a.idle = 0.0
	if rng.randf() < 0.3:
		a.dip_to = rng.randf_range(DIP, 1.0) * CELL
	_swim_on(a)
	if a.hop <= 0.0 and a.leap_rest <= 0.0 and not a.under and not a.down and rng.randf() < LEAP_PLAY:
		_spring(a, a.course, 0.0)
	return not a.at_top


## `a` of a run has come to the top of its river, or to water it finds no way on in: it stays there a while.
func _at_top(a: Animal) -> void:
	a.at_top = true
	a.down = false
	a.under = false
	a.leap_rest = rng.randf_range(TOP_STAY.x, TOP_STAY.y)
	a.state = "wander"
	a.target = a.pos
	a.dip_to = rng.randf_range(DIP, DEEPEST) * CELL


## Turns `a` of a run up the river (down it once it has spawned): the way of the nearest point of the ways followed, back
## toward the middle from far off it; the way it went where none is near. False once it is past the river's beginning.
func _aim(a: Animal) -> bool:
	var at := Vector2(a.pos.x, a.pos.z) / CELL
	var best: Array = []
	var best_d := RUN_REACH * RUN_REACH * 0.25
	var last := false
	for way: Way in _ways.values():
		for i in way.points.size():
			var d := at.distance_squared_to(way.points[i][0])
			if d < best_d:
				best_d = d
				best = way.points[i]
				last = way.top and i == way.points.size() - 1
	if best.is_empty():
		return true
	var up: Vector2 = best[1]
	var off: Vector2 = at - best[0]
	var along := off.dot(up)
	if last and along > RUN_STRIDE * 0.5 and not a.down:
		return false
	var want := up * (-1.0 if a.down else 1.0)
	if a.bank != 0:
		var deep := Fishing.cells_deep(world, floori(at.x), floori(at.y))
		want += Vector2(-up.y, up.x) * a.bank * (BANK_TURN if deep > BANK_DEEP.y else -BANK_TURN if deep < BANK_DEEP.x else 0.0)
	else:
		var aside := off - up * along
		want -= aside.normalized() * RUN_BACK * clampf((aside.length() - RUN_WIDE) / RUN_WIDE, 0.0, 1.0)
	a.course = (a.course * 0.4 + want * 0.6).normalized() if a.course.dot(want) > -0.5 else want.normalized()
	return true


## Where `a` of a run goes from here: the open water ahead, round what stands in it; under a step of the water it
## gathers itself, then leaps (one going down goes over it). Looked at anew every RUN_LOOK_EACH of its way.
func _swim_on(a: Animal) -> void:
	a.ahead_from = a.pos
	var here := water_top(a.pos.x, a.pos.z)
	if here == -INF:
		return
	for turn: float in RUN_TURNS:
		var way := a.course.rotated(turn * (1.0 if a.id % 2 == 0 else -1.0))
		var at := a.pos + Vector3(way.x, 0.0, way.y) * RUN_AHEAD
		var top := water_top(at.x, at.z)
		if top == -INF or water_room(at.x, at.z) < CELL * 0.8 or (top > here + LEAP_STEP if a.down else top < here - LEAP_STEP):
			continue
		if top > here + LEAP_STEP:
			if not a.under:
				a.under = true
				a.leap_rest = rng.randf_range(LEAP_GATHER.x, LEAP_GATHER.y)
			if a.leap_rest > 0.0:
				# Gathers itself in the pool under the step.
				a.target = a.pos
			else:
				_spring(a, way, top - here)
			return
		a.target = a.pos + Vector3(way.x, 0.0, way.y) * 3.0
		return
	# No water to go on in: the end of the river.
	_at_top(a)


## Starts a leap of `a` the way `way`: over a step of the water `rise` world units high (it may fall back from one), or
## out of flat water (0).
func _spring(a: Animal, way: Vector2, rise: float) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var here := water_top(a.pos.x, a.pos.z)
	var far := rng.randf_range(1.1, 1.7)
	if rise > 0.0:
		for k in range(1, 9):
			var q := a.pos + Vector3(way.x, 0.0, way.y) * 0.25 * k
			if water_top(q.x, q.z) > here + LEAP_STEP:
				far = 0.25 * k + 0.45
				break
	var to := a.pos + Vector3(way.x, 0.0, way.y) * far
	var top := water_top(to.x, to.z)
	if top == -INF or water_room(to.x, to.z) < CELL * 0.8 or _over_hull(a, way * far, LEAP_TIME + LEAP_CLIMB_TIME * rise):
		return
	a.leap_back = rise > LEAP_MOST or rise > 0.0 and rng.randf() > (FALL_LUCK if rise > 0.75 else RAPID_LUCK)
	a.leap_from = a.pos
	a.leap_way = Vector3(way.x, 0.0, way.y)
	# One that falls back only gets to the foot of the step.
	a.leap_far = far if not a.leap_back else maxf(0.1, far - 0.75)
	a.leap_rise = 0.0 if a.leap_back else top - here
	a.leap_high = LEAP_HIGH * rng.randf_range(0.8, 1.25) + (rise * rng.randf_range(0.4, 0.8) if a.leap_back else a.leap_rise * (0.5 + LEAP_OVER))
	a.leap_time = LEAP_TIME + LEAP_CLIMB_TIME * rise
	a.hop = 0.001
	a.state = "leap"
	a.dip = DIP * CELL
	a.dip_to = a.dip
	a.pos.y = _floor(spec, a.pos.x, a.pos.z)
	a.leap_from.y = a.pos.y


## A leap of `a` out of the water a step on: along its way, up over the step and down past it, or up at the falling water
## and back into the pool. `lift` is how high over the line from water to water it is.
func _vault(a: Animal, spec: Dictionary, delta: float) -> void:
	a.hop = minf(1.0, a.hop + delta / a.leap_time)
	var t := a.hop
	var along := sin(PI * t) if a.leap_back else t
	a.pos = a.leap_from + a.leap_way * a.leap_far * along
	a.pos.y = a.leap_from.y + a.leap_rise * t
	a.lift = a.leap_high * 4.0 * t * (1.0 - t)
	a.moving = true
	if absf(a.leap_way.x) > 0.2:
		a.facing = signf(a.leap_way.x)
	if t < 1.0:
		return
	a.hop = 0.0
	a.lift = 0.0
	# One that fell back is in the pool where it was, its nose to the fall: it does not turn to where it fell.
	a.moving = not a.leap_back
	if not a.leap_back:
		a.under = false
	a.leap_rest = rng.randf_range(LEAP_AGAIN.x, LEAP_AGAIN.y) if a.leap_back else rng.randf_range(LEAP_GATHER.x, LEAP_GATHER.y)
	a.vel = Vector2(a.leap_way.x, a.leap_way.z) * (0.0 if a.leap_back else spec.speed * a.pace)
	a.state = "run"
	a.target = a.pos
	_look_floor(a, spec, a.pos)
	a.dip_to = rng.randf_range(DIP, 1.0) * CELL
