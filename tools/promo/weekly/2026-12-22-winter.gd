extends RefCounted
## The shots of the themed video «Winter» of 2026-12-22 (the winter novelties of PRs #1440-#1630):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. The day goes on from scene to scene:
## a frosty morning, the forenoon by the water, a red evening, a night by the fire. 24 frames a second (the week's `fps`).

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16),
## high-quality shadows, nobody chilled (no frost over the screen).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"shadow_quality": 4, "warm": true, "settings": {"pixel_scale": 4}, "weather": "clear",
	"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0]}
const FUR := ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"]

static var SHOTS := {
	# Hoarfrost (#1483): the grass, the fence and the roof's rows of tiles of a yard in autumn, white after a clear
	# night; the morning goes by in the five seconds and takes it.
	"winter-hoarfrost": CLIP.merged({"time": 0.285, "day_lapse": [0.285, 0.47, 14, 120], "sun_steps": 0, "season": 2, "hoar": 1.0,
		"forest": true, "cabin": true, "no_lights": true, "step": Vector3(0.0, 0.0, 1.0),
		"looks": {"build": "normal", "figure": "bust", "skin": 2, "hair": "braids", "hair_colour": 2, "eyes": 4, "face": "blush"},
		"wear": [["tools:hood", "plants:dye_blue"], ["animals:poncho", "plants:dye_red"], "tools:leather_trousers", "tools:high_boots"],
		"garden": {"fence": [-7, -15, 9, 6], "wicket": [-3, 6], "open": true, "yard": true, "cut": [-9, -2, 10, 8]},
		"plant": [["plants:birch", -9, -21], ["plants:maple", 9, -22]],
		"bushes": [["plants:rosehip", -6, 2], ["plants:currant", -6, -3], ["plants:currant", 5, 2]],
		"put": [["tools:stool", [1.0, 0.0]], ["tools:rain_barrel", [-3.0, -3.0]], ["tools:barrel", [-4.0, -3.0]],
			["tools:wooden_bench", [3.0, -3.0]], ["plants:compost_bin", [7.0, 1.0]]],
		"drops": [["tools:bucket", -3.6, -1.6], ["tools:watering_can", 4.6, -1.2]],
		"tap_prop": "tools:stool", "frames_every": 136}),
	# Snow that sparkles underfoot and diamond dust in the air (#1485): a walk over a glade of the taiga at sunrise, no
	# tree far to the south-east, where the low sun stands (its long shadow would put the sparks out).
	"winter-sparkle": CLIP.merged({"time": 0.278, "season": 3, "snow": 1.0, "air": -22.0, "at": [2656, 1553],
		"looks": {"build": "stocky", "skin": 1, "hair": "short", "hair_colour": 5, "eyes": 4, "face": "long_beard"},
		"wear": FUR, "clear_trees": [-12, -4, 90, 70], "clear_leaves": [-12, -4, 34, 26], "mow": [-8, -4, 24, 6],
		"walk": 0.4, "track": 1, "frames_every": 136}),
	# Open water steaming in the frost (#1530): two anglers on the ice in the middle of a lake, one at a hole, one at the
	# edge of the polynya, the haze drifting over the dark water; the camera glides slowly up to them. The player stands
	# where the ice is thick (thin ice breaks under them in a few seconds, not under one only drawn).
	"winter-steam": CLIP.merged({"time": 0.285, "season": 3, "snow": 0.47, "air": -20.0, "at": [-1565, 513], "y": 21,
		"looks": {"build": "thin", "skin": 8, "hair": "curls", "hair_colour": 0, "eyes": 1, "face": "stubble"},
		"wear": [["tools:hood", "plants:dye_ochre"], ["animals:poncho", "plants:dye_teal"], "tools:leather_trousers", "tools:fur_boots"],
		"on_ice": [[2, 0]], "hands": {"tool": "tools:winter_rod", "facing": "e", "stay": true}, "cast": "wait",
		"team": "away", "away": [["", 0, [-7, 2], {"head": "tools:hood", "body": "animals:poncho", "legs": "tools:leather_trousers",
			"feet": "tools:fur_boots"}, {"build": "normal", "figure": "bust", "skin": 1, "hair": "long", "hair_colour": 6, "eyes": 4,
			"face": "freckles"}, "", "", [0, 1], ["tools:winter_rod", ""], {"head": "plants:dye_rust", "body": "plants:dye_green"}, [-7, 6]]],
		"drops": [["tools:bucket", -1.2, 0.6], ["animals:perch", -0.6, 1.4]],
		"pan": [0, -3, -3.5, 5.5], "ease": 70, "frames_every": 136}),
	# Berries after the frost (#1523): guelder rose with its red bunches on bare twigs by a frozen pond in a birch
	# grove; she comes down between two bushes and picks one, then the other, the camera gliding on slowly along the
	# pond (she stands still for most of the clip).
	"winter-berries": CLIP.merged({"time": 0.3, "season": 3, "snow": 0.6, "at": [3272, -1352],
		"looks": {"build": "thin", "figure": "bust", "skin": 0, "hair": "bob", "hair_colour": 7, "eyes": 3},
		"wear": [["tools:hood", "plants:dye_green"], "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"],
		"clear_trees": [-11, 2, 11, 32], "clear_leaves": true, "mow": [-10, -1, 4, 10],
		"bushes": [["plants:viburnum", 2, 6], ["plants:viburnum", -2, 6], ["plants:viburnum", 2, 1], ["plants:viburnum", -3, 0],
			["plants:rosehip", -5, 10], ["plants:viburnum", 7, 12]],
		"plant": [["plants:rowan", -6, -3]],
		"walk": 0.4, "walk_way": [0, 1], "walk_ease": [14, 34], "acts": [[42, 42, "front", "e"], [87, 87, "front", "w"]],
		"pan": [2.5, 1.0], "frames_every": 136}),
	# Ripe crops stand above the snow (#1541): a fenced kitchen garden before a log cabin at sunset; he comes down the
	# path between the beds and takes what he needs.
	"winter-crops": CLIP.merged({"time": 0.73, "season": 3, "snow": 0.6, "at": [3248, -878], "cabin": true, "no_lights": true,
		"looks": {"build": "normal", "skin": 4, "hair": "short", "hair_colour": 8, "eyes": 5, "face": "moustache"},
		"wear": [["tools:leather_hat", "plants:dye_brown"], ["animals:poncho", "plants:dye_ochre"], "tools:leather_trousers",
			"tools:high_boots"],
		"clear_trees": [-15, -3, 15, 28], "clear_leaves": true,
		"garden": {"fence": [-8, -3, 9, 13], "wicket": [0, -3], "open": true, "cut": [-10, -4, 11, 15]},
		"ripe_beds": [[-6, -2, 5, 2, "plants:cabbage_seeds"], [-6, 1, 5, 2, "plants:beet_seeds"],
			[-6, 4, 5, 2, "plants:pumpkin_seeds"], [-6, 7, 5, 2, "plants:cabbage_seeds"],
			[2, -2, 6, 2, "plants:carrot_seeds"], [2, 1, 6, 2, "plants:cabbage_seeds"],
			[2, 4, 6, 2, "plants:sunflower_seeds"], [2, 7, 6, 2, "plants:carrot_seeds"],
			[-6, 10, 14, 2, "plants:sunflower_seeds"]],
		"walk": 0.4, "walk_way": [0, 1], "walk_ease": [14, 34],
		"acts": [[40, 40, "front", "w"], [70, 70, "front", "w"], [101, 101, "front", "e"]], "frames_every": 136}),
	# Two by a campfire (#1520) at night, one with a cold (#1557): she comes to the fire, sneezes and sits down to warm
	# herself. The end card lies over the last seconds.
	"winter-fire": CLIP.merged({"time": 0.95, "moon": 0.6, "season": 3, "snow": 1.0, "at": [2640, 1550],
		"looks": {"build": "normal", "figure": "curvy", "skin": 3, "hair": "ponytail", "hair_colour": 4, "eyes": 3, "face": "blush"},
		"wear": [["animals:wool_hat", "plants:dye_violet"], ["animals:wool_sweater", "plants:dye_green"], "animals:wool_scarf",
			"tools:leather_trousers", "animals:felt_boots"],
		"clear_trees": [-8, -2, 8, 27], "clear_leaves": true,
		"put": [["core:campfire", [0.0, 6.0], {"fuel": 2000.0}], ["tools:hide_tent", [4.0, 0.0]], ["tools:tent", [-4.0, 0.0]]],
		"team": "away", "away": [["", 0, [-2.5, 5.5], {"head": "tools:fur_hat", "body": "animals:wool_sweater",
			"legs": "tools:leather_trousers", "feet": "tools:fur_boots"}, {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 1,
			"eyes": 1, "face": "long_beard"}, "", "sit", [1, 0], ["", ""], {"body": "plants:dye_blue"}]],
		"walk": 0.4, "walk_way": [0, 1], "walk_ease": [8, 26],
		"acts": [[48, 84, "gesture", "sneeze"], [96, 260, "gesture", "sit"]], "frames_every": 244}),
}
