extends RefCounted
## The things of the collections by their size (docs/systems/cards.md «Collections»). What is caught or found of one (a card
## with `of`, Cards.OF) is measured; one of the largest tenth of its kind comes apart from the others, its size and the
## name of who got it its text, "<size>|<name>", as a trophy fish does (Fishing.trophy_text), and is a card of copper,
## silver, gold or gem by how large it is. Any other is a sketch.

const Cards := preload("res://src/shared/content/cards.gd")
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


## The size of one of thing `item` by roll `u` (0..1).
static func roll(item: String, u: float) -> int:
	var s := sizes(item)
	return roundi(lerpf(s[0], s[2], pow(clampf(u, 0.0, 1.0), POW))) if not s.is_empty() else 0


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


## Text `text` as it may be kept for thing `item` (a save's, a case's): a size there is, a name made safe and cut; "" when it
## tells of no fine one of it.
static func clean(item: String, text: String) -> String:
	var t := read(text)
	var s := sizes(item)
	if t.is_empty() or s.is_empty() or t[0] < s[1]:
		return ""
	return "%d%s%s" % [mini(t[0], s[2]), SEP, Protocol.clean_text(t[1], NAME_MOST).replace(SEP, " ")]


## The grade of thing `item` of text `text`; -1 for a thing of no collection.
static func grade_of(item: String, text: String) -> int:
	if Cards.of_item(item).is_empty():
		return -1
	var t := read(text)
	return grade(item, t[0]) if not t.is_empty() else 0


## Size `n` of thing `item` as it is written.
static func told(item: String, n: int) -> String:
	var u: Array = UNITS.get(unit(item), [])
	return Lang.f(u[1], [n / u[0]]) if not u.is_empty() else ""


## What is told under the card of thing `item` of text `text`: its size and who got it; "" for an ordinary one.
static func line(item: String, text: String) -> String:
	var t := read(text)
	if t.is_empty():
		return ""
	return told(item, t[0]) + (" · " + t[1] if t[1] != "" else "")
