extends RefCounted
## The pixel-perfect view: the low-resolution SubViewport the 3D scene renders into,
## the colour grade over it, the upscale, the orthographic camera that
## follows the player, and the part of the screen the interface may use (the safe
## rect under browser toolbars). `game` is the Main node that owns the scene.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const GradeShader := preload("res://shaders/grade.gdshader")
const LcdInkShader := preload("res://shaders/lcd_ink.gdshader")
const LcdShader := preload("res://shaders/lcd.gdshader")
const TiltShift := preload("res://src/client/view/camera/tilt_shift.gd")
const Crt := preload("res://src/client/view/camera/crt.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const KeysFit := preload("res://src/client/common/keys_fit.gd")

const CELL := WorldData.CELL
const CAMERA_HEIGHT := PixelView.CAMERA_HEIGHT
## The camera turns round in steps of 45 degrees (the four sides and the diagonals)
## and tilts in steps from the default view, a step making a wall 2 px shorter: STEEPER
## steps up and LOWER down, 2 to 16 px a cell under an 8 px top (a wall never drops to
## 0 px: the camera looking straight down would draw upright things as lines).
const TURN_STEP := PixelView.TURN_STEP
const TURNS := 8
const TILT_STEP := PixelView.TILT_STEP
const STEEPER := 3
const LOWER := 4
## The views on the way that the culling boxes hold, this far apart: a turn sweeps
## the drawn heights round an arc, which the boxes of its ends alone would cut.
const BOX_STEP := PI / 12.0
## While it turns on by itself (held or drifting) the boxes hold the views this far
## ahead, and are fitted again once it gets there: boxes for the whole way round grew
## every chunk's by its heights' shear all round and drew twice the chunks (calls 280 →
## 550 in the phone's browser, 2026-11-14), and a refit costs ~10 ms there.
const SPIN_AHEAD := PI / 4.0
## How the view glides to the one set: a damped spring that reaches it in about
## TURN_TIME seconds and never turns faster than TURN_SPEED radians a second. Its speed
## carries over when a tap sets a new step on the way, so taps in a row turn on evenly
## (an ease by the share of the way left jerked to full speed at each tap).
const TURN_TIME := 0.16
const TURN_SPEED := TAU
## A turn button held this many seconds turns the camera on smoothly, SPIN_RATE
## radians a second, until it is let go and the view glides to the nearest step.
const HOLD_TIME := 0.35
const SPIN_RATE := PI / 2.0
## Left alone for IDLE_TIME seconds (no key, tap or mouse, the player standing), the
## view drifts round the player by itself, gathering speed over IDLE_EASE seconds up to
## DRIFT_RATE radians a second (a whole turn in a minute and a half); any input stops it
## and it glides back, the short way, to the turn set before it (`turn_steps`, which the drift leaves alone).
const IDLE_TIME := 60.0
const IDLE_EASE := 4.0
const DRIFT_RATE := TAU / 90.0
## The player counts as walking once its feet are this far, in metres along the ground,
## from where it stood still: a body that settles, bobs in water or is nudged by another
## a hair at a time does not keep the view from drifting (it reset the minute for good).
const IDLE_SLACK := 0.15
## Mouse motion shorter than this, in pixels, is not the player at the game: a phone
## browser sends stray moves after a tap.
const IDLE_MOUSE := 3.0
## Short of sleep (Vitals.SLEEPY) the picture swims instead (grade.gdshader `sway`), more
## the more tired; it comes and goes at SWAY_RATE a second.
const SWAY_RATE := 0.25
## After a glowing mushroom (Vitals.visions) the picture swims harder still, and colours
## run and split (grade.gdshader `trip`): it comes on at TRIP_RATE a second and fades
## over the last TRIP_FADE seconds of the visions.
const TRIP_RATE := 0.4
const TRIP_FADE := 20.0
## With a puffball's spores in the eyes (Vitals.spores) the picture swims as hard as visions of as many seconds would make
## it, with none of their colours, and blurs (grade.gdshader `spores`): the blur comes on in SPORES_IN seconds and goes
## over the last SPORES_OUT.
const SPORES_IN := 0.8
const SPORES_OUT := 3.0
## How fast a storm's blur comes and goes, a second (blur_by_storm).
const STORM_BLUR_RATE := 0.8
## Behind a system menu the picture blurs and darkens (grade.gdshader `menu_blur`) in
## MENU_BLUR_IN seconds, and clears again in MENU_BLUR_OUT.
const MENU_BLUR_IN := 0.5
const MENU_BLUR_OUT := 0.2
## Seconds a shake lasts.
const SHAKE_TIME := 0.3
## The first-person view (the test setting «Вид от первого лица», Settings.first_person):
## a perspective camera at the eyes, EYE above the feet, FOV degrees tall, turned by
## swipes (look_by) and looking at most PITCH_MAX up or down; the player's figure is not
## drawn.
const EYE := 1.6
const FOV := 70.0
const PITCH_MAX := deg_to_rad(80.0)
const FAR := 60.0
## The perspective view (the test setting «Перспектива», Settings.perspective): the
## first-person view's camera, its vertical angle ORBIT_FOVS[setting] degrees (0: off),
## put back from the player so that the ground shows about as much as the usual view
## (orbit_distance), looking down ORBIT_PITCH and at most ORBIT_PITCH_MIN..MAX; the
## player's figure is drawn and the controls are the usual ones.
const ORBIT_FOVS := [0.0, 30.0, 50.0, 70.0]
const ORBIT_PITCH := -PI / 4.0
const ORBIT_PITCH_MIN := deg_to_rad(-80.0)
const ORBIT_PITCH_MAX := deg_to_rad(-15.0)
## How high over the feet the perspective camera aims.
const ORBIT_AIM := 0.8
const CROSS_ARM := 3.0

var game
var container: SubViewportContainer
var viewport: SubViewport
## The picture graded at its own size (optimization row 20, SHADERS-5A): `graded` draws the 3D view's image with the
## grade into it, and the container only scales it up. While an effect that needs the screen's own pixels is on (the
## tube, the sleepy, dreaming and visions' vignettes, the spores, the blur behind a menu, the drops, the snow and the rainbow on
## the glass, which keep to the screen as the picture glides), the grade moves back to the container, run on every
## screen pixel as before (see _place_grade).
var graded_vp: SubViewport
var graded: TextureRect
## The grade on the container (every screen pixel) now.
var grade_whole := false
## Effects held on by the developer's «Эффекты и явления» window (ScreenEffects), whatever the body
## is: "sway", "dream", "trip", "spores", "storm" (0..1, eased to as their own) and "menu_blur" (true).
var held := {}
var world_root: Node3D
var camera: Camera3D
var grade_mat: ShaderMaterial
var image_size := Vector2i(640, 360)
## Wanted height of the low-res image; the pixel size setting lowers it.
var target_height := PixelView.TARGET_HEIGHT
## How many screen pixels a low-res pixel takes (a fraction on a phone, see PixelView.layout).
var view_scale := 1.0
var safe_rect := Rect2()
## A phone or a tablet: the view and the interface scale by fractions (see turns);
## tools and tests set it to lay a computer's window out as a phone.
var turning := UiFit.turns()
var safe_clock := 0.0
## Asked once: every frame asks the page otherwise.
var _web := OS.has_feature("web")
## Screen-plane point the camera follows smoothly (see PixelView.screen_plane).
var cam_target := Vector2.ZERO
## How far the reel swings the camera off cam_target this frame (_reel), in the screen plane.
var cam_reeled := Vector2.ZERO
## How many screen pixels above the middle the view shows the player (Hud.lift_view: a
## window at the bottom of an upright phone would cover them); cam_target glides there.
var lift := 0.0
## The photo mode's free camera (PhotoMode): the world point the view looks at instead of the
## player; Vector3.INF follows the player.
var free_at := Vector3.INF
## Screen pixels a point of the world's picture takes while a wall is drawn on (SketchDesk, look_close), the camera flat
## meanwhile whatever the settings say; 0 for the zoom set.
var close_up := 0.0
## The world stands still (Engine.time_scale 0, the photo mode's «Замереть»): the camera glides
## and turns by the real time between frames instead.
var real_time := false
## The photo mode shows a screen effect (Crt) the settings don't: the tube's frame is laid each frame then too.
var crt_held := false
## The LCD look shown (an index into Crt.LOOKS, 0 for none of them) and its two passes, made when first picked: the ink
## on the small picture, the glass on the container; and whether it is inverted now (Crt.lcd_inverted).
var lcd := 0
var lcd_ink_mat: ShaderMaterial
var lcd_mat: ShaderMaterial
var _lcd_inverted := false
## The tilt shift's passes, and the level the settings ask for (TiltShift.LEVELS): not drawn with an LCD look or on the
## always-on screen, which find their lines by the picture's own colours.
var tilt_shift := TiltShift.new()
var tilt_level := 0
var _tilt_melts := true
## The always-on screen stands (HudFade), the picture black or its outlines over it.
var aod_shown := false
var _real_at := 0
## The height (world units) the camera follows the player at: it eases after the feet more slowly than the camera
## glides across, so a step down or a jump does not jerk the whole picture (in the 3/4 view a drop moves the player
## down the screen, the same way as walking south: walking south off a bank into a river the picture lurched at the
## pace of both, then slowed to swimming at once). NAN: at the feet (set again by look_at_player, jump_to_player).
var eye_y := NAN
## How fast eye_y eases after the feet (share of the gap a second) and how far (units) it may lag behind them
## (a long fall keeps the player on screen).
const EYE_EASE := 2.5
const EYE_LAG := 1.0
## The world pixel at the image's top left this frame (grade.gdshader `view_origin`).
var origin_px := Vector2.ZERO
## The view set, in steps (the turn counts on past a whole turn, so it always glides
## the short way), and the one drawn now, gliding to it, in radians.
var turn_steps := 0
var tilt_steps := 0
var turn := 0.0
var tilt := 0.0
## The turn button held (1 left, -1 right, 0 none), how long, and whether it has
## started turning the camera smoothly.
var _hold := 0
var _held := 0.0
var _spinning := false
## Two fingers turn the view (twist_start … twist_end, CameraGestures): the turn they have
## brought it to, and the way they last turned (the culling boxes hold the views on that way).
var _twist := false
var _twist_to := 0.0
var _twist_way := 1.0
## The turn the culling boxes hold the views up to while it spins or drifts (see
## _spin_boxes).
var _boxes_to := 0.0
## The view drifting round the player by itself, the game left alone (see _drowse).
var _drifting := false
## How fast the drawn view turns and tilts, radians a second (see TURN_TIME).
var _turn_speed := 0.0
var _tilt_speed := 0.0
## The pixel grid while the view turns or tilts (PixelView.grid_origin, _grid_start): whether it runs through a point
## by the player now; and once the step the view settles on is known (_grid_settle), where that point was then, the
## way along the ground that lays it on that step's own grid, how far the view had to go, to which step (turn, tilt
## in steps) and for how long (seconds) it has been on its way there.
var _grid_on := false
var _grid_from := Vector3.ZERO
var _grid_fix := Vector3.ZERO
var _grid_left := 0.0
var _grid_for := Vector2i(-1, -100)
var _grid_time := 0.0
## The least time (seconds) the grid takes to come onto the step's own grid (_grid_settle): at most about 3 px a
## second, so a turn that ends a frame or two after it is let go does not shift the picture by up to half a pixel at
## once; the view rests while the grid finishes its way.
const GRID_SETTLE := 0.25
## When the turn set is written to the settings' file (Time.get_ticks_msec), 0 for none.
const SAVE_DELAY_MS := 2000
var _save_at := 0
## Seconds since the last input or step of the player (see wake), and where it stood.
var idle := 0.0
var _idle_at := Vector3.INF
## How much the picture swims now, 0..1 (see drowsiness), and the value the shader has.
var sway := 0.0
var _sway_set := -1.0
## How deep in sleep the picture is, 0..1 (grade.gdshader `dream`: glow, a pale blue,
## the edges blurred and darker, given eased in and out), and the value last given.
var dream := 0.0
var _dream_set := -1.0
## Seconds the dream takes to come on falling asleep, and to go waking.
const DREAM_IN := 3.0
const DREAM_OUT := 2.0
## After strong drink (Vitals.sway): the figure reels from side to side across the way it
## goes (on the ground: going north it leans west and east) and the land on the screen the other way, in
## time with it (_reel, added to the camera's eased line of the walk, not eased itself); the picture blurs (grade.gdshader `drunk`), but slower than the reel comes on: its blur
## creeps up over REEL_BLUR_EASE seconds to REEL_BLUR of the shader's most, and falls with the reel. `reel` 0..1 how strong it is now,
## eased in and out over REEL_EASE seconds; `_reel_phase` where in the swing they are: one
## swing in REEL_WALK seconds walking, REEL_STAND standing (the phase runs on, so the two
## join smoothly); standing only the camera swings, REEL_STILL as wide. On the screen the figure swings REEL_FIGURE
## pixels to each side at most and the land REEL_CAMERA the other way; Vitals.sway seconds left under
## REEL_FADE fade it out.
const REEL_EASE := 2.0
const REEL_WALK := 1.6
const REEL_STAND := 2.6
const REEL_STILL := 0.6
const REEL_FIGURE := 5.0
const REEL_CAMERA := 5.0
const REEL_FADE := 20.0
const REEL_BLUR := 1.0
const REEL_BLUR_EASE := 4.0
var reel := 0.0
var _reel_set := -1.0
## How blurred the picture is now for the reel, 0..REEL_BLUR (see `reel`).
var _reel_blur := 0.0
var _reel_phase := 0.0
var _reel_wide := 0.0
## How much of the swing the figure takes: all of it walking, none standing (eased).
var _reel_body := 0.0
## The way the body last went along the ground (x, z), eased: the swing is across it.
var _reel_way := Vector2.ZERO
var _reel_at := Vector3.INF
## A body of its own that asks how far aside the reeling figure has room (_reel_room): the walking body's own
## finds of plant posts stay where it is.
var _reel_probe = null
## The steps _reel_room tries the way aside in, in cells: no wall or post is thinner.
const REEL_ROOM_STEP := 0.25
## How strong the visions are now, 0..1 (see visions), and the value the shader has.
var trip := 0.0
var _trip_set := -1.0
## The spores in the eyes now: x how hard the picture swims, y how far the blur has come, both 0..1, and what the shader has.
var spores := Vector2.ZERO
var _spores_set := Vector2.ZERO
## How far a storm blurs the edges of the picture now, 0..1 (blur_by_storm).
var storm_blur := 0.0
## How blurred and dark the picture is behind a system menu now, 0..1 (see
## ease_menu_blur), and the value the shader has.
var menu_blur := 0.0
var _menu_blur_set := 0.0
## A shake of the picture (see shake): how far, in low-res pixels, and its seconds left.
var _shake := 0.0
var _shake_left := 0.0
## Seconds the shake going on lasts in all (SHAKE_TIME, or longer for a thunder's).
var _shake_time := SHAKE_TIME
## What a fight does with the camera (FightFx): the picture drawn `zoom` times as large about the screen's middle (under 1
## it backs off: the image is then made larger by `_spare` pixels each way, once, as it begins), the camera moved `aside`
## (the screen plane) and jolted by `push` (low-res pixels), or going along with the world point `follow` (INF: the player).
var zoom := 1.0
var aside := Vector2.ZERO
var push := Vector2.ZERO
var follow := Vector3.INF
var _spare := Vector2i.ZERO
var _zoom_shift := Vector2.ZERO
var _whole_scale := 1.0
## How fast the camera goes along with `follow` (a share a second), and how large a share the picture may back off.
const FOLLOW_PACE := 12.0
const BACK_OFF := 0.82
## What a whale near by does with the camera (WhaleView): the picture drawn `back` times as large besides, down to BACK_FAR.
const BACK_FAR := 0.5
var back := 1.0
## And the camera moved toward it (the screen plane), so that both are in the picture.
var lean := Vector2.ZERO
## `zoom` before `back` came into it, and how far that may go down this time (set_zoom).
var _asked := 1.0
var _least := 1.0

var first_person := false
## The vertical angle of the perspective view in degrees (Settings.perspective), 0 off.
var orbit_fov := 0.0
## Whether the camera is a perspective one: the first-person view or the perspective view.
## Everything that goes by the oblique picture's shear and grid (image_of, the layers
## of the cut) asks this; what goes by the eyes (the figure hidden, swipes) first_person.
var perspective := false
## The small cross in the middle of the screen in the first-person view.
var crosshair: Control
## The player's place the shaders were last given (`player_pos`, send_player_pos); INF: give it again.
var player_pos_sent := Vector3.INF
## Where the first-person view looks: radians to the left of north (as `turn`), and up
## (positive) or down.
var look_yaw := 0.0
var look_pitch := 0.0


func _init(g) -> void:
	game = g


## Puts the viewport with the colour grade under `parent`; the 3D scene goes into
## `world_root`.
func build(parent: Node) -> void:
	container = SubViewportContainer.new()
	container.stretch = false
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_mat = ShaderMaterial.new()
	grade_mat.shader = GradeShader
	parent.add_child(container)
	graded_vp = SubViewport.new()
	graded_vp.disable_3d = true
	graded_vp.transparent_bg = false
	container.add_child(graded_vp)
	viewport = SubViewport.new()
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	# Under the graded picture's viewport, so it is drawn before it, and not by the container (the tilt shift's passes
	# between them).
	tilt_shift.build(graded_vp, viewport)
	graded = TextureRect.new()
	graded.texture = viewport.get_texture()
	graded.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	graded.mouse_filter = Control.MOUSE_FILTER_IGNORE
	graded.material = grade_mat
	graded_vp.add_child(graded)
	world_root = Node3D.new()
	viewport.add_child(world_root)
	crosshair = Control.new()
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.visible = false
	crosshair.draw.connect(_draw_crosshair)
	parent.add_child(crosshair)


func build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = PixelView.camera_size(image_size.y)
	camera.near = 1.0
	camera.far = CAMERA_HEIGHT + 10.0
	world_root.add_child(camera)
	camera.current = true


## Turns the first-person view on or off. On, it looks the way the camera was turned,
## a little down; off, the camera is over the player again as it was set.
func set_first_person(on: bool) -> void:
	set_view_mode(on, orbit_fov)


## Sets the first-person view (`fp`) and the perspective view (`fov` degrees, 0 off; not
## with the first-person one, which wins).
func set_view_mode(fp: bool, fov: float) -> void:
	if fp:
		fov = 0.0
	if fp == first_person and fov == orbit_fov:
		return
	var was := perspective
	first_person = fp
	orbit_fov = fov
	perspective = fp or fov > 0.0
	if camera == null:
		return
	var on := perspective
	if on:
		camera.fov = FOV if fp else orbit_fov
		camera.near = 0.05 if fp else 0.5
		camera.far = FAR
		look_pitch = -0.2 if fp else clampf(look_pitch, ORBIT_PITCH_MIN, ORBIT_PITCH_MAX)
	if on and not was:
		_hold = 0
		_spinning = false
		_twist = false
		_drifting = false
		look_yaw = turn
		look_pitch = -0.2 if fp else ORBIT_PITCH
		_grid_rest()
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		PixelView.set_first_person(look_yaw)
		# Without the shear every view's box is the same: fitted once.
		PixelView.box_views = [[PixelView.up, 1.0, 0.0]]
		if game.chunks != null:
			game.chunks.refit_boxes()
		if game.effects != null:
			game.effects.reanchor()
	elif not on and was:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = PixelView.camera_size(image_size.y)
		camera.near = 1.0
		camera.far = CAMERA_HEIGHT + 10.0
		look_at_player()
		PixelView.box_views = [PixelView.view_of(turn, tilt)]
		if game.chunks != null:
			game.chunks.refit_boxes()
	game.player.set_drawn(not fp)
	if game.chunks != null:
		# The fog over chunks not built lies on the ground as seen from above; the
		# perspective views have their own fog with the distance (Sky).
		game.chunks.set_haze(not on and game.settings.value("edge_mist"))
	game.player.look_way = PixelView.up if fp else Vector2.ZERO
	if crosshair != null:
		crosshair.visible = fp


## Turns the first-person view by `d` radians: x to the right, y down.
func look_by(d: Vector2) -> void:
	if not perspective:
		return
	look_yaw = wrapf(look_yaw - d.x, -PI, PI)
	if first_person:
		look_pitch = clampf(look_pitch - d.y, -PITCH_MAX, PITCH_MAX)
	else:
		look_pitch = clampf(look_pitch - d.y, ORBIT_PITCH_MIN, ORBIT_PITCH_MAX)
	PixelView.set_first_person(look_yaw)
	if first_person:
		game.player.look_way = PixelView.up


## The cross in the middle of the picture: arms CROSS_ARM pixels of the world long, light
## with a dark rim, so it shows on the sky and on the ground.
func _draw_crosshair() -> void:
	var c: Vector2 = (game.get_viewport().get_visible_rect().size / 2.0).round()
	var px := maxf(1.0, roundf(view_scale))
	for pass_i in 2:
		var color := Color(0.0, 0.0, 0.0, 0.5) if pass_i == 0 else Color(1.0, 1.0, 1.0, 0.85)
		var grow := px if pass_i == 0 else 0.0
		var arm := CROSS_ARM * px + grow
		var half := px * 0.5 + grow
		crosshair.draw_rect(Rect2(c.x - arm, c.y - half, arm * 2.0, half * 2.0), color)
		crosshair.draw_rect(Rect2(c.x - half, c.y - arm, half * 2.0, arm * 2.0), color)


## Starts the camera over the player, turned and tilted as last set.
func look_at_player() -> void:
	if perspective:
		PixelView.set_first_person(look_yaw)
		return
	turn_steps = posmod(int(game.settings.value("camera_turn")), TURNS)
	tilt_steps = clampi(int(game.settings.value("camera_tilt")), -LOWER, STEEPER)
	turn = turn_steps * TURN_STEP
	tilt = tilt_steps * TILT_STEP
	PixelView.set_view(turn, tilt)
	_grid_rest()
	if game.effects != null:
		game.effects.reanchor()
	_aim()
	eye_y = game.player.position.y
	cam_target = PixelView.screen_plane(game.player.position + Vector3(0.0, 0.5, 0.0))


## Puts the camera over the player at once (a teleport, coming back to life): as
## look_at_player, but the view is set up anew only when it is not already turned and
## tilted as last set; else the chunks' culling boxes were all fitted again for the same
## view, 1.5 ms of the jump's first frame on a desktop (WA-034).
func jump_to_player() -> void:
	if perspective or _spinning or _drifting or turn_steps != posmod(int(game.settings.value("camera_turn")), TURNS) \
			or tilt_steps != clampi(int(game.settings.value("camera_tilt")), -LOWER, STEEPER) \
			or turn != turn_steps * TURN_STEP or tilt != tilt_steps * TILT_STEP:
		look_at_player()
		return
	_grid_rest()
	eye_y = game.player.position.y
	cam_target = PixelView.screen_plane(game.player.position + Vector3(0.0, 0.5, 0.0))


## Turns the camera `steps` steps of TURN_STEP to the left (negative: right).
func turn_by(steps: int) -> void:
	if perspective:
		look_by(Vector2(-steps * TURN_STEP, 0.0))
		return
	turn_steps += steps
	_aim()


## A turn button pressed: a step to that side at once, and a smooth turn when it is
## held (see HOLD_TIME).
func hold_turn(dir: int) -> void:
	twist_end()
	turn_by(dir)
	if perspective:
		return
	if _spinning and dir != _hold:
		_spinning = false
	_hold = dir
	_held = 0.0


## The turn button let go: a smooth turn stops at the nearest step.
func release_turn(dir: int) -> void:
	if dir != _hold:
		return
	_hold = 0
	if _spinning:
		_spinning = false
		_turn_speed = dir * SPIN_RATE
		turn_steps = roundi(turn / TURN_STEP)
		_aim()


## Whether the view stands at the turn and the tilt asked for, no longer on its way there.
func turned() -> bool:
	return turn == turn_steps * TURN_STEP and tilt == tilt_steps * TILT_STEP and not _spinning


func is_spinning() -> bool:
	return _spinning


## Two fingers start turning the view round (CameraGestures): it follows them smoothly,
## as a turn button held turns it, until twist_end.
func twist_start() -> void:
	if perspective or _twist:
		return
	_hold = 0
	_twist = true
	_twist_to = turn
	_twist_way = 1.0
	_spinning = true
	_spin_boxes()


## The fingers turned `angle` radians more (clockwise on the screen: the world turns with
## them); the boxes are fitted again when they turn back the other way.
func twist_by(angle: float) -> void:
	if not _twist or angle == 0.0:
		return
	_twist_to += angle
	var way := signf(angle)
	if way != _twist_way:
		_twist_way = way
		_spin_boxes()


## The fingers let go: the view glides on to the nearest step.
func twist_end() -> void:
	if not _twist:
		return
	_twist = false
	_spinning = false
	_turn_speed = 0.0
	turn_steps = roundi(turn / TURN_STEP)
	_aim()


## Zooms the view `steps` steps closer (negative: further): steps the scale setting itself
## (Settings `pixel_scale`, «Масштаб» in the graphics settings) along Settings.PIXEL_SIZES, a choice by
## hand as there (`auto_quality` off), written a while after the last step; false at either end.
func zoom_by(steps: int) -> bool:
	var s = game.settings
	var at := int(s.values.pixel_scale)
	var to := clampi(at + steps, 0, s.PIXEL_SIZES.size() - 1)
	if to == at:
		return false
	s.values.pixel_scale = to
	s.values.auto_quality = false
	_set_zoom()
	_save_at = Time.get_ticks_msec() + SAVE_DELAY_MS
	return true


## The picture's height for the zoom set (Settings.view_pixel).
func _set_zoom() -> void:
	var height: float = PixelView.TARGET_HEIGHT / game.settings.view_pixel()
	if target_height != height:
		target_height = height
		on_screen_resized()


## Whether the view drifts round by itself, the game left alone (see drift_rate).
func is_drifting() -> bool:
	return _drifting


## Tilts the camera `steps` steps of TILT_STEP steeper (negative: lower), within
## STEEPER and LOWER.
func tilt_by(steps: int) -> void:
	if perspective:
		look_by(Vector2(0.0, -steps * TILT_STEP))
		return
	tilt_steps = clampi(tilt_steps + steps, -LOWER, STEEPER)
	_aim()


## Back to the default view, turning the short way (the zoom, the scale setting, stays).
func reset_turn() -> void:
	if perspective:
		look_by(Vector2(look_yaw, look_pitch - (-0.2 if first_person else ORBIT_PITCH)))
		return
	_hold = 0
	_spinning = false
	_twist = false
	turn_steps = roundi(turn_steps / float(TURNS)) * TURNS
	tilt_steps = 0
	_aim()


func is_default() -> bool:
	if perspective:
		return false
	return not _drifting and posmod(turn_steps, TURNS) == 0 and tilt_steps == 0


## The turn set, in whole degrees to the left of north, 0..315 (any while it turns
## smoothly or drifts).
func turn_degrees() -> int:
	if perspective:
		return posmod(roundi(rad_to_deg(look_yaw)), 360)
	if _spinning or _drifting:
		return posmod(roundi(rad_to_deg(turn)), 360)
	return posmod(turn_steps, TURNS) * 45


## A new view is set: the chunks get culling boxes that hold what they draw all the
## way there (a box per step of the way), all round while it spins or drifts (a turn or
## tilt asked mid-drift kept only the step's boxes, and the drift turned on past them:
## things vanished), and the setting is kept.
func _aim() -> void:
	if _spinning or _drifting:
		_spin_boxes()
	else:
		var to := turn_steps * TURN_STEP
		var to_tilt := tilt_steps * TILT_STEP
		var views := [PixelView.view_of(turn, tilt)]
		var n := maxi(1, ceili(absf(to - turn) / BOX_STEP))
		for i in range(1, n + 1):
			views.append(PixelView.view_of(lerpf(turn, to, i / float(n)), lerpf(tilt, to_tilt, i / float(n))))
		PixelView.box_views = views
		if game.chunks != null:
			game.chunks.refit_boxes()
	var values: Dictionary = game.settings.values
	if values.camera_turn != posmod(turn_steps, TURNS) or values.camera_tilt != tilt_steps:
		values.camera_turn = posmod(turn_steps, TURNS)
		values.camera_tilt = tilt_steps
		# Written a while after the last turn (REND-104: writing the settings took a third
		# of a turn's first frame, and a turn held writes them each step).
		_save_at = Time.get_ticks_msec() + SAVE_DELAY_MS


## A smooth turn starts: the culling boxes hold the views SPIN_AHEAD on, fitted again
## as it gets there (_spin_on), until it settles on a step again.
func _spin_start() -> void:
	_spinning = true
	_spin_boxes()


## Which way the view turns on by itself: the held button's, else the drift's.
func _spin_way() -> float:
	if _twist:
		return _twist_way
	return float(_hold) if _spinning else 1.0


## The boxes hold the views from the turn now to SPIN_AHEAD on the way it turns (and the
## tilt it goes to, if it tilts on the way).
func _spin_boxes() -> void:
	var views := []
	var n := ceili(SPIN_AHEAD / BOX_STEP)
	var way := _spin_way()
	_boxes_to = turn + way * SPIN_AHEAD
	for i in n + 1:
		views.append(PixelView.view_of(turn + way * i * SPIN_AHEAD / n, tilt))
	var to_tilt := tilt_steps * TILT_STEP
	if to_tilt != tilt:
		for i in n + 1:
			views.append(PixelView.view_of(turn + way * i * SPIN_AHEAD / n, to_tilt))
	PixelView.box_views = views
	if game.chunks != null:
		game.chunks.refit_boxes()


## The view spun or drifted past the views the boxes hold: fitted again from here on,
## before the frame is drawn, so nothing is cut however long the frame was.
func _spin_on() -> void:
	if (_boxes_to - turn) * _spin_way() < 0.0:
		_spin_boxes()


## How fast the view drifts round now, radians a second: 0 until the game has been
## left alone IDLE_TIME seconds, then up to DRIFT_RATE.
func drift_rate() -> float:
	if idle < IDLE_TIME:
		return 0.0
	return DRIFT_RATE * clampf((idle - IDLE_TIME) / IDLE_EASE, 0.05, 1.0)


## A key, a tap or the mouse: the game is not left alone (main.gd's _input), and the
## drift, stopped, starts again after the next IDLE_TIME alone. Stray events (a mouse
## moved a pixel or two, a stick of a gamepad resting off centre) do not count.
func wake(event: InputEvent = null) -> void:
	if event is InputEventMouseMotion and event.relative.length() < IDLE_MOUSE:
		return
	if event is InputEventJoypadMotion and absf(event.axis_value) < 0.5:
		return
	idle = 0.0


## How much the picture should swim, 0..1: 0 rested or asleep, from 0.3 just short of
## sleep up to 1 with no energy left.
func drowsiness() -> float:
	var v = game.character.vitals if game.character != null else null
	if v == null or v.asleep or not v.fatigue or v.energy >= v.SLEEPY:
		return 0.0
	return lerpf(0.3, 1.0, 1.0 - v.energy / v.SLEEPY)


## How strong the visions should be, 0..1: full while they last, fading over the last
## TRIP_FADE seconds; 0 asleep.
func visions() -> float:
	var v = game.character.vitals if game.character != null else null
	if v == null or v.asleep or v.visions <= 0.0:
		return 0.0
	return clampf(v.visions / TRIP_FADE, 0.0, 1.0)


## Counts the time left alone (a key or the stick held, or the player walking, counts
## as input: a held key or a finger held on the stick sends nothing new) and eases the
## swim to the body's drowsiness, telling the shader when it changed. Only the feet's
## way along the ground counts, from where they stood still, and not afloat: water and
## a vessel carry the body by themselves. Behind the loading screen nothing is left alone:
## a world a weak phone took over a minute to load drifted round before it was seen.
func _tire(delta: float) -> void:
	var at: Vector3 = game.player.position
	var carried: bool = game.character != null and (game.character.vessel != 0 or game.character.riding != "")
	var walked := Vector2(at.x - _idle_at.x, at.z - _idle_at.z).length() > IDLE_SLACK
	var moving: bool = game.get("controls") != null and game.get("hud") != null and game.controls.read_move() != Vector2.ZERO
	if moving or (walked and not carried) or not _idle_at.is_finite() or game.get("ready_to_play") == false:
		idle = 0.0
		_idle_at = at
	else:
		idle += delta
		if carried:
			_idle_at = at
	var under: float = game.effects.dive_sway() if game.get("effects") != null and game.effects.has_method("dive_sway") else 0.0
	sway = move_toward(sway, maxf(maxf(drowsiness(), under), held.get("sway", 0.0)), delta * SWAY_RATE)
	if grade_mat != null and (absf(sway - _sway_set) > 0.002 or (sway == 0.0 and _sway_set > 0.0)):
		_sway_set = sway
		grade_mat.set_shader_parameter("sway", sway)
	var asleep: bool = held.has("dream") or (game.character != null and game.character.asleep() and not game.character.is_dead())
	dream = move_toward(dream, 1.0 if asleep else 0.0, delta / (DREAM_IN if asleep else DREAM_OUT))
	if grade_mat != null and (absf(dream - _dream_set) > 0.002 or (dream == 0.0 and _dream_set > 0.0)):
		_dream_set = dream
		grade_mat.set_shader_parameter("dream", smoothstep(0.0, 1.0, dream))
	trip = move_toward(trip, maxf(visions(), held.get("trip", 0.0)), delta * TRIP_RATE)
	if grade_mat != null and (absf(trip - _trip_set) > 0.002 or (trip == 0.0 and _trip_set > 0.0)):
		_trip_set = trip
		grade_mat.set_shader_parameter("trip", trip)
	_blur_by_spores(delta)


## Holds effect `key` of `held` on at `value`, or lets it go (null).
func hold(key: String, value: Variant) -> void:
	if value == null:
		held.erase(key)
	else:
		held[key] = value


## Eases the swim and the blur of the spores in the eyes (see SPORES_IN), none asleep.
func _blur_by_spores(delta: float) -> void:
	var v = game.character.vitals if game.character != null else null
	var left: float = v.spores if v != null and not v.asleep else 0.0
	var held_on: float = held.get("spores", 0.0)
	spores.x = move_toward(spores.x, maxf(clampf(left / TRIP_FADE, 0.0, 1.0), held_on), delta * TRIP_RATE)
	var blur := 1.0 if left > SPORES_OUT else held_on
	spores.y = move_toward(spores.y, blur, delta / (SPORES_IN if blur > spores.y else SPORES_OUT))
	if grade_mat != null and spores != _spores_set:
		_spores_set = spores
		grade_mat.set_shader_parameter("spores", Vector2(spores.x, smoothstep(0.0, 1.0, spores.y)))


## Eases the blur of the picture's edges to `wanted`, 0..1: how hard a storm blows this moment (Sky._update_wind).
func blur_by_storm(delta: float, wanted: float) -> void:
	storm_blur = move_toward(storm_blur, maxf(wanted, held.get("storm", 0.0)), delta * STORM_BLUR_RATE)
	if grade_mat != null:
		PixelView.give(grade_mat, &"storm_blur", storm_blur)


## Swings the figure and the camera after strong drink (see `reel`): the figure by
## Player.reel; returns how far the camera's target goes aside, the other way.
func _reel(delta: float, player) -> Vector2:
	var v = game.character.vitals if game.character != null else null
	var want := 0.0
	if v != null and not v.asleep and v.sway > 0.0 and game.character.vessel == 0 and game.character.riding == "":
		want = clampf(v.sway / REEL_FADE, 0.0, 1.0)
	want = maxf(want, held.get("reel", 0.0))
	reel = move_toward(reel, want, delta / REEL_EASE)
	var blur := smoothstep(0.0, 1.0, reel) * REEL_BLUR
	_reel_blur = blur if blur < _reel_blur else move_toward(_reel_blur, blur, delta / REEL_BLUR_EASE)
	if grade_mat != null and (absf(_reel_blur - _reel_set) > 0.002 or (_reel_blur == 0.0 and _reel_set > 0.0)):
		_reel_set = _reel_blur
		grade_mat.set_shader_parameter("drunk", _reel_blur)
	if reel <= 0.0:
		player.reel = Vector3.ZERO
		_reel_phase = 0.0
		_reel_way = Vector2.ZERO
		_reel_at = Vector3.INF
		return Vector2.ZERO
	var walking := clampf(player.gait, 0.0, 1.0)
	_reel_phase = fmod(_reel_phase + delta * TAU / lerpf(REEL_STAND, REEL_WALK, walking), TAU)
	_reel_wide = move_toward(_reel_wide, lerpf(REEL_STILL, 1.0, walking), delta)
	_reel_body = move_toward(_reel_body, walking, delta * 2.0)
	var at: Vector3 = player.position
	var went := Vector2(at.x - _reel_at.x, at.z - _reel_at.z) if _reel_at.is_finite() else Vector2.ZERO
	_reel_at = at
	if went.length() > 0.001 * CELL:
		_reel_way = went.normalized() if _reel_way == Vector2.ZERO else _reel_way.slerp(went.normalized(), minf(1.0, delta * 4.0))
	elif _reel_way == Vector2.ZERO:
		_reel_way = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}.get(player.facing, Vector2(0, 1))
	var side := Vector3(-_reel_way.y, 0.0, _reel_way.x)
	var swing := sin(_reel_phase) * smoothstep(0.0, 1.0, reel) * _reel_wide
	# On the screen the figure goes REEL_FIGURE one way and the land REEL_CAMERA the other (the owner's pick
	# 2026-12-18): the camera follows the figure's side, so the figure goes both ways' worth on the ground.
	var aside := side * swing * _reel_body * (REEL_FIGURE + REEL_CAMERA) / PixelView.PIXELS_PER_UNIT
	# A wall, a fence or a trunk beside the way holds the figure off it as it would the body (the user's
	# report 2026-12-21: reeling, the figure went into the walls); the land then swings as much less with it.
	var room := _reel_room(player, aside)
	player.reel = aside * room
	return (PixelView.screen_plane(side) - PixelView.screen_plane(Vector3.ZERO)) * swing * REEL_CAMERA * lerpf(1.0, room, _reel_body) / PixelView.PIXELS_PER_UNIT


## How much of `aside` (world units, along the ground) the figure of `player` can be drawn moved by before
## its body would be in something solid, 0..1: tried in steps of REEL_ROOM_STEP cells, the last one
## halved down to where it stops. A body already in something (or walking through everything) is let be.
func _reel_room(player, aside: Vector3) -> float:
	var body = player.body
	if aside == Vector3.ZERO or body == null or body.world == null or body.noclip:
		return 1.0
	if _reel_probe == null:
		_reel_probe = Body.new()
	_reel_probe.world = body.world
	var at: Vector3 = player.position
	if _reel_probe.blocked(at):
		return 1.0
	var steps := maxi(1, ceili(aside.length() / (REEL_ROOM_STEP * CELL)))
	var free := 0.0
	for i in range(1, steps + 1):
		var t := float(i) / steps
		if not _reel_probe.blocked(at + aside * t):
			free = t
			continue
		for _j in 4:
			var mid := (free + t) * 0.5
			if _reel_probe.blocked(at + aside * mid):
				t = mid
			else:
				free = mid
		return free
	return 1.0


## Starts or stops the drift of a view left alone: the culling boxes then hold the views
## all round, as for a smooth turn; on any input the view glides back to the turn it was left at (a turn asked by that
## very input is counted from there), the short way round.
func _drowse(_delta: float) -> void:
	var drift := drift_rate() > 0.0 and back > 0.999
	if drift == _drifting:
		return
	_drifting = drift
	if drift:
		_spin_boxes()
	elif not _spinning:
		_turn_speed = drift_rate()
		turn_steps += roundi((turn / TURN_STEP - turn_steps) / TURNS) * TURNS
		_aim()


## Glides the drawn view to the one set; once there, the culling boxes hold that view
## alone again.
func _glide(delta: float) -> void:
	_drowse(delta)
	if _hold != 0 and not _spinning:
		_held += delta
		if _held >= HOLD_TIME:
			_spin_start()
	var to := turn_steps * TURN_STEP
	var to_tilt := tilt_steps * TILT_STEP
	if turn == to and tilt == to_tilt and not _spinning and not _drifting:
		if _grid_on:
			_grid_settle(to, to_tilt, Vector2(turn, tilt), delta)
		return
	var was := Vector2(turn, tilt)
	if not _grid_on:
		_grid_start()
	elif _spinning or _drifting:
		_grid_follow()
	if _drifting and not _spinning:
		turn += drift_rate() * delta
	elif _twist:
		turn = _twist_to
		turn_steps = roundi(turn / TURN_STEP)
	elif _spinning:
		turn += _hold * SPIN_RATE * delta
		# The step it is nearest to is the one set, for whoever reads it.
		turn_steps = roundi(turn / TURN_STEP)
	else:
		var t := ease_to(turn, to, _turn_speed, delta)
		turn = t.x
		_turn_speed = t.y
	var u := ease_to(tilt, to_tilt, _tilt_speed, delta)
	tilt = u.x
	_tilt_speed = u.y
	if _spinning or _drifting:
		_spin_on()
	var rested := not _spinning and not _drifting and absf(turn - to) < 0.002 and absf(tilt - to_tilt) < 0.0005
	if rested:
		turn = to
		tilt = to_tilt
		_turn_speed = 0.0
		_tilt_speed = 0.0
		# The turn counts round from 0 again, as it was set.
		var round_turns := floori(turn_steps / float(TURNS)) * TURNS
		turn_steps -= round_turns
		turn = turn_steps * TURN_STEP
		PixelView.box_views = [PixelView.view_of(turn, tilt)]
		if game.chunks != null:
			# The boxes held every view on the way: they narrow a few chunks a frame.
			game.chunks.refit_boxes(true)
	var before := PixelView.screen_plane(_eye())
	PixelView.set_view(turn, tilt)
	if game.effects != null:
		game.effects.reanchor()
	# The camera keeps the lag it had behind the player, in the new view.
	cam_target += PixelView.screen_plane(_eye()) - before
	_grid_settle(turn_steps * TURN_STEP, tilt_steps * TILT_STEP, was, delta)


## The view leaves the step it rested at: the pixel grid runs through the point at the eye's height over the pixel
## the eye is on (on the world's grid in the view drawn last frame, so nothing moves for it), and turns with the view
## round it (the camera turns round the eye) instead of round the world's origin.
func _grid_start() -> void:
	_grid_on = true
	_grid_for = Vector2i(-1, -100)
	var e := _eye()
	PixelView.set_grid(PixelView.world_at(PixelView.snap_plane(PixelView.screen_plane(e)), e.y))


## Turning on with no step to settle on yet (held, drifting): the grid's point is moved by whole pixels of the grid
## in the view drawn last frame (the same grid there) back over the eye, which the player may walk away from.
func _grid_follow() -> void:
	var o := PixelView.grid_origin
	var e := _eye()
	var d := PixelView.screen_plane(Vector3(e.x - o.x, 0.0, e.z - o.z)) * PixelView.PIXELS_PER_UNIT
	if d.round() != Vector2.ZERO:
		var drawn := [PixelView.up, PixelView.squash, PixelView.slope]
		PixelView.set_grid(o + PixelView.ground_way(d.round() / PixelView.PIXELS_PER_UNIT, drawn))


## Gliding to step (`to`, `to_tilt`): the grid's point is moved, as the view gets there and in GRID_SETTLE at least,
## onto a point of that step's own grid, which is the world's grid once the view rests there (_grid_rest): nothing
## jumps. `was` is the view drawn last frame.
func _grid_settle(to: float, to_tilt: float, was: Vector2, delta: float) -> void:
	if _spinning or _drifting:
		_grid_for = Vector2i(-1, -100)
		return
	var goal := Vector2(to, to_tilt)
	var step := Vector2i(posmod(turn_steps, TURNS), tilt_steps)
	if step != _grid_for:
		_grid_for = step
		_grid_from = PixelView.grid_origin
		_grid_time = 0.0
		var v := PixelView.view_of(to, to_tilt)
		var at := PixelView.plane_in(_grid_from, v) * PixelView.PIXELS_PER_UNIT
		_grid_fix = PixelView.ground_way((at.round() - at) / PixelView.PIXELS_PER_UNIT, v)
		_grid_left = _way_to(goal, was)
	_grid_time += delta
	var by_way := 1.0 if _grid_left < 1e-6 else 1.0 - _way_to(goal, Vector2(turn, tilt)) / _grid_left
	var share := minf(clampf(by_way, 0.0, 1.0), _grid_time / GRID_SETTLE)
	if share >= 1.0 and turn == to and tilt == to_tilt:
		_grid_rest()
	else:
		PixelView.set_grid(_grid_from + _grid_fix * share)


## How far view (turn, tilt) `at` is from `goal`, in steps.
static func _way_to(goal: Vector2, at: Vector2) -> float:
	return absf(goal.x - at.x) / TURN_STEP + absf(goal.y - at.y) / TILT_STEP


## The view rests on a step (or is set anew): the pixel grid is the world's again.
func _grid_rest() -> void:
	_grid_on = false
	_grid_for = Vector2i(-1, -100)
	PixelView.set_grid(Vector3.ZERO)


## One step of the damped spring the view glides by (see TURN_TIME): from `at` moving
## `speed` toward `to`, `delta` seconds on; the new place and speed. Exact for any
## frame length (a long frame does not overshoot) and stops at `to` rather than past it.
static func ease_to(at: float, to: float, speed: float, delta: float) -> Vector2:
	if delta <= 0.0:
		return Vector2(at, speed)
	var omega := 2.0 / TURN_TIME
	var x := omega * delta
	var k := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := clampf(at - to, -TURN_SPEED * TURN_TIME, TURN_SPEED * TURN_TIME)
	var goal := at - change
	var temp := (speed + omega * change) * delta
	speed = (speed - omega * temp) * k
	var now := goal + (change + temp) * k
	if (to - at > 0.0) == (now > to):
		return Vector2(to, 0.0)
	return Vector2(now, speed)


func on_screen_resized() -> void:
	var screen: Vector2 = game.get_viewport().get_visible_rect().size
	var view: Array = PixelView.layout(screen, target_height, turning)
	var scale: float = view[0]
	if close_up > 0.0:
		scale = close_up
		view[1] = Vector2i((screen / scale / 2.0).ceil()) * 2
	# A margin of pixels around the screen leaves room for the sub-pixel camera shift.
	image_size = view[1] + Vector2i(2, 2) * PixelView.MARGIN + _spare * 2
	_whole_scale = scale
	scale *= zoom
	view_scale = scale
	_zoom_shift = screen * 0.5 * (1.0 - zoom)
	viewport.size = image_size
	graded_vp.size = image_size
	tilt_shift.resize(image_size)
	graded.size = Vector2(image_size)
	container.size = Vector2(image_size)
	container.scale = Vector2(scale, scale)
	container.position = ((-Vector2.ONE * PixelView.MARGIN - Vector2(_spare)) * scale + _zoom_shift).round()
	if camera != null:
		camera.size = PixelView.camera_size(image_size.y)
	layout_ui(KeysFit.safe_rect(game.get_viewport()))


## A point of the world's picture takes `px` screen pixels from now on (0: as the zoom set has it), see close_up.
func look_close(px: float) -> void:
	if is_equal_approx(px, close_up):
		return
	close_up = px
	if px > 0.0:
		set_view_mode(false, 0.0)
	on_screen_resized()


## Draws the picture `to` times as large about the screen's middle (see `zoom`); `least` is how far it may back off this
## time (BACK_OFF at the most): the image is made larger by no more than that needs.
func set_zoom(to: float, least := BACK_OFF) -> void:
	least = maxf(least, BACK_OFF)
	_asked = maxf(to, least)
	_least = least if _asked < 0.999 else 1.0
	_zoom_picture()


## Draws the camera back, `part` 0 (not at all) to 1: by whole pixels of the screen where the picture's are several wide, so that they
## are all alike once it stands still. Not in the first person, nor seen from behind.
func draw_back(part: float) -> void:
	back = lerpf(1.0, _back_far(), part) if not perspective else 1.0
	_zoom_picture()


func _back_far() -> float:
	return maxf(BACK_FAR, ceilf(_whole_scale * BACK_FAR - 0.1) / _whole_scale) if _whole_scale >= 2.0 else BACK_FAR


## Half the picture (units of the screen plane) as it is once the camera is drawn all the way back, whatever it is now.
func half_drawn_back() -> Vector2:
	return game.get_viewport().get_visible_rect().size * 0.5 / maxf(_whole_scale * _asked * _back_far(), 0.01) / PixelView.PIXELS_PER_UNIT


func _zoom_picture() -> void:
	var to := _asked * back
	if is_equal_approx(to, zoom):
		return
	zoom = to
	var spare := Vector2i.ZERO
	var least := _least * (BACK_FAR if back < 0.999 else 1.0)
	if zoom < 0.999:
		var screen: Vector2 = game.get_viewport().get_visible_rect().size
		spare = Vector2i((screen / _whole_scale * (1.0 / least - 1.0) * 0.5).ceil())
	if spare != _spare:
		_spare = spare
		on_screen_resized()
		return
	view_scale = _whole_scale * zoom
	container.scale = Vector2(view_scale, view_scale)
	_zoom_shift = game.get_viewport().get_visible_rect().size * 0.5 * (1.0 - zoom)


func layout_ui(rect: Rect2) -> void:
	safe_rect = rect
	game.hud.fit(rect, turning, KeysFit.whole(game.get_viewport()))


## Browsers do not always report toolbars appearing or hiding, so the visible part
## of the screen is re-checked twice a second; in a phone's app, where nothing tells of
## the keyboard coming up or going, ten times a second.
func poll_safe_rect(delta: float) -> void:
	if not _web and not OS.has_feature("mobile"):
		return
	safe_clock += delta
	if safe_clock < (0.5 if _web else 0.1):
		return
	safe_clock = 0.0
	var r := KeysFit.safe_rect(game.get_viewport())
	if not r.is_equal_approx(safe_rect):
		layout_ui(r)


## Where world point `p` is on the low-res image, in its pixels (far off it when it is
## behind the first-person camera).
func image_of(p: Vector3) -> Vector2:
	if perspective:
		if camera.is_position_behind(p):
			return Vector2(-100000.0, -100000.0)
		return camera.unproject_position(p)
	var center := PixelView.plane_of(Vector2(camera.global_position.x, camera.global_position.z))
	return (PixelView.screen_plane(p) - center) * PixelView.PIXELS_PER_UNIT + Vector2(image_size) * 0.5


## The view ray through low-res image point `at` of the first-person camera, in world
## units: [origin, direction].
func first_person_ray(at: Vector2) -> Array:
	return [camera.project_ray_origin(at), camera.project_ray_normal(at)]


## Where world point `p` is on the screen, in screen pixels (as drawn this frame).
func screen_of(p: Vector3) -> Vector2:
	if perspective:
		return container.position + image_of(p) * view_scale
	var offset := (PixelView.screen_plane(p) - cam_target - cam_reeled) * PixelView.PIXELS_PER_UNIT
	return (Vector2(image_size) / 2.0 - Vector2.ONE * PixelView.MARGIN - Vector2(_spare) + offset) * view_scale + _zoom_shift


## The point over the player the camera follows: the head's height off eye_y (the photo
## mode's free point instead, free_at).
func _eye() -> Vector3:
	if free_at.is_finite():
		return free_at
	var p: Vector3 = game.player.position
	return Vector3(p.x, (p.y if is_nan(eye_y) else eye_y) + 0.5, p.z)


## eye_y eases after the player's feet for `delta` seconds, at most EYE_LAG behind them.
func ease_eye(delta: float) -> void:
	var feet: float = game.player.position.y
	eye_y = feet if is_nan(eye_y) else clampf(lerpf(eye_y, feet, minf(1.0, delta * EYE_EASE)), feet - EYE_LAG, feet + EYE_LAG)


## The camera renders from a whole pixel; the leftover fraction of a pixel shifts the
## upscaled image, so the view glides smoothly while the pixel art stays on its grid.
func update(delta: float) -> void:
	if camera == null:
		return
	var now := Time.get_ticks_usec()
	if real_time:
		delta = minf((now - _real_at) / 1000000.0, 0.1) if _real_at > 0 else 0.0
	_real_at = now
	var player = game.player
	if _save_at > 0 and Time.get_ticks_msec() >= _save_at:
		_save_at = 0
		game.settings.save()
	_tire(delta)
	_place_grade()
	var fov: float = ORBIT_FOVS[clampi(game.settings.perspective, 0, ORBIT_FOVS.size() - 1)]
	if close_up > 0.0:
		set_view_mode(false, 0.0)
	elif game.settings.first_person != first_person or (fov != orbit_fov and not first_person):
		set_view_mode(game.settings.first_person, fov)
	if perspective:
		_first_person_frame(player, delta)
		return
	_glide(delta)
	ease_eye(delta)
	var target: Vector2 = PixelView.screen_plane(_eye())
	if lift != 0.0:
		target.y += lift / maxf(view_scale, 0.01) / PixelView.PIXELS_PER_UNIT
	var reeled := _reel(delta, player)
	if free_at.is_finite():
		target = PixelView.screen_plane(free_at)
		reeled = Vector2.ZERO
	elif follow.is_finite():
		target = PixelView.screen_plane(follow)
		reeled = Vector2.ZERO
	else:
		target += aside + lean
	cam_target = cam_target.lerp(target, minf(1.0, delta * (FOLLOW_PACE if follow.is_finite() else 6.0)))
	# The reel's swing rides on the eased line of the walk, not eased itself: in time with the figure (the owner's pick 2026-12-18).
	cam_reeled = reeled
	var aim := cam_target + reeled
	var snapped := PixelView.snap_grid(aim)
	var frac := (aim - snapped) * PixelView.PIXELS_PER_UNIT
	if _shake_left > 0.0:
		# Whole pixels of the camera, so the picture shakes on its grid and nothing past
		# the rendered image shows.
		_shake_left = maxf(0.0, _shake_left - delta)
		var k := _shake * _shake_left / _shake_time
		snapped += Vector2(randf_range(-k, k), randf_range(-k, k)).round() / PixelView.PIXELS_PER_UNIT
	if push != Vector2.ZERO:
		snapped += push.round() / PixelView.PIXELS_PER_UNIT
	camera.global_transform = PixelView.camera_transform(snapped)
	# (Whole pixels while the grid runs through a point by the player, so the grade's patterns keep to the pixels.)
	origin_px = (snapped * PixelView.PIXELS_PER_UNIT).round() - Vector2(image_size) / 2.0
	PixelView.give(grade_mat, &"view_origin", origin_px)
	if lcd_ink_mat != null:
		PixelView.give(lcd_ink_mat, &"view_origin", origin_px)
	# Set once, rounded, and only when it moved: each set tells the canvas of a changed rect.
	var shift := ((-Vector2.ONE * PixelView.MARGIN - Vector2(_spare) - frac) * view_scale + _zoom_shift).round()
	if container.position != shift:
		container.position = shift
	# The drops and the frost on the screen keep to the screen, not to the gliding picture.
	PixelView.give(grade_mat, &"screen_shift", shift / view_scale + Vector2.ONE * PixelView.MARGIN)
	if game.settings.value("crt") != 0 or crt_held or sway > 0.0 or trip > 0.0 or spores != Vector2.ZERO or dream > 0.0 or reel > 0.0:
		Crt.frame(grade_mat, game.get_viewport().get_visible_rect().size, container.position, view_scale,
			Engine.get_process_frames())
	player.place_sprite()
	send_player_pos(player.position)


## A frame of the first-person view (the camera at the eyes) or the perspective view (the
## camera back from the player, orbit_distance): the picture not shifted.
func _first_person_frame(player, delta: float) -> void:
	var b := Basis.from_euler(Vector3(look_pitch, look_yaw, 0.0))
	if first_person:
		camera.global_transform = Transform3D(b, player.position + Vector3(0.0, EYE, 0.0))
	else:
		ease_eye(delta)
		camera.global_transform = Transform3D(b, _orbit_aim() + b.z * orbit_distance())
	cam_target = PixelView.screen_plane(player.position + Vector3(0.0, 0.5, 0.0))
	grade_mat.set_shader_parameter("view_origin", Vector2.ZERO)
	container.position = (-Vector2.ONE * PixelView.MARGIN * view_scale).round()
	if crosshair.size != game.get_viewport().get_visible_rect().size:
		crosshair.size = game.get_viewport().get_visible_rect().size
		crosshair.queue_redraw()
	grade_mat.set_shader_parameter("screen_shift", container.position / view_scale + Vector2.ONE * PixelView.MARGIN)
	if game.settings.value("crt") != 0 or crt_held or sway > 0.0 or trip > 0.0 or spores != Vector2.ZERO or dream > 0.0 or reel > 0.0:
		Crt.frame(grade_mat, game.get_viewport().get_visible_rect().size, container.position, view_scale,
			Engine.get_process_frames())
	player.place_sprite()
	send_player_pos(player.position)


## How far back from the point it aims at the perspective view's camera stands: as far as
## makes the ground across the picture's height about as long as in the usual view.
func orbit_distance() -> float:
	if orbit_fov <= 0.0:
		return 0.0
	var ground := PixelView.camera_size(image_size.y) * 0.5 * cos(-ORBIT_PITCH)
	return ground / tan(deg_to_rad(orbit_fov) * 0.5)


## The point the perspective view's camera aims at: over the player's feet, eased up and
## down as the usual view's (eye_y).
func _orbit_aim() -> Vector3:
	var p: Vector3 = game.player.position
	return Vector3(p.x, (p.y if is_nan(eye_y) else eye_y) + ORBIT_AIM, p.z)


## Eases the blur and the dark behind a system menu towards on (`open`) or off over
## `delta` seconds; returns how far it is, eased (0..1). Called by the HUD, which keeps
## running while the game is paused.
func ease_menu_blur(open: bool, delta: float) -> float:
	open = open or held.has("menu_blur")
	menu_blur = move_toward(menu_blur, 1.0 if open else 0.0, delta / (MENU_BLUR_IN if open else MENU_BLUR_OUT))
	# Eased, so it starts and ends softly.
	var k := smoothstep(0.0, 1.0, menu_blur)
	if grade_mat == null or menu_blur == _menu_blur_set:
		return k
	if _menu_blur_set == 0.0:
		# The linear-filtered picture the blur reads (Crt.apply binds it too).
		grade_mat.set_shader_parameter("crt_view", image_texture())
	_menu_blur_set = menu_blur
	set_grade("menu_blur", k)
	_place_grade()
	return k


## Puts the grade on the small picture or, while an effect needs the screen's own pixels (see graded_vp), on the
## container. Everything else in the grade goes by the picture's pixels: the same picture either way.
func _place_grade() -> void:
	if grade_mat == null:
		return
	var whole: bool = sway > 0.0 or trip > 0.0 or spores != Vector2.ZERO or dream > 0.0 or menu_blur > 0.0 or storm_blur > 0.0 \
		or grade_mat.get_shader_parameter("crt_on") == true
	if not whole:
		var drops = grade_mat.get_shader_parameter("drop_state")
		var frost = grade_mat.get_shader_parameter("frost_state")
		var bow = grade_mat.get_shader_parameter("rainbow")
		whole = (drops is Vector4 and (drops.y > 0.0 or drops.z > 0.0)) \
			or (frost is Vector2 and frost.y > 0.0) or (bow is Vector4 and bow.x > 0.0)
	var on_glass := grade_mat if whole else (tilt_shift.glass_mat if tilt_shift.level > 0 else null)
	var on_picture := null if whole else grade_mat
	# The always-on screen's own half is the grade's, over the flat colours it draws the world in (HudFade).
	if lcd > 0 and not aod_shown:
		_turn_lcd()
		on_glass = lcd_mat
		on_picture = lcd_ink_mat
	grade_whole = on_glass != null and on_glass != tilt_shift.glass_mat
	if container.material != on_glass:
		container.material = on_glass
	if graded.material != on_picture:
		graded.material = on_picture


## Shows look `i` (Crt.LOOKS), palette `palette` and pixel size `pixel` on the world's picture.
func set_look(i: int, palette: int, pixel: int) -> void:
	lcd = i if Crt.is_lcd(i) else 0
	_tilt_melts = palette == 0 and pixel == 0
	_place_tilt()
	Crt.apply(grade_mat, i, palette, pixel, image_texture())
	if lcd > 0 and lcd_mat == null:
		lcd_ink_mat = ShaderMaterial.new()
		lcd_ink_mat.shader = LcdInkShader
		lcd_ink_mat.set_shader_parameter("view_origin", origin_px)
		lcd_mat = ShaderMaterial.new()
		lcd_mat.shader = LcdShader
		# What set_grade told before these were made.
		for u: Dictionary in LcdShader.get_shader_uniform_list():
			var v: Variant = grade_mat.get_shader_parameter(u.name)
			if v != null:
				lcd_mat.set_shader_parameter(u.name, v)
	if lcd > 0:
		for mat: ShaderMaterial in [lcd_ink_mat, lcd_mat]:
			mat.set_shader_parameter("lilac_on", Crt.is_lilac(lcd))
	send_flat()
	_place_grade()


## Sets the tilt shift `i` (an index into TiltShift.LEVELS).
func set_tilt(i: int) -> void:
	tilt_level = i
	_place_tilt()
	_place_grade()


## Draws the tilt shift where it has a part, and gives the grade the picture to read.
func _place_tilt() -> void:
	tilt_shift.show(tilt_level if lcd == 0 and not aod_shown else 0, _tilt_melts, grade_mat)
	var tex := image_texture()
	if graded.texture != tex:
		graded.texture = tex
		grade_mat.set_shader_parameter("crt_view", tex)


## Tells the 3D shaders how to draw: as ever, in flat tones for an LCD look, or in flat colours for the always-on
## screen (the global `aod_flat`).
func send_flat() -> void:
	RenderingServer.global_shader_parameter_set("aod_flat", 1.0 if aod_shown else (Crt.LCD_FLAT if lcd > 0 else 0.0))


## The always-on screen's black half is come (`on`) or gone (HudFade): the world in flat colours meanwhile.
func show_aod(on: bool) -> void:
	aod_shown = on
	_place_tilt()
	send_flat()
	_place_grade()


## Whether the inverted LCD look is inverted here and now: by the sky's light that comes down to the player.
func _turn_lcd() -> void:
	var sky: float = game.sky.light_at(game.player.position.y) if game.sky != null and game.world != null and game.player != null else 1.0
	PixelView.give(lcd_ink_mat, &"night", 1.0 if sky < Crt.LCD_NIGHT.y else 0.0)
	var inverted := Crt.lcd_inverted(lcd, sky, _lcd_inverted)
	if inverted != _lcd_inverted:
		_lcd_inverted = inverted
		lcd_mat.set_shader_parameter("inverted", 1.0 if inverted else 0.0)


## Shakes the picture by up to `pixels` low-res pixels for `time` seconds, fading.
func shake(pixels: float, time := SHAKE_TIME) -> void:
	_shake = maxf(pixels, _shake * _shake_left / _shake_time if _shake_left > 0.0 else 0.0)
	_shake_left = time
	_shake_time = time


# --- What the other modules ask of the view's parts (UI-4) --------------------------------

## The sound hears in 3D through the world's image (the listener's viewport).
func listen_3d() -> void:
	viewport.audio_listener_enable_3d = true


## The camera's turn (its basis), for the ear that turns with it.
func camera_basis() -> Basis:
	return camera.global_transform.basis


## Where the world's image stands on the screen (its container's corner).
func image_origin() -> Vector2:
	return container.global_position


## A parameter of the colour grading's material (its shader), and of the LCD looks' (the photo's filters, the dark
## behind a menu and of the always-on screen; one it does not have is no matter).
func set_grade(name: String, v: Variant) -> void:
	grade_mat.set_shader_parameter(name, v)
	if lcd_mat != null:
		lcd_mat.set_shader_parameter(name, v)


## The world image's antialiasing.
func msaa() -> Viewport.MSAA:
	return viewport.msaa_3d


## The world's image before the grade as a texture (for the grade and the CRT filter): with the tilt shift, if it is on.
func image_texture() -> Texture2D:
	return tilt_shift.down.get_texture() if tilt_shift.level > 0 else viewport.get_texture()


## The world's picture for the photo mode's small pictures: with an LCD look the ink's, the 3D view's own being flat
## tones no one should see.
func shown_texture() -> Texture2D:
	return graded_vp.get_texture() if lcd > 0 else viewport.get_texture()


## Gives the shaders the player's place (`player_pos`) when it moved: a global's set is a write
## to every material's uniforms.
func send_player_pos(at: Vector3) -> void:
	if at == player_pos_sent:
		return
	player_pos_sent = at
	RenderingServer.global_shader_parameter_set(&"player_pos", at)
