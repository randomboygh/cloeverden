extends RefCounted
## Recipes: what is made by hand, at a workbench, in a kiln, read from
## `content/*/data/recipes.yaml` (see Content; plan/design/crafting.md). A recipe makes
## `count` of item `makes`, and its by-products `also` each by its chance (see outputs),
## from the items of `needs` and of `any` (so many of any items of a group: two fish of any kind), used
## up, in `time` seconds, by hand or at the station `at`
## (an item with a `prop` that stores nothing, placed in the world; one that `serves` it
## does too), with a tool of each class of `tools` in the bag, not used up (a vessel such
## as the clay pot or the crucible is a tool of its own class that never wears). A recipe is known once every item it
## needs (and an item of each group) has been in the bag
## and the skill of its work has reached its `level` (decision 202; see Knowledge), unless
## no item of the world is a tool it asks for (`possible`).
## Shared, so the server can check the same rules.

const Content := preload("res://src/shared/content/content.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
## The names of the seasons by index, as Clock.SEASON_IDS.
const SEASON_IDS := ["spring", "summer", "autumn", "winter"]
const Items := preload("res://src/shared/content/items.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Skills := preload("res://src/shared/content/skills.gd")

## What a group of a recipe's `any` is called among what it lacks (missing) and in the content graph:
## "group/fish".
const GROUP := "group/"

## Records in the order of the data files, and by id (with PUTS).
static var RECIPES: Array = []
static var BY_ID := {}
## The recipes that lay a thing into a store (put_ins), made from the data, not of any file:
## they make nothing new, so the content graph, the reports, the book and the tests of what
## can be had (RECIPES) leave them out; a character knows and makes them as any (ALL).
static var PUTS: Array = []
## RECIPES and PUTS: what a character may know and make (Knowledge, the craft tab).
static var ALL: Array = []
## The stores a recipe lays things into (put_ins): store item id -> true.
static var PUT_STORES := {}
## Each recipe made by put_ins: its id -> its store.
static var BY_PUT := {}
## The recipes of each station asked for (made_at).
static var _made_at := {}
static var _using_at := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	RECIPES = Content.records("recipes")
	_made_at = {}
	_using_at = {}
	BY_ID = {}
	for r in RECIPES:
		BY_ID[r.id] = r
	PUTS = []
	PUT_STORES = {}
	BY_PUT = {}
	for pair: Array in put_ins():
		var r := _put_recipe(pair[0], pair[1])
		if not BY_ID.has(r.id):
			PUTS.append(r)
			BY_ID[r.id] = r
			PUT_STORES[pair[0]] = true
	ALL = RECIPES + PUTS


## What is laid into a store set down for the store to work on by itself (decision 230, backlog
## 2с item 2: «положить в станок»), [store item, item] pairs in the order loaded: what
## ferments (`ferments.to`) into a store it does so in (Items.ferments_at: a fermenting barrel, a cheese press); the bait of a fish
## trap (`fish_trap.bait`) and of a crayfish trap (`night_catch.bait`); a hive's colony (`hive.bees`, a
## colony carried to another hive); the bait of the animals a trap catches (`trap`: their
## `trap_bait`, else their `tame_food`; a snare, `trap_picky`, only those whose `trap_in`
## names it, one for large beasts, `big_trap`, any of those, any other trap those with a `trapped` item whose `trap_in` names it or none, as
## ActionsTame.trap_takes). Each pair gets a recipe of its own (_put_recipe).
static func put_ins() -> Array:
	var out := []
	var fermenting: Array = Items.IDS.duplicate()
	fermenting = fermenting.filter(func(id: String) -> bool:
		return Items.get_item(id).get("ferments", {}).get("to", "") != "" and float(Items.get_item(id).get("ferments", {}).get("days", 0.0)) > 0.0)
	# (Those for large beasts after the others: a food's recipe for the trap it was first for keeps its name.)
	var stores: Array = []
	for large in [false, true]:
		stores.append_array(Array(Items.IDS).filter(func(id: String) -> bool: return (Items.get_item(id).get("big_trap", "") != "") == large))
	for store: String in stores:
		var s := Items.get_item(store)
		if int(s.get("storage", 0)) <= 0 or s.get("prop", "none") == "none":
			continue
		var takes: Array = []
		if s.get("brews", false):
			takes.append_array(fermenting.filter(func(id: String) -> bool: return Items.ferments_at(store, id) > 0.0))
		takes.append(s.get("fish_trap", {}).get("bait", ""))
		takes.append_array(s.get("night_catch", {}).get("bait", []))
		takes.append(s.get("hive", {}).get("bees", ""))
		if float(s.get("trap", 0.0)) > 0.0:
			for c: Dictionary in Content.records("creatures"):
				var named: String = c.get("trap_in", "")
				var caught: String = c.get("trapped", "")
				if AiRules.is_large(c.id, c) if s.get("big_trap", "") != "" else named == store if s.get("trap_picky", false) else caught != "" and Items.has(caught) and named in ["", store]:
					var bait: Array = c.get("trap_bait", [])
					takes.append_array(bait if not bait.is_empty() else c.get("tame_food", []))
		var seen := {}
		for id: String in takes:
			if id != "" and Items.has(id) and not seen.has(id):
				seen[id] = true
				out.append([store, id])
	return out


## The recipe that lays one of item `id` into store `store` (put_ins): at the store, using up
## the item, it «makes» the item itself, laid at once into the store's slots as it was (its
## age, its quality: Workshop.put_in), with no skill to it, no points, no wear (`puts`). Named
## `<item's mod>:put_<item>` (`_in_<store>` after it for a second store of the same item); its
## title and picture what the thing turns into in a store that brews (`shows`), else the line
## «<thing> → <store>».
static func _put_recipe(store: String, id: String) -> Dictionary:
	var mod := id.get_slice(":", 0) if ":" in id else "core"
	var name := id.get_slice(":", 1) if ":" in id else id
	var rid := "%s:put_%s" % [mod, name]
	if BY_PUT.has(rid) and BY_PUT[rid] != store:
		rid += "_in_" + (store.get_slice(":", 1) if ":" in store else store)
	BY_PUT[rid] = store
	var item := Items.get_item(id)
	# What it turns into in a store that brews is what it is called and shown as (the user's
	# pick, 2026-12-21: «Сидр», not «Яблочный сок → Бочка»); else a line «<thing> → <store>»,
	# put into words where it is shown (Lang.t).
	var into: String = item.get("ferments", {}).get("to", "") if Items.ferments_at(store, id) > 0.0 else ""
	return {"id": rid, "title": Items.title(into) if into != "" else Lang.line("[put_s_into_s]", [Items.title(id), Items.title(store)]),
		"shows": into if into != "" else id, "makes": id, "count": 1, "also": [], "needs": {id: 1},
		"any": {}, "boils_off": 0.0, "at": store, "tools": [], "wear": 0, "process": "craft", "seasons": [],
		"time": 0.0, "quality_cap": 100, "skill": "", "level": 0, "was": [], "description": "", "tags": [],
		"provisional": [], "puts": true, &"mod": item.get("mod", mod), &"bundle": item.get("bundle", "")}


## The item recipe `r` is shown as in the craft tab: what it makes, or for one laying a thing
## into a store that brews what the thing turns into there (_put_recipe).
static func shows(r: Dictionary) -> String:
	return r.get("shows", r.get("makes", ""))


## Whether recipe `r` lays its item into its store (put_ins) rather than making it.
static func puts(r: Dictionary) -> bool:
	return r.get("puts", false)


## Whether store `id` is one a recipe lays things into (put_ins): a station near as well as a
## store (Placed.stations_near).
static func put_store(id: String) -> bool:
	return PUT_STORES.has(id)


static func get_recipe(id: String) -> Dictionary:
	return BY_ID[id] if BY_ID.has(id) else Dishes.recipe(id)


## Whether recipe `r` is made at station item `id`: its own or that of a station it serves.
static func is_made_at(r: Dictionary, id: String) -> bool:
	return r.get("at", "") != "" and (r.at == id or r.at in Items.get_item(id).get("serves", []))


## The recipes made at station item `id` (is_made_at), in the order of the data files, without PUTS. Not to be changed.
static func made_at(id: String) -> Array:
	if not _made_at.has(id):
		# The stations it serves looked up once, not for each of 500 recipes.
		var of: Array = [id] + Items.get_item(id).get("serves", [])
		_made_at[id] = RECIPES.filter(func(r: Dictionary) -> bool: return r.get("at", "") in of)
	return _made_at[id]


## Whether the craft tab has something to show at a thing set down `id`: what is made at it (made_at) or dyed anew in it
## (a dye vat, `washes`). A scarecrow, bellows or a greenhouse only stands.
static func works_at(id: String) -> bool:
	return Items.get_item(id).get("washes", "") != "" or not made_at(id).is_empty()


## The recipes made at station item `id` (made_at) that use up item `item`, by name or as one of a group. Not to be
## changed. Kept by the item: a campfire has seventy recipes, and the bag's window asks about each thing in the bag.
static func using_at(id: String, item: String) -> Array:
	if not _using_at.has(id):
		var by := {}
		for r: Dictionary in made_at(id):
			var of: Array = r.needs.keys()
			for g: String in r.get("any", {}):
				of.append_array(Items.in_group(g))
			for k: String in of:
				# Once each, though an item stands in `needs` and in a group of `any` too: they come recipe by recipe.
				var those: Array = by.get_or_add(k, [])
				if those.is_empty() or not is_same(those[-1], r):
					those.append(r)
		_using_at[id] = by
	return _using_at[id].get(item, [])


## What recipe `r` is made of above all: the group its `main` names (GROUP + its word), else the first thing it uses up
## (an item id, or a group for one made of a group alone). It is what is laid into a station to make it (StationLoads).
static func main_need(r: Dictionary) -> String:
	if r.get("main", "") != "":
		return GROUP + r.main
	for id: String in r.needs:
		return id
	for g: String in r.get("any", {}):
		return GROUP + g
	return ""


## Whether item `id` is what recipe `r` is made of above all (main_need), by itself or as one of the group.
static func is_main(r: Dictionary, id: String) -> bool:
	var need := main_need(r)
	return need == id or need.begins_with(GROUP) and id in Items.in_group(need.trim_prefix(GROUP))


## How many of item `id` recipe `r` uses up each time, by name or as one of a group; 0 for none.
static func uses(r: Dictionary, id: String) -> int:
	if r.needs.has(id):
		return int(r.needs[id])
	for g: String in r.get("any", {}):
		if id in Items.in_group(g):
			return int(r.any[g])
	return 0


## Recipe id `id` as it is called now (the recipes' `was`, see Content.canon).
static func canon(id: String) -> String:
	return Content.canon("recipes", id)


## Whether recipe `r` can be made with the bundles loaded: some item is a tool of each
## class it asks for. A world without some bundles may have none (a recipe that needs a
## knife, without the knife's bundle); its station is always there, as `at` binds the
## recipe's bundle to the station's.
static func possible(r: Dictionary) -> bool:
	for kind: String in r.tools:
		if not Items.TOOL_TITLES.has(kind):
			return false
	for g: String in r.get("any", {}):
		if Items.in_group(g).is_empty():
			return false
	return true


## The skill (SkillSet role) whose level opens recipe `r`: its `skill`, else the work's
## own (cooking for what is cooked, the craft for the rest; Workshop.role_of).
static func skill_role(r: Dictionary) -> String:
	var role: String = r.get("skill", "")
	if role != "":
		return role
	return work_role(r)


## The skill (SkillSet role) recipe `r` is the work of: its `skill` when that is a skill of
## making things (`group` make: a copper axe at the workbench is the smith's, a dye on a
## fire the craft's, salting the cook's), else cooking for what is cooked, else the skill
## of its station (the smith's at a forge, a bloomery, an anvil: the station's `skill`)
## when such a skill is loaded, else the craft. A recipe opened by a skill of getting
## things (gathering, chopping, digging) is still the work of its station.
static func work_role(r: Dictionary) -> String:
	var own: String = r.get("skill", "")
	if own != "" and Skills.of_role(own).get("group", "") == "make":
		return own
	if r.get("process", "craft") == "cook":
		return "cook"
	var at: String = r.get("at", "")
	if at != "":
		var role: String = Items.get_item(at).get("skill", "")
		if role != "" and not Skills.of_role(role).is_empty():
			return role
	return "craft"


## Whether skills `skills` (a SkillSet; null: no skills, as in tests of the bag alone) have
## reached the level recipe `r` opens at: the best level ever, so a faded skill keeps it.
static func level_reached(r: Dictionary, skills) -> bool:
	var need: int = r.get("level", 0)
	if need <= 0 or skills == null or Skills.of_role(skill_role(r)).is_empty():
		return true
	return skills.best_level_of(skill_role(r)) >= need


## Whether a character who has seen the items of `seen` (id -> true), with skills `skills`,
## knows recipe `r`: one that cannot be made in this world (`possible`) never is, nor shown.
static func is_known(r: Dictionary, seen: Dictionary, skills = null) -> bool:
	if not possible(r) or not level_reached(r, skills):
		return false
	for id in r.needs:
		if not seen.has(id):
			return false
	for g: String in r.get("any", {}):
		if not Items.in_group(g).any(func(id: String) -> bool: return seen.has(id)):
			return false
	return true


## How many items of group `g` bag `inv` holds for recipe `r`: of each item of the group, what is left
## over the recipe's own `needs` of it.
static func group_count(r: Dictionary, g: String, inv) -> int:
	var n := 0
	for id: String in Items.in_group(g):
		n += maxi(0, inv.count(id) - int(r.needs.get(id, 0)))
	return n


## The things recipe `r` uses up: item ids, then GROUP + the word of each group of its `any`.
static func takes(r: Dictionary) -> Array:
	return r.needs.keys() + r.get("any", {}).keys().map(func(g: String) -> String: return GROUP + g)


## The items that do for a thing a recipe asks for (see takes): the item itself, or all of the group.
static func items_for(key: String) -> Array:
	return Items.in_group(key.trim_prefix(GROUP)) if key.begins_with(GROUP) else [key]


## The name of a thing a recipe asks for (an item id, or GROUP + a group's word) for the player: the
## item's title or the group's (Items.group_title).
static func need_title(key: String) -> String:
	return Items.group_title(key.trim_prefix(GROUP)) if key.begins_with(GROUP) else Items.title(key)


## What bag `inv` lacks for recipe `r`, of what it uses up: item id (GROUP + the word for a group of
## `any`) -> how many more.
static func missing(r: Dictionary, inv) -> Dictionary:
	var out := {}
	for id in r.needs:
		var short: int = r.needs[id] - inv.count(id)
		if short > 0:
			out[id] = short
	var any: Dictionary = r.get("any", {})
	for g: String in any:
		var lack: int = any[g] - group_count(r, g, inv)
		if lack > 0:
			out[GROUP + g] = lack
	return out


## The first class of tool recipe `r` needs that bag `inv` holds none of, "" when it holds
## one of each.
static func lacks_tool(r: Dictionary, inv) -> String:
	for kind: String in r.tools:
		if not Tools.holds(inv, kind):
			return kind
	return ""


## Whether recipe `r` can be started now with bag `inv` and the stations near
## (`stations`: station item id -> true); cheaper than why_not, for the craft grid.
static func can_make(r: Dictionary, inv, stations: Dictionary, season := -1) -> bool:
	return in_season(r, season) and (r.at == "" or stations.has(r.at)) and lacks_tool(r, inv) == "" and missing(r, inv).is_empty()


## Whether recipe `r` may be made in season `season` (an index of Clock.SEASON_IDS; -1 any):
## a recipe with `seasons` only in those.
static func in_season(r: Dictionary, season: int) -> bool:
	var only: Array = r.get("seasons", [])
	return season < 0 or only.is_empty() or only.has(SEASON_IDS[season])


## Why recipe `r` cannot be started now (a line, for the window); "" when it can.
static func why_not(r: Dictionary, inv, stations: Dictionary, season := -1) -> String:
	if not in_season(r, season):
		return Lang.line("[not_in_this_season]", [])
	if r.at != "" and not stations.has(r.at):
		return Lang.line("[needs_a_station]", [Items.title(r.at)])
	var kind := lacks_tool(r, inv)
	if kind != "":
		return Lang.line("[needs_a_tool]", [Items.tool_title(kind)])
	var short := missing(r, inv)
	if not short.is_empty():
		return Lang.line("[missing]", [amounts_text(short)])
	return ""


## "2 Ветка, 1 Верёвка" for a mapping of item ids (or groups, as missing gives them) to how many, as a line (Lang.line), so
## the reader sees the titles in their language.
static func amounts_text(amounts: Dictionary) -> String:
	var parts: PackedStringArray = []
	var values := []
	for id in amounts:
		parts.append("%d %s")
		values.append_array([amounts[id], need_title(id)])
	return Lang.line(", ".join(parts), values)


## Takes the materials of recipe `r` out of bag `inv` (its tools stay); false (and
## nothing taken) when something is missing. With `took` (an Array) the stacks taken are
## noted in it as Inventory.remove notes them, with their wear and age. Of a group `first` (an item id)
## goes before its other kinds.
static func take(r: Dictionary, inv, took: Variant = null, first := "") -> bool:
	if not missing(r, inv).is_empty():
		return false
	for id in r.needs:
		inv.remove(id, r.needs[id], took)
	var any: Dictionary = r.get("any", {})
	for g: String in any:
		_take_group(g, any[g], inv, took, first)
	return true


## Takes `n` items of group `g` for a recipe out of bag `inv` (its `needs` already taken): `first`, then the kind the
## bag holds most of, so what is left stays in few stacks; ties in the order loaded; one `kept_back` only where the
## others run out.
static func _take_group(g: String, n: int, inv, took: Variant, first := "") -> void:
	var have := {}
	var order := {}
	var ids: Array = []
	for id: String in Items.in_group(g):
		var k: int = inv.count(id)
		if k > 0:
			have[id] = k
			order[id] = ids.size()
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		if (a == first) != (b == first):
			return a == first
		var back_a: bool = Items.get_item(a).get("kept_back", false)
		if back_a != Items.get_item(b).get("kept_back", false):
			return not back_a
		return have[a] > have[b] or have[a] == have[b] and order[a] < order[b])
	var left := n
	for id: String in ids:
		if left <= 0:
			break
		left -= inv.remove(id, mini(left, have[id]), took)


## The water a vessel recipe `r` makes holds (Items.holds of what it makes), from the
## water in the stacks its job took (`took`, as CraftQueue keeps them: [id, count, worn,
## quality]) less its `boils_off`, at least one; a job of an older save with no stacks
## kept makes it full. `times`: how many times the stacks were for.
static func water_out(r: Dictionary, took: Array, times := 1) -> int:
	var most := Items.holds(r.makes) * int(r.count) * times
	var water := 0
	var any := false
	for t in took:
		if t is Array and t.size() > 0 and Items.holds(t[0]) > 0:
			any = true
			var worn: int = t[2] if t.size() > 2 else 0
			water += maxi(0, Items.holds(t[0]) - worn) * int(t[1])
	if not any:
		return most
	return clampi(roundi(water * (1.0 - float(r.get("boils_off", 0.0)))), 1, most)


## What the job of serial `n` (see CraftQueue) of recipe `r` gives: item id -> how many, its
## `count` of what it makes and each by-product that comes (see comes).
static func outputs(r: Dictionary, n: int) -> Dictionary:
	var out := {r.makes: r.count}
	for i in r.also.size():
		if comes(r, n, i):
			out[r.also[i].item] = out.get(r.also[i].item, 0) + r.also[i].count
	return out


## Whether by-product `i` of recipe `r` comes out of the job of serial `n`: under its
## chance by a hash of the recipe, the job and the entry, never by a random number, so the
## server and the client agree.
static func comes(r: Dictionary, n: int, i: int) -> bool:
	var chance: float = r.also[i].chance
	if chance >= 1.0:
		return true
	var h := (String(r.id).hash() + n * 374761393 + i * 668265263) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFF
	return h / float(1 << 24) < chance


## What is wrong with the loaded recipes for the engine: a station that is none, wear
## with no tool to wear. Whether each can be made from what the world gives is the
## content graph's (ContentGraph).
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for r in RECIPES:
		if r.at != "" and not Items.is_station(r.at):
			out.append("recipes: %s.at: `%s` is no station (an item with a `prop` that stores nothing)" % [r.id, r.at])
		if r.wear > 0 and r.tools.is_empty():
			out.append("recipes: %s.wear: it needs no tool to wear (`tools`)" % r.id)
		if r.needs.is_empty() and r.any.is_empty():
			out.append("recipes: %s: it uses up nothing (`needs` or `any`)" % r.id)
	return out


## Whether thing `id` in store `store` is one put there for it (put_ins): what ferments, bait, fresh or gone off,
## the bees of a hive. What came of such a one is not, though it goes on there into another (cider into vinegar).
static func put_there(store: String, id: String) -> bool:
	var put := false
	for r: Dictionary in PUTS if PUT_STORES.has(store) else []:
		if r.at == store:
			if r.shows == id and r.makes != id:
				return false
			put = put or r.makes == id or Items.rots_to(r.makes) == id
	return put
