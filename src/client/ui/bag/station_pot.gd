extends RefCounted
## The pot over the fire opened by a tap (PotCook, decision 401), in the bag's window right under the fire's own slots: a
## strip «Pot 2/4», four cells for a handful of a product each, an arrow and the bowls that come of them. Things go into it
## and out as they do with any storage near: a stack chosen and the main button, a drag, or two taps while things are laid
## out by hand. The user approved the look on 2026-12-29 («Всё хорошо, но вещи должны перемещаться, как и всегда»).
##
## What is laid in is only marked here: it stays in the bag, whose cells count it out, till the pot is put on the fire
## (Protocol.POT_COOK); closing the window or walking off leaves everything where it was. So `bag` is a bag of this
## window's alone: slots 0..MOST-1 the products, RESULT what they make.
##
## Folded by its strip, the fire takes things as it did before (a piece of meat roasts); so it does by a drag onto its slots.

const Dishes := preload("res://src/shared/content/dishes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const PotCook := preload("res://src/shared/game/placed/pot_cook.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Measure := preload("res://src/client/common/measure.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")
const StationWork := preload("res://src/client/ui/bag/station_work.gd")

## What the bag's window calls the pot where it numbers its storages (tap_slot), and its part among those folded.
const PLACE := -2
const KEY := "pot"
## The slot of `bag` with what comes of the products.
const RESULT := Dishes.MOST

var win
var game
var bag := Inventory.new(Dishes.MOST + 1)
## The fire it hangs over, {} for none.
var e := {}
var cells := []
var part: FoldPart = null
var box: Control = null
var _out: Button
## The recipe of what lies in it now, {} for none.
var _recipe := {}
## A pot is on its way to the fire: the server has not answered.
var _asked := false


func _init(window) -> void:
	win = window
	game = window.game


## Makes the strip and its cells for fire `fire` ({}: there is none) in `list`, at `at` in it.
func make(fire: Dictionary, list: Control, at: int) -> void:
	if box != null:
		list.remove_child(box)
		box.queue_free()
		box = null
		part = null
		cells = []
	if not is_same(fire, e):
		clear()
	e = fire
	if fire.is_empty() or not PotCook.takes(fire):
		return
	var line := FoldStrip.new(ItemIcons.of_tool("pot"), "[pot]")
	line.turned.connect(win._fold.bind(KEY))
	_out = line.add_button("from_chest_all", "[empty_the_pot]", func() -> void:
		clear()
		win.let_go()
		win.refresh())
	part = win._fold_part(line)
	box = part.boxed()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	part.column.add_child(row)
	for i in RESULT + 1:
		if i == RESULT:
			var arrow := TextureRect.new()
			arrow.texture = UiStyle.icon("next")
			arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			arrow.custom_minimum_size.x = win.slot
			arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(arrow)
		var cell := HotbarSlot.new(win.slot)
		cell.on_release = true
		if i < RESULT:
			# Held, it is taken up or opens its menu, as the cells of any storage.
			cell.set_meta(ButtonTips.OWN_HOLD, true)
		cell.pressed.connect(func() -> void: win.tap_slot(i, PLACE))
		row.add_child(cell)
		cells.append(cell)
	list.add_child(box)
	list.move_child(box, at)


## Whether the pot shows: the character has one and the skill for it.
func shown() -> bool:
	return box != null and PotCook.open(game.workshop, e)


## Whether it takes things now: it shows and is not folded.
func open() -> bool:
	return shown() and part.open


# --- What is in it -----------------------------------------------------------------

func ids() -> Array:
	return bag.slots.slice(0, RESULT).filter(func(s) -> bool: return s != null).map(func(s) -> String: return s[0])


## How many of item `id` are marked for the pot.
func held(id: String) -> int:
	return ids().count(id) * Dishes.amount(id) if Dishes.is_product(id) else 0


## Whether one more handful of item `id` goes in.
func can_take(id: String) -> bool:
	return Dishes.is_product(id) and bag.slots.slice(0, RESULT).has(null) \
		and game.workshop.stock().count(id) >= held(id) + Dishes.amount(id)


## A handful of stack `s` into cell `to` when it is free, else into the first that is; the cell it went into, -1 with a word
## to the player for none.
func put(s, to := -1) -> int:
	if s == null or not Dishes.is_product(s[0]):
		game.character.nag("pot", Lang.line("[the_pot_takes_products]", []) if s != null else "")
		return -1
	if not bag.slots.slice(0, RESULT).has(null):
		game.character.nag("pot", "[the_pot_is_full]")
		return -1
	if not can_take(s[0]):
		game.character.nag("pot", Lang.line("[a_handful_is_n]", [Items.title(s[0]), Dishes.amount(s[0])]))
		return -1
	var at: int = to if to >= 0 and to < RESULT and bag.slots[to] == null else bag.slots.find(null)
	bag.slots[at] = Inventory.stack(s[0], Dishes.amount(s[0]), Inventory.worn_of(s), null, Inventory.quality(s))
	return at


## What lies in cell `i` is no longer marked.
func take(i: int) -> void:
	if i < RESULT:
		bag.slots[i] = null


func clear() -> void:
	bag.slots.fill(null)
	_recipe = {}


## Stack `at` of bag `from` to slot `to` of `into`, one of the two this pot's.
func move(from, at: int, into, to: int) -> void:
	if from != bag:
		put(from.slots[at], to)
	elif into != bag:
		take(at)
	elif at < RESULT and to < RESULT:
		var s = bag.slots[at]
		bag.slots[at] = bag.slots[to]
		bag.slots[to] = s


## The pot as it is now: what is at hand no longer goes out of it, and what comes of the rest stands in its last cell. Whether
## it shows.
func refresh() -> bool:
	if box == null:
		return false
	box.visible = shown()
	if not box.visible:
		clear()
		return false
	var from = game.workshop.stock()
	var need := {}
	for i in RESULT:
		var s = bag.slots[i]
		if s != null:
			need[s[0]] = need.get(s[0], 0) + Dishes.amount(s[0])
			if from.count(s[0]) < need[s[0]]:
				need[s[0]] -= Dishes.amount(s[0])
				bag.slots[i] = null
	var in_it := ids()
	_recipe = PotCook.recipe(game.workshop, e, in_it)
	bag.slots[RESULT] = null if _recipe.is_empty() else Inventory.stack(_recipe.makes, int(_recipe.count), 0, null, Inventory.NORMAL, _recipe.get("text", ""))
	_out.disabled = in_it.is_empty()
	return true


## How many of stack `s` in slot `i` of the character's bag are in the pot: its first stacks give theirs first.
func out_of(inv, i: int) -> int:
	var s = inv.slots[i]
	var left := held(s[0]) if s != null else 0
	if left == 0:
		return 0
	for k in i:
		if inv.slots[k] != null and inv.slots[k][0] == s[0]:
			left -= int(inv.slots[k][1])
	return clampi(left, 0, int(s[1]))


## Of the things in bag `inv` those the pot takes nothing of now: item id -> true.
func idle(inv) -> Dictionary:
	var out := {}
	for s in inv.slots:
		if s != null and not out.has(s[0]) and not can_take(s[0]):
			out[s[0]] = true
	return out


# --- What it makes -----------------------------------------------------------------

## Why the bowls cannot be cooked now, "" when they can.
func why_not() -> String:
	return PotCook.why_not(game.workshop, e, _recipe)


## The pot goes on the fire; what cooks there is chosen then.
func cook() -> void:
	if _asked or _recipe.is_empty():
		return
	_asked = true
	var fire := e
	game.net.request(Protocol.POT_COOK, [Placed.key_of(fire), ids()]).then(func(v: Variant) -> void:
		_asked = false
		if v is bool and v:
			clear()
			win.let_go()
		win.refresh())


## The facts of the bowls: what the pot takes besides and how long it cooks, and what a bowl gives.
func groups() -> Array:
	if _recipe.is_empty():
		return []
	var shop = game.workshop
	var from = shop.stock()
	var takes := []
	var poured := StationLoads.poured(_recipe)
	for id: String in poured:
		takes.append([ItemIcons.of_item(id), "%d/%d" % [poured[id], from.count(id)], from.count(id) < poured[id], Items.title(id)])
	takes.append([UiStyle.icon("clock"), StationWork.wait(game, e.item, StationLoads.days_of(shop, _recipe, 1) / game.placed.blown(e)),
		false, StationWork.wait_tip(e.item)])
	if not e.lit:
		takes.append([UiStyle.icon("light"), Lang.t("[fire_is_out]"), true, "[the_batch_waits_for_the_fire]"])
	return [["[the_pot_needs]", takes], gives(_recipe.id if _recipe.has("dish") else _recipe.makes)]


## What one bowl of dish `id` (its full id) gives, a group of facts (FactChips.show_groups).
static func gives(id: String) -> Array:
	var out := [[ItemIcons.picture("food"), "+%d" % roundi(Items.food(id)), false, "[satiety]"]]
	if Items.drink(id) > 0.0:
		out.append([ItemIcons.picture("water"), "+%d" % roundi(Items.drink(id)), false, "[water]"])
	if Items.warms(id) > 0.0:
		out.append([ItemIcons.picture("thermo"), Measure.warmer(Items.warms(id)), false,
			Lang.f("[feels_warmer_for_min]", [roundi(Items.warms_time(id) / 60.0)])])
	if Items.heal(id) > 0.0:
		out.append([ItemIcons.picture("heart"), "+%d" % roundi(Items.heal(id)), false, "[health_n2]"])
	if Items.fortify(id) > 0.0:
		out.append([ItemIcons.picture("heart_gold"), "+%d" % roundi(Items.fortify(id)), false,
			Lang.f("[golden_health_for_min]", [roundi(Items.fortify_time(id) / 60.0)])])
	if Items.wakes(id) > 0.0:
		out.append([ItemIcons.picture("sleep"), "+%d" % roundi(Items.wakes(id)), false, "[energy_at_once]"])
	if Items.dish(id):
		out.append([ItemIcons.picture("hearty"), "", false, Lang.f("[a_dish_for_a_hearty_table]", [Vitals.TABLE_DISHES])])
	return ["[a_bowl_gives]", out]


## The full id of the dish of a pot cooking in slot `i` of station `inv`, "" for other work or none.
static func dish_in(inv, i: int) -> String:
	var id: String = inv.works[i].get("recipe", "") if inv.works.has(i) else ""
	return id if Dishes.OF in id else ""
