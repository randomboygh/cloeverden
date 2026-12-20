extends "res://src/client/ui/kit/window.gd"
## The window a tap on a bookcase opens (backlog 2г item 27, user's picks 1А 5А): the books standing on it
## (Placed.shelve), a row each with its cover, its title and who wrote it; a tap on one opens it to read
## (BookWindow, over this window; a guest book, backlog 2о item 2, is marked so and written in there by anyone);
## under them the sample books every bookcase shows (Books.samples, read only).
## Whoever may build where it stands sees under them, after a section strip,
## the written books in their bag: a tap sets one on the bookcase (Protocol.BOOK_SHELVE) while it has room.
## The list follows the bookcase as it comes anew (another's book set there or taken). «Закрыть» or Escape closes
## it. `game` is the Main node; it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Books := preload("res://src/shared/game/books.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const BookWindow := preload("res://src/client/ui/book_window.gd")

const WIDTH := Kit.WIDTH
const ROW_H := Kit.BUTTON_H
## The list's height at most, in UI px.
const LIST_MOST := 300

signal closed

var game
## The bookcase's north-west cell and item.
var cell: Vector3i
var item: String
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _reading: Control = null
## What the rows were made of last (the bookcase's books, the books in the bag): made anew only when it changes.
var _seen := ""


func _init(g, e: Dictionary) -> void:
	game = g
	cell = e.cell
	item = e.item


## True when the player may set books here and take them (build where it stands).
func may_shelve() -> bool:
	var land = game.land
	return land == null or land.copy.allowed(land.copy.claim_at(cell), land.me(), "build")


func _ready() -> void:
	build(Lang.t(Items.title(item)), 4, WIDTH)
	_rows = Kit.column(4)
	_scroll = Kit.scroll(_rows)
	box.add_child(_scroll)
	box.add_child(Kit.button("[close]", close, WIDTH, ROW_H))
	refresh()
	game.placed.added.connect(_on_added)
	game.character.state_changed.connect(refresh)
	show_fitted()


func layout(screen: Vector2) -> void:
	_scroll.custom_minimum_size.y = minf(minf(_rows.get_combined_minimum_size().y, LIST_MOST), screen.y - 120.0)


## The rows anew: the books on the bookcase, then (who may build here) those in the bag to set there.
func refresh() -> void:
	var e: Dictionary = game.placed.at(cell)
	var books: Array = e.get("books", [])
	var room := Placed.book_room(item)
	var inv = game.character.inventory
	var mine: Array[int] = []
	for i in inv.slots.size():
		if inv.slots[i] != null and Books.is_book(inv.slots[i][0]):
			mine.append(i)
	var seen := str(books) + str(e.get("guest", 0)) + str(mine) + str(mine.map(func(i: int) -> String: return Inventory.text_of(inv.slots[i])))
	if seen == _seen:
		return
	_seen = seen
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_rows.add_child(Kit.caption(Lang.f("[bookcase_holds]", [books.size(), room])))
	if books.is_empty():
		_rows.add_child(Kit.note("[bookcase_empty]"))
	for i in books.size():
		var row := _row(Inventory.stack(Books.written_item(), 1, 0, null, Inventory.NORMAL, books[i]), read.bind(i))
		if Placed.is_guest_book(e, i):
			row.text = Lang.f("[book_guest_row]", [row.text])
		_rows.add_child(row)
	var samples := Books.samples()
	if not samples.is_empty():
		_rows.add_child(Kit.section("act_read", "", "[bookcase_samples]"))
	for i in samples.size():
		var sample: Dictionary = samples[i]
		var text := Books.make(Books.written_item(), sample.cover, 0, sample.author, Lang.t(sample.title), "", "")
		_rows.add_child(_row(Inventory.stack(Books.written_item(), 1, 0, null, Inventory.NORMAL, text), read_sample.bind(i)))
	if not may_shelve():
		return
	_rows.add_child(Kit.section("act_place", "", "[bookcase_put_from_bag]"))
	if mine.is_empty():
		_rows.add_child(Kit.note("[bookcase_no_books_in_bag]"))
	for i in mine:
		var b := _row(inv.slots[i], shelve.bind(i))
		b.disabled = books.size() >= room
		_rows.add_child(b)
	if is_inside_tree() and panel != null:
		fit.call_deferred()


## A row of book stack `s`: its cover, its title (its item's name while it has none) and who wrote it.
func _row(s: Array, action: Callable) -> Button:
	var b := Kit.button("", action, WIDTH - 16, ROW_H)
	var book := Books.read(Inventory.text_of(s))
	var title: String = book.title if book.title != "" else Lang.t(Items.title(s[0]))
	b.text = title if book.author == "" else Lang.f("[book_title_by]", [title, book.author])
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.icon = ItemIcons.of_stack(s)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return b


## Book `k` of the bookcase opened to read over this window.
func read(k: int) -> void:
	_open(BookWindow.on_shelf(game, cell, k))


## Sample book `k` (Books.samples) opened to read over this window.
func read_sample(k: int) -> void:
	_open(BookWindow.sample_book(game, k))


func _open(w: Control) -> void:
	_reading = w
	_reading.closed.connect(_read_closed.bind(w))
	panel.visible = false
	add_child(_reading)


## The book over this window closed: the list again, or the same book opened anew (BookWindow.reopen).
func _read_closed(w: Control) -> void:
	_reading = null
	if not is_instance_valid(panel):
		return
	if w.get("reopen") == true and w.k >= 0:
		read.call_deferred(w.k)
		return
	panel.visible = true
	refresh()


## The written book in slot `i` of the bag set on the bookcase.
func shelve(i: int) -> void:
	game.net.request(Protocol.BOOK_SHELVE, [cell, i])


func _on_added(e: Dictionary) -> void:
	if e.get("cell") == cell and Placed.is_bookcase(e) and _reading == null:
		refresh()


## Never types: the phone's keys stay down (Hud.typing), but while a book is written over it.
func typing() -> bool:
	return _reading != null and _reading.typing()


func close() -> void:
	if _reading != null:
		_reading.close()
	if game.placed.added.is_connected(_on_added):
		game.placed.added.disconnect(_on_added)
	if game.character.state_changed.is_connected(refresh):
		game.character.state_changed.disconnect(refresh)
	closed.emit()
	queue_free()


func back() -> void:
	if _reading != null:
		_reading.back()
		return
	close()
