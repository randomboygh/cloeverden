extends Control
## The melody editor's grid (MusicWindow): one page of Melody.PAGE steps across, Melody.ROWS
## notes down from row `low` (the high ones on top), the notes' names on the left (a C with
## its octave). A finger led up or down the names, or the mouse's wheel, scrolls the rows
## over Melody.LOWEST_ROW..HIGHEST_ROW; a mark at the top or the bottom of the names tells of
## notes of this page above or below the rows shown. A finger put
## on an empty cell writes: a tap puts a note one step long, led along the row it draws one
## note from the cell it began at to the finger, led up or down the column it puts a note of
## each row it crosses. A finger put on a note takes away the same way: a tap the whole
## note, led along the row or the column the cells it crosses. The note under the finger
## sounds while it is held (`held`, `let_go`: heard only here).
## The track being written is lit amber; the tune (track `main`) shows dim under another
## track, so a part is written against it. `played` is the step the playing melody is at,
## lit as a column (-1: none).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Melody := preload("res://src/shared/game/melody.gd")

## The notes' names, a row's key by its place in the octave.
const NAMES := ["[note_c]", "[note_d]", "[note_e]", "[note_f]", "[note_g]", "[note_a]", "[note_b]"]
## The room of the names on the left, in UI pixels.
const NAMES_W := 38
const LINE := Color(1, 1, 1, 0.06)
const BAR_LINE := Color(1, 1, 1, 0.16)
const OCTAVE := Color(1, 1, 1, 0.04)

signal changed
## A row's note is heard while a finger holds it (`held`), and let go.
signal held(row: int)
signal let_go(row: int)

var melody: Dictionary
var track := "main"
var page := 0
var played := -1
## The lowest row shown.
var low := 0
var _cell := 16.0
## A finger on the names scrolling the rows: where it last moved them (-1: none).
var _names_y := -1.0
## The stroke of the finger: the cell it began on, whether it takes away, its way (NONE
## yet, ALONG a row, ACROSS rows), the track's notes before it, the row heard.
enum { NONE, ALONG, ACROSS }
var _down := false
var _from := Vector2i.ZERO
var _erase := false
var _way := NONE
var _before: Array = []
var _sounding := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	melody = Melody.blank()


## Sizes the grid to `width` UI pixels across, its cells square up to `most_high` tall.
func fit(width: float, most_high: float) -> void:
	_cell = floorf(minf((width - NAMES_W) / Melody.PAGE, most_high / Melody.ROWS))
	custom_minimum_size = Vector2(NAMES_W + _cell * Melody.PAGE, _cell * Melody.ROWS)
	queue_redraw()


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
	low = 0 if lo > hi or lo >= 0 and hi < Melody.ROWS else lo
	scroll_rows(0)


## Scrolls the rows shown `by` rows up (higher notes), none past the lowest and the highest.
func scroll_rows(by: int) -> void:
	low = clampi(low + by, Melody.LOWEST_ROW, Melody.HIGHEST_ROW - Melody.ROWS + 1)
	queue_redraw()


func pages() -> int:
	return int(ceil(float(melody.steps) / Melody.PAGE))


func _row_y(row: int) -> float:
	return (Melody.ROWS - 1 - (row - low)) * _cell


func _draw() -> void:
	var font := UiStyle.font()
	var grid := Rect2(NAMES_W, 0, _cell * Melody.PAGE, _cell * Melody.ROWS)
	draw_rect(grid, UiStyle.WELL)
	for row in range(low, low + Melody.ROWS):
		var y := _row_y(row)
		if posmod(row, 7) == 0:
			draw_rect(Rect2(NAMES_W, y, grid.size.x, _cell), OCTAVE)
		var name := tr(NAMES[posmod(row, 7)])
		if posmod(row, 7) == 0:
			name += str(4 + floori(row / 7.0))
		# Every other octave lighter, as the rows go up and down.
		var ink := UiStyle.INK if posmod(floori(row / 7.0), 2) == 1 else UiStyle.MUTED
		draw_string(font, Vector2(2, y + _cell * 0.5 + 4), name, HORIZONTAL_ALIGNMENT_LEFT, NAMES_W - 4, UiStyle.FONT_SIZE, ink)
		draw_line(Vector2(NAMES_W, y), Vector2(grid.end.x, y), LINE)
	_marks()
	var first := page * Melody.PAGE
	for i in Melody.PAGE + 1:
		var x := NAMES_W + i * _cell
		draw_line(Vector2(x, 0), Vector2(x, grid.size.y), BAR_LINE if (first + i) % 4 == 0 else LINE)
	# Past the melody's end the page is shaded.
	var past: int = melody.steps - first
	if past < Melody.PAGE:
		draw_rect(Rect2(NAMES_W + maxi(past, 0) * _cell, 0, (Melody.PAGE - maxi(past, 0)) * _cell, grid.size.y), Color(0, 0, 0, 0.45))
	if played >= first and played < first + Melody.PAGE:
		draw_rect(Rect2(NAMES_W + (played - first) * _cell, 0, _cell, grid.size.y), Color(1, 1, 1, 0.12))
	if track != "main":
		_notes(melody.tracks.get("main", []), UiStyle.ACCENT_DIM_SHADE, UiStyle.ACCENT_DIM_SHADE)
	_notes(melody.tracks.get(track, []), UiStyle.ACCENT, UiStyle.ACCENT_DARK)


## Draws `notes` on this page: the step it starts at in `head`, the steps it holds in `tail`.
func _notes(notes: Array, head: Color, tail: Color) -> void:
	var first := page * Melody.PAGE
	for n: Array in notes:
		if n[1] < low or n[1] >= low + Melody.ROWS:
			continue
		for s in range(maxi(n[0], first), mini(n[0] + n[2], first + Melody.PAGE)):
			var r := Rect2(NAMES_W + (s - first) * _cell + 1, _row_y(n[1]) + 1, _cell - 1, _cell - 1)
			if s != n[0]:
				r = r.grow_side(SIDE_LEFT, 1.0)
			draw_rect(r, head if s == n[0] else tail)


## A small amber wedge at the top (bottom) of the names: the track has notes on this page
## above (below) the rows shown.
func _marks() -> void:
	var first := page * Melody.PAGE
	var above := false
	var below := false
	for n: Array in melody.tracks.get(track, []):
		if n[0] >= first + Melody.PAGE or n[0] + n[2] <= first:
			continue
		above = above or n[1] >= low + Melody.ROWS
		below = below or n[1] < low
	var x := NAMES_W - 9.0
	if above:
		for i in 3:
			draw_rect(Rect2(x + 3 - i, 1 + i, 1 + 2 * i, 1), UiStyle.ACCENT)
	if below:
		var y := _cell * Melody.ROWS - 2
		for i in 3:
			draw_rect(Rect2(x + 3 - i, y - i, 1 + 2 * i, 1), UiStyle.ACCENT)


func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		accept_event()
		scroll_rows(1 if b.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed and b.position.x < NAMES_W:
			# The names: led up or down, the rows follow the finger.
			accept_event()
			_names_y = b.position.y
			return
		if not b.pressed and _names_y >= 0.0:
			accept_event()
			_names_y = -1.0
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
	elif event is InputEventMouseMotion and _names_y >= 0.0:
		accept_event()
		names_drag(event.position.y)
	elif event is InputEventMouseMotion and _down:
		accept_event()
		var c := cell_at(event.position, true)
		drag(c.x, c.y)


## The finger on the names at `y`: the rows move with it, a row for each cell it passed
## (down: the higher notes come in from the top).
func names_drag(y: float) -> void:
	if _cell <= 0.0:
		return
	while y - _names_y >= _cell:
		scroll_rows(1)
		_names_y += _cell
	while _names_y - y >= _cell:
		scroll_rows(-1)
		_names_y -= _cell


## The cell (step, row) at `p`; (-1, -1) off the grid unless `clamp`, then the nearest of this page's.
func cell_at(p: Vector2, clamp: bool) -> Vector2i:
	if _cell <= 0.0:
		return Vector2i(-1, -1)
	var first := page * Melody.PAGE
	var last := mini(first + Melody.PAGE, int(melody.steps)) - 1
	var step := first + int(floorf((p.x - NAMES_W) / _cell))
	var row := low + Melody.ROWS - 1 - int(floorf(p.y / _cell))
	if clamp:
		return Vector2i(clampi(step, first, maxi(first, last)), clampi(row, low, low + Melody.ROWS - 1))
	if p.x < NAMES_W or step > last or row < low or row >= low + Melody.ROWS:
		return Vector2i(-1, -1)
	return Vector2i(step, row)


## A finger put on the cell of `step` and `row`.
func press(step: int, row: int) -> void:
	if not melody.tracks.has(track):
		melody.tracks[track] = []
	_down = true
	_from = Vector2i(step, row)
	_erase = not Melody.note_at(melody, track, step, row).is_empty()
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
	_sound(-1)
	changed.emit()


## The track as it was before the stroke, with the stroke from `_from` to the cell of
## `step` and `row` done to it.
func _apply(step: int, row: int) -> void:
	var notes: Array = _before.duplicate(true)
	melody.tracks[track] = notes
	match _way:
		NONE:
			if _erase:
				for n: Array in notes:
					if n[1] == _from.y and n[0] <= _from.x and _from.x < n[0] + n[2]:
						notes.erase(n)
						break
			else:
				notes.append([_from.x, _from.y, 1])
		ALONG:
			var lo := mini(_from.x, step)
			var hi := maxi(_from.x, step)
			carve(notes, _from.y, lo, hi)
			if not _erase:
				notes.append([lo, _from.y, hi - lo + 1])
		ACROSS:
			for r in range(mini(_from.y, row), maxi(_from.y, row) + 1):
				carve(notes, r, _from.x, _from.x)
				if not _erase:
					notes.append([_from.x, r, 1])
	queue_redraw()


## Takes the steps `lo`..`hi` of row `row` out of `notes`: a note across them keeps its
## parts before and after.
static func carve(notes: Array, row: int, lo: int, hi: int) -> void:
	for i in range(notes.size() - 1, -1, -1):
		var n: Array = notes[i]
		var end: int = n[0] + n[2] - 1
		if n[1] != row or end < lo or n[0] > hi:
			continue
		notes.remove_at(i)
		if n[0] < lo:
			notes.append([n[0], row, lo - n[0]])
		if end > hi:
			notes.append([hi + 1, row, end - hi])


## The row heard under the finger now (-1: none).
func _sound(row: int) -> void:
	if row == _sounding:
		return
	if _sounding >= 0:
		let_go.emit(_sounding)
	_sounding = row
	if row >= 0 and not _erase:
		held.emit(row)
	elif row >= 0:
		_sounding = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _down:
		release()
