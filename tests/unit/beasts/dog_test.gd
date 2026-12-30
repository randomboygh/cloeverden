extends "res://tests/unit/beasts/raven_test.gd"
## The dog raised from a wolf's pup (WildlifeDog; decision 375): the pup is taken up at its home and the pack goes for who took it;
## the dog goes with its owner, bites the beasts it dares and draws the heavier ones off them, guards the yard, barks at
## strangers, lies beaten and gets up, leads to a beast, brings the kill; a save keeps its wounds; a client draws its prey.

const Dogs := preload("res://src/shared/game/beasts/dogs.gd")

const DOG := "animals:dog"
const PUP := "animals:dog_pup"
const FOX := "animals:fox"
const BEAR := "animals:bear"
const RABBIT := "animals:rabbit"
const LIVE := "animals:live_pup"


func run() -> void:
	_test_pup()
	_test_heels()
	_test_through_gate()
	_test_fox()
	_test_wolf()
	_test_bear()
	_test_guards()
	_test_strangers()
	_test_beaten()
	_test_searches()
	_test_fetches()
	_test_kept()
	_test_dog_saved()
	_test_frightens()
	_test_grows()


## A tame dog by its owner in the middle of a flat world: as _made, the second a dog. `barks` of the life's `barked` go to the last.
func _dog_made(size := 160) -> Array:
	var made := _made(size)
	var life: Wildlife = made[3]
	life._remove(made[1])
	life.density = 0.0
	var who: Master = made[2]
	made[1] = _tame_dog(life, who.position + Vector3(1.5, 0.0, 0.0))
	var barks := []
	life.barked.connect(func(a, beast) -> void: barks.append([a, beast]))
	made.append(barks)
	return made


func _tame_dog(life: Wildlife, at: Vector3, kind := DOG) -> Wildlife.Animal:
	var a := life._add(kind, at, 0)
	a.owner = OWNER
	a.food = 1.0
	a.near = true
	a.away = 0.0
	return a


func _wild(life: Wildlife, kind: String, at: Vector3) -> Wildlife.Animal:
	var a := life._add(kind, at)
	a.near = true
	a.away = 0.0
	a.hunger = 0.0
	return a


## The pup at its mother's: into the bag as a pup of its coat, the pack after who took it; let out it is theirs.
func _test_pup() -> void:
	var made := _made()
	var life: Wildlife = made[3]
	life._remove(made[1])
	var who: Master = made[2]
	var dam := _wild(life, WOLF, who.position + Vector3(3.0, 0.0, 0.0))
	var mate := _wild(life, WOLF, who.position + Vector3(4.0, 0.0, 0.0))
	mate.lead = dam
	dam.tint = 2
	var pup: Wildlife.Animal = life.bear(dam, "animals:wolf_pup")
	pup.near = true
	var actions := WorldActions.new(life.world, made[4], Rules.new())
	actions.wildlife = life
	pup.pos = who.position + Vector3(6.0, 0.0, 0.0)
	_check(actions.tend_kind(who) != "cub", "one out of reach is not taken")
	pup.pos = who.position + Vector3(0.6, 0.0, 0.0)
	_check(actions.tend_kind(who) == "cub", "a wolf's pup within reach can be taken up")
	var done := actions.tend(who)
	_check(not done.is_empty() and pup.gone and who.inventory.count(LIVE) == 1, "it is in the bag")
	_check(dam.litter.is_empty() and dam.foe == who and mate.foe == who, "and both wolves go for who took it")
	var text := ""
	for slot in who.inventory.slots:
		if slot != null and slot[0] == LIVE:
			text = Inventory.text_of(slot)
	var tint := WorldActions.breed_carried(PUP, text)
	_check(tint >= 0 and tint % 4 == 2, "of its own coat, whatever its look: %d" % tint)
	life._remove(dam)
	life._remove(mate)
	who.item = LIVE
	actions.tend(who)
	var mine := life.animals.filter(func(a) -> bool: return a.kind == PUP)
	_check(mine.size() == 1 and mine[0].owner == OWNER and mine[0].tint == tint and who.inventory.count(LIVE) == 0, "let out it is theirs")
	# Inside the lair, out of sight.
	var in_den := life.bear(_wild(life, WOLF, who.position + Vector3(1.5, 0.0, 0.0)), "animals:wolf_pup")
	in_den.pos = who.position + Vector3(1.8, 0.0, 0.0)
	in_den.state = "den"
	who.item = ""
	_check(actions.pup_near(who) == in_den, "one inside its home is taken from beside it")


func _test_heels() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var most := [0.0]
	_live(made, 8.0, func() -> void:
		who.position.x += 0.35
		most[0] = maxf(most[0], _off(a, who)))
	_check(most[0] < 6.0, "it keeps up with one who runs (%.1f off at most)" % most[0])
	_live(made, 8.0)
	_check(_off(a, who) < 2.2 and a.state == "sit", "and sits down by one who stands: %s, %.1f off" % [a.state, _off(a, who)])
	who.position.x -= 30.0
	_live(made, 3.0)
	_check(_off(a, who) < 18.0, "left far behind it comes round (%.1f off)" % _off(a, who))


## Its owner gone out of a pen by the gate, the dog goes round to it and comes; shut in, it stays in and stands by the fence;
## the gate opened, it comes.
func _test_through_gate() -> void:
	for open: bool in [true, false]:
		var made := _dog_made()
		var a: Wildlife.Animal = made[1]
		var who: Master = made[2]
		var life: Wildlife = made[3]
		var placed := _placed(life.world)
		life.placed = placed
		var c := Vector3i((who.position / WorldData.CELL).floor())
		for x in range(-8, 9):
			for z in range(-8, 5):
				if absi(x) == 8 or z in [-8, 4]:
					placed.put("tools:wicket" if x == 6 and z == 4 else "tools:fence", c + Vector3i(x, 0, z), {"turn": 0 if z in [-8, 4] else 1, "open": open})
		a.pos = who.position + Vector3(-3.0, 0.0, -2.0)
		a.target = a.pos
		who.position += Vector3(-2.0, 0.0, 6.0)
		_live_finely(made, 9.0)
		if not open:
			_check(a.pos.z < (c.z + 4.5) * WorldData.CELL, "a shut gate holds the dog in: %s" % [a.pos / WorldData.CELL - Vector3(c)])
			var gate := placed.at(c + Vector3i(6, 0, 4))
			_check(placed.swing(who, gate), "the gate is opened")
			_live_finely(made, 10.0)
		_check(_off(a, who) < 2.5, "through the open gate the dog comes to its owner (%.1f off, %s)" % [_off(a, who), a.pos - who.position])


## As _live, in the server's short ticks: in _live's long ones a dog at a run steps over a fence.
func _live_finely(made: Array, seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		made[4].time_of_day += made[4].days(1.0 / 30.0)
		made[3].update(1.0 / 30.0)


func _test_fox() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	a.stay = a.pos
	var fox := _wild(made[3], FOX, who.position + Vector3(7.0, 0.0, 0.0))
	var hit := [false]
	made[3].nipped.connect(func(by, of) -> void: hit[0] = hit[0] or by == a and of == fox)
	_live(made, 10.0)
	_check(made[6].size() > 0 and made[6][0] == [a, fox], "it barks at the fox")
	_check(hit[0] or fox.gone or _off(fox, who) > 11.0, "and bites it or drives it off (%.1f off)" % _off(fox, who))
	_live(made, 20.0)
	_check(a.foe == null and _off(a, who) < 8.0, "and comes back to its place")


func _test_wolf() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var life: Wildlife = made[3]
	var wolf := _wild(life, WOLF, who.position + Vector3(4.0, 0.0, 0.0))
	life._go_for(wolf, who, false)
	wolf.rage = 60.0
	var turned := [false]
	_live(made, 12.0, func() -> void: turned[0] = turned[0] or wolf.foe == a)
	_check(turned[0], "a wolf at its owner is bitten and turns on the dog")
	_check(wolf.health < AiRules.SPECIES[WOLF].health, "wounded (%d)" % wolf.health)


func _test_bear() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var life: Wildlife = made[3]
	var bear := _wild(life, BEAR, who.position + Vector3(4.0, 0.0, 0.0))
	life._go_for(bear, who, false)
	bear.rage = 60.0
	var turned := [false]
	_live(made, 8.0, func() -> void: turned[0] = turned[0] or bear.foe == a)
	_check(turned[0] and bear.health == AiRules.SPECIES[BEAR].health, "a bear it does not bite but draws off its owner")
	_check(made[6].size() > 1, "barking all the while (%d)" % made[6].size())


## A beast come for the tame ones by night is met by the dog; a hungry dog lets it pass.
func _test_guards() -> void:
	for hungry: bool in [false, true]:
		var made := _dog_made()
		var a: Wildlife.Animal = made[1]
		var who: Master = made[2]
		var life: Wildlife = made[3]
		a.stay = a.pos
		a.food = 0.0 if hungry else 1.0
		var hen := life._add("animals:hen", who.position + Vector3(2.0, 0.0, 2.0))
		hen.owner = OWNER
		hen.stay = hen.pos
		var fox := _wild(life, FOX, who.position + Vector3(9.0, 0.0, 2.0))
		fox.raid = hen
		life._decide(a, AiRules.SPECIES[DOG])
		_check((a.foe == fox) != hungry, "a %s dog %s for the fox" % ["hungry" if hungry else "fed", "does not go" if hungry else "goes"])


func _test_strangers() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var other := Master.new()
	other.id = OWNER + 1
	other.position = who.position + Vector3(4.0, 0.0, 0.0)
	made[3].people = [who, other]
	var whole: float = other.vitals.health
	_live(made, 6.0)
	_check(made[6].is_empty(), "with its owner it lets strangers be")
	a.stay = a.pos
	_live(made, 8.0)
	_check(made[6].size() >= 2 and made[6][0][1] == null, "on guard it barks at one (%d times)" % made[6].size())
	_check(other.vitals.health == whole and a.foe == null, "and never bites")


func _test_beaten() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var life: Wildlife = made[3]
	var clock: Clock = made[4]
	_check(not life.hurt(a, 100, a.pos + Vector3.RIGHT) and not a.gone and Dogs.lies(a), "beaten it does not die, it lies")
	_check(Yard.needs(a) == "heal" and made[2].heard.size() == 1, "and its owner knows")
	_live(made, 3.0)
	_check(a.state == "rest" and not a.moving, "it does not move")
	var till: float = a.lies_till
	life.nursed(a)
	_check(is_equal_approx(till - a.lies_till, 0.25), "food gets it up sooner")
	_check(not life.hurt(a, 100, a.pos) and is_equal_approx(a.lies_till, till - 0.25), "lying it is not hurt again")
	clock.day += 1
	_live(made, 2.0)
	_check(not Dogs.lies(a) and a.health == AiRules.SPECIES[DOG].health, "in a day it is up and whole")


func _test_searches() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var life: Wildlife = made[3]
	_check(not life.seek(a), "with no beast about it finds no trail")
	var hare := _wild(life, RABBIT, who.position + Vector3(26.0, 0.0, 0.0))
	hare.near = false
	hare.think = INF
	hare.wait = INF
	_check(life.seek(a) and a.seeks == hare, "it takes up the trail of the nearest")
	_live(made, 6.0)
	_check(_off(a, who) > 3.0 and _off(a, who) < 7.0 and a.pos.x > who.position.x, "it goes ahead and waits for its owner (%.1f off)" % _off(a, who))
	_live(made, 14.0, func() -> void: who.position.x = minf(who.position.x + 0.2, hare.pos.x - 8.0))
	_check(a.seeks == null and not made[6].is_empty() and made[6].back()[1] == hare, "and barks where the beast is")
	# The tame one's owner alone asks for it, by the voice.
	var actions := WorldActions.new(life.world, made[4], Rules.new())
	actions.wildlife = life
	a.pos = who.position + Vector3(1.0, 0.0, 0.0)
	_check(not actions.ask(who, a.id, "search").is_empty() and a.seeks == hare, "asked by its owner it searches")
	a.seeks = null
	var other := Master.new()
	other.id = OWNER + 1
	other.position = who.position
	_check(actions.ask(other, a.id, "search").is_empty() and a.seeks == null, "not by another")


func _test_fetches() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var who: Master = made[2]
	var life: Wildlife = made[3]
	var w: WorldData = life.world
	var at := who.position + Vector3(9.0, 0.0, 0.0)
	var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var hare: String = AiRules.SPECIES[RABBIT].carcass
	life.felled(OWNER, key, w.add_drop(hare, at, 0.0, {"n": 1, "body": RABBIT, "q": 1}))
	var held := [false]
	_live(made, 9.0, func() -> void: held[0] = held[0] or a.carries == hare)
	_check(held[0] and a.carries == "", "it takes the hare up and lays it down")
	var near := 0
	for k: Vector2i in w.drops:
		for d: Array in w.drops[k]:
			if d[0] == hare and Vector2(d[1].x - who.position.x, d[1].z - who.position.z).length() < 2.5:
				near += 1
	_check(near == 1, "at its owner's feet (%d)" % near)
	life.felled(OWNER, key, w.add_drop(AiRules.SPECIES[WOLF].carcass, at, 0.0, {"n": 1, "body": WOLF, "q": 1}))
	made[6].clear()
	_live(made, 7.0)
	_check(a.carries == "" and _off(a, who) > 7.0 and not made[6].is_empty(), "by a heavy one it sits and barks")
	who.position = at
	_live(made, 2.0)
	_check(not life._kills.has(OWNER), "till they come")


func _test_kept() -> void:
	var made := _dog_made()
	var a: Wildlife.Animal = made[1]
	var yard := Yard.new()
	yard.world = made[3].world
	yard.clock = made[4]
	yard.wildlife = made[3]
	var wild := RemoteWildlife.new()
	wild.take_born([a.id, DOG, 5, a.pos])
	a.carries = "animals:small_carcass"
	wild.take_tame([a.id, OWNER, "B", false, yard.shown(a)])
	_check(wild.by_id(a.id).tack == Tack.HOLDS, "the client draws the prey in its mouth")
	a.carries = ""
	a.lies_till = 3.0
	wild.take_tame([a.id, OWNER, "B", false, yard.shown(a)])
	_check(wild.by_id(a.id).tack == Tack.BARE and wild.by_id(a.id).wants == "heal", "and is told that it lies hurt")


func _test_dog_saved() -> void:
	var made := _dog_made()
	var life: Wildlife = made[3]
	var a: Wildlife.Animal = made[1]
	a.lies_till = 9.5
	a.health = 3
	a.carries = "animals:small_carcass"
	var list: Array = JSON.parse_string(JSON.stringify(life.tamed_list()))
	life._remove(a)
	life._started = true
	life.add_tamed(list)
	var b: Wildlife.Animal = life.animals.filter(func(o) -> bool: return o.kind == DOG)[0]
	_check(is_equal_approx(b.lies_till, 9.5) and b.health == 3 and b.carries == a.carries, "a save keeps its wounds and its prey")
	list[0].erase("lies")
	list[0].hurt = -40
	list[0].carries = "no:such"
	life._remove(b)
	life.add_tamed(list)
	b = life.animals.filter(func(o) -> bool: return o.kind == DOG)[0]
	_check(b.lies_till < 0.0 and b.health >= 1 and b.carries == "", "a spoilt one is mended")


## The tame ones do not run from a dog, nor the wild ones from one that is not after them.
func _test_frightens() -> void:
	var made := _dog_made()
	var life: Wildlife = made[3]
	var a: Wildlife.Animal = made[1]
	made[2].position.x -= 30.0
	a.stay = a.pos
	var hare := _wild(life, RABBIT, a.pos + Vector3(2.0, 0.0, 0.0))
	life._decide(hare, AiRules.SPECIES[RABBIT])
	_check(hare.state != "flee", "a hare does not run from a dog at rest")
	a.foe = hare
	life._decide(hare, AiRules.SPECIES[RABBIT])
	_check(hare.state == "flee", "but from one that is after it")


func _test_grows() -> void:
	var made := _dog_made()
	var life: Wildlife = made[3]
	var pup := _tame_dog(life, made[2].position + Vector3(-1.5, 0.0, 0.0), PUP)
	pup.tint = 7
	var grown: Wildlife.Animal = life.grow_up(pup, DOG)
	_check(grown.tint == 7 and grown.owner == OWNER and AiRules.breed_of(AiRules.SPECIES[DOG], 7) == "yard_white", "grown it keeps its look")
	_check(AiRules.SPECIES[DOG].breeds == AiRules.SPECIES[PUP].breeds, "both have the same breeds")
	for coat: String in AiRules.SPECIES["animals:wolf_pup"].breeds:
		_check(AiRules.SPECIES[PUP].breeds.filter(func(b: String) -> bool: return b.ends_with("_" + coat)).size() == 3, "three looks of the %s coat" % coat)
