extends Node
## The fading interface (backlog 2м item 8, the setting `fade_hud`, off by default): once the
## game has been left alone long enough for the view to drift round by itself
## (CameraRig.IDLE_TIME, CameraRig.drift_rate), the buttons, the hotbar, the minimap and the
## touch controls fade to FADED over FADE_OUT seconds; a key, a tap or the stick (anything that
## wakes the view, CameraRig.wake) brings them back in FADE_IN. The toasts, the chat, the marks
## on the screen and every window stay as they are, and nothing fades while a window or the
## pause is open. A faded button still takes a tap as it is.

## What is left of the faded parts: seen, so a finger knows where they are, but out of the way.
const FADED := 0.15
## Seconds to fade away, and to come back.
const FADE_OUT := 1.5
const FADE_IN := 0.2

var hud: Control
## Whether the interface may fade (the setting `fade_hud`); off brings it back at once.
var on := false
## How much is shown now, FADED..1.
var shown := 1.0


func _init(h: Control) -> void:
	hud = h


func set_on(value: bool) -> void:
	if on == value:
		return
	on = value
	if not on and shown < 1.0:
		shown = 1.0
		_apply()


## Whether the interface should be faded now: the setting on and the view drifting, with no
## window, pause or photo over the game.
func wanted() -> bool:
	if not on or not hud.visible:
		return false
	var game = hud.game
	var view = game.get("view") if game != null else null
	if view == null or view.drift_rate() <= 0.0:
		return false
	return not hud.bag_open() and not hud.pause_open() and not hud.system_menu_open()


func _process(delta: float) -> void:
	var to := FADED if wanted() else 1.0
	if shown == to:
		return
	shown = move_toward(shown, to, delta * (1.0 - FADED) / (FADE_OUT if to < shown else FADE_IN))
	_apply()


## The parts that fade: what stands on the screen all the time, not the messages.
func parts() -> Array:
	var list := [hud.top_row, hud.level_box, hud.minimap, hud.camera_box, hud.camera_fold, hud.hotbar,
		hud._bag_meter, hud.stick, hud.action_button, hud._jump, hud.clock_panel, hud.vitals.get_parent(),
		hud.pinned, hud.build_bar, hud.farm_bar, hud._keys]
	return list.filter(func(c) -> bool: return c != null)


func _apply() -> void:
	for c: CanvasItem in parts():
		c.modulate.a = shown
