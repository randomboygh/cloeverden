extends "res://tests/unit/beasts/wildlife_day_test.gd"
## Beasts come to food (WildlifeForage): meat and fish on the ground from afar when hungry, ripe beds from dusk to dawn; a
## fire's reach and a fence keep them off, by a gap in the fence they come in; a chest, a fright and what nature let fall.

const BEAR := "animals:bear"
const BOAR := "animals:boar"
const FOX := "animals:fox"
const MEAT := "animals:raw_meat"
## Dusk: in the deep of the night those with a home sleep.
const NIGHT := 0.77
const NOON := 0.5
const MID := 32


func run() -> void:
	_test_meat()
	_test_beds()
	_test_flock()
	_test_fire()
	_test_fence()
	_test_fright()


func _wild(sun: float) -> Wildlife:
	var life := _life(sun)
	life.placed = _placed(life.world)
	life.farm = WorldActions.new(life.world, life.clock, Rules.new())
	return life


func _hungry(life: Wildlife, kind: String, x: float, z: float) -> Wildlife.Animal:
	var a := _put(life, kind, x, z)
	a.hunger = 0.6
	return a


func _lay(life: Wildlife, item: String, n: int, x := MID, z := MID, until := -1.0) -> Array:
	return life.world.add_drop(item, Vector3((x + 0.5) * CELL, 6 * CELL, (z + 0.5) * CELL), 0.0, n, until)


func _ripe(life: Wildlife, x: int, z: int) -> Vector3i:
	var c := Vector3i(x, 5, z)
	life.world.set_cell(c.x, c.y, c.z, Mat.BED)
	life.world.set_field(c, ["plants:carrot", Plants.BY_ID["plants:carrot"].grow_days, 0.0])
	return c


func _count(life: Wildlife) -> int:
	var n := 0
	for key: Vector2i in life.world.drops:
		for d: Array in life.world.drops[key]:
			n += int(d[3])
	return n


func _test_meat() -> void:
	for kind: String in [BEAR, FOX]:
		var life := _wild(NOON)
		var a := _hungry(life, kind, MID - 28, MID)
		_lay(life, MEAT, 12)
		_check(a.pos.distance_to(Vector3(MID, 6, MID) * CELL) > AiRules.SPECIES[kind].sight, "the meat is out of %s's sight" % kind)
		_check(_run(life, 60.0, func() -> bool: return a.state == "eat"), "%s scents the meat and comes to it (%s %s)" % [kind, a.state, a.cause])
		_check(_run(life, 40.0, func() -> bool: return a.state != "eat") and _count(life) < 12 and _count(life) > 0,
			"it eats its fill piece by piece and leaves the rest (%d left, hunger %.2f)" % [_count(life), a.hunger])
	var fed := _wild(NOON)
	var fox := _put(fed, FOX, MID - 10, MID)
	_lay(fed, MEAT, 3)
	_check(not _run(fed, 20.0, func() -> bool: return fox.state == "eat"), "a fed fox lets it lie")
	var wild := _wild(NOON)
	var boar := _put(wild, BOAR, MID - 10, MID)
	_lay(wild, "plants:apple", 4, MID, MID, 100.0)
	_check(not _run(wild, 20.0, func() -> bool: return boar.state == "eat"), "what nature let fall is left to those who gather")
	_lay(wild, "plants:carrot", 4)
	_check(_run(wild, 40.0, func() -> bool: return boar.state == "eat"), "carrots thrown down draw a boar")


func _test_beds() -> void:
	var life := _wild(NOON)
	var beds := [_ripe(life, MID, MID), _ripe(life, MID + 1, MID), _ripe(life, MID + 2, MID)]
	var boar := _put(life, BOAR, MID - 24, MID)
	_check(not _run(life, 30.0, func() -> bool: return boar.fare != null), "by day a boar leaves the beds be")
	life = _wild(NIGHT)
	beds = [_ripe(life, MID, MID), _ripe(life, MID + 1, MID), _ripe(life, MID + 2, MID)]
	boar = _put(life, BOAR, MID - 24, MID)
	var full := func() -> int: return beds.filter(func(c: Vector3i) -> bool: return life.farm.peckable(c)).size()
	_check(_run(life, 60.0, func() -> bool: return full.call() < 3), "by night it comes and eats one (%s %s)" % [boar.state, boar.cause])
	_run(life, 40.0)
	_check(full.call() == 3 - int(AiRules.SPECIES[BOAR].crop_beds) and boar.full > 0.0, "and no more at that visit (%d ripe)" % full.call())
	var eaten: Array = beds.filter(func(c: Vector3i) -> bool: return not life.farm.peckable(c))
	_check(not eaten.is_empty() and life.world.field_at(eaten[0])[0] == "" and Mat.is_bed(life.world.get_cell(eaten[0].x, 5, eaten[0].z)),
		"the bed itself stays, empty")


## A herd comes together, each to a bed of its own.
func _test_flock() -> void:
	var life := _wild(NIGHT)
	for i in 6:
		_ripe(life, MID + i % 3, MID + i / 3)
	var lead := _put(life, BOAR, MID - 20, MID)
	var mates := []
	for i in 2:
		var m := _put(life, BOAR, MID - 22, MID + 2 + i)
		m.lead = lead
		mates.append(m)
	var ripe := func() -> int:
		var n := 0
		for i in 6:
			n += int(life.farm.peckable(Vector3i(MID + i % 3, 5, MID + i / 3)))
		return n
	_run(life, 70.0, func() -> bool: return ripe.call() <= 3)
	_check(ripe.call() == 3, "a herd of three eats three beds of six (%d left)" % ripe.call())


func _test_fire() -> void:
	var life := _wild(NIGHT)
	var bed := _ripe(life, MID, MID)
	_lay(life, MEAT, 6, MID + 1, MID)
	var fire: Dictionary = life.placed.put("core:campfire", Vector3i(MID + 2, 6, MID + 2))
	fire.lit = true
	life._find_fires()
	var bear := _hungry(life, BEAR, MID - 24, MID)
	_check(not _run(life, 60.0, func() -> bool: return bear.state == "eat") and life.farm.peckable(bed) and _count(life) == 6,
		"by a fire the bed and the meat are safe")


func _test_fence() -> void:
	var life := _wild(NIGHT)
	var bed := _ripe(life, MID, MID)
	var posts := []
	for z in range(MID - 3, MID + 4):
		for x in range(MID - 3, MID + 4):
			if absi(x - MID) == 3 or absi(z - MID) == 3:
				posts.append(life.placed.put("tools:fence", Vector3i(x, 6, z)))
	var boar := _put(life, BOAR, MID - 20, MID)
	var went := [false]
	var near := [INF]
	_run(life, 90.0, func() -> bool:
		went[0] = went[0] or boar.fare != null
		near[0] = minf(near[0], boar.pos.distance_to(life._on_bed(bed)) / CELL)
		return went[0] and boar.fare == null)
	_check(went[0] and boar.fare == null and life.farm.peckable(bed), "a whole fence keeps a boar out, and it gives up (%.1f cells near)" % near[0])
	_check(near[0] < 8.0 and near[0] > 2.5, "it came up to the fence (%.1f cells)" % near[0])
	# A gap on the far side: it finds the way in.
	life = _wild(NIGHT)
	bed = _ripe(life, MID, MID)
	for z in range(MID - 3, MID + 4):
		for x in range(MID - 3, MID + 4):
			if (absi(x - MID) == 3 or absi(z - MID) == 3) and not (x == MID + 3 and absi(z - MID) <= 1):
				life.placed.put("tools:fence", Vector3i(x, 6, z))
	boar = _put(life, BOAR, MID - 20, MID)
	_check(_run(life, 90.0, func() -> bool: return not life.farm.peckable(bed)), "by a gap in the fence it comes in and eats (%s %s, %s)"
		% [boar.state, boar.cause, boar.pos / CELL])


## One frightened off gives the food up a while.
func _test_fright() -> void:
	var life := _wild(NIGHT)
	_lay(life, MEAT, 6)
	var fox := _hungry(life, FOX, MID - 30, MID)
	_run(life, 40.0, func() -> bool: return fox.fare != null)
	var who := Who.new()
	who.position = fox.pos + Vector3(2.0, 0.0, 0.0)
	life.people = [who]
	_run(life, 1.0)
	_check(fox.state == "flee", "a fox on its way runs from a person")
	life.people = []
	_run(life, 3.0)
	_check(fox.fare == null and fox.full > 0.0, "and leaves the food a while (%s %s, hunger %.2f, full %.2f, %s)" % [fox.state, fox.cause, fox.hunger, fox.full, fox.fare])
