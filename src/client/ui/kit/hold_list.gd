extends PanelContainer
## The list a held button opens (UI kit, the owner's ask 2026-12-21): the hand's tools of the
## hotbar (HandTools) and the food or drinks of the quick buttons (QuickNeeds) are this one
## list. A panel's frame round a column of rows, each a picture in a square of its own (an
## item's 12-pixel icon twice, so every name starts at one line) and a name; the row of what
## is chosen now (`current`) has its name amber. The row under the finger is lit (a slot's
## amber frame): while the finger that opened the list slides over it (the owner calls
## `light` with the finger's place), under the mouse, and while a tap presses it. The owner
## places the list, follows its finger and asks `row_at` where it was let go; a tap on a row
## sends `picked` with its value.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## A row's height, its picture's side and the room before and after the picture, UI px.
const ROW_HEIGHT := 28
const ICON := 24
const PAD := 4

## Row of value `value` was tapped.
signal picked(value: Variant)

## The rows in order, each [its Button, its value].
var rows: Array = []
## The row lit by the finger (`light`), -1 none.
var lit := -1
var _column: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(PAD, PAD, PAD, PAD)))
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 2
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 0)
	add_child(_column)


## Adds a row at the end: picture `icon`, name `text` (a key or words), `value` sent on a tap;
## `current` lights its name amber (what the hand holds now).
func add_row(icon: Texture2D, text: String, value: Variant, current := false) -> Button:
	var row := Button.new()
	row.focus_mode = Control.FOCUS_NONE
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.text = text
	var pic := TextureRect.new()
	pic.texture = icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(PAD, (ROW_HEIGHT - ICON) / 2.0)
	pic.size = Vector2(ICON, ICON)
	row.add_child(pic)
	var ink: Color = UiStyle.ACCENT if current else UiStyle.INK
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		row.add_theme_color_override(c, ink)
	row.add_theme_stylebox_override("normal", box(false))
	for state: String in ["hover", "pressed", "hover_pressed"]:
		row.add_theme_stylebox_override(state, box(true))
	row.pressed.connect(_on_row.bind(value))
	_column.add_child(row)
	rows.append([row, value])
	return row


func _on_row(value: Variant) -> void:
	picked.emit(value)


## Lights the row under `at` (canvas pixels, as the finger's place: get_global_transform of
## the control the finger is on times the event's position); off every row, none.
func light(at: Vector2) -> void:
	light_row(row_at(at))


## Lights row `k` (-1 none).
func light_row(k: int) -> void:
	if k == lit:
		return
	lit = k
	for i in rows.size():
		rows[i][0].add_theme_stylebox_override("normal", box(i == k))


## The row under `at` (canvas pixels), -1 none.
func row_at(at: Vector2) -> int:
	for k in rows.size():
		if rows[k][0].get_global_rect().has_point(at):
			return k
	return -1


## A row's frame, `on` lit (a slot's amber frame); its name starts after the picture.
static func box(on: bool) -> StyleBox:
	var b: StyleBox = UiStyle.slot(true) if on else StyleBoxEmpty.new()
	b.content_margin_left = PAD + ICON + PAD
	b.content_margin_right = PAD * 2
	return b
