extends "res://tests/unit/beasts/yard_flock_test.gd"
## The sheep of a yard (backlog 2х.11; yard_flock.gd, yard.gd, way_in.gd): shears take twice the wool a knife does and
## faster, and it is seen growing again; one tamed just now, and a wild one, have their whole fleece on; with a ram in the
## yard a fed ewe bears a lamb every few days, in spring anywhere, else only after a night under a roof, while the family
## has room; at dusk they lie down under a roof near, each on a place of its own; a wolf comes seldom, only by a gap in the
## fence or an open gate, and leaves the body of what it killed; a hay stack is drawn as full as it is.
## The kinds are the test's own, as the hens' are.

const WayIn := preload("res://src/shared/game/beasts/way_in.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Props := preload("res://src/client/game/props.gd")

const WOLF := "animals:wolf"
const SHEEP := "test:sheep"
const RAM := "test:ram"
const LAMB := "test:lamb"
const WOOL := "animals:sheep_wool"

var _ticks := 0


func run() -> void:
	var sheep: Dictionary = AiRules.SPECIES["animals:sheep"].merged({"id": SHEEP, "title": "Sheep", "mass": 45.0, "eats": 1.0, "grazes": 0.0,
		"drinks": 0.0, "wool": WOOL, "wool_days": 3.0, "wool_most": 4, "wool_looks": 3, "tame_food": [FOOD], "tame_feeds": 2, "tend_swing": 0.6,
		"mate": RAM, "young": LAMB, "herd": 5, "bears_days": 5.0, "roost": "fold", "active": "day", "starves_days": 10.0, "dung": "",
		"breeds": ["wild", "white", "faced", "grey", "black"], "flock": [1, 1], "count": 0}, true)
	AiRules.SPECIES[SHEEP] = sheep
	AiRules.SPECIES[RAM] = sheep.merged({"id": RAM, "title": "Ram", "mate": "", "young": "", "bears_days": 0.0}, true)
	AiRules.SPECIES[LAMB] = sheep.merged({"id": LAMB, "title": "Lamb", "mass": 10.0, "wool": "", "wool_looks": 1, "mate": "", "young": "",
		"bears_days": 0.0, "grows_to": [SHEEP, SHEEP, RAM], "grows_days": 4.0}, true)
	_test_shearing()
	_test_in_a_flock()
	_test_fleece()
	_test_lambs()
	_test_lambs_by_season()
	_test_bears_saved()
	_test_fold()
	_test_barn()
	_test_way_shut()
	_test_lamp()
	_test_walks_in()
	_test_room()
	_test_shut_pen()
	_test_gap()
	_test_gate()
	_test_shut_in_time()
	_test_wolf_seldom()
	_test_stack()
	for kind: String in [SHEEP, RAM, LAMB]:
		AiRules.SPECIES.erase(kind)
	w = null
	clock = null
	life = null
	placed = null
	yard = null
	feeder = {}


## A pen of fence round the cells x0..x1, z0..z1 of the yard, but for the cells of `gaps`.
func _pen(x0: int, z0: int, x1: int, z1: int, gaps := []) -> void:
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			if (x in [x0, x1] or z in [z0, z1]) and not Vector2i(x, z) in gaps:
				placed.put("tools:fence", Vector3i(x, 2, z))


## Someone with item `id` in the hand who may tend what is in front of them, by the rules of the yard's world.
func _shearer(id: String, a: Wildlife.Animal) -> Array:
	var who := Keeper.new()
	who.position = a.pos + Vector3(0.0, 0.0, 0.8)
	who.item = id
	who.inventory.add(id, 1)
	var actions := WorldActions.new(w, clock, Rules.new())
	actions.wildlife = life
	actions.yard = yard
	return [who, actions]


## A wolf outside at x, z (cells) that comes for `prey` tonight.
func _wolf(prey: Wildlife.Animal, x: float, z: float) -> Wildlife.Animal:
	var wolf := life._add(WOLF, Vector3(x, 2.0, z) * CELL)
	wolf.near = false
	prey.near = true
	yard._quiet = -5
	var every: float = AiRules.SPECIES[WOLF].raid_days
	AiRules.SPECIES[WOLF].raid_days = 1.0
	var came = yard.call_beast(prey)
	AiRules.SPECIES[WOLF].raid_days = every
	_check(came == wolf and wolf.raid == prey and wolf.raid_way != null and not wolf.over_fences, "a wolf about comes for it, on its way like any other")
	return wolf


## A tick of the server (ServerRunner): the animals and their ways every one, the yard's days twice a second.
func _tick() -> void:
	life.update(0.05)
	yard.look_for_ways()
	_ticks += 1
	if _ticks % 10 == 0:
		yard.step(0.5)


## The night goes by for `seconds`, or till `prey` is gone; how long it took.
func _wait_for_it(prey: Wildlife.Animal, seconds: float) -> float:
	var t := 0.0
	while not prey.gone and t < seconds:
		life.update(0.05)
		yard.look_for_ways()
		t += 0.05
	return t


func _test_shearing() -> void:
	_yard()
	var out := {}
	for with: String in ["tools:iron_knife", "tools:iron_shears"]:
		var ewe := _bird(SHEEP)
		ewe.shorn_at = clock.now() - 2.9
		var made := _shearer(with, ewe)
		var who: Keeper = made[0]
		var actions: WorldActions = made[1]
		_check(actions.front_kind(who) != "shear", "wool half grown is not shorn")
		ewe.shorn_at = clock.now() - 3.0
		_check(actions.front_kind(who) == "shear", "grown, it is shorn with %s" % with)
		var done := actions.tend(who, Vector2(0.0, -1.0))
		out[with] = [who.inventory.count(WOOL), done.time]
		_check(not actions.gives_now(ewe) and yard.shown(ewe)[4] == 0, "and grows anew")
		life._remove(ewe)
	_check(out["tools:iron_knife"][0] == 2 and out["tools:iron_shears"][0] == 4, "a knife takes two pieces, shears all four: %s" % [out])
	_check(out["tools:iron_shears"][1] < out["tools:iron_knife"][1], "and faster: %s" % [out])
	# A hare's one tuft with a knife stays one.
	var hare: Dictionary = AiRules.SPECIES["animals:rabbit"]
	_check(Tools.wool_off(Items.get_item("tools:iron_knife"), hare) == 1 and Tools.wool_off(Items.get_item("tools:iron_shears"), hare) == 2,
		"a hare gives one tuft to a knife and two to shears")
	# With no room in the bag the rest lies at the feet.
	var ewe := _bird(SHEEP)
	ewe.shorn_at = clock.now() - 3.0
	var made := _shearer("tools:iron_shears", ewe)
	var bag: Inventory = made[0].inventory
	for i in bag.slots.size():
		if bag.slots[i] == null:
			bag.slots[i] = ["resources:stone", Items.stack_size("resources:stone")]
	made[1].tend(made[0], Vector2(0.0, -1.0))
	_check(bag.count(WOOL) == 0 and _lying(WOOL) == 4, "with no room in the bag it lies at the feet (%d)" % _lying(WOOL))


## In a flock what the hand holds goes to the one it is for, not to the lamb nearer by; the one tapped is asked for by its
## number, whoever stands before it.
func _test_in_a_flock() -> void:
	_yard()
	var ewe := _bird(SHEEP, 48.5, 47.0)
	ewe.shorn_at = clock.now() - 3.0
	var made := _shearer("tools:iron_shears", ewe)
	var who: Keeper = made[0]
	var actions: WorldActions = made[1]
	var lamb := _bird(LAMB, 48.5, 48.2)
	var north := Vector2(0.0, -1.0)
	_check(life.in_front(who.position, north, WorldActions.TEND_REACH) == lamb and actions.tended(who, north) == ewe,
		"with shears in the hand the ewe behind the lamb is the one meant")
	who.item = FOOD
	who.inventory.add(FOOD, 3)
	_check(actions.tended(who, north) == lamb, "with its food the nearest")
	ewe.food = 0.1
	_check(actions.ask(who, ewe.id, "hand").has("swing") and ewe.food > 0.1 and who.inventory.count(FOOD) == 2, "asked for by its number, the ewe is fed (%.1f)" % ewe.food)
	who.item = "tools:iron_shears"
	_check(actions.ask(who, lamb.id, "hand") == {} and not lamb.gone, "a lamb has no wool to shear")
	_check(actions.ask(who, ewe.id, "hand").has("swing") and who.inventory.count(WOOL) == 4, "and shorn")
	_check(actions.ask(who, ewe.id, "hand") == {} and who.inventory.count(WOOL) == 4, "once")
	_check(actions.tended(who, north) == lamb and actions.tend_kind(who, north) == "stroke", "with no wool left the nearest is stroked")
	ewe.shorn_at = clock.now() - 3.0
	who.position.z += 2.0
	_check(actions.ask(who, ewe.id, "hand") == {} and actions.gives_now(ewe), "from too far nothing is done")
	who.position.z -= 2.0
	ewe.owner = OWNER + 1
	_check(actions.ask(who, ewe.id, "hand") == {} and actions.gives_now(ewe), "nor to another's")
	ewe.owner = -1
	who.item = FOOD
	_check(actions.ask(who, ewe.id, "hand").has("swing") and ewe.trust > 0.4, "a wild one eats from the hand")


## Its wool is seen in three looks; one just tamed, a wild one and a body have the one they had alive.
func _test_fleece() -> void:
	_yard()
	var spec: Dictionary = AiRules.SPECIES[SHEEP]
	var looks := []
	for tenths in 11:
		looks.append(AiRules.wool_look(spec, tenths / 10.0))
	_check(looks == [2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 0], "just shorn, half grown, the whole fleece: %s" % [looks])
	_check(AiRules.wool_look(AiRules.SPECIES["animals:rabbit"], 0.0) == 0, "a kind with one look has always that one")
	_check(CreaturePictures.rows_of(spec) == 3 * 5 * 3, "its picture has the views of each breed for each look (%d rows)" % CreaturePictures.rows_of(spec))
	var wild := life._add(SHEEP, Vector3(60.5, 2.0, 60.5) * CELL)
	_check(life.wool_of(wild) == 1.0 and life.body_data(wild) == {"n": 1, "body": SHEEP}, "a wild one has its whole fleece on")
	var ewe := _bird(SHEEP, 48.5, 48.5, 3)
	_check(life.wool_of(ewe) == 0.0 and life.body_data(ewe) == {"n": 1, "body": SHEEP, "tint": 3, "wool": 2}, "a shorn one's body is shorn: %s" % [life.body_data(ewe)])
	yard.step(Yard.EVERY)
	_go(1.6)
	_check(yard.shown(ewe)[4] == 5 and life.body_data(ewe).wool == 1, "half its wool in a day and a half (%d of 10)" % yard.shown(ewe)[4])
	_go(1.5)
	_check(yard.shown(ewe)[4] == 10 and not life.body_data(ewe).has("wool"), "all of it in three")
	# Fed twice from the hand it is tame, and may be shorn at once.
	var made := _shearer(FOOD, wild)
	made[0].inventory.add(FOOD, 5)
	for i in 2:
		wild.pos = made[0].position + Vector3(0.0, 0.0, -0.8)
		made[1].tend(made[0], Vector2(0.0, -1.0))
	_check(wild.owner == OWNER and made[1].gives_now(wild), "one tamed just now has its whole fleece yet")


func _test_lambs() -> void:
	_yard(Clock.SPRING)
	var ewe := _bird(SHEEP, 48.5, 48.5, 1)
	yard.step(Yard.EVERY)
	_go(6.0)
	_check(life.count(LAMB) == 0 and ewe.bears == 0.0, "without a ram none is born")
	var ram := _bird(RAM, 50.5, 50.5, 4)
	var who := Keeper.new()
	who.position = Vector3(90.0, 2.0, 90.0) * CELL
	life.people = [who]
	_go(2.5)
	_check(yard.shown(ewe)[5] in [4, 5] and yard.shown(ram)[5] == -1, "with one a ewe carries a lamb (%d of 10)" % yard.shown(ewe)[5])
	_go(2.7)
	var lambs := life.animals.filter(func(a: Wildlife.Animal) -> bool: return a.kind == LAMB)
	_check(lambs.size() == 1 and lambs[0].owner == OWNER and lambs[0].stay == ewe.stay and lambs[0].pos.distance_to(ewe.pos) < 1.0
		and lambs[0].food > 0.0, "in five days it is born beside her, their owner's: %d" % lambs.size())
	_check(who.said == [Lang.f("[born_in_the_yard]", ["Lamb"])], "their owner is told: %s" % [who.said])
	_check(ewe.bears < 1.0, "and she begins anew")
	# A hungry one stops, and no more come than the herd holds.
	feeder.items.take_all()
	ewe.food = 0.0
	var so_far: float = ewe.bears
	_go(1.0)
	_check(is_equal_approx(ewe.bears, so_far), "a hungry one bears none")
	AiRules.SPECIES[LAMB].grows_days = 1000.0
	for i in 4:
		feeder.items.add(FOOD, 60)
		_go(10.0)
	_check(life.animals.size() == 5, "no more than the herd holds (%d of 5)" % life.animals.size())
	AiRules.SPECIES[LAMB].grows_days = 4.0
	feeder.items.add(FOOD, 60)
	_go(5.0)
	_check(life.count(LAMB) == 0 and life.count(SHEEP) + life.count(RAM) == 5, "a lamb is grown up in four days")
	# Of its parents' breeds, one in ten of any.
	var tints := {}
	for i in 200:
		yard._come_young(LAMB, ewe, ram, ewe.pos)
		var young: Wildlife.Animal = life.animals[-1]
		tints[young.tint] = tints.get(young.tint, 0) + 1
		life._remove(young)
	_check(tints.get(1, 0) > 60 and tints.get(4, 0) > 60 and tints.get(1, 0) + tints.get(4, 0) in range(170, 200) and tints.size() == 5,
		"of the breeds of the two, now and then of another: %s" % [tints])


## Out of spring a ewe bears only after a night under a roof.
func _test_lambs_by_season() -> void:
	_yard()
	var ewe := _bird(SHEEP)
	_bird(RAM, 50.5, 50.5)
	yard.step(Yard.EVERY)
	_go(0.6)
	_check(ewe.rough and yard.needs(ewe) == "" and is_equal_approx(yard.pace_of(ewe), 1.0), "a night in the open does a sheep no harm")
	var so_far: float = ewe.bears
	_go(6.0)
	_check(life.count(LAMB) == 0 and is_equal_approx(ewe.bears, so_far), "but in summer she bears nothing after it")
	_roof(44, 44, 53, 53)
	_go(6.0)
	_check(not ewe.rough and life.count(LAMB) == 1, "under a roof she does (%d)" % life.count(LAMB))
	clock.season = 3
	var was: float = ewe.bears
	_go(1.0)
	_check(ewe.bears > was + 0.9, "in winter too")


func _test_bears_saved() -> void:
	_yard(Clock.SPRING)
	var ewe := _bird(SHEEP, 48.5, 48.5, 2)
	ewe.bears = 3.25
	var saved: Variant = JSON.parse_string(JSON.stringify(life.tamed_list()))
	var again := Wildlife.new()
	again.world = w
	again.clock = clock
	again.start(1)
	again.add_tamed(saved)
	_check(again.animals.size() == 1 and is_equal_approx(again.animals[0].bears, 3.25) and again.animals[0].tint == 2, "a save keeps how far her lamb is")
	saved[0].bears = -4
	again.add_tamed(saved)
	_check(again.animals[1].bears == 0.0, "a spoilt number of a save is none")


## At dusk they go under a roof near, each on a place of its own, and are up in the morning; those seen walk there.
func _test_fold() -> void:
	_yard()
	_roof(53, 45, 58, 52)
	var flock := []
	for i in 6:
		flock.append(_bird(SHEEP, 46.5 + i * 0.6, 47.5 + (i % 2) * 1.5))
	flock[0].near = true
	yard.step(Yard.EVERY)
	_check(flock.all(func(a: Wildlife.Animal) -> bool: return not a.still and a.home_way == null), "by day they are about")
	_go(0.4)
	var steps := 0
	while not flock[0].still and steps < 200:
		for i in 20:
			_tick()
		steps += 1
	_check(flock.all(func(a: Wildlife.Animal) -> bool: return a.still and yard.roofed(a.pos)), "at dusk each is under the roof (%d s)" % steps)
	var room := INF
	for a: Wildlife.Animal in flock:
		for b: Wildlife.Animal in flock:
			if a != b:
				room = minf(room, a.pos.distance_to(b.pos))
	_check(room >= flock[0].radius * 2.0 - 0.05, "on a place of its own (%.2f apart)" % room)
	_go(0.2)
	_check(flock.all(func(a: Wildlife.Animal) -> bool: return not a.rough and not yard.exposed(a)), "and so not in the open")
	_go(0.4)
	_check(flock.all(func(a: Wildlife.Animal) -> bool: return not a.still and a.home_way == null and not yard.roofed(a.pos)), "up and out in the morning")
	flock[1].stay = Vector3.INF
	_go(0.6)
	_check(not flock[1].still and flock[2].still, "one that follows its owner does not lie down")


## A barn in the yard, walled round under its roof, with a doorway on its far side.
func _barn() -> void:
	_roof(50, 42, 58, 54)
	for z in range(42, 55):
		for x in range(50, 59):
			if (x in [50, 58] or z in [42, 54]) and Vector2i(x, z) != Vector2i(58, 48):
				for y in range(2, 6):
					w.set_cell(x, y, z, Mat.STONE)


## The night or the morning goes by for one a player sees, for `seconds` or till it is on no way: whether it kept out of
## the walls all the while.
func _walk(a: Wildlife.Animal, seconds: float) -> bool:
	a.near = true
	var clean := true
	for i in ceili(seconds / 0.05):
		_tick()
		clean = clean and w.get_cell(floori(a.pos.x / CELL), 2, floori(a.pos.z / CELL)) == Mat.AIR
		if i > 50 and a.home_way == null:
			break
	a.near = false
	return clean


## Round a barn and in by its doorway to sleep, and out again in the morning to where it was told to stay; with the
## doorway walled up it lies down where it is.
func _test_barn() -> void:
	_yard()
	_barn()
	var ewe := _bird(SHEEP, 46.5, 48.5)
	_check(life.walks_to(ewe, Vector3(54.5, 2.0, 48.5) * CELL) == 0.0, "a wall is between it and the barn's floor")
	clock.time_of_day = 0.85
	var clean := _walk(ewe, 40.0)
	_check(ewe.still and yard.roofed(ewe.pos) and ewe.pos.x < 58.0 * CELL, "at dusk it goes round the barn and in by the doorway (%s)" % (ewe.pos / CELL))
	_check(clean and life.has_room(ewe, ewe.pos), "through no wall, and lies clear of them")
	_check(ewe.pos.x < 57.6 * CELL, "not in the doorway")
	clock.time_of_day = 0.4
	clean = _walk(ewe, 40.0)
	_check(not ewe.still and not yard.roofed(ewe.pos) and ewe.pos.distance_to(ewe.stay) <= Wildlife.TAME_ROAM + 0.1 and clean,
			"in the morning out by it to where it stays (%s)" % (ewe.pos / CELL))
	for y in range(2, 6):
		w.set_cell(58, y, 48, Mat.STONE)
	clock.time_of_day = 0.85
	_walk(ewe, 20.0)
	_check(ewe.still and not yard.roofed(ewe.pos), "with the doorway walled up it lies down in the open")
	ewe.still = false
	ewe.pos = Vector3(54.5, 2.0, 48.5) * CELL
	ewe.stay = ewe.pos
	_walk(ewe, 5.0)
	clock.time_of_day = 0.4
	_walk(ewe, 5.0)
	_check(not ewe.still and ewe.home_way == null and yard.roofed(ewe.pos), "one told to stay indoors stays there")


## What comes to stand in the way sends it round by another, or leaves it in the open; a hay stack is walked round.
func _test_way_shut() -> void:
	_yard()
	_barn()
	for y in range(2, 6):
		w.set_cell(54, y, 42, Mat.AIR)
	var ewe := _bird(SHEEP, 46.5, 48.5)
	clock.time_of_day = 0.85
	ewe.near = true
	var seen := false
	for i in 1200:
		_tick()
		if not seen and ewe.pos.z < 42.0 * CELL and ewe.pos.distance_to(Vector3(54.5, 2.0, 42.5) * CELL) < 1.0:
			# The near doorway is walled up before its nose.
			seen = true
			for y in range(2, 6):
				w.set_cell(54, y, 42, Mat.STONE)
		if ewe.still:
			break
	_check(seen and ewe.still and yard.roofed(ewe.pos), "a doorway shut before its nose sends it round to the other (%s)" % (ewe.pos / CELL))
	_yard()
	_roof(50, 46, 56, 51)
	placed.put("animals:haystack", Vector3i(48, 2, 48))
	ewe = _bird(SHEEP, 46.9, 49.0)
	_check(life.walks_to(ewe, Vector3(51.5, 2.0, 49.0) * CELL) == 0.0, "a hay stack is in the way")
	clock.time_of_day = 0.85
	_walk(ewe, 20.0)
	_check(ewe.still and yard.roofed(ewe.pos), "it is walked round")


## A light does not frighten a tame one, in its shed or in its owner's hand; a wild one keeps off.
func _test_lamp() -> void:
	_yard()
	var lamp: Dictionary = placed.put("tools:lantern", Vector3i(49, 2, 48))
	lamp.lit = true
	life._find_fires()
	var ewe := _bird(SHEEP)
	var spec: Dictionary = AiRules.SPECIES[SHEEP]
	_check(life._fire_near(ewe, spec) == null, "a tame one is used to a lamp")
	ewe.owner = -1
	_check(life._fire_near(ewe, spec) != null, "a wild one is not")
	ewe.owner = OWNER
	var fire: Dictionary = placed.put("core:campfire", Vector3i(52, 2, 48))
	fire.lit = true
	life._find_fires()
	var past := Vector3(56.5, 2.0, 48.5) * CELL
	var to: Vector3 = life.roomy(ewe, past)
	var off := Placed.center(fire).x - to.x
	_check(life._fire_near(ewe, spec) == null and to.x > ewe.pos.x and off >= ewe.radius + CELL and off < ewe.radius + 2.0 * CELL,
		"a campfire does not frighten it either, but it strolls no farther than the flames (%.2f from their middle)" % off)
	fire.lit = false
	life._find_fires()
	_check(life.roomy(ewe, past).distance_to(past) < CELL, "nor stops before one gone out")


## A tame one walks in under a roof with room over its head, on its own level; a wild one keeps out, and none goes through
## a wall or under what is too low.
func _test_walks_in() -> void:
	_yard()
	_roof(50, 40, 60, 56)
	var ewe := _bird(SHEEP)
	var y := ewe.pos.y
	var spec: Dictionary = AiRules.SPECIES[SHEEP]
	var inside := Vector3(54.5, 2.0, 48.5) * CELL
	_check(is_equal_approx(life.walks_to(ewe, inside), y), "a tame one walks in under a roof (%.2f)" % life.walks_to(ewe, inside))
	ewe.owner = -1
	_check(life.walks_to(ewe, inside) == 0.0 and life._floor_for(ewe, spec, inside.x, inside.z, y) > y + 1.0, "a wild one does not")
	ewe.owner = OWNER
	for z in range(40, 57):
		w.set_cell(51, 2, z, Mat.STONE)
		w.set_cell(51, 3, z, Mat.STONE)
	_check(life.walks_to(ewe, inside) == 0.0, "nor any through a wall")
	w.set_cell(51, 2, 48, Mat.AIR)
	w.set_cell(51, 3, 48, Mat.AIR)
	_check(life.walks_to(ewe, inside) > 0.0, "but by the doorway")
	w.set_cell(51, 3, 48, Mat.STONE)
	_check(life.walks_to(ewe, inside) == 0.0, "one too low for it is none")


## A sheep wandering in a pen keeps its body clear of the fence, and in one too narrow for that stands where it is; under a
## roof it lies clear of the wall where it can.
func _test_room() -> void:
	_yard()
	_pen(44, 44, 53, 53)
	var ewe := _bird(SHEEP)
	var near := INF
	var far := 0.0
	for i in 400:
		ewe.idle = 0.0
		ewe.target = ewe.pos
		life._keep_by_owner(ewe)
		# A fence stands in the middle of its cells.
		for side: float in [ewe.target.x - 44.5 * CELL, 53.5 * CELL - ewe.target.x, ewe.target.z - 44.5 * CELL, 53.5 * CELL - ewe.target.z]:
			near = minf(near, side)
		far = maxf(far, ewe.target.distance_to(ewe.stay))
	_check(near >= ewe.radius - 0.01 and far > 1.0, "it never goes nearer the fence than its body is long (%.2f of %.2f, as far as %.2f)" % [near, ewe.radius, far])
	life._remove(ewe)
	_yard()
	_pen(47, 44, 49, 53)
	ewe = _bird(SHEEP, 48.5, 47.0)
	_check(not life.has_room(ewe, ewe.pos) and life.roomy(ewe, ewe.pos + Vector3(0.0, 0.0, 1.5)) == ewe.pos, "in a pen a cell wide it has no room to turn")
	life._remove(ewe)
	_yard()
	_roof(50, 44, 55, 52)
	for z in range(44, 53):
		for y in [2, 3]:
			w.set_cell(55, y, z, Mat.STONE)
	ewe = _bird(SHEEP, 47.5, 48.5)
	yard._seek(ewe, false)
	_find_ways()
	var bed: Vector3 = ewe.home_way.place
	_check(bed.is_finite() and yard.roofed(bed) and life.has_room(ewe, bed), "it lies down clear of the wall and of the roof's edge (%s)" % (bed / CELL))


## A whole fence keeps the wolf out: it goes round it, and the sheep lives.
func _test_shut_pen() -> void:
	_yard()
	_pen(42, 42, 54, 54)
	var ewe := _bird(SHEEP)
	var who := Keeper.new()
	who.position = Vector3(48.5, 2.0, 88.5) * CELL
	life.people = [who]
	yard.step(Yard.EVERY)
	_go(0.45)
	_check(ewe.still and yard.exposed(ewe), "in a pen with no roof it sleeps in the open")
	var wolf := _wolf(ewe, 48.5, 34.5)
	var nearest := INF
	var sides := {}
	for i in 900:
		_wait_for_it(ewe, 0.05)
		nearest = minf(nearest, wolf.pos.distance_to(ewe.pos))
		var off: Vector3 = wolf.pos - ewe.pos
		sides[Vector2i(roundi(off.x / 5.0), roundi(off.z / 5.0))] = true
	_check(wolf.raid_way.state == WayIn.SHUT and not ewe.gone, "a whole fence keeps it out")
	_check(nearest > 7.0 * CELL and nearest < 9.0 * CELL and sides.size() >= 8, "it goes round outside, close by (%.1f, from %d sides)" % [nearest, sides.size()])
	yard._out[OWNER].left = 0.0
	wolf.near = true
	yard._step_beasts(0.0)
	_check(wolf.raid == null and wolf.raid_way == null and yard._out[OWNER].home and who.said.is_empty(), "and gives up")


## Through a gap in the fence it gets in, wherever the gap is, and eats what it killed there.
func _test_gap() -> void:
	_yard()
	_pen(42, 42, 54, 54, [Vector2i(48, 54)])
	var ewe := _bird(SHEEP, 48.5, 48.5, 2)
	ewe.shorn_at = clock.now() - 1.6
	var other := _bird(SHEEP, 50.5, 50.5)
	var who := Keeper.new()
	who.position = Vector3(48.5, 2.0, 88.5) * CELL
	life.people = [who]
	yard.step(Yard.EVERY)
	_go(0.45)
	var wolf := _wolf(ewe, 48.5, 34.5)
	var took := _wait_for_it(ewe, 45.0)
	_check(wolf.raid_way == null or wolf.raid_way.state == WayIn.OPEN, "a gap on the far side is a way in")
	_check(ewe.gone and not other.gone and took > 4.0, "the wolf finds it and takes the one it came for (%.1f s)" % took)
	var bodies := []
	for key: Vector2i in w.drops:
		bodies.append_array(w.drops[key].filter(func(d: Array) -> bool: return d[3] is Dictionary and d[3].get("body") == SHEEP))
	_check(bodies.size() == 1 and bodies[0][3].tint == 2 and bodies[0][3].wool == 1 and bodies[0][1].distance_to(ewe.pos) < 0.5,
		"too big to carry off, its body lies there: %s" % [bodies])
	_check(who.said == [Lang.f("[killed_by_night]", [Lang.t(AiRules.SPECIES[WOLF].title), "Sheep"])], "its owner is told: %s" % [who.said])
	wolf.near = true
	yard._step_beasts(0.0)
	_check(wolf.raid == null and wolf.raid_way == null and yard._out[OWNER].home, "and it goes home after")
	for i in 60:
		yard._step_beasts(0.01)
	_check(not other.gone, "it does not come twice a night")


## A gate open is a way in, shut none.
func _test_gate() -> void:
	for open: bool in [true, false]:
		_yard()
		_pen(42, 42, 54, 54, [Vector2i(54, 48)])
		var gate: Dictionary = placed.put("tools:wicket", Vector3i(54, 2, 48), {"turn": 1})
		if open:
			var opener := Keeper.new()
			opener.position = Vector3(56.5, 2.0, 48.5) * CELL
			_check(placed.swing(opener, gate) and gate.open, "the wicket stands open")
		var ewe := _bird(SHEEP)
		var who := Keeper.new()
		who.position = Vector3(20.5, 2.0, 88.5) * CELL
		life.people = [who]
		yard.step(Yard.EVERY)
		_go(0.45)
		var wolf := _wolf(ewe, 30.5, 48.5)
		_wait_for_it(ewe, 45.0)
		_check(ewe.gone == open, "a wicket %s" % ("open lets it in" if open else "shut keeps it out"))
		if not open:
			_check(wolf.raid_way.state == WayIn.SHUT, "as the fence does")


## A gate shut before its nose keeps it out as well: it stops there, looks for another way and goes round the fence.
func _test_shut_in_time() -> void:
	_yard()
	_pen(42, 42, 54, 54, [Vector2i(54, 48)])
	var gate: Dictionary = placed.put("tools:wicket", Vector3i(54, 2, 48), {"turn": 1})
	var who := Keeper.new()
	who.position = Vector3(56.5, 2.0, 48.5) * CELL
	placed.swing(who, gate)
	var ewe := _bird(SHEEP, 44.5, 48.5)
	var far := Keeper.new()
	far.position = Vector3(48.5, 2.0, 88.5) * CELL
	life.people = [far]
	yard.step(Yard.EVERY)
	_go(0.45)
	var wolf := _wolf(ewe, 66.5, 48.5)
	while wolf.pos.x > 58.0 * CELL and _wait_for_it(ewe, 0.05) < 1.0 and yard._out.has(OWNER) and wolf.raid != null:
		pass
	_check(wolf.raid_way.state == WayIn.OPEN and placed.swing(who, gate) and not gate.open, "it is on its way in as the wicket is shut")
	_wait_for_it(ewe, 20.0)
	_check(not ewe.gone and wolf.raid_way.state == WayIn.SHUT and wolf.pos.distance_to(Vector3(54.5, 2.0, 48.5) * CELL) > 2.0,
		"it does not stand before it, it goes round")


## It comes for a sheep, not for a hen, a lamb with it; one night in several, and a light or a person near sends it off.
func _test_wolf_seldom() -> void:
	_yard()
	var ewe := _bird(SHEEP)
	var who := Keeper.new()
	who.position = Vector3(48.5, 2.0, 88.5) * CELL
	life.people = [who]
	yard.step(Yard.EVERY)
	_go(0.45)
	_check(yard.comes_for(WOLF, SHEEP) and yard.comes_for(WOLF, LAMB) and not yard.comes_for(FOX, SHEEP), "a wolf comes for a sheep and a lamb, a fox for neither grown one")
	_check(AiRules.SPECIES[WOLF].raid_fenced and AiRules.SPECIES[WOLF].raid_days >= 3.0 and not AiRules.SPECIES[FOX].raid_fenced, "a fence stops a wolf and it is seldom there")
	var came := 0
	for i in 400:
		yard._out.clear()
		var wolf := life._add(WOLF, Vector3(48.5, 2.0, 20.5) * CELL)
		wolf.near = false
		if yard.call_beast(ewe) != null:
			came += 1
		for a: Wildlife.Animal in life.animals.duplicate():
			if a.kind == WOLF:
				life._remove(a)
	yard._out.clear()
	var share: float = 1.0 / AiRules.SPECIES[WOLF].raid_days
	_check(absf(came / 400.0 - share) < 0.08, "one night in %d it is there when a fox would be (%d of 400)" % [roundi(1.0 / share), came])
	var wolf := _wolf(ewe, 48.5, 24.5)
	who.position = Vector3(48.5, 2.0, 40.5) * CELL
	wolf.near = true
	for i in 200:
		life.update(0.05)
		yard.look_for_ways()
	yard._step_beasts(0.0)
	_check(wolf.raid == null and not ewe.gone, "someone on its way frightens it off")


## A haystack, a feeder with models of its own for that, is drawn by the share of its room filled with feed; a feeder
## without them by the feed in it.
func _test_stack() -> void:
	_yard()
	var stack: Dictionary = placed.put("animals:haystack", Vector3i(60, 2, 60))
	_check(Yard.is_feeder(stack) and stack.items.slots.size() == 8 and stack in placed.feeders, "a haystack is a feeder with twice the room")
	var most: int = Items.stack_size("resources:fiber")
	var looks := [Props._held_look(stack)]
	for i in 8:
		stack.items.add("resources:fiber", 1 if i == 0 else (most - 1 if i == 1 else most))
		looks.append(Props._held_look(stack))
	_check(looks == [[], [1, ""], [1, ""], [1, ""], [2, ""], [2, ""], [2, ""], [3, ""], [3, ""]], "empty, a third, two thirds, full: %s" % [looks])
	stack.items.take_all()
	stack.items.add("resources:stone", 5)
	_check(Props._held_look(stack) == [], "what no animal eats is not seen in it")
	_check(Props._held_look(feeder) == [2, FOOD], "a feeder shows its feed: %s" % [Props._held_look(feeder)])
