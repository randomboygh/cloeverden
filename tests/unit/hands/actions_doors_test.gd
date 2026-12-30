extends "res://tests/unit/test_case.gd"
## Doors and windows: openings, the best turn, moving openings, a door in a room and only in walls.

const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")


func run() -> void:
	_test_wall_rules()
	_test_openings()
	_test_best_turn()
	_test_hung_in_corners()
	_test_move_openings()
	_test_door_in_room()
	_test_doors_only_in_walls()
	_test_shutters()


## Doors and windows of other sizes are set into gaps of their size, a double door swings
## both its leaves; a wide cupboard stores; a fireplace is set down cold, lit for fuel,
## warms, burns nobody pressing against it, cooks what a campfire does and is taken up
## only put out.
## One rule of what is cut into a wall (UI-8): a door and a window; not a hatch, a wicket or a gate.
func _test_wall_rules() -> void:
	var door := Items.get_item("tools:door")
	var gate := Items.get_item("tools:gate")
	_check(Items.in_wall(door) and Items.cuts_wall(door) and not Items.in_wall(gate) and Items.cuts_wall(gate),
		"a door is cut into a wall, a gate only goes into a fence")


## Shutters hung on a window (backlog 2ad item 4): outside whichever side one stands on, of the colour they were dyed in;
## shut and opened at a tap, kept by the save, moved with the window and given back with it.
func _test_shutters() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	# A room of z 15..19 under a roof, its south wall at z 20.
	for x in range(10, 24):
		for y in range(1, 4):
			w.set_cell(x, y, 20, Mat.STONE)
		for z in range(14, 21):
			w.set_cell(x, 4, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	for turn in [0, 2]:
		for c in [Vector3i(12, 2, 20), Vector3i(13, 2, 20)]:
			w.set_cell(c.x, c.y, c.z, Mat.AIR)
		placed.put("tools:window_2x1", Vector3i(12, 2, 20 if turn == 0 else 19), {"turn": turn})
		var who := Who.new()
		# In the room, looking out.
		who.position = Vector3(13.0, 1.0, 18.5) * WorldData.CELL
		var window: Dictionary = placed.things[-1]
		_check(not placed.swing(who, window) and Placed.lets_light(window), "a window with no shutters does nothing at a tap")
		who.inventory.slots[0] = Inventory.stack("tools:carved_shutters_sun", 2, 0, null, Inventory.NORMAL, "plants:dye_blue")
		who.item = "tools:carved_shutters_sun"
		_check(placed.swing(who, window) and who.inventory.count("tools:carved_shutters_sun") == 1, "the shutters in the hand are hung on it")
		window = placed.things[-1]
		_check(window.get("shutters") == {"id": "tools:carved_shutters_sun", "dye": "plants:dye_blue", "back": turn == 2, "shut": false},
			"open, dyed as they were, outside though hung from the room: %s" % [window.get("shutters")])
		_check(Placed.lets_light(window) and placed.swing(who, window) and window.shutters.shut and not Placed.lets_light(window)
			and who.inventory.count("tools:carved_shutters_sun") == 1, "a tap shuts them, not hanging more, and they keep the light out")
		var again := Placed.new()
		again.world = w
		again.read_footprints()
		again.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
		_check(again.things[0].get("shutters") == window.shutters, "the save keeps them")
		_check(placed.take_up(who, window) and who.inventory.count("tools:carved_shutters_sun") == 2 and who.inventory.count("tools:window_2x1") == 1
			and who.inventory.slots.any(func(s) -> bool: return s != null and s[0] == "tools:carved_shutters_sun" and Inventory.dye_of(s) == "plants:dye_blue"),
			"the window taken up gives them back in their colour")
	_check(Placed.shutters_of({"id": "tools:door"}).is_empty() and Placed.shutters_of([1]).is_empty() and Placed.shutters_of({"id": 3}).is_empty()
		and Placed.shutters_of({"id": "tools:carved_shutters_vine", "dye": "tools:door", "shut": 5}) \
			== {"id": "tools:carved_shutters_vine", "dye": "", "back": false, "shut": false}, "what is no shutters in a save is dropped")


func _test_openings() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	_check(Placed.size_of("tools:door_2x3") == 2 and Placed.size_of("tools:door_2x2") == 2 and Placed.size_of("tools:window_3x2") == 3
		and Placed.size_of("tools:window_1x2") == 1 and Placed.size_of("tools:window_2x1") == 2 and Placed.size_of("tools:window_2x2") == 2
		and Placed.size_of("tools:fireplace") == 2 and Placed.size_of("tools:wide_cupboard") == 2, "the new things take the cells of their models")
	# A wall along x at z 20, three high: a gap two wide and three high at x 14..15, one
	# three wide and two high at x 18..20.
	for x in range(10, 24):
		for y in range(1, 4):
			var door_gap := x >= 14 and x <= 15
			var window_gap := x >= 18 and x <= 20 and y <= 2
			if not door_gap and not window_gap:
				w.set_cell(x, y, 20, Mat.STONE)
	var who := Who.new()
	who.facing = Vector2i(0, -1)
	who.position = Vector3(14.9, 1.0, 21.5) * WorldData.CELL
	who.inventory.add("tools:door_2x3", 1)
	_check(placed.put_from_bag(who, "tools:door_2x3", -1, 40), "a double door is set into a gap of its size")
	var door: Dictionary = placed.things[-1]
	_check(door.cell == Vector3i(14, 1, 20) and placed.cells_of(door).size() == 2
		and w.blocker_part(14, 2, 20, 0.0, 1.0, 0.4, 0.6) > 0.0 and w.blocker_part(15, 2, 20, 0.0, 1.0, 0.4, 0.6) > 0.0
		and placed.cells_of(door).size() == 2 and w.blockers.get(door.cell).end.y > 2.5
		and is_equal_approx(w.blocker_part(14, 1, 20, 0.0, 1.0, 0.0, 0.3), 0.0),
		"shut, it closes both cells in the middle of the wall's depth, its leaves three high: %s" % [door])
	_check(not _walks_north(w, Vector3(15.0, 1.0, 21.5), 19.5), "shut, a body walking north stops at it")
	_check(placed.swing(who, door) and door.open and not w.blockers.has(Vector3i(14, 1, 20)) and not w.blockers.has(Vector3i(15, 1, 20))
		and _walks_north(w, Vector3(15.0, 1.0, 21.5), 19.5) and _walks_north(w, Vector3(14.5, 1.0, 21.5), 19.5),
		"a tap opens both leaves and the gap is walked through, in the middle and off it")
	_check(not placed.put_from_bag(_with(who, "tools:stool"), "tools:stool", -1, 40) or placed.things[-1].cell.z != 20,
		"nothing is set down in an open doorway")
	who.position = Vector3(15.0, 1.0, 22.5) * WorldData.CELL
	_check(Placed.center(door).is_equal_approx(Vector3(15.0, 1.5, 20.5) * WorldData.CELL), "it is tapped in the middle of its cells")
	who.position = Vector3(19.5, 1.0, 21.5) * WorldData.CELL
	who.inventory.add("tools:window_3x2", 1)
	_check(placed.put_from_bag(who, "tools:window_3x2", -1, 40) and placed.things[-1].cell == Vector3i(18, 1, 20)
		and placed.cells_of(placed.things[-1]).size() == 3 and Placed.is_part(placed.things[-1]),
		"a window three wide is set into its gap, taken up at a tap: %s" % [placed.things[-1]])
	var wide := placed.put("tools:wide_cupboard", Vector3i(30, 1, 10))
	_check(wide.items != null and wide.items.slots.size() == 48 and placed.cells_of(wide).size() == 2
		and w.blocker_top(30, 2, 10) > 0.5, "a wide cupboard two by two stores the most")
	var fire := placed.put("tools:fireplace", Vector3i(30, 1, 30))
	_check(not fire.lit and Placed.is_fire(fire) and Placed.is_hearth(fire) and placed.cells_of(fire).size() == 2,
		"a fireplace is set down cold, on the two cells of its row")
	who.inventory.add("resources:branch", 1)
	_check(placed.light(who, fire) and fire.lit and fire.fuel > 0.0, "it is lit for a branch and burns on it")
	var front := Placed.center(fire) + Vector3(0.0, -0.5, 1.0) * WorldData.CELL
	_check(Warmth.fire_heat(placed, front) > 0.0 and placed.burning(front + Vector3(0.0, 0.0, -0.45) * WorldData.CELL).is_empty(),
		"it warms the one before it and burns nobody pressing against it")
	_check(placed.stations_near(Placed.center(fire), 1.0).has(Placed.CAMPFIRE), "what is cooked at a campfire is cooked at it")
	_check(not placed.take_up(who, fire) and not placed.destroy(fire), "burning, it is not taken up")
	placed.put_out(fire)
	_check(placed.take_up(who, fire) and who.inventory.count("tools:fireplace") == 1, "put out, it is taken up whole")
	# The build mode: a door tapped into a wall with no gap cuts its opening, the blocks
	# falling as if dug; a stool set down where tapped.
	who.position = Vector3(11.5, 1.0, 22.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	var before := 0
	for k in w.drops:
		before += w.drops[k].size()
	var told := []
	placed.drops_changed.connect(func(k: Vector2i) -> void: told.append(k))
	_check(placed.put_at(who, "tools:door", Vector3i(11, 1, 20), 40) and placed.things[-1].item == "tools:door"
		and w.get_cell(11, 1, 20) == Mat.AIR and w.get_cell(11, 2, 20) == Mat.AIR and w.get_cell(11, 3, 20) == Mat.STONE
		and who.inventory.count("tools:door") == 0, "a door tapped into a wall cuts its opening: %s" % [placed.things[-1]])
	var after := 0
	for k in w.drops:
		after += w.drops[k].size()
	_check(after > before, "and the blocks taken out lie on the ground")
	_check(told.has(WorldData.chunk_key(11, 20)), "and the clients are told (2026-12-03 audit GAME-107)")
	# A door aimed at the floor of a house it stands on (the bug of 2026-11-07: it sank
	# into the floor, cut as a wall's blocks are) goes into the wall on the floor; with no
	# wall near it has no place at all (user 2026-11-27: doors stood on a bare floor).
	for z in range(36, 43):
		for x in range(30, 37):
			w.set_cell(x, 1, z, Mat.STONE)
	who.position = Vector3(33.5, 2.0, 40.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	var count := placed.things.size()
	_check(not placed.put_at(who, "tools:door", Vector3i(33, 1, 38), 40) and placed.things.size() == count
		and w.get_cell(33, 1, 38) == Mat.STONE and who.inventory.count("tools:door") == 1,
		"a door aimed at a bare floor is not set down: %s" % [placed.things[-1]])
	for y in range(2, 5):
		for x in range(30, 37):
			w.set_cell(x, y, 36, Mat.STONE)
	_check(placed.put_at(who, "tools:door", Vector3i(33, 2, 37), 40) and placed.things[-1].item == "tools:door"
		and placed.things[-1].cell == Vector3i(33, 2, 36) and w.get_cell(33, 1, 36) == Mat.STONE,
		"aimed at the floor by a wall on it, it goes into the wall, on the floor: %s" % [placed.things[-1]])
	who.position = Vector3(11.5, 1.0, 22.5) * WorldData.CELL
	_check(not placed.put_at(_with(who, "tools:stool"), "tools:stool", Vector3i(40, 1, 40), 40), "nothing is set down out of reach")
	_check(placed.put_at(who, "tools:stool", Vector3i(12, 1, 23), 40) and placed.things[-1].item == "tools:stool"
		and placed.cells_of(placed.things[-1]).has(Vector3i(12, 1, 23)), "a stool is set down where tapped")


## The build mode turns a thing set down by itself where there is a best turn (the user's
## pick, 2026-11-26): a door or a window into a wall, or into a doorway left in it, in the
## wall's plane however the player stands; at a corner across the face tapped; furniture
## and a ladder by a wall with their backs to it, a long thing along it; in the open as the
## view or the player faces.
func _test_best_turn() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	# A wall along x at z 20, three high, from x 10 to 23, a doorway at x 14; a wall along
	# z at x 10 from z 20 to 30 (a corner at 10, 20).
	for y in range(1, 4):
		for x in range(10, 24):
			if x != 14:
				w.set_cell(x, y, 20, Mat.STONE)
		for z in range(20, 31):
			w.set_cell(10, y, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var who := Who.new()
	# Off to the side: facing it, the step to the wall goes more along x than along z.
	who.position = Vector3(11.5, 1.0, 22.5) * WorldData.CELL
	_check(Placed.turn_facing(Tools.step_of(Vector2(17.5 - 11.5, 20.5 - 22.5))) % 2 == 1,
		"(the player stands so that facing alone would turn a door across the wall)")
	who.inventory.add("tools:door", 2)
	_check(placed.put_at(who, "tools:door", Vector3i(17, 1, 20), 40), "a door is tapped into the wall from the side")
	var door: Dictionary = placed.things[-1]
	_check(door.turn == 0 and door.cell.z == 20 and w.get_cell(17, 1, 20) == Mat.AIR and w.get_cell(17, 1, 21) == Mat.AIR
		and w.get_cell(16, 1, 20) == Mat.STONE and w.get_cell(18, 1, 20) == Mat.STONE,
		"it goes in the wall's plane, its front to the player, the wall cut only where it stands: %s" % [door])
	_check(placed.put_at(who, "tools:door", Vector3i(14, 1, 20), 40) and placed.things[-1].turn == 0
		and placed.things[-1].cell == Vector3i(14, 1, 20), "a door set in a doorway fills it along the wall: %s" % [placed.things[-1]])
	var corner := Vector3i(10, 2, 20)
	_check(placed.plane_turn(corner, 1, 2, Vector3(12.5, 2.0, 22.5)) == 0 and placed.plane_turn(corner, 0, 1, Vector3(12.5, 2.0, 22.5)) == 3,
		"at a corner a window goes across the face tapped")
	_check(placed.plane_turn(Vector3i(30, 1, 30), 3, -1, Vector3(30.5, 1.0, 33.5)) == 3, "in the open it is turned as the player faces")
	# A bed set down by the wall's south side, the view turned the other way: its back to the
	# wall, so it lies along it (its head west, Placed.head_of).
	who.position = Vector3(20.5, 1.0, 25.5) * WorldData.CELL
	who.inventory.add("tools:wooden_bed", 1)
	_check(placed.put_at(who, "tools:wooden_bed", Vector3i(20, 1, 21), 40, 1), "a bed is set down by the wall")
	var bed: Dictionary = placed.things[-1]
	_check(bed.turn == 0 and bed.cell.z == 21 and Placed.head_of(bed).y == 0,
		"its back to the wall, along it: %s %s" % [bed, placed.cells_of(bed)])
	who.inventory.add("tools:stool", 1)
	_check(placed.put_at(who, "tools:stool", Vector3i(11, 1, 26), 40, 0) and placed.things[-1].turn == 3,
		"a stool by the wall to its west turns its back to it: %s" % [placed.things[-1]])
	who.inventory.add("tools:stool", 1)
	_check(placed.put_at(who, "tools:stool", Vector3i(18, 1, 27), 40, 2) and placed.things[-1].turn == 2,
		"in the open it faces the view as before: %s" % [placed.things[-1]])
	who.inventory.add("tools:ladder", 1)
	who.position = Vector3(18.5, 1.0, 22.5) * WorldData.CELL
	_check(Placed.turn_facing(Tools.step_of(Vector2(13.5 - 18.5, 21.5 - 22.5))) == 3
		and placed.put_at(who, "tools:ladder", Vector3i(13, 1, 21), 40) and w.ladders.get(Vector3i(13, 1, 21)) == 0,
		"a ladder by the wall leans on it whatever side the player stands: %s" % [w.ladders])
	# Aimed over the wall's top or at the ground before it (a finger a little off, user
	# 2026-11-26): it sticks to the nearest wall, a door down to the floor.
	who.inventory.add("tools:door", 2)
	who.inventory.add("tools:window", 1)
	_check(placed.put_at(who, "tools:door", Vector3i(22, 4, 20), 40) and placed.things[-1].cell == Vector3i(22, 1, 20)
		and placed.things[-1].turn == 0 and w.get_cell(22, 3, 20) == Mat.STONE,
		"a door aimed over the wall's top goes into the wall, on the floor: %s" % [placed.things[-1]])
	_check(placed.put_at(who, "tools:door", Vector3i(16, 1, 21), 40) and placed.at(Vector3i(16, 1, 20)).get("turn") == 0,
		"a door aimed at the ground before the wall goes into it: %s" % [placed.things.map(func(e: Dictionary) -> Array: return [e.item, e.cell])])
	_check(placed.put_at(who, "tools:window", Vector3i(12, 4, 20), 40), "a window aimed over the wall's top is set")
	var window: Dictionary = placed.things.filter(func(e: Dictionary) -> bool: return e.item == "tools:window").back()
	_check(placed.cells_of(window).all(func(c: Vector3i) -> bool: return c.z == 20 and c.y <= 3 and absi(c.x - 12) <= 1),
		"it goes into the wall under the cell aimed at: %s" % [window])
	# A floor laid first, a wall built on it, the door set from the ground outside, lower than
	# the floor (user 2026-11-26): it stands on the floor, not down to the ground under it.
	for z in range(30, 37):
		for x in range(30, 39):
			w.set_cell(x, 1, z, Mat.STONE)
	for y in range(2, 5):
		for x in range(30, 39):
			w.set_cell(x, y, 33, Mat.STONE)
	who.position = Vector3(34.5, 1.0, 38.5) * WorldData.CELL
	who.inventory.add("tools:door", 2)
	_check(placed.put_at(who, "tools:door", Vector3i(34, 3, 33), 40) and placed.things[-1].cell == Vector3i(34, 2, 33)
		and w.get_cell(34, 1, 33) == Mat.STONE, "a door in a wall on a floor stands on the floor: %s" % [placed.things[-1]])
	_check(placed.put_at(who, "tools:door", Vector3i(36, 2, 34), 40) and placed.things[-1].cell.y == 2,
		"aimed at the floor before the wall too: %s" % [placed.things[-1]])
	# A door or a window is set only into a wall, never in the open (user 2026-11-26).
	who.inventory.add("tools:window", 1)
	_check(not placed.put_at(who, "tools:door", Vector3i(40, 1, 40), 40) and not placed.put_at(who, "tools:window", Vector3i(40, 2, 40), 40),
		"a door or a window in the open is not set")


## A thing hung on a wall of a room keeps to the wall it is put to, up to its corners: one two cells wide on the east
## or the south wall fills the far side of its square, so in a corner it is the next wall that is behind its own `cell`.
func _test_hung_in_corners() -> void:
	var w := WorldData.new(20, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in range(1, 5):
		for i in range(8, 16):
			for c: Vector2i in [Vector2i(i, 8), Vector2i(15, i), Vector2i(i, 15), Vector2i(8, i)]:
				w.set_cell(c.x, y, c.y, Mat.STONE)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(12.0, 1.0, 12.0) * WorldData.CELL
	var wrong := []
	for id: String in ["tools:canvas_small", "tools:mirror_bronze"]:
		for side in 4:
			for i in range(9, 15):
				var aim: Vector3i = [Vector3i(i, 1, 9), Vector3i(14, 1, i), Vector3i(i, 1, 14), Vector3i(9, 1, i)][side]
				var shown: Array = placed.put_spot(who, id, aim, 20, side, true)
				who.inventory.add(id, 1)
				if not placed.put_at(who, id, aim, 20, side, true):
					wrong.append("%s not hung on wall %d at %s" % [id, side, aim])
					continue
				var e: Dictionary = placed.things[-1]
				if e.turn != side or shown[0] != e.cell or shown[1] != side:
					wrong.append("%s on wall %d at %s: shown %s, hung at %s turned %d" % [id, side, aim, shown, e.cell, e.turn])
				placed.fall_apart(e)
	_check(wrong.is_empty(), "a painting and a mirror hang on the wall they are put to, in the corners too: %s" % [wrong])


## The build mode moves a door or a window along its wall (the user's picks, 2026-11-26,
## 5А, 6А): it remembers the blocks it cut, and they fill its old place when it goes, those
## just cut at the new place paying first, then the bag's, else ghost blocks of the
## blueprint; taken back into the bag it leaves ghost blocks in its hole; turned where it
## stands it faces the other side; one of an old save takes the blocks of the wall round it.
func _test_move_openings() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	# A wall along x at z 20, three high, from x 8 to 30: stone, its east end (x 24 on) planks.
	var planks := Mat.index("materials:planks")
	_check(planks >= 0, "(planks are a material)")
	for y in range(1, 4):
		for x in range(8, 31):
			w.set_cell(x, y, 20, planks if x >= 24 else Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	# What the copies are told as each thing is set down (Placed.added: the record of PROP).
	var told: Array = []
	placed.added.connect(func(e: Dictionary) -> void: told.append(Placed.record(e)))
	var who := Who.new()
	who.position = Vector3(14.5, 1.0, 23.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	var stone: String = Mat.IDS[Mat.STONE]
	var stone_item: String = Mat.RECORDS[Mat.STONE].item
	var planks_item: String = Mat.RECORDS[planks].item
	_check(placed.put_at(who, "tools:door", Vector3i(12, 1, 20), 40, -1, false, 2), "a door is set into the wall")
	var door: Dictionary = placed.things[-1]
	_check(door.cell == Vector3i(12, 1, 20) and door.cut == {Vector3i.ZERO: stone, Vector3i(0, 1, 0): stone},
		"it remembers the two blocks it cut: %s" % [door])
	var rec := Placed.record(door)
	var copy := Placed.new()
	copy.world = w
	copy.read_footprints()
	copy.from_list([JSON.parse_string(JSON.stringify(rec))])
	_check(rec.cut is Array and rec.cut.size() == 2 and copy.things[0].cut == door.cut,
		"they are saved with it and read back: %s" % [rec])
	_check(told[-1].get("cut", []).size() == 2, "and the copies are told of them as it is set down: %s" % [told[-1]])
	var drops := func() -> int:
		var n := 0
		for k in w.drops:
			n += w.drops[k].size()
		return n
	var dropped: int = drops.call()
	_check(placed.move_opening(who, door, Vector3i(14, 1, 20), 2), "it is moved two cells along the wall")
	var moved: Dictionary = placed.things[-1]
	_check(moved.item == "tools:door" and moved.cell == Vector3i(14, 1, 20) and placed.at(Vector3i(12, 1, 20)).is_empty()
		and moved.cut == door.cut and told[-1].get("cut", []).size() == 2,
		"it stands there, remembering the blocks it cut there, and the copies know: %s" % [moved])
	_check(w.get_cell(12, 1, 20) == Mat.STONE and w.get_cell(12, 2, 20) == Mat.STONE and not w.is_natural(12, 1, 20)
		and w.get_cell(14, 1, 20) == Mat.AIR and w.get_cell(14, 2, 20) == Mat.AIR,
		"its old place is walled up with the blocks cut at the new one")
	_check(who.inventory.count(stone_item) == 0 and drops.call() == dropped and plans.cells.is_empty(),
		"nothing is left over, dropped or wanted")
	# A window three wide moved one cell: one column cut, one filled, the two between stay open.
	who.position = Vector3(18.5, 1.0, 23.5) * WorldData.CELL
	who.inventory.add("tools:window_3x2", 1)
	_check(placed.put_at(who, "tools:window_3x2", Vector3i(18, 2, 20), 40, -1, false, 2), "a window three wide is set in higher up")
	var window: Dictionary = placed.things[-1]
	_check(window.cell == Vector3i(17, 2, 20) and window.cut.size() == 6, "it cut six blocks: %s" % [window])
	_check(placed.move_opening(who, window, Vector3i(19, 2, 20), 2), "it is moved a cell east")
	window = placed.things[-1]
	_check(window.cell == Vector3i(18, 2, 20) and window.cut.size() == 6
		and w.get_cell(17, 2, 20) == Mat.STONE and w.get_cell(17, 3, 20) == Mat.STONE
		and w.get_cell(18, 2, 20) == Mat.AIR and w.get_cell(20, 3, 20) == Mat.AIR and w.get_cell(21, 2, 20) == Mat.STONE,
		"the column it left is walled up, the one it came to cut: %s" % [window])
	_check(who.inventory.count(stone_item) == 0 and plans.cells.is_empty(), "and the wall's blocks are as many as before")
	# To the planks: the planks cut go to the bag, the stone wanted comes out of it, and a
	# block the bag has none of left is a ghost block.
	who.position = Vector3(22.5, 1.0, 23.5) * WorldData.CELL
	who.inventory.add(stone_item, 1)
	_check(placed.move_opening(who, moved, Vector3i(25, 1, 20), 2), "the door is moved into the planks")
	door = placed.things[-1]
	_check(door.cell == Vector3i(25, 1, 20) and door.cut == {Vector3i.ZERO: Mat.IDS[planks], Vector3i(0, 1, 0): Mat.IDS[planks]}
		and w.get_cell(25, 1, 20) == Mat.AIR and w.get_cell(25, 2, 20) == Mat.AIR, "it cuts two planks: %s" % [door])
	_check(w.get_cell(14, 1, 20) == Mat.STONE and who.inventory.count(stone_item) == 0, "one stone of the bag walls up its old place")
	_check(w.get_cell(14, 2, 20) == Mat.AIR and plans.cells.get(Vector3i(14, 2, 20), "") == stone_item and plans.cells.size() == 1,
		"the cell the bag had no stone for is a ghost block: %s" % [plans.cells])
	_check(who.inventory.count(planks_item) == 2, "the planks go to the bag")
	_check(placed.move_opening(who, door, Vector3i(60, 1, 20), 2) == false and placed.things[-1] == door,
		"nor is it moved out of reach")
	_check(placed.move(who, door, door.cell, (door.turn + 1) % 4) == false and placed.move(who, door, door.cell + Vector3i(1, 0, 0), door.turn) == false
		and placed.things[-1] == door, "as a thing it is neither turned a quarter nor moved")
	# Turned where it stands, the other way round: the same cells, its front to the other side.
	_check(placed.move(who, door, door.cell, (door.turn + 2) % 4), "a door is turned where it stands")
	var turned: Dictionary = placed.things[-1]
	_check(turned.turn == (door.turn + 2) % 4 and placed.opening_cells(turned) == placed.opening_cells(door)
		and turned.cut.size() == 2 and w.get_cell(25, 1, 20) == Mat.AIR and w.get_cell(24, 1, 20) == planks,
		"it faces the other side in its own cells: %s" % [turned])
	# Taken back into the bag, the window leaves ghost blocks in its hole.
	_check(placed.take_up(who, window) and who.inventory.count("tools:window_3x2") == 1, "the window is taken back")
	var ghosts := 0
	for c: Vector3i in plans.cells:
		if c.x >= 18 and c.x <= 20 and c.y >= 2 and plans.cells[c] == stone_item:
			ghosts += 1
	_check(ghosts == 6 and w.get_cell(19, 2, 20) == Mat.AIR, "its hole is six ghost blocks of stone: %s" % [plans.cells])
	var left := plans.cells.size()
	_check(placed.put_at(who, "tools:window_3x2", Vector3i(19, 2, 20), 40, -1, false, 2) and placed.things[-1].cell == Vector3i(18, 2, 20)
		and plans.cells.size() == left - 6 and not plans.cells.has(Vector3i(19, 2, 20)) and placed.things[-1].cut.is_empty(),
		"set back into its hole, it takes the ghost blocks' place, cutting nothing: %s" % [plans.cells])
	# A door of a save from before doors remembered their blocks, in a doorway of the stone
	# wall: it takes the wall's blocks round it; one in the open, none.
	w.set_cell(10, 1, 20, Mat.AIR)
	w.set_cell(10, 2, 20, Mat.AIR)
	placed.from_list([{"item": "tools:door", "cell": [10, 1, 20]}, {"item": "tools:door", "cell": [5, 1, 5]}])
	var old: Dictionary = placed.at(Vector3i(10, 1, 20))
	_check(not old.has("cut") and placed.cut_of(old) == {Vector3i(10, 1, 20): stone, Vector3i(10, 2, 20): stone},
		"an old door takes the stone of its wall: %s" % [placed.cut_of(old)])
	_check(placed.cut_of(placed.at(Vector3i(5, 1, 5))).is_empty(), "one in the open, nothing")
	who.position = Vector3(10.5, 1.0, 23.5) * WorldData.CELL
	_check(placed.take_up(who, old) and plans.cells.get(Vector3i(10, 1, 20), "") == stone_item
		and plans.cells.get(Vector3i(10, 2, 20), "") == stone_item, "taken back, it leaves ghost blocks of stone")


## `who` with one more `id` in the bag.
## A door moved along the wall of a small room (user 2026-11-27): wherever it is held near a
## corner or inside the room it goes into a wall, in that wall's plane, never across it or
## out in the room.
func _test_door_in_room() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	# A room of stone walls three high, x 10..16, z 10..16.
	for y in range(1, 4):
		for x in range(10, 17):
			for z in range(10, 17):
				if x == 10 or x == 16 or z == 10 or z == 16:
					w.set_cell(x, y, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var who := Who.new()
	who.position = Vector3(13.5, 1.0, 13.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	_check(placed.put_at(who, "tools:door", Vector3i(15, 1, 10), 40, -1, false, 2), "a door is set into the north wall by its corner")
	var door: Dictionary = placed.things[-1]
	_check(door.cell == Vector3i(15, 1, 10) and door.turn % 2 == 0, "in the wall's plane: %s" % [door])
	var own := placed.opening_cells(door)
	var wrong: Array = []
	for y in range(1, 5):
		for z in range(9, 18):
			for x in range(9, 18):
				for face in range(-1, 4):
					var found: Array = placed.opening_spot(who, door, Vector3i(x, y, z), face)
					if found[0] == null:
						continue
					var spot: Vector3i = found[0]
					var turn: int = found[1]
					var in_wall := true
					for c: Vector3i in placed.volume_of(door.item, spot, turn):
						if not (w.is_solid(c.x, c.y, c.z) or own.has(c)):
							in_wall = false
					var plane_ok := turn % 2 == 0 if spot.z == 10 or spot.z == 16 else turn % 2 == 1
					if not in_wall or not plane_ok:
						wrong.append([Vector3i(x, y, z), face, found])
	_check(wrong.is_empty(), "held anywhere near, it goes into a wall in its plane: %s" % [wrong.slice(0, 4)])
	_check(placed.opening_spot(who, door, Vector3i(16, 1, 10), -1)[1] % 2 == 0,
		"held over the corner's top, it stays in the plane of the wall it was in")
	_check(placed.opening_spot(who, door, Vector3i(16, 1, 10), 2)[1] % 2 == 0
		and placed.opening_spot(who, door, Vector3i(16, 1, 10), 3)[1] % 2 == 1,
		"over the corner's face, in the plane of that face's wall")
	_check(placed.opening_spot(who, door, Vector3i(13, 1, 13), -1)[0] == null, "in the middle of the room it has no place")
	# A door cut into the end of a wall (x 30..34 at z 30), held over its own cell, stays.
	for y in range(1, 4):
		for x in range(30, 35):
			w.set_cell(x, y, 30, Mat.STONE)
	who.position = Vector3(32.5, 1.0, 32.5) * WorldData.CELL
	who.inventory.add("tools:door", 1)
	_check(placed.put_at(who, "tools:door", Vector3i(34, 1, 30), 40, -1, false, 2) and placed.things[-1].cell == Vector3i(34, 1, 30),
		"a door is set into a wall's end: %s" % [placed.things[-1]])
	var end: Dictionary = placed.things[-1]
	var kept: Array = placed.opening_spot(who, end, Vector3i(34, 1, 30), 2)
	_check(kept[0] == end.cell and kept[1] % 2 == 0, "held over its own cell it stays there: %s" % [kept])


## A door or a window goes only where each of its columns is in a wall, or in a doorway left
## in one (user 2026-11-27): never on the ground before a house its wall is too short for,
## never on a floor with no walls, whatever the level the player stands at; a doorway is
## filled as it is left.
func _test_doors_only_in_walls() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	# A house on a floor one up: walls three high, x 10..14, z 10..13; a bare floor x 30..35, z 30..35.
	for x in range(10, 15):
		for z in range(10, 14):
			w.set_cell(x, 1, z, Mat.STONE)
			if x == 10 or x == 14 or z == 10 or z == 13:
				for y in range(2, 5):
					w.set_cell(x, y, z, Mat.STONE)
	for x in range(30, 36):
		for z in range(30, 36):
			w.set_cell(x, 1, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var who := Who.new()
	var out: Array = []
	var house := 0
	for stand: Vector3 in [Vector3(16.5, 1.0, 15.5), Vector3(12.5, 2.0, 11.5)]:
		who.position = stand * WorldData.CELL
		for id: String in ["tools:door", "tools:door_3x3"]:
			for y in range(1, 4):
				for z in range(8, 16):
					for x in range(8, 17):
						var found: Array = placed.put_spot(who, id, Vector3i(x, y, z), 40)
						if found[0] == null:
							continue
						house += 1
						# Each column of it has a block of the walls (over the floor) to cut.
						var columns := {}
						for c: Vector3i in placed.volume_of(id, found[0], found[1]):
							var key := Vector2i(c.x, c.z)
							columns[key] = columns.get(key, false) or w.is_solid(c.x, c.y, c.z) and c.y > 1
						if columns.values().has(false):
							out.append([id, stand, Vector3i(x, y, z), found])
	_check(house > 0 and out.is_empty(), "round a house every door goes into its walls (%d), none before them: %s" % [house, out.slice(0, 3)])
	who.position = Vector3(16.5, 1.0, 11.5) * WorldData.CELL
	_check(placed.put_spot(who, "tools:door_3x3", Vector3i(15, 2, 12), 40)[0] == null
		and placed.put_spot(who, "tools:door_3x3", Vector3i(16, 1, 12), 40)[0] == null,
		"a gate three wide has no place by a wall with two cells between its corners, nor before it")
	var bare: Array = []
	for stand: Vector3 in [Vector3(32.5, 2.0, 32.5), Vector3(37.5, 1.0, 32.5)]:
		who.position = stand * WorldData.CELL
		for id: String in ["tools:door", "tools:door_2x2", "tools:window"]:
			for y in range(1, 4):
				for z in range(28, 38):
					for x in range(28, 38):
						var found: Array = placed.put_spot(who, id, Vector3i(x, y, z), 40)
						if found[0] != null:
							bare.append([id, stand, Vector3i(x, y, z), found])
	_check(bare.is_empty(), "on a floor with no walls no door or window goes, from on it or beside it: %s" % [bare.slice(0, 3)])
	# A doorway two wide left in a wall along x at z 20 (x 20..21): a door two wide aimed at
	# its first cell fills it, cutting nothing.
	for y in range(1, 4):
		for x in range(16, 26):
			if x < 20 or x > 21:
				w.set_cell(x, y, 20, Mat.STONE)
	who.position = Vector3(20.5, 1.0, 23.5) * WorldData.CELL
	var gate: Array = placed.put_spot(who, "tools:door_2x2", Vector3i(20, 1, 20), 40, -1, false, 2)
	_check(gate[0] == Vector3i(20, 1, 20) and gate[1] % 2 == 0, "a doorway is filled as it is left: %s" % [gate])
