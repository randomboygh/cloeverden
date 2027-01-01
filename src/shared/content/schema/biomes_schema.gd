extends RefCounted
## The fields of `biomes` records (content_schema.gd).
const FIELDS := {
	# by_water: a biome only another one's `by_water` lays (an oasis by a desert's water);
	# volcanic: rare regions of new worlds by a noise of their own (see region_from).
	"where": {"type": "enum", "values": ["climate", "sea", "beach", "rock", "plateau", "swamp", "alpine", "glacier", "cave", "by_water", "volcanic", "island"], "default": "climate"},
	# The climate zone the biome belongs to (with climate 1 a zone's biomes lie side by
	# side): a label for the map, the reports and the test world, not a rule.
	"zone": {"type": "enum", "values": ["", "polar", "north", "temperate", "steppe", "hot", "tropic", "mountain"], "default": ""},
	"warmth": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 1.0]},
	"moisture": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 1.0]},
	# With the world setting drylands 1 the windows the biome is picked by instead of warmth and
	# moisture (empty: the same): the zoned climate of new worlds is milder and wetter than the old
	# one, so the windows of the hottest and driest biomes are moved to where it reaches.
	"dry_warmth": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": []},
	"dry_moisture": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": []},
	"top": {"type": "enum", "values": ["grass", "dirt", "stone", "sand", "clay", "snow", "peat", "salt", "ice", "scree"], "default": "grass"},
	"stone_below": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
	"clay_above": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
	# The ground that shows where the soil noise is above clay_above.
	"clay_as": {"type": "enum", "values": ["grass", "dirt", "stone", "sand", "clay", "snow", "peat", "salt", "ice", "scree"], "default": "clay"},
	"dunes": {"type": "float", "min": 0.0, "default": 0.0},
	# How many tumbleweeds at most roll with the wind round one who stands here (the
	# client's Tumbleweeds, a picture only); 0 none.
	"tumbleweeds": {"type": "int", "min": 0, "max": 8, "default": 0},
	# What the whirls of wind that wander here are of (Whirls): dust on a hot day, fallen leaves in autumn; "" none.
	"whirl": {"type": "enum", "values": ["", "dust", "leaves"], "default": ""},
	"trees": {"type": "shares", "of": "ref:trees", "soft": true, "default": {}, "rel": "spawns"},
	"tree_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"groves": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# The chances of a piece of wood lying in the woods (WorldGen._pieces): a log, a fallen
	# trunk, a broken trunk with a sprout, at one place of each Growth.PIECE_BLOCK square
	# of cells where the biome grows trees, of one of its species.
	"pieces": {"type": "list", "of": "float", "len": 3, "min": 0.0, "max": 1.0, "default": [0.0, 0.0, 0.0]},
	# Grounds besides grass trees grow on here (palms on the sand of a tropical beach).
	"trees_on": {"type": "list", "of": "enum", "values": ["dirt", "stone", "sand", "clay", "snow", "peat", "salt"], "default": []},
	"bushes": {"type": "shares", "of": "ref:bushes", "soft": true, "default": {}, "rel": "spawns"},
	"bush_sparsity": {"type": "int", "min": 0, "default": 0},
	"spawn": {"type": "bool", "default": false},
	# The biome may be chosen for the start of a new world («Start» of «New world», StartFinder),
	# and how hard it is on a newcomer (Biomes.STARTS): mild; cold, the nights ask for a campfire;
	# hot, thirst and weariness by day; frost, from the first evening. "" it is never offered.
	"start": {"type": "enum", "values": ["", "mild", "cold", "hot", "frost"], "default": ""},
	# The bundle's picture of its land for that page (picture.png, shot in the game by
	# tools/art/biomes/pictures.py); "" the page shows the biome's colour.
	"picture": {"type": "string", "default": ""},
	# The chance a bare natural ground cell beside grass grows over in a year where the
	# biome lays grass on top (ActionsNature).
	"grass_back": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
	"sandstorms": {"type": "bool", "default": false},
	# No snow lies all year on the heights (over WorldData.SNOW_LINE) where the climate
	# is as warm as this biome's or warmer (a desert's hills): it thins out from the
	# lowest warmth of the biome over LandLayout.SNOWLESS_FADE.
	"snowless_peaks": {"type": "bool", "default": false},
	# With the setting landscape 1: land of this biome within `by_water_reach` cells of a
	# lake or a river is the biome named here instead (an oasis, green banks in a desert).
	"by_water": {"type": "ref:biomes", "soft": true, "default": "", "rel": "spawns"},
	"by_water_reach": {"type": "int", "min": 0, "max": 64, "default": 0},
	# With the setting landscape 1: a share (0..1) of the level open ground of a swamp
	# that stands a level up in a grassy hummock.
	"hummocks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# How thick a fog lies over the biome's ground all day, thicker at dawn and dusk
	# (the client's Sky, near the player), 0..1.
	"mist": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# How strong the northern lights are over the biome on a clear winter night (the
	# client's AirEffects, by the biome under the player), 0..1; 0 none.
	"aurora": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"color": {"type": "color"},
	# A special place (backlog 2к item 5, Places): a player who sees the biome's land (or
	# stands in a hall of this kind of cave) gets it on their map with this picture (an id
	# of the client's PlaceMarks.PICTURES) and the biome's title; "" none.
	"landmark": {"type": "enum", "values": ["", "island", "oasis", "volcano", "crystal", "lava", "mushroom", "flooded", "glacier", "salt", "red_rocks"], "default": ""},
	# The colour the biome's ground and water take instead of their own, by the names
	# of the `top` field and water (white sand and turquoise water by a tropical beach,
	# yellow grass in a savanna): the client tints the texture toward it.
	"tints": {"type": "colors", "keys": ["grass", "dirt", "sand", "clay", "snow", "peat", "salt", "water"], "default": {}},
	# What the land strews over its turf and moss beside their own marks (Biomes.MARKS, tools/art/ground_marks/lands.py):
	# needles and roots, old leaves, dry tussocks and bare crust, lichens and stones the frost has sorted.
	"marks": {"type": "enum", "values": ["none", "needles", "leaves", "dry", "lichen"], "default": "none"},
	# A kind of cave (where: cave; the halls of new worlds, WorldGen._halls): each region of
	# CAVE_REGION cells of a tier of halls is one kind, picked by `cave_share` among the
	# kinds of that tier (upper, or lower: TIER_GAP deeper). Its floor and the rock round it
	# are of these materials ("" leaves stone); water stands over the floor to the share
	# `flood` of a hall's height; where the floor dips deepest (the hall's size over
	# `pools_from`, 0..1) it is a pool of `pools`; on the floor a
	# column now and then (`crystal_chance`) is a block of `crystals`.
	"tier": {"type": "enum", "values": ["upper", "lower"], "default": "upper"},
	"cave_share": {"type": "float", "min": 0.0, "default": 1.0},
	# A kind of cave that takes the place of another of its tier: of the regions that are `instead_of`'s
	# (the plain cave's), where the land over the middle is one of `under` (empty: any land), the share
	# `cave_share` (0..1) are its own. The regions of the other kinds stay as they were without it.
	"instead_of": {"type": "ref:biomes", "soft": true, "default": "", "rel": "lives_in"},
	"under": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	"cave_floor": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"cave_walls": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"flood": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"pools": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"pools_from": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
	"crystals": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"crystal_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Grounds of the mods' materials instead of the named ones: `ground` instead of `top`,
	# `ground_below` instead of the stone below `stone_below`, `ground_above` instead of
	# `clay_as` above `clay_above` ("" keeps the named one; soft, so without its bundle too).
	"ground": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"ground_below": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"ground_above": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	# With the setting grounds 1: the material that shows in patches of the biome's grass where
	# the soil noise is above `moss_above` (moss on a wood's floor; "" none; soft).
	"moss": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"moss_above": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
	# Volcanic land (where: volcanic; the setting landscape 1, LandLayout._volcanic): land
	# where the region noise is over `region_from` (-1..1; the higher, the rarer); in a grid
	# cell of CONE_GRID cells of it a cone stands with the chance `cones`, `cone_rise` levels
	# high and `cone_reach` cells round, its crater (the share `crater_share` of its reach)
	# floored with `crater`; hot springs where the soil noise is under `springs_below`.
	"region_from": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
	"cones": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"cone_rise": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 30, "default": [12, 20]},
	"cone_reach": {"type": "list", "of": "int", "len": 2, "min": 8, "max": 60, "default": [28, 44]},
	"crater_share": {"type": "float", "min": 0.0, "max": 0.6, "default": 0.22},
	"crater": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
	"springs_below": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
	# How warm (degrees) the water in this land feels to a body in it (hot springs: WorldCells.water_heat): it
	# steams and never freezes; 0 for plain water.
	"water_heat": {"type": "float", "min": 0.0, "max": 45.0, "default": 0.0},
	# With the setting springs 1: the chance a spring of clean water rises in a square of
	# LandLayout.SPRING_GRID cells of the biome (at the square's one spot, see _springs).
	"spring_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
}
