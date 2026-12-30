extends RefCounted
## The world's time and weather: the time of day, days and seasons, the phases of the
## moon, and the weather that comes by the season and the land (deserts have sand
## storms), with how hard it rains, snows, hails and blows now, the snow lying on the
## ground and how wet it is; water freezes under deep snow. The wind blows from a side
## that turns with each change of weather, and in autumn it strips the leaves off the
## trees. The client draws all this (Sky: the light, the colour grade, the clouds and
## the shaders' tints).

const Biomes := preload("res://src/shared/content/biomes.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Calendar := preload("res://src/shared/game/nature/calendar.gd")
const Choices := preload("res://src/shared/game/player/choices.gd")

const DAY_LENGTH := 240.0
## Seconds in a day of the real world, the day's length when the clock follows it.
const REAL_DAY := 86400.0
## Days in a season by default (the user's pick, 2026-11-07: two weeks; a crop ripens
## within one); a world's own is season_days («Длина сезона», 2026-12-04).
const DAYS_PER_SEASON := 14.0
## Snow falling harder than this lies on the ground (`snow`).
const SNOW_FALLS := 0.15
## Hail harder than HAIL_FALLS gathers on the ground (`hail_lies`), all of it in HAIL_LIES seconds of the hardest, and
## melts in HAIL_MELTS seconds after it (the user's pick, 2026-12-26: about a minute).
const HAIL_FALLS := 0.3
const HAIL_LIES := 25.0
const HAIL_MELTS := 60.0
## How fast falling snow covers the ground: `snow` a day grows by this times the snowfall
## squared, so a snowfall (0.6) whitens the ground (about 0.6, see snow_cover in
## common.gdshaderinc) in a quarter of a day and a blizzard (1.0) in about a tenth.
const SNOW_LAYS := 6.7
## How fast lying snow melts out of winter, `snow` a game day: a full cover is gone in a
## day, and the ice goes with it (ice) over about half a day from the shore's thin rim
## inwards, not in seconds of real time (2026-12-03 audit SIM-108).
const SNOW_MELT := 1.0
const SEASONS := ["[spring]", "[summer]", "[autumn]", "[winter]"]
const SEASON_IDS := Choices.SEASON_IDS
const SPRING := 0
const AUTUMN := 2
const WINTER := 3
## The last days of autumn, before winter's frosts take the unripe crops (frost_soon): the
## players are told to bring the harvest in (ActionsFarm.warn_frost) and hoarfrost whitens the
## mornings (Sky.hoarfrost_target).
const FROST_WARN_DAYS := 2.0
## Days from one full moon to the next. The first night of a world is a bright one.
const MOON_DAYS := 8.0
const MOON_START := 0.75
## The share of the day the sun is up on the shortest day (midwinter, 7 hours: the user's pick,
## 2026-12-27) and on the longest (midsummer, 16 hours); half a day at mid-spring and mid-autumn.
const DAY_SHARE := Vector2(7.0 / 24.0, 16.0 / 24.0)
## The longest day of the calendar (June 21) and of the game's year (mid-summer), as a
## day of the year and as a share of the year from the first day of spring.
const SOLSTICE_DAY := 172
const SOLSTICE_YEAR := 0.375

## Kinds of weather, what each brings and how often it comes in each season (spring,
## summer, autumn, winter). Strengths are 0..1: clouds is the share of the sky under
## clouds, rain and snow how hard it falls (in winter rain and hail fall as snow),
## sand blows in deserts only (`desert`: what a desert feels instead of a weather that
## rains, snows or fogs, see felt; the world's weather never picks sand itself), fog lies on the ground (fog_depth deep, in world units:
## up to the grass, or up to the middle of the trees in a thick one), haze veils
## everything in heavy rain and storms, wind adds to the gusts and lightning strikes now
## and then; with `front` its rain comes over the land as a wall (RainFront).
const WEATHERS := [
	{"id": "clear", "name": "[clear]", "icon": "sun", "clouds": 0.28, "chance": [4, 6, 3, 3]},
	{"id": "cloudy", "name": "[overcast]", "icon": "cloud", "clouds": 0.75, "wind": 0.3, "chance": [3, 2, 3, 3]},
	{"id": "fog", "name": "[fog]", "icon": "fog", "clouds": 0.5, "fog": 0.7, "fog_depth": 1.2, "chance": [2, 0.5, 3, 1], "desert": "clear"},
	{"id": "dense_fog", "name": "[thick_fog]", "icon": "fog", "clouds": 0.6, "fog": 0.95, "fog_depth": 5.0, "chance": [0.25, 0.05, 0.5, 0.15], "desert": "clear"},
	{"id": "rain", "name": "[rain]", "icon": "rain", "clouds": 0.8, "rain": 0.5, "wind": 0.8, "chance": [3, 2, 3, 0], "desert": "cloudy"},
	{"id": "downpour", "warn": true, "name": "[downpour]", "icon": "rain", "clouds": 0.95, "rain": 1.0, "wind": 1.2, "haze": 0.3, "front": true, "chance": [1, 1, 1.5, 0], "desert": "sandstorm"},
	{"id": "storm", "warn": true, "name": "[thunderstorm]", "icon": "storm", "clouds": 0.95, "rain": 0.9, "wind": 1.8, "haze": 0.2, "lightning": 1.0, "front": true, "chance": [1, 1.5, 0.5, 0], "desert": "sandstorm"},
	{"id": "hail", "warn": true, "name": "[hail]", "icon": "hail", "clouds": 0.85, "rain": 0.3, "hail": 1.0, "wind": 1.0, "chance": [0.5, 0.5, 0.3, 0], "desert": "sandstorm"},
	{"id": "snow", "name": "[snowfall]", "icon": "snow", "clouds": 0.8, "snow": 0.6, "wind": 0.4, "chance": [0, 0, 0, 4], "desert": "cloudy"},
	{"id": "blizzard", "warn": true, "name": "[blizzard]", "icon": "snow", "clouds": 0.95, "snow": 1.0, "wind": 2.5, "haze": 0.55, "chance": [0, 0, 0, 1.5], "desert": "sandstorm"},
	{"id": "sandstorm", "name": "[sandstorm]", "icon": "sand", "clouds": 0.4, "sand": 1.0, "wind": 2.5, "haze": 0.5, "chance": [0, 0, 0, 0]},
	# Added later, so last: a weather's index is what saves and the server keep.
	{"id": "partly_cloudy", "name": "[partly_cloudy]", "icon": "sun_cloud", "clouds": 0.5, "wind": 0.15, "chance": [3, 3, 3, 2]},
	{"id": "drizzle", "name": "[drizzle]", "icon": "drizzle", "clouds": 0.85, "rain": 0.15, "fog": 0.3, "fog_depth": 0.8, "wind": 0.3, "chance": [2, 1, 2.5, 0], "desert": "partly_cloudy"},
	# A dry thunderstorm of the summer heat: lightning and wind, hardly any rain, so a tree
	# it strikes may set the woods alight (Wildfire).
	{"id": "dry_storm", "warn": true, "name": "[dry_thunderstorm]", "icon": "storm", "clouds": 0.8, "rain": 0.04, "wind": 1.3, "haze": 0.15, "lightning": 1.0, "chance": [0.15, 0.6, 0.2, 0], "desert": "sandstorm"},
	# A windy frost under a clear sky: no snow falls, the lying one runs along the ground (blown_snow);
	# the air over it stays clear (`clear_air`: the storm does not blur the picture, Sky.storm_blur).
	{"id": "ground_blizzard", "name": "[ground_blizzard]", "icon": "wind", "clouds": 0.25, "wind": 1.4, "clear_air": true, "chance": [0, 0, 0, 1.5]},
	# Hardly any wind, few flakes: it whitens the ground four times slower than a snowfall.
	{"id": "light_snow", "name": "[light_snow]", "icon": "snow", "clouds": 0.7, "snow": 0.3, "wind": 0.12, "chance": [0, 0, 0, 3], "desert": "cloudy"},
]
const CLEAR := Choices.CLEAR
const RAIN := Choices.RAIN
const SANDSTORM := 10
## Mornings of each kind of fog, by the season (spring, summer, autumn, winter): shares
## of none, a light one in the low places and over water, a thick one (up to the middle
## of the trees, so rare). Still air and a wet ground make it likelier (see morning_fog).
const MORNING_FOG := [[0.43, 0.5, 0.07], [0.54, 0.42, 0.04], [0.33, 0.55, 0.12], [0.64, 0.32, 0.04]]
## How thick and how deep (world units) each kind of morning fog is.
const MORNING_FOG_LOOK := [Vector2.ZERO, Vector2(0.55, 0.7), Vector2(0.9, 4.8)]
## Puddles fill this share a second in a downpour (less in a light rain), and dry out
## over this many days of the game, sooner in the summer sun, slower in the cold.
const PUDDLE_FILL := 0.04
const PUDDLE_DAYS := 0.3
const SOAKS := 12.0
const DRIPS_ON := 140.0
## Mushrooms that come up after rain (Plants `after_rain`, a puffball): rain soaks the
## ground for SOAK_DAYS; once it stops they grow on the soaked ground, all of them in
## SHROOM_GROW days, and wither over SHROOM_FADE days once it has dried.
const SOAK_DAYS := 2.0
const SHROOM_GROW := 0.5
const SHROOM_FADE := 1.5
## Each place comes up this much later than the soonest (by shroom_place), and a plant
## shows from this share of its size (smaller ones are not there yet).
const SHROOM_SPREAD := 0.7
const SHROOM_FIRST := 0.15
## Autumn's mushrooms (Plants `autumn`: honey fungus, porcini) come up in a wave: from the
## first day of autumn the wave rises over AUTUMN_UP of the season, place by place as the
## mushrooms after rain do (shroom_size), stands, and goes over its last AUTUMN_DOWN.
const AUTUMN_UP := 0.3
const AUTUMN_DOWN := 0.2
## How long one weather lasts, in days of the game.
const WEATHER_DAYS := Vector2(0.15, 0.5)
## The weathers to come are rolled this many days ahead (`ahead`), so a weather vane and
## the signs of nature can tell what is coming (ideas queue 2в, item 5).
const FORECAST_DAYS := 1.0
## A weather vane warns of a weather marked `warn` (a downpour, a thunderstorm, hail, a
## blizzard) at most this many days before it comes (`storm_in`).
const WARN_DAYS := 0.5
## Nature shows the signs of rain (smoke lying low, birds flying low) at most this many
## days before a weather that rains or snows this hard comes (`rain_in`).
const SIGN_DAYS := 0.25
const SIGN_RAIN := 0.3
## The wind mostly blows east (angle 0, x east, y south): a new weather turns it by a
## random angle about that, this spread (radians), and it turns towards it this fast
## (radians a second).
const WIND_SPREAD := 0.9
const WIND_TURN := 0.05
## In autumn wind above LEAF_WIND strips the leaves: this share of them a day for each
## unit of wind above it (a storm takes about half in a third of a day).
const LEAF_WIND := 0.6
const LEAF_FALL_RATE := 1.4

## The real weather's codes (WMO, as Open-Meteo gives them) and the kind of
## weather each is here; a code left out is the nearest one below it.
const WMO_WEATHER := {
	0: "clear", 2: "partly_cloudy", 3: "cloudy", 45: "fog", 48: "dense_fog", 51: "drizzle",
	61: "rain", 65: "downpour", 66: "rain", 71: "light_snow", 73: "snow", 80: "rain", 82: "downpour", 85: "light_snow", 86: "snow",
	95: "storm", 96: "hail",
}
## Snow falls as a blizzard in a real wind this strong (m/s); a real wind of
## REAL_WIND m/s blows as hard as a wind of 1 here (a blizzard is 2.5).
const REAL_BLIZZARD := 10.0
const REAL_WIND := 8.0

## A new season began (see next_season).
signal season_changed(season: int)

## The world whose water freezes in winter.
var world
## The generator, for the land under the place the weather is felt (see step).
var gen

var time_of_day := 0.3
var day := 1
var time_speed := 1.0
## The seconds of play the world has run in all, whoever was in it (Session.step_players counts them, a long frame as
## little as the hands do): not the game's days, which go at any pace. By it a queue left with its character knows how
## long it was away (AwayWork), and a fire when it was lit and when it went out (Placed.burned).
var ran := 0.0
## The time of day follows the local time of the device (a setting): a day lasts a real
## day, and days, seasons, the moon and the weather pass at that pace, a new day at
## midnight.
var real_time := false
## The season follows the calendar of the device (a setting): spring from March, summer
## from June, autumn from September, winter from December.
var real_season := false
const FREE_AIR := Choices.FREE_AIR
const FREE_WIND_DIR := Choices.FREE_WIND_DIR
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const SummerSteam := preload("res://src/shared/game/nature/summer_steam.gd")

var season := 1
var season_clock := 0.0
## Days a season of this world lasts (the setting «Длина сезона»; a server's Config.season_days).
var season_days := DAYS_PER_SEASON
## How many days out of winter have begun since the world began: nature grows a little on
## each (ActionsNature).
var warm_days := 0
## How many springs have begun since the world began: what was gathered belongs to one
## (WorldData.spring).
var springs := 0
## The rare phenomena that run now (Calendar: the steppe in bloom).
var calendar := Calendar.new()
## Index in WEATHERS of the weather now.
var weather := CLEAR
## The weather changes by itself; the playtest page can pin one.
var weather_auto := true
## The moonlight the playtest page pins (0 new moon .. 1 full moon), -1 for the phase of
## the moon; on the server's clock, so every player sees the same (Sky).
var moon_pin := -1.0
## The eclipse that comes or goes on (Eclipses): the day of the game (now) the moon first touches the sun, -1 for none;
## the days it is over the sun in all, and those of them the sun is covered whole. The clients count how far it is by their own
## clock (eclipse).
var eclipse_at := -1.0
var eclipse_days := 0.1
var eclipse_dark := 0.04
## How much of the sun is held covered (0..1, the benchmark's and the shots'), -1 for what the hour says.
var eclipse_pin := -1.0
## The air the playtest page pins, degrees: the warmest of a clear day, the same everywhere whatever
## the biome and season, cooler at night and in rain, snow and wind (Warmth.air), or FREE_AIR: the air is the world's own. On the
## server's clock, so every player feels and sees the same.
var air_pin := FREE_AIR
## The wind's strength the playtest page pins (the scale of WEATHERS' "wind": 0 calm, 2.5 a
## blizzard), or -1: the weather's own. On the server's clock, so every player sees the same.
var wind_pin := -1.0
## Where the playtest page pins the wind to blow (radians, as wind_angle), or FREE_WIND_DIR.
var wind_dir_pin := FREE_WIND_DIR
## The wind's strength of the real weather (see set_real_weather), or -1: the
## weather's own.
var real_wind := -1.0
## Days of the game until the weather changes.
var weather_left := 0.3
## The weathers to come after this one, in their order: [index in WEATHERS, days it
## lasts], rolled FORECAST_DAYS ahead by the season they come in (see _fill_ahead).
var ahead: Array = []
## Days until the next weather that rains or snows (SIGN_RAIN) and until the next one
## marked `warn`, and that one's index, or -1 when none comes within FORECAST_DAYS or
## the weather does not change by itself (a pin, the real weather). Worked out on the
## world's clock (_forecast) and sent with the snapshots: the vane and the signs read them.
var rain_in := -1.0
var storm_in := -1.0
var storm_kind := -1
## Strengths of the weather now, moving smoothly towards what `weather` brings.
var rain := 0.0
var snowing := 0.0
var hail := 0.0
var sand := 0.0
var fog := 0.0
var fog_depth := 0.0
var haze := 0.0
var storm_wind := 0.0
## Where the wind blows to (radians, 0 east, PI / 2 south), and where it turns to.
var wind_angle := 0.0
var wind_to := 0.0
## Share of the leaves the autumn wind has taken off the trees this year, 0..1 (see
## LEAF_FALL_RATE); spring grows them back.
var leaf_fall := 0.0
## The share of the sky under clouds, moving towards what the weather brings.
var clouds := 0.3
## Snow lying on the ground and how wet it is, 0..1.
var snow := 0.0
var wet := 0.0
## Hail lying on the ground, 0..1 (HAIL_LIES, HAIL_MELTS); none in a land of sand storms (hail_on).
var hail_lies := 0.0
## How much water stands in puddles after rain, 0..1: they fill in rain and dry out
## slowly after it (PUDDLE_DAYS).
var puddles := 0.0
## How much water runs off roofs and tree crowns, 0..1: in full after SOAKS seconds of a downpour, dripping on for
## DRIPS_ON seconds after the rain (RainSplashes draws it; Placed, Character: who and what stands under it).
var dripping := 0.0
## The front of the rain on its way (RainFront): how far it has gone (world units, below 0: none), where along its way it set
## out, which way it goes (radians, as wind_angle), the weather it comes after; and the weather last looked at for one.
var front_gone := -1.0
var front_from := 0.0
var front_way := 0.0
var front_was := CLEAR
var front_seen := -1
## Days the ground stays soaked after the last rain, and how far the mushrooms that come
## up after rain have grown, 0..1 (see SOAK_DAYS, shroom_size).
var soak := 0.0
var shrooms := 0.0
## The kind of the morning fog of each day (index in MORNING_FOG_LOOK) is a roll of
## the day; the playtest page and screenshots can pin one (-1: by the day).
var morning_fog_pin := -1
var rng := Dice.fresh()
## Precipitation of any kind is falling (rain, snow, hail). Setting it is the old
## playtest switch: rain or clear.
var raining: bool:
	get:
		var w: Dictionary = WEATHERS[weather]
		return w.get("rain", 0.0) > 0.0 or w.get("snow", 0.0) > 0.0 or w.get("hail", 0.0) > 0.0
	set(on):
		weather = RAIN if on else CLEAR


## Runs time and the world's weather for `delta` seconds: one weather for the whole
## world by the ordinary climate (SIM-107); a desert feels its own (felt).
func step(delta: float) -> void:
	_pass_time(delta)
	_change_weather(delta)
	look_at_calendar()


## Looks which of the rare phenomena run now (Calendar.step), by the seed of the world.
func look_at_calendar() -> void:
	calendar.step(self, gen.world_seed if gen != null else 0)


## The weather (a record of WEATHERS) felt in biome `b`: in a land of sand storms
## (Biomes.sandstorms) the world's rain, snow and fog turn into the record's `desert`
## (dry weather or a sand storm), elsewhere the world's own.
func felt(b: int) -> Dictionary:
	return WEATHERS[felt_index(b)]


## The hail lying on the ground of biome `b`: none where the world's hail comes as a sand storm.
func hail_on(b: int) -> float:
	return 0.0 if Biomes.sandstorms(b) else hail_lies


## The index in WEATHERS of the weather felt in biome `b` (see felt).
func felt_index(b: int) -> int:
	return desert_index() if dry_in(b) else weather


## The index in WEATHERS of what a desert feels for the world's weather now (its
## `desert`, or the weather itself when it has none).
func desert_index() -> int:
	var to: String = WEATHERS[weather].get("desert", "")
	for i in WEATHERS.size():
		if WEATHERS[i].id == to:
			return i
	return weather


## Whether biome `b` feels its own dry weather now instead of the world's (see felt).
func dry_in(b: int) -> bool:
	return WEATHERS[weather].has("desert") and Biomes.sandstorms(b)


## How hard the sand blows where a desert feels a sand storm for the world's weather
## (see felt), 0..1: as hard as the world's rain, snow or hail falls now for its
## weather's most; 0 when the desert's weather is not a sand storm.
func dry_sand() -> float:
	var w: Dictionary = WEATHERS[weather]
	if w.get("desert", "") != "sandstorm":
		return 0.0
	var most := maxf(w.get("rain", 0.0), maxf(w.get("snow", 0.0), w.get("hail", 0.0)))
	return clampf(maxf(rain, maxf(snowing, hail)) / maxf(most, 0.01), 0.0, 1.0)


## The wind where a desert feels a sand storm (see dry_sand): the world's, or the sand
## storm's own as hard as the sand blows.
func dry_wind() -> float:
	return maxf(storm_wind, WEATHERS[SANDSTORM].wind * dry_sand())


## The weather felt at world point `p` of `world` (see felt): by the biome of its column and by the front of the rain.
func felt_at(world, p: Vector3) -> Dictionary:
	if world == null:
		return WEATHERS[weather]
	var b: int = world.biome_at(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))
	# Before the front of a downpour it is still as it was.
	if front_gone >= 0.0 and not dry_in(b) and RainFront.rain_share(self, p) <= 0.0:
		return WEATHERS[front_was]
	return felt(b)


## The days of the game `delta` seconds of play make.
func days(delta: float) -> float:
	if real_time:
		return delta / REAL_DAY
	return delta * time_speed / DAY_LENGTH


## The local time of the device as a share of its day (0 midnight, 0.5 noon).
static func local_time_of_day() -> float:
	var t := Time.get_time_dict_from_system()
	var frac := fposmod(Time.get_unix_time_from_system(), 1.0)
	return (t.hour * 3600.0 + t.minute * 60.0 + t.second + frac) / REAL_DAY


func _pass_time(delta: float) -> void:
	var d := days(delta)
	if real_time:
		# Forward to the real time: the first step after the switch catches up (past
		# midnight it is a new day), a clock moved back a little waits for it.
		d = fposmod(local_time_of_day() - time_of_day, 1.0)
		if d > 0.99:
			d = 0.0
	time_of_day += d
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1
		if season != WINTER:
			warm_days += 1
	if real_season:
		var s := calendar_season()
		if s != season:
			_begin_season(s)
		return
	season_clock += d
	if season_clock >= season_days:
		next_season()


## The season of the device's date (the north's: winter is December to February).
static func calendar_season() -> int:
	var month: int = Time.get_date_dict_from_system().month
	return (month / 3 + 3) % 4


## How far the season has gone, 0 at its first day .. 1 at its end (by the device's date
## with real_season: a season is three months).
func season_part() -> float:
	if real_season:
		var d := Time.get_date_dict_from_system()
		return clampf((d.month % 3 + (d.day - 1) / 31.0) / 3.0, 0.0, 1.0)
	return clampf(season_clock / season_days, 0.0, 1.0)


## How many days a season lasts (by the device's date with real_season: a quarter of a year of real days).
func season_length() -> float:
	return 365.25 / 4.0 if real_season else season_days


## The days of the game left until the next season begins.
func days_to_season_end() -> float:
	if real_season:
		return (1.0 - season_part()) * season_length()
	return maxf(0.0, season_days - season_clock)


## Whether these are the last FROST_WARN_DAYS days of autumn.
func frost_soon() -> bool:
	return season == AUTUMN and days_to_season_end() <= FROST_WARN_DAYS


## How much of the day's light there is now, 0 at night and 1 by day (dawn and dusk
## between).
func daylight() -> float:
	return clampf(-cos(sun_time() * TAU) * 1.6 + 0.35, 0.0, 1.0) * eclipse_left()


## How much of the sun the moon covers now, 0 (none) .. 1 (all of it: a total eclipse): it goes over the sun from
## eclipse_at on, for eclipse_days, and covers it whole for eclipse_dark in the middle.
var eclipse: float:
	get:
		if eclipse_pin >= 0.0:
			return eclipse_pin
		if eclipse_at < 0.0:
			return 0.0
		var gone := now() - eclipse_at
		if gone <= 0.0 or gone >= eclipse_days:
			return 0.0
		return clampf(minf(gone, eclipse_days - gone) / maxf((eclipse_days - eclipse_dark) * 0.5, 0.0001), 0.0, 1.0)
## What is left of the day's light with the whole sun covered: a deep dusk, not a night.
const ECLIPSE_LIGHT := 0.1
## With so much of the sun covered the fish take it for the dusk (day_part).
const ECLIPSE_DUSK := 0.9


## The share of the day's light an eclipse leaves (eclipse): hardly less at first, the last of it goes at once.
func eclipse_left() -> float:
	return 1.0 if eclipse <= 0.0 else 1.0 - 0.4 * smoothstep(0.15, 0.93, eclipse) - (0.6 - ECLIPSE_LIGHT) * smoothstep(0.93, 1.0, eclipse)


## Whether an eclipse that goes on is past its middle: the light comes back (the birds greet it as the morning's).
func eclipse_passing() -> bool:
	return eclipse_at >= 0.0 and eclipse_pin < 0.0 and eclipse > 0.0 and now() - eclipse_at > eclipse_days * 0.5


## Daylight under which the fireflies come out (fireflies_out).
const FIREFLY_DARK := 0.3


## Whether the fireflies are out now: a night of spring or summer with no rain, snow, blowing sand or storm. The
## client draws them then (Effects), and an empty jar catches them (WorldActions.catch_fireflies).
func fireflies_out() -> bool:
	return daylight() < FIREFLY_DARK and (season == SPRING or season == SPRING + 1) and rain < 0.15 \
		and snowing < 0.15 and sand < 0.3 and storm_wind < 1.5


## Of the winter's nights this share have northern lights, the weakest of them this strong.
const AURORA_NIGHTS := 0.7
const AURORA_LEAST := 0.4


## The number of the night of day `on` at `time` of it, the same from the evening to the next morning.
static func night_of(on: int, time: float) -> int:
	return on + (1 if time > 0.5 else 0)


## How strong the northern lights of night `n` are (0 none), the same on the server and on every client.
static func northern_lights(n: int) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(n * 7919 + 17)
	if r.randf() > AURORA_NIGHTS:
		return 0.0
	return lerpf(AURORA_LEAST, 1.0, r.randf())


## The share of the day the sun is up today: long in summer, short in winter, by the
## season and how far it has gone (or the device's date with real_season).
func day_share() -> float:
	var off: float
	if real_season:
		off = (Time.get_date_dict_from_system().get("yday", SOLSTICE_DAY) - SOLSTICE_DAY) / 365.0
	else:
		off = (season + clampf(season_clock / season_days, 0.0, 1.0)) / 4.0 - SOLSTICE_YEAR
	# Each half of the year goes from the equinox to its own solstice: both equinoxes are half a day.
	var tilt := cos(off * TAU)
	return lerpf(0.5, DAY_SHARE.y if tilt > 0.0 else DAY_SHARE.x, absf(tilt))


## How low the sun of the season goes, 0 from the spring's equinox to the autumn's .. 1 on the shortest day.
func low_sun() -> float:
	return smoothstep(0.0, 1.0, clampf((0.5 - day_share()) / (0.5 - DAY_SHARE.x), 0.0, 1.0))


## The time of day as the sun sees it: the hours of today's daylight stretched or
## squeezed onto 6:00..18:00 and those of the night onto the rest, so the sun rises at
## 0.25 and sets at 0.75 of it in any season, while noon and midnight stay where they
## are. The sky, the light and the daylight run on it.
func sun_time() -> float:
	return sun_time_at(time_of_day)


## The sun's time (sun_time) of today at `time` of the day (0..1).
func sun_time_at(time: float) -> float:
	var half := day_share() * 0.5
	var t := wrapf(time - 0.5, -0.5, 0.5)
	if absf(t) <= half:
		return 0.5 + t * 0.25 / half
	var night := 0.5 - half
	return fposmod(0.5 + signf(t) * (0.25 + (absf(t) - half) * 0.25 / night), 1.0)


## The parts of the day by the sun ("dawn", "day", "dusk", "night"; fish bite by them, Fishing): dawn and dusk are
## DAWN_DUSK of sun time each side of sunrise (0.25) and sunset (0.75).
const DAWN_DUSK := 0.07


## The part of the day (see DAWN_DUSK) now.
func day_part() -> String:
	return "dusk" if eclipse >= ECLIPSE_DUSK else part_at(sun_time())


## The part of the day (see DAWN_DUSK) at sun time `sun`.
static func part_at(sun: float) -> String:
	var t := fposmod(sun, 1.0)
	if absf(t - 0.25) <= DAWN_DUSK:
		return "dawn"
	if absf(t - 0.75) <= DAWN_DUSK:
		return "dusk"
	return "day" if t > 0.25 and t < 0.75 else "night"


## The time of day at which sun_time is `sun` today (screenshots pin the light this way).
func time_at_sun(sun: float) -> float:
	var half := day_share() * 0.5
	var s := wrapf(sun - 0.5, -0.5, 0.5)
	if absf(s) <= 0.25:
		return 0.5 + s * half / 0.25
	return fposmod(0.5 + signf(s) * (half + (absf(s) - 0.25) * (0.5 - half) / 0.25), 1.0)


## The hour (0..24) the sun rises and sets today.
func sunrise() -> float:
	return (0.5 - day_share() * 0.5) * 24.0


func sunset() -> float:
	return (0.5 + day_share() * 0.5) * 24.0


## Moonlight (0..1) on day `t` of the game: full every MOON_DAYS days, dark for a few
## nights around the new moon.
static func moon_phase_light(t: float) -> float:
	var phase := fposmod(t / MOON_DAYS + MOON_START, 1.0)
	return smoothstep(-0.5, 0.7, cos(phase * TAU))


## The time in days of the game since the world began.
func now() -> float:
	return day + time_of_day


## How bright the moon itself is now, 0..1: its phase (moon_phase_light), or as it is pinned (moon_pin).
func moon() -> float:
	return moon_pin if moon_pin >= 0.0 else moon_phase_light(now())


## How much of the sky the clouds cover, 0 (few or none) to 1 (all of it).
func overcast() -> float:
	return clampf((clouds - 0.3) / 0.6, 0.0, 1.0)


## The light a moon as bright as `of` (moon) gives the ground: clouds hide it, snow on the ground gives it back.
func moonlight(of: float) -> float:
	return of * (1.0 - 0.75 * overcast()) * (1.0 + 0.5 * snow)


## How bright the open sky is under a moon as bright as `of`, 0 (a night with no moon) to 1 (a clear day): the picture
## (Sky) is as light as this, and by it the server knows who is seen in the dark (Sight).
func sky_light(of: float) -> float:
	var by_day := daylight()
	return clampf(by_day + 0.45 * moonlight(of) * (1.0 - by_day), 0.0, 1.0) * (1.0 - 0.35 * overcast())


## How much of the sky's light comes down to height `y` (world units), 0..1: less by `step` each level under the surface
## of a sea at `sea_level`, as the shaders darken what lies there (sea_bright in common.gdshaderinc).
static func depth_light(y: float, sea_level: int, step: float) -> float:
	var below := floorf(((sea_level + 1) * WorldData.CELL - y) / WorldData.CELL + 0.01)
	return 1.0 - clampf(below * step, 0.0, 1.0)


## Where the wind blows to, as a unit vector (x east, y south).
func wind_dir() -> Vector2:
	return Vector2(cos(wind_angle), sin(wind_angle))


## The winds (storm_wind) that begin to lift the lying snow and that make it run all over the ground.
const BLOWN_WIND := Vector2(0.9, 1.35)
## The blown snow fills prints and trodden paths as a snowfall this strong does (`snowing`): prints in the snow last
## a third of their time.
const BLOWN_FILLS := 0.4


## How hard the wind drives the lying snow along the ground, 0..1 (the ground blizzard, BlownSnow): in winter, once
## enough of it lies to be lifted.
func blown_snow() -> float:
	if season != WINTER:
		return 0.0
	return smoothstep(BLOWN_WIND.x, BLOWN_WIND.y, storm_wind) * smoothstep(0.25, 0.5, snow)


## How fast snow fills the prints and the trodden paths, as the strength of a snowfall: the falling and the blown one.
func snow_fills() -> float:
	return maxf(snowing, BLOWN_FILLS * blown_snow())


func next_season() -> void:
	_begin_season((season + 1) % 4)


## Begins season `s` (0 spring .. 3 winter, any number wraps) at once: the playtest's pick
## (Cheats). As a season come by itself, a spring has the leaves back and the change is told.
func set_season(s: int) -> void:
	_begin_season(posmod(s, 4))


func _begin_season(s: int) -> void:
	# A season set by hand rolls its weathers to come again; one come by itself had them
	# rolled for it already (_season_in).
	if season_clock < season_days or real_season:
		ahead.clear()
	season = s
	season_clock = 0.0
	if season == SPRING:
		leaf_fall = 0.0
		springs += 1
	season_changed.emit(season)


## The name of the weather's icon: rain and hail fall as snow in winter.
func weather_icon() -> String:
	var name: String = WEATHERS[weather].icon
	if season == WINTER and (name == "rain" or name == "hail" or name == "drizzle"):
		return "snow"
	return name


## Pins the weather (`auto` lets it change by itself again from `index`).
func set_weather(index: int, auto := false) -> void:
	weather = clampi(index, 0, WEATHERS.size() - 1)
	weather_auto = auto
	weather_left = rng.randf_range(WEATHER_DAYS.x, WEATHER_DAYS.y)


## The weather (index in WEATHERS) of a real weather `code` (WMO) in a wind of
## `wind` m/s.
static func weather_of_code(code: int, wind: float) -> int:
	var id := "clear"
	var best := -1
	for c: int in WMO_WEATHER:
		if c <= code and c > best:
			best = c
			id = WMO_WEATHER[c]
	if id in ["snow", "light_snow"] and wind >= REAL_BLIZZARD:
		id = "blizzard"
	return WEATHERS.map(func(w: Dictionary) -> String: return w.id).find(id)


## Pins the weather to the real one: WMO `code`, the wind `wind` m/s blowing from
## `from_deg` (degrees from north, clockwise). clear_real_weather lets it change by
## itself again.
func set_real_weather(code: int, wind: float, from_deg: float) -> void:
	set_weather(weather_of_code(code, wind))
	real_wind = wind / REAL_WIND
	# Blowing to the opposite side: north is -y, east +x.
	var to := deg_to_rad(from_deg + 180.0)
	wind_to = atan2(-cos(to), sin(to))


func clear_real_weather() -> void:
	real_wind = -1.0
	weather_auto = true


## Jumps the weather strengths to what the weather brings (tools, screenshots, the
## benchmark: Cheats «weather_now»).
func settle_weather() -> void:
	front_gone = -1.0
	front_seen = weather
	var w: Dictionary = WEATHERS[weather]
	var winter := season == WINTER
	rain = 0.0 if winter else w.get("rain", 0.0)
	hail = 0.0 if winter else w.get("hail", 0.0)
	snowing = maxf(w.get("snow", 0.0), maxf(w.get("rain", 0.0), w.get("hail", 0.0)) if winter else 0.0)
	sand = w.get("sand", 0.0)
	fog = w.get("fog", 0.0)
	fog_depth = w.get("fog_depth", 0.0)
	haze = w.get("haze", 0.0)
	# The wind the playtest pins or the real weather brings, as step would blow it.
	var gust: float = real_wind if real_wind >= 0.0 else w.get("wind", 0.0)
	storm_wind = wind_pin if wind_pin >= 0.0 else gust
	wind_angle = wind_to
	clouds = w.clouds


## Rolls a weather for season `s`: [index in WEATHERS, days it lasts].
func _roll(s: int) -> Array:
	var total := 0.0
	for w: Dictionary in WEATHERS:
		total += float(w.chance[s])
	var r := rng.randf() * total
	var pick := 0
	for i in WEATHERS.size():
		r -= float(WEATHERS[i].chance[s])
		if r <= 0.0:
			pick = i
			break
	return [pick, rng.randf_range(WEATHER_DAYS.x, WEATHER_DAYS.y)]


## The season `d` days from now (the calendar's own stays as it is).
func _season_in(d: float) -> int:
	if real_season:
		return season
	return posmod(season + int(floorf((season_clock + d) / maxf(season_days, 0.01))), 4)


## Rolls the weathers to come till they reach FORECAST_DAYS past now.
func _fill_ahead() -> void:
	var reach := weather_left
	for a: Array in ahead:
		reach += float(a[1])
	while reach < FORECAST_DAYS:
		var next := _roll(_season_in(reach))
		ahead.append(next)
		reach += float(next[1])


## The next weather of the world: the first of those rolled ahead.
func _next_weather() -> void:
	if ahead.is_empty():
		_fill_ahead()
	var next: Array = ahead.pop_front() if not ahead.is_empty() else _roll(season)
	weather = int(next[0])
	weather_left = float(next[1])
	wind_to = clampf(rng.randfn(0.0, WIND_SPREAD), -PI, PI)
	_fill_ahead()


## Works out rain_in, storm_in and storm_kind from the weathers to come.
func _forecast() -> void:
	rain_in = -1.0
	storm_in = -1.0
	storm_kind = -1
	if not weather_auto:
		return
	_fill_ahead()
	var at := weather_left
	for a: Array in ahead:
		var w: Dictionary = WEATHERS[int(a[0])]
		if rain_in < 0.0 and maxf(w.get("rain", 0.0), w.get("snow", 0.0)) >= SIGN_RAIN:
			rain_in = at
		if storm_in < 0.0 and w.get("warn", false):
			storm_in = at
			storm_kind = int(a[0])
		at += float(a[1])


## Whether nature shows the signs of rain now: a rain or snow comes within SIGN_DAYS and
## it does not fall yet.
func rain_coming() -> bool:
	return rain_in >= 0.0 and rain_in <= SIGN_DAYS and maxf(rain, snowing) < SIGN_RAIN * 0.5


## Whether a storm (a weather marked `warn`) comes within WARN_DAYS.
func storm_coming() -> bool:
	return storm_in >= 0.0 and storm_in <= WARN_DAYS


func _change_weather(delta: float) -> void:
	var winter := season == WINTER
	if weather_auto:
		weather_left -= days(delta)
		if weather_left <= 0.0:
			_next_weather()
	_forecast()
	var w: Dictionary = WEATHERS[weather]
	var falls: float = w.get("rain", 0.0)
	var flakes: float = w.get("snow", 0.0)
	var stones: float = w.get("hail", 0.0)
	var hazy: float = w.get("haze", 0.0)
	if RainFront.waits(self):
		falls = 0.0
		hazy = 0.0
	if winter:
		# Winter turns rain and hail into snow.
		flakes = maxf(flakes, maxf(falls, stones))
		falls = 0.0
		stones = 0.0
	var k := minf(1.0, delta * 0.25)
	rain = lerpf(rain, falls, k)
	snowing = lerpf(snowing, flakes, k)
	hail = lerpf(hail, stones, k)
	sand = lerpf(sand, w.get("sand", 0.0), k)
	fog = lerpf(fog, w.get("fog", 0.0), k)
	fog_depth = lerpf(fog_depth, w.get("fog_depth", fog_depth), k)
	haze = lerpf(haze, hazy, k)
	var gust: float = real_wind if real_wind >= 0.0 else w.get("wind", 0.0)
	storm_wind = lerpf(storm_wind, wind_pin if wind_pin >= 0.0 else gust, k)
	clouds = lerpf(clouds, w.clouds, minf(1.0, delta * 0.3))
	if wind_dir_pin > FREE_WIND_DIR:
		wind_to = wind_dir_pin
		wind_angle = wind_dir_pin
	# (The front goes the way of the wind it came with.)
	elif front_gone < 0.0:
		wind_angle = move_toward(wind_angle, wind_to, WIND_TURN * delta)
	if season == AUTUMN and storm_wind > LEAF_WIND:
		leaf_fall = minf(1.0, leaf_fall + days(delta) * LEAF_FALL_RATE * (storm_wind - LEAF_WIND))
	# Snow lies only while it falls, faster the harder it snows (a blizzard about three
	# times a snowfall); in winter it stays between snowfalls, out of winter it melts.
	if snowing > SNOW_FALLS:
		snow = minf(1.0, snow + days(delta) * SNOW_LAYS * snowing * snowing)
	elif not winter:
		snow = move_toward(snow, 0.0, days(delta) * SNOW_MELT)
	hail_lies = minf(1.0, hail_lies + delta * hail / HAIL_LIES) if hail > HAIL_FALLS else move_toward(hail_lies, 0.0, delta / HAIL_MELTS)
	wet = move_toward(wet, 1.0 if rain > 0.2 else 0.0, delta * (0.15 * rain if rain > 0.2 else 0.03))
	if rain > 0.15:
		dripping = minf(1.0, dripping + delta * rain / SOAKS)
	else:
		dripping = maxf(0.0, dripping - delta / DRIPS_ON)
	if rain > 0.2:
		puddles = minf(1.0, puddles + delta * PUDDLE_FILL * rain)
	else:
		var sun: float = [1.0, 1.6, 0.7, 0.4][season] * (0.5 + daylight())
		puddles = maxf(0.0, puddles - days(delta) / PUDDLE_DAYS * sun)
	_grow_shrooms(days(delta), winter)
	if soak > 0.0 and shrooms > 0.0:
		shrooms = minf(1.0, shrooms + SummerSteam.grows(self, delta))
	freeze_water()


## Tells `world` how far its water has frozen by ice(): all ice (water_frozen) or how far
## the ice has spread (ice_spread). A client's copy does it with each snapshot.
func freeze_water() -> void:
	var ice_now := ice()
	world.water_frozen = ice_now >= world.ICE_WHOLE
	world.ice_spread = 0.0 if world.water_frozen else ice_now / world.ICE_WHOLE


## What a playtest may put back of the weather and what it left (Cheats «weather_state»,
## the benchmark undoing its weathers): each field and its most.
const STATE_MOST := {"rain": 1.0, "snowing": 1.0, "hail": 1.0, "sand": 1.0, "fog": 1.0, "clouds": 1.0, "snow": 1.0,
	"wet": 1.0, "hail_lies": 1.0, "puddles": 1.0, "dripping": 1.0, "soak": SOAK_DAYS, "shrooms": 1.0, "leaf_fall": 1.0}


## Sets the fields of STATE_MOST that `d` gives as numbers, each clamped; the rest stay.
func set_state(d: Dictionary) -> void:
	for k: String in STATE_MOST:
		var v: Variant = d.get(k)
		if (v is float or v is int) and is_finite(float(v)):
			set(k, clampf(float(v), 0.0, STATE_MOST[k]))


## The ground soaks in rain; the mushrooms that come up after it grow once it stops, on
## a ground still soaked, and wither when it has dried or in the frost.
func _grow_shrooms(d: float, winter: bool) -> void:
	if rain > 0.2:
		soak = SOAK_DAYS
	else:
		soak = maxf(0.0, soak - d)
	if winter:
		shrooms = maxf(0.0, shrooms - d / SHROOM_FADE * 4.0)
	elif soak > 0.0 and rain <= 0.2:
		shrooms = minf(1.0, shrooms + d / SHROOM_GROW)
	elif soak <= 0.0:
		shrooms = maxf(0.0, shrooms - d / SHROOM_FADE)


## How far autumn's wave of mushrooms has come in `season` when `part` of it has gone
## (see AUTUMN_UP), 0..1: none out of autumn. Read like `shrooms` by shroom_size.
static func autumn_wave(in_season: int, part: float) -> float:
	if in_season != AUTUMN:
		return 0.0
	return minf(clampf(part / AUTUMN_UP, 0.0, 1.0), clampf((1.0 - part) / AUTUMN_DOWN, 0.0, 1.0))


## How grown the mushrooms that come up after rain are on column (`x`, `z`) when they
## have grown `grown` in all (shrooms), 0..1: 0 when none is there. The same sum as
## grass.gdshader's.
static func shroom_size(grown: float, x: int, z: int) -> float:
	return _size(grown, shroom_place(x, z))


## How grown the plants of the rare phenomena that run are on column (`x`, `z`) when they have come `bloom` in all
## (Calendar.bloom), 0..1, as shroom_size.
static func bloom_size(bloom: float, x: int, z: int) -> float:
	return _size(bloom, bloom_place(x, z))


static func _size(grown: float, late: float) -> float:
	var size := clampf((grown - SHROOM_SPREAD * late) / (1.0 - SHROOM_SPREAD), 0.0, 1.0)
	return size if size >= SHROOM_FIRST else 0.0


## How late the mushrooms of column (`x`, `z`) come up, 0..1 (a sequence that spreads
## them evenly; grass.gdshader has the same).
static func shroom_place(x: int, z: int) -> float:
	return fposmod(x * 0.7548777 + z * 0.5698403, 1.0)


## How late the plants of a rare phenomenon of column (`x`, `z`) come up, 0..1: a hash of whole numbers of 32 bits,
## as grass.gdshader's (shroom_place's sequence stands in slanting rows where every column has a flower).
static func bloom_place(x: int, z: int) -> float:
	var h := (((x & 0xFFFFFFFF) * 73856093) ^ ((z & 0xFFFFFFFF) * 19349663)) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((h >> 16) & 1023) / 1023.0


## The time of the clock as plain data for the save.
## The weather is kept by its id (WEATHERS' order may change), with its strengths now and
## what it left on the ground, so a reload does not melt the snow or clear the sky (2026-11-27
## audit GAME-12); a pin of the playtest page or the real weather is not kept.
func to_dict() -> Dictionary:
	return {"ran": snappedf(ran, 0.01), "day": day, "time": time_of_day, "season": season, "season_clock": season_clock, "leaf_fall": leaf_fall,
		"warm_days": warm_days, "springs": springs, "soak": soak, "shrooms": shrooms, "weather": WEATHERS[weather].id,
		"weather_left": weather_left, "rain": rain, "snowing": snowing, "hail": hail, "sand": sand, "fog": fog,
		"clouds": clouds, "snow": snow, "wet": wet, "hail_lies": hail_lies, "puddles": puddles, "dripping": dripping,
		"ahead": ahead.map(func(a: Array) -> Array: return [WEATHERS[int(a[0])].id, a[1]])}


## Puts back the time of a save (see to_dict).
func from_dict(d: Dictionary) -> void:
	# A save of before it was counted begins at none.
	var had: Variant = d.get("ran")
	ran = maxf(0.0, float(had)) if (had is float or had is int) and is_finite(float(had)) else 0.0
	day = int(d.get("day", day))
	time_of_day = fposmod(d.get("time", time_of_day), 1.0)
	season = posmod(int(d.get("season", season)), 4)
	season_clock = d.get("season_clock", season_clock)
	leaf_fall = clampf(d.get("leaf_fall", 0.0), 0.0, 1.0)
	warm_days = maxi(0, int(d.get("warm_days", warm_days)))
	springs = maxi(0, int(d.get("springs", springs)))
	soak = clampf(float(d.get("soak", 0.0)), 0.0, SOAK_DAYS)
	shrooms = clampf(float(d.get("shrooms", 0.0)), 0.0, 1.0)
	if d.has("weather"):
		weather = maxi(0, WEATHERS.map(func(w: Dictionary) -> String: return w.id).find(str(d.weather)))
		weather_left = clampf(float(d.get("weather_left", weather_left)), 0.01, WEATHER_DAYS.y)
		for k: String in ["rain", "snowing", "hail", "sand", "fog", "clouds", "snow", "wet", "hail_lies", "puddles", "dripping"]:
			set(k, clampf(float(d.get(k, get(k))), 0.0, 1.0))
	ahead.clear()
	var ids: Array = WEATHERS.map(func(w: Dictionary) -> String: return w.id)
	var saved = d.get("ahead", [])
	if saved is Array:
		for a in saved:
			if a is Array and a.size() == 2 and ids.has(str(a[0])) and (a[1] is float or a[1] is int):
				ahead.append([ids.find(str(a[0])), clampf(float(a[1]), 0.01, WEATHER_DAYS.y)])
				if ahead.size() >= 16:
					break


## The names of the fields a snapshot carries, in its order (see snapshot).
const SNAPSHOT: Array[StringName] = [&"day", &"time_of_day", &"time_speed", &"real_time", &"real_season",
	&"season", &"season_clock", &"season_days", &"weather", &"weather_auto", &"real_wind", &"weather_left", &"rain",
	&"snowing", &"hail", &"sand", &"fog", &"fog_depth", &"haze", &"storm_wind", &"wind_angle", &"wind_to",
	&"leaf_fall", &"clouds", &"snow", &"wet", &"hail_lies", &"puddles", &"morning_fog_pin", &"moon_pin", &"soak",
	&"shrooms", &"air_pin", &"wind_pin", &"wind_dir_pin", &"rain_in", &"storm_in", &"storm_kind",
	&"eclipse_at", &"eclipse_days", &"eclipse_dark", &"eclipse_pin", &"dripping",
	&"front_gone", &"front_from", &"front_way", &"front_was"]


## All the clock shows (the time, the season, the weather and what it leaves on the
## ground) as plain data for a client's copy (Protocol.CLOCK): the fields of SNAPSHOT in
## its order.
func snapshot() -> Array:
	var out := []
	for f in SNAPSHOT:
		out.append(get(f))
	return out


## Takes the state of snapshot `a` (see snapshot); a new season is told (season_changed).
## False for an Array that is not one.
func from_snapshot(a: Array) -> bool:
	if a.size() != SNAPSHOT.size():
		return false
	for i in a.size():
		var v = a[i]
		if not (v is float or v is int or v is bool):
			return false
	var was := season
	for i in a.size():
		set(SNAPSHOT[i], a[i])
	if season != was:
		season_changed.emit(season)
	return true


## Whether the playtest page pins the air (air_pin).
func air_pinned() -> bool:
	return air_pin > FREE_AIR


## The fog lying on the ground now: x how thick (0..1), y how deep it is above the
## ground, in world units. The weather's fog, or the morning fog of the day around
## sunrise (by the sun's time, so in any season), thinning out by mid-morning (a thick one later), in still air when nothing
## falls.
func ground_fog() -> Vector2:
	var morning := morning_mist()
	var amount := maxf(fog, morning)
	var depth: float = fog_depth if fog >= morning else MORNING_FOG_LOOK[morning_fog()].y
	return Vector2(amount, depth if amount > 0.0 else 0.0)


## How thick the morning's own fog is now, 0 on a day without it (ground_fog; FogSea).
func morning_mist() -> float:
	var kind := morning_fog()
	var t := sun_time()
	var morning := smoothstep(0.17, 0.23, t) * (1.0 - smoothstep(0.3 + 0.05 * kind, 0.4 + 0.07 * kind, t))
	var falling := rain + snowing + hail + sand
	var calm := clampf(1.0 - falling * 3.0, 0.0, 1.0) * clampf(1.0 - storm_wind * 1.2, 0.0, 1.0)
	return MORNING_FOG_LOOK[kind].x * morning * calm


## The kind of fog this day's morning brings (an index in MORNING_FOG_LOOK): a roll of
## the day and the world by the season, likelier on a wet ground.
func morning_fog() -> int:
	if morning_fog_pin >= 0:
		return morning_fog_pin
	var shares: Array = MORNING_FOG[season]
	var seed_value: int = gen.world_seed if gen != null else 0
	var r := float(posmod(hash(Vector2i(day, seed_value)), 1000)) / 1000.0
	# A wet ground gives fog more often: the share of none shrinks.
	r = minf(0.999, r + 0.25 * maxf(wet, puddles))
	var acc := 0.0
	for i in shares.size():
		acc += shares[i]
		if r < acc:
			return i
	return shares.size() - 1


## How much of the water is ice, 0..1, by the snow lying.
func ice() -> float:
	return clampf((snow - 0.3) / 0.5, 0.0, 1.0)
