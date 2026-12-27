extends "res://src/client/main_frame.gd"
## Technical prototype entry point: shows the main menu and loads the world of the saved
## settings once the player asks for it (MainMenu; another world restarts the scene,
## which loads it at once), builds the scene and runs the frame. The work is
## split between modules that each hold their own state and get `self` as `game`:
## ChunkStreamer (chunk meshes, streaming, the level cut), Sky (the light, colour grade
## and weather drawn for the clock), Controls (keys, mouse, touch and the edits they
## make), BuildMode (the build mode: its palette, shapes and blueprint), FarmMode (the
## farming mode: its palette and the marks of work on the ground), CameraRig (the pixel-perfect view and the camera), Props (the chests,
## workbenches, kilns and campfires drawn, the things on the ground), Character (the
## player's character on this device; DeathScreen shows a death), Gathering (what a tap
## gathers, things taken up by themselves), Hands (what the player is drawn holding),
## Sound (the buses, the ear and the sounds), Settings (the saved settings and the
## playtest switches) and SaveGame (the saved world
## and player). The rules live in src/shared, run by the world's Session (its steps go
## between the frame's own work): Clock (time of day, seasons and weather), Character
## (the bag, health, satiety, stamina, death), WorldActions (what the hands do to the
## world), Placed (the things placed on cells), Workshop (recipes known, the
## crafting queue, tool wear), Wildlife and Storms, under the Rules of play. The session
## runs on the server inside the game (LocalHost); what the views draw are the client's
## copies (`character`, `workshop`, `placed`, `clock`, `wildlife`), fed by the server's
## events (Mirror): their signals redraw the things and the animals. Joining a server far
## away, making one here and taking its mods' files is ServerLink's (`link`).
## The 3D scene renders into a low-resolution SubViewport (about 360 px
## tall) in an oblique 3/4 view, is colour graded and scaled up by a whole number
## without filtering (see PixelView); the interface (Hud) is scaled by a whole number
## too.
## The script is a chain of parts, each calling only itself and the parts before it
## (callers preload this one): main_base.gd (the scripts and the modules' fields) <-
## main_scene.gd (the interface, materials and meshes, the 3D scene built) <-
## main_loading.gd (the loading's progress and captions) <- main_world.gd (the main menu,
## starting, joining and leaving a world) <- main_frame.gd (the frame's helpers) <- main.gd
## (_ready, the frame, input and notifications).


## When this script was compiled with every one it loads, before the scene was made
## (filled once, by the engine right after compiling it: StartTimes).
static var _compiled_ms := Time.get_ticks_msec()


func _ready() -> void:
	if behind != null:
		# The menu's own scene has the frame and the input until take_over; its rest.gd builds this one (build_step).
		menu = behind.menu
		_wake(false)
		return
	# The saves of the game's former name, moved before anything reads user:// (OldSaves).
	var moved := OldSaves.move()
	if "--server" in OS.get_cmdline_user_args():
		# A server from the terminal (plan С3): its own scene, by path (the client loads
		# the server's code only in local_host.gd), with nothing of the client built.
		set_process(false)
		get_tree().change_scene_to_file.call_deferred("res://scenes/server.tscn")
		return
	_begin_logs()
	if not skip_setup:
		ServerLink.ApartServer.watch(get_tree().root)
	if moved > 0:
		Journal.info("save", "moved %d files and folders of the saves from the game's former folder" % moved)
	while build_step():
		pass
	StartTimes.mark("modules")
	# A server's world comes over the socket opened above: it loads at once.
	if skip_setup or link.join_url != "":
		begin_world()
	if not skip_setup:
		_build_menu()


## The steps of build_step done.
var _built := 0


## Makes the next part of the game before any world, in the build order (Phase, docs/ARCHITECTURE.md «The build order»):
## each may use what those before it made, nothing after it. False once none is left. `us`: the microseconds a part that
## can stop halfway may take (0: all of it); behind the menu's own scene a part is a frame's.
func build_step(us := 0) -> bool:
	match _built:
		0:
			_make_input_and_settings()
		1:
			_open_world_or_server()
		2:
			if not Placed.read_shapes(us):
				return true
		3:
			_make_game_modules()
			_reach(Phase.MODULES)
		4:
			_build_ui()
			hud.visible = behind == null
			_reach(Phase.UI)
		5:
			get_viewport().size_changed.connect(view.on_screen_resized)
			view.on_screen_resized()
		_:
			return false
	_built += 1
	return true


## The start of the logs and of the load's times.
func _begin_logs() -> void:
	StartTimes.begin(_compiled_ms)
	LastLog.begin()
	LoadTrace.read_previous()
	var info := Protocol.build_info()
	Journal.begin("client", "%s %s · %s" % [Protocol.game_name(), info.get("version", "dev"), info.get("commit", "?")])


## The links (the server's, the team's, the land's), input, the build and farm modes and the
## settings read, with the page's quality and the language.
func _make_input_and_settings() -> void:
	start_ms = Time.get_ticks_msec()
	# The unshaded things out of the fires' light, so fewer shaders are built (PixelView.unlit).
	if not get_tree().node_added.is_connected(PixelView.unlit):
		get_tree().node_added.connect(PixelView.unlit)
	# Before anything in 3D is drawn: a PC's engine then builds only the programs it draws with.
	ShaderEntries.lay()
	perf = PerfPanel.new()
	perf.visible = false
	team = Team.new(self)
	crew = Crew.new(self)
	trade = Trade.new(self)
	duel = Duel.new(self)
	carry = Carry.new(self)
	horseback = Horseback.new(self)
	add_child(horseback)
	hidden = Hidden.new(self)
	land = Land.new(self)
	team.changed.connect(land._changed)
	link.start_hosting()
	get_tree().auto_accept_quit = ServerLink.hosted == null or ServerLink.apart() == null
	link.read_join()
	controls = Controls.new(self)
	if link.join_url != "" and Bot.asked():
		bot = Bot.new(self)
		# Bots run beside the server on one machine: unbounded, their frames took the
		# server's processor, and its tick fell behind (the animals lagged, the players'
		# bodies were put back, 2026-11-10).
		Engine.max_fps = Bot.FPS
	build = BuildMode.new(self)
	farm = FarmMode.new(self)
	auto_quality = AutoQuality.new(self)
	mod_reload = ModReload.new(self)
	if behind != null:
		# Read there, and in use: the same ones, so what is changed in that menu yet is changed here.
		settings = behind.settings
		return
	settings = SettingsScript.new(self)
	settings.load()
	settings.use_page_quality()
	settings.use_language()


## Sound, the save and the world chosen (or the server joined): its bundles activated and
## the socket opened, before anything reads content.
func _open_world_or_server() -> void:
	sound = SoundScript.new(self)
	add_child(sound)
	# Before the save: its page listener comes first (Away.PAGE).
	away = Away.new(self)
	presence = PresenceWatch.new(self)
	save = SaveGame.new(self)
	save.enabled = (not skip_setup or save_root != "") and link.join_url == ""
	if save_root != "":
		WorldStore.root = save_root
		MapKeeper.root = save_root + "_maps"
	moving = Moving.new(self)
	if link.join_url == "":
		save.choose_world()
	else:
		world_mods = link.world_mods()
	link.use_mods()
	if link.join_url == "":
		save.read_player()
		# A move to this world from another (a playtest action) brings the player's parts.
		moving.read()
	else:
		# In a world of one's own hosted here the character has the hands and the bars it has alone.
		save.player_record = link.own_record()
	# What the last scene worked out of its materials goes with them: this world's bundles
	# may number them otherwise.
	Caches.forget_materials()
	if behind == null:
		Caches.forget_marks()
	if link.join_url != "":
		link.open()


## The modules of the whole game over the content of the world's bundles: the rules, the
## view, the streamer, the sky, the client's copies, the character and what it does.
func _make_game_modules() -> void:
	rules = Rules.new()
	view = CameraRig.new(self)
	chunks = ChunkStreamer.new(self)
	# In this order: what a paused frame builds is noted once the frame before it is counted.
	get_tree().process_frame.connect(_count_frame)
	get_tree().process_frame.connect(_build_while_paused)
	sky = SkyScript.new(self)
	clock = RemoteClock.new()
	clock.season_changed.connect(sky.on_season)
	props = Props.new(self)
	placed = RemotePlaced.new()
	placed.read_footprints()
	props.watch(placed)
	wildlife = RemoteWildlife.new()
	# The animals glide between the server's snapshots: over a socket, and from the server
	# inside the game, which steps 20 times a second (Runner.LOCAL_TICK).
	wildlife.smooth = true
	character = CharacterScript.new(self)
	trip = Trip.new(self)
	character.clock = clock
	character.placed = placed
	gathering = Gathering.new(self)
	hands = HandsScript.new(self)
	workshop = RemoteWorkshop.new(character, placed, rules)
	mirror = Mirror.new(self)
	if link.socket != null:
		# The server speaks right after the welcome: the copies keep what comes before
		# the world is made (Mirror.replay).
		mirror.watch(net)
	save.track("hands", controls)
	save.track("build", build)
	save.track("farm", farm)
	markers = Markers.new()
	markers.changed.connect(team.markers_changed)
	trail = Trail.new()
	seen = Seen.new(self)
	map_keeper = MapKeeper.new(self)
	map_keeper.enabled = (not skip_setup or save_root != "") and bot == null
	view.build(self)
	world_root = view.world_root
	death_fx = DeathFx.new(self)
	add_child(death_fx)


## The server's loop is stopped with the scene; the map of a server's world is written.
func _exit_tree() -> void:
	if map_keeper != null:
		map_keeper.close()
	# A loading left on its way goes with its scene: none hung.
	LoadTrace.finish()
	if ahead != null:
		ahead.close(false)
	if shader_queue != null:
		shader_queue.close()
	if rest != null:
		rest.let_go()
	if behind == null:
		Lang.drop()
	# The things' meshes are held by a cycle (Props <-> main) that outlives the scene: freed by hand,
	# else the renderer reports them leaked at exit.
	if props != null:
		props.meshes.clear()
	if host != null and host.runner != null:
		host.stop()
	if link.socket != null:
		link.give_own_parts()
		link.socket.leave()
		link.socket.poll()
	if save != null:
		save.let_go()


func _process(delta: float) -> void:
	# Taken before the poll, so the part «сеть» holds what the copies took of it.
	var t := Time.get_ticks_usec()
	if link.socket != null:
		# What the server sent since the last frame: the copies take it first.
		link.socket.poll()
	if world == null:
		# On the menu, before the world is asked for: the safe rect still follows the screen, the scripts of the menu's
		# windows come one by one (rest.gd), then what every world needs (WorldAhead).
		view.poll_safe_rect(delta)
		if world_started:
			return
		if rest != null and rest.left():
			rest.behind()
		elif ahead != null:
			ahead.behind()
		return
	if shader_queue != null:
		shader_queue.step()
	_note_slack()
	if host != null:
		# The server's loop ran before this frame: its steps go to the statistics as parts, the world made round the players
		# too (within the chunks' budgets, see _world_made).
		perf.add_server(host.runner.took_us)
	else:
		t = perf.note("net", t)
	chunks.paused = false
	chunks.yields = false
	if not ready_to_play:
		# Behind the loading screen the chunks are built a step at a time (run_jobs below),
		# so its strip and its cancel button do not stutter; else whole, as fast as it goes.
		chunks.load_steps = menu != null and menu.is_open
		if (chunks.near_left() == 0 if chunks.load_steps else chunks.build_near(40)) and (shader_queue == null or shader_queue.done()):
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
		else:
			hud.set_loading(Lang.line("%s… %d%%", [loading_phase(), roundi(100.0 * loading_progress())]))
		t = perf.note("chunks", t)
	# The clock stands with the server's while the death screen holds the world (DeathScreen).
	clock.advance(0.0 if death_screen.holds else delta, player.position if player != null else Vector3.INF)
	sky.update(delta)
	t = perf.note("sky", t)
	if ready_to_play:
		# What the server's tick changed comes first, then the body moves and tells
		# the server where it is (the tick takes it next frame).
		if host != null:
			host.flush(net)
			# A move from another world sets its buildings down once a place for them is found.
			moving.update()
		# The player stands still behind the main menu, lies dead behind the death screen,
		# asleep behind the sleep screen and in the photo mode.
		var playing: bool = (menu == null or not menu.is_open) and not character.is_dead() and not character.vitals.asleep \
			and not hud.photo_on()
		if bot != null:
			player.body.move_input = bot.move(delta) if not character.vitals.asleep else Vector2.ZERO
		else:
			player.body.move_input = controls.read_move() if playing else Vector2.ZERO
		var jump: bool = controls.jump() and playing and (player.body.air_jumps or character.can_jump())
		jump = controls.dive(jump, playing)
		character.jump_off(controls.jump() and playing)
		horseback.gait(delta, player.body)
		player.body.load_scale = character.load_pace()
		player.body.swim_scale = character.skills.boost("swim")
		character.fit_worn(player.body)
		var cargo: Dictionary = boats.store_of(character.vessel) if character.vessel != 0 else {}
		character.cargo_kg = cargo.items.carried() if not cargo.is_empty() else 0.0
		player.body.vessel = character.vessel_pace()
		player.body.windage = character.windage()
		player.body.hull = character.hull()
		player.body.flow = character.flow
		player.riding = character.riding
		player.rowing = character.seat == 0
		player.row_phase = boats.phase_of(character.vessel)
		_set_off()
		player.asleep = character.vitals.asleep and not character.is_dead()
		player.dead = character.is_dead()
		player.bed_head = Placed.head_of(placed.bed_under(player.position)) if player.asleep else Vector2i.ZERO
		player.sheltered = player.asleep and not placed.shelter_at(player.position).is_empty()
		player.sit_high = BoatsScript.bench_high(character.riding, character.seat) if character.riding != "" else 0.0
		player.line_at = character.line
		player.line_bite = character.bite
		player.line_float = character.line_float
		player.kite_up = character.kite_up
		player.kite_dye = hands.held_dye()
		player.feel_wind(clock, world, sky.sky_light, sky.sun_light)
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
		player.mount = mount
		if character.riding == "" and not player.body.climbing and character.carried_by == 0:
			# Others are not walked through: the body makes way out of them (Body.parting).
			player.body.nudge += others.parting(player.position, minf(delta, 0.05))
		t = perf.note("player", t)
		if mount != null:
			player.ride(delta)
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
	chunks.update_cut(delta)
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
	t = perf.note("chunks", t)
	if roof.flush():
		perf.mark("roofs")
	if hud.minimap.flush():
		perf.mark("map")
	t = perf.note("maps", t)
	if player != null:
		# The sheet of the figure built after a change of look or of what is held (Player._redraw), a step a
		# frame: a part of its own, not the camera's, whose update places the figure.
		player.build_step()
		t = perf.note("figure", t)
	if player != null and wildlife != null and controls != null:
		fight_fx.step(delta)
	view.update(delta)
	# The light follows the view the camera has just set (the sky aimed it with last frame's).
	sky.follow_view()
	# The figures stand where this frame shows them: the fires' kept shadows of them go along.
	effects.follow_figures(player, others)
	# While the world is built behind the loading screen's painted sky it is not drawn: in a slow
	# browser drawing the chunks already built took most of each frame of the loading. Nor
	# while the shaders are built ahead: the warm-up's frames are its own (on a phone the
	# world drawn beside them made each a second or more); the first frames of the world
	# come after it, still behind the landscape (MainMenu._settle).
	var unseen := (not ready_to_play or warmup != null) and menu != null and menu.hides_world()
	view.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if unseen else SubViewport.UPDATE_WHEN_VISIBLE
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
	freeze_log.update()
	t = perf.note("camera", t)
	if ready_to_play:
		hud.update_state()
		death_screen.update()
		death_fx.update(delta)
		controls.update_tip(delta)
		auto_quality.update()
		_report_fps(delta)
		play_log.step(delta, menu == null or not menu.is_open)
	view.poll_safe_rect(delta)
	perf.note("hud", t)


## The game (on a server the player's map) is saved when the window closes or loses focus (a phone app sent to the
## background, a hidden browser tab); sent to the background it is muted and paused (Away). Android's back button is the Escape key: it closes
## what is open or, given twice, opens the menu (Hud; application/config/quit_on_go_back
## is off, so it never quits the game by itself).
func _notification(what: int) -> void:
	if behind != null:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		# A server made in the game runs: whether it goes on is asked first.
		if menu != null:
			menu.ask_to_quit()
			return
		get_tree().quit()
	if away != null:
		away.notify(what)
	if save != null and what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		save.flush()
		if map_keeper != null:
			map_keeper.flush()
	# Only coming back: the frames right after it carry the time away. Leaving is no gap (a PC
	# window left for another goes on drawing), and the frame a freeze ended in, during which
	# the player left the window (Windows: «not responding»), is still counted (29 s, 2026-12-11).
	if perf != null and what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		perf.away()
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		LastLog.running(false)
		# The journal's file holds what came so far, written at once (the app may be stopped while away); on closing
		# it says the run ended so.
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			Journal.end()
		else:
			Journal.flush(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		LastLog.running(true)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Journal.info("input", "back: the system's back gesture or button")
		Keys.press_back()


func _input(event: InputEvent) -> void:
	if sound != null:
		sound.input(event)
		if view != null:
			view.wake(event)
			if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed or event is InputEventKey and event.pressed and not event.echo:
				fight_fx.let_go()
		controls.input(event)
	touch_guard.input(event, get_viewport())


func _unhandled_input(event: InputEvent) -> void:
	if world != null and not character.is_dead():
		controls.unhandled_input(event)


## F3: prints the view and UI layout, the player state and what the engine holds to the log (the player's place:
## an entry about the player, Journal's detail). The browser's scripts read it (tools/browser_game.mjs).
func print_debug() -> void:
	var r: Dictionary = hud.debug_rects()
	var p: Vector3 = player.position if player != null else Vector3.ZERO
	Journal.info("ui", "debug: screen %s, density %.2f, image %s x%.2f, ui %s, ui scale %.2f, stick %s, buttons %s, jump %s, hotbar %s, menu %s, test %s, season %s, player (%.2f, %.2f, %.2f), season now %s, touch %s, stick value (%.2f, %.2f), %s" % [
		get_viewport().get_visible_rect().size, DisplayServer.screen_get_scale(), view.viewport.size,
		view.view_scale, view.safe_rect, hud.scale.x, r.stick, r.buttons, r.jump, r.hotbar, r.menu, r.test, r.season,
		p.x, p.y, p.z, Clock.SEASON_IDS[clock.season], controls.touch, hud.stick.value.x, hud.stick.value.y, perf.held()], true)
