extends RefCounted
## A meteorite comes down in the taiga (decision 239, backlog 2х item 8): what it does to the land where it strikes. A bowl
## is struck into the ground, the earth thrown out stands round it as a rim and lies in rays over the grass, the middle is
## burnt black, the wood round it falls outwards, every tree away from the strike (as in the taiga of 1908), and on the
## bottom lies what came down, still hot. It goes outwards from the middle ring by ring (step), so one who looks on sees the
## wood go down in a wave, and no tick does much. Only the server knows of it; the clients are told of the cells.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Felling := preload("res://src/shared/game/felling.gd")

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
## How uneven its edge is (cells).
const RAGGED := 0.9
## The ground burnt black reaches so far from the middle, the half-burnt so far.
const BLACK := 4.2
const BROWN := 6.4
## The rays of earth thrown over the grass: how far past the crest the longest goes (cells).
const RAYS := 8.0
## The trees nearer than CLEARED are gone, all nearer than DOWN lie, and ever fewer as far as SPARED.
const CLEARED := CREST + 1.5
const DOWN := 34.0
const SPARED := 46.0
## How fast it goes outwards from the middle (cells a second).
const WAVE := 34.0
## The cells of the stone that lies on the bottom, from the middle of it (its floor at 0): a heap, for each cell shows as a
## lump wider than itself.
const STONE: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 0)]

var world
var actions
var clock
## The strike that goes outwards: {c: the middle column, level: the land's there, seed, from: how far it has come}; {} for none.
var strike := {}
## The columns and the trees of the strike not reached yet, the nearest last: [how far, column, new top, material] and
## [how far, column].
var _columns: Array = []
var _trees: Array = []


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


## It strikes in column `c`: works out what becomes of each column and tree round it, for step to do.
func fall(c: Vector2i, seed_value: int) -> void:
	var level := land_level(c)
	strike = {"c": c, "level": level, "seed": seed_value, "from": 0.0}
	var burnt := Mat.index("resources:scorched")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s := rng.randf() * TAU
	var tops := {}
	var stuff := {}
	var grounds := {}
	var reach := ceili(CREST + RAYS) + 2
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var col := c + Vector2i(dx, dz)
			var g: int = actions._ground_top(col.x, col.y)
			if g == actions.NO_GROUND:
				continue
			grounds[col] = g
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
				m = Mat.DIRT if rng.randf() < 0.75 else burnt
			if m < 0 and top == g:
				continue
			tops[col] = top
			stuff[col] = m if m >= 0 else Mat.DIRT
	_ease(tops, grounds)
	_columns = []
	for col: Vector2i in tops:
		_columns.append([Vector2(col - c).length(), col, tops[col], stuff[col]])
	_trees = []
	var far := ceili(SPARED)
	for z in range((c.y - far) >> WorldData.SHIFT, ((c.y + far) >> WorldData.SHIFT) + 1):
		for x in range((c.x - far) >> WorldData.SHIFT, ((c.x + far) >> WorldData.SHIFT) + 1):
			for col: Vector2i in world.tree_chunks.get(Vector2i(x, z), {}):
				var d := Vector2(col - c).length()
				if d < DOWN or d < SPARED and rng.randf() < (SPARED - d) / (SPARED - DOWN):
					_trees.append([d, col])
	var nearest_last := func(a: Array, b: Array) -> bool: return a[0] > b[0]
	_columns.sort_custom(nearest_last)
	_trees.sort_custom(nearest_last)


## The crater's sides are walked down everywhere: no step between neighbours over a level, and no ridge a single cell wide,
## which would stand as a block (WorldData.slope_mask); the higher one is lowered.
func _ease(tops: Dictionary, grounds: Dictionary) -> void:
	for i in 8:
		var moved := false
		for col: Vector2i in tops:
			var top: int = tops[col]
			for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var a: int = tops.get(col + way, grounds.get(col + way, top))
				var b: int = tops.get(col - way, grounds.get(col - way, top))
				top = mini(top, mini(a, b) + 1)
				if a < top and b < top:
					top -= 1
			if top < tops[col]:
				tops[col] = top
				moved = true
		if not moved:
			return


## Goes on outwards for `seconds`; nothing without a strike.
func step(seconds: float) -> void:
	if strike.is_empty():
		return
	strike.from += seconds * WAVE
	# The trees first: one whose ground is dug away under it stands no more (Growth.standing_look).
	_fell(strike.from + 2.0)
	_dig(strike.from)
	if not strike.has("stone") and strike.from > BOTTOM + 2.0:
		strike.stone = _lay_stone()
	if _columns.is_empty() and _trees.is_empty():
		strike = {}


## Lays what came down on the crater's bottom, hot; the cells it took.
func _lay_stone() -> Array[Vector3i]:
	var hot: int = Mat.BY_ROLE.get("meteorite_hot", -1)
	var cells: Array[Vector3i] = []
	var floor_y: int = actions._ground_top(strike.c.x, strike.c.y) + 1
	if hot < 0 or floor_y <= 0:
		return cells
	for off in STONE:
		var cell := Vector3i(strike.c.x, floor_y, strike.c.y) + off
		if world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR:
			world.set_cell(cell.x, cell.y, cell.z, hot)
			world.set_natural(cell.x, cell.y, cell.z, true)
			cells.append(cell)
	world.refresh_shapes()
	actions.cells_set.emit(cells)
	for cell in cells:
		actions._changed(cell)
	return cells


## The columns within `reach` cells take the crater's shape.
func _dig(reach: float) -> void:
	var keys := {}
	var cells: Array[Vector3i] = []
	while not _columns.is_empty() and _columns[-1][0] <= reach:
		var e: Array = _columns.pop_back()
		var col: Vector2i = e[1]
		var top: int = e[2]
		var g: int = actions._ground_top(col.x, col.y)
		if g == actions.NO_GROUND:
			continue
		for y in range(mini(top, g), maxi(top, g) + 1):
			# Earth under the new top, air over it: the grass that was covered is earth too.
			var m: int = e[3] if y == top else (Mat.DIRT if y < top else Mat.AIR)
			world.set_cell(col.x, y, col.y, m)
			if m != Mat.AIR:
				world.set_natural(col.x, y, col.y, true)
			cells.append(Vector3i(col.x, y, col.y))
		actions.bushes_lose_ground(world, Vector3i(col.x, top, col.y))
		actions.bushes_lose_ground(world, Vector3i(col.x, g, col.y))
		world.set_wear(col, null)
		if Mat.IDS[e[3]] == "resources:scorched":
			world.set_scorch(col, [clock.now(), "core:grass"])
		keys[WorldData.chunk_key(col.x, col.y)] = true
	if cells.is_empty():
		return
	world.refresh_shapes()
	actions.cells_set.emit(cells)
	for key: Vector2i in keys:
		actions.looks_changed.emit(key)


## The trees within `reach` cells go down, each away from the middle; the nearest are gone.
func _fell(reach: float) -> void:
	while not _trees.is_empty() and _trees[-1][0] <= reach:
		var e: Array = _trees.pop_back()
		var col: Vector2i = e[1]
		var foot := []
		if Growth.standing_look(world, col, foot) < 0:
			continue
		if e[0] >= CLEARED:
			var away := Vector2(col - strike.c).normalized()
			actions.blow_down(col, away.rotated(0.22 * ragged(float(col.x) * 1.7 + float(col.y) * 2.9, 0.0)))
			continue
		var before := {}
		for key in world.drops:
			before[key] = world.drops[key].size()
		actions._fallen(Felling.clear(world, Vector3i(col.x, foot[0], col.y)), before)
