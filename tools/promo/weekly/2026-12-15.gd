extends RefCounted
## The shots of the weekly video of 2026-12-15 (the week 8-15 December): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 30 frames a second, HUD hidden, close.

const DRESSED := ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"]
## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Musical instruments (#1337) and the notes rising over players who play (#1365).
	"week-music": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true,
		"team": "band", "melody": "tools:pipe", "frames_every": 170}),
	# A dry thunderstorm (#1286): lightning, and the forest burning at night.
	"week-fire": CLIP.merged({"time": 0.92, "season": 1, "weather": "dry_storm", "forest": true, "warm": true,
		"wear": DRESSED, "clear_trees": [-16, 2, 16, 30], "wildfire_set": {"trees": 5, "at": [0, -4]},
		"strikes": [12, 110], "frames_every": 170}),
	# Tents (#1342) in the rain.
	"week-tent": CLIP.merged({"time": 0.5, "season": 1, "weather": "downpour", "find": "lawn", "find_margin": 6, "warm": true,
		"wear": DRESSED, "put": [["tools:tent", [2.0, -3.0]], ["tools:hide_tent", [-3.0, -3.0]]],
		"frames_every": 155}),
	# Paved roads and boardwalks (#1345): the player walks east along the setts.
	"week-roads": CLIP.merged({"time": 0.42, "season": 1, "roads": true, "warm": true, "wear": DRESSED,
		"step": Vector3(-6.0, 0.0, 1.5), "walk": 0.25, "track": 2, "frames_every": 155}),
	# Weather signs (#1348): a weather vane under a red sunset before a storm.
	"week-vane": CLIP.merged({"time": 0.71, "season": 1, "weather": "partly_cloudy", "find": "lawn", "find_margin": 6, "warm": true,
		"wear": DRESSED, "wind": 0.0, "gust": 0.8, "ahead": [["storm", 0.3]], "weather_left": 0.2,
		"put": [["tools:weather_vane", [2.0, -2.0]], ["tools:weather_vane", [-2.0, -3.0]]], "frames_every": 155}),
	# Water lilies drift apart before a boat (#1361), grown thick for the shot.
	"week-lilies": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 2,
		"lilies": 0.8, "ride": "tools:boat", "wear": DRESSED, "walk": 0.6, "walk_way": [0, 1], "track": 2, "frames_every": 155}),
	"week-lilies-swamp": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "place": "swamp", "water": 2,
		"lilies": 0.8, "ride": "tools:boat", "wear": DRESSED, "walk": 0.6, "walk_way": [0, 1], "track": 2, "frames_every": 155}),
	# Smokehouse (#1326) at dusk, smoke from its ridge; the video's end card comes over it.
	"week-smoke": CLIP.merged({"time": 0.78, "season": 1, "find": "lawn", "find_margin": 6, "warm": true, "wear": DRESSED,
		"put": [["animals:smokehouse", [1.0, -3.0], {"fuel": 2000.0}]], "frames_every": 245}),
}
