extends RefCounted
## The whetstone (backlog 2т item 3, decision 235): a thing kept in the bag (an item that `sharpens` classes of
## tools) makes a worn tool of the bag keen again anywhere, with no workbench near. It is not free: of the strokes it
## gives back a share (`sharpen_loss`) is ground off the tool for good (Inventory.sharpen, kept in its slot's text,
## Marks.ground), so its whole gets less each time, whenever it is done: sharpened early or late, a tool gives as many
## strokes in all. A workbench mends it whole again (Workshop.repair). Each time wears the stone by one of its own
## `durability`; the last breaks it.
## Glass (`brittle`: obsidian blades) it does not take. A rule of the server (Protocol.SHARPEN): it takes the one
## acting as `who`; what changes is told by the bag's own signal.

const Inventory := preload("res://src/shared/game/inventory.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## A tool worn by less than this share of the strokes it has is keen still: a use of the stone would go for nothing.
const KEEN := 0.1


## Whether item `id` is a whetstone.
static func is_stone(id: String) -> bool:
	return id != "" and not Items.get_item(id).get("sharpens", []).is_empty()


## Whether whetstone `stone` sharpens tools like item `id`.
static func takes(stone: String, id: String) -> bool:
	var tool := Items.get_item(id)
	return not tool.is_empty() and int(tool.durability) > 0 and not tool.brittle \
		and tool.tool in Items.get_item(stone).get("sharpens", [])


## The first whetstone in bag `inv` that sharpens tools like item `id`, "" for none.
static func stone_for(inv, id: String) -> String:
	for s in inv.slots:
		if s != null and takes(s[0], id):
			return s[0]
	return ""


## Whether the tool in slot `i` of bag `inv` is worn too little to sharpen it (KEEN).
static func keen(inv, i: int) -> bool:
	var s: Array = inv.slots[i]
	return inv.worn(i) < maxf(2.0, KEEN * (Inventory.whole_of(s) - Inventory.ground_of(s)))


## The slot of the tool in bag `inv` nearest to breaking of those whetstone `stone` sharpens and that need it (keen),
## -1 for none: what the stone itself is used on, in the hand and from the bag.
static func worst(inv, stone: String) -> int:
	var at := -1
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s != null and not inv.works.has(i) and takes(stone, s[0]) and not keen(inv, i) \
				and (at < 0 or inv.durability_left(i) < inv.durability_left(at)):
			at = i
	return at


## The strokes ground off for good when tool stack `s` is sharpened with whetstone `stone` now: a share of those it
## has taken, one at least.
static func cost(stone: String, s: Array) -> int:
	return maxi(1, ceili(Inventory.worn_of(s) * float(Items.get_item(stone).sharpen_loss) - 0.001))


## Why the tool in slot `i` of the bag of `who` cannot be sharpened now; "" when it can.
static func why_not(who, i: int) -> String:
	var inv = who.inventory
	var s = inv.slots[i] if i >= 0 and i < inv.slots.size() else null
	if s == null or inv.works.has(i):
		return "[nothing_to_sharpen]"
	var stones := Array(Items.IDS).filter(func(id: String) -> bool: return takes(id, s[0]))
	if stones.is_empty():
		return "[a_whetstone_does_not_take_it]"
	if stone_for(inv, s[0]) == "":
		return Lang.line("[missing]", [Items.title(stones[0])])
	if keen(inv, i):
		return "[still_keen]"
	return ""


## Sharpens the tool in slot `i` of the bag of `who` with the first whetstone there that takes it; true if done.
static func sharpen(who, i: int) -> bool:
	var why := why_not(who, i)
	if why != "":
		who.nag("sharpen", why)
		return false
	var inv = who.inventory
	var id: String = inv.slots[i][0]
	var stone := stone_for(inv, id)
	inv.sharpen(i, cost(stone, inv.slots[i]))
	who.say(Lang.line("[sharpened]", [Items.title(id)]))
	if inv.wear_tool(stone, Items.get_item(stone).durability):
		who.say(Lang.line("[broke]", [Items.title(stone)]))
	return true
