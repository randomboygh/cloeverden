extends "res://tests/unit/test_case.gd"
## The hens of a yard (backlog 2х.10; yard_flock.gd, yard.gd): one looked after lays an egg a day in a nest near,
## on the ground without one, and none hungry; a week with nothing to eat kills it, while someone of its owner's team is
## in the world; a feather now and then; a young one grows up; a clutch left in
## the nest with a mate in the yard is brooded in spring or by a fire, and young of their parents' breeds hatch; at
## dusk they sleep in a coop with room or under a roof, else lay half as much; their droppings are left once a night in a
## heap by the coop; a beast comes by night for one asleep in
## the open, once a night, while a player near is awake, and may be frightened off; a save keeps all that.
## The kinds and the things are the test's own, so the numbers of the game's hens may change.

const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")

const HEN := "test:hen"
const ROOSTER := "test:rooster"
const CHICK := "test:chick"
const FOX := "animals:fox"
const EGG := "resources:stone"
const FEATHER := "materials:feather"
const DUNG := "animals:manure"
const FOOD := "plants:carrot"
const NEST := "tools:chest"
const COOP := "tools:big_chest"
const OWNER := 5
const CELL := WorldData.CELL

var w: WorldData
var clock: Clock
var life: Wildlife
var placed: Placed
var yard: Yard
var feeder: Dictionary


class Keeper extends Who:
	var id := OWNER
	var sleeps := false

	func asleep() -> bool:
		return sleeps


func run() -> void:
	var things := {}
	for id: String in [NEST, COOP]:
		things[id] = Items.BY_ID[id]
	Items.BY_ID[NEST] = things[NEST].merged({"nest": true, "storage": 2}, true)
	Items.BY_ID[COOP] = things[COOP].merged({"coop": 2, "storage": 2}, true)
	var hen: Dictionary = AiRules.SPECIES["animals:rabbit"].merged({"id": HEN, "title": "Hen", "mass": 1.5, "eats": 0.5, "grazes": 0.5,
		"drinks": 0.0, "wool": "", "lays": EGG, "lays_days": 1.0, "sheds": FEATHER, "sheds_days": 4.0, "clutch": 3, "broods_days": 2.0,
		"mate": ROOSTER, "young": CHICK, "herd": 12, "breed_days": 0.0, "roost": "coop", "active": "day", "starves_days": 7.0,
		"breeds": ["wild", "red", "white", "black", "speckled"], "tints": [], "flock": [1, 1]}, true)
	AiRules.SPECIES[HEN] = hen
	AiRules.SPECIES[ROOSTER] = hen.merged({"id": ROOSTER, "title": "Rooster", "lays": "", "clutch": 0, "mate": "", "young": ""}, true)
	AiRules.SPECIES[CHICK] = hen.merged({"id": CHICK, "title": "Chick", "mass": 0.2, "lays": "", "clutch": 0, "mate": "", "young": "", "sheds": "",
		"grows_to": [HEN, HEN, ROOSTER], "grows_days": 4.0, "health": 0}, true)
	_test_eggs()
	_test_full_nest()
	_test_ground()
	_test_goes_to_nest()
	_test_starves()
	_test_starves_in_coop()
	_test_dry_days()
	_test_grows()
	_test_broods()
	_test_broods_in_coop()
	_test_breeds()
	_test_coop()
	_test_roof()
	_test_dung()
	_test_dung_in_the_open()
	_test_dung_far_off()
	_test_beast()
	_test_frightened()
	_test_saved()
	for id: String in things:
		Items.BY_ID[id] = things[id]
	for kind: String in [HEN, ROOSTER, CHICK]:
		AiRules.SPECIES.erase(kind)
	w = null
	clock = null
	life = null
	placed = null
	yard = null
	feeder = {}


## A flat meadow with a yard on it at noon in `season`, a feeder full of carrots in its middle.
func _yard(season := 1) -> void:
	w = WorldData.new(24, Vector2i(96, 96))
	w.sea_level = 0
	for z in 96:
		for x in 96:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	clock = Clock.new()
	clock.season = season
	clock.day = 10
	clock.time_of_day = 0.5
	life = Wildlife.new()
	life.world = w
	life.clock = clock
	life.rng.seed = 7
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	life.respawn_timer = -INF
	life._started = true
	placed = _placed(w)
	life.placed = placed
	yard = Yard.new()
	yard.world = w
	yard.placed = placed
	yard.clock = clock
	yard.wildlife = life
	yard._rng.seed = 11
	life.carried_off.connect(yard.lost)
	feeder = placed.put("animals:feeder", Vector3i(48, 2, 44))
	feeder.items.add(FOOD, 60)


func _bird(kind: String, x := 48.5, z := 48.5, tint := 0) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x, 2.0, z) * CELL, tint)
	a.owner = OWNER
	a.stay = a.pos
	a.near = false
	a.shorn_at = clock.now()
	return a


## `days` of the game go by, a look every `look` of them; the ways home are looked for to the end after each.
func _go(days: float, look := 0.05) -> void:
	var left := days
	while left > 1e-6:
		var d := minf(left, look)
		left -= d
		clock.time_of_day += d
		if clock.time_of_day >= 1.0:
			clock.time_of_day -= 1.0
			clock.day += 1
		yard.step(Yard.EVERY)
		_find_ways()


## The ways home (WayHome) looked for now, to the end: a tick looks at a few cells.
func _find_ways() -> void:
	while not yard._seeking.is_empty():
		yard.look_for_ways()


func _roof(x0: int, z0: int, x1: int, z1: int) -> void:
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			w.set_cell(x, 6, z, Mat.STONE)


func _lying(id: String) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				n += int(d[3].get("n", 1)) if d[3] is Dictionary else int(d[3])
	return n


func _test_eggs() -> void:
	_yard()
	_roof(40, 40, 56, 56)
	var hen := _bird(HEN)
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	_check(placed.nests == [nest] and Yard.is_nest(nest) and not Yard.is_coop(nest) and not Items.is_chest(NEST), "a nest set down is among the yard's nests and no plain chest")
	yard.step(Yard.EVERY)
	_go(5.02)
	_check(nest.items.count(EGG) == 5, "a hen looked after lays an egg a day (%d in 5 days)" % nest.items.count(EGG))
	_check(_lying(FEATHER) == 1 and nest.items.count(FEATHER) == 0, "and sheds a feather in four, on the ground")
	_check(yard.shown(hen)[4] == 0 and yard.shown(hen)[5] == -1, "the next egg has just begun to grow")
	_go(0.5)
	_check(yard.shown(hen)[4] in [4, 5], "half a day later it has grown half (%d of 10)" % yard.shown(hen)[4])
	hen.stroked_at = clock.now()
	var was: float = hen.good
	_go(1.0)
	_check(absf(hen.good - was - 1.2) < 0.03, "stroked, it lays a little sooner (%.2f days in one)" % (hen.good - was))
	feeder.items.remove(FOOD, 60)
	hen.food = 0.0
	hen.pasture = 0.0
	hen.land_at = clock.now() + 100.0
	var eggs: int = nest.items.count(EGG)
	_go(3.0)
	_check(nest.items.count(EGG) == eggs and not hen.gone, "a hungry one lays nothing, and lives")
	w.chunks.clear()
	feeder.items.add(FOOD, 60)
	_go(3.05)
	_check(nest.items.count(EGG) >= eggs + 2, "in a yard far from everyone eggs gather in the nest (%d more)" % (nest.items.count(EGG) - eggs))


## With no room left in any nest an egg waits, and the next does not grow, till one is emptied.
func _test_full_nest() -> void:
	_yard()
	_roof(40, 40, 56, 56)
	var hen := _bird(HEN)
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	nest.items.add(EGG, Items.stack_size(EGG) * 2)
	var full: int = nest.items.count(EGG)
	yard.step(Yard.EVERY)
	_go(4.0)
	_check(hen.due and nest.items.count(EGG) == full and _lying(EGG) == 0 and hen.good < 1.2, "with the nest full its egg waits (%.2f good days)" % hen.good)
	nest.items.remove(EGG, 5)
	_go(0.05)
	_check(not hen.due and nest.items.count(EGG) == full - 4, "and is laid once there is room")


## Without a nest an egg is left on the ground where the hen is; on land not in memory it waits.
func _test_ground() -> void:
	_yard()
	_roof(40, 40, 56, 56)
	var hen := _bird(HEN)
	var told := []
	yard.dropped.connect(func(key: Vector2i) -> void: told.append(key))
	yard.step(Yard.EVERY)
	_go(2.05)
	_check(_lying(EGG) == 2 and told.size() == 2, "without a nest it lays on the ground (%d eggs)" % _lying(EGG))
	w.chunks.clear()
	_go(3.0)
	_check(hen.due and _lying(EGG) == 2, "but not on land no one keeps: there its egg waits")


## Seen, a hen walks to the nest to lay, and to one thing at a time.
func _test_goes_to_nest() -> void:
	_yard()
	var hen := _bird(HEN)
	hen.near = true
	hen.due = true
	hen.food = 0.4
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	yard.live(hen, 0.001)
	_check(hen.due and nest.items.count(EGG) == 0 and hen.going_to == nest.cell, "seen, one with an egg sets out for the nest")
	var steps := 0
	while hen.due and steps < 200:
		for i in 20:
			life.update(0.05)
		yard.live(hen, 0.0005)
		steps += 1
	_check(not hen.due and nest.items.count(EGG) == 1 and hen.food < 0.5 and hen.going_left > 0.0, "it lays once it is there (%d looks), and eats after" % steps)
	steps = 0
	while hen.food < 0.5 and steps < 200:
		for i in 20:
			life.update(0.05)
		yard.live(hen, 0.0005)
		steps += 1
	_check(hen.food > 1.0, "then it goes to the feeder (%d looks)" % steps)
	hen.going = hen.pos + Vector3(3.0, 0.0, 0.0)
	hen.going_left = 2.0
	yard.step(Yard.EVERY)
	_check(not hen.going.is_finite(), "where nothing waits for it any more it is called no longer")


## A week with nothing to eat kills a hen, her owner warned two days before; fed, she begins anew; with nobody of her
## owner's team in the world the days do not count.
func _test_starves() -> void:
	_yard()
	_roof(40, 40, 56, 56)
	feeder.items.remove(FOOD, 60)
	var hens := [_bird(HEN), _bird(HEN, 47.5, 48.5, 2)]
	for hen: Wildlife.Animal in hens:
		hen.food = 0.0
		hen.pasture = 0.0
		hen.land_at = clock.now() + 1000.0
	var keeper := Keeper.new()
	keeper.position = Vector3(90.0, 2.0, 90.0) * CELL
	yard.step(Yard.EVERY)
	_go(20.0)
	_check(hens.all(func(a: Wildlife.Animal) -> bool: return not a.gone and a.hungry == 0.0) and yard.shown(hens[0])[6] == 7,
		"with its owner out of the world a hungry one lives on")
	life.people = [keeper]
	_go(4.9)
	_check(keeper.said.is_empty() and yard.shown(hens[0])[6] == 3, "with them here its days are counted (%d left)" % yard.shown(hens[0])[6])
	_go(0.2)
	_check(keeper.said.size() == 1 and "Hen" in keeper.said[0] and "food" in keeper.said[0], "two days before the end they are told, once for all: %s" % [keeper.said])
	_go(0.8)
	_check(keeper.said.size() == 1, "and not again the same day")
	yard.feed(hens[1])
	_go(1.2)
	_check(hens[0].gone and not hens[1].gone and hens[1].hungry == 0.0, "after a week with nothing to eat it dies, one fed in time does not")
	_check(life.count(HEN) == 1 and not yard._told.has(hens[0].id), "and is of the yard no more")
	_check(keeper.said.size() == 3 and keeper.said[-1] == Lang.f("[starved_in_the_yard]", ["Hen"]), "its owner is told so: %s" % [keeper.said])
	var bodies := []
	for key: Vector2i in w.drops:
		bodies.append_array(w.drops[key].filter(func(d: Array) -> bool: return d[3] is Dictionary and d[3].get("body") == HEN))
	_check(bodies.size() == 1 and bodies[0][0] == AiRules.SPECIES[HEN].carcass and bodies[0][1].distance_to(hens[0].pos) < 0.1, "its body lies where it was: %s" % [bodies])
	# A teammate counts, and so does the time slept through; a kind that names no days never dies.
	var other := Keeper.new()
	other.id = OWNER + 1
	other.position = keeper.position
	yard.actions = WorldActions.new(w, clock, Rules.new())
	yard.actions.territory = Territory.new()
	yard.actions.territory.teams = Teams.new()
	yard.actions.territory.teams.invite(OWNER, "Owner", OWNER + 1, 0.0)
	yard.actions.territory.teams.accept(OWNER + 1, "Mate", OWNER, 1.0)
	life.people = [other]
	hens[1].food = 0.0
	var tough := _bird(ROOSTER)
	AiRules.SPECIES[ROOSTER].starves_days = 0.0
	tough.food = 0.0
	tough.pasture = 0.0
	tough.land_at = clock.now() + 1000.0
	_go(3.0)
	_check(is_equal_approx(hens[1].hungry, 3.0) and tough.hungry == 0.0 and yard.shown(tough)[6] == -1, "a teammate about counts for the owner (%.2f days)" % hens[1].hungry)
	clock.day += 5
	yard.step(Yard.EVERY)
	_check(hens[1].gone and not tough.gone, "days slept through count too, and a kind that starves in none lives")
	AiRules.SPECIES[ROOSTER].starves_days = 7.0
	yard.actions = null


## Shut in her coop for the night, or brooding there, one that dies of hunger lies beside it.
## One that drank its fill goes on for its `dry_days`, then drinks for all of them at once.
func _test_dry_days() -> void:
	_yard()
	var camel := _bird("animals:camel")
	var horse := _bird("animals:horse", 46.5, 48.5)
	for one: Wildlife.Animal in [camel, horse]:
		one.food = 8.0
		one.drink = Yard.CARRIES
	_go(1.2)
	_check(horse.drink <= 0.0 and Yard.needs(horse) == "water", "a horse is thirsty after a day")
	_go(2.8)
	_check(camel.drink > 0.0, "a camel is not after four (%.2f)" % camel.drink)
	_go(1.2)
	_check(camel.drink <= 0.0, "after five it is")
	var spec: Dictionary = AiRules.SPECIES["animals:camel"]
	var tub := placed.put("tools:rain_catcher", Vector3i(50, 2, 48))
	_check(not tub.is_empty(), "a rain catcher stands by")
	tub.water = 100.0
	yard._drink(camel, spec, false)
	_check(is_equal_approx(camel.drink, Yard.CARRIES) and is_equal_approx(tub.water, 100.0 - spec.drinks * spec.dry_days), "it drinks for all of them at once")


func _test_starves_in_coop() -> void:
	_yard()
	feeder.items.remove(FOOD, 60)
	var coop: Dictionary = placed.put(COOP, Vector3i(52, 2, 48))
	var hen := _bird(HEN)
	hen.food = 0.0
	hen.pasture = 0.0
	hen.land_at = clock.now() + 1000.0
	hen.hungry = 6.6
	var keeper := Keeper.new()
	keeper.position = Vector3(90.0, 2.0, 90.0) * CELL
	life.people = [keeper]
	yard.step(Yard.EVERY)
	_go(0.35)
	_check(hen.coop == coop.cell and life.housed == [hen], "a hungry one goes to its coop for the night")
	_go(0.1)
	_check(hen.gone and hen.coop == null and life.housed.is_empty() and life.animals.is_empty(), "and may not see the morning")
	var c := Placed.center(coop)
	_check(w.drops.values().any(func(list: Array) -> bool: return list.any(func(d: Array) -> bool:
		return d[3] is Dictionary and d[3].get("body") == HEN and Vector2(d[1].x - c.x, d[1].z - c.z).length() < 1.5)), "its body lies by the coop")


func _test_grows() -> void:
	_yard()
	_roof(40, 40, 56, 56)
	var kinds := {}
	for i in 12:
		_bird(CHICK, 46.5 + i * 0.4, 48.5, 2)
	var young := life.animals.duplicate()
	yard.step(Yard.EVERY)
	_go(3.9)
	_check(life.animals.size() == 12 and life.animals.all(func(a: Wildlife.Animal) -> bool: return a.kind == CHICK), "four days a chick is a chick")
	_check(yard.shown(life.animals[0])[4] == 9, "nearly grown (%d of 10)" % yard.shown(life.animals[0])[4])
	_go(0.2)
	for a: Wildlife.Animal in life.animals:
		kinds[a.kind] = kinds.get(a.kind, 0) + 1
	_check(life.animals.size() == 12 and kinds.get(HEN, 0) + kinds.get(ROOSTER, 0) == 12, "then a hen or a rooster: %s" % [kinds])
	_check(young.all(func(a: Wildlife.Animal) -> bool: return a.gone) and life.animals.all(func(a: Wildlife.Animal) -> bool:
		return a.owner == OWNER and a.stay.is_finite() and a.tint == 2 and a.food > 0.0), "its owner's still, where it stayed, of its breed")
	var spec: Dictionary = AiRules.SPECIES[CHICK]
	var hens := 0
	for i in 300:
		var one := _bird(CHICK)
		one.good = 4.0
		yard._grow(one, spec)
		var now: Wildlife.Animal = life.animals[-1]
		hens += 1 if now.kind == HEN else 0
		life._remove(now)
	_check(hens > 165 and hens < 235, "two hens to a rooster (%d of 300)" % hens)


func _test_broods() -> void:
	_yard(Clock.SPRING)
	_roof(40, 40, 56, 56)
	var hen := _bird(HEN)
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	nest.items.add(EGG, 3)
	yard.step(Yard.EVERY)
	_go(3.0)
	_check(hen.brood == null and nest.items.count(EGG) == 6, "without a rooster nothing hatches (%d eggs)" % nest.items.count(EGG))
	var rooster := _bird(ROOSTER, 50.5, 50.5)
	var days := 0.0
	while hen.brood == null and days < 5.0:
		_go(0.05)
		days += 0.05
	_go(0.05)
	var eggs: int = nest.items.count(EGG)
	_check(hen.brood == nest.cell and hen.still and hen.pos.distance_to(Placed.center(nest)) < 0.6, "with one in the yard, in spring, a hen sits down on the eggs (%.2f days)" % days)
	life.update(0.05)
	_go(1.0)
	_check(hen.brood == nest.cell and nest.items.count(EGG) == eggs and yard.shown(hen)[5] in [4, 5], "for a day she sits on them and lays none (%d of 10)" % yard.shown(hen)[5])
	_check(hen.food > 0.0, "and is fed on them")
	nest.items.remove(EGG, eggs - 2)
	# On to the next noon: at night she would lie down to sleep at once.
	clock.day += 1
	clock.time_of_day = 0.45
	_go(0.05)
	_check(hen.brood == null and not hen.still, "the eggs taken, she gets up")
	nest.items.add(EGG, 1)
	days = 0.0
	var who := Keeper.new()
	life.people = [who]
	while life.count(CHICK) == 0 and days < 9.0:
		_go(0.05)
		days += 0.05
	var chicks := life.animals.filter(func(a: Wildlife.Animal) -> bool: return a.kind == CHICK)
	_check(chicks.size() == 3 and hen.brood == null and days >= 2.0, "two days on a clutch, and three hatch (%.2f days)" % days)
	_check(chicks.all(func(a: Wildlife.Animal) -> bool: return a.owner == OWNER and a.stay == hen.stay and a.pos.distance_to(Placed.center(nest)) < 2.0),
		"beside the nest, their owner's")
	_check(who.said.size() == 1 and "Chick" in who.said[0], "their owner is told: %s" % [who.said])
	# In summer only by a fire.
	clock.season = 1
	nest.items.add(EGG, 3)
	hen.good = 0.0
	_go(3.0)
	_check(hen.brood == null, "in summer none sits down")
	var fire: Dictionary = placed.put("core:campfire", Vector3i(52, 2, 52))
	fire.lit = true
	fire.fuel = 1e9
	days = 0.0
	while hen.brood == null and days < 5.0:
		_go(0.05)
		days += 0.05
	_check(hen.brood == nest.cell, "by a burning fire she does (%.2f days)" % days)
	_go(0.5)
	var so_far: float = hen.brooded
	fire.lit = false
	_go(0.5)
	_check(so_far > 0.3 and is_equal_approx(hen.brooded, so_far) and hen.brood != null, "the fire out, the eggs wait for it")
	yard.get_up(hen)
	fire.lit = true
	for i in 5:
		_bird(HEN, 47.5 + i * 0.5, 50.5)
	_go(2.0)
	_check(life.animals.all(func(a: Wildlife.Animal) -> bool: return a.brood == null) and life.animals.size() == 10,
		"where the family would grow past its herd none sits down (%d of 12)" % life.animals.size())
	_check(rooster.brood == null and not rooster.gone, "a rooster never")


## In a coop she sits on the eggs in it, out of sight by day too; one shut in for the night sits on none outside.
func _test_broods_in_coop() -> void:
	_yard(Clock.SPRING)
	var coop: Dictionary = placed.put(COOP, Vector3i(52, 2, 48))
	var nest: Dictionary = placed.put(NEST, Vector3i(44, 2, 48))
	var hen := _bird(HEN)
	var rooster := _bird(ROOSTER, 50.5, 50.5)
	yard.step(Yard.EVERY)
	_go(0.4)
	nest.items.add(EGG, 3)
	_check(hen.coop == coop.cell and rooster.coop == coop.cell, "both in the coop at night")
	_go(0.3)
	_check(hen.brood == null, "with a clutch in the nest outside she sleeps on")
	nest.items.take_all()
	coop.items.take_all()
	hen.good = 0.0
	coop.items.add(EGG, 3)
	var days := 0.0
	while hen.brood == null and days < 5.0:
		_go(0.05)
		days += 0.05
	while clock.time_of_day < 0.4 or clock.time_of_day > 0.6:
		_go(0.05)
	_check(hen.brood == coop.cell and hen.coop == coop.cell and hen.gone and rooster.coop == null and not rooster.gone,
		"on a clutch in the coop she is in it by day too, the rooster out (%.2f days)" % days)
	while life.count(CHICK) == 0 and days < 9.0:
		_go(0.05)
		days += 0.05
	_go(0.05)
	# They come out of it one a look.
	while clock.time_of_day < 0.55 or clock.time_of_day > 0.65:
		_go(0.05)
	_check(life.count(CHICK) == 3 and hen.brood == null and hen.coop == null and not hen.gone and coop.items.count(EGG) < 3,
		"hatched, they and she are out by day (%.2f days)" % days)


## The young are of their parents' breeds, now and then of another.
func _test_breeds() -> void:
	_yard(Clock.SPRING)
	var hen := _bird(HEN, 48.5, 48.5, 1)
	var rooster := _bird(ROOSTER, 50.5, 50.5, 3)
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	var spec: Dictionary = AiRules.SPECIES[HEN]
	var tints := {}
	for i in 100:
		nest.items.add(EGG, 3)
		hen.brood = nest.cell
		yard._hatch(hen, spec, nest)
	for a: Wildlife.Animal in life.animals:
		if a.kind == CHICK:
			tints[a.tint] = tints.get(a.tint, 0) + 1
	var others: int = tints.get(0, 0) + tints.get(2, 0) + tints.get(4, 0)
	_check(life.count(CHICK) == 300 and tints.get(1, 0) > 90 and tints.get(3, 0) > 90 and others > 5 and others < 50 and tints.size() == 5,
		"the young are of the hen's breed or the rooster's, now and then of another: %s" % [tints])
	_check(not rooster.gone, "the parents stay")


## At dusk they go into a coop near while it has room, and come out in the morning the same.
func _test_coop() -> void:
	_yard()
	var coop: Dictionary = placed.put(COOP, Vector3i(52, 2, 48))
	_check(placed.nests == [coop] and Yard.is_coop(coop) and not Items.is_chest(COOP), "a coop set down is among the yard's nests too")
	var hens := [_bird(HEN, 48.5, 48.5), _bird(HEN, 47.5, 48.5), _bird(HEN, 46.5, 48.5)]
	var chick := _bird(CHICK, 46.0, 48.0)
	var ids: Array = hens.map(func(a: Wildlife.Animal) -> int: return a.id)
	var born := []
	var gone := []
	life.born.connect(func(a: Wildlife.Animal) -> void: born.append(a))
	life.gone.connect(func(a: Wildlife.Animal) -> void: gone.append(a))
	yard.step(Yard.EVERY)
	_go(0.45)
	_check(life.housed.size() == 3 and gone.size() == 3 and chick.coop == coop.cell and life.animals.size() == 1,
		"at night two hens and a chick sleep in a coop for two (%d in it)" % life.housed.size())
	var out: Wildlife.Animal = life.animals[0]
	_check(out.still and out.coop == null and not out.rough, "the third where it stands")
	_go(0.1)
	_check(out.rough and Yard.needs(out) == "roof" and is_equal_approx(yard.pace_of(out), Yard.ROUGH_PACE), "past midnight it is marked as wanting a roof, and lays half as much")
	_check(not life.housed.any(func(a: Wildlife.Animal) -> bool: return a.rough), "the others are not")
	_go(0.4)
	_check(life.housed.is_empty() and life.animals.size() == 4 and born.size() == 3 and not out.still, "in the morning they are out")
	_check(hens.map(func(a: Wildlife.Animal) -> int: return a.id) == ids and hens.all(func(a: Wildlife.Animal) -> bool:
		return not a.gone and a.coop == null and life.by_id(a.id) == a and absf(a.pos.y - 2.0 * CELL) < 0.01), "the same ones, on the ground by it")
	_go(1.2)
	_check(coop.items.count(EGG) >= 2, "they lay in it (%d eggs)" % coop.items.count(EGG))
	# Seen, one walks to it first; the coop gone, it is out at once.
	hens[2].stay = Vector3.INF
	_go(0.75)
	hens[0].near = true
	hens[0].pos = Vector3(46.5, 2.0, 48.5) * CELL
	clock.time_of_day = 0.9
	for a: Wildlife.Animal in life.animals:
		a.lived = clock.now()
	yard.step(Yard.EVERY)
	_check(hens[0].coop == null and hens[0].going_to == coop.cell and hens[0].going.is_finite(), "seen, one sets out for the coop")
	clock.time_of_day += 0.001
	hens[0].pos = hens[0].going
	yard.step(Yard.EVERY)
	_check(hens[0].coop == coop.cell and hens[0].gone, "and is in it once it is there")
	coop.items.take_all()
	placed._forget(coop)
	yard.step(Yard.EVERY)
	yard.step(Yard.EVERY)
	yard.step(Yard.EVERY)
	yard.step(Yard.EVERY)
	_check(life.housed.is_empty() and not hens[0].gone, "the coop taken away, they are out at once")


## Without a coop a nest under a roof will do, or any roof over where they stay.
func _test_roof() -> void:
	_yard()
	_roof(54, 46, 58, 50)
	var hen := _bird(HEN)
	yard.step(Yard.EVERY)
	_go(0.6)
	_check(hen.rough and hen.still and life.housed.is_empty(), "with no nest there it sleeps in the open by a shed")
	_go(0.4)
	placed.put(NEST, Vector3i(56, 2, 48))
	_go(0.6)
	_check(not hen.rough and hen.still and yard.roofed(hen.pos), "with a nest under the roof it sleeps by it, and is fine")
	_go(0.4)
	_check(not hen.still, "and is up in the morning")
	hen.stay = Vector3.INF
	_go(0.6)
	_check(not hen.still and not hen.rough, "one that follows its owner does not lie down")


## A beast comes by night for a bird asleep in the open, no fence stops it, and it is once a night.
func _test_beast() -> void:
	_yard()
	var hen := _bird(HEN)
	var other := _bird(HEN, 50.5, 48.5)
	var who := Keeper.new()
	who.position = Vector3(48.5, 2.0, 88.5) * CELL
	life.people = [who]
	yard.step(Yard.EVERY)
	_go(0.45)
	_check(yard.exposed(hen) and yard.comes_for(FOX, HEN) and not yard.comes_for("animals:wolf", HEN) and not yard.comes_for("animals:cat", HEN)
		and not yard.comes_for(FOX, "animals:deer"), "asleep in the open with someone near it may be taken: by a fox, not by a wolf or a cat, and a deer never")
	who.sleeps = true
	_check(not yard.exposed(hen), "not while everyone near sleeps")
	who.sleeps = false
	who.position.z += 60.0
	_check(not yard.exposed(hen), "nor with no one near")
	who.position.z -= 60.0
	var nights := 0
	yard._quiet = -5
	for night in 40:
		yard._raided.clear()
		yard._out.clear()
		clock.time_of_day = 0.9
		var came := false
		for i in 100:
			yard._step_beasts(0.004)
			came = came or not yard._raided.is_empty()
		nights += 1 if came else 0
	_check(nights >= 6 and nights <= 22, "it comes one night in three (%d of 40)" % nights)
	for a: Wildlife.Animal in life.animals.duplicate():
		if a.kind == FOX:
			life._remove(a)
	yard._out.clear()
	yard._quiet = yard._night()
	yard._raided.clear()
	for i in 200:
		yard._step_beasts(0.04)
	_check(yard._raided.is_empty(), "never in the night the world was opened in")
	yard._quiet = -5
	hen.still = true
	other.still = true
	var fox: Wildlife.Animal = null
	for i in 20:
		# This world is small: most places out of sight are past its edge.
		if fox == null:
			fox = yard.call_beast(hen)
	_check(fox != null and fox.kind == FOX and fox.raid == hen and yard._out.has(OWNER)
		and fox.pos.distance_to(who.position) >= Wildlife.NEAR, "a fox comes out, out of sight")
	fox.pos = hen.pos + Vector3(5.0, 0.0, 0.0)
	# A pen round the two: it goes in and out through the fence.
	for i in range(42, 55):
		for cell: Vector3i in [Vector3i(i, 2, 42), Vector3i(i, 2, 54), Vector3i(42, 2, i), Vector3i(54, 2, i)]:
			if placed.at(cell).is_empty():
				placed.put("tools:fence", cell)
	_check(life._floor(AiRules.SPECIES[FOX], 54.5 * CELL, 48.5 * CELL) > 2.0, "a fence stops the others")
	var steps := 0
	life.rng.seed = 3
	while not hen.gone and steps < 600:
		life.update(0.05)
		steps += 1
	_check(hen.gone and not other.gone and fox.raid == null and fox.hurt > 0.0, "it takes the one it came for through a fence (%.1f s)" % (steps * 0.05))
	_check(_lying(FEATHER) == Yard.RAID_SHEDS and who.said.size() == 1 and "Hen" in who.said[0], "leaves feathers, and the owner is told: %s" % [who.said])
	for i in 40:
		life.update(0.05)
	_check(fox.state == "flee" and not other.gone, "and runs off with it")
	yard._step_beasts(0.0)
	_check(yard._out[OWNER].home and is_equal_approx(yard._out[OWNER].left, Yard.RAID_LEAVES), "home")
	for i in 100:
		life.update(0.05)
	_check(not Rect2(42.0 * CELL, 42.0 * CELL, 13.0 * CELL, 13.0 * CELL).has_point(Vector2(fox.pos.x, fox.pos.z)), "out of the pen")
	fox.near = false
	yard._raided[OWNER] = yard._night()
	for i in 60:
		yard._step_beasts(0.01)
	_check(not other.gone and yard._out.is_empty() and fox.gone, "it does not come twice a night, and is gone once out of sight")


## A person near frightens it off, and a roof or the morning ends its visit; wild beasts do not hunt a kept one otherwise.
func _test_frightened() -> void:
	_yard()
	var hen := _bird(HEN)
	var who := Keeper.new()
	who.position = hen.pos + Vector3(1.0, 0.0, 0.0)
	life.people = [who]
	yard.step(Yard.EVERY)
	_go(0.45)
	yard._quiet = -5
	var fox: Wildlife.Animal = life._add(FOX, hen.pos + Vector3(6.0, 0.0, 0.0))
	fox.near = false
	_check(yard.call_beast(hen) == fox, "one about already comes rather than another")
	fox.near = true
	for i in 100:
		life.update(0.05)
	yard._step_beasts(0.001)
	_check(not hen.gone and fox.raid == null, "someone by the bird frightens it off")
	yard._step_beasts(0.0)
	_check(yard._out[OWNER].home and fox.over_fences, "it goes home, over any fence")
	for i in 20:
		yard._step_beasts(0.0)
	_check(yard._out.is_empty() and not fox.gone and not fox.over_fences, "a wild one of the land stays in it")
	who.position.z += 30.0
	life._remove(fox)
	fox = life._add(FOX, hen.pos + Vector3(3.0, 0.0, 0.0))
	fox.hunger = 1.0
	clock.time_of_day = 0.5
	yard.step(Yard.EVERY)
	hen.stay = hen.pos
	for i in 200:
		life.update(0.05)
	_check(not hen.gone and fox.prey == null, "by day a hungry fox lets a kept hen be")


## The heaps of item `id` lying: [where, how many] each.
func _heaps(id: String) -> Array:
	var out := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				out.append([d[1], int(d[3])])
	return out


## Hens in a yard whose species leaves a piece of droppings in `days` well kept days.
func _dunging(days: float) -> void:
	for kind: String in [HEN, ROOSTER]:
		AiRules.SPECIES[kind] = AiRules.SPECIES[kind].merged({"dung": DUNG, "dung_days": days}, true)


## Once a night, after midnight, those of a coop leave the droppings of their days in one heap beside it: on the ground,
## on its level, never among the eggs, on another side where one is taken; a heap holds DUNG_HEAP of them at most.
func _test_dung() -> void:
	_yard()
	_dunging(0.5)
	var coop: Dictionary = placed.put(COOP, Vector3i(52, 2, 48))
	var hens := [_bird(HEN), _bird(ROOSTER, 47.5)]
	yard.step(Yard.EVERY)
	_go(0.45)
	_check(_lying(DUNG) == 0 and hens.all(func(a: Wildlife.Animal) -> bool: return a.dung > 0.8), "by day they leave no droppings (%.2f grown)" % hens[0].dung)
	_go(0.1)
	var heaps := _heaps(DUNG)
	_check(heaps.size() == 1 and heaps[0][1] == 2, "after midnight both leave one in one heap: %s" % [heaps])
	var c := Placed.center(coop)
	var off := Vector2(heaps[0][0].x - c.x, heaps[0][0].z - c.z)
	var half := Placed.size_of(COOP) * 0.5 * CELL
	_check(maxf(absf(off.x), absf(off.y)) > half + 0.1 and off.length() < half * 1.5 + 1.0 and is_equal_approx(heaps[0][0].y, 2.0 * CELL),
		"beside the coop, on the ground: %s off its middle" % off)
	_check(hens[0].dung < 0.2 and hens[0].fouled and coop.items.count(DUNG) == 0, "none of it in the coop")
	_go(1.0)
	heaps = _heaps(DUNG)
	_check(heaps.size() == 1 and heaps[0][1] == 6, "the next night the same heap grows: %s" % [heaps])
	var at: Vector3 = heaps[0][0]
	w.drops.clear()
	w.heap_drop(DUNG, at, Yard.DUNG_HEAP - 1)
	_go(1.0)
	_check(_lying(DUNG) == Yard.DUNG_HEAP and hens[0].dung < 0.5, "a heap holds so many and no more (%d)" % _lying(DUNG))
	w.drops.clear()
	_check(not placed.put("tools:chest", Vector3i(floori(at.x / CELL), 2, floori(at.z / CELL))).is_empty(), "with a thing set down there")
	_go(1.0)
	heaps = _heaps(DUNG)
	_check(heaps.size() == 1 and heaps[0][0].distance_to(at) > 0.5, "the heap lies on another side of the coop")
	hens[0].food = 0.0
	feeder.items.remove(FOOD, 60)
	var had: float = hens[0].dung
	_go(0.4)
	_check(is_equal_approx(hens[0].dung, had), "a hungry one leaves nothing")
	_dunging(0.5)
	AiRules.SPECIES[HEN].dung = ""
	AiRules.SPECIES[ROOSTER].dung = "test:no_such_thing"
	w.drops.clear()
	_go(1.0)
	_check(_lying(DUNG) == 0 and _lying("test:no_such_thing") == 0, "nor does a species that has none, or whose bundle is off")
	AiRules.SPECIES[HEN].dung = ""
	AiRules.SPECIES[ROOSTER].dung = ""


## With no coop they lie where each one sleeps; one on its eggs in a nest keeps hers till she is up.
func _test_dung_in_the_open() -> void:
	_yard(Clock.SPRING)
	_dunging(0.5)
	var hen := _bird(HEN)
	var other := _bird(ROOSTER, 54.5)
	yard.step(Yard.EVERY)
	_go(0.55)
	var heaps := _heaps(DUNG)
	_check(heaps.size() == 2 and heaps.all(func(h: Array) -> bool: return h[0].distance_to(hen.pos) < 0.1 or h[0].distance_to(other.pos) < 0.1),
		"with no coop each leaves them where it lies: %s" % [heaps])
	w.drops.clear()
	var nest: Dictionary = placed.put(NEST, Vector3i(52, 2, 48))
	nest.items.add(EGG, 3)
	hen.brood = nest.cell
	hen.dung = 2.5
	_go(1.0)
	_check(hen.brood != null and _heaps(DUNG).size() == 1 and hen.dung == 2.5, "one on her eggs leaves none on them")
	yard.get_up(hen)
	hen.pos = Vector3(46.5, 2.0, 46.5) * CELL
	nest.items.remove(EGG, 3)
	yard.step(Yard.EVERY)
	_check(is_equal_approx(hen.dung, 0.5), "but once she is up")
	AiRules.SPECIES[HEN].dung = ""
	AiRules.SPECIES[ROOSTER].dung = ""


## Far from everyone they wait, no more of them than would lie yet (the item's `lies_days`), and lie by the coop at the first
## look once someone keeps the land, by day too; a save keeps them.
func _test_dung_far_off() -> void:
	_yard()
	_dunging(2.0)
	placed.put(COOP, Vector3i(52, 2, 48))
	var hen := _bird(HEN)
	yard.step(Yard.EVERY)
	var land: Dictionary = w.chunks.duplicate()
	w.chunks.clear()
	_go(30.0, 0.25)
	var most := int(Items.get_item(DUNG).lies_days / 2.0)
	_check(_lying(DUNG) == 0 and int(hen.dung) == most, "on land no one keeps they wait, no more than would lie yet (%.2f)" % hen.dung)
	var saved: Variant = JSON.parse_string(JSON.stringify(life.tamed_list()))
	_check(is_equal_approx(saved[0].dung, hen.dung), "a save keeps how many")
	w.chunks = land
	# The world keeps the last chunk asked for (chunk_at): another one, so it is looked up anew.
	w.chunk_at(0, 0)
	yard.step(Yard.EVERY)
	_check(_heaps(DUNG).size() == 1 and _lying(DUNG) == most and hen.dung < 1.0, "and lie by the coop once someone is near (%d)" % _lying(DUNG))
	var again := Wildlife.new()
	again.world = w
	again.clock = clock
	again.start(1)
	saved[0].dung = -3
	again.add_tamed(saved)
	_check((again.animals + again.housed)[0].dung == 0.0, "a spoilt number of a save is none")
	AiRules.SPECIES[HEN].dung = ""
	AiRules.SPECIES[ROOSTER].dung = ""


func _test_saved() -> void:
	_yard(Clock.SPRING)
	var coop: Dictionary = placed.put(COOP, Vector3i(52, 2, 48))
	var nest: Dictionary = placed.put(NEST, Vector3i(44, 2, 48))
	var sitting := _bird(HEN, 46.5, 48.5, 1)
	sitting.brood = nest.cell
	sitting.brooded = 1.25
	sitting.rough = true
	sitting.due = true
	sitting.good = 7.5
	sitting.hungry = 2.5
	sitting.dung = 1.5
	var asleep := _bird(HEN, 48.5, 48.5, 4)
	life.house(asleep, coop.cell)
	var saved: Variant = JSON.parse_string(JSON.stringify(life.tamed_list()))
	_check(saved.size() == 2, "a save keeps the ones in the coop too")
	var again := Wildlife.new()
	again.world = w
	again.clock = clock
	again.start(1)
	again.add_tamed(saved)
	var tame := again.animals.filter(func(a: Wildlife.Animal) -> bool: return a.owner >= 0)
	_check(tame.size() == 1 and tame[0].brood == nest.cell and is_equal_approx(tame[0].brooded, 1.25) and tame[0].rough and tame[0].due
		and is_equal_approx(tame[0].good, 7.5) and is_equal_approx(tame[0].hungry, 2.5) and is_equal_approx(tame[0].dung, 1.5) and tame[0].tint == 1,
		"one on its eggs sits on them still, as far as it was")
	_check(again.housed.size() == 1 and again.housed[0].coop == coop.cell and again.housed[0].gone and again.housed[0].tint == 4 and again.housed[0].owner == OWNER,
		"one in the coop is in it")
	yard.wildlife = again
	clock.time_of_day = 0.5
	yard.step(Yard.EVERY)
	_check(again.housed.is_empty() and again.animals.size() == 2 and again.animals.all(func(a: Wildlife.Animal) -> bool: return not a.gone), "and comes out in the morning")
	saved[0].brood = [1, 2]
	saved[1].coop = "there"
	saved[0].good = -5.0
	again.add_tamed(saved)
	_check(again.animals.size() == 4 and again.animals[2].brood == null and again.animals[2].good == 0.0 and again.animals[3].coop == null,
		"a spoilt record of one does not break the yard")
