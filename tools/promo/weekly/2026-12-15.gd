extends RefCounted
## The shots of the weekly video of 2026-12-15 (the week 8-15 December): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 30 frames a second, HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Musical instruments (#1337) and the notes rising over players who play (#1365): a band of three, each dressed
	# their own way (a flower wreath and a kilt on the pipe; a mohawk, a vest and a feather on the drum; a hood,
	# a poncho and glasses on the gusli).
	"week-music": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true,
		"team": "band", "melody": "tools:pipe", "frames_every": 170,
		"looks": {"figure": "curvy", "skin": 1, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": ["plants:flower_wreath", "tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:shell_beads", "tools:bracelet"],
		"band": [
			[{"body": "tools:leather_vest", "legs": "tools:leather_trousers", "feet": "tools:high_boots",
				"neck": "tools:tooth_necklace", "ornament": "tools:hair_feather"},
				{"build": "stocky", "skin": 7, "hair": "mohawk", "hair_colour": 11, "eyes": 1, "face": "beard"}],
			[{"head": "tools:hood", "body": "animals:poncho", "legs": "tools:linen_trousers", "feet": "tools:moccasins",
				"neck": "tools:amber_pendant"},
				{"build": "thin", "figure": "bust", "skin": 4, "hair": "long", "hair_colour": 9, "eyes": 4, "on_face": "glasses"}]]}),
	# A dry thunderstorm (#1286): lightning, and the forest burning at night.
	"week-fire": CLIP.merged({"time": 0.92, "season": 1, "weather": "dry_storm", "forest": true, "warm": true,
		"looks": {"build": "stocky", "skin": 5, "hair": "short", "hair_colour": 8, "eyes": 5, "face": "long_beard"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"],
		"clear_trees": [-16, 2, 16, 30], "wildfire_set": {"trees": 5, "at": [0, -4]},
		"strikes": [12, 110], "frames_every": 170}),
	# Tents (#1342) in the rain at dusk, the player between them, a campfire before them casting the tents' and the
	# player's real shadows («very high» shadows; a downpour would put the fire out), lightning striking near and the lightning striking near.
	"week-tent": CLIP.merged({"time": 0.75, "season": 1, "moon": 1.0, "weather": "rain", "find": "lawn", "find_margin": 6,
		"warm": true, "looks": {"figure": "bust", "skin": 9, "hair": "bun", "hair_colour": 0, "eyes": 2, "on_face": "earrings"},
		"wear": ["tools:tarred_cloak", "tools:linen_trousers", "tools:high_boots"],
		"step": Vector3(0.0, 0.0, -2.5),
		"put": [["tools:tent", [3.0, -2.0]], ["tools:hide_tent", [-3.0, -2.0]], ["core:campfire", [0.0, 3.0], {"fuel": 2000.0}]],
		"shadow_quality": 4, "strikes": [15, 70, 125], "frames_every": 155}),
	# Paved roads (#1345): the setts from a log cabin's door down to the yard with a bell and a smokehouse, the player walking it.
	"week-roads": CLIP.merged({"time": 0.42, "season": 1, "forest": true, "cabin": true, "warm": true,
		"looks": {"build": "thin", "skin": 3, "hair": "ponytail", "hair_colour": 4, "eyes": 3, "face": "scar"},
		"wear": ["tools:bandana", "tools:leather_vest", "tools:kilt", "tools:moccasins", "tools:canvas_backpack"],
		"pave": [["materials:paving", -1, 1, 1, 15], ["materials:paving", -4, 16, 4, 18]],
		"put": [["tools:bell", [-3.0, 14.0]], ["animals:smokehouse", [3.0, 14.0], {"fuel": 2000.0}]], "clear_path": [2, 24, 3],
		"walk": 0.25, "walk_way": [0, 1], "track": 3, "frames_every": 155}),
	# Weather signs (#1348): weather vanes under a red sunset before a storm, the wind veering round.
	"week-vane": CLIP.merged({"time": 0.71, "season": 1, "weather": "partly_cloudy", "find": "lawn", "find_margin": 6, "warm": true,
		"looks": {"build": "normal", "skin": 6, "hair": "curls", "hair_colour": 0, "eyes": 0, "face": "moustache"},
		"wear": ["tools:leather_hat", "animals:poncho", "tools:linen_trousers", "tools:high_boots", "tools:copper_ring"],
		"wind": 0.0, "wind_turn": [PI * 0.9, 20, 130], "gust": 0.8, "ahead": [["storm", 0.3]], "weather_left": 0.2,
		"clear_trees": [-6, -8, 6, 2], "put": [["tools:weather_vane", [2.0, -2.0]], ["tools:weather_vane", [-2.0, -3.0]]],
		"frames_every": 155}),
	# Water lilies drift apart before a boat (#1361), grown thick for the shot.
	"week-lilies": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 2, "nudge": [0, 13],
		"looks": {"build": "normal", "figure": "curvy", "skin": 0, "hair": "bob", "hair_colour": 6, "eyes": 4, "on_face": "dark_glasses"},
		"wear": ["tools:fiber_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:sandals", "tools:amber_pendant"],
		"lilies": 0.8, "ride": "tools:boat", "walk": 0.4, "walk_way": [0, 1], "track": 2, "frames_every": 155}),
	# Smokehouse (#1326) at dusk, smoke from its ridge; the video's end card comes over it.
	"week-smoke": CLIP.merged({"time": 0.78, "season": 1, "find": "meadow", "warm": true,
		"looks": {"build": "stocky", "figure": "bust", "skin": 8, "hair": "buzz", "hair_colour": 1, "eyes": 1, "face": "war_paint"},
		"wear": ["tools:apron", "tools:leather_trousers", "tools:bast_shoes", "tools:bone_amulet"],
		"put": [["animals:smokehouse", [1.0, -3.0], {"fuel": 2000.0}]], "frames_every": 245}),
}
