extends RefCounted
## The scenes the pictures of the collectible cards are cut from (tools/art/cards/README.md): the shot tool's keys
## (tools/shot/), filmed by shot_depth.gd with their depth and, where `hero` names groups of RenderToggles, once more
## without them. Its own keys: `moor`, `beasts_held`, `strides`, `whole_crowns` (_take_pictures there), `pool` (_go_to_place).

const Shots = preload("res://tools/shot/shots.gd")

const B := {"settle": true, "hud": false, "xray": false, "shadow_quality": 4, "no_leaves": true, "settings": {"pixel_scale": 0}}
const MAN := {"build": "normal", "skin": 3, "hair": "short", "hair_colour": 2, "eyes": 1, "face": "stubble"}
const WOMAN := {"build": "slim", "skin": 1, "hair": "long", "hair_colour": 5, "eyes": 2, "face": "none"}
const MILD := ["tools:leather_hat", "tools:linen_shirt", "tools:linen_trousers", "tools:high_boots"]
const WORK := ["tools:bandana", "tools:linen_shirt", "tools:leather_trousers", "tools:high_boots"]
const FUR := ["tools:fur_hat", "tools:fur_coat", "tools:fur_boots"]
const GEAR := {"body": "tools:linen_shirt", "legs": "tools:leather_trousers", "feet": "tools:high_boots"}
## No frost at the edges of the picture in winter.
const COLD := {"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0]}
## Outdoors every crown is filmed whole, none gives way over the one filmed (under the earth the roof must: `shot`).
const LAND := {"time": 0.42, "season": 1, "weather": "clear", "whole_crowns": true, "hide": ["player"]}
const LAWN := {"time": 0.45, "whole_crowns": true, "season": 1, "weather": "clear", "find": "lawn", "clear_trees": [-16, -14, 16, 16], "clear_leaves": true}
## The trees taken away round the beasts of a wood, farthest towards the camera: their crowns would stand before them.
const GLADE := [-6, -4, 8, 21]
## The same for a wide open place without a shadow on it.
const OPEN := [-12, -12, 14, 20]
## The caves of the gems are far from one another in the usual world of the shots.
const GEMS := {"time": 0.45, "season": 1, "world": Shots.GEM_WORLD}
const CAVES := [20261018, {"caves": 2, "cave_shape": 2}]
const HOUSE := {"time": 0.7, "season": 1, "weather": "clear", "find": "lawn", "clear_trees": [-18, -22, 18, 14], "clear_leaves": true,
	"hide": ["player"]}


static func shot(base: Dictionary, more := {}) -> Dictionary:
	if more.has("cave_kind"):
		more = more.merged({"whole_crowns": false})
	return more.merged(base).merged(B)


## A craftsman beside the things of the trade, in a yard laid with `floor` ("" on the grass).
static func trade(floor: String, put: Array, more := {}) -> Dictionary:
	return shot(LAWN, more.merged({"put": put, "looks": MAN, "wear": WORK, "hero": ["player"]}).merged(
		{"pave": [[floor, -5, -5, 5, 3]]} if floor != "" else {"hide": ["chunks: grass"]}))


## Beasts of one kind, [cells east, cells south, what they do] each, in a place of theirs.
static func beasts(base: Dictionary, kind: String, list: Array, more := {}) -> Dictionary:
	return shot(base, more.merged({"beasts": list.map(func(b: Array) -> Array: return ["animals:" + kind] + b), "hide": ["player"],
		"hero": ["animals"]}))


## Beasts of a cave in a hall at `at`, its floor at level `y` (_stage_hall there), by the light of lamps.
static func hall(at: Array, y: int, list: Array, lamps: Array, more := {}) -> Dictionary:
	return shot(LAND, {"world": CAVES, "at": at, "y": y, "whole_crowns": false, "hero": ["animals"], "hall": more.merged({"lamps": lamps,
		"beasts": list.map(func(b: Array) -> Array: return ["animals:" + b[0]] + b.slice(1))})})


static func house(id: String, front: int, more := {}) -> Dictionary:
	return shot(HOUSE, more.merged({"blueprint": "core:" + id, "blueprint_opts": {"front": front}}))


static var SHOTS := {
	# Places.
	"red_rocks": shot(LAND, {"place": "red_rocks", "time": 0.7}),
	"salt_flat": shot(LAND, {"place": "salt_flat"}),
	"desert": shot(LAND, {"place": "desert", "grove_of": "plants:cactus", "time": 0.66}),
	"savanna": shot(LAND, {"search_from": [-4464, -1776], "place": "savanna", "time": 0.68}),
	"maple_wood": shot(LAND, {"place": "maple_wood", "season": 2}),
	"birch_grove": shot(LAND, {"place": "birch_grove", "season": 0}),
	"pine_wood": shot(LAND, {"place": "pine_wood", "time": 0.32}),
	"taiga": shot(LAND, {"place": "taiga", "time": 0.32}),
	"tundra": shot(LAND, {"place": "tundra"}),
	"steppe": shot(LAND, {"place": "steppe", "time": 0.7}),
	"jungle": shot(LAND, {"place": "jungle"}),
	"mangrove": shot(LAND, {"place": "mangrove"}),
	"swamp": shot(LAND, {"place": "swamp", "time": 0.32}),
	"palm_beach": shot(LAND, {"place": "sea_palms"}),
	"island": shot(LAND, {"place": "tropical_island"}),
	"alpine_meadow": shot(LAND, {"place": "plateau", "clear_trees": [-6, -9, 7, 8]}),
	"ice_waste": shot(LAND, COLD.merged({"place": "ice_waste", "season": 3, "snow": 1.0})),
	"oasis": shot(LAND, {"at": [-3761, -1540]}),
	"glacier": shot(LAND, {"at": [3568, -3950]}),
	"volcano": shot(LAND, {"place": "crater", "time": 0.95, "moon": 0.0}),
	"crystal_cave": shot(LAND, {"cave_kind": "crystal_cave", "cave_mark": "crystal", "hide": []}),
	"lava_cave": shot(LAND, {"cave_kind": "lava_cave", "cave_mark": "lava"}),
	"mushroom_cave": shot(LAND, {"cave_kind": "mushroom_cave", "cave_mark": "mycelium", "hide": []}),
	# The beasts of the caves, in halls of the world of many caves.
	"bat": hall([-295, -442], 2, [["bat", 0, 0, "wander", 2.4], ["bat", 2.4, 1.2, "wander", 2.0], ["bat", -2.4, 1.6, "wander", 1.6]], [[-3, 5], [5, -1], [3, 5], [-1, -4]]),
	"salamander": hall([-131, -310], 15, [["salamander", 0, 0, "stand"], ["salamander", 2.4, 2.4, "stand"]], [[-5, 2], [4, -4], [5, 4], [-2, 5]]),
	"mole": hall([-206, -320], 3, [["mole", 0, 1, "stand"], ["mole", -1.6, 0, "peek"]], [[-5, 3], [5, 3], [-4, -3], [0, 5]]),
	"cave_crayfish": shot(LAND, {"cave_kind": "flooded_cave", "cave_mark": "water", "pool": true, "hero": ["animals"], "hall": {"lamps": [[-3, 1], [2, 2], [0, -3], [-2, 3]],
		"beasts": [["animals:crayfish", 0, 0, "stand"], ["animals:crayfish", -1.4, 1.2, "stand"]]}}),
	"cave_spider": hall([-205, -319], 3, [["cave_spider", 0, 1, "stand"]], [[-5, 3], [5, 3], [-4, -3], [0, 5]], {"home": ["animals:spider_web", -1, -1], "lamp": "tools:glow_lamp"}),
	"centipede": hall([-309, -237], 3, [["centipede", 0, 0, "stand"]], [[-4, -4], [5, 2], [-4, 4], [2, 5]], {"lamp": "tools:glow_lamp"}),
	"flooded_cave": shot(LAND, {"cave_kind": "flooded_cave", "cave_mark": "water", "pool": true, "hide": [], "hands": {"tool": "tools:torch", "facing": "s", "stay": true}}),
	# The sky.
	"storm": shot(LAND, {"weather": "storm", "time": 0.6, "find": "lawn", "strikes": [3], "frames_every": 8, "frames_ms": 0}),
	"downpour": shot(LAND, {"weather": "downpour", "find": "meadow", "puddles": 1.0}),
	"hail": shot(LAND, {"weather": "hail", "season": 0, "find": "meadow"}),
	"dense_fog": shot(LAND, {"weather": "dense_fog", "season": 2, "time": 0.33, "place": "river"}),
	"morning_fog": shot(LAND, {"time": 0.28, "season": 2, "morning_fog": 1, "place": "lake"}),
	"leaf_fall": shot(LAND, {"season": 2, "place": "river"}),
	"rainbow": shot(LAND, {"time": 0.32, "after_rain": 1.0, "puddles": 0.6, "rainbow": 1.0, "find": "meadow"}),
	"fireflies": shot(LAND, {"time": 0.84, "moon": 0.5, "place": "lake", "shore": true, "hide": [], "looks": WOMAN, "wear": MILD,
		"hands": {"tool": "tools:firefly_jar", "facing": "s"}, "hero": ["player"]}),
	"tulips": shot(LAND, {"season": 0, "place": "steppe", "phenomenon": "biomes:tulip_bloom"}),
	"poppies": shot(LAND, {"season": 1, "place": "steppe", "phenomenon": "biomes:poppy_bloom", "time": 0.7, "hide": ["player", "animals"]}),
	"feathers": shot(LAND, {"season": 1, "place": "steppe", "phenomenon": "biomes:feather_bloom", "time": 0.7}),
	"sandstorm": shot(LAND, {"weather": "sandstorm", "place": "desert"}),
	"wildfire": shot(LAND, {"time": 0.92, "forest": true, "warm": true, "wildfire": [40.0, 2, 3], "hide": ["player", "chunks: grass"]}),
	"snowfall": shot(LAND, COLD.merged({"weather": "snow", "season": 3, "snow": 0.6, "forest": true})),
	"blizzard": shot(LAWN, COLD.merged({"weather": "blizzard", "season": 3, "snow": 1.0, "looks": MAN, "wear": FUR, "hero": ["player"]})),
	"aurora": shot(LAND, COLD.merged({"time": 0.97, "season": 3, "at": [3272, -1352], "aurora": 1.0, "moon": 0.5, "snow": 0.8})),
	"eclipse": shot(LAND, {"time": 0.36, "place": "beach", "eclipse": 0.75, "clear_trees": OPEN, "plant": [["plants:oak", 2, -4], ["plants:oak", 8, -1]], "hide": ["player", "chunks: grass"]}),
	"meteorite": shot(LAND, {"time": 0.95, "moon": 0.6, "place": "taiga", "beasts": [], "hide": ["player", "chunks: grass"], "meteor": 1.3}),
	"bird_flight": shot(LAND, {"season": 2, "at": [1150, -492], "phenomenon": "animals:flight_south", "wedge": ["animals:goose", 7, 3], "hero": ["animals"]}),
	# Beasts: each kind is filmed alone (a run of its own), or those of the shot before stand in its picture.
	"bear": beasts(LAND, "bear", [[0, 0, "stand"]], {"place": "taiga", "clear_trees": GLADE}),
	"boar": beasts(LAND, "boar", [[-1, 0, "stand"], [2, 2, "eat"]], {"place": "maple_wood", "clear_trees": GLADE, "season": 2, "no_leaves": false}),
	"deer": beasts(LAND, "deer", [[-1, 0, "stand"], [2, 2, "eat"]], {"place": "birch_grove", "clear_trees": GLADE, "time": 0.34}),
	"fox": beasts(LAWN, "fox", [[0, 0, "stand"], [3, 2, "stand"]], COLD.merged({"season": 3, "snow": 0.8, "time": 0.68})),
	"rabbit": beasts(LAWN, "rabbit", [[0, 0, "stand"], [2, 1, "eat"], [-2, 2, "eat"]]),
	"hedgehog": beasts(LAND, "hedgehog", [[0, 0, "stand"], [2, 1, "stand"]], {"forest": true, "clear_trees": GLADE, "season": 2,
		"hide": ["player", "chunks: grass"], "no_leaves": false}),
	"squirrel": beasts(LAND, "squirrel", [[0, 0, "stand"], [2, 1, "stand"]], {"place": "pine_wood", "clear_trees": GLADE, "season": 2,
		"hide": ["player", "chunks: grass"]}),
	"cat": beasts(LAWN, "cat", [[0, 0, "stand"], [2, 1, "stand"]], {"time": 0.725, "put": [["core:campfire", [-1.0, -2.0], {"fuel": 2000.0}], ["tools:rug_wide", [1.0, 0.0]]]}),
	"frog": beasts(LAND, "frog", [[0, 0, "stand"], [1, 1, "stand"], [-1, 2, "stand"]], {"place": "swamp", "clear_trees": GLADE}),
	"grouse": beasts(LAND, "grouse", [[0, 0, "stand"], [2, 1, "eat"], [-2, 2, "stand"]], {"place": "birch_grove", "clear_trees": GLADE, "season": 2,
		"hide": ["player", "chunks: grass"]}),
	"owl": beasts(LAND, "owl", [[0, 0, "stand"]], {"forest": true, "clear_trees": GLADE, "time": 0.82, "moon": 1.0,
		"hide": ["player", "chunks: grass"]}),
	"crow": beasts(LAWN, "crow", [[0, 0, "stand"], [2, 1, "eat"], [-2, 2, "eat"]], {"season": 2}),
	"sparrow": beasts(LAWN, "sparrow", [[0, 0, "stand"], [1, 1, "eat"], [-1, 1, "eat"], [0, 2, "stand"]]),
	"wolf": beasts(LAWN, "wolf", [[0, 0, "stand"], [3, 2, "stand"]], COLD.merged({"time": 0.36, "season": 3, "snow": 0.8, "coats": [0, 0]})),
	# Of the dry lands.
	"lion": beasts(LAND, "lion", [[-1, 0, "stand"], [2, 2, "rest"]], {"search_from": [-4464, -1776], "place": "savanna", "clear_trees": GLADE, "time": 0.7, "coats": [0, 1]}),
	"gazelle": beasts(LAND, "gazelle", [[0, 0, "stand"], [3, 2, "eat"], [-3, 2, "stand"]], {"search_from": [-4464, -1776], "place": "savanna", "clear_trees": GLADE, "time": 0.36}),
	"zebra": beasts(LAND, "zebra", [[-1, 0, "stand"], [2, 2, "eat"]], {"search_from": [-4464, -1776], "place": "savanna", "clear_trees": GLADE}),
	"ostrich": beasts(LAND, "ostrich", [[-1, 5, "stand"], [3, 6, "eat"]], {"search_from": [-4464, -1776], "place": "savanna", "clear_trees": GLADE, "coats": [0, 1], "put": [["animals:ostrich_nest", [0.0, 7.0]]]}),
	"fennec": beasts(LAND, "fennec", [[0, 0, "stand"], [2, 1, "stand"]], {"place": "desert", "grove_of": "plants:cactus", "time": 0.36, "put": [["animals:fennec_den", [-3.0, -1.0]]]}),
	"monitor": beasts(LAND, "monitor", [[0, 0, "stand"]], {"place": "red_rocks", "clear_trees": GLADE}),
	"scorpion": beasts(LAND, "scorpion", [[0, 0, "stand"], [2, 2, "stand"]], {"place": "red_rocks", "clear_trees": GLADE, "time": 0.72}),
	"camel": beasts(LAND, "camel", [[-1, 0, "stand"], [3, 2, "stand"]], {"at": [-3761, -1540], "clear_trees": GLADE, "time": 0.68}),
	# Of the swamps.
	"moose": beasts(LAND, "moose", [[-1, 0, "stand"], [3, 2, "eat"]], {"place": "swamp", "clear_trees": GLADE, "coats": [0, 1], "time": 0.34, "season": 2}),
	"beaver": beasts(LAND, "beaver", [[0, 1, "stand"], [2, 2, "eat"]], {"place": "river", "shore": true, "clear_trees": OPEN, "put": [["animals:beaver_lodge", [-2.0, -3.0]]]}),
	"heron": beasts(LAND, "heron", [[2, 1, "stand"]], {"place": "river", "shore": true, "time": 0.32, "clear_trees": OPEN, "beasts_held": true}),
	"crocodile": beasts(LAND, "crocodile", [[0, 0, "stand"]], {"place": "mangrove", "shore": true, "clear_trees": GLADE}),
	"viper": beasts(LAWN, "viper", [[0, 0, "stand"]], {"hide": ["player", "chunks: grass"]}),
	"grass_snake": beasts(LAND, "grass_snake", [[0, 0, "stand"]], {"place": "river", "shore": true, "clear_trees": GLADE, "hide": ["player", "chunks: grass"]}),
	"turtle": beasts(LAND, "turtle", [[0, 0, "stand"], [2, 1, "stand"]], {"place": "river", "shore": true, "clear_trees": OPEN, "hide": ["player", "chunks: grass"]}),
	# Of the mountains.
	"snow_leopard": beasts(LAND, "snow_leopard", [[0, 0, "stand"]], COLD.merged({"place": "rock", "season": 3, "snow": 0.9, "time": 0.68, "clear_trees": GLADE})),
	"ibex": beasts(LAND, "ibex", [[-1, 0, "stand"], [2, 2, "stand"]], {"place": "rock", "clear_trees": GLADE, "coats": [0, 1]}),
	"yak": beasts(LAND, "yak", [[-1, 0, "stand"], [3, 2, "eat"]], {"place": "plateau", "clear_trees": GLADE}),
	"marmot": beasts(LAND, "marmot", [[0, 0, "stand"], [3, 2, "stand"]], {"place": "plateau", "clear_trees": GLADE, "put": [["animals:marmot_burrow", [-2.0, 1.0]]]}),
	"pika": beasts(LAND, "pika", [[0, 0, "stand"], [1, 2, "stand"]], {"place": "alpine_meadow", "clear_trees": GLADE, "season": 2, "put": [["animals:pika_hay", [-2.0, 0.0]]]}),
	"eagle": beasts(LAND, "eagle", [[0, 0, "stand"]], {"place": "rock", "clear_trees": GLADE, "time": 0.34, "put": [["animals:eagle_nest", [2.0, 0.0]]]}),
	"ptarmigan": beasts(LAWN, "ptarmigan", [[0, 0, "stand"], [2, 1, "stand"], [-2, 2, "stand"]], COLD.merged({"season": 3, "snow": 0.9, "time": 0.36, "coats": [1, 1, 1]})),
	# Those that people keep, wild and tame.
	"horse": beasts(LAND, "horse", [[-1, 0, "stand"], [3, 2, "eat"]], {"place": "steppe", "clear_trees": GLADE, "time": 0.7, "coats": [1, 3]}),
	"cow": beasts(LAWN, "cow", [[-1, 0, "stand"], [3, 2, "eat"]], {"coats": [1, 3]}),
	"sheep": beasts(LAND, "sheep", [[0, 0, "stand"], [3, 1, "eat"], [-2, 2, "eat"]], {"place": "alpine_meadow", "clear_trees": GLADE, "coats": [1, 2, 4]}),
	"goat": beasts(LAND, "goat", [[0, 0, "stand"], [2, 2, "eat"]], {"place": "plateau", "clear_trees": GLADE, "coats": [2, 4]}),
	"pig": shot(LAWN, {"time": 0.33, "beasts": [["animals:sow", 0, 0, "stand"], ["animals:pigling", 2.4, 1.4, "stand"], ["animals:pigling", 0.6, 2.8, "stand"], ["animals:pigling", -1.8, 1.8, "stand"]],
		"coats": [1, 2, 1, 4], "hide": ["player"], "hero": ["animals"]}),
	"hen": shot(LAWN, {"time": 0.33, "beasts": [["animals:rooster", 0, 0, "stand"], ["animals:hen", 2, 1, "eat"], ["animals:hen", -2, 2, "eat"]], "coats": [1, 4, 2],
		"put": [["animals:coop_hut", [3.0, -2.0]]], "hide": ["player"], "hero": ["animals"]}),
	"donkey": beasts(LAWN, "donkey", [[-1, 0, "stand"], [3, 2, "eat"]], {"coats": [1, 2]}),
	"dog": beasts(LAWN, "dog", [[0, 0, "stand"], [2, 2, "stand"]], {"coats": [0, 6], "season": 2, "time": 0.7}),
	"raven": beasts(LAND, "raven", [[0, 0, "stand"], [2, 2, "eat"]], {"place": "pine_wood", "clear_trees": GLADE, "season": 2, "hide": ["player", "chunks: grass"]}),
	"goose": shot(LAND, {"place": "lake", "water": 2, "season": 2, "beasts": [["animals:goose", 0, 0, "stand"], ["animals:goose", 2, 1, "stand"], ["animals:goose", -2, 2, "stand"]], "hero": ["animals"]}),
	"swan": shot(LAND, {"place": "lake", "water": 2, "time": 0.3, "beasts": [["animals:swan", 0, 0, "stand"], ["animals:swan", 3, 2, "stand"]], "hero": ["animals"]}),
	"crane": beasts(LAND, "crane", [[0, 0, "stand"], [2, 2, "eat"]], {"find": "meadow", "clear_trees": GLADE, "time": 0.45, "season": 0}),
	"duck": shot(LAND, {"place": "lake", "water": 2, "beasts": [["animals:duck", 0, 0, "stand"], ["animals:duck", 2, 1, "stand"], ["animals:duck", -2, 2, "stand"]], "hero": ["animals"]}),
	"lake_water": shot(LAND, {"place": "lake", "water": 5, "time": 0.45}),
	# Crafts.
	"smith": trade("materials:paving", [["tools:anvil", [1.0, 0.0]], ["tools:forge", [2.0, -3.0], {"fuel": 2000.0}], ["tools:bellows", [4.0, -3.0]], ["tools:chest", [-3.0, -2.0]]],
		{"time": 0.735, "hands": {"tool": "tools:stone_axe", "facing": "e", "stay": true}}),
	"smelter": trade("materials:cut_stone", [["tools:bloomery", [0.0, -3.0], {"fuel": 2000.0}], ["tools:bellows", [2.0, -3.0]], ["tools:barrel", [-3.0, -2.0]]], {"time": 0.735}),
	"potter": trade("resources:path", [["tools:kiln", [-2.0, -4.0], {"fuel": 3000.0}], ["tools:potters_wheel", [1.0, 0.0]], ["tools:table", [3.0, -3.0]]], {"looks": WOMAN}),
	"weaver": trade("materials:boardwalk", [["tools:loom", [0.0, -2.0]], ["tools:rug", [3.0, 0.0]], ["tools:rug_mat", [-3.0, 1.0]], ["tools:chest", [-3.0, -2.0]]], {"looks": WOMAN}),
	"joiner": trade("materials:boardwalk", [["tools:workbench", [1.0, -2.0]], ["tools:wooden_chair", [-2.0, -2.0]], ["tools:table", [-3.0, 1.0]], ["tools:barrel", [4.0, 0.0]], ["tools:chest", [4.0, -2.0]]]),
	"tanner": trade("core:dirt", [["tools:drying_rack", [-1.0, -2.0]], ["tools:drying_rack", [2.0, -2.0]], ["tools:hide_rug", [3.0, 1.0]], ["tools:brine_tub", [-4.0, 0.0]]]),
	"dyer": trade("materials:paving", [["plants:dye_vat", [-2.0, -2.0]], ["plants:dye_vat", [1.0, -2.0]], ["plants:dye_vat", [4.0, -1.0]], ["tools:rug_wide", [2.0, 1.0]]], {"looks": WOMAN}),
	"miller": trade("materials:boardwalk", [["plants:quern", [1.0, -1.0]], ["tools:barrel", [-2.0, -2.0]], ["tools:barrel", [-3.0, -1.0]], ["tools:chest", [3.0, -2.0]]]),
	"carver": trade("resources:path", [["tools:figurine_shelf", [0.0, -2.0]], ["tools:workbench", [3.0, -1.0]], ["tools:stool", [-2.0, 0.0]]]),
	"glass": trade("materials:cut_stone", [["tools:forge", [0.0, -3.0], {"fuel": 2000.0}], ["tools:mirror_glass", [3.0, -2.0]], ["tools:table", [-3.0, -1.0]]], {"time": 0.735, "looks": WOMAN}),
	"boatwright": shot(LAND, {"place": "river", "season": 0, "shore": true, "clear_trees": OPEN, "hide": [], "looks": MAN, "wear": WORK,
		"hands": {"tool": "tools:stone_axe", "facing": "n"}, "moor": ["tools:boat", 1.0, -3.0, 1.3], "hero": ["player", "boats"]}),
	# Fights.
	"against_bear": shot(LAWN, {"beasts": [["animals:bear", 4, 0, "attack"]], "beasts_held": true, "hands": {"tool": "tools:flint_spear", "facing": "e", "work": "", "strike": true}, "looks": MAN, "wear": MILD, "hero": ["animals", "player"]}),
	"against_wolf": shot(LAWN, COLD.merged({"time": 0.36, "season": 3, "snow": 0.8, "beasts": [["animals:wolf", 3, -1, "attack"], ["animals:wolf", 4, 2, "stand"]], "coats": [0, 0], "beasts_held": true,
		"hands": {"tool": "tools:torch", "facing": "e", "in_right": true}, "looks": MAN, "wear": FUR, "hero": ["animals", "player"]})),
	"against_boar": shot(LAWN, {"season": 2, "beasts": [["animals:boar", 3, 0, "attack"]], "beasts_held": true, "hands": {"tool": "tools:stone_axe", "facing": "e", "work": "", "strike": true}, "looks": WOMAN, "wear": MILD, "hero": ["animals", "player"]}),
	"against_lion": shot(LAND, {"search_from": [-4464, -1776], "place": "savanna", "clear_trees": OPEN, "time": 0.7, "beasts": [["animals:lion", 4, 0, "attack"]], "coats": [0], "beasts_held": true, "hands": {"tool": "tools:iron_spear", "facing": "e", "work": "", "strike": true}, "looks": WOMAN, "wear": MILD, "hide": [], "hero": ["animals", "player"]}),
	"against_crocodile": shot(LAND, {"place": "beach", "clear_trees": OPEN, "beasts": [["animals:crocodile", 4, 0, "attack"]], "beasts_held": true, "hands": {"tool": "tools:flint_spear", "facing": "e", "work": "", "strike": true}, "looks": MAN, "wear": MILD, "hide": [], "hero": ["animals", "player"]}),
	"archer": shot(LAWN, {"season": 2, "hands": {"tool": "tools:wooden_bow", "facing": "e"}, "put": [["tools:straw_target", [5.0, 0.0]]], "looks": WOMAN, "wear": MILD, "hero": ["player"]}),
	"swordsman": shot(LAWN, {"hands": {"tool": "tools:wooden_sword", "facing": "e", "work": "slash", "strike": true}, "put": [["tools:straw_dummy", [2.0, 0.0]]], "looks": MAN, "wear": WORK, "hero": ["player"]}),
	"spearman": shot(LAWN, {"season": 2, "beasts": [["animals:wolf", 3, 0, "attack"]], "coats": [0], "beasts_held": true, "hands": {"tool": "tools:iron_spear", "facing": "e", "work": "", "strike": true}, "looks": MAN, "wear": MILD, "hero": ["animals", "player"]}),
	"duel": shot(LAWN, {"time": 0.7, "team": "away", "away": [["", 0.0, [2.3, 0.0], GEAR, WOMAN, "", "", [-1, 0], ["tools:bronze_sword", ""]]],
		"hands": {"tool": "tools:iron_sword", "facing": "e"}, "looks": MAN, "wear": WORK, "hero": ["player", "others"]}),
	# Ways.
	"walk": shot(LAND, {"place": "meadow", "find": "meadow", "clear_trees": OPEN, "trodden": [26, 5, 0], "warm": true, "strides": [1, 0.8], "hide": [], "looks": MAN, "wear": MILD, "hero": ["player"]}),
	"night_way": shot(LAND, {"time": 0.95, "moon": 0.7, "forest": true, "clear_trees": GLADE, "trodden": [26, 5, 0], "strides": [1, 0.8], "hide": [], "looks": MAN, "wear": MILD, "hands": {"tool": "tools:lantern", "facing": "s", "stay": true}, "hero": ["player"]}),
	"snow_way": shot(LAND, COLD.merged({"time": 0.36, "season": 3, "snow": 1.0, "place": "meadow", "hide": [], "looks": WOMAN, "wear": FUR, "drift_walk": 72, "drift_from": 9.0, "hero": ["player"]})),
	"swim": shot(LAND, {"place": "lake", "water": 3, "hide": [], "looks": MAN, "hero": ["player"]}),
	"boat": shot(LAND, {"place": "lake", "water": 2, "ride": "tools:boat", "time": 0.7, "hide": [], "looks": MAN, "wear": MILD, "hero": ["boats", "player"]}),
	"whale": shot(LAND, {"at": [1462, -32], "ride": "tools:boat", "time": 0.45, "hide": ["player"],
		"whale": ["humpback", 3.4, "leap", 2.4, 0.0, -0.6, 1.5]}),
	"raft": shot(LAND, {"place": "river", "water": 2, "ride": "tools:raft", "hide": [], "looks": WOMAN, "wear": MILD, "hero": ["boats", "player"]}),
	"rope": shot(LAND, {"rope_cliff": "climb", "hide": ["chunks: grass"], "looks": MAN, "wear": MILD, "hero": ["player"]}),
	"underground": shot(LAND, {"cave_kind": "deep_cave", "cave_mark": "deepstone", "hide": [], "looks": MAN, "wear": MILD, "hands": {"tool": "tools:torch", "facing": "s", "stay": true}}),
	"rider": shot(LAND, {"place": "steppe", "clear_trees": OPEN, "time": 0.7, "steed": ["animals:horse", 2, "animals:saddle"], "strides": [1, 0], "hide": [], "looks": WOMAN, "wear": MILD, "hero": ["player", "animals"]}),
	"heights": shot(LAND, {"place": "peak", "hide": ["chunks: grass"], "looks": MAN, "wear": MILD, "hero": ["player"]}),
	"rain_way": shot(LAND, {"weather": "rain", "find": "meadow", "clear_trees": OPEN, "trodden": [26, 5, 0], "puddles": 0.8, "strides": [1, 0.8], "hide": [], "looks": WOMAN, "wear": ["tools:hood", "tools:tarred_cloak", "tools:high_boots"], "hero": ["player"]}),
	# Buildings.
	"hut": house("hut", 3),
	"cabin": house("cabin", 3, {"season": 2}),
	"terem": house("terem", 3, COLD.merged({"season": 3, "snow": 0.9, "time": 0.77})),
	"watchtower": house("watchtower", 3),
	"glasshouse": house("glasshouse", 3, {"time": 0.45}),
	"gazebo": house("gazebo", 3, {"season": 0, "time": 0.42}),
	"bell_tower": house("bell_tower", 3),
	"round_tower": house("round_tower", 3, {"time": 0.45}),
	"bakery": house("bakery", 3, {"time": 0.32}),
	"well_roof": house("well_roof", 3, {"time": 0.42}),
	"mud_hut": house("mud_hut", 3, {"time": 0.45}),
	"stall": house("stall", 3, {"time": 0.42}),
	"lighthouse": shot(HOUSE, {"find": "", "clear_trees": [], "at": [-3077, -2978], "blueprint": "core:lighthouse", "blueprint_opts": {"front": 2}, "time": 0.76}),
	"stone_bridge": shot(HOUSE, {"blueprint": "core:stone_bridge", "blueprint_opts": {"water": [4, -18, 14, 20, 3]}, "time": 0.45}),
	"covered_bridge": shot(HOUSE, {"blueprint": "core:covered_bridge", "blueprint_opts": {"water": [-14, 3, 20, 9, 3]}, "hide": ["player", "effects: things before the lens"], "season": 2, "time": 0.45}),
	"fisher_hut": shot(HOUSE, {"find": "", "clear_trees": [], "place": "lake", "blueprint": "core:fisher_hut", "time": 0.32}),
	# The garden and the table.
	"giants": shot(LAND, {"season": 2, "giant_beds": ["plants:turnip", "plants:carrot", "plants:pumpkin", "plants:peas", "plants:sunflower"], "clear_trees": [-26, -20, 26, 26], "clear_leaves": true, "looks": MAN, "wear": MILD, "hide": ["effects: things before the lens"]}),
	"vegetables": shot(LAWN, {"warm": true, "hide": ["player"], "ripe_beds": [[-3, -4, 3, 3, "plants:carrot_seeds"], [1, -4, 3, 3, "plants:cabbage_seeds"],
		[-3, 0, 3, 3, "plants:pumpkin_seeds"], [1, 0, 3, 3, "plants:beet_seeds"]]}),
	"flowers": shot(LAWN, {"warm": true, "hide": ["player"], "ripe_beds": [[-5, -5, 3, 4, "biomes:tulip_bulb_red"], [-1, -5, 3, 4, "biomes:tulip_bulb_white"],
		[3, -5, 3, 4, "biomes:tulip_bulb_yellow"], [-5, 1, 3, 4, "plants:flowers_seeds_blue"], [-1, 1, 3, 4, "plants:flowers_seeds_pink"], [3, 1, 3, 4, "plants:flowers_seeds_violet"]]}),
	"orchard": shot(LAWN, {"season": 2, "clear_trees": [-20, -18, 20, 18], "plant": [["plants:apple", -4, -6], ["plants:apple", 4, -6], ["plants:apple", -4, 4], ["plants:apple", 4, 4]],
		"whole_crowns": true, "hide": ["player"]}),
	"bread": trade("materials:boardwalk", [["tools:brick_stove", [0.0, -3.0], {"fuel": 2000.0}], ["tools:table", [2.0, -1.0]], ["plants:quern", [-3.0, -2.0]]], {"looks": WOMAN}),
	"honey": trade("", [["plants:frame_hive", [-2.0, -2.0]], ["plants:frame_hive", [1.0, -2.0]], ["plants:log_hive", [4.0, -1.0]]], {"season": 0, "find": "meadow", "hide": [], "looks": WOMAN}),
	"barrel": trade("materials:boardwalk", [["plants:fermenting_barrel", [-1.0, -2.0]], ["plants:fermenting_barrel", [1.0, -2.0]], ["tools:barrel", [3.0, -2.0]], ["tools:stool", [-3.0, 0.0]]], {"season": 2}),
	"stew": trade("resources:path", [["core:campfire", [1.0, -1.0], {"fuel": 2000.0}], ["tools:stool", [3.0, 0.0]], ["tools:table", [-3.0, -2.0]]], {"time": 0.78}),
	"cheese": trade("materials:boardwalk", [["animals:cheese_press", [1.0, -2.0]], ["animals:churn", [-2.0, -2.0]], ["tools:barrel", [3.0, -2.0]], ["tools:table", [-3.0, 0.0]]], {"looks": WOMAN}),
	"trapper": trade("", [["tools:big_snare", [2.0, 0.0]], ["tools:pit_cover", [-3.0, 1.0]]], {"season": 2, "place": "maple_wood", "find": "", "clear_trees": GLADE}),
	"smoked": trade("resources:path", [["animals:smokehouse", [0.0, -3.0], {"fuel": 2000.0}], ["tools:drying_rack", [3.0, -2.0]], ["tools:barrel", [-3.0, -2.0]]]),
	"scarecrow": shot(LAWN, {"warm": true, "hide": ["player"], "ripe_beds": [[-6, -5, 5, 10, "plants:grain"], [2, -5, 5, 10, "plants:carrot_seeds"]],
		"put": [["tools:scarecrow", [0.0, 0.0]]]}),
	# Finds.
	"fossils": trade("", [["materials:ammonite", [0.0, 0.0]], ["materials:fossil_bone", [2.0, 0.0]], ["materials:leaf_fossil", [-2.0, 1.0]]], {"at": [-2506, -1094], "find": "", "clear_trees": [], "hide": ["player", "chunks: grass"], "hero": []}),
	"amber": trade("", [["materials:amber", [0.0, 0.0]], ["materials:amber", [1.0, 1.0]]], {"place": "beach", "find": "", "clear_trees": [], "hide": ["player"], "hero": []}),
	"geode": trade("", [["materials:geode", [0.0, 0.0]], ["materials:geode", [2.0, 1.0]]], {"place": "plateau", "find": "", "clear_trees": [], "hide": ["player"], "hero": []}),
	"treasure": trade("", [["resources:treasure_box", [0.0, -1.0]]], {"place": "sea_palms", "find": "", "clear_trees": OPEN, "hide": [], "hands": {"tool": "tools:wooden_shovel", "facing": "se"}}),
	"sea_gifts": shot(LAND, {"place": "beach", "wash_up": 1.0}),
	"bottle": shot(LAND, {"place": "beach", "wash_up": 1.0, "hide": ["player", "chunks: grass"], "time": 0.7}),
	"panning": shot(LAND, {"place": "river", "season": 2, "shore": true, "step": Vector3(0.0, 0.0, 1.5), "clear_trees": OPEN, "hide": [], "looks": MAN, "wear": WORK, "hands": {"tool": "tools:gold_pan", "facing": "s", "stay": true}, "hero": ["player"]}),
	"angler": shot(LAND, {"place": "river", "time": 0.32, "shore": true, "step": Vector3(0.0, 0.0, 1.5), "clear_trees": OPEN, "hide": [], "looks": MAN, "wear": MILD, "hands": {"tool": "tools:fishing_rod", "facing": "s", "stay": true}, "hero": ["player"]}),
	# Together.
	"barter": shot(LAWN, {"team": "away", "away": [["", 0.0, [3.0, 0.4], GEAR, WOMAN, "", "", [-1, 0]]],
		"hands": {"tool": "tools:pot", "facing": "e", "stay": true}, "looks": MAN, "wear": WORK,
		"put": [["tools:table", [1.0, 1.0]], ["tools:chest", [-2.0, 0.0]], ["tools:barrel", [5.0, 0.0]], ["tools:barrel", [5.0, -1.0]]], "hero": ["player", "others"]}),
	"helpers": shot(LAND, {"clearing": true, "whole_crowns": true, "warm": true, "hands": {"tool": "tools:stone_axe", "facing": "w", "stay": true}, "crew": {"helping": true},
		"looks": MAN, "wear": WORK, "hide": ["chunks: grass"], "hero": ["player", "others"]}),
	"skater": shot(LAND, COLD.merged({"season": 3, "snow": 0.7, "at": [992, -895], "y": 21, "hide": ["chunks: grass"], "looks": WOMAN,
		"wear": ["tools:fur_hat", "tools:fur_coat", "tools:leather_trousers", "tools:skates"], "walk": 1.0, "walk_way": [0, 1], "walk_stop": 40, "hero": ["player"]})),
	"campfire": shot(LAND, {"time": 0.82, "moon": 0.6, "by_fire": Vector3(0.6, 0.0, -1.4), "team": "band", "melody": "tools:pipe", "looks": MAN, "wear": MILD, "hide": [], "clear_trees": [-8, -4, 12, 16], "hero": ["player", "others"]}),
	"concert": shot(LAWN, {"time": 0.45, "team": "away", "away": [["", 0.0, [1.7, 0.9], GEAR, MAN, "", "play_drum", [0, 1]], ["", 0.0, [-1.7, 0.9], GEAR, WOMAN, "", "play_pipe", [0, 1]]],
		"melody": "tools:gusli", "looks": WOMAN, "wear": MILD, "hero": ["player", "others"]}),
	# The collections (looks.py `THINGS`): what lies far behind an insect, a fish, a find.
	"wood": shot(LAND, {"forest": true}),
	"wood_floor": shot(LAND, {"forest": true, "clear_trees": GLADE, "hide": ["player", "chunks: grass"]}),
	"lawn": shot(LAWN, {"hide": ["player"]}),
	"river": shot(LAND, {"place": "river", "water": 2}),
	"rapids": shot(LAND, {"place": "rapids"}),
	"waterfall": shot(LAND, {"place": "waterfall", "season": 2}),
	"lake_dusk": shot(LAND, {"place": "lake", "water": 5, "time": 0.77}),
	"lake_night": shot(LAND, {"place": "lake", "water": 5, "time": 0.93, "moon": 0.7}),
	"lake_dawn": shot(LAND, {"place": "lake", "water": 5, "time": 0.28}),
	"winter_river": shot(LAND, COLD.merged({"place": "river", "water": 2, "season": 3, "snow": 0.8, "time": 0.36})),
	"winter_sea": shot(LAND, COLD.merged({"place": "beach", "season": 3, "snow": 0.8, "time": 0.36})),
	"mountain": shot(LAND, {"place": "mountain"}),
	"cliffs": shot(LAND, {"place": "cliffs"}),
	"snow_field": shot(LAND, COLD.merged({"place": "tundra", "season": 3, "snow": 1.0, "time": 0.36})),
	"turquoise_cave": shot(GEMS, {"cave_kind": "turquoise_cave", "cave_mark": "turquoise"}),
	"emerald_cave": shot(GEMS, {"cave_kind": "emerald_cave", "cave_mark": "emerald"}),
	"amethyst_cave": shot(GEMS, {"cave_kind": "amethyst_cave", "cave_mark": "amethyst"}),
	"topaz_cave": shot(GEMS, {"cave_kind": "topaz_cave", "cave_mark": "topaz"}),
	"ruby_cave": shot(GEMS, {"cave_kind": "ruby_cave", "cave_mark": "ruby"}),
}
