extends RefCounted
## The roof map for the shaders (roof_map in common.gdshaderinc): one texel per column
## holding the level of the highest cell that keeps the weather off, plus one, so snow,
## rain and their particles stay off the ground under overhangs, roofs and cave
## ceilings while an open ravine takes them; and whether a tree's crown is over the
## column, for the leaves fallen under it, and whether a puddle may stand on its top
## after rain (g, see CROWN); and the top of the ground or the water in the
## column with whether it is water, which the fog lies on. The world has no edge, so the map covers
## WRAP by WRAP columns and repeats: column (x, z) is texel (x, z) modulo WRAP, far more
## than the view shows. Columns are filled as their chunks are generated; the texture
## is sent to the renderer once a frame at most (flush).

##
## Beside it, the biome map: a texel per column the same way holding its biome (Chunk.biome)
## in r, how much of the snow of the heights lies on it (Chunk.frost) in g and how warm
## molten rock beside makes it in b (HOT_REACH: no snow lies round a crater's lava),
## and the factors each biome's tints multiply each material by (layers of GroundShift's map, a texel
## for material m and biome b at m, b), for biome_tint in ground.gdshaderinc.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Eaves := preload("res://src/client/world/eaves.gd")

## Columns the map covers each way before it repeats (a multiple of the chunk size).
const WRAP := 512
const MASK := WRAP - 1
## Beside it, a coarse map of the ground's height for the fog (ground_low in
## common.gdshaderinc): a texel per LOW by LOW columns holding the mean of their tops
## (b of the roof map), filtered between texels, so the fog's low places change
## smoothly over the land instead of in steps where a tall thing's edge passes. Its g,
## b and a hold the colour of the water there (water_tint), over 2, filtered the same
## way, so where two waters meet (a river's mouth into the sea, a stream into a lake of
## another biome) one colour runs into the other over a few cells.
const LOW := 4
const LOW_SIZE := WRAP / LOW
## Chunks the map holds each way (WRAP / WorldData.CHUNK): chunk `key`'s columns lie in
## slot `key` modulo SLOTS (slot).
const SLOTS := WRAP / WorldData.CHUNK
## The size of the tints: every material the atlas holds, every biome byte.
const TINT_MATERIALS := 64
const TINT_BIOMES := 256
## No tint: the factor 1, kept over 4 (factors up to 4 whiten dark sand).
const NO_TINT := 0.25
## The roof map's g: under the crown of a tree that sheds its leaves in autumn CROWN times the kind of leaves that lie
## there, 1 for red ones to KINDS for yellow (_litter, world.gdshader), 0 elsewhere and under a tree that keeps
## them (a conifer, a palm); plus NO_PUDDLE where the top keeps no puddle and SLOPED
## where it slopes (top_bits).
const CROWN := 4
const KINDS := 63
## The hues (degrees) of the reddest and the yellowest leaves; a tree with no colour of its own has KIND_SHARED.
const HUES := Vector2(-5.0, 52.0)
const KIND_SHARED := 36
## The side of the squares of columns that have their leaves of one tree, the nearest to their middle, and how far off (cells).
const LITTER_CELLS := 2
const LITTER_REACH := 9
const NO_PUDDLE := 1
const SLOPED := 2
## Water's own colour where shallow (`shallow` in water.gdshader), which its tint is
## taken against.
const WATER_SHALLOW := Color(0.36, 0.62, 0.6)
## Water's colour by its body, on top of its biome's tint (thread «Сделать разный цвет
## воды в водоёмах»): the sea a little deeper blue, a river a little greener and paler
## with the silt it carries, a lake as it is.
const SEA_TINT := Color(0.9, 0.97, 1.07)
const RIVER_TINT := Color(1.06, 1.05, 0.93)
const LAKE_TINT := Color(1.0, 1.0, 1.0)
## And by where it lies: a slow noise of VARY_CELLS cells shades one lake or stretch of
## a river from the next, its brightness by up to VARY_LIGHT either way and its hue
## between green and blue by up to VARY_HUE.
const VARY_CELLS := 40
const VARY_LIGHT := 0.06
const VARY_HUE := 0.05

var image: Image
var texture: ImageTexture
var biome_image: Image
## The columns of each chunk filled whose top shines by itself (lava; Mat.GLOW_SHIFT), as
## indices in the chunk; chunks without any are left out.
var hot_cols := {}
var biome_texture: ImageTexture
var low_image: Image
var low_texture: ImageTexture
## The factor of each biome's water tint (Biomes.tints), by biome byte.
var water_factors := PackedColorArray()
var dirty := false
var biomes_dirty := false
## Columns a thing set down roofs over (a greenhouse, Props): Vector2i(x, z) -> the roof's
## level plus one, as the map's r, kept when the column's cells change.
var covers := {}
## The chunk each slot was last filled from (slot -> key). A chunk SLOTS chunks away
## takes the same texels, and a chunk the player changed (a base) is kept while the player
## is far (WorldGen.forget), so it is not made again on the way back: the streamer fills it
## anew when it shows it and the slot holds another place's columns (owns; ChunkStreamer
## _check_roof). Before it the base kept that place's roofs, caves and crowns: no snow on
## its land, fallen leaves on a house's floor (player's report 2026-12-22).
var owners := {}
## The chunks with room under their tops that were filled while a chunk beside them was not there yet, each with its
## rooms and solid cells (Eaves.open_aside): their columns under eaves are worked out again once all are (_fill_eaves).
var eaves_wait := {}
## The chunks with columns under eaves the outside comes in through: the eaves may go on into a chunk beside.
var eaves_in := {}
## Whether a window or a shut door stands in a cell (Vector3i), which keeps the fog out of a room (Props).
var shut := Callable()


## An empty map, to be filled chunk by chunk.
func prepare(_w = null) -> void:
	image = Image.create_empty(WRAP, WRAP, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(image)
	PixelTextures.set_global("roof_map", texture)
	RenderingServer.global_shader_parameter_set("wrap_size", Vector2(WRAP, WRAP) * 0.5)
	low_image = Image.create_empty(LOW_SIZE, LOW_SIZE, false, Image.FORMAT_RGBA8)
	low_texture = ImageTexture.create_from_image(low_image)
	PixelTextures.set_global("ground_low", low_texture)
	biome_image = Image.create_empty(WRAP, WRAP, false, Image.FORMAT_RGB8)
	biome_image.fill(Color(1, 1, 0))
	hot_cols.clear()
	owners.clear()
	eaves_wait.clear()
	eaves_in.clear()
	biome_texture = ImageTexture.create_from_image(biome_image)
	PixelTextures.set_global("biome_map", biome_texture)
	GroundShift.prepare(tints())
	water_factors = _water_factors()


## The factors of the loaded biomes' tints (see Biomes.tints): what turns a material's
## own colour into the biome's, channel by channel, over 4 (the shaders blend in sRGB:
## factors taken in linear colour came out far too strong, 2026-11-01).
static func tints() -> Image:
	var img := Image.create_empty(TINT_MATERIALS, TINT_BIOMES, false, Image.FORMAT_RGBA8)
	img.fill(Color(NO_TINT, NO_TINT, NO_TINT, 0.0))
	for b in mini(Biomes.RECORDS.size(), TINT_BIOMES - 1):
		img.set_pixel(Mat.GRASS, b, Color(NO_TINT, NO_TINT, NO_TINT, Biomes.marks(b) / 255.0))
		var named: Dictionary = Biomes.tints(b)
		for m: int in named:
			if m >= TINT_MATERIALS:
				continue
			var own: Color = WATER_SHALLOW if m == Mat.WATER else PixelTextures.tint(m)
			var want: Color = named[m]
			img.set_pixel(m, b, Color(_factor(want.r, own.r), _factor(want.g, own.g), _factor(want.b, own.b), img.get_pixel(m, b).a))
	return img


## Biome b's tint of water as a factor of its own colour (1 where it has none).
static func _water_factors() -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(TINT_BIOMES)
	out.fill(Color(1, 1, 1))
	for b in mini(Biomes.RECORDS.size(), TINT_BIOMES - 1):
		var want = Biomes.tints(b).get(Mat.WATER)
		if want is Color:
			out[b] = Color(want.r / WATER_SHALLOW.r, want.g / WATER_SHALLOW.g, want.b / WATER_SHALLOW.b)
	return out


static func _factor(want: float, own: float) -> float:
	return clampf(want / maxf(own, 0.01) * NO_TINT, 0.0, 1.0)


## The map of every chunk kept, at once (tools).
func build(w) -> void:
	prepare()
	for key: Vector2i in w.chunks:
		fill_chunk(w, key)
	flush()


## The slot of the map chunk `key`'s columns lie in.
static func slot(key: Vector2i) -> Vector2i:
	return Vector2i(key.x & (SLOTS - 1), key.y & (SLOTS - 1))


## Whether the map holds chunk `key`'s columns now, not those of a chunk SLOTS chunks away.
func owns(key: Vector2i) -> bool:
	return owners.get(slot(key), null) == key


## Whether fallen leaves may lie in autumn on top of cell `c`, as world.gdshader lays them: under the crown of a tree that
## sheds them, with nothing else over it.
func leafy(c: Vector3i) -> bool:
	if not owns(WorldData.chunk_key(c.x, c.z)):
		return false
	var at := image.get_pixel(c.x & MASK, c.z & MASK)
	return at.g8 >= CROWN and at.r8 == c.y + 1


## Fills the columns of chunk `key` straight from its masks (see WorldData.roof_level);
## an absent chunk leaves them open.
func fill_chunk(w, key: Vector2i) -> void:
	owners[slot(key)] = key
	var n: int = w.CHUNK
	var data := PackedByteArray()
	data.resize(n * n * 4)
	var c = w.chunks.get(key)
	var hot := PackedInt32Array()
	var rooms := PackedInt64Array()
	var solid := PackedInt64Array()
	if c != null:
		var air: PackedInt64Array = c.air
		var water: PackedInt64Array = c.water
		var leaf: PackedInt64Array = c.leaf
		var sloped: PackedInt64Array = c.sloped
		var cells: PackedByteArray = c.cells
		var all: int = w.all_bits
		var covered := not covers.is_empty()
		var fallen := _litter(w, key, leaf)
		rooms.resize(n * n)
		solid.resize(n * n)
		for col in n * n:
			solid[col] = ~(air[col] | leaf[col]) & all
			# (No room in a column solid from its top down, as most are.)
			if solid[col] & (solid[col] + 1) != 0:
				rooms[col] = Eaves.room(air[col] | leaf[col], all)
			var top: int = w.top_level(solid[col])
			data[col * 4] = w.top_level(~(air[col] | water[col] | leaf[col]) & all) + 1
			if covered:
				data[col * 4] = maxi(data[col * 4], covers.get(Vector2i(key.x * n + col % n, key.y * n + col / n), 0))
			data[col * 4 + 1] = fallen[col] * CROWN | (top_bits(cells[(top << WorldData.LAYER_SHIFT) | col], sloped[col], top) if top >= 0 else 0)
			data[col * 4 + 2] = top + 1
			if top >= 0 and Mat.shader_bits[cells[(top << WorldData.LAYER_SHIFT) | col]] >> Mat.GLOW_SHIFT & 15 != 0:
				hot.append(col)
			data[col * 4 + 3] = 255 if top >= 0 and water[col] & (1 << top) else deep_code(c, col, top)
	image.blit_rect(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, data),
		Rect2i(0, 0, n, n), Vector2i((key.x * n) & MASK, (key.y * n) & MASK))
	dirty = true
	_fill_eaves(w, key, rooms, solid)
	var lows := PackedByteArray()
	var m := n / LOW
	lows.resize(m * m * 4)
	var tops := PackedInt32Array()
	tops.resize(LOW * LOW)
	for i in m * m:
		for k in LOW * LOW:
			tops[k] = data[(((i / m) * LOW + k / LOW) * n + (i % m) * LOW + k % LOW) * 4 + 2]
		lows[i * 4] = low_mean(tops)
	_water_tints(w, key, c, data, lows)
	low_image.blit_rect(Image.create_from_data(m, m, false, Image.FORMAT_RGBA8, lows),
		Rect2i(0, 0, m, m), Vector2i(((key.x * n) & MASK) / LOW, ((key.y * n) & MASK) / LOW))
	if c != null:
		# A chunk whose lava changed warms the chunks beside it too.
		var was: PackedInt32Array = hot_cols.get(key, PackedInt32Array())
		if hot.is_empty():
			hot_cols.erase(key)
		else:
			hot_cols[key] = hot
		_fill_biomes(w, key)
		if hot != was:
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if (dx != 0 or dz != 0) and w.chunks.has(key + Vector2i(dx, dz)):
						_fill_biomes(w, key + Vector2i(dx, dz))


## The codes of the columns under eaves (Eaves) in chunk `key`, just filled (`rooms` and `solid` its columns' for
## Eaves.open_aside), and in the chunks beside it that waited for it.
func _fill_eaves(w, key: Vector2i, rooms: PackedInt64Array, solid: PackedInt64Array) -> void:
	eaves_wait.erase(key)
	eaves_in.erase(key)
	if rooms.count(0) < rooms.size():
		_eaves_of(w, key, rooms, solid)
		if not _all_beside(w, key):
			eaves_wait[key] = [rooms, solid]
	if eaves_wait.is_empty():
		return
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var by := key + Vector2i(dx, dz)
			if by != key and eaves_wait.has(by) and _all_beside(w, by):
				var kept: Array = eaves_wait[by]
				eaves_wait.erase(by)
				if owns(by):
					_eaves_of(w, by, kept[0], kept[1])


## Works out the eaves of chunk `key`: the outside comes in here, or in a chunk beside and on into this one.
func _eaves_of(w, key: Vector2i, rooms: PackedInt64Array, solid: PackedInt64Array) -> void:
	var land := Rect2i(key * w.CHUNK, Vector2i.ONE * w.CHUNK)
	if Eaves.open_aside(w, key, rooms, solid):
		eaves_in[key] = true
		_put_eaves(w, land.grow(Eaves.REACH))
		return
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if eaves_in.has(key + Vector2i(dx, dz)):
				_put_eaves(w, land)
				return


static func _all_beside(w, key: Vector2i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if not w.chunks.has(key + Vector2i(dx, dz)):
				return false
	return true


## A door or a window in columns `cols` of world `w` came, went or swung: the fog goes in there now, or no more
## (`closed`: the `shut` to ask from now on).
func let_air(w, closed: Callable, cols: Rect2i) -> void:
	shut = closed
	if image != null:
		_put_eaves(w, cols.grow(Eaves.REACH))


## Puts the codes of the columns under eaves in `area` (cells) into the map's a, where no water nor shore holds it.
func _put_eaves(w, area: Rect2i) -> void:
	var found := Eaves.codes(w, area, shut)
	for at: Vector2i in found:
		if not owns(WorldData.chunk_key(at.x, at.y)):
			continue
		var px := image.get_pixel(at.x & MASK, at.y & MASK)
		if px.a8 == 0 or Eaves.is_code(px.a8):
			if px.a8 != found[at]:
				px.a8 = found[at]
				image.set_pixel(at.x & MASK, at.y & MASK, px)
				dirty = true


## How far round molten rock (cells) the snow melts: all of it a cell round, thinning out
## to none HOT_REACH cells away (b of the biome map; world.gdshader).
const HOT_REACH := 3


## Fills the biome map's columns of chunk `key`: its biomes, its frost and the warmth of the
## lava in it and in the chunks beside (hot_cols). The warmth is a distance over the chunk
## with a margin of HOT_REACH, in two chamfer passes: a pool of lava costs no more than one cell.
func _fill_biomes(w, key: Vector2i) -> void:
	var c = w.chunks.get(key)
	if c == null or not owns(key):
		return
	var n: int = w.CHUNK
	var r := HOT_REACH
	var side := n + 2 * r
	var far := PackedFloat32Array()
	var any := false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cols: PackedInt32Array = hot_cols.get(key + Vector2i(dx, dz), PackedInt32Array())
			for col in cols:
				var gx := col % n + dx * n + r
				var gz := col / n + dz * n + r
				if gx < 0 or gz < 0 or gx >= side or gz >= side:
					continue
				if not any:
					any = true
					far.resize(side * side)
					far.fill(r + 1.0)
				far[gz * side + gx] = 0.0
	if any:
		for i in side * side:
			var gx := i % side
			if gx > 0:
				far[i] = minf(far[i], far[i - 1] + 1.0)
			if i >= side:
				far[i] = minf(far[i], far[i - side] + 1.0)
				if gx > 0:
					far[i] = minf(far[i], far[i - side - 1] + 1.41)
				if gx < side - 1:
					far[i] = minf(far[i], far[i - side + 1] + 1.41)
		for i in range(side * side - 1, -1, -1):
			var gx := i % side
			if gx < side - 1:
				far[i] = minf(far[i], far[i + 1] + 1.0)
			if i < side * (side - 1):
				far[i] = minf(far[i], far[i + side] + 1.0)
				if gx < side - 1:
					far[i] = minf(far[i], far[i + side + 1] + 1.41)
				if gx > 0:
					far[i] = minf(far[i], far[i + side - 1] + 1.41)
	var data := PackedByteArray()
	data.resize(3 * n * n)
	for i in n * n:
		data[3 * i] = c.biome[i]
		data[3 * i + 1] = c.frost[i]
		if any:
			var d := far[(i / n + r) * side + i % n + r]
			data[3 * i + 2] = int(clampf(1.0 - (d - 1.0) / r, 0.0, 1.0) * 255.0)
	biome_image.blit_rect(Image.create_from_data(n, n, false, Image.FORMAT_RGB8, data),
		Rect2i(0, 0, n, n), Vector2i((key.x * n) & MASK, (key.y * n) & MASK))
	biomes_dirty = true


## The trees round chunk `key` whose crowns can reach it, packed: x, z, the kind of leaves (0: it keeps them).
static func _shedders(w, key: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n: int = w.CHUNK
	var land := Rect2i(key * n, Vector2i(n, n)).grow(LITTER_REACH)
	for z in range(key.y - 1, key.y + 2):
		for x in range(key.x - 1, key.x + 2):
			for col: Vector2i in w.tree_chunks.get(Vector2i(x, z), {}):
				var species: int = w.trees.get(col, -1)
				if species >= 0 and species < Trees.SPECIES.size() and land.has_point(col):
					out.append(Vector3(col.x, col.y, _kind_of(species, col)))
	return out


## The kind of leaves the tree of `species` at `col` drops in autumn, 1..KINDS from red to yellow; 0: none.
static func _kind_of(species: int, col: Vector2i) -> int:
	var year := TreeVolumes.year_of(species, col)
	if year != TreeVolumes.YEAR_BARE and year != TreeVolumes.YEAR_DRY:
		return 0
	var own = Trees.autumn_colour(species)
	if not own is Color:
		return KIND_SHARED
	var hue: float = own.h * 360.0
	return 1 + roundi(clampf(inverse_lerp(HUES.x, HUES.y, hue - 360.0 if hue > 180.0 else hue), 0.0, 1.0) * (KINDS - 1))


## The kind of leaves at `at` (cells) of the nearest of `trees` (_shedders); of the season's shared colour with none near.
static func _kind_at(trees: PackedVector3Array, at: Vector2) -> int:
	var best := INF
	var kind := KIND_SHARED
	for t in trees:
		var d := (t.x - at.x) * (t.x - at.x) + (t.y - at.y) * (t.y - at.y)
		if d < best:
			best = d
			kind = int(t.z)
	return kind


## The kind of leaves lying in autumn on each column of chunk `key` (`leaf` its columns' crowns), 0 for none.
static func _litter(w, key: Vector2i, leaf: PackedInt64Array) -> PackedByteArray:
	var n: int = w.CHUNK
	var out := PackedByteArray()
	out.resize(n * n)
	if leaf.count(0) == n * n:
		return out
	var trees := _shedders(w, key)
	for z0 in range(0, n, LITTER_CELLS):
		for x0 in range(0, n, LITTER_CELLS):
			var kind := -1
			for z in range(z0, z0 + LITTER_CELLS):
				for x in range(x0, x0 + LITTER_CELLS):
					if leaf[z * n + x] == 0:
						continue
					if kind < 0:
						kind = _kind_at(trees, Vector2(key * n) + Vector2(x0, z0) + Vector2.ONE * (LITTER_CELLS - 1) * 0.5)
					out[z * n + x] = kind
	return out


## The bits of the roof map's g under the crown's (CROWN, _litter) for the column whose top is
## material `m` at level `top`, `sloped` its slope mask: NO_PUDDLE where no puddle
## stands on it after rain (a material that drains, a sloping top), as world.gdshader
## leaves it dry; SLOPED where the top slopes, as a shore's does down under water flush
## with the land (WaterMesher.shore_water), while a bank that keeps a sheer wall
## (WorldData.SHEER) or an islet stays a dry cube level with that water. The figures'
## mirrors (sprite_mirror.gdshader) look both up: they showed on such dry ground beside
## the water (thread «Исправить диагональный берег»).
static func top_bits(m: int, sloped: int, top: int) -> int:
	if sloped & (1 << top) != 0:
		return NO_PUDDLE | SLOPED
	if m < Mat.shader_bits.size() and Mat.shader_bits[m] & Mat.DRAINS != 0:
		return NO_PUDDLE
	return 0


## The roof map's a: WATER (255) over water; on land, where the top slopes on down a level into the cell below at some
## corner (a shore's slope under water a level lower, WorldData._update_deep), 1 + the sum of (h + 1) * 3^k over its
## corners k (NW, NE, SE, SW; h 1 high, 0 low, -1 going on down, as WorldData.corner_heights), at most 81, so the
## figures' mirrors know where the water lies over it (sprite_mirror.gdshader, deep_shore); under the edge of a roof the
## fog comes in under, Eaves' code; 0 elsewhere. Anything
## under WATER / 2 is land to the shaders.
const WATER := 255


static func deep_code(c, col: int, top: int) -> int:
	if top < 1 or c.sloped[col] & (1 << top) == 0:
		return 0
	var low: int = c.shapes[(top << WorldData.LAYER_SHIFT) | col] & 15
	var deep: int = c.shapes[((top - 1) << WorldData.LAYER_SHIFT) | col] & low
	if deep == 0:
		return 0
	var code := 1
	var k3 := 1
	for k in 4:
		code += (0 if deep & (1 << k) else (1 if low & (1 << k) else 2)) * k3
		k3 *= 3
	return code


## Refreshes the column of a changed cell.
func touch(w, cell: Vector3i) -> void:
	# A cell of a place whose slot shows another: it is filled whole when shown again.
	if image == null or not owns(WorldData.chunk_key(cell.x, cell.z)):
		return
	var top: int = w.top_level(~(w.air_col(cell.x, cell.z) | w.leaf_col(cell.x, cell.z)) & w.all_bits)
	var bits := 0
	if w.leaf_col(cell.x, cell.z) != 0:
		bits = _kind_at(_shedders(w, WorldData.chunk_key(cell.x, cell.z)), Vector2(cell.x, cell.z)) * CROWN
	var c = w.chunk_at(cell.x, cell.z)
	if top >= 0 and c != null:
		bits |= top_bits(w.get_cell(cell.x, top, cell.z), c.sloped[((cell.z & w.MASK) << w.SHIFT) | (cell.x & w.MASK)], top)
	var crown := bits / 255.0
	var water := 1.0 if top >= 0 and w.water_col(cell.x, cell.z) & (1 << top) else \
			(deep_code(c, ((cell.z & w.MASK) << w.SHIFT) | (cell.x & w.MASK), top) / 255.0 if c != null else 0.0)
	var r: int = maxi(w.roof_level(cell.x, cell.z) + 1, covers.get(Vector2i(cell.x, cell.z), 0))
	image.set_pixel(cell.x & MASK, cell.z & MASK, Color(r / 255.0, crown,
		(top + 1) / 255.0, water))
	dirty = true
	_put_eaves(w, Rect2i(cell.x, cell.z, 1, 1).grow(Eaves.REACH))
	var lx := (cell.x & MASK) / LOW
	var lz := (cell.z & MASK) / LOW
	var tops := PackedInt32Array()
	tops.resize(LOW * LOW)
	for k in LOW * LOW:
		tops[k] = roundi(image.get_pixel(lx * LOW + k % LOW, lz * LOW + k / LOW).b * 255.0)
	var was := low_image.get_pixel(lx, lz)
	was.r = low_mean(tops) / 255.0
	low_image.set_pixel(lx, lz, was)


## Roofs columns `cols` (Vector2i x, z) over at level `roof` (a greenhouse's top: no snow or rain
## under it), or, `roof` -1, takes that roof off them again; the world `w`'s own roofs stay.
func cover(w, cols: Array, roof: int) -> void:
	for c: Vector2i in cols:
		if roof < 0:
			covers.erase(c)
		else:
			covers[c] = roof + 1
		if image == null or not owns(WorldData.chunk_key(c.x, c.y)):
			continue
		var px := image.get_pixel(c.x & MASK, c.y & MASK)
		px.r = maxi(w.roof_level(c.x, c.y) + 1 if w != null else 0, covers.get(c, 0)) / 255.0
		image.set_pixel(c.x & MASK, c.y & MASK, px)
		dirty = true


## Fills g, b, a of the chunk's blocks in `lows` (RGBA, a texel per LOW by LOW columns)
## with the colour of their water, over 2: the mean over the columns whose top is water
## of their biome's water tint times their body's (SEA_TINT, RIVER_TINT, LAKE_TINT) and
## the slow shading of the place (_vary). A block with no water takes the mean of the
## blocks with water beside it in the chunk, else its biome's lake, so the filtering
## between texels does not pull a shore's water towards some other colour.
func _water_tints(w, key: Vector2i, c, data: PackedByteArray, lows: PackedByteArray) -> void:
	var n: int = w.CHUNK
	var m := n / LOW
	var sums: Array[Color] = []
	sums.resize(m * m)
	var counts := PackedInt32Array()
	counts.resize(m * m)
	# The biome of a block, for one with no water near it.
	var biomes := PackedInt32Array()
	biomes.resize(m * m)
	biomes.fill(TINT_BIOMES - 1)
	for i in m * m:
		sums[i] = Color(0, 0, 0)
	if c != null:
		for col in n * n:
			var b: int = c.biome[col]
			var block := ((col / n) / LOW) * m + (col % n) / LOW
			biomes[block] = b
			if data[col * 4 + 3] < WATER:
				continue
			var natural: int = c.natural[((data[col * 4 + 2] - 1) << WorldData.LAYER_SHIFT) | col]
			var body := SEA_TINT if natural & w.SEA_WATER else (RIVER_TINT if natural & w.RIVER_WATER else LAKE_TINT)
			sums[block] += water_factors[b] * body
			counts[block] += 1
	var x0: int = key.x * n
	var z0: int = key.y * n
	for i in m * m:
		var f: Color
		if counts[i] > 0:
			f = sums[i] / counts[i]
		else:
			var near := Color(0, 0, 0, 0)
			var k := 0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var bx := i % m + dx
					var bz := i / m + dz
					if bx >= 0 and bz >= 0 and bx < m and bz < m and counts[bz * m + bx] > 0:
						near += sums[bz * m + bx] / counts[bz * m + bx]
						k += 1
			if k > 0:
				f = near / k
			else:
				f = water_factors[biomes[i]] * LAKE_TINT
		f *= _vary(x0 + (i % m) * LOW + LOW / 2, z0 + (i / m) * LOW + LOW / 2)
		lows[i * 4 + 1] = clampi(roundi(f.r * 127.5), 0, 255)
		lows[i * 4 + 2] = clampi(roundi(f.g * 127.5), 0, 255)
		lows[i * 4 + 3] = clampi(roundi(f.b * 127.5), 0, 255)


## The slow shading of water at column x, z (see VARY_CELLS): the same wherever and
## whenever it is asked.
static func _vary(x: int, z: int) -> Color:
	var light := 1.0 + VARY_LIGHT * (_noise(x, z, 0) * 2.0 - 1.0)
	var hue := VARY_HUE * (_noise(x, z, 1) * 2.0 - 1.0)
	return Color(light, light * (1.0 + hue), light * (1.0 - hue))


## Value noise of column x, z on a lattice of VARY_CELLS cells, 0..1, smoothed between
## its points; `seed` picks one of its kinds.
static func _noise(x: int, z: int, seed: int) -> float:
	var gx := floori(float(x) / VARY_CELLS)
	var gz := floori(float(z) / VARY_CELLS)
	var fx := float(x) / VARY_CELLS - gx
	var fz := float(z) / VARY_CELLS - gz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a := lerpf(_hash(gx, gz, seed), _hash(gx + 1, gz, seed), fx)
	var b := lerpf(_hash(gx, gz + 1, seed), _hash(gx + 1, gz + 1, seed), fx)
	return lerpf(a, b, fz)


static func _hash(x: int, z: int, seed: int) -> float:
	var h := (x * 374761393 + z * 668265263 + seed * 2147483647) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFF) / 65535.0


## The height a block of columns stands for in ground_low: the top three quarters
## of the way up its tops, so a pit or a ditch through it does not pull it down, nor a
## trunk, a post or a wall standing in it lift it.
static func low_mean(tops: PackedInt32Array) -> int:
	var sorted := tops.duplicate()
	sorted.sort()
	return sorted[(sorted.size() * 3) / 4]


## Sends the changed map to the renderer; true when it did.
func flush() -> bool:
	if biomes_dirty:
		biomes_dirty = false
		biome_texture.update(biome_image)
	if not dirty:
		return false
	dirty = false
	texture.update(image)
	low_texture.update(low_image)
	return true
