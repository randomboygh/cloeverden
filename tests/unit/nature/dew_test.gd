extends "res://tests/unit/test_case.gd"
## The dew of a clear morning (Dew, decision 323): when it lies, where the spiders' webs hang, that one walking through a web
## tears it till the next dewy morning, that a hand takes it for a fibre once, and that dew wets bare feet alone, a quarter
## at most.

const Dew := preload("res://src/shared/game/nature/dew.gd")
const DewView := preload("res://src/client/view/effects/dew.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const CELL := WorldData.CELL


func run() -> void:
	_test_when()
	_test_where()
	_test_torn()
	_test_parts()
	_test_taken()
	_test_wet_feet()


func _dawn() -> Clock:
	var clock := Clock.new()
	clock.season = 1
	clock.clouds = 0.0
	clock.storm_wind = 0.0
	clock.air_pin = Warmth.DAY_SWING + 12.0
	clock.time_of_day = clock.time_at_sun(0.28)
	return clock


func _meadow() -> WorldData:
	var w := _flat(48)
	for z in 48:
		for x in 48:
			w.set_cell(x, 1, z, Mat.GRASS)
	return w


## A web in `w`: a pair of bushes that has one, moved along until the chance of their cells gives it.
func _with_web(w: WorldData) -> Array:
	for x in range(6, 40):
		var a := Vector3i(x, 2, 20)
		var b := Vector3i(x + 3, 2, 20)
		w.add_bush(a, Bushes.first(false))
		w.add_bush(b, Bushes.first(false))
		for z in 3:
			for kx in 3:
				var webs := Dew.webs_of(w, Vector2i(kx, z))
				if not webs.is_empty():
					return webs[0]
		w.remove_bush(a)
		w.remove_bush(b)
	return []


func _test_when() -> void:
	var clock := _dawn()
	var at := func(sun: float, coldest: float) -> float:
		clock.time_of_day = clock.time_at_sun(sun)
		return Dew.lies(clock, coldest - Warmth.daily(clock) + Warmth.DAY_SWING)
	_check(at.call(0.28, 8.0) > 0.99, "all the dew at sunrise after a clear mild night")
	var mid: float = at.call(0.38, 8.0)
	_check(mid > 0.1 and mid < 0.9, "half dried by mid-morning (%.2f)" % mid)
	_check(at.call(0.5, 8.0) == 0.0, "none at noon")
	_check(at.call(0.28, -4.0) == 0.0, "none after a frosty night: hoarfrost then")
	for off: Array in [["clouds", 0.9], ["rain", 0.5], ["storm_wind", 2.0], ["snow", 0.5]]:
		var was: float = clock.get(off[0])
		clock.set(off[0], off[1])
		_check(at.call(0.28, 8.0) == 0.0, "none with %s" % off[0])
		clock.set(off[0], was)
	clock.season = Clock.WINTER
	_check(at.call(0.28, 8.0) == 0.0, "none in winter")


func _test_where() -> void:
	var w := _meadow()
	var web := _with_web(w)
	_check(not web.is_empty(), "a web hangs between two bushes near one another")
	if web.is_empty():
		return
	_check(Dew.webs_of(w, WorldData.chunk_key(web[0].x, web[0].z)) == [web], "the same one each time it is asked")
	# A block on the way between them.
	w.set_cell(web[0].x + 1, 2, web[0].z, Mat.STONE)
	w.set_cell(web[0].x + 2, 2, web[0].z, Mat.STONE)
	_check(Dew.webs_of(w, WorldData.chunk_key(web[0].x, web[0].z)).is_empty(), "none through a wall")
	var alone := _meadow()
	alone.add_bush(Vector3i(20, 2, 20), Bushes.first(false))
	alone.add_bush(Vector3i(30, 2, 20), Bushes.first(false))
	_check(Dew.webs_of(alone, Vector2i(1, 1)).is_empty(), "none between bushes far apart")


func _test_torn() -> void:
	var w := _meadow()
	var web := _with_web(w)
	var clock := _dawn()
	var actions := WorldActions.new(w, clock, Rules.new())
	var told := []
	actions.looks_changed.connect(func(key: Vector2i) -> void: told.append(key))
	var who := Survivor.new()
	var mid := Dew.middle(web)
	var walk := func(dx: float) -> void:
		for k in 9:
			who.at = Vector3(mid.x + dx, 2.0 * CELL, mid.z - 1.0 + k * 0.25)
			actions.brush_webs(who)
	walk.call(3.0)
	_check(not Dew.torn(w, clock, web[0]) and told.is_empty(), "walking past a web leaves it")
	clock.time_of_day = 0.5
	walk.call(0.0)
	_check(w.web_torn.is_empty(), "at noon there is none to tear")
	clock.time_of_day = clock.time_at_sun(0.28)
	who.webs_from = Vector3.INF
	walk.call(0.0)
	_check(Dew.torn(w, clock, web[0]) and told.size() == 1, "walking through tears it, told once")
	var packed: Dictionary = w.pack_chunk(WorldData.chunk_key(web[0].x, web[0].z))
	_check(packed.bushes.web_torn == [[web[0], Dew.morning(clock)]], "kept with its chunk, so the clients and the save have it")
	clock.day += 1
	_check(not Dew.torn(w, clock, web[0]), "whole again the next morning")
	_check(Dew.crossed(w, mid - Vector3(0, 0, 9), mid + Vector3(0, 0, 9)).is_empty(), "a leap from place to place tears nothing")


## A web torn before the eyes parts over some frames and then is gone; one found torn already is not drawn at all.
func _test_parts() -> void:
	var w := _meadow()
	var web := _with_web(w)
	var glints := CPUParticles3D.new()
	var view := DewView.new(glints)
	view.world = w
	view.clock = _dawn()
	view._ready()
	view.update(0.05, 1.0, 0.0, web[1], true)
	var hung := view.webs.size()
	w.web_torn[web[0]] = Dew.morning(view.clock)
	view.update(DewView.TEAR_LOOK * 2.0, 1.0, 0.0, web[1], true)
	_check(view.webs.size() == hung - 1 and view.parting.size() == 1, "a web torn before the eyes parts")
	for i in 30:
		view.update(0.05, 1.0, 0.0, web[1], true)
	_check(view.parting.is_empty(), "and is gone in a while")
	view.update(0.05, 0.0, 0.0, web[1], true)
	view.update(0.05, 1.0, 0.0, web[1], true)
	_check(view.webs.size() == hung - 1 and view.parting.is_empty(), "one found torn is not drawn")
	view.free()
	glints.free()


func _test_taken() -> void:
	var w := _meadow()
	var web := _with_web(w)
	var clock := _dawn()
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	who.position = Vector3(web[1].x, 2.0 * CELL, web[1].z + 1.0)
	var fibre: String = Mat.RECORDS[Mat.GRASS].mow_gives.keys()[0]
	for junk: Variant in ["x", 3, null, Vector3i(1, 2, 3), Vector2i.ZERO, {}]:
		_check(not actions.gather(who, {"web": junk}), "no web told by %s" % [junk])
	var near := who.position
	who.position += Vector3(0.0, 0.0, 9.0)
	_check(not actions.gather(who, {"web": web[0]}), "not out of the hand's reach")
	who.position = near
	clock.time_of_day = 0.5
	_check(not actions.gather(who, {"web": web[0]}), "not at noon, when none shows")
	clock.time_of_day = clock.time_at_sun(0.28)
	_check(actions.gather(who, {"web": web[0]}) and who.inventory.count(fibre) == 1, "a hand takes a web: a fibre")
	_check(not actions.gather(who, {"web": web[0]}) and who.inventory.count(fibre) == 1, "and only once a morning")


func _test_wet_feet() -> void:
	var w := _meadow()
	var boots := ""
	for id: String in Items.IDS:
		if Items.BY_ID[id].wear_on == "feet":
			boots = id
	var walked := func(gear: String, sun: float) -> float:
		var ch := Survivor.new()
		ch.body = Body.new()
		ch.world = w
		ch.clock = _dawn()
		ch.clock.time_of_day = ch.clock.time_at_sun(sun)
		if gear != "":
			ch.inventory.gear.feet = gear
		for k in 200:
			ch._warm(Vector3(20.0 + (k % 2) * 0.5, 2.0, 20.0) * CELL, 0.0)
		return ch.vitals.wet
	var wet: float = walked.call("", 0.28)
	_check(is_equal_approx(wet, Dew.WETS), "bare feet get a quarter wet in the dew, no more (%.2f)" % wet)
	_check(walked.call(boots, 0.28) == 0.0, "%s keep them dry" % boots)
	_check(walked.call("", 0.5) == 0.0, "none at noon")
