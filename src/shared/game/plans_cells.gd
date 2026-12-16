extends "res://src/shared/game/plans_shapes.gd"
## The blueprint, part 2 (see plans.gd): the ghost cells as kept, the farming mode's marks among
## them told apart by their values (is_mark), ghost blocks put, set and taken off, a saved cell
## read (cell_of) and the client's copy fed (take).


## The farming mode's works (FarmMode): till a bed, sow or plant what is chosen on the
## palette, water a bed, reap a ripe crop.
const WORKS := ["till", "sow", "water", "reap"]
## The marks of the works in `cells`: every mark begins with `~`, which no item id does;
## a mark to sow is SOW and the item sown (sown).
const TILL := "~till"
const WATER := "~water"
const REAP := "~reap"
const SOW := "~sow:"
const WORK_MARKS := {"till": TILL, "water": WATER, "reap": REAP}
## How far over and under the cell a stroke starts on the ground of each column is
## looked for, in levels.
const FARM_UP := 3
const FARM_DOWN := 3
## Columns one line may have at most (one square: MAX_FLAT).
const MAX_LINE := 2 * PLAN_REACH


## Whether `v` (a value of `cells`) is a mark of the farming mode, not the blueprint's.
static func is_mark(v: String) -> bool:
	return v.begins_with("~")


## The item mark `v` sows ("" when it is no mark to sow).
static func sown(v: String) -> String:
	return v.substr(SOW.length()) if v.begins_with(SOW) else ""


## Whether item `item` is sown or planted by the farming mode (seeds, saplings).
static func is_seed(item: String) -> bool:
	return Tools.use_of(item) in ["plant", "sow"]


## Takes the marks off `of`.
func _drop(of: Array) -> void:
	var gone: Array = []
	for c: Vector3i in of:
		if cells.has(c):
			cells.erase(c)
			forms.erase(c)
			gone.append(c)
	if not gone.is_empty():
		changed.emit(gone, "")


## Ghost blocks where blocks are missing (Placed: the hole of a door or a window taken
## out of a wall, or moved off with too few blocks to fill its place): `of` cell -> the
## item of the block, a cube, in each cell that has no ghost yet, as many as MAX_CELLS
## lets. How many were added.
func put_ghosts(of: Dictionary) -> int:
	var by_item := {}
	var added := 0
	for c: Vector3i in of:
		if cells.has(c) or cells.size() >= MAX_CELLS:
			continue
		cells[c] = of[c]
		forms.erase(c)
		if not by_item.has(of[c]):
			by_item[of[c]] = []
		by_item[of[c]].append(c)
		added += 1
	for item: String in by_item:
		changed.emit(by_item[item], item)
	return added


## Sets ghost cells `of` (cell -> [the block's item, "" none; its form, 0 a cube]) as they
## are given (PlanHistory: a step undone or done again), and tells of them. How many.
func set_ghosts(of: Dictionary) -> int:
	var by_item := {}
	for c: Vector3i in of:
		var item: String = of[c][0]
		var form: int = of[c][1]
		if item == "":
			cells.erase(c)
		else:
			cells[c] = item
		if form != 0 and item != "":
			forms[c] = form
		else:
			forms.erase(c)
		if not by_item.has(item):
			by_item[item] = []
		by_item[item].append(c)
	for item: String in by_item:
		changed.emit(by_item[item], item)
	return of.size()


## Takes the ghost blocks off cells `of` a thing now fills (Placed: a door or a window set
## into a hole the blueprint was to wall up): no block goes there any more. The farming
## mode's marks stay.
func drop_ghosts(of: Array) -> void:
	var gone: Array = []
	for c in of:
		if cells.has(c) and not is_mark(cells[c]):
			gone.append(c)
	_drop(gone)


## The forms of ghost cells `list` (0 a cube), for the client's copy (take).
func forms_of(list: Array) -> Array:
	var out: Array = []
	for c in list:
		out.append(forms.get(c, 0))
	return out


## Cell `v` as a save keeps it: a Vector3i, the words "(x, y, z)" JSON writes one as, or
## [x, y, z]; null when it is none of them.
static func cell_of(v: Variant) -> Variant:
	if v is Vector3i:
		return v
	var parts: Array = []
	if v is String:
		var s: String = v
		if not (s.begins_with("(") and s.ends_with(")")):
			return null
		for word in s.substr(1, s.length() - 2).split(","):
			parts.append(word.strip_edges())
	elif v is Array:
		parts = v
	if parts.size() != 3:
		return null
	var n: Array[int] = []
	for p: Variant in parts:
		if p is String and (p as String).is_valid_int() and (p as String).length() < 11:
			n.append((p as String).to_int())
		elif p is int or p is float and is_finite(p) and absf(p) < 1e9:
			n.append(int(p))
		else:
			return null
	return Vector3i(n[0], n[1], n[2])


## The client's copy: ghost cells came (`item`, of `of`: their forms in the same order,
## forms_of) or went ("").
func take(list: Array, item: String, of := []) -> void:
	var got: Array = []
	for k in list.size():
		var c: Variant = list[k]
		if c is Vector3i:
			forms.erase(c)
			if item == "":
				cells.erase(c)
			else:
				cells[c] = item
				var f: Variant = of[k] if k < of.size() else 0
				if f is int and WorldData.form_kind(f) != WorldData.FORM_CUBE:
					forms[c] = f & (15 | WorldData.FORM_NOTCH)
			got.append(c)
	changed.emit(got, item)
