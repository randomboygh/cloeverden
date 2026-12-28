extends "res://src/shared/game/beasts/wildlife_base.gd"
## Wildlife, how many live where (decision 47, round 8: no timers): the land is cut into
## districts of DISTRICT cells each way, and each keeps, for each kind, its numbers as a
## share of what its land holds (1: full, as many as `count` gives). The animals that come
## into a chunk (_populate_chunk) or make up for those gone (_refill) come by the share
## (present): a district hunted out stays empty, and only the animals of the land around
## (WANDER_IN, all the year) and the young of those left (`brood`, in spring) fill it again.
## A kill by people frightens the district (FEAR_KILL): its beasts keep away for some days
## (present is less by the fear) and come back as it fades. A hunter whose prey is scarce
## in a district leaves it (HUNGRY_LEAVE). The beasts eaten by other beasts are not
## counted: their land's numbers are already those of a land with its hunters.
## Only districts short of full or frightened are kept (herds, fear), and saved with the
## world (herds_to_dict); every other is full.


## The side of a district, in cells (128 m: a valley; a meadow of it holds some three or
## four rabbits, a herd of deer).
const DISTRICT := 256
const DISTRICT_CHUNKS := float(DISTRICT * DISTRICT) / (WorldData.CHUNK * WorldData.CHUNK)
## The fear a kill by people adds to its district, the most fear counted (that share of
## its beasts keeps away), and how fast fear fades (a share of it a day: half in about
## three days).
const FEAR_KILL := 0.3
const FEAR_MOST := 0.8
const FEAR_FADE := 0.23
## The share of what is missing that comes in a day from the land around, all the year.
const WANDER_IN := 0.02
## A hunter's share lost a day in a district with no prey at all (with prey at half or
## more, none).
const HUNGRY_LEAVE := 0.1
## The least a district holds of a kind, counting one killed there (a kind with very few
## there is not wiped out at once by a single one).
const LEAST_HELD := 0.5
## Numbers at least this are full (no longer kept).
const FULL := 0.999
## Days of the game between two steps of the numbers (step_herds), and the most days one
## step counts (a season set by hand is not a year of young).
const HERDS_EVERY := 0.05
const HERDS_MOST := 7.0

## The districts short of full: Vector2i -> {kind: share 0..1}.
var herds := {}
## The districts frightened: Vector2i -> fear 0..1.
var fear := {}
## The clock's time of the last step of the numbers, -1 before the first.
var _herds_at := -1.0
## The kinds that hunt others, each with the kinds it hunts (see _hunters).
var _hunted_by := {}


## The district of world point `pos`.
static func district_of(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CELL / DISTRICT), floori(pos.z / CELL / DISTRICT))


## The district chunk `key` lies in.
static func district_of_chunk(key: Vector2i) -> Vector2i:
	return Vector2i(floori(float(key.x * WorldData.CHUNK) / DISTRICT), floori(float(key.y * WorldData.CHUNK) / DISTRICT))


## The share of its land's numbers of `kind` living in district `d` (1: full).
func numbers(kind: String, d: Vector2i) -> float:
	return float(herds.get(d, {}).get(kind, 1.0))


## The share of its land's numbers of `kind` about in district `d`: those living there,
## less those keeping away from its fear.
func present(kind: String, d: Vector2i) -> float:
	return numbers(kind, d) * (1.0 - minf(float(fear.get(d, 0.0)), FEAR_MOST))


## How many of `kind` district `d` holds when full: its `count` (wanted) on the share of
## the district that is its land, as the chunks settled there tell (a district none of
## whose chunks is settled is taken as all its land).
func held(kind: String, d: Vector2i) -> float:
	var share := 0.0
	var n := 0
	for key: Vector2i in _settled:
		var of: Variant = _settled[key]
		if of is Dictionary and district_of_chunk(key) == d:
			n += 1
			share += float(of.get(kind, 0.0))
	var mean := share / n if n > 0 else 1.0 / ROAM_CHUNKS
	return wanted(kind) * mean * DISTRICT_CHUNKS


## One of `kind` is gone from the land at world point `at`: killed by people (`loud`: a blow
## or a shot, which frightens the district) or caught. Its district's numbers lose one.
func lose(kind: String, at: Vector3, loud: bool) -> void:
	if not AiRules.SPECIES.has(kind) or kind == AiRules.HUMAN:
		return
	var d := district_of(at)
	var most := held(kind, d)
	if most > 0.0:
		var of: Dictionary = herds.get(d, {})
		of[kind] = maxf(0.0, numbers(kind, d) - 1.0 / maxf(most, LEAST_HELD))
		herds[d] = of
	if loud:
		fear[d] = minf(1.0, float(fear.get(d, 0.0)) + FEAR_KILL)


## Wild animal `a` died by people's hands (`loud`: a blow or a shot) or was taken (a line,
## a trap): its land's numbers lose it. A tamed one is no one's numbers.
func _died(a: Animal, loud: bool) -> void:
	if a.owner < 0 and not a.gone:
		lose(a.kind, a.pos, loud)


## A fish on a line or a beast in a trap is taken out of its land's numbers too.
func take(a: Animal) -> void:
	_died(a, false)
	super.take(a)


## Moves the numbers on by the days of the clock since the last step: what is missing comes
## in from the land around, in spring the young of those left are born, a hunter leaves a
## district short of prey, fear fades.
func step_herds() -> void:
	if clock == null:
		return
	var now: float = clock.now()
	if _herds_at < 0.0 or now < _herds_at:
		_herds_at = now
		return
	var days := now - _herds_at
	if days < HERDS_EVERY:
		return
	_herds_at = now
	days = minf(days, HERDS_MOST)
	var spring: bool = clock.season == clock.SPRING
	var lands := _lands(herds.keys())
	for d: Vector2i in herds.keys():
		var of: Dictionary = herds[d]
		for kind: String in _hunters():
			if kind == "" or not lands[d].has(kind):
				continue
			var food := _food_in(kind, d, lands[d])
			if food < 0.5:
				of[kind] = maxf(0.0, numbers(kind, d) - HUNGRY_LEAVE * days * (1.0 - food * 2.0))
		for kind: String in of.keys():
			if not AiRules.SPECIES.has(kind):
				of.erase(kind)
				continue
			var r: float = of[kind]
			r += WANDER_IN * days * (1.0 - r)
			if spring:
				var brood := float(AiRules.SPECIES[kind].get("brood", 1.0))
				r += brood / clock.season_days * days * r * (1.0 - r)
			r = clampf(r, 0.0, 1.0)
			if r >= FULL:
				of.erase(kind)
			else:
				of[kind] = r
		if of.is_empty():
			herds.erase(d)
	for d: Vector2i in fear.keys():
		var f: float = fear[d] * exp(-FEAR_FADE * days)
		if f < 0.01:
			fear.erase(d)
		else:
			fear[d] = f


## The kinds that hunt others, each with the kinds it hunts alone or with its pack (worked
## out from AiRules once).
func _hunters() -> Dictionary:
	if _hunted_by.is_empty():
		for kind: String in AiRules.SPECIES:
			if kind == AiRules.HUMAN:
				continue
			var prey := []
			for other: String in AiRules.SPECIES:
				if other != kind and other != AiRules.HUMAN and AiRules.reaches(kind, other) \
						and (AiRules.is_food(kind, other) or AiRules.is_pack_food(kind, other)):
					prey.append(other)
			if not prey.is_empty():
				_hunted_by[kind] = prey
		if _hunted_by.is_empty():
			_hunted_by[""] = []
	return _hunted_by


## How much of its prey hunter `kind` finds in district `d` whose land holds `land` ({kind:
## its share there}, see _lands): its prey's numbers there weighed by how many the land
## holds of each; 1 when the land holds none of its prey.
func _food_in(kind: String, d: Vector2i, land: Dictionary) -> float:
	var sum := 0.0
	var full := 0.0
	for other: String in _hunters().get(kind, []):
		var most: float = land.get(other, 0.0) * wanted(other)
		full += most
		sum += most * numbers(other, d)
	return sum / full if full > 0.0 else 1.0


## The land of each district of `ds`: {kind: the sum of the shares of its settled chunks}.
func _lands(ds: Array) -> Dictionary:
	var out := {}
	for d: Vector2i in ds:
		out[d] = {}
	for key: Vector2i in _settled:
		var of: Variant = _settled[key]
		var d := district_of_chunk(key)
		if of is Dictionary and out.has(d):
			var land: Dictionary = out[d]
			for kind: String in of:
				land[kind] = land.get(kind, 0.0) + float(of[kind])
	return out


## The numbers and the fear for a save (JSON: numbers only): {"herds": [[x, z, {kind:
## share}], ...], "fear": [[x, z, fear], ...]}.
func herds_to_dict() -> Dictionary:
	var h := []
	for d: Vector2i in herds:
		h.append([d.x, d.y, herds[d].duplicate()])
	var f := []
	for d: Vector2i in fear:
		f.append([d.x, d.y, fear[d]])
	return {"herds": h, "fear": f}


## Brings back the numbers and the fear of a save (herds_to_dict); anything not of its
## shape is left out.
func herds_from_dict(saved: Dictionary) -> void:
	herds.clear()
	fear.clear()
	var h: Variant = saved.get("herds")
	if h is Array:
		for row: Variant in h:
			if not row is Array or row.size() != 3 or not _whole(row[0]) or not _whole(row[1]) or not row[2] is Dictionary:
				continue
			var of := {}
			for kind: Variant in row[2]:
				var r: Variant = row[2][kind]
				if kind is String and AiRules.SPECIES.has(kind) and (r is float or r is int) and is_finite(float(r)):
					if float(r) < FULL:
						of[kind] = clampf(float(r), 0.0, 1.0)
			if not of.is_empty():
				herds[Vector2i(int(row[0]), int(row[1]))] = of
	var f: Variant = saved.get("fear")
	if f is Array:
		for row: Variant in f:
			if row is Array and row.size() == 3 and _whole(row[0]) and _whole(row[1]) \
					and (row[2] is float or row[2] is int) and is_finite(float(row[2])) and float(row[2]) > 0.0:
				fear[Vector2i(int(row[0]), int(row[1]))] = clampf(float(row[2]), 0.0, 1.0)


## Whether `v` is a whole number of a save (JSON reads them as floats) within a district's
## reach.
static func _whole(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and absf(float(v)) < 1e7 and float(v) == floorf(float(v))
