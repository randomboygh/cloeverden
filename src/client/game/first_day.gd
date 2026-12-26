extends RefCounted
## A newcomer's first day (decision 242, backlog 2ш item 1): the milestones of the knowledge book's article that has
## `steps` (guide, content_schema.gd), which of them the player's character has come to, the one that comes next and
## what is left of it: the line on the screen (NextStep) and the article's card (FirstDayRows) tell it. Only told:
## nothing is given for a milestone (decision 92), and none has to be done.
##
## The milestones are the mods' data; what counts as done is read off the client's own copies: the knowledge (a thing
## that was in the bag, a night lived through), the places to come back at (the character's own bed), the land.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")

## What is left of a milestone (left, `do`): a raw thing to find, a part to make first, the thing itself to make, its
## station to stand by, the thing made to set down, or only the milestone's own words.
enum {FIND, PART, MAKE, STAND, SET, WORDS}

## How many parts deep a recipe is taken apart (a plank for a board for a table is two).
const DEEP := 4
## The daylight under which the dusk's milestone comes first: the sun is low, the night (Notice.NIGHT) near.
const DUSK := 0.6

## Thing -> the recipe it is made by (recipe_of), and the recipes loaded these were taken from: the line looks a few
## times a second, and there are hundreds of them.
static var _ways := {}
static var _ways_of: Array = []


## The article with the milestones ({} for none).
static func article() -> Dictionary:
	for r: Dictionary in Content.records("guide"):
		if not r.steps.is_empty():
			return r
	return {}


## The milestones told in this game, in order: those of a server only on one, none whose thing the mods loaded lack.
static func steps(game) -> Array:
	return article().get("steps", []).filter(func(s: Dictionary) -> bool:
		return (s.when != "server" or on_server(game)) and (s.item == "" or Items.has(s.item)))


## Whether the game goes on a server, not one's own.
static func on_server(game) -> bool:
	return game.get("link") != null and game.link.welcomed()


## Whether milestone `s` is done.
static func done(s: Dictionary, game) -> bool:
	var knows = game.workshop.knowledge
	match s.done:
		"bed":
			var places: Array = game.character.respawns
			return places.any(func(r: Array) -> bool: return r[0] == "[at_your_bed]")
		"land":
			return game.land.has_own()
		"dawn":
			return knows.events.has("dawn")
	if knows.seen.has(s.item):
		return true
	# A better tool of the same class does as well.
	var kind := str(Items.get_item(s.item).get("tool", "none"))
	return kind != "none" and knows.seen.keys().any(func(id: String) -> bool:
		return Items.get_item(id).get("tool", "none") == kind)


## The milestone that comes next, {} when all are done: the first not done; from the dusk on that of the night, once
## its fire can be made.
static func next(game) -> Dictionary:
	var open := steps(game).filter(func(s: Dictionary) -> bool: return not done(s, game))
	if game.clock.daylight() < DUSK and game.clock.time_of_day > 0.5 and game.clock.eclipse <= 0.0:
		var knows = game.workshop.knowledge
		for s: Dictionary in open:
			if s.when == "dusk" and (s.item == "" or knows.seen.has(s.item)):
				return s
	return open[0] if not open.is_empty() else {}


## What is left of milestone `s` now: {do (FIND…), item, have, need, recipe}. What the line cannot say in a few words of
## its own (a tool, any of a group of things, the season) is left to the milestone's words.
static func left(s: Dictionary, game) -> Dictionary:
	if s.line != "" or s.item == "":
		return {"do": WORDS, "item": s.item}
	var stock = game.workshop.stock()
	if s.done != "had" and stock.count(s.item) > 0:
		return {"do": SET, "item": s.item}
	var r := recipe_of(s.item)
	if r.is_empty():
		return {"do": FIND, "item": s.item, "have": 0, "need": 1}
	# What it takes from the world in all, with that of the parts still to make.
	var raw := {}
	var parts: Array = []
	_take_apart(r, 1, stock, raw, parts, 0)
	for id: String in raw:
		if stock.count(id) < raw[id]:
			return {"do": FIND, "item": id, "have": stock.count(id), "need": raw[id]}
	if not parts.is_empty():
		return {"do": PART, "item": parts[0].item, "have": parts[0].have, "need": parts[0].need, "recipe": parts[0].recipe}
	var stations: Dictionary = game.workshop.stations()
	if r.at != "" and not stations.has(r.at):
		return {"do": SET if stock.count(r.at) > 0 else STAND, "item": r.at}
	if not Crafting.can_make(r, stock, stations):
		return {"do": WORDS, "item": s.item}
	return {"do": MAKE, "item": s.item, "recipe": r.id}


## The recipe thing `id` is made by: of several, the one of the fewest things; {} for a thing found in the world.
static func recipe_of(id: String) -> Dictionary:
	if not is_same(_ways_of, Crafting.RECIPES):
		_ways_of = Crafting.RECIPES
		_ways = {}
		for r: Dictionary in Crafting.RECIPES:
			var best: Dictionary = _ways.get(r.makes, {})
			if (best.is_empty() or r.needs.size() < best.needs.size()) and Crafting.possible(r):
				_ways[r.makes] = r
	return _ways.get(id, {})


## Adds to `raw` (item -> how many) what `runs` of recipe `r` take from the world and to `parts` what is to be made
## for it first, the deepest first: a need short of `stock` that a recipe makes by hand is taken apart in its turn.
static func _take_apart(r: Dictionary, runs: int, stock, raw: Dictionary, parts: Array, deep: int) -> void:
	for id: String in r.needs:
		var need := int(r.needs[id]) * runs
		var have: int = stock.count(id)
		var k := recipe_of(id) if deep < DEEP and not _found(id) else {}
		if k.is_empty():
			raw[id] = int(raw.get(id, 0)) + need
		elif have < need:
			_take_apart(k, ceili(float(need - have) / int(k.count)), stock, raw, parts, deep + 1)
			parts.append({"item": id, "have": have, "need": need, "recipe": k.id})


## Whether thing `id` is told to come from the world (the article's `finds`), though some recipe makes it too (fiber
## of weeds).
static func _found(id: String) -> bool:
	return article().get("finds", []).any(func(f: Dictionary) -> bool: return f.item == id)


## The words where thing `id` is found (a key), "" for none.
static func where(id: String) -> String:
	for f: Dictionary in article().get("finds", []):
		if f.item == id:
			return f.title
	return ""
