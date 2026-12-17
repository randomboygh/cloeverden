extends Control
## The photo mode (plan/backlog.md 2г item 28, «Фоторежим»): the interface hides, the camera is
## let go of the player (CameraRig.free_at) and moved by a finger or the mouse dragged over the
## world, or by the walk keys, within REACH of the player (the world is built round the player
## only); it turns and tilts as the usual view and zooms by the pixel size (ZOOMS, two fingers
## pinched, the mouse wheel). A frame (FRAMES, photo_frame.gdshader) is drawn over the picture
## and a filter (FILTERS, grade.gdshader's photo_filter) colours it; the shutter takes the screen
## as it is, the frame too, without the buttons, into a PNG (PhotoFile). A tap on the world hides
## the buttons and brings them back. The world goes on (a server's world cannot stop); the player
## stands still meanwhile (Main: `playing`). Escape, the phone's back or the close button leave it.
##
## Made by the HUD on first use (Hud.open_photo) in its layer, beside it, as it hides the HUD.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Keys := preload("res://src/client/input/keys.gd")
const PhotoFile := preload("res://src/client/ui/photo_file.gd")
const FrameShader := preload("res://shaders/photo_frame.gdshader")

## World units the free camera may go from the player: about two chunks, so the screen stays
## within the chunks a phone builds round the player (ChunkStreamer PHONE_REACH, PLANTS_MARGIN).
const REACH := 12.0
## World units a second the walk keys move the camera.
const KEY_SPEED := 8.0
## The pixel sizes the zoom steps through (as Settings.PIXEL_SIZES, a step further in).
const ZOOMS := [0.75, 0.875, 1.0, 1.25, 1.5, 2.0]
## How much two fingers must part or close to zoom a step.
const PINCH_STEP := 1.25
## Screen pixels a press may move and still be a tap (hides or shows the buttons).
const TAP_SLOP := 12.0
## Frames and filters, by name (their numbers are the shaders').
const FRAMES := ["[photo_frame_none]", "[photo_frame_polaroid]", "[photo_frame_film]", "[photo_frame_old]",
	"[photo_frame_vignette]"]
const FRAME_OLD := 3
const FILTERS := ["[photo_filter_none]", "[photo_filter_bw]", "[photo_filter_sepia]", "[photo_filter_warm]"]
const FILTER_SEPIA := 2
## Seconds the line over the picture (a frame's name, where a picture went) stays.
const NOTE_TIME := 3.0
const FLASH_TIME := 0.35
## UI pixels the line over the picture (a frame's name, where a picture went) wraps at.
const NOTE_WIDTH := 300.0

signal closed

var game
var on := false
var frame := 0
var filter := 0
## The pixel size (ZOOMS index) and the camera's turn and tilt before the mode: put back after it.
var zoom := 2
var _turn_before := 0
var _tilt_before := 0
var _frame_rect: ColorRect
var _frame_mat: ShaderMaterial
## The buttons' layer, scaled as the HUD.
var _ui: Control
var _bar: VBoxContainer
var _caption: Label
var _note: Label
var _note_left := 0.0
var _flash: ColorRect
var _flash_left := 0.0
var _shown := true
var _shooting := false
## The fingers down on the world, by index: their screen positions.
var _fingers := {}
var _pinch_from := 0.0
## A press on the world (a finger or the left button): where it began and whether it moved past TAP_SLOP.
var _press_at := Vector2.INF
var _dragged := false
var _last_touch_ms := -100000


func _init(g) -> void:
	game = g
	name = "PhotoMode"
	visible = false
	# Over the whole screen: the world's taps and drags are the mode's (_gui_input).
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_frame_mat = ShaderMaterial.new()
	_frame_mat.shader = FrameShader
	_frame_rect = ColorRect.new()
	_frame_rect.material = _frame_mat
	_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame_rect)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_color", Color(0.25, 0.23, 0.2))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_build_bar()


func _build_bar() -> void:
	_bar = VBoxContainer.new()
	_bar.add_theme_constant_override("separation", 4)
	_ui.add_child(_bar)
	_note = UiStyle.label("", UiStyle.INK)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = NOTE_WIDTH
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_note.add_theme_constant_override("outline_size", 4)
	_note.modulate.a = 0.0
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# At the top, off the polaroid's caption and the buttons.
	_ui.add_child(_note)
	var view := _row()
	var turn_left := _button(view, "turn_right", "[turn_the_world_left_hold]", Callable())
	var turn_right := _button(view, "turn_left", "[turn_the_world_right_hold]", Callable())
	for side: Array in [[turn_left, -1], [turn_right, 1]]:
		var dir: int = side[1]
		side[0].button_down.connect(func() -> void: game.view.hold_turn(dir))
		side[0].button_up.connect(func() -> void: game.view.release_turn(dir))
	_button(view, "tilt_up", "[tilt_the_camera_steeper]", func() -> void: game.view.tilt_by(1))
	_button(view, "tilt_down", "[tilt_the_camera_lower]", func() -> void: game.view.tilt_by(-1))
	_button(view, "minus", "[photo_zoom_out]", zoom_by.bind(-1))
	_button(view, "plus", "[photo_zoom_in]", zoom_by.bind(1))
	var take := _row()
	_button(take, "close", "[photo_leave]", leave)
	_button(take, "photo_frame", "[photo_next_frame]", next_frame)
	_button(take, "photo_filter", "[photo_next_filter]", next_filter)
	var shutter := Kit.framed_button("photo", "[photo_take]", shoot, Vector2(88, 40))
	UiStyle.accent(shutter)
	take.add_child(shutter)


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 4)
	_bar.add_child(r)
	return r


func _button(parent: Node, icon: String, tip: String, action: Callable) -> Button:
	var b := Kit.framed_button(icon, tip, action)
	parent.add_child(b)
	return b


## Into the photo mode: the HUD hides, the camera stays where it is and is let go of the player.
func enter() -> void:
	if on:
		return
	on = true
	visible = true
	_shown = true
	_ui.visible = true
	_fingers.clear()
	_press_at = Vector2.INF
	var view = game.view
	_turn_before = view.turn_steps
	_tilt_before = view.tilt_steps
	var size_now: float = game.settings.pixel_size()
	zoom = 0
	for i in ZOOMS.size():
		if absf(ZOOMS[i] - size_now) < absf(ZOOMS[zoom] - size_now):
			zoom = i
	view.free_at = _player_eye()
	game.hud.visible = false
	_set_frame(frame)
	_set_filter(filter)
	_say(FRAMES[frame] if frame > 0 else ("[photo_hint]" if game.controls.touch else "[photo_hint_keys]"))
	Journal.info("ui", "photo mode on")


## Back to the game: the camera follows the player again, turned, tilted and zoomed as before.
func leave() -> void:
	if not on:
		return
	on = false
	visible = false
	var view = game.view
	view.free_at = Vector3.INF
	view.turn_by(posmod(_turn_before - view.turn_steps + 4, view.TURNS) - 4)
	view.tilt_by(_tilt_before - view.tilt_steps)
	_set_zoom(game.settings.pixel_size())
	view.set_grade("photo_filter", 0)
	game.hud.visible = true
	Journal.info("ui", "photo mode off")
	closed.emit()


func next_frame() -> void:
	_set_frame((frame + 1) % FRAMES.size())
	# The old photo looks old in sepia; the filter can still be changed after.
	if frame == FRAME_OLD and filter == 0:
		_set_filter(FILTER_SEPIA)
	_say(FRAMES[frame])


func next_filter() -> void:
	_set_filter((filter + 1) % FILTERS.size())
	_say(FILTERS[filter])


## Zooms a step in (`by` 1) or out (-1).
func zoom_by(by: int) -> void:
	var to := clampi(zoom + by, 0, ZOOMS.size() - 1)
	if to == zoom:
		return
	zoom = to
	_set_zoom(ZOOMS[zoom])


func _set_frame(i: int) -> void:
	frame = i
	_frame_mat.set_shader_parameter("frame", frame)
	_caption.visible = frame == 1


func _set_filter(i: int) -> void:
	filter = i
	game.view.set_grade("photo_filter", filter)


func _set_zoom(pixel_size: float) -> void:
	var view = game.view
	var height: float = PixelView.TARGET_HEIGHT / pixel_size
	if view.target_height != height:
		view.target_height = height
		view.on_screen_resized()


## Takes the picture: the buttons hide for a frame, the screen is read with the frame on it.
func shoot() -> void:
	if _shooting or not on:
		return
	_shooting = true
	_ui.visible = false
	_flash.color.a = 0.0
	# One frame drawn without the buttons, then it is read.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_ui.visible = _shown and on
	_flash_left = FLASH_TIME
	var said := PhotoFile.save(img) if img != null and not img.is_empty() else "[photo_failed]"
	_shooting = false
	_say(said)
	if not _shown:
		# The buttons are hidden: the line shows anyway.
		_ui.visible = true
		_bar.visible = false


func _say(text: String) -> void:
	_note.text = text
	_note.modulate.a = 1.0
	_note_left = NOTE_TIME


func _show_buttons(show: bool) -> void:
	_shown = show
	_ui.visible = show
	_bar.visible = true


## Where the camera looks at the player: over the feet, as the usual view.
func _player_eye() -> Vector3:
	var p: Vector3 = game.player.position
	return Vector3(p.x, p.y + 0.5, p.z)


func _process(delta: float) -> void:
	if not on:
		return
	if game.player == null or game.character.is_dead() or (game.menu != null and game.menu.is_open):
		leave()
		return
	_fit()
	var view = game.view
	# The camera does not drift round by itself while a picture is being chosen.
	view.wake()
	if game.cursor != null:
		game.cursor.visible = false
	var move := Vector2.ZERO
	if not game.hud.typing():
		for k: Array in [["walk_left", Vector2.LEFT], ["walk_right", Vector2.RIGHT], ["walk_up", Vector2.UP],
				["walk_down", Vector2.DOWN]]:
			if Keys.held(k[0]):
				move += k[1]
	var w: Vector2 = PixelView.world_dir(move.normalized()) * KEY_SPEED * delta
	# Kept within REACH also when the player is carried away (a vessel, a push).
	_move_to(view.free_at + Vector3(w.x, 0.0, w.y))
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left / 0.5, 0.0, 1.0)
		if _note_left <= 0.0 and not _shown:
			_ui.visible = false
	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		_flash.color.a = 0.8 * _flash_left / FLASH_TIME


## Lays the frame over the whole screen and the buttons out as the HUD (its scale and safe rect).
func _fit() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	if size != screen:
		size = screen
		_frame_rect.size = screen
		_flash.size = screen
	var px: float = game.view.view_scale
	_frame_mat.set_shader_parameter("size", screen)
	_frame_mat.set_shader_parameter("px", px)
	var hud: Control = game.hud
	_ui.position = hud.position
	_ui.scale = hud.scale
	_ui.size = hud.size
	_bar.size = Vector2.ZERO
	var bar := _bar.get_combined_minimum_size()
	_bar.size = bar
	_bar.position = Vector2(floorf((hud.size.x - bar.x) * 0.5), hud.size.y - bar.y - 8.0)
	var width := minf(NOTE_WIDTH, hud.size.x - 16.0)
	_note.custom_minimum_size.x = width
	_note.size = Vector2(width, 0.0)
	_note.position = Vector2(floorf((hud.size.x - width) * 0.5), 8.0)
	if frame == 1:
		# The polaroid's caption in the middle of its wide strip below (photo_frame.gdshader).
		var cells := (screen / px).floor()
		var b := maxf(2.0, floorf(minf(cells.x, cells.y) * 0.045))
		var strip := b * 3.5 * px
		_caption.text = Lang.line("[photo_caption]", [game.clock.SEASONS[game.clock.season], game.clock.day])
		_caption.add_theme_font_size_override("font_size", maxi(8, int(strip * 0.3 / 8.0) * 8))
		_caption.position = Vector2(0.0, screen.y - strip)
		_caption.size = Vector2(screen.x, strip)


## Moves the free camera to `at`, no farther than REACH from the player.
func _move_to(at: Vector3) -> void:
	var p: Vector3 = game.player.position
	var off := Vector2(at.x - p.x, at.z - p.z)
	if off.length() > REACH:
		off = off.normalized() * REACH
	game.view.free_at = Vector3(p.x + off.x, at.y, p.z + off.y)


## Drags the camera so the world follows a finger moved `by` screen pixels.
func _drag(by: Vector2) -> void:
	var view = game.view
	var plane: Vector2 = PixelView.screen_plane(view.free_at) - by / (view.view_scale * PixelView.PIXELS_PER_UNIT)
	_move_to(PixelView.world_at(plane, view.free_at.y))


## The keys: none reaches the game meanwhile (the bag, the hands, the pause menu).
func _input(event: InputEvent) -> void:
	if not on or not event is InputEventKey:
		return
	if event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				leave()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				shoot()
			KEY_H:
				_show_buttons(not _shown)
			_:
				match Keys.action_of(event.physical_keycode):
					"photo":
						leave()
					"turn_left":
						game.view.hold_turn(-1)
					"turn_right":
						game.view.hold_turn(1)
					"tilt_down":
						game.view.tilt_by(-1)
					"tilt_up":
						game.view.tilt_by(1)
	elif not event.pressed:
		match Keys.action_of(event.physical_keycode):
			"turn_left":
				game.view.release_turn(-1)
			"turn_right":
				game.view.release_turn(1)
	get_viewport().set_input_as_handled()


## Fingers and the mouse on the world (the whole screen under the buttons, which take their own).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		_touch(event)
	elif event is InputEventMouse:
		# A finger also comes as the mouse (the engine's and a browser's own): the touches handle it.
		if event.device != InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec() - _last_touch_ms > 600:
			_mouse(event)
	accept_event()


func _touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
			if _fingers.size() == 1:
				_press_at = event.position
				_dragged = false
			else:
				_dragged = true
				_pinch_from = _spread()
		elif _fingers.has(event.index):
			_fingers.erase(event.index)
			if _fingers.is_empty():
				if not _dragged and _press_at.is_finite():
					_show_buttons(not _shown)
				_press_at = Vector2.INF
			else:
				_pinch_from = _spread()
		return
	if not _fingers.has(event.index):
		return
	_fingers[event.index] = event.position
	if _fingers.size() >= 2:
		var now := _spread()
		if _pinch_from > 0.0 and now / _pinch_from >= PINCH_STEP:
			zoom_by(1)
			_pinch_from = now
		elif _pinch_from > 0.0 and now / _pinch_from <= 1.0 / PINCH_STEP:
			zoom_by(-1)
			_pinch_from = now
	else:
		if event.position.distance_to(_press_at) > TAP_SLOP:
			_dragged = true
		if _dragged:
			_drag(event.relative)


func _mouse(event: InputEventMouse) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_by(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_by(-1)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press_at = event.position
					_dragged = false
				elif _press_at.is_finite():
					if not _dragged:
						_show_buttons(not _shown)
					_press_at = Vector2.INF
	elif event is InputEventMouseMotion and _press_at.is_finite():
		if event.position.distance_to(_press_at) > TAP_SLOP:
			_dragged = true
		if _dragged:
			_drag(event.relative)


## The distance between the first two fingers down.
func _spread() -> float:
	var at: Array = _fingers.values()
	return (at[0] as Vector2).distance_to(at[1]) if at.size() >= 2 else 0.0
