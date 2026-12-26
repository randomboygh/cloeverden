extends RefCounted
## The edges of roofs the rain runs off: what is drawn dripping there (RainSplashes), what fills a barrel set under one
## (Placed) and wets who stands there (Character) all ask here, so they agree.

const WorldData := preload("res://src/shared/world/world_data.gd")

## A roof's edge drips only where the land lies this many cells under it.
const HIGH := 2


## The level of the top of what is built on column (`x`, `z`), -1 where its top grew there or there is none.
static func built_top(w, x: int, z: int) -> int:
	var c = w.chunk_at(x, z)
	if c == null:
		return -1
	var col: int = ((z & w.MASK) << w.SHIFT) | (x & w.MASK)
	var top: int = w.top_level(~(c.air[col] | c.water[col] | c.leaf[col]) & w.all_bits)
	if top < HIGH or c.wild[col] & (1 << top) != 0 or c.logs[col] & (1 << top) != 0:
		return -1
	return top


## The level the water off side `d` (WorldData.SIDES) of built column (`x`, `z`), its top at level `top`, falls to, -1 when
## none runs off there: it runs down the roof's slope, over land at least HIGH cells lower, off a roof (air under it or
## under the column behind it), not off a bare wall.
static func falls_to(w, x: int, z: int, top: int, d: Vector2i) -> int:
	var f: int = w.form_at(x, top, z)
	if f == WorldData.FORM_CUBE:
		if _slopes(w, x + d.y, top, z + d.x) or _slopes(w, x - d.y, top, z - d.x):
			# The end of a ridge: the water runs down the slopes beside it, not over the gable.
			return -1
	else:
		var ex := 0.5 + d.x * 0.5
		var ez := 0.5 + d.y * 0.5
		if WorldData.form_top(f, ex, ex, ez, ez) > 0.3:
			return -1
	var land: int = w.surface_y(x + d.x, z + d.y)
	if land < 0:
		land = w.top_level(w.water_col(x + d.x, z + d.y)) + 1
	if land <= 0 or top - land < HIGH - 1:
		return -1
	return land if _hollow(w, x, z, top) or _hollow(w, x - d.x, z - d.y, top + 1) else -1


## Whether water off a roof falls into column (`x`, `z`) from over level `y`, the column itself open to the sky.
static func over(w, x: int, y: int, z: int) -> bool:
	if w.roof_level(x, z) >= y:
		return false
	for d: Vector2i in WorldData.SIDES:
		var top := built_top(w, x - d.x, z - d.y)
		if top > y and falls_to(w, x - d.x, z - d.y, top, d) >= 0:
			return true
	return false


## Whether the block of column (`x`, `z`) at level `y` or under it is a ramp of a roof.
static func _slopes(w, x: int, y: int, z: int) -> bool:
	return w.form_at(x, y, z) != WorldData.FORM_CUBE or w.form_at(x, y - 1, z) != WorldData.FORM_CUBE


## Whether column (`x`, `z`) has its highest solid cell at or just under level `most` and air under what it stands on.
static func _hollow(w, x: int, z: int, most: int) -> bool:
	var solid: int = ~(w.air_col(x, z) | w.water_col(x, z) | w.leaf_col(x, z)) & w.all_bits
	var top: int = w.top_level(solid)
	if top < 3 or top > most + 1:
		return false
	# Within three cells: a roof two cells thick still counts.
	return ~solid & (7 << (top - 3)) != 0
