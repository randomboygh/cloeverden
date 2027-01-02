extends "res://tests/unit/test_case.gd"
## The animals: who fears whom, how they come, wander, flee and hunt, flocks and birds.

const Dice := preload("res://src/shared/game/dice.gd")
const PlayerScript := preload("res://src/client/view/figures/player.gd")


func run() -> void:
	_test_ai_relations()
	_test_kinds_in()
	_test_wildlife()
	_test_snow_pace()
	_test_fish_hours()
	_test_river_fish()


func _test_ai_relations() -> void:
	# The example from the design: a cat is food for a wolf, the wolf is a threat
	# to the cat, and the cat hunts squirrels, with no rule written for the cat.
	_check(AiRules.is_food("animals:wolf", "animals:cat"), "wolf sees a cat as food")
	_check(AiRules.is_threat("animals:cat", "animals:wolf"), "cat sees a wolf as a threat")
	_check(not AiRules.is_food("animals:cat", "animals:wolf"), "cat does not hunt wolves")
	_check(AiRules.is_food("animals:cat", "animals:squirrel"), "cat hunts squirrels")
	_check(AiRules.is_food("animals:cat", "animals:rabbit"), "cat hunts rabbits")
	_check(AiRules.is_threat("animals:squirrel", "animals:cat"), "squirrel fears a cat")
	_check(not AiRules.is_threat("animals:cat", "animals:deer"), "cat ignores deer")
	_check(not AiRules.is_food("animals:deer", "animals:rabbit"), "herbivores hunt nobody")
	_check(not AiRules.is_food("animals:wolf", "core:human"), "a lone wolf does not see a human as food")
	_check(AiRules.is_threat("animals:rabbit", "core:human"), "rabbit fears people")
	_check(AiRules.is_active("animals:wolf", 0.0) and not AiRules.is_active("animals:wolf", 1.0), "wolves are active at night")
	# Water and land: a walker does not hunt what swims, nor a swimmer what walks, but
	# a flyer gets at both.
	_check(not AiRules.is_food("animals:cat", "animals:perch"), "a cat does not hunt fish")
	_check(not AiRules.is_threat("animals:frog", "animals:cat"), "a frog does not fear a cat")
	_check(AiRules.is_food("animals:perch", "animals:frog"), "a perch hunts frogs")
	_check(AiRules.is_food("animals:owl", "animals:frog") and AiRules.is_food("animals:owl", "animals:sparrow"), "an owl hunts frogs and sparrows")
	_check(AiRules.is_threat("animals:sparrow", "animals:crow"), "a sparrow fears a crow")


## A forest chunk the player changed (a tree felled, a hole dug, a block placed, a bush
## gone) is saved, and a new run of the same world brings it back as it was, whatever
## order the chunks around are made in; its trees grow again into the chunks around.
## The animals live without the client: they come onto the grass around the people the
## same for the same seed, flee from people, rest outside their hours, hunt, and the
## ones no one looks at move in steps.
func _test_wildlife() -> void:
	var size := WorldData.CHUNK * 11
	var w := WorldData.new(8, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	var person := Who.new()
	person.position = Vector3(size / 2.0, 6.0, size / 2.0) * WorldData.CELL
	var made := []
	for i in 2:
		var life := Wildlife.new()
		life.world = w
		life.clock = Clock.new()
		life.people = [person]
		var born := [0]
		life.born.connect(func(_a: Wildlife.Animal) -> void: born[0] += 1)
		life.density = 1.0
		life.start(7)
		made.append(life.animals.map(func(a: Wildlife.Animal) -> String: return "%s %v" % [a.kind, a.pos]))
		# The swimmers find no water here (see _test_swimmers), those of the caves no hall (wildlife_caves_test.gd). Each chunk made has its
		# share of a kind's count: about that many on the whole world, the fractions rolled.
		var all := 0.0
		for kind in AiRules.SPECIES:
			if kind != AiRules.HUMAN and not AiRules.SPECIES[kind].swims and not AiRules.CAVERS.has(kind):
				all += AiRules.SPECIES[kind].count * 121.0 / Wildlife.ROAM_CHUNKS
		var chunks := {}
		for a in life.animals:
			chunks[Vector2i(floori(a.pos.x / WorldData.CELL), floori(a.pos.z / WorldData.CELL)) / WorldData.CHUNK] = true
		_check(life.animals.size() > all * 0.6 and life.animals.size() < all * 1.6 and born[0] == life.animals.size()
			and chunks.size() > 40, "the animals of the chunks made come all over them (%d of about %d, on %d chunks)"
			% [life.animals.size(), roundi(all), chunks.size()])
	_check(made[0] == made[1], "the same seed brings the same animals to the same places")
	_test_spread(w, person)

	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.people = [person]
	var at := person.position + Vector3(3.0, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var rabbit := _animal(life, "animals:rabbit", at)
	var prints := [0]
	life.stepped.connect(func(_a: Wildlife.Animal, _at: Vector3, _dir: Vector2, _left: bool, _size: float) -> void: prints[0] += 1)
	for i in 20:
		life.update(0.05)
	_check(rabbit.pos.distance_to(person.position) > 5.0 and rabbit.pos.x > at.x and prints[0] > 0,
		"a rabbit runs from a person, leaving prints")

	# Far from the people from now on.
	life.people = [Who.new()]
	life.animals.clear()
	# No chunks settled from now on: only these animals (the settling goes on over frames).
	life._settle_timer = -INF
	life.clock.time_of_day = 0.5
	var wolf := _animal(life, "animals:wolf", at)
	life.update(0.05)
	_check(wolf.state == "rest" and wolf.pos == at, "a wolf rests by day")
	life.clock.time_of_day = 0.0
	wolf.hunger = 1.0
	wolf.think = 0.0
	rabbit = _animal(life, "animals:rabbit", at + Vector3(0.5, 0.0, 0.0))
	var eaten := []
	life.gone.connect(func(a: Wildlife.Animal) -> void: eaten.append(a))
	life.update(0.05)
	_check(eaten == [rabbit] and life.animals == [wolf] and wolf.hunger == 0.0, "a hungry wolf hunts a rabbit at night")

	wolf.near = false
	wolf.think = 100.0
	wolf.state = "wander"
	wolf.target = wolf.pos + Vector3(4.0, 0.0, 0.0)
	var from := wolf.pos
	life.update(0.05)
	_check(wolf.pos == from and is_equal_approx(wolf.away, 0.05), "an animal no one looks at waits for its step")
	life.update(0.06)
	_check(wolf.pos != from and wolf.away == 0.0, "and then takes it at once")
	_check(wolf.moving, "a walking animal walks its picture")
	_test_birds(w, person)
	_test_swimmers(w)
	_test_fishing(w)
	_test_trophy_fish(w)
	_test_climbers(w, person)
	_test_biomes(w)
	_test_coats(w)
	_test_strays(w)
	_test_escorts(w)
	_test_shore(w)
	_test_jostle(w)
	_test_looked(w)
	_test_stalking(w)
	_test_hunting(w)
	_test_fire(w)
	_test_taming(w)
	_test_whistle(w)
	_test_trap(w)
	_test_snare(w)
	_test_net(w)
	_test_fish_trap(w)
	_test_crayfish_trap(w)
	_test_ponds(w)
	_test_attacks(w)
	_test_clover()


## The animals of the chunks made come none at the person's feet; those on ground
## forgotten go with it, and its chunk gets them again when made again; the eaten are
## made up for out of sight.
func _test_spread(w: WorldData, person: Who) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.people = [person]
	life.density = 1.0
	life.start(3)
	var nearest := INF
	for a in life.animals:
		nearest = minf(nearest, Vector2(a.pos.x - person.position.x, a.pos.z - person.position.z).length())
	_check(nearest >= Wildlife.START_AWAY - Wildlife.FLOCK_REACH * 1.5, "none come at the person's feet (%.1f)" % nearest)
	var all := life.animals.size()
	for a in life.animals:
		a.near = false
	var one: Wildlife.Animal = life.animals[0]
	var key := Vector2i(floori(one.pos.x / WorldData.CELL), floori(one.pos.z / WorldData.CELL)) / WorldData.CHUNK
	var on_it := 0
	for a in life.animals:
		if Vector2i(floori(a.pos.x / WorldData.CELL), floori(a.pos.z / WorldData.CELL)) / WorldData.CHUNK == key:
			on_it += 1
	var kept: WorldData.Chunk = w.chunks[key]
	w.chunks.erase(key)
	life._leave()
	life._settle_new()
	_check(life.animals.size() == all - on_it and one.gone and not life._settled.has(key),
		"the animals of a chunk forgotten go with it (%d of %d)" % [on_it, all])
	w.chunks[key] = kept
	life._settle_new()
	_check(life._settled.has(key), "and it gets its own again when made again")
	life.animals.clear()
	life._refill()
	var close := 0
	for a in life.animals:
		if Vector2(a.pos.x - person.position.x, a.pos.z - person.position.z).length() < Wildlife.NEAR - Wildlife.FLOCK_REACH * 1.5:
			close += 1
	_check(life.animals.size() > 20 and close == 0, "the eaten are made up for out of sight (%d, %d close)"
		% [life.animals.size(), close])


## A walker that roosts in trees (the squirrel bundle) runs up a tree near it from a
## person, where a cat does not get it, and comes down once they are gone.
func _test_climbers(w: WorldData, person: Who) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.people = [person]
	_none_come(life, w)
	var at := person.position + Vector3(2.0, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var tx := floori(at.x / WorldData.CELL) + 4
	var tz := floori(at.z / WorldData.CELL)
	w.set_cell(tx, 6, tz, Mat.LOG)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			w.set_cell(tx + dx, 7, tz + dz, Mat.LEAVES)
	w.add_tree(tx, tz, 0)
	var squirrel := _animal(life, "animals:squirrel", at)
	var cat := _animal(life, "animals:cat", at + Vector3(-1.0, 0.0, 0.0))
	cat.hunger = 1.0
	for i in 160:
		life.update(0.05)
		if squirrel.perched and is_equal_approx(squirrel.pos.y, 8 * WorldData.CELL):
			break
	_check(squirrel.perched and squirrel.state == "flee" and is_equal_approx(squirrel.pos.y, 8 * WorldData.CELL)
		and life.animals.has(squirrel), "a squirrel runs up a tree from a person, out of a cat's reach")
	life.people = [Who.new()]
	# Off the world, so no chunk around them brings animals of its own.
	life.people[0].position = Vector3(-1000.0, 6.0, -1000.0)
	life.animals.erase(cat)
	for i in 40:
		life.update(0.05)
	_check(squirrel.perched, "it stays up a while after they are gone")
	for i in 260:
		life.update(0.05)
	_check(not squirrel.perched and not squirrel.foot.is_finite()
		and absf(squirrel.pos.y - life.ground(squirrel.pos.x, squirrel.pos.z)) < 0.6,
		"and comes down when they are gone (%s %v)" % [squirrel.state, squirrel.pos])
	w.remove_tree(tx, tz)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			w.set_cell(tx + dx, 7, tz + dz, Mat.AIR)
	w.set_cell(tx, 6, tz, Mat.AIR)
	_test_tall_tree()


## Up a tall tree a squirrel is far from a person standing near its foot, farther than
## its sight: it stays up all the same and does not run down and up again (it flickered
## on the tree tops), and it climbs the trunk rather than jumps onto the crown.
## Deep snow slows the animals by their mass (backlog 14, «звери медленнее в снегу»): a deer
## more than a wolf, a hare barely; a fresh trail eases it, a roof keeps it off.
## Fish by hours and seasons (backlog 2г.15): the parts of the day by the sun, a fish out of
## its `bites` comes `off_hours` as often, one out of its `seasons` is not wanted at all.
func _test_fish_hours() -> void:
	const Fishing := preload("res://src/shared/game/hands/fishing.gd")
	_check(Clock.part_at(0.25) == "dawn" and Clock.part_at(0.5) == "day" and Clock.part_at(0.75) == "dusk"
		and Clock.part_at(0.0) == "night" and Clock.part_at(0.95) == "night" and Clock.part_at(0.4) == "day",
		"the day falls into dawn, day, dusk and night by the sun")
	var clock := Clock.new()
	clock.season = 1
	clock.time_of_day = clock.time_at_sun(0.5)
	var pike := Wildlife.Animal.new()
	pike.kind = "animals:pike"
	var roach := Wildlife.Animal.new()
	roach.kind = "animals:roach"
	var spec: Dictionary = AiRules.SPECIES["animals:pike"]
	_check(clock.day_part() == "day" and is_equal_approx(Fishing.hours_chance(pike, clock), float(spec.off_hours))
		and Fishing.hours_chance(roach, clock) == 1.0 and not Fishing.bites_now(spec, clock),
		"at noon a pike bites five times more seldom, a roach as ever")
	clock.time_of_day = clock.time_at_sun(0.25)
	_check(clock.day_part() == "dawn" and Fishing.hours_chance(pike, clock) == 1.0 and Fishing.bites_now(spec, clock)
		and Fishing.hours_chance(pike, null) == 1.0, "at dawn the pike bites")
	var life := Wildlife.new()
	life.clock = clock
	var salmon: Dictionary = AiRules.SPECIES["animals:salmon"]
	clock.season = Clock.WINTER
	_check(life.wanted("animals:salmon") == 0.0 and not Fishing.bites_now(salmon, clock) and life.wanted("animals:pike") > 0.0,
		"in winter no salmon is about; a pike is")
	clock.season = 1
	_check(life.wanted("animals:salmon") > 0.0, "in summer the salmon come")


func _test_snow_pace() -> void:
	var w := _flat(40)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var at := Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	_check(life.snow_pace(at, 80.0) == 1.0, "no snow: the full pace")
	life.clock.snow = 1.0
	var deer: float = life.snow_pace(at, 80.0)
	var wolf: float = life.snow_pace(at, 40.0)
	var hare: float = life.snow_pace(at, 2.0)
	_check(deer < wolf and wolf < hare and hare < 1.0 and deer >= 1.0 - Wildlife.SNOW_SINK,
		"in deep snow a deer bogs down more than a wolf, a hare barely")
	w.tread(10, 10, life.clock.now())
	_check(life.snow_pace(at, 80.0) > deer, "a fresh trail eases it")
	w.set_cell(10, 6, 10, Mat.STONE)
	_check(life.snow_pace(at, 80.0) == 1.0, "under a roof there is no snow")


func _test_tall_tree() -> void:
	var size := WorldData.CHUNK * 3
	var w := WorldData.new(32, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var who := Who.new()
	who.position = Vector3(size / 2.0, 6.0, size / 2.0) * WorldData.CELL
	life.people = [who]
	_none_come(life, w)
	var tx := floori(who.position.x / WorldData.CELL) + 7
	var tz := floori(who.position.z / WorldData.CELL)
	for y in range(6, 20):
		w.set_cell(tx, y, tz, Mat.LOG)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			w.set_cell(tx + dx, 20, tz + dz, Mat.LEAVES)
	w.add_tree(tx, tz, 0)
	var crown := 21 * WorldData.CELL
	var at := who.position + Vector3(2.0, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var squirrel := _animal(life, "animals:squirrel", at)
	var ups := 0
	var downs := 0
	var halfway := false
	var was := false
	for i in 600:
		life.update(0.05)
		if squirrel.pos.y > at.y + 1.0 and squirrel.pos.y < crown - 1.0:
			halfway = true
		if squirrel.perched != was:
			was = squirrel.perched
			if was:
				ups += 1
			else:
				downs += 1
	_check(ups == 1 and downs == 0 and is_equal_approx(squirrel.pos.y, crown),
		"a squirrel up a tall tree stays there while a person stands by (%d up, %d down, y %.2f)"
		% [ups, downs, squirrel.pos.y])
	_check(halfway, "and it climbs the trunk rather than jumps up")


## No animals come onto the chunks of `w` in `life` but those a test puts there: the
## chunks are taken as settled, with no share of any kind.
func _none_come(life: Wildlife, w: WorldData) -> void:
	for key: Vector2i in w.chunks:
		life._settled[key] = {}


## A layout that says every column is one biome.
class OneBiome extends RefCounted:
	var biome := 0
	func lay_out(_x: int, _z: int, _w: int, _h: int, _step := 1) -> Dictionary:
		return {"biome": PackedByteArray([biome])}

	func biome_of(_x: int, _z: int) -> int:
		return biome


## A species that names its biomes comes only onto their ground: wolves (taiga, forest,
## tundra) on a forest, none on a meadow.
func _test_biomes(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var person := Who.new()
	person.position = Vector3(88.0, 6.0, 88.0) * WorldData.CELL
	life.people = [person]
	var lay := OneBiome.new()
	life.gen = lay
	lay.biome = Biomes.index("biomes:forest")
	# So many that a pack comes whatever the numbers drawn.
	life.density = 6.0
	life.start(2)
	var wolves := life.count("animals:wolf")
	lay.biome = Biomes.index("biomes:meadow")
	life.animals.clear()
	life._settled.clear()
	life.start(2)
	_check(wolves > 0 and life.count("animals:wolf") == 0 and life.count("animals:rabbit") > 0,
		"wolves come to a forest and not a meadow, rabbits to a meadow (%d, %d)" % [wolves, life.count("animals:wolf")])


## The kinds asked about a chunk (WildlifeSpawn._kinds_in) are all that have a share of it, in the order they are read in.
func _test_kinds_in() -> void:
	var life := Wildlife.new()
	var at := func(ids: Array) -> Array: return ids.map(func(id: String) -> int: return Biomes.index("biomes:" + id))
	for lands: Array in [[], ["meadow"], ["forest", "meadow", "forest", "forest"], ["tundra", "taiga"], ["beach", "sea"]]:
		for halls: bool in [false, true]:
			var land: Array = at.call(lands)
			var waters: Array = at.call(["sea"] if "beach" in lands else lands)
			life._cave_here = range(Biomes.IDS.size()) if halls else []
			var all := []
			for kind: String in AiRules.SPECIES:
				if kind != AiRules.HUMAN and not AiRules.BORN.has(kind) and life._biome_share(kind, waters if AiRules.SPECIES[kind].swims else land) > 0.0:
					all.append(kind)
			var asked := life._kinds_in(land, waters, halls)
			_check(asked == all and life._kinds_in(land, waters, halls) == all, "the kinds asked about %s, halls %s, are those that live there (%d of %d)" % [
				lands, halls, asked.size(), all.size()])
	_check(life._kinds_in(at.call(["meadow"]), at.call(["meadow"]), false).size() < AiRules.SPECIES.size() / 2, "most kinds are not asked about a meadow")


## A wild one is of the first of its species' `breeds`, but for the shares of others its `wild_breeds` give the land it
## comes to: wolves are white in the tundra, elsewhere grey, now and then black or brown; a wild hen is of the first.
func _test_coats(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.rng.seed = 5
	var lay := OneBiome.new()
	# The coats of 400 of `kind` come to the biome `b`, by name.
	var coats := func(kind: String, b: String) -> Dictionary:
		lay.biome = Biomes.index(b)
		var met := {}
		for i in 400:
			var coat: String = AiRules.SPECIES[kind].breeds[life._add(kind, Vector3(44.0, 3.0, 44.0)).tint]
			met[coat] = met.get(coat, 0) + 1
		life.animals.clear()
		return met
	_check(coats.call("animals:wolf", "biomes:tundra").get("white", 0) == 0, "with no layout of the land told a wolf is not white")
	life.gen = lay
	_check(coats.call("animals:wolf", "biomes:tundra") == {"white": 400}, "in the tundra every wolf is white")
	var forest: Dictionary = coats.call("animals:wolf", "biomes:forest")
	_check(forest.get("grey", 0) > 280 and forest.get("black", 0) > 20 and forest.get("brown", 0) > 20 and not forest.has("white"),
		"in a forest most are grey, a few black or brown: %s" % [forest])
	_check(coats.call("animals:hen", "biomes:jungle") == {"wild": 400}, "a wild hen is of the first of its breeds")
	var white: Wildlife.Animal = life._add("animals:wolf", Vector3(44.0, 3.0, 44.0), 3)
	_check(white.tint == 3, "one told its coat has it")


## A kind with no number of its own that is another's mate goes with that one's wild flocks (AiRules.ESCORTS: a rooster
## among the hens), one to a flock, following the same lead; none comes by itself, and none is thinned out for being there.
func _test_escorts(w: WorldData) -> void:
	var kinds := ["animals:hen", "animals:rooster"]
	_check(AiRules.ESCORTS.get("animals:rooster", "") == "animals:hen" and not AiRules.ESCORTS.has("animals:hen"), "a rooster goes with the hens")
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var person := Who.new()
	person.position = Vector3(88.0, 6.0, 88.0) * WorldData.CELL
	life.people = [person]
	life.rng.seed = 5
	life.density = 1.0
	_check(is_equal_approx(life.wanted(kinds[1]) * 4.0, life.wanted(kinds[0])) and life.wanted(kinds[0]) > 0.0,
		"as many are wanted as flocks (%.2f to %.2f)" % [life.wanted(kinds[1]), life.wanted(kinds[0])])
	var bad := []
	for i in 30:
		life.animals.clear()
		life._spawn_group(kinds[0], 1 << 20, Rect2i(16, 16, 40, 40), 0.0)
		# A chick may take the place of a hen (`wild_young`).
		var hens := life.count(kinds[0]) + life.count("animals:chick")
		var roosters: Array = life.animals.filter(func(a) -> bool: return a.kind == kinds[1])
		if life.animals.is_empty():
			continue
		if hens + 1 != life.animals.size() or roosters.size() != 1 or life.animals.size() < 3 or life.animals.size() > 5 \
				or roosters[0].lead != life.animals[0] or life.animals[0].kind != kinds[0]:
			bad.append([hens, roosters.size()])
	_check(bad.is_empty(), "each flock has one, and a hen leads it %s" % [bad])
	life.animals.clear()
	life._spawn_group(kinds[0], 2, Rect2i(16, 16, 40, 40), 0.0)
	_check(life.animals.is_empty() or life.animals.size() == 2, "a flock made up to its number stays that size")
	# Many of them settle: about one to a flock; looked at again none is let in or taken out for it.
	life.animals.clear()
	life._settled.clear()
	life.density = 6.0
	life.start(4)
	var all := [life.count(kinds[0]), life.count(kinds[1])]
	_check(all[1] > 5 and all[0] > all[1] * 2 and all[0] < all[1] * 4, "flocks settle with theirs (%s)" % [all])
	for a in life.animals:
		a.near = false
	life._plan_refill()
	life._refills = life._refills.filter(func(job: Array) -> bool: return job[0] == kinds[1])
	# (More of them than flocks are wanted may have come by chance: those go, as of any kind.)
	var want: float = life.wanted(kinds[1]) * life._refills[0][1]
	for a in life.animals.duplicate():
		if a.kind == kinds[1] and life.count(kinds[1]) > want:
			life._remove(a)
	var were := life.count(kinds[1])
	life._refill_some(1 << 30)
	_check(were > 5 and life.count(kinds[1]) == were, "a rooster is neither let in nor taken out by itself (%d of %d)" % [life.count(kinds[1]), were])


## A species is met now and then in the biomes it `strays_to` too: the share `strays` of its number there, and of a far
## trap's chance.
func _test_strays(w: WorldData) -> void:
	var kind := "animals:rabbit"
	var was: Dictionary = AiRules.SPECIES[kind]
	AiRules.SPECIES[kind] = was.merged({"biomes": ["biomes:forest"], "strays_to": ["biomes:meadow"], "strays": 0.25}, true)
	var spec: Dictionary = AiRules.SPECIES[kind]
	var share := func(b: String) -> float: return Wildlife.lives_in(spec, Biomes.index(b))
	_check(share.call("biomes:forest") == 1.0 and share.call("biomes:meadow") == 0.25 and share.call("biomes:desert") == 0.0
		and Wildlife.lives_in(spec, Biomes.NONE) == 0.0 and Wildlife.lives_in(was.merged({"biomes": []}, true), Biomes.NONE) == 1.0,
		"a kind lives whole in its biomes, a share of it where it strays to, none elsewhere")
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var person := Who.new()
	person.position = Vector3(88.0, 6.0, 88.0) * WorldData.CELL
	life.people = [person]
	var lay := OneBiome.new()
	life.gen = lay
	life.density = 20.0
	var met := {}
	for b: String in ["biomes:forest", "biomes:meadow", "biomes:desert"]:
		lay.biome = Biomes.index(b)
		life.animals.clear()
		life._settled.clear()
		life.start(2)
		met[b] = life.count(kind)
	_check(met["biomes:forest"] > 50 and met["biomes:desert"] == 0 and absf(met["biomes:meadow"] / float(met["biomes:forest"]) - 0.25) < 0.1,
		"as many come: %s" % [met])
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var chances := {}
	for b: String in met:
		lay.biome = Biomes.index(b)
		actions._trap_biome.clear()
		chances[b] = actions.far_catch_chance(kind, {"cell": Vector3i(20, 6, 20), "item": "tools:trap", "turn": 0}, 0.1)
	_check(chances["biomes:forest"] > 0.0 and absf(chances["biomes:meadow"] / chances["biomes:forest"] - 0.25) < 0.01 and chances["biomes:desert"] == 0.0,
		"and a far trap there catches so much the less: %s" % [chances])
	AiRules.SPECIES[kind] = was


## A layout that knows the biomes the chunks keep.
class KeptBiomes extends RefCounted:
	var world: WorldData
	func biome_of(x: int, z: int) -> int:
		return world.biome_at(x, z)


## The layout names a river's water the sea and its banks the beach. What lives in it goes by the land it runs through
## (Wildlife.water_biome): in the taiga salmon come into the river and cod into the sea, not the other way round.
func _test_river_fish() -> void:
	var taiga := Biomes.index("biomes:taiga")
	var size := WorldData.CHUNK * 10
	var w := WorldData.new(8, Vector2i(size, size))
	# A river 20 cells wide along z, the sea from column 100 on, each with a bank 3 cells wide.
	for z in size:
		for x in size:
			var wet := (x >= 40 and x < 60) or x >= 100
			w.set_cell(x, 3, z, Mat.DIRT)
			for y in [4, 5]:
				w.set_cell(x, y, z, Mat.WATER if wet else Mat.GRASS)
			var c := w.chunk_at(x, z)
			var col := WorldData.col_of(x, z)
			if x >= 100:
				c.natural[5 * WorldData.LAYER + col] |= WorldData.SEA_WATER
			var bank := (x >= 37 and x < 63) or x >= 97
			c.biome[col] = Biomes.SEA if wet else Biomes.BEACH if bank else taiga
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.season = 1
	life.density = 8.0
	var person := Who.new()
	person.position = Vector3(80.0, 6.0, 80.0) * WorldData.CELL
	life.people = [person]
	var lay := KeptBiomes.new()
	lay.world = w
	life.gen = lay
	_check(life.water_biome(50, 80) == taiga, "a river's water is the land's it runs through, past its banks")
	_check(life.water_biome(130, 80) == Biomes.SEA and life.water_biome(38, 80) == Biomes.BEACH, "the sea's and a dry bank are their own")
	life.start(4)
	var river := {}
	var sea := {}
	for a in life.animals:
		var at: Dictionary = river if a.pos.x < 80.0 * WorldData.CELL else sea
		at[a.kind] = at.get(a.kind, 0) + 1
	_check(river.get("animals:salmon", 0) > 0 and river.get("animals:pike", 0) > 0 and not river.has("animals:cod"),
		"salmon and pikes live in a river through the taiga, no cod: %s" % river)
	_check(sea.get("animals:cod", 0) > 0 and not sea.has("animals:salmon"), "cod live in the sea, no salmon: %s" % sea)
	# The same of land no chunk is kept of, by the layout alone (a fish trap far away).
	life.gen = WorldGen.new(42, 48, {"relief": 1, "climate": 1})
	life.world = WorldData.new(48)
	var found := {}
	for lz in 16:
		var z0 := -4096 + lz * 512
		var row: Dictionary = life.gen.lay_out(-4096, z0, 256, 1, 32)
		for lx in 256:
			if row.water[lx] >= 0 and not found.has(row.feature[lx]):
				found[row.feature[lx]] = life.water_biome(-4096 + lx * 32, z0)
	_check(found.has(WorldGen.RIVER) and found.has(WorldGen.OCEAN), "the land has a river and the sea: %s" % found)
	_check(Biomes.where(found.get(WorldGen.OCEAN, Biomes.NONE)) == "sea", "the sea is the sea's: %s" % found)
	_check(not Biomes.where(found.get(WorldGen.RIVER, Biomes.NONE)) in ["", "sea", "beach"], "a river is the land's: %s" % found)


## Swimmers (the perch bundle) keep to open water: one put into a pond stays a little
## under its surface, and stops at the shore when its way leads onto the land.
func _test_swimmers(w: WorldData) -> void:
	var px := 20
	var pz := 20
	var side := 80
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.DIRT)
			w.set_cell(x, 4, z, Mat.WATER)
			w.set_cell(x, 5, z, Mat.WATER)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.people = [Who.new()]
	# No others: a perch let into this pond meanwhile, a frog on its bank would push this one off its line (CI
	# 2026-11-14; a new species moves the numbers the others are drawn by, so a seed alone does not keep them out).
	life.density = 0.0
	life.rng.seed = 11
	var at := Vector3(px + 3.0, 0.0, pz + 3.0) * WorldData.CELL
	var top := (5.0 + WorldData.WATER_TOP) * WorldData.CELL
	_check(is_equal_approx(life.water_top(at.x, at.z), top), "the water surface of a pond")
	var fish := _animal(life, "animals:perch", at)
	fish.pos.y = top - Wildlife.DIP * WorldData.CELL
	fish.state = "flee"
	fish.think = 100.0
	fish.target = at + Vector3(side + 10.0, 0.0, 0.0) * WorldData.CELL
	for i in 400:
		life.update(0.05)
	var swam := fish.pos.x > at.x + 1.0
	var in_water: bool = w.get_cell(floori(fish.pos.x / WorldData.CELL), 5, floori(fish.pos.z / WorldData.CELL)) == Mat.WATER
	_check(swam and in_water and fish.pos.x < (px + side) * WorldData.CELL and fish.target == fish.pos
		and is_equal_approx(fish.pos.y, top - Wildlife.DIP * WorldData.CELL),
		"a perch swims to the shore and no further (%v)" % fish.pos)
	# A fish dives as deep as the pond lets it (BED_GAP over its bed, two cells of water)
	# and comes up again, standing or swimming.
	var bed := 4.0 * WorldData.CELL
	_check(is_equal_approx(life.water_room(fish.pos.x, fish.pos.z), top - bed), "the depth of a pond's water")
	fish.dip_to = Wildlife.DEEPEST * WorldData.CELL
	for i in 100:
		life.update(0.05)
	_check(is_equal_approx(fish.pos.y, bed + Wildlife.BED_GAP * WorldData.CELL),
		"a perch dives down to just over the bed (%v)" % fish.pos)
	fish.dip_to = Wildlife.DIP * WorldData.CELL
	fish.target = fish.pos - Vector3(4.0, 0.0, 0.0) * WorldData.CELL
	for i in 100:
		life.update(0.05)
	_check(is_equal_approx(fish.pos.y, top - Wildlife.DIP * WorldData.CELL) and fish.pos.x < at.x + side * WorldData.CELL - 1.0,
		"a perch comes up again under the surface (%v)" % fish.pos)
	life.people = [Who.new()]
	# In the middle of the world, so all the square they come on is made.
	life.people[0].position = Vector3(88.0, 6.0, 88.0) * WorldData.CELL
	# The fish's count lives on the water (FISH_WATER_CHUNKS), not thinned by DENSITY: a
	# pond of 40 × 40 units has some tens of them, every one in the water (the user's four
	# waters had none, 2026-11-27, when the count of the square went to its land). Drawn
	# DRAWS times over: a kind that comes in schools may miss the pond in one draw (1 of 75
	# such draws has less than half of the fish, whichever species there are).
	const DRAWS := 5
	life.density = Wildlife.DENSITY
	var fishes := 0
	var wet := true
	var want := 0.0
	for draw in DRAWS:
		life.animals.clear()
		life._settled.clear()
		life.start(5 + draw)
		for key: Vector2i in life._settled:
			for kind: String in life._settled[key]:
				if Wildlife.under_ice_swimmer(AiRules.SPECIES[kind]):
					want += life._settled[key][kind] * life.wanted(kind)
		for a in life.animals:
			if Wildlife.under_ice_swimmer(AiRules.SPECIES[a.kind]):
				fishes += 1
				wet = wet and w.get_cell(floori(a.pos.x / WorldData.CELL), 5, floori(a.pos.z / WorldData.CELL)) == Mat.WATER
	_check(want > 30.0 * DRAWS and fishes > want * 0.5 and fishes < want * 1.6 and wet,
		"fish come into the pond, as many as its water holds, all in it (%d of about %d in %d draws)" % [fishes, roundi(want), DRAWS])
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
			w.set_cell(x, 5, z, Mat.GRASS)


## Fishing (Fishing, WorldActions.fish): a rod cast from the shore of a pond lays its float
## on the water with bait on the hook; a fish in the pond comes to it and bites, and the
## second press takes that very fish out of the water into the bag. Pulled before a bite,
## the bait comes back; walking off reels the line in; frozen water takes no cast, and
## its fish swim under the ice.
func _test_fishing(w: WorldData) -> void:
	const Fishing := preload("res://src/shared/game/hands/fishing.gd")
	var px := 20
	var pz := 20
	var side := 16
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.DIRT)
			w.set_cell(x, 4, z, Mat.WATER)
			w.set_cell(x, 5, z, Mat.WATER)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var who := Who.new()
	who.item = "tools:fishing_rod"
	who.inventory.add("tools:bait", 2)
	# On the shore south of the pond, facing north over it.
	who.position = Vector3(px + 8.5, 6.0, pz + side + 0.5) * WorldData.CELL
	life.people = [who]
	# Only the test's fish swim here. The animals that come round the angler meanwhile are
	# drawn from the unseeded numbers, and now and then a flock of perches came into the
	# pond, ate the roach and bit at the float itself (CI, 2026-11-26; seed 3738 does it).
	life.density = 0.0
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.wildlife = life
	var fishing := Fishing.new()
	fishing.world = w
	fishing.wildlife = life
	fishing.rng.seed = 3
	actions.fishing = fishing
	var top := (5.0 + WorldData.WATER_TOP) * WorldData.CELL
	var fish := _animal(life, "animals:roach", Vector3(px + 8.5, top - Wildlife.DIP * WorldData.CELL, pz + side - 8.0) * WorldData.CELL)
	var done := actions.fish(who)
	_check(who.line.is_finite() and done.get("line", Vector3.INF) == who.line and fishing.has_line(who)
		and who.inventory.count("tools:bait") == 1 and is_equal_approx(who.line.y, top) and not "No fish to be seen near the float" in who.said,
		"a rod cast from the shore lays the float on the water, bait on the hook (%v)" % who.line)
	var t := 0.0
	# The distance is taken when the fish bites: a far fish's next update may carry it on
	# by up to half a second of swimming (Wildlife.LONGEST_STEP), which flaked on CI.
	var at := INF
	while t < 30.0:
		fishing.step(0.05)
		if who.bite:
			at = Vector2(fish.pos.x - who.line.x, fish.pos.z - who.line.z).length()
			break
		life.update(0.05)
		t += 0.05
	_check(who.bite and at <= Fishing.BITE_NEAR, "the fish of the pond swims to the float and bites (%.1f s, %.2f away)" % [t, at])
	done = actions.fish(who)
	_check(who.inventory.count("animals:roach") == 1 and fish.gone and not life.animals.has(fish) and not who.line.is_finite()
		and not who.bite and done.has("shot") and done.shot[0] == "animals:roach",
		"the second press takes that very fish out of the water into the bag")
	_check(who.said.any(func(l: String) -> bool: return l.begins_with("Roach, ") and l.ends_with(" kg")),
		"and tells its weight (%s)" % [who.said])
	actions.fish(who)
	fishing.step(0.05)
	actions.fish(who)
	_check(who.inventory.count("tools:bait") == 1 and not fishing.has_line(who) and "No bite" in who.said,
		"pulled before a bite, the line comes out empty and the bait back into the bag")
	actions.fish(who)
	who.position += Vector3(2.0, 0.0, 0.0)
	fishing.step(0.05)
	_check(not fishing.has_line(who) and not who.line.is_finite() and who.inventory.count("tools:bait") == 1,
		"walking off reels the line in, the bait back")
	who.position -= Vector3(2.0, 0.0, 0.0)
	w.water_frozen = true
	done = actions.fish(who)
	var under := life.under_ice(px * WorldData.CELL + 1.0, pz * WorldData.CELL + 1.0)
	var roach: Dictionary = AiRules.SPECIES["animals:roach"]
	_check(not fishing.has_line(who) and "Cut a hole in the ice nearby to fish" in who.said
		and is_equal_approx(under, 5.0 * WorldData.CELL)
		and life._floor(roach, px * WorldData.CELL + 1.0, pz * WorldData.CELL + 1.0) < under
		and life.water_top(px * WorldData.CELL + 1.0, pz * WorldData.CELL + 1.0) == -INF,
		"frozen water with no hole takes no cast; its fish swim under the ice")
	_test_ice_holes(w, life, actions, fishing, who, Vector2i(px + 8, pz + side - 1))
	w.water_frozen = false
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
			w.set_cell(x, 5, z, Mat.GRASS)


## Trophy fish (backlog 2г item 16): each fish pulled out weighs within its `catch_weight`, oftener light, a skilled
## angler's heavier; one of its `trophy` weight or more keeps its weight and angler and hangs on a trophy board, a
## heavier one taking its place; the angler's best of each kind is kept in the book.
func _test_trophy_fish(w: WorldData) -> void:
	const Fishing := preload("res://src/shared/game/hands/fishing.gd")
	var pike := Items.get_item("animals:pike")
	_check(Fishing.roll_weight("animals:pike", 0.0, 0.0) == roundi(pike.catch_weight[0] * 1000.0)
		and Fishing.roll_weight("animals:pike", 0.0, 1.0) == roundi(pike.catch_weight[1] * 1000.0)
		and Fishing.roll_weight("tools:stone_axe", 0.0, 0.5) == 0,
		"a fish weighs from the lightest to the heaviest of its kind; a thing that is no fish nothing")
	_check(Fishing.roll_weight("animals:pike", 1.0, 0.5) > Fishing.roll_weight("animals:pike", 0.0, 0.5)
		and Fishing.roll_weight("animals:pike", 0.0, 0.5) < roundi((pike.catch_weight[0] + pike.catch_weight[1]) * 500.0),
		"most fish are lighter than the middle of the range, and skill makes them heavier")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trophies := 0
	for i in 2000:
		if Fishing.is_trophy("animals:pike", Fishing.roll_weight("animals:pike", 0.0, rng.randf())):
			trophies += 1
	_check(trophies > 120 and trophies < 280, "about a tenth of the catch is a trophy (%d of 2000)" % trophies)
	var text := Fishing.trophy_text(9840, "Ann|\nBob")
	_check(Fishing.trophy_grams(text) == 9840 and not Fishing.trophy_angler(text).contains("|")
		and Fishing.trophy_grams("x|y") == 0 and Fishing.clean_trophy("animals:pike", "abc") == ""
		and Fishing.clean_trophy("tools:stone_axe", "100|Ann") == "", "a trophy's text keeps its grams and a safe name")
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var cell := Vector3i(70, 8, 30)
	var e := placed.put("animals:trophy_board", cell, {"turn": 0, "text": "animals:pike|-5|Ann"})
	_check(Placed.is_trophy_board(e) and e.text == "" and Placed.trophy_of(e).is_empty(), "a board takes no made-up trophy")
	e = placed.put("animals:trophy_board", cell + Vector3i(4, 0, 0), {"turn": 0, "text": "tools:stone_axe|500|Ann"})
	_check(e.text == "", "nor a thing that is no fish")
	var who := Who.new()
	who.inventory.add("animals:pike", 2)
	who.inventory.add("animals:pike", 1, 0, null, Inventory.NORMAL, Fishing.trophy_text(9500, "Ann"))
	who.inventory.add("animals:pike", 1, 0, null, Inventory.NORMAL, Fishing.trophy_text(10200, "Ann"))
	who.item = "animals:pike"
	e = placed.at(cell)
	_check(Placed.trophy_action(e, "animals:pike", who.inventory) == "hang" and Placed.trophy_action(e, "", who.inventory) == ""
		and Placed.trophy_action(e, "animals:roach", who.inventory) == "", "an empty board takes a trophy of the fish in the hand")
	_check(placed.tap_trophy(who, e), "a tap hangs it")
	e = placed.at(cell)
	var on := Placed.trophy_of(e)
	_check(on.fish == "animals:pike" and on.grams == 10200 and on.angler == "Ann" and who.inventory.count("animals:pike") == 3,
		"the heaviest trophy of that fish goes on the board, with its weight and angler")
	_check(Placed.trophy_action(e, "animals:pike", who.inventory) == "lighter" and not placed.tap_trophy(who, e)
		and Placed.trophy_of(placed.at(cell)).grams == 10200, "a lighter trophy does not take its place")
	who.inventory.add("animals:pike", 1, 0, null, Inventory.NORMAL, Fishing.trophy_text(11000, "Bob"))
	_check(placed.tap_trophy(who, placed.at(cell)) and Placed.trophy_of(placed.at(cell)).angler == "Bob"
		and Placed.best_trophy(who.inventory, "animals:pike") >= 0
		and Fishing.trophy_grams(Inventory.text_of(who.inventory.slots[Placed.best_trophy(who.inventory, "animals:pike")])) == 10200,
		"a heavier one does, the one there back into the bag as it was")
	var big := Inventory.stack("animals:catfish", 1, 0, null, Inventory.NORMAL, Fishing.trophy_text(47250, "Ann"))
	_check(Inventory.is_trophy(big) and is_equal_approx(Inventory.stack_weight(big), 47.25)
		and not Inventory.is_trophy(Inventory.stack("animals:catfish", 2)), "a trophy weighs in the bag what it was caught at")
	var saved := Placed.record(placed.at(cell))
	var again := Placed.new()
	again.world = w
	again.read_footprints()
	again.from_list([saved])
	_check(Placed.trophy_of(again.at(cell)).grams == 11000, "a save keeps the board's trophy")
	who.item = ""
	_check(Placed.trophy_action(placed.at(cell), "", who.inventory) == "look" and not placed.tap_trophy(who, placed.at(cell))
		and Placed.trophy_of(placed.at(cell)).grams == 11000, "an empty hand only looks at it")
	_check(placed.take_off(who, placed.at(cell), 0) and Placed.trophy_of(placed.at(cell)).is_empty()
		and who.inventory.count("animals:pike") == 5 and not placed.take_off(who, placed.at(cell), 0), "it is taken down by its card's button")
	who.item = "animals:pike"
	placed.tap_trophy(who, placed.at(cell))
	var taken := placed.take_up(who, placed.at(cell))
	var board_text := "?"
	for st in who.inventory.slots:
		if st != null and st[0] == "animals:trophy_board":
			board_text = Inventory.text_of(st)
	_check(taken and board_text == "" and who.inventory.count("animals:pike") == 5
		and Placed.best_trophy(who.inventory, "animals:pike") >= 0, "a board taken down gives its fish back apart")
	var k := Knowledge.new()
	_check(k.note("records", "animals:pike", "4200") and not k.note("records", "animals:pike", "3000")
		and k.note("records", "animals:pike", "5000") and k.records["animals:pike"] == 5000, "the book keeps the heaviest of a kind")
	var k2 := Knowledge.new()
	k2.from_dict(JSON.parse_string(JSON.stringify(k.to_dict())))
	_check(k2.records.get("animals:pike", 0) == 5000, "and a save keeps it")


## Winter fishing (the user's ask of 2026-11-15): an ice pick cuts a hole in the frozen
## pond ahead in a few blows, a body over it falls in, a rod is cast into it and a fish
## under the ice bites; the winter rod lures better; the hole skins over in a day and one
## blow breaks the crust; thawed water takes the holes.
func _test_ice_holes(w: WorldData, life: Wildlife, actions: WorldActions, fishing, who: Who, col: Vector2i) -> void:
	const Ice := preload("res://src/shared/game/nature/ice.gd")
	var ice := Ice.new()
	ice.world = w
	ice.clock = life.clock
	actions.ice = ice
	var holes := [0]
	ice.changed.connect(func() -> void: holes[0] += 1)
	who.item = "tools:ice_pick"
	who.said.clear()
	_check(ice.why_not(col) == "" and actions.ice_ahead(who) == col, "the ice pick cuts the ice a cell ahead (%s)" % [actions.ice_ahead(who)])
	var blows := 0
	while not ice.is_open(col) and blows < 10:
		actions.cut_ice(who)
		blows += 1
	_check(blows == Ice.HOLE_WORK and holes[0] == 1 and not w.frozen_at(col.x, col.y) and w.surface_y(col.x, col.y) == -1
		and w.frozen_at(col.x + 1, col.y) and w.surface_y(col.x + 1, col.y) == 6,
		"%d blows of an ice pick cut a hole of open water in the ice, the ice round it whole" % blows)
	_check(ice.why_not(Vector2i(col.x, col.y - 20)) == "[no_ice_here]", "no ice is cut on dry land")
	actions.cut_ice(who)
	_check("The hole is open: cast a rod into it" in who.said, "an open hole is not cut again")
	who.item = "tools:fishing_rod"
	var top := (5.0 + WorldData.WATER_TOP) * WorldData.CELL
	var fish := _animal(life, "animals:roach", Vector3(col.x + 0.5, 5.0 - Wildlife.DIP, col.y - 6.5) * WorldData.CELL)
	actions.fish(who)
	_check(fishing.has_line(who) and is_equal_approx(who.line.x, (col.x + 0.5) * WorldData.CELL)
		and is_equal_approx(who.line.z, (col.y + 0.5) * WorldData.CELL) and is_equal_approx(who.line.y, top)
		and is_equal_approx(fishing.lines[who].lure, 1.0),
		"a rod is cast into the hole nearby, the float on its water (%v)" % who.line)
	# A bare hook lures a fish 4% a second (Fishing.LURE_BARE): no bite in 60 s one run in
	# twelve (CI, 2026-11-15) while the fish wandered off. Here it is the hole that is
	# checked, not the luck: the line lures ten times as well.
	fishing.lines[who].lure = 10.0
	var t := 0.0
	while t < 60.0 and not who.bite:
		fishing.step(0.05)
		life.update(0.05)
		t += 0.05
	_check(who.bite, "a fish under the ice comes to the hole and bites (%.1f s)" % t)
	actions.fish(who)
	_check(who.inventory.count("animals:roach") == 2 and fish.gone, "the fish is pulled out of the hole into the bag")
	who.item = "tools:winter_rod"
	actions.fish(who)
	_check(fishing.has_line(who) and fishing.lines[who].lure > 1.0, "the winter rod lures the fish better")
	actions.fish(who)
	# A body on the hole falls into the water; out of it, it climbs onto the ice.
	var player = PlayerScript.new()
	player.body.world = w
	player.position = Vector3(col.x + 0.5, 5.5, col.y + 0.5) * WorldData.CELL
	var fell := false
	for i in 60:
		player.step(1.0 / 60.0, false)
		fell = fell or player.body.water_depth > 0.0 or player.body.swimming
	_check(fell and player.position.y / WorldData.CELL < 5.5, "a body on the hole falls into the water (%v)" % (player.position / WorldData.CELL))
	player.body.move_input = Vector2(1, 0)
	for i in 60:
		player.step(1.0 / 60.0, false)
	_check(player.position.x / WorldData.CELL > col.x + 1.5 and player.position.y / WorldData.CELL > 5.49,
		"out of the hole the body climbs back onto the ice (%v)" % (player.position / WorldData.CELL))
	player.free()
	# A day on, the hole skins over; a blow breaks the crust.
	life.clock.day += 1
	ice.step(Ice.CHECK_EVERY)
	_check(ice.is_crust(col) and w.frozen_at(col.x, col.y) and holes[0] == 2, "a day on, a crust grows over the hole")
	who.said.clear()
	who.item = "tools:fishing_rod"
	actions.fish(who)
	_check(not fishing.has_line(who) and "Cut a hole in the ice nearby to fish" in who.said, "no rod is cast through the crust")
	who.item = "tools:ice_pick"
	actions.cut_ice(who)
	_check(ice.is_open(col), "one blow breaks the crust")
	_check(ice.to_list() == [[col.x, col.y, true]], "the holes go out as a list")
	var copy := WorldData.new(10, Vector2i(4, 4))
	Ice.take_list(copy, [[col.x, col.y, false], ["x", 1, true], [1, 2], 5])
	_check(copy.ice_holes.size() == 1 and copy.ice_holes.has(col) and copy.ice_holes[col] < 0.0,
		"the holes sent are checked: a bad entry is dropped")
	var saved: Array = JSON.parse_string(JSON.stringify(ice.to_saved()))
	var kept := Ice.new()
	kept.world = WorldData.new(10, Vector2i(4, 4))
	kept.from_saved(saved + [["x", 0, 1.0], [1, 2]])
	_check(kept.world.ice_holes.size() == 1 and is_equal_approx(kept.world.ice_holes.get(col, -5.0), w.ice_holes[col]),
		"the holes are saved with the world and read back, a bad entry dropped")
	w.water_frozen = false
	ice.step(Ice.CHECK_EVERY)
	_check(w.ice_holes.is_empty(), "the water thawed, the holes are gone")
	w.water_frozen = true
	actions.ice = null
	who.item = "tools:fishing_rod"


## Birds (the sparrow bundle of the animals mod) come in flocks around a lead, fly off from a person together
## and come down again away from them, out of a cat's reach while in the air, and
## sleep in the crowns at night.
func _test_birds(w: WorldData, person: Who) -> void:
	# A crowd, over a few seeds: how many sparrows find room is up to the rolls of the other kinds before them.
	var life: Wildlife
	var flocked := true
	var leads := 0
	var birds := 0
	for roll in range(3, 9):
		life = Wildlife.new()
		life.world = w
		life.clock = Clock.new()
		life.clock.time_of_day = 0.5
		life.people = [person]
		life.density = 1.0
		life.start(roll)
		birds += life.count("animals:sparrow")
		for a in life.animals:
			if a.kind != "animals:sparrow":
				continue
			if a.lead == null:
				leads += 1
			elif a.lead.kind != a.kind or a.pos.distance_to(a.lead.pos) > Wildlife.FLOCK_REACH * 2.0:
				flocked = false
	_check(flocked and leads >= 1 and birds >= leads * 3, "sparrows come in flocks (%d, %d)" % [leads, birds])

	life.animals.clear()
	var at := person.position + Vector3(2.0, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var lead := _animal(life, "animals:sparrow", at + Vector3(1.0, 0.0, 0.0))
	var mate := _animal(life, "animals:sparrow", at + Vector3(6.0, 0.0, 0.0))
	mate.lead = lead
	life.update(0.05)
	_check(lead.flying and lead.state == "flee", "a sparrow takes off from a person")
	var cat := _animal(life, "animals:cat", lead.pos)
	cat.hunger = 1.0
	# Each bird thinks on its own beat (0.4..0.7 s): the lead must notice the cat, then
	# the mate the lead's fright.
	var high := 0.0
	for i in 60:
		life.update(0.05)
		high = maxf(high, lead.pos.y - at.y)
		if mate.state == "flee":
			break
	_check(mate.flying and mate.state == "flee", "its flock takes fright with it")
	_check(cat.state != "hunt" and life.animals.has(lead), "a cat does not hunt a bird in the air")
	# It lands (it may fly over again later, on its own).
	var landed := false
	for i in 200:
		life.update(0.05)
		if not lead.flying and lead.pos.distance_to(person.position) > 8.0 \
				and absf(lead.pos.y - life.ground(lead.pos.x, lead.pos.z)) < 0.01:
			landed = true
			break
	_check(high > 1.0 and landed,
		"it flies up and comes down away from the person (%.1f high, %.1f away)" % [high, lead.pos.distance_to(person.position)])

	# A tree away from everyone, and night.
	life.people = [Who.new()]
	life.animals.clear()
	var tx := floori(at.x / WorldData.CELL) + 6
	var tz := floori(at.z / WorldData.CELL)
	w.set_cell(tx, 6, tz, Mat.LOG)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			w.set_cell(tx + dx, 7, tz + dz, Mat.LEAVES)
	w.add_tree(tx, tz, 0)
	life.clock.time_of_day = 0.0
	var bird := _animal(life, "animals:sparrow", at)
	for i in 100:
		life.update(0.05)
	_check(bird.perched and bird.state == "rest" and is_equal_approx(bird.pos.y, 8 * WorldData.CELL),
		"a sparrow sleeps in a tree crown at night")
	w.remove_tree(tx, tz)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			w.set_cell(tx + dx, 7, tz + dz, Mat.AIR)
	w.set_cell(tx, 6, tz, Mat.AIR)


## Puts an animal of `kind` at `at` into `life`, about to think.
## Ducks and frogs (swimmers that come ashore) keep to their pond and its shore: a duck
## paddles about and walks the bank, flies seldom and lands on the water again; a frog
## comes out only after rain and goes on land in leaps.
func _test_shore(w: WorldData) -> void:
	reseed("shore")
	var px := 20
	var pz := 20
	var side := 12
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.DIRT)
			w.set_cell(x, 4, z, Mat.WATER)
			w.set_cell(x, 5, z, Mat.WATER)
	var pond := Rect2(px, pz, side, side)
	var at := Vector3(px + side * 0.5, 0.0, pz + side * 0.5) * WorldData.CELL
	var life: Wildlife
	var aloft := 0
	var ashore := 0
	var far := 0.0
	var steps := 0
	# The duck's way is a draw of the seeded numbers, and in one of them alone it may not happen to go ashore. No other beast
	# comes to frighten it off.
	for draw in 4:
		life = Wildlife.new()
		life.world = w
		life.clock = Clock.new()
		life.clock.time_of_day = 0.5
		life.people = [Who.new()]
		# Out of its sight, within Wildlife.LEAVE (or it goes away).
		life.people[0].position = Vector3(100.0, 6.0, 100.0) * WorldData.CELL
		life.rules = Rules.new()
		life.rules.animal_attacks = false
		life.density = 0.0
		life.rng.seed = 4 + draw
		var duck := _animal(life, "animals:duck", at)
		duck.pos.y = life.water_top(at.x, at.z) - Wildlife.DIP * WorldData.CELL
		duck.home = duck.pos
		duck.floor_wet = true
		for i in 2400:
			life.update(0.05)
			steps += 1
			if duck.flying:
				aloft += 1
			var cell := Vector2(duck.pos.x, duck.pos.z) / WorldData.CELL
			if not pond.has_point(cell):
				ashore += 1
				far = maxf(far, maxf(maxf(pond.position.x - cell.x, cell.x - pond.end.x), maxf(pond.position.y - cell.y, cell.y - pond.end.y)))
	_check(aloft < steps / 5 and ashore > 0 and far < Wildlife.SHORE / WorldData.CELL + 1.0,
		"a duck paddles, walks the bank near its pond and flies seldom (%d of %d aloft, %d ashore, %.1f cells out)" % [aloft, steps, ashore, far])
	var lost := life.animals[0]
	lost.pos = Vector3(lost.home.x - 9.0, life.ground(lost.home.x - 9.0, lost.home.z), lost.home.z)
	lost.target = lost.pos
	lost.idle = 0.0
	for i in 1200:
		life.update(0.05)
	_check(Vector2(lost.pos.x - lost.home.x, lost.pos.z - lost.home.z).length() < 6.0, "one frightened far off its water walks back to it")
	life.density = 1.0
	_check(life.wanted("animals:frog") == 0, "no frogs while it is dry")
	life.clock.puddles = 1.0
	_check(is_equal_approx(life.wanted("animals:frog"), AiRules.SPECIES["animals:frog"].count * life.density), "frogs come out after rain")
	var season: int = life.clock.season
	life.clock.season = life.clock.WINTER
	_check(life.wanted("animals:duck") == 0 and life.wanted("animals:butterfly") == 0,
		"no ducks and no butterflies in winter")
	_check(is_equal_approx(life.wanted("animals:rabbit"), AiRules.SPECIES["animals:rabbit"].count * life.density), "rabbits stay in winter")
	life.clock.season = season
	life.animals.clear()
	# None is let in meanwhile: one that came up beside the frog jostled it.
	life._refills.clear()
	life._refill_round.clear()
	life.respawn_timer = 0.0
	var bank := Vector3(px - 2.0, 0.0, pz + 2.0) * WorldData.CELL
	bank.y = life.ground(bank.x, bank.z)
	var frog := _animal(life, "animals:frog", bank)
	frog.home = Vector3(px + 0.5, 0.0, pz + 2.0) * WorldData.CELL
	frog.think = 100.0
	frog.target = bank + Vector3(0.0, 0.0, 1.5)
	var leapt := 0.0
	for i in 130:
		life.update(0.05)
		leapt = maxf(leapt, frog.lift)
	_check(leapt > 0.1 and frog.pos.distance_to(frog.target) < 0.05, "a frog hops along on land (%.2f high, %.2f to go)" % [leapt, frog.pos.distance_to(frog.target)])
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
			w.set_cell(x, 5, z, Mat.GRASS)


## Bodies on the ground push each other apart, and a heavy one pushes a person back.
func _test_jostle(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var person := Who.new()
	person.position = Vector3(100.0, 6.0, 100.0) * WorldData.CELL
	life.people = [person]
	var at := Vector3(40.0, 0.0, 120.0) * WorldData.CELL
	at.y = life.ground(at.x, at.z)
	var one := _animal(life, "animals:deer", at)
	var two := _animal(life, "animals:deer", at + Vector3(0.05, 0.0, 0.0))
	one.think = 100.0
	two.think = 100.0
	for i in 5:
		life.update(0.05)
	var apart := Wildlife.radius(AiRules.SPECIES["animals:deer"]) * 2.0
	_check(one.pos.distance_to(two.pos) > apart * 0.95, "two deer do not stand in one another (%.2f)" % one.pos.distance_to(two.pos))
	life.animals.clear()
	var bear := _animal(life, "animals:bear", person.position + Vector3(0.1, 0.0, 0.0))
	bear.pos.y = life.ground(bear.pos.x, bear.pos.z)
	bear.think = 100.0
	life.update(0.05)
	_check(life.pushes[0].x < -0.1, "a bear pushes a person back (%v)" % life.pushes[0])
	_test_butterflies(life, at)


## A butterfly (a flyer with no hop frames) either flies or sits still where it landed:
## it does not hop about on the ground nor get shoved by the one beside it.
func _test_butterflies(life: Wildlife, at: Vector3) -> void:
	life.animals.clear()
	var one := _animal(life, "animals:butterfly", at)
	var two := _animal(life, "animals:butterfly", at + Vector3(0.02, 0.0, 0.0))
	var still := true
	var flew := false
	for i in 200:
		life.update(0.05)
		for a: Wildlife.Animal in [one, two]:
			if a.flying:
				flew = true
			elif not flew and a.pos.distance_to(a.target) > 0.001:
				still = false
		if flew:
			break
	_check(Wildlife.sits_still(AiRules.SPECIES["animals:butterfly"]) and not Wildlife.sits_still(AiRules.SPECIES["animals:sparrow"]),
		"a butterfly sits still, a sparrow hops about")
	_check(still and (flew or one.pos.distance_to(at) < 0.001 and two.pos.distance_to(at) < 0.03),
		"butterflies on the ground sit where they landed until they fly (%.3f)" % one.pos.distance_to(at))


## A blow lands on the animal in front of the one who strikes, not on one behind; a hit
## animal flees, whether it fears people or not; with no health left it dies and leaves
## its carcass on the ground; one with no `health` cannot be hit.
func _test_hunting(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var person := Who.new()
	person.position = Vector3(60.0, 6.0, 60.0) * WorldData.CELL
	life.people = [person]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var north := person.position + Vector3(0.0, 0.0, -1.1)
	var deer := _animal(life, "animals:deer", north)
	deer.health = AiRules.SPECIES["animals:deer"].health
	var behind := _animal(life, "animals:hedgehog", person.position + Vector3(0.0, 0.0, 1.2))
	behind.health = AiRules.SPECIES["animals:hedgehog"].health
	_check(life.in_front(person.position, Vector2(0, -1)) == deer and life.in_front(person.position, Vector2(0, 1)) == behind,
		"a blow lands on the animal in front, the one behind only facing it")
	_check(actions.strike(person, false).is_empty(), "a hand that is no weapon strikes only an animal right by the body")
	var was := deer.health
	var done := actions.strike(person)
	_check(done.get("hit", false) and deer.health == was - 1 and not deer.gone, "bare hands hit the deer once (%d of %d)" % [deer.health, was])
	_check(done.has("animal") and done.animal == deer.id, "the reply names the animal struck, for the client to draw it flinching")
	# It takes fright as the blow meets it (Wildlife.hurt), half the swing on, not before.
	var stood := deer.pos
	life.update(0.05)
	_check(deer.state != "flee" and deer.pos.distance_to(stood) < 0.001, "the hit deer stays till the blow meets it (%s)" % deer.state)
	for i in 10:
		life.update(0.05)
	_check(deer.state == "flee" and deer.target.z < north.z, "the hit deer flees away from the blow")
	# The hedgehog fears nobody, yet a hit one runs off.
	life.animals.erase(deer)
	behind.pos = north
	behind.target = north
	life.update(0.05)
	var calm := behind.state
	life.hurt(behind, 1, person.position)
	life.update(0.05)
	_check(calm != "flee" and behind.state == "flee", "a hedgehog that fears no one flees once hit (%s)" % calm)
	life.animals.append(deer)
	behind.pos = person.position + Vector3(0.0, 0.0, 3.0)
	deer.pos = north
	var key := WorldData.chunk_key(floori(north.x / WorldData.CELL), floori(north.z / WorldData.CELL))
	var lying: int = w.drops.get(key, []).size()
	person.item = "tools:steel_sword"
	var left := deer.health
	var blows := 0
	while not deer.gone and blows < 20:
		actions.strike(person)
		blows += 1
	var carcass: Array = w.drops.get(key, []).filter(func(d: Array) -> bool: return d[0] == "animals:carcass")
	# (Its trophy lies by it only as luck has it: specimens_test.)
	var trophy: int = w.drops.get(key, []).filter(func(d: Array) -> bool: return d[0] == AiRules.SPECIES[deer.kind].trophy).size()
	_check(deer.gone and blows == ceili(float(left) / Tools.of("tools:steel_sword").power) and carcass.size() == 1
		and w.drops[key].size() == lying + 1 + trophy, "a steel sword kills the deer in %d blows and its carcass lies there" % blows)
	# The deer has frames of death too, so its carcass lies as its body: put away, so that the
	# boar's below is the only body there.
	w.drops[key] = w.drops[key].filter(func(d: Array) -> bool:
		return not (d[3] is Dictionary and d[3].get("body", "") == "animals:deer"))
	# A boar has frames of death: killed, it lies where it stood, turned the way it went,
	# its carcass naming it for the clients to draw (Creatures.show_bodies), apart from any
	# heap.
	var boar := _animal(life, "animals:boar", north + Vector3(0.1, 0.0, 0.0))
	boar.health = 1
	boar.vel = Vector2(0.0, -2.0)
	var fell := boar.pos
	actions.strike(person)
	var bodies: Array = w.drops.get(key, []).filter(func(d: Array) -> bool:
		return d[3] is Dictionary and d[3].get("body", "") == "animals:boar")
	_check(boar.gone and bodies.size() == 1 and bodies[0][0] == "animals:carcass" and bodies[0][1] == fell
		and is_equal_approx(bodies[0][2], Vector2(0.0, -2.0).angle()),
		"a boar killed lies where it stood, the way it went, its carcass naming it (%s)" % [bodies])
	w.heap_drop("animals:carcass", fell, 1)
	_check(bodies[0][3] is Dictionary and bodies[0][3].get("body", "") == "animals:boar" and int(bodies[0][3].n) == 1,
		"a carcass dropped by it does not heap onto the body (%s)" % [bodies[0]])
	# It lies till a hand takes it: the pickup by the feet, which takes the carcass beside
	# it, leaves the body (a kill in melee falls right by them); a tap takes it as a carcass.
	var had := person.inventory.count("animals:carcass")
	actions.pick_up_near(person, WorldActions.PICKUP_ALL, true)
	var lies: Array = w.drops.get(key, []).filter(func(d: Array) -> bool: return WorldActions.is_body(d))
	_check(person.inventory.count("animals:carcass") > had and lies.size() == 1 and lies[0][1] == fell,
		"the pickup by the feet takes the carcass beside it, not the boar's body (%s)" % [lies])
	had = person.inventory.count("animals:carcass")
	_check(actions.pick_up(person, key, w.drops[key].find(lies[0])) and person.inventory.count("animals:carcass") == had + 1
		and not w.drops.get(key, []).any(func(d: Array) -> bool: return WorldActions.is_body(d)),
		"a hand takes the body into the bag, a carcass as any")
	# The action button takes a body lying before the feet as a tap does (body_ahead,
	# take_body), not one behind them; an animal in front is struck first.
	var second := _animal(life, "animals:boar", north + Vector3(0.1, 0.0, 0.0))
	second.health = 1
	actions.strike(person)
	var ahead: Array = actions.body_ahead(person)
	person.facing = Vector2i(0, 1)
	var turned: Array = actions.body_ahead(person)
	person.facing = Vector2i(0, -1)
	_check(second.gone and ahead.size() == 2 and WorldActions.is_body(w.drops[ahead[0]][ahead[1]]) and turned.is_empty()
		and actions.front_kind(person) == "take",
		"the action button would take the body before the feet, not turned away from it (%s, %s)" % [ahead, actions.front_kind(person)])
	var third := _animal(life, "animals:boar", north + Vector3(-0.1, 0.0, 0.0))
	third.health = 50
	_check(actions.front_kind(person) == "hit" and actions.act_in_front(person, 40).get("hit", false) and not third.gone,
		"with a living boar in front the action button strikes it, not the body")
	life.animals.erase(third)
	had = person.inventory.count("animals:carcass")
	done = actions.act_in_front(person, 40)
	_check(done.get("work", "") == "reach" and person.inventory.count("animals:carcass") == had + 1
		and actions.body_ahead(person).is_empty(), "the action button takes the body into the bag (%s)" % [done])
	var fly := _animal(life, "animals:butterfly", north)
	_check(fly.health == 0 and life.in_front(person.position, Vector2(0, -1)) != fly and actions.strike(person).is_empty(),
		"a butterfly cannot be hit: the swing finds nothing")
	life.animals.erase(fly)
	_test_shooting(w, life, actions, person)


## A bow shoots an arrow out of the bag at the first animal ahead within its range, and
## the arrow lies where it fell; a wall in the way stops it; a spear is thrown out of the
## bag itself; with nothing to shoot the bow only says so.
func _test_shooting(w: WorldData, life: Wildlife, actions: WorldActions, person: Who) -> void:
	life.animals.clear()
	var far := person.position + Vector3(0.0, 0.0, -6.0)
	var deer := _animal(life, "animals:deer", far)
	deer.health = AiRules.SPECIES["animals:deer"].health
	person.item = "tools:wooden_bow"
	person.inventory.add("tools:wooden_bow", 1)
	_check(actions.shoot(person).get("swing", 0.0) == WorldActions.IDLE_SWING and person.said.back().begins_with("Nothing to shoot"),
		"a bow with no arrows only says so")
	person.inventory.add("tools:arrow", 3)
	var was := deer.health
	_sure_shot()
	var done := actions.shoot(person)
	var key := WorldData.chunk_key(floori(far.x / WorldData.CELL), floori(far.z / WorldData.CELL))
	var arrows: Array = w.drops.get(key, []).filter(func(d: Array) -> bool: return d[0] == "tools:arrow")
	_check(done.get("hit", false) and deer.health == was - Items.get_item("tools:wooden_bow").power and person.inventory.count("tools:arrow") == 2
		and arrows.size() == 1 and done.shot[0] == "tools:arrow", "an arrow hits the deer 6 away and lies by it")
	# A wall of stone halfway: the arrow stops at it.
	var mid := Vector3i((person.position / WorldData.CELL).floor()) + Vector3i(0, 1, -6)
	for dx in range(-3, 4):
		for dy in range(-1, 3):
			w.set_cell(mid.x + dx, mid.y + dy, mid.z, Mat.STONE)
	deer.pos = far
	was = deer.health
	_sure_shot()
	done = actions.shoot(person)
	_check(not done.get("hit", true) and deer.health == was and done.shot[2].z > mid.z * WorldData.CELL, "a wall in the way stops the arrow")
	for dx in range(-3, 4):
		for dy in range(-1, 3):
			w.set_cell(mid.x + dx, mid.y + dy, mid.z, Mat.AIR)
	person.item = "tools:flint_spear"
	person.inventory.add("tools:flint_spear", 1)
	_sure_shot()
	done = actions.shoot(person)
	_check(done.get("hit", false) and person.inventory.count("tools:flint_spear") == 0, "a spear is thrown out of the bag and hits")
	_test_shot_up_tree()


## A squirrel fled up a tall tree is shot from the ground (a player's report: the arrows
## flew the other way): the crown's leaves and its own trunk do not stop the arrow, and
## the arrow and its body fall to the ground by the trunk, not onto the crown; a bird in
## flight still cannot be shot.
func _test_shot_up_tree() -> void:
	var size := WorldData.CHUNK * 3
	var w := WorldData.new(32, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var person := Who.new()
	person.position = Vector3(size / 2.0, 6.0, size / 2.0) * WorldData.CELL
	life.people = [person]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var tx := floori(person.position.x / WorldData.CELL) + 3
	var tz := floori(person.position.z / WorldData.CELL) - 3
	for y in range(6, 20):
		w.set_cell(tx, y, tz, Mat.LOG)
	for y in range(14, 20):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx != 0 or dz != 0:
					w.set_cell(tx + dx, y, tz + dz, Mat.LEAVES)
	var foot := Vector3(tx + 0.5, 6.0, tz + 0.5) * WorldData.CELL
	var squirrel := _animal(life, "animals:squirrel", foot + Vector3(0.0, 13.0 * WorldData.CELL, 0.0))
	squirrel.foot = foot
	squirrel.crown = Vector3(foot.x, 20.0 * WorldData.CELL, foot.z)
	squirrel.perched = true
	squirrel.health = 1
	person.item = "tools:wooden_bow"
	person.inventory.add("tools:wooden_bow", 1)
	person.inventory.add("tools:arrow", 3)
	_sure_shot()
	var done := actions.shoot(person, squirrel.pos)
	var lying := []
	for key: Vector2i in w.drops:
		lying.append_array(w.drops[key])
	var arrow: Array = lying.filter(func(d: Array) -> bool: return d[0] == "tools:arrow")
	var body: Array = lying.filter(func(d: Array) -> bool: return WorldActions.is_body(d))
	_check(done.get("hit", false) and squirrel.gone, "an arrow hits a squirrel up a tall tree through its crown (%s)" % [done])
	_check(arrow.size() == 1 and arrow[0][1].y < 7.0 * WorldData.CELL and body.size() == 1 and body[0][1].y < 7.0 * WorldData.CELL,
		"the arrow and the body fall to the ground by the trunk (%s)" % [lying])
	var sparrow := _animal(life, "animals:sparrow", foot + Vector3(0.0, 21.0 * WorldData.CELL, 0.0))
	sparrow.flying = true
	sparrow.health = 1
	_check(life.in_front(person.position, Vector2(1, -1), 30.0, 0.9, true) == null, "a bird in flight is not shot")
	life.animals.erase(sparrow)


## Seeds the dice so the next two rolls send the shot down the middle of its wedge
## (ActionsFight.shoot; the wedge itself is tested in skills_test).
func _sure_shot() -> void:
	for seed_i in 1000:
		Dice.reseed(seed_i)
		if absf(Dice.unit() + Dice.unit() - 1.0) < 0.02:
			Dice.reseed(seed_i)
			return


## A person stepping quietly (Character.quiet) is noticed at Wildlife.QUIET_NOTICE of the
## usual distance: a rabbit between the two grazes on, nearer it bolts, and once it
## flees the quiet step does not calm it.
func _test_stalking(w: WorldData) -> void:
	var person := Stalker.new()
	person.position = Vector3(40.0, 6.0, 40.0) * WorldData.CELL
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.people = [person]
	life._settle_timer = -INF
	var sight: float = AiRules.SPECIES["animals:rabbit"].sight
	var between := sight * Wildlife.WARY * (1.0 + Wildlife.QUIET_NOTICE) / 2.0
	var at := person.position + Vector3(between, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var rabbit := _animal(life, "animals:rabbit", at)
	person.hush = true
	for i in 4:
		life.update(0.05)
	_check(rabbit.state != "flee", "a rabbit does not notice a person stalking at %.1f" % between)
	var looks := Wildlife.ALERT_NOTICE if rabbit.state == "alert" else 1.0
	_check(is_equal_approx(life.mind(rabbit)[15], sight * Wildlife.WARY * Wildlife.QUIET_NOTICE * looks),
		"the AI's debug shows the nearer notice of the stalking one")
	person.hush = false
	rabbit.think = 0.0
	life.update(0.05)
	_check(rabbit.state == "flee" and rabbit.cause == "person", "but notices one walking at the full pace")
	person.hush = true
	for i in 4:
		life.update(0.05)
	_check(rabbit.state == "flee", "and keeps fleeing however quietly they go on")
	life.animals.clear()
	var near := person.position + Vector3(sight * Wildlife.WARY * Wildlife.QUIET_NOTICE * 0.7, 0.0, 0.0)
	near.y = life.ground(near.x, near.z)
	rabbit = _animal(life, "animals:rabbit", near)
	life.update(0.05)
	_check(rabbit.state == "flee", "a rabbit notices a person stalking too close")
	# The skill of hunting brings one stalking up to 30 % nearer at its last level.
	var hunt: Dictionary = preload("res://src/shared/content/skills.gd").of_role("hunt")
	person.skills.gain("hunt", preload("res://src/shared/content/skills.gd").need(hunt, hunt.levels))
	rabbit.state = "wander"
	_check(is_equal_approx(life.notice(rabbit, sight, person), sight * Wildlife.WARY * Wildlife.QUIET_NOTICE * 0.7),
		"a hunter of the last level is noticed stalking 30 %% nearer (%.2f)" % life.notice(rabbit, sight, person))
	person.hush = false
	_check(is_equal_approx(life.notice(rabbit, sight, person), sight * Wildlife.WARY), "walking, the skill does not help")


class Stalker extends Who:
	var hush := false
	var skills := preload("res://src/shared/game/player/skill_set.gd").new()

	func quiet() -> bool:
		return hush


func _animal(life: Wildlife, kind: String, at: Vector3) -> Wildlife.Animal:
	var a := Wildlife.Animal.new()
	a.kind = kind
	a.pos = at
	a.target = at
	a.radius = Wildlife.radius(AiRules.SPECIES[kind])
	life.animals.append(a)
	# Not by _add, so the animals by kind (Wildlife._kin) are dropped here: a test that
	# clears `animals` and puts in as many as were there kept the old lists.
	life._kin_of = -1
	return a


## The animals on a player's screen are looked at: a rectangle the client told, turned
## with the camera, else a circle of NEAR.
func _test_looked(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var east := _animal(life, "animals:deer", Vector3(8.0, 1.0, 0.0))
	var south := _animal(life, "animals:deer", Vector3(0.0, 1.0, 8.0))
	var far := _animal(life, "animals:deer", Vector3(20.0, 1.0, 0.0))
	var farther := _animal(life, "animals:deer", Vector3(30.0, 1.0, 0.0))
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2(10.0, 5.0)]])
	_check(east.near and not south.near and not far.near, "a screen wider than tall shows the deer east, not the one south")
	life.look_from([[Vector3.ZERO, Vector2(0.0, 1.0), Vector2(10.0, 5.0)]])
	_check(south.near and not east.near, "the camera turned, the screen shows the deer south instead")
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2.ZERO]])
	_check(east.near and south.near and far.near and not farther.near, "with no screen told, a circle of NEAR is looked at")
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2(100.0, 100.0)]])
	_check(far.near and not farther.near, "a screen told too wide is taken as at most NEAR each way")
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2(10.0, 5.0)], [Vector3(30.0, 1.0, 10.0), Vector2(1.0, 0.0), Vector2(5.0, 12.0)]])
	_check(east.near and farther.near and not far.near, "a second player's screen shows the deer by them too")
	# Past the screen by more than OUT_MARGIN no one is about to see it: it steps seldom.
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2(10.0, 5.0)]])
	_check(not east.out and not south.out and far.out and farther.out, "a deer just off the screen is not out, those far past it are")
	var off := _animal(life, "animals:deer", Vector3(18.0, 1.0, 0.0))
	life.look_from([[Vector3.ZERO, Vector2(1.0, 0.0), Vector2(10.0, 5.0)]])
	_check(not off.near and off.out == (18.0 > 10.0 + Wildlife.OUT_MARGIN), "out goes by the screen and the margin")
	off.out = true
	off.near = false
	life.animals = [off]
	off.away = 0.0
	off.wait = 0.0
	life.update(0.05)
	_check(is_equal_approx(off.wait, Wildlife.OUT_STEP - 0.05), "one out of sight waits OUT_STEP for its next step (%.2f)" % off.wait)
	# After a long frame all are due at once: at most FAR_MOST step in one update, the
	# rest in the next.
	life.animals = []
	for i in Wildlife.FAR_MOST + 10:
		var d := _animal(life, "animals:deer", Vector3(40.0 + i, 1.0, 0.0))
		d.near = false
		d.out = true
		d.wait = 0.0
	life.update(0.1)
	var first: Array = life.moved.duplicate()
	life.update(0.01)
	var both := {}
	for d in first + life.moved:
		both[d] = true
	_check(first.size() == Wildlife.FAR_MOST and both.size() == life.animals.size(),
		"at most FAR_MOST far steps an update, the rest the next (%d, %d of %d)" % [first.size(), both.size(), life.animals.size()])


class Torchbearer extends RefCounted:
	var position := Vector3.ZERO
	var held: Array = []

	func lights_held() -> Array:
		return held


## A burning campfire keeps the animals that fear fire off, and they do not wander up to
## it; put out, it keeps nobody off. A torch in a hand scares even one that does not fear
## people, but not a hungry pack of meat eaters in winter; fish do not care about fire.
func _test_fire(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.people = [Who.new()]
	var placed := Placed.new()
	var cell := Vector3i(40, 6, 40)
	var fire := {"item": "core:campfire", "cell": cell, "items": null, "lit": true, "turn": 0}
	placed.things.append(fire)
	placed.scarers.append(fire)
	life.placed = placed
	var middle := Placed.center(fire)
	var at := middle + Vector3(2.0, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var deer := _animal(life, "animals:deer", at)
	for i in 40:
		life.update(0.05)
	_check(deer.pos.distance_to(middle) > 4.0 and deer.pos.x > at.x, "a deer runs from a burning campfire (%.1f away)" % deer.pos.distance_to(middle))
	var spec: Dictionary = AiRules.SPECIES["animals:deer"]
	deer.state = "wander"
	_check(life._fire_near(deer, spec, middle + Vector3(1.0, 0.0, 0.0)) != null, "a deer does not wander up to the fire")
	fire.lit = false
	life._find_fires()
	_check(life._fire_near(deer, spec, middle + Vector3(1.0, 0.0, 0.0)) == null, "a fire put out keeps nobody off")

	var bearer := Torchbearer.new()
	bearer.position = middle
	bearer.held = ["tools:torch"]
	life.people = [bearer]
	life._find_fires()
	var bear := _animal(life, "animals:bear", middle + Vector3(1.5, 0.0, 0.0))
	_check(not AiRules.is_threat("animals:bear", AiRules.HUMAN) and life._fire_near(bear, AiRules.SPECIES["animals:bear"]) != null,
		"a bear that does not fear people fears a torch in a hand")
	var wolf := _animal(life, "animals:wolf", middle + Vector3(1.5, 0.0, 0.0))
	var wolves: Dictionary = AiRules.SPECIES["animals:wolf"]
	_check(life._fire_near(wolf, wolves) != null, "a wolf keeps off a torch")
	wolf.hunger = 1.0
	life.clock.season = Clock.WINTER
	_check(life._fire_near(wolf, wolves) == null, "a hungry pack in winter comes up to a torch")
	fire.lit = true
	life._find_fires()
	_check(life._fire_near(wolf, wolves) != null, "but not up to a campfire")
	var fish := _animal(life, "animals:perch", middle + Vector3(1.0, 0.0, 0.0))
	_check(life._fire_near(fish, AiRules.SPECIES["animals:perch"]) == null, "a fish does not care about fire")


class Owner extends Who:
	var id := 5


## No wild animals come to `life`'s chunks while a test runs it: a fox settled there at
## random would frighten the test's hare away (the tame flee from threats too).
func _alone(life: Wildlife) -> void:
	for key: Vector2i in life.world.chunks:
		life._settled[key] = true
	life.respawn_timer = -INF


## Taming by hand (ActionsTame): a hare does not flee from one holding a carrot, is fed
## from the hand three times and is then theirs, follows them, stays when told, is shorn
## with a knife once its wool has grown, has young with another fed tame one staying
## beside it, is not struck by another, and is kept in a save.
func _test_taming(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	_alone(life)
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var who := Owner.new()
	who.position = Vector3(60.0, 6.0, 60.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	life.people = [who]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var kind := "animals:rabbit"
	var spec: Dictionary = AiRules.SPECIES[kind]
	var at := who.position + Vector3(0.0, 0.0, -0.8)
	at.y = life.ground(at.x, at.z)
	var hare := _animal(life, kind, at)
	hare.health = spec.health
	who.item = "plants:carrot"
	who.inventory.add("plants:carrot", 5)
	var fled := false
	for i in 10:
		life.update(0.05)
		fled = fled or hare.state == "flee"
	_check(not fled, "a hare does not run from one holding a carrot")
	hare.pos = at
	_check(actions.front_kind(who) == "feed", "the action button feeds it")
	for i in spec.tame_feeds:
		hare.pos = at
		actions.act_in_front(who, 100)
	_check(hare.owner == 5 and who.inventory.count("plants:carrot") == 5 - spec.tame_feeds,
		"fed %d times from the hand, it is tame: owner %d" % [spec.tame_feeds, hare.owner])
	who.position += Vector3(4.0, 0.0, 0.0)
	who.position.y = life.ground(who.position.x, who.position.z)
	for i in 160:
		life.update(0.05)
	_check(hare.pos.distance_to(who.position) <= Wildlife.TAME_ROAM + 0.3, "a tame hare follows its owner, staying near (%.1f away)" % hare.pos.distance_to(who.position))
	# Tell it to stay, with an empty hand.
	who.item = ""
	hare.pos = who.position + Vector3(0.0, 0.0, -0.8)
	_check(actions.front_kind(who) == "stay", "an empty hand tells a tame one to stay")
	actions.act_in_front(who, 100)
	_check(hare.stay.is_finite(), "it stays")
	# Shear it once its wool has grown.
	who.item = "tools:flint_knife"
	who.inventory.add("tools:flint_knife", 1)
	hare.shorn_at = life.clock.now() - spec.wool_days - 0.1
	_check(actions.front_kind(who) == "shear", "a knife shears a tame hare's grown wool")
	actions.act_in_front(who, 100)
	_check(who.inventory.count(spec.wool) == 1 and not actions.gives_now(hare), "a tuft of fluff into the bag")
	_check(actions.front_kind(who) != "shear", "then it grows again")
	# Another's tame hare is not struck.
	var stranger := Who.new()
	stranger.position = who.position
	stranger.item = "tools:flint_knife"
	stranger.facing = who.facing
	var health := hare.health
	actions.strike(stranger)
	_check(hare.health == health and not hare.gone, "another does not strike one's tame hare")
	# A pair staying together, fed within a day, has a young one.
	var mate := _animal(life, kind, hare.stay + Vector3(0.5, 0.0, 0.0))
	mate.owner = 5
	mate.stay = mate.pos
	hare.fed_at = life.clock.now()
	mate.fed_at = life.clock.now()
	var before := life.animals.size()
	actions.step_herds(WorldActions.HERD_EVERY)
	_check(life.animals.size() == before + 1 and life.animals[-1].owner == 5 and life.animals[-1].stay.is_finite(),
		"a fed pair staying together has a young one, also tame")
	actions.step_herds(WorldActions.HERD_EVERY)
	_check(life.animals.size() == before + 1, "not again before its breed_days")
	# Kept in a save: what tamed_list writes, through JSON, comes back.
	var saved: Variant = JSON.parse_string(JSON.stringify(life.tamed_list()))
	var again := Wildlife.new()
	again.world = w
	again.clock = Clock.new()
	again.add_tamed(saved)
	_check(again.animals.is_empty(), "the tame ones of a save wait for the animals to start")
	again.start(1)
	var tame := again.animals.filter(func(a: Wildlife.Animal) -> bool: return a.owner == 5)
	_check(tame.size() == 3 and tame[0].stay.is_finite(), "the tame ones come back from a save: %d" % tame.size())
	# The tame ones do not go with the wild when their land is forgotten or the kind thinned.
	life._thin(kind, 100, hare.pos)
	_check(not hare.gone, "a tame hare is not thinned out")


## A whistle (ActionsTame.whistle, the gesture that `calls`): one's own animals that hear it and wait get up and come; not one
## out of its species' `whistle_reach`, on her eggs, shut in, a teammate's or a wild one. Another, once none waits, leaves
## those at hand here; one within the whistle going on does nothing.
func _test_whistle(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	_alone(life)
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var who := Owner.new()
	who.position = Vector3(60.0, 6.0, 60.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	life.people = [who]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var kind := "animals:rabbit"
	var reach: float = AiRules.SPECIES[kind].whistle_reach * WorldData.CELL
	_check(reach > 12.0, "a whistle is heard farther than a word (%.0f units)" % reach)
	actions.whistle(who, 1.0)
	_check(who.said.is_empty(), "one with no animals whistles to no one")
	var tame := func(off: float, owner := 5) -> Wildlife.Animal:
		var a := _animal(life, kind, who.position + Vector3(off, 0.0, 0.0))
		a.owner = owner
		a.stay = a.pos if owner >= 0 else Vector3.INF
		return a
	var near: Wildlife.Animal = tame.call(reach - 1.0)
	var far: Wildlife.Animal = tame.call(reach + 1.0)
	var sits: Wildlife.Animal = tame.call(2.0)
	sits.brood = Vector3i(1, 2, 3)
	var theirs: Wildlife.Animal = tame.call(3.0, 6)
	var wild: Wildlife.Animal = tame.call(4.0, -1)
	var shut: Wildlife.Animal = tame.call(5.0)
	life.house(shut, Vector3i(70, 6, 60))
	actions.whistle(who, 2.0)
	_check(near.stay == near.pos and who.said.is_empty(), "a whistle within the one going on is none")
	who.vitals.asleep = true
	actions.whistle(who, 5.0)
	who.vitals.asleep = false
	_check(near.stay == near.pos and who.said.is_empty(), "nor does one asleep whistle")
	actions.whistle(who, 10.0)
	_check(not near.stay.is_finite() and far.stay == far.pos and sits.stay == sits.pos and sits.brood != null and theirs.stay == theirs.pos
		and wild.owner == -1 and shut.stay.is_finite() and shut in life.housed, "one's own that hears it comes, no other")
	_check(who.said == [Lang.f("[come_to_the_whistle]", [1])], "and it is said how many: %s" % [who.said])
	actions.whistle(who, 20.0)
	_check(not near.stay.is_finite() and who.said[-1] == Lang.f("[come_to_the_whistle]", [1]), "one still on its way is called again, not left there")
	near.pos = who.position + Vector3(1.5, 0.0, 0.0)
	actions.whistle(who, 30.0)
	_check(near.stay == near.pos and far.stay == far.pos and who.said[-1] == Lang.f("[wait_here_n]", [1]), "with all of them here a whistle leaves them here")
	actions.whistle(who, 40.0)
	_check(not near.stay.is_finite(), "and the next calls them again")
	near.pos = far.pos
	near.stay = near.pos
	actions.whistle(who, 50.0)
	_check(near.stay == near.pos and who.said[-1] == Lang.t("[none_hears_the_whistle]"), "too far for any of them, it is said that none hears")
	var hears: Dictionary = AiRules.SPECIES[kind]
	AiRules.SPECIES[kind] = hears.merged({"whistle_reach": 0}, true)
	near.pos = who.position + Vector3(1.0, 0.0, 0.0)
	near.stay = near.pos
	actions.whistle(who, 60.0)
	_check(near.stay == near.pos, "a species that heeds no whistle stays where it was told")
	AiRules.SPECIES[kind] = hears


## A trap far from every player (ActionsTame.step_far_traps): with no animal about, its
## bait still catches a hare by chance over the days of the clock, on the ground of a
## hare's biome only, and not while a player is near or the trap is empty or full.
func _test_far_trap(life: Wildlife, actions: WorldActions, trap: Dictionary, who) -> void:
	var kind := "animals:rabbit"
	var spec: Dictionary = AiRules.SPECIES[kind]
	_check(float(spec.get("trap_days", 0.0)) > 0.0, "a hare has its trap_days")
	# The hares caught near it so far left their district short (WildlifeHerds): a district
	# hunted out catches nothing; one full again does.
	var d: Vector2i = life.district_of(Placed.center(trap))
	life.herds[d] = {kind: 0.0}
	_check(actions.far_catch_chance(kind, trap, 30.0) == 0.0, "a far trap where the hares are hunted out catches none")
	life.herds.clear()
	life.fear.clear()
	var traps := {trap.cell: trap}
	trap.items.add("plants:carrot", 1)
	actions.people = [who]
	actions.step_far_traps(traps)
	life.clock.day += 30
	actions.step_far_traps(traps)
	_check(trap.items.count("tools:live_rabbit") == 0, "a trap a player is near catches nothing by chance")
	actions.people = []
	trap.items.add("tools:live_rabbit", 1)
	life.clock.day += 30
	actions.step_far_traps(traps)
	_check(trap.items.count("tools:live_rabbit") == 1 and trap.items.count("plants:carrot") == 2,
		"a full far trap catches no other")
	trap.items.remove("tools:live_rabbit", 1)
	var b: int = life.world.biome_at(trap.cell.x, trap.cell.z)
	var lives := Wildlife.lives_in(spec, b) > 0.0
	_check(is_equal_approx(actions.far_catch_chance(kind, trap, 1.0), (1.0 - exp(-1.0 / spec.trap_days)) if lives else 0.0),
		"the chance over a day is the hare's trap_days one where hares live, none elsewhere")
	if not lives:
		life.clock.day += 30
		actions.step_far_traps(traps)
		_check(trap.items.count("tools:live_rabbit") == 0, "a far trap off a hare's biomes catches none")
	# Where hares live (any ground, while the hare has no biomes):
	var biomes: Array = spec.biomes
	spec.biomes = [] if not lives else biomes
	life.clock.day += 30
	actions.step_far_traps(traps)
	spec.biomes = biomes
	_check(trap.items.count("tools:live_rabbit") == 1 and trap.items.count("plants:carrot") == 1,
		"a far trap left for days where hares live has a hare in it and a carrot eaten")
	trap.items.remove("tools:live_rabbit", 1)
	trap.items.remove("plants:carrot", trap.items.count("plants:carrot"))
	life.clock.day += 30
	actions.step_far_traps(traps)
	_check(trap.items.count("tools:live_rabbit") == 0, "a far trap with no bait catches nothing")
	trap.items.add("plants:carrot", 1)
	_test_forgotten_trap(life, actions, spec)


## A far trap whose chunk is forgotten (things set down do not keep one) still knows its
## biome from the layout (ActionsTame.trap_biome): it catches on a meadow, not on a desert.
func _test_forgotten_trap(life: Wildlife, actions: WorldActions, spec: Dictionary) -> void:
	var gen_was = life.gen
	var lay := OneBiome.new()
	life.gen = lay
	var placed: Placed = life.placed
	for biome: String in ["biomes:meadow", "biomes:desert"]:
		lay.biome = Biomes.index(biome)
		var cell := Vector3i(100000 + (0 if biome == "biomes:meadow" else 64), 6, 100000)
		var far := placed.put("tools:trap", cell)
		_check(life.world.chunk_at(cell.x, cell.z) == null, "the far trap's chunk is not kept")
		far.items.add("plants:carrot", 1)
		var traps := {far.cell: far}
		actions.people = []
		actions.step_far_traps(traps)
		life.clock.day += 30
		actions.step_far_traps(traps)
		var lives: bool = biome in spec.biomes
		_check(far.items.count("tools:live_rabbit") == (1 if lives else 0),
			"a far trap with its chunk forgotten catches on %s: %s" % [biome, lives])
		placed.things.erase(far)
	life.gen = gen_was


## Taming with a trap (ActionsTame.step_traps): a trap with a carrot in it lures a wild
## hare within its reach, which walks in, eats the carrot and sits in it as a live hare;
## taken into the bag and held, the action button lets it out tame. No bait, no hare.
func _test_trap(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	_alone(life)
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var placed := Placed.new()
	placed.world = w
	life.placed = placed
	var who := Owner.new()
	who.position = Vector3(40.0, 6.0, 40.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	life.people = []
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var kind := "animals:rabbit"
	var cell := Vector3i(floori(who.position.x / WorldData.CELL) + 2, floori(who.position.y / WorldData.CELL + 0.01), floori(who.position.z / WorldData.CELL))
	var trap := placed.put("tools:trap", cell)
	var mid := Placed.center(trap)
	var at := mid + Vector3(4.0, 0.0, 0.0) * WorldData.CELL
	at.y = life.ground(at.x, at.z)
	var hare := _animal(life, kind, at)
	for i in 20:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not hare.bait.is_finite(), "an empty trap lures nobody")
	trap.items.add("plants:carrot", 2)
	var lured := false
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
		if hare.bait.is_finite():
			lured = true
			break
	_check(lured, "a carrot in the trap lures a wild hare within its reach")
	var t0 := Time.get_ticks_msec()
	for i in 1200:
		life.update(0.05)
		if i % 40 == 39:
			actions.step_traps(WorldActions.TRAP_EVERY)
		if hare.gone:
			break
	_check(hare.gone and trap.items.count("tools:live_rabbit") == 1 and trap.items.count("plants:carrot") == 1,
		"the hare walks in, eats a carrot and sits in the trap: gone %s, %d live, %d carrots (%.1f from the trap, %d ms)"
			% [hare.gone, trap.items.count("tools:live_rabbit"), trap.items.count("plants:carrot"),
			Vector2(hare.pos.x - mid.x, hare.pos.z - mid.z).length() / WorldData.CELL, Time.get_ticks_msec() - t0])
	var other := _animal(life, kind, at)
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not other.bait.is_finite(), "a trap with a hare in it lures no other")
	_check(WorldActions.released_kind("tools:live_rabbit") == kind and WorldActions.released_kind("plants:carrot") == "",
		"a live hare is let out as a hare")
	trap.items.remove("tools:live_rabbit", 1)
	_test_far_trap(life, actions, trap, who)
	who.inventory.add("tools:live_rabbit", 1)
	who.item = "tools:live_rabbit"
	_check(actions.front_kind(who) == "release", "a live hare in the hand is let out by the action button")
	var before := life.animals.size()
	actions.act_in_front(who, 100)
	var out: Wildlife.Animal = life.animals[-1]
	_check(life.animals.size() == before + 1 and out.kind == kind and out.owner == 5 and not out.stay.is_finite()
		and who.inventory.count("tools:live_rabbit") == 0, "let out, it is tame and follows its owner")



## A bird snare (a `trap_picky` trap, backlog 2в.8): only the birds naming it come, for their
## own bait (berries call the black grouse, a carrot nobody); one caught dies in the noose and
## lies in the snare as a body, a berry eaten; with a body in it the snare calls no other; a
## live trap does not call the birds, the snare not the hare; far from players a duck is
## caught only with water within the snare's reach.
## The insect net (backlog 2г item 12, ActionsCatch): a swing at a butterfly in front takes it out of the world into
## the bag as the insect of its tint; a sweep over nothing finds nothing; held, the action button lets the insect go
## and a butterfly of its tint flies again; a case on a wall pins insects in its places and gives the last one back.
func _test_net(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	_alone(life)
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.clock.season = 1
	var who := Owner.new()
	who.position = Vector3(60.0, 6.0, 40.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	who.facing = Vector2i(0, 1)
	life.people = []
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	_check(Tools.of("animals:cord_net").get("tool", "") == "net" and WorldActions.insect_of("animals:butterfly", 3) == "animals:butterfly_blue"
		and WorldActions.insect_of("animals:butterfly", 0) == "animals:butterfly_white" and WorldActions.insect_of("animals:rabbit", 0) == "",
		"the net is a tool of the world, and each butterfly's tint is its own insect")
	var at := who.position + Vector3(0.0, 0.4, 0.6)
	var fly := _animal(life, "animals:butterfly", at)
	fly.health = AiRules.SPECIES["animals:butterfly"].health
	fly.tint = 3
	who.item = "animals:cord_net"
	who.inventory.add("animals:cord_net", 1)
	var done := actions.act_in_front(who, 0)
	_check(done.has("work") and not fly.gone and who.inventory.count("animals:butterfly_blue") == 0,
		"the butterfly is not taken as the swing starts")
	actions.step_nets(done.swing * 0.25)
	_check(not fly.gone, "nor before the net reaches it")
	actions.step_nets(done.swing * 0.5)
	_check(fly.gone and who.inventory.count("animals:butterfly_blue") == 1,
		"a swing of the net at a butterfly in front catches it into the bag as the net reaches it")
	var far := _animal(life, "animals:butterfly", who.position + Vector3(0.0, 0.4, -1.2))
	far.health = 1
	actions.act_in_front(who, 0)
	_check(not far.gone and who.inventory.count("animals:butterfly_white") == 0, "one behind the back is not caught")
	life.animals.erase(far)
	who.item = "animals:butterfly_blue"
	var before := life.animals.size()
	done = actions.act_in_front(who, 0)
	var flown: Wildlife.Animal = life.animals[-1] if life.animals.size() > before else null
	_check(not done.is_empty() and who.inventory.count("animals:butterfly_blue") == 0 and flown != null
		and flown.kind == "animals:butterfly" and flown.tint == 3 and flown.owner < 0,
		"held, the action button lets the butterfly go, wild, in its tint")
	life.animals.clear()
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var e := placed.put("animals:insect_frame", Vector3i(60, 8, 30), {"turn": 0})
	# The sweeps above may have caught one by chance.
	who.inventory.remove("animals:ladybird", who.inventory.count("animals:ladybird"))
	who.inventory.add("animals:ladybird", 2)
	who.item = "animals:ladybird"
	_check(Placed.is_case(e) and Placed.pin_action(e, "animals:ladybird") == "pin" and Placed.pin_action(e, "") == "",
		"a frame takes an insect from the hand and has none to give")
	_check(placed.tap_pin(who, e), "a tap with the insect pins it")
	e = placed.at(Vector3i(60, 8, 30))
	_check(e.top == ["animals:ladybird"] and who.inventory.count("animals:ladybird") == 1
		and Placed.pin_action(e, "animals:ladybird") == "look" and not placed.tap_pin(who, e), "the frame holds it, and a full one is looked at")
	_check(placed.take_off(who, e, 0) and who.inventory.count("animals:ladybird") == 2 and placed.at(Vector3i(60, 8, 30)).top == [""],
		"what is taken off goes back into the bag")
	var c := placed.put("animals:insect_case", Vector3i(50, 8, 30), {"turn": 0, "top": ["animals:dragonfly", "tools:stone_axe", "animals:ladybird"]})
	_check(c.top.size() == 6 and c.top[0] == "animals:dragonfly" and c.top[1] == "" and c.top[2] == "animals:ladybird",
		"a case keeps only insects in its six places")
	_check(Placed.record(c).top == c.top, "and its record carries them")


func _test_snare(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	_alone(life)
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var placed := Placed.new()
	placed.world = w
	life.placed = placed
	var who := Owner.new()
	who.position = Vector3(60.0, 6.0, 40.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	life.people = []
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	var kind := "animals:grouse"
	_check(AiRules.SPECIES[kind].get("trap_in", "") == "tools:snare" and AiRules.SPECIES["animals:duck"].get("trap_in", "") == "tools:snare",
		"the snare's bundle names it the trap of the black grouse and the duck")
	var cell := Vector3i(floori(who.position.x / WorldData.CELL) + 2, floori(who.position.y / WorldData.CELL + 0.01), floori(who.position.z / WorldData.CELL))
	var snare := placed.put("tools:snare", cell)
	_check(not snare.is_empty() and snare in placed.traps, "a snare is set down as a trap")
	var mid := Placed.center(snare)
	var at := mid + Vector3(4.0, 0.0, 0.0) * WorldData.CELL
	at.y = life.ground(at.x, at.z)
	var bird := _animal(life, kind, at)
	var hare := _animal(life, "animals:rabbit", at + Vector3(0.0, 0.0, 1.0))
	snare.items.add("plants:carrot", 1)
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not bird.bait.is_finite() and not hare.bait.is_finite(), "a carrot in a snare lures neither the grouse nor the hare")
	snare.items.remove("plants:carrot", 1)
	life.animals.erase(hare)
	life._kin_of = -1
	var trap := {"item": "tools:trap", "items": snare.items}
	snare.items.add("plants:cranberry", 2)
	_check(not WorldActions._trap_baits(trap).has(kind) and WorldActions._trap_baits(snare).has(kind),
		"berries in a live trap call no grouse, in a snare they do")
	var lured := false
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
		if bird.bait.is_finite():
			lured = true
			break
	_check(lured, "berries in the snare lure a wild grouse within its reach")
	for i in 1200:
		life.update(0.05)
		if i % 40 == 39:
			actions.step_traps(WorldActions.TRAP_EVERY)
		if bird.gone:
			break
	var body := actions.snared(snare)
	_check(bird.gone and snare.items.count("plants:cranberry") == 1 and not body.is_empty() and body[0] == AiRules.SPECIES[kind].carcass
		and body[3].get("body", "") == kind and life.bodies.any(func(b: Array) -> bool: return is_same(b[1], body)),
		"the grouse walks in, eats a berry and dies in the noose: its body lies in the snare (gone %s, %d berries, body %s)"
			% [bird.gone, snare.items.count("plants:cranberry"), body])
	var other := _animal(life, kind, at)
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not other.bait.is_finite(), "a snare with a body in it lures no other")
	life.animals.erase(other)
	life._kin_of = -1
	var drops: Array = w.drops_at(WorldData.chunk_key(cell.x, cell.z))
	drops.erase(body)
	_check(actions.snared(snare).is_empty(), "the body taken, the snare is empty again")
	var duck := "animals:duck"
	var dry: bool = not actions.trap_by_water(snare)
	if dry:
		_check(actions.far_catch_chance(duck, snare, 30.0) == 0.0, "a far snare with no water near catches no duck")
	_check(actions.far_catch_chance(kind, snare, 30.0) >= 0.0, "a far snare has a chance for the grouse")


## A fish trap (ActionsTame.step_fish_traps, backlog 2b.13) on the bottom of a pond's shallow
## edge: a roach of the pond swims into it, more readily with bait in it, and stays in it as a
## caught roach, a bait eaten; full it calls no other, frozen over it catches nothing; far from
## every player it catches the pond's fish by chance over the days, slower without bait.
func _test_fish_trap(w: WorldData) -> void:
	var px := 20
	var pz := 20
	var side := 16
	# Deep water to the north, a shelf a cell deep along the south edge.
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			var shelf := z >= pz + side - 4
			w.set_cell(x, 3, z, Mat.DIRT)
			w.set_cell(x, 4, z, Mat.DIRT if shelf else Mat.WATER)
			w.set_cell(x, 5, z, Mat.WATER)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.density = 0.0
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	life.placed = placed
	var who := Who.new()
	who.position = Vector3(px + 8.5, 6.0, pz + side + 1.5) * WorldData.CELL
	life.people = [who]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	actions.people = [who]
	# The fish's and the trap's own rolls, whatever was rolled in the tests before.
	life.rng.seed = 5
	actions._trap_rng.seed = 5
	var spot: Array = placed.put_spot(who, "tools:fish_trap", Vector3i(px + 8, 6, pz + side - 2), 40)
	_check(spot[0] != null and spot[0].y == 5, "a fish trap goes on the bottom of the shallow water (%s)" % [spot[0]])
	_check(placed.put_spot(who, "tools:fish_trap", Vector3i(px + 8, 6, pz + 4), 40)[0] == null,
		"not into water deeper than a cell")
	var chest: Variant = placed.put_spot(who, "tools:chest", Vector3i(px + 8, 6, pz + side - 2), 40)[0]
	_check(chest == null or w.get_cell(chest.x, chest.y, chest.z) != Mat.WATER, "a chest goes into no water")
	var trap := placed.put("tools:fish_trap", spot[0])
	_check(placed.traps.has(trap) and WorldActions.is_fish_trap(trap), "it is looked at with the traps")
	var mid := Placed.center(trap)
	var top := (5.0 + WorldData.WATER_TOP) * WorldData.CELL
	var fish := _animal(life, "animals:roach", Vector3(mid.x, top - Wildlife.DIP * WorldData.CELL, mid.z - 4.0 * WorldData.CELL))
	trap.items.add("tools:bait", 2)
	var t0 := Time.get_ticks_msec()
	for i in 8000:
		life.update(0.05)
		if i % 40 == 39:
			actions.step_traps(WorldActions.TRAP_EVERY)
		if fish.gone:
			break
	_check(fish.gone and trap.items.count("animals:roach") == 1 and trap.items.count("tools:bait") == 1,
		"a roach of the pond swims into the baited trap and stays in it, a bait eaten: gone %s, %d roach, %d bait (%.1f from it, %d ms)"
			% [fish.gone, trap.items.count("animals:roach"), trap.items.count("tools:bait"),
			Vector2(fish.pos.x - mid.x, fish.pos.z - mid.z).length() / WorldData.CELL, Time.get_ticks_msec() - t0])
	trap.items.add("animals:roach", 2)
	var other := _animal(life, "animals:roach", Vector3(mid.x, top - Wildlife.DIP * WorldData.CELL, mid.z - 4.0 * WorldData.CELL))
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not other.bait.is_finite(), "a trap holding its three fish calls no other")
	trap.items.remove("animals:roach", 3)
	w.water_frozen = true
	for i in 40:
		actions.step_traps(WorldActions.TRAP_EVERY)
	_check(not other.bait.is_finite(), "frozen over, it calls none")
	w.water_frozen = false
	life.take(other)
	# Far from every player: the pond's fish by chance over the days.
	var traps := {trap.cell: trap}
	var roach: Dictionary = AiRules.SPECIES["animals:roach"]
	var biomes: Array = roach.biomes
	roach.biomes = []
	_check(actions.far_fish_kinds(trap).has("animals:roach"), "a roach living anywhere lives in the pond")
	actions.people = [who]
	actions.step_far_fish(traps)
	life.clock.day += 30
	actions.step_far_fish(traps)
	_check(actions.fish_in(trap) == 0, "a fish trap a player is near catches nothing by chance")
	actions.people = []
	life.clock.day += 30
	actions.step_far_fish(traps)
	_check(actions.fish_in(trap) == 1 and trap.items.count("tools:bait") == 0,
		"left for days far away it has a fish in it, the bait eaten (%d fish)" % actions.fish_in(trap))
	life.clock.day += 30
	actions.step_far_fish(traps)
	_check(actions.fish_in(trap) == 2, "without bait it catches too, more slowly")
	roach.biomes = biomes
	placed.things.erase(trap)
	placed.traps.erase(trap)
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
			w.set_cell(x, 5, z, Mat.GRASS)


## A crayfish trap (ActionsTame.step_night_traps, backlog 2г.17) on the bottom of a pond's shallow
## edge: crayfish crawl into it only over the dark hours, a bait eaten each, up to what it holds;
## without bait seldom; frozen over never.
func _test_crayfish_trap(w: WorldData) -> void:
	var px := 20
	var pz := 20
	var side := 16
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.DIRT)
			w.set_cell(x, 4, z, Mat.DIRT)
			w.set_cell(x, 5, z, Mat.WATER)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.density = 0.0
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	life.placed = placed
	var who := Who.new()
	who.position = Vector3(px + 8.5, 6.0, pz + side + 1.5) * WorldData.CELL
	life.people = [who]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	actions.people = [who]
	var spot: Array = placed.put_spot(who, "tools:crayfish_trap", Vector3i(px + 8, 6, pz + side - 2), 40)
	_check(spot[0] != null and spot[0].y == 5, "a crayfish trap goes on the bottom of the shallow water (%s)" % [spot[0]])
	var trap := placed.put("tools:crayfish_trap", spot[0])
	_check(placed.traps.has(trap) and WorldActions.is_night_trap(trap) and not WorldActions.is_fish_trap(trap),
		"it is looked at with the traps, as a crayfish trap")
	var clock: Clock = life.clock
	var night := 1.0 - (clock.sunset() - clock.sunrise()) / 24.0
	_check(actions.dark_days(0.45, 0.55) == 0.0 and absf(actions.dark_days(3.0, 4.0) - night) < 0.001
		and absf(actions.dark_days(0.5, 2.5) - 2.0 * night) < 0.001, "darkness counts the hours before sunrise and after sunset")
	var traps: Array = [trap]
	trap.items.add("tools:bait", 20)
	actions.step_night_traps(traps)
	clock.time_of_day = 0.55
	actions.step_night_traps(traps)
	_check(actions.night_in(trap) == 0, "by day none crawls in")
	clock.day += 10
	actions.step_night_traps(traps)
	var most: int = Items.get_item("tools:crayfish_trap").night_catch.holds
	_check(actions.night_in(trap) == most and trap.items.count("tools:bait") == 20 - most,
		"over nights it fills up to what it holds, a bait eaten each (%d crayfish, %d bait)" % [actions.night_in(trap), trap.items.count("tools:bait")])
	trap.items.remove("tools:crayfish", most)
	trap.items.remove("tools:bait", 20)
	clock.day += 1
	actions.step_night_traps(traps)
	var bare := actions.night_in(trap)
	clock.day += 40
	actions.step_night_traps(traps)
	_check(bare <= 3 and actions.night_in(trap) > bare, "without bait few crawl in a night, but some over many (%d, then %d)" % [bare, actions.night_in(trap)])
	trap.items.remove("tools:crayfish", most)
	trap.items.add("tools:bait", 5)
	w.water_frozen = true
	clock.day += 5
	actions.step_night_traps(traps)
	_check(actions.night_in(trap) == 0, "frozen over, none crawls in")
	w.water_frozen = false
	placed.things.erase(trap)
	placed.traps.erase(trap)
	for z in range(pz, pz + side):
		for x in range(px, px + side):
			w.set_cell(x, 3, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
			w.set_cell(x, 5, z, Mat.GRASS)


## Attacks (Wildlife._fights): a boar growls at one who comes close, goes for them if
## they stay, bites twice and is done; a bear hit fights back where a deer runs; a hungry
## pack of wolves at night passes a healthy person by in summer but hunts a wounded one in
## winter, and gives up on one in a boat; with the rules' attacks off no one is bitten.
func _test_attacks(w: WorldData) -> void:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	var rules := Rules.new()
	life.rules = rules
	var who := Who.new()
	who.position = Vector3(60.0, 6.0, 60.0) * WorldData.CELL
	who.position.y = life.ground(who.position.x, who.position.z)
	life.people = [who]
	var bitten := []
	life.bit.connect(func(a: Wildlife.Animal, _who) -> void: bitten.append(a))
	var spec: Dictionary = AiRules.SPECIES["animals:boar"]
	var at := who.position + Vector3(1.5, 0.0, 0.0)
	at.y = life.ground(at.x, at.z)
	var boar := _animal(life, "animals:boar", at)
	boar.health = spec.health
	life.update(0.05)
	_check(boar.state == "warn" and who.said.back().begins_with("Boar is threatening"), "a boar growls at one who comes close (%s)" % boar.state)
	var seen := {}
	# Bounded by steps, not by the wall clock: a loaded runner steps as far (TEST-108).
	var steps := 0
	while steps < 4000 and bitten.size() < 2:
		steps += 1
		life.update(0.05)
		seen[boar.state] = true
	_check(seen.has("windup") and seen.has("rush") and bitten.size() == 2
		and is_equal_approx(who.vitals.health, Vitals.MAX - 2.0 * spec.bite) and who.said.back() == "Boar attacks!",
		"it makes ready, runs at them and strikes twice (health %.0f)" % who.vitals.health)
	_check(boar.foe == null and boar.calm > 0.0 and boar.state != "charge", "then it is done and lets them be")
	for i in 40:
		life.update(0.05)
	_check(bitten.size() == 2, "and bites no more while calm")

	life.animals.clear()
	boar = _animal(life, "animals:boar", at)
	boar.health = spec.health
	life.update(0.05)
	var growled: bool = boar.state == "warn"
	life.hurt(boar, 1, who.position, who)
	_check(growled and boar.state == "charge" and boar.foe == who and boar.warn == 0.0, "one hit while it growls goes for them at once (%s)" % boar.state)

	life.animals.clear()
	var bear := _animal(life, "animals:bear", who.position + Vector3(4.0, 0.0, 0.0))
	bear.health = AiRules.SPECIES["animals:bear"].health
	life.hurt(bear, 1, who.position, who)
	_check(bear.state == "charge" and bear.foe == who and bear.hurt == 0.0, "a bear hit goes for the one who hit it")
	bear.health = 10
	life.hurt(bear, 1, who.position, who)
	_check(bear.foe == null and bear.hurt > 0.0, "but runs once badly hurt")
	var deer := _animal(life, "animals:deer", who.position + Vector3(0.0, 0.0, 4.0))
	deer.health = AiRules.SPECIES["animals:deer"].health
	life.hurt(deer, 1, who.position, who)
	_check(deer.foe == null and deer.hurt > 0.0, "a deer hit runs (it does not bite)")

	life.animals.clear()
	who.vitals.health = Vitals.MAX
	life.clock.time_of_day = 0.0
	life.clock.season = 1
	var pack: Array[Wildlife.Animal] = []
	for i in 3:
		var p := who.position + Vector3(6.0, 0.0, float(i) - 1.0)
		p.y = life.ground(p.x, p.z)
		var wolf := _animal(life, "animals:wolf", p)
		wolf.lead = pack[0] if i > 0 else null
		wolf.hunger = 1.0
		wolf.health = AiRules.SPECIES["animals:wolf"].health
		pack.append(wolf)
	life.update(0.05)
	_check(pack[0].state != "charge", "a hungry pack of three passes a healthy person by in summer (%s)" % pack[0].state)
	life.clock.season = Clock.WINTER
	who.vitals.health = 40.0
	for wolf in pack:
		wolf.hunger = 1.0
		wolf.think = 0.0
		wolf.calm = 0.0
	life.update(0.05)
	_check(pack[0].state == "stalk" and pack[0].hunting and pack[2].foe == who, "but hunts a wounded one in winter, round them first")
	who.riding = "boats:raft"
	for wolf in pack:
		wolf.think = 0.0
	life.update(0.05)
	_check(pack[0].foe == null and pack[0].state != "charge", "it gives up on one in a boat")
	who.riding = ""
	life.clock.season = 1

	life.animals.clear()
	life.clock.time_of_day = 0.5
	rules.animal_attacks = false
	boar = _animal(life, "animals:boar", at)
	boar.health = spec.health
	for i in 20:
		life.update(0.05)
	_check(boar.state != "warn" and boar.foe == null, "with the attacks off a boar lets people be (%s)" % boar.state)
	_check(Survivor.cause_text("animal:animals:wolf").map(Lang.t) == ["An animal mauled you", "Wolf"], "death by a wolf is told")


## A rabbit loves clover (`loves`): looking about, it picks a spot where clover grows
## over grass it merely likes, and grazes there a long while.
func _test_clover() -> void:
	var clover := Plants.BY_ID.keys().find("plants:clover")
	_check(clover >= 0, "clover is loaded")
	var w := WorldData.new(8, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 5, z, Mat.GRASS)
	# A patch of clover in a meadow of tufts.
	w.grows = func(x: int, z: int) -> int: return Grass.GROW_PLANT + clover if x >= 36 and x < 46 and z >= 28 and z < 38 else 0
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var rabbit: Dictionary = AiRules.SPECIES["animals:rabbit"]
	_check("plants:clover" in rabbit.get("loves", []), "a rabbit loves clover")
	var around := Vector3(32.0, 6.0, 32.0) * WorldData.CELL
	var found := 0
	for i in 20:
		var to: Variant = life._place(rabbit, around, Wildlife.LOVE_REACH, false, 64)
		if to != null and life._loved_at(rabbit, to):
			found += 1
	_check(found >= 15, "a rabbit looking about goes to the clover (%d of 20)" % found)


## A fish pond (backlog 2г item 18): a pit filled bucket by bucket, a level at once; a caught fish let out swims
## there as the player's, bites at any hour, is scooped out with a net, has young in spring with room, and dies
## in water frozen shallow. A sea fish goes into no pond, a trophy is not let go.
func _test_ponds(w: WorldData) -> void:
	const Fishing := preload("res://src/shared/game/hands/fishing.gd")
	var px := 120
	var pz := 40
	for z in range(pz - 4, pz + 10):
		for x in range(px - 4, px + 10):
			for y in range(2, 5):
				w.set_cell(x, y, z, Mat.DIRT)
	for z in range(pz, pz + 4):
		for x in range(px, px + 4):
			w.set_cell(x, 5, z, Mat.AIR)
			w.set_cell(x, 4, z, Mat.AIR)
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	life.clock.time_of_day = 0.5
	life.density = 0.0
	var who := Who.new()
	who.position = Vector3(px + 1.5, 6.0, pz + 4.5) * WorldData.CELL
	who.facing = Vector2i(0, -1)
	life.people = [who]
	var actions := WorldActions.new(w, life.clock, Rules.new())
	actions.wildlife = life
	actions.people = [who]
	who.item = "tools:bucket_full"
	_check(actions.pit_cells(who).size() == 16 and actions.pond_kind(who) == "pour", "the pit's bottom level in front takes water")
	var emptied := 0
	for i in 32:
		who.inventory.add("tools:bucket_full", 1)
		actions.pour(who)
		emptied += who.inventory.remove("tools:bucket", 1)
		if i == 14:
			_check(w.get_cell(px, 4, pz) == Mat.AIR, "a level waits for all its buckets")
		if i == 15:
			_check(w.get_cell(px, 4, pz) == Mat.WATER and w.get_cell(px + 3, 4, pz + 3) == Mat.WATER
				and w.get_cell(px, 5, pz) == Mat.AIR, "and then fills at once")
	_check(w.get_cell(px + 2, 5, pz + 1) == Mat.WATER and emptied == 32
		and who.inventory.count("tools:bucket_full") == 0, "two levels make a pond two cells deep, the buckets empty")
	who.inventory.add("tools:bucket_full", 1)
	_check(actions.pond_kind(who) == "", "a full pit takes no more")
	_check(actions.made_water(px, 5, pz) and not actions.made_water(px, 6, pz), "a pond's water is a player's")
	who.inventory.remove("tools:bucket_full", 1)
	who.item = "animals:cod"
	who.inventory.add("animals:cod", 1)
	actions.release_fish(who)
	_check(who.inventory.count("animals:cod") == 1 and life.animals.is_empty(), "a sea fish is not let into a pond")
	who.item = "animals:pike"
	who.inventory.add("animals:pike", 1, 0, null, Inventory.NORMAL, Fishing.trophy_text(9500, "Ann"))
	actions.release_fish(who)
	_check(who.inventory.count("animals:pike") == 1 and life.animals.is_empty(), "nor a trophy")
	who.item = "animals:perch"
	who.inventory.add("animals:perch", 1, Inventory.ROTTEN / 2)
	_check(actions.pond_kind(who) == "", "nor a fish caught long ago: it is no longer alive")
	who.inventory.remove("animals:perch", 1)
	who.item = "animals:roach"
	who.inventory.add("animals:roach", 2)
	_check(actions.pond_kind(who) == "release", "a roach in the hand is let out over the water")
	actions.release_fish(who)
	actions.release_fish(who)
	_check(who.inventory.count("animals:roach") == 0 and life.animals.size() == 2, "two roach let out")
	var a = life.animals[0]
	_check(WorldActions.pond_fish(a) and a.stay.is_finite() and Fishing.hours_chance(a, life.clock) == 1.0,
		"a fish of the pond stays there and bites at any hour")
	for i in 200:
		life.update(0.05)
	var inside := true
	for f in life.animals:
		var c := Vector2i(floori(f.pos.x / WorldData.CELL), floori(f.pos.z / WorldData.CELL))
		inside = inside and c.x >= px and c.x < px + 4 and c.y >= pz and c.y < pz + 4
	_check(inside, "the fish swim in the pond")
	var kept: Array = life.tamed_list()
	_check(kept.size() == 2 and kept[0].stay != null, "a save keeps them")
	life.clock.season = 0
	actions.step_ponds(WorldActions.POND_EVERY)
	_check(life.animals.size() == 2, "no young the day they are let out")
	life.clock.day += 4
	actions.step_ponds(WorldActions.POND_EVERY)
	_check(life.animals.size() == 3 and WorldActions.pond_fish(life.animals[2]), "a pair has a young one in spring")
	life.clock.day += 4
	actions.step_ponds(WorldActions.POND_EVERY)
	_check(life.animals.size() == 4, "and another")
	life.clock.day += 4
	actions.step_ponds(WorldActions.POND_EVERY)
	_check(life.animals.size() == 4, "but no more than one fish to four cells of water")
	# The one before the net, the others off in the far corner.
	var f = life.animals[0]
	for o in life.animals:
		o.pos = Vector3(px + 3.5, f.pos.y / WorldData.CELL, pz + 0.5) * WorldData.CELL
	f.pos = who.position + Vector3(0.0, -0.6, -0.8)
	who.item = "animals:cord_net"
	actions.net_swing(who)
	_check(f.gone and who.inventory.count("animals:roach") == 1 and life.animals.size() == 3, "a net scoops a fish out")
	life.clock.season = 3
	w.water_frozen = true
	actions.step_ponds(WorldActions.POND_EVERY)
	_check(life.animals.size() == 3, "fish winter under the ice two cells deep")
	for z in range(pz, pz + 4):
		for x in range(px, px + 4):
			w.set_cell(x, 5, z, Mat.AIR)
	actions.step_ponds(WorldActions.POND_EVERY)
	w.water_frozen = false
	_check(life.animals.is_empty(), "and die in water frozen a cell deep")
