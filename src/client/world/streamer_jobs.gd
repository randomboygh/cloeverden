extends "res://src/client/world/streamer_nodes.gd"
## The chunk streamer's jobs (see chunk_streamer.gd): building chunks a column at a time
## within the frame's budgets (run_jobs), the job set aside while an edit is rebuilt
## (stash), the chunks near the player kept for patching (kept), and unloading.

const Journal := preload("res://src/shared/log/journal.gd")
const StreamSlack := preload("res://src/client/world/stream_slack.gd")
const ChunkWorkers := preload("res://src/client/world/chunk_workers.gd")

## The benchmark's far chunks lie beyond this many round the player's (built_far, unbuild_far).
const URGENT_CHUNKS := Session.NEAR
## How much of a frame may go to remeshing edited chunks and to
## generating and building the far chunks of the map, in microseconds; a chunk is
## built a column of cells at a time (ChunkMesher.step, Foliage.step, WorldGen.step),
## so what does not fit waits for the next frame. The session's generation (before the
## frame, see gen_budgets) comes out of the same budget: run_jobs takes what it spent.
const EDIT_BUDGET_US := 9000
## Microseconds a frame for building the near chunks behind the main menu (load_steps):
## the menu keeps moving while the world is made, a little slower than at once. Where
## the menu alone takes longer a frame (a slow screen), loading gets as long as it took,
## up to LOAD_MAX_US, so the world is still built in about twice the time at most. Up to
## 2026-11-15 that was 100 ms: where the loading screen took a second a frame (software GL
## on a slow CI runner, 1.1-1.2 s), 24 s of building took 300 s and the phone smoke test
## failed again and again.
const LOAD_BUDGET_US := 14000
const LOAD_MAX_US := 1000000
## In the browser one thread makes the world and the menu's frames: there the loading gets LOAD_SHARE times what the rest
## of the frame takes, up to LOAD_LONG_US. With LOAD_BUDGET_US out of 25 ms a frame, a phone took 17 s over 10 s of work
## (2026-12-23).
const LOAD_SHARE := 4
const LOAD_LONG_US := 250000
## And this much in a frame nobody will see (`unseen`).
const UNSEEN_BUDGET_US := 60000
## Under the pause of a game being played the frames belong to the menu: building farther round takes this much of each,
## however long the frame before was. Stretched like the loading's, the frame after a window was made took as long once
## more for the world: the pause menu and the knowledge book froze 0.3-0.9 s in a phone's browser (2026-12-23).
const PAUSE_BUDGET_US := 8000
## What a frame of a walk gives, where one thread both draws and builds (the browser), to the chunks the player's way never
## shows (ASIDE): enough for their land on the small map. They are built once the player stands, and come first as soon as
## the way turns to them. At the stream budget they were a third of all the building of a walk (2026-12-25).
const ASIDE_BUDGET_US := 1000
## The player walks while the way of LOOK_AHEAD seconds (lead) is longer than this, world units.
const WALKING := 1.0
## While a chunk on screen has no ground yet (the player outran the building: running,
## a fast playtest speed, a boat down a river), building it and making it may take this
## much of a frame: the frame rate drops a while, and less of the world is missing.
const LAG_BUDGET_US := 16000
## ...and for JUMP_SECONDS after a jump (a teleport, coming back to life somewhere not
## built), this much: the frame rate drops to some 30 a second for a moment, and the
## holes close about twice as fast (user's pick, 2026-11-16).
const JUMP_BUDGET_US := 30000
const JUMP_SECONDS := 3.0
## Seconds of the player's way ahead the chunks are built for: the chunks on the screen
## seen from there and from the player come first (see _screen_score).
const LOOK_AHEAD := 1.5
## How far ahead (world units) the look may go at most: three chunks.
const LEAD_MOST := 24.0
## The player's way (see `way`) is taken once the look ahead (lead) is this long (world
## units), and taken again when it turns more than about 20° (the cosine).
const WAY_FROM := 2.0
const WAY_TURN := 0.94
## Chunks this near the player's keep what their meshes and plants were built from (see
## `kept`), so an edit there rebuilds only the columns around it (ChunkMesher.patch):
## the chunks round the player out to 3 (48 cells, far beyond a hand's reach), so the
## first tree felled at a new place does not wait for whole chunks (a few seconds on a
## phone); those coming nearer that keep nothing are built again (REFILL_CHUNKS). Up to
## ~0.4 MB a chunk (measured headless, the meshes' copies in it): 49 chunks ~19 MB, not
## the ~47 MB of keeping every one streamed in (audit REND-107).
const KEEP_CHUNKS := 3
## Chunks this near the player's that keep nothing (built while it was far, in the ring
## beyond KEEP_CHUNKS that stays drawn) are built again in idle frames to keep it.
const REFILL_CHUNKS := 1
## Chunks whose meshes are freed in one frame at most.
const UNLOADS_PER_FRAME := 2
## Kept jobs of chunks now far let go of in one frame at most: after a long way (a
## teleport, a fall into a cave) all of them are far, and freeing 121 at once took 5 ms
## and more outside the budgets (frame_test, 2026-11-08).
const FORGETS_PER_FRAME := 4
## What a finishing part is taken to cost before one is timed (see _fits_part).
const PART_GUESS_US := 3000

## Whether the columns of the chunks streamed in (not an edit's) are built in worker threads
## (ChunkWorkers: a PC, the Android app; optimization row 12a), and the threads' tasks. Off,
## every chunk is built in steps within the frame's budgets, as the browser does.
var threads := ChunkWorkers.available()
var workers := ChunkWorkers.new()
## The near chunks are built by run_jobs a step at a time within LOAD_BUDGET_US
## (behind the main menu) instead of whole by build_near (the loading screen, tools).
var load_steps := false
## The world held as it is while the benchmark times a case (Benchmark): nothing is built,
## made by the session, painted on the map or let go of, so each case draws the same chunks.
var hold := false
## When run_jobs ended last frame, and the budget for loading or for the pause this frame (LOAD_MAX_US, PAUSE_BUDGET_US).
var _jobs_end := 0
var load_budget := LOAD_BUDGET_US
## The browser shows no frame now: its graphics process builds a shader (ShaderQueue).
var unseen := false
## Chunks that changed since they were last meshed, to build again first (see run_jobs).
var dirty_chunks := {}
## The chunks among them whose own cells changed (the column of a dug cell, of a felled
## tree), not only a neighbour's: they go before the others, and things fallen near
## them wait for them to be drawn (Props.show_drops).
var edited := {}
## The columns of each of them to build again (Rect2i in cells; the whole chunk for a
## change of how it looks with no cell changed).
var dirty_rects := {}
## The chunks among them where a block was put in place of what may have been water
## (key -> true): their plants are built again over Foliage.WET_REACH more round the
## columns of the change (see Foliage.part_columns).
var wet_rects := {}
## The plants round every change built again over WET_REACH more, as before optimization row 10 (the benchmark's
## «dig, old way»).
var plants_all_round := false
## The finished mesh and plant jobs of the chunks within KEEP_CHUNKS of the player
## ([ChunkMesher.Job, Foliage.Job] by key), which an edit patches; the chunks within
## REFILL_CHUNKS with none, in the order to build them again, for idle frames;
## and the player's chunk they were listed around.
var kept := {}
var keep_queue: Array[Vector2i] = []
## The chunks whose plants are to be built again though nothing was dug there (key -> true; grow_again), the nearest
## first, once nothing else is to be built, at the far chunks' budget.
var regrow := {}
## The one of them to build next (_next_regrow).
var _regrow_next := Vector2i.ZERO
## The kept chunks found far when the player came to another chunk, to let go of a few
## a frame (FORGETS_PER_FRAME).
var forget_queue: Array[Vector2i] = []
var kept_home := Vector2i(-1000000, 0)
## How many edits were built by patching kept jobs (tests).
var patches := 0
## The chunks set aside so far, by key (the last one): a fast machine sets one aside and
## takes it up again within a frame, where `stashed` alone would not show it (frame_test).
var last_stashed := Vector2i(0x7fffffff, 0)
## The frame's budget for building (microseconds), by what is being built (see run_jobs).
var job_budget := 0
## The far chunks' budget, raised where the frame has room (see stream_slack.gd), and the
## longest finishing part of late (decaying, see _fits_part): with a raised budget the parts
## go on in a frame while they fit, not one a frame.
var slack := StreamSlack.new()
var _part_us := PART_GUESS_US
var _last_at := Vector2.INF
var _last_ms := 0
## When the player last jumped more than a chunk in a frame (Time.get_ticks_msec, see
## _track_motion and lag_budget).
var _jumped_ms := -1000000
## Time spent building, for the log.
var mesh_us := 0
## When the world was ready to play (msec, the first run_jobs then) and when every chunk
## within reach first stood after it, -1 before.
var _ready_at := -1
var _full_at := -1
## Time spent on each kind of work since take_work last read it, for the loading
## screens (see Main.loading_phase): "meshes", with the session's kinds.
var work_us := {}


## Follows the player's way (lead): its speed over the last frames, LOOK_AHEAD seconds
## of it; a jump of more than a chunk in a frame (a teleport, the respawn) starts over.
func _track_motion() -> void:
	if game.player == null:
		return
	var now := Time.get_ticks_msec()
	var at := _at()
	var dt := (now - _last_ms) / 1000.0
	if not _last_at.is_finite() or dt > 1.0 or at.distance_to(_last_at) > CHUNK * CELL:
		lead = Vector2.ZERO
		if _last_at.is_finite() and at.distance_to(_last_at) > CHUNK * CELL:
			_jumped_ms = now
			if has_target and _screen_score(target, at, _screen_half()) > 0.0:
				# The chunk being streamed where the player was: it went on at the stream
				# budget a step a frame while the new screen waited (some 250 frames,
				# 2026-11-16), and the server may forget it under the job.
				has_target = false
				_drop_job()
	elif dt > 0.0:
		var want := ((at - _last_at) / dt * LOOK_AHEAD).limit_length(LEAD_MOST)
		lead = lead.lerp(want, 1.0 - exp(-dt * 4.0))
		if lead.length() > WAY_FROM:
			var dir := lead.normalized()
			if way == Vector2.ZERO or dir.dot(way) < WAY_TURN:
				way = dir
	_last_at = at
	_last_ms = now


## Has the session make what a chunk needs and builds its meshes and plants at once
## (the loading screen and tools).
func build_chunk(key: Vector2i) -> void:
	_whole = true
	game.world_maker.make_chunk(key)
	_whole = false
	var t0 := Time.get_ticks_usec()
	var jm := ChunkMesher.start(world, key.x * CHUNK, key.y * CHUNK, CHUNK)
	_smoothen(jm)
	while not ChunkMesher.step(jm, 1 << 30):
		pass
	var meshes: Array = ChunkMesher.finish(jm)
	var jp := Foliage.start(world, key.x * CHUNK, key.y * CHUNK, CHUNK)
	while not Foliage.step(jp, 1 << 30):
		pass
	_check_drifts()
	jp.drifts = drifts_on
	var plants: Dictionary = Foliage.finish(jp)
	mesh_us += Time.get_ticks_usec() - t0
	_note_work("meshes", Time.get_ticks_usec() - t0)
	dirty_chunks.erase(key)
	dirty_rects.erase(key)
	wet_rects.erase(key)
	edited.erase(key)
	bare.erase(key)
	plants_wait.erase(key)
	parked.erase(key)
	_keep(key, jm, jp)
	_apply_chunk(key, meshes, plants)
	_apply_lit(key, jm)


## Generates and builds every chunk within reach of the player at once and
## frees the far ones (tools that move the player around): the server is told where
## the body is first, so the session makes and forgets around it.
func build_around() -> void:
	load_home = Vector2i(-1000000, 0)
	has_target = false
	_let_go(stashed)
	stashed = null
	if job != null and job.edit:
		# Half built, an edit's chunk is let go: it is still to be built again.
		dirty_chunks[job.key] = true
	_drop_job()
	while not paint_queue.is_empty():
		_paint(_next_paint())
	game.mirror.send_input()
	_list_pending()
	_unpark_ctx = []
	_unpark()
	while not pending_chunks.is_empty():
		build_chunk(next_chunk())
	while _next_regrow():
		regrow.erase(_regrow_next)
		build_chunk(_regrow_next)
	map_done = true
	while not unload_queue.is_empty():
		_unload_some()
	game.world_maker.forget_far(1 << 30)
	game.roof.flush()
	GroundShift.flush()


## Has mesh job `jm` draw the ground's outlines smooth when the setting asks for it (ChunkMesher.smoothen).
func _smoothen(jm: ChunkMesher.Job, was: ChunkMesher.Job = null) -> void:
	if GroundShift.strength > 0.0:
		ChunkMesher.smoothen(jm, was)


## Adds `us` to the time spent on a kind of work (see work_us).
func _note_work(kind: String, us: int) -> void:
	work_us[kind] = work_us.get(kind, 0) + us


## The time spent on each kind of work since the last call (usec by kind, the
## session's kinds with "meshes"), and the count starts anew.
func take_work() -> Dictionary:
	var spent := work_us
	work_us = {}
	var made: Dictionary = game.world_maker.take_work()
	for kind: String in made:
		spent[kind] = spent.get(kind, 0) + made[kind]
	return spent


## The budgets for the session's generation next frame (Runner.near_us, far_us):
## loading or paused, load_budget; playing, the edit budget for the chunks
## near the player and the stream budget for the rest, as for the meshes.
## While edits wait, the far chunks take a step a frame: the edits get the frame.
## Where one thread both makes the world and builds it (the browser), what the screen waits for comes first, a chunk at a
## time (_one_by_one): the session makes at the near budget only what is due there soon, and takes a step a frame while
## the building goes first (wanted_due, made_first). It took the whole near budget of every frame of a walk for the
## columns round the player that a phone's narrow screen never showed, half of all the building (2026-12-25).
func gen_budgets() -> Vector2i:
	if hold or yields:
		# No step either: one a frame made the rings ahead of the player through the frames the benchmark timed.
		return Vector2i(-1, -1)
	if not game.ready_to_play or paused:
		return Vector2i(load_budget, load_budget)
	var near := lag_budget() if lagging or focus.is_finite() else EDIT_BUDGET_US
	var far := stream_budget()
	if _one_by_one():
		if made_first:
			return Vector2i.ZERO
		if not lagging and wanted_due != SOON:
			far = _far_budget(wanted_due)
			near = far
	elif lagging and (has_target or job != null or _ready_on_screen()):
		# A chunk of the screen is made: building it takes half the frame, or the making
		# of the rest of the screen took it all and the first ground came after the last
		# (2 s after a teleport, 2026-11-16).
		near /= 2
	return Vector2i(near, 0 if not dirty_chunks.is_empty() else far)


## The far chunks' budget a frame: StreamSlack.BASE_US, more where the frame has room (slack).
func stream_budget() -> int:
	return slack.budget_us


## The budget a frame of a chunk not due on the screen soon, by `due` (_due): in a walk, where one thread both draws and
## builds, less for those the way never shows.
func _far_budget(due: int) -> int:
	if due == ASIDE and not threads and lead.length() > WALKING:
		return ASIDE_BUDGET_US
	return stream_budget()


## Whether another finishing part fits in what is left of `job_budget` since `t0`: only with
## the stream budget raised (a phone keeps a part a frame), by the longest part of late.
func _fits_part(t0: int) -> bool:
	return slack.boosted() and Time.get_ticks_usec() - t0 + _part_us < job_budget


## The budget of building and making while a chunk on the screen has no ground, or the
## world is built ahead where the player is about to go (focus): JUMP_BUDGET_US for a
## while after a jump, else LAG_BUDGET_US.
func lag_budget() -> int:
	return JUMP_BUDGET_US if Time.get_ticks_msec() - _jumped_ms < JUMP_SECONDS * 1000.0 else LAG_BUDGET_US


## The share of the chunks on the screen round the focus (where the player is about to
## go) built, 0..1; 1 with no focus.
func focus_built() -> float:
	if not focus.is_finite():
		return 1.0
	var at := Vector2(focus.x, focus.z)
	var half := _screen_half()
	var size := CHUNK * CELL
	var home := Vector2i((at / size).floor())
	var r := ceili(half.length() / size) + 1
	var all := 0
	var built := 0
	for cz in range(home.y - r, home.y + r + 1):
		for cx in range(home.x - r, home.x + r + 1):
			var key := Vector2i(cx, cz)
			if _screen_score(key, at, half) <= 0.0:
				all += 1
				if chunk_nodes.has(key):
					built += 1
	return float(built) / maxf(1.0, all)


## Does part `job.part` of finishing the chunk being built (the meshes, the plants,
## then handing them to the renderer); true after the last. A chunk new on screen
## (job.ground) shows its ground and water after the meshes' parts, then builds its
## plants (ChunkJob.PLANTS_ONLY, see run_jobs) and finishes them.
func _finish_part() -> bool:
	var j := job
	var i := j.part
	var plants_from := ChunkMesher.FINISH_PARTS + (1 if j.ground else 0)
	if i < ChunkMesher.FINISH_PARTS:
		j.meshes.append(ChunkMesher.finish_part(j.mesh, i))
	elif j.ground and i == ChunkMesher.FINISH_PARTS:
		_chunk_nodes(j.key)
		_apply_ground(j.key, j.meshes)
		_apply_lit(j.key, j.mesh)
		bare[j.key] = true
		var far := not j.edit and not _plants_near(j.key)
		if lagging and not j.edit or far:
			# Behind the player's walk the plants wait (a third of a chunk's building) and
			# the next hole on the screen gets its ground sooner; they are built once the
			# screen has its ground (see run_jobs). Far from the screen they wait until it
			# comes near (parked, _unpark).
			plants_wait[j.key] = j.mesh
			if far:
				parked[j.key] = true
			else:
				pending_chunks.append(j.key)
			_drop_job()
			return true
		j.part = ChunkJob.PLANTS_ONLY
		return false
	elif i == plants_from or i < plants_from + Foliage.parts(j.plants):
		if i == plants_from:
			# The snowdrifts only while snow lies or falls (REND-101; later: _paint_drifts).
			j.plants.drifts = drifts_on
		Foliage.finish_part(j.plants, i - plants_from, j.plant_parts)
	else:
		if j.again:
			# The chunk's mesh stays; an edit patches the new plants from now on.
			if kept.has(j.key):
				kept[j.key][1] = j.plants
			regrow.erase(j.key)
		else:
			_keep(j.key, j.mesh, j.plants)
		if j.ground:
			_apply_plants(j.key, j.plant_parts)
		else:
			_apply_chunk(j.key, j.meshes, j.plant_parts)
			_apply_lit(j.key, j.mesh)
		bare.erase(j.key)
		plants_wait.erase(j.key)
		parked.erase(j.key)
		_drop_job()
		if j.edit and not dirty_chunks.has(j.key):
			edited.erase(j.key)
		# Things fallen that waited for the ground to change on screen (a felled tree).
		game.props.drops_rebuilt()
		return true
	j.part += 1
	return false


## Forgets the job of the chunk being built. A chunk being streamed stays the target
## (has_target), so its job starts over; where the chunk itself is no longer wanted the
## caller clears has_target too.
func _drop_job() -> void:
	_let_go(job)
	job = null


## Job `j` is not waited for any more: its worker threads stop (ChunkWorkers.drop).
func _let_go(j: ChunkJob) -> void:
	if j == null:
		return
	workers.drop(j.mesh_task)
	workers.drop(j.plants_task)
	j.mesh_task = null
	j.plants_task = null


## The streamer goes with its scene: no thread is left building for it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		workers.finish_all()


## Has worker threads build the columns of job `j` (see `threads`): starts the mesh's and the
## plants' tasks as the threads come free, takes back what they built; true once what the
## job's part needs is built. A chunk new on screen needs its mesh first (ChunkJob.ground);
## its plants are built beside it unless the screen lags, when they may wait (plants_wait).
func _build_away(j: ChunkJob) -> bool:
	var x := j.key.x * CHUNK
	var z := j.key.y * CHUNK
	var plants_only := j.part == ChunkJob.PLANTS_ONLY
	if not plants_only and not j.mesh_built:
		if j.mesh_task == null:
			if workers.has_room():
				j.mesh_task = workers.start(world, j.key, j.mesh, null)
		elif workers.done(j.mesh_task):
			if workers.take(j.mesh_task, world):
				j.mesh_built = true
			else:
				# The tables changed under it (a reload of the mods): anew.
				j.mesh = ChunkMesher.start(world, x, z, CHUNK)
				_smoothen(j.mesh)
			j.mesh_task = null
	if not j.plants_built and (plants_only or not j.ground or not lagging or j.plants_task != null):
		if j.plants_task == null:
			if workers.has_room():
				j.plants_task = workers.start(world, j.key, null, j.plants)
		elif workers.done(j.plants_task):
			if workers.take(j.plants_task, world):
				j.plants_built = true
			else:
				j.plants = Foliage.start(world, x, z, CHUNK)
			j.plants_task = null
	if plants_only:
		return j.plants_built
	return j.mesh_built and (j.ground or j.plants_built)


## Sets the chunk being streamed aside for the edits (see stashed).
func _stash_job() -> void:
	job.budget = job_budget
	stashed = job
	last_stashed = job.key
	has_target = false
	job = null


## Takes the chunk set aside back up where it stopped.
func _unstash_job() -> void:
	job = stashed
	stashed = null
	job_budget = job.budget
	has_target = not job.keep
	target = job.key


## Forgets the chunk set aside if it is `key` (its cells changed, or it went): a chunk
## being streamed is listed again, one built to keep its jobs is rebuilt for the edit.
func _unstash(key: Vector2i) -> void:
	if stashed == null or stashed.key != key:
		return
	if not stashed.keep:
		pending_chunks.append(key)
	_let_go(stashed)
	stashed = null


## Keeps the finished jobs of chunk `key` for patching if it is within KEEP_CHUNKS of the
## player, forgets them if not.
func _keep(key: Vector2i, jm: ChunkMesher.Job, jp: Foliage.Job) -> void:
	var home := _player_chunk() if game.player != null else kept_home
	if maxi(absi(key.x - home.x), absi(key.y - home.y)) > KEEP_CHUNKS:
		kept.erase(key)
		return
	ChunkMesher.keep(jm)
	kept[key] = [jm, jp]
	keep_queue.erase(key)
	ground_kept.emit(key)


## The buffers (MeshBuffers, in cells) of the ground of chunk `key` as it is drawn, null where they are not kept (KEEP_CHUNKS).
func ground_of(key: Vector2i) -> RefCounted:
	return kept[key][0].solid if kept.has(key) and is_shown(key) else null


## The chunks of columns in `lands` (biome index -> true) get their plants built again, a chunk at a time while there is
## nothing else to build: what grows there changed with no cell changed (a rare phenomenon began or ended). One being
## built now took the world as it was: it is among them.
func grow_again(lands: Dictionary) -> void:
	if job != null and job.again:
		_drop_job()
	if stashed != null and stashed.again:
		_unstash(stashed.key)
	var keys := chunk_nodes.keys()
	for j: ChunkJob in [job, stashed]:
		if j != null and not chunk_nodes.has(j.key):
			keys.append(j.key)
	for key: Vector2i in keys:
		var c: WorldData.Chunk = world.chunks.get(key)
		if c == null:
			continue
		for b: int in lands:
			if c.biome.has(b):
				regrow[key] = true
				break


## Whether a chunk is to have its plants built again (regrow): the nearest to the player is `_regrow_next` then. Those
## gone, or whose plants are not built yet (they will be the new ones), are left out.
func _next_regrow() -> bool:
	if regrow.is_empty():
		return false
	var home := _player_chunk() if game.player != null else kept_home
	var best := 1 << 30
	for key: Vector2i in regrow.keys():
		if not chunk_nodes.has(key) or bare.has(key):
			regrow.erase(key)
			continue
		var d := (key - home).length_squared()
		if d < best:
			best = d
			_regrow_next = key
	return best < 1 << 30


## Once the player is in another chunk: forgets the kept jobs of the chunks now far, and
## lists the chunks now near with none to build again when nothing else is to be built,
## the player's first.
func _keep_around() -> void:
	if game.player == null:
		return
	var home := _player_chunk()
	if home == kept_home:
		return
	kept_home = home
	forget_queue.clear()
	for key: Vector2i in kept.keys():
		if maxi(absi(key.x - home.x), absi(key.y - home.y)) > KEEP_CHUNKS:
			forget_queue.append(key)
	keep_queue.clear()
	for r in REFILL_CHUNKS + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var key := home + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) == r and chunk_nodes.has(key) and not kept.has(key) and not bare.has(key):
					keep_queue.append(key)


## How long this frame may build behind the loading screen, when the rest of it took `others` (usec).
func _load_time(others: int) -> int:
	if unseen:
		return UNSEEN_BUDGET_US
	if not threads:
		others = maxi(others, mini(others * LOAD_SHARE, LOAD_LONG_US))
	return clampi(others, LOAD_BUDGET_US, LOAD_MAX_US)


## Builds chunks a step at a time within the frame's budget: edited chunks first (the
## chunk of the edit before its neighbours), then the chunks nearest to the player,
## each once the session has made it; `spent` is what the session's generation took
## this frame already (Runner.take_spent), which comes out of the budget. At least
## one step is taken a frame, so a job always ends. The pieces of work that cost more
## than a step (painting a shaped chunk into the roof map or the minimap, making a
## mesh or the plant buffers, handing them to the renderer) go one a frame, before
## anything else in it; an edit may do several while its budget lasts.
## The time since the last frame was spent away (the app or the page in the background),
## not on a slow frame: the loading budget does not stretch over it. Coming back, the first
## frame had the whole time away to build in, up to LOAD_MAX_US, and an Android app stayed
## black a second before it showed (2026-12-07).
func forget_gap() -> void:
	_jobs_end = 0


func run_jobs(spent := 0) -> void:
	if hold or yields:
		_jobs_end = Time.get_ticks_usec()
		slack.full = false
		return
	var t0 := Time.get_ticks_usec() - spent
	budget_us += spent
	if game.ready_to_play and _ready_at < 0:
		_ready_at = Time.get_ticks_msec()
	if not game.ready_to_play or paused:
		if game.ready_to_play and not steady:
			load_budget = PAUSE_BUDGET_US
		else:
			# The benchmark's building (`steady`) is waited for as the loading is.
			load_budget = _load_time(t0 - _jobs_end if _jobs_end > 0 else 0)
		# With no job yet too: the map's painting first (a chunk a frame) left no chunk
		# started behind the menu while the maps were painted, with the budget of the last
		# job (0 after a stash), some 10 s on a phone after a jump (the benchmark, 2026-12-02).
		if _streams() or job == null:
			job_budget = load_budget
	_list_pending()
	_unpark()
	_keep_around()
	_check_drifts()
	_check_roof()
	_track_motion()
	_check_lag()
	var one_by_one := _one_by_one()
	if lagging and job != null and not job.edit and (one_by_one or _on_screen(job.key)):
		# A chunk started before the screen reached it (at the stream budget) gets the lag
		# budget from the frame the lag starts, not a step a frame; and one after another
		# any chunk does: the ground that lacks waits behind it.
		job_budget = lag_budget()
		job.far = false
	elif job != null and not job.edit and game.ready_to_play and not paused:
		# A chunk goes on at this frame's budget: the near one once the player's way is about to bring it onto the
		# screen, or another waiting behind it (at a step a frame it held that one for seconds), else a far one's (see slack).
		var due := BY_THE_WAY
		if not focus.is_finite():
			due = maxi(ASIDE if job.keep else _due(job.key), _due_waiting())
			job.far = due != SOON
			job_budget = EDIT_BUDGET_US
		if job.far:
			job_budget = _far_budget(due)
	if not dirty_chunks.is_empty() and game.ready_to_play and not paused:
		# Edits wait: the frame has their budget, whatever was built before (a far chunk
		# at the stream budget, which the making of the world could use up before a
		# single step of the edits, 2026-11-08).
		job_budget = EDIT_BUDGET_US
	var worked := false
	if not paint_queue.is_empty() and not lagging:
		var tp := Time.get_ticks_usec()
		Journal.trace("chunks: paint the map")
		_paint(_next_paint())
		budget_us += Time.get_ticks_usec() - tp
		worked = true
	while true:
		var t1 := Time.get_ticks_usec()
		if t1 - t0 >= job_budget and worked:
			break
		if job != null and not job.edit and not dirty_chunks.is_empty() and stashed == null \
				and game.ready_to_play:
			# A chunk being streamed, or built to keep its jobs, waits for the edits.
			_stash_job()
		if job == null:
			var rect := Rect2i()
			var wet := false
			var key: Vector2i
			var edit := false
			var keep := false
			var far := false
			if not dirty_chunks.is_empty():
				if has_target and not dirty_chunks.has(target):
					# A chunk being streamed whose job an edit dropped: back into the
					# queue, or it would never be built.
					pending_chunks.append(target)
				key = dirty_chunks.keys()[0]
				dirty_chunks.erase(key)
				rect = dirty_rects.get(key, Rect2i())
				dirty_rects.erase(key)
				wet = wet_rects.has(key)
				wet_rects.erase(key)
				edit = true
				job_budget = EDIT_BUDGET_US
				has_target = false
			elif stashed != null:
				# The chunk set aside for the edits, where it stopped.
				_unstash_job()
				continue
			elif (game.ready_to_play or load_steps) and (has_target or not pending_chunks.is_empty()):
				if not has_target:
					# Behind the player's walk the frame goes to the screen alone: a chunk
					# off it waits until the screen has its ground.
					if lagging and not one_by_one and not _ready_on_screen():
						break
					target = next_chunk()
					has_target = true
				key = target
				var due := _due(key)
				far = due != SOON
				job_budget = _far_budget(due) if far else EDIT_BUDGET_US
				if lagging and _screen_score(key, _at(), _screen_half()) <= 0.0:
					job_budget = lag_budget()
					far = false
				elif focus.is_finite() and _screen_score(key, Vector2(focus.x, focus.z), _screen_half()) <= 0.0:
					# Where the player is about to go: they wait for it (Trip).
					job_budget = lag_budget()
					far = false
				if not game.ready_to_play or paused:
					job_budget = load_budget
					far = false
				if not gen.needed(key).is_empty():
					# The session has not made it yet: back into the queue, nearest
					# first again next frame (the player may have walked on), and
					# another one now if some other is not waited for (see waiting);
					# one after another the frame is the session's till this one is made.
					pending_chunks.append(key)
					has_target = false
					if waiting.has(key) or one_by_one and due == SOON:
						break
					waiting[key] = true
					continue
			elif game.ready_to_play and _next_regrow():
				# Behind a menu that stops the game (and before the benchmark times a case) on load_budget, as the chunks
				# not built yet are.
				key = _regrow_next
				keep = true
				job_budget = load_budget if paused else stream_budget()
				far = not paused
			elif game.ready_to_play and not paused and not keep_queue.is_empty():
				# Nothing else to build: a chunk near the player built before it came,
				# again, to keep its jobs, at the stream budget.
				key = keep_queue.pop_front()
				if not chunk_nodes.has(key) or kept.has(key):
					continue
				keep = true
				job_budget = _far_budget(ASIDE)
				far = true
			else:
				break
			job = ChunkJob.new(key, edit, keep)
			job.far = far
			if Journal.trace_sink.is_valid():
				Journal.trace("chunks: start chunk %s%s" % [key, " (edit)" if edit else (" (kept)" if keep else "")])
			var x := key.x * CHUNK
			var z := key.y * CHUNK
			if edit and kept.has(key) and rect.has_area() and rect != Rect2i(x, z, CHUNK, CHUNK):
				# Only the columns around the change, put into the chunk's kept meshes
				# and plants once built (ChunkMesher.patch).
				job.old_mesh = kept[key][0]
				job.old_plants = kept[key][1]
				job.mesh = ChunkMesher.start_rect(world, rect.position.x, rect.position.y, rect.end.x, rect.end.y, true)
				_smoothen(job.mesh, job.old_mesh)
				job.plants = Foliage.start_part(world, x, z, CHUNK, Foliage.part_columns(world, x, z, CHUNK, rect, wet or plants_all_round))
			elif keep and regrow.has(key):
				job.again = true
				job.plants = Foliage.start(world, x, z, CHUNK)
				job.ground = true
				job.part = ChunkJob.PLANTS_ONLY
			elif not edit and not keep and plants_wait.has(key) and bare.has(key) and not _plants_near(key):
				# Its ground is shown and the screen has gone away from it: its plants wait
				# again (see parked).
				parked[key] = true
				has_target = false
				job = null
				continue
			elif not edit and not keep and plants_wait.has(key) and bare.has(key):
				# Its ground is shown: only the plants (see plants_wait).
				job.mesh = plants_wait[key]
				plants_wait.erase(key)
				job.plants = Foliage.start(world, x, z, CHUNK)
				job.ground = true
				job.part = ChunkJob.PLANTS_ONLY
			else:
				job.mesh = ChunkMesher.start(world, x, z, CHUNK)
				_smoothen(job.mesh)
				job.plants = Foliage.start(world, x, z, CHUNK)
				# Not on screen yet: the ground first, the plants after.
				job.ground = not edit and not keep and not chunk_nodes.has(key)
			if job.mesh != null and not job.patching() and not threads:
				job.plants.patches = job.mesh.patches
		var done := false
		if job.part < 0 and threads and not job.edit:
			# Its columns are built in worker threads: the frame only starts them and takes
			# what they built.
			done = _build_away(job)
			worked = true
			budget_us += Time.get_ticks_usec() - t1
			_note_work("meshes", Time.get_ticks_usec() - t1)
			if not done:
				break
			job.part = ChunkMesher.FINISH_PARTS + 1 if job.part == ChunkJob.PLANTS_ONLY else 0
			continue
		if job.part < 0:
			if Journal.trace_sink.is_valid():
				Journal.trace("chunks: mesh chunk %s" % job.key)
			while not done and (Time.get_ticks_usec() - t0 < job_budget or not worked):
				if job.part == ChunkJob.PLANTS_ONLY:
					done = Foliage.step(job.plants, 1)
				elif job.ground:
					done = ChunkMesher.step(job.mesh, 1)
				else:
					done = ChunkMesher.step(job.mesh, 1) and Foliage.step(job.plants, 1)
				worked = true
				if done and job.patching():
					# The columns around the change are built: into the kept meshes, then
					# (a step later, each costs a few columns) into the kept plants, then
					# the shadows of the chunk's trees again (Foliage.step).
					if job.old_mesh != null:
						job.mesh = ChunkMesher.patch(job.old_mesh, job.mesh)
						job.old_mesh = null
					else:
						job.plants = Foliage.patch(job.old_plants, job.plants)
						job.old_plants = null
						patches += 1
					done = false
			budget_us += Time.get_ticks_usec() - t1
			_note_work("meshes", Time.get_ticks_usec() - t1)
			if not done:
				break
			job.part = ChunkMesher.FINISH_PARTS + 1 if job.part == ChunkJob.PLANTS_ONLY else 0
			continue
		# Loading behind the menu or the pause, the parts go on while the budget lasts; in play
		# one a frame, more where the budget was raised and the next one fits (see slack).
		if worked and not job.edit and game.ready_to_play and not paused and not _fits_part(t0):
			break
		var built := job
		if Journal.trace_sink.is_valid():
			Journal.trace("chunks: finish part %d of chunk %s" % [job.part, job.key])
		var finished := _finish_part()
		worked = true
		var took := Time.get_ticks_usec() - t1
		_part_us = maxi(took, _part_us - _part_us / 32)
		budget_us += took
		_note_work("meshes", Time.get_ticks_usec() - t1)
		if finished:
			has_target = false
			if not built.edit:
				counted.emit(chunk_nodes.size())
			if not built.edit and pending_chunks.is_empty() and not map_done:
				map_done = true
				if game.ready_to_play and _full_at < 0:
					# Once, the first time every chunk within reach stands: how long after
					# the world was ready (the far ring is built while the player plays; walking
					# on, the ring moves with them and this waits for a stop), and the work
					# so far. Not the time since the page opened, nor once at each stop
					# (a log of 2026-12-02 read «383845 ms» as a start that slow).
					_full_at = Time.get_ticks_msec()
					Journal.info("start", "every chunk within reach built %.1f s after the world was ready (generated %d ms, meshed %d ms so far)" % [(_full_at - _ready_at) / 1000.0, game.world_maker.gen_us / 1000, mesh_us / 1000])
	if (lagging or paused and steady) and not paint_queue.is_empty() and Time.get_ticks_usec() - t0 < job_budget:
		# Behind the player's walk or a jump the maps are painted with what is left of the
		# frame: first, a chunk a frame, they held the screen's ground back (a paint and a
		# part of a mesh a frame; after a teleport some 240 frames, 4 s at 60 a second). The
		# benchmark's building (paused and steady) paints while the loading budget lasts: at
		# a paint a frame the cloud's 3 frames a second timed the forest's base with 474
		# paints still waiting (its trees in 3D among them) after 150 s (2026-12-13).
		var tp := Time.get_ticks_usec()
		_paint(_next_paint())
		while paused and steady and not paint_queue.is_empty() and Time.get_ticks_usec() - t0 < job_budget:
			_paint(_next_paint())
		budget_us += Time.get_ticks_usec() - tp
	mesh_us += Time.get_ticks_usec() - t0 - spent
	# The making and building of the world used the far chunks' whole budget: it may grow
	# (see slack); edits and holes on the screen have budgets of their own.
	slack.full = game.ready_to_play and not paused and not lagging and dirty_chunks.is_empty() \
		and Time.get_ticks_usec() - t0 >= slack.budget_us * 9 / 10
	_unload_some()
	_forget_some()
	_update_haze()
	_jobs_end = Time.get_ticks_usec()


## How many chunks within reach of the player (not the farther reach of a pause) are not
## built yet or wait for their plants, the edited ones with them: what the benchmark
## builds before it times a case.
func left_to_build() -> int:
	var home := _load_chunk()
	var far := reach()
	var left := dirty_chunks.size() + regrow.size()
	for k in pending_chunks:
		if maxi(absi(k.x - home.x), absi(k.y - home.y)) <= far:
			left += 1
	if has_target and not pending_chunks.has(target) and maxi(absi(target.x - home.x), absi(target.y - home.y)) <= far:
		left += 1
	return left


## The chunks drawn within reach beyond URGENT_CHUNKS of the player: those unbuild_far lets go of.
func far_drawn() -> Array[Vector2i]:
	var home := _load_chunk()
	var far := reach()
	var keys: Array[Vector2i] = []
	for key: Vector2i in chunk_nodes:
		var d := maxi(absi(key.x - home.x), absi(key.y - home.y))
		if d > URGENT_CHUNKS and d <= far:
			keys.append(key)
	return keys


## Lets go of the meshes of the chunks within reach beyond URGENT_CHUNKS of the player, to be
## built again (the benchmark times their building, Benchmark «far chunks built again»): how many.
## The land stays made, so only the meshes are timed.
func unbuild_far() -> int:
	var keys := far_drawn()
	for key in keys:
		unload_chunk(key)
	# Listed again next frame (see _list_pending).
	load_reach = -1
	return keys.size() + left_to_build()


## Lets go of the chunk being built beyond reach (behind the menu the reach is farther): the
## benchmark holds the world as it is once what is within reach is built (hold), and the
## chunk would come in a step a case, the cases drawing more and more. It is listed again
## once the reach takes it in.
func drop_beyond_reach() -> void:
	var key: Vector2i
	if job != null and not job.edit and not job.keep:
		key = job.key
	elif job == null and has_target:
		key = target
	else:
		return
	var home := _load_chunk()
	if maxi(absi(key.x - home.x), absi(key.y - home.y)) > reach():
		_drop_job()
		has_target = false


## Lets go of the kept jobs of a few chunks now far (see forget_queue).
func _forget_some() -> void:
	var n := 0
	while not forget_queue.is_empty() and n < FORGETS_PER_FRAME:
		var key: Vector2i = forget_queue.pop_back()
		if maxi(absi(key.x - kept_home.x), absi(key.y - kept_home.y)) > KEEP_CHUNKS and kept.has(key):
			kept.erase(key)
			n += 1


## Frees the meshes of chunk `key` now (the server told the client to forget it).
func unload_chunk(key: Vector2i) -> void:
	if (job != null and job.key == key) or (job == null and has_target and target == key):
		_drop_job()
		has_target = false
	_unstash(key)
	pending_chunks.erase(key)
	dirty_chunks.erase(key)
	dirty_rects.erase(key)
	wet_rects.erase(key)
	edited.erase(key)
	kept.erase(key)
	if not chunk_nodes.has(key):
		return
	_free_chunk(key)
	counted.emit(chunk_nodes.size())


## Frees the meshes of a couple of far chunks a frame.
func _unload_some() -> void:
	var n := 0
	while not unload_queue.is_empty() and n < UNLOADS_PER_FRAME:
		var key: Vector2i = unload_queue.pop_front()
		if not chunk_nodes.has(key):
			continue
		var at := _player_chunk()
		if maxi(absi(key.x - at.x), absi(key.y - at.y)) <= reach():
			continue
		_free_chunk(key)
		n += 1
	if n > 0:
		counted.emit(chunk_nodes.size())


## Frees the nodes of shown chunk `key`: its meshes, its drops and its cap.
func _free_chunk(key: Vector2i) -> void:
	if _streams() and _streamed() == key:
		# Its ground shown, its plants still being built (ChunkJob.ground).
		_drop_job()
		has_target = false
	_forget_boxes(chunk_nodes[key])
	for node: Node in chunk_nodes[key]:
		node.queue_free()
	chunk_nodes.erase(key)
	_standing.erase(key)
	_no_drifts.erase(key)
	_drift_work.erase(key)
	_volume_jobs.erase(key)
	nodes_changes += 1
	bare.erase(key)
	plants_wait.erase(key)
	parked.erase(key)
	_unstash(key)
	GroundShift.forget(key)
	chunk_freed.emit(key)
	glows_found.emit(key, PackedVector3Array())
	lights_found.emit(key, PackedVector3Array(), PackedByteArray())
	dirty_chunks.erase(key)
	dirty_rects.erase(key)
	wet_rects.erase(key)
	edited.erase(key)
	kept.erase(key)
	if cap_nodes.has(key):
		_forget_boxes([cap_nodes[key]])
		cap_nodes[key].queue_free()
		cap_nodes.erase(key)
		cap_levels.erase(key)
	cap_cache.erase(key)
	_caps_ready = -1
