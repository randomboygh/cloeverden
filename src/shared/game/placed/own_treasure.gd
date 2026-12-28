extends RefCounted
## A treasure of one's own (backlog 2о item 8): a little chest (an item with `buries_to`, the "Treasure of one's own"
## bundle of "Tools") with things in it is buried from the bag (Protocol.BURY, ActionsDig.bury) where its owner
## stands: under the open sky, on ground a shovel digs that the world grew, where they may dig, not beside another
## chest. It lies in WorldData.buried as the traveller's do (Treasure), with what it holds and who buried it, and
## whoever digs there first, map or not, gets it (Treasure.dug), its map in their bag spent.
## Its owner is given the map (`buries_to`, an item with `own_map`): the place drawn from above as it was that day
## (`sketch`), a cross on the map and minimap of whoever has it in the bag, and a hint of a few words its maker writes
## (`write`, Protocol.MAP_WRITE), signed by itself; anyone else only reads it. It goes anywhere a thing does: given
## away, into a chest, into a bottle for the sea.
##
## The map's text: the spot "x,z" (as on the traveller's map, Treasure.spot_of), the number and the name of who
## buried it, the hint (lines joined by "\n") and the sketch, joined by SEP.
## A rule of the server: it takes the one acting as `who`; what changes is told by the bag's own signal.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const SEP := "\u001e"
const AUTHOR_MOST := 24
## How many letters and lines a hint has.
const LETTERS := 200
const LINES := 6
## How many chests one player keeps buried at once.
const OWN_MOST := 5
## The most chests a world keeps buried, the travellers' too (a save is checked against it).
const MOST := 4096
## No two chests nearer than this (columns each way): one dug cell finds one (Treasure.NEAR).
const APART := 3
## The sketch: SIDE marks a row, one for every STEP columns, the cross on the middle one.
const SIDE := 33
const STEP := 2
## Its marks: nothing known, water, sand, grass, earth, rock, snow or ice, a tree's crown, something built. A capital
## letter: the ground falls away to the south-east of it by a level or more.
const UNKNOWN := "."
const WATER := "w"
const SAND := "s"
const GRASS := "g"
const EARTH := "e"
const ROCK := "r"
const SNOW := "n"
const TREE := "t"
const BUILT := "b"
const MARKS := "wsgerntb"


## Whether item `id` is a chest to bury (`buries_to`).
static func buries(id: String) -> bool:
	return id != "" and Items.get_item(id).get("buries_to", "") != ""


## Whether item `id` is the map of a chest a player buried (`own_map`).
static func is_map(id: String) -> bool:
	return id != "" and Items.get_item(id).get("own_map", false)


## Map text `text` read: {"at" (as text, "x,z"), "by" (-1 none), "author", "hint", "sketch"}.
static func read(text: String) -> Dictionary:
	var f := text.split(SEP)
	if f.size() != 5:
		return {"at": "", "by": -1, "author": "", "hint": "", "sketch": ""}
	return {"at": f[0], "by": int(f[1]) if f[1].is_valid_int() else -1, "author": f[2], "hint": f[3], "sketch": f[4]}


static func _text(m: Dictionary) -> String:
	return SEP.join(PackedStringArray([m.at, str(m.by), m.author, m.hint, m.sketch]))


## Map text `text` made by player `to` where one of the numbers `from` made it, else as it is (OwnPlayer).
static func signed_anew(text: String, from: Array, to: int) -> String:
	var m := read(text)
	if not m.by in from:
		return text
	m.by = to
	return _text(m)


## Words `hint` as a map keeps them: each line made safe (Protocol.clean_text), at most LINES lines and LETTERS
## letters in all, the empty lines at the end dropped.
static func clean(hint: String) -> String:
	var out: Array[String] = []
	var left := LETTERS
	for line in hint.left(LETTERS * 4).split("\n"):
		if out.size() >= LINES or left <= 0:
			break
		var safe := Protocol.clean_text(line, left)
		out.append(safe)
		left -= safe.length() + 1
	while not out.is_empty() and out[-1] == "":
		out.pop_back()
	return "\n".join(out)


## `who` writes `hint` on the map in slot `i` of their bag, one they made ("" wipes it). True if the map says it.
static func write(who, i: int, hint: String) -> bool:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not is_map(s[0]):
		return false
	var m := read(Inventory.text_of(s))
	if m.at == "" or m.by != _id(who):
		return false
	m.hint = clean(hint)
	var text := _text(m)
	if text != Inventory.text_of(s):
		inv.slots[i] = Inventory.stack(s[0], 1, 0, null, Inventory.quality(s), text)
		inv.changed.emit()
	return true


## The shovel `who` buries with: the first in their bag, "" for none.
static func shovel(who) -> String:
	for s in who.inventory.slots:
		if s != null and Items.get_item(s[0]).get("tool", "none") == "shovel":
			return s[0]
	return ""


## The column `who` stands in, and the ground's cell under them there.
static func ground_under(who, world) -> Vector3i:
	var x := floori(who.position.x / WorldData.CELL)
	var z := floori(who.position.z / WorldData.CELL)
	return Vector3i(x, world.surface_y(x, z) - 1, z)


## Why `who` cannot bury the chest in slot `i` of their bag where they stand: "" when they can, else a phrase key.
## Whose land it is is asked apart (ActionsDig.bury).
static func why_not(who, i: int, world) -> String:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or not buries(s[0]):
		return "[no_treasure_to_bury]"
	var inside: Variant = inv.contents(i)
	if not inside is Dictionary or not inside.get("slots", []).any(func(t: Variant) -> bool: return t is Array and not t.is_empty()):
		return "[put_things_into_the_chest_first]"
	if shovel(who) == "":
		return "[take_a_shovel_to_bury]"
	var c := ground_under(who, world)
	var level := floori(who.position.y / WorldData.CELL + 0.01)
	# In a cave, in a house or on a tree the column's top is not what they stand on.
	if c.y < 1 or absi(level - (c.y + 1)) > 1 or not world.is_natural(c.x, c.y, c.z):
		return "[bury_in_open_ground]"
	var m: int = world.get_cell(c.x, c.y, c.z)
	if Mat.is_laid(m) or not Mat.RECORDS[m].dig in ["hand", "shovel"] or world.field_at(c) != null:
		return "[bury_in_open_ground]"
	for z in range(c.z - APART + 1, c.z + APART):
		for x in range(c.x - APART + 1, c.x + APART):
			if world.buried.has(Vector2i(x, z)):
				return "[something_is_buried_here]"
	if world.buried.size() >= MOST or _own(world, _id(who)) >= OWN_MOST:
		return "[too_many_treasures_buried]"
	return ""


## How many chests player `by` has buried.
static func _own(world, by: int) -> int:
	var n := 0
	for at: Vector2i in world.buried:
		var b: Variant = world.buried[at]
		if b is Dictionary and int(b.by) == by:
			n += 1
	return n


## The chest in slot `i` of the bag of `who` (why_not says it may) goes into the ground under them, and its map comes
## into the slot it lay in. `now`: the day (Clock.now), from which what spoils in it is aged when it is dug up.
static func put(who, i: int, world, now := 0.0) -> void:
	var inv = who.inventory
	var s: Array = inv.slots[i]
	var c := ground_under(who, world)
	var at := Vector2i(c.x, c.z)
	var name: String = str(who.get("player_name")) if who.get("player_name") != null else ""
	world.buried[at] = {"item": s[0], "by": _id(who), "held": inv.contents(i).duplicate(true), "q": Inventory.quality(s),
		"text": Inventory.text_of(s), "day": now}
	var map: String = Items.get_item(Items.get_item(s[0]).buries_to).id
	inv.slots[i] = Inventory.stack(map, 1, 0, null, Inventory.NORMAL, _text({"at": "%d,%d" % [at.x, at.y], "by": _id(who),
		"author": Protocol.clean_text(name, AUTHOR_MOST), "hint": "", "sketch": sketch(world, at)}))
	inv.changed.emit()


## The place round column `at` from above, SIDE marks a row from the north-west.
static func sketch(world, at: Vector2i) -> String:
	var out := ""
	for j in SIDE:
		for i in SIDE:
			out += _mark(world, at.x + (i - SIDE / 2) * STEP, at.y + (j - SIDE / 2) * STEP)
	return out


static func _mark(world, x: int, z: int) -> String:
	var c: WorldData.Chunk = world.chunk_at(x, z)
	if c == null:
		return UNKNOWN
	var col := WorldData.col_of(x, z)
	if c.leaf[col] != 0 or c.logs[col] != 0:
		return TREE
	var y: int = WorldData.top_level(~c.air[col] & world.all_bits)
	if y < 0:
		return UNKNOWN
	if c.water[col] & (1 << y):
		return WATER
	var m: int = world.get_cell(x, y, z)
	var mark := EARTH
	if not world.is_natural(x, y, z) or Mat.is_laid(m):
		mark = BUILT
	elif m == Mat.GRASS or m == Mat.MOSS_GROUND or m == Mat.MYCELIUM:
		mark = GRASS
	elif m == Mat.BEACH or m == Mat.BANK:
		mark = SAND
	elif m == Mat.SNOW or m == Mat.ICE:
		mark = SNOW
	elif Mat.RECORDS[m].dig == "pickaxe":
		mark = ROCK
	var next: int = world.surface_y(x + STEP, z + STEP)
	return mark.to_upper() if next != 0 and next - 1 < y else mark


static func _id(who) -> int:
	var id: Variant = who.get("id") if who != null else null
	return int(id) if id is int else 0


## A buried chest of a player as world.json keeps it after its column: [item, by, held, quality, text, day].
static func to_saved(b: Dictionary) -> Array:
	return [b.item, b.by, b.held, b.q, b.text, b.day]


## A chest of a save (to_saved) checked, null for a broken one.
static func from_saved(e: Array) -> Variant:
	if e.size() != 6 or not e[0] is String or not (e[1] is int or e[1] is float) or not e[2] is Dictionary \
			or not (e[3] is int or e[3] is float) or not e[4] is String or not (e[5] is int or e[5] is float):
		return null
	return {"item": e[0], "by": int(e[1]), "held": e[2], "q": int(e[3]), "text": e[4].left(Inventory.TEXT_MOST), "day": float(e[5])}
