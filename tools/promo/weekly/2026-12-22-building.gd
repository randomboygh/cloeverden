extends RefCounted
## The shots of the themed video «Building» of 2026-12-22 (the building novelties of PRs #1440-#1630):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. What is built is built through the
## game's own build mode by the clip's `acts` (tools/shot/shot_build_clip.gd), many blocks a frame. A scene is 6.5 s
## (156 frames), a bar of the music 24 frames, and what happens falls on the bars. Outdoors the camera is turned an
## eighth (`turn` 1), so a house shows its south wall lower left and its east wall lower right.


## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"season": 1, "weather": "clear", "warm": true, "walk": 0.0, "settings": {"pixel_scale": 4}}
## What the scenes in the build mode have besides: everything opened, drawn by finger, the grass cut round the site.
const BUILD := {"turn": 1, "build_mode": "draw", "stroke": false, "touch": true, "skills": {"build": 10},
	"clear_trees": [-13, -14, 20, 26], "mow": [-15, -16, 14, 12]}


## The floor and the walls, three levels of `item`, of a house `w` by `d` cells whose north-west corner is at x, z.
static func walls(x: int, z: int, w: int, d: int, item: String) -> Array:
	return [[0, "plane", Vector3i(x, -1, z), Vector3i(x + w - 1, -1, z + d - 1), 1, "materials:planks"],
		[0, "square", Vector3i(x, 0, z), Vector3i(x + w - 1, 0, z + d - 1), 3, item]]


## The player turned from the mirror to us at frame `at`, on the bell's answer to the flute, and back to it for the
## next look.
static func turn_round(at: int) -> Array:
	return [at, at + 15, "face", [[at, "ne"], [at + 1, "e"], [at + 2, "se"], [at + 3, "s"],
		[at + 12, "sw"], [at + 13, "w"], [at + 14, "nw"], [at + 15, "n"]]]


static var SHOTS := {
	# A house of the ready blueprints (#1623) at dusk: laid by a finger, it grows out of the ground while the player
	# walks round it to the door; its windows light up, then the lanterns by the door.
	"building-blueprint": {"time": 0.745, "season": 2, "season_part": 0.4, "at": [1066, -490], "beasts": [],
		"looks": {"build": "stocky", "figure": "straight", "skin": 4, "hair": "short", "hair_colour": 1, "eyes": 2, "face": "beard"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_white"], "tools:high_boots"],
		"cam_hold": [-5.1, -6.1],
		"acts": [[0, 0, "ready", "core:house"],
			[2, 24, "finger", [[2, -1.5, 0.0, -1.5], [20, -4.5, 0.0, -5.5], [24, -4.5, 0.0, -5.5]]], [26, 116, "raise", 3],
			[30, 134, "go", [[30, 0, 0], [92, -3.5, -1.4], [106, -3.5, -1.4], [130, -7.0, -2.0], [134, -7.0, -2.0]]],
			[120, 120, "light", "tools:lantern", [-8, 1, -3], 1], [128, 128, "light", "tools:lantern", [-6, 1, -3], 1],
			[136, 136, "tap", [-7, 0, -4]]],
		"frames_every": 160}.merged(BUILD).merged(CLIP),
	# Roofs in one stroke along the walls (#1563, #1616): a gable of red tiles over a log house, then a hipped green
	# one over a white house beside it.
	"building-roofs": {"time": 0.36, "season": 0, "at": [910, -335], "beasts": [],
		"looks": {"build": "thin", "figure": "bust", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 4, "face": "blush"},
		"wear": ["tools:fiber_hat", ["tools:linen_shirt", "plants:dye_violet"], ["tools:linen_trousers", "plants:dye_white"], "tools:high_boots"],
		"cam_hold": [-4.6, -6.1],
		"flights": walls(-8, -3, 7, 5, "materials:log_wall") + walls(-4, -10, 7, 5, "materials:whitewash"),
		"set_in": [["tools:door", [-7, 0, 1]], ["tools:window_2x2", [-5, 1, 1]], ["tools:window_2x2", [-2, 1, -2]],
			["tools:door", [-3, 0, -6]], ["tools:window_2x2", [-1, 1, -6]], ["tools:window_2x2", [2, 1, -9]]],
		"acts": [[0, 0, "shape", "roof", {"roof": 2, "block": "materials:roof_tiles"}],
			[2, 24, "finger", [[2, -7.5, 3.0, -2.5], [22, -1.5, 3.5, 1.5], [24, -1.5, 3.5, 1.5]]], [26, 66, "raise", 1],
			[48, 72, "go", [[48, 0, 0], [71, 1, -3], [72, 1, -3]]],
			[72, 72, "shape", "roof", {"roof": 3, "block": "materials:roof_green"}],
			[74, 96, "finger", [[74, -3.5, 3.0, -9.5], [94, 2.5, 3.5, -5.5], [96, 2.5, 3.5, -5.5]]], [98, 140, "raise", 1]],
		"frames_every": 160}.merged(BUILD).merged(CLIP),
	# A copy of one's own house (#1612): the finger draws the box round it, carries its ghost beside it, turns it
	# three quarters and mirrors it, so the two face each other; then the copy is built.
	"building-copy": {"time": 0.62, "at": [745, -470], "beasts": [],
		"looks": {"build": "normal", "figure": "straight", "skin": 6, "hair": "curls", "hair_colour": 0, "eyes": 1, "face": "beard"},
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:sandals"],
		"cam_hold": [-4.2, -4.8],
		"flights": walls(-9, -2, 6, 5, "materials:brick")
			+ [[2, "roof", Vector3i(-9, 3, -2), Vector3i(-4, 3, 2), 1, "materials:roof_slate"]],
		"set_in": [["tools:door", [-8, 0, 2]], ["tools:window_2x2", [-6, 1, 2]], ["tools:window_1x2", [-4, 1, 0]]],
		"acts": [[0, 0, "copy"], [4, 24, "finger", [[4, -9.5, 0.0, 3.5], [22, -2.5, 0.0, -2.5], [24, -2.5, 0.0, -2.5]]],
			[60, 60, "turn"], [68, 68, "turn"], [76, 76, "turn"], [88, 88, "mirror"],
			[25, 100, "finger", [[25, -6.0, 0.0, 0.5], [30, -6.0, 0.0, 0.5], [54, 0.5, 0.0, -6.0], [100, 0.5, 0.0, -6.0]]],
			[102, 142, "raise", 4], [92, 130, "go", [[92, 0, 0], [128, 1.6, -1.6], [130, 1.6, -1.6]]]],
		"frames_every": 160}.merged(BUILD).merged(CLIP),
	# The mirror (#1515): a new look a bar, tried on before the glass and shown to us from all sides; after the last one
	# the player bows, down on the bar. (`home` [w, h]: a log home open above; its floor is x -6..6, z -4..3 round the player.)
	"building-mirror": {"time": 0.36, "season": 2, "season_part": 0.4, "forest": true, "home": [15, 10], "at": [1066, -490],
		"looks": {"build": "thin", "figure": "bust", "skin": 1, "hair": "short", "hair_colour": 2, "eyes": 3, "face": "freckles"},
		"wear": [["tools:linen_shirt", "plants:dye_green"], ["tools:kilt", "plants:dye_green"], "tools:moccasins", "tools:shell_beads"],
		"hold": ["", ""], "face": "n", "cam_hold": [0, -1],
		"put": [["tools:mirror_glass", [0.0, -4.0]], ["tools:wooden_bed", [-6.0, -4.0]], ["tools:cupboard", [-4.0, -4.0]],
			["tools:canvas_small", [-3.0, -4.0], {"text": "made"}], ["tools:canvas_mini", [3.0, -4.0], {"text": "made"}],
			["tools:wide_bookcase", [5.0, -4.0]], ["tools:table", [4.0, 0.0], {"top": ["tools:table_vase", "", "", "tools:table_jug"]}],
			["tools:stool", [3.0, 1.0]], ["tools:rug_mat", [0.0, 0.0], {"text": "made"}],
			["tools:rug_large", [-5.0, -1.0], {"text": "made"}], ["tools:chest", [6.0, -2.0], {"turn": 3}]],
		"acts": [[0, 14, "go", [[0, 0, 0], [7, 0.5, 0.45], [13, 0.5, 0.0], [14, 0.5, 0.0]]],
			[24, 30, "look", {"hair": "long", "hair_colour": 5}], turn_round(33),
			[48, 54, "look", {"hair": "bun", "hair_colour": 6, "on_face": "glasses"}], turn_round(57),
			[72, 78, "look", {"hair": "mohawk", "hair_colour": 11, "on_face": "nose_ring"}], turn_round(81),
			[96, 102, "look", {"hair": "curls", "hair_colour": 9, "on_face": "earrings"}],
			[105, 108, "face", [[105, "ne"], [106, "e"], [107, "se"], [108, "s"]]], [112, 160, "gesture", "bow"]],
		"no_marks": true, "frames_every": 160}.merged(CLIP),
	# A bridge of the ready blueprints stretched across a river (#1623): held over the water its two ends do not reach
	# the banks, its middle repeated they do; then it is built ahead of the player who walks over it, and the ducks by it
	# swim off.
	"building-bridge": {"time": 0.40, "at": [-53, 6], "turn": 0, "beasts_keep": true, "beasts_hold": true,
		"beasts": [["animals:duck", -6.8, 7.4, "wander", "free"], ["animals:duck", -8.2, 9.0, "wander", "free"],
			["animals:duck", -7.2, 11.6, "wander", "free"]],
		"looks": {"build": "normal", "figure": "straight", "skin": 3, "hair": "long", "hair_colour": 8, "eyes": 4, "face": "long_beard"},
		"wear": [["tools:hood", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_white"], "tools:leather_trousers", "tools:high_boots",
			"tools:canvas_backpack"],
		"clear_trees": [-9, -6, 9, 40], "mow": [-3, -4, 4, 3], "cam_hold": [0, 7.0],
		"acts": [[0, 0, "ready", "core:bridge"], [0, 0, "turn"], [24, 24, "repeats", 2], [36, 36, "repeats", 3],
			[2, 48, "finger", [[2, 0.5, -1.0, 6.5], [20, 0.5, -1.0, 10.5], [48, 0.5, -1.0, 10.5]]],
			[50, 130, "raise", 2], [60, 150, "go", [[60, 0, 0], [148, 0, 17.5], [150, 0, 17.5]]]],
		"frames_every": 160}.merged(BUILD).merged(CLIP),
	# Lights hung on walls and from ceilings (#1544) on a winter night: a torch on the wall, two lanterns under the
	# ceiling, a bar each; then the player sits down at the table.
	"building-lights": {"time": 0.95, "moon": 0.4, "season": 3, "snow": 1.0, "forest": true, "home": [15, 10], "at": [1138, -240],
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": {"build": "normal", "figure": "curvy", "skin": 5, "hair": "curls", "hair_colour": 4, "eyes": 1},
		"wear": ["tools:linen_shirt", ["animals:poncho", "plants:dye_teal"], "tools:linen_trousers", "tools:moccasins", "tools:amber_pendant"],
		"hold": ["", ""], "face": "n", "cam_hold": [0, -1],
		"put": [["tools:table", [2.0, 1.0], {"top": ["tools:table_bread", "", "", "tools:table_cups"]}],
			["tools:wooden_chair", [2.0, 0.0], {"turn": 0}], ["tools:wooden_bed", [-6.0, 0.0]], ["tools:cupboard", [6.0, -4.0]],
			["tools:chest", [4.0, -4.0]], ["tools:rug_large", [-3.0, 1.0], {"text": "made"}]],
		"acts": [[4, 24, "go", [[4, 0, 0], [22, -4.0, 0.0], [24, -4.0, 0.0]]], [24, 24, "light", "tools:torch", [-5, 1, -4], 1],
			[30, 48, "go", [[30, -4.0, 0.0], [46, -1.0, 0.0], [48, -1.0, 0.0]]], [48, 48, "light", "tools:lantern", [-2, 5, -2], 5],
			[54, 72, "go", [[54, -1.0, 0.0], [70, 2.0, 0.0], [72, 2.0, 0.0]]], [72, 72, "light", "tools:lantern", [3, 5, -2], 5],
			[90, 90, "tap", [2, 0, 0]]],
		"frames_every": 220}.merged(CLIP),
}
