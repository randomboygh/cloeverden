extends "res://tests/unit/test_case.gd"
## The hands and water: holding water, drinking, digging under it, the sea's water, bushes by water, the rain
## catcher and the well; frozen water, melted and eaten snow; water poured into a drip barrel; fireflies caught into a jar; gold washed out of a river with a pan.

const Eaves := preload("res://src/shared/world/eaves.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const RemoteGen := preload("res://src/client/net/remote_gen.gd")


func run() -> void:
	_test_water_holds()
	_test_dug_water_kind()
	_test_ditch_like_its_water()
	_test_drinking()
	_test_under_the_water()
	_test_water_meant()
	_test_sea_water()
	_test_frozen_water()
	_test_bush_by_water()
	_test_rain_catcher()
	_test_under_the_eaves()
	_test_well()
	_test_drip_barrel_pour()
	_test_fireflies()
	_test_gold_pan()


## Water a pit or trench is flooded with takes the kind of the water it joins: the sea's is
## salty, a lake's or a river's fresh, a pond poured alone fresh.
func _test_dug_water_kind() -> void:
	var w := WorldData.new(40, Vector2i(48, 24))
	for z in 24:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_cell(x, 2, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	# A natural water cell: the generator's bits set after set_cell cleared them.
	for spec: Array in [[4, 5, WorldData.WILD | WorldData.SEA_WATER], [30, 5, WorldData.WILD | WorldData.RIVER_WATER]]:
		var x: int = spec[0]
		w.set_cell(x, 2, 5, Mat.WATER)
		var ch = w.chunk_at(x, 5)
		ch.natural[(2 << WorldData.LAYER_SHIFT) | ((5 & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] = spec[2]
	for x in [5, 6, 31, 32]:
		w.set_cell(x, 2, 5, Mat.WATER)
	w.set_cell(15, 2, 15, Mat.WATER)
	var at := func(x: int, z: int) -> Vector3:
		return Vector3(x + 0.5, 3.0, z + 0.5) * WorldData.CELL
	_check(not actions.fresh_water(at.call(6, 5)), "a ditch dug from the sea is salty")
	_check(actions.fresh_water(at.call(32, 5)), "a ditch dug from a river or a lake is fresh")
	_check(actions.fresh_water(at.call(15, 15)), "a pond poured alone is fresh")


## A ditch dug from a river, a swamp or the sea is of its water (WorldData.water_kind), a cell dug on from it too, its bed
## that of where it came from; no lily and no plant of the banks stands there at once, they come in spring; the client's
## copy (RemoteGen.take_cell) hears the kind.
func _test_ditch_like_its_water() -> void:
	var sand := Mat.IDS.find("resources:sand")
	for kind: int in [WorldData.RIVER_WATER, WorldData.SWAMP, WorldData.SEA_WATER, 0]:
		var w := WorldData.new(40, Vector2i(48, 24))
		var meadow := Biomes.IDS.find("biomes:meadow")
		for z in 24:
			for x in 48:
				var wet := x < 4
				w.set_cell(x, 0, z, Mat.STONE)
				w.set_cell(x, 1, z, sand if wet else Mat.DIRT)
				w.set_cell(x, 2, z, Mat.WATER if wet else Mat.GRASS)
				for y in 3:
					w.set_natural(x, y, z, true)
				if wet:
					w.set_water_kind(x, 2, z, kind)
				w.chunk_at(x, z).biome[WorldData.col_of(x, z)] = meadow
		w.refresh_shapes()
		var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
		var told := {}
		actions.grass_changed.connect(func(c: Vector3i) -> void: told[c] = true)
		var before := _by_water(w)
		# Cell after cell, as it is dug by hand.
		for x in range(4, 40):
			w.set_cell(x, 2, 12, Mat.AIR)
			actions._flood([Vector3i(x, 2, 12)] as Array[Vector3i])
		var same := true
		for x in range(4, 40):
			same = same and w.get_cell(x, 2, 12) == Mat.WATER and w.water_kind(x, 2, 12) == kind \
				and w.get_cell(x, 1, 12) == sand and not w.is_natural(x, 2, 12) \
				and Grass.plants_on(w, x, 2, 12).is_empty()
		_check(same, "a ditch is as the water it is dug from: its kind (%d), its bed, no lilies" % kind)
		var after := _by_water(w)
		_check(after.keys().all(func(c: Vector3i) -> bool: return before.has(c)), "nothing new grows by it at once (kind %d)" % kind)
		w.turf.clear()
		_check(_by_water(w).size() > after.size() and not told.is_empty(), "it does once spring clears the marks (kind %d)" % kind)
		var copy := WorldData.new(40, Vector2i(48, 24))
		RemoteGen.take_cell(copy, Vector3i(9, 2, 12), Mat.WATER | w.water_kind(9, 2, 12) << Protocol.KIND_SHIFT)
		_check(copy.get_cell(9, 2, 12) == Mat.WATER and copy.water_kind(9, 2, 12) == kind, "the client hears whose water it is (%d)" % kind)


## The ground cells of level 2 in `w` with a plant that grows by the water.
func _by_water(w: WorldData) -> Dictionary:
	var out := {}
	for z in range(1, 23):
		for x in range(5, 47):
			if w.get_cell(x, 2, z) == Mat.GRASS and Grass.plants_on(w, x, 2, z).any(
					func(id: String) -> bool: return int(Plants.BY_ID.get(id, {}).get("near_water", 0)) > 0):
				out[Vector3i(x, 2, z)] = true
	return out


## Stairs (a thing of one cell with `steps`) are set down in the cell in front, turned
## to rise away from the one who set them, solid by their steps; the next goes over air
## a level higher, and taking one up frees its cell; a chest set down looking east faces
## west and takes its turned cells.
# A pit or a trench dug to water fills to that water's level at once (decision 214, the
# user's pick «А» 2026-12-18): the shore and the ground under water are dug, a trench
# carries the water on, ground above the level stays dry, and a hollow bigger than
# FLOOD_MOST (a cave under the lake) is not dug, the player told why.
func _test_water_holds() -> void:
	var w := WorldData.new(40, Vector2i(48, 24))
	for z in 24:
		for x in 48:
			var pond := x >= 4 and x <= 7 and z >= 4 and z <= 7
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_cell(x, 2, z, Mat.WATER if pond else Mat.DIRT)
			if not pond:
				w.set_cell(x, 3, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(9.5, 4.0, 5.5) * WorldData.CELL
	who.item = "tools:wooden_shovel"
	_check(not actions.water_holds(Vector3i(8, 2, 5)) and actions.flood_cells(Vector3i(8, 2, 5)) == [Vector3i(8, 2, 5)],
		"the shore cell at the water's level would fill alone")
	_check(actions.flood_cells(Vector3i(9, 2, 5)).is_empty() and actions.flood_cells(Vector3i(8, 3, 5)).is_empty(),
		"a cell two away from the water or above its level touches none")
	_check(not actions.dig_at(who, Vector3i(8, 2, 5), Vector3i(1, 0, 0)).is_empty() and w.get_cell(8, 2, 5) == Mat.WATER,
		"the shore is dug, and the water fills it at once")
	_check(not actions.dig(who, [Vector3i(9, 2, 5)] as Array[Vector3i], 0.5).is_empty() and w.get_cell(9, 2, 5) == Mat.WATER,
		"a trench carries the water on")
	_check(not actions.dig(who, [Vector3i(9, 1, 5)] as Array[Vector3i], 0.5).is_empty() and w.get_cell(9, 1, 5) == Mat.WATER,
		"the ground under the water is dug, and the water sinks into it")
	_check(not actions.dig(who, [Vector3i(10, 3, 5)] as Array[Vector3i], 0.5).is_empty() and w.get_cell(10, 3, 5) == Mat.AIR,
		"the bank above the water's level stays dry")
	# A dry pit beside the trench fills with it once the wall between them is dug.
	for c: Vector3i in [Vector3i(11, 2, 5), Vector3i(11, 1, 5), Vector3i(11, 2, 6)]:
		w.set_cell(c.x, c.y, c.z, Mat.AIR)
	_check(not actions.dig(who, [Vector3i(10, 2, 5)] as Array[Vector3i], 0.5).is_empty()
		and w.get_cell(10, 2, 5) == Mat.WATER and w.get_cell(11, 1, 5) == Mat.WATER and w.get_cell(11, 2, 6) == Mat.WATER,
		"a dry pit joined to the water fills with it, down to its bottom")
	# A cave under the lake far bigger than FLOOD_MOST: its roof is not dug.
	for z in range(4, 24):
		for x in range(14, 48):
			w.set_cell(x, 1, z, Mat.AIR)
	w.set_cell(13, 1, 5, Mat.AIR)
	who.position = Vector3(12.5, 4.0, 5.5) * WorldData.CELL
	who.said.clear()
	_check(actions.water_holds(Vector3i(12, 1, 5)) and actions.dig_at(who, Vector3i(12, 1, 5), Vector3i(1, 0, 0)).is_empty()
		and w.get_cell(12, 1, 5) == Mat.DIRT and who.said.has(Lang.t("[water_would_flood_too_far]")),
		"a wall between the water and a hollow bigger than FLOOD_MOST is not dug, and the player is told why")
	_check(actions.dig(who, [Vector3i(12, 1, 5)] as Array[Vector3i], 0.5).is_empty() and w.get_cell(12, 1, 5) == Mat.DIRT,
		"dig itself (as flattening calls it) leaves it")


## An empty hand drinks at the water in front, an empty waterskin is filled there, a
## full one is not drunk by a body that is not thirsty.
func _test_drinking() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if z <= 11 else Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.vitals.water = 30.0
	var done := actions.act_in_front(who, 40)
	_check(who.vitals.water == 30.0 + WorldActions.DRINK and done.get("stuff", -1) == Mat.WATER, "an empty hand drinks at the water in front")
	who.vitals.water = Vitals.MAX
	actions.act_in_front(who, 40)
	_check(who.vitals.water == Vitals.MAX, "a body that is not thirsty does not drink")
	who.give("tools:waterskin", 1)
	who.hands = ["tools:waterskin", ""]
	actions.act_in_front(who, 40)
	_check(who.inventory.count("tools:waterskin_full") == 1 and who.inventory.count("tools:waterskin") == 0, "an empty waterskin is filled")
	who.hands = ["", ""]
	who.vitals.water = 30.0
	_check(not actions.dig_at(who, Vector3i(10, 1, 11), Vector3i.UP).is_empty() and who.vitals.water > 30.0, "a tap on the water drinks too")
	# Backlog 2н.2: any tool in the hand drinks too; a bow (shoots) and the sea do not.
	who.give("tools:stone_axe", 1)
	who.hands = ["tools:stone_axe", ""]
	who.vitals.water = 30.0
	_check(actions.front_kind(who) == "drink", "an axe in hand: the button is a drink")
	actions.act_in_front(who, 40)
	_check(who.vitals.water == 30.0 + WorldActions.DRINK, "an axe in hand drinks at the water in front")
	who.vitals.water = Vitals.MAX
	_check(actions.front_kind(who) != "drink", "an axe in hand and no thirst: no drink")


## Under a lake the hands dig, thirsty or not: every cell below it counted as water, so a tap over the head in a tunnel
## drank and never dug up (the user's report 2026-12-23), and so did the action button. A dry tunnel, its last layer under
## the bed, one flooded to its ceiling, one beside the lake; the lake is drunk from the bank as before, by a tap on its bed,
## and a pool in the tunnel's floor is, whatever water lies over it.
func _test_under_the_water() -> void:
	# A lake two deep, one by its bank; the land south of it a hill from x 16 on.
	var lake := func() -> WorldData:
		var w := WorldData.new(40, Vector2i(24, 32))
		for z in 32:
			for x in 24:
				w.set_cell(x, 0, z, Mat.STONE)
				for y in range(1, 13 if z >= 16 and x >= 16 else 10):
					w.set_cell(x, y, z, Mat.WATER if z < 16 and (y == 9 or y == 8 and z < 14) else Mat.DIRT)
		return w
	# Opens (or fills with `what`) a tunnel two cells high along z from `z0` to `z1` in column `x`, its floor under level `feet`.
	var tunnel := func(w: WorldData, x: int, feet: int, z0: int, z1: int, what: int) -> void:
		for z in range(z0, z1 + 1):
			w.set_cell(x, feet, z, what)
			w.set_cell(x, feet + 1, z, what)
	var rules := {"season": 1, "day": 0}
	var stand := func(w: WorldData, at: Vector3, held: String) -> Survivor:
		var one := Survivor.new()
		one.world = w
		one.at = at * WorldData.CELL
		one.vitals.water = 30.0
		if held != "":
			one.give(held, 1)
		one.hands = [held, ""]
		return one
	for held: String in ["tools:wooden_shovel", ""]:
		var by := "a shovel" if held != "" else "bare hands"
		# Three cells of ground under the bed.
		var w: WorldData = lake.call()
		tunnel.call(w, 10, 3, 9, 11, Mat.AIR)
		var actions := WorldActions.new(w, rules, Rules.new())
		var who: Survivor = stand.call(w, Vector3(10.5, 3.0, 9.5), held)
		_check(actions.front_kind(who) != "drink", "%s in a tunnel under a lake: the button does not drink through its roof, thirsty: %s" % [by, actions.front_kind(who)])
		for spec: Array in [[Vector3i(10, 4, 8), Vector3i.UP], [Vector3i(9, 4, 9), Vector3i.RIGHT], [Vector3i(10, 5, 9), Vector3i.DOWN]]:
			actions.dig_at(who, spec[0], spec[1])
			_check(w.get_cell(spec[0].x, spec[0].y, spec[0].z) == Mat.AIR and who.vitals.water == 30.0,
				"%s in a tunnel under a lake: a tap on %s digs it" % [by, spec[0]])
		# One cell under the bed: the lake is right over what is tapped, and pours in.
		w = lake.call()
		tunnel.call(w, 10, 5, 9, 11, Mat.AIR)
		actions = WorldActions.new(w, rules, Rules.new())
		who = stand.call(w, Vector3(10.5, 5.0, 9.5), held)
		actions.dig_at(who, Vector3i(10, 7, 9), Vector3i.UP)
		_check(w.get_cell(10, 7, 9) == Mat.WATER and w.get_cell(10, 5, 10) == Mat.WATER and who.vitals.water == 30.0,
			"%s: the bed over the head is dug, and the tunnel floods" % by)
		# Flooded to its ceiling: the water of the passage lies before every face.
		w = lake.call()
		tunnel.call(w, 10, 3, 9, 11, Mat.WATER)
		actions = WorldActions.new(w, rules, Rules.new())
		who = stand.call(w, Vector3(10.5, 3.0, 9.5), held)
		actions.dig_at(who, Vector3i(10, 4, 8), Vector3i(0, 0, 1))
		_check(w.get_cell(10, 4, 8) != Mat.DIRT and who.vitals.water == 30.0, "%s in a passage flooded to its ceiling: a tap digs" % by)
		w.water_frozen = true
		_check(not actions.ice_tapped(who, Vector3i(9, 4, 9), Vector3i.RIGHT), "%s there under a frozen lake: no word of ice" % by)
		# In a shaft open to the lake its water is met again, but not off a ceiling.
		w.water_frozen = false
		tunnel.call(w, 10, 4, 9, 9, Mat.WATER)
		for y in range(5, 8):
			w.set_cell(10, y, 9, Mat.WATER)
		_check(actions.water_tapped(who, Vector3i(9, 4, 9), Vector3i.RIGHT).is_finite()
			and not actions.water_tapped(who, Vector3i(10, 5, 10), Vector3i.DOWN).is_finite(), "%s in a shaft open to the lake: its wall drinks, a ceiling does not" % by)
	# Beside the lake, in the hill: rock between, the water no lower than the head.
	var w: WorldData = lake.call()
	tunnel.call(w, 18, 8, 17, 19, Mat.AIR)
	var actions := WorldActions.new(w, rules, Rules.new())
	var who: Survivor = stand.call(w, Vector3(18.5, 8.0, 17.5), "tools:wooden_shovel")
	_check(actions.front_kind(who) == "dig", "in a tunnel beside the lake the button digs, thirsty: %s" % actions.front_kind(who))
	# On the bank: the bed tapped through the water drinks, a plank over the water is worked.
	who = stand.call(w, Vector3(10.5, 10.0, 16.5), "tools:stone_axe")
	_check(actions.front_kind(who) == "drink", "on the bank the button drinks")
	var planks := Mat.index("materials:planks")
	w.set_cell(11, 10, 15, planks)
	actions.dig_at(who, Vector3i(11, 10, 15), Vector3i.UP)
	_check(w.get_cell(11, 10, 15) == Mat.AIR and who.vitals.water == 30.0, "a tap on a plank over the water takes the plank")
	actions.dig_at(who, Vector3i(10, 8, 15), Vector3i.UP)
	_check(who.vitals.water > 30.0 and w.get_cell(10, 8, 15) == Mat.DIRT, "a tap on the water drinks, a tool in hand")
	# A pool in the floor of a tunnel under the lake.
	w = lake.call()
	tunnel.call(w, 10, 3, 7, 11, Mat.AIR)
	w.set_cell(10, 2, 8, Mat.WATER)
	actions = WorldActions.new(w, rules, Rules.new())
	who = stand.call(w, Vector3(10.5, 3.0, 9.5), "")
	_check(w.open_water(10, 8, 3) == 2 and actions.front_kind(who) == "drink", "the button drinks from the pool, not told of the lake over it")
	actions.dig_at(who, Vector3i(10, 1, 8), Vector3i.UP)
	_check(who.vitals.water > 30.0, "so does a tap")


## A finger on the water means the water, wherever in a lake it is (decision 293): asked for from afar with an empty hand, a
## vessel that takes some and, thirsty, with any tool that does not work at the water its own way; else the bed is meant.
## The hands reach its surface within three cells, off a bank too, and a request for one farther is turned down and told.
func _test_water_meant() -> void:
	# Level land four cells over a bed, a lake two deep from z 12 north; a high bank over its east half.
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			var high := x >= 24 and z > 11
			for y in range(0, 9 if high else 5):
				w.set_cell(x, y, z, Mat.STONE if y == 0 else Mat.WATER if z <= 11 and (y == 3 or y == 4) else Mat.AIR if z <= 11 and y > 4 else Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 5.0, 12.5) * WorldData.CELL
	var far := Vector3i(12, 3, 2)
	var meant := func(held: String, water: float) -> bool:
		who.inventory.slots.fill(null)
		if held != "":
			who.give(held, 1)
		who.hands = [held, ""]
		who.vitals.water = water
		return actions.water_meant(who, far) == Vector3i(12, 4, 2)
	for spec: Array in [["", 30.0, true], ["", Vitals.MAX, true], ["tools:waterskin", Vitals.MAX, true], ["tools:wooden_shovel", 30.0, true],
			["tools:wooden_shovel", Vitals.MAX, false], ["tools:stone_axe", Vitals.MAX, false], ["tools:fishing_rod", 30.0, false],
			["tools:wooden_bow", 30.0, false], ["tools:ice_pick", 30.0, false]]:
		_check(Items.BY_ID.has(spec[0]) or spec[0] == "", "%s is in the game" % spec[0])
		_check(meant.call(spec[0], spec[1]) == spec[2], "a tap on a lake with %s, water %d: %s" % [spec[0] if spec[0] != "" else "an empty hand", spec[1],
			"is for the water" if spec[2] else "is not for the water"])
	w.water_frozen = true
	_check(not meant.call("", 30.0) and not meant.call("tools:waterskin", 30.0), "ice is not water to walk to")
	w.water_frozen = false
	_check(actions.reaches_water(who.at, 5, Vector3i(10, 4, 10)) and not actions.reaches_water(who.at, 5, Vector3i(10, 4, 8)), "the surface is reached two cells off, not four")
	var bank := Vector3(30.5, 9.0, 12.5) * WorldData.CELL
	_check(actions.reaches_water(bank, 9, Vector3i(30, 4, 11)) and not actions.reaches_water(bank, 9, Vector3i(30, 4, 8)), "off a high bank too, straight down")
	# What the tap asks of the server at a water cell: a drink, a word for one too far, nothing with a tool and no thirst.
	meant.call("", 30.0)
	_check(actions.dig_at(who, Vector3i(10, 4, 10), Vector3i.UP).has("swing") and who.vitals.water > 30.0, "a tap on the water itself drinks")
	who.said.clear()
	_check(actions.dig_at(who, far, Vector3i.UP).is_empty() and who.said == ["[too_far]"], "one too far is told: %s" % [who.said])
	meant.call("tools:wooden_shovel", Vitals.MAX)
	who.said.clear()
	_check(actions.dig_at(who, Vector3i(10, 4, 10), Vector3i.UP).is_empty() and who.said.is_empty() and w.get_cell(10, 4, 10) == Mat.WATER, "not thirsty with a shovel nothing is done at the water cell")
	_check(not actions.dig_at(who, Vector3i(10, 2, 11), Vector3i.UP).is_empty() and w.get_cell(10, 2, 11) == Mat.WATER, "and the bed under it is dug")


## Once all the water is ice it is not drunk or filled at, in front or by a tap, only
## told; a hole in the ice is drunk at; while the water still freezes, ice by open water is
## drunk at (winter queue 2д item 3, the user's picks «3Б 4Б» 2026-12-19). Snow melts
## into an empty waterskin in a pot on a campfire; a handful of snow quenches a little and
## cools the body.
func _test_frozen_water() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if z <= 11 else Mat.DIRT)
	w.water_frozen = true
	var actions := WorldActions.new(w, {"season": 3, "day": 0}, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.vitals.water = 30.0
	_check(not actions.front_kind(who) in ["drink", "fill"] and actions.frozen_ahead(who), "the hint does not offer to drink at the ice: %s" % actions.front_kind(who))
	actions.act_in_front(who, 40)
	_check(who.vitals.water == 30.0, "an empty hand does not drink through the ice")
	actions.dig_at(who, Vector3i(10, 1, 11), Vector3i.UP)
	_check(who.vitals.water == 30.0 and actions.ice_tapped(who, Vector3i(10, 1, 11)), "nor does a tap on the ice")
	who.give("tools:waterskin", 1)
	who.hands = ["tools:waterskin", ""]
	actions.act_in_front(who, 40)
	_check(who.inventory.count("tools:waterskin") == 1 and who.inventory.count("tools:waterskin_full") == 0, "an empty waterskin is not filled at the ice")
	who.hands = ["", ""]
	w.ice_holes[Vector2i(10, 11)] = 1.0
	actions.dig_at(who, Vector3i(10, 1, 11), Vector3i.UP)
	_check(who.vitals.water > 30.0, "a hole in the ice is drunk at")
	w.ice_holes.clear()
	w.water_frozen = false
	w.ice_spread = 0.5
	who.vitals.water = 30.0
	actions.dig_at(who, Vector3i(10, 1, 11), Vector3i.UP)
	_check(who.vitals.water > 30.0 and not actions.frozen_ahead(who), "while the water still freezes, the ice by the shore is drunk at")
	var r := Crafting.get_recipe("tools:waterskin_full_from_snow")
	_check(r.makes == "tools:waterskin_full" and r.needs.has("tools:waterskin") and r.needs["resources:snow"] == 6 and r.tools.has("pot")
		and r.at == "core:campfire" and Crafting.water_out(r, [["tools:waterskin", 1, 0, 2]]) == Items.holds("tools:waterskin_full"),
		"six snow melt into a full waterskin in a pot on a campfire")
	who.vitals.water = 30.0
	who.vitals.warmth = Vitals.COMFORT
	who.inventory.slots.fill(null)
	who.give("resources:snow", 2)
	_check(who.eat(who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "resources:snow")), "a handful of snow is eaten")
	_check(who.vitals.water == 30.0 + Items.drink("resources:snow") and who.vitals.warmth == Vitals.COMFORT - Items.chills("resources:snow")
		and Items.chills("resources:snow") > 0.0 and who.inventory.count("resources:snow") == 1, "it quenches a little and cools the body")
	who.vitals.water = Vitals.MAX
	_check(not who.eat(who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "resources:snow"))
		and who.vitals.warmth == Vitals.COMFORT - Items.chills("resources:snow"), "not thirsty, snow is not eaten and does not cool")


## A berry bush in front on the shore is gathered before the water beyond it is drunk,
## at the sea and at fresh water alike (the user's report 2026-11-20); with the bush gone, the
## fresh water is drunk and the sea is only called salty.
func _test_bush_by_water() -> void:
	for fresh in [false, true]:
		var w := WorldData.new(40, Vector2i(48, 48))
		for z in 48:
			for x in 48:
				w.set_cell(x, 0, z, Mat.STONE)
				w.set_cell(x, 1, z, Mat.WATER if z <= 10 else Mat.DIRT)
		var src := GDScript.new()
		src.source_code = "extends \"res://src/shared/game/hands/world_actions.gd\"\n\nfunc fresh_water(_water: Vector3) -> bool:\n\treturn %s\n" % ("true" if fresh else "false")
		src.reload()
		var actions = src.new(w, {"season": 1, "day": 0}, Rules.new())
		var who := Survivor.new()
		who.world = w
		who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
		who.vitals.water = 30.0
		var bush := Vector3i(10, 2, 11)
		w.add_bush(bush, Bushes.first(true))
		var b: Dictionary = Bushes.TYPES[Bushes.first(true)]
		var where := "fresh water" if fresh else "the sea"
		_check(actions.ripe(bush, b) and actions.front_kind(who) == "gather", "a ripe berry bush before %s: the button says it gathers" % where)
		actions.act_in_front(who, 40)
		_check(who.vitals.water == 30.0 and who.inventory.count(b.fruit) > 0, "and gathers the berries, not drinking at %s" % where)
		w.remove_bush(bush)
		_check(actions.front_kind(who) == "drink", "with no bush the button says it drinks at %s" % where)
		actions.act_in_front(who, 40)
		_check(who.vitals.water == (30.0 + WorldActions.DRINK if fresh else 30.0), "and drinks only fresh water (%s)" % where)
	# Water in a cave under the ground in front is not reached from above.
	var w2 := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in 6:
				w2.set_cell(x, y, z, Mat.STONE)
	for z in range(5, 11):
		for x in range(5, 16):
			w2.set_cell(x, 1, z, Mat.WATER)
			w2.set_cell(x, 2, z, Mat.AIR)
	var a2 := WorldActions.new(w2, {"season": 1, "day": 0}, Rules.new())
	var dry := Survivor.new()
	dry.world = w2
	dry.at = Vector3(10.5, 6.0, 12.5) * WorldData.CELL
	dry.vitals.water = 30.0
	_check(not a2.water_ahead(dry.position, Vector2(0, -1), WorldActions.DRINK_REACH).is_finite() and a2.front_kind(dry) != "drink",
		"water in a cave under the ground in front is not drunk from above")
	dry.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	for x in range(5, 16):
		for y in range(2, 4):
			w2.set_cell(x, y, 12, Mat.AIR)
			w2.set_cell(x, y, 11, Mat.AIR)
	_check(a2.water_ahead(dry.position, Vector2(0, -1), WorldActions.DRINK_REACH).is_finite(), "but it is from beside it in the cave")


## At the sea an empty waterskin fills with sea water, which is not drunk; an empty hand
## does not drink there, a watering can is not filled; boiled at a campfire with a pot in
## the bag, the sea water is a full waterskin again.
func _test_sea_water() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if z <= 11 else Mat.DIRT)
	# All this water is the sea's.
	var sea := GDScript.new()
	sea.source_code = "extends \"res://src/shared/game/hands/world_actions.gd\"\n\nfunc fresh_water(_water: Vector3) -> bool:\n\treturn false\n"
	sea.reload()
	var actions = sea.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.vitals.water = 30.0
	actions.act_in_front(who, 40)
	_check(who.vitals.water == 30.0, "an empty hand does not drink sea water")
	who.give("tools:waterskin", 1)
	who.hands = ["tools:waterskin", ""]
	_check(actions.front_kind(who) == "fill", "the hint says an empty waterskin is filled at the sea")
	actions.act_in_front(who, 40)
	_check(who.inventory.count("tools:waterskin_sea") == 1 and who.inventory.count("tools:waterskin") == 0, "an empty waterskin is filled with sea water")
	_check(Items.drink("tools:waterskin_sea") == 0.0 and Tools.use_of("tools:waterskin_sea") != "eat", "sea water is not drunk")
	who.give("tools:watering_can", 1)
	who.hands = ["tools:watering_can", ""]
	actions.act_in_front(who, 40)
	_check(who.inventory.count("tools:watering_can") == 1 and who.inventory.count("tools:watering_can_full") == 0, "a watering can is not filled at the sea")
	var boil := Crafting.get_recipe("tools:waterskin_full_from_waterskin_sea")
	var in_pot := Crafting.get_recipe("tools:waterskin_full_from_pot")
	_check(boil.makes == "tools:waterskin_full" and boil.needs.has("tools:waterskin_sea") and boil.tools.is_empty() and boil.at == "core:campfire"
		and in_pot.tools == ["pot"] and not in_pot.needs.has("tools:pot") and in_pot.boils_off < boil.boils_off, "sea water is boiled into fresh at a campfire, less of it lost in a pot")
	var full := Items.holds("tools:waterskin_sea")
	_check(Crafting.water_out(boil, [["tools:waterskin_sea", 1, 0, 2]]) == roundi(full * (1.0 - boil.boils_off))
		and Crafting.water_out(in_pot, [["tools:waterskin_sea", 1, 0, 2]]) == roundi(full * (1.0 - in_pot.boils_off))
		and Crafting.water_out(boil, [["tools:waterskin_sea", 1, full - 10, 2]]) == 5 and Crafting.water_out(boil, []) == Items.holds("tools:waterskin_full"),
		"what is boiled holds the water taken less what boiled off; an old job with no stacks kept makes it full")
	who.inventory.add("tools:waterskin", 1)
	var i: int = who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:waterskin_sea")
	who.inventory.set_water(i, 20)
	who.hands = ["tools:waterskin_sea", ""]
	actions.act_in_front(who, 40)
	_check(Inventory.water_left(who.inventory.slots[i]) == full, "a waterskin of sea water not full is topped up at the sea")


## A world with a flat roof 5 by 5 on posts over (10..14, 10..14), its top at level 4.
func _roofed_world() -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	for z in range(10, 15):
		for x in range(10, 15):
			w.set_cell(x, 4, z, Mat.STONE)
	return w


## A barrel under the edge of a roof fills twice as fast and goes on filling while the roof drips after the rain; one in
## the open does neither, one under the roof stays dry; who stands under the dripping edge gets a little wet.
func _test_under_the_eaves() -> void:
	var w := _roofed_world()
	_check(Eaves.over(w, 15, 1, 12) and Eaves.over(w, 12, 1, 9), "water runs off the roof's edge")
	_check(not Eaves.over(w, 16, 1, 12) and not Eaves.over(w, 12, 1, 12) and not Eaves.over(w, 15, 1, 15),
		"not a cell farther off, nor under the roof, nor past its corner")
	w.set_cell(30, 1, 30, Mat.STONE)
	w.set_cell(30, 2, 30, Mat.STONE)
	w.set_cell(30, 3, 30, Mat.STONE)
	_check(not Eaves.over(w, 31, 1, 30), "nor off a bare post")
	var placed := Placed.new()
	placed.world = w
	placed.clock = Clock.new()
	placed.read_footprints()
	var eave := placed.put("tools:rain_barrel", Vector3i(15, 1, 12))
	var open := placed.put("tools:rain_barrel", Vector3i(20, 1, 20))
	var under := placed.put("tools:rain_barrel", Vector3i(12, 1, 12))
	placed.clock.dripping = 1.0
	placed.step(10.0, 1.0)
	_check(is_equal_approx(open.water, 10.0) and is_equal_approx(eave.water, 20.0) and under.water == 0.0,
		"under the edge twice as fast: %s, %s, %s" % [open.water, eave.water, under.water])
	placed.step(10.0, 0.0)
	_check(is_equal_approx(open.water, 10.0) and eave.water > 21.0, "and on after the rain: %s, %s" % [open.water, eave.water])
	placed.clock.dripping = 0.0
	var was: float = eave.water
	placed.step(10.0, 0.0)
	_check(eave.water == was, "till it has dripped off")
	var wet := []
	for x: int in [15, 20]:
		var who := Survivor.new()
		who.world = w
		who.clock = Clock.new()
		who.clock.set_weather(who.clock.WEATHERS.find_custom(func(d: Dictionary) -> bool: return d.id == "clear"))
		who.clock.dripping = 1.0
		who.body = Body.new()
		who.at = Vector3(x + 0.5, 1.0, 12.5) * WorldData.CELL
		who._warm(who.at, 0.01)
		wet.append(who.vitals.wet)
	_check(wet[0] > 0.0 and wet[0] < 0.1 and wet[1] == 0.0, "the drops wet a little who stands under them: %s" % [wet])


## A rain catcher under the open sky fills in the rain (slower in a lighter one, up to its
## `rain_water`, not under a roof), keeps its water in the save, is drunk from with an
## empty hand and fills an empty waterskin while it holds enough.
func _test_rain_catcher() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var e := placed.put("tools:rain_catcher", Vector3i(20, 1, 20))
	var most: float = Items.get_item("tools:rain_catcher").rain_water
	_check(Placed.is_catcher(e) and e.water == 0.0 and most > 0.0, "a rain catcher is set down empty")
	placed.step(10.0, 0.0)
	_check(e.water == 0.0, "no rain, no water")
	placed.step(10.0, 1.0)
	_check(is_equal_approx(e.water, 10.0 * Placed.RAIN_CATCH), "a downpour fills it: %s" % e.water)
	placed.step(10.0, 0.5)
	_check(is_equal_approx(e.water, 15.0 * Placed.RAIN_CATCH), "a lighter rain fills it slower: %s" % e.water)
	placed.step(100000.0, 1.0)
	_check(e.water == most and Placed.water_share(e) == 1.0, "it holds at most its rain_water")
	var copy := Placed.new()
	copy.world = WorldData.new(40, Vector2i(48, 48))
	copy.read_footprints()
	copy.from_list(placed.to_list())
	_check(copy.things[-1].get("water", -1.0) == most, "its water is kept in the save")
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(20.5, 1.0, 19.5) * WorldData.CELL
	who.vitals.water = 30.0
	_check(placed.draw_water(who, e) and who.vitals.water == 30.0 + Placed.CATCH_GULP and e.water == most - Placed.CATCH_GULP,
		"an empty hand drinks a gulp from it")
	who.give("tools:waterskin", 1)
	who.hands = ["tools:waterskin", ""]
	var holds := Items.holds("tools:waterskin_full")
	_check(placed.draw_water(who, e) and who.inventory.count("tools:waterskin_full") == 1
		and e.water == most - Placed.CATCH_GULP - holds, "an empty waterskin is filled from it")
	e.water = 10.0
	who.give("tools:waterskin", 1)
	_check(placed.draw_water(who, e) and e.water == 0.0 and who.inventory.count("tools:waterskin_full") == 2
		and who.inventory.slots.any(func(st) -> bool: return st != null and Inventory.water_left(st) == 10),
		"with less than a waterskin of water in it, the waterskin takes what there is")
	_check(not placed.draw_water(who, e), "an empty catcher gives nothing")
	who.hands = ["tools:waterskin_full", ""]
	e.water = 100.0
	placed.draw_water(who, e)
	_check(e.water == 50.0 and who.inventory.slots.all(func(st) -> bool: return st == null or st[0] != "tools:waterskin_full" or Inventory.water_left(st) == holds),
		"a waterskin not full is topped up from it")
	var k: int = who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:waterskin_full")
	who.inventory.set_water(k, 30)
	who.vitals.water = Vitals.MAX - 10.0
	_check(who.eat(k) and Inventory.water_left(who.inventory.slots[k]) == 20 and who.vitals.water == Vitals.MAX,
		"a waterskin is drunk as much as the thirst takes, the rest stays in it")
	who.vitals.water = 0.0
	_check(who.eat(k) and who.vitals.water == 20.0 and who.inventory.count("tools:waterskin_full") == 1 and who.inventory.count("tools:waterskin") == 1,
		"drunk dry, it is an empty waterskin")
	e.water = 0.0
	for z in range(20, 22):
		for x in range(20, 22):
			w.set_cell(x, 6, z, Mat.STONE)
	placed.step(10.0, 1.0)
	_check(e.water == 0.0, "under a roof the rain does not fill it")


func _test_well() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var e := placed.put("tools:well", Vector3i(20, 1, 20))
	_check(Placed.is_well(e) and not Placed.is_catcher(e), "a well is set down, no rain catcher")
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(20.5, 1.0, 19.5) * WorldData.CELL
	who.vitals.water = 30.0
	who.give("tools:waterskin", 1)
	_check(not placed.draw_from_well(who, e) and who.vitals.water == 30.0 and who.inventory.count("tools:waterskin") == 1,
		"without a bucket in the bag nothing is drawn")
	who.give("tools:bucket", 1)
	who.give("tools:watering_can", 1)
	_check(placed.draw_from_well(who, e) and who.vitals.water == Vitals.MAX, "with a bucket one drinks one's fill")
	var full := func(id: String) -> bool:
		return who.inventory.slots.any(func(st) -> bool: return st != null and st[0] == id and Inventory.water_left(st) == Items.holds(id))
	_check(full.call("tools:bucket_full") and full.call("tools:waterskin_full") and who.inventory.count("tools:watering_can_full") == 1
		and who.inventory.count("tools:bucket") == 0 and who.inventory.count("tools:waterskin") == 0,
		"and the bucket, the waterskin and the watering can are filled")
	_check(not placed.draw_from_well(who, e), "not thirsty with every vessel full, nothing is done")
	var k: int = who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:bucket_full")
	who.inventory.set_water(k, 50)
	_check(placed.draw_from_well(who, e) and full.call("tools:bucket_full"), "a full bucket draws too and is topped up")


## On a calm summer night the empty glass jar in the hand catches fireflies over grass (about 2 swings in 5);
## not by day, in winter, in rain or over bare stone. The full jar is a cold blinking light that burns down to the
## empty jar again.
func _test_fireflies() -> void:
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS if x < 12 else Mat.STONE)
	var clock := Clock.new()
	clock.season = 1
	clock.time_of_day = 0.0
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(5.5, 2.0, 5.5) * WorldData.CELL
	who.give("tools:glow_lamp_empty", 2)
	who.hands = ["tools:glow_lamp_empty", ""]
	_check(clock.fireflies_out() and actions.front_kind(who) == "catch", "at night in summer over grass the jar catches fireflies")
	var swings := 0
	while who.inventory.count("tools:firefly_jar") == 0 and swings < 40:
		who.vitals.energy = Vitals.MAX
		actions.act_in_front(who, 40)
		swings += 1
	_check(who.inventory.count("tools:firefly_jar") == 1 and who.inventory.count("tools:glow_lamp_empty") == 1 and swings > 0,
		"some swing catches them: one empty jar becomes a jar of fireflies")
	# With the only jar, the hand keeps it once it is full.
	var solo := Survivor.new()
	solo.world = w
	solo.at = Vector3(5.5, 2.0, 5.5) * WorldData.CELL
	solo.give("tools:glow_lamp_empty", 1)
	solo.hands = ["tools:glow_lamp_empty", ""]
	swings = 0
	while solo.inventory.count("tools:firefly_jar") == 0 and swings < 40:
		solo.vitals.energy = Vitals.MAX
		actions.act_in_front(solo, 40)
		swings += 1
	_check(solo.inventory.count("tools:firefly_jar") == 1 and solo.hands[0] == "tools:firefly_jar",
		"the only empty jar caught the fireflies and the hand still holds it")
	_check(Items.cold_light("tools:firefly_jar") is Color and Items.blinks("tools:firefly_jar")
		and Items.burns_to("tools:firefly_jar") == "tools:glow_lamp_empty", "the fireflies glow cold, blink and leave the jar empty")
	actions._catch_key = []
	clock.time_of_day = 0.5
	_check(actions.front_kind(who) != "catch", "by day there are none")
	actions._catch_key = []
	clock.time_of_day = 0.0
	clock.season = 3
	_check(actions.front_kind(who) != "catch", "nor in winter")
	actions._catch_key = []
	clock.season = 1
	clock.rain = 0.5
	_check(actions.front_kind(who) != "catch", "nor in the rain")
	actions._catch_key = []
	clock.rain = 0.0
	who.at = Vector3(20.5, 2.0, 5.5) * WorldData.CELL
	_check(actions.front_kind(who) != "catch", "nor over bare stone")


## A gold pan held facing a river washes its sand (backlog 2г item 31): now and then grains of gold, flint or clay;
## a stretch of river gives no more than the pan's `pan.spot` grains a game day, again the next; the grains are
## likelier high over the sea; with no water in front the pan finds nothing.
func _test_gold_pan() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER if z <= 11 else Mat.DIRT)
	var clock := Clock.new()
	var rules := Rules.new()
	rules.tool_wear = false
	var actions := WorldActions.new(w, clock, rules)
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.give("tools:gold_pan", 1)
	who.hands = ["tools:gold_pan", ""]
	var pan := Items.get_item("tools:gold_pan")
	_check(actions.front_kind(who) == "pan" and Tools.role_of("tools:gold_pan") == "dig", "a pan held faces the river to wash, as Digging's work")
	var wash := func(n: int) -> void:
		for i in n:
			who.vitals.energy = Vitals.MAX
			who.vitals.stamina = Vitals.MAX
			actions.act_in_front(who, 40)
	wash.call(400)
	var grains: int = who.inventory.count("tools:gold_grain")
	_check(grains == int(pan.pan.spot) and who.inventory.count("resources:flint") > 0 and who.inventory.count("resources:clay") > 0,
		"washes find flint and clay now and then, and the stretch's grains of gold for the day: %d grains" % grains)
	# A tap on the river's bed, seen through its water, washes there too, thirsty or not; it drank (2026-12-25).
	who.vitals.energy = Vitals.MAX
	who.vitals.stamina = Vitals.MAX
	who.vitals.water = 30.0
	_check(actions.dig_at(who, Vector3i(10, 0, 11), Vector3i.UP).get("wash", false) and who.vitals.water <= 30.0,
		"a pan tapped on a river's water washes and does not drink")
	_check(actions.pan_tapped(who, Vector3i(10, 1, 13), Vector3i.UP) == null, "on the bank the pan meets no water")
	clock.day += 1
	wash.call(400)
	_check(who.inventory.count("tools:gold_grain") == grains + int(pan.pan.spot), "the next day the stretch gives its grains again")
	var water := Vector3(10.5, 2.0, 11.5) * WorldData.CELL
	clock.day += 1
	var low := actions.pan_chance(who, pan, "tools:gold_grain", water)
	w.sea_level = 1 - int(pan.pan.rise)
	var high := actions.pan_chance(who, pan, "tools:gold_grain", water)
	_check(is_equal_approx(high, low * WorldActions.PAN_HIGH / WorldActions.PAN_LOW) and is_equal_approx(low, float(pan.pan.finds["tools:gold_grain"]) * WorldActions.PAN_LOW * (1.0 + who.skills.extra_chance("dig"))),
		"a river high over the sea is richer in gold than one at its level: %.3f against %.3f" % [high, low])
	var had: int = who.inventory.count("resources:flint") + who.inventory.count("resources:clay") + who.inventory.count("tools:gold_grain")
	who.at = Vector3(10.5, 2.0, 30.5) * WorldData.CELL
	wash.call(50)
	_check(who.inventory.count("resources:flint") + who.inventory.count("resources:clay") + who.inventory.count("tools:gold_grain") == had,
		"with no river in front the pan finds nothing")
	_check(Crafting.get_recipe("tools:gold_bar_from_gold_grain").makes == "materials:gold_bar", "six grains melt into a gold bar in the forge")


## A vessel of water tapped on a drip barrel (Placed.draw_water) pours in as much as it has room
## for: a bucket emptied becomes an empty bucket, one left with water keeps the rest; a full
## watering can pours CATCH_FILL; a full barrel takes nothing; an empty bucket draws from it.
func _test_drip_barrel_pour() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var e := placed.put("tools:drip_barrel", Vector3i(20, 1, 20))
	var most: float = Items.get_item("tools:drip_barrel").rain_water
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(20.5, 1.0, 19.5) * WorldData.CELL
	var bucket := Items.holds("tools:bucket_full")
	who.give("tools:bucket_full", 1)
	who.hands = ["tools:bucket_full", ""]
	_check(Placed.pours_into(who, "tools:bucket_full") and placed.draw_water(who, e)
		and is_equal_approx(e.water, minf(most, bucket)), "a full bucket pours into an empty drip barrel: %.0f" % e.water)
	var k: int = who.inventory.slots.find_custom(func(st) -> bool: return st != null and st[0] == "tools:bucket_full")
	_check(bucket > most and k >= 0 and Inventory.water_left(who.inventory.slots[k]) == bucket - roundi(most),
		"what the barrel had no room for stays in the bucket")
	_check(not placed.draw_water(who, e) and who.said[-1].contains("full"), "a full barrel takes nothing")
	e.water = 0.0
	placed.draw_water(who, e)
	_check(who.inventory.count("tools:bucket_full") == 0 and who.inventory.count("tools:bucket") == 1
		and is_equal_approx(e.water, bucket - roundi(most)), "the bucket poured dry is an empty bucket")
	who.hands = ["tools:bucket", ""]
	_check(not Placed.pours_into(who, "tools:bucket") and placed.draw_water(who, e) and e.water == 0.0
		and who.inventory.count("tools:bucket_full") == 1, "an empty bucket draws from it")
	who.give("tools:watering_can_full", 1)
	who.hands = ["tools:watering_can_full", ""]
	_check(placed.draw_water(who, e) and is_equal_approx(e.water, Placed.CATCH_FILL)
		and who.inventory.count("tools:watering_can") == 1, "a full watering can pours CATCH_FILL and is empty")
