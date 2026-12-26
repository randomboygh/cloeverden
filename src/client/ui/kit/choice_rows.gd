extends RefCounted
## Rows «name ‹ value ›» of the UI kit (kit.gd): the settings, «Тестирование», «Новый
## мир» and its mods. Each row shows one of its `values`, read by its getter; its
## arrows set the previous or the next through its setter, round the ends. The rows go
## where the owner puts them (`add` takes the parent); the owner keeps one ChoiceRows
## per page and `clear`s it when the page is made anew. The row in focus has its name
## lit amber: up and down move it, left and right step it (`key`). `stepped` tells the
## owner a row was stepped, after its values are shown again. A value too long for its
## room takes two lines.
## A row's options: "other" — the text when the getter gives -1 (none of the values);
## "works" — a Callable telling whether it can change now (else faded, arrows off);
## "show" — a text standing in for the value; "direct" — the arrows go straight to the
## first and the last value; "stop" — the arrows stop at the ends, not going round;
## "skip" — a value the arrows pass over; "open" — what an
## extra button after the arrows does (its icon "open_icon", «>» unless given: it leads to a page; tooltip
## "open_tip"); "name_width";
## "wrap" — the name wraps (else it is cut with an ellipsis); "as_is" — the name is a
## player's own words, not translated; "switch" — false keeps the arrows on a row of «выкл | вкл»;
## "about" — what the option does, muted, a line or two under its name (only where the name does
## not say it): beside a switch, under the whole of a row with arrows; an array of texts, one for
## each value, is said as the value shown is, in the room of the longest.
## A row whose values are only off and on (SWITCHES) is a switch (switch.gd) in place of
## the arrows and the value: a tap on it, on its name or on what is said under it turns it,
## left turns it off and right on.
## The arrows of a row that stops at its ends ("stop", "direct") are off at that end.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")

## How far a finger may move between the press and the lift of a tap on a switch's
## name, in UI pixels (DragScroll's deadzone: further, the list scrolls).
const TAP_WOBBLE := 6.0
## The shade under a row's value, between its arrows: the colour of a switch's off track.
const VALUE_SHADE := UiStyle.WELL_SHADE
## Between a name and what is said under it ("about") beside a switch: they stand as the lines of one text.
const ABOUT_GAP := 4
## The room over a name and under what is said of it beside a switch: one line of it stands no taller than a row
## without, and more lines keep as far from the rows next to them.
const ABOUT_PAD := 6
## The room over and under what is said below a row with arrows: nearer to its own row than to the next.
const ABOUT_OVER := 2
const ABOUT_UNDER := 6
## A switch's room at the end of its row: the track and what it keeps free before it.
const TRACK_ROOM := Switch.TRACK.x + Switch.GAP
## The pairs of values that make a row a switch: [off, on].
const SWITCHES := [["[off]", "[on]"], ["[hidden]", "[shown]"]]

## Row `index` was stepped by the player.
signal stepped(index: int)

## The rows, in order: name (Label), values, get, set, label (the value's Label or null),
## left and right (the arrows or null), row (the box, with what is said under the name), words
## (the Label of "about" or null), and the options above.
var rows: Array[Dictionary] = []
## The rows of a part that is folded (`fold`): they take no focus and are not refreshed meanwhile.
var folded: Array[Dictionary] = []
## The row in focus, -1 for none.
var focus := -1
var name_width := 112.0
var value_width := 84.0
var arrow := Kit.SQUARE
## The list the rows scroll in, kept in sight as the focus moves (none: not scrolled).
var scroll: ScrollContainer = null


func _init(name_w := 112.0, value_w := 84.0, arrow_side := Kit.SQUARE) -> void:
	name_width = name_w
	value_width = value_w
	arrow = arrow_side


## The width of a whole row: name, arrows and value.
func width() -> float:
	return name_width + value_width + 2 * arrow + 3 * 2


## Adds a row to `parent` (see the options above) and returns its box.
func add(parent: Node, name: String, values: Array, getter: Callable, setter: Callable, opts := {}) -> BoxContainer:
	var row := Kit.row(2)
	# The row takes the room it is given and its name the rest: its arrows or switch end
	# where the window's other parts do (no room on the right while nothing scrolls).
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Beside a taller row (a page in two columns) it stands at its top, not drawn out.
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var label := _name(name, opts)
	var index := rows.size()
	var on := switch_on(values) if opts.get("switch", true) else -1
	if on >= 0:
		parent.add_child(row)
		# Its track at the right end, and before it the name with what is said under it; "show" stands left of
		# the track (a mod's «3 из 5») in the room of the arrows and the value, "open" after it.
		var sw := Switch.new(opts.get("show", ""))
		sw.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			sw.add_theme_color_override(c, UiStyle.MUTED)
		var end := value_width + 2 * arrow + 2 * 2
		if opts.has("open"):
			end -= arrow + 2
		var room := end if opts.has("show") else TRACK_ROOM
		label.custom_minimum_size.x += end - room
		sw.custom_minimum_size = Vector2(room, arrow)
		sw.toggled.connect(_switched.bind(index))
		var words: Label = null
		if opts.has("about"):
			var said := Kit.column(ABOUT_GAP)
			said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(said)
			label.add_theme_stylebox_override("normal", _room(ABOUT_PAD, 0))
			said.add_child(label)
			words = about_label(opts.about, label.custom_minimum_size.x, 0, ABOUT_PAD)
			said.add_child(words)
		else:
			row.add_child(label)
		row.add_child(sw)
		# A tap on the name, or on what is said under it, turns the switch too: the whole row is its button.
		for l: Label in [label, words]:
			if l != null:
				l.mouse_filter = Control.MOUSE_FILTER_PASS
				l.gui_input.connect(_name_tapped.bind(l, sw))
		if opts.has("open"):
			row.add_child(Kit.icon_button(opts.get("open_icon", "next"), opts.get("open_tip", "[whats_included]"), opts.open, arrow))
		var r := {"name": label, "values": values, "get": getter, "set": setter, "label": null, "left": null,
			"right": null, "row": row, "words": words, "switch": sw, "on": on}
		r.merge(opts)
		rows.append(r)
		return row
	row.add_child(label)
	var left := _arrow(row, "prev", index, -1)
	var value := UiStyle.label()
	value.custom_minimum_size = Vector2(value_width, arrow)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Two lines at most: they stand no taller than the arrows.
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.max_lines_visible = 2
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_stylebox_override("normal", value_shade())
	row.add_child(value)
	var right := _arrow(row, "next", index, 1)
	if opts.has("open"):
		row.add_child(Kit.icon_button(opts.get("open_icon", "next"), opts.get("open_tip", "[whats_included]"), opts.open, arrow))
	var box: BoxContainer = row
	var words: Label = null
	if opts.has("about"):
		box = Kit.column(0)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		box.add_child(row)
		words = about_label(opts.about, width())
		box.add_child(words)
	parent.add_child(box)
	var r := {"name": label, "values": values, "get": getter, "set": setter, "label": value, "left": left,
		"right": right, "row": box, "words": words}
	r.merge(opts)
	rows.append(r)
	return box


## How tall a row of `values` stands with `about` (a text, or one for each value) under its name of one line.
func tall(values: Array, about: Variant) -> float:
	var words: Array = about if about is Array else [about]
	if switch_on(values) < 0:
		return arrow + ABOUT_OVER + UiStyle.text_tall(words, width()) + ABOUT_UNDER
	return maxf(arrow, UiStyle.text_tall(["-"], width()) + ABOUT_GAP + UiStyle.text_tall(words, width() - TRACK_ROOM - 2) + 2 * ABOUT_PAD)


## The light shade under a row's value, between its arrows (user 2026-12-15): square, as
## the pixel art's frames are; made once and shared (a stepper of a window's own, the music
## editor's pages, takes it too).
static func value_shade() -> StyleBoxFlat:
	if _shade == null:
		_shade = StyleBoxFlat.new()
		_shade.bg_color = VALUE_SHADE
	return _shade


static var _shade: StyleBoxFlat


## A row of the owner's own making (a field, a count with a button) that takes the
## focus like the others: its name `label`; right (or Enter) on it does `open`.
func add_custom(label: Label, open := Callable()) -> int:
	rows.append({"name": label, "values": [], "get": Callable(), "set": Callable(), "label": null,
		"left": null, "right": null, "row": label.get_parent(), "open": open})
	return rows.size() - 1


## A name label as the rows have it, for a custom row.
func name_label(name: String, opts := {}) -> Label:
	return _name(name, opts)


## Where «on» is in `values` when they are only off and on (SWITCHES), else -1.
static func switch_on(values: Array) -> int:
	if values.size() != 2:
		return -1
	for pair: Array in SWITCHES:
		if values.has(pair[0]) and values.has(pair[1]):
			return values.find(pair[1])
	return -1


## The text of row `i`'s value now (a switch's too).
func text_of(i: int) -> String:
	var r: Dictionary = rows[i]
	if r.label != null:
		return r.label.text
	var v: int = r.get.call()
	return r.values[clampi(v, 0, r.values.size() - 1)] if v >= 0 else r.get("other", "")


## The box of each row (NewsMarks.paint_page).
func boxes() -> Array:
	return rows.map(func(r: Dictionary) -> Control: return r.row)


## Forgets the rows (the owner frees their boxes).
func clear() -> void:
	rows.clear()
	folded.clear()
	focus = -1


## The rows from `first` on are folded away with their part (FoldPart): the focus goes no further than the row before.
func fold(first: int) -> void:
	folded = rows.slice(first) + folded
	rows.resize(first)
	if focus >= first:
		set_focus(first - 1)


## The rows folded away are back, their values as they are now.
func unfold() -> void:
	rows.append_array(folded)
	folded.clear()
	refresh()


## Shows every row's value from its getter, fades the rows that cannot change now;
## whether a value's text changed.
func refresh() -> bool:
	var changed := false
	for r in rows:
		if r.get("about") is Array:
			r.words.text = r.about[clampi(r.get.call(), 0, r.about.size() - 1)]
		if r.has("switch"):
			var sw: Switch = r.switch
			var lit: bool = r.get.call() == r.on
			if sw.button_pressed != lit:
				sw.show_value(lit)
				changed = true
			sw.disabled = not works(r)
			r.row.modulate.a = 1.0 if not sw.disabled else 0.4
			continue
		if r.label == null:
			continue
		var text: String = r.get("show", "")
		if text == "":
			var i: int = r.get.call()
			var other: String = r.get("other", "")
			text = other if i < 0 and other != "" else r.values[clampi(i, 0, r.values.size() - 1)]
		if r.label.text != text:
			r.label.text = text
			changed = true
		var on := works(r)
		# A row that stops at its ends has the arrow towards an end off there.
		var ends: bool = r.get("stop", false) or r.get("direct", false)
		var at: int = r.get.call()
		r.left.disabled = not on or (ends and at == 0)
		r.right.disabled = not on or (ends and at == r.values.size() - 1)
		r.row.modulate.a = 1.0 if on else 0.4
	return changed


## Whether row `r` can change now.
static func works(r: Dictionary) -> bool:
	var w: Callable = r.get("works", Callable())
	return not w.is_valid() or w.call()


## Picks the next (`dir` 1) or the previous value of row `i`, round the ends; from none
## of them (-1) the first or the last. A custom row opens on a step right.
func step(i: int, dir: int) -> void:
	if i < 0 or i >= rows.size():
		return
	var r: Dictionary = rows[i]
	var n: int = r.values.size()
	if n == 0:
		var open: Callable = r.get("open", Callable())
		if dir > 0 and open.is_valid():
			open.call()
		return
	if not works(r):
		return
	var cur: int = r.get.call()
	var next: int
	if r.has("switch"):
		next = r.on if dir > 0 else 1 - r.on
		if next == cur:
			return
	elif r.get("direct", false):
		next = 0 if dir < 0 else n - 1
	elif cur < 0:
		next = 0 if dir > 0 else n - 1
	elif r.get("stop", false):
		next = clampi(cur + dir, 0, n - 1)
	else:
		next = posmod(mini(cur, n - 1) + dir, n)
		if next == r.get("skip", -1):
			next = posmod(next + dir, n)
	r.set.call(next)
	refresh()
	stepped.emit(i)


## Puts the focus on row `i` (round the ends) and lights its name.
func set_focus(i: int) -> void:
	if rows.is_empty():
		focus = -1
		return
	focus = posmod(i, rows.size())
	for j in rows.size():
		rows[j].name.add_theme_color_override("font_color", UiStyle.ACCENT if j == focus else UiStyle.INK)
	if scroll != null and scroll.is_inside_tree():
		scroll.ensure_control_visible(rows[focus].row)


## Up and down move the focus, left and right step its row; whether `event` was one.
func key(event: InputEvent) -> bool:
	var to := way(event)
	if rows.is_empty() or to == Vector2i.ZERO:
		return false
	if to.y != 0:
		set_focus(focus + to.y)
	else:
		step(focus, to.x)
	return true


## The way a key pressed points on a list or a page: x right, y down, zero for any other key.
static func way(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_UP, KEY_W:
				return Vector2i.UP
			KEY_DOWN, KEY_S:
				return Vector2i.DOWN
			KEY_LEFT, KEY_A:
				return Vector2i.LEFT
			KEY_RIGHT, KEY_D:
				return Vector2i.RIGHT
	return Vector2i.ZERO


func _name(name: String, opts: Dictionary) -> Label:
	var label := UiStyle.label(name)
	label.custom_minimum_size = Vector2(opts.get("name_width", name_width), 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if opts.get("as_is", false):
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if opts.get("wrap", false):
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


## What is said under a name (the option "about") or under a wide button of the same page (the settings'): `wide` UI pixels
## wide at least, with room `over` and `under` it.
static func about_label(about: Variant, wide: float, over := ABOUT_OVER, under := ABOUT_UNDER) -> Label:
	var l := Kit.note(about[0] if about is Array else about, wide)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_stylebox_override("normal", _room(over, under))
	if about is Array:
		# The room of the longest, so the rows below stand still as the value changes.
		l.custom_minimum_size.y = UiStyle.text_tall(about, wide) + over + under
	return l


## Control `c`, as wide as the rows (`wide`: a button, a field), with what it does (`about`) said under it as under a row
## with arrows: the column of the two.
static func told(c: Control, about: String, wide: float) -> BoxContainer:
	var box := Kit.column(0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.add_child(c)
	box.add_child(about_label(about, wide))
	return box


## Room `over` and `under` a label's words, made once and shared.
static func _room(over: int, under: int) -> StyleBoxEmpty:
	var key := Vector2i(over, under)
	if not _rooms.has(key):
		var box := StyleBoxEmpty.new()
		box.content_margin_top = over
		box.content_margin_bottom = under
		_rooms[key] = box
	return _rooms[key]


static var _rooms := {}


func _arrow(row: Node, icon: String, index: int, dir: int) -> Button:
	var b := Kit.icon_button(icon, "", _pressed.bind(index, dir), arrow)
	row.add_child(b)
	return b


## Switch `index` was turned by a tap: its value follows.
func _switched(on: bool, index: int) -> void:
	set_focus(index)
	var r: Dictionary = rows[index]
	if not works(r):
		refresh()
		return
	r.set.call(r.on if on else 1 - r.on)
	refresh()
	stepped.emit(index)


## A tap on the name of a switch's row (`label`) turns switch `sw`, as a tap on the
## switch does: the press and the lift on the name, no further apart than a finger's
## wobble (a finger dragged over the list scrolls it, DragScroll, and turns nothing).
func _name_tapped(event: InputEvent, label: Label, sw: Switch) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		label.set_meta("tap_at", press.global_position)
		return
	var from: Vector2 = label.get_meta("tap_at", Vector2.INF)
	label.remove_meta("tap_at")
	# On the screen (a list scrolled by the finger keeps the name under it), in UI pixels.
	var scale := label.get_global_transform_with_canvas().get_scale().x if label.is_inside_tree() else 1.0
	if sw.disabled or from == Vector2.INF or from.distance_to(press.global_position) > TAP_WOBBLE * scale \
			or not Rect2(Vector2.ZERO, label.size).has_point(press.position):
		return
	sw.button_pressed = not sw.button_pressed


func _pressed(index: int, dir: int) -> void:
	set_focus(index)
	step(index, dir)
