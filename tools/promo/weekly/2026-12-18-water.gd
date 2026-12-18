extends RefCounted
## The shots of the themed video «By the water» of 2026-12-18 (novelties #1398-#1429): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second, HUD hidden, close.

## What every scene has: 24 frames a second (the owner's cinematic pace), a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Shellfish in wet sand (#1398): bubbles rise from the sand by the sea, the player digs there with a shovel.
	"water-shell": CLIP.merged({"time": 0.36, "season": 1, "weather": "clear", "place": "beach", "warm": true,
		"looks": {"build": "thin", "skin": 2, "hair": "ponytail", "hair_colour": 3, "eyes": 2, "face": "freckles"},
		"wear": ["tools:straw_hat", "tools:linen_shirt", "tools:kilt", "tools:sandals", "animals:pearl_necklace"],
		"shellfish": 40, "shellfish_by": 1, "hold": ["tools:wooden_shovel", ""], "acts": [[40, 76, "swing"], [77, 120, "dig"]], "frames_every": 124}),
	# Gold panning (#1429): the player washes the sand of a hill river by the rapids in a pan, seen from the side.
	"water-pan": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "place": "rapids", "warm": true,
		"looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 1, "eyes": 1, "face": "long_beard"},
		"wear": ["tools:leather_hat", "tools:leather_vest", "tools:leather_trousers", "tools:high_boots", "tools:gold_ring"],
		"turn": 2, "clear_trees": [-6, -10, 26, 10], "pan_wash": true, "acts": [[32, 32, "front"], [80, 80, "front"]], "frames_every": 124}),
	# A message bottle washed up by a storm (#1423), lying among the flotsam on the sea's sand.
	"water-bottle": CLIP.merged({"time": 0.55, "season": 1, "weather": "partly_cloudy", "place": "beach", "warm": true,
		"looks": {"build": "normal", "figure": "curvy", "skin": 9, "hair": "curls", "hair_colour": 0, "eyes": 3, "on_face": "earrings"},
		"wear": ["tools:bandana", "tools:fiber_tunic", "tools:linen_trousers", "tools:moccasins", "tools:shell_beads"],
		"wash_up": 1.0, "lay": [["resources:message_bottle", [-4, 4]]], "walk": 0.3, "walk_way": [-1, 1], "walk_ease": [10, 26], "frames_every": 124}),
	# Crayfish traps (#1413) set on the bottom of a lake at dusk.
	"water-crayfish": CLIP.merged({"time": 0.74, "season": 1, "weather": "clear", "place": "lake", "water": 2, "ride": "tools:boat", "warm": true,
		"looks": {"build": "normal", "skin": 4, "hair": "bun", "hair_colour": 7, "eyes": 4, "face": "moustache"},
		"wear": ["tools:hood", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes", "tools:tooth_necklace"],
		"put_wet": [["tools:crayfish_trap", 0], ["tools:crayfish_trap", 1], ["tools:crayfish_trap", 2]], "frames_every": 124}),
	# A fish pond (#1422): a dug pit filled with water, fish swimming; the player lets a roach out into it.
	"water-pond": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"looks": {"build": "thin", "figure": "bust", "skin": 1, "hair": "bob", "hair_colour": 6, "eyes": 0, "on_face": "glasses"},
		"wear": ["tools:fiber_hat", "tools:apron", "tools:linen_trousers", "tools:sandals", "tools:copper_ring"],
		"clear_trees": [-8, -8, 8, 24], "pond": [-3, -5, 7, 4, 2, true], "pond_fish": [["animals:roach", 0, -3], ["animals:perch", 1, -2], ["animals:tench", -1, -3]],
		"hands": {"tool": "animals:roach", "facing": "n", "stay": true}, "acts": [[48, 48, "front"]], "frames_every": 124}),
	# Skates (#1417, smooth turns #1452): speeding up across a frozen lake, carving round to the east, coasting to a stop.
	"water-skates": CLIP.merged({"time": 0.45, "season": 3, "snow": 0.7, "weather": "clear", "at": [992, -895], "y": 21,
		"looks": {"build": "stocky", "figure": "curvy", "skin": 3, "hair": "braids", "hair_colour": 9, "eyes": 5},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:iron_skates", "tools:amber_pendant"],
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"rink": [12, 18, 36, 20], "clear_trees": [-14, -20, 38, 22], "walk": 0.45, "walk_way": [0, 1], "walk_turns": [[22, 1, 0]], "walk_stop": 60, "track": 3, "frames_every": 124}),
	# Trophy fish (#1420): boards over and beside a fireplace, the pike's weight and angler over it; the end card over it.
	"water-trophy": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "trophy_room": true,
		"looks": {"build": "normal", "skin": 7, "hair": "long", "hair_colour": 11, "eyes": 2, "face": "beard"},
		"wear": ["tools:fur_hat", "tools:linen_shirt", "tools:leather_trousers", "tools:moccasins", "tools:bone_amulet"],
		"frames_every": 196}),
}
