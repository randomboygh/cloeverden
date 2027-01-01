extends "res://src/client/ui/kit/hold_menu.gd"
## The menu of a thing a finger was held on (ThingPress; decision 293, a menu in place of a card since the user's pick of
## 2026-12-29), by the finger (HoldMenu): one set down, a raft or a boat, or what lies on the ground. In its head its picture
## and name (with its maker's) and how full it is, then a row for everything that can be done with it (`rows`): first, amber,
## what a tap does (Gathering.act_of); then a thanks to another player who set it down (Thanks); of a chest the bag spread
## over the chests near, of a fire its fuel and putting it out, of a boat its cargo (sitting in it, going ashore first), of
## one's own post the page of its land, of a case or a trophy board taking off the insect or the fish under the finger; then,
## for a thing set down, moving it in the build mode; and last, for all that goes there (Placed.goes_into_bag; the user's ask
## of 2026-12-25), taking it into the bag. One's own post there frees its land, so its row asks for a second press. What the
## land keeps from the player is not offered. A thing far off is walked up to first (Controls.do_at).

const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const StationSlots := preload("res://src/client/ui/bag/station_slots.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Thanks := preload("res://src/shared/game/people/thanks.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")

## The icon of each row but the first, and of the first by its word (Gathering.act_of; else OTHERWISE).
const ICONS := {"thank": "m_heart", "ashore": "m_off", "cargo": "chest", "land": "m_flag", "spread": "to_chest_all", "light": "m_fire",
	"feed": "m_fuel", "put_out": "m_drop", "off": "act_take", "move": "m_move", "take": "take", "unclaim": "take", "apart": "hammer"}
const TAPS := {"[take_n2]": "act_take", "[refuel_n2]": "m_fuel", "[read_n2]": "book", "[notes_n2]": "book", "[books_n2]": "book",
	"[look_at_the_card]": "eye", "[mirror_n2]": "eye", "[pick_the_beasts_n2]": "eye", "[pick_the_beast_n2]": "eye", "[go_to_sleep_n2]": "m_sleep", "[not_sleepy_n2]": "m_sleep", "[sit_down_n2]": "m_sit",
	"[put_out_n2]": "m_drop", "[light_n2]": "m_fire", "[set_on_the_table_n2]": "act_place", "[set_on_the_shelf_n2]": "act_place",
	"[hang_trophy_n2]": "act_hang", "[pin_insect_n2]": "act_hang", "[hang_the_wreath_n2]": "act_hang", "[hang_shutters_n2]": "act_hang", "[craft_n2]": "hammer", "[mark_the_land]": "m_flag",
	"[see_whose_land]": "m_flag", "[draw_water_n2]": "m_drop", "[drink_n2]": "act_drink", "[fill_n2]": "m_drop", "[pour_in_n2]": "m_drop",
	"[take_the_sap_n2]": "m_drop", "[the_sap_runs_n2]": "m_drop", "[read_the_weather_n2]": "eye", "[read_the_time_n2]": "clock"}
const OTHERWISE := "act_take"

## The thing whose menu it is (Gathering.target_at), {} while closed, and its item.
var target := {}
var _item := ""
## The thing of the menu closed last: its row is done after that.
var _was := {}


## Opens the menu of `thing` at `screen_pos` (screen pixels), the finger `finger` still down on it (-1 none).
func show_thing(thing: Dictionary, screen_pos: Vector2, finger := -1) -> void:
	target = thing
	_item = game.gathering.item_of(thing)
	open_menu(screen_pos, finger)


func close() -> void:
	super()
	if not target.is_empty():
		_was = target
	target = {}


func stands() -> bool:
	target = game.gathering.still(target, _item)
	return not target.is_empty()


# --- What it says -------------------------------------------------------------------------


func head() -> Array:
	return [picture(), title(), facts()]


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
## is, that a thing of snow melts and is not taken any more, that a trap for large beasts went off; "" with nothing to say.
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
	if Placed.melt_stage(e) > 0:
		return Lang.f("[1_is_melting_it_cant_be_taken]", [Lang.t(Items.title(e.item))])
	if e.get("sprung", false):
		return Lang.t("[cover_is_broken]" if Placed.is_pit(e) else "[snare_went_off]")
	return _full("[taken_n_of_n]", e.items) if e.items != null and not StationSlots.is_station(e) and land.may_open(e) else ""


## How long fire `e` burns on, or that it is out, and why it cannot be fed now; "" for one that burns for ever.
func _fire_words(e: Dictionary) -> String:
	var most: float = Items.get_item(e.item).fire.most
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


func rows() -> Array:
	return offers().map(func(r: Array) -> Dictionary:
		return {"id": r[0], "icon": _icon_of(r[0]), "text": r[1], "off": not r[2], "main": r[0] == "tap", "asks": r[0] == "unclaim",
			"stays": r[0] == "feed"})


func _icon_of(what: String) -> String:
	if what != "tap":
		return ICONS[what]
	if target.has("vessel"):
		return "boat"
	var word: String = game.gathering.act_of(target)[1]
	return "act_open" if word in ["[open]", "[close_n2]"] else TAPS.get(word, OTHERWISE)


## What can be done with the thing: [what (_do), the row's words, whether it can be done now] each.
func offers() -> Array:
	var out := []
	if target.has("vessel") and target.vessel == game.character.vessel:
		# Sitting in it: nobody takes it up or gets in.
		out.append(["ashore", "[leave_the_boat]", true])
		if not game.boats.store_of(target.vessel).is_empty():
			out.append(["cargo", "[open_the_cargo]", true])
		return out
	var act: Array = game.gathering.act_of(target)
	# A straw dummy is struck by a press of its own (Controls.tap).
	if act[1] != "" and not (target.has("prop") and Placed.trains(target.prop) and not Placed.is_target(target.prop)):
		var word := Lang.capital(act[1])
		if act[1] == "[take_n2]" and target.has("prop") and not target.has("top"):
			# A rope and a ball go into the bag by a tap; of a straw target it takes what stuck in it, the target goes by a button
			# of its own.
			word = Lang.t("[take_what_stuck]" if Placed.is_target(target.prop) else "[take_into_the_bag]")
		# On a table it is done to what stands there: a candle, a jug.
		out.append(["tap", Lang.f("%s: %s", [word, act[0]]) if act[0] != title() else word, act[2]])
	if target.has("prop") and game.thanks.may(target.prop):
		var done: bool = game.thanks.done(target.prop)
		out.append(["thank", "[thanks_said]" if done else "[say_thanks_for_the_bridge]" if Thanks.on_bridge(game.world, target.prop) \
			else "[say_thanks]", not done])
	if target.has("vessel"):
		if not game.boats.store_of(target.vessel).is_empty():
			out.append(["cargo", "[open_the_cargo]", true])
		out.append(["take", "[take_the_vessel_into_the_bag]", game.others.riding_near(target.at, WorldData.CELL) == 0])
	elif target.has("prop"):
		_rows_of(target.prop, out)
	elif Notes.is_note(_item):
		# One lying there is read by a tap.
		out.append(["take", "[take_into_the_bag]", true])
	return out


## Adds to `out` (offers) what can be done with placed thing `e` besides what a tap does.
func _rows_of(e: Dictionary, out: Array) -> void:
	var land = game.land
	var item := Items.get_item(e.item)
	# Not of the start's camp either, which is everyone's.
	var builds: bool = land.may_build_on(Placed.key_of(e))
	if item.get("claims", false):
		var claim: Dictionary = land.claim_of_post(e)
		if land.own(claim):
			out.append(["land", "[rights_and_colour]", true])
		# A land's post is taken by its owner alone, as on that land's page, one that marks no land by whoever builds there.
		if builds and claim.is_empty():
			out.append(["take", "[take_into_the_bag]", true])
		elif builds and claim.by == land.me():
			out.append(["unclaim", "[take_the_post_frees_the_land]", true])
		return
	if Items.is_chest(e.item) and land.may_open(e):
		out.append(["spread", "[spread_the_bag]", game.hud.may_spread()])
	if Placed.is_fire(e):
		if not e.lit:
			out.append(["light", "[light_it_charcoal]" if item.get("fire", {}).get("hot", false) else "[light_it_a_branch_or]", _has_fuel(e)])
		elif item.fire.most > 0.0:
			out.append(["feed", "[add_fuel]", _has_fuel(e) and item.fire.most - e.fuel >= Placed.FUEL_ROOM])
		if e.lit and builds:
			out.append(["put_out", "[put_out_the_fire]", true])
	if builds and target.has("pin") and not Placed.find_in(e, target.pin).is_empty():
		out.append(["off", Lang.capital("[take_the_fish_out_n2]" if Placed.is_tank(e) else "[take_trophy_n2]" if Placed.is_trophy_board(e) or Specimens.of_beast(Placed.find_in(e, target.pin)[0]) else "[unpin_insect_n2]"), true])
	if ZipLine.is_post(e) and ZipLine.is_strung(e):
		# The post stays put while a rope is on it (Placed.take_up).
		if builds:
			out.append(["unstring", "[take_the_rope_off]", true])
		return
	if builds and Placed.movable(e):
		out.append(["move", "[move_the_thing]", true])
	if Placed.is_lair(e):
		# Nobody carries it: an empty one is dug away with a shovel (Placed.take_up says why not).
		if builds:
			out.append(["take", "[clear_the_web]" if float(Items.get_item(e.item).get("web", {}).get("share", 0.0)) > 0.0 else "[dig_it_away]", true])
		return
	if e.get("sprung", false) and Placed.is_pit(e):
		if builds:
			out.append(["take", "[clear_it_away]", true])
		return
	if not Placed.goes_into_bag(e):
		if builds and Placed.is_fire(e) and not e.lit:
			out.append(["apart", "[take_the_campfire_apart]", true])
	elif not (Placed.is_rope(e) or Placed.is_ball(e)) and (builds or Placed.is_note(e) and Notes.read(e.get("text", "")).by == land.me()):
		# (A rope and a ball a tap takes; one's own note comes down wherever it hangs.) Not a hearth while it burns, nor a
		# thing of snow that melts.
		out.append(["take", "[take_into_the_bag]", not (Placed.is_fire(e) and e.lit) and Placed.melt_stage(e) == 0])


# --- What its rows do --------------------------------------------------------------------


func act(what: String) -> void:
	var thing := target if not target.is_empty() else _was
	game.controls.do_at(thing, _do.bind(what, thing, _item))


## Does `what` with `thing` of item `id`, the hands at it now.
func _do(what: String, thing: Dictionary, id: String) -> void:
	thing = game.gathering.still(thing, id)
	if thing.is_empty():
		return
	match what:
		"tap":
			game.controls.use_thing(thing)
		"ashore":
			game.net.request(Protocol.VESSEL_JUMP, [])
		"thank":
			game.thanks.say(thing.prop)
		"spread":
			game.hud.spread_bag()
		"cargo":
			game.hud.open_store(game.boats.store_of(thing.vessel))
		"land":
			game.hud.open_land(thing.prop)
		"move":
			game.build.arrange(thing.prop)
		"take", "unclaim":
			if thing.has("vessel"):
				game.net.request(Protocol.VESSEL_TAKE, [thing.vessel])
			elif thing.has("drop"):
				game.net.request(Protocol.GATHER, [{"drop": thing.drop}])
			else:
				game.net.request(Protocol.PROP_TAKE, [thing.prop.key, id])
		"unstring":
			game.net.request(Protocol.ZIP_TAKE, [thing.prop.key])
		"off":
			game.net.request(Protocol.PIN_TAP, [thing.prop.key, thing.pin])
		"feed", "light", "put_out":
			game.net.request(Protocol.PROP_FIRE, [thing.prop.key, what != "put_out"])
		"apart":
			game.net.request(Protocol.PROP_DESTROY, [thing.prop.key])
