extends PanelContainer
## The hint by the mouse pointer of what the hands would do there (the user's picks 2026-12-17, variant A): the name
## of the thing under the pointer, then a row for each mouse button (a mouse with that button lit, the word) and one
## for the action key (the key's name, the word) when its work differs; a word that cannot be done is red. The words
## come from PointerWords (Controls.update_tip); Hud.show_action_tip places it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Keys := preload("res://src/client/input/keys.gd")

## The rows shown now, so that a hint asked again with the same words is not built anew.
var _shown := {}
var _rows := VBoxContainer.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiStyle.panel())
	_rows.add_theme_constant_override("separation", 3)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	visible = false


## Shows `words` (PointerWords.at: "title", "rows"); {} hides the hint. True when its rows changed.
func show_words(words: Dictionary) -> bool:
	visible = not words.is_empty()
	if words == _shown:
		return false
	_shown = words
	for c in _rows.get_children():
		c.queue_free()
		_rows.remove_child(c)
	if words.is_empty():
		return true
	if words.title != "":
		_rows.add_child(UiStyle.label(words.title, UiStyle.MUTED))
	for row: Array in words.rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if row[0] == "act":
			line.add_child(_key_cap(Keys.names("act")))
		else:
			var pic := TextureRect.new()
			pic.texture = UiStyle.icon("mouse_left" if row[0] == "lmb" else "mouse_right")
			pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(pic)
		line.add_child(UiStyle.label(row[1], UiStyle.INK if row[2] else UiStyle.DANGER))
		_rows.add_child(line)
	reset_size()
	return true


## A key's name on a light cap, as wide as its name.
func _key_cap(text: String) -> Control:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = UiStyle.INK
	box.content_margin_left = 2
	box.content_margin_right = 2
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	cap.add_theme_stylebox_override("panel", box)
	cap.add_child(UiStyle.label(text, UiStyle.DARK_INK))
	return cap
