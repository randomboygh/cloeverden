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
## - general: in the forest, the trees and their shadows hidden, the pause menu open, the sun's shadows the other way, the drawing (the
##   stencil marks, the trees' shaders, BenchShaders; vsync), rain and fog, the light preset, a pixel one step larger,
##   the night and a torch in hand there;
## - shadows: the other steps of «Качество теней» in the forest by day and with the torch at night, by the campfire
##   at night (its kept shadows, the player's drawn every frame, a torch switched in hand, _fire_cases) and in the ears by a
##   fire (the user's asks 2026-12-10/11);
## - graphics: the sun's shadow map, the switches that show in a forest by day, a few parts of the picture hidden
##   (the small ones together), the other presets and a pixel one step smaller;
## - weather: the heavier weathers, a forest fire at its most round the player, the morning and the evening;
## - water: the lake by day with the other steps of its effects, and at night with what may cost there turned off one at
##   a time (optimization queue row 1);
## - world: the far chunks built again, the server inside the game stepped every frame as before (optimization
##   row 22), saves while playing (by a worker thread and, where there
##   are threads, a step a frame), the windows opened and built whole as before (optimization row 18), the world turned by
##   the turn buttons and the camera put back, a walk through new land (and
##   one at the base budget where the frame's room raises it; where worker threads build the chunks, the far chunks
##   and a walk without them);
## - new: the latest things of the game in rows in a clearing (BenchLand `novelties`: hives with their bees, a wind
##   chime, a greenhouse, lanterns, rugs…) by day, in a storm's wind, at night with their lights and under the
##   northern lights (the user's ask 2026-12-17: a run kept up to date with what may cost a frame; NOVELTIES).
## Every run times the world built on arriving in the forest and the base there (the forest by day). Each case is a
## Dictionary: of, group (of the report, Benchmark.GROUPS), name, place, and what it changes from the base (see
## Benchmark._apply).
## The short checks (SHORT, the user's ask 2026-12-29: the long detailed runs apart from the small ones for a task or to follow
## the versions) go one at a time, not with the kinds: the quick check (BenchQuick), the cases marked `quick` here and its own,
## which stays as it is so that versions are set side by side; and those made for a question of the day, taken out once it is settled (none now).

const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const BenchLand := preload("res://src/shared/world/bench_land.gd")
const Items := preload("res://src/shared/content/items.gd")
const Quick := preload("res://src/client/ui/bench/bench_quick.gd")
const BenchSettings := preload("res://src/client/ui/bench/bench_settings.gd")

## The kinds of runs, in the order «Другое» offers them, and their names there.
const KINDS := ["general", "shadows", "graphics", "weather", "water", "world", "new"]
const KIND_NAMES := ["[benchmark_general]", "[benchmark_shadows]", "[benchmark_graphics]", "[benchmark_weather]",
	"[benchmark_water]", "[benchmark_world]", "[benchmark_new]"]
## What each kind times, said under its switch.
const KIND_NOTES := ["[benchmark_general_note]", "[benchmark_shadows_note]", "[benchmark_graphics_note]",
	"[benchmark_weather_note]", "[benchmark_water_note]", "[benchmark_world_note]", "[benchmark_new_note]"]
## The short checks, in the order «Другое» offers them: kind, name, what it times. A question settled takes its check out.
const SHORT := [[Quick.KIND, "[benchmark_quick]", "[benchmark_quick_note]"]]
## The base is noon; the other hours tried in the forest: name, hour.
const BASE_HOUR := 12.0
const OTHER_HOURS := [["morning", 7.0], ["evening", 19.0]]
## The weathers tried (Clock.WEATHERS ids); clear is the base. The general run's, and the heavier ones of «Погода»
## (cloudy and hail, like a lighter rain, left out).
const GENERAL_WEATHERS := ["rain", "fog"]
const MORE_WEATHERS := ["downpour", "storm", "snow", "blizzard", "dense_fog"]
const BASE_WEATHER := "clear"
## The graphics switches turned the other way one at a time in a forest by day, clear: the setting, its name. The
## others act only in rain, fog, the morning or by a fire (drops, ground fog, heat, breath, the weather's effects) or
## were measured already (light trees, ~7 ms on the Huawei, kept on, 2026-12-11).
const SWITCHES := [["sun_rays", "sun rays"], ["edge_mist", "haze at the edge"]]
## The steps of «Качество теней» (Settings `shadow_quality`) by name.
const SHADOW_LEVELS := ["off", "low", "medium", "high", "very high"]
## The steps from which the plants cast from a fire (the ears' cases: the lower steps are the campfire's).
const PLANTS_CAST_FROM := 3
## The light a case of a torch in hand holds (`hold`), put in the bag for nothing when it has none.
const HELD_LIGHT := "tools:torch"
## The first step of «Качество теней» with a light's real shadow kept between its redraws (medium), and the step
## the kept shadows' case is timed at when the player's own has none (high: ShadowRefresh).
const KEPT_FROM := 2
const KEPT_AT := 3
## The quality presets (Settings.QUALITIES, from the lightest).
const PRESETS := ["low", "medium", "high"]
## The parts of the picture «Графика» hides (RenderToggles' names, DrawCensus.groups_of), the small ones together
## (each changed nothing on the Huawei): the parts, the case's name. The general run hides the trees and their shadows
## (the trees were most of a weak phone's drawing, 2026-12-11).
const HIDDEN := [[["chunks: ground"], "ground"], [["chunks: grass", "chunks: bushes"], "grass and bushes"],
	[["chunks: crowns", "chunks: crown shadows"], "crowns' node"], [["animals", "player", "effects"],
		"animals, player and effects"]]
## What the water at night may cost, hidden one at a time at the lake at night (_water_night_cases): the part
## (RenderToggles), the case's name.
const WATER_NIGHT_HIDDEN := [["chunks: water", "water hidden"], ["effects: sun path on water", "moon's path on water hidden"],
	["effects: glows", "mushroom lights hidden"], ["effects: lit", "light cells' lights hidden"],
	["light: fires and torches", "all small lights hidden"], ["light: sun and moon", "moonlight hidden"],
	["effects: wisps", "wisps hidden"], ["effects: reflections in water", "reflections hidden"],
	["effects: lights glittering on water", "glints hidden"], ["effects: waves on water", "waves hidden"],
	["effects: steam over water", "steam hidden"], ["effects: rings and splashes", "rings hidden"],
	["environment: fog", "sky fog hidden"], ["environment: glow", "glow hidden"]]
## The cases that draw with the shaders changed (BenchShaders.recode): the change, the case's name.
const RECODES := [["stencil", "stencil marks off"], ["alpha_late", "trees' alpha late"]]
## ...and in the graphics' run, by the stencil case: the trees' marks alone off, their crowns' alone, their wood's
## alone, and the same shaders built again unchanged, the control (the Huawei's Mali gained 10.6 ms without the marks
## where the APK was to show nothing, 2026-12-13, optimization row 13).
const MORE_RECODES := [["stencil_trees", "stencil marks off: the trees' only"],
	["stencil_crowns", "stencil marks off: the crowns' only"], ["stencil_wood", "stencil marks off: the wood's only"],
	["same", "shaders rebuilt unchanged"]]
## The case that draws every crown as the export laid it before SHADERS-3B (TreeVolumes.set_crowns_before: its cards in
## no order, its leaf clumps' cards their whole modules): what the layout saves on the device.
const CROWNS_BEFORE := "crowns laid out as before"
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
## The base is timed again before a case once this many were set against it since it was last timed (the device
## heating up as it runs: the Huawei's base fell from 19 to 11 fps over a long run, 2026-12-11).
const AGAIN_AFTER := 8
## The novelties' cases besides their day (set against the forest's day) and night (against their day): [name, what
## the case changes]. A feature thread whose thing may cost a frame in a way the day or the night does not show (a
## wind, an effect held) adds its case here; one that told nothing over a few device runs leaves.
const NOVELTIES := [["novelties, day: storm's wind", {"weather": "storm"}],
	["novelties, day: photo mode's noir filter", {"photo_filter": "[photo_filter_noir]"}],
	["novelties, day: LCD look", {"look": 4}],
	["novelties, day: ink drawing", {"look": 6}],
	["novelties, day: hoarfrost held", {"hoar": 1.0}],
	# A morning's dew held (Sky.dew_pin): the drops on every blade, the webs, the glints.
	["novelties, day: dew held", {"dew": 1.0}],
	["novelties, day: diamond dust held", {"dust": 1.0}],
	# A ground blizzard held (BlownSnow.held): the trickles' ways laid one after another, their ribbons drawn over the ground.
	["novelties, day: ground blizzard held", {"blown": true}],
	# A fight held on (FightFx.hold): arcs, stars and sparks one after another, the camera backed off (a larger image).
	["novelties, day: a fight's effects held", {"fight": true}],
	# A snowfall held (Snowfall.held): a few thousand flakes worked out by their shader, the big soft ones before the lens.
	["novelties, day: snowfall in depth held", {"snow_deep": true}],
	# The rain, the hail, the sand and the ash before the viewer all held at once (NearFall.held).
	["novelties, day: rain, hail, sand and ash in depth held", {"fall_deep": true}],
	# The border of the peaceful circle round a server's start (PeaceView) on the ground by the player and on the maps.
	["novelties, day: peaceful circle's border", {"peace": true}],
	# «Хроматические аберрации» and «Мягкое свечение» strong: 2 + 8 more taps of the picture in the grade, every pixel.
	["novelties, day: aberration and soft glow", {"values": {"chroma": true, "soft_glow": 2}}],
	# «Тилт-шифт» strong: two passes over the small picture and a filtered scaling up, on every pixel of the screen.
	["novelties, day: tilt shift", {"values": {"tilt_shift": 2}}],
	# A puffball's spores in the eyes (CameraRig.held): the picture swims and blurs, on every pixel of the screen.
	["novelties, day: spores in the eyes held", {"view_held": {"spores": 1.0}}],
	# The moon going over the sun (Clock.eclipse_pin): its crescents in the shade of the trees (EclipseSuns), looked for anew
	# as the view moves.
	["novelties, day: crescents of an eclipse", {"eclipse": 0.7}],
	# A storm at its hardest gust (CameraRig.blur_by_storm): the edges blurred, on every pixel of the screen.
	["novelties, day: a storm's blur held", {"view_held": {"storm": 1.0}}],
	# The screen's glass (AirEffects.held): misted by rain with drops running over it, and frozen over, both blurred at the
	# edges and drawn a pixel of the screen at a time.
	["novelties, day: rain on the glass held", {"held": {"drops": 1.0}}],
	["novelties, day: frost on the glass held", {"held": {"frost": 1.0}}],
	# Under the water (DiveView.held): the shafts, the blue and the bubbles over the whole picture, the water's net of light.
	["novelties, day: under the water held", {"dive": true}],
	# A thick fog parted behind one who runs round the player without end (FogWays.held): the map stamped and sent as at a
	# run, looked up at every point of the ground.
	["novelties, day: thick fog parted", {"weather": "dense_fog", "fog_ways": true}],
	# Ash falling and lying as thick as by a volcano (AshFall.held): the flakes in the air, the dust on every column.
	["novelties, day: ash falling and lying", {"ash": true}],
	# Blurred flakes flying past the lens (NearAir.held), as many at once as there may be: large see-through pictures.
	["novelties, day: flakes before the lens held", {"near": true}],
	# The front of a downpour crossing the view again and again (RainWall.held): a see-through rectangle over all of it.
	["novelties, day: front of a downpour held", {"weather": "downpour", "wall": true}],
	# The steam after a summer rain held (Steam.held): see-through veils on the edges and over the open ground.
	["novelties, day: steam after rain held", {"land_steam": true}],
	# The steam of a hot spring (HotSprings.held): some forty see-through veils one over another.
	["novelties, day: hot spring's steam held", {"spring_steam": true}],
	# A flash of heat lightning held at the picture's edge (HeatFlashes.held): worked out in the grade at every pixel.
	["novelties, day: heat lightning held", {"heat": true}],
	# Hail lying on the ground, the roofs and the stones, falling and hopping still (HailGround).
	["novelties, day: hail lying on the ground", {"weather": "hail", "ground": {"hail_lies": 1.0}}],
	# A yard of hens, of sheep, of cows, of billy goats, of horses (BenchFlock): the animals drawn, their marks, the yard's rules.
	["novelties, day: a yard of 24 hens", {"flock": 24}],
	["novelties, day: a yard of 24 sheep", {"flock": 24, "flock_gives": ["wool", "bears_days"]}],
	["novelties, day: a yard of 24 cows", {"flock": 24, "flock_gives": ["milk"]}],
	["novelties, day: a yard of 24 billy goats", {"flock": 24, "flock_gives": ["wool", "patient"]}],
	["novelties, day: a yard of 24 saddled horses", {"flock": 24, "flock_gives": ["rides"]}],
	["novelties, day: 12 donkeys with laden carts", {"flock": 12, "flock_gives": ["packs", "draws"]}],
	["novelties, day: 12 tame ravens", {"flock": 12, "flock_gives": ["brings"]}],
	["novelties, day: 12 dogs with their prey", {"flock": 12, "flock_gives": ["guards"]}],
	["novelties, day: 24 pigs", {"flock": 24, "flock_gives": ["roots", "bears_days"]}],
	# The trails a hunter reads (BenchTrails): beasts walking past, the prints and the trodden grass behind each.
	["novelties, day: trails of 12 beasts", {"trails": 12}],
	# Kites flown by several at once (BenchKites): each moved, its cord and tail laid anew every frame.
	["novelties, day: 8 kites in a storm", {"kites": 8}],
	# Dust devils and whirls of leaves held round the player (WhirlAir): two of each, their specks one over another.
	["novelties, day: whirls of dust and leaves held", {"whirls": true}],
	# The rainbow in a waterfall's spray (FallBow) held before the player.
	["novelties, day: a waterfall's rainbow held", {"fall_bow": true}],
	# The contour round the things (VoxelContour): their meshes made without its strips.
	["novelties, day: things without their contour", {"values": {"contour": false}}],
	# The glow round the storages the search in the bag finds (FoundGlow), with their pins: round every model of voxels here.
	["novelties, day: storages found glow", {"glow": true}],
	# The pins telling what the chests hold (ChestMarks): looked for, looked into and drawn, one over each thing here.
	["novelties, day: pins over the chests", {"pins": true}],
	# The lock on the action button (LockMark), its lights running round the button, drawn anew every frame, and the edge of
	# a quarry on the ground (Cursor.show_site).
	["novelties, day: lock on the action button", {"lock": true}],
	# A gem card alive over the whole screen (CardViewer): its shader walks a ray through the relief at every pixel.
	# Over the running world, drawn and not blurred (what the card itself costs); then as in a world of one's own: paused,
	# the world behind it blurred and not drawn (Main._still_behind_menu); then as on a server: the world goes on, its
	# picture stands still (Hud.card_covers).
	["novelties, day: a gem card on the screen", {"card": true}],
	["novelties, day: a gem card on the screen, the game paused", {"card": true, "paused": true}],
	["novelties, day: a gem card on the screen, as on a server", {"card": true, "server": true}],
	# How a gem card is put together (CardMaking): three cards going round, the burst, the new one coming out of it.
	["novelties, day: a gem card put together", {"card": true, "made": true}],
	# A thing of a collection got (FindShows): itself, a whole body, turning in the light before its gem card comes.
	["novelties, day: a find's gem card got", {"card": true, "made": true, "find": true}]]
## How far round the player the novelties left out are looked for (world units): the clearing and a little more.
const NOVELTIES_REACH := 24.0
## How far out of the peaceful circle laid for its case the player stands, in cells.
const PEACE_OUT := 4.0
const NOVELTIES_NIGHT := [["novelties, night: northern lights held", {"hour": 0.0, "held": {"aurora": 1.0}}],
	# The blue fires round a volcano's crater (CraterFires): as many as may burn at once, with their lights.
	["novelties, night: crater's fires held", {"hour": 0.0, "crater": true}],
	# Fire arrows burning on the ground by the player (BurningShots.hold): as many as light the world at once.
	["novelties, night: fire arrows held", {"hour": 0.0, "burning_shots": true}],
	# A meteorite coming down before the player again and again (MeteorView.hold): the stone and its smoke across the whole
	# picture, the shadows running round the trees by its light, the flash and the dust, the hot stone smoking.
	["novelties, night: a meteorite comes down", {"hour": 0.0, "meteor": true}],
	# The first minutes after a death (WayBack): the player's light grown wide, the sparks towards the sack.
	["novelties, night: light and sparks after a death", {"hour": 0.0, "way_back": true}],
	# The player's shadow from the fires near drawn again every frame, as for one walking (ShadowRefresh.follow).
	["novelties, night: shadows drawn every frame, as for one walking", {"hour": 0.0, "follow": true}]]
## What «Другое» counts a run at (ms, a phone's): the start in the benchmark's world and the world built on arriving,
## a case (settling and timing), a change of the hour or of the shaders (longer settling), a trip to a place.
const START_EST_MS := 60000
const CASE_EST_MS := 5000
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
## The kinds turned on in «Другое» (KINDS), the general one at first; and those of the run under way or the last one,
## kept over the restarts of the scene (to the benchmark's world and back), so static.
static var picked: Array = ["general"]
static var _kinds: Array = ["general"]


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
		# A short check arrives nowhere (it comes in where its first cases are), and its walk times the building.
		if keep[i] and not (_quick() and all[i].get("stream", false)):
			out.append(all[i])
	if not _cheats:
		_notes.append("No cheats here (a server without them): without the time of day and the weather.")
	return _filtered(_with_agains(out, Quick.AGAIN_AFTER if _quick() else AGAIN_AFTER))


## The place of the cases of the forest: where the player stands in the tests.
func _here() -> String:
	return "here" if stay else "forest"


## Every case of every kind in the order a run times them, each of one kind ("of"; "" for the world built on arriving
## and the base, which every run times): the forest by day (what tells the most first, then the graphics', the
## shadows', the weather's, the presets and the pixels, the world's), its morning, evening and night (the torch in
## hand there last), the walk away from it, then the lake by day and at night, the campfire at night, the ears.
## Where the player stands (`stay`): the forest's cases alone, without the torch.
func _all() -> Array:
	var s = game.settings
	var v: Dictionary = s.values
	var here := _here()
	var own: int = v.shadow_quality
	# The sun's shadows the other way in the general run: off where the player has them, on (low) where not.
	var other := 0 if own > 0 else 1
	var out := [_case("", "world", "chunks being built", here, {"stream": true}),
		_case("", "places", "%s, day" % here, here, {"base": true})]
	out.append(_case("general", "hidden", "trees", here, {"hide": ["chunks: trees"], "quick": true}))
	if own > 0:
		out.append(_case("general", "hidden", "tree shadows", here, {"hide": ["chunks: tree shadows"], "quick": true, "spare": 2}))
	# The light of no energy always there on Compatibility (Sky.ever_light) put out: what its turn of the engine's loop
	# over the omni lights costs each lit pixel (with it the warm-up builds half the shaders, 2026-12-16). Not in a
	# browser: that other half would be built there for this case alone, one at a time, and the light stays all the same.
	var sky = game.get("sky")
	var ever_light: bool = sky != null and sky.get("ever_light") != null and not OS.has_feature("web")
	if ever_light:
		out.append(_case("graphics", "drawing", "%s, day: light of no energy off" % here, here, {"no_ever_light": true}))
	# The pause menu over the paused game, the world behind not drawn once its blur is whole (Hud.world_covered,
	# optimization row 8), and drawn all the same as before it.
	out.append(_case("general", "menu", "pause menu", here, {"menu": true, "quick": true}))
	out.append(_case("general", "menu", "pause menu, world drawn", here, {"menu": true, "drawn": true}))
	out.append(_case("general", "graphics", "shadows %s" % SHADOW_LEVELS[other], here,
		{"values": {"shadow_quality": other}}))
	for r: Array in RECODES:
		out.append(_case("general", "drawing", r[1], here, {"recode": r[0]}))
	for r: Array in MORE_RECODES:
		out.append(_case("graphics", "drawing", r[1], here, {"recode": r[0]}))
	out.append(_case("general", "drawing", CROWNS_BEFORE, here, {"crowns": true}))
	# The colour grade run on every screen pixel, as before optimization row 20 (SHADERS-5A: now on the small picture,
	# the container only scaling it up, unless an effect needs the screen's own pixels).
	out.append(_case("graphics", "drawing", "grade on every screen pixel, as before", here, {"grade_whole": true}))
	# «Предел FPS → ровно» (optimization row 23, FramePace): the frames held to a divisor of the screen's rate the base
	# reaches; the line tells the share of uneven frames against the base's.
	out.append(_case("graphics", "drawing", "frames held steady", here,
		{"values": {"fps_limit": s.FPS_LIMITS.find(s.STEADY_FPS)}, "pace": true}))
	# A browser shows its frames at the screen's rate whatever the game asks.
	if not OS.has_feature("web"):
		out.append(_case("general", "drawing", "vsync off", here, {"vsync": false}))
	if own > 0:
		for i in s.SHADOW_MAPS.size():
			# On «очень высокое» the smaller maps are drawn at its least (Settings.map_side): not tried.
			if s.map_side(i, own) != s.map_side(s.shadow_map, own):
				out.append(_case("graphics", "graphics", "shadow map %d" % s.SHADOW_MAPS[i], here, {"map": i}))
	for sw: Array in SWITCHES:
		if v.has(sw[0]):
			out.append(_case("graphics", "graphics", "%s %s" % [sw[1], "off" if v[sw[0]] else "on"], here,
				{"values": {sw[0]: not v[sw[0]]}}))
	for h: Array in HIDDEN:
		out.append(_case("graphics", "hidden", h[1], here, {"hide": h[0]}))
	out.append(_case("graphics", "hidden", "interface", here, {"hud": false}))
	out.append_array(_of("shadows", _shadow_cases(here, "%s, day" % here, BASE_HOUR, {}, [own, other])))
	if _cheats:
		for w: String in GENERAL_WEATHERS:
			out.append(_case("general", "weather", w.replace("_", " "), here, {"weather": w}))
		for w: String in MORE_WEATHERS:
			out.append(_case("weather", "weather", w.replace("_", " "), here, {"weather": w}))
		# A forest fire at its most round the player (lightning's, plan/backlog.md 2а.6: the trees and the grass
		# nearest them alight, held as they burn, Cheats «wildfire»), its flames, sparks, smoke and light; a phone's
		# frame with it was not known (2026-12-13).
		out.append(_case("weather", "weather", "forest fire", here, {"wildfire": true}))
	# The sky's slow part (its light, grade, season's tints, the weather's wants) worked out every frame, as before
	# optimization row 21 (CPU-2: now 10 times a second, Sky.SLOW_STEP); the gain shows in the code's part «sky».
	out.append(_case("weather", "code", "sky worked out every frame, as before", here, {"sky_every_frame": true}))
	out.append(_case("general", "graphics", "preset %s" % PRESETS[0], here, {"values": s.QUALITIES[0]}))
	if v.pixel_scale + 1 < s.PIXEL_SIZES.size():
		out.append(_case("general", "graphics", "pixel ×%s" % str(s.PIXEL_SIZES[v.pixel_scale + 1]), here,
			{"values": {"pixel_scale": v.pixel_scale + 1}}))
	for i in range(1, PRESETS.size()):
		out.append(_case("graphics", "graphics", "preset %s" % PRESETS[i], here, {"values": s.QUALITIES[i]}))
	if v.pixel_scale > 0:
		out.append(_case("graphics", "graphics", "pixel ×%s" % str(s.PIXEL_SIZES[v.pixel_scale - 1]), here,
			{"values": {"pixel_scale": v.pixel_scale - 1}}))
	out.append(_case("world", "world", "far chunks built again", here, {"rebuild": true}))
	# The same with every chunk's plants and, on a phone, a zone of 5, as before optimization row 25 (WORLD-7A/B).
	out.append(_case("world", "world", "far chunks built again, every plant and the zone as before", here,
		{"rebuild": true, "as_before": true}))
	# Where the frame's room may raise the far chunks' budget (ChunkStreamer.slack: not headless; phones too since
	# optimization row 12), the same at the base budget, as phones built before.
	var chunks = game.get("chunks")
	var slack_on: bool = chunks != null and chunks.slack.on
	if slack_on:
		out.append(_case("world", "world", "far chunks built again at the base budget", here,
			{"rebuild": true, "base_budget": true}))
	# Where worker threads build the chunks' columns (ChunkWorkers: a PC, the Android app; optimization row 12a), the
	# same in steps on the main thread, as before.
	var threads: bool = chunks != null and chunks.threads
	if threads:
		out.append(_case("world", "world", "far chunks built again without worker threads", here,
			{"rebuild": true, "no_threads": true}))
	# Saves as while playing, the next begun once one ends, into a folder of their own (SaveGame.bench_start: the chunks
	# round the player and the map's region under them changed each time), their files written by a worker thread
	# where there are threads, then a step a frame as the browser saves (optimization row 17 against row 9).
	out.append(_case("world", "save", "autosave", here, {"autosave": true, "ref": "first", "quick": true, "spare": 1}))
	if SaveWriter.can_thread():
		out.append(_case("world", "save", "autosave, without its worker thread", here,
			{"autosave": true, "inline": true, "ref": "first"}))
	# The windows opened one after another (the bag grown to one of every thing where the playtest switches are allowed,
	# a thing arriving in it, the settings and each section, «Книга знаний»), kept as built and shown again in part, then
	# built whole each time, as before optimization row 18 (UIAUDIO-3A, 4A, 5A).
	out.append(_case("world", "windows", "windows opened", here, {"windows": true}))
	out.append(_case("world", "windows", "windows opened, built whole as before", here, {"windows": true, "whole": true}))
	# The quick check's: one round of them, each made in it, the bag as a player has it (growing it takes a phone long).
	out.append(_case(Quick.KIND, "windows", "windows opened, the bag as it is", here,
		{"windows": true, "as_is": true, "ms": WINDOW_STEPS * SWITCH_MS}))
	# The world turned by the turn buttons and the camera put back, as tapped (a phone's browser stood 50-90 ms after
	# each turn button let go, 2026-12-15).
	out.append(_case("world", "camera", "world turned and the camera put back", here, {"turning": true, "quick": true, "spare": 2}))
	if game.get("host") != null:
		# The server inside the game stepped every frame, its animals put where each snapshot says, as before
		# optimization row 22 (CPU-3B: now 20 times a second, the animals gliding between): its parts «server …»
		# (PerfPanel.SERVER_PARTS) and the client's «animals» against the base's.
		out.append(_case("world", "code", "server stepped every frame, as before", here, {"tick_every_frame": true}))
	if _cheats:
		for h: Array in OTHER_HOURS:
			out.append(_case("weather", "places", "%s, %s" % [here, h[0]], here, {"hour": h[1]}))
		out.append(_case("general", "places", "%s, night" % here, here, {"hour": 0.0, "anchor": true}))
		if not stay:
			# A torch in hand at night, away from fires (the user's ask 2026-12-10: a torch's light and its real shadow,
			# the nearest light's, from everything round), set against the night there; each other step with it.
			var torch := "%s, night, torch in hand" % here
			out.append(_case("general", "places", torch, here, {"hour": 0.0, "hold": HELD_LIGHT, "anchor": true}))
			out.append_array(_of("shadows", _shadow_cases(here, torch, 0.0, {"hold": HELD_LIGHT}, [own])))
	# Tops dug one after another beside the wood (the world's own, single player), their columns built again as an edit:
	# only the plants round the change now, then round it and WET_REACH more as before (optimization row 10, WORLD-4A).
	if game.get("host") != null:
		out.append(_case("world", "world", "dig %d tops" % DIGS, here, {"dig": true, "quick": true, "spare": 1}))
		out.append(_case("world", "world", "dig %d tops, old way" % DIGS, here, {"dig": true, "old": true}))
	# By day, from the forest, last there: it leaves the place.
	out.append(_case("world", "world", "walk %d s through new land" % (WALK_MS / 1000), here, {"walk": true}))
	# Then back from the forest the other way (land as new), at the base budget: the walk as phones went before.
	if slack_on:
		out.append(_case("world", "world", "walk %d s through new land, the other way, at the base budget" % (WALK_MS / 1000),
			here, {"walk": true, "back": true, "base_budget": true}))
	# And sideways from the forest (land as new) with the chunks built in steps on the main thread, as before the
	# worker threads (optimization row 12a).
	if threads:
		out.append(_case("world", "world", "walk %d s through new land, sideways, without worker threads" % (WALK_MS / 1000),
			here, {"walk": true, "side": true, "no_threads": true}))
	# And sideways the other way with only the terrain of new chunks made on the main thread, as before the generator's
	# worker (optimization row 12b; single player: a server's world is made on the server).
	var gen = game.get("gen")
	if gen != null and gen.get("threads") == true:
		out.append(_case("world", "world", "walk %d s through new land, sideways back, terrain without its worker thread" % (WALK_MS / 1000),
			here, {"walk": true, "side": true, "back": true, "no_gen_threads": true}))
	if stay:
		return out
	out.append_array(Quick.cases(here, s, _cheats, HELD_LIGHT))
	# The town of the benchmark's world (BenchLand: 96 things in rows in a clearing), set against the forest's day;
	# then its things drawn unmerged, a mesh each, casting themselves, as before optimization row 16 (DRAW-6).
	out.append(_case("graphics", "places", "town, day", "town", {"ref": "first", "anchor": true}))
	out.append(_case("graphics", "drawing", "town, day: things unmerged", "town", {"unmerged": true}))
	out.append_array(_novelty_cases())
	out.append(_case("water", "places", "water, day", "water", {"ref": "first", "anchor": true}))
	for i in 3:
		if i != v.water_fx:
			out.append(_case("water", "water", "water effects %s" % ["off", "rings and glints", "with reflections"][i],
				"water", {"values": {"water_fx": i}}))
	if not _cheats:
		return out
	out.append_array(_of("water", _water_night_cases(v)))
	# By the campfire (a lantern and a torch set down by it) at night, set against the forest's day; a campfire in a
	# field of ears, in thick grass (the user's ask 2026-12-10), the same.
	out.append(_case("shadows", "places", "fire, night", "fire", {"hour": 0.0, "ref": "first", "anchor": true}))
	out.append_array(_of("shadows", _shadow_cases("fire", "fire, night", 0.0, {}, [own])))
	out.append_array(_of("shadows", _fire_cases("fire", own)))
	# The light of no energy put out by the campfire at night (Sky.ever_light, Compatibility): from «высокое» on every
	# light there casts its own shadow, each in a pass of its own, so the things by the fire had no omni light left for
	# the engine's loop in their first pass; with this light they have one, and the loop is in that pass's shader beside
	# the shadowed light's own code. A PC's GTX 1650 drew the campfire's night 21.9 → 28.3 ms on the GPU from v0.5.1379
	# to v0.5.1434, «среднее» and below about +0.7 (2026-12-17).
	if ever_light:
		out.append(_case("shadows", "shadows", "fire, night: light of no energy off", "fire",
			{"hour": 0.0, "no_ever_light": true}))
	# By the campfire at night with a figure walking round the player (BenchWalker): on the layer of what moves
	# (PixelView.LAYER_MOVING, the campfire's cube drawn 10 times a second), then lit by the real shadow as the animals
	# were before optimization row 24 (DRAW-5A: the cube drawn every frame).
	out.append(_case("shadows", "places", "fire, night: a figure walking round", "fire",
		{"hour": 0.0, "walker": true, "anchor": true}))
	out.append(_case("shadows", "shadows", "fire, night: a figure walking round, lit by the real shadow as before", "fire",
		{"hour": 0.0, "walker": true, "moving_lit": true}))
	# By the campfire on a moonless night, the sun put out on Compatibility (Sky.hide_dark), then kept on as before:
	# what the dark sun's pass over everything the fire lights costs (the optimization audit's SHADERS-6, queue row 6).
	out.append(_case("shadows", "places", "fire, moonless night", "fire", {"hour": 0.0, "moon": 0.0, "anchor": true}))
	out.append(_case("shadows", "shadows", "fire, moonless night: dark sun kept", "fire",
		{"hour": 0.0, "moon": 0.0, "keep_dark": true}))
	# By the campfire under a full moon on «среднее»: the moon gives up its shadow while a fire's real one is drawn
	# (Sky.moon_yields, Compatibility, under «высокое»), then keeps it as before: what the moon's pass over everything the fire lights
	# costs (the user's pick 2026-12-13).
	out.append(_case("shadows", "places", "fire, full moon, shadows medium", "fire",
		{"hour": 0.0, "moon": 1.0, "anchor": true, "values": {"shadow_quality": 2}}))
	out.append(_case("shadows", "shadows", "fire, full moon, shadows medium: moon's shadow kept", "fire",
		{"hour": 0.0, "moon": 1.0, "keep_moon_shadow": true, "values": {"shadow_quality": 2}}))
	out.append(_case("shadows", "places", "fire in ears, night", "field", {"hour": 0.0, "ref": "first", "anchor": true}))
	var lower := range(PLANTS_CAST_FROM)
	lower.append(own)
	out.append_array(_of("shadows", _shadow_cases("field", "fire in ears, night", 0.0, {}, lower)))
	return out


## The run «Новинки»: the novelties by day set against the forest's day; all of them left out, then each kind of
## thing left out in turn, against it (the user's ask 2026-12-17: the run finds the one that costs, however many came at
## once); their cases (NOVELTIES); then at night (their lights lit) against their day, each light left out in turn
## against the night, with what is held there (NOVELTIES_NIGHT). The weather and the hour only where the playtest
## switches allow them.
func _novelty_cases() -> Array:
	var ids := []
	for t: Array in BenchLand.things_of("novelties"):
		if not t[0] in ids:
			ids.append(t[0])
	var out := [_case("new", "places", "novelties, day", "novelties", {"ref": "first", "anchor": true})]
	if ids.is_empty():
		return out
	out.append(_case("new", "novelties", "novelties, day: all left out", "novelties", {"leave_out": ids}))
	for id: String in ids:
		out.append(_case("new", "novelties", "novelties, day: %s left out" % id, "novelties", {"leave_out": [id]}))
	# The coral reef of a far island (its corals stand among the grass cards): against the forest's day, then with
	# the grass and the corals hidden, against it.
	out.append(_case("new", "places", "coral reef, day", "reef", {"ref": "first", "anchor": true}))
	out.append(_case("new", "novelties", "coral reef, day: grass and corals hidden", "reef", {"hide": ["chunks: grass"]}))
	if not _cheats:
		return out
	for n: Array in NOVELTIES:
		out.append(_case("new", "novelties", n[0], "novelties", n[1]))
	# A frost's steam over open water (2д.5) held on by the lake's shore, against its day there (named apart from the
	# water run's own "water, day": a case is in one run only).
	out.append(_case("new", "places", "lake shore, day", "water", {"ref": "first", "anchor": true}))
	out.append(_case("new", "novelties", "lake shore, day: frost steam held", "water", {"steam": 1.0}))
	# The flight of the birds (Phenomena, 2х.7) held on: a wedge out of focus with its shadows, timed as it goes over.
	out.append(_case("new", "novelties", "lake shore, day: a wedge overhead", "water", {"phenomenon": "animals:flight_south", "comes": 3}))
	# The steppe in bloom (Phenomena, 2х.5): the one of its three blooms with the most plants (3.4 a cell, the steppe
	# without it 2.1) held at its height, against the steppe's own day.
	out.append(_case("new", "places", "steppe, day", "steppe", {"ref": "first", "anchor": true}))
	out.append(_case("new", "novelties", "steppe, day: in bloom", "steppe", {"phenomenon": "biomes:feather_bloom"}))
	# The salmon run (Phenomena, 2х.6) held at its height, its fish come up the rapids, against the river's own day.
	out.append(_case("new", "places", "river, day", "river", {"ref": "first", "anchor": true}))
	out.append(_case("new", "novelties", "river, day: salmon run", "river", {"phenomenon": "animals:salmon_run", "comes": 20}))
	out.append(_case("new", "places", "novelties, night", "novelties", {"hour": 0.0, "anchor": true}))
	for id: String in ids:
		if float(Items.get_item(id).get("light", 0.0)) > 0.0:
			out.append(_case("new", "novelties", "novelties, night: %s left out" % id, "novelties",
				{"hour": 0.0, "leave_out": [id]}))
	for n: Array in NOVELTIES_NIGHT:
		out.append(_case("new", "novelties", n[0], "novelties", n[1]))
	return out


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
	var ms := START_EST_MS
	var place := _here()
	var hour := BASE_HOUR
	for c: Dictionary in plan:
		ms += CASE_EST_MS
		if c.place != place:
			ms += TRIP_EST_MS
			place = c.place
		var at: float = c.get("hour", BASE_HOUR)
		if at != hour or c.has("recode") or c.has("wildfire"):
			ms += SLOW_EST_MS
		if c.has("wildfire"):
			ms += FIRE_FADES_MS
		hour = at
		if c.get("walk", false):
			ms += WALK_MS
		if c.get("windows", false):
			ms += WINDOW_ROUNDS * WINDOW_STEPS * SWITCH_MS
	return [plan.size(), ceili(ms / 60000.0)]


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


## The lake's shore at night, set against its day, then what the water at night may cost switched off one at a time,
## each set against the night there (the Huawei's 208 ms a frame there against 53 by day, 2026-12-11, cause not
## known: plan/optimization_audit.md, queue row 1). The night's own case names what burns there (_night_water).
static func _water_night_cases(v: Dictionary) -> Array:
	var out := [{"group": "places", "name": "water, night", "place": "water", "hour": 0.0, "anchor": true,
		"night_water": true}]
	for part: Array in WATER_NIGHT_HIDDEN:
		out.append({"group": "water_night", "name": part[1], "place": "water", "hour": 0.0, "hide": [part[0]]})
	if v.get("fog", false):
		out.append({"group": "water_night", "name": "ground fog off", "place": "water", "hour": 0.0,
			"values": {"fog": false}})
	if v.get("edge_mist", false):
		out.append({"group": "water_night", "name": "haze at the edge off", "place": "water", "hour": 0.0,
			"values": {"edge_mist": false}})
	for i in 2:
		if i != v.water_fx:
			out.append({"group": "water_night", "name": "water effects %s at night" % ["off", "rings and glints"][i],
				"place": "water", "hour": 0.0, "values": {"water_fx": i}})
	return out


## By the campfire (`place`) at night: the kept real shadows of the lights not drawn again (`still`: what their
## redrawing for the swaying plants costs, ShadowRefresh), then those the player stands in drawn again every frame, as for
## one walking (`follow`), set against the night there at the player's own step of «Качество теней» (`own`), or at KEPT_AT
## against that step's case when the player's keeps none (below KEPT_FROM: at «выкл» a phone's run timed nothing kept,
## 2026-12-12); then, set against the night there, a torch put in the hand and taken out of it every SWITCH_MS
## (`switch`: the stops of a switch), and the same by a press and a lift of the mouse on the right hand of the figure in the
## bag's window, as the player taps it (`tap`).
static func _fire_cases(place: String, own: int) -> Array:
	var kept: Array = [["kept shadows not redrawn", "kept ones not redrawn", {"still": true}],
		["shadows drawn every frame, as for one walking", "drawn every frame, as for one walking", {"follow": true}]].map(
		func(k: Array) -> Dictionary:
			var c := {"group": "shadows", "name": "%s, night: %s" % [place, k[0]], "place": place, "hour": 0.0}
			if own < KEPT_FROM:
				c.name = "%s, night: shadows %s, %s" % [place, SHADOW_LEVELS[KEPT_AT], k[1]]
				c.values = {"shadow_quality": KEPT_AT}
				c.ref_name = "%s, night: shadows %s" % [place, SHADOW_LEVELS[KEPT_AT]]
			return c.merged(k[2]))
	return kept + [
		{"group": "shadows", "name": "%s, night: torch in hand switched" % place, "place": place, "hour": 0.0,
			"switch": HELD_LIGHT},
		{"group": "shadows", "name": "%s, night: hand tapped in the bag" % place, "place": place, "hour": 0.0,
			"switch": HELD_LIGHT, "tap": true}]
