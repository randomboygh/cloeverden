extends RefCounted
## The shots of the themed video «Travel» of 2026-12-22 (novelties #1464-#1622): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second, HUD hidden, close.
## The spots (`at`) are those of the shots' own world; the scenes last as long as the melody's bars, 3.5 frames a step.

## What every scene has: 24 frames a second (the owner's cinematic pace), a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}, "warm": true, "built": true, "weather": "clear", "day": 6}

static var SHOTS := {
	# A rope with a grappling hook (#1605) thrown onto a cliff in a flowering spring meadow, and up along it.
	"travel-rope": CLIP.merged({"time": 0.58, "season": 0, "season_part": 0.7, "at": [1442, -675],
		"looks": {"build": "stocky", "skin": 2, "hair": "short", "hair_colour": 2, "eyes": 0, "face": "beard"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:leather_trousers", "plants:dye_slate"], "tools:high_boots"],
		"hands": {"tool": "tools:grapple", "other": "", "facing": "n", "stay": true}, "mow": [-4, -11, 4, 4], "clear_trees": [0, -12, 4, -6],
		"walk": 0.35, "walk_way": [0, -1], "walk_plan": [[14, 0, 0], [29, 0, -0.65], [76, 0, -0.35], [94, 0, 0], [102, 0, 0.18], [107, 0, 0]],
		"acts": [[22, 22, "rope"]], "pan": [0, 0, 0, -1.5], "cam_soft": 6, "frames_every": 126}),
	# A boat carrying a load (#1531), the sack at its bow, rowed up a river among autumn maples, along the stretch they leave
	# in the sun, at the height of the salmon run (0.22-0.58 of this autumn): the fish keep clear of it (#1782).
	"travel-boat": CLIP.merged({"time": 0.42, "season": 2, "season_part": 0.4, "clouds": 0.0, "at": [-38, 10], "y": 21, "ride": "tools:boat", "ride_way": [1, -0.25], "ride_from": [-50, 12.7],
		"cargo": [["materials:planks", 10], ["resources:stone", 20], ["plants:flatbread", 3]], "clear_trees": [-18, 14, 7, 20],
		"looks": {"build": "thin", "figure": "bust", "skin": 0, "hair": "braids", "hair_colour": 3, "eyes": 2},
		"wear": [["tools:bandana", "plants:dye_yellow"], ["tools:linen_shirt", "plants:dye_violet"], ["tools:kilt", "plants:dye_white"], "tools:sandals", "tools:shell_beads"],
		"walk": 1.0, "walk_way": [1, -0.25], "run_up": 50, "track": 1.5, "frames_every": 126}),
	# A canal dug from a lake over its sand, the water running into every cell of it at once (#1464).
	"travel-canal": CLIP.merged({"time": 0.5, "season": 1, "at": [705, -1266], "clear_trees": [-4, 9, 9, 24],
		"looks": {"build": "normal", "skin": 4, "hair": "short", "hair_colour": 1, "eyes": 4, "face": "moustache"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_blue"], "tools:linen_trousers", "tools:bast_shoes"],
		"hands": {"tool": "tools:iron_shovel", "other": "", "facing": "s", "stay": true}, "pan": [0, 0, -2, 1],
		"acts": [[8, 150, "cells", _canal(-6, 2, 11), 4]], "frames_every": 126}),
	# A spring under a rock in a birch wood (#1611), its water bubbling and glinting; the player comes to it over an open
	# glade, between two ledges (close by the eastern one it hid half of them), and drinks.
	"travel-spring": CLIP.merged({"time": 0.52, "season": 0, "season_part": 0.7, "at": [512, -485], "step": Vector3(0.35, 0.0, 0.4), "thirst": 30.0,
		"clear_trees": [-4, 8, 4, 15], "mow": [-2, -4, 11, 13],
		"looks": {"build": "normal", "skin": 8, "hair": "curls", "hair_colour": 0, "eyes": 1, "on_face": "earrings"},
		"wear": ["plants:flower_wreath", ["tools:linen_shirt", "plants:dye_white"], ["tools:kilt", "plants:dye_pink"], "tools:moccasins", "tools:amber_pendant"],
		"walk": 0.35, "walk_way": [0.77, 0.64], "walk_plan": [[26, 0.205, 0.285], [48, 0.14, 0.17], [57, 0, 0]], "pan": [0, 0, 0.7, 1.0],
		"acts": [[58, 58, "tap_cell", [1, -1, 0]], [82, 82, "tap_cell", [1, -1, 0]], [106, 106, "tap_cell", [1, -1, 0]]], "frames_every": 126}),
	# The sense of ore (#1545) on a mountain ledge by night: after every blow the gold nearby glints as a star through the stone.
	"travel-ore": CLIP.merged({"time": 0.93, "moon": 0.1, "season": 1, "at": [4, -1466], "clear_trees": [5, 0, 13, 7], "pan": [0, 0, 0.5, -4.5],
		"looks": {"build": "stocky", "skin": 5, "hair": "short", "hair_colour": 4, "eyes": 4, "face": "long_beard"},
		"wear": ["tools:fur_hat", ["tools:linen_shirt", "plants:dye_green"], ["tools:leather_trousers", "plants:dye_blue"], "tools:high_boots"],
		"put": [["core:campfire", [2.0, 3.0], {"fuel": 2000.0, "near": 1}]],
		"hands": {"tool": "tools:iron_pickaxe", "other": "tools:torch", "facing": "n", "stay": true, "in_right": true},
		"vein": {"level": 9, "ledge": [1, 3, -1, 3, 9, -1], "ores": [["materials:gold_ore", 2, 2, -2], ["materials:gold_ore", 1, 2, -2],
			["materials:gold_ore", 1, 1, -2], ["materials:gold_ore", 2, 1, -2], ["materials:gold_ore", 2, 0, -2]]},
		"acts": [[11, 150, "cells", [[2, 2, -1], [1, 2, -1], [1, 1, -1], [2, 1, -1], [2, 0, -1]], 28]], "frames_every": 126}),
	# The surf (#1622) runs up over the footprints a walker leaves along a palm beach, and they are gone. The patch of clay
	# with cattails at the water's edge where they come from is sand here: it stood dark in the corner of a palm beach.
	"travel-surf": CLIP.merged({"time": 0.31, "season": 1, "at": [-1355, -2801], "gust": 1.5, "wind": 1.57,
		"pave": [["resources:sand", -9, 5, 4, 17]],
		"looks": {"build": "normal", "figure": "curvy", "skin": 3, "hair": "long", "hair_colour": 6, "eyes": 3, "face": "freckles"},
		"wear": [["tools:linen_shirt", "plants:dye_teal"], ["tools:kilt", "plants:dye_slate"], "tools:sandals", "animals:pearl_necklace"],
		"walk": 0.35, "walk_way": [1, -0.14], "walk_lead": 134, "walk_plan": [[-134, 0.203, 0.284], [-60, 0.347, -0.049], [36, 0, 0]],
		"track": -4, "surf": 2.8, "frames_every": 182}),
	# A waterfall from above (#1500): the water streaking to the lip, white down the fall, mist at its foot; the end card's scene.
	"travel-falls": CLIP.merged({"time": 0.42, "season": 1, "at": [-1212, -1691], "step": Vector3(0.13, 0.0, 0.0), "facing": "s",
		"looks": {"build": "normal", "figure": "curvy", "skin": 1, "hair": "bob", "hair_colour": 5, "eyes": 5, "on_face": "glasses"},
		"wear": [["animals:poncho", "plants:dye_purple"], "tools:leather_trousers", "tools:high_boots", "tools:bone_amulet"],
		"pan": [0, 4, 0, -6.5], "ease": 90, "stop": 150, "frames_every": 198}),
}


## The cells of a canal two cells wide and `long` cells long, from `west` cells off the player eastward, its north row
## `north` cells south of them: the south cell of each pair first.
static func _canal(west: int, north: int, long: int) -> Array:
	var out := []
	for x in long:
		out.append([west + x, -1, north + 1])
		out.append([west + x, -1, north])
	return out
