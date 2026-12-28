extends "res://tests/unit/test_case.gd"
## The falling snow (Snowfall): how many flakes fall and how fast by how hard it snows, the box they fill round the view, and
## that it is only drawn while it falls.

const Snowfall := preload("res://src/client/view/effects/snowfall.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")


class _Rig:
	var image_size := Vector2i(174, 376)
	var turn := 0.0
	var tilt := 0.0


func run() -> void:
	_test_look()
	_test_box()
	_test_falls()
	_test_over()


func _test_look() -> void:
	_check(Snowfall.look_of(0.0).x == 0.0, "none in clear air")
	_check(Snowfall.look_of(0.3).is_equal_approx(Vector2(0.6, 1.0)) and Snowfall.look_of(0.6).is_equal_approx(Vector2(1.0, 1.6)),
		"a light snow is thinner and slower than a snowfall")
	var last := Vector2.ZERO
	for i in 21:
		var look := Snowfall.look_of(i / 20.0)
		_check(look.x >= last.x and look.y >= last.y and look.x - last.x < 0.15, "it sets in bit by bit: %s at %.2f" % [look, i / 20.0])
		last = look


## Every point the view shows, turned any way, up to a flake's height, lies in the box.
func _test_box() -> void:
	var seen := Vector2(11.0, 23.5)
	for i in 8:
		var up: Vector2 = PixelView.view_of(i * PixelView.TURN_STEP, 0.0)[0]
		var half := Snowfall.box_of(seen, up) * 0.5
		var right := Vector2(-up.y, up.x)
		var most := Vector2.ZERO
		for k in 4:
			var corner := right * seen.x * (0.5 if k & 1 else -0.5) + up * seen.y * (0.5 if k & 2 else -0.5)
			most = most.max(corner.abs())
		_check(half.x > most.x and half.y > most.y, "the box holds the view at turn %d: %s over %s" % [i, half, most])


func _test_falls() -> void:
	var snow = Snowfall.new()
	var rig := _Rig.new()
	snow.update(0.1, 0.0, Vector2.ZERO, 0.0, Vector2(0.1, 0.0), rig)
	_check(not snow.visible, "nothing is drawn while none falls")
	snow.update(0.1, 0.3, Vector2.ZERO, 0.0, Vector2(0.1, 0.0), rig)
	var light: int = snow.multimesh.visible_instance_count
	snow.update(0.1, 0.6, Vector2.ZERO, 0.0, Vector2(0.4, 0.0), rig)
	var full: int = snow.multimesh.visible_instance_count
	_check(snow.visible and light > Snowfall.NEAR + 200 and full > light and full <= Snowfall.NEAR + Snowfall.MOST,
		"a phone shows %d flakes of a light snow, %d of a snowfall" % [light, full])
	snow.held = true
	snow.update(0.1, 0.0, Vector2.ZERO, 0.0, Vector2.ZERO, rig)
	_check(snow.visible and snow.multimesh.visible_instance_count == full, "the benchmark holds a snowfall in any weather")
	snow.light_up(0.1, [[Vector3.ONE, 1.0]])
	var power: Vector4 = snow._mat.get_shader_parameter("lamp_power")
	_check(power.x > 1.5 and power.y == 0.0, "a fire lights the flakes at night")
	snow.light_up(1.0, [[Vector3.ONE, 1.0]])
	power = snow._mat.get_shader_parameter("lamp_power")
	_check(power.x == 0.0, "and not by day")
	snow.free()


## The weather's emitters stand over the view however the camera is turned and tilted (PixelView.world_at): turned, the rain fell
## two thousand units away.
func _test_over() -> void:
	var player := Vector3(1328.0, 12.0, 777.0)
	for i in 8:
		PixelView.set_view(i * PixelView.TURN_STEP, 0.25 * (i % 3))
		var view := PixelView.screen_plane(player)
		var top := PixelView.world_at(view, 19.0)
		_check(PixelView.screen_plane(top).distance_to(view) < 0.01 and PixelView.world_at(view, 12.0).distance_to(player) < 0.01,
			"turned %d eighths, what falls starts over the view: %s" % [i, top])
	PixelView.set_view(0.0, 0.0)
