extends RefCounted
## Whirls of wind: small columns of dust that wander over a dry land on a hot day (dust devils) and, in autumn, whirls of
## fallen leaves in the woods (biomes' field `whirl`). Nothing of them is kept or sent: where one is and how strong follows
## from the world's clock alone, so the server and every client find the same one in the same place. The land is laid out in
## tiles of TILE; every PERIOD seconds a tile may give one, which grows, wanders for its LIFE and dies away. `candidates`
## looks round for them (now and then), `state` says how one is at this moment (every frame), `push` how those near carry a
## body off its way (Body.whirl_drift). The client draws them: WhirlAir.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")

const CELL := WorldData.CELL
## World units a tile is wide, and seconds of play between two chances of a whirl in it.
const TILE := 48.0
const PERIOD := 80.0
## Seconds a whirl lives in all, comes up in and dies away in.
const LIFE := 60.0
const RISE := 9.0
const FALL := 11.0
## The chance of one in a tile's turn: of dust in summer and, in a hot land, in spring and autumn; of leaves in autumn.
const CHANCE_SUMMER := 0.4
const CHANCE_WARM := 0.2
const CHANCE_LEAVES := 0.35
## World units a second it goes, slowest and quickest, and how far it swings to its sides.
const PACE := Vector2(0.75, 1.2)
const SWAY := 1.8
## How high and how wide it is (world units, least and most): of dust, of leaves.
const DUST_HIGH := Vector2(6.0, 10.0)
const LEAVES_HIGH := Vector2(4.6, 6.0)
## Its width for each unit of its height.
const DUST_GIRTH := 0.33
const LEAVES_GIRTH := 0.56
## How fast it carries round it and along with it one in the middle of its dust, in cells a second.
const SWIRL := 1.9
const CARRY := 0.8
## The share of its width within which it carries with all its might, and where it no longer does.
const PUSH_FULL := 0.35
const PUSH_NONE := 0.95
## The deepest drop it carries anyone over, in cells.
const DROP := 1


## The seconds of play the world's clock has gone (the whirls' own time); -1 while it stands still.
static func seconds(clock) -> float:
	if clock.real_time:
		return clock.now() * Clock.REAL_DAY
	if clock.time_speed <= 0.0:
		return -1.0
	return clock.now() * Clock.DAY_LENGTH / clock.time_speed


## How far the season and the weather of `clock` let a whirl be in biome `b`, 0..1: of dust (`leafy` false) by day in the
## sun, of leaves on a dry autumn day; neither in rain, snow or a strong wind.
static func weather(clock, b: int, leafy: bool) -> float:
	if clock.season == Clock.WINTER:
		return 0.0
	var sun: float = clock.sun_time()
	var k: float = smoothstep(0.33, 0.4, sun) * (1.0 - smoothstep(0.68, 0.75, sun))
	if k <= 0.0:
		return 0.0
	# A desert feels its own weather (Clock.felt): it stays dry under the world's rain, but for a sand storm.
	var dry: bool = clock.dry_in(b)
	var wind: float = clock.dry_wind() if dry else clock.storm_wind
	k *= 1.0 - smoothstep(1.0, 1.6, wind)
	k *= 1.0 - smoothstep(0.05, 0.25, clock.dry_sand() if dry else maxf(clock.sand, maxf(clock.rain, clock.snowing)))
	if not Biomes.sandstorms(b):
		k *= 1.0 - smoothstep(0.2, 0.5, clock.wet)
	if leafy:
		return k * smoothstep(0.12, 0.2, clock.season_part()) if clock.season == Clock.AUTUMN else 0.0
	return k * (1.0 if dry else 1.0 - smoothstep(0.55, 0.8, clock.clouds))


## The chance of a whirl in a turn of a tile in the season of `clock`, in biome `b`.
static func chance(clock, b: int, leafy: bool) -> float:
	if leafy:
		return CHANCE_LEAVES if clock.season == Clock.AUTUMN else 0.0
	if clock.season == 1:
		return CHANCE_SUMMER
	return CHANCE_WARM if clock.season != Clock.WINTER and Biomes.sandstorms(b) else 0.0


## The whirls that may come within `reach` world units of `p` now: [id, when it began (seconds), its roll 0..1] each,
## whatever land they are over (`state` asks that).
static func candidates(clock, p: Vector3, reach: float) -> Array:
	var out := []
	var t := seconds(clock)
	if t < 0.0 or clock.season == Clock.WINTER:
		return out
	# One goes half its way to each side of its middle, which lies anywhere in its tile.
	var far := reach + PACE.y * LIFE * 0.5 + SWAY * 2.0
	for tz in range(floori((p.z - far) / TILE), floori((p.z + far) / TILE) + 1):
		for tx in range(floori((p.x - far) / TILE), floori((p.x + far) / TILE) + 1):
			var late := PERIOD * _roll(Vector4i(tx, tz, 0, 1))
			var n := floori((t - late) / PERIOD)
			var id := Vector3i(tx, tz, n)
			var roll := _roll(Vector4i(tx, tz, n, 2))
			if roll < maxf(CHANCE_SUMMER, CHANCE_LEAVES) and t - late - n * PERIOD < LIFE:
				out.append([id, late + n * PERIOD, roll])
	return out


## How whirl `c` (of `candidates`) is now, {} when there is none: `at` (x, z) and `way` (world units, a second), `grown`
## 0..1 as it comes up, `gone` 0..1 as it dies away, `power` 0..1 by the weather and the ground, `leafy`, `high`, `wide`.
static func state(c: Array, world, clock) -> Dictionary:
	var id: Vector3i = c[0]
	var age: float = seconds(clock) - c[1]
	if age < 0.0 or age > LIFE:
		return {}
	var at := _place(id, age)
	var x := floori(at.x / CELL)
	var z := floori(at.y / CELL)
	var b: int = world.biome_at(x, z)
	if b < 0 or b >= Biomes.RECORDS.size():
		return {}
	var kind := Biomes.whirl(b)
	var leafy := kind == "leaves"
	if kind == "" or c[2] >= chance(clock, b, leafy):
		return {}
	var size := _roll(Vector4i(id.x, id.y, id.z, 3))
	var highs := LEAVES_HIGH if leafy else DUST_HIGH
	var high := lerpf(highs.x, highs.y, size)
	return {
		"id": id, "at": at, "way": (_place(id, age + 0.1) - at) / 0.1,
		"grown": smoothstep(0.0, RISE, age), "gone": smoothstep(LIFE - FALL, LIFE, age),
		"power": weather(clock, b, leafy) if open_ground(world, x, z) else 0.0,
		"leafy": leafy, "high": high, "wide": high * (LEAVES_GIRTH if leafy else DUST_GIRTH),
	}


## Where whirl `id` is `age` seconds after it began (x, z in world units).
static func _place(id: Vector3i, age: float) -> Vector2:
	var middle := Vector2(id.x + _roll(Vector4i(id.x, id.y, id.z, 4)), id.y + _roll(Vector4i(id.x, id.y, id.z, 5))) * TILE
	var turn := TAU * _roll(Vector4i(id.x, id.y, id.z, 6))
	var way := Vector2.from_angle(turn)
	var pace := lerpf(PACE.x, PACE.y, _roll(Vector4i(id.x, id.y, id.z, 7)))
	var side := sin(age * 0.31 + turn * 3.0) * SWAY + sin(age * 0.83 + turn) * SWAY * 0.3
	return middle + way * ((age - LIFE * 0.5) * pace + sin(age * 0.47 + turn) * 0.8) + way.orthogonal() * side


## Whether column (x, z) lies open to the sky with the land's own ground on top: no water, no roof, nothing built.
static func open_ground(world, x: int, z: int) -> bool:
	var c = world.chunk_at(x, z)
	if c == null:
		return false
	var top: int = world.surface_y(x, z) - 1
	return top >= 0 and c.natural[(top << WorldData.LAYER_SHIFT) | WorldData.col_of(x, z)] & WorldData.WILD != 0


## How the whirls `near` (of `candidates`) carry one who stands at `p` (world units), in cells a second (x east, y south).
static func push(near: Array, world, clock, p: Vector3) -> Vector2:
	var out := Vector2.ZERO
	for c: Array in near:
		var s := state(c, world, clock)
		if s.is_empty():
			continue
		var off := Vector2(p.x, p.z) - (s.at as Vector2)
		var k: float = 1.0 - smoothstep(PUSH_FULL, PUSH_NONE, off.length() / s.wide)
		k *= s.power * s.grown * (1.0 - s.gone)
		if k > 0.0:
			# Round it as its dust winds, and along with it.
			out += (off.orthogonal() * -1.0).normalized() * SWIRL * k + (s.way as Vector2).normalized() * CARRY * k
	return out


static func _roll(v: Vector4i) -> float:
	return (hash(v) & 0xffffff) / 16777216.0
