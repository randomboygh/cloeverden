extends "res://src/shared/game/player/character_base.gd"
## The character, part 2 (see character.gd): what the hands hold and the lights held, burning
## as they are used up.

## What the two hands hold, "" for an empty one; the owner fills it in.
func in_hands() -> Array:
	return []


## The thing held that gives light (an item with `light`), the one whose light reaches
## farthest; "" for none. In water it goes out.
func light_held() -> String:
	var lights := lights_held()
	var best := ""
	for id: String in lights:
		if Items.get_item(id).light > Items.get_item(best).get("light", 0.0):
			best = id
	return best


## The thing worn that glows (an item with `worn_light`, a crystal pendant), the one whose
## glow reaches farthest; "" for none. Shown only when no light is held (Sky._update_torch).
func light_worn() -> String:
	return Items.worn_glow(inventory.gear)


## Two torches, one in each hand, light this much farther than one; a swimmer holds a flame low over the water: its light
## reaches this share as far.
const TWO_TORCHES := 1.4
const SWIMMING_TORCH := 0.5


## How far (world units) the light this one carries reaches round them: that held whose light reaches farthest
## (light_held), else the glow of a thing worn (light_worn); 0 for none. So the picture draws it (Sky, Others), and so it
## shows who is beside them at night (Sight).
func light_reach() -> float:
	var held := light_held()
	if held == "":
		return Items.worn_light(light_worn())
	return Items.get_item(held).light * (TWO_TORCHES if lights_held().size() > 1 else 1.0) \
			* (SWIMMING_TORCH if Items.flame(held) and body.swimming else 1.0)


## The things held that give light, one for each hand that holds one (as many as the
## bag has); a swimmer holds them over the water (sky.gd draws their light shorter).
func lights_held() -> Array:
	var out := []
	if body == null:
		return out
	for id: String in in_hands():
		# Both hands may hold the same one: it lights once.
		if id != "" and Items.get_item(id).get("light", 0.0) > 0.0 and out.count(id) < inventory.count(id):
			out.append(id)
	return out


## A light is used up as it burns, as food is eaten: the stack holds whole ones, and
## each one held burns its Items.burns seconds (counted in `burning`), then one of the
## stack is gone (one with Items.burns_to, a lantern, becomes an empty one: see refuel)
## and the next one lit; two of the same burn two of them. One put away keeps what it has
## burned, so taking it again goes on with it.
func _burn_light(delta: float) -> void:
	var lights := lights_held()
	for id: String in burning.keys():
		# Those thrown away or given up take their burning with them.
		var have := inventory.count(id)
		if have == 0:
			burning.erase(id)
		elif burning[id].size() > have:
			burning[id].resize(have)
	if lights.is_empty():
		return
	var seen := {}
	var told := false
	for id: String in lights:
		var k: int = seen.get(id, 0)
		seen[id] = k + 1
		var lasts := Items.burns(id)
		if lasts <= 0.0 or inventory.endless:
			continue
		var lit: Array = burning.get(id, [])
		while lit.size() <= k:
			lit.append(0.0)
		burning[id] = lit
		var was: float = lit[k]
		lit[k] = was + delta
		if was < lasts - BURN_WARN and lit[k] >= lasts - BURN_WARN and inventory.count(id) == 1 + k:
			say(Lang.line("[is_burning_out]", [Items.title(id)]))
		if lit[k] >= lasts:
			lit.remove_at(k)
			if _burn_down(id):
				say(Lang.line("[burned_out]", [Items.title(id)]))
			told = true
		elif floori(lit[k] / BURN_TELL) != floori(was / BURN_TELL):
			told = true
	if told:
		state_changed.emit()


## How much of light `id` held in its `k`th hand is left to burn, 0..1 (1 for a new one
## or one that burns for ever).
func burn_left(id: String, k := 0) -> float:
	var lasts := Items.burns(id)
	var lit: Array = burning.get(id, [])
	if lasts <= 0.0 or lit.size() <= k:
		return 1.0
	return clampf(1.0 - lit[k] / lasts, 0.0, 1.0)


## One of light `id` in the bag has burned down: it is gone, or becomes its Items.burns_to
## (an empty lantern) where it lay, laid at the feet when the bag has no room for it. True
## if there was one.
func _burn_down(id: String) -> bool:
	var into := Items.burns_to(id)
	if into != "" and inventory.turn_one(id, into):
		return true
	var took := []
	if inventory.remove(id, 1, took) < 1:
		return false
	if into != "":
		lay(into, Inventory.drop_data(Inventory.stack(into, 1, 0, null, took[0][3])))
	return true


## Refills the empty light in bag slot `i` (Items.refills_to: an empty lantern) with one
## lamp oil of the bag (Items.lamp_oil_in: tar, fat); true if it was refilled.
func refuel(i: int) -> bool:
	var s = inventory.slots[i] if i >= 0 and i < inventory.slots.size() else null
	if s == null or Items.refills_to(s[0]) == "":
		return false
	var id: String = s[0]
	var oil := Items.lamp_oil_in(inventory, id)
	if oil == "":
		nag("oil", Items.no_refill(id))
		return false
	var full := Items.refills_to(id)
	# Empty ones are all alike: turn_one refills one of the last stack of them.
	if not inventory.turn_one(id, full):
		nag("full", "[the_bag_is_full]")
		return false
	inventory.remove(oil, 1)
	say(Lang.line("[refilled_with]", [Items.title(full), Items.title(oil)]))
	return true
