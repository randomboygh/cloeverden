extends "res://tests/unit/test_case.gd"
## An eclipse of the sun (Eclipses, backlog 2я item 16): in which years and at what hour it comes, how the light, the cold and the
## animals follow it, what the players are told, the test page's one and what a save keeps.

const Eclipses := preload("res://src/shared/game/nature/eclipses.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const Cheats := preload("res://src/server/cheats.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const SkyScript := preload("res://src/client/view/light/sky.gd")
const Voices := preload("res://src/client/audio/voices.gd")

const ID := "core:eclipse"
const HOUR := 1.0 / 24.0


func run() -> void:
	_test_plan()
	_test_covered()
	_test_effects()
	_test_hour()
	_test_told()
	_test_save()
	_test_called()


## A session of a small world of grass with somebody awake in it, on a clear morning: [LocalHost, Session].
func _game() -> Array:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	var host := LocalHost.new(s)
	host.join()
	host.trust_client()
	host.player.at = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	s.clock.clouds = 0.0
	s.clock.fog = 0.0
	s.clock.time_of_day = 0.42
	return [host, s]


## Looks at the sky so many times.
static func _look(e: Eclipses, times: int) -> void:
	for i in times:
		e.step(Eclipses.LOOK_EVERY)


## The calendar as it is with the eclipse's time open, `part` of it gone.
static func _wait(c: Clock, part: float) -> void:
	c.season_clock = 0.2 * c.season_days
	c.calendar.waiting = [[ID, 0.2 - 0.5 * part, 0.7 - 0.5 * part]]


## Once in three years, each time in another season.
func _test_plan() -> void:
	var good := true
	for seed_value in [1, 77, 1234, 99999]:
		var years := []
		var seasons := []
		for year in 12:
			for season in 4:
				for p: Array in Phenomena.plan(seed_value, year, season):
					if p[0] == ID:
						years.append(year)
						seasons.append(season)
						good = good and p[1] >= 0.0 and p[2] <= 1.0 and p[2] > p[1]
		good = good and years.size() == 4
		for i in range(1, years.size()):
			good = good and years[i] - years[i - 1] == 3 and seasons[i] != seasons[i - 1]
	_check(good, "one comes in three years, never twice running in the same season")
	var r := Phenomena.get_record(ID)
	_check(Phenomena.darkens(r) and not Phenomena.falls(r) and Phenomena.check().is_empty(), "it is no stone from the sky")


## How much of the sun is covered, by the hour.
func _test_covered() -> void:
	var c := Clock.new()
	c.time_of_day = 0.45
	_check(c.eclipse == 0.0 and not c.eclipse_passing(), "no eclipse, a whole sun")
	c.eclipse_days = 2.4 * HOUR
	c.eclipse_dark = 0.9 * HOUR
	var at := func(hours: float) -> float:
		c.eclipse_at = c.now() - hours * HOUR
		return c.eclipse
	_check(at.call(-0.5) == 0.0 and at.call(2.5) == 0.0, "none before the moon's touch nor after it is gone")
	_check(absf(at.call(0.375) - 0.5) < 0.01 and not c.eclipse_passing(), "half of it on the way in")
	_check(at.call(0.8) == 1.0 and at.call(1.6) == 1.0, "whole all through the dark")
	_check(absf(at.call(2.025) - 0.5) < 0.01 and c.eclipse_passing(), "and half on the way out")
	at.call(1.2)
	var copy := RemoteClock.new()
	_check(copy.from_snapshot(c.snapshot()) and copy.eclipse == 1.0, "a client's clock counts the same")


## What follows from the light alone: the dark, the cold, the animals, the fish; what must not take it for a night.
func _test_effects() -> void:
	var c := Clock.new()
	c.time_of_day = 0.5
	c.clouds = 0.0
	var day := c.daylight()
	var air := Warmth.air(null, c, Vector3.ZERO)
	_check(day == 1.0 and AiRules.is_active("animals:hen", day), "noon: hens are up")
	c.eclipse_pin = 0.5
	_check(c.daylight() > 0.75, "half a sun is nearly a day (%.2f)" % c.daylight())
	c.eclipse_pin = 1.0
	_check(absf(c.daylight() - 0.1) < 0.01, "with none it is a deep dusk")
	var colder := air - Warmth.air(null, c, Vector3.ZERO)
	_check(colder > 7.0 and colder < 9.5, "and some eight degrees colder (%.1f)" % colder)
	_check(not AiRules.is_active("animals:hen", c.daylight()) and AiRules.is_active("animals:wolf", c.daylight()),
		"the hens lie down, the wolves get up")
	_check(c.day_part() == "dusk", "the fish take it for the dusk")
	_check(SkyScript.eclipse_sun(0.0) == 1.0 and SkyScript.eclipse_sun(1.0) > 0.0, "the sun is never quite put out")
	_check(SkyScript.umbra_strength(0.93) > 0.9 and SkyScript.umbra_strength(1.0) == 0.0, "the moon's shadow gives way to the dark of the light itself")
	var last := 1.0
	for i in 71:
		var u: float = SkyScript.umbra_strength(0.93 + i * 0.001)
		_check(u <= last, "and never comes back on the way")
		last = u
	var game := _game()
	var s: Session = game[1]
	s.clock.eclipse_pin = 1.0
	_check(not Notice.states(game[0].player, s.clock).night and not s.meteorites.clear_night(), "nobody takes it for a night")
	s.close()


## It waits for a clear day with time enough before the evening and somebody awake; late in its time it is less choosy.
func _test_hour() -> void:
	var game := _game()
	var s: Session = game[1]
	var c: Clock = s.clock
	var e: Eclipses = s.eclipses
	var r := Phenomena.get_record(ID)
	var due := func(part: float) -> bool:
		for i in 6000:
			if e._due(r, part):
				return true
		return false
	_check(due.call(0.1), "it comes on a clear day")
	for t: float in [0.0, 0.2, 0.75, 0.98]:
		c.time_of_day = t
		_check(not due.call(1.0), "not at %.2f of the day" % t)
	for season in 4:
		c.season = season
		for t in 96:
			c.time_of_day = t / 96.0
			if e._due(r, 1.0):
				var over: float = c.sun_time_at(c.time_of_day + (Eclipses.WARNS + r.darkens[0]) * HOUR)
				_check(over < 0.72, "it is over before the evening (season %d, %.2f)" % [season, over])
	c.season = 1
	c.time_of_day = 0.42
	c.clouds = 0.9
	c.weather = Clock.RAIN
	_check(not due.call(0.1) and c.weather == Clock.RAIN, "not under clouds")
	_check(not e._due(r, 0.7) and c.weather == Clock.CLEAR, "late in its time the weather clears for it")
	_check(e._due(r, 0.9), "at the end it comes under any sky")
	game[0].player.vitals.asleep = true
	_check(not due.call(1.0), "but not while everybody sleeps")
	s.close()


## The news come before the moon does; it is met under the open sky, once a year, and the weather holds.
func _test_told() -> void:
	var game := _game()
	var s: Session = game[1]
	var c: Clock = s.clock
	var e: Eclipses = s.eclipses
	_wait(c, 0.7)
	c.weather_left = 0.01
	_look(e, 1)
	c.look_at_calendar()
	_check(c.calendar.runs(ID) and c.eclipse == 0.0 and c.eclipse_at > c.now(), "it is told of before it begins")
	_check(c.weather_left > 3.5 * HOUR and e.came.get(ID) == c.springs, "the weather holds till it is over")
	var knows := Knowledge.new()
	Notice._phenomena(game[0].player, knows, s.world, c)
	_check(not knows.events.has(ID), "nobody has seen it yet")
	c.time_of_day += (Eclipses.WARNS + 1.0) * HOUR
	_look(e, 1)
	_check(c.eclipse == 1.0 and is_equal_approx(c.calendar.wave(ID, c), 1.0), "then the sun is covered")
	Notice._phenomena(game[0].player, knows, s.world, c)
	_check(knows.events.has(ID), "who is out sees it")
	var article := Content.records("guide").filter(func(g: Dictionary) -> bool: return ID in g.get("phenomena", []))
	_check(article.size() == 1 and knows.reads(article[0]), "and its article opens")
	_check(not c.calendar.going(ID, c), "it is news till its middle")
	c.time_of_day += 0.8 * HOUR
	_check(c.calendar.going(ID, c), "and none after")
	c.time_of_day += 0.7 * HOUR
	_look(e, 1)
	c.look_at_calendar()
	_check(c.eclipse_at < 0.0 and not c.calendar.runs(ID), "then it is over")
	c.time_of_day = 0.42
	_wait(c, 1.0)
	_look(e, 50)
	_check(c.eclipse_at < 0.0, "and no other comes that year")
	s.close()


## A save made in the middle goes on; what is wrong in one is left out.
func _test_save() -> void:
	var game := _game()
	var s: Session = game[1]
	var c: Clock = s.clock
	var e: Eclipses = s.eclipses
	_wait(c, 0.7)
	_look(e, 1)
	c.time_of_day += (Eclipses.WARNS + 0.5) * HOUR
	var covered: float = c.eclipse
	var saved: Variant = JSON.parse_string(JSON.stringify(e.to_saved()))
	e.from_saved(null)
	_check(c.eclipse_at < 0.0 and e.came.is_empty(), "a world of before has none")
	e.from_saved(saved)
	_check(absf(c.eclipse - covered) < 0.01 and covered > 0.3 and c.calendar.eclipse == ID and e.came.get(ID) == c.springs,
		"it goes on after a save")
	for bad: Variant in [[], {"came": 3}, {"id": 5, "at": 1}, {"id": ID, "at": "x"}, {"id": ID, "at": INF}, {"id": "biomes:meteorite", "at": c.now()},
			{"id": ID, "at": c.now() + 5.0}, {"id": ID, "at": c.now() - 5.0}, {"came": {ID: "x", "no:such": 1}}]:
		e.from_saved(bad)
		_check(c.eclipse_at < 0.0 and c.calendar.eclipse == "" and e.came.is_empty(), "a save gone wrong gives none: %s" % [bad])
	s.close()


## The test page's one begins at once, by day under a clear sky, and goes when the page lets go of it; the world's own stays.
func _test_called() -> void:
	var game := _game()
	var s: Session = game[1]
	var c: Clock = s.clock
	c.time_of_day = 0.0
	c.clouds = 1.0
	c.weather = Clock.RAIN
	c.weather_auto = true
	Cheats._take_worlds(s, game[0].player, {"phenomenon": ID}, 1.0, {})
	_check(c.eclipse_at >= 0.0 and c.daylight() > 0.9 and c.clouds < Eclipses.CLEAR and c.calendar.pin == "", "it begins by day under a clear sky")
	Cheats._take_worlds(s, game[0].player, {"phenomenon": ""}, 1.0, {})
	_check(c.eclipse_at < 0.0, "and is put off")
	Cheats._take_worlds(s, game[0].player, {"eclipse": 0.6}, 1.0, {})
	_check(is_equal_approx(c.eclipse, 0.6), "the sun held covered")
	Cheats.put_world_back(s, {}, 1.0)
	_check(c.eclipse == 0.0, "and let go")
	_wait(c, 0.7)
	_look(s.eclipses, 1)
	Cheats._take_worlds(s, game[0].player, {"phenomenon": ""}, 1.0, {})
	_check(c.eclipse_at >= 0.0, "the world's own goes on")
	_check(Voices._daybreak(0.3, 0.9), "the cocks greet the morning")
	s.close()
