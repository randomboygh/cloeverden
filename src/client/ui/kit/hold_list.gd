extends PanelContainer
## The list a held button opens (UI kit, the owner's ask 2026-12-21): the hand's tools of the
## hotbar (HandTools) and the food or drinks of the quick buttons (QuickNeeds) are this one
## list. A panel's frame round a column of rows, each a picture in a square of its own (an
## item's 12-pixel icon twice, so every name starts at one line) and a name; the row of what
## is chosen now (`current`) has its name amber. The row under the finger is lit (a slot's
## amber frame): while the finger that opened the list, still down, slides over it, under
## the mouse, and while a tap presses it. The owner places the list and hands it that finger
## (`follow`): the list follows it itself, in `_input`, before the GUI, so the slide is seen
## whichever control the finger went down on and whatever the GUI does with its moves (on the
## APK the rows were never lit while the GUI was given the slide, user 2026-12-21); let go on
## a row, it sends `picked` with the row's value; let go off the rows and off the button that
## opened it, `left` (the owner closes it); on that button, the list stays for a tap. A tap on
## a row sends `picked` too.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## A row's height, its picture's side and the room before and after the picture, UI px.
const ROW_HEIGHT := 28
const ICON := 24
const PAD := 4

## The finger given to `follow` when it is the mouse's left button.
const MOUSE := -2

## Row of value `value` was tapped, or the finger was let go on it.
signal picked(value: Variant)
## The finger followed was let go off the rows and off the button that opened the list.
signal left

## The rows in order, each [its Button, its value].
var rows: Array = []
## The row lit by the finger (`light`), -1 none.
var lit := -1
## The row waiting for its second tap (`ask_row`), -1 none.
var asked := -1
## The finger followed (a touch's index, MOUSE, -1 none) and the button it went down on.
var finger := -1
var opener: Control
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


## Follows `index` (a touch's index, MOUSE, -1 none), the finger that went down on `from`
## and opened the list.
func follow(index: int, from: Control) -> void:
	finger = index
	opener = from


func _input(event: InputEvent) -> void:
	if finger == -1:
		return
	var moved: bool = event is InputEventScreenDrag and event.index == finger \
		or event is InputEventMouseMotion and finger == MOUSE and event.device != InputEvent.DEVICE_ID_EMULATION
	var lifted: bool = event is InputEventScreenTouch and not event.pressed and event.index == finger \
		or event is InputEventMouseButton and finger == MOUSE and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION
	if moved:
		light(_on_canvas(event.position))
	elif lifted:
		finger = -1
		# A touch the system took back (a gesture of its own) picks nothing: the list stays.
		if event is InputEventScreenTouch and event.canceled:
			light_row(-1)
			return
		var at := _on_canvas(event.position)
		var k := row_at(at)
		if k >= 0:
			picked.emit(rows[k][1])
		elif not (opener != null and opener.is_inside_tree() and opener.get_global_rect().has_point(at)):
			left.emit()
		else:
			light_row(-1)


## Viewport point `p` (an input event's) on the canvas, as get_global_rect is.
func _on_canvas(p: Vector2) -> Vector2:
	return get_global_transform() * (get_global_transform_with_canvas().affine_inverse() * p)


## Lights the row under `at` (canvas pixels, as get_global_rect); off every row, none.
func light(at: Vector2) -> void:
	light_row(row_at(at))


## Lights row `k` (-1 none).
func light_row(k: int) -> void:
	if k == lit:
		return
	lit = k
	for i in rows.size():
		if i != asked:
			rows[i][0].add_theme_stylebox_override("normal", box(i == k))


## Row `k` asks before what cannot be undone: red, as a button waiting for its second tap (UiStyle.arm), its name now
## `words`; the owner does the thing when the row is picked again.
func ask_row(k: int, words: String) -> void:
	asked = k
	light_row(-1)
	var row: Button = rows[k][0]
	row.text = words
	UiStyle.arm(row, true)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		row.add_theme_stylebox_override(state, _room(UiStyle.button(state, false, true).duplicate()))


## The row under `at` (canvas pixels), -1 none.
func row_at(at: Vector2) -> int:
	for k in rows.size():
		if rows[k][0].get_global_rect().has_point(at):
			return k
	return -1


## A row's frame, `on` lit (a slot's amber frame); its name starts after the picture.
static func box(on: bool) -> StyleBox:
	return _room(UiStyle.slot(true) if on else StyleBoxEmpty.new())


## Frame `b` with a row's room for the picture before the name and after it.
static func _room(b: StyleBox) -> StyleBox:
	b.content_margin_left = PAD + ICON + PAD
	b.content_margin_right = PAD * 2
	return b
