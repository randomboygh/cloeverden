extends RefCounted
## What is cut on a carved pole (an item with `carvings`, backlog 2ad item 5; the user's picks 2026-12-29 1Б 2А 3Б 4А): one
## to `carvings.most` heads of beasts one over another, painted or bare wood, picked at any time and for nothing in the pole's
## window (PoleWindow, Placed.carve). Kept as the placed thing's text (a slot's text in the bag), as a sign keeps its words:
## the beasts from the lowest up, joined by commas, then PLAIN for bare wood ("bear,owl|plain"). "" is a pole as it is made:
## its first beasts, painted.

const Items := preload("res://src/shared/content/items.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")

const PLAIN := "|plain"
## The longest text a client is let to send (Requests).
const MOST_TEXT := 200
## The levels in voxels of a head and of the log's foot under the lowest (tools/art/voxels/voxel_pole_art.gd).
const TALL := 10
const FOOT := 2


## The beasts item `item` is carved with, to pick from; empty for one that is no carved pole.
static func beasts(item: String) -> Array:
	return Items.get_item(item).get("carvings", {}).get("list", [])


## A carved pole, or a stone statue (Statues): what is cut on it is picked at a tap.
static func is_carved(item: String) -> bool:
	return not beasts(item).is_empty() or Statues.is_statue(item)


## The name of beast `beast` of pole `item`: a key.
static func title(item: String, beast: String) -> String:
	var titles: Array = Items.get_item(item).get("carvings", {}).get("titles", [])
	var i := beasts(item).find(beast)
	return titles[i] if i >= 0 and i < titles.size() else beast


## Text `text` of pole `item` read: {"beasts": from the lowest up, one at least, "painted"}.
static func read(item: String, text: String) -> Dictionary:
	var known := beasts(item)
	var most := int(Items.get_item(item).get("carvings", {}).get("most", 3))
	var out: Array[String] = []
	for word in text.left(MOST_TEXT).trim_suffix(PLAIN).split(",", false):
		if word in known and out.size() < most:
			out.append(word)
	if out.is_empty():
		for word: String in known.slice(0, most):
			out.append(word)
	return {"beasts": out, "painted": not text.ends_with(PLAIN)}


static func write(beasts_up: Array, painted: bool) -> String:
	return ",".join(beasts_up) + ("" if painted else PLAIN)


## Text `text` made safe: only beasts pole `item` has, no more than fit on it.
static func clean(item: String, text: String) -> String:
	if text == "" or not is_carved(item):
		return ""
	if Statues.is_statue(item):
		return Statues.clean(text)
	var is_cut := read(item, text)
	return write(is_cut.beasts, is_cut.painted)


## How high pole `item` with text `text` stands, in cells; a statue not cut yet 0, as high as its model.
static func height(item: String, text: String) -> float:
	if Statues.is_statue(item):
		return Statues.height(text)
	return (FOOT + TALL * read(item, text).beasts.size()) / 8.0
