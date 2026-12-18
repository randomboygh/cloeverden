extends RefCounted
## The shots of the themed video «Farm» of 2026-12-18 (the farming novelties of PRs #1352-#1439):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. The beds stand in kitchen
## gardens by a log cabin (`cabin`, its lantern taken in by day: `no_lights`), fenced (`garden`), with paths,
## barrels and things of the garden. 24 frames a second (the week's `fps`).

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16),
## high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"shadow_quality": 4, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Pumpkins and sunflowers (#1402): a fenced garden east of the cabin, sunflowers behind the pumpkins, a path
	# inside; the player walks the path along its fence.
	"farm-pumpkin": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "forest": true, "cabin": true, "warm": true,
		"no_lights": true,
		"looks": {"build": "normal", "figure": "bust", "skin": 2, "hair": "braids", "hair_colour": 6, "eyes": 4, "face": "freckles"},
		"wear": ["tools:straw_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:bast_shoes"],
		"clear_path": [2, 18, 3],
		"garden": {"fence": [6, -10, 17, -1], "wicket": [9, -1], "cut": [-2, -1, 18, 1]},
		"pave": [["materials:path", 0, -1, 0, 0], ["materials:path", 0, 0, 18, 0], ["materials:path", 7, -3, 16, -2],
			["materials:path", 9, -2, 9, -1]],
		"ripe_beds": [[8, -9, 9, 2, "plants:sunflower_seeds"], [8, -6, 9, 2, "plants:pumpkin_seeds"]],
		"put": [["tools:rain_barrel", [5.0, -3.0]], ["plants:compost_bin", [16.0, -3.0]], ["tools:barrel", [7.0, -2.0]]],
		"drops": [["tools:watering_can", 11.4, -2.4], ["tools:bucket", 13.6, -2.5]],
		"walk": 0.2, "track": 2, "frames_every": 142}),
	# Beehives (#1390) on a flowering meadow, bees round them, the beekeeper with a smoker.
	"farm-bees": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "place": "meadow", "find": "lawn", "find_margin": 6,
		"warm": true,
		"looks": {"build": "stocky", "skin": 6, "hair": "bald", "hair_colour": 8, "eyes": 1, "face": "long_beard"},
		"wear": ["tools:fiber_hat", "tools:apron", "tools:leather_trousers", "tools:high_boots"],
		"clear_trees": [-10, -8, 10, 24],
		"put": [["plants:log_hive", [-2.0, -2.0], {"bees": 2}], ["plants:frame_hive", [1.0, -3.0], {"bees": 3}],
			["plants:frame_hive", [3.0, -2.0], {"bees": 3}]],
		"hands": {"tool": "plants:smoker", "facing": "n"}, "frames_every": 142}),
	# Crossing flowers (#1425): flower beds of all seven colours along the cabin's front, either side of the path to
	# its door, red, orange and yellow side by side (the colours crossing makes).
	"farm-flowers": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "place": "birch_grove", "forest": true,
		"cabin": true, "warm": true, "no_lights": true,
		"looks": {"build": "thin", "figure": "curvy", "skin": 9, "hair": "long", "hair_colour": 11, "eyes": 3, "on_face": "glasses"},
		"wear": ["plants:flower_wreath", "tools:fiber_tunic", "tools:kilt", "tools:sandals"],
		"clear_path": [2, 4, 3], "clear_trees": [-12, -12, 12, 4], "clear_leaves": true,
		"garden": {"cut": [-11, -6, 11, 4]},
		"pave": [["materials:path", -1, -2, 1, 2]],
		"ripe_beds": [[-9, -2, 2, 2, "plants:flowers_seeds_blue"], [-7, -2, 2, 2, "plants:flowers_seeds_violet"],
			[-5, -2, 2, 2, "plants:flowers_seeds_pink"], [-3, -2, 1, 2, "plants:flowers_seeds_white"],
			[2, -2, 2, 2, "plants:flowers_seeds_red"], [4, -2, 2, 2, "plants:flowers_seeds_orange"],
			[6, -2, 2, 2, "plants:flowers_seeds"], [8, -2, 1, 2, "plants:flowers_seeds_white"]],
		"put": [["tools:rain_barrel", [5.0, -4.0]], ["tools:wooden_bench", [-6.0, 1.0]]],
		"drops": [["tools:watering_can", 1.6, -0.6]],
		"frames_every": 130}),
	# Crows peck a carrot patch out of the scarecrow's reach (#1415), the wheat by the scarecrow left alone: a fenced
	# field west of the cabin.
	"farm-crows": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "place": "floodplain", "forest": true,
		"cabin": true, "warm": true, "no_lights": true, "step": Vector3(-5.0, 0.0, 0.0),
		"looks": {"build": "normal", "skin": 4, "hair": "ponytail", "hair_colour": 4, "eyes": 2, "face": "stubble"},
		"wear": ["tools:leather_hat", "tools:leather_vest", "tools:linen_trousers", "tools:moccasins"],
		"clear_path": [2, 4, 3], "clear_trees": [-12, -16, 5, 12], "clear_leaves": [-3, -12, 6, 30],
		"garden": {"fence": [-10, -11, 4, -1], "wicket": [-2, -1], "cut": [-11, -1, 11, 5]},
		"pave": [["materials:path", -2, -1, -2, 0], ["materials:path", -2, 0, 10, 0], ["materials:path", 10, -2, 10, 0]],
		"ripe_beds": [[-9, -7, 3, 4, "plants:grain"], [1, -6, 4, 4, "plants:carrot_seeds"]],
		"put": [["tools:scarecrow", [-9.0, -2.5]], ["tools:rain_barrel", [5.0, -4.0]], ["plants:compost_bin", [-9.0, -3.0]]],
		"beasts": [["animals:crow", 1.4, -2.5, "peck"], ["animals:crow", 2.7, -2.3, "peck"], ["animals:crow", 3.8, -2.6, "peck"],
			["animals:crow", 2.2, -3.4, "peck"]],
		"frames_every": 130}),
	# Giant crops (#1414): in late summer, a giant pumpkin and a giant sunflower standing apart, a bed of the usual size beside each, in a
	# fenced garden east of the cabin.
	"farm-giant": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "place": "maple_wood", "forest": true,
		"cabin": true, "warm": true, "no_lights": true, "step": Vector3(6.5, 0.0, 0.0),
		"looks": {"build": "stocky", "figure": "curvy", "skin": 7, "hair": "curls", "hair_colour": 0, "eyes": 1, "on_face": "earrings"},
		"wear": ["tools:bandana", "animals:poncho", "tools:linen_trousers", "tools:sandals"],
		"clear_path": [2, 4, 3], "clear_trees": [-2, -14, 10, 6], "clear_leaves": true,
		"garden": {"fence": [-4, -11, 7, -1], "wicket": [0, -1], "cut": [-14, -1, 9, 3]},
		"pave": [["materials:path", -13, -2, -13, 0], ["materials:path", -13, 0, 8, 0]],
		"ripe_beds": [[-2, -6, 1, 2, "plants:pumpkin_seeds"], [0, -6, 2, 2, "plants:pumpkin_seeds"], [3, -6, 2, 2, "plants:sunflower_seeds"],
			[6, -6, 1, 2, "plants:sunflower_seeds"]],
		"giants": [[0, -6], [3, -6]],
		"put": [["tools:barrel", [-5.0, -2.0]], ["plants:compost_bin", [6.0, -2.0]]],
		"frames_every": 130}),
	# A greenhouse (#1416) in a fenced garden by the cabin in winter, snow falling, its beds green under the glass, the
	# beds outside bare; the end card over it.
	"farm-greenhouse": CLIP.merged({"time": 0.42, "season": 3, "snow": 1.0, "weather": "snow", "forest": true, "cabin": true,
		"no_lights": true, "step": Vector3(6.0, 0.0, 0.0), "chill": [100.0, 0.0],
		"looks": {"build": "thin", "skin": 0, "hair": "bob", "hair_colour": 3, "eyes": 5, "face": "blush"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"],
		"clear_path": [2, 4, 3],
		"garden": {"fence": [-4, -8, 9, -1], "wicket": [0, -1], "open": true},
		"pave": [["materials:path", -12, -2, -12, 0], ["materials:path", -12, 0, 2, 0], ["materials:path", 0, -2, 0, -1]],
		"greenhouse": 0.6, "put": [["tools:barrel", [-5.0, -2.0]]],
		"walk": 0.2, "walk_way": [0, -1], "walk_ease": [100, 140], "frames_every": 202}),
}
