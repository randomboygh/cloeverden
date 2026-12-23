extends Control
## The interface's screen on a layer beside the HUD (part of the UI kit, kit.gd): what shows with the HUD hidden (the main
## menu, the death screen, the photo mode's buttons) stands in it as in the HUD, at its place and scale (the safe rect, a
## phone's keyboard, the size of the interface), with its theme and its sharp pixels. A KitWindow in it is laid out anew as
## it changes.

const UiStyle := preload("res://src/client/common/ui_style.gd")

var hud: Control


func _init(h: Control) -> void:
	hud = h
	theme = UiStyle.theme()
	# The interface's scale is a fraction on many screens: the default linear filter smears its pixels.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	follow()


func _process(_delta: float) -> void:
	follow()


## Stands as the HUD stands now.
func follow() -> void:
	if position == hud.position and scale == hud.scale and size == hud.size:
		return
	var as_large := size == hud.size
	position = hud.position
	scale = hud.scale
	size = hud.size
	if as_large:
		# Its windows are laid out for the scale too (Kit.shrink).
		resized.emit()
