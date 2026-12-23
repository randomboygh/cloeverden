extends RefCounted
## Cups for the sap of trees (backlog 2х item 3, content/tools/rubber): an item with `taps` hung on the trunk of a grown
## tree whose species has `sap` (the hevea of the jungle), a cup a tree, its back to the trunk (Placed.ON_TRUNK,
## PlacedSpots). Day and night, whoever is near or not, the sap runs into it, all its `taps` portions in `tap_days` of the
## game (`sap` of its record: the portions in it, a part of one too, saved); a tap takes the whole ones into the bag
## (Placed.take_sap) and it fills up again: the tree is not hurt and gives it year after year. The cup of a tree felled,
## or walled in, falls to the ground, what was in it spilt. A rule of the server; the copies hear of a portion run in by
## Placed.water_changed.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed_kinds.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const CELL := WorldData.CELL
## Seconds between two looks at the cups.
const EVERY := 2.0
## How many cells under a cup the ground it falls to is looked for.
const FALL_DEPTH := 64

var placed
var clock
var _wait := 0.0
## The clock's days at the last look (-1 before the first).
var _at := -1.0


## The cups over `seconds` of play: every EVERY seconds the days gone by since the last look run into each.
func step(seconds: float) -> void:
	_wait -= seconds
	if _wait > 0.0 or placed == null or clock == null:
		return
	_wait = EVERY
	var now: float = clock.now()
	var days := 0.0 if _at < 0.0 else maxf(now - _at, 0.0)
	_at = now
	for e: Dictionary in placed.cups.duplicate():
		if not hangs(e):
			fall(e)
		elif days > 0.0:
			run(e, days)


## `days` of the game of sap run into cup `e`; a portion full is told (Placed.water_changed).
func run(e: Dictionary, days: float) -> void:
	var rec := Items.get_item(e.item)
	var had: int = placed.sap_in(e)
	e.sap = minf(float(e.sap) + days * float(rec.taps) / float(rec.tap_days), rec.taps)
	if placed.sap_in(e) != had:
		placed.water_changed.emit(e)


## Whether cup `e` still hangs: the trunk at its back gives sap and its cell is open. Where the land is not made whole
## (its cell's chunk or the trunk's not in memory yet) it does.
func hangs(e: Dictionary) -> bool:
	var w = placed.world
	var c: Vector3i = e.cell
	var b: Vector3i = c + placed.SIDES[e.turn]
	for at: Vector3i in [c, b]:
		var chunk = w.chunk_at(at.x, at.z)
		if chunk == null or not chunk.final:
			return true
	return w.get_cell(c.x, c.y, c.z) == Mat.AIR and placed.sap_beside(c, e.turn) != ""


## Cup `e` lost its tree: it lies on the ground under it as a thing to pick up, empty.
func fall(e: Dictionary) -> void:
	var w = placed.world
	var c: Vector3i = e.cell
	placed.take_away(e)
	while c.y < w.size_y - 1 and w.is_solid(c.x, c.y, c.z):
		c.y += 1
	var low := maxi(1, c.y - FALL_DEPTH)
	while c.y > low and not w.is_solid(c.x, c.y - 1, c.z):
		c.y -= 1
	w.add_drop(e.item, (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL, Dice.angle())
	placed.drops_changed.emit(WorldData.chunk_key(c.x, c.z))
