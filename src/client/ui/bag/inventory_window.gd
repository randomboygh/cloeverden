extends "res://src/client/ui/bag/inventory_layout.gd"
## The inventory window (plan/design/ui.md, section 5): the tabs «Персонаж» (PersonPanel:
## the character drawn big, what is worn and held round it, the skills), «Сумка»,
## «Крафт», «Дела дома» (HomePage), «Земля» (LandPage, only on land claimed) and «Команда» (TeamPage, only on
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
## A chain of parts by topic: inventory_base ← _stores ← _moves ← _details ← _layout ← this one, the window itself. What
## a part needs of a later one an earlier part declares empty (refresh, let_go, tap_slot, show_station).

const Journal := preload("res://src/shared/log/journal.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Keys := preload("res://src/client/input/keys.gd")
const StoreTypes := preload("res://src/client/ui/bag/store_types.gd")

var _person_tab: Button
var _bag_tab: Button
## The tab «Дела дома» (HomePage).
var _home_tab: Button
## The tab «Земля», shown while the player stands on land claimed (LandPage).
var _land_tab: Button
## The tab «Команда», shown only on a server (TeamPage).
var _team_tab: Button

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
## The bag _packed was opened from, and whether it changed since.
var _packed_of = null
## How many entries _packed had so far: each has its own number, by which it stays folded and under its strip.
var _packs := 0
var _chests_seen := ""
## The storages near are others than those chest_grids shows: their strips are made as the bag's tab shows (refresh_state).
var _strips_due := false
## «Как я играю» (PlayWindow) by the cross, on the tab «Персонаж» with the player's consent (PlayLog).
var play: Button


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
	home_page.on_led = close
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
	_home_tab = tabs_row.get_child(3)
	_land_tab = tabs_row.get_child(4)
	_land_tab.visible = false
	_team_tab = tabs_row.get_child(5)
	_team_tab.visible = false
	game.land.changed.connect(_show_land_tab)
	# The free room of the head keeps the cross on the right.
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(room)
	return head


## Shows the character ("person"), the bag ("bag"), the craft tab ("craft"), what waits at
## home ("home"), the land's ("land") or the team's ("team").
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
	home_page.visible = tab == "home"
	_show_play()
	TabRow.light(_person_tab, tab == "person")
	TabRow.light(_bag_tab, tab == "bag")
	TabRow.light(_craft_tab, tab == "craft")
	TabRow.light(_home_tab, tab == "home")
	TabRow.light(_land_tab, tab == "land")
	TabRow.light(_team_tab, tab == "team")
	_label_tabs()
	land_page.refresh()
	refresh_team()
	refresh_home()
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


## The tab «Дела дома» shown, or an animal of the player's is about to die of hunger: the page asks what waits at home, and
## its tab carries a dot till that was seen there.
func refresh_home() -> void:
	if home_page.is_visible_in_tree():
		home_page.opened()
		NewsMarks.see("home/page")
	Kit.dot(_home_tab, game.home_chores.alarming())
	NewsMarks.paint(_home_tab, "home", "dot")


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
	refresh_home()
	refresh()
	craft.refresh_now()


func close() -> void:
	switches.left()
	_left_person()
	visible = false
	_glide_to = null
	heads.forget()
	pot.clear()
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


## Opens the craft tab at station `e` (see Props.placed).
func show_station(e: Dictionary) -> void:
	show_tab("craft")
	craft.at_station(e)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func let_go() -> void:
	_asks.disarm()
	taken_from = null
	_at = -1
	_worn = ""
	_told = ""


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


## Shows the bag and the chest as they are now; a step «window» of a tap timed (PerfPanel.step_in).
func refresh() -> void:
	var perf = _perf()
	if perf != null:
		perf.step_in("window")
	_refresh_now()
	if perf != null:
		perf.step_out()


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
	# Before what is chosen is looked at: a product gone from the bag is gone from the pot.
	var potted: bool = _bag_page.visible and pot.refresh()
	if taken_from == pot.bag and not potted:
		let_go()
	if taken_from != null and (taken_from.slots[_at] == null or (taken_from != inv and taken_from != pot.bag and not chests.any(
			func(e: Dictionary) -> bool: return e.items == taken_from))):
		let_go()
	_picked = inv.slots[_at] if taken_from == inv else null
	# Sets the chosen slot of the figure and shows it (PersonPanel.refresh): only on its tab (show_tab shows the
	# window anew), not under the bag's (~3 ms a change on a PC, the figure dressed and painted).
	if _person_scroll.visible:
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
	if pot.box != null and pot.box.visible:
		if _show_part(pot.part, pot.bag, StationPot.KEY, StationPot.RESULT):
			_show_slots(pot.bag, pot.cells)
	_show_slots(inv, slots, pot.idle(inv) if pot.open() else StationSlots.idle(game, station, inv) if not station.is_empty() else {})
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
		if e.has("on_back"):
			# Its arrows, not its slots: how many of how many.
			var shots := 0
			for s in e.items.slots:
				shots += s[1] if s != null else 0
			g.line.tell("%d/%d" % [shots, Items.quiver_holds(e.item)])
		g.grid.tooltip_text = Lang.f("[kg_n2]", [Lang.t(Items.title(e.item)), e.items.weight()])
		g.line.light(e == lit)
		g.out.disabled = not StationSlots.has_ready(e)
		if g.put == null:
			StationSlots.show_strip(game, g.fire, e, g.fire.get("douse") != null and _asks.armed == g.fire.douse)
			continue
		_show_put(g.put, e, any)
	# The headings after their strips: a type that opens is measured as it is to stand.
	heads.refresh(searching, _picture_of, lit)


## Part `part` of the list, the slots of bag `bag` folded as `key`: how many of them are taken; whether they show (`most`: only so many
## of its slots are counted). A search
## opens the folded ones too, but folds the bag's own while only storages hold what it looks for.
func _show_part(part: FoldPart, bag, key: String, most := 1 << 20) -> bool:
	var line := part.strip
	var on := not line.visible or not _folded.has(key)
	if line.visible and _seek.on():
		if not _open_now.has(key):
			_open_now[key] = key != OWN or _found.is_empty() or not _seek.found_in(bag.slots).is_empty()
		on = _open_now[key]
	var of: Array = bag.slots.slice(0, most)
	line.tell("%d/%d" % [of.size() - of.count(null), of.size()])
	if key == _moved:
		part.turn(on, null, scroll)
	elif part.open != on:
		part.put(on)
	return on


## The stacks of bag `bag` in cells `cells`, the chosen one lit and, with a kind of item
## chosen, the other cells dimmed, as are the things of `idle` (item id -> true: what the station opened makes nothing
## of). What lies unfinished in a station shows with the small picture of what it becomes. A cell whose stack, choice,
## dimming and pictures are as when it was last shown (HotbarSlot.seen) is left as it is: a bag grown to one of every
## thing (~350 cells) took ~6 ms a change on a PC, ~60 ms in the phone's browser (optimization row 18, UIAUDIO-3A).
func _show_slots(bag, cells: Array, idle := {}) -> void:
	var filtered := _seek.on() or _seek.kind != ""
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
		# A pot of whatever there was shows as the bowls it will be.
		var dish := StationPot.dish_in(bag, i)
		if dish != "":
			made = [dish, made[1]]
		# What of it is laid into the pot.
		var gone: int = pot.out_of(bag, i) if bag == inv and s != null else 0
		shown = shown and (s == null or not idle.has(s[0]))
		var seen := [s, chosen, shown, unarmed, ItemIcons.made, skipped, liked, out, made, gone]
		if cell.seen == seen:
			continue
		seen[0] = s.duplicate(true) if s != null else null
		cell.seen = seen
		cell.texture = ItemIcons.of_stack(s) if dish == "" else ItemIcons.of_item(dish)
		cell.grade = ItemIcons.glow_of(s)
		cell.tag = ""
		var n: int = 0 if s == null else made[1] if dish != "" else s[1] - gone
		cell.number = "×%d" % n if n > 1 else ""
		cell.strip_of(bag, i)
		# Work of an older save holds what it makes already, faint till it is ready.
		var old: bool = not made.is_empty() and made[0] == s[0]
		cell.into = ItemIcons.of_item(made[0]) if not made.is_empty() and not old and dish == "" else null
		cell.inactive = unarmed or old
		cell.selected = chosen
		cell.fade = 0.3 if out or not shown or gone > 0 and n == 0 else 1.0
		cell.star = Inventory.is_trophy(s)
		cell.skipped = skipped
		cell.liked = liked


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
			var d: float = game.placed.center(e).distance_to(here + Vector3(0.0, 0.5, 0.0))
			if d <= game.gathering.STORES_REACH:
				found.append([d, e])
	# The cargo of the rafts and boats within reach, and of the one sat in.
	found.append_array(game.boats.stores_near(here, game.gathering.STORES_REACH, game.character.vessel))
	# The saddlebags of the player's horses.
	found.append_array(game.wildlife.stores_near(here, game.gathering.STORES_REACH, game.character.steed))
	# The nearest storage first (the order is part of `seen`, so walking re-lays the list).
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var near := found.map(func(f: Array) -> Dictionary: return f[1])
	var seen := ""
	for e in near:
		seen += str(Placed.key_of(e))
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
	# Of the sky lanterns with nothing in them one of each kind is enough to put a note into.
	var bare := {}
	for k: int in _packed:
		var kind: String = _packed[k].item
		if SkyLanterns.is_lantern(kind) and _packed[k].items.slots.all(func(s: Variant) -> bool: return s == null):
			if bare.has(kind):
				continue
			bare[kind] = true
		near.append(_packed[k])
		seen += _fold_key(_packed[k])
	# The quiver worn stands before them all, right under the bag; the buttons work with it never.
	var worn: Array = [{"item": inv.gear.quiver, "items": inv.quiver, "cell": "quiver", "on_back": true}] if inv.quiver != null else []
	if not worn.is_empty():
		seen += "%s %d" % [inv.gear.quiver, inv.quiver.get_instance_id()]
	if seen != _chests_seen:
		_chests_seen = seen
		for e in chests:
			if e.items.changed.is_connected(_store_changed):
				e.items.changed.disconnect(_store_changed)
		chests = worn + StoreTypes.parted(near)
		for e in chests:
			# A bag in the bag changes with it (and is refilled here, which would loop), and so does the quiver.
			if not e.has("packed") and not e.has("on_back"):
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


# --- The menu of a held stack ---------------------------------------------------------------


## The stack of cell `_cell`, taken up and let go where it was, is the chosen one (_drag_lifted): its menu opens by the cell it
## lies in now (CellMenu).
func _open_menu(_cell: Control) -> void:
	if taken_from == null or taken_from.slots[_at] == null:
		return
	var id: String = taken_from.slots[_at][0]
	for c: Control in _all_cells():
		var at := _cell_place(c)
		if not at.is_empty() and is_same(at[0], taken_from) and at[1] == _at:
			game.hud.show_cell_menu(c, _menu_says.bind(id), _menu_does.bind(at[2]))
			return


## What the menu of the chosen stack of item `id` holds: what the panel's buttons do with it now, then its page, the
## favourites, the storage near, throwing it away and destroying it.
func _menu_says(id: String) -> Array:
	if taken_from == null or _at >= taken_from.slots.size() or taken_from.slots[_at] == null or taken_from.slots[_at][0] != id:
		return []
	var s: Array = taken_from.slots[_at]
	var mine: bool = taken_from == game.character.inventory
	var works: bool = taken_from.works.has(_at)
	var out := []
	for b: Array in [["use", _use, _use_icon], ["set_down", _set_down, _set_icon], ["mend", _repair, "act_repair"]]:
		if b[1].visible:
			out.append({"id": b[0], "icon": b[2], "text": b[1].tooltip_text, "off": b[1].disabled, "main": b[0] == "use"})
	out.append_array(StackRows.rows(game, s))
	if mine and chest_entry.get("items") != null and _station().is_empty():
		out.append({"id": "put", "icon": "to_chest", "text": "[to_the_storage_near]"})
	if mine:
		out.append_array(StackRows.drops(s))
	# (In the pot it is still the bag's: StationPot.)
	if taken_from != pot.bag:
		out.append({"id": "destroy", "icon": "trash", "text": "[destroy]", "asks": true, "off": works})
	return [StackRows.head(s), out]


## Row `what` of the menu of the chosen stack, in storage `chest` of chests (-1 the bag).
func _menu_does(what: String, chest: int) -> void:
	if taken_from == null or taken_from.slots[_at] == null:
		return
	match what:
		"use":
			_use.pressed.emit()
		"set_down":
			_set_down.pressed.emit()
		"mend":
			_repair.pressed.emit()
		"page":
			_book(_at, chest)
		"like":
			StackRows.toggle_like(game, taken_from.slots[_at][0])
			refresh()
		"put":
			_put_chosen(chest_entry)
		"destroy":
			destroy_chosen()
		_:
			_throw(StackRows.dropped(what))
