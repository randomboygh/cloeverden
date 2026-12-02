extends RefCounted
## What a character knows (plan/design/crafting.md, "Открытие рецептов"): the items
## that have been in the bag, and so the recipes made of them. The knowledge book
## (plan/design/ui.md, section 5) will show it. Saved with the player.

const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")

## A recipe became known: its id.
signal learned(recipe: String)
## The recipes one look at the bag made known, after their `learned` each.
signal learned_all(recipes: PackedStringArray)

## Item ids that have been in the bag -> true.
var seen := {}
## Recipe ids known so far -> true, so each is announced once.
var _known := {}


## Notes the items now in bag `inv`; recipes they complete are learned (and announced
## unless `announce` is false).
func look_at(inv, announce := true) -> void:
	var fresh := false
	for s in inv.slots:
		if s != null and not seen.has(s[0]):
			seen[s[0]] = true
			fresh = true
	if not fresh:
		return
	var ids: PackedStringArray = []
	for r in Crafting.RECIPES:
		if not _known.has(r.id) and Crafting.is_known(r, seen):
			_known[r.id] = true
			if announce:
				learned.emit(r.id)
				ids.append(r.id)
	if not ids.is_empty():
		learned_all.emit(ids)


func knows(r: Dictionary) -> bool:
	return _known.has(r.id)


## Recipes known, in the order of the data files.
func recipes() -> Array:
	return Crafting.RECIPES.filter(knows)


## The recipes one thing short of known, the knowledge book's «почти известные»
## (decision 200): possible, not known, using up two things or more, all of them had
## but one: recipe id -> the item never had. A recipe of one thing is left out, so the
## book never shows what an item not yet found makes; so is one whose missing thing is
## made only by recipes not known (an iron bar before the bloomery), so it never looks
## more than a step ahead. A thing no recipe makes (found in the world) is a step.
func almost() -> Dictionary:
	var made := {}
	var near := {}
	for r in Crafting.RECIPES:
		made[r.makes] = true
		if _known.has(r.id):
			near[r.makes] = true
	var out := {}
	for r in Crafting.RECIPES:
		if _known.has(r.id) or r.needs.size() < 2 or not Crafting.possible(r):
			continue
		var missing := ""
		var short := 0
		for id in r.needs:
			if not seen.has(id):
				short += 1
				missing = id
		if short == 1 and (near.has(missing) or not made.has(missing)):
			out[r.id] = missing
	return out


func to_dict() -> Dictionary:
	return {"seen": seen.keys()}


## Fills the knowledge from to_dict() data; unknown items are left out, and the
## recipes known then are not announced again.
func from_dict(d: Dictionary) -> void:
	seen = {}
	for id in d.get("seen", []):
		if id is String and Items.has(Items.canon(id)):
			seen[Items.canon(id)] = true
	_known = {}
	for r in Crafting.RECIPES:
		if Crafting.is_known(r, seen):
			_known[r.id] = true
