extends "res://tools/shot/shot_yard_clip.gd"
## Renders the game and saves screenshots, for looking at visual changes without a
## browser. Needs a display (not --headless), for example:
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1280x720 --script res://tools/shot.gd -- /tmp/shots [--phone] [--old-slopes] [--magenta]
##     [--map 512] [--look] [--every 12] [name ...]
## `--phone` lays the window out as a phone's screen (fractional scales, CameraRig.turning) and
## draws the sun's shadows on a phone browser's map (Settings.default_shadow_map).
## `--keys` saves no pictures (it runs headless too): each shot's screen is searched for
## a key left untranslated (Lang.keys_shown), each one printed as `KEYS <shot>: <node>: <text>`.
## `--no-warm` builds no shaders ahead (ShaderWarmup: a minute and more of a run without a GPU), each when first drawn:
## a clip taken a fixed step a frame shows no hitch.
## Each shot sets the time of day, season, weather and an offset of the player from
## the spawn point, waits for the weather to settle and saves <name>.png. The spots are
## searched in cells (half a world unit); the player stands in world units.
##
## A chain of parts in tools/shot/ (shot_base ← shot_draw ← shot_hands ← shot_touch ← shot_scene ←
## shot_acts ← shot_screens ← shot_bag ← shot_build ← shot_menus ← shot_company ← shot_build_clip ← shot_yard_clip ←
## shot): this last one starts the run and takes each shot as a row of steps (`_set_sky` … `_clear_after`), one or two to a part.


## The way the player walks in this shot (`walk`), for a camera that follows it (`track`, `pan` as a number).
var _chop_from := Vector2i.ZERO
## The act "cells": the cell the player's feet were in at its first frame, which of its cells is dug now, and the
## frames left till the next strike.
var _cells_from := Vector3i.ZERO
var _cells_n := 0
var _cells_rest := 0
## Where the camera of `cam_soft` follows the player to, in world units; INF before the shot's first frame.
var _cam_at := Vector3.INF
var _walk_way := Vector2.RIGHT
## The sun as the drawn faces see it (Sky._light_view), held through a `day_lapse`.
var _lapse_light := Vector3.ZERO
## Whether the act "spear" has taken its fish.
var _speared := false
## Shots of `--shots` (a script's `SHOTS`), taken before the shots of tools/shot/shots.gd.
var extra := {}
## The hand that plays a clip of the interface (shot key `film`).
const Film := preload("res://tools/shot/film.gd")
## `--no-warm` was asked for.
var no_warm := false
## `--look`: a quick look, nothing drawn till the picture is taken, no wait for the shaders' warm-up.
var look := false
## The side of the sun's shadow map `--map` asks for (0: the device's).
var map_side := 0
## `--every N` (a proof of a clip): only each Nth of its frames is drawn and saved, the game run through the others.
var every := 1
## The file the clip's frames are told to its clock in (_tell_clock), and the frame told last.
var _clock_file: FileAccess = null
var _clock_frame := 0
## The cell the player stood in as the act "work" began (_clip_act).
var _work_from := Vector3i.ZERO
## The act "hold" let its button go as a beast came near (_clip_act).
var _let_go := false
## The hour the act "days" shows, in days of the world by the sun (_pass_days).
var _hour_shown := 0.0
## The frames of the run-up the walker walks before the first frame (see _take_pictures).
const WALK_LEAD := 20
## The last frames of the run-up that are drawn (the shadows caught up); the others only pass, as drawing one takes long.
const RUN_UP_DRAWN := 12
## The shares of the act "days" its pace rises and falls away over (_pass_days).
const DAYS_UP := 0.07
const DAYS_DOWN := 0.18
## How slow the act "days" goes as the sun crosses the horizon and how quick at midnight against noon, how far from the
## horizon it is slowed, in days (_day_pace), and the parts of a frame its hour is summed over.
const DAYS_LINGER := 0.15
const DAYS_NIGHT := 1.5
const DAYS_NEAR := 0.08
const DAYS_PARTS := 24
## The frames a change of the walker's way takes (`walk_plan`).
const WALK_CHANGE := 8.0
## How long a shot waits for the fish of a run (`comes`), in frames, and how near the player they count, in world units.
const COME_FRAMES := 5400
const COME_NEAR := 9.0
## The seconds a shot's `wedge` flies before its picture.
const WEDGE_LEAD := 1.5
## How long a shot waits for its falling stone (`meteor`), in frames.
const FALL_FRAMES := 5400
## How long before the moment a whale is stopped at (`whale`) it begins, for the foam behind it.
const WHALE_BEFORE := 4.0
const WhaleMoves := preload("res://src/shared/game/nature/whale_moves.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	phone = "--phone" in args
	# A recipe pinned by an earlier run (PinnedRecipe keeps one per world) is not in these shots.
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pinned.cfg"))
	args.erase("--phone")
	# `--map 512`: the sun's shadow map of that side (Settings.SHADOW_MAPS) instead of the device's.
	var map_at := args.find("--map")
	if map_at >= 0 and map_at + 1 < args.size():
		map_side = int(args[map_at + 1])
		args.remove_at(map_at + 1)
		args.remove_at(map_at)
	no_warm = "--no-warm" in args
	args.erase("--no-warm")
	look = "--look" in args
	args.erase("--look")
	if look:
		RenderingServer.render_loop_enabled = false
	keys_only = "--keys" in args
	args.erase("--keys")
	# `--every N`: a quick proof of a clip, each Nth frame of it (its number in the file's name).
	var every_at := args.find("--every")
	if every_at >= 0 and every_at + 1 < args.size():
		every = maxi(1, int(args[every_at + 1]))
		args.remove_at(every_at + 1)
		args.remove_at(every_at)
	# `--old-slopes` is taken and ignored: every world has those slopes now.
	args.erase("--old-slopes")
	# `--magenta`: the background drawn magenta in every shot, to find holes in the ground.
	magenta = "--magenta" in args
	args.erase("--magenta")
	# `--volume` (the trees drawn in 3D, a switch while they came in): always so now, taken for old commands.
	args.erase("--volume")
	# `--lang en`: the shots in that language (else Russian, as the game is written).
	SettingsScript.language_override = "ru"
	var at := args.find("--lang")
	if at >= 0 and at + 1 < args.size():
		SettingsScript.language_override = args[at + 1]
		args.remove_at(at + 1)
		args.remove_at(at)
	# `--shots res://x.gd`: more shots from that script's `SHOTS` (a weekly video's, tools/promo/weekly/).
	var more := args.find("--shots")
	if more >= 0 and more + 1 < args.size():
		extra = load(args[more + 1]).SHOTS
		args.remove_at(more + 1)
		args.remove_at(more)
	if args.size() > 0:
		out_dir = args[0]
	names = args.slice(1) if args.size() > 1 else Shots.SHOTS.keys()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var ground: bool = names.any(func(n: String) -> bool: return n.begins_with("ground-"))
	if ground:
		_test_world()
	var own: Array = names.map(func(n: String) -> Variant: return extra.get(n, Shots.SHOTS.get(n, {})).get("world")).filter(func(w: Variant) -> bool: return w is Array)
	if not ground and not own.is_empty():
		_own_world(own[0])
	main = load("res://scenes/main.tscn").instantiate()
	places.main = main
	if ground:
		main.save_root = TEST_SAVES
	elif not own.is_empty():
		main.save_root = WORLD_SAVES
	main.skip_setup = true
	root.add_child(main)
	_run()


## Starts the run in the test world, in a folder of saves of its own made anew.
func _test_world() -> void:
	var store := load("res://src/shared/world/world_store.gd")
	store.erase_dir(TEST_SAVES)
	store.root = TEST_SAVES
	DirAccess.make_dir_recursive_absolute(TEST_SAVES)
	store.write_current(-1, {})


## Starts the run in world `w` ([seed, settings]), in a folder of saves of its own made anew.
func _own_world(w: Array) -> void:
	var store := load("res://src/shared/world/world_store.gd")
	store.erase_dir(WORLD_SAVES)
	store.root = WORLD_SAVES
	DirAccess.make_dir_recursive_absolute(WORLD_SAVES)
	store.write_current(w[0], w[1])


func _run() -> void:
	while not main.ready_to_play:
		await process_frame
	if no_warm:
		main.warmup = null
		main.shaders = null
		main.hud.set_loading("")
	# A frame takes seconds without a graphics card: no card asks for a report of the freeze.
	main.hud.perf.stalled.disconnect(main.hud.offer_report)
	# Shots put the body anywhere at once (LocalHost.trust_client).
	main.host.trust_client()
	if phone:
		main.view.turning = true
		main.view.on_screen_resized()
		# The sun's shadow map of a phone's browser (Settings.default_shadow_map).
		main.settings.set_shadow_map(main.settings.SHADOW_MAPS.find(1024))
	if map_side > 0:
		main.settings.set_shadow_map(main.settings.SHADOW_MAPS.find(map_side))
	var spawn: Vector3 = main.player.position
	for shot_name in names:
		main.player.position = spawn
		# A tree's variant and turn the last shot set (places.pictured, young_row...) are its column's own again.
		Places.Growth.forced_variants.clear()
		Places.Growth.forced_turns.clear()
		var shot: Dictionary = extra.get(shot_name, {})
		if shot.is_empty():
			shot = Shots.SHOTS[shot_name] if Shots.SHOTS.has(shot_name) else Shots.pictured(shot_name)
		if shot.is_empty():
			shot = Shots.wood(shot_name)
		if shot.is_empty():
			shot = Shots.stumps(shot_name)
		if shot.is_empty():
			shot = Shots.young(shot_name)
		if shot.is_empty():
			shot = Shots.pieces(shot_name)
		if shot.is_empty():
			shot = Shots.bushes(shot_name)
		if shot.is_empty():
			shot = Shots.shadow_levels(shot_name)
		if shot.is_empty():
			shot = Shots.others_torches(shot_name)
		if shot.is_empty():
			shot = Shots.moon_fire(shot_name)
		# `tall`: keys that replace the shot's own in a picture taller than wide (a 9:16 render).
		if shot.has("tall") and root.size.y > root.size.x:
			shot = shot.merged(shot.tall, true)
		_set_sky(shot)
		_go_to_place(shot)
		await _lay_out_ground(shot, spawn)
		_set_view(shot_name, shot)
		# A clip played by `film` is set up without drawing (some 200 frames, half a second each without a GPU);
		# the last ones before its first picture are drawn (_take_pictures).
		RenderingServer.render_loop_enabled = keys_only or not shot.has("film")
		await _settle(shot)
		await _act(shot_name, shot)
		await _show_overlays(shot)
		await _open_screens(shot)
		await _open_bag(shot_name, shot)
		if shot.has("cast_by"):
			await _cast_by(shot.cast_by, 0)
		await _build_and_farm(shot)
		await _greenhouse(shot)
		await _gesture_and_death(shot)
		await _open_setup_and_menus(shot)
		await _hold_tip(shot)
		await _hold_thing(shot)
		await _entry_card(shot)
		await _take_pictures(shot_name, shot)
		_clear_after(shot)
	quit()


## The pictures saved: the shot itself, its sweep and its frames.
func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	var company := _has_company(shot) and not keys_only
	# `clear_glass`: no frost over the screen, however hard the frost (as the photo mode clears it).
	main.effects.clear_screen(shot.get("clear_glass", false))
	_company_begin(shot)
	if company:
		_company_step(shot, -int(shot.get("run_up", 45)))
	if shot.get("settle", false):
		# The land round the view all built before the picture and the frames, so they show
		# no ground still coming in: at once (a frame's budget of building is slow at a shot's
		# few frames a second), then what is left a frame at a time (at most a minute of frames).
		main.chunks.build_around()
		for key: Vector2i in main.chunks.dirty_chunks.keys():
			main.chunks.build_chunk(key)
		while not main.chunks.paint_queue.is_empty():
			main.chunks._paint(main.chunks._next_paint())
		# (Nothing is drawn meanwhile but the last few frames: a frame takes long to draw here.)
		RenderingServer.render_loop_enabled = false
		var guard := 0
		while main.chunks.left_to_build() > 0 and guard < 3600:
			guard += 1
			await process_frame
		Journal.info("shot", "settled after " + str(guard) + " frames")
		for i in 30:
			RenderingServer.render_loop_enabled = i >= 24
			await process_frame
	RenderingServer.render_loop_enabled = not look
	if look and main.warmup != null:
		main.warmup = null
		main.hud.set_loading("")
	if shot.get("warm", false):
		# The shaders warmed first (their note covers the middle of the screen).
		while main.warmup != null:
			# Kept awake: a warm-up past CameraRig's idle time would set the view drifting round.
			main.view.wake()
			await process_frame
	if shot.get("no_leaves", false):
		# No leaves blowing over the view (a summer gust tears some off the crowns).
		main.effects.torn.emitting = false
		main.effects.torn.visible = false
		main.effects.leaves.held = true
	# The blueprint's blocks are meshed a few columns a frame in the game: all first.
	for n in main.world_root.get_children():
		if is_instance_valid(n) and n.has_method("finish_blueprint"):
			n.finish_blueprint()
			await process_frame
	# The trees' light is worked out a few trees a frame in the game: all of it first.
	if main.sun_rays != null and main.sun_rays.finish():
		await process_frame
	# `xray` false: no window opens round the player in the crowns and trunks in front
	# of them (the player taken far under the ground for the shaders, after the camera).
	# Under a roof they stay where they are: the view in layers leaves the player whole by
	# that place (sprite.gdshader), else one on a chair has the top of the head cut off.
	var no_xray := func() -> void:
		RenderingServer.global_shader_parameter_set("player_pos",
			main.player.position if main.chunks.layers_on else Vector3(0.0, -1000.0, 0.0))
	if not shot.get("xray", true):
		RenderingServer.frame_pre_draw.connect(no_xray)
		if look:
			RenderingServer.render_loop_enabled = true
			for i in 6:
				await process_frame
		await process_frame
		await process_frame
	if shot.has("wedge") and not keys_only:
		await _fly_over(shot)
	if shot.has("meteor") and not keys_only:
		await _fall(float(shot.meteor))
	if shot.has("whale") and not keys_only:
		await _swim_by(shot.whale)
	if keys_only:
		for k in Lang.keys_shown(root):
			print("KEYS %s: %s" % [shot_name, k])
	else:
		var img := root.get_texture().get_image()
		img.save_png(out_dir.path_join(shot_name + ".png"))
		# Where each young tree's (sapling's, bush's) foot of a row is on the picture, to set it against its mockup.
		for f: Array in places.row_feet if shot.has("young_row") or shot.has("bush_row") else []:
			var px: Vector2 = main.view.image_of(f[1]) * main.view.view_scale + main.view.container.global_position
			print("FOOT %s %s %d %d v%d t%s" % [shot_name, f[0], roundi(px.x), roundi(px.y), f[2], f[3]])
	if _finger_down:
		await _lift_finger()
	main.hud.visible = true
	print("player at ", main.player.position)
	# Frames of the sun moving at the game's speed, 60 a second, to see how the
	# shadows move: <name>-01.png and on.
	for i in (0 if keys_only else shot.get("sweep", 0)):
		main.session.clock.time_of_day += shot.get("sweep_step", 1.0) / (main.session.clock.DAY_LENGTH * 60.0)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join("%s-%02d.png" % [shot_name, i + 1]))
	# Frames as time goes on, `frames_ms` apart, to see what moves (the surf's waves):
	# <name>-b01.png and on, saved once the last is taken, so that saving them does not
	# hold the frames farther apart. An animal to strike is struck now, so they follow
	# the blow from the swing on (the shot itself shows it before).
	if shot.has("strike_animal"):
		await _strike(float(shot.get("slow", 1.0)))
	if shot.has("pack"):
		_let_pack_go(shot)
	if shot.has("stalk"):
		_stalk_go(shot)
	if shot.has("press"):
		# Keys pressed only now, after the shot itself, the game at `slow` of its
		# pace, so the frames that follow catch what they set off (a leap off a raft).
		Engine.time_scale = float(shot.get("slow", 1.0))
		if shot.has("keys"):
			_hold(shot.keys, false)
		_hold(shot.press, true)
	var taken: Array[Image] = []
	# The number of each picture taken (every one, unless `--every`).
	var taken_at: Array[int] = []
	if cast_slot >= 0 or shot.has("cast_by"):
		# A bottle thrown into the sea at frame `cast_frame` (0), at `slow` of the game's pace (SeaPost, _cast_now).
		Engine.time_scale = float(shot.get("slow", 1.0))
	if shot.has("release"):
		# Fireflies let go out of a jar in the hand as the frames begin (Effects.release_fireflies).
		main.effects.release_fireflies(main.player.position + Vector3(0.0, 0.8 * CELL, 0.0))
	if shot.has("quake"):
		# A thunder's shake (Nature._quake): `quake` pixels, 0.9 s, as the frames begin.
		main.view.shake(float(shot.quake), 0.9)
		Engine.time_scale = 0.25
	var walker: Walker = null
	if (shot.has("walk") or shot.has("walks") or shot.has("route")) and not keys_only:
		# The player walks through the frames (Main takes a bot's way as the body's input):
		# `walk` of the walking pace (or on the way of `walks`, _company_step).
		walker = Walker.new(main)
		# East (left to right, as every scene of the teaser goes) unless `walk_way` [x, z] says otherwise.
		var way := Vector2.RIGHT
		if shot.get("walk_way") is Array:
			way = Vector2(shot.walk_way[0], shot.walk_way[1])
		_walk_way = way.normalized()
		main.bot = walker
		# Unhindered by the bag the shots fill (Inventory.speed_factor slows an overloaded one).
		main.character.inventory.heavy = false
		main.host.player.inventory.heavy = false
	var moves := shot.has("pan") or shot.has("track") or shot.has("drift")
	_cam_at = Vector3.INF
	# A clip on ways told frame by frame (_film_frame): the player's (`route`), the camera's (`camera`), other players' (`mates`).
	var film: bool = (shot.has("route") or shot.has("camera") or shot.has("mates")) and not keys_only
	if (moves or film or walker != null or company) and shot.has("frames_every") and not keys_only:
		# A run-up before the first frame: the camera already where it starts, the shadows and the land round the
		# view caught up (the first frames showed the player without a shadow as the camera jumped to its start),
		# and the walker in its stride for its last WALK_LEAD frames (a short way: what stands ahead is where it
		# was put for the first frame), or for as many as `walk_lead` names (a trail of footprints behind them).
		if shot.has("ride_from"):
			# `ride_from` [x, z]: the vessel (`ride`) starts its run-up at this cell. A river's flow carries it off while the
			# land settles, how far goes by how long that takes.
			main.player.position = Vector3(shot.ride_from[0] * CELL, main.player.position.y, shot.ride_from[1] * CELL)
			main.host.player.teleport(main.player.position)
		var lead := int(shot.get("walk_lead", WALK_LEAD))
		var run_up := maxi(int(shot.get("run_up", 45)), lead)
		for k in run_up:
			if film:
				_film_frame(shot, k - run_up)
				for act: Array in shot.get("acts", []):
					# What is done before the first frame (the frames of `acts` below 0).
					if k - run_up >= int(act[0]) and k - run_up <= int(act[1]):
						_clip_act(act, k - run_up, shot.get("hud", true))
			if walker != null and shot.has("route"):
				walker.way = _route_push(shot.route, k - run_up)
			elif walker != null and k >= run_up - lead:
				# By `walk_plan` too, its frames below 0 (the way down a beach to the water).
				walker.way = _planned_way(shot, k - run_up) if shot.has("walk_plan") else \
					_walk_way * float(shot.get("walk", 0.0))
			if shot.has("surf"):
				# The surf waits at its first frame's wave, so no wave washes the trail before the clip.
				main.sky.surf_clock = float(shot.surf)
			if moves:
				_aim_pan(shot, 0)
			_tell_clock(shot)
			RenderingServer.render_loop_enabled = k >= run_up - RUN_UP_DRAWN
			if company:
				_company_step(shot, k - run_up)
			await process_frame
	elif walker != null:
		walker.way = _walk_way * float(shot.get("walk", 0.0))
	for act: Array in shot.get("acts", []):
		if str(act[2]) == "die" and not keys_only:
			# The falls' sheet built before the frames (Player._redraw builds it only once the body is dead, over
			# frames in which it stands), so the body falls the moment it dies.
			var pl = main.player
			var fig = pl.Figure.new(pl.look, pl.held)
			fig.falls = true
			while not fig.step():
				pass
			pl._sheets[str(pl.look) + str(pl.held) + "|falls"] = fig.target
	if shot.has("comes") and not keys_only:
		await _come(int(shot.comes), shot.get("at", []))
	clip_feet = Vector3i((main.player.position / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	# `no_marks`: nothing hangs over the player's head (a gesture's icon, the letters of sleep).
	main.player.marks_off = shot.get("no_marks", false)
	var next := Time.get_ticks_msec()
	# The frames with the interface as the shot has it.
	# (The photo mode keeps the HUD hidden: PhotoMode.enter.)
	main.hud.visible = (shot.get("hud", true) or shot.has("hud_only") or not shot.has("frames_every")) and not main.hud.photo_on()
	# Without the interface no frame of the cells the hands work either (Cursor), but what a stroke of the build mode
	# would build is what its clip shows.
	var cursor_layers := [main.cursor.layers, main.cursor._bodies.layers]
	if not main.hud.visible:
		main.cursor.layers = 0
		if not shot.has("build_mode"):
			main.cursor._bodies.layers = 0
	var only: Array = shot.get("frames_only", [])
	# `film`: a function of the shots' script plays the clip a frame at a time (taps, the stick, the day: Film).
	var hand: Film = null
	if shot.has("film") and not keys_only:
		hand = Film.new(self, shot)
		await hand.start()
	for i in (0 if keys_only else shot.get("frames_every", 0)):
		next += int(shot.get("frames_ms", 500))
		if not only.is_empty():
			# `frames_only` [frame, ...]: a look at a clip's staging, only these frames of it drawn and saved.
			RenderingServer.render_loop_enabled = i in only or i + 1 in only
		if i == int(shot.get("cast_frame", 0)):
			_cast_now(shot)
		# `aim_grow` [frames, let go]: the weapon drawn (shot key `aim`) grows to the full over that many frames and
		# is let go at that frame, the shot flying (WeaponAim.release).
		if shot.has("aim_grow"):
			var aim_g: Array = shot.aim_grow
			if i < int(aim_g[1]):
				main.controls.aim.pinned = minf(1.0, float(i) / float(aim_g[0]))
			elif i == int(aim_g[1]):
				main.controls.aim.pinned = -1.0
				# A blow held on is struck by itself with the press gone (WeaponAim._charge_step).
				if not main.controls.aim.charging:
					main.controls.aim.release()
		# `gusts`: [[frame, wind], ...], the wind (the weathers' scale) set at once from that frame on (the kite).
		for g: Array in shot.get("gusts", []):
			if int(g[0]) == i:
				main.session.clock.real_wind = float(g[1])
				main.session.clock.storm_wind = float(g[1])
		if shot.has("day_lapse"):
			_lapse_day(shot, i)
		# `redye`: [[frame, dx, dz, dye], ...], the thing set down nearest that many cells off the player dyed at that
		# frame as a vat near dyes it (Placed.dye, Workshop.redye_placed): furniture dyed where it stands.
		for rd: Array in shot.get("redye", []):
			if int(rd[0]) == i:
				var aim: Vector3 = main.player.position / main.CELL + Vector3(rd[1], 0.0, rd[2])
				var near_e: Dictionary = {}
				for e: Dictionary in main.session.placed.things:
					if near_e.is_empty() or main.session.placed.center(e).distance_to(aim * main.CELL) \
							< main.session.placed.center(near_e).distance_to(aim * main.CELL):
						near_e = e
				if not near_e.is_empty():
					main.session.placed.dye(main.host.player, near_e, str(rd[3]))
		if shot.has("photo") and shot.photo.has("cycle"):
			# The photo mode's filter changes through the clip: `cycle` [every, [filter, ...]] (PhotoMode.FILTERS).
			var cy: Array = shot.photo.cycle
			if i % int(cy[0]) == 0:
				main.hud.photo._set_filter(int(cy[1][(i / int(cy[0])) % cy[1].size()]))
		if shot.has("spin_step"):
			# The camera a step further round (held in its smooth turn, see `spin`), the culling
			# boxes holding the views ahead the way it turns (CameraRig._spin_on).
			main.view.turn += deg_to_rad(shot.spin_step * _pace(shot, i))
			main.view._hold = 1 if shot.spin_step > 0.0 else -1
			main.view._spin_on()
			main.view._hold = 0
		if moves:
			_aim_pan(shot, i)
		if film:
			_film_frame(shot, i)
		if walker != null and shot.has("route"):
			walker.way = _route_push(shot.route, i)
		if walker != null and shot.has("walk_clock"):
			# The legs on the teaser's clock (`walk_clock`, its seconds at the first frame), at the walking pace's
			# share: the steps of one scene go on in the next across the crossfade, the player standing on the
			# same spot of the picture (`track`).
			# `walk_rate`: the legs' share of their full pace, the same in every scene (as they go at `walk` on
			# open level ground; printed below as the gait).
			main.player.anim_time = (float(shot.walk_clock) + i * root.get_process_delta_time()) \
				* float(shot.get("walk_rate", shot.walk))
		if walker != null and i == 0:
			print("walk gait ", main.player.gait, " at ", main.player.position)
		if walker != null and shot.has("walk_ease"):
			# The walker slows from its pace to a stop between the frames `walk_ease` [first, last].
			var we: Array = shot.walk_ease
			walker.way = _walk_way * float(shot.walk) * (1.0 - smoothstep(float(we[0]), float(we[1]), float(i)))
		if i == 0 and shot.get("cam_hold") is Array:
			# The camera stays put from the first frame, `cam_hold` [x, z] cells off the player, and the walker
			# crosses the picture (the arcs of a skater's carve show against the land).
			main.view.free_at = main.player.position + Vector3(shot.cam_hold[0], 0.5, shot.cam_hold[1]) * Vector3(CELL, 1.0, CELL)
			main.view.cam_target = PixelView.screen_plane(main.view.free_at)
		if walker != null and shot.has("walk_turns"):
			# The walker pushes another way from these frames on (`walk_turns`: [[frame, x, z], ...]).
			for wt: Array in shot.walk_turns:
				if int(wt[0]) == i:
					_walk_way = Vector2(wt[1], wt[2]).normalized()
					walker.way = _walk_way * float(shot.walk)
		if walker != null and shot.has("walk_pace"):
			# The walker's pace through the clip, a share of `walk`, eased from one frame to the next (`walk_pace` [[frame, share], ...]).
			walker.way = _walk_way * float(shot.walk) * _eased(shot.walk_pace, i)
		if walker != null and shot.has("walk_plan"):
			walker.way = _planned_way(shot, i)
		if walker != null and i == int(shot.get("walk_stop", -1)):
			# The walker stops at this frame and stands for the rest (`walk_stop`).
			walker.way = Vector2.ZERO
		if i == 0 and shot.has("surf"):
			# `surf`: the surf's clock at the first frame, in waves (Sky.surf_clock): its fourth wave of seven is the
			# biggest, a wave runs up the sand in its first quarter.
			main.sky.surf_clock = float(shot.surf)
		if i == 0 and shot.get("beasts_hold", false):
			# The "free" beasts go about their life from here (`beasts_hold`).
			_let_pack_go(shot)
		if shot.has("wind_turn"):
			# The wind turns smoothly from `wind` to `wind_turn` [angle, first frame, last frame] (the vanes follow).
			var wt: Array = shot.wind_turn
			var k := smoothstep(float(wt[1]), float(wt[2]), float(i))
			main.session.clock.wind_to = lerp_angle(float(shot.get("wind", 0.0)), float(wt[0]), k)
			main.session.clock.wind_angle = main.session.clock.wind_to
		if i == int(shot.get("ice_break", -1)):
			# The thin ice under the player gives way at this frame (Ice.break_at, as Ice.step_thin does), and the
			# columns round the feet too: thick ice beside a thin hole held up the feet that reached over it.
			var col := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
			main.session.ice.break_at(col)
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					main.world.ice_holes[col + Vector2i(dx, dz)] = main.session.clock.now()
			main.session.ice.changed.emit()
		for act: Array in shot.get("acts", []):
			# A thing done through the frames [first, last, what, ...]: the player's own hands at their pace.
			if i >= int(act[0]) and i <= int(act[1]) and not _build_act(act, i) and not _yard_act(act, i):
				_clip_act(act, i, shot.get("hud", true))
				if str(act[2]) == "days":
					_pass_days(act, i)
			elif i == int(act[1]) + 1 and str(act[2]) == "hold":
				main.controls.action_held = false
		if not shot.get("acts", []).is_empty():
			# The figure with what the acts gave it (a tool, looks) at once: its sheet is built a part a frame, and a
			# clip has fewer frames a second than the game.
			while main.player.dressing():
				main.player.build_step()
		if company:
			_company_step(shot, i)
		if shot.has("duel_film"):
			# A duel on its own clock, a step a frame, the world standing still (`duel_film`: frames a second).
			_duel_film(main, i, float(shot.duel_film), int(shot.frames_every), shot.get("duel_end", "won"))
		if hand != null:
			hand.play(i)
		if i in shot.get("strikes", []):
			# A lightning flash and bolt at this frame (Sky._update_lightning strikes at random).
			main.sky.flash = 1.0
			main.effects.strike(main.view.cam_target, main.player.position.y, 1.0)
		if only.is_empty():
			RenderingServer.render_loop_enabled = i % every == 0
		_tell_clock(shot)
		await process_frame
		while Time.get_ticks_msec() < next:
			await process_frame
		if not RenderingServer.render_loop_enabled:
			continue
		if shot.get("built", false):
			_land_built()
		var frame := root.get_texture().get_image() if only.is_empty() or i in only else null
		if frame != null and shot.get("frames_crop") is Array:
			# Only this part of each frame [x, y, w, h] (a long clip of the interface).
			var c: Array = shot.frames_crop
			frame = frame.get_region(Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])))
		taken.append(frame)
		taken_at.append(i + 1)
		print("frame b%02d at %d ms" % [i + 1, Time.get_ticks_msec()])
	RenderingServer.render_loop_enabled = true
	main.cursor.layers = cursor_layers[0]
	main.cursor._bodies.layers = cursor_layers[1]
	_tell_clock({})
	if not shot.get("acts", []).is_empty():
		main.controls.action_held = false
	main.hud.visible = true
	if hand != null:
		hand.end()
	_company_end(shot)
	# (`xray` false holds for the frames too: a turn round a tree kept the window open in its crown.)
	if RenderingServer.frame_pre_draw.is_connected(no_xray):
		RenderingServer.frame_pre_draw.disconnect(no_xray)
		# The camera gives the player's place again, though it has not moved (CameraRig.send_player_pos).
		main.view.player_pos_sent = Vector3.INF
	if walker != null:
		print("player end at ", main.player.position)
	if shot.has("walk") or shot.has("route"):
		main.bot = null
	_film_end()
	if shot.has("quake"):
		Engine.time_scale = 1.0
	if shot.has("press"):
		_hold(shot.press, false)
		Engine.time_scale = 1.0
	for i in taken.size():
		if taken[i] == null:
			continue
		taken[i].save_png(out_dir.path_join("%s-b%02d.png" % [shot_name, taken_at[i]]))
	if shot.has("stalk"):
		main.hud.stick.value = Vector2.ZERO
	if shot.has("stick_touch"):
		var up := InputEventScreenTouch.new()
		main.hud.stick.take(up, Vector2.ZERO)
	if shot.has("ore_sense") or shot.has("chop_tree") or shot.has("shake_tree") or shot.has("fell_chop") or shot.has("strike_animal") or shot.has("pack") or shot.has("stalk"):
		Engine.time_scale = 1.0
		main.render_toggles.set_hidden("chunks: grass", false)
	main.creatures.set_process(true)
	if shot.has("keys"):
		_hold(shot.keys, false)
	if setup != null:
		setup.queue_free()
		main.settings.values.world_mods_off = mods_off
	if shot.has("main_menu"):
		_stop_host()
		main.menu.get_parent().queue_free()
		main.menu = null
		main.hud.visible = true
	if shot.get("map", false):
		main.hud.map_view.close()
	main.host.player.sacks.clear()
	main.markers.from_dict({})
	print("saved ", shot_name)


## Lets the days of act `act` ("days") fly by at frame `i`: the game's clock at a pace that rises and falls away again, the
## body kept as full as the act says and otherwise well, its fire burning on.
func _pass_days(act: Array, i: int) -> void:
	var frames := int(act[1]) - int(act[0]) + 1
	var u := (i - int(act[0]) + 0.5) / float(frames)
	var clock = main.session.clock
	# The pace rises over DAYS_UP of the time and falls away over DAYS_DOWN of it.
	var pace := smoothstep(0.0, DAYS_UP, u) * (1.0 - smoothstep(1.0 - DAYS_DOWN, 1.0, u)) / (1.0 - (DAYS_UP + DAYS_DOWN) * 0.5)
	var seconds: float = frames * root.get_process_delta_time()
	clock.time_speed = float(act[3]) / seconds * pace * clock.DAY_LENGTH if i < int(act[1]) else 0.0
	# The light moves at every frame: the server's clock goes by its ticks (20 a second, every other frame of a clip),
	# so the hour shown is this sum, laid over the client's clock as the photo mode's is till the shot ends, and the
	# sky is worked out at every frame, not ten times a second (Sky.SLOW_STEP).
	if i == int(act[0]):
		_hour_shown = main.clock.day + main.clock.sun_time()
	var part := float(act[3]) * pace / frames / DAYS_PARTS / _day_pace_mean()
	for k in DAYS_PARTS:
		_hour_shown += part * _day_pace(_hour_shown)
	main.clock.set_look({&"day": floori(_hour_shown), &"time_of_day": main.clock.time_at_sun(fposmod(_hour_shown, 1.0))})
	main.sky.every_frame = i < int(act[1])
	var body = main.host.player.vitals
	body.satiety = float(act[4])
	body.water = body.MAX
	body.energy = body.MAX
	body.health = body.most


## The pace of the act "days" at hour `t` (days by the sun, which rises at 0.25 and sets at 0.75): slow as the sun crosses
## the horizon, so that the light falls and comes back through some frames of the clip, not in one, and quicker by night.
static func _day_pace(t: float) -> float:
	var from_noon := absf(fposmod(t, 1.0) - 0.5)
	return lerpf(DAYS_LINGER, DAYS_NIGHT if from_noon > 0.25 else 1.0, smoothstep(0.0, DAYS_NEAR, absf(from_noon - 0.25)))


## What _day_pace is divided by for a day to take as long as at an even pace: the pace that comes to over a whole day.
static func _day_pace_mean() -> float:
	var took := 0.0
	for k in 200:
		took += 1.0 / _day_pace((k + 0.5) / 200.0)
	return 200.0 / took


## The value of `keys` [[frame, value], ...] at frame `i`, eased from each to the next.
static func _eased(keys: Array, i: int) -> float:
	var was: Array = keys[0]
	for k: Array in keys:
		if i < int(k[0]):
			return lerpf(float(was[1]), float(k[1]), smoothstep(float(was[0]), float(k[0]), float(i)))
		was = k
	return float(was[1])


## The next frame of a clip without waits (`frames_ms` 0) told to the clip's clock (tools/promo/clip_clock.c, which
## make_weekly.py runs the game with; its file is $CLIP_CLOCK), so that what asks the machine's clock (a beast's fall,
## a float) goes at the clip's pace however slowly the frames are drawn. `shot` {}: the clip is over.
func _tell_clock(shot: Dictionary) -> void:
	if _clock_file == null:
		if not OS.has_environment("CLIP_CLOCK"):
			return
		_clock_file = FileAccess.open(OS.get_environment("CLIP_CLOCK"), FileAccess.READ_WRITE)
		if _clock_file == null:
			return
	_clock_frame = _clock_frame + 1 if int(shot.get("frames_ms", 500)) == 0 else 0
	_clock_file.seek(0)
	_clock_file.store_64(_clock_frame)
	_clock_file.flush()


## What a shot left set undone before the next.
func _clear_after(shot: Dictionary) -> void:
	for e in added_fires:
		main.session.placed._remove(e)
	added_fires.clear()
	main.clock.set_look({})
	if not places.out_fire.is_empty():
		places.out_fire.lit = true
		main.session.placed.lit_changed.emit(places.out_fire)
		places.out_fire = {}
	if shot.get("fire_blocks", false) or shot.get("fire_room", false) or shot.get("copper_moss", false) or shot.has("blocks"):
		places.unwall_cells(main.world)
	if shot.get("wall", false) or shot.get("trench", false):
		places.unwall(main.world, Vector3i((main.player.position / CELL).floor()))
	if shot.get("no_leaves", false):
		main.effects.torn.visible = true
		main.effects.leaves.held = false
	if shot.get("controls_card", false) or shot.has("server_card"):
		main.hud.cards.close()
	# The texts in another language than English (`lang`, a code of Lang.LANGS), back to English after.
	Lang.use(shot.get("lang", "en"))
	main.settings.set_value("ui_size", shot.get("ui_size", 2))
	main.settings.set_value("control_size", shot.get("control_size", 2))
	# «Витрина интерфейса» goes with its shot (it would cover the next one), before
	# the window under it closes (it shows that one again).
	for c in main.hud.get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("ui_gallery.gd"):
			c.close()
	if shot.get("menu", false):
		main.hud.toggle_menu()
	if shot.get("test", false):
		main.hud.toggle_test()
	if shot.has("on_server"):
		# Alone in the world again.
		_stop_host()
		main.link.join_url = ""
		main.link.may_cheat = false
		main.settings.testing_unlocked = false
		main.hud.show_testing()
	if shot.get("searched", false):
		main.hud.chest_marks.seek.follow(["", "", ""])
	if shot.get("bag", false) and not shot.get("searched", false) or shot.get("chest", false) or shot.get("chests", false) or shot.get("campfire", false) \
			or (shot.get("craft", false) and not shot.get("closed", false)) or shot.get("rights", false) \
			or shot.get("team_panel", false):
		main.hud.toggle_bag()
	for type: String in shot.get("store_types", {}).get("fold", []):
		main.settings.set_folded(type, false)
	# Things laid out in the bag to be looked at turned its sorting off (ShotBag).
	main.settings.set_bag_switch("auto", 1)
	if main.hud.sign_window != null:
		main.hud.sign_window.close()
	if main.hud.stats_window != null:
		main.hud.stats_window.back()
	if main.hud.gesture_wheel != null:
		main.hud.gesture_wheel.close()
	main.player.set_gesture("")
	if shot.get("free", false) or shot.get("give_all", false):
		main.settings.set_free_items(false)
	if shot.get("craft", false):
		while not main.host.workshop.queue.jobs.is_empty():
			main.host.workshop.queue.cancel(0)
		for e in main.session.placed.things.duplicate():
			if e.item in ["tools:workbench", "tools:kiln", "tools:forge", "tools:loom", "tools:potters_wheel", "tools:bloomery", "tools:anvil", "tools:drying_rack"]:
				main.session.placed.take_up(main.host.player, e)
		main.host.player.inventory.take_all()
	if shot.get("chest", false):
		main.session.placed.chest_items.take_all()
	if shot.has("wear") and shot.get("hud", true) == false:
		# The bag emptied after a dressed view (a presentation's run dresses every shot).
		main.host.player.inventory.take_all()
	if shot.get("gather", false) or shot.get("work", false):
		main.host.player.inventory.take_all()
		main.host.player.vitals.revive(1.0)
	if shot.get("death", false):
		main.death_screen.revive(main.host.player.home)
	if shot.get("work", false):
		main.settings.set_value("pickup", 0)
		main.controls.hold("")
		main.controls._cursor_clock = 0.0


## The camera set off the player for frame `i`: `track` cells the way the player walks (`walk`, east when they do not;
## less than 0 behind them, so they stand on that spot of the picture however they go), and a glide (`pan`): `pan`
## [x, z] cells (x east, z south) over the frames, or a number of cells that way, at an even pace (see _pace), the
## camera `track` off the player halfway. The camera's target is set off the player so that this frame's glide
## toward the player (CameraRig.update, a lerp by delta × 6) lands it there.
## A thing the player does at a frame of the clip (`acts` [first, last, what, ...], every frame between):
## "hold" [near] holds the action button, let go after the last frame, or as soon as a beast is within `near` cells: a
## bow drawn and shot, a sword's strong blow, a rod cast or pulled (a frame's press), a tree chopped, all as the game
## does them; "go" [kind, dx, dz] sends the beasts of that kind at a walk to the spot that many cells off the player,
## "provoke" [kind] sets them on the player (Wildlife, as one hurt or warned in vain goes for them); "work"
## [dx, dy, dz] taps the cell that many off the player's first place and holds the finger there (Controls.dig_at: the
## right tool comes to the hand by itself); "take" [item] takes it from the bag into the hand; "turn" [facing] turns
## the player to that side ("s" the viewer); "lure" [kind, dx, dz] sets a fish that many cells off the float on its way
## to it (Fishing); "days" [days, satiety] lets that many days fly by (the clock's pace, eased at both ends), the body
## kept that full (_pass_days);
## "build" holds the build mode's action button (Controls.build_step: a ghost cell built at the hands' pace);
## "chop" [dx, dz] strikes the tree nearest that many cells off the player's first place with the hand's tool
## until it falls (Controls.dig_at, as a held button does); "die" [fall, look] the player dies there, falling
## that way (Player.DEATHS), the world in that death's look (DeathFx.LOOKS); "haste" [scale] the hands work that much faster from there (a time-lapse of building);
## "cells" [[[dx, dy, dz], ...], rest] digs those cells off the feet's first cell (dy -1 the ground under them) one after
## another with the hand's tool, `rest` frames at least from strike to strike; "rope" throws the rope with a hook in the
## hand onto the cliff ahead; "tap_cell" [dx, dy, dz] taps that cell off the feet's once (water with bare hands: a drink);
## "swing" swings the hand's tool; "dig" strikes the wet sand the `shellfish` key found with it until it is dug; "drink" [mugs]
## drinks; "train" [dx, dz] shoots at the straw target or strikes the straw dummy that many cells off; "jump" holds
## the jump button till its last frame.
func _clip_act(act: Array, i: int, shot_hud: bool) -> void:
	var first := i == int(act[0])
	match str(act[2]):
		"dig":
			if main.controls.cooldown > 0.0 or main.world.get_cell(shell_cell.x, shell_cell.y, shell_cell.z) == Mat.AIR:
				return
			main.controls.dig_at(shell_cell, Vector3i(0, 1, 0))
			main.player.work("", 500.0)
		"cells":
			if first:
				_cells_from = Vector3i((main.player.position / CELL + Vector3(0.0, 0.01, 0.0)).floor())
				_cells_n = 0
				_cells_rest = 0
			_cells_rest -= 1
			if main.controls.cooldown > 0.0 or _cells_rest > 0:
				return
			var cells: Array = act[3]
			while _cells_n < cells.size():
				var c: Vector3i = _cells_from + Vector3i(int(cells[_cells_n][0]), int(cells[_cells_n][1]), int(cells[_cells_n][2]))
				if main.world.is_solid(c.x, c.y, c.z):
					main.controls.dig_at(c, Vector3i(0, 0, 1) if main.world.is_solid(c.x, c.y + 1, c.z) else Vector3i(0, 1, 0))
					_cells_rest = int(act[4]) if act.size() > 4 else 0
					return
				_cells_n += 1
		"rope":
			# As a tap on the cliff's face throws it (Controls._throw_rope): the first solid cell a level over the feet
			# within four cells the way the player faces.
			if not first:
				return
			var feet := Vector3i((main.player.position / CELL + Vector3(0.0, 0.01, 0.0)).floor())
			var ahead: Vector3i = {"e": Vector3i(1, 0, 0), "w": Vector3i(-1, 0, 0), "s": Vector3i(0, 0, 1)}.get(main.player.facing, Vector3i(0, 0, -1))
			for k in range(1, 5):
				var c := feet + ahead * k + Vector3i(0, 1, 0)
				if main.world.is_solid(c.x, c.y, c.z):
					main.controls.cooldown = 0.5
					main.net.request(load("res://src/shared/net/protocol.gd").ROPE_THROW, [c])
					return
		"tap_cell":
			# A tap on that one cell off the feet's (its top): with bare hands on water a drink.
			if first:
				var at_feet := Vector3i((main.player.position / CELL + Vector3(0.0, 0.01, 0.0)).floor())
				main.controls.cooldown = 0.0
				main.controls.dig_at(at_feet + Vector3i(int(act[3][0]), int(act[3][1]), int(act[3][2])), Vector3i(0, 1, 0))
		"swing":
			main.player.work("", 500.0)
		"hold":
			if first:
				_let_go = false
			if act.size() > 3 and main.session.wildlife.animals.any(func(a) -> bool:
				return not a.gone and a.pos.distance_to(main.player.position) <= float(act[3]) * CELL):
				_let_go = true
			main.controls.action_held = not _let_go
		"go":
			if first:
				for a in main.session.wildlife.animals:
					if a.kind == str(act[3]) and not a.gone:
						a.state = "wander"
						a.idle = 0.0
						a.target = main.player.position + Vector3(float(act[4]), 0.0, float(act[5])) * CELL
		"provoke":
			if first:
				var life = main.session.wildlife
				for a in life.animals:
					if a.kind == str(act[3]) and not a.gone:
						a.think = 0.0
						life._go_for(a, main.host.player, false)
		"work":
			if first:
				_work_from = main.controls.feet()
			if main.controls.cooldown <= 0.0:
				var cell: Vector3i = _work_from + Vector3i(int(act[3]), int(act[4]), int(act[5]))
				if main.world.get_cell(cell.x, cell.y, cell.z) != Mat.AIR:
					main.player.facing = SpriteSheet.direction_of(Vector2(float(act[3]), float(act[5])))
					main.controls.dig_at(cell, Vector3i(-signi(int(act[3])), 0, 0 if int(act[3]) != 0 else -signi(int(act[5]))))
		"take":
			if first:
				main.controls.hold(str(act[3]))
		"turn":
			if first:
				main.player.facing = str(act[3])
		"lure":
			var line = main.session.fishing.lines.get(main.host.player)
			if first and line != null:
				var life = main.session.wildlife
				var from: Vector3 = line.at + Vector3(float(act[4]), 0.0, float(act[5])) * CELL
				from.y = line.at.y - life.DIP * CELL
				line.fish = life._add(str(act[3]), from)
				line.fish.bait = line.at
				line.fish.think = 0.0
		"build":
			main.controls.build_step()
		"haste":
			# The hands' work that much faster from here, as the playtest pace of work does (Character.haste).
			main.host.player.haste = float(act[3])
		"jump":
			main.controls.jump_held = i < int(act[1])
		"chop":
			if first:
				_chop_from = Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
			if main.controls.cooldown > 0.0:
				return
			var aim := _chop_from + Vector2i(int(act[3]), int(act[4]))
			var best := Vector2i.ZERO
			var best_d := 1 << 30
			for col: Vector2i in main.world.trees:
				var d := (col - aim).length_squared()
				if d < best_d and main.world.log_col(col.x, col.y) != 0:
					best_d = d
					best = col
			if best_d > 16:
				return
			var logs: int = main.world.log_col(best.x, best.y)
			var foot := WorldData.level_of(logs & -logs)
			var side := Vector2(_chop_from - best).normalized()
			main.controls.dig_at(Vector3i(best.x, foot + 1, best.y), Vector3i(roundi(side.x), 0, roundi(side.y)))
		"wall":
			# [dx0, dz0, dx1, dz1, high]: at the first frame a stone wall that high over the ground on that box of cells off
			# the player (the way round it, tap_far).
			if not first:
				return
			var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
			for z in range(from.y + int(act[4]), from.y + int(act[6]) + 1):
				for x in range(from.x + int(act[3]), from.x + int(act[5]) + 1):
					var y0 := int(main.world.surface_y(x, z))
					for y in range(y0, y0 + int(act[7])):
						main.world.set_cell(x, y, z, Mat.STONE)
						main.chunks.on_cell_changed(Vector3i(x, y, z))
		"tap_ground":
			# [dx, dz]: at the first frame a finger taps the ground that many cells off the player (Controls.tap): far
			# off, the body walks onto it (TapWalk).
			if not first:
				return
			var c := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL)) + Vector2i(int(act[3]), int(act[4]))
			var top := Vector3(c.x + 0.5, main.world.surface_y(c.x, c.y), c.y + 0.5) * CELL
			main.controls.tap(main.controls.active, main.view.screen_of(top))
		"tap_far":
			# [dx, dz]: at the first frame a finger taps the trunk of the tree nearest that many cells off the player
			# (Controls.tap): beyond the reach the body walks there and chops it (TapWalk, backlog 2м item 7).
			if not first:
				return
			var from := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
			var aim := from + Vector2i(int(act[3]), int(act[4]))
			var best := Vector2i.ZERO
			var best_d := 1 << 30
			for col: Vector2i in main.world.trees:
				var d := (col - aim).length_squared()
				if d < best_d and main.world.log_col(col.x, col.y) != 0:
					best_d = d
					best = col
			var logs: int = main.world.log_col(best.x, best.y)
			var trunk := Vector3(best.x + 0.5, WorldData.level_of(logs & -logs) + 1.5, best.y + 0.5) * CELL
			main.controls.tap(main.controls.active, main.view.screen_of(trunk))
		"leap":
			# [n]: the n-th nearest fish of a run leaps at that frame: up the fall it waits under, or out of flat water.
			if first:
				var life = main.session.wildlife
				var brought: Dictionary = load("res://src/shared/content/phenomena.gd").BROUGHT
				var near: Array = life.animals.filter(func(a) -> bool: return brought.has(a.kind) and a.hop <= 0.0)
				near.sort_custom(func(a, b) -> bool:
					return a.pos.distance_squared_to(main.player.position) < b.pos.distance_squared_to(main.player.position))
				if int(act[3]) < near.size():
					var a = near[int(act[3])]
					if a.under:
						a.leap_rest = 0.0
						a.think = 0.0
					else:
						life._spring(a, a.course, 0.0)
		"spear":
			# [dx, dz]: the nearest fish of a run (Phenomena.BROUGHT) swims to that many cells off the player, and the leister in the hand
			# is thrust at the first in reach, a thrust at a time through those frames, till one is taken.
			if first:
				_speared = false
			if _speared:
				return
			var hp = main.host.player
			var brought: Dictionary = load("res://src/shared/content/phenomena.gd").BROUGHT
			var near: Array = main.session.wildlife.animals.filter(func(a) -> bool: return brought.has(a.kind))
			near.sort_custom(func(a, b) -> bool: return a.pos.distance_squared_to(hp.position) < b.pos.distance_squared_to(hp.position))
			if act.size() > 4 and not near.is_empty() and near[0].lift <= 0.0:
				near[0].think = 1.0
				near[0].idle = 0.0
				near[0].state = "wander"
				near[0].target = hp.position + Vector3(float(act[3]), 0.0, float(act[4])) * CELL
			if main.controls.cooldown > 0.0:
				return
			var ways := {"e": Vector2i(1, 0), "s": Vector2i(0, 1), "w": Vector2i(-1, 0), "n": Vector2i(0, -1)}
			var side := ""
			for w: String in ways:
				if side == "" and load("res://src/shared/game/hands/fishing.gd").leister_fish(near, main.session.world, hp.position,
						float(hp.tool().reach) * CELL, Vector2(ways[w])) != null:
					side = w
			if side == "":
				return
			main.player.facing = side
			hp.facing = ways[side]
			main.controls.act_in_front()
			for n: Array in main.session.actions._thrusts:
				_speared = _speared or n[0] == hp and n[3]
		"cry":
			# [kind, n, seconds]: the n-th beast of that kind cries out (a wolf raises its muzzle and howls, Creatures.cry).
			if first:
				var same: Array = main.wildlife.animals.filter(func(a) -> bool: return a.kind == str(act[3]) and not a.gone)
				if int(act[4]) < same.size():
					main.creatures.cry(same[int(act[4])], float(act[5]))
		"drink":
			# [mugs]: that much strong drink at this frame (Vitals.drink_strong): the reel and the blur come in from here.
			if first:
				main.host.player.vitals.drink_strong(float(act[3]))
		"train":
			# [dx, dz]: a shot at the straw target (a bow or a sling in hand) or a blow at the straw dummy that many
			# cells off the player's first place, as a tap on it does (Controls._training_aim, dig_at).
			if first:
				_chop_from = Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
			if main.controls.cooldown > 0.0:
				return
			var c := _chop_from + Vector2i(int(act[3]), int(act[4]))
			main.controls.dig_at(Vector3i(c.x, int(main.world.surface_y(c.x, c.y)), c.y), Vector3i(0, 0, 1))
		"front":
			# One press of the action button at the first frame, facing [3] ("e", "s", ...): a net swung at a
			# butterfly, fireflies caught into a jar (WorldActions.act_in_front), as a tap does.
			# [4]: only while that is still in the hand (a jar that caught its fireflies is pressed no more).
			if first and (act.size() < 5 or main.controls.held() == str(act[4])):
				if act.size() > 3:
					main.player.facing = str(act[3])
					main.host.player.facing = {"e": Vector2i(1, 0), "w": Vector2i(-1, 0), "n": Vector2i(0, -1),
						"s": Vector2i(0, 1)}.get(str(act[3]), Vector2i(0, 1))
				main.controls.cooldown = 0.0
				main.controls.act_in_front()
		"gesture":
			# The gesture [3] (Gestures, a cold's "sneeze" too) made through these frames by the player, or by the one
			# of number [4] among the others (`away`); its icon and its end go by the clip's clock, a frame taking
			# longer to draw than it lasts.
			var made := str(act[3]) if i < int(act[1]) else ""
			var fig = main.player
			if act.size() > 4:
				var one: Dictionary = main.others.people[10 + int(act[4])]
				one.snaps[-1][1][17] = made
				fig = one.figure
			fig.set_gesture(made)
			fig._gesture_from = Time.get_ticks_msec() / 1000.0 - (i - int(act[0])) * root.get_process_delta_time()
		"shake":
			# The tree the shot stood the player by (`shake_tree`) shaken with bare hands at this frame.
			if first:
				main.controls.cooldown = 0.0
				main.controls.dig_at(shake_at, Vector3i(0, 0, 1))
		"die":
			if first:
				main.player.death_force = str(act[3]) if act.size() > 3 else ""
				# A death's look named (DeathFx.LOOKS), else one at random.
				main.death_fx.force = str(act[4]) if act.size() > 4 else ""
				main.host.player.vitals.health = 0.0
			# The death window kept off a clip without the interface (the world's own dimming stays).
			main.death_screen.modulate.a = 1.0 if shot_hud else 0.0
		_:
			# The garden's: "tend", "sweep", "tree", "farm", "grow", "weeds", "giant", "sprout" (shot_build.gd _garden_act).
			_garden_act(act, first)


## Sends a wedge of birds over the player, straight north or south as the phenomenon held flies: the shot's `wedge` [the
## kind, how many, how many cells on its way from the player its leader is drawn]; those that came by themselves are gone.
func _fly_over(shot: Dictionary) -> void:
	var life = main.host.session.wildlife
	var who = main.host.player
	life._held[shot.phenomenon] = INF
	for other in life.flocks.values():
		for a in other.birds.duplicate():
			life._remove(a)
	life.flocks.clear()
	var f = life.send_flock(load("res://src/shared/content/phenomena.gd").get_record(shot.phenomenon), who, shot.wedge[0], shot.wedge[1], 0)
	f.way = Vector2(0.0, signf(f.way.y))
	f.course = f.way
	# A height is drawn as far up the picture as it is high: the wedge flies that much nearer to its lower edge.
	f.at = Vector2(who.position.x, who.position.z + f.high - who.position.y)
	f.high = life._over_ground(f) + life.FLOCK_HIGH
	f.at = Vector2(who.position.x, who.position.z + f.high - who.position.y) + f.way * (float(shot.wedge[2]) * CELL - f.speed * WEDGE_LEAD)
	var left := WEDGE_LEAD
	RenderingServer.render_loop_enabled = false
	while left > 0.0:
		main.view.wake()
		await process_frame
		left -= root.get_process_delta_time()
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame


## Has a stone fall from the sky before the player (Meteorites) and waits undrawn till `seconds` after it is first seen (the
## shot's `meteor`; it strikes after Meteorites.DROPS), FALL_FRAMES at the longest.
func _fall(seconds: float) -> void:
	var stones = main.host.session.meteorites
	# The one of the shot before may still hang in the air.
	var last: Dictionary = main.effects.meteor.fall
	for r: Dictionary in load("res://src/shared/content/phenomena.gd").ALL:
		if r.get("waits", 0.0) > 0.0 and r.get("darkens", []).is_empty():
			stones.look_for(r.id, main.host.player, true)
	RenderingServer.render_loop_enabled = false
	for i in FALL_FRAMES:
		main.view.wake()
		await process_frame
		var fall: Dictionary = main.effects.meteor.fall
		if not is_same(fall, last) and fall.get("seconds", 0.0) >= seconds:
			break
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame


## A whale by the player, stopped at a moment of what it does (the shot's `whale`: [its kind, its size, "breath", "dive", "leap" or
## "under", the seconds into that, its way (radians), where it does that: world units east and south of the player]), its foam and spray
## of WHALE_BEFORE seconds before that there too.
func _swim_by(w: Array) -> void:
	var c: Dictionary = main.host.session.whales.course(w[0], float(w[1]), float(w[4]), "pass")
	var u: float = c.length
	c.acts = [[{"breath": WhaleMoves.BREATH, "dive": WhaleMoves.DIVE, "leap": WhaleMoves.LEAP, "under": WhaleMoves.UNDER}[w[2]], u]]
	c.bend = 0.0
	c.id = -1
	c.at = Vector2(main.player.position.x + w[5], main.player.position.z + w[6]) - Vector2.from_angle(c.way) * u
	var at: float = u / c.pace + w[3]
	c.age = maxf(0.0, at - WHALE_BEFORE)
	main.effects.whales.hold(c, at)
	RenderingServer.render_loop_enabled = false
	for i in FALL_FRAMES:
		main.view.wake()
		await process_frame
		if main.effects.whales.swimmers[-1].age >= at:
			break
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame


## Waits undrawn till `n` of those a rare phenomenon brings (the shot's `phenomenon`, its `runs` and `flocks`) are by the
## player, COME_FRAMES at the longest. The river's current carries whoever wades: with `at` they are kept on that cell till then.
func _come(n: int, at: Array) -> void:
	var brought: Dictionary = load("res://src/shared/content/phenomena.gd").BROUGHT
	RenderingServer.render_loop_enabled = false
	for i in COME_FRAMES:
		var here := 0
		for a in main.wildlife.animals:
			if brought.has(a.kind) and Vector2(a.pos.x, a.pos.z).distance_to(Vector2(main.player.position.x, main.player.position.z)) < COME_NEAR:
				here += 1
		if at.size() == 2:
			main.player.position = Vector3((at[0] + 0.5) * CELL, main.player.position.y, (at[1] + 0.5) * CELL)
			main.host.player.position = main.player.position
		if here >= n and i > 0:
			break
		main.view.wake()
		await process_frame
	RenderingServer.render_loop_enabled = true


## The day goes by through the clip (`day_lapse` [sun's time from, to, first frame, last frame]), easing in and out, its
## light and shadows worked out every frame; a hoarfrost pinned by `hoar` melts as the morning sun takes it (Sky.HOAR_MELT).
func _lapse_day(shot: Dictionary, i: int) -> void:
	var la: Array = shot.day_lapse
	if i == 0:
		# The faces' light goes by bands (toon_light in common.gdshaderinc): as the sun climbs, all the flat ground goes
		# to the next one within a minute or two of the game, a flash in a clip of seconds. So the faces are lit through the whole clip as
		# halfway; the shadows and the light's colour go with the sun.
		_set_sun((float(la[0]) + float(la[1])) * 0.5)
		main.sky._update_light(0.0)
		_lapse_light = main.sky._light_view
	RenderingServer.frame_pre_draw.connect(_hold_lapse_light, CONNECT_ONE_SHOT)
	var sun := lerpf(float(la[0]), float(la[1]), smoothstep(float(la[2]), float(la[3]), float(i)))
	_set_sun(sun)
	main.sky.slow_now = true
	if shot.has("hoar"):
		main.sky.hoar_pin = float(shot.hoar) * (1.0 - smoothstep(main.sky.HOAR_MELT.x, main.sky.HOAR_MELT.y, sun))


## The sun's time set in the server's clock and at once in the client's copy the sky goes by: that hears of the
## server's 20 times a second, and the shadows of a passing day went on by jerks.
func _set_sun(sun: float) -> void:
	main.session.clock.time_of_day = main.session.clock.time_at_sun(sun)
	main.clock.time_of_day = main.session.clock.time_of_day


func _hold_lapse_light() -> void:
	RenderingServer.global_shader_parameter_set(&"sun_view", _lapse_light)


func _aim_pan(shot: Dictionary, i: int) -> void:
	var cells := _walk_way * float(shot.get("track", 0.0))
	if shot.has("drift"):
		# `drift` [from, to, seconds]: the camera's way off the walker (as `track`) on the teaser's clock
		# (`walk_clock` at the first frame), from `from` cells at its start to `to` at `seconds`: the walker
		# crosses the picture over the whole teaser and stands on the same spot at each cut.
		var d: Array = shot.drift
		var t: float = float(shot.get("walk_clock", 0.0)) + i * root.get_process_delta_time()
		cells = _walk_way * lerpf(float(d[0]), float(d[1]), clampf(t / float(d[2]), 0.0, 1.0))
	if shot.has("aside"):
		# `aside` [x, z]: the camera that many cells off the player all along, over `track` (what stands on a high bank in view).
		cells += Vector2(shot.aside[0], shot.aside[1])
	if shot.has("pan"):
		var pan: Vector2 = Vector2(shot.pan[0], shot.pan[1]) if shot.pan is Array else _walk_way * float(shot.pan)
		cells += pan * (_along(shot, i) - 0.5)
		# `pan` [x, z, east, south]: that many cells off the player halfway.
		if shot.pan is Array and shot.pan.size() > 3:
			cells += Vector2(shot.pan[2], shot.pan[3])
	var at: Vector3 = main.player.position + Vector3(0.0, 0.5, 0.0)
	if shot.has("cam_soft"):
		# `cam_soft` N: the camera comes after the player over about N frames, so a hop or a step of theirs in one frame
		# is not a jolt of the whole picture.
		_cam_at = _cam_at.lerp(at, 1.0 / float(shot.cam_soft)) if _cam_at.is_finite() else at
		at = _cam_at
	var off := PixelView.screen_plane(at + Vector3(cells.x, 0.0, cells.y) * CELL) - PixelView.screen_plane(at)
	var pull := minf(1.0, root.get_process_delta_time() * 6.0)
	main.view.cam_target = PixelView.screen_plane(at) + off / maxf(0.05, 1.0 - pull)


## Draws the land changed in this frame whole before the picture is taken (`built`): a cell dug is out of the world a frame
## before its chunk's new mesh, a hole for that frame, and three before the maps of what stands round a fire have it
## (FireShadows, some rows of a map a frame), the rock laid bare black till then; at a clip's pace both are seen. The fires'
## real shadows, kept for a tenth of a second (ShadowRefresh), are drawn again too.
func _land_built() -> void:
	var chunks = main.chunks
	var edited := func() -> bool: return not chunks.dirty_chunks.is_empty() or (chunks.job != null and chunks.job.edit)
	var fires = main.fire_shadows
	var behind := func(m: Dictionary) -> bool: return m.has("next") or m.get("stale", false)
	if not edited.call() and not fires._maps.values().any(behind):
		return
	for k in 2000:
		chunks.run_jobs()
		if not edited.call():
			break
	for k in 20:
		if not fires._maps.values().any(behind):
			break
		fires._process(0.0)
	for light: OmniLight3D in main.effects.shadow_refresh._due:
		main.effects.shadow_refresh.redraw(light)
	RenderingServer.force_draw(true, 0.0)


## The walker's push in frame `i` by `walk_plan` [[frame, x, z], ...]: from each of those frames on that way at that pace
## (the push's length; [frame, 0, 0] stands), each change eased in over WALK_CHANGE frames; `walk` before the first.
static func _planned_way(shot: Dictionary, i: int) -> Vector2:
	var way := Vector2(shot.walk_way[0], shot.walk_way[1]).normalized() * float(shot.walk) if shot.has("walk_way") \
		else Vector2.RIGHT * float(shot.walk)
	for step: Array in shot.walk_plan:
		way = way.lerp(Vector2(step[1], step[2]), smoothstep(0.0, WALK_CHANGE, float(i - int(step[0]))))
	return way


## The pace the camera moves at in frame `i` of a clip (`spin_step`, `pan`), a share of its
## own: even, or with `ease` N slowing from frame N to a stop at the last frame, or at frame `stop`
## and still from there (the closing scene under the end card).
static func _pace(shot: Dictionary, i: int) -> float:
	var n: int = shot.get("stop", shot.frames_every)
	var e: int = shot.get("ease", n)
	if i >= n:
		return 0.0
	return 1.0 if i < e else pow(1.0 - float(i - e) / maxf(1.0, n - e), 3.0)


## How far along its way the camera is in frame `i` of a clip, 0 at the first frame and 1 at
## the last (see _pace).
static func _along(shot: Dictionary, i: int) -> float:
	var gone := 0.0
	var all := 0.0
	for k in maxi(1, shot.frames_every - 1):
		all += _pace(shot, k)
		if k < i:
			gone += _pace(shot, k)
	return gone / all


## A bot that only walks one way (shot key `walk`).
class Walker extends "res://src/client/input/pilot/bot.gd":
	var way := Vector2.ZERO

	func move(_delta: float) -> Vector2:
		return way
