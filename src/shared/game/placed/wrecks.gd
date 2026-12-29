extends "res://src/shared/game/placed/camps.gd"
## The sunken boats with a chest (backlog section 10; the user, 2026-12-29: very seldom and far from the start, as a
## traveller's camp): the records of Camps with `water`. One is laid as a camp is, ahead of a player far out and out of
## everybody's sight, on a level bed under the sea or a lake; the next one in this world no sooner than `rest` seasons after
## it, whenever the last camp was. The boat (an item's `wreck`) stays for good; the chest is an ordinary one, filled once by
## its item's `loot` (Treasure), so its things are the first diver's, and empty it may be taken home. Nothing tells of it but
## its shape through the water and a few bubbles (WreckBubbles).
## Saved with the world is only the day the last one was laid (to_saved), beside the things themselves.

const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")


func _records() -> Array:
	return Records.sunken()


## Whether the open water of column `at` is of a kind record `r` lies in.
func _suits(r: Dictionary, at: Vector2i) -> bool:
	var top: int = world.open_water(at.x, at.y, world.size_y)
	return top >= 0 and _kind(at.x, top, at.y) in r.water


## The kind of the water whose top cell is (x, top, z) by the names of a record's `water`; "" for a river's.
func _kind(x: int, top: int, z: int) -> String:
	if world.sea(x, top, z):
		return "sea"
	var c = world.chunk_at(x, z)
	return "" if c == null or c.natural[top * WorldData.LAYER + WorldData.col_of(x, z)] & WorldData.RIVER_WATER else "lake"


func _try(r: Dictionary, corner: Vector2i) -> bool:
	var turn := rng.randi() % 4
	var y := fits(r, corner, turn)
	if y >= 0:
		lay(r, Vector3i(corner.x, y, corner.y), turn)
	return y >= 0


## The things of record `r` with its square's north-west cell at `corner`, the whole of it turned `turn` quarters clockwise:
## [{item, cell, turn}...].
func things_of(r: Dictionary, corner: Vector3i, turn: int) -> Array:
	var out := []
	for t: Dictionary in r.things:
		var n: int = Placed.size_of(t.item)
		var at := Vector2i(t.at[0], t.at[1])
		for k in turn:
			at = Vector2i(r.size[0] - n - at.y, at.x)
		out.append({"item": t.item, "cell": corner + Vector3i(at.x, 0, at.y), "turn": (t.turn + turn) % 4})
	return out


## The columns the things of `r` (things_of) stand on.
func _columns(r: Dictionary, corner: Vector2i, turn: int) -> Dictionary:
	var out := {}
	for t: Dictionary in things_of(r, Vector3i(corner.x, 0, corner.y), turn):
		for c: Vector3i in placed.cells_of(t):
			out[Vector2i(c.x, c.z)] = true
	return out


## The level of the lowest water cell boat `r` would lie in, turned `turn`; -1 where it does not fit: the bed under it is not
## level and natural, the water not `deep` enough, too deep, frozen, of another kind or under something.
func fits(r: Dictionary, corner: Vector2i, turn := 0) -> int:
	var y := -1
	for col: Vector2i in _columns(r, corner, turn):
		var top: int = world.open_water(col.x, col.y, world.size_y)
		if top < 0 or not _kind(col.x, top, col.y) in r.water or world.leaf_col(col.x, col.y) != 0 or world.frozen_at(col.x, col.y):
			return -1
		var bed := top
		while bed >= 0 and world.get_cell(col.x, bed, col.y) == Mat.WATER:
			bed -= 1
		var deep := top - bed
		if y >= 0 and bed + 1 != y or deep < r.deep[0] or deep > r.deep[1] or bed < 1:
			return -1
		if not world.is_solid(col.x, bed, col.y) or not world.is_natural(col.x, bed, col.y) \
				or world.slope_mask(col.x, bed, col.y) != WorldData.FULL:
			return -1
		y = bed + 1
	return y if y >= 0 and _untouched(corner, corner + Vector2i(r.size[0], r.size[1])) else -1


## Lays boat `r` on the bed, its square's north-west cell at `corner`, turned `turn`.
func lay(r: Dictionary, corner: Vector3i, turn := 0) -> void:
	last = clock.now()
	last_id = r.id
	_owed = false
	# What grew there is gone: it would stand through the planks.
	var tops: Array[Vector3i] = []
	for col: Vector2i in _columns(r, Vector2i(corner.x, corner.z), turn):
		var top := Vector3i(col.x, world.open_water(col.x, col.y, world.size_y), col.y)
		world.set_turf(top, "")
		actions.grass_changed.emit(top)
		tops.append(top)
	actions.cells_set.emit(tops)
	for t: Dictionary in things_of(r, corner, turn):
		var e: Dictionary = placed.put(t.item, t.cell, {"turn": t.turn, "set_day": maxi(0, clock.day - OLD)})
		if Items.is_chest(t.item):
			Treasure.fill_into(e.items, t.item)
	Journal.info("game", "a sunken boat %s laid at %s" % [r.id, corner], true)
