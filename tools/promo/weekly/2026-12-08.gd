extends RefCounted
## The shots of the weekly video of 2026-12-08 (the week 1-8 December): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 30 frames a second, HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Petals falling off blossoming cherries in spring and lying under them (#1168), a gust shaking them loose.
	"week-petals": CLIP.merged({"time": 0.42, "season": 0, "season_part": 0.54, "weather": "clear", "find": "lawn",
		"find_margin": 6, "gust": 1.2, "wind": PI / 4, "clear_trees": [-14, -1, 14, 18],
		"plant": [["plants:cherry", -4, -3], ["plants:cherry", 1, -4], ["plants:apple", 5, -3], ["plants:cherry", 9, -4]],
		"looks": {"build": "thin", "figure": "bust", "skin": 2, "hair": "long", "hair_colour": 7, "eyes": 2, "face": "blush"},
		"wear": ["tools:fiber_hat", "tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:crystal_pendant"],
		"walk": 0.25, "track": 2, "frames_every": 155}),
	# The sea's shore after a storm (#1112): driftwood, seaweed, shells and amber at the water's line, the surf coming in
	# (#1006); willows, oaks and shrubs at the back of the beach, as in the swamp behind it.
	"week-beach": CLIP.merged({"time": 0.4, "season": 1, "weather": "partly_cloudy", "place": "beach", "wash_up": 1.0, "walk_way": [1, -1],
		# Along the whole shore the walk passes (north-east), not only round the start.
		"plant": [["plants:willow", -24, 17], ["plants:oak", -24, 12], ["plants:willow", -18, 11], ["plants:bird_cherry", -18, 6], ["plants:willow", -12, 5], ["plants:oak", -12, 0], ["plants:willow", -6, -1], ["plants:oak", -6, -6], ["plants:willow", 0, -7], ["plants:bird_cherry", 0, -12], ["plants:willow", 6, -13], ["plants:oak", 6, -18], ["plants:willow", 12, -19], ["plants:oak", 12, -24], ["plants:willow", 18, -25], ["plants:bird_cherry", 18, -30]],
		"bushes": [["plants:shrub", -21, 19], ["plants:shrub", -15, 13], ["plants:shrub", -9, 7], ["plants:shrub", -3, 1], ["plants:shrub", 3, -5], ["plants:shrub", 9, -11], ["plants:shrub", 15, -17], ["plants:shrub", 21, -23]],
		"looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 10, "eyes": 1, "face": "beard"},
		"wear": ["tools:bandana", "tools:fiber_tunic", "tools:leg_wraps", "tools:bast_shoes", "tools:shell_beads"],
		"walk": 0.25, "track": 2, "frames_every": 155}),
	# Moths round a campfire on a warm summer night (#1164, #1186), the grass casting the fire's shadows (#1189).
	"week-moths": CLIP.merged({"time": 0.95, "season": 1, "moon": 0.3, "air": 24.0, "weather": "clear", "find": "lawn",
		"find_margin": 6, "clear_trees": [-10, -10, 10, 14],
		"looks": {"figure": "curvy", "skin": 8, "hair": "braids", "hair_colour": 3, "eyes": 3, "on_face": "earrings"},
		"wear": ["tools:hood", "tools:leather_vest", "tools:linen_trousers", "tools:moccasins", "tools:gold_ring"],
		"put": [["core:campfire", [2.0, 1.0], {"fuel": 2000.0, "moths": true}]], "shadow_quality": 4, "frames_every": 155}),
	# Autumn leaves carried down a river (#1162), rowed through in a boat, the banks in their autumn colours (#1067).
	"week-leaves": CLIP.merged({"time": 0.42, "season": 2, "weather": "clear", "leaf_fall": 1.0, "place": "river", "water": 2, "ride": "tools:boat",
		"looks": {"build": "normal", "skin": 4, "hair": "curls", "hair_colour": 1, "eyes": 4, "face": "moustache"},
		"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:leather_trousers", "tools:high_boots", "tools:canvas_backpack"],
		"run_up": 240, "walk": 0.3, "track": 2, "frames_every": 155}),
	# Snow falling off snowy crowns walked under and in a gust (#1166), footprints in the snow (#1135).
	"week-snow": CLIP.merged({"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "find": "lawn", "find_margin": 6,
		"gust": 1.5, "wind": PI / 4, "clear_trees": [-14, 0, 14, 18],
		"plant": [["plants:spruce", 2, -1], ["plants:spruce", 5, -2], ["plants:fir", 8, -1], ["plants:spruce", -2, -2]],
		"looks": {"build": "stocky", "figure": "straight", "skin": 0, "hair": "buzz", "hair_colour": 2, "eyes": 0, "face": "long_beard"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots", "tools:wicker_bag"],
		"walk": 0.25, "track": 2, "frames_every": 155}),
	# Thin ice on a wide frozen river (#1113): the player walks onto it, slows to a stop, and it gives way.
	"week-ice": CLIP.merged({"time": 0.42, "season": 3, "weather": "clear", "at": [1309, -161], "y": 21, "snow": 0.5,
		"thin_ice": "on", "ice_deep": 3, "ice_from": 4, "walk": 0.35, "walk_ease": [25, 70], "ice_break": 115,
		"looks": {"build": "thin", "skin": 5, "hair": "bun", "hair_colour": 9, "eyes": 2, "on_face": "glasses"},
		"wear": ["tools:tarred_cloak", "tools:linen_trousers", "tools:snowshoes", "tools:tooth_necklace"],
		"frames_every": 170}),
	# The demo world (#1065): an island with a walled town, in through its gate; the end card comes over it.
	"week-town": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "world": [-2, {}], "at": [492, 1734], "step": Vector3(-3.0, 0.0, -4.0),
		"looks": {"build": "normal", "figure": "curvy", "skin": 1, "hair": "ponytail", "hair_colour": 5, "eyes": 1, "face": "freckles"},
		"wear": ["tools:gold_circlet", "tools:linen_shirt", "tools:kilt", "tools:high_boots", "tools:amber_pendant"],
		"walk": 0.2, "track": 2, "frames_every": 245}),
}
