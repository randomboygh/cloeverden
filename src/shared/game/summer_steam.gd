extends RefCounted
## Steam off the wet land once the sun comes out after a summer rain (backlog 2я item 9), and what it does (the user's pick
## of 2026-12-26, both): the mushrooms that come up after rain grow twice as fast (Clock.shrooms) and animals notice people
## from HIDES of the distance (Wildlife.notice). When there is some follows from the clock alone, by the water that still
## runs off the roofs (Clock.dripping: a little over two minutes after the rain), so nothing of it is saved or sent; the client draws it by
## the same rule (Steam). None in a land of sand storms, which the rain passed by (`at`).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")

const SUMMER := 1
## None from clouds this thick on (all of it under x), and in a wind this strong (all of it under x).
const CLOUDS := Vector2(0.4, 0.65)
const WIND := Vector2(0.6, 1.4)
## It goes over the last of the water.
const GOES := 0.35
## The share of the distance from which an animal notices a person in the thickest of it.
const HIDES := 0.75
## The share of their growth the mushrooms make up while it steams: the rest takes half of SHROOM_GROW.
const SHROOMS := 0.6


## How much steam there is at the time and in the weather of `clock`, 0..1.
static func strength(clock) -> float:
	if clock.season != SUMMER or clock.dripping <= 0.0:
		return 0.0
	return smoothstep(0.0, GOES, clock.dripping) * smoothstep(CLOUDS.y, CLOUDS.x, clock.clouds) * smoothstep(0.35, 0.7, clock.daylight()) \
		* smoothstep(WIND.y, WIND.x, clock.storm_wind) * clampf(1.0 - (clock.rain + clock.hail) * 6.0, 0.0, 1.0)


## Whether some may come soon or goes on: water runs off the roofs in summer.
static func may_come(clock) -> bool:
	return clock.season == SUMMER and clock.dripping > 0.0


## How much more of their growth the mushrooms make in `delta` seconds of it (SHROOMS over the whole of a steam).
static func grows(clock, delta: float) -> float:
	return strength(clock) * delta / clock.DRIPS_ON * SHROOMS


## How much there is (strength) at world point `p` of `world`.
static func at(clock, world, p: Vector3) -> float:
	var s := strength(clock)
	if s > 0.0 and Biomes.sandstorms(world.biome_at(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))):
		return 0.0
	return s


## The share of its usual distance from which an animal notices a person at `p`.
static func hides(clock, world, p: Vector3) -> float:
	return lerpf(1.0, HIDES, at(clock, world, p)) if clock != null else 1.0
