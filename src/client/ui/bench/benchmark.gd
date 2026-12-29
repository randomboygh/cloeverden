extends "res://src/client/ui/bench/bench_measure.gd"
## The benchmark («Настройки» → «Другое» → «Бенчмарк», the user's ask 2026-12-01): the
## game runs itself through what changes the frame rate and times each case on the device,
## then writes a report of where the frames drop, for whoever looks for what to make
## lighter. Which cases a run times are its kinds' (BenchPlans, the part before this one: a general run of a few
## minutes, and one for each kind of situation: the shadows, the graphics, the weather, the water, the world's
## building, any of them together; the user's asks 2026-12-13), each one change from the base (the
## settings as the game comes, the player's own set aside: BenchPut._remember; a forest, noon, clear weather, the camera as it is): the time of day, a weather, a graphics
## setting, parts of the picture hidden (RenderToggles), the shaders changed (BenchShaders), vsync, a torch in hand,
## a forest fire round the player (Cheats «wildfire»), a place, the world built while walking (_walk).
##
## It runs in a world of its own (the user's ask 2026-12-10), the same on every device:
## BenchLand, content/core/bench_world.yaml, with its places (`places`: the forest, the
## meadow, the lake's shore, the sea, the campfire, the field of ears with its campfire) a
## few hundred cells apart. Started
## anywhere (a world of this device, a server's, the main menu), the game saves the world
## being played, starts again in the benchmark's world (SaveGame.bench_next: made anew,
## never saved), runs there once it is in play (_process), then starts again where it was
## started (the same world or the main menu) and opens the report there. The player goes
## from place to place as to a place of the playtest page (Character.travel_to_column), and
## no harm comes to them meanwhile: no hunger, thirst, tiredness (nor drowning), cold,
## falls or blows, no beast attacks (the playtest switches, put back after; 2026-12-10 the
## character drowned at the end of a run standing in a lake).
##
## Each case is timed once the chunks within reach are built (the game paused meanwhile, so
## they are built as fast as behind the menu, Main._build_while_paused) and the world is
## held as it is (ChunkStreamer.hold: nothing built, made or painted while timed, so every
## case draws the same chunks; the first case, on arriving in the forest, times the building
## itself, as in play, and the two after the base the far chunks let go of and built again at the
## budget this device's frame allows and at the base one, ChunkStreamer.slack), the shaders its settings need built
## (_warm: a phone's cases after a setting tried had built them in their own frames), the figure's sheet with what
## is in hand built (_dressed) and the picture settled
## (SETTLE_MS; a weather is settled at once,
## Cheats «weather_now»), for MEASURE_MS of frames timed on the clock (PerfPanel.on_frame:
## the frame and its parts, the game's code (with what of it is held to the chunks' budgets), the engine, the
## drawing (with the renderer's own time on the CPU and the GPU, _measure_drawing) and the rest) with the
## renderer's counts. The player's settings are set aside for those of the game as it comes
## (BenchSettings), «Авто» quality held; the clock stops, the camera does not drift (_process).
## Everything goes back as it was at the end: the settings, the clock, the weather with what
## it left on the ground (Cheats «weather_state»), the player to where they stood. A tap on
## the line over the screen stops it. Tests run it where the player stands (`stay`), without
## the trip to its world; there without the right to cheat (a server without «Читы»), the
## cases of the clock and the weather are left out.
##
## The quick check (BenchQuick, the user's ask 2026-12-26) goes the same way with waits of its own (_hasten), so as to be
## through in two or three minutes: it comes into the world in the forest, where its first cases are, walks from there to
## its camp (_stand), hides a part of the picture by turns (_by_turns), leaves out what there is no time for (_late), and
## tells also what came between the cases: their stops (_note_stop) and the world built (_places_built), in a few lines at
## the report's top.
##
## Beside the frames of every case a fixed piece of work is timed (BenchPace, _take_yardstick): how fast the processor went
## meanwhile, which a phone changes as it likes, is said in the case's line.
##
## The report (`lines`) is internal text, in English (decision 186): a tab of «Аналитика»
## after the run (DiagReport.tabs, opened at its end) shows a short line a case and copies
## the whole, «Скопировать всё» with the device's lines; it is written to the journal too.
## A chain of parts by topic over BenchPlans: bench_words ← bench_put ← bench_scene ← bench_measure ← this one, the run.

## Told when a case starts and when the run ends («Другое» and «Аналитика» follow it).
signal changed

const Journal := preload("res://src/shared/log/journal.gd")
const HOUR_SETTLE_MS := 3000
## The longest wait for the chunks within reach to be built: at a new place, before any
## other case (a smaller pixel reaches farther), and for the trip there. A weak phone builds
## a chunk in about half a second (the Huawei, 2026-12-11), a place's hundred in a minute.
const PLACE_BUILT_MOST_MS := 150000
## How long a case settles again when the settling brought something to build (_run).
const SETTLE_AGAIN_MS := 1000
## Fewer chunks than this left to build on arriving: the building is not timed.
const STREAM_LEAST := 4
## Where the autosave case saves (SaveGame.bench_start), deleted after it.
const SAVE_DIR := "user://bench_save"

## A run is under way.
var running := false
## Asked for and on the way to its world: it runs once that world is in play.
static var _queued := false
## The run ended in its world: its report is opened where it was started, once that is up.
static var _show_report := false
## When the run was asked for (msec): its trip to its world counts in the quick check's time.
static var _asked_at := 0
var settle_ms := SETTLE_MS
var place_built_most_ms := PLACE_BUILT_MOST_MS
## The base timed first, and the last one timed (BenchPlans._with_agains).
var _first := {}


func _init(g) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# The game is not left alone while it runs: the camera would drift round (CameraRig.drift_rate)
	# and its culling boxes hold the views all round, more drawn as the run goes on.
	if running and game.view != null:
		game.view.wake()
	if _walker != null:
		_walker.step()
	if _trails != null:
		_trails.step()
	if _kites != null:
		_kites.step()
	if _queued and _in_world():
		_queued = false
		if in_bench_world():
			start()
	elif _show_report:
		# Once the world is seen: the report opens over the paused game, whose menu took itself for the main one before.
		if _in_world() and game.warmup == null and (game.menu == null or game.menu.settled):
			_show_report = false
			_open_report()
		elif not _back_in and game.menu != null and game.menu.visible and not game.menu.loading:
			_show_report = false
			game.menu.open_benchmark()
	if not _queued and not in_bench_world():
		if not _in_world() and not (game.menu != null and game.menu.visible and not game.menu.loading):
			return
		# Back where a run was started, or where one left in the middle led: the playtest switches never saved too.
		BenchSettings.give_back(game.settings)
	if not running and not _queued and not _show_report:
		# Asleep until a run starts or is queued (start, _to_bench_world, the run's end).
		set_process(false)


## The benchmark may start now: not on a server (it would leave it for its world), not
## while a world loads or a run is under way.
func can_start() -> bool:
	return not running and not _queued and game.link.join_url == "" and (_in_world() or not game.world_started)


## Starts a run of the kinds `kinds` (BenchPlans.KINDS, any of them together; or one short check alone, SHORT) from
## the menu.
func run(kinds: Array) -> void:
	if running or _queued:
		return
	_kinds = [short_of(kinds)] if short_of(kinds) != "" else KINDS.filter(func(k: String) -> bool: return k in kinds)
	if _kinds.is_empty():
		return
	start()


func pick(k: String, on: bool) -> void:
	if on and not k in picked and k in KINDS:
		picked.append(k)
	elif not on:
		picked.erase(k)


## Starts a run: in the benchmark's world (or where the player stands, `stay`), with the
## windows closed; elsewhere goes there first (_to_bench_world). Does nothing while one runs.
func start() -> void:
	if running:
		return
	if not stay and not in_bench_world():
		_to_bench_world()
		return
	if not _in_world():
		return
	running = true
	set_process(true)
	_stop = false
	_results = []
	_notes = []
	_warm_ms = 0
	_cut = 0
	_first = {}
	_anchor = {}
	_started = Time.get_ticks_msec()
	_came_ms = _started - _asked_at if _asked_at > 0 else 0
	_left_out = []
	_stops = []
	_places_built = []
	_let_be = 0
	# The frame the world came into play in was still building it.
	_building_till = Engine.get_process_frames() + 1
	_started_at = Time.get_datetime_string_from_system(false, true)
	game.hud.close_windows()
	_cheats = game.settings.may_cheat()
	_plan_list = _plan()
	steps = _plan_list.size()
	step = 0
	case_name = ""
	_show_line()
	_remember()
	Journal.info("perf", "benchmark started, %d cases" % steps)
	game.perf.on_frame = _on_frame
	_measure_drawing(true)
	var waits := _hasten()
	await _run()
	_measure_drawing(false)
	game.perf.on_frame = Callable()
	_collect = false
	await _restore()
	_make_report()
	settle_ms = waits[0]
	measure_ms = waits[1]
	place_built_most_ms = waits[2]
	built_most_ms = waits[3]
	_asked_at = 0
	Journal.info("perf", "benchmark\n" + text())
	running = false
	_hide_line()
	changed.emit()
	if not stay and in_bench_world():
		# Back where it was started; the report opens there (_process).
		_show_report = true
		set_process(true)
		game.restart(_back_in)
		return
	# The report on its tab of «Аналитика», over the world as it was.
	if _in_world():
		_open_report()


## Sets the quick check's waits (BenchQuick) where they are shorter than the run's, returning those: [settling, timing, the
## world built round a new place, before another case].
func _hasten() -> Array:
	var was := [settle_ms, measure_ms, place_built_most_ms, built_most_ms]
	if _quick():
		settle_ms = mini(settle_ms, Quick.SETTLE_MS)
		measure_ms = mini(measure_ms, Quick.MEASURE_MS)
		place_built_most_ms = mini(place_built_most_ms, Quick.PLACE_BUILT_MOST_MS)
		built_most_ms = mini(built_most_ms, Quick.BUILT_MOST_MS)
	return was


## Times the drawing of the screen and of the 3D view on the CPU and the GPU while the run lasts (PLATFORM-2A: what
## of «draw» the renderer works and what it waits, for the screen above all); left on after where the far chunks'
## budget reads them (Main._note_slack, on a PC).
func _measure_drawing(on: bool) -> void:
	if on:
		_drawn = []
		for vp: Viewport in [get_viewport(), game.view.viewport]:
			if vp != null:
				_drawn.append(vp.get_viewport_rid())
	var slack = game.chunks.slack if game.chunks != null else null
	var keep: bool = not on and slack != null and slack.on
	for rid in _drawn:
		RenderingServer.viewport_set_measure_render_time(rid, on or keep)
	if not on:
		_drawn = []


## Saves the world being played and starts the game again in the benchmark's world, made
## anew; the run starts once it is in play (_process).
func _to_bench_world() -> void:
	if not can_start():
		return
	_back_in = _in_world()
	_queued = true
	set_process(true)
	_show_report = false
	_asked_at = Time.get_ticks_msec()
	BenchLand.come_to = "forest" if _quick() else "spawn"
	if _back_in:
		game.save.flush()
	BenchSettings.leave(game.settings)
	game.save.get_script().bench_next = true
	Journal.info("perf", "benchmark: to its world")
	game.restart(true)


## The report on its tab of «Аналитика», over the world.
func _open_report() -> void:
	if not get_tree().paused:
		game.hud.toggle_menu()
	game.hud.open_settings("settings")
	game.hud.settings_menu().show_benchmark()


## The report as copied: its lines, the groups under «###» headings (a tab of «Аналитика»
## is under «##», DiagReport.page_text).
func copied() -> Array:
	return lines.map(func(l: Array) -> String: return ("### " if l[1] == "strip" else "") + l[0])


func text() -> String:
	return "\n".join(copied())

# --- The cases -------------------------------------------------------------------------


## The cases in the order they run: {group, name, place, and what each changes from the
## base: hour, weather (an id), values (settings), map (shadow map index), hide (a part's
## name), hud (false: hidden), turn (steps)}.
func _run() -> void:
	for at in _plan_list.size():
		var c: Dictionary = _plan_list[at]
		if not _in_world():
			_stop = true
			_notes.append("The world was left after %d of %d cases." % [step, steps])
			return
		if _stop:
			_notes.append("Stopped by the player after %d of %d cases." % [step, steps])
			return
		step += 1
		var called: String = c.name if c.group in ["places", "base"] else "%s: %s" % [c.group, c.name]
		if _late(at):
			_left_out.append(called)
			continue
		case_name = called
		_own_doing = Quick.by_turns(c)
		_show_line()
		changed.emit()
		if c.place != _place:
			if not await _go(c.place):
				continue
		var by_turns: bool = _quick() and Quick.by_turns(c)
		var hour_changed := await _apply(_whole(c) if by_turns else c)
		var held: String = c.get("hold", c.get("switch", ""))
		if held != "" and not held in game.character.lights_held():
			_leave_out(c, "No %s could be put in the hand: its cases left out." % held)
			continue
		var left := 0
		var rebuild: bool = c.get("rebuild", false)
		if c.get("stream", false):
			# The chunks round the player built while timed, as when the game is played.
			game.chunks.hold = false
			await get_tree().process_frame
			left = game.chunks.left_to_build()
			if left < STREAM_LEAST:
				_leave_out(c, "The world round the player was built already: its building not timed.")
				continue
		else:
			if _quick() and _new_place:
				# The shaders first, the world built as in play meanwhile: they are built only while the game goes on.
				game.chunks.hold = false
				await _warm()
			await _built(place_built_most_ms if _new_place else built_most_ms)
			_new_place = false
		await _warm()
		await _dressed()
		# A shader changed (recode) is built again in the frames that first draw it; the forest fire's smoke takes as
		# long to rise in full (it lives 3.5 s).
		var longer: bool = hour_changed or c.has("recode") or c.has("wildfire")
		await _wait(settle_ms * int(c.settle) / Quick.SETTLE_MS if c.has("settle")
			else settle_ms * HOUR_SETTLE_MS / SETTLE_MS if longer else settle_ms)
		if c.has("comes"):
			await _come(c.phenomenon, c.comes)
		if not c.get("stream", false) and _left_to_build() > _let_be and _in_world():
			# What the settling brought to build (the weather's ground, the trees painted again, an edit) is built
			# before the case is timed, not left out of the picture by the world held.
			await _built(built_most_ms)
			await _wait(SETTLE_AGAIN_MS)
		if rebuild and game.chunks.far_drawn().is_empty():
			# A small picture's reach ends with the chunks built first (a phone's browser, 2026-12-24: «0 of 0»).
			_leave_out(c, "No chunk is drawn beyond those built first: far chunks built again not timed.")
			continue
		var slack = game.chunks.slack
		var was_on: bool = slack.on
		if c.get("base_budget", false):
			slack.on = false
			slack.budget_us = slack.BASE_US
		var threads_were: bool = game.chunks.threads
		if c.get("no_threads", false):
			game.chunks.threads = false
		# The generator's worker (WorldGen.threads, optimization row 12b: the terrain of new chunks): off with the
		# chunks' workers, or alone. A task away ends as it would; the next terrain is the main thread's.
		var gen = game.get("gen")
		var gen_threads_were: bool = gen != null and gen.get("threads") == true
		if gen_threads_were and (c.get("no_threads", false) or c.get("no_gen_threads", false)):
			gen.threads = false
		var as_before: bool = c.get("as_before", false)
		if as_before:
			game.chunks.set_as_before(true)
		if rebuild:
			game.chunks.hold = false
			left = game.chunks.unbuild_far()
		_budgets = [0, 0]
		_holes = 0
		var walk: bool = c.get("walk", false)
		var walked := []
		var r := {}
		if walk:
			game.chunks.hold = false
			var way := -WALK_WAY if c.get("back", false) else WALK_WAY
			if c.has("to"):
				way = _way_to(c.to)
			walked = await _walk(Vector2(way.y, way.x) if c.get("side", false) else way, c.get("ms", WALK_MS), c if by_turns else {})
			r = walked[0]
		elif c.get("windows", false):
			_window_at = 0
			_window_last = 0
			r = await _measure("", false, c.get("ms", WINDOW_ROUNDS * WINDOW_STEPS * SWITCH_MS), _window_step)
			if not r.get("switches", {}).is_empty():
				r.switches.what = "window steps"
		elif c.get("turning", false):
			_turn_at = 0
			_turn_last = 0
			r = await _measure("", false, -1, _turn_step)
			game.view.reset_turn()
			if not r.get("switches", {}).is_empty():
				r.switches.what = "camera steps"
		elif c.get("dig", false):
			game.chunks.plants_all_round = c.get("old", false)
			_to_dig = _tops_to_dig()
			_dug_at = 0
			r = await _measure("", false, -1, _dig)
			game.chunks.plants_all_round = false
			_fill_dug()
		elif by_turns:
			r = await _by_turns(c)
		else:
			if c.get("autosave", false):
				game.save.bench_start(SAVE_DIR, c.get("inline", false))
			r = await _measure(c.get("switch", ""), c.get("tap", false))
		var budget := " · budget %.1f ms" % (_budgets[0] / 1000.0 / maxi(1, _budgets[1]))
		r.name = c.name
		if c.get("autosave", false):
			var saved: Dictionary = game.save.bench_stop()
			r.name = "%s (%d saves, the slowest frame of a save's work %.1f ms)" % [c.name, saved.saves, saved.worst]
		if c.get("night_water", false):
			r.name += _night_water()
		if walk:
			r.name = "%s (%d cells%s, a hole on the screen in %d %% of the frames, the screen whole %s after%s)" % [c.name,
				roundi(walked[1]), " through everything" if _cheats else "", roundi(100.0 * _holes / maxi(1, r.frames)),
				"%.1f s" % (walked[2] / 1000.0) if walked[2] >= 0 else "not %d s" % (_whole_most() / 1000), budget]
			# Far from the place: the next case goes there again. By the place walked to: the last cells at once.
			_place = c.get("to", "")
			if _place != "" and _in_world():
				_new_place = true
				_stand(_place)
		elif c.get("stream", false):
			r.name = "%s (%d left to build at the start%s)" % [c.name, left, budget]
		elif rebuild:
			var built: int = left - game.chunks.left_to_build()
			r.name = "%s (%d of %d, %.1f a second%s)" % [c.name, built, left, built * 1000.0 / measure_ms, budget]
		if _unbuilt != Vector2i.ZERO and not c.get("stream", false):
			r.name += " (timed with %d chunks and %d paints left to build)" % [_unbuilt.x, _unbuilt.y]
		slack.on = was_on
		game.chunks.threads = threads_were
		if as_before:
			game.chunks.set_as_before(false)
		if gen_threads_were:
			gen.threads = true
		r.group = c.group
		r.base = c.get("base", false)
		r.case = case_name
		# How the quick check's summary calls the case (Quick.summary).
		r.scene = c.get("scene", "the forest by day" if r.base else "")
		r.part = c.get("part", "without " + c.name if c.group == "hidden" else "")
		# What it is set against: the base timed last before it (the forest's base for the
		# places), so what changes over the run (heat, the world) is not a case's.
		r.ref = _first if c.get("ref", "") == "first" else _anchor
		if c.has("ref_name"):
			r.ref = _named(c.ref_name, r.ref)
		if r.has("shown"):
			# By turns: against its own frames with the part shown.
			r.ref = r.ref.merged(r.shown, true)
			r.erase("shown")
			if walk:
				# A walk has no case it stands against but itself: the summary tells its change under its own scene.
				r.ref.name = r.name
		if c.get("pace", false) and not r.ref.is_empty():
			r.name = "%s (held to %s, uneven frames %d %% against %d %%)" % [c.name,
				"none" if Engine.max_fps == 0 else str(Engine.max_fps), roundi(r.uneven * 100.0), roundi(r.ref.uneven * 100.0)]
		if r.base:
			_first = r
		if r.base or c.get("anchor", false):
			_anchor = r
		_results.append(r)
		_undo(c, _plan_list[at + 1] if at + 1 < _plan_list.size() else {})
		if _quick():
			# In a frame of its own, so that a stop of it is told by this case, not by the next one's (_note_stop).
			await get_tree().process_frame
		if c.has("wildfire"):
			# The fire put out, its flames, sparks and smoke die out before the next case settles.
			await _wait(FIRE_FADES_MS)
		if c.has("recode") and not (at + 1 < _plan_list.size() and _plan_list[at + 1].has("recode")):
			# The shaders as they were built again before the next case settles (the next one changing them too
			# settles longer itself).
			await _wait(settle_ms)
