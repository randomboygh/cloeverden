extends "res://tests/unit/test_case.gd"
## What falls between the player and the viewer (NearFall): drawn only while it falls, over the whole picture whichever way it
## goes, its way there going round without a jump, and none before a downpour's front.

const NearFall := preload("res://src/client/view/effects/near_fall.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")


class _Rig:
	var image_size := Vector2i(174, 376)
	var turn := 0.0
	var tilt := 0.0


func run() -> void:
	_test_box()
	_test_falls()
	_test_wraps()
	_test_front()
	_test_setting()


## Every corner of the picture lies in the box along and across any way.
func _test_box() -> void:
	var seen := Vector2(11.0, 23.5)
	for i in 16:
		var way := Vector2.from_angle(i * TAU / 16.0)
		var half := NearFall.box_of(seen, way) * 0.5
		for k in 4:
			var corner := Vector2(seen.x * (0.5 if k & 1 else -0.5), seen.y * (0.5 if k & 2 else -0.5))
			_check(absf(corner.dot(way)) < half.x and absf(corner.dot(way.orthogonal())) < half.y, "the box holds the picture, falling along %s" % way)


func _test_falls() -> void:
	var rig := _Rig.new()
	for kind: String in NearFall.KINDS:
		var falls = NearFall.new(kind)
		falls.update(0.1, 0.0, Vector2.ZERO, Vector2(0.0, 10.0), 1.0, rig)
		_check(not falls.visible, "%s: nothing is drawn while none falls" % kind)
		for i in 20:
			falls.update(0.1, 0.5, Vector2.ZERO, Vector2(0.0, 10.0), 1.0, rig)
		_check(falls.visible and is_equal_approx(falls._mat.get_shader_parameter("share"), 0.5), "%s: half as hard, half as many" % kind)
		for i in 20:
			falls.update(0.1, 0.0, Vector2.ZERO, Vector2(0.0, 10.0), 1.0, rig)
		_check(not falls.visible, "%s: gone when it stops" % kind)
		falls.held = true
		falls.update(0.1, 0.0, Vector2.ZERO, Vector2(0.0, 10.0), 1.0, rig)
		_check(falls.visible, "%s: the benchmark holds it in any weather" % kind)
		falls.free()


## Where one is after `gone` starts anew is where it would have been: a pace is a whole number of eighths.
func _test_wraps() -> void:
	for eighths in [8, 13, 25]:
		var turns: float = NearFall.WRAP * eighths / 8.0
		_check(is_equal_approx(fposmod(turns, 32.0), 0.0), "no jump at %d eighths" % eighths)


## The line of the front told to the shader lies over the same ground as the clock's, at any turn and tilt.
func _test_front() -> void:
	var rig := _Rig.new()
	for i in 8:
		PixelView.set_view(i * PixelView.TURN_STEP, 0.25 * (i % 3))
		var falls = NearFall.new("rain")
		var way := Vector2.from_angle(0.7)
		var on := Vector3(way.x, 0.0, way.y) * 40.0 + Vector3(-way.y, 0.0, way.x) * 9.0 + Vector3(0.0, 12.0, 0.0)
		falls.update(0.1, 1.0, Vector2.ZERO, Vector2(0.0, 10.0), 1.0, rig, Vector3(way.x, way.y, 40.0), 12.0)
		var front: Vector3 = falls._mat.get_shader_parameter("rain_front")
		var drawn := PixelView.shear(on)
		_check(absf(Vector2(drawn.x, drawn.z).dot(Vector2(front.x, front.y)) - front.z) < 0.01, "turned %d eighths, the line is where it was" % i)
		falls.free()
	PixelView.set_view(0.0, 0.0)


## «Объёмные осадки»: on by default whatever the quality; off, the small flakes round the player still fall, the near ones do not.
func _test_setting() -> void:
	var settings = load("res://src/client/ui/settings/settings.gd")
	_check(settings.DEFAULTS.deep_fall == true, "on by default")
	for q: Dictionary in settings.QUALITIES:
		_check(not q.has("deep_fall"), "no preset of quality switches it")
	var snow = load("res://src/client/view/effects/snowfall.gd").new()
	for deep in [true, false]:
		snow.deep = deep
		snow.update(0.1, 0.6, Vector2.ZERO, 0.0, Vector2(0.1, 0.0), _Rig.new())
		_check(snow.visible and (snow._mat.get_shader_parameter("near_share") > 0.0) == deep, "near flakes with the setting %s" % deep)
	snow.free()
