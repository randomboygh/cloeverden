extends RefCounted
## A rope with a grappling hook (an item with `rope`, content/tools/grapple; backlog 2к item 10, decision 86): held
## in the hand in use, a tap on a cliff throws its hook onto the cliff's edge (throw, Protocol.ROPE_THROW). Up: a
## cell of a cliff whose top is over the feet, at most the rope's `rope` cells; down: the edge one stands on (its
## top or face tapped) or the low ground beside it. The hook lies on the cliff's top, the rope hangs from it down
## the face in the column of air beside it until the ground or `rope` cells: a placed thing (Placed, its record's
## `rope` the cells it hangs, its own cell the lowest, turned with its back to the face) whose cells are
## WorldData.ladders, so a body climbs it as it climbs a ladder (Body). It stays hanging (any player may climb it)
## until a tap takes it back into the bag (Placed.take_up: its thrower, or one who may build there); it falls as
## a thing to pick up when the cliff's edge under its hook is dug away (fall_loose). One with `rope.down`
## (content/tools/long_rope, decision 401) is only hung down from the edge one stands on. Down a rope a body slides fast
## (WorldData.slides, Body).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed_kinds.gd")

const CELL := WorldData.CELL


## Whether item `id` is a rope with a hook.
static func is_rope_item(id: String) -> bool:
	return id != "" and int(Items.get_item(id).get("rope", {}).get("length", 0)) > 0


## The rope `who` holds in the hand in use and has in the bag, "" for none.
static func held_rope(who) -> String:
	var id := str(who.held())
	return id if is_rope_item(id) and who.inventory.count(id) > 0 else ""


## Where rope `id` thrown by a body with its feet at `feet` (world units) at cell `aim` (the one tapped) would
## hang in `world`: {"cell": its lowest cell, "rope": the cells it hangs, "turn": its back to the face, "hook": the
## cell its hook lies in, on the cliff's top}; or {"why": the player's text} when it cannot be thrown there.
static func spot(world, feet: Vector3, aim: Vector3i, id: String) -> Dictionary:
	var item := Items.get_item(id)
	var length := int(item.get("rope", {}).get("length", 0))
	var reach := float(item.get("rope", {}).get("reach", 3.0))
	var f := Vector3i((feet / CELL).floor())
	if length <= 0:
		return {"why": "[rope_no_edge]"}
	# Far taps are not looked at: the server is asked any cell.
	if absi(aim.x - f.x) > ceili(reach) + 1 or absi(aim.z - f.z) > ceili(reach) + 1 or absi(aim.y - f.y) > length + 2:
		return {"why": "[too_far]"}
	if not world.is_solid(aim.x, aim.y, aim.z):
		return {"why": "[rope_no_edge]"}
	# The top of the column tapped, up from the cell tapped.
	var top := aim.y
	while top < aim.y + length + 2 and world.is_solid(aim.x, top + 1, aim.z):
		top += 1
	if world.is_solid(aim.x, top + 1, aim.z):
		return {"why": "[rope_too_high]"}
	var here := Vector2(feet.x / CELL, feet.z / CELL)
	var tapped := Vector2i(aim.x, aim.z)
	var sides := _sides(here, tapped)
	var edge := tapped
	var hang := tapped
	var found := false
	var hook_y := top + 1
	# A rope only hung from the top takes an edge a level over or under the feet too: a cliff's brink is seldom level.
	var by_edge: bool = item.get("rope", {}).get("down", false) and absi(hook_y - f.y) == 1 and _drops(world, tapped, hook_y - 1)
	if hook_y > f.y and item.get("rope", {}).get("down", false) and not by_edge:
		return {"why": "[rope_only_down]"}
	if hook_y > f.y and not by_edge:
		# Up: the hook onto the tapped cliff's top, the rope down its face on the side nearest the thrower.
		for d: Vector2i in sides:
			if _free(world, Vector3i(tapped.x + d.x, hook_y - 1, tapped.y + d.y)):
				hang = tapped + d
				found = true
				break
	elif hook_y == f.y or by_edge:
		# Down from the edge tapped (its top or its face), the rope on its far side from the thrower.
		for i in range(sides.size() - 1, -1, -1):
			var d: Vector2i = sides[i]
			if _free(world, Vector3i(tapped.x + d.x, hook_y - 1, tapped.y + d.y)) \
					and (not by_edge or _free(world, Vector3i(tapped.x + d.x, hook_y - 2, tapped.y + d.y))):
				hang = tapped + d
				found = true
				break
	else:
		# Down onto low ground tapped beside the edge the thrower stands at: the rope in the column tapped.
		hook_y = f.y
		for d: Vector2i in sides:
			var e := tapped + d
			if world.is_solid(e.x, f.y - 1, e.y) and not world.is_solid(e.x, f.y, e.y):
				edge = e
				found = true
				break
	if not found:
		return {"why": "[rope_no_edge]"}
	var hook := Vector3i(edge.x, hook_y, edge.y)
	if world.is_solid(hook.x, hook.y, hook.z) or world.blockers.has(hook) or world.ladders.has(hook):
		return {"why": "[rope_no_edge]"}
	if Vector2(hang.x + 0.5, hang.y + 0.5).distance_to(here) > reach + 0.5:
		return {"why": "[too_far]"}
	var n := 0
	while n < length and _free(world, Vector3i(hang.x, hook_y - 1 - n, hang.y)):
		n += 1
	if n < 1:
		return {"why": "[rope_no_edge]"}
	if hook_y > f.y and hook_y - n > f.y + 1:
		# Its end hangs out of reach of the feet: the cliff is higher than the rope is long.
		return {"why": "[rope_too_high]"}
	return {"cell": Vector3i(hang.x, hook_y - n, hang.y), "rope": n, "hook": hook,
		"turn": Placed.turn_facing(edge - hang)}


## The four column steps beside column `c`, the one whose column is nearest point `p` (columns) first.
static func _sides(p: Vector2, c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	var at := func(d: Vector2i) -> float: return p.distance_squared_to(Vector2(c.x + d.x + 0.5, c.y + d.y + 0.5))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return at.call(a) < at.call(b))
	return out


## Whether the ground beside column `c`, its top cell at level `y`, drops two cells or more on some side.
static func _drops(world, c: Vector2i, y: int) -> bool:
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		if _free(world, Vector3i(c.x + d.x, y, c.y + d.y)) and _free(world, Vector3i(c.x + d.x, y - 1, c.y + d.y)):
			return true
	return false


## Whether a rope may hang in cell `c`: no solid ground, no thing set down, no ladder or rope.
static func _free(world, c: Vector3i) -> bool:
	return not world.is_solid(c.x, c.y, c.z) and not world.blockers.has(c) and not world.ladders.has(c)


## `who` throws the rope in the hand in use at cell `aim` (Protocol.ROPE_THROW): it hangs there from the bag (spot),
## where the land lets them build. True if it was thrown.
static func throw(placed, who, aim: Vector3i) -> bool:
	var id := held_rope(who)
	if id == "":
		return false
	var s := spot(placed.world, who.position, aim, id)
	if s.has("why"):
		who.nag("put", s.why)
		return false
	if placed.territory != null and (not placed.territory.may(who, s.hook, "build") \
			or not placed.territory.may(who, s.cell, "build")):
		return false
	if not who.act("place"):
		return false
	if who.inventory.remove(id, 1) < 1:
		return false
	var by: Variant = who.get("id")
	placed.put(Items.get_item(id).id, s.cell, {"turn": s.turn, "rope": s.rope, "by": by if by is int else 0})
	placed.world.note_edit(s.cell.x, s.cell.z)
	return true


## The cell of the cliff's edge rope `e` hooks on: under its hook, behind its top cell.
static func edge_of(e: Dictionary) -> Vector3i:
	var back := -Placed.front_of(e)
	return e.cell + Vector3i(back.x, int(e.rope) - 1, back.y)


## Whether rope `e` still holds: the edge under its hook is solid and its hook's cell free.
static func holds(world, e: Dictionary) -> bool:
	var c := edge_of(e)
	var h := c + Vector3i.UP
	return world.is_solid(c.x, c.y, c.z) and not world.is_solid(h.x, h.y, h.z)


## The ropes of `placed` whose edge is gone fall: each is gone from the wall and lies on the ground under it as a
## thing to pick up (Placed.step). Only those in chunks made whole are asked.
static func fall_loose(placed) -> void:
	for e: Dictionary in placed.ropes.duplicate():
		var c: Vector3i = e.cell
		var chunk = placed.world.chunk_at(c.x, c.z)
		if chunk == null or not chunk.final or holds(placed.world, e):
			continue
		placed.take_away(e)
		var w = placed.world
		var y := c.y
		while y > 1 and y > c.y - 64 and not w.is_solid(c.x, y - 1, c.z):
			y -= 1
		w.add_drop(e.item, Vector3(c.x + 0.5, y, c.z + 0.5) * CELL, 0.0)
		placed.drops_changed.emit(WorldData.chunk_key(c.x, c.z))
