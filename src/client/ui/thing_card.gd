extends "res://src/client/ui/tap_card.gd"
## The card of a thing a finger was held on (ThingPress; decision 293, the user's pick of 2026-12-25), over the finger (TapCard):
## one set down, a raft or a boat, or what lies on the ground. In its head its picture and name (with its maker's), under it how
## full it is, then a button across the card for everything that can be done with it (`rows`): first what a tap does
## (Gathering.act_of); then of a chest the bag spread over the chests near, of a fire its fuel and putting it out, of a boat
## its cargo and taking it into the bag, of one's own post the page of its land; and last, for a thing set down, moving it in
## the build mode, or, for one that stands only where it was built (a fence, a ladder), taking it into the bag. What the land
## keeps from the player is not offered. A thing far off is walked up to first (Controls.do_at).
## It is written anew as the thing changes, and closes by itself after SHOW_TIME seconds, by its buttons, by the next tap on
## the world, as a mode or a window opens, or when the thing is gone.

const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const StationSlots := preload("res://src/client/ui/station_slots.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## Seconds the card shows, and how often the thing is looked at again, ms.
const SHOW_TIME := 10.0
const LOOK_EVERY := 500

## The thing whose card it is (Gathering.target_at), {} while closed, and its item.
var target := {}
var _item := ""
var _looked_at := 0
## What the card is made for: its buttons (the first word of each of `rows`), and whether there is a line over them.
var _made_for := []
var _buttons: Array[Button] = []


## Opens the card of `thing` over `screen_pos` (screen pixels).
func show_thing(thing: Dictionary, screen_pos: Vector2) -> void:
	target = thing
	_item = game.gathering.item_of(thing)
	_made_for = []
	_write()
	_open(screen_pos, SHOW_TIME)


func close() -> void:
	super()
	target = {}


func _process(delta: float) -> void:
	super(delta)
	if not visible or Time.get_ticks_msec() - _looked_at < LOOK_EVERY:
		return
	target = game.gathering.still(target, _item)
	if target.is_empty() or game.controls.mode().on:
		close()
	else:
		_write()


## Says what the thing is and what can be done with it now. The card is made anew only when it has other buttons: a finger may
## be on one.
func _write() -> void:
	_looked_at = Time.get_ticks_msec()
	var now := rows()
	var line := facts()
	var made_for := now.map(func(r: Array) -> String: return r[0]) + [line != ""]
	if made_for != _made_for:
		_made_for = made_for
		_clear()
		card = AskCard.new(picture(), title(), line)
		add_child(card)
		_buttons.clear()
		for r: Array in now:
			_buttons.append(card.action(r[1], _press.bind(r[0])))
		if visible:
			card.minimum_size_changed.connect(_fit)
			_fit()
	for i in now.size():
		_buttons[i].text = now[i][1]
		_buttons[i].disabled = not now[i][2]
	card.head().text = title()
	if line != "":
		card.sub().text = line


# --- What it says -------------------------------------------------------------------------


## The thing's name, with its maker's; how many of them lie there. Of a table the table's, whatever stands on it.
func title() -> String:
	return game.gathering.act_of({"prop": target.prop} if target.has("top") or target.has("pin") else target)[0]


## Its picture as in the bag: in the colours of its dye.
func picture() -> Texture2D:
	if _item == Items.SACK:
		return ItemIcons.picture("sack")
	var dye: String = target.prop.get("text", "") if target.has("prop") and Items.dyeable(_item) else ""
	return ItemIcons.dyed(_item, dye) if dye != "" else ItemIcons.of_item(_item)


## The line under the name: how many slots of a store or a cargo are taken, how long a fire burns on, whose a boundary post
## is; "" with nothing to say.
func facts() -> String:
	if target.has("vessel"):
		var store: Dictionary = game.boats.store_of(target.vessel)
		return _full("[cargo_n_of_n]", store.items) if not store.is_empty() else ""
	if not target.has("prop"):
		return ""
	var e: Dictionary = target.prop
	var land = game.land
	if Items.get_item(e.item).get("claims", false):
		var claim: Dictionary = land.copy.claim_at(e.cell)
		return "" if claim.is_empty() or land.is_own_post(e) else Lang.f("[owner_s]", [claim.get("name", "")])
	if Placed.is_fire(e):
		return _fire_words(e)
	return _full("[taken_n_of_n]", e.items) if e.items != null and not StationSlots.is_station(e) and land.may_open(e) else ""


## How long fire `e` burns on, or that it is out, and why it cannot be fed now; "" for one that burns for ever.
func _fire_words(e: Dictionary) -> String:
	var most: float = Items.get_item(e.item).fuel_max
	if e.lit and most <= 0.0:
		return ""
	var left := roundi(e.fuel)
	var out := Lang.f("[burns_on_for]", [left / 60, left % 60]) if e.lit else Lang.t("[the_fire_is_out]")
	if e.lit and most - e.fuel < Placed.FUEL_ROOM:
		return out + Lang.t("[full]")
	return out + ("" if _has_fuel(e) else Lang.t("[no_fuel_in_the_bag]"))


## Whether the bag or a chest near has a thing fire `e` burns.
func _has_fuel(e: Dictionary) -> bool:
	return Items.fuel_in(game.workshop.stock(), e.item) != ""


## `words` with how many slots of `store` (an Inventory) are taken and how many it has.
static func _full(words: String, store) -> String:
	return Lang.f(words, [store.slots.filter(func(s) -> bool: return s != null).size(), store.slots.size()])


## What can be done with the thing: [what (_do), the button's words, whether it can be done now] each.
func rows() -> Array:
	var out := []
	var act: Array = game.gathering.act_of(target)
	# A straw dummy is struck by a press of its own (Controls.tap).
	if act[1] != "" and not (target.has("prop") and Placed.trains(target.prop) and not Placed.is_target(target.prop)):
		var word := Lang.capital(act[1])
		# On a table it is done to what stands there: a candle, a jug.
		out.append(["tap", Lang.f("%s: %s", [word, act[0]]) if act[0] != title() else word, act[2]])
	if target.has("vessel"):
		if not game.boats.store_of(target.vessel).is_empty():
			out.append(["cargo", "[open_the_cargo]", true])
		out.append(["take", "[take_the_vessel_into_the_bag]", game.others.riding_near(target.at, WorldData.CELL) == 0])
	elif target.has("prop"):
		_rows_of(target.prop, out)
	return out


## Adds to `out` (rows) what can be done with placed thing `e` besides what a tap does.
func _rows_of(e: Dictionary, out: Array) -> void:
	var land = game.land
	var item := Items.get_item(e.item)
	# Not of the start's camp either, which is everyone's.
	var builds: bool = land.may_build_on(e.cell)
	if item.get("claims", false):
		if land.is_own_post(e):
			out.append(["land", "[rights_and_colour]", true])
		return
	if Items.is_chest(e.item) and land.may_open(e):
		out.append(["spread", "[spread_the_bag]", game.hud.may_spread()])
	if Placed.is_fire(e):
		if not e.lit:
			out.append(["light", "[light_it_charcoal]" if item.get("hot_fuel", false) else "[light_it_a_branch_or]", _has_fuel(e)])
		elif item.fuel_max > 0.0:
			out.append(["feed", "[add_fuel]", _has_fuel(e) and item.fuel_max - e.fuel >= Placed.FUEL_ROOM])
		if e.lit and builds:
			out.append(["put_out", "[put_out_the_fire]", true])
	if not builds:
		return
	if target.has("pin") and not Placed.find_in(e, target.pin).is_empty():
		out.append(["off", Lang.capital("[take_trophy_n2]" if Placed.is_trophy_board(e) else "[unpin_insect_n2]"), true])
	if Placed.movable(e):
		out.append(["move", "[move_the_thing]", true])
	elif Placed.is_fire(e):
		# A campfire goes into no bag.
		if not e.lit:
			out.append(["apart", "[take_the_campfire_apart]", true])
	elif not (Placed.is_rope(e) or Placed.is_ball(e) or Placed.is_grave(e)):
		# A rope and a ball a tap takes, a cross nobody.
		out.append(["take", "[take_into_the_bag]", true])


# --- What its buttons do --------------------------------------------------------------------


## Button `what` (rows) pressed. The card stays only for the fire's fuel, given a piece at a time.
func _press(what: String) -> void:
	var thing := target
	var id := _item
	if what != "feed":
		close()
	game.controls.do_at(thing, _do.bind(what, thing, id))


## Does `what` with `thing` of item `id`, the hands at it now.
func _do(what: String, thing: Dictionary, id: String) -> void:
	thing = game.gathering.still(thing, id)
	if thing.is_empty():
		return
	match what:
		"tap":
			game.controls.use_thing(thing)
		"spread":
			game.hud.spread_bag()
		"cargo":
			game.hud.open_store(game.boats.store_of(thing.vessel))
		"land":
			game.hud.open_land(thing.prop)
		"move":
			game.build.arrange(thing.prop)
		"take":
			if thing.has("vessel"):
				game.net.request(Protocol.VESSEL_TAKE, [thing.vessel])
			else:
				game.net.request(Protocol.PROP_TAKE, [thing.prop.cell])
		"off":
			game.net.request(Protocol.PIN_TAP, [thing.prop.cell, thing.pin])
		"feed", "light", "put_out":
			game.net.request(Protocol.PROP_FIRE, [thing.prop.cell, what != "put_out"])
		"apart":
			game.net.request(Protocol.PROP_DESTROY, [thing.prop.cell])
