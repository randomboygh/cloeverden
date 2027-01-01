extends RefCounted
## The fields of `trees` records (content_schema.gd).
const FIELDS := {
	"leaves": {"type": "enum", "values": ["broad", "needles"]},
	"shape": {"type": "enum", "values": ["", "round", "lobed", "column", "weeping", "umbrella", "cone", "palm"], "default": ""},
	"leaf": {"type": "enum", "values": ["", "pointed", "soft", "curly", "scales", "needles"], "default": ""},
	"blossom": {"type": "color", "default": null},
	# How much a tree of this kind in bloom feeds the bees of a hive near it (Hives.bloom), 0..1.
	"nectar": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"dead": {"type": "bool", "default": false},
	"trunk": {"type": "list", "of": "int", "len": 2, "min": 0},
	"girth": {"type": "list", "of": "int", "len": 2, "min": 2, "max": 24, "default": [6, 6]},
	"taper": {"type": "float", "min": 0.0, "default": 0.0},
	"crook": {"type": "int", "min": 0, "default": 0},
	"roots": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
	# How many texels up the trunk the roots stand on stilts (mangrove), 0 low roots.
	"stilts": {"type": "int", "min": 0, "max": 8, "default": 0},
	"branches": {"type": "float", "min": 0.2, "max": 2.0, "default": 1.0},
	# What lives on its bark, each 0..1 (tree_volume.gdshader's bark_life): how high moss climbs from its foot, how
	# much lichen, resin and how many of its thick trunks have a hollow.
	"bark_marks": {"type": "list", "of": "float", "len": 4, "min": 0.0, "max": 1.0, "default": [0.0, 0.0, 0.0, 0.0]},
	"crown": {"type": "list", "of": "float", "len": 3, "min": 0.0},
	"tints": {"type": "list", "of": "color", "least": 1},
	"bark": {"type": "string", "default": ""},
	# The bundle's file of the species' looks (tree/look.yaml, see TreeLooks), which names
	# the file it is drawn from in 3D (`volume`, TreeVolumes). Every species has both: a
	# grown tree is drawn only so (a young one without 3D looks in leaf clusters).
	"picture": {"type": "string"},
	# The bundle's picture of a grown tree for its card in «Книга знаний» (tree/book.png,
	# shot in the game by tools/art/trees/book_pictures.py); "" the card shows what it gives.
	"book": {"type": "string", "default": ""},
	"bare": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"seed": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
	"log": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "fell"},
	# What a cup hung on its trunk fills with, day after day (an item's `taps`; Taps).
	"sap": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "tap"},
	"twig": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
	"hits": {"type": "int", "min": 1, "default": 4},
	# The least power of the axe that takes its wood (mahogany: an iron one's), 0 any; a young one falls to any.
	"hardness": {"type": "int", "min": 0, "default": 0},
	"twigs": {"type": "int", "min": 0, "default": 0},
	"seeds": {"type": "int", "min": 0, "default": 0},
	# The chance a felled tree leaves its `seed` under its crown, and how many then ([least, most]).
	"seed_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	"seed_fall": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [2, 4]},
	# Shaken by hand (ActionsGather._from_tree): how many things fall off its crown at a shake ([least,
	# most]), each of what it has left this year (ripe fruit, in autumn its seeds, its twigs).
	"shake": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [1, 3]},
	# The grounds besides grass, bare ground and a bed its seed takes root on (planted or by itself):
	# sand (the material of role beach), clay (role bank) and the rest as a biome's `trees_on`.
	"roots_on": {"type": "list", "of": "enum", "values": ["stone", "sand", "clay", "snow", "peat", "salt"], "default": []},
	# Its fruit (a cherry, an apple): picked by hand from the tree while it is ripe (the
	# seasons of a bush's berries, Bushes.BERRY_AMOUNT), `fruits` of it a year; some fall
	# when it is felled then. The client draws them on its crown (look.yaml `fruit`).
	"fruit": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
	"fruits": {"type": "int", "min": 0, "default": 0},
	# The share of its fruit that still hangs in winter (rowan): picked then, after the frost (its item's `frosted`).
	"winter_fruit": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# How many of its ripe fruit fall by themselves a day (Storms: ripe past
	# Trees.FRUIT_FALL_FROM), to lie under its crown.
	"fruit_drop": {"type": "float", "min": 0.0, "max": 5.0, "default": 0.0},
	# Nature on its own (ActionsNature): the chance a grown tree's seed takes root near it
	# in a year, how far (cells), how many columns round the spot must be free of trunks
	# and the tries to find a spot.
	"seeding": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.12},
	"seed_reach": {"type": "int", "min": 1, "default": 7},
	"seed_room": {"type": "int", "min": 0, "default": 3},
	"seed_tries": {"type": "int", "min": 1, "default": 4},
	# Nature on its own (ActionsNature.sprout_stumps): a stump of it left in the ground (not
	# uprooted) grows into a young tree of its kind this many warm years (spring to autumn)
	# after it was cut; 0 never (conifers, palms).
	"stump_sprouts": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	# Nature on its own (ActionsNature.grow_great): a thick tree grown from a sapling becomes a great one this many warm
	# years (spring to autumn) after it became a tree; 0 never.
	"great_years": {"type": "float", "min": 0.0, "max": 100.0, "default": 3.0},
}
