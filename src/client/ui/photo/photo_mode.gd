extends Control
## The photo mode (plan/backlog.md 2г item 28, «Фоторежим»): the interface hides, the camera is
## let go of the player (CameraRig.free_at) and moved by a finger or the mouse dragged over the
## world, or by the walk keys, within REACH of the player (the world is built round the player
## only); it turns and tilts as the usual view and zooms by the pixel size (ZOOMS, two fingers
## pinched, the mouse wheel). The picture's proportions (ASPECTS) are shown by a crop, the screen
## shaded round it; a frame (FRAMES, photo_frame.gdshader) is drawn round the crop and a filter
## (FILTERS, looks of the popular film LUTs: grade.gdshader's photo_*) colours the world. The
## shutter reads the crop as it is, the frame too, without the buttons, into a PNG (PhotoFile),
## which «Поделиться» hands to the phone's own sharing (Share.image) where there is one. A tap on
## the world hides the buttons and brings them back. The world goes on (a server's world cannot
## stop); alone in one's own world «Замереть» stops it (Engine.time_scale 0, the camera on the
## real time, CameraRig.real_time). The player stands still meanwhile (Main: `playing`). Escape,
## the phone's back or the close button leave it.
##
## Made by the HUD on first use (Hud.open_photo) in its layer, beside it, as it hides the HUD.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Share := preload("res://src/client/common/share.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const KitScreen := preload("res://src/client/ui/kit/screen.gd")
const Keys := preload("res://src/client/input/keys.gd")
const PhotoFile := preload("res://src/client/ui/photo/photo_file.gd")
const PhotoStrip := preload("res://src/client/ui/photo/photo_strip.gd")
const SkyTiles := preload("res://src/client/ui/photo/photo_sky_tiles.gd")
const ScreenTiles := preload("res://src/client/ui/photo/photo_screen_tiles.gd")
const Crt := preload("res://src/client/view/camera/crt.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const FrameShader := preload("res://shaders/photo_frame.gdshader")
const PhotoPoints := preload("res://src/client/ui/photo/photo_points.gd")
const PhotoWindow := preload("res://src/client/ui/photo/photo_window.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")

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
## Frames, by name (their numbers are photo_frame.gdshader's).
const FRAMES := ["[photo_frame_none]", "[photo_frame_polaroid]", "[photo_frame_film]", "[photo_frame_old]",
	"[photo_frame_vignette]"]
const POLAROID := 1
## The picture's proportions, width over height (0: the whole screen), and their names.
const ASPECTS := [0.0, 1.0, 4.0 / 3.0, 3.0 / 4.0, 3.0 / 2.0, 16.0 / 9.0, 9.0 / 16.0]
const ASPECT_NAMES := ["[photo_aspect_screen]", "1:1", "4:3", "3:4", "3:2", "16:9", "9:16"]
## Screen pixels kept free round a crop (the shade and its line show).
const CROP_MARGIN := 8.0
## The filters: the looks of the phones' photo apps (Instagram's set, as CSSgram writes them, and
## Telegram's and the gallery's of HyperOS), each made of CSS-like steps: `sepia` and `hue` (degrees,
## both into the colour matrix), `sat`, `contrast`, `gamma`, `bright` (and `tint`, a colour cast),
## tints of the `shadows` and the `lights` (the apps' coloured overlays), `fade` (the blacks lifted)
## and `vignette`. look_uniforms turns one into photo_look.gdshaderinc's uniforms.
const FILTERS := [
	["[photo_filter_none]", {}],
	# Clarendon: more contrast and colour, cool lights.
	["[photo_filter_clear]", {"contrast": 1.2, "sat": 1.35, "lights": Vector3(-0.02, 0.03, 0.06), "shadows": Vector3(0.0, 0.0, 0.02)}],
	# Gingham: soft, a little lilac, matte.
	["[photo_filter_gentle]", {"bright": 1.05, "hue": -10.0, "contrast": 0.85, "sat": 0.85, "fade": 0.08,
		"lights": Vector3(0.03, 0.02, 0.04)}],
	# Juno: warm and very saturated.
	["[photo_filter_juicy]", {"sepia": 0.35, "contrast": 1.15, "bright": 1.12, "sat": 1.8}],
	# Lark: light, cool shadows, the reds calmer.
	["[photo_filter_light]", {"contrast": 0.9, "bright": 1.08, "sat": 0.95, "shadows": Vector3(0.04, 0.04, 0.08),
		"fade": 0.04}],
	# Valencia: warm, faded, a plum in the shadows.
	["[photo_filter_honey]", {"sepia": 0.08, "contrast": 1.08, "bright": 1.08, "shadows": Vector3(0.05, 0.0, 0.04),
		"tint": Vector3(1.03, 1.0, 0.94), "fade": 0.03}],
	# X-Pro II: warm, hard, dark edges.
	["[photo_filter_cross]", {"sepia": 0.3, "contrast": 1.25, "lights": Vector3(0.04, 0.04, 0.0), "vignette": 0.6}],
	# Lo-Fi: deep contrast and colour, dark edges.
	["[photo_filter_deep]", {"sat": 1.1, "contrast": 1.5, "vignette": 0.5}],
	# Nashville: pink lights, blue lifted shadows.
	["[photo_filter_peach]", {"sepia": 0.2, "contrast": 1.2, "bright": 1.05, "sat": 1.2,
		"shadows": Vector3(0.0, 0.03, 0.08), "lights": Vector3(0.06, 0.0, -0.02), "tint": Vector3(1.04, 0.97, 0.94)}],
	# 1977: a pink seventies print.
	["[photo_filter_retro]", {"contrast": 1.1, "bright": 1.1, "sat": 1.3, "fade": 0.05,
		"shadows": Vector3(0.1, 0.02, 0.07), "tint": Vector3(1.05, 0.97, 1.02)}],
	# Amaro: bright, saturated, a little cooler.
	["[photo_filter_vivid]", {"hue": -10.0, "contrast": 0.9, "bright": 1.1, "sat": 1.5, "fade": 0.03}],
	# Rise: a warm glow, soft.
	["[photo_filter_dawn]", {"bright": 1.05, "sepia": 0.2, "contrast": 0.9, "sat": 0.9,
		"lights": Vector3(0.06, 0.04, 0.0), "fade": 0.05}],
	# Hudson: bright and cool.
	["[photo_filter_breeze]", {"bright": 1.15, "contrast": 0.9, "sat": 1.1, "tint": Vector3(0.92, 0.98, 1.06),
		"shadows": Vector3(0.0, 0.02, 0.06)}],
	# Aden: pastel, the hue turned.
	["[photo_filter_pastel]", {"hue": -20.0, "contrast": 0.9, "sat": 0.85, "bright": 1.15, "fade": 0.06}],
	# Reyes: washed-out vintage.
	["[photo_filter_faded]", {"sepia": 0.22, "bright": 1.1, "contrast": 0.85, "sat": 0.75, "fade": 0.1}],
	# Telegram's «Enhance», the gallery's «Яркий»: more colour and contrast.
	["[photo_filter_bright]", {"sat": 1.25, "contrast": 1.1, "bright": 1.03}],
	# The gallery's warm and cold.
	["[photo_filter_warm]", {"sat": 1.05, "tint": Vector3(1.08, 1.0, 0.86)}],
	["[photo_filter_cold]", {"sat": 0.9, "tint": Vector3(0.86, 0.96, 1.12), "shadows": Vector3(0.0, 0.02, 0.06)}],
	# Teal and orange, the films' grade.
	["[photo_filter_teal_orange]", {"sat": 1.1, "contrast": 1.1, "shadows": Vector3(-0.04, 0.03, 0.09),
		"lights": Vector3(0.1, 0.03, -0.06)}],
	# Moon: black and white, bright.
	["[photo_filter_bw]", {"sat": 0.0, "contrast": 1.1, "bright": 1.1}],
	# Inkwell and the gallery's «Нуар»: hard black and white, dark edges.
	["[photo_filter_noir]", {"sat": 0.0, "contrast": 1.45, "gamma": 1.1, "vignette": 0.4}],
	# Willow: soft silver black and white.
	["[photo_filter_silver]", {"sat": 0.0, "contrast": 0.95, "bright": 0.97, "fade": 0.06, "tint": Vector3(1.0, 0.99, 0.97)}],
	["[photo_filter_sepia]", {"sepia": 1.0, "contrast": 0.95, "fade": 0.03}],
]
## The photo's own sky (RemoteClock.set_look, on this screen only, at once: Sky.settle): the hours by
## the sun's time (Clock.sun_time: 0.25 sunrise, 0.5 noon, 0.75 sunset), the seasons and the weathers
## (Clock.WEATHERS ids), each with «as in the world» first (-1 in sun, season, weather).
const SUNS := [["[photo_sun_dawn]", 0.265], ["[photo_sun_morning]", 0.36], ["[photo_sun_noon]", 0.5],
	["[photo_sun_evening]", 0.64], ["[photo_sun_sunset]", 0.735], ["[photo_sun_night]", 0.0]]
const WEATHER_IDS := ["clear", "partly_cloudy", "cloudy", "fog", "rain", "downpour", "storm", "light_snow", "snow", "blizzard"]
## The moon's phases by the light they give (Clock.moon_pin: 0 new .. 1 full).
const MOONS := [["[photo_moon_new]", 0.0], ["[photo_moon_crescent]", 0.25], ["[photo_moon_half]", 0.5],
	["[photo_moon_gibbous]", 0.75], ["[photo_moon_full]", 1.0]]
## The moon of the photo's night when none is picked: nearly full, so the land shows.
const NIGHT_MOON := 0.85
## The screen's glass (AirEffects.glass): clear first.
const GLASSES := [["[photo_glass_clear]", {}], ["[photo_glass_drops]", {"drops": 1.0}],
	["[photo_glass_frost]", {"frost": 1.0}]]
## The screen's effects (Crt, as «Графика → Ретро-экран» has them): the looks, the palettes, the pixel's sizes.
const CRT_LOOKS := ["[photo_filter_none]", "[photo_crt_soft]", "[photo_crt_old]", "[photo_crt_tape]", "[photo_crt_lcd]",
	"[photo_crt_lcd_dark]", "[photo_crt_ink]"]
const PALETTES := ["[photo_filter_none]", "[fx_nes]", "[fx_1bit]", "[fx_cga]", "[fx_lilac]"]
const PIXEL_NAMES := ["1×", "2×", "4×"]
## UI pixels a side of the small pictures of the filters and the sky: as big as the buttons (Kit.framed_button).
const TILE_SIDE := 40.0
## Their side where the screen is too low for the open list with the larger ones (a phone on its side).
const LOW_SIDE := 34.0
## The strips' sections (Kit.section): an icon and the title its line names the chosen picture by.
const FILTER_SECTION := ["photo_filter", "[photo_filter]"]
const SKY_SECTIONS := [["clock", "[time_of_day]"], ["season", "[season]"], ["cloud", "[weather]"],
	["moon", "[moon]"], ["drizzle", "[photo_glass]"]]
const SCREEN_SECTIONS := [["device", "[screen_effect]"], ["sliders", "[palette]"], ["cells", "[retro_pixel]"]]
## Seconds the line over the picture (a frame's name, where a picture went) stays.
const NOTE_TIME := 3.0
const FLASH_TIME := 0.35
## UI pixels the line over the picture wraps at, and the choices' list.
const NOTE_WIDTH := 300.0
const LIST_WIDTH := 330.0
## The room between the buttons and the screen's edges.
const EDGE := 8.0

signal closed

var game
var on := false
var frame := 0
var filter := 0
var aspect := 0
## The world stands still (Engine.time_scale 0, «Замереть»).
var frozen := false
## The photo's sky (see SUNS): an index in SUNS, a season (Clock.SPRING..WINTER), an index in
## WEATHER_IDS, an index in MOONS; -1 each: as in the world.
var sun := -1
var season := -1
var weather := -1
var moon := -1
## An index in GLASSES.
var glass := 0
## The screen's effects of the photo (indices in Crt.LOOKS, Crt.PALETTES, Crt.PIXELS): the settings' at first.
var crt_look := 0
## The picture the filters' strip is made over.
var _strip_tex: Texture2D
var palette := 0
var pixel := 0
var _after_rain := 0.0
var _time_before := 1.0
## The pixel size (ZOOMS index) and the camera's turn and tilt before the mode: put back after it.
var zoom := 2
var _turn_before := 0
var _tilt_before := 0
## The picture's crop on the screen, screen pixels.
var crop := Rect2()
var _frame_rect: ColorRect
var _frame_mat: ShaderMaterial
## The buttons' layer, at the HUD's place and scale.
var _ui: KitScreen
var _bar: VBoxContainer
## The choices of a frame or proportions, over the buttons; which is open ("" none, else
## "frame", "filter", "aspect", "sky", "screen"), and the buttons that open each (lit while open).
var _list: PanelContainer
var _list_buttons := {}
var _list_box: VBoxContainer
var _list_of := ""
## The filters' strip of small pictures (PhotoStrip), in its own panel.
var _strip_panel: PanelContainer
var _strip: PhotoStrip
## The sky's strips (hours, seasons, weathers, moons, the glass), in one panel.
var _sky_panel: PanelContainer
var _sky_strips: Array[PhotoStrip] = []
## The screen's effects' strips (looks, palettes, pixel sizes), in one panel.
var _screen_panel: PanelContainer
var _screen_strips: Array[PhotoStrip] = []
var _freeze_button: Button
var _share_button: Button
var _caption: Label
var _note: Label
var _note_left := 0.0
var _flash: ColorRect
var _flash_left := 0.0
var _shown := true
var _shooting := false
## The last picture taken: its PNG, its name and, on Android, its address (to share it).
var _last_png := PackedByteArray()
var _last_name := ""
var _last_uri: Variant = null
var _can_share := false
## The window that puts the picture on a canvas (open_print), null while shut.
var print_window: PhotoWindow = null
## The fingers down on the world, by index: their screen positions.
var _fingers := {}
var _pinch_from := 0.0
## A press on the world (a finger or the left button): where it began and whether it moved past TAP_SLOP.
var _press_at := Vector2.INF
var _dragged := false
var _last_touch_ms := -100000
var _frame_us := 0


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
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_color", Color(0.25, 0.23, 0.2))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	# The interface's pixel font for the polaroid's caption: this layer stands beside the HUD, not in it.
	theme = UiStyle.theme()
	_ui = KitScreen.new(game.hud)
	add_child(_ui)
	_can_share = Share.images_available()
	_build_bar()


func _build_bar() -> void:
	_note = UiStyle.label("", UiStyle.INK)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = NOTE_WIDTH
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_note.add_theme_constant_override("outline_size", 4)
	_note.modulate.a = 0.0
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# At the top, off the polaroid's caption and the buttons.
	_ui.add_child(_note)
	_bar = Kit.column(4)
	_ui.add_child(_bar)
	_list_box = _list_panel(4)
	_list = _list_box.get_parent()
	var filters := _list_panel(2)
	_strip_panel = filters.get_parent()
	_strip = _strip_in(filters, FILTER_SECTION, _set_filter)
	var strips := _list_panel(2)
	_sky_panel = strips.get_parent()
	var sky_picks: Array[Callable] = [_set_sun, _set_season, _set_weather, _set_moon, _set_glass]
	for i in sky_picks.size():
		_sky_strips.append(_strip_in(strips, SKY_SECTIONS[i], sky_picks[i]))
	var screen_strips := _list_panel(2)
	_screen_panel = screen_strips.get_parent()
	var screen_picks: Array[Callable] = [_set_crt_look, _set_palette, _set_pixel]
	for i in screen_picks.size():
		_screen_strips.append(_strip_in(screen_strips, SCREEN_SECTIONS[i], screen_picks[i]))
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
	_freeze_button = _button(view, "pause", "[photo_freeze]", toggle_freeze)
	_button(view, "photo_canvas", "[photo_print]", open_print)
	var take := _row()
	_button(take, "close", "[photo_leave]", leave)
	for l: Array in [["frame", "photo_frame", "[photo_frames]"], ["filter", "photo_filter", "[photo_filters]"],
			["aspect", "photo_aspect", "[photo_aspects]"], ["sky", "sun_cloud", "[photo_sky]"],
			["screen", "device", "[photo_screen]"]]:
		_list_buttons[l[0]] = _button(take, l[1], l[2], _toggle_list.bind(l[0]))
	_share_button = _button(take, "share", "[photo_share]", share)
	_share_button.visible = false
	var shutter := Kit.framed_button("photo", "[photo_take]", shoot, Vector2(64, 40))
	UiStyle.accent(shutter)
	take.add_child(shutter)


## The column of a list's panel over the buttons, its parts `gap` apart; shut until its button opens it (_toggle_list).
func _list_panel(gap: int) -> VBoxContainer:
	var p := PanelContainer.new()
	p.visible = false
	_bar.add_child(p)
	var column := Kit.column(gap)
	p.add_child(column)
	return column


func _row() -> HBoxContainer:
	var r := Kit.row(4)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_child(r)
	return r


func _button(parent: Node, icon: String, tip: String, action: Callable) -> Button:
	var b := Kit.framed_button(icon, tip, action)
	parent.add_child(b)
	return b


## A strip of small pictures under its section strip (Kit.section: `section`'s icon and its title
## with the chosen picture's name), in `parent`; a pick calls `pick`.
func _strip_in(parent: Node, section: Array, pick: Callable) -> PhotoStrip:
	var head := Kit.section(section[0], section[1], section[1])
	parent.add_child(head)
	var strip := PhotoStrip.new(TILE_SIDE)
	strip.caption = head.get_child(2)
	strip.title = section[1]
	strip.picked.connect(pick)
	parent.add_child(strip)
	return strip


## Lights the button that opened the list shown amber, as a chosen tab, the others framed again.
func _light_lists() -> void:
	for what: String in _list_buttons:
		var b: Button = _list_buttons[what]
		if what == _list_of:
			UiStyle.accent(b)
		else:
			UiStyle.plain(b)
			b.add_theme_stylebox_override("normal", UiStyle.panel())
			b.add_theme_stylebox_override("hover", UiStyle.panel())
		TabRow.dark_icon(b, what == _list_of)


## Into the photo mode: the HUD hides, the camera stays where it is and is let go of the player.
func enter() -> void:
	if on:
		return
	on = true
	visible = true
	_shown = true
	_ui.visible = true
	_bar.visible = true
	_list.visible = false
	_strip_panel.visible = false
	_sky_panel.visible = false
	_screen_panel.visible = false
	_list_of = ""
	_light_lists()
	_fingers.clear()
	_press_at = Vector2.INF
	var view = game.view
	_turn_before = view.turn_steps
	_tilt_before = view.tilt_steps
	var size_now: float = game.settings.view_pixel()
	zoom = 0
	for i in ZOOMS.size():
		if absf(ZOOMS[i] - size_now) < absf(ZOOMS[zoom] - size_now):
			zoom = i
	view.free_at = _player_eye()
	sun = -1
	season = -1
	weather = -1
	moon = -1
	glass = 0
	crt_look = game.settings.value("crt")
	palette = game.settings.value("palette")
	pixel = game.settings.value("retro_pixel")
	_after_rain = game.sky.after_rain
	if game.effects != null:
		game.effects.clear_screen(true)
	_fill_filters()
	game.hud.visible = false
	_freeze_button.visible = alone()
	_share_button.visible = _can_share and not _last_png.is_empty()
	_set_frame(frame)
	_set_filter(filter)
	_frame_us = Time.get_ticks_usec()
	_say("[photo_hint]" if game.controls.touch else "[photo_hint_keys]")
	Journal.info("ui", "photo mode on")


## Back to the game: the camera follows the player again, turned, tilted and zoomed as before.
func leave() -> void:
	if not on:
		return
	if print_window != null:
		print_window.back()
	on = false
	visible = false
	if frozen:
		toggle_freeze()
	var view = game.view
	view.free_at = Vector3.INF
	view.turn_by(posmod(_turn_before - view.turn_steps + 4, view.TURNS) - 4)
	view.tilt_by(_tilt_before - view.tilt_steps)
	_set_zoom(game.settings.view_pixel())
	view.set_grade("photo_on", false)
	if game.effects != null:
		game.effects.clear_screen(false)
	if [crt_look, palette, pixel] != [game.settings.value("crt"), game.settings.value("palette"),
			game.settings.value("retro_pixel")]:
		crt_look = game.settings.value("crt")
		palette = game.settings.value("palette")
		pixel = game.settings.value("retro_pixel")
		_apply_screen()
	view.crt_held = false
	if sun >= 0 or season >= 0 or weather >= 0 or moon >= 0:
		game.clock.set_look({})
		game.sky.settle()
		game.sky.after_rain = _after_rain
	game.hud.visible = true
	Journal.info("ui", "photo mode off")
	closed.emit()


## Whether the world is this device's alone (no other players): only then may it stand still
## (as DeathFx slows it).
func alone() -> bool:
	return game.link.alone()


## «Замереть»: the world stands still (its clock, the animals, the water, the wind) or goes on.
func toggle_freeze() -> void:
	if not frozen and not alone():
		return
	frozen = not frozen
	if frozen:
		_time_before = Engine.time_scale
		Engine.time_scale = 0.0
	else:
		Engine.time_scale = _time_before
	game.view.real_time = frozen
	_freeze_button.icon = UiStyle.icon("play" if frozen else "pause")
	_freeze_button.tooltip_text = "[photo_unfreeze]" if frozen else "[photo_freeze]"
	_say("[photo_frozen]" if frozen else "[photo_unfrozen]")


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
	_caption.visible = frame == POLAROID


func _set_filter(i: int) -> void:
	filter = i
	var u := look_uniforms(FILTERS[filter][1])
	u["photo_on"] = filter > 0
	for k: String in u:
		game.view.set_grade(k, u[k])
	if _strip.chosen != i:
		_strip.choose(i)


## The uniforms of photo_look.gdshaderinc for look `f` (an entry of FILTERS): sepia and hue turned
## into the colour matrix (the CSS filters' own matrices), brightness and the cast into the gain.
static func look_uniforms(f: Dictionary) -> Dictionary:
	var a: float = f.get("sepia", 0.0)
	var k := 1.0 - a
	var sepia := Basis(Vector3(0.393 + 0.607 * k, 0.769 - 0.769 * k, 0.189 - 0.189 * k),
		Vector3(0.349 - 0.349 * k, 0.686 + 0.314 * k, 0.168 - 0.168 * k),
		Vector3(0.272 - 0.272 * k, 0.534 - 0.534 * k, 0.131 + 0.869 * k))
	var h := deg_to_rad(f.get("hue", 0.0))
	var c := cos(h)
	var s := sin(h)
	var hue := Basis(Vector3(0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928),
		Vector3(0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283),
		Vector3(0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072))
	# Rows: the hue first, then the sepia (a row of the product is a row of sepia times hue).
	var rows: Array[Vector3] = []
	for r in 3:
		var sr: Vector3 = sepia[r]
		rows.append(Vector3(sr.dot(Vector3(hue[0].x, hue[1].x, hue[2].x)), sr.dot(Vector3(hue[0].y, hue[1].y, hue[2].y)),
			sr.dot(Vector3(hue[0].z, hue[1].z, hue[2].z))))
	var tint: Vector3 = f.get("tint", Vector3.ONE)
	return {"photo_r": rows[0], "photo_g": rows[1], "photo_b": rows[2], "photo_sat": f.get("sat", 1.0),
		"photo_contrast": f.get("contrast", 1.0), "photo_gamma": f.get("gamma", 1.0),
		"photo_shadows": f.get("shadows", Vector3.ZERO), "photo_lights": f.get("lights", Vector3.ZERO),
		"photo_gain": tint * float(f.get("bright", 1.0)), "photo_fade": f.get("fade", 0.0),
		"photo_vignette": f.get("vignette", 0.0)}


func _set_aspect(i: int) -> void:
	aspect = i


func _set_zoom(pixel_size: float) -> void:
	var view = game.view
	var height: float = PixelView.TARGET_HEIGHT / pixel_size
	if view.target_height != height:
		view.target_height = height
		view.on_screen_resized()


## Opens the list of choices `what` ("frame", "filter", "aspect", "sky") over the buttons, or closes it:
## the filters and the sky as strips of small pictures (PhotoStrip), the rest as named buttons.
func _toggle_list(what: String) -> void:
	_list_of = "" if _list_of == what else what
	_list.visible = _list_of in ["frame", "aspect"]
	_strip_panel.visible = _list_of == "filter"
	_sky_panel.visible = _list_of == "sky"
	_screen_panel.visible = _list_of == "screen"
	_light_lists()
	if _list.visible:
		_fill_list()
	if _sky_panel.visible:
		_fill_sky()
	if _screen_panel.visible:
		_fill_screen()


## The filters' strip over the world's picture, made anew only where that is another one (CameraRig.shown_texture).
func _fill_filters() -> void:
	var tex: Texture2D = game.view.shown_texture()
	if _strip.get_child_count() > 0 and _strip_tex == tex:
		return
	_strip_tex = tex
	_strip.fill(FILTERS.map(func(f: Array) -> Array:
		var u := look_uniforms(f[1])
		u["photo_on"] = not (f[1] as Dictionary).is_empty()
		return [f[0], u]), tex)


## The screen's effects' strips, made anew from the world's picture now (PhotoScreenTiles).
func _fill_screen() -> void:
	var src := ScreenTiles.base(game.view.shown_texture().get_image())
	_screen_strips[0].fill(range(CRT_LOOKS.size()).map(func(i: int) -> Array:
		return [CRT_LOOKS[i], ScreenTiles.look(src, i)]), null)
	_screen_strips[1].fill(range(PALETTES.size()).map(func(i: int) -> Array:
		return [PALETTES[i], ScreenTiles.palette(src, i)]), null)
	_screen_strips[2].fill(range(PIXEL_NAMES.size()).map(func(i: int) -> Array:
		return [PIXEL_NAMES[i], ScreenTiles.pixels(src, Crt.PIXELS[i])]), null)
	_screen_strips[0].choose(crt_look)
	_screen_strips[1].choose(palette)
	_screen_strips[2].choose(pixel)


func _set_crt_look(i: int) -> void:
	crt_look = i
	_apply_screen()


func _set_palette(i: int) -> void:
	palette = i
	_apply_screen()


func _set_pixel(i: int) -> void:
	pixel = i
	_apply_screen()


## The screen's effects picked, on the world's picture (the settings keep theirs: leave puts them back).
func _apply_screen() -> void:
	game.view.set_look(crt_look, palette, pixel)
	game.view.crt_held = crt_look != 0
	if on:
		_fill_filters()
		_strip.choose(filter)
	if not _screen_strips.is_empty():
		_screen_strips[0].choose(crt_look)
		_screen_strips[1].choose(palette)
		_screen_strips[2].choose(pixel)


## The sky's strips, made once: first the world's own look (the live picture), then the drawn
## pictures of each choice (PhotoSkyTiles).
func _fill_sky() -> void:
	if _sky_strips[0].get_child_count() == 0:
		var world := ["[photo_sky_world]", {"photo_on": false}]
		var image: Texture2D = game.view.image_texture()
		_sky_strips[0].fill([world] + SUNS.map(func(x: Array) -> Array: return [x[0], SkyTiles.hour(x[1])]), image)
		_sky_strips[1].fill([world] + range(4).map(func(i: int) -> Array: return [Clock.SEASONS[i], SkyTiles.season(i)]),
			image)
		_sky_strips[2].fill([world] + WEATHER_IDS.map(func(id: String) -> Array:
			return [Clock.WEATHERS[_weather_index(id)].name, SkyTiles.weather(id)]), image)
		_sky_strips[3].fill([world] + MOONS.map(func(x: Array) -> Array: return [x[0], SkyTiles.moon(x[1])]), image)
		_sky_strips[4].fill(GLASSES.map(func(x: Array) -> Array: return [x[0], SkyTiles.glass(x[1])]), image)
	var picks := [sun + 1, season + 1, weather + 1, moon + 1, glass]
	for i in picks.size():
		_sky_strips[i].choose(picks[i])


## The frames' or the proportions' list: a section strip, then the choices as rows of joined tabs
## (TabRow.tabs, as many in a row as the room takes), the chosen one lit.
func _fill_list() -> void:
	Kit.clear(_list_box)
	var frames := _list_of == "frame"
	var names: Array = FRAMES if frames else ASPECT_NAMES
	var chosen: int = frame if frames else aspect
	_list_box.add_child(Kit.section("photo_frame" if frames else "photo_aspect", "",
		"[photo_frames]" if frames else "[photo_aspects]"))
	var room := _list_room()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -2)
	# As few rows as the room takes, the choices shared evenly between them (5: three and two).
	var widths: Array[float] = []
	var lines := 1
	var line := 0.0
	for n: String in names:
		widths.append(UiStyle.text_width(n) + 2.0 * TabRow.PAD)
		if line > 0.0 and line + widths[-1] > room:
			lines += 1
			line = 0.0
		line += widths[-1]
	var per := ceili(names.size() / float(lines))
	var row: HBoxContainer = null
	var used := 0.0
	for i in names.size():
		var b := TabRow.small_button(names[i], func() -> void:
			_choose(i)
			_fill_list())
		b.custom_minimum_size.y = Kit.BUTTON_H
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		TabRow.light(b, i == chosen)
		if row == null or row.get_child_count() >= per or used + widths[i] > room:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", -2)
			rows.add_child(row)
			used = 0.0
		row.add_child(b)
		used += widths[i]
	_list_box.add_child(rows)


## UI pixels across the lists and the strips.
func _list_room() -> float:
	return minf(LIST_WIDTH, game.hud.size.x - 24.0)


func _choose(i: int) -> void:
	if _list_of == "frame":
		_set_frame(i)
	else:
		_set_aspect(i)


func _set_sun(i: int) -> void:
	sun = i - 1
	_apply_sky()


func _set_season(i: int) -> void:
	season = i - 1
	_apply_sky()


func _set_weather(i: int) -> void:
	weather = i - 1
	_apply_sky()


func _set_moon(i: int) -> void:
	moon = i - 1
	_apply_sky()


func _set_glass(i: int) -> void:
	glass = i
	if game.effects != null:
		game.effects.clear_screen(true, GLASSES[glass][1])
	_sky_strips[4].choose(glass)


static func _weather_index(id: String) -> int:
	for i in Clock.WEATHERS.size():
		if Clock.WEATHERS[i].id == id:
			return i
	return 0


## The clock's fields the photo's sky lays over the world's (RemoteClock.look): the season mid-way
## (its colours, the leaves; snow lying in winter), the weather settled as it falls at its height
## (Clock.settle_weather; the ground wet under rain), the hour by the sun of that season's day (`sun_at`
## sun time, -1 the world's).
static func sky_look(clock, sun_at: float, season_pick: int, weather_pick: int, moon_light := -1.0) -> Dictionary:
	var look := {}
	var c := Clock.new()
	c.season_days = clock.season_days
	c.real_season = clock.world_value(&"real_season")
	c.season = clock.world_value(&"season")
	c.season_clock = clock.world_value(&"season_clock")
	c.time_of_day = clock.world_value(&"time_of_day")
	# Another season keeps the light of the hour: the sun where it stands now, not the clock's hour
	# (a winter morning at a summer morning's hour would still be dark).
	if sun_at < 0.0 and season_pick >= 0:
		sun_at = c.sun_time()
	if season_pick >= 0:
		c.real_season = false
		c.season = season_pick
		c.season_clock = c.season_days * 0.5
		var winter := season_pick == Clock.WINTER
		look.merge({&"real_season": false, &"season": season_pick, &"season_clock": c.season_clock,
			&"snow": 1.0 if winter else 0.0, &"leaf_fall": 0.0, &"puddles": 0.0, &"wet": 0.0, &"hail_lies": 0.0})
	if weather_pick >= 0:
		c.real_wind = -1.0
		c.wind_pin = -1.0
		c.set_weather(weather_pick)
		c.settle_weather()
		for f: StringName in [&"weather", &"rain", &"snowing", &"hail", &"sand", &"fog", &"fog_depth", &"haze",
				&"storm_wind", &"clouds"]:
			look[f] = c.get(f)
		var wet := c.rain > 0.2
		look[&"wet"] = 1.0 if wet else 0.0
		look[&"hail_lies"] = 1.0 if c.hail > Clock.HAIL_FALLS else 0.0
		look[&"puddles"] = c.rain if wet else 0.0
		if c.snowing > 0.5 and not look.has(&"snow"):
			look[&"snow"] = maxf(clock.world_value(&"snow"), 0.5)
	if sun_at >= 0.0:
		look[&"time_of_day"] = c.time_at_sun(sun_at)
		if absf(sun_at - 0.5) > 0.3:
			look[&"moon_pin"] = NIGHT_MOON
	if moon_light >= 0.0:
		look[&"moon_pin"] = moon_light
	return look


## Lays the photo's sky over the world's and lets the sky take it at once: the season's colours,
## the snow on the ground and the snow, rain or sand already falling (Effects.fill_next).
func _apply_sky() -> void:
	var sun_at: float = SUNS[sun][1] if sun >= 0 else -1.0
	var w := _weather_index(WEATHER_IDS[weather]) if weather >= 0 else -1
	game.clock.set_look(sky_look(game.clock, sun_at, season, w, MOONS[moon][1] if moon >= 0 else -1.0))
	var picks := [sun, season, weather, moon]
	for i in picks.size():
		_sky_strips[i].choose(picks[i] + 1)
	game.sky.settle()
	if game.effects != null:
		game.effects.fill_next = true


## Takes the picture: the buttons and the shade round the crop hide for a frame, the crop is read
## with the frame on it.
func shoot() -> void:
	if _shooting or not on:
		return
	_shooting = true
	_ui.visible = false
	_frame_mat.set_shader_parameter("mask", false)
	_flash.color.a = 0.0
	# One frame drawn without the buttons, then it is read.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _cropped()
	_frame_mat.set_shader_parameter("mask", true)
	_ui.visible = _shown and on
	_flash_left = FLASH_TIME
	var said: Array = ["[photo_failed]", null]
	if img != null:
		_last_png = img.save_png_to_buffer()
		_last_name = PhotoFile.file_name()
		said = PhotoFile.save(_last_png, _last_name)
		_last_uri = said[1]
	_shooting = false
	_share_button.visible = _can_share and not _last_png.is_empty() and (_last_uri != null or OS.has_feature("web"))
	_say(said[0])
	if not _shown:
		# The buttons are hidden: the line shows anyway.
		_ui.visible = true
		_bar.visible = false


## The screen as just drawn, the crop of it; null when it could not be read.
func _cropped() -> Image:
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var r := Rect2i(crop).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	return img.get_region(r) if r.size != img.get_size() else img


## «On a canvas»: what the screen shows now (the crop, the filter and the sky, without the frame: the canvas has its
## own) in the window that puts it on a canvas of the bag (PhotoWindow).
func open_print() -> void:
	if _shooting or not on or print_window != null:
		return
	if _list_of != "":
		_toggle_list(_list_of)
	_shooting = true
	_ui.visible = false
	_frame_rect.visible = false
	_caption.visible = false
	_flash.color.a = 0.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _cropped()
	_frame_rect.visible = true
	_caption.visible = frame == POLAROID
	_ui.visible = _shown and on
	_shooting = false
	if img == null or not on:
		_say("[photo_failed]")
		return
	print_window = PhotoWindow.new(game, PhotoPoints.native(img, game.view.view_scale))
	print_window.closed.connect(func() -> void:
		print_window = null
		_bar.visible = true)
	_bar.visible = false
	_ui.add_child(print_window)


## Hands the last picture to the phone's own sharing (a messenger, the mail).
func share() -> void:
	if _last_png.is_empty() or not Share.image(_last_png, _last_name, _last_uri):
		_say("[photo_cannot_share]")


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


func _process(_delta: float) -> void:
	if not on:
		return
	# The real time between frames: the world's may stand still («Замереть»).
	var now := Time.get_ticks_usec()
	var delta := minf((now - _frame_us) / 1000000.0, 0.1)
	_frame_us = now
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


## The crop of proportions `ratio` (width over height, 0 the whole screen) on screen `screen`: the
## largest that fits with CROP_MARGIN round it, in the middle, on whole pixels.
static func crop_of(screen: Vector2, ratio: float) -> Rect2:
	if ratio <= 0.0:
		return Rect2(Vector2.ZERO, screen)
	var room := screen - Vector2.ONE * CROP_MARGIN * 2.0
	var s := Vector2(room.x, room.x / ratio)
	if s.y > room.y:
		s = Vector2(room.y * ratio, room.y)
	s = s.floor()
	return Rect2(((screen - s) * 0.5).floor(), s)


## Lays the frame over the whole screen and the buttons out as the HUD (its scale and safe rect).
func _fit() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	if size != screen:
		size = screen
		_frame_rect.size = screen
		_flash.size = screen
	var px: float = game.view.view_scale
	crop = crop_of(screen, ASPECTS[aspect])
	_frame_mat.set_shader_parameter("size", screen)
	_frame_mat.set_shader_parameter("px", px)
	_frame_mat.set_shader_parameter("crop", Vector4(crop.position.x, crop.position.y, crop.size.x, crop.size.y))
	_ui.follow()
	var room := _list_room()
	_list_box.custom_minimum_size.x = room
	_strip.custom_minimum_size.x = room
	for strip in _sky_strips + _screen_strips:
		strip.custom_minimum_size.x = room
	if _strip_panel.visible or _sky_panel.visible:
		# The middle of the world's image, a square half its height.
		var img: Vector2 = Vector2(game.view.image_size)
		var side := minf(img.x, img.y) * 0.5
		var region := Vector4((img.x - side) * 0.5 / img.x, (img.y - side) * 0.5 / img.y, side / img.x, side / img.y)
		_strip.set_region(region)
		for strip in _sky_strips:
			strip.set_region(region)
	var space := _ui.size - 2.0 * Vector2(EDGE, EDGE)
	_size_tiles(space.y)
	# Drawn smaller where a large interface leaves the buttons or an open list less room than they take.
	var bar := Kit.fit_panel(_bar, space)
	_bar.position = Vector2(floorf((_ui.size.x - bar.x) * 0.5), _ui.size.y - bar.y - EDGE)
	var width := minf(NOTE_WIDTH, _ui.size.x - 2.0 * EDGE)
	_note.custom_minimum_size.x = width
	_note.size = Vector2(width, 0.0)
	_note.position = Vector2(floorf((_ui.size.x - width) * 0.5), EDGE)
	if frame == POLAROID:
		# The polaroid's caption in the middle of its wide strip below (photo_frame.gdshader).
		var cells := (crop.size / px).floor()
		var b := maxf(2.0, floorf(minf(cells.x, cells.y) * 0.045))
		var strip := b * 3.5 * px
		_caption.text = Lang.line("[photo_caption]", [game.clock.SEASONS[game.clock.season], game.clock.day])
		_caption.add_theme_font_size_override("font_size", maxi(8, int(strip * 0.3 / 8.0) * 8))
		_caption.position = Vector2(crop.position.x, crop.end.y - strip)
		_caption.size = Vector2(crop.size.x, strip)


## The open list's pictures as large as `tall` UI pixels have room for with the buttons under them.
func _size_tiles(tall: float) -> void:
	var strips: Array[PhotoStrip] = []
	if _sky_panel.visible:
		strips = _sky_strips
	elif _screen_panel.visible:
		strips = _screen_strips
	if strips.is_empty():
		return
	var whole := _bar.get_combined_minimum_size().y + strips.size() * (TILE_SIDE - strips[0].side)
	for strip in strips:
		strip.set_side(TILE_SIDE if whole <= tall else LOW_SIDE)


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
	if print_window != null:
		# The window over the mode: Escape shuts it, no other key does a thing.
		if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			print_window.back()
		get_viewport().set_input_as_handled()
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
					_tap()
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
						_tap()
					_press_at = Vector2.INF
	elif event is InputEventMouseMotion and _press_at.is_finite():
		if event.position.distance_to(_press_at) > TAP_SLOP:
			_dragged = true
		if _dragged:
			_drag(event.relative)


## A tap on the world: closes the open list of choices, else hides or shows the buttons.
func _tap() -> void:
	if _list_of != "":
		_toggle_list(_list_of)
		return
	_show_buttons(not _shown)


## The distance between the first two fingers down.
func _spread() -> float:
	var at: Array = _fingers.values()
	return (at[0] as Vector2).distance_to(at[1]) if at.size() >= 2 else 0.0
