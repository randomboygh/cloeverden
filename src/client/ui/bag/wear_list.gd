extends "res://src/client/ui/bag/slot_list.gd"
## The list a slot of the body on the tab «Персонаж» opens when held (SlotList; the owner's ask 2026-12-24, as the
## hands' HandTools): under a strip with the slot's name the things of the bag that go there (`choices`: the warmest
## first, for the back the bag with the most slots), dyed as they are, each with what it gives at its row's end
## (FactChips.worn_wells), what is worn in its place among them in amber, and «Снять» last. The list stands beside the
## cell, over the figure, and goes down from it. With nothing worn and nothing to wear it says so and does not open.

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The value of the row «Снять»; the other rows' is the stack each shows.
const OFF := "off"

## The slots' names (PersonPanel.TITLES), and the slots right of the figure: their lists stand left of them.
var titles := {}
var right := []


func fill(into: HoldList, k: Variant) -> bool:
	var inv = game.character.inventory
	var stacks := choices(inv, k)
	if stacks.is_empty():
		game.character.nag("wear", "[nothing_in_the_bag_to]")
		return false
	var worn: Variant = inv.gear_stack(k)
	into.add_section(ItemIcons.picture("slot_" + k), titles.get(k, ""))
	for s: Array in stacks:
		# The warmth, which every garment has, last: the numbers to compare stand one under the other.
		var wells := FactChips.worn_wells(s[0], Inventory.quality(s))
		wells.reverse()
		into.add_row(ItemIcons.of_stack(s), Lang.t(Items.title(s[0])), s, worn != null and _alike(s, worn), wells)
	if worn != null:
		into.add_row(ItemIcons.picture("slot_" + k), "[take_off]", OFF)
	return true


## What slot `k` of the body may wear out of bag `inv`, what it wears now among it: the warmest first (the most slots
## for the back), then by name and quality. Things alike in every way are one row. A bag that lies in the slots of the
## one on the back is not among them: it cannot be put on from there (Inventory.wear).
static func choices(inv, k: String) -> Array:
	var out: Array = []
	var worn: Variant = inv.gear_stack(k)
	if worn != null:
		out.append(worn)
	for i in inv.slots.size():
		if goes(inv, i, k) and not out.any(_alike.bind(inv.slots[i])):
			out.append(inv.slots[i])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var by := _worth(a, k) - _worth(b, k)
		if by != 0.0:
			return by > 0.0
		if a[0] != b[0]:
			return Lang.t(Items.title(a[0])) < Lang.t(Items.title(b[0]))
		return Inventory.quality(a) > Inventory.quality(b))
	return out


## Whether what slot `i` of bag `inv` holds can be put on slot `k` of the body from there.
static func goes(inv, i: int, k: String) -> bool:
	var s = inv.slots[i]
	return s != null and Items.wear_on(s[0]) == k and not (k == "back" and i >= inv.base)


## Whether stacks `a` and `b` are one thing to who wears it: the item, its quality, dye and maker, and for a bag
## whether something is in it.
static func _alike(a: Array, b: Array) -> bool:
	return a[0] == b[0] and Inventory.quality(a) == Inventory.quality(b) and Inventory.text_of(a) == Inventory.text_of(b) \
		and (Inventory.held(a) == null) == (Inventory.held(b) == null)


## How much stack `s` gives worn on slot `k` of the body: its slots on the back and for a quiver, else its warmth.
static func _worth(s: Array, k: String) -> float:
	if k in ["back", "quiver"]:
		return float(Items.worn_slots(s[0]))
	return Items.get_item(s[0]).get("warmth", 0.0) * Quality.lasts(Inventory.quality(s))


## Beside the cell, over the figure.
func place(at: Rect2, room: Rect2) -> void:
	list.stand(at, room, [HoldList.LEFT, HoldList.RIGHT] if cell in right else [HoldList.RIGHT, HoldList.LEFT])


## Puts on slot `k` the thing of the bag row `value` showed (looked for anew: the bag may have changed meanwhile), or
## takes off what is there; what is worn already stays.
func take(value: Variant, k: Variant) -> void:
	var inv = game.character.inventory
	var worn: Variant = inv.gear_stack(k)
	if value is String:
		game.net.request(Protocol.TAKE_OFF, [k])
	elif worn == null or not _alike(value, worn):
		for i in inv.slots.size():
			if goes(inv, i, k) and _alike(value, inv.slots[i]):
				game.net.request(Protocol.WEAR, [i])
				break
