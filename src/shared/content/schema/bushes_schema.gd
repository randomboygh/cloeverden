extends RefCounted
## The fields of `bushes` records (content_schema.gd).
const FIELDS := {
	# The bundle's picture of the bush for its card in «Книга знаний» (bush/book.png, shot in
	# the game by tools/art/trees/book_pictures.py); "" the card shows what it gives.
	"book": {"type": "string", "default": ""},
	"tint": {"type": "color"},
	"berries": {"type": "color", "default": null},
	"berry_cards": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"cards": {"type": "int", "min": 1},
	"rise": {"type": "float", "min": 0.0},
	"spread": {"type": "vec3"},
	"small": {"type": "bool", "default": false},
	# The file of its looks in 3D in its bundle (the client's TreeVolumes, written by
	# tools/art/trees/src/export_bush.py), "" none: drawn as leaf clusters (Foliage.bushes).
	"volume": {"type": "string", "default": ""},
	"fruit": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
	"fruit_count": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
	# The share of its berries that still hangs in winter (rose hip, guelder rose), as a tree's `winter_fruit`.
	"winter_fruit": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"twigs": {"type": "int", "min": 0, "default": 0},
	"twig": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
	"item": {"type": "ref:items", "default": "", "rel": "drops", "via": "dig_out"},
	# Nature on its own (ActionsNature): the chance the bush puts a new one of its kind
	# beside it in a year, how far (cells) and the tries to find a spot.
	"seeding": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.15},
	"seed_reach": {"type": "int", "min": 1, "default": 3},
	"seed_tries": {"type": "int", "min": 1, "default": 4},
}
