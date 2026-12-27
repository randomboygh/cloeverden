extends MarginContainer
## The chosen thing's picture and name, a button that opens its card in «Книга знаний» (the user's pick, 2026-12-25): no
## frame round them, an arrow after the name, and «?» on the picture's corner till that card was opened once
## (BookMarks.visited). It stands in the panel under the bag's slots, the figure and the craft tab's cells. With nothing to
## open the words are a plain line. The owner puts the picture into `picture`, the name into `words` and calls `fit`.
## New itself, it is lit wherever it stands till pressed (NewsMarks «named/book»), as a row, having no frame, and with no
## dots on the way: it is there only while something is chosen.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## As tall as the buttons it stands in a line with.
const TALL := 30
## The picture's side, and the room between the parts.
const PICTURE := 24
const GAP := 6
## The least room for the words.
const LEAST := 40
## So many lines of words stand beside the panel's switches; more would make its window taller.
const LINES := 3

var picture := TextureRect.new()
var words := UiStyle.label()
## Opens the card; hidden with nothing to open.
var button: Button
## «?» and the arrow.
var _mark := TextureRect.new()
var _arrow := TextureRect.new()
## The words' room, no wider than what is seen of them (_wrap).
var _seen := MarginContainer.new()


## `tip` is what the button says, a tap on it does `action`.
func _init(tip: String, action: Callable) -> void:
	# At the left of the line it stands in, which gives it all the others leave.
	size_flags_horizontal = Control.SIZE_EXPAND
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size.y = TALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = TabRow.small_button("", action)
	button.tooltip_text = tip
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(button)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", GAP)
	add_child(line)
	picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seen.add_child(words)
	_arrow.texture = UiStyle.icon("next")
	_mark.texture = UiStyle.outlined(UiStyle.icon("ask"))
	picture.add_child(_mark)
	for part: Control in [picture, _seen, _arrow]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(part)
	for part: TextureRect in [picture, _arrow, _mark]:
		part.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for part: TextureRect in [_arrow, _mark]:
		part.modulate = UiStyle.ACCENT
	# All of it is the button's.
	for part: Control in [line, picture, _seen, words, _arrow, _mark]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lays it out in at most `room` UI pixels across: a button with something to open (`opens`), «?» on it while that is
## `unread`; in place of a picture «?» is where words alone lead to the book.
func fit(room: int, opens: bool, unread := false) -> void:
	button.visible = opens
	_arrow.visible = opens
	NewsMarks.watch(button, "named/book", "fill")
	picture.visible = picture.texture != null or opens
	_mark.visible = opens and unread
	_mark.position = Vector2(PICTURE - _mark.texture.get_width() + 3, -5) if picture.texture != null \
		else ((picture.custom_minimum_size - _mark.texture.get_size()) * 0.5).floor()
	if picture.visible:
		room -= PICTURE + GAP
	if opens:
		room -= GAP + _arrow.texture.get_width()
	_wrap(maxi(room, LEAST))


## Lays it out (fit) with the first of the texts `said` that takes no more than LINES lines, or with the last of them: from
## the fullest to the shortest.
func fit_first(said: Array[String], room: int, opens: bool, unread := false) -> void:
	for text in said:
		words.text = text
		fit(room, opens, unread)
		if words.get_line_count() <= LINES:
			return


## Makes the words as narrow as they can be in as few lines as `free` UI pixels give them, all of about one length; a line
## that is begun in the text itself is broken apart from the others. A label breaks a line where the space after a word does
## not fit any more: it is wider by that than what is seen of it, and what stands after it stands by what is seen.
func _wrap(free: int) -> void:
	var space := UiStyle.text_width(" ")
	var seen := 0.0
	# With that space past the room, or where the last line would take it for letters, within it.
	for wide: float in [free + space, free]:
		var asks := 0.0
		seen = 0.0
		for part in Lang.t(words.text).split("\n"):
			var rows := UiStyle.text_balanced(part, UiStyle.text_lines(part, wide)).split("\n")
			for i in rows.size():
				var w := UiStyle.text_width(rows[i])
				seen = maxf(seen, w)
				asks = maxf(asks, w + space if i < rows.size() - 1 else w)
		words.custom_minimum_size.x = minf(ceilf(asks), wide)
		if seen <= free:
			break
	_seen.add_theme_constant_override("margin_right", mini(int(ceilf(seen) - words.custom_minimum_size.x), 0))
	# As wide at once: a label tells its height by the width it has, and the window is measured by that before it is laid out.
	words.size.x = words.custom_minimum_size.x
	words.update_minimum_size()
