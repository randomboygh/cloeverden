extends Control
## Piano keys (MusicWindow «Вживую» and its folded strip): `octaves` rows, the highest on
## top, each the eight white keys of an octave from C to the next C and its five black keys
## (the sharps), drawn in pixel art. A key sounds while a finger holds it (`down`, `up`
## with its semitone above C4, 0..24): up to MOST_FINGERS fingers at once, and a finger
## slid onto another key lets the first go and strikes the next (a glissando). The mouse
## is one more finger; a touch's emulated mouse is not counted twice.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## The semitones above an octave's C of its white keys (the next C last), and of its black
## keys with the white key each stands after.
const WHITE := [0, 2, 4, 5, 7, 9, 11, 12]
const BLACK := [[1, 0], [3, 1], [6, 3], [8, 4], [10, 5]]
## The notes' names, a white key's by its place in the octave.
const NAMES := ["[note_c]", "[note_d]", "[note_e]", "[note_f]", "[note_g]", "[note_a]", "[note_b]", "[note_c]"]
## The most fingers heard at once (a phone takes ten).
const MOST_FINGERS := 10
## The finger the mouse is.
const MOUSE := -2
## The black keys' share of a white key's width and of the row's height.
const BLACK_W := 0.6
const BLACK_H := 0.6
## The room under the black keys the white keys' names take.
const NAME_ROOM := 15.0

const IVORY := Color("#efe2c4")
const IVORY_SHADE := Color("#cdbb95")
const EBONY := Color("#231912")
const EBONY_SHINE := Color("#4a3828")

signal down(semi: int)
signal up(semi: int)

## The rows' lowest semitones, top to bottom (two octaves: [12, 0]).
var octaves: Array = [12, 0]
## The gap between the rows, UI pixels.
var row_gap := 4.0
## Whether the white keys carry their notes' names.
var names := true
## The key each finger holds: finger index → semitone (-1: none, off the keys).
var _fingers := {}
## How many fingers hold each semitone (a key sounds once, lets go when the last does).
var _held := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() or what == NOTIFICATION_EXIT_TREE:
		release_all()


## The semitones held now.
func held() -> Array:
	return _held.keys()


## Lets every key go (the window folded, hidden or closed).
func release_all() -> void:
	for f in _fingers.keys():
		_move(f, -1)
	_fingers.clear()


## Marks semitone `semi` held from elsewhere (a computer's key) or let go: drawn so.
func show_key(semi: int, on: bool) -> void:
	if on:
		_held[semi] = int(_held.get(semi, 0)) + 1
	elif _held.has(semi):
		_held[semi] = int(_held[semi]) - 1
		if _held[semi] <= 0:
			_held.erase(semi)
	queue_redraw()


func _row_rect(i: int) -> Rect2:
	var n := octaves.size()
	var h := floorf((size.y - row_gap * (n - 1)) / n)
	return Rect2(0, i * (h + row_gap), size.x, h)


## The white key `k` (0..7) of row `rect`.
func _white_rect(rect: Rect2, k: int) -> Rect2:
	var x0 := floorf(rect.size.x * k / 8.0)
	var x1 := floorf(rect.size.x * (k + 1) / 8.0)
	return Rect2(rect.position.x + x0, rect.position.y, x1 - x0, rect.size.y)


## The black key standing after white key `after` of row `rect`.
func _black_rect(rect: Rect2, after: int) -> Rect2:
	var w := floorf(rect.size.x / 8.0 * BLACK_W)
	var mid := floorf(rect.size.x * (after + 1) / 8.0)
	var h := floorf(rect.size.y * BLACK_H)
	if names:
		# Low rows: the black keys end above the white keys' names.
		h = minf(h, rect.size.y - NAME_ROOM)
	return Rect2(rect.position.x + mid - floorf(w * 0.5), rect.position.y, w, maxf(h, floorf(rect.size.y * 0.4)))


## The semitone of the key at `p` (this control's pixels), -1 off the keys.
func key_at(p: Vector2) -> int:
	for i in octaves.size():
		var rect := _row_rect(i)
		if not rect.has_point(p):
			continue
		for b: Array in BLACK:
			if _black_rect(rect, b[1]).has_point(p):
				return int(octaves[i]) + int(b[0])
		var k := clampi(int((p.x - rect.position.x) / rect.size.x * 8.0), 0, 7)
		return int(octaves[i]) + int(WHITE[k])
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		accept_event()
		if event.pressed:
			if _fingers.size() < MOST_FINGERS or _fingers.has(event.index):
				_move(event.index, key_at(event.position))
		elif _fingers.has(event.index):
			_move(event.index, -1)
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		accept_event()
		if _fingers.has(event.index):
			_move(event.index, key_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		accept_event()
		if event.pressed:
			_move(MOUSE, key_at(event.position))
		elif _fingers.has(MOUSE):
			_move(MOUSE, -1)
			_fingers.erase(MOUSE)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _fingers.has(MOUSE):
			accept_event()
			_move(MOUSE, key_at(event.position))


## Finger `f` is now on key `semi` (-1: off the keys): the key it held lets go, the new one sounds.
func _move(f: int, semi: int) -> void:
	var was: int = _fingers.get(f, -1)
	_fingers[f] = semi
	if was == semi:
		return
	if was >= 0:
		_held[was] = int(_held.get(was, 1)) - 1
		if _held[was] <= 0:
			_held.erase(was)
			up.emit(was)
	if semi >= 0:
		_held[semi] = int(_held.get(semi, 0)) + 1
		if _held[semi] == 1:
			down.emit(semi)
	queue_redraw()


func _draw() -> void:
	var font := UiStyle.font()
	for i in octaves.size():
		var rect := _row_rect(i)
		var base: int = octaves[i]
		draw_rect(rect, UiStyle.EDGE)
		for k in 8:
			var r := _white_rect(rect, k).grow_individual(-1, -1, 0, -1)
			if k == 7:
				r.size.x -= 1
			var on := _held.has(base + int(WHITE[k]))
			draw_rect(r, UiStyle.ACCENT if on else IVORY)
			# The key's lower lip: a darker band, pressed in when held.
			var lip := 2.0 if on else 4.0
			draw_rect(Rect2(r.position.x, r.end.y - lip, r.size.x, lip), UiStyle.ACCENT_DARK if on else IVORY_SHADE)
			if names:
				var text := tr(NAMES[k])
				var y := r.end.y - lip - 4.0
				draw_string(font, Vector2(r.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UiStyle.FONT_SIZE, UiStyle.DARK_INK)
		for b: Array in BLACK:
			var r := _black_rect(rect, b[1])
			var on := _held.has(base + int(b[0]))
			draw_rect(r, UiStyle.EDGE)
			var face := r.grow_individual(-1, 0, -1, -1)
			draw_rect(face, UiStyle.ACCENT_DARK if on else EBONY)
			# A shine down its left and a lighter top edge of its lower lip.
			if not on:
				draw_rect(Rect2(face.position.x, face.position.y, 1, face.size.y - 3), EBONY_SHINE)
				draw_rect(Rect2(face.position.x, face.end.y - 3, face.size.x, 1), EBONY_SHINE)
