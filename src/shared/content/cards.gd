extends RefCounted
## The collectible cards (decision 253), read from `content/*/data/cards.yaml` (see Content): what each is a picture of,
## on which shelf of the album it stands and for what its parts are got. What a character has of them their Album keeps,
## what they do the server's CardDeeds hears; the album's pages and the card itself are drawn by the client
## (AlbumGrid, CardFace; docs/systems/cards.md).

const Content := preload("res://src/shared/content/content.gd")

## The shelves of the album, in its order (the `category` of a card).
const CATEGORIES := ["place", "sky", "beast", "craft", "fight", "road", "build", "food", "find", "crew"]
## The collections: what is caught and found is a card by itself, looked at as those of the album are. Their signs and colours
## follow the shelves' in the frames (`SIGNS`), and after them those a card names itself by its `sign` (sign_of).
const COLLECTIONS := ["trophy", "insect", "curio"]
const SIGNS := ["place", "sky", "beast", "craft", "fight", "road", "build", "food", "find", "crew", "trophy", "insect", "curio", "hunt"]
## The grades of a card, from the one put together of parts to the richest.
const GRADES := ["sketch", "copper", "silver", "gold", "gem"]
## What the grades and the shelves are called (keys).
const GRADE_NAMES := ["[card_sketch]", "[card_copper]", "[card_silver]", "[card_gold]", "[card_gem]"]
const CATEGORY_NAMES := {"place": "[card_places]", "sky": "[card_sky]", "beast": "[card_beasts]", "craft": "[card_craft]",
	"fight": "[card_fights]", "road": "[card_roads]", "build": "[card_buildings]", "food": "[card_food]", "find": "[card_finds]",
	"crew": "[card_company]", "trophy": "[card_trophies]", "insect": "[card_insects]", "curio": "[card_curios]"}
## How many parts a card of the first grade is put together of, and how many equal cards of a grade the next one is.
const PARTS := 4
const SAME := 3
## The fields of a way that name what the deed was done with (one of them, or the `word`).
const SUBJECTS := ["biome", "creature", "item", "plant", "tree", "phenomenon", "blueprint"]

## The cards that can be earned, shelf by shelf, by `order` (then id) on each.
static var ALL: Array = []
static var BY_ID := {}
## The cards of each shelf: category -> records.
static var SHELVES := {}
## Which cards a deed gives parts of: event -> {what it was done with (a record's id, a word, "" for anything) ->
## [[card, parts], ...]}.
static var WAYS := {}
## The cards of the collections: an item's id -> its record, and collection -> records.
static var OF := {}
static var KEPT := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	var every: Array = Content.records("cards").duplicate()
	every.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var one := [SIGNS.find(a.category), int(a.get("order", 100)), a.id]
		var two := [SIGNS.find(b.category), int(b.get("order", 100)), b.id]
		return one < two)
	ALL = every.filter(func(r: Dictionary) -> bool: return not r.get("ways", []).is_empty())
	BY_ID = {}
	SHELVES = {}
	WAYS = {}
	OF = {}
	KEPT = {}
	for r: Dictionary in every:
		if r.get("of", "") != "":
			OF[r.of] = r
			if not KEPT.has(r.category):
				KEPT[r.category] = []
			KEPT[r.category].append(r)
	for r: Dictionary in ALL:
		BY_ID[r.id] = r
		if not SHELVES.has(r.category):
			SHELVES[r.category] = []
		SHELVES[r.category].append(r)
		for w: Dictionary in r.ways:
			if not WAYS.has(w.event):
				WAYS[w.event] = {}
			var what := subject(w)
			if not WAYS[w.event].has(what):
				WAYS[w.event][what] = []
			WAYS[w.event][what].append([r, int(w.get("parts", 2))])


## What way `w` asks the deed to be done with: the id of the record it names, or its word.
static func subject(w: Dictionary) -> String:
	for f: String in SUBJECTS:
		if w.get(f, "") != "":
			return w[f]
	return w.get("word", "")


## The record of card `id`, of the album or of a thing of a collection (its card has the thing's own id); {} for none.
static func get_record(id: String) -> Dictionary:
	return BY_ID.get(id, OF.get(id, {}))


## The card of the thing `item` of a collection, {} for any other thing.
static func of_item(item: String) -> Dictionary:
	return OF.get(item, {})


## Whether `id` is a card of the album.
static func has(id: String) -> bool:
	return BY_ID.has(id)


## The cards deed `event` done with `what` gives parts of: [[card, parts], ...], those of any subject too.
static func of(event: String, what: String) -> Array:
	var by: Dictionary = WAYS.get(event, {})
	if what == "":
		return by.get("", [])
	return by.get(what, []) + by.get("", [])


## How many parts one card of grade `grade` (a place in GRADES) is made of.
static func parts_of(grade: int) -> int:
	return PARTS * int(pow(SAME, grade))


## The problems of the records, for the validator and the tests: a way that names nothing where something is needed.
static func check() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in ALL + OF.values():
		if r.get("picture", "") != "" and not Content.exists(Content.asset(r, r.picture)):
			out.append("card %s: no picture %s" % [r.id, r.picture])
	return out


## The sign on card `r` (SIGNS; "card_<sign>" its icon): its own `sign`, else its shelf's.
static func sign_of(r: Dictionary) -> String:
	return r.sign if r.get("sign", "") != "" else r.get("category", "")
