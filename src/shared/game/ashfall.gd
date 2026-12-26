extends RefCounted
## Ash falling by a volcano (decision 323, item 14; the user's picks 2026-12-26): about once a game day grey flakes come down
## on the volcanic land and FAR cells round it for some three minutes, and what fell lies some two minutes more. Nothing of
## it is kept or sent: when it falls follows from the world's clock alone and where from the biomes, so the server and every
## client find the same. While it falls the stamina of those under the open sky comes back slower (`rest`), and the ash that
## lies is gathered by bare hands (WorldActions.snow_gathered). The client draws it: AshFall.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Clock := preload("res://src/shared/game/clock.gd")

## Seconds of play between two chances of it: a game day of the default length. It falls once in each, at another moment.
const PERIOD := 2400.0
## Seconds it falls in all, comes up in and dies away in.
const FALLS := 180.0
const COMES := 15.0
## Seconds from its start till all of it lies, and after its end till all is blown away.
const GATHERS := 110.0
const GOES := 120.0
## How far from the volcanic land it reaches (cells), looked for in steps of STEP.
const FAR := 40
const STEP := 10
const SIDES: Array[Vector2i] = [Vector2i(10, 0), Vector2i(-10, 0), Vector2i(0, 10), Vector2i(0, -10), Vector2i(7, 7), Vector2i(-7, 7),
	Vector2i(7, -7), Vector2i(-7, -7)]
## The rain that washes the lying ash away (Clock.rain, from none to all).
const WASHED := Vector2(0.15, 0.5)
## How much slower the stamina comes back where it falls hardest.
const REST := 0.2


## Seconds since the last fall began by `clock`, up to PERIOD and more; -1 while the time stands still or before the first.
static func since(clock) -> float:
	if clock == null or not clock.real_time and clock.time_speed <= 0.0:
		return -1.0
	var t: float = clock.now() * (Clock.REAL_DAY if clock.real_time else Clock.DAY_LENGTH / clock.time_speed)
	var n := floori(t / PERIOD)
	var at := t - n * PERIOD - _start(n)
	# Still that of the turn before: one may begin near its end.
	return at if at >= 0.0 else at + PERIOD + _start(n) - _start(n - 1) if n > 0 else -1.0


## The moment in turn `n` it begins (seconds from the turn's start).
static func _start(n: int) -> float:
	return (hash(Vector2i(n, 1414)) & 0xffff) / 65536.0 * (PERIOD - FALLS - GOES)


## How hard it falls now over the volcanic land, 0..1.
static func falling(clock) -> float:
	return falling_at(since(clock))


static func falling_at(t: float) -> float:
	if t <= 0.0 or t >= FALLS:
		return 0.0
	return smoothstep(0.0, COMES, t) * (1.0 - smoothstep(FALLS - COMES, FALLS, t))


## How much of it lies there now, 0..1.
static func lying(clock) -> float:
	var l := lying_at(since(clock))
	return l * (1.0 - smoothstep(WASHED.x, WASHED.y, clock.rain)) if l > 0.0 else 0.0


static func lying_at(t: float) -> float:
	if t <= 0.0 or t >= FALLS + GOES:
		return 0.0
	return smoothstep(COMES * 0.5, GATHERS, t) * (1.0 - smoothstep(FALLS, FALLS + GOES, t))


## How near column (`x`, `z`) is to the volcanic land: 1 in it, less and less to nothing FAR cells from it.
static func near(world, x: int, z: int) -> float:
	if world == null or Biomes.VOLCANIC < 0:
		return 0.0
	if world.biome_at(x, z) == Biomes.VOLCANIC:
		return 1.0
	for r in range(1, FAR / STEP + 1):
		for d: Vector2i in SIDES:
			if world.biome_at(x + d.x * r, z + d.y * r) == Biomes.VOLCANIC:
				return 1.0 - float(r) * STEP / (FAR + STEP)
	return 0.0


## How fast the stamina of one at `p` (world units) comes back under the open sky: 1 with no ash falling there.
static func rest(clock, world, p: Vector3) -> float:
	var hard := falling(clock)
	if hard <= 0.0:
		return 1.0
	return 1.0 - REST * hard * near(world, floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))


## The ash: the ground of the volcanic land's drifts (`ground_above`), -1 without that bundle.
static func material() -> int:
	return Biomes.of(Biomes.VOLCANIC).get("ground_above_mat", -1) if Biomes.VOLCANIC >= 0 else -1


## The thing it is gathered as, "" for none.
static func item() -> String:
	var m := material()
	return Biomes.Mat.RECORDS[m].item if m >= 0 else ""
