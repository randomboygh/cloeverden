extends Control
## The melody editor's grid (MusicWindow): one page of Melody.PAGE steps across, the
## Melody.ROWS notes down (the high ones on top), the notes' names on the left. A tap on an
## empty cell puts a note one step long, a tap on a note takes it away; in `holding` a tap
## right of a note in its row draws it out to that step, a tap on a held note cuts it there.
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

var melody: Dictionary
var track := "main"
var page := 0
var holding := false
var played := -1
var _cell := 16.0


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


func pages() -> int:
	return int(ceil(float(melody.steps) / Melody.PAGE))


func _row_y(row: int) -> float:
	return (Melody.ROWS - 1 - row) * _cell


func _draw() -> void:
	var font := UiStyle.font()
	var grid := Rect2(NAMES_W, 0, _cell * Melody.PAGE, _cell * Melody.ROWS)
	draw_rect(grid, UiStyle.WELL)
	for row in Melody.ROWS:
		var y := _row_y(row)
		if row % 7 == 0:
			draw_rect(Rect2(NAMES_W, y, grid.size.x, _cell), OCTAVE)
		var name := tr(NAMES[row % 7])
		var ink := UiStyle.INK if row >= 7 else UiStyle.MUTED
		draw_string(font, Vector2(2, y + _cell * 0.5 + 4), name, HORIZONTAL_ALIGNMENT_LEFT, NAMES_W - 4, UiStyle.FONT_SIZE, ink)
		draw_line(Vector2(NAMES_W, y), Vector2(grid.end.x, y), LINE)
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
		for s in range(maxi(n[0], first), mini(n[0] + n[2], first + Melody.PAGE)):
			var r := Rect2(NAMES_W + (s - first) * _cell + 1, _row_y(n[1]) + 1, _cell - 1, _cell - 1)
			if s != n[0]:
				r = r.grow_side(SIDE_LEFT, 1.0)
			draw_rect(r, head if s == n[0] else tail)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = event.position
	if p.x < NAMES_W or _cell <= 0.0:
		return
	var step := page * Melody.PAGE + int((p.x - NAMES_W) / _cell)
	var row := Melody.ROWS - 1 - int(p.y / _cell)
	if step >= melody.steps or row < 0 or row >= Melody.ROWS:
		return
	accept_event()
	tap(step, row)


## What a tap on the cell of `step` and `row` does to the track written.
func tap(step: int, row: int) -> void:
	if not melody.tracks.has(track):
		melody.tracks[track] = []
	var notes: Array = melody.tracks[track]
	var on := Melody.note_at(melody, track, step, row)
	if holding:
		if not on.is_empty():
			on[2] = step - on[0] + 1
		else:
			var before: Array = []
			for n: Array in notes:
				if n[1] == row and n[0] < step and (before.is_empty() or n[0] > before[0]):
					before = n
			if before.is_empty():
				notes.append([step, row, 1])
			else:
				# Drawn out up to the step, no further than the next note in the row.
				var stop := step + 1
				for n: Array in notes:
					if n[1] == row and n[0] > before[0] and n[0] <= step:
						stop = mini(stop, n[0])
				before[2] = stop - before[0]
	elif on.is_empty():
		notes.append([step, row, 1])
	else:
		notes.erase(on)
	queue_redraw()
	changed.emit()
