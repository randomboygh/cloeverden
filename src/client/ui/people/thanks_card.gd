extends "res://src/client/ui/kit/callouts.gd"
## Whom the player's things served while they were away (Thanks), as they come in, in the look of a server's card
## (ServerCard; EntryCards): over the darkened world a sheet of paper with a row for each thing thanked for, its picture, its
## name and who thanked. The names are the players' own words: never translated.

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const COLUMN := Kit.WIDTH - 60.0
const ICON := 24.0
const ICON_GAP := 8
## The rows shown, and the names in one; the rest are told by their number.
const ROWS := 5
const NAMES := 3

## [[the item, its words, [who thanked, the newest first]], …], the newest first (Thanks.rows).
var rows: Array = []
## How many thanks the player had in all, told where the rows show fewer.
var total := 0
var whole: VBoxContainer


func lay_out() -> void:
	_clear()
	_seen = _state()
	if whole == null:
		_build()
	var room := size - 2.0 * Vector2(MARGIN, MARGIN)
	var need := whole.get_combined_minimum_size()
	var k := minf(1.0, minf(room.x / need.x, room.y / need.y))
	whole.scale = Vector2(k, k)
	whole.size = need
	whole.position = ((size - need * k) * 0.5).floor()


func _build() -> void:
	var page := Kit.column(9)
	var title := _words("[your_things_served]", UiStyle.DARK_INK, COLUMN)
	title.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	for r: Array in rows.slice(0, ROWS):
		page.add_child(_row(r[0], r[1], r[2]))
	if rows.size() > ROWS:
		page.add_child(_words(Lang.f("[more_things_n]", [rows.size() - ROWS]), UiStyle.PAPER_FADED, COLUMN))
	if total > rows.reduce(func(n: int, r: Array) -> int: return n + r[2].size(), 0):
		page.add_child(_words(Lang.f("[thanks_in_all_n]", [total]), UiStyle.PAPER_FADED, COLUMN))
	whole = Kit.column(6)
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.z_index = SAID_Z
	whole.add_child(Kit.sheet(page))
	whole.add_child(Kit.accent_button("[got_it]", close))
	add_child(whole)


func _row(item: String, title: String, names: Array) -> Control:
	var r := Kit.row(ICON_GAP)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Kit.picture(ItemIcons.of_item(item))
	pic.custom_minimum_size = Vector2(ICON, ICON)
	r.add_child(pic)
	var both := Kit.column(2)
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_child(_words(title, UiStyle.DARK_INK, COLUMN - ICON - ICON_GAP))
	var who := Kit.row(4)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heart := Kit.picture(UiStyle.icon("heart"))
	heart.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	who.add_child(heart)
	var said := _words(names_line(names), UiStyle.PAPER_FADED, COLUMN - ICON - ICON_GAP - 16.0)
	said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(said)
	both.add_child(who)
	r.add_child(both)
	return r


## «Маша, Петя, Боря и ещё 2».
static func names_line(names: Array) -> String:
	var line := ", ".join(PackedStringArray(names.slice(0, NAMES)))
	return line if names.size() <= NAMES else Lang.f("[names_and_n_more]", [line, names.size() - NAMES])


static func _words(text: String, color: Color, wide: float) -> Label:
	var l := Kit.note(text, wide, color)
	l.size.x = wide
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
