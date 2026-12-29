extends RefCounted
## What a character knows (plan/design/crafting.md, "Открытие рецептов"): the items
## that have been in the bag, and so the recipes made of them; the animals and plants
## met and how (decision 200: seen, killed, bitten by, fled from, tamed; seen, gathered),
## as the server notes them (Notice, the actions' `met`); the special places seen (Places,
## backlog 2к item 5), which the map shows. The knowledge book
## (src/client/ui/book/knowledge_book.gd) shows it. Saved with the player.

const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const ContentWays := preload("res://src/shared/content/content_ways.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")

## The ways an animal is met, in the order the book tells them: seen near, killed,
## it bit the character, it fled from them, tamed by their hand; "caught" is not noted but
## known from the bag (its `catch` or `trapped` thing had, see creature_facts).
const CREATURE_FACTS := ["seen", "killed", "bit", "fled", "tamed"]
## The ways a plant (a tree, a bush, a herb) is met: seen near, gathered (picked, cut,
## mown or felled).
const PLANT_FACTS := ["seen", "gathered"]
## The events of a character's life that open the book's articles on how the world works
## (the `opens` of the `guide` records); "start" is open from the first day. Besides them a rare
## phenomenon met is noted by its id (Phenomena), which opens the articles that name it.
const EVENTS := ["start", "night", "hungry", "thirsty", "cold", "wet", "rain", "snow", "hurt", "tired",
	"death", "campfire", "station", "autumn", "winter", "fossil", "storm", "thin_ice", "path", "wildfire", "skill",
	"weather_signs", "ill", "crew", "spoiled", "insect", "fish", "crossing", "afloat", "climb", "dawn", "whale"]
## How many places one keeps at most, and how many lands a rare phenomenon comes to.
const PLACES_MOST := 512
const LANDS_MOST := 256
## And how many homes of beasts among the places: past it the first found is forgotten, or the hares' would crowd out all else.
const LAIRS_MOST := 128
## The kinds of records the book calls plants.
const PLANT_KINDS := ["trees", "bushes", "plants"]

## A recipe became known: its id.
signal learned(recipe: String)
## The recipes one look at the bag made known, after their `learned` each.
signal learned_all(recipes: PackedStringArray)

## Item ids that have been in the bag (or made into a chest, had) -> true.
var seen := {}
## The character's skills (SkillSet): a recipe with a `level` opens at it (decision 202,
## Crafting.level_reached); null opens them all (tests of the bag alone).
var skills = null
## Recipe ids known so far -> true, so each is announced once.
var _known := {}
## Creature id -> {fact of CREATURE_FACTS -> true}; plant id -> {fact of PLANT_FACTS -> true}.
var creatures := {}
var plants := {}
## The events lived through (EVENTS) -> true.
var events := {}
## The largest of each kind of the collections' things that was got (Specimens; backlog 2г item 16 began it with fish): the
## item's id -> its size, a fish's in grams.
var records := {}
## The special places discovered (Places), in the order seen: [kind, x, z] each.
var places: Array = []
## The lands the character has been in of the biomes a rare phenomenon comes to (Phenomena.LANDS: the steppes), in the
## order seen: [biome id, x, z] each. Not told and not shown by themselves: while such a phenomenon runs, its mark
## stands on them on the maps, and its news are told to those who have one.
var lands: Array = []

## Animal or plant `id` was met a new way: `kind` "creatures" or "plants", the fact; or
## event `id` was lived through (or rare phenomenon `id` met): `kind` "events", the fact "seen"; or a thing `id` of a
## collection larger than any before was got: `kind` "records", the fact its size; or place `id` (Places) was
## discovered, or land of biome `id` come to: `kind` "places" or "lands", the fact its column "x,z".
signal noted(kind: String, id: String, fact: String)
## Thing `id` of a collection was got (Specimens), `size` its size (0 for one not measured); `new`: the first of its kind the
## character ever had, or of a richer grade than any before, so its card is one more to be seen.
signal find(id: String, size: int, new: bool)


## Notes the items now in bag `inv`; recipes they complete are learned (and announced
## unless `announce` is false).
func look_at(inv, announce := true) -> void:
	var fresh := false
	for s in inv.slots:
		if s != null and not seen.has(s[0]):
			seen[s[0]] = true
			fresh = true
			if announce:
				_found(s[0], Specimens.size_in(s[0], Inventory.text_of(s)))
	if fresh:
		learn(announce)


## Notes that the character had item `id` though it never lay in the bag: made with the bag full, it
## went into a chest near (Workshop); the recipes it completes are learned as from the bag.
func had(id: String) -> void:
	if not seen.has(id):
		seen[id] = true
		_found(id, 0)
		learn()


## The first thing `id` the character ever had, `size` its size: told of when it is one of a collection.
func _found(id: String, size: int) -> void:
	if not Cards.of_item(id).is_empty():
		find.emit(id, size, true)


## Learns the recipes the items seen and the skills now open (announced unless `announce`
## is false): after a look at the bag, and when a skill rises a level.
func learn(announce := true) -> void:
	var ids: PackedStringArray = []
	for r in Crafting.ALL:
		if not _known.has(r.id) and Crafting.is_known(r, seen, skills):
			_known[r.id] = true
			if announce:
				learned.emit(r.id)
				ids.append(r.id)
	if not ids.is_empty():
		learned_all.emit(ids)


func knows(r: Dictionary) -> bool:
	return _known.has(r.id)


## Recipes known, in the order of the data files, those laying a thing into a store
## (Crafting.PUTS) after them.
func recipes() -> Array:
	return Crafting.ALL.filter(knows)


## The recipes nearly known, the knowledge book's «почти известные» (decision 200; backlog 2ш item 3): possible, not known,
## using up two things or more, at least half of them had: recipe id -> the things never had, in the recipe's order
## (item ids, Crafting.GROUP + the word of a group none of whose items was). A recipe of one thing is left out, so the
## book never shows what an item not yet found makes; so is one with a missing thing made only by recipes not known (an
## iron bar before the bloomery), so it never looks more than a step ahead. What the world gives (ContentWays.given: fiber
## off the grass, though weeds are made into it too) and what no recipe makes are steps.
func almost() -> Dictionary:
	if seen.is_empty():
		return {}
	var made := {}
	var near := {}
	for r in Crafting.RECIPES:
		made[r.makes] = true
		if _known.has(r.id):
			near[r.makes] = true
	var ways := ContentWays.shared()
	var had := func(id: String) -> bool: return seen.has(id)
	var step := func(id: String) -> bool: return near.has(id) or not made.has(id) or ways.given(id)
	var out := {}
	for r in Crafting.RECIPES:
		var any: Dictionary = r.get("any", {})
		var all: int = r.needs.size() + any.size()
		if _known.has(r.id) or all < 2:
			continue
		var missing := []
		for id: String in r.needs:
			if not seen.has(id):
				missing.append(id)
		for g: String in any:
			if not Items.in_group(g).any(had):
				missing.append(Crafting.GROUP + g)
		if missing.is_empty() or missing.size() * 2 > all or not Crafting.possible(r):
			continue
		if missing.all(func(key: String) -> bool: return Crafting.items_for(key).any(step)):
			out[r.id] = missing
	return out


## Notes that the character met `id` (kind "creatures" or "plants") by `fact`; any fact
## also means it was seen; the size of a thing of a collection (kind "records", `fact` its size) kept when larger.
## Whether that was new.
func note(kind: String, id: String, fact: String) -> bool:
	if kind == "records":
		var n := int(fact) if fact.is_valid_int() else 0
		var was := int(records.get(id, 0))
		if n > 0 and not Cards.of_item(id).is_empty():
			find.emit(id, n, Specimens.grade(id, n) > Specimens.grade(id, was))
		if n <= was or not Items.has(id):
			return false
		records[Items.get_item(id).id] = n
		noted.emit(kind, id, fact)
		return true
	if kind == "events":
		if events.has(id) or not (id in EVENTS or Phenomena.BY_ID.has(id)):
			return false
		events[id] = true
		noted.emit(kind, id, fact)
		return true
	var of: Dictionary = creatures if kind == "creatures" else plants
	var facts: Dictionary = of.get(id, {})
	if facts.has(fact):
		return false
	facts[fact] = true
	facts["seen"] = true
	of[id] = facts
	noted.emit(kind, id, fact)
	return true


## Notes place kind `kind` (Places) seen at column `cell`, unless one of the kind is known
## within Places.same of it; whether that was new.
func find_place(kind: String, cell: Vector2i) -> bool:
	if places.size() >= PLACES_MOST or place_near(kind, cell, Places.same(kind)) or not Places.known(kind):
		return false
	if Places.lair(kind):
		var homes := places.filter(func(p: Array) -> bool: return Places.lair(p[0]))
		if homes.size() >= LAIRS_MOST:
			places.erase(homes[0])
	places.append([kind, cell.x, cell.y])
	noted.emit("places", kind, "%d,%d" % [cell.x, cell.y])
	return true


## Place number `i` of `places` is there no more (a beast's home grown over or dug away, Places).
func forget_place(i: int) -> void:
	var p: Array = places[i]
	places.remove_at(i)
	noted.emit("places", p[0], "%d,%d" % [p[1], p[2]])


## Whether a place of kind `kind` is known within `reach` cells of column `cell`.
func place_near(kind: String, cell: Vector2i, reach: int) -> bool:
	return _near(places, kind, cell, reach)


## Notes the land of biome `biome` (its id, one of Phenomena.LANDS) the character came to at column `cell`, unless one
## of the biome is known within Places.LAND_SAME of it; whether that was new.
func find_land(biome: String, cell: Vector2i) -> bool:
	if lands.size() >= LANDS_MOST or _near(lands, biome, cell, Places.LAND_SAME) or not Places.rare_land(biome):
		return false
	lands.append([biome, cell.x, cell.y])
	noted.emit("lands", biome, "%d,%d" % [cell.x, cell.y])
	return true


## The lands known that rare phenomenon `r` (a record of Phenomena) comes to: [biome id, x, z] each.
func lands_of(r: Dictionary) -> Array:
	return lands.filter(func(l: Array) -> bool: return l[0] in r.get("biomes", []))


## Whether `list` ([id, x, z] each) has one of `id` within `reach` cells of column `cell`.
static func _near(list: Array, id: String, cell: Vector2i, reach: int) -> bool:
	for p: Array in list:
		if p[0] == id and (Vector2i(p[1], p[2]) - cell).length_squared() <= reach * reach:
			return true
	return false


## What is known of animal `id`: its noted facts, and "caught" when the thing it turns into
## on a line or in a trap has been in the bag.
func creature_facts(id: String) -> Dictionary:
	var out: Dictionary = creatures.get(id, {}).duplicate()
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	for field: String in ["catch", "trapped"]:
		var thing: String = spec.get(field, "")
		if thing != "" and seen.has(Items.canon(thing)):
			out["caught"] = true
			out["seen"] = true
	return out


## The animals known (noted, or caught by the bag's word), ids.
func creature_ids() -> Array:
	var out := creatures.keys()
	for id: String in AiRules.SPECIES:
		if id != AiRules.HUMAN and not creatures.has(id) and creature_facts(id).has("caught"):
			out.append(id)
	return out


## The id plant `id` of a save has now (a tree, a bush or a herb, by its `was`), "" for
## none loaded.
static func plant_canon(id: String) -> String:
	for kind: String in PLANT_KINDS:
		var c := Content.canon(kind, id)
		if not Content.find(kind, c).is_empty():
			return c
	return ""


## The record of plant `id` (a tree, a bush or a herb), {} for none loaded.
static func plant_record(id: String) -> Dictionary:
	for kind: String in PLANT_KINDS:
		var r: Dictionary = Content.find(kind, id)
		if not r.is_empty():
			return r
	return {}


func to_dict() -> Dictionary:
	var c := {}
	for id: String in creatures:
		c[id] = creatures[id].keys()
	var p := {}
	for id: String in plants:
		p[id] = plants[id].keys()
	return {"seen": seen.keys(), "known": _known.keys(), "creatures": c, "plants": p, "events": events.keys(), "records": records.duplicate(),
		"places": places.map(func(p: Array) -> Array: return p.duplicate()), "lands": lands.map(func(p: Array) -> Array: return p.duplicate())}


## The recipes the items seen would open but the skill's level not yet: recipe id ->
## [skill role, level] (the knowledge book shows them with the level they want); of those made at
## one of `stations` alone, when any are given (the craft tab opened at a station).
func locked(stations := []) -> Dictionary:
	var out := {}
	for r in Crafting.RECIPES:
		if (stations.is_empty() or r.at in stations) and not _known.has(r.id) and Crafting.is_known(r, seen) and not Crafting.level_reached(r, skills):
			out[r.id] = [Crafting.skill_role(r), int(r.level)]
	return out


## Whether an article opened by event `opens` (a `guide` record's) is open.
func opens(event: String) -> bool:
	return event == "start" or events.has(event)


## Whether article `r` (a `guide` record) is open: its event lived through, or one of its rare phenomena met.
func reads(r: Dictionary) -> bool:
	return opens(r.opens) or r.get("phenomena", []).any(func(id: String) -> bool: return events.has(id))


## Fills the knowledge from to_dict() data; unknown items are left out, and the
## recipes known then are not announced again.
func from_dict(d: Dictionary) -> void:
	var whole := {"seen": [], "known": [], "creatures": {}, "plants": {}, "events": [], "records": {}, "places": [], "lands": []}
	take(whole.merged(d, true))
	# What was known stays known (a faded skill keeps its recipes); a save from before the
	# levels (no "known") keeps every recipe its items opened.
	var levels = skills if d.get("known") is Array else null
	for r in Crafting.ALL:
		if Crafting.is_known(r, seen, levels):
			_known[r.id] = true


## Takes the parts of to_dict() data that `d` has, the rest stays as it is: what a client is told when something new is
## known (Protocol.KNOWLEDGE). The recipes known are those told, none is looked for here: going over them all took 3-5 ms
## of a PC's frame, once a second of a walk past new plants. The recipes not known before, in the order told.
func take(d: Dictionary) -> PackedStringArray:
	var fresh: PackedStringArray = []
	if d.has("seen"):
		seen = {}
		for id in d.seen if d.seen is Array or d.seen is PackedStringArray else []:
			if id is String and Items.has(Items.canon(id)):
				seen[Items.canon(id)] = true
	if d.has("known"):
		var was := _known
		_known = {}
		for id: Variant in d.known if d.known is Array else []:
			var now: String = Crafting.canon(id) if id is String else ""
			if Crafting.BY_ID.has(now) and not _known.has(now):
				_known[now] = true
				if not was.has(now):
					fresh.append(now)
	if d.has("creatures"):
		creatures = _facts_from(d.creatures, CREATURE_FACTS, func(id: String) -> String:
			var c := Content.canon("creatures", id)
			return c if c != AiRules.HUMAN and AiRules.SPECIES.has(c) else "")
	if d.has("plants"):
		plants = _facts_from(d.plants, PLANT_FACTS, plant_canon)
	if d.has("records"):
		records = {}
		var best: Variant = d.records
		for id: Variant in best if best is Dictionary else {}:
			if id is String and Items.has(Items.canon(id)) and (best[id] is int or best[id] is float) and int(best[id]) > 0:
				records[Items.get_item(Items.canon(id)).id] = int(best[id])
	if d.has("events"):
		events = {}
		for e: Variant in d.events if d.events is Array else []:
			if e is String and (e in EVENTS or Phenomena.BY_ID.has(Content.canon("phenomena", e))):
				events[e if e in EVENTS else Content.canon("phenomena", e)] = true
	if d.has("places"):
		places = _spots_from(d.places, Places.known, PLACES_MOST)
	if d.has("lands"):
		lands = _spots_from(d.lands, Places.rare_land, LANDS_MOST)
	return fresh


## The places or lands of saved or sent data `found` ([id, x, z] each) whose id `known` takes, at most `most`.
static func _spots_from(found: Variant, known: Callable, most: int) -> Array:
	var out := []
	for p: Variant in (found if found is Array else []):
		if p is Array and p.size() == 3 and p[0] is String and known.call(p[0]) and (p[1] is int or p[1] is float) \
				and (p[2] is int or p[2] is float) and out.size() < most:
			out.append([p[0], int(p[1]), int(p[2])])
	return out


## {id -> [facts]} of saved or sent data, `facts` alone, as {id -> {fact -> true}}: each id
## as `canon` gives it (a renamed record by its `was`, Content.canon), "" for one gone
## (audit DATA-107).
static func _facts_from(saved: Variant, facts: Array, canon: Callable) -> Dictionary:
	var out := {}
	if not saved is Dictionary:
		return out
	for was: Variant in saved:
		var list: Variant = saved[was]
		if not was is String or not list is Array:
			continue
		var id: String = canon.call(was)
		if id == "":
			continue
		var of: Dictionary = out.get(id, {})
		for f: Variant in list:
			if f is String and f in facts:
				of[f] = true
		if not of.is_empty():
			of["seen"] = true
			out[id] = of
	return out
