extends RefCounted
## The small rainbow in the spray of a waterfall on a sunny day (backlog 2я item 15), and what it does (the user's pick of
## 2026-12-26, both): one who stays by it STAY seconds grows calm as from a tea (Vitals.calm: sleep rests faster), and fish
## come to a float near it LURE times as often (Fishing). When there is one follows from the clock alone (`strength`), where
## from the water (Falls), so nothing of it is saved or sent; the client draws it by the same rule (FallBow). A step of the
## session (Session.step_players).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Falls := preload("res://src/shared/world/falls.gd")

const CELL := WorldData.CELL
## None from clouds this thick on (all of it under x), and what is left of it at noon.
const CLOUDS := Vector2(0.35, 0.6)
const NOON := 0.6
## From this strong on it is seen well enough to do anything.
const SEEN := 0.3
## How near (cells) one must be to the falling water, how long (seconds), and the calm it gives (seconds).
const BY := 8
const STAY := 10.0
const CALM := 180.0
## How many times as often a fish comes to a float by it.
const LURE := 1.15
## How often the water round a player is looked at, in seconds.
const LOOK := 2.0

## How long each player has been by a rainbow, in seconds.
var _stayed := {}
var _wait := 0.0


## How strong a waterfall's rainbow is at the time and in the weather of `clock`, 0..1.
static func strength(clock) -> float:
	var h := -cos(clock.sun_time() * TAU)
	if h <= 0.0 or clock.ice() > 0.0:
		return 0.0
	return smoothstep(0.03, 0.15, h) * lerpf(1.0, NOON, smoothstep(0.4, 1.0, h)) * smoothstep(CLOUDS.y, CLOUDS.x, clock.clouds) \
		* clampf(1.0 - (clock.rain + clock.hail + clock.snowing) * 4.0, 0.0, 1.0) * clampf(1.0 - clock.fog * 1.5, 0.0, 1.0) \
		* smoothstep(0.93, 0.6, clock.eclipse)


## Whether water falls within BY cells of world point `at`.
static func by_fall(world, at: Vector3) -> bool:
	return not Falls.near(world, Vector3i((at / CELL).floor()), BY).is_empty()


## How many times as often as elsewhere a fish comes to `line` (Fishing.Line) cast in `world`: whether its float lies by a
## fall is looked at once.
static func lure(line, world, clock) -> float:
	if clock == null or strength(clock) < SEEN:
		return 1.0
	if line.by_fall < 0:
		line.by_fall = 1 if by_fall(world, line.at) else 0
	return LURE if line.by_fall == 1 else 1.0


## The players by a rainbow for `delta` seconds, looked at every LOOK.
func step(delta: float, players: Array, world, clock) -> void:
	_wait += delta
	if _wait < LOOK:
		return
	var gone := _wait
	_wait = 0.0
	var seen := strength(clock) >= SEEN
	var now := {}
	if seen:
		for who in players:
			if who.is_dead() or not by_fall(world, who.position):
				continue
			now[who] = _stayed.get(who, 0.0) + gone
			if now[who] >= STAY and who.vitals.calm < CALM:
				if who.vitals.calm <= 0.0:
					who.say("[rainbow_calms]")
				who.vitals.calm_down(CALM - who.vitals.calm)
				who.sources["calm"] = ""
	_stayed = now
