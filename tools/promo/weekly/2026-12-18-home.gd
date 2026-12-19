extends RefCounted
## The shots of the themed weekly video «Cosy home» of 2026-12-18 (the week's PRs #1352-#1439 split into six
## videos by theme): tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. Every scene in a log home of its own
## (`home` [w, h]: open above, the player inside five cells from its south wall: its north wall is 5 cells north,
## the room's floor x -6..6, z -4..3 round them), a character of its own, somewhere else (`at`).


## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"season": 1, "weather": "clear", "warm": true, "forest": true, "home": [15, 10], "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Books of one's own and the Library (#1424): bookcases along the north wall full of books bound in every dye,
	# a reading table by them.
	"home-books": CLIP.merged({"time": 0.40, "at": [600, -855],
		"looks": {"build": "thin", "skin": 2, "hair": "bun", "hair_colour": 3, "eyes": 2, "on_face": "glasses"},
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "tools:moccasins", "tools:amber_pendant"],
		"face": "s",
		"put": [["tools:wide_bookcase", [-4.5, -4.0], {"books": [["plants:dye_black", "Map"], ["plants:dye_white", "Poems"],
				["plants:dye_purple", "Chronicle"], ["plants:dye_ochre", "Beasts"], ["", "Garden"], ["plants:dye_pink", "Songs"],
				["plants:dye_brown", "Hunting"], ["plants:dye_grey", "Stones"], ["plants:dye_red", "Fish"], ["plants:dye_green", "Woods"],
				["plants:dye_blue", "Sea"]]}],
			["tools:bookcase", [-2.0, -4.0], {"books": [["plants:dye_red", "Recipes"], ["", "Road to the lake"],
				["plants:dye_blue", "Tales"], ["plants:dye_green", "Herbal"], ["plants:dye_yellow", "Diary"]]}],
			["tools:bookcase", [0.0, -4.0], {"books": [["plants:dye_green", "Trees"], ["plants:dye_red", "Fire"],
				["plants:dye_ochre", "Clay"], ["plants:dye_blue", "Rain"]]}],
			["tools:wide_bookcase", [2.5, -4.0], {"books": [["plants:dye_yellow", "Bees"], ["plants:dye_purple", "Stars"],
				["plants:dye_white", "Snow"], ["plants:dye_red", "Berries"], ["plants:dye_brown", "Boats"], ["plants:dye_green", "Moss"]]}],
			["tools:wall_shelf", [5.0, -4.0], {"books": [["plants:dye_green", "Notes"], ["plants:dye_red", "Letters"]]}],
			["tools:table", [4.0, -1.0], {"top": ["tools:table_candle", "", "tools:table_cups", ""], "top_lit": 1}],
			["tools:wooden_chair", [6.0, -1.0], {"turn": 3}], ["tools:chest", [-5.0, -1.0]]],
		"frames_every": 135}),
	# Woven rugs (#1421): patterned rugs on the floor and on the north wall, the player standing on a runner.
	"home-rugs": CLIP.merged({"time": 0.29, "at": [700, -900],
		"looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": ["tools:leather_vest", "tools:linen_trousers", "tools:high_boots", "tools:tooth_necklace"],
		"face": "s",
		"put": [["tools:rug_large_hung", [-6.0, -4.0], {"text": "made"}], ["tools:rug_wide_hung", [-2.0, -4.0], {"text": "made"}],
			["tools:rug_mat_hung", [5.0, -4.0], {"text": "made"}], ["tools:rug_runner_hung", [2.0, -4.0], {"text": "made"}],
			["tools:rug_large", [-1.0, -3.0], {"text": "made"}], ["tools:rug_runner", [0.0, 0.0], {"text": "made"}],
			["tools:rug_mat", [5.0, -2.0], {"text": "made"}], ["tools:wooden_bench", [-5.0, -3.0]], ["tools:stool", [6.0, -2.0]]],
		"frames_every": 135}),
	# Paintings (#1382): canvases painted with their pictures along the north wall, the painter before them.
	"home-paintings": CLIP.merged({"time": 0.52, "at": [520, -900],
		"looks": {"figure": "curvy", "skin": 8, "hair": "curls", "hair_colour": 7, "eyes": 3, "face": "freckles"},
		"wear": ["tools:apron", "tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:bracelet"],
		"face": "s",
		"put": [["tools:canvas_large", [-5.0, -4.0], {"text": "made"}], ["tools:canvas_mini", [0.0, -4.0], {"text": "made"}],
			["tools:canvas_wide", [2.0, -4.0], {"text": "made"}],
			["tools:canvas_small", [-6.0, -2.0], {"text": "made", "turn": 3}],
			["tools:table", [5.0, -1.0], {"top": ["tools:table_jug", "", "", "tools:table_bread"]}], ["tools:stool", [3.0, -1.0]]],
		"frames_every": 135}),
	# Carved figurines (#1412) on their shelves and on a table, in autumn light.
	"home-figurines": CLIP.merged({"time": 0.715, "season": 2, "season_part": 0.4,
		"looks": {"build": "normal", "skin": 4, "hair": "ponytail", "hair_colour": 10, "eyes": 5, "face": "moustache"},
		"wear": ["tools:bandana", "tools:leather_vest", "tools:leather_trousers", "tools:moccasins"],
		"face": "s",
		"put": [["tools:figurine_shelf", [-3.0, -4.0], {"top": ["tools:figurine_hare", "tools:figurine_horse", "tools:figurine_duck"]}],
			["tools:figurine_shelf", [-2.0, -4.0], {"top": ["tools:figurine_fox", "tools:figurine_person", "tools:figurine_deer"]}],
			["tools:figurine_shelf", [-1.0, -4.0], {"top": ["tools:figurine_bear", "tools:figurine_deer", "tools:figurine_hare"]}],
			["tools:figurine_shelf", [0.0, -4.0], {"top": ["tools:figurine_duck", "tools:figurine_fox", "tools:figurine_person"]}],
			["tools:table", [1.0, -2.0], {"top": ["tools:figurine_horse", "tools:figurine_person", "tools:figurine_bear", "tools:figurine_fox"]}],
			["tools:wooden_bench", [1.0, 0.0]], ["tools:cupboard", [4.0, -4.0]], ["tools:wooden_bed", [-6.0, -4.0]]],
		"frames_every": 135}),
	# Furniture dyed where it stands (#1404): a dye vat by the wall, and the table, chairs, bench and chest taking
	# one colour after another, all of them at once each time.
	"home-dye": CLIP.merged({"time": 0.64, "at": [500, -800],
		"looks": {"figure": "bust", "skin": 0, "hair": "long", "hair_colour": 5, "eyes": 4, "on_face": "earrings"},
		"wear": ["tools:fiber_hat", "animals:poncho", "tools:linen_trousers", "tools:bast_shoes"],
		
		"put": [["plants:dye_vat", [-5.0, -4.0]], ["tools:cupboard", [-2.0, -4.0]], ["tools:chest", [1.0, -4.0]],
			["tools:table", [3.0, -2.0]], ["tools:wooden_chair", [1.0, -2.0], {"turn": 1}], ["tools:wooden_chair", [5.0, -2.0], {"turn": 3}],
			["tools:wooden_bench", [4.0, 0.0]], ["tools:wooden_bed", [6.0, -4.0]]],
		"redye": [
			[20, 3.0, -2.0, "plants:dye_white"], [20, 1.0, -2.0, "plants:dye_white"], [20, 5.0, -2.0, "plants:dye_white"], [20, 4.0, 0.0, "plants:dye_white"], [20, -2.0, -4.0, "plants:dye_white"], [20, 6.0, -4.0, "plants:dye_white"],
			[50, 3.0, -2.0, "plants:dye_green"], [50, 1.0, -2.0, "plants:dye_green"], [50, 5.0, -2.0, "plants:dye_green"], [50, 4.0, 0.0, "plants:dye_green"], [50, -2.0, -4.0, "plants:dye_green"], [50, 6.0, -4.0, "plants:dye_green"],
			[80, 3.0, -2.0, "plants:dye_black"], [80, 1.0, -2.0, "plants:dye_black"], [80, 5.0, -2.0, "plants:dye_black"], [80, 4.0, 0.0, "plants:dye_black"], [80, -2.0, -4.0, "plants:dye_black"], [80, 6.0, -4.0, "plants:dye_black"],
			[110, 3.0, -2.0, "plants:dye_yellow"], [110, 1.0, -2.0, "plants:dye_yellow"], [110, 5.0, -2.0, "plants:dye_yellow"], [110, 4.0, 0.0, "plants:dye_yellow"], [110, -2.0, -4.0, "plants:dye_yellow"], [110, 6.0, -4.0, "plants:dye_yellow"]],
		"frames_every": 135}),
	# Wreaths and bouquets (#1401): in a wreath of wild flowers, vases of them on the tables, in golden evening light.
	"home-flowers": CLIP.merged({"time": 0.73, "at": [450, -880],
		"looks": {"build": "thin", "figure": "curvy", "skin": 3, "hair": "braids", "hair_colour": 4, "eyes": 0},
		"wear": ["plants:wild_wreath", "tools:linen_shirt", "tools:kilt", "tools:sandals", "tools:shell_beads"],
		"face": "s",
		"put": [["tools:table", [-1.0, -2.0], {"top": ["tools:table_vase", "tools:table_candle", "tools:table_bread", "tools:table_vase"], "top_lit": 2}],
			["tools:wooden_chair", [-3.0, -2.0], {"turn": 1}], ["tools:wooden_chair", [1.0, -2.0], {"turn": 3}],
			["tools:table", [4.0, -4.0], {"top": ["tools:table_vase", "", "tools:table_jug", ""]}],
			["tools:wooden_bed", [-6.0, -4.0]], ["tools:rug", [3.0, 0.0]]],
		"frames_every": 196}),
}


