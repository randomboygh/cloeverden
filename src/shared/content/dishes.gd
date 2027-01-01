extends RefCounted
## Cooking out of anything (decision 401, line 5): the dishes a pot makes of up to MOST products, whatever they are, and
## what each gives. A product is an item with a `pot` (its kind, a record of `pot_kinds`), a dish one with `meal.made`; which
## dish comes of a pot and what it is worth follows from what is in it, by the numbers of the kinds, and is known before it
## is cooked (docs/systems/crafting/own-dish.md).
##
## A bowl keeps what it is of in its slot's own text (Inventory.text_of): the products' ids, sorted, with commas (`text_of`),
## so equal bowls stack. Whoever asks what such a bowl gives asks by its full id, `<dish>#<text>` (`id_of`): the registries
## of items and recipes know those too (Items.get_item, Crafting.get_recipe), each made here of the dish's record.
##
## It reads the records alone (Content), never the registries, as those load it.

const Content := preload("res://src/shared/content/content.gd")

## The most products a pot takes (each a handful, `pot.amount`).
const MOST := 4
## Between a dish's id and what it is of, in its full id; between the products.
const OF := "#"
const AND := ","
## Each further kind of product makes the dish this much more filling.
const VARIETY := 0.1
## The most golden health a bowl gives.
const FORTIFY_MOST := 20.0
## How many records of full ids are kept (_kept).
const KEEP := 128

## Products, item id -> its record; the kinds, id -> its record; the dishes' records, the pickiest first (`meal.rank`),
## and by id.
static var PRODUCTS := {}
static var KINDS := {}
static var DISHES: Array = []
static var DISH := {}

## Full id -> its record, of items and of recipes, each made when first asked for.
static var _kept := {}
static var _kept_recipes := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	PRODUCTS = {}
	KINDS = {}
	DISHES = []
	DISH = {}
	_kept = {}
	_kept_recipes = {}
	for r: Dictionary in Content.records("pot_kinds"):
		KINDS[r.id] = r
	for r: Dictionary in Content.records("items"):
		if KINDS.has(r.get("pot", {}).get("kind", "")):
			PRODUCTS[r.id] = r
		if r.get("meal", {}).get("made", false):
			DISHES.append(r)
			DISH[r.id] = r
	DISHES.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.meal.rank < b.meal.rank or a.meal.rank == b.meal.rank and a.id < b.id)


## Whether item `id` goes into a pot.
static func is_product(id: String) -> bool:
	return PRODUCTS.has(id)


## How many of product `id` go in at once.
static func amount(id: String) -> int:
	return int(PRODUCTS[id].pot.amount)


# --- What is in a pot ---------------------------------------------------------------

## The products `ids` as a bowl's text; what is no product (any more) is left out, and what is past MOST.
static func text_of(ids: Array) -> String:
	var out: Array = ids.map(func(id: Variant) -> String: return Content.canon("items", str(id))).filter(is_product)
	out.resize(mini(out.size(), MOST))
	out.sort()
	return AND.join(out)


## The products a bowl's text `text` names, those there still are.
static func ids_in(text: String) -> Array:
	return Array(text_of(Array(text.split(AND, false))).split(AND, false))


## The full id of item `id` whose slot says `text`: with what it is of when it is a dish of a pot, else as it is.
static func id_of(id: String, text: String) -> String:
	if text == "" or not is_dish(id):
		return id
	var of := text_of(Array(text.split(AND, false)))
	return id + OF + of if of != "" else id


## Whether item `id` is a dish of a pot.
static func is_dish(id: String) -> bool:
	return DISH.has(id)


## The dish the products `ids` make: the first whose `meal.has` and `meal.tastes` are all among them; {} for none.
static func made_of(ids: Array) -> Dictionary:
	var has := {}
	for id: String in ids:
		var kind: Dictionary = KINDS[PRODUCTS[id].pot.kind]
		has[kind.id] = true
		has[kind.taste] = true
	if has.is_empty():
		return {}
	var there := func(what: String) -> bool: return has.has(what)
	for r: Dictionary in DISHES:
		if r.meal.has.all(there) and r.meal.tastes.all(there):
			return r
	return {}


## How many of each product `ids` take, item id -> count, the one the dish is of above all first (its kind's `order`).
static func needs(ids: Array) -> Dictionary:
	var order := func(id: String) -> int: return KINDS[PRODUCTS[id].pot.kind].order
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool:
		return order.call(a) < order.call(b) or order.call(a) == order.call(b) and a < b)
	var out := {}
	for id: String in sorted:
		out[id] = out.get(id, 0) + amount(id)
	return out


# --- The records of full ids --------------------------------------------------------

## The record of the item of full id `id` (id_of): the dish's with what this bowl gives in it; {} for no such.
static func item(id: String) -> Dictionary:
	return _keep(_kept, id, _item)


## The recipe of full id `id`, as one of the mods' (`dish` the dish's own id, `text` what its bowls say); {} for what those
## products do not make.
static func recipe(id: String) -> Dictionary:
	return _keep(_kept_recipes, id, _recipe)


static func _keep(kept: Dictionary, id: String, make: Callable) -> Dictionary:
	if not OF in id:
		return {}
	if not kept.has(id):
		# Ids come over the net too: no more are kept than a few windows show.
		if kept.size() >= KEEP:
			kept.clear()
		kept[id] = make.call(id)
	return kept[id]


static func _item(id: String) -> Dictionary:
	var base: Dictionary = DISH.get(id.get_slice(OF, 0), {})
	var ids := ids_in(id.get_slice(OF, 1))
	if base.is_empty() or ids.is_empty():
		return base
	var out := base.duplicate()
	var kinds := {}
	var sum := {"food": 0.0, "heal": 0.0, "fortify": 0.0, "wakes": 0.0, "warms": float(base.warms), "drink": float(base.drink)}
	for one: String in ids:
		var r: Dictionary = PRODUCTS[one]
		var kind: Dictionary = KINDS[r.pot.kind]
		kinds[kind.id] = true
		sum.food += (float(r.pot.food) if float(r.pot.food) > 0.0 else float(r.food)) * int(r.pot.amount) * float(kind.food)
		for give: String in ["heal", "fortify", "wakes", "warms", "drink"]:
			sum[give] += float(kind[give])
	out.food = maxf(1.0, roundf(sum.food * (1.0 + VARIETY * (kinds.size() - 1)) * float(base.meal.share) / int(base.meal.bowls)))
	out.heal = sum.heal
	out.fortify = minf(FORTIFY_MOST, sum.fortify)
	out.wakes = sum.wakes
	out.warms = sum.warms
	out.drink = sum.drink
	return out


static func _recipe(id: String) -> Dictionary:
	var of := id.get_slice(OF, 1)
	var ids := ids_in(of)
	var dish := made_of(ids)
	if dish.is_empty() or id != dish.id + OF + AND.join(ids):
		return {}
	var takes := needs(ids)
	var also := []
	var water: Dictionary = {}
	for r: Dictionary in Content.records("items"):
		if r.id == dish.meal.water:
			water = r
	if not water.is_empty():
		takes[water.id] = takes.get(water.id, 0) + 1
		if water.empties_to != "":
			also.append({"item": water.empties_to, "count": 1, "chance": 1.0})
	return {"id": id, "title": dish.title, "makes": dish.id, "count": int(dish.meal.bowls), "also": also, "needs": takes, "any": {},
		"main": "", "boils_off": 0.0, "at": dish.meal.at, "tools": ["pot"], "wear": 0, "process": "cook", "seasons": [],
		"time": float(dish.meal.time), "quality_cap": 100, "skill": "cook", "level": int(dish.meal.level), "was": [], "description": "",
		"tags": [], "provisional": [], "dish": dish.id, "text": of, &"mod": dish.get("mod", ""), &"bundle": dish.get("bundle", "")}


## What is wrong with the records, for the validator: a pot must make something of any product.
static func check() -> PackedStringArray:
	var out := PackedStringArray()
	if DISHES.is_empty():
		return out
	for id: String in PRODUCTS:
		if made_of([id]).is_empty():
			out.append("items %s: no dish (meal.made) comes of it alone" % id)
		elif float(PRODUCTS[id].food) <= 0.0 and float(PRODUCTS[id].pot.food) <= 0.0:
			out.append("items %s: goes into a pot but feeds nobody (food, pot.food)" % id)
	return out
