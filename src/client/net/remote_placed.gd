extends "res://src/shared/game/placed/placed.gd"
## The client's copy of the things placed on cells (Placed), fed by the server's events
## (Protocol.PROPS, PROP, PROP_GONE, PROP_LIT, PROP_OPENED, PROP_FUEL, PROP_WATER, PROP_MELT, CHEST; Mirror): the same records and the
## same signals, so what draws the things (Props), looks for them (Gathering, the
## inventory window, the craft panel, the map) and listens to them (sounds, the freeze
## log) sees no difference. Over a socket the things out of the chunks the client holds are known only from
## afar (Placed.far_record: a chest there is an empty one to this copy, a fire is out), the lights there not at all;
## each is told in full when its chunk comes (`renewed`). It changes nothing in the world by itself: a thing is
## placed, taken, lit or filled only on the server, and the request goes there
## (Protocol.PROP_PUT…); it only takes the cells of the things it is told of
## (WorldData.blockers), so the body goes round them here as there.


## What a record brings now came with its land (Protocol.PROPS), not set down this moment: it stands there still and
## silent (Props._arrive).
var still := false


## Takes things as the server tells them (Protocol.PROPS): on joining every one of the world, from afar
## (Placed.far_record) and nearest first, with the first piece (`first`) what the copy held gone first; then what
## stands in a chunk in full, a little after the chunk.
func take_props(list: Array, first: bool) -> void:
	still = true
	if first:
		for e in things + lights:
			_forget(e)
	for d in list:
		if d is Dictionary:
			_take(d)
	still = false


## A thing was placed (`d` as Placed.record gives it, or far_record out of the chunks the client holds).
func take_prop(d: Dictionary) -> void:
	_take(d)


## Takes record `d`: a thing not known yet is put into the world; one known is told anew in its place, so what draws
## it and the windows open at it keep hold of it. A record from afar of a thing known tells only whose it is.
func _take(d: Dictionary) -> void:
	var e := _known(d)
	if e.is_empty():
		from_list([d])
	elif d.get("far", false) is bool and d.get("far", false):
		if d.get("by") is int and not e.has("by"):
			e.by = d.by
			renewed.emit(e, true)
	elif is_light(e):
		e.burnt = float(d.get("burnt", 0.0))
	else:
		_fill(e, d)


## The thing or light record `d` is of: the same item of the same name (Placed.key_at); {} for none yet.
func _known(d: Dictionary) -> Dictionary:
	if not (d.get("item") is String and d.get("cell") is Array and d.cell.size() == 3):
		return {}
	var id: String = Items.get_item(Items.canon(d.item)).get("id", "")
	var cell := Vector3i(int(d.cell[0]), int(d.cell[1]), int(d.cell[2]))
	var turn: Variant = d.get("turn", 0)
	var plain: bool = d.has("rope") or is_light_item(id) or not (turn is int or turn is float)
	return by_key(cell if plain else key_at(id, cell, int(turn)), id)


## Thing `e` is as record `d` tells it in full (Placed.record). What it holds changes in the same inventory (its
## window listens to it); of the rest `renewed` tells, once, when anything differs.
func _fill(e: Dictionary, d: Dictionary) -> void:
	if e.items != null:
		e.items.from_dict(d.items if d.get("items") is Dictionary else {})
	var more := more_of(d)
	more.erase("items")
	var now := _made(e.item, e.cell, more)
	now.erase("items")
	var differs := []
	for k: String in now:
		if not e.has(k) or e[k] != now[k]:
			differs.append(k)
	for k: String in ["by", "mark", "quality", "wreath", "shutters", "cut", "set_day", "parties", "tunes"]:
		if e.has(k) and not now.has(k):
			differs.append(k)
	if differs.is_empty():
		return
	var swung: bool = "open" in differs or "sprung" in differs
	if swung:
		_unblock(e)
	for k: String in differs:
		if now.has(k):
			e[k] = now[k]
		else:
			e.erase(k)
	if swung:
		_block(e)
	renewed.emit(e, "by" in differs)


## The client lets go of chunk `key` (Protocol.FORGET): the lights there go, as they are told only with their chunk; the
## things stay, for the map, as they were last told.
func forget_chunk(key: Vector2i) -> void:
	still = true
	for e: Dictionary in in_chunk(key):
		if is_light(e):
			_forget(e)
	still = false


## The thing of item `item` named `cell` (Placed.key_at, as in all the events below) left the world.
func take_gone(cell: Vector3i, item: String) -> void:
	var e := by_key(cell, item)
	if not e.is_empty():
		_forget(e)


## The campfire at `cell` was put out or lit (`lit`).
func take_lit(cell: Vector3i, lit: bool) -> void:
	var e := by_key(cell)
	if not e.is_empty() and e.lit != lit:
		e.lit = lit
		lit_changed.emit(e)


## The door at `cell` was opened or shut (`open`): its solid parts with it; or a window's shutters.
func take_open(cell: Vector3i, open: bool) -> void:
	var e := by_key(cell)
	if not e.is_empty() and e.has("shutters") and e.shutters.shut == open:
		e.shutters = e.shutters.merged({"shut": not open}, true)
		opened.emit(e)
		return
	if e.is_empty() or not is_door(e) or e.open == open:
		return
	_unblock(e)
	e.open = open
	_block(e)
	opened.emit(e)


## The campfire at `cell` has `fuel` seconds left to burn, the stone of a stove warms on for `warm` seconds with no
## fire (Placed.stone_warmth). Between the server's word the copy does not burn it down itself (it is not stepped):
## what is shown is at most Placed.FUEL_TELL seconds behind.
func take_fuel(cell: Vector3i, fuel: float, warm := 0.0) -> void:
	var e := by_key(cell)
	if not e.is_empty() and e.has("fuel"):
		e.fuel = fuel
		if e.has("warm"):
			e.warm = warm
		fuel_changed.emit(e)


## The thing of snow at `cell` has melted `melt` (0..1).
func take_melt(cell: Vector3i, melt: float) -> void:
	var e := by_key(cell)
	if not e.is_empty() and e.has("melt"):
		e.melt = clampf(melt, 0.0, 1.0)
		melt_changed.emit(e)


## The rain catcher at `cell` holds `water`; a cup on a trunk so many portions of sap.
func take_water(cell: Vector3i, water: float) -> void:
	var e := by_key(cell)
	if not e.is_empty() and (e.has("water") or is_cup(e)):
		e["sap" if is_cup(e) else "water"] = water
		water_changed.emit(e)


## What the thing at `cell` holds is now `items` (Inventory.to_dict); the window that
## shows it listens to the inventory (Inventory.changed).
func take_chest(cell: Vector3i, items: Dictionary) -> void:
	var e := by_key(cell)
	if not e.is_empty() and e.items != null:
		e.items.from_dict(items)
