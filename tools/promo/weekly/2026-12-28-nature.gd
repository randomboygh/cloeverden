extends RefCounted
## The shots of the themed video «Nature» of 2026-12-28 (the novelties of #1769-#1992, one of seven videos):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md,
## «The weekly video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second, HUD hidden, close.

const CELL := 0.5

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), shadows high.
const CLIP := {"frames_ms": 0, "settle": true, "warm": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# The trees grown anew (#1989) with their new trunks and bark (#1992): a walk along birches, pines, an oak and a poplar.
	"nature-trees": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "at": [574, -917], "gust": 0.4,
		"clear_trees": [-14, -16, 42, 16], "clear_leaves": true, "mow": [-14, -10, 42, 8],
		"plant": [["plants:pine", -7, -4], ["plants:oak", 0, -7], ["plants:birch", 7, -5], ["plants:poplar", 13, -5], ["plants:pine", 19, -4],
			["plants:birch", 24, -6], ["plants:oak", 31, -7], ["plants:poplar", 38, -5]], "aside": [0, -3],
		"looks": {"build": "normal", "skin": 2, "hair": "ponytail", "hair_colour": 3, "eyes": 2, "face": "freckles"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_red"], "tools:high_boots"],
		"walk": 0.36, "walk_way": [1, 0], "track": 1, "frames_every": 150}),
	# Spots of sun in the trees' shade, a ray falling into each (#1964): a summer morning at the edge of a wood.
	"nature-spots": CLIP.merged({"time": 0.36, "season": 1, "weather": "clear", "clouds": 0.0, "at": [910, -335], "step": Vector3(-3.0, 0.0, -1.5), "gust": 0.3,
		"looks": {"build": "thin", "skin": 4, "hair": "curls", "hair_colour": 1, "eyes": 4},
		"wear": [["tools:bandana", "plants:dye_yellow"], ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_red"], "tools:high_boots"],
		"walk": 0.27, "walk_way": [1, 0], "track": 1, "frames_every": 150}),
	# Shores and beds in smooth lines (#1968): a boat along the bend of a lake with water lilies.
	"nature-shores": CLIP.merged({"time": 0.46, "season": 1, "weather": "clear", "clouds": 0.0, "at": [-1584, 499], "y": 21, "ride": "tools:boat", "ride_way": [1, 0.3], "ride_from": [-1584, 499], "aside": [0, -3],
		"looks": {"build": "stocky", "skin": 3, "hair": "short", "hair_colour": 6, "eyes": 1, "face": "beard"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_blue"], "tools:sandals"],
		"walk": 0.4, "walk_way": [1, 0.3], "track": 2, "frames_every": 150}),
	# Diving (#1911): down to the sea's bed among fish, rays of light and bubbles.
	"nature-dive": CLIP.merged({"time": 0.46, "season": 1, "weather": "clear", "clouds": 0.0, "at": [-5303, -801], "water": 5,
		"looks": {"build": "thin", "skin": 4, "hair": "bun", "hair_colour": 7, "eyes": 5},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_yellow"]],
		"film": _dive, "walk": 0.6, "walk_way": [1, 0], "track": 1, "frames_every": 170}),
	# Leaves come off the crowns, fall and stay on the ground (#1873): a maple glade in the middle of autumn.
	"nature-leaves": CLIP.merged({"time": 0.42, "season": 2, "season_part": 0.5, "weather": "clear", "clouds": 0.0, "gust": 0.84, "wind": PI / 2, "run_up": 150, "at": [262, -620],
		"clear_trees": [-14, -4, 34, 25], "clear_leaves": true, "litter": true, "mow": [-12, -3, 30, 8],
		"plant": [["plants:birch", 9, -6], ["plants:maple", 16, -6], ["plants:red_maple", 24, -6]],
		"looks": {"build": "normal", "skin": 1, "hair": "long", "hair_colour": 2, "eyes": 0, "face": "blush"},
		"wear": [["animals:wool_hat", "plants:dye_blue"], ["animals:wool_sweater", "plants:dye_green"], "tools:leather_trousers", "tools:high_boots"],
		"walk": 0.35, "walk_way": [1, 0], "track": 1, "frames_every": 150}),
	# The low winter sun (#1935): long blue shadows over the snow at noon.
	"nature-winter": CLIP.merged({"time": 0.44, "season": 3, "snow": 1.0, "weather": "clear", "clouds": 0.0, "at": [2656, 1553],
		"clear_trees": [-18, -4, 60, 70], "clear_leaves": true, "clear_glass": true, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"plant": [["plants:spruce", -6, 25], ["plants:spruce", 3, 23], ["plants:spruce", 11, 25], ["plants:spruce", 19, 23], ["plants:spruce", 27, 25],
			["plants:spruce", 35, 23], ["plants:spruce", 43, 25]],
		"looks": {"build": "stocky", "skin": 5, "hair": "braids", "hair_colour": 4, "eyes": 3},
		"wear": [["animals:wool_hat", "plants:dye_red"], ["animals:wool_sweater", "plants:dye_yellow"], "tools:leather_trousers", "tools:fur_boots"],
		"walk": 0.4, "walk_way": [1, 0], "track": 1, "frames_every": 200}),
}


## The dive: fish put round the swimmer, down at the 20th frame.
static func _dive(f, i: int) -> void:
	var m = f.main
	if f.first:
		for o: Array in [["animals:cod", 4, 3], ["animals:cod", 6, 2], ["animals:cod", 9, 4], ["animals:cod", 11, -3], ["animals:cod", 13, 1]]:
			var at: Vector3 = m.player.position + Vector3(o[1], 0.0, o[2]) * CELL
			at.y = m.session.wildlife.water_top(at.x, at.z)
			if is_finite(at.y):
				m.session.wildlife._add(o[0], at, -1)
	if i == 20:
		m.player.body.dives = true
