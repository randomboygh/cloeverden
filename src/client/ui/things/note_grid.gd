extends Control
## The melody editor's grid (MusicWindow): one page of Melody.PAGE steps across, `rows`
## notes down from row `low` (the high ones on top, as many as its room holds at square cells,
## at least MIN_ROWS), the notes' names on the left (a C with its octave). The grid takes the
## room it is given and stands in its middle: a finger led up or down anywhere outside the
## table (the names, the room round it), or the mouse's wheel, scrolls the rows over
## Melody.LOWEST_ROW..HIGHEST_ROW (user 2026-12-15); a mark at the top or the bottom of the
## names tells of notes of this page above or below the rows shown. A finger put
## on an empty cell writes: a tap puts a note one step long, led along the row it draws one
## note from the cell it began at to the finger, led up or down the column it puts a note of
## each row it crosses. A finger put on a note takes away the same way: a tap the whole
## note, led along the row or the column the cells it crosses. The notes written get the
## sign `sign` (a sharp or a flat of the row's white key, drawn on the note's head; user
## 2026-12-15): a tap on a note of another sign gives it this one instead of taking it
## away. The note under the finger sounds while it is held (`held`, `let_go` with its
## semitones above C4: heard only here).
## The track being written is lit amber; the tune (track `main`) shows dim under another
## track, so a part is written against it. `played` is the step the playing melody is at,
## lit as a column (-1: none).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")

## The notes' names, a row's key by its place in the octave.
const NAMES := ["[note_c]", "[note_d]", "[note_e]", "[note_f]", "[note_g]", "[note_a]", "[note_b]"]
## The room of the names on the left, in UI pixels.
const NAMES_W := 38
## A cell's side at least and at most, UI pixels; the fewest rows shown.
const MIN_CELL := 10
const MOST_CELL := 24
const MIN_ROWS := 8
const LINE := Color(1, 1, 1, 0.06)
const BAR_LINE := Color(1, 1, 1, 0.16)
const OCTAVE := Color(1, 1, 1, 0.04)

signal changed
## A note of `semi` semitones above C4 is heard while a finger holds it (`held`), and let go.
signal held(semi: int)
signal let_go(semi: int)

var melody: Dictionary
var track := "main"
var page := 0
var played := -1
## The sign the notes written get: 1 sharp, -1 flat, 0 none.
var sign := 0
## The lowest row shown, and how many are.
var low := 0
var rows := Melody.ROWS
var _cell := 16.0
## Where the names and the table stand in the grid's room (its middle), and the size they
## were worked out for.
var _left := 0.0
var _top := 0.0
var _measured := Vector2(-1, -1)
## A finger outside the table scrolling the rows: where it last moved them (-1: none).
var _scroll_y := -1.0
## The stroke of the finger: the cell it began on, whether it takes away, its way (NONE
## yet, ALONG a row, ACROSS rows), the track's notes before it, the row heard.
enum { NONE, ALONG, ACROSS }
var _down := false
var _from := Vector2i.ZERO
var _erase := false
var _way := NONE
var _before: Array = []
## The semitones heard under the finger, null for none.
var _sounding: Variant = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	melody = Melody.blank()
	custom_minimum_size = Vector2(NAMES_W + MIN_CELL * Melody.PAGE, MIN_CELL * MIN_ROWS)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


## The cells for the grid's size: square, as wide as the page lets them (up to MOST_CELL),
## as many rows as their height holds; the names and the table in the middle of the room.
func _measure() -> void:
	if size == _measured:
		return
	_measured = size
	var all := Melody.HIGHEST_ROW - Melody.LOWEST_ROW + 1
	_cell = clampf(floorf((size.x - NAMES_W) / Melody.PAGE), MIN_CELL, MOST_CELL)
	_cell = maxf(MIN_CELL, minf(_cell, floorf(size.y / MIN_ROWS)))
	rows = clampi(int(size.y / _cell), MIN_ROWS, all)
	_left = maxf(0.0, floorf((size.x - NAMES_W - _cell * Melody.PAGE) * 0.5))
	_top = maxf(0.0, floorf((size.y - _cell * rows) * 0.5))
	scroll_rows(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_measure()
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _down:
		release()


## The table of cells in the grid's room (the names left of it).
func table() -> Rect2:
	_measure()
	return Rect2(_left + NAMES_W, _top, _cell * Melody.PAGE, _cell * rows)


func show_melody(m: Dictionary, t := "main", p := 0) -> void:
	melody = m
	track = t
	page = p
	queue_redraw()


## Shows the rows of melody `m`'s notes: C4..C6 when they are all there, else from its lowest.
func show_rows_of(m: Dictionary) -> void:
	var lo := Melody.HIGHEST_ROW
	var hi := Melody.LOWEST_ROW
	for t: String in m.tracks:
		for n: Array in m.tracks[t]:
			lo = mini(lo, int(n[1]))
			hi = maxi(hi, int(n[1]))
	low = 0 if lo > hi or lo >= 0 and hi < rows else lo
	scroll_rows(0)


## Scrolls the rows shown `by` rows up (higher notes), none past the lowest and the highest.
func scroll_rows(by: int) -> void:
	low = clampi(low + by, Melody.LOWEST_ROW, Melody.HIGHEST_ROW - rows + 1)
	queue_redraw()


func pages() -> int:
	return int(ceil(float(melody.steps) / Melody.PAGE))


func _row_y(row: int) -> float:
	return _top + (rows - 1 - (row - low)) * _cell


func _draw() -> void:
	var font := UiStyle.font()
	var grid := table()
	draw_rect(grid, UiStyle.WELL)
	for row in range(low, low + rows):
		var y := _row_y(row)
		if posmod(row, 7) == 0:
			draw_rect(Rect2(grid.position.x, y, grid.size.x, _cell), OCTAVE)
		var name := tr(NAMES[posmod(row, 7)])
		if posmod(row, 7) == 0:
			name += str(4 + floori(row / 7.0))
		# Every other octave lighter, as the rows go up and down.
		var ink := UiStyle.INK if posmod(floori(row / 7.0), 2) == 1 else UiStyle.MUTED
		draw_string(font, Vector2(_left + 2, y + _cell * 0.5 + 4), name, HORIZONTAL_ALIGNMENT_LEFT, NAMES_W - 4, UiStyle.FONT_SIZE, ink)
		draw_line(Vector2(grid.position.x, y), Vector2(grid.end.x, y), LINE)
	_marks()
	var first := page * Melody.PAGE
	for i in Melody.PAGE + 1:
		var x := grid.position.x + i * _cell
		draw_line(Vector2(x, grid.position.y), Vector2(x, grid.end.y), BAR_LINE if (first + i) % 4 == 0 else LINE)
	# Past the melody's end the page is shaded.
	var past: int = melody.steps - first
	if past < Melody.PAGE:
		draw_rect(Rect2(grid.position.x + maxi(past, 0) * _cell, grid.position.y, (Melody.PAGE - maxi(past, 0)) * _cell,
			grid.size.y), Color(0, 0, 0, 0.45))
	if played >= first and played < first + Melody.PAGE:
		draw_rect(Rect2(grid.position.x + (played - first) * _cell, grid.position.y, _cell, grid.size.y), Color(1, 1, 1, 0.12))
	if track != "main":
		_notes(melody.tracks.get("main", []), UiStyle.ACCENT_DIM_SHADE, UiStyle.ACCENT_DIM_SHADE, UiStyle.MUTED)
	_notes(melody.tracks.get(track, []), UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)


## Draws `notes` on this page: the step it starts at in `head`, the steps it holds in `tail`,
## a sharp's or a flat's sign on its head in `ink`.
func _notes(notes: Array, head: Color, tail: Color, ink: Color) -> void:
	var first := page * Melody.PAGE
	var x0 := _left + NAMES_W
	for n: Array in notes:
		if n[1] < low or n[1] >= low + rows:
			continue
		for s in range(maxi(n[0], first), mini(n[0] + n[2], first + Melody.PAGE)):
			var r := Rect2(x0 + (s - first) * _cell + 1, _row_y(n[1]) + 1, _cell - 1, _cell - 1)
			if s != n[0]:
				r = r.grow_side(SIDE_LEFT, 1.0)
			draw_rect(r, head if s == n[0] else tail)
			if s == n[0] and Melody.sign_of(n) != 0:
				_sign(Melody.sign_of(n), r.position + ((r.size - Vector2(5, 7)) * 0.5).floor(), ink)


## The pixels of a sharp (`which` 1) or a flat (-1), 5 by 7, from `at`.
const SHARP := [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."]
const FLAT := ["#....", "#....", "###..", "#..#.", "#..#.", "#.#..", "##..."]


func _sign(which: int, at: Vector2, ink: Color) -> void:
	var rows_of: Array = SHARP if which > 0 else FLAT
	for y in rows_of.size():
		var line: String = rows_of[y]
		for x in line.length():
			if line[x] == "#":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), ink)


## A small amber wedge at the top (bottom) of the names: the track has notes on this page
## above (below) the rows shown.
func _marks() -> void:
	var first := page * Melody.PAGE
	var above := false
	var below := false
	for n: Array in melody.tracks.get(track, []):
		if n[0] >= first + Melody.PAGE or n[0] + n[2] <= first:
			continue
		above = above or n[1] >= low + rows
		below = below or n[1] < low
	var x := _left + NAMES_W - 9.0
	if above:
		for i in 3:
			draw_rect(Rect2(x + 3 - i, _top + 1 + i, 1 + 2 * i, 1), UiStyle.ACCENT)
	if below:
		var y := _top + _cell * rows - 2
		for i in 3:
			draw_rect(Rect2(x + 3 - i, y - i, 1 + 2 * i, 1), UiStyle.ACCENT)


func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		accept_event()
		scroll_rows(1 if b.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed and not table().has_point(b.position):
			# Outside the table (the names, the room round it): led up or down, the rows
			# follow the finger, wherever it goes then.
			accept_event()
			_scroll_y = b.position.y
			return
		if not b.pressed and _scroll_y >= 0.0:
			accept_event()
			_scroll_y = -1.0
			return
		if b.pressed:
			var c := cell_at(b.position, false)
			if c.x < 0:
				return
			accept_event()
			press(c.x, c.y)
		elif _down:
			accept_event()
			release()
	elif event is InputEventMouseMotion and _scroll_y >= 0.0:
		accept_event()
		drag_rows(event.position.y)
	elif event is InputEventMouseMotion and _down:
		accept_event()
		var c := cell_at(event.position, true)
		drag(c.x, c.y)


## The finger scrolling the rows at `y`: the rows move with it, a row for each cell it
## passed (down: the higher notes come in from the top).
func drag_rows(y: float) -> void:
	_measure()
	if _cell <= 0.0:
		return
	while y - _scroll_y >= _cell:
		scroll_rows(1)
		_scroll_y += _cell
	while _scroll_y - y >= _cell:
		scroll_rows(-1)
		_scroll_y -= _cell


## The cell (step, row) at `p`; (-1, -1) off the grid unless `clamp`, then the nearest of this page's.
func cell_at(p: Vector2, clamp: bool) -> Vector2i:
	var grid := table()
	if _cell <= 0.0:
		return Vector2i(-1, -1)
	var first := page * Melody.PAGE
	var last := mini(first + Melody.PAGE, int(melody.steps)) - 1
	var step := first + int(floorf((p.x - grid.position.x) / _cell))
	var row := low + rows - 1 - int(floorf((p.y - grid.position.y) / _cell))
	if clamp:
		return Vector2i(clampi(step, first, maxi(first, last)), clampi(row, low, low + rows - 1))
	if not grid.has_point(p) or step > last:
		return Vector2i(-1, -1)
	return Vector2i(step, row)


## A finger put on the cell of `step` and `row`.
func press(step: int, row: int) -> void:
	if not melody.tracks.has(track):
		melody.tracks[track] = []
	_down = true
	_from = Vector2i(step, row)
	var under := Melody.note_at(melody, track, step, row)
	_erase = not under.is_empty() and Melody.sign_of(under) == sign
	_way = NONE
	_before = (melody.tracks[track] as Array).duplicate(true)
	_apply(step, row)
	_sound(row)


## The finger led to the cell of `step` and `row`.
func drag(step: int, row: int) -> void:
	if not _down:
		return
	if _way == NONE:
		if step != _from.x:
			_way = ALONG
		elif row != _from.y:
			_way = ACROSS
		else:
			return
	_apply(step, row)
	_sound(_from.y if _way == ALONG else row)


## The finger lifted.
func release() -> void:
	_down = false
	_sound(null)
	changed.emit()


## The track as it was before the stroke, with the stroke from `_from` to the cell of
## `step` and `row` done to it.
func _apply(step: int, row: int) -> void:
	var notes: Array = _before.duplicate(true)
	melody.tracks[track] = notes
	match _way:
		NONE:
			var at := -1
			for i in notes.size():
				var n: Array = notes[i]
				if n[1] == _from.y and n[0] <= _from.x and _from.x < n[0] + n[2]:
					at = i
					break
			if at >= 0 and _erase:
				notes.remove_at(at)
			elif at >= 0:
				# A note of another sign: this one's sign instead.
				var n: Array = notes[at]
				notes[at] = Melody.make(n[0], n[1], n[2], sign, Melody.loud_of(n))
			else:
				notes.append(Melody.make(_from.x, _from.y, 1, sign))
		ALONG:
			var lo := mini(_from.x, step)
			var hi := maxi(_from.x, step)
			carve(notes, _from.y, lo, hi)
			if not _erase:
				notes.append(Melody.make(lo, _from.y, hi - lo + 1, sign))
		ACROSS:
			for r in range(mini(_from.y, row), maxi(_from.y, row) + 1):
				carve(notes, r, _from.x, _from.x)
				if not _erase:
					notes.append(Melody.make(_from.x, r, 1, sign))
	queue_redraw()


## Takes the steps `lo`..`hi` of row `row` out of `notes`: a note across them keeps its
## parts before and after (with its sign and loudness).
static func carve(notes: Array, row: int, lo: int, hi: int) -> void:
	for i in range(notes.size() - 1, -1, -1):
		var n: Array = notes[i]
		var end: int = n[0] + n[2] - 1
		if n[1] != row or end < lo or n[0] > hi:
			continue
		notes.remove_at(i)
		if n[0] < lo:
			notes.append(Melody.make(n[0], row, lo - n[0], Melody.sign_of(n), Melody.loud_of(n)))
		if end > hi:
			notes.append(Melody.make(hi + 1, row, end - hi, Melody.sign_of(n), Melody.loud_of(n)))


## The note of row `row` (with the stroke's sign) heard under the finger now; null: none.
func _sound(row: Variant) -> void:
	var semi: Variant = null if row == null or _erase else Melody.semi_of(row) + sign
	if semi == _sounding:
		return
	if _sounding != null:
		let_go.emit(_sounding)
	_sounding = semi
	if semi != null:
		held.emit(semi)

