extends "res://src/client/ui/bench/bench_plans.gd"
## The benchmark («Настройки» → «Другое» → «Бенчмарк», the user's ask 2026-12-01): the
## game runs itself through what changes the frame rate and times each case on the device,
## then writes a report of where the frames drop, for whoever looks for what to make
## lighter. Which cases a run times are its kinds' (BenchPlans, the part before this one: a general run of a few
## minutes, and one for each kind of situation: the shadows, the graphics, the weather, the water, the world's
## building, any of them together; the user's asks 2026-12-13), each one change from the base (the player's own
## graphics settings, a forest, noon, clear weather, the camera as it is): the time of day, a weather, a graphics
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
## renderer's counts. The frame-rate limit is lifted, «Авто» quality held and the real
## time and weather set aside for the run; the clock stops, the camera does not drift (_process).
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

## Told when a case starts and when the run ends («Другое» and «Аналитика» follow it).
signal changed

const Journal := preload("res://src/shared/log/journal.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Clock := preload("res://src/shared/game/clock.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Pace := preload("res://src/client/ui/bench/bench_pace.gd")
const BenchShaders := preload("res://src/client/ui/bench/bench_shaders.gd")
const BenchWalker := preload("res://src/client/ui/bench/bench_walker.gd")
const BenchFlock := preload("res://src/client/ui/bench/bench_flock.gd")
const BenchKites := preload("res://src/client/ui/bench/bench_kites.gd")
const BenchTrails := preload("res://src/client/ui/bench/bench_trails.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const PhotoMode := preload("res://src/client/ui/photo/photo_mode.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const CardViewer := preload("res://src/client/ui/book/card_viewer.gd")

## How long a case settles before it is timed (a new hour: the sun's rays laid out again),
## and how long it is timed (ms of the clock).
const SETTLE_MS := 1500
const HOUR_SETTLE_MS := 3000
const MEASURE_MS := 3000
## The longest wait for the chunks within reach to be built: at a new place, before any
## other case (a smaller pixel reaches farther), and for the trip there. A weak phone builds
## a chunk in about half a second (the Huawei, 2026-12-11), a place's hundred in a minute.
const PLACE_BUILT_MOST_MS := 150000
const CASE_BUILT_MOST_MS := 60000
const TRIP_MOST_MS := 40000
## The player stands at a place already when within so many cells of it (_remember).
const STAND_NEAR := 4.0
## Frames in a row with nothing left to build before a case is timed (_built): what is within
## reach is listed again a frame or more after a setting changed the picture's size, and the
## user saw cases timed with the world not whole (2026-12-13).
const BUILT_STEADY_FRAMES := 3
## How long a case settles again when the settling brought something to build (_run).
const SETTLE_AGAIN_MS := 1000
## The longest a case waits for the creatures of the phenomenon it holds to come (_come), and how near the player those in
## the air are timed (world units): most of a screen's height, so they stay on it as long as a case lasts.
const COME_MOST_MS := 30000
const COME_NEAR := 8.0
## Fewer chunks than this left to build on arriving: the building is not timed.
const STREAM_LEAST := 4
## After each switch (or tap), the slowest of this many frames from it on is what it cost (_after).
const SWITCH_FRAMES := 4
## The longest wait for the shaders a case's settings need, built before it is timed (_warm).
const WARM_MOST_MS := 120000
## The longest wait for the figure's sheet with what a case put in hand, built before it is timed (_dressed).
const DRESS_MOST_MS := 20000
const GIVEN_MOST_MS := 3000
## The walk through new land (_walk): the way it pushes on the screen (up), and its steps aside where it is stopped:
## fewer than STUCK_CELLS cells in STUCK_MS, then SIDE_MS aside.
const WALK_WAY := Vector2(0.0, -1.0)
const STUCK_MS := 500
const STUCK_CELLS := 0.5
const SIDE_MS := 700
## A frame longer than this is a freeze (PerfPanel.FREEZE_MS), or than FREEZE_TIMES the case's usual (median) frame
## where that is longer: on a phone whose every frame took over 50 ms (a Huawei, 2026-12-11) every frame was a
## freeze, set apart, and most cases came out at 0 fps.
const FREEZE_MS := 50.0
const FREEZE_TIMES := 2.0
## What a mark says in a freeze's line is cut to this many characters (_said); the tap's mark (PerfPanel.TAP) says the
## control under it, which the case names already, so its say is left out.
const SAID_MOST := 60
const TAP_MARK := "tap"
## The parts of the game's code held to the chunks' budgets (Main: the world made round the players, the chunks
## built): «budgeted» in a case's line (_budgeted).
const BUDGETED := ["world", "chunks"]
## Where the autosave case saves (SaveGame.bench_start), deleted after it.
const SAVE_DIR := "user://bench_save"
## The frames of a case whose renderer's times are left out (_summed): they come this many frames late.
const RENDER_LAG := 6
## A case this much slower than the base (ms a frame) is a drop, this much faster a gain.
const DIFFERENT_MS := 0.3
## A case taking this many ms more of the GPU than its base is shown as a big drop (By the GPU).
const BIG_GPU_MS := 4.0
## The processor's speeds of a case and of its base so far apart (shares of its best) are told with their difference (_delta).
const UNEVEN := 0.08
## A drop of this many frames a second is shown red.
const BIG_DROP := 10.0
## A case whose game's code takes this much longer than its base's (ms a frame) gets a line of
## the parts that grew (_work_change), those by at least WORK_GREW, the most first.
const WORK_MORE_MS := 0.2
const WORK_GREW := 0.05
## Lines of the lists of the biggest drops and gains.
const TOP := 12
## The screens' usual rates (frames a second) and how near one the pause menu's frames must come to be taken as
## capped by it (_screen_rate).
const USUAL_RATES := [30.0, 48.0, 50.0, 60.0, 72.0, 75.0, 90.0, 100.0, 120.0, 144.0, 165.0, 240.0]
const NEAR_RATE := 0.05
## A screen is taken to have gone down to fewer frames a second (_rate_fell) by this many times or more, and when this
## many cases or more ran as fast as it then showed.
const FELL_BY := 1.25
const FELL_LEAST := 5
## The groups of the report, in its order: key, strip, the line under it ({at}: where the
## base was timed).
const GROUPS := [["base", "Base over the run", "The base timed again every few cases, {at}, by day: the cases are set against the last one before them, so what changes as the run goes on (the device heating up, the world still changing round a place just reached) is not taken for a case's. Δ here is against the first."],
	["places", "Places", "The forest at night, in the morning and in the evening, set against its day; a torch in hand there at night, away from fires, against the night there; the lake's day, the town's (96 things in rows) and the campfires' nights against the forest's day, the lake's night against its day."],
	["weather", "Weather", "One weather each, {at}, by day. The forest fire there: the trees and the grass nearest the player alight, as many as burn at once (a fire at its most), held as they burn (nothing spreads or burns out while timed)."],
	["graphics", "Graphics", "One change from the player's settings each, {at}, by day."],
	["menu", "Menu open", "The pause menu open over the paused game, {at}, by day: the world behind not drawn once its blur is whole, as played, and drawn behind it all the same, as before (optimization row 8)."],
	["windows", "Windows", "{at}, by day, a step every half a second: the bag opened (grown to one of every thing where the playtest switches are allowed), a thing given into it, closed, the settings opened, each of their sections, closed, the knowledge book opened, its animals' tab, closed; the windows kept as built and shown again in part, as played, then built whole each time, as before optimization row 18. With what each step cost."],
	["camera", "Camera", "{at}, by day, a step every quarter of a second, as the buttons are tapped: the world turned a step one way (pressed, let go), back, the other way, back, and the camera put back as it was. With what each step cost (a phone's browser stood 50-90 ms after the turn buttons let go, 2026-12-15)."],
	["hidden", "Hidden parts", "One part of the picture hidden each (the small ones together), {at}, by day."],
	["code", "Game code", "{at}, by day: the server inside the game (single player) stepped every frame and its animals put where each snapshot says, as before optimization row 22 (now 20 steps a second, the animals gliding between): compare the parts server players, server animals, server clock, server storms and animals with the base's. In the weather's run the sky's slow part (its light, grade, the season's tints, the weather's wants) worked out every frame, as before optimization row 21 (now 10 times a second): compare the part sky."],
	["world", "World building", "The other cases are timed with the world round the player built and held as it is; these while it is built, as in play, {at}, by day: on arriving, then the chunks beyond the nearest let go of and built again (their meshes; the land is made already) at the budget the frame allows here and at the base one (the far chunks' budget a frame, ms on average), then a walk through new land from there (and the other way at the base budget)."],
	["shadows", "Shadows", "One step of Shadow quality each, set against the player's own step there: {at} by day (the sun's), with a torch in hand there at night (the torch's), by the campfire with a lantern and a torch set down at night (the lights'), by the campfire in the ears at night (the plants' from the fire, the steps they cast at); by the campfire at night also with a figure walking round it, on its own layer and lit by the real shadow as before optimization row 24, with the kept shadows not drawn again (at high, set against high there, when the player's own step keeps none) and with the thing in hand switched every half a second, set against the night there, with what each switch cost."],
	["drawing", "Drawing", "The drawing itself, {at}, by day: the stencil marks off (on GL the depth prepass they force; "
		+ "on a Mali GPU their writes cost all the same), in the graphics' run the trees' marks alone off and the same "
		+ "shaders built again unchanged (the control: a gain there is the rebuilding's, not the marks'); the trees' crowns "
		+ "working out their light before throwing their empty texels away, as before SHADERS-3A; every crown laid out as "
		+ "before SHADERS-3B; in the graphics' run the colour grade run on every screen pixel, as before optimization "
		+ "row 20; vsync off; in the town by day, its things drawn unmerged, a mesh each and "
		+ "casting themselves, as before optimization row 16, set against the town's day."],
	["save", "Saving", "Saves as while playing, {at}, by day, into a folder of their own deleted after, the next begun as soon as one ends, each with the chunks round the player and the map under them changed: the end of each save (the player, world.json, the files moved) a step a frame, the map every 4th save, packed quickly, as played; then the way before optimization row 9 (the end in one frame with the last chunk, the map with every save, zstd). Its line says the saves ended and the slowest frame of a save's own work."],
	["camp", "Camp by the lake", "The quick check's camp: a lake's beach by a wood with a campfire, a lantern and the latest things of the game (content/core/bench_world.yaml `camp`), so the trees, the water, the things and the lights are all in one picture. Its day against the forest's day, its weathers and its night (a torch in hand) against its day; at night a storm against that night, and each part of it hidden, or the pixel larger, by turns against the same case's own frames without that."],
	["water", "Water effects", "At the lake, by day."],
	["water_night", "Water at night", "At the lake at night, one part off each, set against the night there."],
	["novelties", "Novelties", "The latest things of the game in rows in a clearing (the run New; content/core/bench_world.yaml `novelties`): all of them left out, then each kind of thing left out in turn (what it gains is what it costs), by day in a storm's wind, against their day; at night each light left out in turn and the northern lights held on, against their night. Their day is set against the forest's day, their night against their day."]]
## The playtest switches the run sets, as the settings' fields name them (Settings.CHEAT_SWITCHES): nothing harms the
## player meanwhile, and the walk through everything is off but in the walks (_apply); put back after.
const SAFE := {"no_hunger": true, "no_thirst": true, "no_illness": true, "no_fatigue": true, "no_cold": true, "no_fall_damage": true,
	"invulnerable": true, "animal_attacks": false, "noclip": false}
## What the clock keeps of the weather and what it left (Clock.STATE_MOST), put back after.
const CLOCK_STATE := ["rain", "snowing", "hail", "sand", "fog", "clouds", "snow", "wet", "hail_lies", "puddles", "soak", "shrooms",
	"leaf_fall"]
## ...and of those, what lies on the ground: put back after each weather.
const GROUND_STATE := ["snow", "wet", "hail_lies", "puddles", "soak", "shrooms", "leaf_fall"]

## A run is under way.
var running := false
## The case being timed and how many there are (for the line over the screen and «Другое»).
var step := 0
var steps := 0
var case_name := ""
## The last report: [text, look, the shorter text its tab shows ("" the same)] lines (look
## "strip", "ink", "muted", "danger", "accent"), empty before the first run; kept over the
## restarts of the scene (to the benchmark's world and back), so static.
static var lines: Array = []
## Asked for and on the way to its world: it runs once that world is in play.
static var _queued := false
## Where it was started from, gone back to after the run: a world of this device (true) or
## the main menu.
static var _back_in := false
## The run ended in its world: its report is opened where it was started, once that is up.
static var _show_report := false
## When the run was asked for (msec): its trip to its world counts in the quick check's time.
static var _asked_at := 0
var measure_ms := MEASURE_MS
var settle_ms := SETTLE_MS
var built_most_ms := CASE_BUILT_MOST_MS
## What was still left to build when the case's wait for it ran out (_built): chunks, paints
## (ChunkStreamer.paint_queue: the maps, the trees in 3D); said in the case's line.
var _unbuilt := Vector2i.ZERO
var place_built_most_ms := PLACE_BUILT_MOST_MS

var _stop := false
var _plan_list: Array = []
var _results: Array = []
var _started := 0
var _started_at := ""
## What the run changes, as it was (see _remember, _restore).
var _saved_values := {}
var _saved_map := 0
var _saved_boost := 1.0
var _saved_hour := 12.0
var _saved_weather := -1
var _saved_clock := {}
var _saved_at := Vector3.ZERO
var _hidden_here: Array = []
## The hands before a case put a light in one (_take): [left, right, the one in use]; empty when none was put.
var _saved_hands: Array = []
## The base settings of the run: the player's with the limit lifted, «Авто» held, the real
## time and weather set aside.
var _base_values := {}
var _hour := -1.0
var _weather := ""
var _place := ""
## The player's playtest switches as they were (SAFE's fields).
var _saved_safe := {}
## The place was just reached: the first case there waits longer for it to be built.
var _new_place := false
## The base timed first, and the last one timed (BenchPlans._with_agains).
var _first := {}
var _anchor := {}
## The frames being collected (see _on_frame), each [ms, its six parts, the game's code by part (µs), calls,
## objects, prims, its biggest part and what came before it (PerfPanel's, for a frame over FREEZE_MS), the drawing's
## CPU and GPU ms, its marks (PerfPanel.marks_now: name -> what it says), the yardstick's us (0 in a frame without it)].
var _collect := false
var _rows: Array = []
## The case that goes by turns (_by_turns), its turns so far (BenchPace.sides) and when the last one began (msec).
var _turned := {}
var _turns: Array = []
var _turned_at := 0
## The far chunks' budget over the frames timed: [sum of microseconds, frames].
var _budgets := [0, 0]
## How long the run waited for shaders before its cases (_warm), ms.
var _warm_ms := 0
## The quick check's: how long its world took to be in play (ms from _asked_at), the cases left out for time (_late), the
## stops between its cases, [case, ms, biggest part, what came before it] each (_note_stop), the world built round its places, [place, chunks, ms]
## each, and what was left to build when the last wait for it ran out, let be from then on (_built).
var _came_ms := 0
var _left_out: Array = []
var _stops: Array = []
var _places_built: Array = []
var _let_be := 0
## The case a stop of the frame under way is told by (_note_stop), "" while the benchmark itself hides or changes a part of
## the picture, and the frame till which the frames build the world or shaders with the run waiting for it: no stops of the game's.
var _stop_case := ""
var _own_doing := false
var _building_till := 0
## The cases timed while the game was sent to the background (Away, _measure): they went on once it was back.
var _cut := 0
var _layer: CanvasLayer
var _label: Label
## Half the spread of the bases' ms over the run (see _make_report): a smaller Δ is noise.
var _noise := 0.0
## The shaders a case changed (BenchShaders.recode), to put back after it.
var _recoded := {}
## Vsync as it was before a case turned it off (DisplayServer.VSyncMode), -1 when none did.
var _vsync := -1
## The collectible card a case holds on the screen (`card`).
var _card: CardViewer
## A case set the forest fire burning round the player (Cheats «wildfire»): put out after it.
var _fire_lit := false
## The figure a case has walking round the player (BenchWalker, `walker`), null when none.
var _walker: RefCounted = null
## The animals of the yard a case has round the player (BenchFlock, `flock`), null when none.
var _flock: RefCounted = null
## The beasts walking past the player with their trails behind them (BenchTrails, `trails`), null when none.
var _trails: RefCounted = null
## The kites flown round the player (BenchKites, `kites`), null when none.
var _kites: RefCounted = null
## Frames timed with a chunk on the screen not built yet (ChunkStreamer.lagging).
var _holes := 0
## The walk's look for being stopped (_steer): [when it looked last, where the player was then, till when it steps
## aside, which side (1 right, -1 left)].
var _stuck: Array = [0, Vector3.ZERO, 0, 1.0]
## The way the walk pushes (WALK_WAY, or back the other way).
var _way := WALK_WAY
## The dig cases' tops still to dig and those dug ([cell, material] each), and when the last was dug (msec).
var _to_dig: Array[Vector3i] = []
var _dug: Array = []
var _dug_at := 0
## The windows' cases: the next step (_window_step), when the last was made (msec), whether the bag was grown for them
## (the playtest's «Бесплатные предметы», put back after) and the settings' section shown before.
var _window_at := 0
var _window_last := 0
var _window_grew := false
var _window_section := ""
## The camera's case: the next step (TURN_STEPS) and when the last was made (msec).
var _turn_at := 0
var _turn_last := 0
## The viewports whose drawing is timed on the CPU and the GPU while a run is under way (_measure_drawing).
var _drawn: Array = []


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
		if _in_world():
			_show_report = false
			_open_report()
		elif not _back_in and game.menu != null and game.menu.visible and not game.menu.loading:
			_show_report = false
			game.menu.open_benchmark()
	if not running and not _queued and not _show_report:
		# Asleep until a run starts or is queued (start, _to_bench_world, the run's end).
		set_process(false)


## The world played is the benchmark's (BenchLand).
func in_bench_world() -> bool:
	return game.world_seed == WorldStore.BENCH_SEED


## The benchmark may start now: not on a server (it would leave it for its world), not
## while a world loads or a run is under way.
func can_start() -> bool:
	return not running and not _queued and game.link.join_url == "" and (_in_world() or not game.world_started)


## Starts a run of the kinds `kinds` (BenchPlans.KINDS, any of them together; or the quick check alone, Quick.KIND) from
## the menu.
func run(kinds: Array) -> void:
	if running or _queued:
		return
	_kinds = [Quick.KIND] if Quick.KIND in kinds else KINDS.filter(func(k: String) -> bool: return k in kinds)
	if _kinds.is_empty():
		return
	start()


## The kinds of the run under way or the last one.
static func kinds() -> Array:
	return _kinds


## Whether «Другое» has kind `k` turned on, and turning it on or off there.
func is_picked(k: String) -> bool:
	return k in picked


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
	game.save.get_script().bench_next = true
	Journal.info("perf", "benchmark: to its world")
	game.restart(true)


## The report on its tab of «Аналитика», over the world.
func _open_report() -> void:
	if not get_tree().paused:
		game.hud.toggle_menu()
	game.hud.open_settings("settings")
	game.hud.settings_menu().show_benchmark()


## Stops the run under way after the case being timed (a tap on the line over the screen).
func stop() -> void:
	_stop = true


## The report as copied: its lines, the groups under «###» headings (a tab of «Аналитика»
## is under «##», DiagReport.page_text).
func copied() -> Array:
	return lines.map(func(l: Array) -> String: return ("### " if l[1] == "strip" else "") + l[0])


func text() -> String:
	return "\n".join(copied())


## The report as its tab shows it: [text, look] a line, the shorter text of a case where it has one.
func shown() -> Array:
	return lines.map(func(l: Array) -> Array: return [l[2] if l[2] != "" else l[0], l[1]])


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
			walked = await _walk(Vector2(way.y, way.x) if c.get("side", false) else way, c.get("ms", WALK_MS))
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


## Whether case `at` is left out for the quick check to be through in time (Quick.is_late): the way back to a world played
## takes as long as the way in did; the time the game spent in the background is not counted.
func _late(at: int) -> bool:
	return _quick() and Quick.is_late(_plan_list, at, Time.get_ticks_msec() - _started + _came_ms - _time_away(),
		_came_ms if _back_in else Quick.BACK_MS)


## Leaves case `c` out, the report saying why (`note`, once for all it is true of).
func _leave_out(c: Dictionary, note: String) -> void:
	if not note in _notes:
		_notes.append(note)
	_undo(c)


## What lights and glows at the lake at night, for the night's line: the moon's path on the water (how strong), the
## glowing mushrooms' and the light cells' lights burning (GlowLights), the sea glowing (Sky.glowing_night), the
## ground fog (Sky.ground_fog), the will-o'-the-wisps.
func _night_water() -> String:
	var fx = game.effects
	var path = game.water_mat.get_shader_parameter("sun_path") if game.water_mat != null else null
	var moon: float = path.z if path is Vector4 else 0.0
	var burning := func(set_of) -> int:
		var n := 0
		if set_of != null:
			for l: OmniLight3D in set_of.lights:
				n += 1 if l.visible else 0
		return n
	var wisps := 0
	if fx.wisps != null:
		for w: Dictionary in fx.wisps.wisps:
			wisps += 1 if w.node.visible else 0
	var clock = game.clock
	return " (moon's path %.2f, mushroom lights %d, cell lights %d, sea glow %s, ground fog %.2f, wisps %d)" % [moon,
		burning.call(fx.glows), burning.call(fx.lit), "yes" if game.sky.glowing_night(clock.day, clock.time_of_day)
		else "no", game.sky.ground_fog, wisps]


## The case timed last named `name`, or `or_else` when none is.
func _named(name: String, or_else: Dictionary) -> Dictionary:
	for i in range(_results.size() - 1, -1, -1):
		if _results[i].name == name:
			return _results[i]
	return or_else


## Builds what the case's settings need of the shaders before it is timed (ShaderWarmup.rush: a kind a frame),
## for WARM_MOST_MS at most. Left to the game, a kind every ShaderWarmup.PACE ms, they were built in the case's
## own frames: a phone's first case with the sun's shadow on (a torch in hand at night, «низкое») came out at 500 ms
## a frame, each frame building the next kind, and the cases after a setting tried had stops «after warm-up»
## (2026-12-12).
func _warm() -> void:
	var shaders = game.get("shaders")
	if shaders == null or not shaders.pending():
		return
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	shaders.rush = true
	while shaders.pending() and Time.get_ticks_msec() - from - (_time_away() - gone) < WARM_MOST_MS and _in_world() \
			and not _stop:
		# Said over the screen: on a PC's first start after an update a kind took 15 s, the picture standing (Windows:
		# «not responding»), and the run was taken for hung (2026-12-16).
		_show_line(-1, shaders.left())
		_building_till = Engine.get_process_frames() + 1
		await get_tree().process_frame
	shaders.rush = false
	_show_line()
	_warm_ms += Time.get_ticks_msec() - from - (_time_away() - gone)


## Waits for the figure's sheet with what the case put in hand (Player.dressing: a step of it a frame) before the
## case settles, for DRESS_MOST_MS at most: on a phone at 16 fps the sheet of the torch put in hand (65 frames, a step
## each) outlasted the settling and came out as the case's own frames (Huawei, «forest, night, torch in hand»:
## «camera» +4.2 ms, 2026-12-11). The sheets built for the switches and taps of a case while it is timed are its own.
func _dressed() -> void:
	var player = game.get("player")
	if player == null or not player.has_method("dressing"):
		return
	var from := Time.get_ticks_msec()
	while player.dressing() and Time.get_ticks_msec() - from < DRESS_MOST_MS and _in_world() and not _stop:
		await get_tree().process_frame


## Takes the player to place `place` of the benchmark's world (BenchLand.place; «here»
## stays): false when its world has no such place (its cases are left out).
func _go(place: String) -> bool:
	_new_place = true
	if place == "here":
		_place = place
		return true
	if not game.gen.has_method("place") or not place in game.gen.place_names():
		var note := "No place %s in this world: its cases left out." % place
		if not note in _notes:
			_notes.append(note)
		return false
	_place = place
	var c = game.character
	game.chunks.hold = false
	c.travel_to_column(game.gen.place(place))
	var from := Time.get_ticks_msec()
	await get_tree().process_frame
	while (game.trip.going() or c.arriving != null) and Time.get_ticks_msec() - from < TRIP_MOST_MS and not _stop:
		await get_tree().process_frame
	if place == Quick.CAMP and _in_world():
		_stand(place)
	return true


## Puts the player on the very column of place `place`: a trip comes down on the nearest grass (WorldGen.find_spawn), eight
## cells from the camp's sand.
func _stand(place: String) -> void:
	var cell: Vector2i = game.gen.place(place)
	var at := Vector3(cell.x + 0.5, game.gen.ground_at(cell.x, cell.y) + 1, cell.y + 0.5) * WorldData.CELL
	game.character.teleport(at)
	game.settings.send_cheats({"at": at})


## The way on the screen from where the player is to place `place` (as WALK_WAY).
func _way_to(place: String) -> Vector2:
	var at: Vector3 = game.player.position / WorldData.CELL
	var cell: Vector2i = game.gen.place(place)
	return PixelView.screen_dir((Vector2(cell) + Vector2(0.5, 0.5) - Vector2(at.x, at.z)).normalized())


## Builds the chunks within reach (or waits `most` ms), the game paused meanwhile: they are
## built then on the loading budget, as behind the menu. Done once nothing was left to build
## for BUILT_STEADY_FRAMES frames in a row and the screen has no hole (ChunkStreamer.lagging);
## what was still left when `most` ran out is told in the case's line (_unbuilt). Then holds
## the world as it is (ChunkStreamer.hold) for the case to be timed. The quick check waits for a place once: what a slow
## device had not built by then is let be for the other cases there (_let_be), the screen's holes not.
func _built(most: int) -> void:
	var chunks = game.chunks
	var tree := get_tree()
	chunks.hold = false
	_unbuilt = Vector2i.ZERO
	var was := tree.paused
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	var steady := 0
	var shown := -1
	var least := 0 if _new_place else _let_be
	var most_left := 0
	while steady < BUILT_STEADY_FRAMES and not _stop and _in_world():
		# A frame of building first: what is within reach is listed anew (a smaller pixel).
		await tree.process_frame
		var left := _left_to_build()
		most_left = maxi(most_left, chunks.left_to_build())
		if left <= least and not chunks.lagging:
			steady += 1
			continue
		steady = 0
		if Time.get_ticks_msec() - from - (_time_away() - gone) >= most:
			_unbuilt = Vector2i(chunks.left_to_build(), chunks.paints_left())
			break
		_building_till = Engine.get_process_frames() + 1
		tree.paused = true
		if left != shown:
			shown = left
			_show_line(left)
	tree.paused = was
	if shown >= 0:
		_show_line()
	if not _in_world():
		return
	if _quick():
		_let_be = _left_to_build()
		if _new_place:
			_places_built.append([_place, most_left - chunks.left_to_build(), Time.get_ticks_msec() - from - (_time_away() - gone)])
	chunks.drop_beyond_reach()
	chunks.hold = true


## What is left to build before a case is timed: the chunks within reach not built yet,
## the chunks edited, the paints waiting (the trees drawn again for «light trees»).
func _left_to_build() -> int:
	return game.chunks.left_to_build() + game.chunks.paints_left()


## The game is in the background now (Away): a case timed meanwhile stands (_measure).
func _away() -> bool:
	var a = game.get("away")
	return a != null and a.away


## Waits till `n` of the creatures phenomenon `id` brings (its `runs`, its `flocks`) are about, COME_MOST_MS at the longest.
func _come(id: String, n: int) -> void:
	var kinds := Phenomena.kinds_of(Phenomena.get_record(id))
	var from := Time.get_ticks_msec()
	while _in_world() and Time.get_ticks_msec() - from < COME_MOST_MS and _about(kinds) < n:
		await _wait(250)


## How many creatures of `kinds` are about; of those in the air only the ones overhead (COME_NEAR), as they are soon gone by.
func _about(kinds: Array) -> int:
	var n := 0
	var at := Vector2(game.player.position.x, game.player.position.z)
	for a in game.wildlife.animals:
		if a.kind in kinds and (not a.flying or Vector2(a.pos.x, a.pos.z).distance_to(at) < COME_NEAR):
			n += 1
	return n


## The time the game has spent in the background so far, ms (Away.time_away): left out of the cases' and the waits'
## clocks.
func _time_away() -> int:
	var a = game.get("away")
	return a.time_away() if a != null else 0


func _wait(ms: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < ms and not _stop:
		await get_tree().process_frame


## Sets case `c` over the base; true when the hour changed (the light settles longer).
func _apply(c: Dictionary) -> bool:
	var s = game.settings
	var hour_changed := false
	if _cheats:
		var hour: float = c.get("hour", BASE_HOUR)
		if hour != _hour:
			_hour = hour
			hour_changed = true
			s.set_hour(hour)
		var weather: String = c.get("weather", BASE_WEATHER)
		if weather != _weather:
			_weather = weather
			s.send_cheats({"weather": _weather_index(weather), "weather_now": true, "weather_state": c.get("ground", {})})
		if c.get("wildfire", false):
			_fire_lit = true
			s.send_cheats({"wildfire": true})
		if c.has("phenomenon"):
			# A rare phenomenon held at its height: its plants are built into the chunks round before the case is timed
			# (ChunkStreamer.regrow counts as left to build).
			s.set_phenomenon(c.phenomenon)
		if c.has("eclipse"):
			s.send_cheats({"eclipse": c.eclipse})
	if c.get("walk", false) and _cheats:
		# Nothing stops a walk (Body.noclip): it goes as far each run, not held by the trunks it met (the user's ask,
		# 2026-12-13: the PC's sideways walk went 11 cells), and times the world built as it goes.
		s.noclip = true
		s.apply()
	var values: Dictionary = c.get("values", {})
	var map: int = c.get("map", _saved_map)
	if not values.is_empty() or map != s.shadow_map:
		s.values.merge(values, true)
		s.shadow_map = map
		s.apply()
	if c.get("pace", false) and not _anchor.is_empty():
		# «Предел FPS → ровно» (FramePace) held at once from the base's frames, not after its first 5 s window.
		var pace = game.auto_quality.pace
		pace.seen_rate = _screen_rate()
		pace.window(_anchor.fps)
	for part: String in c.get("hide", []):
		if not game.render_toggles.is_hidden(part):
			game.render_toggles.set_hidden(part, true)
			_hidden_here.append(part)
	if c.has("hud"):
		game.hud.visible = c.hud
	if c.has("moon"):
		game.sky.moon_override = c.moon
	if c.get("keep_dark", false):
		game.sky.keep_dark = true
	if c.get("keep_moon_shadow", false):
		game.sky.keep_moon_shadow = true
	if c.get("no_ever_light", false):
		game.sky.show_ever_light(false)
	if c.has("recode"):
		_recoded = BenchShaders.recode(BenchShaders.shaders_in(game.view.viewport), c.recode)
	if c.get("crowns", false) and TreeVolumes.set_crowns_before(true):
		game.chunks.refresh_trees()
	if c.get("unmerged", false):
		game.props.unmerged = true
	if c.get("walker", false):
		_walker = BenchWalker.make(game)
	if c.has("flock"):
		_flock = BenchFlock.make(game, c.flock, c.get("flock_gives", ["lays"]))
	if c.has("trails"):
		_trails = BenchTrails.make(game, c.trails)
	if c.has("kites"):
		_kites = BenchKites.make(game, c.kites)
	if c.get("moving_lit", false):
		PixelView.moving_lit = true
		_relight()
	if c.get("grade_whole", false):
		game.view.force_whole = true
	if c.get("tick_every_frame", false):
		_tick_every_frame(true)
	if c.get("sky_every_frame", false):
		game.sky.every_frame = true
	for k: String in c.get("held", {}):
		# An effect held on whatever the weather and the land (AirEffects.held, as «Эффекты экрана» holds it).
		game.effects.hold_air(k, c.held[k])
	for k: String in c.get("view_held", {}):
		# An effect of the picture held on (CameraRig.held).
		game.view.hold(k, c.view_held[k])
	if c.has("hoar"):
		# The morning's hoarfrost held on (Sky.hoar_pin): grass, bushes, fences and roofs white-rimmed.
		game.sky.hoar_pin = c.hoar
		game.sky.slow_now = true
	if c.has("dew"):
		game.sky.dew_pin = c.dew
		game.sky.slow_now = true
	if c.has("steam"):
		# A frost's steam over open water held on (Effects.hold_steam): the haze on the water, the puffs rising.
		game.effects.hold_steam(c.steam)
	if c.has("crater"):
		# The blue fires of a crater's rim burning round the player (Effects.hold_crater).
		game.effects.hold_crater(game.player.position)
	if c.has("burning_shots"):
		# Fire arrows burning by the player (Effects.hold_burning).
		game.effects.hold_burning(game.player.position)
	if c.has("meteor"):
		# A meteorite coming down before the player again and again (Effects.hold_meteor), as far off as the nearest may strike.
		game.effects.hold_meteor(game.player.position + Vector3(2.0, 0.0, -7.0))
	if c.has("whirls"):
		# Dust devils and whirls of leaves going round the player (Effects.hold_whirls).
		game.effects.hold_whirls(game.player.position)
	if c.has("fall_bow"):
		# A waterfall's rainbow standing before the player (Effects.hold_fall_bow).
		game.effects.hold_fall_bow(game.player.position + Vector3(0.0, 0.0, -1.0))
	if c.has("way_back"):
		# The light and the sparks of the first minutes after a death held on (Sky.hold_way_back), the sack off to the north-east.
		game.sky.hold_way_back(game.player.position + Vector3(40.0, 0.0, -30.0))
	if c.has("fight"):
		game.fight_fx.hold(true)
	if c.has("dust"):
		# The diamond dust of a hard frost held on (Sky.dust_pin): the specks drifting in the air (Effects.diamond).
		game.sky.dust_pin = c.dust
		game.sky.slow_now = true
	if c.get("ash", false):
		game.effects.hold_ash(true)
	if c.get("blown", false):
		game.effects.hold_blown(true)
	if c.get("snow_deep", false):
		game.effects.hold_snow(true)
	if c.get("fall_deep", false):
		game.effects.hold_falls(true)
	if c.get("fog_ways", false):
		game.tracks.hold_fog(true)
	if c.get("dive", false):
		game.effects.hold_dive(true)
	if c.get("near", false):
		game.effects.hold_near(true)
	if c.get("wall", false):
		game.effects.hold_wall(true)
	if c.get("land_steam", false):
		game.effects.hold_land_steam(true)
	if c.get("heat", false):
		game.sky.hold_heat(true)
	if c.has("photo_filter"):
		# A photo mode's filter on the world's picture (PhotoMode.FILTERS by name: its grade pass, photo_look).
		for f: Array in PhotoMode.FILTERS:
			if f[0] == c.photo_filter:
				var u := PhotoMode.look_uniforms(f[1])
				u["photo_on"] = true
				for k: String in u:
					game.view.set_grade(k, u[k])
	if c.has("look"):
		# A screen effect (Crt.LOOKS) on the world's picture, whatever the setting.
		game.view.set_look(c.look, 0, 0)
	if c.get("peace", false):
		# The peaceful circle of a server's start (Land.peace) laid by the player, who stands just out of it to the south.
		var p: Vector3 = game.player.position / WorldData.CELL
		game.land.take_start([Vector2(p.x, p.z - game.rules.peace_radius - PEACE_OUT)])
	if c.has("card") and not Cards.ALL.is_empty():
		# A collectible card of the richest grade alive over the whole screen (CardViewer); `made`: put together just now,
		# in silence; `find`: a thing of a collection instead, got just now.
		var record: Dictionary = Cards.ALL[0] if not c.get("find", false) or Cards.OF.is_empty() else Cards.OF.values()[0]
		_card = CardViewer.new(record, Cards.GRADES.size() - 1, 1 if c.get("made", false) else 0)
		game.hud.add_child(_card)
	if c.get("glow", false):
		# The glow of the storages a search finds (FoundGlow) round every thing of the place, their pins over them.
		game.hud.hold_pins(true, true)
	if c.get("pins", false):
		# The pins over the chests (ChestMarks) over every thing of the place.
		game.hud.hold_pins(true)
	if c.get("lock", false):
		game.hud.hold_lock(true)
	if c.has("leave_out"):
		# The novelties of the case taken out of the drawing as if gone (Props.leave_out), the world keeping them.
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, true)
	# The things drawn anew a few a frame (Props.redressing), whole before the case is timed.
	var from := Time.get_ticks_msec()
	await get_tree().process_frame
	while game.props.redressing() and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
		await get_tree().process_frame
	if c.has("vsync"):
		_vsync = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if c.vsync else DisplayServer.VSYNC_DISABLED)
	if c.has("hold") or c.has("switch"):
		await _hold(c.get("hold", c.get("switch", "")))
	if c.get("still", false):
		game.effects.hold_shadows(true)
	if c.get("follow", false):
		game.effects.follow_always(true)
	if c.get("one_shadow", false):
		game.effects.nearest_alone(true)
	if c.get("tap", false):
		game.hud.open_person()
	if c.get("windows", false):
		await _windows_ready(c.get("whole", false), not c.get("as_is", false))
	if c.get("menu", false):
		game.hud.draw_behind_menu = c.get("drawn", false)
		if not game.hud.pause_open():
			game.hud.toggle_menu()
	await get_tree().process_frame
	return hour_changed


## The windows' case set up: with `grow` the bag grown to one of every thing where the switches allow it (the playtest's
## «Бесплатные предметы», Protocol.GIVE_ALL), waited for; the settings made; with `whole` every window built whole each
## time, as before optimization row 18. The light the cases after it hold goes into the bag first: the bag back to its own
## slots (Workshop.take_back_all) keeps them full, so a torch asked for later found no room and its cases were left out (a
## phone's browser, 2026-12-24).
func _windows_ready(whole: bool, grow := true) -> void:
	var s = game.settings
	if grow and _cheats and not s.free_items:
		if not stay and _give(HELD_LIGHT):
			await _given(HELD_LIGHT)
		_window_grew = true
		s.set_free_items(true)
		var from := Time.get_ticks_msec()
		var inv = game.character.inventory
		while inv.slots.size() <= inv.base and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
			await get_tree().process_frame
	var hud = game.hud
	hud.settings_menu()
	_window_section = hud.settings_window.sections.get("settings", "game")
	hud.bag.whole = whole
	hud.settings_window.keep = not whole
	hud.keep_book = not whole


## The windows' case undone: the windows closed, the bag back to its own slots, the settings' section as it was.
func _windows_undone() -> void:
	var hud = game.hud
	if hud.bag_open():
		hud.toggle_bag()
	if hud.settings_open():
		hud.settings_window.close()
	if hud.book_window != null and is_instance_valid(hud.book_window) and hud.book_window.visible:
		hud.book_window.close()
	hud.bag.whole = false
	hud.settings_window.keep = true
	hud.settings_window.sections["settings"] = _window_section
	hud.keep_book = true
	if _window_grew:
		_window_grew = false
		game.settings.set_free_items(false)


## Puts light `id` in the left hand alone, given into the bag first when it has none (_give, then waiting for it to
## reach the bag's copy).
func _hold(id: String) -> void:
	if _give(id):
		await _given(id)
	_take(id)


## Waits for the `id` asked for (_give) to reach the bag's copy.
func _given(id: String) -> void:
	var from := Time.get_ticks_msec()
	while game.character.count(id) < 1 and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
		await get_tree().process_frame


## Asks the server for one `id` (a recipe's, Protocol.CRAFT_FREE) when the bag has none, «Бесплатные предметы»
## turned on for that one ask (the benchmark's world is thrown away after the run): true when asked.
func _give(id: String) -> bool:
	if game.character.count(id) > 0 or not game.settings.send_cheats({"free_items": true}):
		return false
	game.net.request(Protocol.CRAFT_FREE, [id])
	game.settings.send_cheats()
	return true


## Puts `id` in the left hand, the hand in use, and nothing in the right one when the bag has it; the hands as they
## were kept for _undo. Already there from the case before (_undo): the hands are as they should be.
func _take(id: String) -> void:
	if game.character.count(id) < 1:
		return
	var hands = game.controls
	if not _saved_hands.is_empty() and hands.hands[0] == id:
		return
	if _saved_hands.is_empty():
		_saved_hands = [hands.hands[0], hands.hands[1], hands.active]
	hands.put_in_hand("", 1, false)
	hands.put_in_hand(id, 0, false)


## Takes case `c` back to the base (the hour stays: the next case sets its own). A weather
## goes back to the base's at once, with what it left on the ground as it was; the forest
## fire is put out. The light held stays in the hand where case `next` holds the same (each change of the hands builds the
## figure's sheet anew, _dressed).
func _undo(c: Dictionary, next := {}) -> void:
	var s = game.settings
	if s.noclip:
		s.noclip = false
		s.apply()
	if c.has("values") or c.has("map"):
		s.values.merge(_base_values, true)
		s.shadow_map = _saved_map
		s.apply()
	if c.has("weather") and _cheats:
		_weather = BASE_WEATHER
		var ground := {}
		for k: String in GROUND_STATE:
			ground[k] = _saved_clock[k]
		s.send_cheats({"weather": _weather_index(BASE_WEATHER), "weather_now": true, "weather_state": ground})
	if _fire_lit:
		# Put out with nothing burnt: the forest stays as it was for the cases after (and at the end of a run stopped
		# in the middle of the case, _restore).
		_fire_lit = false
		s.send_cheats({"wildfire": false})
	if c.has("phenomenon") and _cheats:
		s.set_phenomenon("")
	if c.has("eclipse") and _cheats:
		s.send_cheats({"eclipse": -1.0})
	for part: String in _hidden_here:
		game.render_toggles.set_hidden(part, false)
	_hidden_here = []
	game.hud.visible = true
	if c.has("moon"):
		game.sky.moon_override = -1.0
	if c.get("keep_dark", false):
		game.sky.keep_dark = false
	if c.get("keep_moon_shadow", false):
		game.sky.keep_moon_shadow = false
	if c.get("no_ever_light", false):
		game.sky.show_ever_light(true)
	BenchShaders.restore(_recoded)
	_recoded = {}
	if c.get("crowns", false) and TreeVolumes.set_crowns_before(false):
		game.chunks.refresh_trees()
	if c.get("unmerged", false):
		game.props.unmerged = false
	if _walker != null:
		_walker.drop()
		_walker = null
	if _flock != null:
		_flock.drop()
		_flock = null
	if _trails != null:
		_trails.drop()
		_trails = null
	if _kites != null:
		_kites.drop()
		_kites = null
	if PixelView.moving_lit:
		PixelView.moving_lit = false
		_relight()
	if c.get("grade_whole", false):
		game.view.force_whole = false
	if c.get("tick_every_frame", false):
		_tick_every_frame(false)
	if c.get("sky_every_frame", false):
		game.sky.every_frame = false
	for k: String in c.get("held", {}):
		game.effects.hold_air(k, -1.0)
	for k: String in c.get("view_held", {}):
		game.view.hold(k, null)
	if c.has("hoar"):
		game.sky.hoar_pin = -1.0
		game.sky.slow_now = true
	if c.has("dew"):
		game.sky.dew_pin = -1.0
		game.sky.slow_now = true
	if c.has("steam"):
		game.effects.hold_steam(-1.0)
	if c.has("crater"):
		game.effects.hold_crater(Vector3.INF)
	if c.has("burning_shots"):
		game.effects.hold_burning(Vector3.INF)
	if c.has("meteor"):
		game.effects.hold_meteor(Vector3.INF)
	if c.has("whirls"):
		game.effects.hold_whirls(Vector3.INF)
	if c.has("fall_bow"):
		game.effects.hold_fall_bow(Vector3.INF)
	if c.has("way_back"):
		game.sky.hold_way_back(Vector3.INF)
	if c.has("fight"):
		game.fight_fx.hold(false)
	if c.has("dust"):
		game.sky.dust_pin = -1.0
		game.sky.slow_now = true
	if c.get("ash", false):
		game.effects.hold_ash(false)
	if c.get("blown", false):
		game.effects.hold_blown(false)
	if c.get("snow_deep", false):
		game.effects.hold_snow(false)
	if c.get("fall_deep", false):
		game.effects.hold_falls(false)
	if c.get("fog_ways", false):
		game.tracks.hold_fog(false)
	if c.get("dive", false):
		game.effects.hold_dive(false)
	if c.get("near", false):
		game.effects.hold_near(false)
	if c.get("wall", false):
		game.effects.hold_wall(false)
	if c.get("land_steam", false):
		game.effects.hold_land_steam(false)
	if c.get("heat", false):
		game.sky.hold_heat(false)
	if c.has("photo_filter"):
		game.view.set_grade("photo_on", false)
	if c.has("look"):
		game.view.set_look(game.settings.value("crt"), game.settings.value("palette"), game.settings.value("retro_pixel"))
	if c.get("peace", false):
		game.land.take_start([])
	if _card != null:
		_card.close(true)
		_card = null
	if c.get("pins", false) or c.get("glow", false):
		game.hud.hold_pins(false)
	if c.get("lock", false):
		game.hud.hold_lock(false)
	if c.has("leave_out"):
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, false)
	if _vsync >= 0:
		DisplayServer.window_set_vsync_mode(_vsync)
		_vsync = -1
	if c.get("still", false):
		game.effects.hold_shadows(false)
	if c.get("follow", false):
		game.effects.follow_always(false)
	if c.get("one_shadow", false):
		game.effects.nearest_alone(false)
	if c.get("tap", false) and game.hud.bag_open():
		game.hud.toggle_bag()
	if c.get("autosave", false):
		game.save.bench_stop()
	if c.get("windows", false):
		_windows_undone()
	if c.get("menu", false):
		game.hud.draw_behind_menu = false
		if game.hud.pause_open():
			game.hud.toggle_menu()
	if not _saved_hands.is_empty() and (not c.has("hold") or c.hold != next.get("hold", "")):
		var hands = game.controls
		hands.hands[0] = _saved_hands[0]
		hands.hands[1] = _saved_hands[1]
		hands.set_active(_saved_hands[2])
		game.hud.refresh_bag()
		_saved_hands = []


static func _weather_index(id: String) -> int:
	for i in Clock.WEATHERS.size():
		if Clock.WEATHERS[i].id == id:
			return i
	return 0


# --- Before and after ------------------------------------------------------------------

## A world is open and played (not left for the main menu during the run).
func _in_world() -> bool:
	return game.player != null and is_instance_valid(game.player) and game.ready_to_play


## Keeps what the run changes and sets the base: the limit lifted, «Авто» held, the real
## time and weather set aside, the clock stopped.
func _remember() -> void:
	var s = game.settings
	var clock = game.clock
	_saved_values = s.values.duplicate(true)
	# Whatever saves the settings meanwhile (a turn of the camera) saves the player's own.
	s.saved_over = _saved_values
	_saved_map = s.shadow_map
	_saved_boost = s.time_boost
	_saved_hour = clock.time_of_day * 24.0
	_saved_weather = -1 if clock.weather_auto else clock.weather
	_saved_clock = {}
	for k: String in CLOCK_STATE:
		_saved_clock[k] = clock.get(k)
	_saved_at = game.player.position
	_place = "here"
	if _quick() and not stay and game.gen.has_method("place"):
		# It comes into its world where its first cases are (BenchLand.come_to): no trip there.
		var there: Vector2 = Vector2(game.gen.place(_here())) + Vector2(0.5, 0.5)
		if there.distance_to(Vector2(_saved_at.x, _saved_at.z) / WorldData.CELL) < STAND_NEAR:
			_place = _here()
	_new_place = true
	game.chunks.steady = true
	_hour = -1.0
	_weather = ""
	_hidden_here = []
	_saved_hands = []
	_fire_lit = false
	_base_values = _saved_values.duplicate(true)
	_base_values.fps_limit = maxi(0, s.FPS_LIMITS.find(0))
	_base_values.vsync = 0
	_base_values.auto_quality = false
	# The settings' tabs are opened with every row, whatever the player's windows show (MainOptions).
	_base_values.all_settings = true
	if _cheats:
		_base_values.real_time = false
		_base_values.real_weather = false
	s.values.merge(_base_values, true)
	if _cheats:
		s.time_boost = 0.0
	# Nothing harms the player meanwhile (sent with the settings by apply, Settings.send_cheats).
	_saved_safe = {}
	for k: String in SAFE:
		_saved_safe[k] = s.get(k)
		s.set(k, SAFE[k])
	s.apply()


## The lights with a real shadow now light what PixelView.lit_by_shadow says (moving_lit changed).
func _relight() -> void:
	var lights: Array = []
	if game.effects != null:
		for f in game.effects.fires:
			lights.append(f.light)
	if game.player != null and "torch" in game.player:
		lights.append(game.player.torch)
	for light in lights:
		if light is OmniLight3D and light.shadow_enabled:
			PixelView.real_shadow(light, true)


## Puts everything back as it was before the run, the player where they stood.
func _restore() -> void:
	if game.chunks != null:
		game.chunks.hold = false
		game.chunks.steady = false
	_undo({})
	var s = game.settings
	s.values.merge(_saved_values, true)
	s.saved_over = {}
	s.shadow_map = _saved_map
	s.time_boost = _saved_boost
	for k: String in _saved_safe:
		s.set(k, _saved_safe[k])
	s.apply()
	s.save()
	# The benchmark's world is left as it is: the game starts again where the run was started.
	if not _cheats or not _in_world() or in_bench_world():
		return
	s.set_hour(_saved_hour)
	s.send_cheats({"weather": _saved_weather, "weather_state": _saved_clock})
	if _place != "here":
		var at := _saved_at
		var cell := Vector2i(floori(at.x / game.CELL), floori(at.z / game.CELL))
		game.character.travel_to_column(cell)
		var from := Time.get_ticks_msec()
		await get_tree().process_frame
		while (game.trip.going() or game.character.arriving != null) and Time.get_ticks_msec() - from < TRIP_MOST_MS \
				and _in_world():
			await get_tree().process_frame
		if _in_world():
			game.character.teleport(at)
			s.send_cheats({"at": at})


# --- Timing ----------------------------------------------------------------------------

## The walk through new land (WORLD-1, -8): the player walks `way` on the screen (up: north, as the camera looks on arriving)
## for `ms`, as with the keys held, the world built as in play, through everything where the server takes cheats
## (Body.noclip, set by _apply), else a step aside where something stops them (_steer: and where land not made yet
## holds them); the frames timed meanwhile, those with a hole on the screen counted (_holes). Then waits for the
## screen to be whole (_whole_most at most): [the frames (_summed), cells walked, ms till whole (-1: not in time)].
func _walk(way: Vector2, ms: int) -> Array:
	var player = game.player
	var from: Vector3 = player.position
	_stuck = [Time.get_ticks_msec(), from, 0, 1.0]
	_way = way
	game.controls.bench_move = way
	var r: Dictionary = await _measure("", false, ms, _steer)
	game.controls.bench_move = Vector2.ZERO
	var cells: float = Vector2(player.position.x - from.x, player.position.z - from.z).length() / game.CELL \
		if _in_world() else 0.0
	var stopped := Time.get_ticks_msec()
	await get_tree().process_frame
	while game.chunks.lagging and Time.get_ticks_msec() - stopped < _whole_most() and _in_world() and not _stop:
		await get_tree().process_frame
	var took := Time.get_ticks_msec() - stopped
	return [r, cells, took if not game.chunks.lagging else -1]


## The longest wait after a walk for the screen to be whole (ms).
func _whole_most() -> int:
	return built_most_ms if _quick() else WHOLE_MOST_MS


## Each frame of the walk: where the player has hardly moved for STUCK_MS (land not made yet; without the walk through
## everything also a trunk, a rock, a slope too steep), a step aside for SIDE_MS, the other side each time, then up the
## screen again.
func _steer() -> void:
	var now := Time.get_ticks_msec()
	var at: Vector3 = game.player.position
	if now < _stuck[2]:
		return
	game.controls.bench_move = _way
	if now - _stuck[0] < STUCK_MS:
		return
	var moved: float = Vector2(at.x - _stuck[1].x, at.z - _stuck[1].z).length() / game.CELL
	if moved < STUCK_CELLS:
		_stuck[3] = -_stuck[3]
		_stuck[2] = now + SIDE_MS
		game.controls.bench_move = Vector2(_stuck[3], 0.3 * -signf(_way.y))
	_stuck[0] = now
	_stuck[1] = at


## DIGS tops round the player, 3 to 6 cells off, none under a crown or a trunk, nearest first.
func _tops_to_dig() -> Array[Vector3i]:
	var w = game.world
	var at: Vector3 = game.player.position / game.CELL
	var out: Array[Vector3i] = []
	for r in range(3, 7):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r or out.size() >= DIGS:
					continue
				var x := floori(at.x) + dx
				var z := floori(at.z) + dz
				var y: int = w.surface_y(x, z) - 1
				var m: int = w.get_cell(x, y, z)
				if y > 0 and m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != Mat.LOG and w.leaf_col(x, z) == 0 \
						and w.log_col(x, z) == 0:
					out.append(Vector3i(x, y, z))
	return out


## Each frame of a windows' case: the next step (WINDOW_STEPS) once SWITCH_MS went by since the last; true when one
## was made (its frames are timed after it, _after).
func _window_step() -> bool:
	var now := Time.get_ticks_msec()
	if now - _window_last < SWITCH_MS:
		return false
	_window_last = now
	var hud = game.hud
	var step := _window_at % WINDOW_STEPS
	_window_at += 1
	match step:
		0, 2:
			hud.toggle_bag()
		1:
			# A thing for nothing (Protocol.CRAFT_FREE) where the switches allow it; else the bag shown anew as it is.
			if _cheats and game.settings.free_items:
				game.net.request(Protocol.CRAFT_FREE, [Crafting.RECIPES[0].id])
			else:
				hud.refresh_bag()
		3:
			hud.open_settings("settings")
		4, 5, 6, 7, 8, 9:
			hud.settings_window.show_section(WINDOW_SECTIONS[step - 4])
		10:
			hud.settings_window.close()
		11:
			hud.open_book()
			# Timed over the running game, as the other windows.
			get_tree().paused = false
		12:
			hud.book_window.go_tab("creatures")
		13:
			hud.book_window.close()
	return true


## Each frame of the camera's case: the next of its steps (the turn buttons pressed and let go, a step to the right,
## back, to the left, back, the camera put back, HUD's buttons) once SWITCH_MS / 2 went by since the last; true when
## one was made (its frames are timed after it, _after).
func _turn_step() -> bool:
	var now := Time.get_ticks_msec()
	if now - _turn_last < SWITCH_MS / 2:
		return false
	_turn_last = now
	var view = game.view
	var step := _turn_at % 9
	_turn_at += 1
	# Right, left, left, right: back where it began after each four taps.
	var dir: int = [1, -1, -1, 1][mini(step / 2, 3)]
	if step == 8:
		view.reset_turn()
	elif step % 2 == 0:
		view.hold_turn(dir)
	else:
		view.release_turn(dir)
	return true


## Each frame of a dig case: the next top dug once MEASURE_MS / DIGS went by since the last (straight on the world,
## the client's and the server's in single player, told as an action's change: ChunkStreamer.on_cell_changed).
func _dig() -> void:
	var now := Time.get_ticks_msec()
	if _to_dig.is_empty() or now - _dug_at < measure_ms / DIGS:
		return
	_dug_at = now
	var cell: Vector3i = _to_dig.pop_front()
	_dug.append([cell, game.world.get_cell(cell.x, cell.y, cell.z)])
	game.world.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	game.actions.cell_changed.emit(cell)


## The tops the dig case dug filled again, as they were (but built: WorldData.set_cell).
func _fill_dug() -> void:
	for d: Array in _dug:
		var cell: Vector3i = d[0]
		game.world.set_cell(cell.x, cell.y, cell.z, d[1])
		game.actions.cell_changed.emit(cell)
	_dug = []
	_to_dig = []


## Times MEASURE_MS of frames (_summed). With `switch` (an item's id) puts it in the left hand and takes it out
## again every SWITCH_MS, with `tap` by a press and, half that later, a lift of the mouse on the figure's right hand
## in the bag's window (InventoryWindow._tap_person: the first tap makes it the hand in use, the next gives it the
## next tool); what each cost is `switches` (_after).
func _measure(switch := "", tap := false, ms := -1, each := Callable()) -> Dictionary:
	var timed := measure_ms if ms < 0 else ms
	_rows = []
	_collect = true
	# A part hidden is not looked for again meanwhile (found while the case settled).
	game.render_toggles.still = true
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	var cut := false
	var switched := from
	var pressed := false
	var marks := []
	while (Time.get_ticks_msec() - from - (_time_away() - gone) < timed or _turns_short()) and not _stop and _in_world():
		# Sent to the background (another window, the app put away; Away opens no menu over a run), the case stands:
		# neither its frames (_on_frame) nor its clock count till the game is back, and it goes on from there.
		if _away():
			cut = true
			await get_tree().process_frame
			continue
		# A step that made something to time after (a window opened) says so.
		if each.is_valid() and each.call() == true:
			marks.append(_rows.size())
		if tap and Time.get_ticks_msec() - switched >= SWITCH_MS / 2:
			switched = Time.get_ticks_msec()
			pressed = not pressed
			_click(game.hud.figure_hand(), pressed)
			marks.append(_rows.size())
		elif switch != "" and not tap and Time.get_ticks_msec() - switched >= SWITCH_MS:
			switched = Time.get_ticks_msec()
			game.controls.put_in_hand("" if game.controls.hands[0] == switch else switch, 0, false)
			marks.append(_rows.size())
		await get_tree().process_frame
		_take_yardstick()
	# The frames of the last switch.
	for i in SWITCH_FRAMES if not marks.is_empty() else 0:
		await get_tree().process_frame
	_collect = false
	game.render_toggles.still = false
	if cut:
		_cut += 1
	var sides := Pace.sides(_rows, _turns)
	var r := _summed(sides[0] if not sides[0].is_empty() else _rows)
	if not sides[1].is_empty():
		r.shown = _summed(sides[1])
		r.change = Pace.change(_rows, _turns, maxf(r.freeze_at, r.shown.freeze_at))
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz > 0.0:
		# The system says the screen's rate now (a browser does not).
		r.quick = 1000.0 / hz
	if not marks.is_empty():
		r.switches = _after(_rows, marks)
		r.switches.what = "taps" if tap else "switches"
	return r


## The yardstick (BenchPace.work) in one of every few frames timed, by turns in each: a turn has few. _on_frame takes it out
## of the game's code.
func _take_yardstick() -> void:
	if not _turns.is_empty() or Engine.get_process_frames() % Pace.EVERY == 0:
		var from := Time.get_ticks_usec()
		Pace.work()
		game.perf.note(Pace.YARDSTICK, from)


## Times case `c` by turns: the part it goes without hidden and shown again (_turn), its frames without it set against those
## with it (`shown` of the result, `change` what the part changes; BenchPace).
func _by_turns(c: Dictionary) -> Dictionary:
	_turned = c
	_turns = [[0, not c.has("values"), -1]]
	_turned_at = Time.get_ticks_msec()
	var r := await _measure("", false, Quick.turns_of(c) * _turn_ms(Quick.TURN_MS), _turn)
	if not _turns.back()[1]:
		# As _undo expects it.
		_hide_part(c, true)
	_turns = []
	return r


## The case `c` that goes by turns as it is set: the picture's settings as they are, for the world to be built for both
## pictures; what it hides hidden, which takes a search of the world.
static func _whole(c: Dictionary) -> Dictionary:
	var out := c.duplicate()
	out.erase("values")
	return out


## The next turn, once the last one has lasted (Quick.TURN_MS): the part hidden or shown the other way. A turn's first
## frames settle its picture and are not told: the renderer's times come some frames late, the things come back a few a frame.
func _turn() -> void:
	var turn: Array = _turns.back()
	var gone := Time.get_ticks_msec() - _turned_at
	if turn[2] < 0:
		if gone >= _turn_ms(Quick.TURN_HEAD_MS) and _rows.size() - turn[0] >= RENDER_LAG \
				and (not game.props.redressing() or gone >= GIVEN_MOST_MS):
			turn[2] = _rows.size()
	elif gone >= _turn_ms(Quick.TURN_MS) and _rows.size() - turn[2] >= Pace.TURN_LEAST:
		_hide_part(_turned, not turn[1])
		_turns.append([_rows.size(), not turn[1], -1])
		_turned_at = Time.get_ticks_msec()


## `ms` of a turn, less where a case is timed for less than the quick check's (a test).
func _turn_ms(ms: int) -> int:
	return ms * measure_ms / Quick.MEASURE_MS


## The case's turns are too few yet to set one side against the other: a slow device goes on past its time.
func _turns_short() -> bool:
	return not _turns.is_empty() and (_turns.size() < 2 or _turns[1][2] < 0 or _rows.size() - _turns[1][2] < Pace.TURN_LEAST)


## Hides what case `c` goes without, or shows it again, in one frame: nodes known already (RenderToggles.let_through), the
## things left out, the real shadows of the lights after the nearest, the picture's settings.
func _hide_part(c: Dictionary, hide: bool) -> void:
	if c.has("hide"):
		game.render_toggles.let_through(not hide)
	if c.has("leave_out"):
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, hide)
	if c.has("one_shadow"):
		game.effects.nearest_alone(hide)
	if c.has("values"):
		var s = game.settings
		s.values.merge(c.values if hide else _base_values, true)
		s.apply()


## What each switch of a case cost: after each (the index of `rows`, the case's frames, when it was made, `at_frames`),
## the slowest of the SWITCH_FRAMES frames from it on (the frame it was made in, those that drew it and built what it
## needed): {count, ms (their average), worst, parts, work (avg ms, as _summed's), marks (in how many of those frames
## each of PerfPanel's marks came), usual (the median frame)}.
static func _after(rows: Array, at_frames: Array) -> Dictionary:
	var parts := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var work := {}
	var marks := {}
	var total := 0.0
	var worst := 0.0
	var n := 0
	for m: int in at_frames:
		var at := -1
		for i in range(m, mini(m + SWITCH_FRAMES, rows.size())):
			if at < 0 or rows[i][0] > rows[at][0]:
				at = i
		if at < 0:
			continue
		var row: Array = rows[at]
		n += 1
		total += row[0]
		worst = maxf(worst, row[0])
		var p: PackedFloat32Array = row[1]
		for k in mini(p.size(), parts.size()):
			parts[k] += p[k]
		var w: Dictionary = row[2]
		for k: String in w:
			work[k] = work.get(k, 0.0) + w[k]
		for k: String in (row[10] if row.size() > 10 else {}):
			marks[k] = marks.get(k, 0) + 1
	if n == 0:
		return {}
	for k in parts.size():
		parts[k] /= n
	for k: String in work:
		work[k] = work[k] / 1000.0 / n
	var sorted := PackedFloat32Array()
	for row: Array in rows:
		sorted.append(row[0])
	sorted.sort()
	return {"count": n, "ms": total / n, "worst": worst, "parts": parts, "work": work, "marks": marks,
		"usual": sorted[sorted.size() / 2]}


## The line of what each switch of case `r` cost (_after).
static func _switch_line(r: Dictionary) -> String:
	var a: Dictionary = r.switches
	var p: Array = a.parts
	var line := ("After each of its %d %s, the slowest of the next %d frames: %.1f ms on average (the slowest %.1f, "
		+ "the usual frame %.1f): game %.1f, engine %.1f, draw %.1f, rest %.1f") % [a.count, a.what, SWITCH_FRAMES,
		a.ms, a.worst, a.usual, p[0], p[1], p[2], p[3] + p[4] + p[5]]
	if not a.work.is_empty():
		line += "; the game's code in it: " + _work_line(a)
	# What those frames sent the engine to do (PerfPanel's marks: a page of the interface's pictures or a glyph sent to
	# the graphics card, many things drawn more), in how many of them: a PC's taps held the frame ~15 ms in «engine»
	# while «draw» waited less, as a frame waiting for the GPU does (2026-12-13).
	var told := []
	for k: String in a.get("marks", {}):
		told.append("%s %d" % [k, a.marks[k]])
	if not told.is_empty():
		told.sort()
		line += "; marks in them: " + ", ".join(told)
	return line


## A press (`down`) or a lift of the left mouse button over the middle of `cell`, as the player's.
static func _click(cell: Control, down: bool) -> void:
	if cell == null or not cell.is_visible_in_tree():
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = cell.get_global_rect().get_center()
	e.global_position = e.position
	Input.parse_input_event(e)


## The frames `rows` of a case (see _rows): {fps, all_fps (of every frame), low (the 1 % worst, as a rate), ms,
## parts (avg ms of each of PerfPanel's six), work (the game's code by part, avg ms), calls, objects, prims (avg a
## frame), draw_cpu, draw_gpu (the drawing timed on the CPU and the GPU, avg ms, 0 where not timed), freezes, freeze_ms, freeze_list ([ms, biggest part, marks] each), freeze_at, frames,
## uneven (the share of frames off the median by more than a quarter), quick (a tenth of the frames were no longer:
## where frames wait for the screen, its own interval, however dear the case), yard (the yardstick's us, BenchPace.yard)}. A frame over
## freeze_at (FREEZE_MS, or FREEZE_TIMES the usual frame where that is longer) is a freeze, counted apart: the
## averages are of the other frames (a freeze of a second would swell the mean of 3 s of frames by ~20 ms,
## 2026-12-02), so at least half of them.
static func _summed(rows: Array) -> Dictionary:
	var sorted := PackedFloat32Array()
	for row: Array in rows:
		sorted.append(row[0])
	sorted.sort()
	var freeze_at := maxf(FREEZE_MS, FREEZE_TIMES * sorted[sorted.size() / 2]) if not sorted.is_empty() else FREEZE_MS
	var smooth := 0
	var total := 0.0
	var smooth_total := 0.0
	var freeze_total := 0.0
	var parts := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var work := {}
	var counts := [0.0, 0.0, 0.0]
	var drawn := [0.0, 0.0, 0]
	var freezes := []
	for at in rows.size():
		var row: Array = rows[at]
		var ms: float = row[0]
		total += ms
		if ms > freeze_at:
			freeze_total += ms
			freezes.append([ms, row[6], row[7], _said(row[7], row[10] if row.size() > 10 else {})])
			continue
		smooth += 1
		smooth_total += ms
		var p: PackedFloat32Array = row[1]
		for i in mini(p.size(), parts.size()):
			parts[i] += p[i]
		var w: Dictionary = row[2]
		for k: String in w:
			work[k] = work.get(k, 0.0) + w[k]
		for i in 3:
			counts[i] += row[3 + i]
		# The renderer's times come some frames late (5 on GL, 2026-12-13): those of the case's first frames are of
		# the frames that settled it, and one as long as a freeze is a freeze's of before.
		if row.size() > 9 and at >= RENDER_LAG and row[8] <= freeze_at:
			drawn[0] += row[8]
			drawn[1] += row[9]
			drawn[2] += 1
	var worst := mini(maxi(1, ceili(sorted.size() * 0.01)), sorted.size())
	var low_ms := 0.0
	for i in worst:
		low_ms += sorted[sorted.size() - 1 - i]
	low_ms /= maxi(worst, 1)
	# Frames off the usual one by more than a quarter (shown for 1, 2 and 3 refreshes in turn: a judder).
	var usual: float = sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0
	var uneven := 0
	for f: float in sorted:
		if f > usual * 1.25 or f < usual * 0.8:
			uneven += 1
	var n := maxi(smooth, 1)
	for i in parts.size():
		parts[i] /= n
	for k: String in work:
		work[k] = work[k] / 1000.0 / n
	var ms := smooth_total / n
	return {"fps": 1000.0 / ms if ms > 0.0 else 0.0, "all_fps": 1000.0 * sorted.size() / total if total > 0.0 else 0.0,
		"low": 1000.0 / low_ms if low_ms > 0.0 else 0.0, "ms": ms, "parts": parts, "work": work,
		"calls": counts[0] / n, "objects": counts[1] / n, "prims": counts[2] / n, "draw_cpu": drawn[0] / maxi(drawn[2], 1),
		"draw_gpu": drawn[1] / maxi(drawn[2], 1), "freezes": freezes.size(),
		"freeze_ms": freeze_total, "freeze_list": freezes, "freeze_at": freeze_at, "frames": sorted.size(),
		"uneven": float(uneven) / maxi(sorted.size(), 1), "quick": sorted[sorted.size() / 10] if not sorted.is_empty() else 0.0,
		"yard": Pace.yard(rows)}


## A frame between the quick check's cases (one set or undone, its picture settling) that held the game for Quick.STOP_MS or
## more, as the player would feel it: the first snow, the night laid out, a menu made. Not one that built the world or the
## shaders while the run waited for them (_building_till: a frame is told in the next one), nor the benchmark's own work.
func _note_stop(ms: float) -> void:
	if _quick() and _stop_case != "" and ms >= Quick.STOP_MS and Engine.get_process_frames() > _building_till and not _away():
		var f: Array = game.perf.last_freeze
		_stops.append([_stop_case, ms, f[1][0][0] if f.size() > 1 and not f[1].is_empty() else "",
			_said(f[2], game.perf.marks_now()) if f.size() > 2 else []])


## A frame from the statistics (PerfPanel.on_frame), told as the next one begins, while a case is timed; between them only a
## stop is noted.
func _on_frame(ms: float, parts: PackedFloat32Array, work: Dictionary) -> void:
	if not _collect:
		_note_stop(ms)
	_stop_case = "" if _own_doing else case_name
	if not _collect or _away():
		return
	_budgets[0] += game.chunks.stream_budget()
	_budgets[1] += 1
	if game.chunks.lagging:
		_holes += 1
	# The drawing's time on the CPU and on the GPU (the frame before's: the GPU's comes later), 0 where not timed.
	var cpu := 0.0
	var gpu := 0.0
	var on_gpu := times_gpu(RenderingServer.get_current_rendering_driver_name(), OS.has_feature("web") or OS.has_feature("mobile"))
	for rid in _drawn:
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		if on_gpu:
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	# A frame over FREEZE_MS PerfPanel has just kept (add_frame, before on_frame): its biggest part and its marks.
	var f: Array = game.perf.last_freeze if ms > FREEZE_MS else []
	# The yardstick is the benchmark's, not the game's: what it took is the frame's rest.
	var own: int = work.get(Pace.YARDSTICK, 0)
	var p := parts.duplicate()
	p[0] -= own / 1000.0
	p[4] += own / 1000.0
	var code := work.duplicate()
	code.erase(Pace.YARDSTICK)
	_rows.append([ms, p, code, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		f[1][0][0] if f.size() > 1 and not f[1].is_empty() else "", f[2] if f.size() > 2 else [], cpu, gpu,
		game.perf.marks_now(), own])


# --- The report ------------------------------------------------------------------------

func _make_report() -> void:
	lines = []
	var s = game.settings
	var secs := (Time.get_ticks_msec() - _started) / 1000
	_add("Run %s (%s), %d min %d s, %d of %d cases timed." % [_started_at, ", ".join(_kinds), secs / 60, secs % 60,
		_results.size(), steps])
	var screen: Vector2i = get_viewport().get_visible_rect().size
	var shadows: int = _saved_values.shadow_quality
	var rate := _screen_rate()
	_add("Screen %d×%d%s, image %d×%d, pixel ×%s, quality %s, shadows %s, shadow map %d; the frame limit lifted for the run." % [
		screen.x, screen.y, " at %d Hz" % roundi(rate) if rate > 0.0 else "", game.view.image_size.x,
		game.view.image_size.y, str(s.PIXEL_SIZES[_saved_values.pixel_scale]), _quality_name(), SHADOW_LEVELS[shadows],
		s.map_side(_saved_map, shadows)], "muted")
	_add(("A frame: game = the game's code, engine = the engine's own work, draw = the drawing sent, rest = the browser, "
		+ "the GPU and waiting for the screen. Δ is against the base timed last before the case (see Base over the run). "
		+ "A frame over %d ms, or over twice the case's usual frame where that is longer (then said with its freezes), is "
		+ "a freeze, counted apart: fps, ms and the parts are of the other frames, 'all' of every frame; after the "
		+ "freezes, what each was mostly (its biggest part) and what came before it. Game (budgeted): the world's making "
		+ "and building, held to their budgets. Draw (CPU, GPU, waiting): the renderer's own time on the CPU and on the "
		+ "GPU (? where the device does not time it), the rest of draw waited for the screen or the GPU.") % FREEZE_MS,
		"muted")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_add("GL: the opaque shaders mark the stencil, so the engine draws every opaque thing once more, depth only, "
			+ "before the picture; no count has those draws (measured 2026-12-12: +32-39 % primitives, about a third more "
			+ "real draws than the calls shown). The case «stencil marks off» times them.", "muted")
	var least := _even_out()
	if least > 0.0:
		_add(("The processor's speed: a fixed piece of work (the yardstick, in the frame's rest) is timed in one of every %d "
			+ "frames, %.2f ms at its quickest; 'processor 62 %%' is a case it took so much longer in, and what the case asked "
			+ "of the processor (game, engine, the drawing's CPU) at one speed is as it would have been at the quickest. A phone "
			+ "changes its processor's speed as it likes: cases timed at speeds far apart are set against each other by that.") % [
			Pace.EVERY, least / 1000.0], "muted")
	for n: String in _notes:
		_add(n, "accent")
	if _quick():
		_add("The quick check: a case settles %.1f s (a weather and the night longer) and is timed for %.1f s, in the other runs %.1f and %.1f." % [
			Quick.SETTLE_MS / 1000.0, Quick.MEASURE_MS / 1000.0, SETTLE_MS / 1000.0, MEASURE_MS / 1000.0], "muted")
		_add(("A part hidden goes by turns, %.1f s without it and %.1f s with it, %d in all, %d at night: it is set against its own "
			+ "frames with it, and ± is how far their difference is off (twice the standard error over the turns). A turn the "
			+ "device was slow in as a whole, or quick, is left out (in brackets).") % [Quick.TURN_MS / 1000.0, Quick.TURN_MS / 1000.0,
			Quick.TURNS, Quick.NIGHT_TURNS], "muted")
	if not _left_out.is_empty():
		_add("Left out to be through in %d s from the tap: %s." % [Quick.MOST_MS / 1000, ", ".join(_left_out)], "accent")
	if _cut > 0:
		_add("The game was sent to the background while %d cases were timed: each went on once it was back, the time "
			% _cut + "away and its frames left out.", "accent")
	if _warm_ms > 0:
		_add("The shaders the cases' settings needed were built before they were timed: %.0f s in all." % (_warm_ms / 1000.0),
			"muted")
	var first := _base()
	if first.is_empty():
		_add("No case was timed.", "muted")
		return
	var agains: Array = _results.filter(func(r: Dictionary) -> bool: return r.group == "base")
	var again: Dictionary = agains.back() if not agains.is_empty() else {}
	var base := first
	_add("Base (%s): %s" % [base.name, _line(base, {})], "ink", "Base (%s): %s" % [base.name, _short(base, {})])
	var capped: bool = rate > 0.0 and base.fps >= rate * 0.92
	if capped:
		_add("The base runs at the screen's rate: what is lighter than it shows only in its parts (draw, rest), "
			+ "and the slower cases count%s." % (" (By the GPU below sets them apart)" if _gpu_timed(base) else ""), "accent")
	if not base.work.is_empty():
		_add("The game's code at the base, ms a frame: " + _work_line(base), "muted")
	var fell := _rate_fell()
	if not fell.is_empty():
		_against_fallen(fell)
		_add(("From «%s» on (case %d of %d) none ran faster than %.0f frames a second, the run having begun at %.0f: the "
			+ "screen went down to %.0f Hz (heat, saving power)%s. A case since is set against %.0f where its base ran "
			+ "faster, and may cost less than it shows.") % [_results[fell.at].name, fell.at + 1, _results.size(),
			1000.0 / fell.ms, fell.from, fell.to, ", or each takes %d of its frames" % roundi(fell.from / fell.to)
			if fmod(fell.from, fell.to) == 0.0 else "", 1000.0 / fell.ms], "accent")
	if not again.is_empty():
		var slower: bool = again.fps < base.fps - 3.0
		var why := "heat?" if again.speed <= 0.0 else "its processor at %d %% of its best speed, at %d %% the first time" % [
			roundi(again.speed * 100.0), roundi(base.speed * 100.0)]
		_add("Base timed last (%s): %.0f fps (%+.0f), %.1f ms (%+.1f), %d calls (%+d)%s" % [again.name, again.fps,
			again.fps - base.fps, again.ms, again.ms - base.ms, roundi(again.calls), roundi(again.calls - base.calls),
			": the device slowed down as it ran (%s), the later cases are slower for it too" % why if slower else ""],
			"accent" if slower else "muted")
	# How much the base itself moves over the run: a case nearer its base than half of it
	# is within the noise. One timed since the screen fell waited for it, whatever it cost.
	var bases := _results.slice(0, fell.get("at", _results.size())).filter(_is_base)
	var noise := 0.0
	if bases.size() >= 2:
		var lo := INF
		var hi := 0.0
		for r: Dictionary in bases:
			lo = minf(lo, r.ms)
			hi = maxf(hi, r.ms)
		noise = hi - lo
		_add("The bases differ by up to %.1f ms among themselves: a case less than %.1f ms from its base is marked ≈, "
			% [noise, noise * 0.5] + "within the noise.", "muted")
	_noise = noise * 0.5
	# The bases are not cases; the world being built draws another world (less of it
	# built): not set against a base.
	var others := _results.filter(_is_case)
	var drops := others.filter(func(r: Dictionary) -> bool: return Pace.longer(r) > DIFFERENT_MS)
	drops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Pace.longer(a) > Pace.longer(b))
	_add("Drops", "strip")
	_add("Where the frames drop most against their base, the most first.", "muted")
	if drops.is_empty():
		_add("Nothing slower than its base.", "muted")
	for r: Dictionary in drops.slice(0, TOP):
		_add("%s · %s" % [r.group, _delta(r, r.ref)], _look(r, r.ref))
	var gains := others.filter(func(r: Dictionary) -> bool: return Pace.longer(r) < -DIFFERENT_MS)
	gains.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Pace.longer(a) < Pace.longer(b))
	_add("Gains", "strip")
	_add("What frees the most frame time against its base, the most first.", "muted")
	if gains.is_empty():
		_add("Nothing faster than its base.", "muted")
	for r: Dictionary in gains.slice(0, TOP):
		_add("%s · %s" % [r.group, _delta(r, r.ref)])
	if capped and _gpu_timed(base):
		_by_gpu(others, bases)
	for g: Array in GROUPS:
		var rows := _results.filter(func(r: Dictionary) -> bool: return r.group == g[0] or g[0] == "base" and _is_base(r))
		if rows.is_empty() or (g[0] == "base" and rows.size() < 2):
			continue
		_add(g[1], "strip")
		_add(g[2].replace("{at}", "in the forest" if base.name.begins_with("forest") else "where the player stood"), "muted")
		for r: Dictionary in rows:
			if r.group == "world":
				_add(r.name + ": " + _line(r, {}), "ink", r.name + ": " + _short(r, {}))
				if not r.work.is_empty():
					_add("The game's code meanwhile, ms a frame: " + _work_line(r), "muted")
			else:
				var ref: Dictionary = base if g[0] == "base" else r.ref
				_add(r.name + ": " + _line(r, ref), _look(r, ref), r.name + ": " + _short(r, ref))
				var grew := _work_change(r, ref)
				if grew != "":
					_add("The game's code against its base, ms a frame: " + grew, "muted")
				if not r.get("switches", {}).is_empty():
					_add(_switch_line(r), "muted")
				if r.has("change"):
					_add("By turns, against its frames with it: %s; %s" % [Quick.change(r), Quick.turns_told(r)], "muted")
	_freeze_summary()
	if _quick():
		# The whole at a glance, under the run's own two lines.
		var short: Array = [["In short", "strip", ""]]
		for l: Array in Quick.summary(_results, least, _stops, rate, _came_ms, _places_built):
			short.append([l[0], l[1], ""])
		short.append(["The base and how to read it", "strip", ""])
		lines = lines.slice(0, 2) + short + lines.slice(2)


## How fast the processor went in every case and in what it is set against (`speed`, 1 the run's best, 0 not timed) and what
## the case asked of it at that best speed (`even`, ms a frame; BenchPace); returns the yardstick at the best, us, 0 for none.
func _even_out() -> float:
	var all: Array = _results + _results.map(func(r: Dictionary) -> Dictionary: return r.ref).filter(
		func(r: Dictionary) -> bool: return not r.is_empty())
	var least: float = Pace.best(all)
	for r: Dictionary in all:
		r.speed = least / r.yard if r.yard > 0.0 else 0.0
		r.even = Pace.even(r, least)
		if r.has("change"):
			r.asks = r.change.work.map(func(yards: float) -> float: return yards * least / 1000.0)
	return least


## Whether the engine times the drawing on the GPU with the rendering driver `driver`: not with the GL of a browser or a
## phone (`gles`), which leaves the times as the memory was, 0 in one build and 6148914675712 ms in the next (4.5.1,
## GLES3's Utilities::capture_timestamps_begin).
static func times_gpu(driver: String, gles: bool) -> bool:
	return driver in ["vulkan", "d3d12", "metal"] or driver == "opengl3" and not gles


## Whether the GPU timed case `r`'s drawing (desktop GL: Viewport's measured render time; phones and browsers do not).
static func _gpu_timed(r: Dictionary) -> bool:
	return r.get("draw_gpu", 0.0) > 0.0


## Where every frame waits for the screen (the PC at its vsync: the user's report of 2026-12-13 had all its forest cases
## at 60 Hz), the frame's ms set nothing apart: the cases `others` by the GPU's ms against their bases', the most changed
## first, those nearer than half the bases' (`bases`) own spread marked ≈.
func _by_gpu(others: Array, bases: Array) -> void:
	var lo := INF
	var hi := 0.0
	for r: Dictionary in bases:
		if _gpu_timed(r):
			lo = minf(lo, r.draw_gpu)
			hi = maxf(hi, r.draw_gpu)
	var noise := (hi - lo) * 0.5 if hi >= lo else 0.0
	var timed := others.filter(func(r: Dictionary) -> bool:
		return _gpu_timed(r) and _gpu_timed(r.ref) and absf(r.draw_gpu - r.ref.draw_gpu) > DIFFERENT_MS)
	timed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf(a.draw_gpu - a.ref.draw_gpu) > absf(b.draw_gpu - b.ref.draw_gpu))
	_add("By the GPU", "strip")
	_add("The frames wait for the screen, so the GPU's own time sets the cases apart: each against its base's, the most "
		+ "changed first; nearer than %.1f ms (half the bases' own spread) is marked ≈." % noise, "muted")
	if timed.is_empty():
		_add("No case's GPU time differs from its base's.", "muted")
	for r: Dictionary in timed.slice(0, TOP):
		var d: float = r.draw_gpu - r.ref.draw_gpu
		_add("%s · %s: GPU %.1f ms (%+.1f)%s" % [r.group, r.name, r.draw_gpu, d, " ≈" if absf(d) < noise else ""],
			"danger" if d >= BIG_GPU_MS else "ink")


## What the freezes of the whole run were: how many, how long, their biggest parts and
## what came before them, the most frequent first.
func _freeze_summary() -> void:
	var count := 0
	var total := 0.0
	var parts := {}
	var marks := {}
	for r: Dictionary in _results:
		for f: Array in r.freeze_list:
			count += 1
			total += f[0]
			parts[f[1]] = parts.get(f[1], 0) + 1
			for m: String in f[2] if not f[2].is_empty() else ["nothing"]:
				marks[m] = marks.get(m, 0) + 1
	_add("Freezes", "strip")
	if count == 0:
		_add("No freeze while timed.", "muted")
		return
	_add("%d freezes while timed, %.1f s in all." % [count, total / 1000.0])
	_add("Mostly: " + _counted(parts), "muted")
	_add("After: " + _counted(marks), "muted")


## "drawing 12, browser 3": the names of `counts` by their counts, the most first.
static func _counted(counts: Dictionary) -> String:
	var names := counts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b])
	return ", ".join(names.map(func(k: String) -> String: return "%s %d" % [k if k != "" else "?", counts[k]]))


## The game's code of case `r` by part, the costliest first.
static func _work_line(r: Dictionary) -> String:
	var work: Dictionary = r.work
	var names := work.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return work[a] > work[b])
	return ", ".join(names.slice(0, 6).map(func(k: String) -> String: return "%s %.1f" % [k, work[k]]))


## The parts of the game's code of case `r` that grew against `base` by WORK_GREW or more, the
## most first ("sky +0.4, sun rays +0.3"), when its code took WORK_MORE_MS longer in all; "" else.
static func _work_change(r: Dictionary, base: Dictionary) -> String:
	if base.is_empty() or r.work.is_empty() or r.parts[0] - base.parts[0] < WORK_MORE_MS:
		return ""
	var grew := {}
	for k: String in r.work:
		var d: float = r.work[k] - base.work.get(k, 0.0)
		if d >= WORK_GREW:
			grew[k] = d
	var names := grew.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return grew[a] > grew[b])
	return ", ".join(names.slice(0, 6).map(func(k: String) -> String: return "%s %+.1f" % [k, grew[k]]))


## A case set against a base: not a base itself, nor the world being built (another world).
static func _is_case(r: Dictionary) -> bool:
	return not _is_base(r) and r.group != "world" and not r.ref.is_empty()


## One of the bases: the first, or timed again (BenchPlans._with_agains).
static func _is_base(r: Dictionary) -> bool:
	return r.base or r.group == "base"


## The base case: the first timed.
func _base() -> Dictionary:
	for r: Dictionary in _results:
		if r.base:
			return r
	return {}


## The most frames a second the run could show, 0 where unknown: the pause menu's frames where it was timed (it draws
## next to nothing, so it runs at whatever caps the frames: the screen, the browser, a phone saving power), taken as
## the usual rate they came near (none: nothing caps them, vsync is off), else what the system says. A browser says
## nothing: the phone browser of 2026-12-13 ran its menu at 90 a second where 60 had been taken for it.
func _screen_rate() -> float:
	var most := 0.0
	for r: Dictionary in _results:
		if r.group == "menu":
			most = maxf(most, r.fps)
	if most <= 0.0:
		return maxf(DisplayServer.screen_get_refresh_rate(), 0.0)
	return _usual_rate(most)


## The usual screen's rate `fps` came near, 0 for none.
static func _usual_rate(fps: float) -> float:
	for usual: float in USUAL_RATES:
		if absf(fps - usual) <= usual * NEAR_RATE:
			return usual
	return 0.0


## The screen gone down to fewer frames a second as the run went, to its end: {at: the first case it slowed (its place in
## _results), from, to: the rates, ms: the least frame of a case since}; {} where its rate held or nothing says it. A
## phone does it to keep cool or to save its battery: its browser went from 90 to 60 at case 85 of 165 (2026-12-24), and
## the water, the river and the campfire timed after it stood among the biggest drops, waiting for the screen. No case
## since had frames as quick as the first rate's (`quick`: a dear case still has some), and the lightest of them ran at
## another usual rate.
func _rate_fell() -> Dictionary:
	var from := _screen_rate()
	if from <= 0.0:
		return {}
	var at := 0
	for i in _results.size():
		var quick: float = _results[i].quick
		if quick > 0.0 and quick < 1000.0 / from * FELL_BY:
			at = i + 1
	var times := _results.slice(at).map(func(r: Dictionary) -> float: return r.ms).filter(func(ms: float) -> bool: return ms > 0.0)
	if times.size() < FELL_LEAST:
		return {}
	times.sort()
	var to := _usual_rate(1000.0 / times[0])
	if to <= 0.0 or from < to * FELL_BY or times[FELL_LEAST - 1] > times[0] * (1.0 + NEAR_RATE):
		return {}
	return {"at": at, "from": from, "to": to, "ms": times[0]}


## Sets the cases since the screen fell (`fell`: _rate_fell) against no more frames than it then showed.
func _against_fallen(fell: Dictionary) -> void:
	for r: Dictionary in _results.slice(fell.at):
		if not r.ref.is_empty() and r.ref.ms < fell.ms:
			r.ref = r.ref.merged({"ms": fell.ms, "fps": 1000.0 / fell.ms}, true)


## One case's numbers; with `base`, the change from it.
static func _line(r: Dictionary, base: Dictionary) -> String:
	var p: Array = r.parts
	var delta := "" if base.is_empty() else " (%+.0f)" % (r.fps - base.fps)
	var out := "%.0f fps%s%s · 1%% low %.0f · %.1f ms: game %.1f%s, engine %.1f, draw %.1f%s, rest %.1f · %d calls, %d objects, %dk prims" % [
		r.fps, delta, " (all %.0f)" % r.all_fps if r.freezes > 0 else "", r.low, r.ms, p[0], _budgeted(r), p[1], p[2],
		_drawn_line(r), p[3] + p[4] + p[5], roundi(r.calls), roundi(r.objects), roundi(r.prims / 1000.0)]
	return out + (" · processor %d %%" % roundi(r.speed * 100.0) if r.get("speed", 0.0) > 0.0 else "") + _marks(r)


## What of case `r`'s game code is the world's making and building, held to their budgets (CPU-7A: a fast device
## spends its budget too, so this part says nothing of slow code), as " (budgeted 4.3)"; "" when none.
static func _budgeted(r: Dictionary) -> String:
	var b := 0.0
	for k: String in BUDGETED:
		b += r.work.get(k, 0.0)
	return " (budgeted %.1f)" % b if b >= 0.05 else ""


## What of case `r`'s drawing the renderer worked on the CPU and on the GPU, and the rest of it waited (the screen's
## rate, the GPU), as " (CPU 4.1, GPU 9.0, waiting 12.2)"; the GPU's "?" where it is not timed (a browser), all ""
## where nothing is (an old report's rows).
static func _drawn_line(r: Dictionary) -> String:
	var cpu: float = r.get("draw_cpu", 0.0)
	var gpu: float = r.get("draw_gpu", 0.0)
	if cpu <= 0.0:
		return ""
	return " (CPU %.1f, GPU %s, waiting %.1f)" % [cpu, "%.1f" % gpu if gpu > 0.0 else "?", maxf(r.parts[2] - cpu, 0.0)]


## The short line the tab shows: the frames, the change, the frame's time and its drawing.
static func _short(r: Dictionary, base: Dictionary) -> String:
	var delta := "" if base.is_empty() else " (%+.0f)" % (r.fps - base.fps)
	return "%.0f fps%s · %.1f ms · draw %.1f · %d calls%s" % [r.fps, delta, r.ms, r.parts[2], roundi(r.calls),
		" · %d freezes" % r.freezes if r.freezes > 0 else ""]


## A case of the lists of drops and gains: its name, frames and the change (one within the noise marked ≈: the turns' own
## where it went by them), and what the processor's speed made of it where that was another than its base's.
func _delta(r: Dictionary, base: Dictionary) -> String:
	if r.has("change"):
		return "%s: %.0f fps (%+.0f), %.1f ms, by turns %s%s" % [r.name, r.fps, r.fps - base.fps, r.ms, Quick.change(r), _marks(r)]
	var near := " ≈" if absf(r.ms - base.ms) < _noise else ""
	var uneven := ""
	if r.get("speed", 0.0) > 0.0 and base.get("speed", 0.0) > 0.0 and absf(r.speed - base.speed) >= UNEVEN:
		uneven = " · the processor at %d %% against %d %%, its part %+.1f ms at one speed" % [roundi(r.speed * 100.0),
			roundi(base.speed * 100.0), r.even - base.even]
	return "%s: %.0f fps (%+.0f), %.1f ms (%+.1f)%s%s%s" % [r.name, r.fps, r.fps - base.fps, r.ms, r.ms - base.ms, near,
		uneven, _marks(r)]


## The freezes timed, if any: how many, how long in all, and the longest few, each with
## its biggest part and what came before it, with what each mark says ("1210 drawing after shaders 3 in 1180 ms").
static func _marks(r: Dictionary) -> String:
	if r.freezes == 0:
		return ""
	var list: Array = r.freeze_list.duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var each := []
	for f: Array in list.slice(0, 3):
		var told: Array = f[3] if f.size() > 3 else f[2]
		each.append("%d %s%s" % [roundi(f[0]), f[1] if f[1] != "" else "?", " after " + ", ".join(told) if not told.is_empty() else ""])
	var over: float = r.get("freeze_at", FREEZE_MS)
	return " · %d freezes%s, %d ms: %s" % [r.freezes, " over %d ms" % roundi(over) if over > FREEZE_MS else "",
		roundi(r.freeze_ms), "; ".join(each)]


## The marks `names` of a freeze, each with what it says in `said` (its frame's PerfPanel.marks_now) cut to SAID_MOST
## characters: «rest: input 85.3 of 88.1 ms» tells how much of the freeze the input took (a PC's tap in the bag,
## 2026-12-17). Not the tap's: the control under it, which the case names already.
static func _said(names: Array, said: Dictionary) -> Array:
	var out := []
	for m: String in names:
		var what: String = said.get(m, "") if m != TAP_MARK else ""
		out.append(m + (" " + what.left(SAID_MOST) if what != "" else ""))
	return out


static func _look(r: Dictionary, base: Dictionary) -> String:
	return "danger" if not base.is_empty() and r.fps - base.fps <= -BIG_DROP else "ink"


func _quality_name() -> String:
	if _saved_values.get("auto_quality", false):
		return "auto"
	var presets: Array = game.settings.QUALITIES
	for i in presets.size():
		var q: Dictionary = presets[i]
		if q.keys().all(func(k: String) -> bool: return _saved_values.get(k) == q[k]):
			return PRESETS[i]
	return "custom"


func _add(t: String, look := "ink", shown := "") -> void:
	lines.append([t, look, shown])


# --- The line over the screen ----------------------------------------------------------

## The line over the screen: the case, or how many chunks are left to build (`building`).
func _show_line(building := -1, shaders := -1) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 4
		add_child(_layer)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UiStyle.panel())
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_line_input)
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.position.y = 8
		_layer.add_child(panel)
		_label = UiStyle.label()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(_label)
	_layer.visible = true
	_label.text = Lang.f("[benchmark_progress]", [step, steps]) + ("\n" + case_name if case_name != "" else "")
	if building >= 0:
		_label.text += "\n" + Lang.f("[benchmark_building]", [building])
	if shaders >= 0:
		_label.text += "\n" + Lang.f("[benchmark_shaders]", [shaders])
	if _stop:
		_label.text = Lang.t("[benchmark_stopping]")


func _hide_line() -> void:
	if _layer != null:
		_layer.visible = false


func _on_line_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		stop()
		_show_line()


## The server inside the game stepped every frame and its animals put where each snapshot says (`on`), as before
## optimization row 22, or 20 times a second with the animals gliding between (Runner.LOCAL_TICK).
func _tick_every_frame(on: bool) -> void:
	var host = game.get("host")
	if host == null or host.runner == null:
		return
	host.runner.tick = 0.0 if on else host.runner.LOCAL_TICK
	game.wildlife.smooth = not on
