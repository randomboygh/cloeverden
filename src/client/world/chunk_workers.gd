extends RefCounted
## The worker threads that build a chunk's meshes and plants off the main thread on a PC and
## in the Android app (optimization row 12a, WORLD-1A; the browser's build has no threads and
## keeps the stepped path of ChunkStreamer.run_jobs).
##
## The main thread starts a job as before (ChunkMesher.start, Foliage.start), gives it a copy
## of the chunk and its neighbours (WorldData.snapshot) in place of the world, and hands it
## to `start`: a task of the engine's WorkerThreadPool then builds every column. The main
## thread asks `done` each frame, takes the job back with the real world (`Task.take`) and
## finishes it as before (ArrayMesh, MultiMesh and nodes are made on the main thread only).
## A job nobody waits for any more (an edit in its chunk, the chunk gone) is told to `stop`:
## its thread ends at the next columns and the result is dropped.
##
## At most SLOTS tasks run at once (a chunk's mesh and its plants side by side): phones heat,
## and the frame's own thread needs its core. What the threads share with the game is in
## TableLock: the content tables, read a few columns at a time between `enter` and `leave`,
## and the caches filled as they are asked. The tables made on first use are made here on the
## main thread before a task starts (`warm`).

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const Slopes := preload("res://src/client/world/slope_mesher.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")

## Tasks at once at most.
const SLOTS := TableLock.SLOTS
## Columns a task builds between two looks at the tables' lock and at `stop`: the main
## thread waits this long at most for a reload or a map's rows (about a millisecond on a PC).
const BATCH := 8


## One job in a worker thread: the mesh's or the plants'.
class Task extends RefCounted:
	var mesh: ChunkMesher.Job
	var plants: Foliage.Job
	var slot := -1
	var id := -1
	## The tables' count of changes the job began at (TableLock.epoch).
	var epoch := 0
	## Written by the worker before it ends, read by the main thread once it has: the tables
	## changed under the job, or it was stopped; the job is to be started anew.
	var failed := false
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


	## The worker's whole run.
	func run() -> void:
		while true:
			var stale := TableLock.enter(slot) != epoch or _stopped()
			var built := false
			if not stale:
				built = ChunkMesher.step(mesh, BATCH) if mesh != null else Foliage.step(plants, BATCH)
			TableLock.leave(slot)
			if stale:
				failed = true
				return
			if built:
				return


var _free: Array[int] = []
## The tasks started and not yet waited for, the dropped ones with them.
var _live: Array[Task] = []
## How many tasks were started and how many were dropped unfinished (tests, the log).
var started := 0
var dropped := 0


func _init() -> void:
	for i in slots():
		_free.append(i)


## Whether this build and device build chunks in worker threads: not the browser (its build
## has no threads), not a single core.
static func available() -> bool:
	return OS.has_feature("threads") and not OS.has_feature("web") and OS.get_processor_count() >= 2


## How many tasks run at once here: one on two cores, else SLOTS.
static func slots() -> int:
	return clampi(OS.get_processor_count() - 1, 1, SLOTS)


## Whether a task can start now.
func has_room() -> bool:
	_reap()
	return not _free.is_empty()


## Makes, on the main thread, the tables the meshers make on first use.
static func warm() -> void:
	WorldData.level_of(1)
	MeshFaces.face_table()
	MeshFaces.covers_table()
	if MeshFaces._curves.size() < 12:
		for k in 4:
			for shape in 3:
				MeshFaces.corner_curve(k, shape)
	if ChunkMesher._cell_faces.is_empty():
		ChunkMesher._add_cell_face(MeshBuffers.new(), 0, Vector3.ZERO, Color.WHITE, Vector2.ZERO)
	Slopes._hermite_steps(1)
	Slopes._hermite_steps(Slopes.PATCH_STEPS)
	Grass._fields()
	Grass.cloud_sample(Vector2.ZERO)


## Starts building job `mesh` or `plants` (begun on the main thread with the real world `w`)
## in a worker thread, from a copy of chunk `key` and its neighbours. Only while `has_room()`.
func start(w: WorldData, key: Vector2i, mesh: ChunkMesher.Job, plants: Foliage.Job) -> Task:
	warm()
	var t := Task.new()
	t.mesh = mesh
	t.plants = plants
	var copy = w.snapshot(key)
	if mesh != null:
		mesh.w = copy
	else:
		plants.w = copy
	t.slot = _free.pop_back()
	t.epoch = TableLock.epoch
	t.id = WorkerThreadPool.add_task(t.run, true, "chunk %s" % ("mesh" if mesh != null else "plants"))
	_live.append(t)
	started += 1
	return t


## Whether task `t` has ended (built, or failed).
func done(t: Task) -> bool:
	return WorkerThreadPool.is_task_completed(t.id)


## Takes the job of ended task `t` back for the main thread, with the real world `w` in
## place of the copy; false when it failed and is to be started anew.
func take(t: Task, w: WorldData) -> bool:
	_end(t)
	if t.mesh != null:
		t.mesh.w = w
	else:
		t.plants.w = w
	return not t.failed


## Nobody waits for task `t` any more: its thread ends at its next columns.
func drop(t: Task) -> void:
	if t == null or not _live.has(t):
		return
	t.stop()
	dropped += 1


## Stops every task and waits for the threads (the scene ends).
func finish_all() -> void:
	for t in _live:
		t.stop()
	for t in _live.duplicate():
		_end(t)


func _end(t: Task) -> void:
	if not _live.has(t):
		return
	WorkerThreadPool.wait_for_task_completion(t.id)
	_live.erase(t)
	_free.append(t.slot)


## Gives back the slots of the dropped tasks that ended.
func _reap() -> void:
	for t in _live.duplicate():
		if t._stop and WorkerThreadPool.is_task_completed(t.id):
			_end(t)
