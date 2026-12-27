extends "res://src/client/ui/kit/window.gd"
## The inventory window (plan/design/ui.md, section 5): the tabs «Персонаж» (PersonPanel:
## the character drawn big, what is worn and held round it, the skills), «Сумка»,
## «Крафт», «Земля» (LandPage, only on land claimed) and «Команда» (TeamPage, only on
## a server) are joined as one, a button tall (TabRow.tabs). A tap on a slot of the figure
## works as a tap on a hand of the hotbar (the next tool) or takes off and puts on what
## is worn there (see _tap_person); a thing to wear chosen in the bag first goes on at
## the tap. The panel at the bottom is shared by the character's tab and the bag's. The
## window is as wide whatever it shows (wider on the craft tab of a wide screen): the bag's
## slots, ROWS rows of them showing (they scroll), with a column of tabs by kind of
## item on the left (the other slots dim; as many as fit beside the slots, the rest
## scroll). The storages within reach stand under the bag in the same list, each under a strip
## (FoldStrip) that folds it and has its own buttons at the end: put into it, take
## all out of it, take it into the bag. A tap picks a slot, a tap on another picks that one
## (with «сортировка вручную» on, it moves the stack there, swaps the two or tops up a stack
## of the same item, and lets it go); a tap on the chosen one lets it go. The panel at the bottom keeps its
## height whether a stack is chosen or not: at its top the chosen stack's picture and name (its count
## only for more than one) and the switches (BagSwitches), which say how the window works; then what the
## stack is as named groups of small wells side by side (FactChips.item_groups: weight, food, the
## bag, the tool's work, what a weapon shoots, wear), or with nothing chosen what the switches are at, in
## words; and a line of buttons that do one thing each (_build_actions). A weapon with nothing in the
## bag to shoot shows inactive (HotbarSlot.inactive), its «Заряды» a red «нет». Of a skill or a state of the character
## tapped (_tell_of) the panel tells in the same room what it does (PersonHints). The craft
## tab (CraftPanel) has its own cells and panels; opened at a station it starts there.
## Opens over the running world, which goes on; taps inside it do not reach the world.

const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const ThingLink := preload("res://src/client/ui/bag/thing_link.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const LandPage := preload("res://src/client/ui/people/land_page.gd")
const TeamPage := preload("res://src/client/ui/people/team_page.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Treasure := preload("res://src/shared/game/treasure.gd")
const Books := preload("res://src/shared/game/books.gd")
const Notes := preload("res://src/shared/game/notes.gd")
const CardThings := preload("res://src/shared/game/card_things.gd")
const SeaPost := preload("res://src/shared/game/sea_post.gd")
const Whetstone := preload("res://src/shared/game/whetstone.gd")
const Marks := preload("res://src/shared/game/marks.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const CraftPanel := preload("res://src/client/ui/bag/craft_panel.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PersonPanel := preload("res://src/client/ui/character/person_panel.gd")
const PersonHints := preload("res://src/client/ui/character/person_hints.gd")
const WearList := preload("res://src/client/ui/bag/wear_list.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Fishing := preload("res://src/shared/game/fishing.gd")
const Specimens := preload("res://src/shared/game/specimens.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const SlotDrag := preload("res://src/client/ui/bag/slot_drag.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
## The buzz of a stack taken up by the finger, ms.
const LIFT_BUZZ_MS := 14
## How soon a second tap on the stack just picked opens its card, ms.
const DOUBLE_TAP_MS := 400
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const HoldButton := preload("res://src/client/ui/kit/hold_button.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const NotchPanel := preload("res://src/client/ui/kit/notch_panel.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const BagSwitches := preload("res://src/client/ui/bag/bag_switches.gd")
const BuildMode := preload("res://src/client/input/build_mode.gd")
const FarmMode := preload("res://src/client/input/farm_mode.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Phrases := preload("res://src/client/common/phrases.gd")
const Keys := preload("res://src/client/input/keys.gd")
const StationSlots := preload("res://src/client/ui/bag/station_slots.gd")
const StoreHeads := preload("res://src/client/ui/bag/store_heads.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const StoreOrder := preload("res://src/client/ui/bag/store_order.gd")
const StoreTypes := preload("res://src/client/ui/bag/store_types.gd")
const StationLoads := preload("res://src/shared/game/station_loads.gd")

## Room kept between the window and the edges of the screen, in UI pixels.
const EDGE := 4
## Room kept free at the bottom of the screen for the hotbar (its frame and the tab
## with the bag's load on it).
const HOTBAR := 68
## Where the window stands (`low`).
enum { MIDDLE, OVER_BAR, TO_BOTTOM }
## The room between a window at the bottom (OVER_BAR) and the hotbar, in UI pixels.
const LOW_GAP := 6
## The most of an upright screen's height a window at the bottom (`low`) takes: the
## rest above it is where the view shows the character (Hud.lift_view).
const LOW_SHARE := 0.5
## The room inside the window's frame (UiStyle.TIGHT).
const FRAME := 6
## The least height of a wide screen, in UI pixels, on which the window stands in one part
## where its two do not fit across; on a lower one (a large interface on a phone) it is drawn
## smaller (`fit_scale`), laid out as on a screen that high or, in its two parts, TWO_TALL high.
const ONE_TALL := 350
const TWO_TALL := 400
## The gap between the columns of tabs and the slots.
const GAP := 4
## Slots across; and the side of a slot, the larger when the window fits the screen.
const COLUMNS := 8
## The rows of the bag's slots shown before they scroll (and half the next).
const ROWS := 4
## The room between the bag's slots and a chest's, and between chests.
const CHEST_GAP := 2
## The height of the line of buttons at the panel's foot.
const LINE_TALL := 30
## How long a storage tapped in the world waits for its strip to be laid out and glided
## to, in ms (_glide).
const GLIDE_WAIT := 3000
const SLOT := 40
const SLOT_SMALL := 36
## How long a button that asks first stays red, in seconds (TwoTap).
const ASK_WAIT := 3.0
## The least width of the craft tab's column of the recipe and the queue beside the cells on
## a wide screen, in UI pixels; it takes what the page leaves of a window of two parts
## (Kit.WIDTH_DOUBLE, `_side_width`).
const CRAFT_SIDE := 300
## The width of the wide button of the panel at the bottom (as three small ones joined).
const USE_WIDTH := TabRow.WIDE
## The head's tabs: key, name and picture (UiStyle.ICONS, shown when more than three tabs
## show, _label_tabs).
const TAB_NAMES := [["person", "[character]", "person"], ["bag", "[bag]", "backpack"], ["craft", "[craft]", "hammer"],
	["land", "[land]", "land"], ["team", "[team_n3]", "team"]]
## What the wide button does: its picture and tooltip.
const USES := {
	"take": ["act_take", "[take_in_hand]"], "eat": ["act_eat", "[eat_one]"], "drink": ["act_eat", "[drink]"], "heal": ["act_heal", "[bandage_wounds]"],
	"refuel": ["feed", "[refuel_with_tar_or_fat]"],
	"place": ["act_place", "[place_nearby]"], "plant": ["act_plant", "[plant_in_front]"],
	"wear": ["act_wear", "[put_on_the_character]"], "build": ["hammer", "[build_build_mode]"],
	"farm": ["act_plant", "[garden_farming_mode]"], "launch": ["act_place", "[launch_on_the_water]"], "off": ["take", "[take_off]"], "free": ["take", "[free_the_hand]"],
	"open": ["act_open", "[open_it]"], "read": ["act_read", "[read_it]"],
	"write_book": ["act_read", "[write_in_the_book]"], "write_note": ["act_read", "[write_the_note]"],
	"hang_note": ["act_place", "[hang_the_note]"],
	"album": ["cards", "[album_put]"], "sharpen": ["act_sharpen", "[sharpen_the_most_worn_tool]"],
	"cast": ["act_cast", "[throw_into_the_sea]"], "out": ["from_chest", "[take_from_the_chest]"],
	"back": ["from_chest", "[take_back_unfinished]"], "lay": ["to_chest", "[lay_into_the_station]"],
}
## The tips of «в хранилище» by what the lock keeps in the bag (BagSwitches): putting everything, and each to its like;
## on a storage's strip the latter puts there only what lies there already (the lock off, on).
const PUT_ALL_TIPS := ["[move_everything_to_the_chest]", "[move_all_but_the_first_row]", "[move_all_but_the_favourites]",
	"[move_all_but_the_first_row_and]"]
const SPREAD_TIPS := ["[spread_everything]", "[spread_all_but_the_first_row]", "[spread_all_but_the_favourites]",
	"[spread_all_but_the_first_row_and]"]
const PUT_ALIKE_TIPS := ["[put_in_what_lies_here]", "[put_in_what_lies_here_but]"]
## The key of the bag's own strip among the folded ones (_folded).
const OWN := "bag"

var game
## The side of a slot now (see fit).
var slot := SLOT
var _person_tab: Button
var _bag_tab: Button
var _craft_tab: Button
## The tab «Земля», shown while the player stands on land claimed (LandPage).
var _land_tab: Button
var land_page: LandPage
## The tab «Команда», shown only on a server (TeamPage).
var _team_tab: Button
var team_page: TeamPage
var _tab := "bag"
var _bag_page: VBoxContainer
## The row of the kinds and the slots.
var _bag_row: HBoxContainer
## The tab «Персонаж», in a list that scrolls only where the window is short of room for
## it with the least of the skills (a very short screen, a large interface), and the drag that scrolls it.
var person: PersonPanel
## The lists the body's slots there open when held (WearList); the hands' is the HUD's (HandTools).
var wear: WearList
var _person_scroll: ScrollContainer
var _person_drag: DragScroll
## The panel at the bottom (the chosen stack or slot of the figure), under the bag and
## the character; right of them on a wide screen (see fit), as the craft tab's recipe.
var _bottom: NotchPanel
## The bag's or the character's page and that panel: one under the other on a tall screen,
## side by side on a wide one; `_pages` holds the two pages.
var _body: BoxContainer
var _pages: VBoxContainer
## The panel's width inside the window: the bag's on a tall screen, the side panel's beside it.
var _details_width := 0
## On a wide screen it stands as tall as the page beside it: this room keeps its buttons
## at its foot.
var _details_gap: Control
## The slot of the figure chosen (a slot of Inventory.WEAR_SLOTS, "hand0", "hand1"), "" for none.
var _worn := ""
## The skill or the state of the character the panel tells about (PersonPanel.asked), "" for none, and what it tells
## (PersonPanel.hint).
var _told := ""
var _hint := {}
## The bag's slot the last thing worn by a tap on the figure's chosen slot came from,
## where what was worn before came off: the next tap wears the next thing past it.
var _wear_from := -1
## The bag's slots scroll when there are more than the screen has room for.
var scroll: ScrollContainer
var craft: CraftPanel
var _kinds: IconTabs
var _grid: GridContainer
var slots := []
## The list of the bag's slots and the chests'.
var list: VBoxContainer
## The strip over the bag's own slots, shown with a storage under them, the part it folds and the box of the two.
var _own_line: FoldStrip
var _own_part: FoldPart
var _own_box: Control
## For each storage within reach, in the order of chests: its grid and cells, the strip over them, the part it folds
## (FoldPart), the box of the two and the strip's buttons «put» (null for a station), «out» and «lift» (null for one that is not taken up), and a station's fire
## (StationSlots.fit_strip).
var chest_grids := []
## The headings over the storages of each type near, and the ways to them at the end of the bag's strip.
var heads: StoreHeads
## The ids «каждое к своему» may take out of the bag (Inventory.going), while the switch says so.
var _going := {}
## The storages folded (_fold_key), while the game runs: the bag's own slots as OWN.
var _folded := {}
## The one a tap folds or opens now: it moves, the others stand at once as they are to be.
var _moved := ""
## What is looked for among the things shown, by the search and the kind chosen (sought). While it is searched for: the
## storages that have held it since its words were typed, the only ones shown, and which parts are open (true) or folded,
## as the search or a tap since left them, by _fold_key. Nothing of the list goes from under the finger as things are taken
## out: only other words show other storages.
var _seek := StoreSeek.new()
var _found := {}
var _open_now := {}
## Whether it finds nothing, in the bag nor in the storages near: with nothing chosen the panel says so, and where such a
## thing comes from «Книга знаний» tells, if it lists one (`_in_book`): those words open the book with the same search.
var _nowhere := false
var _in_book := false
## The panel's switches, by the chosen stack's name.
var switches: BagSwitches
var _info: Label
var _facts: FactChips
## What the switches are at, in words, in place of a thing's facts while nothing is chosen.
var _state_words: Label
## «Взять» into the hand in use, «Съесть» for food, «Поставить» for what is set down,
## «Посадить» for a bush.
var _use: Button
## When the launch button last looked for water (msec; -1: it is not the launch button now).
var _launch_look := -1
## The vessel the «launch» button is lit for (its hull must fit on the water near).
var _launch_item := ""
const LAUNCH_LOOK_MSEC := 250
## The pictures of the things in the bag are read while the window is shut (warm_icons),
## WARM_USEC a frame: the first look into a bag of 230 kinds of things read 230 pictures
## in one tap, a second in a phone's browser. The next slot to look at, -1 when every
## picture was read since the bag last changed, and the bag looked at.
const WARM_USEC := 2000
var _warm_at := 0
var _warm_of: Variant = null
## Whether the pictures of the kinds' tabs (IconTabs.kinds) were read.
var _kinds_warm := false
## Microseconds and frames the first reading ahead took, told once in the log.
var _warm_us := 0
var _warm_frames := 0
var _warm_told := false
var _repair: Button
## What the button that mends does now: true sharpens with a whetstone of the bag, false repairs at a station (_show_mend);
## and when that was last looked at, -1 while the button is hidden.
var _whets := false
var _mend_look := -1
## Sets a light (a torch, a candle) down in front; the wide button takes it in hand.
var _set_down: Button
## The panel's line of buttons (_build_actions), and the main one with repair and «поставить» joined to it.
var _use_side: HBoxContainer
## The line of buttons at the panel's foot; a skill or a state told of has none, its words stand there.
var _actions: HBoxContainer
## The other things that can be made of what lies in the station's slot chosen (StationSlots.show_others).
var _others: HBoxContainer
## The station opened by a tap on it, {} for none: its slots stand first in the list, right over the bag's, till the
## window is closed.
var _ahead := {}
## Whether the main button lays the chosen thing of the bag into the station opened (_station).
var _lays_in := false
var _destroy: Button
## Throws the chosen stack away; held, one of it or half.
var _drop: HoldButton
## Puts into the storages what the switch says, and takes all out of them.
var _put_in: Button
var _all_out: Button
## The buttons that ask first: the bin, and «забрать всё из хранилищ» with several near.
var _asks := TwoTap.new(ASK_WAIT)
## Whether the main button takes the chosen stack out of a chest.
var _takes_out := false
## The chosen stack's picture by its name (_info): both are a button that opens its card in «Книга знаний», with «?» till
## that was opened once (_marks).
var _link: ThingLink
## At the right of the name: the level of the skill told of and the way to the next, the time a state has left.
var _aside: Label
var _icon: TextureRect
var _marks: BookMarks
## Dragging over the bag's slots scrolls them.
var drag: DragScroll
## A finger (or the mouse) carries a stack to another cell of the bag or a chest (see _build_bag).
var slot_drag: SlotDrag
## When a tap last picked a stack (Time.get_ticks_msec): a second one soon after opens its card.
var _picked_ms := -100000
## «Поиск» over the bag's slots, shown by pulling them down (PullSearch): the stacks of
## other names are dimmed, as those of the other kinds.
var _search: PullSearch
## The chosen stack: the bag it is in (the character's or a chest's) and its slot.
var taken_from = null
var _at := -1
## The chests within reach (records of Props.placed), type by type (StoreTypes), in each the nearest first; the one the
## chest buttons work on (of the stack chosen last in a chest, else the nearest), and what they were at the last look (to
## notice walking up to one or away).
var chests: Array = []
## The entries of chests for the bags and chests lying in the bag, by slot: the item,
## the bag opened from it (Inventory.open), the slot as `cell` (how requests name it).
var _packed := {}
## The bag _packed was opened from, and whether it changed since.
var _packed_of = null
var _packed_dirty := true
## How many entries _packed had so far: each has its own number, by which it stays folded and under its strip.
var _packs := 0
## The bag changed since it was last put in order, or never was (_keep_order).
var _order_due := true
## Keeps the storages near in the same order.
var _stores := StoreOrder.new(self)
## The asks to sort the bag the server has not answered yet (sort_bag), and the chosen stack of the bag as the window last
## showed it, to be found again when what the server tells moves it (_tidy).
var _sorts := 0
var _picked = null
## The benchmark's: every cell and the figure shown anew on each refresh, as before optimization row 18 (its case
## «windows opened, built whole as before»; the cells' setters still draw only what changed).
var whole := false
## A refresh is asked for this frame (see _refresh_later).
var _refresh_due := false
## How many times the window was shown anew (refresh): a tap that already caused it does not do it again.
var _shown := 0
var chest_entry := {}
## The player chose chest_entry (a tap in it or on it in the world); else it is the nearest ordinary chest, or the nearest
## storage of another kind with none (`_nearest`; of those a search shows, _follow_search).
var _chest_chosen := false
var _nearest := {}
var _chests_seen := ""
## The storages near are others than those chest_grids shows: their strips are made as the bag's tab shows (refresh_state).
var _strips_due := false
## The head (tabs, the chest's or station's buttons, the cross) and its row of tabs,
## whose text takes less room when the head would be wider than the window (_fit_head).
var _head: HBoxContainer
var _tabs_row: HBoxContainer
## «Как я играю» (PlayWindow) by the cross, on the tab «Персонаж» with the player's consent (PlayLog).
var play: Button
## The storage (a record of Props.placed) or the type of them (StoreTypes.TYPES) the bag's list glides to once it is laid
## out (_glide), null for none.
var _glide_to: Variant = null


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	# The game goes on round it: nothing is darkened, and the world, the stick and the hotbar take their presses.
	backdrop = Color.TRANSPARENT
	build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A frame round slots and buttons, not text: kept thin for the phone's width.
	panel.add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	# A part's new size fits the window again (KitWindow), but not when what is shown now ends as tall as what was shown
	# before, though the window was sized between the two: its children are laid out again all the same.
	panel.sort_children.connect(func() -> void:
		if not panel.size.is_equal_approx(panel.get_combined_minimum_size()):
			_ask_refit())
	var head := _build_head()
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	_body = BoxContainer.new()
	_body.vertical = true
	_body.add_theme_constant_override("separation", 6)
	tabs.add_child(_body)
	_pages = VBoxContainer.new()
	_pages.add_theme_constant_override("separation", 6)
	_body.add_child(_pages)
	_build_pages(tabs)
	head.add_child(craft.station_buttons)
	head.add_child(land_page.head_buttons)
	play = TabRow.icon_button(UiStyle.icon("chart"), "[how_i_play]", func() -> void: game.hud.open_play())
	play.custom_minimum_size = Vector2(30, 30)
	head.add_child(play)
	var shut := TabRow.icon_button(UiStyle.icon("close"), "[close]", close)
	shut.custom_minimum_size = Vector2(30, 30)
	head.add_child(shut)
	_build_bag()
	_build_details()
	_build_wear()
	game.character.state_changed.connect(_refresh_later)
	game.placed.lit_changed.connect(_on_fire)
	game.placed.fuel_changed.connect(_on_fire)
	show_tab("bag")


## The lists of the figure's slots (WearList), in the HUD over the window.
func _build_wear() -> void:
	wear = WearList.new(game)
	wear.titles = PersonPanel.TITLES
	wear.right = PersonPanel.RIGHT.map(person.cell)
	add_child(wear)
	for k: String in PersonPanel.TITLES:
		# Before the list is put by the cell: the panel at the bottom may take other room with the slot chosen.
		person.cell(k).held.connect(_on_person_held.bind(k))
		if not k.begins_with("hand"):
			wear.attach(person.cell(k), k)


## Slot `k` of the figure held: it is chosen, as by a tap, and its list opens (WearList, HandTools).
func _on_person_held(k: String) -> void:
	let_go()
	_worn = k
	_wear_from = -1
	refresh()


## The head: the tabs joined, what can be done with the chest shown; the station's and
## the land's buttons and the cross are added once the pages are made.
func _build_head() -> HBoxContainer:
	var head := HBoxContainer.new()
	box.add_child(head)
	# The tabs joined as one, a button tall, the one shown lit amber (TabRow.tabs).
	var tabs_row := TabRow.tabs(TAB_NAMES.map(func(t: Array) -> Array: return [t[1], "", show_tab.bind(t[0])]), 30)
	head.add_child(tabs_row)
	_head = head
	_tabs_row = tabs_row
	_person_tab = tabs_row.get_child(0)
	_bag_tab = tabs_row.get_child(1)
	_craft_tab = tabs_row.get_child(2)
	_land_tab = tabs_row.get_child(3)
	_land_tab.visible = false
	_team_tab = tabs_row.get_child(4)
	_team_tab.visible = false
	game.land.changed.connect(_show_land_tab)
	# The free room of the head keeps the cross on the right.
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(room)
	return head


## The pages of the person, craft, land and team tabs.
func _build_pages(tabs: VBoxContainer) -> void:
	_person_scroll = ScrollContainer.new()
	_person_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pages.add_child(_person_scroll)
	_person_drag = DragScroll.new()
	_person_scroll.add_child(_person_drag)
	person = PersonPanel.new(game)
	person.picked.connect(_tap_person)
	person.asked.connect(_tell_of)
	person.told_changed.connect(_told_ran)
	person.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	person.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_person_scroll.add_child(person)
	craft = CraftPanel.new(game)
	craft.tab_button = _craft_tab
	craft.on_layout = _place
	craft.visible = false
	tabs.add_child(craft)
	land_page = LandPage.new(game)
	land_page.on_layout = _place
	land_page.visible = false
	tabs.add_child(land_page)
	team_page = TeamPage.new(game)
	team_page.on_layout = _place
	team_page.visible = false
	tabs.add_child(team_page)


## The bag tab: the kinds on the left, the slots of the bag and of the chests in reach.
func _build_bag() -> void:
	_bag_page = VBoxContainer.new()
	_bag_page.add_theme_constant_override("separation", 6)
	_pages.add_child(_bag_page)
	var middle := HBoxContainer.new()
	_bag_row = middle
	middle.add_theme_constant_override("separation", GAP)
	_bag_page.add_child(middle)
	_kinds = IconTabs.new()
	_kinds.picked.connect(func(_k: String) -> void: refresh())
	middle.add_child(_kinds)
	# The bag's slots and under them those of each chest within reach, one list: it
	# scrolls past ROWS rows, by its thin bar or a finger dragged over the slots.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", GAP)
	middle.add_child(column)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# As tall as the row (the kinds beside stand taller with their arrows), as the craft
	# tab's cells: the slots run on to the panel's foot, no empty strip under them.
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	drag = DragScroll.new()
	scroll.add_child(drag)
	_search = PullSearch.new(drag)
	# A stack held a moment is taken up and goes where the finger lets it go, another cell
	# of the list or the hotbar's slots and hands under the window, the list gliding at its
	# top and foot; a finger that moves at once scrolls.
	slot_drag = SlotDrag.new()
	slot_drag.cells = _all_cells
	slot_drag.far = _bar_cells
	slot_drag.can_lift = func(cell: Control) -> bool:
		var at := _cell_place(cell)
		return not at.is_empty() and at[0] != null and at[1] < at[0].slots.size() and at[0].slots[at[1]] != null
	slot_drag.lifted.connect(_drag_lifted)
	slot_drag.dropped.connect(_drag_dropped)
	slot_drag.put_down.connect(refresh)
	scroll.add_child(slot_drag)
	_search.changed.connect(refresh)
	column.add_child(scroll)
	list = VBoxContainer.new()
	# Between the bag and a chest, and between chests, a little more than between slots.
	list.add_theme_constant_override("separation", CHEST_GAP)
	scroll.add_child(list)
	_search.mount()
	_own_line = FoldStrip.new("backpack", "[bag]")
	_own_line.turned.connect(_fold.bind(OWN))
	_own_line.visible = false
	heads = StoreHeads.new(game, _own_line)
	heads.list = scroll
	heads.gap = CHEST_GAP
	heads.may_take = may_take
	heads.found = func(e: Dictionary) -> bool: return _found.has(_fold_key(e))
	heads.turned.connect(refresh)
	heads.led.connect(_show_type)
	heads.taken.connect(take_ready)
	_own_part = _fold_part(_own_line)
	_own_box = _own_part.boxed()
	list.add_child(_own_box)
	_grid = _slot_grid(_own_part.column, game.character.slots().size(), slots, tap_slot.bind(-1))


## The panel under every tab: the chosen stack, its facts and what can be done with it.
func _build_details() -> void:
	# The switches say how the bag works, not the chosen thing: they stand on the window itself, the panel goes round them
	# (the owner's ask, 2026-12-22).
	switches = BagSwitches.new(game, get_parent() as Control)
	switches.turned.connect(_turned)
	_bottom = NotchPanel.new(switches)
	_body.add_child(_bottom)
	var info := _bottom.rows
	_build_name_row(_bottom.head)
	_facts = FactChips.new()
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_facts)
	_state_words = UiStyle.label("", UiStyle.MUTED)
	_state_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(_state_words)
	_details_gap = Control.new()
	_details_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_gap.visible = false
	info.add_child(_details_gap)
	_build_actions(info)


## The chosen stack's picture and name, a button that opens its card in «Книга знаний».
func _build_name_row(name_row: HBoxContainer) -> void:
	_marks = BookMarks.new(game)
	_link = ThingLink.new("[knowledge_book]", _ask_book)
	_icon = _link.picture
	_info = _link.words
	name_row.add_child(_link)
	_aside = UiStyle.label("", UiStyle.MUTED)
	_aside.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aside.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aside.visible = false
	name_row.add_child(_aside)


## The line of buttons at the panel's foot, each for one thing (the owner's layout, 2026-12-22): on the left destroy
## the chosen stack (the second tap), throw it away, put into the storages near what the switch says, take all out of
## them; on the right (Kit's rule, the owner's pick 2026-12-20) the main one, wide and amber with the picture of what
## it does (take in hand, eat, set down, plant...), «починить» for a worn tool and «поставить» for a light joined to it.
func _build_actions(info: VBoxContainer) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.custom_minimum_size.y = LINE_TALL
	info.add_child(line)
	_actions = line
	_asks.paint = func(b: Button, on: bool) -> void: TabRow.light(b, on, on)
	_destroy = TabRow.icon_button(UiStyle.icon("trash"), "[destroy]", func() -> void:
		if _asks.ask(_destroy):
			destroy_chosen()
		else:
			refresh())
	_drop = HoldButton.new(UiStyle.icon("drop_all"), "[drop_all]")
	_drop.layer = get_parent() as Control
	_drop.rows = _drop_rows
	_drop.tapped.connect(_throw.bind(1 << 20))
	_drop.chosen.connect(func(i: int) -> void: _throw(_drop_counts()[i]))
	_put_in = TabRow.icon_button(null, "", func() -> void: put_in(chest_entry if switches.state("put") != BagSwitches.PUT_SPREAD else {}))
	_all_out = TabRow.icon_button(UiStyle.icon("from_chest_all"), "[take_everything_from_near]", take_all_out)
	for b: Button in [_destroy, _drop, _put_in, _all_out]:
		b.custom_minimum_size = Vector2(30, 30)
		line.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_use_side = HBoxContainer.new()
	_use_side.add_theme_constant_override("separation", -2)
	line.add_child(_use_side)
	# Mend a worn tool: at a station that mends, with what it is mended with, or with a whetstone of the bag (_show_mend).
	_repair = TabRow.icon_button(UiStyle.icon("act_repair"), "[repair_at_a_repair_station]", func() -> void:
		if _whets:
			NewsMarks.see("mend/whetstone")
		game.net.request(Protocol.SHARPEN if _whets else Protocol.REPAIR, [_at]))
	_repair.custom_minimum_size = Vector2(30, 30)
	_use_side.add_child(_repair)
	# A light (a torch, a candle) is taken into the hand by the wide part, and set down in the
	# build mode (its «Свет» tab, carried as a thing is) by the narrow part joined to it (the
	# user's ask, 2026-12-20).
	_set_down = _button("", func() -> void:
		var id: String = taken_from.slots[_at][0]
		# A written note, a collectible card is hung on the wall (or the trunk) in front, as a picture is set down
		# (backlog 2о item 4).
		if Notes.is_note(id) or CardThings.is_card(id):
			if game.props.put_from_bag(id, _at):
				close()
			return
		close()
		game.build.enter(id))
	_set_down.icon = UiStyle.centred(UiStyle.icon(USES.build[0]))
	_set_down.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_down.tooltip_text = USES.build[1]
	_use_side.add_child(_set_down)
	_build_use()
	# What else can be made of what lies in a station's slot, joined, beside the main button.
	_others = HBoxContainer.new()
	_others.add_theme_constant_override("separation", -2)
	_others.visible = false
	line.add_child(_others)
	line.move_child(_others, _use_side.get_index())


## The wide amber button: take in hand, wear, eat, plant, build, set down...
func _build_use() -> void:
	_use = _button("", func() -> void:
		if _worn != "":
			_use_worn()
			return
		var id: String = taken_from.slots[_at][0]
		if _takes_out:
			_take_out()
		elif _lays_in:
			NewsMarks.see("station/lay")
			_put_chosen(_station())
		elif CardThings.is_card(id):
			game.net.request(Protocol.ALBUM_PUT, [_at])
		elif Books.any_book(id):
			game.hud.open_written(_at)
		elif Notes.any_note(id):
			game.hud.open_own_note(_at)
		elif Items.wear_on(id) != "":
			# Worn, it leaves the bag for its slot of the figure, which is chosen then: the
			# button turns to «Снять».
			game.net.request(Protocol.WEAR, [_at])
			let_go()
			_worn = Items.wear_on(id)
			_wear_from = -1
			refresh()
		elif Items.food(id) > 0.0 or Items.drink(id) > 0.0 or Items.heal(id) > 0.0:
			game.net.request(Protocol.EAT, [_at])
		elif Items.refills_to(id) != "":
			game.net.request(Protocol.REFUEL, [_at])
		elif SeaPost.casts(id):
			_cast(_at)
		elif Whetstone.is_stone(id):
			var worst := Whetstone.worst(game.character.inventory, id)
			if worst >= 0:
				game.net.request(Protocol.SHARPEN, [worst])
		elif Treasure.opens(id):
			game.net.request(Protocol.OPEN, [_at])
		elif Treasure.reads(id):
			game.hud.open_note(taken_from.slots[_at].duplicate())
		elif FarmMode.farms_with(id):
			close()
			game.farm.enter(id)
		elif _launchable(id):
			game.net.request(Protocol.VESSEL_LAUNCH, [id])
			close()
		elif _plantable(id):
			game.net.request(Protocol.PLANT, [id])
		elif BuildMode.builds_with(id):
			close()
			game.build.enter(id)
		elif _placeable(id):
			if game.props.put_from_bag(id, _at):
				close()
		else:
			game.controls.hold(id))
	_use.custom_minimum_size.x = USE_WIDTH
	_use.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.accent(_use)
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		_use.add_theme_color_override(c, UiStyle.DARK_INK)
	_use.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.5))
	_use_side.add_child(_use)


## How many «Бросить» held offers to throw away: one, half and all of the chosen stack.
func _drop_counts() -> Array:
	var n: int = taken_from.slots[_at][1] if taken_from != null and taken_from.slots[_at] != null else 0
	return [1, n / 2, n] if n > 3 else [1, n] if n > 1 else [n] if n == 1 else []


func _drop_rows() -> Array:
	var counts := _drop_counts()
	return counts.map(func(n: int) -> Array:
		return [UiStyle.icon("drop_all" if n == counts[-1] else "drop_one"), Lang.f("[drop_n]", [n])])


## Throws `n` of the chosen stack away, as many as it has.
func _throw(n: int) -> void:
	game.net.request(Protocol.THROW, [_at, n])


## Switch `what` of the panel was turned (BagSwitches): the bag is put in the order it says at once, with nothing chosen,
## so the panel tells that order in words. The lock waits for the next change of the bag: taps past its other states must
## not shuffle the hotbar.
func _turned(what: String) -> void:
	if what == "sort" or what == "manual" and switches.sorts():
		let_go()
	if what in ["sort", "manual", "mark"]:
		_order_due = true
		_stores.forget()
	refresh()


## A bush dug up: its wide button plants it in front of the player instead of taking
## it in hand.
static func _plantable(id: String) -> bool:
	return Items.get_item(id).get("plant", "") != ""


## Whether `id` is a raft or a boat, launched by the wide button (see refresh).
func _launchable(id: String) -> bool:
	return game.actions != null and game.actions.vessel_of(id) > 0.0


## A thing set down on the ground (a chest, a station, a campfire): its wide button
## puts it down instead of taking it in hand.
static func _placeable(id: String) -> bool:
	return Items.get_item(id).get("prop", "none") != "none"


## A grid of `n` slots in `parent`, kept in `cells`; a tap on slot i calls `tap` with i.
func _slot_grid(parent: Node, n: int, cells: Array, tap: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	_grow_grid(grid, n, cells, tap)
	return grid


## Makes grid `grid` (its slots kept in `cells`) `n` slots long: a bag worn on the back
## adds slots, taken off it takes them away.
func _grow_grid(grid: GridContainer, n: int, cells: Array, tap: Callable) -> void:
	while cells.size() > n:
		var last: Control = cells.pop_back()
		# Out of the grid at once, so the window is measured without it.
		grid.remove_child(last)
		last.queue_free()
	while cells.size() < n:
		var i := cells.size()
		var s = HotbarSlot.new(slot)
		# Picked as the finger lifts: a finger dragged over the bag scrolls it instead.
		s.on_release = true
		s.pressed.connect(func() -> void: tap.call(i))
		# Tapped twice: the thing's card in «Книга знаний» (decision 200; see tap_slot). Not held:
		# a finger held takes the stack up while sorting by hand (SlotDrag).
		grid.add_child(s)
		cells.append(s)


## A tap on slot `k` of the figure (see PersonPanel.picked), as a tap on a hand of the
## hotbar: the first tap chooses the slot (the panel at the bottom tells what is there),
## the next changes what is worn there to the next thing of the bag for it, and after
## the last takes it off (see _next_wear). With a thing for it chosen in the bag, the
## tap puts that on at once. A hand becomes the hand in use, and a tap on the hand in
## use gives it the next tool (or brush). Timed with its steps (PerfPanel.begin_handler): a PC's tap here held a frame
## ~90 ms in the input's part once a run (v0.5.1379, v0.5.1434) that no cloud run shows.
func _tap_person(k: String) -> void:
	var perf = _perf()
	if perf != null:
		perf.begin_handler("bag tap")
	_tap_person_now(k)
	if perf != null:
		perf.end_handler()


func _tap_person_now(k: String) -> void:
	# A touch that scrolled the tab picks nothing.
	if not _person_drag.take_tap():
		return
	# With the slot's list open, a tap on it only closes that (a hand's: Hud.tap_hand).
	if wear.is_open():
		wear.close()
		return
	var inv = game.character.inventory
	var chosen: int = _at if taken_from == inv and taken_from.slots[_at] != null and Items.wear_on(taken_from.slots[_at][0]) == k else -1
	var again := _worn == k
	let_go()
	_worn = k
	if not again:
		_wear_from = -1
	if k.begins_with("hand"):
		var shown := _shown
		game.hud.tap_hand(int(k.right(1)))
		# A thing put in the hand showed the window anew already (Controls.put_in_hand): not twice
		# a tap (the whole window, ~2 ms on a PC with 336 slots).
		if _shown != shown:
			return
	elif chosen >= 0:
		game.net.request(Protocol.WEAR, [chosen])
		_wear_from = chosen
	elif again:
		var next := _next_wear(inv, k, _wear_from)
		if next >= 0:
			game.net.request(Protocol.WEAR, [next])
			# What was worn comes off into that slot: the next tap looks past it.
			_wear_from = next
		elif inv.gear.get(k, "") != "":
			game.net.request(Protocol.TAKE_OFF, [k])
		else:
			game.character.nag("wear", "[nothing_in_the_bag_to]")
	refresh()


## A tap on a skill or a state of the character (PersonPanel.asked): the panel tells about it, the next tap lets it go,
## and one within DOUBLE_TAP_MS opens its page in «Книга знаний», as with a stack of the bag.
func _tell_of(what: String) -> void:
	if not _person_drag.take_tap():
		return
	if wear.is_open():
		wear.close()
	var now := Time.get_ticks_msec()
	if _told == what and now - _picked_ms <= DOUBLE_TAP_MS:
		_picked_ms = -100000
		_ask_book()
		return
	var again := _told == what
	let_go()
	if not again:
		_told = what
		_picked_ms = now
	refresh()


## The slot of bag `inv` with the next thing to wear in body slot `k`: the first after
## slot `from` (where what was worn before came off, see _wear_from) that is another
## thing, -1 past the last (take off then). Nothing worn: the first, the bag with the
## most slots for the back.
static func _next_wear(inv, k: String, from := -1) -> int:
	if inv.gear.get(k, "") == "":
		return _to_wear(inv, k)
	var worn: String = inv.gear.get(k, "")
	for i in range(from + 1, inv.base if k == "back" else inv.slots.size()):
		var s = inv.slots[i]
		if s != null and Items.wear_on(s[0]) == k and s[0] != worn:
			return i
	return -1


## The slot of bag `inv` with a thing worn in body slot `k`, the bag with the most slots
## for the back; -1 for none.
static func _to_wear(inv, k: String) -> int:
	var best := -1
	for i in inv.slots.size():
		if WearList.goes(inv, i, k) and (best < 0 or Items.bag_slots(inv.slots[i][0]) > Items.bag_slots(inv.slots[best][0])):
			best = i
	return best


## The wide button with a slot of the figure chosen: takes off what is worn there, or
## empties the hand.
func _use_worn() -> void:
	if _worn.begins_with("hand"):
		game.controls.put_in_hand("", int(_worn.right(1)))
	else:
		game.net.request(Protocol.TAKE_OFF, [_worn])
		let_go()
	refresh()


## Shows the character ("person"), the bag ("bag"), the craft tab ("craft"), the land's
## ("land") or the team's ("team").
func show_tab(tab: String) -> void:
	_show_team_tab()
	if (tab == "land" and not _land_tab.visible) or (tab == "team" and not _team_tab.visible):
		tab = "bag"
	if tab != "bag":
		switches.left()
	if tab != "person":
		_left_person()
	_tab = tab
	_bag_page.visible = tab == "bag"
	_person_scroll.visible = tab == "person"
	_bottom.visible = tab == "bag" or tab == "person"
	_body.visible = _bottom.visible
	_asks.disarm()
	craft.visible = tab == "craft"
	craft.station_buttons.visible = false
	land_page.visible = tab == "land"
	land_page.head_buttons.visible = false
	team_page.visible = tab == "team"
	_show_play()
	TabRow.light(_person_tab, tab == "person")
	TabRow.light(_bag_tab, tab == "bag")
	TabRow.light(_craft_tab, tab == "craft")
	TabRow.light(_land_tab, tab == "land")
	TabRow.light(_team_tab, tab == "team")
	_label_tabs()
	land_page.refresh()
	refresh_team()
	refresh()
	craft.refresh_now()


## The tab «Персонаж» is left (another one shown, the window closed): what is lit on it while it is new
## (PersonPanel.refresh) was seen, and the panel no longer tells of a skill or a state.
func _left_person() -> void:
	if visible and _tab == "person":
		NewsMarks.see("figure")
		_told = ""


## The tab «Команда» shown, or the asks of other players changed (Hud.asks): it lists them anew, and carries a
## dot while one ran out of time unanswered and was not seen here since.
func refresh_team() -> void:
	var hud = game.get("hud") if game != null else null
	var asks = hud.asks if hud != null else null
	if asks != null and team_page.is_visible_in_tree():
		asks.saw()
	Kit.dot(_team_tab, asks != null and asks.missed())
	team_page.refresh()
	# And the dots of what is new on it.
	NewsMarks.paint(_team_tab, "team", "dot")


## The tab «Земля» shows while the player stands on land claimed, or with the land of a post asked for (show_land);
## leaving it, the window goes back to the bag.
func _show_land_tab() -> void:
	var on := not land_page.claim().is_empty()
	if _land_tab.visible == on:
		return
	_land_tab.visible = on
	_label_tabs()
	if not on and _tab == "land":
		show_tab("bag")


## The tab «Команда» shows only on a server (teams are a server's: ServerLink.welcome).
func _show_team_tab() -> void:
	if _team_tab.visible != game.link.welcomed():
		_team_tab.visible = game.link.welcomed()
		_label_tabs()


func _show_play() -> void:
	play.visible = _tab == "person" and game.settings.improve


## What Escape does (KitWindow).
func back() -> void:
	close()


func open() -> void:
	_show_team_tab()
	if _tab == "team" and not _team_tab.visible:
		show_tab("bag")
	visible = true
	move_to_front()
	_chests_seen = "-"
	_order_due = true
	_stores.forget()
	_show_play()
	refresh_team()
	refresh()
	craft.refresh_now()


func close() -> void:
	switches.left()
	_left_person()
	visible = false
	_glide_to = null
	heads.forget()
	if _own_line.visible:
		NewsMarks.see("stores/fold")
	let_go()
	slot_drag.cancel()
	chest_entry = {}
	_chest_chosen = false
	_ahead = {}
	_search.put_away(true)
	craft.search.put_away(true)
	craft.at_station({})
	land_page.asked = 0
	_show_land_tab()


## Shows the tab «Земля» with claim `id`, until the window closes (Hud.open_land).
func show_land(id: int) -> void:
	land_page.asked = id
	_show_land_tab()
	show_tab("land")


## Shows the chest of placed thing `e` (see Props.placed) under the bag, on the bag tab,
## and glides the list down to it. A search that shows no such chest is over: it was not looked for.
func show_chest(e: Dictionary) -> void:
	_chests_seen = "-"
	_folded.erase(_fold_key(e))
	_open_now.erase(_fold_key(e))
	if _seek.on() and _seek.found_in(e.items.slots).is_empty():
		_search.put_away(true)
	_ahead = e if StationSlots.is_station(e) else {}
	if _ahead.is_empty():
		heads.show_type(StoreTypes.of(e))
	_show_chest(e)
	show_tab("bag")
	_glide(e)


## Shows the storages of type `type` (StoreHeads): the list glides to the heading over them.
func _show_type(type: String) -> void:
	refresh()
	_glide(type)


## Glides the list so that the strip of `to`, a storage or the heading of a type (_strip_of), stands at the top (as far as
## the list scrolls) once the list is laid out with it: the chests' grids are made, and the
## window sized, at the end of the frame they are seen, the scroll's range a frame later.
## For GLIDE_WAIT ms (by the clock: a phone's frames are long) it keeps the list there,
## gliding again whenever it is not (the strips made anew, the range or the page changed),
## and gives way to a finger or the wheel on the list (DragScroll.touched).
func _glide(to: Variant) -> void:
	_glide_to = to
	var touched: int = drag.touched
	var until := Time.get_ticks_msec() + GLIDE_WAIT
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if not is_same(_glide_to, to) or not visible or not _bag_page.visible:
			return
		if drag.touched != touched:
			break
		var line := _strip_of(to)
		if line == null or FoldPart.moves(scroll):
			continue
		var bar := scroll.get_v_scroll_bar()
		var top := strip_top(line)
		# A strip just made sits at the top of the list, already of its size, till the list
		# sorts it under the bag's slots (the frame can come first: the tap that opened the
		# chest came before it, 2026-11-27); the bar's range follows the list's height.
		if not line.is_visible_in_tree() or top <= 0.0 and not is_same(to, _ahead) or list.size.y < top \
				or bar.max_value < list.get_combined_minimum_size().y - 0.5:
			continue
		var at := clampf(top, 0.0, maxf(bar.max_value - bar.page, 0.0))
		if absf(scroll.scroll_vertical - at) > 1.0 and not drag.moving():
			drag.glide_to(at)
	if is_same(_glide_to, to):
		_glide_to = null


## The strip of storage `of` in the list, or the heading of a type of them (StoreTypes.TYPES); null for one not there.
func _strip_of(of: Variant) -> Control:
	if of is String:
		return heads.heads[of].line if heads.heads.has(of) else null
	var i := chests.find(of)
	return chest_grids[i].line if i >= 0 and i < chest_grids.size() else null


## How far down the list the strip `line` stands.
func strip_top(line: Control) -> float:
	return (list.get_global_transform().affine_inverse() * line.get_global_transform().origin).y


## What is looked for over the bag (StoreSeek.follow): [the search as typed, its words, the kind of things chosen], each
## "" for none.
func sought() -> Array:
	return [_search.text, _search.words(), _kinds.chosen]


## The search over the bag goes on with `typed`: a storage that glowed for it was opened (ChestMarks.sought_in).
func look_for(typed: String) -> void:
	if typed != _search.text:
		_search.text = typed
		_search.reveal()


## The storage lit among those shown, the one the buttons put things into; {} with one shown alone or while they put
## each thing to its like.
func lit_chest() -> Dictionary:
	return chest_entry if chests.size() > 1 and switches.state("put") != BagSwitches.PUT_SPREAD else {}


## The storage the buttons put things into is `e` now, chosen by the player (`by_hand`) or the nearest.
func _show_chest(e: Dictionary, by_hand := true) -> void:
	chest_entry = e
	_chest_chosen = by_hand and not e.is_empty()


## Opens the craft tab at station `e` (see Props.placed).
func show_station(e: Dictionary) -> void:
	show_tab("craft")
	craft.at_station(e)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Where the window stands on a phone held upright («Интерфейс» → «Окна»;
## Hud.set_low_windows): MIDDLE of the room over the hotbar; OVER_BAR at the bottom,
## LOW_GAP over the hotbar; or TO_BOTTOM, over the hotbar too. At the bottom it is no taller
## than half the screen, and the view moves the character up into the room above it when
## the window would cover them (Hud.lift_view). A landscape screen has it in the middle.
var low := MIDDLE
## The top of the hotbar and its tab of the bag's load, in UI pixels from the screen's top
## (the HUD sets it; negative: HOTBAR off the bottom).
var bar_top := -1.0
## Whether the hotbar stands at the very bottom of the screen (the HUD sets it). Not on a wide
## phone with a large interface: there it is over the stick, in the middle of the screen, where
## the window lies over it whatever, so the window takes the whole height.
var bar_low := true


## Fitted hidden too, and under a window opened over it: it keeps its place among them (`open` brings it to the front).
func fit() -> void:
	_lay()


## Lays the window out for a screen `screen` UI pixels large: eight slots across with
## a column of tabs on each side, the slots smaller when the larger do not fit; the
## window keeps one width on every tab (the craft tab's, wider on a wide screen). Where
## that is larger than the screen the whole window is drawn smaller (`fit_scale`), laid
## out for a screen as much larger: from here on all is in the window's own pixels.
func shape(screen: Vector2) -> void:
	drawn = fit_scale(screen, Kit.up_of(self))
	screen /= drawn
	var room := screen.x - 2 * EDGE - 2 * FRAME
	slot = SLOT if room >= _width(SLOT) else SLOT_SMALL
	for s in slots + _chest_cells():
		s.custom_minimum_size = Vector2(slot, slot)
	# The character's skills beside the figure on a wide screen, under it on a tall one.
	person.set_slot(slot)
	person.set_wide(screen.x > screen.y)
	# As wide as the bag's page with the room of the bar the tab shows when it scrolls
	# (taken from the panel then, not added to the window).
	_person_scroll.custom_minimum_size.x = _width(slot)
	person.custom_minimum_size.x = _width(slot) - GAP - UiStyle.SCROLL_BAR
	_bag_page.custom_minimum_size.x = _width(slot)
	craft.slot = slot
	# On a wide screen the craft tab's recipe and queue go right of the cells, so the
	# window is not too tall for it, and the bag's and the character's panel of the chosen
	# thing right of their pages the same way.
	var side_w := _side_width(slot)
	# (Less a pixel's fraction the scale leaves of a window as wide as the screen.)
	var side := screen.x > screen.y and room > _width(slot) + 6 + side_w - 1.0
	craft.custom_minimum_size.x = _width(slot) + (6 + side_w if side else 0)
	# The window is as wide on every tab: the column is held at the craft tab's width,
	# and every page fills it.
	box.custom_minimum_size.x = craft.custom_minimum_size.x
	land_page.custom_minimum_size.x = craft.custom_minimum_size.x
	land_page.set_side(side)
	team_page.custom_minimum_size.x = craft.custom_minimum_size.x
	_body.vertical = not side
	_details_width = side_w if side else _width(slot)
	_facts.most = _details_width - 2 * UiStyle.WELL_PAD
	_bottom.custom_minimum_size.x = side_w if side else 0
	_bottom.size_flags_vertical = Control.SIZE_FILL
	_details_gap.visible = side
	# A wrapping label is measured at its least width: as wide as the panel it is in
	# (less the buttons by it, see _fit_name).
	_fit_name()
	craft.set_side(side, side_w if side else _width(slot))
	# The rest of the craft tab (tabs, the station's line, the panels at the bottom or
	# only the head beside them) takes about 250 or 90 UI pixels; `layout` takes more off
	# the cells if the window still does not fit.
	craft.list_height = clampi(int(minf(screen.y - _bar_room(screen), Kit.window_tall(screen) + 2 * EDGE)) - (90 if side else 266), slot, 300)
	craft.refresh()
	layout(screen)


## The tabs' names, and pictures when more than three show («Земля», «Команда»): then the
## tab shown has its picture and name, the others their pictures alone (as the tabs of
## «Аналитика»), so the head is no wider than the window (the user's ask, 2026-12-08).
func _label_tabs() -> void:
	var icons := _tabs_row.get_children().filter(func(b: Button) -> bool: return b.visible).size() > 3
	for i in TAB_NAMES.size():
		var b: Button = _tabs_row.get_child(i)
		var on: bool = TAB_NAMES[i][0] == _tab
		b.text = TAB_NAMES[i][1] if on or not icons else ""
		b.icon = UiStyle.centred(UiStyle.icon(TAB_NAMES[i][2])) if icons else null
		b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = TAB_NAMES[i][1] if icons else ""
		b.custom_minimum_size.x = 30 if icons else 0
		TabRow.dark_icon(b, on)


## The tabs' text closer to their frames while the head (all five tabs, a station's
## buttons) would be wider than the column: the window keeps its width on every tab.
func _fit_head() -> void:
	var shown: Array = _tabs_row.get_children().filter(func(b: Button) -> bool: return b.visible)
	if shown.is_empty():
		return
	var pad: int = shown[0].get_meta("pad", TabRow.PAD)
	# The head's width with the tabs at their usual room, and what is over the column.
	var over := _head.get_combined_minimum_size().x + 2 * (TabRow.PAD - pad) * shown.size() - box.custom_minimum_size.x
	var less := clampi(ceili(over / (2.0 * shown.size())), 0, TabRow.PAD - 2) if over > 0.0 else 0
	for b: Button in _tabs_row.get_children():
		TabRow.set_pad(b, TabRow.PAD - less)


## The scale the window is drawn at on a screen `screen` UI pixels large, each `up` screen pixels
## (Kit.shrink): 1 where it fits. Upright, the smaller slots across the screen. On a wide screen too
## low for the window in one part, the one part as high as it is, or the two side by side as wide and
## as high as they are at the usual size of the interface: the way drawn in whole pixels, of two alike
## the larger. From the screen alone, so every tab is drawn alike.
static func fit_scale(screen: Vector2, up := 1.0) -> float:
	var edges := 2 * (FRAME + EDGE)
	var one := Kit.shrink(_width(SLOT_SMALL) + edges, screen.x, up)
	if screen.x <= screen.y or screen.y >= ONE_TALL:
		return one
	one = minf(one, Kit.shrink(ONE_TALL, screen.y, up))
	var two := minf(Kit.shrink(_width(SLOT) + 6 + _side_width(SLOT) + edges, screen.x, up), Kit.shrink(TWO_TALL, screen.y, up))
	var one_whole := is_equal_approx(one * up, roundf(one * up))
	if one_whole != is_equal_approx(two * up, roundf(two * up)):
		return one if one_whole else two
	return maxf(one, two)


## The room kept at the bottom of a screen `screen` of the window's own pixels for the hotbar.
func _bar_room(screen: Vector2) -> float:
	return HOTBAR / drawn if bar_low or screen.y > screen.x else 0.0


## The width inside the window's frame with slots `side` across.
static func _width(side: int) -> int:
	return IconTabs.SIDE + 2 * GAP + COLUMNS * (side + 4) - 4 + UiStyle.SCROLL_BAR


## The side panel's width on a wide screen for cells `side` large: the page and it make a
## window of two parts (Kit.WIDTH_DOUBLE), CRAFT_SIDE at least.
static func _side_width(side: int) -> int:
	return maxi(CRAFT_SIDE, Kit.WIDTH_DOUBLE - 6 - _width(side))


## Whether the window stands at the bottom of a screen `screen` (`low`: an upright one).
func _at_bottom(screen: Vector2) -> bool:
	return low != MIDDLE and screen.y > screen.x


## The height of a screen `screen` of the window's own pixels the window stands in: down to the hotbar, over it too at
## TO_BOTTOM, LOW_GAP over it at OVER_BAR.
func _room_tall(screen: Vector2) -> float:
	var tall := screen.y - (0.0 if _at_bottom(screen) and low == TO_BOTTOM else _bar_room(screen))
	if _at_bottom(screen) and low == OVER_BAR:
		return (bar_top / drawn if bar_top > 0.0 else tall) - LOW_GAP
	return tall


## What is shown asks for other room, the screen as it was: the lists and pages are cut to it, the cells stay (`shape`).
func _refit() -> void:
	_refit_asked = false
	_place()


## Sizes the window round what it shows now and puts it in its place.
func _place() -> void:
	layout(get_parent_area_size() / drawn)
	stand()


## In the middle of the room above the hotbar, or at the foot of it (`low`).
func place(screen: Vector2, _s: Vector2) -> Vector2:
	screen /= drawn
	var tall := _room_tall(screen)
	var at := ((Vector2(screen.x, tall) - panel.size) * 0.5).floor().max(Vector2(EDGE, EDGE))
	if _at_bottom(screen):
		at.y = maxf(EDGE, tall - panel.size.y - EDGE)
	return (at * drawn).floor()


## The height the window stands at on every tab (the user's ask, 2026-12-26): that of the tab «Персонаж» whole, its panel
## at the bottom with one line of facts, no more than the `high` the screen gives.
func whole_tall(high: float) -> float:
	var page := person.full_height()
	if _body.vertical:
		page += _body.get_theme_constant("separation") + 2 * UiStyle.WELL_PAD + _link.get_combined_minimum_size().y \
			+ NotchPanel.LINES + _under_name()
	return floorf(minf(high, 2 * FRAME + _head.get_combined_minimum_size().y + box.get_theme_constant("separation") + page))


## Sizes the panel on a screen `screen` of its own pixels, as tall on every tab (`whole_tall`): the lists take what the
## rest of a tab leaves them, and scroll where that is less than they hold.
func layout(screen: Vector2) -> void:
	# The most the window stands: the room above the hotbar, no more than every other
	# window (Kit.window_tall), at the bottom no more than LOW_SHARE of the screen.
	var high := minf(_room_tall(screen) - 2 * EDGE, Kit.window_tall(screen))
	if _at_bottom(screen):
		high = minf(high, floorf(screen.y * LOW_SHARE))
	_fit_head()
	high = whole_tall(high)
	panel.custom_minimum_size.y = high
	if _told != "" and _body.vertical:
		_fit_told()
	elif _told != "":
		# Beside the page they get what it leaves them, known below.
		_state_words.text = ""
	# Beside the page there is room for the third line some things have (a cooked dish), so the window keeps its height.
	_keep_lines((2 if _body.vertical else 3) if _bag_page.visible else 1)
	var row := slot + 4
	# As wide with every part of it folded.
	list.custom_minimum_size.x = COLUMNS * row - 4
	var all := list.get_combined_minimum_size()
	# Up to ROWS whole rows; the rest scrolls (its bar a gap right of the slots).
	var most := ROWS * row - 4
	# As tall with a part of the list folded: the strips stay under the finger.
	for part: FoldPart in _parts():
		all.y += part.folded_away()
	scroll.custom_minimum_size = Vector2(all.x + GAP + UiStyle.SCROLL_BAR, minf(all.y, most))
	# As many kinds on the left as fit beside ROWS rows of slots (they scroll past that).
	_kinds.fit_height(most)
	var page: ScrollContainer = land_page if land_page.visible else (team_page if team_page.visible else null)
	if page != null:
		page.custom_minimum_size.y = page.full_height()
	if _person_scroll.visible:
		# The state and the skills as tall as they are, cut below to the room there is (they
		# scroll; the figure stands still).
		person.side_height(person.side_full())
		_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
	panel.reset_size()
	var over := panel.size.y - high
	if _bottom.visible and over > 0.0:
		# The slots are worth more than the room for a second line of facts.
		_keep_lines(1)
		panel.reset_size()
		over = panel.size.y - high
	if page != null and over > 0.0:
		# It scrolls in the room there is.
		page.custom_minimum_size.y = maxf(90.0, page.full_height() - over)
		panel.reset_size()
	elif craft.visible and over > 0.0:
		craft.shrink_list(over)
		panel.reset_size()
	elif _person_scroll.visible and over > 0.0:
		# The state and the skills give their room first, then the figure is a step smaller while
		# it is what makes the tab tall (fit draws it at its size again); past that the whole tab
		# scrolls in the room there is.
		person.side_height(person.side_full() - over)
		_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
		panel.reset_size()
		over = panel.size.y - high
		while over > 0.0 and person.shrink():
			_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
			panel.reset_size()
			over = panel.size.y - high
		if over > 0.0:
			_person_scroll.custom_minimum_size.y = maxf(slot, person.get_combined_minimum_size().y - over)
			panel.reset_size()
	elif _bag_page.visible and over > 0.0:
		# Less room on the screen: fewer rows, whole ones.
		var rows := clampi(floori((scroll.custom_minimum_size.y + 4 - over) / row), 1, ROWS)
		scroll.custom_minimum_size.y = rows * row - 4
		panel.reset_size()
	var spare := maxf(0.0, high - panel.get_minimum_size().y)
	if page != null:
		page.custom_minimum_size.y += spare
	elif craft.visible:
		craft.fill(spare)
	elif _person_scroll.visible:
		_person_scroll.custom_minimum_size.y += spare
	else:
		var h := (_bag_row if _body.vertical else _body).get_combined_minimum_size().y + spare
		scroll.custom_minimum_size.y = h
		_kinds.fit_height(h, Items.CATEGORIES.size() + 2, true)
	panel.reset_size()
	if _told != "" and not _body.vertical:
		_fit_told()


## The name pressed: opens the card in «Книга знаний» of the thing chosen, or of what is worn or held in the slot of the figure
## chosen; a collectible card, which has none there, itself; with nothing chosen the book's list with the bag's search that
## found nothing.
func _ask_book() -> void:
	if _told != "":
		if not _hint.page.is_empty():
			game.hud.open_book_at(_hint.page[0], _hint.page[1])
		return
	if _worn != "":
		game.hud.open_book_at("item", _worn_item())
		return
	if taken_from == null:
		# What is typed next goes into the book's field, not into the one under it.
		_search.release_focus()
		game.hud.look_in_book(_search.text)
		return
	var chest := chests.find_custom(func(e: Dictionary) -> bool: return is_same(e.items, taken_from))
	if chest < 0 and taken_from != game.character.inventory:
		return
	var id := _named()
	if id != "" and not CardThings.is_card(id):
		# (One of a collection too, with «?» till that page was read: its own card on the whole screen is a double tap's.)
		game.hud.open_book_at("item", id)
	else:
		_book(_at, chest)


## A double tap on slot `i` of the bag (`chest` -1) or of a chest: the card of the thing there in «Книга знаний», a
## collectible card itself and that of a thing of a collection on the whole screen.
func _book(i: int, chest: int) -> void:
	if chest >= chests.size():
		return
	var inv = game.character.inventory if chest < 0 else chests[chest].get("items")
	if inv == null or i >= inv.slots.size() or inv.slots[i] == null:
		return
	var home := Kit.place_of.bind(slots[i] if chest < 0 else chest_grids[chest].cells[i])
	if CardThings.is_card(inv.slots[i][0]):
		game.hud.show_card_of(Inventory.text_of(inv.slots[i]), home)
		return
	if not game.hud.show_find(inv.slots[i][0], Inventory.text_of(inv.slots[i]), home):
		game.hud.open_book_at("item", inv.slots[i][0])


## A tap on slot `i` of the bag (`chest` -1) or of chest `chest` of chests: picks it, or
## lets the chosen one go. A chest tapped is the one the chest buttons work on. A second tap
## within DOUBLE_TAP_MS on the stack the first one picked opens its card (_book), and it
## stays picked.
func tap_slot(i: int, chest := -1) -> void:
	if not drag.take_tap():
		return
	if chest >= chests.size():
		return
	if chest >= 0:
		_show_chest(chests[chest])
	var to = game.character.inventory if chest < 0 else chest_entry.get("items")
	if to == null:
		return
	var now := Time.get_ticks_msec()
	if taken_from == to and _at == i and now - _picked_ms <= DOUBLE_TAP_MS:
		_picked_ms = -100000
		_book(i, chest)
		return
	if switches.manual() and taken_from != null and not (taken_from == to and _at == i):
		_put(taken_from, _at, to, i)
		return
	var again: bool = taken_from == to and _at == i
	let_go()
	if not again and to.slots[i] != null:
		taken_from = to
		_at = i
		_picked_ms = now
	refresh()


## Every cell of the list: the bag's, then each chest's.
func _all_cells() -> Array:
	var all := slots.duplicate()
	for g: Dictionary in chest_grids:
		all.append_array(g.cells)
	return all


## Where cell `cell` of the list is: [its bag or chest's items, the slot, the chest's place
## in chests or -1 for the bag], empty for no cell of the list.
func _cell_place(cell: Control) -> Array:
	var i := slots.find(cell)
	if i >= 0:
		return [game.character.inventory, i, -1]
	for k in chest_grids.size():
		i = chest_grids[k].cells.find(cell)
		if i >= 0 and k < chests.size():
			return [chests[k].get("items"), i, k]
	return []


## A stack taken up by the finger (SlotDrag): it is the chosen one while carried.
func _drag_lifted(cell: Control) -> void:
	var at := _cell_place(cell)
	if at.is_empty() or at[0] == null:
		return
	let_go()
	taken_from = at[0]
	_at = at[1]
	if at[2] >= 0:
		_show_chest(chests[at[2]])
	# A short buzz: the stack is in the finger now.
	Vibration.buzz(game, LIFT_BUZZ_MS)
	refresh()


## The hotbar's slots and hands a carried stack may be let go on: those shown and not
## under the window (a window at the bottom over the hotbar hides it).
func _bar_cells() -> Array:
	var out := []
	if game.hud == null or not game.hud.has_method("drop_cells"):
		return out
	var xf := panel.get_global_transform_with_canvas()
	var mine := Rect2(xf.origin, panel.size * xf.get_scale())
	for c: Control in game.hud.drop_cells():
		var cxf := c.get_global_transform_with_canvas()
		if not mine.intersects(Rect2(cxf.origin, c.size * cxf.get_scale())):
			out.append(c)
	return out


## A carried stack let go on cell `to`: there it goes;
## on a slot of the hotbar into that slot of the bag; on a hand into that hand (from a
## chest moved into the bag first).
func _drag_dropped(from: Control, to: Control) -> void:
	var a := _cell_place(from)
	if not a.is_empty() and a[0] != null and _bar_cells().has(to):
		_drop_on_bar(a[0], a[1], to)
		return
	var b := _cell_place(to)
	if a.is_empty() or b.is_empty() or a[0] == null or b[0] == null:
		let_go()
		refresh()
		return
	if b[2] >= 0:
		_show_chest(chests[b[2]])
	_put(a[0], a[1], b[0], b[1])


## The stack at slot `at` of `from` let go on cell `cell` of the hotbar: a hand takes it
## (Controls.put_in_hand), a slot of the bag's first row gets it.
func _drop_on_bar(from, at: int, cell: Control) -> void:
	var inv = game.character.inventory
	var hand: int = game.hud.hand_of(cell)
	if hand < 0:
		var i: int = game.hud.slot_of(cell)
		if i >= 0:
			_put(from, at, inv, i)
		return
	var s = from.slots[at] if at < from.slots.size() else null
	let_go()
	if s == null:
		refresh()
		return
	var id: String = s[0]
	if from == inv:
		game.controls.put_in_hand(id, hand)
		return
	# From a chest: into the bag, then into the hand. Of work taken back unfinished the server says itself (StationLoads).
	var work: bool = from.works.has(at)
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, null]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not work:
				game.character.nag("chest", "[no_room_in_the_bag]")
		else:
			game.controls.put_in_hand(id, hand)
		refresh())


## The stack at slot `at` of `from` to slot `i` of `to` (moved, swapped or topped up), then
## nothing chosen. Moved about among the slots the bag is sorted in, or inside a storage kept in order, it is laid out by
## hand: the sorting goes off (the user, 2026-12-25), so that it stays there.
func _put(from, at: int, to, i: int) -> void:
	# Of a station the server says itself why nothing went in or out (StationLoads).
	var says := chests.any(func(c: Dictionary) -> bool:
		return (is_same(c.items, to) or is_same(c.items, from)) and (StationSlots.is_station(c) or StationSlots.is_packed(c)))
	var r = game.net.request(Protocol.BAG_PUT, [_where(from), at, _where(to), i])
	var refused: bool = r.done and not (r.value is bool and r.value)
	if refused and not says:
		game.character.nag("nest", "[a_chest_with_things_cant_n2]")
	var inv = game.character.inventory
	if not refused and is_same(from, to) and (mini(at, i) >= switches.first() if from == inv
			else chests.any(func(c: Dictionary) -> bool: return is_same(c.items, to) and _stores.sorts(c))):
		switches.stop_sorting()
	let_go()
	refresh()


## The chosen stack out of its storage into the bag, and nothing chosen: a tap that goes on must not eat it there.
func _take_out() -> void:
	if taken_from == null or taken_from.slots[_at] == null:
		return
	var work: bool = taken_from.works.has(_at)
	game.net.request(Protocol.BAG_MOVE, [_where(taken_from), _at, null]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not work:
				game.character.nag("chest", "[no_room_in_the_bag]")
		else:
			let_go()
		refresh())


## «В хранилище», into storage `e` ({}: those near), what the panel's switch says: the chosen stack, all of the bag, or
## each thing to its like (spread_out); in the last two but what the lock keeps.
func put_in(e: Dictionary) -> void:
	match switches.state("put"):
		BagSwitches.PUT_ONE:
			_put_chosen(e)
		BagSwitches.PUT_ALL:
			_put_all(e)
		BagSwitches.PUT_SPREAD:
			spread_out(e)


## The chosen stack into storage `e`; what of it finds no room goes on into the chests near (the server's rule). It
## stays chosen where it went, so the main button takes it back.
func _put_chosen(e: Dictionary) -> void:
	var chest = e.get("items")
	if chest == null or taken_from == null or taken_from.slots[_at] == null:
		return
	if taken_from == chest:
		_take_out()
		return
	var from = taken_from
	var at := _at
	var id: String = from.slots[at][0]
	var had: int = from.slots[at][1]
	var before: Array = chest.slots.duplicate(true)
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, e.cell]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not StationSlots.is_station(e):
				game.character.nag("chest", "[a_chest_with_things_cant_n3]" if from.contents(at) != null else "[the_chest_is_full]")
		elif v is int and v >= had or StationSlots.is_station(e):
			# Chosen where the stack went: the first slot of it that changed.
			var land := -1
			for i in chest.slots.size():
				var t = chest.slots[i]
				if t != null and t[0] == id and (i >= before.size() or str(before[i]) != str(t)):
					land = i
					break
			let_go()
			if land >= 0:
				taken_from = chest
				_at = land
				# A tap on it there is no second one of the tap that chose it in the bag.
				_picked_ms = -100000
		refresh())


## Whether bag `inv` has anything the lock lets go.
func _any_to_put(inv) -> bool:
	var kept := switches.kept()
	return inv.slots.slice(switches.first()).any(func(s) -> bool: return s != null and not kept.has(s[0]))


## All of the bag into storage `e`, but what the lock keeps, and what finds no room there into the chests near, nearest
## first (the server's rule).
func _put_all(e: Dictionary) -> void:
	if e.get("items") == null:
		return
	let_go()
	var had := _any_to_put(game.character.inventory)
	game.net.request(Protocol.BAG_ALL, [null, e.cell, switches.first(), switches.kept()]).then(func(v: Variant) -> void:
		if v is int and v == 0 and had:
			game.character.nag("chest", "[the_chest_is_full]")
		refresh())


## The ordinary chests shown (Items.is_chest, as the server takes them: Requests BAG_SPREAD), nearest first, but one
## lying in the bag and those another's land keeps from the player.
func _plain_chests() -> Array:
	return chests.filter(func(e: Dictionary) -> bool: return not e.has("packed") and Items.is_chest(e.item) and may_take(e))


## Whether the land lets the player take things out of storage `e`; a bag in the bag is theirs.
func may_take(e: Dictionary) -> bool:
	return e.has("packed") or game.land == null or game.land.may_open(e)


## «Разложить по сундукам» (decision 236): the bag over the ordinary chests near, each thing to its like, what has none
## to things of its kind or into the nearest with room (Inventory.spread_to), or into storage `e` alone what lies there
## already; but what the lock keeps, and with it on the tools. A message tells what went, another what found no room.
func spread_out(e := {}) -> void:
	let_go()
	var asked := [switches.first(), switches.kept(), switches.state("lock") == 0]
	if not e.is_empty():
		asked.append(e.cell)
	game.net.request(Protocol.BAG_SPREAD, asked).then(func(v: Variant) -> void:
		if v is Array and v.size() == 2:
			_tell(["[put_away]", "[put_away_two]", "[put_away_and_more]"],
				v[0].keys().map(func(id: String) -> Array: return [Items.title(id), v[0][id]]))
			_tell(["[no_room_in_the_chests]", "[no_room_in_the_chests_two]", "[no_room_in_the_chests_and_more]"],
				v[1].map(func(id: String) -> Array: return [Items.title(id)]))
		refresh())


## Whether the bag has anything spread_out would put away.
func any_to_spread() -> bool:
	var bag = game.character.inventory
	return not bag.going(switches.first(), switches.kept(), switches.state("lock") == 0).is_empty()


## A message naming `things` (Phrases.naming); nothing for none.
func _tell(keys: Array, things: Array) -> void:
	if not things.is_empty():
		game.hud.toast(Phrases.naming(keys, things))


## The storages «забрать всё из хранилищ» empties: the station opened, of what is ready in it, else the ordinary chests
## shown that hold something, nearest first; with none shown, the storage the buttons work with.
func _to_empty() -> Array:
	var plain := _plain_chests() if _station().is_empty() else []
	return (plain if not plain.is_empty() or chest_entry.is_empty() else [chest_entry]).filter(StationSlots.has_ready)


## «Забрать всё из хранилищ»: out of several it asks first, as a tap too many would pile them all up in the bag.
func take_all_out() -> void:
	var from := _to_empty()
	if from.size() > 1 and not _asks.ask(_all_out):
		refresh()
		return
	take_all(from)


## What of storages `from` fits into the bag.
func take_all(from: Array) -> void:
	let_go()
	for e: Dictionary in from:
		var last: bool = e == from[-1]
		game.net.request(Protocol.BAG_ALL, [e.cell, null, 0]).then(func(v: Variant) -> void:
			if last and v is int and v == 0:
				game.character.nag("chest", "[no_room_in_the_bag]")
			refresh())


## What is ready in storages `from` into the bag, a stack at a time (the button of a heading, StoreHeads.ready_in): the
## bait, the bees and what is still worked on stay.
func take_ready(from: Array) -> void:
	let_go()
	var asked := []
	for e: Dictionary in from:
		for i: int in heads.ready_in(e):
			asked.append([e.cell, i, null])
	# How many were answered and how many things went; an Array, as a lambda gets its own copy of a number.
	var told := [0, 0]
	for args: Array in asked:
		game.net.request(Protocol.BAG_MOVE, args).then(func(v: Variant) -> void:
			told[0] += 1
			told[1] += v if v is int else 0
			if told[0] < asked.size():
				return
			if told[1] == 0:
				game.character.nag("chest", "[no_room_in_the_bag]")
			refresh())


## Storage `e` itself into the bag; a raft or boat only empty (ActionsBoat.take_vessel says why not).
func _take_up(e: Dictionary) -> void:
	let_go()
	var asked = game.net.request(Protocol.VESSEL_TAKE, [e.vessel]) if e.has("vessel") else game.net.request(Protocol.PROP_TAKE, [e.cell])
	asked.then(func(_v: Variant) -> void: refresh())


## The strip's button `b` takes the fire `e`, out by now, away at its second tap: a fireplace into the bag, what lies in it
## too; of a campfire nothing is left, what lay in it is on the ground beside.
func _fire_away(b: Button, e: Dictionary) -> void:
	if not _asks.ask(b):
		refresh()
	elif Placed.is_hearth(e):
		_take_up(e)
	else:
		let_go()
		game.net.request(Protocol.PROP_DESTROY, [e.cell]).then(func(_v: Variant) -> void: refresh())


func let_go() -> void:
	_asks.disarm()
	taken_from = null
	_at = -1
	_worn = ""
	_told = ""


## Keeps the bag in order while its slots are on the screen, whatever changed it: a thing made, picked up or taken out of
## a chest, the order itself (the user, 2026-12-25). What came with the window shut or under another tab is put in its
## place as the bag's tab shows. Not while the player arranges the bag by hand or has turned the sorting off, and nothing
## moves under their finger (_held): refresh_state looks again.
func _keep_order() -> void:
	if _order_due and visible and _bag_page.visible and switches.sorts() and not _held():
		sort_bag()
		_order_due = false


## The same for the storages near (StoreOrder), each seen anew under this tab.
func _keep_stores() -> void:
	if not _bag_page.visible:
		_stores.forget()
	elif _stores.due and visible and switches.sorts() and not _held():
		_stores.keep(chests)


## Whether something names slots of the bag by where they are now: a finger on one, or about to tap it a second time
## (tap_slot), the list of what to eat or drink (QuickNeeds), a trade's offers (Trades).
func _held() -> bool:
	var trade = game.get("trade")
	var hud = game.get("hud")
	var quick = hud.get("quick") if hud != null else null
	return slot_drag.pressed() or taken_from != null and Time.get_ticks_msec() - _picked_ms <= DOUBLE_TAP_MS \
		or quick != null and quick.list != null or trade != null and trade.trading()


## Puts the bag in the order its switch says (past the hotbar row while it is locked), the favourites' stacks first.
func sort_bag() -> void:
	var inv = game.character.inventory
	if taken_from == inv and (_at >= inv.slots.size() or inv.slots[_at] == null):
		let_go()
	_picked = inv.slots[_at] if taken_from == inv else null
	_ask_order()


## The window's copy of the bag is sorted at once, by the rule the server sorts the bag itself by, and the server is asked
## for it whenever that moved something: whatever is asked of a slot next names it as the server has it by then.
func _ask_order() -> void:
	if _tidy():
		_sorts += 1
		game.net.request(Protocol.SORT, [null, switches.by(), switches.first(), game.settings.favourite_list()]).then(
			func(_v: Variant) -> void: _sorts -= 1)


## Sorts the window's copy of the bag; whether anything moved. The chosen stack stays chosen where it went: one just like
## it, else (others topped it up, or it them) the last of its item. A bag lying in the bag keeps its entry of _packed, so
## it stays chosen, folded and under its strip.
func _tidy() -> bool:
	var inv = game.character.inventory
	var from := switches.first()
	var was: Array = inv.slots.duplicate()
	# It is told once, with all that names its slots here moved along.
	inv.set_block_signals(true)
	inv.sort(switches.by(), from, game.settings.favourite_list())
	inv.set_block_signals(false)
	if taken_from == inv and _picked != null and _at >= from:
		_at = _find(_picked, inv.slots, from)
		if _at < 0:
			_at = inv.slots.rfind_custom(func(s: Variant) -> bool: return s != null and s[0] == _picked[0])
		if _at < from:
			let_go()
		else:
			_picked = inv.slots[_at]
	if inv.slots == was:
		return false
	var packed := {}
	for k: int in _packed:
		var at := _find(was[k], inv.slots, from) if k < was.size() and was[k] != null else -1
		if at >= 0:
			_packed[k].cell = at
			packed[at] = _packed[k]
	_packed = packed
	inv.changed.emit()
	return true


## Where stack `s` lies in `slots`: the very one, else one just like it from slot `from` on; -1 for none.
static func _find(s: Array, slots: Array, from: int) -> int:
	var at := slots.find_custom(func(t: Variant) -> bool: return is_same(t, s))
	return at if at >= 0 else slots.find(s, from)


## The chosen stack is gone for good: the second tap on «Уничтожить».
func destroy_chosen() -> void:
	if taken_from != null:
		game.net.request(Protocol.BAG_DESTROY, [_where(taken_from), _at]).then(_destroyed)
	let_go()
	refresh()


## Stack `taken` (as Inventory.take_slot gave it) is gone: the bin's toast.
func _destroyed(taken: Variant) -> void:
	if taken is Array and taken.size() >= 2:
		game.hud.toast(Lang.line("[destroyed]", [Items.title(taken[0]), taken[1]]))
	refresh()


## How a request names bag `inv` (Protocol): null for the player's own, the cell of the
## chest that holds it.
func _where(inv) -> Variant:
	if inv == game.character.inventory:
		return null
	for e: Dictionary in chests:
		if e.get("items") == inv:
			return e.cell
	return chest_entry.get("cell")


func _bag_changed() -> void:
	_packed_dirty = true
	_order_due = true
	# Told with a sort asked and not answered yet: before the server did it, or with something come right behind it. It is
	# sorted here at once, as its slots are named from then on; but not once the player has laid a stack by hand.
	if _sorts > 0 and switches.sorts():
		_ask_order()


## The fire of a station shown was lit, fed, went out or burned down some.
func _on_fire(e: Dictionary) -> void:
	if visible and _bag_page.visible and chests.any(func(c: Dictionary) -> bool: return is_same(c, e)):
		_refresh_later()


## The station the player opened (a tap on it, or on its slots), {} for none: the bag shows what goes into it.
func _station() -> Dictionary:
	return chest_entry if _chest_chosen and StationSlots.is_station(chest_entry) else {}


## Reads the pictures of the bag's things not read yet, WARM_USEC a frame (at least one
## picture), while the window is shut (called every frame by the HUD).
func warm_icons() -> void:
	var inv = game.character.inventory
	if inv != _warm_of:
		if _warm_of != null and _warm_of.changed.is_connected(_rewarm):
			_warm_of.changed.disconnect(_rewarm)
		_warm_of = inv
		if inv != null:
			inv.changed.connect(_rewarm)
		_warm_at = 0
	if _warm_at < 0 or inv == null:
		return
	if not _kinds_warm:
		_kinds_warm = true
		IconTabs.kinds({})
		return
	var start := Time.get_ticks_usec()
	_warm_frames += 1
	while _warm_at < inv.slots.size():
		if Time.get_ticks_usec() - start >= WARM_USEC:
			_warm_us += Time.get_ticks_usec() - start
			return
		ItemIcons.of_stack(inv.slots[_warm_at])
		_warm_at += 1
	_warm_at = -1
	_warm_us += Time.get_ticks_usec() - start
	if not _warm_told:
		_warm_told = true
		Journal.info("ui", "bag pictures read ahead: %d slots in %d ms over %d frames" % [inv.slots.size(), _warm_us / 1000, _warm_frames])


func _rewarm() -> void:
	_warm_at = 0


## The bag, the state or a chest changed: the window is shown anew at the end of the
## frame, once however many of the server's events changed it.
func _refresh_later() -> void:
	if not _refresh_due:
		_refresh_due = true
		refresh.call_deferred()


## What a storage near holds changed.
func _store_changed() -> void:
	_stores.due = true
	_refresh_later()


## Shows the bag and the chest as they are now; a step «window» of a tap timed (PerfPanel.step_in).
func refresh() -> void:
	var perf = _perf()
	if perf != null:
		perf.step_in("window")
	_refresh_now()
	if perf != null:
		perf.step_out()


## The statistics panel (Main's PerfPanel), null where the window stands without it (tests).
func _perf():
	return game.get("perf") if game != null else null


func _refresh_now() -> void:
	_refresh_due = false
	if not visible:
		return
	_shown += 1
	# The bag it puts in order (_keep_order) is shown below, not once more at the end of the frame.
	_refresh_due = true
	refresh_state()
	_refresh_due = false
	Kit.dot(_craft_tab, craft.any_new())
	NewsMarks.paint(_bag_tab, "bag", "dot")
	NewsMarks.paint(_person_tab, "figure", "dot")
	# Another's land shows nothing of what is new about one's own.
	NewsMarks.paint(_land_tab, "land" if game.land.own(game.land.here()) else "nothing", "dot")
	# The craft tab refreshes itself (see CraftPanel.refresh).
	if not _bottom.visible:
		return
	var inv = game.character.inventory
	if slots.size() != inv.slots.size():
		_grow_grid(_grid, inv.slots.size(), slots, tap_slot.bind(-1))
	if taken_from != null and (taken_from.slots[_at] == null or (taken_from != inv and not chests.any(
			func(e: Dictionary) -> bool: return e.items == taken_from))):
		let_go()
	_picked = inv.slots[_at] if taken_from == inv else null
	# Sets the chosen slot of the figure and shows it (PersonPanel.refresh): only on its tab (show_tab shows the
	# window anew), not under the bag's (~3 ms a change on a PC, the figure dressed and painted).
	if _person_scroll.visible or whole:
		var perf = _perf()
		if perf != null:
			perf.step_in("figure")
		person.told = _told
		person.chosen = _worn
		if perf != null:
			perf.step_out()
	# The state told of is over.
	if _told != "" and not person.lasts():
		_told = ""
		person.told = ""
	_nowhere = false
	_in_book = false
	if _bag_page.visible:
		_show_bag(inv)
	_show_info(inv)
	_show_line(inv)
	# Now that it is known whether the switches stand in the panel's corner and the name has a picture.
	_fit_name()
	# The main button as wide as three small ones, narrower where the buttons left of it leave less, and with it what is
	# joined to it.
	var room := _details_width - 2 * UiStyle.WELL_PAD
	for b: Control in [_destroy, _drop, _put_in, _all_out]:
		if b.visible:
			room -= 30 + 4
	if _others.visible:
		room -= int(_others.get_combined_minimum_size().x) + 4
	var wide := clampf(room, 56, USE_WIDTH)
	if _repair.visible:
		wide = maxf(wide - _repair.custom_minimum_size.x + 2, 40)
	if _set_down.visible:
		# «взять» two thirds of it, «строить» the rest (they overlap by their frames).
		_use.custom_minimum_size.x = roundf(wide * 2.0 / 3.0)
		_set_down.custom_minimum_size.x = wide - _use.custom_minimum_size.x + 2
	else:
		_use.custom_minimum_size.x = wide
	_place()


## The bag's tab as it is now: the kinds, the slots of the bag and of the storages near, under their strips.
func _show_bag(inv) -> void:
	# Tabs of the kinds of things in the bag and the chest; the rest is dimmed.
	var have := {}
	var ids := {}
	for s in inv.slots:
		if s != null:
			ids[s[0]] = true
	for e: Dictionary in chests:
		for s in e.items.slots:
			if s != null:
				ids[s[0]] = true
	for id: String in ids:
		have[Items.category(id)] = true
	var kinds := IconTabs.kinds(have)
	_kinds.set_tabs(kinds[0], kinds[1], kinds[2])
	_follow_search(inv)
	var station := _station()
	_show_slots(inv, slots, StationSlots.idle(game, station, inv) if not station.is_empty() else {})
	# The first row is the hotbar: its slots carry their numbers (the others never have one).
	for i in mini(inv.HOTBAR, slots.size()):
		slots[i].key = Keys.names("slot_%d" % (i + 1))
	_own_line.visible = not chests.is_empty()
	NewsMarks.paint(_own_line, "stores/fold", "fill")
	_show_part(_own_part, inv, OWN)
	_going = inv.going(switches.first(), switches.kept(), switches.state("lock") == 0) if switches.state("put") == BagSwitches.PUT_SPREAD else {}
	var any := _any_to_put(inv)
	var searching := _seek.on()
	var lit := lit_chest()
	for i in chest_grids.size():
		var g: Dictionary = chest_grids[i]
		var e: Dictionary = chests[i]
		var ahead := is_same(e, _ahead)
		g.box.visible = ahead or heads.lists(e, searching)
		if not ahead and not heads.shows(e, searching):
			continue
		if _show_part(g.part, e.items, _fold_key(e)):
			_show_slots(e.items, g.cells)
		g.grid.tooltip_text = Lang.f("[kg_n2]", [Lang.t(Items.title(e.item)), e.items.weight()])
		g.line.light(e == lit)
		g.out.disabled = not StationSlots.has_ready(e)
		if g.put == null:
			StationSlots.show_strip(game, g.fire, e, g.fire.get("douse") != null and _asks.armed == g.fire.douse)
			continue
		_show_put(g.put, e, any)
	# The headings after their strips: a type that opens is measured as it is to stand.
	heads.refresh(searching, _picture_of, lit)


## The search over the bag as it is now: only the storages that hold what it looks for show (the user's pick, 2026-12-25),
## and the buttons put things into the nearest of them. Words that find nothing let go of what is chosen, as in the craft
## tab, so the panel says it.
func _follow_search(inv) -> void:
	var anew := _seek.follow(sought())
	if anew:
		_found.clear()
		_open_now.clear()
		heads.search_anew()
		if not _chest_chosen:
			_show_chest(_nearest, false)
	if not _seek.on():
		return
	for e: Dictionary in chests:
		if not _found.has(_fold_key(e)) and not _seek.found_in(e.items.slots).is_empty():
			_found[_fold_key(e)] = true
	_nowhere = _found.is_empty() and _seek.found_in(inv.slots).is_empty()
	_in_book = _nowhere and _seek.kind == "" and _seek.in_book(game.workshop.knowledge)
	if anew and _nowhere:
		let_go()
	if is_same(chest_entry, _ahead) or not chest_entry.is_empty() and _found.has(_fold_key(chest_entry)):
		return
	for e: Dictionary in _plain_chests() + chests:
		if _found.has(_fold_key(e)):
			_show_chest(e, false)
			return


## Part `part` of the list, the slots of bag `bag` folded as `key`: how many of them are taken; whether they show. A search
## opens the folded ones too, but folds the bag's own while only storages hold what it looks for.
func _show_part(part: FoldPart, bag, key: String) -> bool:
	var line := part.strip
	var on := not line.visible or not _folded.has(key)
	if line.visible and _seek.on():
		if not _open_now.has(key):
			_open_now[key] = key != OWN or _found.is_empty() or not _seek.found_in(bag.slots).is_empty()
		on = _open_now[key]
	line.tell("%d/%d" % [bag.slots.size() - bag.slots.count(null), bag.slots.size()])
	if key == _moved:
		part.turn(on, null, scroll)
	elif part.open != on:
		part.put(on)
	return on


## A part of the list is folded under its strip or opened (`on`); while something is searched for, till other words are.
func _fold(on: bool, key: String) -> void:
	if _seek.on():
		_open_now[key] = on
	elif on:
		_folded.erase(key)
	else:
		_folded[key] = true
	NewsMarks.see("stores/fold")
	_moved = key
	refresh()
	_moved = ""


## How the folded parts name storage `e`: by where it stands, one lying in the bag by its number, as sorting moves it.
static func _fold_key(e: Dictionary) -> String:
	return "%s %s" % [e.get("packed", e.cell), e.item]


## Button `b` as «в хранилище» now works for storage `e` ({}: the chests near), by the panel's switch; off when it would
## put nothing there (`any`: the lock lets something go), and when it is full (_no_room).
func _show_put(b: Button, e: Dictionary, any: bool) -> void:
	var what := switches.state("put")
	var lock := switches.state("lock")
	var to = e.get("items")
	var picture: String = BagSwitches.STATES.put[what][0]
	match what:
		BagSwitches.PUT_ONE:
			# The main button takes a chest's thing out, but where it has another use (to read a note there).
			var out: bool = to != null and taken_from == to and b == _put_in and not _takes_out
			picture = "from_chest" if out else picture
			b.tooltip_text = "[take_from_the_chest]" if out else "[move_to_the_chest]"
			b.disabled = to == null or taken_from == null or taken_from == to and not out
		BagSwitches.PUT_ALL:
			b.tooltip_text = PUT_ALL_TIPS[lock]
			b.disabled = to == null or not any
		BagSwitches.PUT_SPREAD:
			if to != null:
				b.disabled = not to.has_any(_going)
				b.tooltip_text = "[nothing_like_it_lies_here]" if b.disabled else PUT_ALIKE_TIPS[mini(lock, 1)]
			else:
				b.disabled = _going.is_empty() or _plain_chests().is_empty()
				b.tooltip_text = SPREAD_TIPS[lock]
	if not b.disabled and picture != "from_chest" and _no_room(e, b == _put_in):
		b.disabled = true
		b.tooltip_text = "[the_chest_is_full]"
	b.icon = UiStyle.centred(UiStyle.icon(picture))


## Whether storage `e` ({}: the chests near) has no free slot and what «в хранилище» would put there finds no room: of
## everything, not all of it goes onto the stacks lying there (the owner's ask, 2026-12-27); of the chosen stack or of
## things put to their like, none. The panel's button (`beyond`) counts the ordinary chests near too, as what finds no
## room goes on into them. A station says itself what it takes.
func _no_room(e: Dictionary, beyond: bool) -> bool:
	if not e.is_empty() and (StationSlots.is_station(e) or StationSlots.is_packed(e)):
		return false
	var bags := [] if e.is_empty() else [e.items]
	if beyond and (e.is_empty() or e.get("cell") is Vector3i):
		for c: Dictionary in _plain_chests():
			if not bags.has(c.items) and not is_same(c.items, taken_from):
				bags.append(c.items)
	if bags.any(func(b) -> bool: return b.slots.has(null)):
		return false
	var inv = game.character.inventory
	match switches.state("put"):
		BagSwitches.PUT_ALL:
			var kept := switches.kept()
			return not Inventory.fit_onto(bags, inv.slots.slice(switches.first()).filter(func(s) -> bool:
				return s != null and not kept.has(s[0])))
		BagSwitches.PUT_SPREAD:
			var tools: bool = switches.state("lock") == 0
			return not range(switches.first(), inv.slots.size()).any(func(i: int) -> bool:
				return inv.spreads(i, switches.kept(), tools) and bags.any(func(b) -> bool: return b.room_like(inv.slots[i]) > 0))
	var s = taken_from.slots[_at]
	# Of a chest with things in it a message says why it goes into none.
	return Inventory.held(s) == null and not bags.any(func(b) -> bool: return b.room_like(s) > 0)


## The stacks of bag `bag` in cells `cells`, the chosen one lit and, with a kind of item
## chosen, the other cells dimmed, as are the things of `idle` (item id -> true: what the station opened makes nothing
## of). What lies unfinished in a station shows with the small picture of what it becomes. A cell whose stack, choice,
## dimming and pictures are as when it was last shown (HotbarSlot.seen) is left as it is: a bag grown to one of every
## thing (~350 cells) took ~6 ms a change on a PC, ~60 ms in the phone's browser (optimization row 18, UIAUDIO-3A).
func _show_slots(bag, cells: Array, idle := {}) -> void:
	var filtered := _seek.on() or _seek.kind != ""
	if whole:
		for cell in cells:
			cell.seen = null
	var inv = game.character.inventory
	for i in cells.size():
		var cell = cells[i]
		# A chest of fewer slots than the most any holds (Items.most_storage) shows only its own.
		cell.visible = i < bag.slots.size()
		if not cell.visible:
			continue
		var s = bag.slots[i]
		var chosen: bool = bag == taken_from and i == _at
		# Carried by the finger (SlotDrag): the cell shows it faint, taken out.
		var out: bool = chosen and slot_drag.carrying()
		var shown: bool = not filtered or s != null and _seek.finds(s[0])
		# A weapon with nothing in the player's bag to shoot shows inactive.
		var unarmed: bool = s != null and FactChips.unarmed(inv, s[0])
		# Everything else the cell shows comes of its stack (count, wear, freshness, quality, dye, contents, water).
		var skipped: bool = s != null and game.settings.skips(s[0])
		var liked: bool = s != null and game.settings.favourite(s[0])
		var made: Array = bag.made_of(i)
		shown = shown and (s == null or not idle.has(s[0]))
		var seen := [s, chosen, shown, unarmed, ItemIcons.made, skipped, liked, out, made]
		if cell.seen == seen:
			continue
		seen[0] = s.duplicate(true) if s != null else null
		cell.seen = seen
		cell.texture = ItemIcons.of_stack(s)
		cell.grade = ItemIcons.glow_of(s)
		cell.tag = ""
		cell.number = "×%d" % s[1] if s != null and s[1] > 1 else ""
		cell.strip_of(bag, i)
		# Work of an older save holds what it makes already, faint till it is ready.
		var old: bool = not made.is_empty() and made[0] == s[0]
		cell.into = ItemIcons.of_item(made[0]) if not made.is_empty() and not old else null
		cell.inactive = unarmed or old
		cell.selected = chosen
		cell.fade = 0.3 if out or not shown else 1.0
		cell.star = Inventory.is_trophy(s)
		cell.skipped = skipped
		cell.liked = liked


## The switches and the line of buttons as what is chosen and what is near let them work; nothing of them moves. The
## character's tab has no storages beside it, so none of what is about them.
func _show_line(inv) -> void:
	var s = taken_from.slots[_at] if taken_from != null else null
	var bag := _bag_page.visible
	_actions.visible = _told == ""
	if _told != "":
		return
	_aside.visible = false
	switches.visible = bag
	switches.show_now(s[0] if s != null else "")
	_facts.visible = s != null or not bag
	_state_words.visible = not _facts.visible
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _state_words.visible:
		_state_words.text = ("[not_near_see_book]" if _in_book else "") if _nowhere \
			else StationSlots.hint(_station()) if not _station().is_empty() \
			else "\n".join(switches.words().map(func(w: String) -> String: return Lang.t(w)))
	_destroy.disabled = s == null or taken_from.works.has(_at)
	_destroy.tooltip_text = "[press_again_to_destroy_it]" if _asks.armed == _destroy else "[destroy]"
	_drop.disabled = s == null or taken_from != inv
	_put_in.visible = bag
	_all_out.visible = bag
	if bag:
		_show_put(_put_in, chest_entry if switches.state("put") != BagSwitches.PUT_SPREAD else {}, _any_to_put(inv))
		_all_out.disabled = _to_empty().is_empty()
		_all_out.tooltip_text = "[press_again_to_take_all]" if _asks.armed == _all_out else "[take_everything_from_near]"


## The panel at the bottom: the chosen stack, its weight and what it is, and the
## buttons for what can be done with it.
func _show_info(inv) -> void:
	_takes_out = false
	_lays_in = false
	_others.visible = false
	if _told != "":
		_show_told()
		return
	if _worn != "":
		_show_worn(inv)
		return
	var s = taken_from.slots[_at] if taken_from != null else null
	if s != null and taken_from.works.has(_at) and _show_work():
		return
	var mine: bool = s != null and taken_from == inv
	if s == null:
		_info.text = "[nothing_found]" if _nowhere else "[pick_thing_skill_state]" if _person_scroll.visible else "[pick_an_item]" if not inv.is_empty() else "[empty_pick_up_branches_and]"
		_facts.show_groups([])
	else:
		var id: String = s[0]
		# The count only for more than one.
		# Where it lies the window shows by itself: no «в сундуке» after the name.
		var dye := Inventory.dye_of(s)
		# A fine thing of a collection, a trophy fish among them: its size and who got it, on a line of their own (_fit_name).
		var trophy := Specimens.line(id, Inventory.text_of(s), ", ")
		if trophy != "":
			trophy = "\n" + trophy
		# A live animal of a species with breeds: its breed (a hen caught or taken up).
		var breed := Inventory.breed_of(s)
		_info.text = "%s%s%s" % [Lang.t(Items.title(id)), " ×%d" % s[1] if s[1] > 1 else "",
			Lang.t("[with_things]") if taken_from.contents(_at) != null else Lang.f("[dyed_with_s]", [Lang.t(Items.title(dye))]) if dye != "" \
				else trophy if trophy != "" else Lang.f("[of_breed_s]", [Lang.t(AiRules.breed_title(breed))]) if breed != "" \
				else Lang.f("[fell_on_day]", [int(Placed.plate_day(id, Inventory.text_of(s)))]) if Placed.plate_day(id, Inventory.text_of(s)) >= 0.0 \
				else Lang.t("[with_writing]") if Marks.own(Inventory.text_of(s)) != "" and not Treasure.reads(id) and not Books.is_book(id) and not Notes.is_note(id) \
					and Fishing.float_of(s) == 0 else ""]
		if Books.title_of(s) != "":
			# A written book by its title (Books).
			_info.text = Lang.f("[book_named]", [Lang.t(Items.title(id)), Books.title_of(s)])
		elif Notes.is_note(id) and Notes.read(Inventory.text_of(s)).author != "":
			# A note by who signed it (Notes).
			_info.text = Lang.f("[note_named]", [Lang.t(Items.title(id)), Notes.read(Inventory.text_of(s)).author])
		elif CardThings.is_card(id) and CardThings.title(Inventory.text_of(s)) != "":
			# A collectible card by its name and its grade.
			_info.text = Lang.t(CardThings.title(Inventory.text_of(s)))
		var shoots: String = Items.get_item(id).get("ammo", "")
		var station := _station()
		_facts.show_groups((StationSlots.becomes_groups(game, station, s) if not station.is_empty() and taken_from != station.items else [])
			+ FactChips.item_groups(id, s[1], taken_from.worn(_at), Inventory.stack_weight(s),
			game.character.burn_left(id) if mine else 1.0, taken_from.freshness(_at), inv.count(shoots) if shoots != "" else -1,
			taken_from.quality_at(_at), Inventory.maker_of(s), Inventory.ground_of(s)))
	_info.add_theme_color_override("font_color", UiStyle.INK if s != null else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_stack(s)
	_show_mend(inv if mine else null)
	var card: bool = s != null and CardThings.is_card(s[0])
	_set_down.visible = mine and (Placed.is_light_item(s[0]) or Notes.is_note(s[0]) or card)
	var down := "hang_note" if card or s != null and Notes.is_note(s[0]) else "build"
	_set_down.icon = UiStyle.centred(UiStyle.icon(USES[down][0]))
	_set_down.tooltip_text = USES[down][1]
	var heals: bool = s != null and Items.heal(s[0]) > 0.0 and Items.food(s[0]) <= 0.0
	var drinks: bool = s != null and Items.drink(s[0]) > 0.0 and Items.food(s[0]) <= 0.0
	var food: bool = s != null and Items.food(s[0]) > 0.0 or heals or drinks
	var build: bool = s != null and BuildMode.builds_with(s[0])
	var put: bool = s != null and _placeable(s[0]) and not build
	var farm: bool = s != null and not food and FarmMode.farms_with(s[0])
	var plant: bool = s != null and not food and _plantable(s[0]) and not farm
	var wear: bool = s != null and Items.wear_on(s[0]) != ""
	var vessel: bool = s != null and _launchable(s[0])
	var refuel: bool = s != null and Items.refills_to(s[0]) != ""
	if card:
		_show_use("album")
		_use.disabled = not mine or CardThings.read(Inventory.text_of(s)).is_empty()
	elif s != null and Books.any_book(s[0]):
		# A book is written in its window (BookWindow) by whoever holds it (Books.may_write).
		_show_use("write_book")
		_use.disabled = not mine
	elif s != null and Notes.any_note(s[0]):
		# A blank note, or one the player wrote, is written in its window (OwnNoteWindow); anyone else's read there.
		_show_use("write_note" if Notes.is_blank(s[0]) or Notes.read(Inventory.text_of(s)).by == game.link.my_id(0) else "read")
		_use.disabled = not mine
	elif refuel:
		_show_use("refuel")
		_use.disabled = not mine or Items.lamp_oil_in(inv, s[0]) == ""
	elif s != null and SeaPost.casts(s[0]):
		# A bottle of one's own goes into the sea, only by it (SeaPost): looked for as a raft's water is.
		_show_use("cast")
	elif s != null and Whetstone.is_stone(s[0]):
		# A whetstone sharpens the tool of the bag nearest to breaking (Whetstone.worst).
		_show_use("sharpen")
		_use.disabled = not mine or Whetstone.worst(inv, s[0]) < 0
	elif s != null and (Treasure.opens(s[0]) or Treasure.reads(s[0])):
		# A bottle is opened, a note or a piece of a map read (Treasure).
		_show_use("open" if Treasure.opens(s[0]) else "read")
		_use.disabled = not mine and Treasure.opens(s[0])
	else:
		_show_use("wear" if wear else ("launch" if vessel else ("heal" if heals else (("drink" if drinks else "eat") if food else ("build" if build else ("farm" if farm else ("place" if put else ("plant" if plant else "take"))))))))
		_use.disabled = not mine or not wear and not food and not put and not plant and not build and not farm and not vessel \
			and game.controls.held() == s[0]
	_launch_look = -1
	if (vessel or s != null and SeaPost.casts(s[0])) and mine:
		_launch_item = s[0]
		_check_launch()
	elif s != null and SeaPost.casts(s[0]):
		_use.disabled = true
	if s == null:
		return
	# With a station opened what it makes something of goes into it.
	var into := _station()
	_lays_in = not into.is_empty() and taken_from != into.items and taken_from.contents(_at) == null \
		and StationLoads.fits(game.workshop, into, s[0])
	if _lays_in:
		_show_use("lay")
		_use.disabled = false
		return
	# A thing in a chest that only the bag's own could be used for: the main button takes it out.
	_takes_out = not mine and _use.disabled
	if _takes_out:
		_show_use("out")
		_use.disabled = false


## The panel at the bottom with what lies unfinished in a station chosen: what it becomes and in how many hours, the
## other things to make of it, and the main button takes it back. Whether the station is one of those shown.
func _show_work() -> bool:
	var k := chests.find_custom(func(c: Dictionary) -> bool: return is_same(c.items, taken_from))
	if k < 0:
		return false
	var e: Dictionary = chests[k]
	_info.text = StationSlots.title(e, _at)
	_info.add_theme_color_override("font_color", UiStyle.INK)
	_facts.show_groups(StationSlots.work_groups(game, e, _at))
	_icon.texture = ItemIcons.of_stack(taken_from.slots[_at])
	_repair.visible = false
	_set_down.visible = false
	StationSlots.show_others(game, _others, e, _at)
	_launch_look = -1
	_takes_out = true
	_show_use("back")
	_use.disabled = not taken_from.works[_at].has("recipe")
	return true


## The item worn or held in the slot of the figure chosen, "" for an empty one.
func _worn_item() -> String:
	if _worn.begins_with("hand"):
		return game.controls.hands[int(_worn.right(1))]
	var inv = game.character.inventory
	return inv.gear.get(_worn, "")


## The panel at the bottom with a slot of the figure chosen: what is worn or held
## there, «Снять» (or «Убрать» for a hand).
func _show_worn(inv) -> void:
	var hand := _worn.begins_with("hand")
	var id := _worn_item()
	var title: String = PersonPanel.TITLES[_worn]
	if id != "":
		# What it adds (slots, warmth) is in the facts under the name.
		_info.text = "%s: %s" % [Lang.t(title), Lang.t(Items.title(id))]
		var h := int(_worn.right(1))
		# A light in the second hand is the second one lit when the first holds one too.
		var k := 1 if hand and h == 1 and game.controls.hands[0] == id and inv.count(id) > 1 else 0
		var q: int = inv.tool_quality(id) if hand else inv.gear_quality().get(_worn, Inventory.NORMAL)
		var by: String = inv.tool_maker(id) if hand else inv.gear_by.get(_worn, "")
		# A tool in the hand as worn as the one of the bag that wears next.
		var at: int = inv.next_of(id) if hand else -1
		_facts.show_groups(FactChips.item_groups(id, 1, inv.worn(at) if at >= 0 else 0, Items.weight(id),
			game.character.burn_left(id, k) if hand else 1.0, -1.0, -1, q, by, Inventory.ground_of(inv.slots[at]) if at >= 0 else 0))
	elif _worn == "back":
		_info.text = Lang.f("[bag_slots_always_with_you]", [inv.base])
		_facts.show_groups([])
	else:
		_info.text = Lang.f("[empty]", [title])
		_facts.show_groups([])
	_info.add_theme_color_override("font_color", UiStyle.INK if id != "" else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_item(id) if id != "" else null
	_show_mend(null)
	_set_down.visible = false
	_show_use("free" if hand else "off")
	_use.disabled = id == ""


## The panel at the bottom telling about the skill or the state chosen (PersonHints), in the room the facts and the
## buttons take for a thing.
func _show_told() -> void:
	_hint = person.hint()
	_info.text = _hint.name
	_info.add_theme_color_override("font_color", UiStyle.INK)
	_icon.texture = _hint.picture
	_aside.text = "\n".join(_hint.side)
	_aside.visible = _aside.text != ""
	_facts.visible = not _hint.groups.is_empty()
	_facts.show_groups(_hint.groups)
	_fit_told()


## As many words of what is told of as the panel has room for now: a screen turned since has room for others.
func _fit_told() -> void:
	var wide := float(_details_width - 2 * UiStyle.WELL_PAD)
	var line := UiStyle.text_tall(["1\n1"], wide) - UiStyle.text_tall(["1"], wide)
	_state_words.text = PersonHints.words(_hint, wide, floori((_told_tall(wide) + 3.0) / line))
	_state_words.visible = _state_words.text != ""
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# At once, or the window is measured by the lines they took in the width before.
	_state_words.size.x = wide


## The room the words of what is told have under its wells, `wide` across: with them as much as the facts of a thing and
## the line of buttons, on a wide screen what the page beside gives.
func _told_tall(wide: float) -> float:
	var under := _under_name()
	if not _body.vertical:
		under = maxf(under, _person_scroll.custom_minimum_size.y - 2 * UiStyle.WELL_PAD - LINE_TALL - NotchPanel.LINES)
	return under - (_facts.lines_at(wide) * (_facts.line_height() + NotchPanel.LINES) if _facts.visible else 0.0)


## The height of what stands under the name in the panel: a line of facts and the line of buttons.
func _under_name() -> float:
	return _facts.line_height() + NotchPanel.LINES + LINE_TALL


## The state told of changed (its time runs) or is over.
func _told_ran() -> void:
	if not visible or _told == "" or not _person_scroll.visible:
		return
	if not person.lasts():
		let_go()
		refresh()
	else:
		_show_told()
		_fit_name()


## The button that mends the tool chosen in bag `inv` (null: none of it is chosen), one for both ways, its picture
## saying which: the wrench where a station can repair it now and where no whetstone would do, else the whetstone of the
## bag (Whetstone), lit while that is new. One and not two: beside a chest with things in it the row has no room for
## another on a phone.
func _show_mend(inv) -> void:
	var s = inv.slots[_at] if inv != null else null
	_repair.visible = s != null and (inv.worn(_at) > 0 or Inventory.ground_of(s) > 0)
	_mend_look = Time.get_ticks_msec() if _repair.visible else -1
	if not _repair.visible:
		return
	_whets = inv.worn(_at) > 0 and Whetstone.stone_for(inv, s[0]) != "" and game.workshop.why_not_repair(_at) != ""
	_repair.icon = UiStyle.centred(UiStyle.icon("act_sharpen" if _whets else "act_repair"))
	_repair.tooltip_text = "[sharpen_with_a_whetstone]" if _whets else "[repair_at_a_repair_station]"
	Dot.light(_repair, NewsMarks.kind("mend/whetstone") if _whets else "")


## The wide button doing `what` (see USES): its picture and tooltip; laying into a station it is lit while that is new.
func _show_use(what: String) -> void:
	_use.icon = UiStyle.centred(UiStyle.icon(USES[what][0]))
	_use.tooltip_text = USES[what][1]
	Dot.light(_use, NewsMarks.kind("station/lay") if what == "lay" else "")


## The panel keeps room for `n` lines of facts whatever is chosen, and as much for the switches' words, so choosing a
## thing moves nothing (few things have a third line).
func _keep_lines(n: int) -> void:
	_facts.keep_lines(n)
	_state_words.custom_minimum_size.y = _facts.custom_minimum_size.y
	if _told == "":
		return
	# What is told of takes the room of the facts and the buttons of a thing, with its words or without.
	var left := _told_tall(_details_width - 2 * UiStyle.WELL_PAD) if _body.vertical else 0.0
	_state_words.custom_minimum_size.y = maxf(left, 0.0)
	if _facts.visible and not _state_words.visible:
		_facts.custom_minimum_size.y = _under_name()


## The thing the panel names, the one chosen: of a stack, or worn or held in the slot of the figure; "" for none.
func _named() -> String:
	if _worn != "":
		return _worn_item()
	var s = taken_from.slots[_at] if taken_from != null else null
	return s[0] if s != null else ""


## The name wraps in what its picture and the cut for the switches leave of the panel, the switches' words in the whole
## of it. A collectible card has no page in «Книга знаний»: it opens itself.
func _fit_name() -> void:
	var room := _details_width - 2 * UiStyle.WELL_PAD
	_state_words.custom_minimum_size.x = room
	if _told != "":
		if _aside.visible:
			room -= ceili(_aside.get_combined_minimum_size().x) + NotchPanel.PARTS
		var page: Array = _hint.page
		_link.fit(room, not page.is_empty(), not page.is_empty() and not _marks.visited(BookMarks.page(page[0], page[1])))
		return
	var id := _named()
	var says: Array[String] = [_info.text]
	var s = taken_from.slots[_at] if _worn == "" and taken_from != null else null
	if s != null and not taken_from.works.has(_at) and Specimens.size_in(id, Inventory.text_of(s)) > 0:
		says = names_of_find(id, Inventory.text_of(s))
	_link.fit_first(says, room - int(_bottom.cut().x), id != "" or _in_book, id == "" or not CardThings.is_card(id) and not _marks.visited(id))


## The names of thing `id` of text `text`, a fine one of a collection (Specimens; a trophy fish too), from the fullest to the
## shortest: with its size and who got it on a line of their own, with no word of who, the name alone.
static func names_of_find(id: String, text: String) -> Array[String]:
	var title := Lang.t(Items.title(id))
	return [title + "\n" + Specimens.line(id, text, ", "), title + "\n" + Specimens.told(id, Specimens.size_in(id, text)), title]


## «Книга знаний» over the window is closed (Hud._book_closed): what was opened in it loses its «?».
func book_closed() -> void:
	if visible:
		_fit_name()
		craft.fit_title()


## A raft or a boat goes on the water near, and only where there is some: the button
## «launch» is lit or not by that now.
func _check_launch() -> void:
	if SeaPost.casts(_launch_item):
		var at: Vector3 = game.character.position
		_use.disabled = not SeaPost.by_sea(game.world, floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	else:
		_use.disabled = game.character.vessel != 0 or game.actions.launch_near(game.character, _launch_item).is_empty()
	_launch_look = Time.get_ticks_msec()


## Throws the bottle in slot `i` into the sea (SeaPost.cast): the server says why it may not go; when it may, the
## bag is shut and, once the server has taken it, the player is seen throwing it (_threw).
func _cast(i: int) -> void:
	var inv = game.character.inventory
	# Looked at before asking: the bag may change at once (a local game).
	var goes: bool = SeaPost.why_not(inv.slots[i], inv.contents(i)) == ""
	var sealed: String = Items.get_item(inv.slots[i][0]).casts_to if inv.slots[i] != null else ""
	var from: Vector3 = game.character.position
	var spot = SeaPost.lands(game.world, floori(from.x / WorldData.CELL), floori(from.z / WorldData.CELL),
		Vector2(game.controls.step()))
	var asked = game.net.request(Protocol.SEA_CAST, [i])
	if not goes or spot == null:
		return
	close()
	asked.then(_threw.bind(Vector3(spot.x + 0.5, 0.0, spot.y + 0.5) * WorldData.CELL, Items.get_item(sealed).id))


## The server took the bottle thrown (`went`): the player turns to the water and throws it to `to` (Props.cast), the
## hands at nothing else meanwhile.
func _threw(went: Variant, to: Vector3, kind: String) -> void:
	if went is bool and went:
		game.controls.cooldown = game.props.CAST_SWING
		game.props.cast(game.player, to, kind)


## What changes while the window is open: the chests within reach (walking up to one
## adds its tab, walking away takes it off), the craft tab's queue.
func refresh_state() -> void:
	# The launch button follows the player walking up to the water without reopening the
	# window (a few times a second: looking for the water is not free).
	if _launch_look >= 0 and _worn == "" and _use_side.visible and Time.get_ticks_msec() - _launch_look >= LAUNCH_LOOK_MSEC:
		_check_launch()
	# So does the button that mends, walking up to a workbench.
	if _mend_look >= 0 and _worn == "" and Time.get_ticks_msec() - _mend_look >= LAUNCH_LOOK_MSEC:
		var own = game.character.inventory
		_show_mend(own if taken_from == own and _at >= 0 and _at < own.slots.size() else null)
	var found := []
	var here: Vector3 = game.player.position
	for e: Dictionary in game.placed.things:
		if e.items != null:
			var d: float = game.placed.center(e).distance_to(here)
			if d <= game.gathering.STORES_REACH:
				found.append([d, e])
	# The cargo of the rafts and boats within reach, and of the one sat in.
	found.append_array(game.boats.stores_near(here, game.gathering.STORES_REACH, game.character.vessel))
	# The nearest storage first (the order is part of `seen`, so walking re-lays the list).
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var near := found.map(func(f: Array) -> Dictionary: return f[1])
	var seen := ""
	for e in near:
		seen += str(e.cell)
	# Then the bags and chests lying in the bag, each opened as a chest of its own: opened
	# again only when the bag changed (this runs every frame the window is open).
	var inv = game.character.inventory
	if _packed_of != inv:
		if _packed_of != null and _packed_of.changed.is_connected(_bag_changed):
			_packed_of.changed.disconnect(_bag_changed)
		_packed_of = inv
		inv.changed.connect(_bag_changed)
		_packed_dirty = true
		_order_due = true
	_keep_order()
	if _packed_dirty:
		_packed_dirty = false
		var packed := {}
		for k in inv.slots.size():
			var bag = inv.open(k)
			if bag == null:
				continue
			var id: String = inv.slots[k][0]
			var e: Dictionary = _packed.get(k, {})
			if e.get("item", "") != id:
				_packs += 1
				e = {"item": id, "items": bag, "cell": k, "packed": _packs}
			else:
				e.items.from_dict(bag.to_dict())
			packed[k] = e
		_packed = packed
		_stores.due = true
	for k: int in _packed:
		near.append(_packed[k])
		seen += _fold_key(_packed[k])
	if seen != _chests_seen:
		_chests_seen = seen
		for e in chests:
			if e.items.changed.is_connected(_store_changed):
				e.items.changed.disconnect(_store_changed)
		chests = StoreTypes.parted(near)
		for e in chests:
			# A bag in the bag changes with it (and is refilled here, which would loop).
			if not e.has("packed"):
				e.items.changed.connect(_store_changed)
		var plain := _plain_chests()
		_nearest = plain[0] if not plain.is_empty() else (near[0] if not near.is_empty() else {})
		if not _chest_chosen or not chests.has(chest_entry):
			_show_chest(_nearest, false)
		_strips_due = true
		_stores.due = true
		refresh.call_deferred()
	# Not under another tab, where nobody sees them: a strip with its buttons and slots is 1-2 ms of a PC, and walking up to
	# a station the craft tab is made anew in the same frame.
	if _strips_due and _bag_page.visible:
		_strips_due = false
		_make_chest_grids()
	_keep_stores()
	craft.refresh_progress()


## A strip and a grid under the bag for each storage within reach and each bag or chest lying in the
## bag, as many slots as it holds, type by type under their headings (StoreHeads); over the bag for the station opened
## (_ahead).
func _make_chest_grids() -> void:
	for g: Dictionary in chest_grids:
		g.box.get_parent().remove_child(g.box)
		g.box.queue_free()
	chest_grids.clear()
	heads.make(chests.filter(func(e: Dictionary) -> bool: return not is_same(e, _ahead)))
	for i in chests.size():
		for n: Control in heads.over(chests[i]):
			list.add_child(n)
		var cells := []
		var g := _chest_line(chests[i])
		g.part = _fold_part(g.line)
		g.box = g.part.boxed()
		g.grid = _slot_grid(g.part.column, chests[i].items.slots.size(), cells, tap_slot.bind(i))
		g.cells = cells
		chest_grids.append(g)
		if is_same(chests[i], _ahead):
			list.add_child(g.box)
			list.move_child(g.box, _own_box.get_index())
		else:
			heads.holder(chests[i], list).add_child(g.box)


## What strip `line` of the list folds: slots, asleep while folded.
func _fold_part(line: FoldStrip) -> FoldPart:
	var part := FoldPart.new(line, 0, CHEST_GAP)
	part.sleep = true
	return part


## The parts of the list that show, folded or open: the bag's own, the types' and the storages'.
func _parts() -> Array:
	var out := [_own_part]
	for h: Dictionary in heads.heads.values():
		if h.box.visible:
			out.append(h.part)
	for g: Dictionary in chest_grids:
		if g.box.visible:
			out.append(g.part)
	return out


## The schematic picture of storage `e` (UiStyle.icon): of its kind when UiStyle draws one by its `prop` (a cupboard, a
## barrel) or, for a bag in the bag, by its `icon` (a basket, a backpack), else a chest's (a sack's for a bag in the bag).
static func _picture_of(e: Dictionary) -> String:
	var rec: Dictionary = Items.get_item(e.item)
	# A raft's or boat's cargo (or one in the bag): a boat under sail.
	if e.has("vessel") or int(rec.get("cargo", 0)) > 0:
		return "boat"
	for kind: String in [rec.get("prop", "none"), rec.get("icon", "none")]:
		if UiStyle.has_icon(kind):
			return kind
	return "chest" if Items.bag_slots(e.item) <= 0 else "sack"


## The strip over storage `e` (FoldStrip) and its buttons, as chest_grids keeps them: its picture (_picture_of) and name.
func _chest_line(e: Dictionary) -> Dictionary:
	# A chest made by hand names its maker (Marks).
	var title := Lang.t(Items.title(e.item))
	var by := Marks.name_in(e.get("mark", ""))
	var line := FoldStrip.new(_picture_of(e), Lang.f("[thing_by_s]", [title, by]) if by != "" else title)
	line.turned.connect(_fold.bind(_fold_key(e)))
	var longer := _keeps_longer(e)
	if longer > 1.0:
		# After the words, paler: «(clock ×N)», how many times longer food keeps here.
		var tag := HBoxContainer.new()
		tag.add_theme_constant_override("separation", 2)
		tag.modulate.a = 0.6
		tag.mouse_filter = Control.MOUSE_FILTER_PASS
		tag.tooltip_text = "[food_keeps_longer_here]"
		var clock := TextureRect.new()
		clock.texture = UiStyle.icon("clock")
		clock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		clock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clock.mouse_filter = Control.MOUSE_FILTER_PASS
		# A whole number without its «.0».
		var x := snappedf(longer, 0.1)
		var times := str(roundi(x)) if absf(x - roundf(x)) < 0.05 else String.num(x, 1)
		for n: Control in [UiStyle.label("(", UiStyle.MUTED), clock, UiStyle.label("×" + times + ")", UiStyle.MUTED)]:
			if n is Label:
				n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.add_child(n)
		line.add_tag(tag)
	var station := StationSlots.is_station(e)
	var g := {"line": line, "lift": null, "put": null, "fire": StationSlots.fit_strip(game, line, e, _fire_away.bind(e)) if station else {}}
	# A station that works by itself, or a store a recipe lays things into, set down: a button opens its recipes (what
	# to lay in it).
	if station or e.has("cell") and not e.has("vessel") and Crafting.put_store(e.item):
		line.add_button("hammer", "[its_recipes]", show_station.bind(e))
	if not station and not StationSlots.is_packed(e):
		g.put = line.add_button("to_chest", "", put_in.bind(e))
	g.out = line.add_button("from_chest_all", "[take_what_is_ready]" if station else "[take_everything_from_the_chest]",
		func() -> void: take_all([e]))
	# A chest set down is taken up; one in the bag is there already, the boat sat in stays, a campfire's own button does it
	# (fit_strip), and a server's start has one that is everyone's.
	if not e.has("packed") and g.fire.get("douse") == null and (not e.has("vessel") or e.vessel != game.character.vessel) \
			and (game.land == null or not game.land.everyones(e)):
		g.lift = line.add_button("take", "[take_the_vessel_into_the_bag]" if e.has("vessel") else "[take_the_chest_into_the]", _take_up.bind(e))
	return g


## How many times longer food keeps in chest `e` set down (under cover, in a cellar, in a
## cellar bin) than in a plain chest in the open (PlacedFires.keep_rate); 0 for none (a
## bag in the bag, a hive whose honey never spoils).
func _keeps_longer(e: Dictionary) -> float:
	if e.has("packed") or e.has("vessel") or not e.has("cell"):
		return 0.0
	var rate: float = game.placed.keep_rate(e)
	return 1.0 / rate if rate > 0.0 else 0.0


## The slots of every chest shown.
func _chest_cells() -> Array:
	var out := []
	for g: Dictionary in chest_grids:
		out.append_array(g.cells)
	return out


func _button(text: String, action: Callable) -> Button:
	return Kit.button(text, action, 0, 30)
