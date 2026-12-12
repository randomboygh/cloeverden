extends Node
## The benchmark («Настройки» → «Другое» → «Бенчмарк», the user's ask 2026-12-01): the
## game runs itself through what changes the frame rate and times each case on the device,
## then writes a report of where the frames drop, for whoever looks for what to make
## lighter. The cases (see _plan), each one change from the base (the player's own
## graphics settings, a forest, noon, clear weather, the camera as it is): the time of day,
## each weather, each graphics setting and preset, the size of the sun's shadow map, the
## pixel, parts of the picture hidden (the trees, their shadows, the grass... RenderToggles),
## the interface hidden, the camera turned, a torch in hand in the forest at night, away from
## fires (_torch_cases); then a meadow and a lake's shore at four times
## of day, the sea by day, a campfire with a lantern and a torch set down by it by day and by
## night, another in a field of ears by day, in the evening and at night, the water's
## effects by day, and at the lake at night what the water at night may cost switched off one
## at a time (_water_night_cases). Each step of «Качество теней» is timed in the forest by day and at night with the
## torch in hand, by the campfire at night and in the ears at night (the group «shadows»);
## by the campfire at night also with the kept real shadows not drawn again (their share, ShadowRefresh; at «высокое»
## when the player's own step keeps none) and with the thing in hand switched every SWITCH_MS (a torch and an empty
## hand, and taps on the figure's hand in the bag's window: the stops a switch makes, «engine» on a PC, 2026-12-11;
## what each cost, _after); «Бенчмарк теней» (run(SHADOWS), the user's ask 2026-12-11) times those alone, in a couple of
## minutes, «Бенчмарк воды ночью» (run(WATER_NIGHT)) the water's cases alone. One case times no frames: what the sound and the vibration ask of the device once (a sound's load,
## its first play, a buzz; BenchSound), the line «Sound and vibration» of the report.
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
## budget this device's frame allows and at the phones', ChunkStreamer.slack), the shaders its settings need built
## (_warm: a phone's cases after a setting tried had built them in their own frames), the figure's sheet with what
## is in hand built (_dressed) and the picture settled
## (SETTLE_MS; a weather is settled at once,
## Cheats «weather_now»), for MEASURE_MS of frames timed on the clock (PerfPanel.on_frame:
## the frame and its parts, the game's code, the engine, the drawing and the rest) with the
## renderer's counts. The frame-rate limit is lifted, «Авто» quality held and the real
## time and weather set aside for the run; the clock stops, the camera does not drift (_process).
## Everything goes back as it was at the end: the settings, the clock, the weather with what
## it left on the ground (Cheats «weather_state»), the player to where they stood. A tap on
## the line over the screen stops it. Tests run it where the player stands (`stay`), without
## the trip to its world; there without the right to cheat (a server without «Читы»), the
## cases of the clock and the weather are left out.
##
## The report (`lines`) is internal text, in English (decision 186): a tab of «Аналитика»
## after the run (DiagReport.tabs, opened at its end) shows a short line a case and copies
## the whole, «Скопировать всё» with the device's lines; it is written to the journal too.

## Told when a case starts and when the run ends («Другое» and «Аналитика» follow it).
signal changed

const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Clock := preload("res://src/shared/game/clock.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const BenchSound := preload("res://src/client/ui/bench_sound.gd")

## How long a case settles before it is timed (a new hour: the sun's rays laid out again),
## and how long it is timed (ms of the clock).
const SETTLE_MS := 1500
const HOUR_SETTLE_MS := 3000
const MEASURE_MS := 3000
## The case of what the sound and the vibration ask once (BenchSound).
const SOUND_CASE := "loads, first plays, buzzes"
## The longest wait for the chunks within reach to be built: at a new place, before any
## other case (a smaller pixel reaches farther), and for the trip there.
const PLACE_BUILT_MOST_MS := 60000
const CASE_BUILT_MOST_MS := 20000
const TRIP_MOST_MS := 40000
## Fewer chunks than this left to build on arriving: the building is not timed.
const STREAM_LEAST := 4
## The times of day tried: name, hour. The base is noon.
const DAY_HOURS := [["morning", 7.0], ["day", 12.0], ["evening", 19.0], ["night", 0.0]]
const BASE_HOUR := 12.0
## The weathers tried (Clock.WEATHERS ids); clear is the base.
const WEATHERS := ["cloudy", "fog", "dense_fog", "rain", "downpour", "storm", "hail", "snow", "blizzard"]
const BASE_WEATHER := "clear"
## The graphics switches turned the other way one at a time: the setting, its name.
const SWITCHES := [["sun_rays", "sun rays"], ["effects", "weather and fire effects"], ["nature_fx", "life in the air"], ["body_fx", "breath and dust"],
	["heat_fx", "heat shimmer"], ["drops_fx", "drops on the screen"], ["fog", "ground fog"], ["light_trees", "light trees"],
	["edge_mist", "haze at the edge"]]
## The steps of «Качество теней» (Settings `shadow_quality`) by name, each tried where the shadows show: in the
## forest by day and at night with a torch in hand, by the campfire at night, in the ears at night (_shadow_cases).
const SHADOW_LEVELS := ["off", "low", "medium", "high", "very high"]
## The light a case of a torch in hand holds (`hold`, _torch_cases), put in the bag for nothing when it has none,
## and how long that waits for it to reach the bag's copy.
const HELD_LIGHT := "tools:torch"
## In the case of the thing in hand switched (`switch`, _fire_cases): ms between two switches.
const SWITCH_MS := 500
## After each switch (or tap), the slowest of this many frames from it on is what it cost (_after).
const SWITCH_FRAMES := 4
## The first step of «Качество теней» with a light's real shadow kept between its redraws (medium), and the step
## the kept shadows' case is timed at when the player's own has none (high: ShadowRefresh).
const KEPT_FROM := 2
const KEPT_AT := 3
## The longest wait for the shaders a case's settings need, built before it is timed (_warm).
const WARM_MOST_MS := 120000
## The longest wait for the figure's sheet with what a case put in hand, built before it is timed (_dressed).
const DRESS_MOST_MS := 20000
const GIVEN_MOST_MS := 3000
## The quality presets (Settings.QUALITIES, from the lightest).
const PRESETS := ["low", "medium", "high"]
## The parts of the picture hidden one at a time (RenderToggles' names, DrawCensus.groups_of).
const HIDDEN := ["chunks: ground", "chunks: water", "chunks: grass", "chunks: crowns", "chunks: crown shadows",
	"chunks: bushes", "chunks: trees", "chunks: tree shadows", "animals", "effects", "player"]
## What the water at night may cost, hidden one at a time at the lake at night (_water_night_cases): the part
## (RenderToggles), the case's name.
const WATER_NIGHT_HIDDEN := [["chunks: water", "water hidden"], ["effects: sun path on water", "moon's path on water hidden"],
	["effects: glows", "mushroom lights hidden"], ["effects: lit", "light cells' lights hidden"],
	["light: fires and torches", "all small lights hidden"], ["light: sun and moon", "moonlight hidden"],
	["effects: wisps", "wisps hidden"], ["effects: reflections in water", "reflections hidden"],
	["effects: lights glittering on water", "glints hidden"], ["effects: waves on water", "waves hidden"],
	["effects: steam over water", "steam hidden"], ["effects: rings and splashes", "rings hidden"],
	["environment: fog", "sky fog hidden"], ["environment: glow", "glow hidden"]]
## The runs of one situation alone (run): the steps of «Качество теней», the water at night.
const SHADOWS := "shadows"
const WATER_NIGHT := "water_night"
## The camera turned by these steps (CameraRig.TURN_STEP, 45°).
const TURNS := [2, 4, 6]
## A frame longer than this is a freeze (PerfPanel.FREEZE_MS), or than FREEZE_TIMES the case's usual (median) frame
## where that is longer: on a phone whose every frame took over 50 ms (a Huawei, 2026-12-11) every frame was a
## freeze, set apart, and most cases came out at 0 fps.
const FREEZE_MS := 50.0
const FREEZE_TIMES := 2.0
## A case this much slower than the base (ms a frame) is a drop, this much faster a gain.
const DIFFERENT_MS := 0.3
## A drop of this many frames a second is shown red.
const BIG_DROP := 10.0
## A case whose game's code takes this much longer than its base's (ms a frame) gets a line of
## the parts that grew (_work_change), those by at least WORK_GREW, the most first.
const WORK_MORE_MS := 0.2
const WORK_GREW := 0.05
## Lines of the lists of the biggest drops and gains.
const TOP := 12
## The groups of the report, in its order: key, strip, the line under it ({at}: where the
## base was timed).
const GROUPS := [["base", "Base over the run", "The base timed again before each group, {at}, by day: the cases are set against the last one before them, so what changes as the run goes on (the device heating up, the world still changing round a place just reached) is not taken for a case's. Δ here is against the first."],
	["places", "Places", "Each at four times of day: the other hours set against the day there, the meadow's and the water's day against the forest's; a torch in hand in the forest at night, away from fires, against the night there."],
	["weather", "Weather", "One weather each, {at}, by day."],
	["graphics", "Graphics", "One change from the player's settings each, {at}, by day."],
	["hidden", "Hidden parts", "One part of the picture hidden each, {at}, by day."],
	["camera", "Camera", "Turned from where it was, {at}, by day."],
	["world", "World building", "The other cases are timed with the world round the player built and held as it is; these while it is built, as in play, {at}, by day: on arriving, then the chunks beyond the nearest let go of and built again (their meshes; the land is made already) at the budget the frame allows here and at the phones' (the far chunks' budget a frame, ms on average)."],
	["shadows", "Shadows", "One step of Shadow quality each, set against the player's own step there: {at} by day (the sun's), with a torch in hand there at night (the torch's), by the campfire with a lantern and a torch set down at night (the lights'), by the campfire in the ears at night (the plants' from the fire); by the campfire at night also with the kept shadows not drawn again (at high, set against high there, when the player's own step keeps none) and with the thing in hand switched every half a second, set against the night there, with what each switch cost."],
	["water", "Water effects", "At the lake, by day."],
	["water_night", "Water at night", "At the lake at night, one part off each, set against the night there."]]
## The playtest switches the run turns on, as the settings' fields name them (Settings.CHEAT_SWITCHES):
## nothing harms the player meanwhile; put back after.
const SAFE := {"no_hunger": true, "no_thirst": true, "no_fatigue": true, "no_cold": true, "no_fall_damage": true,
	"invulnerable": true, "animal_attacks": false}
## What the clock keeps of the weather and what it left (Clock.STATE_MOST), put back after.
const CLOCK_STATE := ["rain", "snowing", "hail", "sand", "fog", "clouds", "snow", "wet", "puddles", "soak", "shrooms",
	"leaf_fall"]
## ...and of those, what lies on the ground: put back after each weather.
const GROUND_STATE := ["snow", "wet", "puddles", "soak", "shrooms", "leaf_fall"]

var game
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
## The run times only one situation's cases (run): "" every case, SHADOWS the steps of «Качество теней» («Бенчмарк
## теней»), WATER_NIGHT the water at night («Бенчмарк воды ночью»); kept over the restarts of the scene.
static var _only := ""
## For tests: the cases run where the player stands, no trip; only the cases named
## (`only`, all when empty); shorter waits.
var stay := false
var only: Array = []
var measure_ms := MEASURE_MS
var settle_ms := SETTLE_MS
var built_most_ms := CASE_BUILT_MOST_MS
var place_built_most_ms := PLACE_BUILT_MOST_MS

var _stop := false
var _plan_list: Array = []
var _results: Array = []
var _notes: Array = []
## The line of the sound's case (BenchSound), "" when it was not run.
var _sound_line := ""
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
var _turned := 0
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
## The base timed first, and the last one timed (see _again).
var _first := {}
var _anchor := {}
var _cheats := false
## The frames being collected (see _on_frame), each [ms, its six parts, the game's code by part (µs), calls,
## objects, prims, its biggest part and what came before it (PerfPanel's, for a frame over FREEZE_MS)].
var _collect := false
var _rows: Array = []
## The far chunks' budget over the frames timed: [sum of microseconds, frames].
var _budgets := [0, 0]
## How long the run waited for shaders before its cases (_warm), ms.
var _warm_ms := 0
var _layer: CanvasLayer
var _label: Label
## Half the spread of the bases' ms over the run (see _make_report): a smaller Δ is noise.
var _noise := 0.0


func _init(g) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# The game is not left alone while it runs: the camera would drift round (CameraRig.drift_rate)
	# and its culling boxes hold the views all round, more drawn as the run goes on.
	if running and game.view != null:
		game.view.wake()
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


## The world played is the benchmark's (BenchLand).
func in_bench_world() -> bool:
	return game.world_seed == WorldStore.BENCH_SEED


## The benchmark may start now: not on a server (it would leave it for its world), not
## while a world loads or a run is under way.
func can_start() -> bool:
	return not running and not _queued and game.link.join_url == "" and (_in_world() or not game.world_started)


## Starts a run from the menu: every case (`only` ""), or one situation's alone (SHADOWS, WATER_NIGHT).
func run(only_these := "") -> void:
	if running or _queued:
		return
	_only = only_these
	start()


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
	_stop = false
	_results = []
	_notes = []
	_warm_ms = 0
	_sound_line = ""
	_first = {}
	_anchor = {}
	_started = Time.get_ticks_msec()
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
	await _run()
	game.perf.on_frame = Callable()
	_collect = false
	await _restore()
	_make_report()
	Journal.info("perf", "benchmark\n" + text())
	running = false
	_hide_line()
	changed.emit()
	if not stay and in_bench_world():
		# Back where it was started; the report opens there (_process).
		_show_report = true
		game.restart(_back_in)
		return
	# The report on its tab of «Аналитика», over the world as it was.
	if _in_world():
		_open_report()


## Saves the world being played and starts the game again in the benchmark's world, made
## anew; the run starts once it is in play (_process).
func _to_bench_world() -> void:
	if not can_start():
		return
	_back_in = _in_world()
	_queued = true
	_show_report = false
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
func _plan() -> Array:
	if _only == SHADOWS:
		return _filtered(_shadow_plan())
	if _only == WATER_NIGHT:
		return _filtered(_water_plan())
	var s = game.settings
	var here := "here" if stay else "forest"
	# The building first, as it goes on arriving; then the base, with the world built.
	var out := [{"group": "world", "name": "chunks being built", "place": here, "stream": true},
		{"group": "places", "name": "%s, day" % here, "place": here, "base": true}]
	# The far ring built again (its meshes), at the budget this device's frame allows and at
	# the phones' (ChunkStreamer.slack, the user's PC report 2026-12-11).
	# What the sound and the vibration ask of the device once (BenchSound): no frames timed.
	out.append({"group": "sound", "name": SOUND_CASE, "place": here, "sound": true})
	out.append({"group": "world", "name": "far chunks built again", "place": here, "rebuild": true})
	out.append({"group": "world", "name": "far chunks built again at the phones' budget", "place": here,
		"rebuild": true, "phone": true})
	if _cheats:
		for h: Array in DAY_HOURS:
			if h[1] == BASE_HOUR:
				continue
			# A torch in hand there at night (_torch_cases), set against the night.
			var torch: bool = h[0] == "night" and not stay
			out.append({"group": "places", "name": "%s, %s" % [here, h[0]], "place": here, "hour": h[1], "anchor": torch})
			if torch:
				out.append_array(_torch_cases(here))
		out.append(_again(here, "the weather"))
		for w: String in WEATHERS:
			out.append({"group": "weather", "name": w.replace("_", " "), "place": here, "weather": w})
	var v: Dictionary = s.values
	out.append(_again(here, "the graphics"))
	for i in s.SHADOW_MAPS.size():
		# On «очень высокое» the smaller maps are drawn at its least (Settings.map_side): not tried.
		if s.map_side(i, v.shadow_quality) != s.map_side(s.shadow_map, v.shadow_quality):
			out.append({"group": "graphics", "name": "shadow map %d" % s.SHADOW_MAPS[i], "place": here, "map": i})
	for sw: Array in SWITCHES:
		if v.has(sw[0]):
			out.append({"group": "graphics", "name": "%s %s" % [sw[1], "off" if v[sw[0]] else "on"], "place": here,
				"values": {sw[0]: not v[sw[0]]}})
	out.append(_again(here, "the shadows"))
	out.append_array(_shadow_cases(here, "%s, day" % here, BASE_HOUR))
	out.append(_again(here, "the hidden parts"))
	for part: String in HIDDEN:
		out.append({"group": "hidden", "name": part.trim_prefix("chunks: "), "place": here, "hide": part})
	out.append({"group": "hidden", "name": "interface", "place": here, "hud": false})
	out.append(_again(here, "the camera"))
	for t: int in TURNS:
		out.append({"group": "camera", "name": "%d°" % (t * 45), "place": here, "turn": t})
	out.append({"group": "end", "name": "%s, day, again after its cases" % here, "place": here, "anchor": true})
	# A smaller pixel shows more of the world, built for it and kept: last, the largest pixel first.
	for i in s.QUALITIES.size():
		out.append({"group": "graphics", "name": "preset %s" % PRESETS[i], "place": here, "values": s.QUALITIES[i]})
	for i in range(s.PIXEL_SIZES.size() - 1, -1, -1):
		if i != v.pixel_scale:
			out.append({"group": "graphics", "name": "pixel ×%s" % str(s.PIXEL_SIZES[i]), "place": here,
				"values": {"pixel_scale": i}})
	if not stay:
		for p: String in ["meadow", "water"]:
			# The day there first, set against the forest's base: the base of what follows there.
			out.append({"group": "places", "name": "%s, day" % p, "place": p, "ref": "first", "anchor": true})
			for h: Array in DAY_HOURS:
				# The water's night after its effects by day, as the base of the water at night's cases.
				if h[1] != BASE_HOUR and not (p == "water" and h[0] == "night"):
					out.append({"group": "places", "name": "%s, %s" % [p, h[0]], "place": p, "hour": h[1]})
		for i in 3:
			if i != v.water_fx:
				out.append({"group": "water", "name": "water effects %s" % ["off", "rings and glints",
					"with reflections"][i], "place": "water", "values": {"water_fx": i}})
		if _cheats:
			out.append_array(_water_night_cases(v))
		out.append({"group": "places", "name": "sea, day", "place": "sea", "ref": "first"})
		# By the campfire (a lantern and a torch set down by it): the day set against the forest's, the night
		# against that day, then each other step of «Качество теней» at night, set against the night there.
		out.append({"group": "places", "name": "fire, day", "place": "fire", "ref": "first", "anchor": true})
		out.append({"group": "places", "name": "fire, night", "place": "fire", "hour": 0.0, "anchor": true})
		out.append_array(_shadow_cases("fire", "fire, night", 0.0))
		out.append_array(_fire_cases("fire", game.settings.value("shadow_quality")))
		# A campfire in a field of ears, in thick grass (the user's ask 2026-12-10): by day set
		# against the forest's, in the evening and at night against that day; then each other step of
		# «Качество теней» at night (the tall grass and the ears cast from the fire from «высокое»).
		out.append({"group": "places", "name": "fire in ears, day", "place": "field", "ref": "first", "anchor": true})
		out.append({"group": "places", "name": "fire in ears, evening", "place": "field", "hour": 19.0})
		out.append({"group": "places", "name": "fire in ears, night", "place": "field", "hour": 0.0, "anchor": true})
		out.append_array(_shadow_cases("field", "fire in ears, night", 0.0))
	if not _cheats:
		_notes.append("No cheats here (a server without them): without the time of day and the weather.")
	return _filtered(out)


## The water alone («Бенчмарк воды ночью», the user's ask 2026-12-13 for short runs of one situation): the lake by
## day as the base, its effects by day, then the water at night's cases (_water_night_cases).
func _water_plan() -> Array:
	var v: Dictionary = game.settings.values
	var out := [{"group": "places", "name": "water, day", "place": "water", "base": true}]
	if stay or not _cheats:
		_notes.append("The water at night needs the benchmark's world with cheats: only the day there.")
		return out
	for i in 3:
		if i != v.water_fx:
			out.append({"group": "water", "name": "water effects %s" % ["off", "rings and glints",
				"with reflections"][i], "place": "water", "values": {"water_fx": i}})
	out.append_array(_water_night_cases(v))
	return out


## The lake's shore at night, set against its day, then what the water at night may cost switched off one at a time,
## each set against the night there (the Huawei's 208 ms a frame there against 53 by day, 2026-12-11, cause not
## known: plan/optimization_audit.md, queue row 1). The night's own case names what burns there (_night_water).
static func _water_night_cases(v: Dictionary) -> Array:
	var out := [{"group": "places", "name": "water, night", "place": "water", "hour": 0.0, "anchor": true,
		"night_water": true}]
	for part: Array in WATER_NIGHT_HIDDEN:
		out.append({"group": "water_night", "name": part[1], "place": "water", "hour": 0.0, "hide": part[0]})
	if v.get("fog", false):
		out.append({"group": "water_night", "name": "ground fog off", "place": "water", "hour": 0.0,
			"values": {"fog": false}})
	if v.get("edge_mist", false):
		out.append({"group": "water_night", "name": "haze at the edge off", "place": "water", "hour": 0.0,
			"values": {"edge_mist": false}})
	for i in 2:
		if i != v.water_fx:
			out.append({"group": "water_night", "name": "water effects %s" % ["off", "rings and glints"][i],
				"place": "water", "hour": 0.0, "values": {"water_fx": i}})
	return out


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


## The cases of `out` that `only` names (all when it is empty).
func _filtered(out: Array) -> Array:
	if not only.is_empty():
		out = out.filter(func(c: Dictionary) -> bool: return c.name in only)
	return out


## «Бенчмарк теней»: each step of «Качество теней» in the forest by day, then with a torch in hand there, by the
## campfire and in the ears at night, each set against the player's own step there (the base of the place, timed first).
func _shadow_plan() -> Array:
	var here := "here" if stay else "forest"
	var out := [{"group": "places", "name": "%s, day" % here, "place": here, "base": true}]
	out.append_array(_shadow_cases(here, "%s, day" % here, BASE_HOUR))
	if not stay and _cheats:
		out.append_array(_torch_cases(here))
		out.append({"group": "places", "name": "fire, night", "place": "fire", "hour": 0.0, "ref": "first", "anchor": true})
		out.append_array(_shadow_cases("fire", "fire, night", 0.0))
		out.append_array(_fire_cases("fire", game.settings.value("shadow_quality")))
		out.append({"group": "places", "name": "fire in ears, night", "place": "field", "hour": 0.0, "ref": "first",
			"anchor": true})
		out.append_array(_shadow_cases("field", "fire in ears, night", 0.0))
	_notes.append("The shadows alone: the steps of Shadow quality against the player's own (%s)."
		% SHADOW_LEVELS[game.settings.value("shadow_quality")])
	if not _cheats:
		_notes.append("No cheats here (a server without them): only the day where the player stands.")
	return out


## Each step of «Качество теней» but the player's own at `place` (named `at`), at `hour`, with what `more` adds
## to each case, set against the case timed last before them there (its anchor).
func _shadow_cases(place: String, at: String, hour: float, more := {}) -> Array:
	var own: int = game.settings.value("shadow_quality")
	var out := []
	for i in SHADOW_LEVELS.size():
		if i != own:
			var c := {"group": "shadows", "name": "%s: shadows %s" % [at, SHADOW_LEVELS[i]], "place": place,
				"hour": hour, "values": {"shadow_quality": i}}
			c.merge(more)
			out.append(c)
	return out


## A torch in hand at `place` at night, away from fires (the user's ask 2026-12-10: a torch's light and its real
## shadow, the nearest light's, from everything round), set against the case timed last before it there; then
## each other step of «Качество теней» with it, set against it.
func _torch_cases(place: String) -> Array:
	var at := "%s, night, torch in hand" % place
	var out := [{"group": "places", "name": at, "place": place, "hour": 0.0, "hold": HELD_LIGHT, "anchor": true}]
	out.append_array(_shadow_cases(place, at, 0.0, {"hold": HELD_LIGHT}))
	return out


## By the campfire (`place`) at night: the kept real shadows of the lights not drawn again (`still`: what their
## redrawing for the swaying plants costs, ShadowRefresh), set against the night there at the player's own step of
## «Качество теней» (`own`), or at KEPT_AT against that step's case when the player's keeps none (below KEPT_FROM:
## at «выкл» a phone's run timed nothing kept, 2026-12-12); then, set against the night there, a torch put in the
## hand and taken out of it every SWITCH_MS (`switch`: the stops of a switch), and the same by a press and a lift
## of the mouse on the right hand of the figure in the bag's window, as the player taps it (`tap`).
static func _fire_cases(place: String, own: int) -> Array:
	var still := {"group": "shadows", "name": "%s, night: kept shadows not redrawn" % place, "place": place,
		"hour": 0.0, "still": true}
	if own < KEPT_FROM:
		still.name = "%s, night: shadows %s, kept ones not redrawn" % [place, SHADOW_LEVELS[KEPT_AT]]
		still.values = {"shadow_quality": KEPT_AT}
		still.ref_name = "%s, night: shadows %s" % [place, SHADOW_LEVELS[KEPT_AT]]
	return [still,
		{"group": "shadows", "name": "%s, night: torch in hand switched" % place, "place": place, "hour": 0.0,
			"switch": HELD_LIGHT},
		{"group": "shadows", "name": "%s, night: hand tapped in the bag" % place, "place": place, "hour": 0.0,
			"switch": HELD_LIGHT, "tap": true}]


func _run() -> void:
	for c: Dictionary in _plan_list:
		if not _in_world():
			_stop = true
			_notes.append("The world was left after %d of %d cases." % [step, steps])
			return
		if _stop:
			_notes.append("Stopped by the player after %d of %d cases." % [step, steps])
			return
		step += 1
		case_name = c.name if c.group in ["places", "end"] else "%s: %s" % [c.group, c.name]
		_show_line()
		changed.emit()
		if c.place != _place:
			if not await _go(c.place):
				continue
		if c.get("sound", false):
			_sound_line = await BenchSound.line(game)
			continue
		var hour_changed := await _apply(c)
		var held: String = c.get("hold", c.get("switch", ""))
		if held != "" and not held in game.character.lights_held():
			var note := "No %s could be put in the hand: its cases left out." % held
			if not note in _notes:
				_notes.append(note)
			_undo(c)
			continue
		var left := 0
		var rebuild: bool = c.get("rebuild", false)
		if c.get("stream", false):
			# The chunks round the player built while timed, as when the game is played.
			game.chunks.hold = false
			await get_tree().process_frame
			left = game.chunks.left_to_build()
			if left < STREAM_LEAST:
				_notes.append("The world round the player was built already: its building not timed.")
				_undo(c)
				continue
		else:
			await _built(place_built_most_ms if _new_place else built_most_ms)
			_new_place = false
		await _warm()
		await _dressed()
		await _wait(settle_ms * HOUR_SETTLE_MS / SETTLE_MS if hour_changed else settle_ms)
		var slack = game.chunks.slack
		var was_on: bool = slack.on
		if rebuild:
			if c.get("phone", false):
				slack.on = false
				slack.budget_us = slack.BASE_US
			game.chunks.hold = false
			left = game.chunks.unbuild_far()
		_budgets = [0, 0]
		var r := await _measure(c.get("switch", ""), c.get("tap", false))
		var budget := " · budget %.1f ms" % (_budgets[0] / 1000.0 / maxi(1, _budgets[1]))
		r.name = c.name
		if c.get("night_water", false):
			r.name += _night_water()
		if c.get("stream", false):
			r.name = "%s (%d left to build at the start%s)" % [c.name, left, budget]
		elif rebuild:
			var built: int = left - game.chunks.left_to_build()
			r.name = "%s (%d of %d, %.1f a second%s)" % [c.name, built, left, built * 1000.0 / measure_ms, budget]
			slack.on = was_on
		r.group = c.group
		r.base = c.get("base", false)
		# What it is set against: the base timed last before it (the forest's base for the
		# places), so what changes over the run (heat, the world) is not a case's.
		r.ref = _first if c.get("ref", "") == "first" else _anchor
		if c.has("ref_name"):
			r.ref = _named(c.ref_name, r.ref)
		if r.base:
			_first = r
		if r.base or c.get("anchor", false):
			_anchor = r
		_results.append(r)
		_undo(c)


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
	shaders.rush = true
	while shaders.pending() and Time.get_ticks_msec() - from < WARM_MOST_MS and _in_world() and not _stop:
		await get_tree().process_frame
	shaders.rush = false
	_warm_ms += Time.get_ticks_msec() - from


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


## The base timed again before the cases of `what`: the cases after it are set against it.
static func _again(here: String, what: String) -> Dictionary:
	return {"group": "base", "name": "%s, day, before %s" % [here, what], "place": here, "anchor": true}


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
	return true


## Builds the chunks within reach (or waits `most` ms), the game paused meanwhile: they are
## built then on the loading budget, as behind the menu. Then holds the world as it is
## (ChunkStreamer.hold) for the case to be timed.
func _built(most: int) -> void:
	var chunks = game.chunks
	var tree := get_tree()
	chunks.hold = false
	# A frame of building first: what is within reach is listed anew (a smaller pixel).
	await tree.process_frame
	if _left_to_build() > 0 and _in_world():
		var was := tree.paused
		tree.paused = true
		var from := Time.get_ticks_msec()
		var shown := -1
		while Time.get_ticks_msec() - from < most and not _stop and _in_world():
			var left := _left_to_build()
			if left == 0:
				break
			if left != shown:
				shown = left
				_show_line(left)
			await tree.process_frame
		tree.paused = was
		_show_line()
	if _in_world():
		game.chunks.drop_beyond_reach()
		game.chunks.hold = true


## What is left to build before a case is timed: the chunks within reach not built yet,
## the chunks edited, the paints waiting (the trees drawn again for «light trees»).
func _left_to_build() -> int:
	return game.chunks.left_to_build() + game.chunks.paints_left()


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
			s.send_cheats({"weather": _weather_index(weather), "weather_now": true})
	var values: Dictionary = c.get("values", {})
	var map: int = c.get("map", _saved_map)
	if not values.is_empty() or map != s.shadow_map:
		s.values.merge(values, true)
		s.shadow_map = map
		s.apply()
	if c.has("hide") and not game.render_toggles.is_hidden(c.hide):
		game.render_toggles.set_hidden(c.hide, true)
		_hidden_here.append(c.hide)
	if c.has("hud"):
		game.hud.visible = c.hud
	if c.has("turn"):
		game.view.turn_by(c.turn)
		# There at once, not gliding: the chunks built are those of the view timed.
		game.view.look_at_player()
		_turned += c.turn
	if c.has("hold") or c.has("switch"):
		await _hold(c.get("hold", c.get("switch", "")))
	if c.get("still", false):
		game.effects.hold_shadows(true)
	if c.get("tap", false):
		game.hud.open_person()
	await get_tree().process_frame
	return hour_changed


## Puts light `id` in the left hand alone, given into the bag first when it has none (_give, then waiting for it to
## reach the bag's copy).
func _hold(id: String) -> void:
	if _give(id):
		var from := Time.get_ticks_msec()
		while game.character.count(id) < 1 and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
			await get_tree().process_frame
	_take(id)


## Asks the server for one `id` (a recipe's, Protocol.CRAFT_FREE) when the bag has none, «Бесплатные предметы»
## turned on for that one ask (the benchmark's world is thrown away after the run): true when asked.
func _give(id: String) -> bool:
	if game.character.count(id) > 0 or not game.settings.send_cheats({"free_items": true}):
		return false
	game.net.request(Protocol.CRAFT_FREE, [id])
	game.settings.send_cheats()
	return true


## Puts `id` in the left hand, the hand in use, and nothing in the right one when the bag has it; the hands as they
## were kept for _undo.
func _take(id: String) -> void:
	if game.character.count(id) < 1:
		return
	var hands = game.controls
	if _saved_hands.is_empty():
		_saved_hands = [hands.hands[0], hands.hands[1], hands.active]
	hands.put_in_hand("", 1, false)
	hands.put_in_hand(id, 0, false)


## Takes case `c` back to the base (the hour stays: the next case sets its own). A weather
## goes back to the base's at once, with what it left on the ground as it was.
func _undo(c: Dictionary) -> void:
	var s = game.settings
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
	for part: String in _hidden_here:
		game.render_toggles.set_hidden(part, false)
	_hidden_here = []
	game.hud.visible = true
	if c.get("still", false):
		game.effects.hold_shadows(false)
	if c.get("tap", false) and game.hud.bag_open():
		game.hud.toggle_bag()
	if _turned != 0:
		game.view.turn_by(-_turned)
		game.view.look_at_player()
		_turned = 0
	if not _saved_hands.is_empty():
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
	_new_place = true
	game.chunks.steady = true
	_hour = -1.0
	_weather = ""
	_turned = 0
	_hidden_here = []
	_saved_hands = []
	_base_values = _saved_values.duplicate(true)
	_base_values.fps_limit = maxi(0, s.FPS_LIMITS.find(0))
	_base_values.auto_quality = false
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

## Times MEASURE_MS of frames (_summed). With `switch` (an item's id) puts it in the left hand and takes it out
## again every SWITCH_MS, with `tap` by a press and, half that later, a lift of the mouse on the figure's right hand
## in the bag's window (InventoryWindow._tap_person: the first tap makes it the hand in use, the next gives it the
## next tool); what each cost is `switches` (_after).
func _measure(switch := "", tap := false) -> Dictionary:
	_rows = []
	_collect = true
	# A part hidden is not looked for again meanwhile (found while the case settled).
	game.render_toggles.still = true
	var from := Time.get_ticks_msec()
	var switched := from
	var pressed := false
	var marks := []
	while Time.get_ticks_msec() - from < measure_ms and not _stop:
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
	# The frames of the last switch.
	for i in SWITCH_FRAMES if not marks.is_empty() else 0:
		await get_tree().process_frame
	_collect = false
	game.render_toggles.still = false
	var r := _summed(_rows)
	if not marks.is_empty():
		r.switches = _after(_rows, marks)
		r.switches.what = "taps" if tap else "switches"
	return r


## What each switch of a case cost: after each (the index of `rows`, the case's frames, when it was made, `marks`),
## the slowest of the SWITCH_FRAMES frames from it on (the frame it was made in, those that drew it and built what it
## needed): {count, ms (their average), worst, parts, work (avg ms, as _summed's), usual (the median frame)}.
static func _after(rows: Array, marks: Array) -> Dictionary:
	var parts := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var work := {}
	var total := 0.0
	var worst := 0.0
	var n := 0
	for m: int in marks:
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
	return {"count": n, "ms": total / n, "worst": worst, "parts": parts, "work": work,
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
## frame), freezes, freeze_ms, freeze_list ([ms, biggest part, marks] each), freeze_at, frames}. A frame over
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
	var freezes := []
	for row: Array in rows:
		var ms: float = row[0]
		total += ms
		if ms > freeze_at:
			freeze_total += ms
			freezes.append([ms, row[6], row[7]])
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
	var worst := mini(maxi(1, ceili(sorted.size() * 0.01)), sorted.size())
	var low_ms := 0.0
	for i in worst:
		low_ms += sorted[sorted.size() - 1 - i]
	low_ms /= maxi(worst, 1)
	var n := maxi(smooth, 1)
	for i in parts.size():
		parts[i] /= n
	for k: String in work:
		work[k] = work[k] / 1000.0 / n
	var ms := smooth_total / n
	return {"fps": 1000.0 / ms if ms > 0.0 else 0.0, "all_fps": 1000.0 * sorted.size() / total if total > 0.0 else 0.0,
		"low": 1000.0 / low_ms if low_ms > 0.0 else 0.0, "ms": ms, "parts": parts, "work": work,
		"calls": counts[0] / n, "objects": counts[1] / n, "prims": counts[2] / n, "freezes": freezes.size(),
		"freeze_ms": freeze_total, "freeze_list": freezes, "freeze_at": freeze_at, "frames": sorted.size()}


## A frame from the statistics (PerfPanel.on_frame), while a case is timed.
func _on_frame(ms: float, parts: PackedFloat32Array, work: Dictionary) -> void:
	if not _collect:
		return
	_budgets[0] += game.chunks.stream_budget()
	_budgets[1] += 1
	# A frame over FREEZE_MS PerfPanel has just kept (add_frame, before on_frame): its biggest part and its marks.
	var f: Array = game.perf.last_freeze if ms > FREEZE_MS else []
	_rows.append([ms, parts.duplicate(), work.duplicate(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		f[1][0][0] if f.size() > 1 and not f[1].is_empty() else "", f[2] if f.size() > 2 else []])


# --- The report ------------------------------------------------------------------------

func _make_report() -> void:
	lines = []
	var s = game.settings
	var secs := (Time.get_ticks_msec() - _started) / 1000
	_add("Run %s, %d min %d s, %d of %d cases timed." % [_started_at, secs / 60, secs % 60,
		_results.size() + (1 if _sound_line != "" else 0), steps])
	var screen: Vector2i = get_viewport().get_visible_rect().size
	var shadows: int = _saved_values.shadow_quality
	_add("Screen %d×%d, image %d×%d, pixel ×%s, quality %s, shadows %s, shadow map %d; the frame limit lifted for the run." % [
		screen.x, screen.y, game.view.image_size.x, game.view.image_size.y, str(s.PIXEL_SIZES[_saved_values.pixel_scale]),
		_quality_name(), SHADOW_LEVELS[shadows], s.map_side(_saved_map, shadows)], "muted")
	_add(("A frame: game = the game's code, engine = the engine's own work, draw = the drawing sent, rest = the browser, "
		+ "the GPU and waiting for the screen. Δ is against the base timed last before the case (see Base over the run). "
		+ "A frame over %d ms, or over twice the case's usual frame where that is longer (then said with its freezes), is "
		+ "a freeze, counted apart: fps, ms and the parts are of the other frames, 'all' of every frame; after the "
		+ "freezes, what each was mostly (its biggest part) and what came before it.") % FREEZE_MS,
		"muted")
	for n: String in _notes:
		_add(n, "accent")
	if _warm_ms > 0:
		_add("The shaders the cases' settings needed were built before they were timed: %.0f s in all." % (_warm_ms / 1000.0),
			"muted")
	var first := _base()
	if first.is_empty():
		_add("No case was timed.", "muted")
		return
	var ends: Array = _results.filter(func(r: Dictionary) -> bool: return r.group == "end")
	var again: Dictionary = ends[0] if not ends.is_empty() else {}
	var base := first
	_add("Base (%s): %s" % [base.name, _line(base, {})], "ink", "Base (%s): %s" % [base.name, _short(base, {})])
	var rate := DisplayServer.screen_get_refresh_rate()
	if base.fps >= (rate if rate > 0.0 else 60.0) * 0.92:
		_add("The base runs at the screen's rate: what is lighter than it shows only in its parts (draw, rest), "
			+ "and the slower cases count.", "accent")
	if not base.work.is_empty():
		_add("The game's code at the base, ms a frame: " + _work_line(base), "muted")
	if not again.is_empty():
		var slower: bool = again.fps < base.fps - 3.0
		_add("Base again after its cases: %.0f fps (%+.0f), %.1f ms (%+.1f), %d calls (%+d)%s" % [again.fps,
			again.fps - base.fps, again.ms, again.ms - base.ms, roundi(again.calls), roundi(again.calls - base.calls),
			": the device slowed down as it ran (heat?), the later cases are slower for it too" if slower else ""],
			"accent" if slower else "muted")
	# How much the base itself moves over the run: a case nearer its base than half of it
	# is within the noise.
	var bases := _results.filter(_is_base)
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
	var drops := others.filter(func(r: Dictionary) -> bool: return r.ms - r.ref.ms > DIFFERENT_MS)
	drops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ms - a.ref.ms > b.ms - b.ref.ms)
	_add("Drops", "strip")
	_add("Where the frames drop most against their base, the most first.", "muted")
	if drops.is_empty():
		_add("Nothing slower than its base.", "muted")
	for r: Dictionary in drops.slice(0, TOP):
		_add("%s · %s" % [r.group, _delta(r, r.ref)], _look(r, r.ref))
	var gains := others.filter(func(r: Dictionary) -> bool: return r.ref.ms - r.ms > DIFFERENT_MS)
	gains.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ref.ms - a.ms > b.ref.ms - b.ms)
	_add("Gains", "strip")
	_add("What frees the most frame time against its base, the most first.", "muted")
	if gains.is_empty():
		_add("Nothing faster than its base.", "muted")
	for r: Dictionary in gains.slice(0, TOP):
		_add("%s · %s" % [r.group, _delta(r, r.ref)])
	if _sound_line != "":
		_add("Sound and vibration", "strip")
		_add(_sound_line)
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
	_freeze_summary()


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


## One of the bases: the first, timed again before a group (_again) or after the cases.
static func _is_base(r: Dictionary) -> bool:
	return r.base or r.group in ["base", "end"]


## The base case: the first timed.
func _base() -> Dictionary:
	for r: Dictionary in _results:
		if r.base:
			return r
	return {}


## One case's numbers; with `base`, the change from it.
static func _line(r: Dictionary, base: Dictionary) -> String:
	var p: Array = r.parts
	var delta := "" if base.is_empty() else " (%+.0f)" % (r.fps - base.fps)
	var out := "%.0f fps%s%s · 1%% low %.0f · %.1f ms: game %.1f, engine %.1f, draw %.1f, rest %.1f · %d calls, %d objects, %dk prims" % [
		r.fps, delta, " (all %.0f)" % r.all_fps if r.freezes > 0 else "", r.low, r.ms, p[0], p[1], p[2], p[3] + p[4] + p[5], roundi(r.calls), roundi(r.objects),
		roundi(r.prims / 1000.0)]
	return out + _marks(r)


## The short line the tab shows: the frames, the change, the frame's time and its drawing.
static func _short(r: Dictionary, base: Dictionary) -> String:
	var delta := "" if base.is_empty() else " (%+.0f)" % (r.fps - base.fps)
	return "%.0f fps%s · %.1f ms · draw %.1f · %d calls%s" % [r.fps, delta, r.ms, r.parts[2], roundi(r.calls),
		" · %d freezes" % r.freezes if r.freezes > 0 else ""]


## A case of the lists of drops and gains: its name, frames and the change.
func _delta(r: Dictionary, base: Dictionary) -> String:
	var near := " ≈" if absf(r.ms - base.ms) < _noise else ""
	return "%s: %.0f fps (%+.0f), %.1f ms (%+.1f)%s%s" % [r.name, r.fps, r.fps - base.fps, r.ms, r.ms - base.ms, near,
		_marks(r)]


## The freezes timed, if any: how many, how long in all, and the longest few, each with
## its biggest part and what came before it ("1210 drawing after shaders").
static func _marks(r: Dictionary) -> String:
	if r.freezes == 0:
		return ""
	var list: Array = r.freeze_list.duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var each := []
	for f: Array in list.slice(0, 3):
		each.append("%d %s%s" % [roundi(f[0]), f[1] if f[1] != "" else "?", " after " + ", ".join(f[2]) if not f[2].is_empty() else ""])
	var over: float = r.get("freeze_at", FREEZE_MS)
	return " · %d freezes%s, %d ms: %s" % [r.freezes, " over %d ms" % roundi(over) if over > FREEZE_MS else "",
		roundi(r.freeze_ms), "; ".join(each)]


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
func _show_line(building := -1) -> void:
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
	if _stop:
		_label.text = Lang.t("[benchmark_stopping]")


func _hide_line() -> void:
	if _layer != null:
		_layer.visible = false


func _on_line_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		stop()
		_show_line()
