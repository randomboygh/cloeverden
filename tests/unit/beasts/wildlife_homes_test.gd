extends "res://tests/unit/test_case.gd"
## The homes of the beasts and their young (WildlifeHomes, decision 375): a family lays its home where nobody sees and sleeps
## there; the bear sleeps the winter through till a noise wakes it; spring brings the young, no blow hurts them, their mother
## keeps people off; by autumn they are grown; an empty home is dug away or grows over; one found is on the map.

const Places := preload("res://src/shared/game/player/places.gd")
const CELL := WorldData.CELL
const DEER := "animals:deer"
const WOLF := "animals:wolf"
const BEAR := "animals:bear"
const CUB := "animals:bear_cub"
const FAWN := "animals:fawn"
const HARE := "animals:rabbit"
const LEVERET := "animals:leveret"


## One who goes quietly, or not (`steps` loud).
class Walker extends Who:
	var loud := false
	var worked_at := -1000000
	var view_half := Vector2(12, 12)

	func quiet() -> bool:
		return not loud


func run() -> void:
	_test_home()
	_test_sleep()
	_test_winter()
	_test_young()
	_test_guard()
	_test_doe()
	_test_homeless()
	_test_foal()
	_test_shy()
	_test_duck()
	_test_leveret()
	_test_casts()
	_test_empty()
	_test_families()
	_test_map()


## Wildlife on a flat meadow, its top at cell 5, in `season` at sun time `sun`, nobody near and no new animals coming.
func _life(season: int, sun: float) -> Wildlife:
	var size := WorldData.CHUNK * 6
	var w := WorldData.new(24, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
			w.set_natural(x, 5, z, true)
	w.sea_level = 0
	var life := Wildlife.new()
	life.rng.seed = 5
	life.density = 0.0
	life.world = w
	life.placed = Placed.new()
	life.placed.world = w
	life.clock = Clock.new()
	life.clock.time_speed = 0.1
	life.clock.season = season
	life.clock.springs = 1
	life.clock.time_of_day = life.clock.time_at_sun(sun)
	life.people = []
	life._settle_timer = -INF
	life.respawn_timer = -INF
	for key: Vector2i in w.chunks:
		life._settled[key] = true
	return life


func _walker(at: Vector3) -> Walker:
	var who := Walker.new()
	who.position = at
	return who


func _put(life: Wildlife, kind: String, x: float, z: float) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x * CELL, life.ground(x * CELL, z * CELL), z * CELL))
	a.thirst = 0.0
	a.hunger = 0.0
	return a


## Animal `kind` at a home of its own at `x`, `z`.
func _at_home(life: Wildlife, kind: String, x: int, z: int) -> Wildlife.Animal:
	var a := _put(life, kind, x + 6, z + 6)
	a.den = life.lay_home(AiRules.SPECIES[kind].den, Vector3i(x, life.world.surface_y(x, z), z)).cell
	return a


func _run(life: Wildlife, seconds: float, until := Callable()) -> bool:
	for i in ceili(seconds / 0.05):
		life.update(0.05)
		if until.is_valid() and until.call():
			return true
	return false


func _test_home() -> void:
	var life := _life(1, 0.5)
	var wolf := _put(life, WOLF, 48, 48)
	_check(_run(life, 30.0, func() -> bool: return wolf.den != null), "a wolf lays its home")
	_check(life.placed.lairs.size() == 1 and life.placed.lairs[0].item == "animals:wolf_den", "a wolf den stands (%d)" % life.placed.lairs.size())
	var other := _put(life, WOLF, 50, 50)
	_run(life, 10.0)
	_check(other.den != wolf.den, "two families do not share one")
	life = _life(1, 0.5)
	wolf = _put(life, WOLF, 48, 48)
	life.people = [_walker(Vector3(48, 0, 48) * CELL + Vector3(0, 3, 0))]
	life.people[0].view_half = Vector2(60, 60)
	_run(life, 5.0)
	_check(wolf.den == null, "none is laid before somebody's eyes")


func _test_sleep() -> void:
	# A bear is about day and night, but for the deep of it.
	var life := _life(1, 0.0)
	var bear := _at_home(life, BEAR, 40, 40)
	_check(_run(life, 40.0, func() -> bool: return bear.state == "den"), "at midnight a bear sleeps in its den (%s)" % bear.state)
	_check(bear.aloft() and bear.inside(), "out of reach there")
	life.clock.time_of_day = life.clock.time_at_sun(0.4)
	_check(_run(life, 10.0, func() -> bool: return bear.state != "den"), "by day it is out again")
	var deer := _at_home(life, DEER, 70, 70)
	life.clock.time_of_day = life.clock.time_at_sun(0.0)
	_check(_run(life, 60.0, func() -> bool: return deer.state == "rest" and deer.cause == "home"),
		"a deer sleeps on its bed (%s %s)" % [deer.state, deer.cause])


func _test_winter() -> void:
	var life := _life(Clock.WINTER, 0.5)
	var bear := _at_home(life, BEAR, 40, 40)
	_run(life, 40.0, func() -> bool: return bear.state == "den")
	bear.hunger = 0.1
	_run(life, 60.0)
	_check(bear.state == "den" and absf(bear.hunger - 0.1) < 0.001, "in winter a bear sleeps by day too, not hungry (%s)" % bear.state)
	var home := life.home_of(bear)
	var who := _walker(Placed.center(home) + Vector3(Placed.size_of(home.item) * CELL * 0.5 + 1.0, 0.0, 0.0))
	life.people = [who]
	_run(life, 10.0)
	_check(bear.state == "den", "a quiet step by the den does not wake it")
	who.loud = true
	_run(life, 1.0)
	_check(bear.state != "den" and bear.foe == who, "a loud one does, and it goes for who made it (%s)" % bear.state)
	bear = _at_home(life, BEAR, 70, 70)
	life.people = []
	_run(life, 40.0, func() -> bool: return bear.state == "den")
	home = life.home_of(bear)
	who = _walker(Placed.center(home) + Vector3(Placed.size_of(home.item) * CELL * 0.5 + 3.5, 0.0, 0.0))
	who.worked_at = Time.get_ticks_msec()
	life.people = [who]
	_run(life, 1.0)
	_check(bear.state != "den", "a blow struck near wakes it")


func _test_young() -> void:
	var life := _life(Clock.SPRING, 0.5)
	life.people = []
	var bears := []
	for i in 6:
		bears.append(_at_home(life, BEAR, 16 + 26 * (i % 3), 20 + 40 * (i / 3)))
	_run(life, 6.0)
	var cubs := life.animals.filter(func(a) -> bool: return a.kind == CUB)
	_check(cubs.size() >= 2 and cubs.size() <= 12, "spring brings cubs (%d)" % cubs.size())
	_check(cubs.all(func(a) -> bool: return a.dam != null and a in a.dam.litter), "each has its mother")
	var n := cubs.size()
	_run(life, 6.0)
	_check(life.animals.filter(func(a) -> bool: return a.kind == CUB).size() == n, "once a spring")
	var cub: Wildlife.Animal = cubs[0]
	_check(not AiRules.is_threat(CUB, BEAR) and AiRules.is_threat(FAWN, WOLF), "a cub is not afraid of bears, a fawn is of wolves")
	var health := cub.health
	_check(not life.hurt(cub, 50, cub.pos + Vector3(1, 0, 0)) and cub.health == health and not cub.gone, "no blow hurts a cub")
	_check(cub.hurt > 0.0, "it takes fright")
	life.clock.season = Clock.AUTUMN
	_run(life, 6.0)
	_check(life.animals.filter(func(a) -> bool: return a.kind == CUB).is_empty() and life.animals.size() == 6 + n,
		"by autumn they are grown bears (%d of %d)" % [life.animals.size(), 6 + n])


func _test_guard() -> void:
	var life := _life(1, 0.5)
	var bear := _put(life, BEAR, 40, 40)
	var cub := life.bear(bear, CUB)
	var who := _walker(cub.pos + Vector3(2.0, 0.0, 0.0))
	life.people = [who]
	_check(_run(life, 3.0, func() -> bool: return bear.state == "warn"), "a mother warns who comes near her cub (%s)" % bear.state)
	_run(life, 1.5)
	_check(cub.pos.distance_to(who.position) > bear.pos.distance_to(who.position), "the cub is behind her")
	_check(_run(life, 8.0, func() -> bool: return bear.foe == who), "then she goes for them")
	life = _life(1, 0.5)
	bear = _put(life, BEAR, 40, 40)
	cub = life.bear(bear, CUB)
	who = _walker(cub.pos + Vector3(1.5, 0.0, 0.0))
	life.people = [who]
	life.hurt(cub, 5, who.position, who)
	_check(bear.foe == who and bear.state == "charge", "a blow at the cub sets her on at once (%s)" % bear.state)


func _test_doe() -> void:
	var life := _life(1, 0.38)
	var doe := _put(life, DEER, 40, 40)
	var who := _walker(doe.pos + Vector3(2.0, 0.0, 0.0))
	who.loud = true
	life.people = [who]
	_check(_run(life, 5.0, func() -> bool: return doe.state == "flee") and doe.foe == null, "a deer without a fawn runs (%s)" % doe.state)
	life = _life(1, 0.38)
	doe = _put(life, DEER, 40, 40)
	life.bear(doe, FAWN)
	who = _walker(doe.pos + Vector3(5.5, 0.0, 0.0))
	who.loud = true
	life.people = [who]
	_run(life, 3.0)
	_check(doe.state != "flee" and doe.pos.distance_to(who.position) < 7.0, "one with a fawn does not leave it (%s)" % doe.state)
	who.position = doe.pos + Vector3(2.0, 0.0, 0.0)
	_check(_run(life, 3.0, func() -> bool: return doe.state == "warn"), "one with a fawn warns (%s)" % doe.state)
	_check(_run(life, 10.0, func() -> bool: return doe.foe == who), "and drives off who stays")


## Kinds with no home of their own have young where they are; each kind's young are drawn and grow into it.
func _test_homeless() -> void:
	var life := _life(Clock.SPRING, 0.5)
	for i in 6:
		_put(life, "animals:zebra", 16 + 26 * (i % 3), 20 + 40 * (i / 3))
	var lion := _put(life, "animals:lion", 90, 90)
	lion.tint = 0
	_run(life, 8.0)
	var foals := life.animals.filter(func(a) -> bool: return a.kind == "animals:zebra_foal")
	_check(foals.size() >= 2 and foals.size() <= 6 and foals.all(func(a) -> bool: return a.dam != null and a.dam.den == null),
		"zebras have foals with no home (%d)" % foals.size())
	_check(life.animals.all(func(a) -> bool: return a.kind != "animals:lion_cub"), "a lion alone has no cubs")
	for kind: String in AiRules.BORN:
		var of: Dictionary = AiRules.SPECIES[AiRules.BORN[kind]]
		_check(AiRules.SPECIES[kind].grows_to == [of.id] and AiRules.SPECIES[kind].mass < of.mass, "%s grows into %s" % [kind, of.id])
		_check(of.mother == "" or of.mother in of.breeds, "%s has a mother among its breeds" % of.id)


## A zebra, patient with people, goes for one who comes near her foal; with no foal she does not.
func _test_foal() -> void:
	for young in [false, true]:
		var life := _life(1, 0.5)
		var zebra := _put(life, "animals:zebra", 60, 60)
		if young:
			life.bear(zebra, "animals:zebra_foal")
		var who := _walker(zebra.pos + Vector3(1.5, 0.0, 0.0))
		life.people = [who]
		_check(_run(life, 4.0, func() -> bool: return zebra.foe == who) == young, "a zebra %s a foal" % ["with" if young else "without"])


## One that does not bite runs with its young, no faster than they can.
func _test_shy() -> void:
	var life := _life(1, 0.5)
	var hare := _put(life, HARE, 60, 60)
	var leveret := life.bear(hare, LEVERET)
	var who := _walker(hare.pos + Vector3(2.0, 0.0, 0.5))
	who.loud = true
	life.people = [who]
	var from := hare.pos
	_check(_run(life, 3.0, func() -> bool: return hare.state == "flee"), "a hare with a leveret runs (%s)" % hare.state)
	_run(life, 2.5)
	_check(hare.foe == null and hare.pos.distance_to(from) > 3.0, "away (%.1f)" % hare.pos.distance_to(from))
	_check(leveret.pos.distance_to(hare.pos) < 4.0, "the leveret keeps up with her (%.1f)" % leveret.pos.distance_to(hare.pos))


## A duck with ducklings by her does not fly off from them.
func _test_duck() -> void:
	for young in [false, true]:
		var life := _life(1, 0.5)
		# A lake to the west of her to come down on.
		for z in 144:
			for x in 54:
				life.world.set_cell(x, 5, z, Mat.WATER)
		var duck := _put(life, "animals:duck", 60, 60)
		duck.tint = 1
		if young:
			life.bear(duck, "animals:duckling")
		var who := _walker(duck.pos + Vector3(1.5, 0.0, 0.0))
		who.loud = true
		life.people = [who]
		var flew := _run(life, 3.0, func() -> bool: return duck.flying)
		_check(flew != young, "a duck %s ducklings %s" % ["with" if young else "without", "flew" if flew else "stayed down"])


## A tame hare's young one is a leveret, its owner's; a wild one is not tamed.
func _test_leveret() -> void:
	var life := _life(1, 0.5)
	var hare := _put(life, HARE, 40, 40)
	hare.owner = 1
	hare.stay = hare.pos
	var young := life.breed(hare)
	_check(young.kind == LEVERET and young.owner == 1 and young.stay == hare.stay, "a tame hare has a leveret (%s)" % young.kind)
	_check(life.grow_up(young, HARE).kind == HARE, "it grows up a hare")
	var wild := life.bear(_put(life, HARE, 70, 70), LEVERET)
	_check(not preload("res://src/shared/game/beasts/bonds.gd").tameable(wild), "a wild leveret is not tamed")


## A stag casts its antlers in spring where nobody sees, a doe never; an eagle leaves a feather by its nest.
func _test_casts() -> void:
	var lying := func(life: Wildlife, id: String) -> Array:
		var out := []
		for key in life.world.drops:
			out += life.world.drops[key].filter(func(d: Array) -> bool: return d[0] == id)
		return out
	var life := _life(Clock.SPRING, 0.5)
	var told := []
	life.strewn.connect(func(key: Vector2i) -> void: told.append(key))
	var stag := _put(life, DEER, 40, 40)
	stag.tint = 0
	var doe := _put(life, DEER, 60, 60)
	doe.tint = 1
	for a in [stag, doe]:
		life._cast(a, AiRules.SPECIES[DEER])
		a.cast_at = life.clock.now()
	life.people = [_walker(stag.pos)]
	life._cast(stag, AiRules.SPECIES[DEER])
	_check(lying.call(life, "animals:stag_antlers").is_empty(), "no antlers before somebody's eyes")
	life.people = []
	for i in 3:
		life._cast(stag, AiRules.SPECIES[DEER])
		life._cast(doe, AiRules.SPECIES[DEER])
	_check(lying.call(life, "animals:stag_antlers").size() == 1 and told.size() == 1, "a stag casts its antlers once, a doe none (%d)" % lying.call(life, "animals:stag_antlers").size())
	life.clock.season = 1
	stag.cast_at = 0.0
	life._cast(stag, AiRules.SPECIES[DEER])
	_check(lying.call(life, "animals:stag_antlers").size() == 1, "none in summer")
	var eagle := _at_home(life, "animals:eagle", 80, 80)
	life._cast(eagle, AiRules.SPECIES["animals:eagle"])
	eagle.cast_at = life.clock.now()
	life._cast(eagle, AiRules.SPECIES["animals:eagle"])
	var feathers: Array = lying.call(life, "animals:eagle_feather")
	_check(feathers.size() == 1, "an eagle leaves a feather by its nest (%d)" % feathers.size())


func _test_empty() -> void:
	var life := _life(1, 0.5)
	var y: int = life.world.surface_y(40, 40)
	var e := life.lay_home("animals:fox_den", Vector3i(40, y, 40))
	var who := _walker(Vector3(41, y, 45) * CELL)
	_check(not life.placed.take_up(who, e), "one lived in is not dug away")
	life._lived_at = life.clock.now()
	life.clock.day += 1
	life._count_empty()
	_check(float(e.empty) > 0.9, "nobody lives there: the days are counted (%.1f)" % e.empty)
	for i in ceili(life.clock.season_length()):
		life.clock.day += 1
		life._count_empty()
	_check(life.placed.lairs.is_empty(), "after a season it has grown over")
	e = life.lay_home("animals:fox_den", Vector3i(60, y, 60))
	e.empty = 2.5
	_check(not life.placed.take_up(who, e), "an empty one is not dug away with bare hands")
	who.item = "tools:iron_shovel"
	_check(life.placed.take_up(who, e) and life.placed.lairs.is_empty(), "with a shovel it is")


func _test_families() -> void:
	var life := _life(1, 0.5)
	var y: int = life.world.surface_y(40, 40)
	var e := life.lay_home("animals:bear_den", Vector3i(40, y, 40))
	var key := WorldData.chunk_key(40, 40)
	_check(life._families(BEAR, key + Vector2i(1, 0), 2, 2.0) == 0, "no other of its kind settles by it")
	_check(life._families(WOLF, key, 1, 1.0) == 1, "another kind does")
	# Whether a family comes goes by the chunk, not by the dice of each coming: as many as `count` has over many chunks.
	var come := 0
	var same := true
	for i in 400:
		var at := Vector2i(1000 + i % 20, 1000 + i / 20)
		var n := life._families(WOLF, at, 0, 0.25)
		come += n
		same = same and life._families(WOLF, at, 1, 0.25) == n
	_check(same and come > 70 and come < 130, "the same chunks have a family each time, a quarter of them (%d of 400)" % come)
	life._populate_chunk(key)
	_check(life.animals.size() == 1 and life.animals[0].kind == BEAR and life.animals[0].den == e.cell, "a bear comes back to its den with the land")
	life._populate_chunk(key)
	_check(life.animals.size() == 1, "and no second one")
	life.animals[0].near = false
	life.animals[0].pos.x = -20.0
	life._leave()
	_check(life.animals.size() == 1 and life.animals[0].inside(), "one whose ground is gone while its den's is not goes home")
	life.animals.clear()
	e.empty = 1.0
	life._populate_chunk(key)
	_check(life.animals.is_empty(), "nobody comes back to an empty one")
	e = life.lay_home("animals:wolf_den", Vector3i(70, y, 70))
	life._populate_chunk(WorldData.chunk_key(70, 70))
	_check(life.animals.size() >= 2 and life.animals[1].lead == life.animals[0], "a pack comes back whole (%d)" % life.animals.size())


func _test_map() -> void:
	var life := _life(1, 0.5)
	var y: int = life.world.surface_y(40, 40)
	var e := life.lay_home("animals:wolf_den", Vector3i(40, y, 40))
	var knows := Knowledge.new()
	var who := _walker(Vector3(60, y, 40) * CELL)
	Places.look(who, knows, life.world, null, life.placed)
	_check(knows.places.is_empty(), "a den far off is not found")
	who.position = Vector3(46, y, 40) * CELL
	Places.look(who, knows, life.world, null, life.placed)
	Places.look(who, knows, life.world, null, life.placed)
	_check(knows.places == [["animals:wolf_den", 40, 40]], "one near is, once (%s)" % [knows.places])
	_check(Places.title("animals:wolf_den") == Items.title("animals:wolf_den") and Places.landmark("animals:wolf_den") == "wolf_den", "it has its name and picture")
	life.placed.fall_apart(e)
	who.position = Vector3(60, y, 40) * CELL
	Places.look(who, knows, life.world, null, life.placed)
	_check(knows.places.size() == 1, "gone unseen, it stays on the map")
	who.position = Vector3(46, y, 40) * CELL
	Places.look(who, knows, life.world, null, life.placed)
	_check(knows.places.is_empty(), "seen gone, it is off it")
