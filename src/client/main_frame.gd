extends "res://src/client/main_world.gd"
## The game's scene, part 5 (see main.gd): the steps of the frame (Main._process) and its helpers: the frames counted, the
## world made while paused and the server's budget, the player's step, the chunks', the shaders' warm-up, the body set off
## in a vessel, footprints, frame statistics.


## Where the player last parted what floats on the water (Trample.part).
var last_part := Vector3.ZERO
var fps_clock := 0.0

## What floats on the water parts every PART_STEP world units the player moves on it,
## PART_AHEAD in front of the body (PART_BOW of a vessel), over a lane this wide each way
## swimming or in a vessel.
const PART_STEP := 0.2
const PART_AHEAD := 0.2
const PART_BOW := 0.4
const PART_SWIM := 0.5
const PART_BOAT := 0.75

## The vessel and seat the player's body was last set off in (see _set_off).
var _seated := Vector2i.ZERO
## The viewports whose render time is measured for the chunks' stream budget (_note_slack).
var _measured: Array[RID] = []
## The size of the 3D view when it was last drawn behind a covering menu (_draw_view); zero while it is drawn.
var _still_size := Vector2i.ZERO


## The frame before is over: the statistics take its time and what its parts took. By the tree's signal, first of all in
## every frame, not from Main's own one (_process), which the game's pause stops: the statistics go on under its menu.
func _count_frame() -> void:
	# The tree's signal, so it also comes in the frame a restart takes this scene out, and while it is made behind the menu.
	if not is_inside_tree() or behind != null:
		return
	if host != null:
		# What the server's loop spent making the world in a paused frame, which Main's own one has not taken (_world_made).
		perf.add("world", host.runner.spent_us)
	perf.add_frame(get_process_delta_time())
	if get_tree().paused:
		perf.mark(PerfPanel.PAUSE)


## While the game is paused (its menu open) the world goes on being made and built
## around the player, so less is left to build when the game goes on (see
## ChunkStreamer.paused, Runner).
func _build_while_paused() -> void:
	# The tree's signal, so it also comes in the frame a restart takes this scene out.
	if not is_inside_tree():
		return
	_still_behind_menu()
	if presence != null:
		presence.step()
	if team != null:
		team.step()
	if not get_tree().paused:
		return
	# Noted by part, as Main's own frame notes its work: a freeze under the menu tells what took it too.
	var t := Time.get_ticks_usec()
	if link.socket != null:
		# The server goes on: what it sends is taken while the game here is paused.
		link.socket.poll()
		t = perf.note("net", t)
	if not ready_to_play or world == null:
		return
	if warmup != null:
		# The loading screen waits for it: paused in the middle of it, the game never came out of the loading (2026-12-29).
		_step_warmup()
		t = perf.note("warm-up", t)
	chunks.paused = true
	chunks.yields = _menu_first()
	chunks.run_jobs(_world_made())
	chunks.update_caps()
	_budget_server()
	perf.note("chunks", t)


## Whether this frame is the menu's alone: with one thread for the world and the picture (the browser) a chunk's part takes
## several frames' time, seen as a stutter of the list a finger moves and of the menu's sparrow (Calm). The benchmark's
## building (`steady`) is waited for.
func _menu_first() -> bool:
	if chunks.threads or chunks.steady:
		return false
	if chunks.job != null or not chunks.pending_chunks.is_empty() or not chunks.paint_queue.is_empty():
		Calm.work()
	return Calm.moving() or Calm.ms(get_viewport()) < Calm.PATIENCE[-1][0]


## Behind a system window over the paused game on this device (a server's world goes on) the 3D view is not drawn
## once the blur is whole (Hud.world_covered): it keeps its last picture, which the grade pass goes on blurring, and a
## menu frame no longer costs a play frame's drawing (optimization row 8, UIAUDIO-1A). A view resized meanwhile is drawn
## once at its new size. Unpaused, the frame (Main._process) draws it again, but for a card on the whole screen
## (Hud.card_covers).
func _still_behind_menu() -> void:
	if fight_fx != null and fight_fx.still() and get_tree().paused:
		fight_fx.thaw()
	if not get_tree().paused or not ready_to_play or warmup != null or link.socket != null or view == null:
		return
	_draw_view(hud.world_covered())


## Draws the 3D view this frame or, `covered`, leaves it on its last picture.
func _draw_view(covered: bool) -> void:
	var vp: SubViewport = view.viewport
	if not covered:
		_still_size = Vector2i.ZERO
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	elif vp.size != _still_size:
		# Drawn once more (at the end of this frame), then left from the next.
		_still_size = vp.size
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Tells the far chunks' budget (ChunkStreamer.slack) how the frame before went: its time
## and what of it the CPU was busy with (the game's code, the engine, the renderer's own time
## on the CPU, measured by viewport: the 3D view, the screen, the shaders' warm-up), the rest
## what it waited for. Phones and tablets (UiFit.turns) keep more of it free; not headless
## (the tests, whose frames are judged by the base budgets): nothing is drawn there.
func _note_slack() -> void:
	var slack = chunks.slack
	if _measured.is_empty():
		slack.on = DisplayServer.get_name() != "headless"
		slack.phone = UiFit.turns()
		if not slack.on:
			return
		for vp: Viewport in [get_viewport(), view.viewport]:
			_measured.append(vp.get_viewport_rid())
			RenderingServer.viewport_set_measure_render_time(_measured.back(), true)
		perf.viewports = _measured
	if not slack.on:
		return
	var f: PackedFloat32Array = perf.last
	if f.is_empty():
		return
	var render: float = perf.rendered
	# The warm-up's view while it lives (let go of once the shaders are built).
	if shaders != null and shaders.viewport != null:
		var w := shaders.viewport.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(w, true)
		render += RenderingServer.viewport_get_measured_render_time_cpu(w)
	# The frame, the game's code, the engine, the input before it and the end after it
	# (the web's), and the renderer.
	slack.note(f[0], f[1] + f[2] + f[4] + f[6] + minf(render, f[3]))


## Tells the server's loop how much of the next frame it may spend making the world.
func _budget_server() -> void:
	if host == null:
		return
	var wanted := chunks.wanted()
	var budgets := chunks.gen_budgets()
	host.runner.near_us = budgets.x
	host.runner.far_us = budgets.y
	host.session.wanted = wanted
	# With no worker thread the rings round the player wait too, until what is within its reach is made.
	host.session.wanted_only = chunks.lagging or chunks.near_first or not gen.threads and not wanted.is_empty()


## Microseconds the world's making took this frame, for the streamer's budget: the
## server's loop ran before the frame (Runner.take_spent); over a socket the chunks
## that came are restored now, within the same budgets.
func _world_made() -> int:
	if host != null:
		return host.runner.take_spent()
	gen.home = chunks._player_chunk()
	var budgets := chunks.gen_budgets()
	return world_maker.make_chunks(budgets.x, budgets.y)


## Points the player's body the way its vessel points when it takes the oars (boarded,
## launched or handed them), at rest (Body.heading, glide; the server does the same in
## ActionsBoat._set_off); waits for the vessel to be told of. From then on the server of one's
## own world is told the way it is turned.
func _set_off() -> void:
	var seated := Vector2i(character.vessel, character.seat)
	if seated == _seated:
		if host != null and character.vessel != 0 and character.seat == 0:
			host.steer(player.body.heading)
		return
	if character.vessel != 0 and character.seat == 0:
		if not boats.vessels.has(character.vessel):
			return
		player.body.heading = boats.vessels[character.vessel].turn
		player.body.glide = Vector2.ZERO
	_seated = seated


## What the player's feet leave on the ground in the `delta` seconds the body moved for (Footfalls), nothing in the
## water: there (swimming or in a vessel) the lilies part before the player instead.
func _leave_footprints(delta: float) -> void:
	tracks.focus = player.position
	tracks.trails.reach = character.skills.trail_reach() * CELL
	tracks.trails.sight = Vector2(view.image_size).length() * 0.5 / PixelView.PIXELS_PER_UNIT
	_part_water()
	if player.riding != "" or player.mount != null or not player.seat.is_empty() or player.water_depth() > 0.0:
		footfalls.rest(player.position, player.riding != "")
	else:
		footfalls.go(player.feet(), player.body.on_ground and not player.leaping(), player.skating(), player.steering(), delta)


## Parts the water lilies round the player every PART_STEP moved on the water, a little
## ahead of the body, over a lane PART_SWIM wide each way (PART_BOAT in a vessel). The body
## floats on the water (`water_level`, cells) swimming or in a vessel (its deck at the surface).
func _part_water() -> void:
	var body = player.body
	if not (body.afloat or body.water_depth > 0.0) or not is_finite(body.water_level):
		last_part = player.position
		return
	var moved := Vector2(player.position.x - last_part.x, player.position.z - last_part.z)
	if moved.length() < PART_STEP:
		return
	var afloat: bool = body.afloat
	var ahead := moved.normalized() * (PART_BOW if afloat else PART_AHEAD)
	var at := Vector3(player.position.x + ahead.x, body.water_level * CELL, player.position.z + ahead.y)
	tracks.trample.part(at, moved, PART_BOAT if afloat else PART_SWIM)
	last_part = player.position


## Tells the journal the frame statistics every minute (the browser's console on the web).
func _report_fps(delta: float) -> void:
	fps_clock += delta
	if fps_clock >= 60.0:
		fps_clock = 0.0
		Journal.info("perf", "fps %d | %s" % [Engine.get_frames_per_second(), perf.summary().replace("\n", " | ")])


## The frame of the menu's scene, before a world is made.
func _wait_on_menu(delta: float) -> void:
	# On the menu, before the world is asked for: the safe rect still follows the screen, the scripts of the menu's
	# windows come one by one (rest.gd), then what every world needs (WorldAhead).
	view.poll_safe_rect(delta)
	if world_started:
		return
	if rest != null and rest.left():
		rest.behind()
	elif ahead != null:
		ahead.behind()


## The chunks near the player are built: the player is put on the ground, the save into the world, the server's tick starts,
## and the shaders are warmed up behind the loading screen.
func _enter_world() -> void:
	hud.set_loading("")
	perf.world_ms = Time.get_ticks_msec() - start_ms
	# Freezes while the world was being built are not the game's.
	perf.reset()
	perf.chunks = chunks.near_total
	if not save.player_placed:
		# The ground is known now: the exact spawn, on level grass (on any ground in a chosen biome).
		var spawn: Vector3i = WorldGen.find_spawn(world, Vector3i((player.position / CELL).floor()), gen.settings.start != 0)
		player.position = (Vector3(spawn) + Vector3(0.5, 0.0, 0.5)) * CELL
	view.look_at_player()
	if session != null:
		Journal.trace("ready: restore the save into the world")
		save.restore_world()
	Journal.trace("ready: place the things")
	props.place()
	creatures.watch(wildlife)
	props.yard_marks.watch(wildlife)
	hud.watch(wildlife)
	if host != null:
		Journal.trace("ready: the player into the server")
		host.place(player.position)
		if OwnPlayer.is_new(save.player_record) and not moving.arriving():
			host.player.start_bag()
		host.player.find_home(session.placed)
		Journal.trace("ready: start the wildlife")
		session.start_wildlife(world_seed)
		mirror.send_input()
		host.flush(net)
		host.runner.playing = true
	ready_to_play = true
	Journal.trace("ready: start the shader warm-up")
	shaders = ShaderWarmup.new(self)
	if shader_queue != null:
		shader_queue.warm(shaders, GlWatch.software())
	else:
		# Without a menu (tests, tools) there is no loading screen to build the night's shaders behind too.
		shaders.start(GlWatch.software(), menu != null and StartTimes.shaders_anew())
	warmup = shaders
	_reach(Phase.PLAY)
	StartTimes.chunks_ms = world_maker.gen_us / 1000
	StartTimes.mesh_ms = chunks.mesh_us / 1000
	StartTimes.mark("world")
	StartTimes.keep_world("benchmark's world" if world_seed == WorldStore.BENCH_SEED else "world")
	Journal.info("start", StartTimes.line())
	Journal.info("start", "near chunks generated in %d ms, meshed in %d ms" % [world_maker.gen_us / 1000, chunks.mesh_us / 1000])
	Journal.info("start", "world ready in %d ms" % (Time.get_ticks_msec() - start_ms))


## What the stick asks of the body and what it carries and wears lets it do; whether it jumps this frame. `playing`: the
## player has the controls (no menu, no sleep, no death).
func _drive_body(delta: float, playing: bool) -> bool:
	if bot != null:
		player.body.move_input = bot.move(delta) if not character.vitals.asleep else Vector2.ZERO
	else:
		player.body.move_input = controls.read_move() if playing else Vector2.ZERO
	var jump: bool = controls.jump() and playing and (player.body.air_jumps or character.can_jump())
	jump = controls.dive(jump, playing)
	character.jump_off(controls.jump() and playing)
	horseback.gait(delta, player.body)
	player.body.load_scale = character.load_pace()
	player.body.wheels = character.steed_cart
	player.body.swim_scale = character.skills.boost("swim")
	character.fit_worn(player.body)
	var cargo: Dictionary = boats.store_of(character.vessel) if character.vessel != 0 else {}
	character.cargo_kg = cargo.items.carried() if not cargo.is_empty() else 0.0
	player.body.vessel = character.vessel_pace()
	player.body.windage = character.windage()
	player.body.hull = character.hull()
	player.body.flow = character.flow
	return jump


## How the player's figure is seen this frame: in a boat, asleep, dead, fishing, with a kite, in the wind.
func _show_body() -> void:
	player.riding = character.riding
	player.rowing = character.seat == 0
	player.row_phase = boats.phase_of(character.vessel)
	_set_off()
	player.asleep = character.vitals.asleep and not character.is_dead()
	player.dead = character.is_dead()
	player.visible = not hud.sketch_on()
	player.bed_head = Placed.head_of(placed.bed_under(player.position)) if player.asleep else Vector2i.ZERO
	player.sheltered = player.asleep and not placed.shelter_at(player.position).is_empty()
	player.sit_high = BoatsScript.bench_high(character.riding, character.seat) if character.riding != "" else 0.0
	player.line_at = character.line
	player.net_look = hands.net_look(character.held()) if character.line_cast() else {}
	player.line_bite = character.bite
	player.line_float = character.line_float
	player.kite_up = character.kite_up
	player.kite_dye = hands.held_dye()
	player.feel_wind(clock, world, sky.sky_light, sky.sun_light)


## The player's frame: the body, what the hands do, the things and the land round them, the save. `t`: when the part before
## ended (PerfPanel.note), and so it returns.
func _step_player(delta: float, t: int) -> int:
	# What the server's tick changed comes first, then the body moves and tells
	# the server where it is (the tick takes it next frame).
	if host != null:
		host.flush(net)
		# A move from another world sets its buildings down once a place for them is found.
		moving.update()
	# The player stands still behind the main menu, lies dead behind the death screen,
	# asleep behind the sleep screen and in the photo mode.
	var playing: bool = (menu == null or not menu.is_open) and not character.is_dead() and not character.vitals.asleep \
		and not hud.photo_on() and not hud.sketch_on()
	var jump := _drive_body(delta, playing)
	_show_body()
	if character.vessel != 0 and character.seat == 1 and boats.vessels.has(character.vessel):
		# Carried in someone's vessel: the body sits where its seat is.
		player.body.move_input = Vector2.ZERO
		player.position = WorldActions.seat_at(boats.vessels[character.vessel], 1)
	var mount = carry.carrier()
	if character.carried_by != 0:
		# On another's back: a push of the stick or a jump gets off.
		carry.ride(player.body.move_input, controls.jump() and playing)
		player.body.move_input = Vector2.ZERO
		jump = false
	var zips: bool = zip.riding()
	player.mount = mount
	if character.riding == "" and not player.body.climbing and character.carried_by == 0 and not zips:
		# Others are not walked through: the body makes way out of them (Body.parting).
		player.body.nudge += others.parting(player.position, minf(delta, 0.05))
	t = perf.note("player", t)
	if mount != null:
		player.ride(delta)
	elif zips:
		# Hanging on a zip line: a jump lets go.
		player.body.move_input = Vector2.ZERO
		zip.ride(minf(delta, 0.05), controls.jump() and playing)
	elif character.carried_by == 0:
		player.step(minf(delta, 0.05), jump)
	t = perf.note("body", t)
	character.update(delta)
	workshop.update(delta)
	mirror.tick_input()
	t = perf.note("character", t)
	if playing:
		controls.update(minf(delta, 0.05))
		t = perf.note("controls", t)
		gathering.update(delta)
		t = perf.note("gathering", t)
	else:
		controls.shield.lower()
	controls.pilot.step(minf(delta, 0.05), playing)
	t = perf.note("autopilot", t)
	hands.update()
	t = perf.note("hands", t)
	land.update()
	props.update()
	t = perf.note("land", t)
	_leave_footprints(minf(delta, 0.05))
	t = perf.note("wind and tracks", t)
	save.update(delta)
	map_keeper.update(delta)
	t = perf.note("save", t)
	# Apart from the saves: on a PC most of what was «save» (the optimization audit, CPU-1).
	mod_reload.update()
	t = perf.note("mod files", t)
	return t


## The world is built round the player, and ahead where they are going.
func _step_chunks() -> void:
	# Where the player is going (Trip), and behind the death screen where the character
	# comes back first, the world is made ready.
	if ready_to_play:
		trip.update()
	var ahead := Vector3.INF
	if ready_to_play and trip.going():
		ahead = trip.target
	elif ready_to_play and character.is_dead():
		ahead = character.respawn_points()[0][1]
	chunks.set_focus(ahead)
	chunks.age_built(clock.day)
	chunks.run_jobs(_world_made())
	chunks.update_caps()
	_budget_server()


## A step of the shaders' warm-up (ShaderWarmup), behind the loading screen and then beside the game.
func _step_warmup() -> void:
	if warmup != null:
		Journal.trace("frame: shader warm-up step")
		if warmup.step() if shader_queue == null else shader_queue.warmed():
			if shader_queue != null:
				shader_queue.close()
				shader_queue = null
			warmup = null
			perf.warmed_up()
			StartTimes.add_to_kept("warm-up", ShaderWarmup.short)
			Leftovers.clear(StartTimes.keep_shaders())
			hud.set_loading("")
		elif menu == null:
			# Only without a menu (tests, tools): the loading screen says it itself.
			hud.set_loading(Lang.line("%s…", [loading_phase()]))
	elif shaders != null:
		# Not while the warm-up ahead runs: with the menu open it did, drew its kinds a
		# mix at a time in the same view and left it drawn once, so in the browser only
		# the first mix was built ahead and the rest came in the game (2026-11-08).
		shaders.update(hud.system_menu_open() or hud.settings_open())
