extends RefCounted
## What the locked action button (WorkLock) works at next: the nearest tree to fell, bush with ripe berries, ore that
## shows. Trees and bushes are looked over chunk by chunk, ring after ring round the body, and only as far as the
## nearest one takes; ore, which the world keeps no list of, in the chunks' cells for FRAME_USEC a frame (step). Only ore
## the player can see counts (`seen`): the client's copy of the world holds what is under the ground too, but the lock
## knows no more than the player does. `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const CHUNK := WorldData.CHUNK
## The farthest tree or bush gone to, cells across the ground (a phone held upright shows some 45 from top to bottom).
const FAR := 40.0
## A level up or down weighs as this many cells of way.
const LEVEL := 2.0
## Ore is looked for this many cells round the body, and this many levels under and over its eyes, which are this many
## cells over its feet.
const ORE_FAR := 24
const ORE_UNDER := 12
const ORE_OVER := 8
const EYES := 1.5
## The ore this many cells round one place is one vein, dug out before the next one.
const VEIN := 7
## A level of a vein weighs as more cells of way than there are across it, and what is this near under the body's
## middle is under its feet.
const LEVEL_ROUND := 64.0
const UNDER_FEET := 0.9
## The most places looked at for a way out of a pit.
const PIT_MOST := 400
## The time a frame spends on looking for ore, µs.
const FRAME_USEC := 2000
const SIDES: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1),
	Vector3i(0, 0, -1), Vector3i(0, -1, 0)]

var game
## The ore cells known to show, as a set (look_for_ore, dug_out).
var ore := {}
## The look for them going on: the chunks left, nearest first, the eyes it is done with (in cells), the materials that are
## ore, which of them is looked for in the first chunk and from where in its cells.
var _chunks: Array[Vector2i] = []
var _eyes := Vector3.ZERO
var _ores: Array[int] = []
var _kind := 0
var _from := 0


func _init(g) -> void:
	game = g


## The nearest tree column to the body that `fits` (called with the column), null for none within `far` cells.
func tree(fits: Callable, far := FAR) -> Variant:
	return _nearest(func(key: Vector2i) -> Array: return game.world.trees_in(key).keys(),
		func(col: Vector2i) -> Vector3: return Vector3(game.actions.trunk_cell(game.character, col)), fits, far)


## The nearest bush to the body that `fits` (called with its cell), null for none within `far` cells.
func bush(fits: Callable, far := FAR) -> Variant:
	return _nearest(func(key: Vector2i) -> Array: return game.world.bushes_in(key.x * CHUNK, key.y * CHUNK),
		func(cell: Vector3i) -> Vector3: return Vector3(cell), fits, far)


## The nearest of the things `in_chunk` (called with a chunk's key) lists, each at `at` (a cell) of it, that `fits`,
## within `far` cells.
func _nearest(in_chunk: Callable, at: Callable, fits: Callable, far: float) -> Variant:
	var from: Vector3 = game.player.position / CELL
	var home := WorldData.chunk_key(floori(from.x), floori(from.z))
	# How far the body is from the nearest side of its own chunk: nothing past ring n is nearer than that and n chunks.
	var side := minf(minf(from.x - home.x * CHUNK, (home.x + 1) * CHUNK - from.x),
		minf(from.z - home.y * CHUNK, (home.y + 1) * CHUNK - from.z))
	var seen := []
	for ring in ceili(far / CHUNK) + 1:
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				for thing: Variant in in_chunk.call(home + Vector2i(dx, dz)):
					var way := way_to(from, at.call(thing))
					if way <= far:
						seen.append([way, thing])
		seen.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		while not seen.is_empty() and seen[0][0] <= side + ring * CHUNK:
			var thing: Variant = seen.pop_front()[1]
			if fits.call(thing):
				return thing
	for left: Array in seen:
		if fits.call(left[1]):
			return left[1]
	return null


## How far `cell` is from `from` (in cells) to walk to, near enough: across the ground, and LEVEL a level.
static func way_to(from: Vector3, cell: Vector3) -> float:
	return Vector2(cell.x + 0.5 - from.x, cell.z + 0.5 - from.z).length() + absf(cell.y - from.y) * LEVEL


# --- Ore ----------------------------------------------------------------------------------


## Whether cell `c` is ore.
static func is_ore(w, c: Vector3i) -> bool:
	var m: int = w.get_cell(c.x, c.y, c.z)
	return m > 0 and m < Mat.RECORDS.size() and Mat.RECORDS[m].get("role", "none") == "ore"


## The nearest ore in sight within `far` cells of the body that `fits`, null for none.
func ore_beside(far: float, fits: Callable) -> Variant:
	var from: Vector3 = game.player.position / CELL
	var middle := Vector3i(from.floor())
	var n := ceili(far)
	var best: Variant = null
	var best_way := far
	for dy in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for dx in range(-n, n + 1):
				var c := middle + Vector3i(dx, dy, dz)
				if not is_ore(game.world, c):
					continue
				var way := (Vector3(c) + Vector3(0.5, 0.5, 0.5)).distance_to(from)
				if way < best_way and seen(game.world, c, from + Vector3(0.0, EYES, 0.0)) and fits.call(c):
					best_way = way
					best = c
	return best


## Begins to look for the ore that shows round the body (`ore`), a few chunks a frame (step).
func look_for_ore() -> void:
	var from: Vector3 = game.player.position / CELL
	ore = {}
	_eyes = from + Vector3(0.0, EYES, 0.0)
	_ores = []
	for m in Mat.RECORDS.size():
		if Mat.RECORDS[m].get("role", "none") == "ore":
			_ores.append(m)
	_chunks = []
	var low := WorldData.chunk_key(floori(from.x) - ORE_FAR, floori(from.z) - ORE_FAR)
	var high := WorldData.chunk_key(floori(from.x) + ORE_FAR, floori(from.z) + ORE_FAR)
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			_chunks.append(Vector2i(x, z))
	_chunks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _off(a) < _off(b))
	_begin_chunk()


func looking() -> bool:
	return not _chunks.is_empty()


## Goes on looking for FRAME_USEC.
func step() -> void:
	var w = game.world
	var until := Time.get_ticks_usec() + FRAME_USEC
	var end := mini(w.size_y, floori(_eyes.y) + ORE_OVER) << WorldData.LAYER_SHIFT
	while not _chunks.is_empty():
		var key: Vector2i = _chunks[0]
		var chunk = w.chunks.get(key)
		while chunk != null and _kind < _ores.size():
			# (A chunk's cells lie level over level, so the engine's own search finds the few that are ore.)
			var i: int = chunk.cells.find(_ores[_kind], _from)
			if i < 0 or i >= end:
				_kind += 1
				_from = _low()
				continue
			_from = i + 1
			var c := Vector3i(key.x * CHUNK + (i & WorldData.MASK), i >> WorldData.LAYER_SHIFT,
				key.y * CHUNK + ((i >> WorldData.SHIFT) & WorldData.MASK))
			if Vector2(c.x + 0.5 - _eyes.x, c.z + 0.5 - _eyes.z).length() <= ORE_FAR and seen(w, c, _eyes):
				ore[c] = true
			if Time.get_ticks_usec() > until:
				return
		_chunks.pop_front()
		_begin_chunk()


func _begin_chunk() -> void:
	_kind = 0
	_from = _low()


## Where the lowest level looked at begins in a chunk's cells.
func _low() -> int:
	return maxi(0, floori(_eyes.y) - ORE_UNDER) << WorldData.LAYER_SHIFT


func _off(key: Vector2i) -> float:
	return (Vector2(key) * CHUNK + Vector2.ONE * CHUNK * 0.5).distance_squared_to(Vector2(_eyes.x, _eyes.z))


## Whether a player whose eyes are at `eyes` (in cells) can know of the ore in `c`: a side of it lies open under the
## sky, or in plain sight of them (in a cave, down a shaft).
static func seen(w, c: Vector3i, eyes: Vector3) -> bool:
	for s in SIDES:
		var n := c + s
		if w.chunk_at(n.x, n.z) == null or Mat.is_solid(w.get_cell(n.x, n.y, n.z)):
			continue
		var top: int = w.surface_y(n.x, n.z)
		if top >= 0 and n.y >= top or _in_sight(w, eyes, Vector3(n) + Vector3(0.5, 0.5, 0.5)):
			return true
	return false


## Whether nothing solid lies between `from` and `to` (in cells).
static func _in_sight(w, from: Vector3, to: Vector3) -> bool:
	var n := ceili(from.distance_to(to) * 2.0)
	for i in range(1, n):
		var p := from.lerp(to, float(i) / n)
		if Mat.is_solid(w.get_cell(floori(p.x), floori(p.y), floori(p.z))):
			return false
	return true


## The ore round `dug` (a cell just dug) looked at again: what is gone is forgotten, what lies bare now is known.
func dug_out(dug: Vector3i) -> void:
	var w = game.world
	for dy in range(-1, 2):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var c := dug + Vector3i(dx, dy, dz)
				if not is_ore(w, c):
					ore.erase(c)
				elif not ore.has(c) and bare(w, c):
					ore[c] = true


## Whether a side of cell `c` lies open.
static func bare(w, c: Vector3i) -> bool:
	return SIDES.any(func(s: Vector3i) -> bool: return not Mat.is_solid(w.get_cell(c.x + s.x, c.y + s.y, c.z + s.z)))


## The ore dug next of what shows, but for the cells of `but`: within VEIN of `vein`, level by level (the level
## `level` first, then the nearest to it, one over it before one under it), the nearest to the body on its level, those
## of `last` after them and what is under the feet at the very end. Null for none.
func next_ore(vein: Vector3i, level: int, but: Dictionary, last: Dictionary) -> Variant:
	var from: Vector3 = game.player.position / CELL
	var best: Variant = null
	var best_way := INF
	for c: Vector3i in ore:
		if but.has(c) or absi(c.x - vein.x) > VEIN or absi(c.z - vein.z) > VEIN:
			continue
		var side := Vector2(c.x + 0.5 - from.x, c.z + 0.5 - from.z).length()
		var way := side + LEVEL_ROUND * (2 * absi(c.y - level) - int(c.y > level))
		if last.has(c):
			way += LEVEL_ROUND * 0.4
		if side < UNDER_FEET and c.y < from.y:
			way += LEVEL_ROUND * 0.5
		if way < best_way:
			best_way = way
			best = c
	return best


## The nearest ore of all that shows, but for the cells of `but`: the next vein. Null for none.
func nearest_ore(but: Dictionary) -> Variant:
	var from: Vector3 = game.player.position / CELL
	var best: Variant = null
	var best_way := INF
	for c: Vector3i in ore:
		var way := way_to(from, Vector3(c))
		if way < best_way and not but.has(c):
			best_way = way
			best = c
	return best


# --- The way out of a pit -----------------------------------------------------------------


## The nearest place as high as level `top`, or else the highest there is, that a body standing in cell `feet` could walk to
## with the cells `gone` dug out: up a cell a step, as it jumps. With `site`, a place past those columns, whatever its
## level, looked for toward `aim` first (a pit's floor is wide, and the way out of it is most often where it was).
static func climbs_to(w, feet: Vector3i, top: int, gone: Array, site := Rect2i(), aim := Vector3i.ZERO) -> Vector3i:
	var stands := floor_under(w, feet.x, feet.y, feet.z, gone)
	# (On a slope the body stands within the cell of the ground: over it then.)
	var best := Vector3i(feet.x, stands if stands >= 0 else floor_under(w, feet.x, feet.y + 1, feet.z, gone), feet.z)
	var known := {best: true}
	var next: Array[Vector3i] = [best]
	while not next.is_empty() and best.y < top and known.size() < PIT_MOST:
		var first := 0
		if site.has_area():
			for i in range(1, next.size()):
				if (next[i] - aim).length_squared() < (next[first] - aim).length_squared():
					first = i
		var at := next[first]
		next.remove_at(first)
		if site.has_area() and not site.has_point(Vector2i(at.x, at.z)):
			return at
		for s in range(1, 5):
			var c := at + SIDES[s]
			var y := floor_under(w, c.x, at.y + 1, c.z, gone)
			if y > at.y and not _open(w, at + Vector3i(0, 2, 0), gone):
				# (No room over the head to jump up there, though there may be to walk under it.)
				y = floor_under(w, c.x, at.y, c.z, gone)
			var to := Vector3i(c.x, y, c.z)
			if y < 0 or known.has(to):
				continue
			known[to] = true
			next.append(to)
			if y > best.y:
				best = to
	return best


## The level a body stands at in column x, z, let down from level `y`; -1 where it has no room there.
static func floor_under(w, x: int, y: int, z: int, gone: Array) -> int:
	if not _open(w, Vector3i(x, y, z), gone):
		return -1
	while y > 0 and _open(w, Vector3i(x, y - 1, z), gone):
		y -= 1
	return y if _open(w, Vector3i(x, y + 1, z), gone) else -1


static func _open(w, c: Vector3i, gone: Array) -> bool:
	return gone.has(c) or not Mat.is_solid(w.get_cell(c.x, c.y, c.z))
