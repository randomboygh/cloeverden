extends "res://tests/unit/test_case.gd"
## The trails of the wild beasts (BeastWay, BeastWays; SkillSet.trail_reach): the way one came by is kept without the
## loops, its past made up a few points at a time over ground it could walk, a flock's mates beside their first one, and
## a copy told only what changed stays the same.

const BeastWay := preload("res://src/shared/game/beast_way.gd")
const BeastWays := preload("res://src/shared/game/beast_ways.gd")
const CELL := WorldData.CELL


func run() -> void:
	_test_way()
	_test_copy()
	_test_past()
	_test_ways()
	_test_flock()


## A point every STRIDE, no more than MOST, their numbers kept; where it comes back near its way the loop is cut out.
func _test_way() -> void:
	var way := BeastWay.new()
	for i in 33:
		way.add(Vector3(i * 0.25, 1.0, 0.0))
	_check(way.points.size() == 9 and way.first == BeastWay.MOST and way.end() == BeastWay.MOST + 9,
		"8 units straight on in steps of 0.25 are 9 points, one a unit (%d)" % way.points.size())
	# Round a square and back over its own way.
	for at: Vector3 in [Vector3(8, 1, 3), Vector3(8, 1, 6), Vector3(4, 1, 6), Vector3(4, 1, 3)]:
		var from := way.points[-1]
		for i in 21:
			way.add(from.lerp(at, i / 20.0))
	var number := way.add(Vector3(4, 1, 1.5))
	_check(number == BeastWay.MOST + 5 and way.points.size() == 6 and way.points[-1] == Vector3(4, 1, 1.5),
		"the loop is cut out where it comes back near its way: point %d of %d" % [number, way.points.size()])
	_check(way.add(Vector3(4, 1, 1.0)) == -1, "no new point within a stride")
	way.add(Vector3(4, 5, 0.2))
	var held := way.points.size()
	way.add(Vector3(4, 5, -4.0))
	_check(way.points.size() == held + 1, "a way that passes over another, higher up, is no loop")
	for i in 300:
		way.add(Vector3(4, 5, -5.0 - i))
	_check(way.points.size() == BeastWay.MOST and way.points[-1].z == -304.0 and way.first > BeastWay.MOST,
		"the oldest points go, their numbers with them")


## What a client is told of a way as it changes keeps its copy the same (Protocol.TRAIL), but for a few points older
## than the way's own first ones.
func _test_copy() -> void:
	var way := BeastWay.new()
	var copy := BeastWay.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var at := Vector3.ZERO
	var heading := 0.0
	var due := 0
	var same := true
	var cut := 0
	for i in 3000:
		heading += rng.randf_range(-0.6, 0.6)
		at += Vector3(cos(heading), 0.0, sin(heading)) * 0.5
		var had := way.points.size()
		var from := way.add(at)
		if from < 0:
			continue
		cut += int(way.points.size() < had)
		due = mini(due, from)
		if i % 3 == 0:
			var told := maxi(due, way.first)
			copy.take(told, way.points.slice(told - way.first))
			due = 1 << 30
			same = same and copy.points.slice(-way.points.size()) == way.points and copy.end() == way.end()
	_check(same and cut > 20, "told only from the first point that changed, the copy is the way itself (%d loops cut)" % cut)
	# One told the end alone knows the end; told of one far ahead of its own it takes that alone.
	var some := BeastWay.new()
	some.take(way.end() - 5, way.points.slice(-5))
	_check(some.points == way.points.slice(-5) and some.end() == way.end(), "one told the last five points knows those")
	some.take(way.end() + 40, PackedVector3Array([Vector3.ONE]))
	_check(some.points.size() == 1 and some.end() == way.end() + 41, "and drops them when what lies between was not told")


## A past made up leads to where the beast stands, in steps it could take, round what it could not, from about the side asked.
func _test_past() -> void:
	var w := _flat(128)
	# A pit across the way but for a pass.
	for x in range(20, 108):
		for z in range(40, 43):
			w.set_cell(x, 0, z, Mat.AIR)
	var floor_at := func(x: float, z: float) -> float: return w.ground_height(x / CELL, z / CELL) * CELL
	var to := Vector3(32.0, CELL, 60.0)
	var rng := RandomNumberGenerator.new()
	var bad := 0
	var least := INF
	var short := 0
	var asides := 0
	for i in 30:
		rng.seed = i
		var past := BeastWay.Past.new(to, 100, rng, floor_at, Wildlife.MAX_STEP).from_side(Vector2(0.0, -1.0))
		var calls := 1
		while not past.make(8):
			calls += 1
		var from := to
		for p in past.back:
			bad += int(p.y <= 0.0 or absf(Vector2(p.x - from.x, p.z - from.z).length() - BeastWay.STRIDE) > 0.001
				or floor_at.call(p.x, p.z) != p.y)
			from = p
		short += int(past.back.size() < 100)
		asides += int(from.z > to.z)
		if past.back.size() == 100:
			least = minf(least, Vector2(from.x - to.x, from.z - to.z).length() / (100.0 * BeastWay.STRIDE))
			_check(calls == 13, "made 8 points a call, a hundred of them take 13 calls (%d)" % calls)
	_check(bad == 0, "every step of a past is one stride over ground that is there (%d are not)" % bad)
	_check(asides <= 3 and short < 15, "it comes from about the side asked (%d do not), and most find a way on (%d stop)" % [asides, short])
	_check(least > 0.2, "it does not wind round itself: the straightest way is over 0.2 of it (%.2f)" % least)
	var stuck := BeastWay.Past.new(to, 100, rng, func(_x: float, _z: float) -> float: return 0.0, Wildlife.MAX_STEP)
	_check(stuck.make(8) and stuck.back.is_empty(), "where there is no ground it has none")


## A beast's way is kept once it is asked for: whole after a while, with where it walks from then on; none of a tame one
## or of a species that leaves no track, and none of one gone.
func _test_ways() -> void:
	var life := _life()
	var ways := BeastWays.new()
	ways.wildlife = life
	life.stepped.connect(ways.stepped)
	life.gone.connect(ways.forget)
	var deer: Wildlife.Animal = life._add("animals:deer", Vector3(30.0, CELL, 30.0))
	var told: Array = []
	ways.changed.connect(func(a, from: int) -> void: told.append([a.id, from]))
	life.stepped.emit(deer, Vector3(28.0, CELL, 30.0), Vector2.LEFT, true, 1.0)
	ways.step()
	_check(told.is_empty(), "nothing is kept of one nobody asks for")
	_check(ways.of(deer) == null, "its past is not made up at once")
	# It walks on while that is made.
	life.stepped.emit(deer, Vector3(31.0, CELL, 30.0), Vector2.RIGHT, true, 1.0)
	_check(told.is_empty(), "nor told before it is whole")
	var ticks := 0
	while ways.of(deer) == null and ticks < 100:
		ways.step()
		ticks += 1
	var way := ways.of(deer)
	_check(way != null and ticks > 5 and told == [[deer.id, way.first]], "a while later it is there, and told (%d ticks)" % ticks)
	_check(way.points.size() > 50 and way.points[-1] == Vector3(31.0, CELL, 30.0) and way.points[-2] == Vector3(30.0, CELL, 30.0)
		and way.points[0].x < 25.0, "it goes from the people's side to where it stands: %d points from %v" % [way.points.size(), way.points[0]])
	told.clear()
	life.stepped.emit(deer, Vector3(32.0, CELL, 30.0), Vector2.RIGHT, true, 1.0)
	_check(told == [[deer.id, way.end() - 1]] and way.points[-1].x == 32.0, "each step on adds to it")
	_check(BeastWays.leaves(deer), "a wild deer leaves a trail")
	deer.owner = 3
	_check(not BeastWays.leaves(deer) and ways.of(deer) == null and ways._ways.is_empty(), "a tame one none")
	var bird: Wildlife.Animal = life._add("animals:sparrow", Vector3(20.0, CELL, 20.0))
	_check(ways.of(bird) == null and ways._asked.is_empty(), "nor does a sparrow")
	var hare: Wildlife.Animal = life._add("animals:rabbit", Vector3(20.0, CELL, 20.0))
	ways.of(hare)
	ways.step()
	life._remove(hare)
	ways.step()
	_check(ways._ways.is_empty() and ways._asked.is_empty() and ways._past == null, "one gone is forgotten, its past half made too")


## The mates of a flock came by the way of its first one, beside it.
func _test_flock() -> void:
	var life := _life()
	var ways := BeastWays.new()
	ways.wildlife = life
	var lead: Wildlife.Animal = life._add("animals:deer", Vector3(40.0, CELL, 30.0))
	var mates: Array = []
	for i in 3:
		var a: Wildlife.Animal = life._add("animals:deer", Vector3(39.0 + i, CELL, 31.0))
		a.lead = lead
		mates.append(a)
		ways.of(a)
	for i in 100:
		ways.step()
	var first := ways.of(lead)
	_check(first != null and mates.all(func(a) -> bool: return ways.of(a) != null), "the first one's way is made for its mates")
	var far := 0.0
	for a in mates:
		var way := ways.of(a)
		_check(way.points.size() == first.points.size(), "as long as the first one's")
		for i in way.points.size() - 10:
			far = maxf(far, way.points[i].distance_to(first.points[i]))
	_check(far > 0.1 and far < 1.5, "their ways go beside its way (%.2f units off at most)" % far)


## The animals of a world with a floor of stone 128 cells square, one of the people at its west side.
func _life() -> Wildlife:
	var life := Wildlife.new()
	life.world = _flat(128)
	life.clock = Clock.new()
	var person := Who.new()
	person.position = Vector3(5.0, CELL, 30.0)
	life.people = [person]
	return life
