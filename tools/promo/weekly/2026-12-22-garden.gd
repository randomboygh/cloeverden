extends RefCounted
## The shots of the themed video «The garden» of 2026-12-22 (the garden's novelties of PRs #1440-#1630):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. The gardens stand by houses built from
## the ready blueprints (`houses`), fenced; what is done in them is done through the clip (`acts`), the player, the
## camera and the others on ways told frame by frame (`route`, `camera`, `mates`). 24 frames a second.

## The clips keep the beat of the video's melody (2026-12-22-garden.score.yaml): a beat every 15 frames, on it (the frame
## or two its stroke takes before) the swings, the giants, the stump's growth.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16),
## high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"shadow_quality": 4, "settings": {"pixel_scale": 4}, "warm": true, "no_lights": true}

## A ditch dug in the clip: the cells south of the first (`from` .. `to` off the player's first place) one after
## another, a cell every `every` frames from frame `at`.
static func _ditch(x: int, from: int, to: int, at: int, every: float) -> Array:
	var out := []
	for z in range(from, to + 1):
		var f := at + roundi((z - from) * every)
		out.append([f, f + 6, "tend", x, z])
	return out


## The cells of row z from `from` to `to` (no fence there: `gaps`).
static func _line(from: int, to: int, z: int) -> Array:
	return range(from, to + 1).map(func(x: int) -> Array: return [x, z])


## Rows of beds worked one after another: the hand's tool swung at (x, z), (x, z + 1) .. every `every` frames from `at`.
static func _rows(x: int, from: int, to: int, at: int, every: float) -> Array:
	return _ditch(x, from, to, at, every)


static var SHOTS := {
	# A ditch from a river (#1476): the player digs it south along the garden, the water runs in after them and the beds
	# within three cells of it turn wet and grow.
	"garden-ditch": CLIP.merged({"at": [-1206, -1692], "time": 0.42, "season": 1, "weather": "clear",
		"looks": {"build": "stocky", "skin": 5, "hair": "curls", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": ["tools:bandana", "tools:linen_shirt", "tools:leather_trousers", "tools:high_boots"],
		"stock": [["tools:iron_shovel", 1]], "hands": {"tool": "tools:iron_shovel", "facing": "s", "stay": true},
		"clear_trees": [-12, 0, 26, 34], "clear_leaves": true, "level": [-13, -3, 14, 30, -1], "houses": [["core:cabin", 8, 4]],
		"plant": [["plants:willow", -12, 4], ["plants:birch", 11, 25]],
		"put": [["tools:rain_barrel", [5, 9]], ["tools:wooden_bench", [8, 9]], ["plants:compost_bin", [6, 13]]],
		"drops": [["tools:watering_can", 6.6, 9.6], ["tools:bucket", 4.6, 12.6]],
		"garden": {"fence": [-5, -1, 3, 16], "gaps": [[-1, -1]], "cut": [-6, -3, 13, 18]},
		"pave": [["resources:path", 0, 0, 0, 15]],
		"beds": [[-4, 1, 3, 7, "plants:grain", 0.12, false], [-4, 8, 3, 7, "plants:cabbage_seeds", 0.12, false],
			[1, 1, 2, 7, "plants:carrot_seeds", 0.12, false], [1, 8, 2, 7, "plants:beet_seeds", 0.12, false]],
		"route": [[-20, 0, 0], [0, 0, 0], [98, 0, 13]], "camera": [[0, 1, 4.5], [132, 1, 6]],
		"run_up": 60, "acts": [[-20, 142, "grow", 0.05], [110, 110, "face", "n"]] + _ditch(-1, -3, 14, -31, 7.5),
		"frames_every": 142}),
	# Bigger cans (#1513): two neighbours come down a field side by side, three beds a swing from the copper can, five
	# from the iron one.
	"garden-cans": CLIP.merged({"at": [320, -316], "time": 0.45, "season": 1, "weather": "clear",
		"looks": {"build": "normal", "figure": "bust", "skin": 1, "hair": "braids", "hair_colour": 6, "eyes": 2, "face": "freckles"},
		"wear": ["tools:straw_hat", "tools:apron", "tools:linen_trousers", "tools:bast_shoes"],
		"stock": [["tools:iron_watering_can_full", 1]],
		"hands": {"tool": "tools:iron_watering_can_full", "facing": "s", "stay": true},
		"clear_trees": [-12, -16, 7, 30], "clear_leaves": true, "level": [-12, -15, 7, 14], "houses": [["core:timber_house", -3, -9]],
		"plant": [["plants:birch", 9, 7], ["plants:linden", -13, 19]],
		"put": [["tools:rain_barrel", [-9, -5]], ["tools:wooden_bench", [1, -4]], ["tools:scarecrow", [-3, 5]], ["tools:barrel", [5, -3]]],
		"drops": [["tools:bucket", 5.6, -1.6]],
		"garden": {"fence": [-9, -3, 4, 11], "gaps": [[-3, -3], [-2, -3]], "cut": [-11, -5, 6, 14]},
		"beds": [[-2, -2, 5, 4, "plants:onion_seeds", 0.2, true], [-2, 2, 5, 8, "plants:onion_seeds", 0.2, false],
			[-7, -2, 3, 4, "plants:cabbage_seeds", 0.2, true], [-7, 2, 3, 8, "plants:cabbage_seeds", 0.2, false]],
		"route": [[0, 0, 0], [133, 0, 8.8]], "camera": [[0, -2.5, 0], [132, -2.5, 2]],
		"mates": [{"gear": {"head": "tools:leather_hat", "body": "tools:leather_vest", "legs": "tools:leg_wraps", "feet": "tools:moccasins"},
			"looks": {"build": "thin", "skin": 7, "hair": "bald", "hair_colour": 0, "face": "long_beard"},
			"hands": ["tools:copper_watering_can_full", ""], "route": [[-7, -6, 0], [126, -6, 8.8]], "face": "s",
			"water": [[5, -6, 2], [20, -6, 3], [35, -6, 4], [50, -6, 5], [65, -6, 6], [80, -6, 7], [95, -6, 8], [110, -6, 9]]}],
		"run_up": 40, "acts": _rows(0, 2, 9, 13, 15.0), "frames_every": 142}),
	# The farming mode's marks (#1553): a blue drop over each dry bed, a golden sparkle over each ripe one; watering and
	# reaping take them off.
	"garden-marks": CLIP.merged({"at": [1164, -808], "time": 0.66, "season": 1, "weather": "clear",
		"looks": {"build": "thin", "figure": "curvy", "skin": 3, "hair": "long", "hair_colour": 9, "eyes": 3},
		"wear": ["plants:flower_wreath", "tools:fiber_tunic", "tools:kilt", "tools:sandals"],
		"stock": [["tools:iron_watering_can_full", 1], ["tools:iron_sickle", 1]],
		"hands": {"tool": "tools:iron_watering_can_full", "facing": "s", "stay": true},
		"clear_trees": [-12, -14, 12, 30], "clear_leaves": true, "level": [-11, -13, 11, 14], "houses": [["core:house", 0, -8, {"parts": {"wall": "materials:whitewash", "roof": "materials:planks"}}]],
		"plant": [["plants:oak", -11, 13], ["plants:poplar", 9, -3], ["plants:linden", 11, 21]],
		"put": [["tools:rain_barrel", [-6, -6]], ["plants:compost_bin", [-7, 1]], ["tools:wooden_bench", [7, 4]]],
		"drops": [["tools:bucket", -6.4, -4.4]],
		"garden": {"fence": [-5, -3, 5, 9], "gaps": [[0, -3]], "cut": [-9, -5, 9, 13]},
		"pave": [["resources:path", 0, -4, 0, 8]],
		"beds": [[-4, -2, 4, 5, "plants:cabbage_seeds", 0.6, false], [-4, 3, 4, 6, "plants:carrot_seeds", 0.6, false],
			[1, -2, 4, 5, "plants:grain", 1.0, true], [1, 3, 4, 6, "plants:turnip_seeds", 1.0, true]],
		"route": [[0, 0, 0], [80, 0, 0], [118, 0, 2.4]], "camera": [[0, 0, 0], [142, 0, 1]],
		"run_up": 24, "acts": [[14, 14, "farm", "water"], [26, 32, "tend", -1, 0], [41, 47, "tend", -2, 0], [56, 62, "tend", -3, 0],
			[71, 77, "tend", -4, 0], [79, 79, "farm", "reap"], [85, 120, "sweep", 5.0, 0, 1, 10]],
		"frames_every": 142}),
	# Weeds on the beds (#1432): they come up through their three looks, then the player walks along hoeing them out.
	"garden-weeds": CLIP.merged({"at": [-632, -932], "time": 0.55, "season": 0, "season_part": 0.9, "weather": "clear",
		"looks": {"build": "stocky", "figure": "curvy", "skin": 2, "hair": "bun", "hair_colour": 3, "eyes": 0, "on_face": "glasses"},
		"wear": ["tools:leather_vest", "tools:linen_trousers", "tools:high_boots", "tools:amber_pendant"],
		"stock": [["tools:iron_hoe", 1]], "hands": {"tool": "tools:iron_hoe", "facing": "n", "stay": true},
		"clear_trees": [-14, -18, 5, 26], "clear_leaves": true, "level": [-13, -16, 5, 12], "houses": [["core:brick_house", -5, -9], ["core:well_roof", -10, 9]],
		"plant": [["plants:linden", 5, 17]], "put": [["tools:wooden_bench", [-3, 5]], ["tools:barrel", [2, -5]]],
		"garden": {"fence": [-13, -4, 3, 2], "gaps": [[3, 0]] + _line(-12, 2, -4), "cut": [-14, -5, 6, 10]},
		"pave": [["resources:path", -12, 0, 4, 0], ["resources:path", -5, -4, -5, -1]],
		"beds": [[-12, -3, 3, 3, "plants:carrot_seeds", 0.22, true], [-9, -3, 3, 3, "plants:seed_potato", 0.22, true],
			[-4, -3, 3, 3, "plants:beet_seeds", 0.22, true], [-1, -3, 3, 3, "plants:onion_seeds", 0.22, true]],
		"route": [[0, 1, 0], [28, 1, 0], [108, -11, 0]], "camera": [[0, -5, -2]],
		"run_up": 24, "acts": [[4, 34, "weeds", 0.1, 0.6], [38, 130, "sweep", 4.2, -1, 0, 10]], "frames_every": 130}),
	# Potato, cabbage, onion and beet (#1607): four plots grow in the clip, and in each four beds grow into a giant.
	"garden-veg": CLIP.merged({"at": [-212, -72], "time": 0.56, "season": 2, "season_part": 0.12, "weather": "clear",
		"looks": {"build": "normal", "skin": 8, "hair": "mohawk", "hair_colour": 4, "eyes": 1, "face": "stubble"},
		"wear": ["tools:leather_vest", "tools:linen_trousers", "tools:moccasins", "animals:pearl_necklace"],
		"stock": [["tools:wicker_basket", 1]], "hands": {"tool": "", "facing": "s", "stay": true},
		"clear_trees": [-11, -16, 11, 30], "clear_leaves": true, "level": [-11, -15, 11, 14], "houses": [["core:terem", 0, -10]],
		"plant": [["plants:maple", 11, 9], ["plants:linden", -11, 20]],
		"put": [["tools:rain_barrel", [6, -7]], ["tools:barrel", [-6, -7]], ["plants:compost_bin", [8, -2]], ["tools:wooden_bench", [-8, 0]]],
		"drops": [["tools:watering_can", 7.4, -5.4]],
		"garden": {"fence": [-6, -5, 6, 7], "gaps": [[0, -5], [0, 7]], "cut": [-9, -6, 9, 13]},
		"pave": [["resources:path", 0, -5, 0, 9], ["resources:path", -5, 1, 5, 1]],
		"beds": [[-5, -4, 5, 5, "plants:seed_potato", 0.15, true], [1, -4, 5, 5, "plants:cabbage_seeds", 0.15, true],
			[-5, 2, 5, 4, "plants:onion_seeds", 0.15, true], [1, 2, 5, 4, "plants:beet_seeds", 0.15, true]],
		"route": [[-6, 0, -4], [58, 0, 1]], "camera": [[0, 0, 0]],
		"run_up": 30, "acts": [[0, 56, "grow", 0.1], [59, 59, "giant", -4, -1], [74, 74, "giant", 2, -1], [89, 89, "giant", -4, 4],
			[104, 104, "giant", 2, 4], [116, 154, "gesture", "clap"]],
		"frames_every": 154}),
	# Pear and plum trees (#1564): white blossom in spring, fruit in summer; the pears shaken off.
	"garden-fruit": CLIP.merged({"at": [928, -1168], "time": 0.54, "season": 0, "season_part": 0.3, "weather": "clear", "gust": 0.6,
		"wind": 0.8,
		"looks": {"build": "thin", "figure": "curvy", "skin": 6, "hair": "ponytail", "hair_colour": 1, "eyes": 2, "on_face": "earrings"},
		"wear": ["plants:wild_wreath", "tools:linen_shirt", "tools:kilt", "tools:sandals", "materials:coral_beads"],
		"hands": {"tool": "", "facing": "n", "stay": true}, "pickup": false, "dice": 4,
		"clear_trees": [-14, -22, 14, 32], "clear_leaves": true, "level": [-12, -20, 12, 16], "houses": [["core:mud_hut", 0, -14]],
		"garden": {"cut": [-9, -9, 9, 12]}, "pave": [["resources:path", 0, -9, 0, 14]],
		"plant": [["plants:pear", -5, -3], ["plants:plum", 5, -4], ["plants:plum", -7, 11], ["plants:pear", 7, 13]],
		"put": [["tools:wooden_bench", [3, 3]], ["tools:barrel", [-4, -9]]],
		"route": [[48, 0, 2], [80, -3, -1]], "camera": [[0, 0, -1]],
		"year": [[0, 4.5, 0.54], [42, 7.4, 0.54], [86, 26, 0.56], [142, 27.5, 0.57]],
		"run_up": 45, "acts": [[88, 88, "tree", -5, -3], [110, 110, "tree", -5, -3]], "frames_every": 142}),
	# A stump grows back (#1527): through a year a young tree comes up from it, then grows into its tree.
	"garden-stump": CLIP.merged({"at": [-302, -318], "time": 0.42, "season": 0, "season_part": 0.6, "weather": "clear", "gust": 0.5,
		"looks": {"build": "stocky", "skin": 4, "hair": "long", "hair_colour": 8, "eyes": 1, "face": "long_beard"},
		"wear": ["tools:fur_hat", "animals:poncho", "tools:leather_trousers", "tools:fur_boots"],
		"hands": {"tool": "", "facing": "s", "stay": true}, "clear_trees": [-6, -10, 11, 26], "clear_leaves": true,
		"garden": {"cut": [-7, -5, 8, 6]}, "felled": [[3, -1]], "stump_of": "plants:maple", "camera": [[0, 1, -2]],
		"year": [[0, 8, 0.4], [10, 10, 0.4], [30, 28, 0.42], [49, 42, 0.45], [72, 56, 0.46], [90, 68, 0.47], [122, 84, 0.48],
			[150, 89, 0.49], [226, 91, 0.5]],
		"year_snow": [[42, 0.0], [49, 0.18], [60, 0.5], [63, 0.62], [66, 0.5], [77, 0.18], [82, 0.0]],
		"run_up": 45, "acts": [[-30, 226, "gesture", "sit"], [76, 76, "sprout", "young"], [106, 106, "sprout", "grown"]],
		"frames_every": 226}),
}
