extends RefCounted
## What a stone fallen from the sky does to the land where it strikes (Meteorites, decision 239, backlog 2х item 8). A bowl
## is struck into the ground, the earth thrown out stands round it as a rim and lies in rays over the grass, the middle is
## burnt black, the wood round it falls outwards, every tree away from the strike (as in the taiga of 1908), and on the
## bottom lies what came down. Struck before somebody's eyes (strike, step) it goes outwards from the middle ring by ring, so
## one sees the wood go down in a wave; struck where nobody was (lay), the land is changed bit by bit as it is made, before
## anybody comes in sight of it. No tick does much. Broken off halfway (the world was closed) it is gone on with by laying it
## from the start: what is done already stays as it is. Only the server knows of it; the clients are told of the cells.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const Body := preload("res://src/shared/game/player/body.gd")

const CELL := WorldData.CELL
## The bowl (cells from its middle): its flat bottom, where it climbs to the crest of the rim, how deep it is under the land
## round it and how high the crest stands over it (levels). No step of its sides is over a level: one walks in and out.
const BOTTOM := 2.6
const CREST := 10.0
const DEEP := 4.6
const RISE := 1.5
## Out of the crest the rim falls by so many levels a cell, and a hill beside the bowl is cut back by so many.
const FALLS := 0.75
const CUT := 0.9
## The earth thrown out lies at most so many levels over the land it came down on: it fills no hollow beside the bowl, so
## nobody who stands in one is buried (a body gets up onto ground two cells over its feet, Body._up_onto).
const PILES := 2
## How uneven its edge is (cells).
const RAGGED := 0.9
## The ground burnt black reaches so far from the middle, the half-burnt so far.
const BLACK := 4.2
const BROWN := 6.4
## The rays of earth thrown over the grass: how far past the crest the longest goes (cells).
const RAYS := 8.0
## How far the ground is changed (cells).
const DIGS := int(CREST + RAYS) + 2
## The trees nearer than CLEARED are gone, all nearer than DOWN lie, and ever fewer as far as SPARED.
const CLEARED := CREST + 1.5
const DOWN := 34.0
const SPARED := 46.0
## So far round a tree that went down and round the ground dug the land is drawn again (cells).
const OVERHANG := Growth.TREE_REACH + 2.0
const EDGE := 3.0
## The ground is dug a square of so many cells a side at a time (1 << SQUARE): the shapes of all the ground within the bounds of what
## was dug are worked out anew (WorldData.refresh_shapes), and a ring round the middle would bound the whole crater.
const SQUARE := 3
const TOLD_A_TICK := 2
## How fast it goes outwards from the middle where it is seen (cells a second), and how many microseconds a tick it takes at
## the most (the wave falls behind then), and laid out of sight.
const WAVE := 34.0
const WAVE_US := 9000
const LAY_US := 3500
## The cells of the stone that lies on the bottom, from the middle of it (its floor at 0): a heap, for each cell shows as a
## lump wider than itself.
const STONE: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 0)]
## How many times the sides are gone over so that they can be walked (_ease).
const EASED := 8

var world
var actions
var clock
## The strike worked at: {at: the middle column, seed, level: the land's there, stone: the role of the material of what fell,
## wood: the chunks whose trees lie (key -> true), dug: whether the ground is done, cells: those of the stone}, a record of
## Meteorites.falls, which is saved; {} for none.
var fall := {}
## How far the wave has come (cells), below 0 for one laid out of sight or not struck yet.
var _from := -1.0
## The shape as it is worked out: how many of its rows and then of its goings over (_ease) are done; column -> its new top,
## its material, and the tops of the columns round it.
var _shaped := 0
var _tops := {}
var _stuff := {}
var _grounds := {}
## The squares of ground not dug yet, the nearest last: [how far the farthest of their columns is, columns] each, and the trees not
## reached yet: [how far, column] each. Null before they are looked for.
var _squares: Variant = null
var _trees: Variant = null
## The chunks round it, the nearest last: [how far the last tree stands whose crown may reach over it, chunk] each, and those near
## a tree that went down: the land of one is drawn again once, when the wave is past it. Then it waits its turn in `_told`:
## TOLD_A_TICK of them are told of a tick, for one of them is a whole chunk's work.
var _land := []
var _touched := {}
var _told: Array[Vector2i] = []
## The chunk whose trees go down (laid out of sight).
var _key := Vector2i.ZERO


func _init(w, a, c) -> void:
	world = w
	actions = a
	clock = c


## A wave round the circle for the unevenness of the edges, -1..1: `a` the way from the middle, `s` which one.
static func ragged(a: float, s: float) -> float:
	return sin(a * 3.0 + s) * 0.45 + sin(a * 5.0 + s * 2.3) * 0.33 + sin(a * 9.0 + s * 4.1) * 0.22


## How high the ground stands `d` cells from the middle over the land round it (levels), up to the crest and out of it.
static func profile(d: float, rise := RISE) -> float:
	if d <= BOTTOM:
		return -DEEP
	if d <= CREST:
		# A line that eases out at both ends: steepest halfway, never over a level a cell.
		var k := (d - BOTTOM) / (CREST - BOTTOM)
		return lerpf(-DEEP, rise, lerpf(k, smoothstep(0.0, 1.0, k), 0.35))
	return rise - (d - CREST) * FALLS


## The chunks some of the columns within `reach` cells of column `at` lie in.
static func chunks_round(at: Vector2i, reach: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := ceili(reach)
	for z in range((at.y - r) >> WorldData.SHIFT, ((at.y + r) >> WorldData.SHIFT) + 1):
		for x in range((at.x - r) >> WorldData.SHIFT, ((at.x + r) >> WorldData.SHIFT) + 1):
			out.append(Vector2i(x, z))
	return out


## The chunks round it as [how far from the middle their farthest corner is, chunk], of those some of which is within `reach`
## cells of it, the nearest last.
func _chunks_by_distance(reach: float) -> Array:
	var out := []
	var at := Vector2(fall.at)
	for key in chunks_round(fall.at, reach):
		var low := Vector2(key * WorldData.CHUNK)
		var high := low + Vector2.ONE * WorldData.CHUNK
		if (at.clamp(low, high) - at).length() < reach:
			out.append([(at - low).abs().max((high - at).abs()).length(), key])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


## Whether chunk `key` is there and done by the generator (its later stages write nothing over what is changed).
func made(key: Vector2i) -> bool:
	var c = world.chunks.get(key)
	return c != null and c.final


## The level of the land round column `c`: the middle one of the ground's tops in `reach` cells; NO_GROUND without any.
func land_level(c: Vector2i, reach := 12) -> int:
	var tops := PackedInt32Array()
	for dz in range(-reach, reach + 1, 2):
		for dx in range(-reach, reach + 1, 2):
			var y: int = actions._ground_top(c.x + dx, c.y + dz)
			if y != actions.NO_GROUND:
				tops.append(y)
	if tops.is_empty():
		return actions.NO_GROUND
	tops.sort()
	return tops[tops.size() / 2]


## Takes up the strike `f` (a record as `fall`); its `level` is found the first time.
func begin(f: Dictionary) -> void:
	fall = f
	_from = -1.0
	_shaped = 0
	_tops = {}
	_stuff = {}
	_grounds = {}
	_squares = null
	_trees = null
	_land = []
	_touched = {}


## Lets go of the strike worked at.
func leave() -> void:
	fall = {}
	_from = -1.0


## Works out what becomes of the ground, a row a call and then a going over of it a call; false once all of it is.
func shape() -> bool:
	if fall.is_empty() or _shaped >= 2 * DIGS + 1 + EASED:
		return false
	if not fall.has("level"):
		fall.level = land_level(fall.at)
	if _shaped <= 2 * DIGS:
		_shape_row(_shaped - DIGS)
	elif not _ease():
		_shaped = 2 * DIGS + EASED
	_shaped += 1
	return _shaped < 2 * DIGS + 1 + EASED


## A number 0..1 of its own for column `col` of this strike, another for each `salt`.
func _chance(col: Vector2i, salt: int) -> float:
	return float(posmod(hash([fall.seed, col.x, col.y, salt]), 1009)) / 1009.0


## Works out the row `dz` cells south of the middle.
func _shape_row(dz: int) -> void:
	var c: Vector2i = fall.at
	var level: int = fall.level
	var burnt: int = Mat.scorch_to[Mat.GRASS] if Mat.scorch_to[Mat.GRASS] >= 0 else Mat.DIRT
	var s := _chance(c, 0) * TAU
	for dx in range(-DIGS, DIGS + 1):
		var col := c + Vector2i(dx, dz)
		var g: int = actions._ground_top(col.x, col.y)
		if g == actions.NO_GROUND:
			continue
		_grounds[col] = g
		var a := atan2(dz, dx)
		var out := Vector2(dx, dz).length()
		var d := out + ragged(a, s) * RAGGED * clampf(out / CREST, 0.0, 1.0)
		# The rim is higher here and lower there; past the crest it falls and a hill beside it is cut back.
		var rise := RISE + 0.55 * ragged(a * 2.0, s + 1.0)
		var top := g
		var h := float(level) + profile(d, rise)
		if d <= CREST:
			top = roundi(h) if g <= level + 1 or h < g else g
		else:
			top = maxi(mini(g, roundi(float(level) + rise + (d - CREST) * CUT)), roundi(h))
		top = mini(top, g + PILES)
		var m := -1
		var burn := out + ragged(a, s + 3.0) * 1.1
		var ray := 0.5 + 0.5 * (sin(a * 7.0 + s) * 0.6 + sin(a * 12.0 + s * 3.0) * 0.4)
		if burn < BLACK:
			m = burnt
		elif burn < BROWN:
			# Tongues of the burn up the sides.
			m = burnt if ragged(a * 2.0, s + 5.0) > (burn - BLACK) / (BROWN - BLACK) * 1.6 - 0.7 else Mat.DIRT
		elif d < CREST + 1.6:
			m = Mat.DIRT
		elif d < CREST + 1.6 + RAYS * ray * ray * ray:
			m = Mat.DIRT if _chance(col, 1) < 0.75 else burnt
		if m < 0 and top == g:
			continue
		_tops[col] = top
		_stuff[col] = m if m >= 0 else Mat.DIRT


## Goes over the crater's sides once so that they are walked down everywhere: no step between neighbours over a level, and no
## ridge a single cell wide, which would stand as a block (WorldData.slope_mask); the higher one is lowered. False when
## nothing had to be.
func _ease() -> bool:
	var moved := false
	for col: Vector2i in _tops:
		var top: int = _tops[col]
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var a: int = _tops.get(col + way, _grounds.get(col + way, top))
			var b: int = _tops.get(col - way, _grounds.get(col - way, top))
			top = mini(top, mini(a, b) + 1)
			if a < top and b < top:
				top -= 1
		if top < _tops[col]:
			_tops[col] = top
			moved = true
	return moved


## The strike begun with comes down now, before somebody's eyes: step goes on with it.
func strike() -> void:
	while shape():
		pass
	_from = 0.0
	_squares = _in_squares()
	var cols := []
	for key in chunks_round(fall.at, SPARED):
		for col: Vector2i in world.tree_chunks.get(key, {}):
			if _goes_down(col):
				cols.append(col)
	_trees = _by_distance(cols)
	_land = _chunks_by_distance(SPARED + OVERHANG)


## Whether the tree of column `col` goes down.
func _goes_down(col: Vector2i) -> bool:
	var d := Vector2(col - fall.at).length()
	return d < DOWN or d < SPARED and _chance(col, 2) < (SPARED - d) / (SPARED - DOWN)


## Columns `cols` as [how far from the middle, column], the nearest last.
func _by_distance(cols: Array) -> Array:
	var out := cols.map(func(col: Vector2i) -> Array: return [Vector2(col - fall.at).length(), col])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


## The columns the crater's shape changes, square by square (_squares).
func _in_squares() -> Array:
	var found := {}
	for col: Vector2i in _tops:
		var key := Vector2i(col.x >> SQUARE, col.y >> SQUARE)
		if not found.has(key):
			found[key] = [0.0, []]
		var s: Array = found[key]
		s[0] = maxf(s[0], Vector2(col - fall.at).length())
		s[1].append(col)
	var out := found.values()
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


## Whether it strikes before somebody's eyes and is not over yet.
func striking() -> bool:
	return _from >= 0.0


## The wave goes on outwards for `seconds`, and the land behind it is drawn again.
func step(seconds: float) -> void:
	for i in mini(TOLD_A_TICK, _told.size()):
		var key: Vector2i = _told.pop_front()
		actions.chunk_changed.emit(key)
		if world.drops.has(key):
			# What lay on the ground lies on the crater's side now.
			actions.drops_changed.emit(key)
	if _from < 0.0:
		return
	var till := Time.get_ticks_usec() + WAVE_US
	_from += seconds * WAVE
	while Time.get_ticks_usec() < till:
		# A tree whose ground is dug away under it stands no more (Growth.standing_look): it goes down before.
		if not _squares.is_empty() and _squares[-1][0] <= (minf(_from, _trees[-1][0] - 2.0) if not _trees.is_empty() else _from):
			_dig(_squares.pop_back()[1])
			if _squares.is_empty():
				_lay_stone()
		elif not _trees.is_empty() and _trees[-1][0] <= _from + 2.0:
			_fell(_trees.pop_back()[1])
		else:
			break
	# The land of the chunks no standing tree is near any more.
	var standing: float = _trees[-1][0] - OVERHANG if not _trees.is_empty() else INF
	while not _land.is_empty() and _land[-1][0] < standing:
		_tell(_land.pop_back()[1])
	if _squares.is_empty() and _trees.is_empty():
		fall.dug = true
		for key in chunks_round(fall.at, SPARED):
			fall.wood[key] = true
		_from = -1.0
	# Whoever stood on the ground dug away comes down unhurt.
	for who in actions.people:
		if Vector2(who.position.x / CELL - fall.at.x, who.position.z / CELL - fall.at.y).length() < SPARED:
			who.forget_fall()


## Lays a bit of a strike nobody saw, where its land is made: the wood of a chunk of those nearest the points `around`
## (cells) first, then the ground, the stone last. True once all of it lies.
func lay(around: Array) -> bool:
	if fall.is_empty() or striking():
		return false
	var till := Time.get_ticks_usec() + LAY_US
	while Time.get_ticks_usec() < till:
		if _trees != null and not _trees.is_empty():
			_fell(_trees.pop_back()[1])
			if _trees.is_empty():
				_trees = null
				fall.wood[_key] = true
				for key: Vector2i in _touched.keys():
					_tell(key)
			continue
		if not fall.dug and _wood_lies(DIGS):
			if shape():
				continue
			if _squares == null:
				_squares = _in_squares()
			if not _squares.is_empty():
				_dig(_squares.pop_back()[1])
				continue
			_lay_stone()
			fall.dug = true
			continue
		var next: Variant = _next_wood(around)
		if next == null:
			return fall.dug and _wood_lies(SPARED)
		_key = next
		var cols: Array = world.tree_chunks.get(_key, {}).keys().filter(_goes_down)
		if cols.is_empty():
			fall.wood[_key] = true
		else:
			_trees = _by_distance(cols)
	return false


## Whether the trees of every chunk within `reach` cells lie.
func _wood_lies(reach: float) -> bool:
	return chunks_round(fall.at, reach).all(func(key: Vector2i) -> bool: return fall.wood.has(key))


## The chunk nearest one of the points `around` whose land is made and whose trees stand, null for none.
func _next_wood(around: Array) -> Variant:
	var best: Variant = null
	var best_d := INF
	for key in chunks_round(fall.at, SPARED):
		if fall.wood.has(key) or not made(key):
			continue
		var mid := (Vector2(key) + Vector2(0.5, 0.5)) * WorldData.CHUNK
		for p: Vector2 in around:
			if p.distance_squared_to(mid) < best_d:
				best_d = p.distance_squared_to(mid)
				best = key
	return best


## Lays what came down on the crater's bottom.
func _lay_stone() -> void:
	var m: int = Mat.BY_ROLE.get(fall.stone, -1)
	var cells: Array[Vector3i] = []
	var at: Vector2i = fall.at
	var floor_y: int = actions._ground_top(at.x, at.y) + 1
	fall.cells = cells
	if m < 0 or floor_y <= 0:
		return
	for off in STONE:
		var cell := Vector3i(at.x, floor_y, at.y) + off
		if world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR and not actions.people.any(func(who) -> bool: return Body.overlaps(who.position, cell)):
			cells.append(cell)
	actions.lay_natural(cells, m)


## The columns `cols` take the crater's shape; with the last of all the land is drawn again.
func _dig(cols: Array) -> void:
	var cells: Array[Vector3i] = []
	var burnt: int = Mat.scorch_to[Mat.GRASS]
	for col: Vector2i in cols:
		var top: int = _tops[col]
		var g: int = actions._ground_top(col.x, col.y)
		if g == actions.NO_GROUND:
			continue
		var m: int = _stuff[col]
		for y in range(mini(top, g), maxi(top, g) + 1):
			# Earth under the new top, air over it: the grass that was covered is earth too.
			var to: int = m if y == top else (Mat.DIRT if y < top else Mat.AIR)
			world.set_cell(col.x, y, col.y, to)
			if to != Mat.AIR:
				world.set_natural(col.x, y, col.y, true)
			cells.append(Vector3i(col.x, y, col.y))
		actions.bushes_lose_ground(world, Vector3i(col.x, top, col.y))
		actions.bushes_lose_ground(world, Vector3i(col.x, g, col.y))
		world.set_wear(col, null)
		if m == burnt:
			world.set_scorch(col, [clock.now(), Mat.IDS[Mat.GRASS]])
	if not cells.is_empty():
		world.refresh_shapes()
		actions.cells_set.emit(cells)
	if _squares.is_empty():
		var land := _chunks_by_distance(DIGS + EDGE)
		while not land.is_empty():
			_touched[land[-1][1]] = true
			_tell(land.pop_back()[1])


## The land of chunk `key` is drawn again in its turn, if a tree went down near it.
func _tell(key: Vector2i) -> void:
	if _touched.erase(key) and not _told.has(key):
		_told.append(key)


## The tree of column `col` goes down away from the middle; one near it is gone.
func _fell(col: Vector2i) -> void:
	var foot := []
	if Growth.standing_look(world, col, foot) < 0:
		return
	for key in chunks_round(col, OVERHANG):
		_touched[key] = true
	if Vector2(col - fall.at).length() >= CLEARED:
		var away := Vector2(col - fall.at).normalized()
		actions.blow_down(col, away.rotated(0.22 * ragged(float(col.x) * 1.7 + float(col.y) * 2.9, 0.0)), false)
		return
	actions.cells_set.emit(Felling.clear(world, Vector3i(col.x, foot[0], col.y)))
