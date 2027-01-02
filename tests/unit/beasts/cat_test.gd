extends "res://tests/unit/beasts/dog_test.gd"
## The house cat (WildlifeCats, Cats; decision 401): a wild cat won over is one of a chance coat; at home it lies by the fire at dusk
## and on the bed at night, inside a shut house too; it catches the mice at the feeder and the beds and brings them; stroked it
## stands; struck it runs off, is hidden and comes back whole; one asleep on its owner's bed makes the rested morning longer.

const Cats := preload("res://src/shared/game/beasts/cats.gd")

const CAT := "animals:house_cat"
const WILD := "animals:cat"
const KITTEN := "animals:kitten"
const MOUSE := "animals:mouse"
const BED := "tools:wooden_bed"
const DUSK := 0.75
const NIGHT := 0.95


class Sleeper extends Master:
	var sleeps := false
	func asleep() -> bool:
		return sleeps


func run() -> void:
	_test_won()
	_test_follows_owner()
	_test_fire()
	_test_bed()
	_test_house()
	_test_days()
	_test_mouse_at_feeder()
	_test_mouse_at_bed()
	_test_mice_come()
	_test_catches()
	_test_stroked()
	_test_runs_off()
	_test_cat_saved()
	_test_two_on_a_bed()
	_test_rested()
	_test_kitten()


## A tame cat by its owner in the middle of a flat world, told to stay there: [the cats, the cat, its owner, the life, the clock, the
## things set down, the lines of the deeds].
func _cat_made(time := 0.5) -> Array:
	var made := _made(96)
	var life: Wildlife = made[3]
	life._remove(made[1])
	life.density = 0.0
	life._started = true
	var clock: Clock = made[4]
	clock.time_of_day = time
	var who := Sleeper.new()
	who.position = made[2].position
	life.people = [who]
	var placed := Placed.new()
	placed.world = life.world
	life.placed = placed
	var all := Cats.new()
	all.world = life.world
	all.clock = clock
	all.wildlife = life
	all.placed = placed
	life.nibbled.connect(all.nibbled)
	life.brought.connect(all.brought)
	var a := _tame_dog(life, who.position + Vector3(1.5, 0.0, 0.0), CAT)
	a.stay = who.position
	return [all, a, who, life, clock, placed]


## The cell `x`, `z` cells from the middle, on the ground.
static func _by(x: int, z: int) -> Vector3i:
	return Vector3i(48 + x, 2, 48 + z)


func _fire(made: Array, x: int, z: int) -> Dictionary:
	var e: Dictionary = made[5].put("core:campfire", _by(x, z))
	e.lit = true
	e.fuel = 1000.0
	return e


func _test_won() -> void:
	var made := _cat_made()
	var life: Wildlife = made[3]
	life._remove(made[1])
	var who: Sleeper = made[2]
	var actions := WorldActions.new(life.world, made[4], Rules.new())
	actions.wildlife = life
	var coats := {}
	for i in 12:
		var wild := _wild(life, WILD, who.position + Vector3(0.0, 0.0, -0.7))
		who.item = "animals:raw_meat"
		who.inventory.add(who.item, 4)
		var fed := 0
		while not wild.gone and fed < 6:
			wild.pos = who.position + Vector3(0.0, 0.0, -0.7)
			actions.tend(who)
			fed += 1
		_check(fed == 4, "four meals win a wild cat over: %d" % fed)
		var mine := life.animals.filter(func(a) -> bool: return a.kind == CAT)
		_check(mine.size() == 1 and mine[0].owner == OWNER and mine[0].name != "" and wild.gone, "it is a house cat of theirs with a name")
		if mine.is_empty():
			return
		coats[mine[0].tint] = true
		life._remove(mine[0])
	_check(coats.size() >= 3, "of a coat by chance: %d of six" % coats.size())


func _test_follows_owner() -> void:
	var made := _cat_made()
	var a: Wildlife.Animal = made[1]
	a.stay = Vector3.INF
	made[2].position.x += 8.0
	_live(made, 6.0)
	_check(_off(a, made[2]) < 2.5, "called, it goes with its owner: %.1f" % _off(a, made[2]))


func _test_fire() -> void:
	var made := _cat_made(DUSK)
	var a: Wildlife.Animal = made[1]
	var e := _fire(made, 8, 5)
	_live(made, 14.0)
	var d := Vector2(a.pos.x, a.pos.z).distance_to(Vector2(Placed.center(e).x, Placed.center(e).z))
	_check(a.state == "rest" and a.cause == "fireside" and d > 0.9 and d < 1.8, "at dusk it lies by the fire: %s %.1f" % [a.state, d])
	e.lit = false
	_live(made, 2.0)
	_check(a.cause != "fireside", "with the fire out it gets up")


func _test_bed() -> void:
	var made := _cat_made(NIGHT)
	var a: Wildlife.Animal = made[1]
	var e: Dictionary = made[5].put(BED, _by(-8, -4))
	_live(made, 14.0)
	_check(a.state == "rest" and a.cause == "bed" and is_same(made[5].bed_under(a.pos), e) and a.pos.y > 1.1,
		"at night it sleeps on the bed: %s %s %s" % [a.state, a.cause, a.pos])
	made[4].time_of_day = 0.5
	_live(made, 1.5)
	_check(not a.lies_on.is_finite() and absf(a.pos.y - 1.0) < 0.05, "by day it is on the floor again: %.2f" % a.pos.y)


## A shut house of walls, a roof and a door: the cat is in it by night.
func _test_house() -> void:
	var made := _cat_made(NIGHT)
	var a: Wildlife.Animal = made[1]
	var w: WorldData = made[3].world
	for x in range(6, 15):
		for z in range(-4, 5):
			w.set_cell(48 + x, 6, 48 + z, Mat.STONE)
			if (x in [6, 14] or z in [-4, 4]) and not (x == 14 and z == 0):
				for y in range(2, 6):
					w.set_cell(48 + x, y, 48 + z, Mat.STONE)
	var door: Dictionary = made[5].put("tools:door", _by(14, 0))
	_check(not door.is_empty(), "the house has a door")
	made[5].put(BED, _by(9, -1))
	_live(made, 30.0)
	_check(a.cause == "bed" and a.state == "rest", "it finds the bed in the house: %s %s" % [a.state, a.cause])
	made[4].time_of_day = 0.4
	a.stay = Vector3(28.5, 1.0, 24.5)
	_gets_out(made)
	_live(made, 25.0)
	_check(_off(a, made[2]) > 2.0 and Vector2(a.pos.x - a.stay.x, a.pos.z - a.stay.z).length() < 5.0,
		"by day, left far off, it goes home into the shut house: %s %s" % [a.cause, a.pos])
	made[4].time_of_day = NIGHT
	_live(made, 20.0)
	_check(a.cause == "bed" and a.state == "rest", "it comes in by the shut door, round the walls: %s %s %s" % [a.state, a.cause, a.pos])


## The cat of `made` stands outside the house, behind its back wall.
func _gets_out(made: Array) -> void:
	made[3]._gets_up(made[1])
	made[1].pos = Vector3(24.0, 1.0, 14.0)
	made[1].target = made[1].pos


func _test_days() -> void:
	var made := _cat_made(0.4)
	var a: Wildlife.Animal = made[1]
	var seen := {}
	var far := [0.0]
	for i in 30:
		made[4].time_of_day += 0.008
		_live(made, 1.0, func() -> void:
			seen[a.state] = true
			far[0] = maxf(far[0], _off(a, made[2])))
	_check(seen.has("sit") and seen.has("rest") and seen.has("wander"), "by day it walks, washes and naps: %s" % [seen.keys()])
	_check(far[0] < 6.0, "and keeps near its home: %.1f" % far[0])


## A mouse eats a piece out of a feeder, not the meat.
func _test_mouse_at_feeder() -> void:
	var made := _cat_made(NIGHT)
	var life: Wildlife = made[3]
	life._remove(made[1])
	var who: Sleeper = made[2]
	who.position.x -= 9.0
	var e: Dictionary = made[5].put("animals:feeder", _by(4, 0))
	e.items.add("animals:raw_meat", 3)
	_check(life.in_crib(e) == "", "meat is nothing to a mouse")
	e.items.add("plants:carrot", 5)
	life._daylight = made[4].daylight()
	var m: Variant = made[0].call_mouse(Placed.center(e))
	_check(m != null, "a mouse comes to the feeder")
	if m == null:
		return
	_live(made, 45.0)
	_check(e.items.count("plants:carrot") in [3, 4] and e.items.count("animals:raw_meat") == 3, "it eats one: %d left" % e.items.count("plants:carrot"))
	_check(m.gone, "and is gone")
	_check(who.heard.has("[mice_at_the_food]"), "those near are told")


func _test_mouse_at_bed() -> void:
	var made := _cat_made(NIGHT)
	var life: Wildlife = made[3]
	life._remove(made[1])
	made[2].position.x -= 9.0
	var actions := WorldActions.new(life.world, made[4], Rules.new())
	life.farm = actions
	made[0].farm = actions
	var c := _by(4, 0) + Vector3i.DOWN
	life.world.set_cell(c.x, c.y, c.z, Mat.BED)
	life.world.set_field(c, ["plants:carrot", preload("res://src/shared/content/plants.gd").BY_ID["plants:carrot"].grow_days, 0.0])
	var at: Variant = made[0].food_near(made[2].position)
	_check(at != null, "a ripe bed is food for the mice")
	life._daylight = made[4].daylight()
	made[0].call_mouse(at)
	_live(made, 45.0)
	_check(is_equal_approx(WorldActions.pecked_of(life.world.field_at(c)), 0.15), "a mouse eats a little of it: %.2f" % WorldActions.pecked_of(life.world.field_at(c)))


## They come by night alone, to those awake, never more than MOST.
func _test_mice_come() -> void:
	for time: float in [0.5, NIGHT]:
		var made := _cat_made(time)
		var life: Wildlife = made[3]
		life._remove(made[1])
		var e: Dictionary = made[5].put("animals:feeder", _by(4, 0))
		e.items.add("plants:carrot", 40)
		var most := 0
		for i in 60:
			made[0]._step_mice(20.0)
			most = maxi(most, life.animals.size())
		_check(most == 0 if time == 0.5 else most > 0 and most <= Cats.MOST, "mice at %.2f: %d" % [time, most])
		made[2].sleeps = true
		for a in life.animals.duplicate():
			life._remove(a)
		for i in 60:
			made[0]._step_mice(20.0)
		_check(life.animals.is_empty(), "none come to one asleep")


func _test_catches() -> void:
	var made := _cat_made(NIGHT)
	var a: Wildlife.Animal = made[1]
	var life: Wildlife = made[3]
	var who: Sleeper = made[2]
	var m := _wild(life, MOUSE, who.position + Vector3(9.0, 0.0, 2.0))
	var states := {}
	_live(made, 12.0, func() -> void: states[a.state] = true)
	_check(m.gone and m.taken and states.has("windup") and states.has("bite"), "it creeps up, crouches and springs: %s" % [states.keys()])
	_check(a.carries == "" and who.heard.any(func(line: String) -> bool: return "cat_brings_a_mouse" in line), "and brings the mouse: %s" % [who.heard])
	var lies := false
	for key: Vector2i in life.world.drops:
		for d: Array in life.world.drops[key]:
			lies = lies or d[0] == "animals:caught_mouse" and d[1].distance_to(who.position) < 2.5
	_check(lies, "which lies by its owner")
	# A wild cat's kitten or a kitten does not hunt.
	var young := _tame_dog(life, who.position, KITTEN)
	young.stay = who.position
	_wild(life, MOUSE, who.position + Vector3(2.0, 0.0, 0.0))
	a.stay = who.position + Vector3(60.0, 0.0, 0.0)
	_check(not life._mouses(young, AiRules.SPECIES[KITTEN], who), "a kitten hunts no mice")


func _test_stroked() -> void:
	var made := _cat_made(0.4)
	var a: Wildlife.Animal = made[1]
	a.stroked_at = made[4].now()
	made[3]._decide(a, AiRules.SPECIES[CAT])
	_check(a.cause == "stroked" and a.target == a.pos, "stroked it stands")


func _test_runs_off() -> void:
	var made := _cat_made(0.4)
	var a: Wildlife.Animal = made[1]
	var life: Wildlife = made[3]
	var who: Sleeper = made[2]
	a.trust = 0.5
	_check(not life.hurt(a, 50, who.position, who) and not a.gone and a.trust < 0.5, "a blow does not kill it, it trusts less")
	_live(made, 3.0)
	_check(a.gone or _off(a, who) > 5.0, "it runs off: %.1f" % _off(a, who))
	_live(made, 20.0)
	_check(a.gone and life.housed.has(a) and a.back_at > made[4].now() + 0.8, "and hides")
	var saved: Array = JSON.parse_string(JSON.stringify(life.tamed_list()))
	life.housed.erase(a)
	life.add_tamed(saved)
	_check(life.housed.size() == 1 and life.housed[0].leaves == "heal" and life.animals.is_empty(), "a save keeps it hidden")
	a = life.housed[0]
	_live(made, 3.0)
	_check(a.gone, "not back before its time")
	made[4].day += 2
	_live(made, 25.0)
	_check(not a.gone and life.animals.has(a) and a.health == 4 and a.leaves == "" and _off(a, who) < 7.0, "a day later it is home, whole: %.1f" % _off(a, who))
	saved[0].away = ["heal", "x", 3]
	life._remove(a)
	life.add_tamed(saved)
	_check(life.housed.is_empty(), "a spoilt record of it is mended")


func _test_cat_saved() -> void:
	var made := _cat_made(NIGHT)
	var life: Wildlife = made[3]
	var a: Wildlife.Animal = made[1]
	a.tint = 4
	a.carries = "animals:caught_mouse"
	var list: Array = JSON.parse_string(JSON.stringify(life.tamed_list()))
	life._remove(a)
	life.add_tamed(list)
	var b: Wildlife.Animal = life.animals[0]
	_check(b.kind == CAT and b.tint == 4 and b.carries == "animals:caught_mouse", "a save keeps its coat and its mouse")


func _test_two_on_a_bed() -> void:
	var made := _cat_made(NIGHT)
	var life: Wildlife = made[3]
	made[5].put(BED, _by(-8, -4))
	var all := [made[1]]
	for i in 2:
		var o := _tame_dog(life, made[2].position + Vector3(0.0, 0.0, 1.0 + i), CAT)
		o.stay = made[2].position
		all.append(o)
	_live(made, 18.0)
	var on := all.filter(func(a) -> bool: return a.cause == "bed" and a.lies_on.is_finite())
	_check(on.size() == 2 and on[0].pos.distance_to(on[1].pos) > 0.4, "two cats have room on a bed, each its own: %d" % on.size())


func _test_rested() -> void:
	var made := _cat_made(NIGHT)
	var a: Wildlife.Animal = made[1]
	var who: Sleeper = made[2]
	var e: Dictionary = made[5].put(BED, _by(-8, -4))
	a.stay = Vector3.INF
	who.position = made[5].lying_spot(e)
	who.sleeps = true
	_live(made, 14.0)
	_check(a.cause == "bed" and who.vitals.purred, "it lies down by its sleeping owner, who sleeps the better: %s" % a.cause)
	who.vitals.slept_well = 1.0
	who.vitals.wake_rested(100.0)
	_check(is_equal_approx(who.vitals.rested, 100.0 * Vitals.PURRED) and not who.vitals.purred, "the rested morning is longer")
	who.vitals.slept_well = 1.0
	who.vitals.wake_rested(100.0)
	_check(is_equal_approx(who.vitals.rested, 100.0), "without a cat it is as ever")
	who.vitals.purred = false
	a.owner = OWNER + 5
	made[0]._purr()
	_check(not who.vitals.purred, "another's cat does not count")


func _test_kitten() -> void:
	var made := _cat_made()
	var life: Wildlife = made[3]
	var a: Wildlife.Animal = made[1]
	a.tint = 3
	var young: Wildlife.Animal = life.breed(a)
	_check(young.kind == KITTEN and young.owner == OWNER and young.tint == 3, "a cat's young one is a kitten")
	var grown: Wildlife.Animal = life.grow_up(young, CAT)
	_check(grown.kind == CAT and grown.tint == 3 and grown.owner == OWNER, "which grows into a cat of its coat")
