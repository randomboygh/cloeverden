extends RefCounted
## What a tame animal wears (Riding): the saddle and the saddlebags on it, or the cart it is put to, each kept as the slot of a bag it
## came out of (Inventory.slots), the bags' things in an Inventory of their own; as put on, taken off and saved with the
## animal (Wildlife.tamed_list).

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

## How an animal is shown (Yard.shown): bare, saddled, with bags (on the saddle, or on its back where its species `packs`), put to
## a cart: that number and how full the cart is, 0 empty to FILLS heaped.
const BARE := 0
const SADDLED := 1
const PACKED := 2
const CARTED := 3
const FILLS := 3
## A tame bird with a thing in its beak (Companions), the one look of its `tack`; a dog with prey in its mouth (WildlifeDog).
const HOLDS := 1


## How animal `a` is shown.
static func look(a) -> int:
	if a.carries != "":
		return HOLDS
	if a.bags == null:
		return BARE if a.saddle.is_empty() else SADDLED
	return CARTED + _fill(a.bags) if draws(a) else PACKED


## Whether animal `a` is put to a cart.
static func draws(a) -> bool:
	return a.bags != null and kind_of(a.bag_slot[0]) == "cart"


## Whether one gets on an animal of species record `spec` shown as `shown`: into its saddle, or onto its cart.
static func carries(spec: Dictionary, shown: int) -> bool:
	return shown >= CARTED or shown != BARE and spec.get("rides", false) == true


## How full cart `inv` looks, by the share of its slots taken: 0 to FILLS.
static func _fill(inv) -> int:
	var taken := 0
	for s: Variant in inv.slots:
		taken += int(s != null)
	return ceili(float(taken) * FILLS / maxi(1, inv.slots.size()))


## Which of them item `id` is: "saddle", "bags", "cart", "" for none.
static func kind_of(id: String) -> String:
	if id == "" or not Items.has(id):
		return ""
	var it := Items.get_item(id)
	if it.get("cart", false):
		return "cart"
	return "saddle" if it.get("saddle", false) else ("bags" if int(it.get("pack_slots", 0)) > 0 else "")


## The item that is saddlebags or a cart of `slots` slots, "" for none: what a client shows them as.
static func bags_item(slots: int) -> String:
	for id: String in Items.BY_ID:
		if int(Items.BY_ID[id].get("pack_slots", 0)) == slots and slots > 0:
			return id
	return ""


## The item that is a cart, "" for none: what a client that is not told which one it is draws it as.
static func cart_item() -> String:
	for id: String in Items.BY_ID:
		if Items.BY_ID[id].get("cart", false):
			return id
	return ""


## Puts slot `s` (a saddle, bags or a cart) on animal `a`.
static func put_on(a, s: Array) -> void:
	if kind_of(s[0]) == "saddle":
		a.saddle = s
		return
	a.bag_slot = Inventory.stack(s[0], 1, 0, null, Inventory.quality(s), Inventory.text_of(s))
	# Neither a laden chest nor a laden boat goes in: the bags themselves may lie in a bag.
	a.bags = Inventory.new(int(Items.get_item(s[0]).pack_slots))
	a.bags.nests = false
	a.bags.hulls = false
	var inside: Variant = Inventory.held(s)
	if inside is Dictionary:
		a.bags.from_dict(inside)


## The bags of animal `a` as a slot of a bag, their things in them; [] for none.
static func bags_slot(a) -> Array:
	if a.bags == null:
		return []
	var s: Array = a.bag_slot
	return Inventory.stack(s[0], 1, 0, a.bags.to_dict() if not a.bags.is_empty() else null, Inventory.quality(s), Inventory.text_of(s))


## Takes the bags or the cart off animal `a`, or the saddle where it has none.
static func take_off(a) -> void:
	if a.bags != null:
		a.bags = null
		a.bag_slot = []
	else:
		a.saddle = []


## The share of its gallop animal `a` keeps with what it carries (as a vessel, Character.cargo_slow); a cart's full load is as much
## as its species `draws` of it.
static func slow(a) -> float:
	if a.bags == null:
		return 1.0
	var it := Items.get_item(a.bag_slot[0])
	var full := float(it.get("cargo", {}).get("full", 0.0)) * (float(AiRules.SPECIES[a.kind].draws) if it.get("cart", false) else 1.0)
	return 1.0 if full <= 0.0 else 1.0 - float(it.get("cargo", {}).get("slow", 0.0)) * minf(1.0, a.bags.carried() / full)


## What animal `a` wears for the save, {} for nothing.
static func to_data(a) -> Dictionary:
	var d := {}
	if not a.saddle.is_empty():
		d.saddle = a.saddle
	if a.bags != null:
		d.bags = bags_slot(a)
	if a.breath < 1.0:
		d.breath = snappedf(a.breath, 0.001)
	return d


## Puts on animal `a` what record `t` of the save says; a thing no longer loaded is left out.
static func from_data(a, t: Dictionary) -> void:
	a.breath = clampf(float(t.get("breath", 1.0)), 0.0, 1.0)
	for kind: String in ["saddle", "bags"]:
		var s: Variant = t.get(kind)
		if not s is Array or s.size() < 2 or not s[0] is String or not AiRules.SPECIES.has(a.kind):
			continue
		var id := Items.canon(s[0])
		var is_a := kind_of(id)
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		var bears: bool = spec.rides if is_a == "saddle" else (float(spec.draws) > 0.0 if is_a == "cart" else not a.saddle.is_empty() or spec.packs)
		if bears and (is_a == "saddle") == (kind == "saddle") and is_a != "":
			var slot: Array = s.duplicate(true)
			slot[0] = id
			slot[1] = 1
			put_on(a, slot)
