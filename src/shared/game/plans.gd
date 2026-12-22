extends "res://src/shared/game/plans_ready.gd"
## The blueprint (decision 163, build mode): cells marked to be built, each with the
## block (an item that places a material) that goes there. In the build mode a player
## draws a shape (KINDS: «линия» a wall, «плоскость» a floor in place of the top ground
## cell, «квадрат» walls round a rectangle, «куб» a box with a floor, walls and a
## ceiling; walls 1–4 levels high and 1–4 cells thick) with the block chosen on the
## palette, or takes the ghost off a box drawn the same way. The ghost stays in the
## world; the action button of someone with a block in hand and a ghost cell within
## reach builds the ghost cell by cell (build), taking the blocks from the bag as it
## goes, and waits when they run out, so anyone allowed to build there finishes it. The
## server's are the session's (`plans`, saved with the world); the client keeps a copy
## fed by Protocol.PLANS and PLAN_CELLS (take, take_all) for the view and the build mode.
## The farming mode's marks (FarmMode: work to do on the ground, WORKS) are kept here
## too, told apart by their values (is_mark: a mark begins with `~`, a mark to sow is
## SOW and the seed), and done by its action button (farm).
##
## A chain of parts (plans_shapes ← plans_cells ← plans_things ← plans_blueprint ← plans_farm ← plans_copy ←
## plans_ready ← plans): this last one holds the save (to_list, from_list) and the client's copy on joining.


## The ghost cells for the save and for a client joining: [[cell, item], …], with the
## form third where it is not a cube; then the ghost things, each a Dictionary
## (thing_record: a game from before them reads past it).
func to_list() -> Array:
	var out: Array = []
	for c: Vector3i in cells:
		out.append([c, cells[c], forms[c]] if forms.has(c) else [c, cells[c]])
	for t: Dictionary in things:
		out.append(thing_record(t))
	return out


## The ghost cells of a save (to_list); those of blocks no longer known are left out.
## A world's file is JSON (WorldStore.write_json), which keeps a cell as the words
## "(x, y, z)" and a form as a float: both are read back (cell_of).
func from_list(list: Array) -> void:
	cells.clear()
	forms.clear()
	things.clear()
	_thing_cells.clear()
	for e in list:
		if e is Dictionary:
			_read_thing(e)
			continue
		if not (e is Array and e.size() in [2, 3] and e[1] is String):
			continue
		var c: Variant = cell_of(e[0])
		if not c is Vector3i:
			continue
		var item: String = e[1]
		if item.begins_with(SOW) or not is_mark(item) and item != CUT and is_seed(Items.canon(item)):
			# A mark to sow; saved before marks began with `~` (audit GAME-8) as the seed alone.
			item = SOW + Items.canon(sown(item) if item.begins_with(SOW) else item)
			if not is_seed(sown(item)):
				continue
		elif item != CUT and not is_mark(item):
			item = Items.canon(item)
		if item == CUT or is_mark(item) or Mat.index(Items.get_item(item).get("place", "")) >= 0:
			cells[c] = item
			var form: int = int(e[2]) if e.size() == 3 and (e[2] is int or e[2] is float and is_finite(e[2])) else 0
			form &= 15 | WorldData.FORM_NOTCH
			if WorldData.form_kind(form) != WorldData.FORM_CUBE:
				forms[c] = form
	changed.emit([], "")


## The client's copy: every ghost cell there is, on joining (to_list).
func take_all(list: Array) -> void:
	_left.clear()
	_awaited = 0
	from_list(list)


## What of the blueprint lies in chunk `key` of the world, told to a client with the chunk (PlayerLink): the ghost
## cells by their item, and the ghost things whose north-west cell is there.
func in_chunk(key: Vector2i) -> Array:
	var by_item := {}
	for c: Vector3i in _chunk_cells.get(key, {}):
		if cells.has(c):
			by_item.get_or_add(cells[c], []).append(c)
	return [by_item, things.filter(func(t: Dictionary) -> bool: return WorldData.chunk_key(t.cell.x, t.cell.z) == key)]


## The chunks the client let go of with something of the blueprint in them (forget_chunk): there is more of it than
## the copy holds; and the moment (msec) till which what is left in one come back is still awaited (LATE_MS).
var _left := {}
var _awaited := 0
## Of a chunk come back its blueprint is told a little later (PlayerLink._near_events).
const LATE_MS := 3000


## The client's copy: chunk `key` was let go of (Protocol.FORGET), and what of the blueprint lies there with it: it is
## told again when the chunk comes back.
func forget_chunk(key: Vector2i) -> void:
	var here := in_chunk(key)
	for t: Dictionary in here[1]:
		_left[key] = true
		drop_thing(t)
	for item: String in here[0]:
		_left[key] = true
		_drop(here[0][item])


## The client's copy: chunk `key` came (Protocol.CHUNK); what of the blueprint is left in it is told after it.
func chunk_came(key: Vector2i) -> void:
	if _left.erase(key):
		_awaited = Time.get_ticks_msec() + LATE_MS


## Whether something of the blueprint lies in chunks the client let go of: with nothing left in the copy it is out of
## sight, not built (BuildMode, FarmMode).
func more_out_of_sight() -> bool:
	return not _left.is_empty() or Time.get_ticks_msec() < _awaited
