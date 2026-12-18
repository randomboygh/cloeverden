extends RefCounted
## The shots of the themed video «holidays and yard» of the big week 8-18 December: tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly
## video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second (cinematic, the owner's rule), HUD hidden, close.

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), shadows
## of high quality (the owner's rule).
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"settings": {"pixel_scale": 4}}

## The banners' cloths (tools/banner; Picture's text: dyes, then a digit a point), made-up neutral designs: a river
## of two white waves on teal, a gold diamond on violet, three brown peaks on ochre.
const TEAL_RIVER := "plants:dye_teal,plants:dye_white,plants:dye_ochre;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222244442222222444442422224422224422224222224244442222222244442222222222222222222222222222222222222222222222222222222222222244442222222444442422224422224422224222224244442222222244442222222222222222222222222222222222222222222222222222222888888888888888888888888888888888888888888888888"
const VIOLET_DIAMOND := "plants:dye_violet,plants:dye_gold;222222222222222222222222222222222222222442222222222222444422222222222445544222222222445555442222222244555544222222222445544222222222224444222222222222244222222222222222222222222222222222222222"
const OCHRE_PEAKS := "plants:dye_ochre,plants:dye_brown;222222222222222222222222222222222222222222222222222222225222222222222222522222222222222555222222222522555552252222252555555525222255555555555552255555555555555555555555555555555555555555555555"

static var SHOTS := {
	# A kite (#1418) on a summer meadow: launched in a breeze, it climbs higher as the wind freshens (eased in small steps: a
	# sudden change of the wind made the kite jump in one frame).
	"yard-kite": CLIP.merged({"time": 0.42, "season": 1, "weather": "partly_cloudy", "find": "meadow", "warm": true,
		"looks": {"build": "thin", "figure": "straight", "skin": 2, "hair": "ponytail", "hair_colour": 6, "eyes": 2, "face": "freckles"},
		"wear": ["tools:bandana", "tools:linen_shirt", "tools:linen_trousers", "tools:sandals", "tools:shell_beads"],
		"mow": [-8, -6, 8, 6], "wind": -PI / 4, "gust": 0.45, "hands": {"tool": "tools:kite", "facing": "n", "launch": true},
		"gusts": [[20, 0.450], [22, 0.452], [24, 0.458], [26, 0.467], [28, 0.479], [30, 0.495], [32, 0.514], [34, 0.535], [36, 0.559], [38, 0.586], [40, 0.614], [42, 0.645], [44, 0.677], [46, 0.711], [48, 0.746], [50, 0.782], [52, 0.820], [54, 0.858], [56, 0.897], [58, 0.936], [60, 0.975], [62, 1.014], [64, 1.053], [66, 1.092], [68, 1.130], [70, 1.168], [72, 1.204], [74, 1.239], [76, 1.273], [78, 1.305], [80, 1.336], [82, 1.364], [84, 1.391], [86, 1.415], [88, 1.436], [90, 1.455], [92, 1.471], [94, 1.483], [96, 1.492], [98, 1.498], [100, 1.500]], "frames_every": 150}),
	# Carved pumpkin lanterns (#1411) glowing on an autumn meadow at dusk round the player: three, not to light the whole glade.
	"yard-pumpkins": CLIP.merged({"time": 0.8, "season": 2, "moon": 0.6, "weather": "clear", "find": "lawn", "find_margin": 6, "warm": true,
		"clear_trees": [-10, -10, 10, 16], "mow": [-7, -6, 7, 6],
		"looks": {"build": "stocky", "skin": 6, "hair": "curls", "hair_colour": 5, "eyes": 1, "face": "stubble"},
		"wear": ["tools:hood", "tools:tarred_cloak", "tools:leather_trousers", "tools:high_boots", "tools:wicker_bag"],
		"put": [["plants:pumpkin_lantern", [-3.0, -2.0], {"near": 2}], ["plants:pumpkin_lantern", [3.0, -1.0], {"near": 2}],
			["plants:pumpkin_lantern", [-1.0, 3.0], {"near": 2}]],
		"frames_every": 138}),
	# A wind chime (#1397) swinging in a fresh wind and a sundial's shadow in the late-morning sun before a log cabin; the player stands by.
	"yard-garden": CLIP.merged({"time": 0.4, "season": 1, "weather": "clear", "forest": true, "cabin": true, "warm": true,
		"looks": {"build": "normal", "figure": "curvy", "skin": 8, "hair": "bun", "hair_colour": 10, "eyes": 3, "on_face": "nose_ring"},
		"wear": ["plants:wild_wreath", "tools:fiber_tunic", "tools:kilt", "tools:bast_shoes", "tools:silver_ring"],
		"wind": 0.3, "gust": 1.0,
		"put": [["tools:wind_chime", [-3.0, -1.0], {"near": 2}], ["tools:sundial", [3.0, -1.0], {"near": 2}]], "frames_every": 138}),
	# Team banners (#1430), three sizes, painted, blowing out as the wind veers round.
	"yard-banner": CLIP.merged({"time": 0.45, "season": 1, "weather": "partly_cloudy", "find": "lawn", "find_margin": 7, "warm": true,
		"looks": {"build": "stocky", "figure": "bust", "skin": 3, "hair": "braids", "hair_colour": 0, "eyes": 4, "face": "war_paint"},
		"wear": ["tools:leather_hat", "tools:leather_vest", "tools:leather_trousers", "tools:fur_boots", "tools:tooth_necklace", "tools:hair_feather"],
		"wind": 0.0, "gust": 1.0, "wind_turn": [PI * 0.3, 16, 120], "clear_trees": [-12, -12, 12, 8], "mow": [-8, -7, 8, 6],
		"put": [["tools:banner_large", [-4.0, -3.0], {"text": TEAL_RIVER}], ["tools:banner", [0.0, -4.0], {"text": VIOLET_DIAMOND}],
			["tools:banner", [4.0, -3.0], {"text": OCHRE_PEAKS}]],
		"frames_every": 138}),
	# A spruce wreath and a garland (#1411) on a log cabin's wall in winter; the player walks along it.
	"yard-wreath": CLIP.merged({"time": 0.7, "season": 3, "snow": 0.8, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"forest": true, "cabin": true,
		"looks": {"build": "normal", "skin": 1, "hair": "short", "hair_colour": 7, "eyes": 0, "face": "beard"},
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots", "tools:leather_bag"],
		"step": Vector3(-1.5, 0.0, 0.0), "hang_near": [["plants:spruce_wreath", 2, -3], ["plants:spruce_garland", 8, -3]],
		"walk": 0.2, "walk_way": [1, 0], "track": 1, "frames_every": 138}),
	# Floating lanterns (#1411) on a lake on a summer night, a boat drifting among them; the end card comes over it.
	"yard-floating": CLIP.merged({"time": 0.9, "season": 1, "moon": 0.5, "weather": "clear", "place": "lake", "water": 2, "nudge": [0, 13],
		"looks": {"build": "thin", "figure": "bust", "skin": 5, "hair": "long", "hair_colour": 11, "eyes": 3, "on_face": "earrings"},
		"wear": ["plants:flower_wreath", "animals:poncho", "tools:linen_trousers", "tools:moccasins", "animals:pearl_necklace"],
		"wind": 0.0, "gust": 0.1, "ride": "tools:boat", "walk": 0.25, "walk_way": [0, 1], "track": 2,
		"put_float": [["tools:floating_lantern", [-2.0, -1.0]], ["tools:floating_lantern", [2.0, 1.0]], ["tools:floating_lantern", [-3.0, 3.0]],
			["tools:floating_lantern", [1.0, 4.0]], ["tools:floating_lantern", [3.0, 6.0]], ["tools:floating_lantern", [-1.0, 7.0]],
			["tools:floating_lantern", [-4.0, 8.0]], ["tools:floating_lantern", [2.0, 9.0]]],
		"frames_every": 196}),
}
