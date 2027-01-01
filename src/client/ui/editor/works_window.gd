extends "res://src/client/ui/kit/window.gd"
## The player's works kept on the device (Works), at the size of every editor's window (KitWindow.full).
##
## In the main menu (page «Редакторы») it is the way into the painter and the books: the canvases to begin on and
## the works made (`Works.PICTURES`: three joined tabs, paintings, rugs, banners; `Works.BOOKS`: covers, the first
## tile a new book). A tap picks a tile, a second one opens it, as «Открыть» does (PaintDesk, BookDesk over this
## window); the bin asks a second tap, the copy makes another of it.
##
## In a world (`taking`) the painter, the music window and the book's window open it over themselves: «Взять» gives
## the work picked to the window that asked (`taken`), «Сохранить сюда» keeps the one open there (`current`). Only
## what fits is listed: pictures as many points across and down as the canvas (`fits`). Melodies are rows.
##
## The tiles' pictures are drawn a few a frame (DRAWN).

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const PaintingModel := preload("res://src/client/view/models/painting_model.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Works := preload("res://src/client/ui/editor/works.gd")
const PAINT_DESK := "res://src/client/ui/editor/paint_desk.gd"
const BOOK_DESK := "res://src/client/ui/editor/book_desk.gd"

const ROW_H := Kit.BUTTON_H
## A tile at its narrowest (four across upright: as many as fit stand in a row and fill it), the room between two,
## inside its frame, and a caption's height, in UI px.
const TILE := Vector2(76, 76)
## A book's tile: three across upright, its title under the cover in two lines at most.
const BOOK_TILE := Vector2(100, 100)
const TILE_GAP := 5
const TILE_PAD := 5
const CAPTION := 12
const BOOK_CAPTION := 26
## The blank canvases of a list are drawn alike, so many UI px a point at most (their sizes beside each other), fewer
## where the largest would not go into its tile; a work is as large as its tile lets.
const BLANK_SCALE := 2.0
## The tiles' pictures drawn a frame.
const DRAWN := 3
## The pole of a banner in its tile, the linen's edge of a rug with no fringe.
const POLE := Color("#6b4a2c")
## The kinds of canvases: the tab, its strip over the blank ones, its picture there.
const GROUPS := [["painting", "[works_paintings]", "[works_new_painting]"], ["rug", "[works_rugs]", "[works_new_rug]"],
	["banner", "[works_banners]", "[works_new_banner]"]]
## The title in the main menu; in a world it is «Мои работы».
const TITLES := {Works.PICTURES: "[works_pictures]", Works.BOOKS: "[editors_books]"}

signal closed
## In a world: the work to take into the window that asked.
signal taken(work: Dictionary)

var game
var kind := ""
## Opened by a window of the game's world, not by the main menu.
var taking := false
## Pictures of this many points only (`taking`; ZERO: any).
var fits := Vector2i.ZERO
## The work open in the window that asked, to keep here (`taking`): a Callable giving it, {} for none.
var current := Callable()
## The place in Works of the work picked, -1 for none.
var picked := -1
## The kind of canvases shown (GROUPS).
var group := "painting"
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _bottom_row: HBoxContainer
var _bin: Button
var _double: Button
var _go: Button
var _said: Label
var _tiles := {}
var _to_draw: Array = []
## How many tiles stand in a row and how large one is (`_fit_tiles`).
var _across := 1
var _tile_size := TILE
var _ask := TwoTap.new(3.0)


func _init(g, what: String, from_world := false) -> void:
	game = g
	kind = what
	taking = from_world


func _ready() -> void:
	# Over the main menu's landscape or the shade of the window that asked: none of its own, nothing darkens twice.
	backdrop = Color(0, 0, 0, 0)
	full = true
	build("", 4)
	box.add_child(make_head("[works_mine]" if taking else TITLES[kind], back))
	if kind == Works.PICTURES and not taking:
		var parts := []
		for g: Array in GROUPS:
			parts.append([g[1], "", show_group.bind(g[0])])
		_tabs = TabRow.tabs(parts, ROW_H)
		for b: Button in _tabs.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(_tabs)
	_fit_tiles(Kit.WIDTH)
	_list = Kit.column(TILE_GAP)
	_scroll = Kit.scroll(_list)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_scroll)
	_said = Kit.note("")
	_said.visible = false
	box.add_child(_said)
	box.add_child(_bottom())
	show_group(group)
	show_fitted()


## The bin and the copy on the left, the main button on the right of them (Kit's rule).
func _bottom() -> HBoxContainer:
	_bottom_row = Kit.row(4)
	_bin = _ask.guard(Kit.icon_button("trash", "[works_delete]", Callable(), ROW_H), delete)
	_bottom_row.add_child(_bin)
	if taking:
		var keep := Kit.button("[works_keep]", keep_current)
		keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bottom_row.add_child(keep)
	else:
		_double = Kit.icon_button("copy", "[works_double]", double, ROW_H)
		_bottom_row.add_child(_double)
	_go = Kit.accent_button("[works_take]" if taking else "[works_open]", open_picked)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_row.add_child(_go)
	return _bottom_row


## Shows the works of the canvases of group `g` (GROUPS), its tab lit; the other kinds have one list.
func show_group(g: String) -> void:
	group = g
	if _tabs != null:
		for i in GROUPS.size():
			TabRow.light(_tabs.get_child(i), GROUPS[i][0] == g)
	_scroll.scroll_vertical = 0
	fill()


## The list anew, the work picked kept picked while it is there; what was told of the one before is gone.
func fill() -> void:
	say("")
	Kit.clear(_list)
	_tiles.clear()
	_to_draw.clear()
	if kind == Works.BOOKS and Books.written_item() == "":
		# The main menu has the mods of the world last played: with the books' off there is no book to write in.
		_list.add_child(Kit.note("[works_books_off]"))
		pick(-1)
		return
	var works := Works.list(kind)
	var shown: Array[int] = []
	for i in range(works.size() - 1, -1, -1):
		if _shows(works[i]):
			shown.append(i)
	if kind == Works.PICTURES and not taking:
		_blanks()
		_list.add_child(Kit.section("favourite", "", "[works_mine]"))
	if kind == Works.MELODIES:
		for i in shown:
			_list.add_child(_row(i, works[i]))
	else:
		var grid := _grid()
		if kind == Works.BOOKS and not taking:
			var fresh := _tile("[works_new_book]", _begin_book)
			_picture(fresh).texture = UiStyle.icon("plus")
			grid.add_child(fresh)
		for i in shown:
			grid.add_child(_work_tile(i, works[i]))
		if grid.get_child_count() > 0:
			_fill_row(grid)
			_list.add_child(grid)
		else:
			grid.free()
	if shown.is_empty() and (kind != Works.BOOKS or taking):
		_list.add_child(Kit.note("[works_none_world]" if taking else "[works_none]"))
	pick(picked if _tiles.has(picked) else -1)


## Whether work `w` belongs in the list shown.
func _shows(w: Dictionary) -> bool:
	if kind != Works.PICTURES:
		return true
	var item := str(w.get("item", ""))
	if not Items.has(item) or not Picture.is_canvas(item):
		return false
	return Picture.size_of(item) == fits if fits != Vector2i.ZERO else group_of(item) == group


## The group (GROUPS) canvas `item` is of: "painting", "rug", "banner"; "book" for a book's cover.
static func group_of(item: String) -> String:
	if Books.any_book(item):
		return "book"
	if Items.get_item(item).get("banner", false):
		return "banner"
	return "rug" if Picture.is_rug(item) else "painting"


# --- The tiles ----------------------------------------------------------------

## The tiles of a list `wide` across (its bar's room in it): as many in a row as fit, and together as wide as it.
## Whether they are of another size than before.
func _fit_tiles(wide: float) -> bool:
	var least := BOOK_TILE if kind == Works.BOOKS else TILE
	var room := wide - Kit.BAR_ROOM
	var was := _tile_size
	_across = maxi(1, int((room + TILE_GAP) / (least.x + TILE_GAP)))
	_tile_size = Vector2(maxf(least.x, floorf((room - (_across - 1) * TILE_GAP) / _across)), least.y)
	return _tile_size != was


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = _across
	g.add_theme_constant_override("h_separation", TILE_GAP)
	g.add_theme_constant_override("v_separation", TILE_GAP)
	return g


## Empty places up to the end of a first row not full, or its tiles would share the whole width.
func _fill_row(grid: GridContainer) -> void:
	for i in range(grid.get_child_count(), _across):
		var none := Control.new()
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(none)


## The blank canvases of the group shown, each under its size: a tap begins a picture on one.
func _blanks() -> void:
	for g: Array in GROUPS:
		if g[0] == group:
			_list.add_child(Kit.section("plus", "", g[2]))
	var grid := _grid()
	var items := Works.canvases().filter(func(c: String) -> bool: return group_of(c) == group)
	var most := BLANK_SCALE
	for item: String in items:
		most = minf(most, _scale_of(Picture.size_of(item) + Vector2i(2, 2), _room(true)))
	for item: String in items:
		var size := Picture.size_of(item)
		var b := _tile("%d×%d" % [size.x, size.y], begin.bind(item))
		b.tooltip_text = Lang.t(Items.title(item))
		grid.add_child(b)
		_to_draw.append([b, item, "", "", most])
	_fill_row(grid)
	_list.add_child(grid)


## A tile: a button with a picture in its middle and, under it, `text`.
func _tile(text: String, action: Callable) -> Button:
	var b := Kit.button("", action)
	b.custom_minimum_size = _tile_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := Kit.column(0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, TILE_PAD)
	b.add_child(col)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	b.set_meta("picture", pic)
	if text != "":
		var l := UiStyle.label(text)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.custom_minimum_size.y = _caption()
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if kind == Works.BOOKS:
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.max_lines_visible = 2
		col.add_child(l)
		b.set_meta("ink", l)
	return b


## The room a tile has for its picture, over its caption (`named`) or with none.
func _room(named: bool) -> Vector2:
	return _tile_size - Vector2.ONE * 2 * TILE_PAD - Vector2(0, _caption() if named else 0)


## How many UI px a point picture `points` large takes in `room`: whole ones, a part of one only for a picture larger
## than its room even so.
static func _scale_of(points: Vector2i, room: Vector2) -> float:
	var k := minf(room.x / points.x, room.y / points.y)
	return floorf(k) if k >= 1.0 else k


func _caption() -> int:
	return BOOK_CAPTION if kind == Works.BOOKS else CAPTION


static func _picture(tile: Button) -> TextureRect:
	return tile.get_meta("picture")


func _work_tile(i: int, w: Dictionary) -> Button:
	var b: Button
	if kind == Works.BOOKS:
		b = _tile(w.title if w.title != "" else "[works_untitled]", tapped.bind(i))
		b.tooltip_text = w.title
		if w.title != "":
			(b.get_meta("ink") as Label).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_to_draw.append([b, Books.written_item(), w.picture, w.cover, 0])
	else:
		b = _tile("", tapped.bind(i))
		b.tooltip_text = Lang.t(Items.title(w.item))
		_to_draw.append([b, w.item, w.text, "", 0])
	_tiles[i] = b
	return b


## A melody's row: its name and how long it is.
func _row(i: int, m: Dictionary) -> Button:
	var b := Kit.button(m.title if m.title != "" else "[melody_untitled]", tapped.bind(i))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	var time := UiStyle.label(_time(Melody.seconds(m)), UiStyle.MUTED)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time.set_anchors_preset(Control.PRESET_FULL_RECT)
	time.offset_right = -10
	time.offset_bottom = -2
	b.add_child(time)
	b.set_meta("ink", time)
	b.set_meta("muted", true)
	_tiles[i] = b
	return b


static func _time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _process(_delta: float) -> void:
	for i in mini(DRAWN, _to_draw.size()):
		var t: Array = _to_draw.pop_front()
		if not is_instance_valid(t[0]):
			continue
		var img := picture_of(t[1], t[2], t[3])
		var tile: Button = t[0]
		var k := float(t[4])
		if k <= 0.0:
			k = _scale_of(img.get_size(), _room(tile.has_meta("ink")))
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_NEAREST)
		_picture(tile).texture = ImageTexture.create_from_image(img)


## The picture `text` of canvas `item` as it looks in the world, a pixel a point: a painting in its frame, a rug
## with its fringe, a banner by its pole, a book's cover in the leather of dye `cover`.
static func picture_of(item: String, text: String, cover := "") -> Image:
	var r := Picture.read(item, text)
	var size: Vector2i = r.size
	var what := group_of(item)
	var edge := 3 if what == "book" else 1
	var img := Image.create(size.x + 2 * edge, size.y + 2 * edge, false, Image.FORMAT_RGBA8)
	match what:
		"painting":
			img.fill(Picture.frame_colour(item, r.frame))
		"book":
			var colours := Books.cover_colours(item, cover)
			img.fill(colours[1])
			img.fill_rect(Rect2i(2, 2, size.x + 2, size.y + 2), colours[2])
		"rug":
			for y in range(1, size.y + 1, 2):
				img.set_pixel(0, y, Picture.fringe_of(item))
				img.set_pixel(size.x + 1, y, Picture.fringe_of(item))
		"banner":
			img.fill_rect(Rect2i(0, 0, 1, size.y + 2), POLE)
	var colours := {}
	var points: PackedByteArray = r.points
	for i in points.size():
		var p := points[i]
		if not colours.has(p):
			colours[p] = Picture.colour_of(p, r.dyes, PaintingModel.BARE)
		img.set_pixel(edge + i % size.x, edge + i / size.x, colours[p])
	return img


# --- What the taps do -----------------------------------------------------------

## A tap on work `i`: picks it; on the one picked, opens (or takes) it.
func tapped(i: int) -> void:
	if picked == i:
		open_picked()
	else:
		pick(i)


## Picks work `i` (-1 none): its tile lit, the buttons under the list for it.
func pick(i: int) -> void:
	picked = i
	for k: int in _tiles:
		var b: Button = _tiles[k]
		if k == i:
			UiStyle.accent(b)
		else:
			UiStyle.plain(b)
		if b.has_meta("ink"):
			(b.get_meta("ink") as Label).add_theme_color_override("font_color",
				UiStyle.DARK_INK if k == i else (UiStyle.MUTED if b.has_meta("muted") else UiStyle.INK))
	_ask.disarm()
	for b: Button in [_bin, _double, _go]:
		if b != null:
			b.disabled = i < 0


## «Открыть» (a second tap on the work picked), or «Взять» in a world.
func open_picked() -> void:
	var works := Works.list(kind)
	if picked < 0 or picked >= works.size():
		return
	var w: Dictionary = works[picked]
	if taking:
		taken.emit(w)
		close()
	elif kind == Works.BOOKS:
		_over(load(BOOK_DESK).new(game, w), picked)
	else:
		_over(load(PAINT_DESK).new(game, w.item, w.text), picked)


## A new picture on bare canvas `item`.
func begin(item: String) -> void:
	_over(load(PAINT_DESK).new(game, item, Picture.clean(item, ";")), -1)


func _begin_book() -> void:
	_over(load(BOOK_DESK).new(game, {"cover": "", "title": "", "body": "", "picture": ""}), -1)


## Opens `desk` (PaintDesk, BookDesk) over this window, hidden meanwhile; what it keeps goes into place `at` of the
## works (-1: a new one, that place after).
func _over(desk: Control, at: int) -> void:
	var place := [at]
	desk.kept.connect(func(work: Dictionary) -> void:
		var i := Works.put(kind, place[0] if place[0] >= 0 else Works.list(kind).size(), work)
		if i >= 0:
			place[0] = i
		desk.answer(i >= 0))
	desk.closed.connect(func() -> void:
		visible = true
		picked = place[0]
		fill()
		fit())
	visible = false
	get_parent().add_child(desk)


## The bin's second tap: the work picked is gone.
func delete() -> void:
	Works.remove(kind, picked)
	picked = -1
	fill()


## Another of the work picked, picked itself.
func double() -> void:
	var works := Works.list(kind)
	if picked < 0 or picked >= works.size():
		return
	_keep_new(works[picked])


## «Сохранить сюда»: the work open in the window that asked.
func keep_current() -> void:
	var w: Dictionary = current.call() if current.is_valid() else {}
	if Works.bare(kind, w):
		say("[works_nothing]")
		return
	_keep_new(w)


func _keep_new(work: Dictionary) -> void:
	var i := Works.put(kind, Works.list(kind).size(), work)
	if i < 0:
		var full_list: bool = Works.list(kind).size() >= int(Works.MOST[kind])
		say(Lang.line("[works_full]", [Works.MOST[kind]]) if full_list else "[works_no_room]")
		return
	picked = i
	fill()
	say("[works_kept]")


## Tells under the list what happened.
func say(text: String) -> void:
	_said.text = text
	_said.visible = text != ""


func layout(screen: Vector2) -> void:
	_scroll.custom_minimum_size = Vector2(full_width(screen), 80.0)
	if _fit_tiles(full_width(screen)):
		fill()


func close() -> void:
	closed.emit()
	queue_free()


func back() -> void:
	close()


## No field to type in: the game's keys are its own (Hud.typing).
func typing() -> bool:
	return false
