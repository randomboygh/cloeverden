extends "res://tests/unit/test_case.gd"
## The day of a beast (WildlifeDay): hungry over a day, not a minute; to the water at dusk, lying up at noon and when fed,
## under the trees in the rain; it looks up at whoever comes near before it runs and lets be who stops; hurt to half its
## health it limps till it mends.

const CELL := WorldData.CELL
const DEER := "animals:deer"
const WOLF := "animals:wolf"


class Walker extends Who:
	func quiet() -> bool:
		return true


func run() -> void:
	_test_hunger()
	_test_water()
	_test_noon()
	_test_rain()
	_test_alert()
	_test_limp()


## Wildlife on a flat meadow, its top at cell 5, at sun time `sun`, nobody near and no new animals coming.
func _life(sun: float) -> Wildlife:
	var size := WorldData.CHUNK * 4
	var w := WorldData.new(8, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	var life := Wildlife.new()
	life.rng.seed = 5
	life.world = w
	life.clock = Clock.new()
	life.clock.time_speed = 0.1
	life.clock.time_of_day = life.clock.time_at_sun(sun)
	life.people = []
	life._settle_timer = -INF
	life.respawn_timer = -INF
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	return life


func _put(life: Wildlife, kind: String, x: float, z: float) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x * CELL, life.ground(x * CELL, z * CELL), z * CELL))
	a.thirst = 0.0
	a.hunger = 0.0
	return a


func _run(life: Wildlife, seconds: float, until := Callable()) -> bool:
	for i in ceili(seconds / 0.05):
		life.update(0.05)
		if until.is_valid() and until.call():
			return true
	return false


func _test_hunger() -> void:
	var life := _life(0.0)
	var wolf := _put(life, WOLF, 30, 30)
	_run(life, 60.0)
	_check(wolf.hunger < 0.05, "a fed wolf is not hungry a minute later (%.2f)" % wolf.hunger)
	_check(wolf.state == "rest" and wolf.cause == "fed", "it lies up (%s)" % wolf.state)
	for i in 1200:
		life._live(wolf, AiRules.SPECIES[WOLF], 1.0)
	_check(absf(wolf.hunger - 0.525) < 0.03, "half a day on it hunts again (%.2f)" % wolf.hunger)
	var bear := _put(life, "animals:bear", 80, 80)
	for i in 6000:
		life._live(bear, AiRules.SPECIES["animals:bear"], 1.0)
	_check(bear.hunger > 0.4 and bear.hunger < Wildlife.BOLD_HUNGER, "a bear grows hungry, never so that it hunts people (%.2f)" % bear.hunger)


## A thirsty deer and its mate twenty cells from a pond at dusk, the dice from `seed_`: [the life, the lead, the mate].
func _by_pond(seed_: int) -> Array:
	var life := _life(0.75)
	life.rng.seed = seed_
	var w = life.world
	for z in range(24, 34):
		for x in range(50, 60):
			w.set_cell(x, 5, z, Mat.WATER)
			w.set_cell(x, 4, z, Mat.WATER)
			w.set_cell(x, 3, z, Mat.DIRT)
	var lead := _put(life, DEER, 28, 28)
	var mate := _put(life, DEER, 26, 29)
	mate.lead = lead
	mate.spot = Vector3(-0.8, 0.0, 0.8)
	lead.thirst = 0.8
	return [life, lead, mate]


func _test_water() -> void:
	var by := _by_pond(5)
	var life: Wildlife = by[0]
	var lead: Wildlife.Animal = by[1]
	var mate: Wildlife.Animal = by[2]
	_check(_run(life, 40.0, func() -> bool: return lead.state == "drink"), "a thirsty herd goes to the water at dusk (%s, %s)" % [lead.state, lead.pos / CELL])
	_check(life._by_bank(lead.pos), "its lead stands at the bank")
	# The mate shuffles about its place by the dice, not always near enough to drink (nine herds of ten, of 150): forty of them.
	var drank := 0
	for i in 40:
		var herd := _by_pond(100 + i)
		_run(herd[0], 40.0, func() -> bool: return herd[1].state == "drink")
		_run(herd[0], 12.0, func() -> bool: return herd[2].state == "drink" or herd[1].state != "drink")
		drank += int(herd[2].state == "drink")
	_check(drank >= 29, "a mate drinks beside its lead (%d of 40)" % drank)
	_run(life, 12.0)
	_check(lead.state != "drink" and lead.thirst < 0.1, "then it has drunk (%.2f)" % lead.thirst)
	lead.thirst = 0.8
	life.clock.time_of_day = life.clock.time_at_sun(0.35)
	_run(life, 3.0)
	_check(lead.cause != "water", "by day a little thirst does not send it there")
	_check(life._by_bank(lead.pool) and not life._by_bank(lead.pool + Vector3(0.0, 3.0 * CELL, 0.0)), "a cliff over the water is no bank")
	var dry := _life(0.75)
	var deer := _put(dry, DEER, 28, 28)
	deer.thirst = 1.0
	_run(dry, 2.0)
	_check(deer.cause != "water" and deer.thirst < 0.5, "where there is no water it does without")


func _test_noon() -> void:
	var life := _life(0.5)
	var lead := _put(life, DEER, 28, 28)
	var mate := _put(life, DEER, 27, 28)
	mate.lead = lead
	var boar := _put(life, "animals:boar", 90, 90)
	_run(life, 3.0)
	_check(lead.state == "rest" and mate.state == "rest", "deer lie at noon")
	_check(boar.state != "rest", "a boar, of no hour of its own, goes about")
	life.clock.time_of_day = life.clock.time_at_sun(0.62)
	_run(life, 3.0)
	_check(lead.state != "rest" and mate.state != "rest", "in the afternoon they are up again")


func _test_rain() -> void:
	var life := _life(0.35)
	var w = life.world
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			w.set_cell(40 + dx, 7, 30 + dz, Mat.LEAVES)
	var deer := _put(life, DEER, 30, 30)
	life.clock.rain = 0.8
	_run(life, 15.0)
	_check(life._covered(deer.pos) and deer.cause == "shelter", "a deer stands under the crown in the rain (%s %s)" % [deer.cause, deer.pos / CELL])
	life.clock.rain = 0.0
	_run(life, 2.0)
	_check(deer.cause != "shelter", "the rain over, it goes its way")


func _test_alert() -> void:
	var life := _life(0.35)
	var who := Walker.new()
	life.people = [who]
	var deer := _put(life, DEER, 40, 40)
	var near: float = life.notice(deer, AiRules.SPECIES[DEER].sight, who)
	who.position = Vector3(deer.pos.x + near * 1.35, deer.pos.y, deer.pos.z)
	life.update(0.05)
	_run(life, 1.0)
	_check(deer.state == "alert" and not deer.moving and deer.facing > 0.0, "a deer looks up at one who comes near (%s)" % deer.state)
	_check(life.notice(deer, AiRules.SPECIES[DEER].sight, who) > near, "and is quicker to run from them then")
	_run(life, 4.0)
	_check(deer.state != "alert" and deer.state != "flee", "one who stops is let be (%s)" % deer.state)
	who.position = deer.pos + Vector3(near * 0.8, 0.0, 0.0)
	_run(life, 1.5)
	_check(deer.state == "flee", "one who comes nearer it runs from (%s)" % deer.state)
	var perch := _put(life, "animals:perch", 60, 60)
	_check(not life._alerted(perch, AiRules.SPECIES["animals:perch"], who.position, "person"), "a fish looks up at nobody")


func _test_limp() -> void:
	var life := _life(0.35)
	var told := []
	life.limped.connect(func(a) -> void: told.append(a.limps))
	var deer := _put(life, DEER, 30, 30)
	var sound := _put(life, DEER, 30, 60)
	var from := Vector3(-3.0, 0.0, 0.0)
	life.hurt(deer, 5, deer.pos + from)
	_check(not deer.limps, "a light wound lames nobody")
	life.hurt(deer, 10, deer.pos + from)
	life.hurt(sound, 1, sound.pos + from)
	_check(deer.limps and told == [true], "one hurt to half its health limps, and it is told once")
	var was := [deer.pos, sound.pos]
	_run(life, 3.0)
	var ran: float = deer.pos.distance_to(was[0])
	var free: float = sound.pos.distance_to(was[1])
	_check(ran < free * 0.75 and ran > 1.0, "it falls behind a sound one (%.1f of %.1f)" % [ran, free])
	for i in 2400:
		life._live(deer, AiRules.SPECIES[DEER], 1.0)
	_check(not deer.limps and told == [true, false], "in a day it is well enough to run")
	var rabbit := _put(life, "animals:rabbit", 60, 60)
	rabbit.owner = 1
	life.hurt(rabbit, 3, rabbit.pos)
	_check(not rabbit.limps, "a tame one is not told of as lame")
