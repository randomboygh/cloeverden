extends RefCounted
## The ready blueprints (decision 231), read from `content/*/data/blueprints.yaml` (see Content): buildings the
## build mode's «Blueprints» tabs lay as a ghost at once (Plans.ready_copy, Protocol.PLAN_BLUEPRINT), each opened by
## a level of the building skill. A record's cells are letters in layers (content_schema.gd «blueprints»); here
## they become plain cells off the lowest corner, stretched and with parts swapped as asked. Shared: the server lays
## them from its own records, the client shows them.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")

## The kinds in the order of their tabs: homes, workshops and farm buildings, bridges and water, defence, the yard.
const KINDS := ["home", "work", "water", "guard", "yard"]
## Most times a stretched blueprint's middle is laid (1: as drawn; 0: left out).
const MOST_REPEATS := 8
## The forms a legend names (WorldData.FORM_RAMP, FORM_UPPER, FORM_STAIRS, FORM_HIP, FORM_NOTCH: content loads no
## world), and the sides it names (north, east, south, west).
const FORMS := {"ramp": 1, "upper": 2, "stairs": 3, "hip": 17, "notch": 16}
const SIDES := {"n": 0, "e": 1, "s": 2, "w": 3}

## The blueprints loaded, by kind (KINDS), level, then id.
static var ALL: Array = []
static var BY_ID := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	ALL = Content.records("blueprints").duplicate()
	ALL.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := KINDS.find(a.kind)
		var kb := KINDS.find(b.kind)
		if ka != kb:
			return ka < kb
		return a.level < b.level or (a.level == b.level and a.id < b.id))
	BY_ID = {}
	for r: Dictionary in ALL:
		BY_ID[r.id] = r


## The record of blueprint `id`, {} for none.
static func get_record(id: String) -> Dictionary:
	return BY_ID.get(id, {})


## The blueprints of kind `kind` that can be laid with the content loaded (possible), by level.
static func of_kind(kind: String) -> Array:
	return ALL.filter(func(r: Dictionary) -> bool: return r.kind == kind and possible(r))


## The blueprints that open at level `level` of the building skill (possible ones).
static func opened_at(level: int) -> Array:
	return ALL.filter(func(r: Dictionary) -> bool: return int(r.level) == level and possible(r))


## Whether every item blueprint `r` names is loaded (a part, a legend's item, a thing; a block placeable): a
## bundle switched off takes the blueprints made of its things away.
static func possible(r: Dictionary) -> bool:
	for id: String in _blocks_named(r):
		if Items.get_item(id).get("place", "") == "":
			return false
	for key in ["things", "extras"]:
		for t: Dictionary in r.get(key, []):
			if not Items.has(t.item):
				return false
	return true


## The block items blueprint `r` builds with: its parts' and those its legend names outright.
static func _blocks_named(r: Dictionary) -> Array:
	var out: Array = []
	var parts: Dictionary = r.get("parts", {})
	for ch: String in r.get("legend", {}):
		var tokens: PackedStringArray = String(r.legend[ch]).split(" ", false)
		if tokens.is_empty():
			continue
		var id: String = parts.get(tokens[0], tokens[0])
		if not id in out:
			out.append(id)
	return out


## Every item blueprint `r` may ask its builder for, each once: its blocks, the blocks its parts may be swapped for,
## what is built with it and its furniture (the content graph's check that each can be made or found).
static func asked(r: Dictionary) -> Array:
	var out := _blocks_named(r)
	for blocks: Array in r.get("swap", {}).values():
		out.append_array(blocks)
	for key in ["things", "extras"]:
		for t: Dictionary in r.get(key, []):
			out.append(t.item)
	var once := {}
	for id: String in out:
		once[id] = true
	return once.keys()


## Whether `swaps` (part → block item) are swaps blueprint `r` allows: each part one of its `swap` keys, each
## block one of that part's list.
static func swaps_fit(r: Dictionary, swaps: Dictionary) -> bool:
	var allowed: Dictionary = r.get("swap", {})
	for part: Variant in swaps:
		if not part is String or not allowed.has(part) or not swaps[part] is String or not swaps[part] in allowed[part]:
			return false
		if Items.get_item(swaps[part]).get("place", "") == "":
			return false
	return true


## How many cells blueprint `r` takes along its stretch axis for each extra repeat (0: not stretched).
static func period(r: Dictionary) -> int:
	var s: Array = r.get("stretch", [0, -1])
	return maxi(0, int(s[1]) - int(s[0]) + 1)


## Blueprint `r` as plain cells off its lowest corner, its stretched middle laid `repeats` times (1: as drawn), its
## parts swapped by `swaps` (part → block item; swaps_fit), its furniture with `furnish`: {"blocks": [[offset,
## item, form, down]], "things": [[item, offset of its north-west cell, turn, hang]], "size": Vector3i, "sunk": how many
## of its lowest levels go into the ground: its layer `ground` is the ground's top level (a floor in place of the top
## ground cell), the layers under it dug in}.
static func cells(r: Dictionary, repeats := 1, swaps := {}, furnish := false) -> Dictionary:
	var parts: Dictionary = r.get("parts", {}).duplicate()
	parts.merge(swaps, true)
	var p := period(r)
	var k := clampi(repeats, 0, MOST_REPEATS) if p > 0 else 1
	var st: Array = r.get("stretch", [0, -1])
	var along_x: bool = r.get("stretch_axis", "x") == "x"
	var rise := int(r.get("rise", 0))
	var spots := func(o: Vector3i) -> Array:
		# Where a cell drawn at `o` goes: once, or once for each repeat of the middle.
		if p == 0:
			return [o]
		var a := o.x if along_x else o.z
		var out: Array = []
		if a < int(st[0]):
			out.append(Vector3i(0, (k - 1) * rise, 0) + o)
		elif a > int(st[1]):
			out.append(_along(o, (k - 1) * p, along_x))
		else:
			for j in k:
				out.append(_along(o, j * p, along_x) + Vector3i(0, (k - 1 - j) * rise, 0))
		return out
	var blocks := {}
	var layers: Array = r.get("layers", [])
	for y in layers.size():
		var rows: Array = layers[y]
		for z in rows.size():
			var row: String = rows[z]
			for x in row.length():
				var ch := row[x]
				if ch == " " or ch == ".":
					continue
				var tokens: PackedStringArray = String(r.legend.get(ch, "")).split(" ", false)
				if tokens.is_empty():
					continue
				var item: String = parts.get(tokens[0], tokens[0])
				var form := 0
				var down := false
				for i in range(1, tokens.size()):
					if FORMS.has(tokens[i]):
						form = FORMS[tokens[i]] | int(SIDES.get(tokens[i + 1] if i + 1 < tokens.size() else "n", 0)) << 2
					elif tokens[i] == "down":
						down = true
				for c: Vector3i in spots.call(Vector3i(x, y, z)):
					blocks[c] = [item, form, down]
	var things: Array = []
	for key in (["things", "extras"] if furnish else ["things"]):
		for t: Dictionary in r.get(key, []):
			for c: Vector3i in spots.call(Vector3i(t.at[0], t.at[1], t.at[2])):
				things.append([t.item, c, int(t.turn), int(t.get("hang", 0))])
	var low := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var top := -low
	for c: Vector3i in blocks:
		low = low.min(c)
		top = top.max(c)
	for t: Array in things:
		low = low.min(t[1])
		top = top.max(t[1])
	if blocks.is_empty() and things.is_empty():
		return {"blocks": [], "things": [], "size": Vector3i.ONE, "sunk": 0}
	var out := {"blocks": [], "things": [], "size": top - low + Vector3i.ONE, "sunk": maxi(0, int(r.get("ground", 0)) + 1 - low.y)}
	var keys := blocks.keys()
	keys.sort()
	for c: Vector3i in keys:
		out.blocks.append([c - low, blocks[c][0], blocks[c][1], blocks[c][2]])
	for t: Array in things:
		out.things.append([t[0], t[1] - low, t[2], t[3]])
	return out


static func _along(o: Vector3i, n: int, along_x: bool) -> Vector3i:
	return o + (Vector3i(n, 0, 0) if along_x else Vector3i(0, 0, n))


## What is wrong with the loaded blueprints for the engine: a row of another width than `size`, a letter its legend
## lacks, a stretch outside it (an item no bundle of the set gives only takes the blueprint away: possible).
static func check() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in ALL:
		var size: Array = r.size
		var layers: Array = r.layers
		if not layers.is_empty() and layers.size() != int(size[1]):
			out.append("blueprints: `%s` has %d layers, its size says %d" % [r.id, layers.size(), size[1]])
		for layer: Array in layers:
			if layer.size() != int(size[2]):
				out.append("blueprints: `%s` has a layer of %d rows, its size says %d" % [r.id, layer.size(), size[2]])
				break
			for row: String in layer:
				if row.length() != int(size[0]):
					out.append("blueprints: `%s` has a row «%s» not %d long" % [r.id, row, size[0]])
					break
				for ch in row:
					if ch != " " and ch != "." and not r.legend.has(ch):
						out.append("blueprints: `%s` has no legend for «%s»" % [r.id, ch])
		var st: Array = r.stretch
		if period(r) > 0 and int(st[1]) >= int(size[0] if r.stretch_axis == "x" else size[2]):
			out.append("blueprints: `%s` stretches past its size" % r.id)
	return out
