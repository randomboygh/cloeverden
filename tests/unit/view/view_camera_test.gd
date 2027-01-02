extends "res://tests/unit/test_case.gd"
## The camera: its smooth turn, the first-person view and its drift.

const CameraRig := preload("res://src/client/view/camera/camera_rig.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const CameraGestures := preload("res://src/client/input/touch/camera_gestures.gd")


class _FakeSettings:
	const PIXEL_SIZES := [0.75, 0.875, 1.0, 1.25, 1.5]
	var values := {"camera_turn": 0, "camera_tilt": 0, "pixel_scale": 2, "auto_quality": true, "camera_gestures": false}
	func save() -> void:
		pass

	func view_pixel() -> float:
		return PIXEL_SIZES[values.pixel_scale]

	func value(key: String, default: Variant = null) -> Variant:
		return values.get(key, default)


class _FakeCharacter:
	var vitals := Vitals.new()
	var vessel := 0
	var riding := ""

	func asleep() -> bool:
		return vitals.asleep


class _FakeGame:
	var ready_to_play := true
	var settings := _FakeSettings.new()
	var player := Node3D.new()
	var chunks = null
	var effects = null
	var character := _FakeCharacter.new()


## A rig with no picture to lay out (zoom_by).
class _ZoomRig:
	extends "res://src/client/view/camera/camera_rig.gd"
	func on_screen_resized() -> void:
		pass


## What CameraGestures asks of the game: the settings, the view, the interface and the controls.
class _GestureGame:
	var settings := _FakeSettings.new()
	var view := _GestureView.new()
	var hud := _GestureHud.new()
	var controls := _GestureControls.new()
	var build = null


class _GestureView:
	var perspective := false
	var zoomed := 0
	func zoom_by(steps: int) -> bool:
		zoomed += steps
		return true
	func twist_start() -> void:
		pass
	func twist_by(_by: float) -> void:
		pass
	func twist_end() -> void:
		pass


class _GestureHud:
	func covers(_pos: Vector2) -> bool:
		return false


class _GestureControls:
	var cancelled := 0
	func cancel_stroke() -> void:
		cancelled += 1
	func dragging() -> Dictionary:
		return {}


class _FakeReeler:
	var body := Body.new()
	var position := Vector3.ZERO


class _FakeFigure:
	extends Node3D
	var drawn := true
	var look_way := Vector2.ZERO

	func set_drawn(on: bool) -> void:
		drawn = on


func run() -> void:
	_test_camera_spin()
	_test_camera_twist()
	_test_pinch_scale()
	_test_gesture_wait()
	_test_camera_taps()
	_test_pixel_grid()
	_test_first_person()
	_test_camera_drift()
	_test_eye_height()
	_test_reel_walls()
	# The view from above as the other files expect it (the runner would put it back too).
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## Two fingers turn the view with them (CameraGestures → twist_start/by/end): it follows
## their turn, the culling boxes ahead the way they turn (fitted again when they turn
## back), and let go it settles on the nearest step.
func _test_camera_twist() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	rig.look_at_player()
	rig.twist_start()
	rig.twist_by(0.5)
	rig._glide(1.0 / 30.0)
	_check(is_equal_approx(rig.turn, 0.5) and rig.is_spinning(), "the view follows the fingers' turn: %.3f" % rig.turn)
	var boxes: Array = PixelView.box_views
	rig.twist_by(-0.2)
	rig._glide(1.0 / 30.0)
	_check(is_equal_approx(rig.turn, 0.3) and not is_same(boxes, PixelView.box_views),
		"turned back, it follows and the boxes are fitted the other way")
	rig.twist_end()
	for i in 90:
		rig._glide(1.0 / 30.0)
	_check(not rig.is_spinning() and rig.turn == 0.0 and PixelView.box_views.size() == 1,
		"let go short of half a step, it settles back on the step: %.3f" % rig.turn)
	rig.twist_start()
	rig.twist_by(0.6)
	rig._glide(1.0 / 30.0)
	rig.twist_end()
	for i in 90:
		rig._glide(1.0 / 30.0)
	_check(rig.turn == CameraRig.TURN_STEP and game.settings.values.camera_turn == 1,
		"let go past half a step, it settles on the next and keeps it")
	game.player.free()
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## Two fingers pinched step the scale setting itself (`pixel_scale`, «Масштаб»), a choice by hand,
## within PIXEL_SIZES.
func _test_pinch_scale() -> void:
	var game := _FakeGame.new()
	var rig = _ZoomRig.new(game)
	var s: _FakeSettings = game.settings
	_check(rig.zoom_by(1) and s.values.pixel_scale == 3 and not s.values.auto_quality,
		"spread, the scale setting steps closer and «Авто» goes off")
	_check(is_equal_approx(rig.target_height, PixelView.TARGET_HEIGHT / 1.25), "the picture follows the setting")
	_check(rig.zoom_by(1) and not rig.zoom_by(1) and s.values.pixel_scale == 4, "it stops at the largest pixel")
	rig.zoom_by(-10)
	_check(s.values.pixel_scale == 0, "pinched, it steps back to the smallest: %d" % s.values.pixel_scale)
	game.player.free()


## The gestures are off by default; on, a finger's press waits WAIT_MS for a second finger, acts after it
## (or as it lifts), and never once the second finger came.
func _test_gesture_wait() -> void:
	var game := _GestureGame.new()
	var g := CameraGestures.new(game)
	var first := InputEventScreenTouch.new()
	first.index = 0
	first.pressed = true
	first.position = Vector2(100, 100)
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.pressed = true
	second.position = Vector2(200, 100)
	_check(not g.hold(first.position) and not g.press(first) and not g.press(second) and not g.active(),
		"off by default: a press acts at once and two fingers move nothing")
	game.settings.values.camera_gestures = true
	_check(g.hold(first.position) and g.due() == null, "on, a press waits")
	g.held_move(Vector2(110, 100))
	g._held.at -= CameraGestures.WAIT_MS
	_check(g.due() == Vector2(110, 100) and g.due() == null, "no second finger in time: it acts once, where the finger is")
	g.hold(first.position)
	_check(g.let_go() == first.position, "a quick tap acts as it lifts")
	g.hold(first.position)
	g.press(first)
	_check(g.press(second) and g.active() and game.controls.cancelled == 1, "a second finger in time: the camera's own")
	_check(g.due() == null and g.let_go() == null, "and the first press never acts")
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(300, 100)
	g.input(drag)
	_check(game.view.zoomed == 1, "spread past PINCH_STEP, the view zooms a step: %d" % game.view.zoomed)
	var up := InputEventScreenTouch.new()
	up.index = 1
	up.pressed = false
	g.input(up)
	_check(not g.active(), "a finger lifted ends the gesture")
	game.settings.values.camera_gestures = false
	game.view.perspective = false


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
	game.character.vitals.spores_in(8.0)
	for i in 30:
		rig._tire(1.0 / 30.0)
	_check(rig.spores.x > 0.3 and rig.spores.y == 1.0 and rig.trip == 0.0, "spores in the eyes: it swims and blurs, no visions: %s" % rig.spores)
	game.character.vitals.spores = 0.0
	for i in 120:
		rig._tire(1.0 / 30.0)
	_check(rig.spores == Vector2.ZERO, "and clears again")
	rig.blur_by_storm(0.1, 1.0)
	_check(rig.storm_blur > 0.0 and rig.storm_blur < 0.2, "a gust blurs the edges little by little: %.2f" % rig.storm_blur)
	for i in 60:
		rig.blur_by_storm(1.0 / 30.0, 1.0)
	_check(rig.storm_blur == 1.0, "up to the whole of it")
	for i in 60:
		rig.blur_by_storm(1.0 / 30.0, 0.0)
	_check(rig.storm_blur == 0.0, "and the storm over, the picture is sharp again")
	game.ready_to_play = false
	rig.idle = CameraRig.IDLE_TIME - 1.0
	for i in 150:
		rig._tire(1.0 / 30.0)
		rig._glide(1.0 / 30.0)
	_check(rig.turn == 0.0 and rig.idle == 0.0, "a world that loads longer than a minute is not left alone: idle %.1f" % rig.idle)
	game.ready_to_play = true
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
	_check(rig.turn == 0.0, "the one it was left at: %.3f" % rig.turn)
	# However far round it went, it comes back the short way; a turn asked by the input that wakes it counts from there.
	for c: Array in [[2, 3.0, 0, 2], [2, 7.0, 0, 2], [6, 5.0, 0, 6], [6, 17.0, 0, 6], [1, 2.6, 1, 2], [0, 4.5, -1, 7]]:
		game.settings.values.camera_turn = c[0]
		rig.look_at_player()
		rig.idle = CameraRig.IDLE_TIME + 10.0
		rig._glide(1.0 / 30.0)
		rig.turn += c[1] * CameraRig.TURN_STEP
		rig._glide(1.0 / 30.0)
		_check(rig.is_drifting() and game.settings.values.camera_turn == c[0], "drifting, the turn set stays as it was: %s" % [c])
		rig.wake()
		if c[2] != 0:
			rig.turn_by(c[2])
		var from: float = rig.turn
		var farthest := 0.0
		for i in 120:
			rig._glide(1.0 / 30.0)
			if not rig.turned():
				farthest = maxf(farthest, absf(rig.turn - from))
		_check(rig.turned() and rig.turn == c[3] * CameraRig.TURN_STEP and game.settings.values.camera_turn == c[3],
			"woken, the view is back at the turn it was left at: %s, %.3f" % [c, rig.turn])
		_check(farthest <= PI + CameraRig.TURN_STEP, "the short way round: %s, %.2f" % [c, farthest])
	game.settings.values.camera_turn = 0
	rig.look_at_player()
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


## Turning, the picture's pixel grid runs through a point by the player (PixelView.grid_origin) and turns round
## them with the view: a tree at the player's feet keeps its pixel against the camera's while the view drifts round
## (on the world's grid, whose plane turns about the world's origin, it jumped a pixel to and fro nearly every
## frame, 2026-12-13). The grid leaves the world's grid and comes back to it on a pixel of it, so nothing jumps as a
## turn starts or settles, and it keeps by the player walking while the view spins.
func _test_pixel_grid() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	game.player.position = Vector3(123.37, 7.0, -45.81)
	rig.look_at_player()
	_check(PixelView.grid_origin == Vector3.ZERO, "resting, the pixel grid is the world's")
	var foot: Vector3 = game.player.position + Vector3(0.11, 0.0, 0.07)
	# The foot's pixel against the camera's, on the grid through `o` (tree_volume's snap, CameraRig.update's).
	var pixel := func(o: Vector3) -> Vector2:
		var g := PixelView.screen_plane(o)
		return ((PixelView.screen_plane(foot) - g) * PixelView.PIXELS_PER_UNIT).floor() \
			- ((rig.cam_target - g) * PixelView.PIXELS_PER_UNIT).round()
	var on_grid := func(o: Vector3, v: Array) -> float:
		var at: Vector2 = PixelView.plane_in(o, v) * PixelView.PIXELS_PER_UNIT
		return maxf(absf(at.x - roundf(at.x)), absf(at.y - roundf(at.y)))
	rig.idle = CameraRig.IDLE_TIME + 10.0
	var moves := 0
	var world_moves := 0
	var last: Vector2 = pixel.call(PixelView.grid_origin)
	var world_last: Vector2 = pixel.call(Vector3.ZERO)
	var start := -1.0
	for i in 600:
		rig._glide(1.0 / 60.0)
		if start < 0.0 and PixelView.grid_origin != Vector3.ZERO:
			start = on_grid.call(PixelView.grid_origin, PixelView.view_of(0.0, 0.0))
		var now: Vector2 = pixel.call(PixelView.grid_origin)
		var world_now: Vector2 = pixel.call(Vector3.ZERO)
		moves += 1 if now != last else 0
		world_moves += 1 if world_now != world_last else 0
		last = now
		world_last = world_now
	_check(rig.is_drifting() and rig.turn > 0.5, "left alone, the view drifts round: %.2f" % rig.turn)
	_check(start >= 0.0 and start < 0.01, "the grid leaves the world's on a pixel of it: %.4f px off" % start)
	_check(moves <= 3, "drifting round, a tree at the player's feet keeps its pixel: %d moves in 600 frames (%d on the world's grid)"
		% [moves, world_moves])
	rig.wake()
	rig._glide(1.0 / 60.0)
	# Where the grid is against the step's own grid, in its pixels: it gets there a little a frame, never at once
	# (GRID_SETTLE), and rests on it.
	var step: Array = PixelView.view_of(rig.turn_steps * CameraRig.TURN_STEP, rig.tilt_steps * CameraRig.TILT_STEP)
	var phase := func() -> Vector2:
		var at: Vector2 = PixelView.plane_in(PixelView.grid_origin, step) * PixelView.PIXELS_PER_UNIT
		return at - at.round()
	var was_phase: Vector2 = phase.call()
	var leap := 0.0
	for i in 120:
		rig._glide(1.0 / 60.0)
		var p: Vector2 = phase.call()
		leap = maxf(leap, p.distance_to(was_phase))
		was_phase = p
	_check(not rig.is_drifting() and rig.turn == posmod(rig.turn_steps, CameraRig.TURNS) * CameraRig.TURN_STEP
		and PixelView.grid_origin == Vector3.ZERO, "woken, it settles on a step and the grid is the world's again")
	_check(leap <= 0.75 / (CameraRig.GRID_SETTLE * 60.0) + 0.001,
		"it comes onto the step's own grid a little a frame: %.3f px at most" % leap)
	# Let go a frame short of a step, the view rests at once and the grid finishes its way after it.
	rig.turn_by(1)
	for i in 30:
		rig._glide(1.0 / 60.0)
	rig.turn = rig.turn_steps * CameraRig.TURN_STEP - 0.001
	PixelView.set_grid(PixelView.grid_origin + Vector3(0.013, 0.0, 0.021))
	rig._grid_for = Vector2i(-1, -100)
	rig._glide(1.0 / 60.0)
	_check(rig.turn == rig.turn_steps * CameraRig.TURN_STEP and PixelView.grid_origin != Vector3.ZERO,
		"a turn ending in a frame rests at once, the grid still on its way")
	for i in 20:
		rig._glide(1.0 / 60.0)
	_check(PixelView.grid_origin == Vector3.ZERO, "and on the world's grid within GRID_SETTLE")
	rig.hold_turn(1)
	rig._glide(1.0 / 60.0)
	_check(PixelView.grid_origin != Vector3.ZERO, "a tap turns the view on a grid by the player")
	rig.release_turn(1)
	for i in 60:
		rig._glide(1.0 / 60.0)
	_check(PixelView.grid_origin == Vector3.ZERO, "and the grid is the world's once it rests")
	rig.hold_turn(1)
	for i in 120:
		game.player.position += Vector3(0.05, 0.0, 0.02)
		rig.ease_eye(1.0 / 60.0)
		rig._glide(1.0 / 60.0)
	var off: Vector3 = PixelView.grid_origin - rig._eye()
	_check(rig.is_spinning() and Vector2(off.x, off.z).length() < 0.1,
		"held while the player walks, the grid keeps by them: %.3f units off" % Vector2(off.x, off.z).length())
	rig.release_turn(1)
	for i in 90:
		rig._glide(1.0 / 60.0)
	_check(PixelView.grid_origin == Vector3.ZERO, "let go, it settles on the world's grid again")
	rig.turn_by(1)
	rig._glide(1.0 / 60.0)
	rig.look_at_player()
	_check(PixelView.grid_origin == Vector3.ZERO, "a view set anew is on the world's grid at once")
	game.player.free()
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]


## Reeling after strong drink, the figure drawn aside stops at a wall beside the way as the body would
## (the user's report 2026-12-21: it went into the walls), and swings its whole width where there is room.
func _test_reel_walls() -> void:
	var game := _FakeGame.new()
	var rig = CameraRig.new(game)
	var w := WorldData.new(8, Vector2i(8, 8))
	for z in 8:
		for x in 8:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in range(1, 4):
		for z in 8:
			w.set_cell(5, y, z, Mat.STONE)
	var who := _FakeReeler.new()
	who.body.world = w
	var cell := WorldData.CELL
	# Standing in the middle of cell 3 (x 3.5): the wall's face is 1.5 cells east, the body 0.47 wide.
	who.position = Vector3(3.5, 1.0, 4.5) * cell
	var aside := Vector3(1.25, 0.0, 0.0) * cell
	var room: float = rig._reel_room(who, aside)
	var reach := 1.25 * room
	_check(reach <= 1.5 - Body.HALF_WIDTH + 0.01 and reach >= 1.5 - Body.HALF_WIDTH - 0.05,
		"swung towards a wall the figure stops at its face: %.3f cells" % reach)
	_check(who.body.blocked(who.position + aside) and not who.body.blocked(who.position + aside * room),
		"the full swing would be in the wall, the one held is not")
	_check(rig._reel_room(who, -aside) == 1.0, "swung away from it the figure goes its whole way")
	who.body.noclip = true
	_check(rig._reel_room(who, aside) == 1.0, "walking through everything it is not held")
