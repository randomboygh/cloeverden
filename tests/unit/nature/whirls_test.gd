extends "res://tests/unit/test_case.gd"
## The whirls of wind (Whirls): the same for all from the clock alone, only where and when they belong, how they come, go
## and carry a body.

const Whirls := preload("res://src/shared/game/nature/whirls.gd")

const HOME := Vector3(24.0, 1.0, 24.0)


func run() -> void:
	_test_when()
	_test_same_for_all()
	_test_life()
	_test_push()


func _clock() -> Clock:
	var clock := Clock.new()
	clock.season = 1
	clock.season_clock = clock.season_days * 0.5
	clock.time_speed = 0.1
	clock.time_of_day = 0.5
	clock.set_weather(Clock.CLEAR)
	clock.settle_weather()
	return clock


func _plain(biome: String) -> WorldData:
	var w := WorldData.new(16)
	var b: int = Biomes.IDS.find(biome)
	for cz in range(-6, 12):
		for cx in range(-6, 12):
			var c = w.add_chunk(Vector2i(cx, cz))
			c.biome.fill(b)
	for z in range(-96, 192):
		for x in range(-96, 192):
			w.set_cell(x, 0, z, Mat.DIRT)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.chunk_at(x, z).natural[(1 << WorldData.LAYER_SHIFT) | WorldData.col_of(x, z)] = WorldData.WILD
	return w


## The clock is set to `age` seconds into whirl `c`.
func _at_age(clock: Clock, c: Array, age: float) -> void:
	var t: float = (c[1] + age) / (Clock.DAY_LENGTH / clock.time_speed)
	clock.day = floori(t)
	clock.time_of_day = fposmod(t, 1.0)


## A whirl whose whole life goes by near HOME at noon in the land `w`: [candidate], or [].
func _find(clock: Clock, w: WorldData) -> Array:
	for day in range(1, 400):
		clock.day = day
		clock.time_of_day = 0.5
		for c: Array in Whirls.candidates(clock, HOME, 4.0):
			_at_age(clock, c, Whirls.LIFE * 0.5)
			var s := Whirls.state(c, w, clock)
			if not s.is_empty() and s.power > 0.99:
				return c
			clock.day = day
			clock.time_of_day = 0.5
	return []


func _test_when() -> void:
	var clock := _clock()
	var desert: int = Biomes.IDS.find("biomes:desert")
	var steppe: int = Biomes.IDS.find("biomes:steppe")
	var maple: int = Biomes.IDS.find("biomes:maple_wood")
	_check(Biomes.whirl(desert) == "dust" and Biomes.whirl(maple) == "leaves", "a desert's whirls are of dust, a maple wood's of leaves")
	_check(Whirls.weather(clock, steppe, false) > 0.99, "a clear summer noon lets dust devils be")
	_check(Whirls.weather(clock, maple, true) == 0.0, "no leaves whirl in summer")
	clock.time_of_day = 0.02
	_check(Whirls.weather(clock, steppe, false) == 0.0, "none at night")
	clock.time_of_day = 0.5
	clock.set_weather(Clock.RAIN)
	clock.settle_weather()
	_check(Whirls.weather(clock, steppe, false) == 0.0, "none in the rain")
	clock = _clock()
	clock.storm_wind = 2.0
	_check(Whirls.weather(clock, steppe, false) == 0.0, "none in a storm's wind")
	clock = _clock()
	clock.season = Clock.AUTUMN
	_check(Whirls.weather(clock, maple, true) > 0.99, "leaves whirl on a dry autumn day")
	_check(Whirls.chance(clock, desert, false) > 0.0 and Whirls.chance(clock, steppe, false) == 0.0, "in autumn dust whirls only in the hot lands")
	clock.season = Clock.WINTER
	_check(Whirls.candidates(clock, HOME, 40.0).is_empty(), "none in winter")
	clock = _clock()
	clock.time_speed = 0.0
	_check(Whirls.candidates(clock, HOME, 40.0).is_empty(), "none while the world's time stands still")


func _test_same_for_all() -> void:
	var w := _plain("biomes:desert")
	var clock := _clock()
	var c := _find(clock, w)
	_check(not c.is_empty(), "a whirl comes by in a summer's time")
	if c.is_empty():
		return
	var other := _clock()
	other.from_snapshot(clock.snapshot())
	_check(str(Whirls.candidates(other, HOME, 4.0)) == str(Whirls.candidates(clock, HOME, 4.0))
		and str(Whirls.state(c, w, other)) == str(Whirls.state(c, w, clock)), "a client's copy of the clock finds the same whirl in the same place")
	# Over the edge of what is known, on water or a floor laid by hand there is none.
	_check(not Whirls.open_ground(w, 4000, 4000), "none where no land is known")
	w.set_cell(5, 2, 5, Mat.DIRT)
	w.chunk_at(5, 5).natural[(2 << WorldData.LAYER_SHIFT) | WorldData.col_of(5, 5)] = 0
	_check(Whirls.open_ground(w, 6, 6) and not Whirls.open_ground(w, 5, 5), "open ground is the land's own, not what is built")


func _test_life() -> void:
	var w := _plain("biomes:desert")
	var clock := _clock()
	var c := _find(clock, w)
	if c.is_empty():
		return
	var before := {}
	var most_step := 0.0
	var most_rise := 0.0
	for i in 601:
		_at_age(clock, c, i * Whirls.LIFE / 600.0)
		var s := Whirls.state(c, w, clock)
		if s.is_empty():
			continue
		if not before.is_empty():
			most_step = maxf(most_step, s.at.distance_to(before.at))
			most_rise = maxf(most_rise, maxf(absf(s.grown - before.grown), absf(s.gone - before.gone)))
		before = s
	_check(most_step < 0.4, "it walks without a jump (%.2f in a tenth of a second)" % most_step)
	_check(most_rise < 0.03, "it comes up and dies away smoothly (%.3f in a tenth of a second)" % most_rise)
	_at_age(clock, c, 0.01)
	_check(Whirls.state(c, w, clock).get("grown", 0.0) < 0.01, "it begins from nothing")
	_at_age(clock, c, Whirls.LIFE - 0.01)
	_check(Whirls.state(c, w, clock).get("gone", 1.0) > 0.99, "it ends in nothing")


func _test_push() -> void:
	var w := _plain("biomes:desert")
	var clock := _clock()
	var c := _find(clock, w)
	if c.is_empty():
		return
	var s := Whirls.state(c, w, clock)
	var body := Body.new()
	body.world = w
	body.clock = clock
	var start := Vector3(s.at.x + 0.6, 1.0, s.at.y)
	var at := start
	for i in 60:
		_at_age(clock, c, Whirls.LIFE * 0.5 + i / 60.0)
		at = body.step(at, 1.0 / 60.0, false)
	var gone := Vector2(at.x - start.x, at.z - start.z).length()
	_check(gone > 0.3 and gone < 2.5, "one caught in a whirl is carried off the way (%.2f units a second)" % gone)
	_check(absf(at.y - start.y) < 0.01, "with the feet on the ground")
	_at_age(clock, c, Whirls.LIFE * 0.5)
	var near := [c]
	_check(Whirls.push(near, w, clock, Vector3(s.at.x + s.wide * 1.1, 1.0, s.at.y)) == Vector2.ZERO, "one beside its dust is not")
	# A drop ahead: it carries nobody over.
	var hole := Body.new()
	hole.world = w
	hole.clock = clock
	hole._whirls = near
	hole._whirls_left = 10.0
	var p := Vector3(s.at.x + 0.6, 1.0, s.at.y) / WorldData.CELL
	_check(hole.whirl_drift(p, 0.0) != Vector2.ZERO, "it carries a body on level ground")
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if Vector2i(dx, dz) != Vector2i.ZERO:
				w.set_cell(floori(p.x) + dx, 1, floori(p.z) + dz, Mat.AIR)
				w.set_cell(floori(p.x) + dx, 0, floori(p.z) + dz, Mat.AIR)
	_check(hole.whirl_drift(p, 0.0) == Vector2.ZERO, "and over no drop")
