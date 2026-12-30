extends "res://src/client/ui/bag/inventory_details.gd"
## The bag window's part (InventoryWindow) that builds the pages and lays them out: the window's size on the screen, its
## columns, the room of the list and of the panel.

const LandPage := preload("res://src/client/ui/people/land_page.gd")
const HomePage := preload("res://src/client/ui/people/home_page.gd")
const TeamPage := preload("res://src/client/ui/people/team_page.gd")
## Room kept between the window and the edges of the screen, in UI pixels.
const EDGE := 4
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
## The rows of the bag's slots shown before they scroll (and half the next).
const ROWS := 4
const SLOT_SMALL := 36
## The head's tabs: key, name and picture (UiStyle.ICONS, shown when more than three tabs
## show, _label_tabs).
const TAB_NAMES := [["person", "[character]", "person"], ["bag", "[bag]", "backpack"], ["craft", "[craft]", "hammer"],
	["home", "[home_chores]", "home"], ["land", "[land]", "land"], ["team", "[team_n3]", "team"]]
## Where the window of a wide screen would lie over the character's state (VitalsPanel) in the top left corner, it
## stands this far under it (the user's pick, 2026-12-29); how far right the state reaches with its four needs and
## what acts on the body, in the screen's UI pixels. Its width of the moment would move the window as effects come and go.
const STATE_GAP := 2
const STATE_END := 258
## The key of the bag's own strip among the folded ones (_folded).
const OWN := "bag"

var _craft_tab: Button
var land_page: LandPage
var team_page: TeamPage
var home_page: HomePage
var _tab := "bag"
## The row of the kinds and the slots.
var _bag_row: HBoxContainer
var _pages: VBoxContainer
var _grid: GridContainer
## The strip over the bag's own slots, shown with a storage under them, the part it folds and the box of the two.
var _own_line: FoldStrip
## How many times the window was shown anew (refresh): a tap that already caused it does not do it again.
var _shown := 0
## The head (tabs, the chest's or station's buttons, the cross) and its row of tabs,
## whose text takes less room when the head would be wider than the window (_fit_head).
var _head: HBoxContainer
var _tabs_row: HBoxContainer


## The lists of the figure's slots (WearList), in the HUD over the window.
func _build_wear() -> void:
	wear = WearList.new(game)
	wear.titles = PersonPanel.TITLES
	wear.right = (PersonPanel.RIGHT + ["quiver"]).map(person.cell)
	add_child(wear)
	outfits = OutfitList.new(game)
	outfits.adds = true
	add_child(outfits)
	outfits.chosen.connect(tell_of_outfit)
	outfits.wanted.connect(func() -> void: game.hud.open_outfit(game.character.outfit_count()))
	person.outfits_asked.connect(_open_outfits)
	for k: String in PersonPanel.TITLES:
		# Before the list is put by the cell: the panel at the bottom may take other room with the slot chosen.
		person.cell(k).held.connect(_on_person_held.bind(k))
		if not k.begins_with("hand"):
			wear.attach(person.cell(k), k)


## The hanger tapped: its list opens, or closes when it is open.
func _open_outfits() -> void:
	if not _person_drag.take_tap():
		return
	if outfits.is_open():
		outfits.close()
		return
	NewsMarks.see("figure/outfits")
	outfits.open_by(person.hanger, 0)
	refresh()


## Outfit `i` was put on or remembered: the panel at the bottom tells of it.
func tell_of_outfit(i: int) -> void:
	let_go()
	_told = PersonPanel.OUTFIT + str(i)
	refresh()


## Slot `k` of the figure held: it is chosen, as by a tap, and its list opens (WearList, HandTools).
func _on_person_held(k: String) -> void:
	let_go()
	_worn = k
	_wear_from = -1
	refresh()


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
	home_page = HomePage.new(game)
	home_page.on_layout = _place
	home_page.visible = false
	tabs.add_child(home_page)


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
	# (By name: a later part of the window opens it.)
	slot_drag.rested.connect(Callable(self, &"_open_menu"))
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
	pot = StationPot.new(self)
	_own_part = _fold_part(_own_line)
	_own_box = _own_part.boxed()
	list.add_child(_own_box)
	_grid = _slot_grid(_own_part.column, game.character.slots().size(), slots, tap_slot.bind(-1))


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

## The top of the hotbar and its tab of the bag's load, in UI pixels from the screen's top
## (the HUD sets it; negative: HOTBAR off the bottom).
var bar_top := -1.0


## The foot of the character's state, in UI pixels from the screen's top (the HUD tells it, `keep_state`), and the least
## top the window stands at under it, or the least left beside it, 0 where the two do not meet (`_clear_state`).
var _state_foot := 0.0
var _top := 0.0
var _beside := 0.0


## The state's foot is at `foot` now: the window is fitted again when that moved.
func keep_state(foot: float) -> void:
	if foot == _state_foot:
		return
	_state_foot = foot
	if get_parent_area_size() != Vector2.ZERO:
		fit()


## Lays the window out under the state on a wide screen `screen` (of its own pixels) where it would cover it. A window
## in one part (a phone of 16:9), which the lower room would leave a row of slots, stands beside it as tall as it was.
func _clear_state(screen: Vector2) -> void:
	if _state_foot <= 0.0 or screen.x <= screen.y:
		return
	var at := place(screen * drawn, panel.size * drawn)
	if at.x >= STATE_END or at.y >= _state_foot + STATE_GAP:
		return
	if _body.vertical and STATE_END + (panel.size.x + EDGE) * drawn <= screen.x * drawn:
		_beside = STATE_END
		return
	_top = _state_foot + STATE_GAP
	layout(screen)


## The least top of the window, in its own pixels.
func _least_top() -> float:
	return maxf(EDGE, ceilf(_top / drawn))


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
	home_page.custom_minimum_size.x = craft.custom_minimum_size.x
	home_page.set_side(side)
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
	_top = 0.0
	_beside = 0.0
	layout(screen)
	_clear_state(screen)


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


## The tabs' text closer to their frames while the head (all six tabs, a station's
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


## In the middle of the room above the hotbar (and under the state, `_top`), or at the foot of it (`low`).
func place(screen: Vector2, _s: Vector2) -> Vector2:
	screen /= drawn
	var tall := _room_tall(screen)
	var top := _least_top()
	var at := ((Vector2(screen.x, tall) - panel.size) * 0.5).floor().max(Vector2(maxf(EDGE, ceilf(_beside / drawn)), top))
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
	var high := minf(_room_tall(screen) - EDGE - _least_top(), Kit.window_tall(screen))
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
	var pages := [land_page, team_page, home_page].filter(func(p: Control) -> bool: return p.visible)
	var page: ScrollContainer = pages[0] if not pages.is_empty() else null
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
			var left: float = person.get_combined_minimum_size().y - over
			# One scroll, the tab's: the state and the skills stand in it whole.
			person.side_height(person.side_full())
			_person_scroll.custom_minimum_size.y = maxf(slot, left)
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
