extends "res://tests/unit/beasts/wildlife_homes_test.gd"
## The beasts of the desert and the savanna (backlog 2ав line 13): the ostriches' nest and its eggs, which they keep people off,
## the scorpion's sting that slows the step, the pride that hunts what one lion could not, the zebra that kicks back.

const OSTRICH := "animals:ostrich"
const EGG := "animals:ostrich_egg"
const STING := "animals:scorpion_sting"


func run() -> void:
	_test_nest()
	_test_nest_kept()
	_test_nest_guard()
	_test_sting()
	_test_food()
	_test_zebra()


func _test_nest() -> void:
	var life := _life(1, 0.5)
	var hen := _put(life, OSTRICH, 48, 48)
	_check(_run(life, 40.0, func() -> bool: return hen.den != null), "an ostrich lays its nest")
	if hen.den == null:
		return
	var nest: Dictionary = life.placed.named("animals:ostrich_nest", hen.den)
	_run(life, 1.0)
	var spec: Dictionary = AiRules.SPECIES[OSTRICH]
	var had: int = nest.items.count(EGG)
	_check(had >= 1 and had < int(spec.clutch), "a new nest has an egg or more in it (%d)" % had)
	nest.items.remove(EGG, had)
	_run(life, 1.0)
	_check(nest.items.count(EGG) == 0, "one emptied has no more at once")
	life.clock.day += int(spec.lays_days)
	_run(life, 1.0)
	_check(nest.items.count(EGG) == 1, "in `lays_days` there is another (%d)" % nest.items.count(EGG))
	life.clock.day += 60
	_run(life, 1.0)
	_check(nest.items.count(EGG) == int(spec.clutch), "never more than its clutch (%d)" % nest.items.count(EGG))
	life.clock.day += 60
	nest.items.remove(EGG, 1)
	_run(life, 0.5)
	life.clock.day += int(spec.lays_days)
	_run(life, 1.0)
	_check(nest.items.count(EGG) <= int(spec.clutch), "nor after a long while")


## The day of the last egg goes with the nest into the save and out of it.
func _test_nest_kept() -> void:
	var life := _life(1, 0.5)
	var bird := _at_home(life, OSTRICH, 40, 40)
	var nest: Dictionary = life.placed.named("animals:ostrich_nest", bird.den)
	nest.laid = 7.25
	var back: Dictionary = JSON.parse_string(JSON.stringify(life.placed.record(nest)))
	_check(is_equal_approx(float(back.get("laid", 0.0)), 7.25), "the nest remembers its last egg (%s)" % str(back.get("laid")))


func _test_nest_guard() -> void:
	var life := _life(1, 0.5)
	var bird := _at_home(life, OSTRICH, 44, 44)
	var nest: Dictionary = life.placed.named("animals:ostrich_nest", bird.den)
	nest.laid = life.clock.now()
	var who := _walker(Placed.center(nest) + Vector3(1.5, 0.0, 0.0))
	who.position.y = bird.pos.y
	life.people = [who]
	_run(life, 3.0)
	_check(bird.foe == null and bird.state != "warn", "an empty nest is nobody's care (%s)" % bird.state)
	bird = _at_home(life, OSTRICH, 60, 60)
	nest = life.placed.named("animals:ostrich_nest", bird.den)
	nest.items.add(EGG, 2)
	nest.laid = life.clock.now()
	who.position = Placed.center(nest) + Vector3(1.5, 0.0, 0.0)
	who.position.y = bird.pos.y
	_check(_run(life, 4.0, func() -> bool: return bird.state == "warn"), "an ostrich warns one by its eggs (%s)" % bird.state)
	var health: float = who.vitals.health
	_check(_run(life, 12.0, func() -> bool: return who.vitals.health < health), "and kicks who stays (%s)" % bird.state)
	bird.foe = who
	bird.rage = 30.0
	who.position = Placed.center(nest) + Vector3(-8.0, 0.0, 0.0)
	who.position.y = bird.pos.y
	_run(life, 0.5)
	_check(bird.foe == null, "one who went from the nest is let go (%s)" % bird.state)


func _test_sting() -> void:
	var v := Vitals.new()
	_check(is_equal_approx(v.speed_factor(), 1.0), "one who is well walks at their pace")
	var ill: Dictionary = preload("res://src/shared/content/illnesses.gd").get_record(STING)
	_check(v.fall_ill(STING, float(ill.time), float(ill.hunger), float(ill.effort)), "a sting takes")
	_check(is_equal_approx(v.speed_factor(), float(ill.pace)) and float(ill.pace) < 1.0, "a sting slows the step (%.2f)" % v.speed_factor())
	v.get_well()
	_check(is_equal_approx(v.speed_factor(), 1.0), "and it passes")
	# It comes from the beast's bite.
	var life := _life(1, 0.0)
	var one := _put(life, "animals:scorpion", 48, 48)
	var who := Stung.new()
	who.position = one.pos + Vector3(0.4, 0.0, 0.0)
	life.people = [who]
	_check(_run(life, 12.0, func() -> bool: return who.ill_of != ""), "a scorpion stings one who stands by it (%s)" % one.state)
	_check(who.ill_of == STING, "with its sting (%s)" % who.ill_of)


class Stung extends Walker:
	var ill_of := ""

	func fall_ill(id: String) -> bool:
		ill_of = id
		return true


## Who is whose food is worked out from their masses and flocks.
func _test_food() -> void:
	var lion := "animals:lion"
	_check(AiRules.is_food(lion, "animals:gazelle") and AiRules.is_food(lion, OSTRICH), "a lion takes a gazelle and an ostrich")
	_check(not AiRules.is_food(lion, "animals:zebra") and AiRules.is_pack_food(lion, "animals:zebra"), "a zebra is for the pride")
	_check(AiRules.is_threat("animals:gazelle", lion) and AiRules.is_threat("animals:zebra", lion), "both run from it")
	_check(not AiRules.is_threat(lion, AiRules.HUMAN), "a lion does not run from people")


func _test_zebra() -> void:
	var life := _life(1, 0.5)
	var one := _put(life, "animals:zebra", 48, 48)
	var who := _walker(one.pos + Vector3(1.2, 0.0, 0.0))
	life.people = [who]
	_run(life, 3.0)
	_check(one.foe == null and one.state != "warn", "a zebra lets one come up to it (%s)" % one.state)
	life.hurt(one, 2, who.position, who)
	_check(one.foe == who, "struck, it goes for who struck it")
	var health: float = who.vitals.health
	_check(_run(life, 12.0, func() -> bool: return who.vitals.health < health), "and kicks (%s)" % one.state)
