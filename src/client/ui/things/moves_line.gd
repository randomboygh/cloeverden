extends Control
## The line of the moves of a board game over its board (BoardWindow, the user's ask 2026-12-29: as on lichess): every move
## as it is written down, the numbers of their pairs before them, a chess piece by its sign in place of a letter. The one
## the board shows is lit; the line follows it, a finger or the wheel moves it, a tap on a move asks to see it (`picked`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Look := preload("res://src/client/ui/things/board_look.gd")

const HEIGHT := 26
const PAD := 5
const GAP := 3
const SIGNS := "KQRBN"
## How far a finger may move and still be a tap.
const WOBBLE := 6.0

## The player wants to see the board after move `n` (from 1).
signal picked(n: int)

var _said: PackedStringArray = []
var _shown := 0
## [x, width] of each move on the line, and the line's whole width.
var _cells: Array = []
var _wide := 0.0
var _off := 0.0
var _from := NAN
var _dragged := false


func _init() -> void:
	custom_minimum_size = Vector2(60, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_follow)


## Shows moves `said`, the one after which the board stands (`shown`, 0 before the first) lit.
func show_moves(said: PackedStringArray, shown: int) -> void:
	_shown = shown
	if said != _said:
		_said = said
		_cells.clear()
		var x := float(PAD)
		for i in said.size():
			if i % 2 == 0:
				x += UiStyle.text_width("%d." % (i / 2 + 1)) + GAP
			var w := _width(said[i]) + 2 * PAD
			_cells.append([x, w])
			x += w + (GAP if i % 2 == 0 else GAP * 2)
		_wide = x + PAD
	_follow()


## The parts of move `m`: [a piece's letter, ""] or ["", words].
static func _parts(m: String) -> Array:
	var out: Array = []
	for c in m:
		if c in SIGNS:
			out.append([c, ""])
		elif out.is_empty() or out[-1][0] != "":
			out.append(["", c])
		else:
			out[-1][1] += c
	return out


static func _width(m: String) -> float:
	var w := 0.0
	for p: Array in _parts(m):
		w += Look.SIGN.x + 1 if p[0] != "" else UiStyle.text_width(p[1])
	return w


## Brings the move shown into sight, in the middle where the line is long.
func _follow() -> void:
	if _shown > 0 and _shown <= _cells.size():
		_scroll_to(_cells[_shown - 1][0] + _cells[_shown - 1][1] / 2.0 - size.x / 2.0)
	else:
		_scroll_to(0.0)


func _scroll_to(x: float) -> void:
	_off = floorf(clampf(x, 0.0, maxf(_wide - size.x, 0.0)))
	queue_redraw()


## The number of the move at `x` of the control, 0 for none.
func move_at(x: float) -> int:
	for i in _cells.size():
		if x + _off >= _cells[i][0] and x + _off < _cells[i][0] + _cells[i][1]:
			return i + 1
	return 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			_scroll_to(_off - 40.0)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			_scroll_to(_off + 40.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_from = event.position.x
				_dragged = false
			else:
				if not _dragged and move_at(event.position.x) > 0:
					picked.emit(move_at(event.position.x))
				_from = NAN
	elif event is InputEventMouseMotion and not is_nan(_from):
		if not _dragged and absf(event.position.x - _from) < WOBBLE:
			return
		_dragged = true
		_scroll_to(_off + _from - event.position.x)
		_from = event.position.x
	else:
		return
	accept_event()


func _draw() -> void:
	draw_style_box(UiStyle.well(), Rect2(Vector2.ZERO, size))
	var line := floorf(size.y / 2.0) + 3
	for i in _cells.size():
		var x: float = _cells[i][0] - _off
		var w: float = _cells[i][1]
		if x > size.x + 40.0:
			break
		if x + w < -40.0:
			continue
		if i % 2 == 0:
			var n := "%d." % (i / 2 + 1)
			_words(n, x - GAP - UiStyle.text_width(n) + 2, line, UiStyle.MUTED)
		var on := i == _shown - 1
		if on:
			draw_rect(Rect2(x, 4, w, size.y - 8), UiStyle.ACCENT)
		var ink := UiStyle.DARK_INK if on else UiStyle.INK
		x += PAD
		for p: Array in _parts(_said[i]):
			if p[0] != "":
				draw_texture_rect_region(Look.PIECES, Rect2(x, line - Look.SIGN.y + 1, Look.SIGN.x, Look.SIGN.y), Look.sign_of(p[0]), ink)
				x += Look.SIGN.x + 1
			else:
				_words(p[1], x, line, ink)
				x += UiStyle.text_width(p[1])


func _words(t: String, x: float, line: float, ink: Color) -> void:
	draw_string(UiStyle.font(), Vector2(x, line), t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, ink)
