extends PanelContainer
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
## scroll). The chests within reach stand under the bag
## in the same list; the head of the window has, by the cross, the button that takes the
## chest up. A tap picks a slot, a tap on another picks that one; with sorting by hand
## on, a tap on another slot (of the bag or a chest) moves the stack there, swaps the
## two or tops up a stack of the same item, and lets it go; a tap on the chosen one lets
## it go. The panel at the bottom keeps its height whether a stack is chosen or not: at
## its top the chosen stack's picture and name (its count only for more than one) and
## at the top right the lock of the hotbar row, sorting by hand and «по виду | по весу»
## (they sort the bag past the hotbar row and the chests shown); then what it is as
## named groups of small wells side by side (FactChips.item_groups: weight, food, the
## bag, the tool's work, what a weapon shoots, wear) and a line of buttons: on the right
## the wide amber one with a picture of what it does (take in hand, eat, set down,
## plant, put on...; for a light «поставить | взять», one third and two thirds), on the
## left, with a chest shown, the chosen stack into it (out of it when it lies there; it
## stays chosen), all the bag into it (past the hotbar row while the lock is on) and,
## when it holds something, all of it back; the spanner for a worn tool, throwing away
## one | all and the bin (red at the first tap, it destroys at the second). A weapon with nothing in the
## bag to shoot shows inactive (HotbarSlot.inactive), its «Заряды» a red «нет». The craft
## tab (CraftPanel) has its own cells and panels; opened at a station it starts there.
## Opens over the running world, which goes on; taps inside it do not reach the world.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const HotbarSlot := preload("res://src/client/ui/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const LandPage := preload("res://src/client/ui/land_page.gd")
const TeamPage := preload("res://src/client/ui/team_page.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const IconTabs := preload("res://src/client/ui/icon_tabs.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Treasure := preload("res://src/shared/game/treasure.gd")
const Books := preload("res://src/shared/game/books.gd")
const Notes := preload("res://src/shared/game/notes.gd")
const SeaPost := preload("res://src/shared/game/sea_post.gd")
const Marks := preload("res://src/shared/game/marks.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const CraftPanel := preload("res://src/client/ui/craft_panel.gd")
const FactChips := preload("res://src/client/ui/fact_chips.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PersonPanel := preload("res://src/client/ui/person_panel.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const Fishing := preload("res://src/shared/game/fishing.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")
const SlotDrag := preload("res://src/client/ui/slot_drag.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
## The buzz of a stack taken up by the finger, ms.
const LIFT_BUZZ_MS := 14
## How soon a second tap on the stack just picked opens its card, ms.
const DOUBLE_TAP_MS := 400
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const MoreButton := preload("res://src/client/ui/kit/more_button.gd")
const BuildMode := preload("res://src/client/input/build_mode.gd")
const FarmMode := preload("res://src/client/input/farm_mode.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Keys := preload("res://src/client/input/keys.gd")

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
## How long a storage tapped in the world waits for its strip to be laid out and glided
## to, in ms (_glide_to_chest).
const GLIDE_WAIT := 3000
const SLOT := 40
const SLOT_SMALL := 36
## How long the panel's line of buttons holds still once it changed by itself, in ms (_still).
const STILL_MS := 600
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
	"cast": ["act_cast", "[throw_into_the_sea]"], "out": ["from_chest", "[take_from_the_chest]"],
}
## What the lock keeps in the bag (the setting `bag_lock`), as bits: the hotbar row, the favourites.
const LOCK_ROW := 1
const LOCK_LIKED := 2
## The lock by what it keeps, in the order taps go round (the user's pick 2026-12-22): its picture and tip, the tips of
## «всё в сундук» and of «Разложить по сундукам», and the words of the panel (_show_lock).
const LOCKS := [
	["lock_off", "[lock_off_everything_goes]", "[move_everything_to_the_chest]", "[spread_everything]", "[lock_off]"],
	["lock_row", "[lock_on_the_first_row]", "[move_all_but_the_first_row]", "[spread_all_but_the_first_row]", "[lock_the_first_row]"],
	["lock_liked", "[lock_on_the_favourites]", "[move_all_but_the_favourites]", "[spread_all_but_the_favourites]", "[lock_the_favourites]"],
	["lock_both", "[lock_on_the_first_row_and]", "[move_all_but_the_first_row_and]", "[spread_all_but_the_first_row_and]",
		"[lock_the_first_row_and]"],
]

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
## The tab «Персонаж», in a list that scrolls only where the window is short of room for
## it (a short screen on its side, a large interface), and the drag that scrolls it.
var person: PersonPanel
var _person_scroll: ScrollContainer
var _person_drag: DragScroll
## The panel at the bottom (the chosen stack or slot of the figure), under the bag and
## the character; right of them on a wide screen (see fit), as the craft tab's recipe.
var _bottom: PanelContainer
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
## The bag's slot the last thing worn by a tap on the figure's chosen slot came from,
## where what was worn before came off: the next tap wears the next thing past it.
var _wear_from := -1
## The bag's slots scroll when there are more than the screen has room for.
var scroll: ScrollContainer
var craft: CraftPanel
var _kinds: IconTabs
var _grid: GridContainer
var slots := []
## The chest's buttons in the head, and the gap over its slots.
var _chest_buttons: HBoxContainer
var _to_chest: Button
## The list of the bag's slots and the chests'.
var list: VBoxContainer
## A grid and its cells for each chest within reach, in the order of chests.
var chest_grids := []
## The lock: a tap takes it on round LOCKS.
var _lock_button: Button
## «По виду | по весу», in the order of Inventory.SORTS.
var _sort_by: HBoxContainer
## «Всё в сундук | забрать всё», shown with a chest, and its two buttons (the second while the chest holds something).
var _all: HBoxContainer
var _all_in: Button
var _all_out: Button
## «Разложить по сундукам», the main button while nothing is chosen; shown with an ordinary chest near (_show_spread).
var _spread: Button
var _info: Label
var _facts: FactChips
## What the lock keeps, in words, in place of a thing's facts while nothing is chosen.
var _lock_words: Label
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
## «Избранное»: marks the chosen stack's things a favourite (a star on their slots, first in a sort).
var _like: Button
## Sets a light (a torch, a candle) down in front; the wide button takes it in hand.
var _set_down: Button
## The panel's line of buttons (_build_actions): on the left the bag's own while nothing is chosen, or those of the
## chosen stack; on the right what the main one does with it, repair and «поставить» joined to it.
var _bag_side: HBoxContainer
var _others: HBoxContainer
var _use_side: HBoxContainer
## The rarer things to do with the chosen stack (_more_rows).
var _more: MoreButton
## Whether the main button takes the chosen stack out of a chest.
var _takes_out := false
## What the line of buttons was for when last shown (_line_now), whether the player has just chosen that by hand, and
## until when its taps do nothing (_still).
var _line_was := ""
var _by_hand := false
var _still_till := 0
## The chosen stack's picture by its name.
var _icon: TextureRect
## Dragging over the bag's slots scrolls them.
var drag: DragScroll
## A finger (or the mouse) carries a stack to another cell of the bag or a chest (see _build_bag).
var slot_drag: SlotDrag
## When a tap last picked a stack (Time.get_ticks_msec): a second one soon after opens its card.
var _picked_ms := -100000
## «Поиск» over the bag's slots, shown by pulling them down (PullSearch): the stacks of
## other names are dimmed, as those of the other kinds.
var _search: PullSearch
## Throws the chosen stack away.
var _drop: Button
## The chosen stack: the bag it is in (the character's or a chest's) and its slot.
var taken_from = null
var _at := -1
## The chests within reach (records of Props.placed), the one the chest buttons work on
## (of the stack chosen last in a chest, else the nearest), and what they were at the
## last look (to notice walking up to one or away).
var chests: Array = []
## The entries of chests for the bags and chests lying in the bag, by slot: the item,
## the bag opened from it (Inventory.open), the slot as `cell` (how requests name it).
var _packed := {}
## The bag _packed was opened from, and whether it changed since.
var _packed_of = null
var _packed_dirty := true
## The benchmark's: every cell and the figure shown anew on each refresh, as before optimization row 18 (its case
## «windows opened, built whole as before»; the cells' setters still draw only what changed).
var whole := false
## A refresh is asked for this frame (see _refresh_later).
var _refresh_due := false
## How many times the window was shown anew (refresh): a tap that already caused it does not do it again.
var _shown := 0
var chest_entry := {}
var _chests_seen := ""
## A _place waits for the end of the frame.
var _place_queued := false
## The window's column, held at one width on every tab (see fit).
var _box: VBoxContainer
## The head (tabs, the chest's or station's buttons, the cross) and its row of tabs,
## whose text takes less room when the head would be wider than the window (_fit_head).
var _head: HBoxContainer
var _tabs_row: HBoxContainer
## The chest (a record of Props.placed) the bag's list glides to once it is laid out
## (show_chest), {} for none.
var _glide_chest := {}


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	# A frame round slots and buttons, not text: kept thin for the phone's width.
	add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
	# Containers learn their least size late (and a wrapping label its height only once
	# laid out at its width): size the window again once that settles, or it would keep
	# the height of what it showed before.
	minimum_size_changed.connect(_place_later)
	# That signal does not come when what is shown now ends as tall as what was shown before, though the window was
	# sized between the two: its children are laid out again all the same.
	sort_children.connect(func() -> void:
		if not size.is_equal_approx(get_combined_minimum_size()):
			_place_later())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_box = box
	var head := _build_head(box)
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
	var shut := TabRow.icon_button(UiStyle.icon("close"), "[close]", close)
	shut.custom_minimum_size = Vector2(30, 30)
	head.add_child(shut)
	_build_bag()
	_build_details()
	game.character.state_changed.connect(_refresh_later)
	show_tab("bag")


## The head: the tabs joined, what can be done with the chest shown; the station's and
## the land's buttons and the cross are added once the pages are made.
func _build_head(box: VBoxContainer) -> HBoxContainer:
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
	# What can be done with the chest shown (bag tab) or the station (craft tab).
	_chest_buttons = HBoxContainer.new()
	_chest_buttons.add_theme_constant_override("separation", 4)
	head.add_child(_chest_buttons)
	_chest_buttons.add_child(TabRow.icon_button(UiStyle.icon("take"), "[take_the_chest_into_the]", func() -> void:
		var e := chest_entry
		let_go()
		# A raft or boat goes back into the bag only empty (ActionsBoat.take_vessel says why not).
		if e.has("vessel"):
			game.net.request(Protocol.VESSEL_TAKE, [e.vessel]).then(func(_v: Variant) -> void: refresh())
			return
		game.net.request(Protocol.PROP_TAKE, [e.cell]).then(func(_v: Variant) -> void: refresh())))
	_chest_buttons.get_child(0).custom_minimum_size = Vector2(30, 30)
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
	person.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_grid = _slot_grid(list, game.character.slots().size(), slots, tap_slot.bind(-1))


## The panel under every tab: the chosen stack, its facts and what can be done with it.
func _build_details() -> void:
	# The panel at the bottom: the chosen stack and what can be done with it.
	var bottom := PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", UiStyle.well())
	_body.add_child(bottom)
	_bottom = bottom
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	bottom.add_child(info)
	_build_name_row(info)
	_facts = FactChips.new()
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_facts)
	_lock_words = UiStyle.label("", UiStyle.MUTED)
	_lock_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lock_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lock_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(_lock_words)
	_details_gap = Control.new()
	_details_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_gap.visible = false
	info.add_child(_details_gap)
	_build_actions(info)


## The chosen stack's picture and name.
func _build_name_row(info: VBoxContainer) -> void:
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	# As tall without the picture.
	name_row.custom_minimum_size.y = 24
	info.add_child(name_row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(24, 24)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_icon)
	_info = UiStyle.label("", UiStyle.MUTED)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info.custom_minimum_size.x = 120
	name_row.add_child(_info)


## The line of buttons at the panel's foot, of two faces (the owner's picks 2026-12-22, _show_line): while nothing is
## chosen the bag's own, the main one there «Разложить по сундукам»; else what can be done with the chosen stack, on the
## left what moves it and the list of the rarer things, on the right (Kit's rule, the owner's pick 2026-12-20) the main
## one, wide and amber with the picture of what it does (take in hand, eat, set down, plant...), «починить» for a worn
## tool and «поставить» for a light joined to it.
func _build_actions(info: VBoxContainer) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	# As tall with no button to show (the character's tab with nothing chosen).
	line.custom_minimum_size.y = 30
	info.add_child(line)
	_bag_side = HBoxContainer.new()
	_bag_side.add_theme_constant_override("separation", 4)
	line.add_child(_bag_side)
	_others = HBoxContainer.new()
	_others.add_theme_constant_override("separation", 4)
	line.add_child(_others)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_use_side = HBoxContainer.new()
	_use_side.add_theme_constant_override("separation", -2)
	line.add_child(_use_side)
	_build_bag_side(line)
	_build_others()
	# Repair a worn tool (at a station that mends, with what it is mended with).
	_repair = TabRow.icon_button(UiStyle.icon("act_repair"), "[repair_at_a_repair_station]", _acts(func() -> void:
		game.net.request(Protocol.REPAIR, [_at])))
	_repair.custom_minimum_size = Vector2(30, 30)
	_use_side.add_child(_repair)
	# A light (a torch, a candle) is taken into the hand by the wide part, and set down in the
	# build mode (its «Свет» tab, carried as a thing is) by the narrow part joined to it (the
	# user's ask, 2026-12-20).
	_set_down = _button("", _acts(func() -> void:
		var id: String = taken_from.slots[_at][0]
		# A written note is hung on the wall (or the trunk) in front, as a picture is set down (backlog 2о item 4).
		if Notes.is_note(id):
			if game.props.put_from_bag(id, _at):
				close()
			return
		close()
		game.build.enter(id)))
	_set_down.icon = UiStyle.centred(UiStyle.icon(USES.build[0]))
	_set_down.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_down.tooltip_text = USES.build[1]
	_use_side.add_child(_set_down)
	_build_use()


## The bag's own buttons: the lock on what stays in it (LOCKS), sorting by kind | by weight, everything into the chest
## shown | everything out of it, and on the right the wide amber «Разложить по сундукам».
func _build_bag_side(line: HBoxContainer) -> void:
	_lock_button = TabRow.icon_button(null, "", _acts(turn_lock))
	_bag_side.add_child(_lock_button)
	var by := []
	for k in Inventory.SORTS:
		var icon: Texture2D = ItemIcons.picture("weight") if k == "weight" else UiStyle.icon("sort_" + k)
		by.append([icon, "", _acts(sort.bind(k))])
	_sort_by = TabRow.split(by)
	_bag_side.add_child(_sort_by)
	_all = TabRow.split([
		[UiStyle.icon("to_chest_all"), "", _acts(put_all_in_chest)],
		[UiStyle.icon("from_chest_all"), "[take_everything_from_the_chest]", _acts(_take_all_from_chest)],
	])
	_all_in = _all.get_child(0)
	_all_out = _all.get_child(1)
	_bag_side.add_child(_all)
	for b: Button in [_lock_button] + _sort_by.get_children() + _all.get_children():
		b.custom_minimum_size = Vector2(30, 30)
	_spread = _main_button(_acts(spread_out))
	_spread.icon = UiStyle.centred(UiStyle.icon("spread"))
	line.add_child(_spread)


## A wide amber button with a dark picture, its action `action`.
func _main_button(action: Callable) -> Button:
	var b := _button("", action)
	b.custom_minimum_size.x = USE_WIDTH
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.accent(b)
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, UiStyle.DARK_INK)
	b.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.5))
	return b


## The wide amber button: take in hand, wear, eat, plant, build, set down...
func _build_use() -> void:
	_use = _main_button(_acts(func() -> void:
		if _worn != "":
			_use_worn()
			return
		var id: String = taken_from.slots[_at][0]
		if _takes_out:
			_move_chosen()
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
			game.controls.hold(id)))
	_use_side.add_child(_use)


## The chosen stack's buttons on the left: the list of the rarer things to do, favourite, throw away, into the chest (out
## of it for a thing lying there that the main button has another use for).
func _build_others() -> void:
	_more = MoreButton.new()
	_more.tooltip_text = "[more_actions]"
	_more.rows = _more_rows
	_more.layer = get_parent() as Control
	_more.opened.connect(NewsMarks.see.bind("bag/more"))
	_like = TabRow.icon_button(UiStyle.icon("favourite"), "[add_to_favourites]", _acts(_toggle_like))
	_drop = TabRow.icon_button(UiStyle.icon("drop_all"), "[drop_all]", _acts(_throw.bind(1 << 20)))
	_to_chest = TabRow.icon_button(UiStyle.icon("to_chest"), "[move_to_the_chest]", _acts(_move_chosen))
	for b: Button in [_more, _like, _drop, _to_chest]:
		b.custom_minimum_size = Vector2(30, 30)
		_others.add_child(b)


## What the list «…» offers for the chosen stack (MoreButton.rows; the owner's pick 2026-12-22): destroy it, asked twice;
## leave such things lying, or pick them up again; throw one of them away.
func _more_rows() -> Array:
	var s = taken_from.slots[_at] if taken_from != null else null
	if s == null:
		return []
	var out := [[UiStyle.icon("trash"), "[destroy]", destroy_chosen, "[press_again_to_destroy_it]"],
		[UiStyle.icon("no_pickup"), "[pick_up_again]" if game.settings.skips(s[0]) else "[dont_pick_up]", _toggle_skip]]
	if taken_from == game.character.inventory and s[1] > 1:
		out.append([UiStyle.icon("drop_one"), "[drop_one]", _throw.bind(1)])
	return out


## Throws `n` of the chosen stack away, as many as it has.
func _throw(n: int) -> void:
	game.net.request(Protocol.THROW, [_at, n])


## `action` of a button of the line, done unless the line holds still (_still).
func _acts(action: Callable) -> Callable:
	return func() -> void:
		if not _still():
			action.call()


## Whether the line of buttons holds still: it changed by itself (the last berry eaten, a stack thrown away or taken out
## of a chest), and a finger tapping on must not press what came under it. Each such tap holds it on, for STILL_MS more.
func _still() -> bool:
	var now := Time.get_ticks_msec()
	if now >= _still_till:
		return false
	_still_till = now + STILL_MS
	return true


## What the line of buttons is for now: the figure's slot, the bag, or the chosen stack and what the main button does.
func _line_now() -> String:
	if _worn != "":
		return _worn
	if taken_from == null:
		return "bag" if _bag_page.visible else ""
	return "%s %s %s" % [_where(taken_from), taken_from.slots[_at][0], _use.tooltip_text]


## Marks the chosen stack's things «Не подбирать», or takes the mark off (Settings.set_skip), and says so.
func _toggle_skip() -> void:
	var s = taken_from.slots[_at] if taken_from != null and _at >= 0 and _at < taken_from.slots.size() else null
	if s == null:
		return
	var on: bool = not game.settings.skips(s[0])
	game.settings.set_skip(s[0], on)
	game.hud.toast(Lang.line("[not_picked_up_now]" if on else "[picked_up_again]", [Items.title(s[0])]))
	refresh()


## Marks the chosen stack's things a favourite, or takes the mark off (Settings.set_favourite), and says so.
func _toggle_like() -> void:
	var s = taken_from.slots[_at] if taken_from != null and _at >= 0 and _at < taken_from.slots.size() else null
	if s == null:
		return
	var on: bool = not game.settings.favourite(s[0])
	game.settings.set_favourite(s[0], on)
	game.hud.toast(Lang.line("[added_to_favourites]" if on else "[removed_from_favourites]", [Items.title(s[0])]))
	game.hud.refresh_counts()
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
	_by_hand = true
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
		var s = inv.slots[i]
		if s != null and Items.wear_on(s[0]) == k and not (k == "back" and i >= inv.base) \
				and (best < 0 or Items.bag_slots(s[0]) > Items.bag_slots(inv.slots[best][0])):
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
	_tab = tab
	_bag_page.visible = tab == "bag"
	_person_scroll.visible = tab == "person"
	_bottom.visible = tab == "bag" or tab == "person"
	_body.visible = _bottom.visible
	# The chest's buttons are the bag's (a stack chosen in a chest stays chosen, the character's
	# tab shows it).
	_by_hand = true
	if tab != "bag":
		_chest_buttons.visible = false
	craft.visible = tab == "craft"
	craft.station_buttons.visible = false
	land_page.visible = tab == "land"
	land_page.head_buttons.visible = false
	team_page.visible = tab == "team"
	TabRow.light(_person_tab, tab == "person")
	TabRow.light(_bag_tab, tab == "bag")
	TabRow.light(_craft_tab, tab == "craft")
	TabRow.light(_land_tab, tab == "land")
	TabRow.light(_team_tab, tab == "team")
	_label_tabs()
	land_page.refresh()
	team_page.refresh()
	refresh()
	craft.refresh_now()


## The asks of other players changed (Hud.asks): the tab «Команда» lists them anew, and carries a
## dot while one ran out of time unanswered.
func refresh_team() -> void:
	var hud = game.get("hud") if game != null else null
	Kit.dot(_team_tab, hud != null and hud.asks != null and hud.asks.missed())
	team_page.refresh()


## The tab «Земля» shows while the player stands on land claimed; leaving it, the window
## goes back to the bag.
func _show_land_tab() -> void:
	var on: bool = not game.land.here().is_empty()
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


func open() -> void:
	_show_team_tab()
	if _tab == "team" and not _team_tab.visible:
		show_tab("bag")
	visible = true
	move_to_front()
	_chests_seen = "-"
	_by_hand = true
	refresh()
	craft.refresh_now()


func close() -> void:
	visible = false
	_glide_chest = {}
	let_go()
	slot_drag.cancel()
	chest_entry = {}
	_search.put_away(true)
	craft.search.put_away(true)
	craft.at_station({})


## Shows the chest of placed thing `e` (see Props.placed) under the bag, on the bag tab,
## and glides the list down to it.
func show_chest(e: Dictionary) -> void:
	_chests_seen = "-"
	_show_chest(e)
	show_tab("bag")
	_glide_chest = e
	_glide_to_chest()


## Glides the list so that the strip of chest _glide_chest stands at the top (as far as
## the list scrolls) once the list is laid out with it: the chests' grids are made, and the
## window sized, at the end of the frame they are seen, the scroll's range a frame later.
## For GLIDE_WAIT ms (by the clock: a phone's frames are long) it keeps the list there,
## gliding again whenever it is not (the strips made anew, the range or the page changed),
## and gives way to a finger or the wheel on the list (DragScroll.touched).
func _glide_to_chest() -> void:
	var e := _glide_chest
	var touched: int = drag.touched
	var until := Time.get_ticks_msec() + GLIDE_WAIT
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if _glide_chest != e or not visible or not _bag_page.visible:
			return
		if drag.touched != touched:
			break
		var i := chests.find(e)
		if i < 0 or i >= chest_grids.size():
			continue
		var line: Control = chest_grids[i].line
		var bar := scroll.get_v_scroll_bar()
		# A strip just made sits at the top of the list, already of its size, till the list
		# sorts it under the bag's slots (the frame can come first: the tap that opened the
		# chest came before it, 2026-11-27); the bar's range follows the list's height.
		if not line.is_visible_in_tree() or line.position.y <= 0.0 or list.size.y < line.position.y \
				or bar.max_value < list.get_combined_minimum_size().y - 0.5:
			continue
		var to := clampf(line.position.y, 0.0, maxf(bar.max_value - bar.page, 0.0))
		if absf(scroll.scroll_vertical - to) > 1.0 and not drag.moving():
			drag.glide_to(to)
	if _glide_chest == e:
		_glide_chest = {}


func _show_chest(e: Dictionary) -> void:
	chest_entry = e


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


## Lays the window out for a screen `screen` UI pixels large: eight slots across with
## a column of tabs on each side, the slots smaller when the larger do not fit; the
## window keeps one width on every tab (the craft tab's, wider on a wide screen). Where
## that is larger than the screen the whole window is drawn smaller (`fit_scale`), laid
## out for a screen as much larger: here and in _place all is in the window's own pixels.
func fit(screen: Vector2) -> void:
	scale = Vector2.ONE * fit_scale(screen, Kit.up_of(get_parent() as CanvasItem))
	screen /= scale.x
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
	_box.custom_minimum_size.x = craft.custom_minimum_size.x
	land_page.custom_minimum_size.x = craft.custom_minimum_size.x
	team_page.custom_minimum_size.x = craft.custom_minimum_size.x
	_body.vertical = not side
	_details_width = side_w if side else _width(slot)
	_bottom.custom_minimum_size.x = side_w if side else 0
	_bottom.size_flags_vertical = Control.SIZE_FILL
	_details_gap.visible = side
	# A wrapping label is measured at its least width: as wide as the panel it is in
	# (less the buttons by it, see _fit_name).
	_fit_name()
	craft.set_side(side, side_w if side else _width(slot))
	# The rest of the craft tab (tabs, the station's line, the panels at the bottom or
	# only the head beside them) takes about 250 or 90 UI pixels; _place takes more off
	# the cells if the window still does not fit.
	craft.list_height = clampi(int(minf(screen.y - _bar_room(screen), Kit.window_tall(screen) + 2 * EDGE)) - (90 if side else 266), slot, 300)
	craft.refresh()
	_place()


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
	var over := _head.get_combined_minimum_size().x + 2 * (TabRow.PAD - pad) * shown.size() - _box.custom_minimum_size.x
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
	return HOTBAR / scale.x if bar_low or screen.y > screen.x else 0.0


## The width inside the window's frame with slots `side` across.
static func _width(side: int) -> int:
	return IconTabs.SIDE + 2 * GAP + COLUMNS * (side + 4) - 4 + UiStyle.SCROLL_BAR


## The side panel's width on a wide screen for cells `side` large: the page and it make a
## window of two parts (Kit.WIDTH_DOUBLE), CRAFT_SIDE at least.
static func _side_width(side: int) -> int:
	return maxi(CRAFT_SIDE, Kit.WIDTH_DOUBLE - 6 - _width(side))


## Sizes the window (_place) once the changes of this frame have settled.
func _place_later() -> void:
	if not _place_queued:
		_place_queued = true
		_place.call_deferred()


## Sizes the window round what it shows, shortens the craft tab's cells or the bag's
## (they scroll then) when the window is taller than the room above the hotbar, and
## centres it there.
func _place() -> void:
	_place_queued = false
	# In the window's own pixels, as in fit.
	var screen := get_parent_area_size() / scale.x
	var bottom := low != MIDDLE and screen.y > screen.x
	# Over the hotbar too at TO_BOTTOM; LOW_GAP over it at OVER_BAR.
	var room := Vector2(screen.x, screen.y - (0.0 if bottom and low == TO_BOTTOM else _bar_room(screen)))
	if bottom and low == OVER_BAR:
		room.y = (bar_top / scale.x if bar_top > 0.0 else room.y) - LOW_GAP
	# The most the window stands: the room above the hotbar, no more than every other
	# window (Kit.window_tall), at the bottom no more than LOW_SHARE of the screen.
	var high := minf(room.y - 2 * EDGE, Kit.window_tall(screen))
	if bottom:
		high = minf(high, floorf(screen.y * LOW_SHARE))
	_fit_head()
	_keep_lines(2 if _bag_page.visible else 1)
	var full := list.get_combined_minimum_size()
	var row := slot + 4
	# Up to ROWS whole rows; the rest scrolls (its bar a gap right of the slots).
	var most := ROWS * row - 4
	scroll.custom_minimum_size = Vector2(full.x + GAP + UiStyle.SCROLL_BAR, minf(full.y, most))
	# As many kinds on the left as fit beside ROWS rows of slots (they scroll past that).
	_kinds.fit_height(most)
	var page: ScrollContainer = land_page if land_page.visible else (team_page if team_page.visible else null)
	if page != null:
		page.custom_minimum_size.y = page.full_height()
	if _person_scroll.visible:
		# On a wide screen the state and the skills beside the figure as tall as they are,
		# cut below to the room there is (they scroll; the figure stands still).
		person.side_height(person.side_full())
		_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
	reset_size()
	var over := size.y - high
	if _bottom.visible and over > 0.0:
		# The slots are worth more than the room for a second line of facts.
		_keep_lines(1)
		reset_size()
		over = size.y - high
	if page != null and over > 0.0:
		# It scrolls in the room there is.
		page.custom_minimum_size.y = maxf(90.0, page.full_height() - over)
		reset_size()
	elif craft.visible and over > 0.0:
		craft.shrink_list(over)
		reset_size()
	elif _person_scroll.visible and over > 0.0:
		# The figure a step smaller while it is what makes the tab tall (fit draws it at its
		# size again); past that the tab scrolls in the room there is. On a wide screen the
		# column beside the figure gives its room first.
		person.side_height(person.side_full() - over)
		_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
		reset_size()
		over = size.y - high
		while over > 0.0 and person.shrink():
			_person_scroll.custom_minimum_size.y = person.get_combined_minimum_size().y
			reset_size()
			over = size.y - high
		if over > 0.0:
			_person_scroll.custom_minimum_size.y = maxf(slot, person.get_combined_minimum_size().y - over)
			reset_size()
	elif _bag_page.visible and over > 0.0:
		# Less room on the screen: fewer rows, whole ones.
		var rows := clampi(floori((scroll.custom_minimum_size.y + 4 - over) / row), 1, ROWS)
		scroll.custom_minimum_size.y = rows * row - 4
		reset_size()
	var at := ((room - size) * 0.5).floor().max(Vector2(EDGE, EDGE))
	if bottom:
		at.y = maxf(EDGE, room.y - size.y - EDGE)
	position = (at * scale.x).floor()


## A double tap on slot `i` of the bag (`chest` -1) or of a chest: the card of the thing
## there in «Книга знаний».
func _book(i: int, chest: int) -> void:
	if chest >= chests.size():
		return
	var inv = game.character.inventory if chest < 0 else chests[chest].get("items")
	if inv == null or i >= inv.slots.size() or inv.slots[i] == null:
		return
	game.hud.open_book_at("item", inv.slots[i][0])


## A tap on slot `i` of the bag (`chest` -1) or of chest `chest` of chests: picks it, or
## lets the chosen one go. A chest tapped is the one the chest buttons work on. A second tap
## within DOUBLE_TAP_MS on the stack the first one picked opens its card in «Книга знаний» (and
## it stays picked).
func tap_slot(i: int, chest := -1) -> void:
	if not drag.take_tap():
		return
	if chest >= chests.size():
		return
	if chest >= 0:
		chest_entry = chests[chest]
	var to = game.character.inventory if chest < 0 else chest_entry.get("items")
	if to == null:
		return
	var now := Time.get_ticks_msec()
	if taken_from == to and _at == i and now - _picked_ms <= DOUBLE_TAP_MS:
		_picked_ms = -100000
		_book(i, chest)
		return
	_by_hand = true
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
	_by_hand = true
	taken_from = at[0]
	_at = at[1]
	if at[2] >= 0:
		chest_entry = chests[at[2]]
	# A short buzz: the stack is in the finger now.
	Vibration.buzz(game, LIFT_BUZZ_MS)
	refresh()


## The hotbar's slots and hands a carried stack may be let go on: those shown and not
## under the window (a window at the bottom over the hotbar hides it).
func _bar_cells() -> Array:
	var out := []
	if game.hud == null or not game.hud.has_method("drop_cells"):
		return out
	var xf := get_global_transform_with_canvas()
	var mine := Rect2(xf.origin, size * xf.get_scale())
	for c: Control in game.hud.drop_cells():
		var cxf := c.get_global_transform_with_canvas()
		if not mine.intersects(Rect2(cxf.origin, c.size * cxf.get_scale())):
			out.append(c)
	return out


## A carried stack let go on cell `to`: there it goes;
## on a slot of the hotbar into that slot of the bag; on a hand into that hand (from a
## chest moved into the bag first).
func _drag_dropped(from: Control, to: Control) -> void:
	_by_hand = true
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
		chest_entry = chests[b[2]]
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
	# From a chest: into the bag, then into the hand.
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, null]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			game.character.nag("chest", "[no_room_in_the_bag]")
		else:
			game.controls.put_in_hand(id, hand)
		refresh())


## The stack at slot `at` of `from` to slot `i` of `to` (moved, swapped or topped up), then
## nothing chosen.
func _put(from, at: int, to, i: int) -> void:
	var r = game.net.request(Protocol.BAG_PUT, [_where(from), at, _where(to), i])
	if r.done and not (r.value is bool and r.value):
		game.character.nag("nest", "[a_chest_with_things_cant_n2]")
	let_go()
	refresh()


## The chosen stack into the chest shown, or out of it into the bag when it lies in a
## chest; it stays chosen where it went (the button then moves it back).
func _move_chosen() -> void:
	var chest = chest_entry.get("items")
	var inv = game.character.inventory
	if chest == null or taken_from == null or taken_from.slots[_at] == null:
		return
	var from = taken_from
	var at := _at
	var to = chest if from == inv else inv
	var id: String = from.slots[at][0]
	var before: Array = to.slots.duplicate(true)
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, _where(to)]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			game.character.nag("chest", ("[a_chest_with_things_cant_n3]" if from.contents(at) != null else "[the_chest_is_full]") \
				if to == chest else "[no_room_in_the_bag]")
		elif from.slots[at] == null:
			# Chosen where the stack went: the first slot of it that changed.
			var land := -1
			for i in to.slots.size():
				var t = to.slots[i]
				if t != null and t[0] == id and (i >= before.size() or str(before[i]) != str(t)):
					land = i
					break
			let_go()
			if land >= 0:
				taken_from = to
				_at = land
		refresh())


## What the lock keeps in the bag, an index of LOCKS.
func _lock() -> int:
	return game.settings.bag_lock()


## The lock's button: on to the next of LOCKS.
func turn_lock() -> void:
	NewsMarks.see("bag/lock")
	game.settings.set_bag_lock((_lock() + 1) % LOCKS.size())
	refresh()


## The lock's picture, tip and words, and the tips of the sorting, which it keeps from the first row.
func _show_lock() -> void:
	TabRow.light(_lock_button, _lock() > 0)
	_lock_button.icon = UiStyle.centred(UiStyle.icon(LOCKS[_lock()][0]))
	_lock_button.tooltip_text = LOCKS[_lock()][1]
	NewsMarks.paint(_lock_button, "bag/lock")
	_lock_words.text = LOCKS[_lock()][4]
	var ways: Array = Inventory.SORTS.values()
	for i in ways.size():
		_sort_by.get_child(i).tooltip_text = Lang.f("[sort_except_the_first_row]" if _first() > 0 else "[sort_the_bag]", [ways[i]])


## The first slot sorting, «всё в сундук» and «Разложить по сундукам» take: past the hotbar row while it is locked.
func _first() -> int:
	return Inventory.HOTBAR if _lock() & LOCK_ROW else 0


## The ids «всё в сундук» and «Разложить по сундукам» leave in the bag: the favourites while they are locked.
func _kept() -> Array:
	return game.settings.favourite_list() if _lock() & LOCK_LIKED else []


## Whether bag `inv` has anything the lock lets go.
func _any_to_put(inv) -> bool:
	var kept := _kept()
	return inv.slots.slice(_first()).any(func(s) -> bool: return s != null and not kept.has(s[0]))


## «Всё в сундук»: the bag into the chest shown, but what the lock keeps.
func put_all_in_chest() -> void:
	var chest = chest_entry.get("items")
	if chest == null:
		return
	let_go()
	var had := _any_to_put(game.character.inventory)
	game.net.request(Protocol.BAG_ALL, [null, chest_entry.cell, _first(), _kept()]).then(func(v: Variant) -> void:
		if v is int and v == 0 and had:
			game.character.nag("chest", "[the_chest_is_full]")
		refresh())


## What the ordinary chests shown hold (Items.is_chest, as the server takes them: Requests BAG_SPREAD), but one lying
## in the bag and those another's land keeps from the player.
func _plain_chests() -> Array:
	var land = game.land
	return chests.filter(func(e: Dictionary) -> bool:
		return not e.has("packed") and Items.is_chest(e.item) and (land == null \
			or land.copy.allowed(land.copy.claim_at(e.cell), land.me(), "chests"))).map(func(e: Dictionary) -> Variant: return e.items)


## The button «Разложить по сундукам»: shown with an ordinary chest near, off while nothing that may go
## (Inventory.spreads) lies in one of them already, its tip saying so.
func _show_spread(inv) -> void:
	var near := _plain_chests()
	_spread.visible = not near.is_empty()
	if not _spread.visible:
		return
	_spread.disabled = not inv.can_spread(near, _first(), _kept(), _lock() == 0)
	_spread.tooltip_text = "[spread_none_alike_near]" if _spread.disabled else LOCKS[_lock()][3]
	NewsMarks.paint(_spread, "bag/spread")


## «Разложить по сундукам» (decision 236): each stack into the nearest ordinary chest near where the same thing lies
## already (Inventory.spread_to), but what the lock keeps, and with it on the tools; what lies in none stays. A message
## tells what went, another what found no room.
func spread_out() -> void:
	let_go()
	NewsMarks.see("bag/spread")
	game.net.request(Protocol.BAG_SPREAD, [_first(), _kept(), _lock() == 0]).then(func(v: Variant) -> void:
		if v is Array and v.size() == 2:
			_tell(["[put_away]", "[put_away_two]", "[put_away_and_more]"],
				v[0].keys().map(func(id: String) -> Array: return [Items.title(id), v[0][id]]))
			_tell(["[no_room_in_the_chests]", "[no_room_in_the_chests_two]", "[no_room_in_the_chests_and_more]"],
				v[1].map(func(id: String) -> Array: return [Items.title(id)]))
		refresh())


## A message naming `things` (the values of each for the phrase): by keys[0] one, by keys[1] two, by keys[2] the first
## two and how many more there are; nothing for none.
func _tell(keys: Array, things: Array) -> void:
	if things.is_empty():
		return
	var said := []
	for t: Array in things.slice(0, 2):
		said.append_array(t)
	if things.size() > 2:
		said.append(things.size() - 2)
	game.hud.toast(Lang.line(keys[mini(things.size(), 3) - 1], said))


## «Забрать всё из сундука»: what of the chest shown fits into the bag.
func _take_all_from_chest() -> void:
	var chest = chest_entry.get("items")
	if chest == null:
		return
	let_go()
	game.net.request(Protocol.BAG_ALL, [chest_entry.cell, null, 0]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			game.character.nag("chest", "[no_room_in_the_bag]")
		refresh())


func let_go() -> void:
	taken_from = null
	_at = -1
	_worn = ""


## Sorts the bag (past the hotbar row while it is locked) and the chests shown, by
## `by` (see Inventory.SORTS).
func sort(by: String) -> void:
	let_go()
	# The lock keeps the hotbar row as it is; off, it is sorted too.
	# The favourites' stacks go first.
	var first: Array = game.settings.favourite_list()
	game.net.request(Protocol.SORT, [null, by, _first(), first])
	for e: Dictionary in chests:
		game.net.request(Protocol.SORT, [e.cell, by, 0, first])
	refresh()


## The chosen stack is gone for good: the second tap on «Уничтожить» (_more_rows).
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
	refresh_state()
	Kit.dot(_craft_tab, craft.any_new())
	# The craft tab refreshes itself (see CraftPanel.refresh).
	if not _bottom.visible:
		return
	var inv = game.character.inventory
	var chest = chest_entry.get("items")
	if slots.size() != inv.slots.size():
		_grow_grid(_grid, inv.slots.size(), slots, tap_slot.bind(-1))
	if taken_from != null and (taken_from.slots[_at] == null or (taken_from != inv and not chests.any(
			func(e: Dictionary) -> bool: return e.items == taken_from))):
		let_go()
	# Sets the chosen slot of the figure and shows it (PersonPanel.refresh): only on its tab (show_tab shows the
	# window anew), not under the bag's (~3 ms a change on a PC, the figure dressed and painted).
	if _person_scroll.visible or whole:
		var perf = _perf()
		if perf != null:
			perf.step_in("figure")
		person.chosen = _worn
		if perf != null:
			perf.step_out()
	if _bag_page.visible:
		_show_bag(inv, chest)
	_show_line()
	_show_info(inv)
	# Changed by itself, not by the player's own pick, the line holds still a moment (_still); the list «…» of what is no
	# longer chosen shuts.
	var line := _line_now()
	if line != _line_was:
		_more.close()
	if _by_hand:
		_still_till = 0
	elif line != _line_was:
		_still_till = Time.get_ticks_msec() + STILL_MS
	_line_was = line
	_by_hand = false
	# The main button as wide as three small ones, narrower where the buttons left of it leave less, and with it what is
	# joined to it.
	var side: Control = _bag_side if _bag_side.visible else _others
	var room := _details_width - 2 * UiStyle.WELL_PAD - 4 - (side.get_combined_minimum_size().x if side.visible else 0.0)
	var wide := clampf(room, 56, USE_WIDTH)
	_spread.custom_minimum_size.x = wide
	if _repair.visible:
		wide = maxf(wide - _repair.custom_minimum_size.x + 2, 40)
	if _set_down.visible:
		# «взять» two thirds of it, «строить» the rest (they overlap by their frames).
		_use.custom_minimum_size.x = roundf(wide * 2.0 / 3.0)
		_set_down.custom_minimum_size.x = wide - _use.custom_minimum_size.x + 2
	else:
		_use.custom_minimum_size.x = wide
	_place()


## The bag's tab as it is now: the kinds, the slots of the bag and of chest `chest`
## (null for none) and the chest's buttons.
func _show_bag(inv, chest) -> void:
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
	_show_slots(inv, slots)
	# The first row is the hotbar: its slots carry their numbers (the others never have one).
	for i in mini(inv.HOTBAR, slots.size()):
		slots[i].key = Keys.names("slot_%d" % (i + 1))
	_chest_buttons.visible = chest != null
	# A chest set down is taken up; one in the bag is there already.
	_chest_buttons.get_child(0).visible = chest != null and not chest_entry.has("packed") \
		and (not chest_entry.has("vessel") or chest_entry.vessel != game.character.vessel)
	_chest_buttons.get_child(0).tooltip_text = "[take_the_vessel_into_the_bag]" if chest_entry.has("vessel") else "[take_the_chest_into_the]"
	_all.visible = chest != null
	if chest != null:
		_all_in.disabled = not _any_to_put(inv)
		_all_in.tooltip_text = LOCKS[_lock()][2]
		_all_out.visible = not chest.is_empty()
	_show_lock()
	for i in chest_grids.size():
		var g: Dictionary = chest_grids[i]
		_show_slots(chests[i].items, g.cells)
		g.grid.tooltip_text = Lang.f("[kg_n2]", [Lang.t(Items.title(chests[i].item)), chests[i].items.weight()])
		_light_strip(g.line, chests.size() > 1 and chests[i] == chest_entry)


## The strip `line` of a chest (_chest_line) amber (`on`): with several shown, the one the buttons work with.
func _light_strip(line: Control, on: bool) -> void:
	for c in line.get_children():
		if c is TextureRect:
			c.modulate = UiStyle.ACCENT if on else Color.WHITE
		elif c is ColorRect:
			c.color = UiStyle.ACCENT_DIM if on else UiStyle.HIGHLIGHT


## The stacks of bag `bag` in cells `cells`, the chosen one lit and, with a kind of item
## chosen, the other cells dimmed. A cell whose stack, choice, dimming and pictures are as when it was last shown
## (HotbarSlot.seen) is left as it is: a bag grown to one of every thing (~350 cells) took ~6 ms a change on a PC,
## ~60 ms in the phone's browser (optimization row 18, UIAUDIO-3A).
func _show_slots(bag, cells: Array) -> void:
	var words := _search.words()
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
		var shown: bool = (_kinds.chosen == "" or s != null and Items.category(s[0]) == _kinds.chosen) \
			and (words == "" or s != null and _search.matches(Items.title(s[0])))
		# A weapon with nothing in the player's bag to shoot shows inactive.
		var unarmed: bool = s != null and FactChips.unarmed(inv, s[0])
		# Everything else the cell shows comes of its stack (count, wear, freshness, quality, dye, contents, water).
		var skipped: bool = s != null and game.settings.skips(s[0])
		var liked: bool = s != null and game.settings.favourite(s[0])
		var seen := [s, chosen, shown, unarmed, ItemIcons.made, skipped, liked, out]
		if cell.seen == seen:
			continue
		seen[0] = s.duplicate(true) if s != null else null
		cell.seen = seen
		cell.texture = ItemIcons.of_stack(s)
		cell.tag = ""
		cell.number = "×%d" % s[1] if s != null and s[1] > 1 else ""
		cell.strip_of(bag, i)
		# Work not yet ready in a station that works by itself (Inventory.works) shows faint too.
		cell.inactive = unarmed or bag.works.has(i)
		cell.selected = chosen
		cell.fade = 0.3 if out or not shown else 1.0
		cell.star = Inventory.is_trophy(s)
		cell.skipped = skipped
		cell.liked = liked


## Which face of its line of buttons the panel shows (_build_actions): the bag's with nothing chosen on its tab, else
## what can be done with the chosen stack or, for a slot of the figure, the main button alone.
func _show_line() -> void:
	var thing := taken_from != null
	var bag := _bag_page.visible and not thing and _worn == ""
	_bag_side.visible = bag
	_others.visible = thing
	_use_side.visible = thing or _worn != ""
	_facts.visible = not bag
	_lock_words.visible = bag
	_spread.visible = false
	if bag:
		_show_spread(game.character.inventory)


## The panel at the bottom: the chosen stack, its weight and what it is, and the
## buttons for what can be done with it.
func _show_info(inv) -> void:
	_takes_out = false
	if _worn != "":
		_show_worn(inv)
		return
	var s = taken_from.slots[_at] if taken_from != null else null
	var mine: bool = s != null and taken_from == inv
	if s == null:
		_info.text = "[pick_an_item_or_hold]" if not inv.is_empty() else "[empty_pick_up_branches_and]"
		_facts.show_groups([])
	else:
		var id: String = s[0]
		# The count only for more than one.
		# Where it lies the window shows by itself: no «в сундуке» after the name.
		var dye := Inventory.dye_of(s)
		# A trophy fish (backlog 2г item 16): its weight and its angler.
		var grams := Fishing.trophy_grams(Inventory.text_of(s)) if Items.get_item(id).get("trophy", 0.0) > 0.0 else 0
		var angler := Fishing.trophy_angler(Inventory.text_of(s))
		var trophy := (Lang.f("[trophy_in_bag]", [grams / 1000.0, angler]) if angler != "" \
			else Lang.f("[trophy_in_bag_nameless]", [grams / 1000.0])) if grams > 0 else ""
		_info.text = "%s%s%s" % [Lang.t(Items.title(id)), " ×%d" % s[1] if s[1] > 1 else "",
			Lang.t("[with_things]") if taken_from.contents(_at) != null else Lang.f("[dyed_with_s]", [Lang.t(Items.title(dye))]) if dye != "" \
				else trophy if trophy != "" else Lang.t("[with_writing]") if Marks.own(Inventory.text_of(s)) != "" and not Treasure.reads(id) and not Books.is_book(id) and not Notes.is_note(id) else ""]
		if Books.title_of(s) != "":
			# A written book by its title (Books).
			_info.text = Lang.f("[book_named]", [Lang.t(Items.title(id)), Books.title_of(s)])
		elif Notes.is_note(id) and Notes.read(Inventory.text_of(s)).author != "":
			# A note by who signed it (Notes).
			_info.text = Lang.f("[note_named]", [Lang.t(Items.title(id)), Notes.read(Inventory.text_of(s)).author])
		var shoots: String = Items.get_item(id).get("ammo", "")
		_facts.show_groups(FactChips.item_groups(id, s[1], taken_from.worn(_at), Inventory.stack_weight(s),
			game.character.burn_left(id) if mine else 1.0, taken_from.freshness(_at), inv.count(shoots) if shoots != "" else -1,
			taken_from.quality_at(_at), Inventory.maker_of(s)))
	_info.add_theme_color_override("font_color", UiStyle.INK if s != null else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_stack(s)
	_icon.visible = _icon.texture != null
	_repair.visible = mine and inv.worn(_at) > 0
	_set_down.visible = mine and (Placed.is_light_item(s[0]) or Notes.is_note(s[0]))
	var hangs: bool = s != null and Notes.is_note(s[0])
	_set_down.icon = UiStyle.centred(UiStyle.icon(USES.hang_note[0] if hangs else USES.build[0]))
	_set_down.tooltip_text = USES.hang_note[1] if hangs else USES.build[1]
	_fit_name()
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
	if s != null and Books.any_book(s[0]):
		# A book is written in its window (BookWindow) by whoever holds it (Books.may_write).
		_show_use("write_book")
		_use.disabled = not mine
	elif s != null and Notes.any_note(s[0]):
		# A blank note, or one the player wrote, is written in its window (OwnNoteWindow); anyone else's read there.
		_show_use("write_note" if Notes.is_blank(s[0]) or Notes.read(Inventory.text_of(s)).by == game.link.my_id(0) else "read")
		_use.disabled = not mine
	elif refuel:
		_show_use("refuel")
		_use.disabled = not mine or Items.lamp_oil_in(inv) == ""
	elif s != null and SeaPost.casts(s[0]):
		# A bottle of one's own goes into the sea, only by it (SeaPost): looked for as a raft's water is.
		_show_use("cast")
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
	# A thing in a chest that only the bag's own could be used for: the main button takes it out.
	_takes_out = not mine and _use.disabled
	if _takes_out:
		_show_use("out")
		_use.disabled = false
	var liked: bool = game.settings.favourite(s[0])
	TabRow.light(_like, liked)
	_like.icon = UiStyle.centred(UiStyle.icon("favourite_on" if liked else "favourite"))
	_like.tooltip_text = "[remove_from_favourites]" if liked else "[add_to_favourites]"
	_drop.disabled = not mine
	_to_chest.visible = _bag_page.visible and not chests.is_empty() and not _takes_out
	_to_chest.icon = UiStyle.centred(UiStyle.icon("to_chest" if mine else "from_chest"))
	_to_chest.tooltip_text = "[move_to_the_chest]" if mine else "[take_from_the_chest]"
	NewsMarks.paint(_more, "bag/more")


## The panel at the bottom with a slot of the figure chosen: what is worn or held
## there, «Снять» (or «Убрать» for a hand).
func _show_worn(inv) -> void:
	var hand := _worn.begins_with("hand")
	var id: String = game.controls.hands[int(_worn.right(1))] if hand else inv.gear.get(_worn, "")
	var title: String = PersonPanel.TITLES[_worn]
	if id != "":
		# What it adds (slots, warmth) is in the facts under the name.
		_info.text = "%s: %s" % [Lang.t(title), Lang.t(Items.title(id))]
		var h := int(_worn.right(1))
		# A light in the second hand is the second one lit when the first holds one too.
		var k := 1 if hand and h == 1 and game.controls.hands[0] == id and inv.count(id) > 1 else 0
		var q: int = inv.tool_quality(id) if hand else inv.gear_quality().get(_worn, Inventory.NORMAL)
		var by: String = inv.tool_maker(id) if hand else inv.gear_by.get(_worn, "")
		_facts.show_groups(FactChips.item_groups(id, 1, 0, Items.weight(id), game.character.burn_left(id, k) if hand else 1.0,
			-1.0, -1, q, by))
	elif _worn == "back":
		_info.text = Lang.f("[bag_slots_always_with_you]", [inv.base])
		_facts.show_groups([])
	else:
		_info.text = Lang.f("[empty]", [title])
		_facts.show_groups([])
	_info.add_theme_color_override("font_color", UiStyle.INK if id != "" else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_item(id) if id != "" else null
	_icon.visible = _icon.texture != null
	_repair.visible = false
	_set_down.visible = false
	_fit_name()
	_show_use("free" if hand else "off")
	_use.disabled = id == ""


## The wide button doing `what` (see USES): its picture and tooltip.
func _show_use(what: String) -> void:
	_use.icon = UiStyle.centred(UiStyle.icon(USES[what][0]))
	_use.tooltip_text = USES[what][1]


## The panel keeps room for `n` lines of facts whatever is chosen, and as much for the lock's words, so choosing a thing
## moves nothing (few things have a third line).
func _keep_lines(n: int) -> void:
	_facts.keep_lines(n)
	_lock_words.custom_minimum_size.y = _facts.custom_minimum_size.y


## The name wraps in what its picture leaves of the panel, the lock's words in the whole of it.
func _fit_name() -> void:
	var room := _details_width - 2 * UiStyle.WELL_PAD
	_info.custom_minimum_size.x = maxi(room - (24 + 6 if _icon.visible else 0), 40)
	_lock_words.custom_minimum_size.x = room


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
	var found := []
	var here: Vector3 = game.player.position
	for e: Dictionary in game.placed.things:
		if e.items != null:
			var d: float = game.placed.center(e).distance_to(here)
			if d <= game.gathering.REACH + 1.0:
				found.append([d, e])
	# The cargo of the rafts and boats within reach, and of the one sat in.
	found.append_array(game.boats.stores_near(here, game.gathering.REACH + 1.0, game.character.vessel))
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
				e = {"item": id, "items": bag, "cell": k, "packed": true}
			else:
				e.items.from_dict(bag.to_dict())
			packed[k] = e
		_packed = packed
	for k: int in _packed:
		near.append(_packed[k])
		seen += "%d%s" % [k, _packed[k].item]
	if seen != _chests_seen:
		_chests_seen = seen
		for e in chests:
			if e.items.changed.is_connected(_refresh_later):
				e.items.changed.disconnect(_refresh_later)
		chests = near
		for e in chests:
			# A bag in the bag changes with it (and is refilled here, which would loop).
			if not e.has("packed"):
				e.items.changed.connect(_refresh_later)
		if not chests.has(chest_entry):
			_show_chest(chests[0] if not chests.is_empty() else {})
		_make_chest_grids()
		refresh.call_deferred()
	craft.refresh_progress()



## A grid under the bag for each chest within reach and each bag or chest lying in the
## bag, as many slots as it holds.
func _make_chest_grids() -> void:
	for g: Dictionary in chest_grids:
		for n: Control in [g.line, g.grid]:
			list.remove_child(n)
			n.queue_free()
	chest_grids.clear()
	for i in chests.size():
		var cells := []
		var line := _chest_line(chests[i])
		list.add_child(line)
		var grid := _slot_grid(list, chests[i].items.slots.size(), cells, tap_slot.bind(i))
		chest_grids.append({"grid": grid, "cells": cells, "line": line})


## The strip between the bag and a chest (or two chests): a pale line with a schematic
## picture of what holds the slots, drawn like the weight's on the load line: of its kind
## when UiStyle draws one by its `prop` (a cupboard, a barrel) or, for a bag in the bag,
## by its `icon` (a basket, a backpack), else a chest's (a sack's for a bag in the bag).
func _chest_line(e: Dictionary) -> Control:
	var rec: Dictionary = Items.get_item(e.item)
	var kind: String = rec.get("prop", "none")
	if not UiStyle.ICONS.has(kind):
		kind = rec.get("icon", "none")
	# A raft's or boat's cargo (or one in the bag): a boat under sail.
	if e.has("vessel") or int(rec.get("cargo", 0)) > 0:
		kind = "boat"
	if not UiStyle.ICONS.has(kind):
		kind = "chest" if Items.bag_slots(e.item) <= 0 else "sack"
	# A chest made by hand names its maker on the strip, paler (Marks).
	var title := Lang.t(Items.title(e.item))
	var by: String = e.get("mark", "")
	var line := Kit.section(kind, Lang.f("[thing_by_s]", [title, by]) if by != "" else title, by)
	var longer := _keeps_longer(e)
	if longer > 1.0:
		# After the picture, paler: «(clock ×N)», how many times longer food keeps here.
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
		line.add_child(tag)
		line.move_child(tag, line.get_child_count() - 2)
	# A station that works by itself or a store a recipe lays things into, set down: a button at
	# the strip's end opens its recipes (what to leave or lay in it), as a tap on it empty does.
	if e.has("cell") and not e.has("vessel") and (Items.alone(e.item) > 0.0 or Crafting.put_store(e.item)):
		var go := Kit.icon_button("hammer", "[its_recipes]", show_station.bind(e), Kit.SECTION_H)
		go.focus_mode = Control.FOCUS_NONE
		line.add_child(go)
	return line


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
