extends RefCounted
## A button of a row of colours to pick (docs/systems/ui/kit.md «Colours to pick»): a dye in the craft tab, a marker's
## colour on the map, one's land. Apart from Kit, for the main menu, which loads it, has none.

const UiStyle := preload("res://src/client/common/ui_style.gd")


## Draws button `b` as one of a row of colours to pick (a dye, a marker's): in `color` whole, ticked when it is the one
## picked, the tick dark on a light colour and light on a dark one.
## `small`: a square of a palette, no room kept inside.
static func paint(b: Button, color: Color, on: bool, small := false) -> void:
	UiStyle.tint(b, color)
	# (Little room inside, so the one picked is no wider for its tick.)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var key := state + color.to_html() + ("small" if small else "")
		if not _boxes.has(key):
			_boxes[key] = UiStyle.button_in(state, color).duplicate()
			_boxes[key].content_margin_left = 0 if small else 4
			_boxes[key].content_margin_right = 0 if small else 4
			if small:
				_boxes[key].content_margin_top = 0
				_boxes[key].content_margin_bottom = 2
		b.add_theme_stylebox_override(state, _boxes[key])
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.icon = UiStyle.icon("check") if on else null
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, UiStyle.DARK_INK if color.get_luminance() > 0.45 else Color.WHITE)


static var _boxes := {}
