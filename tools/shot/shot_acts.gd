extends "res://tools/shot/shot_scene.gd"
## What the player does in a shot and what the screen shows over the world.
## A part of tools/shot.gd (its chain of parts is told there).


## What the player does in a shot: walking, hands, chopping, hunting, keys and messages.
func _act(shot_name: String, shot: Dictionary) -> void:
	await process_frame
	if shot.get("walk", false) is bool and shot.get("walk", false):
		# `walk` true (a number is a walk through the frames, see tools/shot.gd): a walk in a hook south-east, then west, over a flat open spot, leaving
		# footprints.
		main.player.position = places.flat_near(main.world, main.player.position)
		for i in 100:
			main.player.body.move_input = Vector2(0.6, 0.8) if i < 50 else Vector2(-1.0, 0.0)
			main.player.step(1.0 / 30.0, false)
			main._leave_footprints(1.0 / 30.0)
			await process_frame
		main.player.body.move_input = Vector2.ZERO
		for i in 10:
			await process_frame
	if shot.has("stride_frames"):
		# A walk east over a flat open spot at the game's pace, a picture each frame
		# (<name>-s01.png and on): when each new footprint shows (tracks.gd).
		main.player.position = places.flat_near(main.world, main.player.position + Vector3(-4.0, 0.0, -6.0))
		for i in 10:
			await process_frame
		for i in int(shot.stride_frames):
			main.player.body.move_input = Vector2(1.0, 0.0)
			main.player.step(1.0 / 30.0, false)
			main._leave_footprints(1.0 / 30.0)
			await process_frame
			if not keys_only:
				root.get_texture().get_image().save_png(out_dir.path_join("%s-s%02d.png" % [shot_name, i + 1]))
		main.player.body.move_input = Vector2.ZERO
	if shot.has("drift_walk"):
		# West of the highest snowdrift near, then over it east at the game's pace, a
		# picture each frame (<name>-d01.png and on): the body walks on the drifts
		# (Body._drift; the grids round it are made in the frames waited first).
		var mid: Vector3 = places.big_drift(main.world, main.player.position)
		main.player.position = (mid + Vector3(-float(shot.get("drift_from", 4.0)), 0.5, 0.0)) * CELL
		main.chunks.build_around()
		for i in 90:
			await process_frame
		for i in int(shot.drift_walk):
			main.player.body.move_input = Vector2(1.0, 0.0)
			main.player.step(1.0 / 30.0, false)
			main._leave_footprints(1.0 / 30.0)
			await process_frame
			print("drift walk %d: feet %.2f over the ground's level %d" % [i + 1, main.player.position.y / CELL - mid.y, mid.y])
			if not keys_only:
				root.get_texture().get_image().save_png(out_dir.path_join("%s-d%02d.png" % [shot_name, i + 1]))
		main.player.body.move_input = Vector2.ZERO
	if shot.has("brush_walk"):
		# Into a tree's crown from `brush_from` cells south of its trunk, north at a quarter of the
		# game's pace, a picture every other frame (<name>-w01.png and on): the snow off a snowy
		# crown brushed past (CrownSnow._brush).
		var w = main.world
		var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		var best := from
		var best_d := 1 << 30
		for col: Vector2i in w.trees:
			var d := (col - from).length_squared()
			if d < best_d and w.log_col(col.x, col.y) != 0 and w.leaf_col(col.x, col.y + 1) != 0:
				best_d = d
				best = col
		var back := int(shot.get("brush_from", 6))
		main.player.position = Vector3(best.x + 0.5, w.surface_y(best.x, best.y + back), best.y + back + 0.5) * CELL
		main.host.player.position = main.player.position
		main.render_toggles.set_hidden("chunks: grass", true)
		main.chunks.build_around()
		for i in 60:
			await process_frame
		Engine.time_scale = 0.25
		for i in int(shot.brush_walk):
			main.player.body.move_input = Vector2(0.0, -1.0) if i < int(shot.get("brush_steps", 40)) else Vector2.ZERO
			main.player.step(1.0 / 40.0, false)
			await process_frame
			if not keys_only and i % 2 == 1:
				root.get_texture().get_image().save_png(out_dir.path_join("%s-w%02d.png" % [shot_name, i / 2 + 1]))
		main.player.body.move_input = Vector2.ZERO
		Engine.time_scale = 1.0
	if shot.has("tread"):
		# A walk where the player stands, in legs [x east, y south, frames], leaving
		# footprints and trodden grass (tracks.gd, trample.gd), at the game's pace
		# however slowly the frames are drawn here.
		var trample = main.tracks.trample
		trample.set_process(false)
		for leg: Array in shot.tread:
			for i in int(leg[2]):
				main.player.body.move_input = Vector2(leg[0], leg[1])
				main.player.step(1.0 / 30.0, false)
				main._leave_footprints(1.0 / 30.0)
				trample.step(1.0 / 30.0)
				await process_frame
		trample.set_process(true)
		main.player.body.move_input = Vector2.ZERO
		main.player.facing = shot.get("facing", "s")
		for i in 3:
			await process_frame
	if shot.has("hands"):
		await _hands(shot.hands)
		if shot.has("burnt"):
			# The light in hand burned this share of its time (Character.burning).
			var held: String = main.character.light_held()
			for who in [main.character, main.host.player]:
				who.burning[held] = [Items.burns(held) * float(shot.burnt)]
	if shot.has("ore_sense"):
		await _ore_sense(int(shot.ore_sense.get("level", 9)), int(shot.ore_sense.get("strikes", 3)), float(shot.get("slow", 1.0)))
	if shot.has("vein"):
		await _vein(shot.vein)
	if shot.has("chop_tree"):
		await _chop_tree(int(shot.chop_tree), float(shot.get("slow", 1.0)))
	if shot.has("shake_tree"):
		await _shake_tree(int(shot.shake_tree), float(shot.get("slow", 1.0)), shot.get("nest", false),
			shot.get("acts", []).any(func(a: Array) -> bool: return str(a[2]) == "shake"))
	if shot.has("crew"):
		await _crew(shot.crew)
	if shot.has("fell_chop"):
		await _fell_chop(shot_name, int(shot.fell_chop), float(shot.get("slow", 1.0)), int(shot.get("fell_frames", 24)),
			int(shot.get("fell_ms", 160)))
	if shot.has("blow_seeds"):
		await _blow_seeds(float(shot.blow_seeds))
	if shot.has("blow_down"):
		_blow_down(int(shot.blow_down))
	if shot.has("fell_after"):
		# The thick trees fall now, felled from the south (TreeHits.fall): `fell_after` pictures
		# (<name>-s01.png and on) 0.2 s of the fall apart, however slowly the frames are drawn here.
		# After `blow_down` the storm felled them already.
		var hits = main.effects.trees
		var rows: Array = [] if shot.has("blow_down") else places.felling_at.slice(int(shot.get("fell_from", 0)),
			int(shot.get("fell_from", 0)) + int(shot.get("fell_rows", 1000)))
		for c: Vector3i in rows:
			if shot.has("fall_way"):
				# Struck from the other side of `fall_way` eighths of a turn (0 east, 2 south: toward the camera).
				var way := Vector2.from_angle(int(shot.fall_way) * PI / 4.0)
				hits._struck[Vector2i(c.x, c.z)] = (Vector3(c) + Vector3(0.5 - way.x, 0.0, 0.5 - way.y)) * CELL
			Felling.fell(main.world, c + Vector3i(0, 1, 0), Vector2(0.3, -1.0))
			main.chunks.on_cell_changed(c)
		hits.set_process(false)
		for i in 600:
			if not hits._falling.is_empty():
				break
			await process_frame
		for i in int(shot.fell_after):
			for j in 3:
				for f: Array in hits._falling:
					f[3] = 0.2 * i
				hits._process_falls(0.0)
				await process_frame
			if not keys_only:
				root.get_texture().get_image().save_png(out_dir.path_join("%s-s%02d.png" % [shot_name, i + 1]))
		hits.set_process(true)
	if shot.has("strike_animal"):
		await _strike_animal(str(shot.strike_animal), shot.get("kill", false))
	if shot.has("pan_wash"):
		await _pan_wash(float(shot.get("slow", 1.0)))
	if shot.has("cast"):
		await _cast(shot.cast == "bite", str(shot.get("hands", {}).get("facing", "")))
	if shot.has("pit"):
		places.pit_round(main.world, Vector3i((main.player.position / CELL).floor()), int(shot.pit))
		for i in 30:
			await process_frame
	if shot.get("wall", "") is String and shot.get("wall", "") == "north":
		# Right behind the player where they stand now.
		places.wall(main.world, Vector3i((main.player.position / CELL).floor()), true)
		main.roof.build(main.world)
		for i in 20:
			await process_frame
	if shot.has("prey"):
		# One animal [kind, east, south] of the player, standing still.
		var life = main.session.wildlife
		for c in life.animals:
			c.pos = main.player.position + Vector3(60.0, 0.0, 60.0)
			c.target = c.pos
			c.think = 100.0
		var at: Vector3 = main.player.position + Vector3(shot.prey[1], 0.0, shot.prey[2]) * CELL
		at.y = life.ground(at.x, at.z)
		var one = life._add(shot.prey[0], at)
		one.think = 100.0
		one.facing = -1.0
		if shot.has("flight"):
			# Something shot on its way to the animal, caught halfway.
			var from: Vector3 = main.player.position + Vector3(0.0, 0.6, 0.0)
			main.props.fly_shot([shot.flight, from, at + Vector3(0.0, 0.3, 0.0), 12.0])
			for i in 30:
				await process_frame
	if shot.has("pond_fish"):
		# Fish let out into a pond (WorldActions.release_fish): [kind, east, south] of the player, the player's own,
		# swimming about where they were let out.
		var life = main.session.wildlife
		for b: Array in shot.pond_fish:
			var at: Vector3 = main.player.position + Vector3(b[1], 0.0, b[2]) * CELL
			at.y = life.water_top(at.x, at.z)
			var one = life.release(b[0], at, 0)
			one.stay = one.pos
			one.target = one.pos
		for i in 10:
			await process_frame
	if shot.has("beasts"):
		# Animals [kind, east, south, state] of the player, standing still in that state
		# (a warning, a bite) and turned toward the player; `coats`: the look of each in turn
		# (Animal.tint: a tint, a breed), where the land is not to choose it. The land's own animals are sent far
		# away first; with `beasts_keep` only those the shot's own fear (standing still, they would be eaten).
		var life = main.session.wildlife
		for c in life.animals:
			if shot.get("beasts_keep", false) \
					and not shot.beasts.any(func(b: Array) -> bool: return AiRules.is_threat(b[0], c.kind)):
				continue
			c.pos = main.player.position + Vector3(60.0, 0.0, 60.0)
			c.target = c.pos
			c.think = 100.0
		var turned := []
		var coats: Array = shot.get("coats", [])
		for n: int in shot.beasts.size():
			var b: Array = shot.beasts[n]
			var at: Vector3 = main.player.position + Vector3(b[1], 0.0, b[2]) * CELL
			at.y = life.ground(at.x, at.z)
			if shot.has("home") and at.y > main.player.position.y + 2.0 * CELL:
				# In a home on its floor, not on the roof over it.
				at.y = main.player.position.y
			if AiRules.SPECIES[b[0]].get("swims", false) and is_finite(life.water_top(at.x, at.z)):
				# A swimmer on water floats on it (a duck), not at its bottom.
				at.y = life.water_top(at.x, at.z)
			var one = life._add(b[0], at, int(coats[n]) if n < coats.size() else -1)
			# A fifth "free": it goes about its life from the start (a duck swimming about), or with `beasts_hold`
			# from the first frame on (see _let_pack_go), standing where it was put till then however long the land
			# took to settle (the deer that flee one by one as the walker comes).
			one.think = 0.5 if b.size() > 4 and b[4] == "free" else 100.0
			if b.size() > 4 and b[4] == "free" and shot.get("beasts_hold", false):
				one.think = 100.0
				_pack.append([one, one.wind])
			one.facing = -signf(b[1])
			one.state = b[3]
			# A sixth: the health left of one hit before (its species' `health` else).
			if b.size() > 5:
				one.health = int(b[5])
			turned.append(one)
		for i in 10:
			if i == 4:
				# A beast is drawn turned the way it last went by a pixel or more (Creatures._went): that much toward the player.
				for one in turned:
					one.pos.x += 0.08 * one.facing
			await process_frame
	if shot.has("flock"):
		await _place_flock(shot)
	if shot.has("stalk"):
		# Stalking (Character.quiet): `stalk` [kind, east, south, stick east,
		# stick south]: the only beast, standing till the frames begin, and the stick
		# held as the frames are taken (_stalk_go), slow (quiet) or full.
		var life = main.session.wildlife
		for c in life.animals.duplicate():
			life._remove(c)
		var b: Array = shot.stalk
		var at: Vector3 = main.player.position + Vector3(b[1], 0.0, b[2]) * CELL
		at.y = life.ground(at.x, at.z)
		var one = life._add(b[0], at)
		one.think = 1000.0
		_pack.append([one, one.wind])
		main.render_toggles.set_hidden("chunks: grass", true)
	if shot.has("pack"):
		# The beasts among themselves, the people out of their minds (Wildlife.people
		# empty): `pack` [kind, east, south, hunger, wind], the first leading the rest of
		# its kind; `carrion` [kind, east, south]: a beast's body lying there.
		var life = main.session.wildlife
		life.people = []
		for c in life.animals.duplicate():
			life._remove(c)
		var leads := {}
		for b: Array in shot.pack:
			var at: Vector3 = main.player.position + Vector3(b[1], 0.0, b[2]) * CELL
			at.y = life.ground(at.x, at.z)
			var one = life._add(b[0], at)
			one.hunger = b[3]
			one.wind = b[4]
			# Standing till the frames begin (see _let_pack_go).
			one.think = 1000.0
			_pack.append([one, float(b[4])])
			if leads.has(b[0]):
				one.lead = leads[b[0]]
				one.spot = Vector3(b[1], 0.0, b[2]) * CELL - leads[b[0]].pos + main.player.position
			else:
				leads[b[0]] = one
		if shot.has("carrion"):
			var at: Vector3 = main.player.position + Vector3(shot.carrion[1], 0.0, shot.carrion[2]) * CELL
			at.y = life.ground(at.x, at.z)
			var d: Array = main.world.add_drop(AiRules.SPECIES[shot.carrion[0]].carcass, at, 0.0, {"n": 1, "body": shot.carrion[0]})
			var key := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
			life.note_body(key, d)
			main.props.show_drops(key)
		main.render_toggles.set_hidden("chunks: grass", true)
		for i in 5:
			await process_frame
	if shot.has("drops"):
		# Things lying in a row in front of the player, not picked up (WorldActions.PICKUP_NONE).
		main.settings.set_value("pickup", 3)
		var w = main.world
		var p: Vector3 = main.player.position
		for i in shot.drops.size():
			# An item id (the row), or [item, x, z]: that many cells off the player (a watering can by a bed).
			var d: Variant = shot.drops[i]
			var at := p + Vector3(-1.5 + i * 0.6, 0.0, 1.0)
			if d is Array:
				at = p + Vector3(float(d[1]), 0.0, float(d[2])) * CELL
				d = d[0]
			var h: float = w.ground_height(at.x / CELL, at.z / CELL)
			w.add_drop(d, Vector3(at.x, h * CELL if h >= 0.0 else at.y, at.z), i * 0.7)
			main.props.show_drops(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	if shot.has("wash_up"):
		# The sea's shore after a storm (Storms.wash_up): `wash_up` days of a full wind on the
		# chunks around the player, the things lying there not picked up.
		main.settings.set_value("pickup", 3)
		var c: Vector2i = WorldData.chunk_key(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				main.session.storms.wash_up(c + Vector2i(dx, dz), float(shot.wash_up))
		for i in 5:
			await process_frame
	if shot.has("wildfire"):
		# A forest fire (Wildfire): [seconds, dx, dz]: the tree nearest dx, dz cells from the
		# player catches fire in a dry summer and burns that many seconds of fire, run at
		# once (the frames between let the view follow).
		# The shaders warmed first (their note covers the middle of the screen).
		while main.warmup != null:
			await process_frame
		var fire = main.session.wildfire
		var clock = main.session.clock
		clock.wet = 0.0
		clock.rain = 0.0
		var p: Vector3 = main.player.position
		var want := Vector2i(floori(p.x / CELL) + int(shot.wildfire[1]), floori(p.z / CELL) + int(shot.wildfire[2]))
		var best := Vector2i.ZERO
		var best_d := INF
		for col: Vector2i in main.world.trees:
			var d := Vector2(col - want).length()
			if d < best_d and Growth.standing_look(main.world, col) >= 0:
				best_d = d
				best = col
		# `strike_frames`: that many frames of the lightning striking it, slowed down,
		# <name>-s01.png and on.
		Engine.time_scale = 0.1 if shot.has("strike_frames") else 1.0
		main.actions.struck.emit(Vector3(best.x + 0.5, main.world.surface_y(best.x, best.y) + 8, best.y + 0.5) * CELL)
		fire.ignite(best, true)
		for i in int(shot.get("strike_frames", 0)):
			await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("%s-s%02d.png" % [shot_name, i + 1]))
		Engine.time_scale = 1.0
		var steps := int(float(shot.wildfire[0]) / fire.TICK)
		# `wildfire_frames` [n, seconds]: a time-lapse of n frames that many seconds of fire
		# apart, <name>-t01.png and on, taken as the fire burns.
		var lapse: Array = shot.get("wildfire_frames", [0, 0.0])
		var every := maxi(1, int(float(lapse[1]) / fire.TICK))
		if int(lapse[0]) > 0:
			steps = int(lapse[0]) * every
		for i in steps:
			fire.step_around(fire.TICK, [p])
			if int(lapse[0]) > 0 and i % every == every - 1:
				for k in 4:
					await process_frame
				root.get_texture().get_image().save_png(out_dir.path_join("%s-t%02d.png" % [shot_name, i / every + 1]))
			elif i % 8 == 0:
				await process_frame
		var where := []
		for col: Vector2i in fire.burning:
			where.append("%s%s" % ["T" if fire.burning[col].kind == fire.TREE else "g", col - Vector2i(floori(p.x / CELL), floori(p.z / CELL))])
		var drawn := []
		for col: Vector2i in main.effects.wildfire:
			var f: Dictionary = main.effects.wildfire[col]
			if not f.parts.is_empty():
				drawn.append("%s top %.1f at %s" % [col, f.top, f.parts[0].position])
		Journal.info("shot", "wildfire drawn: " + ", ".join(drawn))
		Journal.info("shot", "wildfire: %d burning, %.0f burnt, struck %s: %s" % [fire.burning.size(), fire.spent, best, " ".join(where)])
		# `burn_days`: the burn then ages that many days (the stages of a burn,
		# ActionsNature._scorch_back: morels, fireweed, saplings), the season kept.
		for d in int(shot.get("burn_days", 0)):
			clock.day += 1
			for key: Vector2i in main.world.scorch.keys():
				main.actions.overgrow(key)
		if shot.has("burn_days"):
			var stages := {}
			for key: Vector2i in main.world.scorch:
				for col: Vector2i in main.world.scorch[key]:
					var m: String = Mat.IDS[main.world.get_cell(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)]
					stages[m] = stages.get(m, 0) + 1
			Journal.info("shot", "burn after %d days: %s" % [int(shot.burn_days), stages])
			for i in 60:
				await process_frame
		for i in 10:
			await process_frame
	if shot.has("wildfire_set"):
		# Columns set burning and held so (Wildfire, no step spreads nor burns them out),
		# to see the flames: {trees: how many standing trees nearest `at` [dx, dz] cells off the
		# player, grass: [west, north, east, south] cells off the player}.
		while main.warmup != null:
			await process_frame
		var fire = main.session.wildfire
		main.session.clock.wet = 0.0
		main.session.clock.rain = 0.0
		var held: Dictionary = shot.wildfire_set
		var me := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		if held.has("trees"):
			var want: Vector2i = me + Vector2i(int(held.at[0]), int(held.at[1]))
			var standing := []
			for col: Vector2i in main.world.trees:
				if Growth.standing_look(main.world, col) >= 0:
					standing.append([Vector2(col - want).length_squared(), col])
			standing.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			for i in mini(int(held.trees), standing.size()):
				fire.ignite(standing[i][1])
		if held.has("grass"):
			var box: Array = held.grass
			for dz in range(int(box[1]), int(box[3]) + 1):
				for dx in range(int(box[0]), int(box[2]) + 1):
					fire.ignite(me + Vector2i(dx, dz))
		# `spread`: the fire first spreads that many seconds as it does (a ragged front, the
		# burnt ground behind it).
		for i in int(float(held.get("spread", 0.0)) / fire.TICK):
			fire.step_around(fire.TICK, [main.player.position])
			if i % 8 == 0:
				await process_frame
		# Held: nothing more spreads, nothing burns out.
		fire.hold()
		Journal.info("shot", "wildfire set: %d burning" % fire.burning.size())
		for i in 40:
			await process_frame
	if shot.has("keys"):
		# Holds the keys while the shot is taken, so the walk animation shows.
		if not shot.has("ride"):
			main.player.position = places.flat_near(main.world, main.player.position)
		_hold(shot.keys, true)
		for i in int(shot.get("key_frames", 12)):
			await process_frame
	# Messages fade after a few seconds, longer than the settling above takes here.
	if shot.has("burst"):
		main.effects.burst(main.player.position + Vector3(0.6, 0.4, 0.0), main.Mat.index(shot.burst))
		for i in 3:
			await process_frame
	if shot.get("breathe", false):
		# Everyone breathes out at once, and the puffs are let rise a little.
		main.effects.air.breathe_now()
		await create_timer(0.5).timeout
	if shot.has("fuel"):
		# A campfire just north of the player, every fire this full, its flames given a
		# while to follow.
		var spot: Vector3i = main.session.placed.spot_near(main.player.position + Vector3(-0.5, 0.0, -3.0) * CELL)
		if spot.y >= 0:
			main.session.placed.put(main.session.placed.CAMPFIRE, spot)
		for e: Dictionary in main.session.placed.things:
			if main.session.placed.is_fire(e):
				e.fuel = Items.get_item(e.item).fire.most * float(shot.fuel)
				main.session.placed.fuel_changed.emit(e)
		await create_timer(1.5).timeout
	if shot.get("vane_toast", false):
		# What a weather vane tapped tells (Gathering.vane_reading).
		main.hud.toast(main.gathering.vane_reading(main.clock))
		await create_timer(0.8).timeout
	if shot.get("sundial_toast", false):
		# What a sundial tapped tells (Gathering.sundial_reading).
		main.hud.toast(main.gathering.sundial_reading(main.clock, main.sky.sun_light))
		await create_timer(0.8).timeout
	if shot.has("deeds"):
		# What the player did brings parts of collectible cards ([event, id] each, CardDeeds).
		for d: Array in shot.deeds:
			main.session.deeds.deed(main.host.player, d[0], d[1])
		await create_timer(0.8).timeout
	if shot.get("toast", false):
		main.hud.toast("[summer_has_come]")
		await process_frame
		await process_frame
	if shot.get("chat_lines", false):
		# The chat's lines come up as notifications do, and the host is told of the
		# server's comings and goings in a list of its own under the toasts.
		for l: Array in [[2, "Боря", "Привет! Пойдём к реке?"], [3, "Вова", "Я за вами, только дрова соберу"],
				[2, "Боря", "Жду у моста"]]:
			main.hud.chat.hear(l[0], l[1], l[2])
		main.hud.server_note(Lang.line("[s_joined_the_server_for]", ["Гена"]))
		main.hud.server_note(Lang.line("[s_lost_the_connection_the]", ["Вова", 30]))
		await create_timer(1.0).timeout
	if shot.get("chat_phrases", false):
		# The quick phrases over the chat's field (its button tapped), the chat opened as its
		# button does on a touch screen; two phrases said, each read in the player's language.
		for l: Array in [[2, "Боря", "[phrase_by_the_fire]"], [-1, "Аня", "[phrase_coming]"]]:
			main.hud.chat.hear(l[0], l[1], l[2])
			main.others.speak(l[0], l[2])
		main.hud.chat.open(false)
		main.hud.chat.toggle_phrases()
		await create_timer(1.0).timeout
	main.settings.set_value("ui_size", shot.get("ui_size", 2))
	main.settings.set_value("control_size", shot.get("control_size", 2))
	for k in ["minimap_size", "level_buttons", "camera_buttons", "layer_front_from",
			"layer_front_stretch", "layer_above_from", "layer_above_stretch", "layer_density", "layer_line", "layer_back", "cut_depth", "solo_social", "crt", "chroma", "soft_glow", "tilt_shift", "palette", "retro_pixel", "second_hand", "left_handed", "floating_stick", "low_windows", "fade_hud", "camera_gestures", "pixel_scale",
			"camera_cross", "level_folded", "photo_button", "card_look"]:
		main.settings.set_value(k, shot.get("settings", {}).get(k, main.settings.DEFAULTS[k]))
	# The switch «Делать вместе с заготовками» (craft-parts shots).
	main.settings.set_value("craft_parts", shot.get("settings", {}).get("craft_parts", false))
	# `faded`: the interface faded as when the game is left alone (HudFade); `aod`: the always-on screen after it.
	var still: bool = shot.get("faded", false) or shot.get("aod", false)
	main.hud.fader.set_process(not still)
	main.hud.fader.shown = main.hud.fader.FADED if still else 1.0
	main.hud.fader.dark = 1.0 if shot.get("aod", false) else 0.0
	main.hud.fader._apply()
	# `cross_open`: the folded camera cross opened, and kept open for the shot.
	if shot.get("cross_open", false):
		main.hud.open_cross()
		main.hud._cross_left = 1.0e9
	# `level_open`: the folded level column opened, and kept open for the shot.
	if shot.get("level_open", false):
		main.hud.open_level()
		main.hud._level_left = 1.0e9
	# `aim` {"share", "melee", "strong", "way"}: the weapon in hand drawn that share of the way (WeaponAim, pinned), locked on the
	# beast or player ahead; with `melee` a sword or a knife locked on them instead.
	if shot.has("aim"):
		var aim = main.controls.aim
		aim.pinned = float(shot.aim.get("share", 1.0))
		if shot.aim.get("strong", false):
			# A sword's blow held on at no one (WeaponAim.strong), the arc before the body.
			aim.begin_blow()
		elif shot.aim.get("melee", false):
			# A blow held on (WeaponAim.begin_blow) when the shot lets it go (`aim_grow`), else the lock alone.
			if aim.melee() and shot.has("aim_grow"):
				aim.begin_blow()
		else:
			aim.begin(aim.ACTION)
			if shot.aim.has("way"):
				# The way the stick points (WeaponAim._way, as _follow_stick keeps it), and the lock it makes.
				aim._way = Vector2(shot.aim.way[0], shot.aim.way[1]).normalized()
				aim.target = aim.lock_ahead(preload("res://src/shared/game/hands/actions_fight.gd").shot_reach(aim._item, 1.0))
		for i in 6:
			await process_frame
	# `stick_touch` [x, y]: a finger held there (shares of the screen), for the floating stick.
	if shot.has("stick_touch"):
		main.hud.stick_zone.visible = true
		var e := InputEventScreenTouch.new()
		e.pressed = true
		e.position = Vector2(shot.stick_touch[0], shot.stick_touch[1]) * main.hud.size - main.hud.stick_zone.position
		main.hud.stick_zone._gui_input(e)
	await process_frame
	await process_frame


## What the screen shows over the world: the body's state, markers, test pages, parts hidden.
func _show_overlays(shot: Dictionary) -> void:
	if shot.has("body"):
		# What the screen shows when the body is hurt, or healed and fed.
		var v = main.host.player.vitals
		if shot.body == "fed":
			v.health = 60.0
			v.satiety = 30.0
			for i in 3:
				await process_frame
			v.health = 75.0
			v.satiety = 55.0
		else:
			v.health -= 12.0
		for i in 4:
			await process_frame
	for m: Array in shot.get("markers", []):
		main.markers.add(Vector2i((main.player.position / CELL).floor().x, (main.player.position / CELL).floor().z) \
				+ Vector2i(m[0], m[1]), m[2], m[3] if m.size() > 3 else "", m[4] if m.size() > 4 else "")
	for i: int in shot.get("pin_markers", []):
		main.markers.pin(i, true)
	for i: int in shot.get("share_markers", []):
		main.markers.set_shared(i, true)
	if shot.has("markers"):
		await process_frame
	# Places discovered (backlog 2к item 5): [dx, dz, kind] each (a name and a colour given after them), noted by the server's knowledge as if seen, so the
	# client gets them as in play (the toast of each, the pins on the maps).
	for pl: Array in shot.get("found_places", []):
		main.host.workshop.knowledge.find_place(pl[2], Vector2i((main.player.position / CELL).floor().x,
			(main.player.position / CELL).floor().z) + Vector2i(pl[0], pl[1]))
	# Lands come to that a rare phenomenon comes to as well (Knowledge.lands): [dx, dz, biome id] each.
	for l: Array in shot.get("found_lands", []):
		main.host.workshop.knowledge.find_land(l[2], Vector2i((main.player.position / CELL).floor().x,
			(main.player.position / CELL).floor().z) + Vector2i(l[0], l[1]))
	if shot.has("found_places") or shot.has("found_lands"):
		for i in 20:
			await process_frame
	# `news`: the news of the rare phenomenon held told again now, as on its first day (they are told once).
	if shot.get("news", false):
		main.hud._phenomena_told.clear()
		main.hud._on_phenomena()
		for i in 20:
			await process_frame
	# A name and a colour the player gave a place: [dx, dz, kind, name, colour].
	for pl: Array in shot.get("found_places", []):
		if pl.size() > 3:
			var p := [pl[2], int((main.player.position / CELL).floor().x) + pl[0], int((main.player.position / CELL).floor().z) + pl[1]]
			main.markers.rename_place(p, pl[3], "")
			main.markers.recolor_place(p, pl[4])
	# A teammate's explored map passed to the player (backlog 2к item 7): [dx, dz, radius] in chunks, the land Боря saw
	# round that chunk, made by a generator of its own (the player's map never paints it) and passed piece by piece as
	# the server would (MapShare.take); then the toast of what came, as after the pieces stop.
	if shot.has("mate_map"):
		await _mate_map(shot.mate_map)
	if shot.get("test", false):
		main.hud.toggle_test()
		main.hud.settings_menu().show_section(shot.get("section", "world"))
	if shot.get("freezes", false):
		# A few made-up freezes of every band for the log's window.
		main.hud.perf.freeze_log = [
			[62.0, 74.0, [["browser", 40.0], ["drawing", 20.0]], ["mesh"], 310],
			[95.0, 128.0, [["drawing", 90.0], ["game", 25.0]], ["torch", "shader 2"], 420],
			[140.0, 312.0, [["engine", 250.0], ["game", 40.0]], ["save", "garbage 93 → 61 MB"], 380],
			[171.0, 58.0, [["browser", 45.0]], [], 300],
		]
		# `many` times as many, for two-figure counts on the tabs.
		var one: Array = main.hud.perf.freeze_log.duplicate(true)
		for i in shot.get("many", 1) - 1:
			main.hud.perf.freeze_log.append_array(one.duplicate(true))
	if shot.has("own_mods"):
		# As on a phone: the settings name the folder of one's own mods (nothing is read from it).
		ModFiles.extra_dir = shot.own_mods
		ModFiles._extra = {}
	if shot.get("playtest", false):
		# As if on a server for checking: the «Тестирование» page shows such a server's rows.
		main.link.join_url = "ws://shot"
		main.link.welcome = {"playtest": true}
	if shot.has("on_server"):
		await _as_on_server(shot)
	# Parts of the picture hidden (RenderToggles, «Что рисуется»).
	var hide: Array = shot.get("hide", []).duplicate()
	if magenta:
		hide.append("environment: background magenta")
	for part: String in hide:
		main.render_toggles.set_hidden(part, true)
	if not hide.is_empty():
		for i in 5:
			await process_frame


## A shot's `pack`, standing still till the frames begin: [animal, its wind].
var _pack := []


## The player's own animals of the yard: `flock` [kind, breed, east, south, {how}] each, the only animals there,
## standing where they were put, the yard's rules asleep (it would feed them and call them to bed). {how}:
## `food`, `water` the days of it left in it (all of it by default), `rough` a night in the open, `stroked`, `good` the
## days it was well kept (what it gives grows by them), `hungry` the days it starves, `sits` it broods on the nest
## there, `asleep`, `follows`, `wild` nobody's, `mark` one of YardMarks.KINDS over it whatever it wants, `flip` it looks
## the other way. `animal_card`: the number of the one whose card is open (AnimalCard).
func _place_flock(shot: Dictionary) -> void:
	const Yard := preload("res://src/shared/game/beasts/yard.gd")
	var life = main.session.wildlife
	var yard = main.session.yard
	for c in life.animals.duplicate():
		life._remove(c)
	life.density = 0.0
	yard.wildlife = life
	var put := []
	for b: Array in shot.flock:
		var how: Dictionary = b[4] if b.size() > 4 else {}
		var spec: Dictionary = AiRules.SPECIES[b[0]]
		var at: Vector3 = main.player.position + Vector3(b[2], 0.0, b[3]) * CELL
		# In a home (`home`) on its floor, not on its roof.
		at.y = main.player.position.y if shot.has("home") else life.ground(at.x, at.z)
		if how.get("sits", false):
			for e: Dictionary in main.session.placed.nests:
				var c: Vector3 = main.session.placed.center(e)
				if Vector2(c.x - at.x, c.z - at.z).length() < 1.0:
					at = Yard._on_nest(e)
		var one = life._add(b[0], at, maxi(0, spec.breeds.find(b[1])))
		one.think = 100000.0
		one.facing = -signf(b[2]) * (-1.0 if how.get("flip", false) else 1.0)
		one.state = "rest" if how.get("asleep", false) or how.get("sits", false) else "idle"
		one.still = one.state == "rest"
		if not how.get("wild", false):
			one.owner = main.session.actions.owner_id(main.session.players[0])
			one.stay = Vector3.INF if how.get("follows", false) else at
			one.food = float(how.get("food", Yard.full(spec)))
			one.drink = float(how.get("water", Yard.CARRIES))
			one.rough = how.get("rough", false)
			one.good = float(how.get("good", 0.6))
			one.hungry = float(how.get("hungry", 0.0))
			one.stroked_at = main.session.clock.now() if how.get("stroked", false) else -INF
			if how.get("sits", false):
				one.brood = Vector3i((at / CELL).floor())
				one.brooded = 0.8
			yard.tell(one)
		put.append([one, how])
	yard.wildlife = null
	for i in 10:
		await process_frame
	for p: Array in put:
		if p[1].has("mark"):
			main.props.yard_marks._shown[p[0].id] = [p[1].mark, INF]
	if shot.get("tidy", false):
		# `tidy`: an empty bag, no word over the picture.
		main.host.player.inventory.slots.fill(null)
		main.host.player.inventory.changed.emit()
		for i in 10:
			await process_frame
		main.hud.toasts.clear()
	if shot.has("animal_card"):
		var a = main.wildlife.by_id(put[int(shot.animal_card)][0].id)
		main.hud.show_animal(a, main.view.screen_of(a.pos + Vector3(0.0, 0.4, 0.0)))
		# Not closed by itself, however slowly the frames come.
		main.hud.animal._until = 1 << 60
	for i in 30:
		await process_frame


## The animals of a shot's `pack` begin to think, the game at `slow` of its pace.
func _let_pack_go(shot: Dictionary) -> void:
	for p: Array in _pack:
		p[0].think = 0.0
		# Its wind as the shot says (standing, it got its wind back).
		p[0].wind = p[1]
	_pack.clear()
	Engine.time_scale = float(shot.get("slow", 1.0))


## A shot's `stalk`: its beast begins to think and the stick is held as it says, by touch.
func _stalk_go(shot: Dictionary) -> void:
	_let_pack_go(shot)
	main.controls.touch = true
	main.hud.stick.value = Vector2(shot.stalk[3], shot.stalk[4])


## The storm blows over `count` of the clearing's trees (Places.felling_at) downwind
## (WorldActions.blow_down; old or not, for the look).
func _blow_down(count: int) -> void:
	for c: Vector3i in places.felling_at.slice(0, count):
		main.actions.blow_down(Vector2i(c.x, c.z), main.session.clock.wind_dir())


## A patch of bare ground and one of grass cut short east of the player, then `days` of a
## full wind blowing east over them (Storms: seeds, WorldActions.blow_seeds).
func _blow_seeds(days: float) -> void:
	var at := Vector3i((main.player.position / CELL).floor())
	for z in range(at.z - 8, at.z + 1):
		for x in range(at.x + 3, at.x + 15):
			var y: int = main.actions._ground_top(x, z)
			var c := Vector3i(x, y, z)
			if main.world.get_cell(x, y, z) != Mat.GRASS:
				continue
			if z < at.z - 4:
				main.world.set_cell(x, y, z, Mat.DIRT)
				main.world.set_natural(x, y, z, true)
				main.chunks.on_cell_changed(c)
			else:
				main.world.set_turf(c, "")
				main.chunks.regrow_cell(c)
	for i in 30:
		await process_frame
	if days <= 0.0:
		return
	var clock = main.session.clock
	clock.storm_wind = main.storms.FULL
	clock.wind_angle = 0.0
	var speed: float = clock.time_speed
	clock.time_speed = 20.0
	var steps := ceili(days * clock.DAY_LENGTH / 20.0 / main.storms.TICK)
	for i in steps:
		main.storms.step(main.storms.TICK, main.player.position)
	clock.time_speed = speed
	clock.storm_wind = 0.0
	for i in 60:
		await process_frame

## `hold_tip` "hud:<property>" or "build:<property>": a finger held on that button of the HUD or of the
## build bar till its hint shows (ButtonTips, queue 2м item 6), and kept there for the shot; last before
## the pictures, once the build bar is up.
func _hold_tip(shot: Dictionary) -> void:
	if not shot.has("hold_tip"):
		return
	var parts: PackedStringArray = String(shot.hold_tip).split(":")
	var owner = main.hud.build_bar if parts[0] == "build" else main.hud
	var b: Control = owner.get(parts[1])
	await process_frame
	var at: Vector2 = b.get_global_transform_with_canvas() * (b.size * 0.5)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.device = InputEvent.DEVICE_ID_EMULATION
	m.position = at
	m.global_position = at
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = at
	b.get_viewport().push_input(m)
	b.get_viewport().push_input(t)
	await create_timer(0.8).timeout


## `hold_thing` [item, east, south, {more}]: that thing set down so many cells off the player (Placed.put's `more`; a raft or a
## boat on the nearest water as wide as it, `items` [[item, count]…] in it), and a finger held on it till its card opens
## (ThingPress, ThingMenu); last too, for the card as it stands.
func _hold_thing(shot: Dictionary) -> void:
	if not shot.has("hold_thing"):
		return
	var o: Array = shot.hold_thing
	var more: Dictionary = o[3] if o.size() > 3 else {}
	var f := Vector3i((main.player.position / CELL).floor())
	var at := Vector3.INF
	var store = null
	if Items.get_item(o[0]).get("vessel", {}).get("speed", 0.0) > 0.0:
		var wide: float = Items.get_item(o[0]).vessel.hull[1] + 1.0
		var best := Vector2.INF
		for x in range(-14, 15):
			for z in range(-14, 15):
				var off := Vector2(x, z)
				if off.length() < best.length() and [Vector2.ZERO, Vector2(wide, 0), Vector2(-wide, 0), Vector2(0, wide), Vector2(0, -wide)].all(
						func(by: Vector2) -> bool: return main.world.water_col(f.x + roundi(x + by.x), f.z + roundi(z + by.y)) != 0):
					best = off
		var level: int = main.world.top_level(main.world.water_col(f.x + int(best.x), f.z + int(best.y))) + 1
		at = Vector3(f.x + best.x + 0.5, level, f.z + best.y + 0.5) * CELL
		store = main.session.actions.vessels.launch(o[0], at, PI * 0.5, 0).items
	else:
		var e: Dictionary = main.session.placed.put(o[0], f + Vector3i(o[1], 0, o[2]), more)
		at = main.session.placed.center(e)
		store = e.items
	for s: Array in more.get("items", []):
		store.add(s[0], s[1])
	for i in 10:
		await process_frame
	_finger(true, main.view.screen_of(at))
	await create_timer(1.0).timeout
	# Not closed by itself, however slowly the frames come.
	main.hud.thing._until = 1 << 60


## A card over the game (EntryCards) come in whole; last too, for the screen as it stands. `controls_card` true: the
## controls card (ControlsCard). `server_card` {title, motd, pvp, newcomer, circle, loss}: the card of a server (ServerCard) as at the
## first entry, `mine` whether the player is still safe, `rules` false and `fresh` true as at a later one with another
## message. `thanks_card` [[number, item, on a bridge, who, their name]…]: the thanks said while the player was away (ThanksCard).
func _entry_card(shot: Dictionary) -> void:
	if shot.get("controls_card", false):
		# Before: it opens as to a newcomer in the game, with no toast about it later.
		main.settings.values.controls_due = false
		main.hud.open_controls()
	elif shot.has("server_card"):
		var make := func() -> Control:
			var card: Control = load("res://src/client/ui/server/server_card.gd").new(main.hud)
			for field: String in shot.server_card:
				card.set(field, shot.server_card[field])
			return card
		main.hud.close_windows()
		main.hud.cards.ask("server_rules", main.hud.EntryCards.SERVER, make, Callable(), true)
	elif shot.has("thanks_card"):
		main.hud.close_windows()
		main.thanks.waiting = shot.thanks_card
		main.thanks.total = 23
		main.hud.ask_thanks()
	else:
		return
	for i in 600:
		await process_frame
		if main.hud.cards.card != null and main.hud.cards.card.modulate.a >= 1.0:
			return
	printerr("the card did not open: something stands over the game")


## The shot key `mate_map` (see _act): Боря's map round chunk [dx, dz] of the player's, `r` chunks wide, laid under the
## player's.
func _mate_map(m: Array) -> void:
	var WorldGenScript = load("res://src/shared/world/world_gen.gd")
	var MinimapScript = load("res://src/client/ui/map/minimap.gd")
	var MapShareScript = load("res://src/client/ui/map/map_share.gd")
	var g = WorldGenScript.new(main.world_seed, 48, main.world_options)
	var mine = main.hud.minimap
	var here := Vector2i(floori(main.player.position.x / CELL / 16.0), floori(main.player.position.z / CELL / 16.0))
	var mid := here + Vector2i(m[0], m[1])
	var r: int = m[2]
	g.generate_area(mid - Vector2i(r, r), mid + Vector2i(r + 1, r + 1))
	var theirs = MinimapScript.new()
	theirs.colors = mine.colors
	theirs.setup(g)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz <= r * r:
				theirs.paint_chunk(g.world, mid + Vector2i(dx, dz))
	var share = MapShareScript.new()
	share.minimap = theirs
	var added := 0
	for p: Vector2i in theirs.stamps:
		var img: Image = share.piece_image(p)
		if main.hud.map_share.take(2, p, img.get_data().compress(FileAccess.COMPRESSION_ZSTD)):
			added += 1
	print("mate_map: %d pieces added" % added)
	share.free()
	theirs.free()
	mine.flush()
	main.hud.map_share._tell_quiet(Time.get_ticks_msec() / 1000.0 + 10.0)
	for i in 4:
		await process_frame
