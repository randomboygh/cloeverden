extends "res://tools/shot/shot_bag.gd"
## The build and farming modes, gestures and the death screen in a shot.
## A part of tools/shot.gd (its chain of parts is told there).

const BoardWindow := preload("res://src/client/ui/things/board_window.gd")
const PlansCopy := preload("res://src/shared/game/plans/plans.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Dice := preload("res://src/shared/game/dice.gd")


## The build mode, the saplings and the farming mode.
## A map to show on a book's page (24 × 24 points): meadow, a river from the north, a road, a pine wood and a red
## cross where something is buried.
static func sample_map() -> String:
	var dyes := PackedStringArray(["plants:dye_green", "plants:dye_blue", "plants:dye_ochre", "plants:dye_red", "plants:dye_brown"])
	var points := PackedByteArray()
	points.resize(24 * 24)
	for y in 24:
		for x in 24:
			var p := 0
			var river := 6 + int(2.0 * sin(y * 0.45)) + y / 6
			if absi(x - river) <= 1:
				p = 1 + 3 * 1 + (0 if x == river else 1)
			elif y == 15 and x > river:
				p = 1 + 3 * 4 + 1
			elif x >= 15 and y <= 9 and (x + y) % 3 != 0:
				p = 1 + 3 * 0 + 2
			elif (x * 7 + y * 5) % 11 == 0:
				p = 1 + 3 * 0 + 0
			if (x - 18 == y - 19 or x - 18 == 19 - y) and absi(x - 18) <= 2:
				p = 1 + 3 * 3 + 1
			points[y * 24 + x] = p
	return Picture.write(dyes, points)


func _build_and_farm(shot: Dictionary) -> void:
	if shot.has("build_mode"):
		# The build mode with blocks and parts of a house in the bag, planks chosen, and
		# a stroke held: drawing a wall over the ghost's room, or taking the ghost off.
		var inv = main.host.player.inventory
		# `kit`: the bag emptied and these things put in first (the palette tabs' shots: decor and lights).
		if shot.has("kit"):
			for i in inv.slots.size():
				inv.take_slot(i, 9999)
		for st in shot.get("kit", []) + [["materials:planks", 60], ["materials:brick", 40], ["materials:log_wall", 30], ["materials:cut_stone", 30],
				["materials:wattle", 20], ["materials:glass", 12], ["tools:door", 2], ["tools:window", 3], ["tools:wooden_bed", 1],
				["tools:chest", 1], ["tools:table", 1], ["tools:stool", 2], ["tools:fireplace", 1], ["tools:stairs", 2],
				["materials:paving", 40], ["materials:boardwalk", 40]]:
			# Topped up to the count: a run of shots does not fill the bag with more of them.
			if Items.has(st[0]) and inv.count(st[0]) < st[1]:
				inv.add(st[0], st[1] - inv.count(st[0]))
		var chosen: String = shot.get("block", "materials:planks")
		if inv.count(chosen) == 0:
			# A slot for it: the bag of a shot's start may be full.
			inv.take_slot(inv.slots.size() - 1, 9999)
			inv.add(chosen, 40)
		# Until the client's copy of the bag has them too.
		for i in 30:
			await process_frame
		main.build.set_kind(shot.get("kind", "line"))
		if shot.has("height"):
			main.build.set_height(shot.height)
		main.build.thick = shot.get("thick", 1)
		main.build.form = shot.get("form", 0)
		main.build.enter(shot.get("block", "materials:planks"))
		if shot.has("filter"):
			# A palette tab other than the chosen item's (BuildPalette.FILTERS).
			main.build.set_filter(shot.filter)
		# A light under the ceiling (the panel's «Под потолок», BuildMode.set_hang_up).
		main.build.set_hang_up(shot.get("hang_up", false))
		main.build.set_erasing(shot.build_mode == "erase")
		if shot.build_mode == "replace":
			# Drawing → erasing → replacing (the panel's button pressed twice).
			main.build.next_mode()
			main.build.next_mode()
		var feet := Vector3i((main.player.position / CELL).floor())
		var s := {"plan": main.build.kind, "first": feet + Vector3i(-6, 0, -9), "last": feet + Vector3i(-6, 0, -1)}
		if shot.build_mode == "erase" and shot.get("erase_wall", false):
			# Along the room's brick wall, as replacing does: the blocks built marked to be taken down.
			s = {"plan": "line", "first": feet + Vector3i(-8, 0, -7), "last": feet + Vector3i(-2, 0, -7)}
		elif shot.build_mode == "erase":
			s = {"plan": "line", "first": feet + Vector3i(-5, 0, -9), "last": feet + Vector3i(0, 0, -9)}
		elif shot.build_mode == "replace":
			# Along the brick wall north of the room's corner (places.build_room).
			s = {"plan": "line", "first": feet + Vector3i(-8, 0, -7), "last": feet + Vector3i(-2, 0, -7)}
		elif main.build.kind in ["plane", "cube", "flatten"]:
			# On the ground (a floor or a room stand on it), or the ground itself flattened.
			var y := -1 if main.build.kind == "flatten" else 0
			s = {"plan": main.build.kind, "first": feet + Vector3i(2, y, -3), "last": feet + Vector3i(6, y, 1)}
		if shot.has("stroke_at"):
			# The stroke held: [first, last] from the feet.
			s = {"plan": main.build.kind, "first": feet + shot.stroke_at[0], "last": feet + shot.stroke_at[1]}
		if shot.has("road_ghosts"):
			# Roads drawn by the server as a blueprint (Plans.road_cells), not built:
			# [item, kind, first, last] from the feet, at the level of the feet.
			var hp = main.host.player
			for rg: Array in shot.road_ghosts:
				hp.hands = [rg[0], ""]
				hp.active = 0
				main.session.plans.draw(main.session.actions, hp, rg[1], feet + rg[2], feet + rg[3], 1)
			hp.hands = [shot.get("block", "materials:planks"), ""]
			for i in 30:
				await process_frame
		if shot.has("flights"):
			# Flights drawn by the server and built at once: [form, kind, first, last, height]
			# from the feet, no stroke held; the panel shows the last.
			var hp = main.host.player
			hp.hands = ["materials:planks", ""]
			hp.active = 0
			for fl: Array in shot.flights:
				# An optional sixth field: the block of that one (a roof of tiles over walls of planks).
				var item: String = fl[5] if fl.size() > 5 else "materials:planks"
				hp.hands = [item, ""]
				var drawn: Array = main.session.plans.cells.keys()
				# An eighth field true: cut into a slope and stood on it by the rule of uneven ground, as a stroke is.
				main.session.plans.draw(main.session.actions, hp, fl[1], feet + fl[2], feet + fl[3], fl[4], 1, false, fl[0],
					fl.size() > 7 and fl[7])
				if not shot.get("ghost", false) or fl.size() > 6 and not fl[6]:
					# A seventh field false: this one built even in a shot of ghosts (the walls under a roof's ghost).
					var made := Mat.index(Items.get_item(item).get("place", ""))
					for c: Vector3i in main.session.plans.cells.keys():
						if not drawn.has(c):
							main.session.actions.build_cell(c, made, main.session.plans.form_at(c))
					var new_cells: Array = main.session.plans.cells.keys().filter(func(c: Vector3i) -> bool: return not drawn.has(c))
					main.session.plans.erase(main.session.actions, hp, new_cells)
			hp.hands = ["materials:planks", ""]
			if shot.flights[-1][1] == "roof":
				main.build.roof_kind = shot.flights[-1][0] & 3
			else:
				main.build.set_form(shot.flights[-1][0] & 3, shot.flights[-1][0] & 32 != 0)
			main.build.set_kind(shot.flights[-1][1])
			main.build.set_height(shot.flights[-1][4])
			for i in 30:
				await process_frame
		if shot.has("building_copy"):
			await _building_copy(shot.building_copy, feet)
		for i in 3:
			await process_frame
		if shot.has("build_floor"):
			# The level buttons stepped by floors (ChunkStreamer.build_floor).
			main.chunks.floors_on = true
			main.chunks.build_floor = shot.build_floor
			for i in 30:
				await process_frame
		if not shot.has("flights") and shot.get("stroke", true):
			main.build.show_stroke(s)
			# On a touch screen the cursor goes CURSOR_TIME after the last touch: kept here,
			# as a finger held on would.
			main.controls._cursor_clock = 1e9
		if shot.has("hold_new"):
			# A thing new from the bag held up where it goes (a stroke with "put", its finger
			# off the screen): [item, from the feet, fits, (a light's hang)]; not fitting, its cells shown red.
			var at: Vector3i = feet + shot.hold_new[1]
			main.controls.stroke = {"button": MOUSE_BUTTON_LEFT, "dig": false, "pos": Vector2(-100, -100),
				"held": true, "pending": false, "put": shot.hold_new[0], "from": Vector2(-100, -100), "ms": 0,
				"up": true, "aim": at, "turn": 0, "kept": false, "spot": null, "shown": null,
				"hang": int(shot.hold_new[3]) if shot.hold_new.size() > 3 else 0}
			for i in 3:
				await process_frame
			if not shot.hold_new[2]:
				main.build._frame(shot.hold_new[0], at, 0, false)
		if shot.has("lone"):
			# The ghost of a lone column drawn by the server: [form, from the feet, height];
			# `tapped`: then tapped on the screen, as a player turns it (BuildMode.turn_slope, Protocol.PLAN_TURN).
			var hp = main.host.player
			hp.hands = ["materials:planks", ""]
			hp.active = 0
			var c: Vector3i = feet + shot.lone[1]
			main.session.plans.erase(main.session.actions, hp, main.session.plans.cells.keys())
			main.session.plans.draw(main.session.actions, hp, "line", c, c, shot.lone[2], 1, false, shot.lone[0])
			for i in 30:
				await process_frame
			print("lone forms before: ", _forms_over(c))
			if shot.get("tapped", false):
				var on: Vector2 = main.view.screen_of((Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL)
				_finger(true, on)
				for f in 3:
					await process_frame
				_finger(false, on)
				for i in 30:
					await process_frame
				print("lone forms after: ", _forms_over(c))
		if shot.has("ghosts"):
			await _ghost_things(shot.ghosts, feet)
		if shot.has("undo"):
			await _undo_wall(shot.undo, feet)
		if shot.has("need"):
			await _need_wall(feet)
		if shot.has("pick"):
			# The eyedropper on (BuildMode.picking); with a point from the feet in cells, a
			# finger then taps there and takes what is there into the hand (pick_at).
			main.build.set_picking(true)
			if shot.pick is Vector3:
				var on: Vector2 = main.view.screen_of((Vector3(feet) + shot.pick) * CELL)
				_finger(true, on)
				for f in 3:
					await process_frame
				_finger(false, on)
				for f in 30:
					await process_frame
				print("pick: chosen %s, picking %s" % [main.build.chosen(), main.build.picking])
		if shot.has("replace"):
			await _replace_wall(shot.replace, s)
		if shot.get("erase_send", false):
			# The eraser's stroke sent (Plans.draw with erase_it): the wall's blocks marked.
			main.net.request(load("res://src/shared/net/protocol.gd").PLAN, [s.plan, s.first, s.last,
				main.build.height, 1, true, 0, main.build.levels()])
			await _wait_ms(1200)
		if shot.has("lacking"):
			# «Сделать недостающее» (backlog 2з item 5): the setting on, a workbench south of the
			# player and logs in the bag; with `press` the button is pressed once the room is laid.
			var hinv = main.host.player.inventory
			# Only what it gives in the bag (a shot's bag is full of everything).
			for i in hinv.slots.size():
				hinv.take_slot(i, 9999)
			for st: Array in shot.lacking.get("give", []):
				hinv.add(st[0], st[1])
			await _wait_ms(500)
			main.build.choose(shot.get("block", "materials:planks"))
			for id: String in shot.lacking.get("know", []):
				main.host.workshop.knowledge._known[id] = true
				main.workshop.knowledge._known[id] = true
			var bench: Vector3i = main.session.placed.spot_near(main.player.position + Vector3(1.5, 0.0, 1.5))
			if bench.y >= 0:
				main.session.placed.put("tools:workbench", bench)
			main.settings.set_value("build_make_lacking", true)
			await _wait_ms(800)
		if shot.has("room_door"):
			# The stroke let go as a player's (BuildMode.end_stroke) with the setting «Дверь в
			# комнате» on or off: a room drawn gets the ghost of a door of the bag (Plans.room_door).
			main.settings.set_value("build_room_door", shot.room_door)
			main.build.end_stroke(s)
			await _wait_ms(1500)
			if shot.get("lacking", {}).get("auto", false):
				# Until the build mode counted the room (BuildMode.need), then the auto build on
				# with «Создавать недостающие блоки»: it builds, queues the planks it lacks, waits.
				await _wait_ms(1500)
				main.build.toggle_auto()
				await _wait_ms(int(shot.lacking.get("wait_ms", 6000)))
				print("lacking: auto %s blocks %d" % [main.build.auto, main.workshop.who.inventory.count("materials:planks")])
				print("lacking: queue %s" % [main.workshop.queue.jobs.map(func(j: Dictionary) -> String: return j.recipe)])
		if shot.has("tap_thing"):
			await _tap_thing(shot.tap_thing, feet)
		if shot.has("press"):
			# A finger pressed on a touch screen with a thing of the bag chosen (2026-11-26):
			# [item, the world point aimed at from the feet, in cells]. The finger presses
			# there and the thing shows there (BuildMode.start_stroke, _drag_new); it is
			# let go after the shot without setting it down.
			if inv.count(shot.press[0]) == 0:
				if inv.room_for(shot.press[0]) == 0:
					# A slot for it: the bag of a run of shots is full by now.
					inv.take_slot(inv.slots.size() - 1, 9999)
				inv.add(shot.press[0], 1)
				# Until the client's copy of the bag has it too.
				for i in 30:
					await process_frame
			main.build.choose(shot.press[0])
			for i in 3:
				await process_frame
			var aim: Vector2 = main.view.screen_of((Vector3(feet) + shot.press[1]) * CELL)
			_finger(true, aim)
			for i in 20:
				await process_frame
			var held: Dictionary = main.controls.stroke
			print("press: chosen %s, stroke %s, aim %s, spot %s, turn %s, face %s" % [main.build.chosen(), held.keys(),
				held.get("aim"), held.get("spot"), held.get("shown"), held.get("face")])
		if shot.has("second_turn"):
			# A second finger turns the thing pressed `second_turn` quarters (BuildMode.turn_carried).
			for k in absi(shot.second_turn):
				main.build.turn_carried(main.controls.stroke, signi(shot.second_turn))
			for i in 10:
				await process_frame
		if shot.has("opening"):
			await _move_opening(shot.opening, feet)
		if shot.has("press") or shot.has("lone") or shot.has("opening") or shot.has("ghosts") or shot.has("undo") or shot.has("need") \
				or shot.has("pick") or shot.has("replace") or shot.has("tap_thing") or shot.has("erase_wall"):
			# The toasts of the recipes the things put into the bag taught, off the view.
			main.hud.toasts.clear()
			for i in 3:
				await process_frame
	if shot.has("sapling_tree"):
		# The oak sapling at its last stage east of the farm (TestGround.SAPLINGS) grown
		# by the server into a young tree ("young") or a tree ("grown", "felled"), and
		# then, for "felled", felled.
		var sa = main.session.actions
		var cell := Vector3i(TestGround.SAPLINGS.position.x, 0, TestGround.SAPLINGS.position.y + 4)
		for i in 120:
			var y: int = main.session.world.surface_y(cell.x, cell.z) - 1
			if y > 0 and main.session.world.field_at(Vector3i(cell.x, y, cell.z)) != null:
				cell.y = y
				break
			await process_frame
		var found: Variant = main.session.world.field_at(cell)
		if not found is Array:
			# An earlier shot of this run grew the sapling into a tree, and the world is not made anew
			# between shots: its record is gone. Each `sapling_tree` shot is taken in a run of its own.
			push_warning("the sapling at %s is gone (an earlier sapling_tree shot grew it); run this shot alone" % [cell])
			return
		var f: Array = found
		if shot.sapling_tree == "young":
			# Both saplings' last stages: the oak and, 4 cells east, the spruce.
			for c in [cell, cell + Vector3i(4, 0, 0)]:
				var g: Array = main.session.world.field_at(c)
				g[1] = Plants.BY_ID[g[0]].grow_days * Plants.BY_ID[g[0]].young
				sa.grow_young(c)
		else:
			f[1] = Plants.BY_ID[f[0]].grow_days
			sa.grow_tree(cell)
		for i in 150:
			await process_frame
		if shot.sapling_tree == "felled":
			sa.fell(main.host.player, cell + Vector3i.UP)
		for i in 30:
			await process_frame
	if shot.has("sprout"):
		# The felled clearing's stumps (places.clearing, `fell`) a warm year on (ActionsNature.sprout_stumps):
		# "stump" as felled, "young" the broadleaf one a young tree, "grown" that grown up (the conifer's stays).
		var na = main.actions
		for i in 30:
			await process_frame
		for c: Vector3i in places.felling_at:
			na.sprout_stumps(WorldData.chunk_key(c.x, c.z), c.z)
		if shot.sprout != "stump":
			na.clock.warm_days += ceili(10.0 * na.warm_year())
			for c: Vector3i in places.felling_at:
				na.sprout_stumps(WorldData.chunk_key(c.x, c.z), c.z)
		if shot.sprout == "grown":
			for i in 20:
				na.grow_fields(10.0, 0.0)
		for i in 150:
			await process_frame
	if shot.has("farm_mode"):
		# The farming mode by the test world's farm: seeds, a bush, a hoe, a can of water
		# and a sickle in the bag, marks of every work drawn by the server (to till and
		# sow on the grass west, to water the dry beds, to reap the ripe row), and a
		# stroke of the work chosen held over the grass.
		var who = main.host.player
		var inv = who.inventory
		for st in [["plants:grain", 30], ["plants:raspberry_bush", 2], ["plants:currant_bush", 2], ["plants:grass_seeds", 8],
				["tools:stone_hoe", 1], ["tools:watering_can_full", 1], ["tools:copper_sickle", 1]]:
			if Items.has(st[0]):
				inv.add(st[0], st[1])
		for i in 3:
			await process_frame
		var plans = main.session.plans
		var sa = main.session.actions
		# On the ground, once its chunk is made.
		var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
		for i in 60:
			if main.world.surface_y(col.x, col.y) > 0:
				break
			await process_frame
		main.player.position.y = main.world.surface_y(col.x, col.y) * CELL
		who.position = main.player.position
		var feet := Vector3i((main.player.position / CELL).floor())
		# "plain": the mode alone, no marks and no stroke (the drops and sparkles over the beds, BedMarks).
		var plain: bool = shot.farm_mode == "plain"
		if plain:
			# The western half of the farm's growing crops dry, for the drops.
			for key: Vector2i in [Vector2i(4, 1)]:
				for c: Vector3i in sa.world.fields_in(key).keys():
					var f: Array = sa.world.field_at(c)
					if c.x < 72 and f[0] != "" and not Plants.ripe(f[0], f[1]):
						f[2] = 0.0
						sa._look_wet(c, false)
		else:
			plans.mark(sa, who, "till", feet + Vector3i(-9, 0, 1), feet + Vector3i(-4, 0, 1), false)
			who.hands = ["plants:grain", ""]
			who.active = 0
			plans.mark(sa, who, "sow", feet + Vector3i(-9, 0, 3), feet + Vector3i(-6, 0, 5), true)
			who.hands = ["", ""]
			plans.mark(sa, who, "water", Vector3i(64, feet.y, 16), Vector3i(75, feet.y, 18), true)
			plans.mark(sa, who, "reap", Vector3i(64, feet.y, 26), Vector3i(75, feet.y, 26), false)
		for i in 3:
			await process_frame
		main.farm.filter = shot.get("filter", "all")
		main.farm.shape = shot.get("shape", "square")
		main.farm.enter("plants:grain")
		if shot.has("work"):
			main.farm.set_work(shot.work)
		main.farm.set_erasing(shot.farm_mode == "erase")
		for i in 3:
			await process_frame
		if not plain:
			main.farm.show_stroke({"plan": "farm", "first": feet + Vector3i(-3, 0, 3), "last": feet + Vector3i(-1, 0, 6)})
		if shot.has("farm_button"):
			# Only marks of one work right by the player, for the action button's word
			# (FarmMode.button_name); «sow» with no hoe in the bag sows wild.
			main.farm.show_stroke({"plan": "farm", "first": feet, "last": feet})
			plans.clear(sa, who, true)
			match shot.farm_button:
				"till":
					plans.mark(sa, who, "till", feet + Vector3i(-3, 0, 1), feet + Vector3i(-1, 0, 1), false)
				"sow":
					inv.remove("tools:stone_hoe", inv.count("tools:stone_hoe"))
					who.hands = ["plants:grain", ""]
					plans.mark(sa, who, "sow", feet + Vector3i(-3, 0, 1), feet + Vector3i(-1, 0, 2), true)
					who.hands = ["", ""]
				"water":
					plans.mark(sa, who, "water", Vector3i(64, feet.y, 26), Vector3i(75, feet.y, 26), false)
				"reap":
					plans.mark(sa, who, "reap", Vector3i(64, feet.y, 26), Vector3i(75, feet.y, 26), false)
			main.farm.auto = false
			for i in 3:
				await process_frame
			main.hud.refresh_action()
	if shot.has("farm_wild"):
		# Crops sown wild on the grass south-west of the player (a row each, its stages
		# west to east), beside a row of the same on beds.
		var who = main.host.player
		var sa = main.session.actions
		var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
		for i in 60:
			if main.world.surface_y(col.x, col.y) > 0:
				break
			await process_frame
		var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
		# A 4x3 patch of wheat on beds west, the same sown wild on the grass east; both
		# watered and grown by the rules (FarmActions.grow_fields): of the wild one only
		# about WILD_SPROUTS come up.
		var item: Dictionary = Items.get_item("plants:grain")
		var c: Dictionary = Plants.BY_ID.get(item.get("crop", ""), {})
		who.inventory.add("plants:grain", 30)
		for dz in 3:
			for dx in 4:
				for wild in [false, true]:
					var cell := feet + Vector3i(dx + (1 if wild else -5), 0, 2 + dz)
					cell.y = main.world.surface_y(cell.x, cell.z) - 1
					if not wild:
						sa.till(who, [cell] as Array[Vector3i], "tools:stone_hoe")
					if sa.can_sow(item, cell):
						sa.sow(who, item, cell)
						sa.wet(cell, sa.clock.now() + 100.0)
		sa.grow_fields(c.get("grow_days", 1.0) * shot.get("grown", 1.0), 0.0)
		var up := 0
		for dz in 3:
			for dx in 4:
				var cell := feet + Vector3i(dx + 1, 0, 2 + dz)
				cell.y = main.world.surface_y(cell.x, cell.z) - 1
				up += 1 if sa.crop_on(cell) != "" else 0
		print("farm_wild: %d of 12 wild came up" % up)
		for i in 30:
			await process_frame
	if shot.has("farm_fed"):
		# Two 4x3 patches of beds north of the player, wheat on the west one and bare beds east;
		# the north half of each fertilised (a heap of compost on each bed, Props.show_fed), all
		# watered and grown `farm_fed` of the wheat's days by the rules.
		var who = main.host.player
		var sa = main.session.actions
		var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
		for i in 60:
			if main.world.surface_y(col.x, col.y) > 0:
				break
			await process_frame
		var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
		var item: Dictionary = Items.get_item("plants:grain")
		var compost: Dictionary = Items.get_item("plants:compost")
		var c: Dictionary = Plants.BY_ID.get(item.get("crop", ""), {})
		who.inventory.add("plants:grain", 30)
		who.inventory.add("plants:compost", 30)
		for dz in 3:
			for dx in 4:
				for side in [0, 1]:
					var cell := feet + Vector3i(dx + (1 if side == 1 else -5), 0, -5 + dz)
					cell.y = main.world.surface_y(cell.x, cell.z) - 1
					sa.till(who, [cell] as Array[Vector3i], "tools:stone_hoe")
					if dz < 2:
						sa.fertilise(who, compost, cell)
					if side == 0 and sa.can_sow(item, cell):
						sa.sow(who, item, cell)
					sa.wet(cell, sa.clock.now() + 100.0)
		sa.grow_fields(c.get("grow_days", 1.0) * float(shot.farm_fed), 0.0)
		for i in 30:
			await process_frame
		print("farm_fed: heaps shown in %d chunks" % main.props._fed_nodes.size())
	if shot.has("water_cans"):
		# Three 5x3 patches of dry beds south of the player (west, middle, east), level with the feet, the middle bed of
		# each watered by one swing of a can by the rules: the wooden can (one bed), the copper one
		# (three) and the iron one (five).
		var who = main.host.player
		var sa = main.session.actions
		var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
		for i in 60:
			if main.world.surface_y(col.x, col.y) > 0:
				break
			await process_frame
		var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
		var cans := ["tools:watering_can_full", "tools:copper_watering_can_full", "tools:iron_watering_can_full"]
		for k in 3:
			var mid := feet + Vector3i(-7 + 7 * k, 0, 4)
			for dz in [-1, 0, 1]:
				for dx in [-2, -1, 0, 1, 2]:
					var cell := mid + Vector3i(dx, 0, dz)
					# Level with the feet: earth below, air above, so a swing finds every bed.
					for y in range(feet.y - 3, feet.y + 4):
						var m := Mat.DIRT if y < feet.y else (Mat.BED if y == feet.y else Mat.AIR)
						if main.world.get_cell(cell.x, y, cell.z) != m:
							main.world.set_material(cell.x, y, cell.z, m)
							sa.cell_changed.emit(Vector3i(cell.x, y, cell.z))
			mid.y = feet.y
			who.inventory.add(cans[k], 1)
			# One swing's beds as a player standing just north of the patch waters them (a row
			# across the way for the cans with `area_row`), watered by the rules.
			var stood: Vector3i = who.feet_cell
			who.feet_cell = Vector3i(mid.x, mid.y + 1, mid.z - 2)
			var t: Dictionary = Items.get_item(cans[k])
			var row: Array[Vector3i] = []
			for c in sa.row_cells(who, mid, t.get("area", 1)):
				if sa.can_water(c):
					row.append(c)
			who.feet_cell = stood
			sa.water(who, row, cans[k])
		for i in 30:
			await process_frame
	if shot.has("ripe_beds"):
		# Patches of beds round the player, each [west, north, width, depth (cells from the feet), seed item], sown,
		# watered and grown ripe by the rules (the scarecrow and the crows, tools/scarecrow).
		var who = main.host.player
		var sa = main.session.actions
		var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
		for i in 60:
			if main.world.surface_y(col.x, col.y) > 0:
				break
			await process_frame
		var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
		# In winter nothing is sown nor grows on open beds: sown and ripened in the autumn before it, the crops stand
		# through it above the snow, as in the game.
		var season: int = sa.clock.season
		if season == sa.WINTER:
			sa.clock.season = season - 1
		var most := 0.0
		for patch: Array in shot.ripe_beds:
			var item: Dictionary = Items.get_item(patch[4])
			most = maxf(most, Plants.BY_ID.get(item.get("crop", ""), {}).get("grow_days", 1.0))
			who.inventory.add(patch[4], patch[2] * patch[3])
			# A patch tilled in one swing (a swing a bed tires the hands out on big patches).
			var cells: Array[Vector3i] = []
			for dz in patch[3]:
				for dx in patch[2]:
					var cell := feet + Vector3i(patch[0] + dx, 0, patch[1] + dz)
					cell.y = main.world.surface_y(cell.x, cell.z) - 1
					cells.append(cell)
			sa.till(who, cells, "tools:stone_hoe")
			for cell: Vector3i in cells:
				if sa.can_sow(item, cell):
					sa.sow(who, item, cell)
				sa.wet(cell, sa.clock.now() + 100.0)
		# The grass's fibre that the tilling left on the beds picked up, as a player walking over them does.
		for key: Vector2i in main.world.drops.keys():
			var lying: Array = main.world.drops[key]
			for i in range(lying.size() - 1, -1, -1):
				var on := Vector3i((lying[i][1] / CELL + Vector3.UP * 0.1).floor()) + Vector3i.DOWN
				if main.world.field_at(on) != null:
					main.world.take_drop(key, i)
			sa.drops_changed.emit(key)
		for i in 4:
			sa.grow_fields(most * 0.5, 0.0)
		sa.clock.season = season
		# A tended garden: the weeds that came up while the crops grew pulled (ActionsFarm.weed, without the swing).
		for key: Vector2i in main.world.fields:
			for cell: Vector3i in main.world.fields[key]:
				var f: Variant = main.world.field_at(cell)
				if f != null and sa.weeds_of(f) > 0.0:
					sa._put(f, sa.F_WEEDS, 0.0)
			sa.looks_changed.emit(key)
		var ripe := 0
		for key: Vector2i in main.world.fields:
			for cell: Vector3i in main.world.fields[key]:
				ripe += 1 if sa.ripe_at(cell) else 0
		print("ripe_beds: %d ripe" % ripe)
		# `giants` [[dx, dz], ...]: the square of four ripe beds from that cell off the feet grown into
		# its crop's giant by the rules (ActionsFarm.try_giant), its chance made sure for the shot.
		for at: Array in shot.get("giants", []):
			var cell := feet + Vector3i(at[0], 0, at[1])
			cell.y = main.world.surface_y(cell.x, cell.z) - 1
			_grow_giant(cell)
		for i in 30:
			await process_frame
	if shot.has("irrigation"):
		await _irrigation(shot)
	if shot.has("beds"):
		await _lay_beds(shot.beds)


## Beds that water themselves (ActionsFarm.auto_water, thread «Придумать автополив грядок»), north of
## the player: a ditch a cell deep, its water a level under the beds, running north-south with three columns of carrots on each side of it
## and a fourth and fifth further east, out of its reach; east of them a drip barrel, full, in a square
## of 5x5 beds of wheat and a ring of beds round that square out of its reach. Nothing watered by hand:
## the crops by the ditch and the barrel grow `irrigation` of their days, the others stay sprouts.
func _irrigation(shot: Dictionary) -> void:
	var who = main.host.player
	var sa = main.session.actions
	var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
	for i in 60:
		if main.world.surface_y(col.x, col.y) > 0:
			break
		await process_frame
	var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
	# {irrigation_off}: [dx, dz] the whole layout moved by, off the feet.
	var off: Array = shot.get("irrigation_off", [0, 0])
	var at := func(dx: int, dz: int) -> Vector3i:
		var c := feet + Vector3i(dx + off[0], 0, dz + off[1])
		c.y = feet.y
		return c
	# The ground levelled to the feet's, the ditch dug a cell deep and filled.
	for dz in range(-13, -1):
		for dx in range(-10, 13):
			var c: Vector3i = at.call(dx, dz)
			for y in range(c.y + 1, c.y + 6):
				if main.world.get_cell(c.x, y, c.z) != Mat.AIR:
					sa.world.set_cell(c.x, y, c.z, Mat.AIR)
					sa._changed(Vector3i(c.x, y, c.z))
			if main.world.get_cell(c.x, c.y, c.z) != Mat.GRASS:
				sa.world.set_cell(c.x, c.y, c.z, Mat.GRASS)
				sa._changed(c)
	for dz in range(-12, -2):
		var c: Vector3i = at.call(-5, dz)
		sa.world.set_cell(c.x, c.y, c.z, Mat.AIR)
		sa._changed(c)
		sa.world.set_cell(c.x, c.y - 1, c.z, Mat.WATER)
		sa._changed(c + Vector3i.DOWN)
	var carrots: Dictionary = Items.get_item("plants:carrot_seeds")
	var wheat: Dictionary = Items.get_item("plants:grain")
	who.inventory.add("plants:carrot_seeds", 60)
	who.inventory.add("plants:grain", 60)
	var cells: Array[Vector3i] = []
	var sown := {}
	for dz in range(-11, -3):
		for dx: int in [-9, -8, -7, -6, -4, -3, -2, -1, 0]:
			var c: Vector3i = at.call(dx, dz)
			cells.append(c)
			sown[c] = carrots
	for dz in range(-12, -1):
		for dx in range(3, 10):
			if dx == 6 and dz == -7:
				continue
			var c: Vector3i = at.call(dx, dz)
			cells.append(c)
			sown[c] = wheat
	sa.till(who, cells, "tools:stone_hoe")
	for c: Vector3i in cells:
		if sa.can_sow(sown[c], c):
			sa.sow(who, sown[c], c)
		sa._auto_next[c] = -1.0
	var barrel: Dictionary = main.session.placed.put("tools:drip_barrel", at.call(6, -7) + Vector3i.UP)
	barrel.water = Items.get_item("tools:drip_barrel").rain_water
	main.session.placed.water_changed.emit(barrel)
	var most: float = Plants.BY_ID.get(carrots.crop, {}).get("grow_days", 1.0)
	for i in 4:
		sa.grow_fields(most * float(shot.irrigation) / 4.0, 0.0)
	for key: Vector2i in main.world.fields:
		for c: Vector3i in main.world.fields[key]:
			var f: Variant = main.world.field_at(c)
			if f != null and sa.weeds_of(f) > 0.0:
				sa._put(f, sa.F_WEEDS, 0.0)
		sa.looks_changed.emit(key)
	var wet := 0
	for c: Vector3i in cells:
		wet += 1 if sa.wet_at(c) else 0
	print("irrigation: %d of %d beds wet, the barrel holds %.0f" % [wet, cells.size(), barrel.water])
	for i in 30:
		await process_frame


## A greenhouse (backlog 2g item 21) over a 4x4 patch of beds north of the player, sown with
## wheat, carrots, peas and pumpkins and grown `greenhouse` of their days; east of it a 4x4
## patch outside, sown the same before the season (in winter: bare, its crops lost). In winter
## the crops under glass are sown there (the rules allow it) and live through a step of the beds.
func _greenhouse(shot: Dictionary) -> void:
	if not shot.has("greenhouse"):
		return
	var who = main.host.player
	var sa = main.session.actions
	var col := Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z)
	for i in 60:
		if main.world.surface_y(col.x, col.y) > 0:
			break
		await process_frame
	var feet := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
	var seeds := ["plants:grain", "plants:carrot_seeds", "plants:peas", "plants:pumpkin_seeds"]
	for id: String in seeds:
		who.inventory.add(id, 20)
	var corner := feet + Vector3i(-2, 0, -6)
	var winter: bool = sa.clock.season == 3
	var grown := float(shot.greenhouse)
	for side in [0, 1]:
		if side == 1 and shot.get("greenhouse_alone", false):
			continue
		for dz in 4:
			for dx in 4:
				var cell := corner + Vector3i(dx + side * 6, 0, dz)
				cell.y = main.world.surface_y(cell.x, cell.z) - 1
				sa.till(who, [cell] as Array[Vector3i], "tools:stone_hoe")
	var gh: Dictionary = main.session.placed.put("tools:greenhouse", corner + Vector3i(0, 1, 0))
	print("greenhouse: set at %s, over a bed %.2f" % [gh.cell, main.session.placed.greenhouse_over(corner)])
	for side in [0, 1]:
		if side == 1 and shot.get("greenhouse_alone", false):
			continue
		for dz in 4:
			for dx in 4:
				var cell := corner + Vector3i(dx + side * 6, 0, dz)
				cell.y = main.world.surface_y(cell.x, cell.z) - 1
				var item: Dictionary = Items.get_item(seeds[dz])
				var season: int = sa.clock.season
				if side == 1:
					sa.clock.season = 1
				if sa.can_sow(item, cell):
					sa.sow(who, item, cell)
				sa.clock.season = season
				var f: Variant = main.world.field_at(cell)
				if f != null and f[0] != "":
					f[1] = Plants.BY_ID[f[0]].get("grow_days", 1.0) * grown * (0.7 + 0.3 * ((dx * 7 + dz * 3) % 4) / 3.0)
				sa.wet(cell, sa.clock.now() + 100.0)
	sa.grow_fields(0.05, 0.0)
	var alive := 0
	for dz in 4:
		for dx in 4:
			var cell := corner + Vector3i(dx, 0, dz)
			alive += 1 if sa.crop_on(cell) != "" else 0
	print("greenhouse: %d of 16 crops under glass alive (winter %s)" % [alive, winter])
	for i in 30:
		await process_frame


## Gestures, the windows of signs and the death screen.
func _gesture_and_death(shot: Dictionary) -> void:
	if shot.has("melody"):
		# The player plays the first of the melodies made beforehand on instrument `melody`
		# (an item id), as if the server said so (Instruments.heard): its pose, its notes.
		var tune: Dictionary = load("res://src/shared/game/people/music.gd").presets()[0]
		main.instruments.heard(main.link.my_id(0), shot.melody, tune, "main", 0.0)
		for i in 6:
			await process_frame
	if shot.has("gesture"):
		main.hud.make_gesture(shot.gesture)
		if shot.get("gesture_hold", false):
			# A gesture that ends by its time (a sneeze) and its icon held on through a slow shot.
			main.player._gesture_from = Time.get_ticks_msec() / 1000.0 + 3600.0
		for i in 6:
			await process_frame
	if shot.get("gesture_wheel", false):
		main.hud.toggle_gestures()
		if shot.get("gesture_dances", false):
			main.hud.gesture_wheel.choose("dance")
		for i in 3:
			await process_frame
	if shot.get("sign_window", false):
		for i in 3:
			await process_frame
		main.hud.open_sign(main.placed.at(places.sign_cell))
	if shot.has("book_window"):
		# A book in the bag opened (BookWindow): `book_window` {cover, title, body, map: a sample map drawn,
		# by: 0 the player's own (written), -1 a blank book, else another's, parts: [[by, author, text]] the text
		# in several writers' parts instead of `body`, tab: 1 the text, draw: the cover's painter, see below}.
		var b: Dictionary = shot.book_window
		var by := _number(int(b.get("by", 0)))
		var inv = main.host.player.inventory
		if by < 0:
			inv.add("tools:blank_book", 1, 0, null, Inventory.NORMAL, str(b.get("cover", "")))
		else:
			var author := str(b.get("author", "Randomboy"))
			var parts: Array = [{"by": by, "author": author, "text": str(b.get("body", ""))}]
			if b.has("parts"):
				parts = b.parts.map(func(p: Array) -> Dictionary: return {"by": _number(p[0]), "author": p[1], "text": p[2]})
			inv.add("tools:book", 1, 0, null, Inventory.NORMAL, Books.make_parts("tools:book", str(b.get("cover", "")), by,
				author, str(b.get("title", "")), parts, sample_map() if b.get("map", false) else ""))
		for i in 3:
			await process_frame
		var slot := -1
		for i in inv.slots.size():
			if inv.slots[i] != null and Books.any_book(inv.slots[i][0]):
				slot = i
		main.hud.open_written(slot)
		for i in 3:
			await process_frame
		if int(b.get("tab", 0)) > 0:
			main.hud.sign_window.show_tab(int(b.tab))
		for i in 3:
			await process_frame
		if b.has("draw"):
			# `draw`: the cover in the painter, its colour `draw` (a dye id, "" its own) chosen there.
			main.hud.sign_window.draw_map()
			for i in 4:
				await process_frame
			var m = main.hud.sign_window._map
			m.set_frame(maxi(m._covers.find(str(b.draw)), 0))
			for i in 3:
				await process_frame
	if shot.has("note_board_window"):
		# The nearest board for notes opened (NoteBoardWindow), the written notes `note_board_window` gives ([[by, author,
		# words]]) and two blank ones in the bag first; `note_board_read` k: the note in place k read over it.
		var bag = main.host.player.inventory
		for n: Array in shot.note_board_window:
			bag.add("tools:note", 1, 0, null, Inventory.NORMAL, Notes.make("tools:note", _number(n[0]), n[1], n[2]))
		bag.add("tools:blank_note", 2)
		for i in 3:
			await process_frame
		for e: Dictionary in main.placed.things:
			if Placed.is_note_board(e):
				main.hud.open_note_board(e)
				break
		for i in 6:
			await process_frame
		if shot.has("note_board_read"):
			main.hud.sign_window.read(int(shot.note_board_read))
			for i in 4:
				await process_frame
	if shot.has("board_window"):
		# `card_bots`: the switch of «Testing», bots may be called to the cards and the boards.
		main.settings.card_bots = shot.get("card_bots", false)
		# The board for draughts and chess nearest in the list opened (BoardWindow): the squares touched on it one after
		# another, or {back: n}, the board as it stood after move n; {card: "Qc"}: at cards, that one of the hand touched;
		# {game: 1, rule: 1}: a new party of poker set up, a cup.
		for i in 3:
			await process_frame
		for e: Dictionary in main.placed.things:
			if Placed.party_room(e) > 0:
				main.hud.open_board(e, range(Placed.party_room(e)).filter(func(k: int) -> bool: return Placed.is_played(e, k))[0])
				break
		for i in 6:
			await process_frame
		var bw = main.hud.sign_window
		if shot.board_window is Dictionary and shot.board_window.has("card"):
			bw.play(_cards(shot.board_window.card)[0])
		elif shot.board_window is Dictionary and shot.board_window.has("game"):
			bw._game = int(shot.board_window.game)
			bw._rule = {"durak": 0, "poker": int(shot.board_window.get("rule", 0))}
			bw._show()
		elif shot.board_window is Dictionary and shot.board_window.has("rival"):
			BoardWindow._rival = int(shot.board_window.rival)
			bw._show()
			bw._choices.refresh()
		elif shot.board_window is Dictionary:
			bw._look_back(int(shot.board_window.back))
		else:
			for name: String in shot.board_window:
				bw.board.touch(BoardWindow.Chess.square_of(name))
		for i in 4:
			await process_frame
	if shot.has("music_box_window"):
		# The music box nearest in the list opened (MusicBoxWindow).
		for i in 3:
			await process_frame
		for e: Dictionary in main.placed.things:
			var on := range(e.get("top", []).size()).filter(func(k: int) -> bool: return Placed.is_music_box(e, k))
			if not on.is_empty():
				main.hud.open_music_box(e, on[0])
				break
		for i in 6:
			await process_frame
	if shot.has("note_window"):
		# A player's note opened (OwnNoteWindow, backlog 2о item 4): `note_window` {mode: "write" a blank one in
		# the bag with `body` typed, "mine" one the player wrote, "read" another's in the bag, "ground" another's
		# lying before the player, "hung" another's hung on the wall nearest; body, author}.
		var nw: Dictionary = shot.note_window
		var mode := str(nw.get("mode", "write"))
		var text := Notes.make("tools:note", _number(0) if mode == "mine" else 7, "Randomboy" if mode == "mine" else str(nw.get("author", "Мира")),
			str(nw.get("body", "")))
		var inv = main.host.player.inventory
		if mode in ["write", "mine", "read"]:
			if mode == "write":
				inv.add("tools:blank_note", 3)
			else:
				inv.add("tools:note", 1, 0, null, Inventory.NORMAL, text)
			for i in 3:
				await process_frame
			for i in inv.slots.size():
				if inv.slots[i] != null and inv.slots[i][0] == ("tools:blank_note" if mode == "write" else "tools:note"):
					main.hud.open_own_note(i)
					break
		elif mode == "ground":
			var at: Vector3 = main.player.position + Vector3(0.0, 0.0, 1.0) * main.CELL
			main.world.add_drop("tools:note", at, 0.0, Inventory.drop_data(Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, text)))
			var key := WorldData.chunk_key(floori(at.x / main.CELL), floori(at.z / main.CELL))
			main.session.actions.drops_changed.emit(key)
			for i in 3:
				await process_frame
			main.hud.open_own_note([key, main.world.drops_at(key).size() - 1])
		else:
			for e: Dictionary in main.session.placed.things:
				if Placed.is_note(e):
					main.hud.open_own_note(e.cell)
					break
		for i in 4:
			await process_frame
		if mode == "write" and main.hud.sign_window != null:
			main.hud.sign_window._body.text = str(nw.get("body", ""))
			main.hud.sign_window._changed()
			for i in 2:
				await process_frame
	if shot.has("mirror_window"):
		# The window of the nearest mirror (MirrorWindow): `mirror_window` {"dyes": [[dye, count]] put in the bag
		# first, "looks": the rows stepped to these (Looks fields)}.
		var spec: Dictionary = shot.mirror_window
		for d: Array in spec.get("dyes", []):
			main.host.player.inventory.add(str(d[0]), int(d[1]))
		for i in 3:
			await process_frame
		var near := {}
		for e: Dictionary in main.placed.things:
			if Placed.is_mirror(e) and (near.is_empty() or Vector3(e.cell).distance_to(main.player.position / main.CELL)
					< Vector3(near.cell).distance_to(main.player.position / main.CELL)):
				near = e
		main.hud.open_mirror(near)
		for i in 4:
			await process_frame
		var w = main.hud.sign_window
		for field: String in spec.get("looks", {}):
			w.looks[field] = spec.looks[field]
		w.looks = Looks.at_mirror(w.was, w.looks)
		w._show()
		for i in 6:
			await process_frame
	if shot.has("pole_window"):
		# The window of the nearest carved pole, stone statue or hedge (PoleWindow, StatueWindow, HedgeWindow), the beasts `met` in the book.
		for id: String in shot.get("met", []):
			main.workshop.knowledge.creatures["animals:" + id] = {"seen": 1}
		for e: Dictionary in main.placed.things:
			if Placed.is_carved(e) or Placed.Hedges.is_hedge(e):
				main.hud.open_sign(e)
				break
		for i in 6:
			await process_frame
	if shot.has("bookcase_window"):
		# The list of the books on the nearest bookcase (BookshelfWindow), the written books `bookcase_window` gives
		# ([[cover, title]]) in the bag first.
		var inv = main.host.player.inventory
		for b: Array in shot.bookcase_window:
			inv.add("tools:book", 1, 0, null, Inventory.NORMAL, Books.make("tools:book", b[0], _number(0), "Randomboy", b[1], "", ""))
		for i in 3:
			await process_frame
		var near := {}
		for e: Dictionary in main.placed.things:
			if Placed.is_bookcase(e) and (near.is_empty() or Vector3(e.cell).distance_to(main.player.position / main.CELL)
					< Vector3(near.cell).distance_to(main.player.position / main.CELL)):
				near = e
		main.hud.open_bookcase(near)
		for i in 6:
			await process_frame
		if shot.has("bookcase_read"):
			# `bookcase_read` k: book k of the bookcase read over the list (a guest book opens on «Текст»).
			main.hud.sign_window.read(int(shot.bookcase_read))
			for i in 6:
				await process_frame
		if shot.has("bookcase_sample"):
			# `bookcase_sample` k: sample book k read over the list; `book_tab` its tab.
			main.hud.sign_window.read_sample(int(shot.bookcase_sample))
			for i in 4:
				await process_frame
			if int(shot.get("book_tab", 0)) > 0:
				main.hud.sign_window._reading.show_tab(int(shot.book_tab))
			for i in 3:
				await process_frame
	if shot.has("paint_window"):
		# The window of the gallery's canvas `paint_window` (an item id) painted (places.gallery),
		# the dyes `paint_dyes` ([id, count]) in the bag first (the client's copy takes them a frame later).
		for st: Array in shot.get("paint_dyes", []):
			main.host.player.inventory.add(st[0], st[1])
		for i in 3:
			await process_frame
		for e: Dictionary in main.placed.things:
			if e.item == shot.paint_window:
				main.hud.open_sign(e)
				break
		for i in 3:
			await process_frame
		# `paint_acts`: the tool, brush, filled shapes, frame and dye (its `shade`) chosen, a stroke from
		# point to point ([[x, y], [x, y]]) and «Сохранить» pressed (it turns green a frame later).
		var acts: Dictionary = shot.get("paint_acts", {})
		var pw = main.hud.sign_window
		if not acts.is_empty() and pw != null and pw.get("tools") != null:
			if acts.has("frame"):
				pw.set_frame(acts.frame)
			if acts.has("dye"):
				pw._pick(1 + pw._palette.find(acts.dye) * 3 + acts.get("shade", 1))
			if acts.has("tool"):
				pw.set_tool(acts.tool)
			if acts.has("brush"):
				pw.tools.set_brush(acts.brush)
			if acts.get("solid", false):
				pw.tools.toggle_solid()
			for st: Array in acts.get("strokes", []):
				pw.grid.press(Vector2i(st[0][0], st[0][1]))
				pw.grid.drag(Vector2i(st[1][0], st[1][1]))
				pw.grid.lift(Vector2i(st[1][0], st[1][1]))
			if acts.get("save", false):
				pw.save()
			# `room`: the canvas in its place, `evening` there, its `walls` (RoomView.WALLS).
			if acts.get("room", false):
				pw.room.evening = acts.get("evening", false)
				pw.room.walls = acts.get("walls", 0)
				pw.show_room(true)
			for i in 6:
				await process_frame
	if shot.get("test", false) or shot.get("menu", false) or shot.get("bag", false) or shot.get("chest", false) \
			or shot.get("craft", false) or shot.get("chests", false) or shot.get("campfire", false):
		# The window settles its height a frame after it opens (see InventoryWindow.refresh).
		for i in 3:
			await process_frame
	if shot.get("searched", false):
		# The bag shut after `bag_search`: the storages found glow on (StoreSeek), here as long as the picture takes.
		main.hud.toggle_bag()
		main.hud.chest_marks.seek.hold(Time.get_ticks_msec() + 600000)
	if shot.get("pins", false):
		# The pins over the chests (ChestMarks): there once the player has stood by one a while, or with the bag open.
		var pins = main.hud.chest_marks
		var from := Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < 5000 and (pins._order.is_empty() or not pins._still):
			await process_frame
	if main.hud.system_menu_open():
		# The world behind a system window blurs in over a few frames (CameraRig.ease_menu_blur).
		var since := Time.get_ticks_msec()
		while main.view.menu_blur < 1.0 and Time.get_ticks_msec() - since < 3000:
			await process_frame
	if shot.get("death", false):
		if shot.has("death_loss"):
			# What a death takes here (Rules.death_loss), in place of the bag.
			main.settings.set_value("death_loss", main.rules.DEATH_LOSSES.find(shot.death_loss))
		# The things lost: a few, or the shot's `lose` ([id, count]…).
		for st in shot.get("lose", [["resources:branch", 12], ["resources:fiber", 9], ["plants:raspberry", 23], ["tools:stone_axe", 1], ["resources:flint", 3]]):
			main.host.player.inventory.add(st[0], st[1])
		main.player.position += Vector3(14.0, 0.0, 9.0)
		main.player.position = places.flat_near(main.world, main.player.position)
		# A life of two and a half days, the second in this world.
		var ch = main.host.player
		ch.life = {"walked": 1840.0, "dug": 64.0, "built": 23.0, "trees": 3.0, "got": 212.0, "eaten": 17.0,
			"crafted": 6.0, "jumps": 148.0}
		main.session.clock.day += 2
		ch.born = main.session.clock.day + main.session.clock.time_of_day - 2.4
		ch.deaths = 1
		ch.best_days = 1.2
		if shot.get("fires", false):
			# One's own fire and a teammate's (player 7, «Аня») next to the spawn's.
			var camp = main.session.placed
			var teams = main.session.teams
			teams.seen(7, "Аня")
			teams.invite(7, "Аня", _number(0), 0.0)
			teams.accept(_number(0), "[player_n2]", 7, 0.0)
			for f: Array in [[7, Vector3(6.0, 0.0, 4.0)], [0, Vector3(-5.0, 0.0, 6.0)]]:
				var spot: Vector3i = camp.spot_near(main.player.position + f[1])
				if spot.y >= 0:
					camp.put(camp.CAMPFIRE, spot, {"by": _number(f[0])})
		if shot.get("own_bed", false):
			# One's own bed a little way off: the first place to come back at.
			var beds = main.session.placed
			var at: Vector3i = beds.spot_near(main.player.position + Vector3(-6.0, 0.0, -4.0))
			if at.y >= 0:
				beds.put("tools:fur_bedroll", at, {"by": _number(0)})
		# A death's look (DeathFx.LOOKS) named, and its clock taken on by `death_step` a frame.
		main.death_fx.force = shot.get("death_look", "")
		# The fall played (Player.DEATHS) named.
		main.player.death_force = shot.get("death_anim", "")
		main.death_fx.fixed_step = float(shot.get("death_step", 0.0))
		main.host.player.vitals.health = 0.0
		main.host.player.vitals.satiety = 0.0
		main.host.player.vitals.hurt_by = "hunger"
		for i in 10:
			await process_frame
		if not shot.has("frames_every"):
			# The screen whole, not on its way (a clip has it as the game does).
			main.death_screen.finish()
		if shot.get("away", false):
			# The app sent to the background and back (Away).
			main.away.set_away(true)
			await process_frame
			main.away.set_away(false)
			for i in 3:
				await process_frame
		if shot.get("revive", false):
			# Beside the sack: the place is made a respawn point (the server takes no other).
			var fell: Array = main.host.player.death.at
			main.host.player.home = Vector3(fell[0] - 1.5, fell[1], fell[2] + 1.0)
			main.death_screen.revive(main.host.player.home)
			for i in 30:
				await process_frame


## The copy of a building (the shape «copy», backlog 2з item 7) in a shot: {"box": [first, last] from the feet (the
## surface cells of its corners), "door": a cell from the feet whose wall is cut for a door, "at": the cell from the
## feet the finger is on, "turns", "mirror", "kept" (more copies on the palette), "show": "select" (the box held), "paste" (the copy held there), "laid" (laid by
## the server as a ghost)}.
func _building_copy(bc: Dictionary, feet: Vector3i) -> void:
	var hp = main.host.player
	# Openings set into the walls as a player sets them: [item, the wall's cell from the feet].
	for o: Array in bc.get("openings", []):
		hp.inventory.add(o[0], 1)
		print("opening ", o[0], ": ", main.session.placed.put_at(hp, o[0], feet + o[1], main.session.world.size_y))
	for i in 30:
		await process_frame
	main.build.set_filter("blocks")
	# The copies kept start empty in a shot (`kept` more copies of the same box shown on the palette after it).
	main.build._copies_read = true
	main.build.copies = []
	main.build.set_copying(true)
	if bc.has("ready"):
		# A ready blueprint (decision 231) chosen under its kind's tab: `ready` its id, `repeats`, `swaps`, `furnish`.
		var r := Blueprints.get_record(bc.ready)
		main.build.set_copy_tab(r.kind)
		main.build.choose_ready(r.id)
		main.build.ready_repeats = int(bc.get("repeats", 1))
		main.build.ready_swaps = bc.get("swaps", {})
		main.build.ready_furnish = bc.get("furnish", false)
		main.build.copy_turns = int(bc.get("turns", 0))
		main.build.copy_mirror = bc.get("mirror", false)
		main.build.changed.emit()
		await _show_copy_held(bc, feet)
		return
	main.build.set_copy_tab("")
	var first: Vector3i = feet + bc.box[0]
	var last: Vector3i = feet + bc.box[1]
	if bc.show == "select":
		main.build.select_again()
		main.build.show_stroke({"plan": "copy", "first": first, "last": last, "pos": Vector2.ZERO})
		main.controls._cursor_clock = 1e9
		return
	var got: Dictionary = PlansCopy.capture(main.world, main.placed, main.plans, first, last)
	for i in int(bc.get("kept", 0)):
		main.build.copies.append(got)
	main.build.add_copy(got)
	main.build.copy_turns = int(bc.get("turns", 0))
	main.build.copy_mirror = bc.get("mirror", false)
	main.build.changed.emit()
	print("copy: ", got.get("blocks", []).size(), " blocks, ", got.get("things", []).size(), " things")
	await _show_copy_held(bc, feet)


## The copy chosen held at `bc.at` from the feet (shown as a ghost), or laid there by the server (`show` "laid").
func _show_copy_held(bc: Dictionary, feet: Vector3i) -> void:
	var hp = main.host.player
	var target: Vector3i = feet + bc.at
	var pos: Vector2 = main.view.screen_of((Vector3(target) + Vector3(0.5, 1.0, 0.5)) * CELL)
	if bc.show == "laid" and bc.has("ready"):
		var b = main.build
		print("laid: ", main.session.plans.lay_ready(main.session.actions, hp, b.paste_at(pos), b.ready_id, b.copy_turns,
			b.copy_mirror, b.ready_repeats, b.ready_swaps, b.ready_furnish, true))
		for i in 30:
			await process_frame
		return
	if bc.show == "laid":
		var copy: Dictionary = main.build.laid_at(main.build.paste_at(pos))
		var packed := PlansCopy.pack(copy)
		var at: Variant = main.build.paste_at(pos)
		print("laid: ", main.session.plans.paste(main.session.actions, hp, at, PlansCopy.read_copy(packed[0], packed[1], packed[2],
			main.session.placed), true, int(copy.sunk)))
		for i in 30:
			await process_frame
		return
	# A press of its own, kept for the picture: a stroke only put into the controls ends at the next frame, and the
	# picture showed the copy laid, not held (a ready blueprint did not show under the finger at all, 2026-12-22).
	_finger(true, pos, not main.controls.touch)
	for i in 120:
		await process_frame
		if main.plan_view.copy_held():
			break
	if not main.plan_view.copy_held():
		push_error("the copy is not held: is the press at %s over the interface?" % pos)
	main.plan_view.finish_copy()


# --- A garden in motion (the themed video «The garden», 2026-12-22) ------------------------

## The frames each side of a frame its place on a way is the mean of (_on_route): starts, stops and corners eased.
const WAY_EASE := 7
## How fast the walker of a `route` is drawn back onto it, a share of the way off it a second.
const WAY_PULL := 3.0
## The seconds of the sky's slow looks a frame of a season run (`year`) counts as (_year_frame).
const YEAR_EASE := 0.6
## How near the winter's leaves (Sky.leaf_amount) the crowns of a season run go bare at once.
const YEAR_BARE := 0.02
## The share of the spring in which the trees of a season run leaf out again.
const YEAR_BUDS := 0.4

## The player's first place in a clip (world units): `route`, `camera`, `mates` and the garden's acts count cells off it.
var _film_home := Vector3.INF
## The clip's frame now (below 0: its run-up).
var _film_at := 0
## The garden's acts done by now (`acts` "tend": once each).
var _film_done := {}
## The ground cells dug in the clip that no water has filled yet.
var _film_dug: Array[Vector3i] = []
## The swings of each of the `mates` so far.
var _mate_swings := {}


## Beds round the player as they stand in the middle of the year (shot key `beds` [[x, z, width, depth, seed item, grown,
## wet], ...], cells off the feet): tilled, sown with that item's crop ("" none) grown that share of its days (1 ripe),
## watered or left dry.
func _lay_beds(patches: Array) -> void:
	var w = main.world
	var sa = main.session.actions
	var at := Vector3i((main.player.position / CELL).floor())
	for i in 60:
		if w.surface_y(at.x, at.z) > 0:
			break
		await process_frame
	var keys := {}
	for p: Array in patches:
		var crop: String = Items.get_item(p[4]).get("crop", "") if str(p[4]) != "" else ""
		var days: float = Plants.BY_ID.get(crop, {}).get("grow_days", 0.0) * float(p[5] if p.size() > 5 else 1.0)
		var wet: bool = p[6] if p.size() > 6 else true
		for z in range(at.z + int(p[1]), at.z + int(p[1]) + int(p[3])):
			for x in range(at.x + int(p[0]), at.x + int(p[0]) + int(p[2])):
				var cell := Vector3i(x, w.surface_y(x, z) - 1, z)
				if w.get_cell(x, cell.y, z) == Mat.WATER:
					continue
				w.set_turf(cell, "")
				w.set_material(x, cell.y, z, Mat.BED_WET if wet else Mat.BED)
				w.set_field(cell, [crop, days, sa.clock.now() + 100.0 if wet else 0.0])
				sa.cell_changed.emit(cell)
				keys[WorldData.chunk_key(x, z)] = true
	for key: Vector2i in keys:
		sa.looks_changed.emit(key)
	for i in 30:
		await process_frame


## Where a way told by points (`route`, `camera`, a mate's `route`: [[frame, x, z], ...], cells off the player's first
## place) is at frame `i`: at an even pace from point to point, still before the first and after the last, its starts,
## stops and corners eased (the mean of the way WAY_EASE frames each side).
static func _on_route(way: Array, i: float) -> Vector2:
	var sum := Vector2.ZERO
	for k in range(-WAY_EASE, WAY_EASE + 1):
		var f := i + k
		var a: Array = way[0]
		var b: Array = way[0]
		for p: Array in way:
			b = p
			if float(p[0]) >= f:
				break
			a = p
		var t := 0.0 if float(b[0]) <= float(a[0]) else clampf((f - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
		sum += Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), t)
	return sum / (2 * WAY_EASE + 1)


## A clip of the garden begins: the player's first place noted; nothing tires through it and no tool is swapped for them;
## the bag holds only what the shot stocked it with, so what they gather comes in from the ground.
func _film_start(stock: Array = []) -> void:
	if _film_home.is_finite():
		return
	var inv = main.host.player.inventory
	var kept := stock.map(func(st: Array) -> String: return str(st[0]))
	for i in inv.slots.size():
		if inv.slots[i] != null and not str(inv.slots[i][0]) in kept:
			inv.take_slot(i, 9999)
	_film_home = main.player.position
	_film_done.clear()
	_film_dug.clear()
	_mate_swings.clear()
	main.host.player.vitals.fatigue = false
	main.settings.values.auto_tool = false
	# What changes is built by the clip itself (_film_frame): the game builds it over the frames that follow, and an edit
	# finished late showed the ground as it had been, a cell of the ditch dug, filled in and dug again.
	main.chunks.hold = true


## A clip's frame `i` (below 0: its run-up) set before it is drawn: the camera on its own way (`camera`), the mates on
## theirs (`mates`).
func _film_frame(shot: Dictionary, i: int) -> void:
	_film_start(shot.get("stock", []))
	_film_at = i
	if shot.has("dice"):
		# The same luck in every take of the clip (where the shaken pears fall): another number, another luck.
		Dice.reseed(hash([int(shot.dice), i]))
	# The feet take what lies near by themselves, as in play (the other shots leave it lying): no earth heaped along a ditch.
	# `pickup` false leaves it: the pears shaken off a tree.
	var acts = main.session.actions
	main.settings.values.pickup = acts.PICKUP_ALL if shot.get("pickup", true) else acts.PICKUP_NONE
	if shot.has("camera"):
		var c := _on_route(shot.camera, i)
		main.view.free_at = _film_home + Vector3(c.x * CELL, 0.5, c.y * CELL)
		main.view.cam_target = PixelView.screen_plane(main.view.free_at)
	if shot.has("year"):
		var lies := -1.0
		if shot.has("year_snow"):
			lies = _on_route(shot.year_snow.map(func(p: Array) -> Array: return [p[0], p[1], 0.0]), i).x
		var days: Array = shot.year.map(func(p: Array) -> Array: return [p[0], p[1], p[2] if p.size() > 2 else shot.time])
		_year_frame(_on_route(days, i), lies)
	# A ditch filled in the clip stays clear of the lilies a pond's water has and of the reeds of its banks (they would
	# stand there full grown the moment it fills): marked as if they were picked off it.
	for c: Vector3i in _film_dug.duplicate():
		if main.world.get_cell(c.x, c.y, c.z) == Mat.WATER:
			_film_dug.erase(c)
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					main.world.set_turf(c + Vector3i(dx, 0, dz), "")
					main.session.actions.looks_changed.emit(WorldData.chunk_key(c.x + dx, c.z + dz))
	# What the frame before changed is built now, all at once: the beds of two chunks grow in step.
	main.chunks._check_drifts()
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())
	main.props.drops_rebuilt()
	var mates: Array = shot.get("mates", [])
	for k in mates.size():
		_mate_frame(mates[k], k + 2, i)


## The seasons sped up through a clip (`year` [[frame, day, sun], ...]: the days since the start of the first spring, the
## sun's time as a shot's `time`), at day `now.x`: laid over the client's clock as the photo mode lays its sky
## (RemoteClock.set_look). Snow covers the winter's first half and melts in the first third of the
## spring after it (or as much of it lies as `lies` says: `year_snow` [[frame, 0..1], ...]), the autumn's wind takes the
## leaves in its second half; the sky's slow looks (Sky._slow_weather) follow within a few frames.
func _year_frame(now: Vector2, lies := -1.0) -> void:
	var clock = main.session.clock
	var at: float = now.x / clock.season_days
	var part := fposmod(at, 1.0)
	var season := floori(at) % 4
	var snow := maxf(lies, 0.0)
	if lies < 0.0 and season == 3:
		snow = smoothstep(0.05, 0.5, part)
	elif lies < 0.0 and season == 0 and at >= 4.0:
		snow = 1.0 - smoothstep(0.0, 0.35, part)
	# The server's too: what the season gives (a tree's ripe fruit) is there to take.
	clock.season = season
	clock.season_clock = part * clock.season_days
	main.clock.set_look({&"season": season, &"season_clock": part * clock.season_days, &"snow": snow,
		&"leaf_fall": smoothstep(0.5, 1.0, part) if season == 2 else 1.0 if season == 3 else 0.0,
		&"time_of_day": clock.time_at_sun(now.y)})
	# The crowns count as bare, and the stumps wear their snow, only within a thousandth of the winter's leaves
	# (TreeVolumes.GONE_UNDER): the last of the way there at once, else the ease comes to it a score of frames late.
	var bare: float = main.sky.LEAF_AMOUNT[3]
	if season == 3 and main.sky.leaf_amount < bare + YEAR_BARE:
		main.sky.leaf_amount = bare
	main.sky._slow_weather(YEAR_EASE)
	# By that ease half of the spring's leaves come in one frame, a flash: as many more each frame instead (a crown's
	# share of leaves by leaf_amount: tree_seasons.gdshaderinc's year_leaves).
	if season == 0 and at >= 4.0 and part < YEAR_BUDS:
		var out := part / YEAR_BUDS
		main.sky.leaf_amount = lerpf(bare, 0.7, out / 0.7) if out < 0.7 else out
		main.sky._global(&"leaf_amount", main.sky.leaf_amount)


## The push of the walker at frame `i` of a `route` (a share of the walking pace, Body.SPEED): the way's own pace, and
## gently back onto it where the body fell behind.
func _route_push(way: Array, i: int) -> Vector2:
	var dt := maxf(root.get_process_delta_time(), 0.001)
	var home := Vector2(_film_home.x, _film_home.z) / CELL
	var here := Vector2(main.player.position.x, main.player.position.z) / CELL - home
	var from := _on_route(way, i)
	var push := (_on_route(way, i + 1) - from) / dt + (from - here) * WAY_PULL
	return (push / Body.SPEED).limit_length(1.0) if push.length() > 0.05 else Vector2.ZERO


## Another player at the player's work through a clip (`mates` [{gear, looks, hands, route, water: [[frame, x, z], ...],
## face}, ...]) at frame `i`: on their own way, facing `face` where they stand; at each frame of `water` one swing of the
## can in their hand at the bed that many cells off the player's first place, the row of beds it takes watered by the
## rules (ActionsFarm.row_cells).
func _mate_frame(m: Dictionary, id: int, i: int) -> void:
	var w = main.world
	var sa = main.session.actions
	var home := _film_home / CELL
	var at := _on_route(m.route, i)
	var went := _on_route(m.route, i + 1) - at
	var col := Vector2i(floori(home.x + at.x), floori(home.z + at.y))
	var pos := Vector3(home.x + at.x, w.surface_y(col.x, col.y), home.z + at.y) * CELL
	var hands: Array = m.get("hands", ["", ""])
	var facing: Vector2i = {"e": Vector2i(1, 0), "w": Vector2i(-1, 0), "n": Vector2i(0, -1)}.get(m.get("face", "s"), Vector2i(0, 1))
	var n: int = _mate_swings.get(id, 0)
	var work := ""
	var swing := 0.0
	var aim := Vector3.INF
	for s: Array in m.get("water", []):
		if int(s[0]) != i:
			continue
		var can: Dictionary = Items.get_item(str(hands[0]) if str(hands[0]) != "" else str(hands[1]))
		var x := floori(home.x) + int(s[1])
		var z := floori(home.z) + int(s[2])
		var cell := Vector3i(x, w.surface_y(x, z) - 1, z)
		var row := Vector2i(cell.x - col.x, cell.z - col.y)
		var across := Vector2i(0, 1) if absi(row.x) >= absi(row.y) else Vector2i(1, 0)
		var many := int(can.get("area", 1))
		for k in range(-(many / 2), many - many / 2):
			var c := cell + Vector3i(across.x * k, 0, across.y * k)
			if sa.can_water(c):
				sa.wet(c, sa.clock.now() + 100.0)
		n += 1
		work = str(can.get("anim", "dig"))
		swing = float(can.get("water_swing", can.get("swing", 0.6)))
		aim = (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL
		main.effects.burst(aim, Mat.WATER, swing * 0.5)
	_mate_swings[id] = n
	if main.others.people.has(id):
		# Drawn where they are told, not gliding between what the server last sent (Others._process).
		main.others.people[id].snaps.clear()
	main.others.take_people([[id, "", pos, facing, hands, 0 if str(hands[0]) != "" else 1, went.length() > 0.002, false, true,
		work, swing, n, aim, m.get("gear", {}), false, Vector3.INF, "", "", m.get("looks", {})]])
	# Dressed at once (in the game a new look's sheet is drawn over many frames).
	var figure = main.others.people[id].figure
	while figure.dressing():
		figure.build_step()


## A clip's act of the garden (`acts`, tools/shot.gd _clip_act), `first` at its first frame; cells off the player's
## first place:
## "tend" [x, z] the hand's tool worked once on the ground there as soon as the hands are free (a ditch's cell dug, a bed
## watered, weeded or reaped, as a tap on it does); "sweep" [reach, x, z, every] that tool worked at the beds that need it
## within so many cells of the player, every so many frames (as fast as the hands go when left out), the one farthest
## behind on a way x, z first; "tree" [x, z] the hand's tool on the trunk there (bare hands shake the tree);
## "farm" [work] the farming mode entered for that work, "" left; "grow" [days] every bed grows that many days a frame by
## the rules, kept free of weeds, a dry one looks for a ditch at once; "weeds" [days, share] weeds come up on that share of
## the beds and grow that many days a frame; "giant" [x, z] the four ripe beds from there grow into their crop's giant.
func _garden_act(act: Array, first: bool) -> void:
	_film_start()
	var w = main.world
	var sa = main.session.actions
	var home := Vector3i((_film_home / CELL).floor())
	match str(act[2]):
		"tend":
			var key := str(act)
			if first:
				_film_done.erase(key)
			if _film_done.has(key) or main.controls.cooldown > 0.0:
				return
			_film_done[key] = true
			var x := home.x + int(act[3])
			var z := home.z + int(act[4])
			var ground := Vector3i(x, w.surface_y(x, z) - 1, z)
			main.controls.dig_at(ground, Vector3i.UP)
			_film_dug.append(ground)
		"sweep":
			if main.controls.cooldown > 0.0 or act.size() > 6 and (_film_at - int(act[0])) % int(act[6]) != 0:
				return
			var t: Dictionary = main.host.player.tool()
			var feet: Vector3 = main.player.position / CELL
			var way := Vector2(act[4], act[5])
			var best: Variant = null
			var behind := INF
			for key: Vector2i in w.fields:
				for c: Vector3i in w.fields[key]:
					var off := Vector2(c.x + 0.5 - feet.x, c.z + 0.5 - feet.z)
					var place := off.dot(way) + off.length() * 0.1
					if off.length() >= float(act[3]) or place >= behind:
						continue
					# The can waters what is dry, the sickle reaps what is ripe, the hoe takes the weeds.
					var needs: bool = w.get_cell(c.x, c.y, c.z) == Mat.BED if Tools.can_water(t) \
						else sa.can_reap(c, t) if t.tool == "sickle" else sa.can_weed(c)
					if needs:
						behind = place
						best = c
			if best != null:
				main.controls.dig_at(best, Vector3i.UP)
		"tree":
			if first:
				var x := (home.x + int(act[3])) | 1
				var z := (home.z + int(act[4])) | 1
				var logs: int = w.log_col(x, z)
				if logs != 0:
					main.controls.cooldown = 0.0
					main.controls.dig_at(Vector3i(x, WorldData.level_of(logs & -logs) + 1, z), Vector3i(0, 0, 1))
		"sprout":
			# The stumps grow on: a stump into a young tree, that into its tree (ActionsNature.sprout_stumps).
			if first:
				for key: Vector2i in w.tree_chunks.keys():
					for z in range(key.y * WorldData.CHUNK, (key.y + 1) * WorldData.CHUNK):
						sa.sprout_stumps(key, z)
				if str(act[3]) == "young":
					sa.clock.warm_days += ceili(sa.warm_year()) + 1
					for key: Vector2i in w.tree_chunks.keys():
						for z in range(key.y * WorldData.CHUNK, (key.y + 1) * WorldData.CHUNK):
							sa.sprout_stumps(key, z)
				else:
					sa.grow_fields(200.0, 0.0)
					sa.grow_fields(0.0, 0.0)
		"farm":
			if first and str(act[3]) != "":
				main.farm.enter("")
				main.farm.set_work(str(act[3]))
			elif first:
				main.farm.leave()
		"grow":
			for key: Vector2i in w.fields:
				for c: Vector3i in w.fields[key]:
					if w.get_cell(c.x, c.y, c.z) == Mat.BED:
						sa._auto_next[c] = -1.0
			var weeds: bool = main.session.rules.weeds
			main.session.rules.weeds = false
			sa.grow_fields(float(act[3]), 0.0)
			main.session.rules.weeds = weeds
		"weeds":
			for key: Vector2i in w.fields:
				var changed := false
				for c: Vector3i in w.fields[key]:
					var f: Array = w.fields[key][c]
					var roll := fposmod(sin(c.x * 12.9898 + c.z * 78.233) * 43758.5453, 1.0)
					if roll > float(act[4]) or _film_done.has(c) or not Mat.is_bed(w.get_cell(c.x, c.y, c.z)):
						continue
					var had: float = sa.weeds_of(f)
					sa._put(f, sa.F_WEEDS, had + float(act[3]) * (0.7 + 0.6 * roll))
					changed = changed or had <= 0.0 or Plants.stage(Plants.WEED, had) != Plants.stage(Plants.WEED, sa.weeds_of(f))
				if changed:
					sa.looks_changed.emit(key)
		"giant":
			if first:
				var x := home.x + int(act[3])
				var z := home.z + int(act[4])
				_grow_giant(Vector3i(x, w.surface_y(x, z) - 1, z))


## The square of four ripe beds from `cell` grown into its crop's giant by the rules (ActionsFarm.try_giant), its chance
## made sure.
func _grow_giant(cell: Vector3i) -> void:
	var sa = main.session.actions
	var c: Dictionary = Plants.BY_ID.get(sa.crop_on(cell), {})
	var chance: Variant = c.get("giant_chance")
	c["giant_chance"] = 1.0
	print("giants: %s at %s %s" % [c.get("id", "?"), cell, sa.try_giant(cell)])
	if chance == null:
		c.erase("giant_chance")
	else:
		c["giant_chance"] = chance


## What a clip of the garden changed (_film_start), put back after it.
func _film_end() -> void:
	if not _film_home.is_finite():
		return
	_film_home = Vector3.INF
	main.chunks.hold = false
	main.view.free_at = Vector3.INF
	main.clock.set_look({})
	main.host.player.vitals.fatigue = true
	main.settings.values.auto_tool = true
	main.settings.values.pickup = main.session.actions.PICKUP_NONE
	for id: int in _mate_swings:
		main.others.take_gone(id)
