extends RefCounted
## The shots of the themed video «Hunting & survival» (2026-12-22): a scene a novelty of the game since the videos of
## 2026-12-18, tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. All that is done in them is done by
## the action button and the game's own rules (the acts "hold", "work", "lure", "days").

## What every scene has: 24 frames a second, a clip without the interface, the land settled first, close up (×7 on
## 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "warm": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# #1615, #1629: a hunter comes quietly into an autumn glade, draws the bow till the wedge is narrow and pale blue,
	# the deer he aims at outlined, and lets go.
	"hunt-bow": CLIP.merged({"time": 0.5, "season": 2, "season_part": 0.3, "weather": "clear", "at": [262, -620],
		"looks": {"build": "normal", "skin": 3, "hair": "short", "hair_colour": 4, "eyes": 3, "face": "stubble"},
		"wear": ["tools:leather_hat", "tools:leather_vest", "tools:leather_trousers", "tools:high_boots"],
		"clear_trees": [-3, -4, 24, 19], "clear_leaves": true, "mow": [-4, -5, 26, 12],
		"hands": {"tool": "tools:composite_bow", "other": "tools:arrow", "facing": "e", "stay": true},
		"walk": 0.22, "walk_way": [1, 0], "walk_pace": [[14, 1.0], [32, 0.0], [108, 0.0], [124, 1.0]], "track": 3,
		"beasts": [["animals:deer", 13, -1, "eat", "", 6]], "acts": [[37, 84, "hold"]], "frames_every": 158}),
	# #1615, #1629: a boar warned in vain charges; the sword held on fills its arc and strikes as he is near.
	"hunt-blow": CLIP.merged({"time": 0.5, "season": 1, "season_part": 0.5, "weather": "clear", "place": "forest", "edge": true,
		"step": Vector3(-2.0, 0.0, 4.0),
		"looks": {"build": "stocky", "figure": "curvy", "skin": 6, "hair": "braids", "hair_colour": 5, "eyes": 2, "face": "war_paint"},
		"wear": [["tools:linen_shirt", "plants:dye_blue"], "tools:kilt", "tools:fur_boots", "tools:tooth_necklace"],
		"clear_trees": [-11, -4, 14, 22], "clear_leaves": true, "mow": [-11, -4, 14, 12],
		"hands": {"tool": "tools:steel_sword", "other": "", "facing": "e", "stay": true},
		"beasts": [["animals:boar", 10.8, 1, "warn", "", 24]],
		"acts": [[2, 2, "go", "animals:boar", 6.5, 1.0], [20, 110, "hold", 2.6], [58, 58, "provoke", "animals:boar"]], "frames_every": 110}),
	# #1499: a pickaxe on stone, then on a rowan of this maple wood: the axe comes to the hand by itself.
	"hunt-tool": CLIP.merged({"time": 0.42, "season": 0, "season_part": 0.6, "weather": "clear", "place": "mountain",
		"clear_trees": [-9, -7, 10, 20], "clear_leaves": true, "plant": [["plants:rowan", 5, -1]], "mow": [-2, 0, 8, 2],
		"looks": {"build": "normal", "figure": "straight", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 1, "face": "freckles"},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_brown"], "tools:moccasins"],
		"hands": {"tool": "tools:copper_pickaxe", "other": "", "facing": "e", "stay": true},
		"stock": [["tools:iron_axe", 1]],
		"walk": 0.3, "walk_way": [1, 0], "walk_pace": [[34, 0.0], [42, 1.0], [52, 1.0], [62, 0.0]], "run_up": 8, "walk_lead": 8, "track": 2,
		"acts": [[9, 19, "work", 1, -1, 1], [21, 31, "work", 2, -1, 1], [62, 122, "chop", 2, -1], [124, 124, "turn", "s"]], "frames_every": 158}),
	# #1410: a winter night by a taiga pond, a fire on its shore; a burbot comes to the bait at a hole in the ice. The flat stone
	# keeps off a snow mound the fire would light up.
	"hunt-burbot": CLIP.merged({"time": 0.95, "moon": 0.5, "season": 3, "snow": 1.0, "weather": "clear", "at": [1780, 1611],
		"holes": [[1, 2], [2, 2], [1, 3], [2, 3]], "pave": [["core:stone", -4, 1, -4, 1]], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": {"build": "stocky", "skin": 1, "hair": "bun", "hair_colour": 8, "eyes": 0, "face": "beard"},
		"wear": [["animals:wool_hat", "plants:dye_red"], ["animals:wool_sweater", "plants:dye_blue"], "tools:leather_trousers", "animals:felt_boots"],
		"clear_trees": [-10, 1, 10, 24], "mow": [-10, -3, 10, 14],
		"hands": {"tool": "tools:winter_rod", "other": "", "facing": "s", "stay": true},
		"stock": [["tools:bait", 4]], "drops": [["animals:burbot", -0.7, 2.1], ["animals:burbot", -1.6, 3.2]],
		"put": [["core:campfire", [-4.8, 2.9], {"fuel": 2300.0, "near": 1}]],
		"acts": [[8, 9, "hold"], [28, 28, "lure", "animals:burbot", 1.0, 3.6], [95, 96, "hold"], [103, 103, "take", "animals:burbot"]],
		"frames_every": 158}),
	# #1518: a castaway on a palm beach: the days fly by, and each night changes him: longer hair, thinner, a beard; the sun
	# tans him on the way.
	"hunt-life": CLIP.merged({"time": 0.4, "season": 1, "season_part": 0.2, "weather": "clear", "at": [-3104, -2978], "moon": 0.35, "gust": 0.3, "wind": PI / 4, "no_leaves": true,
		"looks": {"build": "normal", "skin": 2, "hair": "buzz", "hair_colour": 0, "eyes": 2, "face": "stubble"},
		"looks_life": {"weight": 0.52, "home": 1, "sun": 0.15, "face_days": 0.6, "face_seen": "stubble", "hair_days": 5.6, "hair_seen": "buzz"},
		"wear": [["tools:linen_trousers", "plants:dye_red"], "tools:shell_beads"], "put": [["core:campfire", [2.6, 1.0], {"near": 1}]],
		"hands": {"tool": "", "other": "", "facing": "s", "stay": true},
		"acts": [[24, 151, "days", 3.1, 20.0]], "frames_every": 290}),
}
