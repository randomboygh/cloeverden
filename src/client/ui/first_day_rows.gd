extends RefCounted
## The milestones of a newcomer's first day on the card of their article in the knowledge book (FirstDay, decision
## 242): a strip with how many are done and a row for each, its picture, its name and a box that ticks itself; under
## one not done yet, the things it takes with how many the character has, and where to get them. The next one is lit.
## A row opens the card of its thing. The article stays in the book after the first day too.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const NextStep := preload("res://src/client/ui/next_step.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const ICON := 24
const BOX := 12
const SMALL := 12
## The node of the milestone that comes next.
const NEXT := "NextMilestone"


## The rows of the milestones for `book` (KnowledgeBook), in a column `wide` UI pixels wide.
static func build(book, wide: float) -> Control:
	var out := Kit.column(6)
	var all := FirstDay.steps(book.game)
	var next := FirstDay.next(book.game)
	var ready := all.filter(func(s: Dictionary) -> bool: return FirstDay.done(s, book.game)).size()
	out.add_child(Kit.section("tick", "[first_day_steps]", Lang.f("[first_day_done]", [ready, all.size()])))
	for s: Dictionary in all:
		var is_done := FirstDay.done(s, book.game)
		var is_next: bool = not next.is_empty() and s.title == next.title
		var one := Kit.column(4)
		one.name = NEXT if is_next else "Step"
		out.add_child(one)
		one.add_child(_row(book, s, is_done, is_next))
		if is_done:
			continue
		var things := _things(book.game, s)
		if things != null:
			one.add_child(things)
		var note := Kit.note(s.description, 0.0, UiStyle.INK if is_next else UiStyle.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = wide - 2 * UiStyle.BAR_GAP
		Kit.text_room(note)
		one.add_child(note)
	return out


## The row of milestone `s`: a row of the book's lists, with its box at the right end.
static func _row(book, s: Dictionary, is_done: bool, is_next: bool) -> Button:
	var pic: Texture2D = book.ui_picture(s.icon) if s.icon != "" else book.big_icon(s.item)
	var b: Button = book._pic_row(pic, Lang.t(s.title), book.go_card.bind("item", s.item))
	# As tall with a small picture (an interface icon) as with a thing's.
	b.custom_minimum_size.y = ICON + UiStyle.theme().get_stylebox("normal", "Button").get_minimum_size().y
	var color := UiStyle.GOOD if is_done else UiStyle.ACCENT if is_next else UiStyle.INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, color)
	var box := TextureRect.new()
	box.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.texture = UiStyle.icon("tick") if is_done else UiStyle.icon("next") if is_next else null
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	box.offset_left = -BOX - 9
	box.offset_right = -9
	box.offset_top = -BOX / 2.0
	box.offset_bottom = BOX / 2.0
	b.add_child(box)
	return b


## The things milestone `s` takes, each with its picture and how many of how many there are; null for none.
static func _things(game, s: Dictionary) -> Control:
	var r := FirstDay.recipe_of(s.item) if s.line == "" and s.item != "" else {}
	if r.is_empty():
		return null
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", UiStyle.BAR_GAP)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 2)
	room.add_child(row)
	var stock = game.workshop.stock()
	for id: String in r.needs:
		var need := int(r.needs[id])
		var have := mini(stock.count(id), need)
		row.add_child(_thing(id, "%d/%d" % [have, need], have >= need))
	if r.at != "":
		row.add_child(_thing(r.at, "", game.workshop.stations().has(r.at)))
	return room


## Thing `id` with its picture, the count `count` and its name, green when `there`.
static func _thing(id: String, count: String, there: bool) -> Control:
	var out := Kit.row(3)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(SMALL, SMALL)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.texture = ItemIcons.of_item(id)
	out.add_child(pic)
	if count != "":
		out.add_child(UiStyle.label(count, UiStyle.GOOD if there else UiStyle.INK))
	out.add_child(UiStyle.label(Items.title(id), UiStyle.GOOD if there else UiStyle.MUTED))
	return out
