extends RefCounted
## The shots tools/shot.gd takes, by name: the time of day (the sun's, Clock.sun_time, so
## the light is the same in any season; or `clock`, the time on the clock), season, weather and moon,
## where the player stands (an offset from the spawn, a place found in the world or a
## scene built for the shot, see tools/shot/places.gd), what they hold and do, and the
## settings of the picture. A new shot is a new entry here.


## The way of the trail shots (shot key `trail`): from the campfire far to the north-west, along and round, to the
## player.
const MARKERS_NAMED := [[30, -20, 0, "home", "Дом"], [-40, 10, 1, "cave", "Грот у реки"], [12, 36, 2, "ore", "Медь"], [-24, -44, 3, "field"], [140, 30, 4, "boat", "Причал"], [-70, -60, 5], [44, 14, 0, "danger", "Медведь"], [-12, 22, 4, "treasure", "Клад"], [60, -50, 2, "mountain", "Вершина"], [-60, 30, 3, "forest"], [20, -60, 5, "star", "Красивый вид"], [-30, 50, 1, "question"]]

const MARKERS_SIX := [[30, -20, 0, "home", "Дом"], [-40, 10, 1, "cave", "Грот у реки"], [12, 36, 2, "ore", "Медь"], [-24, -44, 3, "field"], [140, 30, 4, "boat", "Причал"], [-70, -60, 5]]
## Deposits seen for the shots of the map (shot key `deposits`): [item, dx, dz, days ago].
const DEPOSITS_SEEN := [["materials:copper_ore", -40, 30, 3], ["materials:copper_ore", 60, -70, 0], ["materials:tin_ore", 30, 44, 1],
	["materials:iron_ore", -70, -50, 2], ["resources:clay", 24, -24, 0], ["resources:clay", -90, 80, 5], ["resources:salt", 90, 60, 7]]
## Places discovered for the shots of the maps (shot key `found_places`): [dx, dz, kind].
const PLACES_FOUND := [[-50, -30, "grotto"], [70, 40, "sinkhole"], [-20, 70, "biomes:crystal_cave"], [100, -60, "biomes:oasis"],
	[-90, 20, "biomes:mushroom_cave"], [40, -80, "biomes:volcanic"], [-110, -70, "biomes:island"], [130, 80, "biomes:lava_cave"], [10, 110, "biomes:flooded_cave"],
	[-130, 60, "biomes:glacier"], [150, -20, "biomes:salt_flat"], [-60, -100, "biomes:red_rocks"], [80, 100, "grotto", "Грот у ручья", 4]]

const TRAIL_WAY := [[-88.5, -37.5], [-75.0, -43.5], [-63.0, -30.0], [-52.5, -33.0], [-43.5, -16.5], [-46.5, -4.5],
	[-33.0, 3.0], [-22.5, -6.0], [-19.5, -19.5], [-9.0, -22.5], [-3.0, -12.0], [-7.5, -3.0], [0.0, 0.0]]

## What the build palette tabs' shots put in the bag first: a thing or two of each tab.
const BUILD_TAB_KIT := [["tools:table", 1], ["tools:wooden_bed", 1], ["tools:rug", 1], ["tools:hide_rug", 1], ["tools:table_vase", 1], ["tools:banner_small", 1],
	["tools:torch", 3], ["tools:tallow_candle", 2], ["tools:lantern", 1], ["tools:fence", 6]]
## A storeroom's worth of chests for the pins over them (shot key `pins`), in two rows.
const CHESTS_FULL := [["tools:chest", [-6, -3], {"near": 2, "store": [["resources:log", 60]]}], ["tools:big_chest", [-3, -3], {"near": 2, "store": [["resources:stone", 90]]}],
	["tools:cupboard", [-1, -3], {"near": 2, "store": [["materials:iron_bar", 40]]}], ["tools:barrel", [1, -3], {"near": 2, "store": [["plants:blueberry", 60]]}],
	["tools:barrel", [2, -3], {"near": 2, "store": [["plants:carrot", 60]]}], ["tools:wide_cupboard", [4, -3], {"near": 2, "store": [["resources:fiber", 60]]}],
	["tools:chest", [-5, 2], {"near": 2, "turn": 1, "store": [["plants:grain", 60]]}], ["tools:chest", [3, 2], {"near": 2}],
	["tools:iron_safe", [6, 2], {"near": 2, "store": [["materials:gold_bar", 10]]}]]
## Storages for the search in the bag to find iron in; and such inside a home seen from outside, all but one the player's own.
const CHESTS_FOUND := [["tools:chest", [-6, -3], {"near": 2, "store": [["resources:log", 60], ["materials:iron_bar", 4]]}],
	["tools:big_chest", [-3, -3], {"near": 2, "store": [["resources:stone", 90]]}], ["tools:cupboard", [-1, -3], {"near": 2, "store": [["materials:iron_bar", 40]]}],
	["tools:barrel", [1, -3], {"near": 2, "store": [["plants:blueberry", 60]]}], ["tools:wide_cupboard", [4, -3], {"near": 2, "store": [["resources:fiber", 60]]}],
	["tools:kiln", [-4, 3], {"near": 2, "store": [["materials:iron_bar", 12]]}], ["tools:iron_safe", [5, 2], {"near": 2, "store": [["materials:gold_bar", 10]]}]]
const CHESTS_INSIDE := [["tools:chest", [-3, -7], {"mine": true, "store": [["materials:iron_bar", 12]]}], ["tools:barrel", [1, -7], {"mine": true, "store": [["materials:iron_bar", 3]]}],
	["tools:chest", [3, -7], {"mine": true, "store": [["resources:log", 20]]}], ["tools:chest", [-1, -5], {"store": [["materials:iron_bar", 5]]}]]
## Storages of every type round the player (StoreTypes), with something ready in some.
const HOMESTEAD := [["tools:chest", [-4, -3], {"near": 2, "store": [["resources:log", 60]]}], ["tools:cupboard", [-1, -3], {"near": 2, "store": [["materials:cord", 14]]}],
	["tools:kiln", [3, -3], {"near": 2, "store": [["materials:brick", 20]]}], ["tools:drying_rack", [6, -2], {"near": 2, "store": [["animals:jerky", 6]]}],
	["plants:fermenting_barrel", [-4, 2], {"near": 2, "store": [["plants:cider", 4]]}], ["tools:trap", [5, 3], {"near": 2, "store": [["plants:carrot", 2]]}],
	["animals:nest", [2, 4], {"near": 2, "store": [["animals:egg", 1]]}], ["animals:feeder", [-2, 5], {"near": 2, "store": [["plants:grain", 14]]}]]
## Roasts and a stew for the campfire's pictures (`laid`): the raw thing, how many, its recipe ("" for the fire's own pick), the
## share of its time gone, and what lies in the bag for it.
const CAMPFIRE_FOOD := [["animals:raw_meat", 5, "", 0.05, [["resources:branch", 5]]],
	["animals:raw_meat", 4, "animals:meat_stew", 0.7, [["resources:branch", 5], ["plants:turnip", 5], ["plants:carrot", 5], ["tools:waterskin_full", 5], ["tools:pot", 1]]],
	["animals:perch", 3, "", 1.0, [["resources:branch", 5]]]]
## A new world where the caves of all five coloured gems lie within a kilometre of the middle.
const GEM_WORLD := [160866, {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1,
	"climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1,
	"islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "start": 0}]
## What was told on the screen (MessageLog) for the shots of the book's «Notices» (`told` in their `book`): how many hours of
## the world ago; the words, or a template and its values (a thing by its id); for what is no toast its `kind`, `sub`, `pages`.
const NOTICES := [[40.0, ["+%d %s", 6, "resources:log"]], [40.0, ["+%d %s", 4, "resources:branch"]],
	[39.0, ["[new_recipe]", "core:campfire"]], [38.0, ["[broke]", "tools:stone_axe"]],
	[37.0, "[core.guide.night.hint]", {"kind": "article", "sub": "[core.guide.night.advice]", "pages": [["guide", "core:night"]]}],
	[27.0, ["+%d %s", 9, "resources:fiber"]],
	[26.0, ["[a_new_level]", "[core.skills.chopping]"], {"kind": "level", "sub": ["[level_of_by]", 3, 10, "[works_faster]", 9]}],
	[22.0, ["[is_threatening_step_back]", "[animals.creatures.wolf]"]], [4.0, "[summer_has_come]"],
	[2.0, "[core.cards.deer]", {"kind": "card", "sub": ["[album_part_came]", "2", "4"], "pages": [["card", "core:deer"]]}],
	[0.8, ["+%d %s", 4, "resources:log"]], [0.7, ["+%d %s", 8, "resources:log"]], [0.7, ["+%d %s", 4, "resources:branch"]],
	[0.6, ["+%d %s", 3, "resources:stone"]], [0.5, "[the_bag_is_full]"], [0.4, "[the_bag_is_full]"], [0.4, "[the_bag_is_full]"],
	[0.3, ["[s_joined_the_server_for]", "Mira"], {"kind": "server"}], [0.2, "[too_far]"],
	[0.1, ["[repaired]", "tools:stone_axe"]]]

const SHOTS := {
	"day": {"time": 0.45, "season": 1},
	# The photo mode (PhotoMode): its buttons, the lists of frames, filters and proportions, the
	# frames and filters, a crop, the free camera moved off the player and zoomed, «Замереть» and the
	# PNG it saves (shot key `photo`, tools/shot/shot_menus.gd).
	"photo-ui": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true, "photo": {"freeze": true}},
	"photo-frames": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"frame": 1, "list": "frame", "quiet": true}},
	"photo-filters": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"filter": 4, "list": "filter", "quiet": true}},
	"photo-aspects": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"aspect": 1, "frame": 2, "list": "aspect", "quiet": true}},
	"photo-filters-all": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"buttons": false, "quiet": true, "each_filter": true}},
	"photo-sky": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"list": "sky", "quiet": true, "sky": [5, 3, -1, 1], "glass": 4}},
	# The photo's own sky, each pick 10 frames after it: winter, autumn, spring at sunset, rain,
	# a storm at evening, fog at dawn, a blizzard, a moonlit winter night, and back to the world's.
	"photo-sky-all": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"buttons": false, "quiet": true, "each_sky": [[-1, 3, -1], [-1, 2, -1], [4, 0, -1], [-1, -1, 4],
			[3, -1, 6], [0, -1, 3], [-1, 3, 8], [5, 3, 0], [-1, -1, -1]]}},
	"photo-screen": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"list": "screen", "quiet": true, "screen": [2, 0, 0]}},
	"photo-screen-tape": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"list": "screen", "quiet": true, "screen": [3, 3, 1]}},
	"photo-glass": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"buttons": false, "quiet": true, "glass": 1}},
	"photo-print": {"time": 0.36, "season": 2, "weather": "clear", "forest": true, "cabin": true, "touch": true,
		"photo": {"quiet": true, "print": {"give": [["tools:canvas_huge", 1], ["tools:canvas_broad", 2], ["tools:canvas_large", 1], ["plants:dye_red", 3], ["plants:dye_yellow", 2], ["plants:dye_blue", 4]], "canvas": "tools:canvas_broad", "frame": 5}}},
	"photo-print-near": {"time": 0.36, "season": 2, "weather": "clear", "forest": true, "cabin": true, "touch": true,
		"photo": {"quiet": true, "print": {"give": [["tools:canvas_huge", 1], ["tools:canvas_broad", 2], ["tools:canvas_large", 1], ["plants:dye_red", 3], ["plants:dye_yellow", 2], ["plants:dye_blue", 4]], "canvas": "tools:canvas_broad", "frame": 1, "nearer": 2, "make": true}}},
	"photo-print-none": {"time": 0.36, "season": 2, "weather": "clear", "forest": true, "cabin": true, "touch": true,
		"photo": {"quiet": true, "print": {"canvas": "tools:canvas_upright", "nearer": 1}}},
	"photo-print-bar": {"time": 0.36, "season": 2, "weather": "clear", "forest": true, "cabin": true, "touch": true, "photo": {"quiet": true}},
	"photo-shoot": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"photo": {"frame": 1, "filter": 1, "aspect": 2, "shoot": true, "move": [3.0, -2.0]}},
	# Small effects of the air (AirEffects): the air trembling over a fire and over hot
	# ground at noon, drops on the screen in a downpour, breath in a frost, the sun's
	# path on a lake at sunrise and sunset.
	"fx-heat": {"time": 0.5, "season": 1, "by_fire": Vector3(0.6, 0.0, 1.4)},
	"fx-heat-desert": {"time": 0.5, "season": 1, "place": "desert"},
	"fx-drops": {"time": 0.45, "season": 1, "weather": "downpour"},
	# The same with a wind blowing to the right across the screen: the drops run aslant.
	"fx-drops-wind": {"time": 0.45, "season": 1, "weather": "downpour", "glass_wind": 1.0},
	"fx-breath": {"time": 0.3, "season": 3, "snow": 0.0, "weather": "clear", "place": "beach", "animal": Vector3(1.2, 0.0, 0.6), "breathe": true},
	"fx-sun-path": {"time": 0.27, "season": 1, "weather": "clear", "place": "lake"},
	# On the water: the figures mirrored by the lake, a fire glittering on it at night,
	# steam on a cold morning, wading in the shallows (rings), dragonflies by day, midges
	# at sunset; dust behind one walking on a dry beach.
	"fx-reflect": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1},
	# Mirrored deep in the water, on the bank's edge and with the camera turned.
	# At night the mirrored figure must not look brighter than the figure.
	"fx-reflect-night": {"time": 0.95, "season": 1, "weather": "clear", "place": "beach", "water": 1},
	"fx-reflect-night-dark": {"time": 0.95, "season": 1, "weather": "clear", "place": "beach", "water": 1, "moon": 0.0},
	"fx-reflect-deep": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 2},
	"fx-reflect-shore": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "shore": true},
	"fx-reflect-turn1": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "turn": 1},
	"fx-reflect-turn2": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "turn": 2},
	"fx-reflect-turn4": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "turn": 4},
	# Mirrored in the sea's surf on a flat beach (its sheet and the wet sand behind a wave),
	# frames as the waves run; and in the puddles after rain (grass hidden, and with it).
	"fx-reflect-surf": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"step": Vector3(1.0, 0.0, 1.0), "frames_every": 6, "frames_ms": 1100},
	# The surf's waves coming in from the sea and running up the sand, the sand wet behind
	# them, on a calm sea, in a fresh wind and in a storm (Sky.update_surf): a wave's time
	# in frames 0.125 s apart (more for a GIF of a whole set).
	"surf-calm": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 0.0, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 64, "frames_ms": 125},
	"surf-wind": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 0.9, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 48, "frames_ms": 125},
	# What a storm washed up on the sea's sand (Storms.wash_up), grass hidden; the things one by one.
	"wildfire-start": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [8.0, 2, 3], "hide": ["chunks: grass"]},
	"wildfire-day": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [70.0, 2, 3], "hide": ["chunks: grass"]},
	"wildfire-day-grass": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [70.0, 2, 3]},
	"wildfire-night": {"time": 0.92, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [70.0, 2, 3], "hide": ["chunks: grass"]},
	"wildfire-lapse": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [0.0, 2, 3], "wildfire_frames": [24, 4.0], "hide": ["chunks: grass"]},
	"wildfire-lapse-night": {"time": 0.92, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [0.0, 2, 3], "wildfire_frames": [24, 4.0], "hide": ["chunks: grass"]},
	"wildfire-strike": {"time": 0.8, "season": 1, "weather": "dry_storm", "forest": true, "warm": true, "wildfire": [6.0, 2, 3], "strike_frames": 8},
	"wildfire-after": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [400.0, 2, 3], "hide": ["chunks: grass"]},
	"wildfire-after-grass": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [400.0, 2, 3]},
	# The flames of the forest fire beside a campfire's (they are its own, user 2026-12-13): one tree,
	# several, a patch of grass, held burning; frames for a GIF (run with --fixed-fps 30).
	"wildfire-one-tree": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "clear_trees": [-16, 2, 16, 30],
		"put_fire": [-3.0, 4.0], "wildfire_set": {"trees": 1, "at": [0, -4]}, "frames_every": 30, "frames_ms": 0},
	"wildfire-trees": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "clear_trees": [-16, 2, 16, 30],
		"put_fire": [-3.0, 4.0], "wildfire_set": {"trees": 5, "at": [0, -4]}, "frames_every": 30, "frames_ms": 0},
	"wildfire-grass": {"time": 0.45, "season": 1, "weather": "clear", "trees": true, "warm": true, "clear_trees": [-6, -8, 12, 8],
		"put_fire": [-3.0, 1.0], "wildfire_set": {"grass": [4, -1, 4, -1], "spread": 40.0}, "frames_every": 30, "frames_ms": 0},
	"wildfire-trees-night": {"time": 0.92, "season": 1, "weather": "clear", "forest": true, "warm": true, "clear_trees": [-16, 2, 16, 30],
		"put_fire": [-3.0, 4.0], "wildfire_set": {"trees": 5, "at": [0, -4]}, "frames_every": 30, "frames_ms": 0},
	# The burn ageing (ActionsNature._scorch_back): morels on the old burn, then fireweed and saplings.
	"wildfire-burn-3": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [400.0, 2, 3], "burn_days": 3},
	"wildfire-burn-10": {"time": 0.45, "season": 1, "weather": "clear", "forest": true, "warm": true, "wildfire": [400.0, 2, 3], "burn_days": 10},
	# The steppe in bloom (decision 239): its three blooms at their height, the line told to one who has been in a
	# steppe, the marks on the maps, the knowledge book's article and the playtest page's row.
	"steppe-tulips": {"time": 0.42, "season": 0, "weather": "clear", "place": "steppe", "phenomenon": "biomes:tulip_bloom", "hud": false},
	"steppe-poppies": {"time": 0.42, "season": 1, "weather": "clear", "place": "steppe", "phenomenon": "biomes:poppy_bloom", "hud": false},
	"steppe-feather": {"time": 0.42, "season": 0, "weather": "clear", "place": "steppe", "phenomenon": "biomes:feather_bloom", "hud": false},
	"steppe-news": {"time": 0.42, "season": 0, "weather": "clear", "place": "steppe", "phenomenon": "biomes:tulip_bloom", "touch": true,
		"news": true},
	"steppe-map": {"time": 0.42, "season": 0, "weather": "clear", "phenomenon": "biomes:tulip_bloom", "touch": true, "map": true, "map_zoom": 4,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "found_lands": [[-28, -18, "biomes:steppe"], [100, 120, "biomes:steppe"]]},
	"steppe-minimap": {"time": 0.42, "season": 0, "weather": "clear", "phenomenon": "biomes:tulip_bloom", "touch": true,
		"found_lands": [[-18, -12, "biomes:steppe"]], "news": true},
	"steppe-article": {"time": 0.42, "season": 0, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch",
		"resources:stone"], "events": ["biomes:poppy_bloom"], "tab": "world", "card": ["guide", "biomes:steppe_bloom"]}},
	# What it gives: the dry bouquet on a table beside a vase of fresh flowers, the things lying on the ground, the
	# garden tulips' four stages in their four colours.
	# The pies (plants/pies): on two tables and on the ground.
	"pies": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "hud": false, "xray": false,
		"settings": {"pixel_scale": 4}, "clear_trees": [-12, -14, 24, 28],
		"put": [["tools:table", [-2.0, -3.0], {"top": ["", "", "plants:berry_pie", "plants:apple_pie"]}],
			["tools:table", [1.0, -3.0], {"top": ["", "", "plants:fish_pie", "plants:mushroom_pie"]}]],
		"drops": ["plants:berry_pie", "plants:apple_pie", "plants:fish_pie", "plants:mushroom_pie"]},
	"steppe-gifts": {"time": 0.42, "season": 0, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["tools:table", [-3.0, -3.0], {"top": ["biomes:dry_bouquet", "tools:table_cups", "tools:table_bread", ""]}],
			["tools:stone_table", [1.5, -3.0], {"top": ["tools:table_vase", "biomes:dry_bouquet", "", "tools:table_jug"]}]],
		"drops": ["biomes:feather_grass", "biomes:dry_bouquet", "biomes:tulip_bulb_red", "biomes:tulip_bulb_yellow", "biomes:tulip_bulb_white",
			"biomes:tulip_bulb_pink", "biomes:poppy_seeds", "plants:poppy_bun"]},
	"steppe-garden": {"time": 0.42, "season": 0, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["biomes:sown_tulip_red", "biomes:sown_tulip_yellow", "biomes:sown_tulip_white", "biomes:sown_tulip_pink"]},
	"steppe-test-page": {"time": 0.42, "season": 0, "touch": true, "phenomenon": "biomes:feather_bloom", "test": true, "section": "world"},
	# The salmon run (decision 239): its fish under a fall and in the rapids over it, a fisher on the bank, the mark on the
	# map, the things it gives in the bag and the knowledge book's article. `comes`: so many of the fish come first.
	"salmon-run": {"time": 0.42, "season": 2, "weather": "clear", "at": [-902, 12], "phenomenon": "animals:salmon_run",
		"comes": 7, "touch": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:bone_leister", "facing": "s", "stay": true}},
	"salmon-run-map": {"time": 0.42, "season": 2, "weather": "clear", "phenomenon": "animals:salmon_run", "touch": true, "map": true, "map_zoom": 4,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "found_lands": [[-28, -18, "biomes:taiga"], [100, 120, "biomes:tundra"]]},
	"salmon-run-bag": {"time": 0.42, "season": 2, "touch": true, "bag": true, "fill": [["animals:spawning_sockeye", 3], ["animals:roe_sockeye", 4],
		["animals:salmon_roe", 6], ["animals:salted_roe", 5], ["animals:roe_flatbread", 2], ["animals:salmon", 2], ["plants:flatbread", 3]]},
	"salmon-run-article": {"time": 0.42, "season": 2, "touch": true, "menu": true, "book": {"seen": ["resources:fiber", "resources:branch",
		"resources:stone"], "events": ["animals:salmon_run"], "tab": "world", "card": ["guide", "animals:salmon_run"]}},
	# The flight of the birds (decision 239): geese over a lake on their way south, cranes going north over a meadow, the things the
	# flight gives in the bag, the knowledge book's article and a goose's page. `wedge`: one sent over the player.
	"flight-south": {"time": 0.42, "season": 2, "weather": "clear", "at": [1150, -492], "phenomenon": "animals:flight_south",
		"wedge": ["animals:goose", 7, -5], "hide": ["chunks: grass"], "hands": {"tool": "animals:bird_call", "facing": "s", "stay": true}},
	"flight-north": {"time": 0.36, "season": 0, "weather": "clear", "at": [836, -1107], "phenomenon": "animals:flight_north",
		"wedge": ["animals:crane", 6, 9], "hide": ["chunks: grass"]},
	"flight-bag": {"time": 0.42, "season": 2, "touch": true, "bag": true, "fill": [["animals:down_jacket", 1], ["animals:bird_call", 1],
		["animals:goose_down", 9], ["animals:goose_with_apples", 4], ["animals:goose_carcass", 1]]},
	"flight-article": {"time": 0.42, "season": 2, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch",
		"resources:stone"], "events": ["animals:flight_south"], "tab": "world", "card": ["guide", "animals:flight"]}},
	"flight-goose": {"time": 0.42, "season": 2, "touch": true, "book": {"seen": ["resources:fiber", "animals:goose_down"],
		"creatures": {"animals:goose": ["seen", "fled", "killed"], "animals:crane": ["seen"], "animals:swan": ["seen"]}, "tab": "creatures",
		"card": ["creature", "animals:goose"]}},
	# An eclipse of the sun: its crescents in the shade of the trees, the edge of the moon's shadow, the dark, the book's article.
	"eclipse-crescents": {"time": 0.45, "season": 1, "weather": "clear", "place": "forest", "eclipse": 0.75, "hud": false},
	"eclipse-edge": {"time": 0.45, "season": 1, "weather": "clear", "place": "forest", "eclipse": 0.943, "hud": false},
	"eclipse-dark": {"time": 0.45, "season": 1, "weather": "clear", "place": "forest", "eclipse": 1.0, "hud": false},
	"eclipse-book": {"time": 0.42, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "events": ["core:eclipse"],
		"tab": "world", "card": ["guide", "core:eclipse"]}},
	# The meteorite (decision 239): on its way down, as it strikes, its crater with the hot stone, the things of its iron by night
	# and the knowledge book's article. `meteor`: the seconds after it is first seen (it strikes at 1.7). Each fall has a place of its
	# own: none comes down near another.
	"meteor-falls": {"time": 0.95, "moon": 0.6, "season": 1, "place": "taiga", "weather": "clear", "beasts": [], "hide": ["chunks: grass"], "hud": false, "meteor": 1.3},
	"meteor-strikes": {"time": 0.95, "moon": 0.6, "season": 1, "at": [2750, 1553], "weather": "clear", "beasts": [], "hide": ["chunks: grass"], "hud": false, "meteor": 2.0},
	"meteor-crater": {"time": 0.95, "moon": 0.6, "season": 1, "at": [2530, 1553], "weather": "clear", "beasts": [], "hide": ["chunks: grass"], "hud": false, "meteor": 10.0},
	"meteor-things": {"time": 0.95, "moon": 0.6, "season": 1, "place": "taiga", "weather": "clear", "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "clear_trees": [-10, -10, 10, 8], "put": [["tools:table", [-1.0, -3.0], {"top": ["tools:singing_bowl",
			"tools:sky_shard", "", "tools:table_cups"]}], ["tools:pallasite_lamp", [3.0, -1.0]]], "drops": ["resources:meteoric_iron", "tools:sky_knife"]},
	"meteor-article": {"time": 0.42, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone",
		"resources:meteoric_iron"], "events": ["biomes:meteorite"], "tab": "world", "card": ["guide", "biomes:meteorite"]}},
	"wash-up-beach": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "wash_up": 1.0, "hide": ["chunks: grass"]},
	"wash-up-beach-turn": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "turn": 2, "wash_up": 1.0, "hide": ["chunks: grass"]},
	"wash-up-things": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "drops": ["resources:driftwood", "resources:seaweed", "materials:seashell", "materials:amber"], "hide": ["chunks: grass"]},
	"surf-storm": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 1.8, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 40, "frames_ms": 125},
	# The wind on the water (water.gdshader wind_waves): still, a breeze, a fresh wind and a
	# gale on the sea's beach and on a lake, frames about 0.2 s apart for a GIF.
	"water-wind-calm": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 0.0, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-breeze": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 0.3, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-fresh": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 0.8, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-gale": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 1.5, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-storm": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "gust": 2.5, "wind": PI / 4, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-lake-calm": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "gust": 0.0, "wind": PI / 2, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-lake-fresh": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "gust": 0.8, "wind": PI / 2, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"water-wind-lake-gale": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "gust": 1.5, "wind": PI / 2, "hide": ["chunks: grass"], "frames_every": 12, "frames_ms": 100},
	"fx-reflect-surf-turn": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "turn": 2, "hide": ["chunks: grass"]},
	"fx-reflect-puddles": {"time": 0.42, "season": 1, "weather": "clear", "puddles": 1.0, "after_rain": 1.0, "puddle": true, "hide": ["chunks: grass"]},
	"fx-reflect-puddles-grass": {"time": 0.42, "season": 1, "weather": "clear", "puddles": 1.0, "after_rain": 1.0, "puddle": true},
	"fx-fire-water": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "lake", "water": 1, "hands": {"tool": "tools:torch", "facing": "s"}},
	# Snow glittering in the sun and under a full moon.
	# Winter on the screen: flakes on the edges, frost from the corners, snow on the
	# hotbar, and the blue frame of a freezing body.
	# Over the highest snowdrift on a meadow in deep snow: the player walks up onto it and
	# down (Body._drift), a picture a frame.
	"drift-walk": {"time": 0.3, "season": 3, "snow": 1.0, "weather": "clear", "place": "meadow", "drift_walk": 72, "drift_from": 9.0,
		"hide": ["chunks: grass"]},
	"fx-winter-screen": {"time": 0.45, "season": 3, "snow": 1.0, "weather": "blizzard", "place": "meadow",
		"screen_snow": [1.0, 0.8, 0.8], "chill": [8.0, 0.2]},
	# Low health: the heart beating red round the screen.
	"fx-low-health": {"time": 0.45, "season": 1, "weather": "clear", "place": "meadow", "health": 10.0},
	# A tiled roof (the cabin) and the paving and boardwalk under deep snow in clear sun: their
	# lines show through the snow (snow_relief); the cold's frost kept off the screen.
	# The plants over ore on a meadow over their veins (Grass._over_ore), in the shots' world; `-pair`: tinwort
	# west and silverweed east of the player on a lawn, over veins laid for them (`ore_under`).
	"ore-flowers": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:copperwort", "hud": false, "settings": {"pixel_scale": 4}},
	"ore-flowers-far": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:copperwort", "hud": false, "settings": {"pixel_scale": 2}},
	"ore-flowers-iron": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:rustwort", "hud": false, "settings": {"pixel_scale": 4}},
	"ore-flowers-tinwort": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:tinwort", "hud": false, "settings": {"pixel_scale": 4}},
	"ore-flowers-pair": {"time": 0.4, "season": 1, "weather": "clear", "find": "lawn", "clear_trees": [-14, -12, 14, 8], "ore_under": [["materials:tin_ore", -9, -6, -3, 2], ["materials:silver_ore", 3, -6, 9, 2]], "hud": false, "settings": {"pixel_scale": 4}},
	"ore-flowers-silverweed": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:silverweed", "hud": false, "settings": {"pixel_scale": 4}},
	"ore-flowers-goldbloom": {"time": 0.4, "season": 1, "weather": "clear", "patch": "materials:goldbloom", "hud": false, "settings": {"pixel_scale": 4}},
	"dew": {"time": 0.29, "season": 1, "weather": "clear", "dew": 1.0, "at": [604, -861], "xray": false, "hud": false, "settings": {"pixel_scale": 4}},
	"hoarfrost": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "hud": false, "settings": {"pixel_scale": 4}},
	"hoarfrost-fences": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "fences": true, "hud": false, "settings": {"pixel_scale": 4}},
	"hoarfrost-off": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 0.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "hud": false, "settings": {"pixel_scale": 4}},
	"hoarfrost-half": {"time": 0.38, "season": 2, "weather": "clear", "hoar": 0.5, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "hud": false, "settings": {"pixel_scale": 4}},
	"roof-snow": {"time": 0.4, "season": 3, "snow": 1.0, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	# Sparkling snow: coloured glints and the pale specks coming and going as the player walks in
	# clear sun, by a torch at night; the diamond dust of a hard frost (Sky.diamond_dust) held.
	"snow-sparkle": {"time": 0.4, "season": 3, "snow": 1.0, "weather": "clear", "place": "meadow", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "walk": 0.5, "frames_every": 30, "frames_ms": 120},
	"snow-sparkle-torch": {"time": 0.95, "moon": 0.0, "season": 3, "snow": 1.0, "weather": "clear", "place": "meadow", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "hands": {"tool": "tools:torch", "facing": "s"}, "walk": 0.5, "frames_every": 30, "frames_ms": 120},
	"diamond-dust": {"time": 0.4, "dust": 1.0, "season": 3, "snow": 1.0, "weather": "clear", "place": "meadow", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "frames_every": 30, "frames_ms": 150},
	"fx-snow-sun": {"time": 0.4, "season": 3, "snow": 1.0, "weather": "clear", "place": "meadow"},
	"fx-snow-moon": {"time": 0.97, "season": 3, "snow": 1.0, "moon": 1.0, "weather": "clear", "place": "meadow"},
	"fx-steam": {"time": 0.27, "season": 3, "snow": 0.0, "weather": "clear", "place": "lake"},
	# A frost's steam over open water (2д.5) at −15° on a morning: the open sea, the sea while its ice comes
	# (polynyas), three holes cut in a lake's ice in front of the player (`by_hole`), a rapid; grass hidden.
	"steam-open": {"time": 0.27, "season": 3, "snow": 0.0, "air": -15.0, "weather": "clear", "place": "beach", "frames_every": 20, "frames_ms": 250, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"steam-polynya": {"time": 0.27, "season": 3, "snow": 0.5, "frames_every": 20, "frames_ms": 250, "air": -15.0, "weather": "clear", "place": "beach", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"steam-holes": {"time": 0.3, "frames_every": 20, "frames_ms": 250, "season": 3, "air": -15.0, "weather": "clear", "place": "lake", "by_hole": true, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"steam-rapids": {"time": 0.27, "season": 3, "snow": 0.0, "air": -15.0, "weather": "clear", "place": "rapids", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"fx-wade": {"time": 0.42, "season": 1, "weather": "clear", "water": 1, "keys": [KEY_D], "key_frames": 40},
	"fx-flies": {"time": 0.45, "season": 1, "weather": "clear", "place": "lake"},
	"fx-midges": {"time": 0.72, "season": 1, "weather": "clear", "place": "lake"},
	"fx-midges-head": {"time": 0.72, "season": 1, "weather": "clear", "place": "lake", "water": 1},
	"fx-dust": {"time": 0.45, "season": 1, "weather": "clear", "place": "beach", "keys": [KEY_D], "key_frames": 40},
	"fx-moon-path": {"time": 0.95, "season": 1, "moon": 1.0, "weather": "clear", "place": "lake"},
	"fx-sun-path-evening": {"time": 0.72, "season": 1, "weather": "clear", "place": "lake"},
	# The old screen look (Crt.LOOKS): by day, and by a fire at night for the glow.
	"crt-soft": {"time": 0.45, "season": 1, "trees": true, "settings": {"crt": 1}},
	"crt-old": {"time": 0.45, "season": 1, "trees": true, "settings": {"crt": 2}},
	"crt-tape": {"time": 0.45, "season": 1, "trees": true, "settings": {"crt": 3}},
	"crt-off": {"time": 0.45, "season": 1, "trees": true},
	# The LCD looks (Crt.LCD): by day at a home, at night with a torch, in a cave; the inverted one by day.
	"lcd-home": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true, "settings": {"crt": 4}},
	"lcd-home-dark": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true, "settings": {"crt": 5}},
	"lcd-night": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "facing": "s"}, "settings": {"crt": 4}},
	"lcd-cave": {"time": 0.45, "season": 1, "cave_kind": "deep_cave", "cave_mark": "deepstone", "hands": {"tool": "tools:torch", "facing": "s"}, "settings": {"crt": 5}},
	# The lilac palette and the ink drawing (Crt.RETRO_LILAC, INK_DRAWING): a home by day, a fire at night, a lake, snow, a cave.
	"lilac-home": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true, "settings": {"palette": 4}},
	"lilac-fire": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"palette": 4}},
	"ink-home": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true, "settings": {"crt": 6}},
	"ink-fire": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"crt": 6}},
	"ink-lake": {"time": 0.42, "season": 1, "weather": "clear", "place": "lake", "water": 1, "settings": {"crt": 6}},
	"ink-snow": {"time": 0.4, "season": 3, "snow": 1.0, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "settings": {"crt": 6}},
	"ink-cave": {"time": 0.45, "season": 1, "cave_kind": "deep_cave", "cave_mark": "deepstone", "hands": {"tool": "tools:torch", "facing": "s"}, "settings": {"crt": 6}},
	# The retro palettes (Crt.PALETTES, pixels 2×; then tube + NES + 4×): by day, and by a fire at night.
	"retro-8bit": {"time": 0.45, "season": 1, "trees": true, "settings": {"palette": 1, "retro_pixel": 1}},
	"retro-1bit": {"time": 0.45, "season": 1, "trees": true, "settings": {"palette": 2, "retro_pixel": 1}},
	"retro-cga": {"time": 0.45, "season": 1, "trees": true, "settings": {"palette": 3, "retro_pixel": 1}},
	"retro-fire-8bit": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"palette": 1, "retro_pixel": 1}},
	"retro-fire-1bit": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"palette": 2, "retro_pixel": 1}},
	"retro-tube-nes-4x": {"time": 0.45, "season": 1, "trees": true, "settings": {"crt": 1, "palette": 1, "retro_pixel": 2}},
	"retro-fire-cga": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"palette": 3, "retro_pixel": 1}},
	"crt-fire-soft": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"crt": 1}},
	"crt-fire-old": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"crt": 2}},
	"crt-fire-tape": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "settings": {"crt": 3}},
	"morning": {"time": 0.29, "season": 0},
	"evening": {"time": 0.72, "season": 1},
	"night": {"time": 0.95, "season": 1},
	"rain": {"time": 0.5, "season": 1, "rain": true},
	"autumn": {"time": 0.42, "season": 2},
	"winter": {"time": 0.45, "season": 3, "rain": true},
	"winter-dusk": {"time": 0.74, "season": 3},
	"winter-night": {"time": 0.97, "season": 3},
	# Nights by the moon, dawn, and the kinds of weather.
	"night-dark": {"time": 0.95, "season": 1, "moon": 0.0},
	"night-full": {"time": 0.95, "season": 1, "moon": 1.0},
	# The player a step north-east of the campfire by the spawn: shadows of the player,
	# animals and trunks drawn on the ground (the fire shadows setting on "drawn").
	"fire-shadows": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 1},
	# Moths round the campfire on a warm calm summer night (frames to see them circle).
	"moths": {"time": 0.95, "season": 1, "moon": 0.3, "air": 24.0, "by_fire": Vector3(1.4, 0.0, -1.4),
		"hide": ["chunks: grass"], "frames_every": 16, "frames_ms": 100},
	"fire-shadows-moon": {"time": 0.95, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 1},
	# The same on "mixed", the default: the player's shadow real, the rest drawn.
	"fire-shadows-mixed": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 3},
	# The player east of the fire, in line with it: the real shadow still as wide as the body.
	"fire-inline": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(1.4, 0.0, 0.0), "fire_shadows": 3},
	# The same with real shadows: of the player, the grass, bushes and trees.
	# The campfire at 18:00 on the clock under a full moon in each season: the sun has
	# set at the equinox and in winter and the fire casts its shadows, in summer it is day.
	"fire-18-spring": {"time": 0.75, "clock": 0.75, "season": 0, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 3},
	"fire-18-summer": {"time": 0.75, "clock": 0.75, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 3},
	"fire-18-winter": {"time": 0.75, "clock": 0.75, "season": 3, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 3},
	# On a meadow, a campfire set down west of the player and a chest east: the player's
	# shadow falls east over the grass onto the chest. The fire's real shadow lights the
	# ground alone, its twin the grass and the chest.
	"fire-shadow-props": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "fire_shadows": 3,
		"put_fire": [-3.0, 0.0], "put": [["tools:chest", [4.0, 0.0]]]},
	"fire-shadow-props-real": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "fire_shadows": 2,
		"put_fire": [-3.0, 0.0], "put": [["tools:chest", [4.0, 0.0]]]},
	"fire-shadows-real": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 2},
	# The torch among lone trees on a dark night: shadows of the trunks, drawn and real.
	"torch-shadows": {"time": 0.95, "season": 1, "moon": 0.0, "trees": true, "fire_shadows": 1, "hands": {"tool": "tools:torch", "facing": "s"}},
	# The light round the player on a dark meadow (light_ring): no light, a torch, a torch
	# and a lantern (one light, its range longer), and a torch in the grass.
	"path-meadow": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "trodden": [26, 3], "settle": true, "warm": true},
	"path-meadow-bare": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "trodden": [26, 3], "settle": true, "warm": true,
		"hide": ["chunks: grass"]},
	"light-torch-grass": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "facing": "s"}},
	"light-two": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "hands": {"tool": "tools:torch", "other": "tools:lantern", "facing": "s"}},
	# Two lanterns, one in each hand, on flat sand and on snow: the light is round with no bright
	# disc on Android (PixelView.set_light_range), and a step one level up beside the player is lit.
	"light-lanterns-sand": {"time": 0.95, "season": 1, "moon": 0.0, "place": "desert", "hide": ["chunks: grass"], "fog": false, "hands": {"tool": "tools:lantern", "other": "tools:lantern", "facing": "s"}},
	"light-lanterns-snow": {"time": 0.95, "season": 3, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass", "chunks: snowdrifts"], "fog": false, "weather": "clear", "hands": {"tool": "tools:lantern", "other": "tools:lantern", "facing": "s"}},
	"light-none": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "hands": {"tool": "tools:stone_axe", "facing": "s"}},
	"light-torch": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "hands": {"tool": "tools:torch", "facing": "s"}},
	"torch-shadows-real": {"time": 0.95, "season": 1, "moon": 0.0, "trees": true, "fire_shadows": 2, "hands": {"tool": "tools:torch", "facing": "s"}},
	# Two more campfires by the one at the spawn and an animal by the player: drawn
	# shadows from every fire.
	"three-fires": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4),
		"more_fires": [Vector3(4.5, 0.0, -4.0), Vector3(-3.5, 0.0, -5.0)], "animal": Vector3(-1.6, 0.0, -2.6),
		"fire_shadows": 1},
	# The same three fires close round the player, so the shadows cross.
	"three-fires-close": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.6),
		"more_fires": [Vector3(1.4, 0.0, -4.6), Vector3(-1.8, 0.0, -2.8)], "animal": Vector3(1.0, 0.0, -0.8),
		"fire_shadows": 1},
	# A dozen campfires round the player: more lights than one chunk takes by default, so
	# chunks each lit by a different few showed square edges (bug 2026-10-24).
	"many-fires": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4),
		"more_fires": [Vector3(-7.5, 0.0, -4.0), Vector3(-7.5, 0.0, -9.0), Vector3(-4.5, 0.0, -4.0), Vector3(-4.5, 0.0, -9.0), Vector3(-1.5, 0.0, -4.0), Vector3(-1.5, 0.0, -9.0), Vector3(1.5, 0.0, -4.0), Vector3(1.5, 0.0, -9.0), Vector3(4.5, 0.0, -4.0), Vector3(4.5, 0.0, -9.0), Vector3(7.5, 0.0, -4.0), Vector3(7.5, 0.0, -9.0)], "fire_shadows": 3},
	# Without a torch: only the faint glow round the player.
	"dim-meadow": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow"},
	"dim-trees": {"time": 0.95, "season": 1, "moon": 0.0, "trees": true, "fire_shadows": 1},
	# The torch held the other way and walking east: the flame stays at the hand.
	"torch-east": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "facing": "e", "right": true}},
	"torch-meadow-moon": {"time": 0.95, "season": 1, "moon": 1.0, "find": "meadow", "hands": {"tool": "tools:torch", "facing": "s"}},
	"torch-meadow": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "facing": "s"}},
	# The torch by a wall to the north: lit from the foot of the wall up.
	"torch-wall": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "wall": "north", "hands": {"tool": "tools:torch", "facing": "s"}},
	"glow-wall": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "wall": "north", "hands": {"tool": "resources:stone", "facing": "s"}},
	# Two torches on snowy slopes in the night's fog: the rings, the fog thinner round
	# the player, the drawn shadows of the slopes.
	"torch-snow": {"time": 0.95, "season": 3, "moon": 0.0, "slopes": true, "morning_fog": 1, "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	# Two torches on a beach of sandy steps and in a canyon: the blocks, slopes and cut
	# corners in the way of the light hide it, in their own shapes.
	"torch-beach": {"time": 0.95, "season": 1, "moon": 0.0, "place": "beach", "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	"torch-canyon": {"time": 0.95, "season": 1, "moon": 0.0, "place": "canyon", "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	# A torch in each hand: a flame at each.
	"torch-two": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	# Seen from behind: the flames burn ahead of the body and the figure hides them.
	"torch-back": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "n"}},
	# A tar torch, a candle and a lantern seen from behind, and from the side in the far hand.
	"tar-torch-back": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:tar_torch", "facing": "n"}},
	"tar-torch-far": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:tar_torch", "facing": "e"}},
	"candle-back": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:tallow_candle", "facing": "n"}},
	"candle-front": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:tallow_candle", "facing": "s"}},
	"lantern-front": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hands": {"tool": "tools:lantern", "facing": "s"}},
	# The same with the camera tilted low and steep: the rings stay round the torch.
	"torch-two-low": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "tilt": -4,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	"torch-two-steep": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "tilt": 3,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	# Blocks (a wall, a low wall, a pillar, a lone block), a chest and a workbench round
	# the campfire by the spawn, and an animal in the player's shadow: their shadows
	# drawn ("drawn", and "mixed" with the player's real), and the real ones to compare.
	"fire-blocks": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_blocks": true,
		"animal": Vector3(0.4, 0.0, -1.0), "fire_shadows": 1},
	"fire-blocks-mixed": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_blocks": true,
		"animal": Vector3(0.4, 0.0, -1.0), "fire_shadows": 3},
	"fire-blocks-real": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_blocks": true,
		"animal": Vector3(0.4, 0.0, -1.0), "fire_shadows": 2},
	# The sun moving over lone trees in the morning, frame by frame (see "sweep").
	"sun-sweep": {"time": 0.36, "season": 1, "trees": true, "sweep": 30},
	"sun-still": {"time": 0.36, "season": 1, "trees": true, "sweep": 30, "sweep_step": 0.0},
	"sun-smooth": {"time": 0.36, "season": 1, "trees": true, "sweep": 30, "sun_steps": 0},
	"sun-pcf13": {"time": 0.36, "season": 1, "trees": true, "sweep": 30, "sun_steps": 0, "shadow_filter": 4},
	"sun-hard": {"time": 0.36, "season": 1, "trees": true, "sweep": 30, "sun_steps": 0, "shadow_filter": 0},
	"moon-sweep": {"time": 0.9, "season": 1, "moon": 1.0, "trees": true, "sweep": 30, "fire_shadows": 0},
	# An animal in the player's shadow by day, in the morning and at sunrise.
	"animal-shadow": {"time": 0.36, "season": 1, "animal": Vector3(-0.55, 0.0, -0.45)},
	"animal-shadow-sunrise": {"time": 0.27, "season": 1, "animal": Vector3(-0.9, 0.0, 0.3)},
	"animal-shadows": {"time": 0.32, "season": 1, "place": "beach", "sun_steps": 0, "shadow_filter": 0,
		"shadow_zoo": [["animals:sparrow", 1, 0.8, 0], ["animals:sparrow", 3, 0.8, 1], ["animals:crow", 2, 0.8, 0],
			["animals:owl", 1, 0.8, 1], ["animals:duck", 3, 0.8, 0], ["animals:bear", 0, 0.0, 0], ["animals:wolf", 2, 0.0, 0],
			["animals:deer", 0, 0.0, 1], ["animals:rabbit", 2, 0.0, 0], ["animals:butterfly", 1, 0.5, 0]]},
	"animal-shadow-trees": {"time": 0.45, "season": 1, "trees": true, "animal": Vector3(-1.0, 0.0, -0.6)},
	# The torch by the same blocks, the fire put out.
	"torch-blocks": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.0, 0.0, 3.4), "fire_blocks": true,
		"fire_out": true, "fire_shadows": 1, "hands": {"tool": "tools:torch", "facing": "s"}},
	# The torch by the campfire put out: its shadow round and low like the fire, not a cube.
	"torch-campfire": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-1.2, 0.0, 1.4), "fire_out": true,
		"fire_shadows": 1, "hands": {"tool": "tools:torch", "facing": "s"}},
	# The campfire at dusk, when its shadows start.
	"fire-dusk": {"time": 0.78, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 2},
	"fire-dusk-before": {"time": 0.78, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 0},
	# The same with the shadows setting off.
	"fire-no-shadows": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "shadows": false},
	"fire-no-shadows-moon": {"time": 0.95, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "shadows": false},
	# Only the moon casts shadows, as before fires did.
	"fire-moon-before": {"time": 0.95, "season": 1, "moon": 1.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 0},
	"dawn": {"time": 0.255, "season": 1, "moon": 1.0},
	"sunrise": {"time": 0.28, "season": 1, "moon": 1.0},
	# Sunlight among the trees (SunRays): a clear day; none with a low sun or under the clouds after rain.
	"rays-day": {"time": 0.45, "season": 1},
	"rays-evening": {"time": 0.72, "season": 1},
	"rays-after-rain": {"time": 0.4, "season": 1, "weather": "cloudy", "after_rain": 1.0},
	# Shafts and flecks among the trees of a forest, in the morning, at noon and in the evening.
	# Shadows of lone trees in the afternoon as clouds close the sky: hard under a clear sky,
	# lighter and dithered softer at the edge the thicker the clouds (sun_reach in common.gdshaderinc).
	"overcast-shadows-0": {"time": 0.6, "season": 1, "weather": "clear", "trees": true, "clouds": 0.28, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"overcast-shadows-1": {"time": 0.6, "season": 1, "weather": "clear", "trees": true, "clouds": 0.6, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"overcast-shadows-2": {"time": 0.6, "season": 1, "weather": "clear", "trees": true, "clouds": 0.75, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"overcast-shadows-3": {"time": 0.6, "season": 1, "weather": "clear", "trees": true, "clouds": 0.95, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	# The same on the slopes and walls of cliffs (no speckles where the coarser map meets a slope).
	"overcast-cliffs-0": {"time": 0.6, "season": 1, "weather": "clear", "place": "cliffs", "clouds": 0.28, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"overcast-cliffs-2": {"time": 0.6, "season": 1, "weather": "clear", "place": "cliffs", "clouds": 0.75, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"overcast-cliffs-3": {"time": 0.6, "season": 1, "weather": "clear", "place": "cliffs", "clouds": 0.95, "cloud_pos": [0, 0], "hide": ["chunks: grass"]},
	"rays-forest-morning": {"time": 0.32, "season": 1, "forest": true},
	# The sun at about 23 degrees and at about 45: the rays half faded in, half out.
	"rays-forest-rising": {"time": 0.285, "season": 1, "forest": true},
	"rays-forest-high": {"time": 0.387, "season": 1, "forest": true},
	# Clouds gathering over a forest in the morning: the rays half gone.
	"rays-forest-clouds": {"time": 0.32, "season": 1, "forest": true, "clouds": 0.35},
	"rays-forest-noon": {"time": 0.47, "season": 1, "forest": true},
	"rays-forest-evening": {"time": 0.7, "season": 1, "forest": true},
	"rays-trees": {"time": 0.33, "season": 1, "trees": true},
	# A campfire and lanterns among the trees of a forest on a dark night (the trees lit from beside them).
	# The floor of a forest with its trees hidden, by day and on a dark night: the moss, the
	# mushrooms and how many glowing ones grow in the woods (Plants.GLOW_WOOD).
	"forest-floor": {"time": 0.42, "season": 1, "forest": true, "hide": ["chunks: crowns", "chunks: crown shadows", "chunks: trees"]},
	"forest-floor-night": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "forest": true,
		"hide": ["chunks: crowns", "chunks: crown shadows", "chunks: trees"]},
	"night-forest-fire": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "forest": true, "put_fire": [3, 3]},
	"night-forest-lamps": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "forest": true,
		"put": [["tools:lantern", [4, 2]], ["tools:lantern", [-6, -2]]]},
	# A lantern burned down stands empty beside a full one; the bag with full and empty lanterns,
	# the empty one picked (its wide button refills it with tar or fat).
	"lantern-night": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:lantern", [2, 1]], ["tools:lantern_empty", [-2, 1]]]},
	"lantern-day": {"time": 0.45, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:lantern", [2, 1]], ["tools:lantern_empty", [-2, 1]]]},
	# Sorting the bag by hand: a stack carried by the finger to another cell (SlotDrag).
	"bag-drag": {"time": 0.45, "season": 1, "bag": true, "slot_drag": [10, 14],
		"fill": [["tools:stone_axe", 1], ["tools:stone_pickaxe", 1], ["resources:log", 12], ["resources:stone", 24],
			["plants:raspberry", 9], ["animals:roasted_meat", 3], ["resources:fiber", 18], ["tools:torch", 4],
			["materials:planks", 8], ["resources:flint", 5], ["plants:apple", 6], ["tools:wooden_pickaxe", 1],
			["animals:fat", 2], ["materials:tar", 3]]},
	# The same carried onto the hotbar's slot and onto a hand under the window.
	"bag-drag-bar": {"time": 0.45, "season": 1, "bag": true, "slot_drag": [10, "bar", 3],
		"fill": [["tools:stone_axe", 1], ["tools:stone_pickaxe", 1], ["resources:log", 12], ["resources:stone", 24],
			["plants:raspberry", 9], ["animals:roasted_meat", 3], ["resources:fiber", 18], ["tools:torch", 4],
			["materials:planks", 8], ["resources:flint", 5], ["plants:apple", 6], ["tools:wooden_pickaxe", 1],
			["animals:fat", 2], ["materials:tar", 3]]},
	"bag-drag-hand": {"time": 0.45, "season": 1, "bag": true, "slot_drag": [11, "hand", 0],
		"fill": [["tools:stone_axe", 1], ["tools:stone_pickaxe", 1], ["resources:log", 12], ["resources:stone", 24],
			["plants:raspberry", 9], ["animals:roasted_meat", 3], ["resources:fiber", 18], ["tools:torch", 4],
			["materials:planks", 8], ["resources:flint", 5], ["plants:apple", 6], ["tools:wooden_pickaxe", 1],
			["animals:fat", 2], ["materials:tar", 3]]},
	"lantern-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 1,
		"fill": [["tools:lantern", 3], ["tools:lantern_empty", 2], ["materials:tar", 4], ["animals:fat", 2], ["tools:torch", 5]]},
	# An oil lamp in the hand at night; set down beside an empty one, a candle and a lantern (night and day);
	# the bag with full and empty lamps and fat, the empty one picked (its wide button refills it).
	"oil-lamp-front": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "hands": {"tool": "tools:oil_lamp", "facing": "s"}},
	"oil-lamp-night": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:oil_lamp", [2, 1]], ["tools:oil_lamp_empty", [-2, 1]], ["tools:tallow_candle", [-2, -3]], ["tools:lantern", [3, -3]]]},
	"oil-lamp-day": {"time": 0.45, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:oil_lamp", [2, 1]], ["tools:oil_lamp_empty", [-2, 1]], ["tools:tallow_candle", [-2, -3]], ["tools:lantern", [3, -3]]]},
	"oil-lamp-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 1,
		"fill": [["tools:oil_lamp", 3], ["tools:oil_lamp_empty", 2], ["animals:fat", 3], ["tools:raw_oil_lamp", 1], ["tools:lantern", 1]]},
	# A mushroom lamp in the hand at night (a cold steady light, no flame); set down beside an empty one, an oil lamp and
	# a lantern (night and day); the bag with full and empty lamps and glowing mushrooms.
	"glow-lamp-front": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "hands": {"tool": "tools:glow_lamp", "facing": "s"}},
	"glow-lamp-night": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:glow_lamp", [2, 1]], ["tools:oil_lamp", [-2, -3]], ["tools:lantern", [3, -3]]]},
	"glow-lamp-day": {"time": 0.45, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"put": [["tools:glow_lamp", [2, 1]], ["tools:oil_lamp", [-2, -3]], ["tools:lantern", [3, -3]]]},
	"glow-lamp-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 1,
		"fill": [["tools:glow_lamp", 3], ["tools:glow_lamp_empty", 2], ["plants:glow_mushroom", 8], ["tools:oil_lamp", 1], ["tools:lantern", 1]]},
	# Fireflies in a jar: an empty glass jar in the hand by a lake on a summer night, where the fireflies gather
	# (the button says «Catch fireflies»); the full jar in the hand; set down beside a mushroom lamp and a lantern;
	# the bag; the jar burning down in the hand, the fireflies flying off (frames).
	"firefly-catch": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "lake", "shore": true, "settings": {"pixel_scale": 3}, "hands": {"tool": "tools:glow_lamp_empty", "facing": "s"}},
	"firefly-jar-hand": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "lake", "shore": true, "settings": {"pixel_scale": 3}, "hands": {"tool": "tools:firefly_jar", "facing": "s"}},
	"firefly-jar-night": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "beach", "hide": ["chunks: grass"],
		"settings": {"pixel_scale": 3}, "put": [["tools:firefly_jar", [2, 1]], ["tools:glow_lamp", [-2, 1]]]},
	"firefly-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 1,
		"fill": [["tools:firefly_jar", 3], ["tools:glow_lamp_empty", 2], ["tools:glow_lamp", 1], ["plants:glow_mushroom", 4]]},
	"firefly-release": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "place": "lake", "shore": true, "settings": {"pixel_scale": 3}, "hands": {"tool": "tools:glow_lamp_empty", "facing": "s"}, "release": true, "frames_every": 14, "frames_ms": 300},
	# Fog on the ground: a light morning one in the low places and over water, a thick
	# morning one, the weather's fog and thick fog, and fog without the setting.
	"fog-morning": {"time": 0.27, "season": 1, "morning_fog": 1},
	"fog-morning-hills": {"time": 0.27, "season": 1, "morning_fog": 1, "slopes": true},
	"fog-morning-lake": {"time": 0.27, "season": 1, "morning_fog": 1, "place": "lake"},
	"fog-morning-dense": {"time": 0.27, "season": 1, "morning_fog": 2},
	"fog-dense-forest": {"time": 0.33, "season": 2, "weather": "dense_fog", "forest": true},
	"fog-dense-river": {"time": 0.33, "season": 2, "weather": "dense_fog", "place": "river"},
	"fog-simple": {"time": 0.33, "season": 2, "weather": "fog", "fog": false},
	# Thick fog at night, and the chromatic aberration setting.
	"fog-dense-night": {"time": 0.9, "season": 2, "weather": "dense_fog", "forest": true, "moon": 0.5},
	# Someone runs through thick fog and round a corner, stops, and jumps: the way they went parted behind them and closing
	# from its far end, a ring blown clear where they came down (FogWays). With --fixed-fps 30.
	"fog-ways": {"time": 0.33, "season": 2, "weather": "dense_fog", "find": "meadow", "hud": false, "walk": 1.0, "walk_way": [1, 1],
		"walk_turns": [[60, 1, -1]], "walk_stop": 105, "acts": [[118, 121, "jump"]], "frames_every": 150, "frames_ms": 0, "frames_only": [50, 104, 149]},
	"fx-chroma": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true, "settings": {"chroma": true}},
	"fx-soft-glow": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true, "settings": {"soft_glow": 2}},
	"fx-tilt-shift": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true, "settings": {"tilt_shift": 2}},
	"fx-chroma-glow": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true, "settings": {"chroma": true, "soft_glow": 2}},
	# A rainbow after rain, away from the sun: morning (the sun in the east, the bow in
	# the west), noon (low and faint) and evening.
	# The northern lights over a polar land on a winter night (AirEffects._aurora).
	"aurora-tundra": {"time": 0.97, "season": 3, "weather": "clear", "place": "tundra", "aurora": 1.0, "moon": 0.0,
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"]},
	"aurora-ice": {"time": 0.02, "season": 3, "weather": "clear", "place": "ice_waste", "aurora": 0.7, "moon": 0.5,
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "hide": ["chunks: grass"]},
	"rainbow-morning": {"time": 0.32, "season": 1, "after_rain": 1.0, "puddles": 0.6, "rainbow": 1.0},
	"rainbow-noon": {"time": 0.47, "season": 1, "after_rain": 1.0, "puddles": 0.6, "rainbow": 1.0},
	"rainbow-evening": {"time": 0.7, "season": 1, "after_rain": 1.0, "puddles": 0.6, "rainbow": 1.0},
	# Puddles: just after rain, half dried, and in the rain.
	"puddles": {"time": 0.42, "season": 1, "puddles": 1.0, "after_rain": 1.0},
	"puddles-drying": {"time": 0.42, "season": 1, "puddles": 0.35},
	"puddles-rain": {"time": 0.5, "season": 1, "rain": true, "puddles": 1.0},
	# Puddles frozen over after a frosty night, early in the morning, and half thawed later.
	"puddles-ice": {"time": 0.34, "season": 0, "weather": "clear", "puddles": 1.0, "ice": 1.0, "puddle": true, "hide": ["chunks: grass"]},
	"puddles-ice-thaw": {"time": 0.4, "season": 0, "weather": "clear", "puddles": 1.0, "ice": 0.4, "puddle": true, "hide": ["chunks: grass"]},
	"rays-off": {"time": 0.45, "season": 1, "rays": false},
	"fog": {"time": 0.33, "season": 2, "weather": "fog"},
	# The player's spot in the test world in a dense summer morning fog (2026-11-14): the fog
	# over the land's edges and its borders.
	"ground-fog-spot": {"clock": 0.327, "season": 1, "weather": "dense_fog", "at": [8, -24]},
	"downpour": {"time": 0.5, "season": 1, "weather": "downpour"},
	"storm": {"time": 0.6, "season": 1, "weather": "storm"},
	"storm-quake": {"time": 0.6, "season": 1, "weather": "storm", "quake": 2.5, "frames_every": 22, "frames_ms": 100},
	"hail": {"time": 0.45, "season": 0, "weather": "hail"},
	"hail-ground": {"time": 0.45, "season": 1, "weather": "hail", "hail_lies": 1.0, "forest": true, "cabin": true, "settle": true, "hud": false},
	"blizzard": {"time": 0.45, "season": 3, "weather": "blizzard"},
	"sandstorm": {"time": 0.45, "season": 1, "weather": "sandstorm"},
	# The wind: its side, the autumn gale stripping the
	# leaves and breaking branches, the leaves fallen under the crowns.
	"blizzard-north": {"time": 0.45, "season": 3, "weather": "blizzard", "wind": -2.0},
	"gale-autumn": {"time": 0.45, "season": 2, "forest": true, "weather": "storm", "wind": 0.6, "leaf_fall": 0.6, "windfall": true},
	# The trees swaying in the wind (tree_volume.gdshader): a breeze and a storm in
	# summer, the storm tearing leaves off the crowns (Effects.torn); frames 0.4 s apart.
	"wind-trees-breeze": {"time": 0.42, "season": 1, "forest": true, "weather": "clear", "gust": 0.3, "wind": 0.0,
		"hide": ["chunks: grass"], "frames_every": 14, "frames_ms": 400},
	"wind-trees-storm": {"time": 0.42, "season": 1, "forest": true, "weather": "clear", "gust": 2.0, "wind": 0.0,
		"hide": ["chunks: grass"], "frames_every": 14, "frames_ms": 400},
	# Gusts of wind running over the grass in waves (grass.gdshader, wind_wave): a tall meadow
	# and a field of ears in a breeze and in a storm; frames 0.25 s apart.
	"wind-grass-meadow": {"time": 0.42, "season": 1, "find": "meadow", "weather": "clear", "gust": 0.5, "wind": 0.6,
		"frames_every": 24, "frames_ms": 250},
	"wind-grass-ears": {"time": 0.42, "season": 1, "find": "ears", "weather": "clear", "gust": 0.5, "wind": 0.6,
		"frames_every": 24, "frames_ms": 250},
	"wind-grass-storm": {"time": 0.42, "season": 1, "find": "meadow", "weather": "clear", "gust": 2.0, "wind": 0.6,
		"frames_every": 24, "frames_ms": 250},
	# A storm blows the clearing's two trees over downwind (WorldActions.blow_down): frames of
	# the fall 0.2 s apart, then the fallen trunks by their stumps. Wind to the east, then to the south.
	"storm-fell-e": {"time": 0.42, "season": 1, "clearing": true, "weather": "clear", "gust": 2.0, "wind": 0.0,
		"blow_down": 2, "fell_after": 8, "hide": ["chunks: grass", "player"], "xray": false},
	"storm-fell-s": {"time": 0.42, "season": 1, "clearing": true, "weather": "clear", "gust": 2.0, "wind": PI / 2,
		"blow_down": 2, "fell_after": 8, "hide": ["chunks: grass", "player"], "xray": false},
	# The wind carries seeds east (Storms, WorldActions.blow_seeds): a patch of bare ground
	# (north) and of grass cut short (south) east of the player, before and after a day of
	# a full wind.
	"seeds-before": {"time": 0.42, "season": 1, "find": "meadow", "weather": "clear", "gust": 0.0, "wind": 0.0,
		"blow_seeds": 0.0},
	"seeds-after": {"time": 0.42, "season": 1, "find": "meadow", "weather": "clear", "gust": 0.0, "wind": 0.0,
		"blow_seeds": 1.0},
	"litter-autumn": {"time": 0.42, "season": 2, "forest": true, "leaf_fall": 1.0},
	"cave": {"time": 0.45, "season": 1, "cut": -4},
	"underground": {"time": 0.45, "season": 1, "underground": true},
	# The kinds of caves (Biomes.CAVES), each by a cell of its own: a mushroom cave, a
	# crystal cave, a flooded one, a deep one and a lava cave.
	"cave-mushroom": {"time": 0.45, "season": 1, "cave_kind": "mushroom_cave", "cave_mark": "mycelium"},
	"cave-crystal": {"time": 0.45, "season": 1, "cave_kind": "crystal_cave", "cave_mark": "crystal"},
	"cave-flooded": {"time": 0.45, "season": 1, "cave_kind": "flooded_cave", "cave_mark": "water", "hands": {"tool": "tools:torch", "facing": "s", "stay": true}},
	"cave-deep": {"time": 0.45, "season": 1, "cave_kind": "deep_cave", "cave_mark": "deepstone", "hands": {"tool": "tools:torch", "facing": "s", "stay": true}},
	"cave-lava": {"time": 0.45, "season": 1, "cave_kind": "lava_cave", "cave_mark": "lava"},
	# The caves of the coloured gems, their druses glowing.
	"cave-turquoise": {"time": 0.45, "season": 1, "cave_kind": "turquoise_cave", "cave_mark": "turquoise", "world": GEM_WORLD},
	"cave-emerald": {"time": 0.45, "season": 1, "cave_kind": "emerald_cave", "cave_mark": "emerald", "world": GEM_WORLD},
	"cave-amethyst": {"time": 0.45, "season": 1, "cave_kind": "amethyst_cave", "cave_mark": "amethyst", "world": GEM_WORLD},
	"cave-topaz": {"time": 0.45, "season": 1, "cave_kind": "topaz_cave", "cave_mark": "topaz", "world": GEM_WORLD},
	"cave-ruby": {"time": 0.45, "season": 1, "cave_kind": "ruby_cave", "cave_mark": "ruby", "world": GEM_WORLD},
	"underground-winter": {"time": 0.45, "season": 3, "rain": true, "underground": true},
	# The deepest cave floor near the spawn of a world with many caves (world_caves 2 in
	# settings.cfg) in the view in layers, dense, early, from the head.
	"deep-cave": {"time": 0.45, "season": 1, "underground": true},
	"deep-cave-dense": {"time": 0.45, "season": 1, "underground": true,
		"settings": {"layer_density": 2, "layer_front_from": 6, "layer_above_from": 6, "layer_above_stretch": 4}},
	"deep-cave-early": {"time": 0.45, "season": 1, "underground": true,
		"settings": {"layer_front_from": 2, "layer_above_from": 2}},
	"deep-cave-head": {"time": 0.45, "season": 1, "underground": true, "settings": {"layer_line": 12}},
	"deep-cave-turn": {"time": 0.45, "season": 1, "underground": true, "turn": 1},
	"hut": {"time": 0.42, "season": 1, "hut": true},
	# Walls and floors of every building material in a row (stone, planks, brick, log
	# wall, wattle, cut stone).
	"build-materials": {"time": 0.4, "season": 1, "walls": true},
	# Building decay: the walls of every material, half their cells cracked
	# (WorldData.cracks, places.crack_near).
	"decay-cracks": {"time": 0.4, "season": 1, "walls": true, "cracks": true},
	# The same walls left 2.5 game days a stage (places.age_near): wattle and the hut a
	# ruin of their lowest row, the wooden walls two rows, brick and cut stone cracked.
	"decay-ruins": {"time": 0.4, "season": 1, "walls": true, "ruins": 2.5},
	# Wear growing with a block's age and the crack steps of building decay (places.aging):
	# built 0, 15, 30, 45, 60 days ago, of no known day, cracked at steps 1, 2, 3.
	"aging-brick": {"time": 0.4, "season": 1, "aging": "materials:brick", "clear_trees": [-30, -24, 30, 24], "clear_leaves": true, "hide": ["chunks: grass"]},
	"aging-planks": {"time": 0.4, "season": 1, "aging": "materials:planks", "clear_trees": [-30, -24, 30, 24], "clear_leaves": true, "hide": ["chunks: grass"]},
	"aging-stone": {"time": 0.4, "season": 1, "aging": "materials:cut_stone", "clear_trees": [-30, -24, 30, 24], "clear_leaves": true, "hide": ["chunks: grass"]},
	"aging-roof": {"time": 0.4, "season": 1, "aging": "materials:roof_tiles", "clear_trees": [-30, -24, 30, 24], "clear_leaves": true, "hide": ["chunks: grass"]},
	# A cliff of turf, soil, stone with ore veins, sand, clay and a block of brick
	# (Places.strata): how materials meet on the sides of cells.
	"strata": {"time": 0.42, "season": 1, "strata": true},
	# A rope with a grappling hook (backlog 2к item 10, Places.rope_cliff): thrown up a cliff four high from its
	# foot and down it from the top; the player at the foot with one in hand, half way up, on top by the hook.
	"rope-below": {"time": 0.42, "season": 1, "rope_cliff": "below", "hide": ["chunks: grass"], "settings": {"pixel_scale": 3}},
	"rope-foot": {"time": 0.42, "season": 1, "rope_cliff": "foot", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"hands": {"tool": "tools:grapple", "stay": true, "facing": "n"}},
	"rope-climb": {"time": 0.42, "season": 1, "rope_cliff": "climb", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"rope-top": {"time": 0.42, "season": 1, "rope_cliff": "top", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"rope-side": {"time": 0.42, "season": 1, "rope_cliff": "below", "turn": 2, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"strata-turn": {"time": 0.42, "season": 1, "strata": true, "turn": 1},
	# The blueprint: a room of planks half built (its lowest level up, the rest a ghost)
	# with a floor's ghost inside, and a wall's ghost of brick beside it.
	"build-plan": {"time": 0.4, "season": 1, "plan": true},
	# The build mode (BuildMode): the palette in the hotbar's place, the panel over it, a
	# wall's stroke over the ghost (red where it would go inside blocks), taking the ghost
	# off, a box on the ground, the interior filter.
	"build-mode": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw"},
	# The blueprint's ghost alone in the build mode (PlanView), grass hidden: walls, a floor,
	# ramps and a fence to build, a trench to dig; then turned.
	"build-ghost": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false, "hud": false,
		"hide": ["chunks: grass"]},
	"build-ghost-turned": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false, "hud": false,
		"hide": ["chunks: grass"], "turn": 1},
	# A table new from the bag held up in the build mode where it fits (its model only) and
	# where it does not (its cells red).
	# A room drawn north of the player with «Дверь в комнате» on (a ghost door in its south
	# wall), off, and on with the player west of it (the door in its west wall); grass hidden.
	# The shape «roof» (backlog 2з item 6): a shed, a gable and a hipped roof of tiles built over
	# plank walls, seen from the south and turned; one roof drawn over walls as a blueprint, the panel showing it.
	"build-roofs": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "hud": false, "xray": false,
		"flights": [[0, "square", Vector3i(-13, 0, -6), Vector3i(-7, 0, -2), 3], [1, "roof", Vector3i(-13, 3, -6), Vector3i(-7, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(-3, 0, -6), Vector3i(3, 0, -2), 3], [10, "roof", Vector3i(-3, 3, -6), Vector3i(3, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(7, 0, -6), Vector3i(13, 0, -2), 3], [3, "roof", Vector3i(7, 3, -6), Vector3i(13, 3, -2), 1, "materials:roof_tiles"]]},
	"build-roofs-turned": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "hud": false, "xray": false, "turn": 1,
		"flights": [[0, "square", Vector3i(-13, 0, -6), Vector3i(-7, 0, -2), 3], [1, "roof", Vector3i(-13, 3, -6), Vector3i(-7, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(-3, 0, -6), Vector3i(3, 0, -2), 3], [10, "roof", Vector3i(-3, 3, -6), Vector3i(3, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(7, 0, -6), Vector3i(13, 0, -2), 3], [3, "roof", Vector3i(7, 3, -6), Vector3i(13, 3, -2), 1, "materials:roof_tiles"]]},
	"build-roofs-turned-back": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "hud": false, "xray": false, "turn": 7,
		"flights": [[0, "square", Vector3i(-13, 0, -6), Vector3i(-7, 0, -2), 3], [1, "roof", Vector3i(-13, 3, -6), Vector3i(-7, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(-3, 0, -6), Vector3i(3, 0, -2), 3], [10, "roof", Vector3i(-3, 3, -6), Vector3i(3, 3, -2), 1, "materials:roof_tiles"],
			[0, "square", Vector3i(7, 0, -6), Vector3i(13, 0, -2), 3], [3, "roof", Vector3i(7, 3, -6), Vector3i(13, 3, -2), 1, "materials:roof_tiles"]]},
	"build-roof-ghost-phone": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "touch": true, "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "ghost": true,
		"flights": [[0, "square", Vector3i(-3, 0, -6), Vector3i(3, 0, -2), 3, "materials:planks", false],
			[3, "roof", Vector3i(-3, 3, -6), Vector3i(3, 3, -2), 1, "materials:roof_tiles"]]},
	"build-roof-ghost": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "ghost": true,
		"flights": [[0, "square", Vector3i(-3, 0, -6), Vector3i(3, 0, -2), 3, "materials:planks", false],
			[3, "roof", Vector3i(-3, 3, -6), Vector3i(3, 3, -2), 1, "materials:roof_tiles"]]},
	# The copy of a building (the shape «copy», backlog 2з item 7): a plank house with a tiled gable roof, a door and
	# two windows; the box drawn round it, its copy held east of it (as taken, and turned a quarter and mirrored), the copy laid as a
	# ghost, and the copy held on a phone with the panel.
	"build-copy-select": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3}, "flights": [[0, "square", Vector3i(-7, 0, -8), Vector3i(-1, 0, -4), 3], [2, "roof", Vector3i(-7, 3, -8), Vector3i(-1, 3, -4), 1, "materials:roof_tiles"]],
		"building_copy": {"box": [Vector3i(-8, -1, -9), Vector3i(0, -1, -3)], "openings": [["tools:door", Vector3i(-4, 0, -4)], ["tools:window", Vector3i(-6, 1, -4)], ["tools:window", Vector3i(-2, 1, -4)]], "show": "select"}},
	"build-copy-paste": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3}, "flights": [[0, "square", Vector3i(-7, 0, -8), Vector3i(-1, 0, -4), 3], [2, "roof", Vector3i(-7, 3, -8), Vector3i(-1, 3, -4), 1, "materials:roof_tiles"]],
		"building_copy": {"box": [Vector3i(-8, -1, -9), Vector3i(0, -1, -3)], "openings": [["tools:door", Vector3i(-4, 0, -4)], ["tools:window", Vector3i(-6, 1, -4)], ["tools:window", Vector3i(-2, 1, -4)]], "at": Vector3i(8, -1, -6), "show": "paste"}},
	"build-copy-turned": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3}, "flights": [[0, "square", Vector3i(-7, 0, -8), Vector3i(-1, 0, -4), 3], [2, "roof", Vector3i(-7, 3, -8), Vector3i(-1, 3, -4), 1, "materials:roof_tiles"]],
		"building_copy": {"box": [Vector3i(-8, -1, -9), Vector3i(0, -1, -3)], "openings": [["tools:door", Vector3i(-4, 0, -4)], ["tools:window", Vector3i(-6, 1, -4)], ["tools:window", Vector3i(-2, 1, -4)]], "at": Vector3i(8, -1, -6), "turns": 1, "mirror": true, "show": "paste"}},
	"build-copy-laid": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3}, "flights": [[0, "square", Vector3i(-7, 0, -8), Vector3i(-1, 0, -4), 3], [2, "roof", Vector3i(-7, 3, -8), Vector3i(-1, 3, -4), 1, "materials:roof_tiles"]],
		"building_copy": {"box": [Vector3i(-8, -1, -9), Vector3i(0, -1, -3)], "openings": [["tools:door", Vector3i(-4, 0, -4)], ["tools:window", Vector3i(-6, 1, -4)], ["tools:window", Vector3i(-2, 1, -4)]], "at": Vector3i(8, -1, -6), "show": "laid"}},
	"build-copy-phone": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "touch": true, "flights": [[0, "square", Vector3i(-7, 0, -8), Vector3i(-1, 0, -4), 3], [2, "roof", Vector3i(-7, 3, -8), Vector3i(-1, 3, -4), 1, "materials:roof_tiles"]],
		"building_copy": {"box": [Vector3i(-8, -1, -9), Vector3i(0, -1, -3)], "openings": [["tools:door", Vector3i(-4, 0, -4)], ["tools:window", Vector3i(-6, 1, -4)], ["tools:window", Vector3i(-2, 1, -4)]], "at": Vector3i(2, -1, 2), "kept": 2, "show": "paste"}},
	"build-blueprint-house": {"skills": {"build": 5}, "time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3},
		"building_copy": {"ready": "core:house", "at": Vector3i(4, -1, -4), "show": "paste"}},
	"build-blueprint-phone": {"skills": {"build": 5}, "time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "touch": true,
		"building_copy": {"ready": "core:cabin", "swaps": {"roof": "materials:roof_tiles"}, "furnish": true, "at": Vector3i(2, -1, -3), "show": "paste"}},
	"build-blueprint-street": {"skills": {"build": 6}, "time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3},
		"building_copy": {"ready": "core:street", "at": Vector3i(4, -1, -4), "show": "laid"}},
	"build-blueprint-bridge": {"skills": {"build": 6}, "time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "build_mode": "draw", "hide": ["chunks: grass"], "clear_trees": [-22, -18, 22, 22], "settings": {"pixel_scale": 3},
		"building_copy": {"ready": "core:stone_wall", "repeats": 3, "at": Vector3i(2, -1, -4), "show": "paste"}},
	"build-room-door": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(-3, 0, -9), Vector3i(3, 0, -4)], "room_door": true, "hide": ["chunks: grass"]},
	"build-room-no-door": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(-3, 0, -9), Vector3i(3, 0, -4)], "room_door": false, "hide": ["chunks: grass"]},
	"build-lacking": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(-3, 0, -9), Vector3i(3, 0, -4)], "room_door": false, "hide": ["chunks: grass"],
		"lacking": {"give": [["resources:log", 24], ["tools:stone_axe", 1], ["materials:planks", 6]], "know": ["tools:planks"]}},
	"build-lacking-auto": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(-3, 0, -9), Vector3i(3, 0, -4)], "room_door": false, "hide": ["chunks: grass"],
		"lacking": {"give": [["resources:log", 24], ["tools:stone_axe", 1], ["materials:planks", 6]], "know": ["tools:planks"], "auto": true}},
	"build-lacking-phone": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "touch": true, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(-3, 0, -9), Vector3i(3, 0, -4)], "room_door": false, "hide": ["chunks: grass"],
		"lacking": {"give": [["resources:log", 24], ["tools:stone_axe", 1], ["materials:planks", 6]], "know": ["tools:planks"], "auto": true}},
	"build-room-door-west": {"time": 0.4, "season": 1, "weather": "clear", "place": "meadow", "find": "meadow", "settings": {"pixel_scale": 3}, "turn": 6, "build_mode": "draw", "kind": "cube", "height": 5, "stroke": false,
		"stroke_at": [Vector3i(3, 0, -5), Vector3i(9, 0, 1)], "room_door": true, "hide": ["chunks: grass"]},
	"build-hold": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false,
		"hold_new": ["tools:table", Vector3i(2, 0, 2), true]},
	"build-hold-bad": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false,
		"hold_new": ["tools:table", Vector3i(2, 0, 2), false]},
	# A finger pressed on a phone in a room's corner (places.build_room) with a thing of the
	# bag chosen (2026-11-26): the thing shows at once under the
	# finger; a door and a window pressed on a wall from aside
	# stand in its plane, a bed and a chair pressed by a wall have their backs to it.
	# A chair pressed two cells before the player (nearer the camera), the view as it is
	# and turned round: culled by its sheared box (Props.fit), it shows (on high ground a
	# margin all round culled it as the camera turned, 2026-11-26).
	# A campfire pressed before the player and tapped there (user 2026-11-27): held up and set
	# into the blueprint as a ghost, as every other thing.
	"build-campfire-held": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["core:campfire", Vector3(0.5, 0.0, 2.5)]},
	"build-campfire-ghost": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["core:campfire", Vector3(0.5, 0.0, 2.5)]},
	"build-lift-chair-front": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:wooden_chair", Vector3(0.5, 0.0, 2.5)]},
	"build-lift-chair-front-turned": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "turn": 2, "press": ["tools:wooden_chair", Vector3(0.5, 0.0, 2.5)]},
	"build-lift-table": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:table", Vector3(-2.5, 0.0, -2.5)]},
	"build-lift-door": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:door", Vector3(-5.5, 0.6, -5.98)]},
	"build-lift-window": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:window", Vector3(-3.5, 1.5, -5.98)]},
	# A door pressed on the west wall's face, the view turned to see it (a step to the left).
	"build-lift-door-west": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "turn": 1, "press": ["tools:door", Vector3(-6.98, 0.6, -4.5)]},
	"build-lift-bed": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:wooden_bed", Vector3(-1.5, 0.0, -5.5)]},
	# A bed new from the bag held in the open of the room, then turned a quarter by a second
	# finger (BuildMode.second_finger, 2026-11-27).
	"build-twist-0": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:wooden_bed", Vector3(-3.5, 0.0, -3.0)]},
	"build-twist-1": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:wooden_bed", Vector3(-3.5, 0.0, -3.0)], "second_turn": 1},
	"build-lift-chair": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "press": ["tools:wooden_chair", Vector3(-6.5, 0.0, -1.5)]},
	# The ghost of lone stairs rising away from the player (north), then tapped twice: turned
	# a quarter (Plans.turn_form); the panel has no turn button (2026-11-26).
	# A door and a window set into the room's north wall moved along it by a finger, and a
	# door taken back into the bag (2026-11-26, the building UX's PR 2): "opening" = [item,
	# its wall cell from the feet, the cell it is moved to, "before" | "held" | "moved" |
	# "taken"] (shot.gd _move_opening).
	"build-move-door-before": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), "before"]},
	"build-move-door-held": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), "held"]},
	"build-move-door": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), "moved"]},
	"build-move-window-before": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:window_3x2", Vector3i(-5, 1, -7), Vector3i(-4, 1, -7), "before"]},
	"build-move-window": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:window_3x2", Vector3i(-5, 1, -7), Vector3i(-4, 1, -7), "moved"]},
	"build-tap-by-door": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), Vector3(-4.75, 0.6, -6.98)]},
	"build-tap-by-door-floor": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), Vector3(-5.5, 0.0, -6.3)]},
	"build-tap-by-door-points": {"time": 0.4, "season": 1, "build_room": true, "offset": Vector3(-2.0, 0.0, -2.0), "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7),
		[Vector3(-5.5, 0.6, -6.98), Vector3(-5.5, 1.5, -6.98), Vector3(-4.7, 0.6, -6.98), Vector3(-4.3, 0.6, -6.98), Vector3(-3.8, 0.6, -6.98),
		Vector3(-6.3, 0.6, -6.98), Vector3(-6.8, 0.6, -6.98), Vector3(-5.5, 2.5, -6.98), Vector3(-5.5, 3.0, -7.5),
		Vector3(-5.5, 0.0, -5.7), Vector3(-5.5, 0.0, -5.2), Vector3(-4.5, 0.0, -5.7)]]},
	"build-take-door": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "opening": ["tools:door", Vector3i(-6, 0, -7), Vector3i(-3, 0, -7), "taken"]},
	# Things set down by the blueprint (2026-11-26, the building UX's PR 3): a ghost wall across
	# the room with a ghost door in it, a ghost window in the brick wall, a ghost table and a
	# chair ("ghosts": "drawn"); a chair new from the bag held over the floor in the same look;
	# the blueprint built by the action button, blocks first, then the things ("built").
	"build-ghosts": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "drawn"},
	"build-ghosts-held": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "drawn", "press": ["tools:wooden_chair", Vector3(-1.5, 0.0, -1.5)]},
	"build-ghosts-built": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "built"},
	# The ghost chair tapped once (taken off the blueprint) and twice (turned); the ghost table
	# held up and carried two cells east ("dragged"), and let go there ("moved").
	"build-ghosts-tapped": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "tapped"},
	"build-ghosts-turned": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "turned"},
	"build-ghosts-dragged": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "dragged"},
	"build-ghosts-moved": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "ghosts": "moved"},
	# Undo and redo (2026-11-26, the building UX's PR 4): a ghost wall drawn, undone by the
	# bar's ↶, done again by its ↷.
	"build-undo-drawn": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "undo": "drawn"},
	"build-undo-undone": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "undo": "undone"},
	"build-undo-redone": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "undo": "redone"},
	# What the blueprint near needs (2026-11-26, the building UX's PR 5): need top left of the
	# palette's cells (cold, red when short), the table needed and none in the bag dimmed.
	"build-need": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "need": true},
	# A room and walls drawn on uneven ground (2026-11-26, the building UX's PR 6): as it
	# lies (bumps block, dips hang red) and levelled (Plans.earthwork: bumps to dig, dips
	# filled with soil).
	"build-level-off": {"time": 0.4, "season": 1, "uneven": false, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"]},
	"build-level-on": {"time": 0.4, "season": 1, "uneven": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"]},
	"build-level-built": {"time": 0.4, "season": 1, "uneven": true, "built": true, "build_mode": "draw",
		"stroke": false, "touch": true, "hide": ["chunks: grass"]},
	# A ceiling's ghost drawn over plank walls with the levelling on (places.ceiling): the room
	# under it is left open, not filled with soil; then its earthwork built and the ceiling's
	# ghost taken off: the room and the dip in it are as they were.
	"build-ceiling": {"time": 0.4, "season": 1, "ceiling": "ghost", "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"]},
	"build-ceiling-earth": {"time": 0.4, "season": 1, "ceiling": "earth", "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"]},
	# The eyedropper (BuildMode.pick_at) in a room's corner (places.build_room): on, planks in
	# the hand; then a tap on the brick wall west took brick.
	"build-pick-on": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "pick": true},
	"build-pick-brick": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "pick": Vector3(-7.5, 1.5, -3.5)},
	# Replacing the material (BuildMode.replacing, the building UX's PR 8) along the brick
	# wall north of the room's corner, planks in hand: the stroke held (the box, the blocks to
	# replace lit), the wall marked, its two lower rows rebuilt of planks.
	"build-replace-stroke": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "replace",
		"touch": true, "hide": ["chunks: grass"]},
	"build-replace-marked": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "replace", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "replace": "marked"},
	"build-replace-built": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "replace", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "replace": "built"},
	# The eraser along the brick wall (2026-11-30): the frame as high as set, the blocks built in it red,
	# then marked to be taken down by the action button.
	"build-erase-built-stroke": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "erase", "erase_wall": true,
		"touch": true, "hide": ["chunks: grass"], "height": 2},
	"build-erase-built-marked": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "erase", "erase_wall": true,
		"stroke": false, "erase_send": true, "touch": true, "hide": ["chunks: grass"], "height": 2},
	"build-lone-stairs": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "form": 3, "lone": [3, Vector3i(-3, 0, -3), 2]},
	"build-lone-stairs-turned": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "form": 3, "lone": [3, Vector3i(-3, 0, -3), 2], "tapped": true},
	# A door tapped on a wall by a finger (2026-11-26): on the brick wall north, on a ghost wall.
	# The build cut of the floors (2026-11-27): in a house of two floors (places.two_floors) the
	# level buttons step by the room's height; only what is built is cut, the trees stay.
	"build-floors-1": {"time": 0.4, "season": 1, "two_floors": true, "build_mode": "draw", "stroke": false,
		"kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"], "build_floor": 0},
	"build-floors-2": {"time": 0.4, "season": 1, "two_floors": true, "build_mode": "draw", "stroke": false,
		"kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"], "build_floor": 1},
	# A wall 4 high drawn on the player's floor: the stroke's cells stay whole over the cut
	# (the user's ask, 2026-12-07).
	"build-stroke-over-cut": {"time": 0.4, "season": 1, "two_floors": true, "build_mode": "draw",
		"kind": "line", "height": 4, "touch": true, "hide": ["chunks: grass"], "build_floor": 0},
	# Standing on the upper floor, the floor below looked at.
	"build-floors-down": {"time": 0.4, "season": 1, "two_floors": true, "upper": true, "build_mode": "draw",
		"stroke": false, "kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"], "build_floor": -1},
	# Entering the build mode: all floors show until a level button is pressed (2026-11-27).
	"build-floors-enter": {"time": 0.4, "season": 1, "two_floors": true, "build_mode": "draw", "stroke": false,
		"kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"]},
	# The floor below the house's: what was built is left out, the ground under it and
	# round it shows its dark section, not a hole (2026-11-27); `sunk` lays the lower
	# floor in place of the ground's top cell.
	"build-floors-under": {"time": 0.4, "season": 1, "two_floors": true, "build_mode": "draw", "stroke": false,
		"kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"], "build_floor": -1},
	"build-floors-under-sunk": {"time": 0.4, "season": 1, "two_floors": true, "sunk": true, "build_mode": "draw",
		"stroke": false, "kind": "cube", "height": 5, "touch": true, "hide": ["chunks: grass"], "build_floor": -1},
	# The same house out of the build mode, the view cut by hand under its floor: the caps
	# of the cut the dark section under the house is drawn like.
	"build-floors-cut": {"time": 0.4, "season": 1, "two_floors": true, "touch": true, "hide": ["chunks: grass"],
		"cut": -2},
	"build-floors-off": {"time": 0.4, "season": 1, "two_floors": true, "touch": true, "hide": ["chunks: grass"]},
	"build-tap-door": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:door", Vector3(-4.75, 0.6, -6.98)]},
	"build-tap-door-ghost": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:door", Vector3(-4.5, 0.6, -3.98), true]},
	"build-tap-door-room": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:door", Vector3(-1.5, 0.6, 1.98), "room"]},
	"build-tap-door-room-ground": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:door", Vector3(-1.5, 0.0, 2.6), "room"]},
	# A ghost door tapped into the north wall, ghost chairs round the player (before, behind,
	# beside): each shows where it stands, the door in the opening it will cut (2026-11-26).
	"build-ghosts-round": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:door", Vector3(-4.5, 0.6, -6.98), false, true]},
	"build-tap-window": {"time": 0.4, "season": 1, "build_room": true, "build_mode": "draw", "stroke": false,
		"touch": true, "hide": ["chunks: grass"], "tap_thing": ["tools:window", Vector3(-3.5, 1.5, -6.98)]},
	"build-mode-erase": {"time": 0.4, "season": 1, "plan": true, "build_mode": "erase"},
	"build-mode-cube": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "kind": "cube"},
	# The palette's tabs (BuildPalette.FILTERS): a block chosen shows «Блоки»; the other four.
	"build-tab-furniture": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "furniture"},
	"build-tab-decor": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "decor"},
	"build-tab-light": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "light"},
	# A torch of the «Свет» tab held up where it goes, as a thing new from the bag is.
	"build-hold-light": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false,
		"block": "tools:torch", "hold_new": ["tools:torch", Vector3i(2, 0, 2), true]},
	"build-tab-building": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "building"},
	# The panel shows what works on the tab (2026-12-20): a fence keeps its line or square, a lantern
	# the floor or ceiling switch.
	"build-tab-fence": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false,
		"block": "tools:fence"},
	"build-tab-lantern": {"kit": BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false,
		"block": "tools:lantern"},
	"build-forms": {"time": 0.4, "season": 1, "forms": true, "hud": false, "turn": 1, "offset": Vector3(0, 0, -3)},
	"build-forms-turned": {"time": 0.4, "season": 1, "forms": true, "hud": false, "turn": 3, "offset": Vector3(0, 0, -3)},
	"build-mode-flatten": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "kind": "flatten"},
	"build-mode-forms": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "form": 3},
	# Flights of ramps, stairs and upturned ramps built along lines and a square of stairs
	# drawn (Plans.flight).
	"build-mode-flights": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "flights": [
		[1, "line", Vector3i(-16, 0, 8), Vector3i(-16, 0, 3), 6], [3, "line", Vector3i(-13, 0, 8), Vector3i(-13, 0, 3), 6],
		[2, "line", Vector3i(-10, 0, 8), Vector3i(-10, 0, 3), 6], [3, "square", Vector3i(-7, 0, 8), Vector3i(-2, 0, 3), 5]]},
	# Bands one block thick (Plans.BAND) along lines rising east, seen from the side: a
	# ramp, stairs, an upturned ramp; built, then as a ghost. Then flights drawn as planes:
	# filled stairs, a band of ramps, a band of stairs.
	"build-mode-bands": {"time": 0.4, "season": 1, "build_mode": "draw", "hide": ["chunks: grass"],
		"flights": [[33, "line", Vector3i(-4, 0, -3), Vector3i(3, 0, -3), 5], [35, "line", Vector3i(-4, 0, -7), Vector3i(3, 0, -7), 5],
		[34, "line", Vector3i(-4, 0, -11), Vector3i(3, 0, -11), 5]]},
	"build-mode-bands-ghost": {"time": 0.4, "season": 1, "build_mode": "draw", "ghost": true,
		"hide": ["chunks: grass"], "flights": [[33, "line", Vector3i(-4, 0, -3), Vector3i(3, 0, -3), 5], [35, "line", Vector3i(-4, 0, -7), Vector3i(3, 0, -7), 5],
		[34, "line", Vector3i(-4, 0, -11), Vector3i(3, 0, -11), 5]]},
	"build-mode-planes": {"time": 0.4, "season": 1, "build_mode": "draw", "hide": ["chunks: grass"], "turn": 1,
		"flights": [[3, "plane", Vector3i(-6, 0, -2), Vector3i(-4, 0, -7), 5], [33, "plane", Vector3i(-1, 0, -2), Vector3i(1, 0, -7), 5],
		[35, "plane", Vector3i(4, 0, -2), Vector3i(6, 0, -7), 5]]},
	"build-mode-touch": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "touch": true},
	"build-mode-plane": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "kind": "plane", "height": 2},
	# Furniture on a floor of planks: a table with stools, a bed, a cupboard, a barrel, a rug.
	"build-furniture": {"time": 0.4, "season": 1, "furniture": true},
	# The same, a stool tapped: sat on (the gesture "sit"); the bed tapped: lain in asleep.
	# Sitting (2026-11-30): chairs, stools and benches in every turn, a figure on each and one on
	# the ground, the grass hidden; the player sits on the ground too (the gesture).
	"seats": {"time": 0.4, "season": 1, "seats": true, "gesture": "sit", "hide": ["chunks: grass"]},
	"sit-stool": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:stool"},
	"sleep-bed": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:wooden_bed"},
	"sleep-bed-1": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:wooden_bed", "prop_turn": 1},
	"sleep-bed-2": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:wooden_bed", "prop_turn": 2},
	"sleep-bed-3": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:wooden_bed", "prop_turn": 3},
	"sit-stool-0": {"time": 0.4, "season": 1, "furniture": true, "tap_prop": "tools:stool", "prop_turn": 0},
	# Doors and windows of every size in a brick wall, a fireplace burning, a wide cupboard
	# (places.openings): by day, at dusk, and the bag by the cupboards and the barrel.
	"build-openings": {"time": 0.4, "season": 1, "openings": "wall"},
	# Stage 1 building (places.fences): a pen of fence with a wicket and a gate, the big
	# gates in a barn wall, a ladder up a wall onto a deck with hatches.
	"build-fences": {"time": 0.4, "season": 1, "fences": true},
	# Signs (decision 183, places.signs): a sign, a signpost and a board on a wall, their text
	# over them; and the window a tap on the sign opens.
	"signs": {"time": 0.4, "season": 1, "signs": "posts"},
	"signs-board": {"time": 0.4, "season": 1, "signs": "board"},
	# Gestures (decision 183): the player waving, its icon over the head; the wheel.
	"gesture-wave": {"time": 0.4, "season": 1, "signs": "none", "gesture": "wave"},
	"gesture-clap": {"time": 0.4, "season": 1, "signs": "none", "gesture": "clap"},
	"gesture-wheel": {"time": 0.4, "season": 1, "signs": "none", "gesture_wheel": true, "settings": {"solo_social": true}},
	"gesture-dances": {"time": 0.4, "season": 1, "signs": "none", "gesture_wheel": true, "gesture_dances": true, "settings": {"solo_social": true}},
	"signs-window": {"time": 0.4, "season": 1, "signs": "posts", "sign_window": true},
	# Paintings (backlog 2в item 10): the four canvases painted on a room's wall, and a canvas's window.
	"paintings": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "hud": false, "gallery": true, "settings": {"pixel_scale": 4}},
	"paintings-window": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "gallery": true, "paint_dyes": [["plants:dye_red", 3], ["plants:dye_pink", 2], ["plants:dye_ochre", 1]], "paint_window": "tools:canvas_wide"},
	# The window with a red oval drawn on the picture (a brush 2 wide): «Сохранить» amber.
	"paintings-window-oval": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "gallery": true, "paint_dyes": [["plants:dye_red", 3], ["plants:dye_pink", 2], ["plants:dye_ochre", 1]], "paint_window": "tools:canvas_large", "paint_acts": {"dye": "plants:dye_red", "tool": 6, "brush": 2, "strokes": [[[3, 3], [12, 10]]]}},
	# A pink rectangle saved in a gold frame: «Сохранить» green once the canvas holds it.
	"paintings-window-saved": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "gallery": true, "paint_dyes": [["plants:dye_red", 3], ["plants:dye_pink", 2], ["plants:dye_ochre", 1]], "paint_window": "tools:canvas_small", "paint_acts": {"frame": 5, "dye": "plants:dye_pink", "tool": 5, "solid": true, "strokes": [[[2, 2], [6, 5]]], "save": true}},
	# The picture in its room, in the evening.
	"paintings-window-room": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "gallery": true, "paint_dyes": [["plants:dye_red", 3]], "paint_window": "tools:canvas_large", "paint_acts": {"room": true, "evening": true, "walls": 1}},
	"rugs": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "hud": false, "rug_room": true, "settings": {"pixel_scale": 4}},
	"rugs-west": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "hud": false, "rug_room": true, "turn": 2, "settings": {"pixel_scale": 4}},
	"rugs-window": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "rug_room": true, "paint_dyes": [["plants:dye_red", 3], ["plants:dye_ochre", 2], ["plants:dye_black", 1]], "paint_window": "tools:rug_wide"},
	"paintings-west": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "hud": false, "gallery": true, "turn": 2, "settings": {"pixel_scale": 4}},
	# Insects (backlog 2г item 12): a case and frames of pinned insects on a room's wall; the net in the hand
	# among butterflies on a summer meadow; the bag with the insects caught.
	"insects-room": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "insect_room": true, "hold": ["", "animals:cord_net"], "settings": {"pixel_scale": 4}},
	# Aquariums (tools/aquarium): the three of them with fish by a room's north wall, and seen with the camera turned.
	"aquariums": {"time": 0.42, "season": 1, "weather": "clear", "settle": true, "tank_room": true, "face": "n", "settings": {"pixel_scale": 4}},
	"aquariums-turn": {"time": 0.42, "season": 1, "weather": "clear", "settle": true, "tank_room": true, "face": "n", "turn": 1, "settings": {"pixel_scale": 4}},
	"aquariums-night": {"time": 0.95, "season": 1, "weather": "clear", "settle": true, "tank_room": true, "face": "n", "hold": ["tools:torch", ""], "settings": {"pixel_scale": 4}},
	# Gold panning (tools/gold_pan): the player by a river washes its sand in the pan; grass hidden.
	"gold-pan": {"time": 0.42, "season": 1, "weather": "clear", "place": "river", "hide": ["chunks: grass", "chunks: trees"], "warm": true, "xray": false,
		"pan_wash": true, "frames_every": 12, "frames_ms": 0, "settings": {"pixel_scale": 4}},
	"insects-net": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hold": ["", "animals:cord_net"],
		"beasts": [["animals:butterfly", 2, -1, "wander"], ["animals:butterfly", 3, 1, "wander", "free"], ["animals:butterfly", -2, -2, "wander", "free"], ["animals:butterfly", -3, 1, "wander"]], "settings": {"pixel_scale": 4}},
	"insects-bag": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["animals:cord_net", 1], ["animals:butterfly_white", 3], ["animals:butterfly_yellow", 2], ["animals:butterfly_orange", 1], ["animals:butterfly_blue", 2],
			["animals:butterfly_purple", 1], ["animals:ladybird", 4], ["animals:stag_beetle", 1], ["animals:rose_chafer", 2], ["animals:grasshopper", 3], ["animals:dragonfly", 1],
			["animals:insect_case", 1], ["animals:insect_frame", 2]], "slot": 1},
	# Trophy fish (backlog 2г item 16): boards over and beside a fireplace, the pike's weight and angler over it; the
	# bag with a trophy pike chosen (its weight and angler in the line under the bag).
	"trophy-room-beasts": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "trophy_room": true, "of_beasts": true, "settings": {"pixel_scale": 4}},
	"trophy-room": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "trophy_room": true, "settings": {"pixel_scale": 4}},
	# Mirrors (the "Mirrors" bundle): a bronze, a glass and a silver one on a room's north wall, a glass one on its
	# west wall, the player in front of the middle one facing it (seen in it), from near and from farther off.
	"mirror-room": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "mirror_room": 1.5, "face": "n", "settings": {"pixel_scale": 4}},
	"mirror-room-turn": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "mirror_room": 2.0, "face": "n", "turn": 1, "settings": {"pixel_scale": 4}},
	"mirror-room-far": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "mirror_room": 3.5, "face": "n", "settings": {"pixel_scale": 4}},
	# The mirror's window: long blond hair (a yellow dye in the bag for it), freckles, earrings; on a phone held upright.
	"mirror-window": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "mirror_room": 1.5, "face": "n",
		"mirror_window": {"dyes": [["plants:dye_yellow", 2]], "looks": {"hair": "long", "hair_colour": 6, "face": "freckles", "on_face": "earrings"}}},
	"mirror-window-nodye": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "mirror_room": 1.5, "face": "n",
		"mirror_window": {"looks": {"hair": "ponytail", "hair_colour": 9, "face": "", "on_face": "glasses"}}},
	# Carved poles (the bundle tools/carved_pole): one to three beasts, painted and bare; the window that picks them.
	"carved-poles": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "wind": 0.0, "clear_trees": [-26, -22, 26, 20], "clear_leaves": true,
		"find": "lawn", "hud": false, "xray": false, "settle": true, "settings": {"pixel_scale": 4}, "put": [
			["tools:carved_pole", [-9.0, -2.0]], ["tools:carved_pole", [-4.0, -3.0], {"text": "deer,eagle,owl"}],
			["tools:carved_pole", [1.0, -3.0], {"text": "boar,fox,hare|plain"}], ["tools:carved_pole", [6.0, -2.0], {"text": "wolf,owl"}],
			["tools:carved_pole", [10.0, -2.0], {"text": "bear|plain"}]]},
	"pole-window": {"time": 0.42, "season": 1, "weather": "clear", "clear_trees": [-12, -12, 12, 12], "clear_leaves": true, "find": "lawn",
		"touch": true, "settle": true, "put": [["tools:carved_pole", [2.0, -2.0], {"text": "bear,eagle"}]], "pole_window": true},
	# Stone statues (the bundle tools/stone_statue): the block, beasts of every size in the three stones, from the side, the face
	# and the back; the window that picks one, some beasts met.
	"stone-statues": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "wind": 0.0, "clear_trees": [-26, -22, 26, 20], "clear_leaves": true,
		"find": "lawn", "hud": false, "xray": false, "settle": true, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"], "put": [
			["tools:stone_statue", [-14.0, -3.0]], ["tools:stone_statue_large", [-10.0, -3.0], {"text": "animals:bear|grey"}],
			["tools:stone_statue_medium", [-4.0, -3.0], {"text": "animals:deer|moss"}], ["tools:stone_statue_medium", [1.0, -3.0], {"text": "animals:wolf|basalt"}],
			["tools:stone_statue", [6.0, -3.0], {"text": "animals:owl|grey"}], ["tools:stone_statue_large", [10.0, -3.0], {"text": "animals:moose|moss"}],
			["tools:stone_statue_large", [-14.0, 4.0], {"text": "animals:bear|moss", "turn": 1}], ["tools:stone_statue_large", [-8.0, 4.0], {"text": "animals:moose|grey", "turn": 1}],
			["tools:stone_statue_medium", [-3.0, 4.0], {"text": "animals:wolf|grey", "turn": 3}], ["tools:stone_statue_large", [3.0, 4.0], {"text": "animals:yak|basalt", "turn": 1}],
			["tools:stone_statue", [9.0, 4.0], {"text": "animals:rabbit|moss", "turn": 1}], ["tools:stone_statue_medium", [13.0, 4.0], {"text": "animals:eagle|basalt", "turn": 1}]]},
	"statue-window": {"time": 0.42, "season": 1, "weather": "clear", "clear_trees": [-12, -12, 12, 12], "clear_leaves": true, "find": "lawn",
		"touch": true, "settle": true, "put": [["tools:stone_statue_medium", [2.0, -2.0], {"text": "animals:deer|moss"}]], "pole_window": true,
		"met": ["bear", "wolf", "deer", "fox", "rabbit", "owl", "boar", "duck", "hedgehog", "crow", "squirrel", "sheep", "horse"]},
	"trophy-bag": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["tools:fishing_rod", 1], ["animals:pike", 1, "9840|randomboy"], ["animals:pike", 3], ["animals:catfish", 1, "47250|randomboy"], ["animals:roach", 4], ["animals:perch", 2],
			["animals:trophy_board", 1]], "slot": 1},
	# A cross where a death's sack was (Placed.put_grave), who died there over it.
	"grave": {"time": 0.4, "season": 1, "signs": "grave"},
	"build-openings-dusk": {"time": 0.8, "season": 1, "moon": 0.0, "openings": "wall"},
	# A box «для путников» (backlog 2о item 1), anyone may open it: beside a chest and a big chest for the difference;
	# the box in the bag.
	"travel-box": {"time": 0.4, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["tools:chest", [-3.0, -2.0]], ["tools:travel_box", [0.0, -2.0]], ["tools:big_chest", [3.0, -2.0]]]},
	"travel-box-bag": {"time": 0.4, "season": 1, "bag": true, "give": "tools:travel_box"},
	# Maker's marks (backlog 2о item 5): things made by hand name their maker in the bag (a chip beside quality), a
	# chest set down names its maker on its strip.
	"marks-bag": {"time": 0.4, "season": 1, "bag": true, "slot": 0,
		"fill": [["tools:stone_axe", 1, "\u001cАня"], ["tools:linen_shirt", 1, "plants:dye_red\u001cЛёва"], ["tools:wooden_chair", 1, "\u001crandomboy"],
			["tools:stool", 2, "\u001cАня"], ["tools:stool", 1, "\u001cЛёва"], ["tools:pipe", 1, "\u001cМира"], ["resources:log", 6]]},
	"marks-bag-dyed": {"time": 0.4, "season": 1, "bag": true, "slot": 1,
		"fill": [["tools:stone_axe", 1, "\u001cАня"], ["tools:linen_shirt", 1, "plants:dye_red\u001cЛёва"], ["tools:wooden_chair", 1, "\u001crandomboy"],
			["tools:stool", 2, "\u001cАня"], ["tools:stool", 1, "\u001cЛёва"], ["tools:pipe", 1, "\u001cМира"], ["resources:log", 6]]},
	"marks-chest": {"time": 0.4, "season": 1, "chests": true, "box_text": "\u001cАня"},
	# A cellar (backlog 2g item 8): the bag by a chest and a cellar bin at the bottom of a pit six cells deep
	# under planks, their strips saying how much longer food keeps; the two on open ground for their look.
	"cellar-bag": {"time": 0.4, "season": 1, "cellar": 6, "bag": true, "storage_at": 0},
	"cellar-bag-shallow": {"time": 0.4, "season": 1, "cellar": 2, "bag": true, "storage_at": 0},
	"cellar-bin": {"time": 0.4, "season": 1, "cellar": 0, "cellar_open": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"build-openings-bag": {"time": 0.4, "season": 1, "openings": "storage", "bag": true},
	"build-openings-bag-barrel": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 2},
	"build-openings-bag-cupboard": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 3},
	# The brine tub, the iron safe and the live trap: each strip with its own picture.
	"build-openings-bag-tub": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 4},
	"build-openings-bag-safe": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 5},
	"build-openings-bag-trap": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 6},
	# A tap on the barrel with the bag open: the list glides down to its strip.
	"build-openings-bag-tap": {"time": 0.4, "season": 1, "openings": "storage", "bag": true, "storage_at": 2, "storage_tap": true},
	# A shut brick room, a door and two windows in its east wall (places.lit_room): the
	# morning sun and lanterns outside at night shine in through the windows always and
	# through the door only open.
	# Lights hung on walls and from a ceiling (backlog 2з item 4, places.hung_room): by night and by day.
	"hung-lights": {"time": 0.95, "season": 1, "moon": 0.0, "hung_room": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 3}},
	"hung-lights-day": {"time": 0.4, "season": 1, "hung_room": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 3}},
	# A lantern held under the ceiling in the build mode, «Под потолок» on (BuildBar).
	"hung-lights-build": {"time": 0.4, "season": 1, "hung_room": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 3},
		"build_mode": "draw", "stroke": false, "kit": [["tools:lantern", 3]], "block": "tools:lantern", "hang_up": true,
		"hold_new": ["tools:lantern", Vector3i(0, 3, -7), true, 5]},
	"hung-lights-build-phone": {"time": 0.4, "season": 1, "hung_room": true, "hide": ["chunks: grass"], "touch": true,
		"build_mode": "draw", "stroke": false, "kit": [["tools:lantern", 3]], "block": "tools:lantern", "hang_up": true,
		"hold_new": ["tools:lantern", Vector3i(0, 3, -7), true, 5]},
	"hung-lights-close": {"time": 0.4, "season": 1, "hung_room": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	# Living hedges: their forms and heights, the bushes they are of with one growing up and overgrown, a yard fenced by them (places.hedges).
	"hedges-forms": {"time": 0.42, "season": 1, "season_part": 0.7, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[1, 3], [8, 3]]], ["plants:shrub_hedge", "round|1|99", 0, [[11, 3], [18, 3]]], ["plants:shrub_hedge", "wave|1|99", 0, [[21, 3], [28, 3]]], ["plants:shrub_hedge", "teeth|1|99", 0, [[1, 9], [8, 9]]], ["plants:shrub_hedge", "balls|1|99", 0, [[11, 9], [18, 9]]], ["plants:shrub_hedge", "cones|1|99", 0, [[21, 9], [28, 9]]], ["plants:shrub_hedge", "flat|0|99", 0, [[1, 14], [8, 14]]], ["plants:shrub_hedge", "flat|1|96", 0, [[11, 15], [18, 15]]], ["plants:shrub_hedge", "flat|2|99", 0, [[21, 15], [28, 15]]]], "hedge_things": [], "hedge_stand": [14, 12], "settings": {"pixel_scale": 4}},
	"hedges-kinds-spring": {"time": 0.42, "season": 0, "season_part": 0.8, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[1, 4], [8, 4]]], ["plants:juniper_hedge", "flat|1|99", 0, [[11, 4], [18, 4]]], ["plants:rosehip_hedge", "flat|1|99", 0, [[21, 4], [28, 4]]], ["plants:shrub_hedge", "flat|1|-1", 100, [[1, 10], [8, 10]]], ["plants:shrub_hedge", "flat|1|-1", 99, [[11, 10], [18, 10]]], ["plants:shrub_hedge", "flat|1|-1", 98, [[21, 10], [28, 10]]], ["plants:shrub_hedge", "flat|1|96", 0, [[1, 16], [8, 16]]], ["plants:shrub_hedge", "flat|1|80", 0, [[11, 16], [18, 16]]], ["plants:rosehip_hedge", "flat|2|80", 0, [[21, 16], [28, 16]]]], "hedge_things": [], "hedge_stand": [14, 12], "settings": {"pixel_scale": 4}},
	"hedges-yard-spring": {"time": 0.42, "season": 0, "season_part": 0.8, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[3, 2], [25, 2], [25, 15], [17, 15]]], ["plants:shrub_hedge", "balls|1|99", 0, [[12, 15], [3, 15], [3, 3]]], ["plants:juniper_hedge", "flat|0|99", 0, [[6, 5], [11, 5], [11, 10], [6, 10], [6, 6]]], ["plants:rosehip_hedge", "round|1|99", 0, [[16, 5], [22, 5]]], ["plants:rosehip_hedge", "cones|1|90", 0, [[16, 10], [22, 10]]]], "hedge_things": [["tools:gate", 13, 15, 0]], "hedge_stand": [14, 13], "settings": {"pixel_scale": 4}},
	"hedges-kinds-summer": {"time": 0.42, "season": 1, "season_part": 0.3, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[1, 4], [8, 4]]], ["plants:juniper_hedge", "flat|1|99", 0, [[11, 4], [18, 4]]], ["plants:rosehip_hedge", "flat|1|99", 0, [[21, 4], [28, 4]]], ["plants:shrub_hedge", "flat|1|-1", 100, [[1, 10], [8, 10]]], ["plants:shrub_hedge", "flat|1|-1", 99, [[11, 10], [18, 10]]], ["plants:shrub_hedge", "flat|1|-1", 98, [[21, 10], [28, 10]]], ["plants:shrub_hedge", "flat|1|96", 0, [[1, 16], [8, 16]]], ["plants:shrub_hedge", "flat|1|80", 0, [[11, 16], [18, 16]]], ["plants:rosehip_hedge", "flat|2|80", 0, [[21, 16], [28, 16]]]], "hedge_things": [], "hedge_stand": [14, 12], "settings": {"pixel_scale": 4}},
	"hedges-yard-summer": {"time": 0.42, "season": 1, "season_part": 0.3, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[3, 2], [25, 2], [25, 15], [17, 15]]], ["plants:shrub_hedge", "balls|1|99", 0, [[12, 15], [3, 15], [3, 3]]], ["plants:juniper_hedge", "flat|0|99", 0, [[6, 5], [11, 5], [11, 10], [6, 10], [6, 6]]], ["plants:rosehip_hedge", "round|1|99", 0, [[16, 5], [22, 5]]], ["plants:rosehip_hedge", "cones|1|90", 0, [[16, 10], [22, 10]]]], "hedge_things": [["tools:gate", 13, 15, 0]], "hedge_stand": [14, 13], "settings": {"pixel_scale": 4}},
	"hedges-kinds-autumn": {"time": 0.42, "season": 2, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[1, 4], [8, 4]]], ["plants:juniper_hedge", "flat|1|99", 0, [[11, 4], [18, 4]]], ["plants:rosehip_hedge", "flat|1|99", 0, [[21, 4], [28, 4]]], ["plants:shrub_hedge", "flat|1|-1", 100, [[1, 10], [8, 10]]], ["plants:shrub_hedge", "flat|1|-1", 99, [[11, 10], [18, 10]]], ["plants:shrub_hedge", "flat|1|-1", 98, [[21, 10], [28, 10]]], ["plants:shrub_hedge", "flat|1|96", 0, [[1, 16], [8, 16]]], ["plants:shrub_hedge", "flat|1|80", 0, [[11, 16], [18, 16]]], ["plants:rosehip_hedge", "flat|2|80", 0, [[21, 16], [28, 16]]]], "hedge_things": [], "hedge_stand": [14, 12], "settings": {"pixel_scale": 4}},
	"hedges-yard-autumn": {"time": 0.42, "season": 2, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[3, 2], [25, 2], [25, 15], [17, 15]]], ["plants:shrub_hedge", "balls|1|99", 0, [[12, 15], [3, 15], [3, 3]]], ["plants:juniper_hedge", "flat|0|99", 0, [[6, 5], [11, 5], [11, 10], [6, 10], [6, 6]]], ["plants:rosehip_hedge", "round|1|99", 0, [[16, 5], [22, 5]]], ["plants:rosehip_hedge", "cones|1|90", 0, [[16, 10], [22, 10]]]], "hedge_things": [["tools:gate", 13, 15, 0]], "hedge_stand": [14, 13], "settings": {"pixel_scale": 4}},
	"hedges-kinds-winter": {"time": 0.42, "season": 3, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[1, 4], [8, 4]]], ["plants:juniper_hedge", "flat|1|99", 0, [[11, 4], [18, 4]]], ["plants:rosehip_hedge", "flat|1|99", 0, [[21, 4], [28, 4]]], ["plants:shrub_hedge", "flat|1|-1", 100, [[1, 10], [8, 10]]], ["plants:shrub_hedge", "flat|1|-1", 99, [[11, 10], [18, 10]]], ["plants:shrub_hedge", "flat|1|-1", 98, [[21, 10], [28, 10]]], ["plants:shrub_hedge", "flat|1|96", 0, [[1, 16], [8, 16]]], ["plants:shrub_hedge", "flat|1|80", 0, [[11, 16], [18, 16]]], ["plants:rosehip_hedge", "flat|2|80", 0, [[21, 16], [28, 16]]]], "hedge_things": [], "hedge_stand": [14, 12], "settings": {"pixel_scale": 4}},
	"hedges-yard-winter": {"time": 0.42, "season": 3, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "flat|1|99", 0, [[3, 2], [25, 2], [25, 15], [17, 15]]], ["plants:shrub_hedge", "balls|1|99", 0, [[12, 15], [3, 15], [3, 3]]], ["plants:juniper_hedge", "flat|0|99", 0, [[6, 5], [11, 5], [11, 10], [6, 10], [6, 6]]], ["plants:rosehip_hedge", "round|1|99", 0, [[16, 5], [22, 5]]], ["plants:rosehip_hedge", "cones|1|90", 0, [[16, 10], [22, 10]]]], "hedge_things": [["tools:gate", 13, 15, 0]], "hedge_stand": [14, 13], "settings": {"pixel_scale": 4}},
	"hedges-window": {"time": 0.42, "season": 1, "season_part": 0.3, "day": 100, "weather": "clear", "xray": false, "settle": true, "touch": true, "hide": ["chunks: grass"],
		"hedges": [["plants:shrub_hedge", "balls|1|96", 0, [[11, 9], [18, 9]]]], "pole_window": true, "settings": {"pixel_scale": 4}},
	# Grape vines on a row of trellises, on lattices and arbours, through the year (places.vineyard).
	"vineyard": {"time": 0.42, "season": 2, "season_part": 0.2, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|0|-1", "plants:white_grape|0|-1", "plants:pink_grape|0|-1", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	"vineyard-spring": {"time": 0.42, "season": 0, "season_part": 0.7, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|0|-1", "plants:white_grape|0|-1", "plants:pink_grape|0|-1", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	"vineyard-summer": {"time": 0.42, "season": 1, "season_part": 0.2, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|0|-1", "plants:white_grape|0|-1", "plants:pink_grape|0|-1", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	"vineyard-gold": {"time": 0.42, "season": 2, "season_part": 0.8, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|0|-1", "plants:white_grape|0|-1", "plants:pink_grape|0|-1", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	"vineyard-winter": {"time": 0.42, "season": 3, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|0|-1", "plants:white_grape|0|-1", "plants:pink_grape|0|-1", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	"vineyard-young": {"time": 0.42, "season": 1, "season_part": 0.5, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"vineyard": ["plants:grape|99|-1", "plants:grape|95|-1", "plants:grape|0|99", "plants:grape|0|-1", ""], "settings": {"pixel_scale": 4}},
	# Little fruit trees in tubs through the year (places.tub_trees): the five kinds, below them an empty tub, a seedling, young and picked
	# ones; in a room in winter with those left outside.
	"tub-trees": {"time": 0.42, "season": 2, "season_part": 0.2, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"tub_trees": [[[["plants:fruit_tub", "plants:apple|0|-1|0"], ["plants:fruit_tub_clay", "plants:pear|0|-1|0"], ["plants:fruit_tub_box", "plants:plum|0|-1|0"], ["plants:fruit_tub", "plants:cherry|0|-1|0"], ["plants:fruit_tub_clay", "plants:lemon|0|-1|0"]], [["plants:fruit_tub", ""], ["plants:fruit_tub_clay", "plants:apple|100|-1|0"], ["plants:fruit_tub_box", "plants:cherry|96|-1|0"], ["plants:fruit_tub", "plants:pear|0|98|0"], ["plants:fruit_tub_clay", "plants:lemon|96|-1|0"]]], []], "settings": {"pixel_scale": 4}},
	"tub-trees-spring": {"time": 0.42, "season": 0, "season_part": 0.5, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"tub_trees": [[[["plants:fruit_tub", "plants:apple|0|-1|0"], ["plants:fruit_tub_clay", "plants:pear|0|-1|0"], ["plants:fruit_tub_box", "plants:plum|0|-1|0"], ["plants:fruit_tub", "plants:cherry|0|-1|0"], ["plants:fruit_tub_clay", "plants:lemon|0|-1|0"]], [["plants:fruit_tub", ""], ["plants:fruit_tub_clay", "plants:apple|100|-1|0"], ["plants:fruit_tub_box", "plants:cherry|96|-1|0"], ["plants:fruit_tub", "plants:pear|0|98|0"], ["plants:fruit_tub_clay", "plants:lemon|96|-1|0"]]], []], "settings": {"pixel_scale": 4}},
	"tub-trees-gold": {"time": 0.42, "season": 2, "season_part": 0.8, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"tub_trees": [[[["plants:fruit_tub", "plants:apple|0|-1|0"], ["plants:fruit_tub_clay", "plants:pear|0|-1|0"], ["plants:fruit_tub_box", "plants:plum|0|-1|0"], ["plants:fruit_tub", "plants:cherry|0|-1|0"], ["plants:fruit_tub_clay", "plants:lemon|0|-1|0"]], [["plants:fruit_tub", ""], ["plants:fruit_tub_clay", "plants:apple|100|-1|0"], ["plants:fruit_tub_box", "plants:cherry|96|-1|0"], ["plants:fruit_tub", "plants:pear|0|98|0"], ["plants:fruit_tub_clay", "plants:lemon|96|-1|0"]]], []], "settings": {"pixel_scale": 4}},
	"tub-trees-winter": {"time": 0.42, "season": 3, "season_part": 0.6, "day": 100, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"tub_trees": [[[["plants:fruit_tub", "plants:apple|0|-1|0"], ["plants:fruit_tub_clay", "plants:pear|0|-1|0"], ["plants:fruit_tub_box", "plants:plum|0|-1|0"], ["plants:fruit_tub", "plants:cherry|0|-1|0"], ["plants:fruit_tub_clay", "plants:lemon|0|-1|0"]], [["plants:fruit_tub", ""], ["plants:fruit_tub_clay", "plants:apple|100|-1|0"], ["plants:fruit_tub_box", "plants:cherry|96|-1|0"], ["plants:fruit_tub", "plants:pear|0|98|0"], ["plants:fruit_tub_clay", "plants:lemon|96|-1|0"]]], []], "settings": {"pixel_scale": 4}},
	"tub-trees-home": {"time": 0.42, "season": 3, "season_part": 0.5, "day": 100, "snow": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "weather": "clear", "xray": false,
		"settle": true, "face": "n", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"tub_trees": [[[["plants:fruit_tub", "plants:apple|0|-1|0"], ["plants:fruit_tub_clay", "plants:pear|0|-1|0"], ["plants:fruit_tub_box", "plants:plum|0|-1|0"], ["plants:fruit_tub", "plants:cherry|0|-1|0"], ["plants:fruit_tub_clay", "plants:lemon|0|-1|0"]]], [["plants:fruit_tub", "plants:lemon|0|-1|1"], ["plants:fruit_tub_clay", "plants:apple|0|-1|1"]]]},
	# Hanging baskets of flowers under a porch and on a wall (places.flower_porch), in summer and outside in winter.
	"hanging-baskets": {"time": 0.42, "season": 1, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"flower_porch": [["plants:hanging_basket", "plants:hanging_basket_blue", "plants:hanging_basket_red"], ["plants:hanging_basket", "plants:hanging_basket_blue", "plants:hanging_basket_red"]], "settings": {"pixel_scale": 3}},
	"hanging-baskets-winter": {"time": 0.42, "season": 3, "weather": "clear", "xray": false, "settle": true, "hide": ["chunks: grass"],
		"flower_porch": [["plants:hanging_basket", "plants:hanging_basket_blue", "plants:hanging_basket_red"], ["plants:hanging_basket", "plants:hanging_basket_blue", "plants:hanging_basket_red"]], "settings": {"pixel_scale": 3},
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0]},
	"light-room": {"time": 0.3, "clock": 0.3, "season": 1, "lit_room": "shut"},
	"light-room-door": {"time": 0.3, "clock": 0.3, "season": 1, "lit_room": "shut", "door_first": true},
	"light-room-door-open": {"time": 0.3, "clock": 0.3, "season": 1, "lit_room": "open", "door_first": true},
	"light-room-night": {"time": 0.95, "season": 1, "moon": 0.0, "lit_room": "shut", "lamps": true},
	"light-room-night-open": {"time": 0.95, "season": 1, "moon": 0.0, "lit_room": "open", "lamps": true},
	"light-room-night-real": {"time": 0.95, "season": 1, "moon": 0.0, "lit_room": "shut", "lamps": true, "fire_shadows": 2},
	# The campfire by the spawn walled in (places.fire_room) at night, the player outside its west wall; then
	# the fire out and the player with a torch inside by that wall, and outside: no light of the fire or the
	# torch passes the walls, whatever the shadows setting (real by default, drawn, none).
	"walls-fire": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "facing": "e", "hide": ["chunks: grass"]},
	"walls-fire-drawn": {"fire_shadows": 1, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "facing": "e", "hide": ["chunks: grass"]},
	"walls-fire-off": {"shadows": false, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "facing": "e", "hide": ["chunks: grass"]},
	"walls-torch-in": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-1.6, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "w", "stay": true}, "hide": ["chunks: grass"]},
	"walls-torch-in-drawn": {"fire_shadows": 1, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-1.6, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "w", "stay": true}, "hide": ["chunks: grass"]},
	"walls-torch-in-off": {"shadows": false, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-1.6, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "w", "stay": true}, "hide": ["chunks: grass"]},
	"walls-torch-out": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "e", "stay": true}, "hide": ["chunks: grass"]},
	"walls-torch-out-drawn": {"fire_shadows": 1, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "e", "stay": true}, "hide": ["chunks: grass"]},
	"walls-torch-out-off": {"shadows": false, "time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true, "fire_out": true,
		"hands": {"tool": "tools:torch", "facing": "e", "stay": true}, "hide": ["chunks: grass"]},
	# The fire burning in the room too: in "real" it throws the real shadow, the torch none.
	"walls-both-in": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-1.6, 0.0, 0.4), "fire_room": true,
		"hands": {"tool": "tools:torch", "facing": "w", "stay": true}, "hide": ["chunks: grass"]},
	"walls-both-out": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(-3.4, 0.0, 0.4), "fire_room": true,
		"hands": {"tool": "tools:torch", "facing": "e", "stay": true}, "hide": ["chunks: grass"]},
	# "Real" shadows at night on a meadow: the fire west of the player, the nearest, throws its real shadow; a second
	# fire east and a lantern set down north-east draw the boar's, the deer's, the stones' and the player's on the
	# ground as "drawn" does, and darken the sprites standing in them (FireShadows beside a real light).
	"others-two-fires": {"fire_shadows": 2, "time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "put_fire": [-2.0, 0.0],
		"put": [["core:campfire", [8.0, 0.0]], ["tools:lantern", [4.0, -5.0]]], "beasts": [["animals:boar", 10, 2, "warn"], ["animals:deer", 6, -2, "warn"]],
		"hide": ["chunks: grass"]},
	# The same on "realistic": the nearest light throws its real shadow, the grass's too (hidden here), the others the player's.
	"others-two-fires-all": {"fire_shadows": 2, "shadows_all": true, "time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "put_fire": [-2.0, 0.0],
		"put": [["core:campfire", [8.0, 0.0]], ["tools:lantern", [4.0, -5.0]]], "beasts": [["animals:boar", 10, 2, "warn"], ["animals:deer", 6, -2, "warn"]],
		"hide": ["chunks: grass"]},
	# The player pressed against the walls of the hut, east, west, north and south, and
	# with the camera turned a quarter: the sprite stays out of the wall.
	"walk-into-east": {"time": 0.42, "season": 1, "hut": true, "walk_into": [1, 0], "facing": "e"},
	"walk-into-west": {"time": 0.42, "season": 1, "hut": true, "walk_into": [-1, 0], "facing": "w"},
	"walk-into-north": {"time": 0.42, "season": 1, "hut": true, "walk_into": [0, -1], "facing": "n"},
	"walk-into-south": {"time": 0.42, "season": 1, "hut": true, "walk_into": [1, 1], "facing": "se"},
	"walk-into-turned": {"time": 0.42, "season": 1, "hut": true, "walk_into": [0, -1], "facing": "n", "turn": 2},
	"walk-into-turned-corner": {"time": 0.42, "season": 1, "hut": true, "walk_into": [-1, -1], "facing": "nw", "turn": 2},
	"shore": {"time": 0.4, "season": 1, "shore": true},
	"slopes": {"time": 0.42, "season": 1, "slopes": true},
	# The paved road and the boardwalk on the hills (decision 210, places.roads), a trodden
	# path beside them; grass hidden.
	"roads": {"time": 0.42, "season": 1, "roads": true, "warm": true, "hide": ["chunks: grass"]},
	"roads-close": {"time": 0.42, "season": 1, "roads": true, "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"roads-snow": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "roads": true, "warm": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"roads-grass": {"time": 0.42, "season": 1, "roads": true, "warm": true},
	# Roads as blocks of the build mode (the user's picks of 2026-12-16): paving chosen, the
	# ghost of a paved line over the hills and of a boardwalk patch, a stroke of paving held.
	"roads-build": {"time": 0.42, "season": 1, "roads": true, "warm": true, "hide": ["chunks: grass"],
		"build_mode": "draw", "block": "materials:paving", "kind": "line",
		"stroke_at": [Vector3i(9, 0, -10), Vector3i(9, 0, 10)],
		"road_ghosts": [["materials:paving", "line", Vector3i(4, 0, -12), Vector3i(4, 0, 12)],
			["materials:boardwalk", "plane", Vector3i(-13, 0, -9), Vector3i(-9, 0, -4)]]},
	"roads-build-close": {"time": 0.42, "season": 1, "roads": true, "warm": true, "hide": ["chunks: grass"],
		"build_mode": "draw", "block": "materials:paving", "kind": "line", "stroke": false, "hud": false,
		"settings": {"pixel_scale": 4},
		"road_ghosts": [["materials:paving", "line", Vector3i(4, 0, -12), Vector3i(4, 0, 12)],
			["materials:boardwalk", "plane", Vector3i(-3, 0, -9), Vector3i(1, 0, -4)]]},
	"corners": {"time": 0.42, "season": 1, "corners": true},
	# The shore and the rounded corners by the full moon, the moon moving (see "sweep").
	"shore-moon": {"time": 0.9, "season": 1, "moon": 1.0, "shore": true, "sweep": 20, "fire_shadows": 0},
	"corners-moon": {"time": 0.9, "season": 1, "moon": 1.0, "corners": true, "sweep": 20, "fire_shadows": 0},
	"corners-winter": {"time": 0.45, "season": 3, "corners": true},
	"lab": {"time": 0.42, "season": 1, "lab": true},
	"trees": {"time": 0.42, "season": 1, "trees": true},
	"forest": {"time": 0.42, "season": 1, "forest": true},
	"forest-autumn": {"time": 0.42, "season": 2, "forest": true},
	"forest-winter": {"time": 0.45, "season": 3, "forest": true},
	"river": {"time": 0.42, "season": 1, "place": "river"},
	# Autumn leaves floating on the water (WaterLeaves): carried down a river, circling on a lake by
	# a wood; they gather for a few seconds before the picture.
	"water-leaves-river": {"time": 0.42, "season": 2, "weather": "clear", "leaf_fall": 1.0, "place": "river", "hide": ["chunks: grass", "chunks: trees"], "frames_every": 1, "frames_ms": 8000},
	"water-leaves-lake": {"time": 0.42, "season": 2, "weather": "clear", "leaf_fall": 1.0, "forest": true, "place": "lake", "hide": ["chunks: grass"], "frames_every": 1, "frames_ms": 8000},
	# The colour of water by body and biome (RoofMap.water_tint): a river's mouth into the
	# sea, a river, a lake, the tropical sea; the grass hidden to see the water's edges.
	"water-delta": {"time": 0.42, "season": 1, "place": "delta", "hide": ["chunks: grass"]},
	"water-river": {"time": 0.42, "season": 1, "place": "river", "hide": ["chunks: grass", "chunks: trees"]},
	"water-lake": {"time": 0.42, "season": 1, "place": "lake", "hide": ["chunks: grass"]},
	"water-beach": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass"]},
	"water-tropical": {"time": 0.42, "season": 1, "place": "tropical_beach", "hide": ["chunks: grass"]},
	# The biomes of the temperate zone of new worlds: red maples, willows and poplars by water.
	"maple-wood": {"time": 0.42, "season": 1, "place": "maple_wood"},
	"floodplain": {"time": 0.42, "season": 1, "place": "floodplain"},
	"ice-waste": {"time": 0.42, "season": 1, "place": "ice_waste"},
	"stony-tundra": {"time": 0.42, "season": 1, "place": "stony_tundra"},
	"peat-bog": {"time": 0.42, "season": 1, "place": "peat_bog"},
	"forest-steppe": {"time": 0.42, "season": 1, "place": "forest_steppe"},
	# The conifers' woods, the grass hidden (the trees drawn as pictures, see `pics-`).
	"taiga": {"time": 0.42, "season": 1, "place": "taiga", "hide": ["chunks: grass"]},
	"pine-wood": {"time": 0.42, "season": 1, "place": "pine_wood", "hide": ["chunks: grass"]},
	"salt-flat": {"time": 0.42, "season": 1, "place": "salt_flat"},
	# The savanna in the heart of its biggest plain near the spawn of the default world (climate 1).
	"savanna": {"time": 0.42, "season": 1, "at": [-1268, -364]},
	# Hills of a desert's warmth over the snow line, bare of snow (the user's spot, 2026-11-20).
	"desert-hills": {"time": 0.55, "season": 1, "at": [-2857, -1815], "hide": ["chunks: grass"], "world": [9777280, {"biomes": 1,
		"cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1,
		"slopes": 1, "water": 1}]},
	# Where a hot land's hills thin out of the snow of the heights, in the same world.
	"desert-hills-edge": {"time": 0.55, "season": 1, "at": [-5405, -1303], "hide": ["chunks: grass"], "world": [9777280, {"biomes": 1,
		"cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1,
		"slopes": 1, "water": 1}]},
	# The demo world (DemoLand, seed -2): the town's south gate from the road the player starts on, the square
	# and the castle road, the castle's yard, the church, a street, the west gate, the castle from the north.
	"demo-gate": {"at": [494, 1764], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-square": {"at": [492, 1734], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-castle": {"at": [499, 1686], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-church": {"at": [400, 1677], "turn": 6, "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-street": {"at": [420, 1729], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-west": {"at": [335, 1697], "turn": 6, "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-yards": {"at": [385, 1679], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-fields": {"at": [470, 1770], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-inn": {"at": [467, 1718], "y": 24, "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-hall": {"at": [491, 1668], "y": 29, "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-churchyard": {"at": [422, 1690], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-ground": {"at": [492, 1734], "hide": ["chunks: grass"], "time": 0.45, "season": 1, "world": [-2, {}], "settings": {"pixel_scale": 0}},
	"demo-night": {"at": [487, 1727], "time": 0.93, "season": 1, "moon": 0.5, "weather": "clear", "world": [-2, {}], "settings": {"pixel_scale": 0}},
	# The benchmark's world (BenchLand, seed -3, content/core/bench_world.yaml): its places as the benchmark
	# stands at them, by day; the campfires in the evening and at night too.
	"bench-forest": {"at": [784, -96], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-meadow": {"at": [776, 72], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-lake": {"at": [904, 20], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-sea": {"at": [632, 0], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-fire": {"at": [888, 112], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-fire-night": {"at": [888, 112], "time": 0.0, "season": 1, "moon": 0.5, "weather": "clear", "world": [-3, {}]},
	"bench-field": {"at": [768, 294], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-field-evening": {"at": [768, 294], "time": 0.79, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-field-night": {"at": [768, 294], "time": 0.0, "season": 1, "moon": 0.5, "weather": "clear", "world": [-3, {}]},
	"bench-town": {"at": [1080, 262], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-camp": {"at": [854, -42], "time": 0.5, "season": 1, "weather": "clear", "world": [-3, {}]},
	"bench-camp-night": {"at": [854, -42], "time": 0.0, "season": 1, "moon": 0.5, "weather": "clear", "world": [-3, {}]},
	"red-rocks": {"time": 0.42, "season": 1, "place": "red_rocks"},
	"alpine-meadow": {"time": 0.42, "season": 1, "place": "alpine_meadow"},
	"glacier": {"time": 0.42, "season": 1, "place": "glacier"},
	# The tropical zone: jungle, mangroves in a hot swamp, palms on a warm beach.
	"jungle": {"time": 0.42, "season": 1, "place": "jungle"},
	"mangrove": {"time": 0.42, "season": 1, "place": "mangrove"},
	"tropical-beach": {"time": 0.42, "season": 1, "place": "tropical_beach"},
	"canyon": {"time": 0.42, "season": 1, "place": "canyon"},
	# Relief 1 (new worlds): a gorge across a range, a mesa with banded walls, a canyon
	# through mesas in steps, a stone tor; the camera tilted low to show the walls.
	"gorge": {"time": 0.42, "season": 1, "place": "gorge", "tilt": -2},
	"mesa": {"time": 0.42, "season": 1, "place": "mesa", "tilt": -2},
	"mesa-canyon": {"time": 0.42, "season": 1, "place": "canyon", "tilt": -2},
	"tor": {"time": 0.42, "season": 1, "place": "tor", "tilt": -2},
	"lake": {"time": 0.42, "season": 1, "place": "lake"},
	"swamp": {"time": 0.42, "season": 1, "place": "swamp"},
	# Surface zones of new worlds (landscape 1): cacti on the sand, an oasis by a desert
	# lake, the stone and scree of a rocky desert, a swamp's mist at dawn with hummocks
	# and cattails.
	"desert": {"time": 0.42, "season": 1, "place": "desert"},
	"oasis": {"time": 0.42, "season": 1, "place": "oasis"},
	# The biggest group of cacti near the desert spot: an oasis of 5..10 (Grass.in_group).
	"desert-cacti": {"time": 0.42, "season": 1, "place": "desert", "grove_of": "plants:cactus"},
	"rocky-desert": {"time": 0.42, "season": 1, "place": "rocky_desert"},
	# Tumbleweeds rolling with a strong wind over the desert (frames to see them roll).
	"tumbleweeds": {"time": 0.42, "season": 1, "place": "desert", "gust": 1.5, "wind": 0.4, "tumbleweeds": 3,
		"frames_every": 12, "frames_ms": 120},
	"swamp-dawn": {"time": 0.3, "season": 1, "place": "swamp"},
	# Volcanic land of new worlds: a cone's crater with lava from its rim, the same at
	# night (the lava lights it), and a hot spring among basalt, black sand and ash.
	"volcano": {"time": 0.42, "season": 1, "place": "crater", "tilt": -2},
	"volcano-ash": {"time": 0.42, "season": 1, "place": "crater", "tilt": -2, "ash": true, "settle": true},
	"volcano-night": {"time": 0.95, "season": 1, "moon": 0.0, "place": "crater"},
	"hot-spring": {"time": 0.42, "season": 1, "place": "hot_spring"},
	"cliffs": {"time": 0.42, "season": 1, "place": "cliffs"},
	# A stone block on a snowy meadow and snowy cliffs: the snow keeps the edges of the
	# faces it covers, a soft blue-grey line all round.
	"snow-edge-block": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "find": "meadow", "blocks": [[0, -3, 1]], "hide": ["chunks: grass", "chunks: snowdrifts"], "settings": {"pixel_scale": 4}},
	"snow-edge-cliffs": {"time": 0.42, "season": 3, "snow": 0.45, "weather": "clear", "place": "cliffs", "hide": ["chunks: grass"], "settings": {"pixel_scale": 3}},
	"beach": {"time": 0.42, "season": 1, "place": "beach"},
	# Flat sandy shores level with the water, washed by a thin sheet of surf (grass hidden).
	# A lake's sandy shore on the diagonal, level with the sea, in the default world: cut
	# straight along it, not in stairs (thread «Скосить ступенчатый берег по диагонали»).
	"shore-diag-lake": {"time": 0.42, "season": 1, "at": [265, -1247], "y": 21, "hide": ["chunks: grass"]},
	"shore-diag-lake-near": {"time": 0.42, "season": 1, "at": [265, -1247], "y": 21, "settings": {"pixel_scale": 4},
		"hide": ["chunks: grass"]},
	# Seen from the other side, the water near: the shore's straight and diagonal bits
	# meet in one line of land and foam, and the player is mirrored all along it (thread
	# «Исправить диагональный берег»).
	"shore-diag-lake-turn": {"time": 0.42, "season": 1, "at": [265, -1247], "y": 21, "turn": 6, "settings": {"pixel_scale": 4},
		"hide": ["chunks: grass"]},
	# A lake at the sea's level whose bank keeps a sheer wall, in a user's world: no mirror on the dry
	# ground beside the water (thread «Исправить диагональный берег»).
	"reflect-dry": {"time": 0.615, "season": 1, "weather": "clear", "at": [1332, 1128], "y": 21, "hide": ["chunks: grass"],
		"world": [403722506, {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}]},
	"shore-flat": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass"]},
	"shore-flat-waves": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass"],
		"frames_every": 12, "frames_ms": 600},
	"shore-flat-turn": {"time": 0.42, "season": 1, "place": "beach", "turn": 2, "hide": ["chunks: grass"]},
	"shore-flat-tropic": {"time": 0.42, "season": 1, "place": "tropical_beach", "hide": ["chunks: grass"]},
	# The test world's beach: the flat sand at the sea's level, flush with the sea, the surf
	# over it (thread «Сделать воду вровень с песком»); -edge: where the old beach met the sea.
	# The test world: the manor's fireplace under its roof, seen from the yard (no trembling
	# air over the roof), and the signposts by the workshop and the furniture (whole keys).
	"ground-manor-hearth": {"time": 0.85, "season": 1, "at": [62, -73], "hide": ["chunks: grass"]},
	# On the manor's roof (level 36) at the lowest tilt: the body was culled away there.
	"ground-roof-low": {"time": 0.45, "season": 1, "at": [70, -85], "y": 36, "tilt": -4, "hide": ["chunks: grass"]},
	"ground-manor-inside": {"time": 0.85, "season": 1, "at": [64, -83], "y": 24, "hide": ["chunks: grass"]},
	"ground-posts": {"time": 0.45, "season": 1, "at": [98, -54], "hide": ["chunks: grass"]},
	"ground-posts-zoo": {"time": 0.45, "season": 1, "at": [183, 40], "hide": ["chunks: grass"]},
	"ground-beach-flat": {"time": 0.42, "season": 1, "at": [-150, 112], "hide": ["chunks: grass"]},
	"ground-beach-flat-turn": {"time": 0.42, "season": 1, "at": [-150, 112], "turn": 2, "hide": ["chunks: grass"]},
	"ground-beach-flat-waves": {"time": 0.42, "season": 1, "at": [-150, 112], "turn": 2, "hide": ["chunks: grass"],
		"frames_every": 12, "frames_ms": 700},
	# The surf's foam lit by the plankton on a glowing night.
	"shore-flat-glow": {"time": 0.95, "season": 1, "day": 5, "moon": 0.0, "place": "beach", "hide": ["chunks: grass"],
		"frames_every": 12, "frames_ms": 700},
	"ground-beach-edge": {"time": 0.42, "season": 1, "at": [-138, 112], "hide": ["chunks: grass"]},
	"ground-beach-diag": {"time": 0.42, "season": 1, "at": [-150, 116], "turn": 7, "hide": ["chunks: grass"]},
	"ground-beach-diag-dry": {"time": 0.42, "season": 1, "at": [-150, 116], "turn": 7, "hide": ["chunks: grass", "chunks: water"]},
	"shore-flat-dry": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass", "chunks: water"]},
	"shore-flat-far": {"time": 0.42, "season": 1, "place": "beach", "settings": {"pixel_scale": 1}, "hide": ["chunks: grass"]},
	# The tallest slope turned to the camera by a beach: its patterns a pixel a texel,
	# each level shaded toward its foot (see world.gdshader, `gp`).
	"steep-beach": {"time": 0.42, "season": 1, "place": "beach", "steep": true},
	"steep-tropical": {"time": 0.42, "season": 1, "place": "tropical_beach", "steep": true},
	"lake-morning": {"time": 0.36, "season": 1, "place": "lake"},
	"beach-morning": {"time": 0.33, "season": 1, "place": "beach"},
	"slopes-winter-morning": {"time": 0.33, "season": 3, "slopes": true},
	"beach-winter": {"time": 0.33, "season": 3, "place": "beach"},
	"plateau": {"time": 0.42, "season": 1, "place": "plateau"},
	"pit-mouth": {"time": 0.42, "season": 1, "place": "pit"},
	"adit": {"time": 0.42, "season": 1, "place": "adit"},
	# Cave shape 2: a grotto near the spawn of the default world, going in eastwards (the
	# camera turned to look east): before its wide mouth at the foot of a mesa's slope, at
	# the mouth, in its hall, at its back where the descent goes on down (grass hidden).
	"grotto": {"time": 0.42, "season": 1, "at": [704, -719], "turn": 6, "xray": false, "hide": ["chunks: grass"]},
	"grotto-mouth": {"time": 0.42, "season": 1, "at": [724, -719], "y": 26, "turn": 6, "xray": false, "hide": ["chunks: grass"]},
	"grotto-in": {"time": 0.42, "season": 1, "at": [736, -719], "y": 22, "turn": 6, "xray": false, "hide": ["chunks: grass"]},
	"grotto-in-turn": {"time": 0.42, "season": 1, "at": [736, -719], "y": 22, "turn": 0, "xray": false, "hide": ["chunks: grass"]},
	# A sinkhole near the spawn of the default world: from its south rim, on the fallen roof
	# heaped under the hole, under the vault beside it, the same turned (grass hidden).
	"sinkhole": {"time": 0.42, "season": 1, "at": [1077, -578], "xray": false, "hide": ["chunks: grass"]},
	"sinkhole-in": {"time": 0.42, "season": 1, "at": [1077, -594], "xray": false, "hide": ["chunks: grass"]},
	"sinkhole-vault": {"time": 0.42, "season": 1, "at": [1091, -594], "y": 13, "xray": false, "hide": ["chunks: grass"]},
	"sinkhole-vault-turn": {"time": 0.42, "season": 1, "at": [1091, -594], "y": 13, "turn": 2, "xray": false, "hide": ["chunks: grass"]},
	# The map of the caves (backlog 2к item 9): the grotto's hall and the sinkhole's vault walked round, the minimap and
	# the whole map under the ground.
	"cave-map-grotto": {"time": 0.42, "season": 1, "at": [746, -719], "y": 18, "turn": 6, "xray": false,
		"hide": ["chunks: grass"], "touch": true, "cave_seen": 60},
	"cave-map-grotto-map": {"time": 0.42, "season": 1, "at": [746, -719], "y": 18, "turn": 6, "xray": false,
		"hide": ["chunks: grass"], "touch": true, "cave_seen": 60, "map": true, "map_zoom": 6},
	"cave-map-sinkhole": {"time": 0.42, "season": 1, "at": [1091, -594], "y": 13, "xray": false,
		"hide": ["chunks: grass"], "touch": true, "cave_seen": 60, "map": true, "map_zoom": 6},
	"grotto-back": {"time": 0.42, "season": 1, "at": [746, -719], "y": 18, "turn": 6, "xray": false, "hide": ["chunks: grass"]},
	"mountain": {"time": 0.42, "season": 1, "place": "mountain"},
	"mountain-winter": {"time": 0.45, "season": 3, "place": "mountain"},
	# Cloud shadows over the mountain's and the cliffs' sheer walls: slanted along the sun,
	# so a wall shows a soft edge, not a straight vertical stripe.
	"clouds-mountain": {"time": 0.42, "season": 1, "place": "mountain", "clouds": 0.5},
	# Cloud shadows on the tall brick house of the test world: a slanted edge down its walls.
	"ground-clouds-house": {"time": 0.5, "season": 1, "at": [70, -42], "clouds": 0.55, "cloud_pos": [12, -9], "rays": false},
	# The test world's house at night and at dusk, its lanterns lit: the windows glow from
	# inside (WindowGlow).
	"ground-house-windows": {"time": 0.95, "season": 1, "moon": 0.0, "at": [70, -44]},
	"ground-house-windows-dusk": {"time": 0.8, "season": 1, "at": [70, -44]},
	"clouds-cliffs": {"time": 0.36, "season": 1, "place": "cliffs", "clouds": 0.5},
	"peak": {"time": 0.42, "season": 1, "place": "peak"},
	# A fireplace burning in the log cabin in deep snow and in a morning's hoarfrost: small bare spots
	# on the roof over it (fire_warmth), the snow's ragged rim at the roof's edge (roof_rim).
	"roof-warm": {"time": 0.4, "season": 3, "snow": 1.0, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "cabin_fire": true, "cabin_front": 3, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"roof-warm-frost": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "forest": true, "cabin": true, "cabin_fire": true, "cabin_front": 3, "hud": false, "settings": {"pixel_scale": 4}},
	# Tall grass and flowers in the summer snow of a high plateau: part buried, the rest paler (grass.gdshader PEAK_*).
	"peak-grass": {"time": 0.42, "season": 1, "weather": "clear", "at": [780, -684], "xray": false, "clear_glass": true, "hud": false, "settings": {"pixel_scale": 3}},
	# A hut and a stone tower on a peak (places.peak_hut): bare built tops in summer, snow on them
	# in winter only, as the peak's ground keeps its snow all year.
	"peak-hut": {"time": 0.42, "season": 1, "place": "peak", "peak_hut": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"peak-hut-winter": {"time": 0.42, "season": 3, "snow": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "place": "peak", "peak_hut": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}},
	"waterfall": {"time": 0.42, "season": 1, "place": "waterfall"},
	"rapids": {"time": 0.42, "season": 1, "place": "rapids"},
	"delta": {"time": 0.42, "season": 1, "place": "delta"},
	"mountain-cave": {"time": 0.42, "season": 1, "place": "mountain-cave"},
	"tracks": {"time": 0.42, "season": 1, "walk": true},
	# Footprints in a thick morning fog: the far ones hidden by it (blend_mul on Android).
	"tracks-fog": {"time": 0.27, "season": 1, "walk": true, "morning_fog": 2},
	# The furniture of 2026-11-23 set down on a meadow round the player, grass hidden; at night the stove burns.
	# The house from the south: a wreath on its doors, a hide and a framed flower hung on its wall.
	"ground-house-wreath": {"time": 0.42, "season": 1, "at": [70, -43], "hide": ["chunks: grass"], "wreath": "tools:door_wreath",
		"hang": [["tools:wall_hide", 68, -48], ["plants:flower_frame", 72, -48]]},
	# Things on the tables (Placed.tap_top): a laid wooden table, a stone one with a candlestick lit; by day and at night.
	"table-things": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:table", [-3.0, -2.0], {"top": ["tools:table_jug", "tools:table_cups", "tools:table_bread", "tools:table_vase"]}], ["tools:stone_table", [1.5, -2.0], {"top": ["tools:table_candle", "tools:table_vase", "tools:table_cups", "tools:table_jug"], "top_lit": 1}], ["tools:stool", [-3.5, 0.0]]]},
	"table-things-night": {"time": 0.95, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:table", [-3.0, -2.0], {"top": ["tools:table_jug", "tools:table_cups", "tools:table_bread", "tools:table_vase"]}], ["tools:stone_table", [1.5, -2.0], {"top": ["tools:table_candle", "tools:table_vase", "tools:table_cups", "tools:table_candle"], "top_lit": 9}], ["tools:stool", [-3.5, 0.0]]]},
	"candle-flame-clip": {"frames_every": 24, "frames_ms": 0, "hud": false, "time": 0.95, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:table", [-3.0, -2.0], {"top": ["tools:table_jug", "tools:table_cups", "tools:table_bread", "tools:table_vase"]}], ["tools:stone_table", [1.5, -2.0], {"top": ["tools:table_candle", "tools:table_vase", "tools:table_cups", "tools:table_candle"], "top_lit": 9}], ["tools:stool", [-3.5, 0.0]]]},
	# Carved figurines (2г item 14) on their shelves and on a table, grass hidden: three shelves full, a fourth with
	# two, a table with four.
	"figurines": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [
		["tools:figurine_shelf", [-3.0, -3.0], {"top": ["tools:figurine_hare", "tools:figurine_horse", "tools:figurine_duck"]}],
		["tools:figurine_shelf", [-2.0, -3.0], {"top": ["tools:figurine_fox", "tools:figurine_person", "tools:figurine_deer"]}],
		["tools:figurine_shelf", [-1.0, -3.0], {"top": ["tools:figurine_bear", "tools:figurine_deer", "tools:figurine_hare"]}],
		["tools:figurine_shelf", [0.5, -3.0], {"top": ["tools:figurine_person", "", ""]}],
		["tools:table", [2.0, -3.0], {"top": ["tools:figurine_horse", "tools:figurine_person", "tools:figurine_bear", "tools:figurine_fox"]}]]},
	"furniture-new": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:wooden_chair", [-6.0, -3.0]], ["tools:iron_chair", [-4.0, -3.0]], ["tools:wooden_bench", [-1.0, -3.0]], ["tools:stone_bench", [3.0, -3.0]], ["tools:brine_tub", [6.0, -3.0]], ["tools:brick_stove", [8.0, -3.0]], ["tools:stone_table", [-7.0, 2.0]], ["tools:stone_bed", [-4.0, 2.0]], ["tools:iron_bed", [3.0, 2.0]], ["tools:iron_safe", [6.0, 2.0]], ["tools:hide_rug", [-6.0, 6.0]], ["tools:wall_hide", [-2.0, 6.0]], ["plants:flower_frame", [0.0, 6.0]]]},
	# The bookcases (2026-11-29) beside a cupboard on a meadow, grass hidden; the wall shelf on the house's south wall.
	# The kiln, the forge and the bloomery burning (the north row) and cold (the south row).
	"furnaces": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:kiln", [-4.0, -4.0], {"fuel": 3000.0}],
		["tools:forge", [0.0, -4.0], {"fuel": 2000.0}], ["tools:bloomery", [4.0, -4.0], {"fuel": 3000.0}], ["tools:kiln", [-4.0, 1.0]],
		["tools:forge", [0.0, 1.0]], ["tools:bloomery", [4.0, 1.0]]]},
	"furnaces-night": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "fire_shadows": 3,
		"put": [["tools:kiln", [-4.0, -4.0], {"fuel": 3000.0}], ["tools:forge", [0.0, -4.0], {"fuel": 2000.0}],
		["tools:bloomery", [4.0, -4.0], {"fuel": 3000.0}], ["tools:kiln", [-4.0, 1.0]], ["tools:forge", [0.0, 1.0]], ["tools:bloomery", [4.0, 1.0]]]},
	# Bellows set down east of a forge, lit (the north pair) and cold (the south pair); by day and at night.
	"bellows": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:forge", [-1.0, -7.0], {"fuel": 2000.0}],
		["tools:bellows", [1.0, -7.0]], ["tools:forge", [-1.0, -3.0]], ["tools:bellows", [1.0, -3.0]]]},
	"bellows-night": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "fire_shadows": 3,
		"put": [["tools:forge", [-1.0, -7.0], {"fuel": 2000.0}], ["tools:bellows", [1.0, -7.0]], ["tools:forge", [-1.0, -3.0]], ["tools:bellows", [1.0, -3.0]]]},
	# Two bells set down by day, grass hidden.
	"bell": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true,
		"put": [["tools:bell", [-2.0, -3.0]], ["tools:bell", [2.0, -3.0]]]},
	# Bells a teammate rang: one on the minimap, one far off kept at its edge; the full map with both.
	"bell-call": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true,
		"put": [["tools:bell", [2.0, -3.0]]], "rang": [[24.0, -30.0], [-200.0, 90.0]]},
	"bell-side": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "turn": 6,
		"put": [["tools:bell", [-2.0, -3.0]], ["tools:bell", [2.0, -3.0]]]},
	# Smokehouses by day and at night: one lit (embers in its mouth, smoke from its ridge), one cold; grass hidden.
	"smokehouse": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true,
		"put": [["animals:smokehouse", [-2.0, -3.0], {"fuel": 2000.0}], ["animals:smokehouse", [2.0, -3.0]]]},
	"smokehouse-night": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "hide": ["chunks: grass"], "warm": true,
		"put": [["animals:smokehouse", [-2.0, -3.0], {"fuel": 2000.0}], ["animals:smokehouse", [2.0, -3.0]]]},
	"smokehouse-side": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "turn": 6,
		"put": [["animals:smokehouse", [-2.0, -3.0], {"fuel": 2000.0}], ["animals:smokehouse", [2.0, -3.0]]]},
	# Bird snares at a forest edge, a live trap beside them for size; a black grouse caught in the west one, a duck
	# in the east one; grass hidden.
	"snare": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true,
		"put": [["tools:snare", [-2.0, -3.0], {"snared": "animals:grouse"}], ["tools:trap", [0.0, -3.0]], ["tools:snare", [2.0, -3.0], {"snared": "animals:duck"}],
			["tools:snare", [4.0, -3.0]]]},
	"snare-side": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "turn": 6,
		"put": [["tools:snare", [-2.0, -3.0], {"snared": "animals:grouse"}], ["tools:trap", [0.0, -3.0]], ["tools:snare", [2.0, -3.0], {"snared": "animals:duck"}],
			["tools:snare", [4.0, -3.0]]]},
	# Beehives on a summer meadow (plants/beekeeping): a log hive and a frame hive with bees, an empty log hive,
	# and what the bees give and what is made of it lying in front; grass hidden. `-bees` with the grass and its
	# flowers, closer, frames for a GIF of the bees flying (run with --fixed-fps 30).
	"beehive": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "hud": false, "settings": {"pixel_scale": 4},
		"put": [["plants:log_hive", [-2.0, -3.0], {"bees": 2}], ["plants:frame_hive", [0.0, -3.0], {"bees": 3}], ["plants:log_hive", [2.0, -3.0]]],
		"drops": ["plants:honeycomb", "plants:honey", "plants:beeswax", "plants:wax_candle", "plants:smoker", "plants:bee_colony",
			"plants:mead_wort", "plants:mead", "plants:honey_gingerbread", "plants:blueberry_jam", "plants:raspberry_jam",
			"plants:currant_jam", "plants:cranberry_jam", "plants:rosehip_jam", "plants:rowan_jam", "plants:cherry_jam", "plants:apple_jam"]},
	"beehive-bees": {"time": 0.42, "season": 1, "find": "meadow", "warm": true, "hud": false, "settings": {"pixel_scale": 4}, "zoom": 2.0,
		"put": [["plants:log_hive", [-1.0, -2.0], {"bees": 2}], ["plants:frame_hive", [2.0, -2.0], {"bees": 3}]],
		"frames_every": 40, "frames_ms": 0},
	# Shellfish in the wet sand (Shellfish, backlog 2г.1): the bubbles over the cells breathing on the day
	# (of the next 40) with the most near the player, by the sea and by a lake; one dug up; grass hidden.
	# The message bottle (backlog 2г item 29): the bottle washed up among the flotsam, the traveller's little chest
	# dug up beside a chest for its size; grass hidden.
	"bottle-beach": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"], "warm": true,
		"lay": [["resources:message_bottle", [-3, 2]], ["resources:driftwood", [-6, 4]], ["resources:seaweed", [6, 5]],
			["materials:seashell", [-2, 5]]], "settings": {"pixel_scale": 4},
		"put": [["resources:treasure_box", [-3.0, -2.0], {"near": 3}], ["tools:chest", [1.0, -3.0], {"near": 3}]]},
	"bottle-bag": {"time": 0.42, "season": 1, "bag": true, "give": "resources:message_bottle"},
	"bottle-note": {"time": 0.42, "season": 1, "bag": true, "bottle_open": true, "read": "resources:traveller_note"},
	"bottle-minimap": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass"], "bag": true, "bottle_open": true, "bag_closed": true},
	# A sheet of notes out of a bottle read in the bag (TuneWindow), and once its tune is saved.
	"bottle-tune": {"time": 0.42, "season": 1, "bag": true, "tune": 3, "read": true},
	"bottle-tune-kept": {"time": 0.42, "season": 1, "bag": true, "tune": 5, "tune_kept": true, "read": true},
	# Notes of one's own (backlog 2о item 4): notes hung on a cabin's wall by its door and one lying before it (it
	# glints), grass hidden; one on a tree trunk in a wood; the bag with notes; the note's window writing, read, lying
	# on the ground («Взять») and hung («Снять» for whoever may build there).
	"notes-cabin": {"time": 0.42, "season": 1, "weather": "clear", "forest": true, "cabin": true, "hud": false, "settings": {"pixel_scale": 4},
		"hide": ["chunks: grass"], "hang_near": [["tools:note", 2, -3, [7, "Мира", "Ушла к морю"]], ["tools:note", -2, -3, [5, "Лёва", "Тут"]]],
		"lay": [["tools:note", [3, 1]]]},
	"notes-tree": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hud": false, "settings": {"pixel_scale": 4},
		"hide": ["chunks: grass"], "note_on_tree": [7, "Мира", "Медведь у реки"]},
	# Things hung on tree trunks, drawn out of their bark (BarkHang): notes on thick trunks, on the stump of one; the
	# camera turned, a board, notes, a wreath and lanterns round the trunks.
	"notes-trees": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass", "player"],
		"hung_trees": [["plants:oak", "thick", [["tools:note", 2, 0, "7\u001eМира\u001eМедведь у реки"]]],
			["plants:birch", "thick", [["tools:note", 2, 0, "7\u001eМира\u001eМедведь у реки"]]],
			["plants:palm", "thick", [["tools:note", 2, 0, "7\u001eМира\u001eМедведь у реки"], ["tools:note", 2, 3, "7\u001eМира\u001eСкоро вернусь"]]],
			["plants:oak", "stump", [["tools:note", 2, 0, "7\u001eМира\u001eМедведь у реки"]]]]},
	"notes-trees-turn": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass", "player"], "turn": 1,
		"trees_apart": 10, "hung_trees": [["plants:oak", "thick", [["tools:note", 1, 0, "7\u001eМира\u001eМедведь у реки"], ["tools:notice_board", 2, 0]]],
			["plants:pine", "thick", [["tools:lantern", 1, 1], ["plants:spruce_wreath", 2, 0]]],
			["plants:maple", "thick", [["tools:note", 1, 0, "7\u001eМира\u001eМедведь у реки"], ["tools:lantern", 2, 0]]]]},
	"notes-bag": {"time": 0.42, "season": 1, "bag": true, "fill": [["tools:note", 1, "7\u001eМира\u001eВода за холмом, чистая."],
		["tools:blank_note", 6], ["materials:paper", 3], ["materials:charcoal", 2]], "slot": 0},
	"notes-write": {"time": 0.42, "season": 1, "find": "meadow", "note_window": {"mode": "write",
		"body": "Ушла к морю на три дня.\nСундук у костра открыт, берите что нужно.\nДрова сухие под навесом."}},
	"notes-read": {"time": 0.42, "season": 1, "find": "meadow", "note_window": {"mode": "read", "author": "Мира",
		"body": "Медведь у реки на востоке, обходите по холму.\nЧерника за старой елью уже поспела."}},
	"notes-ground": {"time": 0.42, "season": 1, "find": "meadow", "note_window": {"mode": "ground", "author": "Лёва",
		"body": "Кто найдёт: я ушёл на север искать железо. Вернусь к осени."}},
	"notes-hung": {"time": 0.42, "season": 1, "weather": "clear", "forest": true, "cabin": true,
		"hang_near": [["tools:note", 2, -3, [7, "Мира", "Ушла к морю на три дня. Сундук у костра открыт."]]],
		"note_window": {"mode": "hung"}},
	# The boards for notes (2о item 9): empty, a few notes, full, turned, beside the character; on a cabin's wall; the
	# window of one, on the player's own land and on another's, and a note read over it.
	# Draughts and chess (BoardGames, 2аг item 12): the game table and a board on a common table with parties on them, and
	# the window: a new game, a rival awaited, a game of chess with a piece picked, one looked back at, a draw offered, the
	# end, draughts.
	"board-games": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["tools:game_table", [3.0, -2.0], {"turn": 1, "parties": [["chess", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1 g8f6 d2d3 d7d6 c2c3 e8g8 b2b4 c5b6 a2a4 a7a6 c1g5 h7h6 g5f6 d8f6 b1d2 c8e6 c4e6 f7e6"]]}], ["tools:table", [9.0, -2.0], {"turn": 1,
			"top": ["tools:table_cups", "tools:game_board", "", ""], "parties": [[], ["russian", "c3d4 d6c5 b2c3 f6g5 c3b4 g5h4"], [], []]}],
			["tools:wooden_chair", [1.0, -2.0], {"turn": 3}], ["tools:wooden_chair", [5.0, -2.0], {"turn": 1}], ["tools:wooden_chair", [7.0, -2.0], {"turn": 3}], ["tools:wooden_chair", [11.0, -2.0], {"turn": 1}]]},
	"music-box": {"time": 0.42, "season": 1, "weather": "clear", "hung_room": true, "hide": ["chunks: grass"], "hud": false, "xray": false, "settings": {"pixel_scale": 4}, "settle": true,
		"put": [["tools:table", [-2.5, -4.0], {"top": ["tools:table_cups", "", "tools:music_box", ""]}], ["tools:table", [0.5, -4.0], {"top": ["tools:table_jug", "", "", "tools:music_box"], "turn": 1, "wound": [3]}]]},
	"music-box-evening": {"time": 0.95, "season": 1, "weather": "clear", "moon": 0.0, "hung_room": true, "hide": ["chunks: grass"], "hud": false, "xray": false, "settings": {"pixel_scale": 4}, "settle": true,
		"put": [["tools:table", [0.0, -4.0], {"top": ["tools:table_candle", "", "tools:music_box", ""], "top_lit": 1, "wound": [2]}]]},
	"music-box-window": {"time": 0.42, "season": 1, "weather": "clear", "lang": "ru", "touch": true, "hung_room": true, "hide": ["chunks: grass"], "xray": false,
		"put": [["tools:table", [0.0, -4.0], {"mine": true, "top": ["tools:table_cups", "", "tools:music_box", ""], "wound": [2]}]], "music_box_window": true},
	"board-window-new": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [[]]}]], "board_window": []},
	"board-window-new-bot": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [[]]}]], "card_bots": true, "board_window": {"rival": 3}},
	"board-window-bot": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5", {"say": {"names": ["Randomboy", "[card_bot_owl]"], "who": [1, 268435458]}}]]}]], "board_window": []},
	"board-window-wait": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "", {"say": {"who": [-1, 7], "names": ["", "Маша"]}}]]}]], "board_window": []},
	"board-window-chess": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1 g8f6 d2d3 d7d6 c2c3 e8g8 b2b4 c5b6 a2a4 a7a6 c1g5 h7h6 g5f6 d8f6 b1d2 c8e6 c4e6 f7e6", {"mins": 10, "say": {"left": [412.0, 377.0]}}]]}]], "board_window": ["f1"]},
	"board-window-back": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1 g8f6 d2d3 d7d6 c2c3 e8g8 b2b4 c5b6 a2a4 a7a6 c1g5 h7h6 g5f6 d8f6 b1d2 c8e6 c4e6 f7e6"]]}]], "board_window": {"back": 9}},
	"board-window-draw": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 e1g1 g8f6 d2d3 d7d6 c2c3 e8g8 b2b4 c5b6 a2a4 a7a6 c1g5 h7h6 g5f6 d8f6 b1d2 c8e6 c4e6 f7e6 a1b1", {"say": {"offer": 1}}]]}]], "board_window": []},
	"board-window-end": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["chess", "f2f3 e7e5 g2g4 d8h4", {"say": {"end": "mate", "won": 1}}]]}]], "board_window": []},
	"board-window-draughts": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:game_table", [2.0, -2.0], {"parties": [["russian", "c3d4 d6c5 b2c3 f6g5 c3b4 g5h4"]]}]], "board_window": ["d4"]},
	"card-window-new": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [[]]}]], "board_window": []},
	"card-window-seats": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "", {"seats": 3}]]}]], "board_window": []},
	"card-window-beat": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"secs": 60, "table": ["9s 8s", "9d 9h", "Jc"]}]]}]], "board_window": []},
	"card-window-forest": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "settings": {"card_look": 2}, "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"secs": 60, "table": ["9s 8s", "9d 9h", "Jc"]}]]}]], "board_window": []},
	"card-window-plain": {"time": 0.42, "season": 1, "touch": true, "lang": "en", "settings": {"card_look": 0}, "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"secs": 60, "table": ["9s 8s", "9d 9h", "Jc"]}]]}]], "board_window": []},
	"card-window-lead": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"secs": 60, "say": {"att": 0, "def": 1}}]]}]], "board_window": []},
	"card-window-throw": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js Jd Qd 8h 10h Kh Ah", {"table": ["10c Qs", "Kc Jh"], "say": {"att": 0, "def": 1, "taking": true}}]]}]], "board_window": []},
	"card-window-pass": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"rule": "pass", "table": ["Qs"], "deck": 0}]]}]], "board_window": {"card": "Qh"}},
	"card-window-many": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 8s 9s 10s Js Qs Ks As 7c 8c 9c 10c Jc Qc Kc Ac 7d 8d; 6s; ; 9d 10d Jd; Qd; Kd Ad", {"trump": "6h", "deck": 5, "table": ["7h"], "say": {"gone": [false, false, true, false, false, false]}}]]}]], "board_window": []},
	"card-window-end": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "put": [["tools:card_table", [2.0, -2.0], {"parties": [["durak", "7s 10s Qc Ac 8d Kd 7h Qh; 6s 7c 8c 9c 6d; Ks As 7d 10d; Js 10c Kc 8h 10h Kh Ah", {"say": {"stage": "over", "end": "fool", "fool": 21}}]]}]], "board_window": []},
	"card-window-poker-new": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [[]]}]], "board_window": {"game": 1}},
	"card-window-poker-cup": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [[]]}]], "board_window": {"game": 1, "rule": 1}},
	"card-window-poker-seats": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "", {"rule": "cup", "seats": 3, "chips": 50}]]}]], "board_window": []},
	"card-window-poker-turn": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "Ah Kh; 7s 2d; Qs Qd; 9c 9d; 5h 6h; Js 8c", {"rule": "free", "secs": 60, "table": "Qh 7h 2c 10h", "say": {"chips": [118, 64, 210, 0, 95, 41], "bet": [0, 12, 12, 0, 4, 0], "put": [8, 20, 20, 60, 12, 2], "folded": [false, false, false, false, false, true], "acted": [false, true, false, false, false, false], "street": 2, "dealer": 5, "step": 12}}]]}]], "board_window": []},
	"card-window-poker-wait": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "Ah Kh; 7s 2d; Qs Qd", {"rule": "cup", "chips": 50, "say": {"turn": 1}}]]}]], "board_window": []},
	"card-window-poker-shown": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "stock": [["resources:branch", 86]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "Ah Kh; 7s 2d; Qs Qd; 9c 9d; 5h 6h; Js 8c", {"rule": "free", "table": "Qh 7h 2c 10h 3s", "say": {"chips": [118, 64, 210, 0, 95, 41], "put": [8, 20, 20, 60, 12, 2], "folded": [false, false, false, false, false, true], "acted": [false, true, false, false, false, false], "dealer": 5, "step": 12, "street": 4, "turn": -1, "bet": [0, 0, 0, 0, 0, 0], "won": [122, 0, 0, 0, 0, 0], "shown": [[38, 37], [], [10, 49], [20, 46], [], []]}}]]}]], "board_window": []},
	"card-window-bots": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "card_bots": true, "stock": [["resources:branch", 36]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "", {"rule": "free", "seats": 4, "bots": 3, "chips": 50}]]}]], "board_window": []},
	"card-window-bots-play": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "card_bots": true, "stock": [["resources:branch", 36]], "put": [["tools:card_table", [2.0, -2.0], {"parties": [["poker", "Ah Kh; 7s 2d; Qs Qd; 9c 9d", {"rule": "free", "secs": 60, "bots": 3, "table": "Qh 7h 2c", "say": {"chips": [38, 44, 38, 26], "bet": [0, 0, 6, 0], "put": [6, 6, 12, 6], "street": 1, "dealer": 3, "step": 6}}]]}]], "board_window": []},
	"card-bots-testing": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "menu": true, "page": "test", "section": "player", "menu_end": true},
	"card-games-poker": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["tools:card_table", [3.0, -2.0], {"parties": [["poker", "Ah Kh; 7s 2d; Qs Qd; 9c 9d; 5h 6h; Js 8c", {"rule": "cup", "table": "Qh 7h 2c 10h", "say": {"chips": [118, 64, 210, 12, 95, 41], "put": [8, 20, 20, 60, 12, 2], "street": 2}}]]}],
			["tools:table", [9.0, -2.0], {"turn": 1, "top": ["tools:card_deck", "tools:table_cups", "tools:card_deck", ""], "parties": [["poker", "Ah Kh; 7s 2d", {"rule": "free", "table": "Qh 7h 2c 10h 3s"}], [], [], []]}]]},
	"card-games": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["tools:card_table", [3.0, -2.0], {"parties": [["durak", "7s 10s Qc; 6s 7c 8c; Ks As 7d; Qd 10c Kc; 6d 8d 10d; 7h 8h", {"table": ["9s Js", "9d 9h", "Jc"]}]]}], ["tools:table", [9.0, -2.0], {"turn": 1,
			"top": ["tools:card_deck", "tools:table_cups", "tools:card_deck", ""], "parties": [["durak", "7s 10s; 6s 7c", {"table": ["9s Js", "9d"]}], [], [], []]}], ["tools:card_table", [3.0, 5.0]]]},
	"note-boards": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hud": false, "clear_trees": [-14, -12, 14, 20], "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"],
		"put": [["tools:note_board", [-5.5, -3.0]], ["tools:note_board", [-2.0, -3.0], {"notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [], [], [], [7, "Мира", "Черника за старой елью поспела."], [], [9, "Лёва", "Ушёл на север. Вернусь к осени."]]}],
			["tools:note_board", [1.5, -3.0], {"notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [5, "Аня", "Продаю яйца"], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [5, "Аня", "Продаю яйца"], [5, "Аня", "Продаю яйца"], [5, "Аня", "Продаю яйца"]]}], ["tools:note_board", [5.0, -3.0], {"turn": 1, "notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [5, "Аня", "Продаю яйца"], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [5, "Аня", "Продаю яйца"], [5, "Аня", "Продаю яйца"], [5, "Аня", "Продаю яйца"]]}]]},
	"note-boards-wall": {"time": 0.42, "season": 1, "weather": "clear", "forest": true, "cabin": true, "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"],
		"hang_near": [["tools:wall_note_board", 1, -3, [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [], [], []]]]},
	"note-board-window": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:note_board", [0.0, -2.0], {"notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [], [], []]}]],
		"note_board_window": [[0, "Randomboy", "Ищу проводника к вулкану, плачу рыбой."], [7, "Мира", "Вода за холмом, чистая."]]},
	"note-board-traveller": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:note_board", [0.0, -2.0], {"notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [], [], []]}]],
		"others_land": [0, -2], "note_board_window": [[0, "Randomboy", "Ищу проводника к вулкану, плачу рыбой."], [7, "Мира", "Вода за холмом, чистая."]]},
	"note-board-read": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:note_board", [0.0, -2.0], {"notes": [[7, "Мира", "Медведь у реки на востоке, обходите по холму."], [9, "Лёва", "Меняю железо на соль. Дом у озера, стучите."], [5, "Аня", "Спасибо за хлеб!"], [0, "Randomboy", "В пятницу строим мост у брода. Приносите доски, верёвки дам."], [7, "Мира", "Черника за старой елью поспела."], [], [11, "Тихон", "Потерял синюю шапку у пещеры. Кто найдёт, положите в ящик для путников."], [12, "Соня", "Ищу семена капусты"], [9, "Лёва", "Ушёл на север. Вернусь к осени."], [], [], []]}]],
		"note_board_window": [[0, "Randomboy", "Ищу проводника к вулкану, плачу рыбой."], [7, "Мира", "Вода за холмом, чистая."]], "note_board_read": 0},
	# Collectible cards (decision 253, docs/systems/cards.md): the album in the knowledge book, a card's page, one not found,
	# one on the whole screen; cards of the five grades on a cabin's wall and in the bag; the message of a part.
	"cards-album": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "tab": "album", "wild": 2, "shelf": "beast",
		"album": {"core:deer": [1, 1, 3, 0, 0, 0, 2, 1], "core:bear": [2, 0, 1, 0, 1, 0, 4, 1], "core:fox": [3, 0, 0, 0, 0, 0, 0, 2],
			"core:wolf": [5, 1, 0, 0, 0, 0, 1, 2], "core:hare": [0, 2, 1, 2, 0, 0, 3, 2], "core:cat": [2, 0, 0, 0, 0, 1, 5, 2],
			"core:owl": [1, 0, 0, 0, 0, 0, 0, 2], "core:squirrel": [0, 1, 0, 0, 0, 0, 1, 2]}}},
	"cards-page": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "tab": "album", "wild": 2, "card": ["card", "core:deer"],
		"album": {"core:deer": [1, 1, 3, 0, 0, 0, 2, 1], "core:bear": [2, 0, 1, 0, 1, 0, 4, 1], "core:fox": [3, 0, 0, 0, 0, 0, 0, 2],
			"core:wolf": [5, 1, 0, 0, 0, 0, 1, 2], "core:hare": [0, 2, 1, 2, 0, 0, 3, 2], "core:cat": [2, 0, 0, 0, 0, 1, 5, 2],
			"core:owl": [1, 0, 0, 0, 0, 0, 0, 2], "core:squirrel": [0, 1, 0, 0, 0, 0, 1, 2]}}},
	"cards-unknown": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "tab": "album", "card": ["card", "core:duck"],
		"album": {"core:deer": [1, 1, 3, 0, 0, 0, 2, 1], "core:bear": [2, 0, 1, 0, 1, 0, 4, 1], "core:fox": [3, 0, 0, 0, 0, 0, 0, 2],
			"core:wolf": [5, 1, 0, 0, 0, 0, 1, 2], "core:hare": [0, 2, 1, 2, 0, 0, 3, 2], "core:cat": [2, 0, 0, 0, 0, 1, 5, 2],
			"core:owl": [1, 0, 0, 0, 0, 0, 0, 2], "core:squirrel": [0, 1, 0, 0, 0, 0, 1, 2]}}},
	"cards-viewer": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "tab": "album", "card": ["card", "core:deer"],
		"viewer": ["core:deer", 4], "album": {"core:deer": [1, 1, 3, 0, 0, 0, 2, 1], "core:bear": [2, 0, 1, 0, 1, 0, 4, 1], "core:fox": [3, 0, 0, 0, 0, 0, 0, 2],
			"core:wolf": [5, 1, 0, 0, 0, 0, 1, 2], "core:hare": [0, 2, 1, 2, 0, 0, 3, 2], "core:cat": [2, 0, 0, 0, 0, 1, 5, 2],
			"core:owl": [1, 0, 0, 0, 0, 0, 0, 2], "core:squirrel": [0, 1, 0, 0, 0, 0, 1, 2]}}},
	"cards-making": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber"], "tab": "album", "card": ["card", "core:deer"],
		"viewer": ["core:deer", 3, 3.05], "album": {"core:deer": [0, 0, 0, 0, 1, 0, 3, 1]}}},
	"cards-wall": {"time": 0.42, "season": 1, "weather": "clear", "settle": true, "hud": false, "settings": {"pixel_scale": 4},
		"gallery": [["core:card", "core:bear|0"], ["core:card", "core:oasis|1"], ["core:card", "core:maple_wood|2"],
			["core:card", "core:deer|3"], ["core:card", "core:hut|4"]]},
	"cards-bag": {"time": 0.45, "season": 1, "touch": true, "bag": true, "slot": 0, "bag_cards": [["core:deer", 4], ["core:bear", 0],
		["core:oasis", 1], ["core:maple_wood", 2], ["core:hut", 3]]},
	"cards-part": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "deeds": [["near", "animals:deer"], ["found", "materials:amber"]]},
	# A bottle of one's own sent by sea (backlog 2о item 7): chosen in the bag by the sea with a note and a pearl in it,
	# «Бросить в море» lit; thrown, it flies to the water and splashes in; grass hidden.
	"seapost-bag": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "shore": true, "hide": ["chunks: grass"], "warm": true,
		"bag": true, "sea_bottle": "Кто найдёт эту бутылку, напиши на табличке у маяка. Жемчуг тебе!"},
	"seapost-throw": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "shore": true, "hide": ["chunks: grass"], "warm": true,
		"bag": true, "sea_bottle": "Привет с дальнего берега!", "sea_cast": true, "settings": {"pixel_scale": 4},
		"slow": 0.6, "frames_every": 90, "frames_ms": 0},
	# Another player beside throws theirs (`cast_by`): turned to the sea, the bottle in the hand in place of the axe.
	"seapost-other": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "shore": true, "hide": ["chunks: grass"], "warm": true,
		"cast_by": {"at": [4, 1], "hands": ["", "tools:stone_axe"], "active": 1}, "settings": {"pixel_scale": 4},
		"slow": 0.6, "frames_every": 90, "frames_ms": 0},
	"bottle-map": {"time": 0.42, "season": 1, "bag": true, "bottle_open": true, "read": "resources:treasure_map"},
	"shellfish-beach": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"], "warm": true,
		"shellfish": 40, "frames_every": 24, "frames_ms": 0},
	"shellfish-lake": {"time": 0.42, "season": 1, "weather": "clear", "place": "river", "hide": ["chunks: grass", "chunks: trees"], "warm": true,
		"shellfish": 40, "frames_every": 24, "frames_ms": 0},
	"shellfish-person": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "animals:pearl_necklace", "animals:pearl_ring"],
		"looks": {"build": "normal", "skin": 3, "hair": "ponytail", "hair_colour": 8, "eyes": 2, "face": "freckles"}},
	"shellfish-dig": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"], "warm": true,
		"shellfish": 40, "shellfish_dig": true},
	"shellfish-close": {"time": 0.42, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"], "warm": true,
		"shellfish": 40, "frames_every": 40, "frames_ms": 100},
	# Fish traps on the bottom of shallow water by the shore, turned different ways; grass hidden.
	"fish-trap": {"time": 0.42, "season": 1, "place": "lake", "hide": ["chunks: grass"], "warm": true,
		"put_wet": [["tools:fish_trap", 0], ["tools:fish_trap", 1], ["tools:fish_trap", 2]]},
	"fish-trap-beach": {"time": 0.42, "season": 1, "place": "beach", "hide": ["chunks: grass"], "warm": true,
		"put_wet": [["tools:fish_trap", 0], ["tools:fish_trap", 1], ["tools:fish_trap", 2]]},
	"fish-trap-side": {"time": 0.42, "season": 1, "place": "lake", "hide": ["chunks: grass"], "warm": true, "turn": 6,
		"put_wet": [["tools:fish_trap", 0], ["tools:fish_trap", 1], ["tools:fish_trap", 2]]},
	# Crayfish traps on the bottom of a lake a cell deep, turned different ways (a fish trap beside them to
	# compare), the live and boiled crayfish lying on the bank; at dusk; grass hidden.
	"crayfish-trap": {"time": 0.42, "season": 1, "place": "lake", "hide": ["chunks: grass"], "warm": true, "zoom": 2.0,
		"put_wet": [["tools:crayfish_trap", 0], ["tools:crayfish_trap", 1], ["tools:fish_trap", 0]]},
	"crayfish-items": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "zoom": 2.0,
		"drops": ["tools:crayfish", "tools:crayfish", "tools:boiled_crayfish", "tools:boiled_crayfish", "tools:crayfish_trap"]},
	"crayfish-trap-dusk": {"time": 0.8, "season": 1, "place": "lake", "hide": ["chunks: grass"], "warm": true, "zoom": 2.0,
		"put_wet": [["tools:crayfish_trap", 0], ["tools:crayfish_trap", 1], ["tools:crayfish_trap", 2]]},
	# A campfire in a calm and in a gale blowing east (its flames, sparks and smoke lean downwind).
	"fire-calm": {"time": 0.9, "season": 1, "moon": 0.0, "weather": "clear", "gust": 0.0, "wind": 0.0, "find": "meadow",
		"hide": ["chunks: grass"], "put_fire": [0.0, -3.0]},
	"fire-gale": {"time": 0.9, "season": 1, "moon": 0.0, "weather": "clear", "gust": 2.5, "wind": 0.0, "find": "meadow",
		"hide": ["chunks: grass"], "put_fire": [0.0, -3.0]},
	"bookcases": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:cupboard", [-4.0, -2.0]], ["tools:bookcase", [-2.0, -2.0]], ["tools:wide_bookcase", [0.5, -2.0]], ["tools:wall_shelf", [3.5, -2.0]]]},
	# Books of one's own (2г item 27): written books on the bookcases' lower shelves and the wall shelf, their spines
	# in their covers' colours, grass hidden; the bookcase's list; a book written by the player (its text, its map)
	# and another's book read; a blank book.
	"books": {"time": 0.42, "season": 1, "find": "meadow", "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"], "put": [["tools:bookcase", [-3.0, -2.0], {"books": [["plants:dye_red", "Рецепты"], ["", "Дорога к озеру"], ["plants:dye_blue", "Сказки"], ["plants:dye_green", "Травник"], ["plants:dye_yellow", "Дневник"]]}], ["tools:wide_bookcase", [-0.5, -2.0], {"books": [["plants:dye_black", "Карта"], ["plants:dye_white", "Стихи"], ["plants:dye_purple", "Летопись"], ["plants:dye_ochre", "Звери"], ["", "Огород"], ["plants:dye_pink", "Песни"], ["plants:dye_brown", "Охота"], ["plants:dye_grey", "Камни"], ["plants:dye_red", "Рыбы"], ["plants:dye_green", "Леса"], ["plants:dye_blue", "Море"]]}], ["tools:wall_shelf", [3.0, -2.0], {"books": [["plants:dye_green", "А"], ["plants:dye_red", "Б"]]}], ["tools:bookcase", [5.0, -2.0]]]},
	"books-shelf-window": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0], {"books": [["plants:dye_red", "Рецепты бабушки"], ["", "Дорога к озеру"], ["plants:dye_blue", "Сказки на ночь"]]}]], "bookcase_window": [["plants:dye_green", "Травник"], ["plants:dye_yellow", "Мой дневник"]]},
	"books-cover": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_red", "title": "Рыбный пирог", "body": "Взять две рыбы и муку.", "map": true}},
	"books-write": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_red", "title": "Рыбный пирог", "map": true, "tab": 1, "parts": [[0, "Randomboy", "Взять две рыбы и муку.\nПечь в печи до румяной корки.\n— Randomboy"], [7, "Мира", "А я кладу ещё лук. Лучший клёв у старой ивы (X 120 · Y -48).\n— Мира"]]}},
	"books-write-other": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_blue", "title": "Клад у реки", "author": "Мира", "by": 7, "map": true, "tab": 1, "parts": [[7, "Мира", "Если идти вдоль реки на юг, у кривой сосны свернуть к холму. Под тремя камнями закопан сундук."], [0, "Randomboy", "Был там: сундук пустой! Лето, день 3, 09:26, Ясно, 16°"]]}},
	"books-read": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_blue", "title": "Клад у реки", "author": "Мира", "by": 7, "map": true, "parts": [[7, "Мира", "Если идти вдоль реки на юг, у кривой сосны свернуть к холму. Под тремя камнями закопан сундук."], [9, "Лёва", "Был там: сундук пустой!"]]}},
	"books-read-text": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_blue", "title": "Клад у реки", "author": "Мира", "by": 7, "map": true, "tab": 1, "parts": [[7, "Мира", "Если идти вдоль реки на юг, у кривой сосны свернуть к холму. Под тремя камнями закопан сундук."], [9, "Лёва", "Был там: сундук пустой!"]]}},
	"books-draw-cover": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_red", "title": "Рыбный пирог", "body": "", "map": true, "draw": "plants:dye_green"}},
	"books-blank": {"time": 0.42, "season": 1, "find": "meadow", "book_window": {"cover": "plants:dye_green", "by": -1, "tab": 1}},
	# A guest book (2о item 2): the bookcase's list with its mark, the book open on «Текст» for its owner (the switch,
	# the crosses) and for a traveller on another's land (their own part to write).
	"guest-shelf": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0], {"books": [["plants:dye_red", "Рецепты бабушки"], ["plants:dye_green", "Гостевая книга", [[7, "Аня", "Здесь можно оставить пару слов о дороге."], [5, "Мира", "Шла к морю, ночевала у вашего костра. Спасибо!"], [9, "Тимур", "Медведь у реки на востоке, осторожно."], [0, "Randomboy", "Был тут проездом, отличная полка!"]]], ["plants:dye_blue", "Сказки на ночь"]], "guest": 2}]], "bookcase_window": []},
	"guest-owner": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0], {"books": [["plants:dye_red", "Рецепты бабушки"], ["plants:dye_green", "Гостевая книга", [[7, "Аня", "Здесь можно оставить пару слов о дороге."], [5, "Мира", "Шла к морю, ночевала у вашего костра. Спасибо!"], [9, "Тимур", "Медведь у реки на востоке, осторожно."], [0, "Randomboy", "Был тут проездом, отличная полка!"]]], ["plants:dye_blue", "Сказки на ночь"]], "guest": 2}]], "bookcase_window": [], "bookcase_read": 1},
	"guest-traveller": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0], {"books": [["plants:dye_red", "Рецепты бабушки"], ["plants:dye_green", "Гостевая книга", [[7, "Аня", "Здесь можно оставить пару слов о дороге."], [5, "Мира", "Шла к морю, ночевала у вашего костра. Спасибо!"], [9, "Тимур", "Медведь у реки на востоке, осторожно."], [0, "Randomboy", "Был тут проездом, отличная полка!"]]], ["plants:dye_blue", "Сказки на ночь"]], "guest": 2}]], "others_land": [0.0, -6.0], "bookcase_window": [], "bookcase_read": 1},
	"books-sample": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0]]], "bookcase_window": [], "bookcase_sample": 2},
	"books-sample-paper": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0]]], "bookcase_window": [], "bookcase_sample": 0},
	"books-sample-fir": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0]]], "bookcase_window": [], "bookcase_sample": 1},
	"books-sample-text": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:bookcase", [0.0, -2.0]]], "bookcase_window": [], "bookcase_sample": 0, "book_tab": 1},
	"ground-house-shelf": {"time": 0.42, "season": 1, "at": [70, -43], "hide": ["chunks: grass"],
		"hang": [["tools:wall_shelf", 68, -48], ["tools:wall_hide", 72, -48]]},
	# Seasonal crafts (backlog 2г item 6), grass hidden: carved pumpkin lanterns on an autumn meadow at night and by
	# day; floating lanterns on a lake on a summer night; a spruce wreath and a garland on a house's wall in winter.
	"pumpkin-lanterns-night": {"time": 0.93, "season": 2, "moon": 0.0, "weather": "clear", "find": "meadow", "warm": true,
		"hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["plants:pumpkin_lantern", [-2.0, -2.0]], ["plants:pumpkin_lantern", [2.0, -3.0]], ["plants:pumpkin_lantern", [1.0, 1.0]]]},
	"pumpkin-lanterns-day": {"time": 0.42, "season": 2, "weather": "clear", "find": "meadow", "warm": true,
		"hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"put": [["plants:pumpkin_lantern", [-2.0, -2.0]], ["plants:pumpkin_lantern", [2.0, -3.0]], ["plants:pumpkin_lantern", [1.0, 1.0]]]},
	"floating-lanterns-night": {"time": 0.9, "season": 1, "moon": 0.0, "weather": "clear", "place": "lake", "shore": true, "warm": true,
		"hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 0.1,
		"put_float": [["tools:floating_lantern", [0.0, 3.0]], ["tools:floating_lantern", [-3.0, 5.0]], ["tools:floating_lantern", [3.0, 6.0]],
			["tools:floating_lantern", [-1.0, 8.0]], ["tools:floating_lantern", [4.0, 2.0]]]},
	"floating-lanterns-dusk": {"time": 0.78, "season": 1, "weather": "clear", "place": "lake", "shore": true, "warm": true,
		"hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 0.1,
		"put_float": [["tools:floating_lantern", [0.0, 3.0]], ["tools:floating_lantern", [-3.0, 5.0]], ["tools:floating_lantern", [3.0, 6.0]]]},
	"winter-decor": {"time": 0.42, "season": 3, "snow": 0.8, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"forest": true, "cabin": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"hang_near": [["plants:spruce_wreath", -1, -3], ["plants:spruce_garland", 5, -3]]},
	"winter-decor-night": {"time": 0.93, "season": 3, "snow": 0.8, "weather": "clear", "moon": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"forest": true, "cabin": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4},
		"hang_near": [["plants:spruce_wreath", -1, -3], ["plants:spruce_garland", 5, -3]]},
	# The snowman (2026-11-23) on two by two cells in a snowy meadow, grass hidden, and the stages it melts in.
	"graves": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["core:grave", [-3.0, -5.0]], ["core:grave_stone_cross", [-1.0, -5.0]], ["core:grave_headstone", [1.0, -5.0]], ["core:grave_cairn", [3.0, -5.0]]]},
	"snowman": {"time": 0.42, "season": 3, "snow": 0.6, "find": "meadow", "hide": ["chunks: grass"], "put": [["plants:snowman", [-1.0, -3.0]]]},
	"snowman-melting": {"time": 0.42, "season": 3, "snow": 0.6, "find": "meadow", "hide": ["chunks: grass"], "put": [["plants:snowman", [-3.0, -3.0], 0.0],
		["plants:snowman", [3.0, -3.0], 0.3], ["plants:snowman", [3.0, 3.0], 0.55], ["plants:snowman", [-3.0, 3.0], 0.8]]},
	"snowman-melting-turn2": {"time": 0.42, "season": 3, "snow": 0.6, "find": "meadow", "hide": ["chunks: grass"], "turn": 2, "put": [["plants:snowman", [-3.0, -3.0], 0.0],
		["plants:snowman", [3.0, -3.0], 0.3], ["plants:snowman", [3.0, 3.0], 0.55], ["plants:snowman", [-3.0, 3.0], 0.8]]},
	"snowman-melting-turn4": {"time": 0.42, "season": 3, "snow": 0.6, "find": "meadow", "hide": ["chunks: grass"], "turn": 4, "put": [["plants:snowman", [-3.0, -3.0], 0.0],
		["plants:snowman", [3.0, -3.0], 0.3], ["plants:snowman", [3.0, 3.0], 0.55], ["plants:snowman", [-3.0, 3.0], 0.8]]},
	"snowman-melting-turn6": {"time": 0.42, "season": 3, "snow": 0.6, "find": "meadow", "hide": ["chunks: grass"], "turn": 6, "put": [["plants:snowman", [-3.0, -3.0], 0.0],
		["plants:snowman", [3.0, -3.0], 0.3], ["plants:snowman", [3.0, 3.0], 0.55], ["plants:snowman", [-3.0, 3.0], 0.8]]},
	"meadow": {"time": 0.42, "season": 1, "find": "meadow"},
	# «Realistic» shadows (Settings `shadows_all`): every plant casts its own; the same spots with plain shadows. The
	# grass casts from a fire or the torch only on «очень высокое» (user 2026-12-11), so the night ones ask for it.
	"shadows-all-meadow": {"time": 0.64, "season": 1, "weather": "clear", "find": "meadow", "shadows_all": true},
	"shadows-plain-meadow": {"time": 0.64, "season": 1, "weather": "clear", "find": "meadow"},
	"shadows-all-forest": {"time": 0.64, "season": 1, "weather": "clear", "forest": true, "shadows_all": true},
	"shadows-plain-forest": {"time": 0.64, "season": 1, "weather": "clear", "forest": true},
	"shadows-all-fire": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "find": "meadow", "put_fire": [-3.0, 0.0], "shadow_quality": 4},
	"shadows-plain-fire": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "find": "meadow", "put_fire": [-3.0, 0.0]},
	"shadows-all-torch": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "find": "meadow", "fire_shadows": 2,
		"hands": {"tool": "tools:torch", "facing": "s"}, "shadow_quality": 4},
	"shadows-plain-torch": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "find": "meadow", "fire_shadows": 2,
		"hands": {"tool": "tools:torch", "facing": "s"}},
	"shadows-all-noon": {"time": 0.47, "season": 1, "weather": "clear", "find": "meadow", "shadows_all": true},
	"shadows-plain-noon": {"time": 0.47, "season": 1, "weather": "clear", "find": "meadow"},
	"meadow-autumn": {"time": 0.42, "season": 2, "find": "meadow"},
	"meadow-winter": {"time": 0.42, "season": 3, "snow": 0.0, "find": "meadow"},
	"meadow-winter-snow": {"time": 0.42, "season": 3, "snow": 0.3, "find": "meadow"},
	"lawn-autumn": {"time": 0.42, "season": 2, "find": "lawn"},
	"lawn-winter": {"time": 0.42, "season": 3, "snow": 0.0, "find": "lawn"},
	"ears": {"time": 0.42, "season": 1, "find": "ears"},
	"lawn": {"time": 0.42, "season": 1, "find": "lawn"},
	# A flock of sparrows (the animals mod) about the player: on the ground, in the air
	# and in the crowns near.
	"birds": {"time": 0.42, "season": 1, "find": "ears", "birds": true},
	"birds-forest": {"time": 0.42, "season": 1, "forest": true, "birds": true},
	# One of every species that walks or flies in rows on a meadow, walking; every
	# swimmer in the water of a lake.
	"animals": {"time": 0.42, "season": 1, "find": "meadow", "zoo": "land"},
	# The animals' minds over them (F4): the same letters as the names over the people.
	"ai-debug": {"time": 0.42, "season": 1, "find": "meadow", "zoo": "land", "ai": true},
	# A trap with a carrot and a hare coming to it, another with a hare caught, a caught
	# hare in the hand.
	"trap": {"time": 0.42, "season": 1, "find": "meadow", "trap": true,
		"hands": {"tool": "tools:live_rabbit", "facing": "n", "stay": true}},
	"animals-water": {"time": 0.42, "season": 1, "place": "lake", "zoo": "water"},
	# Fish at four depths each in a lake, from just under the surface to the deepest.
	# A fish pond (backlog 2г item 18): a pit dug and filled bucket by bucket, roach, perch, tench and a pike let
	# out into it; the pit still empty with a full bucket in hand («Вылить воду»); a roach in hand over the pond
	# («Выпустить»). Summer noon, grass hidden.
	"fish-pond": {"time": 0.45, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "warm": true,
		"pond": [-3, 2, 7, 5, 2, true], "pond_fish": [["animals:roach", -1, 3.5], ["animals:roach", 0.5, 4], ["animals:roach", 1.5, 3.5],
		["animals:perch", 0, 5], ["animals:tench", -1.5, 4.5], ["animals:pike", 1, 5]], "settings": {"pixel_scale": 4}},
	"fish-pond-pit": {"time": 0.45, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "warm": true,
		"pond": [-2, -3, 5, 3, 2, false], "touch": true, "hands": {"tool": "tools:bucket_full", "facing": "n", "stay": true}},
	"fish-pond-release": {"time": 0.45, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "warm": true,
		"pond": [-2, -4, 5, 3, 2, true], "pond_fish": [["animals:roach", 0, -3], ["animals:perch", 1, -2]], "touch": true,
		"hands": {"tool": "animals:roach", "facing": "n", "stay": true}},
	# Water poured into what is dug (decision 214): a trench from a lake, the sea and a river, each with a pit at its
	# end, a bent one from a lake; summer noon, grass hidden.
	"dig-water-lake": {"time": 0.45, "season": 1, "weather": "clear", "place": "lake", "hide": ["chunks: grass"], "warm": true, "xray": false,
		"water_trench": {"len": 7, "depth": 2, "pit": 3, "high": 1}, "settings": {"pixel_scale": 4}},
	"dig-water-bend": {"time": 0.45, "season": 1, "weather": "clear", "place": "lake", "hide": ["chunks: grass"], "warm": true, "xray": false,
		"water_trench": {"len": 9, "depth": 1, "bend": 4, "pit": 3, "wide": 1}, "settings": {"pixel_scale": 4}},
	"dig-water-sea": {"time": 0.45, "season": 1, "weather": "clear", "place": "beach", "hide": ["chunks: grass"], "warm": true, "xray": false,
		"water_trench": {"len": 7, "depth": 2, "pit": 3, "sea": true}, "settings": {"pixel_scale": 4}},
	"dig-water-river": {"time": 0.45, "season": 1, "weather": "clear", "place": "river", "hide": ["chunks: grass", "chunks: trees"], "warm": true, "xray": false,
		"water_trench": {"len": 7, "depth": 2, "pit": 3, "high": 3}, "settings": {"pixel_scale": 4}},
	"fish-depths": {"time": 0.42, "season": 1, "place": "lake", "depths": ["animals:roach", "animals:pike", "animals:salmon",
		"animals:catfish"]},
	# The same in winter: the lake frozen, the fish under its ice not shown.
	"fish-ice": {"time": 0.45, "season": 3, "place": "lake", "depths": ["animals:roach", "animals:pike"]},
	# Winter fishing: the frozen lake with its fish faint under the ice, clear patches, an
	# open hole over a fish, a crusted one and a campfire on the ice thawing the frost.
	"ice-holes": {"time": 0.45, "season": 3, "place": "lake", "depths": ["animals:roach", "animals:pike"], "ice_holes": true},
	# Moss and mushrooms in the shade of a forest, and glowing mushrooms by night.
	"mushrooms": {"time": 0.42, "season": 1, "find": "plants:mushrooms"},
	"glow-day": {"time": 0.42, "season": 1, "find": "plants:glow_mushrooms"},
	"glow-night": {"time": 0.95, "season": 1, "moon": 0.0, "find": "plants:glow_mushrooms"},
	"glow-moon": {"time": 0.95, "season": 1, "moon": 1.0, "find": "plants:glow_mushrooms"},
	# The curiosities: a mimosa folding by the player in the savanna, giant puffballs on a
	# meadow, sundews glinting on a bog bank, evening primroses by day and open at night,
	# a fairy ring of mushrooms, the surf glowing on a summer night with the player
	# swimming, will-o'-the-wisps over a swamp.
	"curio-mimosa": {"time": 0.42, "season": 1, "at": [-1268, -364], "find": "plants:mimosa"},
	"curio-puffball": {"time": 0.42, "season": 1, "place": "meadow", "find": "plants:puffball", "shrooms": 1.0},
	# The day after a rain: some puffballs up, some still small, most not yet.
	"curio-puffball-growing": {"time": 0.42, "season": 1, "place": "meadow", "find": "plants:puffball", "shrooms": 0.6},
	"curio-puffball-dry": {"time": 0.42, "season": 1, "place": "meadow", "find": "plants:puffball"},
	"curio-sundew": {"time": 0.33, "season": 1, "place": "peat_bog", "find": "plants:sundew"},
	# On the same glowing night a lake's shore stays dark: the plankton is the sea's only.
	"plankton-lake": {"time": 0.95, "season": 1, "day": 5, "moon": 0.0, "place": "lake"},
	"curio-primrose": {"time": 0.42, "season": 1, "place": "meadow", "find": "plants:evening_primrose"},
	"curio-primrose-night": {"time": 0.95, "season": 1, "moon": 1.0, "place": "meadow", "find": "plants:evening_primrose"},
	# Herbal tea (plants/herbal_tea): wild thyme on the steppe, mint by the water.
	"herb-thyme": {"time": 0.42, "season": 1, "place": "forest_steppe", "find": "plants:thyme", "hud": false, "hide": ["player", "chunks: crowns", "chunks: crown shadows"]},
	"curio-ring": {"time": 0.42, "season": 1, "find": "ring"},
	# Fossils (materials/finds): an ammonite, a fossil bone and a leaf's imprint set down as decor.
	# Compost bins by a workbench, compost and rot lying in front; grass hidden.
	"compost": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "settings": {"pixel_scale": 4},
		"put": [["tools:workbench", [-3.0, -2.0]], ["plants:compost_bin", [0.0, -2.0]], ["plants:compost_bin", [2.0, -2.0]]],
		"drops": ["plants:compost", "plants:compost", "core:rot", "resources:seaweed"]},
	# Beds north of the player, wheat west and bare beds east, the north rows fertilised (heaps of compost); grass hidden.
	# A greenhouse over beds of wheat, carrots, peas and pumpkins, a patch of the same outside to the east; grass hidden.
	"greenhouse": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "settings": {"pixel_scale": 4},
		"greenhouse": 0.7},
	# In winter: the crops under glass alive (sown there in winter), the beds outside bare, no snow inside.
	"greenhouse-winter": {"time": 0.42, "season": 3, "find": "meadow", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "greenhouse": 0.6},
	"greenhouse-turned": {"time": 0.42, "season": 3, "find": "meadow", "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "turn": 1,
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "greenhouse": 0.6},
	# Three patches of dry beds south of the player, the middle of each watered by one swing: the wooden can (1 bed), the copper (3), the iron (5).
	"water-cans": {"time": 0.5, "season": 1, "weather": "clear", "place": "meadow", "hide": ["chunks: grass"], "warm": true, "settings": {"pixel_scale": 4},
		"water_cans": true, "hands": {"tool": "tools:iron_watering_can_full", "facing": "s", "stay": true}},
	"compost-beds": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "settings": {"pixel_scale": 4},
		"farm_fed": 0.3},
	"compost-side": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "warm": true, "settings": {"pixel_scale": 4}, "turn": 6,
		"put": [["tools:workbench", [-3.0, -2.0]], ["plants:compost_bin", [0.0, -2.0]], ["plants:compost_bin", [2.0, -2.0]]]},
	"quern": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:workbench", [-3.0, -2.0]], ["plants:quern", [0.0, -2.0]], ["tools:brine_tub", [2.0, -2.0]]]},
	"quern-close": {"time": 0.42, "season": 1, "find": "meadow", "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass", "player"], "put": [["tools:workbench", [-3.0, 0.0]], ["plants:quern", [0.0, 0.0]], ["tools:brine_tub", [2.0, 0.0]]]},
	"fossils-set": {"time": 0.42, "season": 1, "find": "meadow", "hud": false, "zoom": 3.0, "hide": ["chunks: grass", "player"], "put": [["materials:ammonite", [-2.0, 0.0]], ["materials:fossil_bone", [0.0, 0.0]], ["materials:leaf_fossil", [2.0, 0.0]]]},
	# The plankton's wake behind a swimmer on a glowing night, the way swum to the south-west.
	"plankton-wake": {"time": 0.95, "season": 1, "day": 5, "moon": 0.0, "place": "beach", "water": 2, "wake": [-0.6, 1.0]},
	"curio-surf": {"time": 0.95, "season": 1, "day": 5, "moon": 0.0, "place": "beach"},
	"curio-wake": {"time": 0.95, "season": 1, "day": 5, "moon": 0.0, "place": "beach", "water": 2},
	"curio-wisps": {"time": 0.95, "season": 1, "moon": 0.5, "place": "swamp", "find": "murk",
		"wisps": [[2.5, 0.6, -2.0], [-3.0, 0.8, -3.0], [4.0, 0.5, 1.0]]},
	# Ferns in the shade of a forest's edge, a field of clover on a meadow.
	"ferns": {"time": 0.42, "season": 1, "patch": "plants:fern"},
	"clover": {"time": 0.42, "season": 1, "patch": "plants:clover"},
	"sedge": {"time": 0.42, "season": 1, "place": "river", "patch": "plants:sedge"},
	"sedge-swamp": {"time": 0.42, "season": 1, "place": "swamp", "patch": "plants:sedge"},
	# The same in a strong wind, frames apart: every plant sways, not only the grass tufts.
	"ferns_wind": {"time": 0.42, "season": 1, "patch": "plants:fern", "gust": 1.8, "frames_every": 8, "frames_ms": 250},
	"clover_wind": {"time": 0.42, "season": 1, "patch": "plants:clover", "gust": 1.8, "frames_every": 8, "frames_ms": 250},
	# A walk through a tall meadow, west then south: the grass lies trodden along the
	# path, then stands up again (frames a second apart).
	"trample": {"time": 0.42, "season": 1, "find": "meadow", "tread": [[-1.0, 0.0, 30], [1.0, 0.0, 60], [0.0, 1.0, 30]],
		"frames_every": 10, "frames_ms": 1000},
	# Moss on stone, a few tops of it picked: the moss left has a ragged edge.
	# Grass pulled up for fibre in a winter meadow: the snow's edge round the patch.
	"winter-fiber": {"time": 0.42, "season": 3, "find": "meadow", "pick_fiber": true},
	"winter-fiber-early": {"time": 0.42, "season": 3, "find": "meadow", "pick_fiber": true, "snow": 0.5},
	"winter-meadow-early": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.5},
	# The first snow of winter in patches that grow with the cover (snow_cover), grass hidden.
	"snow-patches-10": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.1, "hide": ["chunks: grass"]},
	"snow-patches-20": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.2, "hide": ["chunks: grass"]},
	"snow-patches-30": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.3, "hide": ["chunks: grass"]},
	"snow-patches-45": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.45, "hide": ["chunks: grass"]},
	"snow-patches-60": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.6, "hide": ["chunks: grass"]},
	# Water freezing from the shore and in patches (ice_here in water.gdshader).
	"ice-forming-10": {"time": 0.42, "season": 3, "at": [1309, -161], "y": 21, "snow": 0.35, "hide": ["chunks: grass"]},
	"ice-forming-30": {"time": 0.42, "season": 3, "at": [1309, -161], "y": 21, "snow": 0.45, "hide": ["chunks: grass"]},
	"ice-forming-50": {"time": 0.42, "season": 3, "at": [1309, -161], "y": 21, "snow": 0.55, "hide": ["chunks: grass"]},
	"ice-forming-70": {"time": 0.42, "season": 3, "at": [1309, -161], "y": 21, "snow": 0.65, "hide": ["chunks: grass"]},
	"ice-lake-10": {"time": 0.42, "season": 3, "at": [992, -895], "y": 21, "snow": 0.35, "hide": ["chunks: grass"]},
	"ice-lake-30": {"time": 0.42, "season": 3, "at": [992, -895], "y": 21, "snow": 0.45, "hide": ["chunks: grass"]},
	"ice-lake-50": {"time": 0.42, "season": 3, "at": [992, -895], "y": 21, "snow": 0.55, "hide": ["chunks: grass"]},
	# Thin ice by the freezing's edge (WorldCells.thin_ice): the player on it, and fallen through.
	"thin-ice": {"time": 0.42, "season": 3, "weather": "clear", "at": [992, -895], "y": 21, "snow": 0.5, "thin_ice": "on", "hide": ["chunks: grass"]},
	"thin-ice-broken": {"time": 0.42, "season": 3, "weather": "clear", "at": [992, -895], "y": 21, "snow": 0.5, "thin_ice": "broken", "hide": ["chunks: grass"]},
	"thin-ice-river": {"time": 0.42, "season": 3, "weather": "clear", "at": [1309, -161], "y": 21, "snow": 0.5, "thin_ice": "on", "hide": ["chunks: grass"]},
	"ice-lake-70": {"time": 0.42, "season": 3, "at": [992, -895], "y": 21, "snow": 0.65, "hide": ["chunks: grass"]},
	"snow-patches-grass": {"time": 0.42, "season": 3, "find": "meadow", "snow": 0.25},
	"moss-picked": {"time": 0.42, "season": 1, "place": "mountain", "pick_moss": true, "hide": ["chunks: grass", "chunks: crowns", "chunks: crown shadows"]},
	# A patch of copper ore amid stone moss: the copper has a ragged edge, no moss on it.
	"copper-moss": {"time": 0.42, "season": 1, "place": "mountain", "copper_moss": true},
	"hidden": {"time": 0.42, "season": 1, "wall": true},
	# A trench four levels deep in a forest: the view is cut at the player's level.
	"ravine": {"time": 0.42, "season": 1, "forest": true, "trench": true},
	"pit": {"time": 0.42, "season": 1, "place": "canyon", "cut": -3},
	"pit-winter": {"time": 0.45, "season": 3, "place": "canyon", "cut": -3},
	"tracks-winter": {"time": 0.45, "season": 3, "walk": true},
	# Walking east over snow, a picture each frame (run with --fixed-fps 30 for the
	# game's pace): when each new print shows up behind the feet (tracks.gd), for a GIF.
	"tracks-step": {"time": 0.45, "season": 3, "weather": "clear", "hide": ["chunks: grass"],
		"stride_frames": 40},
	# The character walking in a direction, caught mid-stride.
	"walk-s": {"time": 0.42, "season": 1, "keys": [KEY_S]},
	"walk-e": {"time": 0.42, "season": 1, "keys": [KEY_D]},
	"walk-ne": {"time": 0.42, "season": 1, "keys": [KEY_D, KEY_W]},
	"walk-w": {"time": 0.42, "season": 1, "keys": [KEY_A]},
	"wade": {"time": 0.42, "season": 1, "water": 1},
	"swim": {"time": 0.42, "season": 1, "water": 2},
	"ice": {"time": 0.45, "season": 3, "water": 2},
	"raft": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:raft"},
	"boat": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat"},
	# Rowing the boat south: the rower's stroke and the oars swung in time.
	"boat-row": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat", "keys": [KEY_S], "key_frames": 50},
	# Paddling the raft east with its one oar, a stroke on each side by turns (frames 125 ms apart).
	"raft-paddle": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:raft", "keys": [KEY_D], "key_frames": 40, "frames_every": 16, "frames_ms": 125, "hide": ["chunks: grass"]},
	# Paddled out south, the jump button leaps off the raft into the water, the game at a quarter of its pace.
	"raft-jump": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:raft", "keys": [KEY_S], "key_frames": 90, "press": [KEY_SPACE], "slow": 0.6, "frames_every": 50, "frames_ms": 120, "hide": ["chunks: grass"]},
	# Rowing the boat south, then west: the waves spreading in a wedge behind it, the oars' rings and drops.
	"boat-wake": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat", "keys": [KEY_S], "key_frames": 60, "frames_every": 16, "frames_ms": 150, "hide": ["chunks: grass"]},
	# A jump in a puddle after rain: drops thrown out low to the sides, the game at half its pace.
	"puddle-jump": {"time": 0.42, "season": 1, "weather": "clear", "puddles": 1.0, "after_rain": 1.0, "puddle": true, "press": [KEY_SPACE], "slow": 0.25, "frames_every": 24, "frames_ms": 100, "hide": ["chunks: grass"]},
	# A boat and a raft carrying things (backlog 2к item 3): a sack at the bow; the bag open with the cargo beside it.
	# Shoot them with `--phone` at 2608x1200 too: its picture shows less than the lake's height, where the sack was culled.
	"boat-cargo": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat", "cargo": [["materials:planks", 10], ["resources:stone", 20], ["plants:flatbread", 3]], "hide": ["chunks: grass"]},
	"raft-cargo": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:raft", "cargo": [["resources:log", 4]], "hide": ["chunks: grass"]},
	"boat-cargo-bag": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat", "touch": true, "bag": true, "cargo": [["materials:planks", 10], ["resources:stone", 20], ["plants:flatbread", 3]]},
	"boat-row-e": {"time": 0.42, "season": 1, "place": "lake", "water": 2, "ride": "tools:boat", "keys": [KEY_D]},
	"grove": {"time": 0.42, "season": 1, "grove": true},
	"grove-autumn": {"time": 0.42, "season": 2, "grove": true},
	"grove-winter": {"time": 0.45, "season": 3, "grove": true},
	"grove-spring": {"time": 0.42, "season": 0, "grove": true},
	"grove-autumn-morning": {"time": 0.31, "season": 2, "grove": true},

	# One tree of every species in a row (with the plants of the shade under their crowns), a
	# bush of every type before them: the plants mod's bundles side by side, in summer and
	# in autumn, when the berries and the fruit are ripe.
	"orchard": {"time": 0.42, "season": 1, "orchard": true},
	# The crops sown from the wild plants' seeds, their four stages (places.sown_beds); shot at 1920x1080.
	"sown-beds": {"time": 0.42, "season": 1, "weather": "clear", "sown_beds": true, "hud": false, "settings": {"pixel_scale": 3}},
	# The crops of the bed beside each other, their four stages: turnip and carrot to compare, pumpkin, sunflower.
	"crop-beds": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:sunflower", "plants:peas"]},
	# The last morning of autumn (backlog 2и item 5): hoarfrost on the beds, the crops and the bare ground, and the
	# same without it; the ripe crops waiting out the winter under the snow (the crops are drawn with the grass: not hidden).
	"beds-frost": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:sunflower", "plants:peas"]},
	"beds-frost-off": {"time": 0.3, "season": 2, "weather": "clear", "hoar": 0.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:sunflower", "plants:peas"]},
	"beds-winter": {"time": 0.42, "season": 3, "snow": 0.5, "weather": "clear", "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:sunflower", "plants:peas"]},
	# The sown flowers in their seven colours (backlog 2г item 32, crossing), their four stages: yellow, white and red
	# from the wild, then orange, pink, violet and blue of crossing.
	"flower-beds": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:sown_flowers", "plants:sown_flowers_white", "plants:sown_flowers_red", "plants:sown_flowers_orange",
			"plants:sown_flowers_pink", "plants:sown_flowers_violet", "plants:sown_flowers_blue"]},
	# Giant crops (ideas 2г item 20): for turnip, carrot, pumpkin, peas and sunflower four ripe beds grown into a giant, the
	# same four as they are beside it (places.giant_beds).
	"giant-crops": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"giant_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:peas", "plants:sunflower"]},
	# The vegetables of backlog 2и item 9: potato, cabbage, onion and beet, their four stages, and their giants.
	"veg-beds": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"sown_beds": ["plants:potato", "plants:cabbage", "plants:onion", "plants:beet", "plants:turnip"]},
	"veg-wild-onion": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "place": "forest", "find": "plants:wild_onion", "settings": {"pixel_scale": 4}},
	"veg-wild-cabbage": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "place": "beach", "find": "plants:wild_cabbage", "settings": {"pixel_scale": 4}},
	"veg-wild-beet": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "place": "beach", "find": "plants:wild_beet", "settings": {"pixel_scale": 4}},
	"veg-giants": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"giant_beds": ["plants:potato", "plants:cabbage", "plants:onion", "plants:beet"]},
	# Weeds on beds (ideas 2г item 33): an empty bed, carrot, turnip, peas and pumpkin, rows of none, a sprout, a
	# rosette and grown weeds (places.weed_beds).
	"weed-beds": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "settings": {"pixel_scale": 4},
		"weed_beds": ["", "plants:carrot", "plants:turnip", "plants:peas", "plants:sunflower"]},
	"sown-beds-near": {"time": 0.42, "season": 1, "weather": "clear", "sown_beds": true, "hud": false, "pan": -12, "settings": {"pixel_scale": 4}},
	"orchard-autumn": {"time": 0.42, "season": 2, "orchard": true},
	"orchard-winter": {"time": 0.42, "season": 3, "orchard": true},
	"orchard-spring": {"time": 0.42, "season": 0, "orchard": true},
	# The orchard's west and east thirds, for more species than one shot holds, by season,
	# and by a low sun.
	"orchard-west": {"time": 0.42, "season": 1, "orchard": true, "pan": -55},
	"orchard-east": {"time": 0.42, "season": 1, "orchard": true, "pan": 55},
	"orchard-west-spring": {"time": 0.42, "season": 0, "orchard": true, "pan": -55},
	"orchard-east-spring": {"time": 0.42, "season": 0, "orchard": true, "pan": 55},
	"orchard-west-autumn": {"time": 0.42, "season": 2, "orchard": true, "pan": -55},
	"orchard-east-autumn": {"time": 0.42, "season": 2, "orchard": true, "pan": 55},
	"orchard-west-winter": {"time": 0.42, "season": 3, "orchard": true, "pan": -55},
	"orchard-east-winter": {"time": 0.42, "season": 3, "orchard": true, "pan": 55},
	"orchard-morning": {"time": 0.3, "season": 1, "orchard": true},
	"orchard-west-morning": {"time": 0.3, "season": 1, "orchard": true, "pan": -55},
	"orchard-east-morning": {"time": 0.3, "season": 1, "orchard": true, "pan": 55},
	# A clearing with an oak and a spruce, then the same after both are felled.
	"clearing": {"time": 0.42, "season": 1, "clearing": true},
	# Furniture dyed at a dye vat (queue 2г item 9): a row a dye, own colours first.
	"dyed-cloth": {"time": 0.45, "season": 1, "clearing": true, "clear_trees": [-12, -14, 12, 14], "weather": "clear", "hide": ["chunks: grass"], "put": [["tools:rug", [-5, -8]], ["tools:wooden_bed", [-2, -8]], ["tools:iron_bed", [1, -8]], ["tools:stone_bed", [4, -8]], ["tools:rug", [-5, -5], {"text": "plants:dye_red"}], ["tools:wooden_bed", [-2, -5], {"text": "plants:dye_red"}], ["tools:iron_bed", [1, -5], {"text": "plants:dye_red"}], ["tools:stone_bed", [4, -5], {"text": "plants:dye_red"}], ["tools:rug", [-5, -2], {"text": "plants:dye_blue"}], ["tools:wooden_bed", [-2, -2], {"text": "plants:dye_blue"}], ["tools:iron_bed", [1, -2], {"text": "plants:dye_blue"}], ["tools:stone_bed", [4, -2], {"text": "plants:dye_blue"}], ["tools:rug", [-5, 1], {"text": "plants:dye_green"}], ["tools:wooden_bed", [-2, 1], {"text": "plants:dye_green"}], ["tools:iron_bed", [1, 1], {"text": "plants:dye_green"}], ["tools:stone_bed", [4, 1], {"text": "plants:dye_green"}], ["tools:rug", [-5, 4], {"text": "plants:dye_yellow"}], ["tools:wooden_bed", [-2, 4], {"text": "plants:dye_yellow"}], ["tools:iron_bed", [1, 4], {"text": "plants:dye_yellow"}], ["tools:stone_bed", [4, 4], {"text": "plants:dye_yellow"}], ["tools:rug", [-5, 7], {"text": "plants:dye_black"}], ["tools:wooden_bed", [-2, 7], {"text": "plants:dye_black"}], ["tools:iron_bed", [1, 7], {"text": "plants:dye_black"}], ["tools:stone_bed", [4, 7], {"text": "plants:dye_black"}], ["tools:iron_chair", [7, -8]], ["tools:iron_chair", [7, -5], {"text": "plants:dye_red"}], ["tools:iron_chair", [7, -2], {"text": "plants:dye_blue"}], ["tools:iron_chair", [7, 1], {"text": "plants:dye_green"}], ["tools:iron_chair", [7, 4], {"text": "plants:dye_yellow"}], ["tools:iron_chair", [7, 7], {"text": "plants:dye_black"}]]},
	"dyed-wood": {"time": 0.45, "season": 1, "clearing": true, "clear_trees": [-12, -14, 12, 14], "weather": "clear", "hide": ["chunks: grass"], "put": [["tools:table", [-5, -8]], ["tools:wooden_chair", [-2, -8]], ["tools:stool", [1, -8]], ["tools:wooden_bench", [4, -8]], ["tools:table", [-5, -5], {"text": "plants:dye_red"}], ["tools:wooden_chair", [-2, -5], {"text": "plants:dye_red"}], ["tools:stool", [1, -5], {"text": "plants:dye_red"}], ["tools:wooden_bench", [4, -5], {"text": "plants:dye_red"}], ["tools:table", [-5, -2], {"text": "plants:dye_blue"}], ["tools:wooden_chair", [-2, -2], {"text": "plants:dye_blue"}], ["tools:stool", [1, -2], {"text": "plants:dye_blue"}], ["tools:wooden_bench", [4, -2], {"text": "plants:dye_blue"}], ["tools:table", [-5, 1], {"text": "plants:dye_green"}], ["tools:wooden_chair", [-2, 1], {"text": "plants:dye_green"}], ["tools:stool", [1, 1], {"text": "plants:dye_green"}], ["tools:wooden_bench", [4, 1], {"text": "plants:dye_green"}], ["tools:table", [-5, 4], {"text": "plants:dye_yellow"}], ["tools:wooden_chair", [-2, 4], {"text": "plants:dye_yellow"}], ["tools:stool", [1, 4], {"text": "plants:dye_yellow"}], ["tools:wooden_bench", [4, 4], {"text": "plants:dye_yellow"}], ["tools:table", [-5, 7], {"text": "plants:dye_black"}], ["tools:wooden_chair", [-2, 7], {"text": "plants:dye_black"}], ["tools:stool", [1, 7], {"text": "plants:dye_black"}], ["tools:wooden_bench", [4, 7], {"text": "plants:dye_black"}], ["tools:barrel", [7, -8]], ["tools:barrel", [7, -5], {"text": "plants:dye_red"}], ["tools:barrel", [7, -2], {"text": "plants:dye_blue"}], ["tools:barrel", [7, 1], {"text": "plants:dye_green"}], ["tools:barrel", [7, 4], {"text": "plants:dye_yellow"}], ["tools:barrel", [7, 7], {"text": "plants:dye_black"}]]},
	# The ore dyes, each beside the nearest other dye: blue-green and green, rust and ochre, slate and grey, silver and
	# white, gold and yellow, on cloth and wood.
	"dyed-ore": {"time": 0.45, "season": 1, "clearing": true, "clear_trees": [-12, -16, 12, 18], "weather": "clear", "hide": ["chunks: grass"], "hud": false, "put": [["tools:rug", [-5, -12], {"text": "plants:dye_teal"}], ["tools:wooden_bed", [-2, -12], {"text": "plants:dye_teal"}], ["tools:chest", [1, -12], {"text": "plants:dye_teal"}], ["tools:wooden_chair", [4, -12], {"text": "plants:dye_teal"}], ["tools:rug", [-5, -9], {"text": "plants:dye_green"}], ["tools:wooden_bed", [-2, -9], {"text": "plants:dye_green"}], ["tools:chest", [1, -9], {"text": "plants:dye_green"}], ["tools:wooden_chair", [4, -9], {"text": "plants:dye_green"}], ["tools:rug", [-5, -6], {"text": "plants:dye_rust"}], ["tools:wooden_bed", [-2, -6], {"text": "plants:dye_rust"}], ["tools:chest", [1, -6], {"text": "plants:dye_rust"}], ["tools:wooden_chair", [4, -6], {"text": "plants:dye_rust"}], ["tools:rug", [-5, -3], {"text": "plants:dye_ochre"}], ["tools:wooden_bed", [-2, -3], {"text": "plants:dye_ochre"}], ["tools:chest", [1, -3], {"text": "plants:dye_ochre"}], ["tools:wooden_chair", [4, -3], {"text": "plants:dye_ochre"}], ["tools:rug", [-5, 0], {"text": "plants:dye_slate"}], ["tools:wooden_bed", [-2, 0], {"text": "plants:dye_slate"}], ["tools:chest", [1, 0], {"text": "plants:dye_slate"}], ["tools:wooden_chair", [4, 0], {"text": "plants:dye_slate"}], ["tools:rug", [-5, 3], {"text": "plants:dye_grey"}], ["tools:wooden_bed", [-2, 3], {"text": "plants:dye_grey"}], ["tools:chest", [1, 3], {"text": "plants:dye_grey"}], ["tools:wooden_chair", [4, 3], {"text": "plants:dye_grey"}], ["tools:rug", [-5, 6], {"text": "plants:dye_silver"}], ["tools:wooden_bed", [-2, 6], {"text": "plants:dye_silver"}], ["tools:chest", [1, 6], {"text": "plants:dye_silver"}], ["tools:wooden_chair", [4, 6], {"text": "plants:dye_silver"}], ["tools:rug", [-5, 9], {"text": "plants:dye_white"}], ["tools:wooden_bed", [-2, 9], {"text": "plants:dye_white"}], ["tools:chest", [1, 9], {"text": "plants:dye_white"}], ["tools:wooden_chair", [4, 9], {"text": "plants:dye_white"}], ["tools:rug", [-5, 12], {"text": "plants:dye_gold"}], ["tools:wooden_bed", [-2, 12], {"text": "plants:dye_gold"}], ["tools:chest", [1, 12], {"text": "plants:dye_gold"}], ["tools:wooden_chair", [4, 12], {"text": "plants:dye_gold"}], ["tools:rug", [-5, 15], {"text": "plants:dye_yellow"}], ["tools:wooden_bed", [-2, 15], {"text": "plants:dye_yellow"}], ["tools:chest", [1, 15], {"text": "plants:dye_yellow"}], ["tools:wooden_chair", [4, 15], {"text": "plants:dye_yellow"}]]},
	"dyed-chests": {"time": 0.45, "season": 1, "clearing": true, "clear_trees": [-12, -14, 12, 14], "weather": "clear", "hide": ["chunks: grass"], "put": [["tools:cupboard", [-5, -10]], ["tools:chest", [-2, -10]], ["tools:bookcase", [1, -10]], ["tools:wide_cupboard", [4, -10]], ["tools:cupboard", [-5, -6], {"text": "plants:dye_red"}], ["tools:chest", [-2, -6], {"text": "plants:dye_red"}], ["tools:bookcase", [1, -6], {"text": "plants:dye_red"}], ["tools:wide_cupboard", [4, -6], {"text": "plants:dye_red"}], ["tools:cupboard", [-5, -2], {"text": "plants:dye_blue"}], ["tools:chest", [-2, -2], {"text": "plants:dye_blue"}], ["tools:bookcase", [1, -2], {"text": "plants:dye_blue"}], ["tools:wide_cupboard", [4, -2], {"text": "plants:dye_blue"}], ["tools:cupboard", [-5, 2], {"text": "plants:dye_green"}], ["tools:chest", [-2, 2], {"text": "plants:dye_green"}], ["tools:bookcase", [1, 2], {"text": "plants:dye_green"}], ["tools:wide_cupboard", [4, 2], {"text": "plants:dye_green"}], ["tools:cupboard", [-5, 6], {"text": "plants:dye_yellow"}], ["tools:chest", [-2, 6], {"text": "plants:dye_yellow"}], ["tools:bookcase", [1, 6], {"text": "plants:dye_yellow"}], ["tools:wide_cupboard", [4, 6], {"text": "plants:dye_yellow"}], ["tools:cupboard", [-5, 10], {"text": "plants:dye_black"}], ["tools:chest", [-2, 10], {"text": "plants:dye_black"}], ["tools:bookcase", [1, 10], {"text": "plants:dye_black"}], ["tools:wide_cupboard", [4, 10], {"text": "plants:dye_black"}]]},
	# The same trees with their feet against a bank a level higher, as by a river:
	# bark down to the ground, not a block of wood.
	"bank-trunks": {"time": 0.42, "season": 1, "clearing": true, "bank": true},
	# The player just behind the oak of the clearing and behind its spruce: the trunk
	# clears over them but for its foot, the crown round them, no silhouette there.
	"behind-trunk": {"time": 0.42, "season": 1, "clearing": true, "offset": Vector3(-3.5, 0.0, -2.0)},
	"behind-spruce": {"time": 0.42, "season": 1, "clearing": true, "offset": Vector3(3.5, 0.0, -2.0)},
	# The clearing's oak and spruce felled east (0) and west (4), 8 frames 0.2 s apart: a lying crown's light.
	"fall-shade-0": {"time": 0.42, "season": 1, "clearing": true, "fell_after": 8, "fall_way": 0, "hud": false, "hide": ["chunks: grass", "player"], "xray": false, "weather": "clear", "clouds": 0.0},
	"fall-shade-4": {"time": 0.42, "season": 1, "clearing": true, "fell_after": 8, "fall_way": 4, "hud": false, "hide": ["chunks: grass", "player"], "xray": false, "weather": "clear", "clouds": 0.0},
	"felled": {"time": 0.42, "season": 1, "clearing": true, "fell": true},
	# The oak and the spruce of the clearing by the full moon and by a low sun: the shape
	# of their shadows.
	"clearing-moon": {"time": 0.95, "season": 1, "moon": 1.0, "clearing": true},
	"clearing-low-sun": {"time": 0.3, "season": 1, "clearing": true},
	# Crowns of other shapes and their shadows by a low and a high sun: a lobed maple and
	# a pine on its tall trunk, a weeping willow and a poplar, a dead tree and a larch.
	"pine-low-sun": {"time": 0.3, "season": 1, "clearing": true, "trees": ["plants:maple", "plants:pine"]},
	"pine-noon": {"time": 0.5, "season": 1, "clearing": true, "trees": ["plants:maple", "plants:pine"]},
	"willow-low-sun": {"time": 0.3, "season": 1, "clearing": true, "trees": ["plants:willow", "plants:poplar"]},
	"deadwood-noon": {"time": 0.5, "season": 1, "clearing": true, "trees": ["plants:deadwood", "plants:larch"]},
	# One spruce on bare flat sand, clear sky, no sun rays, fog or interface, the sun low in
	# the east so its shaded side shows: its shape and light alone.
	"spruce-alone": {"time": 0.33, "season": 1, "specimen": ["plants:spruce"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	# A spruce, a fir and a larch side by side, the same way.
	"palm-alone": {"time": 0.33, "season": 1, "specimen": ["plants:palm"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"conifers-alone": {"time": 0.33, "season": 1, "specimen": ["plants:fir", "plants:spruce", "plants:larch"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"linden-alone": {"time": 0.33, "season": 1, "specimen": ["plants:linden"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"broad-alone": {"time": 0.33, "season": 1, "specimen": ["plants:oak", "plants:linden", "plants:birch"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"broad-alone-2": {"time": 0.33, "season": 1, "specimen": ["plants:maple", "plants:poplar", "plants:willow"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"broad-alone-3": {"time": 0.33, "season": 1, "specimen": ["plants:apple", "plants:rowan", "plants:cherry"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	# The same with all their fruit picked by hand.
	"broad-alone-3-picked": {"time": 0.33, "season": 1, "specimen": ["plants:apple", "plants:rowan", "plants:cherry"], "picked": true, "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	"broad-alone-4": {"time": 0.33, "season": 1, "specimen": ["plants:bird_cherry", "plants:pine", "plants:deadwood"], "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false},
	# A linden and a fir, a cherry and a larch, side by side on the clearing.
	"linden-fir": {"time": 0.42, "season": 1, "clearing": true, "trees": ["plants:linden", "plants:fir"]},
	"cherry-larch": {"time": 0.42, "season": 1, "clearing": true, "trees": ["plants:cherry", "plants:larch"]},
	"cherry-spring": {"time": 0.42, "season": 0, "clearing": true, "trees": ["plants:cherry", "plants:bird_cherry"]},
	# The petals falling off the blossoming crowns and lying under them (Effects.petals): in full
	# blossom and as it goes, frames 0.4 s apart; the grass hidden to see the ground.
	"petals-blossom": {"time": 0.42, "season": 0, "season_part": 0.45, "clearing": true, "trees": ["plants:cherry", "plants:bird_cherry", "plants:apple"], "weather": "clear", "wind": 0.0,
		"hide": ["chunks: grass"], "frames_every": 6, "frames_ms": 400},
	"petals-going": {"time": 0.42, "season": 0, "season_part": 0.58, "clearing": true, "trees": ["plants:cherry", "plants:bird_cherry", "plants:apple"], "weather": "clear", "wind": 0.0,
		"hide": ["chunks: grass"], "frames_every": 6, "frames_ms": 400},
	# North of the spruce by the full moon, its shadow falling toward the player.
	"spruce-moon": {"time": 0.85, "season": 1, "moon": 1.0, "clearing": true, "offset": Vector3(0.5, 0.0, -5.0)},
	# Gathering on the felled clearing with berry bushes: some things picked up and
	# berries picked; then the bag open on a touch screen and with a mouse.
	"gather": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true},
	# The window «Играть» of a pipe: whole on «Вживую», and folded into the strip of keys over the hotbar.
	# The keys' rows scrolled by their arrows; the keys dim while playing along with another.
	"music-live": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true, "music": {"tab": 0, "keys": [4, 7, 12, 16]}},
	"music-compact": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true,
		"music": {"tab": 0, "compact": true, "scroll": [[0, 3]], "keys": [6, 26]}},
	"music-joined": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true, "music": {"tab": 0, "compact": true, "joined": true}},
	# Its other tabs: the melodies, and the editor with a melody open, its rows scrolled down;
	# each also with a melody playing (its pause | stop, its name in the line under the window).
	"music-melodies": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true, "music": {"tab": 1}},
	"music-editor": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true, "music": {"tab": 2, "low": -4, "share": true}},
	"music-melodies-playing": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true,
		"music": {"tab": 1, "playing": [1, 20]}},
	"music-editor-playing": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true,
		"music": {"tab": 2, "low": -4, "share": true, "listen": 5}},
	"music-editor-saved": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "warm": true,
		"music": {"tab": 2, "low": -4, "share": true, "kept": true}},
	"bag": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true},
	# The bag's tab on the hotbar with a canvas backpack worn: 40 divisions of the same
	# width as the 16 of the bag alone («gather»), a longer tab.
	"gather-backpack": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"wear": "tools:canvas_backpack"},
	# «Бесплатные предметы» turned on: one of every thing of the game in a bag made wider for them.
	"bag-all": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "give_all": true},
	# «Поиск» over the bag pulled down: empty, then with words (other names dimmed).
	"bag-search": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "give_all": true, "bag_search": ""},
	"bag-search-words": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "give_all": true,
		"bag_search": "кам"},
	# Food going off: freshness strips under the cells, «Свежесть» of the stack chosen.
	"bag-food": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true, "food": true},
	# Quality: a dot of its grade on each cell, «Качество» of the axe chosen, its swings and swing by it.
	"bag-quality": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "quality": true},
	# Skills learned in the character window: levels, the way to the next, an axe's power in green.
	"bag-levels": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "hold": ["", "tools:stone_axe"],
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5, "cook": 1, "hunt": 2, "fish": 1, "swim": 3}},
	# Strength at level 5: the bag carries 70 kg, its weight meter longer, the bar of Strength among the skills.
	"bag-strong": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "fell": true, "gather": true,
		"skills": {"carry": 5, "endure": 2, "chop": 3}},
	# A skill's new level: gold edges, stars rising round the player, the notice in the corner.
	"level-up": {"time": 0.42, "season": 1, "clearing": true, "level_up": "chop"},
	# A stone axe made by a skilled hand (decision 164, 4А): its swings to spare shown on
	# the wear chip, "сделано умелой рукой: прочнее на N%" in its tip.
	"bag-skilled": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"give": "tools:stone_axe", "worn": -30},
	# The strips under the cells (what is left of tools, food, water, a light's fire; how full
	# bags are), a row of each kind at eight levels.
	"strips": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "strips": true},
	"bag-pc": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "bag": true},
	# Items of each kind in the bag (the drawing of their pictures, 2026-11 icon style).
	"bag-icons": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["resources:log", 6], ["resources:flint", 3], ["materials:copper_ore", 4], ["materials:iron_bar", 2],
			["materials:copper_bar", 2], ["tools:stone_axe", 1], ["tools:iron_sword", 1], ["plants:apple", 5],
			["plants:raspberry", 9], ["animals:raw_meat", 3], ["tools:linen_shirt", 1], ["tools:torch", 1],
			["animals:perch", 2], ["resources:fiber", 12], ["resources:stone", 14], ["tools:wooden_pickaxe", 1]]},
	# More of the redrawn items side by side: food, ores and metals, tools, clothes, finds.
	"bag-icons2": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["materials:gold_ore", 3], ["materials:steel_bar", 2], ["tools:copper_pickaxe", 1], ["tools:bronze_sword", 1],
			["plants:banana", 4], ["plants:carrot", 6], ["animals:salmon", 2], ["animals:roasted_meat", 3],
			["tools:fur_coat", 1], ["tools:high_boots", 1], ["tools:canvas_backpack", 1], ["plants:dye_blue", 2],
			["materials:amber", 1], ["materials:glass", 4], ["core:campfire", 1], ["tools:tooth_necklace", 1]]},
	# The things that are built and placed: stations, furniture, doors and windows, boats, signs.
	"bag-icons3": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["tools:chest", 1], ["tools:big_chest", 1], ["tools:barrel", 1], ["tools:workbench", 1],
			["tools:anvil", 1], ["tools:forge", 1], ["tools:kiln", 1], ["tools:bloomery", 1],
			["tools:loom", 1], ["tools:potters_wheel", 1], ["tools:door", 2], ["tools:window_2x2", 2],
			["tools:wooden_bed", 1], ["tools:table", 1], ["tools:boat", 1], ["tools:signpost", 1]]},
	# Bows and arrows, fishing, lights, water and the small tools.
	"bag-icons4": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["tools:wooden_bow", 1], ["tools:composite_bow", 1], ["tools:arrow", 12], ["tools:fishing_rod", 1],
			["tools:bait", 6], ["tools:lantern", 1], ["tools:tallow_candle", 3], ["tools:tar_torch", 2],
			["tools:waterskin_full", 1], ["tools:watering_can", 1], ["tools:trap", 1], ["tools:live_rabbit", 1],
			["tools:ice_auger", 1], ["tools:bone_needle", 1], ["tools:leather_sling", 1], ["tools:sling_stone", 9]]},
	# The needles: bone and the four metal ones, with the leather and cloth they sew.
	"bag-needles": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["tools:bone_needle", 1], ["tools:copper_needle", 1], ["tools:bronze_needle", 1], ["tools:iron_needle", 1],
			["tools:steel_needle", 1], ["materials:leather", 6], ["materials:cloth", 4], ["materials:iron_bar", 2]]},
	# Swords, boots and the vest drawn after the second reference sheet, the fence with its side section.
	"bag-icons5": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["tools:wooden_sword", 1], ["tools:stone_sword", 1], ["tools:copper_sword", 1], ["tools:bronze_sword", 1],
			["tools:iron_sword", 1], ["tools:steel_sword", 1], ["tools:fence", 4], ["tools:flint_knife", 1],
			["tools:high_boots", 1], ["tools:fur_boots", 1], ["tools:leather_vest", 1], ["tools:hood", 1],
			["tools:moccasins", 1], ["tools:stone_axe", 1], ["tools:copper_pickaxe", 1], ["tools:flint_spear", 1]]},
	# Axes shaped after the second reference sheet, boots in overlapping pairs, the other footwear.
	"bag-icons6": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["tools:stone_axe", 1], ["tools:copper_axe", 1], ["tools:bronze_axe", 1], ["tools:iron_axe", 1],
			["tools:steel_axe", 1], ["tools:high_boots", 1], ["tools:fur_boots", 1], ["tools:moccasins", 1],
			["tools:sandals", 1], ["tools:bast_shoes", 1], ["tools:iron_sword", 1], ["tools:fence", 4],
			["tools:leather_vest", 1], ["tools:hood", 1], ["tools:copper_pickaxe", 1], ["tools:flint_spear", 1]]},
	# The block items, each drawn as a small block from its material's tiles (ItemIcons.block_image).
	"bag-blocks": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": 0,
		"fill": [["resources:stone", 20], ["resources:dirt", 20], ["resources:sand", 20], ["resources:clay", 20],
			["resources:peat", 20], ["resources:snow", 20], ["resources:ice", 20], ["resources:salt", 20],
			["resources:crystal", 20], ["materials:planks", 20], ["materials:log_wall", 20], ["materials:wattle", 20],
			["materials:brick", 20], ["materials:cut_stone", 20], ["materials:gold_block", 20],
			["materials:silver_block", 20], ["materials:platinum_block", 20], ["resources:log", 6]]},
	# A canvas backpack worn (24 more slots, scrolled where they do not fit), a wicker bag
	# chosen in the bag: its wide button puts it on; then a tap on the backpack on the figure
	# takes it off (into the first free slot, with the things of its slots).
	"bag-gear": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"wear": "tools:canvas_backpack", "give": "tools:wicker_bag"},
	# A winter evening in fibre clothes, chilled and wet: the warmth bar low and blue with
	# the drop; and the bag open with them worn, one more cape chosen in the bag (its warmth).
	# Snowshoes on deep snow (the "Snowshoes" bundle), close up, from the south and turned.
	"snowshoes": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:snowshoes"], "settings": {"pixel_scale": 4}},
	"snowshoes-walk": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "keys": [KEY_D], "key_frames": 20,
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:snowshoes"], "settings": {"pixel_scale": 4}},
	"snowshoes-thin": {"time": 0.42, "season": 3, "snow": 0.6, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:snowshoes"], "settings": {"pixel_scale": 4}},
	"skates-glide": {"time": 0.45, "season": 3, "snow": 0.7, "weather": "clear", "at": [992, -895], "y": 21, "hide": ["chunks: grass"],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:skates"], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"walk": 1.0, "walk_way": [0, 1], "walk_stop": 40, "frames_every": 100, "frames_ms": 0, "settings": {"pixel_scale": 4}},
	# Carving on skates (Body._carve): sped up southwards, then pushed east and back north, the glide swings round
	# in arcs and the figure turns with it.
	"skates-carve": {"time": 0.45, "season": 3, "snow": 0.7, "weather": "clear", "at": [992, -895], "y": 21, "hide": ["chunks: grass"],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:skates"], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"walk": 1.0, "walk_way": [1, 0], "walk_turns": [[20, 0, 1], [45, -1, 0], [75, 0, -1]], "walk_stop": 105,
		"rink": [6, 6, 30, 26], "clear_trees": [-8, -8, 32, 28],
		"cam_hold": [11, 9], "frames_every": 150, "frames_ms": 0, "settings": {"pixel_scale": 2}},
	"skates-boots": {"time": 0.45, "season": 3, "snow": 0.7, "weather": "clear", "at": [992, -895], "y": 21, "hide": ["chunks: grass"],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"walk": 1.0, "walk_way": [0, 1], "walk_stop": 40, "frames_every": 100, "frames_ms": 0, "settings": {"pixel_scale": 4}},
	"skates-stand": {"time": 0.45, "season": 3, "snow": 0.7, "weather": "clear", "at": [992, -895], "y": 21, "hide": ["chunks: grass"],
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:iron_skates"], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"settings": {"pixel_scale": 4}},
	"skates-bag": {"time": 0.45, "season": 3, "bag": true, "slot": 0,
		"fill": [["tools:skates", 1], ["tools:iron_skates", 1], ["tools:snowshoes", 1]]},
	"snowshoes-bag": {"time": 0.45, "season": 3, "bag": true, "slot": 0,
		"fill": [["tools:snowshoes", 1], ["tools:fur_boots", 1], ["tools:moccasins", 1]]},
	# A tarred cloak in autumn rain (the "Tarred cloak" bundle), close up, standing and walking east;
	# its card in the bag beside a poncho and a fur coat.
	"tarred-cloak": {"time": 0.45, "season": 2, "weather": "rain", "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:tarred_cloak", "tools:leather_trousers", "tools:moccasins"], "settings": {"pixel_scale": 4}},
	"tarred-cloak-walk": {"time": 0.45, "season": 2, "weather": "rain", "find": "meadow", "hide": ["chunks: grass"], "keys": [KEY_D], "key_frames": 20,
		"wear": ["tools:tarred_cloak", "tools:leather_trousers", "tools:moccasins"], "settings": {"pixel_scale": 4}},
	"tarred-cloak-bag": {"time": 0.45, "season": 2, "bag": true, "slot": 0,
		"fill": [["tools:tarred_cloak", 1], ["animals:poncho", 1], ["tools:fur_coat", 1]]},
	# The "Treasures" bundle: the figure close up with a gold ring and an amber pendant, then with a silver ring and a
	# crystal pendant; gold and silver goblets on a table; the six things in the bag.
	"treasures-gold": {"warm": true, "time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "tools:moccasins", "tools:gold_ring", "tools:amber_pendant"], "settings": {"pixel_scale": 4}},
	"treasures-silver": {"warm": true, "time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "tools:moccasins", "tools:silver_ring", "tools:crystal_pendant"], "settings": {"pixel_scale": 4}},
	"treasures-circlet": {"warm": true, "time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "tools:moccasins", "tools:gold_circlet", "tools:gold_ring"], "settings": {"pixel_scale": 4}},
	"treasures-glow": {"warm": true, "time": 0.95, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "keys": [],
		"wear": ["tools:linen_shirt", "tools:linen_trousers", "tools:moccasins", "tools:crystal_pendant"]},
	"treasures-table": {"warm": true, "time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "put": [["tools:table", [-3.0, -2.0], {"top": ["tools:gold_goblet", "tools:silver_goblet", "tools:table_jug", "tools:gold_goblet"]}], ["tools:stone_table", [1.5, -2.0], {"top": ["tools:silver_goblet", "tools:table_candle", "tools:gold_goblet", "tools:silver_goblet"], "top_lit": 1}], ["tools:stool", [-3.5, 0.0]]]},
	"treasures-bag": {"time": 0.42, "season": 1, "bag": true, "slot": 0,
		"fill": [["tools:gold_ring", 1], ["tools:silver_ring", 1], ["tools:amber_pendant", 1], ["tools:crystal_pendant", 1], ["tools:gold_goblet", 1], ["tools:silver_goblet", 1], ["tools:gold_circlet", 1]]},
	# The straw hat in the sun (queue 2г item 7): a summer noon in the desert, the hat's wide
	# brim and ribbon.
	"straw-hat": {"time": 0.55, "season": 1, "weather": "clear", "place": "desert", "hide": ["chunks: grass"],
		"wear": ["tools:straw_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:sandals"], "face": "s", "settings": {"pixel_scale": 4}},
	# Wreaths and bouquets (queue 2г item 3): a wreath of wild flowers on the head, a vase of flowers fresh
	# on one table and gone over on the other, picked wild flowers and a bouquet on the ground.
	"bouquets": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"],
		"wear": ["plants:wild_wreath", "tools:linen_shirt", "tools:linen_trousers", "tools:sandals"], "face": "s", "zoom": 3.0,
		"put": [["tools:table", [-3.0, -2.5], {"top": ["tools:table_vase", "", "", "tools:table_vase"]}],
			["tools:table", [1.5, -2.5], {"top": ["tools:wilted_vase", "", "", "tools:wilted_vase"]}]],
		"drops": ["plants:wild_flowers", "plants:bouquet", "plants:wild_flowers", "plants:bouquet"]},
	# Autumn's mushrooms (Plants `autumn`, Clock.autumn_wave) in their pens of the test world's garden: in the middle of
	# autumn, at its start (the first, small), in summer (none); honey fungus by stumps: `stumps-g0-s2-r`.
	"ground-autumn-pens": {"time": 0.45, "season": 2, "season_part": 0.5, "weather": "clear", "at": [191, -11], "settings": {"pixel_scale": 4}},
	"ground-autumn-pens-early": {"time": 0.45, "season": 2, "season_part": 0.12, "weather": "clear", "at": [191, -11], "settings": {"pixel_scale": 4}},
	"ground-autumn-pens-summer": {"time": 0.45, "season": 1, "season_part": 0.5, "weather": "clear", "at": [191, -11], "settings": {"pixel_scale": 4}},
	"cold": {"time": 0.8, "season": 3, "clearing": true, "wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"],
		"chill": [22.0, 0.7]},
	# The state in the corner: thirsty, chilled, wet and out of breath (the drop and the
	# red bolt in the last column).
	"vitals": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "thirst": 15.0, "chill": [22.0, 0.7], "tired": true},
	# The quick «поесть, попить, поспать» on the tiles of the state (QuickNeeds): all three under 10,
	# red; the list a hold of «поесть» opens; food under 10, water and energy between 40 and 10.
	"quick-needs": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "close_bag": true,
		"fill": [["plants:raspberry", 12], ["plants:apple", 3], ["animals:roasted_meat", 2], ["tools:waterskin_full", 1], ["plants:dried_berries", 4]],
		"effects": {"satiety": 6.0, "water": 8.0, "energy": 5.0}},
	"quick-needs-list": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "close_bag": true,
		"fill": [["plants:raspberry", 12], ["plants:apple", 3], ["animals:roasted_meat", 2], ["tools:waterskin_full", 1], ["plants:dried_berries", 4]],
		"effects": {"satiety": 6.0, "water": 8.0, "energy": 5.0}, "quick_list": "satiety", "quick_list_lit": 1},
	"quick-needs-one": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "close_bag": true,
		"fill": [["plants:raspberry", 12], ["tools:waterskin_full", 1]], "effects": {"water": 25.0, "satiety": 5.0, "energy": 35.0}},
	# The list of tools a held hand opens (HandTools, backlog 2м item 9): the finger over the
	# axe (facing a tree), the hand holding the pickaxe.
	# A tap on a tree beyond the reach (TapWalk, backlog 2м item 7): the body walks to it round what is in the way and
	# chops it once near.
	"tap-walk": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"],
		"hands": {"tool": "tools:stone_axe", "facing": "s"}, "frames_every": 60, "frames_ms": 100, "acts": [[0, 0, "tap_far", -6, -18]]},
	"tap-walk-round": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"],
		"hands": {"tool": "tools:stone_axe", "facing": "s"}, "frames_every": 60, "frames_ms": 100,
		"offset": Vector3(0.0, 0.0, 5.0), "acts": [[0, 0, "wall", -12, -2, 2, -2, 3], [0, 0, "tap_far", -4, -18]]},
	# A tap on far ground walks onto it (the user's pick 1В).
	"tap-walk-ground": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"],
		"hands": {"tool": "tools:stone_axe", "facing": "s"}, "frames_every": 40, "frames_ms": 100, "acts": [[0, 0, "tap_ground", 6, 14]]},
	"hand-tools": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "close_bag": true,
		"fill": [["tools:stone_axe", 1], ["tools:iron_axe", 1], ["tools:copper_pickaxe", 1], ["tools:wooden_shovel", 1],
			["tools:fishing_rod", 1], ["tools:torch", 3], ["tools:pipe", 1], ["plants:raspberry", 12], ["tools:iron_sword", 1],
			["tools:flint_knife", 1], ["tools:composite_bow", 1], ["tools:arrow", 24], ["tools:leather_sling", 1]],
		"hands": {"tool": "tools:copper_pickaxe", "facing": "n"}, "hand_tools": 0, "list_lit": "tools:iron_sword"},
	"hand-tools-right": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "close_bag": true,
		"fill": [["tools:stone_axe", 1], ["tools:iron_axe", 1], ["tools:copper_pickaxe", 1], ["tools:wooden_shovel", 1],
			["tools:fishing_rod", 1], ["tools:torch", 3], ["tools:pipe", 1], ["plants:raspberry", 12]],
		"hands": {"tool": "tools:copper_pickaxe", "other": "tools:torch", "facing": "n"}, "hand_tools": 1, "settings": {"second_hand": true},
		"list_lit": "tools:iron_axe"},
	# The lists the slots of the figure open when held (WearList, HandTools): the body's, the bag's, a hand's.
	"slot-list-body": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:hood", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots", "tools:leather_bag"],
		"fill": [["tools:fur_coat", 1], ["animals:wool_sweater", 1], ["tools:tarred_cloak", 1]],
		"slot_list": "body", "list_lit": "tools:fur_coat"},
	"slot-list-back": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:hood", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots", "tools:leather_bag"],
		"fill": [["tools:canvas_backpack", 1], ["tools:wicker_bag", 1]], "slot_list": "back", "list_lit": "tools:canvas_backpack"},
	"slot-list-hand": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:hood", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots", "tools:leather_bag"],
		"fill": [["tools:iron_axe", 1], ["tools:copper_pickaxe", 1], ["tools:torch", 3], ["tools:iron_sword", 1],
			["tools:composite_bow", 1], ["tools:arrow", 24]],
		"hold": ["tools:iron_axe", ""], "slot_list": "hand0", "list_lit": "tools:iron_sword"},
	# A phone held upright: the left hand only and one more cell of the bag (Hud.one_hand);
	# with «Вторая рука в портрете» on, both hands and four cells.
	"hands-one": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true},
	"hands-two": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"second_hand": true}},
	# «Управление под левую руку»: the stick on the right, the jump and the action on the left.
	"left-handed": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"left_handed": true}},
	# The floating stick: held under a finger in its part of the screen, right-handed and left.
	"stick-floating": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"floating_stick": true}, "stick_touch": [0.14, 0.84], "tall": {"stick_touch": [0.32, 0.92]}},
	"stick-floating-left": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"floating_stick": true, "left_handed": true}, "stick_touch": [0.86, 0.84],
		"tall": {"stick_touch": [0.68, 0.92]}},
	# The fading interface (queue 2м item 8, HudFade): left alone, the buttons fade; the same view with it shown.
	"hud-faded": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"fade_hud": 2}, "faded": true},
	"hud-shown": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"fade_hud": 2}},
	"hud-aod": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true,
		"settings": {"fade_hud": 2}, "aod": true},
	"hud-aod-forest": {"time": 0.42, "season": 1, "forest": true, "touch": true, "settings": {"fade_hud": 2}, "aod": true},
	"hud-aod-home": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true,
		"settings": {"fade_hud": 2}, "aod": true},
	"hud-home": {"time": 0.42, "season": 1, "forest": true, "cabin": true, "cabin_front": -2, "house_beds": [6, -4], "touch": true,
		"settings": {"fade_hud": 2}},
	# A button's hint under a held finger on a touch screen (queue 2м item 6): the bag's tab, the level's
	# button and the build bar's height.
	"hold-tip-bag": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hold_tip": "hud:_bag_meter"},
	"hold-tip-level": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hold_tip": "hud:_level_label"},
	"hold-tip-build": {"time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "stroke": false, "touch": true,
		"hold_tip": "build:_height"},
	# The card of a thing a finger is held on (ThingMenu, decision 293): a chest's, a boat's, a campfire's.
	"hold-thing-chest": {"time": 0.36, "season": 1, "weather": "clear", "forest": true, "cabin": true, "touch": true, "settle": true,
		"hold_thing": ["tools:chest", 2, 0, {"items": [["resources:flint", 3], ["resources:branch", 8], ["resources:clay", 5]]}]},
	"hold-thing-boat": {"time": 0.36, "season": 1, "weather": "clear", "place": "lake", "touch": true, "settle": true,
		"hold_thing": ["tools:boat", 0, 0, {"items": [["resources:flint", 3]]}]},
	"hold-thing-fire": {"time": 0.36, "season": 1, "weather": "clear", "clearing": true, "touch": true, "settle": true,
		"hold_thing": ["core:campfire", 2, -1, {"fuel": 200.0}]},
	# The controls card (ControlsCard, queue 2ш item 5): on a phone, for the left hand, at the two larger sizes of the
	# interface, with two fingers turning the camera, and with a keyboard.
	"controls-card": {"time": 0.45, "season": 1, "touch": true, "controls_card": true},
	"controls-card-left": {"time": 0.45, "season": 1, "touch": true, "controls_card": true, "settings": {"left_handed": true}},
	"controls-card-size-3": {"time": 0.45, "season": 1, "touch": true, "controls_card": true, "ui_size": 3},
	"controls-card-size-4": {"time": 0.45, "season": 1, "touch": true, "controls_card": true, "ui_size": 4},
	"controls-card-fingers": {"time": 0.45, "season": 1, "touch": true, "controls_card": true, "settings": {"camera_gestures": true}},
	"controls-card-pc": {"time": 0.45, "season": 1, "controls_card": true},
	# Hardiness at level 6 (three more cells), a little hurt, with golden health after them.
	"vitals-hardy": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "skills": {"endure": 6}, "gold": [20.0, 117.0]},
	# The same with nothing hindering the body: the panel ends at the moon.
	"vitals-plain": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "thirst": 15.0},
	"bag-clothes": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "give": "tools:grass_cape"},
	# Out of sleep, awake in the day: the picture swims (CameraRig.sway, grade.gdshader).
	"sleepy": {"time": 0.42, "season": 1, "touch": true, "sleepy": true},
	# A glowing mushroom eaten: the picture swims harder, the colours split and run.
	"visions": {"time": 0.42, "season": 1, "touch": true, "visions": true},
	"visions-later": {"time": 0.42, "season": 1, "touch": true, "visions": true, "frames": 50},
	# Asleep at night by the spawn's campfire.
	"asleep": {"time": 0.92, "season": 1, "touch": true, "asleep": true},
	# The same by day: how the dream looks in bright light.
	"asleep-day": {"time": 0.42, "season": 1, "touch": true, "asleep": true},
	# A grass mat and a fur bedroll set down; the mat tapped: lying in it asleep, «zzZ» over the head.
	"bed": {"time": 0.42, "season": 1, "touch": true, "bed": ["tools:grass_mat", "tools:fur_bedroll"]},
	# A canvas and a hide tent set down on a meadow beside a mat and a bedroll, grass hidden; turned a quarter; lain in, in the rain.
	"tent": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"put": [["tools:tent", [3.0, -4.0]], ["tools:hide_tent", [7.0, -4.0]], ["tools:grass_mat", [-3.0, 1.0]], ["tools:fur_bedroll", [-3.0, -2.0]]]},
	"tent-turn": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "turn": 3,
		"put": [["tools:tent", [3.0, -4.0]], ["tools:hide_tent", [7.0, -4.0]], ["tools:grass_mat", [-3.0, 1.0]], ["tools:fur_bedroll", [-3.0, -2.0]]]},
	# Three players play a pipe, a drum and gusli on a meadow, little notes rising over each (Player.tunes); grass hidden.
	"music-notes": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"team": "band", "melody": "tools:pipe", "frames_every": 90, "frames_ms": 0},
	"tent-sleep": {"time": 0.42, "season": 1, "weather": "rain", "clearing": true, "warm": true, "settings": {"pixel_scale": 4}, "touch": true, "bed": ["tools:tent"]},
	"tent-sleep-hide": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "settings": {"pixel_scale": 4}, "touch": true, "bed": ["tools:hide_tent"]},
	# Weather vanes on a meadow, grass hidden; a westerly wind (the arrows point west), a storm ahead; what a vane tapped tells.
	"vane": {"time": 0.42, "season": 1, "weather": "partly_cloudy", "find": "meadow", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"wind": 0.0, "gust": 0.8, "ahead": [["storm", 0.3]], "weather_left": 0.2, "vane_toast": true,
		"put": [["tools:weather_vane", [3.0, -3.0]], ["tools:weather_vane", [-3.0, -2.0]]]},
	# Garden decor (tools/wind_chime, tools/sundial): a wind chime swung by a fresh wind and a sundial in the late
	# morning sun; grass hidden. `sundial-*` closer at three times of day (the shadow turns and lengthens);
	# `chime-swing` frames for a GIF of the tubes in a gale (run with --fixed-fps 30).
	"garden-decor": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 0.3, "gust": 0.8,
		"put": [["tools:wind_chime", [-2.0, -3.0]], ["tools:sundial", [1.0, -3.0]]], "find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"sundial-morning": {"time": 0.32, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "put": [["tools:sundial", [0.0, -1.0]]], "find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"sundial-noon": {"time": 0.5, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "sundial_toast": true,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "put": [["tools:sundial", [0.0, -1.0]]], "find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"sundial-evening": {"time": 0.68, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "put": [["tools:sundial", [0.0, -1.0]]], "find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"chime-swing": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "wind": 0.0, "gust": 0.7, "put": [["tools:wind_chime", [0.0, -1.0]]], "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"frames_every": 120, "frames_ms": 0},
	# Team banners (tools/banner): three banners blowing out with a fresh wind to the east, the workbench's plain one and
	# two painted; grass hidden. `banners-calm` drooping in still air, `banners-south` and `banners-west` blowing those ways, `banners-gale` stretched out flapping in a gale;
	# `banner-wave` frames for a GIF of a cloth waving in a breeze (run with --fixed-fps 30).
	"banners": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-4.0, -3.0], {"text": "plants:dye_white,plants:dye_red;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555"}],
			["tools:banner", [0.0, -4.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}], ["tools:banner", [4.0, -3.0], {"text": "plants:dye_red,plants:dye_black,plants:dye_white;222222222222222222222222222222252222222222222255222222822822555522222822228555552222222222555555222222225555555522222825558555552222228558555555222255555555555522255555555555552255555555555555"}]]},
	"banners-calm": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 0.0, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-4.0, -3.0], {"text": "plants:dye_white,plants:dye_red;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555"}],
			["tools:banner", [0.0, -4.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}], ["tools:banner", [4.0, -3.0], {"text": "plants:dye_red,plants:dye_black,plants:dye_white;222222222222222222222222222222252222222222222255222222822822555522222822228555552222222222555555222222225555555522222825558555552222228558555555222255555555555522255555555555552255555555555555"}]]},
	"banners-south": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 1.5708, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-4.0, -3.0], {"text": "plants:dye_white,plants:dye_red;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555"}],
			["tools:banner", [0.0, -4.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}], ["tools:banner", [4.0, -3.0], {"text": "plants:dye_red,plants:dye_black,plants:dye_white;222222222222222222222222222222252222222222222255222222822822555522222822228555552222222222555555222222225555555522222825558555552222228558555555222255555555555522255555555555552255555555555555"}]]},
	"banners-west": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 3.1416, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-4.0, -3.0], {"text": "plants:dye_white,plants:dye_red;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555"}],
			["tools:banner", [0.0, -4.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}], ["tools:banner", [4.0, -3.0], {"text": "plants:dye_red,plants:dye_black,plants:dye_white;222222222222222222222222222222252222222222222255222222822822555522222822228555552222222222555555222222225555555522222825558555552222228558555555222255555555555522255555555555552255555555555555"}]]},
	"banners-gale": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 1.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-4.0, -3.0], {"text": "plants:dye_white,plants:dye_red;222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555555"}],
			["tools:banner", [0.0, -4.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}], ["tools:banner", [4.0, -3.0], {"text": "plants:dye_red,plants:dye_black,plants:dye_white;222222222222222222222222222222252222222222222255222222822822555522222822228555552222222222555555222222225555555522222825558555552222228558555555222255555555555522255555555555552255555555555555"}]]},
	# `banner-sizes`: the great banner, the banner and two wall flags on a stone wall (one bare, as from the workbench) in
	# a breeze to the east; `banner-sizes-north` the wind blowing into the wall (the flags swing along it).
	"banner-sizes": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "wind": 0.0, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8], "blocks": [[2, -6, 4], [3, -6, 4], [4, -6, 4], [5, -6, 4], [6, -6, 4]],
		"put": [["tools:banner_large", [-5.0, -3.0], {"text": "plants:dye_green,plants:dye_white;333333333333333333333333333333333333333333333333222222222255552222222222222222225555555522222222222222255555555552222222222222255555555552222222222222255555555552222222222222255555555552222222222222255555555552222222222222225555555522222222222222222255552222222222222222222225522222222222222222222225522222222222222222222225522222222222333333333335533333333333333333333335533333333333"}], ["tools:banner", [-1.0, -3.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}],
			["tools:banner_small", [3.0, -5.0], {"turn": 0, "text": "plants:dye_yellow,plants:dye_black;222255222222222255222222222255222222555555555555555555555555222255222222222255222222222255222222"}], ["tools:banner_small", [5.0, -5.0], {"turn": 0}]]},
	"banner-sizes-north": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false, "settings": {"pixel_scale": 4}, "wind": -1.5708, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8], "blocks": [[2, -6, 4], [3, -6, 4], [4, -6, 4], [5, -6, 4], [6, -6, 4]],
		"put": [["tools:banner_large", [-5.0, -3.0], {"text": "plants:dye_green,plants:dye_white;333333333333333333333333333333333333333333333333222222222255552222222222222222225555555522222222222222255555555552222222222222255555555552222222222222255555555552222222222222255555555552222222222222255555555552222222222222225555555522222222222222222255552222222222222222222225522222222222222222222225522222222222222222222225522222222222333333333335533333333333333333333335533333333333"}], ["tools:banner", [-1.0, -3.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}],
			["tools:banner_small", [3.0, -5.0], {"turn": 0, "text": "plants:dye_yellow,plants:dye_black;222255222222222255222222222255222222555555555555555555555555222255222222222255222222222255222222"}], ["tools:banner_small", [5.0, -5.0], {"turn": 0}]]},
	# `banner-map`: a banner on the player's own land, marked on the minimap as a little flag in the land's colour.
	"banner-map": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"wind": 0.0, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8], "mine_land": [0.0, -3.0], "put": [["tools:banner", [-1.0, -3.0]]]},
	"banner-wave": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "wind": 0.0, "gust": 0.6, "find_margin": 7, "clear_trees": [-12, -12, 12, 8],
		"put": [["tools:banner", [-1.0, -1.0], {"text": "plants:dye_blue,plants:dye_yellow;222222222222222222222222222222222222222662222222222226255262222222222255552222222222655555562222222265555556222222222255552222222222262552622222222222266222222222222222222222222222222222222222"}]], "frames_every": 120, "frames_ms": 0},
	# Training (tools/training): straw targets with arrows and sling stones stuck in them and a straw dummy beside the
	# player; grass hidden. `training-turned`: the same seen from the east (turned targets).
	"training": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "put": [["tools:straw_target", [-4.0, -3.0], {"stuck": ["tools:arrow", "tools:arrow", "tools:arrow"]}],
		["tools:straw_target", [0.0, -3.0], {"stuck": ["tools:arrow", "tools:sling_stone", "tools:arrow", "tools:sling_stone", "tools:arrow", "tools:arrow"]}],
		["tools:straw_dummy", [3.0, -2.0]]],
		"find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"training-turned": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "turn": 2, "put": [["tools:straw_target", [-3.0, -3.0], {"stuck": ["tools:arrow", "tools:arrow", "tools:arrow"]}],
		["tools:straw_dummy", [2.0, -2.0]]],
		"find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	# Beds that water themselves: a ditch and a drip barrel (tools/drip_barrel) among crops not watered by hand; grass
	# hidden. `-phone` on a phone held upright.
	"irrigation": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 2}, "irrigation": 0.6, "find_margin": 14, "clear_trees": [-16, -16, 16, 8]},
	"irrigation-ditch": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["player"], "hud": false,
		"settings": {"pixel_scale": 4}, "irrigation": 0.6, "irrigation_off": [4, 7], "find_margin": 14, "clear_trees": [-16, -16, 16, 8]},
	"irrigation-barrel": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["player"], "hud": false,
		"settings": {"pixel_scale": 4}, "irrigation": 0.6, "irrigation_off": [-6, 7], "find_margin": 14, "clear_trees": [-16, -16, 16, 8]},
	"irrigation-close": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "put": [["tools:drip_barrel", [-1.0, -1.0], {"water": 0.8}], ["tools:rain_barrel", [2.0, -1.0], {"water": 0.8}],
		["tools:drip_barrel", [-1.0, 2.0]]],
		"find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	# The scarecrow (tools/scarecrow) among ripe beds of wheat and carrots; grass hidden. `-pumpkin` the look with a
	# pumpkin head; `-tall` on a phone held upright.
	"scarecrow": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hud": false,
		"settings": {"pixel_scale": 4}, "ripe_beds": [[-1, -7, 4, 4, "plants:grain"], [5, -7, 4, 4, "plants:carrot_seeds"]],
		"put": [["tools:scarecrow", [3.5, -5.5]]], "find_margin": 9, "clear_trees": [-14, -14, 14, 8]},
	"scarecrow-pumpkin": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass"], "hud": false,
		"settings": {"pixel_scale": 4}, "ripe_beds": [[-1, -7, 4, 4, "plants:grain"], [5, -7, 4, 4, "plants:carrot_seeds"]],
		"put": [["plants:pumpkin_scarecrow", [3.5, -5.5]]], "find_margin": 9, "clear_trees": [-14, -14, 14, 8]},
	"scarecrow-phone": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true,
		"ripe_beds": [[-1, -7, 4, 4, "plants:grain"], [5, -7, 4, 4, "plants:carrot_seeds"]],
		"put": [["tools:scarecrow", [3.5, -5.5]]], "find_margin": 9, "clear_trees": [-14, -14, 14, 8]},
	# Crows pecking a patch of carrots out of a scarecrow's reach, the wheat by the scarecrow left alone; `-tall` the
	# same on a phone held upright.
	"scarecrow-crows": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true,
		"ripe_beds": [[-10, -8, 4, 4, "plants:grain"], [4, -8, 4, 4, "plants:carrot_seeds"]],
		"put": [["tools:scarecrow", [-5.5, -6.5]]], "find_margin": 12, "clear_trees": [-16, -14, 16, 8],
		"beasts": [["animals:crow", 4.6, -4.3, "peck"], ["animals:crow", 6.4, -4.5, "peck"], ["animals:crow", 8.6, -6.0, "peck"], ["animals:crow", 5.5, -8.6, "peck"]]},
	"scarecrow-close": {"time": 0.42, "season": 1, "weather": "clear", "find": "lawn", "warm": true, "hide": ["chunks: grass", "player"], "hud": false,
		"settings": {"pixel_scale": 4}, "zoom": 3.0, "put": [["tools:scarecrow", [-2.0, -1.0]], ["plants:pumpkin_scarecrow", [2.0, -1.0]], ["tools:scarecrow", [-2.0, -6.0], {"turn": 1}]],
		"find_margin": 7, "clear_trees": [-12, -12, 12, 8]},
	"vane-turn": {"time": 0.42, "season": 1, "weather": "partly_cloudy", "find": "meadow", "warm": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "turn": 3,
		"wind": PI * 0.75, "gust": 0.3, "put": [["tools:weather_vane", [3.0, -3.0]], ["tools:weather_vane", [-3.0, -2.0]]]},
	# A kite (tools/kite) flown on a meadow, the wind blowing to the north-east: `kite-fly` frames for a GIF (run with
	# --fixed-fps 30): still air (it lies on the grass), a light breeze lifts it, a strong wind takes it high and
	# tugs it about, then the wind drops and it falls.
	"kite-fly": {"time": 0.42, "season": 1, "weather": "partly_cloudy", "find": "meadow", "warm": true, "hud": false,
		"settings": {"pixel_scale": 4}, "wind": -PI / 4, "gust": 0.0, "hands": {"tool": "tools:kite", "facing": "n", "launch": true},
		"frames_every": 660, "frames_ms": 0, "gusts": [[30, 0.45], [270, 1.5], [570, 0.0]]},
	"kite-breeze": {"time": 0.42, "season": 1, "weather": "partly_cloudy", "find": "meadow", "warm": true, "hud": false,
		"settings": {"pixel_scale": 4}, "wind": -PI / 4, "gust": 0.45, "hands": {"tool": "tools:kite", "facing": "n", "launch": true}},
	"kite-reeled": {"time": 0.42, "season": 1, "weather": "cloudy", "find": "meadow", "warm": true, "hud": true,
		"settings": {"pixel_scale": 4}, "wind": -PI / 4, "gust": 1.0, "hands": {"tool": "tools:kite", "facing": "s"}},
	"kite-strong": {"time": 0.42, "season": 1, "weather": "cloudy", "find": "meadow", "warm": true, "hud": true,
		"settings": {"pixel_scale": 4}, "wind": -PI / 4, "gust": 1.5, "hands": {"tool": "tools:kite", "facing": "n", "launch": true}},
	# The kite's shadow on the ground under it. One kite shot a run: the launch is a toggle, the next would put it away.
	"kite-shadow-bare": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hud": false, "hide": ["chunks: grass"],
		"settings": {"pixel_scale": 2}, "wind": -PI / 4, "gust": 1.5, "hands": {"tool": "tools:kite", "facing": "n", "launch": true}},
	"kite-shadow": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hud": false,
		"settings": {"pixel_scale": 2}, "wind": -PI / 4, "gust": 1.5, "hands": {"tool": "tools:kite", "facing": "n", "launch": true}},
	"kite-shadow-breeze": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "warm": true, "hud": false,
		"settings": {"pixel_scale": 2}, "wind": -PI / 4, "gust": 0.6, "hands": {"tool": "tools:kite", "facing": "n", "launch": true}},
	# The evening before a storm: a red sunset; beside it an ordinary one.
	"sunset-red": {"warm": true, "time": 0.73, "season": 1, "weather": "partly_cloudy", "clearing": true, "ahead": [["storm", 0.3]], "weather_left": 0.2},
	"sunset-plain": {"warm": true, "time": 0.73, "season": 1, "weather": "partly_cloudy", "clearing": true},
	# A campfire before rain: its smoke lies low; beside it one in fair weather.
	"smoke-low": {"warm": true, "time": 0.42, "season": 1, "weather": "cloudy", "by_fire": Vector3(1.2, 0.0, 1.6), "fuel": 1.0, "gust": 0.0,
		"hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "ahead": [["rain", 0.3]], "weather_left": 0.1},
	"smoke-plain": {"warm": true, "time": 0.42, "season": 1, "weather": "cloudy", "by_fire": Vector3(1.2, 0.0, 1.6), "fuel": 1.0, "gust": 0.0,
		"hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	# Thirsty, a full waterskin chosen in the bag (its water).
	"bag-water": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "thirst": 15.0,
		"give": "tools:waterskin_full"},
	# Hide clothes worn, a fur coat chosen in the bag (its warmth).
	"bag-furs": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"], "give": "tools:fur_coat"},
	# The tab «Персонаж»: the figure in fibre clothes, beads, a bracelet and a feather and looks of its own, a torch and an
	# axe in its hands, its short shadow to the north-west, the skills learned under it
	# (beside it on a wide screen); then a scythe held, the body's slot tapped (the panel
	# at the bottom: the cape, «Снять»); then a spear held, the figure turned to the east.
	"bag-person": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes", "tools:shell_beads", "tools:bracelet", "tools:hair_feather"], "hold": ["tools:torch", "tools:stone_axe"],
		"looks": {"build": "normal", "skin": 3, "hair": "ponytail", "hair_colour": 8, "eyes": 2, "face": "freckles"},
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5, "cook": 1, "hunt": 2, "fish": 1, "swim": 3}},
	# The tab «Персонаж»'s «Состояние»: roasted meat (golden health), thyme and mint teas, wet,
	# hungry, a campfire beside, warm clothes.
	"bag-person-state": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:stone_axe"],
		"effects": {"eat": ["animals:roasted_meat", "plants:thyme_tea", "plants:mint_tea"], "wet": 0.6, "satiety": 15.0, "fire": true},
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5, "cook": 1, "hunt": 2, "fish": 1, "swim": 3}},
	# The panel at the bottom telling of a skill tapped, then of a state, the tea's warmth (decision 311).
	"bag-person-skill": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:stone_axe"],
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5, "cook": 1, "hunt": 2, "fish": 1, "swim": 3}, "told": "skill:chop"},
	"bag-person-told": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"eat": ["animals:roasted_meat", "plants:thyme_tea", "plants:mint_tea"], "wet": 0.6, "satiety": 15.0, "fire": true},
		"told": "state:warm"},
	# Sitting by the campfire (backlog 2н item 3): wet and hungry, the state shows «by the fire ×2»
	# and golden health growing; "fireside" is the same without the bag, the figure sitting.
	"bag-person-fireside": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"wet": 0.8, "satiety": 15.0, "warmth": 25.0, "fire": true, "sit": true, "wait": 15000}},
	"fireside": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"wet": 0.8, "satiety": 15.0, "warmth": 25.0, "fire": true, "sit": true, "wait": 15000}},
	# A rested morning after a good night (backlog 2н item 4): the person tab's state shows
	# «-25%» with the time left; "rested" is the HUD with the rising sun by the bars.
	"bag-person-rested": {"time": 0.3, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"rested": 1150.0, "eat": ["plants:mint_tea"], "satiety": 35.0}},
	"rested": {"time": 0.3, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"rested": 1150.0, "wet": 0.5, "satiety": 35.0}},
	# A varied table (backlog 2н item 5): the person tab's state with a hearty table, with two
	# dishes of three; "table" is the HUD's steaming bowl by the bars; "bag-dish" a dish's card.
	"bag-person-table": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"dishes": ["animals:roasted_meat", "animals:jerky", "animals:smoked_meat"], "satiety": 70.0}},
	"bag-person-table-count": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"dishes": ["animals:roasted_meat", "animals:jerky"], "satiety": 70.0}},
	"table": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"dishes": ["animals:roasted_meat", "animals:jerky", "animals:smoked_meat"], "satiety": 70.0, "wet": 0.5}},
	# A cold (backlog 2н item 6): the person tab ill with a cold and half way to one (wet in the cold), the
	# HUD's icons by the bars for each; "sneeze" the figure sneezing, frames for a GIF, the icon over the head.
	"bag-person-ill-cold": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"ill": "core:cold", "satiety": 70.0}},
	"bag-person-ill-both": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"ill": ["core:cold", "core:upset_stomach"], "satiety": 70.0}},
	"bag-person-chilled": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"damp": 110.0, "wet": 0.8, "satiety": 70.0, "wait": 600}},
	"cold-bars": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"ill": "core:cold", "satiety": 70.0, "wet": 0.5}},
	"both-bars": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"ill": ["core:cold", "core:upset_stomach"], "satiety": 70.0}},
	"chilled-bars": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "hide": ["chunks: grass"], "bag": true, "slot": -1, "close_bag": true,
		"effects": {"damp": 110.0, "wet": 0.8, "satiety": 70.0, "wait": 600}},
	"sneeze": {"time": 0.42, "season": 1, "signs": "none", "hud": false, "hide": ["chunks: grass"], "gesture": "sneeze", "gesture_hold": true, "settings": {"pixel_scale": 4},
		"frames_every": 12, "frames_ms": 120},
	"bag-dish": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["animals:roasted_meat", 3], ["plants:raspberry", 4]], "slot": 0},
	# Ill (an upset stomach, Illnesses): the person tab's state, the HUD's mark by the bars,
	# and a stale apple's card warning of it beside the herbal tea that eases it.
	"bag-person-ill": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"ill": "core:upset_stomach", "satiety": 40.0},
	"ill-hud": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "ill": "core:upset_stomach", "satiety": 40.0},
	"bag-stale": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["plants:apple", 5], ["plants:thyme_tea", 2], ["plants:mint_tea", 1]], "slot": 0, "worn": 7000},
	"bag-tea-cures": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["plants:apple", 5], ["plants:thyme_tea", 2], ["plants:mint_tea", 1]], "slot": 1},
	# The same in winter, cold, thirsty, sleepy and overloaded, nothing eaten.
	"bag-person-cold": {"time": 0.8, "season": 3, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"effects": {"load": ["resources:stone", 40], "water": 10.0, "energy": 10.0, "warmth": 20.0, "stamina": 5.0}},
	# The tab «Персонаж» with nothing worn or held: the pictures of the empty slots and hands.
	"bag-person-empty": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": ""},
	"bag-person-body": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "body",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:stone_scythe"],
		"looks": {"build": "stocky", "skin": 6, "hair": "curls", "hair_colour": 0, "eyes": 0, "face": "beard"}},
	"bag-person-east": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:flint_spear"],
		"person_turn": 1, "looks": {"build": "thin", "skin": 1, "hair": "long", "hair_colour": 6, "eyes": 4, "face": "war_paint"}},
	# The interface «крупный» on a phone on its side: the tab scrolls in the room there is.
	"bag-person-large": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "ui_size": 3},
	# Herbalism (decision 212 part 3): its bar among the crafts on the «Character» tab, its card in the book, and the
	# medicines in the bag.
	"bag-person-herbal": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:stone_axe"],
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5, "cook": 3, "heal": 4, "hunt": 2, "fish": 1, "swim": 3}},
	"ui-book-herbalism": {"time": 0.45, "season": 1, "touch": true, "skills": {"heal": 3, "cook": 2},
		"book": {"seen": ["resources:fiber", "plants:moss", "plants:bandage", "plants:thyme", "plants:mint", "plants:fireweed", "plants:rosehip", "plants:puffball", "plants:nettle_leaves", "animals:fat", "campfire"],
		"events": ["skill"], "tab": "world", "card": ["guide", "@core:herbalism"]}},
	"bag-medicines": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true,
		"fill": [["plants:bandage", 4], ["plants:poultice", 2], ["plants:puffball_powder", 3], ["plants:nettle_salve", 2], ["plants:healing_balm", 1], ["plants:rosehip_tea", 2], ["plants:herbal_blend", 2], ["plants:thyme_tea", 2]], "slot": 4},
	"bag-pc-person": {"time": 0.42, "season": 1, "clearing": true, "bag": true, "slot": -1, "person": "",
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes"], "hold": ["", "tools:stone_axe"],
		"skills": {"gather": 4, "chop": 3, "dig": 6, "craft": 2, "build": 5}},
	"bag-worn": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"wear": "tools:canvas_backpack", "person": "back"},
	# «Выдать инструменты» pressed (Items.best_kit: the best tool of each class, a light,
	# the biggest bag put on at once), then the bag open.
	"bag-kit": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "kit": true},
	# A chest chosen in the bag: its wide button sets it down.
	"bag-put": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"give": "tools:chest"},
	# An axe and a bow held (no arrows: the bow shows inactive and adds nothing to the
	# skills), a leather sling chosen: what it shoots, none in the bag.
	"bag-skills": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "kit": true,
		"hold": ["tools:stone_axe", "tools:wooden_bow"]},
	# A worn tool chosen: the spanner by its name.
	"bag-repair": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "kit": true, "slot": 6, "worn": 40},
	# The same with nothing chosen: the panel at the bottom as tall.
	"bag-none": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "kit": true, "slot": -1},
	# A torch chosen in the bag: «взять | поставить» joined.
	"bag-light": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"give": "tools:torch"},
	# A bush dug up chosen in the bag: its wide button plants it.
	"bag-plant": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"give": "plants:raspberry_bush"},
	# The same bag with only the food lit and the chosen stack about to be destroyed.
	"bag-destroy": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "gather": true, "touch": true, "bag": true,
		"kind": "food", "slot": 0, "destroy": true},
	# Working by the spawn: the tools lying by the chest, a stone floor painted with the
	# 3x3 brush, a pit dug with the shovel and berries knocked off a bush with the sword
	# lying about, the cursor frame on what the action button digs next.
	"work": {"time": 0.42, "season": 1, "touch": true, "work": true},
	# The hint by the mouse pointer of what each button and the action key do (PointerWords): a tree too far, the
	# grass beside the player (an axe can't dig it), an apple and a drum in the hands.
	"pointer-hint-far": {"time": 0.42, "season": 1, "clearing": true, "hold": ["", "tools:stone_axe"], "settle": true, "pointer": [800, 480]},
	"pointer-hint-grass": {"time": 0.42, "season": 1, "clearing": true, "hold": ["", "tools:stone_axe"], "settle": true, "pointer": [905, 548]},
	"pointer-hint-things": {"time": 0.42, "season": 1, "clearing": true, "hold": ["plants:apple", "tools:drum"], "settle": true, "pointer": [905, 548]},
	"work-pc": {"time": 0.42, "season": 1, "work": true},
	# What the hands hold, by the spawn: an axe in the left hand chopping facing east, the
	# same standing facing us with a stone block in the right hand, a shovel winding up
	# to dig facing south-east, a sword striking facing west.
	"hands-chop": {"time": 0.42, "season": 1, "hands": {"tool": "tools:stone_axe", "facing": "e", "work": "chop", "strike": true}},
	"hands-front": {"time": 0.42, "season": 1, "hands": {"tool": "tools:stone_axe", "facing": "s", "right": true}},
	"hands-dig": {"time": 0.42, "season": 1, "hands": {"tool": "tools:wooden_shovel", "facing": "se", "work": "dig"}},
	"hands-slash": {"time": 0.42, "season": 1, "hands": {"tool": "tools:wooden_sword", "facing": "w", "work": "slash", "strike": true}},
	# A sword carried facing south-east and north-west: up against the shoulder.
	"hands-sword": {"time": 0.42, "season": 1, "hands": {"tool": "tools:wooden_sword", "facing": "se", "right": false}},
	"hands-sword-nw": {"time": 0.42, "season": 1, "hands": {"tool": "tools:wooden_sword", "facing": "nw"}},
	# Bits of a trunk chopped flying off it.
	# A tree struck with the axe (TreeHits): its crown shudders and leaves fall, frame by
	# frame at a quarter of the game's pace (a frame per 40 ms of the game); an oak in summer and in autumn, a spruce.
	# A tree struck four times (chips fly toward the axe) and felled west, across the view: the dust (snow in
	# winter) it raises as it lands, the leaves off its crown, the chips round the stump fresh and a day and two later.
	"fell-dust": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true},
		"fell_chop": 4, "slow": 0.25, "fell_frames": 70, "fell_ms": 160, "hud": false, "xray": false},
	"fell-dust-winter": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true},
		"fell_chop": 4, "slow": 0.25, "fell_frames": 70, "fell_ms": 160, "hud": false, "xray": false},
	# Work in a group (Crew): Боря fells a tree, the player beside it with an axe sees the action
	# button lilac, «Рубить»; then helps him, the button pressed down, both swinging ×2.2 as fast.
	"crew": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "touch": true, "warm": true,
		"hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true}, "crew": {"helping": false}},
	"crew-helping": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "touch": true, "warm": true,
		"hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true}, "crew": {"helping": true},
		"frames_every": 45, "frames_ms": 0},
	# The miner's sense (OreSense): digging into a wall with ore hidden in it, every strike glinting.
	"ore-sense": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hands": {"tool": "tools:copper_pickaxe", "facing": "n"},
		"ore_sense": {"level": 9, "strikes": 3}, "slow": 1.0, "frames_every": 150, "frames_ms": 0, "settings": {"pixel_scale": 4}},
	"chop-tree": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true},
		"chop_tree": -1, "slow": 0.25, "frames_every": 80, "frames_ms": 160},
	"chop-tree-autumn": {"time": 0.42, "season": 2, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true},
		"chop_tree": -1, "slow": 0.25, "frames_every": 80, "frames_ms": 160},
	# Snow off the crowns (CrownSnow): under the axe (a spruce, a broadleaf), in a strong gust in a
	# forest, brushed past walking in under a crown.
	"snow-chop-spruce": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true},
		"chop_tree": 1, "slow": 0.25, "frames_every": 40, "frames_ms": 160},
	"snow-chop-tree": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true},
		"chop_tree": -1, "slow": 0.25, "frames_every": 40, "frames_ms": 160},
	"snow-gust": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "clearing": true, "gust": 2.0, "wind": PI / 4,
		"hide": ["chunks: grass"], "frames_every": 40, "frames_ms": 150},
	"snow-brush": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "clear", "clearing": true, "brush_walk": 120, "brush_steps": 70},
	# Shaking a tree with bare hands (backlog 2г.2): an apple tree in late summer drops its apples, an oak in
	# summer a wasp nest (its chance made certain) whose swarm whirls out at the player; grass hidden.
	"shake-apple": {"time": 0.42, "season": 1, "season_part": 0.9, "weather": "clear", "clearing": true, "trees": ["plants:apple", "plants:spruce"],
		"shake_tree": -1, "slow": 0.5, "frames_every": 50, "frames_ms": 60, "hud": false, "settings": {"pixel_scale": 4}},
	"shake-nest": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "trees": ["plants:oak", "plants:spruce"],
		"shake_tree": -1, "nest": true, "slow": 0.5, "frames_every": 80, "frames_ms": 100, "hud": false, "settings": {"pixel_scale": 4}},
	"chop-spruce": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true},
		"chop_tree": 1, "slow": 0.25, "frames_every": 80, "frames_ms": 160},
	# An animal struck with the sword (Creatures.flinch): it flinches as the blade meets it,
	# frame by frame at an eighth of the game's pace (a frame per 20 ms of the game); a deer,
	# a boar.
	"strike-deer": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:deer", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	"strike-boar": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:boar", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	"strike-bear": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:bear", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	"strike-fox": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:fox", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	"strike-hare": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:rabbit", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	"strike-grouse": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:grouse", "slow": 0.125, "frames_every": 40, "frames_ms": 160},
	# Tufts of fur off a boar and a hare, feathers off a grouse, struck with the sword
	# (Effects.tufts): drifting down, frame by frame at a quarter of the game's pace.
	"tufts-boar": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"}, "hide": ["chunks: grass"],
		"strike_animal": "animals:boar", "slow": 0.25, "frames_every": 60, "frames_ms": 160},
	"tufts-hare": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"}, "hide": ["chunks: grass"],
		"strike_animal": "animals:rabbit", "slow": 0.25, "frames_every": 60, "frames_ms": 160},
	"tufts-grouse": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"}, "hide": ["chunks: grass"],
		"strike_animal": "animals:grouse", "slow": 0.25, "frames_every": 80, "frames_ms": 160},
	# A boar killed with the sword (`kill`: one blow is enough): it flashes red and falls as
	# the blade meets it, and lies on its last frame of death (Creatures.show_bodies), at the
	# game's pace.
	"kill-boar": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:boar", "kill": true, "frames_every": 20, "frames_ms": 100},
	"kill-deer": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:deer", "kill": true, "frames_every": 20, "frames_ms": 100},
	"kill-bear": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:bear", "kill": true, "frames_every": 20, "frames_ms": 100},
	"kill-fox": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:fox", "kill": true, "frames_every": 20, "frames_ms": 100},
	"kill-hare": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:rabbit", "kill": true, "frames_every": 20, "frames_ms": 100},
	"kill-grouse": {"time": 0.42, "season": 1, "weather": "clear", "hands": {"tool": "tools:wooden_sword", "facing": "w"},
		"strike_animal": "animals:grouse", "kill": true, "frames_every": 20, "frames_ms": 100},
	# The boar (tools/art/animals/beasts.py) in the world: a row for
	# the side, the front and the back, each standing, galloping, leaping, flinching, dead.
	"boar-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:boar", 0, 0.0, 0, Vector2(-6.0, 2.0)], ["animals:boar", 27, 0.0, 0, Vector2(-3.0, 2.0)], ["animals:boar", 17, 0.0, 0, Vector2(0.0, 2.0)],
			["animals:boar", 33, 0.0, 0, Vector2(3.0, 2.0)], ["animals:boar", 39, 0.0, 0, Vector2(6.0, 2.0)], ["animals:boar", 0, 0.0, 1, Vector2(-6.0, 4.6)],
			["animals:boar", 27, 0.0, 1, Vector2(-3.0, 4.6)], ["animals:boar", 17, 0.0, 1, Vector2(0.0, 4.6)], ["animals:boar", 33, 0.0, 1, Vector2(3.0, 4.6)],
			["animals:boar", 39, 0.0, 1, Vector2(6.0, 4.6)], ["animals:boar", 0, 0.0, 2, Vector2(-6.0, 7.2)], ["animals:boar", 27, 0.0, 2, Vector2(-3.0, 7.2)],
			["animals:boar", 17, 0.0, 2, Vector2(0.0, 7.2)], ["animals:boar", 33, 0.0, 2, Vector2(3.0, 7.2)], ["animals:boar", 39, 0.0, 2, Vector2(6.0, 7.2)]]},
	# The bear (tools/art/animals/beasts.py): a row for the side,
	# the front and the back, each standing, walking, striking, running, dead.
	"bear-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-8.0, 2.4)], ["animals:bear", 2, 0.0, 0, Vector2(-4.0, 2.4)], ["animals:bear", 15, 0.0, 0, Vector2(0.0, 2.4)],
			["animals:bear", 28, 0.0, 0, Vector2(4.0, 2.4)], ["animals:bear", 39, 0.0, 0, Vector2(8.0, 2.4)], ["animals:bear", 0, 0.0, 1, Vector2(-8.0, 5.2)],
			["animals:bear", 2, 0.0, 1, Vector2(-4.0, 5.2)], ["animals:bear", 15, 0.0, 1, Vector2(0.0, 5.2)], ["animals:bear", 28, 0.0, 1, Vector2(4.0, 5.2)],
			["animals:bear", 39, 0.0, 1, Vector2(8.0, 5.2)], ["animals:bear", 0, 0.0, 2, Vector2(-8.0, 8.0)], ["animals:bear", 2, 0.0, 2, Vector2(-4.0, 8.0)],
			["animals:bear", 15, 0.0, 2, Vector2(0.0, 8.0)], ["animals:bear", 28, 0.0, 2, Vector2(4.0, 8.0)], ["animals:bear", 39, 0.0, 2, Vector2(8.0, 8.0)]]},
	# The fox (tools/art/animals/beasts.py): a row for the side, the
	# front and the back, each standing, stepping, galloping, flinching, dead.
	"fox-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:fox", 0, 0.0, 0, Vector2(-5.0, 2.0)], ["animals:fox", 2, 0.0, 0, Vector2(-2.5, 2.0)], ["animals:fox", 22, 0.0, 0, Vector2(0.0, 2.0)],
			["animals:fox", 27, 0.0, 0, Vector2(2.5, 2.0)], ["animals:fox", 33, 0.0, 0, Vector2(5.0, 2.0)], ["animals:fox", 0, 0.0, 1, Vector2(-5.0, 4.2)],
			["animals:fox", 2, 0.0, 1, Vector2(-2.5, 4.2)], ["animals:fox", 22, 0.0, 1, Vector2(0.0, 4.2)], ["animals:fox", 27, 0.0, 1, Vector2(2.5, 4.2)],
			["animals:fox", 33, 0.0, 1, Vector2(5.0, 4.2)], ["animals:fox", 0, 0.0, 2, Vector2(-5.0, 6.4)], ["animals:fox", 2, 0.0, 2, Vector2(-2.5, 6.4)],
			["animals:fox", 22, 0.0, 2, Vector2(0.0, 6.4)], ["animals:fox", 27, 0.0, 2, Vector2(2.5, 6.4)], ["animals:fox", 33, 0.0, 2, Vector2(5.0, 6.4)]]},
	# The hare (tools/art/animals/beasts.py): a row for the side, the
	# front and the back, each sitting, hopping, leaping, flinching, dead.
	"hare-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:rabbit", 0, 0.0, 0, Vector2(-4.0, 2.0)], ["animals:rabbit", 2, 0.0, 0, Vector2(-2.0, 2.0)], ["animals:rabbit", 22, 0.0, 0, Vector2(0.0, 2.0)],
			["animals:rabbit", 27, 0.0, 0, Vector2(2.0, 2.0)], ["animals:rabbit", 33, 0.0, 0, Vector2(4.0, 2.0)], ["animals:rabbit", 0, 0.0, 1, Vector2(-4.0, 4.2)],
			["animals:rabbit", 2, 0.0, 1, Vector2(-2.0, 4.2)], ["animals:rabbit", 22, 0.0, 1, Vector2(0.0, 4.2)], ["animals:rabbit", 27, 0.0, 1, Vector2(2.0, 4.2)],
			["animals:rabbit", 33, 0.0, 1, Vector2(4.0, 4.2)], ["animals:rabbit", 0, 0.0, 2, Vector2(-4.0, 6.4)], ["animals:rabbit", 2, 0.0, 2, Vector2(-2.0, 6.4)],
			["animals:rabbit", 22, 0.0, 2, Vector2(0.0, 6.4)], ["animals:rabbit", 27, 0.0, 2, Vector2(2.0, 6.4)], ["animals:rabbit", 33, 0.0, 2, Vector2(4.0, 6.4)]]},
	# The black grouse (tools/art/animals/small_birds.py): a row for the
	# side, the front and the back, each sitting, two wing beats in the air, a step, flinching, dead.
	"grouse-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:grouse", 0, 0.0, 0, Vector2(-6.0, 2.0)], ["animals:grouse", 1, 0.8, 0, Vector2(-3.6, 2.0)], ["animals:grouse", 3, 0.8, 0, Vector2(-1.2, 2.0)],
			["animals:grouse", 9, 0.0, 0, Vector2(1.2, 2.0)], ["animals:grouse", 14, 0.0, 0, Vector2(3.6, 2.0)], ["animals:grouse", 19, 0.0, 0, Vector2(6.0, 2.0)],
			["animals:grouse", 0, 0.0, 1, Vector2(-6.0, 4.4)], ["animals:grouse", 1, 0.8, 1, Vector2(-3.6, 4.4)], ["animals:grouse", 3, 0.8, 1, Vector2(-1.2, 4.4)],
			["animals:grouse", 9, 0.0, 1, Vector2(1.2, 4.4)], ["animals:grouse", 14, 0.0, 1, Vector2(3.6, 4.4)], ["animals:grouse", 19, 0.0, 1, Vector2(6.0, 4.4)],
			["animals:grouse", 0, 0.0, 2, Vector2(-6.0, 6.8)], ["animals:grouse", 1, 0.8, 2, Vector2(-3.6, 6.8)], ["animals:grouse", 3, 0.8, 2, Vector2(-1.2, 6.8)],
			["animals:grouse", 9, 0.0, 2, Vector2(1.2, 6.8)], ["animals:grouse", 14, 0.0, 2, Vector2(3.6, 6.8)], ["animals:grouse", 19, 0.0, 2, Vector2(6.0, 6.8)]]},
	# The sparrow, the crow, the duck and the owl drawn by hand (tools/art/<animal>_art.gd) and the squirrel:
	# a row each, sitting, flying (the squirrel bounding), on the ground from the side, sitting and flying
	# from the front, sitting from the back, dead.
	"wild-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:sparrow", 0, 0.0, 0, Vector2(-6.0, 1.6)], ["animals:sparrow", 2, 0.6, 0, Vector2(-4.0, 1.6)], ["animals:sparrow", 9, 0.0, 0, Vector2(-2.0, 1.6)], ["animals:sparrow", 0, 0.0, 1, Vector2(0.0, 1.6)],
			["animals:sparrow", 2, 0.6, 1, Vector2(2.0, 1.6)], ["animals:sparrow", 0, 0.0, 2, Vector2(4.0, 1.6)], ["animals:sparrow", 12, 0.0, 0, Vector2(6.0, 1.6)],
			["animals:squirrel", 0, 0.0, 0, Vector2(-6.0, 3.6)], ["animals:squirrel", 16, 0.0, 0, Vector2(-4.0, 3.6)], ["animals:squirrel", 2, 0.0, 0, Vector2(-2.0, 3.6)], ["animals:squirrel", 0, 0.0, 1, Vector2(0.0, 3.6)],
			["animals:squirrel", 16, 0.0, 1, Vector2(2.0, 3.6)], ["animals:squirrel", 0, 0.0, 2, Vector2(4.0, 3.6)], ["animals:squirrel", 27, 0.0, 0, Vector2(6.0, 3.6)],
			["animals:crow", 0, 0.0, 0, Vector2(-6.0, 5.6)], ["animals:crow", 2, 0.8, 0, Vector2(-4.0, 5.6)], ["animals:crow", 9, 0.0, 0, Vector2(-2.0, 5.6)], ["animals:crow", 0, 0.0, 1, Vector2(0.0, 5.6)],
			["animals:crow", 2, 0.8, 1, Vector2(2.0, 5.6)], ["animals:crow", 0, 0.0, 2, Vector2(4.0, 5.6)], ["animals:crow", 12, 0.0, 0, Vector2(6.0, 5.6)],
			["animals:duck", 0, 0.0, 0, Vector2(-6.0, 7.6)], ["animals:duck", 2, 0.8, 0, Vector2(-4.0, 7.6)], ["animals:duck", 9, 0.0, 0, Vector2(-2.0, 7.6)], ["animals:duck", 0, 0.0, 1, Vector2(0.0, 7.6)],
			["animals:duck", 2, 0.8, 1, Vector2(2.0, 7.6)], ["animals:duck", 0, 0.0, 2, Vector2(4.0, 7.6)], ["animals:duck", 12, 0.0, 0, Vector2(6.0, 7.6)],
			["animals:owl", 0, 0.0, 0, Vector2(-6.0, 9.6)], ["animals:owl", 2, 0.8, 0, Vector2(-4.0, 9.6)], ["animals:owl", 9, 0.0, 0, Vector2(-2.0, 9.6)], ["animals:owl", 0, 0.0, 1, Vector2(0.0, 9.6)],
			["animals:owl", 2, 0.8, 1, Vector2(2.0, 9.6)], ["animals:owl", 0, 0.0, 2, Vector2(4.0, 9.6)], ["animals:owl", 12, 0.0, 0, Vector2(6.0, 9.6)]]},
	# The deer (tools/art/animals/beasts.py): a row for the side, the
	# front and the back, each standing, stepping, galloping, flinching, dead.
	"deer-states": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:deer", 0, 0.0, 0, Vector2(-5.0, 2.0)], ["animals:deer", 2, 0.0, 0, Vector2(-2.5, 2.0)], ["animals:deer", 22, 0.0, 0, Vector2(0.0, 2.0)],
			["animals:deer", 27, 0.0, 0, Vector2(2.5, 2.0)], ["animals:deer", 33, 0.0, 0, Vector2(5.0, 2.0)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 4.2)],
			["animals:deer", 2, 0.0, 1, Vector2(-2.5, 4.2)], ["animals:deer", 22, 0.0, 1, Vector2(0.0, 4.2)], ["animals:deer", 27, 0.0, 1, Vector2(2.5, 4.2)],
			["animals:deer", 33, 0.0, 1, Vector2(5.0, 4.2)], ["animals:deer", 0, 0.0, 2, Vector2(-5.0, 6.4)], ["animals:deer", 2, 0.0, 2, Vector2(-2.5, 6.4)],
			["animals:deer", 22, 0.0, 2, Vector2(0.0, 6.4)], ["animals:deer", 27, 0.0, 2, Vector2(2.5, 6.4)], ["animals:deer", 33, 0.0, 2, Vector2(5.0, 6.4)]]},
	# Sprite shadows cast by the sun (sprite.gdshader side_spread): standing and dead animals and the player at
	# sunrise, in the morning, at noon and in the evening, the camera turned to face the sun, and by a wall they climb.
	"sprite-shadow-morning": {"time": 0.32, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-16.0, 0.9)], ["animals:bear", 39, 0.0, 0, Vector2(-12.0, 0.9)], ["animals:bear", 39, 0.0, 1, Vector2(-8.0, 0.9)],
			["animals:boar", 39, 0.0, 0, Vector2(-4.5, 0.9)], ["animals:deer", 0, 0.0, 0, Vector2(-15.0, 3.5)], ["animals:deer", 33, 0.0, 0, Vector2(-12.0, 3.5)],
			["animals:fox", 33, 0.0, 0, Vector2(-9.0, 3.5)], ["animals:rabbit", 0, 0.0, 0, Vector2(-7.0, 3.5)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 3.5)]]},
	"sprite-shadow-noon": {"time": 0.5, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-16.0, 0.9)], ["animals:bear", 39, 0.0, 0, Vector2(-12.0, 0.9)], ["animals:bear", 39, 0.0, 1, Vector2(-8.0, 0.9)],
			["animals:boar", 39, 0.0, 0, Vector2(-4.5, 0.9)], ["animals:deer", 0, 0.0, 0, Vector2(-15.0, 3.5)], ["animals:deer", 33, 0.0, 0, Vector2(-12.0, 3.5)],
			["animals:fox", 33, 0.0, 0, Vector2(-9.0, 3.5)], ["animals:rabbit", 0, 0.0, 0, Vector2(-7.0, 3.5)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 3.5)]]},
	"sprite-shadow-evening": {"time": 0.68, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-16.0, 0.9)], ["animals:bear", 39, 0.0, 0, Vector2(-12.0, 0.9)], ["animals:bear", 39, 0.0, 1, Vector2(-8.0, 0.9)],
			["animals:boar", 39, 0.0, 0, Vector2(-4.5, 0.9)], ["animals:deer", 0, 0.0, 0, Vector2(-15.0, 3.5)], ["animals:deer", 33, 0.0, 0, Vector2(-12.0, 3.5)],
			["animals:fox", 33, 0.0, 0, Vector2(-9.0, 3.5)], ["animals:rabbit", 0, 0.0, 0, Vector2(-7.0, 3.5)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 3.5)]]},
	"sprite-shadow-sunrise": {"time": 0.27, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-16.0, 0.9)], ["animals:bear", 39, 0.0, 0, Vector2(-12.0, 0.9)], ["animals:bear", 39, 0.0, 1, Vector2(-8.0, 0.9)],
			["animals:boar", 39, 0.0, 0, Vector2(-4.5, 0.9)], ["animals:deer", 0, 0.0, 0, Vector2(-15.0, 3.5)], ["animals:deer", 33, 0.0, 0, Vector2(-12.0, 3.5)],
			["animals:fox", 33, 0.0, 0, Vector2(-9.0, 3.5)], ["animals:rabbit", 0, 0.0, 0, Vector2(-7.0, 3.5)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 3.5)]]},
	"sprite-shadow-noon-turn": {"time": 0.5, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "turn": 4, "hide": ["chunks: grass"],
		"shadow_zoo": [
			["animals:bear", 0, 0.0, 0, Vector2(-16.0, 0.9)], ["animals:bear", 39, 0.0, 0, Vector2(-12.0, 0.9)], ["animals:bear", 39, 0.0, 1, Vector2(-8.0, 0.9)],
			["animals:boar", 39, 0.0, 0, Vector2(-4.5, 0.9)], ["animals:deer", 0, 0.0, 0, Vector2(-15.0, 3.5)], ["animals:deer", 33, 0.0, 0, Vector2(-12.0, 3.5)],
			["animals:fox", 33, 0.0, 0, Vector2(-9.0, 3.5)], ["animals:rabbit", 0, 0.0, 0, Vector2(-7.0, 3.5)], ["animals:deer", 0, 0.0, 1, Vector2(-5.0, 3.5)]]},
	"sprite-shadow-wall": {"time": 0.4, "season": 1, "weather": "clear", "clouds": 0.0, "place": "beach", "wall": "north", "hide": ["chunks: grass"],
		"shadow_zoo": [["animals:bear", 0, 0.0, 0, Vector2(-1.7, 0.9)], ["animals:deer", 0, 0.0, 1, Vector2(1.4, 0.7)], ["animals:bear", 39, 0.0, 0, Vector2(1.2, 2.6)]]},
	"burst-chop": {"time": 0.42, "season": 1, "hands": {"tool": "tools:stone_axe", "facing": "e", "work": "chop", "strike": true}, "burst": "plants:log"},
	# The chest by the spawn opened beside the bag.
	"chest": {"time": 0.42, "season": 1, "touch": true, "work": true, "chest": true},
	# A second chest set down beside the player: the bag button opens the bag with both
	# chests listed under the bag.
	"chests": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true},
	# What the chests near hold, on a pin over each but the empty one (ChestMarks): as the player has stood by them, and
	# with the bag open.
	"chest-pins": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "touch": true, "find": "meadow", "hide": ["chunks: grass"],
		"put": CHESTS_FULL, "pins": true},
	"chest-pins-bag": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "touch": true, "find": "meadow", "hide": ["chunks: grass"],
		"put": CHESTS_FULL, "bag": true, "pins": true, "settings": {"low_windows": 1}},
	# What is searched for in the bag, in the world (StoreSeek, FoundGlow): the bag shut again, the storages that hold it
	# glow; the bag's list with them alone; one's own in a home through its walls.
	"chest-search": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "touch": true, "find": "meadow", "hide": ["chunks: grass"],
		"put": CHESTS_FOUND, "bag": true, "bag_search": "iron", "searched": true, "pins": true},
	"chest-search-list": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "touch": true, "find": "meadow", "hide": ["chunks: grass"],
		"put": CHESTS_FOUND, "bag": true, "bag_search": "iron", "pins": true},
	"chest-search-walls": {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "touch": true, "home": [9, 7], "cabin_front": 3, "hide": ["chunks: grass"],
		"put": CHESTS_INSIDE, "bag": true, "bag_search": "iron", "searched": true, "pins": true},
	# The storages of a homestead by type (StoreHeads): a heading over each type, one led to by its way, all folded.
	"bag-types": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "put": HOMESTEAD, "bag": true},
	"bag-types-make": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "put": HOMESTEAD, "bag": true,
		"store_types": {"to": "make"}},
	"bag-types-folded": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "put": HOMESTEAD, "bag": true,
		"store_types": {"fold": ["keep", "make", "catch", "yard"]}},
	# A big chest (40 slots) set down by the spawn's chest: both under the bag.
	"chests-take": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "take_all": true},
	"chests-take-worn": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "take_all": true,
		"wear": ["tools:fiber_hat", "tools:grass_cape", "tools:leg_wraps", "tools:bast_shoes", "tools:wicker_bag"]},
	# «Каждое к своему» (decision 236): the button «в хранилище» lit, and pressed, its message shown.
	"chests-spread": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "spread": "lit"},
	"chests-spread-done": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "spread": "done"},
	# A bag and a chest with things in the bag: each a grid under it, after the chest set down.
	"chests-packed": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "packed": true, "scroll": 330},
	"chests-big": {"time": 0.42, "season": 1, "touch": true, "work": true, "chests": true, "box": "tools:big_chest"},
	# A workbench, a kiln and a chest placed by the spawn, the craft tab open at the workbench
	# with an axe being made and more queued.
	"craft": {"time": 0.42, "season": 1, "touch": true, "craft": true},
	"craft-pc": {"time": 0.42, "season": 1, "craft": true},
	# More jobs than the queue's cells: rows «×N» (the user's pick, 2026-12-20).
	"craft-queue-rows": {"time": 0.42, "season": 1, "touch": true, "craft": true,
		"queue_more": [[["resources:log", 30], ["tools:stone_axe", 1], ["resources:fiber", 40]], [["tools:planks", 25], ["materials:cord", 6], ["tools:planks", 3]]]},
	# The most jobs a queue takes: «×200» in its cell, in narrow digits (the user's pick, 2026-12-22).
	"craft-queue-full": {"time": 0.42, "season": 1, "touch": true, "craft": true,
		"queue_more": [[["resources:fiber", 600]], [["materials:cord", 200]]]},
	# «Поиск» over the craft tab's cells pulled down (every recipe known): empty, with words, none found.
	"craft-search": {"time": 0.42, "season": 1, "touch": true, "craft": true, "know_all": true, "search": ""},
	"craft-search-words": {"time": 0.42, "season": 1, "touch": true, "craft": true, "know_all": true, "search": "топор"},
	"craft-search-none": {"time": 0.42, "season": 1, "touch": true, "craft": true, "know_all": true, "search": "щщщ"},
	# A recipe with many facts (a stone scythe) on a narrow phone screen, and the craft tab
	# before any recipe is known: no queue then.
	"craft-needle": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:iron_needle"},
	"craft-scythe": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:stone_scythe"},
	"craft-parts": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:wooden_scythe", "short": ["materials:cord"],
		"settings": {"craft_parts": true}},
	"craft-parts-queued": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:wooden_scythe", "short": ["materials:cord"],
		"settings": {"craft_parts": true}, "parts_go": true},
	"craft-parts-split": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:wooden_scythe", "short": ["materials:cord"],
		"idle": true},
	"craft-parts-split-go": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:wooden_scythe", "short": ["materials:cord"],
		"parts_only": true},
	"craft-parts-deep": {"time": 0.42, "season": 1, "touch": true, "craft": true, "weave": true, "recipe": "tools:banner", "know_all": true,
		"short": ["materials:cord", "materials:cloth", "plants:linen_thread"], "more": [["resources:fiber", 20]], "settings": {"craft_parts": true}},
	"craft-parts-deep-queued": {"time": 0.42, "season": 1, "touch": true, "craft": true, "weave": true, "recipe": "tools:banner", "know_all": true,
		"short": ["materials:cord", "materials:cloth", "plants:linen_thread"], "more": [["resources:fiber", 20]], "settings": {"craft_parts": true},
		"parts_go": true},
	# A fibre tunic chosen with dyes in the bag: the «Краситель» row, its own colours and each dye's, black picked.
	"craft-dye": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:fiber_tunic",
		"dyes": ["plants:dye_black", "plants:dye_yellow", "plants:dye_pink", "plants:dye_violet", "plants:dye_brown"], "dye": "plants:dye_pink"},
	# The same with no dye in the bag: no «Краситель» row (only its own colours to pick).
	"craft-dye-none": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:fiber_tunic"},
	# All twelve dyes in the bag: the «Краситель» squares on one line.
	"craft-dye-all": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:fiber_tunic",
		"dyes": ["plants:dye_white", "plants:dye_grey", "plants:dye_black", "plants:dye_yellow", "plants:dye_green",
		"plants:dye_pink", "plants:dye_violet", "plants:dye_brown", "plants:dye_ochre", "plants:dye_red",
		"plants:dye_blue", "plants:dye_purple"], "dye": "plants:dye_blue", "room": 9},
	# The same with the last dye picked (shot on a landscape screen, where the squares do not
	# fit): arrows page the line, the dye picked brought into view.
	"craft-dye-scroll": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "tools:fiber_tunic",
		"dyes": ["plants:dye_white", "plants:dye_grey", "plants:dye_black", "plants:dye_yellow", "plants:dye_green",
		"plants:dye_pink", "plants:dye_violet", "plants:dye_brown", "plants:dye_ochre", "plants:dye_red",
		"plants:dye_blue", "plants:dye_purple"], "dye": "plants:dye_purple", "room": 14},
	# A dye vat opened with things to dye anew, dyes and ash in the bag (the tunic dyed pink).
	"vat": {"time": 0.42, "season": 1, "touch": true, "vat": true},
	# The vat's tabs of where the things are worn (2026-11-30): all of them, and the legs alone.
	"vat-tabs": {"time": 0.42, "season": 1, "touch": true, "vat": true,
		"vat_more": ["tools:leg_wraps", "tools:bast_shoes", "tools:bracelet", "tools:leather_hat", "tools:kilt"]},
	"vat-tabs-legs": {"time": 0.42, "season": 1, "touch": true, "vat": true,
		"vat_more": ["tools:leg_wraps", "tools:bast_shoes", "tools:bracelet", "tools:leather_hat", "tools:kilt"], "vat_tab": "legs"},
	"vat-world": {"time": 0.42, "season": 1, "touch": true, "vat": true, "shut": true},
	# Furniture set down near the vat, dyed where it stands (queue 2г item 9): the tab «Рядом» and «Все».
	"vat-near": {"time": 0.42, "season": 1, "touch": true, "vat": true, "vat_tab": "near", "put": [["tools:rug", [-3, 2], {"text": "plants:dye_green"}],
		["tools:wooden_chair", [3, 2]], ["tools:barrel", [-2, -3], {"text": "plants:dye_blue"}], ["tools:stool", [4, -2]]]},
	"vat-near-all": {"time": 0.42, "season": 1, "touch": true, "vat": true, "put": [["tools:rug", [-3, 2], {"text": "plants:dye_green"}],
		["tools:wooden_chair", [3, 2]], ["tools:barrel", [-2, -3], {"text": "plants:dye_blue"}], ["tools:stool", [4, -2]]]},
	"craft-unknown": {"time": 0.42, "season": 1, "touch": true, "craft": true, "unknown": true},
	"craft-free": {"time": 0.42, "season": 1, "touch": true, "craft": true, "unknown": true, "free": true},
	"craft-free-tools": {"time": 0.42, "season": 1, "touch": true, "craft": true, "unknown": true, "free": true, "recipe": "materials:log_wall"},
	# The craft tab with nothing queued: no queue panel under the recipe.
	# Backlog 2е items 5–7: the craft tab opened at the workbench on its own recipes (its tab first in the
	# column), a recipe pinned (the pin by «?» lit) with «Повторить последнее» beside «сделать», and the recipe
	# pinned in the corner under the state with the window closed: some things short, then all there.
	"craft-station-tab": {"time": 0.42, "season": 1, "touch": true, "craft": true, "idle": true, "know_all": true},
	# A station with no recipe open yet (decision 247) shows those a skill's level keeps closed: pale, the level in their
	# corner, the skill named where «сделать» is; and one whose materials were never had.
	"craft-closed": {"time": 0.42, "season": 1, "touch": true, "tap_station": {"item": "animals:smokehouse", "bag": [["animals:raw_meat", 4], ["animals:roach", 2]]}},
	"craft-closed-news": {"time": 0.42, "season": 1, "touch": true, "news_all": true, "tap_station": {"item": "animals:smokehouse", "bag": [["animals:raw_meat", 4], ["animals:roach", 2]]}},
	"craft-closed-none": {"time": 0.42, "season": 1, "touch": true, "tap_station": {"item": "tools:bloomery"}},
	"craft-pin-again": {"time": 0.42, "season": 1, "touch": true, "craft": true, "idle": true, "craft_tab": "", "pin": "tools:bloomery", "again": "materials:cord"},
	"pinned-short": {"time": 0.42, "season": 1, "touch": true, "craft": true, "idle": true, "pin": "tools:bloomery", "closed": true},
	"pinned-ready": {"time": 0.42, "season": 1, "touch": true, "craft": true, "idle": true, "pin": "tools:stone_axe", "recipe": "tools:stone_axe", "closed": true},
	# A newcomer's first day (decision 242): the next step under the state, short of a thing; with everything there; done; the
	# evening's; the last word; beside the article in the book, `ui-book-first-day`.
	"first-day": {"time": 0.42, "season": 0, "touch": true, "first_day": {"seen": ["resources:branch", "resources:fiber"], "bag": {"resources:branch": 5, "resources:fiber": 2}}},
	"first-day-ready": {"time": 0.42, "season": 0, "touch": true, "first_day": {"seen": ["resources:branch", "resources:fiber"], "bag": {"resources:branch": 5, "resources:fiber": 5}}},
	"first-day-done": {"time": 0.42, "season": 0, "touch": true, "first_day": {"seen": ["resources:branch", "resources:fiber", "core:campfire"], "done": "[core.first_day.campfire]"}},
	"first-day-night": {"time": 0.745, "season": 0, "touch": true, "first_day": {"seen": ["resources:branch", "resources:fiber", "core:campfire"], "bag": {"resources:branch": 6}}},
	"first-day-over": {"time": 0.42, "season": 0, "touch": true, "first_day": {"over": true}},
	# The line of the article needed now (decision 242): the first hunger, the longest advice, the first night, the first
	# clothes wet through.
	"book-hint": {"time": 0.42, "season": 0, "touch": true, "effects": {"satiety": 22.0}, "book_hint": "hungry"},
	"book-hint-thirst": {"time": 0.42, "season": 0, "touch": true, "effects": {"water": 22.0}, "book_hint": "thirsty"},
	"book-hint-night": {"time": 0.8, "season": 0, "touch": true, "book_hint": "night"},
	"book-hint-wet": {"time": 0.42, "season": 0, "touch": true, "weather": "downpour", "effects": {"wet": 0.9}, "book_hint": "wet"},
	"craft-idle": {"time": 0.42, "season": 1, "touch": true, "craft": true, "idle": true},
	# The spawn campfire at night full of fuel, and nearly burned down: its flames and light
	# follow what it has left.
	"fire-full": {"time": 0.9, "season": 1, "moon": 0.0, "place": "beach", "fuel": 1.0},
	"fire-low": {"time": 0.9, "season": 1, "moon": 0.0, "place": "beach", "fuel": 0.05},
	# Standing right by the spawn campfire, over its stones: only its logs stop a body.
	"fire-close": {"time": 0.42, "season": 1, "touch": true, "fire_close": true},
	# The spawn campfire opened: the craft tab with its buttons by the cross.
	"campfire": {"time": 0.42, "season": 1, "touch": true, "campfire": true},
	# A rain catcher and a rain barrel part full of rain, and the waterskins in the bag with
	# their water strips.
	"rain-water": {"time": 0.45, "season": 1, "rain": true, "rain_water": true},
	"rain-water-bag": {"time": 0.45, "season": 1, "rain_water": true, "bag": true},
	# The same workbench, kiln and chest with the window closed.
	"stations": {"time": 0.42, "season": 1, "touch": true, "clearing": true, "fell": true, "craft": true, "closed": true},
	# A forge set down with the rest, closed; and open, a copper bar being smelted in it.
	"forge": {"time": 0.42, "season": 1, "touch": true, "clearing": true, "fell": true, "craft": true, "closed": true, "forge": true},
	"craft-forge": {"time": 0.42, "season": 1, "touch": true, "craft": true, "forge": true, "recipe": "tools:copper_bar"},
	# A loom and a potter's wheel set down by the workbench and kiln, closed, the new things of
	# flax, tar, pottery and glass lying in front; and the loom open, linen cloth being woven.
	"weave": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "craft": true, "closed": true, "weave": true,
		"drops": ["plants:flax_stalks", "plants:linen_thread", "materials:cloth", "materials:tar", "materials:glass", "tools:raw_pot", "tools:pot", "tools:lantern", "tools:tar_torch", "plants:roasted_acorns"]},
	# The fermenting barrel beside a barrel and a brine tub, what is set to ferment and what comes of it lying in front.
	"ferment": {"time": 0.42, "season": 1, "clearing": true, "warm": true, "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"],
		"put": [["plants:fermenting_barrel", [4.0, -1.0]], ["tools:barrel", [2.0, -1.0]], ["tools:brine_tub", [6.0, -1.0]]],
		"drops": ["plants:kvass_wort", "plants:apple_juice", "plants:beer_wort", "plants:brined_turnip", "plants:brined_carrot",
			"plants:kvass", "plants:cider", "plants:beer", "plants:sour_turnip", "plants:sour_carrot", "plants:vinegar",
			"plants:pickled_mushrooms"]},
	# The fermenting barrel opened: worts and roots part way, kvass and vinegar done (the amber strips).
	"ferment-open": {"time": 0.42, "season": 1, "clearing": true, "put": [["plants:fermenting_barrel", [1.0, -1.0]]],
		"brew": [["plants:kvass_wort", 2, 0.8], ["plants:beer_wort", 2, 0.25], ["plants:apple_juice", 2, 0.5], ["plants:brined_turnip", 3, 0.1],
			["plants:kvass", 2, 0.0], ["plants:cider", 1, 0.6], ["plants:vinegar", 1, 0.0], ["plants:brined_carrot", 3, 0.95]]},
	# After six mugs of beer: the figure reels across the screen and the camera the other way, walking and then
	# standing (frames for a GIF, run with --fixed-fps 30).
	"ferment-drunk": {"time": 0.42, "season": 1, "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "hud": false,
		"drunk": 6, "walk": 1.0, "walk_stop": 120, "clear_path": [2, 14, 2], "frames_every": 220, "frames_ms": 0},
	"ferment-drunk-north": {"time": 0.42, "season": 1, "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "hud": false,
		"drunk": 6, "walk": 1.0, "walk_way": [0, -1], "walk_stop": 120, "clear_path": [2, 14, 2], "frames_every": 220, "frames_ms": 0},
	# The same walking from north to south (the user's look at the reel, 2026-12-17).
	"ferment-drunk-south": {"time": 0.42, "season": 1, "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}, "hud": false,
		"drunk": 6, "walk": 1.0, "walk_way": [0, 1], "walk_stop": 120, "clear_path": [2, 14, 2], "frames_every": 220, "frames_ms": 0},
	"craft-loom": {"time": 0.42, "season": 1, "touch": true, "craft": true, "weave": true, "recipe": "plants:cloth"},
	# Logs and branches lying on the ground, as a felled tree leaves them.
	# Fruit fallen off a felled apple and cherry, beside an acorn and a branch for their size.
	"fruit-drops": {"time": 0.42, "season": 1, "clearing": true, "hide": ["chunks: grass"], "zoom": 3.0, "drops": ["plants:apple", "plants:cherry", "plants:acorn", "plants:apple", "plants:cherry", "resources:branch", "plants:cherry"]},
	# The gems and what is made of them, lying on the ground.
	"gem-drops": {"time": 0.42, "season": 1, "clearing": true, "hide": ["chunks: grass"], "zoom": 3.0,
		"drops": ["resources:turquoise", "resources:emerald", "resources:amethyst", "resources:topaz", "resources:ruby", "resources:crystal",
			"tools:turquoise_beads", "tools:emerald_ring", "tools:amethyst_pendant", "tools:topaz_bracelet", "tools:ruby_diadem", "tools:crystal_pendant"]},
	"logs": {"time": 0.42, "season": 1, "clearing": true, "drops": ["resources:log", "resources:log", "resources:branch", "resources:log", "resources:branch", "resources:log"]},
	# A copper pickaxe at its strike, and copper tools lying on the ground.
	"hands-copper": {"time": 0.42, "season": 1, "hands": {"tool": "tools:copper_pickaxe", "facing": "e", "work": "chop", "strike": true},
		"drops": ["tools:copper_axe", "tools:copper_sword", "tools:copper_scythe", "tools:copper_shovel", "materials:copper_bar", "materials:charcoal"]},
	# A bloomery and an anvil set down by the workbench and kiln, closed, the things of iron and
	# steel lying in front; and the anvil open, a steel axe being forged.
	"smith": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "craft": true, "closed": true, "smith": true,
		"drops": ["materials:iron_ore", "materials:iron_bloom", "materials:iron_bar", "materials:steel_bar", "tools:iron_axe", "tools:iron_pickaxe",
			"tools:iron_sword", "tools:steel_axe", "tools:steel_pickaxe", "tools:steel_sword", "tools:steel_scythe", "tools:steel_shovel"]},
	"craft-anvil": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "recipe": "tools:steel_axe"},
	# Every recipe known: the list cut through its fifth row, the stations' column with arrows.
	# The craft tab's kinds of things set down (2026-12-01): stations, furniture, decor, building.
	"craft-stations": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "know_all": true, "craft_tab": "stations"},
	"craft-furniture": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "know_all": true, "craft_tab": "furniture"},
	"craft-decor": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "know_all": true, "craft_tab": "decor"},
	"craft-music": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "know_all": true, "craft_tab": "music"},
	"craft-building": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "know_all": true, "craft_tab": "building"},
	"bag-all-furniture": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "bag": true, "give_all": true, "bag_tab": "furniture"},
	"craft-all": {"time": 0.42, "season": 1, "touch": true, "craft": true, "smith": true, "recipe": "tools:steel_axe", "know_all": true},
	# An iron knife at its strike at a deer, and what game gives lying on the ground.
	"hunt": {"time": 0.42, "season": 1, "clearing": true, "prey": ["animals:deer", 4, -1],
		"hands": {"tool": "tools:iron_knife", "facing": "e", "work": "slash", "strike": true},
		"drops": ["animals:small_carcass", "animals:carcass", "animals:raw_meat", "animals:roasted_meat", "animals:hide", "animals:bone",
			"animals:fat", "tools:flint_knife", "tools:bronze_knife", "tools:steel_knife"]},
	# Beasts going for the player (Wildlife._fights): a boar growling a warning, a wolf and
	# a bear at their bite (the last attack frame).
	# A bow drawn at a deer ahead (WeaponAim, the user's ask 2026-12-21): the wedge of the shot on the ground and the
	# deer outlined; let go at once (wide, short), drawn to the full (narrow, long), and by a skilled hunter; a sword
	# locked on a boar near.
	"aim-loose": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"]], "aim": {"share": 0.05}, "settings": {"pixel_scale": 4}},
	"aim-half": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"]], "aim": {"share": 0.5}, "settings": {"pixel_scale": 4}},
	"aim-draw-gif": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 44, "frames_ms": 60,
		"settings": {"pixel_scale": 4}},
	"aim-near": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 4, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 44, "frames_ms": 60,
		"settings": {"pixel_scale": 4}},
	"aim-far": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 11, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 44, "frames_ms": 60,
		"settings": {"pixel_scale": 4}},
	"aim-range-5": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 5, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-10": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 10, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-15": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 15, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-20": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 20, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-25": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 25, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-29": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 29, -1, "eat"]], "aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-range-empty": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"aim": {"share": 0.0}, "aim_grow": [24, 30], "frames_every": 50, "frames_ms": 60,
		"settings": {"pixel_scale": 2}},
	"aim-drawn": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"]], "aim": {"share": 1.0}, "settings": {"pixel_scale": 4}},
	"aim-skilled": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"]], "skills": {"hunt": 10}, "aim": {"share": 1.0}, "settings": {"pixel_scale": 4}},
	"aim-melee": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_sword", "facing": "s"},
		"beasts": [["animals:boar", 2, 3, "warn"]], "aim": {"melee": true}, "settings": {"pixel_scale": 4}},
	"aim-blow-gif": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:iron_sword", "facing": "s"},
		"beasts": [["animals:boar", 1, 2, "warn"]], "aim": {"share": 0.0, "melee": true}, "aim_grow": [16, 22], "frames_every": 36, "frames_ms": 60,
		"settings": {"pixel_scale": 4}},
	# The stick aims a draw (the user's ask 2026-12-22): facing east, the stick pushed north-east locks the deer there,
	# not the one ahead; a sword's blow held on at no one, for a strong blow at the grass or a tree before it.
	"aim-stick": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:wooden_bow", "other": "tools:arrow", "facing": "e"},
		"beasts": [["animals:deer", 7, -1, "eat"], ["animals:deer", 5, -5, "eat"]], "aim": {"share": 0.5, "way": [1, -1]},
		"settings": {"pixel_scale": 4}},
	"aim-strong": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "hands": {"tool": "tools:iron_sword", "facing": "s"},
		"aim": {"share": 0.8, "strong": true}, "settings": {"pixel_scale": 4}},
	"beasts": {"time": 0.42, "season": 1, "clearing": true, "hands": {"tool": "tools:iron_spear", "facing": "e"},
		"beasts": [["animals:boar", -3, 1, "warn"], ["animals:wolf", 2, 0, "bite"], ["animals:bear", 1, -3, "bite"]]},
	# A pack of wolves at dawn running down a tired deer of a herd, the kill, and the wolves
	# eating at its body (Wildlife: pack strength, wind, bodies); crows coming down to a body
	# by day once no wolf is near.
	"pack-hunt": {"time": 0.28, "season": 1, "weather": "clear", "clearing": true, "hud": false, "hide": ["player"],
		"settings": {"pixel_scale": 4},
		"pack": [["animals:wolf", -12, 10, 1.0, 60.0], ["animals:wolf", -13, 13, 1.0, 60.0], ["animals:wolf", -11, 15, 1.0, 60.0],
			["animals:deer", -4, 12, 0.0, 0.5], ["animals:deer", -2, 15, 0.0, 0.5], ["animals:deer", 0, 10, 0.0, 0.5]],
		"slow": 0.5, "frames_every": 60, "frames_ms": 200},
	# Stalking a deer (Character.quiet): a slow stick (quiet) gets near before it
	# notices; the full one frightens it at once.
	"stalk-deer": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "settings": {"pixel_scale": 4},
		"stalk": ["animals:deer", 13, 0, 0.45, 0.0], "frames_every": 40, "frames_ms": 150},
	"walk-deer": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "settings": {"pixel_scale": 4},
		"stalk": ["animals:deer", 14, 0, 1.0, 0.0], "frames_every": 20, "frames_ms": 150},
	"crows-body": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hud": false, "hide": ["player"],
		"settings": {"pixel_scale": 4},
		"carrion": ["animals:deer", 0, 12],
		"pack": [["animals:crow", 16, 0, 1.0, 10.0], ["animals:crow", 18, 1, 1.0, 10.0], ["animals:crow", 17, 3, 1.0, 10.0]],
		"slow": 0.5, "frames_every": 40, "frames_ms": 250},
	# A bow drawn at a deer, an arrow halfway to it, and the spears, the sling and its
	# stones, the bow and arrows lying on the ground.
	"ranged": {"time": 0.42, "season": 1, "clearing": true, "prey": ["animals:deer", 10, -1], "flight": "tools:arrow",
		"hands": {"tool": "tools:wooden_bow", "facing": "e", "work": "slash", "strike": true},
		"drops": ["tools:flint_spear", "tools:bronze_spear", "tools:iron_spear", "tools:cord_sling", "tools:sling_stone",
			"tools:wooden_bow", "tools:arrow"]},
	# A rod in hand on the shore of a lake and the fish it catches lying on the ground.
	"fishing": {"time": 0.42, "season": 1, "place": "lake", "hands": {"tool": "tools:fishing_rod", "facing": "s", "work": "slash", "strike": true},
		"drops": ["tools:fishing_rod", "animals:roach", "animals:pike", "animals:salmon", "animals:cod", "animals:parrotfish",
			"animals:catfish", "animals:perch", "animals:roasted_fish", "tools:bait"]},
	# The rod cast from the shore of a lake: the arm held out, the line and the float on the
	# water, a roach swimming up to it; then the roach biting, the float pulled under. On
	# the phone's layout, the action button stays pressed down and says what it does next.
	"fishing-cast": {"time": 0.42, "season": 1, "place": "lake", "hands": {"tool": "tools:fishing_rod", "facing": "s", "stay": true},
		"cast": "wait"},
	"fishing-bite": {"time": 0.42, "season": 1, "place": "lake", "hands": {"tool": "tools:fishing_rod", "facing": "s", "stay": true},
		"cast": "bite"},
	# The short winter rod cast: its line hangs from the rod's end.
	"winter-rod-cast": {"time": 0.42, "season": 1, "place": "lake", "hands": {"tool": "tools:winter_rod", "facing": "s", "stay": true},
		"cast": "wait"},
	# A drying rack set down by the workbench and kiln, closed, a composite bow in hand, the
	# things of leather and bone lying in front; and the rack open, leather being tanned.
	"leather": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "craft": true, "closed": true, "dry": true,
		"hands": {"tool": "tools:composite_bow", "facing": "s", "stay": true},
		"drops": ["materials:leather", "materials:bone_glue", "tools:bone_needle", "tools:tallow_candle", "animals:jerky", "tools:leather_sling",
			"tools:composite_bow", "animals:hide", "animals:bone", "animals:fat"]},
	# Salting (backlog 2b.1): raw, salted, dried and roast meat and fish lying side by side with
	# salt, and the recipe of salted meat made by hand.
	"salting": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"hands": {"tool": "animals:salted_meat", "facing": "s", "stay": true},
		"drops": ["animals:raw_meat", "animals:salted_meat", "animals:jerky", "animals:roasted_meat", "resources:salt",
			"animals:cod", "animals:salted_fish", "animals:roasted_fish"]},
	"craft-salting": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "animals:salted_meat"},
	"craft-dry-alone": {"time": 0.42, "season": 1, "touch": true, "craft": true, "dry": true, "recipe": "materials:leather", "alone_open": true, "skills": {"craft": 2}},
	# Batches in a furnace (decision 237, backlog 2ф item 1): the craft tab at a kiln and at a forge with bellows,
	# «×N» of a full stack in the place of «×5», one slot ready and two at work; a kiln whose fire goes out before.
	"batch-kiln": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4},
		"put": [["tools:kiln", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]], ["tools:workbench", [2.0, 2.0]]],
		"batch": ["tools:kiln", "tools:brick"]},
	"batch-kiln-short": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4},
		"put": [["tools:kiln", [-2.0, -3.0], {"fuel": 130.0}], ["tools:chest", [3.0, -1.0]], ["tools:workbench", [2.0, 2.0]]],
		"batch": ["tools:kiln", "tools:brick"]},
	"batch-forge": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "smith": 3},
		"put": [["tools:forge", [-2.0, -3.0], {"fuel": 1500.0}], ["tools:bellows", [0.0, -3.0]], ["tools:chest", [3.0, -1.0]], ["tools:workbench", [2.0, 2.0]]],
		"batch": ["tools:forge", "tools:copper_bar"]},
	# What is laid into a station turns there by itself into what is made of it (StationLoads): a kiln with bricks ready,
	# tiles and charcoal at work and a raw pot just laid in, the tiles chosen, then clay of the bag; the same with its
	# fire out; a forge with copper and bronze; a drying rack.
	"laid-kiln": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "chop": 3, "build": 4},
		"put": [["tools:kiln", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:kiln", "lay": [["resources:clay", 20, "", 1.0], ["resources:clay", 20, "", 0.55], ["resources:log", 10, "", 0.3],
				["tools:raw_pot", 1, "", 0.1]],
			"bag": [["resources:clay", 14], ["resources:log", 4], ["tools:raw_pot", 2], ["plants:flour", 6], ["resources:stone", 4],
				["resources:fiber", 12], ["plants:apple", 5]], "choose": 1}},
	"laid-kiln-clay": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "chop": 3, "build": 4},
		"put": [["tools:kiln", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:kiln", "lay": [["resources:clay", 20, "", 0.55]],
			"bag": [["resources:clay", 14], ["resources:log", 4], ["tools:raw_pot", 2], ["plants:flour", 6], ["resources:stone", 4],
				["resources:fiber", 12], ["plants:apple", 5]], "choose": "resources:clay"}},
	"laid-kiln-open": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "chop": 3, "build": 4},
		"put": [["tools:kiln", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:kiln", "lay": [],
			"bag": [["resources:clay", 14], ["resources:log", 4], ["tools:raw_pot", 2], ["plants:flour", 6], ["resources:stone", 4],
				["resources:fiber", 12], ["plants:apple", 5]]}},
	"laid-kiln-cold": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "chop": 3, "build": 4},
		"put": [["tools:kiln", [-2.0, -3.0]], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:kiln", "lay": [["resources:clay", 20, "", 0.8], ["resources:clay", 12, "", 0.55]],
			"bag": [["resources:clay", 14], ["resources:branch", 9], ["resources:stone", 4], ["plants:apple", 5]], "choose": 1}},
	"laid-forge": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "smith": 6},
		"put": [["tools:forge", [-2.0, -3.0], {"fuel": 1500.0}], ["tools:bellows", [0.0, -3.0]], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:forge", "lay": [["materials:copper_ore", 20, "", 1.0, [["materials:charcoal", 10]]],
				["materials:copper_ore", 20, "", 0.4, [["materials:charcoal", 10]]]],
			"bag": [["materials:copper_ore", 10], ["materials:copper_bar", 3], ["materials:tin_bar", 1], ["materials:crucible", 1], ["materials:charcoal", 6],
				["resources:stone", 4]], "chest": [["materials:charcoal", 20]], "choose": "materials:copper_ore"}},
	"laid-forge-pc": {"time": 0.42, "season": 1, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "smith": 6},
		"put": [["tools:forge", [-2.0, -3.0], {"fuel": 1500.0}], ["tools:bellows", [0.0, -3.0]], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:forge", "lay": [["materials:copper_ore", 20, "", 1.0, [["materials:charcoal", 10]]],
				["materials:copper_ore", 20, "", 0.4, [["materials:charcoal", 10]]],
				["materials:copper_bar", 6, "", 0.2, [["materials:tin_bar", 2], ["materials:charcoal", 2], ["materials:crucible", 1]]]],
			"bag": [["materials:copper_ore", 10], ["materials:copper_bar", 3], ["materials:tin_bar", 1], ["materials:crucible", 1], ["materials:charcoal", 6],
				["resources:stone", 4]], "chest": [["materials:charcoal", 20]], "choose": 2}},
	"laid-rack": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 4},
		"put": [["tools:drying_rack", [-2.0, -3.0]], ["tools:chest", [3.0, -1.0]]],
		"laid": {"at": "tools:drying_rack", "lay": [["animals:hide", 4, "", 0.6, [["animals:fat", 4]]], ["animals:raw_meat", 6, "", 0.2]],
			"bag": [["animals:hide", 3], ["animals:fat", 2], ["animals:raw_meat", 3], ["plants:apple", 6], ["resources:stone", 4]], "choose": 0}},
	# What is laid on a campfire and into a fireplace (decision 279): the window with roasts and a stew of the campfire, the
	# fireplace's five slots; then the food as it is seen on the fire itself, by day and by night, from the back too, and in
	# the hearth.
	"laid-campfire": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["core:campfire", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]], "laid": {"at": "core:campfire", "lay": CAMPFIRE_FOOD,
			"bag": [["animals:raw_meat", 7], ["animals:perch", 3], ["plants:turnip", 2], ["plants:carrot", 3], ["tools:waterskin_full", 1], ["tools:pot", 1],
				["resources:branch", 12], ["plants:mushroom", 5]], "choose": 1}},
	"laid-fireplace": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["tools:fireplace", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]], "laid": {"at": "tools:fireplace", "lay": CAMPFIRE_FOOD,
			"bag": [["animals:raw_meat", 7], ["resources:branch", 12]], "choose": 1}},
	"craft-campfire": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["core:campfire", [-2.0, -3.0], {"fuel": 1300.0}], ["tools:chest", [3.0, -1.0]]], "batch": ["core:campfire", "animals:roasted_meat"]},
	"food-campfire": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["core:campfire", [3.0, -6.0], {"fuel": 1300.0}]], "clear_trees": [-14, -14, 14, 14],
		"laid": {"at": "core:campfire", "lay": CAMPFIRE_FOOD, "closed": true}},
	"food-campfire-night": {"time": 0.93, "season": 1, "weather": "clear", "moon": 0.3, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["core:campfire", [3.0, -6.0], {"fuel": 1300.0}]], "clear_trees": [-14, -14, 14, 14],
		"laid": {"at": "core:campfire", "lay": CAMPFIRE_FOOD, "closed": true}},
	"food-campfire-back": {"time": 0.42, "season": 1, "weather": "clear", "turn": 4, "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["core:campfire", [3.0, -6.0], {"fuel": 1300.0}]], "clear_trees": [-14, -14, 14, 14],
		"laid": {"at": "core:campfire", "lay": CAMPFIRE_FOOD, "closed": true}},
	"food-fireplace": {"time": 0.42, "season": 1, "weather": "clear", "find": "meadow", "hide": ["chunks: grass"], "skills": {"craft": 4, "cook": 3},
		"put": [["tools:fireplace", [3.0, -6.0], {"fuel": 1300.0}]], "clear_trees": [-14, -14, 14, 14],
		"laid": {"at": "tools:fireplace", "lay": CAMPFIRE_FOOD, "closed": true}},
	# Laying things into a store by its recipes (decision 230, backlog 2с item 2): the craft tab at the fermenting
	# barrel with «apple juice → barrel» chosen, and the barrel opened after juice and kvass wort were laid in.
	"craft-put-barrel": {"time": 0.42, "season": 1, "touch": true, "craft": true, "barrel": true, "recipe": "plants:put_apple_juice"},
	"craft-put-barrel-open": {"time": 0.42, "season": 1, "touch": true, "craft": true, "barrel": true,
		"put_in": [["plants:put_apple_juice", 3], ["plants:put_kvass_wort", 2]]},
	"craft-dry": {"time": 0.42, "season": 1, "touch": true, "craft": true, "dry": true, "recipe": "materials:leather"},
	# Stew (backlog 2b.2): the four bowls lying among what they are boiled of, a bowl in the
	# hand; the bag with a bowl chosen (its card: food, water, warmth); the recipe of meat stew.
	"stew": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"hands": {"tool": "animals:meat_stew", "facing": "s", "stay": true},
		"drops": ["plants:turnip", "plants:carrot", "plants:vegetable_stew", "plants:mushroom", "plants:mushroom_stew",
			"animals:raw_meat", "animals:meat_stew", "animals:cod", "animals:fish_soup", "tools:pot"]},
	"stew-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 2,
		"fill": [["plants:vegetable_stew", 2], ["plants:mushroom_stew", 2], ["animals:meat_stew", 2], ["animals:fish_soup", 2], ["tools:pot", 1]]},
	"craft-stew": {"time": 0.42, "season": 1, "touch": true, "craft": true, "recipe": "animals:meat_stew"},
	# Dried fruit (backlog 2в.1): dried berries, dried mushrooms and pastila lying among what they are dried of, pastila
	# in the hand; the bag with them (pastila chosen: its card); the recipe of cranberry pastila at the drying rack.
	"dried-fruit": {"time": 0.42, "season": 1, "weather": "clear", "clearing": true, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4},
		"hands": {"tool": "plants:pastila", "facing": "s", "stay": true},
		"drops": ["plants:blueberry", "plants:dried_berries", "plants:mushroom", "plants:dried_mushrooms", "plants:apple", "plants:pastila",
			"plants:cranberry", "plants:dried_berries", "plants:dried_mushrooms"]},
	"dried-fruit-bag": {"time": 0.45, "season": 1, "bag": true, "slot": 2,
		"fill": [["plants:dried_berries", 12], ["plants:dried_mushrooms", 6], ["plants:pastila", 4], ["plants:apple", 3], ["plants:cranberry", 8]]},
	"craft-dried-fruit": {"time": 0.42, "season": 1, "touch": true, "craft": true, "dry": true, "skills": {"cook": 2, "craft": 2}, "recipe": "plants:pastila_from_cranberry"},
	# A bronze pickaxe at its strike, and the things of tin and bronze lying on the ground.
	"hands-bronze": {"time": 0.42, "season": 1, "clearing": true, "hands": {"tool": "tools:bronze_pickaxe", "facing": "e", "work": "chop", "strike": true},
		"drops": ["materials:tin_ore", "materials:tin_bar", "materials:raw_crucible", "materials:crucible", "materials:bronze_bar", "tools:bronze_axe",
			"tools:bronze_sword", "tools:bronze_scythe", "tools:bronze_shovel"]},
	# The precious metals: their ores, bars and blocks lying by copper and bronze to compare.
	"metals": {"time": 0.42, "season": 1, "clearing": true, "hands": {"tool": "tools:bronze_pickaxe", "facing": "e", "stay": true},
		"drops": ["materials:silver_ore", "materials:silver_bar", "materials:gold_ore", "materials:gold_bar", "materials:platinum_ore",
			"materials:platinum_bar", "materials:copper_bar", "materials:bronze_bar", "materials:silver_block", "materials:gold_block",
			"materials:platinum_block", "tools:bronze_axe"]},
	# The same with the player standing on the chest, by the front edge of its lid, and on
	# the workbench as far back as its planks hold.
	"stations-top": {"time": 0.42, "season": 1, "touch": true, "clearing": true, "fell": true, "craft": true, "closed": true,
		"on": ["tools:chest", Vector3(1.0, 1.5, 1.6)]},
	"bench-top": {"time": 0.42, "season": 1, "touch": true, "clearing": true, "fell": true, "craft": true, "closed": true,
		"on": ["tools:workbench", Vector3(1.0, 1.5, 0.2)]},
	# The death screen: dead of hunger by the spawn with a few things in the bag.
	"death": {"time": 0.42, "season": 1, "touch": true, "death": true},
	"death-pc": {"time": 0.42, "season": 1, "death": true},
	# A world where a death takes nothing, and one where it takes what is worn too («Настройки → Игра → Смерть»).
	"death-nothing": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_loss": "nothing"},
	"death-all": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_loss": "all", "death_look": "rings",
		"wear": ["tools:canvas_backpack", "tools:straw_hat", "tools:linen_shirt", "tools:linen_trousers"]},
	# The main menu from the death screen shows alone; the app sent to the background and back
	# keeps the death screen with no pause menu over it, and its respawn still works.
	"death-menu": {"time": 0.42, "season": 1, "touch": true, "death": true, "main_menu": "resume"},
	"death-away": {"time": 0.42, "season": 1, "touch": true, "death": true, "away": true},
	"death-away-revive": {"time": 0.42, "season": 1, "touch": true, "death": true, "away": true, "revive": true},
	# A full bag lost: its things scroll on the death screen.
	"death-full": {"time": 0.42, "season": 1, "touch": true, "death": true, "wear": "tools:canvas_backpack", "lose": [["resources:branch", 20],
		["resources:fiber", 9], ["plants:apple", 5], ["resources:flint", 3], ["materials:planks", 8],
		["animals:roasted_meat", 2], ["tools:wooden_shovel", 1], ["resources:stone", 14], ["resources:clay", 7],
		["materials:charcoal", 4], ["materials:cord", 2], ["materials:leather", 2], ["animals:bone", 3],
		["animals:hide", 1], ["animals:fat", 2], ["plants:moss", 6], ["plants:acorn", 11], ["resources:salt", 3],
		["materials:cloth", 2], ["materials:brick", 9], ["plants:currant", 12]]},
	# The falls of death (Player.DEATHS), the frames that follow the shot a tenth of a second apart.
	"death-fall-sit": {"time": 0.42, "season": 1, "death": true, "death_anim": "die_sit", "hud": false,
		"frames_every": 16, "frames_ms": 120},
	"death-fall-back": {"time": 0.42, "season": 1, "death": true, "death_anim": "die_back", "hud": false,
		"frames_every": 16, "frames_ms": 120},
	"death-fall-face": {"time": 0.42, "season": 1, "death": true, "death_anim": "die_face", "hud": false,
		"frames_every": 16, "frames_ms": 120},
	# A death's looks (DeathFx), each with its frames a twelfth of a second apart.
	"death-light": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "light", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-dust": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "dust", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-sepia": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "sepia", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-flowers": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "flowers", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-ghost": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "ghost", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-rings": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "rings", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-night": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "night", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-moths": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "moths", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-leaves": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "leaves", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-snow": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "snow", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-stars": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "stars", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	"death-fog": {"time": 0.42, "season": 1, "touch": true, "death": true, "death_look": "fog", "death_step": 0.0833,
		"frames_every": 66, "frames_ms": 1},
	# Т4: come back at one's own fire or a teammate's.
	"death-fires": {"time": 0.42, "season": 1, "touch": true, "death": true, "fires": true},
	# With a bed of one's own set down: it comes first.
	"death-bed": {"time": 0.42, "season": 1, "touch": true, "death": true, "fires": true, "own_bed": true},
	# Back after that death beside the sack, glowing where the character fell.
	"sack": {"time": 0.42, "season": 1, "death": true, "revive": true},
	# A stranger's death's sack tells who died there and of what, as the cross will (2о item 6).
	"sack-words": {"time": 0.42, "season": 1, "touch": true, "death_sack": [5.0, -2.0, "Тихон", "animal:wolf"]},
	"sack-night": {"time": 0.95, "season": 1, "death": true, "revive": true},
	# The way back to it (2р item 5): the mark at the screen's edge; at night the light and the sparks towards it.
	"sack-way": {"time": 0.42, "season": 1, "touch": true, "sacks": [[140.0, -90.0]]},
	"sack-way-night": {"time": 0.97, "season": 1, "moon": 0.0, "touch": true, "at": [648, -866], "sacks": [[140.0, -90.0]],
		"way_back": [140.0, -90.0], "settle": true},
	# The interface: with a mouse, on a touch screen, with the statistics and the menu.
	"ui": {"time": 0.45, "season": 1, "stats": true},
	"ui-touch-stats": {"time": 0.45, "season": 1, "touch": true, "stats": true},
	"ui-touch-stats-page": {"time": 0.45, "season": 1, "touch": true, "stats": true, "stats_page": true},
	# The five interface sizes with a mouse («очень мелкий» to «крупный»).
	"ui-size-0": {"time": 0.45, "season": 1, "ui_size": 0},
	"ui-size-1": {"time": 0.45, "season": 1, "ui_size": 1},
	"ui-size-2": {"time": 0.45, "season": 1, "ui_size": 2},
	"ui-size-3": {"time": 0.45, "season": 1, "ui_size": 3},
	"ui-size-4": {"time": 0.45, "season": 1, "ui_size": 4},
	"pixel-size-0": {"time": 0.45, "season": 1, "settings": {"pixel_scale": 0}},
	"pixel-size-1": {"time": 0.45, "season": 1, "settings": {"pixel_scale": 1}},
	"pixel-size-2": {"time": 0.45, "season": 1, "settings": {"pixel_scale": 2}},
	"pixel-size-3": {"time": 0.45, "season": 1, "settings": {"pixel_scale": 4}},
	"pixel-size-4": {"time": 0.45, "season": 1, "settings": {"pixel_scale": 4}},
	# The camera turned (steps of 45 degrees to the left) and tilted (steps of a wall
	# 2 px shorter): by day among trees, and the camera buttons under the minimap.
	"fp-trees": {"time": 0.45, "season": 1, "touch": true, "trees": true, "fp": [0, -10]},
	"fp-trees-side": {"time": 0.45, "season": 1, "touch": true, "trees": true, "fp": [90, -5]},
	"fp-forest": {"time": 0.45, "season": 1, "touch": true, "forest": true, "fp": [0, -5]},
	"fp-hut": {"time": 0.45, "season": 1, "touch": true, "hut": true, "fp": [180, -10]},
	"fp-down": {"time": 0.45, "season": 1, "touch": true, "trees": true, "fp": [0, -60]},
	"fp-evening": {"time": 0.8, "season": 1, "touch": true, "forest": true, "fp": [180, 0]},
	"fp-lake": {"time": 0.42, "season": 1, "touch": true, "place": "lake", "fp": [0, -8]},
	# The perspective view (Settings.perspective) at 30°, 50° and 70° by the log cabin, grass hidden.
	"perspective-30": {"time": 0.4, "season": 1, "weather": "clear", "forest": true, "cabin": true, "put_fire": [3, 1], "hide": ["chunks: grass"], "hud": false, "perspective": 1},
	"perspective-50": {"time": 0.4, "season": 1, "weather": "clear", "forest": true, "cabin": true, "put_fire": [3, 1], "hide": ["chunks: grass"], "hud": false, "perspective": 2},
	"perspective-70": {"time": 0.4, "season": 1, "weather": "clear", "forest": true, "cabin": true, "put_fire": [3, 1], "hide": ["chunks: grass"], "hud": false, "perspective": 3},
	"fp-meadow": {"time": 0.42, "season": 1, "touch": true, "find": "meadow", "fp": [45, -5]},
	"turn-45": {"time": 0.45, "season": 1, "trees": true, "turn": 1},
	"turn-90": {"time": 0.45, "season": 1, "trees": true, "turn": 2},
	"turn-180": {"time": 0.45, "season": 1, "trees": true, "turn": 4},
	"turn-spin": {"time": 0.45, "season": 1, "trees": true, "spin": 22},
	"turn-trees": {"time": 0.45, "season": 1, "trees": true},
	"tilt-low": {"time": 0.45, "season": 1, "trees": true, "tilt": -2},
	"tilt-steep": {"time": 0.45, "season": 1, "trees": true, "tilt": 2},
	"tilt-lowest": {"time": 0.45, "season": 1, "trees": true, "tilt": -4},
	"tilt-steepest": {"time": 0.45, "season": 1, "trees": true, "tilt": 3},
	"turn-hut": {"time": 0.45, "season": 1, "hut": true, "turn": 3, "tilt": -1},
	"turn-ui": {"time": 0.45, "season": 1, "turn": 7, "tilt": 1, "touch": true},
	"turn-fire": {"time": 0.95, "season": 1, "moon": 0.0, "by_fire": Vector3(0.6, 0.0, -1.4), "fire_shadows": 1, "turn": 2},
	"turn-forest": {"time": 0.45, "season": 1, "forest": true, "turn": 4},
	"ui-touch": {"time": 0.45, "season": 1, "touch": true, "toast": true},
	# «Книга знаний» (decision 200): an early character's list, a recipe nearly known, a tool's card.
	"ui-book": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"]}},
	# The nearest steps over the things (decision 237): a forge and a copper bar had, the smith's level short; the first
	# minutes; beside the first step's card.
	"ui-book-steps": {"time": 0.45, "season": 1, "touch": true, "skills": {"gather": 3, "chop": 3, "craft": 3, "dig": 2, "smith": 1}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "core:campfire", "tools:workbench", "tools:stone_axe", "plants:raspberry", "tools:stone_pickaxe", "tools:flint_knife", "materials:planks", "resources:clay", "resources:dirt", "resources:sand", "animals:raw_meat", "animals:hide", "animals:bone", "animals:fat", "tools:kiln", "materials:brick", "materials:charcoal", "tools:chest", "tools:drying_rack", "materials:leather", "tools:bone_needle", "materials:copper_ore", "tools:forge", "materials:copper_bar"], "known": []}},
	"ui-book-steps-first": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone"], "known": []}},
	"ui-book-steps-pc": {"time": 0.45, "season": 1, "skills": {"gather": 3, "chop": 3, "craft": 3, "dig": 2, "smith": 1}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "core:campfire", "tools:workbench", "tools:stone_axe", "plants:raspberry", "tools:stone_pickaxe", "tools:flint_knife", "materials:planks", "resources:clay", "resources:dirt", "resources:sand", "animals:raw_meat", "animals:hide", "animals:bone", "animals:fat", "tools:kiln", "materials:brick", "materials:charcoal", "tools:chest", "tools:drying_rack", "materials:leather", "tools:bone_needle", "materials:copper_ore", "tools:forge", "materials:copper_bar"], "known": []}},
	# The newcomer's first day (decision 242): the first article of «Мир», three of its milestones done, the next one lit.
	"ui-book-first-day": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "core:campfire", "materials:cord", "tools:workbench"], "known": [], "tab": "world", "card": ["guide", "core:first_day"]}},
	# The «Вещи» tab's column of kinds: all, one kind chosen.
	"ui-book-kinds": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "tools:fish_trap", "tools:snare", "materials:charcoal", "materials:cloth", "materials:copper_ore", "materials:brick", "materials:planks", "plants:blueberry_bush", "plants:cattail_seeds", "plants:blueberry", "plants:cranberry", "materials:coral_beads", "tools:fiber_hat", "tools:straw_hat", "plants:bandage", "plants:poultice", "tools:fence", "tools:gate", "tools:fishing_rod", "tools:wooden_bow", "tools:torch", "tools:tallow_candle", "tools:chest", "tools:big_chest", "tools:drum", "tools:gusli"]}},
	"ui-book-kind-tools": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "tools:fish_trap", "tools:snare", "materials:charcoal", "materials:cloth", "materials:copper_ore", "materials:brick", "materials:planks", "plants:blueberry_bush", "plants:cattail_seeds", "plants:blueberry", "plants:cranberry", "materials:coral_beads", "tools:fiber_hat", "tools:straw_hat", "plants:bandage", "plants:poultice", "tools:fence", "tools:gate", "tools:fishing_rod", "tools:wooden_bow", "tools:torch", "tools:tallow_candle", "tools:chest", "tools:big_chest", "tools:drum", "tools:gusli"], "kind": "tools"}},
	"ui-book-kind-food": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "tools:fish_trap", "tools:snare", "materials:charcoal", "materials:cloth", "materials:copper_ore", "materials:brick", "materials:planks", "plants:blueberry_bush", "plants:cattail_seeds", "plants:blueberry", "plants:cranberry", "materials:coral_beads", "tools:fiber_hat", "tools:straw_hat", "plants:bandage", "plants:poultice", "tools:fence", "tools:gate", "tools:fishing_rod", "tools:wooden_bow", "tools:torch", "tools:tallow_candle", "tools:chest", "tools:big_chest", "tools:drum", "tools:gusli"], "kind": "food"}},
	"ui-book-search": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "search": "кам"}},
	"ui-book-almost": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "card": ["recipe", "?"]}},
	# With branches alone: the campfire's card, how to come by the thing it lacks; a stew, two things missing.
	"ui-book-missing": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:branch"], "known": [], "card": ["item", "core:campfire"]}},
	"ui-book-missing-two": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:branch", "core:campfire", "animals:raw_meat", "tools:waterskin_full"], "known": [], "card": ["item", "animals:meat_stew"]}},
	"ui-book-axe": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "items", "card": ["item", "tools:stone_axe"]}},
	"ui-book-ways-cider": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "plants:apple_juice", "plants:cider", "materials:amber", "tools:crayfish", "tools:crayfish_trap", "animals:ladybird", "core:rot", "plants:wasp_nest", "materials:copper_ore", "plants:ash", "core:campfire", "plants:apple_juice", "plants:vinegar", "resources:glass_bottle", "tools:lantern", "plants:snowman"], "tab": "items", "card": ["item", "plants:cider"]}},
	"ui-book-ways-bottle": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "plants:apple_juice", "plants:cider", "materials:amber", "tools:crayfish", "tools:crayfish_trap", "animals:ladybird", "core:rot", "plants:wasp_nest", "materials:copper_ore", "plants:ash", "core:campfire", "plants:apple_juice", "plants:vinegar", "resources:glass_bottle", "tools:lantern", "plants:snowman"], "tab": "items", "card": ["item", "resources:glass_bottle"]}},
	# Stage 2 (decision 200): the animals and plants met.
	"ui-book-animals": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "creatures"}},
	"ui-book-boar": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "creatures", "card": ["creature", "animals:boar"]}},
	# The «Мир» tab: the body's state, the skills (a row each), the world (2026-12-07); an article of the body, a skill's card.
	"ui-book-sections": {"time": 0.45, "season": 1, "touch": true, "skills": {"chop": 3, "craft": 2, "endure": 4}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "events": ["night", "hurt", "skill"], "tab": "world"}},
	"ui-book-health": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "world", "card": ["guide", "core:wounds"]}},
	"ui-book-stamina": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "world", "card": ["guide", "core:stamina"]}},
	"ui-book-skill": {"time": 0.45, "season": 1, "touch": true, "skills": {"chop": 3, "craft": 2, "endure": 4}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "world", "card": ["guide", "@core:chopping"]}},
	"ui-book-smithing": {"time": 0.45, "season": 1, "touch": true, "skills": {"smith": 2}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "materials:copper_ore", "materials:charcoal", "tools:forge", "materials:copper_bar", "materials:planks", "resources:sand"], "tab": "world", "card": ["guide", "@core:smithing"]}},
	"ui-book-hardiness": {"time": 0.45, "season": 1, "touch": true, "skills": {"chop": 3, "craft": 2, "endure": 4}, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "world", "card": ["guide", "@core:hardiness"]}},
	# Fish by hours and seasons (backlog 2г.15): at dawn in summer the fish list marks those biting, the pike's card
	# tells its hours and seasons, a catfish only seen asks to be caught, the article opens with the first catch.
	"ui-book-fish": {"time": 0.25, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "tools:fishing_rod", "tools:bait", "animals:perch", "animals:roach", "animals:pike", "animals:burbot", "animals:tench", "animals:salmon"], "creatures": {"animals:perch": ["seen"], "animals:roach": ["seen"], "animals:pike": ["seen"], "animals:catfish": ["seen"], "animals:cod": ["seen"], "animals:deer": ["seen", "fled"]}, "tab": "creatures"}},
	"ui-book-pike": {"time": 0.25, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "tools:fishing_rod", "tools:bait", "animals:perch", "animals:roach", "animals:pike", "animals:burbot", "animals:tench", "animals:salmon"], "creatures": {"animals:perch": ["seen"], "animals:roach": ["seen"], "animals:pike": ["seen"], "animals:catfish": ["seen"], "animals:cod": ["seen"], "animals:deer": ["seen", "fled"]}, "tab": "creatures", "card": ["creature", "animals:pike"]}},
	"ui-book-burbot": {"time": 0.25, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "tools:fishing_rod", "tools:bait", "animals:perch", "animals:roach", "animals:pike", "animals:burbot", "animals:tench", "animals:salmon"], "creatures": {"animals:perch": ["seen"], "animals:roach": ["seen"], "animals:pike": ["seen"], "animals:catfish": ["seen"], "animals:cod": ["seen"], "animals:deer": ["seen", "fled"]}, "tab": "creatures", "card": ["creature", "animals:burbot"]}},
	"ui-book-catfish": {"time": 0.25, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "tools:fishing_rod", "tools:bait", "animals:perch", "animals:roach", "animals:pike", "animals:burbot", "animals:tench", "animals:salmon"], "creatures": {"animals:perch": ["seen"], "animals:roach": ["seen"], "animals:pike": ["seen"], "animals:catfish": ["seen"], "animals:cod": ["seen"], "animals:deer": ["seen", "fled"]}, "tab": "creatures", "card": ["creature", "animals:catfish"]}},
	"ui-book-fish-hours": {"time": 0.25, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "tools:fishing_rod", "tools:bait", "animals:perch", "animals:roach", "animals:pike", "animals:burbot", "animals:tench", "animals:salmon"], "creatures": {"animals:perch": ["seen"], "animals:roach": ["seen"], "animals:pike": ["seen"], "animals:catfish": ["seen"], "animals:cod": ["seen"], "animals:deer": ["seen", "fled"]}, "events": ["fish"], "tab": "world", "card": ["guide", "animals:fish_hours"]}},
	"ui-book-plants": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants"}},
	"ui-book-oak": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants", "card": ["plant", "plants:oak"]}},
	"ui-book-raspberry": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants", "card": ["plant", "plants:raspberry"]}},
	"ui-book-clover": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants", "card": ["plant", "plants:clover"]}},
	"ui-book-flowers": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants", "card": ["plant", "plants:flowers"]}},
	"ui-book-birch": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "plants", "card": ["plant", "plants:birch"]}},
	"ui-book-animals-pc": {"time": 0.45, "season": 1, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire", "animals:perch"], "creatures": {"animals:boar": ["seen", "bit", "killed"], "animals:rabbit": ["seen", "fled"], "animals:deer": ["seen", "fled", "killed"], "animals:crow": ["seen"], "animals:sparrow": ["seen", "fled"], "animals:wolf": ["seen", "bit"], "animals:perch": ["seen"]}, "plants": {"plants:oak": ["seen", "gathered"], "plants:birch": ["seen"], "plants:raspberry": ["seen", "gathered"], "plants:clover": ["seen"], "plants:flowers": ["seen", "gathered"], "plants:nettle": ["seen"]}, "tab": "creatures", "card": ["creature", "animals:perch"]}},
	# What was told on the screen, by days; the page of a pickup of several things; beside the list.
	"ui-book-notices": {"time": 0.45, "season": 1, "day": 12, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "core:campfire"], "creatures": {"animals:wolf": ["seen", "bit"], "animals:deer": ["seen"]}, "events": ["night", "campfire", "skill"], "tab": "messages", "told": NOTICES}},
	"ui-book-notice-things": {"time": 0.45, "season": 1, "day": 12, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "core:campfire"], "creatures": {"animals:wolf": ["seen", "bit"], "animals:deer": ["seen"]}, "events": ["night", "campfire", "skill"], "tab": "messages", "told": NOTICES, "card": ["message", "got"]}},
	"ui-book-notices-pc": {"time": 0.45, "season": 1, "day": 12, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "core:campfire"], "creatures": {"animals:wolf": ["seen", "bit"], "animals:deer": ["seen"]}, "events": ["night", "campfire", "skill"], "tab": "messages", "told": NOTICES}},
	# Stage 3: the articles on how the world works, opened by the events lived through.
	"craft-new": {"time": 0.42, "season": 1, "touch": true, "craft": true, "new_recipes": 3},
	"ui-book-locked": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "materials:planks", "materials:copper_bar", "tools:anvil"], "known": [], "tab": "items", "card": ["item", "tools:copper_axe"]}},
	"ui-book-skills": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire", "tools:stone_axe"], "events": ["night", "hungry", "skill"], "tab": "world", "card": ["guide", "core:skills"]}},
	"ui-book-axe-skill": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe"], "tab": "items", "card": ["item", "tools:stone_axe"]}},
	"ui-book-world": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire"], "events": ["night", "hungry", "cold", "wet", "rain", "hurt", "campfire", "station"], "tab": "world"}},
	"ui-book-night": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire"], "events": ["night", "hungry", "cold", "wet", "rain", "hurt", "campfire", "station"], "tab": "world", "card": ["guide", "core:night"]}},
	# The loading screen's tips by topics, and the tips of one.
	"ui-book-tips": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire"], "tab": "tips"}},
	"ui-book-tips-topic": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire"], "tab": "tips", "card": ["guide", "core:tips_travel"]}},
	"ui-book-tips-pc": {"time": 0.45, "season": 1, "book": {"seen": ["resources:fiber", "campfire"], "tab": "tips"}},
	# Herbal tea: the cards of the two teas (what they do, how they are brewed) and of thyme.
	"ui-book-thyme-tea": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "campfire", "tools:pot", "tools:drying_rack", "tools:waterskin", "tools:waterskin_full", "plants:thyme", "plants:mint", "plants:dried_thyme", "plants:dried_mint", "plants:thyme_tea", "plants:mint_tea"], "tab": "items", "card": ["item", "plants:thyme_tea"]}},
	"ui-book-mint-tea": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "campfire", "tools:pot", "tools:drying_rack", "tools:waterskin", "tools:waterskin_full", "plants:thyme", "plants:mint", "plants:dried_thyme", "plants:dried_mint", "plants:thyme_tea", "plants:mint_tea"], "tab": "items", "card": ["item", "plants:mint_tea"]}},
	"ui-book-dried-thyme": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "campfire", "tools:pot", "tools:drying_rack", "tools:waterskin", "tools:waterskin_full", "plants:thyme", "plants:mint", "plants:dried_thyme", "plants:dried_mint", "plants:thyme_tea", "plants:mint_tea"], "tab": "items", "card": ["item", "plants:dried_thyme"]}},
	"ui-book-thyme": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "campfire", "tools:pot", "tools:drying_rack", "tools:waterskin", "tools:waterskin_full", "plants:thyme", "plants:mint", "plants:dried_thyme", "plants:dried_mint", "plants:thyme_tea", "plants:mint_tea"], "plants": {"plants:thyme": ["seen", "gathered"], "plants:mint": ["seen", "gathered"]}, "tab": "plants", "card": ["plant", "plants:thyme"]}},
	"ui-book-tea-guide": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire"], "events": ["night", "cold"], "tab": "world", "card": ["guide", "plants:herbal_tea"]}},
	# Fossils: the article opened by the first fossil and the cards of the bone and the leaf's imprint.
	"ui-book-fossils": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire", "materials:ammonite", "materials:fossil_bone", "materials:leaf_fossil"], "events": ["night", "fossil"], "tab": "world", "card": ["guide", "materials:fossils"]}},
	"ui-book-fossil-bone": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire", "materials:ammonite", "materials:fossil_bone", "materials:leaf_fossil"], "events": ["fossil"], "tab": "items", "card": ["item", "materials:fossil_bone"]}},
	"ui-book-leaf-fossil": {"time": 0.45, "season": 1, "touch": true, "book": {"seen": ["resources:fiber", "campfire", "materials:ammonite", "materials:fossil_bone", "materials:leaf_fossil"], "events": ["fossil"], "tab": "items", "card": ["item", "materials:leaf_fossil"]}},
	"ui-book-pc": {"time": 0.45, "season": 1, "book": {"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord", "tools:workbench", "tools:stone_axe", "resources:clay", "campfire"], "tab": "stations", "card": ["item", "tools:workbench"]}},
	"ui-menu": {"time": 0.45, "season": 1, "touch": true, "menu": true},
	# The world behind the pause blurred and darkened, and the same view without it.
	"menu-blur": {"time": 0.45, "season": 1, "menu": true, "hide": ["chunks: grass"]},
	"menu-blur-off": {"time": 0.45, "season": 1, "hide": ["chunks: grass"]},
	# Teams (decision 50): a member's name in the team's colour, a tapped player's card,
	# an invitation, the pause's window «Команда».
	"people-away": {"time": 0.45, "season": 1, "find": "meadow", "team": "away", "hide": ["chunks: grass"]},
	"people-away-gif": {"time": 0.45, "season": 1, "find": "meadow", "team": "away", "hide": ["chunks: grass"], "frames_every": 40, "frames_ms": 100},
	"team-person": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "person"},
	"team-person-hidden": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "person", "hidden": [[3, "Вова"]]},
	"people-looks": {"time": 0.45, "season": 1, "find": "meadow", "team": "looks", "hide": ["chunks: grass", "chunks: crowns", "chunks: crown shadows"]},
	# The looks of a life lived (LooksLife) side by side, nearest row first: the builds bare and
	# dressed; the tan's steps on a light and a dark skin; the hair growing; a beard growing.
	"people-life": {"time": 0.45, "season": 1, "weather": "clear", "place": "meadow", "team": "looks", "hud": false, "settings": {"pixel_scale": 4}, "hide": ["chunks: grass"],
		"people_looks": [
			[{"build": "thin"}, {"build": "normal"}, {"build": "stocky"}, {"build": "thin", "dressed": true}, {"build": "normal", "dressed": true}, {"build": "stocky", "dressed": true}],
			[{"skin": 1}, {"skin": 1, "tan": 1}, {"skin": 1, "tan": 2}, {"skin": 4}, {"skin": 4, "tan": 1}, {"skin": 4, "tan": 2}],
			[{"hair": "buzz"}, {"hair": "short"}, {"hair": "bob"}, {"hair": "long"}, {"hair": "mohawk", "hair_colour": 6}, {"hair": "short", "hair_colour": 6}],
			[{"face": ""}, {"face": "stubble"}, {"face": "beard"}, {"face": "long_beard"}, {"face": "moustache", "hair_colour": 0}, {"face": "beard", "hair_colour": 0}]]},
	"team-torches": {"time": 0.95, "season": 1, "moon": 0.0, "find": "meadow", "team": "torches"},
	"team-chat": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat"},
	"chat-phrases": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat", "chat_phrases": true},
	"chat-lines": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat", "toast": true, "chat_lines": true},
	"trade-window": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "trade"},
	"trade-agree": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "trade_agree"},
	"trade-ask": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "trade_ask"},
	# The asks of other players (AskList) in each place of the setting «Запросы».
	"asks-top": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat", "toast": true, "chat_lines": true, "asks": 0},
	"asks-left": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat", "toast": true, "chat_lines": true, "asks": 1},
	"asks-bottom": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "chat", "toast": true, "chat_lines": true, "asks": 2},
	"team-asks": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "panel", "team_panel": true, "asks": 0},
	"duel-ask": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_ask"},
	"duel-count": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_count"},
	"duel-fight": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_fight"},
	"duel-hurry": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_hurry"},
	"duel-film": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_film", "duel_film": 20,
		"frames_every": 210, "frames_ms": 0},
	"duel-film-lost": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "duel_film", "duel_film": 20,
		"duel_end": "lost", "frames_every": 210, "frames_ms": 0},
	"duel-host-settings": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 2, "host_scroll": 300},
	"team-invite": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "invite"},
	"team-panel": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "panel", "team_panel": true},
	# Teammates on the map: Боря near, Гена far to the north-east beyond the minimap's edge.
	"team-map": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "map", "map": true, "map_zoom": 4},
	"team-minimap": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "map"},
	"land": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": false},
	# The boundary post close, its shadow on the grass in the afternoon sun.
	# The action button's label by what is in front: water to drink with bare hands.
	"label-drink": {"time": 0.45, "season": 1, "touch": true, "place": "lake", "face_water": true},
	# The user's spot: a berry bush in front over a cave lake, the button gathers, not drinks.
	"label-over-cave-water": {"time": 0.45, "season": 1, "touch": true, "at": [-1396, -260], "face": "e", "thirst": 20.0,
		"hide": ["chunks: grass"], "world": [524537521, {"biomes": 1, "cave_shape": 1, "caves": 1, "climate": 1, "landscape": 1,
		"mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 0, "water": 1}]},
	"post-close": {"time": 0.6, "season": 1, "find": "meadow", "land": false},
	"post-snow": {"time": 0.36, "season": 3, "find": "meadow", "land": false},
	"land-paint": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": true},
	"land-rights": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": false, "rights": true},
	"land-home": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": false, "land_home": 5.0, "rights": true},
	"land-colors": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": false, "rights": true, "land_end": true},
	"land-decay": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "land": false, "decay": true},
	# «Не подбирать» (backlog 2л.2): earth marked in the bag (lit button, red crosses on the cells of earth and stone);
	# the settings' «Автоподбор» with the list and the button that takes the marks off.
	"pickup-skip-bag": {"time": 0.45, "season": 1, "touch": true, "bag": true, "slot": 0,
		"pickup_skip": ["resources:dirt", "resources:stone"],
		"fill": [["resources:dirt", 14], ["resources:stone", 9], ["resources:branch", 4], ["plants:apple", 3], ["tools:stone_axe", 1]]},
	# «Избранное»: apples, the trophy pike and earth marked (gold stars at the cells' top left, after the trophy's cup
	# cup and the «Не подбирать» cross), the bag sorted by kind past the hotbar row: their stacks first.
	"favourites-bag": {"time": 0.45, "season": 1, "touch": true, "bag": true, "slot": 8, "bag_sort": "kind",
		"pickup_skip": ["resources:dirt"], "favourites": ["plants:apple", "animals:pike", "resources:dirt"],
		"fill": [["tools:fishing_rod", 1], ["resources:branch", 4], ["resources:stone", 9], ["animals:roach", 4], ["resources:fiber", 6],
			["tools:stone_axe", 1], ["resources:clay", 5], ["animals:perch", 2], ["resources:dirt", 14], ["plants:raspberry", 6],
			["animals:pike", 1, "9840|randomboy"], ["plants:apple", 3]]},
	"pickup-skip-settings": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "menu_scroll": 200,
		"pickup_skip": ["resources:dirt", "resources:stone"]},
	"ui-settings": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings"},
	# The main options, the rest folded under their strip, as the game comes: «Настройки», the tab of the controls,
	# «Тестирование» and a server's; `-open` with the rest open.
	"ui-main-settings": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "main_options": true},
	"ui-main-controls": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "controls",
		"main_options": true},
	"ui-main-other": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"main_options": true},
	"ui-main-open": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "interface",
		"main_options": true, "open_part": true},
	"ui-main-test": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "player", "main_options": true},
	"ui-main-host": {"time": 0.42, "season": 1, "touch": true, "main_menu": "host", "host_tab": 2, "main_options": true},
	"ui-main-host-open": {"time": 0.42, "season": 1, "touch": true, "main_menu": "host", "host_tab": 2, "main_options": true,
		"open_part": true},
	# The novelty marks (NewsMarks): the pause's way dots, the interface tab's marked rows, «Что нового».
	"ui-news-pause": {"time": 0.45, "season": 1, "touch": true, "menu": true, "news_all": true},
	"ui-news-interface": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings",
		"section": "interface", "news_all": true},
	"ui-news-kinds": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings",
		"section": "interface", "news_all": true, "news_table": {
			"settings/interface/interface_size": ["new", "2026-12-21"],
			"settings/interface/minimap": ["better", "2026-12-21"],
			"settings/interface/windows": ["changed", "2026-12-21"],
			"settings/interface/fade_when_idle": ["fix", "2026-12-21"],
			"settings/interface/news_marks": ["fast", "2026-12-21"],
			"settings/graphics/quality": ["better", "2026-12-21"],
			"settings/other/language": ["changed", "2026-12-20"]}},
	"ui-news-changes": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "changes_tab": "all",
		"news_all": true},
	"ui-news-host": {"time": 0.42, "season": 1, "touch": true, "main_menu": "host", "host_tab": 2, "news_all": true},
	"ui-test": {"time": 0.45, "season": 1, "touch": true, "test": true},
	# «Настройки → Игра», «Автоматические действия» under «Упрощённый режим», in Russian: as they come, all on.
	"ui-settings-auto": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "game",
		"lang": "ru", "menu_scroll": 225},
	"ui-settings-auto-on": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "game",
		"lang": "ru", "menu_scroll": 225, "simple_mode": true},
	"ui-settings-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings"},
	# The graphics section of the settings: the quality preset over the settings by hand.
	# «Настройки → Игра», scrolled to its end: «Стройка».
	"ui-settings-building": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "game",
		"menu_end": true},
	"ui-settings-graphics": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "graphics"},
	# The end of «Графика»: the retro screen's rows, the aberration on and the soft glow weak.
	"ui-settings-retro": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "graphics",
		"menu_end": true, "settings": {"chroma": true, "soft_glow": 1}},
	# «Другое» with «Сохранения» on top (SavesFile): as it opens, and its buttons at work and done.
	"ui-settings-saves": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"saves_file": true},
	"ui-settings-saves-busy": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"saves_file": true, "saves_told": [["export_saves", "[packing_saves_d]", [40], null],
			["import_saves", "[saves_imported_d_kept_d]", [3, 1], true]]},
	"ui-settings-saves-done": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"saves_file": true, "saves_told": [["export_saves", "[saves_exported_d_s]", [3, "2.4"], true],
			["import_saves", "[not_a_file_of_saves]", [], false]]},
	"ui-settings-saves-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "other", "saves_file": true},
	"ui-settings-graphics-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "graphics"},
	# «Клавиши» (KeysPage): the page from the controls' tab, a key waited for, a key taken
	# from another action; the help in the corner as bound.
	"ui-keys-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "controls", "key_page": []},
	"ui-keys-wait-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "controls",
		"key_page": [["jump", 0, 0]]},
	"ui-keys-taken-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "controls",
		"key_page": [["jump", 0, KEY_F]]},
	"ui-keys-help-pc": {"time": 0.45, "season": 1, "help": true},
	# Its bottom: the effects by kind, then fog and haze.
	# The game page's top: «Время и погода», the day's and the season's length (2026-12-04).
	"ui-settings-game": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "game"},
	# The game page's end: «Стройка», things from the bag by blueprint or at once (2026-11-26).
	"ui-settings-game-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "game", "menu_end": true},
	"ui-settings-effects": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "graphics", "menu_end": true},
	"ui-test-pc": {"time": 0.45, "season": 1, "menu": true, "page": "test"},
	# The world tab's end: «Переезд» (moving house to another world: where to, near which columns, the radius, a copy).
	"ui-test-world-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "world",
		"menu_end": true},
	# The playtest page's other tabs: the player's switches and the tools button, debugging.
	"ui-test-player": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "player"},
	"ui-test-player-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "player",
		"menu_end": true},
	# The same with «Сохранить» pressed: lit green while the switches are as saved.
	"ui-test-player-kept": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "player",
		"menu_end": true, "press": ["_keep"]},
	"ui-test-debug": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug"},
	"ui-test-server": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "server"},
	# «Тестирование» on a server (`on_server`, Config.cheats): its host's «Сервер» with the setting for chosen players;
	# what a guest it lets cheat has (the button and the line in the chat, the pause menu, the three tabs), and one in the
	# developer mode it does not.
	"cheats-host": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "server",
		"on_server": "host", "host_players": ["Лиса", "Миша", "Оля"], "host_away": ["Гоша"],
		"host_commands": ["cheats listed", "cheats add Лиса"], "menu_end": true},
	"cheats-let-hud": {"time": 0.45, "season": 1, "touch": true, "on_server": "let"},
	"cheats-let-pause": {"time": 0.45, "season": 1, "touch": true, "menu": true, "on_server": "let"},
	"cheats-let-world": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "world",
		"on_server": "let"},
	"cheats-let-player": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "player",
		"on_server": "let"},
	"cheats-refused": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "world",
		"on_server": "refused"},
	# The same on a server for checking, its end: the test mod (decision 189). The last shot of a run: the game stays «joined».
	"ui-test-server-mod": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "server",
		"playtest": true, "menu_end": true},
	# «Редакторы» of the main menu (MenuPages.EDITORS): the page, then each editor with the work it opens; the content
	# editor's own are `editor-*`.
	"editors": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors"},
	"editors-models": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "models"},
	"editors-melodies": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "music"},
	"editors-music": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "music", "desk_tab": 2},
	"editors-paintings": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "pictures"},
	"editors-rugs": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "pictures", "desk_group": "rug"},
	"editors-banners": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "pictures", "desk_group": "banner"},
	"editors-painter": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "pictures", "desk_open": true},
	"editors-books": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "books"},
	"editors-book": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "books", "desk_open": true},
	"editors-looks": {"time": 0.42, "season": 1, "touch": true, "main_menu": "editors", "desk": "looks"},
	# «Мои работы на устройстве» in a world, over the painter, a book and the melodies.
	"works-pictures": {"time": 0.4, "season": 1, "weather": "clear", "settle": true, "gallery": true, "touch": true,
		"paint_window": "tools:canvas_small", "works": true},
	"works-books": {"time": 0.42, "season": 1, "find": "meadow", "touch": true,
		"book_window": {"cover": "plants:dye_red", "title": "Рыбный пирог", "body": "Взять две рыбы и муку.", "map": true}, "works": true},
	"works-melodies": {"time": 0.42, "season": 1, "clearing": true, "touch": true, "music": {"tab": 1}, "works": true},
	# The content editor.
	"editor-items": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "items", "editor_mod": "my_mod"},
	"editor-wolf": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "edit": {"mass": "46.0"}, "edit_check": true},
	"editor-close-ask": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "edit": {"mass": "46.0"}, "close_ask": true},
	"editor-wolf-wrong": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "edit": {"sight": "-3"}, "edit_check": true},
	"editor-copy-row": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "copy": "dog"},
	"editor-dog": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "copy": "dog", "copy_make": true, "texts": {"title": "Dog", "description": "A tame wolf"},
		"edit_check": true},
	"editor-picture": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "creatures", "record": "animals:wolf",
		"editor_mod": "my_mod", "picture": ["sprite", "res://content/animals/fox/sprites/creatures/fox.png"], "scroll_to": "walk"},
	"editor-zips": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "items", "editor_mod": "my_mod",
		"zips": true},
	"editor-voxel": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "items", "record": "tools:workbench",
		"editor_mod": "my_mod", "voxel": "model", "voxel_level": 4, "voxel_paint": [[2, 2], [3, 2], [4, 2], [5, 2], [5, 3]]},
	"editor-voxel-new": {"time": 0.45, "season": 1, "touch": true, "main_menu": "editors", "editor": "items", "record": "resources:stone",
		"editor_mod": "my_mod", "voxel": "model", "voxel_paint": [[6, 6], [7, 6], [8, 6], [9, 6], [6, 7], [7, 7], [8, 7], [9, 7]],
		"voxel_save": true},
	# «Витрина интерфейса» (UiGallery), each of its tabs.
	"ui-gallery-buttons": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "buttons"},
	"ui-gallery-buttons-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "buttons",
		"gallery_scroll": 9999},
	"ui-gallery-tabs": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "tabs"},
	"ui-gallery-windows": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "windows"},
	# The asks of other players (AskCard): a team, a trade, a duel, and a player's card.
	"ui-gallery-asks": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "windows",
		"gallery_scroll": 9999},
	"ui-gallery-full": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "windows",
		"sample": true},
	# The test window of the rule «one streak to a line» (GlintLines), the sun low on the right.
	"ui-gallery-light": {"time": 0.36, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "windows",
		"light_window": true},
	# The words at the gallery's own tabs and button (Callouts).
	"ui-gallery-callouts": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "windows",
		"callouts": true},
	"ui-gallery-rows": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "rows"},
	"ui-gallery-slots": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "slots"},
	"ui-gallery-slots-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "slots",
		"gallery_scroll": 9999},
	"ui-gallery-dots": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "dots"},
	"ui-gallery-fields": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "fields"},
	"screen-fx": {"time": 0.45, "season": 1, "touch": true, "screen_fx": {}},
	"screen-fx-bloom": {"time": 0.42, "season": 0, "weather": "clear", "place": "steppe", "touch": true, "lang": "ru",
		"screen_fx": {"rare": "biomes:tulip_bloom", "wait": 6.0}},
	"screen-fx-fire": {"time": 0.8, "season": 1, "weather": "clear", "place": "forest", "touch": true, "lang": "ru",
		"screen_fx": {"fire": true, "scroll": 250, "wait": 6.0}},
	"screen-fx-nature": {"time": 0.95, "season": 1, "weather": "clear", "touch": true, "lang": "ru",
		"screen_fx": {"hold": [["scene", "hold_wisps", true]], "scroll": 440, "wait": 9.0}},
	"screen-fx-weather": {"time": 0.45, "season": 1, "touch": true, "screen_fx": {"scroll": 300, "wait": 3.0,
		"hold": [["air", "drops", 1.0], ["air", "frost", 1.0]]}},
	"screen-fx-death": {"time": 0.45, "season": 1, "touch": true, "screen_fx": {"look": "flowers", "wait": 3.0}},
	"screen-fx-dream": {"time": 0.45, "season": 1, "touch": true, "screen_fx": {"scroll": 640, "wait": 4.0,
		"hold": [["view", "dream", 1.0]]}},
	"screen-fx-heart": {"time": 0.45, "season": 1, "touch": true, "screen_fx": {"scroll": 120, "wait": 2.0,
		"hold": [["body", "heart", 0.8], ["body", "cold", 1.0]]}},
	"screen-fx-idle": {"time": 0.45, "season": 1, "clearing": true, "touch": true, "screen_fx": {"scroll": 9999, "wait": 3.0,
		"hold": [["fade", "aod", true]]}},
	"ui-gallery-vibration": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "vibration"},
	"ui-gallery-vibration-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "vibration",
		"gallery_scroll": 9999},
	"ui-gallery-lists": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "lists"},
	"ui-gallery-look": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "debug", "gallery": "look"},
	# «Конфиденциальность» in the settings' «Другое», the consent asked for «Помощь в улучшении»
	# (ConsentWindow), the policy; «Другое» with the consents, its «Отладка», and the journal's
	# windows on each tab.
	"ui-privacy": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other"},
	"ui-privacy-ask": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"ask": "improve"},
	"ui-privacy-ask-analytics": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings",
		"section": "other", "ask": "analytics"},
	"ui-privacy-policy": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "privacy"},
	"ui-privacy-debug": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"consent": true},
	"ui-analytics": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "analytics", "consent": true},
	"ui-analytics-freezes": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "analytics",
		"section": "freezes", "freezes": true, "consent": true},
	"ui-analytics-errors": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "analytics",
		"section": "errors", "consent": true, "warnings": ["the server answered late: 2300 ms", "the server answered late: 2300 ms"]},
	"ui-analytics-last": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "analytics", "section": "last",
		"consent": true},
	"ui-details": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "details", "consent": true},
	"ui-details-journal": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "details", "section": "journal",
		"consent": true},
	"ui-details-marks": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "details", "section": "reports",
		"consent": true, "mark": "the tree did not fall"},
	"ui-details-settings": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "details", "section": "values",
		"consent": true},
	"ui-details-mods": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "details", "section": "mods",
		"consent": true},
	# «Что рисуется» (RenderToggles), and the world with the crowns and their shadows hidden.
	"ui-parts": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "parts"},
	"parts-no-crowns": {"time": 0.45, "season": 1, "touch": true, "hide": ["chunks: crowns", "chunks: crown shadows"]},
	# Two-figure counts on the tabs; «Скопировать» tapped (green), «Очистить журнал» once (red).
	"ui-freezes-press": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "analytics", "section": "freezes",
		"freezes": true, "consent": true, "many": 12, "press": ["copy_tab", "clear"]},
	"ui-defaults-ask": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "press": ["defaults_button"]},
	# The screen's answer to a hurt (red edges, the number over the head), and to a heal with food.
	"ui-hurt": {"time": 0.45, "season": 1, "touch": true, "body": "hurt"},
	"ui-fed": {"time": 0.45, "season": 1, "touch": true, "body": "fed"},
	"ui-changes": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "changes"},
	# The interface a step smaller and the joystick and buttons the smallest.
	"ui-small": {"time": 0.45, "season": 1, "touch": true, "ui_size": 1, "control_size": 0},
	"ui-settings-big": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "ui_size": 4},
	# The music and the sounds on one tab, each under its strip.
	"ui-settings-sound": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "sound"},
	# A toast is drawn over a window and its shade.
	"ui-toast-over-window": {"time": 0.45, "season": 1, "touch": true, "toast": true, "menu": true, "page": "settings"},
	# The interface section of the settings, and the corner of the HUD by its settings:
	# the minimap small or large, the level and camera buttons hidden.
	"ui-settings-interface": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "interface"},
	"ui-settings-interface-end": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "interface", "menu_end": true},
	"ui-settings-interface-pc": {"time": 0.45, "season": 1, "menu": true, "page": "settings", "section": "interface"},
	"ui-minimap-small": {"time": 0.45, "season": 1, "touch": true, "settings": {"minimap_size": 0}},
	"ui-minimap-large": {"time": 0.45, "season": 1, "touch": true, "settings": {"minimap_size": 2}},
	"ui-corner-hidden": {"time": 0.45, "season": 1, "touch": true, "settings": {"level_buttons": false, "camera_buttons": false}},
	# The camera cross folded into one button under the minimap (its right edge on the map's), opened by a
	# tap, and the view zoomed by two fingers a step out and two in.
	"ui-cross-folded": {"time": 0.45, "season": 1, "touch": true},
	"ui-cross-opened": {"time": 0.45, "season": 1, "touch": true, "cross_open": true},
	# The photo mode's button right of the folded cross, alone with the camera buttons hidden, or
	# hidden; the level column folded into one button and opened by a tap.
	"ui-photo-alone": {"time": 0.45, "season": 1, "touch": true, "settings": {"camera_buttons": false}},
	"ui-photo-hidden": {"time": 0.45, "season": 1, "touch": true, "settings": {"photo_button": false}},
	"ui-photo-hidden-opened": {"time": 0.45, "season": 1, "touch": true, "cross_open": true, "settings": {"photo_button": false}},
	"ui-level-folded": {"time": 0.45, "season": 1, "touch": true, "settings": {"level_folded": true}},
	"ui-level-folded-opened": {"time": 0.45, "season": 1, "touch": true, "level_open": true, "settings": {"level_folded": true}},
	"ui-zoom-out": {"time": 0.45, "season": 1, "touch": true, "settings": {"pixel_scale": 1}},
	"ui-zoom-in": {"time": 0.45, "season": 1, "touch": true, "settings": {"pixel_scale": 4}},
	# The first screen (the world to make) and the whole map of what is explored.
	"ui-setup-character": {"time": 0.45, "season": 1, "touch": true, "setup": "character"},
	"ui-setup-looks": {"time": 0.45, "season": 1, "touch": true, "setup": "character",
		"looks": {"build": "thin", "skin": 6, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles", "on_face": "earrings"}},
	"ui-setup": {"time": 0.45, "season": 1, "touch": true, "setup": true},
	"ui-setup-start": {"time": 0.45, "season": 1, "touch": true, "setup": true, "start": "biomes:taiga"},
	"ui-setup-starts": {"time": 0.45, "season": 1, "touch": true, "setup": "start", "start": "biomes:taiga"},
	# A player who has been in some biomes, and one who has seen the usual start alone.
	"ui-setup-starts-some": {"time": 0.45, "season": 1, "touch": true, "setup": "start", "start": "biomes:pine_wood",
		"known": ["biomes:beach", "biomes:forest", "biomes:swamp", "biomes:steppe", "biomes:pine_wood", "biomes:taiga"]},
	"ui-setup-starts-newcomer": {"time": 0.45, "season": 1, "touch": true, "setup": "start", "known": []},
	"ui-setup-moved": {"time": 0.45, "season": 1, "touch": true, "setup": true, "map_moves": [[1, 0], [0, 1]]},
	"ui-setup-mods": {"time": 0.45, "season": 1, "touch": true, "setup": "mods"},
	# The page of one mod: a row per bundle (its animals), each switched on its own.
	"ui-setup-mod": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:animals"},
	"ui-setup-mod-plants": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:plants"},
	"ui-setup-mod-resources": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:resources"},
	"ui-setup-mod-tools": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:tools"},
	"ui-setup-mod-sounds": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:sounds"},
	"ui-setup-mod-biomes": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:biomes"},
	# The tools without the fibre's bundle: under each one left out, what it lacks, to the fibre.
	"ui-setup-mod-left-out": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:tools", "mods_off": "resources/fiber"},
	# How many go out with a bundle after its name, and how many are out without the fibre (its own page).
	"ui-setup-mod-goes": {"time": 0.45, "season": 1, "touch": true, "setup": "mod:resources", "mods_off": "resources/fiber"},
	"ui-map": {"time": 0.45, "season": 1, "touch": true, "map": true},
	# The workbench, kiln, chest and campfire by the spawn marked on the map, close up.
	"ui-map-marks": {"time": 0.45, "season": 1, "touch": true, "craft": true, "closed": true, "map": true, "map_zoom": 8},
	# The sacks of two deaths: one near, marked on the map and the minimap, and one far
	# beyond the minimap's edge, kept at its edge.
	# The crosses where players died on the map, as their own kind «Могилы» (2о item 6).
	"ui-map-graves": {"time": 0.45, "season": 1, "touch": true, "signs": "grave", "map": true, "map_zoom": 8,
		"put": [["core:grave_stone_cross", [-6.0, -8.0]], ["core:grave_headstone", [7.0, 4.0]]]},
	"ui-map-sack": {"time": 0.45, "season": 1, "touch": true, "sacks": [[6.0, -3.0], [-120.0, 40.0]], "map": true, "map_zoom": 8},
	# A compass in the bag (shot key `carry`): the player's own bed, campfire, chest, workbench and land far off
	# kept at the minimap's edge, the north at its top; without it they are not shown.
	"compass-minimap": {"time": 0.45, "season": 1, "touch": true, "warm": true, "carry": "tools:compass", "mine": [["tools:grass_mat", [-90.0, -30.0]],
		["core:campfire", [-95.0, -20.0]], ["tools:chest", [60.0, 110.0]], ["tools:workbench", [100.0, 10.0]], ["tools:chest", [140.0, 20.0]]],
		"mine_land": [-20.0, 140.0]},
	# The same with the camera turned three eighths: the wind rose turned with it.
	"compass-turned": {"time": 0.45, "season": 1, "touch": true, "warm": true, "turn": 3, "carry": "tools:compass", "mine": [["tools:grass_mat", [-90.0, -30.0]],
		["core:campfire", [-95.0, -20.0]], ["tools:chest", [60.0, 110.0]], ["tools:workbench", [100.0, 10.0]]], "mine_land": [-20.0, 140.0]},
	# The way walked lately on the minimap and on the map (Trail, backlog 2к item 2), a water compass in the bag: only
	# the bed and the campfire far off kept at the minimap's edge, no wind rose (the chest and the workbench are not).
	"trail-minimap": {"time": 0.45, "season": 1, "touch": true, "warm": true, "carry": "tools:water_compass", "mine": [["tools:grass_mat", [-96.0, -44.0]],
		["core:campfire", [-92.0, -36.0]], ["tools:chest", [60.0, 110.0]], ["tools:workbench", [100.0, 10.0]]], "trail": TRAIL_WAY, "trail_seconds": 570.0},
	"trail-map": {"time": 0.45, "season": 1, "touch": true, "warm": true, "carry": "tools:water_compass", "mine": [["tools:grass_mat", [-96.0, -44.0]],
		["core:campfire", [-92.0, -36.0]]], "trail": TRAIL_WAY, "map": true, "map_zoom": 4},
	# Without a compass: only the last minute of the trail, dotted (Trail.dash; `trail_dashes` tries other dashes).
	"trail-bare": {"time": 0.45, "season": 1, "touch": true, "warm": true, "trail": TRAIL_WAY, "trail_seconds": 66.0},
	"trail-bare-map": {"time": 0.45, "season": 1, "touch": true, "warm": true, "trail": TRAIL_WAY, "trail_seconds": 66.0, "map": true, "map_zoom": 4},
	"water-compass-bag": {"time": 0.45, "season": 1, "touch": true, "warm": true, "bag": true, "give": "tools:water_compass"},
	"compass-bag": {"time": 0.45, "season": 1, "touch": true, "warm": true, "bag": true, "give": "tools:compass"},
	"compass-none": {"time": 0.45, "season": 1, "touch": true, "warm": true, "mine": [["tools:grass_mat", [-90.0, -30.0]],
		["core:campfire", [-95.0, -20.0]], ["tools:chest", [60.0, 110.0]], ["tools:workbench", [100.0, 10.0]]], "mine_land": [-20.0, 140.0]},
	"ui-minimap-sack": {"time": 0.45, "season": 1, "touch": true, "sacks": [[6.0, -3.0], [-120.0, 40.0]]},
	# A campfire set down by the camp by the spawn: its dot is drawn beside theirs.
	"ui-minimap-placed": {"time": 0.45, "season": 1, "touch": true, "put_fire": [-2.0, -8.0]},
	# Markers of every colour (dx, dz in cells, colour): flags on the map, the window of a
	# new one open; dots on the minimap, the far ones at its edge; listed on the playtest page.
	"ui-map-markers": {"time": 0.45, "season": 1, "touch": true, "map": true, "map_zoom": 4,
		"markers": [[30, -20, 0], [-40, 10, 1], [12, 36, 2], [-24, -44, 3], [140, 30, 4], [-70, -60, 5]], "map_tap": [-20, 20]},
	"ui-map-markers-pc": {"time": 0.45, "season": 1, "map": true, "map_zoom": 2,
		"markers": [[30, -20, 0], [-40, 10, 1], [12, 36, 2], [-24, -44, 3], [140, 30, 4], [-70, -60, 5]], "map_tap": [30, -20]},
	"ui-minimap-markers": {"time": 0.45, "season": 1, "touch": true,
		"markers": [[30, -20, 0], [-40, 10, 1], [12, 36, 2], [-24, -44, 3], [140, 30, 4], [-70, -60, 5]]},
	# Markers with pictures and names (backlog 2к item 4) by the signs of the camp: pins with the names on the map,
	# the signs' first lines, the window of a marker open; the pictures on the minimap.
	"ui-map-labels": {"time": 0.45, "season": 1, "touch": true, "signs": "posts", "map": true, "map_zoom": 5,
		"markers": MARKERS_NAMED, "map_tap": [-40, 10]},
	"ui-map-labels-far": {"time": 0.45, "season": 1, "touch": true, "signs": "posts", "map": true, "map_zoom": 2,
		"markers": MARKERS_NAMED},
	"ui-map-sign": {"time": 0.45, "season": 1, "touch": true, "signs": "posts", "map": true, "map_zoom": 6,
		"markers": MARKERS_NAMED, "map_tap": [2, 3]},
	"ui-minimap-labels": {"time": 0.45, "season": 1, "touch": true, "markers": MARKERS_NAMED},
	# The team's marks (queue 2ж item 5): calls «Сюда» of Боря near and Гена far, the markers they show the team,
	# the player's own «Дом» shown too (its corner); the window of «Дом» with «Видна команде»; a finger held for a
	# call; the calls in the world (the mark over the spot, Гена's at the screen's edge) and on the minimap.
	"team-here-map": {"time": 0.45, "season": 1, "touch": true, "team": "here", "map": true, "map_zoom": 4,
		"markers": MARKERS_SIX, "share_markers": [0]},
	"team-here-popup": {"time": 0.45, "season": 1, "touch": true, "team": "here", "map": true, "map_zoom": 5,
		"markers": MARKERS_SIX, "share_markers": [0], "map_tap": [30, -20]},
	"team-here-hold": {"time": 0.45, "season": 1, "touch": true, "team": "here", "map": true, "map_zoom": 5,
		"markers": MARKERS_SIX, "map_hold": [-20, 24]},
	"team-here-world": {"time": 0.45, "season": 1, "touch": true, "find": "meadow", "team": "here",
		"hide": ["chunks: grass"]},
	# The explored map shared with a teammate near (backlog 2к item 7): the map before, then with Боря's land laid under
	# the player's (the toast «Карта дополнена: Боря»), and the minimap after.
	"team-map-before": {"time": 0.45, "season": 1, "touch": true, "team": "map", "map": true, "map_zoom": 2},
	"team-map-shared": {"time": 0.45, "season": 1, "touch": true, "team": "map", "map": true, "map_zoom": 2,
		"mate_map": [5, -8, 7]},
	"team-minimap-shared": {"time": 0.45, "season": 1, "touch": true, "team": "map", "mate_map": [5, -8, 7]},
	# Places discovered (backlog 2к item 5): light pins with the places' names among the player's markers, the window
	# of one open; the pictures on the minimap; the toast of a place just seen.
	"ui-map-places": {"time": 0.45, "season": 1, "touch": true, "map": true, "map_zoom": 4,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND},
	"ui-map-places-far": {"time": 0.45, "season": 1, "touch": true, "map": true, "map_zoom": 2,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND},
	"ui-map-place-tap": {"time": 0.45, "season": 1, "touch": true, "map": true, "map_zoom": 5,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "map_tap": [80, 100]},
	# The deposits seen (decision 404): marked with their names, the window of one, the search, one kind looked for.
	"ui-map-deposits": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "map": true, "map_zoom": 4, "deposits": DEPOSITS_SEEN,
		"markers": MARKERS_NAMED, "map_tap": [-40, 30]},
	"ui-map-search": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "map": true, "map_zoom": 2, "deposits": DEPOSITS_SEEN,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "map_find": ""},
	"ui-map-search-found": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "map": true, "map_zoom": 2, "deposits": DEPOSITS_SEEN,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "map_find": "=materials:copper_ore"},
	# Walking to a marker (backlog 2к item 8): the window of «Дом» with «Идти сюда», then the walk under way (the panel
	# under the state, the cells left).
	"walk-popup": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "map": true, "map_zoom": 5,
		"markers": MARKERS_NAMED, "map_tap": [30, -20]},
	"walk-going": {"time": 0.45, "season": 1, "touch": true, "lang": "ru", "map": true, "map_zoom": 3,
		"markers": MARKERS_NAMED, "map_tap": [140, 30], "map_walk": true, "walk_frames": 40},
	# What the maps show (backlog 2к item 6): the window of the switches open over a map with everything, then with
	# the markers, the signs, the sacks and the way walked switched off; the minimap with those off too.
	"ui-map-layers": {"time": 0.45, "season": 1, "touch": true, "signs": "posts", "map": true, "map_zoom": 4,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "sacks": [[6.0, -3.0]], "trail": TRAIL_WAY,
		"map_layers": true},
	"ui-map-layers-off": {"time": 0.45, "season": 1, "touch": true, "signs": "posts", "map": true, "map_zoom": 4,
		"markers": MARKERS_NAMED, "found_places": PLACES_FOUND, "sacks": [[6.0, -3.0]], "trail": TRAIL_WAY,
		"map_hidden": ["markers", "signs", "sacks", "trail"], "map_layers": true},
	"ui-minimap-layers-off": {"time": 0.45, "season": 1, "touch": true, "markers": MARKERS_NAMED,
		"found_places": PLACES_FOUND, "sacks": [[6.0, -3.0]], "trail": TRAIL_WAY,
		"map_hidden": ["markers", "sacks", "trail"]},
	"ui-minimap-places": {"time": 0.45, "season": 1, "touch": true, "markers": MARKERS_NAMED, "found_places": PLACES_FOUND},
	"ui-test-marks": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "marks",
		"markers": [[30, -20, 0], [-40, 10, 1], [12, 36, 2], [-24, -44, 3], [140, 30, 4], [-70, -60, 5]]},
	# The main menu over the live world (the pause menu's way back to it), over the painted
	# landscape at the hours asked, the loading screen, and with the setup screen of a new
	# world open over it.
	"ui-main-menu": {"time": 0.42, "season": 1, "touch": true, "main_menu": "live"},
	"ui-main-menu-pc": {"time": 0.42, "season": 1, "main_menu": "live"},
	"ui-main-menu-glint": {"time": 0.42, "season": 1, "touch": true, "main_menu": "live", "frames_every": 18, "frames_ms": 100, "hud": false},
	"ui-main-menu-hat": {"time": 0.42, "season": 1, "touch": true, "main_menu": "live", "menu_hat": true},
	"ui-main-menu-sky": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 12.0},
	"ui-main-menu-loading": {"time": 0.42, "season": 1, "touch": true, "main_menu": "loading", "menu_hour": 20.5},
	"ui-main-menu-loading-pc": {"time": 0.42, "season": 1, "main_menu": "loading"},
	"ui-main-menu-loading-anew": {"time": 0.42, "season": 1, "touch": true, "main_menu": "loading", "menu_hour": 20.5, "anew": true},
	"ui-main-menu-loading-anew-pc": {"time": 0.42, "season": 1, "main_menu": "loading", "anew": true},
	# Joining a server with other mods' files: the loading screen says how much of them came
	# (decision 189); and where they are cleared, the settings' «Другое» tab.
	"ui-mods-loading": {"time": 0.42, "season": 1, "touch": true, "main_menu": "loading", "menu_hour": 20.5, "progress": 0.08,
		"caption": ["[mod_data_s_of_s_mb]", "3.2", "7.5"]},
	"ui-mods-loading-pc": {"time": 0.42, "season": 1, "main_menu": "loading", "progress": 0.08,
		"caption": ["[mod_data_s_of_s_mb]", "3.2", "7.5"]},
	"ui-settings-server-data": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other"},
	# The same on a phone: where one's own mods go. The last shot of a run: the folder stays named.
	"ui-settings-own-mods": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "settings", "section": "other",
		"own_mods": "/storage/emulated/0/Android/data/io.github.randomboygh.cloeverden/files/content"},
	"ui-main-menu-sky-pc": {"time": 0.42, "season": 1, "main_menu": "sky", "menu_hour": 12.0},
	"ui-main-menu-dawn": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 6.3},
	"ui-main-menu-sunset": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 19.6},
	"ui-main-menu-night": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 23.5},
	"ui-main-menu-single-sky": {"time": 0.42, "season": 1, "touch": true, "main_menu": "single", "painted": true,
		"menu_hour": 15.0},
	# The easter egg: ten taps on the sparrow of the name burst it into feathers, caught
	# as they fly apart and later as they drift down.
	"ui-main-menu-egg": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 22.0, "egg": true,
		"egg_ms": 400},
	"ui-main-menu-egg-fall": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 13.0,
		"egg": true, "egg_ms": 2200},
	# The developer mode the egg opens: the build's version under the name.
	"ui-main-menu-dev": {"time": 0.42, "season": 1, "touch": true, "main_menu": "sky", "menu_hour": 13.0,
		"dev": true},
	"ui-main-menu-setup": {"time": 0.42, "season": 1, "touch": true, "main_menu": "setup"},
	# The list of saved worlds, over a few saves made up for it.
	"ui-main-menu-changes": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "changes_tab": "all"},
	# A newer build out (Updates, made up by _fake_updates): the dot on «Что нового», and on its page
	# the update's changes, those new since the build run before, «Обновить».
	"ui-main-menu-update": {"time": 0.42, "season": 1, "touch": true, "main_menu": "live", "updates": true},
	"ui-main-menu-changes-update": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true,
		"changes_tab": "all"},
	# One still asked for (`asks`): a throbber in the dot's place, and before the page's «Проверяем обновления…».
	"ui-main-menu-asks": {"time": 0.42, "season": 1, "touch": true, "main_menu": "live", "updates": true, "asks": true},
	"ui-main-menu-changes-asks": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true, "asks": true,
		"changes_tab": "all"},
	# «Итоги недели», the tab «Что нового» opens on: the weeks of docs/WEEKLY_NEWS.md.
	"ui-main-menu-week": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true},
	# Its left arrow pressed twice: two weeks back, both arrows on.
	"ui-main-menu-week-older": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true, "week_at": 2},
	# Its strips as in «Все изменения»: the week the update brings, one new since the build run
	# before, an earlier one dimmed.
	"ui-main-menu-week-coming": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true,
		"week_groups": true},
	"ui-main-menu-week-new": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true,
		"week_groups": true, "week_at": 1},
	"ui-main-menu-week-old": {"time": 0.42, "season": 1, "touch": true, "main_menu": "changes", "updates": true,
		"week_groups": true, "week_at": 3},
	# The settings over the main menu in the developer mode: «Другое» with its «Отладка».
	"ui-main-menu-dev-tab": {"time": 0.42, "season": 1, "touch": true, "main_menu": "dev", "dev": true},
	"ui-main-menu-worlds": {"time": 0.42, "season": 1, "touch": true, "main_menu": "worlds", "world_pick": 0},
	"ui-main-menu-hand": {"time": 0.42, "season": 1, "touch": true, "main_menu": "worlds", "world_pick": 0, "hand": true},
	"ui-main-menu-report": {"time": 0.42, "season": 1, "touch": true, "main_menu": "report"},
	"ui-world-update-list": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "main_menu": "worlds", "world_pick": 2},
	"ui-world-update": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "main_menu": "worlds", "world_pick": 2, "update": true},
	"ui-world-update-old": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "main_menu": "worlds", "world_pick": 0, "update": true},
	"ui-main-menu-worlds-dev": {"time": 0.42, "season": 1, "touch": true, "main_menu": "worlds", "dev": true},
	# The demo world picked, the last row in the developer mode: its island round its start.
	"ui-main-menu-worlds-demo": {"time": 0.42, "season": 1, "touch": true, "main_menu": "worlds", "dev": true, "world_pick": -1},
	# No world saved yet.
	"ui-main-menu-worlds-none": {"time": 0.42, "season": 1, "touch": true, "main_menu": "worlds", "no_worlds": true},
	# The pages «Одиночная игра» and «Мультиплеер» («Создать сервер» tapped on a phone),
	# and «Присоединиться» over a few servers made up for it, then saying why joining failed.
	# Opened from the pause over a running world: «Продолжить» first.
	"ui-main-menu-resume": {"time": 0.42, "season": 1, "touch": true, "main_menu": "resume"},
	"ui-main-menu-single": {"time": 0.42, "season": 1, "touch": true, "main_menu": "single"},
	"ui-main-menu-multi": {"time": 0.42, "season": 1, "touch": true, "main_menu": "multi", "press_host": true},
	"ui-main-menu-join": {"time": 0.42, "season": 1, "touch": true, "main_menu": "join"},
	"ui-main-menu-join-lan": {"time": 0.42, "season": 1, "touch": true, "main_menu": "join", "join_silent": [1], "join_lan": [
		{"url": "ws://192.168.1.34:7777", "title": "Дача", "online": 2, "most": 8, "password": false, "same": true,
			"pvp": "land", "newcomer": 120},
		{"url": "ws://192.168.1.50:7777", "title": "Сервер Бори", "online": 0, "most": 4, "password": true, "same": true,
			"pvp": "all", "newcomer": 60},
		{"url": "ws://192.168.1.71:7780", "title": "Старый мир", "online": 1, "most": 8, "password": false, "same": false,
			"pvp": "", "newcomer": 0}]},
	"ui-main-menu-join-character": {"time": 0.42, "season": 1, "touch": true, "main_menu": "join", "join_tab": 0},
	# «Код персонажа» as it opens, and with the code shown, that of another device typed in and one played here before.
	"ui-main-menu-code": {"time": 0.42, "season": 1, "touch": true, "main_menu": "code"},
	"ui-main-menu-code-shown": {"time": 0.42, "season": 1, "touch": true, "main_menu": "code", "code_shown": true},
	# The card of a server at the first entry, where all is allowed and nobody is safe, and with a new message only.
	"server-card": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "server_card": {"circle": 32, "title": "Дача", "pvp": "land", "newcomer": 120,
		"mine": true, "motd": "Добро пожаловать! Склад у моста общий: берите что нужно, инструменты возвращайте.\nПо субботам в восемь строим мельницу."}},
	"server-card-all": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "server_card": {"circle": 32, "title": "Cloeverden", "pvp": "all", "newcomer": 0}},
	"server-card-message": {"time": 0.42, "season": 1, "touch": true, "lang": "ru", "server_card": {"circle": 32, "title": "Дача", "pvp": "land",
		"newcomer": 120, "rules": false, "fresh": true, "motd": "Склад переехал: теперь он за мельницей, у трёх дубов."}},
	# The thanks for another's bench on their land (ThingMenu, Thanks), and the builder's sheet as they come in.
	"thanks-bench": {"time": 0.4, "season": 1, "weather": "clear", "touch": true, "lang": "ru", "settle": true, "find": "meadow",
		"hide": ["chunks: grass"], "others_land": [4, -3], "hold_thing": ["tools:wooden_bench", 1, -2, {"by": 7}]},
	"thanks-card": {"time": 0.4, "season": 1, "touch": true, "lang": "ru", "find": "meadow", "thanks_card": [
		[1, "tools:fence", true, 5, "Маша"], [2, "tools:fence", true, 6, "Аня"], [3, "tools:travel_box", false, 7, "Мира"],
		[4, "tools:wooden_bench", false, 8, "Тимур"], [5, "tools:wooden_bench", false, 9, "Оля"], [6, "tools:wooden_bench", false, 10, "Боря"],
		[7, "tools:wooden_bench", false, 11, "Петя"], [8, "tools:wooden_bench", false, 5, "Маша"]]},
	# «Создать сервер» on a computer, before and while it runs.
	"ui-main-menu-host": {"time": 0.42, "season": 1, "main_menu": "host"},
	# The chosen world has a character of the host's, or two of them; «Кем продолжать?» about the two.
	"ui-main-menu-host-own": {"time": 0.42, "season": 1, "main_menu": "host", "own": "one"},
	"ui-main-menu-host-two": {"time": 0.42, "season": 1, "main_menu": "host", "own": "two"},
	"ui-continue-as": {"time": 0.42, "season": 1, "touch": true, "main_menu": "continue"},
	"ui-main-menu-host-world": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 1},
	"ui-main-menu-host-server": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 3},
	"ui-main-menu-host-new-world": {"time": 0.42, "season": 1, "main_menu": "host", "host_new_world": true},
	"ui-main-menu-host-world-setup": {"time": 0.42, "season": 1, "main_menu": "host", "host_open_new": true},
	"decay-host-settings": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 2, "host_end": true},
	"decay-test-settings": {"time": 0.45, "season": 1, "touch": true, "menu": true, "page": "test", "section": "world",
		"menu_end": true},
	"ui-main-menu-host-settings": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 2},
	"ui-main-menu-host-running": {"time": 0.42, "season": 1, "main_menu": "host-running"},
	"ui-main-menu-host-running-settings": {"time": 0.42, "season": 1, "main_menu": "host-running", "host_tab": 1},
	"ui-main-menu-host-access": {"time": 0.42, "season": 1, "main_menu": "host-running", "host_tab": 2,
		"host_commands": ["whitelist on", "whitelist add Лиса", "whitelist add Grisha", "ban Вредина"]},
	"host-backups-row": {"lang": "ru", "time": 0.42, "season": 1, "main_menu": "host-running", "host_players": ["Вова", "Гена"], "host_backups": [[2.6, "asked", 41, 6500000], [9.2, "planned", 40, 6300000], [33.5, "planned", 33, 5900000], [58.0, "before", 27, 5100000], [82.0, "planned", 25, 4800000], [106.0, "planned", 19, 3900000], [130.0, "planned", 12, 1700000]]},
	"host-backups": {"lang": "ru", "time": 0.42, "season": 1, "main_menu": "host-running", "host_players": ["Вова", "Гена"], "host_backups": [[2.6, "asked", 41, 6500000], [9.2, "planned", 40, 6300000], [33.5, "planned", 33, 5900000], [58.0, "before", 27, 5100000], [82.0, "planned", 25, 4800000], [106.0, "planned", 19, 3900000], [130.0, "planned", 12, 1700000]], "host_page": true, "host_asks": true},
	"host-backups-settings": {"lang": "ru", "time": 0.42, "season": 1, "main_menu": "host", "host_tab": 2, "main_options": true, "open_part": true, "host_scroll": 330},
	"host-fights": {"time": 0.42, "season": 1, "main_menu": "host-running", "host_tab": 3, "host_players": ["Вова", "Гена"], "host_fights": true},
	# «Читы» of «Настройки» (Config.cheats): for nobody before the server starts, for chosen players as it runs.
	"host-cheats-nobody": {"time": 0.42, "season": 1, "main_menu": "host", "host_tab": 2},
	"host-cheats-chosen": {"time": 0.42, "season": 1, "main_menu": "host-running", "host_tab": 1,
		"host_players": ["Лиса", "Миша", "Оля"], "host_away": ["Гоша"], "host_commands": ["cheats listed", "cheats add Лиса"]},
	# The largest interface on a landscape screen: the first page and «Создать сервер»
	# still fit (the column and the window scroll when they cannot).
	"ui-main-menu-big": {"time": 0.42, "season": 1, "touch": true, "main_menu": "resume", "ui_size": 4},
	"ui-main-menu-host-big": {"time": 0.42, "season": 1, "main_menu": "host", "ui_size": 4},
	"ui-main-menu-join-failed": {"time": 0.42, "season": 1, "touch": true, "main_menu": "join",
		"error": "[the_server_does_not_respond]"},
	# The grounds of the test world (TestGround), a run of their own: the player at
	# `at` (cells). Named "ground-*", they switch the run to the test world.
	"ground-spawn": {"time": 0.42, "season": 1, "at": [0, 0]},
	# The grounds of what came with v0.3 and later (TestShowcase), the board by the start camp, the paths.
	"ground-show-board": {"time": 0.42, "season": 1, "at": [7, -3]},
	"ground-show-paths": {"time": 0.42, "season": 1, "at": [0, 10], "hide": ["chunks: grass"]},
	"ground-show-felling": {"time": 0.42, "season": 1, "at": [-90, 2]},
	"ground-show-dpond": {"time": 0.42, "season": 1, "at": [-74, 30], "hide": ["chunks: grass"]},
	"ground-show-sealake": {"time": 0.42, "season": 1, "at": [-80, 113], "hide": ["chunks: grass"]},
	"ground-show-caves": {"time": 0.42, "season": 1, "at": [-80, -56]},
	"ground-show-cave-0": {"time": 0.42, "season": 1, "at": [-97, -83], "y": 23},
	"ground-show-cave-1": {"time": 0.42, "season": 1, "at": [-81, -83], "y": 23},
	"ground-show-cave-2": {"time": 0.42, "season": 1, "at": [-65, -83], "y": 23},
	"ground-show-cave-3": {"time": 0.42, "season": 1, "at": [-97, -65], "y": 23},
	"ground-show-cave-4": {"time": 0.42, "season": 1, "at": [-81, -65], "y": 23},
	"ground-show-cave-5": {"time": 0.42, "season": 1, "at": [-65, -65], "y": 23},
	"ground-show-cave-6": {"time": 0.42, "season": 1, "at": [-49, -83], "y": 23},
	"ground-show-cave-7": {"time": 0.42, "season": 1, "at": [-33, -83], "y": 23},
	"ground-show-cave-8": {"time": 0.42, "season": 1, "at": [-17, -83], "y": 23},
	"ground-show-cave-9": {"time": 0.42, "season": 1, "at": [-49, -65], "y": 23},
	"ground-show-cave-10": {"time": 0.42, "season": 1, "at": [-33, -65], "y": 23},
	"ground-show-volcano": {"time": 0.42, "season": 1, "at": [205, 82]},
	"ground-show-oasis": {"time": 0.42, "season": 1, "at": [105, 122]},
	"ground-show-curios": {"time": 0.42, "season": 1, "at": [120, -34]},
	"ground-show-furnish": {"time": 0.42, "season": 1, "at": [112, -54]},
	"ground-show-furnish-east": {"time": 0.42, "season": 1, "at": [132, -54]},
	"ground-show-ruins": {"time": 0.42, "season": 1, "at": [117, -72]},
	"ground-show-zoo": {"time": 0.42, "season": 1, "at": [208, -4]},
	"ground-show-zoo-south": {"time": 0.42, "season": 1, "at": [208, 26]},
	"ground-show-zoo-hunters": {"time": 0.42, "season": 1, "at": [278, 14]},
	# The manor (TestManor): the house and its yard from the south (with its garden, and with
	# the grass hidden), its floors cut open, its back yard, its gate, a night inside; its roof of
	# ramps and gables from the south-west.
	"ground-manor": {"time": 0.42, "season": 1, "at": [75, -72], "xray": false},
	"ground-manor-ground-floor": {"time": 0.42, "season": 1, "at": [73, -80], "y": 23, "hide": ["chunks: grass"],
		"build_mode": "draw", "stroke": false, "kind": "cube", "height": 4, "touch": true, "build_floor": 0},
	"ground-manor-upper-floor": {"time": 0.42, "season": 1, "at": [73, -84], "y": 27, "hide": ["chunks: grass"], "cut": 2},
	# The manor's study with its bookcases (2026-11-29).
	"ground-manor-study": {"time": 0.42, "season": 1, "at": [79, -81], "y": 27, "hide": ["chunks: grass"], "cut": 2},
	# The player dropped onto the manor's roof: the feet on its ramps, not over them (Body.FEET, 2026-11-30).
	"ground-manor-roof-stand": {"time": 0.42, "season": 1, "at": [70, -85], "y": 40, "xray": false, "hide": ["chunks: grass"], "turn": 1},
	"ground-manor-back": {"time": 0.42, "season": 1, "at": [68, -92], "hide": ["chunks: grass"]},
	"ground-manor-roof": {"time": 0.42, "season": 1, "at": [75, -72], "xray": false, "turn": 1, "hide": ["chunks: grass"]},
	"ground-manor-gate": {"time": 0.42, "season": 1, "at": [84, -58], "hide": ["chunks: grass"]},
	"ground-manor-night": {"time": 0.95, "season": 1, "moon": 0.0, "at": [73, -80], "y": 23, "hide": ["chunks: grass"],
		"build_mode": "draw", "stroke": false, "kind": "cube", "height": 4, "touch": true, "build_floor": 0},
	"ground-manor-night-out": {"time": 0.95, "season": 1, "moon": 0.0, "at": [75, -72], "hide": ["chunks: grass"], "xray": false},
	"ground-manor-well": {"time": 0.42, "season": 1, "at": [73, -66], "hide": ["chunks: grass"], "xray": false},
	"ground-manor-bare": {"time": 0.42, "season": 1, "at": [75, -72], "hide": ["chunks: grass"], "xray": false},
	"ground-steps": {"time": 0.42, "season": 1, "at": [-28, -24]},
	# The farm: dry beds, wet beds, each crop (carrot, wheat, flax, peas, pumpkin, sunflower, turnip) at each stage; a hoe in hand.
	"ground-farm": {"time": 0.42, "season": 1, "at": [71, 29], "hold": ["", "tools:stone_hoe"]},
	# The saplings east of the farm (TestGround.SAPLINGS): oak and spruce, each stage.
	"ground-saplings": {"time": 0.42, "season": 1, "at": [85, 30]},
	# The last oak and spruce saplings grown into young trees.
	"ground-sapling-young": {"time": 0.42, "season": 1, "at": [85, 30], "sapling_tree": "young"},
	# The last oak sapling grown into a tree, then felled: its crown's shadow goes with it.
	"ground-sapling-tree": {"time": 0.42, "season": 1, "at": [85, 30], "sapling_tree": "grown"},
	"ground-sapling-felled": {"time": 0.42, "season": 1, "at": [85, 30], "sapling_tree": "felled"},
	# A birch and a spruce felled on a clearing, then a warm year on: the birch's stump a young birch, then a birch
	# (ActionsNature.sprout_stumps); the spruce's stump stays. Grass hidden.
	"stump-sprout-0": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "trees": ["plants:birch", "plants:spruce"],
		"weather": "clear", "hide": ["chunks: grass"], "hud": false, "xray": false, "sprout": "stump"},
	"stump-sprout-1": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "trees": ["plants:birch", "plants:spruce"],
		"weather": "clear", "hide": ["chunks: grass"], "hud": false, "xray": false, "sprout": "young"},
	"stump-sprout-2": {"time": 0.42, "season": 1, "clearing": true, "fell": true, "trees": ["plants:birch", "plants:spruce"],
		"weather": "clear", "hide": ["chunks: grass"], "hud": false, "xray": false, "sprout": "grown"},
	# The farming mode (FarmMode): the palette of seeds and bushes, the panel, marks of
	# every work, a square stroke to sow held.
	"ground-farm-mode": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw"},
	# Drops over the dry beds and sparkles over the ripe ones near the player (BedMarks), the mode on and off.
	"ground-farm-marks": {"time": 0.42, "season": 1, "at": [70, 22], "farm_mode": "plain", "warm": true},
	"ground-farm-marks-off": {"time": 0.42, "season": 1, "at": [70, 22], "warm": true},
	"ground-farm-mode-touch": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw", "touch": true, "work": "till"},
	# The action button's word in the farming mode: the work of the marks by the player.
	"ground-farm-button-till": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw", "touch": true, "farm_button": "till"},
	"ground-farm-button-sow": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw", "touch": true, "farm_button": "sow"},
	"ground-farm-button-water": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw", "touch": true, "farm_button": "water"},
	"ground-farm-button-reap": {"time": 0.42, "season": 1, "at": [69, 29], "farm_mode": "draw", "touch": true, "farm_button": "reap"},
	# Crops sown wild on grass (no tilling), their stages west to east, a row on beds north.
	"ground-farm-wild": {"time": 0.42, "season": 1, "at": [69, 29], "farm_wild": true, "touch": true},
	"ground-farm-wild-green": {"time": 0.42, "season": 1, "at": [69, 29], "farm_wild": true, "grown": 0.6, "touch": true},
	# In the trench between the loose and the stone ledges of 3 and 5 cells: the cut hides
	# them, their rounded corners cut.
	# A torch at night among the steps: the drawn shadows of the slopes and cut corners.
	"ground-steps-torch": {"time": 0.95, "season": 1, "moon": 0.0, "at": [-28, -24], "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s"}},
	# A lantern in a pit a cell deep: the ground round its rim, the lantern hardly over it,
	# gets rings closing in, not a flat disc cut off sharp (bug 2026-11-08).
	"ground-lantern-pit": {"time": 0.95, "season": 1, "moon": 0.0, "at": [-22, -35], "pit": 1,
		"hands": {"tool": "tools:fishing_rod", "other": "tools:lantern", "facing": "n"}},
	"ground-stair-torch": {"time": 0.95, "season": 1, "moon": 0.0, "at": [3, 45], "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s", "stay": true}},
	"ground-pyramid-torch": {"time": 0.95, "season": 1, "moon": 0.0, "at": [-8, 49], "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s", "stay": true}},
	# The clay row of the combinations ground at the cliff and the ridge: no dashes of
	# another material spilled along the cells' north edges.
	"ground-clay-ridge": {"time": 0.72, "season": 1, "at": [-10, -176]},
	"ground-steps-cut": {"time": 0.42, "season": 1, "at": [-22, -35]},
	"ground-steps-cut-n": {"time": 0.42, "season": 1, "at": [-18, -35]},
	"ground-pits": {"time": 0.42, "season": 1, "at": [0, -32]},
	"ground-cave": {"time": 0.42, "season": 1, "at": [27, -20]},
	"ground-cave-inside": {"time": 0.42, "season": 1, "at": [27, -38], "y": 23},
	# The star cave (TestGround.STAR): its mound with the hole at the top, on its west ledge
	# (the floor of the upward tetrahedron's base), at its lower point.
	"ground-star": {"time": 0.42, "season": 1, "at": [30, -64]},
	"ground-star-inside": {"time": 0.42, "season": 1, "at": [22, -72], "y": 17},
	"ground-star-bottom": {"time": 0.42, "season": 1, "at": [28, -72], "y": 3},
	# Up the far side of the mound over the star cave: the mound stays whole.
	"ground-star-back": {"time": 0.42, "season": 1, "at": [28, -79]},
	# Behind the stone hill, the steps, the hut and in the star cave's shaft: the cut is on.
	"ground-behind-hill": {"time": 0.42, "season": 1, "at": [14, -48]},
	# Diagonal corners of slopes behind the player (behind a hill) and over them (under a roof).
	"ground-diagonals-behind": {"time": 0.42, "season": 1, "at": [47, -57], "y": 18},
	"ground-diagonals-hill": {"time": 0.42, "season": 1, "at": [14, -47], "y": 23},
	# A lantern by day in a cave 19 levels under the sea: it lights as on the surface at night.
	# The same lantern almost burned out: dimmer (Sky.charge_gain).
	"ground-lantern-burnt": {"time": 0.42, "season": 1, "at": [3, -39], "y": 1, "room": true, "burnt": 0.9, "hands": {"tool": "tools:lantern", "facing": "s", "stay": true}},
	"ground-lantern-deep": {"time": 0.42, "season": 1, "at": [3, -39], "y": 1, "room": true, "hands": {"tool": "tools:lantern", "facing": "s", "stay": true}},
	"ground-diagonals-roof": {"time": 0.42, "season": 1, "at": [43, -53], "y": 19},
	# Deep in the star cave, under its upper point.
	"ground-star-deep": {"time": 0.42, "season": 1, "at": [23, -75], "y": 17},
	"ground-behind-steps": {"time": 0.42, "season": 1, "at": [-14, -45]},
	"ground-behind-hut": {"time": 0.42, "season": 1, "at": [52, -5]},
	"ground-star-shaft": {"time": 0.42, "season": 1, "at": [28, -73], "y": 25},
	# In the pit, under the sea's surface: darker by the levels.
	"ground-pit": {"time": 0.42, "season": 1, "at": [-5, -38]},
	"ground-forest": {"time": 0.42, "season": 1, "at": [-30, 2]},
	"ground-materials": {"time": 0.42, "season": 1, "at": [32, 12]},
	# The clay: its top in the strip of materials, its walls on the row of relief.
	"ground-clay": {"time": 0.42, "season": 1, "at": [30, -4]},
	"ground-clay-relief": {"time": 0.42, "season": 1, "at": [-40, 74]},
	"ground-hut": {"time": 0.42, "season": 1, "at": [54, 7]},
	"ground-pond": {"time": 0.42, "season": 1, "at": [-30, 12]},
	# The plant garden east of the field of ears: trees, bushes and ground plants in pens.
	"ground-plants-west": {"time": 0.42, "season": 1, "at": [180, -28]},
	"ground-plants-east": {"time": 0.42, "season": 1, "at": [228, -28]},
	# The pens of wild thyme and mint (plants/herbal_tea), up close.
	# The pens of the wild pumpkin and the wild sunflower (plants/pumpkin, plants/sunflower).
	"ground-wild-pumpkin": {"time": 0.42, "season": 1, "at": [209, -15], "hide": ["player"]},
	"ground-wild-sunflower": {"time": 0.42, "season": 1, "at": [224, -10], "hide": ["player"]},
	"ground-herbs": {"time": 0.42, "season": 1, "at": [202, -4], "hide": ["player"]},
	"ground-wild-grape": {"time": 0.42, "season": 2, "season_part": 0.2, "at": [159, -10], "hide": ["player"], "settings": {"pixel_scale": 4}},
	# Cranberries in their pen in winter, under the snow (backlog 2д.4: picked then, after the frost).
	"ground-cranberry-winter": {"time": 0.45, "season": 3, "snow": 0.6, "weather": "clear", "at": [189, -30],
		"settings": {"pixel_scale": 4}, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0]},
	# The bird cherry's pen (white blossom) and the cherry's (pale pink) in spring and in summer.
	"ground-cherry-spring": {"time": 0.42, "season": 0, "at": [219, -60]},
	"ground-cherry-summer": {"time": 0.42, "season": 1, "at": [219, -60]},
	# The garden's trees up close, west to east, and in autumn and winter.
	"ground-garden-1": {"time": 0.42, "season": 1, "at": [179, -60]},
	"ground-garden-2": {"time": 0.42, "season": 1, "at": [227, -60]},
	"ground-garden-autumn": {"time": 0.42, "season": 2, "at": [227, -60]},
	"ground-garden-winter": {"time": 0.42, "season": 3, "at": [227, -60]},
	# The house of brick (TestGround.HOUSE): from the south, both floors inside, at night.
	"ground-house": {"time": 0.42, "season": 1, "at": [70, -43]},
	"ground-house-inside": {"time": 0.42, "season": 1, "at": [70, -52], "y": 23},
	"ground-house-upper": {"time": 0.42, "season": 1, "at": [70, -52], "y": 27},
	"ground-house-night": {"time": 0.95, "season": 1, "moon": 0.0, "at": [70, -52], "y": 23},
	# A lantern held in the low house at night: it burns in the hand, under the roof.
	"ground-house-lantern": {"time": 0.95, "season": 1, "moon": 0.0, "at": [70, -52], "y": 23,
		"hands": {"tool": "tools:lantern", "facing": "s", "stay": true}},
	# Its east wall from outside, turned: the double door 2×2 and the door 1×2.
	"ground-house-east": {"time": 0.42, "season": 1, "at": [80, -53], "turn": 1},
	# The descents (TestGround.DESCENT, DESCENT45): the mouths, a step down inside, the bottom.
	"ground-descent": {"time": 0.42, "season": 1, "at": [-120, -38]},
	"ground-descent-inside": {"time": 0.42, "season": 1, "at": [-143, -55], "y": 18},
	"ground-descent-bottom": {"time": 0.42, "season": 1, "at": [-236, -55], "y": 1},
	"ground-descent45": {"time": 0.42, "season": 1, "at": [-110, -12]},
	"ground-descent45-inside": {"time": 0.42, "season": 1, "at": [-138, 1], "y": 18},
	# The beach (TestGround.BEACH) going down into the sea.
	"ground-beach": {"time": 0.42, "season": 1, "at": [-125, 112]},
	"ground-beach-deep": {"time": 0.42, "season": 1, "at": [-150, 112], "y": 21},
	# The biome plots south of the relief ground, five in a row from x -70 (TestGround.BIOME_*):
	# the first row's birch grove and desert, forest and meadow, pine wood; the second
	# row's steppe and taiga, tundra, swamp and beach.
	"ground-biomes": {"time": 0.42, "season": 1, "at": [-44, 118]},
	"ground-biomes-forest": {"time": 0.42, "season": 1, "at": [-14, 118]},
	"ground-biomes-east": {"time": 0.42, "season": 1, "at": [26, 118]},
	"ground-biomes-south": {"time": 0.42, "season": 1, "at": [-44, 146]},
	"ground-biomes-tundra": {"time": 0.42, "season": 1, "at": [-2, 146]},
	# The swamp plot: pools in the north, a pond running into a bog in the south, and
	# the player wading the bog.
	"ground-swamp": {"time": 0.42, "season": 1, "at": [26, 140]},
	"ground-bog": {"time": 0.42, "season": 1, "at": [24, 147], "y": 23},
	# Swimming in the deep end of the pond and in the deep corner of the swamp's pond.
	"ground-swim": {"time": 0.42, "season": 1, "at": [-20, 26], "y": 18},
	"ground-swim-swamp": {"time": 0.42, "season": 1, "at": [22, 142], "y": 21},
	"ground-bushes": {"time": 0.42, "season": 1, "at": [78, 9]},
	"ground-relief-west": {"time": 0.42, "season": 1, "at": [-46, 64]},
	"ground-relief-middle": {"time": 0.42, "season": 1, "at": [2, 64]},
	# The combinations ground's dry band: grass kept sheer, stone, grass beside stone; west
	# and the diagonal shapes.
	"ground-edges-sheer": {"time": 0.42, "season": 1, "at": [-62, -106]},
	"ground-edges-sheer-diag": {"time": 0.42, "season": 1, "at": [140, -106]},
	"ground-edges-stone": {"time": 0.42, "season": 1, "at": [-62, -154]},
	"ground-edges-stone-diag": {"time": 0.42, "season": 1, "at": [140, -154]},
	"ground-edges-halves": {"time": 0.42, "season": 1, "at": [-62, -130]},
	"ground-relief-east": {"time": 0.42, "season": 1, "at": [50, 64]},
	"ground-relief-winter": {"time": 0.42, "season": 3, "at": [2, 64]},
	# The stream down its terraces, from the meadow south of it and from its top.
	# The combinations ground (TestGround.COMBO_*): its west (the shapes of the relief
	# ground) and its east (bowl, diagonal, notch, shafts, overhang, tunnel), the rows of
	# one material to the north of each band and the mixed ones to the south.
	# The places of the user's notes on the slopes (2026-11-17).
	# Old slopes going down two levels in a cell (before they were taken out) and now.
	"ground-deep-stair": {"time": 0.42, "season": 1, "at": [-26, -207], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-deep-diagonal": {"time": 0.42, "season": 1, "at": [53, -207], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-deep-slope2": {"time": 0.42, "season": 1, "at": [192, -207], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-deep-water": {"time": 0.42, "season": 1, "at": [77, -335], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-deep-zigzag": {"time": 0.42, "season": 1, "at": [176, -335], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	# Diagonal walls on the zigzag plots (old slopes): sand and clay, scree and stone, then in water.
	"ground-zz-soft": {"time": 0.42, "season": 1, "at": [173, -182], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-zz-stone": {"time": 0.42, "season": 1, "at": [173, -158], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-zz-water": {"time": 0.42, "season": 1, "at": [173, -310], "y": 23, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-zz-water-stone": {"time": 0.42, "season": 1, "at": [173, -286], "y": 23, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	# The user's notes 2026-11-18: holes in the ground (on a magenta background) and stone corners to round.
	"ground-holes": {"time": 0.42, "season": 1, "at": [196, -171], "hide": ["chunks: grass", "environment: background magenta"], "settings": {"pixel_scale": 4}},
	"ground-holes-turn": {"time": 0.42, "season": 1, "at": [196, -171], "turn": 4, "hide": ["chunks: grass", "environment: background magenta"], "settings": {"pixel_scale": 4}},
	"ground-round-corners": {"time": 0.42, "season": 1, "at": [185, -159], "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-holes-phone": {"time": 0.42, "season": 1, "at": [196, -171], "y": 24, "hide": ["environment: background magenta"]},
	# Thin cracks where a cut corner's curve ends at its side (old slopes, magenta background, 45° view).
	"ground-slope-cracks": {"time": 0.42, "season": 1, "at": [173, -158], "turn": 1, "hide": ["chunks: grass", "environment: background magenta"], "settings": {"pixel_scale": 4}},
	# A layer cut in a diagonal view: no line of single pixels along the star cave's rock (layer_fills grazing a corner).
	"ground-cut-diagonal": {"time": 0.42, "season": 1, "at": [28, -72], "turn": 1, "hide": ["chunks: grass", "environment: background magenta"], "settings": {"pixel_scale": 4}},
	# The user's note 2026-11-18: the edge of the overhang's roof cut round like its top (x 92 z -276).
	"ground-hole-check": {"time": 0.42, "season": 1, "at": [-144, 11], "y": 27, "turn": 1, "hide": ["chunks: grass", "environment: background magenta"], "settings": {"pixel_scale": 4}},
	"ground-overhang-edge": {"time": 0.42, "season": 1, "at": [92, -276], "y": 25, "hide": ["chunks: grass"], "settings": {"pixel_scale": 4}},
	"ground-round-corners-phone": {"time": 0.42, "season": 1, "at": [185, -159], "y": 24},
	"ground-deep-star": {"time": 0.42, "season": 1, "at": [28, -72], "hide": ["chunks: grass"]},
	"ground-old-wave": {"time": 0.42, "season": 1, "at": [197, -231], "y": 23, "turn": 6},
	"ground-old-odd": {"time": 0.42, "season": 1, "at": [172, -211]},
	"ground-old-corner": {"time": 0.42, "season": 1, "at": [196, -303], "y": 22, "turn": 6},
	"ground-old-seam": {"time": 0.42, "season": 1, "at": [201, -318], "turn": 2},
	"ground-old-flat": {"time": 0.42, "season": 1, "at": [138, -294]},
	"ground-old-corner-near": {"time": 0.42, "season": 1, "at": [196, -303], "y": 22, "turn": 6, "settings": {"pixel_scale": 4}},
	"ground-old-dry-near": {"time": 0.42, "season": 1, "at": [196, -175], "turn": 6, "settings": {"pixel_scale": 4}},
	"ground-old-dry-noshadow": {"time": 0.42, "season": 1, "at": [196, -175], "turn": 6, "settings": {"pixel_scale": 4, "shadows": false}},
	"ground-old-seam-near": {"time": 0.42, "season": 1, "at": [201, -318], "turn": 2, "settings": {"pixel_scale": 4}},
	"ground-old-flat-near": {"time": 0.42, "season": 1, "at": [138, -294], "settings": {"pixel_scale": 4}},
	"ground-combo-west": {"time": 0.42, "season": 1, "at": [-80, -190]},
	"ground-combo-mixed": {"time": 0.42, "season": 1, "at": [-80, -130]},
	"ground-combo-east": {"time": 0.42, "season": 1, "at": [80, -190]},
	"ground-combo-east-mixed": {"time": 0.42, "season": 1, "at": [80, -130]},
	"ground-combo-torch": {"time": 0.95, "season": 1, "moon": 0.0, "at": [84, -196], "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s", "stay": true}},
	# The diagonal shapes and the smooth ones two and three high (diamond to slope2_diag):
	# from the north-west and turned 45 degrees, at night by a torch, in water and snow.
	"ground-combo-diag": {"time": 0.42, "season": 1, "at": [134, -190]},
	"ground-combo-diag-east": {"time": 0.42, "season": 1, "at": [180, -190]},
	"ground-combo-diag-mixed": {"time": 0.42, "season": 1, "at": [134, -130]},
	"ground-combo-diag-turn": {"time": 0.42, "season": 1, "at": [134, -190], "turn": 1},
	"ground-combo-diag-torch": {"time": 0.95, "season": 1, "moon": 0.0, "at": [130, -196], "fire_shadows": 1,
		"hands": {"tool": "tools:torch", "other": "tools:torch", "facing": "s", "stay": true}},
	"ground-combo-diag-water": {"time": 0.42, "season": 1, "at": [156, -318]},
	"ground-combo-diag-snow": {"time": 0.42, "season": 3, "at": [156, -190]},
	"ground-combo-water": {"time": 0.42, "season": 1, "at": [-80, -318]},
	"ground-combo-water-east": {"time": 0.42, "season": 1, "at": [80, -318]},
	"ground-combo-ice": {"time": 0.42, "season": 3, "at": [-80, -318]},
	"ground-combo-snow": {"time": 0.42, "season": 1, "at": [-80, -446]},
	"ground-combo-snow-east": {"time": 0.42, "season": 1, "at": [80, -446]},
	"ground-combo-ramp": {"time": 0.42, "season": 1, "at": [-118, -414]},
	"ground-stream": {"time": 0.42, "season": 1, "at": [156, 37]},
	"ground-stream-top": {"time": 0.42, "season": 1, "at": [142, 20]},
	# The stream's falls turned to face the camera: the sheet, the ragged foam at its foot,
	# the spray and the mist over it.
	"ground-falls": {"time": 0.42, "season": 1, "at": [150, 28], "turn": 2},
	"ground-ears": {"time": 0.42, "season": 1, "at": [116, 13]},
	# The grove's floor: moss, mushrooms, and the mushrooms that glow at night.
	"ground-grove": {"time": 0.42, "season": 1, "at": [112, 26]},
	"ground-grove-night": {"time": 0.95, "season": 1, "moon": 0.0, "at": [124, 26]},
	# The camp for FPS and freezes: things on the ground, sacks, stations, campfires.
	"ground-camp": {"time": 0.42, "season": 1, "at": [76, -12]},
	"ground-camp-night": {"time": 0.95, "season": 1, "moon": 0.0, "at": [76, -12]},
	"ground-mountain-top": {"time": 0.42, "season": 1, "at": [121, 64]},
	# The game's presentation (tools/promo/: promo.json names these, make_promo.py renders them): calm views
	# without the interface, the player dressed in the frame. The screenshots and the key art (promo-art-21):
	"link-card": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.95, "season": 1, "moon": 0.6, "weather": "clear", "find": "lawn", "clear_trees": [-40, -30, 80, 70], "put_fire": [0, 4], "settle": true, "hud": false, "xray": false, "settings": {"pixel_scale": 4}},
	"promo-surf": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.36, "season": 1, "weather": "clear", "place": "beach", "gust": 0.9, "wind": PI / 4, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-fog-forest": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.33, "season": 2, "weather": "dense_fog", "forest": true, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-deer": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.34, "season": 1, "weather": "clear", "find": "meadow", "beasts": [["animals:deer", 5, -2, "eat"], ["animals:deer", 7, 0, "wander"]], "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"ground-promo-manor-inside": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.9, "season": 1, "moon": 0.5, "weather": "clear", "at": [64, -83], "y": 24, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-camp-night": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-rainbow": {"wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "time": 0.7, "season": 1, "after_rain": 1.0, "puddles": 0.6, "rainbow": 1.0, "settle": true, "hud": false},
	"promo-art-21": {"time": 0.74, "season": 2, "weather": "clear", "forest": true, "cabin": true, "stump": [5, 9], "put_fire": [3, 1], "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	# The GitHub page's loops: the camera still, `--fixed-fps 15`.
	"promo-gif-surf": {"time": 0.36, "season": 1, "weather": "clear", "place": "beach", "gust": 0.9, "wind": PI / 4, "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "frames_every": 60, "frames_ms": 0, "settle": true, "no_leaves": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-gif-blossom": {"time": 0.42, "season": 0, "season_part": 0.5, "weather": "clear", "gust": 1.0, "wind": PI / 4, "find": "meadow", "plant": [["plants:cherry", -7, -6], ["plants:cherry", 4, -9], ["plants:cherry", -2, -14]], "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "frames_every": 60, "frames_ms": 0, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-gif-snow": {"time": 0.42, "season": 3, "snow": 1.0, "weather": "snow", "forest": true, "wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"], "frames_every": 60, "frames_ms": 0, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	"promo-gif-camp": {"time": 0.95, "season": 1, "moon": 0.0, "weather": "clear", "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "frames_every": 60, "frames_ms": 0, "settle": true, "hud": false, "settings": {"pixel_scale": 4}},
	# The teaser's scenes, `--fixed-fps 30` (a frame is 1/30 s of game time however slowly it renders): 180 frames
	# each (5.6 s and the crossfade), the closing boat 294 (its scene, then the end card over it, the camera easing
	# to a stop with the boat in the middle). The player walks east all the way, the legs on the teaser's clock
	# (`walk_clock`) and the camera overtaking them (`drift`): on the right of the picture at the start, on the left
	# at the end, on the same spot at each cut. `tall`: the same in a 9:16 picture, a narrower view (1080×1920: ×7, 56 px a cell).
	"promo-v-surf": {"time": 0.29, "season": 1, "weather": "clear", "place": "sea_palms", "clear_trees": [-40, -3, 56, 18], "gust": 0.6, "wind": PI / 4, "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "no_leaves": true, "walk": 0.3, "walk_rate": 0.3, "walk_clock": 0.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-spring": {"time": 0.32, "season": 0, "season_part": 0.5, "weather": "clear", "at": [572, -840], "gust": 1.0, "wind": PI / 4, "plant": [["plants:cherry", -6, -7], ["plants:cherry", 5, -9], ["plants:cherry", 12, -6], ["plants:cherry", 27, -9], ["plants:cherry", 36, -7]], "beasts": [["animals:deer", 15, -2, "wander", "free"], ["animals:deer", 17, 1, "wander", "free"], ["animals:deer", 18, -4, "wander", "free"], ["animals:deer", 20, 0, "wander", "free"]], "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "walk": 0.3, "walk_rate": 0.3, "walk_clock": 5.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6], "beasts": [["animals:deer", 7.5, 6.8, "wander", "free"], ["animals:deer", 9.5, 7.2, "wander", "free"], ["animals:deer", 11.5, 6.6, "wander", "free"], ["animals:deer", 13.5, 7, "wander", "free"]], "beasts_hold": true}},
	"promo-v-fog": {"time": 0.33, "season": 2, "weather": "dense_fog", "place": "maple_wood", "woods": true, "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "walk": 0.3, "walk_rate": 0.3, "walk_clock": 10.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-snow": {"time": 0.73, "season": 3, "snow": 1.0, "weather": "clear", "forest": true, "edge": true, "step": Vector3(-1.0, 0.0, 2.0), "wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:fur_boots"], "walk": 0.39, "walk_rate": 0.3, "walk_clock": 15.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-storm": {"time": 0.9, "season": 1, "moon": 1.0, "weather": "storm", "find": "lawn", "find_margin": 7, "gust": 1.4, "wind": 0.6, "strikes": [20, 75, 130, 165], "hands": {"tool": "tools:torch", "facing": "e", "in_right": true, "stay": true}, "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "walk": 0.3, "walk_rate": 0.3, "walk_clock": 20.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-desert": {"time": 0.66, "season": 1, "weather": "clear", "place": "desert", "grove_of": "plants:cactus", "gust": 1.5, "wind": 0.4, "tumbleweeds": 3, "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "walk": 0.3, "walk_rate": 0.3, "walk_clock": 25.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-home": {"time": 0.77, "season": 1, "moon": 0.5, "weather": "clear", "forest": true, "cabin": true, "step": Vector3(-5.5, 0.0, 0.0), "put_fire": [14, 2], "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "walk": 0.3, "walk_rate": 0.3, "walk_clock": 30.0, "drift": [-12, 12, 35.6], "clear_path": [3, 30, 1], "frames_every": 180, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"drift": [-4.82, 4.82, 35.6]}},
	"promo-v-boat": {"time": 0.72, "season": 1, "weather": "clear", "place": "lake", "water": 2, "nudge": [0, 2], "ride": "tools:boat", "hands": {"tool": "tools:fishing_rod", "facing": "s", "stay": true}, "cast": "wait", "wear": ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"], "frames_every": 294, "track": -2.27, "pan": 4.53, "ease": 0, "stop": 171, "frames_ms": 0, "settle": true, "hud": false, "shadows_all": true, "settings": {"pixel_scale": 4}, "tall": {"track": -1.975, "pan": 3.95}},
}


## A shot of a species drawn as pictures (places.pictured) named
## `pics-<tree>[-v<variant>][-t<its own turn, eighths>][-y<its own turn, TreeLooks.TURNS-ths>][-z<one size alone: 0
## thick, 1 middle, 2 thin>][-c<camera turn>][-h<time x 100>][-s<season>]
## [-P<how far through the season x 100>][-f<autumn's leaf fall x 100>][-n<cells the player stands further north>][-a<eighths round from the
## south the player comes to the thick trunk from, walking up to it, stopped where it stops them or turns them aside>]
## [-b<eighths of a cell north of its axis they come from>][-p<walking past it instead, across that way,
## eighths of a cell off its axis>][-u (felled: their stumps)][-j (dropped onto the thick one's top)]
## [-x (what stops a body drawn)][-k (each its own height, as in the game)][-l (the crowns' cells drawn)][-o]
## [-e (the player hidden: with -n5 the camera on the thick trunk's foot)]
## [-d<1 trees that keep their dry leaves in winter, 0 trees that go bare>][-w<snow x 100>][-g (grass shown)][-m (no sun shadows)][-G (no ground, no water)][-i<camera tilted lower, steps>]
## [-r<degrees the camera is turned, caught in a smooth turn>][-q<frames of a whole turn round after the shot>]`, on
## bare ground, the grass hidden (unless `-g`), no interface: `pics-oak-t2-h30` is the oaks' side 2 by the morning sun,
## `pics-maple-s2-f60` the maples late in autumn, `pics-pine-n8` the pines with the thick one's
## top in a phone's frame, `pics-oak-s3-d1` oaks in winter with dry leaves under the snow, `-o` the
## trees hidden to show their shadows alone. {} for another name.
static func pictured(name: String) -> Dictionary:
	if not name.begins_with("pics-"):
		return {}
	var parts := name.substr(5).split("-")
	var shot := {"time": 0.42, "season": 1, "pictured": "plants:" + parts[0], "weather": "clear", "clouds": 0.0,
		"rays": false, "fog": false, "hud": false, "hide": ["chunks: grass"], "xray": false}
	for p in parts.slice(1):
		var n := int(p.substr(1))
		match p[0]:
			"v":
				shot.variant = n
			"t":
				shot.own_turn = n
			"y":
				# Its own turn between the eighths (64ths: -y8 is -t1).
				shot.own_turn_fine = n
			"z":
				# One size alone (0 thick, 1 middle, 2 thin), the player south of it.
				shot.only_size = n
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"P":
				# How far through its season, x 100 (`season_part`: -P95 the apples ripe at the end of summer).
				shot.season_part = n / 100.0
			"f":
				shot.leaf_fall = n / 100.0
			"n":
				shot.step = Vector3(0.0, 0.0, -0.5 * n)
			"a":
				shot.approach = n
			"p":
				shot.pass_by = n
			"b":
				shot.behind = n
			"u":
				# Felled: the stumps they leave.
				shot.felled = true
			"j":
				shot.on_top = true
			"x":
				# The x-ray on, as in the game (the player behind a trunk seen through it).
				shot.collide = true
				shot.xray = true
			"k":
				# Each tree its own height, as in the game (Growth.own_scale).
				shot.own_heights = true
			"l":
				# The crowns' cells drawn over them.
				shot.crown_cells = true
			"o":
				shot.hide.append("chunks: trees")
				shot.hide.append("chunks: trees in 3D")
			"i":
				# The camera tilted that many steps lower (Settings camera_tilt).
				shot.tilt = -n
			"G":
				# The ground and the water hidden (with --magenta: the tree alone on the background).
				shot.hide.append("chunks: ground")
				shot.hide.append("chunks: water")
			"m":
				# No sun shadows (a tree cut out of its ground, the knowledge book's pictures).
				shot.shadows = false
			"g":
				# The grass shown (round the trees' feet).
				shot.hide.erase("chunks: grass")
			"e":
				# The player hidden: the trees alone (with -n5 the camera turns round the thick one's foot).
				shot.hide.append("player")
			"d":
				shot.dry = n
			"w":
				shot.snow = n / 100.0
			"r":
				# Caught in a smooth turn of the camera, that many degrees round.
				shot.spin = n
			"q":
				# Then a whole turn round in that many frames (a GIF of the camera going round).
				shot.spin = shot.get("spin", 0)
				shot.frames_every = n
				shot.frames_ms = 200
				shot.spin_step = 360.0 / maxi(n, 1)
	return shot


## The young trees' rows (young): the species of each, as the 3D mockup's sheets group them.
const YOUNG_GROUPS := [["oak", "linden", "birch", "poplar", "maple", "red_maple"],
	["apple", "cherry", "bird_cherry", "rowan", "acacia", "ceiba", "mangrove"], ["spruce", "fir", "larch", "pine"],
	["willow", "palm", "fan_palm"]]


## A shot of the young trees (Growth.place_young: a sapling grown its `young` share) named
## `young-g<group 0..3: YOUNG_GROUPS>[-v<variant>][-t<their own turn>][-c<camera turn>][-h<time x 100>][-s<season>]
## [-p<a sapling's stage: 0 the sprout, 1 the shoot>][-e (the player hidden)]`: the young tree (or the sapling) of each
## species of the group in a row west to east, of that variant (Growth.variant_of) and turned that many eighths
## (Growth.turn_of), on bare ground, the grass hidden, no interface: for comparing them with the mockup
## (tools/art/trees/src/p3d_young.py, p3d_sapling.py, p3d_young_willow_palms.py). {} for another name.
static func young(name: String) -> Dictionary:
	if not name.begins_with("young-"):
		return {}
	var parts := name.substr(6).split("-")
	var shot := {"time": 0.42, "season": 1, "young_row": 0, "weather": "clear", "clouds": 0.0, "rays": false,
		"fog": false, "hud": false, "hide": ["chunks: grass"], "xray": false}
	for p in parts:
		var n := int(p.substr(1))
		match p[0]:
			"g":
				shot.young_row = n
			"v":
				shot.variant = n
			"t":
				shot.own_turn = n
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"p":
				shot.sapling = n
			"e":
				shot.hide.append("player")
	return shot


## The bushes' row (bushes): every bush (tools/art/trees/src/p3d_bush.py KEYS and the banana).
const BUSH_ROW := ["raspberry", "currant", "rosehip", "viburnum", "blueberry", "shrub", "juniper", "banana", "cocoa"]


## A shot of every bush (BUSH_ROW) in a row west to east on bare ground, the grass and the fluff hidden, no
## interface, named `bushes[-v<variant>][-t<their turn: eighths>][-c<camera turn>][-h<time x 100>][-s<season>]
## [-w<snow x 100>][-p (picked)][-n (no shadows)][-e (the player hidden)][-l<camera tilted low by n>][-k<steep by n>]
## [-y<the player at the shrub, (n - 20) / 10 units south of its foot: walking through it>][-o<one bush's id alone>]
## [-G (no ground, no water)][-z<pixel scale index: nearer>][-m<frames: the player walks north through the shrub (with -y), n frames 0.1 s apart at
## half pace>][-d<the player (n - 20) / 10 units west of the shrub, walking east through it, as -m>][-r (rain)]`: for comparing them with the 3D mockup (p3d_bush.py); `-o…-G` with --magenta shoots a
## bush's picture for «Книга знаний» (tools/art/trees/book_pictures.py). {} for another name.
static func bushes(name: String) -> Dictionary:
	if name != "bushes" and not name.begins_with("bushes-"):
		return {}
	var shot := {"time": 0.42, "season": 1, "bush_row": BUSH_ROW, "weather": "clear", "clouds": 0.0, "rays": false,
		"fog": false, "hud": false, "hide": ["chunks: grass", "effects: fluff in the sun"], "xray": false}
	for p in name.substr(7).split("-", false):
		var n := int(p.substr(1))
		match p[0]:
			"v":
				shot.variant = n
			"t":
				shot.own_turn = n
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"w":
				shot.snow = n / 100.0
			"p":
				shot.picked = true
			"n":
				shot.shadows = false
			"e":
				shot.hide.append("player")
			"l":
				shot.tilt = -n
			"k":
				shot.tilt = n
			"y":
				shot.bush_step = (n - 20) / 10.0
				shot.xray = true
			"o":
				# That bush alone (its id), the player south of it.
				shot.bush_row = [p.substr(1)]
			"G":
				# The ground and the water hidden (with --magenta: the bushes alone on the background).
				shot.hide.append("chunks: ground")
				shot.hide.append("chunks: water")
			"m", "d":
				# Walking through the bushes (BushBrush): they sway and shed.
				shot.press = [KEY_W] if p[0] == "m" else [KEY_D]
				shot.frames_every = n if p[0] == "m" else 24
				shot.frames_ms = 100
				shot.slow = 0.5
				shot.xray = true
				if p[0] == "d":
					shot.bush_west = (n - 20) / 10.0
			"r":
				shot.weather = "rain"
				shot.rain = true
			"z":
				# Nearer: the pixel scale's index (settings.pixel_scale).
				shot.settings = {"pixel_scale": n}
	return shot


## A shot of the stumps felled trees leave (TreeLooks `stumps`) named
## `stumps-g<group 0..2: 7 species each, 3: the willow and the palms>[-h<time x 100>][-c<camera turn>][-s<season>][-w<snow x 100>]
## [-f<fell: the thick tree of each row standing, felled as the shot opens, f frames 0.2 s apart>][-v<the way it
## falls: eighths of a turn, 0 east, 2 toward the camera; away from the player by default>][-a<first row felled>]
## [-n<rows felled: TreeHits.FALLS at most fall at once, the rest only vanish>][-r (grass shown)]`:
## each species a row, its thick, middle and thin stump west to east, on bare ground, the grass hidden (unless `-r`),
## no interface. {} for another name.
static func stumps(name: String) -> Dictionary:
	if not name.begins_with("stumps-"):
		return {}
	var parts := name.substr(7).split("-")
	var shot := {"time": 0.42, "season": 1, "stumps": 0, "weather": "clear", "clouds": 0.0, "rays": false,
		"fog": false, "hud": false, "hide": ["chunks: grass"], "xray": false}
	for p in parts:
		var n := int(p.substr(1))
		match p[0]:
			"g":
				shot.stumps = n
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"w":
				shot.snow = n / 100.0
			"f":
				shot.fell_after = n
			"v":
				shot.fall_way = n
			"a":
				shot.fell_from = n
			"n":
				shot.fell_rows = n
			"r":
				# The grass shown (round the stumps' feet).
				shot.hide.erase("chunks: grass")
	return shot


## A shot of the pieces of wood lying in the woods (TreeLooks `pieces`) named
## `pieces-g<group 0..2: 7 species each, 3: the willow and the palms>-k<kind: 0 log, 1 fallen, 2 broken>[-t<own turn 0..7>]
## [-h<time x 100>][-c<camera turn>][-s<season>][-w<snow x 100>][-x (what stops a body drawn)][-a<the player walks
## north into the nearest row from that many eighths of a cell east of its middle>]`: each species a row of
## that piece, on bare ground, the grass hidden, no interface. {} for another name.
static func pieces(name: String) -> Dictionary:
	if not name.begins_with("pieces-"):
		return {}
	var parts := name.substr(7).split("-")
	var shot := {"time": 0.42, "season": 1, "pieces": 0, "piece_kind": 0, "piece_turn": 0, "weather": "clear",
		"clouds": 0.0, "rays": false, "fog": false, "hud": false, "hide": ["chunks: grass"], "xray": false}
	for p in parts:
		var n := int(p.substr(1))
		match p[0]:
			"g":
				shot.pieces = n
			"k":
				shot.piece_kind = n
			"t":
				shot.piece_turn = n
			"x":
				# What stops a body drawn; the player walking up to the nearest row from the south.
				shot.collide = true
			"a":
				# Walking north into the pieces that many eighths of a cell east of the middle, until they stop them.
				shot.walk_into = [0.0, -1.0]
				shot.pieces_from = n
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"w":
				shot.snow = n / 100.0
	return shot


## A shot in a wood (the heart of a biome, places.place) named
## `wood-<biome>[-h<time x 100>][-c<camera turn>][-s<season>][-f<autumn's leaf fall x 100>][-x (the 3D trees as high
## as their looks: Growth.own_scale left out)]`, under a clear sky, the grass hidden, no interface:
## `wood-pine_wood-h30` a pine wood by the morning sun, for the light and the shadows on the trees. {} for another name.
static func wood(name: String) -> Dictionary:
	if not name.begins_with("wood-"):
		return {}
	var parts := name.substr(5).split("-")
	var shot := {"time": 0.42, "season": 1, "place": parts[0], "weather": "clear", "clouds": 0.0,
		"fog": false, "hud": false, "hide": ["chunks: grass"]}
	for p in parts.slice(1):
		var n := int(p.substr(1))
		match p[0]:
			"c":
				shot.turn = n
			"h":
				shot.time = n / 100.0
			"s":
				shot.season = n
			"f":
				shot.leaf_fall = n / 100.0
			"x":
				shot.exact = true
	return shot


## The steps of «Качество теней» (Settings `shadow_quality`, user 2026-12-11) on one scene, by day and at night
## («shadows-day-0» … «shadows-night-4»): a tall-grass meadow (the grass cast from a fire from «высокое») with a
## birch, a pine and an oak, a shrub and a raspberry bush, stone blocks, a chest and a workbench, a fox and a deer, a
## campfire with a lantern and a torch set down by it, the player holding a torch; the trees south of the player
## cleared so the view shows it all.
const SHADOW_SCENE := {"season": 1, "weather": "clear", "at": [680, -860], "find": "meadow", "find_margin": 12,
	"plant": [["plants:birch", -9, -9], ["plants:pine", 9, -17], ["plants:oak", -5, -21]],
	"bushes": [["plants:shrub", -6, 1], ["plants:raspberry", 7, -1]], "blocks": [[3, -15, 2], [4, -15, 2], [5, -15, 1]],
	"clear_trees": [-14, 3, 14, 30], "put_fire": [0, -12],
	"put": [["tools:lantern", [7, -11], {"near": 3}], ["tools:torch", [-7, -12], {"near": 3}], ["tools:chest", [-4, -5], {"near": 3}],
		["tools:workbench", [5, -6], {"near": 3}]],
	"shadow_zoo": [["animals:deer", 0, 0.0, 0, Vector2(2.5, -1.5)], ["animals:fox", 0, 0.0, 0, Vector2(-2.0, -4.0)]],
	"hands": {"tool": "tools:torch", "facing": "s", "stay": true}, "hud": false, "xray": false}


## `others-torches-N`: the lights in the other players' hands at step N of «Качество теней» (user 2026-12-11): the
## shadows' scene by night without its fire, its lights set down and the player's torch, Боря and Вова with torches
## among the things (team "torches_near"); `others-torches-N-bare` with the grass hidden.
static func others_torches(name: String) -> Dictionary:
	var step := name.trim_prefix("others-torches-")
	# `-bare`: the grass hidden, the shadows on the ground alone (drawn against real).
	var bare := step.ends_with("-bare")
	step = step.trim_suffix("-bare")
	if step == name or not step.is_valid_int():
		return {}
	var shot := SHADOW_SCENE.duplicate(true)
	if bare:
		shot.hide = ["chunks: grass"]
	for k: String in ["put_fire", "hands"]:
		shot.erase(k)
	shot.put = [["tools:chest", [-4, -5], {"near": 3}], ["tools:workbench", [5, -6], {"near": 3}]]
	shot.team = "torches_near"
	shot.shadow_quality = clampi(int(step), 0, 4)
	shot.time = 0.95
	shot.moon = 0.0
	return shot


static func shadow_levels(name: String) -> Dictionary:
	var parts := name.split("-")
	if parts.size() != 3 or parts[0] != "shadows" or not parts[1] in ["day", "night"] or not parts[2].is_valid_int():
		return {}
	var shot := SHADOW_SCENE.duplicate(true)
	shot.shadow_quality = clampi(int(parts[2]), 0, 4)
	shot.time = 0.47 if parts[1] == "day" else 0.95
	if parts[1] == "night":
		shot.moon = 0.0
	return shot


## `moon-fire-N`: the shadows' scene at night under a full moon at step N of «Качество теней»: from «среднее» the moon
## gives up its shadow while the fire's real one is drawn (Sky.moon_yields, user 2026-12-13); `-kept` keeps it as
## before (Sky.keep_moon_shadow). `moon-torch-N[-kept]`: the same with the player's torch alone, no fire or lights set down.
static func moon_fire(name: String) -> Dictionary:
	var kept := name.ends_with("-kept")
	var parts := name.trim_suffix("-kept").split("-")
	if parts.size() != 3 or parts[0] != "moon" or not parts[1] in ["fire", "torch"] or not parts[2].is_valid_int():
		return {}
	var shot := SHADOW_SCENE.duplicate(true)
	if parts[1] == "torch":
		shot.erase("put_fire")
		shot.put = [["tools:chest", [-4, -5], {"near": 3}], ["tools:workbench", [5, -6], {"near": 3}]]
	shot.shadow_quality = clampi(int(parts[2]), 0, 4)
	shot.time = 0.95
	shot.moon = 1.0
	shot.keep_moon = kept
	return shot
