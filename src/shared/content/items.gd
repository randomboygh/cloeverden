extends RefCounted
## Items: what a bag holds and what lies on the ground, read from
## `content/*/data/items.yaml` (see Content). An item is known by its id
## (`resources:branch`); a stack of items is an id and a count. Cells give an item when
## dug (the material's `item`) and an item with `place` puts that material back.

const Content := preload("res://src/shared/content/content.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## What lies on the ground where someone died: a sack with their things, not an item.
const SACK := "sack"
## The quality (1..100) of a thing nothing has said otherwise of (Inventory.quality).
const NORMAL_QUALITY := 50

## id -> record from the data files: id, title, weight (kg), stack, food, heal, place (a
## material id or ""), model, icon, sprite, anim, hands.
static var BY_ID := {}
## Item ids in the order of the data files.
static var IDS: PackedStringArray = []
## By material index: the item a dug cell gives ("" none), and the item that places
## the material ("" none).
static var dug: PackedStringArray = []
static var placed_by: PackedStringArray = []
## The name of each tool class the items have, for hints (see tool_title).
static var TOOL_TITLES := {}
## The items of each group (an item's `groups`: fish, berries), in the order loaded, by the group's word;
## a recipe's `any` takes any of them (Crafting).
static var GROUPS := {}
## The item that stands for each category (see of_category), found when first asked.
static var _first_of := {}
## The items that ferment into each item (a wort into kvass, a young cheese into a ripe one): its id -> their ids.
static var _ferments_from := {}

## The kinds of items the bag and the craft tab sort and filter by, in their order,
## with their names; an item's kind follows from what it does (see category).
## In the order the bag sorts by kind and the craft tab lists recipes: by how much they
## matter to play (user 2026-12-01), tools and stations first, decor last.
const CATEGORIES := {"tools": "[tools]", "stations": "[stations]", "materials": "[materials]", "food": "[food]",
	"heal": "[healing]", "light": "[light]", "gear": "[clothes_and_bags]", "plants": "[planting]",
	"blocks": "[blocks]", "building": "[construction]", "furniture": "[furniture]", "decor": "[decor]",
	"music": "[music]"}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	BY_ID = {}
	IDS = []
	_first_of = {}
	for r in Content.records("items"):
		BY_ID[r.id] = r
		IDS.append(r.id)
	dug = []
	placed_by = []
	dug.resize(Mat.COUNT)
	placed_by.resize(Mat.COUNT)
	for m in Mat.COUNT:
		dug[m] = Mat.RECORDS[m].item
	for id in IDS:
		var place: String = BY_ID[id].place
		if place != "":
			var m := Mat.index(place)
			if m >= 0 and placed_by[m] == "":
				placed_by[m] = id
	_tree_crops()
	TOOL_TITLES = {}
	for id in IDS:
		var kind: String = BY_ID[id].tool
		if kind != "none":
			TOOL_TITLES[kind] = "[tool.%s]" % kind
	GROUPS = {}
	for id in IDS:
		for g: String in BY_ID[id].groups:
			if not GROUPS.has(g):
				GROUPS[g] = []
			GROUPS[g].append(id)
	_ferments_from = {}
	for id in IDS:
		var into := ferments_to(id)
		if into != "":
			_ferments_from.get_or_add(into, []).append(id)


## Gives each tree's seed (an item with `tree`) without a `crop` the sapling plant it is planted as: the
## sapling of its species, else one of a species with the same leaves (it looks alike while small; the
## sapling's record keeps the species, ActionsFarm.sow); none without a sapling plant at all.
static func _tree_crops() -> void:
	var leaves := {}
	for t: Dictionary in Content.records("trees"):
		leaves[t.id] = t.get("leaves", "")
	var own := {}
	var alike := {}
	for p: Dictionary in Content.records("plants"):
		if p.get("kind", "") == "sapling" and p.get("tree", "") != "":
			if not own.has(p.tree):
				own[p.tree] = p.id
			if not alike.has(leaves.get(p.tree, "")):
				alike[leaves.get(p.tree, "")] = p.id
	for id in IDS:
		var r: Dictionary = BY_ID[id]
		if r.get("tree", "") != "" and r.get("crop", "") == "":
			r.crop = own.get(r.tree, alike.get(leaves.get(r.tree, ""), ""))


## The record of item `id`; a bare name is taken as a core item (the campfire). Empty if
## there is no such item.
static func get_item(id: String) -> Dictionary:
	# (A dish of a pot by its full id, which says what it is of: Dishes.)
	var r: Variant = BY_ID.get(Content.qualify(id, "core"))
	return r if r != null else Dishes.item(id)


## Item id `id` as it is called now: an id from an old save by the `was` of the items
## (see Content.canon), any other as it is.
static func canon(id: String) -> String:
	return Content.canon("items", id)


## How many of the item an old save's `n` of item `id` become now: the `was_count` of
## the item whose `was` names it (old oars are planks: 3 each), else `n` itself. An old id
## of the same name (`tools:planks` for `materials:planks`, a thing moved to another mod)
## is the same thing: one for one.
static func canon_count(id: String, n: int) -> int:
	var now := canon(id)
	if now == id or now.get_slice(":", 1) == id.get_slice(":", 1):
		return n
	return n * int(get_item(now).get("was_count", 1))


## The id of the first item in bag `inv` (or a Stock) that lights fire `fire` (an item id; "" any fire)
## (see feeds), "" when it has none.
static func fuel_in(inv, fire := "") -> String:
	for id in IDS:
		if feeds(id, fire) and inv.count(id) > 0:
			return id
	return ""


## True when item `id` is fuel (`fuel`) fire `fire` burns (an item id; "" any fire): a fire
## with `fire.hot` (a forge) burns only hot fuel (`hot`: charcoal), any while no loaded
## item is hot.
static func feeds(id: String, fire := "") -> bool:
	if not BY_ID.has(id) or not BY_ID[id].fuel:
		return false
	if fire == "" or BY_ID[id].hot or not get_item(fire).get("fire", {}).get("hot", false):
		return true
	for other in IDS:
		if BY_ID[other].fuel and BY_ID[other].hot:
			return false
	return true


static func has(id: String) -> bool:
	return BY_ID.has(Content.qualify(id, "core"))


## The id of the first item placed as a `prop` of `kind` (a chest, a workbench), "" when
## no loaded mod has one.
static func with_prop(kind: String) -> String:
	return _first("prop", kind)


## The ids of the items with `grave` (the marks set where a death's sack was: crosses,
## headstones, cairns, Placed.put_grave), in load order; empty for none.
static func graves() -> Array[String]:
	var out: Array[String] = []
	for id in IDS:
		if BY_ID[id].get("grave", false):
			out.append(id)
	return out


## The ids of the items a storm washes up on the shore (`washes_up`, Storms), in load
## order; empty for none.
static func washed_up() -> Array[String]:
	var out: Array[String] = []
	for id in IDS:
		if float(BY_ID[id].get("washes_up", 0.0)) > 0.0:
			out.append(id)
	return out


## The ids of the items that now and then fall off a tree shaken in leaf (`shaken_off`, a wasp nest,
## ActionsGather._from_tree), in load order; empty for none.
static func shaken_off() -> Array[String]:
	var out: Array[String] = []
	for id in IDS:
		if float(BY_ID[id].get("shaken_off", 0.0)) > 0.0:
			out.append(id)
	return out


## The items a tree burnt down by a forest fire leaves by its stump, id -> how many
## (`after_fire`, Wildfire), in load order.
static func after_fire() -> Dictionary:
	var out := {}
	for id in IDS:
		if int(BY_ID[id].get("after_fire", 0)) > 0:
			out[id] = int(BY_ID[id].after_fire)
	return out


## The id of the simplest item used as a `tool` of `kind` (an axe, a pickaxe) with a power of `power` at least: the
## weakest, of equals the one worn out soonest (steel before steel with an ivory handle), then the first loaded; "" for none.
static func with_tool(kind: String, power := 0) -> String:
	var out := ""
	var least := Vector2i.ZERO
	for id: String in IDS:
		var item: Dictionary = BY_ID[id]
		if item.get("tool", "none") != kind or int(item.get("power", 0)) < power:
			continue
		var strong := Vector2i(int(item.get("power", 0)), int(item.get("durability", 0)))
		if out == "" or strong < least:
			out = id
			least = strong
	return out


## The name of tool class `kind` for a hint («Needs a tool: axe»): the phrase
## `[tool.<kind>]` of the lang files (a mod with a class of its own brings it); the class
## itself when no item is one.
static func tool_title(kind: String) -> String:
	return TOOL_TITLES.get(kind, kind)


## The items of group `g` (fish, berries), in the order loaded; none when no loaded item is one.
static func in_group(g: String) -> Array:
	return GROUPS.get(g, [])


## The instrument each track of a melody sounds on (items' `instrument`): {track: item}, the one the track is named for (a
## pipe, not an ivory flute that plays its part), else the first loaded.
static func by_track() -> Dictionary:
	var out := {}
	for id: String in IDS:
		var t: String = BY_ID[id].get("instrument", {}).get("kind", "")
		if t != "" and BY_ID[id].get("instrument", {}).get("sound", "") != "" and (not out.has(t) or id.get_slice(":", 1) == t):
			out[t] = id
	return out


## The name of group `g` for the player («any fish»): the phrase `[group.<g>]` of the lang files (a mod
## with a group of its own brings it).
static func group_title(g: String) -> String:
	return "[group.%s]" % g


## Whether item `id` is a station: set down in the world (a `prop`), storing nothing (but
## what is laid into it to be made by itself, `alone`), claiming no land, no bed
## (`bedding`, slept in), no stairs (`steps`), door, window, fence or ladder, no cup on a
## trunk (`taps`) and no `ball`.
static func is_station(id: String) -> bool:
	var item := get_item(id)
	return item.get("prop", "none") != "none" and (item.get("storage", 0) == 0 or alone(id) > 0.0) \
		and not item.get("claims", false) and int(item.get("taps", 0)) == 0 and float(item.get("climbs", 0.0)) <= 0.0 and item.get("ball", 0.0) <= 0.0 \
		and item.get("bedding", 1.0) <= 1.0 and not item.get("steps", false) \
		and not item.get("door", false) and not item.get("window", false) and not item.get("furniture", false) \
		and not item.get("fence", false) and not item.get("ladder", false)


## How many times its recipe's time the work laid into station `id` takes in game time (`alone`: a kiln, a
## forge, a bloomery, a drying rack, a smokehouse, a compost bin work only by themselves), 0 for a station
## worked at by the one making, standing by it.
static func alone(id: String) -> float:
	return float(get_item(id).get("alone", 0.0)) if int(get_item(id).get("storage", 0)) > 0 else 0.0


## The most `alone` of a quick station.
const QUICK := 3.0


## Whether station `id` works by itself quickly (`alone` QUICK at most): what is laid into a campfire or a fireplace is
## done while one waits by it, so it goes on each second and its time is told in seconds of play, not in game hours.
static func quick(id: String) -> bool:
	return alone(id) > 0.0 and alone(id) <= QUICK


## The fields of an item that make a thing that stores more than a chest: a station that works by itself
## (`alone`), a barrel that ferments and a cheese press, a hive, a trap or a snare, a trap in the water, a box
## anyone opens, a feeder, a nest or a coop of the yard.
const MORE_THAN_CHEST := ["alone", "brews", "hive.days", "trap", "fish_trap.chance", "night_catch.item", "open_to_all", "feeder", "nest",
	"coop"]


## Whether item `id` is an ordinary chest: set down in the world, it stores things and does nothing
## else (a chest, a cupboard, a barrel, a safe, a cellar bin; none of MORE_THAN_CHEST). Only into
## such ones things go without the player naming the store (Placed.stores_near, decision 236).
static func is_chest(id: String) -> bool:
	var item := get_item(id)
	for field: String in MORE_THAN_CHEST:
		if Content.value(item, field):
			return false
	return item.get("prop", "none") != "none" and int(item.get("storage", 0)) > 0


## Whether item `id` is set down in the build mode (the palette's «Интерьер», decision of
## 2026-11-06): every thing set down (a `prop`): doors, windows, stairs, furniture, beds,
## chests, stations, the campfire, a fireplace, a boundary post. Taken up there too.
static func is_interior(id: String) -> bool:
	return get_item(id).get("prop", "none") != "none"


## The most slots a thing set down holds (`storage`), 0 when none stores.
static func most_storage() -> int:
	var most := 0
	for id in IDS:
		most = maxi(most, BY_ID[id].storage)
	return most


## A full kit for playtests («Выдать инструменты»): the strongest item of each tool
## class (by `power`, then `durability`) in the order the classes first come, the
## brightest light carried in the hand and the bag on the back with the most slots.
static func best_kit() -> PackedStringArray:
	var best := {}
	var light := ""
	var bag := ""
	for id in IDS:
		var it: Dictionary = BY_ID[id]
		if it.tool != "none":
			var was: String = best.get(it.tool, "")
			if was == "" or [it.power, it.durability] > [BY_ID[was].power, BY_ID[was].durability]:
				best[it.tool] = id
		elif it.light > 0.0 and it.prop == "none" and (light == "" or it.light > BY_ID[light].light):
			light = id
		elif it.wear_on == "back" and (bag == "" or it.bag_slots > BY_ID[bag].bag_slots):
			bag = id
	var out := PackedStringArray(best.values())
	for id in [light, bag]:
		if id != "":
			out.append(id)
	return out


## The id of the item that stands for `category` (see category): the first of it marked
## `tab_icon`, else its first; "" for none.
static func of_category(category: String) -> String:
	if not _first_of.has(category):
		_first_of[category] = ""
		for id in IDS:
			if category(id) == category:
				if _first_of[category] == "":
					_first_of[category] = id
				if BY_ID[id].get("tab_icon", false):
					_first_of[category] = id
					break
	return _first_of[category]


## The first item whose number `field` is above zero (a tea that warms, food that gives
## golden health), "" for none; asked once per field.
static func first_with(field: String) -> String:
	var key := "with:" + field
	if not _first_of.has(key):
		_first_of[key] = ""
		for id in IDS:
			var n: Variant = BY_ID[id].get(field, 0.0)
			if (n is float or n is int) and n > 0:
				_first_of[key] = id
				break
	return _first_of[key]


static func _first(field: String, value: String) -> String:
	for id in IDS:
		if BY_ID[id].get(field, "none") == value:
			return id
	return ""


static func title(id: String) -> String:
	return get_item(id).get("title", id)


static func weight(id: String) -> float:
	return get_item(id).get("weight", 0.0)


static func stack_size(id: String) -> int:
	return get_item(id).get("stack", 1)


## The slot of the body item `id` is worn in (head, body, legs, feet, back), "" for none.
static func wear_on(id: String) -> String:
	return get_item(id).get("wear_on", "")


## The three colours of the cloth of item `id` (light, middle, dark), what a dye takes
## the place of; [] for a thing that is not dyed.
static func cloth(id: String) -> Array:
	return get_item(id).get("cloth", [])


## Whether item `id` can be dyed.
## Whether `item` (an item record) is set into a wall's blocks or a fence: a door or a window,
## a hatch, a wicket and a gate too. The one rule of "opening-like" for the server and the build preview.
static func cuts_wall(item: Dictionary) -> bool:
	return item.get("door", false) or item.get("window", false)


## Whether `item` is cut into a building's wall: a door or a window, not a hatch (into a floor)
## nor a wicket or a gate (into a fence).
static func in_wall(item: Dictionary) -> bool:
	return cuts_wall(item) and not item.get("hatch", false) and not item.get("fence", false)


static func dyeable(id: String) -> bool:
	return cloth(id).size() == 3


## The three shades of dye `id` (light, middle, dark); [] for an item that is no dye.
static func dye_shades(id: String) -> Array:
	return get_item(id).get("dye", [])


## Whether item `id` is a dye.
static func is_dye(id: String) -> bool:
	return dye_shades(id).size() == 3


## Whether item `id` is pebbles a mosaic of the floor is laid of (its `pebbles`, Picture).
static func is_pebbles(id: String) -> bool:
	return get_item(id).get("pebbles", []).size() == 3


## The slots worn thing `id` gives: a bag's on the back, or a quiver's own.
static func worn_slots(id: String) -> int:
	return maxi(bag_slots(id), int(get_item(id).get("quiver_slots", 0)))


## How many arrows (`quiver_of`) quiver `id` holds, 0 for no quiver.
static func quiver_holds(id: String) -> int:
	var n := int(get_item(id).get("quiver_slots", 0))
	return n * stack_size(get_item(id).quiver_of) if n > 0 else 0


## The slots a bag worn on the back adds to the bag the character always has.
static func bag_slots(id: String) -> int:
	return get_item(id).get("bag_slots", 0)


static func food(id: String) -> float:
	return get_item(id).get("food", 0.0)


## Whether food `id` is a dish that counts for a varied table (its `dish`, Vitals.eat_dish).
static func dish(id: String) -> bool:
	return get_item(id).get("dish", false)


## The water vessel `id` holds full (its `holds`; 0 for no vessel of water): its slot
## keeps how much of it is missing (Inventory.water_left).
static func holds(id: String) -> int:
	return get_item(id).get("holds", 0)


## Water item `id` gives when drunk (Vitals.drink), 0 for what is no drink.
static func drink(id: String) -> float:
	return get_item(id).get("drink", 0.0)


## Whether item `id` is drunk, not eaten: it quenches as much as it feeds or more (a tea, kvass, cocoa), and is not frozen
## (`chills`: snow, berries in ice).
static func is_drink(id: String) -> bool:
	return drink(id) > 0.0 and drink(id) >= food(id) and chills(id) <= 0.0


## Game days item `id` keeps before it spoils (Inventory.spoil), 0 for what keeps.
static func spoils(id: String) -> float:
	return get_item(id).get("spoils", 0.0)


## What item `id` turns into when it spoils, "" for nothing.
static func rots_to(id: String) -> String:
	return get_item(id).get("rots_to", "")


## Mugs of strong drink one of item `id` adds when drunk (Vitals.drink_strong), 0 for none.
static func strong(id: String) -> float:
	return get_item(id).get("strong", 0.0)


## Game days item `id` takes to ferment in a store that `brews` (Inventory.ferment), 0 for
## what does not ferment; what it turns into then.
static func ferments(id: String) -> float:
	return get_item(id).get("ferments", {}).get("days", 0.0) if get_item(id).get("ferments", {}).get("to", "") != "" else 0.0


## Game days item `id` takes to ferment in store item `store`, 0 when it does not there: what names a store of
## its own (`ferments.inside`: a young cheese its press) goes on in that one alone, a store that is `brews_picky` works on
## nothing but what names it, and any other that `brews` on the rest.
static func ferments_at(store: String, id: String) -> float:
	var s := get_item(store)
	if not s.get("brews", false):
		return 0.0
	var own: String = get_item(id).get("ferments", {}).get("inside", "")
	return ferments(id) if own == s.id or own == "" and not s.get("brews_picky", false) else 0.0


static func ferments_to(id: String) -> String:
	return get_item(id).get("ferments", {}).get("to", "")


## Whether item `id` comes out of store item `store`: something ferments into it there (a cheese out of its press).
static func comes_of(store: String, id: String) -> bool:
	return _ferments_from.get(id, []).any(func(from: String) -> bool: return ferments_at(store, from) > 0.0)


## Seconds one of fuel `id` keeps a fire burning, 0 for what is no fuel.
static func fuel_time(id: String) -> float:
	var item := get_item(id)
	return item.get("fuel_time", 0.0) if item.get("fuel", false) else 0.0


## Seconds one of light `id` burns once lit in a hand (used up then), 0 for ever.
static func burns(id: String) -> float:
	return get_item(id).get("burns", 0.0)


## The colour of light `id` that burns without fire (its `cold_light`: glowing mushrooms), null for a
## flame's (a torch, a lantern), which flickers and shows its flame.
static func cold_light(id: String) -> Variant:
	return get_item(id).get("cold_light")


## The colour the flame of light `id` burns in (its `flame_tint`: burning sulphur's blue), null for a common warm flame.
static func flame_tint(id: String) -> Variant:
	return get_item(id).get("flame_tint")


## The colour light `id` shines in where it is not a common flame's: a cold light's (cold_light) or its flame's
## (flame_tint); null for a common flame's.
static func light_tint(id: String) -> Variant:
	var cold: Variant = cold_light(id)
	return cold if cold != null else flame_tint(id)


## True for candle `id` (its `candle_flame`): its flame a still flickering teardrop, not a torch's sparks.
static func candle_flame(id: String) -> bool:
	return id != "" and bool(get_item(id).get("candle_flame", false))


## True for cold light `id` of live things (its `blinks`: fireflies in a jar): its motes blink on the glass, and
## burned down they fly off.
static func blinks(id: String) -> bool:
	return id != "" and bool(get_item(id).get("blinks", false))


## What empty jar `id` becomes with fireflies caught into it (its `catches_to`), "" when it catches none.
static func catches_to(id: String) -> String:
	return str(get_item(id).get("catches_to", "")) if id != "" else ""


## How far the faint glow of `id` worn reaches (its `worn_light`: a crystal pendant), 0 for none.
static func worn_light(id: String) -> float:
	return get_item(id).get("worn_light", 0.0) if id != "" else 0.0


## The item of `gear` (slot -> id, as Inventory.gear) whose glow reaches farthest (worn_light),
## "" for none.
static func worn_glow(gear: Dictionary) -> String:
	var best := ""
	for on in gear:
		var id := str(gear[on])
		if has(id) and worn_light(id) > worn_light(best):
			best = id
	return best


## True for light `id` that burns with a flame (a torch, a candle, a lantern), not cold (`cold_light`).
static func flame(id: String) -> bool:
	return get_item(id).get("light", 0.0) > 0.0 and cold_light(id) == null


## What one of light `id` leaves when it has burned down (an empty lantern), "" for nothing.
static func burns_to(id: String) -> String:
	return get_item(id).get("burns_to", "")


## What empty light `id` becomes refilled with lamp oil (Character.refuel), "" for what is
## not refilled.
static func refills_to(id: String) -> String:
	return get_item(id).get("refills_to", "")


## What the player is told when there is nothing in the bag to refill empty light `id` with: a key, or a line
## naming its own `refill_with` (Lang.line).
static func no_refill(id: String) -> String:
	var only: String = get_item(id).get("refill_with", "")
	return Lang.line("[nothing_to_refill_it_needs]", [title(only)]) if only != "" else "[no_lamp_oil]"


## The lamp oil (`lamp_oil`: tar, fat) in bag `inv` to refill a light with, the one the bag
## holds most of; "" when it holds none. Empty light `empty` with a `refill_with` (a carved pumpkin) takes only
## that (a candle).
static func lamp_oil_in(inv, empty := "") -> String:
	var only: String = get_item(empty).get("refill_with", "") if empty != "" else ""
	if only != "":
		return only if inv.count(only) > 0 else ""
	var best := ""
	for id: String in IDS:
		if get_item(id).get("lamp_oil", false) and inv.count(id) > (inv.count(best) if best != "" else 0):
			best = id
	return best


## Health one of item `id` gives back (a bandage), 0 for none.
static func heal(id: String) -> float:
	return get_item(id).get("heal", 0.0)


## Golden health one of item `id` gives over the most (Vitals.fortify), 0 for none.
static func fortify(id: String) -> float:
	return get_item(id).get("fortify", 0.0)


## Seconds the golden health of item `id` lasts (see fortify).
static func fortify_time(id: String) -> float:
	return get_item(id).get("fortify_time", 0.0)


## Seconds over which item `id` gives its `heal` back (a poultice), 0 for at once.
static func heal_time(id: String) -> float:
	return get_item(id).get("heal_time", 0.0)


## Degrees the air feels warmer after one is drunk (a tea), and for how many seconds.
static func warms(id: String) -> float:
	return get_item(id).get("warms", 0.0)


static func warms_time(id: String) -> float:
	return get_item(id).get("warms_time", 0.0)


## How much the body's warmth drops when it is eaten or drunk (a handful of snow), 0 none.
static func chills(id: String) -> float:
	return get_item(id).get("chills", 0.0)


## The energy one drunk gives back at once (a tea that drives sleep off), 0 none.
static func wakes(id: String) -> float:
	return get_item(id).get("wakes", 0.0)


## The share of stamina work costs less after one is drunk (a tea), and for how many seconds.
static func vigor(id: String) -> float:
	return get_item(id).get("vigor", 0.0)


static func vigor_time(id: String) -> float:
	return get_item(id).get("vigor_time", 0.0)


## The share of an illness's time left that item `id` takes off drunk (a herbal tea).
static func cures(id: String) -> float:
	return get_item(id).get("cures", 0.0)


## The chance eating item `id` makes one ill even fresh (Illnesses).
static func sickens(id: String) -> float:
	return get_item(id).get("sickens", 0.0)


## Seconds of calm one of item `id` gives when drunk or eaten (a tea), 0 for none.
static func calm(id: String) -> float:
	return get_item(id).get("calm", 0.0)


## Seconds of visions one of item `id` gives when eaten (a glowing mushroom), 0 for none.
static func visions(id: String) -> float:
	return get_item(id).get("visions", 0.0)


## The kind of item `id` (a key of CATEGORIES): its `category` field if it has one, else
## what it does says: something worn, a tool, a light, a thing set down in the world (see
## prop_category), a thing only for its looks (set on a table, hung on a door: decor),
## food, something planted or sown, a block, else a material. The one place
## that decides it (decided with the user: derived, the field overrides).
static func category(id: String) -> String:
	var item := get_item(id)
	if item.get("category", "") != "":
		return item.category
	if item.get("wear_on", "") != "":
		return "gear"
	if item.get("tool", "none") != "none":
		return "tools"
	if item.get("light", 0.0) > 0.0 or item.get("refills_to", "") != "":
		return "light"
	if item.get("prop", "none") != "none":
		return prop_category(item)
	if item.get("on_table", false) or item.get("wreath", false) or item.get("shutters", false):
		return "decor"
	if item.get("food", 0.0) > 0.0:
		return "food"
	if item.get("heal", 0.0) > 0.0:
		return "heal"
	if item.get("plant", "") != "" or item.get("sow", "") != "" or item.get("crop", "") != "":
		return "plants"
	if item.get("place", "") != "":
		return "blocks"
	return "materials"


## The kind of a thing set down (`item`, a record with a `prop`): a part of a building (a
## door, window, fence, hatch, ladder, stairs, the post that claims land); a station
## (Items.is_station); furniture: what stores, is sat or slept on or bears things on its
## top; decor: the other furniture, what is only looked at (a rug, a sign, a find).
static func prop_category(item: Dictionary) -> String:
	for flag: String in ["door", "window", "fence", "hatch", "ladder", "steps", "claims"]:
		if item.get(flag, false):
			return "building"
	if float(item.get("alone", 0.0)) > 0.0:
		return "stations"
	if item.get("storage", 0) > 0 or item.get("bedding", 1.0) > 1.0 or item.get("seat", 1.0) > 1.0 \
			or item.get("tabletop", 0) > 0:
		return "furniture"
	if item.get("furniture", false):
		return "decor"
	return "stations"


## What is wrong with the loaded items for the engine, if anything: two items that place
## one material; the flags of a thing set down on an item that is none; a thing that
## serves what is no station; a class of tool to set it down with that no item is.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for id in IDS:
		var item: Dictionary = BY_ID[id]
		var place: String = item.place
		if place != "" and Mat.index(place) >= 0 and placed_by[Mat.index(place)] != id:
			out.append("items: `%s` and `%s` both place `%s`" % [placed_by[Mat.index(place)], id, place])
		if item.prop == "none":
			for flag: String in ["storage", "alone", "fire.here", "repairs", "serves", "place_tool", "claims", "fire.most", "fire.start", "fire.hot", "flame", "fire.smoke"]:
				# A bottle sent by sea holds its note and thing in the bag alone (SeaPost), a sky lantern its note (SkyLanterns).
				if flag == "storage" and (item.casts_to != "" or item.sky_lantern.kind != ""):
					continue
				if Content.value(item, flag) != Content.default_of("items", flag):
					out.append("items: `%s`.%s: only a thing set down in the world (a `prop`) has it" % [id, flag])
		for s: String in item.serves:
			if not is_station(s) or s == id:
				out.append("items: `%s`.serves: `%s` is no other station" % [id, s])
		if item.bag_slots > 0 and item.wear_on != "back":
			out.append("items: `%s`.bag_slots: only a bag worn on the back (`wear_on: back`) has slots" % id)
		if (item.quiver_slots > 0) != (item.wear_on == "quiver") or (item.quiver_of != "") != (item.wear_on == "quiver"):
			out.append("items: `%s`: a quiver, and nothing else, has all three: `wear_on: quiver`, `quiver_slots`, `quiver_of`" % id)
		if item.warmth > 0.0 and not item.wear_on in ["head", "neck", "body", "legs", "feet"]:
			out.append("items: `%s`.warmth: only clothes (`wear_on` head, neck, body, legs, feet) warm" % id)
		if item.alone > 0.0 and item.storage <= 0:
			out.append("items: `%s`.alone: a station that works by itself keeps what it makes in its `storage`" % id)
		if item.fire.hot and not item.fire.here:
			out.append("items: `%s`.fire.hot: only a fire (`fire.here`) burns fuel" % id)
		if item.hot and not item.fuel:
			out.append("items: `%s`.hot: only fuel (`fuel`) is hot" % id)
		if item.fire.start > item.fire.most:
			out.append("items: `%s`.fire.start: a fire holds no more than `fire.most`" % id)
		if item.light > 0.0 and item.durability > 0:
			out.append("items: `%s`: a light burns down (`burns`, seconds), it does not wear (`durability`)" % id)
		if item.flame_tint != null and not flame(id):
			out.append("items: `%s`.flame_tint: only a light that burns with a flame (`light`, no `cold_light`) has one" % id)
		if item.burns > 0.0 and item.light <= 0.0:
			out.append("items: `%s`.burns: only a light (`light`) burns down" % id)
		if item.burns_to != "" and item.burns <= 0.0:
			out.append("items: `%s`.burns_to: only a light that burns down (`burns`) leaves one" % id)
		if item.refills_to != "" and item.light > 0.0:
			out.append("items: `%s`.refills_to: only an empty light (no `light`) is refilled" % id)
		if item.refills_to != "" and get_item(item.refills_to).get("light", 0.0) <= 0.0:
			out.append("items: `%s`.refills_to: `%s` gives no light" % [id, item.refills_to])
		if item.wear_on != "" and item.stack != 1:
			out.append("items: `%s`: a thing worn (`wear_on`) stacks by one" % id)
		if item.place_tool != "none" and not TOOL_TITLES.has(item.place_tool):
			out.append("items: `%s`.place_tool: no item is a `%s`" % [id, item.place_tool])
	return out
