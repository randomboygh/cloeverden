extends "res://src/client/ui/book/knowledge_pages.gd"
## The knowledge book's part (KnowledgeBook) with the list on the left: its rows, made as they are scrolled to, the
## search, the kinds, the next steps, and what of it the player has seen.

const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const AlbumCard := preload("res://src/client/ui/book/album_card.gd")
const ThingPage := preload("res://src/client/ui/book/thing_page.gd")
## The tabs, in order, and their names.
const TABS := ["items", "stations", "creatures", "plants", "world", "tips", "album", "messages"]
const GROUP_TITLES := {"beasts": "[book_beasts]", "flyers": "[book_flyers]", "swimmers": "[book_swimmers]",
	"trees": "[book_trees]", "bushes": "[book_bushes]", "plants": "[book_herbs]",
	"start": "[book_start]", "body": "[book_body]", "skills": "[book_skills]", "world": "[book_world]"}
## The size of a strip's picture.
const STRIP_ICON := 12
## The room between the rows of a list.
const GAP := 4
## The least height of the list and of the card: with less left of a low screen the window is drawn smaller.
const LEAST := 120.0

var tab := "items"
## The card shown: ["item", "creature" or "plant", id], [] for none (a recipe's card is its
## product's).
var card: Array = []
var _tabs: HBoxContainer
## The «Вещи» tab's column of kinds beside its list (IconTabs, as the bag's and the craft tab's):
## «Все» first, then the kinds of things it has; the kind chosen ("" for all) leaves only its rows.
var _kinds: IconTabs
var shown_kind := ""
var _list_side: VBoxContainer
var _album: AlbumGrid
var card_page: AlbumCard
var thing_page: ThingPage
var _search: PullSearch
var rows_box: Control
var _list: ScrollContainer
## Which of the new rows the player saw in it.
var _sight: ListSight
## The rows not seen yet, by tab (id -> true; gathered once, then only fewer), and the kinds of things with one (_mark_new).
var _fresh := {}
var _new_kinds := {}
var _card_side: VBoxContainer
## The height the lists take: what the window's other parts leave (layout).
var _tall := LEAST
## The words the list was last filtered by.
var _words := ""
## The nearest steps (NearestSteps.of) told at the top of the «Вещи» list, and their block there.
var _steps: Array = []
var _steps_box: Control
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
