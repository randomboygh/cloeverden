extends RefCounted
## The shots of the themed video «Together» of 2026-12-18 (the weeks up to 18 December, PRs #1352-#1439):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md,
## «The weekly video»). Keys as in tools/shot/shots.gd; every scene a clip of 30 frames a second, HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Work in a group (#1380): two fell a lone birch on a meadow together, swinging 2.2 times as fast, and it falls.
	"week-crew": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "find_margin": 6, "warm": true,
		"plant": [["plants:birch", -4, -2]],
		"looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 3, "eyes": 1, "face": "beard"},
		"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true},
		"crew": {"helping": true, "fell": 18, "name": "Ben",
			"dress": [{"head": "tools:bandana", "body": "tools:leather_vest", "legs": "tools:kilt", "feet": "tools:moccasins"},
				{"build": "thin", "figure": "curvy", "skin": 2, "hair": "ponytail", "hair_colour": 7, "eyes": 3, "face": "freckles"}]},
		"frames_every": 200}),
	# Who is not looking at the game (#1439): friends resting on a lawn; clouds circle the head of one in the menu,
	# dots wave over one writing in the chat, one who stepped away has faded, a clock under the name.
	"week-away": CLIP.merged({"time": 0.5, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"looks": {"build": "normal", "skin": 3, "hair": "curls", "hair_colour": 2, "eyes": 2, "on_face": "glasses"},
		"wear": ["tools:fiber_hat", "animals:poncho", "tools:linen_trousers", "tools:sandals"],
		"clear_trees": [-9, -10, 9, 14], "team": "away",
		"away": [
			["menu", 0.0, [-3, -3], {"body": "tools:linen_shirt", "legs": "tools:kilt", "feet": "tools:sandals", "neck": "tools:shell_beads"},
				{"figure": "bust", "skin": 8, "hair": "braids", "hair_colour": 0, "eyes": 4}, "Mia", "sit", [1, 0]],
			["typing", 0.0, [3, -3], {"head": "tools:hood", "body": "tools:grass_cape", "legs": "tools:leg_wraps", "feet": "tools:moccasins"},
				{"build": "thin", "skin": 1, "hair": "mohawk", "hair_colour": 11, "eyes": 0}, "Leo", "sit", [-1, 0]],
			["hidden", 240.0, [0, -5], {"body": "tools:apron", "legs": "tools:leather_trousers", "feet": "tools:bast_shoes", "neck": "tools:bone_amulet"},
				{"build": "stocky", "skin": 5, "hair": "bald", "hair_colour": 1, "eyes": 1, "face": "long_beard"}, "Sam", "sit", [0, 1]]],
		"frames_every": 170}),
	# Training (#1407): arrows shot at a straw target stick in it, a straw dummy beside.
	"week-training": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 7, "warm": true,
		"looks": {"figure": "curvy", "skin": 4, "hair": "long", "hair_colour": 5, "eyes": 5, "face": "war_paint"},
		"wear": ["plants:flower_wreath", "tools:leather_vest", "tools:linen_trousers", "tools:high_boots", "tools:bracelet"],
		"clear_trees": [-10, -12, 12, 14],
		"put": [["tools:straw_target", [5.0, 0.0]], ["tools:straw_dummy", [3.0, -3.0]]],
		"hands": {"tool": "tools:wooden_bow", "facing": "e", "stay": true}, "stock": [["tools:arrow", 30]],
		"skills": {"hunt": 9}, "acts": [[8, 160, "train", 5, 0]], "frames_every": 170}),
	# Photo mode (#1431): two friends before a log cabin in a polaroid frame, the filters changing.
	"week-photo": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "forest": true, "cabin": true, "warm": true,
		"looks": {"build": "thin", "figure": "bust", "skin": 0, "hair": "bob", "hair_colour": 6, "eyes": 3, "on_face": "earrings"},
		"wear": ["tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:amber_pendant"],
		"team": "away", "away": [["", 0.0, [2, 0], {"head": "tools:fur_hat", "body": "tools:tarred_cloak", "legs": "tools:leather_trousers",
			"feet": "tools:fur_boots"}, {"build": "stocky", "skin": 7, "hair": "short", "hair_colour": 8, "eyes": 2, "face": "moustache"},
			"Kai", "", [0, 1]]],
		"photo": {"frame": 1, "aspect": 1, "list": "filter", "quiet": true, "cycle": [25, [0, 3, 9, 14, 6, 12]]}, "frames_every": 160}),
	# Strong drink (#1368): after cider the walker goes south from the barrel reeling across the way, the camera swaying
	# the other way (no `track`: it would hold the camera); the drink taken at the first frame, so the reel and the blur come in.
	"week-drunk": CLIP.merged({"time": 0.58, "season": 2, "weather": "clear", "find": "lawn", "find_margin": 10, "warm": true, "clear_trees": [-9, -6, 9, 26],
		"looks": {"build": "normal", "skin": 9, "hair": "buzz", "hair_colour": 4, "eyes": 0, "face": "scar"},
		"wear": ["tools:bandana", "tools:apron", "tools:linen_trousers", "tools:bast_shoes"],
		"put": [["plants:fermenting_barrel", [1.5, -1.0]]],
		"acts": [[0, 0, "drink", 3.2]], "walk": 0.45, "walk_way": [0, 1], "clear_path": [2, 20, 4], "frames_every": 170}),
	# Instruments in sync (#1428): a band at sunset by a campfire, all in time; the end card comes over it.
	"week-band": CLIP.merged({"time": 0.73, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"team": "band", "melody": "tools:pipe",
		"looks": {"build": "thin", "skin": 2, "hair": "bun", "hair_colour": 9, "eyes": 4, "face": "freckles"},
		"wear": ["tools:fiber_hat", "tools:linen_shirt", "tools:leg_wraps", "tools:moccasins", "tools:copper_ring"],
		"band": [
			[{"head": "tools:leather_hat", "body": "animals:poncho", "legs": "tools:kilt", "feet": "tools:high_boots"},
				{"build": "stocky", "skin": 3, "hair": "curls", "hair_colour": 0, "eyes": 1, "face": "beard"}],
			[{"body": "tools:grass_cape", "legs": "tools:linen_trousers", "feet": "tools:sandals", "neck": "tools:tooth_necklace",
				"ornament": "tools:hair_feather"},
				{"figure": "curvy", "skin": 6, "hair": "long", "hair_colour": 3, "eyes": 5, "on_face": "dark_glasses"}]],
		"clear_trees": [-10, -8, 10, 14], "put": [["core:campfire", [0.0, 3.0], {"fuel": 2000.0}]], "frames_every": 250}),
}
