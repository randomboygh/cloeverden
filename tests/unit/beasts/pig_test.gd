extends "res://tests/unit/beasts/yard_sheep_test.gd"
## The pigs (Rooting, yard_flock.gd; decision 375): a boar's young one taken in the arms is a brown piglet from then on, its family
## goes for who took it; it eats what is left over out of a feeder; a sow bears several piglets at once, of any coat; one that stays
## digs a thing up about once a day, one led through a wood oftener, a truffle only under trees, none by night, in winter or
## hungry; what was dug up lies there and the grass is whole; a save keeps when it last did.

const Rooting := preload("res://src/shared/game/beasts/rooting.gd")

const SOW := "animals:sow"
const HOG := "animals:hog"
const PIGLING := "animals:pigling"
const BOAR := "animals:boar"
const TRUFFLE := "animals:truffle"
const LIVE := "animals:live_pigling"
const ROT := "core:rot"

var rooting: Rooting


class Master extends Keeper:
	var heard: Array[String] = []

	func say(line: String, _more = null) -> void:
		heard.append(line)


func run() -> void:
	_test_taken()
	_test_eats()
	_test_litter()
	_test_room()
	_test_grown()
	_test_roots_at_home()
	_test_roots_in_a_wood()
	_test_does_not()
	_test_finds()
	_test_unseen()
	_test_rooted_saved()
	_test_lard()
	w = null
	clock = null
	life = null
	placed = null
	yard = null
	rooting = null
	feeder = {}


func _rooter() -> void:
	rooting = Rooting.new()
	rooting.world = w
	rooting.clock = clock
	rooting.wildlife = life
	rooting._rng.seed = 5


## `seconds` go by before the eyes of the players, the clock standing.
func _live(seconds: float, each := Callable()) -> void:
	for i in roundi(seconds * 10.0):
		life.update(0.1)
		if i % 5 == 0:
			rooting.step(0.5)
		if each.is_valid():
			each.call()


func _fed(a: Wildlife.Animal) -> Wildlife.Animal:
	a.food = 2.0
	a.drink = 2.0
	a.near = true
	a.away = 0.0
	return a


func _drops() -> Array:
	var out := []
	for key: Vector2i in w.drops:
		out.append_array(w.drops[key])
	return out


func _wood() -> void:
	for x in range(20, 80, 4):
		for z in range(20, 80, 4):
			var key := WorldData.chunk_key(x, z)
			if not w.tree_chunks.has(key):
				w.tree_chunks[key] = {}
			w.tree_chunks[key][Vector2i(x, z)] = 0


func _test_taken() -> void:
	_yard()
	var who := Master.new()
	who.position = Vector3(48.5, 2.0, 60.5) * CELL
	life.people = [who]
	var dam := life._add(BOAR, who.position + Vector3(3.0, 0.0, 0.0))
	var young: Wildlife.Animal = life.bear(dam, "animals:piglet")
	young.near = true
	young.pos = who.position + Vector3(0.6, 0.0, 0.0)
	var actions := WorldActions.new(w, clock, Rules.new())
	actions.wildlife = life
	_check(actions.tend_kind(who) == "cub" and not actions.tend(who).is_empty(), "a boar's young one is taken up")
	_check(young.gone and who.inventory.count(LIVE) == 1 and dam.foe == who, "it is in the arms and its mother after them")
	_check(who.heard.size() == 1, "and they are told to run")
	life._remove(dam)
	who.item = LIVE
	actions.tend(who)
	var mine := life.animals.filter(func(a) -> bool: return a.kind == PIGLING)
	_check(mine.size() == 1 and mine[0].owner == OWNER and AiRules.breed_of(AiRules.SPECIES[PIGLING], mine[0].tint) == "jack_brown", "let out it is theirs, brown as a boar")


func _test_eats() -> void:
	_yard()
	feeder.items.remove(FOOD, 60)
	feeder.items.add(ROT, 5)
	var sow := _bird(SOW)
	sow.food = 0.1
	_go(0.2)
	_check(sow.food > 0.4 and feeder.items.count(ROT) < 5, "a sow eats rot out of the feeder (%.2f)" % sow.food)


func _keep(days: float) -> void:
	for i in ceili(days / 0.25):
		for a: Wildlife.Animal in life.animals:
			a.food = 2.0
			a.drink = 2.0
		_go(0.25)


func _test_litter() -> void:
	var coats := {}
	var sizes := {}
	for i in 14:
		_yard(Clock.SPRING)
		yard._rng.seed = hash(i)
		var sow := _bird(SOW, 48.5, 48.5, 0)
		_bird(HOG, 50.5, 50.5, 0)
		_keep(AiRules.SPECIES[SOW].bears_days + 0.3)
		var young := life.animals.filter(func(a) -> bool: return a.kind == PIGLING)
		sizes[young.size()] = true
		for a in young:
			coats[a.tint] = true
		_check(sow.bears < 1.0 and young.all(func(a) -> bool: return a.owner == OWNER and a.stay == sow.stay), "they are theirs and stay with her")
	_check(sizes.keys().all(func(n: int) -> bool: return n >= 2 and n <= 4) and sizes.size() == 3, "two to four at once: %s" % [sizes.keys()])
	_check(coats.size() == 6, "of any of the six coats: %s" % [coats.keys()])


## No more of them than there is room for in the herd.
func _test_room() -> void:
	_yard(Clock.SPRING)
	var herd := int(AiRules.SPECIES[SOW].herd)
	_bird(SOW)
	for i in herd - 2:
		_bird(HOG, 44.5 + i, 52.5)
	var sow: Wildlife.Animal = life.animals[0]
	sow.bears = float(AiRules.SPECIES[SOW].bears_days) - 0.1
	_keep(0.5)
	_check(life.count(PIGLING) == 1, "one place left: one piglet (%d)" % life.count(PIGLING))


func _test_grown() -> void:
	_yard()
	var kinds := {}
	for i in 12:
		var a := _bird(PIGLING, 40.5 + i, 50.5, i % 6)
		a.good = float(AiRules.SPECIES[PIGLING].grows_days) - 0.05
	_keep(0.25)
	for a in life.animals:
		kinds[a.kind] = true
	_check(kinds.has(SOW) and kinds.has(HOG) and not kinds.has(PIGLING), "grown they are sows and hogs: %s" % [kinds.keys()])


func _test_roots_at_home() -> void:
	_yard()
	_rooter()
	var who := Master.new()
	who.position = Vector3(52.5, 2.0, 48.5) * CELL
	life.people = [who]
	var sow := _fed(_bird(SOW))
	_live(10.0)
	_check(_drops().is_empty() and not sow.digs.is_finite(), "one just come does not root at once")
	clock.day += 2
	var seen := [false]
	_live(25.0, func() -> void: seen[0] = seen[0] or sow.state == "root")
	var lies := _drops()
	_check(seen[0] and lies.size() == 1, "in a day or so she roots, and a thing lies there (%d)" % lies.size())
	if lies.is_empty():
		return
	_check(lies[0][1].distance_to(sow.stay) < 6.0 and who.heard.size() == 1, "near her place, and her owner by her is told")
	var at: Vector3 = lies[0][1] / CELL
	_check(w.get_cell(floori(at.x), 1, floori(at.z)) == Mat.GRASS, "the grass is whole")
	_live(20.0)
	_check(_drops().size() == 1, "no more that day")


func _test_roots_in_a_wood() -> void:
	for wood: bool in [true, false]:
		_yard()
		_rooter()
		if wood:
			_wood()
		var who := Master.new()
		who.position = Vector3(50.5, 2.0, 50.5) * CELL
		life.people = [who]
		var sow := _fed(_bird(SOW, 48.5, 50.5))
		sow.stay = Vector3.INF
		_live(1.0)
		clock.time_of_day += 0.27
		_live(40.0)
		_check(_drops().size() == (1 if wood else 0), "led %s a wood a quarter of a day is %s" % (["through", "enough"] if wood else ["out of", "too little"]))
		# Its owner goes on before it is done.
		clock.day += 2
		clock.time_of_day = 0.5
		_live(12.0)
		var n := _drops().size()
		sow.digs = sow.pos + Vector3(2.0, 0.0, 0.0)
		sow.dig_wait = 9.0
		who.position.x += 14.0
		_live(8.0)
		_check(not sow.digs.is_finite() and Vector2(sow.pos.x - who.position.x, sow.pos.z - who.position.z).length() < 6.0, "she leaves off and runs after them (%d)" % n)


func _test_does_not() -> void:
	for why: String in ["night", "winter", "hungry", "stone"]:
		_yard()
		_rooter()
		var sow := _fed(_bird(SOW))
		_live(1.0)
		clock.day += 3
		match why:
			"night":
				clock.time_of_day = 0.0
			"winter":
				clock.season = Clock.WINTER
			"hungry":
				sow.food = 0.0
			"stone":
				for z in range(30, 66):
					for x in range(30, 66):
						w.set_cell(x, 1, z, Mat.STONE)
		_live(15.0)
		_check(_drops().is_empty(), "she does not root: %s" % why)


func _test_finds() -> void:
	_yard(Clock.SPRING)
	_rooter()
	var sow := _bird(SOW)
	var young := _bird(PIGLING)
	var found := {true: {}, false: {}}
	for wood: bool in found:
		for i in 1500:
			var id := rooting.pick(sow, wood)
			found[wood][id] = int(found[wood].get(id, 0)) + 1
	_check(not found[false].has(TRUFFLE) and found[true].has(TRUFFLE), "a truffle only under trees")
	var share: float = float(found[true].get(TRUFFLE, 0)) / 1500.0
	_check(share > 0.04 and share < 0.2, "and seldom (%.2f)" % share)
	_check(not found[true].has("plants:honey_fungus") and not found[true].has("") and not found[false].has(""), "nothing out of its season: %s" % [found[true].keys()])
	clock.season = 2
	var small := {}
	for i in 300:
		small[rooting.pick(young, true)] = true
	_check(not small.has(TRUFFLE) and small.has("plants:acorn"), "a piglet finds the small things alone: %s" % [small.keys()])


## One that nobody sees digs it up all the same, one thing however long it was.
func _test_unseen() -> void:
	_yard()
	_rooter()
	var sow := _fed(_bird(SOW))
	sow.near = false
	rooting.step(1.0)
	clock.day += 5
	for i in 40:
		rooting.step(0.5)
	_check(_drops().size() == 1 and sow.state != "root", "one thing in five days gone by (%d)" % _drops().size())


func _test_rooted_saved() -> void:
	_yard()
	var sow := _bird(SOW)
	sow.rooted_at = 7.25
	var list: Array = JSON.parse_string(JSON.stringify(life.tamed_list()))
	life._remove(sow)
	life.add_tamed(list)
	_check(is_equal_approx(life.animals[0].rooted_at, 7.25), "a save keeps when it last rooted")


## The lard and the truffle are a pig's alone.
func _test_lard() -> void:
	for kind: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if not kind in [SOW, HOG]:
			_check(spec.get("carcass", "") != "animals:pig_carcass", "%s leaves no pig" % kind)
	_check(Items.get_item("animals:salted_lard").spoils > Items.get_item("animals:lard").spoils and float(Items.get_item("animals:smoked_lard").get("spoils", 0.0)) == 0.0, "salted it keeps, smoked it never spoils")
