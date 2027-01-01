extends RefCounted
## How a new world starts (Starts): what bare hands do (Tools.HAND: their power, the
## cells a swing takes, the seconds it lasts, the cells they reach, the grass they cut,
## and how many times slower than they swing they dig soft ground), what the bag holds
## and what stands by the spawn, each thing `at` so many cells east and south of it.
const FIELDS := {
	"hand_power": {"type": "int", "min": 0, "default": 1},
	"hand_area": {"type": "int", "min": 1, "default": 1},
	"hand_swing": {"type": "float", "min": 0.05, "default": 0.45},
	"hand_reach": {"type": "int", "min": 1, "default": 4},
	"hand_blow_reach": {"type": "float", "min": 0.1, "max": 3.0, "default": 0.9},
	"hand_mows": {"type": "enum", "values": ["none", "tall", "all"], "default": "all"},
	"hand_slow": {"type": "float", "min": 1.0, "default": 2.0},
	"bag": {"type": "amounts", "of": "ref:items", "default": {}, "rel": "starts_with"},
	"camp": {"type": "entries", "default": [], "fields": {
		"item": {"type": "ref:items", "rel": "starts_with"},
		"at": {"type": "list", "of": "int", "len": 2},
	}},
	# A start in a biome the world's host chose (StartFinder): how many cells from the world's
	# middle it is looked for, and what must be near it, else the search goes on: the share of
	# the land round it that is of the biome, the cells on foot to fresh water at most, the trees
	# and the plants with food (fruit trees, bushes with berries) within StartLook.NEAR cells at least.
	"seek_reach": {"type": "int", "min": 0, "max": 32768, "default": 8192},
	"near_share": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
	"near_water": {"type": "int", "min": 0, "default": 192},
	"near_trees": {"type": "int", "min": 0, "default": 20},
	"near_food": {"type": "int", "min": 0, "default": 5},
}
