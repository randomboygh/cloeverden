extends RefCounted
## world.json as text for a save that comes again and again (the server's ServerStore and
## single player's SaveGame, audit NET-4, DATA-103): joined from the JSON text of its parts,
## each part made again only when its data changed (its hash), and the things placed each
## only when that thing changed (`_placed_text`), without indents; a big world's save does
## not stringify every chest each time. `due` says whether world.json needs writing at all:
## when a part but the clock (CLOCK_PARTS) changed since it was last written (`written`),
## else at the latest WORLD_EVERY seconds after that (a crash loses at most that much of
## the clock). Single player's record of the player is made so too (`parts_of`, `joined`):
## the melodies, most of its text, seldom change.

## world.json is written again at the latest this many seconds after the last time when
## only the clock moved (CLOCK_PARTS).
const WORLD_EVERY := 60.0
## The parts of world.json that change with time alone.
const CLOCK_PARTS := ["sky", "played", "saved"]

## Seconds since world.json was last written (`tick`, `written`).
var since := 0.0
## The parts of world.json last written but CLOCK_PARTS, as JSON text by name.
var _written := {}
## The JSON text of each part as last made (parts_of), by name: [hash of its data, text].
var _part_texts := {}
## The JSON text of each thing placed as last made, by _thing_key: [cell, item, text].
var _thing_texts := {}


## Counts the time since world.json was written.
func tick(delta: float) -> void:
	since += delta


## The JSON text of each part of world.json (`d`, without "placed", and the things of
## Placed `placed`), by name (parts_of).
func texts_of(d: Dictionary, placed) -> Dictionary:
	var rest := d.duplicate()
	rest.erase("placed")
	var out := parts_of(rest)
	out.placed = _placed_text(placed)
	return out


## The JSON text of each part of `d`, by name: the text made before when the part's data
## hashes the same.
func parts_of(d: Dictionary) -> Dictionary:
	var out := {}
	var kept := {}
	for name: String in d:
		var h := hash(d[name])
		var was: Array = _part_texts.get(name, [])
		var text: String = was[1] if not was.is_empty() and was[0] == h else JSON.stringify(d[name])
		kept[name] = [h, text]
		out[name] = text
	_part_texts = kept
	return out


## Whether world.json of `parts` (texts_of) needs writing: a part but the clock changed
## since it was last written, WORLD_EVERY seconds went by, or `whole` (a stop).
func due(parts: Dictionary, whole := false) -> bool:
	return whole or since >= WORLD_EVERY or _lasting(parts) != _written


## world.json of `parts` was written (and moved into place).
func written(parts: Dictionary) -> void:
	_written = _lasting(parts)
	since = 0.0


## The JSON text of the whole from its parts' texts (texts_of, parts_of), the names in order.
static func joined(parts: Dictionary) -> String:
	var names := parts.keys()
	names.sort()
	var out := PackedStringArray()
	for name: String in names:
		out.append(JSON.stringify(name) + ":" + parts[name])
	return "{" + ",".join(out) + "}"


static func _lasting(parts: Dictionary) -> Dictionary:
	var out := parts.duplicate()
	for name: String in CLOCK_PARTS:
		out.erase(name)
	return out


## The things of `placed` as JSON text, as Placed.to_list() would be: each thing's text
## made again only when the thing changed (_thing_key) or is new; texts of things gone are
## dropped.
func _placed_text(placed) -> String:
	var texts := PackedStringArray()
	var kept := {}
	for list: Array in [placed.things, placed.lights]:
		for e: Dictionary in list:
			var key := _thing_key(e)
			var was: Variant = _thing_texts.get(key)
			if was == null or was[0] != e.cell or was[1] != e.item:
				was = [e.cell, e.item, JSON.stringify(placed.record(e))]
			kept[key] = was
			texts.append(was[2])
	_thing_texts = kept
	return "[" + ",".join(texts) + "]"


## What thing `e` is now, as a number that changes with any of its fields (the engine's
## hash of its dictionary, which holds its Inventory as itself) or what it holds (the
## Inventory's `stamp`): cheap, nothing of a chest's slots is read.
static func _thing_key(e: Dictionary) -> int:
	var h := e.hash()
	var inv: Variant = e.get("items")
	if inv != null:
		h = (h << 32) ^ inv.stamp
	return h
