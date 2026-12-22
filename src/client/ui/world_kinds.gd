extends RefCounted
## The kinds of world «Новая игра» offers (WorldSetup), and which of them a world is, for the rows of saved worlds and
## the main menu's «Продолжить».

const Lang := preload("res://src/shared/content/lang.gd")
## Kinds of world and the settings each picks: size, water, mountains, rivers, biomes
## (caves are set apart from the kind).
const KINDS := [
	["[standard]", [1, 1, 1, 1, 1]],
	["[continent]", [2, 1, 1, 1, 1]],
	["[islands]", [0, 2, 1, 0, 1]],
	["[mountains]", [1, 1, 2, 1, 1]],
	["[plains]", [2, 0, 0, 2, 2]],
]
const OPTIONS := ["size", "water", "mountains", "rivers", "biomes"]


## The name of the kind of world the settings match (KINDS), in the
## language in use, small.
static func name_of(settings: Dictionary) -> String:
	var now: Array = OPTIONS.map(func(o: String) -> int: return settings.get(o, 1))
	for k: Array in KINDS:
		if k[1] == now:
			return Lang.t(k[0]).to_lower()
	return Lang.t("[custom_world]")
