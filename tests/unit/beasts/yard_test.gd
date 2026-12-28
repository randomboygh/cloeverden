extends "res://tests/unit/test_case.gd"
## The yard (Yard, backlog 2х.10): a kept tame animal finds its food on grass outside winter,
## eats out of a feeder near where it stays and drinks out of a waterer or open water by the days
## of the game, also on ground not in memory; hungry it gives nothing and lives on; one the
## players see walks to its feeder first; a stroke makes what it gives grow faster; its owner's
## team tends it, a stranger only on the owner's land by the right «animals»; a save keeps it,
## and one from before the yard loads.

const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")

const KIND := "animals:rabbit"
const FOOD := "plants:carrot"
const OWNER := 5


class Keeper extends Who:
	var id := OWNER


func run() -> void:
	_test_grazing()
	_test_feeder()
	_test_water()
	_test_far()
	_test_comes()
	_test_stroke()
	_test_rights()
	_test_saved()


## A flat world of `top` with a yard on it and one tame `KIND` told to stay in its middle, in
## `season`: [the yard, the animal, the things, the clock].
func _yard(top := Mat.STONE, season := 1) -> Array:
	var w := WorldData.new(24, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, top)
	var clock := Clock.new()
	clock.season = season
	clock.time_of_day = 0.5
	var life := Wildlife.new()
	life.world = w
	life.clock = clock
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	life.respawn_timer = -INF
	var placed := _placed(w)
	var yard := Yard.new()
	yard.world = w
	yard.placed = placed
	yard.clock = clock
	yard.wildlife = life
	return [yard, _tame(life, Vector3(24.5, 2.0, 24.5) * WorldData.CELL), placed, clock]


func _tame(life: Wildlife, at: Vector3) -> Wildlife.Animal:
	var a := life._add(KIND, at)
	a.owner = OWNER
	a.stay = at
	a.near = false
	a.shorn_at = life.clock.now()
	return a


## Runs `call` with the fields `more` on the species of the test.
func _as(more: Dictionary, call: Callable) -> void:
	var was: Dictionary = AiRules.SPECIES[KIND]
	AiRules.SPECIES[KIND] = was.merged(more, true)
	call.call()
	AiRules.SPECIES[KIND] = was


func _test_grazing() -> void:
	var spec: Dictionary = AiRules.SPECIES[KIND]
	_check(spec.eats > 0.0 and spec.grazes == 1.0, "a hare is kept in a yard and feeds itself on grass")
	var made := _yard(Mat.GRASS)
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	made[3].day += 3
	yard.live(a, 3.0)
	_check(a.pasture == 1.0 and is_equal_approx(a.food, 1.0) and yard.needs(a) == "", "on a meadow in summer a hare is never hungry")
	_check(made[3].now() - a.shorn_at >= 2.99, "and its fluff grows all that time")
	made = _yard(Mat.GRASS, 3)
	made[0].live(made[1], 3.0)
	_check(made[1].food == 0.0 and made[0].needs(made[1]) == "food", "in winter it finds nothing under the snow and is hungry")
	made = _yard(Mat.STONE)
	made[0].live(made[1], 3.0)
	_check(made[1].food == 0.0 and not made[1].gone, "nor on bare stone; hungry for days, it lives on")


func _test_feeder() -> void:
	var made := _yard()
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	var e: Dictionary = made[2].put("animals:feeder", Vector3i(27, 2, 24))
	_check(made[2].feeders.has(e) and Yard.is_feeder(e) and not Items.is_chest(e.item), "a feeder set down is in the feeders' list and no plain chest")
	var far: Dictionary = made[2].put("animals:feeder", Vector3i(42, 2, 24))
	far.items.add(FOOD, 5)
	e.items.add("resources:branch", 2)
	made[3].day += 4
	yard.live(a, 4.0)
	_check(a.food == 0.0 and far.items.count(FOOD) == 5 and e.items.count("resources:branch") == 2,
		"it eats nothing out of a feeder too far, nor what is not its food")
	_check(made[3].now() - a.shorn_at < 1.01, "hungry, its fluff grew only the day it had food for (%.2f)" % (made[3].now() - a.shorn_at))
	e.items.add(FOOD, 10)
	a.shorn_at = made[3].now()
	made[3].day += 4
	yard.live(a, 4.0)
	_check(e.items.count(FOOD) in [5, 6] and a.food > 0.0, "with its food in the feeder near it eats a carrot a day (%d left of 10)" % e.items.count(FOOD))
	_check(made[3].now() - a.shorn_at > 3.7, "and its fluff grows")
	_check(made[3].now() - a.fed_at < 4.01, "what it eats there counts for a young one")


func _test_water() -> void:
	_as({"drinks": 20.0, "grazes": 1.0}, func() -> void:
		var made := _yard(Mat.GRASS)
		var yard = made[0]
		var a: Wildlife.Animal = made[1]
		yard.live(a, 2.0)
		_check(a.drink == 0.0 and yard.needs(a) == "water" and yard.pace_of(a) == 0.0, "with no water near it is thirsty and gives nothing")
		var e: Dictionary = made[2].put("animals:waterer", Vector3i(24, 2, 27))
		var drunk := []
		yard.drunk.connect(func(t: Dictionary) -> void: drunk.append(t))
		e.water = 60.0
		yard.live(a, 2.0)
		_check(a.drink > 0.0 and e.water < 25.0 and e.water >= 0.0 and not drunk.is_empty(),
			"it drinks about 20 a day out of a waterer near (%.0f left of 60)" % e.water)
		yard.live(a, 3.0)
		_check(e.water >= 0.0 and a.drink == 0.0, "till it is empty")
		var w: WorldData = made[0].world
		for z in range(26, 30):
			for x in range(26, 30):
				w.set_cell(x, 1, z, Mat.WATER)
		a.land_at = -INF
		yard.live(a, 3.0)
		_check(a.by_water and a.drink > 0.0, "by a pond it needs no waterer")
		var who := Who.new()
		who.position = Vector3(24.5, 2.0, 26.0) * WorldData.CELL
		who.item = "tools:bucket_full"
		who.inventory.add("tools:bucket_full", 1)
		_check(Placed.takes_water(e) and made[2].draw_water(who, e) and e.water == Items.get_item(e.item).rain_water,
			"a bucket of water poured into a waterer fills it"))


## On ground not in memory the yard lives on as it was last seen, out of its feeder.
func _test_far() -> void:
	var made := _yard()
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	var e: Dictionary = made[2].put("animals:feeder", Vector3i(27, 2, 24))
	e.items.add(FOOD, 5)
	yard.step(Yard.EVERY)
	made[0].world.chunks.clear()
	made[3].day += 3
	yard.step(Yard.EVERY)
	_check(e.items.count(FOOD) < 5 and a.food > 0.0, "a yard far from everyone goes on eating by the days gone by (%d left of 5)" % e.items.count(FOOD))
	var told := []
	yard.changed.connect(func(b) -> void: told.append(b))
	yard.step(Yard.EVERY)
	_check(told.is_empty(), "nothing is told while nothing changes")


## One the players see walks to its feeder before it eats.
func _test_comes() -> void:
	var made := _yard()
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	var life: Wildlife = yard.wildlife
	a.near = true
	a.food = 0.4
	var e: Dictionary = made[2].put("animals:feeder", Vector3i(29, 2, 24))
	e.items.add(FOOD, 5)
	yard.live(a, 0.001)
	_check(e.items.count(FOOD) == 5 and a.going.is_finite(), "seen, a hungry one sets out for the feeder")
	var from: float = Vector2(a.pos.x - a.going.x, a.pos.z - a.going.z).length()
	var steps := 0
	while a.going.is_finite() and steps < 200:
		for i in 20:
			life.update(0.05)
		yard.live(a, 0.0005)
		steps += 1
	_check(e.items.count(FOOD) == 4 and a.food > 1.0 - 0.2 and a.going_left > 0.0, "it eats once it is there (%.1f units, %d looks)" % [from, steps])


func _test_stroke() -> void:
	var made := _yard(Mat.GRASS)
	var yard = made[0]
	var a: Wildlife.Animal = made[1]
	var actions := WorldActions.new(yard.world, made[3], Rules.new())
	actions.wildlife = yard.wildlife
	actions.yard = yard
	var who := Keeper.new()
	who.position = a.pos + Vector3(0.0, 0.0, 0.8)
	_check(actions.front_kind(who) == "stroke", "the free hand strokes a kept one first")
	actions.act_in_front(who, 24)
	_check(is_equal_approx(yard.pace_of(a), Yard.STROKED_PACE), "stroked, what it gives grows faster")
	_check(actions.front_kind(who) == "follow", "then it tells it to follow")
	made[3].day += 1
	yard.live(a, 1.0)
	_check(yard.pace_of(a) == 1.0 and actions.front_kind(who) == "stroke", "a day later it may be stroked again")
	who.item = FOOD
	who.inventory.add(FOOD, 2)
	a.food = 0.0
	actions.act_in_front(who, 24)
	_check(a.food == 1.0 and who.inventory.count(FOOD) == 1, "a carrot out of the hand feeds it for a day")


## Who tends a tame one: its owner's team anywhere, a stranger only on the owner's land and only as
## the owner lets; neither the stranger nor one let to touch the animals strikes it.
func _test_rights() -> void:
	var made := _yard(Mat.GRASS)
	var a: Wildlife.Animal = made[1]
	var actions := WorldActions.new(made[0].world, made[3], Rules.new())
	actions.wildlife = made[0].wildlife
	actions.yard = made[0]
	actions.territory = Territory.new()
	actions.territory.rules = Rules.new()
	var teams := Teams.new()
	actions.territory.teams = teams
	a.health = 4
	var mate := Keeper.new()
	mate.id = 6
	mate.position = a.pos + Vector3(0.0, 0.0, 0.8)
	_check(actions.tended(mate) == null, "another's tame one is not tended")
	mate.item = FOOD
	_check(actions.tended(mate) == null, "nor fed by a stranger, to be tamed anew")
	actions.territory.add_claim(OWNER, {"cell": Vector3i(24, 2, 24)}, "Owner")
	_check(actions.tended(mate) == null, "nor on its owner's land, unless the owner lets")
	actions.territory.set_rights(OWNER, Territory.TEAM_DEFAULT, 1 << Territory.ACTIONS.find("animals"))
	_check(actions.tended(mate) == a, "where the owner lets others touch the animals, a stranger feeds them")
	mate.item = ""
	a.stroked_at = made[3].now()
	_check(actions.tend_kind(mate) == "", "but does not call them away")
	mate.item = "tools:flint_knife"
	actions.strike(mate)
	_check(a.health == 4 and not a.gone, "nor strikes them")
	teams.invite(OWNER, "Owner", 6, 0.0)
	teams.accept(6, "Mate", OWNER, 1.0)
	mate.item = ""
	_check(actions.keeps(mate, a) and actions.tend_kind(mate) == "follow", "one of the owner's team tends it as their own")


func _test_saved() -> void:
	var made := _yard(Mat.GRASS)
	var a: Wildlife.Animal = made[1]
	a.food = 0.3
	a.drink = 0.7
	a.stroked_at = 2.5
	a.pasture = 0.5
	a.by_water = true
	var saved: Variant = JSON.parse_string(JSON.stringify(made[0].wildlife.tamed_list()))
	var again := Wildlife.new()
	again.world = made[0].world
	again.clock = made[3]
	again.start(1)
	again.add_tamed(saved)
	var b: Wildlife.Animal = again.animals[-1]
	_check(b.owner == OWNER and is_equal_approx(b.food, 0.3) and is_equal_approx(b.drink, 0.7) and is_equal_approx(b.stroked_at, 2.5)
		and is_equal_approx(b.pasture, 0.5) and b.by_water, "a save keeps how a kept one is fed, watered, stroked and what land it lives off")
	for key: String in ["food", "drink", "stroked", "land"]:
		saved[0].erase(key)
	again.add_tamed(saved)
	b = again.animals[-1]
	_check(b.food == 1.0 and b.drink == 1.0, "one of a save from before the yard comes back full")
	saved[0].merge({"food": -3.0, "drink": 1e9, "land": [1]}, true)
	again.add_tamed(saved)
	b = again.animals[-1]
	_check(b.food == 0.0 and b.drink <= 100.0 and b.pasture == 0.0, "a spoilt record of one does not break the yard")
