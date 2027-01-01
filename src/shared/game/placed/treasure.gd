extends RefCounted
## The message bottle (decision 213, backlog 2г item 29): a storm now and then washes up on
## the sea's sand a bottle with a message from a traveller who walked here long ago
## (`washes_up`, Storms). Opened from the bag (`open`, Protocol.OPEN) it gives what its
## `opens.to` names: the empty bottle, a note with the traveller's words (one of the note's
## `notes`, kept as its slot's text) and a piece of a map (an item with `treasure_map`,
## given with a spot that many cells away as its slot's text, "x,z": on dry land the world
## grew, not in anyone's land), and the map's `treasure` is buried there
## (WorldData.buried, saved with the world). The holder's minimap and map mark the spot
## while the piece is in the bag (only theirs: the user's pick 2026-12-17). Whoever digs
## there first (`dug`, from ActionsDig.dig), map or not, finds the little chest holding
## `loot_count` things picked by its `loot` shares; a map of that spot in the digger's bag
## is spent. By the bottle's `opens.other_chance` its `opens.other` comes in the place of the note:
## a sheet of notes (`tune_titles`) with a number as its slot's text, from which SeaTune
## composes the same tune on the server and on every client (`tune_of`); read in the bag, it
## is heard and saved to the player's melodies (TuneWindow).

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const SeaTune := preload("res://src/shared/game/people/sea_tune.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")

## How many spots are tried for a map before the last one tried is taken as it is.
const TRIES := 24
## How near the spot (columns each way) a dug cell finds the chest: a finger on a phone is
## not a cell exact.
const NEAR := 1
## How many levels under the top of its column a dug cell still finds it.
const DEEP := 4
## The most chests a world keeps buried (a save is checked against it).
const MOST := OwnTreasure.MOST


## Whether item `id` is opened from the bag (`opens.to`).
static func opens(id: String) -> bool:
	return not Items.get_item(id).get("opens", {}).get("to", {}).is_empty()


## Whether item `id` is a piece of a map with a spot on it (`treasure_map`), or the map of a player's own treasure
## (`own_map`, OwnTreasure).
static func is_map(id: String) -> bool:
	return not Items.get_item(id).get("treasure_map", []).is_empty() or OwnTreasure.is_map(id)


## Whether item `id` is a sheet of notes with a tune on it (`tune_titles`).
static func is_tune(id: String) -> bool:
	return not Items.get_item(id).get("tune_titles", []).is_empty()


## Whether item `id` is read in the bag: a note with words, a piece of a map, a sheet of notes.
static func reads(id: String) -> bool:
	return not Items.get_item(id).get("notes", []).is_empty() or is_map(id) or is_tune(id)


## The tune of the sheet of notes in slot array `s` (its text the number it is composed
## from, named one of the sheet's `tune_titles` by it): a melody (Melody.clean), null for none.
static func tune_of(s) -> Variant:
	if s == null or not is_tune(s[0]):
		return null
	var text := Inventory.text_of(s)
	if not text.is_valid_int():
		return null
	var number := text.to_int()
	var titles: Array = Items.get_item(s[0]).tune_titles
	return SeaTune.compose(number, str(titles[posmod(number, titles.size())]))


## The spot of the map in slot array `s` (its text "x,z", an own map's first part), null for none.
static func spot_of(s) -> Variant:
	if s == null or not is_map(s[0]):
		return null
	var parts := Inventory.text_of(s).get_slice(OwnTreasure.SEP, 0).split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	return Vector2i(int(parts[0]), int(parts[1]))


## The spots of the maps in bag `inv`: [[slot, spot]...].
static func spots_in(inv) -> Array:
	var out := []
	if inv == null:
		return out
	for i in inv.slots.size():
		var at = spot_of(inv.slots[i])
		if at != null:
			out.append([i, at])
	return out


## Opens the thing in slot `i` of the bag of `who` (it has `opens.to`): it goes, and what
## it opens into comes in its place, a note with its words, a map with a spot round where
## `who` stands (spot). `gen` lays the land out where no chunk is made yet (null: only the
## chunks there are looked at). False when the slot holds nothing to open or the bag
## lacks the room.
static func open(who, i: int, world, territory, gen) -> bool:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not opens(s[0]):
		return false
	# A bottle a player sent by sea gives what they put in it (SeaPost).
	if SeaPost.sealed(s[0]):
		return SeaPost.open(who, i)
	var gives: Dictionary = Items.get_item(s[0]).opens.to
	var free := 0
	for k in inv.slots.size():
		if inv.slots[k] == null:
			free += 1
	# The opened thing's own slot frees up when it was the last of its stack.
	if free + (1 if int(s[1]) == 1 else 0) < gives.size():
		who.nag("full", "[the_bag_is_full]")
		return false
	var id: String = s[0]
	var instead: String = Items.get_item(id).get("opens", {}).get("other", "")
	var swap := instead != "" and Items.has(instead) and Dice.unit() < float(Items.get_item(id).get("opens", {}).get("other_chance", 0.0))
	inv.take_slot(i, 1)
	var from := Vector2i(floori(who.position.x / WorldData.CELL), floori(who.position.z / WorldData.CELL))
	for give: String in gives:
		var out := give
		if swap and not Items.get_item(give).get("notes", []).is_empty():
			out = instead
			swap = false
		var item := Items.get_item(out)
		for n in int(gives[give]):
			var text := ""
			if is_tune(out):
				text = str(1 + Dice.below(1 << 30))
			var notes: Array = item.get("notes", [])
			if not notes.is_empty():
				text = str(notes[Dice.below(notes.size())])
			if is_map(out):
				var at := spot(world, territory, gen, from, item.treasure_map)
				text = "%d,%d" % [at.x, at.y]
				if world.buried.size() < MOST:
					world.buried[at] = Items.get_item(out).get("treasure", "")
			Inventory.give_or_lay(who, Items.get_item(out).get("id", out), 1, 0, Inventory.NORMAL, text)
	who.say(Lang.line("[opened_s]", [Items.title(id)]))
	return true


## A spot for a map from column `from`: a column [least, most] cells away (`reach`) on
## dry land the world grew, above the sea, not in a mountain, a cave's mouth or water
## (within two columns), not in anyone's land. Laid out by `gen` (the same land the
## chunks will be built with), else read off the chunks there are; the last one tried when
## none of TRIES fits.
static func spot(world, territory, gen, from: Vector2i, reach: Array) -> Vector2i:
	var at := from
	for t in TRIES:
		var a := Dice.angle()
		var d := Dice.between(float(reach[0]), float(reach[1]))
		at = from + Vector2i(roundi(cos(a) * d), roundi(sin(a) * d))
		if _fits(world, territory, gen, at):
			return at
	return at


static func _fits(world, territory, gen, at: Vector2i) -> bool:
	var y: int
	if gen != null:
		var lay: Dictionary = gen.lay_out(at.x - 2, at.y - 2, 5, 5)
		for j in 25:
			if lay.water[j] >= 0:
				return false
		var c := 12
		if lay.kind[c] == gen.MOUNTAIN or lay.pit[c] != 0 or lay.cut[c] != 0 or lay.descent[c] != 0 or lay.grotto[c] != 0:
			return false
		y = lay.heights[c]
	else:
		y = world.surface_y(at.x, at.y)
		if y <= 0 or world.get_cell(at.x, y - 1, at.y) == Mat.WATER:
			return false
	if y <= world.sea_level + 1 or y >= world.size_y - 4:
		return false
	return territory == null or territory.claim_at(Vector3i(at.x, y, at.y)).is_empty()


## Cell `c` was dug by `who`: when a chest lies buried in its column or one beside it
## (WorldData.buried, within NEAR) and the cell is no deeper than DEEP under the column's
## top, it comes up full (fill) into the bag, or is laid at `at` with its things beside it
## when the bag has no room, and a map of that spot in the bag is spent. A chest a player buried (OwnTreasure) comes
## up with what they put in it, aged to day `now` (Clock.now; -1: as it was). The item found, "" for none.
static func dug(who, c: Vector3i, world, at: Vector3, now := -1.0) -> String:
	if world.buried.is_empty():
		return ""
	var spot_at = null
	for dz in range(-NEAR, NEAR + 1):
		for dx in range(-NEAR, NEAR + 1):
			if spot_at == null and world.buried.has(Vector2i(c.x + dx, c.z + dz)):
				spot_at = Vector2i(c.x + dx, c.z + dz)
	if spot_at == null:
		return ""
	var top: int = world.surface_y(c.x, c.z)
	if top > 0 and c.y < top - 1 - DEEP:
		return ""
	var own: Variant = world.buried[spot_at] if world.buried[spot_at] is Dictionary else null
	var box: String = str(world.buried[spot_at] if own == null else Items.canon(own.item))
	world.buried.erase(spot_at)
	var inv = who.get("inventory")
	if inv != null:
		for pair: Array in spots_in(inv):
			if pair[1] == spot_at:
				inv.use_slot(pair[0], 1)
				break
	if box == "" or not Items.has(box):
		return ""
	box = Items.get_item(box).id
	var held = Inventory.new(int(Items.get_item(box).get("storage", 4)))
	if own == null:
		fill_into(held, box)
	else:
		held.from_dict(own.held)
		if now > own.day:
			held.spoil(now - own.day, Inventory.DEEP_RATE)
	var q: int = Inventory.NORMAL if own == null else own.q
	var text: String = "" if own == null else own.text
	if inv == null or inv.add(box, 1, 0, held.to_dict(), q, text) < 1:
		world.add_drop(box, at, Dice.angle(), Inventory.drop_data(Inventory.stack(box, 1, 0, null, q, text)))
		for s: Array in held.take_all():
			world.add_drop(s[0], at, Dice.angle(), Inventory.drop_data(s))
	if who.has_method("say"):
		who.say(Lang.line("[found_s]", [Items.title(box)]))
	return box


## Puts what chest `box` is found holding (fill) into `held`.
static func fill_into(held, box: String) -> void:
	var things := fill(box)
	for t: Array in things:
		held.add(t[0], t[1])
	_measure(held, things)


## Of the things `things` ([id, how many] each) lying in chest `held` the fine ones (Specimens) come apart, as far as it has
## slots for them.
static func _measure(held, things: Array) -> void:
	for t: Array in things:
		for text in Specimens.fine_of(t[0], t[1]):
			if (held.slots.has(null) or held.count(t[0], Inventory.PLAIN) == 1) and held.remove(t[0], 1, null, Inventory.PLAIN) == 1:
				held.add(t[0], 1, 0, null, Inventory.NORMAL, text)


## The chests buried (WorldData.buried) as world.json keeps them: [[x, z, item]...], a player's own [x, z, item, by,
## held, quality, text, day] (OwnTreasure.to_saved).
static func to_saved(world) -> Array:
	var out := []
	for col: Vector2i in world.buried:
		var b: Variant = world.buried[col]
		out.append([col.x, col.y] + (OwnTreasure.to_saved(b) if b is Dictionary else [b]))
	return out


## The chests saved (to_saved) back into `world`, checked.
static func from_saved(world, list: Variant) -> void:
	world.buried.clear()
	if not (list is Array):
		return
	for e in list:
		if e is Array and e.size() in [3, 8] and (e[0] is int or e[0] is float) and (e[1] is int or e[1] is float) \
				and e[2] is String and world.buried.size() < MOST:
			var b: Variant = e[2] if e.size() == 3 else OwnTreasure.from_saved(e.slice(2))
			if b != null:
				world.buried[Vector2i(int(e[0]), int(e[1]))] = b


## What chest `box` is found holding: `loot_count` things, each picked by the `loot`
## shares among the items the world has (a thing of a bundle left out is skipped), one of
## each a pick, [[id, 1]...].
static func fill(box: String) -> Array:
	var item := Items.get_item(box)
	var loot: Dictionary = item.get("loot", {})
	var pool := []
	var sum := 0.0
	for id: String in loot:
		if Items.has(id) and float(loot[id]) > 0.0:
			pool.append([Items.get_item(id).get("id", id), float(loot[id])])
			sum += float(loot[id])
	var out := []
	if pool.is_empty():
		return out
	var count: Array = item.get("loot_count", [1, 1])
	var n := int(count[0]) + Dice.below(int(count[1]) - int(count[0]) + 1)
	for k in n:
		var roll := Dice.unit() * sum
		for p: Array in pool:
			roll -= p[1]
			if roll <= 0.0:
				out.append([p[0], 1])
				break
	return out
