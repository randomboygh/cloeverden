extends "res://src/client/main_loading.gd"
## The game's scene, part 4 (see main.gd): the main menu and the ways into a world: one of
## this device made or loaded, or a server's joined; leaving it and starting again.

## Time the search for a new world's spawn may take a frame of the loading, in microseconds.
const SPAWN_BUDGET_US := 25000
const Teams := preload("res://src/shared/game/people/teams.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Knock := preload("res://src/shared/world/knock.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const WorldUpdate := preload("res://src/shared/game/world_update.gd")
## Time a frame of the loading the update of an old world may take, in microseconds.
const UPDATE_BUDGET_US := 25000

## Set before a restart for another world: the scene that comes up goes straight in.
static var play_at_once := false

## Set once the scene is asked to start again: a second ask in the same frame (cancel
## tapped twice while a heavy loading part held the frames) is dropped, as the node is
## out of the tree by then and a release build crashes calling into a null tree.
var restarting := false
## Set by the first cancel of the loading; later ones (taps queued behind a long frame) do
## nothing.
var cancelled := false


## Starts loading the world chosen (see start_world), once; never a world whose bundles
## are not all here or whose save cannot be read (SaveGame.refused: the menu says why).
func begin_world() -> void:
	if world_started:
		return
	if save.refused():
		push_warning("the world cannot be opened: bundles not here %s, save %s" % [", ".join(save.missing), save.broken])
		return
	world_started = true
	if ahead != null:
		ahead.close(true)
		ahead = null
	StartTimes.mark("load")
	if menu != null:
		# The time in the menu is not the world's.
		start_ms = Time.get_ticks_msec()
	start_world()


## «Отмена» on the loading screen: the scene starts again on the menu without a world;
## a server's world is left first (a server made here keeps running and its window
## opens: the world loads behind it again).
func cancel_loading() -> void:
	if cancelled:
		return
	cancelled = true
	link.cancel()
	restart.call_deferred(false)


## Starts the game again for the world the settings now ask for, past the menu (or on
## it, `go_in` off).
func restart(go_in := true) -> void:
	if restarting or not is_inside_tree():
		return
	restarting = true
	play_at_once = go_in
	# The pause menu may be open (the playtest page goes to the test world from it).
	get_tree().paused = false
	# Once the frame's input has gone round: the button asking for it (the benchmark's,
	# the playtest page's) still has its other handlers (Sound's click) and the tap's
	# end to see through with the scene in the tree, which the reload takes out at once.
	get_tree().reload_current_scene.call_deferred()


## Generates the world chosen (see SaveGame.choose_world) and builds the scene around
## the spawn, or where the player was when it was saved; over a socket, takes the world
## of the server's welcome and builds the scene where the server put the character.
func start_world() -> void:
	LoadTrace.begin("start the world%s" % (" over the net" if link.socket != null else (" from its save" if save.has_save else "")))
	_stages_count = 4 if link.socket != null else 3
	if link.socket != null:
		await _join_world()
		return
	if not await _take_world():
		return
	# Each heavy part says what it does and lets it show first; `world` is set only once
	# they are done, so nothing runs on a world half made.
	await _loading_stage("[continents_and_rivers]")
	if not is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	# The test world is laid out by hand (see TestGround), the demo world by its plan over a
	# seed of its own (see DemoLand), the benchmark's from its plan's seed (see BenchLand),
	# every other one from noise.
	var maker: GDScript = WorldGen
	if world_seed == WorldStore.TEST_SEED:
		maker = load(TEST_GROUND)
	elif world_seed == WorldStore.DEMO_SEED:
		maker = load(DEMO_WORLD)
	elif world_seed == WorldStore.BENCH_SEED:
		maker = load(BENCH_LAND)
	if maker == WorldGen:
		# The local goes before the awaits below: a coroutine's locals live as long as it
		# does, and a script held there was left over at exit.
		maker = null
		# The spawn is looked for a little a frame (up to 3 s in one frame at 0 % on a phone,
		# 2026-12-10), at once when the map of «New world» found it; a save that keeps it or the
		# player's place needs none.
		gen = WorldGen.new(world_seed, 48, world_options, false)
		if not gen.take_start(save.meta) and save.has_place():
			gen.seeking = false
		while not gen.seek_spawn(SPAWN_BUDGET_US):
			await get_tree().process_frame
			if not is_inside_tree():
				return
	else:
		gen = maker.new(world_seed, 48, world_options)
		maker = null
	gen.saved = save.store
	# The save numbered its materials, trees, bushes and biomes in the orders of its
	# mods then: its chunks are translated as they are read (Numbering).
	gen.number_by(Numbering.of_world(save.meta))
	StartTimes.spawn_ms = Time.get_ticks_msec() - t0
	Journal.info("world", "world %d %s: spawn found in %d ms" % [world_seed, world_options, StartTimes.spawn_ms], true)
	if not WorldUpdate.asked.is_empty():
		var asked: Dictionary = WorldUpdate.asked
		WorldUpdate.asked = {}
		if save.has_save and save.store != null and asked.dir == save.store.dir:
			await _update_world(asked)
			return
	await _loading_stage("[map_and_materials]")
	if not is_inside_tree():
		return
	# The atlas first: the biome tints and the map take the materials' colours from it.
	_build_materials()
	roof = RoofMap.new()
	roof.prepare()
	hud.minimap.setup(gen)
	if save.store != null:
		map_keeper.open(save.store, save.player_record)
	await _loading_stage("[player_and_belongings]" if save.has_save else "[player_and_sky]")
	if not is_inside_tree():
		return
	world = gen.world
	# The server's clock and things placed; the save goes to them, and the real weather
	# of the server inside the game (LocalHost.real_weather).
	var world_clock := Clock.new()
	save.restore_clock(world_clock)
	var world_placed := Placed.new()
	world_placed.read_footprints()
	world_placed.cell_changed.connect(chunks.on_cell_changed)
	session = Session.new(world, gen, world_clock, rules, world_placed)
	world_maker = session
	_attach_world()
	host = LocalHost.new(session, get_tree().root)
	net = host.join(save.own_id)
	mirror.watch(net)
	# The player's save goes into the server's character (the saves move there at С4).
	save.track("inventory", host.player.inventory)
	save.track("vitals", host.player.vitals)
	save.track("character", host.player)
	save.track("knowledge", host.workshop.knowledge)
	save.track("crafting", host.workshop)
	save.track("skills", host.player.skills)
	save.track("finds", host.player.finds)
	save.track("album", host.player.album)
	Music.from_saved(host.player, save.player_record.get("melodies"))
	host.workshop.settle()
	actions = session.actions
	storms = session.storms
	_watch_actions()
	freeze_log.watch()
	_build_scene()
	save.restore_player()
	host.place(player.position)
	host.take_looks()
	settings.apply()
	# The server learns where the body is, so the session makes the world around it
	# behind the loading screen (Session.zones); the copies get the clock, the bag and the
	# rest at once.
	mirror.send_input()
	host.flush(net)
	chunks.prepare(gen)
	shader_queue = ShaderQueue.of(self)
	loading_stage = ""
	_stages_done = _stages_count


## «Обновить мир» (`asked`: WorldUpdate.asked): the world this scene opened goes over to the land of now behind the loading
## screen, a little a frame, and the scene starts again in it; when it cannot be done, on the list of worlds, which says why.
func _update_world(asked: Dictionary) -> void:
	await _loading_stage("[updating_the_world]")
	if not is_inside_tree():
		return
	var was := Clock.new()
	save.restore_clock(was)
	gen.world.spring = was.springs
	# Nothing of this scene is written into the world any more.
	save.active = false
	var job := WorldUpdate.new(gen, asked.dir, save.meta, asked.settings, asked.mods, asked.keep)
	while not job.step(UPDATE_BUDGET_US):
		loading_stage = Lang.line("[updating_the_world_d]", [job.percent()])
		hud.set_loading(loading_stage)
		await get_tree().process_frame
		if not is_inside_tree():
			job.drop()
			return
	WorldUpdate.failed = job.error
	if job.error != "":
		Journal.error("world", "the world %s was not updated: %s" % [asked.dir, job.error], true)
		if menu != null:
			menu.back_to = "worlds"
		restart(false)
		return
	save.let_go()
	job.leave_old()
	if asked.dir.get_file() in settings.favorite_worlds():
		settings.set_favorite(job.dir, true)
		if not asked.keep:
			settings.set_favorite(asked.dir, false)
	WorldStore.write_current(world_seed, job.settings)
	restart()


## Has the world chosen for this scene alone (SaveGame.take), before anything of it is laid out. False when it is not to
## be: somebody else on this computer plays it, as the menu then says, or has since the scene read it, and the scene starts
## again to read it anew.
func _take_world() -> bool:
	var knock: Knock = save.knock()
	if knock != null:
		# Nothing is laid out yet while the door is asked: the loading screens name what comes first (loading_phase).
		loading_stage = "[continents_and_rivers]"
	while knock != null and knock.poll() == Knock.ASKING:
		await get_tree().process_frame
		if not is_inside_tree():
			knock.close()
			return false
	if knock != null and knock.state == Knock.TAKEN:
		await _world_taken(knock)
		return false
	loading_stage = ""
	if not save.take():
		Journal.info("save", "the world was played since it was read: read anew")
		restart()
		return false
	return true


## The world chosen is played by somebody else on this computer, whose door `knock` asked at. By a server of its own: the
## player goes into it through that server, as their own character still. Else the menu says so, and it can be asked for
## again.
func _world_taken(knock: Knock) -> void:
	Journal.info("save", "the world %s is played already on this computer: %s" % [knock.dir, knock.card], true)
	if knock.card.get("who") == WorldHold.SERVER:
		loading_stage = "[connecting_to_the_server]"
		if await link.join_through(knock):
			return
	knock.close()
	loading_stage = ""
	world_started = false
	if menu != null:
		menu.world_taken()


## The world of a server far away: waits for its welcome, starts the scene again when
## it plays with other bundles, lays the land out from its seed (RemoteGen) and builds
## the scene where the server put the character; the chunks come from the server.
func _join_world() -> void:
	await _loading_stage("[connecting_to_the_server]")
	if not is_inside_tree():
		return
	if not await link.wait_welcome():
		return
	var welcome := link.welcome
	world_seed = welcome.seed
	world_options = {}
	for k: String in WorldGen.DEFAULT_SETTINGS:
		world_options[k] = int(welcome.settings.get(k, WorldGen.DEFAULT_SETTINGS[k]))
	if Array(welcome.mods) != world_mods:
		# The server's bundles: the scene starts again with them (decision 153, 5А).
		Journal.info("mods", "the server plays with other bundles: starting again with them")
		ServerLink.pending_mods = Array(welcome.mods)
		restart()
		return
	if not Mat.has_known():
		# The server gave the mods' files without what the land itself is made of.
		link.give_up("[the_servers_world_does_not_fit]")
		return
	await _loading_stage("[continents_and_rivers]")
	if not is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	# The demo world's land is laid out from its plan's seed and settings (DemoLand.plan).
	var land_seed := world_seed
	var land_options := world_options
	if world_seed == WorldStore.DEMO_SEED:
		var plan: Dictionary = load(DEMO_WORLD).plan()
		land_seed = int(plan.get("seed", 1))
		land_options = plan.get("settings", {})
	gen = RemoteGen.new(land_seed, 48, land_options)
	if Array(welcome.materials) != Array(Mat.IDS):
		# The server numbered its materials in its own order: translate.
		gen.material_map = Mat.remap(PackedStringArray(welcome.materials))
	Journal.info("world", "world %d %s of %s: laid out in %d ms" % [world_seed, world_options, link.join_url, Time.get_ticks_msec() - t0], true)
	await _loading_stage("[map_and_materials]")
	if not is_inside_tree():
		return
	_build_materials()
	roof = RoofMap.new()
	roof.prepare()
	hud.minimap.setup(gen)
	# Before the server's first events are taken (Mirror.replay): the markers shown to the team are told as they are.
	map_keeper.join()
	await _loading_stage("[player_and_sky]")
	if not is_inside_tree():
		return
	world = gen.world
	world_maker = gen
	_attach_world()
	# The server's ice, thin or whole, for walking on it: from the snow of its clock.
	clock.world = world
	# The rules are asked only what they read of the world (the cursor's preview, what
	# a bush gives); what they would change comes from the server as events.
	actions = RemoteActions.new(world, clock, rules)
	actions.plans = plans
	drawings.world = world
	drawings.placed = placed
	actions.wildlife = wildlife
	actions.land = land
	_watch_actions()
	gen.changed.connect(chunks.remesh_chunk)
	freeze_log.watch()
	_build_scene()
	player.position = welcome.at
	land.take_start(welcome.get("start"))
	save.player_placed = true
	settings.apply()
	mirror.replay()
	gen.home = chunks._player_chunk()
	mirror.send_input()
	peace_view.look()
	chunks.prepare(gen)
	shader_queue = ShaderQueue.of(self)
	loading_stage = ""
	_stages_done = _stages_count


## Fits the client's copies (the clock, the things placed, the character) to the world
## of `gen`; the same for a world of this device and one of a server.
func _attach_world() -> void:
	clock.gen = gen
	clock.calendar.changed.connect(_on_phenomena)
	placed.world = world
	character.world = world


## The phenomena with plants the chunks are drawn with (WorldData.phenomena), as last told.
var _planted := PackedInt32Array()


## A rare phenomenon began or ended (Protocol.PHENOMENA): the plants it brings stand in the client's world from now on
## (in a world of this device the session has put them there), and the chunks of its lands are drawn with them, a few
## at a time (ChunkStreamer.grow_again).
func _on_phenomena() -> void:
	var now: PackedInt32Array = clock.calendar.planted()
	world.phenomena = now
	var lands := {}
	for i in Phenomena.ALL.size():
		if (i in now) != (i in _planted):
			lands.merge(Phenomena.lands_of(Phenomena.ALL[i]))
	_planted = now
	if not lands.is_empty():
		chunks.grow_again(lands)


## Connects the views to what the rules change (`actions`); the same for both ways in.
func _watch_actions() -> void:
	actions.cell_changed.connect(chunks.on_cell_changed)
	actions.looks_changed.connect(chunks.remesh_chunk)
	actions.chunk_changed.connect(chunks.on_chunk_changed)
	actions.grass_changed.connect(chunks.regrow_cell)
	actions.spores.connect(_on_spores)
	actions.fire_changed.connect(_on_fire)
	actions.struck.connect(_on_struck)
	actions.drops_changed.connect(props.show_drops)
	actions.taken.connect(props.fly)


## A puffball picked or stepped on breathes out its spores at `at` (ActionsDig._pull_plants).
func _on_spores(at: Vector3) -> void:
	if effects != null:
		effects.puff(at)


## A column of the forest fire caught or went out (Wildfire): its flames.
func _on_fire(col: Vector2i, fire: Array) -> void:
	if effects != null:
		effects.fire_at(col, fire)


## Lightning struck at `at` (Wildfire): the flash, the bolt there and its thunder.
func _on_struck(at: Vector3) -> void:
	if sky != null:
		sky.struck(at)


## A stone flies over the world (Protocol.METEOR) and comes down at `at`: there, `near` by, or far off on that side.
func meteor_falls(at: Vector3, near: bool) -> void:
	if effects != null and player != null:
		effects.meteor.begin(at, near)


## A whale swims near on course `c` (Protocol.WHALE), or changes its mind.
func whale_swims(c: Dictionary) -> void:
	if effects != null and player != null:
		effects.whales.take(c)


## A bell rang at `at` (Protocol.RANG): its peal heard as far as `reach` (world units), a mark at the
## screen's edge when it is off the screen, and its mark on the maps for `call` seconds when the
## player or a teammate rang it.
func bell_rang(at: Vector3, reach: float, call: float, voice: String) -> void:
	if sound != null and voice != "":
		sound.far(voice, at, reach)
		sound.mark_at(at)
	if call > 0.0 and hud != null and hud.minimap != null:
		hud.minimap.call_at(at, call)


## The lead of a hungry pack, animal `id`, howls at `at` (Protocol.HOWL): heard far off, seen howling where it is in sight.
func pack_howls(id: int, at: Vector3) -> void:
	var a = wildlife.by_id(id) if wildlife != null else null
	if a == null or sound == null:
		return
	var voice: String = creatures.AiRules.SPECIES[a.kind].calls
	if voice != "":
		var said: Dictionary = sound.far(voice, at, creatures.Wildlife.HOWL_REACH, "Nature")
		sound.mark_at(at)
		creatures.cry(a, sound.lasts(voice, said))


## A tame bird, animal `id`, cries out at beast `beast` of `kind` at `at` (Protocol.WARNED): seen and heard crying; its owner's screen
## shows which way the beast is (BeastMarks).
func bird_warns(id: int, beast: int, kind: String, at: Vector3) -> void:
	var a = wildlife.by_id(id) if wildlife != null else null
	if a != null and sound != null:
		var voice: String = creatures.AiRules.SPECIES[a.kind].alarm
		if voice != "":
			creatures.cry(a, sound.lasts(voice, sound.play(voice, a.pos, 1.0, 1.0, "Nature")))
	if kind != "" and creatures.AiRules.SPECIES.has(kind):
		warned_of.emit(beast, kind, at)


## A teammate (or the player, `id`) called the team to column `cell` (Team.take_call): its quiet
## sound from there, heard as far as the call reaches, and a mark at the screen's edge when it is
## off the screen; the maps and the world's overlay draw it from `team.calls`.
func called(cell: Vector2i, _id: int) -> void:
	if sound != null and player != null:
		var at := call_point(cell)
		sound.far("call_here", at, Teams.CALL_REACH)
		sound.mark_at(at)


## The point of column `cell` a call «Сюда» stands on: its ground (open water's top), the
## player's level where the column is not made here.
func call_point(cell: Vector2i) -> Vector3:
	var y: int = world.surface_y(cell.x, cell.y) if world != null else 0
	if y < 0:
		y = world.sea_level + 1
	var h: float = y * WorldData.CELL if y > 0 else (player.position.y if player != null else 0.0)
	return Vector3((cell.x + 0.5) * WorldData.CELL, h, (cell.y + 0.5) * WorldData.CELL)


## The main menu, made now where the world was entered without one (tests, tools).
func menu_ready() -> Node:
	if menu == null:
		_make_menu()
		menu.enter_at_once()
	return menu


## The main menu in a layer over the interface, open from the start.
func _build_menu() -> void:
	_make_menu()
	ahead = WorldAhead.of(self)
	menu.open()
	if play_at_once:
		play_at_once = false
		menu.play(MainMenu.back_to)
	elif ServerLink.show_host:
		# The server was made (or not) by the restart: its window.
		ServerLink.show_host = false
		menu.open_host(ServerLink.host_world)
		ServerLink.host_world = {}
	elif ServerLink.offered != "":
		# A link with `?server=`: «Присоединиться» with its address.
		menu.open_join(ServerLink.offered)
		ServerLink.offered = ""
	elif MainMenu.back_to != "":
		# The loading was cancelled: the page it was asked from.
		menu.go_back()


## One made before goes (a test or a shot opens it anew).
func _make_menu() -> void:
	if menu != null:
		var old: Node = menu.get_parent()
		remove_child(old)
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 2
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	menu = MainMenu.new(self)
	layer.add_child(menu)
	_watch_menu()


func _watch_menu() -> void:
	menu.opened.connect(save.flush)
	menu.opened.connect(map_keeper.flush)
	menu.closed.connect(save.begin)
	menu.closed.connect(hud.menu_closed)
	menu.closed.connect(link.know_looks)


## The main menu's own scene `start` (start.gd) gives way to this one, made behind it: its menu goes on here as it stands,
## its page, its loading screen and what was asked for there with it.
func take_over(start: Node) -> void:
	behind = null
	rest = start.rest
	settings.game = self
	sound.unlocked = start.sound.unlocked
	controls.touch = start.controls.touch
	hud.set_touch(controls.touch)
	menu.get_parent().reparent(self)
	_watch_menu()
	ahead = WorldAhead.of(self)
	get_tree().current_scene = self
	_wake(true)
	menu.go_over(self)


## The frame, the input and what the engine tells go to this scene (`on`), or not while the menu's own scene has them.
func _wake(on: bool) -> void:
	set_process(on)
	set_process_input(on)
	set_process_unhandled_input(on)
