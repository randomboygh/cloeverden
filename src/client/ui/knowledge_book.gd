extends "res://src/client/ui/kit/window.gd"
## «Книга знаний» (plan/design/ui.md, «Книга знаний»; decision 200): what the character knows, opened by its
## button at the top of the screen and its key (HudMenus.open_book). Tabs joined as one: «Вещи» (the things that
## have been in the bag, those a known recipe makes, and those of a recipe nearly known,
## Knowledge.almost: dark, each thing missing a «?» with the words of how to come by it (WayWords);
## a thing's card holds its recipes whole, no tab of recipes apart, the user's pick 2026-12-03), «Станки» (the stations had or named
## by a recipe known), «Звери» (the animals met: seen, killed, bitten by, fled, caught, tamed,
## each way telling more of it: where it lives, what it leaves, that it bites or runs,
## what catches it, what it eats from a hand) and «Растения» (the trees, bushes and herbs
## seen near, and what they give once gathered), «Мир» (short articles on how the world
## works, the `guide` records of the mods' data, each opened by its event: Knowledge.opens),
## «Советы» (the loading screen's tips by topics: the `guide` records of the section `tips`, their
## `tips` a row each on the topic's card), «Карточки» (the album of collectible cards: AlbumGrid in place of a list,
## AlbumCard in place of a card; made when first shown) and «Уведомления» (what was told on the screen, MessageLog:
## MessageList in place of a list, its rows leading to the cards of what they name; made when first shown). The tabs are
## pictures, the one shown with its name. A tab is a list grouped by kind
## (Items.CATEGORIES; beasts, flyers, swimmers; trees, bushes, herbs; section strips) with a
## search field inside its top, shown by pulling the list down (PullSearch); the «Вещи» list has a
## column of kinds beside it (IconTabs, as the bag's: «Все», then a kind's rows alone) and, over all its kinds, up to
## three nearest steps (NearestSteps, decision 237); a tap on a row shows its card: a thing with its facts (FactChips),
## what its tool does, where it is found, how it is made (each recipe as the craft tab tells
## it: materials, station, tools, time), and the things made at it or of it, each a row that
## opens its own card; the card's head is its picture in a square of 2×2 bag slots. Upright,
## the card takes the list's place; wide, the card stands beside the list. «Назад» (and
## Escape) goes back to the screen before, the tab and card shown and where they were
## scrolled (the user, 2026-12-05), and closes the book from the first one. Nothing the character has
## not met is shown. Rows not seen yet carry a dot (BookMarks), and so do their kinds and tabs; it goes out as the
## card is opened, or as the list is left once its row was on the screen. `game` is the Main node.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Content := preload("res://src/shared/content/content.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const FactChips := preload("res://src/client/ui/fact_chips.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const BookMarks := preload("res://src/client/ui/book_marks.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Knowledge := preload("res://src/shared/game/knowledge.gd")
const NearestSteps := preload("res://src/shared/game/nearest_steps.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const PixelTextures := preload("res://src/client/view/pixel_textures.gd")
const SkillEffects := preload("res://src/client/ui/skill_effects.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Fishing := preload("res://src/shared/game/fishing.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const IconTabs := preload("res://src/client/ui/icon_tabs.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const FirstDayRows := preload("res://src/client/ui/first_day_rows.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Specimens := preload("res://src/shared/game/specimens.gd")
const AlbumGrid := preload("res://src/client/ui/album_grid.gd")
const AlbumCard := preload("res://src/client/ui/album_card.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const ThingPage := preload("res://src/client/ui/thing_page.gd")
const MessageList := preload("res://src/client/ui/message_list.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const Album := preload("res://src/shared/game/album.gd")
const WayWords := preload("res://src/client/ui/way_words.gd")

signal closed

## The head's height: the cross is a square this side.
const HEAD_H := 30

## The tabs, in order, and their names.
const TABS := ["items", "stations", "creatures", "plants", "world", "tips", "album", "messages"]
const TAB_NAMES := {"items": "[things]", "stations": "[stations]",
	"creatures": "[book_animals]", "plants": "[book_plants]", "world": "[book_world]", "tips": "[book_tips]",
	"album": "[cards]", "messages": "[notices]"}
const TAB_ICONS := {"items": "backpack", "stations": "hammer", "creatures": "paw", "plants": "act_plant",
	"world": "sun", "tips": "tip", "album": "cards", "messages": "bell"}
## The tabs with a page of their own in the list's place (AlbumGrid, MessageList).
const PAGES := ["album", "messages"]
## The card a row of each tab opens.
const CARD_OF := {"items": "item", "stations": "item", "creatures": "creature", "plants": "plant",
	"world": "guide", "tips": "guide", "album": "card", "messages": "message"}
## The groups of the living tabs, in order, with their strips' titles and pictures.
## The «Мир» tab's strips are the articles' sections (guide `section`): the body's state,
## the skills (their articles, then a row for each skill, SKILL_ROW), the world.
const GROUPS := {"creatures": ["beasts", "flyers", "swimmers"], "plants": ["trees", "bushes", "plants"],
	"world": ["start", "body", "skills", "world"]}
const GROUP_TITLES := {"beasts": "[book_beasts]", "flyers": "[book_flyers]", "swimmers": "[book_swimmers]",
	"trees": "[book_trees]", "bushes": "[book_bushes]", "plants": "[book_herbs]",
	"start": "[book_start]", "body": "[book_body]", "skills": "[book_skills]", "world": "[book_world]"}
## (An animal group's strip shows its first animal, small.)
const GROUP_ICONS := {"beasts": "feed", "flyers": "feed", "swimmers": "feed", "trees": "act_plant",
	"bushes": "filter_bushes", "plants": "farm_reap", "start": "flag", "body": "person", "skills": "star",
	"world": "sun"}
## The id of a skill's row on the «Мир» tab (its card is the skill's): this before the skill's id.
const SKILL_ROW := "@"
## The columns of the engine's own plants in the plants' texture (PixelTextures.build_plants)
## a card shows side by side, by kind (Plants.KINDS).
const BUILT_IN := {"tuft": [0, 1, 2], "flowers": [4, 5, 6], "ears": [8, 9], "reeds": [10, 11], "herbs": [12, 13],
	"tall_grass": [18, 19, 20], "moss": [22, 23], "mushrooms": [24, 25], "glow_mushrooms": [26, 27]}
## Those drawn as a mask (red the height along the blade), coloured from the ground in the game:
## a meadow's green here, from the foot to the tip.
const MASKED := ["tuft", "tall_grass"]
const GRASS_FOOT := Color(0.2, 0.36, 0.16)
const GRASS_TIP := Color(0.47, 0.64, 0.27)
## The size of a strip's picture.
const STRIP_ICON := 12
## A creature's picture: as big as a row's icon in a list, larger on its card (within
## the head's square).
const PICTURE := 76
## The width of the list and of the card: a window's (Kit.WIDTH) upright; side by side on a
## landscape screen they share a window of two parts (Kit.WIDTH_DOUBLE, see layout).
const WIDTH := Kit.WIDTH
const ROW_H := 30
## The room between the rows of a list.
const GAP := 4
## The room between the window's parts: the head, the tabs, the lists, «Назад».
const PARTS_GAP := 6
## The least height of the list and of the card: with less left of a low screen the window is drawn smaller.
const LEAST := 120.0
## The picture of a row: an item's icon at twice its size.
const ICON := 24
## The square of a card's picture: 2×2 bag slots (InventoryWindow.SLOT), the picture
## scaled by whole steps to fit within its frame.
const HEAD := 80
## The frame of that square on each side.
const HEAD_PAD := 2
## The square of a tip's picture on its topic's card, and the room between the tips.
const TIP_SLOT := 32
const TIP_GAP := 12
## The mark of a thing missing beside its words (_missing_line): how wide it stands, and the room between the two.
const MARK := 20
const MARK_GAP := 6
## A recipe nearly known: its product drawn as a dark shape.
const SILHOUETTE := Color(0.12, 0.09, 0.07, 1.0)
## A fish card's words for the parts of the day it bites in and its seasons (in a list).
const BITE_PARTS := {"dawn": "[book_bites_dawn]", "day": "[book_bites_day]", "dusk": "[book_bites_dusk]",
	"night": "[book_bites_night]"}
const SEASON_WORDS := {"spring": "[book_season_spring]", "summer": "[book_season_summer]",
	"autumn": "[book_season_autumn]", "winter": "[book_season_winter]"}
## Where a thing is found: the kinds of records and the fields that give it (as the
## content graph's `gives` links of the world; animals come with their own tab).
const SOURCES := {"materials": ["item", "bonus", "finds", "mow", "mow_gives"],
	"trees": ["seed", "log", "twig", "fruit", "sap"], "bushes": ["fruit", "twig", "item"],
	"plants": ["gives", "finds", "root", "breaks_to"]}

## How each way from an item to another is told on its card (ContentWays.item_leads), with the name of what
## it becomes: a row of its own each.
const LEAD_TEXTS := {"ferment": "[into_ferment_s]", "ripen": "[into_ripen_s]", "fill": "[into_fill_s]", "empty": "[into_empty_s]",
	"spoil": "[into_spoil_s]", "write": "[into_write_s]", "open": "[into_open_s]", "cast": "[into_cast_s]",
	"treasure": "[into_treasure_s]", "melt": "[into_melt_s]", "burn": "[into_burn_s]", "eat": "[into_eat_s]",
	"hive": "[into_hive_s]", "trap": "[into_trap_s]"}
## The most things a way shows as rows of their own, and the most names in its line (then «…»).
const WAY_ROWS := 4
const WAY_NAMES := 6

## What a tool of a class the engine knows does in the world (Tools.WORLD_KINDS).
const TOOL_DOES := {"axe": "[book_tool_axe]", "pickaxe": "[book_tool_pickaxe]", "shovel": "[book_tool_shovel]",
	"sword": "[book_tool_sword]", "scythe": "[book_tool_scythe]", "rod": "[book_tool_rod]", "leister": "[book_tool_leister]", "hoe": "[book_tool_hoe]",
	"sickle": "[book_tool_sickle]", "can": "[book_tool_can]", "ice": "[book_tool_ice]"}

var game
var tab := "items"
## The card shown: ["item", "creature" or "plant", id], [] for none (a recipe's card is its
## product's).
var card: Array = []
## The card to open first (set before it is added): its tab shown, the list behind it.
var start_card: Array = []
var _tabs: HBoxContainer
## The «Вещи» tab's column of kinds beside its list (IconTabs, as the bag's and the craft tab's):
## «Все» first, then the kinds of things it has; the kind chosen ("" for all) leaves only its rows.
var _kinds: IconTabs
var shown_kind := ""
var _body: BoxContainer
var _list_side: VBoxContainer
## The list with its kinds; the album of cards and the page of one in their places on its tab (null until first shown).
var _list_row: HBoxContainer
var _album: AlbumGrid
var card_page: AlbumCard
var thing_page: ThingPage
## What was told on the screen, in the list's place on its tab (null until first shown).
var _messages: MessageList
var _search: PullSearch
var rows_box: Control
var _list: ScrollContainer
## Which of the new rows the player saw in it.
var _sight: ListSight
## The rows not seen yet, by tab (id -> true; gathered once, then only fewer), and the kinds of things with one (_mark_new).
var _fresh := {}
var _new_kinds := {}
var _card_side: VBoxContainer
var card_box: VBoxContainer
var _card_scroll: ScrollContainer
var _back: Button
var _portrait := true
## The width of the list and of the card now (layout).
var _side := float(WIDTH)
## The height the lists take: what the window's other parts leave (layout).
var _tall := LEAST
## The words the list was last filtered by.
var _words := ""
## The screens before, the last on top: [tab, card, the list's scroll, the card's scroll].
var _history: Array = []
var _known: Dictionary = {}
var _almost: Dictionary = {}
## The recipes the things had open but a skill's level not yet (Knowledge.locked):
## recipe id -> [skill role, level].
var _locked: Dictionary = {}
## The nearest steps (NearestSteps.of) told at the top of the «Вещи» list, and their block there.
var _steps: Array = []
var _steps_box: Control
var marks: BookMarks
## The rows of the list shown, by id, to put out their dots.
var row_of := {}
## The lists are built once a tab while the book is open, a column of rows each (UI-101:
## the things' list of ~300 rows built again on every letter typed took 110-130 ms on a
## PC, a second on a phone); the search only hides rows. By tab: the column, its rows by
## id, its strips with the ids under each, the rows' titles in lower case, and the
## «nothing here» note.
var _holder: VBoxContainer
var _columns := {}
var _rows_of := {}
var _strips_of := {}
var _lower_of := {}
var _none_of := {}
## By tab: the rows the search leaves, [their place from the column's top, id] in order; the
## rows shown now (those near the view, _show_rows), id -> their place.
var _laid_of := {}
var _near_of := {}
## How tall a row of the lists stands (its button's least height, at least ROW_H), measured on
## the first row made.
var _row_tall := 0.0
## The recipes shown (_recipe_ids), and those of each thing, known first (_recipes_of),
## gathered once; the ids of each tab in their order (ids_of).
var _shown_recipes: Array = []
var _by_thing := {}
var _ids_cache := {}
## The pages by their titles (pages), gathered once.
var _pages := {}
## The marks of each row (keys_of), by tab and row.
var _keys_cache := {}
## What the character knows (Knowledge, the copy of the server's).
var _knows
## Kept hidden when closed, to be shown again (Hud.open_book, reopen): set by its owner before it is added.
var kept := false
## What the lists were built of (_built_of): the book is shown again as it is while it holds.
var _built := []
## The pictures of things, creatures and articles made once (big_icon, creature_picture,
## article_picture), forgotten with the mods' files (Caches.forget_files; audit UI-104).
static var _big := {}
static var _pictures := {}
## The plants' texture (PixelTextures.build_plants) once a herb's card needed it.
static var _plant_atlas: Image


## Forgets the pictures made of the mods' files: read anew after a reload or a change of
## server (their places in UiAtlas are taken again by key).
static func forget() -> void:
	_big = {}
	_pictures = {}
	_plant_atlas = null


func _init(g) -> void:
	game = g


func _ready() -> void:
	marks = BookMarks.new(game)
	if not marks.opened:
		marks.start(all_keys(game))
	_knows = game.workshop.knowledge
	_built = _built_of()
	_known = {}
	for r: Dictionary in _knows.recipes():
		_known[r.id] = true
	_almost = _knows.almost()
	_locked = _knows.locked()
	_steps = NearestSteps.of(_knows)
	_gather_recipes()
	# A system window (Hud.SYSTEM_MENU): the world behind is blurred and darkened as behind
	# the pause menu and the settings, so it puts no shade of its own, which would darken
	# at once and fade as the blur comes in (the user, 2026-12-03).
	backdrop = Color(0, 0, 0, 0)
	# One size on every tab and card, that of the other long windows (the user, 2026-12-22): the lists take
	# the room its other parts leave, and nothing shown asks for more than its column (_card_room).
	full = true
	build("", PARTS_GAP)
	_build_head()
	var parts := []
	for k: String in TABS:
		parts.append([TAB_NAMES[k], "", go_tab.bind(k)])
	_tabs = TabRow.tabs(parts, ROW_H)
	for i in TABS.size():
		var b: Button = _tabs.get_child(i)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon = UiStyle.centred(UiStyle.icon(TAB_ICONS[TABS[i]]))
		b.tooltip_text = TAB_NAMES[TABS[i]]
	box.add_child(_tabs)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_body)
	_list_side = Kit.column(6)
	_list_side.custom_minimum_size.x = WIDTH
	_body.add_child(_list_side)
	var list_row := Kit.row(4)
	_list_row = list_row
	list_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_side.add_child(list_row)
	_kinds = IconTabs.new()
	_kinds.picked.connect(go_kind)
	list_row.add_child(_kinds)
	_holder = Kit.column(0)
	_list = Kit.scroll(_holder, false)
	_sight = ListSight.new(_list)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search = PullSearch.new(DragScroll.of(_list))
	_search.changed.connect(_on_search)
	list_row.add_child(_list)
	_list.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_list.resized.connect(_show_rows)
	_search.mount()
	_card_side = Kit.column(6)
	_card_side.custom_minimum_size.x = WIDTH
	_body.add_child(_card_side)
	card_box = Kit.column(6)
	_card_scroll = Kit.scroll(card_box, false)
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_side.add_child(_card_scroll)
	for list: ScrollContainer in [_list, _card_scroll]:
		list.custom_minimum_size.y = LEAST
	_back = Kit.button("[back]", back, 0, ROW_H)
	box.add_child(_back)
	_mark_new()
	if not start_card.is_empty():
		start_card = card_of(start_card[0], start_card[1])
		tab = tab_of(start_card[0], start_card[1])
	show_tab(tab, not start_card.is_empty())
	if not start_card.is_empty():
		# «Назад» from the card asked for: its tab's list (upright; wide, the book closes).
		if _portrait:
			_remember()
		open_card(start_card[0], start_card[1])
	show_fitted()


## The card of `what` `id`: a recipe's is its product's.
static func card_of(what: String, id: String) -> Array:
	if what == "recipe":
		return ["item", Crafting.get_recipe(id).makes]
	return [what, id]


## The tab whose list holds the card of `what` `id`.
static func tab_of(what: String, id: String) -> String:
	match what:
		"recipe":
			return tab_of("item", Crafting.get_recipe(id).makes)
		"creature":
			return "creatures"
		"plant":
			return "plants"
		"guide":
			return "tips" if Content.find("guide", id).get("section", "") == "tips" else "world"
		"card":
			return "album"
		"message":
			return "messages"
	return "stations" if Items.is_station(id) else "items"


## The head: the title in the middle, the cross in the corner (as the editor's); the cross
## closes the book from wherever it is, «Назад» goes one screen back.
func _build_head() -> void:
	var head := Kit.row(0)
	var room := Control.new()
	room.custom_minimum_size.x = HEAD_H
	head.add_child(room)
	var heading := Kit.title("[knowledge_book]")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A language's long name is cut, it does not widen the window.
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(heading)
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[close]", close)
	cross.custom_minimum_size = Vector2(HEAD_H, HEAD_H)
	head.add_child(cross)
	box.add_child(head)


## Upright: the list, or the card in its place; wide: the card beside the list. The lists as tall as
## the window's other parts leave.
func layout(screen: Vector2) -> void:
	_portrait = not Kit.double_fits(screen)
	var side := float(WIDTH) if _portrait else floorf((Kit.WIDTH_DOUBLE - 8) / 2.0)
	_list_side.custom_minimum_size.x = side
	_card_side.custom_minimum_size.x = side
	_body.add_theme_constant_override("separation", 8 if _portrait else int(Kit.WIDTH_DOUBLE - 2 * side))
	if side != _side:
		_side = side
		if not card.is_empty():
			# The card's texts are as wide as its column: made anew for the other one (the phone turned over).
			var at := _card_scroll.scroll_vertical
			_fill_card()
			ScrollKeep.put(_card_scroll, at)
	_tall = full_size(screen).y - UiStyle.PAD.y - UiStyle.PAD.w
	for part: Control in box.get_children():
		if part != _body:
			_tall -= part.get_combined_minimum_size().y + PARTS_GAP
	_tall = maxf(LEAST, _tall)
	# As many kinds as the list's height holds (every one upright on a phone), the arrows within it: past
	# it they would make the window taller on this tab alone.
	_kinds.fit_height(_tall, Items.CATEGORIES.size() + 1, true)
	if _album != null:
		_album.fit_height(_tall)
		card_page.layout(_side, _tall)
		thing_page.layout(_side, _tall)
	if _messages != null:
		_messages.fit_height(_tall)
	_light_tabs()
	if not _portrait and card.is_empty():
		_show_first()
	_show_sides()


func _show_sides() -> void:
	_list_side.visible = not _portrait or card.is_empty()
	_card_side.visible = not card.is_empty() or not _portrait
	_list_row.visible = not tab in PAGES
	_card_scroll.visible = tab != "album"
	if _album != null:
		_album.visible = tab == "album"
		var thing: bool = card.size() > 1 and card[0] == "card" and Cards.OF.has(card[1])
		card_page.visible = tab == "album" and not thing
		thing_page.visible = tab == "album" and thing
	if _messages != null:
		_messages.visible = tab == "messages"


## Back to the screen before (the tab, the card, where each was scrolled); from the first, closes.
func back() -> void:
	if _history.is_empty():
		close()
		return
	var was: Array = _history.pop_back()
	if was[0] != tab or was[4] != shown_kind:
		_saw_rows()
	tab = was[0]
	shown_kind = was[4]
	_light_tabs()
	_fill_list()
	if card != was[1]:
		card = was[1]
		_fill_card()
	_show_sides()
	_paint_news(not _list_side.visible)
	fit()
	# Where each was scrolled, once laid out again (the kit's ScrollKeep).
	ScrollKeep.put(_list, was[2])
	ScrollKeep.put(_card_scroll, was[3])


## Keeps the screen shown, for «Назад».
func _remember() -> void:
	var now := [tab, card.duplicate(), _list.scroll_vertical, _card_scroll.scroll_vertical, shown_kind]
	if _history.is_empty() or _history[-1] != now:
		_history.append(now)


## A tab picked: the screen before is remembered.
func go_tab(k: String) -> void:
	if k == tab and (not _portrait or card.is_empty()):
		show_tab(k)
		return
	_remember()
	show_tab(k)


## A kind of things picked on the «Вещи» tab ("" for all): its rows from the top; wide, the first one's
## card beside them.
func go_kind(k: String) -> void:
	if k == shown_kind:
		return
	_saw_rows()
	shown_kind = k
	_filter()
	_list.scroll_vertical = 0
	if not _portrait and not _laid_of[tab].is_empty():
		open_card(CARD_OF[tab], _laid_of[tab][0][1], false)


## A row tapped (in the list or on a card): the screen before is remembered.
func go_card(what: String, id: String) -> void:
	if card == card_of(what, id):
		return
	_remember()
	if what == "card" and tab != "album":
		# A collectible card shows on the album's page alone.
		show_tab("album", true)
	open_card(what, id)


## What the player saw of its lists is read from now on, before the owner counts the dots anew (`closed`).
func close() -> void:
	_saw_rows()
	if kept:
		visible = false
	else:
		queue_free()
	closed.emit()


## What the lists show comes of: what the player knows (every mark's key, the recipes closed, the skills' levels), the
## language, the pictures (ItemIcons.made: the mods read anew) and the world.
func _built_of() -> Array:
	return [_list_keys(game), _knows.locked(), Skills.ALL.map(func(sk: Dictionary) -> int: return _knows.skills.best_level(sk.id)),
		Lang.code, ItemIcons.made, BookMarks.section_of(game), marks.turns()]


## A kept book opened again (optimization row 18, UIAUDIO-5A: made anew it took ~75 ms on a PC, ~1 s in the phone's
## browser), on the card of `start` ([what, id], as start_card; [] for none), as a new one would open: the first
## tab, no search, nothing to go back to. False when what it was built of changed: a new book is made then.
func reopen(start: Array) -> bool:
	if _built_of() != _built:
		return false
	visible = true
	_history = []
	_words = ""
	_search.put_away(true)
	if _messages != null:
		_messages.start()
	tab = "items"
	shown_kind = ""
	start_card = start
	_fresh.erase("album")
	_mark_new()
	if not start_card.is_empty():
		start_card = card_of(start_card[0], start_card[1])
		tab = tab_of(start_card[0], start_card[1])
	show_tab(tab, not start_card.is_empty())
	if not start_card.is_empty():
		if _portrait:
			_remember()
		open_card(start_card[0], start_card[1])
	fit()
	return true


## The list shown looks for `typed`, as if typed in its field (Hud.look_in_book).
func look_for(typed: String) -> void:
	_search.text = typed
	_search.reveal()
	if not _portrait:
		_show_first()


## Lights the tab shown, its name beside its picture; the others are their pictures alone. In a tab
## wider than the two (side by side, see layout) the room left goes to both its ends, so they stand
## together in its middle.
func _light_tabs() -> void:
	var across: float = Kit.WIDTH if _portrait else Kit.WIDTH_DOUBLE
	var each := (across + 2.0 * (TABS.size() - 1)) / TABS.size()
	for i in TABS.size():
		var b: Button = _tabs.get_child(i)
		var on: bool = TABS[i] == tab
		b.text = TAB_NAMES[TABS[i]] if on else ""
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
		var pad := TabRow.PAD
		if on:
			var filled := b.icon.get_width() + b.get_theme_constant("h_separation") + UiStyle.text_width(b.text)
			pad = maxi(pad, floori((each - filled) / 2.0))
		TabRow.set_pad(b, pad)
		TabRow.light(b, on)
		TabRow.dark_icon(b, on)


## The novelty marks (NewsMarks): a tab new in this build is lit, one with something new on it carries a dot, and on the
## one shown that is lit (the nearest steps' strip, new shelves of the album). The tab shown is then seen, its lights
## staying while it shows, but not while a card hides its list (`hidden`).
func _paint_news(hidden := false) -> void:
	for i in TABS.size():
		NewsMarks.paint(_tabs.get_child(i), "book/" + TABS[i])
	if hidden:
		return
	if _steps_shown():
		NewsMarks.paint(_steps_box.get_child(0), "book/items/where_from", "fill")
	if tab == "album":
		_album.paint_news()
	NewsMarks.see("book/" + tab)


## Shows tab `k` (TABS), lit, its list from the top; `under_card`: a card is opened over it at once.
func show_tab(k: String, under_card := false) -> void:
	_saw_rows()
	tab = k
	_light_tabs()
	card = []
	_fill_list()
	_list.scroll_vertical = 0
	if k == "messages":
		_messages.list.scroll_vertical = 0
	if not _portrait and not under_card:
		_show_first()
	_show_sides()
	_paint_news(under_card and _portrait)
	if is_inside_tree() and panel != null:
		fit.call_deferred()


## Wide: the first row's card beside the list, so the card is never empty.
func _show_first() -> void:
	if tab == "album":
		open_card("card", _album.first(), false)
		return
	if tab == "messages":
		_fill_card()
		var to := _messages.first()
		if not to.is_empty():
			open_card(to[0], to[1], false)
		return
	var laid: Array = _laid_of.get(tab, [])
	_fill_card()
	if _steps_shown():
		open_card("item", _steps[0].item, false)
	elif not laid.is_empty():
		open_card(CARD_OF[tab], laid[0][1], false)


# --- What the book holds -------------------------------------------------------

## The recipes shown: the known ones, those nearly known and those a skill's level short.
func _recipe_ids() -> Array:
	return _shown_recipes


## Gathers the recipes shown and those of each thing (see _shown_recipes).
func _gather_recipes() -> void:
	_shown_recipes = []
	_by_thing = {}
	for r: Dictionary in Crafting.RECIPES:
		if _known.has(r.id) or _almost.has(r.id) or _locked.has(r.id):
			_shown_recipes.append(r.id)
			var made := _one(r.makes)
			if not _by_thing.has(made):
				_by_thing[made] = []
			_by_thing[made].append(r.id)
	for made: String in _by_thing:
		# The known first, the rest in the order of the data files.
		var known: Array = _by_thing[made].filter(func(rid: String) -> bool: return _known.has(rid))
		known.append_array(_by_thing[made].filter(func(rid: String) -> bool: return not _known.has(rid)))
		_by_thing[made] = known


## The things that have been in the bag, of the loaded content.
func _item_ids() -> Array:
	var out := []
	for id: String in _knows.seen:
		if Items.has(id):
			out.append(id)
	return out


## The things of the «Вещи» tab: had, or made by a recipe shown (known or nearly),
## each once.
func _things() -> Array:
	var have := {}
	for id: String in _item_ids():
		have[_one(id)] = id
	for rid: String in _recipe_ids():
		var made: String = Crafting.get_recipe(rid).makes
		if Items.has(made) and not have.has(_one(made)):
			have[_one(made)] = made
	return have.values()


## The recipes shown that make thing `id`, the known first.
func _recipes_of(id: String) -> Array:
	return _by_thing.get(_one(id), []).duplicate()


## Thing `id` is only nearly known: never had, no known recipe makes it.
func _dim(id: String) -> bool:
	if _knows.seen.has(id) or _knows.seen.has(_one(id)):
		return false
	for rid: String in _recipes_of(id):
		if _known.has(rid):
			return false
	return true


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


## The rows of tab `k` in their order, gathered once while the book is open.
func ids_of(k: String) -> Array:
	if not _ids_cache.has(k):
		_ids_cache[k] = _gather_ids(k)
	return _ids_cache[k]


func _gather_ids(k: String) -> Array:
	if k == "messages":
		# Told, they are not new.
		return []
	if k == "album":
		return Cards.ALL.map(func(r: Dictionary) -> String: return r.id)
	if k == "world":
		return _world_ids()
	if k == "tips":
		return articles(_knows).filter(func(id: String) -> bool: return tab_of("guide", id) == "tips")
	if GROUPS.has(k):
		return _living_ids(k)
	var ids: Array = _things() if k == "items" else _station_ids()
	var by_kind := {}
	for id: String in ids:
		var kind := Items.category(_item_of(k, id))
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(id)
	var out := []
	for kind: String in Items.CATEGORIES:
		if by_kind.has(kind):
			out.append_array(_by_title(k, by_kind[kind]))
	return out


## The rows `ids` of tab `k` sorted by their titles (each title looked up once).
static func _by_title(k: String, ids: Array) -> Array:
	var titles := {}
	for id: String in ids:
		titles[id] = Lang.t(_title_of(k, id))
	var out := ids.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return titles[a].naturalnocasecmp_to(titles[b]) < 0)
	return out


## The articles open to knowledge `knows` (the `guide` records whose event it lived
## through, or whose rare phenomenon it met: Knowledge.reads), ids in their order.
static func articles(knows) -> Array:
	var open := Content.records("guide").filter(func(r: Dictionary) -> bool: return knows.reads(r))
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	return open.map(func(r: Dictionary) -> String: return r.id)


## The rows of the «Мир» tab: the articles open by their sections (GROUPS), each in its
## order, a row for each skill after the skills' articles.
func _world_ids() -> Array:
	var by := {}
	for id: String in articles(_knows):
		if tab_of("guide", id) != "world":
			continue
		var g := group_of("world", id)
		if not by.has(g):
			by[g] = []
		by[g].append(id)
	var out := []
	for g: String in GROUPS.world:
		out.append_array(by.get(g, []))
		if g == "skills":
			for sk: Dictionary in Skills.ALL:
				out.append(SKILL_ROW + sk.id)
	return out


## The animals or plants known (tab `k`), by their groups, each group by name.
func _living_ids(k: String) -> Array:
	var ids: Array = _knows.creature_ids() if k == "creatures" else _knows.plants.keys()
	var by := {}
	for id: String in ids:
		if _title_of(k, id) == "":
			continue
		var g := group_of(k, id)
		if not by.has(g):
			by[g] = []
		by[g].append(id)
	var out := []
	for g: String in GROUPS[k]:
		if by.has(g):
			out.append_array(_by_title(k, by[g]))
	return out


## The group of row `id` of tab `k`: an item's kind (Items.CATEGORIES); an animal's
## beasts, flyers or swimmers; a plant's kind of record (trees, bushes, plants).
static func group_of(k: String, id: String) -> String:
	if k == "world":
		if id.begins_with(SKILL_ROW):
			return "skills"
		var section := str(Content.find("guide", id).get("section", "world"))
		return section if section in GROUPS.world else "world"
	if k == "tips":
		return "tips"
	if k == "creatures":
		var spec: Dictionary = AiRules.SPECIES.get(id, {})
		if spec.get("flies", false):
			return "flyers"
		if spec.get("swims", false) and not spec.get("ashore", false):
			return "swimmers"
		return "beasts"
	if k == "plants":
		return plant_kind(id)
	return Items.category(_item_of(k, id))


## The kind of records plant `id` is of ("trees", "bushes", "plants"), "" for none.
static func plant_kind(id: String) -> String:
	for kind: String in Knowledge.PLANT_KINDS:
		if not Content.find(kind, id).is_empty():
			return kind
	return ""


## The item a row of tab `k` stands for.
static func _item_of(_k: String, id: String) -> String:
	return id


static func _title_of(k: String, id: String) -> String:
	if CARD_OF[k] == "guide":
		if id.begins_with(SKILL_ROW):
			return str(Skills.BY_ID.get(id.substr(SKILL_ROW.length()), {}).get("title", ""))
		return str(Content.find("guide", id).get("title", ""))
	if k == "creatures":
		return str(AiRules.SPECIES.get(id, {}).get("title", ""))
	if k == "plants":
		return str(Knowledge.plant_record(id).get("title", ""))
	return Items.title(id)


## The marks of row `id` of tab `k` (BookMarks), gathered once while the book is open.
func keys_of(k: String, id: String) -> PackedStringArray:
	if k == "album":
		# These change while the book is open, as cards are put together in it.
		return AlbumGrid.keys(_cards(), id)
	var keys: Dictionary = _keys_cache.get_or_add(k, {})
	if not keys.has(id):
		keys[id] = _gather_keys(k, id)
	return keys[id]


## A recipe known and one short are new apart, an animal or a plant with each fact known of it.
func _gather_keys(k: String, id: String) -> PackedStringArray:
	if k == "messages":
		return []
	if k == "creatures":
		return facts_keys("c:", id, _knows.creature_facts(id))
	if k == "plants":
		return facts_keys("p:", id, _knows.plants.get(id, {}))
	if CARD_OF[k] == "guide":
		# A skill's row is no news: it is there from the start.
		return [] if id.begins_with(SKILL_ROW) else ["g:" + id]
	# A thing: had (a station: named by a recipe shown), and each recipe of it known or nearly.
	var out: PackedStringArray = []
	if _knows.seen.has(id) or k == "stations":
		out.append("i:" + id)
	for rid: String in _recipes_of(id):
		out.append(("r:" if _known.has(rid) else "a:") + rid)
	if out.is_empty():
		out.append("i:" + id)
	return out


## The marks of the facts `facts` known of `id`: "<prefix><id>:<fact>" each.
static func facts_keys(prefix: String, id: String, facts: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for f: String in facts:
		out.append("%s%s:%s" % [prefix, id, f])
	return out


## Every mark the book holds now, for a world to start with (BookMarks.start): every key keys_of gives a row (one missing
## here would keep its row new from the start).
static func all_keys(g) -> PackedStringArray:
	var out := _list_keys(g)
	for id: String in g.character.album.have:
		out.append_array(AlbumGrid.keys(g.character.album, id))
	return out


## Those of the lists alone, which tell whether they still hold (_built_of): the album follows its cards by itself.
static func _list_keys(g) -> PackedStringArray:
	var out: PackedStringArray = []
	var knowledge = g.workshop.knowledge
	for r: Dictionary in knowledge.recipes():
		out.append("r:" + r.id)
	for id: String in knowledge.almost():
		out.append("a:" + id)
	for id: String in knowledge.seen:
		out.append("i:" + id)
	# The stations named by a recipe shown, never had (the «Станки» tab lists them).
	for r: Dictionary in knowledge.recipes():
		if r.at != "":
			out.append("i:" + r.at)
	for id: String in knowledge.almost():
		var at: String = Crafting.get_recipe(id).at
		if at != "":
			out.append("i:" + at)
	# The recipes a skill's level short are shown too, under their things (keys_of: "a:").
	for id: String in knowledge.locked():
		out.append("a:" + id)
		var at: String = Crafting.get_recipe(id).at
		if at != "":
			out.append("i:" + at)
	for id: String in knowledge.creature_ids():
		out.append_array(facts_keys("c:", id, knowledge.creature_facts(id)))
	for id: String in knowledge.plants:
		out.append_array(facts_keys("p:", id, knowledge.plants[id]))
	for id: String in articles(knowledge):
		out.append("g:" + id)
	return out


# --- The list ----------------------------------------------------------------------

## Shows the list of the tab shown, built the first time, filtered by the search; the album in its place on its tab.
func _fill_list() -> void:
	if tab == "album":
		_show_album()
		return
	if tab == "messages":
		_show_messages()
		return
	if not _columns.has(tab):
		_build_list(tab)
	for k: String in _columns:
		_columns[k].visible = k == tab
	rows_box = _columns[tab]
	row_of = _rows_of[tab]
	_show_kinds()
	_filter()


## The player's collectible cards.
func _cards() -> Album:
	return game.character.album


## The album of cards and the page of one, made the first time: they stand in the places of the list and of a card.
func _show_album() -> void:
	if _album == null:
		var album := _cards()
		_album = AlbumGrid.new(album, _knows)
		_album.picked.connect(func(id: String) -> void: go_card("card", id))
		_album.leaving.connect(_saw_rows)
		# What is put together on a card's page is seen as it comes.
		album.changed.connect(func(id: String) -> void:
			if visible and card == ["card", id]:
				_read("card", id))
		_list_side.add_child(_album)
		card_page = AlbumCard.new(album, func(kind: String, args: Array) -> void: game.net.request(kind, args))
		card_page.looked.connect(_look_at_card)
		card_page.made.connect(_look_at_card)
		_card_side.add_child(card_page)
		thing_page = ThingPage.new(_knows)
		thing_page.looked.connect(_look_at_thing)
		_card_side.add_child(thing_page)
	_laid_of["album"] = []
	_album.dots(_fresh.album)


## What was told on the screen, made the first time its tab is shown.
func _show_messages() -> void:
	if _messages == null:
		_messages = MessageList.new(game.hud.messages, self)
		_messages.picked.connect(go_card)
		_list_side.add_child(_messages)
		_messages.fit_height(_tall)


## The pages the book holds by their titles, which is how a message names a thing: title -> [what, id].
func pages() -> Dictionary:
	if _pages.is_empty():
		for k: String in ["world", "plants", "creatures", "stations", "items"]:
			for id: String in ids_of(k):
				_pages[_title_of(k, id)] = [CARD_OF[k], id]
		for rid: String in _recipe_ids():
			var r := Crafting.get_recipe(rid)
			if not _pages.has(r.title):
				_pages[r.title] = ["item", r.makes]
	return _pages


## Whether the book holds the page of `what` `id` (a recipe's is its thing's).
func holds(what: String, id: String) -> bool:
	match what:
		"recipe":
			return Crafting.BY_ID.has(id) and _known.has(id)
		"guide":
			return id in ids_of(tab_of(what, id))
		"card":
			return not Cards.get_record(id).is_empty()
	return false


## The picture of the page of `what` `id`, as large as a row's.
func page_picture(what: String, id: String) -> Texture2D:
	match what:
		"creature":
			return creature_picture(id, ICON)
		"plant":
			return plant_picture(id)
		"guide":
			return article_picture(id)
		"card":
			# As much of it as is there now, in its best grade; the card of a collection's thing (its id) in that of the largest had.
			if Cards.OF.has(id):
				var grade := Specimens.grade(id, int(_knows.records.get(id, 0)))
				return UiAtlas.add(CardMini.front(Cards.of_item(id).id, grade), "book_card:%s:%d" % [id, grade])
			var best := _cards().best(id)
			var parts := Cards.PARTS if best >= 0 else clampi(_cards().parts(id), 1, Cards.PARTS)
			return UiAtlas.add(CardMini.front(id, maxi(best, 0), parts), "book_card:%s:%d:%d" % [id, best, parts])
	return big_icon(card_of(what, id)[1])


## The card of the page on the whole screen (Hud.show_card), the page's own put away meanwhile: one card alive costs a
## phone enough. `made`: how many of it were put together just now, which is shown first.
func _look_at_card(id: String, grade: int, made := 0) -> void:
	var viewer: Control = game.hud.show_card(id, grade, made, func() -> Rect2: return card_page.place_of(id))
	card_page.lend()
	viewer.closed.connect(func() -> void: card_page.take_back(viewer.stage, viewer.landed))


## The same for the card of thing `id` of a collection: its record is told under it.
func _look_at_thing(id: String, grade: int) -> void:
	var record := int(_knows.records.get(id, 0))
	var viewer: Control = game.hud.show_specimen(id, grade, Specimens.told(id, record) if record > 0 else "", 0,
		func() -> Rect2: return thing_page.place_of(id))
	thing_page.lend()
	viewer.closed.connect(func() -> void: thing_page.take_back(viewer.stage, viewer.landed))


## The column of kinds: on the «Вещи» tab only, «Все» and the kinds its list has.
func _show_kinds() -> void:
	_kinds.visible = tab == "items"
	if tab != "items":
		return
	var have := {}
	for strip: Array in _strips_of[tab]:
		have[strip[2]] = true
	var kinds := IconTabs.kinds(have)
	if not kinds[0].has(shown_kind):
		shown_kind = ""
	_kinds.set_tabs(kinds[0], kinds[1], kinds[2])
	_kinds.select(shown_kind)
	_kinds.mark(_new_kinds)


## Builds the column of tab `k`: its strips and its «nothing here» note at once, its rows only
## when they come near the view (_show_rows). A column of every row took ~300 ms on a PC to
## build and ~130 ms to lay out each time it was shown again (611 things), seconds on a phone.
func _build_list(k: String) -> void:
	var column := Control.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var strips: Array = []
	var lower := {}
	var kind := ""
	for id: String in ids_of(k):
		var g := group_of(k, id)
		if g != kind or strips.is_empty():
			kind = g
			# The topics of the tips stand under no strip: the tab names them.
			var strip: Control = _strip(k, g, id) if k != "tips" else Kit.gap(0.0)
			strip.visible = false
			column.add_child(strip)
			strips.append([strip, [], g])
		lower[id] = PullSearch.haystack(_title_of(k, id))
		if k == "tips":
			# A topic is found by the words of its tips.
			for t: Dictionary in Content.find("guide", id).tips:
				lower[id] += "\n" + PullSearch.haystack(t.description)
		strips[-1][1].append(id)
	var none := Kit.caption("[nothing_here_yet]")
	none.custom_minimum_size.y = ROW_H
	none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.text_room(none)
	_place(none, 0.0, ROW_H)
	column.add_child(none)
	if k == "items" and not _steps.is_empty():
		_steps_box = _build_steps()
		column.add_child(_steps_box)
	_holder.add_child(column)
	_columns[k] = column
	_rows_of[k] = {}
	_strips_of[k] = strips
	_lower_of[k] = lower
	_none_of[k] = none
	_laid_of[k] = []
	_near_of[k] = {}


## Row `id` of tab `k`, made the first time it is needed.
func _row_of(k: String, id: String) -> Button:
	var rows: Dictionary = _rows_of[k]
	if rows.has(id):
		return rows[id]
	var b := _pic_row(_picture_of(k, id), Lang.t(_title_of(k, id)), go_card.bind(CARD_OF[k], id),
		(k == "items" or k == "stations") and _dim(id))
	Kit.dot(b, _fresh[k].has(id))
	if k == "creatures":
		_bites_mark(b, id)
	b.visible = false
	rows[id] = b
	_columns[k].add_child(b)
	return b


## Control `c` stretched across its column from `y`, `tall` high.
static func _place(c: Control, y: float, tall: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = y
	c.offset_bottom = y + tall


## Lays out the rows of the tab shown whose title holds the search, the strips over them; the
## rows near the view are shown (_show_rows).
func _filter() -> void:
	var find := _search.words()
	var lower: Dictionary = _lower_of[tab]
	var laid: Array = []
	var y := 0.0
	# The kind chosen on the «Вещи» tab; the search looks through every kind.
	var only := shown_kind if tab == "items" and find == "" else ""
	if _steps_box != null:
		_steps_box.visible = _steps_shown()
		if _steps_box.visible:
			var tall := _steps_box.get_combined_minimum_size().y
			_place(_steps_box, y, tall)
			y += tall + GAP
	for strip: Array in _strips_of[tab]:
		var on: Array = []
		if only != "" and strip[2] != only:
			strip[0].visible = false
			continue
		for id: String in strip[1]:
			if find == "" or lower[id].contains(find):
				on.append(id)
		var s: Control = strip[0]
		s.visible = not on.is_empty()
		if on.is_empty():
			continue
		if _row_tall == 0.0:
			_row_tall = maxf(ROW_H, _row_of(tab, on[0]).get_combined_minimum_size().y)
		if tab != "tips":
			var tall := maxf(Kit.SECTION_H, s.get_combined_minimum_size().y)
			_place(s, y, tall)
			y += tall + GAP
		for id: String in on:
			laid.append([y, id])
			y += _row_tall + GAP
	_laid_of[tab] = laid
	var none: Label = _none_of[tab]
	none.visible = laid.is_empty()
	none.text = "[nothing_found]" if find != "" else "[nothing_here_yet]"
	if laid.is_empty():
		y = ROW_H + GAP
	_columns[tab].custom_minimum_size.y = y - GAP
	# Rows laid out anew stand elsewhere: all hidden, those near the view shown again.
	for id: String in _near_of[tab]:
		_rows_of[tab][id].visible = false
	_near_of[tab] = {}
	_show_rows()


## Whether the nearest steps stand over the list now: on the «Вещи» tab, every kind shown, nothing searched for.
func _steps_shown() -> bool:
	return tab == "items" and shown_kind == "" and _search.words() == "" and not _steps.is_empty()


## The block of the nearest steps (NearestSteps, decision 237): its strip and a row for each.
func _build_steps() -> Control:
	var out := Kit.column(GAP)
	out.add_child(Kit.section("walk_to", "[nearest_steps]", "[nearest_steps]"))
	for s: Dictionary in _steps:
		out.add_child(_step_row(s))
	return out


## The row of step `s`: as the thing's row in the list (its picture dark while no recipe known makes it), with what
## is left under the name; a tap opens the thing's card.
func _step_row(s: Dictionary) -> Button:
	var dim := _dim(s.item)
	var b := _row(s.item, "", go_card.bind("item", s.item), dim)
	b.tooltip_text = ""
	var frame := UiStyle.theme().get_stylebox("normal", "Button")
	var lines := Kit.column(4)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = frame.content_margin_left + ICON + UiStyle.theme().get_constant("h_separation", "Button")
	lines.offset_right = -frame.content_margin_right
	lines.offset_top = frame.content_margin_top
	lines.offset_bottom = -frame.content_margin_bottom
	b.add_child(lines)
	for l: Array in [[Items.title(s.item), UiStyle.MUTED if dim else UiStyle.INK], _step_left(s)]:
		var line := Kit.row(4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if l.size() > 2:
			line.add_child(UiStyle.label(l[2], UiStyle.DANGER))
		var label := UiStyle.label(l[0], l[1])
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if l.size() > 2:
			label.resized.connect(_fit_way.bind(label, s.missing))
		line.add_child(label)
		lines.add_child(line)
	return b


## Label `l` of a step's row tells how thing `key` is come by as fully as it has room for; the card tells the rest.
func _fit_way(l: Label, key: String) -> void:
	l.text = WayWords.hint(key, _knows, l.size.x)


## What is left of step `s`, a line and its colour: only the making, the level still to reach, or the one thing
## missing, named when a recipe known makes it; else a «?» (the third) and how that thing is come by.
func _step_left(s: Dictionary) -> Array:
	if not s.skill.is_empty():
		return [Lang.line("[step_skill]", [Skills.of_role(s.skill[0]).title, str(_knows.skills.best_level_of(s.skill[0])),
			str(s.skill[1])]), UiStyle.ACCENT]
	if s.missing == "":
		return ["[step_ready]", UiStyle.GOOD]
	return [_way_to(s.missing), UiStyle.MUTED] if s.named else [WayWords.hint(s.missing, _knows), UiStyle.MUTED, "?"]


## Shows the rows of the tab shown within a screen of the view (made the first time), hides the
## rest: only those take a part of a frame. The album has none here: it stands in the list's place.
func _show_rows() -> void:
	if not _columns.has(tab):
		return
	var column: Control = _columns[tab]
	# Where the column stands in what the list scrolls (its place there does not move).
	var at := 0.0
	var n: Control = column
	while n.get_parent() != _list and n.get_parent() is Control:
		at += n.position.y
		n = n.get_parent()
	# Half a screen more above and below: a row comes in made, and few rows are shown (a phone's
	# browser looks for the control under the finger's last place among them every frame).
	var seen := maxf(_list.size.y, _tall)
	var top := _list.scroll_vertical - at - 0.5 * seen
	var bottom := _list.scroll_vertical - at + 1.5 * seen
	var laid: Array = _laid_of[tab]
	var was: Dictionary = _near_of[tab]
	var near := {}
	var i := laid.bsearch_custom([top - _row_tall, ""], func(a: Array, b: Array) -> bool: return a[0] < b[0])
	while i < laid.size() and laid[i][0] <= bottom:
		var id: String = laid[i][1]
		var y: float = laid[i][0]
		near[id] = y
		# Placed again only when it came near or the search moved it.
		if was.get(id, -1.0) != y:
			var b := _row_of(tab, id)
			_place(b, y, _row_tall)
			b.visible = true
		i += 1
	for id: String in was:
		if not near.has(id):
			_rows_of[tab][id].visible = false
	_near_of[tab] = near
	var fresh := {}
	for id: String in near:
		if Dot.is_unread(_rows_of[tab][id]):
			fresh[id] = _rows_of[tab][id]
	_sight.watch(fresh)


## The search's words changed, or its field came or went (the list keeps its height: the field
## stands inside it): new words show the rows that hold them from the top.
func _on_search() -> void:
	var w := _search.words()
	if w == _words:
		return
	_words = w
	_saw_rows()
	if w != "" and shown_kind != "":
		# Words searched for look through every kind: «Все» lit.
		shown_kind = ""
		_kinds.select("")
	_filter()
	_list.scroll_vertical = 0


func _on_scrolled(_v: float) -> void:
	_show_rows()


## The strip over group `g` of tab `k`, whose first row is `first`.
static func _strip(k: String, g: String, first: String) -> HBoxContainer:
	if k == "creatures":
		return Kit.section(creature_picture(first, STRIP_ICON), GROUP_TITLES[g], GROUP_TITLES[g])
	if GROUPS.has(k):
		return Kit.section(GROUP_ICONS[g], GROUP_TITLES[g], GROUP_TITLES[g])
	return Kit.section(_kind_icon(g), Items.CATEGORIES[g], Items.CATEGORIES[g])


## The picture of row `id` of tab `k`.
static func _picture_of(k: String, id: String) -> Texture2D:
	if CARD_OF[k] == "guide":
		return _boxed(article_picture(id))
	if k == "creatures":
		return creature_picture(id, ICON)
	if k == "plants":
		return plant_picture(id)
	return big_icon(_item_of(k, id))


## Picture `t` in the middle of a row's square (ICON): the articles' things and interface icons are of
## several sizes, and their names stand in one line.
static func _boxed(t: Texture2D) -> Texture2D:
	var at := t as AtlasTexture
	var room := Vector2(ICON, ICON) - t.get_size()
	if at == null or room.x < 0.0 or room.y < 0.0 or room == Vector2.ZERO:
		return t
	var key := "boxed:%d" % t.get_instance_id()
	if not _pictures.has(key):
		var box := AtlasTexture.new()
		box.atlas = at.atlas
		box.region = at.region
		box.margin = Rect2((room * 0.5).floor(), room)
		_pictures[key] = box
	return _pictures[key]


static func _kind_icon(k: String) -> Texture2D:
	var first := Items.of_category(k)
	return ItemIcons.of_item(first) if first != "" else UiStyle.icon("all")


## A row: the picture of item `item` (dark: `dim`) and `title`; a tap does `action`.
func _row(item: String, title: String, action: Callable, dim := false) -> Button:
	return _pic_row(big_icon(item), title, action, dim)


## A row: picture `pic` (dark: `dim`) and `title`; a tap does `action`.
func _pic_row(pic: Texture2D, title: String, action: Callable, dim := false) -> Button:
	var b := Kit.button(title, action, 0, ROW_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = pic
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
		b.tooltip_text = "[not_had_yet_see_card]"
	return b


## Item `id`'s icon at twice its size, kept.
static func big_icon(id: String) -> Texture2D:
	if not _big.has(id):
		var img: Image = ItemIcons.image_of(id)
		if img == null:
			return ItemIcons.of_item(id)
		img = img.duplicate()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		# Into the interface's atlas, so the rows' pictures draw in one call (UI-101).
		_big[id] = UiAtlas.add(img, "book_big:" + id)
	return _big[id]


## Animal `id`'s picture, the first frame of its side view cut to what is drawn, scaled by
## whole steps up to `most` pixels (down to it when larger), kept.
static func creature_picture(id: String, most: int) -> Texture2D:
	var key := "%s@%d" % [id, most]
	if _pictures.has(key):
		return _pictures[key]
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	var frame := CreaturePictures.portrait(spec)
	if frame == null:
		return UiStyle.icon(GROUP_ICONS[group_of("creatures", id)])
	var side := maxi(frame.get_width(), frame.get_height())
	if side <= most:
		var times := maxi(1, most / side)
		frame.resize(frame.get_width() * times, frame.get_height() * times, Image.INTERPOLATE_NEAREST)
	else:
		frame.resize(maxi(1, frame.get_width() * most / side), maxi(1, frame.get_height() * most / side),
			Image.INTERPOLATE_NEAREST)
	_pictures[key] = UiAtlas.add(frame, "book:" + key)
	return _pictures[key]


## Article `id`'s picture (a skill's row: SKILL_ROW, the skill's thing).
static func article_picture(id: String) -> Texture2D:
	if id.begins_with(SKILL_ROW):
		return record_picture(Skills.BY_ID.get(id.substr(SKILL_ROW.length()), {}), "star")
	return record_picture(Content.find("guide", id))


## The picture `rec` (an article, a skill, a tip) names: its thing's icon, else its interface icon
## (`none` without one) or a picture of the body's state (ItemIcons.UI), at twice their size.
static func record_picture(rec: Dictionary, none := "") -> Texture2D:
	if Items.has(str(rec.get("item", ""))):
		return big_icon(rec.item)
	return ui_picture(str(rec.get("icon", none)))


## Interface icon or picture of the body's state `name` at twice its size, kept.
static func ui_picture(name: String) -> Texture2D:
	if name in ItemIcons.UI and not UiStyle.has_icon(name):
		var key_ui := "@ui:" + name
		if not _pictures.has(key_ui):
			var pic := Pictures.image_of(load(ItemIcons.ui_path(name)))
			pic.convert(Image.FORMAT_RGBA8)
			pic.resize(pic.get_width() * 2, pic.get_height() * 2, Image.INTERPOLATE_NEAREST)
			_pictures[key_ui] = UiAtlas.add(pic, "book:" + key_ui)
		return _pictures[key_ui]
	if not UiStyle.has_icon(name):
		name = "ask"
	var key := "@" + name
	if not _pictures.has(key):
		# An icon is a region of the interface's atlas: its own pixels (UiStyle.image_of).
		var img: Image = UiStyle.image_of(UiStyle.icon(name)).duplicate()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## Plant `id`'s picture: the icon of the first thing it gives (its seed, its bush to plant,
## what it is cut for), the strip's picture of its kind without one.
static func plant_picture(id: String) -> Texture2D:
	for item: String in plant_gives(id):
		return big_icon(item)
	return UiStyle.icon(GROUP_ICONS.get(plant_kind(id), "tree"))


## The picture on plant `id`'s card: a tree's or a bush's own (trees.yaml, bushes.yaml `book`,
## shot in the game, the user 2026-12-05), a herb's as the game draws it (plant_drawn), else
## its row's (plant_picture).
static func plant_head(id: String) -> Texture2D:
	var kind := plant_kind(id)
	if kind == "plants":
		var drawn := plant_drawn(id)
		return drawn if drawn != null else plant_picture(id)
	if kind != "trees" and kind != "bushes":
		return plant_picture(id)
	var key := "head:" + id
	if not _pictures.has(key):
		var rec := Content.find(kind, id)
		var img: Image = null
		if str(rec.get("book", "")) != "":
			img = Content.picture(Content.asset(rec, str(rec.book)))
		if img == null:
			return plant_picture(id)
		if img.is_compressed():
			img.decompress()
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## Herb `id` as the game draws it, cut from the plants' texture (PixelTextures.build_plants):
## a mod's plant its fullest frame (a crop ripe, a sapling grown, clover in flower), the
## engine's a few of its looks side by side; null for none. Kept.
static func plant_drawn(id: String) -> Texture2D:
	var key := "drawn:" + id
	if not _pictures.has(key):
		var img := plant_image(id)
		if img == null:
			return null
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## The picture of plant_drawn, null for none.
static func plant_image(id: String) -> Image:
	if _plant_atlas == null:
		_plant_atlas = PixelTextures.image_of(PixelTextures.build_plants())
	var kind := Plants.kind_of(id)
	var columns: Array = []
	if BUILT_IN.has(kind):
		for k: int in BUILT_IN[kind]:
			columns.append([k])
	for c: Dictionary in Plants.CUSTOM:
		if c.id != id:
			continue
		var across: int = c.get("across", 1)
		var best := -1
		var most := 0
		for f in int(c.frames):
			var first: int = PixelTextures.PLANTS + int(c.first) + f * across
			var n := _opaque(PixelTextures.plant_cut(_plant_atlas, first, across))
			if n >= most:
				best = f
				most = n
		var frame: Array = []
		for k in across:
			frame.append(PixelTextures.PLANTS + int(c.first) + best * across + k)
		columns.append(frame)
	if columns.is_empty():
		return null
	var w := 0
	for frame: Array in columns:
		w += frame.size() * PixelTextures.PLANT_W
	var img := Image.create_empty(w, PixelTextures.PLANT_H, false, Image.FORMAT_RGBA8)
	var x := 0
	for frame: Array in columns:
		for k: int in frame:
			img.blit_rect(_plant_atlas, Rect2i(PixelTextures.plant_at(k), Vector2i(PixelTextures.PLANT_W, PixelTextures.PLANT_H)),
				Vector2i(x, 0))
			x += PixelTextures.PLANT_W
	if kind in MASKED:
		for py in img.get_height():
			for px in img.get_width():
				var c := img.get_pixel(px, py)
				if c.a > 0.0:
					img.set_pixel(px, py, GRASS_FOOT.lerp(GRASS_TIP, c.r))
	var used := img.get_used_rect()
	return img.get_region(used) if used.size.x > 0 else null


## How many pixels of `img` are drawn.
static func _opaque(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				n += 1
	return n


## The things plant `id` gives (SOURCES of its kind of record), each once.
static func plant_gives(id: String) -> Array:
	var kind := plant_kind(id)
	var out := []
	if kind == "":
		return out
	var rec := Content.find(kind, id)
	for field: String in SOURCES[kind]:
		for item: String in Content.named(rec, field):
			if Items.has(item) and not item in out:
				out.append(item)
	return out


# --- The card ----------------------------------------------------------------------

## Shows the card of `what` ("recipe", "item", "creature", "plant") `id`: in the list's
## place when upright. `picked` by the player, not the first one's, shown beside a list by itself.
func open_card(what: String, id: String, picked := true) -> void:
	card = card_of(what, id)
	what = card[0]
	id = card[1]
	_read(what, id, picked)
	_fill_card()
	_card_scroll.scroll_vertical = 0
	_show_sides()
	if is_inside_tree():
		fit.call_deferred()
		if what == "guide":
			_to_next_step()


## The first day's card opens with its next milestone in sight (FirstDayRows.NEXT): scrolled to where it ends below
## the view.
func _to_next_step() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var next := card_box.find_child(FirstDayRows.NEXT, true, false) as Control
	if next == null:
		return
	var top := next.global_position.y - card_box.global_position.y
	var k := card_box.get_global_transform().get_scale().y
	if top / k + next.size.y > _card_scroll.size.y:
		_card_scroll.scroll_vertical = floori(top / k)


## The card of `what` `id` was opened: what it holds is no longer new, and one `picked` by the player has no «?» by the
## name that leads to it elsewhere (BookMarks.visited).
func _read(what: String, id: String, picked := true) -> void:
	var keys := keys_of(tab_of(what, id), id)
	var fresh := marks.any_new(keys)
	var page := BookMarks.page(what, id) if picked else ""
	if fresh or page != "" and not marks.visited(page):
		marks.read_all(keys, page)
	if fresh:
		_mark_new()


## The list shown goes (another tab, kind or words picked, the book closed): its new rows that the player saw (_sight)
## are no longer new. A card opened in the list's place upright is not the list left: back from it, the other new
## rows still have their dots.
func _saw_rows() -> void:
	var keys: PackedStringArray = []
	for id: String in _sight.take() if tab != "album" or _album == null else _album.saw():
		keys.append_array(keys_of(tab, id))
	if not keys.is_empty():
		marks.read_all(keys)
		_mark_new()


## The dots of what is new: on the tabs, the kinds of things and the rows made (one made later has its own,
## _row_of). A row's only goes out: what comes new while the book is closed makes the book anew (_built_of).
func _mark_new() -> void:
	_new_kinds = {}
	for i in TABS.size():
		var k: String = TABS[i]
		var fresh := {}
		for id: String in _fresh[k] if _fresh.has(k) else ids_of(k):
			if marks.any_new(keys_of(k, id)):
				fresh[id] = true
				if k == "items":
					# «Все» ("") leads to every kind.
					_new_kinds[group_of(k, id)] = true
					_new_kinds[""] = true
		_fresh[k] = fresh
		Kit.dot(_tabs.get_child(i), not fresh.is_empty())
		var rows: Dictionary = _rows_of.get(k, {})
		for id: String in rows:
			if Dot.is_unread(rows[id]):
				Kit.dot(rows[id], fresh.has(id))
	_kinds.mark(_new_kinds)
	if _album != null:
		_album.dots(_fresh.album)


func _fill_card() -> void:
	Kit.clear(card_box)
	if card.is_empty():
		return
	if card[0] == "card":
		_album.choose(card[1] if not _portrait else "")
		if Cards.OF.has(card[1]):
			thing_page.show_card(card[1])
			thing_page.layout(_side, _tall)
			return
		card_page.show_card(card[1])
		card_page.layout(_side, _tall)
		return
	match card[0]:
		"creature":
			_creature_card(card[1])
		"plant":
			_plant_card(card[1])
		"guide":
			_article_card(card[1])
		"message":
			_message_card(card[1])
		_:
			_item_card(card[1])


## The card of message `no` (MessageLog) that names several pages: when it was told and a row for each, of what came into
## the bag with how many.
func _message_card(no: String) -> void:
	var e := _messages.entry(int(no))
	if e.is_empty():
		return
	var got: bool = e.kind == MessageLog.GOT
	_head_pic(ui_picture("take" if got else "hammer"), "[notices_got]" if got else "[notices_recipes]")
	_note(MessageList.day_of(floori(e.at), floori(_messages.log.now())) + ", " + MessageList.time_of(e))
	for title: String in e.got:
		var page: Array = pages().get(title, [])
		var text := "%s ×%d" % [Lang.t(title), e.got[title]]
		if page.is_empty():
			_note(text)
		else:
			card_box.add_child(_pic_row(page_picture(page[0], page[1]), text, go_card.bind(page[0], page[1])))
	for page: Array in _messages.pages_of(e) if not got else []:
		var item: String = card_of(page[0], page[1])[1]
		var title: String = Crafting.get_recipe(page[1]).title if page[0] == "recipe" else Items.title(item)
		card_box.add_child(_row(item, title, go_card.bind("item", item)))


## The head of a card: the picture (dark: `dim`) and the name.
func _head(item: String, title: String, dim := false) -> void:
	_head_pic(big_icon(item), title, dim)


## The head of a card: picture `texture` (dark: `dim`) in a square of 2×2 bag slots, by
## whole steps as large as fits in it, and the name.
func _head_pic(texture: Texture2D, title: String, dim := false) -> void:
	var row := Kit.row(6)
	var square := PanelContainer.new()
	square.add_theme_stylebox_override("panel", UiStyle.slot())
	square.custom_minimum_size = Vector2(HEAD, HEAD)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var middle := CenterContainer.new()
	square.add_child(middle)
	var pic := TextureRect.new()
	pic.texture = texture
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var side := maxi(1, maxi(texture.get_width(), texture.get_height()))
	var times := maxi(1, (HEAD - 2 * HEAD_PAD) / side)
	pic.custom_minimum_size = Vector2(texture.get_width(), texture.get_height()) * times
	if dim:
		pic.modulate = SILHOUETTE
	middle.add_child(pic)
	row.add_child(square)
	var name := UiStyle.label(title, UiStyle.ACCENT)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	card_box.add_child(row)


func _facts(groups: Array) -> void:
	var facts := FactChips.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_box.add_child(facts)
	facts.show_groups(groups)


## How wide a row of a card stands while the card scrolls: a row that asks for more widens the window.
func _card_room() -> float:
	return _side - 2 * UiStyle.BAR_GAP


func _note(text: String, color := UiStyle.MUTED) -> void:
	var l := Kit.note(text, 0.0, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _card_room()
	Kit.text_room(l)
	card_box.add_child(l)


## A strip and a row for the product of each recipe of `ids` (known first, then those nearly
## known, dark), each product once; a row opens the product's card.
func _product_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _known.has(a) and not _known.has(b))
	card_box.add_child(Kit.section("hammer", title, title))
	var done := {}
	for id: String in ids:
		var r := Crafting.get_recipe(id)
		if done.has(_one(r.makes)):
			continue
		done[_one(r.makes)] = true
		card_box.add_child(_row(r.makes, Lang.t(Items.title(r.makes)), go_card.bind("item", r.makes), _dim(r.makes)))


## A strip and a row for each item of `ids`.
func _item_rows(title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	card_box.add_child(Kit.section("bag", title, title))
	for id: String in ids:
		card_box.add_child(_row(id, Lang.t(Items.title(id)), go_card.bind("item", id)))


## Recipe `id` told whole in a thing's card, as the craft tab tells it: what it takes, where,
## with what, how long, how many it makes and what else; a thing missing is a «?», with a line on how to come by it.
func _recipe_block(id: String) -> void:
	var r := Crafting.get_recipe(id)
	# Of what is still missing the book names only what a recipe known makes; the rest is a «?» with its way.
	var missing: Array = _almost.get(id, [])
	var needs := []
	for key: String in Crafting.takes(r):
		var n: int = r.needs.get(key, r.get("any", {}).get(key.trim_prefix(Crafting.GROUP), 0))
		if key in missing and not _named(key):
			needs.append([null, "?", true, _way_to(key)])
		else:
			needs.append([_need_icon(key), "%d" % n, key in missing, Lang.t(Crafting.need_title(key))])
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
	# How many it makes, when more than one (its facts are the card's own).
	var made := []
	if r.count > 1:
		made.append([ItemIcons.of_item(r.makes), "%d" % r.count, false, Lang.t(Items.title(r.makes))])
	# The skill level it opens at (decision 202): a star with the level, red while short.
	var skill := []
	var opener := Skills.of_role(Crafting.skill_role(r))
	if int(r.get("level", 0)) > 0 and not opener.is_empty():
		skill.append([UiStyle.icon("star"), "%d" % r.level, _locked.has(id), Lang.t(opener.title)])
	_facts([["[materials]", needs], ["[where]", at], ["[with]", tools],
		["[time]", time], ["[book_skill]", skill], ["[product]", made], ["[byproduct_n2]", also]])
	for key: String in missing:
		_missing_line(key)
	if _locked.has(id):
		_note(Lang.f("[needs_skill]", [opener.title, int(r.level)]))


## A line on thing `key` (Crafting.takes), never had, under the recipe that takes it: beside the mark it has among the
## recipe's materials, how to come by it.
func _missing_line(key: String) -> void:
	var line := Kit.row(MARK_GAP)
	var mark := FactChips.well([_need_icon(key), "", true, ""] if _named(key) else [null, "?", true, ""])
	# As wide with a «?» as with a picture: the words of several lines begin under one another.
	mark.custom_minimum_size.x = MARK
	mark.get_child(0).alignment = BoxContainer.ALIGNMENT_CENTER
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	var words := Kit.note(_way_to(key), _card_room() - MARK - MARK_GAP, UiStyle.INK)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	card_box.add_child(line)


## How thing `key` (Crafting.takes), never had, is come by: made first by a recipe known, or found in the world.
func _way_to(key: String) -> String:
	if _named(key):
		return Lang.f("[step_first]", [Lang.t(Crafting.need_title(key))])
	return WayWords.hint(key, _knows)


## Whether the book names thing `key` (Crafting.takes) though it was never had: a recipe known makes it.
func _named(key: String) -> bool:
	return Crafting.items_for(key).any(func(item: String) -> bool: return not _dim(item))


static func _need_icon(key: String) -> Texture2D:
	return ItemIcons.of_group(key.trim_prefix(Crafting.GROUP)) if key.begins_with(Crafting.GROUP) else ItemIcons.of_item(key)


## The things recipes `ids` take, each a row to its card: their stations and materials;
## never thing `id` itself, nor a missing one the book does not name (_named).
func _ingredient_rows(id: String, ids: Array) -> void:
	var things := []
	for rid: String in ids:
		var r := Crafting.get_recipe(rid)
		var missing: Array = _almost.get(rid, [])
		for item: String in [r.at] + r.needs.keys():
			if item != "" and Items.has(item) and not item in things and _one(item) != _one(id) \
					and (not item in missing or _named(item)):
				things.append(item)
	_item_rows("[book_things_in_it]", things)


func _item_card(id: String) -> void:
	var dim := _dim(id)
	_head(id, Lang.t(Items.title(id)), dim)
	if not dim:
		_facts(FactChips.item_groups(id, 1))
	var kind: String = Items.get_item(id).get("tool", "none")
	if TOOL_DOES.has(kind):
		_note(TOOL_DOES[kind])
	# The skill whose work this tool does (decision 202): it grows as the tool is used.
	var led := Skills.of_role(Tools.ROLE_OF.get(kind, ""))
	if not led.is_empty():
		_note(Lang.f("[book_tool_skill_s]", [Lang.t(led.title)]))
	_ways_rows(id)
	var deep: int = Items.get_item(id).get("found_below", 0)
	if deep > 0:
		var metres := deep * WorldData.CELL
		_note(Lang.f("[only_deep_underground_s_m]", [str(int(metres)) if is_equal_approx(metres, roundf(metres)) else str(metres)]))
	if float(Items.get_item(id).get("burrows", 0.0)) > 0.0:
		_note(Lang.t("[dug_where_sand_bubbles]"))
	# How it is made: each recipe whole (the known first), then what they take.
	var makes := _recipes_of(id)
	if not makes.is_empty():
		card_box.add_child(Kit.section("hammer", "[how_it_is_made]", "[how_it_is_made]"))
		for rid: String in makes:
			if rid != makes[0]:
				card_box.add_child(Kit.gap(4))
			_recipe_block(rid)
		_ingredient_rows(id, makes)
	var uses := []
	var here := []
	for rid: String in _recipe_ids():
		var r := Crafting.get_recipe(rid)
		if _one(r.makes) == _one(id):
			continue
		if r.at != "" and _one(r.at) == _one(id):
			here.append(rid)
		elif r.needs.has(id) or (kind != "none" and kind in r.tools):
			if not id in _almost.get(rid, []):
				uses.append(rid)
		else:
			# Taken as one of a group (any fish): unless that group is the thing still missing.
			for g: String in r.get("any", {}):
				if Items.in_group(g).has(_one(id)) and not Crafting.GROUP + g in _almost.get(rid, []):
					uses.append(rid)
					break
	_lead_rows(id)
	_product_rows("[made_here]", here)
	_product_rows("[what_it_is_for]", uses)


## The strip «Где взять» and every way to item `id` but its recipes (ContentWays.to_item), a line or a row
## each, in the order the ways come: a thing it comes from is a row (its picture, «Бродит в бочке из: сок»,
## a tap opens its card), the world's records that give it one line («Копают: песок, глина»).
func _ways_rows(id: String) -> void:
	var ways: RefCounted = ContentWays.shared()
	var by := {}
	var order := []
	for w: Dictionary in ways.to_item(id):
		if not WayWords.TEXTS.has(w.via) and not WayWords.ALONE.has(w.via):
			continue
		if not by.has(w.via):
			by[w.via] = []
			order.append(w.via)
		if w.from != "" and not w.from in by[w.via]:
			by[w.via].append(w.from)
	if order.is_empty():
		return
	card_box.add_child(Kit.section("take", "[where_to_get]", "[where_to_get]"))
	var shown := []
	for via: String in order:
		if not WayWords.TEXTS.has(via):
			_note(Lang.t(WayWords.ALONE[via]))
			continue
		var names := []
		var rows := 0
		# Past WAY_ROWS things (every food rots into rot) they are named in a line, as the world's records are.
		var as_rows: bool = by[via].filter(func(f: String) -> bool: return WayWords.thing_of(f) != "").size() <= WAY_ROWS
		for from: String in by[via]:
			var thing := WayWords.thing_of(from)
			if thing != "" and as_rows:
				# Two things of one name (two bottles with a note) are one row.
				var text := Lang.f(WayWords.TEXTS[via], [Lang.t(Items.title(thing))])
				if not text in shown:
					shown.append(text)
					card_box.add_child(_row(thing, text, go_card.bind("item", thing), _dim(thing)))
				rows += 1
				continue
			var title := Lang.t(Items.title(thing)) if thing != "" else Lang.t(str(ways.records.get(from, {}).get("title", "")))
			if title != "" and not title in names:
				names.append(title)
		if names.size() > WAY_NAMES:
			names = names.slice(0, WAY_NAMES) + ["…"]
		if not names.is_empty():
			_note(Lang.f(WayWords.TEXTS[via], [", ".join(names)]))
		elif rows == 0 and WayWords.ALONE.has(via):
			_note(Lang.t(WayWords.ALONE[via]))


## The strip «Во что превращается» and a row for each thing item `id` turns into or gives by a way of its own
## (ContentWays.item_leads: juice ferments into cider, a bottle is filled), a tap opens its card.
func _lead_rows(id: String) -> void:
	var rows := []
	for w: Dictionary in ContentWays.shared().item_leads(id):
		var thing := WayWords.thing_of(w.to)
		if thing != "" and LEAD_TEXTS.has(w.via) and not [w.via, thing] in rows:
			rows.append([w.via, thing])
	if rows.is_empty():
		return
	card_box.add_child(Kit.section("go", "[what_it_becomes]", "[what_it_becomes]"))
	for r: Array in rows:
		card_box.add_child(_row(r[1], Lang.f(LEAD_TEXTS[r[0]], [Lang.t(Items.title(r[1]))]),
			go_card.bind("item", r[1]), _dim(r[1])))


## The titles of biomes `ids` there are, in one line.
static func _lands_of(ids: Array) -> String:
	var out := []
	for b: String in ids:
		var rec := Content.find("biomes", b)
		if not rec.is_empty():
			out.append(Lang.t(rec.title))
	return ", ".join(out)


## Whether the young one of kind `id` is born, not hatched: its mother carries it (`bears_days`).
static func _is_born(id: String) -> bool:
	for kind: String in AiRules.SPECIES:
		if AiRules.SPECIES[kind].young == id and AiRules.SPECIES[kind].bears_days > 0.0:
			return true
	return false


## The card of animal `id`: what each way it was met told (Knowledge.creature_facts).
func _creature_card(id: String) -> void:
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	var facts: Dictionary = _knows.creature_facts(id)
	_head_pic(creature_picture(id, PICTURE), Lang.t(spec.get("title", "")))
	var lands := _lands_of(spec.get("biomes", []))
	# The phenomena that bring it overhead, for a bird of passage: none of it lives here.
	var flights: Array = Phenomena.BROUGHT.get(id, []).map(Phenomena.get_record).filter(func(r: Dictionary) -> bool: return id in r.get("flocks", []))
	if lands == "" and not spec.get("grows_to", []).is_empty():
		# A young one of the yard: none lives in the wild (a calf does, in its herd).
		_note("[book_born_in_a_yard]" if _is_born(id) else "[book_hatches_in_a_yard]")
	elif flights.is_empty():
		_note(Lang.f("[book_lives_in_s]", [lands]) if lands != "" else "[book_lives_everywhere]")
	else:
		_note(Lang.f("[book_flies_over_s]", [lands]) if lands != "" else "[book_flies_over_every_land]")
		_note(Lang.f("[book_season_s]", [", ".join(flights.map(func(r: Dictionary) -> String: return Lang.t(SEASON_WORDS[r.season])))]))
	var rare := _lands_of(spec.get("strays_to", []))
	if rare != "":
		_note(Lang.f("[book_strays_to_s]", [rare]))
	if flights.is_empty():
		_note({"day": "[book_about_by_day]", "night": "[book_about_by_night]"}.get(spec.get("active", "any"),
			"[book_about_day_and_night]"))
	if facts.has("bit"):
		_note("[book_it_butts]" if spec.get("patient", false) else "[book_it_bites]", UiStyle.DANGER)
	if facts.has("fled"):
		_note("[book_it_runs_from_people]")
	var gives := []
	if facts.has("killed") and Items.has(str(spec.get("carcass", ""))):
		gives.append(spec.carcass)
	if facts.has("tamed"):
		# What it gives kept in a yard: eggs, feathers, wool, milk, droppings.
		for field: String in ["lays", "sheds", "wool", "milk", "dung"]:
			if Items.has(str(spec.get(field, ""))):
				gives.append(spec[field])
	elif not flights.is_empty() and _knows.seen.has(Items.canon(str(spec.get("sheds", "")))):
		# What lies where a flock rested, once it was in the bag.
		gives.append(spec.sheds)
	_item_rows("[book_what_it_gives]", gives)
	if facts.has("caught"):
		var caught := []
		for field: String in ["catch", "trapped"]:
			var thing := str(spec.get(field, ""))
			if thing != "" and Items.has(thing):
				_note("[book_caught_on_a_line]" if field == "catch" else "[book_caught_in_a_trap]")
				caught.append(thing)
		_item_rows("[book_what_is_caught]", caught)
	_fish_hours(id, spec, facts)
	if facts.has("tamed"):
		var food := []
		for item: String in spec.get("tame_food", []):
			if Items.has(item):
				food.append(item)
		_item_rows("[book_eats_from_a_hand]", food)
	# A bird snare (a `trap_picky` trap) that catches it, once the snare has been in the bag: its bait.
	var snare := str(spec.get("trap_in", ""))
	if snare != "" and Items.has(snare) and Items.get_item(snare).get("trap_picky", false) and _knows.seen.has(Items.canon(snare)):
		_note("[book_caught_in_a_snare]")
		var bait := []
		for item: String in spec.get("trap_bait", []):
			if Items.has(item):
				bait.append(item)
		_item_rows("[book_snare_bait]", bait)
	if facts.size() < 3:
		_note("[book_meet_it_more]")


## A fish's hours and seasons of biting on its card (spec `bites`, `seasons`), once caught;
## «bites now» when it does; the heaviest one the player pulled out.
func _fish_hours(id: String, spec: Dictionary, facts: Dictionary) -> void:
	if str(spec.get("catch", "")) == "" or not spec.get("swims", false):
		return
	if not facts.has("caught"):
		_note("[book_catch_it_to_learn]")
		return
	var parts := []
	for p: String in spec.get("bites", []):
		parts.append(Lang.t(BITE_PARTS.get(p, p)))
	_note(Lang.f("[book_bites_s]", [", ".join(parts)]) if not parts.is_empty() else "[book_bites_any_hour]", UiStyle.INK)
	var seasons := []
	for p: String in spec.get("seasons", []):
		seasons.append(Lang.t(SEASON_WORDS.get(p, p)))
	if Phenomena.BROUGHT.has(id):
		# It is about only while the phenomenon that brings it runs.
		seasons = Phenomena.BROUGHT[id].map(func(p: String) -> String: return Lang.t(Phenomena.get_record(p).get("title", "")))
	_note(Lang.f("[book_season_s]", [", ".join(seasons)]) if not seasons.is_empty() else "[book_all_year]", UiStyle.INK)
	if _bites_now(id):
		_note("[book_bites_now]", UiStyle.GOOD)
	# The heaviest of the kind pulled out (Knowledge.records, backlog 2г item 16).
	var best := int(_knows.records.get(Items.get_item(str(spec.catch)).id, 0)) if Items.has(str(spec.catch)) else 0
	if best > 0:
		_note(Lang.f("[book_your_record]", [best / 1000.0]), UiStyle.INK)


## Whether animal `id` is a fish caught before that bites now (Fishing.bites_now).
func _bites_now(id: String) -> bool:
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	return spec.get("swims", false) and str(spec.get("catch", "")) != "" \
			and _knows.creature_facts(id).has("caught") and Fishing.bites_now(spec, game.clock)


## Row `b` of animal `id`: a «bites now» word at its right end while a fish caught before bites.
func _bites_mark(b: Button, id: String) -> void:
	if not _bites_now(id):
		return
	var l := UiStyle.label("[book_bites_now_short]", UiStyle.GOOD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.offset_left = -WIDTH * 0.5
	l.offset_right = -18
	l.offset_top = 0
	l.offset_bottom = 0
	b.add_child(l)


## The card of plant `id`: once gathered, what it gives.
func _plant_card(id: String) -> void:
	var rec := Knowledge.plant_record(id)
	_head_pic(plant_head(id), Lang.t(rec.get("title", "")))
	if _knows.plants.get(id, {}).has("gathered"):
		_item_rows("[book_what_it_gives]", plant_gives(id))
		# A tree whose stump grows back (trees.yaml `stump_sprouts`, ActionsNature.sprout_stumps).
		if float(rec.get("stump_sprouts", 0.0)) > 0.0:
			_note("[book_stump_sprouts]", UiStyle.INK)
	else:
		_note("[book_gather_it_to_learn]")


## The card of article `id`: its picture, its title and its text (a skill's row: the
## skill's card).
func _article_card(id: String) -> void:
	if id.begins_with(SKILL_ROW):
		_skill_card(id.substr(SKILL_ROW.length()))
		return
	var rec := Content.find("guide", id)
	_head_pic(article_picture(id), Lang.t(rec.get("title", "")))
	if str(rec.get("description", "")) != "":
		_note(str(rec.description), UiStyle.INK)
	if not rec.get("steps", []).is_empty():
		card_box.add_child(FirstDayRows.build(self, _side))
	if rec.get("opens", "") == "insect":
		_insect_rows()
	var tips: Array = rec.get("tips", [])
	if not tips.is_empty():
		var rows := Kit.column(TIP_GAP)
		card_box.add_child(rows)
		for t: Dictionary in tips:
			rows.add_child(_tip_row(t))


## The row of tip `t` (of an article's `tips`): its picture in a small slot and its words.
func _tip_row(t: Dictionary) -> HBoxContainer:
	var row := Kit.row(6)
	var slot := PanelContainer.new()
	slot.add_theme_stylebox_override("panel", UiStyle.slot())
	slot.custom_minimum_size = Vector2(TIP_SLOT, TIP_SLOT)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.texture = record_picture(t)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	slot.add_child(pic)
	row.add_child(slot)
	var words := Kit.note(t.description, _card_room() - TIP_SLOT - 6, UiStyle.INK)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	return row


## The insects caught (the items with `insect` that have been in the bag), a row each, and how many of all there
## are caught (the article on insects, backlog 2г item 12): the ones not caught yet are not named.
func _insect_rows() -> void:
	var all: Array = []
	var caught: Array = []
	for i: String in Items.IDS:
		if Items.get_item(i).get("insect", false):
			all.append(i)
			if _knows.seen.has(i):
				caught.append(i)
	_item_rows("[book_insects_caught]", caught)
	_note(Lang.f("[book_insects_of]", [caught.size(), all.size()]), UiStyle.INK)


## The card of skill `id`: what it is, how it grows, the character's level and what it does
## now, and how it fades unused (the last level is not told: the user's pick 2026-12-07).
func _skill_card(id: String) -> void:
	var sk: Dictionary = Skills.BY_ID.get(id, {})
	if sk.is_empty():
		return
	_head_pic(article_picture(SKILL_ROW + id), Lang.t(sk.title))
	if str(sk.get("description", "")) != "":
		_note(str(sk.description), UiStyle.INK)
	if str(sk.get("grows", "")) != "":
		card_box.add_child(Kit.section("up", "[book_skill_grows]", "[book_skill_grows]"))
		_note(str(sk.grows), UiStyle.INK)
	var skills = game.character.skills
	var level: int = skills.level(id)
	card_box.add_child(Kit.section("person", "[book_skill_yours]", "[book_skill_yours]"))
	var now := Lang.f("[book_skill_level]", [level, int(sk.levels)])
	if Skills.is_hand(sk):
		# A mastery by the hallmark its hand puts on things now.
		var hallmark := Lang.t(Hallmarks.title(level))
		now = hallmark.left(1).to_upper() + hallmark.substr(1) + "\n" + now
	if level < int(sk.levels):
		now += Lang.f("[to_the_next]", [floori(skills.progress(id) * 100.0)])
	if skills.best_level(id) > level:
		now += Lang.f("[best_level_n]", [skills.best_level(id)])
	_note(now + SkillEffects.lines(sk, level), UiStyle.INK)
	var opens := skill_opens(sk, _knows.seen)
	if opens != "":
		card_box.add_child(Kit.section("star", "[book_skill_opens]", "[book_skill_opens]"))
		_note(opens, UiStyle.INK)
	if float(sk.fade) > 0.0:
		_note(Lang.f("[book_skill_fades]", [roundi(float(sk.fade_after)), roundi(float(sk.fade) * 100.0),
			roundi(float(sk.fade_floor) * 100.0)]))


## What the levels of skill `sk` open, a line a level: the recipes the things seen (`seen`,
## id -> true) would open by name, and how many more are still unknown (of things not seen
## yet); "" for none.
static func skill_opens(sk: Dictionary, seen: Dictionary) -> String:
	var lines := []
	for n in range(1, int(sk.levels) + 1):
		var names := []
		var unseen := 0
		for r: Dictionary in Crafting.RECIPES:
			if int(r.get("level", 0)) != n or Crafting.skill_role(r) != sk.role or not Crafting.possible(r):
				continue
			if Crafting.is_known(r, seen):
				names.append(Lang.t(r.title))
			else:
				unseen += 1
		var ready: Array = Blueprints.opened_at(n).map(func(r: Dictionary) -> String: return Lang.t(r.title)) \
			if sk.role == "build" else []
		if names.is_empty() and unseen == 0 and ready.is_empty():
			continue
		var line := ""
		if not names.is_empty() or unseen > 0:
			line = Lang.f("[book_skill_opens_at]", [n, ", ".join(names)]) if not names.is_empty() \
				else Lang.f("[book_skill_opens_unseen]", [n, unseen])
			if not names.is_empty() and unseen > 0:
				line += Lang.f("[and_n_unseen]", [unseen])
		if not ready.is_empty():
			# The ready blueprints of the building skill (decision 231).
			line += ("\n" if line != "" else "") + Lang.f("[book_blueprints_at]", [n, ", ".join(ready)])
		lines.append(line)
	return "\n".join(lines)
