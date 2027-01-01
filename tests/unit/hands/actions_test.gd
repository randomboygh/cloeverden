extends "res://tests/unit/test_case.gd"
## What the hands do to the world: felling, the action in front and a tap's choice, gathering,
## digging and building, lava, the start camp, a snowman melting, dye sources, shellfish in the sand. Water, placed things
## and doors have files of their own: actions_water, actions_placed, actions_doors.

const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Shellfish := preload("res://src/shared/game/nature/shellfish.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")


func run() -> void:
	_test_felling()
	_test_tree_fruit()
	_test_berries_after_frost()
	_test_front_choice()
	_test_dig_on_a_shore()
	_test_tree_faced_first()
	_test_bush_faced_first()
	_test_choice_kind()
	_test_tap_choice()
	_test_plants_before_fibre()
	_test_snow_gathered()
	_test_cave_mushrooms()
	_test_autumn_mushrooms()
	_test_world_actions()
	_test_strong_blow()
	_test_roads()
	_test_puffballs()
	_test_lava()
	_test_start_camp()
	_test_snowman_melts()
	_test_dye_sources()
	_test_shellfish()
	_test_message_bottle()
	_test_sea_post()
	_test_own_treasure()
	_test_reaches()


func _test_felling() -> void:
	# Two oaks side by side on flat ground; the first is cut a cell above its foot.
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, 15, 1, 23, Trees.first(Trees.BROAD))
	Growth.place(w, 31, 1, 23, Trees.first(Trees.BROAD))
	var leaves_of_second := 0
	for z in range(14, 33):
		for x in range(24, 41):
			leaves_of_second += _bits(w.leaf_col(x, z))
	# Trunks have their own girth within the species' range, thinner going up, and the
	# bark of one wider than its cell stops a body beside it.
	var girths := {}
	for i in 40:
		var box := Growth.trunk_box(Trees.first(Trees.BROAD), Vector2i(2 * i + 1, 7), 0)
		girths[box.size.x] = true
		var g: Array = Trees.SPECIES[Trees.first(Trees.BROAD)].girth
		_check(box.size.x >= g[0] and box.size.x <= g[1], "a trunk's girth is in its species' range")
	_check(girths.size() > 2, "trunks differ in girth")
	_check(Growth.trunk_box(Trees.first(Trees.BROAD), Vector2i(15, 23), 6).size.x < Growth.trunk_box(Trees.first(Trees.BROAD), Vector2i(15, 23), 0).size.x,
		"a trunk thins going up")
	var box := Growth.trunk_box(Trees.first(Trees.BROAD), Vector2i(15, 23), 1)
	# (A standing tree drawn as pictures holds a body off its drawn trunk instead: Body._trunk_touched.)
	_check(w.blocks_part(16, 2, 23, 0.0, 0.1, 0.4, 0.6) == (box.end.x > 8 and w.trunk_hold(Vector2i(15, 23)) <= 0.0),
		"thick bark east of a trunk is solid")
	var past := box.end.x + 1
	_check(not w.blocks_part(15 + past / 8, 2, 23, (past % 8) / 8.0, (past % 8 + 0.8) / 8.0, 0.4, 0.6),
		"a body further from the trunk is not stopped")
	# Its acorns fall at the oak's seed_chance: certain here.
	var oak: Dictionary = Trees.SPECIES[w.trees[Vector2i(15, 23)]]
	var chance: float = oak.seed_chance
	oak.seed_chance = 1.0
	var gone := Felling.fell(w, Vector3i(15, 2, 23), Vector2(0.0, 1.0))
	oak.seed_chance = chance
	_check(not gone.is_empty() and gone[0] == Vector3i(15, 2, 23), "a cut trunk is felled from the cut")
	_check(not w.blocks_part(16, 2, 23, 0.0, 0.1, 0.4, 0.6), "bark of a felled trunk stops nothing")
	_check(w.log_col(15, 23) == 0b10, "the stump stays below the cut")
	_check(Trunks.trunk_at(w, 15, 1, 23), "and is drawn as a stump with a cut top, not a block of wood")
	var left := 0
	for z in range(10, 37):
		for x in range(6, 24):
			left += _bits(w.leaf_col(x, z))
	_check(left == 0, "the felled crown is gone")
	var second := 0
	for z in range(14, 33):
		for x in range(24, 41):
			second += _bits(w.leaf_col(x, z))
	_check(second == leaves_of_second, "the neighbouring crown stays")
	var kinds := {}
	for key in w.drops:
		for d: Array in w.drops[key]:
			kinds[d[0]] = true
			_check(d[1].z > 23 * WorldData.CELL, "the tree falls away from the axe")
	_check(kinds.has("resources:log") and kinds.has("resources:branch") and kinds.has("plants:acorn"), "a felled oak leaves logs, branches and acorns")
	_check(Felling.fell(w, Vector3i(15, 0, 23), Vector2.ZERO).is_empty(), "only logs of noted trees are felled")
	# A trunk lying under the other crown has none of its own: that crown goes whole with its tree.
	Growth.place_piece(w, 33, 1, 25, Trees.first(Trees.BROAD), Growth.PIECE_FALLEN)
	Felling.fell(w, Vector3i(31, 1, 23), Vector2(1.0, 0.0))
	left = 0
	for z in range(10, 37):
		for x in range(20, 46):
			left += _bits(w.leaf_col(x, z))
	_check(left == 0, "no leaves are left hanging over a trunk that lies there (%d)" % left)


func _bits(v: int) -> int:
	var n := 0
	while v != 0:
		v &= v - 1
		n += 1
	return n


## A fruit tree (a species with `fruit`) gives its fruit to bare hands in summer, as many as
## its `fruits` times the season's ripeness, before its twigs; felled, it drops the fruit
## still on it where the crown lands. Spring clears the count (session_test).
func _test_tree_fruit() -> void:
	var sp := -1
	for i in Trees.SPECIES.size():
		var t: Dictionary = Trees.SPECIES[i]
		if t.get("fruit", "") != "" and t.get("fruits", 0) > 0:
			sp = i
			break
	_check(sp >= 0, "some loaded species bears fruit")
	if sp < 0:
		return
	var s: Dictionary = Trees.SPECIES[sp]
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	Growth.place(w, 24, 1, 24, sp)
	var col := Vector2i(24, 24)
	var who := Who.new()
	who.position = Vector3(24.5, 1.0, 25.5) * WorldData.CELL
	var spring := WorldActions.new(w, {"season": Clock.SPRING, "day": 0}, Rules.new())
	_check(spring.tree_fruits_left(col, s) == 0, "no fruit hangs in spring")
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var ripe := roundi(s.fruits * Bushes.BERRY_AMOUNT[1])
	_check(ripe > 0 and actions.tree_fruits_left(col, s) == ripe, "in summer it bears %d fruit" % ripe)
	_check(actions.useful(who, {"tree": col}), "bare hands can gather from it")
	# Hands shake it (backlog 2г.2): its fruit falls under the crown, none into the bag.
	_check(actions.gather(who, {"tree": col}) and who.inventory.count(s.fruit) == 0, "hands shake the tree")
	var shaken := _lying(w, s.fruit)
	_check(shaken >= mini(ripe, s.shake[0]) and shaken <= mini(ripe, s.shake[1] + 1) and w.tree_fruits.get(col, 0) == shaken,
		"its fruit falls first, %d of it" % shaken)
	_check(_lying(w, s.twig) == 0 or shaken >= ripe, "and not a twig while fruit is left")
	_check(actions.tree_fruits_left(col, s) == ripe - shaken, "so many fewer hang on the tree")
	var near := true
	for key in w.drops:
		for d: Array in w.drops[key]:
			near = near and Vector2(d[1].x / WorldData.CELL - 24.5, d[1].z / WorldData.CELL - 24.5).length() <= WorldActions.SHAKE_TO + 0.7
	_check(near, "it lies under the crown")
	for key in w.drops.keys():
		w.drops.erase(key)
	# No seeds fall (a cherry's seed is its fruit), so the fallen fruit is counted alone.
	var chance: float = s.seed_chance
	s.seed_chance = 0.0
	var gone := Felling.fell(w, Vector3i(24, 2, 24), Vector2(0.0, 1.0), false, Quality.NORMAL, actions.tree_fruits_left(col, s))
	s.seed_chance = chance
	_check(not gone.is_empty(), "the fruit tree is felled")
	var fallen := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == s.fruit:
				fallen += WorldActions.count(d)
	_check(fallen >= mini(ripe - shaken, Felling.FRUIT_FALLS.x) and fallen <= mini(ripe - shaken, Felling.FRUIT_FALLS.y),
		"a felled fruit tree drops some of the fruit left on it (%d)" % fallen)
	_check(not actions.useful(who, {"tree": col}), "and nothing is left to pick off its stump")


## Berries after the frost (backlog 2д.4): rose hips, guelder rose and rowan keep their `winter_fruit` share through the
## winter (Bushes.ripe_share), and picked once the mornings are frosty there (Warmth.frosty: winter, or late autumn,
## with the dawn under FROST) they are their sweeter `frosted` item; where the winter stays warm they stay as they are.
func _test_berries_after_frost() -> void:
	var hip := -1
	for i in Bushes.TYPES.size():
		if str(Bushes.TYPES[i].id) == "plants:rosehip":
			hip = i
	_check(hip >= 0, "the rose hip bush is loaded")
	if hip < 0:
		return
	var b: Dictionary = Bushes.TYPES[hip]
	_check(is_equal_approx(Bushes.ripe_share(b, Clock.WINTER), float(b.winter_fruit)) and b.winter_fruit > 0.0
		and Bushes.ripe_share(b, 1) == Bushes.BERRY_AMOUNT[1], "rose hips hang in winter, their share of summer's")
	_check(Bushes.ripe_share({}, Clock.WINTER) == 0.0, "a bush without winter_fruit keeps none")
	var frosted := str(Items.get_item(b.fruit).get("frosted", ""))
	_check(frosted != "" and Items.has(frosted) and float(Items.get_item(frosted).food) > float(Items.get_item(b.fruit).food),
		"the frosted hips are more filling")
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var clock := Clock.new()
	clock.world = w
	clock.season = Clock.WINTER
	var p := Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	clock.air_pin = -5.0
	_check(Warmth.frosty(w, clock, p), "a winter at -5 has frosty mornings")
	clock.air_pin = Warmth.DAY_SWING + 4.0
	_check(not Warmth.frosty(w, clock, p), "a winter whose dawn stays over 0 has none")
	clock.air_pin = -5.0
	clock.season = Clock.AUTUMN
	clock.season_clock = 0.0
	_check(not Warmth.frosty(w, clock, p), "early autumn has none yet")
	clock.season_clock = clock.season_days * 0.9
	_check(Warmth.frosty(w, clock, p), "late autumn in the cold has its first frosts")
	clock.season = 1
	_check(not Warmth.frosty(w, clock, p), "summer has none")
	# Picked in winter: the frosted hips; in a warm winter the plain ones.
	clock.season = Clock.WINTER
	var cell := Vector3i(10, 2, 10)
	w.add_bush(cell, hip)
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 11.5) * WorldData.CELL
	_check(actions.ripe(cell, b), "the bush has hips in winter")
	_check(actions.gather(who, {"bush": cell}) and who.inventory.count(frosted) > 0 and who.inventory.count(b.fruit) == 0,
		"picked after the frost they are the frosted ones")
	_check(not actions.ripe(cell, b), "and none are left once picked")
	var warm := Vector3i(13, 2, 10)
	w.add_bush(warm, hip)
	clock.air_pin = Warmth.DAY_SWING + 4.0
	who.position = Vector3(13.5, 2.0, 11.5) * WorldData.CELL
	_check(actions.gather(who, {"bush": warm}) and who.inventory.count(b.fruit) > 0, "in a warm winter they stay plain")
	# A recipe that asks for hips takes the frosted ones too (`any` of their group).
	var group := ""
	for g: String in Items.get_item(b.fruit).groups:
		if g != "berries":
			group = g
	_check(group != "" and frosted in Items.GROUPS.get(group, []), "the frosted hips are in the hips' own group")


## How many of `id` lie on the ground of world `w`.
static func _lying(w, id: String) -> int:
	var n := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == id:
				n += WorldActions.count(d)
	return n


## What the action button picks round the body: the most worth gathering first, then digging
## from the head down, under the feet only once both rings round it are dug.
func _test_front_choice() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	# The nearer bush stands aside: one right before the face would come first (_faced).
	w.add_bush(Vector3i(31, 2, 29), Bushes.first(false))
	w.add_bush(Vector3i(30, 2, 28), Bushes.first(true))
	var berries := Vector3i(30, 2, 28)
	_check(actions.ripe(berries, Bushes.TYPES[Bushes.first(true)]) and actions.front_choice(who) == {"bush": berries},
		"bare hands go for the berries before the branches of a nearer bush")
	_check(actions.front_kind(who) == "gather", "and the action button says it gathers")
	_check(WorldActions._rank(["plants:mushroom"]) < WorldActions._rank(["plants:acorn"])
		and WorldActions._rank(["plants:acorn"]) < WorldActions._rank(["resources:fiber"])
		and WorldActions._rank(["resources:branch"]) < WorldActions._rank([]), "food, then seeds, then the rest, then digging")
	w.remove_bush(Vector3i(31, 2, 29))
	w.remove_bush(berries)
	w.set_cell(30, 3, 29, Mat.DIRT)
	w.set_cell(30, 2, 29, Mat.DIRT)
	_check(actions.front_choice(who) == {"dig": [Vector3i(30, 3, 29)]}, "the action button digs at the head's level first")
	_check(actions.front_kind(who) == "dig", "and says it digs once nothing is left to gather")
	w.set_cell(30, 3, 29, Mat.AIR)
	_check(actions.front_choice(who) == {"dig": [Vector3i(30, 2, 29)]}, "then at the waist")
	w.set_cell(30, 2, 29, Mat.AIR)
	_check(actions.front_choice(who).get("dig", [])[0].y == 1 and actions.front_order(who)[-1] == Vector3i(30, 1, 30),
		"then the ground in front, the cell under the feet last")
	for z in range(28, 33):
		for x in range(28, 33):
			if x != 30 or z != 30:
				w.set_cell(x, 1, z, Mat.AIR)
	_check(actions.front_choice(who) == {"dig": [Vector3i(30, 1, 30)]}, "the cell under the feet once all around is dug")
	var body := Body.new()
	body.world = w
	body.on_ground = true
	var sunk := body.step(Vector3(20.5, 1.6, 20.5) * WorldData.CELL, 1.0 / 60.0, false) / WorldData.CELL
	_check(is_equal_approx(sunk.y, 2.0), "a body found in the ground stands up onto it (%.2f)" % sunk.y)


## Digging round oneself with the action button on a steep shore: the block under the feet, its low corner down in the cell
## below, becomes a whole cube as the ones beside it are dug, more than a cell over the feet. The body gets up onto it,
## digs it last and goes down with it, never left standing in it (the user's report, 2026-12-23).
func _test_dig_on_a_shore() -> void:
	var w := _steep_shore()
	var body := Body.new()
	body.world = w
	var at := _push(body, Vector3(8.75, 10.0, 8.4), Vector2.ZERO, 1.0)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.item = "tools:iron_shovel"
	var held: Array = []
	var lowest := at.y
	var digs := 0
	while digs < 60 and w.get_cell(8, 8, 8) == Mat.DIRT:
		lowest = minf(lowest, at.y)
		who.position = at * WorldData.CELL
		var cells: Array[Vector3i] = []
		cells.assign(actions.front_choice(who).get("dig", []))
		if cells.is_empty() or actions.dig(who, cells, 0.1).is_empty():
			break
		digs += 1
		at = _push(body, at, Vector2.ZERO, 0.5)
		if body._collides(at):
			held.append([cells, at])
	_check(lowest < 8.0, "a body digging on a steep shore stands on its block's low corner, down in the cell below (%.2f)" % lowest)
	_check(held.is_empty(), "the blocks beside it dug, it is not left in its own: %s" % [held])
	_check(digs > 20 and w.get_cell(8, 8, 8) != Mat.DIRT and at.y < 8.5,
		"it digs its own block last and goes down with it (%d digs, %.2f)" % [digs, at.y])


## A tree right before the face is gathered from before the food round its foot (the
## user's report 2026-12-04: mushrooms by the trunk took the action button).
func _test_tree_faced_first() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	Growth.place(w, 30, 2, 29, Trees.first(Trees.BROAD))
	var berries := Vector3i(31, 2, 29)
	w.add_bush(berries, Bushes.first(true))
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	who.facing = Vector2i(0, -1)
	_check(actions.ripe(berries, Bushes.TYPES[Bushes.first(true)]) and actions.useful(who, {"tree": Vector2i(30, 29)}),
		"a ripe berry bush beside a tree with something to take")
	_check(actions.front_choice(who) == {"tree": Vector2i(30, 29)} and actions._choice_kind(who) == "tree"
		and actions.front_kind(who) == "gather", "bare hands facing the tree right before them gather from it first")
	who.facing = Vector2i(1, -1)
	_check(actions.front_choice(who) == {"bush": berries}, "turned aside, the berries come first again")
	who.facing = Vector2i(0, -1)
	who.item = "tools:stone_axe"
	_check(actions.front_choice(who).has("trunk"), "an axe chops the tree it faces")


## A bush right before the face, else the one the body stands in, is gathered from before
## the food round it (the user's report 2026-12-05, as for trees on 2026-12-04).
func _test_bush_faced_first() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var berries := Vector3i(31, 2, 29)
	w.add_bush(berries, Bushes.first(true))
	var twigs := Vector3i(30, 2, 29)
	w.add_bush(twigs, Bushes.first(false))
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	who.facing = Vector2i(0, -1)
	_check(actions.useful(who, {"bush": twigs}) and not actions.ripe(twigs, Bushes.TYPES[Bushes.first(false)]),
		"a bush with only branches to take right before the face")
	_check(actions.front_choice(who) == {"bush": twigs} and actions._choice_kind(who) == "bush",
		"bare hands facing a bush gather from it before the berries beside it")
	who.facing = Vector2i(1, -1)
	_check(actions.front_choice(who) == {"bush": berries}, "turned to the berries, they come first")
	who.position = Vector3(30.5, 2.0, 29.5) * WorldData.CELL
	who.facing = Vector2i(0, 1)
	_check(actions.front_choice(who) == {"bush": twigs} and actions._choice_kind(who) == "bush",
		"standing in a bush, bare hands gather from it before the berries beside it")
	who.facing = Vector2i(1, 0)
	_check(actions.front_choice(who) == {"bush": berries}, "facing the berries from inside a bush, they come first")


## The action button's label (front_kind) comes from a short look ahead (_choice_kind)
## that must name what front_choice would do, on grown ground, every way, every tool.
func _test_choice_kind() -> void:
	var gen := WorldGen.new(20261018)
	var home := Vector2i(gen.spawn_guess.x >> 4, gen.spawn_guess.z >> 4)
	gen.generate_area(home - Vector2i(1, 1), home + Vector2i(2, 2))
	var w = gen.world
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	var differ := []
	var kinds := {}
	for item in ["", "tools:wooden_sword", "tools:stone_axe", "tools:stone_scythe", "tools:wooden_shovel"]:
		if item != "" and not Items.has(item):
			continue
		who.item = item
		for z in range(home.y * 16 - 8, home.y * 16 + 24, 3):
			for x in range(home.x * 16 - 8, home.x * 16 + 24, 3):
				var y: int = w.surface_y(x, z)
				if y <= 0:
					continue
				who.position = Vector3(x + 0.5, y, z + 0.5) * WorldData.CELL
				for facing in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					who.facing = facing
					var work: Dictionary = actions.front_choice(who)
					var want: String = "" if work.is_empty() else str(work.keys()[0])
					var got: String = actions._choice_kind(who)
					kinds[want] = true
					if got != want and differ.size() < 5:
						differ.append([item, Vector3i(x, y, z), facing, want, got])
	_check(differ.is_empty() and kinds.has("mow") and kinds.has("dig") and kinds.has("trunk"),
		"the action button's label names what the button does (%s, kinds %s)" % [differ, kinds.keys()])


## A tap or a click on a cell works as the action button does in front, only at the cell:
## food first, even off a bush beside it, else the cell itself (the user's ask, 2026-11-11).
func _test_tap_choice() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	var berries := Vector3i(31, 2, 30)
	var twigs := Vector3i(29, 2, 30)
	w.add_bush(berries, Bushes.first(true))
	w.add_bush(twigs, Bushes.first(false))
	_check(actions.tap_choice(who, Vector3i(31, 1, 31)) == {"bush": berries},
		"a click on the ground beside a bush with berries picks the berries first")
	_check(actions.tap_choice(who, Vector3i(29, 1, 31)).is_empty(),
		"beside a bush with only branches the click works the cell it is aimed at")
	_check(actions.tap_choice(who, twigs) == {"bush": twigs}, "a click on that bush breaks its branches")
	var done := actions.dig_at(who, Vector3i(31, 1, 31), Vector3i.UP)
	_check(not done.is_empty() and w.get_cell(31, 1, 31) == Mat.DIRT
		and not actions.ripe(berries, Bushes.TYPES[Bushes.first(true)]), "and the click gathers them, not digs")
	who.item = "tools:wooden_shovel"
	_check(actions.tap_choice(who, Vector3i(31, 1, 31)).is_empty(), "a shovel digs where it is aimed")


## Plants (flowers, herbs, nettles) are picked before the fibre of bare grass, by the action
## button and by a tap (the user's ask, 2026-11-22).
func _test_plants_before_fibre() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	who.item = ""
	var bare: Array[Vector3i] = []
	var wild: Array[Vector3i] = []
	for z in range(0, 48):
		for x in range(0, 48):
			var c := Vector3i(x, 1, z)
			var plants := actions.in_season(Grass.plants_on(w, x, 1, z), c)
			if plants.any(func(id: String) -> bool: return id != Plants.TUFT):
				wild.append(c)
			elif actions._mow_gives(c) == ["resources:fiber"]:
				bare.append(c)
	_check(not wild.is_empty() and not bare.is_empty(), "the test meadow has plants and bare grass")
	_check(actions._mow_rank(wild[0]) < actions._mow_rank(bare[0]) or actions._mow_gives(wild[0]).size() > 0,
		"a cell with plants ranks above bare grass")
	var better := 0
	var checked := 0
	for c in wild:
		var gives := actions._mow_gives(c)
		if WorldActions._rank(gives) == WorldActions._rank(["resources:fiber"]):
			checked += 1
			if actions._mow_rank(c) < actions._mow_rank(bare[0]):
				better += 1
	_check(checked == better, "plants that give only fibre still rank above the fibre of bare grass")
	# A tap on a cell with plants on it works the cell, and a tap on bare grass beside seeds
	# still works the bare cell: round the cell only food is gone for.
	var tapped := actions.tap_choice(who, wild[0])
	_check(tapped.is_empty() or tapped.has("mow"), "a tap on a cell with plants cuts them")
	for c in wild:
		for o in [Vector2i(1, 0), Vector2i(0, 1)]:
			var at := Vector3i(c.x + o.x, 1, c.z + o.y)
			if at in bare and WorldActions._rank(actions._mow_gives(c)) > WorldActions.FOOD_RANK:
				who.position = (Vector3(c) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
				var choice := actions.tap_choice(who, at)
				_check(not choice.has("mow") or choice.mow.has(at), "a tap on bare grass beside seeds works that cell")
				return


## The mushrooms of a mushroom cave are picked by hand, winter or not (the floor is mycelium,
## which turns to earth when cut, and a roof keeps the season out).
func _test_cave_mushrooms() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.MYCELIUM)
			w.set_cell(x, 6, z, Mat.STONE)
	var actions := WorldActions.new(w, {"season": 3, "day": 0}, Rules.new())
	var who := Who.new()
	who.position = Vector3(30.5, 2.0, 30.5) * WorldData.CELL
	who.item = ""
	var glowing := Vector3i(-1, 0, 0)
	for z in 48:
		for x in 48:
			if Grass.plants_on(w, x, 1, z).has(Plants.GLOW):
				glowing = Vector3i(x, 1, z)
	_check(glowing.x >= 0, "a mushroom cave floor grows glowing mushrooms")
	if glowing.x < 0:
		return
	_check(Tools.mown(Mat.MYCELIUM) >= 0 and actions.can_mow(glowing, Tools.of("")), "bare hands can pick on mycelium")
	_check(actions.in_season([Plants.GLOW], glowing) == [Plants.GLOW], "a roof keeps winter off the mushrooms of a cave")
	who.position = (Vector3(glowing) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
	_check(actions.mow(who, [glowing] as Array[Vector3i]) and not w.drops.is_empty(), "the glowing mushrooms of a cave are gathered")


## Where snow lies (Clock.snow from SNOW_GATHER) bare hands gather a handful of it off
## any open ground instead of the grass's fibre, the grass left as it was; not under a
## roof, not with a tool, and not where too little snow lies.
func _test_snow_gathered() -> void:
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	w.set_cell(4, 4, 4, Mat.STONE)
	var clock := {"season": 3, "day": 0, "snow": 0.1}
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	who.position = Vector3(8.5, 2.0, 9.5) * WorldData.CELL
	who.item = ""
	var cell := Vector3i(8, 1, 8)
	var snow: String = Mat.RECORDS[Mat.of_role("snow", Mat.STONE)].item
	_check(snow != "" and actions.snow_gathered(cell) == "", "too little snow lies to gather")
	clock.snow = 0.6
	_check(actions.snow_gathered(cell) == snow and actions._mow_gives(cell) == [snow], "hands gather the snow lying")
	_check(actions.snow_gathered(Vector3i(4, 1, 4)) == "", "no snow lies under a roof")
	_check(actions.snow_gathered(cell, Tools.of("tools:wooden_shovel")) == "", "a tool does not gather it")
	var swing := actions.dig_at(who, cell, Vector3i.UP)
	var got := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			got += WorldActions.count(d) if d[0] == snow else 0
	_check(not swing.is_empty() and got >= 1 and w.get_cell(8, 1, 8) == Mat.GRASS, "a tap on snowy grass gives snow and leaves the grass")
	_check(actions.front_choice(who).has("mow") and actions.front_kind(who) == "mow", "the action button gathers snow too")
	# Hail lying is gathered as snow is while it lies, but not off a cell where a flower grows.
	clock.season = 1
	clock.snow = 0.0
	clock.hail_lies = 0.1
	var bare := Vector3i(10, 1, 10)
	w.set_cell(10, 1, 10, Mat.STONE)
	_check(actions.snow_gathered(bare) == "", "too little hail lies to gather")
	clock.hail_lies = 0.8
	_check(actions.snow_gathered(bare) == snow, "hands gather the hail lying")
	var picked := true
	for z in range(6, 20):
		for x in range(6, 20):
			var c := Vector3i(x, 1, z)
			var flower: bool = actions.in_season(Grass.plants_on(w, x, 1, z), c).any(func(id: String) -> bool: return id != Plants.TUFT)
			picked = picked and (actions.snow_gathered(c) == "") == flower
	_check(picked, "the hands still take the flowers standing in the hail")


## The rules of the hands run on the world model alone, with a stand-in for the one who
## acts: what the server will do.
func _test_world_actions() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var changed: Array[Vector3i] = []
	actions.cell_changed.connect(func(c: Vector3i) -> void: changed.append(c))
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.item = "tools:wooden_shovel"
	var swing := actions.dig_at(who, Vector3i(10, 1, 10), Vector3i.UP)
	var dirt := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			dirt += WorldActions.count(d) if d[0] == "resources:dirt" else 0
	_check(not swing.is_empty() and w.get_cell(10, 1, 10) == Mat.AIR and dirt >= 1 and changed.has(Vector3i(10, 1, 10)),
		"a shovel digs dirt, which falls on the ground")
	_check(actions.dig_at(who, Vector3i(10, 0, 10), Vector3i.UP).is_empty(), "the bottom level is not dug")
	# Free building (a playtest switch) only spares the bag's blocks: what is dug still
	# falls, to fly into the bag (it gave nothing, 2026-11-07, and looked like pickup broken).
	actions.rules.free_build = true
	var before := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			before += WorldActions.count(d) if d[0] == "resources:dirt" else 0
	actions.dig_at(who, Vector3i(9, 1, 10), Vector3i.UP)
	var after := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			after += WorldActions.count(d) if d[0] == "resources:dirt" else 0
	actions.rules.free_build = false
	_check(w.get_cell(9, 1, 10) == Mat.AIR and after > before, "with free building digging still gives what it digs")
	who.item = "tools:wooden_sword"
	_check(not actions.dig_at(who, Vector3i(11, 1, 10), Vector3i.UP).is_empty() and w.get_cell(11, 1, 10) == Mat.DIRT,
		"a sword swings at the ground it cannot dig")
	# Grass with something tall on it, within reach: a sword cuts what is tall and
	# bare hands the grass itself, in a swing of one cell (the scythe's is an arc).
	var tall := Vector3i(-1, -1, -1)
	for z in range(13, 16):
		for x in range(6, 16):
			w.set_cell(x, 1, z, Mat.GRASS)
			if tall.x < 0 and Grass.has_tall(w, Vector3i(x, 1, z)) and not actions.too_far(who, Vector3i(x, 1, z), Tools.HAND.reach):
				tall = Vector3i(x, 1, z)
	_check(tall.x >= 0 and not actions.dig_at(who, tall, Vector3i.UP).is_empty() and not Grass.has_tall(w, tall)
		and w.get_cell(tall.x, 1, tall.z) == Mat.GRASS, "a sword cuts the tall grass it is aimed at")
	who.item = ""
	_check(not actions.dig_at(who, tall, Vector3i.UP).is_empty() and w.get_cell(tall.x, 1, tall.z) == Mat.DIRT,
		"bare hands cut the grass down to the ground")
	who.item = "resources:stone"
	who.inventory.add("resources:stone", 3)
	var placed := actions.place_at(who, Vector3i(12, 2, 10), Vector3i.UP, 40)
	_check(placed.get("placed", 0) == 1 and w.get_cell(12, 2, 10) == Mat.STONE and who.inventory.count("resources:stone") == 2,
		"a block is placed from the bag")
	Growth.place(w, 15, 2, 23, Trees.first(Trees.BROAD))
	who.position = Vector3(13.5, 2.0, 23.5) * WorldData.CELL
	who.item = "tools:stone_axe"
	var logs := w.log_col(15, 23)
	var hits := 0
	while w.log_col(15, 23) == logs and hits < 50:
		actions.chop(who, actions.trunk_cell(who, Vector2i(15, 23)))
		hits += 1
	_check(hits > 1 and hits <= Trees.SPECIES[Trees.first(Trees.BROAD)].hits and not w.drops.is_empty(), "an oak falls after its hits")
	# Moss grows on bare stone in damp patches, where world.gdshader draws it: bare
	# hands pick it, and the stone stays.
	var rock := WorldData.new(8, Vector2i(96, 96))
	var mossy := Vector3i(-1, -1, -1)
	var dry := 0
	for z in 96:
		for x in 96:
			rock.set_cell(x, 1, z, Mat.STONE)
	for z in 96:
		for x in 96:
			if Grass.stone_moss(rock, x, 1, z):
				if mossy.x < 0:
					mossy = Vector3i(x, 1, z)
			else:
				dry += 1
	_check(mossy.x >= 0 and dry > 0, "some stone is mossy, some is not")
	var picker := WorldActions.new(rock, {"season": 1, "day": 0}, Rules.new())
	_check(picker.can_mow(mossy, Tools.of("")) and picker.picking(mossy) != "", "bare hands can pick moss off stone")
	_check(picker.mow(who, [mossy] as Array[Vector3i]) and rock.get_cell(mossy.x, mossy.y, mossy.z) == Mat.STONE
		and not Grass.stone_moss(rock, mossy.x, mossy.y, mossy.z) and not rock.drops.is_empty()
		and (rock.drops.values()[0][0][0] as String).ends_with("moss"), "picking it gives moss and leaves the stone bare")
	_check(not picker.can_mow(mossy, Tools.of("")), "and there is no more to pick there")


## A sword's blow held on at no one (the user's ask 2026-12-22, WorldActions.strong_blow): held its whole draw it cuts
## the tall grass of an arc before the body, not only the cell before it; held a moment, or not at all, it is a press;
## at a tree it chops it, as an axe of a part of its power (so it takes more blows than an axe).
func _test_strong_blow() -> void:
	var w := _flat(64)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Blade.new()
	who.item = "tools:wooden_sword"
	var sword := Items.get_item(who.item)
	for z in range(1, 63):
		for x in range(1, 63):
			w.set_cell(x, 1, z, Mat.GRASS)
	# A spot with three tall cells in a row across the way before the feet (the arc).
	var row := Vector3i(-1, -1, -1)
	for z in range(4, 40):
		for x in range(4, 60):
			if row.x < 0 and Grass.has_tall(w, Vector3i(x, 1, z)) and Grass.has_tall(w, Vector3i(x - 1, 1, z)) \
					and Grass.has_tall(w, Vector3i(x + 1, 1, z)):
				row = Vector3i(x, 1, z)
	_check(row.x >= 0, "a row of three tall cells grows somewhere")
	who.position = (Vector3(row.x, 2, row.z + 1) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	who.draw_from = INF
	_check(actions.strong_blow(who).is_empty(), "a blow not held on is no strong blow")
	who.draw_from = Time.get_ticks_msec() / 1000.0 - Tools.draw_time(sword) * 0.2
	_check(actions.strong_blow(who).is_empty() and not is_finite(who.draw_from) and Grass.has_tall(w, row),
		"held a moment, nor is it, and the draw is put down")
	who.draw_from = Time.get_ticks_msec() / 1000.0 - 60.0
	_check(not actions.strong_blow(who).is_empty() and not Grass.has_tall(w, row) and not Grass.has_tall(w, row + Vector3i.LEFT)
		and not Grass.has_tall(w, row + Vector3i.RIGHT) and w.get_cell(row.x, 1, row.z) == Mat.GRASS,
		"held its whole draw it cuts the tall grass of the arc and leaves the grass")
	# A tree before the body: the strong blows fell it, in more of them than a stone axe takes.
	var tree := Vector2i(40, 50)
	Growth.place(w, tree.x, 2, tree.y, Trees.first(Trees.BROAD))
	who.position = Vector3(tree.x + 0.5, 2.0, tree.y + 1.5) * WorldData.CELL
	var logs := w.log_col(tree.x, tree.y)
	var blows := 0
	while w.log_col(tree.x, tree.y) == logs and blows < 60:
		who.draw_from = Time.get_ticks_msec() / 1000.0 - 60.0
		if actions.strong_blow(who).is_empty():
			break
		blows += 1
	var hits: int = Trees.SPECIES[Trees.first(Trees.BROAD)].hits
	var axe := ceili(hits / float(Items.get_item("tools:stone_axe").power))
	_check(w.log_col(tree.x, tree.y) != logs and blows > axe, "strong blows fell a tree, in %d blows (a stone axe %d)" % [blows, axe])


## A Who that holds a blow on (ActionsFight.draw).
class Blade extends Who:
	var draw_from := INF


## Roads (decision 210; the user's picks of 2026-12-16: blocks of the build mode, flat in the
## ground): placed by hand they go nowhere; drawn as a blueprint each cell goes into the top
## of the ground under it, natural and in its slope, not on it; it takes neither stone nor
## ground a player built; a line of a hill follows it; the eraser takes the ghost off and
## marks a road laid to be taken up; it is walked on quicker than a trodden path, a boardwalk
## a little slower than paving; taken up, it gives its item back and leaves earth.
func _test_roads() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.set_natural(x, 1, z, true)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.item = "materials:paving"
	who.inventory.add("materials:paving", 5)
	var paving := Mat.index("materials:paving")
	var deck := Mat.index("materials:boardwalk")
	var spot := Vector3i(12, 2, 10)
	_check(not actions.can_place(who, spot, 40) and actions.place_at(who, spot, Vector3i.UP, 40).is_empty()
		and w.get_cell(12, 2, 10) == Mat.AIR, "a road is not put on the ground by hand")
	_check(plans.draw(actions, who, "line", spot, spot, 3) == 1 and plans.cells.get(Vector3i(12, 1, 10)) == "materials:paving",
		"a stroke on the ground's top draws the road's ghost into the ground under it, whatever the height")
	plans.build(actions, who)
	_check(w.get_cell(12, 1, 10) == paving and w.get_cell(12, 2, 10) == Mat.AIR and w.is_natural(12, 1, 10)
		and who.inventory.count("materials:paving") == 4 and plans.cells.is_empty(),
		"the action button lays the paving in place of the grass, keeping the ground natural, from the bag")
	_check(actions.lay_spot(who, spot, 40) == null and plans.draw(actions, who, "line", spot, spot, 1) == 0,
		"a road is not laid over a road")
	w.set_cell(14, 1, 10, Mat.STONE)
	w.set_natural(14, 1, 10, true)
	_check(actions.lay_spot(who, Vector3i(14, 2, 10), 40) == null, "nor into stone")
	w.set_material(15, 1, 10, Mat.DIRT)
	w.set_cell(15, 1, 11, Mat.DIRT)
	_check(actions.lay_spot(who, Vector3i(15, 2, 10), 40) == Vector3i(15, 1, 10)
		and actions.lay_spot(who, Vector3i(15, 2, 11), 40) == null, "bare earth takes one, ground a player built does not")
	_check(plans.draw(actions, who, "cube", Vector3i(9, 2, 14), Vector3i(11, 2, 15), 5) == 0 and plans.cells.is_empty(),
		"a road is no room")
	# A bump on the way: the line goes over it in the ground's top.
	w.set_cell(10, 2, 16, Mat.GRASS)
	w.set_natural(10, 2, 16, true)
	who.item = "materials:boardwalk"
	who.inventory.add("materials:boardwalk", 20)
	_check(plans.draw(actions, who, "line", Vector3i(9, 2, 16), Vector3i(11, 2, 16), 1) == 3
		and plans.cells.get(Vector3i(9, 1, 16)) == "materials:boardwalk" and plans.cells.get(Vector3i(10, 2, 16)) == "materials:boardwalk"
		and plans.cells.get(Vector3i(11, 1, 16)) == "materials:boardwalk", "a line of boardwalk follows the ground over a bump")
	_check(plans.draw(actions, who, "plane", Vector3i(9, 2, 13), Vector3i(11, 2, 14), 1) == 6, "a plane is a patch of it")
	for k in 12:
		plans.build(actions, who)
	var boards := 0
	for z in range(13, 17):
		for x in range(9, 12):
			for y in [1, 2]:
				boards += 1 if w.get_cell(x, y, z) == deck else 0
	_check(boards == 9 and plans.cells.is_empty() and who.inventory.count("materials:boardwalk") == 11,
		"the action button lays the whole of it")
	_check(plans.draw(actions, who, "plane", Vector3i(9, 2, 13), Vector3i(9, 2, 13), 1, 1, true) == 1
		and plans.cells.get(Vector3i(9, 1, 13)) == Plans.CUT, "the eraser over a road laid marks it to be taken up")
	plans.draw(actions, who, "line", Vector3i(20, 2, 20), Vector3i(22, 2, 20), 1)
	_check(plans.draw(actions, who, "line", Vector3i(20, 2, 20), Vector3i(22, 2, 20), 1, 1, true) == 3
		and not plans.cells.has(Vector3i(21, 1, 20)), "and takes a road's ghost off")
	# The ground under a ghost dug away since: the road goes on level over the hole, a block as any other there.
	plans.draw(actions, who, "line", Vector3i(9, 2, 9), Vector3i(11, 2, 9), 1)
	w.set_cell(10, 1, 9, Mat.AIR)
	for k in 3:
		plans.build(actions, who)
	_check(w.get_cell(10, 1, 9) == deck and not w.is_natural(10, 1, 9) and w.get_cell(9, 1, 9) == deck and w.is_natural(9, 1, 9),
		"a road's ghost left over a hole is built too")
	_check(Mat.paces[paving] > Mat.paces[deck] and Mat.paces[deck] > Mat.paces[Mat.index("resources:path")]
		and Mat.paces[Mat.index("resources:path")] > 1.0, "paving is quicker than a boardwalk, a boardwalk than a path")
	who.brush_index = 0
	who.item = "tools:stone_pickaxe"
	var dug := actions.dig_at(who, Vector3i(12, 1, 10), Vector3i.UP)
	var back := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			back += WorldActions.count(d) if d[0] == "materials:paving" else 0
	_check(not dug.is_empty() and w.get_cell(12, 1, 10) == Mat.DIRT and w.is_natural(12, 1, 10) and back == 1,
		"a pickaxe takes the paving up: the setts back, earth left in its place")


## Autumn's mushrooms (queue 2г item 10): porcini come up only in autumn, in a wave (Clock.autumn_wave) that rises
## place by place and goes at the season's end; honey fungus comes up against trunks, most by a stump (one log cell).
func _test_autumn_mushrooms() -> void:
	var porcini := Plants.BY_ID.keys().find("plants:porcini")
	_check(porcini >= 0 and Plants.BY_ID["plants:porcini"].get("autumn", false), "porcini are loaded, autumn's")
	_check(Clock.autumn_wave(Clock.AUTUMN - 1, 0.5) == 0.0 and Clock.autumn_wave(Clock.AUTUMN, 0.0) == 0.0
		and Clock.autumn_wave(Clock.AUTUMN, 0.5) == 1.0 and Clock.autumn_wave(Clock.AUTUMN, 1.0) == 0.0
		and Clock.autumn_wave(Clock.AUTUMN, 0.1) > 0.0 and Clock.autumn_wave(Clock.AUTUMN, 0.1) < 1.0,
		"autumn's wave rises from its first day, stands, and is gone by its end")
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	w.grows = func(_x: int, _z: int) -> int: return Grass.GROW_PLANT + porcini
	var clock := Clock.new()
	clock.season = 1
	var actions := WorldActions.new(w, clock, Rules.new())
	var cell := Vector3i(8, 1, 8)
	_check(Grass.plants_on(w, cell.x, cell.y, cell.z).has("plants:porcini") and actions.picking(cell) == "",
		"no porcini to pick in summer")
	clock.season = Clock.AUTUMN
	clock.season_clock = clock.season_days * 0.5
	_check(actions.picking(cell) != "", "in the middle of autumn porcini have come up")
	clock.season_clock = clock.season_days * 0.999
	_check(actions.picking(cell) == "", "by autumn's end they are gone")
	# Honey fungus against a trunk: the share by a stump (one log cell) is the bigger one.
	var honey: Array = Plants.AT_TRUNKS.filter(func(t: Array) -> bool:
		return Plants.custom_of(t[0]) == "plants:honey_fungus")
	_check(honey.size() == 1 and honey[0][3] > honey[0][2], "honey fungus comes up by trunks, more by stumps")
	var stumps := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			stumps.set_cell(x, 0, z, Mat.STONE)
			stumps.set_cell(x, 1, z, Mat.GRASS)
			stumps.chunk_at(x, z).biome[WorldData.col_of(x, z)] = preload("res://src/shared/content/biomes.gd").IDS.find("biomes:forest")
	var found := 0
	for k in 10:
		var col := Vector2i(4 + k * 4, 10)
		stumps.add_tree(col.x, col.y, maxi(0, Trees.index("plants:oak")))
		stumps.set_cell(col.x, 2, col.y, Mat.LOG)
	for k in 10:
		for d: Vector2i in Grass.SIDE_WAYS:
			var c := Vector2i(4 + k * 4, 10) + d
			var way := Grass.trunk_way(stumps, c.x, 1, c.y)
			_check(way == Vector3i(-d.x, -d.y, 1), "a cell beside a stump finds it, a stump")
			if Grass.plants_on(stumps, c.x, 1, c.y).has("plants:honey_fungus"):
				found += 1
	_check(found > 0, "honey fungus comes up by some stumps: %d of 40 cells" % found)


## Puffballs come up only after rain (Clock.shrooms): none to pick on a dry ground, all
## of them once grown. Picking one puffs its spores and redraws only its cell at once,
## and one stepped on is crushed: gone, spores out, the picture swims (Vitals.visions).
func _test_puffballs() -> void:
	var puffball := Plants.BY_ID.keys().find("plants:puffball")
	_check(puffball >= 0, "the puffball is loaded")
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	w.grows = func(_x: int, _z: int) -> int: return Grass.GROW_PLANT + puffball
	var clock := {"season": 1, "day": 0, "shrooms": 0.0}
	var actions := WorldActions.new(w, clock, Rules.new())
	var spores: Array[Vector3] = []
	var regrown: Array[Vector3i] = []
	var looks := [0]
	actions.spores.connect(func(at: Vector3) -> void: spores.append(at))
	actions.grass_changed.connect(func(c: Vector3i) -> void: regrown.append(c))
	actions.looks_changed.connect(func(_k: Vector2i) -> void: looks[0] += 1)
	var cell := Vector3i(8, 1, 8)
	_check(Grass.plants_on(w, cell.x, cell.y, cell.z).has("plants:puffball") and actions.picking(cell) == "",
		"no puffball is there to pick before the rain")
	clock.shrooms = 1.0
	_check(actions.picking(cell) != "", "after the rain puffballs have come up")
	_check(Clock.shroom_size(0.0, 3, 5) == 0.0 and Clock.shroom_size(1.0, 3, 5) == 1.0
		and Clock.shroom_size(0.5, 0, 0) > 0.0 and Clock.shroom_size(0.5, 1, 0) == 0.0,
		"some places come up sooner than others")
	var who := Who.new()
	who.position = Vector3(8.5, 2.0, 9.5) * WorldData.CELL
	_check(actions.mow(who, [cell] as Array[Vector3i]) and spores.size() == 1 and regrown.size() == 1 and regrown[0] == cell and looks[0] == 0
		and actions.picking(cell) == "", "a puffball picked puffs its spores and only its cell is drawn again")
	var walker := Survivor.new()
	walker.world = w
	walker.clock = Clock.new()
	walker.body = Body.new()
	walker.body.world = w
	walker.at = Vector3(12.5, 2.0, 12.5) * WorldData.CELL
	actions.tread(walker)
	_check(spores.size() == 2 and regrown.has(Vector3i(12, 1, 12)) and walker.vitals.spores > 0.0 and walker.vitals.visions == 0.0
		and walker.sources.spores == "plants:puffball"
		and not walker.said.is_empty() and actions.picking(Vector3i(12, 1, 12)) == "",
		"a puffball stepped on is crushed, and its spores make the picture swim")
	actions.tread(walker)
	_check(spores.size() == 2, "standing on the same cell crushes nothing more")


## Lava (Mat.burns) burns the body that steps on it and throws it back off, and a thing
## dropped on it burns up; a death's sack stays.
func _test_lava() -> void:
	var lava := Mat.index("resources:lava")
	_check(lava >= 0 and Mat.burns[lava] > 0.0 and Mat.lit[lava] == 1, "lava burns and casts light")
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	w.set_cell(20, 1, 20, lava)
	var walker := Survivor.new()
	walker.world = w
	walker.clock = Clock.new()
	walker.body = Body.new()
	walker.body.world = w
	walker.at = Vector3(16.5, 2.0, 16.5) * WorldData.CELL
	walker.update(0.5)
	_check(walker.vitals.health == Vitals.MAX, "ground beside no lava does not burn")
	walker.at = Vector3(20.5, 2.0, 20.4) * WorldData.CELL
	walker.update(0.1)
	_check(walker.vitals.health < Vitals.MAX and walker.vitals.hurt_by == "fire", "stepping on lava burns")
	_check(walker.body.shove.length() > 0.0, "and throws the body back")
	var hurt := walker.vitals.health
	walker.update(0.1)
	_check(walker.vitals.health >= hurt, "not again before BURN_PAUSE")
	w.add_drop("resources:branch", Vector3(20.5, 2.0, 20.5) * WorldData.CELL, 0.0)
	w.add_drop("resources:branch", Vector3(22.5, 2.0, 20.5) * WorldData.CELL, 0.0)
	var key := Vector2i(20 >> WorldData.SHIFT, 20 >> WorldData.SHIFT)
	_check(w.drops.get(key, []).size() == 1, "a thing dropped on lava burns up, beside it it lies")
	w.add_drop("resources:branch", Vector3(20.5, 2.0, 20.5) * WorldData.CELL, 0.0, 1, -1.0, {"name": "x"})
	_check(w.drops.get(key, []).size() == 2, "a death's sack on lava stays")


## The camp of a new world stands by the spawn even when its own spots are taken: a
## thing goes to the nearest free level spot, off the spawn and off the other thing;
## where none is near at the spawn's level, none is put.
func _test_start_camp() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var home := Vector3i(24, 2, 24)
	# Stone where the campfire and the chest would stand, water by the chest.
	for e: Dictionary in Starts.START.camp:
		for dz in 3:
			for dx in 3:
				w.set_cell(home.x + e.at[0] + dx - 1, 2, home.z + e.at[1] + dz - 1, Mat.STONE)
	w.set_cell(home.x + 6, 1, home.z + 2, Mat.WATER)
	var placed := Placed.new()
	placed.world = w
	placed.start_camp((Vector3(home) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
	var items := placed.things.map(func(e: Dictionary) -> String: return e.item)
	_check(items == Starts.START.camp.map(func(e: Dictionary) -> String: return e.item),
		"every thing of the camp is set down though its spot is taken: %s" % [items])
	for e: Dictionary in placed.things:
		var c: Vector3i = e.cell
		_check(c.y == 2 and maxi(absi(c.x - home.x), absi(c.z - home.z)) <= 12
			and (c.x > home.x + 1 or c.x + 1 < home.x - 1 or c.z > home.z + 1 or c.z + 1 < home.z - 1),
			"%s stands near the spawn on the ground, off the spawn: %s" % [e.item, c])
	var a: Vector3i = placed.things[0].cell
	var b: Vector3i = placed.things[1].cell
	_check(absi(a.x - b.x) >= 2 or absi(a.z - b.z) >= 2, "the two do not share cells")
	# A crown over every thing's own spot, and one south of it that the view looks
	# through: the camp goes under the open sky, in sight.
	w = WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	for e: Dictionary in Starts.START.camp:
		var cx: int = home.x + e.at[0]
		var cz: int = home.z + e.at[1]
		for dz in range(-2, 4):
			for dx in range(-2, 4):
				w.set_cell(cx + dx, 9, cz + dz, Mat.LEAVES)
				w.set_cell(cx + dx, 9, cz + dz + 7, Mat.LEAVES)
	placed = Placed.new()
	placed.world = w
	placed.start_camp((Vector3(home) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
	_check(placed.things.size() == Starts.START.camp.size(), "the camp is set down beside the crowns")
	for e: Dictionary in placed.things:
		var c: Vector3i = e.cell
		var hidden := false
		for dz in 2:
			for dx in 2:
				for dy in range(1, 20):
					hidden = hidden or w.get_cell(c.x + dx, c.y + dy, c.z + dz) != Mat.AIR \
						or w.get_cell(c.x + dx, c.y + dy, c.z + dz + dy) != Mat.AIR
		_check(not hidden and c.y == 2, "%s stands in sight, under no crown: %s" % [e.item, c])


## Furniture (decision 163, 7А): its size by its model, turned, no station; a stool rests
## a body by it, a barrel keeps food longer, a cupboard stores, a rug is walked over.
## A snowman (an item with `melts`) stands in frost as it is, melts in warm air stage
## by stage, is taken up only whole, keeps how far it has melted in a save, and once it
## has melted through it is gone and leaves its twigs, coal and carrot on its cell.
func _test_snowman_melts() -> void:
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var actions := WorldActions.new(w, {"season": 0, "day": 0}, Rules.new())
	placed.melted.connect(actions.leave_melted)
	var clock := Clock.new()
	var stages: Array[int] = []
	placed.melt_changed.connect(func(e: Dictionary) -> void: stages.append(Placed.melt_stage(e)))
	var e := placed.put("plants:snowman", Vector3i(8, 1, 8))
	_check(e.get("melt", -1.0) == 0.0 and Placed.size_of("plants:snowman") == 1, "a snowman stands whole on one cell")
	clock.air_pin = -5.0
	placed.melt(1.0, clock)
	_check(e.melt == 0.0 and stages.is_empty(), "in frost it does not melt")
	clock.air_pin = 25.0
	placed.melt(0.2, clock)
	_check(e.melt > 0.0 and e.melt < 1.0 and Placed.melt_stage(e) >= 1 and stages == [Placed.melt_stage(e)], "in warm air it melts a stage")
	var who := Who.new()
	who.position = Vector3(9.0, 1.0, 10.5) * WorldData.CELL
	_check(not placed.take_up(who, e) and placed.things.has(e), "one that has begun to melt is not taken up")
	var saved := Placed.record(e)
	var copy := Placed.new()
	copy.world = WorldData.new(40, Vector2i(24, 24))
	copy.from_list([saved])
	_check(copy.things.size() == 1 and absf(copy.things[0].melt - e.melt) < 0.002, "a save keeps how far it has melted")
	placed.melt(5.0, clock)
	var left := {}
	for key in w.drops:
		for d: Array in w.drops[key]:
			left[d[0]] = left.get(d[0], 0) + WorldActions.count(d)
	_check(not placed.things.has(e) and left.get("plants:carrot", 0) == 1 and left.get("resources:branch", 0) == 2
		and left.get("materials:charcoal", 0) == 1, "melted through it is gone, its twigs, coal and carrot left")


## The sources of the dyes: a fire that burns down leaves ash beside it (one the rain puts
## out leaves none), a find with `found.lands` comes out only in its biomes, and each of the
## twelve dyes is boiled of a source that comes about in the world.
func _test_dye_sources() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	placed.burnt_down.connect(actions.leave_ashes)
	var ash := func() -> int:
		var n := 0
		for key in w.drops:
			for d: Array in w.drops[key]:
				n += WorldActions.count(d) if d[0] == "plants:ash" else 0
		return n
	var fire := placed.put(Placed.CAMPFIRE, Vector3i(20, 2, 20))
	fire.fuel = 5.0
	placed.step(10.0)
	_check(not fire.lit and ash.call() == 2, "a campfire burnt down to its end leaves two portions of ash")
	var wet := placed.put(Placed.CAMPFIRE, Vector3i(30, 2, 30))
	for i in 7:
		placed.step(10.0, 1.0)
	_check(not wet.lit and wet.fuel > 0.0 and ash.call() == 2, "one the rain put out leaves none")
	var cell := Vector3i(5, 0, 5)
	w.chunk_at(5, 5).biome[WorldData.col_of(5, 5)] = Biomes.index("biomes:plateau")
	_check(actions.found_here("materials:chalk", cell) and actions.found_here("materials:ammonite", cell),
		"chalk is found in the stone of the plateau, an ammonite anywhere")
	w.chunk_at(5, 5).biome[WorldData.col_of(5, 5)] = Biomes.index("biomes:meadow")
	_check(not actions.found_here("materials:chalk", cell) and actions.found_here("materials:ammonite", cell),
		"but not in a meadow's")
	_check(Mat.RECORDS[Mat.STONE].finds.has("materials:chalk") and Mat.RECORDS[Mat.STONE].finds.has("materials:ammonite"),
		"the stone keeps the finds of both bundles")
	var high := Vector3i(5, w.sea_level + 1, 5)
	_check(actions.depth(cell) >= Items.get_item("materials:ammonite").found.below and actions.depth(high) == 0
		and not actions.found_here("materials:ammonite", high) and not actions.found_here("materials:fossil_bone", high)
		and actions.found_here("materials:fossil_bone", cell), "fossils come out only deep, never just under the grass")
	# Finds only in what the world grew, kept by the save (WorldData.is_natural): stone a
	# player put back is no new roll after a reload, when this session's _built is gone
	# (2026-12-03 audit SIM-110).
	var finds: Dictionary = Mat.RECORDS[Mat.STONE].finds
	Mat.RECORDS[Mat.STONE].finds = {"materials:ammonite": 1.0}
	w.set_natural(6, 0, 6, true)
	var who := Who.new()
	who.position = Vector3(6.5, 2.0, 7.5) * WorldData.CELL
	var found := func() -> int:
		var n := 0
		for key in w.drops:
			for d: Array in w.drops[key]:
				n += WorldActions.count(d) if d[0] == "materials:ammonite" else 0
		return n
	actions.dig(who, [Vector3i(7, 0, 7)] as Array[Vector3i], 1.0)
	var put_back: int = found.call()
	actions.dig(who, [Vector3i(6, 0, 6)] as Array[Vector3i], 1.0)
	Mat.RECORDS[Mat.STONE].finds = finds
	_check(put_back == 0 and found.call() == 1, "a find comes out of stone the world grew, not of stone put there: %d, %d" % [put_back, found.call()])
	var fossils := 0
	for id: String in Items.IDS:
		var it := Items.get_item(id)
		if it.fossil:
			fossils += 1 if it.found.below > 0 and Mat.RECORDS[Mat.STONE].finds.has(id) and Items.category(id) == "decor" else -100
	_check(fossils >= 3, "the fossils (a shell, a bone, a leaf) are dug deep in stone and set down as decor")
	_check(Content.records("guide").any(func(r: Dictionary) -> bool: return r.opens == "fossil"),
		"the first fossil opens an article of the knowledge book")
	_check(Plants.BY_ID["plants:madder"].root.has("plants:madder_root")
		and Plants.BY_ID["plants:nettle"].gives.has("plants:nettle_leaves"), "madder has a root to dig, nettle gives leaves")
	var dyes := {}
	for r: Dictionary in Crafting.RECIPES:
		if Items.is_dye(r.makes):
			dyes[r.makes] = true
	_check(dyes.size() == 17, "all seventeen dyes are boiled of something: %d" % dyes.size())


## Shellfish in the sand (Shellfish, backlog 2г.1): the wet sand a few cells from a lake breathes
## with a mussel now and then, the same for everyone all day; the cell right by the water (held by
## it, never dug) and dry sand far off never; a cell breathing gives its mussel when dug, one put
## back by a player does not.
func _test_shellfish() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	var sand := Mat.BEACH
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, sand if x < 24 else Mat.WATER)
			w.set_natural(x, 1, z, true)
	_check(Shellfish.edge(w, 23, 1, 10) == "" and Shellfish.edge(w, 21, 1, 10) == "fresh"
		and Shellfish.edge(w, 20, 1, 10) == "fresh" and Shellfish.edge(w, 12, 1, 10) == "",
		"the edge is the wet sand a few cells off a lake, not the cell by the water nor the dry sand far off")
	var days := 0
	var other := false
	for day in 1000:
		var got := Shellfish.at(w, 21, 1, 10, day)
		days += 1 if got == "animals:mussel" else 0
		other = other or (got != "" and got != "animals:mussel")
	var chance: float = Items.get_item("animals:mussel").burrows.share
	_check(not other and days > 1000 * chance * 0.3 and days < 1000 * chance * 2.5,
		"by a lake a pearl mussel breathes there now and then, never a sea clam: %d days of 1000" % days)
	var clock := Clock.new()
	var spot := Vector3i(-1, 0, 0)
	for d in 300:
		for z in range(2, 46):
			if spot.x < 0 and Shellfish.at(w, 21, 1, z, d) != "":
				spot = Vector3i(21, 1, z)
				clock.day = d
	_check(spot.x >= 0 and Shellfish.at(w, spot.x, spot.y, spot.z, clock.day) == Shellfish.at(w, spot.x, spot.y, spot.z, clock.day),
		"a cell breathing on a day is found, the same each time it is asked")
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	who.position = (Vector3(spot) + Vector3(0.5, 1.0, -1.5)) * WorldData.CELL
	var mussels := func() -> int:
		var n := 0
		for key in w.drops:
			for d: Array in w.drops[key]:
				n += WorldActions.count(d) if d[0] == "animals:mussel" else 0
		return n
	# The action button's one cell: the shellfish's cell before plain sand ahead of it in the order.
	var plain := Vector3i(spot.x, 1, spot.z + 1 if spot.z < 40 else spot.z - 1)
	while Shellfish.at(w, plain.x, plain.y, plain.z, clock.day) != "":
		plain.z -= 1
	var near: Array[Vector3i] = [plain, spot]
	var chosen := actions.dig_targets(who, near, who.tool(), 1)
	_check(chosen.size() == 1 and chosen[0] == spot, "the button digs the shellfish's cell before plain sand: %s" % [chosen])
	actions.dig(who, [spot] as Array[Vector3i], 1.0)
	var first: int = mussels.call()
	w.set_cell(spot.x, spot.y, spot.z, sand)
	w.set_natural(spot.x, spot.y, spot.z, false)
	_check(Shellfish.at(w, spot.x, spot.y, spot.z, clock.day) == "", "sand put back into the pit breathes no more")
	actions.dig(who, [spot] as Array[Vector3i], 1.0)
	_check(first >= 2 and first <= 3 and mussels.call() == first, "the cell breathing gives its 2–3 mussels when dug, sand put back none: %d, %d" % [first, mussels.call()])


## The message bottle (Treasure, backlog 2г item 29): opened in the bag it gives the empty
## bottle, a note with one of its texts and a piece of a map with a spot its `treasure_map`
## away; a spot is on dry land, never in the water; dug there with the map in the bag the
## traveller's chest comes up holding its 3–5 things and the map is spent, dug elsewhere
## nothing.
func _test_message_bottle() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in 20:
				w.set_cell(x, y, z, Mat.STONE)
			if x < 24:
				w.set_cell(x, 20, z, Mat.DIRT)
				w.set_natural(x, 20, z, true)
			else:
				w.set_cell(x, 20, z, Mat.WATER)
	var who := Who.new()
	who.position = Vector3(12.5, 21.0, 24.5) * WorldData.CELL
	who.inventory.add("resources:message_bottle", 1)
	# A sheet of notes now and then comes in the note's place (below): not this time.
	var bottle := Items.get_item("resources:message_bottle")
	var chance: float = bottle.opens.other_chance
	bottle.opens.other_chance = 0.0
	_check(Treasure.open(who, 0, w, null, null), "a bottle opens")
	bottle.opens.other_chance = chance
	var note := -1
	var map := -1
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s != null and s[0] == "resources:traveller_note":
			note = i
		elif s != null and s[0] == "resources:treasure_map":
			map = i
	_check(who.inventory.count("resources:message_bottle") == 0 and who.inventory.count("resources:glass_bottle") == 1
		and note >= 0 and map >= 0, "the bottle gives the empty bottle, a note and a piece of a map: %s" % [who.inventory.slots])
	var notes: Array = Items.get_item("resources:traveller_note").notes
	_check(note >= 0 and Inventory.text_of(who.inventory.slots[note]) in notes, "the note comes with one of its texts")
	var reach: Array = Items.get_item("resources:treasure_map").treasure_map
	var at = Treasure.spot_of(who.inventory.slots[map]) if map >= 0 else null
	var far := (Vector2(at) - Vector2(12, 24)).length() if at != null else -1.0
	_check(at != null and far >= reach[0] - 1 and far <= reach[1] + 1, "the map's spot is %s cells away: %s" % [reach, far])
	# On land half dry, half water: the spots are on the dry side, above the sea.
	var dry := true
	for k in 20:
		var spot := Treasure.spot(w, null, null, Vector2i(12, 24), [4, 10])
		dry = dry and spot.x < 24 and spot.x >= 0
	_check(dry, "a spot is on dry land the world grew, never in the water")
	_check(at != null and w.buried.get(at, "") == "resources:treasure_box", "opening the bottle buries the chest at the map's spot")
	# Dug at a chest buried: it comes up with its things into the digger's bag, a map of the spot is spent.
	w.buried.clear()
	var cell := Vector3i(10, 20, 20)
	w.buried[Vector2i(10, 20)] = "resources:treasure_box"
	who.inventory.slots[map] = Inventory.stack("resources:treasure_map", 1, 0, null, Inventory.NORMAL, "10,20")
	var actions := WorldActions.new(w, Clock.new(), Rules.new())
	actions.dig(who, [Vector3i(16, 20, 30)] as Array[Vector3i], 1.0)
	_check(who.inventory.count("resources:treasure_map") == 1 and who.inventory.count("resources:treasure_box") == 0,
		"dug away from the cross, nothing comes up and the map stays")
	actions.dig(who, [cell] as Array[Vector3i], 1.0)
	var box := -1
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s != null and s[0] == "resources:treasure_box":
			box = i
	var held = who.inventory.contents(box) if box >= 0 else null
	var things := 0
	if held is Dictionary:
		var inv := Inventory.new(4)
		inv.from_dict(held)
		for s in inv.slots:
			things += int(s[1]) if s != null else 0
	var count: Array = Items.get_item("resources:treasure_box").loot_count
	_check(box >= 0 and who.inventory.count("resources:treasure_map") == 0 and things >= count[0] and things <= count[1]
		and w.buried.is_empty(), "dug at the cross, the traveller's chest comes up with %d things (%s) and the map is spent" % [things, count])
	# Whoever digs first finds it, map or not (the user's pick 2026-12-17); once dug, never again.
	var other := Who.new()
	w.buried[Vector2i(5, 5)] = "resources:treasure_box"
	actions.dig(other, [Vector3i(6, 20, 5)] as Array[Vector3i], 1.0)
	actions.dig(other, [Vector3i(5, 20, 5)] as Array[Vector3i], 1.0)
	_check(other.inventory.count("resources:treasure_box") == 1, "one with no map digging there first finds the chest, once")
	var saved := Treasure.to_saved(w)
	w.buried[Vector2i(7, 9)] = "resources:treasure_box"
	saved = Treasure.to_saved(w)
	w.buried.clear()
	Treasure.from_saved(w, saved + [["x", 1, "y"], [1, 2]])
	_check(w.buried == {Vector2i(7, 9): "resources:treasure_box"}, "the chests buried are saved with the world, junk left out")
	# By the bottle's `opens.other_chance` a sheet of notes with a number comes in the note's place.
	var reader := Who.new()
	reader.position = who.position
	bottle.opens.other_chance = 1.0
	reader.inventory.add("resources:message_bottle", 1)
	Treasure.open(reader, 0, w, null, null)
	bottle.opens.other_chance = chance
	var sheet := -1
	for i in reader.inventory.slots.size():
		var s = reader.inventory.slots[i]
		if s != null and s[0] == "resources:sea_tune":
			sheet = i
	_check(sheet >= 0 and reader.inventory.count("resources:traveller_note") == 0 and reader.inventory.count("resources:treasure_map") == 1
		and Inventory.text_of(reader.inventory.slots[sheet]).is_valid_int() and Treasure.tune_of(reader.inventory.slots[sheet]) is Dictionary,
		"a sheet of notes with its number comes instead of the note, the map still in the bottle")

class Sailor extends Who:
	var id := 0
	var player_name := ""


## A bottle of one's own sent by sea (SeaPost, backlog 2о item 7): it goes only with one written note and at most one
## small thing, only by the sea; it sails its `sails_days` and washes up only in a storm, on the sand near another
## player, never near the one who threw it until its `sails_home_days` are past; opened it gives the note, the thing
## and the empty bottle; unpicked, the sea takes it back and it sails again; the bottles at sea are kept in the save.
func _test_sea_post() -> void:
	var w := WorldData.new(8, Vector2i(96, 32))
	w.sea_level = 2
	for z in 32:
		for x in 96:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.STONE)
			w.set_cell(x, 2, z, Mat.BEACH if x < 64 else Mat.WATER)
			if x >= 64:
				w.chunk_at(x, z).natural[(2 << WorldData.LAYER_SHIFT) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] \
					|= WorldData.SEA_WATER
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var far := 64 + SeaPost.OUT
	_check(SeaPost.lands(w, 30, 16) == null, "away from the sea a bottle has nowhere to land")
	_check(SeaPost.lands(w, 62, 16) == Vector2i(far, 16), "thrown from the shore it lands out at sea")
	for way: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT]:
		var c = SeaPost.lands(w, 64, 16, way)
		_check(c.x >= far - 1 and w.sea(c.x, 2, c.y), "from the surf too, whichever way they face: never back onto the shore nor along it (%s: %s)" % [way, c])
	_check(SeaPost.lands(w, 80, 16, Vector2(0.0, 1.0)) == Vector2i(80, 16 + SeaPost.OUT), "in the open sea the way they face")
	var clock := Clock.new()
	clock.world = w
	var actions := WorldActions.new(w, clock, Rules.new())
	var a := Sailor.new()
	a.id = 1
	a.player_name = "Anna"
	var b := Sailor.new()
	b.id = 2
	a.position = Vector3(30.5, 3.0, 16.5) * WorldData.CELL
	b.position = Vector3(50.5, 3.0, 16.5) * WorldData.CELL
	a.inventory.add("resources:post_bottle", 1)
	var bottle := 0
	var bag = a.inventory.open(bottle)
	a.inventory.add("tools:blank_note", 1)
	_check(Notes.write(a, 1, "Hello from the far shore"), "a note is written")
	a.inventory.add("animals:pearl", 1)
	_check(not SeaPost.cast(a, bottle, w, clock), "an empty bottle is not thrown")
	bag.slots[0] = a.inventory.slots[1]
	bag.slots[1] = Inventory.stack("resources:stone", 3)
	a.inventory.close(bottle, bag)
	_check(not SeaPost.cast(a, bottle, w, clock), "three stones do not go into a bottle")
	bag.slots[1] = a.inventory.slots[2]
	a.inventory.close(bottle, bag)
	_check(SeaPost.why_not(a.inventory.slots[bottle], a.inventory.contents(bottle)) == "", "a note and a pearl may go")
	# A written book parts what its writers wrote by the bottle's own marks (Books): it comes out as it went in.
	var item := Books.written_item()
	for parts: Array in [[{"by": 1, "author": "Anna", "text": "Sand and wind"}],
			[{"by": 1, "author": "Anna", "text": "Sand and wind"}, {"by": 2, "author": "Boris", "text": "and rain"}]]:
		var text := Books.make_parts(item, "", 1, "Anna", "The far shore", parts, "")
		var held := {"slots": [bag.slots[0], Inventory.stack(item, 1, 0, null, Inventory.NORMAL, text)]}
		var out := SeaPost.unseal(SeaPost.seal(held))
		_check(SeaPost.why_not(a.inventory.slots[bottle], held) == "" and not out.note.is_empty()
			and out.thing == [item, Inventory.NORMAL, text, 0], "a book of %d parts comes out of the bottle whole: %s" % [parts.size(), out.thing])
		# Sealed before the whetstone: the maker's name last, no numbers.
		out = SeaPost.unseal(SeaPost.seal({"slots": [bag.slots[0]]}) + SeaPost.GS + SeaPost.US.join(PackedStringArray([item, str(Inventory.NORMAL), text, ""])))
		_check(out.thing == [item, Inventory.NORMAL, text, 0], "and out of a bottle sealed before the whetstone: %s" % [out.thing])
	_check(SeaPost.why_not(a.inventory.slots[bottle], {"slots": [bag.slots[0], Inventory.stack(item, 1, 0, null, Inventory.NORMAL, "x".repeat(Inventory.TEXT_MOST))]}) != "",
		"a book too long for the bottle's text does not go")
	_check(not SeaPost.cast(a, bottle, w, clock) and w.sea_post.is_empty(), "away from the sea it is not thrown")
	a.position = Vector3(62.5, 3.0, 16.5) * WorldData.CELL
	_check(SeaPost.cast(a, bottle, w, clock) and w.sea_post.size() == 1 and a.inventory.count("resources:post_bottle") == 0,
		"by the sea the bottle goes and sails")
	a.position = Vector3(30.5, 3.0, 16.5) * WorldData.CELL
	var saved := SeaPost.to_saved(w)
	w.sea_post.clear()
	SeaPost.from_saved(w, JSON.parse_string(JSON.stringify(saved)))
	_check(w.sea_post.size() == 1, "the bottles at sea are kept in the save")
	var lying := func() -> Array:
		var out := []
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				if d[0] == "resources:sealed_bottle":
					out.append(d)
		return out
	clock.storm_wind = Storms.FULL
	_check(not SeaPost.step(w, clock, [a, b], actions), "it does not wash up before its days at sea")
	clock.day += 4
	clock.storm_wind = 0.0
	_check(not SeaPost.step(w, clock, [a, b], actions), "nor in a calm")
	clock.storm_wind = Storms.FULL
	_check(not SeaPost.step(w, clock, [a], actions), "nor near the one who threw it before its days to come back")
	_check(SeaPost.step(w, clock, [a, b], actions) and w.sea_post.is_empty(), "in a storm it washes up near another player")
	var found: Array = lying.call()
	_check(found.size() == 1 and Storms.shore(w, floori(found[0][1].x / WorldData.CELL), floori(found[0][1].z / WorldData.CELL))
		and found[0][1].distance_to(b.position) <= (SeaPost.FAR + 2) * WorldData.CELL, "on the sand by the sea near them")
	# Unpicked, the sea takes it back and it sails again.
	actions.expire_sacks(clock.now() + 30.0, [])
	_check(lying.call().is_empty() and w.sea_post.size() == 1 and int(w.sea_post[0].by) == 1, "unpicked, the sea takes it back to sail on")
	clock.day += 40
	a.position = b.position
	_check(SeaPost.step(w, clock, [a], actions), "alone in the world, its thrower gets it back after its days")
	found = lying.call()
	b.inventory.add(found[0][0], 1, 0, null, Inventory.NORMAL, str(found[0][3].text))
	_check(Treasure.open(b, 0, w, null, null), "a sealed bottle opens")
	var note := -1
	for i in b.inventory.slots.size():
		if b.inventory.slots[i] != null and Notes.is_note(b.inventory.slots[i][0]):
			note = i
	_check(note >= 0 and Notes.body_of(b.inventory.slots[note]) == "Hello from the far shore"
		and Notes.read(Inventory.text_of(b.inventory.slots[note])).author == "Anna" and b.inventory.count("animals:pearl") == 1
		and b.inventory.count("resources:glass_bottle") == 1 and b.inventory.count("resources:sealed_bottle") == 0,
		"opened, it gives the note signed by its writer, the pearl and the empty bottle: %s" % [b.inventory.slots])


## A treasure of one's own (OwnTreasure, backlog 2о item 8): a chest with things in it buried with a shovel turns into
## the map of the place, its grass left bare; saved and dug up by whoever comes first it holds what was put into it,
## food aged; the map is spent. Not empty, not without a shovel, not on stone, not beside another, not under a roof.
func _test_own_treasure() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in 20:
				w.set_cell(x, y, z, Mat.STONE)
			w.set_cell(x, 20, z, Mat.STONE if x < 8 else Mat.WATER if x > 40 else Mat.GRASS)
			w.set_natural(x, 20, z, true)
	var clock := Clock.new()
	clock.world = w
	var actions := WorldActions.new(w, clock, Rules.new())
	var a := Sailor.new()
	a.id = 1
	a.player_name = "Anna"
	a.position = Vector3(20.5, 21.0, 20.5) * WorldData.CELL
	a.inventory.add("tools:cache_box", 1)
	_check(actions.bury(a, 0).is_empty() and OwnTreasure.why_not(a, 0, w) == "[put_things_into_the_chest_first]", "an empty chest is not buried")
	var held := Inventory.new(6)
	held.add("animals:pearl", 2)
	held.add("plants:raspberry", 3)
	var box := Inventory.stack("tools:cache_box", 1, 0, held.to_dict())
	a.inventory.slots[0] = box.duplicate(true)
	_check(OwnTreasure.why_not(a, 0, w) == "[take_a_shovel_to_bury]", "nor without a shovel")
	a.inventory.add(Items.with_tool("shovel"), 1)
	a.position.x = 3.5 * WorldData.CELL
	_check(OwnTreasure.why_not(a, 0, w) == "[bury_in_open_ground]", "nor in stone")
	a.position = Vector3(20.5, 10.0, 20.5) * WorldData.CELL
	_check(OwnTreasure.why_not(a, 0, w) == "[bury_in_open_ground]", "nor under the ground")
	a.position.y = 21.0 * WorldData.CELL
	var done := actions.bury(a, 0)
	_check(done.has("swing") and w.buried.has(Vector2i(20, 20)) and a.inventory.count("tools:cache_box") == 0,
		"with a shovel on grass it goes into the ground: %s" % [done])
	_check(w.get_cell(20, 20, 20) == Mat.tread_to[Mat.GRASS] and w.wear_at(Vector2i(20, 20))[2] == Mat.IDS[Mat.GRASS],
		"the grass there is bare till it grows over")
	var map := Inventory.text_of(a.inventory.slots[0])
	var m := OwnTreasure.read(map)
	_check(a.inventory.slots[0][0] == "tools:cache_map" and Treasure.spot_of(a.inventory.slots[0]) == Vector2i(20, 20) and m.by == 1
		and m.author == "Anna" and Treasure.spots_in(a.inventory) == [[0, Vector2i(20, 20)]], "the map marks the spot and says whose it is")
	_check(m.sketch.length() == OwnTreasure.SIDE * OwnTreasure.SIDE and map.length() < Inventory.TEXT_MOST and "w" in m.sketch.to_lower()
		and "g" in m.sketch.to_lower() and "r" in m.sketch.to_lower(), "the place is drawn: water, grass and rock")
	_check(OwnTreasure.write(a, 0, "у воды") and OwnTreasure.read(Inventory.text_of(a.inventory.slots[0])).hint == "у воды", "the hint is written")
	a.inventory.add("tools:cache_box", 1, 0, held.to_dict())
	var second: int = a.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:cache_box")
	a.position.x = 21.5 * WorldData.CELL
	_check(OwnTreasure.why_not(a, second, w) == "[something_is_buried_here]", "not beside another")
	for k in OwnTreasure.OWN_MOST - 1:
		w.buried[Vector2i(100 + k * 9, 0)] = {"item": "tools:cache_box", "by": 1, "held": {}, "q": 50, "text": "", "day": 0.0}
	a.position.x = 30.5 * WorldData.CELL
	_check(OwnTreasure.why_not(a, second, w) == "[too_many_treasures_buried]", "no more than so many of one player")
	# Saved, its owner under another number, and loaded, junk left out.
	var meta: Dictionary = JSON.parse_string(JSON.stringify({"buried": Treasure.to_saved(w) + [[1, 2, "tools:cache_box", 1, "x", 1, "", 0]]}))
	OwnPlayer.renumber(meta, [1], 5)
	var n := w.buried.size()
	Treasure.from_saved(w, meta.buried)
	_check(w.buried.size() == n and w.buried[Vector2i(20, 20)].by == 5, "the chests are kept in the save with who buried them: %s" % [w.buried.size()])
	# Dug up by another with the map given to them.
	var b := Sailor.new()
	b.id = 2
	b.inventory.slots[0] = a.inventory.slots[0].duplicate(true)
	clock.day += 3
	actions.dig(b, [Vector3i(20, 20, 20)] as Array[Vector3i], 1.0)
	var got: int = b.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:cache_box")
	var found := Inventory.new(6)
	if got >= 0:
		found.from_dict(b.inventory.contents(got))
	_check(got >= 0 and found.count("animals:pearl") == 2 and found.count("plants:raspberry") == 3 and b.inventory.count("tools:cache_map") == 0
		and not w.buried.has(Vector2i(20, 20)), "whoever digs there first has the chest with all in it, the map spent: %s" % [b.inventory.slots])
	var berry: int = found.slots.find_custom(func(s) -> bool: return s != null and s[0] == "plants:raspberry")
	_check(berry >= 0 and Inventory.worn_of(found.slots[berry]) > 0, "food aged in the ground")


## How far the hands and the tools work (the user's picks 2026-12-28): the tapped cell or the trunk at the reach is worked
## and a cell past it is not; a tree is shaken by its trunk however wide its crown; a thing lying is taken within the hands'.
func _test_reaches() -> void:
	for on: Array in [["", Mat.DIRT, 4], ["tools:wooden_shovel", Mat.DIRT, 5], ["tools:stone_pickaxe", Mat.STONE, 5],
			["tools:stone_hoe", Mat.GRASS, 5], ["tools:stone_scythe", Mat.GRASS, 5], ["tools:stone_sickle", Mat.GRASS, 4]]:
		for past in 2:
			var w := _reach_land(on[1])
			var who := _reaching(on[0])
			var done := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new()).dig_at(who, Vector3i(9 + int(on[2]) + past, 1, 20), Vector3i.UP)
			# (The cells lie 1.5 under the body's middle, so the last one in reach is one nearer.)
			_check(done.has("work") == (past == 0), "%s works %d cells off, not %d: %s" % [on[0], on[2] - 1, on[2], done])
	for on: Array in [["", 3, true], ["", 5, false], ["tools:stone_axe", 2, true], ["tools:stone_axe", 4, false]]:
		var w := _reach_land(Mat.DIRT)
		var col := Vector2i(10 + int(on[1]), 20)
		Growth.place(w, col.x, 2, col.y, Trees.first(Trees.BROAD))
		var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
		var who := _reaching(on[0])
		_check(actions.dig_at(who, actions.trunk_cell(who, col), Vector3i.UP).has("work") == on[2], "a tree %d cells off, in hand: %s" % [on[1], on[0]])
	var far := _reach_land(Mat.DIRT)
	Growth.place(far, 20, 2, 20, Trees.first(Trees.BROAD))
	_check(not WorldActions.new(far, {"season": 1, "day": 0}, Rules.new()).gather(_reaching(""), {"tree": Vector2i(20, 20)}),
		"nor is one 5 m off gathered from")
	_check(Tools.blow_reach("") < Tools.blow_reach("tools:stone_sword") and Tools.blow_reach("tools:flint_knife") < Tools.blow_reach("tools:stone_sword"),
		"a fist and a knife strike nearer than a sword")


func _reach_land(top: int) -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in range(14, 27):
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, top)
	return w


func _reaching(item: String) -> Who:
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 20.5) * WorldData.CELL
	who.item = item
	return who
