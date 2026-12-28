extends "res://src/client/ui/book/knowledge_list.gd"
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
## A chain of parts by topic: knowledge_ids ← _pictures ← _pages ← _list ← this one, the window itself. What a card needs
## of the window an earlier part declares empty (go_card).

const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const NearestSteps := preload("res://src/shared/game/player/nearest_steps.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")

signal closed

const TAB_NAMES := {"items": "[things]", "stations": "[stations]",
	"creatures": "[book_animals]", "plants": "[book_plants]", "world": "[book_world]", "tips": "[book_tips]",
	"album": "[cards]", "messages": "[notices]"}
const TAB_ICONS := {"items": "backpack", "stations": "hammer", "creatures": "paw", "plants": "act_plant",
	"world": "card_place", "tips": "tip", "album": "cards", "messages": "bell"}
## The tabs with a page of their own in the list's place (AlbumGrid, MessageList).
const PAGES := ["album", "messages"]
## The room between the window's parts: the head, the tabs, the lists.
const PARTS_GAP := 6

## The card to open first (set before it is added): its tab shown, the list behind it.
var start_card: Array = []
var _body: BoxContainer
## The list with its kinds; the album of cards and the page of one in their places on its tab (null until first shown).
var _list_row: HBoxContainer
var _card_scroll: ScrollContainer
var _portrait := true
## The screens before, the last on top: [tab, card, the list's scroll, the card's scroll].
var _history: Array = []
## Kept hidden when closed, to be shown again (Hud.open_book, reopen): set by its owner before it is added.
var kept := false
## What the lists were built of (_built_of): the book is shown again as it is while it holds.
var _built := []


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
	# The cross closes the book from wherever it is, the arrow goes one screen back.
	box.add_child(make_head("[knowledge_book]"))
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
	show_arrow(not _history.is_empty())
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
	show_arrow(true)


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


## A kept book opened again (optimization row 18, UIAUDIO-5A: made anew it took ~75 ms on a PC, ~1 s in the phone's
## browser), on the card of `start` ([what, id], as start_card; [] for none), as a new one would open: the first
## tab, no search, nothing to go back to. False when what it was built of changed: a new book is made then.
func reopen(start: Array) -> bool:
	if _built_of() != _built:
		return false
	visible = true
	_history = []
	show_arrow(false)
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
