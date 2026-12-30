extends "res://tests/unit/beasts/raven_test.gd"
## The gardens (Gardens, WildlifeGarden; decision 401): who comes to what people planted, of what colour, how many, in which
## season; how guests live, that nobody hurts them, what they are good for; what a save keeps.

const Gardens := preload("res://src/shared/game/beasts/gardens.gd")

const BUTTERFLY := "animals:butterfly"
const HEDGEHOG := "animals:hedgehog"
const TIT := "animals:tit"
const BULLFINCH := "animals:bullfinch"
const MOUSE := "animals:mouse"
const RED := "plants:sown_flowers_red"
const BLUE := "plants:sown_flowers_blue"
const SUNFLOWER := "plants:sunflower"


class Seer extends Master:
	var view_half := Vector2(5, 5)


func run() -> void:
	_test_flowers()
	_test_bushes()
	_test_wild_land()
	_test_roof()
	_test_seasons()
	_test_most()
	_test_lives()
	_test_together()
	_test_unhurt()
	_test_net()
	_test_mice()
	_test_crossing()
	_test_dug_up()
	_test_garden_saved()


## A flat world with nobody in it but one person in the middle: [the gardens, null, the person, the life, the clock].
func _garden() -> Array:
	var made := _made(96)
	var life: Wildlife = made[3]
	life._remove(made[1])
	life.density = 0.0
	life._started = true
	var who := Seer.new()
	who.position = made[2].position
	life.people = [who]
	var all := Gardens.new()
	all.world = life.world
	all.clock = made[4]
	all.wildlife = life
	all.players = [who]
	return [all, null, who, life, made[4]]


static func _by(x: int, z: int, y := 1) -> Vector3i:
	return Vector3i(48 + x, y, 48 + z)


## `n` ripe plants of `crop` in rows of four from `x`, `z` on.
func _sow(made: Array, crop: String, n: int, x: int, z: int) -> void:
	for i in n:
		made[0].world.set_field(_by(x + i % 4, z + i / 4), [crop, 100.0, 0.0])


func _plant(made: Array, bush: String, n: int, x: int, z: int, by_hand := true) -> void:
	for i in n:
		var cell := _by(x + i % 3 * 2, z + i / 3 * 2, 2)
		made[0].world.add_bush(cell, Bushes.TYPES.find_custom(func(b: Dictionary) -> bool: return b.id == bush))
		if by_hand:
			made[0].note_planted(cell)


## `days` go by, half a minute of steps for each half of one.
func _days(made: Array, days: float) -> void:
	for i in ceili(days * 2.0):
		made[4].day += i % 2
		made[4].time_of_day = 0.5
		for k in 60:
			made[0].step(0.5)


func _guests(made: Array, kind: String) -> Array:
	return made[3].animals.filter(func(a) -> bool: return a.kind == kind and Wildlife.is_guest(a))


func _test_flowers() -> void:
	var made := _garden()
	_sow(made, RED, 6, 2, 2)
	_days(made, 6.0)
	_check(made[0].gardens.size() == 1, "one garden is found: %d" % made[0].gardens.size())
	var flown := _guests(made, BUTTERFLY)
	_check(flown.size() == 2, "a butterfly for three flowers: %d" % flown.size())
	var red := Gardens.look_for(BUTTERFLY, "plants/" + RED)
	var blue := Gardens.look_for(BUTTERFLY, "plants/" + BLUE)
	_check(red >= 0 and blue >= 0 and red != blue, "red and blue flowers have butterflies of their own")
	_check(flown.all(func(a) -> bool: return a.tint == red), "all of the colour of the flowers")
	_check(_guests(made, HEDGEHOG).is_empty() and _guests(made, TIT).is_empty(), "nobody who does not like flowers")
	var told: Array = made[2].heard.filter(func(l: String) -> bool: return l.contains("garden_new_guest") and l.contains("butterfly"))
	_check(told.size() == 1, "the new kind is told of once: %s" % [made[2].heard])


func _test_bushes() -> void:
	var made := _garden()
	_plant(made, "plants:raspberry", 6, 2, 2)
	_days(made, 8.0)
	_check(_guests(made, TIT).size() >= 1, "tits come to berry bushes: %d" % _guests(made, TIT).size())
	_check(_guests(made, HEDGEHOG).size() == 1, "and a hedgehog: %d" % _guests(made, HEDGEHOG).size())
	_check(made[3]._count_near(TIT, made[2].position) == 0, "they are none of the land's own")


## Bushes nobody planted are no garden; by flowers of people's they are a part of one.
func _test_wild_land() -> void:
	var made := _garden()
	_plant(made, "plants:raspberry", 6, 2, 2, false)
	_days(made, 4.0)
	_check(made[0].gardens.is_empty(), "wild bushes alone are no garden")
	_sow(made, RED, 1, 1, 1)
	_days(made, 8.0)
	_check(_guests(made, TIT).size() == 2, "a flower planted among them makes one: %d" % _guests(made, TIT).size())


func _test_roof() -> void:
	var made := _garden()
	_sow(made, RED, 8, 2, 2)
	for x in 6:
		for z in 4:
			var c := _by(1 + x, 1 + z, 6)
			made[0].world.set_cell(c.x, c.y, c.z, Mat.STONE)
	_days(made, 4.0)
	_check(made[0].gardens.is_empty(), "under a roof there is no garden")


func _test_seasons() -> void:
	var made := _garden()
	_plant(made, "plants:viburnum", 6, 2, 2)
	_sow(made, RED, 6, -4, -4)
	_days(made, 8.0)
	_check(_guests(made, BULLFINCH).is_empty(), "no bullfinch in summer")
	made[4].season = Clock.WINTER
	_days(made, 8.0)
	_check(_guests(made, BULLFINCH).size() >= 1, "in winter they come to the viburnum: %d" % _guests(made, BULLFINCH).size())
	_check(made[0].gardens[0].guests.get(BUTTERFLY, []).is_empty(), "and no butterfly lives there")


## The more varied, the more guests, and never more than MOST.
func _test_most() -> void:
	var made := _garden()
	_sow(made, RED, 40, 2, 2)
	_days(made, 1.0)
	var g: Dictionary = made[0].gardens[0]
	var sum := func() -> int: return made[0].wants(g).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	_check(sum.call() == Gardens.PLAIN + 1, "one sort of flowers has few guests: %d" % sum.call())
	for id: String in [BLUE, SUNFLOWER]:
		_sow(made, id, 8, -6, 2 if id == BLUE else 5)
	_plant(made, "plants:raspberry", 6, 2, -8)
	_plant(made, "plants:viburnum", 6, -8, -8)
	_plant(made, "plants:rosehip", 6, -8, -3)
	made[0]._measure(g)
	var varied: int = sum.call()
	_check(varied > Gardens.PLAIN + 3 and varied <= Gardens.MOST, "a varied one has more: %d" % varied)
	_check(made[0].wants(g).size() >= 4, "of many kinds: %s" % [made[0].wants(g)])


## A bird goes from one plant to another and sits on it; a hedgehog keeps to its bushes and sleeps by one.
func _test_lives() -> void:
	var made := _garden()
	_sow(made, SUNFLOWER, 12, 2, 2)
	_days(made, 8.0)
	var birds := _guests(made, TIT)
	_check(not birds.is_empty(), "tits come to sunflowers")
	if birds.is_empty():
		return
	var a: Wildlife.Animal = birds[0]
	var seen := {}
	made[2].position.x -= 10.0
	_live(made, 90.0, func() -> void:
		if a.perched and not a.flying:
			seen[Vector3i((a.pos * 10.0).round())] = a.pos)
	_check(seen.size() >= 3, "it sat on several: %d" % seen.size())
	var spots: Array = Gardens.spots_for(a.garden, TIT, a.tint)
	_check(seen.values().all(func(p: Vector3) -> bool: return spots.any(func(s: Vector3) -> bool: return s.distance_to(p) < 0.5)), "each time on a sunflower's head: %s" % [seen.values()])
	made = _garden()
	_plant(made, "plants:raspberry", 6, 2, 2)
	_days(made, 8.0)
	var hogs := _guests(made, HEDGEHOG)
	_check(hogs.size() == 1, "a hedgehog lives there")
	if hogs.is_empty():
		return
	var middle := Vector3(made[0].gardens[0].cell) * WorldData.CELL
	made[2].position.x -= 10.0
	made[4].time_of_day = 0.95
	_live(made, 60.0)
	var far := [0.0]
	var from: Vector3 = hogs[0].pos
	var gone := [0.0]
	_live(made, 90.0, func() -> void:
		far[0] = maxf(far[0], Vector2(hogs[0].pos.x - middle.x, hogs[0].pos.z - middle.z).length())
		gone[0] = maxf(gone[0], hogs[0].pos.distance_to(from)))
	_check(gone[0] > 1.0, "by night it goes about (%.1f)" % gone[0])
	_check(far[0] < Gardens.REACH * WorldData.CELL + 2.0, "in its garden (%.1f)" % far[0])
	made[4].time_of_day = 0.5
	_live(made, 60.0)
	_check(hogs[0].state == "rest", "by day it sleeps: %s" % hogs[0].state)


## The guests of one garden do not fear each other, and no two sit on one plant.
func _test_together() -> void:
	var made := _garden()
	_plant(made, "plants:raspberry", 9, 2, 2)
	_sow(made, SUNFLOWER, 8, -4, 2)
	_days(made, 12.0)
	made[2].position.x -= 12.0
	_live(made, 40.0)
	var fled := {}
	var crowded := [0]
	_live(made, 40.0, func() -> void:
		var all: Array = made[3].animals.filter(func(a) -> bool: return Wildlife.is_guest(a))
		for a in all:
			if a.state == "flee":
				fled[a.kind + " from " + a.cause] = true
			for b in all:
				if a.id < b.id and a.perched and b.perched and a.pos.distance_to(b.pos) < 0.2:
					crowded[0] += 1)
	_check(made[3].animals.size() >= 4, "several live there: %d" % made[3].animals.size())
	_check(fled.is_empty(), "nobody flees another: %s" % [fled.keys()])
	_check(crowded[0] < 20, "they do not sit in one heap: %d" % crowded[0])


func _test_unhurt() -> void:
	var made := _garden()
	_plant(made, "plants:raspberry", 6, 2, 2)
	_days(made, 8.0)
	made[4].time_of_day = 0.95
	var hog: Wildlife.Animal = _guests(made, HEDGEHOG)[0]
	for i in 6:
		_check(not made[3].hurt(hog, 5, made[2].position), "a blow does not kill it")
	_check(not hog.gone and hog.state == "freeze", "it curls up: %s" % hog.state)
	var bird: Wildlife.Animal = _guests(made, TIT)[0]
	made[3].hurt(bird, 5, made[2].position)
	_live(made, 1.0)
	_check(not bird.gone and bird.flying, "a bird flies off")
	_check(made[3]._kept_one(hog) and made[3]._kept_one(bird), "no beast hunts them")


func _test_net() -> void:
	var made := _garden()
	_sow(made, RED, 3, 2, 2)
	_days(made, 6.0)
	var flown := _guests(made, BUTTERFLY)
	_check(flown.size() == 1, "one butterfly lives there")
	if flown.is_empty():
		return
	made[3].take(flown[0])
	_check(flown[0].gone and made[0].gardens[0].guests.is_empty(), "a net takes it out of the garden")
	_days(made, 6.0)
	_check(_guests(made, BUTTERFLY).size() == 1, "another comes in its place")


func _test_mice() -> void:
	var made := _garden()
	_plant(made, "plants:raspberry", 6, 2, 2)
	_days(made, 8.0)
	made[4].time_of_day = 0.95
	var hog: Wildlife.Animal = _guests(made, HEDGEHOG)[0]
	made[2].position.x -= 10.0
	_live(made, 60.0)
	var mouse: Wildlife.Animal = made[3]._add(MOUSE, hog.pos + Vector3(3.0, 0.0, 0.0))
	_live(made, 40.0)
	_check(mouse.gone, "the hedgehog catches a mouse near it")


func _test_crossing() -> void:
	var made := _garden()
	_sow(made, RED, 6, 2, 2)
	_check(is_equal_approx(made[0].crossing(_by(2, 2)), 1.0), "no garden, no help")
	_days(made, 6.0)
	_check(is_equal_approx(made[0].crossing(_by(2, 2)), 2.0), "butterflies make the flowers cross twice as often")
	_check(is_equal_approx(made[0].crossing(_by(40, 40)), 1.0), "and nowhere else")


func _test_dug_up() -> void:
	var made := _garden()
	_sow(made, RED, 6, 2, 2)
	_days(made, 6.0)
	var flown := _guests(made, BUTTERFLY)
	for i in 6:
		made[0].world.set_field(_by(2 + i % 4, 2 + i / 4), null)
	_days(made, 1.0)
	_check(made[0].gardens.is_empty(), "with the flowers dug up the garden is no more")
	_check(flown.all(func(a) -> bool: return not Wildlife.is_guest(a)), "and nobody lives in it")
	made[2].position.x += 30.0
	_days(made, 1.0)
	_check(flown.all(func(a) -> bool: return a.gone), "they are gone once nobody sees them")


func _test_garden_saved() -> void:
	var made := _garden()
	_sow(made, RED, 6, 2, 2)
	_plant(made, "plants:raspberry", 6, -6, -6)
	_days(made, 8.0)
	var saved: Variant = JSON.parse_string(JSON.stringify(made[0].to_saved()))
	var again := Gardens.new()
	again.world = made[0].world
	again.from_saved(saved)
	_check(JSON.stringify(again.to_saved()) == JSON.stringify(made[0].to_saved()), "a save keeps the gardens")
	_check(again.planted.size() == 6 and not again.gardens.is_empty() and again.gardens[0].guests.has(BUTTERFLY), "with their guests and bushes")
	for bad: Variant in [null, 3, [], {"gardens": 4, "planted": {}}, {"gardens": [1, {}, {"cell": [1, 2]}, {"cell": [1, 2, 3], "at": "x"}], "planted": [1, [2], ["a", 1, 2]]},
			{"gardens": [{"cell": [1, 2, 3], "at": 1.0, "guests": {"animals:nobody": [1], BUTTERFLY: ["x", 900, -4]}, "known": [4, "z"]}]}]:
		again.from_saved(bad)
	_check(again.gardens.size() == 1 and again.gardens[0].guests.keys() == [BUTTERFLY], "what is wrong in one is left out: %s" % [again.gardens])
