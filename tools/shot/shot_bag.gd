extends "res://tools/shot/shot_screens.gd"
## The bag, chests, fires, vats and the craft window in a shot.
## A part of tools/shot.gd (its chain of parts is told there).

const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")

## The bag's slot of a bottle to throw into the sea as the frames begin (`sea_cast`, shot.gd); -1 for none.
var cast_slot := -1


## Another player standing by the sea for `c` (shot key `cast_by`: {"at": [cells east, south of the player], "name",
## "hands": [left, right], "dress": [gear, looks]}), who has thrown `n` bottles into it (0: about to; Others).
func _cast_by(c: Dictionary, n: int) -> void:
	var w = main.world
	var x := floori(main.player.position.x / CELL) + int(c.at[0])
	var z := floori(main.player.position.z / CELL) + int(c.at[1])
	var spot = SeaPost.lands(w, x, z)
	if spot == null:
		push_error("cast_by: no sea near")
		return
	var at := Vector3(x + 0.5, w.surface_y(x, z), z + 0.5) * CELL
	var to := Vector3(spot.x + 0.5, 0.0, spot.y + 0.5) * CELL
	var dress: Array = c.get("dress", [{}, {}])
	var way := Vector2(to.x - at.x, to.z - at.z)
	# Turned to the water only as they throw, as told by their game (Protocol.INPUT).
	var step := Vector2i(0, 1) if n == 0 else Vector2i(roundi(way.normalized().x), roundi(way.normalized().y))
	main.others.take_people([[2, str(c.get("name", "Боря")), at, step, c.get("hands", ["", ""]), int(c.get("active", 0)),
		false, false, true, "throw" if n > 0 else "", 0.7 if n > 0 else 0.0, n, to if n > 0 else Vector3.INF, dress[0], false,
		Vector3.INF, "", "", dress[1]]])
	if n == 0:
		await process_frame
		await process_frame
		while main.others.people[2].figure.dressing():
			await process_frame


## The bottles of `sea_cast` and `cast_by` thrown, as the frames come to `cast_frame`.
func _cast_now(shot: Dictionary) -> void:
	if cast_slot >= 0:
		main.hud.bag._cast(cast_slot)
		cast_slot = -1
	if shot.has("cast_by"):
		_cast_by(shot.cast_by, 1)


## Lights the row of item `id` in `list` (HoldList), as under a finger.
func _light_row(list, id: String) -> void:
	for i in list.rows.size():
		var value: Variant = list.rows[i][1]
		if id != "" and (value[0] if value is Array else value) == id:
			list.light_row(i)


## The bag, the chests, the fires and vats, and the craft window.
func _open_bag(shot_name: String, shot: Dictionary) -> void:
	if shot.has("ill"):
		# The server's character falls ill with illness `ill` (Illnesses), its satiety
		# `satiety` if given; the client hears it within PlayerLink.EFFECTS_EVERY.
		main.host.player.fall_ill(shot.ill)
		if shot.has("satiety"):
			main.host.player.vitals.satiety = float(shot.satiety)
		var since := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < 2200:
			await process_frame
	if shot.get("bag", false):
		if shot.has("looks"):
			# The character in looks of their own (as hello gives them).
			main.host.player.looks = shot.looks
			main.character.looks = shot.looks
		main.hud.toggle_bag()
		# The window opens on the tab it was closed on; an earlier shot may have left the craft tab.
		main.hud.bag.show_tab("bag")
		main.hud.bag.let_go()
		# Nothing moves while the shot lays its things out and names them by their slots.
		main.settings.set_bag_switch("auto", 0)
		var slot: int = shot.get("slot", 1)
		if shot.get("food", false):
			# Food at each stage of going off: fresh, half, nearly spoiled, and rot.
			var inv = main.host.player.inventory
			inv.take_all()
			var ages := [["animals:raw_meat", 3, 0], ["animals:roasted_meat", 2, 5000], ["plants:raspberry", 12, 8600],
				["plants:apple", 4, 2000], ["core:rot", 5, 0]]
			for i in ages.size():
				inv.slots[i] = [ages[i][0], ages[i][1], ages[i][2]] if ages[i][2] > 0 else [ages[i][0], ages[i][1]]
			inv.changed.emit()
			slot = 1
		if shot.get("strips", false):
			# The strips under the cells, a row of each kind at eight levels (tools worn, food
			# going off, bags and chests filled, water drunk) in a backpack's bag, a torch and a
			# lantern burning in the hands.
			var inv = main.host.player.inventory
			inv.take_all()
			inv.gear["back"] = "tools:canvas_backpack"
			inv._unpack_back(null)
			var levels := [0.97, 0.85, 0.7, 0.55, 0.4, 0.25, 0.12, 0.04]
			var rows := [["tools:stone_axe", "tools:stone_pickaxe", "tools:flint_knife", "tools:copper_axe",
				"tools:stone_hoe", "tools:fishing_rod", "tools:copper_pickaxe", "tools:wooden_pickaxe"],
				["animals:roasted_meat", "plants:raspberry", "plants:apple", "animals:raw_meat", "plants:carrot",
				"plants:blueberry", "plants:mushroom", "plants:mushroom_stew"],
				["tools:wicker_bag", "tools:chest", "tools:leather_bag", "tools:fish_trap", "tools:canvas_backpack",
				"tools:chest", "tools:wicker_bag", "tools:big_chest"],
				["tools:waterskin_full", "tools:bucket_full", "tools:waterskin_sea", "tools:waterskin_full",
				"tools:bucket_full", "tools:waterskin_sea", "tools:waterskin_full", "tools:bucket_full"]]
			for r in rows.size():
				for k in 8:
					var id: String = rows[r][k]
					var left: float = levels[k]
					var st := []
					match r:
						0:
							st = Inventory.stack(id, 1, maxi(1, roundi((1.0 - left) * Items.get_item(id).get("durability", 0))))
						1:
							st = Inventory.stack(id, 3, roundi((1.0 - left) * Inventory.ROTTEN))
						2:
							var room := Inventory.room_of(id)
							var inside := []
							inside.resize(room)
							for j in roundi(left * room):
								inside[j] = ["resources:stone", 1]
							st = Inventory.stack(id, 1, 0, {"slots": inside})
						3:
							st = Inventory.stack(id, 1, roundi((1.0 - left) * Items.holds(id)))
					inv.slots[r * 8 + k] = st
			inv.slots[32] = Inventory.stack("tools:torch", 1)
			inv.slots[33] = Inventory.stack("tools:lantern", 1)
			inv.changed.emit()
			slot = -1
			await process_frame
			await process_frame
			main.controls.put_in_hand("tools:torch", 0)
			main.controls.put_in_hand("tools:lantern", 1)
			main.host.player.burning["tools:torch"] = [Items.burns("tools:torch") * 0.6]
			main.host.player.burning["tools:lantern"] = [Items.burns("tools:lantern") * 0.15]
			for i in 4:
				await process_frame
			main.character.burning["tools:torch"] = [Items.burns("tools:torch") * 0.6]
			main.character.burning["tools:lantern"] = [Items.burns("tools:lantern") * 0.15]
			main.hud._update_hands()
		if shot.get("quality", false):
			# Things of each grade of quality, the best axe chosen.
			var inv = main.host.player.inventory
			inv.take_all()
			var things := [["tools:copper_axe", 1, 92], ["resources:log", 6, 15], ["resources:stone", 14, 38],
				["materials:planks", 8, 55], ["plants:raspberry", 9, 72], ["animals:roasted_meat", 2, 88],
				["tools:wooden_pickaxe", 1, 30], ["resources:fiber", 12, 50]]
			for i in things.size():
				inv.slots[i] = Inventory.stack(things[i][0], things[i][1], 0, null, things[i][2])
			inv.changed.emit()
			slot = 0
			await process_frame
			await process_frame
		if shot.has("fill"):
			# The bag emptied and filled with these stacks in order ([id, count]): the
			# items' pictures side by side for a review of their drawing.
			var inv = main.host.player.inventory
			inv.take_all()
			var things: Array = shot.fill
			for i in mini(things.size(), inv.slots.size()):
				# A third field is the stack's text (a trophy fish's weight and angler, a sign's words).
				inv.slots[i] = Inventory.stack(things[i][0], things[i][1], 0, null, Inventory.NORMAL, things[i][2] if things[i].size() > 2 else "")
			inv.changed.emit()
			slot = shot.get("slot", 0)
			await process_frame
			await process_frame
			if shot.has("bag_sort"):
				# The bag sorted in this order (past the hotbar row) as the panel's switch does, the favourites first.
				main.hud.bag.switches.buttons.sort.turned.emit(Inventory.SORTS.keys().find(shot.bag_sort))
				for i in 4:
					await process_frame
		if shot.has("give"):
			main.host.player.give(shot.give, 1)
			for i in main.host.player.inventory.slots.size():
				var st = main.host.player.inventory.slots[i]
				if st != null and st[0] == shot.give:
					slot = i
			# The client's copy of the bag takes it with the next frame.
			await process_frame
			await process_frame
		if shot.get("bottle_open", false):
			# A message bottle opened in the bag (Treasure.open): its note, map and empty bottle.
			var inv = main.host.player.inventory
			inv.add("resources:message_bottle", 1)
			for i in inv.slots.size():
				if inv.slots[i] != null and inv.slots[i][0] == "resources:message_bottle":
					Treasure.open(main.host.player, i, main.world, main.session.territory, main.session.gen)
					break
			await process_frame
			await process_frame
			if shot.has("read"):
				for i in inv.slots.size():
					if inv.slots[i] != null and inv.slots[i][0] == shot.read:
						slot = i
		if shot.has("tune"):
			# A sheet of notes out of a bottle with the tune of number `tune` (SeaTune); with
			# `tune_kept` the tune is among the player's melodies already.
			var who = main.host.player
			Inventory.give_or_lay(who, "resources:sea_tune", 1, 0, Inventory.NORMAL, str(shot.tune))
			for i in who.inventory.slots.size():
				if who.inventory.slots[i] != null and who.inventory.slots[i][0] == "resources:sea_tune":
					slot = i
					if shot.get("tune_kept", false):
						main.session.music.save(who, main.session.music.mine(who).size(), Treasure.tune_of(who.inventory.slots[i]))
			var since := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < 600:
				await process_frame
		if shot.has("sea_bottle"):
			# A bottle of one's own to send by sea (SeaPost, backlog 2о item 7) holding a note the player wrote,
			# saying `sea_bottle`, and a pearl, chosen in the bag.
			var inv = main.host.player.inventory
			var held = Inventory.new(2)
			held.slots[0] = Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL,
				Notes.make("tools:note", int(main.host.player.get("id")), "Randomboy", str(shot.sea_bottle)))
			held.slots[1] = Inventory.stack("animals:pearl", 1)
			inv.add("resources:post_bottle", 1, 0, held.to_dict())
			inv.add("tools:blank_note", 2)
			for i in inv.slots.size():
				if inv.slots[i] != null and inv.slots[i][0] == "resources:post_bottle":
					slot = i
			# Taken two cells from the sea's water nearest, where the bottle may be thrown.
			var pp: Vector3 = main.player.position / main.CELL
			var best := 1 << 30
			var to := Vector2i(floori(pp.x), floori(pp.z))
			for dz in range(-20, 21):
				for dx in range(-20, 21):
					var c := Vector2i(floori(pp.x) + dx, floori(pp.z) + dz)
					if main.world.sea(c.x, main.world.sea_level, c.y) and dx * dx + dz * dz < best:
						best = dx * dx + dz * dz
						to = c
			var back := (Vector2(pp.x, pp.z) - Vector2(to) - Vector2(0.5, 0.5)).normalized() * 2.0
			var col := Vector2i((Vector2(to) + Vector2(0.5, 0.5) + back).floor())
			main.player.position = Vector3(col.x + 0.5, main.world.surface_y(col.x, col.y), col.y + 0.5) * main.CELL
			for i in 3:
				await process_frame
			for i in 3:
				await process_frame
		if shot.has("worn"):
			# The tool in the slot worn by so many swings: the panel's spanner shows.
			var inv = main.host.player.inventory
			var st = inv.slots[slot]
			inv.slots[slot] = [st[0], st[1], shot.worn]
			inv.changed.emit()
			await process_frame
			await process_frame
		if shot.has("slot_drag"):
			# A stack carried by a finger ([from, to] slots of the bag, or [from, "bar", n] the hotbar's
			# slot n, [from, "hand", h] its hand h; SlotDrag): held a moment and caught on its way,
			# held over the target, the copy above the finger and the target framed.
			var bag = main.hud.bag
			bag.refresh()
			for i in 3:
				await process_frame
			var d = bag.slot_drag
			var a: Control = bag.slots[shot.slot_drag[0]]
			var b: Control = bag.slots[shot.slot_drag[1]] if shot.slot_drag.size() == 2 else (
				main.hud.hotbar_slots[shot.slot_drag[2]] if shot.slot_drag[1] == "bar"
				else main.hud.get("_hand_left" if shot.slot_drag[2] == 0 else "_hand_right"))
			var centre := func(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size * 0.5)
			d.press(0, centre.call(a), true)
			var lift := Vector2(0, b.size.y * d.LIFT) * b.get_global_transform_with_canvas().get_scale()
			# Moved before it is lifted, the finger would scroll the list: at a shot's few frames a second the time alone is not enough.
			var since := Time.get_ticks_msec()
			while not d.carrying() and Time.get_ticks_msec() - since < 5000:
				await process_frame
			d.move(0, centre.call(a) + Vector2(0, 20))
			d.move(0, centre.call(b) + lift + Vector2(14, 10) * b.get_global_transform_with_canvas().get_scale())
			for i in 3:
				await process_frame
			slot = -1
		if slot >= 0:
			main.hud.bag.tap_slot(slot)
		if not shot.has("fill") and not shot.get("strips", false):
			# In order, as the game comes, the stack chosen still so; what is laid out to be looked at stays as it lies.
			main.settings.set_bag_switch("auto", 1)
			main.hud.bag.sort_bag()
			main.hud.bag.refresh()
			slot = main.hud.bag._at if main.hud.bag.taken_from != null else slot
		if shot.get("sea_cast", false) and slot >= 0:
			# «Бросить в море» on the bottle chosen, as the frames begin (shot.gd): it flies to the water and
			# splashes in (SeaPost); the bag shut for them.
			cast_slot = slot
			main.hud.toggle_bag()
		if shot.get("bag_closed", false):
			# The bag shut again: the minimap with what the bag holds marked on it.
			main.hud.toggle_bag()
			await process_frame
			await process_frame
		if shot.has("read"):
			# «Читать» on it: the note's words, the way to the map's cross (NoteWindow).
			main.hud.open_note(main.character.inventory.slots[slot])
			await process_frame
			await process_frame
		if shot.has("kind"):
			main.hud.bag._kinds.pick(shot.kind)
		if shot.get("destroy", false):
			# «Уничтожить» waiting for its second tap.
			main.hud.bag._destroy.pressed.emit()
		if shot.has("effects"):
			# What acts on the body (the person tab's state): {"eat": [ids eaten or drunk by the
			# server's character], "wet", "satiety", "water", "energy", "stamina" values, "fire":
			# a lit campfire beside, "sit": sitting down, "load": [id, count] added to the bag, "rested": seconds of a rested morning, "dishes": [ids] remembered for a varied table, "ill": an illness caught, "damp": seconds of chill, "wait": ms
			# to let it act, 2200 by default}; the server tells it within PlayerLink.EFFECTS_EVERY.
			var hp = main.host.player
			var fx: Dictionary = shot.effects
			for id: String in fx.get("eat", []):
				hp.inventory.add(id, 1)
				for i in hp.inventory.slots.size():
					var st = hp.inventory.slots[i]
					if st != null and st[0] == id:
						hp.eat(i)
						break
			for id: String in fx.get("dishes", []):
				# Dishes remembered for a varied table (Vitals.eat_dish), 1150 s each: a shot's
				# clock stands still, so eating them would not count.
				hp.vitals.eat_dish(id, 1150.0)
			for k: String in ["wet", "satiety", "water", "energy", "stamina", "warmth"]:
				if fx.has(k):
					hp.vitals.set(k, float(fx[k]))
			if fx.has("load"):
				hp.inventory.add(fx.load[0], int(fx.load[1]))
			if fx.get("fire", false):
				var pl = main.host.session.placed
				hp.inventory.add("resources:branch", 2)
				var e: Dictionary = pl.put("campfire", pl.spot_near(main.host.player.position + Vector3(1.5, 0.0, 0.5)))
				pl.light(hp, e)
			if fx.has("ill"):
				# Falls ill with illness `ill` (an id or a list of them, Character.fall_ill): a cold, a stomach.
				for id: String in (fx.ill if fx.ill is Array else [fx.ill]):
					hp.fall_ill(id)
			if fx.has("damp"):
				# Seconds of chill taken towards a cold (Vitals.damp).
				hp.vitals.damp = float(fx.damp)
			if fx.has("rested"):
				# A rested morning (Vitals.rested) of so many seconds, as after a good night in a bed under a roof.
				hp.vitals.rested = float(fx.rested)
			if fx.get("sit", false):
				# Sitting down where it stands (the gesture «sit»): by the fire it warms faster and heals.
				preload("res://src/shared/game/people/gestures.gd").make(hp, "sit", Time.get_ticks_msec() / 1000.0)
			var since := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since < int(fx.get("wait", 2200)):
				await process_frame
		if shot.get("close_bag", false):
			# The bag filled and closed again: the HUD as it plays, the state not pinned.
			main.hud.toggle_bag()
			main.hud.update_state(true)
			await process_frame
			await process_frame
		if shot.has("quick_list"):
			# The list a hold of a need's tile opens (QuickNeeds.open_list): "satiety" or "water".
			main.hud.quick.open_list(shot.quick_list)
			# `quick_list_lit` lights its row so many from the top (the finger over it).
			if shot.has("quick_list_lit") and main.hud.quick.list != null:
				main.hud.quick.list.light_row(int(shot.quick_list_lit))
			await process_frame
			await process_frame
		if shot.has("hand_tools"):
			# The list a held hand of the hotbar opens (HandTools.open): 0 left, 1 right; `list_lit` lights the row of
			# that item (the finger over it).
			if main.hud.bag.visible:
				main.hud.toggle_bag()
				await process_frame
			main.hud.hand_tools.open(int(shot.hand_tools))
			await process_frame
			_light_row(main.hud.hand_tools.list, shot.get("list_lit", ""))
			await process_frame
		if shot.has("person"):
			# The tab «Персонаж», slot `person` of the figure tapped ("" for none).
			main.hud.bag.show_tab("person")
			if shot.person != "":
				main.hud.bag._tap_person(shot.person)
			# The figure turned so many eighths (FigurePreview.turn).
			main.hud.bag.person.preview.turn(shot.get("person_turn", 0))
			# The figure's sheet is built over a few frames (more with things in its hands).
			var waited := 0
			while main.hud.bag.person.preview._build != null and waited < 600:
				await process_frame
				waited += 1
			print("person sheet built in %d frames" % waited)
			for i in 5:
				await process_frame
			if shot.has("told"):
				# The panel at the bottom telling of a skill ("skill:<its role>") or of a state ("state:<its key>").
				var told: String = shot.told
				if told.begins_with("skill:"):
					told = "skill:" + str(main.hud.bag.person.Skills.of_role(told.trim_prefix("skill:")).id)
				main.hud.bag._tell_of(told)
				for i in 3:
					await process_frame
			if shot.has("slot_list"):
				# Slot `slot_list` of the figure ("body", "hand0") held: its list (WearList, HandTools), `list_lit` as above.
				main.hud.bag.person.cell(shot.slot_list).held.emit()
				for i in 3:
					await process_frame
				var lists = main.hud.hand_tools if shot.slot_list.begins_with("hand") else main.hud.bag.wear
				_light_row(lists.list, shot.get("list_lit", ""))
				await process_frame
	if shot.get("openings", "") == "storage" or shot.has("cellar") and shot.get("bag", false):
		# The storage by the player, a few things in each, their strips in the bag's list.
		for e: Dictionary in main.session.placed.things:
			if e.items != null:
				e.items.add("resources:log", 2)
				e.items.add("plants:apple", 5)
		main.hud.bag._kinds.pick("")
		main.hud.bag.refresh_state()
		for i in 4:
			await process_frame
		var grids: Array = main.hud.bag.chest_grids
		print("storage shown: ", main.hud.bag.chests.map(func(e: Dictionary) -> String: return e.item))
		# From the strip of the `storage_at`th (the second: the camp's chest by the spawn may come first).
		if not grids.is_empty() and shot.get("storage_tap", false):
			# The list at its top, then the storage tapped (HudMenus.open_prop): the list
			# glides to its strip, a frame saved every `frames_ms` as <name>-g01.png and on.
			var k: int = mini(shot.get("storage_at", 1), grids.size() - 1)
			main.hud.bag.scroll.scroll_vertical = 0
			for i in 4:
				await process_frame
			main.hud.open_prop(main.hud.bag.chests[k])
			for i in (0 if keys_only else 12):
				var since := Time.get_ticks_msec()
				while Time.get_ticks_msec() - since < int(shot.get("frames_ms", 60)):
					await process_frame
				root.get_texture().get_image().save_png(out_dir.path_join("%s-g%02d.png" % [shot_name, i + 1]))
		elif not grids.is_empty():
			var k: int = mini(shot.get("storage_at", 1), grids.size() - 1)
			main.hud.bag.scroll.scroll_vertical = int(main.hud.bag.strip_top(grids[k].line)) - 4
		for i in 4:
			await process_frame
	if shot.get("chest", false):
		main.session.placed.chest_items.add("resources:log", 3)
		main.session.placed.chest_items.add("plants:raspberry", 12)
		main.hud.open_chest()
		main.hud.bag._kinds.pick("")
		main.hud.bag.refresh_state()
		main.hud.bag.tap_slot(0, main.hud.bag.chests.find(main.hud.bag.chest_entry))
	if shot.get("chests", false):
		var box: String = shot.get("box", "tools:chest")
		# {box_text}: the box's slot text (a maker's mark, Marks).
		main.host.player.inventory.add(box, 1, 0, null, Inventory.NORMAL, str(shot.get("box_text", "")))
		main.player.facing = "e"
		main.props.put_from_bag(box)
		main.session.placed.chest_items.add("plants:raspberry", 12)
		main.hud.toggle_bag()
		main.hud.bag.show_tab("bag")
		main.hud.bag._kinds.pick("")
		main.hud.bag.tap_slot(0)
		if shot.get("box_text", "") != "":
			# The chest's strip scrolled to, its maker on it.
			for i in 4:
				await process_frame
			print("chests: ", main.hud.bag.chests.map(func(e: Dictionary) -> String: return "%s %s" % [e.item, e.get("mark", "")]))
			var grids: Array = main.hud.bag.chest_grids
			if not grids.is_empty():
				main.hud.bag.scroll.scroll_vertical = int(main.hud.bag.strip_top(grids[0].line)) - 60
		if shot.get("take_all", false):
			# Things in the bag and more in the chest, then «Забрать всё».
			for st in [["resources:stone", 7], ["resources:fiber", 5], ["tools:stone_axe", 1]]:
				main.host.player.inventory.add(st[0], st[1])
			for st in [["resources:branch", 9], ["resources:flint", 4], ["plants:raspberry", 30]]:
				main.session.placed.chest_items.add(st[0], st[1])
			for i in 4:
				await process_frame
			print("bag before: ", main.host.player.inventory.slots)
			if shot.has("wear"):
				# Its lock off and «в хранилище» at everything, so all of it goes.
				var lock: int = main.settings.bag_switch("lock")
				main.settings.set_bag_switch("lock", 0)
				main.settings.set_bag_switch("put", main.hud.bag.BagSwitches.PUT_ALL)
				main.hud.bag.put_in(main.hud.bag.chest_entry)
				for i in 4:
					await process_frame
				print("bag put: ", main.host.player.inventory.slots)
				main.settings.set_bag_switch("lock", lock)
				main.settings.set_bag_switch("put", main.hud.bag.BagSwitches.PUT_ONE)
			main.hud.bag.take_all([main.hud.bag.chest_entry])
			for i in 4:
				await process_frame
			print("bag after: ", main.host.player.inventory.slots)
			print("client bag after: ", main.character.inventory.slots)
		if shot.has("spread"):
			# Past the hotbar row things whose like lies in the chest, and planks with none, «в хранилище» at each to its
			# like (decision 236): the button lit; `spread` "done" presses it.
			var held = main.host.player.inventory
			var things := [["resources:stone", 14], ["plants:raspberry", 9], ["resources:fiber", 8], ["materials:planks", 6]]
			for i in things.size():
				held.slots[Inventory.HOTBAR + i] = things[i].duplicate()
			held.changed.emit()
			main.session.placed.chest_items.add("resources:stone", 5)
			main.session.placed.chest_items.add("resources:fiber", 3)
			for i in 4:
				await process_frame
			main.settings.set_bag_switch("put", main.hud.bag.BagSwitches.PUT_SPREAD)
			main.hud.bag.let_go()
			main.hud.bag.refresh()
			if shot.spread == "done":
				main.hud.bag.put_in({})
				for i in 4:
					await process_frame
	if shot.get("packed", false):
		# A bag and a chest with things lying in the bag: their grids under it, scrolled to.
		var inv = main.host.player.inventory
		inv.add("tools:leather_bag", 1, 0, {"slots": [["resources:flint", 6], ["plants:raspberry", 10], ["resources:fiber", 8]]})
		inv.add("tools:chest", 1, 0, {"slots": [["resources:branch", 12], ["resources:stone", 9]]})
		for i in 4:
			await process_frame
		main.hud.bag.refresh()
		await process_frame
		main.hud.bag.scroll.scroll_vertical = shot.get("scroll", 0)
		await process_frame
	if shot.get("fire_close", false):
		# A campfire set down in the open, the player up against its logs from the west,
		# over its stones, as close as its boxes (Placed.FIRE_BOXES) let a body come.
		main.player.position = places.flat_near(main.world, main.player.position + Vector3(14.0, 0.0, 9.0))
		for i in 3:
			await process_frame
		main.host.player.inventory.add(Placed.CAMPFIRE, 1)
		main.player.facing = "e"
		main.props.put_from_bag(Placed.CAMPFIRE)
		for i in 3:
			await process_frame
		for e in main.placed.things:
			if main.placed.is_fire(e) and e.cell.distance_to(Vector3i((main.player.position / CELL).floor())) < 4.0:
				var mid: Vector3 = (Vector3(e.cell) + Vector3(1.0, 0.0, 1.0)) * CELL
				main.player.position = Vector3(mid.x - (0.5 + 0.48) * CELL, mid.y, mid.z)
				main.player.facing = "e"
		for i in 10:
			await process_frame
	if shot.get("rain_water", false):
		# A rain catcher and a rain barrel by the player, part full; waterskins in the bag:
		# one part full, one of sea water, one empty.
		var inv = main.host.player.inventory
		inv.add("tools:waterskin_full", 1, 30)
		inv.add("tools:waterskin_sea", 1)
		inv.add("tools:waterskin", 1)
		var pl = main.session.placed
		var here: Vector3 = main.player.position
		for put: Array in [["tools:rain_catcher", Vector3(1.5, 0.0, -1.5), 150.0], ["tools:rain_barrel", Vector3(-1.5, 0.0, -0.5), 110.0]]:
			var e: Dictionary = pl.put(put[0], pl.spot_near(here + put[1]))
			e.water = put[2]
			pl.water_changed.emit(e)
		for i in 10:
			await process_frame
	if shot.get("campfire", false):
		# A few branches to feed it with; the window opens at the client's copy of the fire.
		main.host.player.inventory.add("resources:branch", 6)
		await process_frame
		await process_frame
		for e in main.placed.things:
			if main.placed.is_fire(e):
				main.hud.open_prop(e)
				break
	if shot.has("tap_station"):
		# Station `item` set down by the player and tapped, the things of `bag` [[item, count], ...] had before.
		for st: Array in shot.tap_station.get("bag", []):
			main.host.player.inventory.add(st[0], st[1])
		var pl = main.session.placed
		var put: Dictionary = pl.put(shot.tap_station.item, pl.spot_near(main.player.position + Vector3(1.5, 0.0, -1.0)), {"fuel": 600.0})
		for i in 10:
			await process_frame
		main.hud.open_prop(main.placed.at(put.cell))
		for i in 30:
			await process_frame
	if shot.has("batch"):
		await _batch(shot.batch[0], shot.batch[1])
	if shot.has("laid"):
		await _laid(shot.laid)
	if shot.get("vat", false):
		# A dye vat by the player, opened: things of the bag to dye anew (the tunic dyed
		# pink), dyes and ash.
		var inv = main.host.player.inventory
		for id: String in ["tools:fiber_tunic", "tools:linen_shirt", "tools:shell_beads", "tools:bandana"] \
				+ shot.get("vat_more", []):
			inv.add(id, 1)
		for i in inv.slots.size():
			if inv.slots[i] != null and inv.slots[i][0] == "tools:fiber_tunic":
				inv.set_dye(i, "plants:dye_pink")
		for dye: String in ["plants:dye_red", "plants:dye_blue", "plants:dye_green", "plants:dye_white", "plants:dye_purple"]:
			inv.add(dye, 2)
		inv.add("plants:ash", 3)
		var pl = main.session.placed
		pl.put("plants:dye_vat", pl.spot_near(main.player.position + Vector3(1.5, 0.0, -0.5)))
		for i in 10:
			await process_frame
		for e in main.placed.things:
			if e.item == "plants:dye_vat" and not shot.get("shut", false):
				main.hud.open_prop(e)
				break
		if shot.has("vat_tab"):
			# A tab of where the things are worn chosen (CraftPanel._wear_tabs).
			main.hud.bag.craft._wear_tabs.pick(shot.vat_tab)
			for i in 5:
				await process_frame
		if shot.get("shut", false) and main.hud.bag.visible:
			main.hud.toggle_bag()
		if shot.get("shut", false):
			main.render_toggles.set_hidden("chunks: grass", true)
			for i in 10:
				await process_frame
		for i in 10:
			await process_frame
	if shot.get("give_all", false):
		# The playtest's free items turned on: one of every thing, the bag wider for them.
		main.settings.set_free_items(true)
		for i in 10:
			await process_frame
	if shot.has("bag_tab"):
		# A kind of the bag chosen (Items.CATEGORIES).
		main.hud.bag._kinds.pick(shot.bag_tab)
		for i in 10:
			await process_frame
	if shot.has("bag_search"):
		# The bag's slots pulled down: «Поиск» over them, with these words.
		await _search(main.hud.bag._search, shot.bag_search)
	if shot.has("store_types"):
		# The storages near by type (StoreHeads): `fold` names the types folded, `to` the one whose way is tapped.
		for type: String in shot.store_types.get("fold", []):
			main.settings.set_folded(type, true)
		main.hud.bag.refresh()
		if shot.store_types.has("to"):
			main.hud.bag.heads._ways[shot.store_types.to].pressed.emit()
			var from := Time.get_ticks_msec()
			while Time.get_ticks_msec() - from < main.hud.bag.GLIDE_WAIT:
				await process_frame
	if shot.get("craft", false):
		_craft(shot.get("forge", false), shot.get("weave", false), shot.get("smith", false), shot.get("dry", false), shot.get("barrel", false))
		if shot.has("queue_more"):
			# More queued after the axe: [[item given, how many], ...] then [[recipe, times], ...];
			# past the cells the queue shows its rows «×N» (CraftQueue.groups).
			var qinv = main.host.player.inventory
			for st: Array in shot.queue_more[0]:
				qinv.add(st[0], st[1])
			for q: Array in shot.queue_more[1]:
				main.host.workshop.start(Crafting.get_recipe(q[0]), q[1])
		if shot.has("recipe"):
			main.host.player.inventory.add("materials:cord", 2)
			# Dyes in the bag, one picked in the «Краситель» row (a thing that can be dyed);
			# `room` empties that many bag slots from the end first, for more dyes.
			var bag = main.host.player.inventory
			for k in shot.get("room", 0):
				var i: int = bag.slots.size() - 1 - k
				if bag.slots[i] != null:
					bag.take_slot(i, int(bag.slots[i][1]))
			for dye: String in shot.get("dyes", []):
				main.host.player.inventory.add(dye, 3)
			# Known even with no dye in the bag (craft-dye-none).
			main.host.workshop.knowledge._known[shot.recipe] = true
			main.workshop.knowledge._known[shot.recipe] = true
			# The parts it needs taken out of the bag (craft-parts: the switch «Делать вместе с
			# заготовками» on shows them made first); `parts_go` starts it with them.
			# `more` adds stacks; `parts_only` presses «>|» (the switch off) and lets the
			# queue go.
			for id: String in shot.get("short", []):
				bag.remove(id, bag.count(id))
			for st: Array in shot.get("more", []):
				bag.add(st[0], st[1])
			if shot.get("know_all", false):
				for r in Crafting.RECIPES:
					main.host.workshop.knowledge._known[r.id] = true
					main.workshop.knowledge._known[r.id] = true
				# The cells of the recipes come a few a frame: the one chosen must be among them.
				main.hud.bag.craft.refresh_now()
				for i in 240:
					await process_frame
			if shot.get("barrel", false):
				# Its tab at the barrel, now that its recipes are known (they were not when it was tapped).
				for i in 20:
					await process_frame
				for e: Dictionary in main.placed.things:
					if e.item == "plants:fermenting_barrel":
						main.hud.bag.show_station(e)
			main.hud.bag.craft.choose_recipe(shot.recipe)
			if shot.get("parts_go", false) or shot.get("parts_only", false):
				# The queue emptied (and paused for parts_go, so the parts are seen before the thing).
				main.host.workshop.cancel_all()
				main.host.workshop.paused = not shot.get("parts_only", false)
				for i in 10:
					await process_frame
				if shot.get("parts_only", false):
					main.hud.bag.craft._start_parts()
				else:
					main.hud.bag.craft._start(1)
				for i in 20:
					await process_frame
				main.hud.bag.craft.refresh_now()
			if shot.has("dye"):
				await process_frame
				main.hud.bag.craft._dye = shot.dye
				main.hud.bag.craft.refresh_now()
		if shot.get("alone_open", false):
			# A station that works by itself (Workshop.leave): what was left at the rack half done,
			# one more of it ready, its slots opened as a tap on it opens them.
			for e: Dictionary in main.session.placed.things:
				if e.items != null and Items.alone(e.item) > 0.0:
					if e.items.works.is_empty():
						main.host.workshop.start(Crafting.get_recipe(shot.get("recipe", "materials:leather")), 2)
					e.items.work(0.5 * maxf(0.001, main.host.workshop.alone_days(Crafting.get_recipe(shot.get("recipe", "materials:leather")))))
					e.items.add("materials:leather", 1)
					for i in 6:
						await process_frame
					main.hud.open_prop(e)
					main.hud.bag.refresh_state()
					for i in 30:
						await process_frame
					var k: int = main.hud.bag.chests.map(func(c: Dictionary) -> String: return c.item).find(e.item)
					if k >= 0:
						print("its slots on the client: ", main.hud.bag.chests[k].items.slots, " works ", main.hud.bag.chests[k].items.works)
					print("alone station strip: ", k, " of ", main.hud.bag.chests.map(func(c: Dictionary) -> String: return c.item))
					if k >= 0 and k < main.hud.bag.chest_grids.size():
						main.hud.bag.scroll.scroll_vertical = int(main.hud.bag.strip_top(main.hud.bag.chest_grids[k].line)) - 4
					for i in 6:
						await process_frame
		if shot.has("put_in"):
			# Things laid into the store near by its recipes (Workshop.put_in: [[recipe, times], ...]),
			# then its slots opened as a tap on it opens them, the list glided to its strip.
			for q: Array in shot.put_in:
				main.host.workshop.knowledge._known[q[0]] = true
				main.host.workshop.start(Crafting.get_recipe(q[0]), q[1])
			for i in 10:
				await process_frame
			for e: Dictionary in main.session.placed.things:
				if e.items != null and Crafting.put_store(e.item):
					main.hud.open_prop(e)
					main.hud.bag.refresh_state()
					for i in 40:
						await process_frame
		if shot.get("unknown", false) or shot.get("idle", false):
			while not main.host.workshop.queue.jobs.is_empty():
				main.host.workshop.queue.cancel(0)
			main.hud.bag.craft.refresh_now()
		if shot.get("unknown", false):
			main.host.workshop.knowledge.seen.clear()
			main.host.workshop.knowledge._known.clear()
			main.hud.bag.craft.refresh_now()
		if shot.get("know_all", false):
			for r in Crafting.RECIPES:
				main.host.workshop.knowledge._known[r.id] = true
				main.workshop.knowledge._known[r.id] = true
			main.hud.bag.craft.refresh_now()
		if shot.get("free", false):
			# The playtest's free items: every recipe, «получить» on the one chosen.
			main.settings.set_free_items(true)
			main.hud.bag.craft._choose(shot.get("recipe", "tools:lantern"))
			# The cells of the recipes come a few a frame.
			for i in 240:
				await process_frame
		if shot.has("new_recipes"):
			# The last `new_recipes` recipes known are new: their cells and the tab carry a dot.
			var craft = main.hud.bag.craft
			# What the bag teaches comes from the server a few frames on.
			for i in 30:
				await process_frame
			var list: Array = main.workshop.recipes()
			craft._marks.read_all(PackedStringArray(list.map(func(r: Dictionary) -> String: return "r:" + r.id)))
			for i in mini(int(shot.new_recipes), list.size() - 1):
				craft._marks._data.read.erase("r:" + list[list.size() - 1 - i].id)
			craft.refresh_now()
			main.hud.bag.refresh()
			for i in 10:
				await process_frame
		if shot.has("craft_tab"):
			# A kind of the craft tab chosen (Items.CATEGORIES).
			main.hud.bag.craft._tabs.pick(shot.craft_tab)
			for i in 30:
				await process_frame
		if shot.has("again"):
			# «Повторить последнее» as after asking for recipe `again`.
			main.hud.bag.craft._last = [shot.again, "", false]
			main.hud.bag.craft.refresh_now()
		if shot.has("pin"):
			# Recipe `pin` pinned in the corner under the state (PinnedRecipe), chosen in the tab.
			main.host.workshop.knowledge._known[shot.pin] = true
			main.workshop.knowledge._known[shot.pin] = true
			main.hud.pin_recipe(shot.pin)
			main.hud.bag.craft.choose_recipe(shot.pin)
			for i in 10:
				await process_frame
		if shot.has("search"):
			# The cells pulled down: «Поиск» over them, with these words.
			await _search(main.hud.bag.craft.search, shot.search)
		if shot.get("closed", false):
			main.hud.toggle_bag()
		if shot.has("on"):
			for e in main.session.placed.things:
				if e.item == shot.on[0]:
					main.player.position = (Vector3(e.cell) + shot.on[1]) * main.CELL
			for i in 30:
				await process_frame


## The craft tab open at furnace `item` (the shot's `put`) with recipe `id` chosen and three slots' worth
## of it laid in there (Workshop.leave): one ready, one half-way, one just begun. What more is made of
## lies in the chest the shot `put` by it; the clock goes as in a game, for the hours the fire burns on.
func _batch(item: String, id: String) -> void:
	var shop = main.host.workshop
	var r := Crafting.get_recipe(id)
	var stack: int = Workshop.times_a_slot(r)
	main.session.clock.time_speed = 0.1
	for one: Dictionary in Crafting.RECIPES:
		if one.at == item:
			shop.knowledge._known[one.id] = true
			main.workshop.knowledge._known[one.id] = true
	main.host.player.inventory.take_all()
	var here := func(e: Dictionary, what: String) -> bool:
		return e.item == what and Placed.center(e).distance_to(main.host.player.position) < 6.0
	for e: Dictionary in main.session.placed.things:
		if here.call(e, "tools:chest"):
			for need: String in r.needs:
				e.items.add(need, int(r.needs[need]) * stack * 4)
	for e: Dictionary in main.session.placed.things:
		if here.call(e, item):
			for part in [0.4, 0.5, 0.1]:
				shop.start(r, stack)
				e.items.work(shop.alone_days(r) * part)
	for e: Dictionary in main.placed.things:
		if here.call(e, item):
			main.hud.open_prop(e)
			main.hud.bag.show_station(e)
	# The cells of the recipes come a few a frame: the one chosen must be among them.
	for i in 200:
		await process_frame
	main.hud.bag.craft.choose_recipe(id)
	for i in 10:
		await process_frame


## One thing `one` of `laid` ([item, how many, recipe, share of its work done, [[item, how many], ...] put in the bag for
## it]) laid out of the player's bag into the first empty slot of `station`; returns that slot.
func _lay_one(station: Dictionary, one: Array) -> int:
	var shop = main.host.workshop
	var inv = main.host.player.inventory
	for need: Array in one[4] if one.size() > 4 else []:
		inv.add(need[0], need[1])
	inv.add(one[0], one[1])
	var i: int = inv.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == one[0])
	var to: int = station.items.slots.find(null)
	StationLoads.lay(shop, station, inv, i, to)
	if one[2] != "":
		StationLoads.turn(shop, station, to, Crafting.get_recipe(one[2]))
	station.items.lay_work(to, station.items.slots[to], station.items.works[to], float(one[3]))
	return to


## Station `l.at` of the shot's `put` with things laid into it (StationLoads), opened beside the bag as a tap on it opens
## it: `l.lay` is [item, how many, recipe ("" for the station's own pick), share of its work done] for a slot each; then
## `l.bag` and `l.chest`, [item, how many] each, lie in the bag and in the chest near; slot `l.choose` of the station is
## chosen, or that of an item of the bag; with `l.closed` the window stays shut, with `l.out` the station's fire is put out.
## The clock goes as in a game, for the hours the fire burns on.
func _laid(l: Dictionary) -> void:
	var shop = main.host.workshop
	var inv = main.host.player.inventory
	main.session.clock.time_speed = 0.1
	for one: Dictionary in Crafting.RECIPES:
		shop.knowledge._known[one.id] = true
		main.workshop.knowledge._known[one.id] = true
	inv.take_all()
	var here := func(e: Dictionary, what: String) -> bool:
		return e.item == what and Placed.center(e).distance_to(main.host.player.position) < 6.0
	var near: Array = main.session.placed.things
	var stations: Array = near.filter(here.bind(l.at))
	var station: Dictionary = stations[0]
	# How far each work is as the picture is taken: a roast is done while the window opens on a slow computer.
	var gone := {}
	for one: Array in l.lay:
		# A sixth number: which of the stations of that kind near it goes into (0, the first set down).
		var into: Dictionary = stations[int(one[5]) if one.size() > 5 else 0]
		var to := _lay_one(into, one)
		if float(one[3]) < 1.0 and into == station:
			gone[to] = float(one[3])
		inv.take_all()
	# What has had all its time is ready.
	station.items.work(0.0001)
	for one: Array in l.get("bag", []):
		inv.add(one[0], one[1])
	for e: Dictionary in near:
		if here.call(e, "tools:chest"):
			for one: Array in l.get("chest", []):
				e.items.add(one[0], one[1])
	for i in 10:
		await process_frame
	if l.get("out", false):
		main.session.placed.put_out(station)
	if l.get("closed", false):
		# What lies there as it is seen at the station itself (Cooking).
		return
	var bag = main.hud.bag
	for e: Dictionary in main.placed.things:
		if here.call(e, l.at):
			main.hud.open_prop(e)
	for i in 60:
		await process_frame
	if l.has("choose"):
		if l.choose is int:
			bag.tap_slot(l.choose, bag.chests.find_custom(here.bind(l.at)))
		else:
			bag.tap_slot(main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == l.choose))
	for i in 20:
		await process_frame
	for k: int in gone:
		if station.items.works.has(k):
			station.items.lay_work(k, station.items.slots[k], station.items.works[k], gone[k])
	for i in 10:
		await process_frame


## Shows search field `field` (PullSearch) as a pull of its list does and types `words`.
func _search(field: Node, words: String) -> void:
	field.reveal()
	field.text = words
	field.changed.emit()
	# The craft tab's cells come a few a frame.
	for i in 200:
		await process_frame
