extends RefCounted
## The player's outfits (plan/backlog.md 2аг line 19, decision 439): what they wear, remembered under a name and a picture,
## and put on again whole at one tap. An outfit is a dictionary: `name` ("" for the one its picture gives, OutfitNames on
## the client), `pic` (one of PICTURES) and `gear`, the slot of the body → [item id, dye]. Up to MOST of them are kept with the
## character (Character.outfits), so they belong to the world. The bag on the back is no part of one: its things would
## have to be laid out anew. The server alone remembers, forgets and changes (Requests, OUTFIT_*); the client asks `find`
## and `is_on` of its copies to show what an outfit lacks and which is on.

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

const MOST := 6
const NAME_LONG := 16
## The pictures an outfit may have (names of the interface's icons), in the order the window offers them.
const PICTURES := ["snow", "sun", "shield", "rain", "campfire", "hammer", "heart", "star", "boat", "moon", "leather_bag", "walk_to"]
## The slot of the body no outfit has.
const LEFT_OUT := "back"


## The slots of the body an outfit has, in the order of the figure's.
static func slots() -> Array:
	return Inventory.WEAR_SLOTS.filter(func(on: String) -> bool: return on != LEFT_OUT)


## What `inv` wears now as an outfit's gear.
static func worn(inv) -> Dictionary:
	var out := {}
	for on: String in slots():
		if inv.gear.has(on):
			out[on] = [inv.gear[on], inv.gear_dye.get(on, "")]
	return out


## Whether what `inv` wears is `outfit` to the last thing.
static func is_on(inv, outfit: Dictionary) -> bool:
	return worn(inv) == outfit.gear


## Where the things of `outfit` are: slot of the body → [bag, slot] for one lying in `inv` or in one of `stores`
## (Inventories, the nearest first), [] for one worn already, null for one that is nowhere. One of the very dye before one
## of another, the bag before the stores, then the best made.
static func find(inv, stores: Array, outfit: Dictionary) -> Dictionary:
	var out := {}
	for on: String in outfit.gear:
		var want: Array = outfit.gear[on]
		var same: bool = inv.gear.get(on, "") == want[0]
		if same and inv.gear_dye.get(on, "") == want[1]:
			out[on] = []
			continue
		var other: Variant = [] if same else null
		out[on] = null
		for bag in [inv] + stores:
			var found := _best(bag, want, true)
			if found >= 0:
				out[on] = [bag, found]
				break
			if other == null:
				found = _best(bag, want, false)
				if found >= 0:
					other = [bag, found]
		if out[on] == null:
			out[on] = other
	return out


## The slot of `bag` with the best made thing `want` ([id, dye]), `dyed` so or of any dye; -1 for none.
static func _best(bag, want: Array, dyed: bool) -> int:
	var best := -1
	for i in bag.slots.size():
		var s = bag.slots[i]
		if s == null or s[0] != want[0] or bag.works.has(i) or dyed and Inventory.dye_of(s) != want[1]:
			continue
		if best < 0 or Inventory.quality(s) > Inventory.quality(bag.slots[best]):
			best = i
	return best


## Puts `outfit` on `inv` out of its own slots and `stores`: what the outfit has no thing for comes off into the bag, so
## does what is changed; a thing that is nowhere leaves its slot as it is. Returns {"lacks": ids of those, "from": the
## stores something was taken out of}, or {} with nothing changed when the bag has no room for what comes off.
static func put_on(inv, stores: Array, outfit: Dictionary) -> Dictionary:
	var found := find(inv, stores, outfit)
	var takes := {}
	var lacks := []
	for on: String in found:
		if found[on] == null:
			lacks.append(outfit.gear[on][0])
		elif not found[on].is_empty():
			takes[on] = found[on]
	var off := slots().filter(func(on: String) -> bool:
		return inv.gear.has(on) and (takes.has(on) or not outfit.gear.has(on)))
	var free: int = inv.slots.count(null)
	for on: String in takes:
		if is_same(takes[on][0], inv) and Inventory.count_of(inv.slots[takes[on][1]]) == 1:
			free += 1
	if free < off.size():
		return {}
	var stacks := {}
	var from := []
	for on: String in takes:
		stacks[on] = takes[on][0].take_slot(takes[on][1], 1)
		if not is_same(takes[on][0], inv) and not from.has(takes[on][0]):
			from.append(takes[on][0])
	for on: String in off:
		# Into the place of what goes on when that is left empty, so the bag keeps its order.
		var at: int = takes[on][1] if takes.has(on) and is_same(takes[on][0], inv) else -1
		if at < 0 or inv.slots[at] != null:
			at = inv.slots.find(null)
		inv.take_off(on, at)
		if stacks.has(on):
			inv.put_on(stacks[on])
			stacks.erase(on)
			if on == "quiver":
				inv.pour_over(at)
	for on: String in stacks:
		inv.put_on(stacks[on])
	return {"lacks": lacks, "from": from}


## Remembers what `who` wears as outfit `i` (one past the last is a new one) under `called` and `pic`; without `gear` only
## its name and picture change. Whether it did.
static func save(who, i: int, called: String, pic: String, gear: bool) -> bool:
	var list: Array = who.outfits
	if i < 0 or i > list.size() or i >= MOST or not pic in PICTURES or i == list.size() and not gear:
		return false
	var made := {"name": called.left(NAME_LONG), "pic": pic, "gear": worn(who.inventory) if gear else list[i].gear}
	who.outfits = list.slice(0, i) + [made] + list.slice(i + 1)
	who.state_changed.emit()
	return true


## Forgets outfit `i` of `who`; whether there was one.
static func forget(who, i: int) -> bool:
	if i < 0 or i >= who.outfits.size():
		return false
	who.outfits = who.outfits.slice(0, i) + who.outfits.slice(i + 1)
	who.state_changed.emit()
	return true


## The outfits `v` of a save or a message, whatever it holds: what is none is left out, things renamed since are named anew.
static func clean(v: Variant) -> Array:
	var out := []
	for o: Variant in v if v is Array else []:
		if out.size() >= MOST:
			break
		if not o is Dictionary or not o.get("gear") is Dictionary:
			continue
		var gear := {}
		for on: String in slots():
			var g: Variant = o.gear.get(on)
			if not (g is Array and g.size() == 2 and g[0] is String and g[1] is String):
				continue
			var id := Items.canon(g[0])
			if not Items.has(id) or Items.wear_on(id) != on:
				continue
			var dye := Items.canon(g[1])
			gear[on] = [Items.get_item(id).id, Items.get_item(dye).id if Items.dyeable(id) and Items.is_dye(dye) else ""]
		var called: Variant = o.get("name")
		var pic: Variant = o.get("pic")
		out.append({"name": called.left(NAME_LONG) if called is String else "", "pic": pic if pic in PICTURES else PICTURES[0], "gear": gear})
	return out
