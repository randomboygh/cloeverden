extends RefCounted
## A world's settings, asked on «Новый мир» and kept in its save: what each does and the values a world without it has
## are told at LandBase.DEFAULT_SETTINGS. Apart from the generator, so that the main menu, which names the world played
## last, does not load it (src/client/start.gd).

const DEFAULT_SETTINGS := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 1, "relief": 0,
	"climate": 0, "cave_shape": 0, "landscape": 0, "slopes": 0, "shores": 0,
	"hillsides": 0, "edges": 0, "grounds": 0, "islands": 0, "banks": 0, "swamps": 0, "drylands": 0, "springs": 0, "smooth": 0, "pools": 0, "nets": 0, "start": 0}
## What a new world is made with: as «New world» gives it (the client's `Settings.DEFAULTS`, `world_*`: server_config_test
## compares), and what a server takes for the settings nobody named (Config.world_of).
const NEW_SETTINGS := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1,
	"climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
	"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "smooth": 1, "pools": 1, "nets": 1, "start": 0}
## Every world setting, in the order the saves and the menus list them: a new one goes after those before it, but for
## `start` (Config.world_of finds a server's worlds by it).
const SETTING_KEYS := ["size", "water", "mountains", "rivers", "biomes", "caves", "relief", "climate", "cave_shape",
	"landscape", "slopes", "shores", "hillsides", "edges", "grounds", "islands", "banks", "swamps", "drylands", "springs", "smooth", "pools", "nets", "start"]
