extends "res://src/shared/game/clock.gd"
## The client's copy of the clock (Clock), fed by the server's snapshots
## (Protocol.CLOCK; Mirror) a few times a second: the time, the season, the weather and
## what it leaves on the ground, for the sky, the sounds and the interface, which read
## it as they read the clock. Between the snapshots it runs the time of day itself
## (advance), at the speed the snapshot gave, so the sun moves every frame; the
## weather's strengths move only with the snapshots (a few times a second is smooth
## enough: they change over minutes); a server's world it is given (`world`) learns from
## them how far its water froze (Clock.freeze_water). It decides nothing: the seasons turn and the
## weather changes on the server, and the playtest page writes there.
## The weather is the world's one (Clock.step); where this player stands in a desert
## (Biomes.sandstorms) the copy shows the desert's own instead (Clock.felt): no rain,
## snow or fog, a sand storm for a heavy one, blended over DRY_BLEND seconds at its edge.

## Seconds the weather takes to turn into a desert's or back at its edge, and how often
## the biome under the player is looked at.
const DRY_BLEND := 5.0
const BIOME_EVERY := 1.0
## The fields the desert changes, as the server's snapshot brought them.
const FELT: Array[StringName] = [&"weather", &"rain", &"snowing", &"hail", &"sand", &"fog", &"fog_depth", &"haze",
	&"storm_wind", &"clouds"]

## False until the first snapshot: the season it brings is the world's, not a new one,
## so it is taken without season_changed.
var _synced := false
## The biome under this player (music, the desert's weather), -1 not known yet.
var biome := -1
var _biome_clock := 0.0
## How far the weather shown is the desert's, 0..1, and the world's values of FELT.
var _dry := 0.0
var _world := {}


## Whether the server's first snapshot came: till then the time is the clock's own start, not the world's (the shaders'
## warm-up builds the night's mixes ahead then, ShaderWarmup.night_near).
func synced() -> bool:
	return _synced


## Takes the server's snapshot; the first one sets the season quietly.
func from_snapshot(a: Array) -> bool:
	if _synced:
		if not super(a):
			return false
		_freeze()
		_keep_world()
		return true
	var at := SNAPSHOT.find(&"season")
	if at >= 0 and a.size() == SNAPSHOT.size() and (a[at] is int or a[at] is float):
		season = int(a[at])
	if not super(a):
		return false
	_synced = true
	_freeze()
	_keep_world()
	return true


## A world of a server (`world`, set only when joining one: a world of this device is the
## server's own, which its clock freezes) learns how far its water froze from the snow.
func _freeze() -> void:
	if world != null:
		freeze_water()


## Runs the time of day for `delta` seconds since the last frame; the day turns, the
## season waits for the server. The weather shown follows the biome under world point
## `at` (the player's place; INF: not known).
func advance(delta: float, at := Vector3.INF) -> void:
	_feel(delta, at)
	if real_time:
		return
	time_of_day += days(delta)
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1


## The world's values of FELT the snapshot just brought; shown as they are or blended
## into the desert's.
func _keep_world() -> void:
	for f in FELT:
		_world[f] = get(f)
	_show()


## Looks at the biome under `at` now and then and moves the blend towards the desert's
## weather or away from it.
func _feel(delta: float, at: Vector3) -> void:
	if at != Vector3.INF and gen != null:
		_biome_clock -= delta
		if _biome_clock <= 0.0:
			_biome_clock = BIOME_EVERY
			biome = gen.biome_of(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	if _world.is_empty():
		return
	var to := 1.0 if WEATHERS[_world.weather].has("desert") and Biomes.sandstorms(biome) else 0.0
	if to == _dry:
		return
	_dry = move_toward(_dry, to, delta / DRY_BLEND)
	_show()


## Sets the fields of FELT: the world's, blended by `_dry` into what a desert feels
## (Clock.felt, dry_sand, dry_wind).
func _show() -> void:
	for f in FELT:
		set(f, _world[f])
	if _dry <= 0.0:
		return
	var sand_now := dry_sand()
	var wind_now := dry_wind()
	var own: Dictionary = WEATHERS[desert_index()]
	if _dry >= 0.5:
		weather = desert_index()
	rain = lerpf(rain, 0.0, _dry)
	snowing = lerpf(snowing, 0.0, _dry)
	hail = lerpf(hail, 0.0, _dry)
	fog = lerpf(fog, 0.0, _dry)
	sand = lerpf(sand, sand_now, _dry)
	haze = lerpf(haze, own.get("haze", 0.0) * sand_now, _dry)
	storm_wind = lerpf(storm_wind, wind_now, _dry)
	clouds = lerpf(clouds, own.clouds, _dry)


## A copy does not run the weather: the server's snapshots bring it.
func step(_delta: float, _at := Vector3.INF) -> void:
	pass
