extends Node
## The benchmark's plans (Benchmark, the part after this one): which cases a run times, by its kind (the user's ask
## 2026-12-13: a general run of a few minutes with what tells the most, and a run of its own for each kind of
## situation):
## - general: the world built on arriving, the forest by day (the base) and at night, a torch in hand there at night,
##   rain and fog, the trees and their shadows hidden, the sun's shadows the other way, the stencil marks off, vsync off,
##   the trees' alpha first and their crowns' inner cards hidden (BenchShaders), the light preset, a larger pixel, the
##   lake by day and the campfire at night, and what the sound and the vibration ask (BenchSound);
## - shadows: each step of «Качество теней» in the forest by day, with a torch in hand at night, by the campfire and
##   in the ears at night («Бенчмарк теней», the user's ask 2026-12-11);
## - graphics: every graphics switch, the presets, the pixels and the shadow maps, each part of the picture hidden,
##   the camera turned, the stencil marks, vsync and the trees' shaders;
## - weather: every weather, and the times of day at each place;
## - water: the water's effects at the lake;
## - world: the building of the world on arriving, the far chunks built again, a walk through new land.
## Each plan is a list of cases, each a Dictionary: group (of the report, Benchmark.GROUPS), name, place, and what it
## changes from the base (see Benchmark._apply).

## The kinds of runs, in the order «Другое» offers them, and their names there.
const KINDS := ["general", "shadows", "graphics", "weather", "water", "world"]
const KIND_NAMES := ["[benchmark_general]", "[benchmark_shadows]", "[benchmark_graphics]", "[benchmark_weather]",
	"[benchmark_water]", "[benchmark_world]"]
## What each kind times, said under the choice.
const KIND_NOTES := ["[benchmark_general_note]", "[benchmark_shadows_note]", "[benchmark_graphics_note]",
	"[benchmark_weather_note]", "[benchmark_water_note]", "[benchmark_world_note]"]
## The case of what the sound and the vibration ask once (BenchSound).
const SOUND_CASE := "loads, first plays, buzzes"
## The times of day tried: name, hour. The base is noon.
const DAY_HOURS := [["morning", 7.0], ["day", 12.0], ["evening", 19.0], ["night", 0.0]]
const BASE_HOUR := 12.0
## The weathers tried (Clock.WEATHERS ids); clear is the base. The general run tries GENERAL_WEATHERS alone.
const WEATHERS := ["cloudy", "fog", "dense_fog", "rain", "downpour", "storm", "hail", "snow", "blizzard"]
const GENERAL_WEATHERS := ["rain", "fog"]
const BASE_WEATHER := "clear"
## The graphics switches turned the other way one at a time: the setting, its name.
const SWITCHES := [["sun_rays", "sun rays"], ["effects", "weather and fire effects"], ["nature_fx", "life in the air"], ["body_fx", "breath and dust"],
	["heat_fx", "heat shimmer"], ["drops_fx", "drops on the screen"], ["fog", "ground fog"], ["light_trees", "light trees"],
	["edge_mist", "haze at the edge"]]
## The steps of «Качество теней» (Settings `shadow_quality`) by name, each tried where the shadows show: in the
## forest by day and at night with a torch in hand, by the campfire at night, in the ears at night (_shadow_cases).
const SHADOW_LEVELS := ["off", "low", "medium", "high", "very high"]
## The light a case of a torch in hand holds (`hold`, _torch_cases), put in the bag for nothing when it has none.
const HELD_LIGHT := "tools:torch"
## The first step of «Качество теней» with a light's real shadow kept between its redraws (medium), and the step
## the kept shadows' case is timed at when the player's own has none (high: ShadowRefresh).
const KEPT_FROM := 2
const KEPT_AT := 3
## The quality presets (Settings.QUALITIES, from the lightest).
const PRESETS := ["low", "medium", "high"]
## The parts of the picture hidden one at a time (RenderToggles' names, DrawCensus.groups_of); the general run hides
## GENERAL_HIDDEN alone (the trees were most of a weak phone's drawing, 2026-12-11; the rest changed nothing there).
const HIDDEN := ["chunks: ground", "chunks: water", "chunks: grass", "chunks: crowns", "chunks: crown shadows",
	"chunks: bushes", "chunks: trees", "chunks: tree shadows", "animals", "effects", "player"]
const GENERAL_HIDDEN := ["chunks: trees", "chunks: tree shadows"]
## What the water at night may cost, hidden one at a time at the lake at night (_water_night_cases): the part
## (RenderToggles), the case's name.
const WATER_NIGHT_HIDDEN := [["chunks: water", "water hidden"], ["effects: sun path on water", "moon's path on water hidden"],
	["effects: glows", "mushroom lights hidden"], ["effects: lit", "light cells' lights hidden"],
	["light: fires and torches", "all small lights hidden"], ["light: sun and moon", "moonlight hidden"],
	["effects: wisps", "wisps hidden"], ["effects: reflections in water", "reflections hidden"],
	["effects: lights glittering on water", "glints hidden"], ["effects: waves on water", "waves hidden"],
	["effects: steam over water", "steam hidden"], ["effects: rings and splashes", "rings hidden"],
	["environment: fog", "sky fog hidden"], ["environment: glow", "glow hidden"]]
## The camera turned by these steps (CameraRig.TURN_STEP, 45°).
const TURNS := [2, 4, 6]
## The cases that draw with the shaders changed (BenchShaders.recode): the change, the case's name.
const RECODES := [["stencil", "stencil marks off"], ["alpha_first", "trees' alpha first"],
	["inner_cards", "crowns' inner cards hidden"]]
## How long the walk through new land lasts (ms) and the longest wait after it for the screen to be whole.
const WALK_MS := 30000
const WHOLE_MOST_MS := 20000

var game
## For tests: the cases run where the player stands, no trip; only the cases named (`only`, all when empty).
var stay := false
var only: Array = []
## The run may change the time of day and the weather (Settings.may_cheat).
var _cheats := false
## What the report says before its cases (a case left out, the run stopped).
var _notes: Array = []
## The kind of the run (KINDS): kept over the restarts of the scene (to the benchmark's world and back).
static var _kind := "general"


## The cases of a run of kind `_kind`.
func _plan() -> Array:
	match _kind:
		"shadows":
			return _filtered(_shadow_plan())
		"graphics":
			return _filtered(_graphics_plan())
		"weather":
			return _filtered(_weather_plan())
		"water":
			return _filtered(_water_plan())
		"world":
			return _filtered(_world_plan())
	return _filtered(_general_plan())


## The place of the cases of the forest: where the player stands in the tests.
func _here() -> String:
	return "here" if stay else "forest"


## The general run: what told the most of the devices so far, in a few minutes.
func _general_plan() -> Array:
	var s = game.settings
	var v: Dictionary = s.values
	var here := _here()
	# The building first, as it goes on arriving; then the base, with the world built.
	var out := [{"group": "world", "name": "chunks being built", "place": here, "stream": true},
		{"group": "places", "name": "%s, day" % here, "place": here, "base": true},
		{"group": "sound", "name": SOUND_CASE, "place": here, "sound": true}]
	if _cheats:
		out.append({"group": "places", "name": "%s, night" % here, "place": here, "hour": 0.0, "anchor": true})
		if not stay:
			out.append({"group": "places", "name": "%s, night, torch in hand" % here, "place": here, "hour": 0.0,
				"hold": HELD_LIGHT})
		out.append(_again(here, "the weather"))
		for w: String in GENERAL_WEATHERS:
			out.append({"group": "weather", "name": w.replace("_", " "), "place": here, "weather": w})
	out.append(_again(here, "the graphics"))
	for part: String in GENERAL_HIDDEN:
		out.append({"group": "hidden", "name": part.trim_prefix("chunks: "), "place": here, "hide": part})
	# The sun's shadows the other way: off where the player has them, on (low) where not.
	var own: int = v.shadow_quality
	var other := 0 if own > 0 else 1
	out.append({"group": "graphics", "name": "shadows %s" % SHADOW_LEVELS[other], "place": here,
		"values": {"shadow_quality": other}})
	out.append_array(_draw_cases(here))
	out.append({"group": "end", "name": "%s, day, again after its cases" % here, "place": here, "anchor": true})
	# A smaller pixel shows more of the world, built for it and kept: last at the place.
	out.append({"group": "graphics", "name": "preset %s" % PRESETS[0], "place": here, "values": s.QUALITIES[0]})
	if v.pixel_scale + 1 < s.PIXEL_SIZES.size():
		out.append({"group": "graphics", "name": "pixel ×%s" % str(s.PIXEL_SIZES[v.pixel_scale + 1]), "place": here,
			"values": {"pixel_scale": v.pixel_scale + 1}})
	if not stay:
		out.append({"group": "places", "name": "water, day", "place": "water", "ref": "first"})
		if _cheats:
			out.append({"group": "places", "name": "fire, night", "place": "fire", "hour": 0.0, "ref": "first"})
	_cheatless()
	return out


## What the drawing itself costs, each against the base: the stencil marks, the trees' shaders (BenchShaders), vsync
## (not in a browser, which shows its frames at the screen's rate whatever the game asks).
func _draw_cases(here: String) -> Array:
	var out := []
	for r: Array in RECODES:
		out.append({"group": "drawing", "name": r[1], "place": here, "recode": r[0]})
	if not OS.has_feature("web"):
		out.append({"group": "drawing", "name": "vsync off", "place": here, "vsync": false})
	return out


## Every graphics setting, part of the picture and turn of the camera, each against the base in the forest by day.
func _graphics_plan() -> Array:
	var s = game.settings
	var v: Dictionary = s.values
	var here := _here()
	var out := [{"group": "places", "name": "%s, day" % here, "place": here, "base": true}]
	for i in s.SHADOW_MAPS.size():
		# On «очень высокое» the smaller maps are drawn at its least (Settings.map_side): not tried.
		if s.map_side(i, v.shadow_quality) != s.map_side(s.shadow_map, v.shadow_quality):
			out.append({"group": "graphics", "name": "shadow map %d" % s.SHADOW_MAPS[i], "place": here, "map": i})
	for sw: Array in SWITCHES:
		if v.has(sw[0]):
			out.append({"group": "graphics", "name": "%s %s" % [sw[1], "off" if v[sw[0]] else "on"], "place": here,
				"values": {sw[0]: not v[sw[0]]}})
	out.append(_again(here, "the drawing"))
	out.append_array(_draw_cases(here))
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
	return out


## Every weather in the forest by day, then the times of day at each place: the forest (with a torch in hand at
## night), the meadow, the lake, the campfire, the campfire in the ears, and the sea by day.
func _weather_plan() -> Array:
	var here := _here()
	var out := [{"group": "places", "name": "%s, day" % here, "place": here, "base": true}]
	if not _cheats:
		_cheatless()
		return out
	for w: String in WEATHERS:
		out.append({"group": "weather", "name": w.replace("_", " "), "place": here, "weather": w})
	out.append(_again(here, "the times of day"))
	for h: Array in DAY_HOURS:
		if h[1] != BASE_HOUR:
			var night: bool = h[0] == "night"
			out.append({"group": "places", "name": "%s, %s" % [here, h[0]], "place": here, "hour": h[1],
				"anchor": night and not stay})
			if night and not stay:
				out.append({"group": "places", "name": "%s, night, torch in hand" % here, "place": here, "hour": 0.0,
					"hold": HELD_LIGHT})
	if stay:
		return out
	for p: String in ["meadow", "water"]:
		# The day there first, set against the forest's base: the base of what follows there.
		out.append({"group": "places", "name": "%s, day" % p, "place": p, "ref": "first", "anchor": true})
		for h: Array in DAY_HOURS:
			if h[1] != BASE_HOUR:
				out.append({"group": "places", "name": "%s, %s" % [p, h[0]], "place": p, "hour": h[1]})
	out.append({"group": "places", "name": "sea, day", "place": "sea", "ref": "first"})
	# By the campfire (a lantern and a torch set down by it): the day set against the forest's, the night against
	# that day; a campfire in a field of ears, in thick grass (the user's ask 2026-12-10), the same with its evening.
	out.append({"group": "places", "name": "fire, day", "place": "fire", "ref": "first", "anchor": true})
	out.append({"group": "places", "name": "fire, night", "place": "fire", "hour": 0.0})
	out.append({"group": "places", "name": "fire in ears, day", "place": "field", "ref": "first", "anchor": true})
	out.append({"group": "places", "name": "fire in ears, evening", "place": "field", "hour": 19.0})
	out.append({"group": "places", "name": "fire in ears, night", "place": "field", "hour": 0.0})
	return out


## The water (optimization queue row 1): the lake by day as the base, its other «Water» steps by day, then the water at
## night's cases (_water_night_cases).
func _water_plan() -> Array:
	var v: Dictionary = game.settings.values
	var at := "here" if stay else "water"
	var out := [{"group": "places", "name": "%s, day" % at, "place": at, "base": true}]
	for i in 3:
		if i != v.water_fx:
			out.append({"group": "water", "name": "water effects %s" % ["off", "rings and glints",
				"with reflections"][i], "place": at, "values": {"water_fx": i}})
	if stay or not _cheats:
		_notes.append("The water at night needs the benchmark's world with cheats: only the day there.")
		return out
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


## The building of the world: on arriving in the forest, then (with it built) the far chunks let go of and built
## again at the budget this device's frame allows and at the phones' (ChunkStreamer.slack, the user's PC report
## 2026-12-11), then a walk of WALK_MS through new land (WORLD-1, -8: the holes on the screen, the budgets).
func _world_plan() -> Array:
	var here := _here()
	return [{"group": "world", "name": "chunks being built", "place": here, "stream": true},
		{"group": "places", "name": "%s, day" % here, "place": here, "base": true},
		{"group": "world", "name": "far chunks built again", "place": here, "rebuild": true},
		{"group": "world", "name": "far chunks built again at the phones' budget", "place": here, "rebuild": true,
			"phone": true},
		{"group": "world", "name": "walk %d s through new land" % (WALK_MS / 1000), "place": here, "walk": true}]


## The note of a run where the time of day and the weather cannot be changed.
func _cheatless() -> void:
	if not _cheats:
		_notes.append("No cheats here (a server without them): without the time of day and the weather.")


## The cases of `out` that `only` names (all when it is empty).
func _filtered(out: Array) -> Array:
	if not only.is_empty():
		out = out.filter(func(c: Dictionary) -> bool: return c.name in only)
	return out


## «Бенчмарк теней»: each step of «Качество теней» in the forest by day, then with a torch in hand there, by the
## campfire and in the ears at night, each set against the player's own step there (the base of the place, timed first).
func _shadow_plan() -> Array:
	var here := _here()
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
## hand and taken out of it every Benchmark.SWITCH_MS (`switch`: the stops of a switch), and the same by a press and a
## lift of the mouse on the right hand of the figure in the bag's window, as the player taps it (`tap`).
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


## The base timed again before the cases of `what`: the cases after it are set against it.
static func _again(here: String, what: String) -> Dictionary:
	return {"group": "base", "name": "%s, day, before %s" % [here, what], "place": here, "anchor": true}
