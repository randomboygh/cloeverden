extends VBoxContainer
## The craft tab of the bag window (plan/design/ui.md, section 5), as wide as the bag
## tab: a column of tabs by kind of item on the left, the recipes known as cells sorted
## by kind (Items.CATEGORIES: tools, then stations...; dimmed when they cannot be made
## now), the stations near as a column of pictures on the right (hands first, then the
## stations of the recipes known, the far ones dimmed). Under them two panels: the recipe
## chosen, as named groups of small wells laid side by side (see FactChips): «Материалы»
## and «Не тратится» (need / have, short in red), «На чём» (the station or hands), «Чем» (the tools,
## «нет» in red when missing), the time (at the character's skill), what it makes
## (weight, work, how long it lasts) and its by-products, then an amber «сделать» with
## «×5» (five can be made) and «MAX» (more than one) joined, in one line on the left; and under it, while it holds jobs, the queue, a
## row as wide: small cells for the jobs, the time left of the one chosen and the count
## over the first job's progress, the pause and «отменить | отменить все». Opened at a
## station, buttons in the window's head (by the cross, see station_buttons) take it
## back into the bag; at a campfire, put it out or light it again for a branch, feed it one piece of fuel (its charge drawn on that button) and destroy it once it is out. Works through Workshop.
## Its tab there shows the recipes made at it; while none of them is open yet, those only a skill's level keeps closed:
## pale, a star with the level, the skill named where «сделать» is.
## Opened at a dye vat (an item with `washes`), the cells are the things of the bag that
## can be dyed, and the panel under them dyes the one chosen anew («Перекрасить» with the
## dye picked in its «Краситель» row) or washes its dye out («Отмыть», with ash).
## The cells pulled down past their top show «Поиск» over them (PullSearch): words there
## keep only the recipes of every kind whose name, thing made or what that thing becomes
## holds them (search_names); when none does, the recipes that use such a thing (search_uses).

const ColorPick := preload("res://src/client/ui/kit/color_pick.gd")
const Press := preload("res://src/client/common/press.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ThingLink := preload("res://src/client/ui/bag/thing_link.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Items := preload("res://src/shared/content/items.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const CraftQueue := preload("res://src/shared/game/craft/craft_queue.gd")
const CraftPlan := preload("res://src/shared/game/craft/craft_plan.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const PersonPanel := preload("res://src/client/ui/character/person_panel.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const ScrollRow := preload("res://src/client/ui/kit/scroll_row.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const StationWork := preload("res://src/client/ui/bag/station_work.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
## Loaded when wanted: the book's keys start the marks of a world (BookMarks.start).
const KNOWLEDGE_BOOK := "res://src/client/ui/book/knowledge_book.gd"

const COLUMNS := 8
## Milliseconds a frame spent making the cells of recipes not shown yet (see _grow): a
## cell is ~0.2 ms on a PC, ~2 ms in a phone's browser.
const GROW_MS := 6
## The rows of recipes shown whole before the list scrolls.
const ROWS := 4
const JOB_SLOT := 24
## The side of a dye's square in the «Краситель» row, in UI pixels: as a fact's chip (a tool, a station).
const DYE_SIDE := 20
## What the queue's row keeps beside its cells, in UI pixels: the time and count over
## the progress, the pause and the two buttons to cancel.
const QUEUE_INFO := 56
const QUEUE_BUTTONS := 94
## What «MAX» asks for: the whole queue, as far as the materials go.
const MOST := CraftQueue.MAX_RUNS

var game
## The side of a cell (set by the window, see InventoryWindow.fit).
var slot := 40
## How tall the cells of recipes may grow before they scroll, in UI pixels (set by the
## window for the screen); the limit now, less what the window took off so it fits.
var list_height := 160
var _cap := 160
## Called after a refresh changed what the tab shows, to fit the window round it.
var on_layout := Callable()

## The row of the kinds and the cells, and the room over the line of buttons that takes what a tall column beside it leaves.
var _middle: HBoxContainer
var _details_gap: Control

## The buttons of the station the tab was opened at, put in the window's head.
var station_buttons: HBoxContainer
var _take_up: Button
## A campfire's buttons: put it out or light it again, and destroy it once it is out.
var _fire: Button
var _destroy: Button
var _tabs: IconTabs
## At a dye vat, in place of the kinds: tabs of where the things are worn (head, body...),
## «Все» first (the user's ask, 2026-11-29).
var _wear_tabs: IconTabs
var _stations: HBoxContainer
## How many stations fit the line of «Сделать» (see fit_width).
var _stations_fit := 6
## Dragging over the cells scrolls them.
var _drag: DragScroll
## «Поиск» over the cells, shown by pulling them down (PullSearch).
var search: PullSearch
## Whether «Книга знаний» lists what it found no recipe of (StoreSeek.in_book): then the words in the cells' room name it.
var _asked := StoreSeek.new()
var _scroll: ScrollContainer
var _grid: GridContainer
var _empty: Label
## The cells over the recipe and the queue, or beside them on a wide screen (set_side).
var _split: BoxContainer
var _bottom: VBoxContainer
## The panel of the recipe chosen.
var _details: PanelContainer
var _icon: TextureRect
var _title: Label
## They are a button that opens the card of what the recipe chosen makes (at a vat, of the thing to dye), `_named`, in
## «Книга знаний» (decision 200).
var _link: ThingLink
var _named := ""
## «Получить» in the recipe's top right corner, while the playtest switch «Бесплатные
## предметы» is on (Rules.free_items): what the recipe makes, for nothing.
var _get: Button
var _facts: FactChips
## «Краситель»: a thing that can be dyed is made in its own colours or a dye's of the bag
## (the picture of each shows it so); the dye picked, "" none.
var _dye_row: VBoxContainer
var _dye_strip: ScrollRow
var _dye_cells: HBoxContainer
## The thing and the dye the row last brought into sight.
var _dye_seen := ""
var _dye := ""
## At a dye vat: the cells of the things of the bag that can be dyed (reused, by
## order), the bag slot of the one chosen, and the line of «Перекрасить | Отмыть».
var _vat_cells := []
## The thing chosen at a dye vat: "s<slot>" of the bag, "c<x,y,z>" set down near it ("" none).
var _vat_pick := ""
var _vat_line: HBoxContainer
var _redye: Button
var _wash: Button
## The width the recipe's name may take beside its picture (see fit_width).
var _title_room := 100
var _make: HBoxContainer
## In place of _make for a recipe a skill's level keeps closed: a star and «Нужен навык: Готовка, уровень 3».
var closed_line: HBoxContainer
var closed_label: Label
## «сделать», «×5» and «MAX».
var _make_one: Button
## «>|» before «сделать»: only the parts a thing lacks, queued at once (the switch
## «Делать вместе с заготовками» off; the user's pick, 2026-12-19).
var _make_parts: Button
var _make_five: Button
var _make_most: Button
## «×N» in the place of «×5» for what is made in a station that works by itself (Workshop.works_alone; the
## owner's pick, 2026-12-22): lays in a slot's worth, a full stack.
var _batch: Button
## The stations near the recipe's work is left at and what lies in them.
var _work_panel: PanelContainer
var _work: StationWork
## «Повторить последнее» by the pin: the last recipe asked for, chosen and asked once more
## (the queue let go if paused), its picture beside the arrow; shown once something was
## asked for (_last: [recipe, dye, how many times]).
var _again: Button
var _again_icon: TextureRect
var _last := []
## The pin at the end of the name's line: the recipe chosen pinned in the corner under the state (PinnedRecipe).
var _pin: Button
## Before it: what the recipe chosen lacks, asked of the team or put on the player's own list of needs (Errands).
var _need: Button
## The panel of the queue.
var _queue_panel: Control
## The cells of jobs that fit the queue's row (see fit_width).
var _job_fit := 1
## The time and count of the job chosen over the first job's progress.
var _job_info: VBoxContainer
var _queue_count: Label
var _controls: HBoxContainer
var _pause: Button
var _job_row: HBoxContainer
var _job_slots := []
var _job_more: Label
var _job_label: Label
var _progress: ProgressBar
## At a campfire, by the button that puts it out or lights it: feed it one piece of
## fuel from the bag; a bar along its bottom shows how full the fire is (Placed.fuel_share),
## its tooltip how long it burns on.
var _feed: Button
## «Потушить / разжечь» and «Подкинуть топлива» joined as one double button.
var _fire_pair: HBoxContainer
var _fuel_bar: Control
## The station the tab was opened at (a record of Props.placed), or {}.
var _station := {}
## What the stations near were at the last refresh, to notice walking up to one.
var _stations_seen := ""
## What the chests near held at the last refresh (_stock_key).
var _stock_seen := 0
## The stations near are looked at again every STATIONS_EVERY ms while the window is open
## (audit UI-105: a search of the things near every frame).
const STATIONS_EVERY := 250
var _stations_at := 0
## The recipes known in the order by kind (_by_kind) and the list they were sorted from:
## sorted again only when the list changes (audit UI-105).
var _sorted_from: Array = []
var _sorted: Array = []
## Cells of the recipes known by recipe id, and the recipe chosen.
var _cells := {}
var _chosen := ""
## The job of the queue chosen, and the seconds left last shown.
var _job := 0
## The queue's cells as rows of jobs, [index of the first job, how many] each (_show_queue):
## a job each when they fit, else the queue's rows «×N».
var _rows: Array = []
var _left_shown := -1
var _dirty := true
## The frame of the last refresh: a refresh asked for again in that frame (the window's
## and the HUD's both look each frame) waits for the next.
var _refreshed_at := -1
## The recipes listed by the last refresh, and whether some of them have no cell yet:
## those are made a few a frame by _grow, without refreshing the whole tab each frame
## (with «Бесплатные предметы» 240 recipes took 120 whole refreshes, 20–30 ms a frame on
## a phone).
var _known: Array = []
var _growing := false
## While no recipe of the station the tab was opened at is known (the user's pick, 2026-12-22): those of them that only a
## skill's level keeps closed (Knowledge.locked), id -> [skill role, level]. Their cells stand on the station's tab, the
## lowest level first.
var closed_here := {}
## The recipes with cells, in their order: _known, then closed_here.
var _listed: Array = []
## The stations whose recipes the station's tab shows: its own and those it `serves` for (a fireplace for a campfire).
var _made_here := []
## The recipes the words searched for find (search_hits), and what they were found of: the
## words, the game's language and the recipes known.
var _hits := {}
var _hits_of := []
## What the cells shown are picked by: [the kind, the words searched for, whether they are the dye vat's].
var _view := []
## _haystacks of the recipes, by id, and the language and recipe list they were made of
## (the mods read again make a new list).
static var _hay := {}
static var _hay_lang := ""
static var _hay_of: Array = []


## The window's tab of this panel, whose dot says a recipe is new (set by the window).
var tab_button: Control
## Which recipes the player has seen (a new one's cell carries a dot until it is chosen).
var _marks: BookMarks
## The marks were started (_start_marks).
var _marks_started := false
## Which of the new recipes' cells the player saw.
var _sight: ListSight


func _init(g) -> void:
	game = g


func _ready() -> void:
	_marks = BookMarks.new(game)
	_start_marks()
	# The tab hidden (another tab, the window shut): the new recipes it showed are seen.
	visibility_changed.connect(_on_visibility_changed)
	add_theme_constant_override("separation", 6)
	station_buttons = HBoxContainer.new()
	station_buttons.add_theme_constant_override("separation", 4)
	station_buttons.visible = false
	_take_up = TabRow.icon_button(UiStyle.icon("take"), "[take_into_the_bag]", func() -> void:
		game.net.request(Protocol.PROP_TAKE, [_station.key]).then(_station_gone))
	_fire = TabRow.icon_button(UiStyle.icon("put_out"), "[put_out]", func() -> void:
		game.net.request(Protocol.PROP_FIRE, [_station.key, not _station.lit]).then(func(_v: Variant) -> void: refresh()))
	_feed = TabRow.icon_button(UiStyle.icon("feed"), "[add_fuel]", func() -> void:
		game.net.request(Protocol.PROP_FIRE, [_station.key, true]).then(func(_v: Variant) -> void: refresh()))
	_fuel_bar = Control.new()
	_fuel_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuel_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fuel_bar.draw.connect(_draw_fuel)
	_feed.add_child(_fuel_bar)
	game.placed.lit_changed.connect(_on_fire)
	game.placed.fuel_changed.connect(_on_fire)
	_destroy = TabRow.icon_button(UiStyle.icon("trash"), "[destroy]", func() -> void:
		game.net.request(Protocol.PROP_DESTROY, [_station.key]).then(_station_gone))
	# «Потушить / разжечь» and «Подкинуть топлива» are one joined double button, so the
	# head stays as narrow as the window under it (the window never changes width).
	_fire_pair = HBoxContainer.new()
	_fire_pair.add_theme_constant_override("separation", -2)
	for b in [_take_up, _fire, _feed, _destroy]:
		b.custom_minimum_size = Vector2(30, 30)
		if b == _fire or b == _feed:
			_fire_pair.add_child(b)
			if b == _fire:
				station_buttons.add_child(_fire_pair)
		else:
			station_buttons.add_child(b)

	_split = BoxContainer.new()
	_split.vertical = true
	_split.add_theme_constant_override("separation", 6)
	add_child(_split)
	var middle := HBoxContainer.new()
	_middle = middle
	middle.add_theme_constant_override("separation", 4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.add_child(middle)
	_tabs = IconTabs.new()
	_tabs.picked.connect(func(_k: String) -> void: refresh_now())
	middle.add_child(_tabs)
	_wear_tabs = IconTabs.new()
	_wear_tabs.picked.connect(func(_k: String) -> void: refresh_now())
	_wear_tabs.visible = false
	middle.add_child(_wear_tabs)
	var cells := VBoxContainer.new()
	cells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(cells)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# As tall as the row (the tabs beside may be taller), so the cells scroll only when
	# they do not fit.
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sight = ListSight.new(_scroll)
	cells.add_child(_scroll)
	_drag = DragScroll.new()
	_scroll.add_child(_drag)
	search = PullSearch.new(_drag)
	search.changed.connect(refresh_now)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_scroll.add_child(_grid)
	search.mount()
	_empty = UiStyle.label("[no_recipes_yet_gather_fiber]", UiStyle.MUTED)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.custom_minimum_size.x = 160
	cells.add_child(_empty)

	var bottom := VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	_bottom = bottom
	_split.add_child(bottom)
	_details = _panel(bottom)
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_details.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	box.add_child(top)
	_link = ThingLink.new("[knowledge_book]", _open_book)
	_icon = _link.picture
	_title = _link.words
	top.add_child(_link)
	_again = TabRow.icon_button(null, "[repeat_the_last]", _repeat)
	_again.custom_minimum_size = Vector2(44, 30)
	_again.visible = false
	_again.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 2)
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_again.add_child(pair)
	var arrow := _picture(UiStyle.icon("redo"), 10)
	pair.add_child(arrow)
	_again_icon = _picture(null, 18)
	pair.add_child(_again_icon)
	top.add_child(_again)
	_pin = TabRow.icon_button(UiStyle.icon("pin"), "[pin_the_recipe]", _toggle_pin)
	_pin.custom_minimum_size = Vector2(30, 30)
	_pin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_need = TabRow.icon_button(null, "", _ask_errands)
	_need.custom_minimum_size = Vector2(30, 30)
	_need.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_need)
	top.add_child(_pin)
	_get = TabRow.icon_button(UiStyle.icon("gift"), "[get_for_free]", _get_free)
	_get.custom_minimum_size = Vector2(30, 30)
	_get.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_get)
	_facts = FactChips.new()
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_facts)
	# The title over the colours (as the facts' groups), the colours on one line, never
	# widening the window: those that do not fit are paged by arrows and a finger (ScrollRow).
	_dye_row = VBoxContainer.new()
	_dye_row.add_theme_constant_override("separation", 2)
	box.add_child(_dye_row)
	_dye_row.add_child(UiStyle.label("[dye]", UiStyle.MUTED))
	_dye_strip = ScrollRow.new(DYE_SIDE)
	_dye_row.add_child(_dye_strip)
	_dye_cells = _dye_strip.box
	# One line (Kit's rule, the owner's pick 2026-12-20: the main button on the right): the
	# stations on the left (hands first, then those near, then the far ones dimmed);
	# «сделать» (amber, as wide as the inventory's action button) on the right, joined after
	# «MAX» when more than one can be made and «×5» when five can (then «сделать» takes two
	# thirds of its width and each of them a third); what is laid into a station has «×N»
	# of a full stack for «×5». A thing whose parts are short but can be made gets «>|» (a
	# third, amber) after a faded «сделать».
	_details_gap = Control.new()
	_details_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_gap.visible = false
	box.add_child(_details_gap)
	_make = HBoxContainer.new()
	_make.add_theme_constant_override("separation", 4)
	box.add_child(_make)
	var make := TabRow.split([
		["MAX", "[make_as_many_as_the]", func() -> void: _start(MOST)],
		["×5", "[make_five]", func() -> void: _start(5)],
		["", "", _start_batch],
		[UiStyle.icon("hammer"), "[make_one]", func() -> void: _start(1)],
		[UiStyle.icon("parts"), "[make_the_parts]", _start_parts],
	])
	_make_most = make.get_child(0)
	_make_five = make.get_child(1)
	_batch = make.get_child(2)
	_make_one = make.get_child(3)
	_make_parts = make.get_child(4)
	for b: Button in [_make_parts, _make_one, _batch, _make_five, _make_most]:
		b.custom_minimum_size.y = 30
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_make_parts.visible = false
	for b: Button in [_make_parts, _make_one]:
		UiStyle.accent(b)
		# Its picture dark on the amber.
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(c, UiStyle.DARK_INK)
		b.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.5))
	_stations = HBoxContainer.new()
	_stations.add_theme_constant_override("separation", 2)
	_stations.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_make.add_child(_stations)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_make.add_child(gap)
	_make.add_child(make)
	# In place of all that for a recipe a level keeps closed: the skill and the level it opens at.
	closed_line = HBoxContainer.new()
	closed_line.custom_minimum_size.y = 30
	closed_line.add_theme_constant_override("separation", 6)
	closed_line.visible = false
	var star := _picture(UiStyle.icon("star"), 11)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	closed_line.add_child(star)
	closed_label = Kit.note("", 0.0, UiStyle.ACCENT)
	closed_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	closed_line.add_child(closed_label)
	box.add_child(closed_line)
	# At a dye vat, in place of «сделать»: «Отмыть» (the vat's `washes`) joined to
	# «Перекрасить» (amber, the dye picked) on its right, the main one.
	_vat_line = TabRow.split([
		[UiStyle.icon("brush"), "[wash_the_dye_out]", func() -> void: _redye_chosen("")],
		[UiStyle.icon("brush"), "[dye_anew]", func() -> void: _redye_chosen(_dye)],
	])
	_wash = _vat_line.get_child(0)
	_redye = _vat_line.get_child(1)
	_redye.custom_minimum_size = Vector2(roundf(TabRow.WIDE * 2.0 / 3.0), 30)
	_wash.custom_minimum_size = Vector2(TabRow.WIDE - _redye.custom_minimum_size.x + 2, 30)
	UiStyle.accent(_redye)
	_redye.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.5))
	# At the right edge, where «сделать» stands (the main button on the right).
	_vat_line.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(_vat_line)

	_work_panel = _panel(bottom)
	_work = StationWork.new(game)
	_work.opened.connect(func(e: Dictionary) -> void: game.hud.open_store(e))
	_work_panel.add_child(_work)
	_work_panel.visible = false

	var queue := _panel(bottom)
	_queue_panel = queue
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	queue.add_child(row)
	_job_row = HBoxContainer.new()
	_job_row.add_theme_constant_override("separation", 4)
	row.add_child(_job_row)
	_job_more = UiStyle.label("", UiStyle.MUTED)
	_job_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_job_row.add_child(_job_more)
	_job_info = VBoxContainer.new()
	_job_info.add_theme_constant_override("separation", 4)
	_job_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_job_info.custom_minimum_size.x = QUEUE_INFO
	row.add_child(_job_info)
	var line := HBoxContainer.new()
	_job_info.add_child(line)
	_job_label = UiStyle.label()
	# A long word is cut, the row keeps its width.
	_job_label.clip_text = true
	_job_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_job_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_label.custom_minimum_size.x = 24
	line.add_child(_job_label)
	_queue_count = UiStyle.label("", UiStyle.MUTED)
	_queue_count.tooltip_text = "[jobs_in_the_queue]"
	_queue_count.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(_queue_count)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 6)
	_progress.max_value = 1.0
	_job_info.add_child(_progress)
	_controls = HBoxContainer.new()
	_controls.add_theme_constant_override("separation", 4)
	_controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_controls)
	_pause = TabRow.icon_button(UiStyle.icon("pause"), "[pause]", func() -> void:
		game.net.request(Protocol.CRAFT_PAUSE, [not game.workshop.paused]).then(func(_v: Variant) -> void: refresh_now()))
	_controls.add_child(_pause)
	_controls.add_child(TabRow.split([
		[UiStyle.icon("close"), "[cancel_the_selected_one]", func() -> void: _cancel_chosen()],
		[UiStyle.icon("cancel_all"), "[cancel_all]", func() -> void: game.net.request(Protocol.CRAFT_CANCEL_ALL, [])],
	]))
	game.workshop.changed.connect(refresh)


## The recipe and the queue in a column `w` UI pixels wide right of the cells (a wide
## screen low for them under the cells), or under the cells as wide as the tab.
func set_side(on: bool, w: int) -> void:
	_split.vertical = not on
	# Beside the cells the recipe reaches the window's foot, its buttons at the bottom, as the bag's panel.
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL if on else Control.SIZE_FILL
	_details_gap.visible = on
	_bottom.custom_minimum_size.x = w if on else 0
	fit_width(w)


## The recipe's name takes what the buttons of its line leave: more, and it would widen the window past the bag's (#386).
func fit_title() -> void:
	var room := _title_room
	for b: Control in [_again, _need, _pin, _get]:
		if b.visible:
			room -= 6 + int(b.custom_minimum_size.x)
	_link.fit(room, true, not _marks.visited(_named))


## The tab is `w` UI pixels wide: the recipe's name and the words of a closed one are measured
## at their panel's width (a wrapping label is laid out at its least width).
func fit_width(w: int) -> void:
	_title_room = w - 2 * UiStyle.WELL_PAD
	fit_title()
	_facts.most = _title_room
	closed_label.custom_minimum_size.x = w - 2 * UiStyle.WELL_PAD - 17
	# What «Сделать | ×5 | MAX» leaves of the line for the stations.
	_stations_fit = maxi(1, (w - 2 * UiStyle.WELL_PAD - roundi(TabRow.WIDE * 4.0 / 3.0) - 8) / (IconTabs.SIDE + 2))
	var room := w - 2 * UiStyle.WELL_PAD - QUEUE_INFO - QUEUE_BUTTONS - 3 * 6 - 16
	_job_fit = maxi(1, room / (JOB_SLOT + 4))



## Opened at placed thing `e` (a station), or {} for none.
func at_station(e: Dictionary) -> void:
	_station = e
	_made_here = [] if e.is_empty() else [e.item] + Items.get_item(e.item).serves
	# Opened at a station: its own recipes first (its tab, first in the column).
	var at := station_tab()
	if at != "":
		search.put_away(true)
		_tabs.select(at)
	elif _tabs.chosen.begins_with("@"):
		_tabs.select("")
	# What a closed recipe waits for is lit as new till it was shown (_show_details).
	NewsMarks.paint(closed_line, "craft/closed", "fill")
	refresh_now()


## The key of the tab of the station the tab was opened at ("@" + its item), when anything is
## made at it, known or not; else "".
func station_tab() -> String:
	if _station.is_empty():
		return ""
	for r: Dictionary in Crafting.ALL:
		if r.at in _made_here and Crafting.possible(r):
			return "@" + _station.item
	return ""


## Shows the stations, the recipes and the queue as they are now: at the next frame
## (see refresh_progress), so several changes in one frame cost one refresh.
func refresh() -> void:
	_dirty = true


## Refreshes at once (when the window opens).
func refresh_now() -> void:
	_dirty = false
	_growing = false
	_refreshed_at = Engine.get_process_frames()
	_start_marks()
	if not is_visible_in_tree():
		return
	var shop = game.workshop
	var inv = game.workshop.stock()
	var known: Array = _sorted_kinds(_all_recipes() if _free() else shop.recipes())
	var stations: Dictionary = shop.stations()
	_stations_seen = str(stations.keys())
	_stock_seen = _stock_key(inv)
	if not _station.is_empty() and not game.placed.has_thing(_station):
		_station = {}
	_show_head()
	var vat := _at_vat()
	var view := [_tabs.chosen, search.words(), vat]
	if view != _view:
		_saw_cells()
		_view = view
	search.enabled = not vat
	if vat:
		search.put_away(true)
		_empty.custom_minimum_size.y = 0.0
	_tabs.visible = not vat
	_wear_tabs.visible = vat
	_make.visible = not vat
	closed_line.visible = false
	_vat_line.visible = vat
	for cell in _vat_cells:
		cell.visible = false
	if vat:
		for id in _cells:
			_cells[id].visible = false
		_work_panel.visible = false
		_show_vat()
		_show_queue()
		_cap = list_height
		_fit_list()
		if on_layout.is_valid():
			on_layout.call()
		return
	_empty.text = "[no_recipes_yet_gather_fiber]"
	_show_stations(known, stations)
	# Tabs of the kinds of things the recipes known make.
	var have := {}
	for r: Dictionary in known:
		if not Crafting.puts(r):
			have[Items.category(r.makes)] = true
	var kinds := IconTabs.kinds(have)
	var at := station_tab()
	var knows = shop.knowledge
	var opened := at == "" or known.any(func(r: Dictionary) -> bool: return r.at in _made_here)
	closed_here = {} if opened else knows.locked(_made_here)
	_listed = known
	if not closed_here.is_empty():
		var closed: Array = closed_here.keys().map(func(id: String) -> Dictionary: return Crafting.get_recipe(id))
		closed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.level < b.level)
		_listed = known + closed
	if at != "":
		kinds[0].insert(0, at)
		kinds[1][at] = ItemIcons.of_item(at.substr(1))
		kinds[2][at] = Lang.f("[made_at_s]", [Lang.t(Items.title(at.substr(1)))])
	_tabs.set_tabs(kinds[0], kinds[1], kinds[2])
	_empty.visible = _listed.is_empty()
	_scroll.visible = not _listed.is_empty()
	var shown := []
	_known = known
	var start := Time.get_ticks_msec()
	for i in _listed.size():
		var r: Dictionary = _listed[i]
		if not _cells.has(r.id):
			# Many recipes learnt at once (a cord makes a dozen known): their cells come
			# a few a frame (_grow), as each reads its picture from the disk.
			if Time.get_ticks_msec() - start >= GROW_MS:
				_growing = true
				continue
			_make_cell(r)
		if _place_cell(_cells[r.id], r, i, inv, stations):
			shown.append(r.id)
	# Cells of recipes no longer listed (the playtest's free items turned off, a station's closed ones) hide.
	if _cells.size() > _listed.size():
		var listed := {}
		for r: Dictionary in _listed:
			listed[r.id] = true
		for id: String in _cells:
			if not listed.has(id):
				_cells[id].visible = false
	# Nothing of the words searched for: said under the field, in the cells' room (the
	# window keeps its height as the words change).
	var none := shown.is_empty() and search.words() != ""
	# Nothing at this station yet, open or a level short of it: said there too.
	var unknown := shown.is_empty() and not none and at != "" and _tabs.chosen == at and not _growing
	_empty.custom_minimum_size.y = _scroll.custom_minimum_size.y if none or unknown else 0.0
	if none:
		_asked.follow([search.text, search.words(), ""])
		_empty.text = "[nothing_found_see_book]" if _asked.in_book(game.workshop.knowledge) else "[nothing_found]"
		_empty.visible = true
		_scroll.visible = false
	elif unknown:
		_empty.text = "[station_opens_with_materials]"
		_empty.visible = true
		_scroll.visible = false
	if not shown.has(_chosen):
		_chosen = shown[0] if not shown.is_empty() else ""
	# The recipe shown in the details is seen: its dot goes (decision 202); a closed one is new once it opens.
	if _chosen != "" and not _free() and not closed_here.has(_chosen):
		_marks.read("r:" + _chosen)
	for id in _cells:
		_cells[id].selected = id == _chosen
	_mark_new()
	_show_details(stations)
	_show_queue()
	_cap = list_height
	_fit_list()
	if on_layout.is_valid():
		on_layout.call()


## The dye vat's tab of the things set down near it (_wear_tabs).
const NEAR_TAB := "near"


## The tabs of a dye vat (_wear_tabs): «Все» ("") first, then where the things of the bag
## that can be dyed are worn, of those in `worn` (slot -> true), in the order of the
## person panel's slots; each with the picture of that slot when empty. The keys, pictures and
## names for IconTabs.set_tabs.
static func wear_kinds(worn: Dictionary) -> Array:
	var keys := [""]
	var icons := {"": UiStyle.icon("all")}
	var names := {"": "[all]"}
	for k: String in PersonPanel.LEFT + PersonPanel.RIGHT:
		if not worn.has(k) or not PersonPanel.TITLES.has(k):
			continue
		keys.append(k)
		names[k] = PersonPanel.TITLES[k]
		# The picture of the person panel's empty slot, at full brightness (the user's pick, 2026-11-30).
		icons[k] = ItemIcons.picture("slot_" + k)
	# A thing that can be dyed and is worn nowhere has no tab of its own: «Все» shows it.
	return [keys, icons, names]


## The names a search looks through for recipe `r`: its own, the thing it makes and what that
## thing turns into or gives by a way of its own (ContentWays.from_item: «сидр» finds the apple juice set to
## ferment in the barrel).
static func search_names(r: Dictionary) -> Array:
	var out := [r.title, Items.title(r.makes)]
	for to: String in ContentWays.shared().from_item(r.makes):
		if Items.has(to):
			out.append(Items.title(to))
	return out


## The names of what recipe `r` takes: a search that finds no recipe by name shows those
## that use the thing (a berry, an ore, cider).
static func search_uses(r: Dictionary) -> Array:
	var out := []
	for key: String in r.get("needs", {}):
		out.append(Crafting.need_title(key))
	return out


## The ids of the recipes of `recipes` that `words` (lower case) find, of the first of these
## that finds any: a name (search_names) with a word starting so, a thing taken (search_uses)
## with a word starting so, then the same with the words anywhere in a word («ash» would find
## the wind chime of seashells before the soap that takes ash).
static func search_hits(recipes: Array, words: String) -> Dictionary:
	for anywhere: bool in [false, true]:
		for uses: bool in [false, true]:
			var hits := {}
			for r: Dictionary in recipes:
				for hay: String in _haystacks(r)[1 if uses else 0]:
					if hay.contains(words) if anywhere else at_word(hay, words):
						hits[r.id] = true
						break
			if not hits.is_empty():
				return hits
	return {}


## PullSearch.haystack of search_names and search_uses of recipe `r`, kept for the game's
## language and recipes (a word typed looks through every recipe, on a phone too).
static func _haystacks(r: Dictionary) -> Array:
	if _hay_lang != Lang.code or not is_same(_hay_of, Crafting.ALL):
		_hay = {}
		_hay_lang = Lang.code
		_hay_of = Crafting.ALL
	var key := str(r.id)
	if not _hay.has(key):
		_hay[key] = [search_names(r).map(PullSearch.haystack), search_uses(r).map(PullSearch.haystack)]
	return _hay[key]


## Whether `text` holds `words` at the start of one of its words.
static func at_word(text: String, words: String) -> bool:
	var at := text.find(words)
	while at >= 0:
		if at == 0:
			return true
		var c := text[at - 1]
		if c.to_upper() == c.to_lower() and not c.is_valid_int():
			return true
		at = text.find(words, at + 1)
	return false


## search_hits of the recipes known for the words searched for, kept while they are the same.
func _found() -> Dictionary:
	var of := [search.words(), Lang.code, _known]
	if _hits_of.size() != 3 or of[0] != _hits_of[0] or of[1] != _hits_of[1] or not is_same(of[2], _hits_of[2]):
		_hits = search_hits(_known, of[0])
		_hits_of = of
	return _hits


## Recipes `known` by the kind of what they make, in the order of Items.CATEGORIES
## (tools first, then stations...), in the order of the data files within a kind.
static func _by_kind(known: Array) -> Array:
	var order := Items.CATEGORIES.keys()
	var keyed := []
	for i in known.size():
		keyed.append([order.find(Items.category(known[i].makes)), i, known[i]])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	var out: Array = keyed.map(func(k: Array) -> Dictionary: return k[2])
	# The dyes' recipes in the palette's order (by colour), in the places the dyes held.
	var makes: Array = out.map(func(r: Dictionary) -> String: return r.makes)
	var by_colour := Picture.dyes_in_order(makes)
	var by_item := {}
	for r: Dictionary in out:
		if not by_item.has(r.makes):
			by_item[r.makes] = []
		by_item[r.makes].append(r)
	var sorted := []
	var used := {}
	for m: String in by_colour:
		var k: int = used.get(m, 0)
		used[m] = k + 1
		sorted.append(by_item[m][k])
	return sorted


## _by_kind of `known`, kept while the recipes known are the same.
func _sorted_kinds(known: Array) -> Array:
	var same := known.size() == _sorted_from.size()
	if same:
		for i in known.size():
			if not is_same(known[i], _sorted_from[i]):
				same = false
				break
	if not same:
		_sorted_from = known.duplicate()
		_sorted = _by_kind(known)
	return _sorted


## Whether the playtest switch «Бесплатные предметы» is on.
func _free() -> bool:
	return game.rules != null and game.rules.free_items


## Every recipe this world can make (Crafting.possible), known or not.
static func _all_recipes() -> Array:
	return Crafting.ALL.filter(func(r: Dictionary) -> bool: return Crafting.possible(r))


## «Книга знаний» over the bag, on the card of the thing named.
func _open_book() -> void:
	game.hud.open_book_at("item", _named)


## «Получить»: the server gives what the recipe chosen makes; the button lights green
## for a moment when it came.
func _get_free() -> void:
	var b := _get
	game.net.request(Protocol.CRAFT_FREE, [_chosen]).then(func(got: Variant) -> void:
		if not is_instance_valid(b) or not (got is int and got > 0):
			return
		UiStyle.succeed(b, true)
		b.get_tree().create_timer(0.6).timeout.connect(func() -> void:
			if is_instance_valid(b):
				UiStyle.succeed(b, false)))


func _on_visibility_changed() -> void:
	if _sight != null and not is_visible_in_tree():
		_saw_cells()


## The cells shown go (another kind or other words picked, the craft tab hidden): the new recipes the player saw among
## them (_sight) lose their dots, as one chosen does at once (decision 202).
func _saw_cells() -> void:
	var saw := _sight.take()
	if saw.is_empty():
		return
	_marks.read_all(PackedStringArray(saw.map(func(id: String) -> String: return "r:" + id)))
	_mark_new()


## The dots of the recipes not seen yet: on their cells, on the kinds (and the station's tab) that hold them and on
## the tab «Крафт».
func _mark_new() -> void:
	var fresh := {}
	var kinds := {}
	for r: Dictionary in _known if not _free() else []:
		if _marks.is_new("r:" + r.id):
			fresh[r.id] = true
			# «Все» lists them all, those of no kind too (Crafting.puts).
			kinds[""] = true
			# The station the tab was opened at shows those of the stations it serves for too (_made_here).
			kinds["@" + (_station.item if not _station.is_empty() and r.at in _made_here else str(r.at))] = true
			if not Crafting.puts(r):
				kinds[Items.category(r.makes)] = true
	var cells := {}
	for id: String in _cells:
		Kit.dot(_cells[id], fresh.has(id))
		if fresh.has(id) and _cells[id].visible:
			cells[id] = _cells[id]
	_sight.watch(cells)
	_tabs.mark(kinds)
	if tab_button != null:
		Kit.dot(tab_button, any_new())


## Starts the marks of a world never marked here (BookMarks.start) once its knowledge has
## come: the panel is built with the HUD, before the world loads or the server answers.
func _start_marks() -> void:
	if not _marks_started and game.workshop != null and game.workshop.get("knowledge_in"):
		_marks_started = true
		# The keys are looked up over every recipe and every way things come about: only for a world never marked.
		if not _marks.opened:
			_marks.start(load(KNOWLEDGE_BOOK).all_keys(game))


## Whether a recipe known has not been seen yet (the dot on the tab «Крафт»).
func any_new() -> bool:
	if _marks == null or _free():
		return false
	_start_marks()
	for r: Dictionary in game.workshop.recipes():
		if _marks.is_new("r:" + r.id):
			return true
	return false


func _choose(id: String) -> void:
	_chosen = id
	refresh_now()


## Shows recipe `id` chosen, whatever kind or words were picked (the recipe pinned tapped).
func choose_recipe(id: String) -> void:
	search.put_away(true)
	if _tabs.chosen != "" and not (_tabs.chosen.begins_with("@") and Crafting.get_recipe(id).get("at", "") in _made_here):
		_tabs.select("")
	_choose(id)


## Lights the button that makes the chosen recipe for a moment, as if pressed (the autopilot's hand, PilotShow).
func show_pressed() -> void:
	UiStyle.arm(_make_one, true)
	get_tree().create_timer(0.35).timeout.connect(func() -> void: UiStyle.arm(_make_one, false))


func _start(n: int) -> void:
	_ask_for(_chosen, n, _dye_chosen())


## The dye picked for the chosen recipe, "" when what it makes is not dyed.
func _dye_chosen() -> String:
	var r := Crafting.get_recipe(_chosen)
	return _dye if _dye != "" and not r.is_empty() and Items.dyeable(r.makes) else ""


## «×N» at a station that works by itself: as much of the chosen recipe as one slot of it holds.
func _start_batch() -> void:
	_start(Workshop.times_a_slot(Crafting.get_recipe(_chosen)))


## Asks the server to queue recipe `id` `n` times (in dye `dye`, "" for its own colours), or to lay so
## much of it into its station (Workshop.works_alone), remembered for «Повторить последнее».
func _ask_for(id: String, n: int, dye: String) -> void:
	if bool(game.settings.value("craft_parts", false)):
		# The parts it lacks queued first where what is there makes them (Workshop.start).
		game.net.request(Protocol.CRAFT, [id, n, dye, Workshop.PARTS_WITH])
	elif dye != "":
		game.net.request(Protocol.CRAFT, [id, n, dye])
	else:
		game.net.request(Protocol.CRAFT, [id, n])
	# A full slot laid into a station is repeated so.
	var r := Crafting.get_recipe(id)
	_last = [id, dye, n if Workshop.works_alone(r) and n == Workshop.times_a_slot(r) else 1]
	_show_again()
	fit_title()


## «Повторить последнее»: the last recipe chosen and asked once more (the user's pick, 2026-12-19:
## always one; a full slot of what was laid into a station so), the queue let go if it was paused.
func _repeat() -> void:
	if _last.is_empty():
		return
	var id: String = _last[0]
	choose_recipe(id)
	_ask_for(id, _last[2], _last[1])
	if game.workshop.paused:
		game.net.request(Protocol.CRAFT_PAUSE, [false]).then(func(_v: Variant) -> void: refresh_now())


func _show_again() -> void:
	var r := {} if _last.is_empty() else Crafting.get_recipe(_last[0])
	_again.visible = not r.is_empty() and not _at_vat()
	if not _again.visible:
		return
	_again_icon.texture = ItemIcons.of_item(Crafting.shows(r))
	_again.tooltip_text = Lang.f("[repeat_s]", [Lang.t(r.title)])
	_again.disabled = not Crafting.can_make(r, game.workshop.stock(), game.workshop.stations(), game.workshop.season()) \
		or Workshop.works_alone(r) and game.workshop.why_not(r) != ""


## The cell of recipe `id` held: it is chosen, and its menu opens (CellMenu): its page in the book, the pin.
func _hold_recipe(cell: Control, id: String) -> void:
	Press.done(cell, game)
	_choose(id)
	game.hud.show_cell_menu(cell, func() -> Array:
		if _chosen != id:
			return []
		var r := Crafting.get_recipe(id)
		var on: bool = game.hud.pinned_recipe() == id
		var rows := [{"id": "page", "icon": "book", "text": "[page_in_the_book]"}]
		if not closed_here.has(id):
			rows.append({"id": "pin", "icon": "pin", "text": "[unpin]" if on else "[pin_it]"})
		return [[ItemIcons.of_item(Crafting.shows(r)), Lang.t(r.title), ""], rows],
		func(what: String) -> void:
			if what == "pin":
				_toggle_pin()
			else:
				game.hud.open_book_at("item", Crafting.shows(Crafting.get_recipe(id))),
		cell.held_by)


## The pin: the recipe chosen pinned in the corner, or unpinned when it was.
func _toggle_pin() -> void:
	if game.hud == null:
		return
	game.hud.pin_recipe("" if game.hud.pinned_recipe() == _chosen else _chosen)
	_light_pin()


## The button of the needs: off while the recipe lacks nothing.
func _show_need(r: Dictionary) -> void:
	var errands = game.get("errands")
	_need.visible = errands != null and not closed_here.has(r.id) and not _free()
	if not _need.visible:
		return
	_need.icon = UiStyle.centred(UiStyle.icon("team" if errands.team() else "log"))
	_need.tooltip_text = "[errand_from_recipe]" if errands.team() else "[errand_from_recipe_own]"
	_need.disabled = errands.lacks(r).is_empty()


## Asks for all the recipe chosen lacks.
func _ask_errands() -> void:
	var r := Crafting.get_recipe(_chosen)
	var wants: Array = [] if r.is_empty() else game.errands.lacks(r)
	if wants.is_empty():
		return
	game.errands.ask(wants)
	var said := wants.map(func(w: Array) -> String: return "%s ×%d" % [Lang.t(Items.title(w[0])), w[1]])
	game.hud.toast(Lang.line("[errand_asked_team]" if game.errands.team() else "[errand_put_down]", [", ".join(said)]))


func _light_pin() -> void:
	var on: bool = game.hud != null and game.hud.pinned != null and game.hud.pinned_recipe() == _chosen and _chosen != ""
	TabRow.light(_pin, on)
	_pin.tooltip_text = "[unpin]" if on else "[pin_the_recipe]"


## «>|»: only the parts the chosen recipe lacks, queued at once (Workshop.PARTS_ONLY);
## «сделать» starts it once they are made.
func _start_parts() -> void:
	game.net.request(Protocol.CRAFT, [_chosen, 1, "", Workshop.PARTS_ONLY])


## The «Краситель» row of recipe `r`: shown for a thing that can be dyed, a square of its
## own colour and one of each dye in the bag, each in its colour (as the land's colours),
## the one picked ticked; at a vat, for a thing dyed `had`, one of each other dye of the
## bag. The recipe's picture shows the thing in the colours picked.
func _show_dyes(r: Dictionary, had := "-") -> void:
	# Crafting dyes from the bag and the chests near (Workshop.stock), a vat from the bag only.
	var inv = game.workshop.stock() if had == "-" else game.character.inventory
	_dye_row.visible = Items.dyeable(r.makes)
	if not _dye_row.visible:
		return
	# At a vat (`had` the dye the thing is in now): only the dyes it is not in.
	var dyes := [""] if had == "-" else []
	# In the painter's order (greys, then the colours round the wheel), not the item order.
	for id: String in Picture.palette():
		if inv.count(id) > 0 and id != had:
			dyes.append(id)
	# No dye in the bag (only «own colours» to pick): the row is not shown (at a vat as it was).
	if had == "-" and dyes.size() <= 1:
		_dye = ""
		_dye_row.visible = false
		return
	if not dyes.has(_dye):
		_dye = "" if had == "-" or dyes.is_empty() else dyes[0]
	var cells := _dye_cells.get_children()
	for i in maxi(cells.size(), dyes.size()):
		var cell: Button = cells[i] if i < cells.size() else null
		if cell == null:
			cell = Kit.button("", Callable(), DYE_SIDE, DYE_SIDE)
			cell.pressed.connect(_pick_dye.bind(cell))
			_dye_cells.add_child(cell)
		# Shown or hidden by the row (ScrollRow pages them).
		if i >= dyes.size():
			cell.set_meta("hidden", true)
			continue
		cell.remove_meta("hidden")
		var dye: String = dyes[i]
		var color: Color = Items.dye_shades(dye)[1] if dye != "" else Items.cloth(r.makes)[1]
		cell.set_meta("dye", dye)
		cell.tooltip_text = Lang.t(Items.title(dye)) if dye != "" else Lang.t("[own_colours]")
		ColorPick.paint(cell, color, dye == _dye)
	_dye_strip.refresh()
	# A new thing (or a pick made for it): the one picked brought into sight once; a refresh
	# after the player moved the row leaves it be.
	var seen := str(r.makes) + ":" + _dye
	if seen != _dye_seen:
		_dye_seen = seen
		_dye_strip.reveal(dyes.find(_dye))
	if _dye != "":
		_icon.texture = ItemIcons.dyed(r.makes, _dye)


## A chip of the dye picked among the materials: `need` of it used of those in the bag.
func _dye_chip(need: int) -> Array:
	var have: int = game.character.count(_dye)
	return [ItemIcons.of_item(_dye), "%d/%d" % [need, have], have < need, Lang.t(Items.title(_dye))]


func _pick_dye(cell: Control) -> void:
	_dye = str(cell.get_meta("dye", ""))
	refresh_now()


## Whether the tab was opened at a dye vat (an item with `washes`).
func _at_vat() -> bool:
	return not _station.is_empty() and Items.get_item(_station.item).get("washes", "") != ""


## At a dye vat: a cell for each thing of the bag that can be dyed (in its colours now) and for each
## thing set down near the vat that can (Workshop.placed_to_redye: furniture, a barrel, dyed where it
## stands; their own tab «Рядом»), the one chosen in the panel with its «Краситель» row (the dyes of
## the bag but its own) and the buttons, each lit only when it can be done.
func _show_vat() -> void:
	var inv = game.character.inventory
	var shop = game.workshop
	var set_down: Array = shop.placed_to_redye()
	var worn := {}
	for i in inv.slots.size():
		if inv.slots[i] != null and Items.dyeable(inv.slots[i][0]):
			worn[Items.wear_on(inv.slots[i][0])] = true
	var tabs := wear_kinds(worn)
	if not set_down.is_empty():
		tabs[0].append(NEAR_TAB)
		tabs[1][NEAR_TAB] = ItemIcons.of_item(_station.item)
		tabs[2][NEAR_TAB] = "[set_down_near_the_vat]"
	_wear_tabs.set_tabs(tabs[0], tabs[1], tabs[2])
	# [key, item, dye now]: "s<slot>" a thing of the bag, "c<x,y,z>" one set down.
	var picks := []
	if _wear_tabs.chosen != NEAR_TAB:
		for i in inv.slots.size():
			if inv.slots[i] != null and Items.dyeable(inv.slots[i][0]) \
					and (_wear_tabs.chosen == "" or Items.wear_on(inv.slots[i][0]) == _wear_tabs.chosen):
				picks.append(["s%d" % i, inv.slots[i][0], Inventory.dye_of(inv.slots[i])])
	if _wear_tabs.chosen in ["", NEAR_TAB]:
		for e: Dictionary in set_down:
			picks.append(["c%d,%d,%d" % [e.key.x, e.key.y, e.key.z], e.item, str(e.get("text", ""))])
	_empty.text = "[nothing_in_the_bag_can_be]"
	_empty.visible = picks.is_empty()
	_scroll.visible = not picks.is_empty()
	var chosen: Array = []
	for pick: Array in picks:
		if pick[0] == _vat_pick:
			chosen = pick
	if chosen.is_empty():
		chosen = picks[0] if not picks.is_empty() else []
		_vat_pick = chosen[0] if not chosen.is_empty() else ""
	while _vat_cells.size() < picks.size():
		var cell = HotbarSlot.new(slot)
		cell.on_release = true
		cell.pressed.connect(func() -> void:
			if _drag.take_tap():
				_vat_pick = str(cell.get_meta("pick", ""))
				refresh_now())
		_grid.add_child(cell)
		_vat_cells.append(cell)
	for k in picks.size():
		var cell = _vat_cells[k]
		var id: String = picks[k][1]
		var had: String = picks[k][2]
		cell.visible = true
		cell.custom_minimum_size = Vector2(slot, slot)
		cell.set_meta("pick", picks[k][0])
		cell.texture = ItemIcons.dyed(id, had) if had != "" else ItemIcons.of_item(id)
		cell.tooltip_text = Lang.t(Items.title(id)) + (Lang.f("[dyed_with_s]", [Items.title(had)]) if had != "" else "")
		cell.selected = picks[k][0] == _vat_pick
		cell.fade = 1.0
	_details.visible = not chosen.is_empty()
	if chosen.is_empty():
		return
	var thing: String = chosen[1]
	var dyed: String = chosen[2]
	var placed := _vat_pick.begins_with("c")
	# A thing set down takes one portion; a stack of the bag one for each.
	var n: int = 1 if placed else int(inv.slots[int(_vat_pick.substr(1))][1])
	_named = thing
	_icon.texture = ItemIcons.dyed(thing, dyed) if dyed != "" else ItemIcons.of_item(thing)
	_title.text = Lang.t(Items.title(thing)) + (Lang.f("[dyed_with_s]", [Items.title(dyed)]) if dyed != "" else "")
	_get.visible = false
	_pin.visible = false
	_need.visible = false
	_again.visible = false
	fit_title()
	var washes: String = Items.get_item(Items.get_item(_station.item).washes).id
	var has_wash: int = inv.count(washes)
	_show_dyes({"makes": thing}, dyed)
	# The dye picked first, among the materials, as in a recipe.
	_facts.show_groups(([["[materials]", [_dye_chip(n)]]] if _dye != "" else [])
		+ [["[where]", [[ItemIcons.of_item(_station.item), "", false, Lang.t(Items.title(_station.item))]]],
		["[wash_with]", [[ItemIcons.of_item(washes), "%d/%d" % [n, has_wash], has_wash < n, Lang.t(Items.title(washes))]]]])
	_redye.disabled = _dye == "" or _why_not_redye(_dye) != ""
	_redye.icon = UiStyle.centred(ItemIcons.of_item(_dye)) if _dye != "" else UiStyle.centred(UiStyle.icon("brush"))
	_redye.tooltip_text = Lang.f("[dye_it_s]", [Items.title(_dye)]) if _dye != "" else "[pick_a_dye_in_the_bag]"
	_wash.disabled = _why_not_redye("") != ""
	_wash.icon = UiStyle.centred(ItemIcons.of_item(washes))
	_wash.tooltip_text = Lang.f("[wash_the_dye_out_with_s]", [Items.title(washes)])


## What names (Placed.key_at) the thing set down chosen at the vat (_vat_pick "c<x,y,z>").
func _vat_cell() -> Vector3i:
	var xyz := _vat_pick.substr(1).split(",")
	return Vector3i(int(xyz[0]), int(xyz[1]), int(xyz[2]))


## Why the thing chosen at the vat cannot be dyed with dye `dye` ("" washed); "" when it can.
func _why_not_redye(dye: String) -> String:
	if _vat_pick.begins_with("c"):
		return game.workshop.why_not_redye_placed(game.placed.by_key(_vat_cell()), dye)
	return game.workshop.why_not_redye(int(_vat_pick.substr(1)), dye) if _vat_pick.begins_with("s") else "[cannot_be_dyed]"


## Dyes the thing chosen at the vat with dye `dye` ("" washes it).
func _redye_chosen(dye: String) -> void:
	if _vat_pick.begins_with("c"):
		game.net.request(Protocol.REDYE_THING, [_vat_cell(), dye]).then(func(_v: Variant) -> void: refresh())
	elif _vat_pick.begins_with("s"):
		game.net.request(Protocol.REDYE, [int(_vat_pick.substr(1)), dye]).then(func(_v: Variant) -> void: refresh())


## The station the tab was opened at was taken up or destroyed (`done` true).
func _station_gone(done: Variant) -> void:
	if done is bool and done:
		_station = {}
		refresh()


## What can be done with the station the tab was opened at.
func _show_head() -> void:
	station_buttons.visible = not _station.is_empty()
	if not station_buttons.visible:
		return
	var fire: bool = game.placed.is_fire(_station)
	# A fireplace put out is taken up whole; a campfire put out is only taken apart.
	var hearth := Placed.is_hearth(_station)
	# The start's own campfire is everyone's: lit and fed by all, put out or taken apart by nobody.
	var shared: bool = game.land.everyones(_station)
	_take_up.visible = (not fire or hearth and not _station.lit) and not shared
	_take_up.tooltip_text = Lang.f("[take_into_the_bag_n2]", [Lang.t(Items.title(_station.item))])
	_fire.visible = fire
	_fire_pair.visible = fire
	_destroy.visible = fire and not _station.lit and not hearth and not shared
	var burns: bool = fire and Items.get_item(_station.item).fire.most > 0.0
	_feed.visible = burns
	if burns:
		var left := roundi(float(_station.get("fuel", 0.0))) if _station.lit else 0
		var room: bool = Items.get_item(_station.item).fire.most - float(_station.get("fuel", 0.0)) >= Placed.FUEL_ROOM
		var has := Items.fuel_in(game.workshop.stock(), _station.item) != ""
		_feed.disabled = not _station.lit or not room or not has
		# The seconds the stone of a stove gone out warms on (Placed.stone_warmth).
		var stone := 0 if _station.lit else roundi(float(_station.get("warm", 0.0)))
		_feed.tooltip_text = (Lang.f("[add_fuel_burns_for_more]", [left / 60, left % 60]) if _station.lit else Lang.t("[the_fire_is_out]")) \
			+ ("" if room or not _station.lit else Lang.t("[full]")) + ("" if has or not _station.lit else Lang.t("[no_fuel_in_the_bag]")) \
			+ (Lang.f("[the_stone_still_warms]", [stone / 60, stone % 60]) if stone > 0 else "")
		_fuel_bar.queue_redraw()
	if fire:
		_fire.disabled = shared and _station.lit
		_fire.icon = UiStyle.icon("put_out" if _station.lit else "light")
		_fire.tooltip_text = "[put_out_the_fire]" if _station.lit else ("[light_it_charcoal]"
			if Items.get_item(_station.item).get("fire", {}).get("hot", false) else "[light_it_a_branch_or]")


## The fire's charge along the bottom of the feed button; the fire out, what warmth its stone still holds
## (Placed.stone_warmth), dim.
func _draw_fuel() -> void:
	if _station.is_empty() or not Placed.is_fire(_station):
		return
	var share := Placed.fuel_share(_station) if _station.lit else Placed.stone_warmth(_station)
	var r := Rect2(5, _fuel_bar.size.y - 6, _fuel_bar.size.x - 10, 3)
	UiStyle.draw_bar(_fuel_bar, r, share, UiStyle.MUTED if not _station.lit else (UiStyle.DANGER if share < 0.2 else UiStyle.ACCENT))


## A campfire burned down, was fed or went out: the one the tab is open at shows it, and the line
## of a furnace the hours it burns on.
func _on_fire(e: Dictionary) -> void:
	if is_same(e, _station):
		_show_head()
	_work.renew(e)


## Hands first (what is made anywhere), then the stations of the recipes known: lit
## when near, dimmed when not.
func _show_stations(known: Array, near: Dictionary) -> void:
	var ids := [""]
	for id in near:
		if not ids.has(id):
			ids.append(id)
	for r: Dictionary in known:
		if r.at != "" and not ids.has(r.at):
			ids.append(r.at)
	# As many as the line has room for: the far ones go first.
	ids.resize(mini(ids.size(), _stations_fit))
	while _stations.get_child_count() < ids.size():
		var chip := _chip()
		chip.custom_minimum_size = Vector2(IconTabs.SIDE, IconTabs.SIDE - 2)
		_stations.add_child(chip)
	var chips := _stations.get_children()
	for i in chips.size():
		var chip: PanelContainer = chips[i]
		chip.visible = i < ids.size()
		if not chip.visible:
			continue
		var id: String = ids[i]
		_set_chip(chip, ItemIcons.picture("hand") if id == "" else ItemIcons.of_item(id))
		chip.tooltip_text = "[by_hand]" if id == "" else (Lang.t(Items.title(id)) if near.has(id) else Lang.f("[s_too_far]", [Items.title(id)]))
		chip.modulate = Color.WHITE if id == "" or near.has(id) else Color(1, 1, 1, 0.35)


## The panel of the recipe chosen: what it makes and its weight, a picture for each
## thing it uses up and keeps with how many the bag has of how many, its station and
## tools (red when missing), its time, its by-products; the buttons work only when it
## can be made now.
func _show_details(near: Dictionary) -> void:
	var r := Crafting.get_recipe(_chosen)
	_details.visible = not r.is_empty()
	if r.is_empty():
		# No recipe to show its slots under: what others left in the station it is opened at is there to take all the same.
		var left: Array = []
		if not _station.is_empty() and Items.alone(_station.item) > 0.0:
			left = game.workshop.alone_stations({"at": _station.item}).filter(func(e: Dictionary) -> bool: return not e.items.is_empty())
		_work_panel.visible = not left.is_empty()
		_work.show_stations(left, 0.0)
		return
	var inv = game.workshop.stock()
	_named = r.makes
	_icon.texture = ItemIcons.of_item(Crafting.shows(r))
	_title.text = Lang.f("[s_times_d]", [r.title, r.count]) if r.count > 1 else Lang.t(r.title)
	_get.visible = _free()
	_pin.visible = not closed_here.has(r.id)
	_light_pin()
	_show_need(r)
	_show_again()
	fit_title()
	var needs := []
	for id in r.needs:
		var have: int = inv.count(id)
		needs.append([ItemIcons.of_item(id), "%d/%d" % [r.needs[id], have], have < r.needs[id], Lang.t(Items.title(id))])
	# Any items of a group (two fish of any kind): the picture of the kind held most.
	for g: String in r.get("any", {}):
		var have := Crafting.group_count(r, g, inv)
		needs.append([ItemIcons.of_group(g, inv), "%d/%d" % [r.any[g], have], have < r.any[g], Lang.t(Items.group_title(g))])
	var at := []
	if r.at != "":
		at.append([ItemIcons.of_item(r.at), "" if near.has(r.at) else "[no_n2]", not near.has(r.at), Lang.t(Items.title(r.at))])
	else:
		at.append([ItemIcons.picture("hand"), "", false, "[by_hand_without_a_station]"])
	var tools := []
	for kind: String in r.tools:
		var has := Tools.holds(inv, kind)
		var name := Items.tool_title(kind)
		tools.append([ItemIcons.of_tool(kind), "" if has else "[no_n2]", not has,
			name.left(1).to_upper() + name.substr(1) + (Lang.f("[wear_per_item]", [r.wear]) if r.wear > 0 else "")])
	# The time of the recipe at the character's skill of its work.
	var secs: float = game.workshop.time_of(r)
	var time := [[UiStyle.icon("clock"), Lang.f("[s]", [roundi(secs)]), false, tr("[crafting_time]") +
		(Lang.f("[without_the_skill_s]", [roundi(r.time)]) if roundi(secs) < roundi(r.time) else "")]]
	if Crafting.puts(r):
		# Laid into a store at once (Workshop.put_in); what ferments there says what it turns into and when.
		var into := Items.ferments_to(r.makes) if Items.ferments_at(r.at, r.makes) > 0.0 else ""
		time = [[UiStyle.icon("clock"), "0", false, tr("[laid_in_at_once]")]]
		if into != "":
			# Called by what it turns into (Crafting.shows): the game days it takes in the barrel or the press.
			var days := maxi(1, roundi(Items.ferments(r.makes)))
			time = [[UiStyle.icon("clock"), Lang.f("[game_d]", [days]), false,
				Lang.f("[turns_into_s_in_d_days]", [Lang.t(Items.title(r.makes)), days, Lang.t(Items.title(into))])]]
	elif game.workshop.works_alone(r):
		# Left at a station that works by itself: game hours, and the character is free meanwhile.
		time = [[UiStyle.icon("clock"), StationWork.wait(game, r.at, game.workshop.left_days(r, {}, 1)), false,
			tr("[cooks_itself_hint]" if Items.quick(r.at) else "[makes_itself_hint]")]]
	var also := []
	for e: Dictionary in r.also:
		var share := roundi(e.chance * 100.0)
		also.append([ItemIcons.of_item(e.item), "+%d" % e.count if share >= 100 else "%d%%" % share, false,
			Lang.f("[byproduct]", [Lang.t(Items.title(e.item)), e.count, "" if share >= 100 else Lang.f("[chance]", [share])])])
	var made := []
	for g: Array in FactChips.item_groups(Crafting.shows(r), r.count):
		made.append_array(g[1])
	# What the maker's hand at this kind of thing adds to it (Mastery), with the hallmark it will carry; nothing to one
	# its recipe keeps poor (Quality.mastered).
	var better := Mastery.bonus(game.character.skills, r.makes)
	if better > 0 and int(r.quality_cap) >= Quality.MAX:
		var hallmark := Mastery.hallmark(game.character.skills, r.makes)
		made.append([Hallmarks.icon(hallmark), "+%d" % better, false, Lang.f("[the_hand_makes_better]",
			[Skills.of_role(Mastery.kind_of(r.makes)).title, Hallmarks.title(hallmark), better])])
	_show_dyes(r)
	if _dye != "" and _dye_row.visible:
		needs.append(_dye_chip(1))
	var can := Crafting.can_make(r, inv, near, game.workshop.season())
	var times := _times(r, inv) if can else 0
	var batch := _show_batch(r, times)
	# Its materials short and the switch «Делать вместе с заготовками» on: the parts made
	# first from what is there (Workshop.parts_plan), each with how many, and it can be started.
	# Switched off, «>|» queues only those parts; «сделать» waits for them.
	var parts := []
	var with_parts := bool(game.settings.value("craft_parts", false))
	var parts_only := false
	var once: Dictionary = {} if can else CraftPlan.parts_of(r, game.workshop.parts_plan(r, 1, inv))
	if not once.is_empty():
		for id: String in once:
			parts.append([ItemIcons.of_item(id), "×%d" % once[id], false, Lang.t(Items.title(id))])
		if with_parts:
			# Planned up to a row's worth only: the panel plans it again at each change.
			var chain: Array = game.workshop.parts_plan(r, CraftQueue.MAX_JOBS, inv)
			times = CraftPlan.times_in(r, chain)
			# What a station near is making for it is waited for.
			can = times > 0 and not game.workshop.parts_coming(chain)
		else:
			parts_only = true
	# Closed by a level (opened at its station): the skill it needs and has, and in words instead of «сделать».
	var skill := []
	var short: bool = closed_here.has(r.id)
	_make.visible = not short
	closed_line.visible = short
	if short:
		var role: String = closed_here[r.id][0]
		var title: String = Skills.of_role(role).title
		var skills = game.character.skills
		skill.append([UiStyle.icon("star"), "%d/%d" % [r.level, skills.best_level_of(role)], true, Lang.t(title)])
		closed_label.text = Lang.f("[needs_skill]", [title, int(r.level)])
		if NewsMarks.kind("craft/closed") != "":
			NewsMarks.see("craft/closed")
	_facts.show_groups([["[book_skill]", skill], ["[materials]", needs], ["[parts_first]", parts], ["[where]", at],
		["[with]", tools], ["[time]", time], [_batch.text, [] if short else batch], ["[product]", made], ["[byproduct_n2]", also]])
	_make_one.disabled = not can
	# What a station makes by itself is laid into it, as with the bag's own button (InventoryDetails.USES).
	var lays: bool = game.workshop.works_alone(r)
	_make_one.icon = UiStyle.icon("to_chest" if lays else "hammer")
	_make_one.tooltip_text = "[lay_into_the_station]" if lays else "[make_one]"
	_make_five.visible = times >= 5 and not _batch.visible
	_make_most.visible = times > 1
	_make_parts.visible = parts_only
	# Its parts already in the queue: «>|» waits for them too.
	_make_parts.disabled = parts_only and game.workshop.queued_any(once)
	if parts_only:
		_make_one.custom_minimum_size.x = roundf(TabRow.WIDE * 2.0 / 3.0)
		_make_parts.custom_minimum_size.x = TabRow.WIDE - _make_one.custom_minimum_size.x + 2
	elif _make_most.visible or _batch.visible:
		_make_one.custom_minimum_size.x = roundf(TabRow.WIDE * 2.0 / 3.0)
		for b: Button in [_make_five, _batch, _make_most]:
			b.custom_minimum_size.x = TabRow.WIDE - _make_one.custom_minimum_size.x + 2
	else:
		_make_one.custom_minimum_size.x = TabRow.WIDE


## A full slot of recipe `r`, made `times` times at most now, for a station that works by itself: «×N», N a
## full stack of what it makes (less when there is less to make it of; no word on it, the owner's pick of
## 2026-12-22), and the stations near it is laid into with what lies in them. Gives the facts of it: the
## game hours it takes, shown under the button's own «×N».
func _show_batch(r: Dictionary, times: int) -> Array:
	var shop = game.workshop
	var near: Array = shop.alone_stations(r) if Items.alone(r.at) > 0.0 else []
	_work_panel.visible = not near.is_empty()
	_work.show_stations(near, shop.alone_days(r))
	_batch.visible = Items.alone(r.at) > 0.0 and Workshop.times_a_slot(r) > 1
	if not _batch.visible:
		return []
	NewsMarks.watch(_batch, "craft/batch")
	var stack := Workshop.times_a_slot(r)
	var n := mini(times, stack) if times > 0 else stack
	_batch.text = "×%d" % (n * int(r.count))
	_batch.disabled = shop.why_not(r) != ""
	var days: float = shop.left_days(r, {}, n)
	var wait := StationWork.wait(game, r.at, days)
	var burns: bool = Items.get_item(r.at).fire.here
	if Items.quick(r.at):
		_batch.tooltip_text = Lang.f("[lay_a_slot_on_the_fire]", [wait])
		return [[UiStyle.icon("clock"), wait, false, Lang.t("[cooks_itself_hint]")]]
	_batch.tooltip_text = Lang.f("[leave_a_batch]" if burns else "[fill_a_slot]", [maxi(1, ceili(days * 24.0))])
	return [[UiStyle.icon("clock"), wait, false, Lang.t("[a_batch_makes_itself]" if burns else "[makes_itself_hint]")]]


## How many times recipe `r` can be made from what bag `inv` holds (its materials), MOST
## at the most.
static func _times(r: Dictionary, inv) -> int:
	var n := MOST
	for id in r.needs:
		n = mini(n, inv.count(id) / int(r.needs[id]))
	for g: String in r.get("any", {}):
		n = mini(n, Crafting.group_count(r, g, inv) / int(r.any[g]))
	return n


## The panel of the queue: a cell for each job that fits, the one chosen named with
## its time left (or what it waits for), the first job's progress, the buttons.
func _show_queue() -> void:
	var shop = game.workshop
	var jobs: Array = shop.queue.jobs
	# An empty queue is not shown.
	_queue_panel.visible = not jobs.is_empty()
	var groups: Array = shop.queue.groups()
	_queue_count.text = "%d/%d" % [groups.size(), CraftQueue.MAX_JOBS]
	for c in [_controls, _job_row, _job_info]:
		c.visible = not jobs.is_empty()
	_pause.icon = UiStyle.icon("play" if shop.paused else "pause")
	_pause.tooltip_text = "[continue]" if shop.paused else "[pause]"
	TabRow.light(_pause, shop.paused)
	if jobs.is_empty():
		_job = 0
		return
	_job = clampi(_job, 0, jobs.size() - 1)
	# A cell for each job when they all fit, else one for each row «×N» (the jobs of one
	# recipe side by side: CraftQueue.groups; the user's pick, 2026-12-20).
	_rows = groups
	if jobs.size() <= _job_fit:
		_rows = []
		for i in jobs.size():
			_rows.append([i, 1])
	var n := mini(_rows.size(), _job_fit)
	var at := 0
	for k in _rows.size():
		if _job >= _rows[k][0] and _job < _rows[k][0] + _rows[k][1]:
			at = k
			_job = _rows[k][0]
	while _job_slots.size() < n:
		var cell = HotbarSlot.new(JOB_SLOT)
		cell.narrow = true
		cell.pressed.connect(_choose_job.bind(_job_slots.size()))
		_job_row.add_child(cell)
		_job_row.move_child(cell, _job_slots.size())
		_job_slots.append(cell)
	for i in _job_slots.size():
		var cell = _job_slots[i]
		cell.visible = i < n
		if cell.visible:
			var row: Array = _rows[i]
			var r := Crafting.get_recipe(jobs[row[0]].recipe)
			cell.texture = ItemIcons.of_item(r.get("makes", ""))
			var made := int(r.get("count", 1)) * int(row[1])
			cell.number = "×%d" % made if made > 1 else ""
			cell.selected = i == at
	_job_more.visible = _rows.size() > n
	_job_more.text = "+%d" % (_rows.size() - n)
	# The job chosen by its time left (its name is on its cell's tooltip).
	var r := Crafting.get_recipe(jobs[_job].recipe)
	var name := r.get("title", jobs[_job].recipe) as String
	var text := ""
	if _job > 0:
		text = Lang.f("[phrase_n4]", [(at + 1)])
	elif shop.paused:
		text = "[paused]"
	elif shop.waiting():
		text = "[waiting]"
		name += Lang.f("[waiting_n2]", [_where(r)])
	else:
		text = Lang.f("[s]", [ceili(jobs[0].left * game.workshop.time_of(r) / maxf(0.001, float(r.get("time", 1.0))))])
	_job_label.text = text
	_job_label.tooltip_text = name
	for i in n:
		_job_slots[i].tooltip_text = Crafting.get_recipe(jobs[_rows[i][0]].recipe).get("title", "")
	_progress.value = shop.queue.progress()


## Cell `i` of the queue tapped: its job (the first of its row) chosen.
func _choose_job(i: int) -> void:
	_job = _rows[i][0] if i < _rows.size() else i
	_show_queue()


## The chosen cell of the queue cancelled: its job, or its whole row when it shows one «×N».
func _cancel_chosen() -> void:
	for row: Array in _rows:
		if row[0] == _job and row[1] > 1:
			game.net.request(Protocol.CRAFT_CANCEL, [_job, true])
			return
	game.net.request(Protocol.CRAFT_CANCEL, [_job])


## What the first job waits for: its station, a tool or a thing it keeps.
func _where(r: Dictionary) -> String:
	return game.workshop.waits_for(r)


## Takes `px` UI pixels off the cells of recipes (they scroll), so the window fits the
## screen's height.
func shrink_list(px: float) -> void:
	# The row's height is the cells' or the kinds' beside them, whichever is taller.
	var row_h := maxf(_scroll.custom_minimum_size.y, maxf(_tabs.get_combined_minimum_size().y,
		_wear_tabs.get_combined_minimum_size().y))
	_cap = maxi(slot, int(row_h - ceilf(px)))
	_fit_list()


## The cells and the kinds beside them take `spare` UI pixels more: the window is taller than what the tab asks for.
func fill(spare: float) -> void:
	var h := (_middle if _split.vertical else _split).get_combined_minimum_size().y + spare
	_scroll.custom_minimum_size.y = h
	for tabs: IconTabs in [_tabs, _wear_tabs]:
		tabs.fit_height(h, Items.CATEGORIES.size() + 2, true)


## The cells as tall as their rows, up to the limit; true when that changed the height.
## Past ROWS whole rows (or the room the window has) the list scrolls.
func _fit_list() -> bool:
	var full := maxi(slot, ceili(_grid.get_combined_minimum_size().y))
	var row := slot + 4
	var h := float(full)
	if full > mini(_cap, ROWS * row - 4):
		var rows := clampi((mini(_cap, ROWS * row - 4) + 4) / row, 1, ROWS)
		h = rows * row - 4
	# As many kinds on the left as fit beside ROWS rows of cells, fewer when the window
	# has less room (shrink_list).
	_tabs.fit_height(mini(_cap, ROWS * row - 4))
	_wear_tabs.fit_height(mini(_cap, ROWS * row - 4))
	if h == _scroll.custom_minimum_size.y:
		return false
	_scroll.custom_minimum_size.y = h
	return true


## The cell of recipe `r`, made and put at the end of the grid.
func _make_cell(r: Dictionary) -> void:
	var cell = HotbarSlot.new(slot)
	cell.texture = ItemIcons.of_item(Crafting.shows(r))
	cell.tooltip_text = Lang.t(r.title)
	# Picked as the finger lifts: a finger dragged over the cells scrolls them.
	cell.on_release = true
	cell.pressed.connect(func() -> void:
		if _drag.take_tap():
			_choose(r.id))
	cell.holds = true
	cell.held.connect(_hold_recipe.bind(cell, r.id))
	_grid.add_child(cell)
	_cells[r.id] = cell


## Puts the cell of recipe `r`, the `i`th listed, in its place, shown or not by the kind
## and the words searched for, faded when it can't be made now; true when shown.
func _place_cell(cell: Control, r: Dictionary, i: int, inv, stations: Dictionary) -> bool:
	cell.custom_minimum_size = Vector2(slot, slot)
	# By kind (see _by_kind; a move sorts the grid again: only when needed).
	var at := mini(i, _grid.get_child_count() - 1)
	if cell.get_index() != at:
		_grid.move_child(cell, at)
	# Words searched for look through every kind (the user's pick, 2026-12-03).
	# A recipe laying a thing into a store (Crafting.puts) shows on «all» and its store's tab, not
	# on the tab of its thing's kind.
	# One a level keeps closed shows on its station's tab alone.
	var short: bool = closed_here.has(r.id)
	if short:
		cell.visible = search.words() == "" and _tabs.chosen.begins_with("@")
	else:
		cell.visible = _found().has(r.id) if search.words() != "" \
			else _tabs.chosen == "" or (r.at in _made_here if _tabs.chosen.begins_with("@") \
				else not Crafting.puts(r) and Items.category(r.makes) == _tabs.chosen)
	cell.closed = int(r.level) if short else 0
	cell.number = "×%d" % r.count if r.count > 1 and not short else ""
	cell.fade = 1.0 if not short and Crafting.can_make(r, inv, stations, game.workshop.season()) else 0.45
	return cell.visible


## The cells of the recipes the last refresh listed but had no time to make: GROW_MS of
## them a frame, each put in its place as refresh_now would; the list's height follows
## when the last one is made.
func _grow() -> void:
	var start := Time.get_ticks_msec()
	var inv = game.workshop.stock()
	var stations: Dictionary = game.workshop.stations()
	for i in _listed.size():
		var r: Dictionary = _listed[i]
		if _cells.has(r.id):
			continue
		if Time.get_ticks_msec() - start >= GROW_MS:
			return
		_make_cell(r)
		var cell = _cells[r.id]
		_place_cell(cell, r, i, inv, stations)
		cell.selected = r.id == _chosen
	_growing = false
	_mark_new()
	# Nothing was shown before (the first cells were all of other kinds): a refresh
	# chooses one and shows its details.
	if _chosen == "":
		refresh_now()
		return
	_fit_list()
	if on_layout.is_valid():
		on_layout.call()


## Called every frame while the window is open: the refresh asked for, a refresh when
## the player walked up to a station or away, the cells still to make, else the
## progress of the first job.
func refresh_progress() -> void:
	if not is_visible_in_tree():
		return
	var now := Time.get_ticks_msec()
	var look := now - _stations_at >= STATIONS_EVERY
	if look:
		_stations_at = now
	if (_dirty and _refreshed_at != Engine.get_process_frames()) or look and (str(game.workshop.stations().keys()) != _stations_seen
			or _stock_key(game.workshop.stock()) != _stock_seen):
		refresh_now()
		return
	if _growing:
		_grow()
	var queue = game.workshop.queue
	var jobs: Array = queue.jobs
	if not jobs.is_empty():
		_progress.value = queue.progress()
		var left := ceili(jobs[0].left)
		if left != _left_shown:
			_left_shown = left
			_show_queue()


## What the chests near hold (Workshop.stock) and which of it is still being made there
## (Inventory.works), as a key: the grid is made again when they change or others come near
## (the bag tells by its own signal).
static func _stock_key(stock) -> int:
	var key := []
	for c in stock.chests:
		key.append(c.get_instance_id())
		key.append(c.slots.hash())
		key.append(c.works.hash())
	return key.hash()


## A sunken panel in `parent`.
func _panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.well())
	parent.add_child(p)
	return p


## A small well with a picture (a station's).
func _chip() -> PanelContainer:
	var p := PanelContainer.new()
	var box := UiStyle.slot()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, 4)
	p.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	row.add_child(_picture(null, 12))
	return p


func _set_chip(chip: PanelContainer, texture: Texture2D) -> void:
	chip.get_child(0).get_child(0).texture = texture


func _picture(texture: Texture2D, side: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(side, side)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
