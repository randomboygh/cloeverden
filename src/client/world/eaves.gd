extends RefCounted
## The columns under an edge of a roof (or of an overhanging rock) that the open air outside reaches, for the ground
## fog: the roof map holds the roof's top there, so the fog, lying on the tops, left the ground, the walls and the
## grass under the eaves clear in a strip (thread «Убрать полосу без тумана у крыш»). Each such column has a code in
## the roof map's a (RoofMap.fill_chunk, touch; fog_at in common.gdshaderinc): how far under the top the ground
## lies, and how many cells in from the open sky it is, the fog thinning out by REACH. Walls, windows and shut doors
## keep it out of rooms; through an open door it comes in a little way.

const WorldData := preload("res://src/shared/world/world_data.gd")

## The first code: those under it are a shore's slope (RoofMap.deep_code, at most 81), those over the last are water's.
const FIRST := 82
## How many cells in under a roof the fog reaches (the columns in the first one get all of it).
const REACH := 3
## How far under the roof's top the ground may lie, in cells. FIRST + DEEPEST * REACH stays under 127, half of WATER.
const DEEPEST := 15
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The code of a column `depth` cells under its top and `far` cells in from the open sky (1..REACH).
static func code(depth: int, far: int) -> int:
	return FIRST + (depth - 1) * REACH + far - 1


## Whether the roof map's a byte `a` is such a code.
static func is_code(a: int) -> bool:
	return a >= FIRST and a < FIRST + DEEPEST * REACH


## The open cells `open` of a column (bits, air and leaves; `all` those of a whole column) with something over them, no
## deeper than the codes hold: 0 for a column with no room under its top.
static func room(open: int, all: int) -> int:
	var solid := ~open & all
	if solid & (solid + 1) == 0:
		return 0
	var top: int = WorldData.top_level(solid)
	return open & ((1 << top) - 1) & ~((1 << maxi(top + 1 - DEEPEST, 0)) - 1)


## Whether the outside may come into any column of chunk `key` of `w`, whose rooms are `rooms` (room, a number a
## column) and whose solid cells `solid`: some room reaches over the top of a column beside it. (Quick: most rooms under a
## chunk's land are caves.)
static func open_aside(w, key: Vector2i, rooms: PackedInt64Array, solid: PackedInt64Array) -> bool:
	var n: int = w.CHUNK
	for col in rooms.size():
		var r := rooms[col]
		if r == 0:
			continue
		var x := col % n
		var z := col / n
		if x > 0 and r > solid[col - 1] or x < n - 1 and r > solid[col + 1] \
				or z > 0 and r > solid[col - n] or z < n - 1 and r > solid[col + n]:
			return true
		if x == 0 or z == 0 or x == n - 1 or z == n - 1:
			var at := key * n + Vector2i(x, z)
			for side in SIDES:
				if r > _solid(w, at + side):
					return true
	return false


## The solid cells of column `at`; one of a chunk not there yet lets nothing in.
static func _solid(w, at: Vector2i) -> int:
	if not w.has_chunk(WorldData.chunk_key(at.x, at.y)):
		return w.all_bits
	return ~(w.air_col(at.x, at.y) | w.leaf_col(at.x, at.y)) & w.all_bits


## The codes of the columns of `area` of world `w`: Vector2i(x, z) -> code, 0 for a column with a room the outside does
## not reach; columns with no room under their top are left out. `shut` tells whether a window or a shut door stands
## in a cell.
static func codes(w, area: Rect2i, shut: Callable) -> Dictionary:
	var out := {}
	# The columns with a room, a little round the area too (the air may come in through those): their open cells, top
	# and room.
	var rooms := {}
	var wide := area.grow(REACH - 1)
	for z in range(wide.position.y, wide.end.y):
		for x in range(wide.position.x, wide.end.x):
			var open: int = w.air_col(x, z) | w.leaf_col(x, z)
			var r := room(open, w.all_bits)
			if r != 0:
				var at := Vector2i(x, z)
				rooms[at] = PackedInt64Array([open, w.top_level(~open & w.all_bits), r])
				if area.has_point(at):
					out[at] = 0
	if out.is_empty():
		return out
	# From the open sky in, a cell a round: the level one stands at in each column reached.
	var stands := {}
	var edge: Array[Vector2i] = []
	for at: Vector2i in rooms:
		for side in SIDES:
			var solid := _solid(w, at + side)
			if rooms[at][2] <= solid:
				continue
			var stand := _step_in(rooms[at], w.top_level(solid) + 1, w.all_bits)
			if stand > 0:
				stands[at] = stand
				edge.append(at)
				break
	for far in range(1, REACH + 1):
		var next: Array[Vector2i] = []
		for at in edge:
			var stand: int = stands[at]
			# (The outer face of a window or a door has the fog of the column before it, its inner one none.)
			if shut.is_valid() and shut.call(Vector3i(at.x, stand, at.y)):
				continue
			if out.has(at):
				out[at] = code(rooms[at][1] + 1 - stand, far)
			if far == REACH:
				continue
			for side in SIDES:
				var by := at + side
				if stands.has(by) or not rooms.has(by):
					continue
				var on := _step_in(rooms[by], stand, rooms[at][0])
				if on > 0:
					stands[by] = on
					next.append(by)
		edge = next
	return out


## The level one stands at in the column `under` (its open cells, its top), coming from level `from` of a column
## beside whose open cells are `open`; 0 where there is no way in or it lies too deep.
static func _step_in(under: PackedInt64Array, from: int, open: int) -> int:
	if from < 1 or under[1] <= from:
		return 0
	for stand: int in [from, from - 1, from + 1]:
		var pass_bit := 1 << maxi(from, stand)
		if stand >= 1 and under[0] & (1 << stand) != 0 and under[0] & (1 << (stand - 1)) == 0 \
				and under[0] & pass_bit != 0 and open & pass_bit != 0 and stand < under[1]:
			return stand if under[1] + 1 - stand <= DEEPEST else 0
	return 0
