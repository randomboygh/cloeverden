extends HBoxContainer
## The album of collectible cards on the knowledge book's tab «Карточки» (docs/systems/cards.md): the column of its ten
## shelves (IconTabs) and the cards of the one chosen, three in a row. Each is drawn small in the best grade it was ever
## put together in (CardSheet), one of no grade yet by the parts got of it; under it how far the next grade is and its
## name. One nothing was got of is a dark place with the shelf's sign and a question mark. A card that can be put together
## has an arrow in its corner; a dot is on a card got, or grown ready for a richer grade, since it was last in sight (the
## book's marks, `keys`). A tap tells `picked`, its page is the book's (AlbumCard).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Album := preload("res://src/shared/game/album.gd")
const IconTabs := preload("res://src/client/ui/icon_tabs.gd")
const CardSheet := preload("res://src/client/ui/card_sheet.gd")
const CardFace := preload("res://src/client/ui/card_face.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")

signal picked(id: String)
## The shelf shown goes, another one comes: what was seen of it (`saw`) is asked now.
signal leaving

const COLUMNS := 3
const GAP := 6
## The room at the sides of the shelf for what sticks out of the richer frames.
const INSET := 3
## The card on its canvas (CardFace.CANVAS): where it begins and how large it is.
const CARD := Rect2(16, 20, 192, 272)
## Under a card: the marks of how far the next grade is, and its name in two lines at most.
const BAR := 3
const NAME := 20
## The arrow of a card that can be put together, a letter a pixel: "#" its square, "^" the arrow.
const ARROW := ["#########", "####^####", "###^^^###", "##^^^^^##", "####^####", "####^####", "####^####", "#########", "#########"]
## The colours of the marks: the parts', then each grade's.
const METAL := [Color("d9c9a0"), Color("d9c9a0"), Color("d0793f"), Color("c3d2e2"), Color("f2c247"), Color("b98cf0")]

var album: Album
## The cards with something not seen yet (id -> true), as the book counts them (`dots`).
var fresh := {}
## The shelf shown (Cards.CATEGORIES) and the card whose page stands beside the album ("" for none).
var shelf := ""
var chosen := ""
var list: ScrollContainer
var _shelves := IconTabs.new()
var _column: VBoxContainer
var _wild: Label
var _strip: HBoxContainer
var _sight: ListSight
var _field := Control.new()
var _sheet := CardSheet.new()
## Card id -> its place on the shelf and the button of it.
var _place := {}
var _cells := {}
## The cards that changed since they were drawn ("": the parts that fit any card).
var _stale := {}
## The size of a card in the interface's pixels and on the screen, as the sheet was laid for.
var _wide := 0.0
var _laid := Vector2.ZERO


func _init(a: Album) -> void:
	album = a
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelves.inked = true
	_shelves.picked.connect(open)
	add_child(_shelves)
	_column = Kit.column(6)
	_wild = Kit.note("", 0.0, UiStyle.ACCENT)
	_wild.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_wild)
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.resized.connect(_lay)
	_column.add_child(_field)
	list = Kit.scroll(_column, false)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(list)
	_sight = ListSight.new(list)
	add_child(_sheet)
	album.changed.connect(_on_changed)
	visibility_changed.connect(_renew)


func _ready() -> void:
	var icons := {}
	for k: String in Cards.CATEGORIES:
		icons[k] = UiStyle.icon("card_" + k)
	_shelves.set_tabs(Cards.CATEGORIES.filter(func(k: String) -> bool: return Cards.SHELVES.has(k)), icons, Cards.CATEGORY_NAMES)
	if shelf == "":
		open(_shelves.chosen)


## The shelves' column as tall as the list of height `tall` leaves it.
func fit_height(tall: float) -> void:
	_shelves.fit_height(tall, Cards.CATEGORIES.size(), true)


## Shows shelf `k` from its top.
func open(k: String) -> void:
	if k == shelf or not Cards.SHELVES.has(k):
		return
	if shelf != "":
		leaving.emit()
	shelf = k
	_shelves.select(k)
	_fill()
	list.scroll_vertical = 0


## Lights card `id` as the one whose page is open, its shelf shown ("" for none).
func choose(id: String) -> void:
	if Cards.has(id):
		open(Cards.get_record(id).category)
	chosen = id
	for c: String in _cells:
		_cells[c].queue_redraw()


## The first card of the shelf that something was got of, else its first.
func first() -> String:
	var here: Array = Cards.SHELVES.get(shelf, [])
	for r: Dictionary in here:
		if album.have.has(r.id):
			return r.id
	return here[0].id if not here.is_empty() else ""


## The richest grade card `id` can be put together in now, -1 for none.
static func ready_grade(a: Album, id: String) -> int:
	for g in range(Cards.GRADES.size() - 1, -1, -1):
		if a.can_make(id, g) > 0:
			return g
	return -1


## The marks of card `id` (BookMarks): it was got, and it can be put together in a richer grade.
static func keys(a: Album, id: String) -> PackedStringArray:
	if not a.have.has(id):
		return []
	var g := ready_grade(a, id)
	return ["k:" + id] if g < 0 else ["k:" + id, "k:%s:%d" % [id, g]]


## The dots of the shelves and of the cards shown: `now` are the cards with something not seen yet.
func dots(now: Dictionary) -> void:
	fresh = now
	var ways := {}
	for id: String in fresh:
		ways[Cards.get_record(id).category] = true
	_shelves.mark(ways)
	var here := {}
	for id: String in _cells:
		Kit.dot(_cells[id], fresh.has(id))
		if fresh.has(id):
			here[id] = _cells[id]
	_sight.watch(here)


## The cards with a dot that stood in sight since the last call.
func saw() -> Array:
	return _sight.take()


func _fill() -> void:
	if _strip != null:
		_strip.queue_free()
		_column.remove_child(_strip)
	var here: Array = Cards.SHELVES[shelf]
	_strip = Kit.section("card_" + shelf, Cards.CATEGORY_NAMES[shelf], _title())
	_column.add_child(_strip)
	_column.move_child(_strip, 1)
	_tell_wild()
	for id: String in _cells:
		_cells[id].queue_free()
		_field.remove_child(_cells[id])
	_cells = {}
	_place = {}
	for i in here.size():
		_place[here[i].id] = i
		_cells[here[i].id] = _cell(here[i])
	_laid = Vector2.ZERO
	_lay()
	dots(fresh)


## The parts that fit any card, told over the shelf while there are some.
func _tell_wild() -> void:
	_wild.visible = album.wild > 0
	_wild.text = Lang.line("[album_wild_s]", [str(album.wild)])


## The button of card `r`: its picture, the marks under it, its name.
func _cell(r: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: picked.emit(r.id))
	b.draw.connect(_draw_cell.bind(b, r))
	var pic := TextureRect.new()
	pic.name = "Card"
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.material = CardSheet.over()
	b.add_child(pic)
	var name := UiStyle.label("", UiStyle.INK)
	name.name = "Name"
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.max_lines_visible = 2
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(name)
	var up := Control.new()
	up.name = "Up"
	up.mouse_filter = Control.MOUSE_FILTER_IGNORE
	up.size = Vector2.ONE * (ARROW.size() + 2)
	up.draw.connect(_draw_arrow.bind(up))
	b.add_child(up)
	_field.add_child(b)
	return b


## Lays the cards out in the width there is; the sheet of their pictures is laid anew when their size on the screen
## changed.
func _lay() -> void:
	if shelf == "" or _field.size.x <= 0.0 or not is_inside_tree():
		return
	_wide = floorf((_field.size.x - 2 * INSET - (COLUMNS - 1) * GAP) / COLUMNS)
	var zoom := _wide / CARD.size.x
	var tall := roundf(CARD.size.y * zoom)
	var each := Vector2(_wide, tall + 4 + BAR + 3 + NAME)
	for id: String in _cells:
		var i: int = _place[id]
		var b: Button = _cells[id]
		b.position = Vector2(INSET + i % COLUMNS * (_wide + GAP), i / COLUMNS * (each.y + GAP))
		b.size = each
		var pic: TextureRect = b.get_node("Card")
		pic.position = -CARD.position * zoom
		pic.size = CardFace.CANVAS * zoom
		var name: Label = b.get_node("Name")
		name.position = Vector2(0, tall + 4 + BAR + 3)
		name.size = Vector2(_wide, NAME)
		var up: Control = b.get_node("Up")
		up.position = Vector2(_wide, tall) - up.size - Vector2(2, 2)
	_field.custom_minimum_size.y = ceili(_cells.size() / float(COLUMNS)) * (each.y + GAP)
	var pixels := CardFace.CANVAS * zoom * get_global_transform_with_canvas().get_scale().abs()
	if not pixels.is_equal_approx(_laid):
		_laid = pixels
		var here: Array = Cards.SHELVES[shelf]
		_sheet.lay(here.size(), pixels, here.map(func(r: Dictionary) -> String: return r.title))
		for r: Dictionary in here:
			_cells[r.id].get_node("Card").texture = _sheet.at(_place[r.id])
			_show(r)


## Card `r` as it is now: its picture asked of the sheet, its name.
func _show(r: Dictionary) -> void:
	var b: Button = _cells[r.id]
	var got := album.have.has(r.id)
	var best := album.best(r.id)
	b.get_node("Card").visible = got
	if got:
		_sheet.put(_place[r.id], r, maxi(best, 0), 4 if best >= 0 else clampi(album.parts(r.id), 1, 4))
	var name: Label = b.get_node("Name")
	name.text = r.title if got else ""
	name.add_theme_color_override("font_color", UiStyle.INK if best >= 0 else UiStyle.MUTED)
	b.tooltip_text = r.title if got else "[album_not_found]"
	b.get_node("Up").visible = ready_grade(album, r.id) >= 0
	b.queue_redraw()


func _draw_cell(b: Button, r: Dictionary) -> void:
	var tall := roundf(CARD.size.y * _wide / CARD.size.x)
	var card := Rect2(0, 0, _wide, tall)
	if r.id == chosen:
		b.draw_rect(card.grow(3), UiStyle.EDGE)
		b.draw_rect(card.grow(2), UiStyle.ACCENT)
	if not album.have.has(r.id):
		b.draw_rect(card, UiStyle.EDGE)
		b.draw_rect(card.grow(-1), UiStyle.WELL_SHADE)
		var sign := UiStyle.icon("card_" + r.category)
		b.draw_texture(sign, (card.get_center() - sign.get_size() * 0.5 - Vector2(0, 12)).floor(), Color(1, 1, 1, 0.22))
		var at := Vector2(roundf(card.get_center().x - 8.0), roundf(card.get_center().y + 20.0))
		b.draw_string(UiStyle.font(), at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE_BIG, UiStyle.HIGHLIGHT)
		return
	if r.id == chosen:
		b.draw_rect(card, UiStyle.WELL_SHADE)
	# How far the next one is: the parts of a sketch, or the cards of the best grade that lie here.
	var best := album.best(r.id)
	var of := Cards.PARTS if best < 0 else Cards.SAME
	var have := album.parts(r.id) if best < 0 else album.count(r.id, best)
	if best == Cards.GRADES.size() - 1:
		of = 1
		have = 1
	var each := floorf((_wide - (of - 1) * 2.0) / of)
	for i in of:
		var bar := Rect2(i * (each + 2.0), tall + 4, each if i < of - 1 else _wide - i * (each + 2.0), BAR)
		b.draw_rect(bar, METAL[best + 1] if i < have else UiStyle.WELL_SHADE)


func _draw_arrow(up: Control) -> void:
	up.draw_rect(Rect2(Vector2.ZERO, up.size), UiStyle.EDGE)
	for y in ARROW.size():
		for x in ARROW[y].length():
			up.draw_rect(Rect2(x + 1, y + 1, 1, 1), UiStyle.ACCENT if ARROW[y][x] == "#" else UiStyle.DARK_INK)


## What changed is drawn anew once a frame, and once the album is seen again.
func _on_changed(id: String) -> void:
	_stale[id] = true
	if _stale.size() == 1:
		_renew.call_deferred()


func _renew() -> void:
	if _stale.is_empty() or shelf == "" or not is_visible_in_tree():
		return
	for id: String in _stale:
		if _cells.has(id):
			_show(Cards.get_record(id))
	_stale.clear()
	_tell_wild()
	for c in _strip.get_children():
		if c is Label:
			c.text = _title()


## The shelf's name and how many of its cards were ever put together.
func _title() -> String:
	var here: Array = Cards.SHELVES[shelf]
	return Lang.line("[album_shelf]", [Cards.CATEGORY_NAMES[shelf], str(album.opened(here)), str(here.size())])
