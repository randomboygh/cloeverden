extends "res://src/shared/game/hands/actions_dig.gd"
## The rules of the hands, part six (world_actions.gd): placing blocks and planting
## seeds and bushes.

## Seconds between two placings of a stroke, and of the action button (slower, so a
## bridge grows a cell at a time while walking).

const PLACE_SWING := 0.1
const FRONT_PLACE_SWING := 0.25
## The cells round one that touch it by a face, and those that touch it along an edge alone.
const FACES: Array[Vector3i] = [Vector3i.DOWN, Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
const EDGES: Array[Vector3i] = [
	Vector3i(-1, -1, 0), Vector3i(1, -1, 0), Vector3i(0, -1, -1), Vector3i(0, -1, 1),
	Vector3i(-1, 0, -1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1), Vector3i(1, 0, 1),
	Vector3i(-1, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 1, -1), Vector3i(0, 1, 1)]


## Places the block in the hand in use of `who` with its brush around `center`, across
## face `normal`: each cell that is free, within reach, no higher than level `top` and
## next to something solid. The swing tells how many were placed (`placed`).
func place_at(who, center: Vector3i, normal: Vector3i, top: int) -> Dictionary:
	var item: String = who.held()
	var block := Mat.index(Items.get_item(item).get("place", ""))
	# A road (Mat.is_laid) is laid only by the blueprint of the build mode (Plans.draw).
	if block < 0 or Mat.is_laid(block):
		return {}
	var free: bool = rules.free_build
	var placed := 0
	var fresh := 0
	var far := false
	for cell in Tools.brush_shape(center, normal, who.brush()):
		if not can_put(who, cell, top):
			far = far or too_far(who, cell, Tools.PLACE_REACH)
			continue
		if not _may(who, cell, "build"):
			continue
		if not free and who.inventory.count(item, Inventory.PLAIN) == 0:
			# (A fine gem, Specimens, would lose its size in the wall: it is not laid.)
			who.nag("no_block", Lang.line("[not_in_the_bag]" if who.inventory.count(item) == 0 else "[too_fine_to_lay]", [Items.title(item)]))
			break
		if not who.act("place", "build"):
			break
		if not free:
			who.inventory.remove(item, 1)
		if build_cell(cell, block):
			fresh += 1
		_lay_bare(cell)
		placed += 1
	if placed > 0:
		var done := _work(building(who, PLACE_SWING, fresh), "reach",
			(Vector3(center) + Vector3(0.5, 0.5, 0.5)) * CELL, block)
		done.placed = placed
		return done
	if far:
		who.nag("far", "[too_far]")
	return {}


## Whether `who` can place the block in its hand in use in `cell` (never a road, laid
## only by the blueprint: Plans.draw): in the world, no higher than level `top`, within
## reach, air or water clear of the body and of placed things, next to something solid.
func can_place(who, cell: Vector3i, top: int) -> bool:
	if Tools.lays(who.held()):
		return false
	return can_put(who, cell, top)


## Whether a block can be put in `cell` by `who` (see can_place). With `by_edge` (the blueprint's
## blocks, Plans.build) one touching something solid along an edge alone is held too: each ring of a
## hipped roof meets the one under it so, and eaves the wall's top.
func can_put(who, cell: Vector3i, top: int, by_edge := false) -> bool:
	if not world.in_bounds(cell.x, cell.y, cell.z) or cell.y > top or too_far(who, cell, Tools.PLACE_REACH):
		return false
	var cur: int = world.get_cell(cell.x, cell.y, cell.z)
	if cur != Mat.AIR and cur != Mat.WATER or who.overlaps_cell(cell) or world.blocker_top(cell.x, cell.y, cell.z) > 0.0 \
			or world.ladders.has(cell):
		return false
	return _touches_solid(cell, FACES) or by_edge and _touches_solid(cell, EDGES)


## Whether one of the cells at offsets `sides` from `cell` is solid.
func _touches_solid(cell: Vector3i, sides: Array[Vector3i]) -> bool:
	for d in sides:
		var n := cell + d
		if world.is_solid(n.x, n.y, n.z):
			return true
	return false


## The ground cell a road (a material Mat.is_laid: paving, a boardwalk; decision 210) goes
## into for cell `cell` of a blueprint's stroke (Plans.draw, drawn at the level over the
## ground): `cell` itself when it is natural loose ground open to the air (grass, earth, a
## trodden path, sand), else the one under it (the stroke's cell is the air over the ground),
## else the one over it or two under it (a stroke drawn level over a hill meets the ground a
## level off); null when none takes one. Within reach of `who` only with `reach`.
func lay_spot(who, cell: Vector3i, top: int, reach := true) -> Variant:
	for c: Vector3i in [cell, cell + Vector3i.DOWN, cell + Vector3i.UP, cell + Vector3i.DOWN * 2]:
		if can_lay(who, c, top, reach):
			return c
	return null


## Whether a road can be laid into ground cell `cell` by `who`: in the world, no higher than
## level `top`, within reach (with `reach`), natural loose ground (WorldData.is_natural,
## Mat.can_slope), not a road or a bed already, open to the air, with no bush, tree, crop or
## thing on it.
func can_lay(who, cell: Vector3i, top: int, reach := true) -> bool:
	if not world.in_bounds(cell.x, cell.y, cell.z) or cell.y > top \
			or reach and too_far(who, cell, Tools.PLACE_REACH):
		return false
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if not Mat.can_slope(m) or Mat.is_laid(m) or Mat.is_bed(m) or not world.is_natural(cell.x, cell.y, cell.z):
		return false
	var up := cell + Vector3i.UP
	return world.get_cell(up.x, up.y, up.z) == Mat.AIR and not world.bushes.has(up) \
		and world.blocker_top(up.x, up.y, up.z) <= 0.0 and world.blocker_top(cell.x, cell.y, cell.z) <= 0.0 \
		and not world.ladders.has(up) and tree_of(cell) == null and world.field_at(cell) == null


## Lays road `block` into ground cell `cell` (see lay_spot): the cell keeps its natural
## slope (WorldData.set_material); the grass and what grew on it go. True when it is new work for the skill of building
## (build_cell).
func lay_cell(cell: Vector3i, block: int) -> bool:
	world.set_turf(cell, null)
	world.set_material(cell.x, cell.y, cell.z, block)
	world.mend(cell)
	_changed(cell)
	return _is_new(cell)


# --- The action button ------------------------------------------------------------------


## Plants item `id` from the bag of `who` in front of it: a bush (an item with `plant`)
## on grass, seeds (with `sow`) on the bare ground they grow on; true if it was planted.
func plant(who, id: String) -> bool:
	var spot: Variant = plant_spot(who, id)
	if spot == null:
		var item := Items.get_item(id)
		who.nag("plant", "[you_can_plant_on_level]" if item.get("plant", "") != "" \
			else "[you_can_sow_on_bare]")
		return false
	return plant_at(who, id, spot)


## The ground cell round `who` where item `id` would be planted (see plant_at), in the
## order of Tools.sector, or null.
func plant_spot(who, id: String) -> Variant:
	var feet: Vector3i = who.feet()
	for o in Tools.sector(who.facing_step()):
		for dy in [-1, 0, -2]:
			var cell: Vector3i = feet + Vector3i(o.x, dy, o.y)
			if _can_plant(who, id, cell):
				return cell
	return null


## Plants item `id` from the bag of `who` on ground cell `cell` (the cell a bush stands
## on, or the ground that seeds turn into their `sow`); true if it was planted.
func plant_at(who, id: String, cell: Vector3i) -> bool:
	var item := Items.get_item(id)
	if item.is_empty() or who.inventory.count(item.id) == 0:
		who.nag("no_seed", Lang.line("[not_in_the_bag]", [Items.title(id)]))
		return false
	if not _can_plant(who, id, cell):
		who.nag("plant", "[cant_plant_here]")
		return false
	if not _may(who, cell, "build"):
		return false
	if not who.act("gather", "farm"):
		return false
	who.inventory.remove(item.id, 1)
	if item.plant != "":
		var at := cell + Vector3i.UP
		Growth.place_bush(world, at.x, at.y, at.z, Bushes.index(item.plant))
		world.note_bush(at)
		if gardens != null:
			gardens.note_planted(at)
		looks_changed.emit(WorldData.chunk_key(at.x, at.z))
	else:
		world.set_material(cell.x, cell.y, cell.z, Mat.index(item.sow))
		world.set_turf(cell, item.crop)
		_changed(cell)
	return true


## Whether item `id` can be planted on ground cell `cell` within reach of `who`: a bush
## on level grass with air above, seeds on the ground their `sow` grows from (what that
## material is cut down to) open to the air.
func _can_plant(who, id: String, cell: Vector3i) -> bool:
	var item := Items.get_item(id)
	if item.is_empty() or too_far(who, cell, Tools.PLACE_REACH):
		return false
	var at := cell + Vector3i.UP
	if item.plant != "":
		return Bushes.index(item.plant) >= 0 and Growth.bush_fits(world, at.x, at.y, at.z) and not world.bushes.has(at) \
			and not who.overlaps_cell(at)
	if item.sow == "":
		return false
	var grows := Mat.index(item.sow)
	return grows >= 0 and Tools.mown(grows) == world.get_cell(cell.x, cell.y, cell.z) \
		and world.get_cell(at.x, at.y, at.z) == Mat.AIR and not world.bushes.has(at)


# --- The year -----------------------------------------------------------------------------
