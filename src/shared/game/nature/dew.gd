extends RefCounted
## A clear morning's dew and the spiders' webs in it (decision 323, item 13): the rules of both, the same on the server and
## on every client. How much dew lies comes of the clock and the air (`lies`); where webs hang comes of the bushes alone
## (`webs_of`): nothing is sent or saved but which are torn (WorldCells.web_torn, by the bush a web is told by: the
## morning it was torn, `morning`), so a torn one is whole again on the next dewy morning.
## One walking through a web tears it, a hand takes it for a fibre (ActionsGather), and dew wets bare feet up to WETS
## (CharacterNeeds). Drawn by the client's Dew and grass.gdshader.

const Clock := preload("res://src/shared/game/nature/clock.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## The coldest of the night, in degrees: none under FROST (hoarfrost then), all of it from MILD.
const FROST := -0.5
const MILD := 2.0
## It gathers from EVENING of the sun's time to MORNING, and the sun dries it from DRIES.x to DRIES.y.
const EVENING := 0.85
const MORNING := 0.27
const DRIES := Vector2(0.33, 0.43)
## None from CLOUDS.y of the sky under clouds, nor from WIND.y of Clock.storm_wind.
const CLOUDS := Vector2(0.3, 0.6)
const WIND := Vector2(0.5, 1.2)
## A web shows, tears and is taken while at least this much dew lies on it.
const WEB_SHOWS := 0.1
## How far apart (cells) two bushes with a web between them are, and the share of such pairs that have one.
const APART := Vector2(2.2, 5.1)
const SHARE := 0.7
## The middle of a web over the ground, and how far under and over its foot a body goes through it (world units).
const MIDDLE := 0.6
const THROUGH := 1.2
## A step longer than this (world units) is a leap from place to place: it tears nothing.
const STEP_MOST := 2.0
## How wet dew leaves bare feet at most (Vitals.wet; a chill needs half), and the seconds of walking to get so.
const WETS := 0.25
const WETS_IN := 40.0


## How much dew lies now by `clock` where the air is `air` degrees, 0..1.
static func lies(clock, air: float) -> float:
	var out := may_lie(clock)
	if out <= 0.0:
		return 0.0
	var clouds := clampf(clock.clouds, 0.0, 1.0)
	var coldest: float = air + Warmth.daily(clock) - Warmth.DAY_SWING * lerpf(1.0, Warmth.CLOUDED_SWING, clouds)
	return out * smoothstep(FROST, MILD, coldest)


## The most of it there can be anywhere now: by the hour and the weather, whatever the air.
static func may_lie(clock) -> float:
	if clock.rain + clock.snowing + clock.hail > 0.05 or clock.season == Clock.WINTER or clock.snow > 0.05 or clock.frost_soon():
		return 0.0
	var s: float = clock.sun_time()
	var when: float
	if s >= MORNING and s < EVENING:
		when = 1.0 - smoothstep(DRIES.x, DRIES.y, s)
	else:
		when = smoothstep(0.0, 1.0, fposmod(s - EVENING, 1.0) / fposmod(MORNING - EVENING, 1.0))
	return when * (1.0 - smoothstep(CLOUDS.x, CLOUDS.y, clock.clouds)) * (1.0 - smoothstep(WIND.x, WIND.y, clock.storm_wind))


## How much lies at world point `p`.
static func at(world, clock, p: Vector3) -> float:
	return lies(clock, Warmth.air(world, clock, p)) if may_lie(clock) > 0.0 else 0.0


## The number of the morning the dew of now is of, the same from the evening before.
static func morning(clock) -> int:
	return Clock.night_of(clock.day, clock.time_of_day)


## Whether the web told by bush `cell` is torn this morning.
static func torn(world, clock, cell: Vector3i) -> bool:
	return int(world.web_torn.get(cell, -1)) == morning(clock)


## The webs told by the bushes of chunk `key`, torn or not: [the bush's cell, its foot, the other bush's foot (world units),
## the web's own chance 0..1]. A web hangs between two bushes each the nearest to the other, by a chance of their cells,
## with nothing standing on the straight way between; it is told by the lesser of the two cells.
static func webs_of(world, key: Vector2i) -> Array:
	var out := []
	for a: Vector3i in world.bush_chunks.get(key, {}):
		var b: Variant = _nearest(world, a)
		if b == null or not a < b or _nearest(world, b) != a:
			continue
		var r := float(posmod(hash([a, b]), 4096)) / 4096.0
		if r < SHARE and _open(world, a, b):
			out.append([a, _foot(world, a), _foot(world, b), r / SHARE])
	return out


## The middle of web `web` (webs_of), where a hand takes it.
static func middle(web: Array) -> Vector3:
	var p: Vector3 = (web[1] + web[2]) * 0.5
	return Vector3(p.x, minf(web[1].y, web[2].y) + MIDDLE, p.z)


## The webs a body that went from `from` to `to` (world units) walked through.
static func crossed(world, from: Vector3, to: Vector3) -> Array:
	var out := []
	if from.distance_to(to) > STEP_MOST:
		return out
	var here := WorldData.chunk_key(floori(to.x / CELL), floori(to.z / CELL))
	for z in range(-1, 2):
		for x in range(-1, 2):
			var key := here + Vector2i(x, z)
			# (Most chunks hold a bush or two: only those with one near are gone over.)
			if not world.bush_chunks.has(key):
				continue
			for web: Array in webs_of(world, key):
				var a: Vector3 = web[1]
				var b: Vector3 = web[2]
				if absf(to.y - minf(a.y, b.y)) < THROUGH and Geometry2D.segment_intersects_segment(Vector2(from.x, from.z),
						Vector2(to.x, to.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null:
					out.append(web)
	return out


## The bush nearest to the one in `a` that a web could reach, null for none (of two as near the lesser cell).
static func _nearest(world, a: Vector3i) -> Variant:
	var best: Variant = null
	var best_d := APART.y * APART.y
	var reach := ceili(APART.y)
	var from := WorldData.chunk_key(a.x - reach, a.z - reach)
	var to := WorldData.chunk_key(a.x + reach, a.z + reach)
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for b: Vector3i in world.bush_chunks.get(Vector2i(x, z), {}):
				var d := Vector2(b.x - a.x, b.z - a.z).length_squared()
				if d < APART.x * APART.x or d > best_d or absi(b.y - a.y) > 1:
					continue
				if d < best_d or best == null or b < best:
					best = b
					best_d = d
	return best


## Whether nothing stands on the straight way between the bushes in `a` and `b`.
static func _open(world, a: Vector3i, b: Vector3i) -> bool:
	var y := maxi(a.y, b.y)
	for k in range(1, 5):
		var p := Vector3(a).lerp(Vector3(b), k / 5.0)
		if world.surface_y(roundi(p.x), roundi(p.z)) > y:
			return false
	return true


static func _foot(world, cell: Vector3i) -> Vector3:
	var h: float = world.ground_height(cell.x + 0.5, cell.z + 0.5)
	return Vector3(cell.x + 0.5, h if h >= cell.y - 1 and h < cell.y else float(cell.y), cell.z + 0.5) * CELL
