extends RefCounted
## What the bag's window (InventoryWindow) shows of a station that works by itself (StationLoads: a kiln, a forge, a drying
## rack) opened beside the bag: its fire on the strip over its slots, what lies there unfinished and what it becomes,
## what the chosen thing of the bag would become there, and which things of the bag go in.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const StationWork := preload("res://src/client/ui/bag/station_work.gd")
const StationPot := preload("res://src/client/ui/bag/station_pot.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The picture of a thing that cannot be made now, among the others of its raw one.
const LACKING := Color(1.0, 1.0, 1.0, 0.4)


## Whether storage `e` of the window is a station set down (one lying in the bag is only a chest of its slots).
static func is_station(e: Dictionary) -> bool:
	return not e.is_empty() and not e.has("packed") and not e.has("vessel") and not e.has("beast") and StationLoads.takes(e)


## Whether storage `e` of the window is a station lying in the bag: what is in it only comes out, nothing goes on in it.
static func is_packed(e: Dictionary) -> bool:
	return e.has("packed") and Items.alone(e.item) > 0.0


## Whether anything in storage `e` can be taken out as it is: a stack no work is under way on.
static func has_ready(e: Dictionary) -> bool:
	for i in e.items.slots.size():
		if e.items.slots[i] != null and not e.items.works.has(i):
			return true
	return false


# --- The strip over its slots ---------------------------------------------------------

## Puts the fire of station `e` on strip `line`: the hours it burns on after the words, and a button that feeds it, or
## lights it when it is out, with the charge along its foot; before it, for one that is put out and lit all the time
## (Items.quick: a campfire), a button that puts it out, and once it is out takes it away (`away`, called with the
## button): a burning one never is. What show_strip keeps up, {} for a station with no fire.
static func fit_strip(game, line: FoldStrip, e: Dictionary, away: Callable) -> Dictionary:
	if not Placed.is_fire(e):
		return {}
	var g := {"fire": StationWork.fact("light"), "feed": null, "bar": Control.new(), "douse": null}
	line.add_tag(g.fire)
	if Items.quick(e.item):
		g.douse = line.add_button("put_out", "", func() -> void:
			if e.lit:
				game.net.request(Protocol.PROP_FIRE, [Placed.key_of(e), false])
			else:
				away.call(g.douse))
	g.feed = line.add_button("feed", "", func() -> void:
		game.net.request(Protocol.PROP_FIRE, [Placed.key_of(e), true]))
	g.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.bar.draw.connect(_draw_charge.bind(g.bar, e))
	g.feed.add_child(g.bar)
	return g


## The strip's parts `g` (fit_strip) as the fire of station `e` is now; `armed`: its first button waits for a second tap.
static func show_strip(game, g: Dictionary, e: Dictionary, armed := false) -> void:
	if g.is_empty():
		return
	StationWork.show_fire(g.fire, game, e, _last(game, e))
	var item := Items.get_item(e.item)
	var most: float = item.fire.most
	var room: bool = most - float(e.get("fuel", 0.0)) >= Placed.FUEL_ROOM
	var has: bool = Items.fuel_in(game.workshop.stock(), e.item) != ""
	if g.douse != null:
		var hearth := Placed.is_hearth(e)
		# The start's own campfire is everyone's: lit and fed by all, put out or taken away by nobody.
		g.douse.disabled = game.land != null and game.land.everyones(e)
		g.douse.icon = UiStyle.centred(UiStyle.icon("put_out" if e.lit else "take" if hearth else "trash"))
		g.douse.tooltip_text = Lang.t("[put_out_the_fire]") if e.lit else Lang.t("[press_again_to_take_it_away]") if armed \
			else Lang.f("[take_into_the_bag_n2]", [Lang.t(Items.title(e.item))]) if hearth else Lang.t("[take_the_campfire_apart]")
	g.feed.visible = most > 0.0 or not e.lit
	g.feed.disabled = e.lit and not room or not has
	g.feed.icon = UiStyle.centred(UiStyle.icon("feed" if e.lit else "light"))
	g.feed.tooltip_text = Lang.t("[add_fuel]" if e.lit else "[light_it_charcoal]" if item.get("fire", {}).get("hot", false) else "[light_it_a_branch_or]") \
		+ ("" if room or not e.lit else Lang.t("[full]")) + ("" if has else Lang.t("[no_fuel_in_the_bag]"))
	# A fire out with work waiting for it asks to be lit.
	TabRow.light(g.feed, not e.lit and has and not e.items.works.is_empty())
	TabRow.dark_icon(g.feed, not e.lit and has and not e.items.works.is_empty())
	g.bar.queue_redraw()


## Whether the fire of station `e` burns with no room for another piece of fuel.
static func fire_full(e: Dictionary) -> bool:
	return e.lit and Items.get_item(e.item).fire.most - float(e.get("fuel", 0.0)) < Placed.FUEL_ROOM


static func _draw_charge(bar: Control, e: Dictionary) -> void:
	if e.lit:
		var share := Placed.fuel_share(e)
		UiStyle.draw_bar(bar, Rect2(5, bar.size.y - 6, bar.size.x - 10, 3), share, UiStyle.DANGER if share < 0.2 else UiStyle.ACCENT)


## The game days till the last work in station `e` is done.
static func _last(game, e: Dictionary) -> float:
	var last := 0.0
	for i: int in e.items.works:
		last = maxf(last, e.items.work_left(i))
	return last / game.placed.blown(e)


# --- What lies there --------------------------------------------------------------------

## «Clay → Brick ×20» for the work in slot `i` of station `e` (how much lies there its cell says); one of an older save,
## which holds what it makes already, only that.
static func title(e: Dictionary, i: int) -> String:
	var made: Array = e.items.made_of(i)
	var into := _counted(made[0], made[1])
	if StationPot.dish_in(e.items, i) != "":
		return into
	return Lang.f("[thing_becomes]", [Lang.t(Items.title(e.items.slots[i][0])), into]) if e.items.works[i].has("recipe") else into


static func _counted(id: String, n: int) -> String:
	return Lang.f("[item_count]", [Lang.t(Items.title(id)), n]) if n > 1 else Lang.t(Items.title(id))


## The facts of the work in slot `i` of station `e` (FactChips.show_groups): the hours till it is ready, that its fire is
## out, what went in besides, and how good what it makes will be. In a station lying in the bag nothing goes on.
static func work_groups(game, e: Dictionary, i: int) -> Array:
	var w: Dictionary = e.items.works[i]
	var there := is_station(e)
	var pace: float = game.placed.blown(e) if there else 1.0
	var wait := [[UiStyle.icon("clock"), StationWork.wait(game, e.item, e.items.work_left(i) / pace), false, StationWork.wait_tip(e.item)]]
	if there and Placed.is_fire(e) and not e.lit:
		wait.append([UiStyle.icon("light"), Lang.t("[fire_is_out]"), true, "[the_batch_waits_for_the_fire]"])
	var groups := [["[ready_in]", wait]]
	var dish := StationPot.dish_in(e.items, i)
	if dish != "":
		return groups + [StationPot.gives(dish)]
	groups.append(["[went_in_besides]", w.get("with", []).map(func(t: Array) -> Array:
		return [ItemIcons.of_item(t[0]), "×%d" % t[1], false, Items.title(t[0])])])
	if w.has("q"):
		groups.append(["[quality]", [[UiStyle.icon("star"), "%d" % w.q, false, "[quality]"]]])
	return groups


## Fills row `row` with the things that can be made of what lies in slot `i` of station `e`, a button with the picture of
## each, joined, the one being made lit: a tap makes another in its place (Protocol.WORK_TURN). Shown when there are two
## of them at least. One that lacks something now is pale; the server says what when it is asked for.
static func show_others(game, row: HBoxContainer, e: Dictionary, i: int) -> void:
	var now: String = e.items.works[i].get("recipe", "")
	var shown := {}
	if now != "" and is_station(e) and StationPot.dish_in(e.items, i) == "":
		# In the order of the data files, each the recipe of it that comes first now (a stew of the roots there are).
		var id: String = e.items.slots[i][0]
		for r: Dictionary in StationLoads.made_of(game.workshop, e, id):
			shown[r.makes] = {}
		for r: Dictionary in StationLoads.picks(game.workshop, e, id):
			if shown[r.makes].is_empty() or r.id == now:
				shown[r.makes] = r
	row.visible = shown.size() > 1
	for b in row.get_children():
		row.remove_child(b)
		b.queue_free()
	if not row.visible:
		return
	var from = game.workshop.stock()
	for r: Dictionary in shown.values():
		var b := TabRow.icon_button(ItemIcons.of_item(r.makes), Lang.f("[make_s_of_it]", [Lang.t(Items.title(r.makes))]), func() -> void:
			if r.id != now:
				game.net.request(Protocol.WORK_TURN, [Placed.key_of(e), i, r.id]))
		b.custom_minimum_size = Vector2(30, 30)
		if r.id == now:
			TabRow.light(b, true)
		elif not StationLoads.others_at_hand(game.workshop, r, from):
			for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
				b.add_theme_color_override(c, LACKING)
		row.add_child(b)


# --- What of the bag goes in -----------------------------------------------------------

## Of the things in bag `bag` those that do nothing in station `e` (StationLoads.fits): item id -> true.
static func idle(game, e: Dictionary, bag) -> Dictionary:
	var out := {}
	var asked := {}
	for s in bag.slots:
		if s != null and not asked.has(s[0]):
			asked[s[0]] = true
			if not StationLoads.fits(game.workshop, e, s[0]):
				out[s[0]] = true
	return out


## The words of the panel with station `e` opened and nothing chosen: how things get ready there.
static func hint(e: Dictionary) -> String:
	if not Placed.is_fire(e):
		return "[lay_in_what_is_bright]"
	return "[lay_in_what_is_bright_fire]" if e.lit else "[the_station_is_cold]"


## What stack `s` of the bag would become in station `e`, for the facts of the chosen thing: how many of what (as many as
## the rest of it at hand allows, StationLoads.fill), in how many hours, and what goes in besides, red where it is short;
## of fuel how much longer the fire burns; [] for what nothing is made of there.
static func becomes_groups(game, e: Dictionary, s: Array) -> Array:
	var shop = game.workshop
	var made := StationLoads.picks(shop, e, s[0])
	if StationLoads.is_fuel(shop, e, s[0], made):
		var piece := Items.fuel_time(s[0])
		var room: float = Items.get_item(e.item).fire.most - (float(e.get("fuel", 0.0)) if e.lit else 0.0)
		var secs := piece * clampi(floori(room / maxf(piece, 0.1)), 1, int(s[1]))
		return [["[goes_on_the_fire]", [[UiStyle.icon("light"), "+" + Lang.f("[game_h]", [maxi(1, roundi(secs * game.clock.days(1.0) * 24.0))]),
			false, "[the_fire_burns_on_hours]"]]]]
	var r: Dictionary = made[0] if not made.is_empty() else StationLoads.beside(shop, e, s[0])
	if r.is_empty():
		return []
	var from = shop.stock()
	# What goes in besides: [picture, how many each time, how many there are, name].
	var others := []
	for id: String in r.needs:
		if id != s[0]:
			others.append([ItemIcons.of_item(id), int(r.needs[id]), from.count(id), Items.title(id)])
	for g: String in r.any:
		if not s[0] in Items.in_group(g):
			others.append([ItemIcons.of_group(g, from.bag), int(r.any[g]), Crafting.group_count(r, g, from), Items.group_title(g)])
	var times := maxi(1, int(s[1]) / Crafting.uses(r, s[0]))
	for o: Array in others:
		times = mini(times, maxi(1, o[2] / o[1]))
	var wait := StationWork.wait(game, e.item, StationLoads.days_of(shop, r, mini(times, shop.times_a_slot(r))) / game.placed.blown(e))
	var makes := [[ItemIcons.of_item(r.makes), "×%d" % (times * int(r.count)), false, Items.title(r.makes)],
		[UiStyle.icon("clock"), wait, false, StationWork.wait_tip(e.item)]]
	var takes := others.map(func(o: Array) -> Array: return [o[0], "×%d" % (times * o[1]), o[2] < times * o[1], o[3]])
	for kind: String in r.tools:
		takes.append([ItemIcons.of_tool(kind), "", not Crafting.lacks_tool(r, game.character.inventory) == "", Items.tool_title(kind)])
	return [["[becomes_here]", makes], ["[takes_besides]", takes]]
