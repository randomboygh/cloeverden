extends "res://tools/shot/shot_touch.gd"
## The first steps of a shot: the sky and settings, the spot, the ground, the view, the settling.
## A part of tools/shot.gd (its chain of parts is told there).

const Blueprints := preload("res://src/shared/content/blueprints.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")
const CardParty := preload("res://src/shared/game/people/card_party.gd")
const DurakRules := preload("res://src/shared/game/people/durak_rules.gd")
const PokerRules := preload("res://src/shared/game/people/poker_rules.gd")

## The breathing cell of wet sand the `shellfish` key stood the player by (the clip act "dig" digs it).
var shell_cell := Vector3i.ZERO
## Shot key `litter`: the fallen leaves of the trees taken away stay on the ground.
var _litter := false


## The clock, the weather and the settings a shot sets.
func _set_sky(shot: Dictionary) -> void:
	main.session.clock.time_speed = 0.0
	main.session.clock.season = shot.season
	# The day, where it matters (the sea glows on some nights only, Sky.glowing_night).
	if shot.has("day"):
		main.session.clock.day = shot.day
	# A shot's time is the sun's: the same light whatever the season's day length.
	main.session.clock.season_clock = main.session.clock.season_days * shot.get("season_part", 0.5)
	main.session.clock.time_of_day = shot.clock if shot.has("clock") else main.session.clock.time_at_sun(shot.time)
	main.session.clock.raining = shot.get("rain", false)
	if shot.has("weather"):
		main.session.clock.set_weather(_weather_index(shot.weather))
	main.session.clock.wind_to = shot.get("wind", 0.0)
	main.session.clock.wind_angle = main.session.clock.wind_to
	# The weathers to come (`ahead`: [weather id, days] each, after `weather` lasting
	# `weather_left` days): the weather vane and the signs of nature tell them.
	if shot.has("ahead"):
		main.session.clock.weather_auto = true
		main.session.clock.weather_left = shot.get("weather_left", 0.2)
		main.session.clock.ahead = shot.ahead.map(func(a: Array) -> Array: return [_weather_index(a[0]), a[1]])
	# A wind of this strength at once (the weathers' `wind` scale), whatever the weather.
	main.session.clock.real_wind = shot.get("gust", -1.0)
	if shot.has("gust"):
		main.session.clock.storm_wind = shot.gust
	main.session.clock.leaf_fall = shot.get("leaf_fall", 0.0)
	# The air pinned at `air` degrees everywhere (the moths' warm night).
	main.session.clock.air_pin = float(shot.get("air", main.session.clock.FREE_AIR))
	main.sky.moon_override = shot.get("moon", -1.0)
	# `eclipse`: so much of the sun covered (0..1).
	main.session.clock.eclipse_pin = shot.get("eclipse", -1.0)
	# `phenomenon`: a rare phenomenon (its id, Phenomena) held at its height (the steppe in bloom).
	main.session.clock.calendar.pin = shot.get("phenomenon", "")
	main.session.clock.look_at_calendar()
	# `keep_moon`: the moon keeps its shadow beside a fire's real one, as before (Sky.keep_moon_shadow).
	if "keep_moon_shadow" in main.sky:
		main.sky.keep_moon_shadow = shot.get("keep_moon", false)
	if "sun_steps" in main.sky:
		main.sky.sun_steps = shot.get("sun_steps", main.sky.SUN_STEPS)
	RenderingServer.directional_soft_shadow_filter_set_quality(shot.get("shadow_filter",
		ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")))
	main.settings.values.sun_rays = shot.get("rays", true)
	main.settings.values.fog = shot.get("fog", true)
	main.session.clock.morning_fog_pin = shot.get("morning_fog", 0)
	# «Качество теней»: the shot's own step (`shadow_quality`), else as the keys before it ask (`shadows`,
	# `fire_shadows`, `shadows_all`; «среднее» when none does, as the shots were drawn before the five steps).
	main.settings.set_value("shadow_quality", shot.get("shadow_quality", main.settings.old_shadow_quality(
		shot.get("shadows", true), shot.get("fire_shadows", 2), shot.get("shadows_all", false))))
	# Fires burn steadily in shots, so shots with and without shadows compare.
	main.effects.flicker_clock = -INF
	main.settings.set_value("show_help", false)
	main.chunks.manual_level = -1


## The spot of a shot: the player taken there, the buildings and fires laid out there.
func _go_to_place(shot: Dictionary) -> void:
	if shot.has("lilies"):
		_thick_lilies(float(shot.lilies))
	if shot.get("shore", false):
		main.player.position = places.shore(main.world, main.player.position)
	if shot.get("slopes", false):
		main.player.position = places.hills(main.world, main.player.position)
	if shot.get("roads", false):
		main.player.position = places.roads_spot(main.world, main.player.position)
		main.chunks.build_around()
		places.lay_roads(main.world, main.player.position)
		if main.session != null and main.session.world != main.world:
			# The server's copy too: a blueprint drawn there sees them (roads-build).
			places.lay_roads(main.session.world, main.player.position)
	if shot.get("hut", false):
		main.player.position = places.hut(main.world, main.player.position)
	if shot.get("walls", false):
		main.player.position = places.walls(main.world, main.player.position)
	if shot.has("aging"):
		main.player.position = places.aging(main.world, main.player.position, shot.aging)
	if shot.get("cracks", false):
		places.crack_near(main.world, main.player.position)
	if shot.has("ruins"):
		places.age_near(float(shot.ruins))
	if shot.get("strata", false):
		main.player.position = places.strata(main.world, main.player.position)
	if shot.has("rope_cliff"):
		main.player.position = places.rope_cliff(main.world, main.player.position, shot.rope_cliff, int(shot.get("cliff_high", 4)))
	if shot.has("openings"):
		main.player.position = places.openings(main.world, main.player.position, shot.openings == "storage")
	if shot.has("cellar"):
		main.player.position = places.cellar(main.world, main.player.position, shot.cellar, shot.get("cellar_open", false))
		main.chunks.build_around()
	if shot.get("fences", false):
		main.player.position = places.fences(main.world, main.player.position)
	if shot.has("signs"):
		main.player.position = places.signs(main.world, main.player.position, shot.signs)
	if shot.has("lit_room"):
		main.player.position = places.lit_room(main.world, main.player.position, shot.lit_room == "open",
			shot.get("lamps", false), shot.get("door_first", false))
	if shot.get("hung_room", false):
		main.player.position = places.hung_room(main.world, main.player.position)
	if shot.has("hedges"):
		main.player.position = places.hedges(main.world, main.player.position, shot.hedges, shot.get("hedge_things", []), shot.get("hedge_stand", [14, 12]))
	if shot.has("vineyard"):
		main.player.position = places.vineyard(main.world, main.player.position, shot.vineyard)
	if shot.has("tub_trees"):
		main.player.position = places.tub_trees(main.world, main.player.position, shot.tub_trees[0], shot.tub_trees[1])
	if shot.has("flower_porch"):
		main.player.position = places.flower_porch(main.world, main.player.position, shot.flower_porch[0], shot.flower_porch[1])
	if shot.get("furniture", false):
		main.player.position = places.furniture(main.world, main.player.position)
	if shot.get("seats", false):
		main.player.position = places.seats(main.world, main.player.position)
	if shot.get("build_room", false):
		main.player.position = places.build_room(main.world, main.player.position)
	if shot.get("two_floors", false):
		main.player.position = places.two_floors(main.world, main.player.position, shot.get("upper", false),
			shot.get("sunk", false))
	if shot.get("plan", false):
		main.player.position = places.plan(main.world, main.player.position)
	if shot.has("ceiling"):
		main.settings.values.build_level = 0
		main.player.position = places.ceiling(main.world, main.player.position, shot.ceiling == "earth")
	if shot.has("uneven"):
		main.settings.values.build_level = 0 if shot.uneven else 1
		main.player.position = places.uneven(main.world, main.player.position, shot.uneven, shot.get("built", false))
	for st: Array in shot.get("stock", []):
		# Things put in the bag: [item, count] (the materials a blueprint's build takes).
		main.host.player.inventory.add(str(st[0]), int(st[1]))
	if shot.get("forms", false):
		main.player.position = places.forms(main.world, main.player.position, shot.get("only", 0))
	if shot.has("search_from"):
		# The searches below (`place`, `cave_kind`...) start from this cell instead of the spawn.
		main.player.position = Vector3(shot.search_from[0] + 0.5, main.world.size_y - 1, shot.search_from[1] + 0.5) * CELL
		main.chunks.build_around()
	if shot.get("underground", false):
		main.player.position = Places.cave(main.world, main.player.position)
	if shot.has("cave_kind"):
		# A hall of a kind of cave (Biomes.CAVES): the nearest region of it, then a spot
		# in it by a cell of its material.
		var near := Places.cave_region(main.gen, shot.cave_kind, main.player.position)
		main.player.position = Vector3(near.x + 0.5, main.world.size_y - 1, near.y + 0.5) * CELL
		main.chunks.build_around()
		main.player.position = Places.cave_by(main.world, main.player.position, shot.cave_mark)
	if shot.get("corners", false):
		main.player.position = places.corners(main.world, main.player.position)
	if shot.get("trees", false):
		main.player.position = places.lone_trees(main.world, main.player.position)
	if shot.get("forest", false):
		main.player.position = places.forest(main.world, main.player.position)
	if shot.has("place"):
		main.player.position = places.place(main.world, shot.place)
	if shot.get("woods", false):
		# In the thickest of the woods round the spot found (a biome's heart by `place`).
		main.player.position = places.forest(main.world, main.player.position)
		main.chunks.build_around()
	if shot.has("grove_of"):
		main.chunks.build_around()
		main.player.position = places.find_grove(main.world, main.player.position, shot.grove_of)
	if shot.has("steep"):
		main.player.position = places.steep(main.world, main.player.position)
	if shot.has("at"):
		var at := Vector2i(shot.at[0], shot.at[1])
		main.player.position = Vector3(at.x + 0.5, main.world.size_y - 1, at.y + 0.5) * CELL
		main.chunks.build_around()
		main.player.position.y = shot.get("y", main.world.surface_y(at.x, at.y)) * CELL
	if shot.has("by_fire"):
		for e: Dictionary in main.session.placed.things:
			if main.session.placed.is_fire(e):
				main.player.position = main.session.placed.center(e) + shot.by_fire
				for off: Vector3 in shot.get("more_fires", []):
					var spot: Vector3i = main.session.placed.spot_near(main.session.placed.center(e) + off)
					if spot.y >= 0:
						added_fires.append(main.session.placed.put(main.session.placed.CAMPFIRE, spot))
				if shot.get("fire_blocks", false):
					places.fire_blocks(main.world, e.cell)
					for put: Array in [["tools:chest", Vector3(2.6, 0.0, 2.2)], ["tools:workbench", Vector3(-3.2, 0.0, 1.0)]]:
						var spot: Vector3i = main.session.placed.spot_near(main.session.placed.center(e) + put[1])
						if spot.y >= 0:
							added_fires.append(main.session.placed.put(put[0], spot))
				if shot.get("fire_room", false):
					places.fire_room(main.world, e.cell)
				if shot.get("fire_out", false):
					places.out_fire = e
					main.session.placed.put_out(e)
				break


## The chunks round the new spot, and the water, trees and things laid out on the ground there.
func _lay_out_ground(shot: Dictionary, spawn: Vector3) -> void:
	# The shots look at far places too: the chunks around the new spot at once.
	main.chunks.build_around()
	if shot.has("water"):
		main.player.position = places.in_water(main.world, main.player.position, shot.water)
		if shot.has("nudge"):
			# The spot found moved `nudge` cells (x east, z south), the water's depth there as it is.
			main.player.position += Vector3(shot.nudge[0], 0.0, shot.nudge[1]) * CELL
	# Afloat in a vessel (Character.riding): launched where the player is; the body
	# rises onto the water in its first step.
	if shot.has("ride"):
		var hp = main.host.player
		# On the water's surface, not at the bottom where in_water found the spot, the
		# nearest spot round it (6 cells) where the vessel's whole hull lies on the water.
		# `ride_way` [x, z]: the way it lies at its launch (the way it is to be rowed: launched across it, a boat spent
		# the clip turning round on the spot).
		var turn := 0.6 if not shot.has("ride_way") else atan2(float(shot.ride_way[0]), float(shot.ride_way[1]))
		var body = main.player.body
		body.hull = load("res://src/shared/game/placed/vessels.gd").hull_of(shot.ride)
		body.heading = turn
		var from: Vector3 = main.player.position / CELL
		# (Out at sea, `at` a cell of it with no `water`, from the sea's top: its bed may be too deep to feel the surface from.)
		if not shot.has("water") and main.world.get_cell(floori(from.x), main.world.sea_level, floori(from.z)) == Mat.WATER:
			from.y = main.world.sea_level + 1
		var surface := INF
		for r in 13:
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if is_finite(surface) or maxi(absi(dx), absi(dz)) != r:
						continue
					var q := from + Vector3(dx, 0.0, dz) * 0.5
					surface = body._hull_surface(q)
					if is_finite(surface):
						main.player.position = q * CELL
		if is_finite(surface):
			main.player.position.y = surface * CELL
		hp.teleport(main.player.position)
		# The vessels of the shots before are gone: one lying here would show through this one.
		for id: int in main.session.actions.vessels.list.keys():
			main.session.actions.vessels.remove(id)
		var v: Dictionary = main.session.actions.vessels.launch(shot.ride, main.player.position, turn, 0)
		hp.riding = shot.ride
		hp.vessel = v.id
		hp.seat = 0
		main.character.riding = shot.ride
		main.character.vessel = v.id
		# What it carries: [[item, count]…] (a vessel's cargo, backlog 2к item 3).
		for c: Array in shot.get("cargo", []):
			v.items.add(c[0], c[1])
	if shot.has("find"):
		main.player.position = places.find(main.world, main.player.position, shot.find, shot.get("find_margin", 2))
	if shot.get("edge", false):
		# At the forest's edge (the cabin's spot, nothing built): open ground, the trees behind.
		main.player.position = (Vector3(places.forest_edge(main.world, main.player.position)) + Vector3(0.5, 0.0, 2.5)) * CELL
		main.chunks.build_around()
	if shot.get("gallery", false):
		# A room of paintings (places.gallery): the four canvases painted on its north wall, or the things named ([item,
		# text] each).
		main.player.position = places.gallery(main.world, main.player.position, shot.gallery if shot.gallery is Array else [])
	if shot.get("rug_room", false):
		# A room of woven rugs (places.rug_room): the four rugs on its floor.
		main.player.position = places.rug_room(main.world, main.player.position)
	if shot.get("insect_room", false):
		# A room of insects (places.insect_room): a case and frames on its north wall.
		main.player.position = places.insect_room(main.world, main.player.position)
	if shot.get("tank", {}).get("room", false):
		# A room of aquariums (places.tank_room): the three of them with fish by its north wall.
		main.player.position = places.tank_room(main.world, main.player.position)
	if shot.get("trophy_room", false):
		# A room of trophy fish (places.trophy_room): boards over and beside a fireplace on its north wall.
		main.player.position = places.trophy_room(main.world, main.player.position, shot.get("of_beasts", false))
	if shot.has("mirror_room"):
		# A room of mirrors (places.mirror_room): the player this many cells in front of the middle one.
		main.player.position = places.mirror_room(main.world, main.player.position, float(shot.mirror_room))
	if shot.has("blueprint"):
		# A ready blueprint built at once (places.blueprint): `blueprint` its id (Blueprints), `blueprint_opts`
		# {water, mound, stand, front}; the player `front` cells south of it.
		var bp := Blueprints.get_record(shot.blueprint)
		if not bp.is_empty():
			main.player.position = places.blueprint(main.world, main.player.position, bp, shot.get("blueprint_opts", {}))
	if shot.get("cabin", false) or shot.has("home"):
		# `home` [w, h]: a log home of that size with nothing inside, the player in it (places.cabin);
		# `cabin_front`: cells south of the door the player stands (negative inside, -3 the room's middle).
		var size := Vector2i(9, 7) if not shot.has("home") else Vector2i(shot.home[0], shot.home[1])
		main.player.position = places.cabin(main.world, main.player.position, 4, size) \
			- Vector3(0.0, 0.0, (4 - shot.get("cabin_front", 4)) * CELL)
		if shot.has("stump"):
			# A stump `stump` cells (x east, z south) off the player, where a tree was felled.
			places.stump(main.world, Vector2i((main.player.position / CELL).floor().x + shot.stump[0],
				(main.player.position / CELL).floor().z + shot.stump[1]))
		if shot.has("house_beds"):
			# `house_beds` [dx, dz]: a kitchen garden that many cells off the player (places.garden).
			places.garden(main.world, Vector3i((main.player.position / CELL).floor()) + Vector3i(shot.house_beds[0], 0, shot.house_beds[1]))
		if shot.get("cabin_fire", false):
			# A fireplace burning inside the cabin, by its east wall two cells in from the door's
			# row: the roof over it shows the bare spots of a warm house in snow and hoarfrost (roof-warm).
			var door := Vector3i((main.player.position / CELL).floor()) - Vector3i(0, 0, shot.get("cabin_front", 4))
			main.session.placed.put("tools:fireplace", door + Vector3i(4, 0, -2), {"turn": 0, "fuel": 2400.0})
		main.roof.build(main.world)
		main.chunks.build_around()
	if shot.get("peak_hut", false):
		# A hut and a stone tower over the snow line by the player (places.peak_hut): no snow lies
		# on what is built up there but the season's (peak-hut, peak-hut-winter).
		places.peak_hut(main.world, Vector3i((main.player.position / CELL).floor()))
		main.roof.build(main.world)
		main.chunks.build_around()
	if shot.has("patch"):
		main.player.position = places.find_patch(main.world, main.player.position, shot.patch)
		main.chunks.build_around()
	if shot.get("copper_moss", false):
		var mossy := places.stone_moss_near(main.world, Vector3i((main.player.position / CELL).floor()))
		if mossy != Vector3i.MIN:
			main.player.position = (Vector3(mossy + Vector3i(0, 1, 3)) + Vector3(0.5, 0.0, 0.5)) * CELL
			places.copper_patch(main.world, mossy)
	if shot.get("pick_moss", false):
		var mossy := places.stone_moss_near(main.world, Vector3i((main.player.position / CELL).floor()))
		if mossy != Vector3i.MIN:
			main.player.position = (Vector3(mossy + Vector3i(0, 1, 3)) + Vector3(0.5, 0.0, 0.5)) * CELL
			await places.pick_moss(main.world, mossy)
	if shot.get("pick_fiber", false):
		places.pick_fiber(main.world, Vector3i((main.player.position / CELL).floor()) + Vector3i(0, 0, -3))
	if shot.get("grove", false):
		# Away from the campfire by the spawn, which melts the snow around it.
		places.grove(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(0, 0, -44))
	if shot.get("orchard", false):
		# South of the spawn, within the chunks loaded there (the grove is north, the clearing east).
		places.orchard(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(0, 0, 48))
		# A long row is shot in parts: the player steps `pan` cells east along it.
		main.player.position.x += shot.get("pan", 0) * CELL
	if shot.get("sown_beds", false):
		# South of the spawn, as the orchard; a long row is shot in parts (`pan`).
		var only: Variant = shot.sown_beds
		places.sown_beds(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(0, 0, 48), only if only is Array else [])
		main.player.position.x += shot.get("pan", 0) * CELL
	if shot.has("giant_beds"):
		places.giant_beds(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(0, 0, 48), shot.giant_beds)
	if shot.has("weed_beds"):
		places.weed_beds(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(0, 0, 48), shot.weed_beds)
	if shot.has("stumps"):
		# North-west of the spawn, as the pictured trees.
		main.player.position = places.stumps(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10),
			shot.stumps, shot.has("fell_after"))
	if shot.has("pieces"):
		# North-west of the spawn, as the stumps.
		var at := Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10)
		main.player.position = places.pieces(main.world, at, shot.pieces, shot.piece_kind, shot.piece_turn)
		if shot.has("pieces_from"):
			# Three cells south of the nearest row's middle (places.pieces), that many eighths east, to walk north.
			main.player.position = Vector3(at.x - 0.5 + shot.pieces_from / 8.0, main.player.position.y / CELL,
				at.z - 8 + 3.5) * CELL
	# The trees laid out as their looks (to set them against the mockups) keep their looks' own heights; the trees
	# drawn already are drawn again when that changes.
	var own_heights: bool = shot.get("own_heights", false) \
		or not (shot.has("young_row") or shot.has("pictured") or shot.get("exact", false))
	if own_heights != TreeVolumes.own_heights:
		TreeVolumes.own_heights = own_heights
		main.chunks.refresh_trees()
		# At once: a paint a frame (every chunk's trees, then its 3D trees) outlasts the shot's wait, and a chunk
		# changed after it (places.pictured's clearing) would wait behind them for its new 3D trees.
		while not main.chunks.paint_queue.is_empty():
			main.chunks._paint(main.chunks._next_paint())
	if shot.has("young_row"):
		# North-west of the spawn, as the pictured trees.
		main.player.position = places.young_row(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10),
			Shots.YOUNG_GROUPS[shot.young_row], shot.get("variant", 0), shot.get("own_turn", 0),
			shot.get("sapling", -1))
	if shot.has("bush_row"):
		# North-west of the spawn, as the young trees.
		main.player.position = places.bush_row(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10),
			shot.bush_row, shot.get("variant", -1), shot.get("own_turn", -1), shot.get("picked", false))
		if shot.has("bush_step"):
			var foot: Vector3 = places.row_feet[Shots.BUSH_ROW.find("shrub")][1]
			main.player.position = foot + Vector3(0.0, 0.0, shot.bush_step)
		if shot.has("bush_west"):
			var foot: Vector3 = places.row_feet[Shots.BUSH_ROW.find("shrub")][1]
			main.player.position = foot - Vector3(shot.bush_west, 0.0, 0.0)
	if shot.has("pictured"):
		# North-west of the spawn, away from the others.
		main.player.position = places.pictured(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10),
			shot.pictured, shot.get("variant", -1), shot.get("own_turn_fine", shot.get("own_turn", -1)
				* (Places.TreeLooks.TURNS / 8) if shot.has("own_turn") else -1), shot.get("dry", -1),
			shot.get("felled", false), shot.get("only_size", -1))
		if shot.has("approach"):
			# Three cells off the thick trunk that way, walking up to it until it stops them.
			var a: float = shot.approach * PI / 4.0
			var foot: Vector3 = main.player.position - Vector3(0.0, 0.0, 5.0 * CELL)
			main.player.position = foot + Vector3(sin(a), 0.0, cos(a)) * 3.0 * CELL \
				- Vector3(0.0, 0.0, shot.get("behind", 0) / 8.0 * CELL)
			shot.walk_into = [-sin(a), -cos(a)]
			shot.facing = ["n", "nw", "w", "sw", "s", "se", "e", "ne"][posmod(shot.approach, 8)]
			if shot.has("pass_by"):
				# Walking past it instead, across the way to it, `pass_by` eighths of a cell off its axis
				# (the way it is held off it, or slid round it, see Body._round_trunk).
				var side := Vector3(cos(a), 0.0, -sin(a))
				main.player.position = foot + Vector3(sin(a), 0.0, cos(a)) * shot.pass_by / 8.0 * CELL - side * 4.0 * CELL
				shot.walk_into = [side.x, side.z]
				shot.facing = ["e", "ne", "n", "nw", "w", "sw", "s", "se"][posmod(shot.approach, 8)]
		if shot.get("on_top", false):
			# Dropped onto the thick one's top (a stump's) from a cell over it.
			main.player.position.z -= 5.0 * CELL
			main.player.position.y += 3.0 * CELL
			shot.walk_into = [0.0, 0.0]
	if shot.has("hung_trees"):
		# Trees with things hung on their trunks (places.hung_trees), north-west of the spawn, as the pictured trees.
		main.player.position = places.hung_trees(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 10),
			shot.hung_trees, int(shot.get("trees_apart", 8)))
	if shot.has("specimen"):
		# West of the spawn, away from the grove, the orchard and the clearing.
		places.specimen(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(-60, 0, 0), shot.specimen)
		if shot.get("picked", false):
			# Every fruit picked off the trees (WorldData.tree_fruits as hands leave it).
			for col: Vector2i in main.world.trees:
				main.world.tree_fruits[col] = 1000
	if shot.get("clearing", false):
		places.clearing(main.world, Vector3i((spawn / CELL).floor()) + Vector3i(40, 0, 0), shot.get("fell", false), shot.get("trees", []),
			shot.get("bank", false))
		main.player.position += shot.get("offset", Vector3.ZERO)
	if shot.has("pond"):
		# A fish pond dug by the player (backlog 2г item 18): places.pond.
		places.pond(main.world, Vector3i((main.player.position / CELL).floor()), shot.pond)
	if shot.has("rink"):
		# A flat sheet of water `rink` [west, north, east, south] cells round the player, a cell under its feet, on
		# stone (at the shot's standing level `y`), everything over it cleared: frozen in winter, room to skate in arcs (shot `skates-carve`).
		main.chunks.build_around()
		var at := Vector3i((main.player.position / CELL).floor())
		var h: int = int(shot.get("y", main.world.surface_y(at.x, at.z)))
		var r: Array = shot.rink
		for z in range(at.z - int(r[1]), at.z + int(r[3]) + 1):
			for x in range(at.x - int(r[0]), at.x + int(r[2]) + 1):
				for y in range(h - 6, mini(h + 16, main.world.size_y)):
					main.world.set_cell(x, y, z, Mat.STONE if y < h - 1 else (Mat.WATER if y == h - 1 else Mat.AIR))
				main.chunks.on_cell_changed(Vector3i(x, h - 1, z))
		main.player.position.y = h * CELL
	if shot.has("bank"):
		# `bank` [x0, z0, x1, z1, bend]: that box of cells off the player made level ground at the water's height, its south
		# edge winding up to `bend` cells out (a low snowy shore for a `rink`, not the cliff its edge cuts into the land).
		var at := Vector3i((main.player.position / CELL).floor())
		var h: int = int(shot.get("y", main.world.surface_y(at.x, at.z)))
		var r: Array = shot.bank
		for x in range(at.x + int(r[0]), at.x + int(r[2]) + 1):
			var bend := roundi((0.5 + 0.3 * sin(x * 0.42) + 0.2 * sin(x * 1.13 + 1.7)) * float(r[4] if r.size() > 4 else 0.0))
			for z in range(at.z + int(r[1]), at.z + int(r[3]) + bend + 1):
				for y in range(h - 6, mini(h + 24, main.world.size_y)):
					main.world.set_cell(x, y, z, Mat.DIRT if y < h - 1 else (Mat.GRASS if y == h - 1 else Mat.AIR))
				main.chunks.on_cell_changed(Vector3i(x, h - 1, z))
	if shot.has("water_trench"):
		# A trench and a pit dug from the water near, filled to its level (places.water_trench).
		main.player.position = places.water_trench(main.world, main.actions, Vector3i((main.player.position / CELL).floor()), shot.water_trench)
		main.chunks.build_around()
	if shot.has("ore_under"):
		# Veins laid under the grass for the plants over ore (Grass._over_ore): [ore, x0, z0, x1, z1] each, the cells
		# from the player, the ore 6 cells under each grass top of that square.
		main.chunks.build_around()
		var at := Vector3i((main.player.position / CELL).floor())
		for v: Array in shot.ore_under:
			var ore := Mat.index(v[0])
			for z in range(at.z + int(v[2]), at.z + int(v[4]) + 1):
				for x in range(at.x + int(v[1]), at.x + int(v[3]) + 1):
					var y: int = main.world.surface_y(x, z) - 1
					if main.world.get_cell(x, y, z) == Mat.GRASS:
						main.world.set_cell(x, y - 6, z, ore)
						main.actions.cell_changed.emit(Vector3i(x, y - 6, z))
	if shot.has("blocks"):
		# Stone columns on the ground: [cells east, cells south, cells high] of the player (taken away after).
		var at := Vector3i((main.player.position / CELL).floor())
		for b: Array in shot.blocks:
			var x: int = at.x + int(b[0])
			var z: int = at.z + int(b[1])
			var y0: int = main.world.surface_y(x, z)
			for y in range(y0, y0 + int(b[2])):
				places.wall_cells.append([Vector3i(x, y, z), main.world.get_cell(x, y, z), main.world.is_natural(x, y, z)])
				main.world.set_cell(x, y, z, Mat.STONE)
				main.world.set_natural(x, y, z, false)
				main.actions.cell_changed.emit(Vector3i(x, y, z))
	_litter = shot.get("litter", false)
	if shot.has("step"):
		# A step from the place found, in world units, onto the ground there (into a
		# puddle, onto the surf's sand).
		var step: Vector3 = shot.step
		main.player.position += Vector3(step.x, 0.0, step.z)
		main.player.position.y = main.world.surface_y(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL)) * CELL
	if shot.has("level"):
		if shot.has("clear_trees"):
			# Before the rest: a trunk counts as ground (surface_y).
			_clear_trees(shot.clear_trees)
		_level(shot.level)
	for h: Array in shot.get("houses", []):
		# `houses` [[blueprint, x, z, opts], ...]: ready blueprints (places.blueprint) built round the player, their middles
		# that many cells off them; the player stays where they stand. opts `parts` {part: item}: other materials for its
		# parts, as its `swap` offers them in the game (`{"roof": "materials:planks"}`).
		var bp := Blueprints.get_record(str(h[0]))
		var opts: Dictionary = h[3] if h.size() > 3 else {}
		if opts.has("parts"):
			bp = bp.merged({"parts": bp.get("parts", {}).merged(opts.parts, true)}, true)
		if not bp.is_empty():
			main.chunks.build_around()
			places.blueprint(main.world, main.player.position + Vector3(int(h[1]), 0.0, int(h[2])) * CELL, bp, opts)
			main.roof.build(main.world)
	if shot.has("pave"):
		# `pave` [[material, x0, z0, x1, z1], ...]: boxes of cells off the player laid with that material
		# into the ground (paving, boardwalk, a trodden path), as places.lay_roads lays them; under open water into its bed.
		main.chunks.build_around()
		var c := Vector3i((main.player.position / CELL).floor())
		for r: Array in shot.pave:
			for x in range(int(r[1]), int(r[3]) + 1):
				for z in range(int(r[2]), int(r[4]) + 1):
					places._lay(main.world, c.x + x, c.z + z, Mat.index(r[0]), true)
	if shot.has("garden"):
		_garden(shot.garden)
	if shot.get("no_lights", false):
		# No lantern burning by day (the cabin's by its door).
		for e: Dictionary in main.session.placed.lights.duplicate():
			if Vector3(e.cell).distance_to(main.player.position / CELL) < 16.0:
				main.session.placed._remove(e)
	if shot.get("puddle", false):
		main.player.position = _puddle_near(main.player.position)
	if shot.get("gather", false):
		_gather()
	if shot.has("clear_trees"):
		_clear_trees(shot.clear_trees)
		if shot.get("clear_leaves", false):
			_clear_leaves(shot.clear_leaves if shot.clear_leaves is Array else shot.clear_trees)
	if shot.has("plant"):
		# Trees grown where they stand on the ground found: [species, cells east, cells south]
		# of the player (natural ground, unlike a `clearing`).
		var at := Vector3i((main.player.position / CELL).floor())
		for t: Array in shot.plant:
			var x: int = (at.x + int(t[1])) | 1
			var z: int = (at.z + int(t[2])) | 1
			if main.world.trees.has(Vector2i(x, z)):
				# Planted by a shot before in this run: grown again from the ground, not on top
				# of its trunk (surface_y counts a trunk as ground).
				var kept: Array[Vector2i] = []
				for c: Vector2i in main.world.trees.keys():
					if c != Vector2i(x, z) and c.distance_squared_to(Vector2i(x, z)) <= 24 * 24:
						kept.append(c)
				_remove_tree(Vector2i(x, z), kept)
			var h: int = main.world.surface_y(x, z)
			var kind: int = Trees.index(t[0])
			for c: Vector3i in main.world.bushes.keys():
				if absi(c.x - x) <= 2 and absi(c.z - z) <= 2:
					main.world.remove_bush(c)
			Growth.place(main.world, x, h, z, kind, minf(float(t[3]) if t.size() > 3 else 1.0, Growth.fit(kind, main.world.size_y - h)))
			for dz in range(-8, 9, 8):
				for dx in range(-8, 9, 8):
					main.chunks.on_cell_changed(Vector3i(x + dx, h, z + dz))
	if shot.has("bushes"):
		# Bushes grown on the ground found: [species, cells east, cells south] of the player.
		var at := Vector3i((main.player.position / CELL).floor())
		for b: Array in shot.bushes:
			var x: int = at.x + int(b[1])
			var z: int = at.z + int(b[2])
			Growth.place_bush(main.world, x, main.world.surface_y(x, z), z, Bushes.index(b[0]))
			# As a bush planted by hand (ActionsBuild): a changed cell in its place would take it away again.
			main.session.actions.looks_changed.emit(WorldData.chunk_key(x, z))
	if shot.has("cups"):
		# Cups full of sap hung on the trunks of the trees that give it (the hevea) nearest those cells off the player,
		# to the south of the trunk, a cell over its foot: [[x, z], ...].
		for c: Array in shot.cups:
			_hang_cup(Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL)) + Vector2i(int(c[0]), int(c[1])))
	if shot.has("felled"):
		# Stumps of felled trees (`felled` [[x, z], ...]) cells off the player, of `stump_of` (an oak), the plants round them grown
		# again (honey fungus comes up by thick stumps in autumn).
		var at := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		var w = main.world
		var species := maxi(0, Trees.index(str(shot.get("stump_of", "plants:oak"))))
		for s: Array in shot.felled:
			var col := at + Vector2i(int(s[0]), int(s[1]))
			var h: int = w.surface_y(col.x, col.y)
			w.add_tree(col.x, col.y, species)
			w.set_cell(col.x, h, col.y, Mat.LOG)
			main.chunks.on_cell_changed(Vector3i(col.x, h, col.y))
		main.chunks.build_around()
	if shot.has("clear_path"):
		_clear_path(shot)
	if shot.has("mow"):
		_mow(shot.mow)
	if shot.get("remesh", false):
		# Every chunk round the view built again from what the world holds now (a crown of a tree the cabin
		# took away stayed drawn over the yard).
		var k := WorldData.chunk_key(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				main.chunks.remesh_chunk(k + Vector2i(dx, dz))
	if shot.has("trodden"):
		_tread_path(shot.trodden)


## A cup full of sap on the south side of the trunk nearest cell `aim` that gives sap (Placed.sap_beside).
func _hang_cup(aim: Vector2i) -> void:
	var placed = main.session.placed
	var best := Vector3i(0, -1, 0)
	var best_d := 1 << 30
	for col: Vector2i in main.world.trees:
		var d := (col - aim).length_squared()
		var logs: int = main.world.log_col(col.x, col.y)
		if d >= best_d or d > 36 or logs == 0:
			continue
		var foot := WorldData.level_of(logs & -logs)
		for up in range(1, 4):
			for out in range(1, 4):
				var c := Vector3i(col.x, foot + up, col.y + out)
				if d < best_d and main.world.get_cell(c.x, c.y, c.z) == Mat.AIR and placed.sap_beside(c, 0) != "":
					best_d = d
					best = c
	if best.y >= 0:
		placed.put("tools:latex_cup", best, {"turn": 0, "sap": 2.0})
	else:
		Journal.warn("shot", "no trunk with sap for a cup near " + str(aim))


## The camera, the view, the walls and what the player faces.
func _set_view(shot_name: String, shot: Dictionary) -> void:
	main.controls.set_touch(shot.get("touch", false))
	# `news_all`: every novelty mark shown whatever its date or being seen (NewsMarks).
	# `news_table`: {id: [kind, date]} in place of its table (the kinds side by side).
	var news = load("res://src/client/ui/kit/news_marks.gd")
	news.all_shown = shot.get("news_all", false)
	news.marks = shot.get("news_table", news.MARKS)
	# The newcomer's lines (NextStep, BookHint) only in a shot that asks for one (`first_day`, `book_hint`: shot_screens.gd),
	# not saved.
	main.settings.values.first_steps = shot.has("first_day")
	# The windows of the settings with every option in its place, `main_options` with the main ones and the strip under
	# which the rest are folded (MainOptions; `open_part`: open).
	main.settings.values.all_settings = not shot.get("main_options", false)
	main.settings.use_marks()
	main.settings.values.camera_turn = shot.get("turn", 0)
	main.settings.values.camera_tilt = shot.get("tilt", 0)
	main.view.look_at_player()
	# Not left alone from the shots before: a run of shots at one place would have the
	# view drifting round (CameraRig.drift_rate) from the second minute on.
	main.view.wake()
	# `fp`: the first-person view, [yaw, pitch] in degrees (yaw to the left of north).
	main.settings.first_person = shot.has("fp")
	# `perspective`: the perspective view, an index of CameraRig.ORBIT_FOVS (1..3).
	main.settings.perspective = int(shot.get("perspective", 0))
	main.view.set_view_mode(shot.has("fp"), main.view.ORBIT_FOVS[main.settings.perspective])
	if shot.has("fp"):
		main.view.look_yaw = deg_to_rad(shot.fp[0])
		main.view.look_pitch = deg_to_rad(shot.fp[1])
		main.view.look_by(Vector2.ZERO)
	if shot.has("spin"):
		# Caught in a smooth turn (a turn button held), `spin` degrees round, held still.
		main.view.hold_turn(1)
		main.view._spin_start()
		main.view._hold = 0
		main.view.turn = deg_to_rad(shot.spin)
		# The culling boxes fitted again from this turn, the way the clip spins: fitted from
		# the turn before, they cut the chunks at the view's far corners in the first frames.
		main.view._hold = 1 if shot.get("spin_step", 1.0) >= 0.0 else -1
		main.view._spin_boxes()
		main.view._hold = 0
	if shot.get("work", false):
		_work()
	main.hud.perf.visible = shot.get("stats", false)
	# The animals' minds over them (F4, AiDebug).
	main.settings.set_ai_debug(shot.get("ai", false))
	# `help`: the key hints in the corner, as a player sees them (Keys.help).
	main.settings.set_value("show_help", shot.get("help", false))
	if shot.get("help", false):
		preload("res://src/client/input/keys.gd").reset()
	main.hud.show_keys(shot_name == "ui" or shot.get("help", false))
	if shot.get("lab", false):
		places.lab(main.world, Vector3i((main.player.position / CELL).floor()))
		main.roof.build(main.world)
	if shot.get("wall", false) and not shot.wall is String:
		places.wall(main.world, Vector3i((main.player.position / CELL).floor()))
		main.roof.build(main.world)
	if shot.get("trench", false):
		main.player.position = places.trench(main.world, Vector3i((main.player.position / CELL).floor()))
	if shot.get("room", false):
		places.room(main.world, Vector3i((main.player.position / CELL).floor()))
	if shot.has("walk_into"):
		# The player walks into what stands that way (x east, y south) until it stops them.
		var body = main.player.body
		body.move_input = Vector2(shot.walk_into[0], shot.walk_into[1])
		for i in 90:
			var was: Vector3 = main.player.position
			main.player.position = body.step(main.player.position, 1.0 / 60.0, false)
			# Walking up to a trunk, the step it stops or turns them aside at (it slides them round).
			var went: Vector3 = (main.player.position - was) / CELL
			if shot.has("approach") and not shot.has("pass_by") and i > 5 \
					and Vector2(went.x, went.z).dot(body.move_input) < 0.8 * body.SPEED / 60.0:
				break
		body.move_input = Vector2.ZERO
		main.player.facing = shot.get("facing", "s")
	if shot.get("collide", false):
		_draw_collision()
	if shot.get("crown_cells", false):
		_draw_crown_cells()
	if shot.get("face_water", false):
		# Thirsty and turned to the water beside: the action button says «Попить».
		main.host.player.vitals.water = 20.0
		for way: String in ["s", "sw", "w", "nw", "n", "ne", "e", "se"]:
			main.player.facing = way
			var ahead: Vector3 = main.actions.water_ahead(main.player.position,
				Vector2(main.character.facing_step()).normalized(), main.actions.DRINK_REACH)
			if ahead.is_finite():
				break
	if shot.has("face"):
		main.player.facing = shot.face
	if shot.has("wisps"):
		# Will-o'-the-wisps hung by the player (east, north-west...) as Wisps would hang them
		# over a swamp's pool, for a look at them.
		for o: Array in shot.wisps:
			main.effects.wisps._add(main.player.position + Vector3(o[0], o[1], o[2]))
			main.effects.wisps.wisps[-1].fade = 1.0
	if shot.has("cut"):
		main.chunks.manual_level = main.player.level() + int(shot.cut)
		main.chunks.update_cut(0.0)


## The weather settled, then the animals, fires and things put round the player.
func _settle(shot: Dictionary) -> void:
	# Let snow, wetness, tints and particles settle.
	for i in 90:
		await process_frame
		main.session.clock.snow = shot.get("snow", 1.0) if main.session.clock.season == 3 else 0.0
		main.session.clock.settle_weather()
		if shot.has("clouds"):
			main.session.clock.clouds = shot.clouds
		if shot.has("cloud_pos"):
			main.sky.cloud_pos = Vector2(shot.cloud_pos[0], shot.cloud_pos[1])
		main.session.clock.wet = 1.0 if main.session.clock.raining and main.session.clock.season != 3 else shot.get("after_rain", 0.0)
		main.sky.after_rain = shot.get("after_rain", 0.0)
		# The rainbow comes in slowly (AirEffects.RAINBOW_EASE): shown at once.
		if shot.has("rainbow") and main.effects.air != null:
			main.effects.air.rainbow = shot.rainbow
		# The northern lights held on as strong as asked, whatever the night's roll.
		if shot.has("aurora") and main.effects.air != null:
			main.effects.air.held["aurora"] = shot.aurora
		main.session.clock.puddles = shot.get("puddles", 0.0)
		main.session.clock.hail_lies = shot.get("hail_lies", 0.0)
		main.effects.hold_ash(shot.get("ash", false))
		# Ice on the puddles after a frosty night (Sky.puddle_ice), pinned.
		main.sky.ice_pin = shot.get("ice", -1.0)
		# The morning's hoarfrost (Sky.hoarfrost), pinned.
		main.sky.hoar_pin = shot.get("hoar", -1.0)
		# Its dew (Sky.dew), pinned.
		main.sky.dew_pin = shot.get("dew", -1.0)
		# The diamond dust of a hard frost (Sky.diamond_dust), pinned.
		main.sky.dust_pin = shot.get("dust", -1.0)
		# The puffballs that come up after rain (Clock.shrooms), on a soaked ground so they stay.
		main.session.clock.shrooms = shot.get("shrooms", 0.0)
		main.session.clock.soak = main.session.clock.SOAK_DAYS if main.session.clock.shrooms > 0.0 else 0.0
		main.sky.foliage = main.sky.FOLIAGE[main.session.clock.season]
		main.sky.grass = main.sky.GRASS[main.session.clock.season]
		main.sky.grass_wither = main.sky.wither_target(main.session.clock)
		main.sky.berry_amount = main.sky.BERRY_AMOUNT[main.session.clock.season]
		main.sky.blossom_amount = main.sky.blossom_target(main.session.clock.season, main.session.clock.season_part())
		main.sky.fruit_ripe = main.sky.fruit_target(main.session.clock.season, main.session.clock.season_part())
		main.sky.flower_season = main.sky.flower_target(main.session.clock.season, main.session.clock.season_part())
		main.sky.leaf_amount = lerpf(main.sky.LEAF_AMOUNT[main.session.clock.season], main.sky.LEAF_AMOUNT[3], main.session.clock.leaf_fall)
		# The sea gets rough with the wind slowly (Sky.update_surf), the waves on the water too: at once here.
		main.sky.sea_rough = clampf(main.session.clock.storm_wind / main.sky.SEA_STORM_WIND, 0.0, 1.0)
		main.sky.wave_rough = -1.0
	if shot.get("windfall", false):
		# A long storm: the wind breaks branches off the trees around.
		main.session.clock.time_speed = 20.0
		for i in 2000:
			main.storms.step(main.storms.TICK, main.player.position)
		main.session.clock.time_speed = 0.0
	if shot.has("animal") and not main.session.wildlife.animals.is_empty():
		# Stands still where it is put until the shot is taken.
		var c = main.session.wildlife.animals[0]
		c.pos = main.player.position + shot.animal
		c.pos.y = main.session.wildlife.ground(c.pos.x, c.pos.z)
		c.target = c.pos
		c.think = 100.0
	if shot.get("birds", false):
		_place_birds()
	if shot.has("zoo"):
		_place_zoo(shot.zoo == "water")
	if shot.has("depths"):
		await _place_depths(shot.depths)
	if shot.get("ice_holes", false):
		added_fires.append_array(_place_ice_holes())
	if shot.get("by_hole", false):
		_by_open_hole()
	if shot.has("holes"):
		# Holes cut in the ice that many cells off the player ([x, z] each), open (world.ice_holes, as Ice.cut leaves them),
		# the player stood on the ice (`at` puts them on the water's bottom when the water was not frozen yet).
		var feet := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
		main.player.position.y = main.world.surface_y(feet.x, feet.y) * CELL
		for h: Array in shot.holes:
			main.world.ice_holes[feet + Vector2i(int(h[0]), int(h[1]))] = main.session.clock.now()
		main.session.ice.changed.emit()
	if shot.has("on_ice"):
		_on_ice(shot.on_ice)
	if shot.has("thin_ice"):
		_to_thin_ice(shot.thin_ice == "broken", int(shot.get("ice_deep", 0)))
		if shot.get("ice_from") is Array:
			# The player set off the thin ice found by `ice_from` [x, z] cells, on the same level (to walk onto it).
			main.player.position += Vector3(float(shot.ice_from[0]), 0.0, float(shot.ice_from[1])) * CELL
		elif shot.has("ice_from"):
			# `ice_from` N: the player set N cells off on thick ice (frozen, not thin) the first of 16 ways found, and
			# the walk (`walk_way`) turned back toward the thin ice.
			var at: Vector3 = main.player.position
			for k in 16:
				var way := Vector2.from_angle(TAU * k / 16.0)
				var c := Vector2i(floori(at.x / CELL + way.x * float(shot.ice_from)), floori(at.z / CELL + way.y * float(shot.ice_from)))
				if main.world.frozen_at(c.x, c.y) and not main.world.thin_ice(c.x, c.y) and main.world.water_col(c.x, c.y) != 0:
					main.player.position = Vector3(c.x + 0.5, at.y / CELL, c.y + 0.5) * CELL
					shot["walk_way"] = [-way.x, -way.y]
					break
	if shot.has("shadow_zoo"):
		await _place_shadow_zoo(shot.shadow_zoo)
	if shot.get("trap", false):
		_place_trap()
	if shot.has("put_fire"):
		var spot: Vector3i = main.session.placed.spot_near(main.player.position + Vector3(shot.put_fire[0], 0.0, shot.put_fire[1]) * main.CELL)
		if spot.y >= 0:
			added_fires.append(main.session.placed.put(main.session.placed.CAMPFIRE, spot))
	# Things hung on a wall at the cells named ([item, x, z], on the player's level), and a
	# wreath hung on every door within 12 cells (Placed.hang_wreath's record).
	for hang: Array in shot.get("hang", []):
		var at := Vector3i(hang[1], floori(main.player.position.y / main.CELL), hang[2])
		main.session.placed.put(hang[0], at, {"turn": main.session.placed.wall_turn(hang[0], at, 0)})
	# [item, x, z] cells off the player's (a cabin's wall: places.cabin puts the player 4 cells south of its door);
	# a fourth field: its text (a note's: [by, author, words], Notes.make; a board's for notes: a list of them).
	for hang: Array in shot.get("hang_near", []):
		var feet := Vector3i((main.player.position / main.CELL).floor())
		var at := feet + Vector3i(hang[1], 0, hang[2])
		var said := ""
		if hang.size() > 3:
			said = Notes.make(hang[0], _number(hang[3][0]), hang[3][1], hang[3][2]) if Notes.is_note(hang[0]) else str(hang[3])
		main.session.placed.put(hang[0], at, {"turn": main.session.placed.wall_turn(hang[0], at, 0), "text": said,
			"notes": hang[3].map(_note_text) if hang.size() > 3 and Placed.note_room(hang[0]) > 0 else []})
	# A note hung on the south side of the nearest tree trunk at the player's level ([by, author, words], a fourth
	# number: that many cells higher).
	if shot.has("note_on_tree"):
		var feet := Vector3i((main.player.position / main.CELL).floor())
		var best := Vector3i.ZERO
		var found := false
		for r in range(1, 30):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if found or maxi(absi(dx), absi(dz)) != r:
						continue
					var x := feet.x + dx
					var z := feet.z + dz
					for y in range(feet.y - 2, feet.y + 3):
						if not found and main.world.get_cell(x, y, z) == Mat.LOG and main.world.get_cell(x, y, z + 1) == Mat.AIR \
								and main.world.is_solid(x, y - 1, z + 1):
							best = Vector3i(x, y, z + 1)
							found = true
		if found:
			var n: Array = shot.note_on_tree
			best.y += int(n[3]) if n.size() > 3 else 0
			main.session.placed.put("tools:note", best, {"turn": main.session.placed.wall_turn("tools:note", best, 0),
				"text": Notes.make("tools:note", _number(n[0]), n[1], n[2])})
			# The player three cells south of it, so the trunk's foot is seen under the crown.
			main.player.position = (Vector3(best) + Vector3(0.5, 0.0, 3.5)) * main.CELL
			main.player.position.y = main.world.surface_y(best.x, best.z + 3) * main.CELL
			print("note on a trunk at %s" % best)
		else:
			print("no trunk for a note near %s" % feet)
	if shot.has("wreath"):
		for e: Dictionary in main.session.placed.things.duplicate():
			if Placed.is_door(e) and Vector3(e.cell).distance_to(main.player.position / main.CELL) < 12.0:
				e.wreath = shot.wreath
				main.session.placed._renew(e)
	# A fenced yard round the player on level ground: [west, north, east, south, the wicket's column] cells off them.
	if shot.has("yard"):
		places.yard(main.world, main.player.position, shot.yard, int(shot.yard[4]))
	# Things set down round the player: [item, offset in cells].
	for put: Array in shot.get("put", []):
		var more: Dictionary = put[2] if put.size() > 2 and put[2] is Dictionary else {}
		var spot: Vector3i = main.session.placed.spot_near(main.player.position + Vector3(put[1][0], 0.0, put[1][1]) * main.CELL)
		if shot.has("home"):
			# Inside a home (under its roof): on the floor the player stands on, not on the roof over it.
			var at: Vector3 = main.player.position / main.CELL + Vector3(put[1][0], 0.0, put[1][1])
			spot = Vector3i(floori(at.x), floori(main.player.position.y / main.CELL + 0.01), floori(at.z))
		# {near}: the nearest free spot within that many cells when the one named is taken (a tree's leaves, a slope).
		for r in range(1, int(more.get("near", 0)) + 1):
			for k in 8 * r:
				if spot.y >= 0:
					break
				var a := TAU * k / (8 * r)
				spot = main.session.placed.spot_near(main.player.position + Vector3(put[1][0] + roundi(cos(a) * r), 0.0,
					put[1][1] + roundi(sin(a) * r)) * main.CELL)
		if more.get("moths", false):
			# {moths}: a fire on the nearest spot whose fire draws moths (EffectsFires.moths_like: one fire in three).
			var off := Vector2(put[1][0], put[1][1])
			for r in range(0, 15):
				for k in maxi(1, 8 * r):
					var a := TAU * k / maxf(1.0, 8.0 * r)
					var s: Vector3i = main.session.placed.spot_near(main.player.position + Vector3(off.x + roundi(cos(a) * r), 0.0,
						off.y + roundi(sin(a) * r)) * main.CELL)
					if s.y >= 0 and EffectsFires.moths_like(Vector3(s) * main.CELL + Vector3(0.5, 0.15, 0.5)):
						spot = s
						break
				if EffectsFires.moths_like(Vector3(spot) * main.CELL + Vector3(0.5, 0.15, 0.5)):
					break
		if spot.y >= 0 and Placed.is_light_item(put[0]):
			# A light (a lantern, an empty one) stands on a cell of its own, as one set down from the bag.
			main.session.placed.put_light(put[0], spot)
		elif spot.y >= 0:
			# [item, offset, {top, top_lit}]: a table set down with things on its top (Placed.tap_top);
			# {fuel}: a fire set down with that many seconds to burn (a furnace lit); {stuck}: what sticks in a target;
			# {notes}: [[by, author, words]] on a board for notes, [] an empty place (Placed.pin_note);
			# {text}: a sign's words, a canvas's picture, a thing's dye (Placed.sign_text); {books}: [[cover's dye, title]]
			# on a bookcase (Placed.shelve), [cover, title, [[by, author, text]]] a book of those parts, {guest} which are
			# guest books (a bit each, Placed.guest_book); {text: "made"}: a canvas or a rug with the picture it is made with (Picture.made).
			var e: Dictionary = main.session.placed.put(put[0], spot, {"top": more.get("top", []), "top_lit": int(more.get("top_lit", 0)),
				"fuel": float(more.get("fuel", -1.0)), "stuck": more.get("stuck", []), "turn": int(more.get("turn", 0)),
				"text": places.Picture.made(Placed.taken_down_as(put[0])) if str(more.get("text", "")) == "made" else str(more.get("text", "")), "books": (more.get("books", []) as Array).map(func(b: Array) -> String:
					return Books.make("tools:book", b[0], _number(0), "Randomboy", b[1], "", "") if b.size() < 3 else Books.make_parts("tools:book",
						b[0], _number(b[2][0][0]), b[2][0][1], b[1], (b[2] as Array).map(func(q: Array) -> Dictionary: return {"by": _number(q[0]), "author": q[1], "text": q[2]}), "")),
				"notes": more.get("notes", []).map(_note_text),
				# {parties}: the board games on it, one a place (_party).
				"parties": more.get("parties", []).map(_party),
				"guest": int(more.get("guest", 0)), "mark": str(more.get("mark", "")),
				# {mine}: set down by the player.
				"by": main.land.me() if more.get("mine", false) else 0})
			# {wound}: the places of its top whose music boxes play (Placed.set_tune), never to the end while the shot is made.
			for slot: int in more.get("wound", []):
				main.session.placed.set_tune(e, slot, {"at": Time.get_ticks_msec() / 1000.0 + 600.0, "run": BoardParty.RUN})
				e = main.session.placed.by_key(e.key)
			# {water}: what a rain catcher holds, a share of its most.
			if more.has("water") and Placed.is_catcher(e):
				e.water = float(more.water) * Items.get_item(put[0]).get("rain_water", 0.0)
				main.session.placed.water_changed.emit(e)
			# {store: [[item, count]…]}: what a store holds (grain in a feeder, eggs in a nest).
			for held: Array in more.get("store", []):
				e.items.add(held[0], held[1])
			added_fires.append(e)
			# [item, offset, melt]: a thing of snow shown that far melted (Placed.melt_stage).
			if put.size() > 2 and not put[2] is Dictionary and e.has("melt"):
				e.melt = float(put[2])
				main.session.placed.melt_changed.emit(e)
			# {snared: kind}: a bird snare with that bird caught in it (ActionsTame._snare_body).
			if more.has("snared") and not e.is_empty():
				main.session.actions._snare_body(e, more.snared, 0)
			# {bees: combs}: a beehive settled, with that many combs in it (Hives).
			if more.has("bees") and not e.is_empty() and e.items != null:
				var rec := Items.get_item(e.item)
				e.items.add(rec.hive.bees, 1)
				if int(more.bees) > 0:
					e.items.add(rec.hive.comb, int(more.bees))
	# Things set down on the bottom of shallow water (fish traps): [item, turn] each, at the water cells a
	# cell deep (air over them, the bottom under them) nearest the player, 3 cells apart at least.
	if shot.has("put_wet"):
		var feet: Vector3 = main.player.position / main.CELL
		var wet := []
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var x := floori(feet.x) + dx
				var z := floori(feet.z) + dz
				for y in range(main.world.sea_level - 3, main.world.sea_level + 3):
					var ok := true
					for o: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1)]:
						var c := Vector3i(x, y, z) + o
						ok = ok and main.world.get_cell(c.x, c.y, c.z) == Mat.WATER and main.world.get_cell(c.x, c.y + 1, c.z) == Mat.AIR \
							and main.world.is_solid(c.x, c.y - 1, c.z)
					if ok:
						wet.append(Vector3i(x, y, z))
		wet.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return Vector2(a.x - feet.x, a.z - feet.z).length() < Vector2(b.x - feet.x, b.z - feet.z).length())
		var taken: Array[Vector3i] = []
		for put: Array in shot.put_wet:
			for c: Vector3i in wet:
				if taken.all(func(t: Vector3i) -> bool: return Vector2(t.x - c.x, t.z - c.z).length() >= 4.0):
					taken.append(c)
					main.session.placed.put(put[0], c, {"turn": int(put[1])})
					break
	# Things lying on the ground off where the player stands (`lay`: [item, [east, south] cells, how many of it]…), as
	# dropped.
	for l: Array in shot.get("lay", []):
		var at: Vector3 = main.player.position + Vector3(l[1][0], 0.0, l[1][1]) * main.CELL
		var cell := Vector3i((at / main.CELL).floor())
		at.y = main.world.surface_y(cell.x, cell.z) * main.CELL
		main.world.heap_drop(l[0], at, int(l[2]) if l.size() > 2 else 1, 0.0)
		main.session.actions.drops_changed.emit(WorldData.chunk_key(cell.x, cell.z))
	# Shellfish in the wet sand (Shellfish): `shellfish` days ahead looked over for the one with the most
	# cells breathing within 24 cells of the player, the clock set to it and the player moved 3 cells north of
	# the one nearest; `shellfish_dig` digs that one as the player would (its shellfish left in the pit).
	if shot.has("shellfish"):
		var feet := Vector3i((main.player.position / main.CELL).floor())
		var best := [0, main.session.clock.day, []]
		for d in range(main.session.clock.day, main.session.clock.day + int(shot.shellfish)):
			var found: Array[Vector3i] = []
			for dz in range(-24, 25):
				for dx in range(-24, 25):
					var y: int = main.world.surface_y(feet.x + dx, feet.z + dz) - 1
					if y > 0 and Shellfish.at(main.world, feet.x + dx, y, feet.z + dz, d) != "":
						found.append(Vector3i(feet.x + dx, y, feet.z + dz))
			if found.size() > best[0]:
				best = [found.size(), d, found]
		main.session.clock.day = best[1]
		main.clock.day = best[1]
		print("shellfish: day %d, %d cells breathing" % [best[1], best[0]])
		if best[0] > 0:
			var cells: Array = best[2]
			cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
				return Vector2(a.x - feet.x, a.z - feet.z).length() < Vector2(b.x - feet.x, b.z - feet.z).length())
			var c: Vector3i = cells[0]
			shell_cell = c
			# Off it on the dry side, north first (the camera's way).
			var stand := Vector2i(c.x, c.z - 3)
			# `shellfish_by` N: N cells off it instead (1: right by it, to dig it with the hands' reach).
			var offs: Array[Vector2i] = [Vector2i(0, -3), Vector2i(-3, -1), Vector2i(3, -1), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(0, 3)]
			if shot.has("shellfish_by"):
				var n := int(shot.shellfish_by)
				offs = [Vector2i(0, -n), Vector2i(-n, 0), Vector2i(n, 0), Vector2i(0, n)]
			for o: Vector2i in offs:
				var y: int = main.world.surface_y(c.x + o.x, c.z + o.y)
				if y > 0 and main.world.get_cell(c.x + o.x, y - 1, c.z + o.y) != Mat.WATER:
					stand = Vector2i(c.x + o.x, c.z + o.y)
					break
			print("shellfish: at ", c, " player at ", stand)
			main.player.position = Vector3(stand.x + 0.5, main.world.surface_y(stand.x, stand.y), stand.y + 0.5) * main.CELL
			main.host.player.position = main.player.position
			main.chunks.build_around()
			if shot.get("shellfish_dig", false):
				var dug: Array[Vector3i] = [c]
				main.session.actions.dig(main.host.player, dug, 0.5, "")
	# Lights floating on open water (floating lanterns): [item, [x, z] cells from the player]; each on the top
	# water cell of that column (Placed.stands_light), the nearest such column within 14 cells when it is ground.
	for put: Array in shot.get("put_float", []):
		var feet: Vector3 = main.player.position / main.CELL
		var spot := Vector3i(0, -1, 0)
		for r in range(0, 4):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if spot.y >= 0 or maxi(absi(dx), absi(dz)) != r:
						continue
					var x := floori(feet.x + put[1][0]) + dx
					var z := floori(feet.z + put[1][1]) + dz
					for y in range(floori(feet.y) + 2, floori(feet.y) - 14, -1):
						var c := Vector3i(x, y, z)
						if main.session.placed.stands_light(c, true) and main.session.placed.light_at(c).is_empty():
							spot = c
							break
		if spot.y >= 0:
			main.session.placed.put_light(put[0], spot)
	# Lights hung (backlog 2з item 4): [item, [x, z] cells from the player, "wall" | "ceiling"]; on the wall to the north
	# of the nearest free cell (seen from the south), else another side, or from the ceiling over it, within 5 cells.
	for put: Array in shot.get("put_hung", []):
		var feet := Vector3i((main.player.position / main.CELL).floor())
		var placed = main.session.placed
		var done := false
		for r in range(0, 6):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if done or maxi(absi(dx), absi(dz)) != r:
						continue
					for dy in ([1, 0, 2] if put[2] == "wall" else [3, 2, 4, 1]):
						var c := Vector3i(feet.x + int(put[1][0]) + dx, feet.y + dy, feet.z + int(put[1][1]) + dz)
						for hang: int in ([1, 2, 4, 3] if put[2] == "wall" else [Placed.HANG_CEILING]):
							if not done and placed.light_at(c).is_empty() and placed.at(c).is_empty() and placed.stands_light(c, false, hang):
								placed.put_light(put[0], c, 0.0, 0, hang)
								done = true
	for i in 3:
		await process_frame
	main.effects.pick_shadow_fires(PixelView.screen_plane(main.player.position))
	for f: Dictionary in main.effects.fires:
		f.light.light_energy = main.effects.fire_energy(f, main.sky)
		if f.light.shadow_enabled:
			PixelView.twin_follow(f.light, f.light.light_energy / main.effects.shadow_energy)
	for at: Array in shot.get("sacks", []):
		main.host.player.sacks.append(main.player.position + Vector3(at[0], 0.0, at[1]) * main.CELL)
	if shot.has("sacks"):
		main.host.player.state_changed.emit()
	# The light and the sparks of the first minutes after a death (shot key `way_back`: [east, south] cells to the sack).
	if shot.has("way_back"):
		main.sky.hold_way_back(main.player.position + Vector3(shot.way_back[0], 0.0, shot.way_back[1]) * main.CELL)
	# A stranger's death's sack (shot key `death_sack`: [east, south] cells, name, cause), telling who died
	# there while it lies (SignLabels.near_sack, 2о item 6).
	if shot.has("death_sack"):
		var ds: Array = shot.death_sack
		var lie: Vector3 = main.player.position + Vector3(ds[0], 0.0, ds[1]) * main.CELL
		lie.y = maxf(0.0, main.world.ground_height(lie.x / main.CELL, lie.z / main.CELL)) * main.CELL
		var died := {"name": ds[2], "cause": ds[3], "day": 2, "days": 1.6,
			"life": {"walked": 960.0, "trees": 4.0, "crafted": 7.0}}
		main.host.player.world.add_drop(Items.SACK, lie, 0.4, [["resources:branch", 5]],
			main.session.clock.now() + 2.0, died)
		main.session.actions.drops_changed.emit(WorldData.chunk_key(floori(lie.x / main.CELL), floori(lie.z / main.CELL)))
		for i in 10:
			await process_frame
	# The player's own things off where they stand (shot key `mine`: [item, [east, south] cells]…), set down by
	# them (`by`) as from their bag, and their own land round a boundary post (`mine_land`: [east, south] cells):
	# far beyond the minimap they show at its edge with a compass in the bag (Minimap.draw_homes).
	# `carry`: an item put in the bag without opening it (a compass).
	if shot.has("carry"):
		main.host.player.give(shot.carry, 1)
	# Collectible cards in the bag ([card, grade] each).
	for c: Array in shot.get("bag_cards", []):
		main.host.player.give(CardThings.item(), 1, 0, Inventory.NORMAL, CardThings.text_of(c[0], c[1]))
	# The way walked lately (shot key `trail`: [east, south] cells off the player, oldest first, ending where they
	# stand): walked through cell by cell over the trail's half hour, as Hud.update_state walks it (Trail.walk).
	# `trail_dashes`: [pixels drawn, left out] of the dotted trail without a compass (Trail.dash).
	main.trail.dash = shot.get("trail_dashes", [2, 2])
	if shot.has("trail"):
		main.trail.from_dict({})
		var here: Vector2 = Vector2(main.player.position.x, main.player.position.z) / main.CELL
		var way: Array = shot.trail
		var cells_along := 0.0
		for i in range(1, way.size()):
			cells_along += Vector2(way[i][0], way[i][1]).distance_to(Vector2(way[i - 1][0], way[i - 1][1]))
		var dt: float = shot.get("trail_seconds", main.trail.KEEP * 0.95) / maxf(1.0, cells_along)
		for i in range(1, way.size()):
			var a := Vector2(way[i - 1][0], way[i - 1][1])
			var b := Vector2(way[i][0], way[i][1])
			for k in ceili(a.distance_to(b)):
				main.trail.walk(dt, Vector2i((here + a.lerp(b, k / a.distance_to(b))).floor()))
		main.trail.walk(dt, Vector2i(here.floor()))
	var by := _number(0)
	for m: Array in shot.get("mine", []):
		var at := Vector3i((main.player.position / main.CELL + Vector3(m[1][0], 0.0, m[1][1])).floor())
		main.session.placed.put(m[0], at, {"by": by})
	if shot.has("mine_land"):
		var at := Vector3i((main.player.position / main.CELL + Vector3(shot.mine_land[0], 0.0, shot.mine_land[1])).floor())
		main.session.territory.add_claim(by, main.session.placed.put(Items.with_prop("post"), at, {"by": by}))
	# Another's land round a boundary post (`others_land`: [east, south] cells), so the player may not build there.
	if shot.has("others_land"):
		var at := Vector3i((main.player.position / main.CELL + Vector3(shot.others_land[0], 0.0, shot.others_land[1])).floor())
		var t = main.session.territory
		var claim: int = t.add_claim(by + 1, main.session.placed.put(Items.with_prop("post"), at, {"by": by + 1}), "Аня")
		# Its squares round the post, as painted by hand (Territory.paint), the player's spot in them.
		var squares: Array = []
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				var sq: Vector2i = t.square_of(at) + Vector2i(dx, dz)
				if not t.squares.has(sq):
					squares.append(sq)
		t._assign(squares, claim)
		for i in 30:
			await process_frame
	# Bells a teammate rang ([east, south] cells off): marked on the minimap, kept at its edge (Main.bell_rang) for ten
	# minutes, longer than the shot takes.
	for r: Array in shot.get("rang", []):
		main.bell_rang(main.player.position + Vector3(r[0], 0.0, r[1]) * main.CELL, 128.0, 600.0, "bell_ring")


## No trees nor bushes in the box [west, north, east, south] cells off the player (shot key `clear_trees`: a glade to
## walk along, the trees beyond it in view, as the crowns of trees south of the player would cover them): each tree's
## trunk and the leaves nearer to it than to a tree kept.
## `lilies` C: the plants of still water (water lilies, Grass.on_water) grow everywhere they may, without
## their clumps, on a share C of the cells, in the chunks built from now on (and in the later shots of the run).
func _thick_lilies(cover: float) -> void:
	var grass := load("res://src/shared/world/grass.gd")
	grass._compile_custom()
	for r: Array in grass._rules:
		if r[0] == grass.WATER:
			r[2] = null
			r[4] = cover


## The trees and bushes of a box of cells off the player taken away (shot key `clear_trees`: one box, or several).
func _clear_trees(box: Array) -> void:
	if box[0] is Array:
		for one: Array in box:
			_clear_trees(one)
		return
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	var gone: Array[Vector2i] = []
	var kept: Array[Vector2i] = []
	for col: Vector2i in w.trees.keys():
		var d := col - Vector2i(at.x, at.z)
		if d.x >= int(box[0]) and d.x <= int(box[2]) and d.y >= int(box[1]) and d.y <= int(box[3]):
			gone.append(col)
		elif d.x >= int(box[0]) - 16 and d.x <= int(box[2]) + 16 and d.y >= int(box[1]) - 16 and d.y <= int(box[3]) + 16:
			kept.append(col)
	for col in gone:
		_remove_tree(col, kept)
	for c: Vector3i in w.bushes.keys():
		var d := Vector2i(c.x - at.x, c.z - at.z)
		if d.x >= int(box[0]) and d.x <= int(box[2]) and d.y >= int(box[1]) and d.y <= int(box[3]):
			w.remove_bush(c)
			main.chunks.on_cell_changed(c)
	_renew_roofs(box)
	Journal.info("shot", "cleared " + str(gone.size()) + " trees")


## The roof map filled again over the box [west, north, east, south] cells off the player and a crown's reach round it:
## under the crowns taken away the snow kept bare patches with their fallen leaves.
func _renew_roofs(box: Array) -> void:
	if _litter:
		return
	var at := Vector3i((main.player.position / CELL).floor())
	var first := WorldData.chunk_key(at.x + int(box[0]) - 8, at.z + int(box[1]) - 8)
	var last := WorldData.chunk_key(at.x + int(box[2]) + 8, at.z + int(box[3]) + 8)
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			if main.world.has_chunk(Vector2i(x, z)):
				main.roof.fill_chunk(main.world, Vector2i(x, z))


## Tall grass cut short (as a sickle leaves it) in a box of cells off the player (shot key `mow` [x0, z0, x1, z1]),
## so that no tall grass stands over the player's legs or what is set down there (places.cabin does the same).
func _mow(box: Array) -> void:
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	var cut := {}
	for z in range(at.z + int(box[1]), at.z + int(box[3]) + 1):
		for x in range(at.x + int(box[0]), at.x + int(box[2]) + 1):
			var top: int = w.surface_y(x, z) - 1
			if Grass.has_tall(w, Vector3i(x, top, z)):
				w.set_turf(Vector3i(x, top, z), "")
				cut[WorldData.chunk_key(x, z)] = true
	# As the sickle does it, no cell changed: a bush over a changed one goes (ActionsBase.bushes_lose_ground).
	for key: Vector2i in cut:
		main.session.actions.looks_changed.emit(key)


## The land in a box of cells off the player (shot key `level` [x0, z0, x1, z1, up]) brought to the level they stand on
## (`up` levels over it, 0 when left out; below it, less than 0), as a gardener levels a plot: what rises over it cut away,
## earth under it, turf on top (the water, sand and clay at that level stay); the player on it.
func _level(box: Array) -> void:
	main.chunks.build_around()
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	# Under a roof (shot key `home`) it is the floor they stand on, not what is over them.
	var indoors: bool = Mat.is_roof(w.get_cell(at.x, w.surface_y(at.x, at.z) - 1, at.z))
	var top: int = (at.y if indoors else w.surface_y(at.x, at.z)) - 1 + (int(box[4]) if box.size() > 4 else 0)
	var bank := [Mat.WATER, Mat.index("resources:sand"), Mat.index("resources:clay")]
	for z in range(at.z + int(box[1]), at.z + int(box[3]) + 1):
		for x in range(at.x + int(box[0]), at.x + int(box[2]) + 1):
			for y in range(top + 1, mini(top + 12, w.size_y)):
				if w.get_cell(x, y, z) != Mat.AIR and not w.get_cell(x, y, z) in [Mat.LOG, Mat.LEAVES]:
					w.set_cell(x, y, z, Mat.AIR)
			if not w.get_cell(x, top, z) in bank:
				w.set_cell(x, top, z, Mat.GRASS)
				w.set_natural(x, top, z, true)
				for y in range(top - 3, top):
					w.set_cell(x, y, z, Mat.DIRT)
			main.chunks.on_cell_changed(Vector3i(x, top, z))
	if not indoors:
		main.player.position.y = w.surface_y(at.x, at.z) * CELL


## A path trodden by the game's rule (WorldActions.wear) across the view (shot key `trodden` [half length, sway,
## cells south of the player (2; 0 under their feet)] cells): two cells wide, winding north and south by `sway` cells, walked to a path; a cell each side of it walked
## half as much (grass cut short).
func _tread_path(spec: Array) -> void:
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	for i in range(-int(spec[0]), int(spec[0]) + 1):
		var x := at.x + i
		var mid := at.z + (int(spec[2]) if spec.size() > 2 else 2) + roundi(float(spec[1]) * sin(i * 0.17))
		for dz in range(-1, 3):
			var z := mid + dz
			var cell := Vector3i(x, w.surface_y(x, z) - 1, z)
			var steps: int = 40 if dz == 0 or dz == 1 else (22 if (i + dz) % 3 != 0 else 0)
			for k in steps:
				main.actions.wear(cell)


## The way clear for a walk through the frames (shot key `clear_path` [behind, ahead, margin] cells along the walk's
## way, east unless `walk_way` says): no tree, bush or plant that stops a body (a cactus) in the way, and none that
## would cover the walker on the picture anywhere along it (with `margin` cells round them): only what stands
## nearer the camera than the way can; what stands behind it (a tree north of a walk east) all stays.
func _clear_path(shot: Dictionary) -> void:
	var w = main.world
	var spec: Array = shot.clear_path
	var way := Vector2.RIGHT
	if shot.get("walk_way") is Array:
		way = Vector2(shot.walk_way[0], shot.walk_way[1]).normalized()
	var dir := Vector3(way.x, 0.0, way.y)
	var p0: Vector3 = main.player.position
	var a: Vector3 = p0 - dir * float(spec[0]) * CELL
	var b: Vector3 = p0 + dir * float(spec[1]) * CELL
	# The walker's figure on the picture along the way: feet to over the head, `margin` cells round.
	var band := Rect2(PixelView.screen_plane(a), Vector2.ZERO)
	for p: Vector3 in [b, a + Vector3(0.0, FIGURE * CELL, 0.0), b + Vector3(0.0, FIGURE * CELL, 0.0)]:
		band = band.expand(PixelView.screen_plane(p))
	band = band.grow(float(spec[2]) * CELL)
	# Across the way, toward the camera (cells): what is past 0 is drawn over the walker where it meets the band.
	var o := Vector2(p0.x, p0.z) / CELL
	var across := Vector2(-way.y, way.x)
	if across.dot(-PixelView.up) < 0.0:
		across = -across
	var lo := Vector2i(floori(minf(a.x, b.x) / CELL) - 24, floori(minf(a.z, b.z) / CELL) - 24)
	var hi := Vector2i(ceili(maxf(a.x, b.x) / CELL) + 24, ceili(maxf(a.z, b.z) / CELL) + 40)
	const REACH := 7
	var gone: Array[Vector2i] = []
	var kept: Array[Vector2i] = []
	# The trunks round, by squares of 8 cells: a leaf is the nearest trunk's.
	var trunks := {}
	for col: Vector2i in w.trees.keys():
		if col.x >= lo.x - 16 and col.x <= hi.x + 16 and col.y >= lo.y - 16 and col.y <= hi.y + 16:
			var key := Vector2i(col.x >> 3, col.y >> 3)
			if not trunks.has(key):
				trunks[key] = []
			trunks[key].append(col)
	for col: Vector2i in w.trees.keys():
		if col.x < lo.x - 16 or col.x > hi.x + 16 or col.y < lo.y - 16 or col.y > hi.y + 16:
			continue
		if col.x < lo.x or col.x > hi.x or col.y < lo.y or col.y > hi.y:
			kept.append(col)
			continue
		var low: int = w.size_y
		var high := -1
		for y in w.size_y:
			if w.get_cell(col.x, y, col.y) == Mat.LOG:
				low = mini(low, y)
				high = maxi(high, y)
		if high < 0:
			low = w.surface_y(col.x, col.y)
			high = low
		var mid := Vector2(col.x + 0.5, col.y + 0.5) - o
		# In the way: its trunk within BLOCK of the way.
		var hit := absf(mid.dot(across)) <= BLOCK and mid.dot(way) >= -float(spec[0]) - BLOCK \
			and mid.dot(way) <= float(spec[1]) + BLOCK
		if not hit and mid.dot(across) >= 0.0:
			# Its trunk in front of the walker on the picture, half a cell round.
			var seen := Rect2(PixelView.screen_plane((Vector3(col.x, low, col.y) + Vector3(0.5, 0.0, 0.5)) * CELL), Vector2.ZERO)
			seen = seen.expand(PixelView.screen_plane((Vector3(col.x, high + 1, col.y) + Vector3(0.5, 0.0, 0.5)) * CELL))
			hit = seen.grow(0.5 * CELL).intersects(band)
		# Its leaves (those nearer to it than to any other trunk) in front of the walker, each cell's middle, half a
		# cell round.
		for z in range(col.y - REACH, col.y + REACH + 1):
			if hit:
				break
			for x in range(col.x - REACH, col.x + REACH + 1):
				if hit:
					break
				if (Vector2(x + 0.5, z + 0.5) - o).dot(across) < 0.0 or not _nearest(col, x, z, trunks):
					continue
				for y in range(low, mini(w.size_y, high + REACH + 2)):
					if w.get_cell(x, y, z) == Mat.LEAVES and Rect2(PixelView.screen_plane((Vector3(x, y, z) \
							+ Vector3(0.5, 0.5, 0.5)) * CELL), Vector2.ZERO).grow(0.5 * CELL).intersects(band):
						hit = true
						break
		if hit:
			gone.append(col)
		else:
			kept.append(col)
	for col in gone:
		_remove_tree(col, kept, trunks)
	var bushes := 0
	for c: Vector3i in w.bushes.keys():
		if c.x < lo.x or c.x > hi.x or c.z < lo.y or c.z > hi.y:
			continue
		if (Vector2(c.x + 0.5, c.z + 0.5) - o).dot(across) < -BLOCK:
			continue
		var seen := Rect2(PixelView.screen_plane((Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL), Vector2.ZERO)
		seen = seen.expand(PixelView.screen_plane((Vector3(c) + Vector3(0.5, 2.0, 0.5)) * CELL))
		if seen.grow(1.0 * CELL).intersects(band):
			w.remove_bush(c)
			main.chunks.on_cell_changed(c)
			bushes += 1
	# The plants that stop a body (a cactus): their ground cut short, as a sickle leaves it.
	var plants := 0
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if (Vector2(x + 0.5, z + 0.5) - o).dot(across) < -BLOCK:
				continue
			var y: int = w.surface_y(x, z) - 1
			if Grass.solid_plant(w, x, y, z).is_empty():
				continue
			var seen := Rect2(PixelView.screen_plane(Vector3(x + 0.5, y + 1, z + 0.5) * CELL), Vector2.ZERO)
			seen = seen.expand(PixelView.screen_plane(Vector3(x + 0.5, y + 3, z + 0.5) * CELL))
			if seen.grow(1.0 * CELL).intersects(band):
				w.set_turf(Vector3i(x, y, z), "")
				main.chunks.on_cell_changed(Vector3i(x, y, z))
				plants += 1
	Journal.info("shot", "path cleared of " + str(gone.size()) + " trees, " + str(bushes) + " bushes and "
		+ str(plants) + " solid plants")


## The walker's height on the picture for _clear_path, in cells (the figure and its hat).
const FIGURE := 2.5
## How near the way (cells, across it) a trunk, a bush or a cactus stands in it (_clear_path).
const BLOCK := 1.2


## Tree `col` gone (as places.cabin does it): its record, its trunk's cells of log (they would stay as blocks), and
## the leaves within REACH that are nearer to it than to any of the trees `kept` (or of `trunks`, the trunks round by
## squares of 8 cells, see _clear_path); the chunks round it drawn again.
func _remove_tree(col: Vector2i, kept: Array[Vector2i], trunks := {}) -> void:
	const REACH := 8
	var w = main.world
	w.remove_tree(col.x, col.y)
	var low: int = w.size_y
	var high := 0
	for y in w.size_y:
		if w.get_cell(col.x, y, col.y) == Mat.LOG:
			w.set_cell(col.x, y, col.y, Mat.AIR)
			low = mini(low, y)
			high = maxi(high, y)
	if low > high:
		return
	for z in range(col.y - REACH, col.y + REACH + 1):
		for x in range(col.x - REACH, col.x + REACH + 1):
			if not trunks.is_empty():
				if not _nearest(col, x, z, trunks):
					continue
			else:
				var near := Vector2i(x, z).distance_squared_to(col)
				var other := false
				for k in kept:
					if Vector2i(x, z).distance_squared_to(k) < near:
						other = true
						break
				if other:
					continue
			for y in range(low, mini(w.size_y, high + REACH + 2)):
				if w.get_cell(x, y, z) == Mat.LEAVES:
					w.set_cell(x, y, z, Mat.AIR)
	for dz in range(-REACH, REACH + 1, 8):
		for dx in range(-REACH, REACH + 1, 8):
			main.chunks.on_cell_changed(Vector3i(col.x + dx, low, col.y + dz))


## Whether no trunk of `trunks` (by squares of 8 cells) is nearer to column x, z than tree `col`.
func _nearest(col: Vector2i, x: int, z: int, trunks: Dictionary) -> bool:
	var at := Vector2i(x, z)
	var near := at.distance_squared_to(col)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for k: Vector2i in trunks.get(Vector2i((x >> 3) + dx, (z >> 3) + dz), []):
				if k != col and at.distance_squared_to(k) < near:
					return false
	return true


## `garden` {fence: [x0, z0, x1, z1], wicket: [x, z], open: bool, cut: [x0, z0, x1, z1]}: a kitchen garden off the player (cells):
## a fence round the box with a wicket in it (as built from the bag: the links join; `open` leaves it open to walk through), the tall grass and the shrubby
## plants inside it and in `cut` mown short (they would stand over the beds, the fence and the player), the ground
## inside the fence no higher than the player's feet.
func _garden(g: Dictionary) -> void:
	main.chunks.build_around()
	var w = main.world
	var p = main.session.placed
	var c := Vector3i((main.player.position / CELL).floor())
	for box: Array in [g.get("fence", []), g.get("cut", [])]:
		if box.is_empty():
			continue
		for x in range(c.x + int(box[0]) - 1, c.x + int(box[2]) + 2):
			for z in range(c.z + int(box[1]) - 1, c.z + int(box[3]) + 2):
				var top: int = w.surface_y(x, z) - 1
				if Grass.has_tall(w, Vector3i(x, top, z)) or not Grass.solid_plant(w, x, top, z).is_empty():
					w.set_turf(Vector3i(x, top, z), "")
					main.chunks.on_cell_changed(Vector3i(x, top, z))
	if not g.has("fence"):
		return
	var f: Array = g.fence
	# Nothing standing up out of the ground inside the fence (a rock's pillar would rise among the beds), but round a
	# house (`yard`): its walls and roof stay.
	for x in range(c.x + int(f[0]), c.x + int(f[2]) + 1) if not g.get("yard", false) else []:
		for z in range(c.z + int(f[1]), c.z + int(f[3]) + 1):
			for y in range(c.y, mini(c.y + 10, w.size_y)):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
					main.chunks.on_cell_changed(Vector3i(x, y, z))
			if w.get_cell(x, c.y - 1, z) == Mat.STONE:
				w.set_cell(x, c.y - 1, z, Mat.GRASS)
				main.chunks.on_cell_changed(Vector3i(x, c.y - 1, z))
	var gate := Vector2i(c.x + int(g.wicket[0]), c.z + int(g.wicket[1])) if g.has("wicket") else Vector2i(1 << 30, 0)
	# `gaps` [[x, z], ...]: no fence on these cells (a ditch runs through there).
	var gaps: Array = g.get("gaps", []).map(func(p2: Array) -> Vector2i: return Vector2i(c.x + int(p2[0]), c.z + int(p2[1])))
	for x in range(c.x + int(f[0]), c.x + int(f[2]) + 1):
		for z in range(c.z + int(f[1]), c.z + int(f[3]) + 1):
			var edge_z := z == c.z + int(f[1]) or z == c.z + int(f[3])
			if not edge_z and x != c.x + int(f[0]) and x != c.x + int(f[2]) or Vector2i(x, z) in gaps:
				continue
			var y: int = w.surface_y(x, z)
			if Vector2i(x, z) == gate:
				p.put("tools:wicket", Vector3i(x, y, z), {"turn": 0 if edge_z else 1, "open": bool(g.get("open", false))})
			else:
				p.put("tools:fence", Vector3i(x, y, z), {"turn": 0 if edge_z else 1})


## `clear_leaves` true (with `clear_trees`) or a box of its own: the cells of leaves left in that box when its trees went (the crowns of trees
## whose leaves were nearer a tree kept: a clump of them floated over the beds), the chunks drawn again.
func _clear_leaves(box: Array) -> void:
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	var n := 0
	for z in range(at.z + int(box[1]), at.z + int(box[3]) + 1):
		for x in range(at.x + int(box[0]), at.x + int(box[2]) + 1):
			for y in w.size_y:
				if w.get_cell(x, y, z) == Mat.LEAVES:
					w.set_cell(x, y, z, Mat.AIR)
					n += 1
	for z in range(at.z + int(box[1]) - 8, at.z + int(box[3]) + 9, 8):
		for x in range(at.x + int(box[0]) - 8, at.x + int(box[2]) + 9, 8):
			main.chunks.on_cell_changed(Vector3i(x, at.y, z))
	_renew_roofs(box)
	Journal.info("shot", "cleared " + str(n) + " cells of leaves")


## A party of a board game (BoardParty): [the game, its moves apart by a space, what else its record says], [] for none.
## The player is number `mine` of the seats (0 when not said, -1 neither), the rival is Маша.
func _party(one: Array) -> Dictionary:
	if one.is_empty():
		return {}
	var more: Dictionary = one[2] if one.size() > 2 else {}
	if one[0] in CardParty.GAMES:
		return _card_party(one[0], one[1], more)
	var p := BoardParty.begin(one[0], int(more.get("mins", 0)), 0, 7, "Маша", Time.get_ticks_msec() / 1000.0, main.clock.now())
	var mine := int(more.get("mine", 0))
	p.who = [8, 7]
	p.names = ["Тимур", "Маша"]
	if mine >= 0:
		p.who = [7, 7]
		p.names = ["Маша", "Маша"]
		p.who[mine] = main.link.my_id(0)
		p.names[mine] = "Randomboy"
	var said := PackedStringArray()
	for m: String in one[1].split(" ", false):
		said.append(BoardParty.rules(p.game).written(BoardParty.position(p), m))
		p.moves += (" " if p.moves != "" else "") + m
	p.said = " ".join(said)
	return p.merged(more.get("say", {}), true)


## A party of cards (CardParty): the hands ("7s 10h; Qc"), the player's first ("" for one who only looks on), and in `more` "rule",
## "secs", "deck" how many cards are left with the trump "trump" under them, "table" ["9s Js", "Jc"], what else its record says ("say").
## "bots": that many of the last seats are the server's. No hands: its seats are being taken, by "seats" players. At poker "chips" is what each sat down with and "table" the cards of the middle, "10h Qc 2s".
func _card_party(of: String, hands: String, more: Dictionary) -> Dictionary:
	var names := ["Randomboy", "Маша", "Тимур", "Соня", "Лёва", "Аня"]
	var p := CardParty.begin(of, more.get("rule", "throw"), int(more.get("secs", 0)), main.link.my_id(0), names[0], Time.get_ticks_msec() / 1000.0, main.clock.now())
	var held: Array = Array(hands.split(";", false)).map(func(h: String) -> Array: return _cards(h))
	for i in range(1, maxi(held.size(), int(more.get("seats", 1)))):
		p.who.append(20 + i)
		p.names.append(names[i])
	for i in int(more.get("bots", 0)):
		p.who[-1 - i] = CardParty.BOT_ID + i
		p.names[-1 - i] = CardParty.BOTS[i]
	if of == "poker":
		PokerRules.begin(p, int(more.get("chips", 100)))
	if held.is_empty():
		return p.merged(more.get("say", {}), true)
	if of == "poker":
		PokerRules.deal(p)
		var board: Array = _cards(more.get("table", ""))
		var known: Array = board.duplicate()
		for list: Array in held:
			known.append_array(list)
		p.hidden = {"deck": range(CardParty.CARDS).filter(func(c: int) -> bool: return not c in known), "hands": held}
		return p.merged({"board": board, "turn": 0}, true).merged(more.get("say", {}), true)
	DurakRules.deal(p)
	var trump: int = _cards(more.get("trump", "6h"))[0]
	var table: Array = (more.get("table", []) as Array).map(func(t: String) -> Array: return (_cards(t) + [CardParty.NONE]).slice(0, 2))
	var out: Array = [trump]
	for list: Array in held + table:
		out.append_array(list)
	var deck: Array = range(CardParty.CARDS).filter(func(c: int) -> bool: return CardParty.rank(c) >= DurakRules.LEAST_RANK and not c in out)
	deck = ([trump] + deck).slice(0, int(more.get("deck", 12)))
	p.merge({"trump": trump, "table": table, "deck": deck.size(), "count": held.map(func(h: Array) -> int: return h.size()), "hidden": {"deck": deck, "hands": held},
		"att": 1, "def": 0, "most": 6}, true)
	return p.merged(more.get("say", {}), true)


## Cards written "10h Qc" as their numbers.
static func _cards(t: String) -> Array:
	return Array(t.strip_edges().split(" ", false)).map(func(c: String) -> int:
		return "schd".find(c.right(1)) * CardParty.RANKS + ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"].find(c.left(-1)))


## The text of a note [by, author, words] of a shot, "" for [] (an empty place of a board).
func _note_text(n: Array) -> String:
	return Notes.make(Notes.written_item(), _number(n[0]), n[1], n[2]) if n.size() == 3 else ""
