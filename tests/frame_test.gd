extends "res://tests/scene_case.gd"
## Plays the game without a screen and fails when a frame takes longer than the
## budgets allow, so a freeze on digging, on streaming chunks or on a cut change is
## caught in CI instead of on a phone. Run:
## godot --headless --path . --script res://tests/frame_test.gd
## and once more as the browser plays it, without worker threads (`frame_browser` in tests/run_all.sh; the game's
## chunks, terrain, saves and log are then all made in the frame, TableLock.threads):
## godot --headless --path . --script res://tests/frame_test.gd -- --no-threads
##
## The budgets in chunk_streamer.gd are wall-clock, so their part of a frame costs about the
## same on any machine; the rest scales with the machine, and a phone runs GDScript
## about ten times slower than a desktop. So each frame is judged in two parts, with
## main.chunks.budget_us telling them apart: the budgeted loops may take the budgets plus one
## step, and the rest may take an idle frame of the finished map plus a quarter of
## what a whole chunk costs here. Chunk-sized work slipping into one frame fails the
## test on any machine, and a slow runner does not.

const Mat := preload("res://src/shared/content/materials.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const ShotPlaces := preload("res://tools/shot/places.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Content := preload("res://src/shared/content/content.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TestGround := preload("res://src/shared/world/test_manor.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const CELL := 0.5
const CHUNK := 16
## The chunk whose neighbours _chunk_cost builds: in the test world, over its steps,
## pits and caves (see TestGround).
const REFERENCE := Vector2i(-2, -2)
## What the nine chunks round the spawn of the test's world cost against the reference
## (1.34 to 1.57, 2026-11-13), when the limits were set by them: the limits stay as they
## were tuned, and no longer move when the generator changes the spawn's ground.
const REFERENCE_SCALE := 1.4
## Frames over a limit allowed in a scenario, one plus one per this many frames: a
## virtual machine stalls the process now and then (a cloud container: up to 50 ms,
## several times in a few thousand frames; a GitHub runner: hardly ever), a real
## freeze comes back with every chunk or every cut change.
const STALLS_PER_FRAMES := 250
## The long frames put into the pause (_run_paused): a window being made, or what a phone's browser takes for one.
const PAUSE_STALL_MS := 60
## The ring dug round the feet and filled back, 230 frames each, may have this many more: a machine slowed down for some
## seconds put two frames of 10.3 ms against 9.9 into the digging, all the game's parts long in them at once (#1699,
## 2026-12-22; none over in 78 other passes of that day). A freeze of the game comes back with each of the ring's 17
## edits, and no frame of theirs may take a chunk past the budgets (see the verdict). The same for a jump from afar, over
## in some hundred frames (_run_cave_jump). And for the walk while the map streams: a freeze of its own comes with
## every chunk, dozens of times.
const SLOW_SPELL := 3
## Standing on the finished map, a frame takes less than this share of a chunk: what
## runs every frame (animals, fire shadows, the interface) runs all the time, and a
## phone pays ten times as much for it (an animal looking for the ground from the sky
## took 70 % of the frame until 2026-10-21).
const IDLE_SHARE := 20.0
const NIGHT_SHARE := 16.0
## ...but never less than this, in ms: GitHub's runners come in two speeds (a chunk
## 14-17 ms or 21-25 ms) while an idle frame costs about the same on both (0.9-1.0 ms
## on 2026-11-04), so a share of a fast runner's chunk failed main half the time. The
## floors are the slow runner's shares, a third above the frames measured then. The night
## floor was raised on 2026-11-09: the night frame had grown with what came since (the
## packs that hunt at night, fire fear, boats: on CI 1.26-1.76 ms, the night animals 0.4-0.5
## of it against 0.2 by day) and failed main on 1.59 and 1.76 of 1.55. The idle floor was
## raised to 1.8 on 2026-12-03 (audit TEST-103): main failed on 1.51 of 1.44 (a chunk 28.9 ms),
## and an idle frame is ~1.35 ms in CI, so a real growth of a third still fails.
const IDLE_FLOOR := 1.8
const NIGHT_FLOOR := 2.0
## A light frame goes through a little of everything the game holds, so it waits for the memory more than it counts. On a
## shared machine the memory comes nearer and farther by turns, for seconds or for minutes, and then the same frame costs
## 1.5 to 1.8 times as much while a chunk, whose arrays stay in the core's own cache, costs the same: so in 2 of CI's 154
## runs of 2026-12-22 (#1746 failed on 2.58 and 2.55 ms of 2.35 and 1.87) and in half the minutes of a cloud container
## (1.30 and 2.05 ms a frame, a chunk 28.5 in both). So such a frame may also take this share of a walk over things strewn
## about the memory (_light_cost), which grows with it: it took 0.25 to 0.29 of the walk there, near or far. But no more
## than SLOW_MEMORY times its limit, whatever the machine. A frame grown by a half fails near and far; one grown by a
## quarter fails the job `perf`, which sets it against main's on the same machine.
const LIGHT_SHARE := {IDLE: 0.36, NIGHT: 0.4}
const SLOW_MEMORY := 2.0
## How many times an idle scenario is played while it is over its limit: a machine's slow spell of a few seconds failed
## main on 1.84 ms of 1.80 (2026-12-28), a minute after the same code took 1.41 there.
const LIGHT_TRIES := 3
## The things that walk goes over, made one after another; how many it meets, and how far on the next one is.
const STREWN := 40000
const STREWN_MET := 10000
const STREWN_STEP := 7919
const NIGHT := "idle at night by the campfire"
const LANDING := "landing in a cave"
const BACK := "back to the surface"
const MOWING := "mowing"
const DIGGING := "digging with tools"
const RING := "digging"
const RING_FILLED := "filling"
const ACTION := "action button"
const PIT := "stepping out of the pit"
const BENCH := "crafting at a workbench"
const CORD := "crafting materials:cord"
const WORKBENCH := "crafting tools:workbench"
## How many chunks the worst frame of a scenario may take past the budgets, where one chunk is too few: its own one-off
## work is dear, and a machine's stall of some 10-15 ms in that one frame failed the check. A swing of the scythe and
## what it takes up cost 0.5 to 0.8 of a chunk (13-20 ms of 21-27 in 31 runs of CI, 2026-12-22), a dig or a thing taken
## up with the action button 0.4 to 0.55 (14 runs of the same day), an axe made at a workbench 0.4, now and then 0.85 (114
## runs, 2026-12-25), the first cord, which teaches a dozen recipes, up to 1.25 and a workbench made by hand up to 1.0
## (169 runs, 2026-12-26), a step out of the pit, where the craft tab is made anew, up to 0.75 (60 runs of
## the same day). A chunk's work slipping into such a frame still passes this many chunks; cheaper swings, digs
## and pickups would let the room go.
const ROOM := {MOWING: 1.5, ACTION: 1.4, BENCH: 1.4, CORD: 1.8, WORKBENCH: 1.6, PIT: 1.4}
## The frames of a jump from afar that carry its one-off work: LANDING into the cave and
## BACK out of it (see there).
const JUMP_EVENTS := 2
const IDLE := "idle"
## No beast is left so near to the player (world units) for the digging with tools (_run_alone).
const ALONE := 20.0

var main: Node
var chunk_ms := 0.0
## What the scenarios' callables count (a lambda gets its own copy of a local), and
## the game time the running scenario has played: the game paces the cut and the
## jumps by it, and a frame here can be a millisecond or ten.
var moved := 0.0
## The longest frame of building while the game is paused, microseconds.
var paused_worst := 0
var flips := 0
## Things taken up from the ground, and the frames in which it was dug, while a scenario counts them (_on_taken, _on_dug).
var taken := 0
var dug := {}
## What lay in the bag before the mowing, by id (_put_by_finds).
var kit: Array = []
var clock := 0.0
## Each scenario's name, frame times and the budgeted part of each, judged once the
## idle frame of the finished map is known; which frames came just after a jump while
## the screen lagged (see _jump_budget).
var runs: Array = []
## The chunk cost measured just before each idle scenario, by its name (see _chunk_cost).
var unit := {}
## The dearer of the walks just before and just after each idle scenario, by its name (see _light_cost).
var light := {}
## The things _light_cost goes over (made once), and the one it comes to next.
var strewn: Array[Strewn] = []
var strewn_at := 0
## The game's parts of the frame just over, microseconds: the statistics hand them over and let them go
## before a test awaiting the next frame goes on (PerfPanel.on_frame).
var work := {}
## The game's parts of the idle scenarios' frames, microseconds in all, by scenario and part.
var parts_us := {}
## The patch of the test world _chunk_cost builds (made once, see REFERENCE).
var reference: WorldData


## A thing _light_cost goes over.
class Strewn:
	var a := 1
	var b := 2.0


func _initialize() -> void:
	_test_settings()
	main = load("res://scenes/main.tscn").instantiate()
	main.skip_setup = true
	root.add_child(main)
	_run()


## What the parts of _run() share, set as they run.
var w
var home: Vector2i
var start: Vector3
var streamer
var c
var inv
var spot: Vector3i
var stone_before: int
var placed: int
var laid: Array[Vector3i]
var picks: int
var first_dug: Vector3i
var dug_key: Vector2i
var lying: int
var bag
var fire_e: Dictionary
var day: float
var shadows_setting: int
var menu
var room: Array
var hud
var button: float
var square: bool
var level_tall: bool
var cross: bool
var clock_under: bool
var vitals_tall: bool
var log_page
var across: bool


func _run() -> void:
	await _run_loading()
	await _run_chunk_cost()
	await _run_streaming()
	await _run_paused()
	await _run_standing()
	await _run_digging()
	await _run_cut_moving()
	await _run_turning()
	await _run_storm()
	await _run_cave_jump()
	await _run_working()
	await _run_build_mode()
	_run_rested()
	_run_alone()
	_run_falls()
	await _run_far_edit()
	await _run_pickup()
	await _run_surface()
	await _run_mowing()
	await _run_bare_hand()
	_run_chest()
	await _run_crafting()
	_run_chest_moved()
	_run_campfire()
	await _run_night_fire()
	await _run_medium_shadows()
	await _run_quality()
	await _run_phone_ui()
	await _run_toasts()
	_run_statistics()
	_run_journal()
	await _run_report()
	await _run_benchmark()
	await _run_ui_size()
	await _run_defaults()
	await _run_levels()
	_run_map_zoom()
	await _run_hurt()
	_run_threads()
	_run_idle()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	w = null
	streamer = null
	c = null
	inv = null
	bag = null
	menu = null
	hud = null
	log_page = null
	strewn.clear()


func _run_loading() -> void:
	# Loading as in the game: the near chunks, 40 ms a frame; the loading screen says
	# what is being done all the way.
	var told := {}
	while not main.ready_to_play:
		if main.chunks != null:
			told[main.loading_phase()] = true
			Lang.seen(main.loading_phase())
		await process_frame
	# The scenarios swing at the frames' pace, the controls' wait skipped (`_cooldown = 0`),
	# faster than the hands' pace a socket keeps (Requests.paced).
	main.host.link.requests.paced = false
	_check(main.loading_stage == "" and told.size() >= 3 and told.keys().all(func(t: String) -> bool: return t.strip_edges() != ""),
		"the loading screen tells what is being built: %s" % [told.keys()])
	w = main.world
	home = Vector2i((Vector2(main.player.position.x, main.player.position.z) / (CHUNK * CELL)).floor())
	print("worker threads: %s" % ("yes" if TableLock.threads() else "no"))


func _run_chunk_cost() -> void:
	# What a whole chunk costs on this machine (see _chunk_cost).
	chunk_ms = _chunk_cost()
	var t := 0
	print("a chunk costs %.1f ms here" % chunk_ms)

	# The smallest step a job takes must stay far below a chunk, or the budgets
	# cannot be kept: a column, or a tree's shadow, never a phase of the whole chunk.
	# Two passes, the better one counts: a single stall of the machine is not a step.
	var worst_step := 1 << 30
	for pass_ in 2:
		var worst := 0
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var job := ChunkMesher.start(w, (home.x + dx) * CHUNK, (home.y + dz) * CHUNK, CHUNK)
				var plants := Foliage.start(w, (home.x + dx) * CHUNK, (home.y + dz) * CHUNK, CHUNK)
				var done := false
				while not done:
					t = Time.get_ticks_usec()
					done = ChunkMesher.step(job, 1) and Foliage.step(plants, 1)
					worst = maxi(worst, Time.get_ticks_usec() - t)
		worst_step = mini(worst_step, worst)
	print("longest step of a job %.2f ms" % (worst_step / 1000.0))
	_check_time("job step", worst_step / 1000.0 < chunk_ms / 4.0, "a step of a job is under a quarter of a chunk")
	await _settle()


func _run_streaming() -> void:
	# Streaming the chunks around while walking east and west, four seconds each
	# way (the keys, as the game reads them), so the chunks ahead of the player are
	# generated and built as urgent and the caps' home moves.
	start = main.player.position
	await _scenario("streaming while walking", 100000, func(_i: int) -> bool:
		var east := int(clock / 4.0) % 2 == 0
		_key(KEY_D, east)
		_key(KEY_A, not east)
		moved = maxf(moved, main.player.position.distance_to(start))
		return main.chunks.map_done, SLOW_SPELL)
	_key(KEY_D, false)
	_key(KEY_A, false)
	_check(main.chunks.map_done, "the chunks around stream in")
	_check(moved > 4.0, "the player walked while the map streamed (%.1f units away at most)" % moved)


func _run_paused() -> void:
	# While the game is paused (its menu open) the world is built farther round the
	# player, a budgeted step a frame; on going on, the farther chunks stay.
	streamer = main.chunks
	var paused_home: Vector2i = streamer._player_chunk()
	var far_built := func() -> bool:
		for cz in range(paused_home.y - streamer.PAUSE_RANGE, paused_home.y + streamer.PAUSE_RANGE + 1):
			for cx in range(paused_home.x - streamer.PAUSE_RANGE, paused_home.x + streamer.PAUSE_RANGE + 1):
				var k := Vector2i(cx, cz)
				# Far from the screen the plants wait for it (ChunkStreamer.parked): built as they should be.
				if not streamer.chunk_nodes.has(k) or streamer.bare.has(k) and not streamer.parked.has(k):
					return false
		return true
	var far_before: bool = far_built.call()
	paused_worst = 0
	paused = true
	var limit: float = streamer.PAUSE_BUDGET_US / 1000.0 + chunk_ms / 4.0
	var over := 0
	var n := 0
	# By time, not frames: where worker threads build the columns (ChunkWorkers), a headless
	# frame with nothing else to do takes a fraction of a millisecond.
	var until := Time.get_ticks_msec() + 180000
	while Time.get_ticks_msec() < until:
		# Now and then a long frame, as when a window is made: the building of the next one does not grow with it.
		if n % 10 == 5 and n < 200:
			OS.delay_msec(PAUSE_STALL_MS)
		var b0: int = streamer.budget_us
		await process_frame
		n += 1
		paused_worst = maxi(paused_worst, streamer.budget_us - b0)
		if (streamer.budget_us - b0) / 1000.0 > limit:
			over += 1
		if far_built.call():
			break
	paused = false
	await process_frame
	await process_frame
	print("built within %d chunks while paused, %d frames, worst of building %.1f ms, %d over %.1f ms" % [
		streamer.PAUSE_RANGE, n, paused_worst / 1000.0, over, limit])
	_check(not far_before and far_built.call(), "the chunks farther round are built while the game is paused, and stay")
	# In the browser's pass it is some 300 frames, and a slowed-down machine puts a few of them over (SLOW_SPELL). A budget
	# growing with a long frame goes over after most of the twenty, one more piece of a chunk's work by a chunk.
	var most: float = streamer.PAUSE_BUDGET_US / 1000.0 + chunk_ms
	_check_time("paused", over <= 1 + n / STALLS_PER_FRAMES + SLOW_SPELL and paused_worst / 1000.0 < most,
		"building while paused keeps to its budget, after a long frame too (%d frames over %.1f ms, the worst %.1f of %.1f)" % [
			over, limit, paused_worst / 1000.0, most])


func _run_standing() -> void:
	# Standing still on the finished map. The chunks around the player built before it
	# came are built again to keep their jobs (ChunkStreamer.keep_queue) first: part of
	# finishing the map, not of an idle frame. The chunk it is judged by is measured again
	# just before: a shared runner's speed drifts over the minutes of the test, and the
	# idle frame and its unit must be taken on the same machine.
	var kept_from := Time.get_ticks_msec()
	while (not streamer.keep_queue.is_empty() or (streamer.job != null and streamer.job.keep)) and Time.get_ticks_msec() - kept_from < 20000:
		await process_frame
	_check(streamer.keep_queue.is_empty() and not (streamer.job != null and streamer.job.keep), "the chunks around the player keep their jobs once the map is built")
	await _light_scenario(IDLE)


func _run_digging() -> void:
	# Digging a ring around the feet and the ground under the nearest bush, then
	# filling it all back, a cell every tenth frame: each edit remeshes the chunk and
	# its neighbours, and the bush goes.
	var p := Vector3i((main.player.position / CELL).floor())
	var cells: Array[Vector3i] = []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if maxi(absi(dx), absi(dz)) == 2:
				cells.append(Vector3i(p.x + dx, w.surface_y(p.x + dx, p.z + dz) - 1, p.z + dz))
	var bush := Vector3i.ZERO
	for c: Vector3i in w.bushes:
		if bush == Vector3i.ZERO or (c - p).length_squared() < (bush - p).length_squared():
			bush = c
	var bushes_before: int = w.bushes.size()
	_check(bushes_before > 0, "the map has bushes")
	cells.append(bush - Vector3i(0, 1, 0))
	var before: Array[int] = []
	for c in cells:
		before.append(w.get_cell(c.x, c.y, c.z))
	await _scenario(RING, cells.size() * 10 + 60, func(i: int) -> bool:
		if i % 10 == 0 and i / 10 < cells.size():
			var c: Vector3i = cells[i / 10]
			w.set_cell(c.x, c.y, c.z, Mat.AIR)
			main.chunks.on_cell_changed(c)
		return false, SLOW_SPELL)
	await _scenario(RING_FILLED, cells.size() * 10 + 60, func(i: int) -> bool:
		if i % 10 == 0 and i / 10 < cells.size():
			var c: Vector3i = cells[i / 10]
			w.set_cell(c.x, c.y, c.z, before[i / 10])
			main.chunks.on_cell_changed(c)
		return false, SLOW_SPELL)
	_check(main.chunks.dirty_chunks.is_empty() and (main.chunks.job == null or main.chunks.job.keep), "edits are all built")
	_check(w.bushes.size() == bushes_before - 1 and not w.bushes.has(bush), "the bush dug under is gone")


func _run_cut_moving() -> void:
	# The cut moving up and down four times a second, as when walking in and out of
	# a cave: the caps of the chunks around are rebuilt each time.
	var level: int = main.player.level()
	await _scenario("cut changes", 100000, func(_i: int) -> bool:
		main.chunks.manual_level = level - 4 if int(clock / 0.25) % 2 == 0 else -1
		return clock >= 4.0)
	main.chunks.manual_level = -1


func _run_turning() -> void:
	# The camera turned a step and back, then tilted and back, a second each: each turn
	# fits the culling boxes of every chunk shown to the views on the way at once
	# (CameraRig._aim), and narrows them a few chunks a frame once it ends
	# (ChunkStreamer.tighten_boxes, REND-13).
	var turned := [false, false, false, false]
	await _scenario("camera turn", 100000, func(_i: int) -> bool:
		var step := int(clock)
		if step < 4 and not turned[step]:
			turned[step] = true
			if step == 0:
				main.view.turn_by(1)
			elif step == 1:
				main.view.turn_by(-1)
			elif step == 2:
				main.view.tilt_by(-1)
			else:
				main.view.tilt_by(1)
		return clock >= 5.0)
	_check(main.view.is_default(), "the camera is back in its default view after the turns")
	_check(not main.chunks.boxes_loose(), "the culling boxes are narrowed to the view again after a turn")


func _run_storm() -> void:
	# A storm round the player for three seconds: rain, the wind's leaves and the
	# branches it tears off the crowns (Effects' torn leaves search the crowns round).
	var clock_of = main.session.clock
	var weather_was: int = clock_of.weather
	var auto_was: bool = clock_of.weather_auto
	var wind_was: float = clock_of.storm_wind
	for i in clock_of.WEATHERS.size():
		if clock_of.WEATHERS[i].id == "storm":
			clock_of.set_weather(i)
	clock_of.storm_wind = 1.0
	await _scenario("storm", 100000, func(_i: int) -> bool: return clock >= 3.0)
	clock_of.set_weather(weather_was, auto_was)
	clock_of.storm_wind = wind_was


func _run_cave_jump() -> void:
	# Jumping in a cave: the view stays cut at the floor level the whole time. The
	# player lands first, and the automatic cut follows the floor at once. The player
	# is put there from afar, as on coming back to life: the first two frames carry the
	# jump's one-off work (the animals round the new place, the view and the cut moved
	# at once; 8-15 ms past the budgets on a 15-27 ms chunk, 2026-11-13), which took
	# the scenario's one stall and failed main whenever the runner stalled once more.
	# They are let past the frame limit as events, but must stay under a chunk. And a slow
	# spell of the machine takes several frames in a row: the first four took 10-12 ms past
	# the budgets on a chunk of 24, all the game's parts long in them, where the third and
	# the fourth take 3-5 ms as a rule (main after #1760, 2026-12-23; at most two were over
	# in the 157 passes before it).
	main.player.position = ShotPlaces.cave(w, main.player.position)
	main.host.place(main.player.position)
	main.player.body.on_ground = false
	await _scenario(LANDING, 100000, func(_i: int) -> bool:
		return main.player.body.on_ground and clock >= 1.0, JUMP_EVENTS + SLOW_SPELL)
	# Cut, or in layers (the default «Вид в пещере»).
	_check(main.chunks.indoor and (main.chunks.cut_level < w.size_y or main.chunks.layers_on), "the view is cut in the cave")
	var cut: int = main.chunks.cut_level
	var layered: Vector3i = main.chunks.layer_base
	await _scenario("jumping in a cave", 100000, func(_i: int) -> bool:
		main.controls.jump_held = fmod(clock, 0.8) < 0.1
		if main.chunks.cut_level != cut or main.chunks.layer_base != layered:
			flips += 1
		return clock >= 4.0)
	main.controls.jump_held = false
	_check(flips == 0, "jumping in a cave does not move the cut (%d flips)" % flips)


func _run_working() -> void:
	# Working as a player does: a 3x3 floor of stone painted with the brush beside the
	# player, dug out again with the pickaxe a cell every tenth frame, what falls taken
	# up by itself, then digging in front with the action button held.
	c = main.controls
	inv = main.host.player.inventory
	# The first tools of the game (the playtest button gives the best ones, Items.best_kit).
	for id in ["tools:stone_axe", "tools:stone_pickaxe", "tools:wooden_shovel", "tools:wooden_sword", "tools:stone_scythe", "tools:torch"]:
		inv.add(id, 1)
	inv.add("resources:stone", 9)
	# The client's copy of the bag takes the stones at the next flush.
	await process_frame
	# The cave found depends on the chunks loaded by then, so the column two cells east
	# may be its wall (the floor found on it is then above the cut): the first column
	# two cells away whose floor takes a block.
	spot = c.feet() + Vector3i(2, 0, 0)
	for d: Vector3i in [Vector3i(2, 0, 0), Vector3i(-2, 0, 0), Vector3i(0, 0, 2), Vector3i(0, 0, -2),
			Vector3i(2, 0, 2), Vector3i(-2, 0, 2), Vector3i(2, 0, -2), Vector3i(-2, 0, -2)]:
		var s: Vector3i = c.feet() + d
		while s.y < w.size_y - 1 and w.is_solid(s.x, s.y, s.z):
			s.y += 1
		while s.y > 1 and not w.is_solid(s.x, s.y - 1, s.z):
			s.y -= 1
		if main.actions.can_place(main.host.player, s, main.chunks.cut_level):
			spot = s
			break
	var slot0 = inv.slots[0]
	c.select_slot(0)
	_check(slot0 != null and c.held() == slot0[0], "a hotbar slot is the bag's first row")


func _run_build_mode() -> void:
	# A block or a thing to set down there enters the build mode: out of it again.
	main.build.leave()
	await _portrait_hotbar()
	c.put_in_hand("resources:stone")
	c.brush = 2
	stone_before = inv.count("resources:stone")
	placed = c.place_at(spot, Vector3i.UP)
	_check(placed > 0 and inv.count("resources:stone") == stone_before - placed,
		"the brush places blocks from the bag (at %s, feet %s, cut %d)" % [spot, c.feet(), main.chunks.cut_level])
	laid = []
	for cell in Tools.brush_cells(spot, Vector3i.UP, 3):
		if w.get_cell(cell.x, cell.y, cell.z) == Mat.STONE:
			laid.append(cell)
	c.hold("tools:stone_pickaxe")


func _run_rested() -> void:
	# Rested, whatever the jumps and climbs before (which depend on the cave and the
	# trees found) left of the stamina digging costs.
	main.host.player.vitals.stamina = main.host.player.vitals.stamina_cap()


func _run_alone() -> void:
	# Nobody of the caves near: a tap on a cell with a beast on it is a blow at the beast, and the stone under it stays
	# (a salamander by the player, main after #2008, 2026-12-29). They are sent off, as those that wander too far are.
	var life = main.session.wildlife
	for a in life.animals.duplicate():
		if a.pos.distance_to(main.host.player.position) < ALONE:
			life._remove(a)


func _run_falls() -> void:
	# What falls is drawn as the ground it came from is drawn changed (a felled tree's
	# logs as it goes): not while the chunk waits to be rebuilt.
	picks = main.settings.values.pickup
	main.settings.values.pickup = WorldActions.PICKUP_NONE
	first_dug = laid.pop_front()
	dug_key = WorldData.chunk_key(first_dug.x, first_dug.z)
	lying = w.drops.get(dug_key, []).size()


func _run_far_edit() -> void:
	# A far chunk being streamed is set aside for the edit, not waited for
	# (ChunkStreamer.stashed): a felled tree stood for seconds on a phone at a new place.
	# Far, but within the chunks that keep their jobs (KEEP_CHUNKS, audit REND-107).
	var far_key: Vector2i = WorldData.chunk_key(first_dug.x, first_dug.z) \
		+ Vector2i(mini(ChunkStreamer.KEEP_CHUNKS, ChunkStreamer.LOAD_RANGE - 1), 0)
	# Every chunk's plants built, as before optimization row 25: 3 chunks off, past the screen's
	# PLANTS_MARGIN where the player stood, the chunk showed its ground and parked its plants
	# (ChunkStreamer.parked: bare, no kept jobs), and the check below failed main (#1327, #1329).
	# What is tested here is the stash; the parking has its own test (chunk_job_test).
	streamer.set_as_before(true)
	streamer.unload_chunk(far_key)
	streamer.load_home = Vector2i(-1000000, 0)
	var stream_from := Time.get_ticks_msec()
	while not (streamer.job != null and not streamer.job.edit and streamer.job.key == far_key) \
			and Time.get_ticks_msec() - stream_from < 10000:
		await process_frame
	var streaming: bool = streamer.job != null and streamer.job.key == far_key
	streamer.last_stashed = Vector2i(0x7fffffff, 0)
	c.cooldown = 0.0
	c.dig_at(first_dug, Vector3i.UP)
	var held: bool = w.drops.get(dug_key, []).size() > lying and main.props._drops_shown.get(dug_key, 0) == lying
	var patches_before: int = main.chunks.patches
	var kept: bool = main.chunks.kept.has(dug_key)
	# The dug cell's own chunk goes first, before its neighbours (ChunkStreamer.edited).
	var queued: Array = main.chunks.dirty_chunks.keys()
	_check(main.chunks.edited.has(dug_key) and not queued.is_empty() and queued[0] == dug_key,
		"the chunk of a dug cell is rebuilt before the chunks beside it (queue %s, chunk %s)" % [queued, dug_key])
	var set_aside := false
	var waited_from := Time.get_ticks_msec()
	while main.props._rebuilding_near(dug_key) and Time.get_ticks_msec() - waited_from < 10000:
		await process_frame
		# Set aside and maybe taken up again within the frame on a fast machine.
		set_aside = set_aside or streamer.last_stashed == far_key
	# Not finished (it may show its ground already, ChunkStreamer.bare).
	_check(streaming and set_aside and (not streamer.chunk_nodes.has(far_key) or streamer.bare.has(far_key)),
		"an edit sets a chunk being streamed aside instead of waiting for it (streaming %s, set aside %s, built %s, bare %s)"
			% [streaming, set_aside, streamer.chunk_nodes.has(far_key), streamer.bare.has(far_key)])
	await process_frame
	_check(held and main.props._drops_shown.get(dug_key, 0) == w.drops.get(dug_key, []).size(),
		"what is dug is drawn on the ground when the chunk is drawn dug, not before")
	# Things taken up are folded away in the chunk's mesh of things lying, not the whole
	# mesh made again (16-52 ms a pickup on the phone by a busy camp, 2026-11-15).
	var lying_nodes: Array = main.props.drop_nodes.get(dug_key, [])
	var lying_mesh: Object = lying_nodes[-1] if not lying_nodes.is_empty() else null
	var lying_before: int = w.drops.get(dug_key, []).size()
	main.actions.pick_up_near(main.host.player)
	var lying_after: int = w.drops.get(dug_key, []).size()
	var nodes_after: Array = main.props.drop_nodes.get(dug_key, [])
	_check(lying_mesh is MeshInstance3D and lying_after < lying_before and not nodes_after.is_empty()
		and nodes_after[-1] == lying_mesh and main.props._drops_shown.get(dug_key, 0) == lying_after,
		"what is taken up is folded away in the mesh of things lying, not made again (%d -> %d)" % [lying_before, lying_after])
	_check(kept and main.chunks.patches > patches_before,
		"the chunk at the player's feet keeps its jobs and a dig rebuilds only the columns around it")
	# Its ground shows first (ChunkStreamer.bare), its plants after: wait for both.
	while not (streamer.chunk_nodes.has(far_key) and not streamer.bare.has(far_key)) \
			and Time.get_ticks_msec() - waited_from < 20000:
		await process_frame
	_check(streamer.chunk_nodes.has(far_key) and not streamer.bare.has(far_key) and streamer.stashed == null
		and streamer.kept.has(far_key),
		"the chunk set aside is built after the edit, and keeps its jobs (built %s, bare %s, stashed %s, kept %s, %d ms)" % [
			streamer.chunk_nodes.has(far_key), streamer.bare.has(far_key), streamer.stashed != null,
			streamer.kept.has(far_key), Time.get_ticks_msec() - waited_from])
	streamer.set_as_before(false)
	main.settings.values.pickup = picks
	# Each dig is one frame's one-off work, as a thing made is: the columns round the cell
	# rebuilt at once (the chunk at the feet keeps its jobs) and what falls (5-9 ms of the
	# chunks' part past the budgets on CI, 8.4 and 7.5 ms on 2026-11-14, two over the limit
	# 7.2 failed main). The digs are events and must stay under a chunk (see the verdict).
	await _scenario(DIGGING, laid.size() * 10 + 60, func(i: int) -> bool:
		if i % 10 == 0 and i / 10 < laid.size():
			c.cooldown = 0.0
			c.dig_at(laid[i / 10], Vector3i.UP)
		return false, laid.size())


func _run_pickup() -> void:
	# What lies at the feet is taken up a few times a second (Gathering.PICKUP_INTERVAL),
	# by time, not frames: wait for it however fast the frames go here.
	var waited := Time.get_ticks_msec()
	while Time.get_ticks_msec() - waited < 600:
		await process_frame
	var all_dug := true
	for cell in laid:
		all_dug = all_dug and w.get_cell(cell.x, cell.y, cell.z) == Mat.AIR
	_check(all_dug, "the pickaxe digs the stone placed")
	_check(inv.count("resources:stone") >= stone_before - placed + laid.size() - 2, "what is dug beside the player flies into the bag")


func _run_surface() -> void:
	# Back on the surface, where the ground in front is soil. The player is put back from
	# afar, as into the cave, and the frames after the jump carry its one-off work past the
	# budgets as the landing's do (the world, the chunks, the sky and the sun rays moved at
	# once: 9.6 and 7.8 ms on an 18 ms chunk, PR #968's run of 2026-11-28, when the walk had
	# gone far enough for the start's chunks to be unloaded): events, under a chunk.
	main.player.position = start
	main.host.place(main.player.position)
	await _scenario(BACK, 100000, func(_i: int) -> bool:
		return main.player.body.on_ground and clock >= 0.5, JUMP_EVENTS + SLOW_SPELL)


func _run_mowing() -> void:
	# Grass in front cut with the scythe held in the right hand: fibre falls and flies
	# into the bag, dirt shows where the grass was.
	kit = inv.slots.filter(func(x) -> bool: return x != null).map(func(x) -> String: return x[0])
	c.put_in_hand("tools:stone_scythe", 1)
	await _dressed()
	var mown: Dictionary = main.actions.front_work(main.host.player, c.tool_record())
	if mown.has("mow"):
		var fibre: int = inv.count("resources:fiber")
		var first: Vector3i = mown.mow[0]
		c.action_held = true
		# Each thing taken up comes into the bag in one frame, as a thing made does (the
		# server's pickup and the bag's, skills' and knowledge's copies: 2-4 ms past the
		# budgets here, 2026-11-13), and so does the first swing: they may pass the limit,
		# under a chunk (see the verdict).
		taken = 0
		main.actions.taken.connect(_on_taken)
		await _scenario(MOWING, 100000, func(_i: int) -> bool: return clock >= 1.5)
		main.actions.taken.disconnect(_on_taken)
		runs[-1][3] = 1 + taken
		print("mowing: %d things taken up" % taken)
		c.action_held = false
		_check(w.get_cell(first.x, first.y, first.z) == Mat.DIRT and inv.count("resources:fiber") > fibre,
			"the scythe cuts the grass in front into fibre and leaves dirt")
	var dug_before: int = inv.count("resources:stone") + inv.count("resources:dirt")
	c.put_in_hand("tools:wooden_shovel", 0)
	_check(c.active == 0 and c.held() == "tools:wooden_shovel" and c.hands[1] == "tools:stone_scythe", "each hand holds its own tool")
	await _dressed()
	c.action_held = true
	# Each dig and each thing taken up is one frame's one-off work, as in the mowing and the digging above (a dig 4-10 ms
	# past the budgets, a pickup 7-9 on CI). By the frames alone a slow runner allowed too few of them: it plays the two
	# seconds in 400 frames, not in 1000-1900 (three over 13.5 ms failed main on 2026-12-22, a chunk 39 ms). Events, under
	# a chunk (see the verdict).
	taken = 0
	dug.clear()
	main.actions.taken.connect(_on_taken)
	main.actions.cell_changed.connect(_on_dug)
	await _scenario(ACTION, 100000, func(_i: int) -> bool: return clock >= 2.0)
	main.actions.taken.disconnect(_on_taken)
	main.actions.cell_changed.disconnect(_on_dug)
	runs[-1][3] = taken + dug.size()
	print("action button: %d digs, %d things taken up" % [dug.size(), taken])
	c.action_held = false
	_check(inv.count("resources:stone") + inv.count("resources:dirt") > dug_before, "the action button digs in front of the player")
	var hands_saved: Dictionary = c.to_dict()
	c.put_in_hand("", 0)
	c.from_dict(hands_saved)
	_check(c.held() == "tools:wooden_shovel", "the hands are saved with the player")


func _run_bare_hand() -> void:
	# The last of what the hand in use holds leaves the bag: the hand is bare.
	inv.add("resources:sand", 1)
	c.put_in_hand("resources:sand", 1, false)
	inv.remove("resources:sand", inv.count("resources:sand"))
	await process_frame
	_check(c.held() == "" and c.hands[0] == "tools:wooden_shovel", "a hand whose last item is gone is bare")
	c.put_in_hand("tools:wooden_shovel", 0, false)


func _run_chest() -> void:
	# A stack into the chest by the spawn and back, carried by the finger (InventoryWindow._drag_dropped).
	bag = main.hud.bag
	# The bag lists the chests within reach: stand by the spawn's chest.
	var stood_at: Vector3 = main.player.position
	for e: Dictionary in main.placed.things:
		if e.items != null and e.items == main.placed.chest_items:
			main.player.position = main.placed.center(e) + Vector3(0.8, 0, 0)
			main.host.place(main.player.position)
	main.hud.open_chest()
	bag.refresh_state()
	var at: int = inv.slots.find(inv.slots.filter(func(x) -> bool: return x != null and x[0] == "resources:stone")[0])
	var free: int = main.session.placed.chest_items.slots.find(null)
	var stones: int = main.session.placed.chest_items.count("resources:stone") + inv.slots[at][1]
	var chest_at: int = bag.chests.find(bag.chests.filter(func(e) -> bool: return e.items == main.placed.chest_items)[0])
	var mine: Control = bag.slots[at]
	var theirs: Control = bag.chest_grids[chest_at].cells[free]
	bag._drag_dropped(mine, theirs)
	_check(inv.slots[at] == null and main.session.placed.chest_items.count("resources:stone") == stones, "a stack goes into the chest")
	bag._drag_dropped(theirs, mine)
	_check(inv.slots[at] != null and main.session.placed.chest_items.slots[free] == null, "and back into the bag")
	# A tap only picks.
	var bag_before: Array = inv.slots.duplicate(true)
	bag.tap_slot(at)
	bag.tap_slot(free, chest_at)
	_check(inv.slots == bag_before and main.session.placed.chest_items.slots[free] == null, "a second tap picks, it moves nothing")
	# «В хранилище» with its switch on all of the bag leaves the hotbar row, as the lock comes.
	var chest_before: Array = main.session.placed.chest_items.slots.duplicate(true)
	inv.slots[inv.slots.size() - 1] = ["resources:flint", 1]
	main.settings.values.bag_put = bag.BagSwitches.PUT_ALL
	bag.put_in(bag.chests[chest_at])
	main.settings.values.bag_put = bag.BagSwitches.PUT_ONE
	_check(inv.slots.slice(0, inv.HOTBAR) == bag_before.slice(0, inv.HOTBAR) and inv.slots[inv.slots.size() - 1] == null
		and main.session.placed.chest_items.count("resources:flint") > 0, "all the bag past the hotbar row goes into the chest")
	inv.slots = bag_before
	main.session.placed.chest_items.slots = chest_before
	bag.close()
	main.player.position = stood_at
	main.host.place(main.player.position)


## Takes out of the bag what the mowing and the digging gave by chance (seeds, flowers, flint, a feather): with two cells
## free or fewer the workbench made goes into the chest near, as in the game, and what follows looks for it in the bag.
func _put_by_finds() -> void:
	for x in inv.slots.duplicate():
		if x != null and not x[0] in kit and not x[0] in ["resources:fiber", "resources:dirt"]:
			inv.remove(x[0], inv.count(x[0]))


func _run_crafting() -> void:
	# Crafting as a player does, with the jobs cut short: cord and a workbench by hand,
	# the workbench placed in front, a stone axe made at it, with the craft tab open.
	var shop = main.host.workshop
	_put_by_finds()
	inv.add("resources:fiber", 9)
	inv.add("resources:branch", 10)
	inv.add("resources:flint", 1)
	main.hud.toggle_bag()
	bag.show_tab("craft")
	# The tab's first layout is the opening's cost, not the crafting's.
	for k in 2:
		await process_frame
	for id in ["materials:cord", "tools:workbench"]:
		var r := Crafting.get_recipe(id)
		var n: int = shop.start(r, 3 if id == "materials:cord" else 1)
		_check(n > 0, "%s is known and queued" % r.title)
		for j in shop.queue.jobs:
			j.left = 0.05
		# Each thing made may take a frame past the limit: it comes into the bag, teaches
		# the recipes it is in (the cord a dozen, with their kinds' tabs) and the craft tab
		# shows them; the start of the craft takes one more. Two more come some frames later, by
		# the clock: the client is told what was learned (all it knows, looked through anew), and
		# the open tab is made anew for it. On a slow machine each of them is over by itself, but
		# none by a chunk's work (see the verdict). The one frame every scenario may have over
		# stays for a stall of the machine. A craft ends by the clock, so the dearer its frames
		# the fewer they are: some more with the tab open tell a tab dear in every frame.
		await _scenario("crafting " + id, 100000, func(i: int) -> bool:
			return (shop.queue.jobs.is_empty() and i >= 30) or clock >= 2.0, n + 3)
	_check(inv.count("tools:workbench") == 1, "a workbench is made by hand")
	# Out of the pit the action button dug, the player turns until there is room.
	main.player.position = start + Vector3(1.5, 0.0, 1.5)
	main.host.place(main.player.position)
	# Other stations and chests are near there: the open tab is made anew for them, twice (4 to 9 ms of a PC, a campfire the
	# dearest). On a slow machine those frames and a stall beside them may take longer than the limit, so three more are
	# allowed, but none a whole chunk (see the verdict).
	await _scenario(PIT, 100000, func(_i: int) -> bool: return main.player.body.on_ground and clock >= 0.5, 3)
	var put := false
	for facing in ["s", "e", "n", "w", "se", "sw", "ne", "nw"]:
		main.player.facing = facing
		put = put or main.props.put_from_bag("tools:workbench")
	_check(put and shop.stations().has("tools:workbench"), "a workbench placed works as a station")
	var axe := Crafting.get_recipe("tools:stone_axe")
	var axes: int = inv.count("tools:stone_axe")
	_check(shop.start(axe) == 1, "an axe is queued at the workbench")
	for j in shop.queue.jobs:
		j.left = 0.05
	# A few frames in all, and three pieces of one-off work in them: the workbench set down with the start of the craft, the
	# open tab made anew for the new station, the axe made. The tab mostly falls together with one of the others, once in a
	# hundred runs between them. None may take a chunk (see the verdict).
	await _scenario(BENCH, 100000, func(_i: int) -> bool: return shop.queue.jobs.is_empty() or clock >= 2.0, 2)
	_check(inv.count("tools:stone_axe") == axes + 1, "a stone axe is made at the workbench")
	main.hud.toggle_bag()
	var bench: Vector3i = main.session.placed.cell_of("tools:workbench")
	_check(main.world.blocks_body(bench.x, bench.y, bench.z), "a workbench is solid")
	# After the crafting: the things it puts in the bag teach recipes, a longer craft tab.
	await _portrait_palette()


func _run_chest_moved() -> void:
	# The chest by the spawn taken up with a stone in it, and set down again with it.
	main.session.placed.chest_items.add("resources:stone", 1)
	var chest_e := {}
	for e in main.session.placed.things:
		if e.items == main.session.placed.chest_items:
			chest_e = e
	var light_bag: float = inv.weight()
	_check(main.session.placed.take_up(main.host.player, chest_e) and inv.weight() > light_bag + 2.0 and main.session.placed.chest_items == null,
		"the chest is taken up with what it holds")
	var chest_back := false
	for facing in ["s", "e", "n", "w", "se", "sw", "ne", "nw"]:
		main.player.facing = facing
		chest_back = chest_back or main.props.put_from_bag("tools:chest")
	_check(chest_back and main.session.placed.chest_items != null and main.session.placed.chest_items.count("resources:stone") == 1,
		"and set down again with it")


func _run_campfire() -> void:
	# The campfire by the spawn put out (no station then), lit again for a branch, put
	# out and destroyed.
	fire_e = {}
	for e in main.session.placed.things:
		if e.item == "core:campfire":
			fire_e = e


func _run_night_fire() -> void:
	# Standing by the campfire on a moonless night with the fire shadows drawn: the
	# shadows the fire throws from the player, the animals and the trees are drawn every
	# frame.
	day = main.session.clock.time_of_day
	shadows_setting = main.settings.values.shadow_quality
	main.settings.values.shadow_quality = main.settings.SHADOWS_LOW
	main.settings.apply()
	main.session.clock.time_of_day = 0.95
	main.sky.moon_override = 0.0
	main.player.position = main.session.placed.center(fire_e) + Vector3(0.6, 0.0, -1.4)
	main.host.place(main.player.position)
	# Until the chunks stop being built (the earlier scenarios left work queued), so
	# the frames measured hold the fire's work and not the streamer's.
	var quiet := 0
	for i in 3000:
		var b: int = main.chunks.budget_us
		await process_frame
		# A job in the worker threads costs the frame nothing while it is built.
		quiet = quiet + 1 if main.chunks.budget_us == b and main.chunks.job == null else 0
		if quiet >= 30:
			break
	_check(main.fire_shadows.multimesh.visible_instance_count > 0, "the campfire throws shadows at night")


func _run_medium_shadows() -> void:
	# «Качество теней» «среднее»: the nearest fire's real shadow falls from everything
	# (Effects.FIRE_CASTERS), the other lights' stay drawn, and the torch casts none beside it.
	main.settings.values.shadow_quality = main.settings.SHADOWS_MEDIUM
	main.settings.apply()
	await create_timer(0.3).timeout
	var real_fires: Array = main.effects.fires.filter(func(f: Dictionary) -> bool: return f.light.shadow_enabled)
	var light: OmniLight3D = real_fires[0].light if real_fires.size() == 1 else null
	var own: int = light.shadow_caster_mask & PixelView.LAYERS_REACH if light != null else 0
	_check(own != 0 and light.shadow_caster_mask == PixelView.within(main.effects.FIRE_CASTERS, own)
		and main.fire_shadows.enabled and not main.player.torch.shadow_enabled,
		"medium shadows: the fire's real shadow falls from everything it reaches, the rest drawn")
	if light != null:
		await _walk_by_fire(light)
	var kept_at := Time.get_ticks_msec()
	while (not streamer.keep_queue.is_empty() or (streamer.job != null and streamer.job.keep)) and Time.get_ticks_msec() - kept_at < 20000:
		await process_frame
	await _light_scenario(NIGHT)
	main.settings.values.shadow_quality = shadows_setting
	main.settings.apply()


## The player's shadow from the fire `light` is drawn again every frame they walk in it, some 10 times a second while they
## stand (ShadowRefresh.follow, step).
func _walk_by_fire(light: OmniLight3D) -> void:
	var at: Vector3 = main.player.position
	var drawn := [0, 0]
	for walks in 2:
		await process_frame
		for i in 12:
			var was := light.shadow_normal_bias
			main.player.position = at + Vector3(0.2 * (i % 2) * walks, 0.0, 0.0)
			await process_frame
			drawn[walks] += int(light.shadow_normal_bias != was)
	main.player.position = at
	_check(drawn[1] >= 9 and drawn[0] <= 6, "walking by the fire the shadow is drawn every frame, standing now and then: %s of 12" % [drawn])


func _run_quality() -> void:
	# Graphics quality: a preset is matched by its settings, a change by hand is «своё».
	var graphics: Dictionary = main.settings.values.duplicate()
	# Not «Авто» (AutoQuality), which the quality is when it is on.
	main.settings.values.auto_quality = false
	main.settings.values.merge(main.settings.QUALITIES[1], true)
	var preset: int = main.settings.quality()
	main.settings.values.sun_rays = true
	_check(preset == 1 and main.settings.quality() == -1, "a quality preset is matched, a change by hand is its own")
	main.settings.values = graphics
	main.settings.apply()
	# Every option of the windows, and «Тестирование» with all its tabs (MainOptions, SettingsMenu.tabs_of).
	main.settings.set_value("all_settings", true)
	main.settings.testing_unlocked = true
	main.hud.open_settings("settings")
	menu = main.hud.settings_window
	menu.show_section("graphics")
	await process_frame
	var tall: float = menu.panel.get_combined_minimum_size().y
	var first: String = menu.shown_rows[0].name.text
	menu.show_section("game")
	await process_frame
	_check(first == "[quality]" and menu.shown_rows[0].name.text == "[language]"
		and is_equal_approx(menu.panel.get_combined_minimum_size().y, tall),
		"settings sections by tabs, the window as tall on each")
	var wide: float = menu.panel.size.x
	menu.open("test")
	menu.show_section("debug")
	await process_frame
	var test_wide: float = menu.panel.size.x
	menu.show_section("world")
	menu.open("changes")
	await process_frame
	_check(is_equal_approx(test_wide, wide) and is_equal_approx(menu.panel.size.x, wide),
		"the settings, playtest and changes windows are as wide")


func _run_phone_ui() -> void:
	# A narrower phone than the reference one has the same room in its interface, so the
	# windows fit it as well.
	room = []
	for screen in [Vector2(1200, 2608), Vector2(1080, 2400), Vector2(720, 1560)]:
		main.hud.fit(Rect2(Vector2.ZERO, screen), true)
		await process_frame
		room.append(main.hud.size.x)
		room.append(menu.panel.size.x <= main.hud.size.x)
	# On a tall phone the bar shows only when the rows do not fit (the player's playtest tab is
	# longer than such a phone since «All survival» and «Invulnerability»), with every option and with the main ones alone.
	var bars := []
	for every: bool in [true, false]:
		main.settings.set_value("all_settings", every)
		for which in ["settings", "test", "changes"]:
			menu.open(which)
			for sec in menu.tabs_of(which):
				menu.show_section(sec[0])
				await process_frame
				await process_frame
				if menu.scroll.get_v_scroll_bar().visible \
						and menu.list.get_combined_minimum_size().y <= menu.scroll.size.y + 1.0:
					bars.append("%s/%s, every option %s" % [which, sec[0], every])
	_check(bars.is_empty(), "no scroll bar while the rows fit the screen: %s" % [bars])
	# On a phone held sideways the window is lower than the longest tab: only a tab whose
	# own rows do not fit scrolls, a short one (sound, the test server) shows no bar.
	main.hud.fit(Rect2(Vector2.ZERO, Vector2(2608, 1200)), true)
	var wrong := []
	for every: bool in [true, false]:
		main.settings.set_value("all_settings", every)
		var short := 0
		for which in ["settings", "test"]:
			menu.open(which)
			for sec in menu.tabs_of(which):
				menu.show_section(sec[0])
				await process_frame
				await process_frame
				var over: bool = menu.list.get_combined_minimum_size().y > menu.scroll.size.y + 0.5
				var shown: bool = menu.scroll.get_v_scroll_bar().visible
				if shown != over:
					wrong.append("%s/%s, every option %s" % [which, sec[0], every])
				if not shown:
					short += 1
		_check(short > 0, "a tab short enough for such a screen shows no bar, every option %s" % every)
	_check(wrong.is_empty(), "a scroll bar only on a tab whose rows overflow: %s" % [wrong])
	main.settings.testing_unlocked = false
	menu.open("settings")
	menu.show_section("game")
	# The top of a phone held upright: the minimap two buttons square, the level
	# buttons as tall, the camera cross under it, the clock under the hotbar, and the
	# statistics across the top with the rest moved down under them.
	hud = main.hud
	hud.fit(Rect2(Vector2.ZERO, Vector2(1200, 2608)), true)
	await process_frame
	button = hud.stats_button.size.x
	square = is_equal_approx(hud.minimap.size.x, 2 * button + 6) and is_equal_approx(hud.minimap.size.y, 2 * button + 6)
	level_tall = is_equal_approx(hud.level_box.size.y, hud.minimap.size.y) and is_equal_approx(hud.level_box.size.x, button)
	cross = hud.camera_box.get_child_count() == 9 and hud.camera_box.position.y >= hud.minimap.position.y + hud.minimap.size.y
	hud.update_state(true)
	clock_under = hud.clock_panel.position.y >= hud.hotbar.position.y + hud.hotbar.size.y - 2 \
		and is_equal_approx(hud.clock_panel.position.x + hud.clock_panel.size.x, hud.hotbar.position.x + hud.hotbar.size.x)
	vitals_tall = is_equal_approx(hud.vitals.get_combined_minimum_size().y, button)


func _run_toasts() -> void:
	# A long toast wraps before the buttons on the right (made-up texts: not watched).
	Lang.watching = false
	hud.toast("Длинная подсказка, которая никак не помещается в одну строку до кнопок справа")
	await process_frame
	await process_frame
	var toast: Control = hud.toasts.get_child(hud.toasts.get_child_count() - 1)
	var toast_end: float = toast.get_global_rect().end.x
	_check(toast_end <= hud.get_global_transform().origin.x + (hud.level_box.position.x - 6) * hud.scale.x + 0.5,
		"a long toast wraps before the buttons: ends at %d, the level buttons at %d" % [toast_end,
			hud.get_global_transform().origin.x + hud.level_box.position.x * hud.scale.x])
	toast.queue_free()
	# A list of toasts keeps the last three: a fourth comes in and the oldest fades up and
	# away, the list closing up under it.
	# The game may say something of its own meanwhile (the bag grown heavy, CI 2026-11-02):
	# then the list is cleared and the toasts are said again, at most three times.
	var left: Array = []
	for attempt in 3:
		for h in hud.toasts.get_children():
			h.queue_free()
		await process_frame
		for n in 4:
			hud.toast("Подсказка %d" % n)
		var faded := Time.get_ticks_msec()
		while Time.get_ticks_msec() - faded < int((hud.TOAST_FADE + 0.3) * 1000.0):
			await process_frame
		left = hud.toasts.get_children().filter(func(h: Node) -> bool: return not h.is_queued_for_deletion())
		if left.all(func(h: Node) -> bool: return h.get_child(0).get_child(0).text.begins_with("Подсказка")):
			break
	Lang.watching = true
	_check(left.size() == 3 and left[0].get_child(0).get_child(0).text == "Подсказка 1" and hud.toasts.position.y == 0.0
		and left.all(func(h: Control) -> bool: return h.modulate.a == 1.0),
		"a fourth toast pushes the oldest out: %s, the list at %.1f" % [left.map(func(h: Node) -> String: return h.get_child(0).get_child(0).text), hud.toasts.position.y])
	_check(hud.vitals.mouse_filter == Control.MOUSE_FILTER_STOP and hud.clock_panel.mouse_filter == Control.MOUSE_FILTER_STOP,
		"a tap on the state or the clock does not reach the world")


func _run_statistics() -> void:
	# The statistics with their longest lines, two freezes told, do not wrap and stay low.
	hud.perf.reset()
	hud.perf.mark("fire shadow")
	hud.perf.mark("mesh")
	hud.perf.mark("video", "+512 KB")
	hud.perf.add_frame(1.234)
	_check(hud.perf.last_freeze[2] == ["fire shadow", "mesh", "video"] and hud.perf.freeze_marks.get("mesh") == 1,
		"a freeze tells what was marked in the frame before it: %s" % [hud.perf.last_freeze])
	_check(hud.perf.freeze_log.size() == 1 and hud.perf.freeze_log[0][3] == ["fire shadow", "mesh", "video +512 KB"],
		"the freezes' log keeps the marks with what they say: %s" % [hud.perf.freeze_log])
	_check(hud.perf.freeze_log[0][2][0][0] == hud.perf.REST and hud.perf.freeze_log[0].size() == 6 and hud.perf.freeze_log[0][5] == hud.perf.scene,
		"time outside the game's code and the drawing is the browser's, with the draw calls and the scene: %s" % [hud.perf.freeze_log])
	hud.perf.add_frame(0.01)
	_check(hud.perf.usual[0] >= 10.0 and hud.perf.freeze_log.size() == 1,
		"an ordinary frame is averaged, not logged: %s" % [hud.perf.usual])
	# A long frame the page saw is told beside the freeze it overlaps; a newer one waits.
	var page_now := Time.get_ticks_msec()
	hud.perf.long_frames = [[page_now - 600.0, 1200.0, "frame 1100,touchmove 40"], [page_now + 500.0, 80.0, "sound 70"]]
	hud.perf.attach_long_frames()
	_check(hud.perf.freeze_log[0][3].back() == "page 1200 ms: frame 1100,touchmove 40" and hud.perf.long_frames.size() == 1,
		"a long frame of the page is told beside its freeze: %s, left %s" % [hud.perf.freeze_log[0][3], hud.perf.long_frames])
	hud.perf.long_frames.clear()
	# A collection the page tells of frames later is told beside the last freeze, once.
	hud.perf.mark_last_freeze("garbage 93 → 61 MB")
	hud.perf.mark_last_freeze("garbage")
	_check(hud.perf.freeze_log[0][3].back() == "garbage 93 → 61 MB" and hud.perf.freeze_log[0][3].count("garbage") == 0,
		"a late told collection is marked on the last freeze once: %s" % [hud.perf.freeze_log[0][3]])


func _run_journal() -> void:
	# The journal's windows are there only with the player's consent (docs/PRIVACY.md):
	# «Отладка» comes into the settings' «Другое» with «Аналитика», «Подробные данные» with
	# «Помощь в улучшении».
	log_page = hud.settings_menu()
	main.settings.analytics = false
	main.settings.improve = false
	_check(_diag_buttons(log_page).is_empty(), "no consent, no «Отладка» in «Другое»: %s" % [_diag_buttons(log_page)])
	main.settings.analytics = true
	_check(_diag_buttons(log_page) == ["[analytics]"], "with «Аналитика» «Другое» opens its window: %s" % [_diag_buttons(log_page)])
	main.settings.improve = true
	_check(_diag_buttons(log_page) == ["[analytics]", "[detailed_data]"],
		"with «Помощь в улучшении» the details' window too: %s" % [_diag_buttons(log_page)])
	# «Аналитика» → «Фризы»: the ordinary frame first, then each band of length, the worst first.
	hud.perf.freeze_log.append([10.0, 250.0, [], [], 1])
	hud.perf.freeze_log.append([11.0, 70.0, [], [], 1])
	log_page.sections["analytics"] = "freezes"
	hud.open_settings("analytics")
	_check(log_page.list.get_child(0).text.begins_with("Usual frame") and log_page.list.get_child_count() == 1 + 3 + 3
		and log_page.clear.visible, "the freezes' tab opens with the ordinary frame, a strip a band and every freeze kept")
	_check(main.freeze_log.lines("critical").size() == 2 and main.freeze_log.lines("big").size() == 0
		and main.freeze_log.lines("small").size() == 1 and log_page.tab_buttons.freezes.text == "Фризы 3",
		"the freezes are split by their length and counted on the tab: %s" % log_page.tab_buttons.freezes.text)
	_check(log_page.list.get_child(2).text.begins_with("0:10  250 ms"), "the critical band starts with the freeze of 250 ms")
	# «Подробные данные»: what a playtest report needs for the moment to be played again: the
	# build, the world, the place, the camera, the time, the weather, the light, the settings,
	# the device, the frame, the start (its steps, the mods' records, read and loaded), the
	# starts before and the server (the requests through it).
	# A player's action to tell (the pickup's, every half second, is not told).
	main.net.request("gesture", ["wave"])
	log_page.sections["details"] = "place"
	log_page.open("details")
	var report: String = log_page.shown_text
	_check(report.begins_with("# Cloeverden ") and report.contains("full report") and report.contains("## Place\nWorld: ")
		and report.contains("Mods on:\ncore ") and report.contains("Weather: ")
		and report.contains("mod data ") and report.contains("(%d records: read " % Content.record_count())
		and report.contains("scripts ") and report.contains(", world ") and report.contains("Earlier starts:")
		and report.contains("Server: in the game (loop), requests ") and main.net.requests > 0
		and report.contains("## Journal\n") and report.contains(" D* act: "), "the full report tells the moment: %s" % report.left(3000))
	# Internal text: English whatever the game's language (here Russian), no keys, no Cyrillic,
	# up to the journal: it quotes the messages as the player saw them, and the marks hold
	# the player's own words.
	var cyrillic := RegEx.create_from_string("[\\x{0400}-\\x{04FF}]")
	var russian := []
	for line: String in report.get_slice("## Journal\n", 0).split("\n"):
		if cyrillic.search(line) != null:
			russian.append(line)
	_check(russian.is_empty() and report.contains(", %s, " % main.clock.SEASON_IDS[main.clock.season])
		and report.contains("Weather: %s" % main.clock.WEATHERS[main.clock.weather].id),
		"the full report is in English in a Russian game: %s" % [russian])
	# «Аналитика» alone is anonymous: no world, no place, no server's address, no actions.
	log_page.open("analytics")
	var anon: String = log_page.shown_text
	_check(not anon.contains("World: ") and not anon.contains("Player: x") and not anon.contains(" act: ")
		and anon.contains("## System\n") and anon.contains("## Last run\n"), "the analytics tell nothing of the player")
	# Its tabs split it: Место the world's lines; «Скопировать вкладку» takes only the tab shown.
	log_page.open("details")
	log_page.show_section("place")
	var place_lines := []
	for line_label in log_page.list.get_children():
		place_lines.append(line_label.text)
	log_page.show_section("mods")
	log_page.copy_tab.pressed.emit()
	_check(log_page.tab_buttons.size() == 6 and place_lines.size() == 7 and place_lines[0].begins_with("World: ")
		and log_page.copy_row.visible and not log_page.copy.visible and log_page.tab_text.begins_with("# Cloeverden ") and log_page.tab_text.contains("\n\n## Mods\nMods on:\ncore ")
		and not log_page.tab_text.contains("World: ") and log_page.copy_tab.text == "[copied]",
		"the details' tabs split them, «Скопировать вкладку» copies the tab shown: %s" % [place_lines])


func _run_report() -> void:
	# «Сообщить о проблеме»: the moment marked in the journal with the player's words.
	log_page.show_section("reports")
	log_page.mark_field.text = "the tree did not fall"
	log_page.mark.pressed.emit()
	await process_frame
	_check(log_page.diag.text("reports").contains("report: the player marked a problem: \"the tree did not fall\" · at x "),
		"«Сообщить о проблеме» marks the moment: %s" % log_page.diag.text("reports"))
	log_page.close()
	hud.perf.freeze_log.resize(1)
	hud.perf.last_freeze = [1234.0, [["drawing", 1200.0], ["animals", 20.0], ["sky", 9.0]], ["fire shadow", "mesh"]]
	hud.perf.worst_freeze = [2345.0, [["drawing", 2300.0], ["camera", 40.0], ["sky", 5.0]]]
	hud.perf.freeze_marks = {"fire shadow": 123, "figure": 45, "save": 12, "nothing": 8}
	hud.toggle_stats()
	await process_frame
	await process_frame
	hud.perf.refresh()
	await process_frame
	var stats := Rect2(hud.perf.position, hud.perf.size)
	across = stats.end.x <= hud.size.x and hud.top_row.position.y >= stats.end.y \
		and hud.perf.size.x >= hud.size.x - 2 * hud.MARGIN - 1
	var stats_lines: int = hud.perf.summary(true).split("\n").size()
	_check(hud.perf.text_label.get_line_count() == stats_lines and stats.size.y <= 110.0,
		"the statistics fit an upright phone unwrapped and low: %d lines of %d, %d px tall" % [
			hud.perf.text_label.get_line_count(), stats_lines, stats.size.y])
	hud.toggle_stats()
	hud.perf.reset()


## «Другое» → «Бенчмарк»: a few cases timed where the player stands, all put back after,
## the report in English on its tab of «Аналитика», at the end of «Скопировать всё».
func _run_benchmark() -> void:
	var bench = main.benchmark
	# A case's line; without worker threads the short waits below run out before the world is built, and the line says so.
	var timed := func(text: String, what: String) -> bool:
		return RegEx.create_from_string("\\n%s( \\(timed with \\d+ chunks and \\d+ paints left to build\\))?: " % what).search(text) != null
	var s = main.settings
	# The player's own, set aside for the run: the report tells its picture and its quality as the game comes.
	var pixel: int = s.values.pixel_scale
	var limit: int = s.values.fps_limit
	s.values.pixel_scale = 4
	s.values.fps_limit = s.FPS_LIMITS.find(60)
	s.no_hunger = true
	s.apply()
	var values: Dictionary = s.values.duplicate(true)
	var at: Vector3 = main.player.position
	var auto: bool = main.host.session.clock.weather_auto
	var boost: float = s.time_boost
	var turn: int = main.view.turn_steps
	bench.stay = true
	# The base timed again as the run goes (BenchPlans._with_agains): the first time, by its name.
	bench._cheats = s.may_cheat()
	var again := ""
	for c: Dictionary in bench._plan():
		if c.group == "base" and again == "":
			again = c.name
	bench._notes = []
	bench.only = ["here, day", "rain", "trees", "vsync off", "pause menu", again, "preset low"]
	bench.measure_ms = 400
	bench.settle_ms = 100
	bench.built_most_ms = 1000
	bench.place_built_most_ms = 2000
	# Started from «Другое» (with the consent of «Аналитика») where every option shows, on a second tap; no tab of it
	# in «Аналитика» before a run.
	var starts := func() -> Array:
		return log_page.section_rows("other").filter(func(r: Variant) -> bool: return r is Dictionary and r.get("action", "") == "[benchmark_open]")
	_check(starts.call().is_empty(), "the benchmark is no main option")
	s.set_value("all_settings", true)
	var run: Array = starts.call()
	s.set_value("all_settings", false)
	var tab: bool = log_page.tabs_of("analytics").any(func(t: Array) -> bool: return t[0] == "bench")
	_check(run.size() == 1 and run[0].get("leads", false) and not tab,
		"«Другое» leads to the benchmark's page, «Аналитика» has its tab only after a run")
	run[0].do.call()
	var page = log_page._bench_page
	bench.pick("weather", true)
	page.fill()
	_check(log_page.page == "bench" and log_page.choices.rows.size() == bench.KINDS.size() * 2 and not page.start.disabled,
		"the page has a switch for each run and the button that starts those turned on")
	bench._kinds = ["graphics", "weather"]
	await bench.start()
	await process_frame
	var report: String = bench.text()
	var cyrillic := RegEx.create_from_string("[\\x{0400}-\\x{04FF}]")
	_check(bench.steps == 7 and again != "" and report.begins_with("Run ") and report.contains(" (graphics, weather), ")
		and report.contains("\nBase (here, day): ") and report.contains("### Weather\nOne weather each, where the player stood, by day.") and timed.call(report, "rain") and timed.call(report, "preset low")
		and report.contains("### Hidden parts\n") and timed.call(report, "trees")
		and report.contains("### Drawing\n") and timed.call(report, "vsync off")
		and report.contains("### Menu open\n") and timed.call(report, "pause menu")
		and report.contains("Base timed last (%s): " % again) and cyrillic.search(report) == null,
		"the benchmark times each case and reports it in English: %s" % report.left(2000))
	_check(report.contains(", pixel ×1.0, quality high, shadows high, ") and report.contains("pixel_scale 4")
		and report.contains("no_hunger true"), "the run plays with the settings as the game comes: %s" % report.left(900))
	_check(s.values.recursive_equal(values, 2) and s.no_hunger and Engine.max_fps == 60 and s.time_boost == boost and main.host.session.clock.weather_auto == auto
		and main.player.position.distance_to(at) < 1.0 and hud.visible and main.render_toggles.hidden.is_empty()
		and posmod(main.view.turn_steps, main.view.TURNS) == posmod(turn, main.view.TURNS) and not bench.running
		and not main.chunks.hold and not main.chunks.steady,
		"and puts the settings, the clock, the picture, the world and the player back as they were")
	s.values.pixel_scale = pixel
	s.values.fps_limit = limit
	s.no_hunger = false
	s.apply()
	_check(log_page.visible and log_page.page == "analytics" and log_page.sections.analytics == "bench"
		and log_page.tab_buttons.has("bench") and log_page.tab_buttons.bench.text == "Бенчмарк"
		and log_page.tab_buttons.system.text == "" and log_page.tab_buttons.system.icon != null
		and log_page.tab_text.ends_with("\n\n## Benchmark\n" + report) and log_page.shown_text.begins_with("# Cloeverden ")
		and log_page.shown_text.contains("## System\n") and log_page.shown_text.ends_with("## Benchmark\n" + report),
		"the run ends on its tab of «Аналитика» (named, the others pictures), «Скопировать всё» with the device's lines")
	log_page.go_back()
	_check(log_page.page == "bench", "«Назад» goes to the benchmark's page, where it ran")
	log_page.go_back()
	_check(log_page.page == "settings" and log_page.sections.settings == "other", "and from it to «Другое»")
	await _bench_turns(bench)
	bench.stay = false
	bench.only = []
	hud.close_windows()
	await process_frame
	await _bench_light(bench)


## The quick check hides a part of the picture by turns (Benchmark._by_turns): the frames without it are set against those
## with it of the same case, the processor's speed is told, and all is shown again after.
func _bench_turns(bench) -> void:
	bench.only = ["here, day", "trees", "tree shadows"]
	bench.measure_ms = 400
	var kinds: Array = bench.kinds()
	await bench.run([bench.Quick.KIND])
	while bench.running:
		await process_frame
	bench._kinds = kinds
	var report: String = bench.text()
	var turned := RegEx.create_from_string("\\nBy turns, against its frames with it: (≈ )?[+-]\\d+\\.\\d( ±\\d+\\.\\d)? ms").search_all(report).size()
	_check(bench.steps == 3 and turned == 2 and report.contains(" · processor ") and report.contains("; by turns without tree")
		and main.render_toggles.hidden.is_empty() and main.render_toggles._nodes.is_empty(),
		"the quick check hides a part by turns, %d told, and shows it again: %s" % [turned, report.left(2400)])


## The light the later cases hold is in the bag before the windows' case fills it with one of every thing: the bag back to
## its own slots stays full, and a torch asked for then found no room (a phone's browser, 2026-12-24: seven cases left out).
func _bench_light(bench) -> void:
	var inv = main.host.player.inventory
	var slots: Array = inv.slots.duplicate(true)
	var hands: Array = main.controls.hands.duplicate()
	await bench._windows_ready()
	var grown: int = main.character.inventory.slots.size()
	bench._windows_undone()
	var from := Time.get_ticks_msec()
	while main.character.inventory.slots.size() == grown and Time.get_ticks_msec() - from < 3000:
		await process_frame
	var free: int = main.character.inventory.slots.count(null)
	await bench._hold(bench.HELD_LIGHT)
	_check(grown > slots.size() and free == 0 and bench.HELD_LIGHT in main.character.lights_held(),
		"a torch is held after the windows' case: %d slots grown, %d free after, held %s" % [grown, free, main.character.lights_held()])
	bench._undo({})
	_check(main.controls.hands == hands, "and the hands are as they were: %s" % [main.controls.hands])
	inv.slots.assign(slots)
	inv.changed.emit()
	await process_frame


func _run_ui_size() -> void:
	# The interface size leaves the touch controls as they are, on the phone of _run_phone_ui
	# (laid out again: the benchmark's pixel sizes lay the HUD out for the real window).
	hud.fit(Rect2(Vector2.ZERO, Vector2(1200, 2608)), true)
	var stick_at: Vector2 = hud.stick.get_global_transform().get_scale()
	hud.ui_size = 4
	hud.fit(Rect2(Vector2.ZERO, Vector2(1200, 2608)), true)
	var stick_big: Vector2 = hud.stick.get_global_transform().get_scale()
	hud.ui_size = main.settings.values.ui_size
	_check(stick_at.is_equal_approx(stick_big), "the interface size does not change the controls': %s %s" % [stick_at, stick_big])
	_check(square and level_tall and cross and clock_under and vitals_tall and across,
		"HUD top: minimap %s, level %s, cross %s, clock %s, state %s, statistics %s" % [square, level_tall, cross,
			clock_under, vitals_tall, across])
	# The minimap one or three buttons square; the level buttons as tall as a large one,
	# the camera cross under them and on the screen beside a small one; hidden, the
	# minimap and the toasts take their room.
	var corner := []
	for k in [0, 2]:
		main.settings.set_value("minimap_size", k)
		var side: float = (k + 1) * button + k * 6
		var cross_box := Rect2(hud.camera_box.position, hud.camera_box.size)
		corner.append(is_equal_approx(hud.minimap.size.x, side) and cross_box.end.x <= hud.size.x
			and cross_box.position.y >= maxf(hud.minimap.position.y + hud.minimap.size.y, hud.level_shown().get_rect().end.y if k == 0 else 0.0)
			and (k == 0 or is_equal_approx(hud.level_box.size.y, side)))
	main.settings.set_value("level_buttons", false)
	main.settings.set_value("camera_buttons", false)
	# (Still laid out for the largest interface: beside the large minimap the toasts are drawn smaller.)
	corner.append(not hud.level_box.visible and hud.cross_shown() == null and hud.toasts.scale.x < 1.0
		and is_equal_approx(hud.toast_room * hud.toasts.scale.x, minf(hud.top_row.position.x, hud.minimap.position.x) - 6 - hud.MARGIN))
	main.settings.reset()
	corner.append(hud.level_shown() == hud.level_fold and hud.cross_shown() == hud.camera_fold and is_equal_approx(hud.minimap.size.x, 2 * button + 6))
	# Folded, the cross is one button under the minimap and the photo mode's right of it, its right edge
	# on the map's (users 2026-12-19, 2026-12-21); a tap opens the cross, the photo mode in its corner.
	var map_right: float = hud.minimap.position.x + hud.minimap.size.x
	corner.append(hud.photo_side.visible and is_equal_approx(hud.photo_side.position.x + hud.photo_side.size.x, map_right)
		and is_equal_approx(hud.camera_fold.position.x + hud.camera_fold.size.x + 2, hud.photo_side.position.x)
		and is_equal_approx(hud.camera_fold.position.y, hud.photo_side.position.y)
		and hud.camera_fold.position.y >= hud.minimap.position.y + hud.minimap.size.y)
	hud.open_cross()
	corner.append(hud.cross_shown() == hud.camera_box and not hud.photo_side.visible and hud.photo_cross.is_visible_in_tree())
	# The photo mode's button hidden: the cross keeps its shape, the folded one stands on the map's edge.
	main.settings.set_value("photo_button", false)
	corner.append(hud.photo_cross.modulate.a == 0.0 and hud.photo_cross.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and is_equal_approx(hud.camera_box.size.x, hud.minimap.size.x) and is_equal_approx(hud.camera_fold.position.x + hud.camera_fold.size.x, map_right))
	main.settings.reset()
	# The level column folded: one button left of the minimap, a tap opens the column.
	main.settings.set_level_column(1)
	corner.append(hud.level_shown() == hud.level_fold and is_equal_approx(hud.level_fold.position.x + hud.level_fold.size.x + 6, hud.minimap.position.x))
	hud.open_level()
	corner.append(hud.level_shown() == hud.level_box)
	main.settings.reset()
	# Opened, both fold back CROSS_OPEN seconds later (the count took one frame per STATE_EVERY
	# pass and kept them open ~6× longer, 2026-12-21).
	hud.open_cross()
	hud.open_level()
	var fold_at := Time.get_ticks_msec() + int(hud.CROSS_OPEN * 1000.0) + 700
	while Time.get_ticks_msec() < fold_at:
		await process_frame
	corner.append(hud.cross_shown() == hud.camera_fold and hud.level_shown() == hud.level_fold)
	_check(not false in corner, "minimap sizes and hidden level and camera buttons: %s" % [corner])
	# The camera's middle keeps its size whatever its text; a tap just off a button is
	# not one on the world, one further off is.
	var middle: Vector2 = hud.camera_reset.size
	hud.camera_label.text = "315°\n+2"
	await process_frame
	var steady: bool = hud.camera_reset.size == middle and hud.camera_reset.get_combined_minimum_size() == middle \
		and hud.camera_label.get_combined_minimum_size().x + 8 <= middle.x \
		and is_equal_approx(hud.camera_box.size.x, hud.minimap.size.x)
	var menu_box: Rect2 = hud.menu_button.get_global_rect()
	var near: Vector2 = menu_box.position + Vector2(-4, menu_box.size.y * 0.5) * hud.scale.x
	var level_box: Rect2 = hud.level_box.get_global_rect()
	var far: Vector2 = Vector2(level_box.position.x - 20 * hud.scale.x, level_box.get_center().y)
	_check(steady and hud.covers(near) and not hud.covers(far) and not hud.covers(hud.get_global_rect().get_center()),
		"the camera's middle keeps its size %s; safe zone round the buttons: near %s, far %s" % [steady,
			hud.covers(near), hud.covers(far)])
	hud.camera_text = ""
	main.view.layout_ui(main.view.safe_rect)
	_check(room[0] == room[2] and room[0] == room[4] and room[1] and room[3] and room[5],
		"every phone's interface is as wide as the reference phone's, the windows fit: %s" % [room])


func _run_defaults() -> void:
	# «По умолчанию» asks first, then puts the settings back, but for which of them show (MainOptions).
	menu.open("settings")
	menu.show_section("game")
	main.settings.set_value("all_settings", true)
	main.settings.set_value("shake", false)
	menu.defaults_button.pressed.emit()
	# Asking, the button turns red and keeps its text.
	var asked: bool = main.settings.values.shake == false and menu.defaults_button.text == "[defaults]" \
		and menu.defaults_button.has_theme_stylebox_override("normal")
	menu.defaults_button.pressed.emit()
	_check(asked and main.settings.values.shake == true and not menu.defaults_button.has_theme_stylebox_override("normal"),
		"«По умолчанию» asks (red), then resets the settings")
	_check(main.settings.values.all_settings and menu.section_rows("game").size() > 20, "every option still shows after it")
	main.settings.set_value("all_settings", false)
	# Stepping through a row's values never moves the rows (a long value is cut).
	menu.open("test")
	menu.show_section("world")
	await process_frame
	var row_at: Vector2 = menu.shown_rows[0].name.global_position
	var still := true
	for k in menu.shown_rows[1].values.size():
		menu.choices.step(1, 1)
		await process_frame
		still = still and menu.shown_rows[0].name.global_position == row_at
	_check(still, "the rows stay put while values change")
	menu.close()


func _run_levels() -> void:
	# The level buttons look a few levels down from the player's, no further.
	for i in 10:
		streamer.shift_cut(-1)
	_check(streamer.manual_level == maxi(1, main.player.level() - streamer.VIEW_REACH),
		"the view is cut no deeper than a few levels below the player")
	main.settings.free_view = true
	streamer.shift_cut(-1)
	_check(streamer.manual_level == maxi(1, main.player.level() - streamer.VIEW_REACH - 1),
		"the playtest switch lets the view go deeper")
	main.settings.free_view = false
	streamer.reset_view_level()
	# Up to the top of the reach the view stays there, not back at the player's level.
	for i in 2 * streamer.VIEW_REACH + 4:
		streamer.shift_cut(1)
	var top: int = streamer.view_range().y
	_check(streamer.manual_level == (top if top < main.world.size_y - 1 else -1),
		"the level button up stops at the top of the reach: %d of %d" % [streamer.manual_level, top])
	streamer.reset_view_level()
	# In the build mode the level buttons step by floors as tall as the shape drawn, and the
	# cut leaves natural ground whole (ChunkStreamer.build_floor, the user's picks 2026-11-27).
	main.build.on = true
	main.build.set_height(4)
	await process_frame
	# Entering it cuts nothing: all floors show until a level button is pressed.
	var enter_cut: int = streamer.build_cut
	# The first press down shows the player's floor: its floor and one row of walls.
	streamer.shift_cut(-1)
	await process_frame
	var own_cut: int = streamer.build_cut
	streamer.shift_cut(1)
	await process_frame
	var floor_cut: int = streamer.build_cut
	var floors_ok: bool = enter_cut == -1 and own_cut == streamer.ground_level and streamer.build_floor == 1 \
		and floor_cut == streamer.ground_level + main.build.height \
		and streamer.cut_level >= main.world.size_y and not streamer.layers_on and streamer.top_level() == floor_cut
	main.build.on = false
	await process_frame
	_check(floors_ok and streamer.build_floor == 0 and streamer.build_cut == -1,
		"the build mode's level buttons cut the floors over what is built, the cut goes on leaving it (%d, %d)" % [own_cut, floor_cut])


func _run_map_zoom() -> void:
	# The map's zoom buttons are dimmed at the ends of the zoom.
	var map = main.hud.map_view
	var zoom_was: int = map.zoom_index
	map.zoom_by(100)
	var top_dim: bool = map.plus.disabled and not map.minus.disabled
	map.zoom_by(-100)
	_check(top_dim and map.minus.disabled and not map.plus.disabled, "the zoom buttons are dimmed at the ends")
	map.zoom_by(zoom_was)


func _run_hurt() -> void:
	# A hurt reddens the screen's edges and puts its number over the player's head.
	var feedback = main.hud.feedback
	var health: float = main.host.player.vitals.health
	main.host.player.vitals.health -= 10.0
	await process_frame
	await process_frame
	_check(feedback.frame > 0.0 and feedback.frame_color == feedback.KINDS.hurt[0]
		and feedback.floats.size() > 0, "a hurt shows the red frame and its number")
	main.host.player.vitals.health = health
	main.session.clock.time_of_day = day
	main.sky.moon_override = -1.0
	main.session.placed.put_out(fire_e)
	inv.add("resources:branch", 1)
	var branches: int = inv.count("resources:branch")
	_check(not fire_e.lit and not main.session.placed.stations_near(main.session.placed.center(fire_e), 3.0).has("core:campfire"),
		"a campfire put out is no station")
	_check(main.session.placed.light(main.host.player, fire_e) and fire_e.lit and inv.count("resources:branch") == branches - 1, "it is lit again for a branch")
	main.session.placed.put_out(fire_e)
	_check(main.session.placed.destroy(fire_e) and not main.session.placed.things.has(fire_e), "a campfire put out is destroyed without a trace")


## The run was the one asked for: with worker threads the chunks were built in them, without (`--no-threads`, the
## browser's path) nothing was given to one.
func _run_threads() -> void:
	var tasks: int = main.chunks.workers.started
	if TableLock.threads():
		_check(main.chunks.threads and tasks > 0, "the chunks were built in worker threads (%d tasks)" % tasks)
	else:
		_check(not main.chunks.threads and tasks == 0 and not main.gen.threads and not SaveWriter.can_thread()
			and not Journal.can_thread(), "without worker threads no chunk, terrain, save or log line is made in one (%d tasks)" % tasks)


func _run_idle() -> void:
	# An idle frame of the finished map is the engine's own share: it grows with the
	# chunks on the map and the machine, not with the game's work.
	var idle_ms := 0.0
	for r in runs:
		if r[0] == IDLE:
			idle_ms = _mean(r[1])
	# A chunk on the screen with no ground yet raises the budget (ChunkStreamer.lagging),
	# and more so for a few seconds after a jump (see _jump_budget).
	var step_limit: float = (maxi(ChunkStreamer.EDIT_BUDGET_US, ChunkStreamer.LAG_BUDGET_US) + ChunkStreamer.CAP_BUDGET_US) / 1000.0 + 0.25 * chunk_ms
	var jump_limit: float = (ChunkStreamer.JUMP_BUDGET_US + ChunkStreamer.CAP_BUDGET_US) / 1000.0 + 0.25 * chunk_ms
	var free_limit: float = idle_ms + 2.0 + 0.25 * chunk_ms
	print("a frame may spend %.1f ms in the budgeted loops (%.1f just after a jump while the screen lags) and %.1f ms outside them (an idle frame is %.1f ms)" % [
		step_limit, jump_limit, free_limit, idle_ms])
	for r in runs:
		if r[0] == IDLE or r[0] == NIGHT:
			# At night the fire's light, its sparks and the night sounds come on top of an
			# idle frame: a share of a chunk more. The median frame: what runs every frame
			# moves it, a stall of the machine in a few of them does not.
			var share: float = IDLE_SHARE if r[0] == IDLE else NIGHT_SHARE
			var outside: float = _median_outside(r[1], r[2])
			var limit := _light_limit(r[0])
			print("%s: %.2f ms a frame past the budgets (limit %.2f, a chunk %.1f ms and a walk over the memory %.1f just then); the game's parts: %s" % [
				r[0], outside, limit, unit[r[0]], light[r[0]], _parts_text(parts_us.get(r[0], {}), r[1].size())])
			_check_time("%s, median" % r[0], outside < limit, "%s: a frame takes under 1/%d of a chunk (or the floor, or its share of a walk over the memory) past the budgets (%.2f ms of %.2f)" % [
				r[0], share, outside, limit])
	for r in runs:
		var frames: PackedFloat32Array = r[1]
		var steps: PackedFloat32Array = r[2]
		var jumped: PackedByteArray = r[5]
		var worst := 0.0
		var worst_in := 0.0
		var worst_free := 0.0
		var over_step := 0
		var over_free := 0
		var after_jump := 0
		for i in frames.size():
			worst = maxf(worst, frames[i])
			worst_in = maxf(worst_in, steps[i])
			worst_free = maxf(worst_free, frames[i] - steps[i])
			after_jump += jumped[i]
			if steps[i] > (jump_limit if jumped[i] == 1 else step_limit):
				over_step += 1
			if frames[i] - steps[i] > free_limit:
				over_free += 1
				print("%s: frame %d took %.1f ms past the budgets; the game's parts: %s" % [
					r[0], i, frames[i] - steps[i], r[4].get(i, "?")])
		print("%s: %d frames, average %.1f ms, worst %.1f ms; worst budgeted %.1f ms (%d over%s), worst outside %.1f ms (%d over)" % [
			r[0], frames.size(), _mean(frames), worst, worst_in, over_step,
			", %d just after a jump" % after_jump if after_jump > 0 else "", worst_free, over_free])
		var stalls: int = 1 + frames.size() / STALLS_PER_FRAMES + r[3]
		_check_time("%s, budgeted" % r[0], over_step <= stalls, "%s keeps the budgeted loops under %.1f ms%s" % [r[0], step_limit,
			" (%.1f just after a jump)" % jump_limit if after_jump > 0 else ""])
		_check_time("%s, rest" % r[0], over_free <= stalls, "%s keeps the rest of a frame under %.1f ms" % [r[0], free_limit])
		if r[0] in [RING, RING_FILLED, LANDING, BACK, MOWING, DIGGING, ACTION, PIT, BENCH, CORD, WORKBENCH]:
			# Their one-off frames (events) pass the limit, but never by a chunk.
			var most: float = chunk_ms * float(ROOM.get(r[0], 1.0))
			_check_time("%s, worst" % r[0], worst_free < most, "%s: no frame takes a chunk past the budgets (%.1f ms of %.1f)" % [
				r[0], worst_free, most])
	_check(Lang.missed.is_empty(), "every text shown has its Russian: %s" % [Lang.missed])
	_finish()


## A check of what the frames took, named by `key`. The machine can fail it as well as the code, so where nothing but such
## checks failed tests/run_all.sh plays the whole test once more and fails on the keys that failed both times.
func _check_time(key: String, cond: bool, what: String) -> void:
	_check(cond, "[time: %s] %s" % [key, what])


## A scenario of frames with nothing to do, and beside it what it is judged by: the machine changes over the minutes of
## the test, and in the middle of a scenario too, so the walk is taken on both sides of it. Over its limit it is played
## again, LIGHT_TRIES times in all, and the last one is judged: a slow spell passes, a frame grown dearer stays so.
func _light_scenario(what: String) -> void:
	for i in LIGHT_TRIES:
		unit[what] = _chunk_cost()
		var before := _light_cost()
		await _settle()
		await _scenario(what, 120, func(_i: int) -> bool: return false)
		light[what] = maxf(before, _light_cost())
		var outside: float = _median_outside(runs[-1][1], runs[-1][2])
		if outside < _light_limit(what) or i == LIGHT_TRIES - 1:
			return
		print("%s: %.2f ms a frame past the budgets (limit %.2f), once more" % [what, outside, _light_limit(what)])
		runs.pop_back()
		parts_us.erase(what)


## What a frame of idle scenario `what` may take past the budgets, ms (see IDLE_SHARE, LIGHT_SHARE).
func _light_limit(what: String) -> float:
	var limit: float = maxf(unit[what] / (IDLE_SHARE if what == IDLE else NIGHT_SHARE), IDLE_FLOOR if what == IDLE else NIGHT_FLOOR)
	return clampf(light[what] * LIGHT_SHARE[what], limit, limit * SLOW_MEMORY)


## Runs up to `frames` frames calling `act(i)` before each, until it returns true,
## and keeps the time of each frame and its budgeted part for the verdict at the end.
## `events` is how many frames of it may carry one-off work past the limits (a thing made), or SLOW_SPELL.
func _scenario(what: String, frames: int, act: Callable, events := 0) -> void:
	var times := PackedFloat32Array()
	# The game's parts of the frames that took long past the budgets, by frame, for the
	# message of a frame over the limit (cheap: only those frames).
	var long := {}
	var steps := PackedFloat32Array()
	var jumped := PackedByteArray()
	clock = 0.0
	main.hud.perf.on_frame = _keep_work
	for i in frames:
		if act.call(i):
			break
		var t := Time.get_ticks_usec()
		var b: int = main.chunks.budget_us
		var swept: int = main.hud.swept_us
		# The session's generation takes its budget by the lag of the frame before
		# (ChunkStreamer.gen_budgets), the chunk's building by this frame's.
		var jump_before := _jump_budget()
		await process_frame
		clock += root.get_process_delta_time()
		# Less the test's own search of the screen for untranslated texts (Hud.swept_us).
		times.append((Time.get_ticks_usec() - t - (main.hud.swept_us - swept)) / 1000.0)
		steps.append((main.chunks.budget_us - b) / 1000.0)
		jumped.append(1 if jump_before or _jump_budget() else 0)
		if times[-1] - steps[-1] > 4.0:
			long[times.size() - 1] = _parts_text(work, 1)
		if what == IDLE or what == NIGHT:
			# What the game's parts took in the frame (the statistics' parts, see
			# PerfPanel.note), for the idle checks' message.
			var parts: Dictionary = parts_us.get_or_add(what, {})
			for part: String in work:
				parts[part] = parts.get(part, 0) + work[part]
	main.hud.perf.on_frame = Callable()
	runs.append([what, times, steps, events, long, jumped])


## Keeps what the game's parts took in the frame just over, for the scenario (see work).
func _keep_work(_ms: float, _six: PackedFloat32Array, took: Dictionary) -> void:
	work = took.duplicate()


## Whether the streamer may take JUMP_BUDGET_US of a frame now (ChunkStreamer.lag_budget):
## the screen lags, or the world is built ahead (focus), within JUMP_SECONDS of a jump.
## Putting the player back where the chunks were unloaded meanwhile does it ("back to the
## surface" from a cave more than reach + UNLOAD_EXTRA chunks away: the start's chunks are
## built again at some 30 frames a second, as after a teleport in the game).
func _jump_budget() -> bool:
	var s = main.chunks
	return (s.lagging or s.focus.is_finite()) and s.lag_budget() == ChunkStreamer.JUMP_BUDGET_US


func _on_taken(_id: String, _from: Vector3, _by: Object = null) -> void:
	taken += 1


func _on_dug(_cell: Vector3i) -> void:
	dug[Engine.get_process_frames()] = true


## A few frames let pass unjudged after _chunk_cost: it holds the game for half a second
## or more, and the frames after it catch up (the server's tick, the animals, the player's
## body: 10-14 ms past the budgets in the night scenario's first frames, 2026-11-13;
## the walk's first frame was over its limit in 90 passes of 90 until 2026-12-22).
func _settle() -> void:
	var from := Time.get_ticks_msec()
	var frames := 0
	while frames < 10 or Time.get_ticks_msec() - from < 300:
		await process_frame
		frames += 1


## Frames let pass unjudged until the figure shows what has just come into its hands: its sheet is drawn anew a step a
## frame (Player.build_step), and the first step, 6-8 ms on CI as it reads the thing's picture, fell into the frame of
## the first swing. Nobody swings a tool in the very frame it is taken in hand.
func _dressed() -> void:
	await process_frame
	while main.player.dressing():
		await process_frame


## Presses or releases a key for the game, which reads the keyboard through Input.
func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


## What a whole chunk costs on this machine now: the unit the limits are set in. It is
## the mean over the nine chunks round REFERENCE in the test world, made by hand, so a
## change of the generator does not move the limits, times REFERENCE_SCALE. The median
## of three passes: one pass on a shared runner swings by a tenth or more, and every
## limit moves with it.
func _chunk_cost() -> float:
	if reference == null:
		var ground = TestGround.new()
		ground.generate_area(REFERENCE - Vector2i(2, 2), REFERENCE + Vector2i(2, 2))
		reference = ground.world
	var passes: Array[float] = []
	for pass_i in 3:
		var t := Time.get_ticks_usec()
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var x := (REFERENCE.x + dx) * CHUNK
				var z := (REFERENCE.y + dz) * CHUNK
				ChunkMesher.build_chunk(reference, x, z, CHUNK)
				Foliage.build_chunk(reference, x, z, CHUNK)
		passes.append((Time.get_ticks_usec() - t) / 9000.0)
	passes.sort()
	return passes[1] * REFERENCE_SCALE


## What a walk over things strewn about the memory costs on this machine now, milliseconds (see LIGHT_SHARE): the middle
## one of five, each over things the one before did not meet.
func _light_cost() -> float:
	if strewn.is_empty():
		for i in STREWN:
			strewn.append(Strewn.new())
	var passes: Array[float] = []
	for pass_i in 5:
		var sum := 0.0
		var t := Time.get_ticks_usec()
		for i in STREWN_MET:
			var o := strewn[strewn_at]
			sum += o.a + o.b
			strewn_at = (strewn_at + STREWN_STEP) % STREWN
		passes.append((Time.get_ticks_usec() - t) / 1000.0)
	passes.sort()
	return passes[2]


## The game's parts of a scenario's frames as "игрок 0.21, небо 0.10 …", ms a frame, the
## biggest first; the rest of a frame is the engine's.
func _parts_text(parts: Dictionary, frames: int) -> String:
	var keys: Array = parts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return parts[a] > parts[b])
	var out := []
	var total := 0.0
	for k: String in keys:
		total += parts[k] / 1000.0 / maxi(frames, 1)
		out.append("%s %.2f" % [k, parts[k] / 1000.0 / maxi(frames, 1)])
	return "%.2f in all (%s)" % [total, ", ".join(out)]


## The median of a scenario's frames less their budgeted part, in milliseconds.
func _median_outside(frames: PackedFloat32Array, steps: PackedFloat32Array) -> float:
	var outside: Array[float] = []
	for i in frames.size():
		outside.append(frames[i] - steps[i])
	if outside.is_empty():
		return 0.0
	outside.sort()
	return outside[outside.size() / 2]


func _mean(times: PackedFloat32Array) -> float:
	var total := 0.0
	for ms in times:
		total += ms
	return total / maxi(times.size(), 1)


## The buttons of the journal's windows in the settings' «Другое» (SettingsMenu.diag_rows).
func _diag_buttons(menu) -> Array:
	var out := []
	for r in menu.section_rows("other"):
		if r is Dictionary and r.get("action", "") in ["[analytics]", "[detailed_data]"]:
			out.append(r.action)
	return out


## The build mode's palette is made as the hotbar (thread «Исправить дверь и палитру
## строительства», 2026-11-07): its cells as big, on a portrait screen as many as the
## hotbar's slots and hands, arrows when more do not fit, a finger dragging them along.
func _portrait_palette() -> void:
	var hud = main.hud
	var was := Rect2(hud.position, hud.size * hud.scale)
	var inv = main.host.player.inventory
	# Room in the bag past its first row, given back as it was at the end.
	var bag_before: Array = inv.slots.duplicate()
	for i in range(inv.HOTBAR, inv.slots.size()):
		inv.slots[i] = null
	# More blocks than the portrait palette's six cells: the tab «Blocks» alone needs the arrows
	# (BuildPalette.FILTERS: the things are under their own tabs).
	for id in ["materials:planks", "materials:brick", "materials:log_wall", "materials:cut_stone", "materials:wattle",
			"materials:paving", "materials:boardwalk", "materials:roof_tiles", "tools:door", "tools:table"]:
		if Items.has(id) and inv.count(id) == 0:
			inv.add(id, 1)
	for i in 3:
		await process_frame
	main.build.enter("materials:planks")
	hud.fit(Rect2(0, 0, 1200, 2608))
	await process_frame
	await process_frame
	var bar = hud.build_bar
	_check(bar.column_count == bar.COLUMNS_PORTRAIT and bar.slots[0].size.y == hud.SLOT and bar.strip.prev.visible
		and bar.strip.prev.size.x == hud.hotbar_strip.prev.size.x, "the palette's cells and arrows are the hotbar's (%d cells of %s)"
		% [bar.column_count, bar.slots[0].size] + " %s" % [bar.items])
	var slot = bar.slots[1]
	var at: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * 0.5)
	var held: String = main.build.chosen()
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = at
	touch.pressed = true
	bar.strip._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = at - Vector2((hud.SLOT + hud.GAP) * hud.scale.x * 2.3, 0.0)
	bar.strip._input(drag)
	touch.pressed = false
	touch.position = drag.position
	bar.strip._input(touch)
	_check(bar.strip.first == 2 and main.build.chosen() == held, "a finger dragged along the palette scrolls it two cells")
	# The action button stays down while the mode builds and comes up as it stops (it
	# stuck down until the bag next changed).
	# (With no blueprint the mode lets go at its next frame: the hud is asked at once.)
	main.build.auto = true
	hud.update_state()
	var down: bool = hud.action_button.button_pressed and hud.action_button.text == "[stop]"
	main.build.auto = false
	hud.update_state()
	# The action button keeps its size whatever it says (a long word wraps inside it).
	var was_text: String = hud.action_button.text
	var sizes: Array = []
	for t in ["Stop", "Level", "Fill with water", "Bandage up"]:
		hud.action_button.text = t
		sizes.append(hud.action_button.get_combined_minimum_size())
	hud.action_button.text = was_text
	_check(sizes.all(func(v: Vector2) -> bool: return v == hud.action_button.custom_minimum_size),
		"the action button is the same size whatever it says: %s" % [sizes])
	_check(down and not hud.action_button.button_pressed and hud.action_button.text == "[build]",
		"the action button comes up when the build stops (%s %s %s)" % [down, hud.action_button.button_pressed, hud.action_button.text])
	# Each shape keeps its own height: a floor one, walls three, a room five.
	var hs: Array = []
	for k in ["plane", "line", "square", "cube"]:
		main.build.set_kind(k)
		hs.append(main.build.height)
	main.build.set_kind("line")
	_check(hs == [1, 3, 3, 5], "the shapes begin one, three, three and five high: %s" % [hs])
	main.build.leave()
	inv.slots = bag_before
	hud.fit(was)
	await process_frame


## A portrait phone screen shows four hotbar slots between two arrows, which move them
## a slot at a time and stop at the ends; a finger dragged along the slots moves them a
## slot per slot.
func _portrait_hotbar() -> void:
	var hud = main.hud
	var was := Rect2(hud.position, hud.size * hud.scale)
	hud.fit(Rect2(0, 0, 1200, 2608))
	await process_frame
	_check(hud.hotbar_strip.shown == 4 and hud.hotbar_strip.prev.visible and hud.hotbar_strip.next.visible,
		"a portrait screen shows four hotbar slots between arrows")
	_check(hud.hotbar_strip.prev.disabled and not hud.hotbar_strip.next.disabled, "at the first slot only the next arrow works")
	hud.hotbar_strip.scroll(1)
	var stepped: int = hud.hotbar_strip.first
	for i in 8:
		hud.hotbar_strip.scroll(1)
	var last: int = hud.hotbar_strip.first
	var stopped: bool = hud.hotbar_strip.next.disabled
	hud.hotbar_strip.scroll(-1)
	_check(stepped == 1 and last == 4 and stopped and hud.hotbar_strip.first == 3,
		"the arrows move the hotbar a slot at a time and stop at the last slot")
	for i in 8:
		hud.hotbar_strip.scroll(-1)
	_check(hud.hotbar_strip.first == 0 and hud.hotbar_slots[0].visible and not hud.hotbar_slots[4].visible and hud.hotbar_strip.prev.disabled,
		"and back to the first, without going round")
	await process_frame
	var slot = hud.hotbar_slots[1]
	var at: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * 0.5)
	var held: String = main.controls.held()
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = at
	touch.pressed = true
	hud.hotbar_strip._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = at - Vector2((hud.SLOT + hud.GAP) * hud.scale.x * 2.3, 0.0)
	hud.hotbar_strip._input(drag)
	touch.pressed = false
	touch.position = drag.position
	hud.hotbar_strip._input(touch)
	_check(hud.hotbar_strip.first == 2 and main.controls.held() == held, "a finger dragged along the hotbar scrolls it two slots")
	hud.fit(Rect2(0, 0, 2608, 1200))
	_check(hud.hotbar_strip.shown == 8 and not hud.hotbar_strip.prev.visible, "a landscape phone screen shows all hotbar slots")
	hud.fit(was)
