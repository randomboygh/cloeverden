extends RefCounted
## The kinds into which the bag's window (InventoryWindow) parts the storages near, by what a thing set down does with
## what lies in it: only keeps it, makes something of it, catches, belongs to the yard; and what lies in the bag itself.

const Items := preload("res://src/shared/content/items.gd")

## Key -> [picture (UiStyle.icon), name, the button's tip], in the order they stand in the list.
const KINDS := {
	"keep": ["stores_keep", "[stores_keep]"],
	"make": ["hammer", "[crafting]"],
	"catch": ["paw", "[stores_catch]"],
	"yard": ["yard", "[stores_yard]"],
	"bag": ["stores_bag", "[stores_in_the_bag]"],
}
## The kind of a store that does more than keep things, by the field of its item (Items.MORE_THAN_CHEST).
const DOES := {"alone": "make", "brews": "make", "trap": "catch", "fish_trap": "catch", "night_catch": "catch",
	"hive": "yard", "feeder": "yard", "nest": "yard", "coop": "yard", "open_to_all": "keep"}

## DRAFT, for the pictures only: which look is shown ("" as today, "band" headings in the list, "tabs" a row of tabs).
static var look := ""
static var rows := 0
static var amber := false


## The kind of storage `e` of the window.
static func of(e: Dictionary) -> String:
	if e.has("packed"):
		return "bag"
	var item := Items.get_item(e.item)
	for field: String in DOES:
		if item.get(field):
			return DOES[field]
	return "keep"


## Where kind `kind` stands among the others.
static func place(kind: String) -> int:
	return KINDS.keys().find(kind)


## The slots of storage `e` with what it has made, caught or been laid, ready to be taken: never what was put there for
## that (what is not done yet, bait, the bees of a hive, grain).
static func ready(e: Dictionary) -> Array:
	if not of(e) in ["make", "catch", "yard"]:
		return []
	var item := Items.get_item(e.item)
	return range(e.items.slots.size()).filter(func(i: int) -> bool:
		var s = e.items.slots[i]
		if s == null or e.items.works.has(i) or item.get("feeder"):
			return false
		if item.get("brews"):
			return Items.ferments(s[0]) <= 0.0
		if item.get("hive"):
			return s[0] == item.hive_comb
		if item.get("night_catch"):
			return s[0] == item.night_catch
		if item.get("fish_trap"):
			return s[0] != item.fish_bait
		if item.get("trap"):
			return Items.get_item(s[0]).get("alive", false)
		return true)
