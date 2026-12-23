extends Button
## The strip over a part of a list that folds it (UI kit, the owner's ask 2026-12-22): an arrow (down while the part is
## open, right while it is folded), a picture, a name, words of how much is there and a pale line on to the buttons at
## its end (`add_button`), joined as one. A tap on the strip anywhere off those buttons sends `turned`; the owner hides
## or shows what is under it and calls `show_open`. As tall as a button, for the finger. A name longer than the room
## the rest leaves ends in dots. The bag's storages (InventoryWindow); a strip nothing folds under is Kit.section.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")

## The strip was tapped: the part is to be open (`on`) or folded.
signal turned(on: bool)

const TALL := 28
## A button's width at the end of the strip.
const WIDE := 30
const GAP := 5
## The least the line keeps between the words and the buttons.
const LINE := 8

var open := true
var _row: HBoxContainer
var _arrow: TextureRect
var _picture: TextureRect
var _name: Label
var _words: Label
var _line: ColorRect
var _buttons: HBoxContainer


func _init(icon: Variant, text: String, tip := "") -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size.y = TALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tooltip_text = tip
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", GAP)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_row)
	_arrow = _image(UiStyle.icon("next_down"))
	_arrow.custom_minimum_size.x = 10
	_picture = _image(UiStyle.icon(icon) if icon is String else icon)
	_name = _label(text)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.clip_text = true
	_words = _label("")
	_line = ColorRect.new()
	_line.color = UiStyle.HIGHLIGHT
	_line.custom_minimum_size = Vector2(LINE, 2)
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_line)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", -2)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.visible = false
	_row.add_child(_buttons)
	resized.connect(_fit)
	_row.minimum_size_changed.connect(_fit)
	pressed.connect(func() -> void: turned.emit(not open))


func _image(picture: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = picture
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(r)
	return r


func _label(text: String) -> Label:
	var l := UiStyle.label(text, UiStyle.MUTED)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_row.add_child(l)
	return l


## Adds a button at the end of the strip, joined to those before it: picture `icon` (a name of UiStyle.ICONS),
## tooltip `tip`; it does `action`.
func add_button(icon: String, tip: String, action: Callable) -> Button:
	var b := TabRow.icon_button(UiStyle.icon(icon), tip, action)
	b.custom_minimum_size = Vector2(WIDE, TALL)
	_buttons.add_child(b)
	_buttons.visible = true
	return b


## Puts control `c` (a tag) after the words.
func add_tag(c: Control) -> void:
	_row.add_child(c)
	_row.move_child(c, _line.get_index())


## The words after the name: how much is there («12/24»).
func tell(words: String) -> void:
	if _words.text != words:
		_words.text = words


func show_open(on: bool) -> void:
	open = on
	_arrow.texture = UiStyle.icon("next_down" if on else "next")


## DRAFT: the strip as the heading of several under it: a lit band, its picture amber, its name bright.
var _pictures: HBoxContainer
var _done: HBoxContainer


func head() -> void:
	_name.add_theme_color_override("font_color", UiStyle.INK)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiStyle.HIGHLIGHT, 0.5)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, box)
	_line.color = Color.TRANSPARENT
	if load("res://src/client/ui/store_groups.gd").amber:
		_picture.modulate = UiStyle.ACCENT
	_pictures = HBoxContainer.new()
	_pictures.add_theme_constant_override("separation", 5)
	_pictures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_pictures)
	_row.move_child(_pictures, _line.get_index())
	_done = HBoxContainer.new()
	_done.add_theme_constant_override("separation", 3)
	_done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done.visible = false
	var tick := TextureRect.new()
	tick.texture = UiStyle.icon("tick")
	tick.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done.add_child(tick)
	var n := UiStyle.label("", UiStyle.GOOD)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_done.add_child(n)
	_row.add_child(_done)
	_row.move_child(_done, _line.get_index() + 1)


## The pictures `icons` of what lies folded under the heading, after its words.
func folded(icons: Array) -> void:
	for c in _pictures.get_children():
		_pictures.remove_child(c)
		c.queue_free()
	for i in icons:
		var r := TextureRect.new()
		r.texture = UiStyle.icon(i)
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.modulate.a = 0.6
		_pictures.add_child(r)


## How many things under the heading are ready to be taken.
func done(n: int) -> void:
	_done.visible = n > 0
	_done.get_child(1).text = str(n)


## The strip amber (`on`): of several, the one the owner's buttons work with.
func light(on: bool) -> void:
	_picture.modulate = UiStyle.ACCENT if on else Color.WHITE
	_line.color = UiStyle.ACCENT_DIM if on else UiStyle.HIGHLIGHT


## The name takes what the rest of the strip leaves it, no more than its words.
func _fit() -> void:
	if size.x <= 0.0:
		return
	var rest := _row.get_combined_minimum_size().x - _name.custom_minimum_size.x
	var wide := floorf(clampf(size.x - rest, 0.0, ceilf(UiStyle.text_width(_name.text))))
	if not is_equal_approx(_name.custom_minimum_size.x, wide):
		_name.custom_minimum_size.x = wide
