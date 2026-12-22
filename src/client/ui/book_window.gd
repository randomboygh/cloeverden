extends "res://src/client/ui/kit/window.gd"
## The window of a book (backlog 2г item 27, user's picks 3В 5А and 2026-12-17): opened from the bag (a blank
## book or a written one, `slot`), from a bookcase's list (BookshelfWindow, `cell` and the book's place `k`
## there) or as one of the sample books every bookcase shows (`sample`, Books.samples).
## Under a head with its title and the cross, two joined tabs (TabRow.tabs): «Обложка», shown first (its
## picture and who wrote the book), and «Текст». Whoever holds the book in the bag writes in it: their own
## part of the text (Books.parts_of) in a box of many lines under the others' parts, its letters counted, with
## «Место» (where they stand, X and Y as the map tells them), «Дата» (season, day, time, weather, air) and
## «Подпись» (their name) put in at the caret. The book's author (or anyone in a blank one) also names it,
## draws its cover in the painter (BookMapWindow, «Нарисовать обложку») and takes others' parts away (a
## cross at each). «Сохранить» writes the book through the server (Protocol.BOOK_WRITE), green once the bag
## holds it, amber at the next change. Anyone else reads it. A book on a bookcase is taken into the bag by
## «Забрать» (Protocol.BOOK_TAKE) by whoever may build there, who also makes it a guest book or not by a switch
## (Protocol.BOOK_GUEST, backlog 2о item 2). A guest book opens on «Текст»: anyone near writes their own part
## there as in the bag, saved through Protocol.BOOK_SIGN (green once the bookcase holds it); whoever may build
## there takes others' parts away (not the author's).
## `game` is the Main node; it stands in Hud.sign_window, or over the bookcase's list (its `closed` tells it).

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/picture.gd")
const Books := preload("res://src/shared/game/books.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Clock := preload("res://src/shared/game/clock.gd")
const PictureGrid := preload("res://src/client/ui/picture_grid.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const BookMapWindow := preload("res://src/client/ui/book_map_window.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const WORKS_WINDOW := "res://src/client/ui/editor/works_window.gd"
const Placed := preload("res://src/shared/game/placed.gd")

const WIDTH := Kit.WIDTH
const ROW_H := Kit.BUTTON_H
## The box of the text: its height at least, in UI px (it takes the window's height left).
const BODY_LEAST := 96
## What the cover page holds beside its picture (head, tabs, author, button, «Сохранить», gaps), in UI px.
const COVER_ROOM := 236.0
## The others' parts over the writer's own: their box's height at most, in UI px.
const OTHERS_MOST := 120

signal closed

var game
## The book's place: a slot of the bag (-1: on a bookcase), or a bookcase's cell and its place there.
var slot := -1
var cell := Vector3i.ZERO
var k := -1
## A sample book's place in Books.samples (-1: none).
var sample := -1
## The book as read when the window opened, or last saved (Books.read), and the book's item.
var book := {}
var item := ""
## The cover's dye ("" the book's own colours): the window is tinted in it (user 2026-12-17).
var cover := ""
var writes := false
## Whether the book stands on a bookcase as a guest book (Placed.sign_book): the player writes their part there.
var guest := false
## Set when the window closes to be opened anew (the book made a guest book or no more one).
var reopen := false
## Whether the player is the book's author (or the book is blank): names it, draws its cover, takes parts away.
var is_author := false
## The player's number, and the letters the others' parts leave the player's own.
var me := 0
var room := Books.BODY_MOST
## The others' parts the author took away, not yet saved (their writers' numbers).
var _drop: Array[int] = []
var _others: ScrollContainer = null
var _title: LineEdit
var _body: TextEdit
var _count: Label
var _save: Button
var _cross: Button
var _tabs: HBoxContainer
var _pages: Array[Control] = []
var _page := PictureGrid.new()
var _map: Control = null
## What «Сохранить» sent last ({} when nothing waits for the server).
var _sent := {}


## A book of the bag's slot `i`.
static func of_slot(g, i: int):
	var w = load("res://src/client/ui/book_window.gd").new(g)
	w.slot = i
	return w


## Book `place` of the bookcase at `at`.
static func on_shelf(g, at: Vector3i, place: int):
	var w = load("res://src/client/ui/book_window.gd").new(g)
	w.cell = at
	w.k = place
	return w


## Sample book `place` (Books.samples).
static func sample_book(g, place: int):
	var w = load("res://src/client/ui/book_window.gd").new(g)
	w.sample = place
	return w


func _init(g) -> void:
	game = g


## The book's stack now: the bag's slot, or a stack made of the bookcase's text (null when it is gone).
func stack():
	if sample >= 0:
		return [Books.written_item()] if sample < Books.samples().size() else null
	if slot >= 0:
		var inv = game.character.inventory
		return inv.slots[slot] if slot < inv.slots.size() else null
	var books: Array = game.placed.at(cell).get("books", [])
	return Inventory.stack(Books.written_item(), 1, 0, null, Inventory.NORMAL, books[k]) if k >= 0 and k < books.size() else null


func _ready() -> void:
	var s = stack()
	if s == null:
		close.call_deferred()
		return
	item = s[0]
	if sample >= 0:
		book = Books.samples()[sample].duplicate()
		book.title = Lang.t(book.title)
		book.body = Lang.t(book.body)
	else:
		book = Books.read(Inventory.text_of(s)) if Books.is_book(item) else Books.read("")
	cover = book.cover if Books.is_book(item) else Inventory.dye_of(s)
	me = game.link.my_id(0)
	guest = slot < 0 and sample < 0 and Placed.is_guest_book(game.placed.at(cell), k)
	writes = slot >= 0 and Books.any_book(item) or guest
	is_author = slot >= 0 and writes and (Books.is_blank(item) or book.by == me)
	full = true
	build("", 4, WIDTH)
	_tint()
	box.add_child(_head())
	_tabs = TabRow.tabs([["[book_cover]", "", show_tab.bind(0)], ["[book_text]", "", show_tab.bind(1)]], ROW_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_pages.append(_cover_page(_page_item()))
	_pages.append(_text_page())
	for p in _pages:
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(p)
	box.add_child(_bottom())
	show_tab(1 if guest else 0)
	_changed()
	if slot >= 0:
		game.character.state_changed.connect(_bag_changed)
	elif sample < 0:
		game.placed.added.connect(_shelf_changed)
	show_fitted()


## The window's panel and the cover's frame in the cover's colours.
func _tint() -> void:
	var colours := Books.cover_colours(_page_item(), cover)
	panel.add_theme_stylebox_override("panel", UiStyle.tinted_panel(colours[1]))
	_page.frame = colours[2]
	_page.queue_redraw()


## The head: the book's title in the middle (its item's name while it has none), the cross on the right.
func _head() -> HBoxContainer:
	var top := Kit.row(4)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(ROW_H, ROW_H)
	top.add_child(gap)
	var name := Kit.title(book.title if book.title != "" else Lang.t(Items.title(item)))
	name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name)
	_cross = TabRow.icon_button(UiStyle.icon("close"), "[close]", back)
	_cross.custom_minimum_size = Vector2(ROW_H, ROW_H)
	top.add_child(_cross)
	return top


## «Обложка»: who wrote the book over the cover's picture, both in the middle of the page; the author draws it
## («Нарисовать обложку», at the bottom).
func _cover_page(page_item: String) -> Control:
	var page := Kit.column(4)
	var palette := Picture.palette()
	page.add_child(_stretch())
	if book.author != "":
		var by := Kit.note(Lang.f("[book_by]", [book.author]))
		by.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(by)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.lines = false
	_page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.show_picture(Picture.size_of(page_item), _to_palette(page_item, book.picture, palette), palette)
	page.add_child(_page)
	if not is_author and book.picture == "":
		page.add_child(Kit.note("[book_no_cover]"))
	page.add_child(_stretch())
	if is_author:
		page.add_child(Kit.button("[book_draw_cover]", draw_map, 0.0, ROW_H))
	return page


## A gap that takes an even share of the height left (the cover stands in the middle).
static func _stretch() -> Control:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return gap


## «Текст»: the parts one after another, each signed when the book has more than one writer; writing, the
## others' parts in a box over the player's own (a cross at each for the author), the title over them all.
func _text_page() -> Control:
	var page := Kit.column(4)
	var parts := Books.parts_of(book)
	if not writes:
		var col := Kit.column(6)
		for p: Dictionary in parts:
			col.add_child(_part(p, parts.size() > 1 or p.by != book.by))
		if parts.is_empty():
			col.add_child(Kit.note("[book_is_empty]"))
		var scroll := Kit.scroll(col)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.add_child(scroll)
		return page
	if guest and not _may_take():
		var note := Kit.note("[book_guest_note]")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(note)
	if is_author:
		page.add_child(Kit.caption("[book_title]"))
		_title = Kit.field("[book_title_hint]", 0.0, Books.TITLE_MOST)
		_title.text = book.title
		_title.text_changed.connect(func(_t: String) -> void: _changed())
		page.add_child(_title)
	var own := ""
	var others := Kit.column(6)
	for p: Dictionary in parts:
		if p.by == me:
			own = p.text
			continue
		var part := _part(p, true)
		if is_author or guest and _may_take() and p.by != book.by:
			var cross := TabRow.icon_button(UiStyle.icon("close"), Lang.f("[book_remove_part]", [p.author]), drop_part.bind(p.by, part))
			part.get_child(part.get_child_count() - 1).add_child(cross)
		others.add_child(part)
		room -= p.text.length()
	room = maxi(room, 0)
	if others.get_child_count() > 0:
		_others = Kit.scroll(others)
		_others.custom_minimum_size.y = OTHERS_MOST
		page.add_child(_others)
		page.add_child(Kit.caption("[book_your_text]"))
	else:
		others.free()
	_body = TextEdit.new()
	_body.text = own
	_body.placeholder_text = Lang.t("[book_add_hint]" if _others != null else "[book_body_hint]")
	_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body.custom_minimum_size.y = BODY_LEAST
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_body.text_changed.connect(_changed)
	page.add_child(_body)
	_count = Kit.note("")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_child(_count)
	var puts := TabRow.split([["[book_my_place]", "", put_place], ["[book_date]", "", put_date], ["[book_sign]", "", put_sign]])
	for b: Button in puts.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = ROW_H
	page.add_child(puts)
	return page


## A part of the text `p` to read: its text, and its writer's name under it when `signed` (the row the
## author's cross goes into is the last child).
func _part(p: Dictionary, signed: bool) -> VBoxContainer:
	var col := Kit.column(0)
	var text := UiStyle.label(p.text, UiStyle.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.custom_minimum_size.x = WIDTH - 24
	col.add_child(text)
	var row := Kit.row(4)
	# Room for the signature under the text (a row with no cross was shorter than its line, and overlapped it).
	row.custom_minimum_size.y = ROW_H * 0.75
	if signed and p.author != "":
		var sign := Kit.note(Lang.f("[book_signature]", [p.author]))
		sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sign.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sign)
	col.add_child(row)
	return col


## Picture `text` of book item `page_item` as bytes of `palette` (PaintWindow.to_palette).
static func _to_palette(page_item: String, text: String, palette: PackedStringArray) -> PackedByteArray:
	var r := Picture.read(page_item, text)
	var out: PackedByteArray = r.points
	for i in out.size():
		var p := out[i]
		if p > 0:
			var d := palette.find(r.dyes[(p - 1) / 3])
			out[i] = 0 if d < 0 else 1 + d * 3 + (p - 1) % 3
	return out


func _bottom() -> Control:
	var col := Kit.column(4)
	var copies := sample < 0 and Books.is_book(item)
	if writes:
		_save = Kit.accent_button("[save]", save, 0.0, ROW_H)
		_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := Kit.row(8)
		if is_author:
			line.add_child(NewsMarks.watch(Kit.icon_button("device", "[works_device]", open_works, ROW_H), "works"))
		if copies:
			var copy_it := Kit.button("[book_copy]", copy_book, 0.0, ROW_H)
			copy_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(copy_it)
		line.add_child(_save)
		col.add_child(line)
	elif copies:
		col.add_child(Kit.button("[book_copy]", copy_book, 0.0, ROW_H))
	if slot < 0 and sample < 0 and _may_take():
		var row := Kit.row(8)
		var on := Kit.check("[book_guest]", guest, 0.0, ROW_H)
		on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		on.toggled.connect(set_guest)
		row.add_child(on)
		var take_it := Kit.button("[book_take]", take, 0.0, ROW_H)
		take_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(take_it)
		col.add_child(row)
	return col


## The switch «Гостевая книга»: the book on the bookcase made one or not; the window opens anew over the list
## when the bookcase says so (`_shelf_changed`).
func set_guest(on: bool) -> void:
	game.net.request(Protocol.BOOK_GUEST, [cell, k, on])


## Whether the player may take books off this bookcase (build where it stands).
func _may_take() -> bool:
	return game.land == null or game.land.may_build_on(cell)


## Shows tab `i` (0 «Обложка», 1 «Текст»), its tab lit.
func show_tab(i: int) -> void:
	for j in _pages.size():
		_pages[j].visible = j == i
		TabRow.light(_tabs.get_child(j), j == i)


## The cover's picture as large as the window leaves it (room kept for «Нарисовать обложку» in every book, so a
## cover is one size for writer and reader), a point a whole number of UI px; the others' parts
## a share of the height (the player's own text takes the rest).
func layout(screen: Vector2) -> void:
	var points := Vector2(_page.size_points)
	var room := Vector2(full_width(screen), full_size(screen).y - COVER_ROOM - ROW_H - 4.0)
	var side := floorf(minf(room.x, room.y) / maxf(points.x, points.y))
	_page.custom_minimum_size = points * maxf(side, 2.0)
	if _others != null:
		_others.custom_minimum_size.y = clampf(screen.y * 0.18, 48.0, OTHERS_MOST)


## The title and the player's own part as the book would keep them.
func _written() -> Dictionary:
	return {"title": Books.clean_title(_title.text) if _title != null else book.title, "body": Books.clean_body(_body.text, room)}


## The player's own part of the book's text as it stands ("" none).
func _own() -> String:
	for p: Dictionary in Books.parts_of(book):
		if p.by == me:
			return p.text
	return ""


## Whether what is written differs from the book's.
func changed() -> bool:
	if not writes:
		return false
	var w := _written()
	return w.title != book.title or w.body != _own() or not _drop.is_empty() or Books.is_blank(item)


## The text changed: the count told anew, «Сохранить» amber again.
func _changed() -> void:
	if _count == null:
		return
	var n := _body.text.length()
	_count.text = Lang.f("[book_letters]", [n, room])
	_count.add_theme_color_override("font_color", UiStyle.MUTED if n <= room else UiStyle.DANGER)
	UiStyle.succeed(_save, not changed())


## The author's cross at a part: writer `by`'s part taken away (hidden now, gone once saved).
func drop_part(by: int, part: Control) -> void:
	if by in _drop:
		return
	_drop.append(by)
	part.visible = false
	for p: Dictionary in Books.parts_of(book):
		if p.by == by:
			room += p.text.length()
	_changed()


## «Место»: where the player stands (X and Y as the map tells them) put into the text at the caret.
func put_place() -> void:
	var at: Vector3 = game.player.position
	_put(Lang.f("[book_place]", [floori(at.x / game.CELL), floori(at.z / game.CELL)]))


## «Дата»: the season, the day, the time, the weather and the air as the HUD tells them, put in at the caret.
func put_date() -> void:
	var clock = game.clock
	var minutes := int(clock.time_of_day * 24.0 * 60.0)
	var weather: Dictionary = Clock.WEATHERS[clock.weather]
	var sky: String = weather.name
	if clock.weather_icon() == "snow" and weather.icon != "snow":
		sky = "[snowfall]"
	_put(Lang.f("[book_date_text]", [Clock.SEASONS[clock.season], clock.day, minutes / 60, minutes % 60, sky,
		roundi(game.hud.air())]))


## «Подпись»: the player's name put in at the caret.
func put_sign() -> void:
	_put(Lang.f("[book_signature]", [Lang.t(game.link.player_name)]))


func _put(text: String) -> void:
	_body.insert_text_at_caret(text)
	_changed()


## «Нарисовать обложку»: the cover in the painter (BookMapWindow, its colour chosen there too) over this window,
## hidden meanwhile.
func draw_map() -> void:
	_map = BookMapWindow.new(game, _page_item(), book.picture, cover)
	_map.sent.connect(func(picture: String, dye: String) -> void: _send(picture, dye))
	_map.closed.connect(_map_closed)
	panel.visible = false
	add_child(_map)


## «Мои работы на устройстве» over this window: the books kept there (WorksWindow), one to write into this book
## (its title, the player's part, the cover, the dyes paid as for a cover drawn), or this one to keep.
func open_works() -> void:
	var works: Control = load(WORKS_WINDOW).new(game, "books", true)
	works.current = func() -> Dictionary: return {"cover": cover, "title": _title.text, "body": _body.text,
		"picture": book.picture}
	works.taken.connect(func(w: Dictionary) -> void:
		_title.text = w.title
		_body.text = w.body
		_changed()
		_send(w.picture, w.cover))
	works.closed.connect(func() -> void:
		panel.visible = true
		fit())
	panel.visible = false
	add_child(works)


func _map_closed() -> void:
	_map = null
	panel.visible = true
	_tint()
	var palette := Picture.palette()
	_page.show_picture(_page.size_points, _to_palette(_page_item(), book.picture, palette), palette)


func _page_item() -> String:
	return Items.get_item(Items.get_item(item).writes_to).id if Books.is_blank(item) else item


## «Сохранить»: the book written through the server with the cover it has.
func save() -> void:
	if not changed():
		UiStyle.succeed(_save, true)
		return
	_send(book.picture)


## Writes the title and the player's part as they stand, the cover `picture` of dye `dye` (null: the one it has)
## and the parts taken away, through
## the server; green once the bag holds them (`_bag_changed`).
func _send(picture: String, dye: Variant = null) -> void:
	if not dye is String:
		dye = cover
	var w := _written()
	_sent = {"title": w.title, "body": w.body, "picture": picture if is_author else book.picture, "cover": dye if is_author else cover}
	if guest:
		game.net.request(Protocol.BOOK_SIGN, [cell, k, _body.text.left(Books.BODY_MOST * 2), _drop.duplicate()])
		return
	game.net.request(Protocol.BOOK_WRITE, [slot, str(w.title).left(Books.TITLE_MOST * 4), _body.text.left(Books.BODY_MOST * 2),
		_sent.picture, _drop.duplicate(), _sent.cover])


## The bag (or the bookcase of a guest book) changed: when the book says what was sent, it is saved (a blank one
## is a book now).
func _bag_changed() -> void:
	var s = stack()
	if s == null or not Books.is_book(s[0]) or _sent.is_empty():
		return
	var now := Books.read(Inventory.text_of(s))
	var own := ""
	for p: Dictionary in Books.parts_of(now):
		if p.by == me:
			own = p.text
		elif p.by in _drop:
			return
	if now.title != _sent.title or own != _sent.body or Picture.clean(s[0], now.picture) != Picture.clean(s[0], _sent.picture) \
			or now.cover != _sent.cover:
		return
	_sent = {}
	_drop.clear()
	item = s[0]
	book = now
	cover = now.cover
	_tint()
	if _map != null:
		_map.kept(now.picture, now.cover)
	UiStyle.succeed(_save, not changed())


## A bookcase came anew: this one without the book shown (taken by someone), or with the book made a guest book
## or no more one, closes the window (opened anew, it is the book as it is now); a guest book saved is told.
func _shelf_changed(e: Dictionary) -> void:
	if e.get("cell") != cell:
		return
	if stack() == null:
		close()
	elif Placed.is_guest_book(e, k) != guest:
		reopen = true
		close()
	elif guest:
		_bag_changed()


## «Переписать»: a copy of the book as it is saved, onto a blank book of the bag (the original stays).
func copy_book() -> void:
	if slot >= 0:
		game.net.request(Protocol.BOOK_COPY, [slot])
	else:
		game.net.request(Protocol.BOOK_COPY_SHELF, [cell, k])


## «Забрать»: the book into the bag; the window closes.
func take() -> void:
	game.net.request(Protocol.BOOK_TAKE, [cell, k])
	close()


## True while the title or the text has the keys (the phone's keyboard is up).
func typing() -> bool:
	return _title != null and _title.has_focus() or _body != null and _body.has_focus() or _map != null and _map.typing()


func close() -> void:
	if _title != null:
		_title.release_focus()
	if _body != null:
		_body.release_focus()
	if game.character.state_changed.is_connected(_bag_changed):
		game.character.state_changed.disconnect(_bag_changed)
	if game.placed.added.is_connected(_shelf_changed):
		game.placed.added.disconnect(_shelf_changed)
	closed.emit()
	queue_free()


func back() -> void:
	if _map != null:
		_map.back()
		return
	close()


## Escape closes it even while a field has the keys.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE \
			and (typing() and _map == null):
		get_viewport().set_input_as_handled()
		back()
