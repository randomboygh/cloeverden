extends "res://tests/unit/test_case.gd"
## The trails of the wild beasts (BeastWay, BeastWays; SkillSet.trail_reach): the way one came by is kept without the
## loops, its past made up a few points at a time over ground it could walk, a flock's mates beside their first one, and
## a copy told only what changed stays the same; on the client (Trails) the prints lie in the maps of the footprints and
## of the trodden grass as long as the trail shows, whoever steps there, and fade as others once they are no part of it.

const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const BeastWays := preload("res://src/shared/game/beasts/beast_ways.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Trails := preload("res://src/client/world/trails.gd")
const Trample := preload("res://src/client/world/trample.gd")
const ContentSchema := preload("res://src/shared/content/content_schema.gd")
const BenchTrails := preload("res://src/client/ui/bench/bench_trails.gd")
const CELL := WorldData.CELL


func run() -> void:
	_test_way()
	_test_copy()
	_test_past()
	_test_ways()
	_test_flock()
	_test_shapes()
	_test_glyphs()
	_test_drawn()
	_test_relief()
	_test_walks()
	_test_gone()
	_test_bench()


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
	some = BeastWay.new()
	some.take(way.end() - 5, way.points.slice(-5))
	_check(some.take(way.end() - 9, way.points.slice(-9)) == way.end() and some.points == way.points.slice(-9),
		"told more of the same way, nothing it knew is another")
	var turned := way.points.slice(-9)
	turned[7] += Vector3.UP
	_check(some.take(way.end() - 9, turned) == way.end() - 2, "but from where it is another on")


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


## Every `track` a species may name has its prints, and only beasts that walk leave one.
func _test_shapes() -> void:
	var tracks: Array = ContentSchema.SCHEMAS.creatures.track.values.filter(func(v: String) -> bool: return v != "")
	_check(Trails.SHAPES.keys().size() == tracks.size() and Trails.SHAPES.keys().all(func(k: String) -> bool: return k in tracks),
		"the tracks of the data are those drawn: %s, %s" % [tracks, Trails.SHAPES.keys()])
	var out := []
	for id: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[id]
		if spec.track != "" and (spec.flies or spec.swims):
			out.append(id)
	_check(out.is_empty() and AiRules.SPECIES["animals:deer"].track == "hoof", "what flies or swims leaves none: %s" % [out])
	var shades := Trails.shades(40)
	_check(shades.size() == 40 and shades[0] == Trails.SHADES and shades[-1] > 0 and shades[-1] < 3 and shades[20] < shades[0]
		and shades[20] > shades[39], "the farther back the paler: %s" % [shades])


## Each print's texels are its floor or its far wall, the wall where nothing of it lies farther north; its lit lip lies south
## of the whole of it, never between its toes, and the line of the rim beside and north of it alone.
func _test_glyphs() -> void:
	var trails := Trails.new()
	var wrong := []
	for track: String in Trails.SHAPES:
		for turn in 8:
			var at := {}
			var last := 0
			for o in trails._glyph(Trails.SHAPES[track], turn):
				if at.has(Vector2(o.x, o.y)) or int(o.z) < last:
					wrong.append([track, turn, "twice or out of turn", o])
				last = int(o.z)
				at[Vector2(o.x, o.y)] = last
			var foot := at.keys().filter(func(o: Vector2) -> bool: return at[o] <= Trails.WALL)
			for o: Vector2 in at:
				var ok := true
				match at[o]:
					Trails.FLOOR: ok = o + Vector2.UP in foot
					Trails.WALL: ok = not o + Vector2.UP in foot
					Trails.LIP: ok = o + Vector2.UP in foot and not o + Vector2.DOWN in foot and not o + Vector2.DOWN * 2.0 in foot
					Trails.LINE: ok = o + Vector2.DOWN in foot or o + Vector2.LEFT in foot or o + Vector2.RIGHT in foot
				if not ok:
					wrong.append([track, turn, at[o], o])
			if not at.values().has(Trails.LIP):
				wrong.append([track, turn, "no lip"])
	_check(wrong.is_empty(), "every print has its floor, wall, lip and line in their places: %s" % [wrong.slice(0, 4)])
	trails.free()


## A trail over grass, a deer's, 30 points straight east to x 20, told to the drawing; the player stands by the deer and
## reads 24 of them, 22 are near enough to be laid.
class Drawn:
	var world: WorldData
	var tracks
	var trails
	var wild := RemoteWildlife.new()
	var deer

	func _init() -> void:
		world = WorldData.new(8, Vector2i(256, 128))
		for z in 128:
			for x in 256:
				world.set_cell(x, 0, z, Mat.GRASS)
		tracks = Tracks.new()
		tracks.world = world
		tracks.focus = Vector3(20.0, CELL, 20.0)
		tracks._ready()
		trails = tracks.trails
		trails.reach = 24.0 * BeastWay.STRIDE
		trails.sight = 12.0
		wild.take_born([4, "animals:deer", 0, Vector3(20.0, CELL, 20.0)])
		deer = wild.by_id(4)
		trails.watch(wild)
		var way := PackedVector3Array()
		for i in 30:
			way.append(Vector3(20.0 - (29 - i) * BeastWay.STRIDE, CELL, 20.0))
		wild.take_trail([4, 100, way])

	## Frames of a sixtieth of a second.
	func frames(n: int) -> void:
		for i in n:
			tracks.elapsed += 1.0 / 60.0
			tracks._follow()
			tracks.trample.focus = tracks.focus
			tracks.trample.step(1.0 / 60.0)
			trails.step(1.0 / 60.0)

	## How many texels of the prints' map are `parts` of trails' prints; with `x`, the g of the plainest within 0.4 of it on
	## the trail.
	func kept(x := INF, parts := [Trails.FLOOR, Trails.WALL]) -> int:
		var n := 0
		for tz in range(floori(19.0 * 16), floori(21.0 * 16)):
			for tx in (range(-24 * 16, 24 * 16) if x == INF else range(floori((x - 0.4) * 16), floori((x + 0.4) * 16))):
				var c: Color = tracks.image.get_pixel(posmod(tx + (floori(tracks.focus.x * 16) if x == INF else 0), Tracks.MAP), posmod(tz, Tracks.MAP))
				if roundi(c.b * 255.0) - Tracks.KEPT in parts:
					n = n + 1 if x == INF else maxi(n, roundi(c.g * 255.0))
		return n

	func lane(x: float) -> float:
		var c: Color = tracks.trample.image.get_pixel(posmod(floori(x * Trample.TEXELS), Trample.MAP), posmod(floori(20.0 * Trample.TEXELS), Trample.MAP))
		return c.r if Trample._in_lane(c) else 0.0


	## How many texels of the prints' map have the b of `mark`.
	func marked(mark: int) -> int:
		var n := 0
		for tz in range(floori(19.0 * 16), floori(21.0 * 16)):
			for tx in range(-24 * 16, 24 * 16):
				n += int(roundi(tracks.image.get_pixel(posmod(tx + floori(tracks.focus.x * 16), Tracks.MAP), tz % Tracks.MAP).b * 255.0) == mark)
		return n


func _test_drawn() -> void:
	var d := Drawn.new()
	d.frames(1)
	var first := d.kept()
	d.frames(5)
	var early := d.kept(20.0)
	d.frames(120)
	var all := d.kept()
	_check(first > 0 and first < all / 2 and early > 0 and early < 100 and all == 22 * 12,
		"a trail told comes up in a while: %d texels of %d in the first frame, %d dark by the deer" % [first, all, early])
	_check(d.trails.shows(4) and d.kept(20.0) == 255 and d.kept(12.0) < 255 and d.kept(6.4) < d.kept(12.0) and d.kept(6.4) > 100,
		"darkest by the deer, paler back: %d, %d, %d" % [d.kept(20.0), d.kept(12.0), d.kept(6.4)])
	_check(d.lane(20.0) == 1.0 and d.lane(5.6) > 0.0 and d.lane(5.6) < 1.0, "the grass lies along it: %.2f, %.2f" % [d.lane(20.0), d.lane(5.6)])
	_check(d.trails._due.is_empty(), "then there is nothing to do")
	# Whoever walks over it leaves it as it is.
	for i in 8:
		d.tracks.leave(Vector3(14.0 + i * 0.5, CELL, 20.0), Vector2(1, 0), i % 2 == 0, true, 1.0)
	d.frames(5)
	_check(d.kept() == all and d.lane(16.0) > 0.0, "boots do not wipe it out (%d)" % d.kept())
	d.tracks.elapsed += 60.0
	d.tracks._expire()
	d.tracks.trample.elapsed += 20.0
	d.tracks.trample._expire()
	_check(d.kept() == all and d.lane(16.0) > 0.0 and d.tracks._living.is_empty(), "nor do they when they fade (%d)" % d.kept())
	# Less of the skill (it fades): the far end goes; none, all of it.
	d.trails.reach = 12.0 * BeastWay.STRIDE
	d.frames(60)
	_check(d.kept() < all and d.kept() > 0 and d.kept(8.0) == 0 and d.kept(20.0) == 255 and d.lane(8.0) == 0.0, "a lower skill shows less of it")
	d.trails.reach = 0.0
	d.frames(60)
	_check(d.kept() == 0 and not d.trails.shows(4) and d.lane(20.0) == 0.0, "none of it shows nothing")
	d.tracks.free()


## A print is a hollow: a lit lip on any soft ground, a line round it too in snow, a flat scuff on ice. No rim lies over
## another print; let go, a print keeps its rim in snow alone.
func _test_relief() -> void:
	var d := Drawn.new()
	d.frames(150)
	var all := d.kept()
	_check(d.kept(INF, [Trails.WALL]) == all * 2 / 3 and d.kept(INF, [Trails.LIP]) == all / 3 and d.kept(INF, [Trails.LINE]) == 0,
		"on grass a deer's prints have a far wall and a lit lip: %d and %d of %d, %d of a line" % [d.kept(INF, [Trails.WALL]),
		d.kept(INF, [Trails.LIP]), all, d.kept(INF, [Trails.LINE])])
	# Snow falls: the same prints with a line round them.
	d.tracks.snow = 1.0
	d.frames(60)
	_check(d.kept() == all and d.kept(INF, [Trails.LIP]) == all / 3 and d.kept(INF, [Trails.LINE]) > all / 2,
		"in snow a line round them too: %d of %d" % [d.kept(INF, [Trails.LINE]), d.kept()])
	# A wolf comes along the same way, a quarter of a stride off.
	d.wild.take_born([5, "animals:wolf", 0, Vector3(20.2, CELL, 20.0)])
	var way := PackedVector3Array()
	for i in 30:
		way.append(Vector3(20.2 - (29 - i) * BeastWay.STRIDE, CELL, 20.0))
	d.wild.take_trail([5, 100, way])
	d.frames(150)
	var over := 0
	var met := 0
	for t in d.trails._trails.values():
		for p in t.laid.values():
			for i in p.texels.size():
				var b := roundi(d.tracks.image.get_pixel(p.texels[i] % Tracks.MAP, p.texels[i] / Tracks.MAP).b * 255.0) - Tracks.KEPT
				over += int(p.parts[i] <= Trails.WALL and b > Trails.WALL)
				met += int(p.parts[i] > Trails.WALL and b <= Trails.WALL)
	_check(over == 0 and met > 0, "a rim gives way to a print, no print to a rim (%d, %d)" % [met, over])
	# Boots went there before it was read.
	d.trails.reach = 0.0
	d.frames(60)
	for i in 12:
		d.tracks.leave(Vector3(10.0 + i * 0.6, CELL, 20.0), Vector2(1, 0), i % 2 == 0, true, 1.0)
	var boots: Image = d.tracks.image.duplicate()
	d.trails.reach = 24.0 * BeastWay.STRIDE
	d.frames(150)
	over = 0
	met = 0
	for t in d.trails._trails.values():
		for p in t.laid.values():
			for i in p.texels.size():
				var at := Vector2i(p.texels[i] % Tracks.MAP, p.texels[i] / Tracks.MAP)
				var was := boots.get_pixelv(at)
				if p.parts[i] > Trails.WALL and was.r > 0.0 and was.b == 0.0:
					met += 1
					over += int(roundi(d.tracks.image.get_pixelv(at).b * 255.0) > Tracks.KEPT + Trails.WALL)
	_check(over == 0 and met > 0, "nor does it lie over a person's print (%d, %d)" % [met, over])
	d.wild.take_gone([5])
	d.wild.take_gone([4])
	d.frames(60)
	_check(d.kept(INF, range(Tracks.KEPT_PARTS)) == 0 and d.marked(Tracks.RIM_LIT) > 0 and d.marked(Tracks.RIM_SHADE) > d.marked(Tracks.RIM_LIT),
		"let go in snow they keep the rim: %d lit, %d shaded" % [d.marked(Tracks.RIM_LIT), d.marked(Tracks.RIM_SHADE)])
	d.tracks.free()
	d = Drawn.new()
	d.frames(150)
	d.wild.take_gone([4])
	d.frames(60)
	_check(d.marked(Tracks.RIM_LIT) + d.marked(Tracks.RIM_SHADE) + d.kept(INF, range(Tracks.KEPT_PARTS)) == 0, "on grass none")
	d.tracks.free()
	# Over a frozen pond.
	d = Drawn.new()
	for z in range(36, 44):
		for x in range(8, 48):
			d.world.set_cell(x, 0, z, Mat.WATER)
	d.world.water_frozen = true
	d.frames(150)
	var laid: Dictionary = d.trails._trails[4].laid
	var scuffs := 0
	for p in laid.values():
		if p.mark >> 5 == Tracks.ICE:
			scuffs += int(p.texels.size() == 12 and Array(p.parts).max() == Trails.FLOOR)
	_check(scuffs > 10, "on ice they are flat (%d of %d)" % [scuffs, laid.size()])
	d.tracks.free()


## The beast walks on, cuts a loop; the player walks away and back.
func _test_walks() -> void:
	var d := Drawn.new()
	d.frames(150)
	var all := d.kept()
	var at := Vector3(20.0, CELL, 20.0)
	d.tracks.leave(at, Vector2(1, 0), true, false, 1.0, d.trails.shows(4))
	_check(d.tracks._living.is_empty() and not d.tracks.trample._living.is_empty(), "a step of a beast whose trail shows is the trail's, the grass bends")
	var before := d.kept(8.8)
	for i in 3:
		d.wild.take_trail([4, 130 + i, PackedVector3Array([Vector3(20.8 + i * 0.8, CELL, 20.0)])])
	d.frames(20)
	_check(d.kept(22.4) == 255 and d.kept(8.8) < before, "its next prints lie by it, darkest, the ones behind go paler")
	# A loop: back beside the point numbered 119.
	d.wild.take_trail([4, 120, PackedVector3Array([Vector3(12.0, CELL, 21.0)])])
	d.frames(20)
	_check(d.kept(17.0) == 0 and d.kept(11.2) > 200 and d.deer.way.end() == 121, "what a loop cut out is no trail any more")
	_check(not d.tracks._living.is_empty() and d.lane(17.0) == 0.0, "but prints that fade, and grass that stands up")
	d.tracks.elapsed += 60.0
	d.tracks._expire()
	_check(d.tracks._living.is_empty(), "and are gone")
	# The player goes far off and comes back.
	var had := d.kept()
	d.tracks.focus.x = 70.0
	d.frames(60)
	_check(d.trails._trails[4].laid.is_empty(), "far from it nothing of it is laid")
	d.tracks.focus.x = 20.0
	d.frames(60)
	_check(d.kept() == had and all > had, "back by it, it is as it was (%d, %d)" % [d.kept(), had])
	var most := 0
	for i in 40:
		d.tracks.focus.x -= 0.4
		var laid: int = d.trails._trails[4].laid.size()
		d.frames(1)
		most = maxi(most, d.trails._trails[4].laid.size() - laid)
	_check(most <= Trails.WORK, "at most so many prints are laid a frame: %d" % most)
	d.tracks.free()


## The trail of a beast killed, tamed or gone fades as other prints do; nothing is left of it in the maps.
func _test_gone() -> void:
	for how: String in ["gone", "tame"]:
		var d := Drawn.new()
		d.frames(150)
		var all := d.kept()
		if how == "gone":
			d.wild.take_gone([4])
		else:
			d.wild.take_tame([4, 1, "Host", false, [7, -1, "", false, -1, -1, -1, 0, [0, "", "", -1, false, "", ""]]])
		_check(not d.trails.shows(4), "the trail of one %s is not read any more" % how)
		d.frames(60)
		var prints := 0
		for one: Array in d.tracks._living:
			prints += one[2].size()
		_check(d.kept() == 0 and prints == all, "its prints are as any (%s): %d of %d" % [how, prints, all])
		d.tracks.elapsed += 60.0
		d.tracks._expire()
		d.tracks.trample.elapsed += 11.0
		d.tracks.trample._expire()
		var left := 0
		for z in range(0, Tracks.MAP):
			for x in range(0, Tracks.MAP):
				left += int(d.tracks.image.get_pixel(x, z).r > 0.0)
		for z in Trample.MAP:
			for x in Trample.MAP:
				left += int(d.tracks.trample.image.get_pixel(x, z).a > 0.0)
		_check(left == 0, "and are gone in their time, all of them (%d left)" % left)
		d.tracks.free()


## The benchmark's beasts (BenchTrails) walk past with their trails whatever the player's skill, and leave nothing behind.
func _test_bench() -> void:
	var d := Drawn.new()
	d.trails.reach = 0.0
	d.frames(60)
	_check(d.kept() == 0, "no trail for one without the skill")
	var game := {"world": d.world, "tracks": d.tracks, "player": {"position": Vector3(60.0, CELL, 32.0)}}
	d.tracks.focus = game.player.position
	var bench = BenchTrails.make(game, 12)
	d.frames(300)
	_check(d.trails._trails.size() == 13 and d.trails.shows(-12), "the benchmark's twelve have their trails")
	var by: Dictionary = d.trails._trails[-1].laid
	var end: int = d.trails._trails[-1].way.end()
	_check(by.size() > 15 and by.has(end - 1), "laid by the player (%d prints)" % by.size())
	bench._since -= 5 * BenchTrails.STEP_MS
	bench.step()
	d.frames(60)
	_check(d.trails._trails[-1].way.end() >= end + 5 and by.has(end + 4), "they walk on, their prints behind them")
	bench.drop()
	d.frames(60)
	_check(d.trails._trails.size() == 1 and not d.trails.shows(4), "and are gone after the case")
	d.tracks.free()


## The animals of a world with a floor of stone 128 cells square, one of the people at its west side.
func _life() -> Wildlife:
	var life := Wildlife.new()
	life.world = _flat(128)
	life.clock = Clock.new()
	var person := Who.new()
	person.position = Vector3(5.0, CELL, 30.0)
	life.people = [person]
	return life
