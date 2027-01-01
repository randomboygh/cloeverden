extends RefCounted
## The things of the collections by their size (docs/systems/cards.md «Collections»). What is caught or found of one (a card
## with `of`, Cards.OF) is measured as it comes out of the world; one of the largest tenth of its kind comes apart from the
## others, its size and the name of who found it its text, "<size>|<name>", as a trophy fish does (Fishing.trophy_text), and
## is a card of copper, silver, gold or gem by how large it is. Any other is a sketch. On the ground, in a found chest it lies
## without a name: it takes that of whoever has it in the bag first (Workshop).

const Cards := preload("res://src/shared/content/cards.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const SEP := "|"
## Where each grade begins, from copper on: a share of the way from the least size that is kept apart to the largest.
const FROM := [0.0, 0.4, 0.7, 0.9]
## A size is its range at a roll of 0..1 raised to POW (oftener small than large), so the tenth that is kept apart begins
## at LINE of the range.
const POW := 3.0
const LINE := 0.73
## The most letters of the finder's name a text keeps.
const NAME_MOST := 24
## Of a heap that comes at once no more than so many are measured.
const MEASURED := 12
## The units: how many of a text's whole numbers make one, and how a size is written (a key).
const UNITS := {"kg": [1000.0, "[size_kg]"], "g": [10.0, "[size_g]"], "mm": [10.0, "[size_mm]"], "cm": [10.0, "[size_cm]"],
	"m": [100.0, "[size_m]"], "ct": [10.0, "[size_ct]"]}


## What unit thing `item` is measured in, "" for one of no collection.
static func unit(item: String) -> String:
	var r := Cards.of_item(item)
	return "" if r.is_empty() else "kg" if _fish(item) else r.get("unit", "")


## The sizes of thing `item`, whole numbers of its texts: [the least, the least that is kept apart, the largest]; [] for a
## thing without a size.
static func sizes(item: String) -> Array:
	var u := unit(item)
	if not UNITS.has(u):
		return []
	var rec := Items.get_item(item)
	var range: Array = rec.get("catch_weight", []) if _fish(item) else Cards.of_item(item).get("size", [])
	if range.size() < 2:
		return []
	var k: float = UNITS[u][0]
	var lo := float(range[0]) * k
	var hi := float(range[1]) * k
	return [maxi(1, roundi(lo)), roundi(float(rec.trophy) * k) if _fish(item) else roundi(lerpf(lo, hi, LINE)), roundi(hi)]


static func _fish(item: String) -> bool:
	return Items.get_item(item).get("trophy", 0.0) > 0.0


## Whether thing `item` is a trophy of a beast (content/animals/trophies: a thing of the trophies' collection that is no fish).
## Any of it hangs on a trophy board and in a frame on a wall, an ordinary one too.
static func of_beast(item: String) -> bool:
	return Cards.of_item(item).get("category", "") == "trophy" and not _fish(item)


## Whether thing `item` goes into a case or a frame on a wall (Placed.tap_pin): an insect, a trophy of a beast.
static func pinned(item: String) -> bool:
	return Items.get_item(item).get("insect", {}).get("here", false) or of_beast(item)


## The size of one of thing `item` by roll `u` (0..1).
static func roll(item: String, u: float) -> int:
	var s := sizes(item)
	return roundi(lerpf(s[0], s[2], pow(clampf(u, 0.0, 1.0), POW))) if not s.is_empty() else 0


## Whether things `item` are measured as they come out of the world. (A fish has its weight from the line: Fishing.)
static func measured(item: String) -> bool:
	return not sizes(item).is_empty() and not _fish(item)


## One of thing `item` that has just come out of the world, by roll `u` (0..1): [its size, 0 for a thing not measured; its
## text when it is a fine one, still without a name, "" for any other].
static func come(item: String, u: float) -> Array:
	var n := roll(item, u) if measured(item) else 0
	return [n, text_of(n, "") if grade(item, n) > 0 else ""]


## Of `n` things `item` that have just come out of the world the texts of the fine ones; the rest are ordinary.
static func fine_of(item: String, n: int) -> Array[String]:
	var out: Array[String] = []
	for i in mini(n, MEASURED) if measured(item) else 0:
		var text: String = come(item, Dice.unit())[1]
		if text != "":
			out.append(text)
	return out


## The text of a fine one of size `n` got by `name`.
static func text_of(n: int, name: String) -> String:
	return "%d%s%s" % [n, SEP, Protocol.clean_text(name, NAME_MOST).replace(SEP, " ")]


## Whether text `text` of thing `item` is that of a fine one nobody has found yet.
static func unnamed(item: String, text: String) -> bool:
	return text.ends_with(SEP) and size_in(item, text) > 0


## Things `id`, `n` of them, come out of the world onto the ground at `at` of `world` (WorldData.heap_drop): a fine one lies
## by itself.
static func lay(world, id: String, at: Vector3, n: int, q := Items.NORMAL_QUALITY, until := -1.0) -> void:
	var fine := fine_of(id, n)
	for text in fine:
		world.add_drop(id, at, Dice.angle(), {"n": 1, "text": text}.merged({} if q == Items.NORMAL_QUALITY else {"q": q}), until)
	if n > fine.size():
		world.heap_drop(id, at, n - fine.size(), Dice.angle(), q, until)


## The least size of thing `item` that is a card of grade `g` (a place in Cards.GRADES).
static func least(item: String, g: int) -> int:
	var s := sizes(item)
	if s.is_empty():
		return 0
	return s[0] if g <= 0 else ceili(lerpf(s[1], s[2], FROM[mini(g, FROM.size()) - 1]))


## The grade of one of thing `item` of size `n` (a place in Cards.GRADES).
static func grade(item: String, n: int) -> int:
	for g in range(Cards.GRADES.size() - 1, 0, -1):
		if n > 0 and not sizes(item).is_empty() and n >= least(item, g):
			return g
	return 0


## The size and the finder of text `text`: [size, name], [] for a text that tells of none.
static func read(text: String) -> Array:
	var cut := text.find(SEP)
	var n := text.left(cut) if cut > 0 else ""
	return [int(n), text.substr(cut + 1)] if n.is_valid_int() and int(n) > 0 else []


## The size of thing `item` of text `text`: 0 for one that is no fine one, or a thing of no collection.
static func size_in(item: String, text: String) -> int:
	if text == "" or sizes(item).is_empty():
		return 0
	var t := read(text)
	return 0 if t.is_empty() else t[0]


## The place among `slots` (Inventory.slots) of the finest thing `item`, any of it when there is no fine one; -1 for none.
static func finest(slots: Array, item: String) -> int:
	var best := -1
	var most := -1
	for i in slots.size():
		var s = slots[i]
		if s == null or s[0] != item:
			continue
		var n := size_in(item, s[5] if s.size() > 5 and s[5] is String else "")
		if n > most:
			most = n
			best = i
	return best


## Text `text` as it may be kept for thing `item` (a save's, a case's): a size there is, a name made safe and cut; "" when it
## tells of no fine one of it. (A fish kept as a trophy stays one, whatever its kind has to weigh by now.)
static func clean(item: String, text: String) -> String:
	var t := read(text)
	var s := sizes(item)
	if t.is_empty() or s.is_empty() or t[0] < s[1] and not _fish(item):
		return ""
	return text_of(mini(t[0], s[2]), t[1])


## Thing `item` of text `text` as one line, as a case and a trophy board keep it: "<item id>|<size>|<name>", its id alone for
## an ordinary one.
static func joined(item: String, text: String) -> String:
	return item if text == "" else item + SEP + text


## Such a line apart again: [the item's id, its text].
static func parted(line: String) -> Array:
	var cut := line.find(SEP)
	return [line, ""] if cut < 0 else [line.left(cut), line.substr(cut + 1)]


## The grade of thing `item` of text `text`; -1 for a thing of no collection.
static func grade_of(item: String, text: String) -> int:
	if Cards.of_item(item).is_empty():
		return -1
	var t := read(text)
	return grade(item, t[0]) if not t.is_empty() else 0


## Size `n` of thing `item` as it is written, in the language in use.
static func told(item: String, n: int) -> String:
	var u: Array = UNITS.get(unit(item), [])
	return Lang.f(u[1], [n / u[0]]) if not u.is_empty() else ""


## What is told under the card of thing `item` of text `text`: its size and who got it, `between` them; "" for an ordinary one.
static func line(item: String, text: String, between := " · ") -> String:
	var t := read(text)
	if t.is_empty():
		return ""
	return told(item, t[0]) + (between + t[1] if t[1] != "" else "")
