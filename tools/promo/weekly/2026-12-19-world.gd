extends RefCounted
## The shots of the video «A world without an edge» (2026-12-19): one traveller across the biomes of the default
## world, a scene a place: tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run
## each (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd.

## What every scene has: 24 frames a second, a clip without the interface, the land settled first, close up (×7 on
## 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

## The traveller, the same in every scene; the clothes follow the climate.
const LOOKS := {"build": "normal", "skin": 3, "hair": "short", "hair_colour": 2, "eyes": 1, "face": "stubble"}
const LIGHT := ["tools:straw_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:sandals", "tools:shell_beads"]
const MILD := ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots", "tools:shell_beads"]
## A walk east, the camera two cells ahead, nothing standing in the way or between the walker and the camera.
const WALK := {"walk": 0.35, "walk_way": [1, 0], "track": 2, "clear_path": [3, 30, 1], "frames_every": 84}
## Rowing east in a boat (a scene's own way goes first: `merged` keeps the keys it has).
const ROW := {"water": 2, "ride": "tools:boat", "walk": 0.35, "walk_way": [1, 0], "track": 2, "frames_every": 84}
const WARM := ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots", "tools:shell_beads"]

static var SHOTS := {
	# Spring by home: a birch grove with the first green.
	"world-birch": CLIP.merged(WALK).merged({"time": 0.36, "season": 0, "season_part": 0.6, "weather": "clear", "place": "birch_grove", "edge": true, "clear_trees": [-8, 2, 30, 28], "looks": LOOKS, "wear": MILD}),
	# Autumn in the maple wood.
	"world-maple": CLIP.merged(WALK).merged({"time": 0.4, "season": 2, "weather": "clear", "place": "maple_wood", "edge": true, "clear_trees": [-8, 2, 30, 28], "looks": LOOKS, "wear": MILD}),
	# Winter in the taiga.
	"world-taiga": CLIP.merged(WALK).merged({"time": 0.45, "season": 3, "snow": 1.0, "weather": "clear", "search_from": [2032, 1520], "place": "taiga", "looks": LOOKS, "wear": WARM}),
	"world-tundra": CLIP.merged(WALK).merged({"time": 0.5, "season": 1, "weather": "clear", "search_from": [5936, 2800], "place": "tundra", "looks": LOOKS, "wear": WARM}),
	"world-glacier": CLIP.merged(WALK).merged({"time": 0.45, "season": 1, "weather": "clear", "at": [3568, -3950], "looks": LOOKS, "wear": WARM}),
	"world-alpine": CLIP.merged(WALK).merged({"time": 0.4, "season": 1, "weather": "clear", "search_from": [976, -1904], "place": "alpine_meadow", "looks": LOOKS, "wear": MILD}),
	"world-volcano": CLIP.merged(WALK).merged({"time": 0.72, "season": 1, "weather": "clear", "at": [-6084, -2468], "looks": LOOKS, "wear": LIGHT}),
	"world-crystal": CLIP.merged(WALK).merged({"time": 0.45, "season": 1, "cave_kind": "crystal_cave", "cave_mark": "crystal", "looks": LOOKS, "wear": MILD}),
	"world-cliffs": CLIP.merged(WALK).merged({"time": 0.42, "season": 1, "weather": "clear", "place": "cliffs", "looks": LOOKS, "wear": MILD}),
	"world-rapids": CLIP.merged(WALK).merged({"time": 0.42, "season": 1, "weather": "clear", "place": "rapids", "looks": LOOKS, "wear": MILD}),
	"world-lake": CLIP.merged({"time": 0.33, "season": 1, "weather": "clear", "place": "lake", "lilies": 0.5, "nudge": [-5, 15], "looks": LOOKS, "wear": MILD}).merged(ROW),
	"world-canyon": CLIP.merged(WALK).merged({"time": 0.6, "season": 1, "weather": "clear", "at": [-2380, -1250], "y": 35, "looks": LOOKS, "wear": LIGHT}),
	"world-rocky": CLIP.merged(WALK).merged({"time": 0.62, "season": 1, "weather": "clear", "search_from": [-3216, -1328], "place": "rocky_desert", "looks": LOOKS, "wear": LIGHT}),
	"world-desert": CLIP.merged(WALK).merged({"time": 0.55, "season": 1, "weather": "clear", "search_from": [-3888, -1296], "place": "desert", "grove_of": "plants:cactus", "gust": 1.5, "wind": 0.4, "tumbleweeds": 2, "looks": LOOKS, "wear": LIGHT}),
	"world-savanna": CLIP.merged(WALK).merged({"time": 0.5, "season": 1, "weather": "clear", "search_from": [-4464, -1776], "place": "savanna", "looks": LOOKS, "wear": LIGHT}),
	"world-jungle": CLIP.merged(WALK).merged({"time": 0.4, "season": 1, "weather": "clear", "search_from": [-5008, -1552], "place": "jungle", "edge": true, "clear_trees": [-8, 2, 30, 28], "looks": LOOKS, "wear": LIGHT}),
	"world-swamp": CLIP.merged(WALK).merged({"time": 0.3, "season": 1, "weather": "clear", "search_from": [1200, -144], "place": "swamp", "looks": LOOKS, "wear": MILD}),
	"world-beach": CLIP.merged(WALK).merged({"time": 0.7, "season": 1, "weather": "clear", "search_from": [112, -2992], "place": "sea_palms", "clear_trees": [-40, -3, 56, 18], "gust": 0.6, "wind": PI / 4, "no_leaves": true, "looks": LOOKS, "wear": LIGHT}),
	# The drylands: an oasis in the desert, the white salt flat, the red rock mesas.
	"world-oasis": CLIP.merged(WALK).merged({"time": 0.5, "season": 1, "weather": "clear", "at": [-3778, -1541], "looks": LOOKS, "wear": LIGHT}),
	"world-salt": CLIP.merged(WALK).merged({"time": 0.45, "season": 1, "weather": "clear", "search_from": [-3952, -2736], "place": "salt_flat", "looks": LOOKS, "wear": LIGHT}),
	"world-redrocks": CLIP.merged(WALK).merged({"time": 0.62, "season": 1, "weather": "clear", "search_from": [-4240, -2384], "place": "red_rocks", "looks": LOOKS, "wear": LIGHT}),
	# The far islands' coral reef, rowed over at noon (the corals seen through the shallows).
	"world-reef": CLIP.merged(ROW).merged({"time": 0.5, "season": 1, "weather": "clear", "at": [-5304, -804], "water": 3, "looks": LOOKS, "wear": LIGHT}),
}
