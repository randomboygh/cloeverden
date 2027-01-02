extends HBoxContainer
## A row of a PickList: what it tells on a button without a frame, which a tap picks; before it a star if it has one (`add_star`),
## after it what is done to the one picked alone, the trash (`add_bin`). `light` shows it picked: the plain button's brown
## under it, an amber stripe at its left, its name amber. A thin line parts it from the row above. Words are put with
## `write`; a row that holds more (a figure, a server's fights) fills `box` itself.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

## UI px: how tall a row of two lines is, the room of its star and its trash, and from a side without one to the words.
const H := 38
const SIDE := 32
const PAD := 8
## Between its two lines, and at least between the name and what stands at the line's other end.
const LINES := 4
const APART := 8
const STRIPE := 3
## Right of the button `add_act` puts.
const ACT_ROOM := 4
const LINE := Color(UiStyle.HIGHLIGHT, 0.55)
## How strong the star of one that is neither picked nor a favourite is drawn.
const PALE := 0.55

## What a tap picks the row by, over all of it but the star and the trash.
var button: Button
## The line in it, and the words' column there.
var box: HBoxContainer
var star: Button = null
var bin: Button = null
## The framed button of a row that is not picked but has one thing to do (`add_act`).
var act: Button = null
var on := false
var _starred := false
var _words: VBoxContainer = null
var _name: Label
var _end: Label
var _under: Label


func _init(action := Callable(), height := H) -> void:
	add_theme_constant_override("separation", 0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button = Kit.button("", action, 0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bare(button)
	add_child(button)
	box = Kit.row(PAD)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = PAD
	box.offset_right = -PAD
	button.add_child(box)


## Its words: `name` with `end` at the end of its line, and `under` them. They are shown as they are, no keys.
func write(name: String, end: String, under: String) -> void:
	if _words == null:
		_words = Kit.column(LINES)
		_words.alignment = BoxContainer.ALIGNMENT_CENTER
		_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(_words)
		var first := Kit.row(APART)
		first.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_words.add_child(first)
		_name = _word(first, true)
		_end = _word(first, false)
		_under = _word(_words, true)
	_name.text = name
	_end.text = end
	_end.visible = end != ""
	_under.text = under
	_paint()


## Everything it says, a line each, for a test.
func said() -> String:
	return "%s · %s\n%s" % [_name.text, _end.text, _under.text] if _end.text != "" else "%s\n%s" % [_name.text, _under.text]


## The star before the words, lit for a favourite (`lit`); `action` ends or begins it.
func add_star(lit: bool, tip: String, action: Callable) -> Button:
	_starred = lit
	star = Kit.icon_button("star" if lit else "star_off", tip, action, SIDE)
	bare(star)
	add_child(star)
	move_child(star, 0)
	box.offset_left = 0
	_paint()
	return star


## The trash after the words, seen while the row is picked; what it does is its owner's (TwoTap, painted by `arm`).
func add_bin(tip: String) -> Button:
	bin = Kit.icon_button("trash", tip, Callable(), SIDE)
	bare(bin)
	add_child(bin)
	_paint()
	return bin


## The one thing to do with the row, a button `b` with its frame at the row's end.
func add_act(b: Button) -> void:
	act = b
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(b)
	var room := Control.new()
	room.custom_minimum_size.x = ACT_ROOM
	add_child(room)


## Shows the row as the one picked, or not.
func light(lit: bool) -> void:
	on = lit
	_paint()


func _paint() -> void:
	if star != null:
		star.self_modulate.a = 1.0 if on or _starred else PALE
	if bin != null:
		bin.visible = on
	if _words != null:
		_name.add_theme_color_override("font_color", UiStyle.ACCENT if on else UiStyle.INK)
		for l: Label in [_end, _under]:
			l.add_theme_color_override("font_color", UiStyle.INK if on else UiStyle.MUTED)
	queue_redraw()


func _draw() -> void:
	if on:
		draw_rect(Rect2(Vector2.ZERO, size), UiStyle.BUTTON)
		draw_rect(Rect2(0, 0, STRIPE, size.y), UiStyle.ACCENT)
	elif get_index() > 0:
		draw_rect(Rect2(0, 0, size.x, 1), LINE)


static func _word(to: Container, fills: bool) -> Label:
	var l := UiStyle.label()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if fills:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	to.add_child(l)
	return l


## Takes the frame off button `b`: only a press darkens it, a pointer over it lights it a little.
static func bare(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		if not _bare.has(state):
			var look := StyleBoxFlat.new()
			look.bg_color = {"hover": Color(UiStyle.INK, 0.05), "pressed": Color(UiStyle.EDGE, 0.45),
				"hover_pressed": Color(UiStyle.EDGE, 0.45)}.get(state, Color.TRANSPARENT)
			_bare[state] = look
		b.add_theme_stylebox_override(state, _bare[state])


static var _bare := {}


## How a trash of a row asks for its second tap (TwoTap.paint): red, and without a frame again.
static func arm(b: Button, asks: bool) -> void:
	UiStyle.arm(b, asks)
	if not asks:
		bare(b)
