extends "res://src/client/main_world.gd"
## The game's scene, part 5 (see main.gd): the frame's helpers: the frames counted, the world made while
## paused and the server's budget, the body set off in a vessel, footprints, frame statistics.


## Where the player's last footprint was left, and which foot made it.
var last_print := Vector3.ZERO
var left_foot := false
## How far the player went in the skating stride now (_skate_marks).
var _stride := 0.0
## Where the player last parted what floats on the water (Trample.part).
var last_part := Vector3.ZERO
var fps_clock := 0.0

## What floats on the water parts every PART_STEP world units the player moves on it,
## PART_AHEAD in front of the body (PART_BOW of a vessel), over a lane this wide each way
## swimming or in a vessel.
const PART_STEP := 0.2
## Skate lines (_skate_marks): drawn every SCRATCH_STEP world units; a push's stride, how far
## out to its side a pushing blade's line ends, and how far apart coasting blades run.
const SCRATCH_STEP := 0.12
const SKATE_STRIDE := 1.2
const SKATE_SPREAD := 0.35
const SKATE_GAP := 0.12
const PART_AHEAD := 0.2
const PART_BOW := 0.4
const PART_SWIM := 0.5
const PART_BOAT := 0.75

## The vessel and seat the player's body was last set off in (see _set_off).
var _seated := Vector2i.ZERO
## The viewports whose render time is measured for the chunks' stream budget (_note_slack).
var _measured: Array[RID] = []
## The size of the 3D view when it was last drawn behind a covering menu (_still_behind_menu); zero while it is drawn.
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
	chunks.paused = true
	chunks.run_jobs(_world_made())
	chunks.update_caps()
	_budget_server()
	perf.note("chunks", t)


## Behind a system window over the paused game on this device (a server's world goes on) the 3D view is not drawn
## once the blur is whole (Hud.world_covered): it keeps its last picture, which the grade pass goes on blurring, and a
## menu frame no longer costs a play frame's drawing (optimization row 8, UIAUDIO-1A). A view resized meanwhile is drawn
## once at its new size. Unpaused, the frame (Main._process) draws it again.
func _still_behind_menu() -> void:
	if not get_tree().paused or not ready_to_play or warmup != null or link.socket != null or view == null:
		return
	var vp: SubViewport = view.viewport
	if not hud.world_covered():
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
	if not slack.on:
		return
	var f: PackedFloat32Array = perf.last
	if f.is_empty():
		return
	var render := 0.0
	for rid in _measured:
		render += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	# The warm-up's view while it lives (let go of once the shaders are built).
	if shaders != null and shaders.viewport != null:
		var w := shaders.viewport.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(w, true)
		render += RenderingServer.viewport_get_measured_render_time_cpu(w)
	if render <= 0.0:
		# Not measured here: the whole drawing is taken as the CPU's.
		render = f[3]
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


## A boot print every stride on the ground, left and right in turn, none in the water;
## in the water (swimming or in a vessel) the lilies part before the player instead.
func _leave_footprints() -> void:
	tracks.focus = player.position
	_part_water()
	if not player.body.on_ground or player.body.water_depth > 0.0:
		last_print = player.position
		return
	var moved := Vector2(player.position.x - last_print.x, player.position.z - last_print.z)
	if player.body.skate > 0.0 and player.body.on_ice(player.position / CELL):
		_skate_marks(moved)
		return
	if moved.length() >= 0.55:
		left_foot = not left_foot
		tracks.leave(player.position, moved, left_foot, true, 1.0)
		last_print = player.position


## Skating on ice (Body.skate) the blades leave lines instead of prints (Tracks.scratch),
## drawn each SCRATCH_STEP the player went: pushing, one foot a stride, its line running
## out from under the body to its side (SKATE_SPREAD); coasting, both blades side by side.
func _skate_marks(moved: Vector2) -> void:
	if moved.length() < SCRATCH_STEP:
		return
	var pushing: bool = player.body.move_input.length() > 0.1
	if pushing:
		_stride += moved.length()
		if _stride >= SKATE_STRIDE:
			_stride = 0.0
			left_foot = not left_foot
		var side := -1.0 if left_foot else 1.0
		var t0 := (_stride - moved.length()) / SKATE_STRIDE if _stride > 0.0 else 0.0
		var t1 := _stride / SKATE_STRIDE
		tracks.scratch(last_print, player.position, side * SKATE_SPREAD * maxf(t0, 0.0), side * SKATE_SPREAD * t1)
	else:
		for side: float in [-1.0, 1.0]:
			tracks.scratch(last_print, player.position, side * SKATE_GAP, side * SKATE_GAP)
	last_print = player.position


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
