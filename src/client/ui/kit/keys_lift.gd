extends Node
## Keeps the field written in in sight while the phone's keyboard is up (part of the UI kit, kit.gd; the user's ask,
## 2026-12-28). A KitWindow has one: the window is laid out as if there were no keyboard (KeysFit.safe_rect), and this
## moves it up whole. One that fits over the keyboard stands wholly in sight; a taller one has its top in sight, or goes
## as much higher as its field needs. With the keys let go it comes back.

const UiFit := preload("res://src/client/common/ui_fit.gd")
const KeysFit := preload("res://src/client/common/keys_fit.gd")

## The room kept between the keyboard and the field or the window, in the interface's pixels.
const GAP := 8.0
## How often the keyboard is looked for while a field has the keys, in seconds: it comes up with no word of it.
const EVERY := 0.1
## How quickly the window goes to its place, a second.
const SPEED := 14.0

var window: Control
## How far up the window stands now, in its parent's pixels, and how far it is going.
var up := 0.0
var _to := 0.0
var _exact := 0.0
var _in := 0.0


func _init(w: Control) -> void:
	window = w


func _process(delta: float) -> void:
	var field := window.get_viewport().gui_get_focus_owner()
	if not (field is LineEdit or field is TextEdit) or not window.is_visible_in_tree() or KeysFit.window_of(field) != window:
		_to = 0.0
		_in = 0.0
		if up == 0.0:
			return
	else:
		_in -= delta
		if _in <= 0.0:
			_in = EVERY
			_to = _wanted(field)
	_exact = lerpf(_exact, _to, 1.0 - exp(-SPEED * delta))
	if absf(_exact - _to) < 0.5:
		_exact = _to
	if up != roundf(_exact):
		up = roundf(_exact)
		window.position.y = -up


## How far up the window goes for `field` over the keyboard.
func _wanted(field: Control) -> float:
	var parent: Control = window.get_parent()
	var seen: Rect2 = parent.get_global_transform().affine_inverse() * UiFit.seen_rect(window.get_viewport())
	var panel: Control = window.panel
	return lift(Rect2(panel.position, panel.size * panel.scale), _written(field, seen.size.y), seen, window.size.y)


## Where `field` stands in the window: a box of lines taller than the room `room` over the keyboard, where its caret is.
func _written(field: Control, room: float) -> Rect2:
	var r := Rect2(Vector2.ZERO, field.size)
	var in_window := window.get_global_transform().affine_inverse() * field.get_global_transform()
	if field is TextEdit and (in_window * r).size.y > room - 2.0 * GAP:
		var line: float = field.get_line_height()
		r = Rect2(0.0, clampf(field.get_caret_draw_pos().y - line, 0.0, field.size.y - line), field.size.x, line)
	return in_window * r


## How far up a window `tall` high goes, its panel at `panel` and what is written at `field` in it, where only `seen` of
## the screen shows: never farther than the keyboard is high.
static func lift(panel: Rect2, field: Rect2, seen: Rect2, tall: float) -> float:
	var hidden := tall - seen.end.y
	if hidden < 1.0:
		return 0.0
	# As much of the panel as there is room for, its top in sight; then the field, whatever it takes.
	var by := maxf(0.0, minf(panel.end.y + GAP - seen.end.y, panel.position.y - GAP - seen.position.y))
	by = maxf(by, field.end.y + GAP - seen.end.y)
	return clampf(by, 0.0, hidden)
