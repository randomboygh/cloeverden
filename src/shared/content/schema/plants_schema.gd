extends RefCounted
## The fields of `plants` records (content_schema.gd).
const FIELDS := {
	"kind": {"type": "enum", "values": ["tuft", "tall_grass", "flowers", "herbs", "ears", "reeds", "moss",
		"mushrooms", "glow_mushrooms", "custom", "crop", "sapling", "giant", "weed"]},
	"gives": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "mow"},
	"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	# Items found now and then besides (wild seeds in the grass): item -> the chance
	# (0..1) one of it drops with each plant cut, rolled apart from `chance`.
	"finds": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "mow"},
	"pick": {"type": "bool", "default": false},
	# What digging the cell it grows on gives besides the cell's own (madder root,
	# ActionsDig.dig): item -> how many.
	"root": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "dig_out"},
	# A deposit, no plant to cut (obsidian on basalt, sulphur by a hot spring): item -> how many a tool of class `dig`
	# with the power of `hardness` breaks off it (Tools.can_break, ActionsDig.deposit_at). The ground under it stays,
	# and it grows there again in spring; a weaker tool leaves it and the ground under it be.
	"breaks_to": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "dig"},
	"dig": {"type": "enum", "values": ["shovel", "pickaxe"], "default": "pickaxe"},
	"hardness": {"type": "int", "min": 0, "default": 1},
	# A deposit (`breaks_to`) the map remembers once the player saw it, as it does ore and clay (Deposits).
	"on_map": {"type": "bool", "default": false},
	"bloom": {"type": "color", "default": null},
	"perch": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.25},
	# How much a cell where this grows feeds the bees of a hive near it (Hives.bloom), 0..1.
	"nectar": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"winter": {"type": "bool", "default": true},
	# Its berries show over the snow in winter and it is picked from under it (cranberries, backlog 2д.4).
	"snow_berries": {"type": "bool", "default": false},
	"sprite": {"type": "string", "default": ""},
	"frames": {"type": "int", "min": 1, "default": 1},
	# How many cards side by side draw one frame (a sapling wider than a crop): the
	# sprite's frames are each `across` columns of PLANT_W px, left to right.
	"across": {"type": "int", "min": 1, "max": 4, "default": 1},
	# About half the plants are drawn mirrored left to right, by where they stand (grass.gdshader `mirrored`); false
	# for a picture with a light drawn on one side (a mushroom's cap, a pumpkin), which would show from the other.
	"mirror": {"type": "bool", "default": true},
	# bare: open ground other than grass (the sand and stone of a desert: cacti); water:
	# the surface of still water (a lake, a pond, a swamp's pools; not the sea, not a river),
	# its picture lying flat on it (water lilies; Grass.on_water); seafloor: the floor under the sea, standing on
	# its own ground (`on`), picked from the surface over it (corals on a reef; Grass.on_floor).
	"grows": {"type": "enum", "values": ["meadow", "shade", "woods", "bank", "field", "bare", "water", "seafloor"], "default": "meadow"},
	# A plant that grows on water (or on the sea's floor) does so where the water is at most this many cells deep.
	"water_depth": {"type": "int", "min": 1, "max": 16, "default": 4},
	# On the floor under the water (grows: seafloor): only where it is at least this many cells deep; and it is taken only
	# by one who dived to it (mussels, seaweed; ActionsDive), not from the surface as a coral. With `fresh_water` it grows
	# on the bed of lakes and rivers instead of the sea's.
	"water_from": {"type": "int", "min": 1, "max": 16, "default": 1},
	"dive": {"type": "bool", "default": false},
	# A custom plant grows only within this many cells of water (a sundew round the bog
	# pools; Grass._near_water); 0 anywhere its `grows` says.
	"near_water": {"type": "int", "min": 0, "max": 8, "default": 0},
	# That water is a lake's, a river's or a hot spring's, not the sea's (sulphur round the springs of a volcano).
	"fresh_water": {"type": "bool", "default": false},
	# The share of the places within `near_water` cells of water a custom plant grows
	# on, when it grows there more often than its `cover` (sedge by the water); with it
	# set, `near_water` no longer keeps the plant from the rest of its ground. -1 unset.
	"water_cover": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
	# How a plant drawn from its own picture changes as it stands (grass.gdshader): shy — it folds as someone
	# passes, night — it opens at dusk; the second half of its frames is the plant so
	# (the folded, the open one). sun — its head turns after the sun and back to the east by night (a sunflower): all
	# its frames sixteen times over (Plants.SUN_VIEWS), its head facing the viewer first, then turned a sixteenth of a
	# circle farther to the right each time (the ninth looks away), all in the same light. Texels of its picture with an
	# alpha of 200..240 glint in the sun (dew).
	"looks": {"type": "enum", "values": ["", "shy", "night", "sun"], "default": ""},
	# Picking it breathes out a puff of spores (a puffball; the client's Effects.puff).
	"puff": {"type": "bool", "default": false},
	# It comes up only after rain (Clock.shrooms; a puffball): grows on a soaked ground
	# once the rain stops, each place a little sooner or later, and goes after some dry days.
	"after_rain": {"type": "bool", "default": false},
	# It comes up only in autumn, in a wave (Clock.autumn_wave): place by place from the first
	# days of autumn, and goes at its end (honey fungus, porcini).
	"autumn": {"type": "bool", "default": false},
	# A custom plant that comes up only while a rare phenomenon that names it lasts (the `drifts` of `phenomena`:
	# the flowers of the steppe in bloom), place by place in its wave (Calendar.bloom), whatever its `grows` says.
	"phenomenon": {"type": "bool", "default": false},
	# How far the tips of a custom plant, a crop or a sapling sway in the wind, as a share
	# of a grass tuft's (grass.gdshader, PixelTextures.sway_texel); 0 stiff (a cactus, a puffball).
	"sway": {"type": "float", "min": 0.0, "max": 2.0, "default": 1.0},
	# grass: the picture is greys the shader multiplies with the grass colour of the place
	# (twice the grey; 128 the grass itself), so the plant takes the meadow's tint (sedge).
	"tint": {"type": "enum", "values": ["", "grass"], "default": ""},
	# Stepping on it crushes it (ActionsDig.tread), and its spores make the one who
	# stepped see the picture swim and blur this many seconds (Vitals.spores_in); 0 never.
	"crush": {"type": "float", "min": 0.0, "max": 60.0, "default": 0.0},
	# A custom plant a body cannot walk through, two cells high round its root, like a
	# trunk (Grass.solid_plant, Body); one that `pricks` takes that much health from
	# whoever touches it, now and then (Character._touch_spines; a cactus).
	"solid": {"type": "bool", "default": false},
	"pricks": {"type": "float", "min": 0.0, "max": 50.0, "default": 0.0},
	# The share of the places on the open meadows (Grass.RING_GRID cells apart) where
	# it grows in a fairy ring (Grass.fairy_ring); 0 never.
	"rings": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Of the cells in the shade of the crowns where the plant's noise is high, the share it
	# grows on (Grass._forest_floor; glowing mushrooms; a mushroom cave has its own count).
	"forest_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.55},
	# Of the ground cells beside a trunk (a tree's, a stump's, on their four sides, its foot at their level), the
	# share where it comes up against the bark (Grass.at_trunk; mushrooms, and a custom plant: honey fungus); 0 never.
	"trunks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# A custom plant: the same share beside a stump or a trunk lying in the woods, in place of `trunks`
	# (Grass.trunk_way; honey fungus); -1 as `trunks`.
	"stumps": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
	# A crop (kind crop, sown on a bed from an item with `crop`): the days it grows in
	# the warm seasons on a wet bed until it is ripe (its last frame), and whether a
	# scythe cuts it (grain, flax), not only hands and a sickle.
	"grow_days": {"type": "float", "min": 0.0, "default": 0.0},
	"mown": {"type": "bool", "default": false},
	# A crop's giant (a plant of kind giant: one frame `across` 4, its `gives`): four ripe beds of the crop
	# side by side (a square of 2x2) grow together into it, at the chance `giant_chance` when the last of
	# them ripens (ActionsFarm.try_giant); reaped, it gives its own `gives` in place of theirs.
	"giant": {"type": "ref:plants", "soft": true, "default": "", "rel": "grows_into", "via": "sow"},
	"giant_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# A crop that feeds the soil (peas, backlog 2и item 2): the bed it is reaped from stays fertilised for the next
	# sowing at this pace, as by compost (`fertilises`); 0 leaves the bed as it was.
	"leaves_fed": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
	# What a ripe crop crosses into (flowers, backlog 2г item 32): watered by a can while ripe crop `with` grows
	# beside it, side by side, it makes crop `makes` at the chance `chance` a day (more with the farming skill,
	# ActionsFarm.cross): a sprout on a free bed by the pair, else its seeds in the bag. Either of the two may
	# list the pair (Plants.CROSSES).
	"crosses": {"type": "entries", "default": [], "fields": {
		"with": {"type": "ref:plants", "soft": true, "rel": "requires"},
		"makes": {"type": "ref:plants", "soft": true, "rel": "grows_into", "via": "sow"},
		"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
	}},
	# Weeds (kind weed, one record: ActionsFarm): the chance a day a bed with none gets them in the warm seasons,
	# that share of it under a greenhouse, and the pace a crop keeps under grown weeds (less as they grow).
	"sprouts": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"under_glass": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	"slows": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	# A sapling (kind sapling, planted from an item with `crop` on open ground): the tree
	# it becomes when it has grown its `grow_days`.
	"tree": {"type": "ref:trees", "soft": true, "default": "", "rel": "grows_into", "via": "sow"},
	# The share of its `grow_days` after which a sapling is a young tree (0: never),
	# the smallest of its species (Growth.place_young), felled for branches.
	"young": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"cover": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.3},
	"clumps": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
	# How wide its clumps are, in cells about (the scale of their noise): fields of it
	# want wide ones.
	"clump_size": {"type": "float", "min": 2.0, "max": 64.0, "default": 10.0},
	# Groups (Grass.in_group): a custom plant with `group_grid` above 0 grows only in
	# groups, at most one in each square this many cells across (its `cover` and
	# `near_water` unused then): a share `groves` of the squares holds a big group of
	# `grove_size` plants (the least and the most), a share `groups` a small one of
	# `group_size`, the plants `group_gap` cells apart at least (cacti: oases and twos, threes).
	"group_grid": {"type": "int", "min": 0, "max": 128, "default": 0},
	"groves": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"grove_size": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 40, "default": [5, 10]},
	"groups": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"group_size": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 40, "default": [2, 3]},
	"group_gap": {"type": "int", "min": 1, "max": 8, "default": 2},
	# Only in these biomes (none: anywhere its `grows` says).
	"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	# A custom plant that grows only on the ground of these materials, open or shaded,
	# whatever its `grows` says (morels and fireweed on a burn).
	"on": {"type": "list", "of": "ref:materials", "soft": true, "default": [], "rel": "lives_in"},
	# A custom plant that grows only on grass over a vein of one of these ores (materials), lying at most
	# `ore_depth` cells under its ground, on the share `cover` of such cells (Grass._over_ore): a sign
	# of the ore to dig for (copperwort, rustwort).
	"over_ore": {"type": "list", "of": "ref:materials", "soft": true, "default": [], "rel": "lives_in"},
	"ore_depth": {"type": "int", "min": 1, "max": 32, "default": 8},
}
