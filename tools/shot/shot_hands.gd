extends "res://tools/shot/shot_draw.gd"

## The player's hands in a shot: crafting, chopping, striking, fishing, working the ground and gathering.
## A part of tools/shot.gd (its chain of parts is told there).


## The trunk cell the act "shake" of a clip shakes (_shake_tree with `later`).
var shake_at := Vector3i.ZERO


func _craft(forge := false, weave := false, smith := false, dry := false, barrel := false) -> void:
	var inv = main.host.player.inventory
	for st in [["resources:fiber", 14], ["resources:branch", 16], ["resources:flint", 3], ["resources:log", 2], ["resources:clay", 6],
			["tools:workbench", 1], ["tools:kiln", 1], ["tools:chest", 1]]:
		inv.add(st[0], st[1])
	main.player.facing = "s"
	main.props.put_from_bag("tools:workbench")
	main.player.facing = "e"
	main.props.put_from_bag("tools:kiln")
	main.player.facing = "w"
	if weave:
		for st in [["tools:loom", 1], ["tools:potters_wheel", 1], ["plants:linen_thread", 12], ["materials:cord", 8], ["tools:pot", 1]]:
			inv.add(st[0], st[1])
		main.props.put_from_bag("tools:potters_wheel")
		main.player.facing = "n"
		main.props.put_from_bag("tools:loom")
	elif smith:
		for st in [["tools:bloomery", 1], ["tools:anvil", 1], ["materials:iron_bar", 6], ["materials:steel_bar", 6], ["materials:planks", 4]]:
			inv.add(st[0], st[1])
		main.props.put_from_bag("tools:bloomery")
		main.player.facing = "n"
		main.props.put_from_bag("tools:anvil")
	else:
		main.props.put_from_bag("tools:chest")
	if dry:
		for st in [["tools:drying_rack", 1], ["animals:hide", 4], ["animals:fat", 4], ["animals:raw_meat", 6], ["plants:apple", 4], ["plants:cranberry", 8]]:
			inv.add(st[0], st[1])
		main.player.facing = "n"
		main.props.put_from_bag("tools:drying_rack")
	if barrel:
		# A fermenting barrel to the north and what is laid into it to ferment in the bag (Crafting.put_ins).
		for st in [["plants:fermenting_barrel", 1], ["plants:apple_juice", 4], ["plants:kvass_wort", 3], ["plants:beer_wort", 2],
				["plants:brined_cabbage", 3], ["plants:cider", 1]]:
			inv.add(st[0], st[1])
		main.player.facing = "n"
		main.props.put_from_bag("plants:fermenting_barrel")
	var station := "tools:workbench"
	var recipe := "materials:cord"
	if forge:
		for st in [["tools:forge", 1], ["materials:copper_ore", 6], ["materials:charcoal", 3], ["materials:copper_bar", 6], ["materials:planks", 2]]:
			inv.add(st[0], st[1])
		main.player.facing = "n"
		main.props.put_from_bag("tools:forge")
		station = "tools:forge"
		recipe = "tools:copper_bar"
	if weave:
		station = "tools:loom"
		recipe = "plants:cloth"
	if smith:
		station = "tools:anvil"
		recipe = "tools:steel_axe"
	if dry:
		station = "tools:drying_rack"
		recipe = "materials:leather"
	if barrel:
		station = "plants:fermenting_barrel"
		recipe = ""
	main.player.facing = "s"
	var shop = main.host.workshop
	if recipe != "":
		shop.start(Crafting.get_recipe(recipe), 2)
	# Nothing queued when the skill or the things are lacking: the window opens all the same.
	if not shop.queue.jobs.is_empty():
		shop.queue.jobs[0].left = 0.5
		shop.queue.step(0.25, func(_r: Dictionary) -> bool: return true)
	for e in main.session.placed.things:
		if e.item == station:
			main.hud.open_prop(e)


## Puts the tool `h.tool` in the left hand and a stone block (or `h.other`) in the
## right, the right one in use if `h.right`, turns the player to `h.facing` and holds the work `h.work`
## still at its wind-up, or at its strike if `h.strike`.
func _hands(h: Dictionary) -> void:
	# On flat grass nearby, unless the shot keeps its spot (`h.stay`).
	if not h.get("stay", false):
		main.player.position = places.flat_near(main.world, main.player.position)
	var inv = main.host.player.inventory
	# `other` "": that hand stays empty.
	var other: String = h.get("other", "resources:stone")
	inv.add(h.tool, 1)
	if other != "":
		inv.add(other, 10 if other == "resources:stone" else 1)
	# The client's copy of the bag has them a few frames later, and a hand takes the last one
	# of a kind from the other hand (Controls.put_in_hand): two lanterns went into one hand.
	var waited := 0
	while main.character.count(h.tool) < (2 if other == h.tool else 1) and waited < 120:
		await process_frame
		waited += 1
	# The tool in the left hand, a stone block in the right one; the tool's hand in use
	# unless the shot says the right one.
	# `in_right`: the tool in the right hand instead (in front of the body as they walk east).
	var tool_hand := 1 if h.get("in_right", false) else 0
	if other != "":
		main.controls.put_in_hand(other, 1 - tool_hand, false)
	main.controls.put_in_hand(h.tool, tool_hand, false)
	if h.get("in_right", false):
		main.controls.set_active(1)
	elif h.get("right", false):
		main.controls.set_active(1)
	await process_frame
	# The sheet with the new things in hand is built over a few frames.
	while main.player._build != null:
		await process_frame
	main.player.facing = h.facing
	if h.get("launch", false):
		# A kite in the hand launched (Protocol.KITE), as a tap does; up once the server tells it.
		main.net.request(preload("res://src/shared/net/protocol.gd").KITE, [])
		var asked := 0
		while not main.character.kite_up and asked < 120:
			await process_frame
			asked += 1
	if h.has("work"):
		main.player.work(h.work, 1000.0)
		if h.get("strike", false):
			main.player._work_time = 600.0
	await process_frame
	await process_frame


## The player beside the nearest tree on side `side` of them (-1 west, 1 east), south of
## its trunk, strikes it with the axe in hand (TreeHits: the crown shudders, leaves
## fall); the game runs at `slow` of its pace so the frames that follow (`frames_every`)
## catch the shake.
func _chop_tree(side: int, slow: float) -> void:
	var w = main.world
	var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	var best := Vector2i.ZERO
	var best_d := 1 << 30
	for col: Vector2i in w.trees:
		var d := (col - from).length_squared()
		if d < best_d and w.log_col(col.x, col.y) != 0 and signi(col.x - from.x) == side:
			best_d = d
			best = col
	var logs: int = w.log_col(best.x, best.y)
	var foot := WorldData.level_of(logs & -logs)
	main.player.position = Vector3(best.x + 0.5, foot, best.y + 2 + 0.5) * CELL
	main.player.position.y = w.surface_y(best.x, best.y + 2) * CELL
	main.host.player.position = main.player.position
	# The grass hidden, so the leaves show where they fall.
	main.render_toggles.set_hidden("chunks: grass", true)
	for i in 20:
		await process_frame
	main.player.facing = "n"
	Engine.time_scale = slow
	main.controls.cooldown = 0.0
	main.controls.dig_at(Vector3i(best.x, foot + 1, best.y), Vector3i(0, 0, 1))
	await process_frame


## The miner's sense (OreSense): a wall of stone a step north of the player, five cells high, with
## copper, iron and gold hidden in it one and two cells behind its face; the digging skill at
## level `level`, every strike glinting (OreSense.always); the player digs into it with the pickaxe
## in hand (`hands`) `strikes` times, a cell deeper each time, the game at `slow` of its pace.
func _ore_sense(level: int, strikes: int, slow: float) -> void:
	var w = main.world
	var spot := Vector3i((main.player.position / CELL).floor())
	var ores := {Vector3i(-1, 1, -2): "materials:copper_ore", Vector3i(2, 2, -3): "materials:iron_ore",
		Vector3i(0, 2, -4): "materials:gold_ore"}
	for dz in range(-6, 0):
		for dy in range(0, 5):
			for dx in range(-5, 6):
				var o := Vector3i(dx, dy, dz)
				var c := spot + o
				var m: int = Mat.index(ores[o]) if ores.has(o) else Mat.STONE
				places.wall_cells.append([c, w.get_cell(c.x, c.y, c.z), w.is_natural(c.x, c.y, c.z)])
				w.set_cell(c.x, c.y, c.z, m if m > 0 else Mat.STONE)
				main.actions.cell_changed.emit(c)
	_sense_ore(level)
	main.render_toggles.set_hidden("chunks: grass", true)
	# Long enough for the stars of the levels just learned to be gone (Effects.level_sparks).
	for i in 120:
		await process_frame
	main.player.facing = "n"
	Engine.time_scale = slow
	_dig_pump(spot, strikes)
	await process_frame


## The digging skill at level `level`, every strike near hidden ore glinting (OreSense.always).
func _sense_ore(level: int) -> void:
	var reg = load("res://src/shared/content/skills.gd")
	var sk: Dictionary = reg.of_role("dig")
	for who in [main.host.player, main.character]:
		who.skills.gain("dig", reg.need(sk, level) + 1.0)
	main.props.ore_sense.always = true


## Shot key `vein` {"ores": [[item, dx, dy, dz], ...], "ledge", "level"}: ore put into the natural rock the player stands
## before, in place of its solid cells that many cells off the feet's own, and the skill to sense it (_sense_ore). `ledge`
## [x0, y0, z0, x1, y1, z1]: a box of the rock is away, corner to corner (a wall that steps back: ore behind the step's
## front is seen whole from above once its blow lays it bare, none of it behind the hole's upper edge).
func _vein(spec: Dictionary) -> void:
	var feet := Vector3i((main.player.position / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	if spec.has("ledge"):
		var b: Array = spec.ledge
		for y in range(int(b[4]), int(b[1]) - 1, -1):
			for z in range(int(b[2]), int(b[5]) + 1):
				for x in range(int(b[0]), int(b[3]) + 1):
					var gone := feet + Vector3i(x, y, z)
					if main.world.is_solid(gone.x, gone.y, gone.z):
						main.world.set_cell(gone.x, gone.y, gone.z, 0)
						main.actions.cell_changed.emit(gone)
	for o: Array in spec.ores:
		var c := feet + Vector3i(int(o[1]), int(o[2]), int(o[3]))
		if main.world.is_solid(c.x, c.y, c.z):
			main.world.set_cell(c.x, c.y, c.z, Mat.index(str(o[0])))
			main.actions.cell_changed.emit(c)
	_sense_ore(int(spec.get("level", 9)))
	# Unhindered by the bag the shots fill (Inventory.heavy): the stone dug flies into it, or it lies before the ore.
	main.character.inventory.heavy = false
	main.host.player.inventory.heavy = false
	# Long enough for the stars of the levels just learned to be gone (Effects.level_sparks).
	for i in 120:
		await process_frame


## Digs a cell deeper into the wall north of `spot` each swing, `strikes` times (_ore_sense).
func _dig_pump(spot: Vector3i, strikes: int) -> void:
	for k in strikes:
		main.controls.cooldown = 0.0
		var c := spot + Vector3i(0, 1, -1 - k)
		main.controls.dig_at(c, Vector3i(0, 0, 1))
		var gone := 0.0
		while gone < maxf(main.controls.cooldown, 1.4):
			await process_frame
			gone += root.get_process_delta_time() * Engine.time_scale


## The player with bare hands beside the nearest tree on side `side` of them (-1 west, 1 east), south of
## its trunk, shakes it (backlog 2г.2: the crown sways, what it has falls off it); with `nest` a wasp nest
## falls too (its chance made certain for the shot) and its swarm comes out. The game runs at `slow` of its pace.
## With `later` the player only stands there: the act "shake" of the clip shakes it (`shake_at`).
func _shake_tree(side: int, slow: float, nest: bool, later := false) -> void:
	var w = main.world
	var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	var best := Vector2i.ZERO
	var best_d := 1 << 30
	for col: Vector2i in w.trees:
		var d := (col - from).length_squared()
		if d < best_d and w.log_col(col.x, col.y) != 0 and signi(col.x - from.x) == side:
			best_d = d
			best = col
	var logs: int = w.log_col(best.x, best.y)
	var foot := WorldData.level_of(logs & -logs)
	main.player.position = Vector3(best.x + 0.5, foot, best.y + 2 + 0.5) * CELL
	main.player.position.y = w.surface_y(best.x, best.y + 2) * CELL
	main.host.player.position = main.player.position
	main.controls.put_in_hand("", -1, false)
	# The grass hidden, so what falls shows; in a clip of the video (`later`) the tall grass round the player cut short
	# instead, as a sickle leaves it (it stood over their legs).
	main.render_toggles.set_hidden("chunks: grass", not later)
	if later:
		var feet := Vector2i(best.x, best.y + 2)
		for z in range(feet.y - 2, feet.y + 5):
			for x in range(feet.x - 5, feet.x + 6):
				var top: int = w.surface_y(x, z) - 1
				if Grass.has_tall(w, Vector3i(x, top, z)):
					w.set_turf(Vector3i(x, top, z), "")
					main.chunks.on_cell_changed(Vector3i(x, top, z))
	for i in 20:
		await process_frame
	if nest:
		for id: String in Items.shaken_off():
			Items.get_item(id).shaken_off = 1.0
	main.player.facing = "n"
	Engine.time_scale = slow
	if later:
		# The shake itself comes inside the clip, at the frame of the act "shake" (shot.gd _clip_act).
		shake_at = Vector3i(best.x, foot + 1, best.y)
		return
	main.controls.cooldown = 0.0
	main.controls.dig_at(Vector3i(best.x, foot + 1, best.y), Vector3i(0, 0, 1))
	await process_frame


## Work in a group (Crew): Боря fells the nearest tree west of the player with an axe, his
## swing every `c.swing` seconds; the player stands south-east of the trunk with the axe of
## `hands`, the action button lilac with «Рубить» (Crew.take). With `c.helping` the player
## helps: the button pressed down, their figure swinging along with his, `c.pace` times as fast
## (Crew.swing); his swings are as fast. Runs on while the shot's frames are taken.
func _crew(c: Dictionary) -> void:
	var w = main.world
	var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	var best := Vector2i.ZERO
	var best_d := 1 << 30
	for col: Vector2i in w.trees:
		var d := (col - from).length_squared()
		if d < best_d and w.log_col(col.x, col.y) != 0 and col.x < from.x:
			best_d = d
			best = col
	var logs: int = w.log_col(best.x, best.y)
	var foot := WorldData.level_of(logs & -logs)
	var trunk := (Vector3(best.x, foot + 1, best.y) + Vector3(0.5, 0.5, 0.5)) * CELL
	var mine := Vector2i(best.x + 2, best.y + 1)
	main.player.position = Vector3(mine.x + 0.5, w.surface_y(mine.x, mine.y), mine.y + 0.5) * CELL
	main.host.player.position = main.player.position
	var his := Vector2i(best.x - 2, best.y + 1)
	var at := Vector3(his.x + 0.5, w.surface_y(his.x, his.y), his.y + 0.5) * CELL
	main.render_toggles.set_hidden("chunks: grass", true)
	for i in 20:
		await process_frame
	main.player.facing = "w"
	var helping: bool = c.get("helping", false)
	var pace: float = float(c.get("pace", 2.2)) if helping else 1.0
	main.crew.take([[[2, "chop", trunk]], 2 if helping else 0, 1.0, 0])
	var dress: Array = c.get("dress", [{}, {}])
	_crew_pump(at, trunk, float(c.get("swing", 0.9)) / pace, helping, str(c.get("name", "Боря")), dress,
		int(c.get("fell", 0)), Vector3i(best.x, foot + 1, best.y))
	await process_frame


## Keeps Боря swinging at `trunk` every `swing` seconds from `at` (PEOPLE), and the player
## along with him when `helping` (Crew.swing), for the rest of the run. `c` of `crew` may name him (`name`), dress him
## (`dress` [gear, looks]) and fell the tree after `fell` swings (felled by him: it falls away from him, Actions.fell).
func _crew_pump(at: Vector3, trunk: Vector3, swing: float, helping: bool, his_name := "Боря", dress: Array = [{}, {}],
		fell := 0, cell := Vector3i.ZERO) -> void:
	var n := 0
	var axe := ["tools:stone_axe", ""]
	while true:
		n += 1
		if fell > 0 and n > fell:
			main.crew.take([[], 0, 1.0, 0])
			main.others.take_people([[2, his_name, at, Vector2i(1, 0), axe, 0, false, false, true, "", 0.0, n, Vector3.INF,
				dress[0], true, Vector3.INF, "", "", dress[1]]])
			# Felled by him, the crew's lead, whose blows the crown saw last: it falls away from him, the logs too.
			# (Character.position only reads the server player's `at`.)
			var mine: Vector3 = main.host.player.at
			main.host.player.at = at
			main.actions.fell(main.host.player, cell)
			main.host.player.at = mine
			return
		main.others.take_people([[2, his_name, at, Vector2i(1, 0), axe, 0, false, false, true, "chop", swing, n, trunk,
			dress[0], true, Vector3.INF, "", "", dress[1]]])
		if helping:
			main.crew.swing(["", swing, trunk])
		# Game time (frames of --fixed-fps add up to it as the run's do).
		var gone := 0.0
		while gone < swing:
			await process_frame
			gone += root.get_process_delta_time() * Engine.time_scale


## The player east of the nearest tree west of them strikes it `blows` times (TreeHits: the
## crown shudders, wood chips fly toward them, Tracks.chips), then it is felled and falls west,
## across the view, raising dust as it lands (TreeHits._land_dust). Frames every `ms` of the
## run (<name>-fNN.png, the game at `slow` of its pace) from the felling on, `frames` of them;
## then the chips round the stump a day later (<name>-day1.png) and 1.75 days (-day2.png).
func _fell_chop(shot_name: String, blows: int, slow: float, frames: int, ms: int) -> void:
	var w = main.world
	var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	var best := Vector2i.ZERO
	var best_d := 1 << 30
	for col: Vector2i in w.trees:
		var d := (col - from).length_squared()
		if d < best_d and w.log_col(col.x, col.y) != 0 and col.x < from.x:
			best_d = d
			best = col
	var logs: int = w.log_col(best.x, best.y)
	var foot := WorldData.level_of(logs & -logs)
	main.player.position = Vector3(best.x + 2 + 0.5, 0.0, best.y + 0.5) * CELL
	main.player.position.y = w.surface_y(best.x + 2, best.y) * CELL
	main.host.player.position = main.player.position
	main.render_toggles.set_hidden("chunks: grass", true)
	for i in 20:
		await process_frame
	# The shaders warmed first (their note covers the middle of the screen).
	while main.warmup != null:
		await process_frame
	main.player.facing = "w"
	var trunk := (Vector3(best.x, foot + 1, best.y) + Vector3(0.5, 0.5, 0.5)) * CELL
	for b in blows:
		main.effects.tree_hit(trunk, 0.0, main.player.position)
		var since := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < 500:
			await process_frame
	Engine.time_scale = slow
	main.actions.fell(main.host.player, Vector3i(best.x, foot + 1, best.y))
	var next := Time.get_ticks_msec()
	for i in frames:
		next += ms
		await process_frame
		while Time.get_ticks_msec() < next:
			await process_frame
		if not keys_only:
			root.get_texture().get_image().save_png(out_dir.path_join("%s-f%02d.png" % [shot_name, i + 1]))
	Engine.time_scale = 1.0
	# The dust settled first.
	var settle := Time.get_ticks_msec()
	while Time.get_ticks_msec() - settle < 3000:
		await process_frame
	# A day on, then the chips laid as if 0.75 of a day earlier still (their stamps moved back).
	main.session.clock.day += 1
	for d in [1, 2]:
		if d == 2:
			for patch: Array in main.tracks._chips:
				patch[1] = posmod(patch[1] - roundi(0.75 * main.tracks.CHIP_STEPS), 256)
				main.tracks._paint_chips(patch)
		for i in 10:
			await process_frame
		if not keys_only:
			root.get_texture().get_image().save_png(out_dir.path_join("%s-day%d.png" % [shot_name, d]))


## An animal of `kind` put a step west of the player, standing still and facing them (one
## come into the world faces east till it moves: Protocol.ANIMAL carries no facing), the
## others sent away, to be struck (_strike; `kill`: one blow kills it).
func _strike_animal(kind: String, kill := false) -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	for c in life.animals:
		c.pos = p + Vector3(60.0, 0.0, 60.0)
		c.target = c.pos
		c.think = 100.0
	var at := p - Vector3(0.45 + life.radius(AiRules.SPECIES[kind]), 0.0, 0.0)
	var a = life._add(kind, Vector3(at.x, life.ground(at.x, at.z), at.z))
	a.think = 100.0
	a.target = a.pos
	a.facing = 1.0
	if kill:
		a.health = 1
	# The grass hidden, so the animal shows whole. The client's copy draws the animal a
	# moment later (by time, not frames: under software GL it was still unseen as the
	# blow landed, and its flash went unseen).
	main.render_toggles.set_hidden("chunks: grass", true)
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 2500:
		await process_frame
	main.player.facing = "w"


## The player strikes the animal put before them (_strike_animal) with the thing in hand
## (Creatures.flinch: it flinches as the blow lands; one killed falls, Creatures.show_bodies);
## the game runs at `slow` of its pace so the frames that follow (`frames_every`) catch it.
func _strike(slow: float) -> void:
	main.player.facing = "w"
	Engine.time_scale = slow
	main.controls.cooldown = 0.0
	main.controls.act_in_front()
	await process_frame


## The rod in hand cast into the open water nearest ahead of the player (the four ways tried, `facing` first; on ice
## a hole in it), a roach let into the water by the float: swimming up to it, or biting at it (`bite`).
func _cast(bite: bool, facing := "") -> void:
	var who = main.host.player
	var actions = main.session.actions
	var at: Vector3 = main.player.position
	var water := Vector3.INF
	var way := Vector2(0, 1)
	var ways := [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]
	# The way the shot faces them first (`hands` "facing").
	var named: int = ["s", "e", "w", "n"].find(facing)
	if named > 0:
		ways.push_front(ways.pop_at(named))
	for d: Vector2 in ways:
		water = actions.water_ahead(at, d, 6, true)
		if water != Vector3.INF:
			way = d
			break
	if water == Vector3.INF:
		print("no water ahead to cast into at %v" % at)
		return
	main.player.facing = SpriteSheet.direction_of(way)
	await process_frame
	await process_frame
	who.inventory.add("tools:bait", 4)
	if main.session.fishing.has_line(who):
		main.session.fishing.pull(who)
	var life = main.session.wildlife
	main.controls.cooldown = 0.0
	actions.fish(who, water)
	var line: Vector3 = who.line
	if not line.is_finite():
		print("the rod was not cast at %v" % water)
		return
	# Swimming up from farther out, or at the float.
	var spot: Vector3 = line + Vector3(way.x, 0.0, way.y) * (0.0 if bite else 1.0) + Vector3(way.y, 0.0, way.x) * (0.0 if bite else 0.6)
	# No other fish lured to the float meanwhile.
	main.session.fishing.lines[who].wait = 1000.0
	if life.water_top(spot.x, spot.z) == -INF:
		# The ice round a hole: a fish coming up under it is not seen.
		for i in 10:
			await process_frame
		return
	spot.y = life.water_top(spot.x, spot.z) - life.DIP * CELL
	var fish = life._add("animals:roach", spot)
	fish.think = 1000.0
	if bite:
		var l = main.session.fishing.lines[who]
		l.fish = fish
		l.bite = 1000.0
		fish.bait = line
		who.bite = true
	else:
		fish.facing = -signf(way.x) if way.x != 0.0 else 1.0
	for i in 10:
		await process_frame


## By the spawn: a floor painted, a pit dug, berries knocked down, the tools taken but
## for those by the chest left lying, and the frame on what the action button digs.
func _work() -> void:
	var c = main.controls
	var w = main.world
	main.settings.set_value("pickup", 3)
	# The first tools of the game (the playtest button gives the best ones, Items.best_kit).
	for id in ["tools:stone_axe", "tools:stone_pickaxe", "tools:wooden_shovel", "tools:wooden_sword", "tools:stone_scythe", "tools:torch"]:
		main.host.player.inventory.add(id, 1)
	main.host.player.inventory.add("resources:stone", 20)
	var f: Vector3i = c.feet()
	c.put_in_hand("resources:stone")
	c.brush = 2
	var spot := f + Vector3i(-4, 0, -4)
	spot.y = w.surface_y(spot.x, spot.z)
	c.place_at(spot, Vector3i.UP)
	c.brush = 0
	c.hold("tools:wooden_shovel")
	for i in 3:
		var cell := f + Vector3i(2 + i, 0, -5)
		cell.y = w.surface_y(cell.x, cell.z) - 1
		c.cooldown = 0.0
		c.dig_at(cell, Vector3i.UP)
	var bush := f + Vector3i(0, 0, -7)
	bush.y = w.surface_y(bush.x, bush.z)
	if not w.bushes.has(bush):
		w.add_bush(bush, Bushes.first(true))
		main.chunks.remesh_chunk(WorldData.chunk_key(bush.x, bush.z))
	c.hold("tools:wooden_sword")
	main.gathering.gather({"bush": bush})
	# A patch of grass cut by the scythe west of the player: the near row cut once (short
	# grass), the next cut twice (dirt with fibre on it), the far row cut twice and sown
	# with grain (ears).
	c.put_in_hand("tools:stone_scythe", 1, false)
	main.host.player.inventory.add("plants:grain", 5)
	var mown := 0
	for i in 15:
		var cell := f + Vector3i(-7 + i % 5, 0, 1 + i / 5)
		cell.y = w.surface_y(cell.x, cell.z) - 1
		var one: Array[Vector3i] = [cell]
		for k in 1 if i < 5 else 2:
			if main.actions.can_mow(cell) and main.actions.mow(main.host.player, one):
				mown += 1
		if i >= 10:
			main.actions.plant_at(main.host.player, "plants:grain", cell)
	print("grass cut %d times" % mown)
	c.put_in_hand("tools:wooden_shovel", 0, false)
	c.set_active(1)
	main.player.facing = "s"
	main.cursor.show_cells(c._front_preview(), true)
	c._cursor_clock = 1000.0


func _gather() -> void:
	var w = main.world
	var at := Vector3i((main.player.position / CELL).floor())
	for i in 3:
		var cell := at + Vector3i(-6 + i * 3, 0, 5)
		w.add_bush(cell, [Bushes.first(true), Bushes.first(true, 1), Bushes.first(false)][i])
		main.chunks.remesh_chunk(WorldData.chunk_key(cell.x, cell.z))
	var a = main.actions
	var who = main.host.player
	a._from_bush(who, at + Vector3i(-6, 0, 5))
	a._from_bush(who, at + Vector3i(0, 0, 5))
	for key: Vector2i in w.drops.keys():
		var list: Array = w.drops[key]
		for i in range(list.size() - 1, -1, -1):
			if i < list.size() and list[i][1].x < main.player.position.x - 1.0:
				a.pick_up(who, key, i)
	main.host.player.inventory.add("resources:dirt", 4)
	main.host.player.inventory.add("resources:stone", 5)
	main.host.player.vitals.stamina = 45.0
	main.host.player.vitals.satiety = 35.0
	main.hud.refresh_counts()


## Gold panning (backlog 2г item 31): the player faces the river beside them (the first way with river water
## within ActionsWater.PAN_REACH), takes the gold pan in hand and presses the action button once, the shot's
## frames taken while the pan washes (Engine.time_scale `slow`).
func _pan_wash(slow: float) -> void:
	var who = main.host.player
	var actions = main.session.actions
	var at: Vector3 = main.player.position
	var way := Vector2.ZERO
	# Sideways or toward the camera first, so the pan is seen in the hands.
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(0, 1),
			Vector2(1, -1).normalized(), Vector2(-1, -1).normalized(), Vector2(0, -1)]:
		if actions.water_ahead(at, d, actions.PAN_REACH, true).is_finite():
			way = d
			break
	if way == Vector2.ZERO:
		print("pan_wash: no water within reach at %v" % at)
		return
	if who.inventory.count("tools:gold_pan") == 0:
		who.give("tools:gold_pan", 1)
	await process_frame
	await process_frame
	main.controls.put_in_hand("tools:gold_pan", -1, false)
	main.player.facing = SpriteSheet.direction_of(way)
	who.facing = Vector2i(roundi(way.x), roundi(way.y))
	for i in 6:
		await process_frame
	print("pan_wash: front kind %s" % actions.front_kind(who))
	Engine.time_scale = slow
	main.controls.cooldown = 0.0
	main.controls.act_in_front()
	await process_frame
