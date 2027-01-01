extends "res://src/shared/game/hands/actions_farm.gd"
## Nature on its own (plan/backlog.md; decision 178, answers 1В and 2Б): day by day in the
## warm seasons (not in winter) each chunk the server holds grows back and spreads a
## little, the same on claimed land as anywhere. Bare natural ground beside grass grows
## over (where its biome lays grass, in a chunk the players changed: the generator's own
## bare ground stays bare, _bared); a bush now and then puts a new one of its kind
## beside it; a grown tree's seed now and then takes root on open ground near it, a
## sapling (ActionsFarm) that grows into the same species. So a felled wood comes back
## from the trees left at its edge, a dug-out bush from its neighbours. The chances are
## a year's, data of the content (a biome's `grass_back`, a bush's and a tree's
## `seeding`, with their `seed_reach`, `seed_tries` and a tree's `seed_room`), shared out
## over its warm days.
##
## A chunk keeps the count of warm days it has grown for (Chunk.grown, saved with it): one
## the clock has passed a warm day since (Clock.warm_days) is worked again, a row of
## columns at a time, one chunk after another (step_nature), with the chances of all the
## days it missed (at most a warm year, warm_year), so a chunk made again after a long time away
## catches up at once. A chunk first made, or saved before this, starts from today.

const BiomesData := preload("res://src/shared/content/biomes.gd")

## A forest fire (Wildfire) caught or went out in column `col`: `fire` is [kind
## (Wildfire.TREE or GRASS), the level its flames stand on, whether lightning struck it],
## empty when it went out. The client draws the flames from these.
signal fire_changed(col: Vector2i, fire: Array)
## Lightning struck the ground or a tree at `at` (world units; Wildfire), for the bolt
## and its thunder.
signal struck(at: Vector3)
const ContentSchema := preload("res://src/shared/content/content_schema.gd")

## Seconds between two rows of columns worked (each NATURE_ROWS rows of a chunk).
const NATURE_EVERY := 0.1
## A level no ground has (see _ground_top).
const NO_GROUND := -(1 << 20)
## The warm days of a year (spring, summer and autumn) of seasons of the default length;
## a world shares its chances, and catches a chunk up at most, over its own (warm_year:
## its seasons may be longer or shorter, «Длина сезона»).
const WARM_DAYS := ClockScript.DAYS_PER_SEASON * 3.0

## The chunk being worked and its next row (see step_nature); the chunks still to look at.
var _nature_key := Vector2i.ZERO
var _nature_row := -1
var _nature_keys: Array = []
var _nature_wait := 0.0
## The share of a year the chunk being worked grows for (its warm days missed / WARM_DAYS).
var _nature_share := 0.0


## Works on the year of nature for `seconds` of play: a row of the chunk being worked
## every NATURE_EVERY, then the next chunk due (see the top).
func step_nature(seconds: float) -> void:
	_nature_wait -= seconds
	if _nature_wait > 0.0:
		return
	_nature_wait = NATURE_EVERY
	if _nature_row < 0:
		_nature_row = 0 if _next_due() else -1
		return
	if not world.chunks.has(_nature_key):
		_nature_row = -1
		return
	regrow_row(_nature_key, _nature_row, _nature_share)
	_nature_row += 1
	if _nature_row >= WorldData.CHUNK:
		_nature_row = -1


## Picks the next chunk due a warm day (see the top) as the one to work, true when there
## is one; looks through the chunks held a few at a time.
func _next_due() -> bool:
	if _nature_keys.is_empty():
		_nature_keys = world.chunks.keys()
	var today: int = clock.warm_days
	var looked := 0
	while not _nature_keys.is_empty() and looked < 64:
		var key: Vector2i = _nature_keys.pop_back()
		looked += 1
		var c = world.chunks.get(key)
		if c == null or not c.final:
			continue
		if c.grown < 0:
			# Made now (or saved before warm days were counted): it starts from today.
			c.grown = today
			continue
		if c.grown < today:
			_nature_share = minf(today - c.grown, warm_year()) / warm_year()
			c.grown = today
			_nature_key = key
			return true
	return false


## The warm days of this world's year (WARM_DAYS for seasons of its own length).
func warm_year() -> float:
	return clock.season_days * 3.0


## The chance of a thing that happens with chance `year` in a year, over the share of a
## year `share`.
static func chance_over(year: float, share: float) -> float:
	return 1.0 - pow(1.0 - year, share)


## Works `share` of a year (see _nature_share) on row `row` (z within the chunk) of chunk
## `key`: each column's ground on top (see the top of the file).
func regrow_row(key: Vector2i, row: int, share := 1.0) -> void:
	# The chances over `share` by biome, bush type and tree species (index -> chance).
	var grass_back := {}
	var bush_seed := {}
	var tree_seed := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, row, clock.warm_days, clock.day])
	var z := key.y * WorldData.CHUNK + row
	if row == 0:
		overgrow(key)
	var looks := {}
	for lx in WorldData.CHUNK:
		var x := key.x * WorldData.CHUNK + lx
		var y := _ground_top(x, z)
		if y == NO_GROUND:
			continue
		var cell := Vector3i(x, y, z)
		var m: int = world.get_cell(x, y, z)
		if m == Mat.DIRT and world.is_natural(x, y, z) and _bared(x, z) and _grass_biome(x, z) and _grass_beside(cell) \
				and rng.randf() < _grass_chance(world.biome_at(x, z), share, grass_back):
			world.set_turf(cell, null)
			world.set_material(x, y, z, Mat.GRASS)
			_changed(cell)
		var up := cell + Vector3i.UP
		if world.bushes.has(up) and rng.randf() < _chance(Bushes.TYPES, world.bushes[up], share, bush_seed):
			var spot: Variant = _bush_spot(up, Bushes.TYPES[world.bushes[up]], rng)
			if spot != null:
				Growth.place_bush(world, spot.x, spot.y, spot.z, world.bushes[up])
				world.note_bush(spot)
				looks[WorldData.chunk_key(spot.x, spot.z)] = true
	# The trees whose trunk stands in the row.
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		if col.y != z or rng.randf() >= _chance(Trees.SPECIES, world.trees[col], share, tree_seed):
			continue
		var s: Dictionary = Trees.SPECIES[world.trees[col]]
		if s.is_empty() or s.get("dead", false) or _young_ground(col.x, col.y) != null \
				or world.get_cell(col.x, _ground_top(col.x, col.y) + 1, col.y) != Mat.LOG:
			continue
		var sapling := sapling_of(s.id)
		if sapling == "":
			continue
		var spot: Variant = _tree_spot(col, s, rng)
		if spot != null:
			world.set_field(spot, [sapling, 0.0, 0.0, s.id])
			world.note_edit(spot.x, spot.z)
			looks[WorldData.chunk_key(spot.x, spot.z)] = true
	sprout_stumps(key, z)
	grow_great(key, z)
	for k in looks:
		looks_changed.emit(k)


## The stumps of chunk `key` whose column is in row `z` (world z) grow back (decision 222,
## item 3): a stump of a species with `stump_sprouts` (broadleaf: conifers and palms do not),
## left in the ground, becomes a young tree of its kind (place_young, its sapling's record
## young under it, ActionsFarm.grow_young) that many warm years after it was first seen a stump
## (WorldData.tree_cut, noted here: a stump felled, blown over or burnt counts from its first
## warm day worked, one in a world saved before this from the day it is loaded). One with no
## room for the young tree over it, or on ground no root takes, waits. True if one grew.
func sprout_stumps(key: Vector2i, z: int) -> bool:
	var grew := false
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		if col.y != z:
			continue
		var t: int = world.trees[col]
		var s: Dictionary = Trees.SPECIES[t] if t >= 0 and t < Trees.SPECIES.size() else {}
		var foot := _stump_foot(col)
		if s.is_empty() or s.stump_sprouts <= 0.0 or foot == NO_GROUND:
			world.tree_cut.erase(col)
			continue
		if not world.tree_cut.has(col):
			world.tree_cut[col] = clock.warm_days
			world.note_light(col.x, col.y)
			continue
		if clock.warm_days - int(world.tree_cut[col]) < s.stump_sprouts * warm_year():
			continue
		var ground := Vector3i(col.x, foot - 1, col.y)
		var sapling := sapling_of(s.id)
		if sapling == "" or _room(Vector3i(col.x, foot, col.y)) + 1 < YOUNG_HEIGHT \
				or not _ground_roots(world.get_cell(ground.x, ground.y, ground.z)) \
				or world.field_at(ground) != null:
			continue
		var p: Dictionary = Plants.BY_ID[sapling]
		_place_tree(ground, t, 0.0)
		world.set_field(ground, [sapling, p.grow_days * p.get("young", 0.0), 1.0, s.id])
		grew = true
	return grew


## The trees of chunk `key` in row `z` (world z) grown from saplings become great (Growth.GREAT): a thick one of a species
## with a great look, its `great_years` warm years after it became a tree (WorldData.tree_age), whose trunk has room to
## grow up. One with none waits. True if one grew.
func grow_great(key: Vector2i, z: int) -> bool:
	var grew := false
	for col: Vector2i in world.tree_chunks.get(key, {}).keys():
		if col.y != z or int(world.tree_age.get(col, Growth.GREAT_AGE)) == Growth.GREAT_AGE:
			continue
		var t: int = world.trees[col]
		var s: Dictionary = Trees.SPECIES[t]
		if s.great_years <= 0.0 or clock.warm_days - int(world.tree_age[col]) < s.great_years * warm_year() or not Growth.has_great(t):
			continue
		var foot := []
		var look := Growth.standing_look(world, col, foot)
		if look < 0 or look / int(s.pictures.variants) != Growth.GREAT_SIZE - 1 or not _great_room(col, foot[0], t):
			continue
		Felling.clear(world, Vector3i(col.x, foot[0], col.y))
		_place_tree(Vector3i(col.x, foot[0] - 1, col.y), t, Growth.GREAT)
		grew = true
	return grew


## Whether the tree of species `t` in column `col`, its foot at level `foot`, has room to become great: nothing but its
## own trunk and leaves in the column as high as the great trunk goes, under the world's ceiling.
func _great_room(col: Vector2i, foot: int, t: int) -> bool:
	var top := foot + Growth.open_height(t, Growth.GREAT)
	if top > world.size_y:
		return false
	for y in range(foot, top):
		var m: int = world.get_cell(col.x, y, col.y)
		if m != Mat.AIR and m != Mat.LEAVES and m != Mat.LOG or world.blocker_top(col.x, y, col.y) > 0.0:
			return false
	return true


## The level of the one log of the stump standing in column `col` (a noted tree cut down to
## its foot, nothing lying there, no young tree's), NO_GROUND for none.
func _stump_foot(col: Vector2i) -> int:
	var bits: int = world.log_col(col.x, col.y)
	if bits == 0 or bits & (bits - 1) != 0 or world.tree_pieces.has(col):
		return NO_GROUND
	var foot: int = world.level_of(bits)
	if foot < 1 or Growth.young_at(world, col.x, foot, col.y) or world.get_cell(col.x, foot - 1, col.y) == Mat.LOG:
		return NO_GROUND
	return foot


## The trodden paths of chunk `key` nobody walked for their `overgrow_days` grow over
## into the ground they were (ActionsDig.wear), and the steps on ground that faded away
## are forgotten (WorldData.wear).
func overgrow(key: Vector2i) -> void:
	_scorch_back(key)
	var worn: Dictionary = world.wear.get(key, {})
	if worn.is_empty():
		return
	var now: float = clock.now()
	for col: Vector2i in worn.keys():
		var r: Array = worn[col]
		var from: String = r[2]
		if from == "":
			var m: int = world.get_cell(col.x, _ground_top(col.x, col.y), col.y)
			var to: int = Mat.tread_to[m] if m >= 0 and m < Mat.tread_to.size() else -1
			var days: float = Mat.RECORDS[to].overgrow_days if to >= 0 else 0.0
			if to < 0 or days > 0.0 and r[0] - (now - r[1]) * Mat.RECORDS[m].tread_steps / days <= 0.0:
				world.set_wear(col, null)
			continue
		var y := _ground_top(col.x, col.y)
		var path: int = _path_of(from)
		if y == NO_GROUND or path < 0 or world.get_cell(col.x, y, col.y) != path:
			world.set_wear(col, null)
			continue
		var days: float = Mat.RECORDS[path].overgrow_days
		if days > 0.0 and now - r[1] >= days:
			world.set_wear(col, null)
			world.set_material(col.x, y, col.y, Mat.index(from))
			_changed(Vector3i(col.x, y, col.y))


# --- A forest fire (Wildfire) -------------------------------------------------------


## A forest fire burnt down the tree standing in column `col`: its trunk and crown go, its
## stump stays, and by the stump lie what a burnt tree leaves (Items.after_fire: charcoal,
## ash). One lightning `struck` splits and falls as a storm blows one over, toward `dir`
## (Felling.blow_over). True if a tree stood there.
func burn_tree(col: Vector2i, dir: Vector2, struck_by := false) -> bool:
	var foot := []
	if Growth.standing_look(world, col, foot) < 0:
		return false
	if struck_by and blow_down(col, dir):
		return true
	var before := {}
	for key in world.drops:
		before[key] = world.drops[key].size()
	var s: Dictionary = Trees.SPECIES[world.trees[col]]
	var gone: Array[Vector3i] = Felling.clear(world, Vector3i(col.x, foot[0] + (1 if Felling.keeps_stump(s) else 0), col.y))
	if gone.is_empty():
		return false
	var left := Items.after_fire()
	for id: String in left:
		var a := Dice.angle()
		var at := floor_under(Vector3i(col.x, foot[0] + 1, col.y)) + Vector3(cos(a), 0.0, sin(a)) * CELL * 0.8
		world.heap_drop(id, at, left[id], Dice.angle(), Items.NORMAL_QUALITY, lies_until(id))
	_fallen(gone, before)
	return true


## A forest fire went over the ground on top of column `col`: the natural ground there
## whose material has a `scorch` (grass, moss) becomes it (scorched ground), its plants
## burnt, and it is noted to grow back (WorldData.scorch). True if it was scorched.
func scorch(col: Vector2i) -> bool:
	var y := _ground_top(col.x, col.y)
	if y == NO_GROUND:
		return false
	var m: int = world.get_cell(col.x, y, col.y)
	var to: int = Mat.scorch_to[m] if m >= 0 and m < Mat.scorch_to.size() else -1
	if to < 0 or not world.is_natural(col.x, y, col.y):
		return false
	var cell := Vector3i(col.x, y, col.y)
	world.set_turf(cell, null)
	world.set_wear(col, null)
	world.set_material(col.x, y, col.y, to)
	world.set_scorch(col, [clock.now(), Mat.IDS[m]])
	_changed(cell)
	return true


## The scorched ground of chunk `key` goes through the stages of a burn (each material's
## `regrow` after its `regrow_days`, counted from when the stage began: fresh ash, an old
## burn with morels, a green one with fireweed and saplings) and the last grows back into
## what burnt its own `overgrow_days` later; a column dug or built over since is forgotten.
func _scorch_back(key: Vector2i) -> void:
	var burnt: Dictionary = world.scorch.get(key, {})
	if burnt.is_empty():
		return
	var now: float = clock.now()
	for col: Vector2i in burnt.keys():
		var r: Array = burnt[col]
		var from := Mat.index(r[1])
		var y := _ground_top(col.x, col.y)
		var m: int = world.get_cell(col.x, y, col.y) if y != NO_GROUND else -1
		if from < 0 or not _burn_stage(Mat.scorch_to[from], m):
			world.set_scorch(col, null)
			continue
		var next: int = Mat.regrow_to[m]
		var cell := Vector3i(col.x, y, col.y)
		if next >= 0:
			if now - r[0] >= Mat.RECORDS[m].regrow_days:
				world.set_scorch(col, [now, r[1]])
				# What was picked on this stage (morels) does not keep the next one's plants away.
				world.set_turf(cell, null)
				world.set_material(col.x, y, col.y, next)
				_changed(cell)
				_burn_sapling(cell, Mat.RECORDS[next].saplings)
			continue
		var days: float = Mat.RECORDS[m].overgrow_days
		if days > 0.0 and now - r[0] >= days:
			world.set_scorch(col, null)
			world.set_turf(cell, null)
			world.set_material(col.x, y, col.y, from)
			_changed(cell)


## Whether material `m` is one of the stages of a burn that begins with material `first`
## (its `regrow` chain; a few stages at most).
static func _burn_stage(first: int, m: int) -> bool:
	var at := first
	for i in 8:
		if at < 0:
			return false
		if at == m:
			return true
		at = Mat.regrow_to[at]
	return false


## How far from a cell of a burn a tree (standing or a stump) gives it a seed (_burn_sapling).
const BURN_SEED_REACH := 8


## With chance `share` (by the cell, so the same everywhere), a seed of the nearest tree
## within BURN_SEED_REACH, a burnt one's stump too, takes root on ground cell `cell` of a burn
## as its sapling, where its `seed_room` is free of trunks.
func _burn_sapling(cell: Vector3i, share: float) -> void:
	if share <= 0.0 or float(hash(cell) % 10007) / 10007.0 >= share:
		return
	var best := -1
	var near := BURN_SEED_REACH * BURN_SEED_REACH + 1
	for dz in range(-BURN_SEED_REACH, BURN_SEED_REACH + 1):
		for dx in range(-BURN_SEED_REACH, BURN_SEED_REACH + 1):
			var d := dx * dx + dz * dz
			if d < near and world.trees.has(Vector2i(cell.x + dx, cell.z + dz)):
				near = d
				best = world.trees[Vector2i(cell.x + dx, cell.z + dz)]
	if best < 0 or best >= Trees.SPECIES.size():
		return
	var s: Dictionary = Trees.SPECIES[best]
	var sapling := sapling_of(s.id)
	if sapling == "" or s.get("dead", false) or not can_root(cell, best) or _trunk_near(cell.x, cell.z, s.seed_room):
		return
	world.set_field(cell, [sapling, 0.0, 0.0, s.id])
	world.note_edit(cell.x, cell.z)
	looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


## Whether bare ground in column x, z may green over: its chunk is one the players changed.
## The bare ground of a chunk nobody touched is the land's own, laid bare by the generator,
## and greening it would keep the chunk for good (audit DATA-102).
func _bared(x: int, z: int) -> bool:
	var c = world.chunk_at(x, z)
	return c != null and c.edited


## The wind carries seeds `reach` cells at most along `dir` (x, z) onto the ground on top
## of column x, z (Storms): bare natural dirt (where its biome lays grass, in a chunk the
## players changed: _bared) with grass
## upwind grows over, and grass cut short (turf "") with a clump of flowers upwind (Grass.
## flower_clump) gets a flower. True if anything grew.
func blow_seeds(x: int, z: int, dir: Vector2, reach: int) -> bool:
	var y := _ground_top(x, z)
	if y == NO_GROUND:
		return false
	var cell := Vector3i(x, y, z)
	var m: int = world.get_cell(x, y, z)
	if m == Mat.DIRT:
		if not world.is_natural(x, y, z) or not _bared(x, z) or not _grass_biome(x, z) or not _upwind(cell, dir, reach, false):
			return false
		world.set_turf(cell, null)
		world.set_material(x, y, z, Mat.GRASS)
		_changed(cell)
		return true
	if m != Mat.GRASS or world.turf_at(cell) != "" or Plants.FLOWERS == "" or not _upwind(cell, dir, reach, true):
		return false
	world.set_turf(cell, Plants.FLOWERS)
	grass_changed.emit(cell)
	return true


## The wind carries a seed of the grown tree in column `col` downwind along `dir` (x, z;
## Storms): it takes root as its sapling (see regrow_row) on open ground from its
## `seed_reach` to twice that downwind, a little to either side, with no trunk within its
## `seed_room`. True if one took root.
func blow_tree_seed(col: Vector2i, dir: Vector2, rng: RandomNumberGenerator) -> bool:
	var t: int = world.trees.get(col, -1)
	if t < 0 or t >= Trees.SPECIES.size() or Growth.standing_look(world, col) < 0:
		return false
	var s: Dictionary = Trees.SPECIES[t]
	if s.get("dead", false):
		return false
	var sapling := sapling_of(s.id)
	if sapling == "":
		return false
	var reach: int = s.seed_reach
	for i in s.seed_tries:
		var p := Vector2(col) + dir * rng.randf_range(reach, 2.0 * reach) + Vector2(-dir.y, dir.x) * rng.randf_range(-2.0, 2.0)
		var x := roundi(p.x) | 1
		var z := roundi(p.y) | 1
		var y := _ground_top(x, z)
		if y == NO_GROUND or Vector2i(x, z) == col:
			continue
		var cell := Vector3i(x, y, z)
		if Mat.is_bed(world.get_cell(x, y, z)) or not can_root(cell, t) or _trunk_near(x, z, s.seed_room):
			continue
		world.set_field(cell, [sapling, 0.0, 0.0, s.id])
		world.note_edit(x, z)
		looks_changed.emit(WorldData.chunk_key(x, z))
		return true
	return false


## True when grass (a clump of flowers, `flowers`) grows within `reach` cells upwind of
## ground cell `cell` (against `dir`), a level up or down at most.
func _upwind(cell: Vector3i, dir: Vector2, reach: int, flowers: bool) -> bool:
	for i in range(1, reach + 1):
		var x := cell.x - roundi(dir.x * i)
		var z := cell.z - roundi(dir.y * i)
		if flowers:
			if Grass.flower_clump(x, z) > 0.0 and world.get_cell(x, _ground_top(x, z), z) == Mat.GRASS \
					and world.turf_at(Vector3i(x, _ground_top(x, z), z)) == null:
				return true
			continue
		for dy in [0, 1, -1]:
			if world.get_cell(x, cell.y + dy, z) == Mat.GRASS:
				return true
	return false


## The chance over `share` of a year of the `seeding` of record `i` of `list` (a bush
## type's, a tree species'), kept in `known` by index; 0 for a record not loaded.
static func _chance(list: Array, i: int, share: float, known: Dictionary) -> float:
	if not known.has(i):
		known[i] = chance_over(list[i].seeding, share) if i >= 0 and i < list.size() else 0.0
	return known[i]


## The chance over `share` of a year that bare ground beside grass in biome `b` grows over
## (its `grass_back`; the schema's default where the biome is not known), kept in `known`.
static func _grass_chance(b: int, share: float, known: Dictionary) -> float:
	if not known.has(b):
		var r := BiomesData.of(b)
		known[b] = chance_over(r.get("grass_back", ContentSchema.default_of("biomes", "grass_back")), share)
	return known[b]


## The sapling plant a seed of tree species `tree` sprouts as: its own (a sapling whose
## `tree` it is), else one of a species with the same leaves (it looks alike while small);
## "" for none.
static func sapling_of(tree: String) -> String:
	return Growth.sapling_of(tree)


## The level of the ground on top of column x, z (under the air, leaves and trunks over
## it), NO_GROUND for water there or no ground at all.
func _ground_top(x: int, z: int) -> int:
	var c = world.chunk_at(x, z)
	if c == null:
		return NO_GROUND
	# From the highest cell that is not air (the column's air mask), down.
	var solid: int = ~c.air[world.col_of(x, z)] & world.all_bits
	if solid == 0:
		return NO_GROUND
	var y: int = world.size_y - 1
	while y > 0 and solid & (1 << y) == 0:
		y -= 1
	while y >= 0:
		var m: int = world.get_cell(x, y, z)
		if m == Mat.WATER:
			return NO_GROUND
		if m != Mat.AIR and m != Mat.LEAVES and m != Mat.LOG:
			return y
		y -= 1
	return NO_GROUND


## True where the biome of column x, z lays grass on top (or is not known).
func _grass_biome(x: int, z: int) -> bool:
	var b: int = world.biome_at(x, z)
	return b == WorldData.NO_BIOME or BiomesData.of(b).get("top", "grass") == "grass"


## True when a grass cell is beside ground cell `cell` (a level up or down at most).
func _grass_beside(cell: Vector3i) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for dy in [0, 1, -1]:
			if world.get_cell(cell.x + d.x, cell.y + dy, cell.z + d.y) == Mat.GRASS:
				return true
	return false


## An air cell near bush cell `at` (of type `bush`, its record: `seed_reach`,
## `seed_tries`) where a new bush fits: on grass a level up or down at most, with no bush
## beside it; null for none found.
func _bush_spot(at: Vector3i, bush: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var reach: int = bush.seed_reach
	for i in bush.seed_tries:
		var x := at.x + rng.randi_range(-reach, reach)
		var z := at.z + rng.randi_range(-reach, reach)
		var y := _ground_top(x, z)
		if y == NO_GROUND or absi(y + 1 - at.y) > 1 or world.get_cell(x, y, z) != Mat.GRASS:
			continue
		var spot := Vector3i(x, y + 1, z)
		if not Growth.bush_fits(world, spot.x, spot.y, spot.z) or _bush_beside(spot):
			continue
		return spot
	return null


## True when a bush stands in or beside cell `at`.
func _bush_beside(at: Vector3i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if world.bushes.has(at + Vector3i(dx, 0, dz)):
				return true
	return false


## A ground cell near the trunk in column `col` (of species `s`, its record: `seed_reach`,
## `seed_room`, `seed_tries`) where its seed takes root (see can_root): on the trees'
## lattice, with no trunk within `seed_room` columns; null for none found.
func _tree_spot(col: Vector2i, s: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var reach: int = s.seed_reach
	for i in s.seed_tries:
		var x := (col.x + rng.randi_range(-reach, reach)) | 1
		var z := (col.y + rng.randi_range(-reach, reach)) | 1
		if Vector2i(x, z) == col:
			continue
		var y := _ground_top(x, z)
		if y == NO_GROUND:
			continue
		var cell := Vector3i(x, y, z)
		if Mat.is_bed(world.get_cell(x, y, z)) or not can_root(cell, Trees.index(s.id)) or _trunk_near(x, z, s.seed_room):
			continue
		return cell
	return null


## True when a trunk stands within `room` columns of column x, z.
func _trunk_near(x: int, z: int, room: int) -> bool:
	for dz in range(-room, room + 1):
		for dx in range(-room, room + 1):
			if world.trees.has(Vector2i(x + dx, z + dz)):
				return true
	return false
