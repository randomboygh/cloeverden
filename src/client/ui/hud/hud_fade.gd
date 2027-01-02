extends Node
## The interface left alone (backlog 2м item 8, the setting `fade_hud`, off by default; the user's
## picks 2026-12-20). After FADE_AFTER seconds with no key, tap or stick (CameraRig.idle) the
## buttons, the hotbar, the minimap and the touch controls fade to FADED over FADE_OUT seconds;
## the state's bars stay whole, its frame fades with them. With `fade_hud` 2, after AOD_AFTER seconds the screen
## goes on «always on display» (IdleScreen, the grade's `aod`): black, the world in grey outlines,
## the player as a white outline, the interface as bare outlines of its own shapes, the state's bars in grey, the time large at the top. Anything that
## wakes the view brings the interface back in FADE_IN; out of the always-on screen the first tap
## or key only brings it all back, smoothly over AOD_OUT (IdleScreen._input), the next one acts.
## A faded button takes a tap as it is. Nothing fades while a window or the pause is open.

const IdleScreen := preload("res://src/client/ui/hud/idle_screen.gd")

## What is left of the faded parts: seen, so a finger knows where they are, but out of the way.
const FADED := 0.3
## Seconds left alone before the interface fades, and before the always-on screen.
const FADE_AFTER := 30.0
const AOD_AFTER := 60.0
## Seconds to fade away, and to come back.
const FADE_OUT := 1.5
const FADE_IN := 0.2
## Seconds for the always-on screen to come, and to go.
const AOD_IN := 2.0
const AOD_OUT := 0.5
## How far in the always-on screen is when the world turns to flat colours: the picture is black by then.
const AOD_FLAT := 0.5
## The render part hidden on the always-on screen (RenderToggles): its blades would be a sea of lines.
const GRASS := "chunks: grass"

var hud: Control
## 0 off, 1 the interface fades, 2 and the always-on screen after it (the setting `fade_hud`).
var mode := 0
## How much of the faded parts is shown now, FADED..1.
var shown := 1.0
## How far the always-on screen is in, 0..1.
var dark := 0.0
var screen: Control
var _grass_hidden := false
## Held on to be looked at, whatever the setting and the time («Эффекты и явления», ScreenEffects): "faded" the
## faded interface, "aod" the always-on screen.
var held := {}
var _flat := false


func _init(h: Control) -> void:
	hud = h


func _ready() -> void:
	screen = IdleScreen.new(self)
	hud.add_child(screen)


func set_mode(value: int) -> void:
	if mode == value:
		return
	mode = value
	if mode < 2 and dark > 0.0:
		dark = 0.0
		_apply()
	if mode == 0 and shown < 1.0:
		shown = 1.0
		_apply()


## How long the game has been left alone, seconds; 0 while a window or the pause is open, the
## interface is hidden (death, photo) or the setting is off.
func idle() -> float:
	if mode == 0 or not hud.visible:
		return 0.0
	var game = hud.game
	var view = game.get("view") if game != null else null
	if view == null or hud.bag_open() or hud.pause_open() or hud.system_menu_open():
		return 0.0
	return view.idle


## Whether the always-on screen stands now (not on its way out): a tap on it only wakes.
func on_display() -> bool:
	return mode >= 2 and dark > 0.0 and idle() >= AOD_AFTER


## Back from being left alone, as any key or tap does (CameraRig.wake).
func wake() -> void:
	var view = hud.game.get("view") if hud.game != null else null
	if view != null:
		view.wake()


func _process(delta: float) -> void:
	var t := idle()
	var fade_to := FADED if t >= FADE_AFTER or not held.is_empty() else 1.0
	var dark_to := 1.0 if (mode >= 2 and t >= AOD_AFTER) or held.has("aod") else 0.0
	if shown == fade_to and dark == dark_to:
		return
	var back := AOD_OUT if dark > 0.0 else FADE_IN
	shown = move_toward(shown, fade_to, delta * (1.0 - FADED) / (FADE_OUT if fade_to < shown else back))
	dark = move_toward(dark, dark_to, delta / (AOD_IN if dark_to > dark else AOD_OUT))
	_apply()


## The parts that fade: what stands on the screen all the time, not the state or the messages.
func parts() -> Array:
	var list := [hud.top_row, hud.level_box, hud.minimap, hud.camera_box, hud.camera_fold, hud.photo_side,
		hud.level_fold, hud.hotbar,
		hud._bag_meter, hud.stick, hud.action_button, hud._jump, hud.dive_button, hud.shield_button, hud.dash_button, hud.clock_panel, hud.pinned, hud.pinned_errands, hud.next_step,
		hud.work_panel, hud.pilot_panel,
		hud.build_bar,
		hud.farm_bar, hud._keys]
	return list.filter(func(c) -> bool: return c != null)


## What only the always-on screen hides: the toasts, the server's notices, the chat, the marks.
func others() -> Array:
	# (The toasts and the server's notices show in one room.)
	var list := [hud.chat, hud.here_marks, hud.beast_marks, hud.way_marks, hud.book_hint, hud.toasts.get_parent() if hud.toasts != null else null]
	return list.filter(func(c) -> bool: return c != null)


func _apply() -> void:
	# From the half on the picture is black (grade.gdshader aod_line): what the always-on screen does without goes there,
	# and comes back there, unseen.
	var black := dark >= AOD_FLAT
	for c: CanvasItem in parts():
		c.modulate.a = shown * (1.0 - dark)
	for c: CanvasItem in others():
		c.modulate.a = 1.0 - dark
	# Gone from the always-on screen: the minimap (the user's pick), and the player's own figure, drawn as an outline
	# there (IdleScreen) and not outlined with what is round it.
	if hud.minimap != null:
		hud.minimap.modulate.a = shown * maxf(1.0 - dark / AOD_FLAT, 0.0)
	var player = hud.game.get("player") if hud.game != null else null
	if player != null:
		player.visible = not black
	# The state's bars stay; its frame fades as the buttons do and is gone on the always-on screen.
	if hud.vitals != null:
		hud.vitals.set_frame(shown * (1.0 - dark), dark)
	var game = hud.game
	var view = game.get("view") if game != null else null
	if view != null and view.grade_mat != null:
		view.set_grade("aod", dark)
	# The world in flat colours from the half on.
	if black != _flat:
		_flat = black
		if view != null:
			view.show_aod(black)
	var toggles = game.get("render_toggles") if game != null else null
	if toggles != null:
		if black and not _grass_hidden and not toggles.hidden.has(toggles.key_of(GRASS)):
			_grass_hidden = true
			toggles.set_hidden(GRASS, true)
		elif not black and _grass_hidden:
			_grass_hidden = false
			toggles.set_hidden(GRASS, false)
	screen.set_dark(dark)
