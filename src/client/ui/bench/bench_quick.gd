extends RefCounted
## The benchmark's quick check (the user's ask 2026-12-26: only what matters most, through in two or three minutes, with as
## much of the game covered and as much told as fits): a run by itself, with a button of its own over the switches of
## «Другое» → «Бенчмарк». BenchPlans puts its cases into the list of all, Benchmark runs them; here is what is its own.
##
## Most of a long run goes not on timing but on the trips between its places, the world built round each and the shaders
## built for a case. So the quick check comes into the benchmark's world where its first cases are (BenchLand.come_to),
## walks to its second place, the walk itself a case, and has no case that needs shaders of its own. It times:
## - in the forest by day the cases marked `quick` of the long runs, under their names, so its numbers stand beside theirs:
##   the base, the trees and their shadows hidden, the pause menu (the screen's rate), a save, the world turned, the ground
##   dug; and the windows opened, one round, the bag as it is;
## - the walk through new land to the camp;
## - the camp (BenchLand `camp`): a lake's beach by a wood, with a campfire, a lantern and the latest things of the game, so
##   what a frame goes on is all in one picture. By day, in a storm, in a blizzard, at night with a torch in hand, and
##   there, where a frame is the dearest, its parts hidden one after another (cases).
## A part is hidden and shown again by turns within its case (by_turns): what it costs is less than what a phone's
## processor changes its speed by from one case to the next (BenchPace).
## What comes between the cases tells as much, so it is told too: the stops of setting a weather or the night, the world
## made and built. The whole is in a few lines at the report's top (summary). A slow device leaves cases out to be through
## in time (is_late).

const BenchLand := preload("res://src/shared/world/bench_land.gd")
const Pace := preload("res://src/client/ui/bench/bench_pace.gd")

const KIND := "quick"
const CAMP := "camp"
## How long a case settles and is timed (ms); what a weather and the night settle: the drops and the flakes fill the air,
## the light is laid out again. The walk ends a few cells short of the camp at a player's pace.
const SETTLE_MS := 700
const WEATHER_SETTLE_MS := 1500
const NIGHT_SETTLE_MS := 2500
const MEASURE_MS := 2000
const WALK_MS := 10000
## A case that goes by turns (by_turns): how many in all (an odd number: both sides' frames lie round the same moment, so a
## device slowing down evenly changes both alike), more at night, whose dear frames wait for the screen now one of its beats,
## now two; how long each, and how much of it its picture settles for (the lights' shadows laid anew, the renderer's times of
## the frames before told).
const TURNS := 9
const NIGHT_TURNS := 13
const TURN_MS := 500
const TURN_HEAD_MS := 150
## The longest wait for the chunks within reach round a new place, and before another case there.
const PLACE_BUILT_MOST_MS := 30000
const BUILT_MOST_MS := 10000
## The base is timed again after so many cases set against it (sooner than in a long run, BenchPlans.AGAIN_AFTER).
const AGAIN_AFTER := 4
## The most it takes from the tap to the report, for which cases are left out (is_late).
const MOST_MS := 165000
## What it is counted at besides its cases' settling and timing (ms, a phone's): its world made (8 to 9 s, 17 at a version's
## first start: a phone's browser, 2026-12-26) and the forest built (10), a case set, the camp built, the figure's sheet with
## the torch, the way back to the main menu.
const START_MS := 27000
const SET_MS := 700
const CAMP_MS := 8000
const TORCH_MS := 3000
const BACK_MS := 5000
## A frame between the cases this long is a stop the player would feel (summary).
const STOP_MS := 150.0
const STOPS_TOLD := 6
## The parts of the picture hidden together (RenderToggles' names): the trees, the water with what plays on it.
const TREES := ["chunks: trees", "chunks: tree shadows"]
const WATER := ["chunks: water", "effects: sun path on water", "effects: reflections in water",
	"effects: lights glittering on water", "effects: waves on water", "effects: rings and splashes"]
## The step of «Качество теней» (Settings `shadow_quality`) from which more lights than the nearest cast a real
## shadow: there what those after the nearest cost is timed too (Effects.nearest_alone).
const MANY_SHADOWS_FROM := 3


## Its own cases, timed after the forest's (`here`, its place): the walk, the camp by day set against the forest's day,
## its weathers (the blizzard draws the game's first snow), its night with `light` in hand set against its day, its parts
## against its night, its night in a storm, the dearest a player meets, and last the smallest pixel (by day too; the
## chunks within reach change with it). `s`: the settings. Without `cheats` no weather and no night.
## `spare`: may be left out for time, the larger the sooner; `scene`, `part`: how the summary calls it.
static func cases(here: String, s, cheats: bool, light: String) -> Array:
	var out := [{"of": KIND, "group": "world", "name": "walk %d s through new land to the camp" % (WALK_MS / 1000),
			"place": here, "walk": true, "to": CAMP, "ms": WALK_MS, "scene": "the walk through new land"},
		_camp("day", {"ref": "first", "anchor": true, "scene": "the camp by day"})]
	# The smallest pixel (the most of the world on the screen, «Масштаб»), by day and at night: a player who zooms out plays so.
	var small := {}
	if s.values.pixel_scale > 0:
		small = {"values": {"pixel_scale": 0}, "part": "with a pixel ×%s" % str(s.PIXEL_SIZES[0]), "spare": 2}
		out.append(_camp("day, pixel ×%s" % str(s.PIXEL_SIZES[0]), {"spare": 3}.merged(small)))
	if not cheats:
		return out
	out.append(_camp("day, storm", {"weather": "storm", "settle": WEATHER_SETTLE_MS, "scene": "the camp in a storm"}))
	out.append(_camp("day, blizzard", {"weather": "blizzard", "settle": WEATHER_SETTLE_MS, "scene": "the camp in a blizzard",
		"spare": 1}))
	var night := {"hour": 0.0, "hold": light}
	out.append(_camp("night, torch in hand", {"anchor": true, "settle": NIGHT_SETTLE_MS, "scene": "the camp at night with a torch"}, night))
	out.append(_camp("night, small lights hidden", {"hide": ["light: fires and torches"], "part": "without small lights"}, night))
	if s.values.shadow_quality >= MANY_SHADOWS_FROM:
		out.append(_camp("night, the nearest light's real shadow alone", {"one_shadow": true,
			"part": "with the nearest light's real shadow alone", "spare": 1}, night))
	out.append(_camp("night, trees hidden", {"hide": TREES, "part": "without trees", "spare": 2}, night))
	out.append(_camp("night, water hidden", {"hide": WATER, "part": "without water", "spare": 2}, night))
	var ids := []
	for t: Array in BenchLand.things_of(CAMP):
		if not t[0] in ids:
			ids.append(t[0])
	if not ids.is_empty():
		out.append(_camp("night, latest things left out", {"leave_out": ids, "part": "without the latest things", "spare": 2}, night))
	out.append(_camp("night, storm", {"weather": "storm", "settle": WEATHER_SETTLE_MS, "scene": "the camp at night in a storm",
		"spare": 1}, night))
	if not small.is_empty():
		out.append(_camp("night, pixel ×%s" % str(s.PIXEL_SIZES[0]), small, night))
	return out


## A case at the camp named `name`, with what `more` and `also` set.
static func _camp(name: String, more: Dictionary, also := {}) -> Dictionary:
	return {"of": KIND, "group": "camp", "name": name, "place": CAMP}.merged(more).merged(also)


## Whether case `c` goes without a part of the picture, or with the picture's settings changed, by turns: set against its own
## frames with the part shown and the settings as they are.
static func by_turns(c: Dictionary) -> bool:
	return c.has("hide") or c.has("leave_out") or c.has("values") or c.has("one_shadow")


## How many turns case `c` goes by.
static func turns_of(c: Dictionary) -> int:
	return NIGHT_TURNS if c.has("hour") else TURNS


## How long case `c` takes a phone (ms): set, settled and timed, a new place built after the walk.
static func ms_of(c: Dictionary) -> int:
	return SET_MS + maxi(SETTLE_MS, c.get("settle", 0)) + (turns_of(c) * TURN_MS if by_turns(c) else int(c.get("ms", MEASURE_MS))) \
		+ (CAMP_MS if c.has("to") else 0) + (TORCH_MS if c.has("hold") and c.get("anchor", false) else 0)


## How long the whole run of `plan` takes a phone (ms), from the tap to the report.
static func run_ms(plan: Array) -> int:
	return mini(MOST_MS, plan.reduce(func(ms: int, c: Dictionary) -> int: return ms + ms_of(c), START_MS + BACK_MS))


## Whether case `at` of `plan` is left out to be through in time: with it the cases after it that matter more (a smaller
## `spare`) and the way back (`back` ms) would end past MOST_MS, `gone` ms being gone since the tap.
static func is_late(plan: Array, at: int, gone: int, back: int) -> bool:
	var spare: int = plan[at].get("spare", 0)
	var end := gone + ms_of(plan[at]) + back
	for c: Dictionary in plan.slice(at + 1):
		if c.get("spare", 0) < spare:
			end += ms_of(c)
	return spare > 0 and end > MOST_MS


## The whole run in a few lines, [text, look] each, for the report's top: the frames a second of its scenes, what they ask
## of the processor at one speed, how much shorter a scene's frame is without each part hidden (longer, with a plus: noise,
## or what the part hid costs more), the longest stops, the world made and built. `results`: Benchmark's; `least`: the
## yardstick at the processor's best speed, us (BenchPace), 0 where not timed; `stops`: the stops between the cases, [case,
## ms, biggest part, what came before it] each; `rate`: the most frames the screen shows a second, 0 unknown; `came`: ms
## from the tap till its world was in play; `built`: the world built round its places, [place, chunks, ms] each.
static func summary(results: Array, least: float, stops: Array, rate: float, came: int, built: Array) -> Array:
	var scenes := results.filter(func(r: Dictionary) -> bool: return r.scene != "")
	var out := [["Frames a second: " + ", ".join(scenes.map(func(r: Dictionary) -> String:
		return "%s %d" % [r.scene, roundi(r.all_fps)])) + ".", "accent"]]
	if least > 0.0:
		var slowest: Dictionary = results.filter(func(r: Dictionary) -> bool: return r.speed > 0.0).reduce(
			func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.speed < a.speed else a)
		out.append(["The processor's part of a frame (game, engine, draw) had it gone at its best speed all along, ms: %s. It went at %d-100 %% of that speed (the yardstick %.2f ms at the best), the slowest in «%s»." % [
			", ".join(scenes.map(func(r: Dictionary) -> String: return "%s %.1f" % [r.scene, r.even])),
			roundi(slowest.speed * 100.0), least / 1000.0, slowest.case], "ink"])
	for of: Dictionary in scenes:
		var parts := results.filter(func(r: Dictionary) -> bool: return r.part != "" and r.ref.get("name", "") == of.name)
		if parts.is_empty():
			continue
		parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Pace.longer(a) < Pace.longer(b))
		var p: Array = of.parts
		out.append(["%s: %.1f ms a frame (game %.1f, engine %.1f, draw %.1f, rest %.1f); by turns %s%s." % [
			of.scene.left(1).to_upper() + of.scene.substr(1), of.ms, p[0], p[1], p[2], p[3] + p[4] + p[5],
			", ".join(parts.map(func(r: Dictionary) -> String: return "%s %s" % [r.part, change(r)])),
			" (it runs at the screen's rate: the processor's part tells what they cost)" if rate > 0.0 and of.fps >= rate * 0.92 else ""],
			"ink"])
	var all := stops.duplicate()
	for r: Dictionary in results:
		for f: Array in r.freeze_list:
			if f[0] >= STOP_MS:
				all.append([r.case, f[0], f[1], f[3] if f.size() > 3 else f[2]])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if all.is_empty():
		out.append(["No stop of %d ms or more, neither in a case nor as one was set." % STOP_MS, "ink"])
	else:
		out.append(["Stops of %d ms or more, in a case and as one was set: %d, %.1f s in all; the longest: %s." % [STOP_MS,
			all.size(), all.reduce(func(ms: float, f: Array) -> float: return ms + f[1], 0.0) / 1000.0,
			", ".join(all.slice(0, STOPS_TOLD).map(func(f: Array) -> String:
				return "%d ms «%s» (%s%s)" % [roundi(f[1]), f[0], f[2] if f[2] != "" else "?",
					" after " + ", ".join(f[3]) if not f[3].is_empty() else ""]))], "ink"])
	out.append(["Its world was in play %.1f s after the tap%s." % [came / 1000.0, "".join(built.map(func(b: Array) -> String:
		return "; round the %s %d chunks built in %.1f s" % [b[0], b[1], b[2] / 1000.0]))], "ink"])
	return out


## What the part a case hid by turns changes, ms a frame: "-3.5 ±0.4 ms (the processor's -2.4 ±0.3)", ≈ where it is no more
## than it is off; without the ± where the turns were too few to tell, without the processor's where that is not known.
static func change(r: Dictionary) -> String:
	var asks: Array = r.get("asks", [0.0, -1.0])
	return _give(Pace.longer(r), r.change.frame[1]) + " ms" + (" (the processor's %s)" % _give(asks[0], asks[1]) if asks[1] >= 0.0 else "")


## The ms a frame of each turn of case `r`, those left out (BenchPace) in brackets: "its turns, without it first, ms:
## 12.3 16.4 12.1 (28.4)".
static func turns_told(r: Dictionary) -> String:
	var ms: Array = r.change.turns
	return "its turns, with%s it first, ms: %s" % ["out" if r.change.bare else "", " ".join(range(ms.size()).map(
		func(i: int) -> String: return "?" if is_nan(ms[i]) else ("(%.1f)" if r.change.slowed.has(i) else "%.1f") % ms[i]))]


## A difference of `ms` that is off by `off` (-1: not known): "≈ -0.3 ±0.4".
static func _give(ms: float, off: float) -> String:
	return "%s%+.1f%s" % ["≈ " if absf(ms) < off else "", ms, " ±%.1f" % off if off >= 0.0 else ""]
