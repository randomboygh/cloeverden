extends RefCounted
## The rare phenomena (Phenomena, decision 239): what comes to the whole world once a year or more rarely, for some
## days, so that a player has the time to come upon it. In its `season` it begins at a share `from`..`to` of the
## season, another one each year (by the world's seed and the year: nothing is saved), and lasts `days`: over the first
## `rise` of them it comes, over the last `fall` it goes (all three counted in days of a season of 14, with which they
## stretch and shrink). It comes once in `every` years, and then at the `chance`; those of one `group` take turns in
## place of that, one of them a year (once in the `every` of the first) in their `order`. It comes to its `biomes`: a
## character who has been in one is told on the first day (`news`, a key) and sees the picture `mark`
## (PlaceMarks.PICTURES) on the lands of it they know, on the maps, while it lasts; an article of the knowledge book
## may open on meeting it (`guide`, `phenomena`). While it lasts, the custom plants marked `phenomenon` that its
## `drifts` name grow on the open grass of its biomes (Grass._bloom): on a share of the cells between `cover`[0] in
## the gaps and `cover`[1] in the thick of it, on `twos` of those in the thick a second one; `tall`: in the tall
## grass of the meadows too. Which plant grows on a spot the first of the drifts that takes it says: the ground is
## waved by the noise of its `size` (wide, middle or small drifts), about -0.7..0.7, and the drift takes the spots
## where that is `over`..`under`; `pure` of them get its `plant`, the rest its `mixed` one.
## It may bring a run (WildlifeRun): the swimmers `runs` come up the rivers of its biomes, each kind up those of its own
## (a creature's `biomes`), from where no one looks, in shoals of `shoal`[0]..[1], `run_most` of them by a player at its
## height, over and above the numbers of the land (a kind that is about only so has `count` 0).
## Or a flight (WildlifeFlight): `flocks_a_day`[0]..[1] times a day a flock of one of `flocks`, a kind whose land it is
## (a creature's `biomes`), goes over the people, `flies` north or south; this share of them (`flock_lands`) comes down.
## Or a stone falls from the sky (Meteorites): one that `waits` days, from the share of its season it begins at, for a
## clear night and somebody awake under the open sky, and flies over them then. It comes down in its biomes, in one place
## for everyone, `falls`[0]..[1] cells from them; in this share of its years (`before_eyes`), if they stand in such a land
## themselves, right before them. Its `days` begin as it is down: for so long its news are told and both maps show, in
## place of a mark on each land of it, a circle of `circle` cells round, the place somewhere in it.
## Or the moon goes over the sun (Eclipses): one that `darkens` [the hours of the game in all, those of them the sun is
## covered whole]. It `waits` so for a clear day and somebody awake; its news are told a little before. Fields of days
## (`days`, `rise`, `fall`) say nothing of it.
const FIELDS := {
	"order": {"type": "int", "min": 0, "default": 0},
	# `any`: another season each year, the one before the last year's, so that it is never twice in one.
	"season": {"type": "enum", "values": ["spring", "summer", "autumn", "winter", "any"]},
	"from": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.2},
	"to": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
	"days": {"type": "float", "min": 0.1, "max": 14.0, "default": 5.0},
	"rise": {"type": "float", "min": 0.0, "max": 7.0, "default": 1.0},
	"fall": {"type": "float", "min": 0.0, "max": 7.0, "default": 1.0},
	"every": {"type": "int", "min": 1, "max": 20, "default": 1},
	"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	"group": {"type": "string", "default": ""},
	"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
	"news": {"type": "string", "default": ""},
	"mark": {"type": "string", "default": ""},
	"runs": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "brings"},
	"run_most": {"type": "int", "min": 0, "max": 64, "default": 24},
	"shoal": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [5, 8]},
	"flocks": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "brings"},
	"flies": {"type": "enum", "values": ["north", "south"], "default": "south"},
	"flocks_a_day": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 24, "default": [0, 2]},
	"flock_lands": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.4},
	"waits": {"type": "float", "min": 0.0, "max": 14.0, "default": 0.0},
	"darkens": {"type": "list", "of": "float", "max": 12.0, "min": 0.0, "default": []},
	"falls": {"type": "list", "of": "int", "len": 2, "min": 100, "max": 4000, "default": [500, 1200]},
	"before_eyes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"circle": {"type": "int", "min": 40, "max": 400, "default": 110},
	"cover": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.1, 0.97]},
	"twos": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
	"tall": {"type": "bool", "default": false},
	"drifts": {"type": "entries", "default": [], "fields": {
		"plant": {"type": "ref:plants", "soft": true, "rel": "spawns"},
		"size": {"type": "enum", "values": ["wide", "middle", "small"], "default": "wide"},
		"over": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		"under": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
		"pure": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"mixed": {"type": "ref:plants", "soft": true, "default": "", "rel": "spawns"},
	}},
}
