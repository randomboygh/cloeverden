extends RefCounted
## What grows on the top of a ground cell: the plants drawn there (Foliage) are the ones
## cutting the grass gives (WorldActions), so both read them from here, from a hash of
## the cell and slow noises over the map. Grass grows in tiers that follow the ground's
## own patches (ground_patch, the noise that also tints the ground): bare dirt on the
## lowest spots, low sparse grass on thin ground, the ordinary tufts in between (the
## shader thins them further); and over them, by a slow noise of their own, wide meadows
## of tall grass, three tufts a cell, several chunks across, with wide lawns of dense low
## grass between them. Flowers and low herbs grow in clumps of their own; ears of dry grass
## stand in fields on flat fertile lowland and hardly anywhere else; reeds line the
## water, except on sand. In the shade of the crowns moss grows in patches on the forest
## floor and mushrooms in groups, and here and there groups of mushrooms that glow at
## night. A cell the player cut or sowed (WorldData.turf) changes what grows on it.

const Mat := preload("res://src/shared/content/materials.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Plant kinds, the rows of PixelTextures.build_plants and grass.gdshader: tufts from
## 0, then flowers, ears, reeds, herbs, low tufts, tall tufts, moss, mushrooms, glowing
## mushrooms, the spores that rise from those at night and their glow (drawn only, see
## Foliage), and last the low dense carpets of a moss ground (moss_ground, new worlds' woods)
## and of the moss on stone.
const FLOWER := 4
const EAR := 8
const REED := 10
const HERB := 12
const LOW := 14
const TALL := 18
const MOSS := 22
const MUSHROOM := 24
const GLOW := 26
const SPORE := 28
const HALO := 29
## The carpet of a moss ground: blades one or two texels high, three cards a cell; and the
## carpet of the moss on stone tops (stone_moss), of its own shade, four cards a cell (the
## shader keeps the cards on the moss's patches).
const CARPET := 30
const CARPET_CARDS := 3
const STONE_CARPET := 32
const STONE_CARPET_CARDS := 4
## The plants the mods bring with their own pictures (Plants.CUSTOM) take the kinds
## from here on, a kind per frame: CUSTOM + the plant's `first` + the frame.
const CUSTOM := 34
## Grass tiers by the patch noise.
const BARE_TIER := 0
const LOW_TIER := 1
const MID_TIER := 2
const TALL_TIER := 3
## A dense lawn of low grass, two or three tufts a cell (see MEADOW_TALL).
const LAWN_TIER := 4
## What a world laid out by hand (WorldData.grows) makes grow on a column whatever the
## noises say: a field of ears, moss, moss with mushrooms, moss with glowing mushrooms,
## nothing; from GROW_PLANT on one plant alone, the plant of that place in the load
## order (Plants.BY_ID) at GROW_PLANT + its index.
const GROW_EARS := 1
const GROW_MOSS := 2
const GROW_MUSHROOMS := 3
const GROW_GLOW := 4
const GROW_NONE := 5
const GROW_PLANT := 16
## Salt of the hash that tells which cells beside a trunk grow its mushrooms (at_trunk).
const TRUNK_SALT := Vector3i(0, 4099, 0)
## The same for the plants over ore (_over_ore).
const ORE_SALT := Vector3i(0, 6151, 0)
## Salt of the hash of the plants a rare phenomenon brings (_bloom).
const BLOOM_SALT := Vector3i(0, 7919, 0)
## A stump holding more than this many cells round its middle (WorldData.trunk_hold) grows its mushrooms two cells
## off too (trunk_way).
const THICK_STUMP := 1.5
## Flowers grow in clumps where the flower noise is above FLOWER_CLUMP: on most cells
## at its rim, two to a cell more and more toward its heart (FLOWER_HEART above the
## rim); a lone flower outside on FLOWERS_APART of the cells.
const FLOWER_CLUMP := 0.42
const FLOWER_HEART := 0.15
const FLOWERS_APART := 0.004
## How far from a crown the plants of the woods (`grows: woods`) still come out onto open
## grass, in cells.
const WOODS_EDGE := 3
const WOODS_PROBES: Array[Vector2i] = [Vector2i(WOODS_EDGE, 0), Vector2i(-WOODS_EDGE, 0), Vector2i(0, WOODS_EDGE),
	Vector2i(0, -WOODS_EDGE), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]
## Lowland for ears: this many levels above the sea at most.
const FERTILE_LEVELS := 10
## The meadow noise (meadow_noise, about 140 cells from one meadow to the next): tall
## grass above MEADOW_TALL, a dense lawn of low grass below -MEADOW_TALL, a tenth of the
## ground each, in patches two to three chunks wide.
const MEADOW_FREQ := 0.007
const MEADOW_TALL := 0.35
## A tall meadow is a height map of the meadow noise (meadow_level): 0 where the noise is
## MEADOW_EDGE, 1 where it is MEADOW_FULL (about a tenth of the meadows' ground): only
## tall tufts at 1, tall and middling half and half at 0.8, only middling at 0.6,
## middling and low half and half at 0.4, only low at 0.2 (TALL_HEIGHTS, shares of the
## full height), and below MEADOW_SPARSE low tufts on fewer and fewer cells, down to
## none but the ground's own tufts at 0; a meadow rises smoothly from its rim to its
## heart.
const MEADOW_EDGE := 0.27
const MEADOW_FULL := 0.5
const MEADOW_SPARSE := 0.2
## The level where a meadow is all middling tufts (see MEADOW_EDGE).
const MEADOW_MIDDLE := 0.6
const TALL_HEIGHTS: Array[float] = [0.45, 0.7, 1.0]
## Fields of ears: large (two to three chunks of the noise, broken up by what is not flat
## fertile lowland) and rare, a few in a square of a thousand cells.
const EAR_FREQ := 0.005
const EAR_FIELD := 0.45

## Meadows of tall grass, clumps of flowers and herbs and the fields of ears: slow
## noises over the map.
static var meadow_noise: FastNoiseLite
static var flower_noise: FastNoiseLite
static var herb_noise: FastNoiseLite
static var ear_noise: FastNoiseLite
## Above this ground patch (salt 21, see ground_patch) the tops of stone are mossy,
## as world.gdshader draws them.
const STONE_MOSS := 0.66
## Patches of moss and the places where mushrooms and glowing mushrooms come up in groups.
static var moss_noise: FastNoiseLite
static var mushroom_noise: FastNoiseLite
static var glow_noise: FastNoiseLite
## The drifts of the plants a rare phenomenon brings (_bloom), each its seed and the cells it waves over: wide, middle
## and small ones (a drift's `size` in phenomena.yaml, in the order of BLOOM_SIZES), and how thick they stand.
const BLOOM_SIZES := ["wide", "middle", "small"]
const BLOOM_WAVES: Array[Vector2i] = [Vector2i(9101, 30), Vector2i(9102, 22), Vector2i(9103, 9), Vector2i(9100, 21)]
## Where that last noise goes from the gaps between them to their thick, and how far a plant may stand past the edge of
## its drift (so the edges are ragged).
const BLOOM_GAP := -0.5
const BLOOM_THICK := -0.12
const BLOOM_FRAY := 0.05
static var bloom_noises: Array[FastNoiseLite] = []
## The clumps of each custom plant that grows in clumps: id -> noise.
static var custom_noises := {}
## The tileable noise of the ground patches, the clouds and the water's ripples (see
## PixelTextures.build_cloud_noise), kept so scripts read the same patches the shaders do.
static var cloud_image: Image
static var _cloud_values := PackedFloat32Array()


static func _fields() -> void:
	if flower_noise != null:
		return
	meadow_noise = _field_noise(20, MEADOW_FREQ)
	flower_noise = _field_noise(21, 0.06)
	herb_noise = _field_noise(22, 0.12)
	ear_noise = _field_noise(23, EAR_FREQ)
	moss_noise = _field_noise(24, 0.08)
	mushroom_noise = _field_noise(25, 0.16)
	glow_noise = _field_noise(26, 0.11)
	for wave in BLOOM_WAVES:
		bloom_noises.append(_field_noise(wave.x, 1.0 / wave.y))


static func _field_noise(seed: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	return n


## The cloud noise image (see cloud_image), made on first use.
static func cloud_noise() -> Image:
	if cloud_image == null:
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.02
		noise.fractal_octaves = 3
		cloud_image = noise.get_seamless_image(128, 128)
	return cloud_image


## The cloud noise at `uv` (wrapping), bilinear like the shaders' sampler.
static func cloud_sample(uv: Vector2) -> float:
	if _cloud_values.is_empty():
		# The pixels' values read once (get_pixel makes a Color each time): every grass
		# cell of a chunk's plants samples them eight times (see tier_at).
		var img := cloud_noise()
		_cloud_values.resize(img.get_width() * img.get_height())
		for y in img.get_height():
			for x in img.get_width():
				_cloud_values[y * img.get_width() + x] = img.get_pixel(x, y).r
	var v := _cloud_values
	const N := 128
	var p := Vector2(fposmod(uv.x, 1.0), fposmod(uv.y, 1.0)) * N - Vector2(0.5, 0.5)
	var x0 := floori(p.x)
	var y0 := floori(p.y)
	var fx := p.x - x0
	var fy := p.y - y0
	var xa := posmod(x0, N)
	var xb := posmod(x0 + 1, N)
	var ya := posmod(y0, N) * N
	var yb := posmod(y0 + 1, N) * N
	return lerpf(lerpf(v[ya + xa], v[ya + xb], fx), lerpf(v[yb + xa], v[yb + xb], fx), fy)


## The ground patch noise at a world position, the same as `ground_patch` in
## common.gdshaderinc: lush islands near 1, bare dirt under 0.2.
static func ground_patch(xz: Vector2, salt := 0.0) -> float:
	var t := (xz * 16.0).floor() / 16.0
	var a := cloud_sample(t / 23.0 + Vector2(salt * 0.37, salt * 0.61))
	var b := cloud_sample(t / 7.0 + Vector2(salt * 0.71, 0.5 + salt * 0.13))
	return clampf((a - 0.5) + (b - 0.5) * 0.45 + 0.5, 0.0, 1.0)


## Grass tier of a column: tall meadows and dense lawns by a slow noise of their own, so
## they come as whole fields that the small patches do not break up and never repeat the
## way the tiled patches do, a tall meadow thinning out at its rim (MEADOW_SPARSE); bare and low by the patch noise at the middle of the cell
## (the same noise that tints the ground), bare spots also inside a lawn.
static func tier_at(x: int, z: int) -> int:
	_fields()
	var meadow := meadow_noise.get_noise_2d(x, z)
	var level := _level(meadow)
	if level > 0.0 and (level >= MEADOW_SPARSE or posmod(hash(Vector2i(x, z)), 1024) / 1024.0 < level / MEADOW_SPARSE):
		return TALL_TIER
	var patch := ground_patch(Vector2(x + 0.5, z + 0.5) * CELL)
	if patch < 0.2:
		return BARE_TIER
	if meadow < -MEADOW_TALL:
		return LAWN_TIER
	return LOW_TIER if patch < 0.38 else MID_TIER


## How far into a tall meadow column x, z lies, 0..1 (see MEADOW_EDGE).
static func meadow_level(x: int, z: int) -> float:
	_fields()
	return _level(meadow_noise.get_noise_2d(x, z))


static func _level(meadow: float) -> float:
	return clampf((meadow - MEADOW_EDGE) / (MEADOW_FULL - MEADOW_EDGE), 0.0, 1.0)


## The height of the `k`th tall tuft of column x, z at meadow `level`, as a share of
## its full height: one of TALL_HEIGHTS, the two nearest the level mixed by a hash, the
## nearer the likelier (see MEADOW_EDGE).
static func tall_height(level: float, x: int, z: int, k: int) -> float:
	if level <= MEADOW_SPARSE:
		return TALL_HEIGHTS[0]
	var d := posmod(hash(Vector3i(x, z, k)), 1024) / 1024.0
	if level < MEADOW_MIDDLE:
		return TALL_HEIGHTS[1] if d < (level - MEADOW_SPARSE) / (MEADOW_MIDDLE - MEADOW_SPARSE) else TALL_HEIGHTS[0]
	return TALL_HEIGHTS[2] if d < (level - MEADOW_MIDDLE) / (1.0 - MEADOW_MIDDLE) else TALL_HEIGHTS[1]


## How far into a clump of flowers column x, z lies: 0 outside, a little above 0 at its
## rim, 1 at its heart (see FLOWER_CLUMP); whether flowers grow there also takes grass
## (see kinds). Butterflies and the like can look for flowers by it.
static func flower_clump(x: int, z: int) -> float:
	_fields()
	var f := flower_noise.get_noise_2d(x, z)
	if f <= FLOWER_CLUMP:
		return 0.0
	return clampf((f - FLOWER_CLUMP) / FLOWER_HEART, 0.01, 1.0)


## True in a field of ears: fertile ground is flat grass on the lowland with no crown
## over it, and fields lie where the ear noise is high.
static func ear_field_at(w, x: int, y: int, z: int, near: Around = null) -> bool:
	_fields()
	if y > w.sea_level + FERTILE_LEVELS or _leaf(w, near, x, z) != 0:
		return false
	return ear_noise.get_noise_2d(x, z) > EAR_FIELD


## The column masks round the columns x0..x1, z0..z1 (ends exclusive) that `kinds` looks at for each of their tops,
## copied once for a chunk's plants (Foliage.Job) and read as arrays: as many columns more on each side as the woods'
## edge (WOODS_EDGE) and the plants near water (`near_water`) look. The same values as the world's own
## (WorldData.water_col, leaf_col, log_col, biome_at), so the plants are the same with it or without (optimization
## row 11, WORLD-3A: a top's look round for water, up to 40 of the world's lookups, was most of its mods' plants).
## It belongs to its job: copied when the job starts, never shared or filled later.
class Around extends RefCounted:
	var x0: int
	var z0: int
	var x1: int
	var z1: int
	var wide: int
	var water := PackedInt64Array()
	var leaf := PackedInt64Array()
	var logs := PackedInt64Array()
	var biome := PackedByteArray()
	## near_water reach -> the index steps of its probes (see _near_water), in the order the world's lookups take.
	var probes := {}
	## 1 on the columns a trunk stands beside, one or two columns off along x or z: only there trunk_way looks.
	var by_logs := PackedByteArray()
	## The fairy rings (fairy_ring) of the squares the job's columns lie in.
	var rings: Array[Vector3] = []
	## The ores the plants over ore ask for (_veins) in each chunk they were asked in, by its key.
	var veins := {}

	## Index of column x, z, or -1 when it lies outside.
	func at(x: int, z: int) -> int:
		if x < x0 or x >= x1 or z < z0 or z >= z1:
			return -1
		return (z - z0) * wide + x - x0


static func around(w, x0: int, z0: int, x1: int, z1: int) -> Around:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	var pad := maxi(WOODS_EDGE, _most_reach)
	var a := Around.new()
	a.x0 = x0 - pad
	a.z0 = z0 - pad
	a.x1 = x1 + pad
	a.z1 = z1 + pad
	a.wide = a.x1 - a.x0
	var none := PackedInt64Array()
	none.resize(WorldData.CHUNK)
	var no_biome := PackedByteArray()
	no_biome.resize(WorldData.CHUNK)
	no_biome.fill(WorldData.NO_BIOME)
	for z in range(a.z0, a.z1):
		var lz := (z & WorldData.MASK) << WorldData.SHIFT
		var x := a.x0
		while x < a.x1:
			var c: WorldData.Chunk = w.chunk_at(x, z)
			var b := mini(a.x1, (x | WorldData.MASK) + 1)
			if c == null:
				var gap := none.slice(0, b - x)
				a.water.append_array(gap)
				a.leaf.append_array(gap)
				a.logs.append_array(gap)
				a.biome.append_array(no_biome.slice(0, b - x))
			else:
				var from := lz | (x & WorldData.MASK)
				var to := from + b - x
				a.water.append_array(c.water.slice(from, to))
				a.leaf.append_array(c.leaf.slice(from, to))
				a.logs.append_array(c.logs.slice(from, to))
				a.biome.append_array(c.biome.slice(from, to))
			x = b
	for r: Array in _rules:
		var reach: int = r[5]
		if reach > 0 and not a.probes.has(reach):
			var steps := PackedInt32Array()
			for k in range(1, reach + 1):
				for d: Vector2i in NEAR_WAYS:
					steps.append(d.y * k * a.wide + d.x * k)
			a.probes[reach] = steps
	a.by_logs.resize(a.logs.size())
	for i in a.logs.size():
		if a.logs[i] != 0:
			for step: int in [-2 * a.wide, -a.wide, -2, -1, 1, 2, a.wide, 2 * a.wide]:
				if i + step >= 0 and i + step < a.by_logs.size():
					a.by_logs[i + step] = 1
	for gz in range(floori(float(z0) / RING_GRID), floori(float(z1 - 1) / RING_GRID) + 1):
		for gx in range(floori(float(x0) / RING_GRID), floori(float(x1 - 1) / RING_GRID) + 1):
			var ring := fairy_ring(gx * RING_GRID, gz * RING_GRID)
			if ring.z > 0.0:
				a.rings.append(ring)
	return a


## The leaves over column x, z (WorldData.leaf_col), from `near` when it holds the column.
static func _leaf(w, near: Around, x: int, z: int) -> int:
	if near != null:
		var i := near.at(x, z)
		if i >= 0:
			return near.leaf[i]
	return w.leaf_col(x, z)


## The plants growing on ground cell x, y, z of material `m` (with air above), as kinds,
## drawn from `rng` seeded by the cell; `flat` when the cell is a whole level top.
static func kinds(w, x: int, y: int, z: int, m: int, flat: bool, rng: RandomNumberGenerator, near: Around = null) -> Array[int]:
	var out: Array[int] = []
	if m == Mat.GRASS and w.grows.is_valid():
		var grow: int = w.grows.call(x, z)
		if grow != 0:
			_grown(grow, out, rng)
			return loaded(out)
	if m == Mat.STONE:
		if stone_moss(w, x, y, z):
			for k in STONE_CARPET_CARDS:
				out.append(STONE_CARPET + rng.randi_range(0, 1))
		return loaded(out)
	var shaded := _leaf(w, near, x, z) != 0
	if m == Mat.MOSS_GROUND and m >= 0:
		for k in CARPET_CARDS:
			out.append(CARPET + rng.randi_range(0, 1))
		if shaded:
			_forest_floor(x, z, out, rng)
		_by_trunk(w, x, y, z, out, near)
		return loaded(out)
	if m == Mat.MYCELIUM and m >= 0:
		_fields()
		_cave_floor(x, z, out, rng)
		return loaded(out)
	var tier := BARE_TIER
	if m == Mat.GRASS:
		_fields()
		tier = tier_at(x, z)
		if tier == TALL_TIER:
			for k in 3:
				out.append(TALL + rng.randi_range(0, 3))
		elif tier == LOW_TIER:
			if rng.randf() < 0.65:
				out.append(LOW + rng.randi_range(0, 3))
		elif tier == LAWN_TIER:
			for k in (2 if rng.randf() < 0.6 else 3):
				out.append(LOW + rng.randi_range(0, 3))
		elif tier == MID_TIER:
			# No tuft on a quarter of the cells and two on another quarter, so
			# the ground shows between them before the shader thins the meadows.
			var roll := rng.randf()
			for k in (0 if roll < 0.25 else (1 if roll < 0.75 else 2)):
				out.append(rng.randi_range(0, 3))
		if tier != BARE_TIER:
			# Flowers and herbs in clumps, dense inside and nearly absent outside.
			var clump := flower_clump(x, z)
			var flowers := 0.75 + 0.25 * clump if clump > 0.0 else FLOWERS_APART
			var herbs := 0.7 if herb_noise.get_noise_2d(x, z) > 0.35 else 0.04
			var extra := rng.randf()
			if extra < flowers:
				out.append(FLOWER + rng.randi_range(0, 3))
				if rng.randf() < clump * 0.8:
					out.append(FLOWER + rng.randi_range(0, 3))
			elif extra < flowers + herbs:
				out.append(HERB + rng.randi_range(0, 1))
		if tier != TALL_TIER and flat and not shaded and ear_field_at(w, x, y, z, near):
			# A field of ears, with a lone ear here and there outside it.
			for k in rng.randi_range(1, 2):
				out.append(EAR + rng.randi_range(0, 1))
		elif tier == MID_TIER and flat and rng.randf() < 0.01:
			out.append(EAR + rng.randi_range(0, 1))
		if Plants.RING_INDEX >= 0 and _on_ring(x, z, near):
			_one_plant(Plants.RING_INDEX, out, rng)
		elif shaded:
			_forest_floor(x, z, out, rng)
	# Reeds line grassy and muddy banks, not the sand of a beach.
	var by_water: bool = m != Mat.BEACH and _by_water(w, x, y, z, near)
	if by_water and rng.randf() < (0.7 if m == Mat.GRASS else 0.4):
		for k in rng.randi_range(1, 2):
			out.append(REED + rng.randi_range(0, 1))
	if not Plants.CUSTOM.is_empty():
		_custom(w, x, y, z, m, tier, shaded, by_water, out, rng, near)
	if m == Mat.GRASS:
		if not Plants.OVER_ORE.is_empty():
			_over_ore(w, x, y, z, out, near)
		if not w.phenomena.is_empty() and tier != BARE_TIER:
			_bloom(w, x, y, z, tier, out, near)
		_by_trunk(w, x, y, z, out, near)
	return loaded(out)


## The plants that grow only on grass over ore (Plants.OVER_ORE: copperwort over copper, rustwort over iron), added
## to `out`: each on its `cover` of the cells with one of its ores at most its `ore_depth` cells under the top y, the
## cells as they are now (dug out, the vein no longer shows). Rolled by the cell's own hash, not `rng`, so the other
## plants of the cell stay where they were before these were loaded.
static func _over_ore(w, x: int, y: int, z: int, out: Array[int], near: Around) -> void:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	var c = w.chunk_at(x, z)
	if c == null:
		return
	var col := ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)
	var under := (1 << y) - 1
	var veins: Array[PackedInt64Array] = []
	if near != null:
		# A chunk's veins are looked for once a job, not cell by cell under each of its tops.
		if not near.veins.has(c.key):
			near.veins[c.key] = _veins(c)
		veins = near.veins[c.key]
		if veins[-1][col] & under == 0:
			return
	for i in _ore_rules.size():
		var r: Array = _ore_rules[i]
		var deepest := maxi(0, y - r[4])
		var levels: int = veins[i][col] if near != null else _vein_under(c.cells, col, r[3], deepest, y)
		if levels & under & ~((1 << deepest) - 1) == 0:
			continue
		var h := hash(Vector3i(x, y, z) + ORE_SALT * (i + 1))
		if float(h % 10007) / 10007.0 < r[2] and _in_biomes(w, x, z, r[5], near):
			out.append(CUSTOM + r[0] + (h >> 16) % r[1])


## The veins of chunk `c`: for each of _ore_rules the levels (a bit each) of its ores in every column, and last those of
## all of them together.
static func _veins(c) -> Array[PackedInt64Array]:
	var out: Array[PackedInt64Array] = []
	var all := PackedInt64Array()
	all.resize(WorldData.LAYER)
	var cells: PackedByteArray = c.cells
	for r: Array in _ore_rules:
		var cols := PackedInt64Array()
		cols.resize(WorldData.LAYER)
		for m: int in r[3]:
			var i := cells.find(m)
			while i >= 0:
				var bit := 1 << (i >> WorldData.LAYER_SHIFT)
				cols[i & (WorldData.LAYER - 1)] |= bit
				all[i & (WorldData.LAYER - 1)] |= bit
				i = cells.find(m, i + 1)
		out.append(cols)
	out.append(all)
	return out


## The highest level from `from` up to `to` (exclusive) of column `col` holding one of `ores`, as its bit, 0 for none.
static func _vein_under(cells: PackedByteArray, col: int, ores: PackedByteArray, from: int, to: int) -> int:
	for k in range(to - 1, from - 1, -1):
		if ores.has(cells[(k << WorldData.LAYER_SHIFT) | col]):
			return 1 << k
	return 0


## The plants of the rare phenomena that run (WorldData.phenomena: the steppe in bloom), added to `out` on the open
## grass of their biomes, in drifts (`phenomena` in phenomena_schema.gd). Rolled by the cell's own hash, not `rng`, so the
## other plants of the cell stand where they stood before it and after. They come up and go place by place
## (Calendar.bloom), which grass.gdshader draws and ActionsDig.in_season asks.
static func _bloom(w, x: int, y: int, z: int, tier: int, out: Array[int], near: Around) -> void:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	if _leaf(w, near, x, z) != 0:
		return
	var at := near.at(x, z) if near != null else -1
	var biome: int = near.biome[at] if at >= 0 else w.biome_at(x, z)
	for i: int in w.phenomena:
		if i >= _bloom_rules.size():
			continue
		var r: Array = _bloom_rules[i]
		var drifts: Array[Array] = r[4]
		if drifts.is_empty() or biome >= r[0].size() or r[0][biome] == 0 or (tier == TALL_TIER and not r[3]):
			continue
		var h := hash(Vector3i(x, y, z) + BLOOM_SALT * (i + 1))
		var thick := smoothstep(BLOOM_GAP, BLOOM_THICK, bloom_noises[3].get_noise_2d(x, z))
		if _share(h) >= lerpf(r[1].x, r[1].y, thick):
			continue
		var fields := Vector3(bloom_noises[0].get_noise_2d(x, z), bloom_noises[1].get_noise_2d(x, z), bloom_noises[2].get_noise_2d(x, z))
		for k in (2 if _share(h + 1) < r[2] * thick else 1):
			h = hash(h + 2)
			for d: Array in drifts:
				var v := fields[d[0]] + (_share(h) * 2.0 - 1.0) * (BLOOM_FRAY if d[0] < 2 else 0.0)
				if v < d[1] or v > d[2]:
					continue
				var second := 6 if _share(h + 1) >= d[3] else 4
				if d[second + 1] > 0:
					out.append(CUSTOM + d[second] + hash(h + 3) % d[second + 1])
				break


## A number 0..1 out of hash `h`.
static func _share(h: int) -> float:
	return float(hash(h) % 10007) / 10007.0


## The mushrooms beside a trunk (see at_trunk), added to `out` last, and the mods' own plants that come up against
## trunks (Plants.AT_TRUNKS: honey fungus, by its share at a standing trunk or a stump): Foliage stands them against the bark.
static func _by_trunk(w, x: int, y: int, z: int, out: Array[int], near: Around) -> void:
	if Plants.TRUNK_SHARE <= 0.0 and Plants.AT_TRUNKS.is_empty():
		return
	var way := trunk_way(w, x, y, z, near)
	if way == Vector3i.ZERO:
		return
	var h := hash(Vector3i(x, y, z) + TRUNK_SALT)
	if float(h % 10007) / 10007.0 < Plants.TRUNK_SHARE:
		out.append(MUSHROOM + (h & 1))
	for i in Plants.AT_TRUNKS.size():
		var t: Array = Plants.AT_TRUNKS[i]
		var own := hash(Vector3i(x, y, z) + TRUNK_SALT * (i + 2))
		if float(own % 10007) / 10007.0 < (t[3] if way.z != 0 else t[2]) and _in_biomes(w, x, z, t[4], near):
			out.append(CUSTOM + t[0] + (own >> 16) % t[1])


## Whether column x, z is of one of `biomes` (ids; none: anywhere).
static func _in_biomes(w, x: int, z: int, biomes: Array, near: Around) -> bool:
	if biomes.is_empty():
		return true
	var i := near.at(x, z) if near != null else -1
	var b: int = near.biome[i] if i >= 0 else w.biome_at(x, z)
	return b >= 0 and b < Biomes.IDS.size() and Biomes.IDS[b] in biomes


## Whether plant kind `kind` comes up against a trunk when one is beside its cell (see _by_trunk): mushrooms and
## the mods' plants of Plants.AT_TRUNKS.
static func by_trunk_kind(kind: int) -> bool:
	if kind >= MUSHROOM and kind < GLOW:
		return true
	for t: Array in Plants.AT_TRUNKS:
		if kind >= CUSTOM + t[0] and kind < CUSTOM + t[0] + t[1]:
			return true
	return false


## The way (one of SIDE_WAYS) from ground cell x, y, z to the trunk whose mushrooms come up on it, against its bark:
## a tree's, a stump's or a broken trunk's foot standing on the ground beside it at its own level, on a share of such
## cells (the mushrooms' `trunks`, by the cell's hash); ZERO for none. Real mushrooms, picked as the others are
## (user 2026-12-04: the ones drawn at the foot alone were only a picture).
static func at_trunk(w, x: int, y: int, z: int, near: Around = null) -> Vector2i:
	if Plants.TRUNK_SHARE <= 0.0:
		return Vector2i.ZERO
	var way := trunk_way(w, x, y, z, near)
	if way == Vector3i.ZERO:
		return Vector2i.ZERO
	var roll := float(hash(Vector3i(x, y, z) + TRUNK_SALT) % 10007) / 10007.0
	return Vector2i(way.x, way.y) if roll < Plants.TRUNK_SHARE else Vector2i.ZERO


## The way from ground cell x, y, z to a trunk beside it whose foot stands on the ground at the cell's own level
## (see at_trunk), whatever the shares: x and y the way (one of SIDE_WAYS; twice it to a thick stump two cells off,
## one holding more than THICK_STUMP cells round its middle, whose bark covers the cells beside it: the user's ask
## 2026-12-17, its mushrooms were hidden), z 1 when the trunk is one log cell (a stump, a piece lying in the woods, a
## young tree), 0 a standing tree's; ZERO for none.
static func trunk_way(w, x: int, y: int, z: int, near: Around = null) -> Vector3i:
	if w.trees.is_empty():
		return Vector3i.ZERO
	if near != null and x > near.x0 + 1 and x + 2 < near.x1 and z > near.z0 + 1 and z + 2 < near.z1 \
			and near.by_logs[(z - near.z0) * near.wide + x - near.x0] == 0:
		return Vector3i.ZERO
	for d: Vector2i in SIDE_WAYS:
		var col := Vector2i(x + d.x, z + d.y)
		if not w.trees.has(col):
			continue
		var bits: int = w.log_col(col.x, col.y)
		if bits == 0 or WorldData.level_of(bits & -bits) != y + 1:
			continue
		return Vector3i(d.x, d.y, 1 if bits & (bits - 1) == 0 else 0)
	for d: Vector2i in SIDE_WAYS:
		var col := Vector2i(x + d.x * 2, z + d.y * 2)
		if not w.trees.has(col):
			continue
		var bits: int = w.log_col(col.x, col.y)
		if bits == 0 or bits & (bits - 1) != 0 or WorldData.level_of(bits) != y + 1 or w.trunk_hold(col) <= THICK_STUMP:
			continue
		return Vector3i(d.x * 2, d.y * 2, 1)
	return Vector3i.ZERO


## The mods' own plants on the cell (see Plants.CUSTOM): each where it `grows` (open
## grass, the shade of a crown, the woods: that shade and the open grass within
## WOODS_EDGE cells of a crown, a bank, open ground other than grass), on the share of that ground its `cover` says
## (within `near_water` cells of water when that is set; with `water_cover` more often
## there, its `cover` elsewhere),
## and only in clumps `clump_size` cells wide where its own noise is above `clumps` when
## that is set, or only on the spots of its groups when it has `group_grid` (in_group;
## its `cover` and `near_water` unused then), and only in its `biomes` when it names some. A frame `across` cards wide
## is one kind, its first column (Foliage draws the rest beside it). `tier`, `shaded` (a crown over it) and
## `by_water` are the cell's, as kinds found them.
static func _custom(w, x: int, y: int, z: int, m: int, tier: int, shaded: bool, by_water: bool, out: Array[int],
		rng: RandomNumberGenerator, near: Around = null) -> void:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	var i := near.at(x, z) if near != null else -1
	var grass := m == Mat.GRASS
	var b: int = near.biome[i] if i >= 0 else w.biome_at(x, z)
	var rules: Array
	# On a top of grass that is not bare the lists hold only what may grow there: nothing of the ground to check.
	var sorted := grass and tier != BARE_TIER
	if sorted:
		rules = (_rules_grass[b] if b >= 0 and b < _rules_grass.size() else _rules_grass_anywhere)[int(shaded) + 2 * int(by_water)]
	else:
		rules = _rules_in[b] if b >= 0 and b < _rules_in.size() else _rules_anywhere
	for r: Array in rules:
		# A plant more common by the water (`water_cover`) grows there also on the bare
		# ground of a bank (clay, mud), on the sand of a river or a lake above the sea's
		# beaches and on the bare spots of the grass, as sedge does.
		var bank_only := false
		if sorted:
			pass
		elif not (r[12] as PackedByteArray).is_empty():
			# Only on its own ground (`on`: a burn), open or shaded.
			var ground: PackedByteArray = r[12]
			if m < 0 or m >= ground.size() or ground[m] == 0:
				continue
		else:
			match r[0]:
				MEADOW:
					if shaded:
						continue
					if not grass or tier == BARE_TIER:
						if r[9] < 0.0 or (not grass and m != Mat.BANK and (m != Mat.BEACH or y <= w.sea_level + 1)):
							continue
						bank_only = true
				SHADE:
					if not grass or not shaded:
						continue
				WOODS:
					# The near-crown test (a few columns) waits for the cheaper ones below.
					if not grass:
						continue
				BANK:
					if not by_water:
						continue
				BARE:
					if grass:
						continue
				WATER:
					continue
		var noise: FastNoiseLite = r[2]
		if noise != null and noise.get_noise_2d(x, z) < r[3]:
			continue
		if r[0] == WOODS and not shaded and not _near_crown(w, x, z, near):
			continue
		var roll := rng.randf()
		var water_cover: float = r[9]
		var grouped: Dictionary = r[10]
		if not grouped.is_empty():
			# Only on the spots of its groups (`group_grid`), whatever the roll.
			if not in_group(grouped, x, z):
				continue
		elif water_cover >= 0.0:
			# Its `cover` anywhere, more by the water (the costlier test only past it).
			if (roll >= r[4] or bank_only) and (roll >= water_cover or not _near_water(w, x, y, z, r[5], near, r[13])):
				continue
		elif roll >= r[4] or (r[5] != 0 and not _near_water(w, x, y, z, r[5], near, r[13])):
			continue
		out.append(CUSTOM + r[6] + rng.randi_range(0, r[7] - 1) * r[8])


## What floats on the surface of water cell x, y, z (open air above it), the plants that
## grow on water (`grows: water`, water lilies) as kinds of Grass.CUSTOM: only on still
## water, a lake's, a pond's or a swamp's (not the sea's, not a river's), as many cells
## deep as the plant's `water_depth` at most; in its clumps and its `cover`, and in its
## biomes by the land round the water (shore_biome: a lake's own columns are the sea's
## biome). Foliage draws them flat on the water.
static func on_water(w, x: int, y: int, z: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	if not _water_plants:
		return
	var ch = w.chunk_at(x, z)
	if ch == null:
		return
	var col: int = WorldData.col_of(x, z)
	if ch.natural[y * WorldData.LAYER + col] & (WorldData.SEA_WATER | WorldData.RIVER_WATER):
		return
	var water: int = ch.water[col]
	var bit := 1 << y
	var depth := 1
	while depth <= y and water & (bit >> depth):
		depth += 1
	var b := -2
	for r: Array in _rules:
		if r[0] != WATER or depth > r[11]:
			continue
		var noise: FastNoiseLite = r[2]
		if noise != null and noise.get_noise_2d(x, z) < r[3]:
			continue
		if rng.randf() >= r[4]:
			continue
		var in_biomes: PackedByteArray = r[1]
		if not in_biomes.is_empty():
			if b == -2:
				b = shore_biome(w, x, z)
			if b < 0 or b >= in_biomes.size() or in_biomes[b] == 0:
				continue
		out.append(CUSTOM + r[6] + rng.randi_range(0, r[7] - 1) * r[8])


## The plants (ids) floating on water cell x, y, z (on_water: water lilies) and standing on the sea's floor under
## it (on_floor: corals, reached from the surface), none once they were picked there (its WorldData.turf) or under
## another cell.
static func floating(w, x: int, y: int, z: int) -> Array:
	if w.get_cell(x, y + 1, z) != Mat.AIR or w.turf_at(Vector3i(x, y, z)) != null:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(x, y, z))
	var kinds: Array[int] = []
	on_water(w, x, y, z, kinds, rng)
	var out := []
	for kind in kinds:
		out.append(plant_of(kind))
	for id: String in on_bed(w, x, y, z):
		if not Plants.BY_ID.get(id, {}).get("dive", false):
			out.append(id)
	return out


## The plants (ids) on the floor under the top water cell x, y, z, those only a diver takes among them (`dive`); none once
## they were picked there (the turf of that water cell).
static func on_bed(w, x: int, y: int, z: int) -> Array:
	var bed := sea_floor_under(w, x, y, z)
	if bed < 0 or w.turf_at(Vector3i(x, y, z)) != null:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(x, bed, z))
	var kinds: Array[int] = []
	on_floor(w, x, bed, z, kinds, rng)
	var out := []
	for kind in kinds:
		out.append(plant_of(kind))
	return out


## The level of the floor under water cell x, y, z where a plant of the sea's floor may grow on it (its
## ground one of theirs, FLOOR_DEEPEST cells down at most), -1 for none.
static func sea_floor_under(w, x: int, y: int, z: int) -> int:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	if not _floor_plants:
		return -1
	var ch = w.chunk_at(x, z)
	if ch == null:
		return -1
	var col: int = WorldData.col_of(x, z)
	var water: int = ch.water[col]
	var bed := y - 1
	while bed >= 0 and y - bed <= FLOOR_DEEPEST and water & (1 << bed):
		bed -= 1
	if bed < 0 or y - bed > FLOOR_DEEPEST:
		return -1
	var m: int = ch.cells[bed * WorldData.LAYER + col]
	return bed if m >= 0 and m < _floor_grounds.size() and _floor_grounds[m] != 0 else -1


## What stands on the floor cell x, y, z under the water (up to the air; the sea's, or with `fresh_water` a lake's or a river's), the plants that
## grow on the sea's floor (`grows: seafloor`, corals on a reef) as kinds of Grass.CUSTOM: on their own ground
## (`on`), as many cells under the surface as their `water_depth` at most, in their clumps and their `cover`.
## Foliage draws them standing under the water; picked from the surface over them (floating).
static func on_floor(w, x: int, y: int, z: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	if not _floor_plants:
		return
	var ch = w.chunk_at(x, z)
	if ch == null:
		return
	var col: int = WorldData.col_of(x, z)
	var m: int = ch.cells[y * WorldData.LAYER + col]
	if m < 0 or m >= _floor_grounds.size() or _floor_grounds[m] == 0:
		return
	var water: int = ch.water[col]
	var depth := 0
	while y + 1 + depth < 64 and water & (1 << (y + 1 + depth)):
		depth += 1
	if depth == 0:
		return
	var fresh: bool = not ch.natural[(y + 1) * WorldData.LAYER + col] & WorldData.SEA_WATER
	for r: Array in _floor_rules:
		if depth > r[11] or depth < r[14] or fresh != r[13]:
			continue
		var ground: PackedByteArray = r[12]
		if not ground.is_empty() and ground[m] == 0:
			continue
		var noise: FastNoiseLite = r[2]
		if noise != null and noise.get_noise_2d(x, z) < r[3]:
			continue
		if rng.randf() >= r[4]:
			continue
		out.append(CUSTOM + r[6] + rng.randi_range(0, r[7] - 1) * r[8])


## Whether some plant grows on the floor under the sea, on ground `m` (Foliage looks at such floors alone).
static func floor_ground(m: int) -> bool:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	return _floor_plants and m >= 0 and m < _floor_grounds.size() and _floor_grounds[m] != 0


## Whether some plant grows on rock `m` (Foliage looks at the tops of such rock beside the ground's).
static func rock_ground(m: int) -> bool:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	return m >= 0 and m < _rock_grounds.size() and _rock_grounds[m] != 0


## Whether some deposit lies on ground `m` in biome `b` (a plant with `breaks_to`, ActionsDig.deposit_at): only there does
## the one who aims and digs look over the plants of each cell for one, not on the grass of every land.
static func deposit_ground(m: int, b: int) -> bool:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	var grounds := _deposit_grounds[b if b >= 0 and b < Biomes.IDS.size() else Biomes.IDS.size()]
	return m >= 0 and m < grounds.size() and grounds[m] != 0


## How far out from a water column shore_biome looks for land, in cells.
const SHORE_REACH := 24
const SHORE_WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The biome of the land nearest to water column x, z along the four ways, SHORE_REACH
## cells at most (the first column out of the sea's biome and its beaches, which ring a
## lake); its own when that is neither, -1 when none is found.
static func shore_biome(w, x: int, z: int) -> int:
	var own: int = w.biome_at(x, z)
	if own != Biomes.SEA and own != Biomes.BEACH:
		return own
	for r in range(2, SHORE_REACH + 1, 2):
		for d in SHORE_WAYS:
			var b: int = w.biome_at(x + d.x * r, z + d.y * r)
			if b != Biomes.SEA and b != Biomes.BEACH and b >= 0 and b < Biomes.IDS.size():
				return b
	return -1


## Where a custom plant grows (its `grows`, see _custom).
const MEADOW := 0
const SHADE := 1
const WOODS := 2
const BANK := 3
const BARE := 4
## On the surface of still water (on_water).
const WATER := 5
## On the floor under the sea (on_floor: the corals of a reef).
const SEAFLOOR := 6
const GROWS := {"meadow": MEADOW, "shade": SHADE, "woods": WOODS, "bank": BANK, "bare": BARE, "water": WATER,
	"seafloor": SEAFLOOR}
## The deepest a plant grows under the sea (on_floor looks no deeper for its floor).
const FLOOR_DEEPEST := 8
## Plants.CUSTOM as _custom reads it, made once for each load of the plants and the
## biomes (_custom runs for every grass cell a chunk's plants are built on): for each
## plant that grows wild, [where it grows, a byte per biome index (1 where it grows,
## empty for anywhere), its clumps' noise (null for none), the noise's threshold,
## cover, near_water, first frame, frames, across, water_cover, its groups (in_group;
## empty for none), water_depth, its ground (_ground_of), fresh_water, water_from].
static var _rules: Array[Array] = []
## The rules of the plants that may grow in each biome (by its index), in their order,
## the water's left out: _custom goes through its column's list alone. Most plants keep
## to a few biomes, and testing each plant's biomes on every grass cell was a large
## share of the plants' time (see _compile_custom). `_rules_anywhere`: the plants
## with no biomes, for a column of none.
static var _rules_in: Array[Array] = []
static var _rules_anywhere: Array[Array] = []
## The same lists for a top of grass that is not bare (most tops), each as four lists, in the open and in the shade
## of a crown (+ 1), away from water and beside it (+ 2): only the rules that may grow there, in their order, the others
## turning such a top down before they roll (see _custom), so the plants are the same.
static var _rules_grass: Array = []
static var _rules_grass_anywhere: Array = []
static var _rules_of: Array = []
static var _rules_biomes: Array = []
## Whether some plant grows on water (on_water has nothing to do else).
static var _water_plants := false
## Whether some plant grows on the sea's floor (on_floor has nothing to do else), and the grounds they grow on
## (a byte per material, 1 where one does): Foliage looks at a floor under the sea only where it is of these.
static var _floor_plants := false
static var _floor_rules: Array[Array] = []
static var _floor_grounds := PackedByteArray()
## The rock (ground that keeps no slope) some plant grows on by its `on` (a byte per material, 1 where one does):
## shards of obsidian on basalt. Foliage and plants_on look at a top of rock only where it is of these.
static var _rock_grounds := PackedByteArray()
## The grounds deposits lie on (deposit_ground): a byte per material for each biome (by its index), and one more list for
## a column of none.
static var _deposit_grounds: Array[PackedByteArray] = []
## The farthest `near_water` of the mods' plants (see Around).
static var _most_reach := 0
## Plants.OVER_ORE as _over_ore reads it: each [first frame, frames, cover, a byte per material index (1 for its
## ores), ore_depth, its biomes].
static var _ore_rules: Array[Array] = []
## By kind: 1 when a loaded plant is of it (`loaded`; plant_of asked once).
static var _is_loaded := PackedByteArray()
## The phenomena's drifts as _bloom reads them, by their place in Phenomena.ALL: each [a byte per biome (1 for its
## own), its `cover`, `twos`, `tall`, its drifts: each [which noise (BLOOM_SIZES), over, under, pure, the first frame and
## the frames (0: not loaded) of its plant, and of its mixed one (the plant itself when it has none)]].
static var _bloom_rules: Array[Array] = []


static func _compile_custom() -> void:
	_rules = []
	_rules_of = Plants.CUSTOM
	_rules_biomes = Biomes.RECORDS
	_is_loaded = PackedByteArray()
	_is_loaded.resize(CUSTOM + Plants.custom_frames())
	for kind in _is_loaded.size():
		_is_loaded[kind] = 1 if plant_of(kind) != "" else 0
	_water_plants = false
	_floor_plants = false
	_floor_grounds = PackedByteArray()
	_floor_grounds.resize(Mat.RECORDS.size())
	_rock_grounds = PackedByteArray()
	_rock_grounds.resize(Mat.RECORDS.size())
	_deposit_grounds = []
	for b in Biomes.IDS.size() + 1:
		var grounds := PackedByteArray()
		grounds.resize(Mat.RECORDS.size())
		_deposit_grounds.append(grounds)
	_most_reach = 0
	_ore_rules = []
	for t: Array in Plants.OVER_ORE:
		var ores := PackedByteArray()
		for id: String in t[3]:
			var m := Mat.index(id)
			if m >= 0:
				ores.append(m)
		_ore_rules.append([t[0], t[1], t[2], ores, t[4], t[5]])
	_bloom_rules = []
	for p: Dictionary in Phenomena.ALL:
		var lands := PackedByteArray()
		lands.resize(Biomes.IDS.size())
		for b: int in Phenomena.lands_of(p):
			lands[b] = 1
		var drifts: Array[Array] = []
		for d: Dictionary in p.drifts:
			var own := _frames_of(d.plant)
			drifts.append([BLOOM_SIZES.find(d.size), float(d.over), float(d.under), float(d.pure)] + own
				+ (_frames_of(d.mixed) if d.mixed != "" else own))
		_bloom_rules.append([lands, Vector2(p.cover[0], p.cover[1]), float(p.twos), bool(p.tall), drifts])
	for c: Dictionary in Plants.CUSTOM:
		# A crop or a sapling grows only where it was sown (WorldData.fields), whatever its `grows`; a plant over ore
		# only there (_over_ore), one of a rare phenomenon only while it runs (_bloom).
		if c.kind != Plants.KINDS.CUSTOM or not c.get("over_ore", []).is_empty() or c.get("phenomenon", false):
			continue
		_water_plants = _water_plants or c.grows == "water"
		if c.grows == "seafloor":
			_floor_plants = true
			var on := _ground_of(c)
			for m in on.size():
				_floor_grounds[m] = _floor_grounds[m] | on[m]
		elif c.grows != "water":
			var on := _ground_of(c)
			for m in on.size():
				if on[m] != 0 and not Mat.can_slope(m):
					_rock_grounds[m] = 1
			if not c.get("breaks_to", {}).is_empty():
				for b in _deposit_grounds.size():
					if not c.biomes.is_empty() and (b >= Biomes.IDS.size() or not Biomes.IDS[b] in c.biomes):
						continue
					# With no ground of its own (`on`), it may lie on any that slopes.
					for m in _deposit_grounds[b].size():
						if on[m] != 0 if not on.is_empty() else Mat.can_slope(m):
							_deposit_grounds[b][m] = 1
		var in_biomes := PackedByteArray()
		if not c.biomes.is_empty():
			in_biomes.resize(Biomes.IDS.size())
			for i in Biomes.IDS.size():
				in_biomes[i] = 1 if Biomes.IDS[i] in c.biomes else 0
		var noise: FastNoiseLite = null
		if c.clumps > -1.0:
			noise = custom_noises.get(c.id)
			if noise == null:
				noise = _field_noise(hash(c.id), 1.0 / c.get("clump_size", 10.0))
				custom_noises[c.id] = noise
		_rules.append([GROWS.get(c.grows, -1), in_biomes, noise, float(c.clumps), float(c.cover), int(c.get("near_water", 0)),
			int(c.first), int(c.frames), int(c.get("across", 1)), float(c.get("water_cover", -1.0)), _groups_of(c),
			int(c.get("water_depth", 4)), _ground_of(c), bool(c.get("fresh_water", false)),
			int(c.get("water_from", 1))])
		_most_reach = maxi(_most_reach, int(c.get("near_water", 0)))
	_floor_rules = []
	for r: Array in _rules:
		if r[0] == SEAFLOOR:
			_floor_rules.append(r)
	_rules_in = []
	_rules_anywhere = []
	for b in Biomes.IDS.size():
		var list: Array[Array] = []
		for r: Array in _rules:
			var in_biomes: PackedByteArray = r[1]
			if r[0] != WATER and r[0] != SEAFLOOR and (in_biomes.is_empty() or in_biomes[b] != 0):
				list.append(r)
		_rules_in.append(list)
	for r: Array in _rules:
		if r[0] != WATER and r[0] != SEAFLOOR and (r[1] as PackedByteArray).is_empty():
			_rules_anywhere.append(r)
	_rules_grass = []
	for list: Array in _rules_in:
		_rules_grass.append(_on_grass_lists(list))
	_rules_grass_anywhere = _on_grass_lists(_rules_anywhere)


## The first frame (among all custom frames) and the frames of custom plant `id`: [first, frames], [0, 0] when it is
## not loaded.
static func _frames_of(id: String) -> Array:
	var c := Plants.custom(id)
	return [0, 0] if c.is_empty() else [int(c.first), int(c.frames)]


static func _on_grass_lists(list: Array) -> Array:
	return [_on_grass(list, false, false), _on_grass(list, true, false), _on_grass(list, false, true), _on_grass(list, true, true)]


## The rules of `list` that may grow on a top of grass that is not bare, in the open or in the shade, beside water or not
## (see _rules_grass).
static func _on_grass(list: Array, shaded: bool, by_water: bool) -> Array:
	var out: Array[Array] = []
	for r: Array in list:
		var ground: PackedByteArray = r[12]
		if not ground.is_empty():
			if Mat.GRASS < ground.size() and ground[Mat.GRASS] != 0:
				out.append(r)
		elif r[0] == WOODS or r[0] == BANK and by_water or r[0] == (SHADE if shaded else MEADOW):
			out.append(r)
	return out


## The ground a custom plant grows only on (its `on`, a byte per material index, 1 where
## it grows; empty when its `grows` says where).
static func _ground_of(c: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	if c.get("on", []).is_empty():
		return out
	out.resize(Mat.RECORDS.size())
	for id: String in c.on:
		var m := Mat.index(id)
		if m >= 0:
			out[m] = 1
	return out


## Groups (the user's ask, 2026-11-20: cacti in oases of 5 to 10, the loose ones by twos
## and threes): a custom plant with `group_grid` grows only in groups, at most one in each
## square `group_grid` cells across. A share `groves` of the squares holds a big group of
## `grove_size` plants (the least and the most), a share `groups` a small one of
## `group_size`; its plants stand `group_gap` cells apart at least (on both axes), in a
## disc round a middle anywhere in the square, the more plants the wider (GROUP_SPREAD).
## A spot on ground the plant does not grow on stays empty. Worked out from the square
## and the plant's id alone, so the server and every client grow the same groups.
const GROUP_SPREAD := Vector2(0.5, 0.4)
## The spots of the squares looked at, per plant, at most GROUPS_KEPT before they are
## worked out again.
const GROUPS_KEPT := 4096


## The groups of custom plant record `c` as in_group reads them, {} when it has none.
static func _groups_of(c: Dictionary) -> Dictionary:
	var grid := int(c.get("group_grid", 0))
	if grid <= 0:
		return {}
	var gap := int(c.get("group_gap", 2))
	var grove: Array = c.get("grove_size", [5, 10])
	var group: Array = c.get("group_size", [2, 3])
	var most := maxi(int(grove[1]), int(group[1]))
	return {"id": c.id, "grid": grid, "gap": gap, "groves": float(c.get("groves", 0.0)), "grove": grove,
		"groups": float(c.get("groups", 0.0)), "group": group, "reach": ceili(_group_spread(gap, most)) + 1,
		"kept": {}}


## How far from its middle a group of `n` plants `gap` cells apart spreads, in cells.
static func _group_spread(gap: int, n: int) -> float:
	return gap * (GROUP_SPREAD.x * sqrt(n) + GROUP_SPREAD.y)


## Whether column x, z is a spot of a group of the plant with groups `g` (see _groups_of).
static func in_group(g: Dictionary, x: int, z: int) -> bool:
	var grid: int = g.grid
	var reach: int = g.reach
	var at := Vector2i(x, z)
	var found := false
	# The squares' spots are kept as they are asked (g.kept): the chunk workers ask too.
	TableLock.memo.lock()
	for sx in range(floori(float(x - reach) / grid), floori(float(x + reach) / grid) + 1):
		for sz in range(floori(float(z - reach) / grid), floori(float(z + reach) / grid) + 1):
			if _group_spots(g, Vector2i(sx, sz)).has(at):
				found = true
				break
		if found:
			break
	TableLock.memo.unlock()
	return found


## The spots (columns, a set) of the group of square `sq` of the plant with groups `g`.
static func _group_spots(g: Dictionary, sq: Vector2i) -> Dictionary:
	var kept: Dictionary = g.kept
	var spots: Variant = kept.get(sq)
	if spots != null:
		return spots
	var out := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sq, g.id, "group"])
	var roll := rng.randf()
	var n := 0
	if roll < g.groves:
		n = rng.randi_range(g.grove[0], g.grove[1])
	elif roll < g.groves + g.groups:
		n = rng.randi_range(g.group[0], g.group[1])
	if n > 0:
		var grid: int = g.grid
		var gap: int = g.gap
		var mid := Vector2(sq.x * grid + rng.randf() * grid, sq.y * grid + rng.randf() * grid)
		var spread := _group_spread(gap, n)
		var placed: Array[Vector2i] = []
		for i in n * 12:
			if placed.size() >= n:
				break
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * spread
			var c := Vector2i(floori(mid.x + cos(a) * d), floori(mid.y + sin(a) * d))
			var free := true
			for p in placed:
				if maxi(absi(p.x - c.x), absi(p.y - c.y)) < gap:
					free = false
					break
			if free:
				placed.append(c)
				out[c] = true
	if kept.size() >= GROUPS_KEPT:
		kept.clear()
	kept[sq] = out
	return out


## Whether water stands within `reach` cells of ground cell x, y, z (eight ways out from
## it, a cell at a time), from two levels below it to one above (not water deep under the
## ground, a cave's): where a plant with `near_water` grows; with `fresh` only water over the sea's level (its
## `fresh_water`).
static func _near_water(w, x: int, y: int, z: int, reach: int, near: Around = null, fresh := false) -> bool:
	var bits := (0b1111 << (y - 2)) if y >= 2 else (0b1111 >> (2 - y))
	if fresh:
		bits &= ~((2 << w.sea_level) - 1)
	if near != null and x - reach >= near.x0 and x + reach < near.x1 and z - reach >= near.z0 and z + reach < near.z1:
		var steps: PackedInt32Array = near.probes.get(reach, PackedInt32Array())
		if not steps.is_empty():
			var i := (z - near.z0) * near.wide + x - near.x0
			var water := near.water
			for s in steps:
				if water[i + s] & bits:
					return true
			return false
	for r in range(1, reach + 1):
		for d: Vector2i in NEAR_WAYS:
			if w.water_col(x + d.x * r, z + d.y * r) & bits:
				return true
	return false


const SIDE_WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const NEAR_WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1),
	Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


## Whether column x, z lies in the shade of the crowns or at their edge (a crown over it, or
## _near_crown): where a crop that grows `shade` is sown (ActionsFarm.sown_on).
static func shaded(w, x: int, z: int) -> bool:
	return w.leaf_col(x, z) != 0 or _near_crown(w, x, z)


## Whether a crown stands over a column about WOODS_EDGE cells from column x, z (eight
## columns round it, crowns being wider than the gaps between them): the edge of a wood.
static func _near_crown(w, x: int, z: int, near: Around = null) -> bool:
	var i := near.at(x, z) if near != null else -1
	if i >= 0 and x - WOODS_EDGE >= near.x0 and x + WOODS_EDGE < near.x1 and z - WOODS_EDGE >= near.z0 and z + WOODS_EDGE < near.z1:
		for d: Vector2i in WOODS_PROBES:
			if near.leaf[i + d.y * near.wide + d.x] != 0:
				return true
		return false
	for d: Vector2i in WOODS_PROBES:
		if w.leaf_col(x + d.x, z + d.y) != 0:
			return true
	return false


## Fairy rings: here and there on the open grass a ring of mushrooms (Plants.RING), one
## in a share Plants.RING_SHARE of the squares RING_GRID cells across, its middle well
## inside the square, RING_RADIUS cells round (the least and the most). Asleep inside
## one, a body dreams (Character).
const RING_GRID := 40
const RING_RADIUS := Vector2(2.2, 3.6)
## The rings of the squares looked at (fairy_ring), at most RINGS_KEPT before they are
## worked out again.
static var _rings := {}
const RINGS_KEPT := 4096


## The fairy ring whose square column x, z lies in: its middle (cells, x and z) and
## radius in z of the result, radius 0 when that square has none. The squares are kept under
## TableLock.memo: the chunk workers ask too.
static func fairy_ring(x: int, z: int) -> Vector3:
	if Plants.RING_SHARE <= 0.0:
		return Vector3.ZERO
	TableLock.memo.lock()
	var out := _ring_kept(x, z)
	TableLock.memo.unlock()
	return out


static func _ring_kept(x: int, z: int) -> Vector3:
	var g := Vector2i(floori(float(x) / RING_GRID), floori(float(z) / RING_GRID))
	if _rings.has(g):
		return _rings[g]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g, "ring"])
	var out := Vector3.ZERO
	if rng.randf() < Plants.RING_SHARE:
		var r := rng.randf_range(RING_RADIUS.x, RING_RADIUS.y)
		var edge := ceilf(r) + 2.0
		out = Vector3(g.x * RING_GRID + rng.randf_range(edge, RING_GRID - edge), g.y * RING_GRID + rng.randf_range(edge, RING_GRID - edge), r)
	if _rings.size() > RINGS_KEPT:
		_rings.clear()
	_rings[g] = out
	return out


## How far column x, z is from the middle of its square's fairy ring as a share of the
## ring's radius (1 on the ring), INF where there is none.
static func in_ring(x: int, z: int) -> float:
	var ring := fairy_ring(x, z)
	if ring.z <= 0.0:
		return INF
	return Vector2(x + 0.5 - ring.x, z + 0.5 - ring.y).length() / ring.z


## True on the line of the fairy ring of column x, z's square (see fairy_ring): a ring lies well inside its square, so
## among the ones of a job (`near`) no other square's can hold the column.
static func _on_ring(x: int, z: int, near: Around = null) -> bool:
	if near != null:
		for ring in near.rings:
			if absf(Vector2(x + 0.5 - ring.x, z + 0.5 - ring.y).length() - ring.z) < 0.55:
				return true
		return false
	var ring := fairy_ring(x, z)
	return ring.z > 0.0 and absf(Vector2(x + 0.5 - ring.x, z + 0.5 - ring.y).length() - ring.z) < 0.55


## The plants of a column whose growth the world sets (`grow`, one of GROW_*), added to
## `out`: low grass under a field of ears or the moss of a forest floor.
static func _grown(grow: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if grow == GROW_NONE:
		return
	if grow >= GROW_PLANT:
		_one_plant(grow - GROW_PLANT, out, rng)
		return
	if grow == GROW_EARS:
		out.append(rng.randi_range(0, 3))
		for k in rng.randi_range(1, 2):
			out.append(EAR + rng.randi_range(0, 1))
		return
	out.append(MOSS + rng.randi_range(0, 1))
	if grow == GROW_MUSHROOMS and rng.randf() < 0.6:
		out.append(MUSHROOM + rng.randi_range(0, 1))
	elif grow == GROW_GLOW and rng.randf() < 0.6:
		out.append(GLOW + rng.randi_range(0, 1))


## The kinds of the plant at index `i` of the load order (Plants.BY_ID), growing alone
## on a cell, added to `out`: one or two of its frames (three tufts of tall grass).
static func _one_plant(i: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if i < 0 or i >= Plants.BY_ID.size():
		return
	var r: Dictionary = Plants.BY_ID.values()[i]
	var first := -1
	var frames := 2
	var step := 1
	var count := rng.randi_range(1, 2)
	match r.kind:
		"tuft":
			first = 0
			frames = 4
		"tall_grass":
			first = TALL
			frames = 4
			count = 3
		"flowers":
			first = FLOWER
			frames = 4
		"herbs":
			first = HERB
		"ears":
			first = EAR
		"reeds":
			first = REED
		"moss":
			first = MOSS
			count = 1
		"mushrooms":
			first = MUSHROOM
			count = 1
		"glow_mushrooms":
			first = GLOW
			count = 1
		"custom", "crop", "sapling", "giant", "weed":
			for c in Plants.CUSTOM:
				if c.id == r.id:
					first = CUSTOM + c.first
					frames = c.frames
					step = c.get("across", 1)
					count = 1
	if first < 0:
		return
	for k in count:
		out.append(first + rng.randi_range(0, frames - 1) * step)


## What grows in the shade of a crown on grass column x, z, added to `out`: moss in
## patches, mushrooms in small groups (each card is two or three of them) where their
## noise is high, and rarer groups of glowing mushrooms.
static func _forest_floor(x: int, z: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if moss_noise.get_noise_2d(x, z) > -0.05 and rng.randf() < 0.6:
		out.append(MOSS + rng.randi_range(0, 1))
	if glow_noise.get_noise_2d(x, z) > 0.5:
		if rng.randf() < Plants.GLOW_WOOD:
			out.append(GLOW + rng.randi_range(0, 1))
	elif mushroom_noise.get_noise_2d(x, z) > 0.4 and rng.randf() < 0.5:
		out.append(MUSHROOM + rng.randi_range(0, 1))


## The floor of a mushroom cave (Mat.MYCELIUM): moss in its patches, mushrooms in groups,
## and glowing ones more often than in the woods (they glow in the dark, grass.gdshader).
static func _cave_floor(x: int, z: int, out: Array[int], rng: RandomNumberGenerator) -> void:
	if moss_noise.get_noise_2d(x, z) > -0.3 and rng.randf() < 0.7:
		out.append(MOSS + rng.randi_range(0, 1))
	if glow_noise.get_noise_2d(x, z) > 0.1:
		if rng.randf() < 0.6:
			out.append(GLOW + rng.randi_range(0, 1))
	elif mushroom_noise.get_noise_2d(x, z) > 0.0 and rng.randf() < 0.5:
		out.append(MUSHROOM + rng.randi_range(0, 1))


## True where moss grows on the flat top of stone cell x, y, z under open air: in the
## damp patches world.gdshader draws it in (at least a quarter of the cell mossy),
## until it is picked (WorldData.turf "", back in spring).
static func stone_moss(w, x: int, y: int, z: int) -> bool:
	if w.get_cell(x, y, z) != Mat.STONE or w.get_cell(x, y + 1, z) != Mat.AIR or w.turf_at(Vector3i(x, y, z)) == "":
		return false
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	if ch == null or ch.shapes[y * WorldData.LAYER + WorldData.col_of(x, z)] != 0:
		return false
	for k in 4:
		var p := (Vector2(x + 0.25 + 0.5 * (k & 1), z + 0.25 + 0.5 * (k >> 1))) * CELL
		if ground_patch(p + Vector2(7.0, 7.0), 21.0) > STONE_MOSS:
			return true
	return false


## The plants on the top of ground cell x, y, z (ids of Plants), the ones drawn there:
## what cutting that grass gives besides its material's own (see WorldActions.mow), and
## the moss on stone (see stone_moss).
static func plants_on(w, x: int, y: int, z: int) -> Array:
	var m: int = w.get_cell(x, y, z)
	if m == Mat.STONE and stone_moss(w, x, y, z):
		return [] if Plants.MOSS == "" else [Plants.MOSS]
	if m == Mat.WATER and m >= 0:
		return floating(w, x, y, z)
	if not Mat.can_slope(m) and not (rock_ground(m) and w.is_natural(x, y, z)) or w.get_cell(x, y + 1, z) != Mat.AIR:
		return []
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	var shape: int = ch.shapes[y * WorldData.LAYER + WorldData.col_of(x, z)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(x, y, z))
	var grown_kinds := kinds(w, x, y, z, m, shape == 0, rng)
	var grown: Variant = w.turf_at(Vector3i(x, y, z))
	if grown != null:
		grown_kinds = turf_kinds(grown_kinds, grown, rng)
	var out := []
	for kind in grown_kinds:
		out.append(plant_of(kind))
	return out


## `kinds` without the ones no loaded plant is of (see Plants.of_kind): what is not in
## the world's mods neither grows nor is drawn. Usually every one is, and `kinds` itself
## comes back (each grass cell of a chunk's plants asks).
static func loaded(kinds: Array[int]) -> Array[int]:
	if not is_same(_rules_of, Plants.CUSTOM) or not is_same(_rules_biomes, Biomes.RECORDS):
		_compile_custom()
	for kind in kinds:
		if kind >= _is_loaded.size() or _is_loaded[kind] == 0:
			var out: Array[int] = []
			for k in kinds:
				if plant_of(k) != "":
					out.append(k)
			return out
	return kinds


## Whether something grows tall on grass cell `cell` (more than low tufts), what a tool
## that cuts only tall grass can cut.
static func has_tall(w, cell: Vector3i) -> bool:
	for id in plants_on(w, cell.x, cell.y, cell.z):
		if id != Plants.TUFT:
			return true
	return false


## A plant that stops a body (Plants.SOLID: a cactus) on the top of ground cell x, y, z
## (with air above), where Foliage._column draws it: [id, root x, root z], the root in
## 0..1 of the cell, as the same draws of the cell's `rng` put it; [] for none. Whether
## it shows this season is the caller's (`winter`).
static func solid_plant(w, x: int, y: int, z: int) -> Array:
	if Plants.SOLID.is_empty():
		return []
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	if ch == null or y < 0 or y + 1 >= w.size_y:
		return []
	var col := WorldData.col_of(x, z)
	var i := y * WorldData.LAYER + col
	var m: int = ch.cells[i]
	if not Mat.can_slope(m) or m == Mat.GRASS and Plants.SOLID_BARE or ch.cells[i + WorldData.LAYER] != Mat.AIR:
		return []
	if not is_same(_solid_of, Plants.SOLID) or not is_same(_solid_biomes_of, Biomes.RECORDS):
		_compile_solid()
	if not _solid_biomes.is_empty():
		var b: int = ch.biome[col]
		if b < 0 or b >= _solid_biomes.size() or _solid_biomes[b] == 0:
			return []
	var cell := Vector3i(x, y, z)
	var beds: Dictionary = w.fields.get(ch.key, {})
	if beds.has(cell):
		return []
	var shape: int = ch.shapes[i]
	var turf: Variant = w.turf_at(cell)
	# Bodies ask of the same few cells step after step: what was found is kept while the
	# cell, its shape and its turf stay as they were.
	var seen: Variant = _solid_seen.get(cell)
	if seen != null and seen[0] == w.get_instance_id() and seen[1] == m and seen[2] == shape and seen[3] == turf:
		return seen[4]
	var found := _find_solid(w, cell, m, shape, turf)
	if _solid_seen.size() >= SOLID_SEEN_MOST:
		_solid_seen.clear()
	_solid_seen[cell] = [w.get_instance_id(), m, shape, turf, found]
	return found


## How many cells solid_plant keeps what it found on.
const SOLID_SEEN_MOST := 2048
static var _solid_seen := {}


static func _find_solid(w, cell: Vector3i, m: int, shape: int, turf: Variant) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var mask := WorldData.FULL & ~(shape & 15)
	var cuts := shape >> 4
	var grown := kinds(w, cell.x, cell.y, cell.z, m, mask == WorldData.FULL and cuts == 0, rng)
	if turf != null:
		grown = turf_kinds(grown, turf, rng)
	# The same draws as Foliage._column: a root, then the card's light and phase.
	for kind in grown:
		var fx := rng.randi_range(1, 7) / 8.0
		var fz := rng.randi_range(1, 7) / 8.0
		if w.in_cuts(cuts, fx, fz):
			continue
		var id := plant_of(kind)
		if Plants.SOLID.has(id):
			return [id, fx, fz]
		rng.randf()
		rng.randf()
	return []


## The biomes a solid plant grows in (a byte per biome index, 1 where one does; empty
## when one grows anywhere), made once for each load of the plants and the biomes.
static var _solid_biomes := PackedByteArray()
static var _solid_of: Dictionary = {}
static var _solid_biomes_of: Array = []


static func _compile_solid() -> void:
	_solid_of = Plants.SOLID
	_solid_biomes_of = Biomes.RECORDS
	_solid_biomes = PackedByteArray()
	_solid_biomes.resize(Biomes.IDS.size())
	for r: Dictionary in Plants.SOLID.values():
		if r.get("biomes", []).is_empty():
			_solid_biomes = PackedByteArray()
			return
		for k in Biomes.IDS.size():
			if Biomes.IDS[k] in r.biomes:
				_solid_biomes[k] = 1


## The plants of a grass cell the player changed (see WorldData.turf): cut short, only
## low grass is left of what grew there (`grown` ""); sown, ears stand among it.
static func turf_kinds(grown_kinds: Array[int], grown: String, rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = []
	for kind in grown_kinds:
		if kind >= MOSS:
			continue
		if kind >= TALL:
			out.append(LOW + kind - TALL)
		elif kind < FLOWER or kind >= LOW:
			out.append(kind)
	match Plants.kind_of(grown):
		Plants.KINDS.EARS:
			for k in 2:
				out.append(EAR + rng.randi_range(0, 1))
		Plants.KINDS.FLOWERS:
			out.append(FLOWER + rng.randi_range(0, 3))
	return out


## Makes the tall grass among `kinds` low, tuft for tuft, or with `any` false leaves no grass (WorldData.low_grass); the
## flowers, herbs and the like stay.
static func lower(kinds: Array[int], any: bool) -> void:
	for i in range(kinds.size() - 1, -1, -1):
		var kind := kinds[i]
		if not any and (kind < FLOWER or kind >= LOW and kind < MOSS):
			kinds.remove_at(i)
		elif kind >= TALL and kind < MOSS:
			kinds[i] = LOW + kind - TALL


## The id (see Plants) of plant kind `kind`, "" when no loaded plant is of that kind.
static func plant_of(kind: int) -> String:
	if kind >= CUSTOM:
		return Plants.custom_of(kind - CUSTOM)
	if kind >= CARPET:
		return Plants.MOSS
	if kind >= GLOW:
		return Plants.GLOW
	if kind >= MUSHROOM:
		return Plants.MUSHROOMS
	if kind >= MOSS:
		return Plants.MOSS
	if kind >= TALL:
		return Plants.TALL
	if kind >= LOW:
		return Plants.TUFT
	if kind >= HERB:
		return Plants.HERBS
	if kind >= REED:
		return Plants.REEDS
	if kind >= EAR:
		return Plants.EARS
	if kind >= FLOWER:
		return Plants.FLOWERS
	return Plants.TUFT


## True for a ground cell at the water's edge: open water beside it at its own level
## or one below.
static func _by_water(w, x: int, y: int, z: int, near: Around = null) -> bool:
	var bits := (1 << y) | (1 << (y - 1) if y > 0 else 0)
	var i := near.at(x, z) if near != null else -1
	if i >= 0 and x > near.x0 and x + 1 < near.x1 and z > near.z0 and z + 1 < near.z1:
		var water := near.water
		return (water[i + 1] | water[i - 1] | water[i + near.wide] | water[i - near.wide]) & bits != 0
	for d: Vector2i in SIDE_WAYS:
		var nx := x + d.x
		var nz := z + d.y
		if w.water_col(nx, nz) & bits:
			return true
	return false
