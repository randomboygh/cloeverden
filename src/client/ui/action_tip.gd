extends PanelContainer
## The hint of what the hands would do at the mouse pointer (the user's picks 2026-12-17: variant A's words in
## variant B's place, a thin panel on the hotbar's top edge as the clock is on its bottom): the name of the thing
## under the pointer, then for each mouse button a mouse with that button lit and its word, and the action key's cap
## and word when its work differs, all in one line; a word that cannot be done is red. The words come from
## PointerWords (Controls.update_tip); Hud.show_action_tip places it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Keys := preload("res://src/client/input/keys.gd")

## The rows shown now, so that a hint asked again with the same words is not built anew.
var _shown := {}
var _rows := HFlowContainer.new()
## The name of the thing under the pointer, first in the line; left out when the line is wider than `room`.
var _title: Label
## The most width it may take (Hud.show_action_tip: the hotbar's less the bag's weight tab), in the HUD's pixels; a
## longer line wraps there, the panel growing upward.
var room := 10000.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# On the hotbar's edge: kept thin, as the clock under it.
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	_rows.add_theme_constant_override("h_separation", 10)
	_rows.add_theme_constant_override("v_separation", 2)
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
	_title = null
	if words.title != "":
		_title = UiStyle.label(words.title, UiStyle.MUTED)
		_rows.add_child(_title)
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
	fit()
	return true


## As wide as its words in one line, at most `room`: the thing's name left out first, then the words wrap there (the
## user's ask 2026-12-17: one line), as tall as that takes.
func fit() -> void:
	if _title != null:
		_title.visible = true
		if _line_width() > room:
			_title.visible = false
	var wide := minf(_line_width(), room)
	# The flow's height follows its width when it is sorted: sorted at once, else the panel stands a moment as tall
	# as the words before took, over the hotbar or off it.
	_rows.size.x = wide - get_theme_stylebox("panel").get_minimum_size().x
	_rows.notification(NOTIFICATION_SORT_CHILDREN)
	size = Vector2(wide, get_combined_minimum_size().y)


## The width of the words shown in one line, with the panel's edges.
func _line_width() -> float:
	var wide := get_theme_stylebox("panel").get_minimum_size().x
	var n := 0
	for c: Control in _rows.get_children():
		if c.is_queued_for_deletion() or not c.visible:
			continue
		wide += c.get_combined_minimum_size().x + (10.0 if n > 0 else 0.0)
		n += 1
	return ceilf(wide)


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
