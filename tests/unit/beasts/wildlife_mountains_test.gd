extends "res://tests/unit/beasts/wildlife_homes_test.gd"
## The beasts of the mountains (WildlifeHeights, backlog 2ав line 13): the snow leopard that keeps aside from people, the marmot
## that whistles and hides, the pika that gathers hay, the ibexes that clash horns in autumn, the eagle that circles high and
## keeps its nest, the ptarmigan white in winter, the yak that lets people be and bears packs with no saddle.

const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Riding := preload("res://src/shared/game/beasts/riding.gd")
const LEOPARD := "animals:snow_leopard"
const MARMOT := "animals:marmot"
const PIKA := "animals:pika"
const IBEX := "animals:ibex"
const EAGLE := "animals:eagle"
const YAK := "animals:yak"
## Before the rest at noon.
const MORNING := 0.36
const HAY := "resources:fiber"
const FEATHER := "materials:feather"


func run() -> void:
	_test_leopard()
	_test_marmot()
	_test_marmot_winter()
	_test_pika()
	_test_ibex()
	_test_ledges()
	_test_eagle()
	_test_nest()
	_test_yak()
	_test_food()


func _test_leopard() -> void:
	var life := _life(1, 0.9)
	var one := _put(life, LEOPARD, 48, 48)
	var who := _walker(one.pos + Vector3(8.0, 0.0, 0.0))
	life.people = [who]
	_run(life, 12.0)
	_check(one.foe == null and one.pos.distance_to(who.position) > 9.0, "a fed snow leopard walks off from a person (%.1f, %s)" % [one.pos.distance_to(who.position), one.state])
	life = _life(1, 0.9)
	one = _put(life, LEOPARD, 48, 48)
	one.hunger = 1.0
	who = _walker(one.pos + Vector3(6.0, 0.0, 0.0))
	life.people = [who, _walker(who.position + Vector3(2.0, 0.0, 0.0))]
	_run(life, 8.0)
	_check(one.foe == null and one.state != "hunt", "a hungry one does not go for two (%s)" % one.state)
	life.people = [who]
	who.position = one.pos + Vector3(6.0, 0.0, 0.0)
	_check(_run(life, 12.0, func() -> bool: return one.foe == who), "for one alone it does (%s)" % one.state)


func _test_marmot() -> void:
	var life := _life(1, MORNING)
	var one := _at_home(life, MARMOT, 48, 48)
	var mate := _put(life, MARMOT, 53, 55)
	mate.lead = one
	mate.den = one.den
	mate.spot = Vector3(-0.8, 0.0, 0.8)
	var who := _walker(one.pos + Vector3(4.5, 0.0, 0.0))
	who.loud = true
	life.people = [who]
	var whistled := [0]
	var both := [false]
	_run(life, 14.0, func() -> bool:
		if one.state == "whistle" or mate.state == "whistle":
			whistled[0] = 1
		both[0] = both[0] or one.state == "whistle" and mate.state == "whistle"
		return false)
	_check(whistled[0] == 1, "a marmot whistles at who comes (%s)" % one.state)
	_check(not both[0], "one of a family")
	var home := Placed.center(life.home_of(one))
	_check(one.pos.distance_to(home) < 1.2 and mate.pos.distance_to(home) < 1.2, "then all hide in the burrow (%.1f, %.1f, %s)" % [one.pos.distance_to(home), mate.pos.distance_to(home), one.state])
	who.position = home + Vector3(30.0, 0.0, 0.0)
	_check(_run(life, 40.0, func() -> bool: return one.hide <= 0.0 and one.pos.distance_to(home) > 1.2), "and come out when all is quiet (%s)" % one.state)


func _test_marmot_winter() -> void:
	var life := _life(3, 0.5)
	var one := _at_home(life, MARMOT, 48, 48)
	_check(_run(life, 40.0, func() -> bool: return one.state == "den"), "a marmot sleeps the winter, at noon too (%s)" % one.state)


func _test_pika() -> void:
	var life := _life(1, MORNING)
	var one := _at_home(life, PIKA, 48, 48)
	var home: Dictionary = life.home_of(one)
	life.people = [_walker(one.pos + Vector3(14.0, 0.0, 0.0))]
	life.people[0].view_half = Vector2(60, 60)
	_run(life, 2.0)
	var had: int = home.items.count(HAY)
	var carried := [false]
	var more := _run(life, 150.0, func() -> bool:
		carried[0] = carried[0] or one.state == "carry"
		return home.items.count(HAY) > had)
	_check(carried[0], "a pika carries hay (%s)" % one.state)
	_check(more, "to its haystack (%d of %d)" % [home.items.count(HAY), had])
	life = _life(3, MORNING)
	one = _at_home(life, PIKA, 48, 48)
	carried[0] = false
	life.people = [_walker(one.pos + Vector3(14.0, 0.0, 0.0))]
	_run(life, 60.0, func() -> bool:
		carried[0] = carried[0] or one.state == "carry"
		return false)
	_check(not carried[0], "none in winter")


func _two(season: int) -> Array:
	var life := _life(season, MORNING)
	var one := _put(life, IBEX, 46, 48)
	var two := _put(life, IBEX, 51, 48)
	one.tint = 0
	two.tint = 0
	return [life, one, two]


func _test_ibex() -> void:
	var made := _two(2)
	var one: Wildlife.Animal = made[1]
	var two: Wildlife.Animal = made[2]
	var met := _run(made[0], 90.0, func() -> bool: return one.state == "spar" and two.state == "spar")
	_check(met, "two he-goats clash horns in autumn (%s, %s)" % [one.state, two.state])
	_check(one.facing == -two.facing and one.facing == signf(two.pos.x - one.pos.x), "face to face")
	var health := one.health + two.health
	_check(_run(made[0], 30.0, func() -> bool: return one.rival == null and two.rival == null), "then part (%s, %s)" % [one.state, two.state])
	_check(one.health + two.health == health, "neither is hurt")
	made = _two(1)
	_check(not _run(made[0], 60.0, func() -> bool: return made[1].state == "spar"), "never in summer")
	made = _two(2)
	made[2].tint = 1
	_check(not _run(made[0], 60.0, func() -> bool: return made[1].state == "spar"), "nor with a nanny")


## It goes up a ledge of three cells, which stops a goat.
func _test_ledges() -> void:
	for kind: String in [IBEX, "animals:goat"]:
		var life := _life(1, 0.5)
		for z in range(0, WorldData.CHUNK * 6):
			for x in range(52, 60):
				for y in range(6, 9):
					life.world.set_cell(x, y, z, Mat.STONE)
		var one := _put(life, kind, 49, 48)
		one.target = Vector3(55 * CELL, one.pos.y, one.pos.z)
		one.think = 100.0
		var up := _run(life, 8.0, func() -> bool: return one.pos.y > 8.5 * CELL)
		_check(up == (kind == IBEX), "%s goes up a ledge of three cells: %s" % [kind, up])


func _test_eagle() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, EAGLE, 48, 48)
	life.people = [_walker(one.pos + Vector3(16.0, 0.0, 0.0))]
	var top := [0.0]
	var round_ := [0.0]
	_check(_run(life, 120.0, func() -> bool: return one.soar > 0.0), "an eagle takes to the air (%s)" % one.state)
	_run(life, 15.0, func() -> bool:
		top[0] = maxf(top[0], one.pos.y - 6.0 * CELL)
		round_[0] = maxf(round_[0], one.pos.distance_to(one.round_at))
		return false)
	_check(top[0] > 2.0, "circles high (%.1f)" % top[0])
	_check(round_[0] < 11.0, "over one place (%.1f)" % round_[0])
	_check(_run(life, 60.0, func() -> bool: return not one.flying), "and comes down (%s)" % one.state)
	var hare := _put(life, MARMOT, 60, 48)
	one.hunger = 1.0
	_check(_run(life, 60.0, func() -> bool: return hare.gone), "a hungry one takes a marmot (%s)" % one.state)


func _test_nest() -> void:
	var life := _life(1, 0.5)
	var one := _at_home(life, EAGLE, 48, 48)
	one.pos += Vector3(10.0, 0.0, 0.0)
	var home: Dictionary = life.home_of(one)
	home.items.add(FEATHER, 1)
	var who := _walker(Placed.center(home) + Vector3(9.0, 0.0, 0.0))
	life.people = [who]
	_run(life, 6.0)
	var health: float = who.vitals.health
	_check(one.foe == null and who.vitals.health == health, "an eagle lets be who keeps off its nest (%s)" % one.state)
	who.position = Placed.center(home) + Vector3(1.2, 0.0, 0.0)
	_check(_run(life, 25.0, func() -> bool: return who.vitals.health < health), "it strikes who comes up to it (%s, %s)" % [one.state, one.pos.distance_to(who.position)])
	life = _life(1, 0.5)
	one = _at_home(life, EAGLE, 48, 48)
	home = life.home_of(one)
	home.erase("laid")
	who = _walker(Placed.center(home) + Vector3(1.2, 0.0, 0.0))
	life.people = [who]
	_run(life, 1.0)
	home.items.remove(FEATHER, home.items.count(FEATHER))
	health = who.vitals.health
	_run(life, 15.0)
	_check(who.vitals.health == health, "an empty nest is not kept (%s)" % one.state)


func _test_yak() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, YAK, 48, 48)
	var who := _walker(one.pos + Vector3(2.0, 0.0, 0.0))
	life.people = [who]
	_run(life, 8.0)
	_check(one.foe == null and one.state != "flee", "a yak lets one be beside it (%s)" % one.state)
	var health: float = who.vitals.health
	life.hurt(one, 3, who.position, who)
	_check(_run(life, 20.0, func() -> bool: return who.vitals.health < health), "and butts who hit it (%s)" % one.state)
	one.owner = 1
	_check(Riding.fits(one, "animals:packs", Tack.look(one)) != "", "a tame one takes the packs with no saddle")
	_check(Riding.fits(one, "animals:saddle", Tack.look(one)) == "", "and no saddle")
	_check(AiRules.grown(AiRules.SPECIES[YAK]) == "animals:sheep_wool", "it gives wool (%s)" % AiRules.grown(AiRules.SPECIES[YAK]))


func _test_food() -> void:
	for prey: String in [IBEX, MARMOT, "animals:goat"]:
		_check(AiRules.is_food(LEOPARD, prey), "a snow leopard hunts %s" % prey)
	for prey: String in ["animals:rabbit", MARMOT, PIKA, "animals:ptarmigan"]:
		_check(AiRules.is_food(EAGLE, prey), "an eagle hunts %s" % prey)
	_check(not AiRules.is_food(EAGLE, IBEX) and not AiRules.is_food(LEOPARD, YAK), "neither what is too big for it")
