extends "res://src/shared/world/world_cells.gd"
## The world with the shapes of its natural ground: slopes and diagonal corners worked
## out from the cells around (`update_shapes`, a column at a time, after edits), the
## curved surface of a slope (`surface_patch`, `ground_height`), the cut and filled
## corners a body walks around, and what a body meets in a cell (`blocks_body`,
## `blocks_part`, `ground_part`). The cells themselves are kept by world_cells.gd.

const TreeLooks := preload("res://src/shared/content/tree_looks.gd")


## Surfaces of sloping tops looked at lately (see surface_patch), by chunk key, then by
## cell: {Vector2i: {Vector3i: PackedFloat32Array}}. A change of shapes drops only the
## chunks round it (_drop_patches): emptied whole at every change, the patches went with
## each chunk made while walking (some 0.7 a frame), and an animal or body on a slope
## worked theirs out again, ~0.1 ms a time on a PC (2.5 ms on a phone; the phone lag
## queue, 2026-12-11).
var _patches := {}
## How many patches _patches holds (emptied whole past PATCHES_MOST).
var _patch_count := 0
const PATCHES_MOST := 4096
## The traveller's chests buried where a piece of a map marks them (Treasure): column ->
## the chest's item, and those players buried (OwnTreasure): column -> {"item", "by", "held", "q", "text", "day"};
## dug up by whoever digs there first; saved with the world ("buried" of world.json).
var buried := {}
## The bottles players sent by sea, still sailing (SeaPost): [{"item", "text", "by", "due", "home"}...]; saved
## with the world ("sea_post" of world.json).
var sea_post := []
## The sky lanterns with a note on their way, or come down where the land is not made yet (SkyLanterns): [{"item", "text",
## "by", "x", "z", "due", "until"}...]; saved with the world ("sky_post" of world.json).
var sky_post := []
## Corner bits of a slope mask: which corners of the cell's top are at full height.
## North is -z. FULL is a whole cube.
const NW := 1
const NE := 2
const SE := 4
const SW := 8
const FULL := 15
## Horizontal neighbours N, S, W, E.
const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
## Way from a cell to its corners NW, NE, SE, SW (corner k is bit 1 << k of a mask).
const CORNER_DIRS := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
## The eight columns round one: beside it, then across its corners.
const AROUND: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
## The same columns (x and y the way to each), z the low corners (bits) of a cell's slope that meet each.
const LOW_AROUND: Array[Vector3i] = [Vector3i(0, -1, NW | NE), Vector3i(0, 1, SW | SE), Vector3i(-1, 0, NW | SW),
	Vector3i(1, 0, NE | SE), Vector3i(-1, -1, NW), Vector3i(1, -1, NE), Vector3i(1, 1, SE), Vector3i(-1, 1, SW)]


## A copy of chunk `key` and the chunks round it with what their meshes and plants are built
## from (ChunkMesher.step, Foliage.step): the cells, shapes and column masks, the trees, the
## built forms, the turf, beds, cracks and build days, and the biomes of a ring more (far_biome). Nothing
## in it is shared with this world, so a worker thread builds from it while the game goes on
## changing this one (ChunkWorkers, optimization row 12a). The arrays are copied when one
## side first writes them, so a copy costs about 0.1 ms.
func snapshot(key: Vector2i):
	refresh_shapes()
	var s = get_script().new(size_y)
	s.sea_level = sea_level
	s.grows = grows
	s.track_edits = false
	s.build_day = build_day
	s.low_grass = low_grass
	s.phenomena = phenomena
	s.water_frozen = water_frozen
	s.ice_spread = ice_spread
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var k := key + Vector2i(dx, dz)
			var c: Chunk = chunks.get(k)
			if c == null:
				continue
			if absi(dx) > 1 or absi(dz) > 1:
				s.far_biome[k] = c.biome.duplicate()
				continue
			var n := Chunk.new()
			n.key = k
			n.cells = c.cells.duplicate()
			n.natural = c.natural.duplicate()
			n.shapes = c.shapes.duplicate()
			n.air = c.air.duplicate()
			n.water = c.water.duplicate()
			n.leaf = c.leaf.duplicate()
			n.logs = c.logs.duplicate()
			n.wild = c.wild.duplicate()
			n.sloped = c.sloped.duplicate()
			n.corner = c.corner.duplicate()
			n.biome = c.biome.duplicate()
			n.frost = c.frost.duplicate()
			s.chunks[k] = n
			if turf.has(k):
				s.turf[k] = turf[k].duplicate()
			if fields.has(k):
				# A bed's record is changed in place as its crop grows.
				s.fields[k] = fields[k].duplicate(true)
			if cracks.has(k):
				s.cracks[k] = cracks[k].duplicate()
			if built.has(k):
				s.built[k] = built[k].duplicate()
			if form_chunks.has(k):
				var built: Dictionary = form_chunks[k]
				s.form_chunks[k] = built.duplicate()
				for cell: Vector3i in built:
					s.forms[cell] = forms[cell]
			if tree_chunks.has(k):
				var here: Dictionary = tree_chunks[k]
				s.tree_chunks[k] = here.duplicate()
				for t: Vector2i in here:
					s.trees[t] = trees[t]
					if tree_pieces.has(t):
						s.tree_pieces[t] = tree_pieces[t]
					if tree_age.has(t):
						s.tree_age[t] = tree_age[t]
	return s


# --- Shapes of natural ground ----------------------------------------------------


## Brings `shapes` up to date after edits. Everything that reads shapes calls it.
func refresh_shapes() -> void:
	if _dirty[0] < _dirty[2]:
		var d := _dirty
		_dirty = PackedInt32Array([0, 0, 0, 0])
		update_shapes(d[0], d[1], d[2], d[3])


## Works out the shapes of the columns x0..x1, z0..z1 (ends exclusive), all levels:
## slopes first, then the cut and filled corners, which look at the slopes beside them.
## The rules are those of slope_mask, corner_cut and corner_fill, applied to whole
## columns of bits at once; only the few cells that may slope are looked at one by one.
func update_shapes(x0: int, z0: int, x1: int, z1: int) -> void:
	update_slopes(x0, z0, x1, z1)
	update_corners(x0, z0, x1, z1)


## Masks of the columns x0..x1, z0..z1 and a ring of one around them, `wl` columns
## wide: air, water, open (air, water or leaves), ground, wild cells, cells with open
## air or water above a lower neighbour, and sloped cells. Where no chunk is kept
## every cell is air, nothing is wild and nothing is low.
func _masks(x0: int, z0: int, x1: int, z1: int) -> Dictionary:
	var wl := x1 - x0 + 2
	var hl := z1 - z0 + 2
	var cols := column_masks(x0 - 1, z0 - 1, x1 + 1, z1 + 1)
	var air: PackedInt64Array = cols.air
	var water: PackedInt64Array = cols.water
	var leaf: PackedInt64Array = cols.leaf
	var logs: PackedInt64Array = cols.logs
	var kept: PackedInt64Array = cols.kept
	var open := PackedInt64Array()
	open.resize(wl * hl)
	var ground := open.duplicate()
	var low := open.duplicate()
	var all := all_bits
	for j in wl * hl:
		var a := air[j]
		var wt := water[j]
		var o := a | wt | leaf[j]
		open[j] = o
		ground[j] = ~(o | logs[j]) & all
		# Leaves count as air: a slope goes on under a bush or a crown down on the ground.
		var al := a | leaf[j]
		low[j] = (al | wt) & ~(al << 1) & kept[j]
	return {"wl": wl, "hl": hl, "air": air, "water": water, "leaf": leaf, "open": open, "ground": ground,
		"wild": cols.wild, "low": low, "sloped": cols.sloped}


## Clears the shapes of the columns x0..x1, z0..z1 (ends exclusive) and works out
## their slopes; update_corners then adds the corners, which look at the slopes
## beside them (all of a region's slopes must be done before its corners).
func update_slopes(x0: int, z0: int, x1: int, z1: int) -> void:
	_drop_patches(x0, z0, x1, z1)
	for z in range(z0, z1):
		var x := x0
		while x < x1:
			var c := chunk_at(x, z)
			var b := mini(x1, (x | MASK) + 1)
			if c != null:
				var shapes := c.shapes
				var sloped := c.sloped
				var corner := c.corner
				var col := ((z & MASK) << SHIFT) | (x & MASK)
				for k in b - x:
					var m := sloped[col] | corner[col]
					while m != 0:
						var bit := m & -m
						m ^= bit
						shapes[(level_of(bit) << LAYER_SHIFT) | col] = 0
					sloped[col] = 0
					corner[col] = 0
					col += 1
			x = b
	var mk := _masks(x0, z0, x1, z1)
	var wl: int = mk.wl
	var hl: int = mk.hl
	var air: PackedInt64Array = mk.air
	var water: PackedInt64Array = mk.water
	var open: PackedInt64Array = mk.open
	var wild: PackedInt64Array = mk.wild
	var low: PackedInt64Array = mk.low
	var leaf: PackedInt64Array = mk.leaf
	var diag := PackedInt32Array([-wl - 1, -wl + 1, wl + 1, wl - 1])
	# Slopes: loose wild ground with air, water or leaves above, so lake and river beds
	# get ramps too, and the ground under a bush or a crown low on a hillside.
	for lz in range(1, hl - 1):
		for lx in range(1, wl - 1):
			var j := lz * wl + lx
			var cand := ~open[j] & (((air[j] | water[j] | leaf[j]) >> 1) | top_bit) & wild[j]
			if cand == 0:
				continue
			var x := x0 - 1 + lx
			var z := z0 - 1 + lz
			var c := chunk_at(x, z)
			var col := ((z & MASK) << SHIFT) | (x & MASK)
			var cells := c.cells
			var natural := c.natural
			var shapes := c.shapes
			var low_n := low[j - wl]
			var low_s := low[j + wl]
			var low_w := low[j - 1]
			var low_e := low[j + 1]
			while cand != 0:
				var bit := cand & -cand
				cand ^= bit
				var y := level_of(bit)
				var i := (y << LAYER_SHIFT) | col
				if natural[i] != WILD or not Mat.can_slope(cells[i]):
					continue
				var lows := (1 if low_n & bit else 0) | (2 if low_s & bit else 0) | (4 if low_w & bit else 0) \
					| (8 if low_e & bit else 0)
				var old := _slope_cell(lows, j, bit, low, diag, x, y, z)
				if old != 0:
					shapes[i] = old
					c.sloped[col] |= bit


static func _surface_ground(m: int) -> bool:
	return m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != Mat.LOG


## The shape byte of a cell as it is now (see Chunk.shapes), without bringing shapes up
## to date.
func shape_now(x: int, y: int, z: int) -> int:
	if y < 0 or y >= size_y:
		return 0
	var c := chunk_at(x, z)
	if c == null:
		return 0
	return c.shapes[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)]


## Grows `seeds` through the cells of `cand` one level at a time, up (dir 1) or down (-1).
static func _spread(cand: int, seeds: int, dir: int) -> int:
	var r := seeds
	while true:
		var n := r | ((r << 1) if dir > 0 else (r >> 1)) & cand
		if n == r:
			return r
		r = n
	return r


func _mark(c: Chunk, col: int, bits: int, value: int) -> void:
	if bits == 0:
		return
	c.corner[col] |= bits
	var shapes := c.shapes
	while bits != 0:
		var bit := bits & -bits
		bits ^= bit
		var i := (level_of(bit) << LAYER_SHIFT) | col
		shapes[i] = shapes[i] | value


## Shape of a cell's top as a mask of corners at full height (NW, NE, SE, SW). Natural
## loose ground with open air above slopes down to each side where the ground is one
## level lower (or water), both corners of that side going down; a corner goes down
## too where only the column across it is lower and both columns beside it may slope.
## A top with every corner down (a ridge a cell wide), stone, built blocks and drops of
## two levels or more stay whole cubes: those are cliffs.
func slope_mask(x: int, y: int, z: int) -> int:
	if y < 0 or y >= size_y:
		return FULL
	refresh_shapes()
	var c := chunk_at(x, z)
	if c == null:
		return FULL
	return FULL & ~(c.shapes[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] & 15)


## The corner of a top with one corner unlike the other three, by its low corners; -1
## for none.
const ODD_CORNER := [-1, 0, 1, -1, 2, -1, -1, 3, 3, -1, -1, 2, -1, 1, 0, -1]


## Heights of the corners NW, NE, SE, SW of the top of the ground cell (x, y, z) above
## its level: 1 high, 0 low, -1 going on down into the cell below.
func corner_heights(x: int, y: int, z: int) -> PackedInt32Array:
	var s := shape_now(x, y, z)
	# -1 where the corner goes on down into the cell below (_update_deep).
	var below := shape_now(x, y - 1, z) if s & 15 else 0
	var h := PackedInt32Array([1, 1, 1, 1])
	for k in 4:
		if s & (1 << k):
			h[k] = -1 if below & (1 << k) else 0
	return h


## Height of the surface of the sloping cell (x, y, z) at (fx, fz) inside it, above its
## level.
func surface_height(x: int, y: int, z: int, fx: float, fz: float) -> float:
	return patch_height(surface_patch(x, y, z), fx, fz)


## The highest level of column (x, z) that is not air or leaves, -1 for none.
func _top(x: int, z: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return -1
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	return top_level(~(c.air[col] | c.leaf[col]) & all_bits)


## Height of the ground a walker stands on at (x, z), in cells: the top of the highest
## ground there, following slopes and cut or filled corners. -1 over open water.
## Not above cell level `from`: from the level of the feet it is the floor under them, not
## the roof or the hill over them (CharacterBase.lay, Sacks).
## Every animal step and body step asks it: the cells and shapes of the column are read
## from its chunk directly (the rules of corner_fills, corner_cuts and slope_mask).
func ground_height(x: float, z: float, from := 63) -> float:
	var cx := floori(x)
	var cz := floori(z)
	var fx := x - cx
	var fz := z - cz
	refresh_shapes()
	var c := chunk_at(cx, cz)
	if c == null:
		return 0.0
	var col := ((cz & MASK) << SHIFT) | (cx & MASK)
	var top := top_level(~(c.air[col] | c.leaf[col]) & all_bits)
	var k := corner_at(fx, fz)
	# Only the corner triangle of the quarter the point is in can be cut or filled; a
	# filled corner needs ground beside it at its own level, so then nothing is to stand
	# on above the highest cell of this column and of the three beside corner k.
	var inside := in_corner(k, fx, fx, fz, fz)
	var d: Vector2i = CORNER_DIRS[k]
	if inside:
		top = maxi(maxi(top, _top(cx + d.x, cz)), maxi(_top(cx, cz + d.y), _top(cx + d.x, cz + d.y)))
	top = mini(top, from)
	var cells := c.cells
	var shapes := c.shapes
	var corner := 1 << (k + 4)
	for y in range(top, -1, -1):
		var i := (y << LAYER_SHIFT) | col
		var m := cells[i]
		if m == Mat.AIR or m == Mat.LEAVES or m == Mat.WATER:
			if inside and m != Mat.LEAVES and shapes[i] & corner:
				return y + 1.0
			if m == Mat.WATER:
				return y + ice_top(cx, y, cz) if frozen_at(cx, cz) else -1.0
			continue
		if inside and shapes[i] & corner:
			if get_cell(cx + d.x, y, cz) == Mat.WATER and not frozen_at(cx + d.x, cz):
				return -1.0
			continue
		if not forms.is_empty():
			var f := form_at(cx, y, cz)
			if f != FORM_CUBE:
				return y + form_top(f, fx, fx, fz, fz)
		if shapes[i] & 15 == 0:
			return y + 1.0
		return y + patch_height(surface_patch(cx, y, cz), fx, fz)
	return 0.0


## Height above its level of the top of a built block of form `f` (see forms) under the
## part ax..bx, az..bz (0..1) of its cell, the highest point there: a ramp rises
## straight from its low side to the side it faces, stairs are two steps half a level
## each, a cube and an upturned ramp are flat on top, a notch only over its half, a hip
## corner the lower of its two slopes.
static func form_top(f: int, ax: float, bx: float, az: float, bz: float) -> float:
	var kind := form_kind(f)
	if kind == FORM_CUBE or kind == FORM_UPPER:
		return 1.0
	if kind == FORM_NOTCH:
		# Flat at the top over the half away from the side it faces, open over the rest.
		var low := 0.0
		match f >> 2 & 3:
			0:
				low = 1.0 - bz
			1:
				low = ax
			2:
				low = az
			_:
				low = 1.0 - bx
		return 1.0 if low < 0.5 else 0.0
	var side := f >> 2 & 3
	# How far toward the high side the part reaches, 0..1.
	var t := _toward(side, ax, bx, az, bz)
	if kind == FORM_HIP:
		# Lower of the two slopes: toward its side and the next one clockwise.
		return minf(t, _toward((side + 1) % 4, ax, bx, az, bz))
	if kind == FORM_RAMP:
		return t
	return 1.0 if t > 0.5 else 0.5


## How far toward side `side` (0 north, 1 east, 2 south, 3 west) the part ax..bx, az..bz of
## a cell reaches, 0..1 (form_top).
static func _toward(side: int, ax: float, bx: float, az: float, bz: float) -> float:
	var t := 0.0
	match side:
		0:
			t = 1.0 - az
		1:
			t = bx
		2:
			t = bz
		_:
			t = 1.0 - ax
	return clampf(t, 0.0, 1.0)


## True when point (fx, fz) inside a cell lies in the triangle of one of the corners
## `cuts` takes off (see in_corner: half a cell along each side).
func in_cuts(cuts: int, fx: float, fz: float) -> bool:
	var q := corner_at(fx, fz)
	return cuts & (1 << q) != 0 and in_corner(q, fx, fx, fz, fz)


## True when corner k of the cell at (x, y, z) is cut off in plan, so cliffs, banks and
## creeks turn diagonally instead of at right angles: wild ground loses a triangle half a
## cell along each side at corner k where both sides and the diagonal are the same open
## wild cells (all air or all water), and the cell above is open or cut there too. A
## slope is cut only at a corner where it is low and not where it goes on down into the
## cell below. A cell may be cut at several corners (see update_corners).
func corner_cut(x: int, y: int, z: int, k: int) -> bool:
	return corner_cuts(x, y, z) & (1 << k) != 0


## Mask of the corners cut off the cell at (x, y, z).
func corner_cuts(x: int, y: int, z: int) -> int:
	if y < 0 or y >= size_y:
		return 0
	refresh_shapes()
	var c := chunk_at(x, z)
	if c == null:
		return 0
	var i := (y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)
	var m := c.cells[i]
	return c.shapes[i] >> 4 if m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES else 0


## True when the open cell at (x, y, z) gets ground in a triangle half a cell along each
## side at corner k: the inner corner where both sides and the diagonal are wild ground,
## the sides not sloping, the other two sides and the diagonal away from it open on its
## level and on the two above as far as the cell is open (a body steps aside of it and
## jumps), standing on ground or on the same fill below.
func corner_fill(x: int, y: int, z: int, k: int) -> bool:
	return corner_fills(x, y, z) & (1 << k) != 0


## Mask of the corners filled in the cell at (x, y, z).
func corner_fills(x: int, y: int, z: int) -> int:
	if y < 0 or y >= size_y:
		return 0
	refresh_shapes()
	var c := chunk_at(x, z)
	if c == null:
		return 0
	var i := (y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)
	var m := c.cells[i]
	return c.shapes[i] >> 4 if m == Mat.AIR or m == Mat.WATER else 0


## Ground that may have its corners cut or fill a neighbour's corner: anything that
## hides what is behind it except tree trunks.
func _ground(x: int, y: int, z: int) -> bool:
	return _surface_ground(get_cell(x, y, z))


func _can_slope(x: int, y: int, z: int) -> bool:
	if y < 0 or y >= size_y:
		return false
	var c := chunk_at(x, z)
	if c == null or c.natural[(y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)] != WILD \
			or not Mat.can_slope(get_cell(x, y, z)):
		return false
	var above := get_cell(x, y + 1, z)
	return above == Mat.AIR or above == Mat.WATER or above == Mat.LEAVES


func is_solid(x: int, y: int, z: int) -> bool:
	return Mat.is_solid(get_cell(x, y, z))


# --- What a body meets -----------------------------------------------------------


## True when a walking body cannot be in this cell: solid, frozen water, a thing
## standing in it (see blockers) or where no chunk is kept. Open water is waded and
## swum through, a crown's leaves walked through (only the trunk stops a body: a crown
## hangs its cells lower than its drawn leaves show, and a forest would be a wall). Wood
## drawn in 3D (a tree's trunk, a stump, a piece lying in the woods) stops it as its bark
## is drawn, not as its cells are (drawn_wood, Body).
func blocks_body(x: int, y: int, z: int) -> bool:
	if chunk_at(x, z) == null:
		return true
	if not blockers.is_empty() and blocker_top(x, y, z) > 0.0:
		return true
	return _cell_blocks(x, y, z)


## Height of frozen water cell (x, y, z) over its floor, in cells: ice lies where the
## water stood, so the shore beside is not lower than it, and fills cells under water.
func ice_top(x: int, y: int, z: int) -> float:
	return 1.0 if get_cell(x, y + 1, z) == Mat.WATER else water_top(y)


## The height (cells) of the surface of the water whose top cell is `c`: where it is drawn under open air or a crown's
## leaves, the top of the cell under a ceiling.
func water_surface(c: Vector3i) -> float:
	return c.y + (water_top(c.y) if _lies_open(get_cell(c.x, c.y + 1, c.z)) else 1.0)


## Whether a cell of material `m` over water leaves it open: air or a crown's leaves.
func _lies_open(m: int) -> bool:
	return m == Mat.AIR or m == Mat.LEAVES


## The top cell of the water over the ground of cell (x, y, z), for feet that stand in that cell itself, on its sloping
## top or on a built ramp or slab: of the water it is the bed of, else of the water beside it that is drawn on over the
## slope of a shore (WaterMesher.shore, on its level; deep_shore, a level lower). Its y is -1 for none. The slope may
## rise out of that water: whoever asks compares its height with water_surface. Ice beside a shore's slope is none: it
## holds nobody up there.
func water_over(x: int, y: int, z: int) -> Vector3i:
	var none := Vector3i(x, -1, z)
	if not _ground(x, y, z):
		return none
	refresh_shapes()
	if shape_now(x, y, z) & 15 != 0 and _ground(x, y + 1, z):
		# The covered cell a slope goes on down into (_update_deep): the slope is the cell over it.
		y += 1
	if get_cell(x, y + 1, z) == Mat.WATER:
		var c := Vector3i(x, y + 1, z)
		while get_cell(x, c.y + 1, z) == Mat.WATER:
			c.y += 1
		return c
	if shape_now(x, y, z) & 15 == 0 or frozen_at(x, z):
		return none
	var c := _shore_water(x, y, z, 0)
	return c if c.y >= 0 or shape_now(x, y - 1, z) & 15 == 0 else _shore_water(x, y, z, 1)


## The water beside the sloping top of cell (x, y, z), `down` levels under it, that is drawn on over the slope: the rule
## of SlopeMesher.shore_top, which tells why. Its y is -1 for none, and beside ice.
func _shore_water(x: int, y: int, z: int, down: int) -> Vector3i:
	var out := Vector3i(x, -1, z)
	var low := shape_now(x, y, z)
	for a in LOW_AROUND:
		var beside := get_cell(x + a.x, y, z + a.y)
		if low & a.z == 0 or beside != Mat.WATER and not _lies_open(beside):
			continue
		var n := Vector3i(x + a.x, y - down, z + a.y)
		var m := get_cell(n.x, n.y, n.z)
		if down > 0 and beside == Mat.WATER:
			return Vector3i(x, -1, z)
		if m == Mat.WATER:
			if _lies_open(get_cell(n.x, n.y + 1, n.z)) and not frozen_at(n.x, n.z):
				out = n
		elif _lies_open(m) and (a.x == 0 or a.y == 0 or get_cell(n.x, n.y, z) != Mat.WATER and get_cell(x, n.y, n.z) != Mat.WATER):
			return Vector3i(x, -1, z)
	return out


func _cell_blocks(x: int, y: int, z: int) -> bool:
	var m := get_cell(x, y, z)
	if m == Mat.WATER:
		return frozen_at(x, z)
	if m == Mat.LOG and drawn_wood(Vector2i(x, z)):
		return false
	return m != Mat.LEAVES and Mat.is_solid(m)


## How far from the middle of column `col` a body's feet may be held at most by the rings of the trunk standing there
## (cells: TreeLooks `hold`) when a grown tree, the stump it left (Growth.stump_look) or a broken trunk lying in the
## woods (Growth.piece_look) has them; 0 for any other (a young tree, a species with no looks, a log or a fallen trunk
## lying: its bark holds a body off along its axis, Body._piece_touched).
func trunk_hold(col: Vector2i) -> float:
	var look := trunk_look(col)
	return look.hold if not look.is_empty() else 0.0


## Whether the log in column `col` is wood drawn in 3D round its own shape: a grown tree's trunk, the stump it left or
## a broken trunk (trunk_hold), or the log of a log or a fallen trunk lying in the woods (Growth.piece_look). Its cells
## stop nothing and are not stood on (Body holds a body off the bark as it is drawn and stands it on its top).
func drawn_wood(col: Vector2i) -> bool:
	return trunk_hold(col) > 0.0 or not tree_pieces.is_empty() and Growth.piece_look(self, col) >= 0


## The look (TreeLooks) of the standing tree in column `col`, of the stump it left (its `stumps` look,
## TreeLooks.stump_of) or of the broken trunk standing there (its `pieces` broken), {} for none (see trunk_hold); the
## level of its foot in `foot`.
func trunk_look(col: Vector2i, foot: Array = []) -> Dictionary:
	var species: int = trees.get(col, -1)
	if species < 0 or species >= Trees.SPECIES.size() or Trees.SPECIES[species].pictures.is_empty():
		return {}
	var pictures: Dictionary = Trees.SPECIES[species].pictures
	var i := Growth.standing_look(self, col, foot)
	if i >= 0:
		return pictures.looks[i]
	var stump := Growth.stump_look(self, col, foot)
	if stump >= 0:
		var j := TreeLooks.stump_of(pictures, stump, Growth.variant_of(col, pictures.get("variants", TreeLooks.VARIANTS)))
		return pictures.stumps[j] if j >= 0 else {}
	if not tree_pieces.is_empty() and Growth.piece_look(self, col, foot) == Growth.PIECE_BROKEN:
		return pictures.pieces.get("broken", {})
	return {}


## The bark round the log in cell `c` of a standing trunk, as it is drawn: its rings in the world (Growth.rings_at's four
## a ring, cells), a grown tree's, the stump's it left or a broken trunk's (trunk_look), or, for a trunk drawn by its
## cells (TrunkMesher), its box in that cell (Growth.trunk_box) with the flare of its foot; [] for a young tree's stem
## (thinner than its cell), for a log lying in the woods or laid by hand, and for any other cell.
func bark_at(c: Vector3i) -> PackedFloat32Array:
	var none := PackedFloat32Array()
	var col := Vector2i(c.x, c.z)
	var species: int = trees.get(col, -1)
	if species < 0 or species >= Trees.SPECIES.size() or get_cell(c.x, c.y, c.z) != Mat.LOG:
		return none
	var foot := [0]
	var look := trunk_look(col, foot)
	if not look.is_empty():
		# A log set on top of a trunk is not its own.
		return Growth.rings_at(look, col, foot[0]) if c.y - int(foot[0]) < float(look.top) else none
	if not tree_pieces.is_empty() and Growth.piece_look(self, col) >= 0:
		return none
	var k := 0
	while k < 64 and get_cell(c.x, c.y - k - 1, c.z) == Mat.LOG:
		k += 1
	if Growth.young_at(self, c.x, c.y - k, c.z):
		return none
	var box := Growth.trunk_box(species, col, k)
	var mid := Vector2(col) + (Vector2(box.position) + Vector2(box.size) * 0.5) / TreeLooks.TEXELS_CELL
	var r := box.size.x * 0.5 / TreeLooks.TEXELS_CELL
	var flare := Growth.FOOT_FLARE / TreeLooks.TEXELS_CELL if k == 0 else 0.0
	return PackedFloat32Array([c.y, mid.x, mid.y, r + flare, c.y + 0.5, mid.x, mid.y, r])


## True when a body taking the part ax..bx, az..bz (0..1) of the cell at (x, y, z) is
## blocked, as blocks_body says for whole cells. A cut corner holds what is beside it
## (air or water); a filled corner is ground.
func blocks_part(x: int, y: int, z: int, ax: float, bx: float, az: float, bz: float) -> bool:
	if _ground(x, y, z):
		var cuts := corner_cuts(x, y, z)
		for k in 4:
			if cuts & (1 << k) and in_corner(k, ax, bx, az, bz):
				var o: Vector2i = CORNER_DIRS[k]
				return blocks_body(x + o.x, y, z)
		return true
	if _fill_touched(x, y, z, ax, bx, az, bz):
		return true
	if chunk_at(x, z) == null:
		return true
	if not blockers.is_empty() and blocker_part(x, y, z, ax, bx, az, bz) > 0.0:
		return true
	if not trees.is_empty() and _bark_touched(x, y, z, ax, bx, az, bz):
		return true
	return _cell_blocks(x, y, z)


## Whether the part ax..bx, az..bz (0..1) of air cell (x, y, z) holds the bark of a trunk
## beside it thicker than its own cell (see Growth.trunk_box): one beside or across a
## corner (a trunk three cells thick fills the cells round it, the corners too), its
## bark an octagon with the corners cut by a quarter of its width, as it is drawn
## (TrunkMesher._bark).
func _bark_touched(x: int, y: int, z: int, ax: float, bx: float, az: float, bz: float) -> bool:
	if get_cell(x, y, z) != Mat.AIR:
		return false
	for o: Vector2i in AROUND:
		var col := Vector2i(x + o.x, z + o.y)
		var species: int = trees.get(col, -1)
		if species < 0 or species >= Trees.SPECIES.size() or get_cell(col.x, y, col.y) != Mat.LOG \
				or drawn_wood(col):
			continue
		var k := 0
		while k < 64 and get_cell(col.x, y - k - 1, col.y) == Mat.LOG:
			k += 1
		var box := Growth.trunk_box(species, col, k, Growth.young_at(self, col.x, y - k, col.y))
		# The box in texels of this cell.
		box.position += o * 8
		# The point of the part nearest the trunk's middle: in the octagon if any is.
		var mid := Vector2(box.get_center())
		var near := Vector2(clampf(mid.x, ax * 8.0, bx * 8.0), clampf(mid.y, az * 8.0, bz * 8.0))
		var off := (near - mid).abs()
		var half := Vector2(box.size) * 0.5
		if off.x < half.x and off.y < half.y and (half.x - off.x) + (half.y - off.y) > mini(box.size.x, box.size.y) / 4:
			return true
	return false


## How high above the floor of cell (x, y, z) the top of a thing standing there is
## (see blockers), at most 1; 0 when none stands in it.
func blocker_top(x: int, y: int, z: int) -> float:
	return blocker_part(x, y, z, 0.0, 1.0, 0.0, 1.0)


## As blocker_top, for the part ax..bx, az..bz (0..1) of the cell only: 0 when the
## thing stands in another part of it.
func blocker_part(x: int, y: int, z: int, ax: float, bx: float, az: float, bz: float) -> float:
	var c := Vector3i(x, y, z)
	var box = blockers.get(c)
	var base := 0.0
	if box == null:
		c.y -= 1
		box = blockers.get(c)
		base = 1.0
	if box == null:
		return 0.0
	if box is Array:
		# The steps of stairs (see Placed.footprint): the highest under the part.
		var top := 0.0
		for b: AABB in box:
			if ax < b.end.x and bx > b.position.x and az < b.end.z and bz > b.position.z:
				top = maxf(top, clampf(b.end.y - base, 0.0, 1.0))
		return top
	var b: AABB = box
	if not b.has_volume() or ax >= b.end.x or bx <= b.position.x or az >= b.end.z or bz <= b.position.z:
		return 0.0
	return clampf(b.end.y - base, 0.0, 1.0)


## True when the part ax..bx, az..bz (0..1) of the cell at (x, y, z) stands on its top:
## solid there (not leaves, which a body goes through), not only its cut corner, ground
## filling its corner, ice, or a thing standing there (see blockers).
func ground_part(x: int, y: int, z: int, ax: float, bx: float, az: float, bz: float) -> bool:
	if _ground(x, y, z):
		var cuts := corner_cuts(x, y, z)
		for k in 4:
			if cuts & (1 << k) and in_corner(k, ax, bx, az, bz):
				return false
		return true
	var m := get_cell(x, y, z)
	if m == Mat.LOG and drawn_wood(Vector2i(x, z)):
		return false
	return m != Mat.LEAVES and Mat.is_solid(m) or m == Mat.WATER and frozen_at(x, z) \
		or _fill_touched(x, y, z, ax, bx, az, bz) or not blockers.is_empty() and blocker_part(x, y, z, ax, bx, az, bz) > 0.0


func _fill_touched(x: int, y: int, z: int, ax: float, bx: float, az: float, bz: float) -> bool:
	var fills := corner_fills(x, y, z)
	for k in 4:
		if fills & (1 << k) and touches_corner(k, ax, bx, az, bz):
			return true
	return false


# --- Slope shapes ----------------------------------------------------------------


## The low corners of a slope's top for its low sides `lows` (N,
## S, W, E as 1, 2, 4, 8) at bit `bit` of column j of the masks (`low`, `diag` as in
## update_slopes): a ramp to one side, an outer corner to two neighbouring sides, an
## inner corner where only a diagonal neighbour is lower; 0 for a whole cube. An outer
## corner whose one high corner has the column across it lower too (a ridge running on
## the diagonal, two cells wide) stays a cube: its tops would each rise to a sharp peak
## at that corner; cut at its corners instead, it is a straight wall on the diagonal, as
## stone is.
func _slope_cell(lows: int, j: int, bit: int, low: PackedInt64Array, diag: PackedInt32Array, x: int, y: int,
		z: int) -> int:
	var mask: int = RAMPS[lows]
	var one: int = ODD_CORNER[mask] if mask & (mask - 1) == 0 and mask != 0 else -1
	if one >= 0 and low[j + diag[one]] & bit:
		return 0
	if lows == 0:
		# Inner corner: exactly one lower diagonal between two sloping neighbours.
		for k in 4:
			if low[j + diag[k]] & bit == 0:
				continue
			var o: Vector2i = CORNER_DIRS[k]
			if _can_slope(x + o.x, y, z) and _can_slope(x, y, z + o.y):
				if mask != FULL:
					mask = FULL
					break
				mask = FULL & ~(1 << k)
	return FULL & ~mask


## The full-height corners for the low sides N, S, W, E (1, 2, 4, 8) of a
## cell; FULL where it stays a cube: no low side, or two opposite ones.
const RAMPS := [FULL, SE | SW, NW | NE, FULL, NE | SE, SE, NE, FULL, NW | SW, SW, NW,
	FULL, FULL, FULL, FULL, FULL]


## Works out the cut and filled corners of the columns x0..x1, z0..z1 (ends exclusive)
## from the cells and slopes around them (see corner_cut, corner_fill), the corners of a
## slope going on down a level first (_update_deep). A cut or fill takes a triangle half
## a cell along each side; a cell may have several.
func update_corners(x0: int, z0: int, x1: int, z1: int) -> void:
	_drop_patches(x0, z0, x1, z1)
	_update_deep(x0, z0, x1, z1)
	var mk := _masks(x0, z0, x1, z1)
	var wl: int = mk.wl
	var hl: int = mk.hl
	var air: PackedInt64Array = mk.air
	var water: PackedInt64Array = mk.water
	var open: PackedInt64Array = mk.open
	var ground: PackedInt64Array = mk.ground
	var wild: PackedInt64Array = mk.wild
	var sloped: PackedInt64Array = mk.sloped
	var side_x := PackedInt32Array([-1, 1, 1, -1])
	var side_z := PackedInt32Array([-wl, -wl, wl, wl])
	# Corners.
	for lz in range(1, hl - 1):
		for lx in range(1, wl - 1):
			var j := lz * wl + lx
			if wild[j] == 0:
				continue
			var aw := air[j] | water[j]
			var gr := ground[j]
			# Mostly the ground beside is as high as here: nothing to cut or fill.
			if gr & (air[j - wl] | air[j + wl] | air[j - 1] | air[j + 1] | water[j - wl] | water[j + wl] \
					| water[j - 1] | water[j + 1]) == 0 \
					and aw & (ground[j - wl] | ground[j + wl] | ground[j - 1] | ground[j + 1]) == 0:
				continue
			var x := x0 - 1 + lx
			var z := z0 - 1 + lz
			var c := chunk_at(x, z)
			var col := ((z & MASK) << SHIFT) | (x & MASK)
			for k in 4:
				var cx := j + side_x[k]
				var cz := j + side_z[k]
				var cd := cx + side_z[k]
				var wild4 := wild[j] & wild[cx] & wild[cz] & wild[cd]
				if wild4 == 0:
					continue
				# Not over an open cell (a cave under a thin roof): the cut would open a hole
				# into it (2026-11-18). Unless the three columns beside are open from the
				# level under it up to the sky: the roof of an overhang, its edge cut as the
				# top above it is (open beside but under a roof is the inside of a cave).
				var beside := air[cx] & air[cz] & air[cd] | water[cx] & water[cz] & water[cd]
				var cut := gr & wild4 & beside & (gr << 1)
				var over := gr & wild4 & beside & (beside << 1) & ~(gr << 1)
				var roofs := ground[cx] | ground[cz] | ground[cd]
				while over != 0:
					var bit := over & -over
					over ^= bit
					if roofs & ~((bit >> 1) - 1) == 0:
						cut |= bit
				if cut != 0:
					# A slope is cut only at a corner where it is low, and not where it goes
					# on down into the cell below.
					var sl := cut & sloped[j]
					while sl != 0:
						var bit := sl & -sl
						sl ^= bit
						var i := (level_of(bit) << LAYER_SHIFT) | col
						if c.shapes[i] & (1 << k) == 0 or i >= LAYER and c.shapes[i - LAYER] & (1 << k):
							cut &= ~bit
					# The runs of such cells whose top has an open cell above.
					_mark(c, col, _spread(cut, cut & ~(cut >> 1) & ((open[j] >> 1) | top_bit), -1), 16 << k)
				var fill := aw & wild4 & ground[cx] & ground[cz] & ground[cd] & ~sloped[cx] & ~sloped[cz]
				# Only where the cell opens on the other side (the two sides and the diagonal
				# away from the corner) on its level, and on the two above as far as the cell
				# itself is open: a body, nearly a cell wide, stands aside of the fill there
				# with the room to jump that the cell has. In a passage or a shaft one cell
				# wide the fills closed the cell to it, and under a low roof beside they
				# pushed it where it bumped its head jumping onto the ledge (the user's
				# report, 2026-12-05: stuck in a narrow cave shaft).
				var ox := j - side_x[k]
				var oz := j - side_z[k]
				var room := open[ox] & open[oz] & open[ox - side_z[k]]
				var shut1 := ~(open[j] >> 1)
				fill &= room & ((room >> 1) | shut1) & ((room >> 2) | shut1 | ~(open[j] >> 2))
				# Not where a slope above beside goes on down into its cell at this corner
				# (_update_deep): the water a level under a bank goes on over it there (see
				# SlopeMesher.shore_top), a fill stood in it as a step of the shore.
				var probe := fill
				while probe != 0:
					var bit := probe & -probe
					probe ^= bit
					var l := level_of(bit)
					if shape_now(x + side_x[k], l, z) & (1 << (k ^ 1)) & 15 != 0 \
							or shape_now(x, l, z + side_z[k] / wl) & (1 << (3 - k)) & 15 != 0:
						fill &= ~bit
				if fill != 0:
					# The runs of such cells standing on something that hides what is behind it.
					_mark(c, col, _spread(fill, fill & ~(fill << 1) & ((~open[j] << 1) | 1), 1), 16 << k)


## Low corners of the sloping tops of the columns x0..x1, z0..z1 (ends exclusive) that
## go on down a level into the cell below (see _deep_corner), kept in that cell's
## shape (bits 0..3; it is covered, so it has no slope of its own). Needs the slopes
## of the columns around done.
func _update_deep(x0: int, z0: int, x1: int, z1: int) -> void:
	for z in range(z0, z1):
		for x in range(x0, x1):
			var c := chunk_at(x, z)
			if c == null:
				continue
			var col := ((z & MASK) << SHIFT) | (x & MASK)
			var m := c.sloped[col] & ~1
			while m != 0:
				var bit := m & -m
				m ^= bit
				var y := level_of(bit)
				var i := (y << LAYER_SHIFT) | col
				var deep := 0
				for k in 4:
					if c.shapes[i] & (1 << k) and _deep_corner(x, y, z, k):
						deep |= 1 << k
				if deep != 0:
					c.shapes[i - LAYER] = c.shapes[i - LAYER] | deep
					c.corner[col] |= bit >> 1


## True when low corner k of the sloping top at (x, y, z) goes on down to level y - 1,
## so that slopes falling a level a cell on the diagonal meet without steps: every
## other column around the corner meets it a level lower there, is a sloping top on
## this level, low there and going down with it, is open more than two levels down,
## or (only the column east or west) stands as high or higher; at least one meets it
## lower. The cells going down are wild ground (of any material).
func _deep_corner(x: int, y: int, z: int, k: int) -> bool:
	if not _deepable(x, y - 1, z):
		return false
	var o: Vector2i = CORNER_DIRS[k]
	var lower := false
	for n in 3:
		var nx := x + (o.x if n != 1 else 0)
		var nz := z + (o.y if n != 0 else 0)
		# The neighbour's own corner at this one.
		var kk: int = [k ^ 1, 3 - k, (k + 2) & 3][n]
		var a := get_cell(nx, y, nz)
		if a == Mat.AIR or a == Mat.WATER or a == Mat.LEAVES:
			var b := get_cell(nx, y - 1, nz)
			if b == Mat.AIR or b == Mat.WATER or b == Mat.LEAVES:
				# Two levels lower it meets the corner if its top is high there; lower
				# still (a bank over deep water, a cliff) it has no part in it.
				if _surface_ground(get_cell(nx, y - 2, nz)) and shape_now(nx, y - 2, nz) & (1 << kk) == 0:
					lower = true
			elif not _surface_ground(b) or shape_now(nx, y - 1, nz) & (1 << kk) == 0:
				return false
			else:
				lower = true
		elif n == 0:
			# The column to the east or west at the corner's level or higher: if it
			# stays up, the wall between them faces sideways, which the view never
			# shows, and the slope still meets the ground below and beyond.
			continue
		elif _surface_ground(a):
			var up := get_cell(nx, y + 1, nz)
			if up != Mat.AIR and up != Mat.WATER and up != Mat.LEAVES or shape_now(nx, y, nz) & (1 << kk) == 0 \
					or not _deepable(nx, y - 1, nz):
				return false
		else:
			return false
	return lower


func _deepable(x: int, y: int, z: int) -> bool:
	if y < 0 or y >= size_y:
		return false
	var c := chunk_at(x, z)
	if c == null:
		return false
	var i := (y << LAYER_SHIFT) | ((z & MASK) << SHIFT) | (x & MASK)
	# Any wild ground, also one that does not lie in slopes itself (scree over stone):
	# else a slope's corner over it was cut, a sharp wall where a ramp of sand or earth
	# goes down round (the user, 2026-11-18).
	return c.natural[i] == WILD and _surface_ground(c.cells[i])


## A sloping top is one smooth surface over its cell, a bicubic patch through the
## heights of its four corners (1 high, 0 low, -1 down into the cell below, see
## _deep_corner) with slopes there worked out from the corners of the tops beside it
## (see patch_tangent): a ramp between level ground starts and ends level and is
## steepest in the middle, a long slope stays straight, and tops that share a corner
## meet there at the same height and slope. The patch is 12 numbers: the heights of the
## corners NW, NE, SE, SW above the cell's level, then their slopes along x, then
## along z. The mesher builds the same patch from its copy of the cells
## (SlopeMesher.patch); tests check that both agree.
const PATCH_CI := [0, 1, 1, 0]
const PATCH_CJ := [0, 0, 1, 1]


## Height above the cell's level of patch `p` at (u, v) inside the cell, 0..1.
static func patch_height(p: PackedFloat32Array, u: float, v: float) -> float:
	if p.size() > PATCH_DIAG:
		return _diag_height(p, u, v)
	return _cubic_height(p, u, v)


## The bicubic patch `p` at (u, v), whatever its PATCH_DIAG (see patch_height).
static func _cubic_height(p: PackedFloat32Array, u: float, v: float) -> float:
	# The corners k = 0..3 lie at (i, j) = PATCH_CI/CJ[k]: (0,0), (1,0), (1,1), (0,1),
	# summed in that order (locals, not arrays: this runs for every body step on a slope).
	var au0 := 1.0 - u * u * (3.0 - 2.0 * u)
	var au1 := u * u * (3.0 - 2.0 * u)
	var av0 := 1.0 - v * v * (3.0 - 2.0 * v)
	var av1 := v * v * (3.0 - 2.0 * v)
	var bu0 := u * (1.0 - u) * (1.0 - u)
	var bu1 := u * u * (u - 1.0)
	var bv0 := v * (1.0 - v) * (1.0 - v)
	var bv1 := v * v * (v - 1.0)
	var h := 0.0
	h += p[0] * au0 * av0 + p[4] * bu0 * av0 + p[8] * au0 * bv0
	h += p[1] * au1 * av0 + p[5] * bu1 * av0 + p[9] * au1 * bv0
	h += p[2] * au1 * av1 + p[6] * bu1 * av1 + p[10] * au1 * bv1
	h += p[3] * au0 * av1 + p[7] * bu0 * av1 + p[11] * au0 * bv1
	return h


## Slope of a patch at a corner from the rise d1 of the step before it and d2 of the
## one after, along a line of corners: level where the ground turns (or stays level),
## so a patch never bulges beyond its corners, and a steady slope where both agree.
static func patch_tangent(d1: float, d2: float) -> float:
	if d1 * d2 <= 0.0:
		return 0.0
	return 2.0 * d1 * d2 / (d1 + d2)


## The patch from the heights of the corners `h` and those one step on along x and
## along z from each, `far` (two per corner; see far_corner), above the cell's level.
## An outer or inner corner rises along the diagonal (see diag_corner): first only at a
## shore and under water, since 2026-12-02 on every top, so a hillside on the diagonal
## runs straight, not in a stair of rounded squares (the user's pick, backlog «скруглённые
## углы для склонов»).
static func make_patch(h: PackedInt32Array, far: PackedInt32Array) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	var diag := diag_corner(h)
	p.resize(12 if diag < 0 else PATCH_DIAG + 1)
	if diag >= 0:
		p[PATCH_DIAG] = diag
	for k in 4:
		p[k] = h[k]
		var kx := k ^ 1
		var kz := 3 - k
		p[4 + k] = patch_tangent(h[k] - far[2 * k], h[kx] - h[k]) if PATCH_CI[k] == 0 \
			else patch_tangent(h[k] - h[kx], far[2 * k] - h[k])
		p[8 + k] = patch_tangent(h[k] - far[2 * k + 1], h[kz] - h[k]) if PATCH_CJ[k] == 0 \
			else patch_tangent(h[k] - h[kz], far[2 * k + 1] - h[k])
	return p


## A shore's corner on the diagonal: the bicubic patch of an outer corner (one corner
## high) or an inner one (one corner low) rises on a square, so where the water meets
## a shore running on the diagonal (outer and inner corners by turns) its line went in
## stairs, a cell each (the user, 2026-11-21). On a shore such a top rises along the
## diagonal across the odd corner instead: at distance s = a + b from it (a, b its
## distances along x and z), the height is the curves of its two sides through that
## corner at s, blended by how near each side is; past s = 1 it is the level of the
## other three. Its sides keep their curves, so it meets the tops beside as before. The
## 13th number of the patch (PATCH_DIAG) holds the corner, + 4 for an inner one.
const PATCH_DIAG := 12


## The odd corner of a top with corner heights `h` (see corner_heights): k for an outer
## corner (k alone high), 4 + k for an inner one (k alone low), -1 for any other top.
static func diag_corner(h: PackedInt32Array) -> int:
	# The low corners lie all at 0, or all at -1 (going on down under the water of a
	# shore a level lower, see SlopeMesher.shore_top).
	var bottom := mini(mini(h[0], h[1]), mini(h[2], h[3]))
	var high := 0
	var low := 0
	for k in 4:
		if h[k] == 1:
			high |= 1 << k
		elif h[k] == bottom:
			low |= 1 << k
		else:
			return -1
	if high != 0 and high & (high - 1) == 0:
		return ODD_CORNER[high]
	if low != 0 and low & (low - 1) == 0:
		return 4 + ODD_CORNER[low]
	return -1


## The height of a shore's corner on the diagonal (see PATCH_DIAG) at (u, v).
static func _diag_height(p: PackedFloat32Array, u: float, v: float) -> float:
	var code := int(p[PATCH_DIAG])
	var k := code & 3
	var ci: int = PATCH_CI[k]
	var cj: int = PATCH_CJ[k]
	# Distances from the odd corner along x and along z.
	var a := absf(u - ci)
	var b := absf(v - cj)
	var s := a + b
	if s >= 1.0:
		return p[(k + 2) & 3]
	if s <= 0.0:
		return p[k]
	# The side along x through the corner (v = cj) and the one along z (u = ci), at s.
	var along_x := _cubic_height(p, absf(ci - s), cj)
	var along_z := _cubic_height(p, ci, absf(cj - s))
	var t := a / s
	return along_x * t + along_z * (1.0 - t)


## How far (u, v) inside a shore's corner on the diagonal (see PATCH_DIAG) lies from its
## odd corner, along x plus along z: from 1 on (its diagonal through the two corners
## beside) the top is level, at the level of the other three corners (_diag_height).
static func diag_reach(p: PackedFloat32Array, u: float, v: float) -> float:
	var k := int(p[PATCH_DIAG]) & 3
	return absf(u - PATCH_CI[k]) + absf(v - PATCH_CJ[k])


## The surface of the sloping top of cell (x, y, z) above its level (see make_patch). A
## covered cell that a slope above goes down into gets that slope's surface, a level
## higher. Kept until shapes change.
func surface_patch(x: int, y: int, z: int) -> PackedFloat32Array:
	refresh_shapes()
	var key := Vector3i(x, y, z)
	var ck := Vector2i(x >> SHIFT, z >> SHIFT)
	var kept: Variant = _patches.get(ck)
	if kept != null:
		var was: Variant = kept.get(key)
		if was != null:
			return was
	var p: PackedFloat32Array
	var up := get_cell(x, y + 1, z)
	if up != Mat.AIR and up != Mat.WATER and up != Mat.LEAVES:
		p = surface_patch(x, y + 1, z).duplicate()
		for k in 4:
			p[k] += 1.0
	else:
		var h := corner_heights(x, y, z)
		var far := PackedInt32Array()
		far.resize(8)
		for k in 4:
			var o: Vector2i = CORNER_DIRS[k]
			var d := (k + 2) & 3
			far[2 * k] = far_corner(_patch_far(x + o.x, y, z, k ^ 1, k, h[k]),
				_patch_far(x + o.x, y, z + o.y, d, 3 - k, h[k]), h[k])
			far[2 * k + 1] = far_corner(_patch_far(x, y, z + o.y, 3 - k, k, h[k]),
				_patch_far(x + o.x, y, z + o.y, d, k ^ 1, h[k]), h[k])
		p = make_patch(h, far)
	if _patch_count >= PATCHES_MOST:
		_patches.clear()
		_patch_count = 0
	# The chunk's own looked up again: the cell over this one (above) may have made or emptied it.
	kept = _patches.get(ck)
	if kept == null:
		kept = {}
		_patches[ck] = kept
	if not kept.has(key):
		_patch_count += 1
	kept[key] = p
	return p


## Drops the patches (see _patches) that a change of the shapes of columns x0..x1,
## z0..z1 (ends exclusive) can change: a patch reads the shapes of the columns beside its
## own (corner_heights, _patch_far), so those of the chunks within PATCH_REACH of them.
func _drop_patches(x0: int, z0: int, x1: int, z1: int) -> void:
	if _patches.is_empty():
		return
	for kz in range((z0 - PATCH_REACH) >> SHIFT, ((z1 - 1 + PATCH_REACH) >> SHIFT) + 1):
		for kx in range((x0 - PATCH_REACH) >> SHIFT, ((x1 - 1 + PATCH_REACH) >> SHIFT) + 1):
			var kept: Variant = _patches.get(Vector2i(kx, kz))
			if kept != null:
				_patch_count -= kept.size()
				_patches.erase(Vector2i(kx, kz))


## How far, in columns, a change of shapes reaches the patches round it (see _drop_patches).
const PATCH_REACH := 2


## A chunk made, read or forgotten: the patches on it and round it go (see _drop_patches),
## whatever its shapes are said to be.
func add_chunk(key: Vector2i) -> Chunk:
	_drop_patches(key.x * CHUNK, key.y * CHUNK, key.x * CHUNK + CHUNK, key.y * CHUNK + CHUNK)
	return super(key)


func remove_chunk(key: Vector2i) -> void:
	_drop_patches(key.x * CHUNK, key.y * CHUNK, key.x * CHUNK + CHUNK, key.y * CHUNK + CHUNK)
	super(key)


func unpack_chunk(d: Dictionary) -> bool:
	var done := super(d)
	if done:
		var key: Vector2i = d.key
		_drop_patches(key.x * CHUNK, key.y * CHUNK, key.x * CHUNK + CHUNK, key.y * CHUNK + CHUNK)
	return done


## No top meets the corner (see _patch_far).
const NO_CORNER := 99


## The corner one step on along a line of corners from one at `hv`, as the two tops
## along that line beyond it give it (`a` beside the cell, `b` beside the one across
## the line): one alone, or both if they agree; `hv` (level) if neither meets the
## corner or they disagree. Both cells along the line work it out the same, so their
## shared side has the same curve.
static func far_corner(a: int, b: int, hv: int) -> int:
	if a == NO_CORNER:
		return hv if b == NO_CORNER else b
	return a if b == NO_CORNER or b == a else hv


## Height above level y of corner `far` of the top in column (x, z) whose corner `near`
## meets the corner at `hv` above level y; NO_CORNER where no top there meets it. A
## corner is -1, 0 or 1 above its top's level, so the tops that can meet it lie a level
## above, at or below the corner itself: the same levels from either cell beside it.
## (get_cell, corner_heights read straight from the chunk: a slope's patch asks this 16
## times, and a patch worked out was ~0.1 ms on a PC.)
func _patch_far(x: int, y: int, z: int, near: int, far: int, hv: int) -> int:
	var c := chunk_at(x, z)
	if c == null:
		return NO_CORNER
	var col := ((z & MASK) << SHIFT) | (x & MASK)
	var cells := c.cells
	var shapes := c.shapes
	for i in 3:
		var dl := hv + 1 - i
		var l := y + dl
		if l < 0 or l >= size_y:
			continue
		if l + 1 < size_y:
			var up: int = cells[((l + 1) << LAYER_SHIFT) | col]
			if up != Mat.AIR and up != Mat.WATER and up != Mat.LEAVES:
				continue
		if not _surface_ground(cells[(l << LAYER_SHIFT) | col]):
			continue
		var s: int = shapes[(l << LAYER_SHIFT) | col]
		var below: int = shapes[((l - 1) << LAYER_SHIFT) | col] if s & 15 and l >= 1 else 0
		if _corner_height(s, below, near) + dl == hv:
			return _corner_height(s, below, far) + dl
	return NO_CORNER


## Height of corner `k` of a top of shape byte `s` over a cell of shape byte `below` (see
## corner_heights).
static func _corner_height(s: int, below: int, k: int) -> int:
	var bit := 1 << k
	if s & bit == 0:
		return 1
	return -1 if below & bit else 0


## The corner (NW, NE, SE, SW as 0..3) of the quarter of a cell that (fx, fz) is in.
static func corner_at(fx: float, fz: float) -> int:
	if fz < 0.5:
		return 0 if fx < 0.5 else 1
	return 3 if fx < 0.5 else 2


## True when the box ax..bx, az..bz inside a cell (0..1) lies wholly in the triangle that
## a cut takes off corner k (half a cell along each side), touching its edge at most.
static func in_corner(k: int, ax: float, bx: float, az: float, bz: float) -> bool:
	match k:
		0:
			return bx + bz <= 0.5
		1:
			return ax - bz >= 0.5
		2:
			return ax + az >= 1.5
	return az - bx >= 0.5


## True when the box ax..bx, az..bz inside a cell (0..1) reaches into the triangle that
## a fill adds at corner k.
static func touches_corner(k: int, ax: float, bx: float, az: float, bz: float) -> bool:
	match k:
		0:
			return ax + az < 0.5
		1:
			return bx - az > 0.5
		2:
			return bx + bz > 1.5
	return bz - ax > 0.5

