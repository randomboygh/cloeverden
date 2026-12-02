extends "res://src/client/ui/kit/window.gd"
## «Книга знаний» (plan/design/ui.md, «Книга знаний»; decision 200): what the character
## knows, opened from the pause menu. Tabs joined as one: «Рецепты» (the recipes known and
## those one thing short, Knowledge.almost: the product dark, the thing missing a «?»),
## «Вещи» (the things that have been in the bag), «Станки» (the stations had or named by a
## recipe known). A tab is a list grouped by kind (Items.CATEGORIES, section strips) with a
## search field over it; a tap on a row shows its card: a recipe as the craft tab tells it
## (materials, station, tools, time, what it makes), a thing with its facts (FactChips), what
## its tool does, where it is found and the recipes that make it, use it or are made at it,
## each a row that opens its own card. Upright, the card takes the list's place and «Назад»
## goes back to the list; wide, the card stands beside the list. Nothing the character has
## not met is shown. Rows new since the book was last open carry a dot (BookMarks), and so
## do their tabs. `game` is the Main node.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Content := preload("res://src/shared/content/content.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const FactChips := preload("res://src/client/ui/fact_chips.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const BookMarks := preload("res://src/client/ui/book_marks.gd")

signal closed

## The tabs, in order, and their names.
const TABS := ["recipes", "items", "stations"]
const TAB_NAMES := {"recipes": "[recipes]", "items": "[things]", "stations": "[stations]"}
## The width of the list and of the card (side by side on a wide screen).
const WIDTH := 300
const ROW_H := 30
## The picture of a row: an item's icon at twice its size.
const ICON := 24
## A recipe one thing short: its product drawn as a dark shape.
const SILHOUETTE := Color(0.12, 0.09, 0.07, 1.0)
## Where a thing is found: the kinds of records and the fields that give it (as the
## content graph's `gives` links of the world; animals come with their own tab).
const SOURCES := {"materials": ["item", "bonus", "finds", "mow", "mow_gives"],
	"trees": ["seed", "log", "twig", "fruit"], "bushes": ["fruit", "twig", "item"],
	"plants": ["gives", "finds", "root"]}

## What a tool of a class the engine knows does in the world (Tools.WORLD_KINDS).
const TOOL_DOES := {"axe": "[book_tool_axe]", "pickaxe": "[book_tool_pickaxe]", "shovel": "[book_tool_shovel]",
	"sword": "[book_tool_sword]", "scythe": "[book_tool_scythe]", "rod": "[book_tool_rod]", "hoe": "[book_tool_hoe]",
	"sickle": "[book_tool_sickle]", "can": "[book_tool_can]", "ice": "[book_tool_ice]"}

var game
var tab := "recipes"
## The card shown: ["recipe" or "item", id], [] for none.
var card: Array = []
## The card to open first (set before it is added): its tab shown, the list behind it.
var start_card: Array = []
var _tabs: HBoxContainer
var _body: BoxContainer
var _list_side: VBoxContainer
var _search: LineEdit
var _rows: VBoxContainer
var _list: ScrollContainer
var _card_side: VBoxContainer
var _card: VBoxContainer
var _card_scroll: ScrollContainer
var _back: Button
var _portrait := true
var _known: Dictionary = {}
var _almost: Dictionary = {}
var _marks: BookMarks
## What the character knows (Knowledge, the copy of the server's).
var _knows
static var _big := {}


func _init(g) -> void:
	game = g


func _ready() -> void:
	_marks = BookMarks.new(game)
	_knows = game.workshop.knowledge
	_known = {}
	for r: Dictionary in _knows.recipes():
		_known[r.id] = true
	_almost = _knows.almost()
	build("", 6)
	var parts := []
	for k: String in TABS:
		parts.append([TAB_NAMES[k], "", show_tab.bind(k)])
	_tabs = TabRow.tabs(parts, ROW_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	box.add_child(_body)
	_list_side = Kit.column(6)
	_list_side.custom_minimum_size.x = WIDTH
	_body.add_child(_list_side)
	_search = Kit.field("[search]")
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_t: String) -> void: _fill_list())
	_list_side.add_child(_search)
	_rows = Kit.column(4)
	_list = Kit.scroll(_rows, false)
	_list_side.add_child(_list)
	_card_side = Kit.column(6)
	_card_side.custom_minimum_size.x = WIDTH
	_body.add_child(_card_side)
	_card = Kit.column(6)
	_card_scroll = Kit.scroll(_card, false)
	_card_side.add_child(_card_scroll)
	_back = Kit.button("[back]", back, 0, ROW_H)
	box.add_child(_back)
	for k: String in TABS:
		Kit.dot(_tabs.get_child(TABS.find(k)), _marks.any_new(_keys_of(k)))
	if not start_card.is_empty():
		tab = "recipes" if start_card[0] == "recipe" else "stations" if Items.is_station(start_card[1]) else "items"
	show_tab(tab)
	if not start_card.is_empty():
		open_card(start_card[0], start_card[1])
	show_fitted()


## Upright: the list, or the card in its place; wide: the card beside the list. The
## lists as tall as the screen leaves.
func layout(screen: Vector2) -> void:
	_portrait = screen.x < 2 * WIDTH + 8 + 2 * 16
	var tall := maxf(120.0, screen.y - 3 * ROW_H - 3 * 6 - 2 * 8 - 24)
	_list.custom_minimum_size.y = tall - Kit.FIELD_H - 6
	_card_scroll.custom_minimum_size.y = tall
	_show_sides()


func _show_sides() -> void:
	_list_side.visible = not _portrait or card.is_empty()
	_card_side.visible = not card.is_empty() or not _portrait


## Upright with a card shown: back to the list; else closes.
func back() -> void:
	if _portrait and not card.is_empty():
		card = []
		_show_sides()
		fit()
		return
	close()


func close() -> void:
	_marks.read_all(all_keys(game))
	closed.emit()
	queue_free()


## Shows tab `k` ("recipes", "items", "stations"), lit, its list from the top.
func show_tab(k: String) -> void:
	tab = k
	for i in TABS.size():
		TabRow.light(_tabs.get_child(i), TABS[i] == k)
	card = []
	_fill_list()
	_list.scroll_vertical = 0
	if not _portrait:
		_show_first()
	_show_sides()
	if is_inside_tree() and panel != null:
		fit.call_deferred()


## Wide: the first row's card beside the list, so the card is never empty.
func _show_first() -> void:
	var ids := _ids_of(tab)
	_fill_card()
	if not ids.is_empty():
		open_card("recipe" if tab == "recipes" else "item", ids[0])


# --- What the book holds -------------------------------------------------------

## The recipes shown: the known ones and those one thing short.
func _recipe_ids() -> Array:
	var out := []
	for r: Dictionary in Crafting.RECIPES:
		if _known.has(r.id) or _almost.has(r.id):
			out.append(r.id)
	return out


## The things that have been in the bag, of the loaded content.
func _item_ids() -> Array:
	var out := []
	for id: String in _knows.seen:
		if Items.has(id):
			out.append(id)
	return out


## The stations had or named by a recipe shown.
func _station_ids() -> Array:
	var have := {}
	for id: String in _item_ids():
		if Items.is_station(id):
			have[_one(id)] = id
	for id: String in _recipe_ids():
		var at: String = Crafting.get_recipe(id).at
		if at != "" and Items.has(at) and not have.has(_one(at)):
			have[_one(at)] = at
	return have.values()


## An item's id written one way: a core item is named with its mod or without
## ("campfire" in a bag, "core:campfire" in a recipe's `at`).
static func _one(id: String) -> String:
	return Content.qualify(id, "core")


func _ids_of(k: String) -> Array:
	var ids: Array = _recipe_ids() if k == "recipes" else _item_ids() if k == "items" else _station_ids()
	var by_kind := {}
	for id: String in ids:
		var kind := Items.category(_item_of(k, id))
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(id)
	var out := []
	for kind: String in Items.CATEGORIES:
		if by_kind.has(kind):
			var group: Array = by_kind[kind]
			group.sort_custom(func(a: String, b: String) -> bool:
				return Lang.t(_title_of(k, a)).naturalnocasecmp_to(Lang.t(_title_of(k, b))) < 0)
			out.append_array(group)
	return out


## The item a row of tab `k` stands for: a recipe's product, else the item itself.
static func _item_of(k: String, id: String) -> String:
	return Crafting.get_recipe(id).makes if k == "recipes" else id


static func _title_of(k: String, id: String) -> String:
	return Crafting.get_recipe(id).title if k == "recipes" else Items.title(id)


## The marks of the rows of tab `k` (BookMarks): a recipe known and one short are new apart.
func _keys_of(k: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in _ids_of(k):
		out.append(_key(k, id))
	return out


func _key(k: String, id: String) -> String:
	if k == "recipes":
		return ("r:" if _known.has(id) else "a:") + id
	return "i:" + id


## Every mark the book holds now, for the dot on its menu button.
static func all_keys(g) -> PackedStringArray:
	var out: PackedStringArray = []
	var knowledge = g.workshop.knowledge
	for r: Dictionary in knowledge.recipes():
		out.append("r:" + r.id)
	for id: String in knowledge.almost():
		out.append("a:" + id)
	for id: String in knowledge.seen:
		out.append("i:" + id)
	return out


# --- The list ----------------------------------------------------------------------

func _fill_list() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var find := _search.text.strip_edges().to_lower()
	var kind := ""
	var shown := 0
	for id: String in _ids_of(tab):
		var title := Lang.t(_title_of(tab, id))
		if find != "" and not title.to_lower().contains(find):
			continue
		var item := _item_of(tab, id)
		var k := Items.category(item)
		if k != kind:
			kind = k
			_rows.add_child(Kit.section(_kind_icon(k), Items.CATEGORIES[k], Items.CATEGORIES[k]))
		var b := _row(item, title, open_card.bind("recipe" if tab == "recipes" else "item", id),
			tab == "recipes" and _almost.has(id))
		Kit.dot(b, _marks.is_new(_key(tab, id)))
		_rows.add_child(b)
		shown += 1
	if shown == 0:
		var none := Kit.caption("[nothing_found]" if find != "" else "[nothing_here_yet]")
		none.custom_minimum_size.y = ROW_H
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Kit.text_room(none)
		_rows.add_child(none)


static func _kind_icon(k: String) -> Texture2D:
	var first := Items.of_category(k)
	return ItemIcons.of_item(first) if first != "" else UiStyle.icon("all")


## A row: the picture of item `item` (dark: `dim`) and `title`; a tap does `action`.
func _row(item: String, title: String, action: Callable, dim := false) -> Button:
	var b := Kit.button(title, action, 0, ROW_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = big_icon(item)
	b.expand_icon = false
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if dim:
		for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(state, SILHOUETTE)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, UiStyle.MUTED)
		b.tooltip_text = "[one_thing_is_still_missing]"
	return b


## Item `id`'s icon at twice its size, kept.
static func big_icon(id: String) -> Texture2D:
	if not _big.has(id):
		var img: Image = ItemIcons.image_of(id)
		if img == null:
			return ItemIcons.of_item(id)
		img = img.duplicate()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		_big[id] = ImageTexture.create_from_image(img)
	return _big[id]


# --- The card ----------------------------------------------------------------------

## Shows the card of `what` ("recipe" or "item") `id`: in the list's place when upright.
func open_card(what: String, id: String) -> void:
	card = [what, id]
	_fill_card()
	_card_scroll.scroll_vertical = 0
	_show_sides()
	if is_inside_tree():
		fit.call_deferred()


func _fill_card() -> void:
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	if card.is_empty():
		return
	if card[0] == "recipe":
		_recipe_card(card[1])
	else:
		_item_card(card[1])


## The head of a card: the picture (dark: `dim`) and the name.
func _head(item: String, title: String, dim := false) -> void:
	var row := Kit.row(6)
	var pic := TextureRect.new()
	pic.texture = big_icon(item)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(ICON, ICON)
	if dim:
		pic.modulate = SILHOUETTE
	row.add_child(pic)
	var name := UiStyle.label(title, UiStyle.ACCENT)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	_card.add_child(row)


func _facts(groups: Array) -> void:
	var facts := FactChips.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_child(facts)
	facts.show_groups(groups)


func _note(text: String) -> void:
	var l := Kit.note(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 2 * UiStyle.BAR_GAP
	Kit.text_room(l)
	_card.add_child(l)


## A strip and a row for each recipe of `ids` (known first, then those one thing short).
func _recipe_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _known.has(a) and not _known.has(b))
	_card.add_child(Kit.section("hammer", title, title))
	for id: String in ids:
		var r := Crafting.get_recipe(id)
		_card.add_child(_row(r.makes, Lang.t(r.title), open_card.bind("recipe", id), _almost.has(id)))


## A strip and a row for each item of `ids`.
func _item_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	_card.add_child(Kit.section("bag", title, title))
	for id: String in ids:
		_card.add_child(_row(id, Lang.t(Items.title(id)), open_card.bind("item", id)))


func _recipe_card(id: String) -> void:
	var r := Crafting.get_recipe(id)
	var missing: String = _almost.get(id, "")
	_head(r.makes, Lang.f("[s_times_d]", [r.title, r.count]) if r.count > 1 else Lang.t(r.title), missing != "")
	var needs := []
	for item: String in r.needs:
		if item == missing:
			needs.append([null, "?", true, "[one_thing_is_still_missing]"])
		else:
			needs.append([ItemIcons.of_item(item), "%d" % r.needs[item], false, Lang.t(Items.title(item))])
	var keeps := []
	for item: String in r.keeps:
		keeps.append([ItemIcons.of_item(item), "%d" % r.keeps[item], false, Lang.f("[not_used_up]", [Lang.t(Items.title(item))])])
	var at := []
	if r.at != "":
		at.append([ItemIcons.of_item(r.at), "", false, Lang.t(Items.title(r.at))])
	else:
		at.append([ItemIcons.picture("hand"), "", false, "[by_hand_without_a_station]"])
	var tools := []
	for kind: String in r.tools:
		var name := Items.tool_title(kind)
		tools.append([ItemIcons.of_tool(kind), "", false, name.left(1).to_upper() + name.substr(1)])
	var time := [[UiStyle.icon("clock"), Lang.f("[s]", [roundi(r.time)]), false, "[crafting_time]"]]
	var also := []
	for e: Dictionary in r.also:
		var share := roundi(e.chance * 100.0)
		also.append([ItemIcons.of_item(e.item), "+%d" % e.count if share >= 100 else "%d%%" % share, false,
			Lang.t(Items.title(e.item))])
	var made := []
	if missing == "":
		for g: Array in FactChips.item_groups(r.makes, r.count):
			made.append_array(g[1])
	_facts([["[materials]", needs], ["[not_used_up_n2]", keeps], ["[where]", at], ["[with]", tools],
		["[time]", time], ["[product]", made], ["[byproduct_n2]", also]])
	if missing != "":
		_note("[one_thing_is_still_missing]")
	# The things it names, each a row to its card: what it makes, its station, its materials.
	var things := []
	for item: String in [r.makes, r.at] + r.needs.keys() + r.keeps.keys():
		if item != "" and item != missing and Items.has(item) and not item in things \
				and (item != r.makes or missing == ""):
			things.append(item)
	_item_rows("[book_things_in_it]", things)


func _item_card(id: String) -> void:
	_head(id, Lang.t(Items.title(id)))
	var groups := FactChips.item_groups(id, 1)
	_facts(groups)
	var kind: String = Items.get_item(id).get("tool", "none")
	if TOOL_DOES.has(kind):
		_note(TOOL_DOES[kind])
	var found := sources(id)
	if not found.is_empty():
		var names := []
		for t: String in found:
			names.append(Lang.t(t))
		_note(Lang.f("[found_in_s]", [", ".join(names)]))
	var makes := []
	var uses := []
	var here := []
	for rid: String in _recipe_ids():
		var r := Crafting.get_recipe(rid)
		if _one(r.makes) == _one(id):
			makes.append(rid)
		if r.at != "" and _one(r.at) == _one(id):
			here.append(rid)
		elif r.needs.has(id) or r.keeps.has(id) or (kind != "none" and kind in r.tools):
			if _almost.get(rid, "") != id:
				uses.append(rid)
	_recipe_rows("[how_it_is_made]", makes)
	_recipe_rows("[made_here]", here)
	_recipe_rows("[what_it_is_for]", uses)


## The titles of the world's records that give item `id` (SOURCES), each once.
static func sources(id: String) -> Array:
	var out := []
	for kind: String in SOURCES:
		for rec: Dictionary in Content.records(kind):
			for field: String in SOURCES[kind]:
				if id in Content.named(rec, field) and not rec.title in out:
					out.append(rec.title)
	return out
