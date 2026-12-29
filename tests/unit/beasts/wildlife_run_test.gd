extends "res://tests/unit/test_case.gd"
## The runs (WildlifeRun): the salmon a rare phenomenon brings up a river. The river's way is found once and grows as one
## walks; shoals come from down the river, out of sight, up to their number; they swim up, gather under a fall, some
## get over it and some fall back, none leaves the water; where the river begins they stay a while and go down again; once
## the phenomenon is over they are gone when no one looks; what is caught of them takes nothing from the river's own fish.
## Some keep to the shallows by the banks, where a leister takes them, as it does in a leap; they come to a float and a
## fish trap oftener than others and at any hour, and into a trap far from everyone.

const RUN := "animals:salmon_run"
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")
const Currents := preload("res://src/shared/world/currents.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")

## The river: MIDDLE is its middle column, HALF its half width, all along z; it begins at row TOP and runs south. Past row
## FALL (up the river) its water stands three levels higher, past row RAPID one. It is two cells deep in the SHALLOW ones by
## each bank, and down to the ground between them.
const MIDDLE := 48
const HALF := 9
const TOP := 24
const FALL := 60
const RAPID := 110
const SHALLOW := 3
const SIZE := Vector2i(96, 224)


## The currents of that river (Currents), counting what is asked of it. `stands`: the rows its water stands in, no current
## told there; `flat`: its water at one level.
class River extends RefCounted:
	var asked := 0
	var stands := Vector2i.ZERO
	var flat := false
	func middle(p: Vector2) -> Dictionary:
		asked += 1
		var wet := p.y >= TOP and p.y < SIZE.y
		return {"at": Vector2(MIDDLE, p.y), "tangent": Vector2(0.0, 1.0), "feature": LandLayout.RIVER,
			"water": (5 if flat else level(int(p.y))) if wet else -1}

	func at(_x: int, z: int) -> Vector2:
		return Vector2(0.0, 2.0) if z >= TOP and (z < stands.x or z >= stands.y) else Vector2.ZERO

	func waits(_x: int, _z: int) -> bool:
		return false

	func rises(_p: Vector2, along: Vector2) -> Vector2:
		return -along

	## The level of the river's water at row `z` (its top cell).
	static func level(z: int) -> int:
		return 8 if z < FALL else 5 if z < RAPID else 4


static func _level(z: int) -> int:
	return River.level(z)


func run() -> void:
	var w := _valley()
	_test_way(w)
	_test_still(w)
	_test_middle()
	_test_test_ground()
	_test_run(w)
	_test_lands()
	_test_leap(w)
	_test_caught(w)
	_test_banks(w)
	_test_line(w)
	_test_far_trap(w)
	_test_met(w)


## The river, its banks two levels over the higher water, in the land `land` tells for a row (the taiga with none told).
func _valley(land := Callable()) -> WorldData:
	var taiga := Biomes.index("biomes:taiga")
	var w := WorldData.new(16, SIZE)
	for z in SIZE.y:
		for x in SIZE.x:
			var wet := absi(x - MIDDLE) < HALF and z >= TOP
			var top := _level(z) if wet else 10
			var bed := top - 2 if HALF - absi(x - MIDDLE) <= SHALLOW else 1
			for y in range(1, top + 1):
				w.set_cell(x, y, z, Mat.WATER if wet and y > bed else Mat.DIRT)
			w.chunk_at(x, z).biome[WorldData.col_of(x, z)] = land.call(z) if land.is_valid() else taiga
	return w


func _life(w: WorldData, at: Vector2) -> Wildlife:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.season = 2
	life.clock.calendar.pin = RUN
	life.clock.calendar.step(life.clock, 1)
	life.density = 0.0
	life.rng.seed = 5
	life.currents = River.new()
	var who := Who.new()
	who.position = Vector3(at.x, 10.0, at.y) * WorldData.CELL
	life.people = [who]
	# What they see: ten cells to each side of them, twelve up and down.
	life.look_from([[who.position, Vector2.RIGHT, Vector2(5.0, 6.0)]])
	return life


func _fish(life: Wildlife) -> Array:
	return life.animals.filter(func(a) -> bool: return a.run == RUN)


func _run_for(life: Wildlife, seconds: float) -> void:
	for i in int(seconds / 0.05):
		if i % 10 == 0:
			life.look_from([[life.people[0].position, Vector2.RIGHT, Vector2(5.0, 6.0)]])
		life.update(0.05)


## The way of a river: its points go from down the river up, each with the way up; walking along keeps them and asks only for
## the new ones; its top ends it.
func _test_way(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 150))
	var river: River = life.currents
	for i in 80:
		life._find_ways()
	var way = life._ways.values()[0]
	var rows: Array = way.points.map(func(q: Array) -> float: return q[0].y)
	var sorted := rows.duplicate()
	sorted.sort()
	sorted.reverse()
	_check(rows.size() > 8 and rows == sorted and way.points.all(func(q: Array) -> bool: return q[1] == Vector2(0.0, -1.0)),
		"a river's way goes from down it up: %s" % [rows])
	_check(way.ends.is_empty() and way.mouth and not way.top, "it ends at the river's mouth, its top is out of reach")
	var asked := river.asked
	life.people[0].position.z -= 16.0 * WorldData.CELL
	for i in 80:
		life._find_ways()
	_check(river.asked - asked <= 5 and way.points[-1][0].y < rows[-1], "walking along it only the new points are asked for: %d" % (river.asked - asked))
	life.people[0].position.z = 60.0 * WorldData.CELL
	for i in 80:
		life._find_ways()
	_check(way.top and way.points[-1][0].y >= TOP and way.points[-1][0].y < TOP + Wildlife.RUN_STRIDE, "it ends where the river begins")
	var a = life._add("animals:spawning_atlantic", Vector3(MIDDLE, 7.0, way.points[-1][0].y + 2.0) * WorldData.CELL)
	_check(life._aim(a) and a.course.y < -0.9, "one short of its last point goes on up the river")
	a.pos.z = (way.points[-1][0].y - Wildlife.RUN_STRIDE) * WorldData.CELL
	_check(not life._aim(a), "one past it has come to the top, whatever water there is")


## Where the river's water stands by one (a wide bend, a lake) the way up is told by its current farther off, by its higher
## water, or by where the sea is; and one past where it begins is told of it too.
func _test_still(w: WorldData) -> void:
	for case: Array in [["a current farther along", Vector2i(60, 120), true], ["the water's level", Vector2i(0, 400), false], ["the sea", Vector2i(0, 400), true]]:
		var life := _life(w, Vector2(MIDDLE + 12, 90))
		life.currents.stands = case[1]
		life.currents.flat = case[2]
		for i in 80:
			life._find_ways()
		var way = life._ways.values()[0]
		_check(way.points.size() > 8 and way.ends.is_empty() and way.points.all(func(q: Array) -> bool: return q[1] == Vector2(0.0, -1.0)),
			"where it stands the way up is told by %s: %d points" % [case[0], way.points.size()])
	var life := _life(w, Vector2(MIDDLE + 12, TOP - 20))
	for i in 80:
		life._find_ways()
	var way = life._ways.values()[0]
	_check(way.points.size() > 4 and way.asks.is_empty(), "one past where it begins is told of it: %d points" % way.points.size())
	var kept: int = way.points.size()
	life.people[0].position.z -= 15.0 * WorldData.CELL
	life._find_ways()
	_check(way.points.size() > kept - 3 and way.asks.is_empty(), "and still a little farther off: %d points" % way.points.size())
	life = _life(w, Vector2(MIDDLE + 12, TOP - 200))
	for i in 80:
		life._find_ways()
	way = life._ways.values()[0]
	_check(way.points.is_empty() and way.asks.is_empty(), "with none near, none")


## The middle of a river of the real land: where its noise is zero, told also where the noise is too flat for a current.
func _test_middle() -> void:
	var gen := WorldGen.new(20261018, 48, {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1, "climate": 1,
		"cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1,
		"drylands": 1, "springs": 1})
	var currents := Currents.new(gen)
	var at: Vector2 = currents.middle(Vector2(2800, -6119)).at
	var same := true
	for i in 12:
		var here := currents.middle(at)
		if here.is_empty():
			same = false
			break
		var lay: Dictionary = gen.lay_out(floori(here.at.x), floori(here.at.y), 1, 1)
		same = same and absf(lay.side[0]) < 1.5 and here.water >= lay.water[0] and (here.at as Vector2).distance_to(at) < 8.0
		at = here.at + here.tangent * 8.0
	_check(same, "a river's middle is where the layout has it")
	var bend := Vector2(-4720, -3593)
	var here := currents.middle(bend)
	var flat: Dictionary = gen.lay_out(floori(here.at.x), floori(here.at.y), 1, 1)
	_check(absf(flat.side[0]) >= 1e5 and not here.is_empty() and here.water >= 0 and (here.at as Vector2).distance_to(bend) < 20.0,
		"and in a wide bend, where no current is told: %s" % here)
	_check(currents.rises(here.at, here.tangent).is_equal_approx(here.tangent) or currents.rises(here.at, here.tangent).is_equal_approx(-here.tangent),
		"the way up there is one along it")


## The test world has no rivers of its own, but its generator is asked for them as any other: the way up is told without an
## error, and the salmon's phenomenon passes there.
func _test_test_ground() -> void:
	var gen := TestGround.new()
	var currents := Currents.new(gen)
	_check(currents.rises(Vector2(10.5, 10.5), Vector2(0.0, 1.0)) == Vector2(0.0, -1.0), "the way up is told in the test world")
	_check(currents._mouth_at(10, 10) == 1000.0, "the sea is far from all of it: %s" % currents._mouth_at(10, 10))
	var life := _life(WorldData.new(16, SIZE), Vector2(MIDDLE, 90))
	life.currents = currents
	for i in 200:
		life._find_ways()
	_check(life._ways.values()[0].asks.is_empty(), "the search for a river there comes to its end")


## Shoals come and go up the river.
func _test_run(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 130))
	var record := Phenomena.get_record(RUN)
	var seen_near := []
	life.born.connect(func(a) -> void: if life._on_screen(a.pos, 0.0): seen_near.append(a.id))
	_run_for(life, 6.0)
	var fish := _fish(life)
	_check(not fish.is_empty() and fish.size() <= record.run_most, "a shoal came: %d" % fish.size())
	_check(fish.all(func(a) -> bool: return a.kind in ["animals:spawning_atlantic", "animals:roe_atlantic"]),
		"they are the kinds of the run that go up the taiga's rivers: %s" % [fish.map(func(a) -> String: return a.kind)])
	_check(seen_near.is_empty(), "none came on anyone's screen: %s" % [seen_near])
	var most := 0
	var leapt := 0
	var over := 0
	var dry := 0
	var back := 0
	var under := {}
	var top := 0
	var down := 0
	for step in 180:
		_run_for(life, 0.5)
		fish = _fish(life)
		most = maxi(most, fish.size())
		for a in fish:
			var row := floori(a.pos.z / WorldData.CELL)
			var col := floori(a.pos.x / WorldData.CELL)
			leapt += 1 if a.hop > 0.0 else 0
			back += 1 if a.hop > 0.0 and a.leap_back else 0
			if a.under and row >= FALL and row < FALL + 4:
				under[a.id] = true
			over += 1 if row < FALL and under.has(a.id) else 0
			dry += 0 if absi(col - MIDDLE) < HALF and row >= TOP else 1
			top += 1 if a.at_top else 0
			down += 1 if a.down else 0
	_check(most > record.run_most / 2 and most <= record.run_most, "as many as the record says and no more: %d" % most)
	_check(leapt > 0 and back > 0 and not under.is_empty(), "they gather under the fall and leap, some falling back: %d, %d, %d" % [leapt, back, under.size()])
	_check(over > 0, "some got over it: %d" % over)
	_check(dry == 0, "none left the water: %d" % dry)
	# The phenomenon over, those no one sees are gone, the others once one goes away.
	life.clock.calendar.pin = ""
	life.clock.calendar.step(life.clock, 1)
	_run_for(life, 2.5)
	fish = _fish(life)
	_check(fish.all(func(a) -> bool: return a.near or life._on_screen(a.pos, Wildlife.RUN_MARGIN + 1.0)), "the run over, those out of sight are gone: %d left" % fish.size())
	life.people[0].position.z = 400.0
	_run_for(life, 3.0)
	_check(_fish(life).is_empty(), "and the last of them once no one is by")
	# By where the river begins they stay a while, then go down it.
	life = _life(w, Vector2(MIDDLE + 12, 40))
	top = 0
	down = 0
	for step in 300:
		_run_for(life, 0.5)
		for a in _fish(life):
			top += 1 if a.at_top else 0
			down += 1 if a.down else 0
	_check(top > 0 and down > 0, "where the river begins they stay a while and go down again: %d, %d" % [top, down])


## Each land has salmon of its own: the sockeye in the mountains, the Atlantic one in the taiga, the pink one in the tundra,
## the bogs and the birch groves; by a land no run comes to those of the nearest of the river's lands go; up a river through
## none of them nobody does.
func _test_lands() -> void:
	var of := func(biome: String) -> int: return Biomes.index("biomes:" + biome)
	var w := _valley(func(z: int) -> int: return of.call("alpine_meadow" if z < 60 else "taiga" if z < 96 else "meadow" if z < 210 else "tundra"))
	var life := _life(w, Vector2(MIDDLE + 12, 90))
	for i in 80:
		life._find_ways()
	var record := Phenomena.get_record(RUN)
	var way = life._ways.values()[0]
	var by := {}
	for q: Array in way.points:
		by[int(q[0].y)] = life._runs_by(record, way, q).map(func(kind: String) -> String: return kind.get_slice("_", 1))
	var at := func(z: int) -> Array:
		var rows := by.keys()
		rows.sort_custom(func(a: int, b: int) -> bool: return absi(a - z) < absi(b - z))
		return by[rows[0]]
	_check(at.call(40) == ["sockeye", "sockeye"] and at.call(100) == ["atlantic", "atlantic"], "each land has its own salmon: %s" % by)
	_check(life._runs_there(record, [Vector2(MIDDLE, 200), Vector2(0.0, -1.0), {}]).all(func(kind: String) -> bool: return kind.ends_with("_pink")),
		"the pink ones go up the tundra's rivers")
	for land: String in ["birch_grove", "peat_bog"]:
		_check(Wildlife._kinds_of(record, of.call(land)).all(func(kind: String) -> bool: return kind.ends_with("_pink")),
			"and those of the %s" % land)
	_check(life._runs_there(record, [Vector2(MIDDLE, 150), Vector2(0.0, -1.0), {}]).is_empty() and at.call(150) == ["atlantic", "atlantic"],
		"by a land of none of them those of the nearest that has some: %s" % [at.call(150)])
	life = _life(_valley(func(_z: int) -> int: return of.call("meadow")), Vector2(MIDDLE + 12, 130))
	_run_for(life, 6.0)
	_check(_fish(life).is_empty(), "no salmon goes up a river through none of their lands")


## A leap: over a fall it is clear of the higher water where it passes its edge and ends in that; none out of the river.
func _test_leap(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 70))
	var kind := "animals:spawning_atlantic"
	var foot := Vector3(MIDDLE + 0.5, _level(FALL) + 1.0 - Wildlife.DIP, FALL + 0.6) * WorldData.CELL
	var upper := (_level(FALL - 1) + 1.0) * WorldData.CELL
	var a = _leaper(life, kind, foot, true)
	while a.hop > 0.0:
		life._vault(a, AiRules.SPECIES[kind], 0.02)
	_check(a.pos.z > FALL * WorldData.CELL and a.leap_rest >= Wildlife.LEAP_AGAIN.x and a.lift == 0.0, "one that falls back is in the pool again and rests: %.1f s" % a.leap_rest)
	a = _leaper(life, kind, foot, false)
	var lowest := INF
	while a.hop > 0.0:
		life._vault(a, AiRules.SPECIES[kind], 0.02)
		if a.hop > 0.0 and a.pos.z < FALL * WorldData.CELL:
			lowest = a.pos.y + a.lift - upper
			break
	_check(lowest > 0.0, "a leap over a fall is over its water at the edge: %.2f" % lowest)
	while a.hop > 0.0:
		life._vault(a, AiRules.SPECIES[kind], 0.02)
	_check(a.pos.z < FALL * WorldData.CELL and absf(a.pos.y - upper) < WorldData.CELL and a.lift == 0.0, "it ends in the water over the fall")
	var b = life._add(kind, Vector3(MIDDLE + HALF - 0.6, _level(90) + 1.0 - Wildlife.DIP, 90.5) * WorldData.CELL)
	b.pace = Wildlife.RUN_PACE
	life._spring(b, Vector2(1.0, 0.0), 0.0)
	_check(b.hop == 0.0, "none leaps onto the bank")
	life._spring(b, Vector2(-1.0, 0.0), 0.0)
	_check(b.hop > 0.0, "it leaps away from it")


## A fish of kind `kind` at `foot` of the fall just leapt up it, to fall `back` or to get over it.
func _leaper(life: Wildlife, kind: String, foot: Vector3, back: bool) -> Wildlife.Animal:
	for i in 60:
		var a := life._add(kind, foot)
		a.pace = Wildlife.RUN_PACE
		life._spring(a, Vector2(0.0, -1.0), 1.5)
		if a.leap_back == back:
			return a
		life._remove(a)
	return null


## Fish of a run caught take nothing from the numbers of the district's own.
func _test_caught(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 130))
	_run_for(life, 6.0)
	var fish := _fish(life)
	var d := Wildlife.district_of(fish[0].pos)
	var before := life.numbers("animals:salmon", d)
	for a in fish:
		life.take(a)
	_check(life.numbers("animals:salmon", d) == before and life.numbers(fish[0].kind, d) == 1.0, "a run caught leaves the river's own fish as many")
	_check(_fish(life).is_empty(), "those caught are gone from the water")


## Some of the shoals keep to the shallows by the banks, the others to the middle; a leister takes one there, the others
## only in a leap.
func _test_banks(w: WorldData) -> void:
	var life: Wildlife
	# How often one that keeps to the banks was looked at, and was in the shallows; the others, and over deep water.
	var by_bank := 0
	var shallow := 0
	var middle := 0
	var deep := 0
	# Several draws: in one alone most of the few fish may happen to be those by the banks (a new kind of beast moves the draw).
	for draw in 4:
		life = _life(w, Vector2(MIDDLE + 12, 130))
		life.rng.seed = 5 + draw
		for step in 120:
			_run_for(life, 0.5)
			for a in _fish(life):
				var cells := Fishing.cells_deep(w, floori(a.pos.x / WorldData.CELL), floori(a.pos.z / WorldData.CELL))
				if step > 30 and a.bank != 0:
					by_bank += 1
					shallow += 1 if cells <= Fishing.LEISTER_DEEP else 0
				elif step > 30:
					middle += 1
					deep += 1 if cells > Fishing.LEISTER_DEEP else 0
	_check(by_bank > 0 and shallow > by_bank * 0.6 and middle > by_bank and deep > middle * 0.3,
		"some keep to the shallows, most do not: %d of %d there, %d of %d over the deep" % [shallow, by_bank, deep, middle])
	life.animals.clear()
	var level := _level(90)
	var feet := (level + 1.0) * WorldData.CELL
	var near := life._add("animals:spawning_atlantic", Vector3(MIDDLE + HALF - 1.5, level + 1.0 - Wildlife.DIP, 90.5) * WorldData.CELL)
	var far := life._add("animals:roe_atlantic", Vector3(MIDDLE + 0.5, level + 1.0 - Wildlife.DIP, 90.5) * WorldData.CELL)
	_check(Fishing.leister_takes(near, w, feet) and not Fishing.leister_takes(far, w, feet), "a leister takes one in the shallows, none over deep water")
	far.lift = 0.5
	_check(Fishing.leister_takes(far, w, feet), "in its leap it takes one over deep water too")


## One of the run comes to a float oftener than a fish of the river, and at any hour.
func _test_line(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 130))
	var run_fish := life._add("animals:roe_atlantic", Vector3(MIDDLE, 4.0, 130) * WorldData.CELL)
	var own := life._add("animals:pike", Vector3(MIDDLE, 4.0, 130) * WorldData.CELL)
	_check(Fishing.eagerness([own]) == 1.0 and Fishing.eagerness([own, run_fish]) > 1.5, "one of the run comes the oftener to a float")
	life.clock.time_of_day = 0.0
	_check(Fishing.hours_chance(run_fish, life.clock) == 1.0 and Fishing.hours_chance(own, life.clock) < 1.0, "it bites at midnight too")
	var spec: Dictionary = AiRules.SPECIES["animals:roe_atlantic"]
	_check(Fishing.bites_now(spec, life.clock), "the book says it bites now")
	life.clock.calendar.pin = ""
	life.clock.calendar.step(life.clock, 1)
	_check(not Fishing.bites_now(spec, life.clock), "and that it does not once the run is over")


## The kinds of a run are caught by a fish trap far from everyone, in the river it goes up and while it does.
func _test_far_trap(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 130))
	var spot := Vector3i(MIDDLE + 6, 4, 130)
	var kinds := life.run_kinds(spot)
	_check(kinds.size() == 2 and kinds.has("animals:spawning_atlantic") and kinds["animals:roe_atlantic"] == 13.0, "a trap in the river takes the run: %s" % kinds)
	_check(life.run_kinds(Vector3i(MIDDLE + 40, 4, 130)).is_empty(), "one far from the river does not")
	var river: River = life.currents
	var asked := river.asked
	life.run_kinds(spot)
	_check(river.asked == asked, "the river by it is looked for once")
	life.clock.calendar.pin = ""
	life.clock.calendar.step(life.clock, 1)
	_check(life.run_kinds(spot).is_empty(), "the run over, it takes none of them")


## The run is met by seeing a fish of it, not by standing in the woods it goes through; its article opens then.
func _test_met(w: WorldData) -> void:
	var life := _life(w, Vector2(MIDDLE + 12, 130))
	var who: Who = life.people[0]
	var knows := Knowledge.new()
	var notice := Notice.new()
	notice._animals(who, knows, life)
	Notice._phenomena(who, knows, w, life.clock)
	_check(not knows.events.has(RUN), "with none of its fish in sight the run is not met")
	life._add("animals:roe_atlantic", Vector3(MIDDLE + 4, 4.0, 130) * WorldData.CELL)
	life.look_from([[who.position, Vector2.RIGHT, Vector2(5.0, 6.0)]])
	notice._animals(who, knows, life)
	Notice._phenomena(who, knows, w, life.clock)
	var articles := Content.records("guide").filter(func(r: Dictionary) -> bool: return RUN in r.get("phenomena", []))
	_check(knows.events.has(RUN) and articles.size() == 1 and knows.reads(articles[0]), "a fish of it seen, it is met and its article opens")
