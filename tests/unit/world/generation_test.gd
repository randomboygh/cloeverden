extends "res://tests/unit/test_case.gd"
## The generator: chunks the same in any order, mountains, rivers and caves, trees and bushes.

const EscapeMap := preload("res://tools/escape_map.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const StartCheck := preload("res://tools/start_check.gd")


func run() -> void:
	_test_golden()
	_test_terrain()
	_test_spawn_search()
	_test_start_biomes()
	_test_kept_start()
	_test_kept_columns()
	_test_generation()
	_test_mountains()
	_test_caves()
	_test_cave_shape()
	_test_grottos()
	_test_cave_kinds()
	_test_places()
	_test_landscape()
	_test_volcanic()
	_test_relief()
	_test_trees()
	_test_regrow()
	_test_pictured()
	_test_stumps()
	_test_pieces()
	_test_pictured_shadow()
	_test_bushes()
	_test_custom_plants()
	_test_over_ore()
	_test_plant_tables()
	_test_water_lilies()
	_test_curious_plants()
	_test_plant_groups()
	_test_mountain_zone()
	_test_tropics()
	_test_biome_bytes()
	_test_sea_water()
	_test_islands()
	_test_banks()
	_test_swamps()
	_test_drylands()
	_test_springs()
	_test_smooth()
	_test_demo_world()
	_test_bench_world()


## The generator leans on the engine's `hash()` of Variants (cells, columns, groups): the same
## input must give the same number in every engine version, or every world changes (DATA-13).
## A failure here after an engine upgrade means the seeds of the world need a migration.
func _test_golden() -> void:
	_check(hash(Vector3i(3, 4, 5)) == 3974360167 and hash(Vector2i(7, 9)) == 2097619511 and hash([1, "ring"]) == 3188703695,
		"the engine's hash() of a cell, a column and a list is the one the worlds were made with")


## The generator's numbers live in content/core/data/terrain.yaml (Terrain): the land laid out
## by them is pinned, so an edit of core's record (or of the code reading it) that would change
## the worlds already made fails here; and a patch of the record reaches a new generator.
## A failure after an intended change of new worlds only: gate it by a world setting instead.
const TERRAIN_GOLDEN := ["2edec770912e0424", "79122173a2e85a07", "ada05becc2c5f531"]
const TERRAIN_CASES := [[42, {}], [826736555, {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 1, "landscape": 1,
	"slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1}], [14, {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2,
	"landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1,
	"springs": 1, "smooth": 1, "pools": 1, "nets": 1}]]


func _test_terrain() -> void:
	for i in TERRAIN_CASES.size():
		var gen := WorldGen.new(TERRAIN_CASES[i][0], 48, TERRAIN_CASES[i][1])
		var got := _land_hash(gen)
		_check(got == TERRAIN_GOLDEN[i], "the land of world %d is laid out as before by the terrain's numbers" % i)
	var Terrain := load("res://src/shared/content/terrain.gd")
	var kept: Dictionary = Terrain.TERRAIN.duplicate(true)
	Terrain.TERRAIN.mount_rise = 25.0
	Terrain.TERRAIN.noise_hills = [0.01, 3.0]
	var gen := WorldGen.new(42)
	_check(gen.mount_rise == 25.0 and is_equal_approx(gen.n_hills.frequency, 0.01) and gen.n_hills.fractal_octaves == 3,
		"a new generator takes the terrain's numbers and noises")
	_check(_land_hash(gen) != TERRAIN_GOLDEN[0], "other numbers lay out other land")
	Terrain.TERRAIN = kept


## A hash of what the generator lays out of the land (heights, water, relief, the slow noises),
## not of what the loaded content puts on it (biomes, plants, materials): a map of the world from
## afar and three windows of cells.
func _land_hash(gen: WorldGen) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes([gen.spawn_guess, gen.coast_level]))
	var windows := [[-2048, -2048, 128, 128, 32], [gen.spawn_guess.x - 40, gen.spawn_guess.z - 40, 80, 80, 1],
		[700, -1300, 64, 64, 1], [-900, 400, 64, 64, 1]]
	for w: Array in windows:
		var lay: Dictionary = gen.lay_out(w[0], w[1], w[2], w[3], w[4])
		for k: String in ["heights", "water", "flags", "kind", "feature", "falls", "land", "coast", "river", "lake", "climb"]:
			h.update(var_to_bytes(lay[k]))
	return h.finish().hex_encode().substr(0, 16)


## The spawn's search lays the columns of its rings out a part of a side at a time
## (lay_out_apart): each column as a window of its own lays it out, so the spawn is the one
## a column at a time found (TERRAIN_GOLDEN pins it too); a search a column a call, and one
## the map of «New world» already finished, end on it.
func _test_spawn_search() -> void:
	var opts: Dictionary = TERRAIN_CASES[1][1]
	var gen := WorldGen.new(7, 48, opts, false)
	var same := true
	for side: Array in [[-400, -400, 16, 1], [304, -96, 1, 16], [-1024, 512, 7, 1]]:
		var lay := gen.lay_out_apart(side[0], side[1], side[2], side[3], 16)
		for j in side[2] * side[3]:
			var one := gen.lay_out(side[0] + j % side[2] * 16, side[1] + j / side[2] * 16, 1, 1)
			for k: String in ["heights", "water", "flags", "biome", "kind", "cut", "tops", "river", "lake", "coast", "frost"]:
				same = same and lay[k][j] == one[k][0]
			for g in one.grids.size():
				same = same and lay.grids[g][j] == one.grids[g][0]
	_check(same, "columns laid out apart are laid out as each alone")
	WorldGen._found_spawns.clear()
	var want := _spawn_alone(WorldGen.new(7, 48, opts, false))
	WorldGen._found_spawns.clear()
	var whole := WorldGen.new(7, 48, opts)
	_check(whole.spawn_guess == want, "the spawn is the one found a column at a time")
	WorldGen._found_spawns.clear()
	var slow := WorldGen.new(7, 48, opts, false)
	var calls := 0
	while not slow.seek_spawn(0):
		calls += 1
	_check(slow.spawn_guess == want and calls > 10, "a search a little a call finds the same spawn")
	var known := WorldGen.new(7, 48, opts, false)
	_check(known.seek_spawn(0) and known.spawn_guess == want, "a spawn found since the start is not looked for again")
	var other := WorldGen.new(7, 48, {}, false)
	_check(other.seeking and other._seek_key != known._seek_key, "another world's spawn is looked for")


## A world started in a biome its host chose (the setting `start`: StartFinder, StartLook), as «New world» makes it:
## the start is on dry land of the biome with fresh water, trees and food as near as the start's record asks, and the
## water told is there; with its land made a body stands by it on natural ground of the biome, and the camp has its spots.
const START_CASES := [[50000, "beach"], [50000, "volcanic"], [50000, "desert"], [57919, "swamp"], [57919, "taiga"]]


func _test_start_biomes() -> void:
	var rule: Dictionary = Starts.START
	for case: Array in START_CASES:
		var b := Biomes.named(case[1])
		var opts := StartCheck.options_of(0)
		opts.start = Biomes.start_number(b)
		var gen := WorldGen.new(case[0], 48, opts)
		var at := gen.spawn_guess
		var look := gen.start_look
		var lay := gen.lay_out(at.x, at.z, 1, 1)
		_check(not gen.start_missed and lay.biome[0] == b and lay.water[0] < 0 and lay.heights[0] + 1 == at.y,
			"a world chosen to start in %s starts on its dry land (%s)" % [case[1], at])
		_check(look.done and look.water <= rule.near_water and look.trees >= rule.near_trees and look.plants >= rule.near_food,
			"and has water, trees and food near (%s: %.0f cells, %.0f, %.0f)" % [case[1], look.water, look.trees, look.plants])
		var wet := _fresh_water(gen, Vector2i(at.x, at.z), ceili(look.water) + look.SPAN)
		_check(wet <= look.water + look.SPAN, "the fresh water near %s is where the look says (%.0f cells, %.0f by it)" % [case[1], wet, look.water])
		var key := WorldData.chunk_key(at.x, at.z)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				_ensure_stage(gen, key + Vector2i(dx, dz), WorldGen.SHAPED)
		var spot := WorldGen.find_spawn(gen.world, at, true)
		_check(maxi(absi(spot.x - at.x), absi(spot.z - at.z)) <= 8 and gen.world.wild_top(spot.x, spot.z) == spot.y - 1
			and gen.world.biome_at(spot.x, spot.z) == b, "a body stands by the start in %s on its ground (%s, %s)" % [case[1], at, spot])
		var placed := Placed.new()
		placed.read_footprints()
		placed.world = gen.world
		placed.start_camp((Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
		_check(placed.things.size() == rule.camp.size(), "the camp stands by the start in %s" % case[1])


## The cells straight from column `at` to the nearest fresh water within `reach` of it, every second column looked at:
## a lake, a river, a spring or a swamp's pool.
func _fresh_water(gen: WorldGen, at: Vector2i, reach: int) -> float:
	var best := INF
	var n := reach + 1
	for z in range(-reach, reach + 1, 2):
		var lay := gen.lay_out_apart(at.x - reach, at.y + z, n, 1, 2)
		for i in n:
			if lay.water[i] >= 0 and lay.feature[i] != WorldGen.OCEAN:
				best = minf(best, Vector2(i * 2 - reach, z).length())
	return best


## The start of a chosen biome is the same looked for a little a call, and known at once the second time; where the
## biome has no place fit for one within the record's reach, or no loaded bundle has it, the world starts where it does
## without a choice and says so (`start_missed`); a save keeps the start whatever the search would find now.
func _test_kept_start() -> void:
	var opts := StartCheck.options_of(0)
	opts.start = Biomes.start_number(Biomes.named("beach"))
	var whole := WorldGen.new(50000, 48, opts)
	WorldGen._found_spawns.clear()
	var slow := WorldGen.new(50000, 48, opts, false)
	var calls := 0
	while not slow.seek_spawn(0):
		calls += 1
	_check(slow.spawn_guess == whole.spawn_guess and calls > 10, "a start in a biome looked for a little a call is the same")
	var known := WorldGen.new(50000, 48, opts, false)
	_check(known.seek_spawn(0) and known.spawn_guess == whole.spawn_guess and known.start_look.water == whole.start_look.water,
		"a start found since the game began is not looked for again")
	opts.start = 0
	var usual := WorldGen.new(105433, 48, opts)
	var kept: Dictionary = Starts.START
	Starts.START = kept.duplicate(true)
	Starts.START.seek_reach = 128
	opts.start = Biomes.start_number(Biomes.named("stony_tundra"))
	var missed := WorldGen.new(105433, 48, opts)
	Starts.START = kept
	_check(missed.start_missed and missed.spawn_guess == usual.spawn_guess, "with no place in the biome the world starts as without a choice")
	opts.start = 12345
	_check(WorldGen.new(105433, 48, opts).start_missed, "nor does a biome no loaded bundle has")
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"spawn": missed.start_to_saved()}))
	opts.start = 0
	var again := WorldGen.new(50000, 48, opts, false)
	_check(again.start_to_saved().is_empty() and not again.take_start({}) and again.seeking, "a new world has no start kept")
	_check(again.take_start(saved) and not again.seeking and again.spawn_guess == missed.spawn_guess, "a save's start is taken as it is")


## A chunk's window takes the columns its neighbours' windows laid out (WorldGen._laid):
## the chunk is made the same as one made alone, whose window lays out all its own.
func _test_kept_columns() -> void:
	var opts: Dictionary = TERRAIN_CASES[1][1]
	var gen := WorldGen.new(826736555, 48, opts)
	var mid := Vector2i(gen.spawn_guess.x >> 4, gen.spawn_guess.z >> 4) + Vector2i(2, -1)
	for key: Vector2i in [mid + Vector2i(-1, -1), mid + Vector2i(1, 0), mid + Vector2i(0, 1), mid + Vector2i(-1, 1), mid]:
		gen.run(key, WorldGen.TERRAIN)
	var alone := WorldGen.new(826736555, 48, opts)
	alone.run(mid, WorldGen.TERRAIN)
	var a: WorldData.Chunk = gen.world.chunks[mid]
	var b: WorldData.Chunk = alone.world.chunks[mid]
	var same := a.cells == b.cells and a.natural == b.natural and a.biome == b.biome and a.frost == b.frost and a.air == b.air
	for k: String in ["heights", "water", "tops", "flags", "biome", "kind", "feature", "cut", "coast", "river", "climb"]:
		same = same and gen.layouts[mid][k] == alone.layouts[mid][k]
	_check(same, "a chunk made beside its neighbours is the one made alone")
	var ring := WorldGen.new(826736555, 48, opts)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			ring.run(mid + Vector2i(dx, dz), WorldGen.TERRAIN)
	_check(not ring._laid.has(mid) and ring._laid.has(mid + Vector2i(1, 0)),
		"the columns no window will ask for again are let go, the others kept")


## The spawn as seek_spawn found it before its parts (2026-12-10): a window a column.
func _spawn_alone(gen: WorldGen) -> Vector3i:
	var forest_t := gen._byte(0.3)
	var land := Vector3i(0, gen.size_y - 1, 0)
	var met := false
	while gen._seek.x < WorldGen.SPAWN_RINGS:
		var x := gen._seek.z * 16
		var z := gen._seek.y * 16
		gen._seek_next()
		var lay := gen.lay_out(x, z, 1, 1)
		var h: int = lay.heights[0]
		if lay.water[0] >= 0 or lay.flags[0] & WorldGen.SHEER_TOP:
			continue
		if not met:
			met = true
			land = Vector3i(x, h + 1, z)
		var forest: PackedByteArray = lay.grids[8]
		if (Biomes.CLIMATE.is_empty() or Biomes.spawn_ok(lay.biome[0])) and h >= gen.sea + 3 and h <= gen.sea + 8 \
				and forest[0] <= forest_t and lay.river[0] > 12.0 and gen._calm_around(x, z):
			return Vector3i(x, h + 1, z)
	return land


func _test_generation() -> void:
	var a := _land(42)
	var b := _land(42)
	var c := _land(43)
	var keys: Array = a.area
	_check(_same(a.world, b.world, keys), "same seed gives the same world")
	_check(not _same(a.world, c.world, keys), "different seeds give different worlds")
	var counts := {}
	for key: Vector2i in keys:
		for m in a.world.chunks[key].cells:
			counts[m] = counts.get(m, 0) + 1
	# Water may lie beyond the area round the spawn: the chunk of the nearest lake then.
	if counts.get(Mat.WATER, 0) == 0:
		var lake: Vector2i = a.gen.find_place("lake", Vector2i(a.gen.spawn_guess.x, a.gen.spawn_guess.z))
		var key := WorldData.chunk_key(lake.x, lake.y)
		_ensure_stage(a.gen, key, WorldGen.TERRAIN)
		for m in a.world.chunks[key].cells:
			counts[m] = counts.get(m, 0) + 1
	for m in [Mat.GRASS, Mat.STONE, Mat.WATER, Mat.DIRT]:
		_check(counts.get(m, 0) > 0, "world contains %s" % Mat.NAMES[m])
	var w: WorldData = a.world
	var spawn := WorldGen.find_spawn(w, a.gen.spawn_guess)
	_check(spawn.y > w.sea_level, "spawn is above the sea")
	_check(w.get_cell(spawn.x, spawn.y, spawn.z) == Mat.AIR, "spawn cell is free")
	# The world does not depend on the order its chunks are made in: generated
	# chunk by chunk from the other corner, stage by stage, it is the same as
	# generated at once.
	var gen := WorldGen.new(42, 40)
	for i in range(keys.size() - 1, -1, -1):
		_ensure_stage(gen, keys[i], WorldGen.SHAPED)
	_check(_same(gen.world, w, keys), "chunks made in another order give the same cells and shapes")
	_check(gen.world.trees == w.trees and gen.world.bushes == w.bushes and gen.world.tree_pieces == w.tree_pieces
		and gen.world.tree_age == w.tree_age and gen.world.fields == w.fields,
		"and the same trees, great ones too, bushes, undergrowth and pieces of wood")
	# Chunks dropped far away are made again the same, with the crowns of the trees
	# around that reach into them: a chunk of the area, a planted one beside it and
	# one with terrain only beyond that.
	var first: Vector2i = keys[0]
	var dropped: Array[Vector2i] = [first + Vector2i(1, 1), first + Vector2i(-1, 1), first + Vector2i(-2, 2)]
	for g in [gen, a.gen]:
		_ensure_stage(g, dropped[2], WorldGen.TERRAIN)
	var stages: Array[int] = []
	for k in dropped:
		stages.append(gen.stage_of(k))
		gen.forget(k)
	for i in dropped.size():
		_ensure_stage(gen, dropped[i], stages[i])
	for k in keys:
		_ensure_stage(gen, k, WorldGen.SHAPED)
	_check(_same_cells(gen.world, w, keys + dropped) and _same_view(gen, gen.world, w, keys + dropped),
		"chunks dropped and made again are the same")
	_check(gen.world.trees == w.trees and gen.world.bushes == w.bushes, "and so are their trees and bushes")
	# Water above the sea never leaks: nothing open under it, and no air beside it.
	var leaks := _leaks(w, keys)
	_check(leaks == 0, "water above the sea does not leak (%d leaks)" % leaks)
	# Sand lies deep: under a sand top, its own layers (Mat.layers), then dirt or stone.
	var shore: Vector2i = a.gen.find_place("beach", Vector2i(a.gen.spawn_guess.x, a.gen.spawn_guess.z))
	var shore_key := WorldData.chunk_key(shore.x, shore.y)
	_ensure_stage(a.gen, shore_key, WorldGen.TERRAIN)
	var deep := Mat.layers[Mat.BEACH]
	var sandy := 0
	var bedded := 0
	for lz in WorldData.CHUNK:
		for lx in WorldData.CHUNK:
			var x := shore_key.x * WorldData.CHUNK + lx
			var z := shore_key.y * WorldData.CHUNK + lz
			var y := w.size_y - 1
			while y > 0 and w.get_cell(x, y, z) in [Mat.AIR, Mat.WATER]:
				y -= 1
			if w.get_cell(x, y, z) != Mat.BEACH or y <= deep:
				continue
			sandy += 1
			var bed := w.get_cell(x, y - deep - 1, z)
			if range(1, deep + 1).all(func(d: int) -> bool: return w.get_cell(x, y - d, z) == Mat.BEACH) \
					and (bed == Mat.DIRT or bed == Mat.STONE):
				bedded += 1
	_check(deep >= 2 and sandy > 0 and bedded == sandy,
		"sand on the surface has %d more layers of sand under it (%d of %d columns)" % [deep, bedded, sandy])
	# Settings change the world: more water, a different world.
	var wet := WorldGen.new(42, 40, {"water": 2})
	_check(wet.coast_level > a.gen.coast_level, "more water lifts the coast")
	# A river runs into a lake without a step in its bed: where a river column
	# meets the lake, the lake floor is seldom higher (only beside the channel).
	var mouth := WorldGen.new(20261018).lay_out(72, -1844, 256, 256)
	var meets := 0
	var steps := 0
	for j in mouth.feature.size():
		if mouth.feature[j] != WorldGen.RIVER or j < 256 or j >= 255 * 256 or j % 256 == 0 or j % 256 == 255:
			continue
		for dj: int in [-1, 1, -256, 256]:
			if mouth.feature[j + dj] in [WorldGen.LAKE, WorldGen.OCEAN]:
				meets += 1
				if mouth.heights[j + dj] > mouth.heights[j]:
					steps += 1
	_check(meets > 0 and steps * 4 < meets, "rivers flow into lakes without a step (%d of %d higher)" % [steps, meets])
	# A lake by the sea keeps a shore between them: it never opens into the shallows
	# with its floor deeper than theirs (seed 105 has one by its spawn).
	var bay := WorldGen.new(105, 48, {"relief": 1, "climate": 1, "caves": 0}).lay_out(280, -92, 128, 128)
	_check(_cut_lakes(bay) == 0, "no lake opens into the sea below its shallows (%d edges)" % _cut_lakes(bay))
	# Where a river above a rapid runs past land laid out below it, its bank slopes
	# down from the water instead of standing as a wall one column thick (seed 100).
	var falls := WorldGen.new(100, 48, {"relief": 1, "climate": 1, "caves": 0}).lay_out(-307, -193, 96, 96)
	_check(_bank_walls(falls) == 0, "no one-column walls along rivers (%d)" % _bank_walls(falls))


## Edges where a lake column meets the sea with its floor two levels or more below it.
func _cut_lakes(lay: Dictionary) -> int:
	var w: int = lay.w
	var out := 0
	for j in range(w, lay.feature.size() - w):
		if lay.feature[j] != WorldGen.LAKE or j % w == 0 or j % w == w - 1:
			continue
		for dj: int in [-1, 1, -w, w]:
			if lay.feature[j + dj] == WorldGen.OCEAN and lay.heights[j + dj] - lay.heights[j] >= 2:
				out += 1
	return out


## Dry columns at the level of the river beside them with the ground across two levels
## or more below: a wall one column thick.
func _bank_walls(lay: Dictionary) -> int:
	var w: int = lay.w
	var out := 0
	for j in range(w, lay.feature.size() - w):
		if lay.water[j] >= 0 or j % w == 0 or j % w == w - 1:
			continue
		for dj: int in [-1, 1, -w, w]:
			if lay.feature[j - dj] == WorldGen.RIVER and lay.water[j - dj] == lay.heights[j] \
					and lay.water[j + dj] < 0 and lay.heights[j] - lay.heights[j + dj] >= 2:
				out += 1
	return out


## Cells of water above the sea in the chunks `keys` with air under them, or air beside
## them that is not over lower water (a waterfall).
func _leaks(w: WorldData, keys: Array) -> int:
	var leaks := 0
	for key: Vector2i in keys:
		var ch: WorldData.Chunk = w.chunks[key]
		for col in WorldData.LAYER:
			var water: int = ch.water[col]
			var x: int = key.x * 16 + (col & 15)
			var z: int = key.y * 16 + (col >> 4)
			while water != 0:
				var bit := water & -water
				water ^= bit
				var y := WorldData.level_of(bit)
				if y <= w.sea_level:
					continue
				if w.get_cell(x, y - 1, z) == Mat.AIR:
					leaks += 1
				for d: Vector2i in WorldData.SIDES:
					if w.get_cell(x + d.x, y, z + d.y) == Mat.AIR and w.water_col(x + d.x, z + d.y) & (bit - 1) == 0:
						leaks += 1
	return leaks


## Mountains rise to snowy rock near the top of the world; rivers come down them over
## waterfalls and rapids and part into deltas at the sea; caves open in their sides.
func _test_mountains() -> void:
	var gen := WorldGen.new(20261018)
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	var peak := gen.find_place("peak", near)
	var top := gen.lay_out(peak.x - 32, peak.y - 32, 64, 64)
	var highest := 0
	var bare := 0
	for j in top.heights.size():
		highest = maxi(highest, top.heights[j])
		if top.heights[j] >= gen.sea + gen.rock_line + 3 and top.water[j] < 0:
			bare += 1 if top.tops[j] in [Mat.SCREE, Mat.STONE] else 0
	_check(peak != near and highest >= gen.size_y - 8, "high mountains reach near the top of the world (%d)" % highest)
	_check(bare > 0, "their high slopes are bare scree and stone")
	var w: WorldData = gen.world
	_check(w.peak_snow(w.sea_level + WorldData.SNOW_LINE + 2, peak.x, peak.y) == 1.0 and w.peak_snow(w.sea_level + 10, peak.x, peak.y) == 0.0
		and top.frost[32 * 64 + 32] == 255, "snow lies all year above the snow line only")
	_test_snowless_desert()
	_test_hillsides()
	_test_edges()
	_test_grounds()
	# A waterfall: river water beside air over water two levels or more below, the
	# same whichever order its chunks are made in, and nothing leaks.
	var fall := gen.find_place("waterfall", near)
	var from := WorldData.chunk_key(fall.x, fall.y) - Vector2i(1, 1)
	gen.generate_area(from, from + Vector2i(3, 3))
	var keys := []
	for cz in range(from.y, from.y + 3):
		for cx in range(from.x, from.x + 3):
			keys.append(Vector2i(cx, cz))
	var drops := 0
	for dz in range(-16, 17):
		for dx in range(-16, 17):
			var x := fall.x + dx
			var z := fall.y + dz
			var y := WorldData.top_level(w.water_col(x, z))
			if y <= w.sea_level or w.get_cell(x, y + 1, z) != Mat.AIR:
				continue
			for d: Vector2i in WorldData.SIDES:
				if w.get_cell(x + d.x, y, z + d.y) == Mat.AIR and w.get_cell(x + d.x, y - 1, z + d.y) == Mat.AIR:
					drops += 1
	_check(drops > 0, "rivers in the mountains fall over steps")
	_check(_leaks(w, keys) == 0, "and their water does not leak")
	var other := WorldGen.new(20261018)
	for i in range(keys.size() - 1, -1, -1):
		_ensure_stage(other, keys[i], WorldGen.SHAPED)
	_check(_same(other.world, w, keys), "made in another order the falls are the same")
	_check(gen.find_place("rapids", near) != near and gen.find_place("delta", near) != near,
		"rivers have rapids, and deltas at the sea")
	# A cave cut into a mountain's side: open to the air at its mouth, under a roof
	# further in.
	# (In ranges, which are steep: few of the old mountains here are.)
	gen = WorldGen.new(20261018, 48, {"relief": 1})
	w = gen.world
	var mountain := gen.find_place("mountain", Vector2i(gen.spawn_guess.x, gen.spawn_guess.z))
	var cave := []
	for gz in range(-16, 17):
		for gx in range(-16, 17):
			if cave.is_empty():
				cave = gen._tunnel(floori(mountain.x / float(WorldGen.TUNNEL_GRID)) + gx,
					floori(mountain.y / float(WorldGen.TUNNEL_GRID)) + gz)
	_check(not cave.is_empty(), "mountains have caves in their sides")
	if not cave.is_empty():
		var mouth := Vector2(cave[0], cave[1])
		var floor_y: int = cave[3]
		var key := WorldData.chunk_key(int(mouth.x), int(mouth.y))
		gen.generate_area(key - Vector2i(2, 2), key + Vector2i(3, 3))
		var roofed := 0
		for along in range(4, WorldGen.TUNNEL_LEN):
			var p: Vector2 = mouth + cave[2] * along
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var x := int(p.x) + dx
					var z := int(p.y) + dz
					if w.get_cell(x, floor_y + 1, z) == Mat.AIR and w.surface_y(x, z) > floor_y + 4:
						roofed += 1
		_check(roofed > 0, "a gallery runs into the mountain under its roof (%d cells)" % roofed)


## The caves setting: more caves under the ground, more mouths and more galleries cut
## into mountain sides the higher it is.
func _test_caves() -> void:
	var counts := []
	for level in 3:
		var gen := WorldGen.new(20261018, 48, {"caves": level, "relief": 1})
		var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
		var mountain := gen.find_place("mountain", near)
		var tunnels := 0
		for gz in range(-16, 17):
			for gx in range(-16, 17):
				if not gen._tunnel(floori(mountain.x / float(WorldGen.TUNNEL_GRID)) + gx,
						floori(mountain.y / float(WorldGen.TUNNEL_GRID)) + gz).is_empty():
					tunnels += 1
		var key := WorldData.chunk_key(mountain.x, mountain.y)
		gen.generate_area(key - Vector2i(1, 1), key + Vector2i(2, 2))
		var hollow := 0
		var mouths := 0
		var lay := gen.lay_out(key.x * WorldData.CHUNK - 32, key.y * WorldData.CHUNK - 32, 96, 96)
		for f in lay.flags:
			mouths += 1 if f & WorldGen.ENTRANCE else 0
		for dz in range(-WorldData.CHUNK, 2 * WorldData.CHUNK):
			for dx in range(-WorldData.CHUNK, 2 * WorldData.CHUNK):
				var x := key.x * WorldData.CHUNK + dx
				var z := key.y * WorldData.CHUNK + dz
				var top := gen.world.surface_y(x, z)
				for y in range(1, top - 3):
					hollow += 1 if gen.world.get_cell(x, y, z) == Mat.AIR else 0
		counts.append([tunnels, mouths, hollow])
	_check(counts[0][0] < counts[1][0] and counts[1][0] < counts[2][0], "more caves in mountain sides with the setting %s" % [counts])
	_check(counts[0][1] < counts[1][1] and counts[1][1] < counts[2][1], "more cave mouths with the setting")
	_check(counts[0][2] < counts[1][2] and counts[1][2] < counts[2][2], "more hollows under the ground with the setting")
	_check(WorldGen.new(20261018).settings.caves == 1, "a world made before the setting keeps its caves")


## Landscape 1 (new worlds): biomes several times wider than before, rivers deeper
## (to river_deep) and wider; a world made before keeps its landscape.
func _test_landscape() -> void:
	_check(WorldGen.new(20261018).settings.landscape == 0, "a world made before the landscape keeps its own")
	var old_gen := WorldGen.new(20261018, 48, {"relief": 1, "climate": 1, "cave_shape": 1}, false)
	var gen := WorldGen.new(20261018, 48, {"relief": 1, "climate": 1, "cave_shape": 1, "landscape": 1}, false)
	var edges := []
	for g: WorldGen in [old_gen, gen]:
		var lay := g.lay_out(-4096, -4096, 128, 128, 64)
		var count := 0
		for z in 128:
			for x in 127:
				var j := z * 128 + x
				if lay.biome[j] != lay.biome[j + 1] and _by_climate(lay.biome[j]) and _by_climate(lay.biome[j + 1]):
					count += 1
		edges.append(count)
	_check(edges[1] * 2 < edges[0], "wide climate biomes have under half the edges (%d, before %d)" % [edges[1], edges[0]])
	var deepest := []
	for g: WorldGen in [old_gen, gen]:
		var at := g.find_place("river", Vector2i(g.spawn_guess.x, g.spawn_guess.z))
		var lay := g.lay_out(at.x - 48, at.y - 48, 96, 96)
		var most := 0
		for j in lay.water.size():
			if lay.feature[j] == WorldGen.RIVER:
				most = maxi(most, lay.water[j] - lay.heights[j])
		deepest.append(most)
	_check(deepest[0] <= 2 and deepest[1] >= 3, "rivers run deeper (%d, before %d)" % [deepest[1], deepest[0]])


## Volcanic land (landscape 1, Biomes.VOLCANIC): rare regions of basalt, black sand and
## ash with cones whose craters are floored with lava, and hot springs; none in a world
## made before the landscape.
func _test_volcanic() -> void:
	var v := Biomes.VOLCANIC
	_check(v >= 0 and not v in Biomes.CLIMATE and Biomes.where(v) == "volcanic", "volcanic land is a biome no climate picks")
	var basalt := Mat.index("resources:basalt")
	var black := Mat.index("resources:black_sand")
	var ash := Mat.index("resources:ash")
	var lava := Mat.index("resources:lava")
	_check(basalt >= 0 and Biomes.top(v, {}) == basalt and Biomes.stone_as(v) == black and Biomes.clay_as(v, {}) == ash
		and Biomes.stone_as(Biomes.named("forest")) == Mat.STONE, "volcanic land lays basalt with black sand and ash")
	var old_gen := WorldGen.new(20261018, 48, {"relief": 1, "climate": 1, "cave_shape": 1}, false)
	var gen := WorldGen.new(20261018, 48, {"relief": 1, "climate": 1, "cave_shape": 1, "landscape": 1}, false)
	var shares := []
	for g: WorldGen in [old_gen, gen]:
		var lay := g.lay_out(-8000, -8000, 160, 160, 100)
		var n := 0
		var land := 0
		for j in lay.biome.size():
			if lay.heights[j] >= g.sea and lay.water[j] < 0:
				land += 1
				n += int(lay.biome[j] == v)
		shares.append(float(n) / maxi(land, 1))
	_check(shares[0] == 0.0 and shares[1] > 0.005 and shares[1] < 0.12,
		"volcanic land is rare and only in new worlds (%.3f of the land, before %.3f)" % [shares[1], shares[0]])
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	var at := gen.find_place("crater", near, 12000)
	_check(at != near, "a crater lies within reach")
	var lay := gen.lay_out(at.x - 40, at.y - 40, 80, 80)
	var crater := 0
	var lava_top := 0
	var rim := 0
	for j in lay.biome.size():
		if lay.cut[j] == WorldGen.CRATER:
			crater += 1
			lava_top += int(lay.tops[j] == lava)
		elif lay.cut[j] == WorldGen.CONE:
			rim = maxi(rim, lay.heights[j])
	var floor_h: int = lay.heights[40 * 80 + 40]
	_check(crater > 10 and lava_top == crater and rim > floor_h and lay.biome[40 * 80 + 40] == v,
		"a crater is floored with lava under its cone's rim (%d columns, %d of lava, rim %d over %d)" % [crater, lava_top, rim, floor_h])
	var spring := gen.find_place("hot_spring", near, 12000, 4)
	var s_lay := gen.lay_out(spring.x, spring.y, 1, 1)
	_check(s_lay.water[0] > s_lay.heights[0] and s_lay.biome[0] == v and s_lay.tops[0] == black,
		"a hot spring stands over black sand in volcanic land")


static func _by_climate(b: int) -> bool:
	return b != Biomes.NONE and Biomes.RECORDS[b].where == "climate"


## The kinds of caves (Biomes.CAVES, where: cave): each region of a tier is one kind, and
## the halls of each kind have its own: mycelium, crystals, water, deep rock, lava; lava and
## deep rock only in the lower tier; lava and crystals shine (Mat.GLOW_SHIFT).
func _test_cave_kinds() -> void:
	_check(not Biomes.CAVES[0].is_empty() and not Biomes.CAVES[1].is_empty(), "kinds of caves for both tiers")
	var gen := WorldGen.new(20261018, 48, {"caves": 1, "cave_shape": 1, "relief": 1, "climate": 1, "landscape": 1}, false)
	_check(gen.cave_kind(1000, -2000, 0) == gen.cave_kind(1000, -2000, 0), "a column's kind of cave is the same each time")
	for pair: Array in [["mushroom_cave", "resources:mycelium"], ["crystal_cave", "resources:crystal"],
			["flooded_cave", "core:water"], ["deep_cave", "resources:deepstone"], ["lava_cave", "resources:lava"]]:
		var b := Biomes.named(pair[0])
		var tier := 1 if Biomes.of(b).tier == "lower" else 0
		var m := Mat.index(pair[1])
		# The first few regions of the kind near the spawn: a region may hold no hall
		# big enough for every part of its kind.
		var found := 0
		var tried := 0
		for r in range(0, 4000, 48):
			for k in 16:
				var p := Vector2i(int(cos(k * TAU / 16) * r), int(sin(k * TAU / 16) * r)) + Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
				if found > 0 or tried >= 4 or gen.cave_kind(p.x, p.y, tier) != b or gen.lay_out(p.x, p.y, 1, 1).heights[0] <= gen.sea + 8:
					continue
				tried += 1
				found += _cells_of(gen, WorldData.chunk_key(p.x, p.y), m)
		_check(found > 0, "the halls of a %s have %s (%d cells)" % [pair[0], pair[1], found])
	_check(Mat.shader_bits[Mat.index("resources:lava")] >> Mat.GLOW_SHIFT & 15 > 0, "lava shines by itself")
	_check(Mat.shader_bits[Mat.STONE] >> Mat.GLOW_SHIFT & 15 == 0, "stone does not")


## The places discovered (backlog 2к item 5, Places.look): a player near a grotto's mouth or
## a sinkhole notes it once, one far from it not; one in a hall of a crystal cave notes the
## cave; one in volcanic land notes it; the knowledge keeps them through a save.
func _test_places() -> void:
	var options := {"caves": 0, "cave_shape": 2, "relief": 1, "climate": 1, "landscape": 1, "shores": 1}
	var gen := WorldGen.new(20261018, 48, options)
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	for what: String in ["grotto", "sinkhole"]:
		var at := gen.find_place(what, near)
		var key := WorldData.chunk_key(at.x, at.y)
		gen.generate_area(key - Vector2i(2, 2), key + Vector2i(2, 2))
		var knows := Knowledge.new()
		var far := {"position": Vector3(at.x + Places.SEE + 20, 60, at.y) * WorldData.CELL}
		Places.look(far, knows, gen.world, gen)
		_check(knows.places.is_empty(), "a %s %d cells away is not seen" % [what, Places.SEE + 20])
		var by := {"position": Vector3(at.x + 6, gen.world.surface_y(at.x + 6, at.y), at.y) * WorldData.CELL}
		Places.look(by, knows, gen.world, gen)
		Places.look(by, knows, gen.world, gen)
		var mine := knows.places.filter(func(p: Array) -> bool: return p[0] == what)
		_check(mine.size() == 1 and (Vector2i(mine[0][1], mine[0][2]) - at).length() < 2,
			"a %s 6 cells away is noted once, at its spot (%s)" % [what, knows.places])
		var again := Knowledge.new()
		again.from_dict(JSON.parse_string(JSON.stringify(knows.to_dict())))
		_check(again.places == knows.places, "the places found are kept through a save")
	# A hall of a crystal cave (cave shape 1, the upper tier).
	var cave_gen := WorldGen.new(20261018, 48, {"caves": 1, "cave_shape": 1, "relief": 1, "climate": 1, "landscape": 1}, false)
	var crystal := Biomes.named("crystal_cave")
	var hall := Vector3i.MAX
	var tried := 0
	for r in range(0, 6000, 48):
		for k in 16:
			var p := Vector2i(int(cos(k * TAU / 16) * r), int(sin(k * TAU / 16) * r)) + Vector2i(cave_gen.spawn_guess.x, cave_gen.spawn_guess.z)
			if hall != Vector3i.MAX or tried >= 6 or cave_gen.cave_kind(p.x, p.y, 0) != crystal \
					or cave_gen.lay_out(p.x, p.y, 1, 1).heights[0] <= cave_gen.sea + 8:
				continue
			tried += 1
			var key := WorldData.chunk_key(p.x, p.y)
			cave_gen.generate_area(key - Vector2i(1, 1), key + Vector2i(1, 1))
			hall = _hall_in(cave_gen, key, crystal)
	_check(hall != Vector3i.MAX, "a hall of a crystal cave is found")
	if hall != Vector3i.MAX:
		var knows := Knowledge.new()
		Places.look({"position": Vector3(hall) * WorldData.CELL}, knows, cave_gen.world, cave_gen)
		_check(knows.places.any(func(p: Array) -> bool: return p[0] == "biomes:crystal_cave"), "one standing in it notes a crystal cave (%s)" % [knows.places])
	# Volcanic land, seen from its middle.
	var v_at := cave_gen.find_place("volcanic", Vector2i(cave_gen.spawn_guess.x, cave_gen.spawn_guess.z), 20000, 32)
	var v_key := WorldData.chunk_key(v_at.x, v_at.y)
	cave_gen.generate_area(v_key - Vector2i(2, 2), v_key + Vector2i(2, 2))
	var v_knows := Knowledge.new()
	Places.look({"position": Vector3(v_at.x, cave_gen.world.surface_y(v_at.x, v_at.y), v_at.y) * WorldData.CELL}, v_knows,
		cave_gen.world, cave_gen)
	_check(v_knows.places.any(func(p: Array) -> bool: return p[0] == "biomes:volcanic"), "one in volcanic land notes it (%s)" % [v_knows.places])


## A column's air under the ground in a hall of cave kind `kind` in chunk `key`: where a player
## stands (the floor's level + 1), Vector3i.MAX for none.
static func _hall_in(gen: WorldGen, key: Vector2i, kind: int) -> Vector3i:
	for lz in WorldData.CHUNK:
		for lx in WorldData.CHUNK:
			var x := key.x * WorldData.CHUNK + lx
			var z := key.y * WorldData.CHUNK + lz
			for y in range(2, gen.sea):
				if gen.world.get_cell(x, y, z) == Mat.AIR and gen.world.get_cell(x, y - 1, z) != Mat.AIR \
						and gen.world.earth_above(x, z, y + 1, Places.SEE) >= Places.ROOF and gen.cave_kind_at(x, y, z) == kind:
					return Vector3i(x, y, z)
	return Vector3i.MAX


## The cells of material `m` under the ground in the 5×5 chunks round chunk `key`.
func _cells_of(gen: WorldGen, key: Vector2i, m: int) -> int:
	gen.generate_area(key - Vector2i(2, 2), key + Vector2i(2, 2))
	var found := 0
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var x0 := (key.x + dx) * WorldData.CHUNK
			var z0 := (key.y + dz) * WorldData.CHUNK
			for lz in WorldData.CHUNK:
				for lx in WorldData.CHUNK:
					var top := gen.world.surface_y(x0 + lx, z0 + lz)
					for y in range(1, top - 2):
						if gen.world.get_cell(x0 + lx, y, z0 + lz) == m:
							found += 1
	return found


## Cave shape 1 (new worlds): halls and galleries no lower than three cells, so there
## are no slits to squeeze through; the way in is a descent from the surface that one
## walks back up; no water leaks into them; the same in any order.
func _test_cave_shape() -> void:
	_check(WorldGen.new(20261018).settings.cave_shape == 0, "a world made before the cave shape keeps its caves")
	var gen := WorldGen.new(20261018, 48, {"caves": 1, "cave_shape": 1, "relief": 1, "climate": 1})
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	var at := gen.find_place("mountain", near)
	var key := WorldData.chunk_key(at.x, at.y)
	gen.generate_area(key - Vector2i(2, 2), key + Vector2i(2, 2))
	var w := gen.world
	var keys := []
	for dz in range(-2, 2):
		for dx in range(-2, 2):
			keys.append(key + Vector2i(dx, dz))
	var lay := gen.lay_out(key.x * WorldData.CHUNK - 32, key.y * WorldData.CHUNK - 32, 64, 64)
	var low := 0
	var hollow := 0
	for lz in 64:
		for lx in 64:
			var x: int = lay.x0 + lx
			var z: int = lay.z0 + lz
			var top: int = lay.heights[lz * 64 + lx]
			var run := 0
			for y in range(1, top + 2):
				var air := w.get_cell(x, y, z) == Mat.AIR
				if air:
					run += 1
					hollow += 1
					continue
				if run > 0 and run < 3:
					low += 1
				run = 0
	_check(hollow > 2000, "cave shape 1 hollows the ground (%d cells)" % hollow)
	_check(low == 0, "no cave is lower than three cells (%d)" % low)
	# Whatever a body falls into round here, it walks out of: caves too.
	var traps := EscapeMap.find(gen, at, 128)
	_check(traps.trapped == 0 and traps.caves > 50,
		"a body walks out of every hollow and cave it gets into (%d trapped, %d cave stands)" % [traps.trapped, traps.caves])
	_check(_leaks(w, keys) == 0, "no water leaks into the halls")
	# The same chunk made alone in a fresh generator is the same.
	var again := WorldGen.new(20261018, 48, {"caves": 1, "cave_shape": 1, "relief": 1, "climate": 1})
	again.generate_area(key, key + Vector2i(1, 1))
	var same := true
	for y in 48:
		for lz in 16:
			for lx in 16:
				var x := key.x * 16 + lx
				var z := key.y * 16 + lz
				if gen.world.get_cell(x, y, z) != again.world.get_cell(x, y, z):
					same = false
	_check(same, "cave shape 1 cuts the same in any order")


## Cave shape 2: grottos at the foot of steep slopes, open to the side through a wide mouth
## into a hall under a roof, and sinkholes in the plains: a body walks out of both, and a
## chunk cut alone is the same.
func _test_grottos() -> void:
	var options := {"caves": 0, "cave_shape": 2, "relief": 1, "climate": 1, "landscape": 1, "shores": 1}
	var gen := WorldGen.new(20261018, 48, options)
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	for what: String in ["grotto", "sinkhole"]:
		var at := gen.find_place(what, near)
		_check(at != near, "a %s lies near the spawn" % what)
		var key := WorldData.chunk_key(at.x, at.y)
		gen.generate_area(key - Vector2i(3, 3), key + Vector2i(3, 3))
		var lay := gen.lay_out(at.x - 24, at.y - 24, 48, 48)
		var roofed := 0
		var open := 0
		for j in 48 * 48:
			if lay.grotto[j] > 0:
				var x: int = lay.x0 + j % 48
				var z: int = lay.z0 + j / 48
				var top: int = gen.world.surface_y(x, z)
				if top > lay.vault[j]:
					roofed += 1
				else:
					open += 1
		_check(roofed > 200 and open > 20, "a %s is a hall under a roof (%d columns) open to the sky (%d)" % [what, roofed, open])
		var traps := EscapeMap.find(gen, at, 96)
		_check(traps.trapped == 0, "a body walks out of a %s (%d trapped)" % [what, traps.trapped])
		var again := WorldGen.new(20261018, 48, options)
		again.generate_area(key, key + Vector2i(1, 1))
		var same := true
		for y in 48:
			for lz in 16:
				for lx in 16:
					var x := key.x * 16 + lx
					var z := key.y * 16 + lz
					if gen.world.get_cell(x, y, z) != again.world.get_cell(x, y, z):
						same = false
		_check(same, "a %s cuts the same in any order" % what)
	var old := WorldGen.new(20261018, 48, {"caves": 0, "cave_shape": 1, "relief": 1, "climate": 1, "landscape": 1, "shores": 1})
	_check(old.find_place("grotto", near) == near and old.find_place("sinkhole", near) == near,
		"worlds of cave shape 1 have no grottos or sinkholes")


## Relief 1: ranges with gorges, tors, mesas with banded walls and canyons, the same
## whichever order the chunks are made in; worlds without the setting keep relief 0.
func _test_relief() -> void:
	_check(WorldGen.new(20261018).settings.relief == 0, "a world made before the relief setting keeps its relief")
	var gen := WorldGen.new(20261018, 48, {"relief": 1})
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	for what in ["gorge", "tor", "mesa", "canyon"]:
		_check(gen.find_place(what, near) != near, "relief 1 has a %s" % what)
	# A gorge: ground on both sides of its floor rises sheer above it.
	var gorge := gen.find_place("gorge", near)
	var lay := gen.lay_out(gorge.x - 8, gorge.y - 8, 17, 17)
	var floor_h: int = lay.heights[8 * 17 + 8]
	var walls := 0
	for j in lay.heights.size():
		walls += 1 if lay.heights[j] >= floor_h + 4 else 0
	_check(walls > 0, "a gorge has walls over its floor")
	# A mesa: its walls are banded (clay and sand under its top), and its chunks are the
	# same made in another order.
	var mesa := gen.find_place("mesa", near)
	var from := WorldData.chunk_key(mesa.x, mesa.y) - Vector2i(1, 1)
	gen.generate_area(from, from + Vector2i(3, 3))
	var w: WorldData = gen.world
	var kinds := {}
	var top := w.surface_y(mesa.x, mesa.y)
	for y in range(w.sea_level, top - 1):
		kinds[w.get_cell(mesa.x, y, mesa.y)] = true
	_check(kinds.size() >= 3, "a mesa's walls are banded (%d kinds of layer)" % kinds.size())
	var keys := []
	for cz in range(from.y, from.y + 3):
		for cx in range(from.x, from.x + 3):
			keys.append(Vector2i(cx, cz))
	var other := WorldGen.new(20261018, 48, {"relief": 1})
	for i in range(keys.size() - 1, -1, -1):
		_ensure_stage(other, keys[i], WorldGen.SHAPED)
	_check(_same(other.world, w, keys), "made in another order the mesas are the same")
	_check(_leaks(w, keys) == 0, "and water does not leak there")


func _test_pictured() -> void:
	# Every look of every species drawn as pictures grows standing as that look, and its
	# stump cut as high as a smaller look's trunk is no tree of that look.
	var bad := []
	for species in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[species]
		if s.pictures.is_empty():
			continue
		var looks: Array = s.pictures.looks
		for i in looks.size():
			var col := Vector2i(25, 25)
			var scale := Growth.GREAT if i / int(s.pictures.variants) == Growth.GREAT_SIZE else 1.0
			while Growth.look_index(s, col, scale) != i:
				col.x += 2
			var w := _pictured_ground(col)
			Growth.place(w, col.x, 1, col.y, species, scale)
			if Growth.standing_look(w, col) != i:
				bad.append([s.id, i, "grown"])
				continue
			for j in looks.size():
				if looks[j].variant != looks[i].variant or looks[j].trunk >= looks[i].trunk:
					continue
				w = _pictured_ground(col)
				Growth.place(w, col.x, 1, col.y, species, scale)
				Felling.clear(w, Vector3i(col.x, 1 + looks[j].trunk, col.y))
				if Growth.standing_look(w, col) >= 0:
					bad.append([s.id, i, "stump %d" % looks[j].trunk])
	_check(bad.is_empty(), "every look grows standing, a stump is no smaller tree: %s" % [bad])


func _test_stumps() -> void:
	# A pictured tree felled at its foot leaves a stump of one log drawn as a picture
	# (Growth.stump_look); the stump felled again is uprooted: no log left, one lies by it.
	# Struck higher up its trunk (a player on a slope above it), it still leaves one log: a
	# taller stump was drawn as no stump, or, under a neighbour's crown, as a small tree
	# still standing, and never fell on screen (user 2026-12-07). Only the standing tree sheds
	# leaves and snow under the axe (TreeHits.crowned), never its stump (user 2026-12-07).
	var bad := []
	for species in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[species]
		if not Felling.keeps_stump(s):
			continue
		for top in [false, true]:
			var col := Vector2i(25, 25)
			var w := _pictured_ground(col)
			Growth.place(w, col.x, 1, col.y, species, 1.0)
			if not TreeHits.crowned(w, col):
				bad.append([s.id, "crown"])
			var struck := 1
			while top and w.get_cell(col.x, struck + 1, col.y) == Mat.LOG:
				struck += 1
			Felling.fell(w, Vector3i(col.x, struck, col.y), Vector2(1, 0))
			if w.get_cell(col.x, 1, col.y) != Mat.LOG or w.get_cell(col.x, 2, col.y) == Mat.LOG \
					or Growth.stump_look(w, col) < 0 or Growth.standing_look(w, col) >= 0:
				bad.append([s.id, struck, "stump"])
				continue
			if TreeHits.crowned(w, col):
				bad.append([s.id, "leaves off the stump"])
			var gone := Felling.fell(w, Vector3i(col.x, 1, col.y), Vector2(1, 0))
			if gone.size() != 1 or w.log_col(col.x, col.y) != 0 or Growth.stump_look(w, col) >= 0:
				bad.append([s.id, struck, "uproot"])
	_check(bad.is_empty(), "a felled tree leaves a stump, the stump is uprooted: %s" % [bad])


func _test_pieces() -> void:
	# A piece of wood lying in the woods (Growth.place_piece) is one log drawn as a picture
	# (Growth.piece_look), not a stump; the axe chops it up (Felling.cut_piece): the log goes,
	# the logs and twigs its kind gives lie by it; the record goes with a chunk's save.
	var bad := []
	var kinds := 0
	for species in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[species]
		for kind in TreeLooks.PIECES.size():
			if not s.pictures.get("pieces", {}).has(TreeLooks.PIECES[kind]):
				continue
			kinds += 1
			var col := Vector2i(25, 25)
			var w := _pictured_ground(col)
			Growth.place_piece(w, col.x, 1, col.y, species, kind)
			if Growth.piece_look(w, col) != kind or Growth.stump_look(w, col) >= 0 or Growth.standing_look(w, col) >= 0:
				bad.append([s.id, kind, "look"])
				continue
			var key := WorldData.chunk_key(col.x, col.y)
			var copy := WorldData.new(48, Vector2i(col.x + 32, 64))
			copy.unpack_chunk(w.pack_chunk(key))
			if Growth.piece_look(copy, col) != kind:
				bad.append([s.id, kind, "save"])
			var gone := Felling.fell(w, Vector3i(col.x, 1, col.y), Vector2(1, 0))
			var lying := 0
			for k in w.drops:
				lying += w.drops[k].size()
			var d: Dictionary = s.pictures.pieces[TreeLooks.PIECES[kind]]
			var want: int = (d.logs if s.log != "" else 0) + (d.twigs if s.twig != "" else 0)
			if gone.size() != 1 or w.log_col(col.x, col.y) != 0 or Growth.piece_look(w, col) >= 0 or lying == 0 \
					or lying > want:
				bad.append([s.id, kind, "chop", gone.size(), lying, want])
	_check(kinds > 0 and bad.is_empty(), "a piece of wood is drawn, kept and chopped up: %d kinds, %s" % [kinds, bad])


func _test_pictured_shadow() -> void:
	# A grown tree, drawn in 3D, casts its own shadow (TreeVolumes, tree_volume.gdshader's
	# CASTER copy), not Foliage's discs round its crown; a young tree drawn in leaf clusters
	# (a species without 3D young looks: none are read here) still casts those.
	var col := Vector2i(25, 25)
	var key := Vector2i(col.x / 16, col.y / 16) * 16
	var oak := Trees.index("plants:oak")
	var sapling: String = Items.get_item("plants:acorn").get("crop", "")
	var cast := {}
	for young in [false, true]:
		var w := _pictured_ground(col)
		if young:
			w.set_field(Vector3i(col.x, 0, col.y), [sapling, 0.0, 1.0])
			Growth.place_young(w, col.x, 1, col.y, oak)
		else:
			Growth.place(w, col.x, 1, col.y, oak, 1.0)
		cast[young] = Foliage.build_chunk(w, key.x, key.y, 16).shadows[0]
	_check(cast[false] == 0, "a grown tree, drawn in 3D, casts no crown discs: %d" % cast[false])
	_check(cast[true] > 0, "a young tree, drawn in leaf clusters, casts its crown discs: %d" % cast[true])


## A world of grass round column `col`, for one tree.
func _pictured_ground(col: Vector2i) -> WorldData:
	var w := WorldData.new(48, Vector2i(col.x + 32, 64))
	for z in range(col.y - 14, col.y + 15):
		for x in range(col.x - 14, col.x + 15):
			w.set_cell(x, 0, z, Mat.GRASS)
	return w


func _test_regrow() -> void:
	# A tree of a species drawn as pictures grown before it was (an old save's crown) is
	# grown again as its look; a stump stays as it is; only the trees of a chunk saved
	# before the species' pictures are grown again.
	var oak := Trees.index("plants:oak")
	if Trees.SPECIES[oak].pictures.is_empty():
		return
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.GRASS)
	var col := Vector2i(15, 15)
	w.add_tree(col.x, col.y, oak)
	var old: Array[Vector3i] = old_tree(w, col.x, 1, col.y, Trees.SPECIES[oak])
	Growth.fill(w, old, 0, old.size())
	var was := _leaf_cols(w, Rect2i(0, 0, 32, 32))
	var crown := Growth.regrow(w, col, oak, 40)
	Growth.fill(w, crown, 0, crown.size())
	_check(not crown.is_empty() and _leaf_cols(w, Rect2i(0, 0, 32, 32)) != was and Growth.standing_look(w, col) >= 0,
		"an old oak is grown again as its look")
	var since: int = Trees.SPECIES[oak].pictures.since
	_check(Growth.outgrown([[col, oak]], since).is_empty() and Growth.outgrown([[col, oak]], since - 1).size() == 1,
		"the trees of a chunk saved at their species' looks are not grown again, of one saved before they are")
	var stump := Vector2i(7, 7)
	w.add_tree(stump.x, stump.y, oak)
	w.set_cell(stump.x, 1, stump.y, Mat.LOG)
	w.set_cell(stump.x, 2, stump.y, Mat.LOG)
	_check(Growth.regrow(w, stump, oak, 40).is_empty() and w.get_cell(stump.x, 1, stump.y) == Mat.LOG,
		"a stump is not grown again")
	_test_regrow_conifer()


func _test_regrow_conifer() -> void:
	# An old conifer (the tiers or lobes of the leaf clusters) is grown again as its look,
	# a cone's trunk up inside its crown as the old one's; a chunk saved before its looks
	# grows it again, one saved at them not.
	var oak := Trees.index("plants:oak")
	for key in ["plants:spruce", "plants:fir", "plants:larch", "plants:pine"]:
		var species := Trees.index(key)
		if species < 0 or Trees.SPECIES[species].pictures.is_empty():
			continue
		var s: Dictionary = Trees.SPECIES[species]
		var w := WorldData.new(48, Vector2i(32, 32))
		for z in 32:
			for x in 32:
				w.set_cell(x, 0, z, Mat.GRASS)
		var col := Vector2i(15, 15)
		w.add_tree(col.x, col.y, species)
		var old: Array[Vector3i] = old_tree(w, col.x, 1, col.y, s)
		Growth.fill(w, old, 0, old.size())
		var was := _leaf_cols(w, Rect2i(0, 0, 32, 32))
		var crown := Growth.regrow(w, col, species, 48)
		Growth.fill(w, crown, 0, crown.size())
		var look := Growth.standing_look(w, col)
		_check(not crown.is_empty() and _leaf_cols(w, Rect2i(0, 0, 32, 32)) != was and look >= 0,
			"an old %s is grown again as its look" % key)
		if look >= 0 and s.shape == "cone":
			var trunk: int = s.pictures.looks[look].trunk
			var top := 0
			for p in crown:
				top = maxi(top, p.y)
			_check(trunk > top / 2, "a %s's trunk goes up inside its crown (%d logs, crown to %d)" % [key, trunk, top])
		var since: int = s.pictures.since
		_check(Growth.outgrown([[col, species], [Vector2i(5, 5), oak]], since - 1).size() == 2
			and Growth.outgrown([[col, species]], since).is_empty(),
			"a chunk saved before the %s's looks grows it again (the broadleaf trees too: their crown cells were all fitted to the 3D looks at once), one saved at them not" % key)


## The leaves of the columns of `r`, a column after another.
static func _leaf_cols(w: WorldData, r: Rect2i) -> PackedInt64Array:
	var out := PackedInt64Array()
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(w.leaf_col(x, z))
	return out


func _test_trees() -> void:
	# Every species at every scale stays within the height it promises, so the
	# generator can tell whether a tree fits under the top of the world.
	var fits := true
	for species in Trees.SPECIES.size():
		for scale in [0.6, 0.8, 1.0, 1.3, Growth.GREAT]:
			for k in 12:
				var w := WorldData.new(40, Vector2i(32, 32))
				# On odd and even feet: the crown's points stand on even levels.
				var foot := 1 + k % 2
				Growth.place(w, 15, foot, 15, species, scale)
				var top := 0
				for c: WorldData.Chunk in w.chunks.values():
					for col in WorldData.LAYER:
						top = maxi(top, WorldData.top_level(c.leaf[col] | c.logs[col]))
				fits = fits and top + 1 - foot <= Growth.height(species, scale)
	_check(fits, "trees stay within Growth.height")
	var strips := _woods()
	var w: WorldData = strips.world
	var kinds := {}
	var trunks := true
	for at in w.trees:
		kinds[w.trees[at]] = true
		trunks = trunks and w.log_col(at.x, at.y) != 0
	_check(not w.trees.is_empty() and trunks, "every noted tree has a trunk")
	# The rare ones (a share of a few hundredths) may miss the few dozen trees of the strips.
	_check(_named("trees", Trees.SPECIES, ["biomes:taiga", "biomes:forest"], 0.1).all(func(k: int) -> bool: return kinds.has(k))
		and kinds.keys().all(func(k: int) -> bool: return k in _named("trees", Trees.SPECIES, Biomes.IDS)),
		"the generator grows every species the taiga and the forest name by a tenth or more, and only species some biome names: %s" % [kinds.keys()])
	# The grown trees of the taiga and the forest, conifers and broadleaf, are drawn as
	# their looks (in 3D, TreeVolumes): each stands as one (Growth.standing_look) but the young.
	var drawn := 0
	var pictured := 0
	for at: Vector2i in w.trees:
		if not Trees.SPECIES[w.trees[at]].pictures.is_empty():
			pictured += 1
			if Growth.standing_look(w, at) >= 0:
				drawn += 1
	_check(pictured > 0 and drawn * 10 >= pictured * 9,
		"the strips' trees of species drawn as pictures stand as their looks (%d of %d)" % [drawn, pictured])


## Strips of chunks across a taiga and a forest near the spawn, where both species of
## tree and every type of bush grow: the world the tree and bush tests look at
## ({"world", "keys"}).
const STRIP_CHUNKS := 6


## The indices in `list` of the records the `field` shares of biomes `ids` name (a
## species no biome grows is not expected in the strips; the strips across the taiga
## and the forest cross other biomes too).
func _named(field: String, list: Array, ids: Array, least := 0.0) -> Array:
	var out := []
	for id in ids:
		var shares: Dictionary = Biomes.of(Biomes.index(id)).get(field, {})
		for key in shares:
			if shares[key] < least:
				continue
			for i in list.size():
				if list[i].id == key and not i in out:
					out.append(i)
	return out


func _woods() -> Dictionary:
	var gen := WorldGen.new(42)
	var keys: Array[Vector2i] = []
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	for what in ["taiga", "forest"]:
		var at := WorldData.chunk_key(gen.find_place(what, near).x, gen.find_place(what, near).y)
		for x in range(at.x - STRIP_CHUNKS / 2, at.x + STRIP_CHUNKS / 2):
			_ensure_stage(gen, Vector2i(x, at.y), WorldGen.SHAPED)
			keys.append(Vector2i(x, at.y))
	return {"world": gen.world, "keys": keys}


## The plants over ore (Plants.OVER_ORE: copperwort, rustwort) grow on grass only over a vein of their ore lying at
## most their `ore_depth` under it, on about their `cover` of such cells, and stop showing once the vein is dug out.
func _test_over_ore() -> void:
	var cu := Mat.index("materials:copper_ore")
	var fe := Mat.index("materials:iron_ore")
	_check(Plants.BY_ID.has("materials:copperwort") and Plants.BY_ID.has("materials:rustwort") and cu >= 0 and fe >= 0,
		"copperwort and rustwort are loaded with their ores")
	var w: WorldData = _woods().world
	var cells: Array[Vector3i] = []
	for c: WorldData.Chunk in w.chunks.values():
		if cells.size() >= 400:
			break
		for dz in 16:
			for dx in 16:
				var x: int = c.key.x * 16 + dx
				var z: int = c.key.y * 16 + dz
				var y := w.surface_y(x, z) - 1
				if w.get_cell(x, y, z) != Mat.GRASS or w.get_cell(x, y - 6, z) != Mat.STONE or cells.size() >= 400:
					continue
				var bare := true
				for k in range(1, 9):
					bare = bare and w.get_cell(x, y - k, z) not in [cu, fe]
				if bare:
					cells.append(Vector3i(x, y, z))
	_check(cells.size() == 400, "grass over stone to try: %d" % cells.size())
	var none := true
	for c: Vector3i in cells:
		var on := Grass.plants_on(w, c.x, c.y, c.z)
		none = none and not "materials:copperwort" in on and not "materials:rustwort" in on
	_check(none, "no copperwort or rustwort grows where no ore is under it")
	for c: Vector3i in cells:
		w.set_cell(c.x, c.y - 6, c.z, cu)
	var grown := 0
	for c: Vector3i in cells:
		if "materials:copperwort" in Grass.plants_on(w, c.x, c.y, c.z):
			grown += 1
	var cover: float = Plants.BY_ID["materials:copperwort"].cover
	_check(absf(grown / 400.0 - cover) < 0.1, "copperwort grows on about its cover over copper: %d of 400" % grown)
	for c: Vector3i in cells:
		w.set_cell(c.x, c.y - 6, c.z, Mat.STONE)
	var deep := 0
	for c: Vector3i in cells:
		w.set_cell(c.x, c.y - 12, c.z, cu)
		if "materials:copperwort" in Grass.plants_on(w, c.x, c.y, c.z):
			deep += 1
	_check(deep == 0, "copper deeper than its ore_depth shows nothing: %d" % deep)


func _test_bushes() -> void:
	var w: WorldData = _woods().world
	var kinds := {}
	var on_grass := true
	for at: Vector3i in w.bushes:
		kinds[w.bushes[at]] = true
		on_grass = on_grass and w.get_cell(at.x, at.y - 1, at.z) == Mat.GRASS and w.get_cell(at.x, at.y, at.z) == Mat.AIR \
			and Growth.bush_level(w, at.x, at.y, at.z)
	_check(on_grass, "bushes stand in air on grass, with no drop beside them (none hangs over the air)")
	# The rare ones (the guelder rose's tenth) may miss the strips' few dozen bushes.
	_check(_named("bushes", Bushes.TYPES, ["biomes:taiga", "biomes:forest"], 0.15).all(func(k: int) -> bool: return kinds.has(k))
		and kinds.keys().all(func(k: int) -> bool: return k in _named("bushes", Bushes.TYPES, Biomes.IDS)),
		"the generator grows every type of bush the taiga and the forest name by 0.15 or more, and only types some biome names: %s" % [kinds.keys()])
	# Each bush draws its type's clusters, berry bushes some with berries.
	var cells: Array[Vector3i] = []
	cells.assign(w.bushes.keys())
	var part: Array = Foliage.bushes(cells, w.bushes)
	var want := 0
	for at in cells:
		want += Bushes.TYPES[w.bushes[at]].cards
	_check(part[0] == want, "bushes draw their clusters")
	var buf: PackedFloat32Array = part[1]
	var ripe := false
	for i in part[0]:
		ripe = ripe or int(buf[i * 20 + 19]) % Foliage.DEEP_ROW >= PixelTextures.BERRY_ROW
	_check(ripe, "berry bushes have clusters with berries")
	# The plants on grass, for what cutting it gives, are the ones drawn there.
	var found := {}
	var same := true
	for at: Vector3i in w.bushes:
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var c := at + Vector3i(dx, -1, dz)
				var ids := Grass.plants_on(w, c.x, c.y, c.z)
				same = same and ids == Grass.plants_on(w, c.x, c.y, c.z)
				for id in ids:
					found[id] = true
	_check(same and found.has(Plants.TUFT), "grass has its plants, the same each time")
	# Cut short, grass keeps only its low tufts; sown with grain, ears stand on it.
	var tall := Vector3i(-1, -1, -1)
	for at: Vector3i in w.bushes:
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var c := at + Vector3i(dx, -1, dz)
				if tall.y < 0 and Grass.plants_on(w, c.x, c.y, c.z).any(func(id) -> bool: return id != Plants.TUFT):
					tall = c
	_check(tall.y >= 0, "some grass has more than tufts on it")
	if tall.y >= 0:
		w.set_turf(tall, "")
		var short := Grass.plants_on(w, tall.x, tall.y, tall.z)
		_check(not short.is_empty() and short.all(func(id) -> bool: return id == Plants.TUFT), "grass cut short has only tufts")
		w.set_turf(tall, Plants.EARS)
		_check(Grass.plants_on(w, tall.x, tall.y, tall.z).count(Plants.EARS) >= 2, "sown grass grows ears")
		w.set_cell(tall.x, tall.y, tall.z, Mat.DIRT)
		_check(w.turf_at(tall) == null, "a changed cell forgets what grew on it")
	# Moss and mushrooms grow in the shade of the crowns, and are picked with the rest.
	var shade := {}
	var open_moss := false
	var picked := Vector3i(-1, -1, -1)
	for col: Vector2i in w.trees:
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var x := col.x + dx
				var z := col.y + dz
				var c := Vector3i(x, w.surface_y(x, z) - 1, z)
				for id in Grass.plants_on(w, c.x, c.y, c.z):
					if id in [Plants.MOSS, Plants.MUSHROOMS, Plants.GLOW]:
						shade[id] = true
						# (The mushrooms against a trunk grow in the open too: Grass.at_trunk, below.)
						open_moss = open_moss or (w.leaf_col(x, z) == 0 and Grass.at_trunk(w, c.x, c.y, c.z) == Vector2i.ZERO)
						if picked.y < 0:
							picked = c
	_check(shade.has(Plants.MOSS) and (shade.has(Plants.MUSHROOMS) or shade.has(Plants.GLOW)) and not open_moss,
		"moss and mushrooms grow under the crowns, not in the open: %s" % [shade.keys()])
	if picked.y >= 0:
		w.set_turf(picked, "")
		_check(not Grass.plants_on(w, picked.x, picked.y, picked.z).any(func(id) -> bool: return Plants.BY_ID[id].pick),
			"picked moss and mushrooms are gone until spring")
		w.set_turf(picked, null)
	# Mushrooms come up against the trunks (Grass.at_trunk): real ones, picked as the others, gone once picked.
	var by_trunk := Vector3i(-1, -1, -1)
	var beside := 0
	for col: Vector2i in w.trees:
		for d: Vector2i in Grass.SIDE_WAYS:
			var x := col.x + d.x
			var z := col.y + d.y
			var c := Vector3i(x, w.surface_y(x, z) - 1, z)
			var side := Grass.at_trunk(w, c.x, c.y, c.z)
			if side == Vector2i.ZERO:
				continue
			beside += 1
			_check(w.trees.has(Vector2i(c.x, c.z) + side), "a cell's mushrooms lean on a trunk beside it")
			if by_trunk.y < 0 and Grass.plants_on(w, c.x, c.y, c.z).has(Plants.MUSHROOMS):
				by_trunk = c
	_check(beside > 0 and by_trunk.y >= 0, "mushrooms grow against some trunks, as plants of their cells: %d" % beside)
	if by_trunk.y >= 0:
		w.set_turf(by_trunk, "")
		_check(not Grass.plants_on(w, by_trunk.x, by_trunk.y, by_trunk.z).has(Plants.MUSHROOMS),
			"the mushrooms at a trunk, picked, are gone")
		w.set_turf(by_trunk, null)


## The mods' own plants (`kind: custom`): their frames follow the engine's in one row,
## each grows where its record says (the fern in the shade of crowns, the nettle in the
## open, the cranberry by the water) and is a plant with what it gives like the others.
## Plants that look some other way at times (a mimosa folds, an evening primrose opens at
## night) bring the other look as the second half of their frames, and the plant texture
## says so under their columns; mushrooms grow in fairy rings here and there.
func _test_curious_plants() -> void:
	var shy := Plants.BY_ID.get("plants:mimosa", {}) as Dictionary
	var night := Plants.BY_ID.get("plants:evening_primrose", {}) as Dictionary
	_check(not shy.is_empty() and not night.is_empty() and shy.looks == "shy" and night.looks == "night",
		"the mimosa is shy and the evening primrose opens at night")
	_check(Plants.columns(shy) == 2 * shy.frames and Plants.looks_shift(shy) == shy.frames
		and Plants.looks_shift(Plants.BY_ID["plants:nettle"]) == 0, "a plant with two looks has its frames twice over")
	var tex := PixelTextures.build_plants().get_image()
	var c: Dictionary = {}
	for k in Plants.CUSTOM:
		if k.id == "plants:mimosa":
			c = k
	var under := tex.get_pixelv(PixelTextures.plant_at(PixelTextures.PLANTS + c.first) + Vector2i(0, PixelTextures.PLANT_H))
	_check(tex.get_height() % (PixelTextures.PLANT_H + 1) == 0 and under.r > 0.5 and under.g < 0.5
		and roundi(under.b * 255.0) == Plants.looks_shift(c), "the plant texture tells the shader a mimosa folds, and where to")
	_sun_heads(tex)
	_check(Plants.RING == Plants.MUSHROOMS and Plants.RING_SHARE > 0.0, "the mushrooms grow in fairy rings")
	var ring := Vector3.ZERO
	var at := Vector2i.ZERO
	for i in 4900:
		at = Vector2i(i % 70, i / 70) * Grass.RING_GRID
		ring = Grass.fairy_ring(at.x, at.y)
		if ring.z > 0.0:
			break
	_check(ring.z >= Grass.RING_RADIUS.x and ring.z <= Grass.RING_RADIUS.y
		and floori(ring.x / Grass.RING_GRID) == at.x / Grass.RING_GRID, "a fairy ring lies well inside its square")
	var on := Vector2i(floori(ring.x + ring.z), floori(ring.y))
	_check(Grass._on_ring(on.x, on.y) and Grass.in_ring(floori(ring.x), floori(ring.y)) < 0.5,
		"its line is on the ring, its middle inside")


## The plants whose head turns after the sun (`looks: sun`): their frames from SUN_VIEWS ways round, the grown ones' head
## another from each but the stalk's foot the same; `tex` tells the shader of them.
func _sun_heads(tex: Image) -> void:
	var turning := []
	for c in Plants.CUSTOM:
		if c.looks != "sun":
			continue
		turning.append(c.id)
		var wide: int = c.across
		var shift := Plants.looks_shift(c)
		_check(shift == c.frames * wide and Plants.columns(c) == Plants.SUN_VIEWS * shift, "%s is drawn from every side" % c.id)
		var told := true
		var heads := {}
		var feet := {}
		for view in Plants.SUN_VIEWS:
			var head := PackedByteArray()
			var foot := PackedByteArray()
			for k in wide:
				# The last frame of this view, column by column.
				var from := PixelTextures.plant_at(PixelTextures.PLANTS + c.first + view * shift + (c.frames - 1) * wide + k)
				if view == 0:
					var under := tex.get_pixelv(from + Vector2i(0, PixelTextures.PLANT_H))
					told = told and under.r > 0.2 and under.r < 0.3 and under.g < 0.5 and roundi(under.b * 255.0) == shift
				head.append_array(tex.get_region(Rect2i(from, Vector2i(PixelTextures.PLANT_W, PixelTextures.PLANT_H - 3))).get_data())
				foot.append_array(tex.get_region(Rect2i(from + Vector2i(0, PixelTextures.PLANT_H - 2), Vector2i(PixelTextures.PLANT_W, 2))).get_data())
			heads[head] = true
			feet[foot] = true
		_check(told, "%s: the plant texture tells the shader it turns, and how far the next side is" % c.id)
		_check(heads.size() >= Plants.SUN_VIEWS - 1 and feet.size() == 1, "%s: %d heads, %d feet" % [c.id, heads.size(), feet.size()])
	_check(turning.size() == 3 and "plants:sunflower" in turning, "the sunflowers turn after the sun: %s" % [turning])
	# A plant's column goes to the shader in a half float, which holds whole numbers up to 2048.
	_check(PixelTextures.PLANTS + Plants.custom_frames() + PixelTextures.SEASON_FLOWERS < 2048, "every column of the plants has a number a half float holds")


## Cacti grow in groups (Grass.in_group): oases of 5 to 10 and twos, threes, never
## two closer than their gap, the same spots when worked out again.
func _test_plant_groups() -> void:
	var cactus := {}
	for c in Plants.CUSTOM:
		if c.id == "plants:cactus":
			cactus = c
	var g := Grass._groups_of(cactus) if not cactus.is_empty() else {}
	_check(not g.is_empty(), "cacti grow in groups")
	if g.is_empty():
		return
	var sizes := {}
	var apart := true
	var fit := true
	var first := []
	for i in 400:
		var spots: Dictionary = Grass._group_spots(g, Vector2i(i % 20 - 10, i / 20 - 10))
		first.append(spots.keys())
		var n := spots.size()
		sizes[n] = sizes.get(n, 0) + 1
		fit = fit and (n == 0 or n >= g.group[0] and n <= g.group[1] or n >= g.grove[0] and n <= g.grove[1])
		for a: Vector2i in spots:
			fit = fit and Grass.in_group(g, a.x, a.y)
			for b: Vector2i in spots:
				if a != b and maxi(absi(a.x - b.x), absi(a.y - b.y)) < g.gap:
					apart = false
	var big := 0
	var small := 0
	for n: int in sizes:
		if n >= g.grove[0]:
			big += sizes[n]
		elif n > 0:
			small += sizes[n]
	_check(fit and big > 0 and small > big, "groups are oases of %d..%d and fewer than the small ones of %d..%d (%s)"
		% [g.grove[0], g.grove[1], g.group[0], g.group[1], sizes])
	_check(apart, "the plants of a group stand their gap apart")
	var again := Grass._groups_of(cactus)
	var same := true
	for i in 400:
		same = same and Grass._group_spots(again, Vector2i(i % 20 - 10, i / 20 - 10)).keys() == first[i]
	_check(same, "the same groups when worked out again")


## A chunk's plants read the column masks round it from a copy made as the job starts (Grass.Around,
## optimization row 11): every top of a spawn's land and of a lake's shore grows the same with it as
## from the world's own lookups (the server's plants_on asks without it).
func _test_plant_tables() -> void:
	var gen := WorldGen.new(42, 40)
	var spots: Array = [Vector2i(gen.spawn_guess.x, gen.spawn_guess.z), gen.find_place("lake", Vector2i(gen.spawn_guess.x, gen.spawn_guess.z))]
	var tops := 0
	var differ := 0
	var rng := RandomNumberGenerator.new()
	for spot: Vector2i in spots:
		var key := WorldData.chunk_key(spot.x, spot.y)
		gen.generate_area(key - Vector2i(1, 1), key + Vector2i(1, 1))
		var x0 := (key.x - 1) * WorldData.CHUNK
		var z0 := (key.y - 1) * WorldData.CHUNK
		var near := Grass.around(gen.world, x0, z0, x0 + 2 * WorldData.CHUNK, z0 + 2 * WorldData.CHUNK)
		for z in range(z0, z0 + 2 * WorldData.CHUNK):
			for x in range(x0, x0 + 2 * WorldData.CHUNK):
				var y := gen.world.surface_y(x, z) - 1
				var m := gen.world.get_cell(x, y, z)
				if y < 0 or not (Mat.can_slope(m) or m == Mat.STONE) or gen.world.get_cell(x, y + 1, z) != Mat.AIR:
					continue
				tops += 1
				rng.seed = hash(Vector3i(x, y, z))
				var plain := Grass.kinds(gen.world, x, y, z, m, true, rng)
				rng.seed = hash(Vector3i(x, y, z))
				if Grass.kinds(gen.world, x, y, z, m, true, rng, near) != plain \
						or Grass.at_trunk(gen.world, x, y, z, near) != Grass.at_trunk(gen.world, x, y, z):
					differ += 1
	_check(tops > 500 and differ == 0, "plants from the copied column masks are the world's own (%d of %d tops differ)" % [differ, tops])


func _test_custom_plants() -> void:
	var frames := 0
	var ordered := true
	for c in Plants.CUSTOM:
		ordered = ordered and c.first == frames and Grass.plant_of(Grass.CUSTOM + c.first) == c.id \
			and Grass.plant_of(Grass.CUSTOM + c.first + Plants.columns(c) - 1) == c.id
		frames += Plants.columns(c)
	_check(Plants.CUSTOM.size() >= 3 and ordered and Plants.custom_frames() == frames and Grass.plant_of(Grass.CUSTOM + frames) == "",
		"custom plants take the kinds after the engine's, a kind per column of a frame")
	var wide_ok := Plants.ACROSS.size() == frames
	for c in Plants.CUSTOM:
		var across: int = c.get("across", 1)
		for k in Plants.columns(c):
			wide_ok = wide_ok and Plants.ACROSS[c.first + k] == (across if k % across == 0 else 0)
	_check(wide_ok, "a frame wider than a card starts at a column that says how many cards draw it")
	var by_where := {}
	for c in Plants.CUSTOM:
		# (One of a rare phenomenon, the steppe's tulips, grows only while it runs: phenomena_test.gd.)
		if not by_where.has(c.grows) and not c.get("phenomenon", false):
			by_where[c.grows] = c.id
	_check(by_where.has("woods") and by_where.has("meadow") and by_where.has("bank"), "the test plants grow in the woods, the open and on the banks")
	var strips := _woods()
	var w: WorldData = strips.world
	var seen := {}
	var wrong := {}
	var whole := true
	var rng_k := RandomNumberGenerator.new()
	for key: Vector2i in strips.keys:
		for dz in 16:
			for dx in 16:
				var x := key.x * 16 + dx
				var z := key.y * 16 + dz
				var y := w.surface_y(x, z) - 1
				var shaded := w.leaf_col(x, z) != 0
				if w.get_cell(x, y, z) == Mat.GRASS:
					# A wide frame (`across`) comes as the kind of its first column.
					rng_k.seed = hash(Vector3i(x, y, z))
					for kind in Grass.kinds(w, x, y, z, Mat.GRASS, true, rng_k):
						if kind >= Grass.CUSTOM and Plants.ACROSS[kind - Grass.CUSTOM] == 0:
							whole = false
				for id in Grass.plants_on(w, x, y, z):
					var c: Dictionary = Plants.BY_ID.get(id, {})
					if c.get("kind", "") != Plants.KINDS.CUSTOM:
						continue
					seen[id] = true
					# (One that comes up against trunks, honey fungus, stands there in the open too, as the mushrooms do.)
					if c.cover <= 0.0 and Grass.trunk_way(w, x, y, z) != Vector3i.ZERO:
						continue
					# (One over ore, copperwort, grows on any grass over its vein, open or shaded, whatever its `grows`.)
					if not c.get("over_ore", []).is_empty():
						continue
					if (c.grows == "shade" and not shaded) or (c.grows == "meadow" and shaded) \
							or (c.grows == "woods" and not shaded and not Grass._near_crown(w, x, z)):
						wrong[id] = true
	_check(seen.has(by_where.woods) and seen.has(by_where.meadow) and wrong.is_empty(),
		"the fern grows in the woods and the nettle in the open, not the other way: %s, wrong %s" % [seen.keys(), wrong.keys()])
	_check(whole, "a wild plant two cards wide grows as whole frames")
	# _custom goes through its column's biome's list alone (Grass._rules_in): each list
	# holds the land plants that may grow in that biome, in their order.
	var lists_ok := Grass._rules_in.size() == Biomes.IDS.size() and not Grass._rules.is_empty()
	for b in Grass._rules_in.size():
		var want: Array = []
		for r: Array in Grass._rules:
			var in_biomes: PackedByteArray = r[1]
			if r[0] != Grass.WATER and r[0] != Grass.SEAFLOOR and (in_biomes.is_empty() or in_biomes[b] != 0):
				want.append(r)
		lists_ok = lists_ok and Grass._rules_in[b] == want
	var anywhere: Array = Grass._rules.filter(func(r: Array) -> bool: return r[0] != Grass.WATER and r[0] != Grass.SEAFLOOR \
		and (r[1] as PackedByteArray).is_empty())
	_check(lists_ok and Grass._rules_anywhere == anywhere, "each biome tries the plants that grow in it, in their order, and only those")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var cut: Array = []
	cut.resize(12)
	cut.fill(by_where.meadow)
	var got := Plants.harvest(cut, rng)
	_check(not got.is_empty(), "a custom plant gives what its record says")


## Water lilies (`grows: water`) float on a lake's shallows in the woods and meadows round
## it, never on the sea or a river, never deeper than their `water_depth`, and no plant
## that grows on water comes up on the ground.
func _test_water_lilies() -> void:
	var lily: Dictionary = Plants.BY_ID.get("plants:water_lily", {})
	_check(not lily.is_empty() and lily.grows == "water", "the water lily grows on water")
	if lily.is_empty():
		return
	var gen := WorldGen.new(12345)
	var p := gen.find_place("lake", Vector2i(800, 500))
	var c := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	gen.generate_area(c - Vector2i(3, 3), c + Vector2i(4, 4))
	var w: WorldData = gen.world
	var rng := RandomNumberGenerator.new()
	var lilies := 0
	var wrong := 0
	var on_ground := 0
	for z in range(p.y - 48, p.y + 48):
		for x in range(p.x - 48, p.x + 48):
			var ch = w.chunk_at(x, z)
			if ch == null:
				continue
			var col := WorldData.col_of(x, z)
			var tops: int = ch.water[col] & (ch.air[col] >> 1)
			while tops != 0:
				var bit := tops & -tops
				tops ^= bit
				var y := WorldData.level_of(bit)
				rng.seed = hash(Vector3i(x, y, z))
				var out: Array[int] = []
				Grass.on_water(w, x, y, z, out, rng)
				if out.is_empty():
					continue
				lilies += 1
				var depth := 1
				while depth <= y and ch.water[col] & (bit >> depth):
					depth += 1
				if ch.natural[y * WorldData.LAYER + col] & (WorldData.SEA_WATER | WorldData.RIVER_WATER) or depth > lily.water_depth:
					wrong += 1
			var g := w.surface_y(x, z) - 1
			if w.get_cell(x, g, z) == Mat.GRASS:
				rng.seed = hash(Vector3i(x, g, z))
				for kind in Grass.kinds(w, x, g, z, Mat.GRASS, true, rng):
					if Grass.plant_of(kind) == lily.id:
						on_ground += 1
	_check(lilies > 20 and wrong == 0 and on_ground == 0,
		"water lilies float on the lake's shallows (%d), not on the sea, a river or deep water (%d), not on the ground (%d)" % [lilies, wrong, on_ground])


## With climate 1 the cold mountains' rock is a glacier (snow on the slopes, ice in the
## walls) and the open upper slopes are alpine meadows; old worlds keep their rock.
func _test_mountain_zone() -> void:
	var gen := WorldGen.new(20261018, 48, {"relief": 1, "climate": 1})
	var old := WorldGen.new(20261018, 48, {"relief": 1})
	var found := {}
	var tops := {}
	for row in 60:
		var lay := gen.lay_out(-12000, -12000 + row * 400, 60, 1, 400)
		var was := old.lay_out(-12000, -12000 + row * 400, 60, 1, 400)
		for i in 60:
			found[lay.biome[i]] = found.get(lay.biome[i], 0) + 1
			if lay.biome[i] == Biomes.GLACIER:
				tops[lay.tops[i]] = true
			found["old"] = found.get("old", 0) + int(was.biome[i] == Biomes.GLACIER or was.biome[i] == Biomes.ALPINE)
	_check(found.get(Biomes.GLACIER, 0) > 0 and found.get(Biomes.ALPINE, 0) > 0 and found.old == 0
		and tops.keys().all(func(m: int) -> bool: return m == Mat.SNOW or m == Mat.ICE),
		"climate 1 lays glaciers (%d) under snow and ice and alpine meadows (%d), climate 0 neither" % [found.get(Biomes.GLACIER, 0), found.get(Biomes.ALPINE, 0)])


## With climate 1 warm beaches are tropical beaches and hot swamps mangroves, with palms on
## the sand and mangroves in the mud; climate 0 keeps the plain beach and swamp.
func _test_tropics() -> void:
	var gen := WorldGen.new(20261018, 48, {"climate": 1})
	var old := WorldGen.new(20261018, 48, {})
	var beach := Biomes.named("tropical_beach")
	var mangrove := Biomes.named("mangrove")
	var found := {}
	for row in 80:
		var lay := gen.lay_out(-8000, -8000 + row * 200, 80, 1, 200)
		var was := old.lay_out(-8000, -8000 + row * 200, 80, 1, 200)
		for i in 80:
			found[lay.biome[i]] = found.get(lay.biome[i], 0) + 1
			found["old"] = found.get("old", 0) + int(was.biome[i] == beach or was.biome[i] == mangrove)
	_check(found.get(beach, 0) > 0 and found.get(mangrove, 0) > 0 and found.get(Biomes.named("jungle"), 0) > 0 and found.old == 0,
		"climate 1 lays tropical beaches (%d), mangroves (%d) and jungle (%d), climate 0 no tropical relief" % [found.get(beach, 0), found.get(mangrove, 0), found.get(Biomes.named("jungle"), 0)])
	# Palms grow on the sand of a tropical beach: the chunks round one plant some there.
	var palm := Trees.index("plants:palm")
	var p: Vector2i = gen.find_place("tropical_beach", Vector2i(gen.spawn_guess.x, gen.spawn_guess.z))
	var on_sand := 0
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var key := Vector2i(floori(p.x / float(WorldGen.CHUNK)) + dx, floori(p.y / float(WorldGen.CHUNK)) + dz)
			var lay := gen.lay_out(key.x * WorldGen.CHUNK - WorldGen.MARGIN, key.y * WorldGen.CHUNK - WorldGen.MARGIN, WorldGen.WINDOW, WorldGen.WINDOW)
			for t: Array in gen._tree_candidates(key, lay):
				var j: int = (t[1] - lay.z0) * WorldGen.WINDOW + t[0] - lay.x0
				if t[2] == palm and lay.tops[j] == gen.beach:
					on_sand += 1
	_check(on_sand > 0, "palms grow on the sand of a tropical beach (%d round %s)" % [on_sand, p])


## A saved chunk record for WorldGen.saved: one chunk, kept as given.
class OneSaved:
	var key: Vector2i
	var record: Dictionary

	func has_chunk(k: Vector2i) -> bool:
		return k == key

	func read_chunk(_k: Vector2i) -> Dictionary:
		return record.duplicate()


## Chunks keep the biome of each column (what tints the ground and the water, which plants
## grow there): as the layout gives it, through a save, and laid out again for a chunk saved
## before they kept it; the tropics have a sea of their own; the jungle's own plant
## grows only in the jungle.
func _test_biome_bytes() -> void:
	var gen := WorldGen.new(20261018, 48, {"climate": 1})
	var p: Vector2i = gen.find_place("tropical_beach", Vector2i(gen.spawn_guess.x, gen.spawn_guess.z))
	var key := Vector2i(floori(p.x / float(WorldGen.CHUNK)), floori(p.y / float(WorldGen.CHUNK)))
	gen.generate_area(key, key + Vector2i.ONE)
	var c: WorldData.Chunk = gen.world.chunks[key]
	var lay := gen.lay_out(key.x * WorldGen.CHUNK, key.y * WorldGen.CHUNK, WorldGen.CHUNK, WorldGen.CHUNK)
	var same := 0
	for i in WorldData.LAYER:
		same += int(c.biome[i] == lay.biome[i])
	var x := key.x * WorldGen.CHUNK + 3
	var z := key.y * WorldGen.CHUNK + 5
	_check(same == WorldData.LAYER and gen.world.biome_at(x, z) == lay.biome[5 * WorldGen.CHUNK + 3]
		and gen.world.biome_at(x + 100000, z) == WorldData.NO_BIOME,
		"a chunk keeps its columns' biomes as laid out (%d of %d), none where no chunk is" % [same, WorldData.LAYER])
	# The rules read the kept biome (WorldGen.biome_of) where they laid out the column alone.
	var alone := 0
	for i in range(0, WorldData.LAYER, 7):
		var cx := key.x * WorldGen.CHUNK + i % WorldGen.CHUNK
		var cz := key.y * WorldGen.CHUNK + i / WorldGen.CHUNK
		alone += int(gen.lay_out(cx, cz, 1, 1).biome[0] == gen.biome_of(cx, cz))
	_check(alone == ceili(WorldData.LAYER / 7.0), "a column laid out alone has the biome its chunk keeps (%d of %d)" % [alone, ceili(WorldData.LAYER / 7.0)])
	var record := gen.pack(key)
	var old := record.duplicate()
	old.erase("biome")
	var brought := {}
	for d: Dictionary in [record, old]:
		var again := WorldGen.new(20261018, 48, {"climate": 1})
		var saved := OneSaved.new()
		saved.key = key
		saved.record = d
		again.saved = saved
		again.run(key, WorldGen.TERRAIN)
		brought[brought.size()] = again.world.chunks[key].biome
	_check(brought[0] == c.biome and brought[1] == c.biome,
		"the biomes come back with a saved chunk, and are laid out again for one saved without them")
	var sea := Biomes.named("tropical_sea")
	var near := {}
	for row in 40:
		var l := gen.lay_out(-8000, -8000 + row * 400, 40, 1, 400)
		for i in 40:
			near[l.biome[i]] = true
	var tints := Biomes.tints(sea)
	_check(sea >= 0 and near.has(sea) and tints.has(Mat.WATER) and tints.has(Mat.of_role("beach", -1))
		and Biomes.tints(Biomes.named("meadow")).is_empty(),
		"the tropics have a sea of their own, its water and sand tinted, a meadow's not")
	var monstera: Dictionary = Plants.BY_ID.get("plants:monstera", {})
	var jungle := Biomes.named("jungle")
	_check(monstera.get("biomes", []) == ["biomes:jungle", "biomes:mangrove"] and Biomes.IDS[jungle] in monstera.biomes,
		"the monstera names the biomes it grows in")
	# Grass on a test world: the monstera only where its chunk says jungle.
	var w: WorldData = _woods().world
	var shaded := Vector3i.MAX
	for k: Vector2i in w.chunks:
		for col in WorldData.LAYER:
			var cx := k.x * WorldGen.CHUNK + (col & 15)
			var cz := k.y * WorldGen.CHUNK + (col >> 4)
			if w.leaf_col(cx, cz) != 0 and w.get_cell(cx, w.surface_y(cx, cz) - 1, cz) == Mat.GRASS:
				shaded = Vector3i(cx, w.surface_y(cx, cz) - 1, cz)
				break
		if shaded != Vector3i.MAX:
			break
	var counts := []
	for b in [WorldData.NO_BIOME, jungle]:
		w.chunk_at(shaded.x, shaded.z).biome.fill(b)
		var n := 0
		for dz in 16:
			for dx in 16:
				var cx := (shaded.x & ~15) + dx
				var cz := (shaded.z & ~15) + dz
				n += Grass.plants_on(w, cx, w.surface_y(cx, cz) - 1, cz).count("plants:monstera")
		counts.append(n)
	_check(shaded != Vector3i.MAX and counts[0] == 0 and counts[1] > 0,
		"the monstera grows in the shade of a jungle chunk only: %s" % [counts])


## The sea's water is marked as such (WorldData.SEA_WATER: water.gdshader lets the
## plankton glow only there); a lake's and a river's is not.
func _test_sea_water() -> void:
	var gen := WorldGen.new(20261018)
	var near := Vector2i(gen.spawn_guess.x, gen.spawn_guess.z)
	var counts := []
	for what in ["beach", "lake", "river"]:
		var p := gen.find_place(what, near)
		var key := WorldData.chunk_key(p.x, p.y) - Vector2i(1, 1)
		gen.generate_area(key, key + Vector2i(3, 3))
		var w: WorldData = gen.world
		var sea := 0
		var water := 0
		var x0 := key.x * WorldData.CHUNK
		var z0 := key.y * WorldData.CHUNK
		for z in range(z0, z0 + WorldData.CHUNK * 3):
			for x in range(x0, x0 + WorldData.CHUNK * 3):
				var bits: int = w.water_col(x, z)
				if bits != 0:
					water += 1
					sea += 1 if w.sea(x, WorldData.top_level(bits), z) else 0
		counts.append([water, sea])
	_check(counts[0][1] > counts[0][0] / 2 and counts[1][1] == 0 and counts[2][1] == 0 and counts[1][0] > 0
		and counts[2][0] > 0, "the sea's water is marked, a lake's and a river's are not (%s)" % [counts])


## Dry lands (drylands 1): in the zoned climate of new worlds, which is never as hot nor as dry
## as the old one, the red rocks and the salt flat lie by their dry windows and a desert greens by
## its water into an oasis; without the setting the same desert, by the default world's start, has
## none of them.
func _test_drylands() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 1, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1}
	var names := ["red_rocks", "salt_flat", "oasis"]
	var found := []
	for dry in [0, 1]:
		opts.drylands = dry
		var gen := WorldGen.new(20261018, 48, opts, false)
		var counts := [0, 0, 0]
		var n := 192
		var step := 16
		for row in n:
			var lay := gen.lay_out(-3700 - n * step / 2, -1900 - n * step / 2 + row * step, n, 1, step)
			for i in n:
				for k in names.size():
					counts[k] += 1 if lay.biome[i] == Biomes.named(names[k]) else 0
		found.append(counts)
	_check(found[0] == [0, 0, 0], "without drylands the zoned climate has no red rocks, salt flat nor oasis (%s)" % [found[0]])
	_check(found[1][0] > 50 and found[1][1] > 5 and found[1][2] > 5,
		"with drylands the desert has red rocks, a salt flat and oases (%s)" % [found[1]])


## Gentle banks (banks 1): by a river the dry columns beside its water lie at the water's level
## and its water stays a level deep there (a player wades in, not off a ledge); without the
## setting the same river has banks a level over the water or water deeper at the edge.
func _test_banks() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1}
	var stats := []
	for banks in [0, 1]:
		opts.banks = banks
		var gen := WorldGen.new(20261018, 48, opts, false)
		var near := Vector2i.ZERO
		var edges := 0
		var low := 0
		var shallow := 0
		var wet := 0
		for k in 3:
			var p: Vector2i = gen.find_place("river", near)
			near = p + Vector2i(700, 400)
			var n := 40
			var lay := gen.lay_out(p.x - n / 2, p.y - n / 2, n, n)
			for lz in range(1, n - 1):
				for lx in range(1, n - 1):
					var j := lz * n + lx
					for o: int in [-1, 1, -n, n]:
						var a := j + o
						var river: bool = lay.water[a] >= 0 and lay.feature[a] == WorldGen.RIVER and lay.falls[a] == 0
						if lay.water[j] < 0 and river and lay.feature[j] != WorldGen.CANYON:
							edges += 1
							low += 1 if lay.heights[j] == lay.water[a] else 0
						if lay.water[j] >= 0 and lay.feature[j] == WorldGen.RIVER and lay.falls[j] == 0 and lay.water[a] < 0 \
								and lay.heights[j] < lay.water[j]:
							wet += 1
							shallow += 1 if lay.water[j] - lay.heights[j] == 1 else 0
		stats.append([edges, low, wet, shallow])
	var old: Array = stats[0]
	var new: Array = stats[1]
	_check(new[0] > 20 and new[1] >= new[0] * 0.9,
		"by a river with gentle banks the bank lies at the water's level (%d of %d)" % [new[1], new[0]])
	_check(new[2] > 20 and new[3] >= new[2] * 0.9,
		"and its water is a level deep at the bank (%d of %d)" % [new[3], new[2]])
	_check(old[1] < old[0] * 0.8 or old[3] < old[2] * 0.8,
		"without the setting the banks are higher or the edge deeper (%s)" % [old])


## Swamp pools (swamps 1): in the mangrove swamp of the default world, which lies levels over
## the sea, pools and mires sink into its ground at its own level; each one's dry neighbours lie
## at its water's level or a level over it (a body walks or climbs out, the water never stands
## over lower ground); a window laid out a little aside holds the same pools; without the
## setting that swamp has no water of its own over the sea's level.
func _test_swamps() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1}
	var n := 64
	var at := Vector2i(-80 - n / 2, -2575 - n / 2)
	var counts := []
	var walls := 0
	var differ := 0
	for swamps in [0, 1]:
		opts.swamps = swamps
		var gen := WorldGen.new(20261018, 48, opts, false)
		var sea: int = gen.world.sea_level
		var lay := gen.lay_out(at.x, at.y, n, n)
		var pools := 0
		for lz in range(1, n - 1):
			for lx in range(1, n - 1):
				var j := lz * n + lx
				var wt: int = lay.water[j]
				if wt <= sea + 1 or lay.flags[j] & (WorldGen.MARSH | WorldGen.MIRE) == 0:
					continue
				pools += 1
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var a := j + dz * n + dx
						if lay.water[a] < 0 and (lay.heights[a] < wt or lay.heights[a] > wt + 1):
							walls += 1
		counts.append(pools)
		if swamps == 1:
			var aside := gen.lay_out(at.x + 7, at.y + 5, n, n)
			for lz in range(3, n - 8):
				for lx in range(3, n - 10):
					var j := (lz + 5) * n + lx + 7
					var k := lz * n + lx
					if lay.water[j] != aside.water[k] or lay.heights[j] != aside.heights[k]:
						differ += 1
	_check(counts[1] > 40, "a swamp over the sea's level holds pools with swamps 1 (%d columns)" % counts[1])
	_check(walls == 0, "each pool's dry shore lies at its water's level or a level over it (%d not)" % walls)
	_check(differ == 0, "a window aside holds the same pools (%d columns differ)" % differ)
	_check(counts[0] == 0, "without the setting it holds none (%d columns)" % counts[0])


## Smooth 1: on the mesas of a new world hardly a column stands over or lies under both its neighbours along x or z
## as a post or a slit does, a canyon's floor stays open and a chunk's columns come out in its own window as in a wide
## one but for a few; the clay in the sand lies in patches longer along the shore than across.
func _test_smooth() -> void:
	const N := 96
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1}
	var narrow := []
	var floors := []
	var gen: WorldGen
	for smooth in [0, 1]:
		opts.smooth = smooth
		gen = WorldGen.new(5, 48, opts, false)
		var lay := gen.lay_out(-2961, -1622, N, N)
		var heights: PackedInt32Array = lay.heights
		var posts := 0
		var floor_columns := 0
		for lz in range(6, N - 6):
			for lx in range(6, N - 6):
				var j := lz * N + lx
				if lay.cut[j] == gen.CANYON_FLOOR:
					floor_columns += 1
				elif lay.water[j] < 0:
					for d: int in [1, N]:
						var a := heights[j] - heights[j - d]
						var b := heights[j] - heights[j + d]
						posts += int(mini(a, b) >= 2 or maxi(a, b) <= -2)
		narrow.append(posts)
		floors.append(floor_columns)
		if smooth == 1:
			var differ := 0
			for at: int in [16, 40, 64]:
				var own := gen.lay_out(-2961 + at, -1622 + at, WorldGen.WINDOW, WorldGen.WINDOW)
				for lz in range(WorldGen.MARGIN, WorldGen.MARGIN + WorldGen.CHUNK):
					for lx in range(WorldGen.MARGIN, WorldGen.MARGIN + WorldGen.CHUNK):
						differ += int(own.heights[lz * WorldGen.WINDOW + lx] != heights[(lz + at) * N + lx + at])
			_check(differ <= 12, "a chunk's window evens the cliffs as a wide one does (%d of 768 columns differ)" % differ)
	_check(narrow[0] > 40 and narrow[1] < narrow[0] / 5, "smooth 1 leaves few posts and slits on cliffs (%s)" % [narrow])
	_check(floors[0] > 100 and floors[1] >= floors[0], "and keeps the canyons open (%s)" % [floors])
	# A shore running along z: a column's clay against that of the one 8 along it and 8 across it.
	var clay := 0
	var along := 0
	var across := 0
	for z in range(0, 400, 2):
		for x in range(0, 24):
			var here := gen._clay_at(x, z, x, 128, gen.CLAY_FROM)
			clay += int(here)
			along += int(here != gen._clay_at(x, z + 8, x, 128, gen.CLAY_FROM))
			across += int(here != gen._clay_at(x + 8, z, x + 8, 128, gen.CLAY_FROM))
	_check(clay > 240 and clay < 2400, "some of a shore is clay (%d of 4800)" % clay)
	_check(along * 1.2 < across, "in patches longer along the shore than across (%d changes along, %d across)" % [along, across])


## Springs (springs 1, backlog 2н.7): the woods of the default world hold some; each is a pool of
## SPRING_SIZE × SPRING_SIZE columns at its ground's level whose dry ring lies from SPRING_DROP under
## its water to SPRING_RISE over it; spring_at tells its columns; a window laid out aside holds the
## same pool; no tree grows in its clearing; a world without the setting has none.
func _test_springs() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1}
	var found := []
	for springs in [0, 1]:
		opts.springs = springs
		var gen := WorldGen.new(20261018, 48, opts, false)
		var spots := []
		for gz in range(-8, -4):
			for gx in range(-6, 6):
				var s: Vector2i = gen.spring_spot(gx * gen.SPRING_GRID, gz * gen.SPRING_GRID)
				if gen.spring_rises(s):
					spots.append(s)
		found.append(spots.size())
		if springs == 0 or spots.is_empty():
			continue
		var size: int = gen.SPRING_SIZE
		var walls := 0
		var differ := 0
		var told := 0
		var trees := 0
		for s: Vector2i in spots:
			# Windows with a margin round the pool and its ring, the second a little aside.
			var n := size + 10
			var lay := gen.lay_out(s.x - 5, s.y - 5, n, n)
			var aside := gen.lay_out(s.x - 8, s.y - 6, n + 6, n + 4)
			var wt: int = lay.water[5 * n + 5]
			for lz in range(3, n - 3):
				for lx in range(3, n - 3):
					var j := lz * n + lx
					var k := (lz + 1) * (n + 6) + lx + 3
					if lay.water[j] != aside.water[k] or lay.heights[j] != aside.heights[k]:
						differ += 1
					var pool := lx >= 5 and lz >= 5 and lx < 5 + size and lz < 5 + size
					if pool != gen.spring_at(s.x - 5 + lx, s.y - 5 + lz):
						told += 1
					if pool and lay.water[j] != wt:
						walls += 1
					elif not pool and lx >= 4 and lz >= 4 and lx <= size + 5 and lz <= size + 5 \
							and (lay.water[j] >= 0 or lay.heights[j] > wt + gen.SPRING_RISE or lay.heights[j] < wt):
						walls += 1
		# The first spring's chunks grown: no trunk in its clearing.
		var first: Vector2i = spots[0]
		var key := WorldData.chunk_key(first.x, first.y)
		gen.generate_area(key - Vector2i(1, 1), key + Vector2i(2, 2))
		for dz in range(-gen.SPRING_CLEAR, gen.SPRING_CLEAR_SOUTH + 1):
			for dx in range(-gen.SPRING_CLEAR, gen.SPRING_CLEAR + 1):
				var c := first + Vector2i(dx, dz)
				if gen.spring_near(c.x, c.y) and gen.world.trees.has(c):
					trees += 1
		var wet := false
		for y in range(gen.world.sea_level, gen.size_y):
			wet = wet or gen.world.get_cell(first.x, y, first.y) == Mat.WATER
		_check(wet, "a grown spring holds water")
		_check(walls == 0, "each spring is a level pool, its dry ring at its water's level up to SPRING_RISE over it (%d not)" % walls)
		_check(differ == 0, "a window aside holds the same springs (%d columns differ)" % differ)
		_check(told == 0, "spring_at tells exactly a spring's pool (%d columns wrong)" % told)
		_check(trees == 0, "no tree stands in a spring's clearing (%d)" % trees)
	_check(found[1] >= 3, "the woods of the default world hold springs with springs 1 (%d)" % found[1])
	_check(found[0] == 0, "without the setting there are none (%d)" % found[0])


## Far islands (islands 1): some squares of the open sea hold one, far from the continents;
## its middle is dry land with no river nor lake, the sea all round it; it is laid out the same
## by any window over it; and a world without the setting has open sea there.
func _test_islands() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1}
	var off := WorldGen.new(20261018, 48, opts, false)
	opts.islands = 1
	var gen := WorldGen.new(20261018, 48, opts, false)
	var found := []
	var groups := 0
	for gx in range(-6, 6):
		for gz in range(-6, 6):
			var group: Array = gen._find_islands(Vector2i(gx, gz))
			groups += 1 if not group.is_empty() else 0
			found.append_array(group)
	_check(groups >= 2 and groups <= 30 and found.size() <= groups * WorldGen.ISLAND_MOST,
		"a few squares of the sea hold a group of far islands (%d of 144, %d islands)" % [groups, found.size()])
	if found.is_empty():
		return
	var c: PackedFloat32Array = found[0]
	var x := int(c[0])
	var z := int(c[1])
	var lay := gen.lay_out(x - 48, z - 48, 96, 96)
	var mid := 48 * 96 + 48
	_check(lay.heights[mid] >= gen.sea and lay.water[mid] < 0, "an island's middle is dry land")
	var rim := true
	for j in [0, 95, 95 * 96, 96 * 96 - 1]:
		rim = rim and lay.feature[j] == WorldGen.OCEAN
	_check(rim, "the open sea lies all round an island")
	var inland := 0
	for j in lay.water.size():
		if lay.water[j] >= 0 and lay.feature[j] != WorldGen.OCEAN:
			inland += 1
	_check(inland == 0, "no river nor lake on an island (%d columns)" % inland)
	var part := gen.lay_out(x - 7, z - 5, 20, 16)
	var same := true
	for lz in 16:
		for lx in 20:
			same = same and part.heights[lz * 20 + lx] == lay.heights[(lz + 43) * 96 + lx + 41] \
				and part.water[lz * 20 + lx] == lay.water[(lz + 43) * 96 + lx + 41]
	_check(same, "an island is laid out the same by any window over it")
	var sea := off.lay_out(x - 2, z - 2, 4, 4)
	_check(sea.feature[10] == WorldGen.OCEAN, "a world without far islands has open sea there")
	# A warm island's reef: coral floor in its shallows, corals on it picked from the water's surface.
	var reef := Vector2i.ZERO
	var found_reef := false
	for isle: PackedFloat32Array in found:
		if found_reef:
			break
		var l := gen.lay_out(int(isle[0]) - 48, int(isle[1]) - 48, 96, 96)
		for j in l.tops.size():
			if Mat.CORALS.has(l.tops[j]):
				reef = Vector2i(int(isle[0]) - 48 + j % 96, int(isle[1]) - 48 + j / 96)
				found_reef = true
				break
	_check(found_reef, "a warm far island has a coral reef in its shallows")
	if not found_reef:
		return
	var key := WorldData.chunk_key(reef.x, reef.y) - Vector2i(1, 1)
	gen.generate_area(key, key + Vector2i(3, 3))
	var w: WorldData = gen.world
	var picks := 0
	var x0 := key.x * WorldData.CHUNK
	var z0 := key.y * WorldData.CHUNK
	for cz in range(z0, z0 + WorldData.CHUNK * 3):
		for cx in range(x0, x0 + WorldData.CHUNK * 3):
			var bits: int = w.water_col(cx, cz)
			if bits != 0 and w.sea(cx, WorldData.top_level(bits), cz) \
					and Grass.floating(w, cx, WorldData.top_level(bits), cz).has("materials:coral"):
				picks += 1
	_check(picks > 0, "corals on the reef floor are picked from the sea's surface (%d cells)" % picks)


## No snow lies all year on the hills of a hot land (a desert's), even where they rise
## over the snow line and are of another biome (the user's spot of 2026-11-20).
func _test_snowless_desert() -> void:
	var gen := WorldGen.new(9777280, 48, {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1,
		"mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}, false)
	var lay := gen.lay_out(-2857 - 24, -1815 - 24, 48, 48)
	var high := 0
	var snowy := 0
	for j in lay.heights.size():
		if lay.heights[j] >= gen.sea + WorldData.SNOW_LINE:
			high += 1
			snowy += 1 if lay.frost[j] > 0 else 0
	var key := Vector2i(floori(-2857 / float(WorldGen.CHUNK)), floori(-1815 / float(WorldGen.CHUNK)))
	gen.run(key, WorldGen.TERRAIN)
	var w: WorldData = gen.world
	var y := w.surface_y(-2857, -1815)
	_check(high > 100 and snowy == 0 and y >= w.sea_level + WorldData.SNOW_LINE and w.peak_snow(y + 1, -2857, -1815) == 0.0,
		"no snow lies on the hills of a desert over the snow line (%d high, %d snowy)" % [high, snowy])


## With the setting hillsides 1 no column of soft dry ground sticks out of a steep hillside
## a level over its two opposite neighbours (a checkerboard of cubes before: the user's
## river valley, 2026-12-02); the land only ever goes down, by HILLSIDE_ROUNDS at most.
func _test_hillsides() -> void:
	var counts := []
	var lays := []
	for on in 2:
		var gen := WorldGen.new(826736555, 48, {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1,
			"mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": on}, false)
		var lay := gen.lay_out(-140, -680, 64, 64)
		lays.append(lay)
		var out := 0
		for lz in range(4, 60):
			for lx in range(4, 60):
				var j := lz * 64 + lx
				var c: int = lay.heights[j]
				var soft: bool = lay.flags[j] & (WorldGen.SHEER_TOP | WorldGen.ENTRANCE) == 0 and Mat.can_slope(lay.tops[j])
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						soft = soft and lay.water[j + dz * 64 + dx] < 0
				if soft and (lay.heights[j - 1] == c - 1 and lay.heights[j + 1] == c - 1
						or lay.heights[j - 64] == c - 1 and lay.heights[j + 64] == c - 1):
					out += 1
		counts.append(out)
	var down := true
	for j in lays[0].heights.size():
		var d: int = lays[0].heights[j] - lays[1].heights[j]
		down = down and d >= 0 and d <= WorldGen.HILLSIDE_ROUNDS
	_check(counts[0] > 20 and counts[1] < counts[0] / 10 and down,
		"no column sticks out of a hillside with hillsides 1 (%d before, %d after; only lowered: %s)" % [counts[0], counts[1], down])


## With the setting edges 1 two climate biomes meet in a band of patches (edge_fray), not on a line: at the edge of a
## wood and a meadow in the user's world the line between them is much longer, and each biome keeps about its share.
func _test_edges() -> void:
	var lines := []
	var shares := []
	for on in 2:
		var gen := WorldGen.new(826736555, 48, {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1,
			"mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": 1,
			"edges": on}, false)
		var lay := gen.lay_out(1000, 784, 96, 96, 2)
		var line := 0
		var count := {}
		for lz in 96:
			for lx in 96:
				var b: int = lay.biome[lz * 96 + lx]
				count[b] = count.get(b, 0) + 1
				if lx < 95 and lay.biome[lz * 96 + lx + 1] != b:
					line += 1
				if lz < 95 and lay.biome[(lz + 1) * 96 + lx] != b:
					line += 1
		lines.append(line)
		shares.append(count)
	var kept := true
	for b: int in shares[0]:
		kept = kept and absi(shares[1].get(b, 0) - shares[0][b]) < 96 * 96 / 10
	_check(lines[0] > 20 and lines[1] > lines[0] * 3 / 2 and kept,
		"climate biomes meet in patches with edges 1 (a line of %d before, %d after; shares kept: %s)" % [lines[0], lines[1], kept])


## With grounds 1 (new worlds) the grass of the woods has moss in patches, clay lies by fresh
## water and stone shows on steep wooded mountainsides; with 0 none of it does, and nothing
## but grass changes.
func _test_grounds() -> void:
	var lays := []
	for on in 2:
		var gen := WorldGen.new(826736555, 48, {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1,
			"mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": 1,
			"edges": 1, "grounds": on}, false)
		lays.append(gen.lay_out(-800, -800, 200, 200, 8))
	var moss := Mat.index("plants:moss_ground")
	var bank := Mat.of_role("bank", -1)
	var got := {}
	var only_grass := true
	for j in 200 * 200:
		var was: int = lays[0].tops[j]
		var now: int = lays[1].tops[j]
		if was == now:
			continue
		only_grass = only_grass and was == Mat.GRASS
		got[now] = got.get(now, 0) + 1
	_check(moss >= 0 and got.get(moss, 0) > 100 and got.get(bank, 0) > 20 and got.get(Mat.STONE, 0) > 0 and only_grass,
		"grounds 1 lays moss in the woods, clay by fresh water, stone on steep slopes, only over grass (%s)" % [got])


## The benchmark's world (content/core/bench_world.yaml, BenchLand): each place is still what
## its name says after a change of the generator (its cases would time another land), the
## player stands on dry ground at each, and the campfires and the lights stand free on firm ground. A
## failure here: look for the places again (tools/map.gd with the plan's seed and settings).
func _test_bench_world() -> void:
	var BenchLand: GDScript = load("res://src/shared/world/bench_land.gd")
	var gen = BenchLand.new()
	var w: WorldData = gen.world
	var wrong := []
	for name: String in ["spawn"] + BenchLand.place_names():
		var p: Vector2i = BenchLand.place(name)
		gen.generate_area(Vector2i((p.x - 24) >> 4, (p.y - 24) >> 4), Vector2i(((p.x + 24) >> 4) + 1, ((p.y + 24) >> 4) + 1))
		var crowns := 0
		var water := 0
		var ears := 0
		var n := 0
		for dz in range(-24, 25, 2):
			for dx in range(-24, 25, 2):
				if dx * dx + dz * dz > 24 * 24:
					continue
				n += 1
				var x := p.x + dx
				var z := p.y + dz
				crowns += int(w.leaf_col(x, z) != 0)
				water += int(_bench_wet(w, x, z))
				ears += int(Grass.ear_field_at(w, x, _bench_top(w, x, z), z))
		var dry := not _bench_wet(w, p.x, p.y)
		var ok: bool = dry and (name != "forest" or crowns > n * 0.8) and (name != "meadow" or crowns < n * 0.3) \
			and (not name in ["water", "sea", "camp"] or water > n * 0.2) \
			and (name in ["water", "sea", "camp", "cave"] or water == 0) and (name != "camp" or crowns > n * 0.2) \
			and (name != "field" or ears > n * 0.4)
		if not ok:
			wrong.append("%s %s: dry %s, crowns %d, water %d, ears %d of %d" % [name, p, dry, crowns, water, ears, n])
	# A place under the ground (`depths`): a floor with room over it, the ground closed above.
	var cave: Vector2i = BenchLand.place("cave")
	var deep: int = BenchLand.depth("cave")
	for d: Vector2i in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		if w.get_cell(cave.x + d.x, deep, cave.y + d.y) != Mat.AIR or w.get_cell(cave.x + d.x, deep + 1, cave.y + d.y) != Mat.AIR:
			wrong.append("no room in the cave at %s" % d)
	if deep <= 0 or w.get_cell(cave.x, deep - 1, cave.y) in [Mat.AIR, Mat.WATER] or _bench_top(w, cave.x, cave.y) < deep + 5:
		wrong.append("no cave at %s, %d" % [cave, deep])
	var things: Array = gen.plan_things()
	for t: Array in things:
		var c: Vector3i = t[1]
		if w.get_cell(c.x, c.y, c.z) != Mat.AIR or w.get_cell(c.x, c.y - 1, c.z) in [Mat.AIR, Mat.WATER]:
			wrong.append("%s at %s" % [t[0], c])
	# The town's things (96 in rows, optimization row 16) and the novelties (the run «Новинки») stand in clearings: no
	# trunk among them.
	for block: String in BenchLand.ROWS:
		var at: Vector2i = BenchLand.place(block)
		gen.generate_area(Vector2i((at.x - 32) >> 4, (at.y - 24) >> 4), Vector2i(((at.x + 32) >> 4) + 1, ((at.y + 24) >> 4) + 1))
	for t: Array in things:
		var c: Vector3i = t[1]
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if w.log_col(c.x + d.x, c.z + d.y) != 0:
				wrong.append("a trunk at %s by %s" % [c, t[0]])
	var novelties: int = BenchLand.things_of("novelties").size()
	var by_camp: Array = BenchLand.things_of("camp")
	_check(wrong.is_empty() and things.size() == 6 + 96 + novelties + by_camp.size() and novelties >= 10 and not gen.decays(),
		"the benchmark's world has its places (%s), its campfires, lights, town and novelties on firm ground: %s %s" % [BenchLand.place_names(),
		wrong, things.size()])
	# The quick check's camp has the last of the novelties, whatever comes to their list, and its walk of 10 s from the forest,
	# where the world made for it has the player (BenchLand.come_to), ends by it.
	var last: Array = BenchLand.plan().novelties.things.slice(-by_camp.size()).map(func(t: Variant) -> String: return t[0] if t is Array else t)
	var way: float = (BenchLand.place("camp") - BenchLand.place("forest")).length()
	BenchLand.come_to = "forest"
	var there: Vector3i = BenchLand.new().spawn_guess
	BenchLand.come_to = "spawn"
	_check(by_camp.size() == 18 and by_camp.map(func(t: Array) -> String: return t[0]) == last and way > 80.0 and way < 100.0
		and Vector2i(there.x, there.z) == BenchLand.place("forest"),
		"the quick check's camp has the latest things, a walk from the forest: %s, %.0f cells, from %s" % [by_camp.size(), way, there])
	# The novelties' veins (`veins`) grow a patch of each plant over ore over them; their druses stand on the ground.
	var veins: Array = BenchLand.veins()
	var druses: Array = veins.filter(func(v: Array) -> bool: return v[2] < 0)
	veins = veins.filter(func(v: Array) -> bool: return v[2] > 0)
	var grown := {}
	var stood := 0
	for v: Array in veins + druses:
		var box: Rect2i = v[1]
		gen.generate_area(Vector2i(box.position.x >> 4, box.position.y >> 4), Vector2i(box.end.x >> 4, box.end.y >> 4) + Vector2i.ONE)
		for z in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				stood += int(w.get_cell(x, _bench_top(w, x, z), z) == v[0] and not Mat.RECORDS[v[0]].models.is_empty())
				for id: String in Grass.plants_on(w, x, _bench_top(w, x, z), z):
					if not Plants.BY_ID.get(id, {}).get("over_ore", []).is_empty():
						grown[id] = int(grown.get(id, 0)) + 1
	_check(veins.size() == 5 and grown.size() == 5 and grown.values().all(func(n: int) -> bool: return n >= 3),
		"the novelties' veins grow a patch of each plant over ore: %s" % [grown])
	_check(druses.size() == 5 and stood == 15, "three druses of each gem stand among the novelties: %d" % [stood])


## The level of the top cell of column x, z that is not air, leaves or a trunk.
func _bench_top(w: WorldData, x: int, z: int) -> int:
	return maxi(WorldData.top_level(~(w.air_col(x, z) | w.leaf_col(x, z) | w.log_col(x, z)) & w.all_bits), 0)


func _bench_wet(w: WorldData, x: int, z: int) -> bool:
	return w.get_cell(x, _bench_top(w, x, z), z) == Mat.WATER


## The demo world (content/core/demo_world.yaml, DemoLand and its parts) built whole over the
## plan's bounds: the start on dry land, every thing the plan sets down on free cells (an
## opening in its wall) over firm ground and on no other's cells, the animals on the ground,
## no tree grown into a building, a wall or a tower, a town that never decays, and stairs of
## blocks that a body walks up.
func _test_demo_world() -> void:
	var DemoWorld: GDScript = load("res://src/shared/world/demo_world.gd")
	var gen = DemoWorld.new(WorldStore.DEMO_SEED, 48, {})
	var plan: Dictionary = DemoWorld.plan()
	var b: Array = plan.bounds
	gen.generate_area(Vector2i(int(b[0]) >> 4, int(b[1]) >> 4), Vector2i((int(b[2]) >> 4) + 1, (int(b[3]) >> 4) + 1))
	var w: WorldData = gen.world
	var spawn: Array = plan.spawn
	_check(gen.ground_at(int(spawn[0]), int(spawn[1])) > w.sea_level and not gen.decays(),
		"the demo world starts on dry land and does not decay")
	# Set down as a new world does (Session.from_saved), each thing takes the cells of its model.
	var placed := Placed.new()
	placed.read_footprints()
	placed.world = w
	var things: Array = gen.plan_things()
	for t: Array in things:
		placed.put_plan(t)
	var taken := {}
	var wrong := []
	for e: Dictionary in placed.things:
		var id: String = e.item
		if DemoWorld.size_of(id) != Placed.size_of(id):
			wrong.append("%s is %d cells a side, the plan says %d" % [id, Placed.size_of(id), DemoWorld.size_of(id)])
		var opening := Placed.is_opening(id)
		for c: Vector3i in placed.cells_of(e):
			if taken.has(c):
				wrong.append("%s on %s at %s" % [id, taken[c], c])
			taken[c] = id
			if not opening:
				_demo_stands(w, id, c, Items.get_item(id).get("wall", false), wrong)
	for e: Dictionary in placed.lights:
		_demo_stands(w, e.item, e.cell, Placed.hang_of(e) != Placed.HANG_NONE, wrong)
		_demo_hung(w, e, wrong)
	var animals: Array = gen.plan_animals()
	for a: Dictionary in animals:
		var c := Vector3i((Vector3(a.at[0], a.at[1], a.at[2]) / WorldData.CELL).floor())
		if w.get_cell(c.x, c.y, c.z) != Mat.AIR or not Mat.is_solid(w.get_cell(c.x, c.y - 1, c.z)):
			wrong.append("a %s not on the ground at %s" % [a.kind, c])
	_check(things.size() > 1000 and animals.size() > 5 and wrong.is_empty(),
		"the demo world's %d things and %d animals stand free on firm ground: %s" % [things.size(), animals.size(), wrong.slice(0, 8)])
	# The crowns and trunks of the trees keep off what the plan builds with.
	var built := {}
	for role: String in plan.blocks:
		if not role in ["gravel", "sand"]:
			built[DemoWorld.block(role)] = true
	var grown := {}
	for part: Dictionary in gen.parts:
		var box: Rect2i = part.box
		for z in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				for y in range(w.sea_level, w.sea_level + 30):
					var m := w.get_cell(x, y, z)
					if m != Mat.LEAVES and m != Mat.LOG:
						continue
					for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
							Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
						if built.has(w.get_cell(x + d.x, y + d.y, z + d.z)):
							grown[box.get_center()] = true
	_check(grown.is_empty(), "no tree grows into the demo world's buildings, walls and towers: %s" % [grown.keys()])
	var steps := {}
	for c: Vector3i in w.forms:
		if WorldData.form_kind(w.forms[c]) == WorldData.FORM_STAIRS:
			steps[c] = w.forms[c] >> 2 & 3
	var barred := _unclimbed(w, steps)
	_check(steps.size() > 100 and barred.is_empty() and not things.any(func(t: Array) -> bool: return t[0] == gen.old_stairs()[0]),
		"the stairs of its buildings (%d steps) are blocks, walked up past what hangs and stands there: %s" % [steps.size(), barred])


## Notes in `wrong` when light `e` of the demo world hangs on no wall or under no ceiling.
func _demo_hung(w: WorldData, e: Dictionary, wrong: Array) -> void:
	var hang: int = Placed.hang_of(e)
	if hang == Placed.HANG_NONE:
		return
	var by: Vector3i = e.cell + (Vector3i.UP if hang == Placed.HANG_CEILING else Placed.SIDES[hang - 1])
	if not w.is_solid(by.x, by.y, by.z):
		wrong.append("%s hung on nothing at %s" % [e.item, e.cell])


## Notes in `wrong` when thing `id` of the demo world stands at cell `c` in a block, or over
## nothing (but one `hung` on a wall).
func _demo_stands(w: WorldData, id: String, c: Vector3i, hung: bool, wrong: Array) -> void:
	if w.get_cell(c.x, c.y, c.z) != Mat.AIR:
		wrong.append("%s in %s at %s" % [id, Mat.IDS[w.get_cell(c.x, c.y, c.z)], c])
	elif not hung and not Mat.is_solid(w.get_cell(c.x, c.y - 1, c.z)):
		wrong.append("%s over nothing at %s" % [id, c])

