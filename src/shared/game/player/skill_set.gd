extends RefCounted
## What a character has learned by doing (plan/design/character.md «Навыки», decision
## 164): the points of each skill (Skills), grown only by useful work. The rules give the
## seconds of a work that did something to `gain` (a swing that dug, chopped, cut, gathered,
## built or struck a beast, the time swimming), a whole thing to `gain_each` (a beast
## killed, a fish caught) and a recipe made to `gain_recipe`, which gives less for the same
## recipe made again and again (REPEAT_FADE, REPEAT_LEAST). A skill makes its work faster:
## `boost` is how many times as fast the work goes, `pace` what is left of its time. Kept
## with the player (to_dict, from_dict); a client's copy is told the points by the server
## (Protocol.SKILLS, `take`), and `leveled` says which skill rose to which level.
## A skill left unused fades very slowly (decision 202, `rest`): after its `fade_after`
## game days without a gain it loses its `fade` share of points a game day, never below
## its `fade_floor` share of the most it ever had (`best`). The best level ever reached
## (`best_level`) opens recipes (Knowledge), so a recipe once open stays open.

const Skills := preload("res://src/shared/content/skills.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")

## The same recipe made again gives this share of the points of the one before, down to
## REPEAT_LEAST of its time. The fade is kept for the last REPEAT_MEMORY recipes made, so
## making two in turn does not start it over: only other work in between does.
const REPEAT_FADE := 0.85
const REPEAT_LEAST := 0.2
const REPEAT_MEMORY := 4
const Dice := preload("res://src/shared/game/dice.gd")

## The points changed.
signal changed
## Skill `id` rose to `level` (on the server as it is earned, on a client as it is told).
signal leveled(id: String, level: int)
## Skill `id` faded down to `level` (rest).
signal fell(id: String, level: int)

## What every gain is multiplied by: 1, more only as a playtest switch (Settings).
var rate := 1.0
## Points by skill id, and the level they make (asked every frame, so kept: see _level).
var points := {}
var _levels := {}
## The most points each skill ever had, and the game days since it last grew.
var best := {}
var idle := {}
## How many times each of the last REPEAT_MEMORY recipes made was made, the latest last,
## for REPEAT_FADE.
var _recent := {}


## The points of skill `id`.
func points_of(id: String) -> float:
	return points.get(id, 0.0)


## The level of skill `id` (0 for a skill not loaded).
func level(id: String) -> int:
	return _levels.get(id, 0)


## Works out the level of skill `id` from its points again.
func _level(id: String) -> void:
	var s: Dictionary = Skills.BY_ID.get(id, {})
	var n := 0 if s.is_empty() else Skills.level_at(s, points_of(id))
	if n > 0:
		_levels[id] = n
	else:
		_levels.erase(id)


## The highest level skill `id` ever reached (recipes opened by it stay open).
func best_level(id: String) -> int:
	var s: Dictionary = Skills.BY_ID.get(id, {})
	return 0 if s.is_empty() else Skills.level_at(s, maxf(points_of(id), best.get(id, 0.0)))


## The highest level the skill of work `role` ever reached.
func best_level_of(role: String) -> int:
	var s := Skills.of_role(role)
	return 0 if s.is_empty() else best_level(s.id)


## The level of the skill of work `role`.
func level_of(role: String) -> int:
	var s := Skills.of_role(role)
	return 0 if s.is_empty() else level(s.id)


## How far skill `id` has come to its next level, 0..1.
func progress(id: String) -> float:
	var s: Dictionary = Skills.BY_ID.get(id, {})
	return 0.0 if s.is_empty() else Skills.progress(s, points_of(id))


## The share of the levels of the skill of work `role` learned, 0..1.
func share_of(role: String) -> float:
	var s := Skills.of_role(role)
	return 0.0 if s.is_empty() else float(level(s.id)) / s.levels


## What is left of the time of work `role` at the skill's level: 1 at none, 1 / (1 +
## `speed`) at the last (the work goes `boost` times as fast).
func pace(role: String) -> float:
	return 1.0 / boost(role)


## What the pace of work `role` is multiplied by: 1 at none, 1 + `speed` at the last.
func boost(role: String) -> float:
	var s := Skills.of_role(role)
	return 1.0 if s.is_empty() else 1.0 + s.speed * share_of(role)


## The chance that work `role` gives one more of what it gives: the skill's `yield` at
## the last level.
func extra_chance(role: String) -> float:
	var s := Skills.of_role(role)
	return 0.0 if s.is_empty() else s.yield * share_of(role)


## Whether work `role` gives one more this time (see extra_chance).
func extra(role: String) -> bool:
	var k := extra_chance(role)
	return k > 0.0 and Dice.unit() < k


## The quality the skill of work `role` adds at its last level (its `quality`): to what
## the work gets from the world, or to the most a thing made can be (Quality).
func quality_most(role: String) -> float:
	var s := Skills.of_role(role)
	return 0.0 if s.is_empty() else float(s.quality)


## What the stamina a work of `role` costs is multiplied by: 1 at no skill, 1 - `effort`
## at the last level (the skilled hand spends less on each swing).
func effort(role: String) -> float:
	var s := Skills.of_role(role)
	return 1.0 if s.is_empty() else 1.0 - s.effort * share_of(role)


## The blow a tool of `power` deals at work `role`: the power, more by the skill's `might`
## share of it at the last level (hunting), rounded; at least 1. The tool decides the blow,
## the skill adds to it only where the skill says so.
func blow(role: String, power: int) -> int:
	var s := Skills.of_role(role)
	var p: float = float(power) if s.is_empty() else power * (1.0 + s.might * share_of(role))
	return maxi(1, roundi(p))


## What the distance the wary beasts notice one stalking at is multiplied by (Wildlife.notice):
## 1 at no skill, 1 - `stealth` at the last level of the skill of work `role` (hunting).
func stealth(role: String) -> float:
	var s := Skills.of_role(role)
	return 1.0 if s.is_empty() else 1.0 - s.stealth * share_of(role)


## What the chance to miss is multiplied by (a shot's, ActionsFight.miss_chance; a leister's, Fishing.leister_chance): 1 at
## no skill, 1 - `aim` at the last level of the skill of work `role` (hunting, fishing).
func aim(role: String) -> float:
	var s := Skills.of_role(role)
	return 1.0 if s.is_empty() else 1.0 - s.aim * share_of(role)


## The chance a swing of work `role` does not wear the tool: the skill's `care` at the
## last level.
func care_chance(role: String) -> float:
	var s := Skills.of_role(role)
	return 0.0 if s.is_empty() else s.care * share_of(role)


## Whether the tool is spared its wear this swing (see care_chance).
func spares(role: String) -> bool:
	var k := care_chance(role)
	return k > 0.0 and Dice.unit() < k


## The health the skills add to the most (their `health` at the last level), a whole cell
## of Vitals.CELL at a time as the levels go: 50 over 10 levels is a cell every second one.
func health_bonus() -> float:
	var n := 0.0
	for s: Dictionary in Skills.ALL:
		var most: float = s.get("health", 0.0)
		if most > 0.0:
			n += floorf(most * level(s.id) / s.levels / Vitals.CELL + 0.0001) * Vitals.CELL
	return minf(n, Vitals.MOST_ADDED)


## The kilograms the skills add to the carrying limit (their `carry` at the last level),
## an even share of it at each level: strength, role `carry`.
func carry_bonus() -> float:
	var n := 0.0
	for s: Dictionary in Skills.ALL:
		var most: float = s.get("carry", 0.0)
		if most > 0.0:
			n += most * level(s.id) / s.levels
	return snappedf(n, 0.1)


## What the health a medicine gives back is multiplied by: 1 at none, 1 + the herbalism
## skill's `mend` at its last level (role `heal`).
func mend_boost() -> float:
	var s := Skills.of_role("heal")
	return 1.0 if s.is_empty() else 1.0 + s.get("mend", 0.0) * share_of("heal")


## The share of an illness's time left a cure takes off on top of the item's own `cures`:
## the herbalism skill's `cure` at its last level.
func cure_bonus() -> float:
	var s := Skills.of_role("heal")
	return 0.0 if s.is_empty() else s.get("cure", 0.0) * share_of("heal")


## The share taken off the chance to fall ill from stale or raw food and raw water: the
## herbalism skill's `guard` at its last level.
func guard() -> float:
	var s := Skills.of_role("heal")
	return 0.0 if s.is_empty() else s.get("guard", 0.0) * share_of("heal")


## How many times as often seeds and spores are found on wild plants (Plants.harvest's
## `luck`): 1 + the herbalism skill's `seeds` at its last level.
func seed_luck() -> float:
	var s := Skills.of_role("heal")
	return 1.0 if s.is_empty() else 1.0 + s.get("seeds", 0.0) * share_of("heal")


## The miner's sense (backlog 2л.4, OreSense): how many cells behind the stone struck the
## ore that glints through it may lie (x, 0 for none: below the digging skill's
## `sense_from`), and the chance a strike shows it (y). From 1 cell and half of
## `sense_chance` at `sense_from` up to `sense_reach` and the whole chance at the last level.
func ore_sense() -> Vector2:
	var s := Skills.of_role("dig")
	var from: int = s.get("sense_from", 0)
	var n := 0 if s.is_empty() else level(s.id)
	if from <= 0 or n < from:
		return Vector2.ZERO
	var most: int = s.get("sense_reach", 1)
	var reach := mini(most, 1 + floori(float((n - from) * most) / maxi(1, s.levels - from + 1)))
	var share: float = 1.0 if s.levels <= from else float(n - from) / (s.levels - from)
	return Vector2(reach, float(s.get("sense_chance", 0.0)) * (0.5 + 0.5 * share))


## How far back (cells) along the way a wild beast came by its trail shows (BeastWays, Trails), 0 for not at all.
func trail_reach() -> float:
	var s := Skills.of_role("hunt")
	return 0.0 if s.is_empty() else trail_cells(s, level(s.id))


## The same at level `n` of skill `s` (a Skills record): none below its `trail_from`, `trail_first` cells there, evenly
## up to `trail_reach` at the last level.
static func trail_cells(s: Dictionary, n: int) -> float:
	var from: int = s.get("trail_from", 0)
	if from <= 0 or n < from:
		return 0.0
	var share: float = 1.0 if s.levels <= from else float(n - from) / (s.levels - from)
	return lerpf(s.trail_first, s.trail_reach, share)


## The sum of the levels of every skill (the land a player may hold, Territory.budget); a mastery of a kind of
## thing (Mastery) is no skill of a work and adds nothing.
func total() -> int:
	var n := 0
	for id: String in _levels:
		if not Skills.is_hand(Skills.BY_ID.get(id, {})):
			n += _levels[id]
	return n


## Adds `amount` points to the skill of work `role`.
func gain(role: String, amount: float) -> void:
	var s := Skills.of_role(role)
	if s.is_empty() or amount <= 0.0:
		return
	var was := level(s.id)
	points[s.id] = points_of(s.id) + amount * rate
	best[s.id] = maxf(best.get(s.id, 0.0), points[s.id])
	idle.erase(s.id)
	_level(s.id)
	changed.emit()
	var now := level(s.id)
	if now > was:
		leveled.emit(s.id, now)


## Adds the points of a whole thing done (`each`) to the skill of work `role`.
func gain_each(role: String) -> void:
	var s := Skills.of_role(role)
	if not s.is_empty():
		gain(role, s.each)


## Adds the points of recipe `id` of `seconds` to the skill of work `role`: less for each
## one made again while it is among the last REPEAT_MEMORY recipes made. Returns the share of them
## given, 1..REPEAT_LEAST (the hand learns the kind of thing by the same share, Mastery.learn).
func gain_recipe(role: String, id: String, seconds: float) -> float:
	var times: int = _recent.get(id, 0)
	_recent.erase(id)
	_recent[id] = times + 1
	while _recent.size() > REPEAT_MEMORY:
		_recent.erase(_recent.keys()[0])
	var share := maxf(REPEAT_LEAST, pow(REPEAT_FADE, times))
	gain(role, seconds * share)
	return share


## `days` game days passed while the character was in the world: each skill not grown for
## its `fade_after` days loses its `fade` share of points a day, down to its `fade_floor`
## share of `best`. Whether any skill fell a level (`fell` is told).
func rest(days: float) -> bool:
	if days <= 0.0:
		return false
	var lost := false
	var moved := false
	for id: String in points.keys():
		var s: Dictionary = Skills.BY_ID.get(id, {})
		if s.is_empty():
			continue
		var was_idle: float = idle.get(id, 0.0)
		idle[id] = was_idle + days
		var fading := minf(days, idle[id] - float(s.fade_after))
		if fading <= 0.0 or s.fade <= 0.0:
			continue
		var floor_at: float = best.get(id, points[id]) * s.fade_floor
		if points[id] <= floor_at:
			continue
		var was := level(id)
		points[id] = maxf(floor_at, points[id] * pow(1.0 - s.fade, fading))
		moved = true
		_level(id)
		if level(id) < was:
			lost = true
			fell.emit(id, level(id))
	if moved:
		changed.emit()
	return lost


## Takes the points a SKILLS event gives (a client's copy): `leveled` for each skill that
## rose, unless nothing was told before (`told`).
func take(d: Dictionary, told := true) -> void:
	var was := {}
	for s: Dictionary in Skills.ALL:
		was[s.id] = level(s.id)
	from_dict(d)
	if told:
		for s: Dictionary in Skills.ALL:
			var now := level(s.id)
			if now > was[s.id]:
				leveled.emit(s.id, now)


func to_dict() -> Dictionary:
	return {"points": points.duplicate(), "best": best.duplicate(), "idle": idle.duplicate(),
		"known": Skills.BY_ID.keys()}


func from_dict(d: Dictionary) -> void:
	points = _numbers(d.get("points"))
	best = _numbers(d.get("best"))
	idle = _numbers(d.get("idle"))
	_inherit(d.get("known"))
	for id: String in points:
		best[id] = maxf(best.get(id, 0.0), points[id])
	_levels = {}
	for id: String in points:
		_level(id)
	changed.emit()


## A skill split off another (its `heir_of`, a role) that the character was saved without
## (`known`: the ids of the skills there were at the save; none in an old save) starts
## with that skill's points, best and idle time: the smith's craft with the craft's.
func _inherit(known: Variant) -> void:
	for s: Dictionary in Skills.ALL:
		if s.heir_of == "" or (known is Array and known.has(s.id)) or points.has(s.id):
			continue
		var from: Dictionary = Skills.of_role(s.heir_of)
		if from.is_empty():
			continue
		for part: Dictionary in [points, best, idle]:
			if part.has(from.id):
				part[s.id] = part[from.id]


## {String -> float} of the positive numbers of saved or sent `v`.
## A skill saved under an id it had before (the records' `was`: hardiness and strength, now
## one skill) is read as the skill it became, the larger number of those that joined.
static func _numbers(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in v:
			if (v[k] is float or v[k] is int) and v[k] > 0:
				var id: String = Skills.Content.canon("skills", str(k))
				out[id] = maxf(out.get(id, 0.0), float(v[k]))
	return out
