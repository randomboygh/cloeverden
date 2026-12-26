extends RefCounted
## The rare phenomena (decision 239), read from `content/*/data/phenomena.yaml` (see Content): what comes to the world
## once a year or more rarely and lasts some days, the same for every player (the steppe in bloom). When each comes is
## worked out from the world's seed and the year alone (`plan`), so nothing of it is saved; which run now the server's
## Calendar holds, and what each brings is asked by its rules: the plants by Grass, the place on the map by PlaceMarks. For
## one that `waits` (a meteorite, an eclipse) this is only when its time begins: the hour and the place are Meteorites' and
## Eclipses', saved with the world.

const Content := preload("res://src/shared/content/content.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Plants := preload("res://src/shared/content/plants.gd")

## The seasons a record names, in the clock's order (Clock.season).
const SEASONS := ["spring", "summer", "autumn", "winter"]
## The days a record's `days`, `rise` and `fall` are counted in: of a season this long (Clock.DAYS_PER_SEASON); in a
## world with longer or shorter seasons a phenomenon stretches or shrinks with them.
const SEASON_DAYS := 14.0
## The roles of the materials of what one that `waits` brings down, hot and cold (Meteorites, Meteor).
const FALLEN := ["meteorite_hot", "meteorite"]

## The phenomena loaded, by `order` (then id); a place in it is what a world's copy names one by (WorldData.phenomena).
static var ALL: Array = []
static var BY_ID := {}
## Those that take turns (their `group`), a phenomenon with no group alone: lists of records in the order of ALL.
static var GROUPS: Array = []
## The biomes some phenomenon comes to, but one that falls from the sky (waits): index -> true (Places: the lands a character
## remembers having been in).
static var LANDS := {}
## The creatures some phenomena bring (kinds_of): kind -> the ids of the phenomena, in the order of ALL.
static var BROUGHT := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	ALL = Content.records("phenomena").duplicate()
	ALL.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order or (a.order == b.order and a.id < b.id))
	BY_ID = {}
	GROUPS = []
	LANDS = {}
	BROUGHT = {}
	var groups := {}
	for r: Dictionary in ALL:
		BY_ID[r.id] = r
		if not falls(r):
			LANDS.merge(lands_of(r))
		for kind: String in kinds_of(r):
			BROUGHT[kind] = BROUGHT.get(kind, []) + [r.id]
		var name: String = r.get("group", "")
		if name == "":
			GROUPS.append([r])
		elif groups.has(name):
			groups[name].append(r)
		else:
			groups[name] = [r]
			GROUPS.append(groups[name])


## The record of phenomenon `id`, {} for none.
static func get_record(id: String) -> Dictionary:
	return BY_ID.get(id, {})


## The place of phenomenon `id` in ALL, -1 for none.
static func index(id: String) -> int:
	return ALL.find(BY_ID.get(id))


## The share of a season phenomenon `r` lasts.
static func length(r: Dictionary) -> float:
	return clampf(float(r.get("days", 5.0)) / SEASON_DAYS, 0.0, 1.0)


## The share of its season phenomenon `r` waits for its hour (its `waits`), 0 for one that comes at its time.
static func waits(r: Dictionary) -> float:
	return clampf(float(r.get("waits", 0.0)) / SEASON_DAYS, 0.0, 1.0)


## Whether phenomenon `r` is an eclipse (its `darkens`, Eclipses).
static func darkens(r: Dictionary) -> bool:
	return not r.get("darkens", []).is_empty()


## Whether phenomenon `r` falls from the sky (Meteorites): it `waits` for its hour and is no eclipse.
static func falls(r: Dictionary) -> bool:
	return waits(r) > 0.0 and not darkens(r)


## The place in SEASONS of the season phenomenon `r` comes in, in year `year` of the world of `seed_value`: its own, or for
## one of `any` the one before the last year's (from another one in each world). So it is three quarters of a year or a year
## and three quarters between two of them, a year on the whole.
static func season_of(r: Dictionary, seed_value: int, year: int) -> int:
	if r.season != "any":
		return SEASONS.find(r.season)
	return posmod(hash([seed_value, r.id, "season"]) - year, SEASONS.size())


## What comes in season `season` (Clock.season) of year `year` (Clock.springs) of the world of `seed_value`: each
## [id, the share of the season it begins at, the share it ends at]; for one that `waits`, when it may come.
static func plan(seed_value: int, year: int, season: int) -> Array:
	var out := []
	for g: Array in GROUPS:
		var r := turn_of(g, seed_value, year)
		if r.is_empty() or season_of(r, seed_value, year) != season:
			continue
		if _roll(seed_value, year, r.id, "chance") >= float(r.get("chance", 1.0)):
			continue
		var start := lerpf(float(r.get("from", 0.0)), float(r.get("to", 0.0)), _roll(seed_value, year, r.id, "start"))
		var lasts := waits(r) if waits(r) > 0.0 else length(r)
		start = clampf(start, 0.0, 1.0 - lasts)
		out.append([r.id, start, start + lasts])
	return out


## Which of group `g` (a list of GROUPS) has year `year` of the world of `seed_value`, {} for none: they come in turn
## in their order, from another one in each world, one in the `every` years of the first.
static func turn_of(g: Array, seed_value: int, year: int) -> Dictionary:
	var every := maxi(1, int(g[0].get("every", 1)))
	var name: String = g[0].get("group", "")
	var at := year + posmod(hash([seed_value, name if name != "" else String(g[0].id), "turn"]), every * g.size())
	return g[posmod(at / every, g.size())] if posmod(at, every) == 0 else {}


## A number 0..1 of its own for phenomenon `id` in year `year` of a world.
static func _roll(seed_value: int, year: int, id: String, what: String) -> float:
	return float(posmod(hash([seed_value, year, id, what]), 10007)) / 10007.0


## How far phenomenon `r` that began at the share `start` of its season has come when `part` of the season has gone,
## 0..1: it comes over its first `rise` days and goes over its last `fall`.
static func wave(r: Dictionary, start: float, part: float) -> float:
	var gone := (part - start) * SEASON_DAYS
	var days := length(r) * SEASON_DAYS
	if gone < 0.0 or gone >= days:
		return 0.0
	var rise := float(r.get("rise", 1.0))
	var fall := float(r.get("fall", 1.0))
	return minf(1.0 if rise <= 0.0 else clampf(gone / rise, 0.0, 1.0), 1.0 if fall <= 0.0 else clampf((days - gone) / fall, 0.0, 1.0))


## The biomes phenomenon `r` comes to: index -> true.
static func lands_of(r: Dictionary) -> Dictionary:
	var out := {}
	for id: String in r.get("biomes", []):
		var b := Biomes.index(id)
		if b >= 0:
			out[b] = true
	return out


## The creatures phenomenon `r` brings: up the rivers (its `runs`) or overhead (its `flocks`). Such a one is met by seeing
## one of them, not by being in its lands.
static func kinds_of(r: Dictionary) -> Array:
	return r.get("runs", []) + r.get("flocks", [])


## The phenomena that brought creature `kind` here now: the ids of those of BROUGHT that run by `clock`'s calendar.
static func bringing(kind: String, clock) -> Array:
	if not BROUGHT.has(kind) or clock == null or not "calendar" in clock or clock.calendar == null:
		return []
	return BROUGHT[kind].filter(func(id: String) -> bool: return clock.calendar.runs(id))


## Whether creature `kind` is about now with a phenomenon that brings it (up the rivers on a run).
static func on_run(kind: String, clock) -> bool:
	return not bringing(kind, clock).is_empty()


## What is wrong with the loaded phenomena for the engine: a time that does not fit its season, a plant that is not one
## of a phenomenon's (it would grow all year too), a run of what does not swim or that brings nothing to one of its lands,
## a flock of what has no picture in the air.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for r: Dictionary in ALL:
		if float(r.get("from", 0.0)) > float(r.get("to", 0.0)):
			out.append("phenomena: `%s` begins from %s to %s of its season" % [r.id, r.get("from"), r.get("to")])
		if float(r.get("to", 0.0)) + (waits(r) if waits(r) > 0.0 else length(r)) > 1.0001:
			out.append("phenomena: `%s` begun at `to` %s would last past the end of its season" % [r.id, r.get("to")])
		var away: Array = r.get("falls", [500, 1200])
		if away[0] > away[1]:
			out.append("phenomena: `%s` falls from %d to %d cells away" % [r.id, away[0], away[1]])
		if darkens(r) and (r.darkens.size() != 2 or r.darkens[1] >= r.darkens[0] or waits(r) <= 0.0):
			out.append("phenomena: `%s` darkens for %s: the hours in all, then the fewer dark ones, with `waits`" % [r.id, r.darkens])
		if falls(r) and r.get("biomes", []).is_empty():
			out.append("phenomena: `%s` falls from the sky (`waits`) but names no biomes to come down in" % r.id)
		if float(r.get("rise", 1.0)) + float(r.get("fall", 1.0)) > float(r.get("days", 5.0)):
			out.append("phenomena: `%s` takes longer to come and go (`rise`, `fall`) than its `days`" % r.id)
		for d: Dictionary in r.get("drifts", []):
			for id: String in [d.get("plant", ""), d.get("mixed", "")]:
				var p: Dictionary = Plants.BY_ID.get(id, {})
				if not p.is_empty() and not (p.kind == Plants.KINDS.CUSTOM and p.get("phenomenon", false)):
					out.append("phenomena: `%s` brings plant `%s`, which is not a custom one with `phenomenon`" % [r.id, id])
		for kind: String in r.get("runs", []):
			var spec: Dictionary = Content.find("creatures", kind)
			if not spec.is_empty() and not spec.get("swims", false):
				out.append("phenomena: `%s` brings `%s` up the rivers, which does not swim" % [r.id, kind])
		for land: String in r.get("biomes", []) if not r.get("runs", []).is_empty() else []:
			if not r.runs.any(func(kind: String) -> bool:
					var own: Array = Content.find("creatures", kind).get("biomes", [])
					return own.is_empty() or land in own):
				out.append("phenomena: `%s` brings no kind of its `runs` up the rivers of `%s`" % [r.id, land])
		var shoal: Array = r.get("shoal", [5, 8])
		if shoal[0] > shoal[1]:
			out.append("phenomena: `%s` has a shoal of %d to %d" % [r.id, shoal[0], shoal[1]])
		for kind: String in r.get("flocks", []):
			var spec: Dictionary = Content.find("creatures", kind)
			if not spec.is_empty() and (not spec.get("flies", false) or str(spec.get("aloft", "")) == ""):
				out.append("phenomena: `%s` brings `%s` overhead, which does not fly (`flies`, `aloft`)" % [r.id, kind])
		var a_day: Array = r.get("flocks_a_day", [0, 2])
		if a_day[0] > a_day[1]:
			out.append("phenomena: `%s` brings %d to %d flocks a day" % [r.id, a_day[0], a_day[1]])
	return out
