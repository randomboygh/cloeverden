extends "res://tests/unit/test_case.gd"
## Heat lightning (HeatLightning): when it plays and from which side, the storm's own lightning waiting for the front, the
## crops and the fish while it plays, and the flashes on the screen (HeatFlashes).

const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")
const HeatFlashes := preload("res://src/client/view/effects/heat_flashes.gd")
const RemoteClock := preload("res://src/client/net/remote_clock.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const Wildfire := preload("res://src/shared/game/nature/wildfire.gd")
const TURNIP := "plants:turnip"


class _View:
	var perspective := false
	var grade_mat := ShaderMaterial.new()


class _Chunks:
	var indoor := false


class _Player:
	var position := Vector3.ZERO


class _Game:
	var player = _Player.new()
	var view := _View.new()
	var chunks := _Chunks.new()


func run() -> void:
	_test_when()
	_test_front()
	_test_fields()
	_test_flashes()


static func _of(id: String) -> int:
	return Clock.WEATHERS.find_custom(func(w: Dictionary) -> bool: return w.id == id)


## A cloudy summer clock with weather `next` coming in `days`.
func _clock(next := "storm", days := 0.05) -> Clock:
	var clock := Clock.new()
	clock.world = WorldData.new(8, Vector2i(16, 16))
	clock.season = 1
	clock.wind_dir_pin = 0.0
	clock.set_weather(_of("cloudy"), true)
	clock.settle_weather()
	clock.wind_angle = 0.0
	clock.weather_left = days
	clock.ahead = [[_of(next), 0.4], [_of("clear"), 2.0]]
	clock._forecast()
	return clock


func _test_when() -> void:
	var here := Vector3.ZERO
	var clock := _clock()
	var early := HeatLightning.near(clock, here)
	_check(early > 0.0 and HeatLightning.plays(clock), "it plays before a thunderstorm")
	_check(HeatLightning.near(_clock("storm", 0.01), here) > early, "nearer as the storm comes")
	_check(HeatLightning.near(_clock("storm", HeatLightning.FORE + 0.05), here) == 0.0, "not long before it")
	_check(HeatLightning.near(_clock("downpour"), here) == 0.0, "not before a downpour")
	_check(HeatLightning.near(_clock("dry_storm"), here) > 0.0, "before a dry thunderstorm too")
	_check(HeatLightning.side(clock).is_equal_approx(Vector2(-1.0, 0.0)), "from where the wind blows")
	_check(HeatLightning.lure(clock, here) == HeatLightning.LURE and HeatLightning.lure(null, here) == 1.0, "fish come oftener, not without a clock")
	clock.season = 3
	_check(HeatLightning.near(clock, here) == 0.0 and not HeatLightning.plays(clock) and HeatLightning.lure(clock, here) == 1.0, "none in winter")


func _test_front() -> void:
	var who := _Player.new()
	var clock := _clock()
	RainFront.step(clock, 0.1, [who])
	clock.set_weather(_of("storm"))
	RainFront.step(clock, 0.1, [who])
	RainFront.step(clock, 0.1, [who])
	_check(RainFront.on(clock) and HeatLightning.waits(clock, who.position) and HeatLightning.near(clock, who.position) > HeatLightning.FAR,
		"it plays on while the storm's front is on the way")
	var struck := [0]
	var actions := WorldActions.new(clock.world, clock, null)
	actions.struck.connect(func(_at: Vector3) -> void: struck[0] += 1)
	var fire := Wildfire.new(clock.world, clock, actions)
	clock.world.chunk_at(0, 0).final = true
	for i in 3000:
		fire.step_around(Wildfire.TICK + 0.01, [who.position])
	_check(struck[0] == 0, "no lightning strikes there before the front")
	clock.front_gone = RainFront.LEAD
	_check(not HeatLightning.waits(clock, who.position) and HeatLightning.near(clock, who.position) == 0.0 and not HeatLightning.plays(clock),
		"it is over as the front comes")


func _test_fields() -> void:
	var grown := {}
	for next: String in ["storm", "downpour"]:
		var clock := _clock(next)
		for z in 16:
			for x in 16:
				clock.world.set_cell(x, 0, z, Mat.DIRT)
		var actions := WorldActions.new(clock.world, clock, null)
		var bed := Vector3i(4, 0, 4)
		clock.world.set_cell(4, 0, 4, Mat.BED_WET)
		clock.world.set_field(bed, [TURNIP, 0.0, clock.now() + 100.0])
		var who := _Player.new()
		actions.step_fields(1.0, 0.0, [who])
		var was: float = clock.world.field_at(bed)[1]
		for i in 5:
			actions.step_fields(1.0, 0.0, [who])
		grown[next] = (clock.world.field_at(bed)[1] - was) / clock.days(5.0)
	_check(absf(grown.downpour - 1.0) < 0.01, "crops grow as ever before a downpour (%.3f)" % grown.downpour)
	_check(absf(grown.storm - HeatLightning.RIPENS) < 0.01, "and thrice as fast by heat lightning (%.3f)" % grown.storm)


func _test_flashes() -> void:
	var game := _Game.new()
	var flashes := HeatFlashes.new(game)
	flashes.rng.seed = 3
	var clock := RemoteClock.new()
	clock.from_snapshot(_clock().snapshot())
	var most := 0.0
	var dark := 0
	for i in 1800:
		flashes.step(1.0 / 30.0, clock, 0.0)
		most = maxf(most, flashes.glow)
		dark += int(flashes.glow == 0.0)
	_check(most > 0.3 and dark > 900, "flashes with long pauses (%.2f, dark %d of 1800)" % [most, dark])
	game.chunks.indoor = true
	for i in 90:
		flashes.step(1.0 / 30.0, clock, 0.0)
	_check(flashes.glow == 0.0 and game.view.grade_mat.get_shader_parameter("far_flash") == Vector4.ZERO, "none under a roof")
