extends RefCounted
## The shots of the themed video «Wild lands» of 2026-12-25 (the novelties of #1631-#1768, one of three videos):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md,
## «The weekly video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second, HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), shadows high.
const CLIP := {"frames_ms": 0, "settle": true, "warm": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# The steppe in bloom (#1669): a walk east through a sea of tulips.
	"wild-steppe": CLIP.merged({"time": 0.42, "season": 0, "weather": "clear", "place": "steppe", "step": Vector3(-5.0, 0.0, 1.0), "phenomenon": "biomes:tulip_bloom",
		"looks": {"build": "thin", "figure": "curvy", "skin": 2, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_white"], "tools:bast_shoes"],
		"walk": 0.45, "walk_way": [1, 0], "track": 1, "gust": 0.5, "frames_every": 150}),
	# The salmon run (#1754): red sockeye leap out of the water under the falls, the leister strikes one (by its own chance:
	# a take where the first thrust hits is the one to keep).
	"wild-salmon": CLIP.merged({"time": 0.42, "season": 2, "weather": "clear", "at": [-899, 14], "y": 21, "phenomenon": "animals:salmon_run", "comes": 9,
		"looks": {"build": "normal", "skin": 6, "hair": "short", "hair_colour": 0, "eyes": 1, "face": "beard"},
		"wear": [["tools:bandana", "plants:dye_red"], "tools:leather_vest", ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hands": {"tool": "tools:bone_leister", "facing": "e", "stay": true},
		"acts": [[8, 8, "leap", 1], [26, 26, "leap", 2], [30, 150, "spear", 1.4, 0.8], [50, 50, "leap", 3], [72, 72, "leap", 1], [92, 92, "leap", 0], [108, 108, "leap", 2], [124, 124, "leap", 1]],
		"frames_every": 170}),
	# The volcano by night (#1670): blue fires round the crater, a sulfur torch with a blue flame in the hand.
	"wild-volcano": CLIP.merged({"time": 0.95, "season": 1, "moon": 0.2, "weather": "clear", "at": [946, -1351],
		"looks": {"build": "stocky", "skin": 4, "hair": "bun", "hair_colour": 7, "eyes": 2, "face": "stubble"},
		"wear": [["tools:hood", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_yellow"], "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "tools:sulfur_torch", "facing": "e", "in_right": true, "stay": true},
		"walk": 0.3, "walk_way": [1, 0], "track": 1, "frames_every": 150}),
	# The cold lands (#1700): under an arch of mammoth tusks in the summer tundra, between figures and a lantern of blue ice.
	"wild-tundra": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "search_from": [5936, 2800], "place": "tundra",
		"clear_trees": [-7, -4, 7, 26], "clear_leaves": true, "mow": [-7, -3, 7, 14],
		"looks": {"build": "stocky", "figure": "bust", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 0, "face": "blush"},
		"wear": [["animals:wool_hat", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_red"], "tools:leather_trousers", "animals:felt_boots"],
		"put": [["tools:tusk_arch", [-1, 3]], ["tools:ice_mammoth", [-4, 5]], ["tools:ice_swan", [4, 5]], ["tools:ice_deer", [-4, 9]], ["tools:ice_lantern", [3, 9]]],
		"walk": 0.3, "walk_way": [0, 1], "track": 1, "frames_every": 150}),
	# The jungle's own finds (#1749): a mahogany canoe along a high bank with cocoa trees and a hevea, a cup of sap on its trunk.
	"wild-jungle": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "at": [-6424, -2800], "water": 2, "clear_trees": [-4, -10, 16, -4], "clear_leaves": true,
		"plant": [["plants:hevea", 6, -6]], "cups": [[6, -6]], "bushes": [["plants:cocoa", 1, -6], ["plants:cocoa", 3, -7], ["plants:cocoa", 10, -5], ["plants:cocoa", 13, -4]],
		"ride": "tools:canoe", "walk": 0.35, "walk_way": [1, 0.22], "track": 2, "aside": [0, -6],
		"looks": {"build": "normal", "skin": 8, "hair": "curls", "hair_colour": 1, "eyes": 4, "on_face": "nose_ring"},
		"wear": ["plants:wild_wreath", ["tools:linen_shirt", "plants:dye_green"], "tools:kilt", "tools:sandals", "tools:shell_beads"],
		"frames_every": 150}),
	# The wolf drawn anew (#1745): a pack in the snowy tundra raises its muzzles one after another and howls by the moon.
	"wild-wolf": CLIP.merged({"time": 0.93, "moon": 0.6, "season": 3, "snow": 1.0, "weather": "clear", "search_from": [5936, 2800], "place": "tundra", "step": Vector3(12, 0, 6),
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": {"build": "thin", "skin": 3, "hair": "long", "hair_colour": 2, "eyes": 5},
		"hands": {"tool": "", "facing": "n", "stay": true},
		"wear": [["animals:wool_hat", "plants:dye_red"], "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"],
		"beasts": [["animals:wolf", -4, -5, "wander"], ["animals:wolf", 2, -6, "wander"], ["animals:wolf", 5, -4, "wander"]], "coats": [3, 0, 3],
		"acts": [[20, 20, "cry", "animals:wolf", 0, 4.0], [45, 45, "cry", "animals:wolf", 2, 4.0], [60, 60, "cry", "animals:wolf", 1, 4.0]],
		"frames_every": 200}),
}
