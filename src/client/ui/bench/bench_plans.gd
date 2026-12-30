extends Node
## The benchmark's plans (Benchmark, the part after this one): which cases a run times. «Другое» turns on any of the
## kinds of runs together (the user's asks 2026-12-13: a general run of a few minutes with what tells the most, a run
## of its own for each kind of situation, several at once, none timing a case twice, only what tells, grouped to be
## quick). Each case belongs to one kind ("of"), and the whole run is one list in the order it is timed (_all): the
## forest by day, its other hours, a walk away from it, then the lake, the campfire, the ears; a run keeps the cases of
## its kinds and the anchors they are set against, whoever's they are (_needed), so a place is gone to once and an
## hour set once. What tells was judged by the devices' reports (Huawei, Xiaomi, a PC, 2026-12-11/12): the trees,
## the shadows, the pixel, the presets, the night and the water at night moved the frame; the ground, the grass, the
## crowns' node, the effects, the animals, the player, the interface hidden, the meadow and the sea did not, and the
## camera turned only showed another side of the same forest.
## - graphics: in the forest by day, the parts of the picture hidden, the pause menu open, the light presets, a pixel a step
##   larger and smaller, vsync off; and the town, a yard of 96 things;
## - shadows: the other steps of «Качество теней» in the forest by day and with the torch at night, by the campfire at
##   night (a figure walking round, the player's shadows drawn every frame, a torch switched in hand, _fire_cases) and in the
##   ears by a fire (the user's asks 2026-12-10/11);
## - weather: rain, a storm, a blizzard, a dense fog, a forest fire at its most round the player; the forest in the morning, in
##   the evening, at night and with a torch in hand;
## - water: the lake by day and at night, the steps of its effects, the water and the small lights hidden;
## - world: the far chunks built again, saves while playing, the windows and the map opened, the world turned, tops dug, a
##   walk through new land, a cave by the light of a torch;
## - new: the latest things of the game in rows in a clearing (BenchLand `novelties`) by day and at night and what may be held
##   on there (NOVELTIES), many at once: only where such a lot costs is it timed part by part (split_of; the user's asks
##   2026-12-17, a run that finds the one that costs, and 2026-12-29, a run not long: 58 of its 106 cases had told nothing in
##   four runs on a phone).
## Every run times the base (the forest by day), where the player comes into the benchmark's world. Each case is a
## Dictionary: of, group (of the report, Benchmark.GROUPS), name, place, and what it changes from the base (see
## Benchmark._apply).
## The short checks (SHORT, the user's ask 2026-12-29: the long detailed runs apart from the small ones for a task or to follow
## the versions) go one at a time, not with the kinds: the quick check (BenchQuick), the cases marked `quick` here and its own,
## which stays as it is so that versions are set side by side; and those made for a question of the day, taken out once it is settled (none now).

const BenchLand := preload("res://src/shared/world/bench_land.gd")
const Items := preload("res://src/shared/content/items.gd")
const Quick := preload("res://src/client/ui/bench/bench_quick.gd")
const BenchSettings := preload("res://src/client/ui/bench/bench_settings.gd")

## The kinds of runs, in the order «Другое» offers them, and their names there.
const KINDS := ["graphics", "shadows", "weather", "water", "world", "new"]
const KIND_NAMES := ["[benchmark_graphics]", "[benchmark_shadows]", "[benchmark_weather]", "[benchmark_water]",
	"[benchmark_world]", "[benchmark_new]"]
## What each kind times, said under its switch.
const KIND_NOTES := ["[benchmark_graphics_note]", "[benchmark_shadows_note]",
	"[benchmark_weather_note]", "[benchmark_water_note]", "[benchmark_world_note]", "[benchmark_new_note]"]
## The short checks, in the order «Другое» offers them: kind, name, what it times. A question settled takes its check out.
const SHORT := [[Quick.KIND, "[benchmark_quick]", "[benchmark_quick_note]"]]
## The base is noon; the other hours tried in the forest: name, hour.
const BASE_HOUR := 12.0
const OTHER_HOURS := [["morning", 7.0], ["evening", 19.0]]
## The weathers tried (Clock.WEATHERS ids); clear is the base. Those between them (cloudy, snow, a downpour, hail, a light fog)
## told no more than these.
const WEATHERS := ["rain", "storm", "blizzard", "dense_fog"]
const BASE_WEATHER := "clear"
## The steps of «Качество теней» (Settings `shadow_quality`) by name.
const SHADOW_LEVELS := ["off", "low", "medium", "high", "very high"]
## The steps from which the plants cast from a fire (the ears' cases: the lower steps are the campfire's).
const PLANTS_CAST_FROM := 3
## The light a case of a torch in hand holds (`hold`), put in the bag for nothing when it has none.
const HELD_LIGHT := "tools:torch"
## The quality presets (Settings.QUALITIES, from the lightest).
const PRESETS := ["low", "medium", "high"]
## The parts of the picture «Графика» hides (RenderToggles' names, DrawCensus.groups_of) besides the trees and their shadows,
## the small ones together: the parts, the case's name.
const HIDDEN := [[["chunks: ground"], "ground"], [["chunks: grass", "chunks: bushes"], "grass and bushes"],
	[["animals", "player", "effects"], "animals, player and effects"]]
## How long the walk through new land lasts (ms) and the longest wait after it for the screen to be whole.
const WALK_MS := 30000
## Tops dug in the dig cases (Benchmark._dig), one every MEASURE_MS / DIGS.
const DIGS := 10
## In the case of the thing in hand switched (`switch`, _fire_cases): ms between two switches; the windows' steps too.
const SWITCH_MS := 500
## The windows' cases (optimization row 18): one step each SWITCH_MS (Benchmark._window_step) through WINDOW_ROUNDS
## rounds of WINDOW_STEPS: the bag opened, a thing into it, closed, the settings opened, their six sections, closed,
## «Книга знаний» opened, its animals' tab, closed.
const WINDOW_STEPS := 14
const WINDOW_ROUNDS := 2
const WINDOW_SECTIONS := ["controls", "interface", "graphics", "sound", "other", "game"]
const WHOLE_MOST_MS := 20000
## How long the forest fire's flames, sparks and smoke take to die out after its case (ms): its smoke lives 3.5 s
## (effects_wildfire.gd `_smoke`), and the next case would time what is left of it.
const FIRE_FADES_MS := 4000
## How long a case settles before it is timed (a new hour: the sun's rays laid out again),
## and how long it is timed (ms of the clock).
const SETTLE_MS := 1000
const MEASURE_MS := 2000
## The base is timed again before a case once this many were set against it since it was last timed (the device
## heating up as it runs: the Huawei's base fell from 19 to 11 fps over a long run, 2026-12-11).
const AGAIN_AFTER := 8
## What the novelties' run holds on besides the things in their rows, against their day: [name, the parts of the lot, each
## [name, what it changes]]. The parts of a lot are held all at once; only where that tells (Benchmark._tells) is each timed by
## itself (split_of). A feature thread whose thing may cost a frame in a way the rows do not show (an effect, a mark, a beast)
## adds its part to the lot it goes with, one that needs another weather or hour than the lot's a lot of its own; what told
## nothing over a few device runs stays in its lot, as it takes no time there.
const NOVELTIES := [
	# On every pixel of the screen: the grade's extra taps, the passes of the tilt shift, the picture blurred by spores and by
	# a storm (CameraRig.held), the glass wet and frozen (AirEffects.held), a flash of heat lightning, the dive.
	["screen effects held", [["aberration and soft glow", {"values": {"chroma": true, "soft_glow": 2}}],
		["tilt shift", {"values": {"tilt_shift": 2}}],
		["spores in the eyes", {"view_held": {"spores": 1.0}}],
		["a storm's blur", {"view_held": {"storm": 1.0}}],
		["rain on the glass", {"held": {"drops": 1.0}}],
		["frost on the glass", {"held": {"frost": 1.0}}],
		["heat lightning", {"heat": true}],
		["under the water", {"dive": true}]]],
	# In the air: flakes and drops worked out by their shaders (Snowfall, NearFall, NearAir, BlownSnow), the front of a downpour
	# (RainWall), dust devils (WhirlAir), kites with their cords in a storm.
	["falls and the air held", [["snowfall in depth", {"snow_deep": true}],
		["rain, hail, sand and ash in depth", {"fall_deep": true}],
		["flakes before the lens", {"near": true}],
		["ground blizzard", {"blown": true}],
		["diamond dust", {"dust": 1.0}],
		["whirls of dust and leaves", {"whirls": true}],
		["front of a downpour", {"wall": true}],
		["8 kites in a storm", {"weather": "storm", "kites": 8}]]],
	# On the ground: hoarfrost and dew (Sky), ash (AshFall), hail lying, the steam after rain and of a hot spring (HotSprings), the border of the peaceful
	# circle, a waterfall's rainbow, an eclipse's crescents (EclipseSuns), the trails a hunter reads, drawings in chalk
	# (DrawingsView), a whale (WhaleView).
	["what lies on the ground held", [["hoarfrost", {"hoar": 1.0}],
		["dew", {"dew": 1.0}],
		["ash falling and lying", {"ash": true}],
		["hail lying on the ground", {"weather": "hail", "ground": {"hail_lies": 1.0}}],
		["steam after rain", {"land_steam": true}],
		["hot spring's steam", {"spring_steam": true}],
		["peaceful circle's border", {"peace": true}],
		["a waterfall's rainbow", {"fall_bow": true}],
		["crescents of an eclipse", {"eclipse": 0.7}],
		["trails of 12 beasts", {"trails": 12}],
		["a square drawn over in chalk", {"drawn": true}],
		["a whale going by", {"whale": true}]]],
	# The marks over the world and a fight: the pins and the glow of the storages found, the lock and a quarry's edge, the arcs,
	# stars and sparks of blows.
	["marks and a fight held", [["storages found glow", {"glow": true}],
		["lock on the action button", {"lock": true}],
		["a fight's effects", {"fight": true}]]],
	# The beasts (BenchFlock): a yard of every kept kind, wild ones of every kind, and the dearest by itself.
	["24 beasts of the yard", [["24 beasts of the yard", {"flock": 24, "flock_of": "yard"}]]],
	["24 wild beasts", [["24 wild beasts", {"flock": 24, "flock_of": "wild"}]]],
	["12 donkeys with laden carts", [["12 donkeys with laden carts", {"flock": 12, "flock_gives": ["packs", "draws"]}]]],
	# A gem card over the whole screen (CardViewer), its shader walking a ray through the relief at every pixel, the world's
	# picture standing still behind it, as on a server.
	["a gem card on the screen", [["a gem card on the screen", {"card": true, "server": true}]]]]
## The same at night, against the novelties' night: the northern lights, a crater's fires, fire arrows, a meteorite, the light and
## the sparks after a death, sky lanterns with the light under them, the player's shadows from the fires near drawn every frame.
const NOVELTIES_NIGHT := [["lights of the night held", [["northern lights", {"held": {"aurora": 1.0}}],
		["crater's fires", {"crater": true}],
		["fire arrows", {"burning_shots": true}],
		["a meteorite comes down", {"meteor": true}],
		["light and sparks after a death", {"way_back": true}],
		["24 sky lanterns", {"lanterns": 24}],
		["shadows drawn every frame, as for one walking", {"follow": true}]]]]
## How far round the player the novelties left out are looked for (world units): the clearing and a little more.
const NOVELTIES_REACH := 24.0
## How far out of the peaceful circle laid for its case the player stands, in cells.
const PEACE_OUT := 4.0
## What «Другое» counts a run at (ms, a phone's): the way into the benchmark's world, in the forest, and back,
## a case (settling and timing), a change of the hour or of the shaders (longer settling), a trip to a place.
const START_EST_MS := 30000
const CASE_EST_MS := 3700
const SLOW_EST_MS := 1500
const TRIP_EST_MS := 20000

var game
## For tests: the cases run where the player stands, no trip; only the cases named (`only`, all when empty).
var stay := false
var only: Array = []
## The run may change the time of day and the weather (Settings.may_cheat).
var _cheats := false
## What the report says before its cases (a case left out, the run stopped).
var _notes: Array = []
## The kinds turned on in «Другое» (KINDS), the graphics at first; and those of the run under way or the last one,
## kept over the restarts of the scene (to the benchmark's world and back), so static.
static var picked: Array = ["graphics"]
static var _kinds: Array = ["graphics"]


## The run under way, or asked for, is a short check (SHORT).
static func _quick() -> bool:
	return short_of(_kinds) != ""


## The short check among `kinds`, "" where there is none.
static func short_of(kinds: Array) -> String:
	for c: Array in SHORT:
		if c[0] in kinds:
			return c[0]
	return ""


## The cases of a run of the kinds `_kinds`: their own cases in the order of the whole run (_all), the anchors they
## are set against (_needed), the base timed again every AGAIN_AFTER cases set against it (_with_agains).
func _plan() -> Array:
	var all := _all()
	var keep := _needed(all, _kinds)
	var out := []
	for i in all.size():
		if keep[i]:
			out.append(all[i])
	if not _cheats:
		_notes.append("No cheats here (a server without them): without the time of day and the weather.")
	return _filtered(_with_agains(out, Quick.AGAIN_AFTER if _quick() else AGAIN_AFTER))


## The place of the cases of the forest: where the player stands in the tests.
func _here() -> String:
	return "here" if stay else "forest"


## Every case of every kind in the order a run times them, each of one kind ("of"; "" for the base, which every run times):
## the forest by day, its morning, evening and night (the torch in hand there last), the walk away from it, the cave, then the
## town, the novelties, the lake by day and at night, the campfire at night, the ears.
## Where the player stands (`stay`): the forest's cases alone, without the torch.
func _all() -> Array:
	var s = game.settings
	var v: Dictionary = s.values
	var here := _here()
	var own: int = v.shadow_quality
	var out := [_case("", "places", "%s, day" % here, here, {"base": true})]
	out.append(_case("graphics", "hidden", "trees", here, {"hide": ["chunks: trees"], "quick": true}))
	if own > 0:
		out.append(_case("graphics", "hidden", "tree shadows", here, {"hide": ["chunks: tree shadows"], "quick": true, "spare": 2}))
	for h: Array in HIDDEN:
		out.append(_case("graphics", "hidden", h[1], here, {"hide": h[0]}))
	out.append(_case("graphics", "hidden", "interface", here, {"hud": false}))
	# The pause menu over the paused game, the world behind not drawn once its blur is whole (Hud.world_covered).
	out.append(_case("graphics", "menu", "pause menu", here, {"menu": true, "quick": true}))
	# The presets but the one the game comes with, which the base is.
	for i in PRESETS.size() - 1:
		out.append(_case("graphics", "graphics", "preset %s" % PRESETS[i], here, {"values": s.QUALITIES[i]}))
	# A smaller pixel reaches farther: the world is built out to it first, so it does not go by turns.
	for step: int in [1, -1]:
		var i: int = v.pixel_scale + step
		if i >= 0 and i < s.PIXEL_SIZES.size():
			out.append(_case("graphics", "graphics", "pixel ×%s" % str(s.PIXEL_SIZES[i]), here,
				{"values": {"pixel_scale": i}, "at_once": step < 0}))
	# A browser shows its frames at the screen's rate whatever the game asks.
	if not OS.has_feature("web"):
		out.append(_case("graphics", "drawing", "vsync off", here, {"vsync": false}))
	out.append_array(_of("shadows", _shadow_cases(here, "%s, day" % here, BASE_HOUR, {}, [own])))
	if _cheats:
		for w: String in WEATHERS:
			out.append(_case("weather", "weather", w.replace("_", " "), here, {"weather": w}))
		# A forest fire at its most round the player (Cheats «wildfire»): its flames, sparks, smoke and light.
		out.append(_case("weather", "weather", "forest fire", here, {"wildfire": true}))
	out.append(_case("world", "world", "far chunks built again", here, {"rebuild": true}))
	# Saves as while playing, the next begun once one ends, into a folder of their own (SaveGame.bench_start: the chunks
	# round the player and the map's region under them changed each time).
	out.append(_case("world", "save", "autosave", here, {"autosave": true, "ref": "first", "quick": true, "spare": 1}))
	# The windows opened one after another (the bag grown to one of every thing where the playtest switches are allowed,
	# a thing arriving in it, the settings and each section, «Книга знаний»).
	out.append(_case("world", "windows", "windows opened", here, {"windows": true}))
	# The quick check's: one round of them, each made in it, the bag as a player has it (growing it takes a phone long).
	out.append(_case(Quick.KIND, "windows", "windows opened, the bag as it is", here,
		{"windows": true, "as_is": true, "ms": WINDOW_STEPS * SWITCH_MS}))
	# The map over the whole screen (MapView).
	out.append(_case("world", "windows", "map open", here, {"map_open": true}))
	# The world turned by the turn buttons and the camera put back, as tapped (a phone's browser stood 50-90 ms after
	# each turn button let go, 2026-12-15).
	out.append(_case("world", "camera", "world turned and the camera put back", here, {"turning": true, "quick": true, "spare": 2}))
	# Tops dug one after another beside the wood (the world's own, single player), their columns built again as an edit.
	if game.get("host") != null:
		out.append(_case("world", "world", "dig %d tops" % DIGS, here, {"dig": true, "quick": true, "spare": 1}))
	if _cheats:
		for h: Array in OTHER_HOURS:
			out.append(_case("weather", "places", "%s, %s" % [here, h[0]], here, {"hour": h[1]}))
		out.append(_case("weather", "places", "%s, night" % here, here, {"hour": 0.0, "anchor": true}))
		if not stay:
			# A torch in hand at night, away from fires (the user's ask 2026-12-10: a torch's light and its real shadow,
			# the nearest light's, from everything round), set against the night there; each other step with it.
			var torch := "%s, night, torch in hand" % here
			out.append(_case("weather", "places", torch, here, {"hour": 0.0, "hold": HELD_LIGHT, "anchor": true}))
			out.append_array(_of("shadows", _shadow_cases(here, torch, 0.0, {"hold": HELD_LIGHT}, [own])))
	# By day, from the forest, last there: it leaves the place.
	out.append(_case("world", "world", "walk %d s through new land" % (WALK_MS / 1000), here, {"walk": true}))
	if stay:
		return out
	out.append_array(Quick.cases(here, s, _cheats, HELD_LIGHT))
	# Under the ground, by the light of a torch: the layers over it cut away, its walls, its dark; then its beasts.
	out.append(_case("world", "places", "cave, torch in hand", "cave", {"hold": HELD_LIGHT, "ref": "first", "anchor": true}))
	out.append(_case("world", "places", "cave, 12 of its beasts", "cave", {"hold": HELD_LIGHT, "flock": 12, "flock_of": "cave"}))
	# The town of the benchmark's world (BenchLand: 96 things in rows in a clearing), set against the forest's day.
	out.append(_case("graphics", "places", "town, day", "town", {"ref": "first", "anchor": true}))
	out.append_array(_novelty_cases())
	out.append(_case("water", "places", "water, day", "water", {"ref": "first", "anchor": true}))
	out.append(_case("water", "water", "water hidden", "water", {"hide": Quick.WATER}))
	for i in 3:
		if i != v.water_fx:
			out.append(_case("water", "water", "water effects %s" % ["off", "rings and glints", "with reflections"][i],
				"water", {"values": {"water_fx": i}}))
	if not _cheats:
		return out
	# The lake's shore at night, whose line names what burns there (_night_water).
	out.append(_case("water", "places", "water, night", "water", {"hour": 0.0, "anchor": true, "night_water": true}))
	out.append(_case("water", "water_night", "water hidden at night", "water", {"hour": 0.0, "hide": Quick.WATER}))
	out.append(_case("water", "water_night", "all small lights hidden", "water", {"hour": 0.0, "hide": ["light: fires and torches"]}))
	# By the campfire (a lantern and a torch set down by it) at night, set against the forest's day; a campfire in a
	# field of ears, in thick grass (the user's ask 2026-12-10), the same.
	out.append(_case("shadows", "places", "fire, night", "fire", {"hour": 0.0, "ref": "first", "anchor": true}))
	out.append_array(_of("shadows", _shadow_cases("fire", "fire, night", 0.0, {}, [own])))
	out.append_array(_of("shadows", _fire_cases("fire")))
	out.append(_case("shadows", "places", "fire in ears, night", "field", {"hour": 0.0, "ref": "first", "anchor": true}))
	var lower := range(PLANTS_CAST_FROM)
	lower.append(own)
	out.append_array(_of("shadows", _shadow_cases("field", "fire in ears, night", 0.0, {}, lower)))
	return out


## The run «Новинки»: the novelties by day set against the forest's day; all of them left out against it, and only where that
## frees time each half of them, and so on down to the thing that costs (split_of); the lots held on there (NOVELTIES); then
## at night (their lights lit) against their day, the lights left out together the same way, with what is held there
## (NOVELTIES_NIGHT). The weather and the hour only where the playtest switches allow them.
func _novelty_cases() -> Array:
	var ids := []
	for t: Array in BenchLand.things_of("novelties"):
		if not t[0] in ids:
			ids.append(t[0])
	var out := [_case("new", "places", "novelties, day", "novelties", {"ref": "first", "anchor": true})]
	if ids.is_empty():
		return out
	out.append(_without("novelties, day", ids))
	if not _cheats:
		return out
	for lot: Array in NOVELTIES:
		out.append(_held("novelties, day", lot))
	out.append(_case("new", "places", "novelties, night", "novelties", {"hour": 0.0, "anchor": true}))
	var lights := ids.filter(func(id: String) -> bool: return float(Items.get_item(id).get("light", 0.0)) > 0.0)
	if not lights.is_empty():
		out.append(_without("novelties, night", lights, {"hour": 0.0}))
	for lot: Array in NOVELTIES_NIGHT:
		out.append(_held("novelties, night", lot, {"hour": 0.0}))
	return out


## The case of the things `ids` left out of the rows, `at` their day or their night.
static func _without(at: String, ids: Array, more := {}) -> Dictionary:
	var name: String = ids[0] if ids.size() == 1 else "%d things, %s to %s," % [ids.size(), ids[0], ids[-1]]
	return _case("new", "novelties", "%s: %s left out" % [at, name], "novelties", {"leave_out": ids, "at": at}.merged(more))


## The case of the lot `lot` (NOVELTIES) held on, all its parts at once.
static func _held(at: String, lot: Array, more := {}) -> Dictionary:
	var c := _case("new", "novelties", "%s: %s" % [at, lot[0]], "novelties", {"at": at}.merged(more))
	for part: Array in lot[1]:
		for k: String in part[1]:
			# Two parts of the same kind (`held`, `values`) go into one.
			c[k] = c[k].merged(part[1][k]) if c.get(k) is Dictionary else part[1][k]
	if lot[1].size() > 1:
		c.parts = lot[1]
	return c


## The cases that part case `c` once it told something: the two halves of the things it left out, or each of the parts it held
## on by itself; none where it is of one thing.
static func split_of(c: Dictionary) -> Array:
	var more := {"hour": c.hour} if c.has("hour") else {}
	if c.has("parts"):
		return c.parts.map(func(part: Array) -> Dictionary: return _held(c.at, [part[0], [part]], more))
	var ids: Array = c.leave_out if c.has("at") and c.has("leave_out") else []
	if ids.size() < 2:
		return []
	var half := ceili(ids.size() / 2.0)
	return [_without(c.at, ids.slice(0, half), more), _without(c.at, ids.slice(half), more)]


## A case of kind `of`, group `group`, named `name`, at `place`, with what `more` sets.
static func _case(of: String, group: String, name: String, place: String, more := {}) -> Dictionary:
	var c := {"of": of, "group": group, "name": name, "place": place}
	c.merge(more)
	return c


## Cases `list` made kind `of`'s.
static func _of(of: String, list: Array) -> Array:
	for c: Dictionary in list:
		c.of = of
	return list


## Which cases of `all` a run of `kinds` times: those of its kinds and the shared ones ("of" ""; the quick check's also those
## marked `quick`), and back along the chain the anchor each is set against: the case with "anchor" or "base" timed last
## before it, the one its "ref_name" names, the base for "ref" "first"; the world's building is set against none.
static func _needed(all: Array, kinds: Array) -> Array:
	var keep := []
	var against := []
	var anchor := -1
	var base := -1
	for i in all.size():
		var c: Dictionary = all[i]
		keep.append(c.of == "" or c.of in kinds or Quick.KIND in kinds and c.get("quick", false))
		var at := anchor
		if c.group == "world":
			at = -1
		elif c.get("ref", "") == "first":
			at = base
		elif c.has("ref_name"):
			for j in i:
				if all[j].name == c.ref_name:
					at = j
		against.append(at)
		if c.get("base", false):
			base = i
		if c.get("base", false) or c.get("anchor", false):
			anchor = i
	for i in range(all.size() - 1, -1, -1):
		if keep[i] and against[i] >= 0:
			keep[against[i]] = true
	return keep


## Cases `list` with the base timed again (group «base», at its place by day) before a case set against it once
## `after` cases were since it was last timed: what changes as the run goes on is not taken for a case's.
func _with_agains(list: Array, after := AGAIN_AFTER) -> Array:
	var out := []
	var since := 0
	var at_base := false
	for c: Dictionary in list:
		var against: bool = at_base and c.group != "world" and c.get("ref", "") != "first" and not c.has("ref_name")
		if against:
			since += 1
			if since > after:
				var here := _here()
				var before: String = c.name.trim_prefix("%s, day: " % here)
				out.append(_case("", "base", "%s, day, again before %s" % [here, before], here, {"anchor": true, "spare": 2}))
				since = 1
		out.append(c)
		if c.get("base", false):
			at_base = true
			since = 0
		elif c.get("anchor", false) and c.group != "base":
			at_base = false
	return out


## How many cases a run of `kinds` times and about how long it takes on a phone, in whole minutes (the EST_MS
## above: «Другое» says it under the switches).
func estimate(kinds: Array) -> Array:
	var was := [_kinds, _notes, _cheats]
	_kinds = kinds
	_notes = []
	_cheats = game.settings.may_cheat()
	# With the settings the run plays with, not the player's.
	var own: Dictionary = game.settings.values
	game.settings.values = BenchSettings.values_of(game.settings)
	var plan := _plan()
	game.settings.values = own
	_kinds = was[0]
	_notes = was[1]
	_cheats = was[2]
	if short_of(kinds) != "":
		return [plan.size(), ceili(Quick.run_ms(plan) / 60000.0)]
	return [plan.size(), ceili((START_EST_MS + _cases_ms(plan, _here())) / 60000.0)]


## About how long the cases `plan` of a detailed run take a phone (ms), from the place `place` by day.
func _cases_ms(plan: Array, place: String) -> int:
	var ms := 0
	var hour := BASE_HOUR
	for c: Dictionary in plan:
		ms += CASE_EST_MS
		if c.place != place:
			ms += TRIP_EST_MS
			place = c.place
		var at: float = c.get("hour", BASE_HOUR)
		if at != hour or c.has("wildfire"):
			ms += SLOW_EST_MS
		if c.has("wildfire"):
			ms += FIRE_FADES_MS
		hour = at
		if c.get("walk", false):
			ms += WALK_MS
		if c.get("windows", false):
			ms += WINDOW_ROUNDS * WINDOW_STEPS * SWITCH_MS
		if Quick.by_turns(c):
			ms += Quick.turns_of(c) * Quick.TURN_MS - MEASURE_MS
	return ms


## The cases of `out` that `only` names (all when it is empty).
func _filtered(out: Array) -> Array:
	if not only.is_empty():
		out = out.filter(func(c: Dictionary) -> bool: return c.name in only)
	return out


## Each step of «Качество теней» but those of `skip` at `place` (named `at`), at `hour`, with what `more` adds to each
## case, set against the case timed last before them there (its anchor).
func _shadow_cases(place: String, at: String, hour: float, more: Dictionary, skip: Array) -> Array:
	var out := []
	for i in SHADOW_LEVELS.size():
		if not i in skip:
			var c := {"group": "shadows", "name": "%s: shadows %s" % [at, SHADOW_LEVELS[i]], "place": place,
				"hour": hour, "values": {"shadow_quality": i}}
			c.merge(more)
			out.append(c)
	return out


## By the campfire (`place`) at night, set against the night there: only the nearest light's real shadow (`one_shadow`); those
## the player stands in drawn again every frame, as for one walking (`follow`, ShadowRefresh); a figure walking round the
## player (BenchWalker); a torch put in the hand and taken out of it every SWITCH_MS (`switch`: the stops of a switch).
static func _fire_cases(place: String) -> Array:
	return [["the nearest light's real shadow alone", {"one_shadow": true}],
		["shadows drawn every frame, as for one walking", {"follow": true}], ["a figure walking round", {"walker": true}],
		["torch in hand switched", {"switch": HELD_LIGHT}]].map(func(k: Array) -> Dictionary:
			return {"group": "shadows", "name": "%s, night: %s" % [place, k[0]], "place": place, "hour": 0.0}.merged(k[1]))
