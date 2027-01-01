extends "res://src/client/ui/things/paint_window.gd"
## A book's cover drawn (backlog 2г item 27, user's picks 3В and 2026-12-17): the canvas painter (PaintWindow)
## over the cover of the book's item (its `canvas.width` × `canvas.height`), opened from the book's window
## (BookWindow) by its author. Where a canvas has its frame's colours, the cover has «Обложка»: its own leather
## and each dye of the game (free, as a painting's frame is), the frame round the grid in its colour.
## «Сохранить» hands the picture and the cover's dye to the book's window, which writes the whole book through the
## server with them (Protocol.BOOK_WRITE: the dyes it paints with anew are paid then, as a canvas's are); the
## button turns green once the bag holds it (`kept`). The window stays; the cross goes back to the book.

const Books := preload("res://src/shared/game/people/books.gd")

## «Сохранить»: the picture and the cover's dye ("" its own colours) to write into the book.
signal sent(picture: String, cover: String)

## The cover's dye chosen ("" the book's own colours), and the one the book has.
var cover := ""
var was_cover := ""
## The covers to choose from: "" (its own) and every dye, in the palette's order.
var _covers: Array[String] = []
var _sent_cover := ""


func _init(g, book_item: String, picture: String, dye: String) -> void:
	game = g
	item = book_item
	was = picture
	cover = dye
	was_cover = dye
	takes_works = false


func _ready() -> void:
	super._ready()
	_covers.assign([""] + Array(_palette))
	_frames.clear()
	for c in _covers:
		_frames.append(Books.cover_colours(item, c)[1])
	frame = maxi(_covers.find(cover), 0)
	grid.frame = _frames[frame]
	grid.queue_redraw()
	var row := _frame_row()
	(row.get_child(0) as Label).text = "[book_cover]"
	var wrap := HFlowContainer.new()
	wrap.add_theme_constant_override("h_separation", SWATCH_GAP)
	wrap.add_theme_constant_override("v_separation", SWATCH_GAP)
	var caption := row.get_child(0)
	row.remove_child(caption)
	for b in row.get_children():
		row.remove_child(b)
		b.tooltip_text = Lang.t(Items.title(_covers[_frame_swatches.find(b)])) if _covers[_frame_swatches.find(b)] != "" \
			else Lang.t("[book_cover]")
		wrap.add_child(b)
	row.queue_free()
	_side.add_child(caption)
	_side.move_child(caption, _note.get_index())
	_side.add_child(wrap)
	_side.move_child(wrap, _note.get_index())


## A cover stands on no wall.
func has_room() -> bool:
	return false


## The writer always draws on their own book.
func may_paint() -> bool:
	return true


## The cover of colour `i` (its own, or a dye's): the frame round the grid shows it.
func set_frame(i: int) -> void:
	super.set_frame(i)
	cover = _covers[frame] if frame < _covers.size() else ""


## The picture as a book keeps it (a cover has no frame of its own: its dye is apart).
func picture_text() -> String:
	return Picture.write(_palette, grid.points, 0)


func changed() -> bool:
	return picture_text() != Picture.clean(item, was) or cover != was_cover


## «Сохранить»: the picture and the cover go to the book's window to be written (`sent`); the button turns green
## once the book in the bag holds them (`kept`).
func save() -> void:
	if not changed():
		UiStyle.succeed(_save, true)
		return
	_sent = picture_text()
	_sent_cover = cover
	sent.emit(_sent, cover)


## The book in the bag holds picture `text` and cover `dye` now (its copy came from the server): when they are
## the ones sent, they are saved.
func kept(text: String, dye: String) -> void:
	if _sent == "" or Picture.clean(item, text) != _sent or dye != _sent_cover:
		return
	was = text
	was_cover = dye
	_sent = ""
	if not changed():
		UiStyle.succeed(_save, true)
