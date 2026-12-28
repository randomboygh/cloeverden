extends "res://src/client/ui/bench/bench_plans.gd"
## The benchmark's part (Benchmark, a chain of parts by topic, over BenchPlans) that writes its report: a line a case,
## the difference from the base, the marks, the freezes.

const Pace := preload("res://src/client/ui/bench/bench_pace.gd")
## How long a case settles before it is timed (a new hour: the sun's rays laid out again),
## and how long it is timed (ms of the clock).
const SETTLE_MS := 1500
const MEASURE_MS := 3000
## After each switch (or tap), the slowest of this many frames from it on is what it cost (_after).
const SWITCH_FRAMES := 4
## A frame longer than this is a freeze (PerfPanel.FREEZE_MS), or than FREEZE_TIMES the case's usual (median) frame
## where that is longer: on a phone whose every frame took over 50 ms (a Huawei, 2026-12-11) every frame was a
## freeze, set apart, and most cases came out at 0 fps.
const FREEZE_MS := 50.0
## What a mark says in a freeze's line is cut to this many characters (_said); the tap's mark (PerfPanel.TAP) says the
## control under it, which the case names already, so its say is left out.
const SAID_MOST := 60
const TAP_MARK := "tap"
## The parts of the game's code held to the chunks' budgets (Main: the world made round the players, the chunks
## built): «budgeted» in a case's line (_budgeted).
const BUDGETED := ["world", "chunks"]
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

var steps := 0
## The last report: [text, look, the shorter text its tab shows ("" the same)] lines (look
## "strip", "ink", "muted", "danger", "accent"), empty before the first run; kept over the
## restarts of the scene (to the benchmark's world and back), so static.
static var lines: Array = []
var _results: Array = []
var _started := 0
var _started_at := ""
## What the run changes, as it was (see _remember, _restore).
## The base settings of the run (BenchPut._remember), the sun's shadow map among them, and the picture they draw.
var _base_values := {}
var _base_map := 0
var _base_image := Vector2i.ZERO
## What of the player's own settings was set aside for the run (BenchSettings.differing).
var _own := {}
## How long the run waited for shaders before its cases (_warm), ms.
var _warm_ms := 0
## The quick check's: how long its world took to be in play (ms from _asked_at), the cases left out for time (_late), the
## stops between its cases, [case, ms, biggest part, what came before it] each (_note_stop), the world built round its places, [place, chunks, ms]
## each, and what was left to build when the last wait for it ran out, let be from then on (_built).
var _came_ms := 0
var _left_out: Array = []
var _stops: Array = []
var _places_built: Array = []
## The cases timed while the game was sent to the background (Away, _measure): they went on once it was back.
var _cut := 0
## Half the spread of the bases' ms over the run (see _make_report): a smaller Δ is noise.
var _noise := 0.0


## The report as its tab shows it: [text, look] a line, the shorter text of a case where it has one.
func shown() -> Array:
	return lines.map(func(l: Array) -> Array: return [l[2] if l[2] != "" else l[0], l[1]])


## The case timed last named `name`, or `or_else` when none is.
func _named(name: String, or_else: Dictionary) -> Dictionary:
	for i in range(_results.size() - 1, -1, -1):
		if _results[i].name == name:
			return _results[i]
	return or_else

# --- Before and after ------------------------------------------------------------------


## A world is open and played (not left for the main menu during the run).
func _in_world() -> bool:
	return game.player != null and is_instance_valid(game.player) and game.ready_to_play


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

# --- The report ------------------------------------------------------------------------


func _make_report() -> void:
	lines = []
	var s = game.settings
	var secs := (Time.get_ticks_msec() - _started) / 1000
	_add("Run %s (%s), %d min %d s, %d of %d cases timed." % [_started_at, ", ".join(_kinds), secs / 60, secs % 60,
		_results.size(), steps])
	var screen: Vector2i = get_viewport().get_visible_rect().size
	var shadows: int = _base_values.shadow_quality
	var rate := _screen_rate()
	_add("Screen %d×%d%s, image %d×%d, pixel ×%s, quality %s, shadows %s, shadow map %d; the frame limit lifted for the run." % [
		screen.x, screen.y, " at %d Hz" % roundi(rate) if rate > 0.0 else "", _base_image.x,
		_base_image.y, str(s.PIXEL_SIZES[_base_values.pixel_scale]), _quality_name(), SHADOW_LEVELS[shadows],
		s.map_side(_base_map, shadows)], "muted")
	_add("The settings and playtest switches were as the game comes for the run, then the player's again%s." % (
		"" if _own.is_empty() else "; the player's own that differ: " + ", ".join(_own.keys().map(
			func(k: String) -> String: return "%s %s" % [k, _own[k]]))), "muted")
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
		_add("A short check: a case settles %.1f s (a weather and the night longer) and is timed for %.1f s, in the other runs %.1f and %.1f." % [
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
				if r.has("change"):
					_add("By turns, against its frames with it: %s; %s" % [Quick.change(r), Quick.turns_told(r)], "muted")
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
	var presets: Array = game.settings.QUALITIES
	for i in presets.size():
		var q: Dictionary = presets[i]
		if q.keys().all(func(k: String) -> bool: return _base_values.get(k) == q[k]):
			return PRESETS[i]
	return "custom"


func _add(t: String, look := "ink", shown := "") -> void:
	lines.append([t, look, shown])
