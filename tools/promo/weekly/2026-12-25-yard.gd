extends RefCounted
## The shots of the themed video «Yard and home» of 2026-12-25 (the yard's and the home's novelties of PRs #1701-#1756):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. The animals live by the game's own rules
## from the first frame; what the player does goes through taps and the build mode's own input (the clip's `acts`,
## tools/shot/shot_yard_clip.gd, shot_build_clip.gd). A beat of the music is 12 frames, and what happens falls on the beats.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "touch": true, "settings": {"pixel_scale": 4}}


static var SHOTS := {
	# Hens (#1701): the coop's birds come out one after another as the day breaks, the rooster crows, the chicks are
	# about, and the brown hen gets grain out of the hand.
	"yard-hens": {"time": 0.31, "season": 1, "at": [869, -284],
		"looks": {"build": "normal", "figure": "curvy", "skin": 1, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["tools:bandana", "plants:dye_yellow"], ["tools:linen_shirt", "plants:dye_teal"], ["tools:kilt", "plants:dye_brown"], "tools:bast_shoes"],
		"stock": [["plants:grain", 20]], "hold": ["", "plants:grain"], "face": "s",
		"clear_trees": [-11, -10, 16, 34], "clear_leaves": true, "level": [-14, -20, 14, 22], "houses": [["core:house", 3, -11]],
		"pave": [["resources:path", 0, -7, 1, -7], ["resources:path", 1, -6, 2, -4]],
		"garden": {"fence": [-8, -6, 8, 9], "gaps": [[1, -6], [2, -6]], "wicket": [3, 9], "cut": [-11, -8, 11, 12]},
		"cam_hold": [0, 0],
		"put": [["animals:coop_house", [-6, -4]], ["animals:feeder", [4, -3], {"store": [["plants:grain", 60]]}],
			["animals:waterer", [6, 1], {"water": 0.8}], ["animals:nest", [-7, 3], {"store": [["animals:egg", 3]]}]],
		"flock": [["animals:rooster", "wild", 3.4, 1.2, {}], ["animals:hen", "red", -5, -2, {"coop": true}],
			["animals:hen", "white", -5, -2, {"coop": true}], ["animals:hen", "speckled", -5, -2, {"coop": true}],
			["animals:hen", "black", -5, -2, {"coop": true}], ["animals:hen", "wild", 1.2, 4.0, {}],
			["animals:chick", "red", 2.2, 4.8, {}], ["animals:chick", "white", 0.2, 5.0, {}], ["animals:chick", "black", 1.4, 5.8, {}]],
		"acts": [[0, 66, "awake"], [12, 12, "call", 0], [12, 12, "out", 1, [-2, 1]], [30, 30, "out", 2, [-4, 2]], [48, 48, "out", 3, [-1, -1]],
			[66, 66, "out", 4, [-5, 4]], [80, 80, "tend", 5]],
		"frames_every": 132}.merged(CLIP),
	# A sheep's fleece (#1751): the shepherd shears the white ewe, the black one and the one with a black face, a bar of the
	# music each; the lambs play round.
	"yard-shear": {"time": 0.38, "season": 1, "at": [548, -145],
		"looks": {"build": "stocky", "figure": "straight", "skin": 3, "hair": "short", "hair_colour": 4, "eyes": 3, "face": "beard"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hold": ["", "tools:iron_shears"], "face": "n",
		"clear_trees": [-10, -14, 26, 34], "clear_leaves": true, "level": [-13, -28, 13, 20], "houses": [["core:barn", 0, -18]],
		"garden": {"fence": [-8, -8, 8, 10], "wicket": [3, 10], "cut": [-11, -11, 11, 14]}, "mow": [-12, -8, 12, 20],
		"cam_hold": [0, -2],
		"put": [["animals:haystack", [-5, -7], {"store": [["resources:fiber", 400]], "near": 2}], ["animals:waterer", [6, -5], {"water": 0.9}]],
		"flock": [["animals:sheep", "white", 1.6, -2.6, {}], ["animals:sheep", "black", -4.0, 1.6, {}],
			["animals:sheep", "faced", 5.0, 2.6, {}], ["animals:ram", "wild", -5.6, -3.6, {"flip": true}],
			["animals:lamb", "white", 3.6, -3.8, {}], ["animals:lamb", "black", -2.6, 3.8, {}], ["animals:lamb", "faced", 2.8, 5.6, {}]],
		"acts": [[0, 0, "grown", 0, 1.05], [0, 0, "grown", 1, 1.05], [0, 0, "grown", 2, 1.05], [0, 0, "awake", 3, 4, 5, 6],
			[8, 8, "tend", 0], [41, 41, "tend", 1], [80, 80, "tend", 2], [30, 30, "call", 4]],
		"frames_every": 132}.merged(CLIP),
	# The whistle (#1717): the flock rests all over an evening meadow; a whistle, and all of it gets up, comes running and
	# goes with its owner.
	"yard-whistle": {"time": 0.68, "season": 0, "at": [674, -88],
		"looks": {"build": "thin", "figure": "straight", "skin": 5, "hair": "curls", "hair_colour": 0, "eyes": 1},
		"wear": [["tools:hood", "plants:dye_violet"], ["tools:linen_shirt", "plants:dye_pink"], ["tools:linen_trousers", "plants:dye_violet"], "tools:moccasins"],
		"hold": ["", ""], "face": "s", "clear_trees": [-12, -12, 12, 34], "mow": [-11, -16, 11, 18], "cam_hold": [0, 0], "walk": 0.0,
		"flock": [["animals:sheep", "white", -6.0, -8.0, {"asleep": true}], ["animals:sheep", "wild", 7.0, -6.0, {}],
			["animals:sheep", "black", 6.0, 9.0, {"asleep": true}], ["animals:ram", "wild", -7.5, 5.0, {}],
			["animals:lamb", "white", -4.6, -9.0, {"asleep": true}], ["animals:lamb", "faced", 7.4, 7.6, {}],
			["animals:hen", "red", -5.0, 10.0, {}], ["animals:hen", "white", 3.4, -9.0, {}], ["animals:hen", "speckled", 8.0, 1.6, {}],
			["animals:rooster", "red", -8.0, -2.0, {}], ["animals:chick", "red", -4.0, 11.0, {}]],
		"acts": [[0, 0, "awake"], [12, 12, "whistle"], [74, 132, "go", [[74, 0, 0], [131, 0.8, 8.0], [132, 0.8, 8.0]]]],
		"frames_every": 132}.merged(CLIP),
	# A wolf by night (#1751): the gate was left open, and it comes in for the sheep asleep; the shepherd goes at it with a
	# torch, it makes off, and the gate is shut.
	"yard-wolf": {"time": 0.94, "moon": 0.95, "season": 1, "at": [365, -335],
		"looks": {"build": "normal", "figure": "straight", "skin": 2, "hair": "long", "hair_colour": 6, "eyes": 4, "face": "moustache"},
		"wear": [["tools:hood", "plants:dye_red"], ["animals:poncho", "plants:dye_red"], "tools:leather_trousers", "tools:fur_boots"],
		"hold": ["tools:torch", ""], "face": "s", "beasts": [],
		"clear_trees": [-12, -20, 14, 36], "clear_leaves": true, "level": [-13, -22, 13, 26], "houses": [["core:timber_house", 0, -12]],
		"garden": {"fence": [-8, -4, 8, 14], "wicket": [0, 14], "open": true, "cut": [-10, -8, 10, 22]},
		"cam_hold": [0, 5], "walk": 0.0,
		"put": [["animals:haystack", [-6, -2], {"store": [["resources:fiber", 400]], "near": 2}]],
		"flock": [["animals:sheep", "white", 1.6, 8.6, {"asleep": true, "rough": true}], ["animals:sheep", "faced", 5.2, 4.4, {"asleep": true, "rough": true}],
			["animals:sheep", "wild", -5.0, 9.4, {"asleep": true, "rough": true}], ["animals:lamb", "white", 3.0, 9.4, {"asleep": true, "rough": true}]],
		"acts": [[0, 0, "raid", 0, "animals:wolf", [-0.5, 16.5]], [45, 70, "go", [[45, 0, 0], [68, 0, 6], [70, 0, 6]]],
			[76, 100, "go", [[76, 0, 6], [99, -0.4, 12.5], [100, -0.4, 12.5]]], [102, 102, "tap", [0, 0, 14]]],
		"frames_every": 132}.merged(CLIP),
	# A house on a slope (#1703): the finger draws a terrace out over the drop, its posts run down to the ground by
	# themselves; built, and the owner walks out on it.
	"yard-slope": {"time": 0.42, "season": 2, "season_part": 0.4, "at": [-1160, -736],
		"looks": {"build": "normal", "figure": "straight", "skin": 4, "hair": "ponytail", "hair_colour": 6, "eyes": 2, "face": "stubble"},
		"wear": [["tools:leather_hat", "plants:dye_brown"], ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_grey"], "tools:high_boots"],
		"build_mode": "draw", "stroke": false, "skills": {"build": 10}, "warm": true, "walk": 0.0, "beasts": [],
		"clear_trees": [-12, -14, 10, 30], "clear_leaves": true, "litter": true, "mow": [-11, -14, 11, 16],
		"flights": [[0, "plane", Vector3i(-5, 4, -9), Vector3i(4, 4, -4), 1, "materials:cut_stone", false, true],
			[0, "square", Vector3i(-5, 5, -9), Vector3i(4, 5, -4), 3, "materials:log_wall"],
			[2, "roof", Vector3i(-5, 8, -9), Vector3i(4, 8, -4), 1, "materials:roof_green"],
			[0, "plane", Vector3i(-4, 4, -3), Vector3i(3, 4, -2), 1, "materials:planks", false, true]],
		"set_in": [["tools:door", [0, 5, -4]], ["tools:window_2x2", [-3, 6, -4]], ["tools:window_2x2", [2, 6, -4]]],
		"stand_on": [-1, 5, -3], "face": "s", "cam_hold": [1, 1],
		"acts": [[0, 0, "shape", "plane", {"block": "materials:planks", "height": 1}],
			[6, 40, "finger", [[6, -2.5, 0.0, 2.6], [36, 4.5, 0.0, 6.5], [40, 4.5, 0.0, 6.5]]], [44, 84, "raise", 3],
			[80, 118, "go", [[80, 0, 0], [116, 0.5, 5], [118, 0.5, 5]]]],
		"frames_every": 132}.merged(CLIP),
	# Supper over a campfire (#1756): another piece of meat goes on its stick and browns with the others by itself, the stew
	# boils over the fire beside, the cook sits down to wait.
	"yard-cook": {"time": 0.81, "moon": 0.55, "season": 1, "at": [219, -1571],
		"looks": {"build": "normal", "figure": "bust", "skin": 6, "hair": "bun", "hair_colour": 1, "eyes": 1, "on_face": "earrings"},
		"wear": [["animals:wool_sweater", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hold": ["", ""], "face": "s", "clear_trees": [-12, -14, 16, 34], "clear_leaves": true, "level": [-13, -20, 13, 20],
		"mow": [-12, -20, 12, 20], "houses": [["core:timber_house", 2, -13]], "cam_hold": [2, -1], "skills": {"cook": 10}, "no_marks": true, "walk": 0.0,
		"pave": [["resources:path", 1, -7, 2, -2], ["resources:sand", 0, -1, 4, 4], ["resources:sand", -1, 0, 5, 3], ["resources:sand", -2, 1, 6, 2]],
		"put": [["core:campfire", [0, 1], {"fuel": 1300.0}], ["core:campfire", [4, 1], {"fuel": 1300.0}]],
		"laid": {"at": "core:campfire", "lay": [["animals:perch", 1, "", 0.3, [["resources:branch", 5]]], ["animals:raw_meat", 1, "", 0.2, [["resources:branch", 5]]],
			["animals:raw_meat", 4, "animals:meat_stew", 0.3, [["resources:branch", 5], ["plants:turnip", 5], ["plants:carrot", 5],
				["tools:waterskin_full", 5], ["tools:pot", 1]], 1]], "closed": true},
		"acts": [[12, 12, "lay", "core:campfire", ["animals:raw_meat", 1, "", 0.05, [["resources:branch", 5]]]],
			[24, 50, "go", [[24, 0, 0], [48, 2.4, -1.6], [50, 2.4, -1.6]]], [52, 53, "face", [[52, "s"]]], [54, 204, "gesture", "sit"]],
		"frames_every": 204}.merged(CLIP),
}
