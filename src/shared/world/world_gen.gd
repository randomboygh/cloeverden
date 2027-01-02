extends "res://src/shared/world/land_layout.gd"
## Deterministic world generator: the same seed and settings always give the same
## world, whatever order its chunks are made in. The world has no edge: everything
## comes from noise at the column itself, so any chunk can be made at any time, as the
## player comes near (see ChunkStreamer), and made again the same after it was dropped.
## Continents and oceans come from a very slow noise, mountains, plateaus and cliff
## coasts from slower and faster ones over the land (and flat beaches where the cliff
## noise is low), rivers run along the zero lines of a noise, widening towards the sea
## and parting into deltas at it, and lakes fill its high spots, both at the level of
## the sea. A mountain rises from a gentle foot through woods to bare scree and stone,
## snowy at the top (WorldData.SNOW_LINE); the rivers that rise on it come down in
## steps, over rapids and waterfalls, and now and then a cave is cut into its side. The
## climate (warmth and moisture) is noise too, so biomes spread over hundreds of cells. A chunk
## is made in three stages that each read only what the stages before left in place:
## 1. TERRAIN: the columns of the chunk and a margin around it are laid out (height,
##    water, top, biome), then the cells are written: stone with ore, dirt, the top,
##    water, caves. The crowns of planted neighbours that reach in are grown into it.
## 2. PLANTED: trees by biome. A crown may reach into the next chunk: into one not made
##    yet it is grown with that chunk's terrain. Which column gets a tree is a hash of the
##    column, so neighbours agree without looking at each other's cells.
## 3. SHAPED: slopes and corners (see WorldData.update_shapes) and bushes, once the
##    chunks around are planted, so nothing changes under them later.
## A chunk is meshed when it is SHAPED and its neighbours are planted (see `needed`); the stages
## are ordered by the session of the world (Session.make_chunks). Every generated cell is
## marked wild: loose ground lies as slopes wherever it steps down one cell, while
## stone, steep patches, cliffs and canyon walls keep sheer walls. Water above the sea
## never stands beside open air: banks are raised to its level and caves keep away
## from it. Each stage is done a few rows (or a tree) at a time; sizes are in cells.
## A chunk the player changed comes back from the save (`saved`, see WorldStore) in
## place of its terrain stage, SHAPED at once, and grows its trees again into the
## chunks around that are not final, as its planting would have.

## A chunk reached `stage` (a job of it finished, see step): a chunk from the save comes
## back SHAPED in place of its terrain.
signal made(key: Vector2i, stage: int)

const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Numbering := preload("res://src/shared/world/numbering.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const StartFinder := preload("res://src/shared/world/start_finder.gd")
const StartLook := preload("res://src/shared/world/start_look.gd")
const StartSieve := preload("res://src/shared/world/start_sieve.gd")
## How far a tree reaches from its trunk, so a chunk made again knows which trees of
## its neighbours to grow again (see Growth.place).
const TREE_REACH := 10
## Stages of a chunk (see above); 0 is nothing yet.
const TERRAIN := 1
const PLANTED := 2
const SHAPED := 3
## Chance of a tree on a lattice column of the wooded slopes of a mountain (WOODS), at least.
const WOODS_CHANCE := 0.12
## With relief 1 the spawn keeps this many cells from mountains, mesas, gorges and tors
## (see _calm_around): about the chunks built before the world is ready.
const SPAWN_CALM := 64
## Veins are of one ore in each block of 2^VEIN_SHIFT cells a side (see _vein).
const VEIN_SHIFT := 3
## Kinds of caves (Biomes.CAVES): each region of about CAVE_REGION cells across of a tier
## of halls is one kind, its edges bent by up to CAVE_WOBBLE cells; the rock CAVE_WALL
## levels round its halls and galleries, thinning away beside them, is the kind's
## `cave_walls`; water of a flooded kind
## stands at most this high under a hall's ceiling (so a way through stays above it).
const CAVE_REGION := 160.0
const CAVE_WOBBLE := 48.0
const CAVE_WALL := 3
## How far below a hall's threshold (HALL_FROM) of its noise the rock is still the kind's.
const CAVE_WALL_REACH := 0.08
const FLOOD_HEADROOM := 2
## The halls' widest lens (HALL_RISE + 1.8): `pools_from` is a share of it.
const HALL_MOST := 6.3

var world: WorldData
## Cells of a chunk sent by a server that numbers its materials in another order:
## its index -> the loaded index (see Mat.remap); empty when the orders agree. A save's
## chunks are read by `numberings` instead.
var material_map := PackedByteArray()
## The orders the saved chunks' contents are numbered in (Numbering.of_world, kept in
## world.json), the loaded one among them at `numbering` (Numbering.add_current); the
## chunks packed name it (`order`). Empty for a generator with no save of its own.
var numberings: Array = []
var numbering := 0
## Numbering.maps of each saved order, by its index, made when first needed.
var _maps := {}
## Stage of each chunk, by Vector2i(cx, cz); absent means nothing is made yet.
var stages := {}
## The laid-out columns of chunks between TERRAIN and SHAPED (see _window), by chunk.
var layouts := {}
## The columns the rows of the chunks' windows laid out (before the window passes, see
## _lay_row), by chunk: [done (a byte a column), then an array a field of LAID_INTS,
## LAID_FLOATS, LAID_BYTES]. A window is WINDOW columns a side for a chunk's CHUNK, so its
## margins are its neighbours' columns, and every window that reached them laid them out
## again: nearly half the layout of a chunk (2026-12-10). Only the columns within MARGIN of
## a chunk's sides are kept (no other window reaches the rest), till every window round
## them is laid out (_drop_laid).
var _laid := {}
## A chunk's cells all stone, made with the generator and never changed: a new chunk starts
## from its levels under the lowest of its columns' dirt (_fill_row; optimization row 11,
## WORLD-6B: a write a cell was a quarter of the terrain stage).
var _stone := PackedByteArray()
## The biome tables the columns in _laid were laid out with: other tables (mods read
## again) lay out other columns.
var _laid_for: Array = []
## What a row of a window lays out of a column (_lattice_row, _water_row, _cover_row), by
## the type of its array: whole numbers, fractions, bytes.
const LAID_INTS := ["heights", "water"]
const LAID_FLOATS := ["land", "coast", "river", "side", "seaward", "lake", "climb", "flows"]
const LAID_BYTES := ["tops", "flags", "biome", "frost", "kind", "feature", "cut", "falls"]
## Chunks whose laid-out columns are kept at most, the oldest let go first.
const LAID_KEPT := 256
## The candidate trees of each planted chunk (see _tree_candidates), so they can grow
## again into a neighbour made again.
var planted := {}
## The spawns found since the game started, by what they depend on (_spawn_key): the map
## of «New world» looks for its world's spawn a little a frame, and the world then made of
## it took the same search again in one frame at 0 % of the loading (up to 1.9 s on a PC,
## 3.3 s on a phone, 2026-12-10).
static var _found_spawns := {}

## Where the player is first put: a meadow near the origin, refined by find_spawn once
## its chunk is made.
var spawn_guess: Vector3i
## The water bits _halls left in the column it last cut (a flooded cave).
var _hall_water := 0
## The spawn is still being looked for (seek_spawn); where the search is (ring, row,
## column), and whether land was met yet (the fallback).
var seeking := false
var _seek := Vector3i.ZERO
var _seek_land := false
## The parts of the rings laid out ahead (see _seek_column), the last few.
var _seek_parts: Array[Dictionary] = []
## What the spawn depends on (see _spawn_key), set when the search begins.
var _seek_key := ""
## Whether spawn_guess is the world's start: found by the search, or kept by its save (take_start).
var spawn_known := false
## The search for a start in the biome of the setting `start` (_seek_in_biome), and whether it found none.
var _finder: StartFinder = null
var start_missed := false
## What lies near the spawn, once read (the finder's, else by look_round).
var start_look: StartLook = null
## Rings of columns the spawn is looked for in.
const SPAWN_RINGS := 160
## Columns of a ring laid out at once by the spawn's search (see _seek_column).
const SEEK_PART := 16
## The highest over the sea the spawn may lie.
const SPAWN_HIGH := 8
## Which of those parts may have a biome a player may start in.
var _sieve: StartSieve = null
## Where chunks the player changed are kept between runs: has_chunk(key) and
## read_chunk(key) -> Dictionary (see WorldStore); null makes every chunk anew.
var saved


## Whether a worker thread lays out and fills the new chunks the session asks for ahead
## (`start` with `away`; optimization row 12b): a PC, the Android app, a server on them. The
## browser has no threads, and the worlds laid out by plan (the test, demo and benchmark
## lands, a client's copy of a server's world) keep to the main thread.
var threads := false
## The generator the worker makes terrain with (_make_twin): its own noises, caches and a world
## of its own, so the two threads share nothing but the content tables (TableLock).
var _twin
## The terrain job the worker is at, null when it has room (has_room).
var _task: Away
## The chunks whose terrain was started away and is not done: nothing else starts it.
var _pending := {}
## Terrain chunks made by the worker, and those it began that the main thread made after
## all (the tables changed under them): for tests and the log.
var away_made := 0
var away_failed := 0
## Steps the worker takes between two looks at the lock (TableLock.enter): a step is up to
## ~0.5 ms on a PC, and the main thread waits that long when it swaps the tables.
const AWAY_BATCH := 4
## `step` with this many steps or more is asked to finish the job: it waits for the worker.
const AT_ONCE := 1 << 20
## The steps of a terrain job before its trees (see _terrain_step), the cave squares apart.
var _terrain_rows := 0
## `missing` asked only for what can start now: on the worker (terrain neither begun away
## nor kept in the save), on the main thread (a chunk kept in the save; the trees of a
## chunk with its terrain).
const READY_AWAY := 1
const READY_HERE := 2


## A chunk's terrain made by the worker thread: the columns laid out and the cells written
## by the twin generator into a chunk of the twin's own world, which the main thread then
## takes (`_land`). Stale when the content tables changed under it (TableLock.epoch) or it
## was told to stop: the job is then made on the main thread.
class Away extends RefCounted:
	var twin
	var key: Vector2i
	## The chunks round `key` that have their terrain (what the twin's _drop_laid asks).
	var stages := {}
	var epoch := 0
	var id := -1
	var failed := false
	## What it made: the chunk and its window of laid-out columns.
	var chunk
	var lay: Dictionary
	## The worker's time, µs.
	var us := 0
	var _lock := Mutex.new()
	var _stop := false


	func stop() -> void:
		_lock.lock()
		_stop = true
		_lock.unlock()


	func _stopped() -> bool:
		_lock.lock()
		var s := _stop
		_lock.unlock()
		return s


	## The pool's task: the twin's own terrain job, a few steps at a time under the lock.
	func run() -> void:
		var t0 := Time.get_ticks_usec()
		var job = null
		while true:
			var stale := TableLock.enter(TableLock.GEN_SLOT) != epoch or _stopped()
			var built := false
			if not stale:
				if job == null:
					twin.stages = stages
					twin.layouts.clear()
					twin.world.take_chunk(key)
					job = twin.start(key, TERRAIN)
				built = twin.step(job, AWAY_BATCH)
				if built:
					chunk = twin.world.take_chunk(key)
					lay = job.lay
					twin.layouts.clear()
			elif job != null:
				twin.world.take_chunk(key)
				twin.layouts.clear()
			TableLock.leave(TableLock.GEN_SLOT)
			if stale:
				failed = true
				break
			if built:
				break
		us = Time.get_ticks_usec() - t0


## What `start` asks for the chunks kept: `saved`. (RemoteGen is its own: it cannot hold
## itself in `saved`, a reference to itself would keep it alive for ever.)
func _kept():
	return saved


## A chunk's generation job, stepped a row of columns (or a tree) at a time (see start,
## step).
class Job extends RefCounted:
	var key: Vector2i
	var stage: int
	## Steps done so far and to do.
	var row := 0
	var rows: int
	## The window of laid-out columns (TERRAIN).
	var lay: Dictionary
	## Candidate trees (PLANTED), or the neighbours' trees to grow again (TERRAIN):
	## x, z, species, ground height.
	var trees: Array = []
	## The saved record of a chunk brought back instead of made (see pack).
	var restore: Dictionary
	## The crown of the tree grown last and the next of its points to fill, a few
	## points a step (see CROWN_STEP).
	var crown: Array[Vector3i] = []
	var crown_at := 0
	var done := false
	## The trees of a saved chunk grown before their species were drawn as they are now
	## (WorldCells.TREE_LOOKS, see pack_chunk), grown again its last steps: [column, species].
	var regrow: Array = []
	## The map of a saved chunk's materials into the loaded order (empty when they agree)
	## and the first steps it takes, REMAP_LEVELS levels of cells a step, before the chunk
	## is unpacked.
	var cell_map := PackedInt32Array()
	var remaps := 0
	## The worker's task that makes its terrain (WorldGen.Away), null once the main thread took
	## what it made (or for a job of the main thread alone).
	var away


## A world made at once over the chunks 0..area (all SHAPED), for tests and tools.
static func generate(seed_value: int, area := Vector2i(4, 4), sy := 48, options := {}) -> WorldData:
	var gen := new(seed_value, sy, options)
	gen.generate_area(Vector2i.ZERO, area)
	return gen.world


## A generator of the world of `seed_value` (`sy` levels, WorldGen settings `options`);
## with `spawn` false the spawn is not looked for here but by seek_spawn, a little at a
## time (the map of «New world»), spawn_guess the fallback till then.
func _init(seed_value: int, sy := 48, options := {}, spawn := true) -> void:
	world_seed = seed_value
	size_y = sy
	settings = DEFAULT_SETTINGS.duplicate()
	for k in options:
		if settings.has(k):
			settings[k] = clampi(int(options[k]), 0, 2) if k != "start" else maxi(0, int(options[k]))
	world = WorldData.new(sy)
	sea = world.sea_level
	beach = Mat.of_role("beach", Mat.DIRT)
	bank = Mat.of_role("bank", Mat.DIRT)
	scree = Mat.of_role("scree", Mat.STONE)
	snow = Mat.of_role("snow", Mat.STONE)
	peat = Mat.of_role("peat", Mat.DIRT)
	salt = Mat.of_role("salt", beach)
	ice = Mat.of_role("ice", Mat.STONE)
	grounds = {"grass": Mat.GRASS, "dirt": Mat.DIRT, "stone": Mat.STONE, "sand": beach, "clay": bank, "snow": snow, "peat": peat, "salt": salt, "ice": ice, "scree": scree}
	ore = Mat.ORE if Mat.ORE >= 0 else Mat.STONE
	_stone.resize(WorldData.LAYER * sy)
	_stone.fill(Mat.STONE)
	_terrain()
	_noises()
	coast_level = _coast_level()
	_terrain_rows = window_noises.size() + 1 + WINDOW + WINDOW_ENDS + 2 + CHUNK
	threads = can_thread()
	if spawn:
		spawn_guess = _pick_spawn()
	else:
		_seek_start()


## Whether this generator may make terrain in a worker thread: the build has threads (not
## the browser), the device a second core, and the world is laid out by the noises alone.
func can_thread() -> bool:
	return get_script().resource_path == "res://src/shared/world/world_gen.gd" and TableLock.threads()


## The worker's generator: this one's world again (seed, settings, the terrain numbers and
## grounds as this one took them when it was made, whatever the mods' tables say now), with
## noises, caches and a world of its own.
func _make_twin():
	var g = get_script().new(world_seed, size_y, settings, false)
	g.threads = false
	g.seeking = false
	g.settings = settings.duplicate()
	for key: String in Terrain.TERRAIN:
		if not key.begins_with("noise_") and key != "id" and key != "title" and key in self:
			var v: Variant = get(key)
			g.set(key, v.duplicate() if v is Array else v)
	g.noise_specs = noise_specs.duplicate(true)
	for key: String in ["beach", "bank", "scree", "snow", "peat", "salt", "ice", "ore", "sea"]:
		g.set(key, get(key))
	g.grounds = grounds.duplicate()
	g._noises()
	g.coast_level = coast_level
	g._terrain_rows = g.window_noises.size() + 1 + WINDOW + WINDOW_ENDS + 2 + CHUNK
	return g


## Whether the worker is free to take a chunk's terrain (`start` with `away`).
func has_room() -> bool:
	return threads and _task == null


## Sends the terrain of chunk `key` to the worker.
func _send(key: Vector2i) -> Away:
	if _twin == null:
		_twin = _make_twin()
	var a := Away.new()
	a.twin = _twin
	a.key = key
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var k := Vector2i(key.x + dx, key.y + dz)
			if k != key and (stages.get(k, 0) >= TERRAIN or _pending.has(k)):
				a.stages[k] = TERRAIN
	a.epoch = TableLock.epoch
	_task = a
	_pending[key] = true
	a.id = WorkerThreadPool.add_task(a.run, true, "chunk terrain")
	return a


## Whether `step` would find work in `job`: not while the worker is at its terrain.
func landed(job: Job) -> bool:
	return job.away == null or WorkerThreadPool.is_task_completed(job.away.id)


## Takes what the worker made of `job` (waiting for it with `wait`): the chunk goes into the
## world, and the job goes on here with the neighbours' trees that reach in. False while
## the worker is at it. A stale task's job is made here from its first step.
func _land(job: Job, wait: bool) -> bool:
	var a: Away = job.away
	if not wait and not WorkerThreadPool.is_task_completed(a.id):
		return false
	WorkerThreadPool.wait_for_task_completion(a.id)
	job.away = null
	if _task == a:
		_task = null
	if a.failed:
		away_failed += 1
		job.lay = _window(job.key.x * CHUNK - MARGIN, job.key.y * CHUNK - MARGIN, WINDOW, WINDOW)
		job.trees = _regrown(job.key)
		job.row = 0
		job.rows = _terrain_rows + job.trees.size()
		return true
	away_made += 1
	world.put_chunk(a.chunk)
	job.lay = a.lay
	job.trees = _regrown(job.key)
	job.row = _terrain_rows
	job.rows = _terrain_rows + job.trees.size()
	return true


func _notification(what: int) -> void:
	# No method of its own can be called on an object being deleted: the members still can.
	if what == NOTIFICATION_PREDELETE and _task != null:
		_task.stop()
		WorkerThreadPool.wait_for_task_completion(_task.id)


## Makes the chunks from..to (ends exclusive) SHAPED, with what they need around.
func generate_area(from: Vector2i, to: Vector2i) -> void:
	for stage: int in [TERRAIN, PLANTED, SHAPED]:
		var grow := SHAPED - stage
		for cz in range(from.y - grow, to.y + grow):
			for cx in range(from.x - grow, to.x + grow):
				if stages.get(Vector2i(cx, cz), 0) < stage:
					run(Vector2i(cx, cz), stage)
	world.refresh_shapes()


## Runs one stage of a chunk at once.
func run(key: Vector2i, stage: int) -> void:
	var job := start(key, stage)
	while job != null and not step(job, 1 << 30):
		pass


func stage_of(key: Vector2i) -> int:
	return stages.get(key, 0)


## True when every chunk within `reach` of `key` has reached `stage`.
func around(key: Vector2i, reach: int, stage: int) -> bool:
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if stages.get(Vector2i(key.x + dx, key.y + dz), 0) < stage:
				return false
	return true


## The first chunk within `reach` of `key` that has not reached `stage`, nearest to
## `key` first, or null when all have; of those as near to `key`, the nearest to chunk
## `toward` when it is given (where the player is: the world is made from the player
## outwards).
## With `ready` only a chunk whose stage can start now: READY_AWAY on the worker, READY_HERE
## on the main thread beside it (see the consts).
func missing(key: Vector2i, reach: int, stage: int, toward: Variant = null, ready := 0) -> Variant:
	var kept = _kept() if ready != 0 and stage == TERRAIN else null
	for r in range(0, reach + 1):
		var best: Variant = null
		var best_d := 1 << 30
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var k := Vector2i(key.x + dx, key.y + dz)
				if stages.get(k, 0) < stage:
					if ready != 0:
						if stage == TERRAIN:
							if _pending.has(k) or (kept != null and kept.has_chunk(k)) != (ready == READY_HERE):
								continue
						elif stages.get(k, 0) < stage - 1:
							continue
					if toward == null:
						return k
					var d: int = (k - toward).length_squared()
					if d < best_d:
						best_d = d
						best = k
		if best != null:
			return best
	return null


## The next stage some chunk needs before `key` can be meshed: [chunk, stage], or
## empty when it can be (of the chunks around it the nearest to `toward` first, see
## missing). A chunk is meshed once it is SHAPED, which takes the chunks
## around it PLANTED (a chunk from the save, SHAPED at once, still waits for them: its
## meshes read their cells). No terrain past those: until 2026-12-25 their trees waited
## for it, two chunks out all round, in a walk two of the seven it made a row.
func needed(key: Vector2i, toward: Variant = null) -> Array:
	var m: Variant = missing(key, 1, TERRAIN, toward)
	if m != null:
		return [m, TERRAIN]
	m = missing(key, 1, PLANTED, toward)
	if m != null:
		return [m, PLANTED]
	if stages.get(key, 0) < SHAPED:
		return [key, SHAPED]
	return []


## What the main thread can do now towards meshing `key` while the worker makes the terrain
## (`needed` less what waits for it): a chunk of the save brought back, the trees of a chunk
## with its terrain, the shapes of `key` with its trees around; empty for nothing.
func work(key: Vector2i, toward: Variant = null) -> Array:
	var m: Variant = missing(key, 1, TERRAIN, toward, READY_HERE)
	if m != null:
		return [m, TERRAIN]
	m = missing(key, 1, PLANTED, toward, READY_HERE)
	if m != null:
		return [m, PLANTED]
	if stages.get(key, 0) < SHAPED and around(key, 1, PLANTED):
		return [key, SHAPED]
	return []


## Drops a chunk the player has not changed: its cells, trees and bushes are made
## again the same when it is needed again, and its light marks (what nature dropped, what
## was gathered: WorldData.note_light) wait in the light layer till then (keep_light,
## put_light). Chunks the player changed stay.
func forget(key: Vector2i) -> bool:
	var c: WorldData.Chunk = world.chunks.get(key)
	if c != null and c.edited:
		return false
	if _pending.has(key):
		return false
	world.keep_light(key)
	world.remove_chunk(key)
	stages.erase(key)
	layouts.erase(key)
	planted.erase(key)
	return true


## The record of chunk `key` for the save: what WorldData keeps of it and the trees
## it planted, which grow again into the chunks around when those are made anew.
func pack(key: Vector2i) -> Dictionary:
	world.refresh_shapes()
	var d := world.pack_chunk(key)
	d["planted"] = planted.get(key, [])
	if not numberings.is_empty():
		d["order"] = numbering
	return d


## Takes the orders of the save (Numbering.of_world of its world.json): the chunks read
## are translated into the loaded order, the ones packed name it (see numberings).
func number_by(saved: Array) -> void:
	numberings = saved.duplicate(true)
	numbering = Numbering.add_current(numberings)
	_maps.clear()


## Puts saved chunk record `d` into the loaded order (see numberings, material_map), all
## but its cells: gives the map of its materials (saved -> loaded, empty when they agree),
## by which the job puts the cells in order a few levels a step (REMAP_LEVELS).
func _translate(d: Dictionary) -> PackedInt32Array:
	if numberings.is_empty():
		if material_map.is_empty():
			return PackedInt32Array()
		var map := PackedInt32Array()
		for m in material_map:
			map.append(m)
		return map
	var at: Variant = d.get("order", 0)
	var order: int = int(at) if (at is int or at is float) and int(at) >= 0 and int(at) < numberings.size() else 0
	if order == numbering:
		return PackedInt32Array()
	if not _maps.has(order):
		_maps[order] = Numbering.maps(numberings[order])
	if Numbering.same(_maps[order]):
		return PackedInt32Array()
	Numbering.translate(d, _maps[order], false)
	return _maps[order].get("materials", PackedInt32Array())


# --- Jobs ------------------------------------------------------------------------


## Begins `stage` of chunk `key`, which must have reached the stage before it (for SHAPED its
## neighbours too, see the top of the file). With `away` a new chunk's
## terrain goes to the worker thread when it has room (has_room): `step` then does nothing
## till the worker is done (`landed`), takes the chunk and grows the neighbours' trees.
func start(key: Vector2i, stage: int, away := false) -> Job:
	if _pending.has(key):
		push_error("the terrain of chunk %s is being made by the worker" % key)
		return null
	if stages.get(key, 0) != stage - 1:
		push_error("stages of chunk %s go in order: at %d, asked for %d" % [key, stages.get(key, 0), stage])
		return null
	var job := Job.new()
	job.key = key
	job.stage = stage
	var kept = _kept()
	if stage == TERRAIN and kept != null and kept.has_chunk(key):
		var d: Dictionary = kept.read_chunk(key)
		if world.can_unpack(d):
			job.cell_map = _translate(d)
			if not job.cell_map.is_empty():
				job.remaps = ceili(d.cells.size() / float(CHUNK * CHUNK * REMAP_LEVELS))
			job.restore = d
			job.trees = d.get("planted", [])
			job.rows = job.remaps + 1 + job.trees.size()
			if not d.get("biome") is PackedByteArray or not d.get("frost") is PackedByteArray:
				# Saved before chunks kept their columns' biomes (or frost): laid out
				# again, a row a step.
				job.rows += CHUNK
			if int(d.get("looks", 0)) < world.TREE_LOOKS:
				job.regrow = Growth.outgrown(d.get("trees", []), int(d.get("looks", 0)))
				job.rows += job.regrow.size()
			return job
		push_error("saved chunk %s is broken or of another world: made anew" % key)
	if stage == TERRAIN and away and has_room():
		job.away = _send(key)
		job.rows = 1
		return job
	match stage:
		TERRAIN:
			job.lay = _window(key.x * CHUNK - MARGIN, key.y * CHUNK - MARGIN, WINDOW, WINDOW)
			job.trees = _regrown(key)
			job.rows = window_noises.size() + 1 + WINDOW + WINDOW_ENDS + 2 + CHUNK + job.trees.size()
		PLANTED:
			job.trees = _tree_candidates(key, layouts[key])
			job.rows = job.trees.size()
			# Known as they begin to grow: a neighbour whose terrain the worker brings meanwhile takes them (_regrown).
			planted[key] = job.trees
		SHAPED:
			job.rows = 2 * SHAPE_BANDS
	return job


## Points of a crown filled in one step: a big oak has some 150, and a whole tree was
## the longest step of the generator (2026-10-24). The points of a column go at once
## (Growth.fill): 16 of them take some 0.1 ms on a PC, a slow phone four or five times that.
const CROWN_STEP := 16
## The steps that finish the laid-out window, one each: the pools and springs, the cliffs evened and the cave entrances, the pits
## filled, the banks raised, the hillsides cut. All in the last row's step took up to
## ~2.5 ms on a PC, ~10 ms on a slow phone (optimization row 12, WORLD-8C).
const WINDOW_ENDS := 5
## Levels of a saved chunk's cells put into the loaded order a step (Job.cell_map): a
## whole chunk at once is 12 288 cells, chunk-sized work in one frame.
const REMAP_LEVELS := 4


## Does the next `n` steps of the job; true when the stage is done.
func step(job: Job, n: int) -> bool:
	if job.away != null and not _land(job, n >= AT_ONCE):
		return false
	world.track_edits = false
	# A saved chunk is final: it takes only the trees grown again in it (see Job.regrow).
	var opened = null
	if not job.regrow.is_empty() and job.row >= job.rows - job.regrow.size() and world.chunks.has(job.key):
		opened = world.chunks[job.key]
		opened.final = false
	while n > 0 and (job.row < job.rows or job.crown_at < job.crown.size()):
		if job.crown_at < job.crown.size():
			job.crown_at = Growth.fill(world, job.crown, job.crown_at, CROWN_STEP)
		elif not job.restore.is_empty():
			# Counted first: a row that breaks off with an error is not begun again for ever.
			var row := job.row
			var r := row - job.remaps
			job.row += 1
			if Journal.trace_sink.is_valid():
				Journal.trace("server: saved chunk %s row %d of %d (%d remaps, %d trees, %d regrown)" % [job.key, row,
					job.rows, job.remaps, job.trees.size(), job.regrow.size()])
			if r < 0:
				var per := CHUNK * CHUNK * REMAP_LEVELS
				Numbering.translate_cells(job.restore, job.cell_map, row * per, (row + 1) * per)
			elif r == 0:
				world.unpack_chunk(job.restore)
			elif r <= job.trees.size():
				_plant(job, job.trees[r - 1], true)
			elif row < job.rows - job.regrow.size():
				_biome_row(job.key, r - 1 - job.trees.size())
			else:
				if opened == null:
					opened = world.chunks[job.key]
					opened.final = false
				# Saved again with its trees as they grow now.
				world.unsaved[job.key] = true
				var t: Array = job.regrow[row - job.rows + job.regrow.size()]
				job.crown = Growth.regrow(world, t[0], t[1], size_y)
				job.crown_at = 0
		else:
			match job.stage:
				TERRAIN:
					# Grottos and sinkholes are worked out a square a step before the caves are cut.
					if job.row == window_noises.size() + 1 + WINDOW + WINDOW_ENDS and _settle_caves(job.lay):
						n -= 1
						continue
					# So are the rivers' nodes, before the rows that ask for them.
					if net != null and job.row == window_noises.size() + 1 and net.settle(job.lay.x0, job.lay.z0, job.lay.w, job.lay.h):
						n -= 1
						continue
					_terrain_step(job, job.row)
				PLANTED:
					_plant(job, job.trees[job.row])
				SHAPED:
					_shape_step(job.key, job.row)
			job.row += 1
		n -= 1
	if opened != null:
		opened.final = true
	world.track_edits = true
	if job.row >= job.rows and job.crown_at >= job.crown.size() and not job.done:
		job.done = true
		_pending.erase(job.key)
		if not job.restore.is_empty():
			job.stage = SHAPED
			stages[job.key] = SHAPED
			planted[job.key] = job.trees
			made.emit(job.key, SHAPED)
			return true
		stages[job.key] = job.stage
		if job.stage == TERRAIN:
			layouts[job.key] = job.lay
		elif job.stage == PLANTED:
			_reshape_edges(job.key)
		elif job.stage == SHAPED:
			_bushes(job.key, layouts[job.key])
			layouts.erase(job.key)
			var c: WorldData.Chunk = world.chunks.get(job.key)
			if c != null:
				c.final = true
			# Its trees and bushes are all there now: what nature left on it comes back.
			world.put_light(job.key)
		made.emit(job.key, job.stage)
	return job.done


## The steps of the terrain stage: sample the noises one by one, the slow ones on the
## lattice, lay out the rows of the window, then a step each (WINDOW_ENDS) to lay pools and springs, even the cliffs and lay the
## cave entrances, fill the pits, raise the banks and cut the hillsides, cut the
## caves into the mountains' sides, lay the descents into the caves, write the rows of cells, then grow the neighbours' trees that
## reach in.
func _terrain_step(job: Job, row: int) -> void:
	var noises := window_noises.size()
	if row < noises:
		_sample(job.lay, row)
		return
	row -= noises
	if row == 0:
		_lattice(job.lay)
		return
	row -= 1
	if row < WINDOW:
		_lay_row(job.lay, row)
		return
	row -= WINDOW
	if row < WINDOW_ENDS:
		match row:
			0:
				_drop_laid(job.key)
				_swamp_pools(job.lay)
				_springs(job.lay)
			1:
				_cliffs(job.lay)
				_entrances(job.lay)
			2:
				_fill_pits(job.lay)
			3:
				_banks(job.lay)
			4:
				_hillsides(job.lay)
		return
	row -= WINDOW_ENDS
	if row == 0:
		_tunnels(job.lay)
		if settings.cave_shape >= 2:
			_grottos(job.lay)
			_sinkholes(job.lay)
		return
	row -= 1
	if row == 0:
		if settings.cave_shape >= 1:
			_cut_descents(job.lay)
		return
	row -= 1
	if row < CHUNK:
		if row == 0:
			world.add_chunk(job.key)
		_fill_row(job.key, job.lay, row)
		return
	row -= CHUNK
	_plant(job, job.trees[row], true)


## Lays out row `lz` of a chunk's window as _layout_row does: the columns a window laid
## out before are taken from _laid, the others laid out and kept there. A column is laid
## out the same in any window (see lay_out_apart), so the world does not change.
func _lay_row(lay: Dictionary, lz: int) -> void:
	if not _keeps_columns():
		_layout_row(lay, lz)
		return
	if not is_same(_laid_for, Biomes.RECORDS):
		_laid.clear()
		_laid_for = Biomes.RECORDS
	var w: int = lay.w
	var x0: int = lay.x0
	var z: int = lay.z0 + lz
	var row := lz * w
	var lz_in := z & WorldData.MASK
	var base := lz_in << WorldData.SHIFT
	# The row's columns in each chunk (from, to, its laid-out columns), and which of them
	# a window laid out before.
	var parts: Array = []
	var known := PackedByteArray()
	known.resize(w)
	var lx := 0
	while lx < w:
		var end := mini(w, lx + CHUNK - ((x0 + lx) & WorldData.MASK))
		var key := Vector2i((x0 + lx) >> WorldData.SHIFT, z >> WorldData.SHIFT)
		var got: Array = _laid.get(key, [])
		if got.is_empty():
			got = _new_laid(lay)
			_laid[key] = got
		var done: PackedByteArray = got[0]
		for i in range(lx, end):
			known[i] = done[base + ((x0 + i) & WorldData.MASK)]
		parts.append([lx, end, got])
		lx = end
	var temp: PackedByteArray = lay.grids[12]
	var zoned := zone_grid < 0
	var i := 0
	while i < w:
		if known[i] != 0:
			i += 1
			continue
		var k := i + 1
		while k < w and known[k] == 0:
			k += 1
		if not zoned:
			zoned = true
			temp = _zoned(lay.grids[zone_grid], temp, row, w)
		_lattice_row(lay, lz, i, k)
		_water_row(lay, lz, temp, i, k)
		_cover_row(lay, lz, temp, i, k)
		i = k
	# What each column takes: its fields from the chunk's laid-out columns, or its fields
	# kept there (only the columns within MARGIN of a chunk's side are in other windows),
	# or nothing.
	# Listed per chunk once, not tested per column per field (optimization row 10, WORLD-6A):
	# a new window takes nothing and keeps only its columns near the chunks' sides.
	var edge_row := lz_in < MARGIN or lz_in >= CHUNK - MARGIN
	for part: Array in parts:
		var from: int = part[0]
		var to: int = part[1]
		var got: Array = part[2]
		var off := base + ((x0 + from) & WorldData.MASK) - from
		var takes := PackedInt32Array()
		var keeps := PackedInt32Array()
		for c in range(from, to):
			var lx_in := (x0 + c) & WorldData.MASK
			if known[c] != 0:
				takes.append(c)
			elif edge_row or lx_in < MARGIN or lx_in >= CHUNK - MARGIN:
				keeps.append(c)
		if takes.is_empty() and keeps.is_empty():
			continue
		var f := 1
		for name: String in LAID_INTS:
			var mine: PackedInt32Array = lay[name]
			var kept: PackedInt32Array = got[f]
			for c in takes:
				mine[row + c] = kept[off + c]
			for c in keeps:
				kept[off + c] = mine[row + c]
			f += 1
		for name: String in LAID_FLOATS:
			var mine: PackedFloat32Array = lay[name]
			var kept: PackedFloat32Array = got[f]
			for c in takes:
				mine[row + c] = kept[off + c]
			for c in keeps:
				kept[off + c] = mine[row + c]
			f += 1
		for name: String in LAID_BYTES:
			var mine: PackedByteArray = lay[name]
			var kept: PackedByteArray = got[f]
			for c in takes:
				mine[row + c] = kept[off + c]
			for c in keeps:
				kept[off + c] = mine[row + c]
			f += 1
		var done: PackedByteArray = got[0]
		for c in keeps:
			done[off + c] = 1


## Whether this generator lays out every column the same in any window (_lay_row): not the
## test world nor the demo world, whose plans lay their own over some.
func _keeps_columns() -> bool:
	return true


## The laid-out columns of a chunk, none done yet: an array a field of LAID_INTS,
## LAID_FLOATS and LAID_BYTES, of the types of window `lay`'s.
static func _new_laid(lay: Dictionary) -> Array:
	var done := PackedByteArray()
	done.resize(CHUNK * CHUNK)
	var got: Array = [done]
	for f: String in LAID_INTS + LAID_FLOATS + LAID_BYTES:
		var b: Variant = lay[f].slice(0, 0)
		b.resize(CHUNK * CHUNK)
		got.append(b)
	return got


## Lets go of the laid-out columns of the chunks round `key` (its window just laid out)
## that no window will ask for again: every chunk round them has its terrain. A chunk
## made again later lays its columns out anew. The oldest go past LAID_KEPT.
func _drop_laid(key: Vector2i) -> void:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var r := key + Vector2i(dx, dz)
			if not _laid.has(r):
				continue
			var all := true
			for ez in range(-1, 2):
				for ex in range(-1, 2):
					var c := r + Vector2i(ex, ez)
					if c != key and stages.get(c, 0) < TERRAIN:
						all = false
			if all:
				_laid.erase(r)
	while _laid.size() > LAID_KEPT:
		_laid.erase(_laid.keys()[0])


## Writes the biomes and the frost of one row of chunk `key` from the layout (a chunk
## saved before chunks kept them, see Chunk.biome, Chunk.frost).
func _biome_row(key: Vector2i, row: int) -> void:
	var c: WorldData.Chunk = world.chunks[key]
	var lay := lay_out(key.x * CHUNK, key.y * CHUNK + row, CHUNK, 1)
	var biome: PackedByteArray = lay.biome
	var frost: PackedByteArray = lay.frost
	for lx in CHUNK:
		c.biome[(row << WorldData.SHIFT) | lx] = biome[lx]
		c.frost[(row << WorldData.SHIFT) | lx] = frost[lx]


# --- Cells of a chunk ------------------------------------------------------------


## The ore of the vein at cell x, y, z: which of the loaded ores (Mat.vein_at, by their
## `veins`) the world's seed gives the block of VEIN cells it lies in.
func _vein(x: int, y: int, z: int) -> int:
	if Mat.ORES.size() < 2:
		return ore
	var h := hash(Vector4i(x >> VEIN_SHIFT, y >> VEIN_SHIFT, z >> VEIN_SHIFT, world_seed))
	return Mat.vein_at((h & 0xFFFF) / 65536.0, ore)


## The ore of the vein at cell x, y, z in the rock of a far island: as _vein, by the ores'
## `island_veins` (gold, silver and platinum more often).
func _isle_vein(x: int, y: int, z: int) -> int:
	if Mat.ORES.size() < 2:
		return ore
	var h := hash(Vector4i(x >> VEIN_SHIFT, y >> VEIN_SHIFT, z >> VEIN_SHIFT, world_seed))
	return Mat.island_vein_at((h & 0xFFFF) / 65536.0, ore)


## Writes the cells of one row of the chunk from the laid-out columns: stone with ore,
## a few cells of dirt (not under stone tops) or of the top's own (Mat.layers), the top, water up to its level, and
## caves under dry land away from water.
func _fill_row(key: Vector2i, lay: Dictionary, row: int) -> void:
	var c: WorldData.Chunk = world.chunks[key]
	if row == 0:
		# The chunk is new (all air, see _terrain_step) and every cell of it wild: set at
		# once, so the columns write only what differs, the tops and the water (a write a
		# cell was a quarter of the terrain stage, 2026-12-10).
		c.natural.fill(WorldData.WILD)
		# Its stone up to the lowest dirt of its columns at once (see _stone): the columns
		# write from there up, and below it only the ores.
		var lo := size_y
		for lz in CHUNK:
			for lx in CHUNK:
				var jj := (lz + MARGIN) * WINDOW + lx + MARGIN
				var h: int = lay.heights[jj]
				lo = mini(lo, h if lay.tops[jj] == Mat.STONE else maxi(0, h - 4))
		lay["stone_below"] = lo
		var cells0 := _stone.slice(0, lo * WorldData.LAYER)
		cells0.resize(c.cells.size())
		c.cells = cells0
	var stone_below: int = lay.stone_below
	var air_new := Mat.AIR == 0
	var sy := size_y
	var layer := WorldData.LAYER
	var heights: PackedInt32Array = lay.heights
	var water: PackedInt32Array = lay.water
	var tops: PackedByteArray = lay.tops
	var flags: PackedByteArray = lay.flags
	var cells := c.cells
	var natural := c.natural
	var air_cols := c.air
	var water_cols := c.water
	var wild_cols := c.wild
	var all: int = world.all_bits
	var cave_t := _byte(CAVE_FROM[settings.caves])
	var mouth_cave_t := _byte(MOUTH_CAVE_FROM[settings.caves])
	var adit: PackedByteArray = lay.adit
	var pit: PackedByteArray = lay.pit
	var shape: PackedByteArray = lay.grids[3]
	var bands := PackedInt32Array([Mat.STONE, bank, beach, bank, Mat.STONE])
	var ore_t := _byte(0.55)
	var ore_top_t := _byte(0.7)
	var x_first := key.x * CHUNK
	var z := key.y * CHUNK + row
	# Does any column of the row want caves? Then sample the 3D noises along it.
	var caves := PackedByteArray()
	var ores := PackedByteArray()
	var want := false
	for lx in CHUNK:
		if heights[(row + MARGIN) * WINDOW + lx + MARGIN] > sea + 2:
			want = true
			break
	if want:
		n_caves.offset = Vector3(x_first, 0.0, z)
		n_ores.offset = Vector3(x_first, 0.0, z)
		# A slice of 3D noise: x along the row, y up (every other level), z this row.
		if settings.cave_shape == 0:
			caves = _slice(n_caves, CHUNK, sy)
		ores = _slice(n_ores, CHUNK, sy)
	var isle_bytes: PackedByteArray = lay.island
	for lx in CHUNK:
		var j := (row + MARGIN) * WINDOW + lx + MARGIN
		var col := (row << WorldData.SHIFT) | lx
		c.biome[col] = lay.biome[j]
		c.frost[col] = lay.frost[j]
		var height := heights[j]
		var wt := water[j]
		var top: int = tops[j]
		var rocky := top == Mat.STONE
		var dirt := height if rocky else maxi(0, height - 4)
		var bed := maxi(0, height - Mat.layers[top])
		var i := col
		# The rock of a far island: its ores more often, the rarer ones more (see _isle_vein).
		var isle_rock: bool = isle_bytes[j] >= ISLE_ROCK
		var vein_t := ore_t - ISLAND_ORE_EASE if isle_rock else ore_t
		i += stone_below * layer
		for y in range(stone_below, dirt):
			cells[i] = Mat.STONE
			i += layer
		if want:
			# The slice of noise holds every other level: a look a pair.
			for pair in (dirt + 1) >> 1:
				if ores[pair * CHUNK + lx] > vein_t:
					for y in range(pair * 2, mini(pair * 2 + 2, dirt)):
						cells[y * layer + col] = _isle_vein(x_first + lx, y, z) if isle_rock else _vein(x_first + lx, y, z)
		for y in range(dirt, bed):
			cells[i] = Mat.DIRT
			i += layer
		for y in range(maxi(dirt, bed), height):
			cells[i] = top
			i += layer
		if flags[j] & STRATA:
			# A mesa's walls are banded: layers of stone, clay and sand two cells
			# thick, wavering a little.
			var wob: int = shape[j] >> 6
			for y in range(maxi(0, sea - 2), height):
				cells[col + y * layer] = bands[((y + wob) >> 1) % bands.size()]
		if isle_rock and rocky and want and ores[(height >> 1) * CHUNK + lx] > ore_top_t - ISLAND_ORE_EASE:
			cells[i] = _isle_vein(x_first + lx, height, z)
		else:
			cells[i] = _vein(x_first + lx, height, z) if rocky and want and ores[(height >> 1) * CHUNK + lx] > ore_top_t else top
		if flags[j] & SHEER_TOP:
			natural[i] = WorldData.WILD | WorldData.SHEER
		var y := height + 1
		var wet := WorldData.WILD | (WorldData.BOG if flags[j] & MIRE else (WorldData.SWAMP if flags[j] & MARSH else 0))
		if lay.feature[j] == OCEAN:
			wet |= WorldData.SEA_WATER
		elif lay.feature[j] == RIVER or lay.feature[j] == CANYON:
			wet |= WorldData.RIVER_WATER
		while y <= wt:
			i += layer
			cells[i] = Mat.WATER
			natural[i] = wet
			y += 1
		if not air_new:
			for yy in range(maxi(height, wt) + 1, sy):
				i += layer
				cells[i] = Mat.AIR
		var air_bits := all & ~((1 << (maxi(height, wt) + 1)) - 1)
		water_cols[col] = ((1 << (wt + 1)) - 1) & ~((1 << (height + 1)) - 1) if wt > height else 0
		# Caves stay three cells under dry land away from any water, so they never
		# leak, and are bigger under a cave mouth. The mouth itself is a gallery cut
		# into the foot of a wall or a pit from the surface (see _entrances).
		if settings.cave_shape >= 1:
			if height > sea + 2 and wt < 0 and _dry_around(water, j):
				air_bits |= _halls(cells, col, x_first + lx, z, height, lay, j)
				if _hall_water != 0:
					water_cols[col] |= _hall_water
			# A descent is cut wherever it runs on dry land, low ground too, or it
			# would end in a wall.
			if wt < 0:
				air_bits |= _descent_air(cells, col, height, lay.descent[j] - 1)
			if lay.grotto[j] > 0 and wt < 0 and _dry_around(water, j):
				# A descent's floor and the rubble beside it stay ground (the way back up).
				var fl: int = maxi(lay.grotto[j] - 1, maxi(lay.descent[j] - 1, lay.pile[j] - 1))
				air_bits |= _grotto_air(cells, col, height, fl, lay.vault[j])
		elif height > sea + 2 and wt < 0 and _dry_around(water, j):
			if want:
				var t2 := 2 * (mouth_cave_t if flags[j] & ENTRANCE else cave_t)
				i = layer + col
				for yc in range(1, height - 3):
					if caves[(yc >> 1) * CHUNK + lx] + caves[((yc + 1) >> 1) * CHUNK + lx] > t2:
						cells[i] = Mat.AIR
						air_bits |= 1 << yc
					i += layer
			var from := 0
			var to := -1
			if adit[j] > 0:
				from = adit[j]
				to = mini(from + ADIT - 1, height)
			elif pit[j] > 0:
				from = height - pit[j] + 1
				to = height
			for yc in range(from, to + 1):
				cells[yc * layer + col] = Mat.AIR
				air_bits |= 1 << yc
		air_cols[col] = air_bits
		wild_cols[col] = all


## Cave shape 1 (new worlds): the halls under column x, z (cells of the column `col`),
## their bits of air. Each hall is a lens round a middle level that wanders slowly
## (HALL_MID under the sea, give or take HALL_WANDER): a domed ceiling up to HALL_RISE
## over the rim's, a floor that rises gently to the rim; a second tier TIER_GAP lower;
## galleries three to five cells wide along the zero lines of n_gallery join them.
## Every hollow is three cells tall or more, so nothing is a slit, and three cells of
## ground stay over it and round it. The way in is a descent (see _cut_descents): its floor here is
## ground and a hall it passes is filled up to it and to the rubble beside it.
func _halls(cells: PackedByteArray, col: int, x: int, z: int, height: int, lay: Dictionary, j: int) -> int:
	var layer := WorldData.LAYER
	var bits := 0
	# How high a hall may go and the middle level, worked out where there is one or its walls.
	var placed := false
	var cap := 0
	var mid := 0.0
	var entrance: bool = lay.flags[j] & ENTRANCE != 0
	var t: float = HALL_FROM[settings.caves] - (0.25 if entrance else 0.0)
	var way: int = lay.descent[j] - 1
	var gw := GALLERY_WIDTH + 0.02 * n_mid.get_noise_2d(z, x)
	_hall_water = 0
	for tier in 2:
		var v := (n_hall if tier == 0 else n_hall2).get_noise_2d(x, z)
		var half := 0.0
		var tt := t + tier * 0.12
		if v > tt:
			half = 1.8 + HALL_RISE * sqrt(clampf((v - tt) / 0.3, 0.0, 1.0))
		var g := absf(n_gallery.get_noise_2d(x + tier * 977, z))
		if g < gw:
			half = maxf(half, 1.6 + 0.6 * (1.0 - g / gw))
		# The rock round a hall or a gallery of the tier, a little past their edge, is its
		# kind's (`cave_walls`).
		# Round a hall, CAVE_WALL levels over and under it; beside one, a shell that
		# thins away from it (by how far its noise is under the threshold).
		var near := maxf((v - tt + CAVE_WALL_REACH) / CAVE_WALL_REACH, 1.0 - (g - gw) / gw)
		if not (half > 0.0 or near > 0.0):
			# Neither a hall nor its walls: the kind is not asked for (most columns).
			continue
		if not placed:
			placed = true
			# Three cells of ground over a hall, and beside it too where the ground beside is
			# lower (a cliff's foot): a hall open to the side drops whoever walks in.
			var heights: PackedInt32Array = lay.heights
			var low := height
			for dz in range(-1, 2):
				var base := j + dz * WINDOW
				low = mini(low, mini(heights[base - 1], mini(heights[base], heights[base + 1])))
			cap = low - 4
			# Three cells of rock under a grotto's floor too.
			if lay.grotto[j] > 0:
				cap = mini(cap, lay.grotto[j] - 5)
			mid = sea - HALL_MID + n_mid.get_noise_2d(x, z) * HALL_WANDER
		var m := mid - tier * TIER_GAP
		var kind := cave_kind(x, z, tier)
		var rec: Dictionary = Biomes.of(kind)
		var walls := _cave_mat(rec, "cave_walls")
		if walls >= 0:
			var reach := half + CAVE_WALL if half > 0.0 else CAVE_WALL * minf(near, 1.0)
			for yc in range(maxi(1, roundi(m - reach)), mini(cap + 2, roundi(m + reach)) + 1):
				if cells[yc * layer + col] == Mat.STONE:
					cells[yc * layer + col] = walls
		if half <= 0.0:
			continue
		var lo := roundi(m - half * HALL_DIP)
		var hi := roundi(m + half)
		hi = mini(hi, cap)
		lo = maxi(lo, 1)
		if hi - lo < 2:
			continue
		var natural_floor := true
		if way >= 0 and hi >= way and lo <= way:
			lo = way + 1
			natural_floor = false
		elif lay.pile[j] > lo and hi >= lay.pile[j] - 1:
			lo = lay.pile[j]
			natural_floor = false
		for yc in range(lo, hi + 1):
			cells[yc * layer + col] = Mat.AIR
			bits |= 1 << yc
		if not rec.is_empty():
			bits = _cave_kind_cells(cells, col, x, z, rec, m, half, lo, hi, natural_floor, bits)
	# A gallery into a mountain's side (see _tunnels), five cells tall.
	var adit_y: int = lay.adit[j]
	if adit_y > 0 and lay.flags[j] & GALLERY:
		for yc in range(adit_y, mini(adit_y + ADIT + 1, height + 1)):
			cells[yc * layer + col] = Mat.AIR
			bits |= 1 << yc
	return bits


## The kind of cave (a Biomes index, Biomes.NONE for none) of tier `tier` (0 upper,
## 1 lower) at column x, z: the region it lies in, see CAVE_REGION.
func cave_kind(x: int, z: int, tier: int) -> int:
	if Biomes.CAVES[tier].is_empty():
		return Biomes.NONE
	var wob := n_mid.get_noise_2d(z * 0.5 + 311.0, x * 0.5) * CAVE_WOBBLE
	var rx := floori((x + wob) / CAVE_REGION)
	var rz := floori((z - wob) / CAVE_REGION)
	var region := Vector3i(rx, rz, tier)
	if not _cave_kinds.has(region):
		if _cave_kinds.size() > 4096:
			_cave_kinds.clear()
		var kind := Biomes.cave(tier, _chance(rx, rz, 41 + tier))
		if Biomes.CAVES_INSTEAD.has(kind):
			var land: int = lay_out(int((rx + 0.5) * CAVE_REGION), int((rz + 0.5) * CAVE_REGION), 1, 1).biome[0]
			kind = Biomes.cave_instead(kind, land, _chance(rx, rz, 47 + tier))
		_cave_kinds[region] = kind
	return _cave_kinds[region]


## cave_kind's memory: region (x, z, tier) -> its kind. Each generator's own (a twin keeps its own).
var _cave_kinds := {}


## The kind of cave (cave_kind) of the tier of halls whose height holds level `y` at column
## x, z (a hall reaches HALL_DIP of its half under the tier's middle and HALL_RISE over it,
## see _halls), Biomes.NONE when neither does: what a player standing there is in.
func cave_kind_at(x: int, y: int, z: int) -> int:
	if settings.cave_shape < 1:
		return Biomes.NONE
	var mid := sea - HALL_MID + n_mid.get_noise_2d(x, z) * HALL_WANDER
	for tier in 2:
		var m := mid - tier * TIER_GAP
		if y >= m - 3.0 and y <= m + HALL_RISE + 4.0:
			return cave_kind(x, z, tier)
	return Biomes.NONE


## The material of cave kind `rec`'s field `field`, -1 for none (or one not loaded).
static func _cave_mat(rec: Dictionary, field: String) -> int:
	var id: String = rec.get(field, "")
	return Mat.index(id) if id != "" else -1


## What cave kind `rec` makes of a hall cut from `lo` to `hi` in column `col` (x, z) round
## the tier's middle `m`, the lens `half` tall: its floor (when the floor is the rock's
## own, not a descent's), a pool where it dips deepest, water up to the flood's level
## (in _hall_water), a block of crystal on the floor (never under the ceiling: user 2026-12-20). Gives the
## column's air bits less what it filled.
func _cave_kind_cells(cells: PackedByteArray, col: int, x: int, z: int, rec: Dictionary, m: float, half: float,
		lo: int, hi: int, natural_floor: bool, bits: int) -> int:
	var layer := WorldData.LAYER
	if natural_floor and lo >= 2:
		var pool := _cave_mat(rec, "pools")
		var floor := _cave_mat(rec, "cave_floor")
		if pool >= 0 and half / HALL_MOST > rec.pools_from:
			cells[(lo - 1) * layer + col] = pool
		elif floor >= 0:
			cells[(lo - 1) * layer + col] = floor
	if rec.flood > 0.0:
		var level := mini(roundi(m - 1.0 + rec.flood * 4.0), hi - FLOOD_HEADROOM)
		for yc in range(lo, level + 1):
			cells[yc * layer + col] = Mat.WATER
			bits &= ~(1 << yc)
			_hall_water |= 1 << yc
	var crystal := _cave_mat(rec, "crystals")
	if crystal >= 0 and hi - lo >= 4 and _chance(x, z, 43) < rec.crystal_chance:
		if cells[lo * layer + col] == Mat.AIR:
			cells[lo * layer + col] = crystal
			bits &= ~(1 << lo)
	return bits


## The air of a grotto or a sinkhole whose floor in this column is `floor_y`, up to its vault
## `top`, or up to the sky where less than GROTTO_ROOF cells of ground would be left over it.
func _grotto_air(cells: PackedByteArray, col: int, height: int, floor_y: int, top: int) -> int:
	var bits := 0
	var roof := top if height - top >= GROTTO_ROOF else height
	for yc in range(floor_y + 1, mini(roof, height) + 1):
		cells[yc * WorldData.LAYER + col] = Mat.AIR
		bits |= 1 << yc
	return bits


## The air of a descent whose floor in this column is `way` (see _cut_descents): DESCENT_HEAD
## cells over it, up to the sky where little ground would be left over them.
func _descent_air(cells: PackedByteArray, col: int, height: int, way: int) -> int:
	var bits := 0
	if way >= 0 and way < height:
		var roof := way + DESCENT_HEAD
		if height - roof <= 2:
			roof = height
		for yc in range(way + 1, mini(roof, height) + 1):
			cells[yc * WorldData.LAYER + col] = Mat.AIR
			bits |= 1 << yc
	return bits


# --- Trees -----------------------------------------------------------------------


## The lattice columns of the chunk (x and z odd) that get a tree: a hash of the
## column against the chance of its biome, on grass above water, not beside another
## candidate to the west or north (trunks side by side would merge into a wall); then the
## pieces of wood lying in it (see _pieces), with their kind as a fifth field. A few of the trees are great
## (_greats), and saplings stand among them (_undergrowth): their fifth field too.
func _tree_candidates(_key: Vector2i, lay: Dictionary) -> Array:
	var out := []
	var x0: int = lay.x0
	var z0: int = lay.z0
	for lz in range(MARGIN, MARGIN + CHUNK):
		if (z0 + lz) & 1 == 0:
			continue
		for lx in range(MARGIN, MARGIN + CHUNK):
			if (x0 + lx) & 1 == 0:
				continue
			var species := _tree_at(lay, lx, lz)
			if species < 0 or _tree_at(lay, lx - 2, lz) >= 0 or _tree_at(lay, lx, lz - 2) >= 0:
				continue
			if _crowded(x0 + lx, z0 + lz, _tree_chance(lay, lz * WINDOW + lx)):
				continue
			out.append([x0 + lx, z0 + lz, species, lay.heights[lz * WINDOW + lx]])
	out = _greats(out, x0 + MARGIN, z0 + MARGIN)
	var saplings := _undergrowth(out, lay)
	out.append_array(_pieces(lay))
	out.append_array(saplings)
	return out


## The places (lattice columns) round a tree that crowd it, the nearest first; the four beside it hold none that could.
const CROWD := [Vector2i(-2, -2), Vector2i(2, 2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(-4, 0), Vector2i(4, 0),
	Vector2i(0, -4), Vector2i(0, 4), Vector2i(-4, -2), Vector2i(4, 2), Vector2i(-4, 2), Vector2i(4, -2),
	Vector2i(-2, -4), Vector2i(2, 4), Vector2i(2, -4), Vector2i(-2, 4), Vector2i(-4, -4), Vector2i(4, 4),
	Vector2i(4, -4), Vector2i(-4, 4)]
## How many trees on average stand in the places looked at round one: of two that near the later by its roll goes, which
## leaves a wood a quarter of its trees thinner (the user's pick 2027-01-02), the closest pairs parted.
const CROWD_TREES := 0.53


## Whether a tree at column x, z where one grows with chance `chance` is left out, standing too near another that stays
## (decision 455: crowns grew through one another). Found from the columns' rolls alone, so it comes out the same from
## any chunk; where few trees grow the places run out first, and hardly any goes.
func _crowded(x: int, z: int, chance: float) -> bool:
	# A place holds a tree if it rolled one and the two before it (west, north) did not.
	var held := chance * (1.0 - chance) * (1.0 - chance)
	if held <= 0.0:
		return false
	var mine := _chance(x, z, 96)
	var left := CROWD_TREES / held
	for c: Vector2i in CROWD:
		if left <= 0.0:
			break
		var at := Vector2i(x, z) + c
		if _chance(at.x, at.y, 1) < chance and _chance(at.x, at.y, 96) < mine \
				and _chance(at.x - 2, at.y, 1) >= chance and _chance(at.x, at.y - 2, 1) >= chance \
				and (left >= 1.0 or _chance(mini(x, at.x) * 2 + 1, mini(z, at.y) * 2 + absi(x - at.x), 97) < left):
			return true
		left -= 1.0
	return false


## The fifth field of a great tree (Growth.GREAT) and, a sapling's stage added, of undergrowth, past the pieces' kinds.
const GREAT_KIND := 16
const UNDERGROWTH := 32
## The share of the trees that are great, and how near (columns) no other tree stands by one.
const GREAT_CHANCE := 0.04
const GREAT_ROOM := 4
## The share of the trees with a sapling of their kind near (where it finds room), this far off (columns), and the shares of its stages
## (Plants.stage, from the sprout up).
const UNDER_CHANCE := 0.4
## The ways round its tree tried for it.
const UNDER_TRIES := 4
const UNDER_NEAR := Vector2i(3, 6)
const UNDER_STAGES := [0.15, 0.25, 0.3, 0.3]


## The trees `trees` (_tree_candidates) of the chunk whose corner is x0, z0 with a few made great, each off the chunk's
## edges by GREAT_ROOM, the trees nearer it gone.
func _greats(trees: Array, x0: int, z0: int) -> Array:
	var inner := Rect2i(x0 + GREAT_ROOM, z0 + GREAT_ROOM, CHUNK - 2 * GREAT_ROOM, CHUNK - 2 * GREAT_ROOM)
	var great: Array[Vector2i] = []
	for t: Array in trees:
		var at := Vector2i(t[0], t[1])
		if inner.has_point(at) and _chance(at.x, at.y, 91) < GREAT_CHANCE * INNER_SHARE and Growth.has_great(t[2]) \
				and not great.any(func(g: Vector2i) -> bool: return maxi(absi(g.x - at.x), absi(g.y - at.y)) <= 2 * GREAT_ROOM):
			great.append(at)
			t.append(GREAT_KIND)
	if great.is_empty():
		return trees
	return trees.filter(func(t: Array) -> bool:
		return t.size() > 4 or not great.any(func(g: Vector2i) -> bool: return maxi(absi(g.x - t[0]), absi(g.y - t[1])) <= GREAT_ROOM))


## The great trees stand only off the chunks' edges: how much oftener they come there.
const INNER_SHARE := float(CHUNK * CHUNK) / ((CHUNK - 2 * GREAT_ROOM) * (CHUNK - 2 * GREAT_ROOM))


## The saplings standing in the chunk's woods: one near some of its `trees`, of their kind, on ground a tree would take,
## beside no trunk or other sapling and off the pieces of wood. [x, z, species, ground height, UNDERGROWTH + stage] each.
func _undergrowth(trees: Array, lay: Dictionary) -> Array:
	var out := []
	var cx: int = lay.x0 + MARGIN
	var cz: int = lay.z0 + MARGIN
	for t: Array in trees:
		if _chance(t[0], t[1], 92) >= UNDER_CHANCE or _sapling_of(t[2]) == "":
			continue
		var x := 0
		var z := 0
		var j := -1
		for i in UNDER_TRIES:
			var way := Vector2.from_angle((_chance(t[0], t[1], 93) + float(i) / UNDER_TRIES) * TAU) \
				* lerpf(UNDER_NEAR.x, UNDER_NEAR.y, _chance(t[0], t[1], 94))
			x = (t[0] + roundi(way.x)) | 1
			z = (t[1] + roundi(way.y)) | 1
			if x < cx or z < cz or x >= cx + CHUNK or z >= cz + CHUNK or _beside(trees, x, z) or _beside(out, x, z):
				continue
			var at: int = (z - lay.z0) * WINDOW + x - lay.x0
			if _ground_takes(lay, at) and not spring_near(x, z) and not _piece_blocks(x, z, lay.biome[at]):
				j = at
				break
		if j < 0:
			continue
		var roll := _chance(t[0], t[1], 95)
		var stage := 0
		while stage < UNDER_STAGES.size() - 1 and roll >= float(UNDER_STAGES[stage]):
			roll -= float(UNDER_STAGES[stage])
			stage += 1
		out.append([x, z, t[2], lay.heights[j], UNDERGROWTH + stage])
	return out


## Whether one of `list` ([x, z, …] each) stands at column x, z or within 2 of it.
static func _beside(list: Array, x: int, z: int) -> bool:
	for o: Array in list:
		if absi(o[0] - x) <= 2 and absi(o[1] - z) <= 2:
			return true
	return false


## The sapling of each species asked of (Growth.sapling_of).
var _saplings := {}


func _sapling_of(species: int) -> String:
	if not _saplings.has(species):
		var s: Dictionary = Trees.SPECIES[species]
		_saplings[species] = "" if s.get("dead", false) else Growth.sapling_of(s.id)
	return _saplings[species]


## Stands a sapling of `species` at `stage` on ground cell x, y, z: undergrowth, which waits in the shade
## (Growth.UNDERGROWTH).
func _sprout(x: int, y: int, z: int, species: int, stage: int) -> void:
	var id := _sapling_of(species)
	if id == "" or world.field_at(Vector3i(x, y, z)) != null:
		return
	world.set_field(Vector3i(x, y, z), Growth.undergrowth(id, stage, species))


## The pieces of wood lying in the woods of the chunk (Growth.place_piece): one place in
## each Growth.PIECE_BLOCK square of cells (_piece_site) may have one, by its biome's
## `pieces` chances (_piece_kind), on ground a tree would take there (_ground_takes), of a
## species of the biome drawn with it; a log or a fallen trunk only where the ground it
## lies on is level (as far as the layout reaches), the trees kept off the way it lies
## (_piece_blocks). [x, z, species, ground height, kind] each.
func _pieces(lay: Dictionary) -> Array:
	var out := []
	var cx: int = lay.x0 + MARGIN
	var cz: int = lay.z0 + MARGIN
	var bk := Growth.PIECE_BLOCK
	for bz in range(floori(float(cz) / bk), floori(float(cz + CHUNK - 1) / bk) + 1):
		for bx in range(floori(float(cx) / bk), floori(float(cx + CHUNK - 1) / bk) + 1):
			var site := _piece_site(bx, bz)
			if site.x < cx or site.y < cz or site.x >= cx + CHUNK or site.y >= cz + CHUNK:
				continue
			var lx: int = site.x - lay.x0
			var lz: int = site.y - lay.z0
			var j := lz * WINDOW + lx
			var b: int = lay.biome[j]
			var kind := _piece_kind(site, b)
			if kind < 0 or not _ground_takes(lay, j):
				continue
			var species := Biomes.tree(b, _chance(site.x, site.y, 6))
			if species < 0 or not Trees.SPECIES[species].pictures.get("pieces", {}).has(TreeLooks.PIECES[kind]):
				continue
			var h: int = lay.heights[j]
			if kind != Growth.PIECE_BROKEN and not _level_way(lay, site, kind, h):
				continue
			out.append([site.x, site.y, species, h, kind])
	return out


## The place of the piece of wood of square bx, bz (Growth.PIECE_BLOCK): a lattice column
## in it by its hash.
func _piece_site(bx: int, bz: int) -> Vector2i:
	var h := _hash(bx, bz, 41)
	var n := Growth.PIECE_BLOCK / 2
	return Vector2i(bx * Growth.PIECE_BLOCK + 1 + 2 * (h % n), bz * Growth.PIECE_BLOCK + 1 + 2 * ((h / n) % n))


## The kind of piece of wood (Growth.PIECE_*) place `site` has under the chances of biome
## `b` (its `pieces`), -1 for none.
func _piece_kind(site: Vector2i, b: int) -> int:
	var chances: Array = Biomes.of(b).get("pieces", [])
	var roll := _chance(site.x, site.y, 43)
	for k in chances.size():
		roll -= float(chances[k])
		if roll < 0.0:
			return k
	return -1


## Whether column `j` of the layout is cut open to the sky by a grotto (see _grotto_air).
static func _open_grotto(lay: Dictionary, j: int) -> bool:
	return lay.grotto[j] > 0 and lay.heights[j] - lay.vault[j] < GROTTO_ROOF


## Whether a tree at column `j` of the layout would find its ground (see _tree_at).
func _ground_takes(lay: Dictionary, j: int) -> bool:
	var tops: PackedByteArray = lay.tops
	var b: int = lay.biome[j]
	return (tops[j] == Mat.GRASS or tops[j] in Biomes.tree_grounds(b, grounds)) and lay.water[j] < 0 \
			and lay.flags[j] & (SHEER_TOP | ENTRANCE) == 0 and lay.heights[j] < size_y - 8 and lay.descent[j] <= 0 \
			and not _open_grotto(lay, j)


## Whether the ground a log or a fallen trunk of `kind` at `site` lies on is all at
## height `h` and dry, as far as the layout reaches.
func _level_way(lay: Dictionary, site: Vector2i, kind: int, h: int) -> bool:
	var dir := Growth.piece_dir(site)
	var reach := _piece_reach(kind)
	var s := -1.0
	while s <= reach:
		for side in [-1.0, 0.0, 1.0]:
			var c: Vector2 = Vector2(site) + Vector2(0.5, 0.5) + dir * s + Vector2(-dir.y, dir.x) * float(side)
			var lx := floori(c.x) - int(lay.x0)
			var lz := floori(c.y) - int(lay.z0)
			if lx < 0 or lz < 0 or lx >= WINDOW or lz >= WINDOW:
				continue
			var j := lz * WINDOW + lx
			if lay.heights[j] != h or lay.water[j] >= 0:
				return false
		s += 1.0
	return true


## Reaches of the pieces (Growth.piece_reach) by kind, worked out once.
var _reaches: Array = []


func _piece_reach(kind: int) -> float:
	if _reaches.is_empty():
		for k in TreeLooks.PIECES.size():
			_reaches.append(Growth.piece_reach(k))
	return _reaches[kind]


## Whether a tree in column x, z (biome `b`) is kept off by a piece of wood: one at its
## place, or a log or a fallen trunk lying across it (within PIECE_ROOM cells of the way
## it lies), by the chances of `b` (the biome round a tree is taken for the places near).
func _piece_blocks(x: int, z: int, b: int) -> bool:
	var chances: Array = Biomes.of(b).get("pieces", [])
	if chances.is_empty() or float(chances[0]) + float(chances[1]) + float(chances[2]) <= 0.0:
		return false
	var bk := Growth.PIECE_BLOCK
	var far := ceili(maxf(_piece_reach(Growth.PIECE_LOG), _piece_reach(Growth.PIECE_FALLEN)) + PIECE_ROOM)
	var c := Vector2(x, z)
	for bz in range(floori(float(z - far) / bk), floori(float(z + far) / bk) + 1):
		for bx in range(floori(float(x - far) / bk), floori(float(x + far) / bk) + 1):
			var site := _piece_site(bx, bz)
			var kind := _piece_kind(site, b)
			if kind < 0:
				continue
			if site == Vector2i(x, z):
				return true
			if kind == Growth.PIECE_BROKEN:
				continue
			var dir := Growth.piece_dir(site)
			var d := c - Vector2(site)
			var along := d.dot(dir)
			if along >= -PIECE_ROOM and along <= _piece_reach(kind) + PIECE_ROOM and absf(d.cross(dir)) <= PIECE_ROOM:
				return true
	return false


## How near (cells) the way a log or a fallen trunk lies no tree grows.
const PIECE_ROOM := 2.0


## The chance of a tree at column `j` of the layout (see _tree_at).
func _tree_chance(lay: Dictionary, j: int) -> float:
	var b: int = lay.biome[j]
	var chance := Biomes.tree_chance(b)
	var forest: PackedByteArray = lay.grids[8]
	if forest[j] > _byte(0.3):
		chance = maxf(chance, Biomes.groves(b))
	return maxf(chance, WOODS_CHANCE) if lay.flags[j] & WOODS != 0 else chance


## Species of the tree a lattice column wants, -1 for none: its biome's chance (more in
## the biome's groves where the forest noise is high, and on the wooded slopes of a
## mountain at least WOODS_CHANCE) and one of its biome's species by their shares; the
## wooded slopes of a biome without trees take any loaded species.
func _tree_at(lay: Dictionary, lx: int, lz: int) -> int:
	var j := lz * WINDOW + lx
	var x: int = lay.x0 + lx
	var z: int = lay.z0 + lz
	var tops: PackedByteArray = lay.tops
	var water: PackedInt32Array = lay.water
	var flags: PackedByteArray = lay.flags
	var b: int = lay.biome[j]
	if (tops[j] != Mat.GRASS and not tops[j] in Biomes.tree_grounds(b, grounds)) or water[j] >= 0 or flags[j] & (SHEER_TOP | ENTRANCE) or lay.heights[j] >= size_y - 8 \
			or lay.descent[j] > 0 or _open_grotto(lay, j) or spring_near(x, z):
		return -1
	var woods := flags[j] & WOODS != 0
	if _chance(x, z, 1) >= _tree_chance(lay, j):
		return -1
	var species := Biomes.tree(b, _chance(x, z, 6))
	if species < 0 and woods and Biomes.of(b).get("tree_shares", []).is_empty():
		species = Trees.any(_chance(x, z, 2))
	if species >= 0 and _piece_blocks(x, z, b):
		return -1
	return species


## Grows one candidate tree of the job: [x, z, species, ground height]; its crown is
## filled by the next steps. A fifth field lays a piece of wood of that kind instead
## (Growth.place_piece, see _pieces), or grows a great tree (GREAT_KIND) or a sapling (UNDERGROWTH, _sprout). Chunks already SHAPED take nothing (see
## WorldData.Chunk.final). `again` grows only the crown of a tree grown before, into the job's
## chunk made since (a chunk from the save: into those around it), unless the player cut its
## trunk; a piece of wood lies in its own column alone.
func _plant(job: Job, t: Array, again := false) -> void:
	var x: int = t[0]
	var z: int = t[1]
	var species: int = t[2]
	var hh: int = t[3]
	if again:
		if (t.size() == 4 or t[4] == GREAT_KIND) and world.trees.has(Vector2i(x, z)):
			var into := Rect2i(job.key * CHUNK, Vector2i(CHUNK, CHUNK))
			job.crown = Growth.crown_into(world, x, hh + 1, z, species, into if job.restore.is_empty() else into.grow(CHUNK))
			job.crown_at = 0
		return
	var base := world.get_cell(x, hh + 1, z)
	if base != Mat.AIR and base != Mat.LEAVES:
		return
	if t.size() > 4 and t[4] >= UNDERGROWTH:
		_sprout(x, hh, z, species, t[4] - UNDERGROWTH)
		return
	if t.size() > 4 and t[4] != GREAT_KIND:
		Growth.place_piece(world, x, hh + 1, z, species, t[4])
		return
	var room := size_y - 1 - hh
	var scale := Growth.GREAT if t.size() > 4 and Growth.open_height(species, Growth.GREAT) <= room else Growth.fit(species, room, true)
	if scale > 0.0:
		job.crown = Growth.grow(world, x, hh + 1, z, species, scale)
		job.crown_at = 0


## The trees of the planted neighbours of a chunk made now that may reach into it.
func _regrown(key: Vector2i) -> Array:
	var out := []
	var x0 := key.x * CHUNK - TREE_REACH
	var z0 := key.y * CHUNK - TREE_REACH
	var x1 := (key.x + 1) * CHUNK + TREE_REACH
	var z1 := (key.y + 1) * CHUNK + TREE_REACH
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for t: Array in planted.get(Vector2i(key.x + dx, key.y + dz), []):
				if t[0] >= x0 and t[0] < x1 and t[1] >= z0 and t[1] < z1:
					out.append(t)
	return out


## The shape stage works on bands of rows: the slopes of every band first, then the
## corners, which look at the slopes beside them.
const SHAPE_BANDS := 10


# --- Shapes and bushes -----------------------------------------------------------


## Slopes or corners of one band of rows of the chunk and two columns around it, so
## the chunk's mesh can read its neighbours' shapes.
func _shape_step(key: Vector2i, row: int) -> void:
	var x0 := key.x * CHUNK - 2
	var x1 := key.x * CHUNK + CHUNK + 2
	var z0 := key.y * CHUNK - 2
	var band := (CHUNK + 4) / SHAPE_BANDS
	var za := z0 + (row % SHAPE_BANDS) * band
	if row < SHAPE_BANDS:
		world.update_slopes(x0, za, x1, za + band)
	else:
		world.update_corners(x0, za, x1, za + band)


## A chunk made again after it was dropped (see forget) lost the shapes its shaped
## neighbours wrote along its edges, which their meshes read: works them out again on
## the strips of the chunk inside those neighbours' shape windows. A chunk made for the
## first time has no shaped neighbour yet (shaping needs the chunks around planted).
func _reshape_edges(key: Vector2i) -> void:
	var x0 := key.x * CHUNK
	var z0 := key.y * CHUNK
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dz != 0) and stage_of(key + Vector2i(dx, dz)) == SHAPED:
				var xa := x0 + (CHUNK - 2 if dx > 0 else 0)
				var za := z0 + (CHUNK - 2 if dz > 0 else 0)
				var xb := x0 + (2 if dx < 0 else CHUNK)
				var zb := z0 + (2 if dz < 0 else CHUNK)
				world.update_slopes(xa, za, xb, zb)
				world.update_corners(xa, za, xb, zb)


## Bushes of the chunk by biome: a hash of each cell against the biome's sparsity, on
## level grass in the open with no drop beside (Growth.bush_level); which bush, the biome says by its shares (Biomes.bush).
func _bushes(_key: Vector2i, lay: Dictionary) -> void:
	var biome: PackedByteArray = lay.biome
	var x0: int = lay.x0
	var z0: int = lay.z0
	for lz in range(MARGIN, MARGIN + CHUNK):
		for lx in range(MARGIN, MARGIN + CHUNK):
			var j := lz * WINDOW + lx
			var sparsity := Biomes.sparsity(biome[j])
			if sparsity == 0:
				continue
			var x := x0 + lx
			var z := z0 + lz
			if _hash(x, z, 4) % sparsity != 0 or spring_near(x, z):
				continue
			var y: int = world.surface_y(x, z)
			if not Growth.bush_fits(world, x, y, z) or not Growth.bush_level(world, x, y, z):
				continue
			var type := Biomes.bush(biome[j], _chance(x, z, 5))
			if type >= 0:
				Growth.place_bush(world, x, y, z, type)


# --- Spawn -----------------------------------------------------------------------


## A dry open spot of a biome that allows it (a meadow) near the origin, on the lowland
## near water: where the player starts. Columns are tried on a spiral 16 cells apart; any dry land does when no
## meadow turns up.
func _pick_spawn() -> Vector3i:
	_seek_start()
	seek_spawn(-1)
	return spawn_guess


func _seek_start() -> void:
	seeking = true
	spawn_known = false
	start_missed = false
	start_look = null
	_finder = null
	_sieve = null
	_seek = Vector3i.ZERO
	_seek_land = false
	_seek_parts.clear()
	_seek_key = _spawn_key(settings.start)
	spawn_guess = Vector3i(0, size_y - 1, 0)


## Goes on looking for the spawn for `budget_us` microseconds (-1: till it is found):
## columns 16 cells apart in rings round the middle of the world, out to SPAWN_RINGS, the
## first of a biome a player may start in (any, when no climate biome is loaded), a few
## levels above the sea, out of woods, rivers and rough land; else the first land met.
## A world of the setting `start` starts in the biome chosen (StartFinder), and only when it has no
## place fit for a start as above (`start_missed`).
## True once it is done (spawn_guess is then the spawn, `seeking` false).
func seek_spawn(budget_us: int) -> bool:
	if not seeking:
		return true
	if settings.start != 0 and not start_missed and _found_spawns.get(_seek_key) == []:
		_miss_start()
	# Found already since the game started (the map of «New world», this world before)?
	var known: Array = _found_spawns.get(_seek_key, [])
	if not known.is_empty():
		start_look = known[1]
		_seek_done(known[0])
		return true
	if settings.start != 0 and not start_missed:
		_seek_in_biome(budget_us)
		if not start_missed or budget_us >= 0:
			return not seeking
		# (Looked for to the end: the usual start may be known.)
		return seek_spawn(budget_us)
	var t0 := Time.get_ticks_usec()
	var forest_t := _byte(0.3)
	var any_biome := Biomes.CLIMATE.is_empty()
	if _sieve == null and not any_biome:
		_sieve = StartSieve.new(self, Biomes.spawn_ok, SPAWN_HIGH)
	while _seek.x < SPAWN_RINGS:
		var x := _seek.z * 16
		var z := _seek.y * 16
		var lay := _seek_column(x, z)
		var j: int = lay.at
		if lay.has("none"):
			# No meadow in the part: along the ring's top and bottom it is passed over at once.
			_seek.z += lay.w - 1 - j if lay.w > 1 else 0
			_seek_next()
		else:
			_seek_next()
			var h: int = lay.heights[j]
			if lay.water[j] < 0 and not lay.flags[j] & SHEER_TOP:
				if not _seek_land:
					_seek_land = true
					spawn_guess = Vector3i(x, h + 1, z)
				var grids: Array = lay.grids
				var forest: PackedByteArray = grids[8]
				if (any_biome or Biomes.spawn_ok(lay.biome[j])) and h >= sea + 3 and h <= sea + SPAWN_HIGH and forest[j] <= forest_t \
						and lay.river[j] > 12.0 and _calm_around(x, z):
					_seek_done(Vector3i(x, h + 1, z))
					return true
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			return false
	_seek_done(spawn_guess)
	return true


## Goes on looking for a start in the biome of the setting `start`, till it is found (the spawn is
## there) or there is none (`start_missed`).
func _seek_in_biome(budget_us: int) -> void:
	if _finder == null:
		var b := Biomes.start_of(settings.start)
		if b < 0:
			_miss_start()
			return
		_finder = StartFinder.new(b)
	if not _finder.step(self, budget_us):
		return
	if _finder.found:
		start_look = _finder.look
		_seek_done(_finder.at)
	else:
		_miss_start()
	_finder = null


## The biome chosen has no place fit for a start: the usual one is looked for.
func _miss_start() -> void:
	start_missed = true
	_found_spawns[_seek_key] = []
	_seek_key = _spawn_key(0)


func _seek_done(at: Vector3i) -> void:
	_know_spawn(at)
	_found_spawns[_seek_key] = [at, start_look]


func _know_spawn(at: Vector3i) -> void:
	spawn_guess = at
	spawn_known = true
	seeking = false
	_seek_parts.clear()


## Goes on reading what lies near the spawn found for `budget_us` microseconds (-1: to the end); true
## once it is known (`start_look`, the finder's own for a start in a chosen biome).
func look_round(budget_us: int) -> bool:
	if start_look == null:
		start_look = StartLook.new(Vector2i(spawn_guess.x, spawn_guess.z))
	var t0 := Time.get_ticks_usec()
	while not start_look.step(self):
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			return false
	_found_spawns[_seek_key] = [spawn_guess, start_look]
	return true


## The start as world.json keeps it (Session.to_saved): the cell spawn_guess, [] while it is not known.
func start_to_saved() -> Array:
	return [spawn_guess.x, spawn_guess.y, spawn_guess.z] if spawn_known else []


## Takes the start world.json `meta` keeps, so that new numbers of the biomes or of the search (an update of
## the game or of a mod) never move the start of a world made before: newcomers come to the same place. False
## when it keeps none (a new world, or one saved before 2026-12-22): then it is looked for.
func take_start(meta: Dictionary) -> bool:
	var at: Variant = meta.get("spawn")
	if not at is Array or at.size() != 3 or not at.all(func(v: Variant) -> bool: return v is int or v is float):
		return false
	_know_spawn(Vector3i(int(at[0]), clampi(int(at[1]), 0, size_y - 1), int(at[2])))
	return true


## What the spawn of this world, its setting `start` being `start`, depends on: the generator, the seed, the
## settings, the terrain's and the start's numbers and the biomes in use (those of the bundles the map of
## «New world» shows, see Biomes.use).
func _spawn_key(start: int) -> String:
	var of := settings.duplicate()
	of.start = start
	return "%s %d %s %d %d %d" % [get_script().resource_path, world_seed, of, hash(Terrain.TERRAIN), hash(StartFinder.Starts.START),
		hash(Biomes.tables())]


## The layout of column x, z of the rings (a window, its `at` the column's index in it):
## laid out with the columns after it on its side of the ring (along the ring's top or
## bottom row, or down its west or east end), SEEK_PART at most, by lay_out_apart, the
## same as a window of the column alone at a third of the time (2026-12-10). A part whose climate
## has no biome a player may start in is not laid out (`none`: nearly every one on the way to a
## meadow, StartSieve), once the first land is met.
func _seek_column(x: int, z: int) -> Dictionary:
	for part: Dictionary in _seek_parts:
		var x0: int = part.x0
		var z0: int = part.z0
		if x >= x0 and z >= z0 and (x - x0) / 16 < part.w and (z - z0) / 16 < part.h:
			part.at = (z - z0) / 16 * part.w + (x - x0) / 16
			return part
	var a := maxi(absi(x), absi(z))
	var w := mini(SEEK_PART, (a - x) / 16 + 1) if absi(z) == a else 1
	var h := 1 if absi(z) == a else mini(SEEK_PART, (a - 16 - z) / 16 + 1)
	var lay := {"x0": x, "z0": z, "w": w, "h": h, "none": true}
	if not _seek_land or _sieve == null or _sieve.may(self, x, z, w, h, 16):
		lay = lay_out_apart(x, z, w, h, 16)
	if _seek_parts.size() >= 3:
		_seek_parts.pop_front()
	_seek_parts.append(lay)
	lay.at = 0
	return lay


## The next column of the rings (see seek_spawn), _seek being (ring, row, column) in
## columns from the middle: along the row on the ring's top and bottom, its two ends
## on the rows between.
func _seek_next() -> void:
	var r := _seek.x
	var dz := _seek.y
	var dx := _seek.z
	if absi(dz) != r and dx == -r:
		dx = r
	else:
		dx += 1
	if dx > r:
		dz += 1
		dx = -r
		if dz > r:
			r += 1
			dz = -r
			dx = -r
	_seek = Vector3i(r, dz, dx)


## With relief 1, whether the land within SPAWN_CALM cells of column x, z has no
## mountains, mesas, gorges or tors: a new player starts on gentle ground, and the
## chunks built first round them are the lighter ones to make and draw. Older worlds
## keep their spawn (always true).
func _calm_around(x: int, z: int) -> bool:
	if settings.relief < 1:
		return true
	var n := SPAWN_CALM * 2 / 16 + 1
	var lay := lay_out(x - SPAWN_CALM, z - SPAWN_CALM, n, n, 16)
	for j in lay.kind.size():
		if lay.kind[j] == MOUNTAIN or lay.kind[j] == HIGHLAND or lay.cut[j] != 0:
			return false
	return true


## Nearest dry grass cell to `around` on level ground (the chunks there must be
## SHAPED), or the guess itself. With `any_ground` (a world of the setting `start`: a desert or a
## beach has no grass) the nearest on natural ground of whatever kind in the guess's own biome, down to
## a level over the sea.
static func find_spawn(w: WorldData, around: Vector3i, any_ground := false) -> Vector3i:
	var low := w.sea_level + (1 if any_ground else 2)
	var biome := w.biome_at(around.x, around.z)
	for r in range(0, 24):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := around.x + dx
				var z := around.z + dz
				var y := w.surface_y(x, z)
				if y > low and y < w.size_y - 4 \
						and (w.wild_top(x, z) == y - 1 and w.biome_at(x, z) == biome if any_ground
							else w.get_cell(x, y - 1, z) == Mat.GRASS) \
						and w.get_cell(x, y, z) == Mat.AIR and w.get_cell(x, y + 1, z) == Mat.AIR \
						and w.slope_mask(x, y - 1, z) == WorldData.FULL:
					return Vector3i(x, y, z)
	return Vector3i(around.x, w.size_y - 1, around.z)


## The biome of column x, z (an index of Biomes): as its chunk keeps it when the chunk is
## made, else laid out for the column alone (the same: the layout of a column does not
## depend on its window; generation_test checks it).
func biome_of(x: int, z: int) -> int:
	var b: int = world.biome_at(x, z) if world != null else WorldData.NO_BIOME
	return b if b != WorldData.NO_BIOME else lay_out(x, z, 1, 1).biome[0]
