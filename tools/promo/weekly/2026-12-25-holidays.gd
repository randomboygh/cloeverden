extends RefCounted
## The shots of the holiday video of 2026-12-25 (Christmas and the New Year): tools/promo/make_weekly.py renders them
## through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). One winter day from
## its dawn to midnight, a friend a scene; all of them meet under the spruce in the last one. 24 frames a second.

const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true,
	"shadow_quality": 4, "warm": true, "settings": {"pixel_scale": 4}, "weather": "clear", "season": 3,
	"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0]}

const FONT := {"2": ["111", "001", "111", "100", "111"], "0": ["111", "101", "101", "101", "111"],
	"7": ["111", "001", "001", "010", "010"], "6": ["111", "100", "111", "101", "111"]}

## The number `text` laid out of `item`s, 3 by 5 cells a digit, 4 cells apart, its north-west cell at [x, z].
static func digits(text: String, x: float, z: float, item: String, more := {}) -> Array:
	var out := []
	for k in text.length():
		var rows: Array = FONT[text[k]]
		for r in rows.size():
			for c in 3:
				if rows[r][c] == "1":
					out.append([item, [x + k * 4 + c, z + r], more])
	return out

## The number's lanterns lit, a digit a bell: digit `k` row by row from frame `f`.
static func lit(k: int, x: float, z: float, f: int) -> Array:
	var out := []
	for r in 5:
		out.append([f + r, "light", "tools:ice_lantern_empty", [x + k * 4 - 0.5, z + r - 0.4, x + k * 4 + 2.5, z + r + 0.4], "tools:ice_lantern"])
	return out

## The friends: looks, clothes and dyes by slot (as the company wears them); eleven of them, no two alike.
const NICK := {"looks": {"build": "stocky", "skin": 1, "hair": "short", "hair_colour": 8, "eyes": 4, "face": "long_beard"},
	"gear": {"head": "animals:wool_hat", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:leather_trousers",
		"feet": "animals:felt_boots", "back": "tools:wicker_bag"},
	"dyes": {"head": "plants:dye_red", "body": "plants:dye_red", "neck": "plants:dye_white"}}
const RUTH := {"looks": {"build": "thin", "figure": "bust", "skin": 8, "hair": "curls", "hair_colour": 0, "eyes": 1},
	"gear": {"head": "animals:wool_hat", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:linen_trousers", "feet": "animals:felt_boots"},
	"dyes": {"head": "plants:dye_yellow", "body": "plants:dye_teal", "neck": "plants:dye_yellow", "legs": "plants:dye_brown"}}
const OTTO := {"looks": {"build": "stocky", "skin": 2, "hair": "short", "hair_colour": 5, "eyes": 3, "face": "beard"},
	"gear": {"head": "tools:fur_hat", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:leather_trousers", "feet": "tools:fur_boots"},
	"dyes": {"body": "plants:dye_green", "neck": "plants:dye_red"}}
const IVY := {"looks": {"figure": "curvy", "skin": 0, "hair": "bob", "hair_colour": 7, "eyes": 4, "face": "blush"},
	"gear": {"head": "animals:wool_hat", "body": "animals:poncho", "neck": "animals:wool_scarf", "legs": "tools:linen_trousers", "feet": "tools:skates"},
	"dyes": {"head": "plants:dye_white", "body": "plants:dye_blue", "neck": "plants:dye_red", "legs": "plants:dye_slate"}}
const LEO := {"looks": {"build": "normal", "skin": 5, "hair": "buzz", "hair_colour": 0, "eyes": 0, "face": "moustache"},
	"gear": {"head": "tools:hood", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:leather_trousers", "feet": "tools:skates"},
	"dyes": {"head": "plants:dye_rust", "body": "plants:dye_rust", "neck": "plants:dye_teal"}}
const FINN := {"looks": {"build": "thin", "skin": 3, "hair": "short", "hair_colour": 6, "eyes": 3, "on_face": "glasses"},
	"gear": {"head": "animals:wool_hat", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:linen_trousers", "feet": "tools:iron_skates"},
	"dyes": {"head": "plants:dye_pink", "body": "plants:dye_slate", "neck": "plants:dye_pink", "legs": "plants:dye_brown"}}
const MAX := {"looks": {"build": "normal", "skin": 4, "hair": "short", "hair_colour": 1, "eyes": 2, "face": "moustache"},
	"gear": {"head": "tools:leather_hat", "body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:leather_trousers", "feet": "tools:high_boots"},
	"dyes": {"body": "plants:dye_gold", "neck": "plants:dye_green"}}
const ADA := {"looks": {"build": "normal", "figure": "curvy", "skin": 6, "hair": "ponytail", "hair_colour": 2, "eyes": 1, "on_face": "earrings"},
	"gear": {"head": "tools:fur_hat", "body": "animals:poncho", "neck": "animals:wool_scarf", "legs": "tools:linen_trousers", "feet": "animals:felt_boots"},
	"dyes": {"body": "plants:dye_red", "neck": "plants:dye_white", "legs": "plants:dye_brown"}}
const MAE := {"looks": {"build": "normal", "figure": "curvy", "skin": 6, "hair": "bun", "hair_colour": 8, "eyes": 1, "on_face": "glasses"},
	"gear": {"body": "animals:poncho", "legs": "tools:linen_trousers", "feet": "animals:felt_boots"},
	"dyes": {"body": "plants:dye_purple", "legs": "plants:dye_grey"}}
const JUNE := {"looks": {"figure": "bust", "skin": 3, "hair": "braids", "hair_colour": 4, "eyes": 3, "face": "freckles"},
	"gear": {"head": "animals:wool_hat", "body": "animals:wool_sweater", "legs": "tools:linen_trousers", "feet": "animals:felt_boots"},
	"dyes": {"head": "plants:dye_green", "body": "plants:dye_violet", "legs": "plants:dye_brown"}}
const GUS := {"looks": {"build": "stocky", "skin": 7, "hair": "bald", "hair_colour": 1, "eyes": 2, "face": "stubble"},
	"gear": {"body": "animals:wool_sweater", "neck": "animals:wool_scarf", "legs": "tools:leather_trousers", "feet": "tools:high_boots"},
	"dyes": {"body": "plants:dye_blue", "neck": "plants:dye_yellow"}}

## The player as `who`.
static func plays(who: Dictionary) -> Dictionary:
	var wear := []
	for slot: String in who.gear:
		wear.append([who.gear[slot], who.dyes[slot]] if who.dyes.has(slot) else who.gear[slot])
	return {"looks": who.looks, "wear": wear}

## One of the company: `who` at `at`, with what else is theirs.
static func friend(called: String, who: Dictionary, at: Array, more := {}) -> Dictionary:
	return {"name": called, "at": at, "gear": who.gear, "dyes": who.dyes, "looks": who.looks}.merged(more, true)

static func shot(who: Dictionary, own: Dictionary) -> Dictionary:
	return CLIP.merged(plays(who)).merged(own, true)


## A skater's way through frames `first`..`last`: an arc round [cx, cz], `r` cells off, from `a` to `b` degrees (0 east,
## 90 south).
static func arc(first: int, last: int, cx: float, cz: float, rx: float, rz: float, a: float, b: float) -> Array:
	var way := [first, last]
	for k in 25:
		var t := deg_to_rad(lerpf(a, b, k / 24.0))
		way.append([cx + cos(t) * rx, cz + sin(t) * rz])
	return way

static func on_arc(cx: float, cz: float, rx: float, rz: float, a: float) -> Array:
	return [cx + cos(deg_to_rad(a)) * rx, cz + sin(deg_to_rad(a)) * rz]

const LAKE := 22.0
## Before the cabin of two scenes: guelder rose and rosehip with their berries, over the spots the snow leaves bare.
const YARD_BUSHES := [["plants:viburnum", 0, 8], ["plants:rosehip", 2, 9], ["plants:viburnum", 3, 8], ["plants:juniper", -6, 9], ["plants:rosehip", 8, 10], ["plants:juniper", 1, 13]]

static var SHOTS := {
	# Dawn: home through a snowy wood with a lantern, past two deer.
	"hol-road": shot(NICK, {"time": 0.29, "dust": 1.0, "snow": 1.0, "at": [2640, 1550], "step": Vector3(6.0, 0.0, 0.0), "clear_glass": true,
		"clear_trees": [-16, -2, 80, 80], "clear_leaves": true, "mow": [-14, -5, 20, 10],
		"plant": [["plants:spruce", -9, -7, 0.5], ["plants:spruce", 0, -9, 0.6], ["plants:spruce", -4, -14], ["plants:spruce", 13, -5, 0.4],
			["plants:spruce", -1, 15, 0.35], ["plants:spruce", -3, 12, 0.3]],
		"beasts": [["animals:deer", 4.6, 3.0, "graze"], ["animals:deer", 9.4, 2.0, "graze", "free"]], "beasts_hold": true,
		"walks": [[-72, 146, [13.0, 0.0]]], "does": [[-60, "hold", "tools:lantern"]], "run_up": 75,
		"eye": {"at": [6.2, 0.0], "walks": [[-20, 150, [9.4, 0.0]]]}, "frames_every": 132}),
	# Forenoon: snowmen before a cabin.
	"hol-snowman": shot(RUTH, {"time": 0.315, "snow": 1.0, "at": [3248, -878], "cabin": true, "no_lights": true, "clear_glass": true,
		"clear_trees": [-15, -3, 15, 28], "clear_leaves": true, "mow": [-10, -4, 10, 14], "run_up": 45, "bushes": YARD_BUSHES,
		"walks": [[-44, -43, [-4.5, 1.7]], [36, 66, [-1.4, 2.4]]],
		"does": [[-30, "face", [1, 0]], [12, "reach", [-3.2, 1.6]], [30, "set", "plants:snowman", [-3.2, 1.6]], [36, "face", [0, 0]], [67, "face", [1, 0]],
			[72, "reach", [0.0, 1.8]], [90, "set", "plants:snowman", [0.0, 1.8]], [97, "face", [0, 1]], [99, "gesture", "clap", 60]],
		"company": [friend("Otto", OTTO, [4.5, 1.7], {"face": [-1, 0], "walks": [[64, 88, [1.4, 2.4]]],
			"does": [[42, "reach", [3.2, 1.6]], [60, "set", "plants:snowman", [3.2, 1.6]], [89, "face", [-1, 0]], [98, "face", [0, 1]], [103, "gesture", "clap", 60]]})],
		"eye": {"at": [0.4, -0.6]}, "frames_every": 132}),
	# Noon: three skaters round an ice swan on a lake.
	"hol-skate": shot(RUTH, {"time": 0.42, "snow": 0.7, "at": [992, -895], "y": 21, "rink": [4, 7, 44, 20], "bank": [4, -24, 40, -8, 2.4], "clear_glass": true,
		"clear_trees": [-4, -26, 44, 22], "clear_leaves": true, "mow": [4, -24, 40, -8],
		"plant": [["plants:spruce", 14, -12, 0.5], ["plants:spruce", 19, -14], ["plants:birch", 24, -11], ["plants:spruce", 28, -13, 0.6], ["plants:spruce", 33, -11, 0.4], ["plants:spruce", 23, -18]],
		"does": [[-44, "set", "tools:ice_swan", [LAKE, 0.0]]],
		"company": [friend("Ivy", IVY, on_arc(LAKE + 0.5, 0.5, 4.6, 3.8, 200), {"strides": [30, 12], "walks": [arc(-44, 140, LAKE + 0.5, 0.5, 4.6, 3.8, 200, 560)]}),
			friend("Leo", LEO, on_arc(LAKE + 0.5, 0.5, 4.6, 3.8, 80), {"strides": [30, 12], "walks": [arc(-44, 140, LAKE + 0.5, 0.5, 4.6, 3.8, 80, 440)]}),
			friend("Finn", FINN, on_arc(LAKE + 0.5, 0.5, 4.6, 3.8, 320), {"strides": [30, 12], "walks": [arc(-44, 140, LAKE + 0.5, 0.5, 4.6, 3.8, 320, 680)]})],
		"eye": {"at": [LAKE + 0.5, -1.5]}, "frames_every": 132}),
	# The golden hour: a wreath and a garland on a log cabin's wall.
	"hol-deck": shot(MAX, {"time": 0.725, "snow": 0.8, "at": [3248, -878], "cabin": true, "no_lights": true, "clear_glass": true,
		"clear_trees": [-15, -3, 15, 28], "clear_leaves": true, "mow": [-10, -4, 10, 14], "run_up": 45, "bushes": YARD_BUSHES,
		"put": [["plants:snowman", [-3.2, 3.6]], ["plants:snowman", [0.0, 4.2]], ["plants:snowman", [7.4, 3.8]]],
		"walks": [[-44, -43, [2.2, -1.6]], [44, 66, [2.0, 0.8]]],
		"does": [[-30, "face", [0, -1]], [18, "reach", [1.0, -3.0]], [30, "hang", "plants:spruce_wreath", [1.0, -3.0]], [44, "face", [0, 0]], [67, "face", [0, -1]],
			[90, "hang", "tools:lantern", [2.0, -3.0]], [98, "face", [0, 1]], [103, "gesture", "clap", 60]],
		"company": [friend("Ada", ADA, [4.6, -1.6], {"face": [0, -1], "walks": [[68, 88, [4.0, 0.8]]],
			"does": [[48, "reach", [5.4, -3.0]], [60, "hang", "plants:spruce_garland", [5.4, -3.0]], [89, "face", [0, -1]], [90, "hang", "tools:lantern", [-2.0, -3.0]], [100, "face", [0, 1]],
				[107, "gesture", "clap", 60]]})],
		"eye": {"at": [2.2, -0.8]}, "frames_every": 132}),
	# Evening: by the fireplace.
	"hol-hearth": shot(MAE, {"time": 0.715, "weather": "snow", "clouds": 0.3, "snow": 0.8, "at": [600, -855], "forest": true, "home": [15, 10], "run_up": 45, "clear_glass": true,
		"put": [["tools:fireplace", [0.0, -4.0], {"fuel": 1300.0}], ["plants:spruce_wreath", [-2.0, -4.0]], ["plants:spruce_garland", [-5.0, -4.0]], ["plants:spruce_garland", [3.0, -4.0]],
			["tools:rug_large", [-1.0, -2.0], {"text": "made"}],
			["tools:table", [4.0, -2.0], {"top": ["tools:table_candle", "tools:table_bread", "tools:table_jug", "tools:table_cups"], "top_lit": 1}],
			["tools:wooden_chair", [6.0, -2.0], {"turn": 3}], ["tools:wooden_bench", [-6.0, -2.0], {"turn": 1}]],
		"walks": [[-44, -43, [-3.0, 0.4]]], "does": [[-30, "hold", "tools:pipe"], [-22, "face", [1, 1]], [-20, "gesture", "play_pipe", 300]],
		"company": [friend("June", JUNE, [3.2, 0.9], {"face": [-1, 1], "does": [[-20, "gesture", "play_gusli", 300]]}),
			friend("Gus", GUS, [0.4, 1.5], {"face": [0, -1], "does": [[-20, "gesture", "sit", 300]]})],
		"beasts": [["animals:cat", 0.6, -0.6, "rest"]],
		"eye": {"at": [0.0, -0.5]}, "frames_every": 132}),
	# Midnight under the spruce.
	"hol-tree": shot(NICK, {"time": 0.95, "moon": 0.5, "snow": 1.0, "at": [2656, 1553], "dust": 1.0, "clear_glass": true, "ui_size": 4,
		"clear_trees": [-12, -14, 12, 30], "clear_leaves": true, "mow": [-10, -12, 10, 14], "beasts": [],
		"plant": [["plants:spruce", 0, -2, 0.4]], "hud_only": ["names"], "run_up": 45,
		"put": [["tools:lantern", [0.0, -4.0]], ["tools:pillow", [-1.2, -0.8], {"text": "plants:dye_red"}], ["tools:pillow", [1.2, -0.8], {"text": "plants:dye_gold"}], ["tools:pillow", [3.2, -1.2], {"text": "plants:dye_blue"}],
			["tools:pillow", [-3.2, -1.2], {"text": "plants:dye_green"}],
			["tools:ice_deer", [-7.0, -4.0]], ["tools:ice_swan", [6.0, -4.0]]] + digits("2027", -7.0, 2.0, "tools:ice_lantern_empty"),
		"walks": [[-44, -43, [0.0, 0.7]]],
		"does": [[-30, "face", [0, 1]], [-30, "hold", "tools:lantern"], [126, "say", "Happy New Year!", 72]]
			+ lit(0, -7.0, 2.0, 30) + lit(1, -7.0, 2.0, 60) + lit(2, -7.0, 2.0, 90) + lit(3, -7.0, 2.0, 120),
		"aurora_rise": [110, 190, 0.15, 1.0],
		"company": [friend("", GUS, [-12.5, -1.0], {"gear": GUS.gear.merged({"head": "animals:wool_hat"}), "dyes": GUS.dyes.merged({"head": "plants:dye_red"}), "walks": [[-24, 26, [-8.4, -0.8]]], "does": [[27, "face", [0, 1]]]}), friend("", IVY, [-5.95, -0.8]),
			friend("", FINN, [5.95, -0.8]), friend("", JUNE, [12.0, -1.0], {"walks": [[-16, 32, [8.4, -0.8]]], "does": [[33, "face", [0, 1]], [170, "gesture", "wave", 60]]}),
			friend("", RUTH, [-11.4, 0.8], {"hold": "tools:lantern", "walks": [[-30, 24, [-7.2, 0.5]]], "does": [[25, "face", [0, 1]], [134, "gesture", "clap", 64]]}),
			friend("", OTTO, [-4.7, 0.6], {"does": [[176, "gesture", "wave", 60]]}), friend("", MAE, [-2.2, 0.7], {"does": [[156, "gesture", "clap", 64]]}),
			friend("", LEO, [2.2, 0.7], {"does": [[164, "gesture", "clap", 60]]}), friend("", ADA, [4.7, 0.6], {"does": [[146, "gesture", "clap", 64]]}),
			friend("", MAX, [11.8, 0.8], {"hold": "tools:lantern", "walks": [[-20, 36, [7.2, 0.5]]], "does": [[37, "face", [0, 1]], [131, "gesture", "wave", 64]]})],
		"eye": {"at": [0, -1.4]}, "frames_every": 276}),
}
