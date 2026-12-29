extends "res://tests/unit/beasts/wildlife_homes_test.gd"
## The beasts of the caves (WildlifeCaves, backlog 2ав line 13): they come and walk in the halls and know nothing of the land over them;
## the bats sleep under the vault, fly out at night by a way through the air and are back by dawn, and circle over whoever
## woke them; the mole looks out of the earth and leaves finds in its heap; the spider goes for who is in its web, which slows
## and may be cut or burnt; the centipede hunts those with no light; a salamander's skin is poison.

const BAT := "animals:bat"
const MOLE := "animals:mole"
const SPIDER := "animals:cave_spider"
const CENTIPEDE := "animals:centipede"
const SALAMANDER := "animals:salamander"
const CRAYFISH := "animals:crayfish"
const FISH := "animals:cave_fish"
const WEB := "animals:spider_web"
## The feet on the hall's floor, the first cell of its roof, the cells of its pool and of the shaft that leads out of it.
const FLOOR := 4
const ROOF := 12
const POOL := Rect2i(20, 20, 14, 14)
const SHAFT := Rect2i(60, 44, 6, 6)
const NOON := 0.5
const NIGHT := 0.02


## One in the hall, with `lights` in the hands or none.
class Caver extends Walker:
	var lights := []
	var ills := []
	var pace := 0.0

	func lights_held() -> Array:
		return lights

	func fall_ill(id: String) -> void:
		ills.append(id)


func run() -> void:
	_test_halls()
	_test_apart()
	_test_bats()
	_test_roused()
	_test_mole()
	_test_spider()
	_test_web()
	_test_centipede()
	_test_salamander()
	_test_water()


## A hall under the whole meadow, a pool in it and a shaft out of it; the sun at `sun`.
func _hall(sun := NOON, season := 1) -> Wildlife:
	var life := _life(season, sun)
	var w: WorldData = life.world
	for z in WorldData.CHUNK * 6:
		for x in WorldData.CHUNK * 6:
			w.set_cell(x, 5, z, Mat.AIR)
			var pool := POOL.has_point(Vector2i(x, z))
			for y in range(1, FLOOR):
				w.set_cell(x, y, z, Mat.WATER if pool and y > 1 else Mat.STONE)
				w.set_natural(x, y, z, true)
			if SHAFT.has_point(Vector2i(x, z)):
				continue
			for y in [ROOF, ROOF + 1]:
				w.set_cell(x, y, z, Mat.STONE if y == ROOF else Mat.GRASS)
				w.set_natural(x, y, z, true)
	life.placed.read_footprints()
	return life


func _caver(x: float, z: float, lights := []) -> Caver:
	var who := Caver.new()
	who.position = Vector3(x, FLOOR, z) * CELL
	who.lights = lights
	return who


## Beast `kind` in the hall at column x, z.
func _under(life: Wildlife, kind: String, x: float, z: float, y := FLOOR) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x, y, z) * CELL)
	a.thirst = 0.0
	a.hunger = 0.0
	return a


func _den(life: Wildlife, a: Wildlife.Animal, x: int, z: int) -> Dictionary:
	var e := life.lay_home(AiRules.SPECIES[a.kind].den, Vector3i(x, FLOOR, z))
	a.den = e.cell
	return e


func _test_halls() -> void:
	var life := _hall()
	for kind: String in [BAT, MOLE, SPIDER, CENTIPEDE, SALAMANDER, CRAYFISH, FISH]:
		_check(AiRules.CAVERS.has(kind), "%s is of the caves" % kind)
		var a := life._spawn(kind, Rect2i(10, 10, 40, 40), 0.0)
		life._hall_y = INF
		_check(a != null and a.pos.y < ROOF * CELL, "%s comes in a hall (%s)" % [kind, a.pos / CELL if a != null else "none"])
		if a != null and AiRules.SPECIES[kind].swims:
			_check(POOL.has_point(Vector2i(floori(a.pos.x / CELL), floori(a.pos.z / CELL))), "%s in its water" % kind)
	_check(not AiRules.CAVERS.has(DEER), "a deer is not")
	var far := _hall()
	var one := _under(far, SALAMANDER, 48, 48)
	far.people = [_caver(58, 48)]
	var level := [true]
	var went := [0.0]
	_run(far, 40.0, func() -> bool:
		level[0] = level[0] and absf(one.pos.y - FLOOR * CELL) < 0.3
		went[0] = maxf(went[0], one.pos.distance_to(Vector3(48, FLOOR, 48) * CELL))
		return false)
	_check(level[0] and went[0] > 1.0, "a salamander walks on the floor of the hall (%.1f, %.1f)" % [went[0], one.pos.y])
	_check(far.people.size() == 1 and is_inf(far._hall_y), "after a step the questions are of the land again")


## One on the land over the hall is nobody to those in it, and the other way round.
func _test_apart() -> void:
	var life := _hall()
	var one := _under(life, CENTIPEDE, 48, 48)
	one.hunger = 1.0
	var over := _caver(50, 48)
	over.position.y = (ROOF + 2) * CELL
	life.people = [over]
	_run(life, 6.0)
	_check(one.foe == null and one.state != "flee", "a centipede minds nobody over its hall (%s)" % one.state)
	_check(life._sees(CENTIPEDE)[DEER] == Wildlife.NOBODY and life._sees(WOLF)[CENTIPEDE] == Wildlife.NOBODY, "the beasts of the land and of the caves are nothing to each other")


func _flock(life: Wildlife, x: float, z: float) -> Array:
	var out := []
	for i in 3:
		var a := _under(life, BAT, x + i, z)
		if i > 0:
			a.lead = out[0]
		out.append(a)
	return out


func _test_bats() -> void:
	var life := _hall()
	var flock := _flock(life, 48.5, 47.5)
	var one: Wildlife.Animal = flock[0]
	var vault := ROOF * CELL - Wildlife.HANG_LOW
	_check(one.perched and absf(one.pos.y - vault) < 0.01, "a bat hangs under the vault (%.1f of %.1f)" % [one.pos.y, vault])
	life.people = [_caver(56, 47)]
	_run(life, 10.0)
	_check(flock.all(func(a) -> bool: return a.state == "rest" and a.pos == a.roost), "all of them sleep by day")
	life.clock.time_of_day = life.clock.time_at_sun(NIGHT)
	var out := _run(life, 40.0, func() -> bool: return flock.all(func(a) -> bool: return a.pos.y > (ROOF + 1) * CELL))
	_check(out, "at night they fly out by the shaft (%s)" % [flock.map(func(a) -> String: return "%s %s" % [a.cause, a.pos / CELL])])
	var rock := [false]
	_run(life, 20.0, func() -> bool:
		for a in flock:
			var c := Vector3i((a.pos / CELL).floor())
			rock[0] = rock[0] or life.world.get_cell(c.x, c.y, c.z) != Mat.AIR
		return false)
	_check(not rock[0], "never through the rock")
	_check(flock.any(func(a) -> bool: return a.cause == "midges"), "and hunt midges over the land (%s)" % one.cause)
	life.clock.time_of_day = life.clock.time_at_sun(NOON)
	var back := _run(life, 90.0, func() -> bool: return flock.all(func(a) -> bool: return a.perched and a.pos == a.roost))
	_check(back, "by day they are back under the vault (%s)" % [flock.map(func(a) -> String: return "%s %s" % [a.cause, a.pos / CELL])])


	life = _hall()
	flock = _flock(life, 48.5, 47.5)
	var over := _caver(56, 47)
	over.position.y = (ROOF + 2) * CELL
	life.people = [over]
	life.clock.time_of_day = life.clock.time_at_sun(NIGHT)
	var seen := [0]
	_check(_run(life, 40.0, func() -> bool:
		for a in flock:
			seen[0] += 1 if a.cause == "out" else 0
		return flock.all(func(a) -> bool: return a.pos.y > (ROOF + 1) * CELL)) and seen[0] > 10, "one on the land sees them fly out (%d)" % seen[0])
	life = _hall()
	for z in range(SHAFT.position.y, SHAFT.end.y):
		for x in range(SHAFT.position.x, SHAFT.end.x):
			life.world.set_cell(x, ROOF, z, Mat.STONE)
			life.world.set_natural(x, ROOF, z, true)
	# The land goes on past the edge of the world the test has: walls there.
	for i in WorldData.CHUNK * 6:
		for y in range(FLOOR, ROOF):
			for at: Vector2i in [Vector2i(i, 30), Vector2i(i, 66), Vector2i(30, i), Vector2i(66, i)]:
				life.world.set_cell(at.x, y, at.y, Mat.STONE)
	flock = _flock(life, 48.5, 47.5)
	life.people = [_caver(56, 47)]
	life.clock.time_of_day = life.clock.time_at_sun(NIGHT)
	_check(_run(life, 40.0, func() -> bool: return flock.all(func(a) -> bool: return a.flying)), "in a hall with no way out they hunt under the vault (%s)" % flock[0].cause)
	_run(life, 15.0)
	_check(flock.all(func(a) -> bool: return a.pos.y < ROOF * CELL and a.pos.distance_to(a.roost) < 9.0), "and stay in it")


func _test_roused() -> void:
	var life := _hall()
	var flock := _flock(life, 48.5, 47.5)
	var one: Wildlife.Animal = flock[0]
	var who := _caver(49, 47)
	life.people = [who]
	_run(life, 8.0)
	_check(flock.all(func(a) -> bool: return not a.flying), "one who goes by in the dark wakes nobody")
	who.lights = ["tools:torch"]
	_check(_run(life, 3.0, func() -> bool: return flock.all(func(a) -> bool: return a.flying)), "a torch under them wakes the flock")
	var near := [0]
	var steps := [0]
	_run(life, 4.0, func() -> bool:
		steps[0] += 1
		near[0] += 1 if one.pos.distance_to(who.position + Vector3(0.0, 1.5, 0.0)) < 3.0 else 0
		return false)
	_check(near[0] > steps[0] * 0.7, "it circles over the head (%d of %d)" % [near[0], steps[0]])
	_check(who.vitals.health == Vitals.MAX, "and bites nobody")
	who.lights = []
	_check(_run(life, 40.0, func() -> bool: return flock.all(func(a) -> bool: return a.perched and a.pos == a.roost)), "then all hang again (%s)" % one.cause)


func _test_mole() -> void:
	var life := _hall()
	var one := _under(life, MOLE, 50, 50)
	var e := _den(life, one, 48, 48)
	life.people = [_caver(58, 48)]
	_check(_run(life, 40.0, func() -> bool: return one.state == "den"), "a mole lives in the earth (%s)" % one.state)
	var peeked := _run(life, 90.0, func() -> bool: return one.state == "peek")
	var home := Placed.center(e)
	_check(peeked and one.pos.distance_to(home) < 4.0, "it looks out by its heap (%s)" % one.state)
	life.people[0].position = one.pos + Vector3(1.0, 0.0, 0.0)
	_check(_run(life, 6.0, func() -> bool: return one.state == "den"), "and is back in the earth from who is by it (%s)" % one.state)
	var found := {}
	for i in 60:
		e.erase("laid")
		e.items = Inventory.new(e.items.slots.size())
		life._lay_in(one, AiRules.SPECIES[MOLE])
		for id in ["tools:bait", "resources:flint", "resources:stone", "resources:crystal"]:
			found[id] = found.get(id, 0) + e.items.count(id)
	_check(found["tools:bait"] > found["resources:flint"] and found["tools:bait"] > 5, "its heap holds worms, more seldom a pebble (%s)" % found)


func _test_spider() -> void:
	var life := _hall()
	var one := _under(life, SPIDER, 49.5, 49.5)
	var e := _den(life, one, 48, 48)
	var middle := Placed.center(e)
	var who := _caver(56, 49)
	life.people = [who]
	_run(life, 20.0)
	_check(one.foe == null and one.pos.distance_to(Vector3(middle.x, one.pos.y, middle.z)) < 2.0, "a spider sits at its web (%s, %.1f)" % [one.state, one.pos.distance_to(middle)])
	who.position = middle
	_check(_run(life, 4.0, func() -> bool: return one.foe == who), "and goes for who is caught in it (%s)" % one.state)
	var strayed := [0.0]
	_run(life, 8.0, func() -> bool:
		strayed[0] = maxf(strayed[0], one.pos.distance_to(who.position))
		return false)
	_check(strayed[0] < 2.6, "its spring does not carry it out of the web (%.1f)" % strayed[0])
	who.position = middle + Vector3(12.0, 0.0, 0.0)
	_run(life, 12.0)
	_check(one.foe == null and one.pos.distance_to(middle) < Wildlife.WEB_FOLLOWS + 1.5, "but follows nobody far (%s, %.1f)" % [one.state, one.pos.distance_to(middle)])


func _test_web() -> void:
	var life := _hall()
	var e := life.lay_home(WEB, Vector3i(48, FLOOR, 48))
	var middle := Placed.center(e)
	_check(life.placed.web_at(middle) == e, "one in the middle of a web is in it")
	_check(life.placed.web_at(middle + Vector3(3.0, 0.0, 0.0)).is_empty(), "one past it is not")
	_check(life.world.blockers.get(Vector3i(49, FLOOR, 49), []) == [], "it is walked through")
	var one := Survivor.new()
	one.placed = life.placed
	one.at = middle
	_check(one.web_pace() < 0.5, "at a slow pace (%.2f)" % one.web_pace())
	one.at = middle + Vector3(5.0, 0.0, 0.0)
	_check(one.web_pace() == 1.0, "past it at one's own")


func _test_centipede() -> void:
	var life := _hall()
	var one := _under(life, CENTIPEDE, 48, 48)
	one.hunger = 1.0
	var who := _caver(52, 48)
	life.people = [who]
	_check(_run(life, 12.0, func() -> bool: return one.foe == who), "a hungry centipede goes for one with no light (%s)" % one.state)
	life = _hall()
	one = _under(life, CENTIPEDE, 48, 48)
	one.hunger = 1.0
	who = _caver(52, 48, ["tools:torch"])
	life.people = [who]
	var went := _run(life, 12.0, func() -> bool: return one.foe != null)
	_check(not went and one.pos.distance_to(who.position) > 4.0, "from one with a torch it goes away (%s, %.1f)" % [one.state, one.pos.distance_to(who.position)])


func _test_salamander() -> void:
	var life := _hall()
	var one := _under(life, SALAMANDER, 48, 48)
	var actions := WorldActions.new(life.world, life.clock, Rules.new())
	actions.wildlife = life
	var who := _caver(49, 48)
	actions._touched(who, AiRules.SPECIES[SALAMANDER], one)
	_check(who.ills == ["animals:salamander_skin"], "a bare hand on a salamander is poisoned (%s)" % [who.ills])
	who.ills = []
	actions._touched(who, AiRules.SPECIES[MOLE], one)
	_check(who.ills.is_empty(), "on a mole it is not")


func _test_water() -> void:
	var life := _hall()
	var fish := _under(life, FISH, 27, 27, 2)
	var cray := _under(life, CRAYFISH, 26, 25, 2)
	life.people = [_caver(38, 27)]
	var dry := [0]
	_run(life, 30.0, func() -> bool:
		if not POOL.has_point(Vector2i(floori(fish.pos.x / CELL), floori(fish.pos.z / CELL))):
			dry[0] += 1
		return false)
	_check(dry[0] == 0 and fish.pos.y < FLOOR * CELL, "a blind fish keeps to its water (%d, %.1f)" % [dry[0], fish.pos.y])
	_check(cray.pos.y <= FLOOR * CELL + 0.1, "a crayfish on the bed or on the bank (%.1f)" % cray.pos.y)
