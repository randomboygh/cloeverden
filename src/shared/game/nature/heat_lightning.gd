extends RefCounted
## Heat lightning (decision 323, item 8): a thunderstorm still far off lights the land from the side it will come from, with
## no thunder. Worked out of the clock alone (the weather it rolled ahead, `storm_in`, and the front on its way), so the
## server and every client agree and nothing of it is kept or sent.

const RainFront := preload("res://src/shared/game/nature/rain_front.gd")

## How many days before the storm the first flashes are seen (four minutes at the game's own pace).
const FORE := 0.1
## How far off the front still flashes without a sound, world units; nearer it is the storm's own lightning.
const SILENT := 24.0
## How near a storm not yet begun may seem, of 1: the rest is for its front on the way.
const FAR := 0.7
## While it plays (the user's picks 2026-12-26): how many times as fast the crops on wet ground grow (by the old folk sign it
## ripens the grain), and how many times as often a fish comes to a float.
const RIPENS := 3.0
const LURE := 1.2


static func _lightning(clock, weather: int) -> bool:
	return weather >= 0 and float(clock.WEATHERS[weather].get("lightning", 0.0)) > 0.0


## Whether the thunderstorm of the clock's weather has not yet come to point `p`: its front is on the way there.
static func waits(clock, p: Vector3) -> bool:
	return RainFront.on(clock) and _lightning(clock, clock.weather) and RainFront.ahead(clock, p) > SILENT


## Whether heat lightning plays anywhere in the world now: a thunderstorm comes soon, or its front has reached nobody yet.
static func plays(clock) -> bool:
	if clock.season == clock.WINTER:
		return false
	if _lightning(clock, clock.weather):
		return RainFront.waits(clock)
	return clock.storm_in >= 0.0 and clock.storm_in <= FORE and _lightning(clock, clock.storm_kind)


## How many times as often as at other times a fish comes to a float at `p` (Fishing).
static func lure(clock, p: Vector3) -> float:
	return LURE if clock != null and near(clock, p) > 0.0 else 1.0


## How near the thunderstorm coming to point `p` is, 0 (none, or it is here) .. 1 (its front is about to come).
static func near(clock, p: Vector3) -> float:
	if clock.season == clock.WINTER:
		return 0.0
	if _lightning(clock, clock.weather):
		return lerpf(1.0, FAR, clampf(RainFront.ahead(clock, p) / RainFront.APART, 0.0, 1.0)) if waits(clock, p) else 0.0
	return lerpf(FAR, 0.05, clock.storm_in / FORE) if plays(clock) else 0.0


## The way over the ground (x east, z south) to where the storm comes from: against the wind.
static func side(clock) -> Vector2:
	return -(Vector2.from_angle(clock.front_way) if RainFront.on(clock) else clock.wind_dir())
