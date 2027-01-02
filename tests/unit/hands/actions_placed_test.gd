extends "res://tests/unit/test_case.gd"
## Things placed on cells: placing, stairs, furnaces, lights, stations' flags, recipes' fields, furniture.

const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")


## One acting with a body, which walks into doors (Placed.walk_open).
class Walker extends Who:
	var body


func run() -> void:
	_test_placed()
	_test_stairs_placed()
	_test_search_reset()
	_test_furnaces()
	_test_bellows()
	_test_lights()
	_test_hung_lights()
	_test_hanging_basket()
	_test_moved_keeps()
	_test_seasonal_lights()
	_test_station_flags()
	_test_recipe_fields()
	_test_furniture()
	_test_spoil_walk()
	_test_winter_work()
	_test_cellar()
	_test_craft_from_chests()
	_test_craft_into_chests()
	_test_fuel_from_chests()
	_test_alone_station()
	_test_laid_into_furnaces()
	_test_put_in()
	_test_set_down_anew()
	_test_goes_into_bag()


## The kiln, the forge and the bloomery burn on fuel like a campfire (backlog 11): set down cold
## they make nothing; the kiln is lit for a branch, the forge only for charcoal (fire.hot); put
## out it is cold again, and its model's coals with it (VoxelModel.cold).
func _test_furnaces() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	var who := Who.new()
	var kiln := placed.put("tools:kiln", Vector3i(10, 1, 10))
	var forge := placed.put("tools:forge", Vector3i(20, 1, 10))
	_check(Placed.is_fire(kiln) and Placed.is_hearth(kiln) and not kiln.lit and not forge.lit
		and not placed.stations_near(Placed.center(kiln), 1.0).has("tools:kiln")
		and not placed.stations_near(Placed.center(forge), 1.0).has("tools:forge"),
		"a kiln and a forge are set down cold, and nothing is made at them")
	who.inventory.add("resources:branch", 2)
	_check(placed.light(who, kiln) and kiln.lit and placed.stations_near(Placed.center(kiln), 1.0).has("tools:kiln")
		and is_equal_approx(kiln.fuel, Items.fuel_time("resources:branch")), "the kiln is lit for a branch and fires then")
	_check(not placed.light(who, forge) and not forge.lit and who.inventory.count("resources:branch") == 1
		and not Items.feeds("resources:branch", "tools:forge") and Items.feeds("resources:branch", "tools:kiln"),
		"a forge is not lit for a branch")
	who.inventory.add("materials:charcoal", 2)
	_check(Placed.fuel_for(who.inventory) == "resources:branch" and Placed.fuel_for(who.inventory, "tools:forge") == "materials:charcoal",
		"a campfire takes the branch first, a forge the charcoal")
	_check(placed.light(who, forge) and forge.lit and placed.stations_near(Placed.center(forge), 1.0).has("tools:forge")
		and who.inventory.count("materials:charcoal") == 1, "it is lit for charcoal and smelts then")
	_check(placed.feed(who, forge) and is_equal_approx(forge.fuel, 2.0 * Items.fuel_time("materials:charcoal")),
		"and is fed charcoal")
	placed.step(forge.fuel + 1.0)
	_check(not forge.lit and not kiln.lit and not placed.stations_near(Placed.center(forge), 1.0).has("tools:forge"),
		"burnt down it is cold again")
	var m = VoxelProps.prop("forge")
	var cold = m.cold()
	var turns_cold: bool = not m.glowing.is_empty() and cold.voxels.size() == m.voxels.size()
	for p: Vector3i in m.glowing:
		turns_cold = turns_cold and cold.voxels[p].get_luminance() < 0.35 and m.voxels[p].r > 0.5
	_check(turns_cold,
		"the forge's coals glow while it burns and are cold soot when it is out")


## Bellows (an item's `blows`) set down beside a lit forge: what is made at it goes `bellows.pace` times
## faster for one standing by it, and its charcoal burns at `bellows.fuel` of the pace; set apart, nothing.
func _test_bellows() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	var who := Who.new()
	var forge := placed.put("tools:forge", Vector3i(20, 1, 10), {"fuel": 1000.0})
	who.position = Placed.center(forge) + Vector3(0.0, 0.0, 1.5)
	var shop := Workshop.new(who, placed, Rules.new())
	var bar := Crafting.get_recipe("tools:copper_bar")
	var bellows := Items.get_item("tools:bellows")
	var plain := shop.time_of(bar)
	_check(forge.lit and placed.blower_of(forge).is_empty() and shop.blow_of(bar) == 1.0, "a forge alone is not blown")
	var far := placed.put("tools:bellows", Vector3i(26, 1, 10))
	_check(not far.is_empty() and placed.blower_of(forge).is_empty(), "bellows set apart do not blow into it")
	placed.step(100.0)
	_check(is_equal_approx(forge.fuel, 900.0), "and its fuel burns at the plain pace")
	var by := placed.put("tools:bellows", Vector3i(22, 1, 10))
	_check(not by.is_empty() and placed.blower_of(forge).get("id", "") == "tools:bellows"
		and is_equal_approx(shop.blow_of(bar), bellows.bellows.pace) and is_equal_approx(shop.time_of(bar), plain / bellows.bellows.pace),
		"bellows beside it make what is smelted there faster")
	placed.step(100.0)
	_check(is_equal_approx(forge.fuel, 900.0 - 100.0 * bellows.bellows.fuel), "and its charcoal last longer")
	_check(shop.blow_of(Crafting.get_recipe("tools:bellows")) == 1.0, "a recipe at another station is not sped up")
	who.position = Placed.center(forge) + Vector3(0.0, 0.0, Workshop.REACH + 1.0)
	_check(shop.blow_of(bar) == 1.0, "nor at a forge out of reach")


## A mode left set by a ghost or move search that died half way (GAME-5) does not reach a real placement.
func _test_search_reset() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	placed._ghosts = RefCounted.new()
	placed._ghost_self = {"item": "tools:door"}
	placed._moving = {"item": "tools:door"}
	placed._swap_fences = true
	var found: Array = placed.put_spot(who, "tools:stool", Vector3i(10, 1, 11), 40)
	_check(found[0] != null and placed._ghosts == null and placed._ghost_self.is_empty() and placed._moving.is_empty()
		and not placed._swap_fences, "a real placement starts with no search mode left over from an earlier one")


func _test_stairs_placed() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:stairs", 3)
	_check(placed.put_from_bag(who, "tools:stairs", -1, 40), "stairs are set down from the bag")
	var first: Dictionary = placed.things[-1]
	_check(first.cell == Vector3i(10, 1, 11) and first.turn == 0 and w.blockers.get(first.cell) is Array
		and is_equal_approx(w.blocker_part(10, 1, 11, 0.0, 1.0, 0.6, 1.0), 0.5) and is_equal_approx(w.blocker_top(10, 1, 11), 1.0),
		"in the cell in front, rising away to the north: the near step half a cell, the far one whole: %s" % [first])
	who.position = Vector3(10.5, 2.0, 11.5) * WorldData.CELL
	_check(placed.put_from_bag(who, "tools:stairs", -1, 40) and placed.things[-1].cell == Vector3i(10, 2, 10),
		"standing on them, the next stairs go a level up over air")
	who.position = Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	who.facing = Vector2i(1, 0)
	_check(placed.put_from_bag(who, "tools:stairs", -1, 40) and placed.things[-1].turn == 1 and placed.things[-1].cell == Vector3i(21, 1, 20)
		and is_equal_approx(w.blocker_part(21, 1, 20, 0.0, 0.4, 0.0, 1.0), 0.5),
		"looking east, the stairs rise to the east, their low step to the west")
	_check(placed.take_up(who, placed.things[-1]) and not w.blockers.has(Vector3i(21, 1, 20)), "taken up, their cell is free")
	who.inventory.add("tools:chest", 1)
	_check(placed.put_from_bag(who, "tools:chest", -1, 40) and placed.things[-1].turn == 1
		and Placed.record(placed.things[-1]).turn == 1 and placed.cells_of(placed.things[-1]).size() == 4,
		"a chest set down looking east is turned to face west, and keeps its turn in the save")
	_check(placed.take_up(who, placed.things[-1]) and placed.put_from_bag(who, "tools:chest", -1, 40, 2) and placed.things[-1].turn == 2,
		"set down with the camera turned to look south, it faces the camera, not the player")
	_check(Placed.faces_view("tools:chest") and Placed.faces_view("tools:workbench") and not Placed.faces_view("tools:door")
		and not Placed.faces_view("tools:stairs") and not Placed.faces_view("tools:window"),
		"stations and chests face the camera, doors, windows and stairs the player")
	# A door in a gap two cells tall, set down looking north: shut, its leaf along the
	# north edge; a tap opens it to stand along the west edge, another shuts it.
	for y in range(1, 4):
		for x in [29, 31]:
			w.set_cell(x, y, 20, Mat.STONE)
	w.set_cell(30, 3, 20, Mat.STONE)
	who.facing = Vector2i(0, -1)
	who.position = Vector3(30.5, 1.0, 21.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	_check(placed.put_from_bag(who, "tools:door", -1, 40), "a door is set into a gap two cells tall")
	var door: Dictionary = placed.things[-1]
	_check(door.cell == Vector3i(30, 1, 20) and Placed.is_door(door) and not door.open
		and w.blocker_part(30, 1, 20, 0.0, 1.0, 0.4, 0.6) > 0.0 and w.blocker_part(30, 2, 20, 0.0, 1.0, 0.4, 0.6) > 0.0
		and is_equal_approx(w.blocker_part(30, 1, 20, 0.0, 1.0, 0.0, 0.3), 0.0)
		and is_equal_approx(w.blocker_part(30, 1, 20, 0.0, 1.0, 0.75, 1.0), 0.0),
		"shut, it closes the gap in the middle of the wall's depth, two cells high: %s" % [door])
	_check(not _walks_north(w, Vector3(30.5, 1.0, 21.5), 19.5), "shut, a body walking north stops at it")
	who.position = Vector3(30.5, 1.0, 20.5) * WorldData.CELL
	_check(placed.swing(who, door) and door.open and Placed.record(door).open and not w.blockers.has(door.cell),
		"a tap opens it even standing in the doorway: open, it is solid nowhere")
	_check(_walks_north(w, Vector3(30.5, 1.0, 20.5), 19.5) and _walks_north(w, Vector3(30.5, 1.0, 21.5), 19.5),
		"from the doorway and from before it, a body walks through")
	who.position = Vector3(30.5, 1.0, 20.5) * WorldData.CELL
	_check(placed.swing(who, door) and not door.open, "and shuts it again")
	# Walked into, a shut door opens by itself (Placed.walk_open, user 2026-11-27): the body
	# stops short at it, the server opens it and the body walks on through; where the land
	# keeps its doors from the one walking, or the point is far from them, it stays shut.
	var walker := Walker.new()
	walker.body = Body.new()
	walker.body.world = w
	walker.body.on_ground = true
	walker.body.move_input = Vector2(0.0, -1.0)
	var at := Vector3(30.5, 1.0, 21.5) * WorldData.CELL
	for i in 30:
		at = walker.body.step(at, 1.0 / 60.0, false)
	walker.position = at
	_check(walker.body.bumped.is_finite() and not door.open, "walking north, the body stops short at the shut door")
	placed.territory = _held(9, Vector2i(28, 18), Vector2i(33, 23))
	_check(not placed.walk_open(walker) and not door.open, "where the land keeps its doors from the walker, it stays shut")
	placed.territory = null
	walker.position = at + Vector3(0.0, 0.0, 4.0) * WorldData.CELL
	_check(not placed.walk_open(walker) and not door.open, "a point told far from the body opens nothing")
	walker.position = at
	_check(placed.walk_open(walker) and door.open and not w.blockers.has(door.cell), "walked into, it opens")
	_check(not placed.walk_open(walker) and door.open, "open, walking into it again changes nothing")
	_check(_walks_north(w, Vector3(30.5, 1.0, 21.5), 19.5), "and the body walks on through")
	who.position = Vector3(30.5, 1.0, 21.5) * WorldData.CELL
	_check(placed.swing(who, door) and not door.open, "a tap shuts it, and it stays shut until walked into again")
	# A wreath held in the hand is hung on the door at a tap, not swung (Placed.hang_wreath); the door
	# keeps it in the save, holds one, and gives it back with itself when taken up.
	who.inventory.add("tools:door_wreath", 1)
	who.item = "tools:door_wreath"
	_check(placed.swing(who, door) and who.inventory.count("tools:door_wreath") == 0, "a tap with a wreath in the hand hangs it on the door")
	door = placed.things.filter(func(t: Dictionary) -> bool: return t.cell == Vector3i(30, 1, 20))[0]
	_check(door.get("wreath", "") == "tools:door_wreath" and not door.open and Placed.record(door).get("wreath", "") == "tools:door_wreath",
		"the door is still shut, and its record keeps the wreath: %s" % [Placed.record(door)])
	who.inventory.add("tools:door_wreath", 1)
	_check(placed.swing(who, door) and door.open and who.inventory.count("tools:door_wreath") == 1, "with a wreath on it, a second one is not hung: the door opens")
	_check(placed.swing(who, door) and not door.open, "and shuts")
	who.item = ""
	who.inventory.add("tools:window", 1)
	who.position = Vector3(30.5, 1.0, 22.5) * WorldData.CELL
	_check(placed.put_from_bag(who, "tools:window", -1, 40) and placed.things[-1].cell != door.cell and Placed.is_part(placed.things[-1]),
		"a window is set down too, and taken up at a tap")
	# Taken up into a bag with one free slot, the door takes it and its wreath is laid at
	# the feet, not lost (GAME-6).
	who.inventory.remove("tools:door_wreath", 99)
	var inv = who.inventory
	var free_left := false
	for i in inv.slots.size():
		if inv.slots[i] == null:
			if free_left:
				inv.slots[i] = Inventory.stack("resources:dirt", 1)
			free_left = true
	who.laid.clear()
	who.position = Vector3(30.5, 1.0, 21.5) * WorldData.CELL
	_check(placed.take_up(who, door) and inv.count("tools:door") == 1 and inv.count("tools:door_wreath") == 0
		and who.laid == [["tools:door_wreath", 1]],
		"a door taken up into the last free slot leaves its wreath at the feet: %s" % [who.laid])


## The rules of placed things and crafting run without the client: a workbench put
## down from the bag is solid and lets a stone axe be made near it, and a campfire is
## solid, burns only the one in its very middle, is put out, lit again for a branch and
## destroyed.
func _test_placed() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:workbench", 1)
	_check(not placed.put_from_bag(who, "tools:workbench", -1, 1), "nothing is placed above the level cut")
	_check(placed.put_from_bag(who, "tools:workbench", -1, 40) and placed.things.size() == 1
		and who.inventory.count("tools:workbench") == 0, "a workbench is placed from the bag")
	var bench: Vector3i = placed.things[0].cell
	_check(bench.y == 2 and bench.z < 12 and w.blockers.has(bench), "in front of the one who placed it, and solid")
	var shop := Workshop.new(who, placed, Rules.new())
	var axe := Crafting.get_recipe("tools:stone_axe")
	for id in ["resources:flint", "materials:cord"]:
		who.inventory.add(id, 1)
	who.inventory.add("resources:branch", 2)
	_check(shop.start(axe) == 1, "a stone axe is started by the workbench")
	who.position = Vector3(40.5, 2.0, 40.5) * WorldData.CELL
	shop.update(axe.time + 1.0)
	_check(who.inventory.count("tools:stone_axe") == 0 and shop.waiting(), "away from the workbench the work waits")
	who.position = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	shop.update(axe.time + 1.0)
	_check(who.inventory.count("tools:stone_axe") == 1 and who.said.any(func(x: String) -> bool: return Lang.t(x) == "Done: Stone axe"), "near it the axe is made")
	for id in ["resources:flint", "materials:cord"]:
		who.inventory.add(id, 1)
	who.inventory.add("resources:branch", 2)
	var quick := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	_check(quick.start(axe) == 1, "another axe is started")
	quick.update(0.01)
	_check(who.inventory.count("tools:stone_axe") == 2, "with instant crafting it is made in a frame")
	placed.read_footprints()
	var fire := placed.put(Placed.CAMPFIRE, Vector3i(20, 2, 20))
	_check(placed.stations_near(Placed.center(fire), 1.0).has(Placed.CAMPFIRE), "a campfire that burns is a station")
	var cook := Survivor.new()
	cook.world = w
	cook.clock = Clock.new()
	cook.body = Body.new()
	cook.body.world = w
	cook.placed = placed
	cook.at = Vector3(18.0, 2.0, 21.0) * WorldData.CELL
	cook.update(0.5)
	_check(cook.vitals.health == Vitals.MAX, "standing away from a campfire does not burn")
	cook.body.move_input = Vector2(1.0, 0.0)
	var nearest := 0.0
	for i in 90:
		cook.at = cook.body.step(cook.at, 1.0 / 30.0, false)
		cook.update(1.0 / 30.0)
		nearest = maxf(nearest, cook.at.x / WorldData.CELL + Body.HALF_WIDTH)
	_check(nearest > 20.2 and nearest <= 20.5 + 0.001,
		"a campfire is solid in its middle only: walking into it stops at its logs, over its stones")
	_check(cook.vitals.health < Vitals.MAX and cook.vitals.hurt_by == "fire",
		"and walking into its logs burns: the flames are as big as what stops the body")
	cook.vitals.health = Vitals.MAX
	cook._burn_wait = 0.0
	cook.body.move_input = Vector2.ZERO
	cook.at = Vector3(22.5, 2.0, 20.5) * WorldData.CELL
	_check(not placed.burns(cook.at), "where one comes back by it (Character.find_home) does not burn")
	var mid: Vector3 = Placed.center(fire)
	cook.at = Vector3(mid.x + 1.05 * WorldData.CELL, 2.0 * WorldData.CELL, mid.z)
	_check(not placed.burns(cook.at), "nor standing on its stones a step off the logs")
	cook.at = Vector3(mid.x + 0.9 * WorldData.CELL, 3.0 * WorldData.CELL, mid.z)
	_check(placed.burns(cook.at), "standing over the edge of its logs burns")
	var hurt := cook.vitals.health
	cook.update(1.0 / 30.0)
	_check(cook.vitals.health < hurt and cook.vitals.hurt_by == "fire" and cook.body.shove.length() > 0.0,
		"a little, and throws the body back")
	placed.put_out(fire)
	_check(not placed.burns(cook.at) and w.blockers.has(fire.cell), "a campfire put out does not burn, and is still solid")
	_check(not fire.lit and not placed.light(who, fire), "a campfire put out needs a branch to burn again")
	who.inventory.add("resources:branch", 1)
	_check(placed.light(who, fire) and fire.lit and who.inventory.count("resources:branch") == 0, "it is lit for a branch")
	var rec := Items.get_item(Placed.CAMPFIRE)
	_check(is_equal_approx(fire.fuel, rec.fire.start + Items.fuel_time("resources:branch")),
		"a new campfire has fuel for a while, and the branch it was lit for burns on with it")
	who.inventory.add("resources:log", 1)
	who.inventory.add("resources:branch", 1)
	fire.fuel = 100.0
	_check(placed.feed(who, fire) and who.inventory.count("resources:branch") == 0
		and is_equal_approx(fire.fuel, 100.0 + Items.fuel_time("resources:branch")), "a fire is fed a branch before a log")
	_check(placed.feed(who, fire) and who.inventory.count("resources:log") == 0, "and a log when there is no branch")
	who.inventory.add("resources:branch", 1)
	fire.fuel = rec.fire.most - 10.0
	_check(not placed.feed(who, fire) and who.inventory.count("resources:branch") == 1, "a full one takes no more")
	var copy := Placed.new()
	copy.world = w
	copy.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	var saved: Dictionary = copy.at(fire.cell)
	_check(not saved.is_empty() and is_equal_approx(saved.fuel, fire.fuel), "what a fire has left is saved")
	fire.fuel = 15.0
	placed.step(10.0)
	_check(fire.lit and is_equal_approx(fire.fuel, 5.0), "a fire burns its fuel down")
	placed.step(10.0)
	_check(not fire.lit and fire.fuel == 0.0 and not placed.stations_near(Placed.center(fire), 1.0).has(Placed.CAMPFIRE),
		"and goes out once it has burned: no station then")
	_check(placed.light(who, fire) and is_equal_approx(fire.fuel, Items.fuel_time("resources:branch")), "lit again, it burns the new branch")
	for i in 12:
		placed.step(10.0, 0.5)
	_check(fire.lit and fire.wet == 0.0, "a light rain does not put it out")
	for i in 5:
		placed.step(10.0, 1.0)
	_check(fire.lit, "fifty seconds of a downpour do not put it out yet")
	placed.step(10.0, 1.0)
	_check(not fire.lit and fire.fuel > 0.0, "a minute of a downpour under the open sky does, and leaves its fuel")
	who.inventory.add("resources:branch", 1)
	placed.light(who, fire)
	var kept: float = fire.fuel
	placed.step(10.0, 0.0, Body.WIND_FELT)
	_check(is_equal_approx(fire.fuel, kept - 10.0), "a breeze does not fan it")
	placed.step(10.0, 0.0, Body.WIND_FULL)
	_check(is_equal_approx(fire.fuel, kept - 20.0 - 10.0 * Placed.WIND_BURN), "a gale in the open burns it faster")
	placed.step(10.0, 1.0, Body.WIND_FULL)
	_check(fire.lit and is_equal_approx(fire.wet, 10.0 * (1.0 + Placed.WIND_WET)), "and a downpour in a gale wets it faster")
	fire.wet = 0.0
	for z in range(fire.cell.z - 1, fire.cell.z + 3):
		for x in range(fire.cell.x - 1, fire.cell.x + 3):
			w.set_cell(x, 6, z, Mat.STONE)
	for i in 12:
		placed.step(10.0, 1.0)
	_check(fire.lit, "under a roof the rain does not reach it")
	placed.put_out(fire)
	_check(placed.destroy(fire) and not placed.things.has(fire), "and destroyed once it is out")


## A hanging basket (queue 2ад line 2) only hangs: from a ceiling or on a wall with a free cell under its own, never
## standing, from the bag or moved; it does not burn, and goes back into the bag.
func _test_hanging_basket() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 1, z, Mat.STONE)
	for x in range(6, 16):
		for y in range(2, 5):
			w.set_cell(x, y, 9, Mat.STONE)
		w.set_cell(x, 5, 10, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	var id := "plants:hanging_basket"
	who.give(id, 2)
	_check(Placed.is_light_item(id) and Placed.hangs_only(id) and not Placed.hangs_only("tools:lantern")
		and not Placed.hangs_only("tools:lantern_empty") and not Placed.hangs_on(id, Placed.HANG_NONE), "a basket only hangs")
	_check(not placed.put_light_from_bag(who, id, 40) and not placed.put_light_at(who, id, Vector3i(10, 2, 11), 40)
		and who.inventory.count(id) == 2, "it does not stand on the ground")
	_check(not placed.put_light_at(who, id, Vector3i(10, 2, 10), 40, 0, 1), "nor hang where the ground is right under it")
	var under := Vector3i(12, 4, 10)
	_check(placed.put_light_at(who, id, under, 40, 1, Placed.HANG_CEILING) and placed.put_light_at(who, id, Vector3i(9, 3, 10), 40, 0, 1),
		"it hangs from a ceiling and on a wall")
	var e: Dictionary = placed.light_at(under)
	_check(not placed.move(who, e, Vector3i(12, 2, 12), 1) and placed.light_at(under) == e, "moved to the open ground it stays")
	_check(placed.move(who, e, Vector3i(11, 4, 10), 1) and Placed.hang_of(placed.light_at(Vector3i(11, 4, 10))) == Placed.HANG_CEILING,
		"moved along its ceiling it hangs there")
	placed.step(100.0)
	e = placed.light_at(Vector3i(11, 4, 10))
	_check(float(e.burnt) == 0.0 and placed.take_light(who, e) and who.inventory.count(id) == 1 and who.burning.get(id, []).is_empty(),
		"it does not burn, and goes back into the bag")


## A light hung (backlog 2з item 4): a torch on a wall beside its cell, a lantern from a ceiling over it, only
## as its item's `light_hangs` lets it and with that wall or ceiling there; saved and moved as it hangs; with
## its wall or ceiling dug it falls and lies on the ground below as a thing to pick up.
func _test_hung_lights() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	# A wall along z = 9 three high and a ceiling over the row z = 10 at level 5.
	for x in range(6, 16):
		for y in range(2, 5):
			w.set_cell(x, y, 9, Mat.STONE)
		w.set_cell(x, 5, 10, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	var torch := "tools:torch"
	var lantern := "tools:lantern"
	var candle := "tools:candle"
	who.give(torch, 2)
	who.give(lantern, 2)
	who.give(candle, 1)
	var north := 1
	_check(Placed.hangs_on(torch, north) and not Placed.hangs_on(torch, Placed.HANG_CEILING)
		and Placed.hangs_on(lantern, Placed.HANG_CEILING) and Placed.hangs_on(lantern, north)
		and not Placed.hangs_on(candle, north) and Placed.hangs_on(candle, Placed.HANG_NONE), "which lights hang where")
	var on_wall := Vector3i(10, 3, 10)
	_check(placed.light_put_spot(who, torch, on_wall, 40, north) == on_wall
		and placed.light_put_spot(who, torch, on_wall, 40, 3) == null
		and placed.light_put_spot(who, candle, on_wall, 40, north) == null, "only by its wall, only what may hang there")
	_check(placed.put_light_at(who, torch, on_wall, 40, 0, north) and Placed.hang_of(placed.light_at(on_wall)) == north
		and who.inventory.count(torch) == 1, "a torch hangs on the wall a level over the floor")
	var under := Vector3i(12, 4, 10)
	_check(not placed.put_light_at(who, torch, under, 40, 0, Placed.HANG_CEILING) and who.inventory.count(torch) == 1,
		"a torch does not hang from a ceiling")
	_check(placed.put_light_at(who, lantern, under, 40, 0, Placed.HANG_CEILING)
		and Placed.hang_of(placed.light_at(under)) == Placed.HANG_CEILING, "a lantern hangs from the ceiling")
	_check(not placed.put_light_at(who, lantern, Vector3i(13, 3, 11), 40, 0, Placed.HANG_CEILING) and who.inventory.count(lantern) == 1,
		"not where no ceiling is over it")
	var copy := Placed.new()
	copy.world = w
	copy.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	_check(Placed.hang_of(copy.light_at(on_wall)) == north and Placed.hang_of(copy.light_at(under)) == Placed.HANG_CEILING,
		"saved as it hangs")
	var e: Dictionary = placed.light_at(on_wall)
	_check(placed.move(who, e, Vector3i(11, 3, 10), 0) and Placed.hang_of(placed.light_at(Vector3i(11, 3, 10))) == north,
		"moved along its wall, it still hangs")
	var dry := Items.burns_to(lantern)
	placed.put_light(dry, on_wall, 0.0, 0, north)
	who.give("materials:tar", 1)
	_check(placed.refuel_light(who, placed.light_at(on_wall)) and placed.light_at(on_wall).item == lantern
		and Placed.hang_of(placed.light_at(on_wall)) == north, "an empty lantern refilled on its wall hangs there still")
	placed.take_away(placed.light_at(on_wall))
	placed.step(1.0)
	_check(placed.lights.size() == 2, "it stays while its wall stands")
	# Only a chunk made whole is asked (one being generated reads air): these are.
	for z in range(0, 48, 16):
		for x in range(0, 48, 16):
			w.chunk_at(x, z).final = true
	w.set_cell(11, 3, 9, Mat.AIR)
	w.set_cell(12, 5, 10, Mat.AIR)
	var told := []
	placed.drops_changed.connect(func(key: Vector2i) -> void: told.append(key))
	placed.step(1.0)
	var lying := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			lying.append(d[0])
	_check(placed.lights.is_empty() and lying.count(torch) == 1 and lying.count(lantern) == 1,
		"its wall and ceiling dug, both fall to the ground as things to pick up")
	_check(told.size() == 2 and told[0] == WorldData.chunk_key(11, 10), "each is told of, so it is seen lying at once")


## A thing moved in the build mode keeps what is its own: the warmth in the stone of a soapstone stove and when it
## burned, how far a snowman has melted.
func _test_moved_keeps() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	placed.clock = Clock.new()
	placed.clock.ran = 500.0
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(16.5, 1.0, 13.5) * WorldData.CELL
	var stove := placed.put("tools:soapstone_stove", Vector3i(14, 1, 10), {"fuel": 0.0, "warm": 600.0, "lit_at": 100.0, "out_at": 400.0})
	_check(not stove.lit and stove.warm == 600.0 and placed.move(who, stove, Vector3i(16, 1, 10), 0), "a stove gone out, its stone warm, is moved")
	stove = placed.at(Vector3i(16, 1, 10))
	_check(stove.get("warm") == 600.0 and Placed.burned(stove) == [100.0, 400.0], "its stone is as warm there, and it burned when it did: %s" % [stove])
	var snowman := placed.put("plants:snowman", Vector3i(19, 1, 11), {"melt": 0.5})
	_check(placed.move(who, snowman, Vector3i(19, 1, 12), 0) and placed.at(Vector3i(19, 1, 12)).get("melt") == 0.5,
		"a snowman half melted is moved as it is")


## What a thing set down does goes by its item's flags, its class an open word (a mod of
## the test's own): a rack that serves the workbench makes the workbench's recipes and is
## set down only with a knife in the bag, a tool of a class the world does not know that
## works there as bare hands; a crate of four slots stores and is no station; tools are
## mended where the workbench's flag says, at the rack too. And what the checks say of
## flags out of place.
## A torch set down in front burns there what it has left and is gone; taken back, what it
## burned goes with it; it is saved with the things.
func _test_lights() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	var id := "tools:torch"
	var lasts := Items.burns(id)
	who.give(id, 2)
	who.burning[id] = [100.0]
	_check(Placed.is_light_item(id) and not Placed.is_light_item("tools:workbench"), "a torch is a light to set down")
	_check(not placed.put_light_from_bag(who, id, 1), "nothing is set down above the level cut")
	_check(placed.put_light_from_bag(who, id, 40) and placed.lights.size() == 1 and who.inventory.count(id) == 1
		and placed.things.is_empty(), "a torch is set down from the bag, apart from the things")
	var e: Dictionary = placed.lights[0]
	_check(e.cell == Vector3i(10, 2, 11) and is_equal_approx(e.burnt, 100.0) and who.burning[id].is_empty()
		and not w.blockers.has(e.cell), "on the cell in front, the burning one with what it burned, not solid")
	_check(placed.at(e.cell) == e and placed.light_spot(who, 40) == Vector3i(10, 2, 10), "found by its cell; the next goes farther")
	placed.step(10.0)
	_check(is_equal_approx(e.burnt, 110.0), "it burns where it stands")
	var from_cell: Vector3i = e.cell
	_check(placed.move(who, e, Vector3i(11, 2, 11), 0) and placed.lights.size() == 1 and placed.lights[0].cell == Vector3i(11, 2, 11)
		and is_equal_approx(placed.lights[0].burnt, 110.0) and placed.light_at(from_cell).is_empty(),
		"a light is moved a cell over, with what it burned")
	e = placed.lights[0]
	_check(not placed.move(who, e, Vector3i(40, 2, 11), 0) and placed.lights[0].cell == Vector3i(11, 2, 11),
		"not out of reach")
	_check(placed.move(who, e, e.cell, 0) and placed.lights[0].cell == Vector3i(11, 2, 11), "moved where it stands, it stays")
	_check(placed.move(who, e, from_cell, 0) and placed.lights[0].cell == from_cell, "and back")
	e = placed.lights[0]
	_check(placed.move(who, e, e.cell, 1) and placed.lights.size() == 1 and placed.lights[0].get("turn", 0) == 1
		and placed.lights[0].cell == from_cell and is_equal_approx(placed.lights[0].burnt, 110.0), "turned a quarter where it stands")
	_check(Placed.record(placed.lights[0]).get("turn", 0) == 1, "the turn is saved")
	e = placed.lights[0]
	var copy := Placed.new()
	copy.world = w
	copy.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	_check(copy.lights.size() == 1 and copy.lights[0].cell == e.cell and is_equal_approx(copy.lights[0].burnt, 110.0),
		"it is saved with the things")
	_check(placed.take_up(who, e) and placed.lights.is_empty() and who.inventory.count(id) == 2
		and who.burning[id] == [110.0], "taken back, it goes on burning from where it was")
	# Where the build mode's «Свет» tab carries it (put_light_at): that cell, or one a level off.
	_check(not placed.put_light_at(who, id, Vector3i(12, 2, 12), 1), "not above the level cut where carried")
	_check(placed.light_put_spot(who, id, Vector3i(12, 3, 12), 40) == Vector3i(12, 2, 12)
		and placed.light_put_spot(who, id, Vector3i(30, 2, 30), 40) == null, "the client finds the spot as the server will")
	_check(placed.put_light_at(who, id, Vector3i(12, 3, 12), 40, 2) and placed.light_at(Vector3i(12, 2, 12)).item == id
		and placed.light_at(Vector3i(12, 2, 12)).get("turn", 0) == 2 and who.inventory.count(id) == 1,
		"a torch is set down where carried, turned as held, the level over the ground taken a cell down")
	_check(not placed.put_light_at(who, id, Vector3i(30, 2, 30), 40) and who.inventory.count(id) == 1, "not out of reach")
	_check(placed.take_up(who, placed.light_at(Vector3i(12, 2, 12))) and who.inventory.count(id) == 2, "taken back")
	_check(placed.put_light_from_bag(who, id, 40), "set down again")
	placed.step(lasts)
	_check(placed.lights.is_empty() and who.inventory.count(id) == 1, "burned out, it is gone")
	var lantern := "tools:lantern"
	who.give(lantern, 1)
	_check(placed.put_light_from_bag(who, lantern, 40), "a lantern is set down")
	var cell: Vector3i = placed.lights[0].cell
	placed.step(Items.burns(lantern) + 1.0)
	_check(placed.lights.size() == 1 and placed.light_at(cell).item == "tools:lantern_empty", "burned out, it stands empty where it was")
	placed.step(Items.burns(lantern) * 2.0)
	_check(placed.light_at(cell).item == "tools:lantern_empty", "an empty one stays")
	_check(not placed.refuel_light(who, placed.light_at(cell)) and placed.light_at(cell).item == "tools:lantern_empty",
		"no refill without tar or fat")
	who.give("materials:tar", 1)
	_check(placed.refuel_light(who, placed.light_at(cell)) and placed.light_at(cell).item == lantern
		and is_equal_approx(placed.light_at(cell).burnt, 0.0) and who.inventory.count("materials:tar") == 0,
		"one tar refills it where it stands, lit anew")
	_check(not placed.refuel_light(who, placed.light_at(cell)), "a full one is not refilled")
	placed.step(Items.burns(lantern) + 1.0)
	_check(placed.take_up(who, placed.light_at(cell)) and who.inventory.count("tools:lantern_empty") == 1 and placed.lights.is_empty(),
		"an empty one is taken back into the bag")
	# The oil lamp burns down and is refilled the same way, with fat.
	var lamp := "tools:oil_lamp"
	who.give(lamp, 1)
	_check(placed.put_light_from_bag(who, lamp, 40), "an oil lamp is set down")
	var at: Vector3i = placed.lights[0].cell
	placed.step(Items.burns(lamp) + 1.0)
	_check(placed.light_at(at).item == "tools:oil_lamp_empty", "burned out, the oil lamp stands empty")
	who.give("animals:fat", 1)
	_check(placed.refuel_light(who, placed.light_at(at)) and placed.light_at(at).item == lamp and who.inventory.count("animals:fat") == 0,
		"one fat refills the oil lamp where it stands")
	placed.take_up(who, placed.light_at(at))
	# The mushroom lamp: a cold light (no flame), not put out by a downpour under the open sky, stands empty when its
	# mushrooms have faded, and is not refilled with lamp oil (fresh mushrooms fill it by a recipe).
	var glow := "tools:glow_lamp"
	_check(Items.cold_light(glow) is Color and not Items.flame(glow) and Items.flame(lamp)
		and Items.get_item(glow).get("scares", 0.0) == 0.0, "the mushroom lamp is a cold light, no flame, scaring nothing")
	who.give(glow, 1)
	_check(placed.put_light_from_bag(who, glow, 40), "a mushroom lamp is set down")
	at = placed.lights[0].cell
	placed.step(Items.burns(glow) * 0.5, 1.0, 1.0)
	_check(placed.light_at(at).item == glow, "a downpour and a gale leave it glowing")
	placed.step(Items.burns(glow))
	_check(placed.light_at(at).item == "tools:glow_lamp_empty", "faded, the mushroom lamp stands empty")
	who.give("animals:fat", 1)
	_check(not placed.refuel_light(who, placed.light_at(at)), "fat does not refill a mushroom lamp")


## The seasonal lights (backlog 2г item 6): a floating lantern goes only on open water, not on the ground, burns
## out and is gone, and goes out when its water freezes; a pumpkin lantern burned down stands an empty carved
## pumpkin that a tallow candle lights again, not lamp oil.
func _test_seasonal_lights() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			# Ground to the south, a pond a cell deep from z 10 north.
			w.set_cell(x, 1, z, Mat.WATER if z < 10 else Mat.DIRT)
	# Made whole (a chunk still generated is not asked of what stands under a light).
	for key in w.chunks:
		w.chunks[key].final = true
	var placed := Placed.new()
	placed.world = w
	var who := Survivor.new()
	who.world = w
	who.at = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	var boat := "tools:floating_lantern"
	_check(Placed.is_light_item(boat) and Items.get_item(boat).floats and Items.get_item(boat).glow_inside,
		"a floating lantern is a light that floats and glows inside")
	who.give(boat, 2)
	_check(not placed.put_light_from_bag(who, boat, 40) and placed.lights.is_empty(), "not on the ground in front")
	who.at = Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	_check(placed.put_light_from_bag(who, boat, 40) and placed.lights.size() == 1 and placed.lights[0].cell == Vector3i(10, 1, 9)
		and Placed.floats_light(placed.lights[0]), "on the water's top cell in front, from the bank")
	var e: Dictionary = placed.lights[0]
	placed.step(10.0)
	_check(placed.lights.size() == 1, "it floats there, burning")
	w.water_frozen = true
	placed.step(1.0)
	_check(placed.lights.is_empty(), "the water frozen under it, it goes out")
	w.water_frozen = false
	_check(placed.put_light_from_bag(who, boat, 40), "set down again")
	placed.step(Items.burns(boat) + 1.0)
	_check(placed.lights.is_empty(), "burned out, it is gone: nothing is left on the water")
	_check(placed.light_at(e.cell).is_empty(), "its cell is free")
	# The pumpkin lantern on the bank.
	var pumpkin := "plants:pumpkin_lantern"
	var empty := "plants:pumpkin_lantern_empty"
	who.at = Vector3(10.5, 2.0, 14.5) * WorldData.CELL
	who.give(pumpkin, 1)
	_check(placed.put_light_from_bag(who, pumpkin, 40), "a pumpkin lantern is set down on the ground")
	var at: Vector3i = placed.lights[0].cell
	placed.step(Items.burns(pumpkin) + 1.0)
	_check(placed.light_at(at).item == empty, "burned down, it stands an empty carved pumpkin")
	who.give("materials:tar", 1)
	who.give("animals:fat", 1)
	_check(not placed.refuel_light(who, placed.light_at(at)) and placed.light_at(at).item == empty, "tar or fat do not light it")
	who.give("tools:tallow_candle", 1)
	_check(placed.refuel_light(who, placed.light_at(at)) and placed.light_at(at).item == pumpkin
		and who.inventory.count("tools:tallow_candle") == 0 and who.inventory.count("materials:tar") == 1,
		"a tallow candle lights it again")
	placed.take_up(who, placed.light_at(at))
	_check(Crafting.get_recipe("plants:pumpkin_lantern").get("seasons", []) == ["autumn"]
		and Crafting.get_recipe("tools:floating_lantern").get("seasons", []) == ["summer"]
		and Crafting.get_recipe("plants:spruce_wreath").get("seasons", []) == ["winter"]
		and Crafting.get_recipe("plants:spruce_garland").get("seasons", []) == ["winter"], "each is made in its own season")


func _test_station_flags() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_k"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _k\ntitle: K\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- {id: knife, title: Knife, weight: 0.3, stack: 1, tool: knife}\n"
		+ "- {id: stone_knife, title: Stone knife, weight: 0.3, stack: 1, tool: knife}\n"
		+ "- {id: rack, title: Rack, weight: 4, stack: 1, prop: rack, serves: [tools:workbench], place_tool: knife}\n"
		+ "- {id: crate, title: Crate, weight: 4, stack: 1, prop: crate, storage: 4}\n"
		+ "- {id: odd, title: Odd, weight: 1, stack: 1, fire: true, tool: Big}\n"
		+ "- {id: shelf, title: Shelf, weight: 1, stack: 1, prop: shelf, serves: [crate], place_tool: saw}\n")
	_write_file(mod + "/data/recipes.yaml", "- {id: crate, title: Crate, makes: crate, needs: {resources:branch: 2}, at: crate}\n")
	Content.refresh()
	Mods.activate(Mods.all() + ["_k"])
	var said := "\n".join(Content.problems + Items.check() + Crafting.check())
	_check("_k:odd.tool: expected a lowercase word" in said and "`_k:odd`.fire.here: only a thing set down" in said
		and "`_k:shelf`.serves: `_k:crate` is no other station" in said and "`_k:shelf`.place_tool: no item is a `saw`" in said
		and "_k:crate.at: `_k:crate` is no station" in said,
		"a class is a lowercase word, flags are a thing's set down, a thing serves stations and is set down with a tool some item is; what stores is no station: %s" % said)
	_check(Tools.of("_k:knife") == Tools.HAND and Lang.t(Items.tool_title("knife")) == "knife" and Lang.t(Items.tool_title("axe")) == "axe"
		and Items.is_station("_k:rack") and not Items.is_station("_k:crate") and Items.most_storage() == 48,
		"a knife works in the world as bare hands; a class is named by the last word its items share")
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 12.5) * WorldData.CELL
	who.inventory.add("_k:rack", 1)
	_check(not placed.put_from_bag(who, "_k:rack", -1, 40) and placed.things.is_empty()
		and who.said.back() == "To place it you need a tool: knife", "a rack is set down only with a knife in the bag")
	who.inventory.add("_k:stone_knife", 1)
	_check(placed.put_from_bag(who, "_k:rack", -1, 40) and placed.things.size() == 1, "with a knife it is")
	var rack: Dictionary = placed.things[0]
	var near := placed.stations_near(Placed.center(rack), 1.0)
	_check(near.has("_k:rack") and near.has("tools:workbench") and rack.items == null and rack.lit,
		"a rack set down is a station and stands in for the workbench")
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	for id in ["resources:flint", "materials:cord"]:
		who.inventory.add(id, 1)
	who.inventory.add("resources:branch", 2)
	_check(shop.start(Crafting.get_recipe("tools:stone_axe")) == 1, "a stone axe is started at the rack")
	shop.update(0.01)
	_check(who.inventory.count("tools:stone_axe") == 1, "and made there")
	var crate := placed.put("_k:crate", Vector3i(20, 2, 20))
	_check(crate.items != null and crate.items.slots.size() == 4 and not placed.stations_near(Placed.center(crate), 1.0).has("_k:crate")
		and not Placed.is_fire(crate) and Placed.is_fire({"item": Placed.CAMPFIRE}), "a crate holds four slots and is no station; the campfire burns by its flag")
	who.inventory.wear_tool("tools:stone_axe", 100)
	var slot := -1
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == "tools:stone_axe":
			slot = i
	var by_rack := Lang.t(shop.why_not_repair(slot))
	who.position = Vector3(40.5, 2.0, 40.5) * WorldData.CELL
	_check(by_rack.begins_with("Missing") and Lang.t(shop.why_not_repair(slot)) == "Repaired at a station: Workbench",
		"tools are mended at a station that repairs (the workbench), or one that stands in for it: %s" % by_rack)
	Mods.activate(before)
	for f in ["data/items.yaml", "data/recipes.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and Items.check().is_empty(), "the full set loads clean again")


## The fields of a recipe beyond what it uses up (a mod of the test's own): its tools are
## classes, one of each in the bag, also while the job is worked on, not used up, worn by its
## `wear` an item made when wear is on (a mould of no `durability` never wears); its
## by-products come by their chance, decided by the job's serial; and what the checks say
## of a class that is no word and of wear with no tool.
func _test_recipe_fields() -> void:
	var before := Content.BUNDLES.duplicate()
	var mod := "res://content/_r"
	DirAccess.make_dir_recursive_absolute(mod + "/data")
	_write_file(mod + "/mod.yaml", "id: _r\ntitle: R\nversion: \"1\"\napi: 1\n")
	_write_file(mod + "/data/items.yaml", "- {id: knife, title: Knife, weight: 0.3, stack: 1, tool: knife, durability: 3}\n"
		+ "- {id: mould, title: Mould, weight: 1, stack: 1, tool: mould}\n- {id: chips, title: Chips, weight: 0.1, stack: 50, fuel: true}\n"
		+ "- {id: cup, title: Cup, weight: 0.2, stack: 10}\n")
	_write_file(mod + "/data/recipes.yaml", "- {id: cup, title: Cup, makes: cup, needs: {resources:branch: 1}, "
		+ "tools: [knife, mould], wear: 1, also: [{item: chips, count: 2}, {item: resources:fiber, chance: 0.5}], time: 1}\n"
		+ "- {id: chips, title: Chips, makes: chips, needs: {resources:branch: 1}, tools: [Saw], wear: 2}\n")
	Content.refresh()
	Mods.activate(Mods.all() + ["_r"])
	var said := "\n".join(Content.problems + Crafting.check())
	_check("_r:chips.tools: expected a lowercase word" in said and "_r:chips.wear: it needs no tool to wear" in said,
		"a class of tool is a lowercase word, and wear wants a tool: %s" % said)
	var cup := Crafting.get_recipe("_r:cup")
	var who := Who.new()
	var placed := Placed.new()
	placed.world = WorldData.new(4, Vector2i(16, 16))
	var shop := Workshop.new(who, placed, Rules.of({"tool_wear": true, "instant_craft": true}))
	who.inventory.add("resources:branch", 5)
	_check(Lang.t(shop.why_not(cup)) == "Needs a tool: knife", "a cup needs a knife in the bag: %s" % Lang.t(shop.why_not(cup)))
	who.inventory.add("_r:knife", 1)
	_check(Lang.t(shop.why_not(cup)) == "Needs a tool: " + Lang.t(Items.tool_title("mould")), "and a mould: %s" % Lang.t(shop.why_not(cup)))
	who.inventory.add("_r:mould", 1)
	_check(shop.why_not(cup) == "" and shop.start(cup, 3) == 3 and who.inventory.count("resources:branch") == 2
		and who.inventory.count("_r:mould") == 1, "three cups are queued: a branch each is used up, the mould is kept")
	who.inventory.remove("_r:mould", 1)
	shop.update(0.01)
	_check(who.inventory.count("_r:cup") == 0 and shop.waiting() and shop.waits_for(cup) == Items.tool_title("mould"),
		"without the mould in the bag the work waits for it")
	who.inventory.add("_r:mould", 1)
	shop.update(0.01)
	var knife := -1
	var mould := -1
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == "_r:knife":
			knife = i
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == "_r:mould":
			mould = i
	_check(who.inventory.count("_r:cup") == 1 and who.inventory.count("_r:chips") == 2 and knife >= 0 and who.inventory.worn(knife) == 1
		and mould >= 0 and who.inventory.worn(mould) == 0, "with it a cup is made with two chips, the knife wears by one and the mould not at all")
	shop.update(0.01)
	shop.update(0.01)
	_check(who.inventory.count("_r:cup") == 3 and who.inventory.count("_r:chips") == 6 and who.inventory.count("_r:knife") == 0
		and who.said.has("Broke: Knife"), "a knife that lasts three swings breaks with the third cup")
	var fiber := 0
	for n in 3:
		fiber += Crafting.outputs(cup, n).get("resources:fiber", 0)
	var hits := 0
	for n in 200:
		if Crafting.comes(cup, n, 1):
			hits += 1
	_check(who.inventory.count("resources:fiber") == fiber and hits > 80 and hits < 120 and Crafting.comes(cup, 0, 0),
		"a by-product of chance 0.5 comes with about half the jobs, decided by their serials (%d of 200); one of chance 1 with each" % hits)
	Mods.activate(before)
	for f in ["data/items.yaml", "data/recipes.yaml", "mod.yaml"]:
		DirAccess.remove_absolute(mod + "/" + f)
	DirAccess.remove_absolute(mod + "/data")
	DirAccess.remove_absolute(mod)
	Content.refresh()
	Mods.rescan()
	_check(Content.problems.is_empty() and Crafting.check().is_empty(), "the full set loads clean again")


func _test_furniture() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	for id in ["tools:table", "tools:stool", "tools:wooden_bed", "tools:cupboard", "tools:barrel", "tools:rug"]:
		_check(not Items.is_station(id), "%s is no station" % id)
	_check(Placed.size_of("tools:table") == 2 and Placed.size_of("tools:stool") == 1 and Placed.size_of("tools:cupboard") == 1
		and Placed.size_of("tools:rug") == 2 and Placed.size_of("tools:wooden_bed") == 2, "furniture takes the cells of its model")
	var stool := placed.put("tools:stool", Vector3i(10, 1, 10))
	_check(Placed.is_part(stool) and is_equal_approx(w.blocker_top(10, 1, 10), 0.5), "a stool is half a cell high, taken up at a tap")
	_check(placed.seat_near(Vector3(11.3, 1.0, 10.5) * WorldData.CELL) == 2.0 and placed.seat_near(Vector3(13.5, 1.0, 10.5) * WorldData.CELL) == 1.0,
		"by a stool the body rests twice as fast, a few cells off it does not")
	var v := Vitals.new()
	v.stamina = 10.0
	v.rest_rate = 2.0
	var calm := Vitals.new()
	calm.stamina = 10.0
	v.step(1.0, 0.0, false)
	calm.step(1.0, 0.0, false)
	_check(v.stamina - 10.0 > (calm.stamina - 10.0) * 1.9, "stamina comes back faster at the seat's rate")
	var rug := placed.put("tools:rug", Vector3i(20, 1, 20))
	_check(w.blocker_top(20, 1, 20) <= 0.2 and Placed.is_part(rug), "a rug lies flat, walked over")
	var cupboard := placed.put("tools:cupboard", Vector3i(30, 1, 30))
	_check(cupboard.items != null and cupboard.items.slots.size() == 24 and not Placed.is_part(cupboard)
		and w.blocker_top(30, 2, 30) > 0.5, "a cupboard two cells tall stores more than a chest")
	var barrel := placed.put("tools:barrel", Vector3i(34, 1, 30))
	var chest := placed.put("tools:chest", Vector3i(36, 1, 30))
	var food := ""
	for id in Items.IDS:
		if Items.get_item(id).get("spoils", 0.0) > 0.0:
			food = id
			break
	barrel.items.add(food, 1)
	chest.items.add(food, 1)
	placed.spoil(Items.get_item(food).spoils * 1.5, false)
	_check(barrel.items.count(food) == 1 and chest.items.count(food) == 0,
		"food in a barrel keeps when the same in a chest has gone off: %s" % food)
	_test_table_things(w, placed)
	_test_figurine_shelf(placed)


## What the chests hold spoils near a player every time (Placed.step_spoil), far from them a
## share at a time, each chest catching up the days since its last time (GAME-10).
func _test_spoil_walk() -> void:
	var w := _flat(128)
	var placed := _placed(w)
	var food := ""
	for id in Items.IDS:
		if Items.get_item(id).get("spoils", 0.0) > 0.0:
			food = id
			break
	var chests: Array = []
	for i in 8:
		var e := placed.put("tools:chest", Vector3i(100 + (i % 4) * 4, 1, 100 + (i / 4) * 4))
		e.items.add(food, 1)
		chests.append(e)
	var near := placed.put("tools:chest", Vector3i(4, 1, 4))
	near.items.add(food, 1)
	var who := Who.new()
	who.position = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
	var days: float = Items.get_item(food).spoils * 1.5
	placed.step_spoil(days, false, Placed.SPOIL_FAR / 9.0, [who])
	var left := chests.filter(func(e: Dictionary) -> bool: return e.items.count(food) == 1).size()
	_check(near.items.count(food) == 0 and left > 0 and left < chests.size(),
		"the chest near a player spoils at once, of the far ones only a share: %d of %d keep" % [left, chests.size()])
	placed.step_spoil(0.0, false, Placed.SPOIL_FAR, [who])
	_check(chests.all(func(e: Dictionary) -> bool: return e.items.count(food) == 0),
		"the far chests catch up the days gone by when their turn comes")


## Winter slows only what spoils (Inventory.WINTER_RATE): the work left at a station and what
## ferments go on at the full pace, by a player and far from everyone (Placed.step_spoil).
func _test_winter_work() -> void:
	var food := "animals:raw_meat"
	for by in [true, false]:
		var placed := _placed(_flat(48))
		var smoke := placed.put("animals:smokehouse", Vector3i(20, 1, 20), {"fuel": 1000.0})
		var barrel := placed.put("plants:fermenting_barrel", Vector3i(24, 1, 20))
		var chest := placed.put("tools:chest", Vector3i(20, 1, 24))
		var who := Who.new()
		who.position = Placed.center(smoke)
		smoke.items.lay_work(smoke.items.slots.find(null), ["animals:smoked_meat", 1], {"days": 2.0})
		barrel.items.add("plants:apple_juice", 1)
		chest.items.add(food, 1)
		var near: Array = [who] if by else []
		for i in 10:
			placed.step_spoil(0.1, true, Placed.SPOIL_FAR, near)
		_check(absf(smoke.items.brewing(0) - 0.5) < 0.02, "a day in winter, the smokehouse has done half of two: %.2f" % smoke.items.brewing(0))
		_check(absf(barrel.items.brewing(0) - 1.0 / Items.ferments("plants:apple_juice")) < 0.02, "and the barrel a day's share: %.2f" % barrel.items.brewing(0))
		var age := float(chest.items.slots[0][2]) / Inventory.ROTTEN
		_check(absf(age - Inventory.WINTER_RATE / Items.spoils(food)) < 0.02, "while meat in a chest spoils slower: %.2f" % age)


## A cellar (backlog 2g item 8): a chest in the open spoils at the full pace, under a roof at
## Inventory.ROOF_RATE, at the bottom of a pit covered by a hatch the colder the deeper
## (Placed.cellar_depth, keep_rate); a pit open to the sky keeps nothing; a cliff on one side
## or a house's built walls are no cellar.
func _test_cellar() -> void:
	var w := _flat(48)
	# Earth eight cells thick over the bottom (levels 1..8 wild), a pit dug down to level 1 in it.
	for z in range(4, 44):
		for x in range(4, 44):
			for y in range(1, 9):
				w.set_cell(x, y, z, Mat.DIRT)
				w.set_natural(x, y, z, true)
	var placed := _placed(w)
	var pit := Vector3i(20, 1, 20)
	for y in range(1, 9):
		w.set_cell(pit.x, y, pit.z, Mat.AIR)
	var chest := placed.put("tools:chest", pit)
	_check(not chest.is_empty() and placed.cellar_depth(pit) == Inventory.CELLAR_DEPTH and not placed.covered(pit)
		and is_equal_approx(placed.keep_rate(chest), 1.0), "a chest at the bottom of an open pit keeps food no longer")
	placed.put("tools:hatch", Vector3i(pit.x, 8, pit.z))
	_check(placed.covered(pit) and is_equal_approx(placed.keep_rate(chest), Inventory.DEEP_RATE),
		"closed by a hatch, a pit as deep as CELLAR_DEPTH keeps food at DEEP_RATE: %s" % placed.keep_rate(chest))
	# A shallow pit, two cells, under a roof of planks.
	var low := Vector3i(30, 7, 30)
	for y in range(7, 9):
		w.set_cell(low.x, y, low.z, Mat.AIR)
	w.set_cell(low.x, 10, low.z, Mat.STONE)
	var shallow := placed.put("tools:chest", low)
	var rate: float = placed.keep_rate(shallow)
	_check(placed.cellar_depth(low) == 2 and rate < Inventory.ROOF_RATE and rate > Inventory.DEEP_RATE,
		"a pit two cells deep keeps food a little longer than a roof alone: %s" % rate)
	var bin := placed.put("tools:cellar_bin", Vector3i(20, 9, 30))
	_check(not bin.is_empty() and is_equal_approx(placed.keep_rate(bin), Items.get_item("tools:cellar_bin").keeps),
		"a cellar bin in the open keeps food longer than a chest by its own `keeps`")
	# On the open ground under a roof (built walls round it are not earth).
	var flat := _flat(24)
	var home := _placed(flat)
	var spot := Vector3i(10, 1, 10)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for y in range(1, 4):
			flat.set_cell(spot.x + d.x, y, spot.z + d.y, Mat.STONE)
	flat.set_cell(spot.x, 4, spot.z, Mat.STONE)
	var house := home.put("tools:chest", spot)
	_check(home.cellar_depth(spot) == 0 and is_equal_approx(home.keep_rate(house), Inventory.ROOF_RATE),
		"a chest in a house keeps food at ROOF_RATE, built walls are no cellar")


## Things on a table (Placed.tap_top): held in the hand a tap sets one on the cell tapped, one a cell; the
## candlestick is lit and put out by a tap, another thing goes back into the bag; the table keeps them in its
## record (and the save), moved or turned, and gives them back taken up.
func _test_table_things(w: WorldData, placed: Placed) -> void:
	var table := placed.put("tools:table", Vector3i(10, 1, 20))
	_check(Placed.is_tabletop(table) and Placed.top_slots(table) == 4 and Placed.is_tabletop(placed.put("tools:stone_table", Vector3i(14, 1, 20)))
		and not Placed.is_tabletop(placed.at(Vector3i(10, 1, 10))), "a table and a stone table bear four things, a stool none")
	var who := Who.new()
	who.position = Vector3(12.5, 1.0, 21.5) * WorldData.CELL
	who.inventory.add("tools:table_jug", 1)
	who.inventory.add("tools:table_candle", 1)
	_check(not placed.tap_top(who, table, Vector3i(11, 1, 21)), "with nothing for a table in the hand, a tap on an empty place does nothing")
	who.item = "tools:table_jug"
	_check(placed.tap_top(who, table, Vector3i(11, 1, 21)) and who.inventory.count("tools:table_jug") == 0, "a tap sets the jug on the table")
	table = placed.at(Vector3i(10, 1, 20))
	var jug := Placed.top_slot_at(table, Vector3i(11, 1, 21))
	_check(jug == 3 and Placed.top_thing(table, jug) == "tools:table_jug" and Placed.record(table).get("top", []) == ["", "", "", "tools:table_jug"],
		"it stands on the south-east cell, kept in the table's record: %s" % [Placed.record(table)])
	_check(not placed.tap_top(who, table, Vector3i(12, 1, 21)), "a cell not the table's takes nothing")
	who.item = "tools:table_candle"
	_check(placed.tap_top(who, table, Vector3i(10, 1, 20)), "the candlestick is set on the north-west cell")
	table = placed.at(Vector3i(10, 1, 20))
	who.inventory.add("tools:table_candle", 1)
	_check(placed.tap_top(who, table, Vector3i(10, 1, 20)) and who.inventory.count("tools:table_candle") == 1, "a tap on it does not set a second one there")
	table = placed.at(Vector3i(10, 1, 20))
	_check(Placed.top_lit(table, 0) and Placed.record(table).get("top_lit", 0) == 1, "it lights the candle")
	who.item = ""
	_check(placed.tap_top(who, table, Vector3i(10, 1, 20)), "a tap puts it out")
	table = placed.at(Vector3i(10, 1, 20))
	_check(not Placed.top_lit(table, 0) and Placed.top_thing(table, 0) == "tools:table_candle", "out, it stays on the table")
	placed.tap_top(who, table, Vector3i(10, 1, 20))
	table = placed.at(Vector3i(10, 1, 20))
	# The save: put back from its record, the table bears the same and the candle is still lit.
	var copy := Placed.new()
	copy.world = WorldData.new(40, Vector2i(48, 48))
	copy.read_footprints()
	copy.from_list([Placed.record(table)])
	var back: Dictionary = copy.at(Vector3i(10, 1, 20))
	_check(back.get("top", []) == ["tools:table_candle", "", "", "tools:table_jug"] and Placed.top_lit(back, 0),
		"from the save the table bears the same, the candle lit: %s" % [back])
	copy.from_list([{"item": "tools:table", "cell": [20, 1, 20], "top": ["tools:table_jug", "tools:table", 5, "tools:nope", "x"], "top_lit": 255}])
	_check(copy.at(Vector3i(20, 1, 20)).get("top", []) == ["tools:table_jug", "", "", ""] and copy.at(Vector3i(20, 1, 20)).get("top_lit", 0) == 0,
		"a save's things not for a table, and lights of things that do not burn, are dropped")
	# Turned a quarter, the things turn with it: the jug's slot is now on another cell.
	who.position = Vector3(11.0, 1.0, 22.5) * WorldData.CELL
	_check(placed.move(who, table, table.cell, 1), "the table turns where it stands")
	table = placed.at(Vector3i(10, 1, 20))
	_check(table.get("top", []) == ["tools:table_candle", "", "", "tools:table_jug"] and Placed.top_lit(table, 0)
		and Placed.top_slot_at(table, Vector3i(10, 1, 21)) == 3, "it keeps its things, the jug now on the south-west cell: %s" % [table])
	_check(placed.tap_top(who, table, Vector3i(10, 1, 21)) and who.inventory.count("tools:table_jug") == 1, "a tap on the jug takes it back into the bag")
	table = placed.at(Vector3i(10, 1, 20))
	_check(placed.take_up(who, table) and who.inventory.count("tools:table") == 1 and who.inventory.count("tools:table_candle") == 2,
		"the table taken up gives back the candlestick on it")
	_test_table_wilt(placed)
	_test_table_rings(placed)
	_test_day_plate(placed)


## A singing bowl on a table rings with its own voice as anybody the land lets in touches it, not over and over, and stays there: it
## goes back into the bag with the table taken up.
func _test_table_rings(placed: Placed) -> void:
	var bowl := "tools:singing_bowl"
	var at := Vector3i(10, 1, 26)
	placed.put("tools:table", at)
	var who := Who.new()
	who.position = Vector3(12.5, 1.0, 27.5) * WorldData.CELL
	who.inventory.add(bowl, 1)
	who.item = bowl
	var rang := []
	var hears := func(e: Dictionary, _by: int, item: String) -> void: rang.append([e.cell, item])
	placed.rang.connect(hears)
	_check(placed.tap_top(who, placed.at(at), at, 10.0) and Placed.top_thing(placed.at(at), 0) == bowl and rang.is_empty(), "set on a table it is silent")
	who.item = ""
	_check(placed.tap_top(who, placed.at(at), at, 11.0) and rang == [[at, bowl]], "touched it rings: %s" % [rang])
	_check(not placed.tap_top(who, placed.at(at), at, 12.0) and rang.size() == 1, "not again while it sounds")
	_check(placed.tap_top(who, placed.at(at), at, 13.5) and rang.size() == 2 and Placed.top_thing(placed.at(at), 0) == bowl and who.inventory.count(bowl) == 0,
		"then again, and it stays on the table")
	placed.territory = _held(9, Vector2i(8, 24), Vector2i(14, 30))
	_check(not placed.tap_top(who, placed.at(at), at, 20.0) and rang.size() == 2, "in another's house it is not for strangers")
	placed.territory = null
	_check(placed.take_up(who, placed.at(at)) and who.inventory.count(bowl) == 1, "the table taken up gives it back")
	placed.rang.disconnect(hears)


## The plate of a shard of what fell from the sky says the day it did: written as it is made, kept in the bag, on a table, in both
## saves. Nothing but a number is taken for it.
func _test_day_plate(placed: Placed) -> void:
	var shard := "tools:sky_shard"
	var who := Survivor.new()
	who.at = Vector3(12.5, 1.0, 27.5) * WorldData.CELL
	who.clock = Clock.new()
	who.clock.calendar.last_fall = 41
	var shop := Workshop.new(who, placed, Rules.new())
	shop.finish({"recipe": Crafting.get_recipe(shard), "n": 1, "took": []}, 100)
	var i: int = who.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == shard)
	if i < 0:
		_check(false, "a shard is made")
		return
	_check(Placed.plate_day(shard, Inventory.text_of(who.inventory.slots[i])) == 41.0, "its plate says the day: %s" % [who.inventory.slots[i]])
	var bag := Inventory.new()
	bag.from_dict(JSON.parse_string(JSON.stringify(who.inventory.to_dict())))
	_check(bag.slots == who.inventory.slots, "the bag's save keeps it: %s" % [bag.slots[i]])
	_check(Inventory.read_text(shard, "[b]x") == "" and Inventory.read_text(shard, "1e9") == "" and Inventory.read_text(shard, "-4") == "0"
		and Placed.plate_day(shard, "") == -1.0 and Placed.plate_day("tools:table_jug", "41") == -1.0, "a plate holds a number of a day, nothing else has one")
	var at := Vector3i(10, 1, 26)
	placed.put("tools:table", at)
	who.hands = [shard, ""]
	_check(placed.tap_top(who, placed.at(at), at) and who.inventory.count(shard) == 0 and Placed.plate_text(placed.at(at), 0) == "41", "on a table it says the same")
	var copy := _placed(_flat(48))
	copy.from_list([JSON.parse_string(JSON.stringify(Placed.record(placed.at(at))))])
	_check(Placed.plate_text(copy.at(at), 0) == "41" and Placed.plate_text(copy.at(at), 1) == "", "and from the world's save: %s" % [Placed.record(copy.at(at))])
	who.hands = ["", ""]
	_check(placed.tap_top(who, placed.at(at), at) and Inventory.text_of(who.inventory.slots[who.inventory.slots.find_custom(func(s: Variant) -> bool:
		return s != null and s[0] == shard)]) == "41", "taken back it still does")
	who.hands = [shard, ""]
	placed.tap_top(who, placed.at(at), at)
	_check(placed.take_up(who, placed.at(at)) and who.inventory.slots.any(func(s: Variant) -> bool: return s != null and s[0] == shard and Inventory.text_of(s) == "41"),
		"and so with the table taken up")
	who.clock.calendar.last_fall = -1
	shop.finish({"recipe": Crafting.get_recipe(shard), "n": 1, "took": []}, 100)
	_check(who.inventory.slots.any(func(s: Variant) -> bool: return s != null and s[0] == shard and Inventory.text_of(s) == ""), "with no day known its plate is empty")


## What is done to a thing where it stands (dyed, written on, something set on it) sets it down anew (Placed._renew) and
## leaves the rest of it as it was: each thing there is, full, keeps its whole record; a chest dyed keeps what lies in
## it, a table its maker.
func _test_set_down_anew() -> void:
	var placed := _placed(_flat(48))
	var lost := []
	var full := 0
	for id: String in Items.IDS:
		var it := Items.get_item(id)
		if it.id != id or it.get("prop", "none") == "none" or Placed.is_light_item(id):
			continue
		var e := placed.put(id, Vector3i(20, 1, 20), {"by": 7, "turn": 1, "mark": "Аня", "quality": 90, "text": "plants:dye_red", "lit": false, "open": true,
			"fuel": 30.0, "water": 3.0, "honey": 0.5, "bloom": 0.5, "warm": 20.0, "wreath": "plants:spruce_wreath", "guest": 1,
			"top": ["tools:table_jug", "", "", "tools:table_candle"], "top_lit": 8, "stuck": ["tools:arrow"], "books": ["a", "b"],
			"cut": {Vector3i.ZERO: "core:stone"}})
		if e.items != null:
			e.items.add("resources:stone", 7)
			full += 1
		var was := JSON.stringify(Placed.record(e))
		placed.call("_renew", e)
		var now := JSON.stringify(Placed.record(placed.at(Vector3i(20, 1, 20))))
		if now != was:
			lost.append([id, was, now])
		placed.call("_forget", placed.at(Vector3i(20, 1, 20)))
	_check(full > 10 and lost.is_empty(), "set down anew, no thing forgets anything (%d that store): %s" % [full, lost.slice(0, 3)])
	var who := Who.new()
	who.position = Vector3(12.5, 1.0, 21.5) * WorldData.CELL
	for id: String in Items.IDS:
		if not Items.dyeable(id) or int(Items.get_item(id).get("storage", 0)) <= 0 or Items.get_item(id).id != id:
			continue
		var store := placed.put(id, Vector3i(14, 1, 21))
		store.items.add("resources:stone", 7)
		_check(placed.dye(who, store, "plants:dye_blue"), "%s is dyed where it stands" % id)
		store = placed.at(Vector3i(14, 1, 21))
		_check(store.items.count("resources:stone") == 7 and store.get("text", "") == "plants:dye_blue", "and keeps what lies in it: %s" % [Placed.record(store)])
		placed.call("_forget", store)
	var table := placed.put("tools:table", Vector3i(10, 1, 20), {"mark": "Аня", "by": 7, "text": "plants:dye_red"})
	who.inventory.add("tools:table_vase", 1)
	who.item = "tools:table_vase"
	_check(placed.tap_top(who, table, Vector3i(11, 1, 21)), "a vase is set on a table")
	placed.wilt(1.0)
	_check(placed.wilt(1000.0).size() == 1, "and wilts there")
	table = placed.at(Vector3i(10, 1, 20))
	_check("tools:wilted_vase" in table.top and table.get("mark", "") == "Аня" and table.get("by", 0) == 7 and table.get("text", "") == "plants:dye_red",
		"the table keeps its maker and its dye: %s" % [table])


## Everything set down that goes into the bag (Placed.goes_into_bag, what the card of a thing held offers by that word: ThingMenu)
## is taken up into it (take_up), the rest is not.
func _test_goes_into_bag() -> void:
	var placed := _placed(_flat(48))
	var goes := 0
	var stays := []
	var wrong := []
	for id: String in Items.IDS:
		var it := Items.get_item(id)
		var light := Placed.is_light_item(id)
		if it.id != id or it.get("prop", "none") == "none" and not light:
			continue
		var who := Who.new()
		who.position = Vector3(18.5, 1.0, 21.5) * WorldData.CELL
		var at := Vector3i(20, 1, 20)
		var e: Dictionary = placed.put_light(id, at) if light else placed.put(id, at, {"by": 7, "lit": false})
		var may := Placed.goes_into_bag(e)
		var taken := placed.take_up(who, e) and who.inventory.count(Placed.taken_down_as(id)) == 1
		if may != taken:
			wrong.append(id)
		if may:
			goes += 1
		else:
			stays.append(id)
		if not placed.at(at).is_empty():
			placed.take_away(placed.at(at))
	_check(goes > 100 and wrong.is_empty(), "what goes into the bag is taken into it (%d things), the rest is not: %s" % [goes, wrong])
	stays = stays.filter(func(id: String) -> bool: return not Items.get_item(id).get("lair", false) and not Items.get_item(id).get("wreck", false))
	_check("core:campfire" in stays and stays.size() < 6 and not Placed.goes_into_bag({}), "only a fire on the ground, a cross, a beast's home and a sunken boat stay: %s" % [stays])


## A vase of flowers wilts on a table by itself (Placed.wilt, its `wilts` and `wilts_to`): stamped when first seen,
## turned once its days are up, the day kept in the save; a jug never wilts.
func _test_table_wilt(placed: Placed) -> void:
	var vase := Items.get_item("tools:table_vase")
	_check(vase.get("wilts", 0.0) > 0.0 and vase.get("wilts_to", "") == "tools:wilted_vase", "the vase of flowers wilts: %s" % [vase])
	var table := placed.put("tools:table", Vector3i(30, 1, 20), {"top": ["tools:table_vase", "tools:table_jug", "", ""]})
	_check(placed.wilt(10.0).is_empty(), "first seen, the vase is only stamped")
	table = placed.at(Vector3i(30, 1, 20))
	_check(table.top_since[0] == 10.0 and table.top_since[1] < 0.0, "the vase stamped, the jug not: %s" % [table.top_since])
	var copy := Placed.new()
	copy.world = WorldData.new(40, Vector2i(48, 48))
	copy.read_footprints()
	copy.from_list([Placed.record(table)])
	_check(copy.at(Vector3i(30, 1, 20)).top_since[0] == 10.0, "the save keeps the day it was set: %s" % [Placed.record(table)])
	_check(placed.wilt(10.0 + vase.wilts - 0.1).is_empty(), "before its days are up it stays fresh")
	_check(placed.wilt(10.0 + vase.wilts).size() == 1, "its days up, the table changes")
	table = placed.at(Vector3i(30, 1, 20))
	_check(Placed.top_thing(table, 0) == "tools:wilted_vase" and Placed.top_thing(table, 1) == "tools:table_jug",
		"the vase has wilted, the jug is as it was: %s" % [table.top])
	_check(placed.wilt(100.0).is_empty() and Placed.top_thing(table, 0) == "tools:wilted_vase", "the wilted vase stays")
	var who := Who.new()
	who.position = Vector3(31.5, 1.0, 22.5) * WorldData.CELL
	_check(placed.tap_top(who, table, Vector3i(30, 1, 20)) and who.inventory.count("tools:pot") == 1
		and who.inventory.count("tools:wilted_vase") == 0, "taken off the table, the wilted vase gives back only its pot")



## The figurines' shelf (Placed.top_levels, top_slot_for): one cell bearing a thing on each of its three boards;
## a figurine in the hand goes on the lowest free one, an empty hand (or any on a full shelf) takes the highest
## back; the save keeps all three.
func _test_figurine_shelf(placed: Placed) -> void:
	_check(placed.at(Vector3i(36, 1, 44)).is_empty(), "the shelf's cell is free")
	var shelf := placed.put("tools:figurine_shelf", Vector3i(36, 1, 44))
	_check(Placed.is_tabletop(shelf) and Placed.top_levels("tools:figurine_shelf") == [1, 9, 17] and Placed.top_slots(shelf) == 3,
		"the shelf bears three things, one a board: %s" % [Placed.top_levels("tools:figurine_shelf")])
	var who := Who.new()
	who.position = Vector3(36.5, 1.0, 45.5) * WorldData.CELL
	who.inventory.add("tools:figurine_hare", 2)
	who.inventory.add("tools:figurine_bear", 2)
	who.item = "tools:figurine_hare"
	var c := Vector3i(36, 1, 44)
	_check(placed.tap_top(who, shelf, c) and placed.tap_top(who, placed.at(c), c), "two hares go on the shelf")
	who.item = "tools:figurine_bear"
	_check(placed.tap_top(who, placed.at(c), c), "a bear goes on the top board")
	shelf = placed.at(c)
	_check(shelf.get("top", []) == ["tools:figurine_hare", "tools:figurine_hare", "tools:figurine_bear"]
		and is_equal_approx(Placed.top_point(shelf, 2).y, (1 + 17 / 8.0) * WorldData.CELL),
		"lowest first, the bear on the top board: %s" % [shelf.get("top", [])])
	var copy := Placed.new()
	copy.world = WorldData.new(40, Vector2i(48, 48))
	copy.read_footprints()
	copy.from_list([Placed.record(shelf)])
	_check(copy.at(c).get("top", []) == shelf.top, "the save keeps all three")
	_check(placed.tap_top(who, shelf, c) and who.inventory.count("tools:figurine_bear") == 2
		and placed.at(c).get("top", []) == ["tools:figurine_hare", "tools:figurine_hare", ""],
		"on a full shelf a tap takes the highest back, a figurine in the hand or not")
	who.item = ""
	_check(placed.tap_top(who, placed.at(c), c) and who.inventory.count("tools:figurine_hare") == 1, "an empty hand takes the next")


## Crafting takes the materials from the bag and the chests near that may be opened
## (Workshop.stock, Placed.chests_near): the bag first, then the nearest chest; a chest
## beyond the hand's reach, or in someone's claim, gives nothing; a cancel gives them
## back into the bag.
func _test_craft_from_chests() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	placed.territory = _held(9, Vector2i(30, 0), Vector2i(47, 47))
	var who := Who.new()
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	placed.put("tools:workbench", Vector3i(19, 2, 21))
	var near := placed.put("tools:chest", Vector3i(22, 2, 20))
	var far := placed.put("tools:chest", Vector3i(20, 2, 40))
	var kept := placed.put("tools:chest", Vector3i(31, 2, 20))
	var shop := Workshop.new(who, placed, Rules.new())
	var axe := Crafting.get_recipe("tools:stone_axe")
	who.inventory.add("resources:flint", 1)
	near.items.add("materials:cord", 1)
	far.items.add("resources:branch", 2)
	kept.items.add("resources:branch", 2)
	_check(shop.stock().chests == [near.items], "only the chest within reach and not in someone's claim is crafted from")
	_check(shop.why_not(axe) != "" and shop.start(axe) == 0, "the branches far away or in a claim do not count")
	who.inventory.add("resources:branch", 1)
	near.items.add("resources:branch", 3)
	_check(Crafting.why_not(axe, who.inventory, {}) != "" and shop.why_not(axe) == "" and shop.start(axe) == 1,
		"what the bag lacks the chest near gives")
	_check(who.inventory.count("resources:branch") == 0 and who.inventory.count("resources:flint") == 0
		and near.items.count("resources:branch") == 2 and near.items.count("materials:cord") == 0
		and far.items.count("resources:branch") == 2 and kept.items.count("resources:branch") == 2,
		"the bag is spent first, then the chest, the others are left alone")
	shop.cancel(0)
	_check(who.inventory.count("resources:branch") == 2 and who.inventory.count("materials:cord") == 1
		and who.inventory.count("resources:flint") == 1, "a cancel gives it all back into the bag")
	# A box «для путников» (backlog 2о item 1): anyone opens it and crafts from it in another's claim, a chest beside
	# it stays the claim's.
	who.position = Vector3(30.5, 2.0, 20.5) * WorldData.CELL
	var box := placed.put("tools:travel_box", Vector3i(31, 2, 18))
	_check(not placed.may_open(who, kept) and placed.may_open(who, box)
		and shop.stock().chests.has(box.items) and not shop.stock().chests.has(kept.items),
		"a stranger opens and crafts from the box for travellers in another's claim, not from the chest beside it")


## What is made goes into the bag, and with the bag full into a chest near (Workshop._receive, decision 236): the
## nearest where such a thing lies first, then the nearest with room, only an ordinary chest (Items.is_chest) that may
## be opened; on the ground only when none has room. So do the materials of a craft cancelled.
func _test_craft_into_chests() -> void:
	var placed := _placed(_flat())
	placed.territory = _held(9, Vector2i(30, 0), Vector2i(47, 47))
	var who := Who.new()
	who.position = Vector3(26.5, 1.0, 20.5) * WorldData.CELL
	var chest := placed.put("tools:chest", Vector3i(26, 1, 23))
	var cupboard := placed.put("tools:cupboard", Vector3i(22, 1, 16))
	var others := [placed.put("tools:drying_rack", Vector3i(28, 1, 20)), placed.put("tools:travel_box", Vector3i(24, 1, 20)),
		placed.put("tools:trap", Vector3i(26, 1, 18)), placed.put("tools:chest", Vector3i(31, 1, 20))]
	var near := placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0), Workshop.CHEST_REACH, who)
	_check(near.has(chest) and near.has(cupboard) and near.has(others[0]) and near.has(others[1]) and near.has(others[2]) and not near.has(others[3])
		and placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0), Workshop.CHEST_REACH, who, true) == [chest, cupboard],
		"of all that stores near only the chest and the cupboard are ordinary chests, the nearest first")
	_check(["tools:chest", "tools:big_chest", "tools:cupboard", "tools:barrel", "tools:iron_safe", "tools:cellar_bin", "tools:brine_tub"].all(Items.is_chest)
		and not ["tools:drying_rack", "animals:smokehouse", "plants:compost_bin", "plants:fermenting_barrel", "plants:log_hive", "tools:trap",
			"tools:snare", "tools:fish_trap", "tools:crayfish_trap", "tools:travel_box", "tools:workbench", "tools:wicker_bag"].any(Items.is_chest),
		"a rack, a hive, a trap or the travellers' box is none, nor what stores nothing or is not set down")
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	var cord := "materials:cord"
	var recipe := Crafting.get_recipe(cord)
	var size := Items.stack_size(cord)
	# A full bag: one stack of fibre to make cords of, stone in every other slot.
	who.inventory.add("resources:fiber", 30)
	while who.inventory.add("resources:stone", 1) == 1:
		pass
	var mat := Crafting.get_recipe("tools:grass_mat")
	_check(who.inventory.room_for(cord) == 0 and not shop.knowledge.knows(mat), "the bag has no room for a cord, and none was ever in it")
	who.said.clear()
	_check(shop.start(recipe) == 1, "a cord is queued")
	shop.update(0.1)
	_check(chest.items.count(cord) == 1 and who.laid.is_empty() and who.inventory.count(cord) == 0
		and who.said.has("Laid in: Cord ×1 → Chest") and not who.said.has("The bag is full"),
		"with the bag full the cord goes into the nearest chest, and the player is told: %s" % [who.said])
	_check(shop.knowledge.knows(mat) and who.said.any(func(t: String) -> bool: return t.begins_with("New recipe")),
		"it counts as had: the recipes a cord opens are learned as from the bag")
	chest.items.remove(cord, 1)
	cupboard.items.add(cord, 1)
	shop.start(recipe)
	shop.update(0.1)
	_check(cupboard.items.count(cord) == 2 and chest.items.count(cord) == 0, "where such a thing lies it goes first, though farther")
	# The cupboard full, its stack of cords and its every other slot.
	cupboard.items.add(cord, size - 2)
	while cupboard.items.add("resources:stone", 1) == 1:
		pass
	shop.start(recipe)
	shop.update(0.1)
	_check(cupboard.items.count(cord) == size and chest.items.count(cord) == 1, "with no room there it goes into the nearest that has it")
	chest.items.remove(cord, 1)
	while chest.items.add("resources:stone", 1) == 1:
		pass
	who.said.clear()
	shop.start(recipe)
	_check(who.laid.is_empty(), "nothing lies on the ground yet")
	shop.update(0.1)
	_check(who.laid.size() == 1 and who.laid[0][0] == cord and who.said.has("The bag is full")
		and others.all(func(e: Dictionary) -> bool: return e.items.count(cord) == 0),
		"on the ground only when no chest has room; a rack, a trap, the travellers' box and another's chest get nothing: %s" % [who.laid])
	# The materials of a craft cancelled: the slot they came from was filled meanwhile.
	who.laid.clear()
	who.said.clear()
	chest.items.slots.fill(null)
	who.inventory.remove("resources:fiber", who.inventory.count("resources:fiber") - 3)
	_check(shop.start(recipe) == 1 and who.inventory.count("resources:fiber") == 0, "the last fibre is taken for a cord")
	while who.inventory.add("resources:stone", 1) == 1:
		pass
	shop.cancel(0)
	_check(chest.items.count("resources:fiber") == 3 and who.laid.is_empty() and who.said == ["Laid in: Fiber ×3 → Chest"],
		"the materials of a craft cancelled go the same way: %s %s" % [who.said, who.laid])


## A fire is lit and fed from the bag, and when it holds no fuel from the chests near that may be opened, as crafting
## takes (Placed.light, feed; decision 236): the shortest burning there, for a forge only charcoal.
func _test_fuel_from_chests() -> void:
	var placed := _placed(_flat())
	placed.territory = _held(9, Vector2i(30, 0), Vector2i(47, 47))
	var who := Who.new()
	who.position = Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	var fire := placed.put(Placed.CAMPFIRE, Vector3i(18, 1, 20))
	var forge := placed.put("tools:forge", Vector3i(18, 1, 23))
	var near := placed.put("tools:chest", Vector3i(22, 1, 20))
	var far := placed.put("tools:chest", Vector3i(20, 1, 40))
	var kept := placed.put("tools:chest", Vector3i(31, 1, 20))
	var branch := "resources:branch"
	var trunk := "resources:log"
	placed.put_out(fire)
	far.items.add(branch, 1)
	kept.items.add(branch, 1)
	_check(not placed.light(who, fire) and far.items.count(branch) == 1 and kept.items.count(branch) == 1,
		"a chest far away or in someone's claim lights no fire")
	near.items.add(trunk, 1)
	near.items.add(branch, 2)
	_check(placed.light(who, fire) and fire.lit and near.items.count(branch) == 1 and near.items.count(trunk) == 1,
		"with no fuel in the bag a fire is lit for a branch from the chest near")
	fire.fuel = 100.0
	who.inventory.add(trunk, 1)
	_check(placed.feed(who, fire) and who.inventory.count(trunk) == 0 and near.items.count(branch) == 1
		and is_equal_approx(fire.fuel, 100.0 + Items.fuel_time(trunk)), "the bag's own fuel burns first, a log before the chest's branch")
	fire.fuel = 100.0
	_check(placed.feed(who, fire) and near.items.count(branch) == 0 and near.items.count(trunk) == 1
		and is_equal_approx(fire.fuel, 100.0 + Items.fuel_time(branch)), "then the chest's, a branch before a log")
	_check(not placed.light(who, forge) and near.items.count(trunk) == 1, "a forge is not lit for the chest's log")
	near.items.add("materials:charcoal", 2)
	_check(placed.light(who, forge) and near.items.count("materials:charcoal") == 1 and placed.feed(who, forge)
		and near.items.count("materials:charcoal") == 0 and is_equal_approx(forge.fuel, 2.0 * Items.fuel_time("materials:charcoal")),
		"but for its charcoal, and is fed it")
	near.items.remove(trunk, 1)
	who.said.clear()
	_check(not placed.feed(who, fire) and who.said == ["Nothing to add: needs a branch, a log or other fuel"], "with none anywhere it is told: %s" % [who.said])


## A station that works by itself (Items.alone, Workshop.leave; decision of 2026-12-19): the
## work is left in its slots and goes on in game time with nobody by it; a fire's only while
## it burns; what is ready is taken like a chest's things; the work keeps through a save.
func _test_alone_station() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	var who := Who.new()
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	_check(Items.is_station("tools:drying_rack") and Items.alone("tools:drying_rack") > 0.0
		and Items.is_station("animals:smokehouse") and Items.alone("plants:compost_bin") > 0.0
		and Items.alone("tools:workbench") == 0.0 and not Items.is_station("tools:chest"),
		"a drying rack, a smokehouse and a compost bin are stations that work by themselves")
	var rack := placed.put("tools:drying_rack", Vector3i(19, 2, 21))
	var shop := Workshop.new(who, placed, Rules.new())
	var jerky := Crafting.get_recipe("animals:jerky")
	who.inventory.add("animals:raw_meat", 30)
	_check(rack.items != null and shop.stations().has("tools:drying_rack") and shop.why_not(jerky) == "",
		"a rack stores and is a station near: %s" % Lang.t(shop.why_not(jerky)))
	_check(shop.start(jerky, 3) == 3 and shop.queue.jobs.is_empty() and who.inventory.count("animals:raw_meat") == 27,
		"three jerkies are left at the rack, not queued: the meat is taken now")
	var at: int = rack.items.slots.find_custom(func(st) -> bool: return st != null)
	_check(at >= 0 and rack.items.works.has(at) and rack.items.slots[at][1] == 3 and rack.items.count("animals:jerky") == 0
		and rack.items.brewing(at) == 0.0, "they wait in one slot of the rack, not ready, not counted")
	_check(rack.items.take_slot(at, 1) == null and rack.items.move_slot(at, who.inventory) == 0
		and not rack.items.put_into(at, who.inventory, 10) and who.inventory.count("animals:jerky") == 0,
		"what is not ready is not taken out")
	rack.items.add("animals:jerky", 2)
	_check(rack.items.slots[at][1] == 3 and rack.items.count("animals:jerky") == 2, "a jerky put in by hand does not join the work")
	var days := shop.left_days(jerky, {}, 3)
	_check(days > 0.05 and days < shop.alone_days(jerky), "the work takes some game hours, less than a full slot's: %.2f days" % days)
	# The character walks far away: the work goes on.
	who.position = Vector3(5.5, 2.0, 5.5) * WorldData.CELL
	placed.spoil(days * 0.5, false)
	_check(rack.items.works.has(at) and absf(rack.items.brewing(at) - 0.5) < 0.05, "half the time on, half done: %.2f" % rack.items.brewing(at))
	# A save in the middle keeps the work and how far it went.
	var again := Inventory.new(rack.items.slots.size())
	again.from_dict(JSON.parse_string(JSON.stringify(rack.items.to_dict())))
	_check(again.works.has(at) and absf(again.brewing(at) - 0.5) < 0.05, "a save keeps the work and its way")
	placed.spoil(days * 0.6, false)
	_check(rack.items.works.is_empty() and rack.items.count("animals:jerky") == 5, "the rest of the time on, the jerkies are ready")
	_check(rack.items.move_slot(at, who.inventory) == 3 and who.inventory.count("animals:jerky") == 3, "and taken like a chest's")
	# A full rack takes no more work.
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	for i in rack.items.slots.size():
		if rack.items.slots[i] == null:
			rack.items.lay_work(i, ["animals:raw_meat", 1], {"days": 1.0})
	_check(shop.why_not(jerky) != "" and shop.start(jerky) == 0, "a rack with no slot free takes no work: %s" % Lang.t(shop.why_not(jerky)))
	# A smokehouse smokes only while it burns.
	var smoke := placed.put("animals:smokehouse", Vector3i(22, 2, 19))
	smoke.items.lay_work(0, ["animals:smoked_meat", 2], {"days": 0.1})
	smoke.lit = false
	placed.spoil(0.2, false)
	_check(smoke.items.works.size() == 1 and smoke.items.count("animals:smoked_meat") == 0, "a cold smokehouse smokes nothing")
	smoke.lit = true
	placed.spoil(0.2, false)
	_check(smoke.items.works.is_empty() and smoke.items.count("animals:smoked_meat") == 2, "lit, it smokes")


## A kiln, a forge and a bloomery work by themselves as a drying rack does (an item's `alone`; decision 273): what is
## asked for in the craft tab is laid into their slots and goes on while they burn, whatever the season, faster with
## bellows, and nobody stands by it.
func _test_laid_into_furnaces() -> void:
	var w := _flat(48)
	var placed := _placed(w)
	var who := Who.new()
	var brick := Crafting.get_recipe("tools:brick")
	_check(["tools:kiln", "tools:forge", "tools:bloomery"].all(func(id: String) -> bool:
			return Items.is_station(id) and not Items.is_chest(id) and Items.alone(id) > 0.0)
		and Items.alone("tools:workbench") == 0.0 and Items.alone("tools:chest") == 0.0, "a kiln, a forge and a bloomery work by themselves, and are stations, no chests")
	_check(Workshop.works_alone(brick) and Workshop.works_alone(Crafting.get_recipe("animals:jerky")) and not Workshop.works_alone(Crafting.get_recipe("tools:stone_axe")),
		"bricks and jerky are made by themselves, an axe only by hand")
	var kiln := placed.put("tools:kiln", Vector3i(20, 1, 20), {"fuel": 3000.0})
	who.position = Placed.center(kiln) + Vector3(0.0, 0.0, 1.0)
	var shop := Workshop.new(who, placed, Rules.new())
	var need: int = brick.needs.values()[0]
	var clay: String = brick.needs.keys()[0]
	who.inventory.add(clay, 58 * need)
	# The materials are taken now, the queue stays free.
	var had: int = who.inventory.count(clay)
	_check(shop.stations().has("tools:kiln") and shop.start(brick, 30) == 30 and shop.queue.jobs.is_empty() and who.inventory.count(clay) == had - 30 * need,
		"thirty bricks asked for take their clay at once and queue nothing")
	var size: int = Items.stack_size(brick.makes)
	_check(kiln.items.works.size() == ceili(30.0 * int(brick.count) / size) and kiln.items.count(brick.makes) == 0
		and shop.stock().count(brick.makes) == who.inventory.count(brick.makes), "they lie in the kiln's slots, not ready, not counted")
	_check(shop.getting_ready() == {brick.makes: 30 * int(brick.count)} and shop.getting_ready(true) == shop.getting_ready() and shop.queued_any({brick.makes: 1}),
		"but known to be getting ready: %s" % [shop.getting_ready()])
	var days := shop.alone_days(brick)
	_check(is_equal_approx(days, float(brick.time) * Items.alone("tools:kiln") / Clock.DAY_LENGTH) and is_equal_approx(shop.left_days(brick), days),
		"a full slot takes the recipe's time so many times over: %.3f days" % days)
	who.position = Vector3(2.5, 1.0, 2.5) * WorldData.CELL
	placed.spoil(days * 0.5, true)
	_check(kiln.items.works.size() > 0 and absf(kiln.items.brewing(0) - 0.5) < 0.05, "with nobody by, in winter too, half the time on it is half done: %.2f" % kiln.items.brewing(0))
	placed.put_out(kiln)
	placed.spoil(days, false)
	_check(kiln.items.works.size() > 0 and absf(kiln.items.brewing(0) - 0.5) < 0.05, "a kiln gone out fires nothing: the clay waits for its fire")
	who.position = Placed.center(kiln) + Vector3(0.0, 0.0, 1.0)
	_check(shop.getting_ready(true).is_empty() and not shop.getting_ready().is_empty(), "nothing gets ready in it now, though it lies there")
	who.position = Vector3(2.5, 1.0, 2.5) * WorldData.CELL
	kiln.lit = true
	placed.spoil(days * 0.6, false)
	_check(kiln.items.works.is_empty() and kiln.items.count(brick.makes) == 30 * int(brick.count), "lit again, it is done")
	# What waits there is a chest's things: crafted from, taken; nothing else is put into it by itself.
	who.position = Placed.center(kiln) + Vector3(0.0, 0.0, 1.0)
	_check(shop.stock().count(brick.makes) == who.inventory.count(brick.makes) + 30 * int(brick.count)
		and placed.stores_near(who.position, Workshop.CHEST_REACH, who, true).is_empty(), "the bricks ready there are built and crafted from, and it is no ordinary chest")
	# No more than its slots hold.
	who.inventory.grow(200)
	who.inventory.add(clay, 400 * need)
	var free: int = kiln.items.slots.count(null)
	_check(shop.start(brick, 1000) == free * size / int(brick.count) and kiln.items.slots.count(null) == 0
		and shop.why_not(brick) != "" and shop.start(brick, 1) == 0 and shop.queue.jobs.is_empty(), "a full kiln takes no more: %s" % Lang.t(shop.why_not(brick)))
	# Bellows: what lies in a forge goes on faster too, and the hours told say so.
	var forge := placed.put("tools:forge", Vector3i(30, 1, 20), {"fuel": 2000.0})
	who.position = Placed.center(forge) + Vector3(0.0, 0.0, 1.5)
	var bar := Crafting.get_recipe("tools:copper_bar")
	var plain := shop.left_days(bar)
	placed.put("tools:bellows", Vector3i(32, 1, 20))
	var pace: float = Items.get_item("tools:bellows").bellows.pace
	_check(is_equal_approx(shop.left_days(bar) * pace, plain), "bellows by the forge cut the time")
	for id: String in bar.needs:
		who.inventory.add(id, bar.needs[id])
	_check(shop.start(bar, 1) == 1 and shop.queue.jobs.is_empty(), "a copper bar is laid into the forge")
	var one := shop.left_days(bar, {}, 1)
	placed.spoil(one * 0.5, false)
	_check(one < plain / pace and absf(forge.items.brewing(0) - 0.5) < 0.06, "and half its time on it is half smelted, one bar sooner than a full slot: %.2f" % forge.items.brewing(0))
	# A kiln of a world saved before it had slots gets them; what lies in one keeps through a save.
	placed.spoil(one * 0.1, false)
	var rec: Dictionary = JSON.parse_string(JSON.stringify(Placed.record(forge)))
	_check(rec.items.has("works"), "a save keeps what is on its way: %s" % [rec.items.keys()])
	# A job of a save from when one stood by a furnace is still worked off so.
	who.inventory.add("materials:copper_ore", 2)
	who.inventory.add("materials:charcoal", 1)
	_check(shop.queue.add(bar, who.inventory), "a bar queued in an older save")
	var bars: int = who.inventory.count(bar.makes)
	shop.update(shop.time_of(bar) + 0.1)
	_check(shop.queue.jobs.is_empty() and who.inventory.count(bar.makes) == bars + 1, "is made standing by the forge")


## Recipes that lay a thing into a store (Crafting.put_ins, Workshop.put_in; decision 230,
## backlog 2с item 2): one for each thing that ferments at a fermenting barrel (a cheese at its press) and for each
## trap's bait, made from the data; the thing goes into the store at once as it was (its age,
## its quality), ferments there by its own rule, and the recipe makes nothing new.
func _test_put_in() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var placed := Placed.new()
	placed.world = w
	var who := Who.new()
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	var juice := Crafting.get_recipe("plants:put_apple_juice")
	_check(Crafting.puts(juice) and juice.at == "plants:fermenting_barrel" and juice.needs == {"plants:apple_juice": 1}
		and juice.makes == "plants:apple_juice" and Crafting.put_store("plants:fermenting_barrel")
		and not Crafting.put_store("tools:chest"), "a recipe lays apple juice into the fermenting barrel: %s" % juice)
	var all_ferment := true
	for id: String in Items.IDS:
		if Items.ferments_to(id) != "" and Items.ferments(id) > 0.0:
			var r := Crafting.get_recipe(id.get_slice(":", 0) + ":put_" + id.get_slice(":", 1))
			var own: String = Items.get_item(id).ferments.inside
			all_ferment = all_ferment and Crafting.puts(r) and r.at == (own if own != "" else "plants:fermenting_barrel")
	_check(all_ferment and Crafting.get_recipe("animals:put_young_cheese").at == "animals:cheese_press",
		"every thing that ferments has its recipe at the barrel, a cheese at its press")
	_check(Crafting.get_recipe("tools:put_bait").get("at", "") == "tools:fish_trap"
		and Crafting.puts(Crafting.get_recipe("tools:put_bait_in_crayfish_trap"))
		and Crafting.get_recipe("plants:put_carrot").get("at", "") == "tools:trap"
		and Crafting.get_recipe("plants:put_cranberry").get("at", "") == "tools:snare",
		"bait has its recipes at the fish trap, the crayfish trap, the live trap and the snare")
	_check(Crafting.check().is_empty(), "the recipes are sound: %s" % Crafting.check())
	var shop := Workshop.new(who, placed, Rules.new())
	who.inventory.add("plants:apple_juice", 4, 300, null, 80)
	_check(shop.why_not(juice) != "", "no barrel near, nothing to lay it into")
	var barrel := placed.put("plants:fermenting_barrel", Vector3i(19, 2, 21))
	_check(shop.stations().has("plants:fermenting_barrel") and shop.why_not(juice) == "",
		"a barrel near is the recipe's station: %s" % Lang.t(shop.why_not(juice)))
	_check(shop.start(juice, 3) == 3 and shop.queue.jobs.is_empty() and who.inventory.count("plants:apple_juice") == 1,
		"three juices go into the barrel at once, nothing queued")
	var at: int = barrel.items.slots.find_custom(func(st) -> bool: return st != null)
	_check(at >= 0 and barrel.items.count("plants:apple_juice") == 3 and barrel.items.works.is_empty()
		and Inventory.quality(barrel.items.slots[at]) == 80 and int(barrel.items.slots[at][2]) == 300,
		"they lie in it as they were, its quality and its age kept: %s" % [barrel.items.slots[at]])
	_check(shop.start(juice, 3) == 1 and who.inventory.count("plants:apple_juice") == 0
		and barrel.items.count("plants:apple_juice") == 4, "never more than there is, and not taken back out of the barrel")
	placed.spoil(Items.ferments("plants:apple_juice") * 1.05, false)
	_check(barrel.items.count("plants:cider") == 4 and barrel.items.count("plants:apple_juice") == 0,
		"in the barrel they ferment into cider by their own rule")
	# A full barrel takes nothing more.
	who.inventory.add("plants:kvass_wort", 1)
	for i in barrel.items.slots.size():
		if barrel.items.slots[i] == null:
			barrel.items.slots[i] = Inventory.stack("resources:stone", 1)
	var wort := Crafting.get_recipe("plants:put_kvass_wort")
	_check(shop.why_not(wort) != "" and shop.start(wort) == 0 and who.inventory.count("plants:kvass_wort") == 1,
		"a full barrel takes no more: %s" % Lang.t(shop.why_not(wort)))
	# A young cheese goes into the press and into no barrel.
	who.inventory.add("animals:young_cheese", 2)
	var pressed := Crafting.get_recipe("animals:put_young_cheese")
	_check(shop.why_not(pressed) != "", "with only a barrel near there is nothing to lay a cheese into")
	var press := placed.put("animals:cheese_press", Vector3i(21, 2, 19))
	_check(shop.why_not(pressed) == "" and shop.start(pressed, 2) == 2 and press.items.count("animals:young_cheese") == 2,
		"a press near takes it: %s" % Lang.t(shop.why_not(pressed)))
	placed.spoil(Items.ferments("animals:young_cheese") * 1.05, false)
	_check(press.items.count("animals:cheese") == 2 and press.items.count("animals:young_cheese") == 0, "and in two days it is a cheese")
