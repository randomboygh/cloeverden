extends "res://tests/unit/test_case.gd"
## Farming (WorldActions part actions_farm.gd): a hoe tills a bed, grain is sown on it,
## a can waters it, rain wets the open beds, wheat grows only wet and in the warm
## seasons, dies in winter, is reaped ripe by hands, a sickle or a scythe; the beds'
## records survive a chunk's save; grain sown on grass without tilling (a wild sowing)
## comes up less often and gives a worse crop; compost put on a bed makes its crop grow
## faster until it is reaped; the farming mode's marks (Plans.mark, Plans.farm) are
## drawn on the ground and worked with the tools of the bag; every wild plant now and then
## gives seeds sown into a crop of it, a water lily's on still water, a cactus's on bare
## ground (both unwatered), spores in the shade of the crowns; a bed the birds pecked gives
## less when reaped and keeps the mark in a chunk's save; under a greenhouse crops are
## sown and grow in winter at its share of their pace, faster in summer, and rain stays off;
## two ripe flowers of colours that cross, side by side and watered, make a third;
## weeds come up on beds by themselves, slow the crop as they grow, die in winter, stay when
## the crop is reaped and in a chunk's save, and are weeded by hand or with a hoe for weeds;
## beds by a ditch of fresh water, or round a drip barrel that holds water, water themselves;
## a bed reaped is sown again with seeds of its crop, from the bag or the harvest, when the setting is on;
## the farming mode marks a dry growing crop with a drop and a ripe one with a sparkle (BedMarks), a wild
## crop watered sends its record again.

const Plans := preload("res://src/shared/game/plans/plans.gd")

const WHEAT := "plants:wheat"
const GRAIN := "plants:grain"
const Foliage := preload("res://src/client/world/foliage.gd")
const BedMarks := preload("res://src/client/game/bed_marks.gd")


func run() -> void:
	_test_till_sow_water()
	_test_growth()
	_test_reap()
	_test_crops()
	_test_saplings()
	_test_tree_seeds()
	_test_room_and_bag()
	_test_nature()
	_test_stump_sprouts()
	_test_paths()
	_test_water_keeps()
	_test_metal_cans()
	_test_save()
	_test_marks()
	_test_wild()
	_test_far_beds()
	_test_fertilise()
	_test_manure()
	_test_peas_feed()
	_test_ash_lasts()
	_test_pumice()
	_test_sown_wild()
	_test_greenhouse()
	_test_giants()
	_test_crossing()
	_test_pecked()
	_test_weeds()
	_test_auto_water()
	_test_resow()
	_test_frost_warning()
	_test_bed_marks()


## A small flat world of grass on stone, its clock in summer, and one standing in it.
func _world() -> Array:
	var w := WorldData.new(16, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var clock := Clock.new()
	clock.season = 1
	var rules := Rules.new()
	# Weeds come up at random: the tests that count days keep them off (_test_weeds turns them on).
	rules.weeds = false
	var actions := WorldActions.new(w, clock, rules)
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	return [w, clock, actions, who]


func _test_till_sow_water() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var bed := Vector3i(10, 1, 8)
	_check(Mat.BED >= 0 and Mat.BED_WET >= 0 and Mat.is_bed(Mat.BED) and not Mat.is_bed(Mat.DIRT),
		"the soil bundle gives beds, dry and wet")
	who.item = "tools:stone_hoe"
	_check(actions.front_kind(who) == "till", "the action button tills with a hoe in hand")
	var done := actions.dig_at(who, bed, Vector3i.UP)
	_check(done.has("swing") and w.get_cell(bed.x, bed.y, bed.z) == Mat.BED and w.field_at(bed) == ["", 0.0, 0.0],
		"a hoe tills grass into a bed: %s" % [w.field_at(bed)])
	_check(actions.dig_at(who, Vector3i(10, 0, 8), Vector3i.UP).is_empty(), "a hoe tills no stone")
	who.item = "tools:iron_hoe"
	actions.dig_at(who, Vector3i(12, 1, 8), Vector3i.UP)
	var beds := 0
	for x in range(11, 14):
		for z in range(7, 10):
			beds += 1 if w.get_cell(x, 1, z) == Mat.BED else 0
	_check(beds == 3, "an iron hoe tills three cells a swing: %d" % beds)
	# Sowing.
	who.item = GRAIN
	_check(not actions.plant_at(who, GRAIN, bed), "nothing is sown without grain in the bag")
	who.inventory.add(GRAIN, 5)
	_check(not actions.plant_at(who, GRAIN, Vector3i(10, 0, 8)), "grain is not sown on stone")
	_check(actions.plant_at(who, GRAIN, bed) and actions.crop_on(bed) == WHEAT and who.inventory.count(GRAIN) == 4,
		"grain is sown on a bed, and wheat grows there")
	_check(not actions.plant_at(who, GRAIN, bed), "nothing more is sown where wheat grows")
	setup[1].season = Clock.WINTER
	_check(not actions.plant_at(who, GRAIN, Vector3i(12, 1, 8)) and who.said[-1].contains("winter"), "nobody sows in winter")
	setup[1].season = 1
	# Watering.
	who.item = "tools:watering_can"
	_check(actions.dig_at(who, Vector3i(12, 1, 8), Vector3i.UP).is_empty() and w.get_cell(12, 1, 8) == Mat.BED,
		"an empty can waters nothing, nor do hands dig a bed")
	who.inventory.add("tools:watering_can_full", 1)
	who.item = "tools:watering_can_full"
	_check(actions.front_kind(who) == "water", "the action button waters a dry bed with a full can")
	actions.dig_at(who, bed, Vector3i.UP)
	_check(w.get_cell(bed.x, bed.y, bed.z) == Mat.BED_WET and w.field_at(bed)[2] > setup[1].now(),
		"a full can wets the bed")
	for i in 12:
		actions.dig_at(who, Vector3i(12, 1, 8), Vector3i.UP)
	_check(who.inventory.count("tools:watering_can_full") == 0 and who.inventory.count("tools:watering_can") == 1,
		"a can is empty after its ten waterings, and can be filled again")
	# A shovel digs the bed out, its crop with it.
	who.item = "tools:wooden_shovel"
	actions.dig_at(who, bed, Vector3i.UP)
	_check(w.get_cell(bed.x, bed.y, bed.z) == Mat.AIR and w.field_at(bed) == null, "a shovel digs a bed out, crop and all")


func _test_growth() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	who.inventory.add(GRAIN, 5)
	actions.plant_at(who, GRAIN, bed)
	var days: float = Plants.BY_ID[WHEAT].grow_days
	actions.grow_fields(days, 0.0)
	_check(actions.growth(bed) == 0.0, "wheat on a dry bed does not grow")
	actions.wet(bed, clock.now() + 100.0)
	actions.grow_fields(days * 0.5, 0.0)
	_check(is_equal_approx(actions.growth(bed), 0.5) and not actions.ripe_at(bed)
		and Plants.stage(WHEAT, w.field_at(bed)[1]) > 0, "wheat on a wet bed grows by the days: %.2f" % actions.growth(bed))
	actions.grow_fields(days, 0.0)
	_check(actions.ripe_at(bed) and Plants.stage(WHEAT, w.field_at(bed)[1]) == Plants.BY_ID[WHEAT].frames - 1,
		"and ripens, the last frame its picture")
	# Winter takes an unripe crop, the bed stays; a ripe one waits for spring and is reaped in winter (2и item 5).
	var green := Vector3i(11, 1, 9)
	actions.dig_at(who, green, Vector3i.UP)
	actions.plant_at(who, GRAIN, green)
	actions.wet(green, clock.now() + 100.0)
	actions.grow_fields(days * 0.5, 0.0)
	_check(actions.crop_on(green) == WHEAT and not actions.ripe_at(green), "a second bed half grown")
	clock.season = Clock.WINTER
	actions.grow_fields(0.1, 0.0)
	_check(actions.crop_on(green) == "" and Mat.is_bed(w.get_cell(green.x, green.y, green.z)), "winter kills an unripe crop, the bed stays")
	_check(actions.ripe_at(bed) and actions.crop_on(bed) == WHEAT, "a ripe crop lives through the winter")
	actions.grow_fields(30.0, 0.0)
	_check(actions.ripe_at(bed), "and waits for the harvest all winter")
	clock.season = 0
	actions.grow_fields(0.1, 0.0)
	_check(actions.ripe_at(bed), "till spring")
	clock.season = Clock.WINTER
	who.item = ""
	actions.reap(who, [bed], "")
	_check(actions.crop_on(bed) == "", "and is reaped in winter")
	who.item = "tools:stone_hoe"
	clock.season = 1
	# Rain wets the open beds, not those under a roof; a dry time dries them.
	var roofed := Vector3i(13, 1, 13)
	actions.dig_at(who, roofed, Vector3i.UP)
	w.set_cell(roofed.x, 4, roofed.z, Mat.STONE)
	var open := Vector3i(13, 1, 12)
	actions.dig_at(who, open, Vector3i.UP)
	actions.grow_fields(0.0, 0.5)
	_check(w.get_cell(open.x, open.y, open.z) == Mat.BED_WET and w.get_cell(roofed.x, roofed.y, roofed.z) == Mat.BED,
		"rain wets the beds under the open sky only")
	clock.day += 1
	actions.grow_fields(0.0, 0.0)
	_check(w.get_cell(open.x, open.y, open.z) == Mat.BED_WET, "a wet bed is still wet a day later")
	clock.day += 2
	actions.grow_fields(0.0, 0.0)
	_check(w.get_cell(open.x, open.y, open.z) == Mat.BED, "a wet bed dries after two days")
	# A look at beds where nothing changes does not save their chunks again (2026-12-03
	# audit GAME-104); a crop growing does.
	w.unsaved.clear()
	actions.grow_fields(0.1, 0.0)
	_check(w.unsaved.is_empty(), "idle beds are not saved again on every look")
	actions.wet(bed, clock.now() + 10.0)
	actions.plant_at(who, GRAIN, bed)
	w.unsaved.clear()
	actions.grow_fields(0.1, 0.0)
	_check(w.unsaved.has(Vector2i(bed.x >> WorldData.SHIFT, bed.z >> WorldData.SHIFT)), "a growing crop's chunk is saved")
	# Something put over a crop kills it.
	actions.wet(open, clock.now() + 10.0)
	actions.plant_at(who, GRAIN, open)
	w.set_cell(open.x, 2, open.z, Mat.DIRT)
	actions.grow_fields(0.1, 0.0)
	_check(actions.crop_on(open) == "", "a crop under a block is lost")


func _test_reap() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	who.inventory.add(GRAIN, 10)
	var row: Array[Vector3i] = []
	for x in range(9, 13):
		row.append(Vector3i(x, 1, 8))
	who.item = "tools:stone_hoe"
	for c in row:
		actions.dig_at(who, c, Vector3i.UP)
		actions.plant_at(who, GRAIN, c)
		actions.wet(c, clock.now() + 100.0)
	who.item = ""
	_check(actions.dig_at(who, row[0], Vector3i.UP).is_empty() and who.said[-1].contains("Not ripe")
		and actions.crop_on(row[0]) == WHEAT, "hands do not pull green wheat, and say how far it is")
	actions.grow_fields(Plants.BY_ID[WHEAT].grow_days, 0.0)
	_check(actions.front_kind(who) == "reap", "the action button reaps a ripe crop in front")
	var done := actions.dig_at(who, row[0], Vector3i.UP)
	var grain := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			grain += WorldActions.count(d) if d[0] == GRAIN else 0
	_check(done.has("swing") and actions.crop_on(row[0]) == "" and Mat.is_bed(w.get_cell(9, 1, 8)) and grain >= 4,
		"hands reap ripe wheat: grain on the bed, the bed left empty (%d grain)" % grain)
	who.item = "tools:copper_sickle"
	actions.dig_at(who, row[1], Vector3i.UP)
	_check(actions.crop_on(row[1]) == "" and actions.crop_on(row[2]) == "", "a sickle reaps several beds a swing")
	who.item = "tools:stone_scythe"
	_check(Tools.can_reap(Tools.of(who.item), Plants.BY_ID[WHEAT]) and actions.dig_at(who, row[3], Vector3i.UP).has("swing")
		and actions.crop_on(row[3]) == "", "a scythe cuts ripe wheat (it is `mown`)")
	_check(not Tools.can_reap(Tools.of("tools:stone_scythe"), {"mown": false}) and Tools.can_reap(Tools.HAND, {"mown": false}),
		"a scythe does not cut a crop that is not `mown`, hands do")


## Turnip, carrot, peas, flax, pumpkin and sunflower are sown like grain, grow on a wet bed and give their
## crop and seeds back.
func _test_crops() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var seeds := ["plants:turnip_seeds", "plants:carrot_seeds", "plants:peas", "plants:flax_seeds", "plants:pumpkin_seeds", "plants:sunflower_seeds"]
	var gives := ["plants:turnip", "plants:carrot", "plants:peas", "plants:flax_stalks", "plants:pumpkin", "plants:sunflower_seeds"]
	who.item = "tools:stone_hoe"
	var beds: Array[Vector3i] = []
	for i in seeds.size():
		var bed := Vector3i(8 + i, 1, 12)
		beds.append(bed)
		actions.dig_at(who, bed, Vector3i.UP)
		who.inventory.add(seeds[i], 1)
		_check(actions.plant_at(who, seeds[i], bed) and actions.crop_on(bed) == Items.get_item(seeds[i]).crop,
			"%s is sown on a bed" % seeds[i])
		actions.wet(bed, clock.now() + 1000.0)
	actions.grow_fields(10.0, 0.0)
	who.item = ""
	for i in seeds.size():
		actions.dig_at(who, beds[i], Vector3i.UP)
		var got := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				got += WorldActions.count(d) if d[0] == gives[i] else 0
		_check(actions.crop_on(beds[i]) == "" and got > 0, "ripe %s is reaped by hand: %d %s" % [seeds[i], got, gives[i]])


## No sapling roots under a thing set down, and a tree grows no higher than one over it
## (2026-12-03 audit SIM-105); berries that only partly fit in the bag are not lost: the
## rest lies at the feet (GAME-106).
func _test_room_and_bag() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var placed := _placed(w)
	placed.put("tools:chest", Vector3i(15, 2, 15))
	_check(not actions.can_root(Vector3i(15, 1, 15)) and actions.can_root(Vector3i(21, 1, 21)),
		"a sapling does not root under a chest")
	placed.put("tools:chest", Vector3i(21, 4, 21))
	_check(actions._room(Vector3i(21, 1, 21)) == 2, "nor grows into one hanging over it: room %d" % actions._room(Vector3i(21, 1, 21)))
	var bush := Vector3i(10, 2, 9)
	w.add_bush(bush, Bushes.first(true))
	var b: Dictionary = Bushes.TYPES[Bushes.first(true)]
	var n := actions.berry_count(bush, b)
	var free := who.inventory.slots.find(null)
	while free >= 0:
		who.inventory.slots[free] = ["resources:stone", Items.stack_size("resources:stone")]
		free = who.inventory.slots.find(null)
	who.inventory.slots[0] = [b.fruit, Items.stack_size(b.fruit) - 1]
	_check(n > 1 and actions.ripe(bush, b) and actions.gather(who, {"bush": bush})
		and who.inventory.count(b.fruit) == Items.stack_size(b.fruit) and who.laid.size() == 1
		and WorldActions.count(["", Vector3.ZERO, 0.0, who.laid[0][1]]) == n - 1, "berries that do not all fit: the rest lies at the feet: %s" % [who.laid])
	who.inventory.slots[0] = ["resources:stone", Items.stack_size("resources:stone")]
	w.bush_picked.erase(bush)
	_check(not actions.gather(who, {"bush": bush}) and actions.ripe(bush, b), "none fitting, the bush is not picked")


## An acorn is planted on open ground on the trees' lattice, away from other trees; the
## sapling grows wet or dry, waits out the winter, and grown becomes an oak.
func _test_saplings() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var acorn := "plants:acorn"
	var sapling: String = Items.get_item(acorn).get("crop", "")
	_check(Plants.is_sapling(sapling) and Plants.is_sown(sapling) and not Plants.is_crop(sapling)
		and Plants.is_sapling(Items.get_item("plants:cone").get("crop", "")), "an acorn and a cone grow into saplings")
	_check(actions.sapling_spot(Vector3i(10, 1, 12)) == Vector3i(11, 1, 13), "a seed takes root on the trees' lattice")
	who.inventory.add(acorn, 3)
	who.item = acorn
	_check(actions.plant_at(who, acorn, Vector3i(10, 1, 12)) and actions.crop_on(Vector3i(11, 1, 13)) == sapling
		and who.inventory.count(acorn) == 2, "an acorn is planted on grass")
	_check(not actions.plant_at(who, acorn, Vector3i(12, 1, 12)), "not beside another sapling")
	_check(actions.plantable(acorn, Vector3i(15, 1, 13)) and not actions.plantable(acorn, Vector3i(14, 1, 13)),
		"the farming mode marks a tree's seed only on the lattice")
	var days: float = Plants.BY_ID[sapling].grow_days
	var young_days: float = days * Plants.BY_ID[sapling].young
	var root := Vector3i(11, 1, 13)
	clock.season = Clock.WINTER
	actions.grow_fields(days, 0.0)
	_check(actions.crop_on(root) == sapling and actions.growth(root) == 0.0, "a sapling waits out the winter")
	clock.season = 1
	actions.grow_fields(young_days * 0.6, 0.0)
	_check(actions.growth(root) > 0.0 and w.get_cell(11, 1, 13) == Mat.GRASS and w.get_cell(11, 2, 13) == Mat.AIR
		and Plants.stage(sapling, w.field_at(root)[1]) == 2, "a sapling grows unwatered on grass, a sprout, a shoot, then a small tree")
	actions.grow_fields(young_days * 0.5, 0.0)
	actions.grow_fields(0.01, 0.0)
	_check(w.trees.has(Vector2i(11, 13)) and w.get_cell(11, 2, 13) == Mat.LOG and w.field_at(root)[2] == 1.0
		and actions.young_tree(Vector3i(11, 2, 13)), "then it is a young tree")
	_check(Growth.young_at(w, 11, 2, 13) and Growth.trunk_box(w.trees[Vector2i(11, 13)], Vector2i(11, 13), 0, true).size.x
		== Growth.YOUNG_GIRTH and not Growth.young_at(w, 11, 3, 13), "a young tree has a thin stem")
	var low := 0
	for y in range(2, 16):
		low = y if w.get_cell(11, y, 13) == Mat.LEAVES else low
	_check(low > 0 and low <= 6, "a young tree is small: leaves up to level %d" % low)
	actions.grow_fields(days, 0.0)
	actions.grow_fields(0.01, 0.0)
	_check(actions.crop_on(root) == "" and w.trees.has(Vector2i(11, 13)) and w.get_cell(11, 2, 13) == Mat.LOG
		and _top_leaf(w, 11, 13) > low, "grown, the sapling becomes an oak, taller than the young tree")
	_check(not actions.plant_at(who, acorn, Vector3i(12, 1, 14)), "nothing is planted beside a tree")
	# A young tree is felled for branches only, and its sapling goes with it.
	who.position = Vector3(6.5, 2.0, 19.5) * WorldData.CELL
	_check(actions.plant_at(who, acorn, Vector3i(4, 1, 20)), "a second acorn is planted")
	var at := Vector3i(5, 1, 21)
	actions.grow_fields(young_days * 1.1, 0.0)
	actions.grow_fields(0.01, 0.0)
	_check(actions.young_tree(at + Vector3i.UP), "a second sapling is a young tree")
	actions.fell(who, at + Vector3i.UP)
	var logs := 0
	var twigs := 0
	var species: Dictionary = Trees.SPECIES[Trees.index(Plants.BY_ID[sapling].tree)]
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			logs += 1 if d[0] == species.log else 0
			twigs += 1 if d[0] == species.twig else 0
	_check(logs == 0 and twigs > 0 and w.field_at(at) == null and w.get_cell(5, 2, 21) == Mat.AIR,
		"a felled young tree gives branches (%d), no logs (%d)" % [twigs, logs])
	who.position = Vector3(6.5, 2.0, 6.5) * WorldData.CELL
	actions.plant_at(who, acorn, Vector3i(4, 1, 4))
	w.set_cell(5, 3, 5, Mat.STONE)
	actions.grow_fields(days * 2.0, 0.0)
	actions.grow_fields(0.1, 0.0)
	_check(actions.crop_on(Vector3i(5, 1, 5)) == sapling and not w.trees.has(Vector2i(5, 5)), "a sapling with no room over it waits")


## Every living species has a seed that grows into its own sapling: a pine cone a pine (not a spruce), an apple
## is eaten and leaves its seeds now and then, a palm's seed also roots on sand, an acorn not.
func _test_tree_seeds() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var lacking := []
	for i in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[i]
		if s.get("dead", false):
			continue
		var item := Items.get_item(s.seed)
		if item.is_empty() or not Plants.is_sapling(item.get("crop", "")) or actions._seed_tree(item) != i:
			lacking.append(s.id)
	_check(lacking.is_empty(), "every living tree's seed grows into its own sapling: %s lack it" % [lacking])
	var cone := "plants:pine_cone"
	who.inventory.add(cone, 1)
	who.item = cone
	var root := Vector3i(11, 1, 13)
	_check(actions.plant_at(who, cone, Vector3i(10, 1, 12)) and Growth.sapling_tree(w.field_at(root))
		== Trees.index("plants:pine"), "a pine cone is planted as a pine's sapling")
	var days: float = Plants.BY_ID[actions.crop_on(root)].grow_days
	clock.season = 1
	actions.grow_fields(days * 1.1, 0.0)
	actions.grow_fields(0.01, 0.0)
	_check(w.trees.get(Vector2i(11, 13), -1) == Trees.index("plants:pine"), "grown, it is a pine")
	_check(Tools.use_of("plants:apple") == "eat" and Tools.use_of("plants:apple_seeds") == "sow"
		and Items.get_item("plants:apple").pips.has("plants:apple_seeds"), "an apple is eaten, its seeds are planted")
	var sand := Mat.of_role("beach", -1)
	w.set_cell(21, 1, 21, sand)
	var palm := Trees.index("plants:palm")
	_check(sand >= 0 and actions.can_root(Vector3i(21, 1, 21), palm) and not actions.can_root(Vector3i(21, 1, 21)),
		"a palm's seed roots on sand, a seed of no `roots_on` not")
	# A herbalist's luck raises a felled tree's seed chance (Felling.fell `luck`): an oak's 0.4 twice and a half is sure.
	var ow := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			ow.set_cell(x, 0, z, Mat.STONE)
	var oak := Trees.index("plants:oak")
	Growth.place(ow, 24, 1, 24, oak)
	Felling.fell(ow, Vector3i(24, 2, 24), Vector2(0.0, 1.0), false, Items.NORMAL_QUALITY, 0,
		1.0 / Trees.SPECIES[oak].seed_chance)
	var acorns := 0
	for key: Vector2i in ow.drops:
		for d: Array in ow.drops[key]:
			acorns += 1 if d[0] == Trees.SPECIES[oak].seed else 0
	_check(acorns >= 1, "with luck enough a felled oak always leaves acorns (%d)" % acorns)


## Watering a bed keeps what grows there: a sown crop and a sapling planted on a bed
## (whose record keeps its own third field: the young tree's flag, not the wetness).
func _test_water_keeps() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	who.item = "tools:iron_hoe"
	for x in range(9, 14):
		actions.dig_at(who, Vector3i(x, 1, 11), Vector3i.UP)
	who.inventory.add(GRAIN, 1)
	who.inventory.add("plants:acorn", 1)
	var crop := Vector3i(10, 1, 11)
	var root := Vector3i(11, 1, 11)
	_check(actions.plant_at(who, GRAIN, crop) and actions.plant_at(who, "plants:acorn", root)
		and Plants.is_sapling(actions.crop_on(root)), "wheat is sown and an acorn planted on beds")
	who.inventory.add("tools:watering_can_full", 1)
	who.item = "tools:watering_can_full"
	actions.water(who, [crop, root] as Array[Vector3i])
	actions.grow_fields(0.1, 0.0)
	actions.grow_fields(0.1, 0.0)
	_check(actions.crop_on(crop) == WHEAT and w.get_cell(crop.x, crop.y, crop.z) == Mat.BED_WET
		and not actions.can_water(root) and w.get_cell(root.x, root.y, root.z) == Mat.BED,
		"watered wheat stays: %s" % [w.field_at(crop)])
	_check(Plants.is_sapling(actions.crop_on(root)) and w.field_at(root)[2] < 1.0 and not w.trees.has(Vector2i(11, 11)),
		"a watered sapling stays a sapling: %s" % [w.field_at(root)])


## The copper and the iron can (backlog 2и item 3) water 3 and 5 beds a swing in a row across
## the way to the bed tapped, and hold 20 and 40 waterings a fill.
func _test_metal_cans() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	for z in range(4, 17):
		for x in range(4, 17):
			w.set_cell(x, 1, z, Mat.BED)
	var wet := func(cells: Array) -> int:
		var n := 0
		for c: Vector3i in cells:
			n += 1 if w.get_cell(c.x, c.y, c.z) == Mat.BED_WET else 0
		return n
	var all_wet := func() -> int:
		var n := 0
		for z in range(4, 17):
			for x in range(4, 17):
				n += 1 if w.get_cell(x, 1, z) == Mat.BED_WET else 0
		return n
	who.inventory.add("tools:iron_watering_can_full", 1)
	who.item = "tools:iron_watering_can_full"
	actions.dig_at(who, Vector3i(10, 1, 7), Vector3i.UP)
	var row: Array[Vector3i] = []
	for x in range(8, 13):
		row.append(Vector3i(x, 1, 7))
	_check(wet.call(row) == 5 and all_wet.call() == 5, "an iron can waters five beds in a row across the way north: %d" % all_wet.call())
	who.inventory.add("tools:copper_watering_can_full", 1)
	who.item = "tools:copper_watering_can_full"
	actions.dig_at(who, Vector3i(13, 1, 10), Vector3i.UP)
	_check(wet.call([Vector3i(13, 1, 9), Vector3i(13, 1, 10), Vector3i(13, 1, 11)]) == 3 and all_wet.call() == 8,
		"a copper can waters three beds in a row across the way east: %d" % all_wet.call())
	var uses := func(can: String) -> int:
		var n := 0
		while who.inventory.count(can) > 0 and n < 100:
			who.item = can
			actions.water(who, [Vector3i(5, 1, 5)] as Array[Vector3i])
			n += 1
		return n
	_check(uses.call("tools:copper_watering_can_full") == 17 and who.inventory.count("tools:copper_watering_can") == 1,
		"a copper can holds twenty waterings a fill (three spent above), then is empty")
	_check(uses.call("tools:iron_watering_can_full") == 35 and who.inventory.count("tools:iron_watering_can") == 1,
		"an iron can holds forty waterings a fill (five spent above), then is empty")


func _top_leaf(w: WorldData, x: int, z: int) -> int:
	var top := 0
	for y in w.size_y:
		top = y if w.get_cell(x, y, z) == Mat.LEAVES else top
	return top


func _test_save() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	who.inventory.add(GRAIN, 1)
	actions.plant_at(who, GRAIN, bed)
	w.field_at(bed)[1] = 1.5
	var key := WorldData.chunk_key(bed.x, bed.z)
	var packed := w.pack_chunk(key)
	var copy := WorldData.new(16, Vector2i(32, 32))
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(packed))) and copy.field_at(bed) == [WHEAT, 1.5, 0.0]
		and copy.get_cell(bed.x, bed.y, bed.z) == Mat.BED, "a bed and its crop come back with the chunk: %s" % [copy.field_at(bed)])
	var cards := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	var c: Dictionary = Plants.custom(WHEAT)
	_check(Foliage._crop(cards, bed.x, bed.y, bed.z, [WHEAT, 99.0, 0.0], rng) == 4 and not c.is_empty()
		and int(cards[12]) == Grass.CUSTOM + c.first + c.frames - 1, "a crop is drawn as four plants of its stage's frame")


## Works the farming marks of `plans` near `who` until none can be, at most `n` times.
func _work_marks(plans, actions, who, n: int) -> void:
	for i in n:
		if plans.farm(actions, who).get("idle", false):
			return


func _test_marks() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var plans := Plans.new()
	_check(Plans.is_mark(Plans.TILL) and Plans.is_mark(Plans.mark_of("sow", GRAIN)) and not Plans.is_mark(GRAIN)
		and not Plans.is_mark("materials:planks") and not Plans.is_mark(Plans.CUT) and Plans.sown(Plans.mark_of("sow", GRAIN)) == GRAIN,
		"the farming marks are told apart from the blueprint's ghost, a seed by its own mark")
	# Tilling a line: tapped on the air over the ground, the ground of each column is marked.
	_check(plans.mark(actions, who, "till", Vector3i(8, 2, 9), Vector3i(12, 2, 10), false) == 5
		and plans.cells.get(Vector3i(8, 1, 9)) == Plans.TILL and plans.cells.get(Vector3i(12, 1, 9)) == Plans.TILL,
		"a line of marks to till lies on the ground along the way the stroke went farthest")
	_check(plans.near(who).is_empty() and plans.near(who, true).size() == 5, "the marks are no ghost to build")
	var done := plans.farm(actions, who)
	_check(done.get("idle", false) and plans.cells.size() == 5 and who.said[-1].contains("hoe"),
		"with no hoe in the bag nothing is tilled, and it is said")
	who.inventory.add("tools:stone_hoe", 1)
	_work_marks(plans, actions, who, 10)
	var beds := 0
	for x in range(8, 13):
		beds += 1 if w.get_cell(x, 1, 9) == Mat.BED else 0
	_check(beds == 5 and plans.cells.is_empty(), "the button tills the marks with the hoe of the bag, and they go")
	# Sowing a square: the ground is tilled first, then sown.
	who.inventory.add(GRAIN, 10)
	who.item = GRAIN
	_check(plans.mark(actions, who, "sow", Vector3i(8, 1, 12), Vector3i(9, 1, 13), true) == 4, "a square of marks to sow")
	_work_marks(plans, actions, who, 20)
	var sown := 0
	for c in [Vector3i(8, 1, 12), Vector3i(9, 1, 12), Vector3i(8, 1, 13), Vector3i(9, 1, 13)]:
		sown += 1 if actions.crop_on(c) == WHEAT else 0
	_check(sown == 4 and plans.cells.is_empty() and who.inventory.count(GRAIN) == 6,
		"the square is tilled and sown with the grain of the bag: %d" % sown)
	# Watering it.
	who.item = ""
	_check(plans.mark(actions, who, "water", Vector3i(8, 1, 12), Vector3i(9, 1, 13), true) == 4, "marks to water the beds")
	_check(plans.mark(actions, who, "water", Vector3i(14, 1, 14), Vector3i(15, 1, 14), false) == 0, "but not the grass")
	who.inventory.add("tools:watering_can_full", 1)
	_work_marks(plans, actions, who, 10)
	_check(w.get_cell(8, 1, 12) == Mat.BED_WET and w.get_cell(9, 1, 13) == Mat.BED_WET and plans.cells.is_empty(),
		"the can of the bag waters the marked beds")
	# Reaping: green wheat waits, ripe is reaped.
	_check(plans.mark(actions, who, "reap", Vector3i(8, 1, 12), Vector3i(9, 1, 13), true) == 4, "marks to reap")
	_check(plans.farm(actions, who).get("idle", false) and plans.cells.size() == 4 and who.said[-1].contains("Not ripe"),
		"green wheat is not reaped: the marks wait")
	actions.grow_fields(Plants.BY_ID[WHEAT].grow_days, 0.0)
	_work_marks(plans, actions, who, 10)
	_check(actions.crop_on(Vector3i(8, 1, 12)) == "" and actions.crop_on(Vector3i(9, 1, 13)) == "" and plans.cells.is_empty(),
		"ripe wheat is reaped by hand with no sickle in the bag")
	# Winter: the seeds wait.
	clock.season = Clock.WINTER
	plans.mark(actions, who, "sow", Vector3i(8, 1, 9), Vector3i(8, 1, 9), false)
	who.item = GRAIN
	plans.mark(actions, who, "sow", Vector3i(8, 1, 9), Vector3i(8, 1, 9), false)
	_check(plans.farm(actions, who).get("idle", false) and plans.cells.size() == 1 and who.said[-1].contains("winter"),
		"nothing is sown in winter: the mark waits")
	clock.season = 1
	# Taking off: a stroke, or all near; the blueprint's ghost stays.
	plans.cells[Vector3i(10, 3, 10)] = "materials:planks"
	_check(plans.mark(actions, who, "sow", Vector3i(8, 1, 9), Vector3i(8, 1, 9), false, true) == 1
		and not plans.cells.has(Vector3i(8, 1, 9)), "a stroke takes the marks off")
	plans.mark(actions, who, "till", Vector3i(14, 1, 15), Vector3i(16, 1, 15), false)
	_check(plans.clear(actions, who, true) == 3 and plans.cells.size() == 1, "all the marks near go, the blueprint stays")
	_check(plans.clear(actions, who) == 1 and plans.cells.is_empty(), "and the blueprint goes by itself")
	var list := plans.to_list()
	plans.mark(actions, who, "till", Vector3i(14, 1, 15), Vector3i(16, 1, 15), false)
	plans.from_list(plans.to_list())
	_check(list.is_empty() and plans.cells.size() == 3, "the marks are saved with the blueprint")
	# A save from before marks began with `~` kept a mark to sow as the seed alone (GAME-8).
	plans.from_list([[Vector3i(8, 1, 9), GRAIN], [Vector3i(9, 1, 9), Plans.mark_of("sow", GRAIN)]])
	_check(plans.cells.get(Vector3i(8, 1, 9)) == Plans.mark_of("sow", GRAIN) and plans.cells.get(Vector3i(9, 1, 9)) == Plans.mark_of("sow", GRAIN),
		"an old save's seed mark is read as a mark to sow")


class AllClaimed extends RefCounted:
	func claim_at(_c: Vector3i) -> Dictionary:
		return {"id": 1}


## Nature on its own over the warm days (ActionsNature): bare natural ground beside grass
## grows over, a bush and a grown tree spread their kind near them (a wild seed of a
## species with no sapling of its own sprouts as one alike and grows into its own), on
## claimed land too; a chunk works each warm day once, catches up the days it missed,
## and keeps the count with it in a save.
func _test_nature() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	actions.territory = AllClaimed.new()
	var key := Vector2i(0, 0)
	var bare := Vector3i(6, 1, 6)
	w.set_cell(bare.x, bare.y, bare.z, Mat.DIRT)
	w.set_natural(bare.x, bare.y, bare.z, true)
	var placed_dirt := Vector3i(3, 1, 3)
	w.set_cell(placed_dirt.x, placed_dirt.y, placed_dirt.z, Mat.DIRT)
	var bush_at := Vector3i(8, 2, 8)
	Growth.place_bush(w, bush_at.x, bush_at.y, bush_at.z, 0)
	var birch := Trees.index("plants:birch")
	Growth.place(w, 9, 2, 3, birch, 0.6)
	_check(actions.sapling_of("plants:oak") == "plants:oak_sapling" and actions.sapling_of("plants:birch") != ""
		and actions.sapling_of("plants:spruce") == "plants:spruce_sapling", "a tree with no sapling of its own sprouts as one alike")
	_check(is_equal_approx(WorldActions.chance_over(0.6, 1.0), 0.6) and WorldActions.chance_over(0.6, 1.0 / 42.0) < 0.03
		and is_equal_approx(1.0 - pow(1.0 - WorldActions.chance_over(0.6, 0.5), 2.0), 0.6), "a year's chance is shared out over its days")
	var bushes := w.bushes.size()
	var wild := []
	# Thirty years of warm days, a day at a time.
	for d in int(WorldActions.WARM_DAYS) * 30:
		clock.warm_days += 1
		for row in WorldData.CHUNK:
			actions.regrow_row(key, row, 1.0 / WorldActions.WARM_DAYS)
	for c: Vector3i in w.fields.get(key, {}):
		wild.append(w.fields[key][c])
	_check(w.get_cell(bare.x, bare.y, bare.z) == Mat.GRASS, "bare natural ground beside grass grows over, on claimed land too")
	_check(w.get_cell(placed_dirt.x, placed_dirt.y, placed_dirt.z) == Mat.DIRT, "dirt the player laid stays")
	_check(w.bushes.size() > bushes, "a bush puts new ones of its kind beside it (%d to %d)" % [bushes, w.bushes.size()])
	_check(not wild.is_empty() and wild[0].size() == 4 and wild[0][3] == "plants:birch" and Plants.is_sapling(wild[0][0])
		and WorldActions.sapling_tree(wild[0]) == birch, "a birch sows a wild sapling of its own species: %s" % [wild])
	# The days of a chunk: worked once a warm day, the count kept in its save.
	var c = w.chunks[key]
	c.final = true
	c.grown = -1
	clock.warm_days = 20
	for i in 40:
		actions.step_nature(WorldActions.NATURE_EVERY)
	_check(c.grown == 20, "a chunk first seen starts from today")
	clock.warm_days = 25
	actions.step_nature(WorldActions.NATURE_EVERY)
	actions.step_nature(WorldActions.NATURE_EVERY)
	_check(c.grown == 25 and is_equal_approx(actions._nature_share, 5.0 / WorldActions.WARM_DAYS), "a chunk five warm days behind works them at once")
	for i in 3 * WorldData.CHUNK:
		actions.step_nature(WorldActions.NATURE_EVERY)
	clock.warm_days = 25 + 1000
	actions.step_nature(WorldActions.NATURE_EVERY)
	actions.step_nature(WorldActions.NATURE_EVERY)
	_check(is_equal_approx(actions._nature_share, 1.0), "long away, a chunk catches up a year at most")
	var packed := w.pack_chunk(key)
	var again := WorldData.new(16, Vector2i(32, 32))
	_check(again.unpack_chunk(packed) and again.chunks[key].grown == 1025 and again.fields.get(key, {}).size() == w.fields.get(key, {}).size(),
		"the warm days grown and the wild saplings' species are saved with the chunk")
	var saved := clock.to_dict()
	var clock2 := Clock.new()
	clock2.from_dict(saved)
	_check(clock2.warm_days == 1025, "the clock keeps its count of warm days")
	var days := Clock.new()
	days.time_speed = 1.0
	days.season = Clock.WINTER
	days._pass_time(Clock.DAY_LENGTH * 1.01)
	_check(days.warm_days == 0, "a winter day is not a warm day")
	days.season = 1
	days._pass_time(Clock.DAY_LENGTH)
	_check(days.warm_days == 1, "a summer day is")


## A stump left in the ground (decision 222, item 3): a broadleaf one becomes a young tree of
## its kind its species' `stump_sprouts` warm years after it was first seen, then grows up
## like a sapling; a conifer's never does; the count is saved with the chunk; an uprooted one
## is forgotten.
func _test_stump_sprouts() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var birch := Trees.index("plants:birch")
	var spruce := Trees.index("plants:spruce")
	_check(Trees.SPECIES[birch].stump_sprouts > 0.0 and Trees.SPECIES[spruce].stump_sprouts == 0.0,
		"a birch's stump grows back, a spruce's does not")
	var b := Vector2i(21, 21)
	var sp := Vector2i(25, 21)
	Growth.place(w, b.x, 2, b.y, birch, 0.6)
	Growth.place(w, sp.x, 2, sp.y, spruce, 0.6)
	Felling.fell(w, Vector3i(b.x, 3, b.y), Vector2(1.0, 0.0))
	Felling.fell(w, Vector3i(sp.x, 3, sp.y), Vector2(-1.0, 0.0))
	_check(w.log_col(b.x, b.y) == 1 << 2 and w.log_col(sp.x, sp.y) == 1 << 2, "both felled to a stump")
	var key := WorldData.chunk_key(b.x, b.y)
	clock.warm_days = 10
	actions.regrow_row(key, b.y - key.y * WorldData.CHUNK, 0.0)
	_check(w.tree_cut.get(b) == 10 and not w.tree_cut.has(sp), "nature notes the day it first sees a broadleaf stump: %s" % [w.tree_cut])
	var again := WorldData.new(16, Vector2i(32, 32))
	_check(again.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and again.tree_cut.get(b) == 10,
		"the stump's day comes back with the chunk")
	var year := int(ceil(Trees.SPECIES[birch].stump_sprouts * actions.warm_year()))
	clock.warm_days = 10 + year - 1
	_check(not actions.sprout_stumps(key, b.y) and w.log_col(b.x, b.y) == 1 << 2, "a day short of its year it is a stump")
	clock.warm_days = 10 + year
	_check(actions.sprout_stumps(key, b.y), "a year on it grows")
	var f: Variant = w.field_at(Vector3i(b.x, 1, b.y))
	_check(Growth.young_at(w, b.x, 2, b.y) and f != null and f[3] == "plants:birch" and w.trees.get(b) == birch
		and not w.tree_cut.has(b), "the birch's stump is a young birch now: %s" % [f])
	_check(w.log_col(sp.x, sp.y) == 1 << 2, "the spruce's stays a stump")
	for i in 20:
		actions.grow_fields(10.0, 0.0)
	_check(w.field_at(Vector3i(b.x, 1, b.y)) == null and not Growth.young_at(w, b.x, 2, b.y)
		and w.log_col(b.x, b.y) != 1 << 2 and w.trees.get(b) == birch, "the young birch grows up into a birch")
	# An uprooted stump is forgotten.
	var o := Vector2i(17, 25)
	Growth.place(w, o.x, 2, o.y, birch, 0.6)
	Felling.fell(w, Vector3i(o.x, 3, o.y), Vector2(1.0, 0.0))
	actions.sprout_stumps(WorldData.chunk_key(o.x, o.y), o.y)
	_check(w.tree_cut.has(o), "another stump noted")
	Felling.fell(w, Vector3i(o.x, 2, o.y), Vector2(1.0, 0.0))
	actions.sprout_stumps(WorldData.chunk_key(o.x, o.y), o.y)
	_check(not w.tree_cut.has(o), "uprooted, its day is forgotten")


## A trodden path (ActionsDig.wear): natural grass walked over half its `tread_steps` is
## cut short, at all of them it becomes the path its `tread` names, quicker to walk;
## the steps fade over the path's `overgrow_days`; a path walked again keeps, one nobody
## walks grows back into what it was; a sown cell is not trodden; it is saved with the chunk.
func _test_paths() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var path := Mat.tread_to[Mat.GRASS]
	_check(path >= 0 and Mat.paces[path] > 1.0 and Mat.paces[Mat.GRASS] == 1.0, "grass treads into a path quicker to walk")
	var steps: int = Mat.RECORDS[Mat.GRASS].tread_steps
	var days: float = Mat.RECORDS[path].overgrow_days
	var cell := Vector3i(5, 1, 5)
	var col := Vector2i(cell.x, cell.z)
	w.set_natural(cell.x, cell.y, cell.z, true)
	for i in steps / 2 - 1:
		actions.wear(cell)
	_check(w.turf_at(cell) == null, "a few steps leave the grass")
	actions.wear(cell)
	_check(w.turf_at(cell) == "", "half the steps cut the grass short")
	for i in steps / 2 - 1:
		actions.wear(cell)
	_check(w.get_cell(cell.x, cell.y, cell.z) == Mat.GRASS, "one step short of a path it is grass")
	actions.wear(cell)
	_check(w.get_cell(cell.x, cell.y, cell.z) == path and w.wear_at(col)[2] == "core:grass" and w.turf_at(cell) == null,
		"all the steps tread a path, which remembers it was grass: %s" % [w.wear_at(col)])
	# Steps far apart fade before they make a path.
	var slow := Vector3i(7, 1, 5)
	w.set_natural(slow.x, slow.y, slow.z, true)
	for i in steps * 2:
		clock.day += int(days)
		actions.wear(slow)
	_check(w.get_cell(slow.x, slow.y, slow.z) == Mat.GRASS, "steps days apart fade away")
	# Not on what was sown, nor on what was laid.
	var sown := Vector3i(9, 1, 5)
	w.set_natural(sown.x, sown.y, sown.z, true)
	w.set_turf(sown, WHEAT)
	var laid := Vector3i(11, 1, 5)
	for i in steps:
		actions.wear(sown)
		actions.wear(laid)
	_check(w.get_cell(sown.x, sown.y, sown.z) == Mat.GRASS and w.get_cell(laid.x, laid.y, laid.z) == Mat.GRASS,
		"neither a sown cell nor grass the player laid becomes a path")
	# Saved with the chunk.
	var key := WorldData.chunk_key(cell.x, cell.z)
	var again := WorldData.new(16, Vector2i(32, 32))
	_check(again.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and again.wear_at(col) == w.wear_at(col)
		and again.get_cell(cell.x, cell.y, cell.z) == path, "a path and its steps come back with the chunk")
	# Walked again it keeps; left alone it grows over.
	clock.day += int(days) - 1
	actions.wear(cell)
	clock.day += int(days) - 1
	actions.overgrow(key)
	_check(w.get_cell(cell.x, cell.y, cell.z) == path, "a path walked keeps")
	clock.day += 2
	actions.overgrow(key)
	_check(w.get_cell(cell.x, cell.y, cell.z) == Mat.GRASS and w.wear_at(col) == null, "a path nobody walks grows over into grass")
	_check(w.wear_at(Vector2i(slow.x, slow.z)) == null, "faded steps are forgotten")
	# A body walks quicker on it.
	w.set_cell(cell.x, cell.y, cell.z, path)
	var body := Body.new()
	body.world = w
	body.on_ground = true
	var on_path := body.speed_at(Vector3(cell.x + 0.5, 2.0, cell.z + 0.5) * WorldData.CELL)
	var on_grass := body.speed_at(Vector3(slow.x + 0.5, 2.0, slow.z + 0.5) * WorldData.CELL)
	_check(is_equal_approx(on_path, on_grass * Mat.paces[path]), "a body walks quicker on the path: %f, %f" % [on_path, on_grass])


## A wild sowing (grain on grass, not tilled): the grass stays, the crop keeps half its
## seed's quality, a can waters it and rain wets it like a bed, only about WILD_SPROUTS
## of the sprouts come up, a ripe one is reaped and leaves the grass, winter kills it;
## the marks to sow sow it wild with no hoe in the bag.
func _test_wild() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var c := Vector3i(10, 1, 8)
	who.inventory.add(GRAIN, 5, 0, null, 80)
	who.item = GRAIN
	_check(actions.plant_at(who, GRAIN, c) and actions.crop_on(c) == WHEAT and w.get_cell(c.x, c.y, c.z) == Mat.GRASS
		and actions.wild_crop(c), "grain is sown on grass without tilling, the grass stays")
	_check(w.field_at(c).size() == 5 and w.field_at(c)[4] == 40, "a wild sowing keeps half its seed's quality: %s" % [w.field_at(c)])
	_check(not actions.can_till(c) and not actions.plant_at(who, GRAIN, c), "nothing tills or sows over it")
	var days: float = Plants.BY_ID[WHEAT].grow_days
	actions.grow_fields(days, 0.0)
	_check(actions.growth(c) == 0.0 and actions.crop_on(c) == WHEAT, "dry, it does not grow")
	_check(actions.can_water(c), "a can waters it")
	actions.wet(c, clock.now() + 100.0)
	_check(w.get_cell(c.x, c.y, c.z) == Mat.GRASS and actions.wet_at(c), "wet, the grass under it keeps its look")
	# Many sown at once: about WILD_SPROUTS of them come up.
	var cells: Array[Vector3i] = []
	for z in range(2, 30):
		for x in range(2, 30):
			if Vector2i(x, z) != Vector2i(c.x, c.z):
				cells.append(Vector3i(x, 1, z))
	who.inventory.add(GRAIN, cells.size())
	for x in cells:
		actions.sow(who, Items.get_item(GRAIN), x)
		actions.wet(x, clock.now() + 100.0)
	actions.grow_fields(days * 1.5, 0.0)
	var up := 0
	for x in cells:
		up += 1 if actions.crop_on(x) == WHEAT else 0
	var share := float(up) / cells.size()
	_check(absf(share - actions.WILD_SPROUTS) < 0.08, "about %.0f%% of a wild sowing comes up: %.2f" % [actions.WILD_SPROUTS * 100.0, share])
	var ripe: Vector3i = c
	for x in cells:
		if actions.crop_on(x) == WHEAT:
			ripe = x
			break
	_check(actions.ripe_at(ripe), "what came up ripens")
	_check(WorldActions.crop_quality(Who.new(), w.field_at(ripe), 0.0) == 25,
		"a wild crop of normal seed is of half the normal quality")
	actions.reap(who, [ripe], "")
	_check(actions.crop_on(ripe) == "" and w.field_at(ripe) == null and w.get_cell(ripe.x, ripe.y, ripe.z) == Mat.GRASS,
		"reaped, the grass is left with no record")
	var unripe := 0
	for x in cells:
		unripe += 1 if w.field_at(x) != null and not actions.ripe_at(x) else 0
	clock.season = Clock.WINTER
	actions.grow_fields(0.1, 0.0)
	var left := 0
	for x in cells:
		left += 1 if w.field_at(x) != null and not actions.ripe_at(x) else 0
	_check(left == 0, "winter kills an unripe wild sowing, nothing of it is left (%d were)" % unripe)
	for x in cells:
		if w.field_at(x) != null:
			w.set_field(x, null)
	clock.season = 1
	# The marks to sow sow wild with no hoe in the bag.
	var plans := Plans.new()
	who.inventory.add(GRAIN, 4)
	_check(plans.mark(actions, who, "sow", Vector3i(8, 1, 12), Vector3i(9, 1, 12), false) == 2, "marks to sow on grass")
	_work_marks(plans, actions, who, 10)
	_check(actions.wild_crop(Vector3i(8, 1, 12)) and actions.wild_crop(Vector3i(9, 1, 12)) and plans.cells.is_empty(),
		"with no hoe in the bag the marks are sown wild")
	_check(plans.mark(actions, who, "water", Vector3i(8, 1, 12), Vector3i(9, 1, 12), false) == 2
		and plans.mark(actions, who, "reap", Vector3i(8, 1, 12), Vector3i(9, 1, 12), false) == 2,
		"a wild sowing is marked to water and to reap")


## The beds near a player grow every look, the far ones a share at a time, each catching up
## the days since its last look, and wet by a rain that fell while nobody looked (GAME-10).
func _test_far_beds() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	who.item = "tools:stone_hoe"
	who.inventory.add(GRAIN, 4)
	# A bed in each of the four chunks of the world, sown and wet for long.
	var beds: Array[Vector3i] = [Vector3i(3, 1, 3), Vector3i(19, 1, 3), Vector3i(3, 1, 19), Vector3i(19, 1, 19)]
	for bed in beds:
		who.position = (Vector3(bed) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
		actions.dig_at(who, bed, Vector3i.UP)
		actions.plant_at(who, GRAIN, bed)
		actions.wet(bed, clock.now() + 100.0)
	var steps := 40
	for i in steps:
		actions.step_fields(1.0, 0.0, [])
	var all_days := clock.days(float(steps))
	var behind := 0
	for bed in beds:
		var grown: float = w.field_at(bed)[1]
		_check(grown <= all_days + 0.0001 and grown >= clock.days(float(steps - 4)) - 0.0001,
			"a far bed catches up the days since its last look: %.5f of %.5f" % [grown, all_days])
		if grown < all_days - 0.0001:
			behind += 1
	_check(behind > 0, "with nobody near, not every bed is looked at every time")
	# One standing by a bed has it looked at every time.
	var near: Vector3i = beds[0]
	who.position = (Vector3(near) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
	actions.step_fields(1.0, 0.0, [who])
	var was: float = w.field_at(near)[1]
	actions.step_fields(1.0, 0.0, [who])
	actions.step_fields(1.0, 0.0, [who])
	_check(is_equal_approx(w.field_at(near)[1] - was, clock.days(2.0)), "a bed near a player grows every look")
	# A dry far bed is wet by a rain that fell while it was not looked at.
	var dry := Vector3i(20, 1, 20)
	who.position = (Vector3(dry) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
	actions.dig_at(who, dry, Vector3i.UP)
	actions.step_fields(1.0, 0.5, [])
	for i in steps:
		actions.step_fields(1.0, 0.0, [])
	_check(w.get_cell(dry.x, dry.y, dry.z) == Mat.BED_WET, "a far bed is wet by the rain that fell since its last look")


## Compost (an item with `fertilises`) is put on a bed like seeds: the bed's crop grows that
## many times faster, sown before or after; reaping takes it off; the chunk keeps it.
func _test_fertilise() -> void:
	const COMPOST := "plants:compost"
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var pace: float = Items.get_item(COMPOST).get("fertilises", 0.0)
	_check(pace > 1.0 and Tools.use_of(COMPOST) == "sow", "compost is a fertiliser held like seeds: %.2f" % pace)
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	who.inventory.add(COMPOST, 2)
	who.inventory.add(GRAIN, 2)
	_check(not actions.plant_at(who, COMPOST, Vector3i(12, 1, 8)) and who.inventory.count(COMPOST) == 2,
		"compost goes on a bed, not on grass")
	_check(actions.plantable(COMPOST, bed) and actions.plant_at(who, COMPOST, bed) and actions.fed_at(bed)
		and who.inventory.count(COMPOST) == 1, "compost is put on an empty bed")
	_check(not actions.plant_at(who, COMPOST, bed) and not actions.plantable(COMPOST, bed) and who.inventory.count(COMPOST) == 1,
		"a bed is fertilised once")
	_check(actions.plant_at(who, GRAIN, bed) and actions.fed_at(bed), "grain sown on a fertilised bed keeps it fertilised")
	actions.wet(bed, clock.now() + 100.0)
	var days: float = Plants.BY_ID[WHEAT].grow_days
	actions.grow_fields(days * 0.5 / pace, 0.0)
	_check(is_equal_approx(actions.growth(bed), 0.5), "a fertilised bed grows %.2f times faster: %.2f" % [pace, actions.growth(bed)])
	var key := WorldData.chunk_key(bed.x, bed.z)
	var copy := WorldData.new(16, Vector2i(32, 32))
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and WorldActions.fed_of(copy.field_at(bed)) == pace
		and copy.field_at(bed)[0] == WHEAT, "the chunk keeps the bed fertilised: %s" % [copy.field_at(bed)])
	actions.grow_fields(days, 0.0)
	who.item = ""
	_check(actions.ripe_at(bed) and actions.dig_at(who, bed, Vector3i.UP).has("swing") and not actions.fed_at(bed)
		and actions.crop_on(bed) == "", "reaping the crop uses the fertiliser up")


## The droppings of a yard are the weaker fertiliser: compost goes over them on the same bed, they over nothing; one that
## lasts several harvests (ash) is not spoiled by a stronger one that goes with the crop.
func _test_manure() -> void:
	const MANURE := "animals:manure"
	const COMPOST := "plants:compost"
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var weak: float = Items.get_item(MANURE).fertilises
	var strong: float = Items.get_item(COMPOST).fertilises
	_check(weak > 1.0 and strong > weak, "droppings feed a bed less than compost: %.2f, %.2f" % [weak, strong])
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	who.inventory.add(MANURE, 3)
	who.inventory.add(COMPOST, 3)
	_check(actions.plant_at(who, MANURE, bed) and WorldActions.fed_of(w.field_at(bed)) == weak and not actions.plant_at(who, MANURE, bed)
		and who.inventory.count(MANURE) == 2, "put on a bed as compost is, once")
	_check(actions.plant_at(who, COMPOST, bed) and WorldActions.fed_of(w.field_at(bed)) == strong, "compost goes over them")
	_check(not actions.plantable(MANURE, bed) and not actions.plant_at(who, MANURE, bed) and WorldActions.fed_of(w.field_at(bed)) == strong
		and who.inventory.count(MANURE) == 2, "they do not go over compost")
	w.set_field(bed, ["", 0.0, 0.0, "", Quality.NORMAL, weak, 0, 0.0, 0.0, 2])
	_check(WorldActions.lasts_of(w.field_at(bed)) == 2 and not actions.plantable(COMPOST, bed), "a lasting fertiliser is not spoiled by a stronger one")


## Peas (`leaves_fed`) leave the bed they are reaped from fertilised for the next sowing, grain does not.
func _test_peas_feed() -> void:
	const PEAS := "plants:peas"
	var setup := _world()
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var pace: float = Plants.BY_ID["plants:peas"].get("leaves_fed", 0.0)
	_check(pace > 1.0, "peas leave their bed fertilised: %.2f" % pace)
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	who.inventory.add(PEAS, 1)
	who.inventory.add(GRAIN, 1)
	_check(actions.plant_at(who, PEAS, bed) and not actions.fed_at(bed), "peas are sown on a bed not fertilised")
	actions.wet(bed, clock.now() + 100.0)
	actions.grow_fields(Plants.BY_ID["plants:peas"].grow_days, 0.0)
	who.item = ""
	_check(actions.ripe_at(bed) and actions.dig_at(who, bed, Vector3i.UP).has("swing") and actions.crop_on(bed) == ""
		and actions.fed_at(bed) and WorldActions.fed_of(actions.world.field_at(bed)) == pace, "a bed reaped of peas stays fertilised")
	_check(actions.plant_at(who, GRAIN, bed) and actions.fed_at(bed), "the next sowing keeps the bed fertilised")

## Volcanic ash (a fertiliser with `feeds_for`) stays in the bed for so many harvests, whatever is sown there; a giant
## counts as one, for each of its beds; the chunk keeps how many are left. Compost goes with the first.
func _test_ash_lasts() -> void:
	const ASH := "resources:volcanic_ash"
	var ash := Items.get_item(ASH)
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	_check(ash.fertilises > 1.0 and ash.feeds_for == 3 and Tools.use_of(ASH) == "sow", "ash feeds a bed for three harvests")
	var bed := Vector3i(10, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, bed, Vector3i.UP)
	for id: String in [ASH, "plants:compost", GRAIN]:
		who.inventory.add(id, 5)
	_check(actions.plant_at(who, ASH, bed) and WorldActions.fed_of(w.field_at(bed)) == ash.fertilises and WorldActions.lasts_of(w.field_at(bed)) == 3
		and not actions.plantable(ASH, bed) and not actions.plant_at(who, "plants:compost", bed) and who.inventory.count(ASH) == 4
		and who.inventory.count("plants:compost") == 5, "one handful is put on a bed, nothing else feeds it then")
	var days: float = Plants.BY_ID[WHEAT].grow_days
	who.item = ""
	var left := []
	for i in 4:
		_check(actions.plant_at(who, GRAIN, bed), "sown, harvest %d" % (i + 1))
		actions.wet(bed, clock.now() + 100.0)
		actions.grow_fields(days * 0.5, 0.0)
		left.append([WorldActions.lasts_of(w.field_at(bed)), is_equal_approx(actions.growth(bed), 0.5 * (ash.fertilises if i < 3 else 1.0))])
		if i == 1:
			var key := WorldData.chunk_key(bed.x, bed.z)
			var copy := WorldData.new(16, Vector2i(32, 32))
			_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and WorldActions.lasts_of(copy.field_at(bed)) == 2
				and WorldActions.fed_of(copy.field_at(bed)) == ash.fertilises, "the chunk keeps how many harvests it feeds yet: %s" % [copy.field_at(bed)])
		actions.grow_fields(days, 0.0)
		actions.dig_at(who, bed, Vector3i.UP)
	_check(left == [[3, true], [2, true], [1, true], [0, true]] and not actions.fed_at(bed) and w.field_at(bed).size() == 3,
		"it feeds three harvests and is gone with the third: %s, then %s" % [left, w.field_at(bed)])
	# Peas leave the bed fed by themselves: once the ash is gone, not on top of it.
	w.set_field(bed, ["plants:peas", Plants.BY_ID["plants:peas"].grow_days, 0.0, "", Quality.NORMAL, ash.fertilises, 0, 0.0, 0.0, 2])
	actions.dig_at(who, bed, Vector3i.UP)
	var after: Array = w.field_at(bed).duplicate()
	w.set_field(bed, ["plants:peas", Plants.BY_ID["plants:peas"].grow_days, 0.0, "", Quality.NORMAL, ash.fertilises, 0, 0.0, 0.0, 1])
	actions.dig_at(who, bed, Vector3i.UP)
	_check(WorldActions.lasts_of(after) == 1 and WorldActions.lasts_of(w.field_at(bed)) == 0
		and WorldActions.fed_of(w.field_at(bed)) == float(Plants.BY_ID["plants:peas"].leaves_fed), "peas feed the bed after the ash is gone: %s, %s" % [after, w.field_at(bed)])
	# A giant over four beds with ash.
	const TURNIP := "plants:turnip"
	var crop: Dictionary = Plants.BY_ID[TURNIP]
	var was: float = crop.giant_chance
	crop.giant_chance = 1.0
	var square: Array[Vector3i] = [Vector3i(12, 1, 8), Vector3i(13, 1, 8), Vector3i(12, 1, 9), Vector3i(13, 1, 9)]
	for c in square:
		w.set_cell(c.x, c.y, c.z, Mat.of_role("bed", Mat.BED))
		w.set_field(c, [TURNIP, 0.0, clock.now() + 100.0, "", Quality.NORMAL, ash.fertilises, 0, 0.0, 0.0, 3, 2.0])
	actions.grow_fields(crop.grow_days, 0.0)
	var giant := actions.giant_on(square[0])
	who.position = (Vector3(square[3]) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL
	actions.dig_at(who, square[3], Vector3i.UP)
	_check(giant == crop.giant and square.all(func(c: Vector3i) -> bool:
		var f: Array = w.field_at(c)
		return f[0] == "" and WorldActions.lasts_of(f) == 2 and WorldActions.fed_of(f) == ash.fertilises and WorldActions.keeps_of(f) == 2.0),
		"a giant reaped takes one harvest of the ash off each of its beds, no pumice: %s" % [w.field_at(square[1])])
	crop.giant_chance = was


## Pumice (an item with `keeps_wet`) put in a bed stays there: the bed keeps its water twice as long, from the can, the
## rain or a ditch, now and after every harvest; the ash and it lie in one bed together.
func _test_pumice() -> void:
	const PUMICE := "resources:pumice"
	const ASH := "resources:volcanic_ash"
	var keeps: float = Items.get_item(PUMICE).keeps_wet
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	_check(keeps == 2.0 and Tools.use_of(PUMICE) == "sow", "pumice keeps a bed wet twice as long")
	var bed := Vector3i(10, 1, 8)
	var plain := Vector3i(11, 1, 8)
	who.item = "tools:stone_hoe"
	for c: Vector3i in [bed, plain]:
		actions.dig_at(who, c, Vector3i.UP)
		actions.wet(c, clock.now() + WorldActions.WET_DAYS)
	for id: String in [PUMICE, ASH, GRAIN]:
		who.inventory.add(id, 5)
	_check(not actions.plant_at(who, PUMICE, Vector3i(12, 1, 8)) and who.said.size() == 1 and actions.plantable(PUMICE, bed)
		and actions.plant_at(who, PUMICE, bed) and not actions.plantable(PUMICE, bed) and not actions.plant_at(who, PUMICE, bed)
		and who.inventory.count(PUMICE) == 4 and who.said.size() == 2 and who.said[0] != who.said[1], "one piece goes in a bed, once, not on grass: %s" % [who.said])
	_check(is_equal_approx(w.field_at(bed)[2] - clock.now(), WorldActions.WET_DAYS * keeps) and is_equal_approx(actions.wet_days(bed), WorldActions.WET_DAYS * keeps)
		and is_equal_approx(actions.wet_days(plain), WorldActions.WET_DAYS) and not actions.fed_at(bed), "the water in it lasts longer at once, and the bed is not fertilised by it")
	_check(actions.plant_at(who, ASH, bed) and actions.fed_at(bed) and WorldActions.keeps_of(w.field_at(bed)) == keeps, "ash goes on the same bed")
	_check(actions.plant_at(who, GRAIN, bed) and WorldActions.keeps_of(w.field_at(bed)) == keeps, "sown, the bed has its pumice still")
	var copy := WorldData.new(16, Vector2i(32, 32))
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(WorldData.chunk_key(bed.x, bed.z))))) and copy.field_at(bed) == w.field_at(bed)
		and copy.field_at(bed).size() == 11 and copy.field_at(plain).size() == 3, "a chunk keeps it: %s" % [copy.field_at(bed)])
	w.set_field(bed, [WHEAT, Plants.BY_ID[WHEAT].grow_days, 0.0, "", Quality.NORMAL, 1.0, 0, 0.0, 0.0, 0, keeps])
	who.item = ""
	_check(actions.dig_at(who, bed, Vector3i.UP).has("swing") and actions.crop_on(bed) == "" and WorldActions.keeps_of(w.field_at(bed)) == keeps, "reaped, it stays in the bed")
	# Rain and the can: how long each of the two stays wet.
	var dries := {}
	for way: String in ["rain", "can"]:
		for c: Vector3i in [bed, plain]:
			w.field_at(c)[2] = 0.0
		if way == "rain":
			actions.grow_fields(0.01, 1.0)
		else:
			who.inventory.add("tools:watering_can", 1)
			actions.water(who, [bed, plain] as Array[Vector3i], "tools:watering_can")
		dries[way] = [w.field_at(bed)[2] - clock.now(), w.field_at(plain)[2] - clock.now()]
	_check(dries.values().all(func(d: Array) -> bool: return d[1] > 1.5 and absf(d[0] - d[1] - WorldActions.WET_DAYS * (keeps - 1.0)) < 0.1),
		"rain and a can keep it wet twice as long as the bed beside it: %s" % [dries])


## Every wild plant but the low grass, the ears, wild flax (sown already), the corals and the wild kin
## picked for a crop's seeds (wild pumpkin and sunflower: `gives` them) and two flowers of the steppe in bloom
## (feather grass goes into a dry bouquet, a poppy's seeds into rolls) and ivy, the wild vine and the wild lemon, whose cuttings and seeds are planted, now and then
## gives seeds or spores, sown into a crop of four stages that gives them back; a water
## lily's go on still water and a cactus's on bare ground, both growing unwatered, spores
## only in the shade of the crowns (ActionsFarm.sown_on).
func _test_sown_wild() -> void:
	for id: String in Plants.BY_ID:
		var p: Dictionary = Plants.BY_ID[id]
		if p.kind in [Plants.KINDS.CROP, Plants.KINDS.SAPLING, Plants.KINDS.TUFT, Plants.KINDS.EARS, Plants.KINDS.WEED] or id == "plants:flax":
			continue
		if Plants.custom(id).get("grows", "") == "seafloor":
			continue  # corals are animals on the reef floor: they give no seeds
		if not p.get("breaks_to", {}).is_empty():
			continue  # a deposit (obsidian on basalt) is stone
		if id in ["biomes:feather_grass", "biomes:poppy"]:
			continue
		if p.gives.keys().any(func(item: String) -> bool: return Plants.is_crop(Items.get_item(item).get("crop", ""))):
			continue
		if p.gives.keys().any(func(item: String) -> bool: return float(Items.get_item(item).get("climbs", 0.0)) > 0.0):
			continue  # ivy is planted by its cuttings, at a wall
		if p.gives.keys().any(func(item: String) -> bool: return Items.get_item(item).get("vine", {}).get("makes", "") != ""):
			continue  # so is the wild vine, at a trellis
		if p.gives.keys().any(func(item: String) -> bool: return float(Items.get_item(item).get("tub", {}).get("grows", 0.0)) > 0.0):
			continue  # and the wild lemon by its seeds, in a tub
		var seeds := ""
		for item: String in p.get("finds", {}):
			var crop: String = Items.get_item(item).get("crop", "")
			if Plants.is_crop(crop) and Plants.BY_ID[crop].gives.has(item) and Plants.custom(crop).frames == 4:
				seeds = item
		_check(seeds != "" and p.finds[seeds] <= 0.25, "%s now and then gives seeds sown into a crop of it" % id)
	var setup := _world()
	var w: WorldData = setup[0]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	for z in range(10, 13):
		for x in range(12, 15):
			w.set_cell(x, 1, z, Mat.WATER)
	var pond := Vector3i(12, 1, 10)
	var lily := "plants:water_lily_seeds"
	var lilies := "plants:sown_water_lily"
	who.inventory.add(lily, 3)
	_check(not actions.plant_at(who, lily, Vector3i(10, 1, 8)), "a water lily's seeds are not sown on grass")
	_check(actions.plant_at(who, lily, pond) and actions.crop_on(pond) == lilies and w.get_cell(pond.x, pond.y, pond.z) == Mat.WATER,
		"a water lily's seeds are sown on still water")
	_check(actions.wet_at(pond) and not actions.can_water(pond), "what is sown on water needs no watering")
	actions.grow_fields(Plants.BY_ID[lilies].grow_days, 0.0)
	_check(actions.ripe_at(pond), "a water lily grows on the water unwatered and ripens")
	var rng := RandomNumberGenerator.new()
	var cards := PackedFloat32Array()
	_check(Foliage._crop_kind(w.field_at(pond)) >= Grass.CUSTOM and Foliage._crop(cards, 0, 1, 0, w.field_at(pond), rng) == 2,
		"a crop two cards wide is drawn as one plant of two cards")
	actions.reap(who, [pond], "")
	_check(w.field_at(pond) == null and w.get_cell(pond.x, pond.y, pond.z) == Mat.WATER, "reaped, the water is left with no record")
	_check(not actions.can_mow(Vector3i(13, 1, 11)), "no water lily floats here to pick")
	var cactus := "plants:cactus_seeds"
	var stone := Vector3i(9, 1, 9)
	w.set_cell(stone.x, stone.y, stone.z, Mat.STONE)
	who.inventory.add(cactus, 3)
	_check(not actions.plant_at(who, cactus, Vector3i(10, 1, 9)), "a cactus's seeds are not sown on grass")
	_check(actions.plant_at(who, cactus, stone) and actions.crop_on(stone) == "plants:sown_cactus", "a cactus's seeds are sown on bare stone")
	actions.grow_fields(Plants.BY_ID["plants:sown_cactus"].grow_days, 0.0)
	_check(actions.ripe_at(stone), "a cactus grows on bare ground unwatered and ripens")
	var spores := "plants:mushrooms_seeds"
	var floor := Vector3i(11, 1, 9)
	who.inventory.add(spores, 3)
	_check(not actions.plant_at(who, spores, floor), "spores are not sown in the open")
	w.set_cell(floor.x, 6, floor.z, Mat.LEAVES)
	_check(actions.plant_at(who, spores, floor) and actions.crop_on(floor) == "plants:sown_mushrooms",
		"spores are sown under the crowns")


## A greenhouse (tools/greenhouse, backlog 2g item 21) set down over beds: crops are sown under
## it in winter and grow there at its `greenhouse` share of their pace, in summer at its
## `greenhouse_warm`; rain wets the open beds but not those under glass; winter still kills the
## crops outside; the bodies walk in (its roof is not solid) and are under a roof there.
func _test_greenhouse() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var rec := Items.get_item("tools:greenhouse")
	var winter: float = rec.get("greenhouse", 0.0)
	var warm: float = rec.get("greenhouse_warm", 1.0)
	_check(winter > 0.0 and winter < 1.0 and warm > 1.0, "a greenhouse grows slower in winter, faster in summer: %.2f %.2f" % [winter, warm])
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	actions.placed = placed
	_check(Placed.size_of("tools:greenhouse") == 4, "a greenhouse takes four by four cells")
	who.item = "tools:stone_hoe"
	var inside := Vector3i(10, 1, 10)
	var outside := Vector3i(14, 1, 10)
	for c: Vector3i in [inside, outside]:
		actions.dig_at(who, c, Vector3i.UP)
	var e := placed.put("tools:greenhouse", Vector3i(9, 2, 9))
	_check(Placed.is_greenhouse(e) and placed.greenhouse_over(inside) == winter and placed.greenhouse_over(inside, false) == warm
		and placed.greenhouse_over(outside) == 0.0, "the bed in its square is under glass, the other not")
	_check(w.blocker_top(10, 2, 10) <= 0.0 and w.blocker_top(9, 2, 10) > 0.0,
		"its inside is walked into, its walls are solid: %.2f %.2f" % [w.blocker_top(10, 2, 10), w.blocker_top(9, 2, 10)])
	# Its doorway takes the two middle cells of its south wall, whole, under a lintel that is not
	# a wall: a body walking north a little off a cell's middle goes in (the user's report,
	# 2026-12-17: the doorway let nobody in).
	_check(w.blocker_top(10, 2, 12) <= 0.0 and w.blocker_top(11, 2, 12) <= 0.0 and w.blocker_top(9, 2, 12) > 0.0
		and w.blocker_top(12, 2, 12) > 0.0, "its doorway is open, the wall beside it solid: %.2f %.2f %.2f"
		% [w.blocker_top(10, 2, 12), w.blocker_top(11, 2, 12), w.blocker_top(9, 2, 12)])
	for x: float in [10.2, 11.8]:
		var body := Body.new()
		body.world = w
		body.on_ground = true
		body.move_input = Vector2(0, -1)
		var at := Vector3(x, 2.0, 14.5) * WorldData.CELL
		for i in 180:
			at = body.step(at, 1.0 / 60.0, false)
		_check(at.z / WorldData.CELL < 11.5, "a body walks in at its doorway from x %.1f: at z %.2f" % [x, at.z / WorldData.CELL])
	# Rain stays off the beds under glass.
	actions.grow_fields(0.0, 0.5)
	_check(w.get_cell(inside.x, inside.y, inside.z) == Mat.BED and w.get_cell(outside.x, outside.y, outside.z) == Mat.BED_WET,
		"rain wets the bed outside, not the one under glass")
	# Winter: sown under glass, not outside.
	who.inventory.add(GRAIN, 4)
	who.item = GRAIN
	clock.season = Clock.WINTER
	_check(not actions.plant_at(who, GRAIN, outside) and who.said[-1].contains("winter"), "nobody sows outside in winter")
	_check(actions.plant_at(who, GRAIN, inside) and actions.crop_on(inside) == WHEAT, "grain is sown under glass in winter")
	actions.wet(inside, clock.now() + 1000.0)
	var days: float = Plants.BY_ID[WHEAT].grow_days
	actions.grow_fields(days * 0.25, 0.0)
	_check(actions.crop_on(inside) == WHEAT and is_equal_approx(actions.growth(inside), 0.25 * winter),
		"wheat under glass lives through the winter, slower: %.3f" % actions.growth(inside))
	# Summer: faster under glass than outside.
	clock.season = 1
	actions.plant_at(who, GRAIN, outside)
	actions.wet(outside, clock.now() + 1000.0)
	var was := actions.growth(inside)
	actions.grow_fields(days * 0.2, 0.0)
	_check(is_equal_approx(actions.growth(outside), 0.2) and is_equal_approx(actions.growth(inside) - was, 0.2 * warm),
		"in summer it grows faster under glass: %.3f vs %.3f" % [actions.growth(inside) - was, actions.growth(outside)])
	clock.season = Clock.WINTER
	actions.grow_fields(0.01, 0.0)
	_check(actions.crop_on(outside) == "" and actions.crop_on(inside) == WHEAT, "winter kills the crop outside only")
	# A body inside is under a roof; taken away, the bed is open again.
	_check(not placed.greenhouse_at(10, 2, 10).is_empty() and placed.greenhouse_at(14, 2, 10).is_empty(),
		"a body in its square is under it")
	placed._remove(e)
	actions.grow_fields(0.01, 0.0)
	_check(actions.crop_on(inside) == "", "taken away, its crops die in winter")


## Four ripe turnip beds side by side grow into a giant turnip at the turnip's chance (here
## made sure), drawn once over the four, kept with the chunk, reaped at once for its own
## gives; three beds, or a chance of 0, never do; a bed of it lost breaks it.
func _test_giants() -> void:
	const TURNIP := "plants:turnip"
	var crop: Dictionary = Plants.BY_ID[TURNIP]
	var was: float = crop.giant_chance
	_check(was > 0.0 and was <= 0.1 and Plants.kind_of(crop.giant) == Plants.KINDS.GIANT
		and not Plants.custom(crop.giant).is_empty(), "the turnip has a rare giant, drawn as a custom frame")
	for chance in [0.0, 1.0]:
		crop.giant_chance = chance
		var setup := _world()
		var w: WorldData = setup[0]
		var clock: Clock = setup[1]
		var actions: WorldActions = setup[2]
		var who: Who = setup[3]
		who.inventory.add("plants:turnip_seeds", 10)
		var square: Array[Vector3i] = [Vector3i(8, 1, 8), Vector3i(9, 1, 8), Vector3i(8, 1, 9), Vector3i(9, 1, 9), Vector3i(12, 1, 8), Vector3i(13, 1, 8), Vector3i(12, 1, 9)]
		for c in square:
			who.item = "tools:stone_hoe"
			actions.dig_at(who, c, Vector3i.UP)
			actions.plant_at(who, "plants:turnip_seeds", c)
			actions.wet(c, clock.now() + 100.0)
		actions.grow_fields(crop.grow_days, 0.0)
		var root: Variant = w.giant_root(square[3])
		if chance == 0.0:
			_check(root == null and actions.ripe_at(square[0]) and actions.giant_on(square[0]) == "",
				"with no chance four ripe beds stay four turnips")
			continue
		_check(root == square[0] and actions.giant_on(square[2]) == crop.giant and w.giant_root(square[5]) == null,
			"four ripe beds grow into a giant turnip, three do not: %s" % [root])
		var cards := PackedFloat32Array()
		var rng := RandomNumberGenerator.new()
		var drawn := Foliage._crop(cards, 8, 1, 8, w.field_at(square[0]), rng, w)
		_check(drawn == int(Plants.custom(crop.giant).across) and int(cards[12]) == Grass.CUSTOM + Plants.custom(crop.giant).first
			and Foliage._crop(cards, 9, 1, 9, w.field_at(square[3]), rng, w) == 0,
			"the giant is drawn once, from its root, its cards side by side (%d)" % drawn)
		var copy := WorldData.new(16, Vector2i(32, 32))
		copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(WorldData.chunk_key(8, 8)))))
		_check(copy.giant_root(square[1]) == square[0], "a giant comes back with its chunk")
		who.item = ""
		actions.dig_at(who, square[3], Vector3i.UP)
		var turnips := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				turnips += WorldActions.count(d) if d[0] == "plants:turnip" else 0
		var empty := true
		for i in 4:
			empty = empty and actions.crop_on(square[i]) == "" and Mat.is_bed(w.get_cell(square[i].x, 1, square[i].z))
		_check(empty and turnips >= Plants.BY_ID[crop.giant].gives["plants:turnip"],
			"a tap reaps the whole giant at once, for its own gives (%d turnips)" % turnips)
		# Grown again and one of its beds' crop lost: the other three are turnips again.
		for i in 4:
			w.set_field(square[i], [TURNIP, 0.0, clock.now() + 100.0])
		actions.grow_fields(crop.grow_days, 0.0)
		w.field_at(square[1])[0] = ""
		_check(w.giant_root(square[0]) == null and actions.giant_on(square[0]) == "", "a giant with a bed lost is no longer one")
	crop.giant_chance = was
## Red and yellow flowers ripe side by side, one watered, cross into orange at their chance (here made sure):
## a sprout on a free bed by them, once a bed a day; with no free bed its seeds fall by them; rain crosses them
## too; unripe ones or a chance of 0 never do; wild flowers give the seeds of the three first colours.
func _test_crossing() -> void:
	const RED := "plants:sown_flowers_red"
	const YELLOW := "plants:sown_flowers"
	const ORANGE := "plants:sown_flowers_orange"
	var pair: Array = Plants.CROSSES.get(RED, {}).get(YELLOW, [])
	_check(pair.size() == 2 and pair[0] == ORANGE and Plants.cross(YELLOW, RED) == pair and pair[1] > 0.0 and pair[1] <= 0.1
		and Plants.cross(RED, RED).is_empty() and Plants.cross("plants:sown_flowers_violet", "plants:sown_flowers_white")[0]
		== "plants:sown_flowers_blue", "red and yellow cross into orange both ways, rarely; violet and white into blue")
	var finds: Dictionary = Plants.BY_ID[Plants.FLOWERS].finds
	_check(finds.has("plants:flowers_seeds") and finds.has("plants:flowers_seeds_white") and finds.has("plants:flowers_seeds_red"),
		"wild flowers give seeds of yellow, white and red flowers")
	var was: float = pair[1]
	for chance in [0.0, 1.0]:
		pair[1] = chance
		var setup := _world()
		var w: WorldData = setup[0]
		var clock: Clock = setup[1]
		var actions: WorldActions = setup[2]
		var who: Who = setup[3]
		var red := Vector3i(9, 1, 9)
		var yellow := Vector3i(10, 1, 9)
		var free := Vector3i(11, 1, 10)
		for c: Vector3i in [red, yellow, free]:
			who.item = "tools:stone_hoe"
			actions.dig_at(who, c, Vector3i.UP)
		w.set_field(red, [RED, 1.0, 0.0])
		w.set_field(yellow, [YELLOW, 1.0, 0.0])
		who.inventory.add("tools:watering_can_full", 1)
		_check(actions.cross(who, red) == "", "flowers not yet in bloom do not cross")
		w.set_field(red, [RED, 10.0, 0.0])
		w.set_field(yellow, [YELLOW, 10.0, 0.0])
		actions.water(who, [red], "tools:watering_can_full")
		if chance == 0.0:
			_check(actions.crop_on(free) == "", "with no chance the flowers never cross")
			continue
		_check(actions.crop_on(free) == ORANGE and not actions.ripe_at(free) and who.said[-1] == Lang.t("[flowers_crossed_sprout]"),
			"red and yellow in bloom, watered, put an orange sprout on the free bed by them: %s" % [w.field_at(free)])
		w.set_field(free, ["", 0.0, 0.0])
		actions.water(who, [red], "tools:watering_can_full")
		_check(actions.crop_on(free) == "", "a bed crosses once a day")
		clock.day += 1
		w.set_field(free, ["plants:sown_flowers_white", 0.0, 0.0])
		actions.water(who, [red], "tools:watering_can_full")
		var seeds := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				seeds += WorldActions.count(d) if d[0] == "plants:flowers_seeds_orange" else 0
		_check(seeds == 1 and who.said[-1] == Lang.t("[flowers_crossed_seed]"), "with no free bed the cross's seeds fall by the pair")
		# The rain waters them too: the next day it puts a sprout on a bed freed again.
		clock.day += 1
		w.set_field(free, ["", 0.0, 0.0])
		w.set_field(red, [RED, 10.0, 0.0])
		w.set_field(yellow, [YELLOW, 10.0, 0.0])
		actions.grow_fields(0.01, 1.0)
		_check(actions.crop_on(free) == ORANGE, "rain on flowers in bloom crosses them too")
	pair[1] = was


## Ripe wheat pecked by birds (ActionsFarm.peck) gives about its share less grain when reaped, the mark keeps in a
## chunk's save, and a bed is pecked only once.
func _test_pecked() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	who.inventory.add(GRAIN, 40)
	var rows := [[], []]
	who.item = "tools:stone_hoe"
	for i in 2:
		for x in range(4, 28):
			var c := Vector3i(x, 1, 4 + i * 8)
			who.position = (Vector3(c) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL
			actions.dig_at(who, c, Vector3i.UP)
			actions.plant_at(who, GRAIN, c)
			actions.wet(c, clock.now() + 100.0)
			rows[i].append(c)
	actions.grow_fields(Plants.BY_ID[WHEAT].grow_days, 0.0)
	_check(actions.peckable(rows[1][0]) and not actions.peckable(Vector3i(2, 1, 4)), "a ripe bed can be pecked, grass not")
	for c: Vector3i in rows[1]:
		actions.peck(c, 0.5)
	var bed: Vector3i = rows[1][0]
	_check(not actions.peckable(bed) and WorldActions.pecked_of(w.field_at(bed)) == 0.5 and actions.ripe_at(bed),
		"a pecked bed keeps its ripe crop and is not pecked again: %s" % [w.field_at(bed)])
	var copy := WorldData.new(16, Vector2i(32, 32))
	var key := WorldData.chunk_key(bed.x, bed.z)
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and WorldActions.pecked_of(copy.field_at(bed)) == 0.5,
		"the chunk keeps the bed pecked")
	var got := [0, 0]
	who.item = ""
	for i in 2:
		w.drops.clear()
		for c: Vector3i in rows[i]:
			who.position = (Vector3(c) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL
			actions.dig_at(who, c, Vector3i.UP)
		for k: Vector2i in w.drops:
			for d: Array in w.drops[k]:
				got[i] += WorldActions.count(d) if d[0] == GRAIN else 0
	_check(got[1] > 0 and got[1] < got[0] * 0.75 and got[1] > got[0] * 0.25,
		"pecked beds give about half the grain: %d against %d" % [got[1], got[0]])


func _test_weeds() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	actions.rules.weeds = true
	var weed: Dictionary = Plants.BY_ID.get(Plants.WEED, {})
	_check(not weed.is_empty() and weed.get("slows", 1.0) < 1.0 and weed.get("sprouts", 0.0) > 0.0,
		"the weeds bundle gives a plant of kind weed that slows crops")
	if weed.is_empty():
		return
	var beds: Array[Vector3i] = []
	who.item = "tools:stone_hoe"
	for x in range(8, 13):
		var c := Vector3i(x, 1, 8)
		actions.dig_at(who, c, Vector3i.UP)
		beds.append(c)
	var bed := beds[2]
	actions.grow_fields(0.0, 0.0)
	_check(WorldActions.weeds_of(w.field_at(bed)) == 0.0, "a bed just tilled has no weeds")
	actions.grow_fields(40.0, 0.0)
	var weedy := 0
	for c in beds:
		weedy += 1 if actions.can_weed(c) else 0
	_check(weedy == beds.size(), "weeds come up by themselves on empty beds: %d of %d" % [weedy, beds.size()])
	_check(WorldActions.weed_pace(w.field_at(bed)) == 1.0, "a sprout of weeds does not slow a crop yet")
	actions.grow_fields(weed.grow_days, 0.0)
	_check(Plants.ripe(Plants.WEED, WorldActions.weeds_of(w.field_at(bed)))
		and is_equal_approx(WorldActions.weed_pace(w.field_at(bed)), weed.slows), "grown weeds slow a crop to their `slows`")
	# Sown under grown weeds, a crop grows at their pace; the weeds stay with the seed.
	who.inventory.add(GRAIN, 5)
	actions.plant_at(who, GRAIN, bed)
	actions.wet(bed, clock.now() + 100.0)
	actions.grow_fields(1.0, 0.0)
	_check(actions.crop_on(bed) == WHEAT and is_equal_approx(w.field_at(bed)[1], weed.slows),
		"wheat under grown weeds grows %.2f days in one: %s" % [weed.slows, w.field_at(bed)])
	var rng := RandomNumberGenerator.new()
	_check(Foliage._weeds(PackedFloat32Array(), bed.x, bed.y, bed.z, w.field_at(bed), rng) == 3,
		"grown weeds are drawn as three cards between the crop's rows")
	# The action button weeds; bare hands pull the grown weeds for what they give, the crop stays.
	who.item = ""
	who.position = (Vector3(bed) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL
	who.facing = Vector2i(0, -1)
	var kind := actions.front_kind(who)
	# What work each tool has there, asked of a cell however far (the tap that walks to it, FarTap).
	var dry := beds[3]
	w.field_at(dry)[2] = 0.0
	w.set_cell(dry.x, dry.y, dry.z, Mat.BED)
	for spec: Array in [["", bed, "weed"], ["tools:stone_hoe", bed, "weed"], ["tools:watering_can_full", bed, ""], ["tools:watering_can_full", dry, "water"],
			["tools:watering_can", dry, ""], ["tools:wooden_shovel", bed, ""], ["tools:stone_hoe", bed + Vector3i(0, 0, 6), "till"], ["", bed + Vector3i(0, 0, 6), ""]]:
		_check(actions.farm_kind(Tools.of(spec[0]), spec[1]) == spec[2], "the work of %s at %s is «%s», found «%s»" % [
			spec[0] if spec[0] != "" else "bare hands", spec[1], spec[2], actions.farm_kind(Tools.of(spec[0]), spec[1])])
	w.drops.clear()
	var done := actions.dig_at(who, bed, Vector3i.UP)
	var got := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			got += WorldActions.count(d) if d[0] == "plants:weeds" else 0
	_check(done.has("swing") and not actions.can_weed(bed) and actions.crop_on(bed) == WHEAT and got >= 1,
		"hands weed a bed: %d weeds on it, the wheat stays (button: %s)" % [got, kind])
	# A hoe weeds too; young weeds give nothing.
	var young := beds[0]
	var f: Array = w.field_at(young)
	f[8] = WorldActions.WEED_START
	who.item = "tools:stone_hoe"
	w.drops.clear()
	_check(actions.dig_at(who, young, Vector3i.UP).has("swing") and not actions.can_weed(young) and w.drops.is_empty(),
		"a hoe weeds a bed; young weeds give nothing")
	# Reaping leaves the weeds; the chunk keeps them; winter takes them.
	actions.grow_fields(40.0, 0.0)
	actions.wet(bed, clock.now() + 100.0)
	actions.grow_fields(Plants.BY_ID[WHEAT].grow_days * 3.0, 0.0)
	_check(actions.ripe_at(bed) and actions.can_weed(bed), "the wheat ripens among new weeds")
	who.item = ""
	_check(actions.front_kind(who) == "reap" and actions.farm_kind(Tools.of(""), bed) == "reap", "the action button reaps a ripe crop among weeds first")
	actions.dig_at(who, bed, Vector3i.UP)
	_check(actions.crop_on(bed) == "" and actions.can_weed(bed), "hands reap a ripe crop first and leave the weeds on the bed")
	var copy := WorldData.new(16, Vector2i(32, 32))
	var key := WorldData.chunk_key(bed.x, bed.z)
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key))))
		and WorldActions.weeds_of(copy.field_at(bed)) == WorldActions.weeds_of(w.field_at(bed)), "the chunk keeps the weeds")
	clock.season = Clock.WINTER
	actions.grow_fields(0.1, 0.0)
	_check(not actions.can_weed(bed) and Mat.is_bed(w.get_cell(bed.x, bed.y, bed.z)), "winter takes the weeds, the bed stays")


## Beds water themselves (ActionsFarm.auto_water): one within DITCH_REACH cells of fresh water at
## most DITCH_BELOW levels under it is wet and grows, one further off stays dry; the sea's water
## (a ditch dug from the sea) waters nothing; a drip barrel wets the beds with a crop within
## its `drips`, spending its `drip_water` on each, and none once it is dry; a bed looked at in
## vain waits AUTO_RECHECK before it is looked at again.
func _test_auto_water() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	actions.placed = placed
	var by := Vector3i(10, 1, 10)
	var far := Vector3i(10, 1, 20)
	var dripped := Vector3i(20, 1, 10)
	var past := Vector3i(23, 1, 10)
	var empty_bed := Vector3i(19, 1, 10)
	who.inventory.add(GRAIN, 8)
	for c: Vector3i in [by, far, dripped, past, empty_bed]:
		who.position = (Vector3(c) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL
		who.item = "tools:stone_hoe"
		actions.dig_at(who, c, Vector3i.UP)
		who.item = GRAIN
		if c != empty_bed:
			actions.plant_at(who, GRAIN, c)
	_check([by, far, dripped, past].all(func(c: Vector3i) -> bool: return actions.crop_on(c) == WHEAT), "four beds sown")
	# A ditch a level under the beds, DITCH_REACH east of the first.
	w.set_cell(by.x + WorldActions.DITCH_REACH, 1, by.z, Mat.AIR)
	w.set_cell(by.x + WorldActions.DITCH_REACH, 0, by.z, Mat.WATER)
	var rec := Items.get_item("tools:drip_barrel")
	var reach: int = rec.get("drips", 0)
	var cost: float = rec.get("drip_water", 0.0)
	_check(reach == 2 and cost > 0.0 and rec.rain_water >= cost * 24.0,
		"a drip barrel reaches two cells each way and holds a day for the 24 beds round it")
	var barrel := placed.put("tools:drip_barrel", Vector3i(18, 2, 10))
	_check(Placed.is_drip(barrel) and Placed.is_catcher(barrel), "a drip barrel is a rain catcher that drips")
	barrel.water = cost * 1.5
	actions.grow_fields(0.0, 0.0)
	clock.day += 1
	var step := 0.05
	actions.grow_fields(step, 0.0)
	_check(actions.wet_at(by) and w.get_cell(by.x, by.y, by.z) == Mat.BED_WET and actions.growth(by) > 0.0,
		"a bed by a ditch is wet and grows: %.3f" % actions.growth(by))
	_check(not actions.wet_at(far) and actions.growth(far) == 0.0, "a bed far from the ditch stays dry")
	_check(actions.wet_at(dripped) and not actions.wet_at(past) and not actions.wet_at(empty_bed),
		"the drip barrel waters the sown bed in its reach, not one past it nor an empty one")
	_check(is_equal_approx(barrel.water, cost * 0.5), "it spends its drip_water on the bed: %.1f" % barrel.water)
	# The watering lasts two days (WET_DAYS), then the barrel too dry for another bed, the ditch still there.
	clock.day += 3
	actions.grow_fields(step, 0.0)
	_check(actions.wet_at(by) and not actions.wet_at(dripped) and is_equal_approx(barrel.water, cost * 0.5),
		"a barrel with less than drip_water waters nothing")
	# Filled again, it waters the bed once AUTO_RECHECK has passed since it looked in vain.
	barrel.water = cost
	clock.time_of_day = fposmod(clock.time_of_day + WorldActions.AUTO_RECHECK * 0.5, 1.0)
	actions.grow_fields(0.0, 0.0)
	_check(not actions.wet_at(dripped), "a bed looked at in vain waits before it is looked at again")
	clock.day += 1
	actions.grow_fields(0.0, 0.0)
	_check(actions.wet_at(dripped) and barrel.water == 0.0, "then the filled barrel waters it")
	# Water at the sea's level that is no river's (a ditch dug from the sea) is salty.
	var salt := Vector3i(26, w.sea_level, 26)
	for y in range(2, w.sea_level + 1):
		for c: Vector3i in [Vector3i(26, y, 26), Vector3i(26, y, 28)]:
			w.set_cell(c.x, c.y, c.z, Mat.DIRT if y < w.sea_level else Mat.GRASS)
	w.set_cell(26, w.sea_level, 27, Mat.WATER)
	w.set_water_kind(26, w.sea_level, 27, WorldData.SEA_WATER)
	_check(not actions.by_ditch(salt), "the sea's water waters no bed")
	# A ditch of an old save: its water has no kind, and is asked by what it joins.
	w.set_cell(26, w.sea_level, 27, Mat.WATER)
	w.set_cell(25, w.sea_level, 27, Mat.WATER)
	w.set_water_kind(25, w.sea_level, 27, WorldData.SEA_WATER)
	_check(not actions.by_ditch(salt), "nor does an old ditch dug from the sea")
	w.set_cell(25, w.sea_level, 27, Mat.WATER)
	w.set_natural(25, w.sea_level, 27, true)
	w.set_water_kind(25, w.sea_level, 27, WorldData.RIVER_WATER)
	_check(actions.by_ditch(salt), "a ditch dug at the sea's level from a river waters it")
	w.set_cell(25, w.sea_level, 27, Mat.AIR)
	w.set_cell(26, w.sea_level, 27, Mat.AIR)
	w.set_cell(26, w.sea_level - 1, 27, Mat.WATER)
	_check(actions.by_ditch(salt), "fresh water a level lower does")


## A bed reaped with the setting on (ActionsFarm.resow, backlog 2и item 4) is sown again at once:
## with a seed of the bag first, else one of its own harvest taken off it; the fertiliser stays;
## a giant's four beds all; off, the bed stays empty; not in winter outside a greenhouse.
func _test_resow() -> void:
	const TURNIP := "plants:turnip"
	const SEEDS := "plants:turnip_seeds"
	var crop: Dictionary = Plants.BY_ID[TURNIP]
	var was: float = crop.giant_chance
	crop.giant_chance = 0.0
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	who.resow = true
	var beds: Array[Vector3i] = [Vector3i(9, 1, 8), Vector3i(10, 1, 8), Vector3i(11, 1, 8)]
	who.inventory.add(SEEDS, 4)
	who.item = "tools:stone_hoe"
	for c in beds:
		actions.dig_at(who, c, Vector3i.UP)
		actions.plant_at(who, SEEDS, c)
		actions.wet(c, clock.now() + 100.0)
	actions.grow_fields(crop.grow_days, 0.0)
	_check(actions.ripe_at(beds[0]) and who.inventory.count(SEEDS) == 1, "three turnips ripe, one seed left in the bag")
	who.item = ""
	actions.dig_at(who, beds[0], Vector3i.UP)
	_check(actions.crop_on(beds[0]) == TURNIP and actions.growth(beds[0]) == 0.0 and who.inventory.count(SEEDS) == 0,
		"a bed reaped by hand is sown again with the bag's seed")
	var lying := func() -> int:
		var n := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				n += WorldActions.count(d) if d[0] == SEEDS else 0
		return n
	var before: int = lying.call()
	actions.dig_at(who, beds[1], Vector3i.UP)
	_check(actions.crop_on(beds[1]) == TURNIP and lying.call() == before + int(crop.gives[SEEDS]) - 1,
		"with no seed in the bag one of the harvest's is sown, the rest lie on the bed")
	who.resow = false
	actions.dig_at(who, beds[2], Vector3i.UP)
	_check(actions.crop_on(beds[2]) == "" and Mat.is_bed(w.get_cell(11, 1, 8)), "with the setting off the bed stays empty")
	who.resow = true
	# Peas feed the bed: sown again it stays fed.
	var peas_bed := Vector3i(13, 1, 8)
	who.item = "tools:stone_hoe"
	actions.dig_at(who, peas_bed, Vector3i.UP)
	who.inventory.add("plants:peas", 1)
	actions.plant_at(who, "plants:peas", peas_bed)
	actions.wet(peas_bed, clock.now() + 100.0)
	actions.grow_fields(Plants.BY_ID["plants:peas"].grow_days, 0.0)
	who.item = ""
	actions.dig_at(who, peas_bed, Vector3i.UP)
	_check(actions.crop_on(peas_bed) == "plants:peas" and actions.fed_at(peas_bed),
		"peas sown again from their own harvest keep the bed fertilised")
	# Winter: reaped under the open sky the bed stays empty.
	actions.wet(beds[0], clock.now() + 100.0)
	actions.grow_fields(crop.grow_days, 0.0)
	clock.season = 3
	who.inventory.add(SEEDS, 2)
	actions.dig_at(who, beds[0], Vector3i.UP)
	_check(actions.crop_on(beds[0]) == "" and who.inventory.count(SEEDS) == 2, "no resowing in winter outside a greenhouse")
	clock.season = 1
	crop.giant_chance = 1.0
	var square: Array[Vector3i] = [Vector3i(8, 1, 12), Vector3i(9, 1, 12), Vector3i(8, 1, 13), Vector3i(9, 1, 13)]
	who.inventory.add(SEEDS, 10)
	for c in square:
		who.item = "tools:stone_hoe"
		actions.dig_at(who, c, Vector3i.UP)
		actions.plant_at(who, SEEDS, c)
		actions.wet(c, clock.now() + 100.0)
	actions.grow_fields(crop.grow_days, 0.0)
	var seeds: int = who.inventory.count(SEEDS)
	who.item = ""
	_check(w.giant_root(square[3]) != null, "four ripe beds grow into a giant")
	actions.dig_at(who, square[3], Vector3i.UP)
	var all := true
	for c in square:
		all = all and actions.crop_on(c) == TURNIP
	_check(all and who.inventory.count(SEEDS) == seeds - 4, "a giant reaped sows all four of its beds again")
	crop.giant_chance = was


## In the last Clock.FROST_WARN_DAYS of autumn every player is told by day, once a day, to bring
## the harvest in (ActionsFarm.warn_frost); not earlier, not at night, not in winter (2и item 5).
func _test_frost_warning() -> void:
	var setup := _world()
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var who: Who = setup[3]
	clock.real_season = false
	clock.season = Clock.AUTUMN
	clock.season_clock = 0.0
	clock.time_of_day = 0.5
	var told := func() -> int: return who.said.count("[frost_soon_reap]") + who.said.count(Lang.t("[frost_soon_reap]"))
	actions.warn_frost([who])
	_check(not clock.frost_soon() and told.call() == 0, "early in autumn nobody is warned")
	clock.season_clock = clock.season_days - 1.5
	actions.warn_frost([who])
	actions.warn_frost([who])
	_check(clock.frost_soon() and told.call() == 1, "two days before winter the player is told once")
	clock.day += 1
	clock.time_of_day = 0.0
	actions.warn_frost([who])
	_check(told.call() == 1, "not at night")
	clock.time_of_day = 0.5
	actions.warn_frost([who])
	_check(told.call() == 2, "and again on the next day")
	clock.season = Clock.WINTER
	clock.day += 1
	actions.warn_frost([who])
	_check(not clock.frost_soon() and told.call() == 2, "not in winter")


## BedMarks (queue 2и item 7): a drop over a growing crop on a dry bed or a dry wild sowing, a sparkle
## over a ripe one, nothing over a wet one, an empty bed or a sapling; the beds near the player only,
## the nearest first; a wild crop watered sends its record to the clients again (looks_changed).
func _test_bed_marks() -> void:
	var setup := _world()
	var w: WorldData = setup[0]
	var clock: Clock = setup[1]
	var actions: WorldActions = setup[2]
	var now := clock.now()
	var days: float = Plants.BY_ID[WHEAT].grow_days
	_check(BedMarks.want([WHEAT, 0.0, 0.0], now, Mat.BED) == 0, "a growing crop on a dry bed wants a drop")
	_check(BedMarks.want([WHEAT, 0.0, now + 1.0], now, Mat.BED_WET) == -1, "a wet bed wants nothing")
	_check(BedMarks.want([WHEAT, days, 0.0], now, Mat.BED) == 1, "a ripe crop wants a sparkle, dry or not")
	_check(BedMarks.want(["", 0.0, 0.0], now, Mat.BED) == -1, "an empty bed wants nothing")
	_check(BedMarks.want([WHEAT, 0.0, 0.0], now, Mat.GRASS) == 0, "a dry wild sowing wants a drop")
	_check(BedMarks.want([WHEAT, 0.0, now + 1.0], now, Mat.GRASS) == -1, "a wet wild sowing wants nothing")
	_check(BedMarks.want([WHEAT, days, 0.0, "", 0, 1.0, 2], now, Mat.BED) == -1, "a giant is marked on its root's bed only")
	for x in [9, 10, 11, 25]:
		w.set_cell(x, 1, 10, Mat.BED)
		w.set_field(Vector3i(x, 1, 10), [WHEAT, days if x == 11 else 0.0, 0.0])
	var marks := BedMarks.new(null)
	marks.look(w, Vector3(10.5, 2.0, 10.5) * WorldData.CELL, now)
	_check(marks.marks.size() == 3, "the beds near the player are marked, a far one not: %d" % marks.marks.size())
	_check(marks.marks.size() == 3 and marks.marks[0][1] == 0 and marks.marks[2][1] in [0, 1]
		and (marks.marks[1][1] == 1 or marks.marks[2][1] == 1), "a drop on the dry, a sparkle on the ripe, the nearest first")
	var c := Vector3i(5, 1, 5)
	w.set_field(c, [WHEAT, 0.0, 0.0])
	var sent := []
	actions.looks_changed.connect(func(key: Vector2i) -> void: sent.append(key))
	actions.wet(c, now + 1.0)
	_check(sent == [WorldData.chunk_key(c.x, c.z)], "a wild crop watered sends its record again: %s" % [sent])
