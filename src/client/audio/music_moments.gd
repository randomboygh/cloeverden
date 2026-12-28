extends RefCounted
## The moments the music watches for (the first part of music.gd, which plays the pieces):
## an evening by a fire, a clear night under the stars, the northern lights, a rainbow,
## the first snow of a winter, the sky clearing after a storm, rain heard from indoors,
## a cave, coming home after a long time away, the first morning of a season, a summit,
## a boat, fishing, friends near, falling asleep; dawn, sunset, a new kind of land; and
## at «often» also skating, swimming, a long way on foot, a beach, a wood, and work in
## the build or the farming mode. A theme's `tier` (music.yaml) is the setting «How often»
## from which its moment plays, its `rest` the minutes before it comes again (times
## RESTS by the setting); between any two pieces lies at least QUIET. Music by itself, with
## no moment, comes only after a long gap, as long as the setting asks.

const Clock := preload("res://src/shared/game/nature/clock.gd")
const Content := preload("res://src/shared/content/content.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Choices := preload("res://src/client/common/choices.gd")

## Minutes of silence at least between two pieces of music by itself, by the setting
## (rarely, sometimes, often), and the chance a minute of such a piece after that.
const GAPS := Choices.MUSIC_GAPS
const BY_ITSELF := 0.08
## A moment's rest (its theme's `rest`) times this, by the setting.
const RESTS := [1.5, 1.0, 0.7]
## Seconds of silence at least between any two pieces.
const QUIET := 90.0
## The seasons' themes, by Clock's season.
const SEASONS := ["spring", "summer", "autumn", "winter"]
## A lit fire this near (world units) at night, for this many seconds, is an evening by
## the fire; walking twice as far lets its piece go.
const FIRE_NEAR := 5.0
const FIRE_TIME := 8.0
## Seconds standing still under a clear night sky, on a summit, on a beach; afloat in a boat.
const STARS_TIME := 60.0
const SUMMIT_TIME := 20.0
const SHORE_TIME := 30.0
const BOAT_TIME := 30.0
## Seconds away from one's own land before coming back is coming home.
const AWAY_TIME := 600.0
## Seconds of a calm sky after a storm before its piece.
const CALM_TIME := 20.0
## The northern lights this strong (Sky.aurora_land) at night for this many seconds; a
## rainbow this strong (AirEffects.rainbow).
const AURORA_LEVEL := 0.5
const AURORA_TIME := 15.0
const RAINBOW_LEVEL := 0.4
## Rain this heavy heard indoors (not in a cave) for this many seconds.
const RAIN_LEVEL := 0.4
const RAIN_TIME := 30.0
## Another player within this many world units for this many seconds is friends near.
const FRIEND_NEAR := 8.0
const FRIEND_TIME := 60.0
## Seconds of a fishing line in the water, skating on ice, swimming, the build or the
## farming mode working by itself.
const FISH_TIME := 20.0
const SKATE_TIME := 15.0
const SWIM_TIME := 20.0
const WORK_TIME := 40.0
## Seconds on foot on the way (a pause of PAUSE_TIME or more starts it anew), and of
## them in a wood (a biome whose tree chance is WOOD_TREES or more).
const ROAD_TIME := 180.0
const WOOD_TIME := 90.0
const PAUSE_TIME := 10.0
const WOOD_TREES := 0.1
## The sun's time (Clock.sun_time) at which an evening is a sunset.
const DUSK := 0.72
## A summit: at least this many cells over the sea, and the land round it at RING cells
## lower by DROP.
const SUMMIT_OVER_SEA := 8
const RING := 10
const DROP := 4

var game
var rng := RandomNumberGenerator.new()
## Seconds of play since the last piece ended (it starts as if a gap had passed, less a
## minute, so the first dawn or new land is heard).
var _since := 0.0
var _time := 0.0
## When the piece playing ends (-1 none).
var _end := -1.0
## The theme playing ("" none) and when each moment was last heard (_time).
var mood := ""
var _heard := {}
var _themes := {}
var _last_time_of_day := -1.0
var _biomes := {}
var _menu_heard := false
## What is watched for the moments: seconds by a fire, standing still, afloat, away
## from home, of a calm after a storm, of the northern lights, of rain heard indoors, with
## friends near, fishing, skating, swimming, at work, on the way and in a wood, paused;
## where the player stood; the last health.
var _by_fire := 0.0
var _still := 0.0
var _still_at := Vector3.INF
var _afloat := 0.0
var _away := 0.0
var _storm := false
var _calm := 0.0
var _aurora := 0.0
var _rain_in := 0.0
var _friends := 0.0
var _fishing := 0.0
var _skating := 0.0
var _swimming := 0.0
var _working := 0.0
var _on_way := 0.0
var _in_wood := 0.0
var _paused := 0.0
var _last_at := Vector3.INF
var _rainbow_seen := false
var _snow_done := true
var _season := -1
var _asleep := false
var _health := -1.0


## Whether a piece is playing.
func playing() -> bool:
	return _end >= 0.0


## The theme of a piece due now, or "": watches the moments every look, and gives the
## first due of them (the main menu's apart).
func _occasion(delta: float) -> String:
	var clock = game.clock
	var menu = game.menu
	if menu != null and menu.is_open and not game.hud.pause_open():
		if not _menu_heard and not playing():
			_menu_heard = true
			return "day" if clock.daylight() > 0.4 else "night"
		return ""
	var player = game.player
	var p: Vector3 = player.position
	var daylight: float = clock.daylight()
	var indoor: bool = game.chunks.indoor
	# Standing still: within a step of where the player stood.
	if _still_at.is_finite() and p.distance_to(_still_at) < 0.5:
		_still += delta
	else:
		_still = 0.0
		_still_at = p
	# On foot on the way, and in a wood: a short pause does not break the way.
	var moved := _last_at.is_finite() and p.distance_to(_last_at) > 0.05
	_last_at = p
	var on_foot: bool = player.riding == "" and not player.swimming()
	if moved and on_foot:
		_paused = 0.0
		_on_way += delta
		var biome_now: int = clock.biome
		_in_wood = _in_wood + delta if biome_now >= 0 and Biomes.tree_chance(biome_now) >= WOOD_TREES else 0.0
	else:
		_paused += delta
		if _paused >= PAUSE_TIME:
			_on_way = 0.0
			_in_wood = 0.0
	var sun: float = clock.sun_time()
	var dawn: bool = _last_time_of_day >= 0.0 and _last_time_of_day < 0.24 and sun >= 0.24
	var dusk: bool = _last_time_of_day >= 0.0 and _last_time_of_day < DUSK and sun >= DUSK
	_last_time_of_day = sun
	var biome: int = clock.biome
	var new_place := biome >= 0 and not _biomes.has(biome)
	if biome >= 0:
		_biomes[biome] = true
	var fire := _fire_near(FIRE_NEAR)
	_by_fire = _by_fire + delta if fire and daylight < 0.3 else 0.0
	_afloat = _afloat + delta if player.riding != "" else 0.0
	var home := _at_home()
	var came_home: bool = home and _away >= AWAY_TIME
	_away = 0.0 if home else _away + delta
	# A storm, then the sky clearing.
	if clock.rain > 0.6 or clock.hail > 0.2 or clock.storm_wind > 1.2:
		_storm = true
		_calm = 0.0
	elif _storm and clock.rain < 0.05 and clock.hail <= 0.0 and clock.storm_wind < 0.8:
		_calm += delta
	var after_storm := _storm and _calm >= CALM_TIME
	if after_storm:
		_storm = false
	# The first snow of a winter: a winter the game started in has had it.
	var winter: bool = clock.season == Clock.WINTER
	if not winter:
		_snow_done = false
	var first_snow: bool = winter and not _snow_done and clock.snowing > 0.2
	if first_snow:
		_snow_done = true
	if _season < 0:
		_season = clock.season
		_snow_done = winter
	var new_season: bool = dawn and clock.season != _season
	if dawn:
		_season = clock.season
	var fell_asleep: bool = player.asleep and not _asleep
	_asleep = player.asleep
	_aurora = _aurora + delta if _aurora_level() >= AURORA_LEVEL and daylight < 0.2 and not indoor else 0.0
	# A rainbow is a moment once each time one shows.
	var bow := _rainbow_level() >= RAINBOW_LEVEL
	var new_rainbow := bow and not _rainbow_seen
	_rainbow_seen = bow
	_rain_in = _rain_in + delta if indoor and clock.rain >= RAIN_LEVEL and not _in_cave() else 0.0
	_friends = _friends + delta if _friend_near(FRIEND_NEAR) else 0.0
	_fishing = _fishing + delta if game.character != null and game.character.line_cast() else 0.0
	_skating = _skating + delta if _skates() else 0.0
	_swimming = _swimming + delta if player.swimming() else 0.0
	_working = _working + delta if _at_work() else 0.0
	if playing() or _since < QUIET:
		return ""
	if fell_asleep and _due("sleep"):
		return "sleep"
	if _by_fire >= FIRE_TIME and _due("fire"):
		return "fire"
	if _aurora >= AURORA_TIME and _due("aurora"):
		return "aurora"
	if _in_cave() and _due("cave"):
		return "cave"
	if _afloat >= BOAT_TIME and _due("boat"):
		return "boat"
	if _still >= SUMMIT_TIME and daylight > 0.3 and not indoor and _due("summit") and _summit():
		return "summit"
	if came_home and _due("home"):
		return "home"
	if after_storm and _due("after_storm"):
		return "after_storm"
	if new_rainbow and _due("rainbow"):
		return "rainbow"
	if first_snow and _due("first_snow"):
		return "first_snow"
	if new_season:
		var season: String = SEASONS[clampi(clock.season, 0, SEASONS.size() - 1)]
		if _due(season):
			return season
	if _rain_in >= RAIN_TIME and _due("rain"):
		return "rain"
	if _friends >= FRIEND_TIME and _due("together"):
		return "together"
	if _fishing >= FISH_TIME and _due("fishing"):
		return "fishing"
	if dawn and _since >= _gap() and _due("dawn"):
		return "dawn"
	if dusk and _since >= _gap() and not indoor and _due("sunset"):
		return "sunset"
	# The land the game starts in is not new.
	if new_place and _biomes.size() > 1 and _since >= _gap() and _due("place"):
		return "place"
	if _still >= STARS_TIME and daylight < 0.15 and _clear_sky() and not indoor and not fire and _due("stars"):
		return "stars"
	if _skating >= SKATE_TIME and _due("skate"):
		return "skate"
	if _swimming >= SWIM_TIME and _due("swim"):
		return "swim"
	if _working >= WORK_TIME and _due("work"):
		return "work"
	if _still >= SHORE_TIME and daylight > 0.3 and _on_beach() and _due("shore"):
		return "shore"
	if _in_wood >= WOOD_TIME and _due("forest"):
		return "forest"
	if _on_way >= ROAD_TIME and _due("road"):
		return "road"
	if _since >= _gap() and rng.randf() < BY_ITSELF * delta / 60.0:
		return "day" if daylight > 0.4 else "night"
	return ""


## Whether the moment of the piece `id` playing still lasts.
func _lasts(id: String) -> bool:
	match id:
		"fire":
			return _fire_near(FIRE_NEAR * 2.0)
		"cave":
			return _in_cave()
		"boat":
			return game.player.riding != ""
		"sleep":
			return game.player.asleep
		"summit":
			var p: Vector3 = game.player.position
			return _still_at.is_finite() and p.distance_to(_still_at) < 6.0
		"rain":
			return game.chunks.indoor
		"together":
			return _friend_near(FRIEND_NEAR * 2.0)
		"skate":
			return _skates()
		"swim":
			return game.player.swimming()
	return true


## Whether the moment `id` plays at this setting (its theme's tier) and rested long
## enough since it was last heard.
func _due(id: String) -> bool:
	if not _themes.has(id):
		return false
	var often := _often()
	if int(_themes[id].get("tier", 1)) > often:
		return false
	return _rested(id)


## Whether a moment's piece rested long enough since it was last heard.
func _rested(id: String) -> bool:
	var rest: float = float(_themes[id].get("rest", 0.0)) if _themes.has(id) else 0.0
	return not _heard.has(id) or _time - _heard[id] >= rest * RESTS[_often()] * 60.0


## The setting «How often»: 0 rarely, 1 sometimes, 2 often.
func _often() -> int:
	var settings = game.get("settings")
	return clampi(settings.value("music_often"), 0, GAPS.size() - 1) if settings != null else 1


## The gap of silence before music by itself, seconds.
func _gap() -> float:
	return GAPS[_often()] * 60.0


## The player was hurt since the last look (watched at every look, playing or not).
func _hurt() -> bool:
	if game.character == null:
		return false
	var vitals = game.character.vitals
	var h: float = vitals.health
	var hurt := _health >= 0.0 and h < _health - 0.01
	_health = h
	return hurt


## A lit fire within `near` world units: Nature found it on the same tick, just before.
func _fire_near(near: float) -> bool:
	return game.sound.fire_distance() <= near


## The sky is clear: no rain, snow or fog, few clouds.
func _clear_sky() -> bool:
	var c = game.clock
	return c.clouds < 0.5 and c.rain < 0.1 and c.snowing < 0.1 and c.fog < 0.3


## How strong the northern lights over the player are (0 none).
func _aurora_level() -> float:
	return game.sky.aurora_land if game.sky != null else 0.0


## How strong the rainbow on the screen is (0 none).
func _rainbow_level() -> float:
	var fx = game.effects
	return fx.air.rainbow if fx != null and fx.air != null else 0.0


## Another player within `near` world units.
func _friend_near(near: float) -> bool:
	var others = game.others
	if others == null:
		return false
	var p: Vector3 = game.player.position
	for id in others.people:
		var f = others.people[id].figure
		if f != null and f.position.distance_to(p) <= near:
			return true
	return false


## The player skates on ice.
func _skates() -> bool:
	return game.player.skating()


## The build or the farming mode works by itself.
func _at_work() -> bool:
	return game.build != null and game.build.auto or game.farm != null and game.farm.auto


## The player stands on a beach (the terrain the generator makes by the sea).
func _on_beach() -> bool:
	var b: int = game.clock.biome
	return b >= 0 and Biomes.where(b) == "beach"


## The player stands on their own or their team's land.
func _at_home() -> bool:
	var land = game.land
	if land == null:
		return false
	var claim: Dictionary = land.here()
	return not claim.is_empty() and land.own(claim)


## The player is in a cave: the first roof over their head is natural ground.
func _in_cave() -> bool:
	if not game.chunks.indoor:
		return false
	var world = game.world
	var p: Vector3 = game.player.position
	var x := floori(p.x / WorldData.CELL)
	var z := floori(p.z / WorldData.CELL)
	for y in range(game.player.level() + 2, world.size_y):
		if Mat.is_roof(world.get_cell(x, y, z)):
			return world.is_natural(x, y, z)
	return false


## The player stands on a summit: high over the sea, the land round them well below.
func _summit() -> bool:
	var world = game.world
	var level: int = game.player.level()
	if level < world.sea_level + SUMMIT_OVER_SEA:
		return false
	var p: Vector3 = game.player.position
	var x := floori(p.x / WorldData.CELL)
	var z := floori(p.z / WorldData.CELL)
	for i in 8:
		var a := TAU * i / 8.0
		var top: int = world.surface_y(x + roundi(cos(a) * RING), z + roundi(sin(a) * RING))
		if top > level - DROP:
			return false
	return true
