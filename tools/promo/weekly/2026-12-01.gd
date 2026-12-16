extends RefCounted
## The shots of the weekly video of 2026-12-01 (the week 24 November - 1 December): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 30 frames a second, HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# A tree felled with the axe (#975, #912, #916): blows until it falls whole, west across the view, its crown
	# crumpling on the ground, its shadow turning with it.
	"week-fell": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"clear_trees": [-12, 10, 12, 18], "plant": [["plants:oak", -3, -3], ["plants:birch", 7, -9], ["plants:linden", 11, -5],
			["plants:birch", -13, 1], ["plants:oak", 9, 7]],
		"bushes": [["plants:shrub", 4, -4], ["plants:raspberry", 6, 1], ["plants:shrub", -5, 3], ["plants:currant", 2, 5],
			["plants:rosehip", -2, 8], ["plants:shrub", 7, 10], ["plants:raspberry", -9, 6]],
		"looks": {"build": "stocky", "skin": 4, "hair": "short", "hair_colour": 2, "eyes": 1, "face": "beard"},
		"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "tools:iron_axe", "facing": "w", "stay": true}, "skills": {"chop": 9},
		"acts": [[10, 120, "chop", -3, -3]], "frames_every": 170}),
	# A blueprint on uneven ground levels it (#901) as it is built, block by block at the hands' pace (#920).
	"week-build": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "warm": true,
		"uneven": true, "build_mode": "draw", "stroke": false, "touch": true,
		"plant": [["plants:oak", -10, -12], ["plants:birch", 9, -13], ["plants:linden", -11, -3], ["plants:birch", 11, -6]],
		"bushes": [["plants:shrub", -7, -7], ["plants:raspberry", 8, -2], ["plants:shrub", 4, 2], ["plants:currant", -5, 1],
			["plants:rosehip", 10, -10], ["plants:shrub", -8, -12]],
		"stock": [["materials:planks", 200], ["resources:dirt", 60]],
		"looks": {"build": "thin", "figure": "bust", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 3, "face": "freckles"},
		"wear": ["tools:bandana", "tools:apron", "tools:linen_trousers", "tools:moccasins"],
		"acts": [[0, 0, "haste", 5.0], [10, 180, "build"]], "frames_every": 180}),
	# Wind waves running over a meadow's grass and ears (#909), the oaks and birches behind swaying clump by clump
	# (#915) and losing leaves to the gusts (#906); the walker on a trodden path, so the grass does not hide them.
	"week-wind": CLIP.merged({"time": 0.45, "season": 1, "weather": "partly_cloudy", "find": "meadow", "find_margin": 6,
		"gust": 2.2, "wind": PI / 4, "trodden": [12, 0, -1],
		"plant": [["plants:oak", -10, -6], ["plants:birch", -5, -7], ["plants:oak", 0, -6], ["plants:birch", 5, -7],
			["plants:oak", 10, -6], ["plants:birch", 15, -7], ["plants:oak", 20, -6]],
		"looks": {"build": "normal", "skin": 7, "hair": "curls", "hair_colour": 0, "eyes": 0, "face": "moustache"},
		"wear": ["tools:fiber_hat", "animals:poncho", "tools:linen_trousers", "tools:sandals", "tools:shell_beads"],
		"frames_every": 155}),
	# Death (#1010): the player falls on their back, one of the three falls.
	"week-death": CLIP.merged({"time": 0.6, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 8, "warm": true,
		"clear_trees": [-10, 6, 10, 18],
		"plant": [["plants:spruce", -7, -8], ["plants:birch", -2, -10], ["plants:spruce", 4, -9], ["plants:pine", 9, -7]],
		"bushes": [["plants:blueberry", -4, -2], ["plants:juniper", 4, -3], ["plants:blueberry", 5, 2], ["plants:shrub", -6, 3],
			["plants:juniper", -2, 5], ["plants:blueberry", 7, -6]],
		"looks": {"build": "thin", "skin": 2, "hair": "long", "hair_colour": 8, "eyes": 2, "on_face": "glasses"},
		"wear": ["tools:hood", "tools:leather_vest", "tools:kilt", "tools:moccasins", "tools:amber_pendant"],
		"acts": [[25, 125, "die", "back"]], "frames_every": 125}),
	# The other place for the death (#1010), to pick from: a path through ears of wild grass at a forest's edge.
	"week-death-ears": CLIP.merged({"time": 0.5, "season": 1, "weather": "clear", "edge": true, "warm": true,
		"clear_trees": [-8, -1, 8, 16], "trodden": [10, 1, -1],
		"looks": {"build": "thin", "skin": 2, "hair": "long", "hair_colour": 8, "eyes": 2, "on_face": "glasses"},
		"wear": ["tools:hood", "tools:leather_vest", "tools:kilt", "tools:moccasins", "tools:amber_pendant"],
		"acts": [[25, 125, "die", "back"]], "frames_every": 125}),
	# A grave where a dead player's sack lay (#1008): a headstone and a wooden cross on a hill at sunset, a walker
	# coming up to them.
	"week-grave": CLIP.merged({"time": 0.72, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"clear_trees": [-12, -8, 16, 16], "trodden": [16, 0],
		"put": [["core:grave_headstone", [6.0, -1.5]], ["core:grave", [9.0, -1.5]]],
		"looks": {"build": "stocky", "figure": "curvy", "skin": 9, "hair": "bun", "hair_colour": 3, "eyes": 4, "on_face": "earrings"},
		"wear": ["tools:tarred_cloak", "tools:linen_trousers", "tools:high_boots", "tools:crystal_pendant"],
		"walk": 0.25, "walk_ease": [20, 60], "track": 2, "frames_every": 125}),
	# Fog glowing warm round fires and lanterns (#934): a thick fog at night by spruces, a campfire before
	# the player, lanterns further off glowing through the fog.
	"week-fog": CLIP.merged({"time": 0.93, "season": 2, "season_part": 0.2, "moon": 0.5, "weather": "dense_fog", "find": "lawn",
		"find_margin": 8, "warm": true, "clear_trees": [-12, -2, 12, 22],
		"plant": [["plants:spruce", -9, -7], ["plants:pine", -3, -9], ["plants:spruce", 4, -8], ["plants:spruce", 10, -7]],
		"put": [["core:campfire", [0.0, 3.0], {"fuel": 2000.0, "near": 3}], ["tools:lantern", [-7.0, -4.0], {"near": 3}],
			["tools:lantern", [8.0, -5.0], {"near": 3}]],
		"looks": {"build": "normal", "figure": "bust", "skin": 5, "hair": "braids", "hair_colour": 11, "eyes": 1, "face": "war_paint"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"],
		"shadow_quality": 4, "frames_every": 155}),
	# The surf (#1006) at golden hour: waves coming in sets, breaking into white water that runs up the sand and
	# darkens it, drying from the top; the player at the water's edge, willows and oaks at the back of the beach.
	"week-surf": CLIP.merged({"time": 0.66, "season": 1, "weather": "partly_cloudy", "place": "beach", "gust": 1.2, "wind": PI / 4,
		"plant": [["plants:willow", -12, -6], ["plants:oak", -7, -8], ["plants:willow", -2, -7], ["plants:oak", 3, -8],
			["plants:willow", 8, -7], ["plants:oak", 13, -8]],
		"bushes": [["plants:shrub", -9, -5], ["plants:shrub", 0, -5], ["plants:shrub", 6, -5], ["plants:shrub", 11, -5]],
		"looks": {"build": "normal", "figure": "curvy", "skin": 3, "hair": "bob", "hair_colour": 5, "eyes": 3, "face": "blush"},
		"wear": ["tools:bandana", "tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:bracelet"],
		"frames_every": 230}),
	# A well in a log cabin's yard (#981): endless water, drawn with a bucket; the player walks up to it.
	"week-well": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "forest": true, "cabin": true, "warm": true,
		"put": [["tools:well", [1.0, 12.0]]], "stock": [["tools:bucket", 1]], "clear_path": [2, 14, 2],
		"looks": {"build": "stocky", "skin": 6, "hair": "buzz", "hair_colour": 1, "eyes": 5, "face": "long_beard"},
		"wear": ["tools:leather_hat", "tools:fiber_tunic", "tools:leg_wraps", "tools:bast_shoes", "tools:canvas_backpack"],
		"walk": 0.25, "walk_way": [0, 1], "walk_ease": [65, 100], "track": 3, "frames_every": 155}),
}
