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
	from_list(list)
