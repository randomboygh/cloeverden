extends "res://tests/unit/test_case.gd"
## The camera: its smooth turn, the first-person view and its drift.

const CameraRig := preload("res://src/client/view/camera_rig.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")


class _FakeSettings:
	var values := {"camera_turn": 0, "camera_tilt": 0}
	func save() -> void:
		pass

	func value(key: String, default: Variant = null) -> Variant:
		return values.get(key, default)


class _FakeCharacter:
	var vitals := Vitals.new()
	var vessel := 0
	var riding := ""

	func asleep() -> bool:
		return vitals.asleep


class _FakeGame:
	var settings := _FakeSettings.new()
	var player := Node3D.new()
	var chunks = null
	var effects = null
	var character := _FakeCharacter.new()


class _FakeFigure:
	extends Node3D
	var drawn := true
	var look_way := Vector2.ZERO

	func set_drawn(on: bool) -> void:
		drawn = on


func run() -> void:
	_test_camera_spin()
	_test_camera_taps()
	_test_first_person()
	_test_camera_drift()
	_test_eye_height()
	# The view from above as the other files expect it (the runner would put it back too).
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## The first-person view: a perspective camera with no shear, turned by swipes (look_by)
## within PITCH_MAX, the figure not drawn; off, the view from above as it was set.
func _test_first_person() -> void:
	var game := _FakeGame.new()
	game.player.free()
	game.player = _FakeFigure.new()
	var rig = CameraRig.new(game)
	rig.camera = Camera3D.new()
	rig.look_at_player()
	rig.set_first_person(true)
	_check(rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and PixelView.slope == 0.0
		and PixelView.squash == 1.0, "first person: a perspective camera and no shear")
	_check(PixelView.shear(Vector3(1.0, 3.0, 2.0)).is_equal_approx(Vector3(1.0, 3.0, 2.0)), "nothing is moved by its height")
	_check(not game.player.drawn and game.player.look_way.is_equal_approx(PixelView.up), "the figure is not drawn and faces the look")
	rig.look_by(Vector2(PI / 2.0, 0.0))
	_check(PixelView.up.is_equal_approx(Vector2(1.0, 0.0)), "a swipe to the left of a quarter turn looks east: %s" % PixelView.up)
	rig.look_by(Vector2(0.0, -10.0))
	_check(is_equal_approx(rig.look_pitch, CameraRig.PITCH_MAX), "looking up stops at PITCH_MAX")
	rig.turn_by(2)
	_check(PixelView.up.is_equal_approx(Vector2(0.0, -1.0)), "the turn buttons turn the look: %s" % PixelView.up)
	var ahead: Vector2 = PixelView.world_dir(Vector2(0.0, -1.0))
	_check(ahead.is_equal_approx(PixelView.up), "the stick pushed up walks the way the eyes look")
	rig.set_first_person(false)
	_check(rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL and PixelView.slope == 1.0 and game.player.drawn,
		"off, the view from above again")
	rig.camera.free()
	game.player.free()
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## Left alone a minute the view drifts round the player by itself; any input stops it
## and it settles on a step. Short of sleep it does not turn: the picture swims instead.
func _test_camera_drift() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	rig.look_at_player()
	game.character.vitals.energy = 0.0
	for i in 90:
		rig._tire(1.0 / 30.0)
		rig._glide(1.0 / 30.0)
	_check(rig.turn == 0.0, "short of sleep the view stays as it was set")
	_check(rig.sway > 0.0 and rig.drowsiness() == 1.0, "and the picture swims: %.3f" % rig.sway)
	game.character.vitals.energy = Vitals.MAX
	for i in 300:
		rig._tire(1.0 / 30.0)
	_check(rig.sway == 0.0, "rested, the picture is still again")
	rig.idle = CameraRig.IDLE_TIME - 1.0
	for i in 30:
		rig._tire(1.0 / 30.0)
		rig._glide(1.0 / 30.0)
	_check(rig.turn == 0.0, "a second short of a minute alone, the view still stays")
	for i in 150:
		rig._tire(1.0 / 30.0)
		rig._glide(1.0 / 30.0)
	_check(rig.turn > 0.05 and rig.turn < CameraRig.DRIFT_RATE * 5.1, "left alone a minute it drifts round, slowly: %.3f" % rig.turn)
	var first: Vector2 = PixelView.box_views[0][0]
	var last: Vector2 = PixelView.box_views[-1][0]
	_check(PixelView.box_views.size() > 1 and absf(first.angle_to(last)) >= CameraRig.SPIN_AHEAD - 0.001
		and absf(first.angle_to(last)) <= CameraRig.SPIN_AHEAD + 0.001, "drifting, the culling boxes hold the views a way ahead")
	game.player.position.x += 1.0
	rig._tire(1.0 / 30.0)
	_check(rig.idle == 0.0, "the player walking is not being left alone")
	rig.idle = CameraRig.IDLE_TIME + 10.0
	rig._glide(1.0 / 30.0)
	rig.wake()
	for i in 120:
		rig._glide(1.0 / 30.0)
	_check(rig.turn == posmod(rig.turn_steps, CameraRig.TURNS) * CameraRig.TURN_STEP, "on any input it settles on a step: %.3f" % rig.turn)
	# Stopped, it starts again after the next minute alone, though the body bobs a hair
	# at a time and the mouse twitches a pixel.
	var settled: float = rig.turn
	var twitch := InputEventMouseMotion.new()
	twitch.relative = Vector2(1.0, 0.0)
	var t := 0.0
	while t < CameraRig.IDLE_TIME + 3.0:
		rig._tire(1.0 / 30.0)
		rig._glide(1.0 / 30.0)
		game.player.position += Vector3(0.002 * sin(t * 7.0), 0.01 * sin(t * 3.0), 0.0)
		rig.wake(twitch)
		t += 1.0 / 30.0
	_check(rig.is_drifting() and rig.turn != settled, "after the next minute alone it drifts again: idle %.1f" % rig.idle)
	var shove := InputEventMouseMotion.new()
	shove.relative = Vector2(20.0, 0.0)
	rig.wake(shove)
	rig._glide(1.0 / 30.0)
	_check(not rig.is_drifting(), "a real move of the mouse stops it again")
	game.player.free()


## The camera follows the player's height more slowly than across: a step down a level (off a bank into a river,
## walking south: in the 3/4 view the drop and the walk both move the player down the screen) does not jerk the
## picture, and a long fall keeps the player within EYE_LAG on screen.
func _test_eye_height() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	game.player.position = Vector3(3.0, 12.0, 5.0)
	rig.look_at_player()
	_check(rig.eye_y == 12.0, "set over the player, the camera is at the feet' height")
	game.player.position.y = 11.5
	var most := 0.0
	var last: Vector2 = PixelView.screen_plane(rig._eye())
	for i in 30:
		rig.ease_eye(1.0 / 30.0)
		var now: Vector2 = PixelView.screen_plane(rig._eye())
		most = maxf(most, now.distance_to(last))
		last = now
	_check(most < 0.5 * CameraRig.EYE_EASE / 30.0 + 0.001, "a drop of a level is followed over frames, not at once: %.3f a frame" % most)
	_check(absf(rig.eye_y - 11.5) < 0.05, "and caught up within a second: %.3f" % rig.eye_y)
	for i in 30:
		game.player.position.y -= 0.5
		rig.ease_eye(1.0 / 30.0)
		_check(rig.eye_y - game.player.position.y <= CameraRig.EYE_LAG + 0.0001, "a long fall keeps the player on screen")
	game.player.position.y = 40.0
	rig.jump_to_player()
	_check(rig.eye_y == 40.0, "a teleport puts the camera at the new height at once")
	game.player.free()


## Taps on a turn button in quick succession turn the view on evenly: no frame turns it
## faster than TURN_SPEED, its pace never leaps from one frame to the next (an ease by
## the share of the way left jumped to full speed at each tap, 2026-12-04), and a long
## frame does not carry it past the step set.
func _test_camera_taps() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	rig.look_at_player()
	var dt := 1.0 / 60.0
	var was: float = rig.turn
	var pace := 0.0
	var fastest := 0.0
	var leap := 0.0
	for i in 120:
		if i % 6 == 0 and i < 48:
			rig.hold_turn(1)
			rig.release_turn(1)
		rig._glide(dt)
		var now: float = angle_difference(was, rig.turn) / dt
		fastest = maxf(fastest, absf(now))
		leap = maxf(leap, absf(now - pace))
		pace = now
		was = rig.turn
	_check(fastest <= CameraRig.TURN_SPEED + 0.01, "taps in a row never turn it faster than TURN_SPEED: %.2f" % fastest)
	_check(leap < 1.5, "its pace changes a little a frame, not by leaps: %.2f rad/s" % leap)
	_check(rig.turn == posmod(8, CameraRig.TURNS) * CameraRig.TURN_STEP or rig.turn == 0.0,
		"eight taps settle a whole turn round: %.3f" % rig.turn)
	rig.turn_by(1)
	rig._glide(0.5)
	_check(rig.turn <= CameraRig.TURN_STEP + 0.0001, "a long frame does not carry it past the step: %.3f" % rig.turn)
	game.player.free()
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## A turn button held turns the camera on smoothly; let go, it settles on the nearest step.
func _test_camera_spin() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	rig.look_at_player()
	rig.hold_turn(1)
	_check(rig.turn_steps == 1 and not rig.is_spinning(), "a tap turns the camera a step")
	rig.release_turn(1)
	for i in 60:
		rig._glide(1.0 / 30.0)
	_check(rig.turn == CameraRig.TURN_STEP, "a tap glides to the step and stops there")
	rig.hold_turn(1)
	var t := 0.0
	while t < 1.5:
		rig._glide(1.0 / 30.0)
		t += 1.0 / 30.0
	_check(rig.is_spinning() and rig.turn > 2.0 * CameraRig.TURN_STEP + 0.3, "held, the camera turns on past the step")
	# Turning on, the culling boxes hold the views from here SPIN_AHEAD on, not all round
	# (that drew twice the chunks), and are fitted again as the view gets past them.
	var ahead := func() -> bool:
		var first: Vector2 = PixelView.box_views[0][0]
		var last: Vector2 = PixelView.box_views[-1][0]
		var now: Vector2 = PixelView.view_of(rig.turn, rig.tilt)[0]
		var ends := now.angle_to(first) >= -0.001 and now.angle_to(last) <= 0.001
		return PixelView.box_views.size() <= ceili(CameraRig.SPIN_AHEAD / CameraRig.BOX_STEP) + 1 and ends \
			and absf(first.angle_to(last)) <= CameraRig.SPIN_AHEAD + 0.001
	_check(ahead.call(), "turning on, the culling boxes hold the views a little way ahead")
	var boxes: Array = PixelView.box_views
	while t < 3.0:
		rig._glide(1.0 / 30.0)
		t += 1.0 / 30.0
	_check(not is_same(boxes, PixelView.box_views) and ahead.call(), "turning on past them, the boxes are fitted again ahead")
	var nearest := roundi(rig.turn / CameraRig.TURN_STEP)
	rig.release_turn(1)
	for i in 90:
		rig._glide(1.0 / 30.0)
	_check(not rig.is_spinning() and rig.turn == posmod(nearest, CameraRig.TURNS) * CameraRig.TURN_STEP
		and PixelView.box_views.size() == 1, "let go, the camera settles on the nearest step")
	_check(game.settings.values.camera_turn == posmod(nearest, CameraRig.TURNS), "the step settled on is kept")
	game.player.free()
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]
