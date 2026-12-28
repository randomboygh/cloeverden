extends "res://tests/unit/test_case.gd"
## The traps for large beasts (WildlifeTraps): the cover goes only over a pit; people and tame ones walk over it, a wild large
## beast falls in and sits there a day of the game; a snare holds each kind its own time; a caught beast strikes whoever is by
## it; the trap keeps its beast in the save and while its land is forgotten; a far one catches by itself.

const CELL := WorldData.CELL
const DEER := "animals:deer"
const BOAR := "animals:boar"
const WOLF := "animals:wolf"
const BEAR := "animals:bear"
const PIT := "tools:pit_cover"
const SNARE := "tools:big_snare"
## The level of the ground and the north-west cell of the pit dug in it.
const TOP := 6
const AT := Vector3i(30, TOP - 1, 30)


class Prey extends Who:
	var id := 7


func run() -> void:
	_test_putting()
	_test_cover()
	_test_who_is_caught()
	_test_sits_out()
	_test_snare_days()
	_test_strikes()
	_test_kill()
	_test_bait()
	_test_far()
	_test_forgotten()
	_test_save()
	_test_set_again()
	_test_recipes()


## Wildlife on a flat meadow TOP cells high with nobody on it, a pit dug at AT, its Placed.
func _life(dug := true) -> Wildlife:
	var size := WorldData.CHUNK * 4
	var w := WorldData.new(16, Vector2i(size, size))
	for z in size:
		for x in size:
			for y in TOP:
				w.set_cell(x, y, z, Mat.GRASS if y == TOP - 1 else Mat.DIRT)
	if dug:
		for z in 3:
			for x in 3:
				for y in 2:
					w.set_cell(AT.x + x, AT.y - y, AT.z + z, Mat.AIR)
	var life := Wildlife.new()
	life.rng.seed = 5
	life.world = w
	life.placed = _placed(w)
	life.clock = Clock.new()
	life.clock.time_speed = 0.1
	life.clock.time_of_day = 0.5
	life.density = 0.0
	life.people = []
	life._settle_timer = -INF
	life.respawn_timer = -INF
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	return life


func _put(life: Wildlife, kind: String, x: float, z: float) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x * CELL, TOP * CELL, z * CELL))
	a.thirst = 0.0
	a.hunger = 0.0
	return a


## Beast `a` is made to walk to cell point `x`, `z` for `seconds`, thinking nothing.
func _drive(life: Wildlife, a: Wildlife.Animal, x: float, z: float, seconds := 6.0) -> void:
	for i in ceili(seconds / 0.05):
		if a.trap == null:
			a.think = 10.0
			a.idle = 0.0
			a.state = "wander"
			a.target = Vector3(x * CELL, a.pos.y, z * CELL)
		life.update(0.05)


func _person(life: Wildlife, x: float, y: float, z: float) -> Prey:
	var who := Prey.new()
	who.position = Vector3(x, y, z) * CELL
	life.people = [who]
	return who


func _test_putting() -> void:
	var life := _life(false)
	var placed: Placed = life.placed
	var who := _person(life, 31.5, TOP, 34.5)
	who.inventory.add(PIT, 2)
	who.facing = Vector2i(0, -1)
	_check(not placed.put_from_bag(who, PIT, -1, 100) and who.inventory.count(PIT) == 2 and who.said.size() == 1, "no pit, no cover: %s" % [who.said])
	for deep in 2:
		_check(not placed.put_at(who, PIT, Vector3i(31, TOP, 31), 100), "nor over a pit %d deep" % deep)
		for z in 3:
			for x in 3:
				life.world.set_cell(AT.x + x, AT.y - deep, AT.z + z, Mat.AIR)
	for aim: Vector3i in [Vector3i(31, TOP - 2, 31), Vector3i(29, TOP, 30), Vector3i(31, TOP, 33)]:
		var found := placed.put_spot(who, PIT, aim, 100)
		_check(found[0] != null and Vector3i(found[0]) == AT, "aimed at %s it finds the pit (%s)" % [aim, found[0]])
	_check(placed.put_from_bag(who, PIT, -1, 100) and placed.at(AT).item == PIT, "it lies over the pit before one")
	_check(not placed.put_at(who, PIT, Vector3i(31, TOP, 31), 100), "one cover over a pit")
	life.catch_in(placed.at(AT), _put(life, DEER, 31, 31))
	_check(not placed.put_at(who, PIT, Vector3i(31, TOP, 31), 100) and not placed.take_up(who, placed.at(AT)), "nor a new one over a beast, nor is it taken")
	life._let_out(life.animals[0])
	placed.at(AT).items.add("plants:apple", 1)
	_check(placed.put_at(who, PIT, Vector3i(31, TOP, 31), 100) and not placed.at(AT).sprung and placed.big_traps.size() == 1 and placed.things.size() == 1,
		"a new cover takes the broken one's place (%d)" % placed.things.size())
	_check(who.inventory.count(PIT) == 0 and life.world.drops_at(WorldData.chunk_key(33, 30)).size() == 1
		and life.world.drops_at(WorldData.chunk_key(33, 30))[0][1].y > (TOP - 0.1) * CELL, "the bait left in the old one lies beside")
	life.catch_in(placed.at(AT), life.animals[0])
	life._let_out(life.animals[0])
	_check(placed.take_up(who, placed.at(AT)) and placed.things.is_empty() and who.inventory.count(PIT) == 0, "a broken cover is only cleared away")


func _test_cover() -> void:
	var life := _life()
	var e: Dictionary = life.placed.put(PIT, AT)
	var spec: Dictionary = AiRules.SPECIES[DEER]
	_check(absf(life._floor(spec, 31.5 * CELL, 31.5 * CELL) - TOP * CELL) < 0.01, "a set cover is ground to the beasts")
	_check(life.world.blocker_part(31, AT.y, 31, 0.1, 0.9, 0.1, 0.9) > 0.99, "and holds a person")
	e = life.placed.spring(e, {})
	_check(life._floor(spec, 31.5 * CELL, 31.5 * CELL) < (TOP - 1.5) * CELL, "a broken one is a hole")
	_check(life.world.blocker_part(31, AT.y, 31, 0.1, 0.9, 0.1, 0.9) < 0.01 and life.placed.cells_of(e).size() == 9, "it takes its cells, stops nobody")


func _test_who_is_caught() -> void:
	for kind: String in [DEER, BOAR, WOLF, BEAR, "animals:horse", "animals:goat"]:
		var life := _life()
		life.placed.put(PIT, AT)
		var a := _put(life, kind, 26, 31.5)
		_drive(life, a, 37, 31.5)
		_check(a.trap != null and a.state == "held" and a.pos.y < (TOP - 1.5) * CELL, "%s falls into the pit (%s at %s)" % [kind, a.state, a.pos / CELL])
		_check(life.placed.at(AT).sprung and life.placed.at(AT).held.kind == kind, "its cover is broken")
		_check(a.pos.x > 30.3 * CELL and a.pos.x < 32.7 * CELL and a.pos.z > 30.3 * CELL and a.pos.z < 32.7 * CELL, "it stands in it")
	for kind: String in ["animals:fox", "animals:rabbit", "animals:fawn"]:
		var life := _life()
		life.placed.put(PIT, AT)
		var a := _put(life, kind, 27, 31.5)
		_drive(life, a, 36, 31.5, 9.0)
		_check(a.trap == null and not life.placed.at(AT).sprung, "%s is too light" % kind)
	var life := _life()
	life.placed.put(PIT, AT)
	var tame := life.release("animals:horse", Vector3(26, TOP, 31.5) * CELL, 7)
	_drive(life, tame, 37, 31.5)
	_check(tame.trap == null and not life.placed.at(AT).sprung and tame.pos.x > 33 * CELL, "a tame one walks over it (%s)" % (tame.pos / CELL))


func _test_sits_out() -> void:
	var life := _life()
	life.placed.put(PIT, AT)
	var a := _put(life, BOAR, 31, 31)
	life.update(0.05)
	_check(a.trap != null, "caught where it stands")
	for i in 400:
		life.update(0.05)
	_check(a.trap != null and a.pos.y < (TOP - 1.5) * CELL and life.placed.at(AT).held.until > life._now() + 0.9, "it is there still, for about a day")
	life.startle(Vector2(a.pos.x, a.pos.z), 5.0)
	life.clock.day += 1
	life.update(0.05)
	_check(a.trap == null and a.pos.y > (TOP - 0.1) * CELL and life.placed.at(AT).held.is_empty() and life.placed.at(AT).sprung,
		"a day later it is out (%s, %s)" % [a.trap, a.pos / CELL])
	for i in 60:
		life.update(0.05)
	_check(a.pos.distance_to(Placed.center(life.placed.at(AT))) > 6 * CELL, "and off (%s)" % (a.pos / CELL))
	_check(a.trap == null, "not back in the open pit")


## The seconds a snare holds beast `kind`.
func _snare_seconds(kind: String) -> float:
	var life := _life(false)
	var e: Dictionary = life.placed.put(SNARE, AT + Vector3i.UP)
	var a := _put(life, kind, 31, 31)
	life.update(0.05)
	e = life.placed.at(e.cell)
	if a.trap == null or not e.sprung:
		return -1.0
	for i in 200:
		life.update(0.05)
		var off := Placed.rope_from(e).distance_to(a.pos)
		if a.trap != null and off > 2.0:
			_check(false, "%s is off its rope (%.1f)" % [kind, off])
			break
	return (e.held.until - life._now()) * 2400.0 + 10.0


func _test_snare_days() -> void:
	for want: Array in [[DEER, 1200.0], [BOAR, 600.0], [WOLF, 600.0], [BEAR, 30.0]]:
		var got := _snare_seconds(want[0])
		_check(absf(got - want[1]) < 15.0, "a snare holds %s for %d s (%d)" % [want[0], want[1], got])


func _bites(life: Wildlife) -> Array:
	var got := []
	life.bit.connect(func(a, _who) -> void: got.append(a.id))
	return got


func _test_strikes() -> void:
	for kind: String in [BOAR, WOLF, BEAR]:
		for item: String in [PIT, SNARE]:
			var life := _life(item == PIT)
			life.placed.put(item, AT if item == PIT else AT + Vector3i.UP)
			var got := _bites(life)
			var a := _put(life, kind, 31, 31)
			life.update(0.05)
			var who := _person(life, 31.5, TOP, 36.0)
			for i in 100:
				life.update(0.05)
			_check(got.is_empty() and a.trap != null, "%s in %s leaves be who keeps off" % [kind, item])
			var ready := false
			for i in 100:
				# Right up to it: at the edge of the pit, by its side in the snare.
				who.position = Vector3(a.pos.x, TOP * CELL, 29.8 * CELL) if item == PIT else a.pos + Vector3(a.radius + 0.4, 0.0, 0.0)
				life.update(0.05)
				ready = ready or a.state == "windup"
			_check(ready and not got.is_empty() and who.vitals.health < who.vitals.most, "%s in %s strikes who comes up to it (%d)" % [kind, item, got.size()])
			_check(got.size() <= 2 and a.trap != null, "not without a rest (%d)" % got.size())
	var life := _life()
	life.placed.put(PIT, AT)
	var got := _bites(life)
	var deer := _put(life, DEER, 31, 31)
	var who := _person(life, 31.0, TOP, 29.8)
	for i in 60:
		life.update(0.05)
	_check(got.is_empty() and deer.trap != null and who.vitals.health == who.vitals.most, "a deer strikes nobody")


func _test_kill() -> void:
	var life := _life()
	life.placed.put(PIT, AT)
	var a := _put(life, WOLF, 31, 31)
	life.update(0.05)
	var who := _person(life, 31.5, TOP, 33.6)
	life.hurt(a, 1, who.position, who)
	life.update(0.05)
	_check(a.trap != null and a.foe == null and a.pos.y < (TOP - 1) * CELL, "one struck in the pit stays there")
	life.hurt(a, 1000, who.position, who)
	for i in 30:
		life.update(0.05)
	_check(life.placed.at(AT).held.is_empty() and life.animals.is_empty(), "one killed is out of the trap")


func _actions(life: Wildlife) -> WorldActions:
	var actions := WorldActions.new(life.world, life.clock, Rules.new())
	actions.wildlife = life
	actions.people = life.people
	return actions


func _test_bait() -> void:
	for want: Array in [[DEER, "plants:apple", true], [WOLF, "animals:raw_meat", true], [DEER, "animals:raw_meat", false]]:
		var life := _life()
		var e: Dictionary = life.placed.put(PIT, AT)
		e.items.add(want[1], 2)
		var a := _put(life, want[0], 38, 31.5)
		_person(life, 60, TOP, 60)
		var actions := _actions(life)
		var lured := false
		for i in 30:
			actions.step_traps(WorldActions.TRAP_EVERY)
			lured = lured or a.bait.is_finite()
		_check(lured == want[2], "%s comes for %s: %s" % [want[0], want[1], lured])
		if not want[2]:
			continue
		for i in 400:
			life.update(0.05)
			if i % 40 == 39:
				actions.step_traps(WorldActions.TRAP_EVERY)
		_check(a.trap != null and life.placed.at(AT).items.count(want[1]) == 1, "it eats one and is caught (%s, %d)" % [a.trap, life.placed.at(AT).items.count(want[1])])


func _test_far() -> void:
	var life := _life()
	var e: Dictionary = life.placed.put(PIT, AT)
	e.items.add("plants:apple", 1)
	var actions := _actions(life)
	var spec: Dictionary = AiRules.SPECIES[DEER]
	var biomes: Array = spec.biomes
	spec.biomes = []
	actions.step_far_traps({AT: e})
	life.clock.day += 60
	actions.step_far_traps({AT: e})
	spec.biomes = biomes
	e = life.placed.at(AT)
	_check(e.sprung and e.held.get("until", 0.0) == -1.0 and e.items.count("plants:apple") == 0 and life.animals.is_empty(), "a far trap catches by itself (%s)" % [e.held])
	life.clock.day += 5
	life._traps_timer = 0.0
	life.update(0.05)
	_check(life.animals.size() == 1 and life.animals[0].trap == AT and life.placed.at(AT).held.until > life._now() + 0.9, "the beast is there when somebody comes, for its whole day")


func _test_forgotten() -> void:
	var life := _life()
	life.placed.put(PIT, AT)
	var a := _put(life, BOAR, 31, 31)
	life.update(0.05)
	a.health -= 2
	var health := a.health
	life._traps_timer = 0.0
	life.update(0.05)
	life._remove(a)
	life._traps_timer = 0.0
	life.update(0.05)
	_check(life.animals.size() == 1 and life.animals[0].kind == BOAR and life.animals[0].trap == AT and life.animals[0].health == health,
		"one gone with its land is in its trap again, as hurt as it was")
	life._remove(life.animals[0])
	life.clock.day += 2
	life._traps_timer = 0.0
	life.update(0.05)
	_check(life.animals.is_empty() and life.placed.at(AT).held.is_empty(), "one whose day was over by then got away")
	var b := _put(life, BOAR, 31, 26)
	life.placed.put(SNARE, Vector3i(30, TOP, 25))
	life.update(0.05)
	_check(b.trap != null, "in the snare")
	life.placed._remove(life.placed.at(b.trap))
	life._traps_timer = 0.0
	life.update(0.05)
	_check(b.trap == null and b.hurt > 0.0, "its snare gone, it is free")


func _test_save() -> void:
	var life := _life()
	life.placed.put(PIT, AT)
	_put(life, BEAR, 31, 31)
	life.update(0.05)
	var e: Dictionary = life.placed.at(AT)
	_check(Placed.record(e).get("sprung") == true and not Placed.record(e).has("held"), "a client is told the trap went off, not who is in it")
	var saved: Array = JSON.parse_string(JSON.stringify(life.placed.to_list()))
	var other := _life()
	other.placed.from_list(saved)
	var again: Dictionary = other.placed.at(AT)
	_check(again.sprung and again.held.kind == BEAR and absf(again.held.until - e.held.until) < 0.001 and again.held.health == e.held.health, "the save keeps it: %s" % [again.held])
	other.update(0.05)
	_check(other.animals.size() == 1 and other.animals[0].trap == AT, "and it stands there")
	for bad: Variant in [{}, {"kind": 5}, {"kind": "animals:no_such", "until": "x"}]:
		other.placed._remove(other.placed.at(AT))
		other.placed.from_list([{"item": PIT, "cell": [AT.x, AT.y, AT.z], "sprung": true, "held": bad}])
		other._traps_timer = 0.0
		other.update(0.05)
		_check(other.placed.at(AT).held.is_empty(), "a held one that is none is dropped: %s" % [bad])


func _test_set_again() -> void:
	var life := _life(false)
	var cell := AT + Vector3i.UP
	life.placed.put(SNARE, cell)
	var a := _put(life, DEER, 31, 31)
	life.update(0.05)
	var who := _person(life, 34, TOP, 34)
	_check(life.placed.set_again(who, life.placed.at(cell)).sprung, "not with a beast in it")
	a.owner = 7
	life.update(0.05)
	_check(a.trap == null and a.hurt == 0.0, "one tamed in it is let go")
	var e: Dictionary = life.placed.set_again(who, life.placed.at(cell))
	_check(not e.sprung and life.placed.set_traps.get(Vector2i(cell.x, cell.z)) != null and life.placed.big_traps.size() == 1, "then a hand in it sets it again")
	_check(life.placed.take_up(who, e) and who.inventory.count(SNARE) == 1 and life.placed.set_traps.is_empty(), "and it is taken up whole")


func _test_recipes() -> void:
	var puts := {}
	for p: Array in Crafting.put_ins():
		puts["%s in %s" % [p[1], p[0]]] = true
	for want: String in ["animals:raw_meat in tools:pit_cover", "plants:apple in tools:big_snare", "plants:honeycomb in tools:pit_cover"]:
		_check(puts.has(want), "a recipe lays %s" % want)
	_check(Crafting.BY_ID["plants:put_carrot"].at == "tools:trap", "a food's recipe for its first trap keeps its name (%s)" % Crafting.BY_ID["plants:put_carrot"].at)
