extends Control
## Piano keys (MusicWindow «Вживую» and its folded strip): rows of eight white keys and the
## black ones between them (the sharps), drawn in pixel art; each row shows its own stretch
## of the keys (`firsts`, scrolled a white key at a time within the instrument's keys,
## `set_range`). A key sounds while a finger holds it (`down`, `up` with its semitone above
## C4): up to MOST_FINGERS fingers at once, and a finger slid onto another key lets the first
## go and strikes the next (a glissando). A finger slid onto a row's first or last white key
## and kept there scrolls the row that way (EDGE_WAIT, then a key each EDGE_EVERY): the keys
## pass under it, so it plays a scale. A finger led on past the keys' ends stays on the end
## key and scrolls the row on, and one led above or below them stays on the nearest row (as a
## list goes on scrolling under a finger past its edge, user 2026-12-15). The mouse is one
## more finger; a touch's emulated mouse
## is not counted twice. Not `active` (playing along with another's melody), the keys are dim
## and play nothing.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")

## The notes' names, a white key's by its place in the octave.
const NAMES := ["[note_c]", "[note_d]", "[note_e]", "[note_f]", "[note_g]", "[note_a]", "[note_b]"]
## The white keys a row shows (an octave and its top C).
const KEYS := 8
## The places in the octave of the white keys a black key follows (C, D, F, G, A).
const BLACK_AFTER := [0, 1, 3, 4, 5]
## The most fingers heard at once (a phone takes ten).
const MOST_FINGERS := 10
## The finger the mouse is.
const MOUSE := -2
## The black keys' share of a white key's width and of the row's height.
const BLACK_W := 0.6
const BLACK_H := 0.6
## The room under the black keys the white keys' names take.
const NAME_ROOM := 15.0
## Seconds a slid finger waits on a row's edge key before the row scrolls, then between keys.
const EDGE_WAIT := 0.35
const EDGE_EVERY := 0.18

const IVORY := Color("#efe2c4")
const IVORY_SHADE := Color("#cdbb95")
const EBONY := Color("#231912")
const EBONY_SHINE := Color("#4a3828")
## How much darker the keys are when not active.
const DIM := 0.5

signal down(semi: int)
signal up(semi: int)
## Row `row` scrolled (by a finger at its edge or `scroll`).
signal scrolled(row: int)

## The white key (Melody's row: 0 C4, 7 C5) each row begins with, top to bottom.
var firsts: Array[int] = [7, 0]
## The white keys the rows may scroll over (the instrument's keys, `set_range`).
var lowest := Melody.LOWEST_ROW
var highest := Melody.HIGHEST_ROW
## The gap between the rows, UI pixels.
var row_gap := 4.0
## Whether the white keys carry their notes' names (the C keys their octave too).
var names := true
## Whether the keys play (false: dim, every key let go).
var active := true
## No key (off the keys): never a semitone, as B3's is -1 (user 2026-12-15: Си3 was silent).
const OFF := -1000
## The key each finger holds: finger index → semitone (OFF: none, off the keys); where the
## finger is, and whether it slid from the key it was put on.
var _fingers := {}
var _at := {}
var _slid := {}
## How many fingers hold each semitone (a key sounds once, lets go when the last does).
var _held := {}
## When each row scrolls next under a finger at its edge (-1: none there).
var _edge_at: Array[float] = []
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() or what == NOTIFICATION_EXIT_TREE:
		release_all()


## The keys played from semitone `low` to `high` above C4: the rows scroll over the white
## keys between them.
func set_range(low: int, high: int) -> void:
	lowest = Melody.LOWEST_ROW
	while lowest < Melody.HIGHEST_ROW and Melody.semi_of(lowest) < low:
		lowest += 1
	highest = Melody.HIGHEST_ROW
	while highest > lowest and Melody.semi_of(highest) > high:
		highest -= 1
	for i in firsts.size():
		firsts[i] = clampi(firsts[i], lowest, _last_first())
	queue_redraw()


func _last_first() -> int:
	return maxi(lowest, highest - KEYS + 1)


## Whether row `row` can scroll `by` white keys.
func can_scroll(row: int, by: int) -> bool:
	var to := clampi(firsts[row] + by, lowest, _last_first())
	return to != firsts[row]


## Scrolls row `row` `by` white keys (none past the instrument's keys); the fingers on it
## take the keys now under them.
func scroll(row: int, by: int) -> void:
	if not can_scroll(row, by):
		return
	firsts[row] = clampi(firsts[row] + by, lowest, _last_first())
	for f in _fingers.keys():
		if _row_at(_at[f]) == row:
			_move(f, key_at(_at[f]))
	queue_redraw()
	scrolled.emit(row)


## The rows begin at `of`'s (another piano of the same window), none scrolled by it.
func follow(of: Array[int]) -> void:
	for i in mini(firsts.size(), of.size()):
		firsts[i] = clampi(of[i], lowest, _last_first())
	queue_redraw()


## The semitone of white key `k` (0..KEYS-1) of row `row`.
func white_semi(row: int, k: int) -> int:
	return Melody.semi_of(firsts[row] + k)


## Lets the keys play, or makes them dim and lets every key go.
func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	if not on:
		release_all()
	queue_redraw()


## The semitones held now.
func held() -> Array:
	return _held.keys()


## Lets every key go (the window folded, hidden or closed).
func release_all() -> void:
	for f in _fingers.keys():
		_move(f, OFF)
	_fingers.clear()
	_at.clear()
	_slid.clear()
	set_process(false)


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
	var n := firsts.size()
	var h := floorf((size.y - row_gap * (n - 1)) / n)
	return Rect2(0, i * (h + row_gap), size.x, h)


## The row at `p` (this control's pixels), -1 none.
func _row_at(p: Vector2) -> int:
	for i in firsts.size():
		if _row_rect(i).has_point(p):
			return i
	return -1


## The white key `k` (0..KEYS-1) of row `rect`.
func _white_rect(rect: Rect2, k: int) -> Rect2:
	var x0 := floorf(rect.size.x * k / KEYS)
	var x1 := floorf(rect.size.x * (k + 1) / KEYS)
	return Rect2(rect.position.x + x0, rect.position.y, x1 - x0, rect.size.y)


## The black key standing after white key `k` of row `rect`.
func _black_rect(rect: Rect2, k: int) -> Rect2:
	var w := floorf(rect.size.x / KEYS * BLACK_W)
	var mid := floorf(rect.size.x * (k + 1) / KEYS)
	var h := floorf(rect.size.y * BLACK_H)
	if names:
		# Low rows: the black keys end above the white keys' names.
		h = minf(h, rect.size.y - NAME_ROOM)
	return Rect2(rect.position.x + mid - floorf(w * 0.5), rect.position.y, w, maxf(h, floorf(rect.size.y * 0.4)))


## Whether a black key follows white key `w` (Melody's row).
static func has_black(w: int) -> bool:
	return BLACK_AFTER.has(posmod(w, 7))


## The semitone of the key at `p` (this control's pixels), OFF off the keys.
func key_at(p: Vector2) -> int:
	var i := _row_at(p)
	if i < 0:
		return OFF
	var rect := _row_rect(i)
	var first: int = firsts[i]
	for k in KEYS - 1:
		if has_black(first + k) and _black_rect(rect, k).has_point(p):
			return Melody.semi_of(first + k) + 1
	var k := clampi(int((p.x - rect.position.x) / rect.size.x * KEYS), 0, KEYS - 1)
	return Melody.semi_of(first + k)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		accept_event()
		if event.pressed:
			if active and (_fingers.size() < MOST_FINGERS or _fingers.has(event.index)):
				_put(event.index, event.position)
		elif _fingers.has(event.index):
			_lift(event.index)
	elif event is InputEventScreenDrag:
		accept_event()
		if _fingers.has(event.index):
			_slide(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		accept_event()
		if event.pressed:
			if active:
				_put(MOUSE, event.position)
		elif _fingers.has(MOUSE):
			_lift(MOUSE)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _fingers.has(MOUSE):
			accept_event()
			_slide(MOUSE, event.position)


func _put(f: int, p: Vector2) -> void:
	_at[f] = p
	_slid[f] = false
	_move(f, key_at(p))
	set_process(true)


func _slide(f: int, p: Vector2) -> void:
	# Past the ends: the end key, and the row scrolls on even under a finger put on it.
	if p.x < 0.0 or p.x >= size.x:
		_slid[f] = true
	_at[f] = inside(p)
	var key := key_at(_at[f])
	if key != _fingers.get(f, OFF):
		_slid[f] = true
		_move(f, key)


## Point `p` brought onto the keys: past the ends onto the end keys, above, below or between
## the rows onto the nearest row.
func inside(p: Vector2) -> Vector2:
	var q := Vector2(clampf(p.x, 0.0, maxf(0.0, size.x - 1.0)), p.y)
	var best := 0
	var best_d := INF
	for i in firsts.size():
		var r := _row_rect(i)
		var d := 0.0 if q.y >= r.position.y and q.y < r.end.y else minf(absf(q.y - r.position.y), absf(q.y - r.end.y + 1.0))
		if d < best_d:
			best_d = d
			best = i
	var r := _row_rect(best)
	q.y = clampf(q.y, r.position.y, maxf(r.position.y, r.end.y - 1.0))
	return q


func _lift(f: int) -> void:
	_move(f, OFF)
	_fingers.erase(f)
	_at.erase(f)
	_slid.erase(f)
	if _fingers.is_empty():
		set_process(false)


## Finger `f` is now on key `semi` (OFF: off the keys): the key it held lets go, the new one sounds.
func _move(f: int, semi: int) -> void:
	var was: int = _fingers.get(f, OFF)
	_fingers[f] = semi
	if was == semi:
		return
	if was != OFF:
		_held[was] = int(_held.get(was, 1)) - 1
		if _held[was] <= 0:
			_held.erase(was)
			up.emit(was)
	if semi != OFF:
		_held[semi] = int(_held.get(semi, 0)) + 1
		if _held[semi] == 1:
			down.emit(semi)
	queue_redraw()


## A finger slid onto a row's edge key and kept there scrolls the row (a scale played).
func _process(delta: float) -> void:
	step_edges(delta)


## The rows' scrolling under fingers at their edges, `delta` seconds on.
func step_edges(delta: float) -> void:
	_time += delta
	while _edge_at.size() < firsts.size():
		_edge_at.append(-1.0)
	for i in firsts.size():
		var way := 0
		for f in _fingers:
			if not _slid.get(f, false) or _row_at(_at[f]) != i:
				continue
			if _fingers[f] == white_semi(i, 0):
				way = -1
			elif _fingers[f] == white_semi(i, KEYS - 1):
				way = 1
		if way == 0 or not can_scroll(i, way):
			_edge_at[i] = -1.0
		elif _edge_at[i] < 0.0:
			_edge_at[i] = _time + EDGE_WAIT
		elif _time >= _edge_at[i]:
			_edge_at[i] = _time + EDGE_EVERY
			scroll(i, way)


func _draw() -> void:
	var font := UiStyle.font()
	for i in firsts.size():
		var rect := _row_rect(i)
		var first: int = firsts[i]
		draw_rect(rect, UiStyle.EDGE)
		for k in KEYS:
			var w := first + k
			var r := _white_rect(rect, k).grow_individual(-1, -1, 0, -1)
			if k == KEYS - 1:
				r.size.x -= 1
			var on := _held.has(Melody.semi_of(w))
			draw_rect(r, UiStyle.ACCENT if on else _shade(IVORY))
			# The key's lower lip: a darker band, pressed in when held.
			var lip := 2.0 if on else 4.0
			draw_rect(Rect2(r.position.x, r.end.y - lip, r.size.x, lip), UiStyle.ACCENT_DARK if on else _shade(IVORY_SHADE))
			if names:
				var text := tr(NAMES[posmod(w, 7)])
				if posmod(w, 7) == 0:
					text += str(4 + floori(w / 7.0))
				var y := r.end.y - lip - 4.0
				draw_string(font, Vector2(r.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UiStyle.FONT_SIZE, UiStyle.DARK_INK)
		for k in KEYS - 1:
			if not has_black(first + k):
				continue
			var r := _black_rect(rect, k)
			var on := _held.has(Melody.semi_of(first + k) + 1)
			draw_rect(r, UiStyle.EDGE)
			var face := r.grow_individual(-1, 0, -1, -1)
			draw_rect(face, UiStyle.ACCENT_DARK if on else EBONY)
			# A shine down its left and a lighter top edge of its lower lip.
			if not on:
				draw_rect(Rect2(face.position.x, face.position.y, 1, face.size.y - 3), _shade(EBONY_SHINE))
				draw_rect(Rect2(face.position.x, face.end.y - 3, face.size.x, 1), _shade(EBONY_SHINE))


## Colour `c` as the keys show it: darker when not active.
func _shade(c: Color) -> Color:
	return c if active else c.darkened(DIM)
