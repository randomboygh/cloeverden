extends RefCounted
## The types of storages the bag's window parts its list by (the owner's ask, 2026-12-23): what only keeps things, what
## makes something of them, what catches, what belongs to the yard, and what lies in the bag itself. The type of a thing
## set down goes by the field that makes it more than a chest (Items.MORE_THAN_CHEST), so a station, a trap or a hive of
## a mod finds its place by itself. The headings over them are StoreHeads.

const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")

## Type -> [its picture (UiStyle.icon), its name], in the order they stand in the list.
const TYPES := {
	"keep": ["stores_keep", "[stores_keep]"],
	"make": ["hammer", "[crafting]"],
	"catch": ["paw", "[stores_catch]"],
	"yard": ["fence", "[stores_yard]"],
	"bag": ["stores_bag", "[stores_in_the_bag]"],
}
## The type of a store that does more than keep things, by its item's field (Items.MORE_THAN_CHEST).
const BY_FIELD := {
	"alone": "make", "brews": "make",
	"trap": "catch", "fish_trap": "catch", "night_catch": "catch",
	"hive": "yard", "feeder": "yard", "nest": "yard", "coop": "yard",
	"open_to_all": "keep",
}
## The types of the stores that things come out of made, caught or laid (`ready`), not only as they were put in.
const GIVING := ["make", "catch", "yard"]


## The type of storage `e` of the bag's window: one lying in the bag is of the bag whatever it is.
static func of(e: Dictionary) -> String:
	if e.has("packed"):
		return "bag"
	var item := Items.get_item(e.item)
	for field: String in BY_FIELD:
		if item.get(field):
			return BY_FIELD[field]
	return "keep"


## Storages `stores` type by type, in each as they came.
static func parted(stores: Array) -> Array:
	var out := []
	for type: String in TYPES:
		out.append_array(stores.filter(func(e: Dictionary) -> bool: return of(e) == type))
	return out


## The slots of storage `e` with something it has made, caught or been laid, ready to be taken. What is still worked on
## is not, nor what is put there for it (what ferments, bait, the bees of a hive: Crafting.put_ins), gone off or not, nor
## a feeder's grain.
static func ready(e: Dictionary) -> Array:
	var out := []
	if not of(e) in GIVING or Items.get_item(e.item).get("feeder"):
		return out
	var put_in := {}
	var comes := {}
	for r: Dictionary in Crafting.PUTS:
		if r.at == e.item:
			put_in[r.makes] = true
			put_in[Items.rots_to(r.makes)] = true
			if r.shows != r.makes:
				comes[r.shows] = true
	for i in e.items.slots.size():
		var s = e.items.slots[i]
		# Cider is made in the barrel, though it goes on there into vinegar.
		if s != null and not e.items.works.has(i) and (comes.has(s[0]) or not put_in.has(s[0])):
			out.append(i)
	return out
