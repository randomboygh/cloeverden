extends "res://tests/unit/test_case.gd"
## Steam after a summer rain (SummerSteam): when there is some, the mushrooms that grow faster in it, the animals that
## notice a person nearer, and where its veils stand (Steam).

const SummerSteam := preload("res://src/shared/game/nature/summer_steam.gd")
const Steam := preload("res://src/client/view/effects/steam.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")


class _Fx:
	var enabled := true
	var _light_given := 1.0


class _Player:
	var position := Vector3(4.0, 5.0, 4.0)


class _View:
	var cam_target := Vector2(4.0, 4.0)
	var image_size := Vector2i(174, 376)


class _Game:
	var world
	var player := _Player.new()
	var view := _View.new()


func run() -> void:
	_test_when()
	_test_mushrooms()
	_test_notice()
	_test_veils()


## A summer day right after a rain, the sky clear.
func _after_rain() -> Clock:
	var clock := Clock.new()
	clock.world = WorldData.new(8, Vector2i(16, 16))
	clock.season = 1
	clock.time_of_day = 0.5
	clock.set_weather(Clock.WEATHERS.find_custom(func(w: Dictionary) -> bool: return w.id == "clear"), true)
	clock.settle_weather()
	clock.dripping = 1.0
	return clock


func _test_when() -> void:
	var clock := _after_rain()
	_check(SummerSteam.strength(clock) > 0.9, "the sun after a summer rain: steam")
	for change: Array in [["season", 0], ["season", 3], ["dripping", 0.0], ["clouds", 0.9], ["rain", 0.5], ["time_of_day", 0.0], ["storm_wind", 2.0]]:
		clock = _after_rain()
		clock.set(change[0], change[1])
		_check(SummerSteam.strength(clock) < 0.01, "no steam with %s %s" % change)


func _test_mushrooms() -> void:
	var grown := []
	for season in [1, 0]:
		var clock := _after_rain()
		clock.season = season
		# The default day of 40 minutes.
		clock.time_speed = 0.1
		clock.soak = Clock.SOAK_DAYS
		clock.shrooms = 0.0
		for i in 1500:
			clock._change_weather(0.1)
		grown.append(clock.shrooms)
	_check(grown[0] > grown[1] + 0.4 and grown[0] <= 1.0, "mushrooms make up much of their growth in the steam: %s" % [grown])


func _test_notice() -> void:
	var clock := _after_rain()
	var w := WorldData.new(8, Vector2i(16, 16))
	_check(absf(SummerSteam.hides(clock, w, Vector3.ONE) - SummerSteam.HIDES) <= 0.03, "an animal notices one in the steam from nearer")
	clock.dripping = 0.0
	_check(absf(SummerSteam.hides(clock, w, Vector3.ONE) - 1.0) <= 0.001, "and from as far as ever without it")
	_check(absf(SummerSteam.hides(null, w, Vector3.ONE) - 1.0) <= 0.001, "and where there is no clock")


func _test_veils() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.GRASS)
	# A step of the land two cells deep.
	for x in range(4, 12):
		for z in [6, 7]:
			w.set_cell(x, 1, z, Mat.GRASS)
	var game := _Game.new()
	game.world = w
	var steam := Steam.new(game, _Fx.new())
	steam._ready()
	steam._up = PixelView.up
	var far := Vector2i(roundi(PixelView.up.x), roundi(PixelView.up.y))
	_check(steam._edge(8, 6, far) == Steam.LEDGE, "a veil on the far edge of a step")
	_check(steam._edge(8, 7, far) == Vector2.ZERO, "none in the middle of it")
	_check(steam._edge(8, 12, far) == Vector2.ZERO, "none on level grass")
	var clock := _after_rain()
	# Looked for while it still rains; then it grows out of the ground, never all at once.
	clock.rain = 0.8
	for i in 100:
		steam.update(0.02, clock, false)
	_check(not steam.wisps.visible, "none while it rains")
	clock.rain = 0.0
	var most := 0.0
	for i in 400:
		var was: float = steam._shown
		steam.update(0.02, clock, false)
		most = maxf(most, absf(steam._shown - was))
	_check(most < 0.01 and steam._shown > 0.9, "it comes softly: %.3f a step, %.2f in the end" % [most, steam._shown])
	_check(steam.wisps.visible and steam.wisps.multimesh.instance_count >= 8, "the veils are laid: %d" % steam.wisps.multimesh.instance_count)
	clock.dripping = 0.0
	for i in 400:
		steam.update(0.02, clock, false)
	_check(not steam.wisps.visible, "gone as the land is dry")
	steam.free()
