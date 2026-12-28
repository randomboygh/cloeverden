extends "res://tests/unit/test_case.gd"
## The front of a downpour (RainFront): dry before its line, thrice the rain right behind it, over in the end; the world's
## rain waits for it, a client's copy shows it as the line goes by; and how it wets a body, a fire and a barrel.

const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Nature := preload("res://src/client/audio/nature.gd")
const PlacedReg := preload("res://src/shared/game/placed/placed.gd")


class _Who:
	var position := Vector3.ZERO


func run() -> void:
	_test_front()
	_test_when()
	_test_copy()
	_test_things()


static func _of(id: String) -> int:
	return Clock.WEATHERS.find_custom(func(w: Dictionary) -> bool: return w.id == id)


func _clock(from := "cloudy") -> Clock:
	var clock := Clock.new()
	clock.world = WorldData.new(8, Vector2i(16, 16))
	clock.season = 1
	clock.wind_dir_pin = 0.0
	clock.set_weather(_of(from))
	clock.settle_weather()
	return clock


func _run(clock, seconds: float, who: Array) -> void:
	for i in roundi(seconds * 10.0):
		clock._change_weather(0.1)
		RainFront.step(clock, 0.1, who)


func _test_front() -> void:
	var clock := _clock()
	var who := _Who.new()
	var far := _Who.new()
	far.position = Vector3(5000.0, 0.0, 30.0)
	var all := [who, far]
	_run(clock, 1.0, all)
	_check(not RainFront.on(clock), "no front in a weather without one")
	clock.set_weather(_of("downpour"))
	_run(clock, 10.0, all)
	_check(RainFront.on(clock) and RainFront.rain_share(clock, who.position) == 0.0, "a downpour comes as a front: dry before it")
	_check(clock.felt_at(clock.world, who.position).id == "cloudy" and clock.rain < 0.01 and clock.wet < 0.01, "till it comes the weather is as it was")
	_check(clock.storm_wind > 0.9, "but its wind blows already")
	_run(clock, RainFront.LEAD / RainFront.PACE - 9.0, all)
	_check(RainFront.rain_share(clock, who.position) == RainFront.THICK_RAIN, "right behind the line it rains thrice as hard")
	_check(RainFront.rain_share(clock, Vector3(12.0, 0.0, 0.0)) == 0.0, "a little downwind it is dry still")
	_check(clock.felt_at(clock.world, who.position).id == "downpour", "and the downpour is felt")
	_run(clock, RainFront.THICK / RainFront.PACE + 1.0, all)
	_check(RainFront.rain_share(clock, who.position) == 1.0 and clock.rain > 0.5, "ten seconds later it rains as ever")
	_run(clock, RainFront.APART / RainFront.PACE, all)
	_check(not RainFront.on(clock) and RainFront.rain_share(clock, far.position) == 1.0, "in two minutes it has come to everyone and is over")


func _test_when() -> void:
	var who := [_Who.new()]
	var clock := _clock()
	_run(clock, 0.5, [])
	clock.set_weather(_of("storm"))
	_run(clock, 0.5, [])
	_check(not RainFront.on(clock), "with nobody in the world it simply rains")
	clock = _clock("rain")
	_run(clock, 0.5, who)
	clock.set_weather(_of("downpour"))
	_run(clock, 0.5, who)
	_check(not RainFront.on(clock), "none out of a rain")
	clock = _clock()
	clock.season = 3
	_run(clock, 0.5, who)
	clock.set_weather(_of("downpour"))
	_run(clock, 0.5, who)
	_check(not RainFront.on(clock), "none in winter, when it snows")
	clock = _clock()
	_run(clock, 0.5, who)
	clock.set_weather(_of("storm"))
	_run(clock, 2.0, who)
	_check(RainFront.on(clock), "a thunderstorm has one")
	clock.set_weather(_of("clear"))
	_run(clock, 0.5, who)
	_check(not RainFront.on(clock) and clock.felt_at(clock.world, Vector3.ZERO).id == "clear", "another weather ends it")


## A client's copy: the rain, the haze and the wet of the ground stay as they were till the line is past the player.
func _test_copy() -> void:
	var clock := _clock()
	var who := _Who.new()
	var copy := RemoteClock.new()
	_run(clock, 0.5, [who])
	copy.from_snapshot(clock.snapshot())
	clock.set_weather(_of("downpour"))
	var at := Vector3(40.0, 0.0, 0.0)
	var early := 0.0
	var heard := 0.0
	for i in 200:
		_run(clock, 0.2, [who])
		copy.from_snapshot(clock.snapshot())
		copy.advance(0.2, at)
		if RainFront.ahead(copy, at) > 0.0:
			early = maxf(early, copy.rain + copy.wet + copy.haze)
			heard = Nature.front_heard(copy, at)
	_check(clock.rain > 0.8 and early < 0.02, "a copy shows no rain before the line has come to its player (%.2f)" % early)
	_check(heard > 0.8, "but the front is heard coming (%.2f)" % heard)
	_check(copy.rain > 0.8 and copy.wet > 0.5, "and it rains there once it has gone by (%.2f, %.2f)" % [copy.rain, copy.wet])


## A barrel fills and a fire goes out sooner in the thick of the front, neither before it.
func _test_things() -> void:
	var out := {}
	for place: String in ["before", "thick", "behind"]:
		var clock := _clock("downpour")
		clock.world = WorldData.new(8, Vector2i(16, 16))
		for z in 16:
			for x in 16:
				clock.world.set_cell(x, 0, z, Mat.STONE)
		clock.front_gone = {"before": 5.0, "thick": 60.0, "behind": 200.0}[place]
		clock.front_from = -30.0
		var placed := PlacedReg.new()
		placed.world = clock.world
		placed.clock = clock
		var barrel: Dictionary = placed.put("tools:rain_barrel", Vector3i(4, 1, 4), {})
		var fire: Dictionary = placed.put(PlacedReg.CAMPFIRE, Vector3i(9, 1, 9), {})
		fire.lit = true
		fire.fuel = 1000.0
		var seconds := 0
		while fire.lit and seconds < 200:
			placed.step(1.0, 1.0, 0.0)
			seconds += 1
			if seconds == 5:
				out[place] = [barrel.water]
		out[place].append(seconds)
	_check(out.before[0] == 0.0 and out.before[1] == 200, "before the front a barrel stays empty and a fire burns (%s)" % [out.before])
	_check(absf(out.thick[0] - 3.0 * out.behind[0]) < 0.01 and out.behind[0] > 0.0, "a barrel fills thrice as fast in it (%s, %s)" % [out.thick, out.behind])
	_check(out.thick[1] < out.behind[1] * 0.5, "and a fire goes out sooner")
