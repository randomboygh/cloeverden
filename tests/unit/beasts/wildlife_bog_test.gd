extends "res://tests/unit/beasts/wildlife_homes_test.gd"
## The beasts of the swamps (backlog 2ав line 13): the crocodile that lies in wait in the water, the viper that hisses before it
## bites and whose venom keeps wounds open, the heron that fishes on foot, the grass snake that plays dead, the turtle in its
## shell, the beavers' lodge by the water, the moose that lets one be till one comes right up to it.

const CROCODILE := "animals:crocodile"
const VIPER := "animals:viper"
const HERON := "animals:heron"
const SNAKE := "animals:grass_snake"
const TURTLE := "animals:turtle"
const BEAVER := "animals:beaver"
const MOOSE := "animals:moose"
const CALF := "animals:moose_calf"
const FROG := "animals:frog"
const VENOM := "animals:viper_venom"
## The column the pond of _pond begins at.
const BANK := 50


class Bitten extends Walker:
	var bites := 0
	var ill_of := ""

	func fall_ill(id: String) -> bool:
		ill_of = id
		bites += 1
		return true


func run() -> void:
	_test_crocodile()
	_test_viper()
	_test_venom()
	_test_heron()
	_test_grass_snake()
	_test_turtle()
	_test_beaver()
	_test_moose()
	_test_bank()


## The meadow of _life with a pond `deep` cells deep from the column BANK on.
func _pond(deep: int, season := 1, sun := 0.5) -> Wildlife:
	var life := _life(season, sun)
	var w: WorldData = life.world
	for z in WorldData.CHUNK * 6:
		for x in range(BANK, WorldData.CHUNK * 6):
			for y in range(1, 6):
				w.set_cell(x, y, z, Mat.WATER if y > 5 - deep else Mat.DIRT)
				w.set_natural(x, y, z, true)
	return life


## Puts `kind` into the water of the pond at `x`, `z`.
func _in_water(life: Wildlife, kind: String, x: float, z: float) -> Wildlife.Animal:
	var a := _put(life, kind, x, z)
	a.pos.y = life._floor(AiRules.SPECIES[kind], a.pos.x, a.pos.z)
	a.home = a.pos
	return a


func _test_crocodile() -> void:
	var life := _pond(3)
	var one := _in_water(life, CROCODILE, BANK + 4, 48)
	var top := life.water_top(one.pos.x, one.pos.z)
	_check(one.pos.y < top - 0.8 * CELL and one.pos.y > top - 1.3 * CELL, "a crocodile lies with its back out of the water (%.2f under)" % ((top - one.pos.y) / CELL))
	var who := _walker(Vector3((BANK - 5) * CELL, 6.0 * CELL, 48 * CELL))
	life.people = [who]
	_run(life, 5.0)
	_check(one.foe == null, "one who walks past the water is let be (%s)" % one.state)
	who.position = Vector3((BANK + 1) * CELL, 6.0 * CELL, one.pos.z)
	var warned := false
	var health: float = who.vitals.health
	var bitten := _run(life, 10.0, func() -> bool:
		warned = warned or one.state == "warn"
		return who.vitals.health < health)
	_check(bitten, "one who comes into the water is thrown at (%s)" % one.state)
	_check(not warned, "without a warning")
	who.position = Vector3((BANK - 12) * CELL, 6.0 * CELL, one.pos.z)
	_check(_run(life, 12.0, func() -> bool: return one.foe == null), "one who went off from the water is let go (%s)" % one.state)


func _test_viper() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, VIPER, 48, 48)
	var who := Bitten.new()
	who.position = one.pos + Vector3(1.2, 0.0, 0.0)
	life.people = [who]
	var health: float = who.vitals.health
	_check(_run(life, 6.0, func() -> bool: return one.state == "warn"), "a viper hisses at one who comes near (%s)" % one.state)
	_check(who.vitals.health == health, "before it bites")
	_check(_run(life, 15.0, func() -> bool: return who.bites > 0), "and bites who stays (%s)" % one.state)
	_check(who.ill_of == VENOM, "with its venom (%s)" % who.ill_of)
	_run(life, 12.0)
	_check(who.bites == 1, "once (%d)" % who.bites)
	life = _life(1, 0.5)
	one = _put(life, VIPER, 48, 48)
	who = Bitten.new()
	who.position = one.pos + Vector3(1.2, 0.0, 0.0)
	life.people = [who]
	_run(life, 6.0, func() -> bool: return one.state == "warn")
	who.position = one.pos + Vector3(6.0, 0.0, 0.0)
	_run(life, 15.0)
	_check(who.bites == 0 and one.foe == null, "one who steps back is not bitten (%s)" % one.state)


func _test_venom() -> void:
	var v := Vitals.new()
	var ill: Dictionary = preload("res://src/shared/content/illnesses.gd").get_record(VENOM)
	v.health = 50.0
	v.step(1.0, 0.01, false)
	_check(v.health > 50.0, "a wound of one who is well closes by itself")
	_check(v.fall_ill(VENOM, float(ill.time), float(ill.hunger), float(ill.effort)) and not v.ill_heals(), "the venom takes")
	var was := v.health
	v.step(1.0, 0.01, false)
	_check(v.health == was, "with the venom it does not")
	# Beside another illness: the body does not mend, and what the other costs stays.
	v.fall_ill("animals:scorpion_sting", 60.0, 2.0, 2.0)
	_check(not v.ill_heals() and v.sick_hunger == 2.0, "another illness does not drive the venom out")
	v.get_well()
	_check(v.ill_heals(), "it passes")
	v.fall_ill("animals:scorpion_sting", 60.0, 2.0, 2.0)
	v.fall_ill(VENOM, 120.0, 1.0, 1.0)
	_check(not v.ill_heals() and v.sick_hunger == 2.0, "nor is the venom lost on one who is ill")


func _test_heron() -> void:
	var life := _pond(1)
	var one := _put(life, HERON, BANK + 3, 48)
	one.pos.y = life.shallows(one.pos.x, one.pos.z, 1)
	_check(one.pos.y > 0.0 and life._floor(AiRules.SPECIES[HERON], one.pos.x, one.pos.z) == one.pos.y, "a heron stands on the bed of the shallows")
	var frog := _in_water(life, FROG, BANK + 6, 48)
	one.hunger = 1.0
	var flew := false
	var caught := _run(life, 40.0, func() -> bool:
		flew = flew or one.flying
		return frog.gone)
	_check(caught, "a hungry one gets a frog (%s)" % one.state)
	_check(not flew, "on foot")
	var deep := _pond(3)
	_check(deep._floor(AiRules.SPECIES[HERON], (BANK + 4) * CELL, 48 * CELL) <= 0.0, "deep water is not for its legs")
	_check(not AiRules.is_food(HERON, "animals:rabbit") and AiRules.is_food(HERON, FROG), "it eats only what swims")
	var who := _walker(one.pos + Vector3(-3.0, 0.0, 0.0))
	life.people = [who]
	_check(_run(life, 4.0, func() -> bool: return one.flying), "and flies off from people (%s)" % one.state)


func _test_grass_snake() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, SNAKE, 48, 48)
	var who := _walker(one.pos + Vector3(1.0, 0.0, 0.0))
	life.people = [who]
	_check(_run(life, 2.0, func() -> bool: return one.state == "freeze"), "a grass snake come upon plays dead (%s)" % one.state)
	var at := one.pos
	_run(life, 3.0)
	_check(one.state == "freeze" and one.pos.is_equal_approx(at), "and lies so for a while")
	_check(_run(life, 10.0, func() -> bool: return one.pos.distance_to(who.position) > 3.0), "then slips away (%s)" % one.state)
	_check(who.vitals.health == who.vitals.MAX, "it hurts nobody")


func _test_turtle() -> void:
	var life := _pond(3)
	var one := _put(life, TURTLE, 44, 48)
	var who := _walker(one.pos + Vector3(1.0, 0.0, 0.0))
	life.people = [who]
	_check(_run(life, 3.0, func() -> bool: return one.state == "freeze"), "a turtle on the bank draws into its shell (%s)" % one.state)
	var health := one.health
	life.hurt(one, 4, who.position, who)
	_check(one.health == health - 1, "a blow at the shell takes one health (%d of %d)" % [health - one.health, health])
	who.position = one.pos + Vector3(-15.0, 0.0, 0.0)
	_check(_run(life, 12.0, func() -> bool: return one.state != "freeze"), "it comes out when all is quiet")
	var wet := _in_water(life, TURTLE, BANK + 5, 60)
	who.position = wet.pos + Vector3(-1.5, 0.0, 0.0)
	var froze := _run(life, 3.0, func() -> bool: return wet.state == "freeze")
	_check(not froze, "in the water it swims off (%s)" % wet.state)
	_check(AiRules.SPECIES[TURTLE].winter == false and AiRules.SPECIES[VIPER].winter == false, "neither it nor the snakes are about in winter")


func _test_beaver() -> void:
	var life := _pond(3)
	var one := _in_water(life, BEAVER, BANK + 3, 40)
	_check(_run(life, 60.0, func() -> bool: return one.den != null), "beavers lay a lodge")
	if one.den == null:
		return
	var lodge: Dictionary = life.placed.named("animals:beaver_lodge", one.den)
	_check(life.by_water(Placed.center(lodge), 5.0 * CELL), "by the water")
	var far := _life(1, 0.5)
	var dry := _put(far, BEAVER, 40, 40)
	_run(far, 30.0)
	_check(dry.den == null, "and none away from it")


func _test_moose() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, MOOSE, 48, 48)
	var who := _walker(one.pos + Vector3(7.0, 0.0, 0.0))
	life.people = [who]
	_run(life, 4.0)
	_check(one.foe == null and one.state not in ["flee", "warn"], "a moose lets one be a few steps off (%s)" % one.state)
	who.position = one.pos + Vector3(1.5, 0.0, 0.0)
	_check(_run(life, 4.0, func() -> bool: return one.state == "warn"), "it warns who comes right up to it (%s)" % one.state)
	var health: float = who.vitals.health
	_check(_run(life, 15.0, func() -> bool: return who.vitals.health < health), "and strikes who stays (%s)" % one.state)
	life = _life(1, 0.5)
	var cow := _put(life, MOOSE, 40, 40)
	var calf := life.bear(cow, CALF)
	who = _walker(calf.pos + Vector3(2.0, 0.0, 0.0))
	life.people = [who]
	_check(_run(life, 4.0, func() -> bool: return cow.state == "warn" or cow.foe == who), "a cow keeps one off her calf (%s)" % cow.state)
	var bog := _pond(2)
	_check(bog._floor(AiRules.SPECIES[MOOSE], (BANK + 4) * CELL, 48 * CELL) > 0.0, "a moose walks through water two cells deep")
	_check(not AiRules.is_pack_food("animals:wolf", MOOSE) and AiRules.is_pack_food("animals:wolf", CALF), "a grown one is too big for wolves, a calf is not")


## A pool a cell below its banks: its beasts go down into it and come out.
func _test_bank() -> void:
	for kind: String in [BEAVER, TURTLE, SNAKE, CROCODILE, MOOSE]:
		var life := _pond(3)
		for z in range(40, 56):
			for x in range(BANK, BANK + 12):
				life.world.set_cell(x, 5, z, Mat.AIR)
		var one := _put(life, kind, BANK - 2, 48)
		one.target = Vector3((BANK + 2) * CELL, one.pos.y, one.pos.z)
		one.think = 100.0
		var got := _run(life, 12.0, func() -> bool: return one.pos.x > BANK * CELL + 0.2)
		_check(got, "%s goes down a bank into the water" % kind)
		one.target = Vector3((BANK - 3) * CELL, one.pos.y, one.pos.z)
		one.think = 100.0
		_check(_run(life, 12.0, func() -> bool: return one.pos.x < BANK * CELL - 0.2), "%s comes out" % kind)
