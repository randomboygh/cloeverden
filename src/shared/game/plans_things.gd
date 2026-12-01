extends "res://src/shared/game/plans_cells.gd"
## The blueprint, part 3 (see plans.gd): the ghost things (doors, windows, furniture set down in
## the blueprint), set down, moved, taken off, built after the blocks and saved.


## The ghost thing filling cell `c`, {} for none.
func thing_at(c: Vector3i) -> Dictionary:
	return _thing_cells.get(c, {})


## Whether ghost cell `c` holds a block to build (not a mark, ground to dig out, a fence):
## a ghost thing stands on it, and a ghost door or window takes its place (Placed.ghost_spot).
func block_at(c: Vector3i) -> bool:
	var v: String = cells.get(c, "")
	return v != "" and v != CUT and not is_mark(v) and not is_fence(v)


## Adds ghost thing `item` at north-west cell `cell` turned `turn`, filling cells `filled`,
## in the place of ghost blocks `wall` (an opening's, see things), and tells of it.
func add_thing(item: String, cell: Vector3i, turn: int, filled: Array, wall := {}) -> Dictionary:
	var t := {"item": item, "cell": cell, "turn": posmod(turn, 4), "cells": filled.duplicate(), "wall": wall.duplicate()}
	things.append(t)
	for c: Vector3i in t.cells:
		_thing_cells[c] = t
	thing_changed.emit(t, true)
	return t


## Takes ghost thing `t` off and tells of it; with `back` the ghost blocks it took the place
## of (an opening's `wall`) come back into its cells.
func drop_thing(t: Dictionary, back := false) -> void:
	var i := _index_of(t)
	if i < 0:
		return
	things.remove_at(i)
	for c: Vector3i in t.cells:
		if is_same(_thing_cells.get(c), t):
			_thing_cells.erase(c)
	thing_changed.emit(t, false)
	if back:
		var hole := {}
		for o: Vector3i in t.wall:
			hole[t.cell + o] = t.wall[o]
		put_ghosts(hole)


## Where ghost thing `t` is in `things` (the very one), -1 when it is not.
func _index_of(t: Dictionary) -> int:
	for i in things.size():
		if is_same(things[i], t):
			return i
	return -1


## Takes the ghost things off that fill any of cells `of` (a thing set down there for real:
## Placed._set_down, move).
func drop_things_in(of: Array) -> void:
	for c in of:
		var t := thing_at(c)
		if not t.is_empty():
			drop_thing(t)


## The build mode with things set down by the blueprint (Protocol.PLAN_THING; the user's
## picks, 2026-11-26, 1А, 2А): `who` sets a ghost of thing `item` (one is in their bag) at
## cell `aim` as they would set the thing down there (Placed.put_at: turned best, `view`,
## `kept` and `face` alike), but in the world as the blueprint will stand built
## (Placed.ghost_spot): on ghost blocks, against ghost walls, clear of other ghost things; a
## door or a window takes the place of the ghost blocks where it goes. Within PLAN_REACH,
## where they may build, MAX_THINGS at most. True if it was set.
func put_thing(actions, who, item: String, aim: Vector3i, view := -1, kept := false, face := -1) -> bool:
	var placed = who.get("placed")
	var rec := Items.get_item(item)
	if placed == null or rec.get("prop", "none") == "none" or not within_reach(who, aim):
		return false
	if who.inventory.count(rec.id) <= 0:
		who.nag("put", Lang.line("[not_in_the_bag]", [Items.title(rec.id)]))
		return false
	if things.size() >= MAX_THINGS:
		who.nag("plan_full", "[too_many_blueprints]")
		return false
	var found: Array = placed.ghost_spot(who, self, rec.id, aim, view, kept, face)
	if found[0] == null:
		who.nag("put", Lang.line("[no_room_here]", [Items.title(rec.id)]))
		return false
	return not _set_thing(actions, who, placed, rec.id, found[0], found[1]).is_empty()


## Sets ghost thing `item` at north-west cell `spot` turned `turn` where `who` may build all
## its cells: a door or a window takes the ghost blocks of its cells off into its `wall`.
## The thing, {} when it was not set.
func _set_thing(actions, who, placed, item: String, spot: Vector3i, turn: int) -> Dictionary:
	var filled: Array = placed.volume_of(item, spot, turn)
	for c: Vector3i in filled:
		if actions != null and not actions.territory_allows(who, c, "build"):
			return {}
	var wall := {}
	var gone: Array = []
	if Placed.is_opening(item):
		for c: Vector3i in filled:
			if block_at(c):
				wall[c - spot] = cells[c]
				gone.append(c)
	_drop(gone)
	return add_thing(item, spot, turn, filled, wall)


## Moves the ghost thing filling cell `c` (Protocol.PLAN_THING_MOVE) as a thing set down is
## moved (Placed.move): to north-west cell `aim` turned `turn` (the same cell and a quarter
## more: turned where it stands); a door, a window or a hatch along its wall by the wall's
## cell `aim` pressed (`face` the side of its face, -1 none), or the other way round where it
## stands (its own cell, its turn + 2), its ghost wall going back into its old cells and
## taken off its new ones. Within PLAN_REACH of `who`, where they may build at both ends.
## True if it moved.
func move_thing(actions, who, c: Vector3i, aim: Vector3i, turn: int, face := -1) -> bool:
	var t := thing_at(c)
	var placed = who.get("placed")
	if t.is_empty() or placed == null or not within_reach(who, t.cell) or not within_reach(who, aim):
		return false
	if actions != null and not actions.territory_allows(who, t.cell, "build"):
		return false
	turn = posmod(turn, 4)
	var found: Array
	if Placed.is_opening(t.item) and aim == t.cell and turn == (int(t.turn) + 2) % 4:
		found = [placed.flip_spot(t, turn), turn]
	else:
		found = placed.ghost_move_spot(who, self, t, aim, turn, face)
	if found[0] == null:
		who.nag("put", Lang.line("[no_room_here]", [Items.title(t.item)]))
		return false
	if found[0] == t.cell and found[1] == t.turn:
		return false
	for at: Vector3i in placed.volume_of(t.item, found[0], found[1]):
		if actions != null and not actions.territory_allows(who, at, "build"):
			return false
	drop_thing(t, true)
	return not _set_thing(actions, who, placed, t.item, found[0], found[1]).is_empty()


## Takes the ghost thing filling cell `c` off the blueprint (Protocol.PLAN_THING_TAKE), a
## door's or a window's ghost wall back in its place, within PLAN_REACH of `who` where they
## may build. True if it was taken off.
func erase_thing(actions, who, c: Vector3i) -> bool:
	var t := thing_at(c)
	if t.is_empty() or not within_reach(who, t.cell) or actions != null and not actions.territory_allows(who, t.cell, "build"):
		return false
	drop_thing(t, true)
	return true


## The ghost things within reach of placing of `who` (Tools.PLACE_REACH), the lowest first,
## then the nearest.
func near_things(who) -> Array:
	var out: Array = []
	var p: Vector3 = who.position / CELL
	var r := Tools.PLACE_REACH
	for t: Dictionary in things:
		var c: Vector3i = t.cell
		if absf(c.x + 0.5 - p.x) <= r and absf(c.z + 0.5 - p.z) <= r and absf(c.y - p.y) <= r:
			out.append(t)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x.cell.y != y.cell.y:
			return x.cell.y < y.cell.y
		return Vector3(x.cell).distance_squared_to(p) < Vector3(y.cell).distance_squared_to(p))
	return out


## The action button builds ghost thing `t` (build): set down from the bag of `who` where it
## stands when its cells and the ground under it are ready (Placed.put_ghost). The work
## done, {} when it cannot go there yet, {"swing"} when the hands are tired.
func _build_thing(actions, who, t: Dictionary) -> Dictionary:
	var placed = who.get("placed")
	if placed == null or not actions.territory_allows(who, t.cell, "build"):
		return {}
	var got: int = placed.put_ghost(who, t)
	if got < 0:
		return {"swing": actions.IDLE_SWING}
	if got == 0:
		return {}
	drop_thing(t)
	var done: Dictionary = actions.work(actions.skilled(who, "build", BUILD_SWING, 1.0), "reach",
		Placed.center({"item": t.item, "cell": t.cell, "turn": t.turn}), -1)
	done.placed = 1
	return done


## Ghost thing `t` as plain data, for the save and the clients' copies (to_list,
## Protocol.GHOST_THING): {"thing": item, "cell", "turn", "cells", "wall": [[offset, block
## item], …]}.
static func thing_record(t: Dictionary) -> Dictionary:
	var wall: Array = []
	for o: Vector3i in t.wall:
		wall.append([o, t.wall[o]])
	return {"thing": t.item, "cell": t.cell, "turn": t.turn, "cells": t.cells.duplicate(), "wall": wall}


## Adds the ghost thing of record `d` (thing_record: a save's, the server's) when it is a thing
## still known, its cells near its north-west cell (THING_REACH) and none of them another
## ghost thing's. The thing, {} for none.
func _read_thing(d: Dictionary) -> Dictionary:
	var id: Variant = d.get("thing")
	if not (id is String and Items.has(Items.canon(id))):
		return {}
	var item: String = Items.get_item(Items.canon(id)).id
	var cell: Variant = cell_of(d.get("cell"))
	if Items.get_item(item).get("prop", "none") == "none" or not cell is Vector3i:
		return {}
	var tv: Variant = d.get("turn", 0)
	var turn: int = int(tv) if tv is int or tv is float and is_finite(tv) and absf(tv) < 1e9 else 0
	var filled: Array = []
	var listed: Variant = d.get("cells")
	if listed is Array:
		for v: Variant in listed:
			var c: Variant = cell_of(v)
			if c is Vector3i and _near_cell(c - cell) and not _thing_cells.has(c) and not filled.has(c) \
					and filled.size() < 4 * THING_REACH * THING_REACH:
				filled.append(c)
	if filled.is_empty():
		if _thing_cells.has(cell):
			return {}
		filled.append(cell)
	var wall := {}
	var walled: Variant = d.get("wall")
	if walled is Array:
		for w: Variant in walled:
			if not (w is Array and w.size() == 2 and w[1] is String):
				continue
			var o: Variant = cell_of(w[0])
			var block := Items.canon(w[1])
			if o is Vector3i and _near_cell(o) and Mat.index(Items.get_item(block).get("place", "")) >= 0:
				wall[o] = Items.get_item(block).id
	return add_thing(item, cell, turn, filled, wall)


## Whether offset `o` lies within THING_REACH of a ghost thing's north-west cell.
static func _near_cell(o: Vector3i) -> bool:
	return maxi(maxi(absi(o.x), absi(o.y)), absi(o.z)) <= THING_REACH


## The client's copy: ghost thing `d` (thing_record) was set (Protocol.GHOST_THING); one at
## its north-west cell before goes.
func take_thing(d: Dictionary) -> void:
	var cell: Variant = cell_of(d.get("cell"))
	if cell is Vector3i:
		take_thing_gone(cell)
	_read_thing(d)


## The client's copy: the ghost thing at north-west cell `cell` went (Protocol.GHOST_THING_GONE).
func take_thing_gone(cell: Vector3i) -> void:
	for t: Dictionary in things.duplicate():
		if t.cell == cell:
			drop_thing(t)
