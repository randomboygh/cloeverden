extends "res://src/client/ui/kit/window.gd"
## The pause menu, a window of the kit (HudMenus makes, opens and shuts it: `toggle_menu`): a narrow column of buttons. The
## world under it is blurred and darkened already (HudMenus.system_menu_open), so it has no shade of its own; the HUD's
## (`_shade`), which stands under the windows it opens too, keeps taps from the game.

## A button's size, UI pixels.
const WIDTH := 200
const TALL := 30

var hud
## Its buttons, by what they open.
var buttons := {}


func _init(h) -> void:
	hud = h


func _ready() -> void:
	backdrop = Color.TRANSPARENT
	closes = false
	build("[pause]")
	_add("resume", "[continue]", back)
	# Only after a long freeze (HudMenus.offer_report).
	_add("report", "[send_report]", hud.open_report)
	_add("settings", "[settings]", hud.open_settings.bind("settings"))
	_add("test", "[testing]", hud.open_settings.bind("test"))
	_add("server", "[server_name]", hud._to_server)
	_add("main", "[main_menu]", hud._to_main_menu)
	show_fitted()


func _add(what: String, text: String, action: Callable) -> void:
	var b := Kit.button(text, action, WIDTH, TALL)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(b)
	buttons[what] = b


func back() -> void:
	hud.toggle_menu()
