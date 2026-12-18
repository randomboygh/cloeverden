extends RefCounted
## The shots of the themed video «Nature» of 2026-12-18 (the novelties of #1352-#1439, one of six themed videos):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md,
## «The weekly video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second (the json's `fps`), HUD hidden, close.
## From summer through autumn to a winter night.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), shadows high.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Shaking a tree by hand (#1403): an oak in summer sways, a wasp nest drops (its rare chance made certain for the
	# shot) and the swarm comes out at the shaker.
	"nature-nest": CLIP.merged({"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "warm": true,
		"trees": ["plants:oak"],
		"looks": {"build": "thin", "skin": 2, "hair": "short", "hair_colour": 3, "eyes": 2, "face": "stubble"},
		"wear": ["tools:straw_hat", "tools:linen_shirt", "tools:leather_trousers", "tools:bast_shoes"],
		"shake_tree": -1, "nest": true, "slow": 1.0, "acts": [[20, 20, "shake"]], "frames_every": 200}),
	# The insect net (#1406): on a summer meadow the net swings and takes a butterfly out of the air.
	"nature-net": CLIP.merged({"time": 0.45, "season": 1, "weather": "clear", "find": "lawn", "find_margin": 7, "warm": true,
		"looks": {"build": "normal", "figure": "bust", "skin": 1, "hair": "braids", "hair_colour": 2, "eyes": 3, "face": "freckles"},
		"wear": ["plants:wild_wreath", "tools:fiber_tunic", "tools:kilt", "tools:sandals", "tools:shell_beads"],
		"hands": {"tool": "animals:cord_net", "other": "tools:glow_lamp_empty", "facing": "e"},
		"beasts": [["animals:butterfly", 2, 0, "wander"], ["animals:butterfly", 4, -3, "wander", "free"],
			["animals:butterfly", -3, -2, "wander", "free"]],
		"acts": [[60, 60, "front", "e"]], "frames_every": 160}),
	# Fireflies in a jar (#1405): a calm summer night on a lawn, the fireflies about; the empty jar swung after them
	# until it catches them (#1442 keeps it in the hand), then it blinks yellow-green and lights the one who holds it.
	"nature-fireflies": CLIP.merged({"time": 0.95, "season": 1, "moon": 1.0, "weather": "clear", "find": "lawn",
		"find_margin": 6, "warm": true, "gust": 0.0,
		"looks": {"build": "stocky", "skin": 6, "hair": "bob", "hair_colour": 0, "eyes": 1, "on_face": "glasses"},
		"wear": ["tools:gold_circlet", "animals:poncho", "tools:linen_trousers", "tools:moccasins", "tools:crystal_pendant"],
		"hands": {"tool": "tools:glow_lamp_empty", "other": "animals:cord_net", "facing": "s"},
		"acts": [[24, 24, "front", "s", "tools:glow_lamp_empty"], [46, 46, "front", "s", "tools:glow_lamp_empty"],
			[68, 68, "front", "s", "tools:glow_lamp_empty"], [90, 90, "front", "s", "tools:glow_lamp_empty"]],
		"frames_every": 165}),
	# Flowers over ore (#1427): a patch of goldbloom on a meadow, gold in the stone under it.
	"nature-ore": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:goldbloom", "warm": true,
		"looks": {"build": "thin", "figure": "curvy", "skin": 8, "hair": "long", "hair_colour": 7, "eyes": 4, "on_face": "nose_ring"},
		"wear": ["tools:bandana", "tools:leather_vest", "tools:linen_trousers", "tools:high_boots", "tools:gold_ring", "tools:leather_bag"],
		"hands": {"tool": "tools:stone_pickaxe", "facing": "s", "stay": true}, "frames_every": 150}),
	# Autumn mushrooms (#1408): a glade of felled trees in autumn woods, honey fungus by the stumps and the trunks,
	# the wave of the first half of autumn.
	"nature-mushrooms": CLIP.merged({"time": 0.42, "season": 2, "season_part": 0.4, "weather": "clear", "forest": true,
		"gust": 0.3, "wind": PI / 4, "clear_trees": [-7, -7, 7, 14], "felled": [[-5, -4], [5, -2], [-2, 4]],
		"looks": {"build": "normal", "skin": 4, "hair": "curls", "hair_colour": 5, "eyes": 0, "face": "beard"},
		"wear": ["tools:leather_hat", "tools:tarred_cloak", "tools:leather_trousers", "tools:high_boots", "tools:wicker_bag"],
		"frames_every": 155}),
	# Leaves follow the wind (#1374): an autumn birch grove, the wind rising from a breeze to a gale, more leaves off the crowns.
	"nature-leaves": CLIP.merged({"time": 0.5, "season": 2, "season_part": 0.6, "weather": "clear", "place": "birch_grove",
		"woods": true, "wind": PI / 4, "gust": 0.2, "gusts": [[50, 1.0], [100, 2.5]], "clear_trees": [-7, -6, 7, 14],
		"trodden": [12, 1, 0],
		"looks": {"build": "stocky", "figure": "bust", "skin": 3, "hair": "ponytail", "hair_colour": 9, "eyes": 2, "face": "blush"},
		"wear": ["tools:fiber_hat", "tools:apron", "tools:leg_wraps", "tools:bast_shoes", "tools:amber_pendant"],
		"frames_every": 160}),
	# Northern lights (#1400): a clear winter night over the tundra, the curtains rippling over the snow; the end
	# card comes over it.
	"nature-aurora": CLIP.merged({"time": 0.97, "season": 3, "weather": "clear", "place": "tundra", "aurora": 1.0, "moon": 0.0,
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "warm": true,
		"looks": {"build": "stocky", "skin": 9, "hair": "buzz", "hair_colour": 1, "eyes": 5, "face": "long_beard"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots", "tools:tooth_necklace"],
		"frames_every": 260}),
}
