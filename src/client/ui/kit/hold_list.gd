extends BoxContainer
## The list a held button opens (UI kit, the owner's ask 2026-12-21): the hands' tools and weapons (HandTools), what a
## slot of the body may wear (WearList) and the food or drinks of the quick buttons (QuickNeeds) are this one list. A
## panel's frame round a column of rows, each a picture in a square of its own (a 12-pixel icon about one and a half times
## as large, in whole pixels of the screen, so every name starts at one line), a name and at its right end what is worth knowing of it in small pictures and numbers
## (`add_row`'s facts: the warmth of clothes, the arrows of a bow); the row of what is chosen now (`current`) has its
## name amber. A list of several kinds of things has sections (`add_section`), each under a strip with its name: side by
## side in frames of their own, or one over the other in one frame where they do not fit across (`stand`). The row under
## the finger is lit (a slot's amber frame): while the finger that opened the list, still down, slides over it, under
## the mouse, and while a tap presses it. The owner places the list (`stand`) and hands it that finger
## (`follow`): the list follows it itself, in `_input`, before the GUI, so the slide is seen
## whichever control the finger went down on and whatever the GUI does with its moves (on the
## APK the rows were never lit while the GUI was given the slide, user 2026-12-21); let go on
## a row, it sends `picked` with the row's value; let go off the rows and off the button that
## opened it, `left` (the owner closes it); on that button, the list stays for a tap. A tap on
## a row sends `picked` too.
## The menu of a thing in the world or of a stack (HoldMenu) is this list too, with a head: what it is of (`add_head`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Press := preload("res://src/client/common/press.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## A row's height, its picture's side and the room before and after the picture, UI px.
const ROW_HEIGHT := 24
const ICON := 18.0
const PAD := 4
const PIC_GAP := 6
## A drawing's side, how many times larger it is shown at most, and the widest a head's line of facts is.
const DRAWN := 12.0
const LARGER := 1.5
const LINE_MOST := 210.0
## A section's strip with the room round it.
const STRIP := 18
## The room between two sections side by side, and between the list and its button.
const GAP := 4
## A fact's picture, the room between it and its words, between two facts, and between the name and the first of them.
const FACT_ICON := 12
const FACT_PAD := 3
const FACT_GAP := 6
const NAME_GAP := 10

## The finger given to `follow` when it is the mouse's left button.
const MOUSE := Press.MOUSE

## Where the list may stand by its button (`stand`).
enum { OVER, UNDER, RIGHT, LEFT }

## Row of value `value` was tapped, or the finger was let go on it.
signal picked(value: Variant)
## The finger followed was let go off the rows and off the button that opened the list.
signal left

## The rows in order, each [its Button, its value].
var rows: Array = []
## The row lit by the finger (`light`), -1 none.
var lit := -1
## The finger followed (a touch's index, MOUSE, -1 none) and the button it went down on.
var finger := -1
var opener: Control
## Where it went down when that is no control (a thing in the world): let go there, the list stays too. Canvas pixels.
var home := Rect2()
## The list goes up from its button: the lowest row of its first section is the nearest to the finger, and the frames
## of the sections stand on one line. Else it goes down from it, the top row the nearest. Set before the rows are added.
var up := false
## Nothing shows through its frames: a list over a window, whose words would be read among its own. Set before `stand`;
## a list that stands beside its button is always so, as it lies over what stands there.
var solid := false
## It stands with its middle over or under the middle of the button (a menu by a finger: HoldMenu), not from its edge.
var centred := false
## Each section: {frame: its PanelContainer, column: the rows' box in it, parts: the strip and the rows of it in order}.
var _sections: Array = []
## Each row's name in the player's language, the room its facts take at its right end, and the words of the last of them
## (null: it has none).
var _names := PackedStringArray()
var _ends: Array[float] = []
var _lasts: Array[Label] = []
## The line of facts of the head (`add_head`), null without one.
var head_line: Label
## Each row's picture and their side now (`_size_icons`), and the rows that cannot be picked now.
var _pics: Array[TextureRect] = []
var _icon := ICON
var _barred := {}
## Which of OVER... it stands at now, and the x of its left edge over or under the button (NAN: the button's).
var _side := OVER
var _edge := NAN


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2
	add_theme_constant_override("separation", GAP)


func _ready() -> void:
	_size_icons()


## Starts a section: the rows added next stand under a strip with picture `icon` (a name of UiStyle.ICONS or a texture)
## and `title`.
func add_section(icon: Variant, title: String) -> void:
	var strip := Kit.section(icon, "", title)
	strip.custom_minimum_size.y = STRIP
	_add_to(_new_section(), strip)


## Heads the list with what it is of: its picture `icon`, `title` and, when there is any, a `line` of facts.
func add_head(icon: Variant, title: String, line := "") -> void:
	add_section(icon, title)
	if line == "":
		return
	var words := UiStyle.label(line, UiStyle.MUTED)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = minf(UiStyle.text_width(Lang.t(line)) + 2.0, LINE_MOST)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A little room under it, as the rows have it among themselves.
	words.add_theme_stylebox_override("normal", _under(3))
	head_line = words
	_add_to(_sections[-1], words)


static func _under(room: int) -> StyleBox:
	var b := StyleBoxEmpty.new()
	b.content_margin_bottom = room
	return b


## Row `i` cannot be picked now: pale, and neither a tap nor the finger let go on it does anything.
func bar_row(i: int) -> void:
	_barred[i] = true
	rows[i][0].disabled = true
	rows[i][0].add_theme_color_override("font_disabled_color", UiStyle.MUTED)
	rows[i][0].add_theme_stylebox_override("disabled", box(false, _ends[i], _icon))
	_pics[i].modulate.a = 0.5


func _new_section() -> Dictionary:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(PAD, PAD, PAD, PAD)))
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.size_flags_vertical = Control.SIZE_SHRINK_END if up else Control.SIZE_SHRINK_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	frame.add_child(column)
	add_child(frame)
	_sections.append({"frame": frame, "column": column, "parts": []})
	return _sections[-1]


func _add_to(section: Dictionary, part: Control) -> void:
	section.column.add_child(part)
	section.parts.append(part)


## Adds a row at the end of the last section: picture `icon`, name `text` (a key or words), `value` sent on a tap;
## `current` lights its name amber (what the hand holds now); `facts`, [picture, words, whether it is short] each, at
## its right end; `off` draws it faint (a bow without arrows).
func add_row(icon: Texture2D, text: String, value: Variant, current := false, facts := [], off := false) -> Button:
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
	pic.position = Vector2(PAD, (ROW_HEIGHT - _icon) / 2.0)
	pic.size = Vector2(_icon, _icon)
	pic.modulate.a = 0.5 if off else 1.0
	row.add_child(pic)
	_pics.append(pic)
	var ink: Color = UiStyle.ACCENT if current else UiStyle.MUTED if off else UiStyle.INK
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		row.add_theme_color_override(c, ink)
	row.pressed.connect(_on_row.bind(value))
	_add_to(_sections[-1] if not _sections.is_empty() else _new_section(), row)
	rows.append([row, value])
	_names.append(Lang.t(text))
	_ends.append(PAD * 2.0)
	_lasts.append(null)
	if not facts.is_empty():
		_add_facts(rows.size() - 1, facts)
	_frame_row(rows.size() - 1)
	return row


## Puts `facts` at the right end of row `i`.
func _add_facts(i: int, facts: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", FACT_GAP)
	line.alignment = BoxContainer.ALIGNMENT_END
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_right = -PAD * 2
	rows[i][0].add_child(line)
	for f: Array in facts:
		var part := Kit.row(FACT_PAD)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.add_child(Kit.picture(f[0]))
		var words := UiStyle.label(f[1], UiStyle.DANGER if f[2] else UiStyle.MUTED)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		part.add_child(words)
		line.add_child(part)
		_ends[i] += FACT_ICON + FACT_PAD + UiStyle.text_width(f[1]) + FACT_GAP
		_lasts[i] = words
	_ends[i] += NAME_GAP - FACT_GAP


## The last facts of the rows one under the other: their words as wide as the widest of them.
func _line_up() -> void:
	var most := 0.0
	for words in _lasts:
		most = maxf(most, UiStyle.text_width(words.text) if words != null else 0.0)
	for i in rows.size():
		if _lasts[i] != null:
			_ends[i] += most - maxf(UiStyle.text_width(_lasts[i].text), _lasts[i].custom_minimum_size.x)
			_lasts[i].custom_minimum_size.x = most
			_frame_row(i)


## The frames of row `i`, lit or not (`lit`).
func _frame_row(i: int) -> void:
	rows[i][0].add_theme_stylebox_override("normal", box(i == lit, _ends[i], _icon))
	for state: String in ["hover", "pressed", "hover_pressed"]:
		rows[i][0].add_theme_stylebox_override(state, box(true, _ends[i], _icon))


## The pictures as large as LARGER allows with every pixel of a drawing a whole number of the screen's: ×1.5 on a screen
## that shows three pixels for one would draw some of them wider than others.
func _size_icons() -> void:
	var up := Kit.up_of(get_parent() as CanvasItem) * scale.x
	_icon = DRAWN * maxf(1.0, floorf(LARGER * up + 0.02)) / up
	for i in _pics.size():
		_pics[i].size = Vector2(_icon, _icon)
		_pics[i].position = Vector2(PAD, (ROW_HEIGHT - _icon) / 2.0)
		_frame_row(i)
		if _barred.has(i):
			rows[i][0].add_theme_stylebox_override("disabled", box(false, _ends[i], _icon))


func _on_row(value: Variant) -> void:
	picked.emit(value)


## Stands the list by `button` within `room` (both in its parent's pixels), at the first of `sides` (OVER...) it fits
## at whole; over or under the button from `edge` (its own left edge when NAN). As its owner scaled it (a window drawn
## smaller); where it fits nowhere: long names in two lines, then its sections one over the other, then smaller.
func stand(button: Rect2, room: Rect2, sides: Array, edge := NAN) -> void:
	_edge = edge
	_size_icons()
	_line_up()
	var given := scale.x
	var best := [0.0, 0, sides[0]]
	var ways := 4 if _sections.size() > 1 else 2
	for way in ways:
		for side: int in sides:
			var free := _room_at(side, button, room)
			_lay(way >= 2, INF if way % 2 == 0 else free.x / given)
			var asks := get_combined_minimum_size() * given
			var up_of := Kit.up_of(get_parent() as CanvasItem) * given
			var k := minf(Kit.shrink(asks.x, free.x, up_of), Kit.shrink(asks.y, free.y, up_of))
			if k > best[0]:
				best = [k, way, side]
			if k >= 1.0:
				break
		if best[0] >= 1.0:
			break
	_side = best[2]
	if solid or _side == RIGHT or _side == LEFT:
		for s: Dictionary in _sections:
			s.frame.add_theme_stylebox_override("panel", UiStyle.solid_panel(Vector4(PAD, PAD, PAD, PAD)))
	_lay(best[1] >= 2, INF if best[1] % 2 == 0 else _room_at(_side, button, room).x / given)
	scale = Vector2.ONE * given * best[0]
	reset_size()
	move_to(button, room)


## Stands the list in a page `wide` across, by no button (the gallery): its sections side by side where they fit there,
## else one over the other. In the tree already: out of it nothing is measured anew.
func fit_in(wide: float) -> void:
	_line_up()
	for way in 4:
		_lay(way >= 2, INF if way % 2 == 0 else wide)
		if get_combined_minimum_size().x <= wide:
			return


## The room for the list at `side` of `button`.
func _room_at(side: int, button: Rect2, room: Rect2) -> Vector2:
	var gap := GAP * scale.y
	match side:
		OVER:
			return Vector2(room.size.x, button.position.y - gap - room.position.y)
		UNDER:
			return Vector2(room.size.x, room.end.y - button.end.y - gap)
		RIGHT:
			return Vector2(room.end.x - button.end.x - gap, room.size.y)
	return Vector2(button.position.x - gap - room.position.x, room.size.y)


## Puts the list by `button` within `room` as it stands (`stand`), its button having moved.
func move_to(button: Rect2, room: Rect2) -> void:
	var s := size * scale
	var gap := GAP * scale.y
	var at := Vector2(button.position.x if is_nan(_edge) else _edge, button.end.y + gap)
	if centred and (_side == OVER or _side == UNDER):
		at.x = button.get_center().x - s.x * 0.5
	if _side == OVER:
		at.y = button.position.y - gap - s.y
	elif _side != UNDER:
		at.x = button.end.x + gap if _side == RIGHT else button.position.x - gap - s.x
		# The nearest row beside the button's middle.
		var row := (PAD + ROW_HEIGHT * 0.5) * scale.y
		var middle := button.get_center().y
		var strip: float = STRIP * scale.y if not _sections.is_empty() and _sections[0].parts[0] is not Button else 0.0
		at.y = middle + row - s.y if up else middle - row - strip
	position = at.clamp(room.position, (room.end - s).max(room.position)).floor()


## The sections side by side, or `stacked` in the first one's frame, the first nearest the button; names wider than the
## room of `wide` for them in two lines.
func _lay(stacked: bool, wide: float) -> void:
	for s: Dictionary in _sections:
		for part: Control in s.parts:
			if part.get_parent() != null:
				part.get_parent().remove_child(part)
	var order := _sections.duplicate()
	if stacked and up:
		order.reverse()
	for s: Dictionary in order:
		for part: Control in s.parts:
			(_sections[0] if stacked else s).column.add_child(part)
	for i in _sections.size():
		_sections[i].frame.visible = not stacked or i == 0
	var beside := 1 if stacked else maxi(1, _sections.size())
	var most := (wide - GAP * (beside - 1)) / beside - 2 * PAD
	for i in rows.size():
		var long := PAD + _icon + PIC_GAP + UiStyle.text_width(_names[i]) + _ends[i] > most
		rows[i][0].text = UiStyle.text_balanced(_names[i], 2) if long else _names[i]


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
		if k >= 0 and _barred.has(k):
			light_row(-1)
		elif k >= 0:
			picked.emit(rows[k][1])
		elif home.has_point(at):
			light_row(-1)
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
		rows[i][0].add_theme_stylebox_override("normal", box(i == k and not _barred.has(i), _ends[i], _icon))


## The row under `at` (canvas pixels), -1 none.
func row_at(at: Vector2) -> int:
	for k in rows.size():
		if rows[k][0].get_global_rect().has_point(at):
			return k
	return -1


## Whether `at` (canvas pixels) is on one of the list's frames, or within `room` of it.
func has(at: Vector2, room := 0.0) -> bool:
	return _sections.any(func(s: Dictionary) -> bool:
		return s.frame.visible and s.frame.get_global_rect().grow(room).has_point(at))


## A row's frame, `on` lit (a slot's amber frame); its name starts after the picture and leaves `end` at its right.
static func box(on: bool, end := PAD * 2.0, icon := ICON) -> StyleBox:
	var b: StyleBox = UiStyle.slot(true) if on else StyleBoxEmpty.new()
	b.content_margin_left = PAD + icon + PIC_GAP
	b.content_margin_right = end
	return b
