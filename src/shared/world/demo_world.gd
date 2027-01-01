extends "res://src/shared/world/demo_build.gd"
## The demo world's things, part 3 and the last (see demo_land.gd; callers preload this
## one): what the plan sets down in its town (Placed.put_plan, a new world only): the doors
## and gates, the windows, each building's furniture by its use (`furnish`, the
## hearth before its chimney), the things standing in the streets and yards (`things`), the
## graves (`graves`), the fences (`fences`), and the tamed animals staying in their places
## (`animals`).

const Items := preload("res://src/shared/content/items.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")


## The cells a side of the square a thing of item `id` stands in (the plan's `sizes`; 1
## for one it does not name).
static func size_of(id: String) -> int:
	var v: Variant = plan().get("sizes", {})
	return int(v.get(id, 1)) if v is Dictionary else 1


## The things of the plan (Placed.put_plan): [item, north-west cell, turn, fuel, more].
func plan_things() -> Array:
	var out := []
	for p: Dictionary in parts:
		if p.kind == PART_WALL:
			for g: Dictionary in p.gates:
				_put(out, g.door, Vector3i(g.cell.x, _gate_level(g) + 1, g.cell.y), 0 if p.along_x else 1)
		elif p.kind == PART_HOUSE:
			_house_things(p, out)
	for t: Array in listed("things"):
		var y := ground_at(int(t[1]), int(t[2])) + 1 + (int(t[4]) if t.size() > 4 else 0)
		_put(out, str(t[0]), Vector3i(int(t[1]), y, int(t[2])), int(t[3]) if t.size() > 3 else 0,
			t[5] if t.size() > 5 and t[5] is Dictionary else {})
	for g: Array in listed("graves"):
		var kinds: Array = g[4]
		var i := 0
		for z in range(int(g[1]), int(g[1]) + int(g[3]), 3):
			for x in range(int(g[0]), int(g[0]) + int(g[2]), 2):
				if not kinds.is_empty():
					_put(out, str(kinds[i % kinds.size()]), Vector3i(x, ground_at(x, z) + 1, z), 0)
				i += 1
	for f: Array in listed("fences"):
		_fence(f, out)
	return out


## Adds thing `id` at `cell` turned `turn` when its mod is loaded: a fire burning with all
## the fuel it holds, or cold when `lit` is off (as one set down: every fire burning is a
## light the phone pays for, so the plan lights a few, `uses` `lit`).
static func _put(out: Array, id: String, cell: Vector3i, turn: int, more := {}, lit := true) -> void:
	if not Items.has(id):
		return
	var most: float = Items.get_item(id).get("fire", {}).get("most", 0.0)
	var fuel := -1.0
	if most > 0.0:
		fuel = most if lit else 0.0
	out.append([id, cell, turn, fuel, more])


## Building `h`'s doors, windows, hearth and furniture.
func _house_things(h: Dictionary, out: Array) -> void:
	var r: Rect2i = h.rect
	var level := _floor(h)
	var hh: int = h.storey
	for o: Dictionary in h.ops:
		if o.item == "":
			continue
		var size: int = o.to - o.from + 1
		var at := side_cell(r, o.side, o.from)
		if o.side == 1 or o.side == 3:
			at.x -= size - 1
		_put(out, o.item, Vector3i(at.x, level + o.storey * hh + o.low, at.y), 0 if o.side % 2 == 0 else 1)
	var use: Dictionary = h.use_rec
	var hearth := str(use.get("hearth", ""))
	if hearth != "" and h.chimney != NO_CELL:
		var c: Vector2i = h.chimney
		var side: int = h.chimney_side
		var at: Vector2i = [Vector2i(c.x - 1, c.y + 1), Vector2i(c.x - 2, c.y - 1), Vector2i(c.x - 1, c.y - 2),
			Vector2i(c.x + 1, c.y - 1)][side]
		_put(out, hearth, Vector3i(at.x, level + 1, at.y), side, {}, bool(use.get("lit", false)))
	# The furniture: the first list the plan has of the use's for a building as deep and of
	# as many storeys (see furnish_key), the other way round, left for right, in one whose stairs go up on
	# the right: a list keeps the walls of the stairs on the left bare, or no one gets past what hangs there.
	var right: bool = h.stairs_right
	var lists: Variant = plan().get("furnish", {})
	if not lists is Dictionary:
		return
	for f: Array in lists.get(furnish_key(h, lists), []):
		var id := str(f[0])
		var size := size_of(id)
		var cell := local_cell(h, -1 - int(f[1]) if right else int(f[1]), int(f[2]), size)
		var storey := int(f[4]) if f.size() > 4 else 0
		if storey >= h.storeys:
			continue
		var more: Dictionary = (f[5] as Dictionary).duplicate() if f.size() > 5 and f[5] is Dictionary else {}
		var turn := world_turn(h, -int(f[3]) if right else int(f[3]))
		var y := level + storey * hh + 1
		# A light hung (`hang`): on the wall behind it as it is turned (`wall`), a level up, or under
		# the ceiling (the next storey's floor).
		if more.get("hang") is String:
			y += 1 if more.hang == "wall" else hh - 2
			more.hang = turn + 1 if more.hang == "wall" else 5  # Placed.HANG_CEILING
		_put(out, id, Vector3i(cell.x, y, cell.y), turn, more)


## The stairs the plan had as things before its buildings' steps were blocks (2026-12-22): [the thing, the columns they
## stood on (Vector2i -> anything)], for a world saved then (Session.still_set).
func old_stairs() -> Array:
	var columns := {}
	for p: Dictionary in parts:
		if p.kind == PART_HOUSE:
			columns.merge(p.stairs)
	return [str(plan().get("old_stairs", "")), columns]


## The key of `lists` (the plan's `furnish`) building `h` takes: its use's list for one
## deeper than wide (`_deep`) and of its storeys (`_n`), the more fitting first
## (`home_deep_2`, `home_deep`, `home_2`, `home`); "" when there is none.
static func furnish_key(h: Dictionary, lists: Dictionary) -> String:
	var r: Rect2i = h.rect
	var across := r.size.x - 2 if h.front % 2 == 0 else r.size.y - 2
	var deep := r.size.y - 2 if h.front % 2 == 0 else r.size.x - 2
	var use: String = h.use
	var tries := [use + "_" + str(h.storeys), use]
	if deep > across:
		tries = [use + "_deep_" + str(h.storeys), use + "_deep"] + tries
	for k: String in tries:
		if lists.has(k):
			return k
	return ""


## A fence round rect [x, z, w, d, gate side] (n, e, s, w or "" for none): a fence on each
## cell of its edge, a gate two cells wide in the middle of the gate's side.
func _fence(f: Array, out: Array) -> void:
	var r := Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3]))
	var gate_side: int = SIDES.get(str(f[4]), -1)
	var fence := str(plan().get("fence", ""))
	var gate := str(plan().get("gate", ""))
	for side in 4:
		var n := _side_len(r, side)
		var mid := n / 2 - 1
		var along := 0
		while along < n:
			var at := side_cell(r, side, along)
			if side == gate_side and along == mid:
				var nw := at - (Vector2i(1, 0) if side % 2 == 1 else Vector2i.ZERO)
				_put(out, gate, Vector3i(nw.x, ground_at(at.x, at.y) + 1, nw.y), 0 if side % 2 == 0 else 1)
				along += 2
				continue
			# A corner is the north or the south side's.
			if side % 2 == 0 or (along > 0 and along < n - 1):
				_put(out, fence, Vector3i(at.x, ground_at(at.x, at.y) + 1, at.y), 0 if side % 2 == 0 else 1)
			along += 1


## The tamed animals of the plan (Wildlife.add_tamed; whose they are, Session.from_saved says), each staying at its
## place: `animals` [kind, x, z].
func plan_animals() -> Array:
	var out := []
	for a: Array in listed("animals"):
		var kind := str(a[0])
		if not AiRules.SPECIES.has(kind):
			continue
		var at := [(int(a[1]) + 0.5) * WorldData.CELL, (ground_at(int(a[1]), int(a[2])) + 1) * WorldData.CELL,
			(int(a[2]) + 0.5) * WorldData.CELL]
		out.append({"kind": kind, "at": at, "stay": at})
	return out
