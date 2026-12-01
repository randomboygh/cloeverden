extends "res://src/shared/game/character_base.gd"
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
## stack is gone and the next one lit; two of the same burn two of them. One put away
## keeps what it has burned, so taking it again goes on with it.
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
		if lasts <= 0.0:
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
			if inventory.remove(id, 1) > 0:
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
