extends RefCounted
## A pot over a fire filled with whatever there is (Dishes, decision 401, line 5): which recipe the products laid into it
## make, what it lacks, and the cooking itself, which is work laid into the station like any other (StationLoads.fill).
## What is in a pot equal to a recipe the character knows how to make there is that recipe's dish; anything else is a dish
## of its own.
##
## `shop` is the character's Workshop (on a client RemoteWorkshop), `e` the fire set down, `ids` the products, each
## standing for a handful (Dishes.amount).

const Crafting := preload("res://src/shared/content/crafting.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")


## Whether a pot is hung over station `e` at all: some dish is cooked there.
static func takes(e: Dictionary) -> bool:
	return StationLoads.takes(e) and Dishes.DISHES.any(func(r: Dictionary) -> bool: return _at(r, e))


## The same for the character: they have a pot and the skill for the simplest dish.
static func open(shop, e: Dictionary) -> bool:
	if not takes(e) or not Tools.holds(shop.who.inventory, "pot"):
		return false
	return Dishes.DISHES.any(func(r: Dictionary) -> bool:
		return _at(r, e) and Crafting.level_reached({"skill": "cook", "level": r.meal.level}, shop.knowledge.skills))


static func _at(dish: Dictionary, e: Dictionary) -> bool:
	return dish.meal.at == e.item or dish.meal.at in Items.get_item(e.item).get("serves", [])


## The recipe a pot of products `ids` makes in station `e`: one of the mods' for food (not a dye) that takes just that, open to the character, else
## a dish of its own (Dishes.recipe); {} for none.
static func recipe(shop, e: Dictionary, ids: Array) -> Dictionary:
	if ids.is_empty() or ids.size() > Dishes.MOST or not ids.all(Dishes.is_product):
		return {}
	var has := Dishes.needs(ids)
	for r: Dictionary in Crafting.made_at(e.item):
		if "pot" in r.tools and Items.food(r.makes) > 0.0 and _same(r, has) and StationLoads.is_open(shop, r):
			return r
	var dish := Dishes.made_of(ids)
	return Dishes.recipe(dish.id + Dishes.OF + Dishes.text_of(ids)) if not dish.is_empty() and _at(dish, e) else {}


## Whether recipe `r` takes just the products `has` (item id -> how many), and water or not.
static func _same(r: Dictionary, has: Dictionary) -> bool:
	var left := has.duplicate()
	var poured := StationLoads.poured(r)
	for id: String in r.needs:
		if poured.has(id):
			continue
		if left.get(id, 0) != int(r.needs[id]):
			return false
		left.erase(id)
	for g: String in r.get("any", {}):
		# The kinds of a group make up its number together (two different fish).
		var n := 0
		for id: String in left.keys():
			if id in Items.in_group(g):
				n += left[id]
				left.erase(id)
		if n != int(r.any[g]):
			return false
	return left.is_empty()


## Why recipe `r` (recipe) cannot be cooked in station `e` now, for the player; "" when it can.
static func why_not(shop, e: Dictionary, r: Dictionary) -> String:
	if r.is_empty():
		return "[the_pot_is_empty]"
	if not Crafting.level_reached(r, shop.knowledge.skills):
		return Lang.line("[needs_skill]", [Skills.of_role(Crafting.skill_role(r)).title, int(r.level)])
	var short := StationLoads.why_short(shop, r)
	if short != "":
		return short
	return "" if StationLoads.has_room(shop, e, r, StationLoads.main_of(r, shop.stock())) else Lang.line("[station_full]", [Items.title(e.item)])


## Cooks a pot of products `ids` in station `e` out of the bag and the chests near; true when it stands on the fire, else the
## player is told why not.
static func cook(shop, e: Dictionary, ids: Array) -> bool:
	if not takes(e):
		return false
	var r := recipe(shop, e, ids)
	var why := why_not(shop, e, r)
	if why == "":
		var from = shop.stock()
		var n: int = StationLoads.fill(shop, e, r, 1, from, StationLoads.main_of(r, from))
		if n > 0:
			StationLoads.hand_empties(shop, r, n)
			return true
		why = Lang.line("[station_full]", [Items.title(e.item)])
	shop.who.nag("pot " + why, why)
	return false
