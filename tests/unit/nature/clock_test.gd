extends "res://tests/unit/test_case.gd"
## Time of day, seasons, the moon and the weather.

const RealWeather := preload("res://src/server/real_weather.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const Ice := preload("res://src/shared/game/nature/ice.gd")
const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const GardenArt := preload("res://tools/art/voxels/voxel_garden_art.gd")
const ItemsReg := preload("res://src/shared/content/items.gd")
const PlacedReg := preload("res://src/shared/game/placed/placed.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const SkyScript := preload("res://src/client/view/light/sky.gd")
const Tracks := preload("res://src/client/world/tracks.gd")


func run() -> void:
	_test_clock()
	_test_freezing()
	_test_hoarfrost()
	_test_diamond_dust()
	_test_thin_ice()
	_test_weather()
	_test_ground_blizzard()
	_test_desert_weather()
	_test_hail_lies()
	_test_light_snow()
	_test_trails()
	_test_storm_fells()
	_test_wind_seeds()
	_test_fruit_falls()
	_test_shrooms()
	_test_wash_up()
	_test_wildfire()
	_test_wildfire_held()
	_test_forecast()
	_test_garden_decor()
	# These two read the game's words in English: the next files run with no language, as this one began.
	Lang.drop()
	Lang.code = ""


## The world's clock runs without the client: days and seasons pass, and the snow of
## a winter freezes the water and melts in summer.
func _test_clock() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var clock := Clock.new()
	clock.world = w
	var seasons: Array[int] = []
	clock.season_changed.connect(func(s: int) -> void: seasons.append(s))
	clock.time_of_day = 0.9
	for i in 60:
		clock.step(1.0)
	_check(clock.day == 2 and is_equal_approx(clock.time_of_day, 0.9 + 60.0 / Clock.DAY_LENGTH - 1.0),
		"a day is DAY_LENGTH seconds long")
	clock.season_clock = Clock.DAYS_PER_SEASON - 0.001
	clock.step(1.0)
	_check(seasons == [2] and clock.season == 2 and clock.season_clock < 0.01, "the season changes after its days")
	clock.season_days = 3.0
	clock.season_clock = 2.999
	clock.step(1.0)
	_check(seasons == [2, 3] and clock.season == 3 and is_equal_approx(clock.season_part(), clock.season_clock / 3.0),
		"a world's own season length (season_days) turns the seasons after its days")
	clock.season_days = Clock.DAYS_PER_SEASON
	clock.season = Clock.WINTER
	clock.set_weather(Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("snow"))
	for i in 30:
		clock.step(1.0)
	var early := clock.snow
	_check(early > 0.05 and early < 0.6, "falling snow covers the ground bit by bit: " + str(early))
	for i in 90:
		clock.step(1.0)
	_check(clock.snow > 0.9 and w.water_frozen and clock.weather_icon() == "snow", "snow in winter lies and freezes the water")
	clock.set_weather(Clock.CLEAR)
	clock.snowing = 0.0
	clock.snow = 0.4
	for i in 60:
		clock.step(1.0)
	_check(is_equal_approx(clock.snow, 0.4), "in winter snow lies only while it falls and stays between snowfalls")
	clock.season = 1
	clock.set_weather(Clock.CLEAR)
	clock.snow = 1.0
	clock.step(Clock.DAY_LENGTH / 8.0)
	_check(clock.snow > 0.8 and w.water_frozen, "out of winter snow melts by the game's days, not at once (2026-12-03 audit SIM-108)")
	for i in 60:
		clock.step(Clock.DAY_LENGTH / 50.0)
	_check(clock.snow == 0.0 and not w.water_frozen, "and melts in summer within a day or so")
	clock.season = 1
	clock.season_clock = Clock.DAYS_PER_SEASON * 0.5
	var summer := [clock.sunrise(), clock.sunset()]
	clock.time_of_day = 0.71
	var summer_evening := clock.daylight()
	clock.season = Clock.WINTER
	var winter := [clock.sunrise(), clock.sunset()]
	var winter_evening := clock.daylight()
	_check(is_equal_approx(summer[0], 4.0) and is_equal_approx(summer[1], 20.0)
			and is_equal_approx(winter[0], 8.5) and is_equal_approx(winter[1], 15.5)
			and summer_evening > 0.99 and winter_evening < 0.05, "summer days are long, winter days short")
	clock.season = 0
	clock.season_clock = Clock.DAYS_PER_SEASON * 0.5
	_check(is_equal_approx(clock.sunrise(), 6.0) and is_equal_approx(clock.sunset(), 18.0), "and half a day at mid-spring")
	clock.season = Clock.AUTUMN
	_check(is_equal_approx(clock.sunrise(), 6.0) and is_equal_approx(clock.sunset(), 18.0) and clock.low_sun() < 0.001,
		"and at mid-autumn, the sun still going high")
	var was := clock.day_share()
	var smooth := true
	for i in 57:
		clock.season = (Clock.AUTUMN + i / 14) % 4
		clock.season_clock = Clock.DAYS_PER_SEASON * fmod(i / 14.0, 1.0)
		smooth = smooth and (i == 0 or absf(clock.day_share() - was) < 0.025)
		was = clock.day_share()
	_check(smooth, "the length of the day changes by little from day to day all the year")
	clock.morning_fog_pin = 1
	var fogs := true
	for s: int in [1, Clock.WINTER]:
		clock.season = s
		clock.season_clock = Clock.DAYS_PER_SEASON * 0.5
		clock.time_of_day = clock.time_at_sun(0.27)
		var dawn := clock.ground_fog().x
		clock.time_of_day = clock.time_at_sun(0.5)
		fogs = fogs and dawn > 0.5 and clock.ground_fog().x == 0.0
	_check(fogs, "the morning fog lies at sunrise and is gone by noon in any season")
	clock.morning_fog_pin = -1
	clock.season = Clock.WINTER
	_check(is_equal_approx(clock.low_sun(), 1.0), "the sun of midwinter goes the lowest")
	clock.season = 0
	clock.season_clock = Clock.DAYS_PER_SEASON * 0.5
	clock.season = Clock.WINTER
	clock.season_clock = Clock.DAYS_PER_SEASON - 0.0001
	var late_winter := clock.day_share()
	clock.season = 0
	clock.season_clock = 0.0
	var round_trip := true
	for t in [0.0, 0.1, 0.3, 0.5, 0.6, 0.8, 0.95]:
		clock.time_of_day = t
		round_trip = round_trip and absf(clock.time_at_sun(clock.sun_time()) - t) < 0.0001
	_check(absf(late_winter - clock.day_share()) < 0.001 and round_trip,
		"the day grows without a jump into spring, and time_at_sun undoes sun_time")
	clock.season = 1
	clock.time_of_day = 0.9
	clock.real_time = true
	clock.time_of_day = fposmod(Clock.local_time_of_day() + 0.5, 1.0)
	var day_was := clock.day
	clock.step(1.0)
	var off := absf(clock.time_of_day - Clock.local_time_of_day())
	_check(minf(off, 1.0 - off) < 0.001 and clock.day - day_was <= 1, "the real-time clock catches up with the device's time")
	day_was = clock.day
	var t0 := clock.time_of_day
	clock.time_of_day = fposmod(t0 + 0.001, 1.0)
	clock.step(1.0)
	_check(clock.day == day_was and is_equal_approx(clock.time_of_day, fposmod(t0 + 0.001, 1.0)),
		"and waits when it is a little ahead, without skipping a day")
	_check(is_equal_approx(clock.days(Clock.REAL_DAY), 1.0), "a real-time day is a real day long")
	clock.real_time = false
	seasons.clear()
	clock.real_season = true
	clock.season = (Clock.calendar_season() + 1) % 4
	clock.step(1.0)
	clock.step(1.0)
	_check(clock.season == Clock.calendar_season() and seasons == [clock.season],
		"the calendar season comes once and stays")
	clock.real_season = false
	var ids := Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id)
	_check([0, 1, 2, 3, 45, 53, 61, 65, 71, 75, 86, 95, 99].map(func(c: int) -> String: return ids[Clock.weather_of_code(c, 2.0)])
			== ["clear", "clear", "partly_cloudy", "cloudy", "fog", "drizzle", "rain", "downpour", "light_snow", "snow", "snow", "storm", "hail"]
		and ids[Clock.weather_of_code(73, 15.0)] == "blizzard" and ids[Clock.weather_of_code(71, 15.0)] == "blizzard", "real weather codes become the game's weathers")
	var real := RealWeather.new()
	real.clock = clock
	_check(real.apply({"current": {"weather_code": 63, "wind_speed_10m": 8.0, "wind_direction_10m": 0.0}})
			and ids[clock.weather] == "rain" and not clock.weather_auto
			and is_equal_approx(clock.real_wind, 1.0) and is_equal_approx(clock.wind_to, PI / 2.0)
			and not real.apply({"error": true}),
		"the real weather pins the clock's, a wind from the north blows south")
	real.free()
	clock.clear_real_weather()


## The weather works on the world without the client: deep snow, a head wind and a
## blizzard slow walking in the open but not under a roof, a trail in the snow is
## easier, the autumn wind strips the leaves, and a storm breaks branches off the
## trees and knocks the berries off the bushes.

## While the water freezes the ice creeps from the shallows towards the deep, column by
## column (WorldCells.ice_margin), and what is ice holds a walker before all of it is.
## The morning's hoarfrost (Sky.hoarfrost_target): white at sunrise after a clear frosty night, gone by noon,
## none under clouds, in rain or after a mild night.
func _test_hoarfrost() -> void:
	var clock := Clock.new()
	clock.clouds = 0.0
	var at := func(sun: float, coldest: float) -> float:
		clock.time_of_day = clock.time_at_sun(sun)
		# The air now that makes this night's coldest `coldest`.
		var air: float = coldest - Warmth.daily(clock) + Warmth.DAY_SWING
		return SkyScript.hoarfrost_target(clock, air)
	_check(at.call(0.26, -5.0) > 0.99, "full hoarfrost at sunrise after a clear frosty night")
	_check(at.call(0.0, -5.0) > 0.2 and at.call(0.0, -5.0) < 1.0, "hoarfrost growing at midnight")
	var mid: float = at.call(0.36, -5.0)
	_check(mid > 0.1 and mid < 0.9, "hoarfrost half melted mid-morning (" + str(mid) + ")")
	_check(at.call(0.5, -5.0) == 0.0, "no hoarfrost at noon")
	_check(at.call(0.26, 3.0) == 0.0, "no hoarfrost after a mild night")
	clock.clouds = 0.9
	_check(at.call(0.26, -5.0) == 0.0, "no hoarfrost under clouds")
	clock.clouds = 0.0
	clock.rain = 0.5
	_check(at.call(0.26, -5.0) == 0.0, "no hoarfrost in rain")


## The diamond dust of a hard frost (Sky.diamond_dust_target): only in a hard frost, in sun, calm and clear.
func _test_diamond_dust() -> void:
	var clock := Clock.new()
	clock.clouds = 0.0
	clock.storm_wind = 0.3
	_check(SkyScript.diamond_dust_target(clock, -25.0, 1.0) > 0.99, "full diamond dust on a sunny calm day at -25")
	var some: float = SkyScript.diamond_dust_target(clock, -18.0, 1.0)
	_check(some > 0.1 and some < 0.9, "some diamond dust at -18 (" + str(some) + ")")
	_check(SkyScript.diamond_dust_target(clock, -10.0, 1.0) == 0.0, "no diamond dust in a mild frost")
	_check(SkyScript.diamond_dust_target(clock, -25.0, 0.0) == 0.0, "no diamond dust at night")
	clock.clouds = 0.8
	_check(SkyScript.diamond_dust_target(clock, -25.0, 1.0) == 0.0, "no diamond dust under clouds")
	clock.clouds = 0.0
	clock.storm_wind = 2.0
	_check(SkyScript.diamond_dust_target(clock, -25.0, 1.0) == 0.0, "no diamond dust in a wind")
	clock.storm_wind = 0.3
	clock.snowing = 0.5
	_check(SkyScript.diamond_dust_target(clock, -25.0, 1.0) == 0.0, "no diamond dust while it snows")


func _test_freezing() -> void:
	var w := WorldData.new(16, Vector2i(32, 16))
	# A shore deepening to the east: column x has water x / 3 + 1 cells deep, 8 at most.
	for z in 16:
		for x in 32:
			var depth := mini(x / 3 + 1, 8)
			for y in 10:
				w.set_cell(x, y, z, Mat.STONE if y < 10 - depth else Mat.WATER)
	var frozen := func() -> int:
		var n := 0
		for x in 32:
			if w.frozen_at(x, 8):
				n += 1
		return n
	_check(not w.frozen_at(0, 8), "no ice before the freezing")
	w.ice_spread = 0.2
	_check(w.frozen_at(0, 8) and not w.frozen_at(31, 8) and not w.water_frozen,
		"the shallows freeze first, not the deep")
	var some: int = frozen.call()
	w.ice_spread = 0.6
	var more: int = frozen.call()
	_check(more > some and more < 32, "the ice spreads towards the deep: " + str(some) + " -> " + str(more))
	w.ice_spread = 0.99
	_check(frozen.call() >= 30, "and has nearly all of it just before the water is all ice")
	_check(w.surface_y(0, 8) == 10 and w.blocks_body(0, 9, 8), "frozen shallows are walked on")
	w.ice_spread = 0.2
	_check(w.surface_y(31, 8) == -1, "the open deep is swum in")
	# Values of the 32-bit unsigned hash worked out by hand (uint maths as in water.gdshader).
	_check(is_equal_approx(WorldData.ice_hash(3, -7), 64.0 / 1023.0) and is_equal_approx(WorldData.ice_hash(-1, 0), 533.0 / 1023.0),
		"the ice's noise hashes the lattice in 32-bit unsigned maths, as the shader does")

## A walker stand-in for Ice.step_thin: on the ground at a point, what it was told.
class Walker:
	var body := FakeBody.new()
	var riding := ""
	var at := Vector3.ZERO
	var said: Array[String] = []
	var vitals
	var position: Vector3:
		get:
			return at

	func is_dead() -> bool:
		return false

	func say(text: String) -> void:
		said.append(text)


class FakeBody:
	var on_ground := true
	var swimming := false

	func on_ice(_p: Vector3) -> bool:
		return true


## The rim of the ice by its edge is thin while the water freezes: it cracks under a player
## and gives way after Ice.BREAK_SECONDS, opening holes round the feet; the whole ice holds.
func _test_thin_ice() -> void:
	var w := WorldData.new(16, Vector2i(32, 16))
	for z in 16:
		for x in 32:
			var depth := mini(x / 3 + 1, 8)
			for y in 10:
				w.set_cell(x, y, z, Mat.STONE if y < 10 - depth else Mat.WATER)
	w.ice_spread = 0.5
	var rim := Vector2i(-1, -1)
	for x in 32:
		if w.thin_ice(x, 8):
			rim = Vector2i(x, 8)
			break
	_check(rim.x > 0 and not w.thin_ice(0, 8) and w.frozen_at(0, 8), "the ice by its edge is thin, by the shore it is not")
	var ice := Ice.new()
	ice.world = w
	var who := Walker.new()
	who.vitals = Vitals.new()
	who.at = Vector3(rim.x + 0.5, 10.0, rim.y + 0.5) * WorldData.CELL
	ice.step_thin(1.0, [who])
	_check(who.said == ["[the_ice_cracks_underfoot]"] and w.frozen_at(rim.x, rim.y) and ice.on_thin(who), "thin ice cracks underfoot")
	ice.step_thin(Ice.BREAK_SECONDS, [who])
	_check(not w.frozen_at(rim.x, rim.y) and w.holed(rim.x, rim.y),
		"and gives way after a while: a hole opens under the feet")
	_check(who.vitals.warmth <= Vitals.COMFORT - Ice.PLUNGE + 0.01, "the icy water takes the warmth at once")
	w.water_frozen = true
	_check(not w.thin_ice(rim.x + 1, rim.y), "once all the water is ice it holds")


func _test_weather() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var clock := Clock.new()
	clock.world = w
	var body := Body.new()
	body.world = w
	body.clock = clock
	body.on_ground = true
	var p := Vector3(10.5, 2.0, 10.5)
	_check(is_equal_approx(body.weather_pace(p, Vector2(-1.0, 0.0)), 1.0), "clear weather does not slow walking")
	clock.season = Clock.WINTER
	clock.set_weather(Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("blizzard"))
	clock.settle_weather()
	clock.wind_angle = 0.0
	clock.snow = 1.0
	var head := body.weather_pace(p, Vector2(-1.0, 0.0))
	var tail := body.weather_pace(p, Vector2(1.0, 0.0))
	_check(head < tail and tail < 1.0 and head >= Body.WEATHER_FLOOR, "a blizzard slows walking, against the wind most (%.2f, %.2f)" % [head, tail])
	var across := body.weather_pace(p, Vector2(0.0, 1.0))
	# Snowshoes (an item's snow_walk, Body.snow_grip) take most of the deep snow's slowing off.
	var bare_snow := body.weather_pace(Vector3(30.5, 2.0, 30.5), Vector2(0.0, 1.0))
	body.snow_grip = 0.75
	var shod := body.weather_pace(Vector3(30.5, 2.0, 30.5), Vector2(0.0, 1.0))
	body.snow_grip = 0.0
	_check(shod > bare_snow and shod - bare_snow > 0.7 * Body.SNOW_SLOW - 0.001,
		"snowshoes take most of the deep snow's slowing off (%.2f, %.2f)" % [bare_snow, shod])
	w.tread(10, 10, clock.now())
	_check(body.weather_pace(p, Vector2(0.0, 1.0)) > across, "a fresh trail in the snow is easier to walk")
	_check(body.air_drift(p) == Vector2.ZERO, "the wind does not carry a body on the ground")
	body.on_ground = false
	_check(body.air_drift(p).x > 1.0, "a blizzard carries a body in the air downwind")
	var jumper := Body.new()
	jumper.world = w
	jumper.clock = clock
	var at := Vector3(20.5, 2.0, 30.5) * WorldData.CELL
	jumper.step(at, 0.02, false)
	at = jumper.step(at, 0.02, true)
	while true:
		at = jumper.step(at, 0.02, false)
		if jumper.on_ground:
			break
	_check(at.x / WorldData.CELL > 20.5 + 0.5, "a jump in a blizzard lands downwind (%.2f cells)" % (at.x / WorldData.CELL - 20.5))
	body.on_ground = true
	w.set_cell(10, 6, 10, Mat.STONE)
	_check(is_equal_approx(body.weather_pace(p, Vector2(-1.0, 0.0)), 1.0), "under a roof the weather does not slow walking")
	clock.season = Clock.AUTUMN
	clock.set_weather(Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("storm"))
	clock.settle_weather()
	for i in 30:
		clock.step(1.0)
	_check(clock.leaf_fall > 0.05, "an autumn storm strips the leaves (%.2f)" % clock.leaf_fall)
	clock.next_season()
	clock.next_season()
	_check(clock.season == Clock.SPRING and clock.leaf_fall == 0.0, "and spring grows them back")
	clock.season = Clock.AUTUMN
	Growth.place(w, 24, 2, 24, Trees.first(Trees.BROAD))
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var actions := WorldActions.new(w, clock, Rules.new())
	var storms := Storms.new(w, clock, actions)
	clock.time_speed = 20.0
	for i in 2000:
		storms.step(Storms.TICK, Vector3(24.5, 2.0, 24.5) * WorldData.CELL)
	var branches := 0
	var s: Dictionary = Trees.SPECIES[Trees.first(Trees.BROAD)]
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == s.twig:
				branches += WorldActions.count(d)
	_check(branches > 0 and branches == w.tree_twigs.get(Vector2i(24, 24), 0) and branches <= s.twigs,
		"a storm breaks branches off a tree, no more than it has (%d of %d)" % [branches, s.twigs])
	w.tree_twigs[Vector2i(24, 24)] = s.twigs
	_check(not actions.blow_branch(Vector2i(24, 24), Vector3(24.5, 2.0, 26.5) * WorldData.CELL, 0.0), "and none once they are gone")


## One weather for the world (SIM-107): the world's never turns into sand by where a
## player stands; a desert feels its own (Clock.felt): no rain, snow or fog, a sand storm
## for a heavy one, on the server (walking, getting wet, fires) and on a client's copy.
func _test_desert_weather() -> void:
	var desert := Biomes.named("desert")
	var wood := Biomes.SWAMP
	_check(desert >= 0 and Biomes.sandstorms(desert) and not Biomes.sandstorms(wood)
		and Clock.WEATHERS[Clock.SANDSTORM].id == "sandstorm", "the desert has sand storms, a swamp none")
	var clock := Clock.new()
	clock.world = WorldData.new(8, Vector2i(16, 16))
	var picked := {}
	for season in 4:
		clock.season = season
		for i in 400:
			clock.weather_left = 0.0
			clock.step(1.0)
			picked[Clock.WEATHERS[clock.weather].id] = true
	_check(not picked.has("sandstorm") and picked.has("snow") and picked.has("rain"),
		"the world's weather goes by the climate and never picks sand (%s)" % [picked.keys()])
	var downpour := Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("downpour")
	var snowfall := Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("snow")
	clock.season = 1
	clock.set_weather(downpour)
	clock.settle_weather()
	_check(clock.felt(desert).id == "sandstorm" and clock.felt(wood).id == "downpour" and clock.dry_sand() > 0.9
		and clock.dry_wind() >= Clock.WEATHERS[Clock.SANDSTORM].wind - 0.01,
		"a downpour of the world is a full sand storm in a desert, a downpour elsewhere")
	clock.set_weather(snowfall)
	clock.settle_weather()
	_check(clock.felt(desert).id == "cloudy" and clock.dry_sand() == 0.0, "a snowfall is a dry overcast in a desert")
	# Walking: a snowfall slows the walker in the swamp, not in the desert.
	var w := WorldData.new(40, Vector2i(48, 16))
	for z in 16:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	for key: Vector2i in w.chunks:
		w.chunks[key].biome.fill(desert if key.x == 0 else wood)
	clock.world = w
	clock.season = Clock.WINTER
	clock.settle_weather()
	clock.snow = 0.0
	var body := Body.new()
	body.world = w
	body.clock = clock
	body.on_ground = true
	var in_desert := body.weather_pace(Vector3(4.5, 2.0, 4.5), Vector2(0.0, 1.0))
	var in_wood := body.weather_pace(Vector3(40.5, 2.0, 4.5), Vector2(0.0, 1.0))
	_check(is_equal_approx(in_desert, 1.0) and in_wood < 1.0, "a snowfall slows walking in the swamp, not in the desert (%.2f, %.2f)" % [in_desert, in_wood])
	_check(clock.felt_at(w, Vector3(4.5, 2.0, 4.5) * WorldData.CELL).id == "cloudy"
		and clock.felt_at(w, Vector3(40.5, 2.0, 4.5) * WorldData.CELL).id == "snow", "the weather felt goes by the column's biome")
	# A client's copy shows the desert's weather where its player stands, blended in.
	clock.season = 1
	clock.set_weather(downpour)
	clock.settle_weather()
	var copy := RemoteClock.new()
	_check(copy.from_snapshot(clock.snapshot()) and copy.rain > 0.9 and copy.sand == 0.0, "a copy takes the world's downpour")
	copy.biome = desert
	copy.advance(RemoteClock.DRY_BLEND * 0.5)
	var half_rain := copy.rain
	copy.advance(RemoteClock.DRY_BLEND)
	_check(half_rain > 0.1 and half_rain < 0.9 and copy.rain == 0.0 and copy.sand > 0.9 and copy.weather == Clock.SANDSTORM
		and copy.storm_wind >= Clock.WEATHERS[Clock.SANDSTORM].wind - 0.01,
		"in a desert the copy turns the downpour into a sand storm over a few seconds (rain %.2f half way)" % half_rain)
	copy.from_snapshot(clock.snapshot())
	_check(copy.rain == 0.0 and copy.sand > 0.9, "and a new snapshot keeps it so")
	copy.biome = wood
	copy.advance(RemoteClock.DRY_BLEND * 2.0)
	_check(copy.rain > 0.9 and copy.sand == 0.0 and copy.weather == downpour, "out of the desert the downpour comes back")


## The light snow: a weather of winter, whitening the ground slower than a snowfall, hardly slowing a walker.
func _test_light_snow() -> void:
	var ids := Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id)
	var light: Dictionary = Clock.WEATHERS[ids.find("light_snow")]
	var full: Dictionary = Clock.WEATHERS[ids.find("snow")]
	_check(light.chance.slice(0, 3) == [0, 0, 0] and light.chance[3] > 0 and light.chance[3] < full.chance[3], "it comes in winter, a little rarer than the snowfall")
	var laid := {}
	for id: String in ["light_snow", "snow"]:
		var clock := Clock.new()
		clock.world = WorldData.new(8, Vector2i(16, 16))
		clock.season = Clock.WINTER
		clock.set_weather(ids.find(id))
		clock.settle_weather()
		for i in 20:
			clock.step(1.0)
		laid[id] = clock.snow
		_check(clock.weather_icon() == "snow", "%s shows a snowflake" % id)
	_check(laid.light_snow > 0.0 and laid.light_snow < laid.snow * 0.4, "it whitens the ground slowly: %s" % laid)


## Hail gathers on the ground while it falls and has melted about a minute after; the air is HAIL_CHILL colder meanwhile, under
## the open sky and not in a land of sand storms; it is saved and told to the clients.
func _test_hail_lies() -> void:
	var clock := Clock.new()
	clock.world = WorldData.new(40, Vector2i(16, 16))
	var ids := Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id)
	clock.season = 1
	clock.weather_auto = false
	clock.set_weather(ids.find("hail"))
	clock.settle_weather()
	for i in 300:
		clock._change_weather(0.1)
	_check(clock.hail_lies > 0.95, "hail lies after half a minute of it (%.2f)" % clock.hail_lies)
	var copy := Clock.new()
	copy.from_dict(clock.to_dict())
	_check(is_equal_approx(copy.hail_lies, clock.hail_lies), "a save keeps it")
	copy = Clock.new()
	_check(copy.from_snapshot(clock.snapshot()) and is_equal_approx(copy.hail_lies, clock.hail_lies), "a client is told")
	var hailed := Warmth.air(null, clock, Vector3.ZERO)
	var roofed := Warmth.air(null, clock, Vector3.ZERO, true)
	var lay := clock.hail_lies
	clock.hail_lies = 0.0
	_check(is_equal_approx(Warmth.air(null, clock, Vector3.ZERO) - hailed, Warmth.HAIL_CHILL * lay)
		and Warmth.air(null, clock, Vector3.ZERO, true) == roofed, "the air over it is colder, not under a roof")
	clock.hail_lies = lay
	clock.set_weather(ids.find("clear"))
	clock.settle_weather()
	for i in 300:
		clock._change_weather(0.1)
	_check(clock.hail_lies > 0.3 and clock.hail_lies < 0.6, "half of it lies half a minute later (%.2f)" % clock.hail_lies)
	for i in 330:
		clock._change_weather(0.1)
	_check(clock.hail_lies == 0.0, "gone a minute after")
	for b in Biomes.RECORDS.size():
		if Biomes.sandstorms(b):
			_check(copy.hail_on(b) == 0.0, "none lies in a desert")


## Trails in the snow past WorldData.TRAILS: the oldest go, the fresh ones and one walked
## again stay (audit SIM-111: all were cleared at once).
func _test_trails() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for i in WorldData.TRAILS:
		w.tread(i, 0, 0.5)
	w.tread(0, 0, 0.6)
	w.tread(0, 1, 0.6)
	_check(w.trodden.size() > WorldData.TRAILS / 2 and w.trodden.size() <= WorldData.TRAILS
		and w.trail(0, 0, 0.6, 1.0) == 1.0 and w.trail(0, 1, 0.6, 1.0) == 1.0 and w.trail(1, 0, 0.6, 1.0) == 0.0
		and w.trail(WorldData.TRAILS - 1, 0, 0.6, 1.0) > 0.8,
		"past the most trails the oldest are forgotten, not all (%d kept)" % w.trodden.size())


## A storm fells an old tree (Storms.old_tree) downwind, as an axe would: its stump
## stays and its logs lie downwind of it; a younger tree stands, and so does an old one
## on claimed land. A long full storm fells one now and then.
func _test_storm_fells() -> void:
	var w := WorldData.new(40, Vector2i(80, 48))
	for z in 48:
		for x in 80:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var sp := Trees.first(Trees.BROAD)
	var old: Array[Vector2i] = []
	var other: Array[Vector2i] = []
	for z in [9, 25, 41]:
		for x in range(9, 80, 16):
			Growth.place(w, x, 2, z, sp, 1.3)
			(old if Storms.old_tree(w, Vector2i(x, z)) else other).append(Vector2i(x, z))
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	_check(old.size() >= 2 and not other.is_empty(), "the wood has old trees and younger ones (%d, %d)" % [old.size(), other.size()])
	if old.size() < 2 or other.is_empty():
		return
	var clock := Clock.new()
	clock.world = w
	clock.storm_wind = Storms.FULL
	clock.wind_angle = 0.0
	# In winter: no seeds blow, only the trees are at stake.
	clock.season = Clock.WINTER
	var actions := WorldActions.new(w, clock, Rules.new())
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	t.add_claim(1, {"cell": Vector3i(old[1].x, 2, old[1].y)}, "Аня")
	actions.territory = t
	var storms := Storms.new(w, clock, actions)
	# Not into a thing set down where it would lie (2026-12-03 audit SIM-106).
	var spot: Variant = Felling.fallen_spot(w, old[0], clock.wind_dir(), 2, Trees.SPECIES[sp])
	var placed := _placed(w)
	var chest: Dictionary = placed.put("tools:chest", spot) if spot is Vector3i else {}
	_check(spot is Vector3i and Felling.fallen_spot(w, old[0], clock.wind_dir(), 2, Trees.SPECIES[sp]) != spot,
		"a fallen trunk does not lie in a chest: %s" % [spot])
	if not chest.is_empty():
		placed.fall_apart(chest)
	storms._blow_down(old[0], clock.wind_dir())
	_check(Growth.standing_look(w, old[0]) < 0 and Growth.stump_look(w, old[0]) >= 0, "a storm fells an old tree, its stump left")
	var piece := Vector2i(-1, -1)
	for c: Vector2i in w.tree_pieces:
		if Growth.piece_look(w, c) == Growth.PIECE_FALLEN:
			piece = c
	_check(piece.x > old[0].x and (piece - old[0]).length() <= Felling.FALLEN_NEAR * 1.5
		and Growth.piece_line(Trees.SPECIES[sp].pictures.pieces.fallen, piece).normalized().dot(Vector2.RIGHT) >= Felling.FALLEN_ALONG,
		"it lies whole beside its stump, downwind (%s by %s)" % [piece, old[0]])
	_check(w.drops.is_empty(), "no logs lie about: the trunk is chopped up where it lies")
	storms._blow_down(other[0], clock.wind_dir())
	_check(Growth.standing_look(w, other[0]) >= 0, "a younger tree stands")
	storms._blow_down(old[1], clock.wind_dir())
	_check(Growth.standing_look(w, old[1]) >= 0, "an old tree on claimed land stands")
	# A long full storm fells some of the rest now and then, never all at once.
	clock.time_speed = 20.0
	var at := Vector3(40.5, 2.0, 25.5) * WorldData.CELL
	for i in 4000:
		storms.step(Storms.TICK, at)
	var standing := 0
	for c in old:
		if Growth.standing_look(w, c) >= 0:
			standing += 1
	_check(standing > 0, "a storm leaves most old trees standing (%d of %d)" % [standing, old.size()])


## The wind carries seeds downwind (WorldActions.blow_seeds): bare ground with grass
## upwind grows over, bare ground with only bare ground upwind stays bare, and grass cut
## short downwind of a clump of flowers gets a flower; a windy day out of winter greens
## a patch of bare ground over (Storms).
## A ripe fruit tree drops some of its fruit by itself (Storms, `fruit_drop`) in a calm,
## to lie under its crown: never more than hangs on it, none before it is ripe.
func _test_fruit_falls() -> void:
	var sp := -1
	for i in Trees.SPECIES.size():
		if Trees.SPECIES[i].get("fruit_drop", 0.0) > 0.0 and Trees.SPECIES[i].fruit != "":
			sp = i
			break
	_check(sp >= 0, "some loaded species drops its ripe fruit")
	if sp < 0:
		return
	var s: Dictionary = Trees.SPECIES[sp]
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	Growth.place(w, 24, 2, 24, sp)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var col := Vector2i(24, 24)
	var clock := Clock.new()
	clock.world = w
	clock.set_weather(Clock.WEATHERS.map(func(d: Dictionary) -> String: return d.id).find("clear"))
	clock.settle_weather()
	clock.time_speed = 20.0
	var actions := WorldActions.new(w, clock, Rules.new())
	var storms := Storms.new(w, clock, actions)
	var at := Vector3(24.5, 2.0, 24.5) * WorldData.CELL
	var rate: float = s.fruit_drop
	# Fast, so a test of a few thousand ticks sees it.
	s.fruit_drop = 5.0
	clock.season = Clock.SPRING
	clock.season_clock = Clock.DAYS_PER_SEASON * 0.9
	for i in 1000:
		storms.step(Storms.TICK, at)
	_check(w.tree_fruits.get(col, 0) == 0, "no fruit falls before it is ripe")
	clock.season = 1
	clock.season_clock = Clock.DAYS_PER_SEASON * 0.95
	for i in 3000:
		storms.step(Storms.TICK, at)
	s.fruit_drop = rate
	var fallen := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == s.fruit:
				fallen += WorldActions.count(d)
	var ripe := roundi(s.fruits * Bushes.BERRY_AMOUNT[1])
	_check(fallen > 0 and fallen == w.tree_fruits.get(col, 0) and fallen <= ripe,
		"ripe fruit falls by itself, no more than hangs on the tree (%d of %d)" % [fallen, ripe])
	w.tree_fruits[col] = ripe
	_check(not actions.drop_fruit(col, at, 0.0), "and none once it is all gone")


func _test_wind_seeds() -> void:
	var w := WorldData.new(40, Vector2i(64, 32))
	for z in 32:
		for x in 64:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	# Bare ground from x 20 to 29 on rows 4..11: the wind blows east.
	for z in range(4, 12):
		for x in range(20, 30):
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	var clock := Clock.new()
	clock.world = w
	clock.season = 1
	clock.wind_angle = 0.0
	var actions := WorldActions.new(w, clock, Rules.new())
	_check(actions.blow_seeds(21, 6, Vector2.RIGHT, 4) and w.get_cell(21, 1, 6) == Mat.GRASS, "bare ground downwind of grass grows over")
	_check(not actions.blow_seeds(28, 6, Vector2.RIGHT, 4) and w.get_cell(28, 1, 6) == Mat.DIRT,
		"bare ground with bare ground upwind stays bare")
	_check(not actions.blow_seeds(28, 6, Vector2.LEFT, 4) or w.get_cell(28, 1, 6) == Mat.GRASS, "and grows over from the other side")
	var cut := Vector3i(-1, -1, -1)
	for z in range(16, 32):
		for x in range(8, 64):
			if cut.x < 0 and Grass.flower_clump(x - 1, z) > 0.0 and Grass.flower_clump(x, z) == 0.0:
				cut = Vector3i(x, 1, z)
	_check(cut.x >= 0, "a clump of flowers lies in the meadow")
	if cut.x >= 0 and Plants.FLOWERS != "":
		w.set_turf(cut, "")
		_check(actions.blow_seeds(cut.x, cut.z, Vector2.RIGHT, 4) and w.turf_at(cut) == Plants.FLOWERS,
			"grass cut short downwind of flowers gets a flower")
	# A grown tree's seed blows off downwind to take root as its sapling.
	var sp := Trees.first(Trees.BROAD)
	Growth.place(w, 41, 2, 25, sp, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rooted := false
	for i in 20:
		rooted = rooted or actions.blow_tree_seed(Vector2i(41, 25), Vector2.RIGHT, rng)
	var east := 0
	for key: Vector2i in w.fields:
		for c: Vector3i in w.fields[key]:
			if c.x > 41 + 2:
				east += 1
	_check(rooted and east > 0, "a tree's seed blows off downwind and takes root (%d)" % east)
	var storms := Storms.new(w, clock, actions)
	clock.storm_wind = Storms.FULL
	clock.time_speed = 20.0
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	for i in 200:
		storms.step(Storms.TICK, Vector3(24.5, 2.0, 8.5) * WorldData.CELL)
	var bare := 0
	for z in range(4, 12):
		for x in range(20, 30):
			if w.get_cell(x, 1, z) == Mat.DIRT:
				bare += 1
	_check(bare < 40, "a windy day greens bare ground over (%d of 80 left)" % bare)


## Mushrooms that come up after rain (Clock.shrooms) do not grow while it rains, grow on
## the soaked ground once it stops, and wither when it has dried; none in winter.
func _test_shrooms() -> void:
	var w := WorldData.new(40, Vector2i(16, 16))
	var clock := Clock.new()
	clock.world = w
	clock.weather_auto = false
	clock.season = 1
	_check(clock.shrooms == 0.0, "no mushrooms before any rain")
	clock.weather = Clock.RAIN
	clock.rain = 0.5
	clock._grow_shrooms(0.1, false)
	_check(clock.soak > 0.0 and clock.shrooms == 0.0, "rain soaks the ground, nothing grows while it falls")
	clock.weather = Clock.CLEAR
	clock.rain = 0.0
	clock._grow_shrooms(Clock.SHROOM_GROW, false)
	_check(clock.shrooms == 1.0, "after the rain they come up in half a day")
	clock._grow_shrooms(Clock.SOAK_DAYS + Clock.SHROOM_FADE, false)
	_check(clock.shrooms == 0.0 and clock.soak == 0.0, "the ground dries and they wither")
	clock.shrooms = 1.0
	clock._grow_shrooms(Clock.SHROOM_FADE, true)
	_check(clock.shrooms == 0.0, "the frost takes them")
	var saved := Clock.new()
	clock.shrooms = 0.6
	clock.soak = 1.0
	saved.from_dict(clock.to_dict())
	_check(is_equal_approx(saved.shrooms, 0.6) and is_equal_approx(saved.soak, 1.0), "they are kept in the save")
	# The weather and what it left on the ground are kept too (2026-11-27 audit GAME-12, the
	# owner's pick): a reload in winter keeps its snow cover and its snowfall.
	var snowy := Clock.new()
	snowy.season = Clock.WINTER
	snowy.set_weather(Clock.WEATHERS.map(func(w: Dictionary) -> String: return w.id).find("snow"), true)
	snowy.weather_left = 0.2
	snowy.snowing = 0.8
	snowy.snow = 0.9
	snowy.wet = 0.3
	snowy.puddles = 0.4
	snowy.dripping = 0.6
	snowy.clouds = 0.85
	var back := Clock.new()
	back.from_dict(JSON.parse_string(JSON.stringify(snowy.to_dict())))
	_check(back.weather == snowy.weather and is_equal_approx(back.weather_left, 0.2) and is_equal_approx(back.snowing, 0.8)
		and is_equal_approx(back.snow, 0.9) and is_equal_approx(back.wet, 0.3) and is_equal_approx(back.puddles, 0.4)
		and is_equal_approx(back.dripping, 0.6)
		and is_equal_approx(back.clouds, 0.85), "the weather, its snowfall and the snow lying are kept in the save: %s" % [snowy.to_dict()])
	var odd := Clock.new()
	odd.from_dict({"weather": "nonsense", "snow": 7.0, "weather_left": -3.0})
	_check(odd.weather == Clock.CLEAR and odd.snow == 1.0 and odd.weather_left > 0.0, "a save's odd weather is read safely")


## A storm washes things up on the sea's sandy shore (Storms.wash_up, each item's
## `washes_up`): on the sand by the sea's water only, never inland, no more than
## WASH_MOST a chunk; a calm washes nothing up, and the sea takes them back in their
## `washed_days` (WorldActions.expire_sacks).
func _test_wash_up() -> void:
	var w := WorldData.new(8, Vector2i(48, 32))
	w.sea_level = 2
	for z in 32:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.STONE)
			w.set_cell(x, 2, z, Mat.BEACH if x < 16 else Mat.WATER)
			if x >= 16:
				w.chunk_at(x, z).natural[(2 << WorldData.LAYER_SHIFT) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] \
					|= WorldData.SEA_WATER
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	_check(Storms.shore(w, 14, 5) and not Storms.shore(w, 6, 5) and not Storms.shore(w, 20, 5),
		"the shore is the sand by the sea's water, not the sand inland nor the water")
	_check(not Items.washed_up().is_empty(), "some things wash up")
	var clock := Clock.new()
	clock.world = w
	clock.season = Clock.WINTER
	var actions := WorldActions.new(w, clock, Rules.new())
	var storms := Storms.new(w, clock, actions)
	clock.time_speed = 20.0
	var at := Vector3(12.5, 3.0, 8.5) * WorldData.CELL
	for i in 400:
		storms.step(Storms.TICK, at)
	_check(w.drops.is_empty(), "a calm washes nothing up")
	clock.storm_wind = Storms.FULL
	for i in 3000:
		storms.step(Storms.TICK, at)
	var washed := 0
	var inland := 0
	var most := 0
	for key: Vector2i in w.drops:
		var here := 0
		for d: Array in w.drops[key]:
			if WorldActions.washed(d):
				washed += 1
				here += 1
				if d[1].x / WorldData.CELL < 16.0 - Storms.WASH_REACH - 0.01:
					inland += 1
		most = maxi(most, here)
	_check(washed > 0 and inland == 0, "a storm washes things up on the shore only (%d, %d inland)" % [washed, inland])
	_check(most <= Storms.WASH_MOST, "no more than WASH_MOST a chunk (%d)" % most)
	actions.expire_sacks(clock.now() + 61.0, [])
	_check(w.drops.is_empty(), "the sea takes them back in their time")


## Lightning and the forest fire (Wildfire): a dry summer's fire set in a wood creeps
## through the trees and the grass, burns trees down to their stumps with charcoal by them
## and scorches the grass, keeps off claimed land and away from a thing set down, burns
## no more than MOST_BURNING columns at once and dies out by itself; rain puts it out;
## lightning strikes in a thunderstorm; scorched ground grows back.
func _test_wildfire() -> void:
	var w := WorldData.new(40, Vector2i(80, 48))
	for z in 48:
		for x in 80:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.set_natural(x, 0, z, true)
			w.set_natural(x, 1, z, true)
	var sp := Trees.first(Trees.BROAD)
	var trees: Array[Vector2i] = []
	for z in range(5, 44, 4):
		for x in range(5, 76, 4):
			Growth.place(w, x | 1, 2, z | 1, sp, 1.0)
			if Growth.standing_look(w, Vector2i(x | 1, z | 1)) >= 0:
				trees.append(Vector2i(x | 1, z | 1))
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var clock := Clock.new()
	clock.world = w
	clock.season = 1
	clock.wet = 0.0
	clock.rain = 0.0
	clock.storm_wind = 1.0
	clock.wind_angle = 0.0
	var actions := WorldActions.new(w, clock, Rules.new())
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	var claimed := Vector2i(69, 25)
	t.add_claim(1, {"cell": Vector3i(claimed.x, 2, claimed.y)}, "Аня")
	actions.territory = t
	var placed := _placed(w)
	var kept := Vector2i(41, 41)
	placed.put("tools:chest", Vector3i(kept.x + 1, 2, kept.y))
	var fire := Wildfire.new(w, clock, actions)
	fire.placed = placed
	var told := {}
	actions.fire_changed.connect(func(col: Vector2i, f: Array) -> void: told[col] = f)
	_check(not fire.ignite(kept) and not fire.ignite(claimed), "no fire by a thing set down nor on claimed land")
	_check(fire.ignite(Vector2i(13, 25), true) and told.get(Vector2i(13, 25), []) == [Wildfire.TREE, 2, true],
		"a tree catches fire, and the clients are told")
	var at := Vector3(40.5, 2.0, 25.5) * WorldData.CELL
	var most := 0
	for i in 6000:
		fire.step_around(Wildfire.TICK, [at])
		most = maxi(most, fire.burning.size())
		if fire.burning.is_empty():
			break
	var burnt := 0
	for c in trees:
		if Growth.standing_look(w, c) < 0 and Growth.stump_look(w, c) >= 0:
			burnt += 1
	var scorched := 0
	var scorch := Mat.index("resources:scorched")
	for z in 48:
		for x in 80:
			if w.get_cell(x, 1, z) == scorch:
				scorched += 1
	var coal := 0
	for key in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == "materials:charcoal":
				coal += 1
	_check(burnt > 3 and burnt < trees.size(), "the fire burns some of the wood down to stumps (%d of %d)" % [burnt, trees.size()])
	_check(scorched > 20 and w.scorch_at(Vector2i(13, 25)) != null, "it scorches the grass (%d columns)" % scorched)
	_check(coal > 0, "charcoal lies by the burnt trees")
	_check(fire.burning.is_empty() and most <= Wildfire.MOST_BURNING and most > 1,
		"it dies out by itself, never more than MOST_BURNING at once (%d at most)" % most)
	_check(Growth.standing_look(w, kept) >= 0 and Growth.standing_look(w, claimed) >= 0 \
			and w.get_cell(kept.x, 1, kept.y) == Mat.GRASS,
		"the tree by the chest and the one on claimed land stand")
	# Rain puts grass out at once and a tree after QUENCH seconds of it.
	var grass := Vector2i(3, 3)
	_check(fire.ignite(grass) and fire.burning[grass].kind == Wildfire.GRASS, "grass catches fire")
	clock.rain = 1.0
	fire.step_around(Wildfire.TICK, [at])
	_check(not fire.burning.has(grass) and w.get_cell(grass.x, 1, grass.y) == Mat.GRASS, "rain puts burning grass out")
	var standing: Vector2i = Vector2i.ZERO
	for c in trees:
		if Growth.standing_look(w, c) >= 0 and c != kept and c != claimed:
			standing = c
	_check(fire.ignite(standing), "a tree catches fire in the rain (lightning)")
	for i in ceili(Wildfire.QUENCH / Wildfire.TICK) + 2:
		fire.step_around(Wildfire.TICK, [at])
	_check(fire.burning.is_empty() and Growth.standing_look(w, standing) >= 0, "the rain puts it out, the tree stands")
	# Lightning in a thunderstorm out of winter.
	var bolts := []
	actions.struck.connect(func(p: Vector3) -> void: bolts.append(p))
	clock.weather = 6
	clock.time_speed = 20.0
	for i in 400:
		fire.step_around(Wildfire.TICK, [at])
	_check(not bolts.is_empty(), "lightning strikes in a thunderstorm (%d)" % bolts.size())
	clock.weather = 0
	# Scorched ground grows back into grass its overgrow_days after the fire; the chunk
	# keeps when it burnt (saved with it).
	var key := WorldData.chunk_key(13, 25)
	var copy := WorldData.new(40, Vector2i(80, 48))
	copy.unpack_chunk(w.pack_chunk(key))
	_check(copy.scorch_at(Vector2i(13, 25)) == w.scorch_at(Vector2i(13, 25)), "a chunk's scorched ground is saved with it")
	# The stages of a burn: an old one with morels, one greening with fireweed, then grass.
	var stages: Array[int] = []
	for i in 4:
		var m: int = w.get_cell(13, 1, 25)
		stages.append(m)
		var days: float = Mat.RECORDS[m].regrow_days if Mat.regrow_to[m] >= 0 else Mat.RECORDS[m].overgrow_days
		clock.day += ceili(days) + 1
		actions.overgrow(key)
		if w.get_cell(13, 1, 25) == Mat.GRASS:
			break
	var old_burn := Mat.index("resources:old_burn")
	var green_burn := Mat.index("resources:green_burn")
	_check(stages == [scorch, old_burn, green_burn] and w.get_cell(13, 1, 25) == Mat.GRASS and w.scorch_at(Vector2i(13, 25)) == null,
		"scorched ground goes through the stages of a burn and grows back: %s" % [stages.map(func(m: int) -> String: return Mat.IDS[m])])
	var morels := 0
	var fireweed := 0
	var grass_plants := 0
	var rng := RandomNumberGenerator.new()
	for i in 400:
		rng.seed = i
		for kind in Grass.kinds(w, 13 + i % 20, 1, 25, old_burn, true, rng):
			morels += 1 if Grass.plant_of(kind) == "plants:morel" else 0
		for kind in Grass.kinds(w, 13 + i % 20, 1, 25, green_burn, true, rng):
			fireweed += 1 if Grass.plant_of(kind) == "plants:fireweed" else 0
		for kind in Grass.kinds(w, 13 + i % 20, 1, 25, Mat.GRASS, true, rng):
			grass_plants += 1 if Grass.plant_of(kind) in ["plants:morel", "plants:fireweed"] else 0
	_check(morels > 10 and fireweed > 100 and grass_plants == 0,
		"morels come up on an old burn, fireweed on a greening one, neither on grass (%d, %d, %d)" % [morels, fireweed, grass_plants])


## The benchmark's forest fire (Wildfire.light_round, hold, put_out; Cheats «wildfire»): the
## trees nearest a column and the grass round them alight, as many as burn at once, none at
## that column or beside it (a body there is thrown back); held, nothing burns out or
## catches however dry it is; put out, nothing burnt and the clients told.
func _test_wildfire_held() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
			w.set_natural(x, 0, z, true)
			w.set_natural(x, 1, z, true)
	var sp := Trees.first(Trees.BROAD)
	for z in range(3, 45, 4):
		for x in range(3, 45, 4):
			Growth.place(w, x, 2, z, sp, 1.0)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	var clock := Clock.new()
	clock.world = w
	clock.season = 1
	clock.wet = 0.0
	clock.rain = 0.0
	var fire := Wildfire.new(w, clock, WorldActions.new(w, clock, Rules.new()))
	var told := {}
	fire.actions.fire_changed.connect(func(col: Vector2i, f: Array) -> void: told[col] = f)
	# A tree stands at the column beside it (23, 23); the nearest beyond are at (27, 23) and (23, 27).
	var me := Vector2i(24, 24)
	var lit := fire.light_round(me, 3, 12)
	var cols: Array = fire.burning.keys()
	var trees := cols.filter(func(c: Vector2i) -> bool: return fire.burning[c].kind == Wildfire.TREE)
	trees.sort()
	_check(lit == Wildfire.MOST_BURNING and cols.size() == lit and trees.size() == 3
		and trees.has(Vector2i(27, 23)) and trees.has(Vector2i(23, 27)) and not fire.burning.has(Vector2i(23, 23))
		and cols.all(func(c: Vector2i) -> bool: return (c - me).length_squared() > 2 and (c - me).length_squared() <= 144)
		and cols.all(func(c: Vector2i) -> bool: return not told.get(c, []).is_empty()),
		"the benchmark's fire: the trees nearest a column, then the grass round, as many as burn at once, none at it or beside it: %d, trees %s" % [lit, trees])
	fire.hold()
	for i in ceili(Wildfire.TREE_BURNS / Wildfire.TICK) + 4:
		fire.step_around(Wildfire.TICK, [Vector3(me.x, 2, me.y) * WorldData.CELL])
	_check(fire.burning.size() == cols.size() and cols.all(func(c: Vector2i) -> bool: return fire.burning.has(c))
		and fire.spent == Wildfire.MOST_BURNT and Growth.standing_look(w, trees[0]) >= 0,
		"held, nothing burns out or catches in a dry summer: %d burning" % fire.burning.size())
	fire.put_out()
	_check(fire.burning.is_empty() and fire.spent == 0.0 and cols.all(func(c: Vector2i) -> bool: return told[c] == [])
		and trees.all(func(c: Vector2i) -> bool: return Growth.standing_look(w, c) >= 0)
		and cols.all(func(c: Vector2i) -> bool: return w.get_cell(c.x, 1, c.y) == Mat.GRASS or w.trees.has(c)),
		"put out, the clients are told and nothing is burnt")


## The weathers to come are rolled ahead (Clock.ahead, ideas queue 2в item 5): the next
## weather is the first of them, a storm ahead is told by a weather vane (storm_in) and
## the rain ahead by the signs of nature (rain_in), the save keeps them, the client's copy
## gets them, and a pinned weather tells nothing.
func _test_forecast() -> void:
	var ids: Array = Clock.WEATHERS.map(func(w: Dictionary) -> String: return w.id)
	var c := Clock.new()
	c.world = WorldData.new(8, Vector2i(16, 16))
	c.step(0.1)
	var reach := c.weather_left
	for a: Array in c.ahead:
		reach += float(a[1])
	_check(reach >= Clock.FORECAST_DAYS, "the weathers to come reach a day ahead: %s" % [c.ahead])
	var next: int = int(c.ahead[0][0])
	var next_days: float = c.ahead[0][1]
	c.weather_left = 0.0
	c.step(0.01)
	_check(c.weather == next and is_equal_approx(c.weather_left, next_days), "the next weather is the first rolled ahead")
	var storm: int = ids.find("storm")
	c.weather = ids.find("clear")
	c.weather_left = 0.2
	c.ahead = [[storm, 0.3]]
	c.step(0.001)
	_check(c.storm_kind == storm and absf(c.storm_in - 0.2) < 0.01 and c.storm_coming(), "a thunderstorm ahead is told: %s in %.2f" % [c.storm_kind, c.storm_in])
	_check(absf(c.rain_in - 0.2) < 0.01 and c.rain_coming(), "its rain is told by the signs of nature")
	c.weather_left = 0.4
	c.step(0.001)
	_check(c.storm_coming() and not c.rain_coming(), "nature shows its signs nearer to the rain than the vane warns")
	var shown := RemoteClock.new()
	shown.from_snapshot(c.snapshot())
	_check(shown.storm_kind == storm and absf(shown.storm_in - c.storm_in) < 0.001 and is_equal_approx(shown.rain_in, c.rain_in),
		"the client's copy gets the forecast")
	Lang.use("en")
	c.storm_wind = 0.8
	c.wind_angle = 0.0
	c.weather_left = 0.2
	c.step(0.001)
	var told := Gathering.vane_reading(c)
	_check(told == "Wind: westerly, moderate\nThunderstorm expected in ~5 h", "a vane tells the wind and the storm: %s" % told)
	var back := Clock.new()
	back.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(back.ahead.size() == c.ahead.size() and int(back.ahead[0][0]) == storm and is_equal_approx(back.ahead[0][1], 0.3),
		"the save keeps the weathers to come: %s" % [back.ahead])
	var odd := Clock.new()
	odd.from_dict({"weather": "clear", "ahead": [["storm", 0.2], ["nonsense", 0.1], "x", ["rain", "y"], ["rain", 9.0]]})
	_check(odd.ahead.size() == 2 and odd.ahead[1][1] <= Clock.WEATHER_DAYS.y, "a save's odd weathers to come are read safely: %s" % [odd.ahead])
	c.set_weather(ids.find("rain"))
	c.step(0.001)
	_check(c.storm_in < 0.0 and c.rain_in < 0.0 and c.storm_kind == -1 and not c.storm_coming(), "a pinned weather tells nothing ahead")
	_check(Gathering.vane_reading(c) == "Wind: westerly, moderate", "then a vane tells only the wind")
	# The weathers rolled into the next season are that season's: no rain at all into winter.
	var late := Clock.new()
	late.season = Clock.AUTUMN
	late.season_clock = late.season_days - 0.01
	late.weather_left = 0.01
	late._fill_ahead()
	_check(late.ahead.all(func(a: Array) -> bool: return Clock.WEATHERS[int(a[0])].chance[Clock.WINTER] > 0.0),
		"the weathers rolled past autumn's end are winter's: %s" % [late.ahead])


## The garden decor (backlog 2г item 4): a wind chime and a sundial are told by their items, the sundial
## tells the hour by day and nothing at night or under thick clouds, and its marks follow the sky's way of the
## sun (the shadow away from it: west at sunrise, north at noon, north-east at sunset; Sky turns its way 25°).
func _test_garden_decor() -> void:
	Lang.use("en")
	_check(PlacedReg.is_chime({"item": "tools:wind_chime"}) and not PlacedReg.is_sundial({"item": "tools:wind_chime"})
		and PlacedReg.is_sundial({"item": "tools:sundial"}) and not PlacedReg.is_chime({"item": "tools:weather_vane"}),
		"a wind chime and a sundial are told by their items")
	_check(ItemsReg.get_item("tools:wind_chime").get("chime", {}).get("gale", 0.0) > ItemsReg.get_item("tools:wind_chime").get("chime", {}).get("calm", 0.0),
		"a chime rings more often in a gale than in a breeze")
	var c := Clock.new()
	c.time_of_day = 14.0 / 24.0
	c.clouds = 0.3
	var told := Gathering.sundial_reading(c, 1.0)
	_check(told == "The shadow points to about 14:00", "a sundial tells the hour: %s" % told)
	c.clouds = 0.95
	_check(Gathering.sundial_reading(c, 1.0) == "No shadow: the clouds hide the sun", "no shadow under thick clouds")
	c.time_of_day = 0.0
	_check(Gathering.sundial_reading(c, 0.0) == "No shadow: the sun is down", "no shadow at night")
	var rise := GardenArt.shadow_way(0.25)
	var noon := GardenArt.shadow_way(0.5)
	var dusk := GardenArt.shadow_way(0.75)
	_check(rise.x < -0.5 and noon.y < -0.8 and dusk.x > 0.2, "the shadow goes west, north, east: %s %s %s" % [rise, noon, dusk])


## The ground blizzard (backlog 2я item 10): a clear, windy winter weather in which no snow falls; the wind drives the
## lying snow, which fills the prints and the trodden paths, holds back who walks against it and chills.
func _test_ground_blizzard() -> void:
	var ids: Array = Clock.WEATHERS.map(func(w: Dictionary) -> String: return w.id)
	var i := ids.find("ground_blizzard")
	var w: Dictionary = Clock.WEATHERS[i]
	_check(w.chance[Clock.WINTER] > 0.0 and w.chance[Clock.SPRING] + w.chance[Clock.SPRING + 1] + w.chance[Clock.SPRING + 2] == 0.0,
		"a ground blizzard comes in winter only")
	var c := Clock.new()
	c.season = Clock.WINTER
	c.set_weather(i)
	c.settle_weather()
	c.snow = 1.0
	_check(c.snowing == 0.0 and c.blown_snow() == 1.0, "no snow falls, the lying one is blown: %.2f" % c.blown_snow())
	var print_life: float = Tracks.LIFE[Tracks.SNOW] / (1.0 + Tracks.FILL * c.snow_fills())
	_check(print_life > 30.0 and print_life < 50.0, "a print in the snow is swept in some 40 s: %.0f" % print_life)
	c.snow = 0.1
	_check(c.blown_snow() == 0.0, "there is nothing to blow while hardly any snow lies")
	c.snow = 1.0
	c.season = Clock.SPRING
	_check(c.blown_snow() == 0.0, "the melting snow of spring is not blown")
	c.season = Clock.WINTER
	c.set_weather(ids.find("snow"))
	c.settle_weather()
	_check(c.blown_snow() == 0.0 and c.snow_fills() == c.snowing, "a quiet snowfall drives none along the ground")
	c.set_weather(ids.find("blizzard"))
	c.settle_weather()
	_check(c.blown_snow() == 1.0 and c.snow_fills() == c.snowing, "in a blizzard it is blown too, the falling snow fills the prints")
	# The cold and the wind of it, by the weather's own wind.
	var world := WorldData.new(8, Vector2i(16, 16))
	c.world = world
	c.set_weather(ids.find("clear"))
	c.settle_weather()
	var still := Warmth.air(world, c, Vector3(2, 1, 2))
	c.set_weather(i)
	c.settle_weather()
	var blown := Warmth.air(world, c, Vector3(2, 1, 2))
	_check(still - blown > 2.0 and still - blown < 4.0, "the open is some 3 degrees colder: %.1f" % (still - blown))
	var copy := RemoteClock.new()
	copy.from_snapshot(c.snapshot())
	copy.snow = 1.0
	_check(copy.season == Clock.WINTER and copy.blown_snow() > 0.9, "the client's copy blows it too: %.2f" % copy.blown_snow())
