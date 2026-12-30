extends "res://tests/unit/beasts/wildlife_day_test.gd"
## How the beasts strike (WildlifeStrikes) and the pack in winter (WildlifePack): each blow is made ready in plain sight, who
## is out of its way in time is whole; a boar runs past, a bear strikes all before it, wolves go round and leap by turns; a
## spear held out stops a rush; a hungry pack goes for a healthy one in winter, not to a fire, and runs without its lead.

const BOAR := "animals:boar"
const BEAR := "animals:bear"
const STEP := 1.0 / 30.0


## A person who stands or walks along `goes` (world units a second).
class Prey extends Who:
	var goes := Vector2.ZERO
	var spear := ""
	var draw_from := INF
	var looks := Vector2i(1, 0)

	func moving() -> bool:
		return goes != Vector2.ZERO

	func held() -> String:
		return spear

	func facing_step() -> Vector2i:
		return looks


func run() -> void:
	_test_boar()
	_test_spear()
	_test_bear()
	_test_wolf()
	_test_pack()


func _prey(life: Wildlife, x: float, z: float) -> Prey:
	var who := Prey.new()
	who.position = Vector3(x * CELL, life.ground(x * CELL, z * CELL), z * CELL)
	life.people = [who]
	return who


## `seconds` of `who` and the beasts; `each` is called with the time gone.
func _fight(life: Wildlife, who: Prey, seconds: float, each := Callable()) -> void:
	var t := 0.0
	while t < seconds:
		if each.is_valid():
			each.call(t)
		who.position += Vector3(who.goes.x, 0.0, who.goes.y) * STEP
		life.update(STEP)
		t += STEP


func _hits(life: Wildlife) -> Array:
	var got := []
	life.bit.connect(func(a, _who) -> void: got.append(a.id))
	return got


func _test_boar() -> void:
	var life := _life(0.0)
	var who := _prey(life, 30, 30)
	var boar := _put(life, BOAR, 38, 30)
	life.density = 0.0
	var got := _hits(life)
	var states := {}
	life._go_for(boar, who, false)
	_fight(life, who, 1.8, func(_t: float) -> void: states[boar.state] = true)
	_check(states.has("windup") and states.has("rush"), "a boar makes ready, then rushes (%s)" % [states.keys()])
	_check(got.size() == 1, "one who stands is struck once (%d)" % got.size())
	life = _life(0.0)
	who = _prey(life, 30, 30)
	boar = _put(life, BOAR, 38, 30)
	got = _hits(life)
	life._go_for(boar, who, false)
	_fight(life, who, 2.0, func(_t: float) -> void: who.goes = Vector2(0.0, 4.0) if boar.state == "rush" else Vector2.ZERO)
	_check(got.is_empty(), "one who steps aside as it runs is whole (%d)" % got.size())
	_check(boar.pos.x < 30.0 * CELL, "it runs past (%.1f)" % (boar.pos.x / CELL))


func _test_spear() -> void:
	var life := _life(0.0)
	var who := _prey(life, 30, 30)
	who.spear = "tools:iron_spear"
	who.draw_from = Time.get_ticks_msec() / 1000.0 - 1.0
	var boar := _put(life, BOAR, 38, 30)
	var got := _hits(life)
	var ran := []
	life.spitted.connect(func(a, _w) -> void: ran.append(a))
	life._go_for(boar, who, false)
	_fight(life, who, 1.8)
	_check(ran == [boar] and got.is_empty(), "a spear held out stops a boar (%d, %d)" % [ran.size(), got.size()])
	_check(boar.state == "spent", "it stands stunned (%s)" % boar.state)


func _test_bear() -> void:
	var life := _life(0.0)
	var who := _prey(life, 30, 30)
	var bear := _put(life, BEAR, 33, 30)
	var got := _hits(life)
	var pushed := []
	life._go_for(bear, who, false)
	_fight(life, who, 1.6, func(_t: float) -> void:
		if not life.pushes.is_empty() and life.pushes[0] != Vector3.ZERO:
			pushed.append(life.pushes[0]))
	_check(got.size() == 1, "a bear strikes one who stands (%d)" % got.size())
	_check(pushed.is_empty(), "it rears up right before them and does not push them (%d steps)" % pushed.size())
	life = _life(0.0)
	who = _prey(life, 30, 30)
	bear = _put(life, BEAR, 33, 30)
	got = _hits(life)
	life._go_for(bear, who, false)
	_fight(life, who, 1.6, func(_t: float) -> void: who.goes = Vector2(-4.0, 0.0) if bear.state != "charge" else Vector2.ZERO)
	_check(got.is_empty(), "one who goes back as it rears up is whole (%d)" % got.size())


func _test_wolf() -> void:
	var life := _life(0.0)
	var who := _prey(life, 30, 30)
	var wolf := _put(life, WOLF, 36, 30)
	var got := _hits(life)
	var states := {}
	life._go_for(wolf, who, true)
	var least := INF
	_fight(life, who, 5.0, func(_t: float) -> void: states[wolf.state] = true)
	_check(states.has("circle") and states.has("windup") and states.has("bite"), "a wolf goes round and leaps (%s)" % [states.keys()])
	_check(got.size() >= 1 and got.size() <= 4, "it bites (%d)" % got.size())


func _pack(life: Wildlife, n: int) -> Array:
	var out := []
	for i in n:
		var a := _put(life, WOLF, 48 + 2 * i, 30 + 2 * i)
		a.lead = out[0] if i > 0 else null
		a.spot = Vector3(1.0, 0.0, 1.0) * i
		a.hunger = 1.0
		out.append(a)
	life._kin_of = -1
	return out


func _test_pack() -> void:
	var life := _life(-1.0)
	life.clock.time_of_day = 0.02
	var who := _prey(life, 30, 30)
	var wolves := _pack(life, 3)
	life._daylight = 0.0
	_check(life.clock.season == life.clock.WINTER or not life._strong_enough(wolves[0], AiRules.SPECIES[WOLF], who),
			"out of winter a pack leaves a healthy one be")
	_to_winter(life)
	_check(life._strong_enough(wolves[0], AiRules.SPECIES[WOLF], who), "a hungry pack in winter hunts a healthy one")
	var got := _hits(life)
	var howls := []
	life.howled.connect(func(a, on) -> void: howls.append([a, on]))
	_fight(life, who, 6.0)
	_check(howls.size() == 1 and howls[0][0] == wolves[0], "its lead howls (%d)" % howls.size())
	_check(wolves.all(func(a) -> bool: return a.foe == who and a.state == "stalk"), "all go round (%s)" % [wolves.map(func(a) -> String: return a.state)])
	_check(got.is_empty(), "nobody bites yet")
	var most := 0
	var ready := [0]
	_fight(life, who, 12.0, func(_t: float) -> void:
		ready[0] = maxi(ready[0], wolves.filter(func(a) -> bool: return a.state in ["windup", "bite"]).size()))
	_check(got.size() >= 2, "then they bite (%d)" % got.size())
	_check(ready[0] == 1, "one at a time (%d)" % ready[0])
	life.hurt(wolves[0], 99, who.position, who)
	_check(wolves[1].foe == null and wolves[2].foe == null and wolves[1].hurt > 0.0, "without the lead they run")
	_run(life, 5.0)
	_check(wolves[1].state == "flee", "away (%s)" % wolves[1].state)
	# With a scent over one's own (a perfume, Vitals.masked) they do not come, till it wears off; one that is struck still fights.
	life = _life(-1.0)
	life.clock.time_of_day = 0.02
	who = _prey(life, 30, 30)
	wolves = _pack(life, 3)
	life._daylight = 0.0
	_to_winter(life)
	who.vitals.masked = 100.0
	_fight(life, who, 6.0)
	_check(wolves.all(func(a) -> bool: return a.foe == null), "whom they cannot scent they let be")
	var boar := _put(life, BOAR, 33, 30)
	life.hurt(boar, 1, who.position, who)
	_check(boar.foe == who, "one struck turns on them all the same")
	life._remove(boar)
	who.vitals.masked = 0.0
	_fight(life, who, 6.0)
	_check(wolves.any(func(a) -> bool: return a.foe == who), "and come once it has worn off")
	# By a fire they stay out of its light.
	life = _life(-1.0)
	_to_winter(life)
	who = _prey(life, 30, 30)
	wolves = _pack(life, 3)
	life._set_upon(wolves[0], AiRules.SPECIES[WOLF], who)
	got = _hits(life)
	_fight(life, who, 25.0, func(_t: float) -> void:
		life._fires = [[who.position, 5.0, false, true]]
		life._fire_timer = 1.0)
	_check(got.is_empty(), "nobody bites one by a fire (%d)" % got.size())
	_check(wolves.all(func(a) -> bool: return a.pos.distance_to(who.position) > 4.5), "they keep out of its light (%s)" % [wolves.map(func(a) -> float: return a.pos.distance_to(who.position))])
	_fight(life, who, 30.0, func(_t: float) -> void:
		life._fires = [[who.position, 5.0, false, true]]
		life._fire_timer = 1.0)
	_check(wolves.all(func(a) -> bool: return a.foe == null), "at last they go")


func _to_winter(life: Wildlife) -> void:
	life.clock.season = life.clock.WINTER
