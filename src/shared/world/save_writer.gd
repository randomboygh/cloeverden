extends RefCounted
## The files of one save of a world (WorldStore), written off the frame (optimization row 17, audit CPU-4 C, NETSAVE-3 B,
## NETSAVE-4 C). The frame takes the snapshot, as before: the chunks packed and turned into bytes (`chunk`), the
## map's regions as pixels (`map`), the player's records and world.json's parts as text (`json`, `world`); then
## `start` writes them all beside their places and moves them in at once (the commit), or drops them when a write
## failed, in a task of the engine's WorkerThreadPool on a PC, in the Android app and on a server (`can_thread`);
## in the browser (its build has no threads), on one core and with `threads_off` (the benchmark's «autosave, without
## its worker thread», tests) a step a call (`step`: a chunk, a region, world.json joined, its file written, the
## commit), as the frames of single player went since optimization row 9, or all at once (`run`). The task touches
## nothing but these files and its own members: what the store keeps of them (its chunks on disk, the good
## world.json) is set on the main thread once it is done (WorldStore.landed). One writer a store at a time: the
## owner `finish`es it before it starts another or reads the folder anew.

const TableLock := preload("res://src/shared/content/table_lock.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldText := preload("res://src/shared/world/world_text.gd")

enum {CHUNK, MAP, TEXT, JOIN, COMMIT}

## No task: every writer goes a step a call (the benchmark's case without the thread, tests).
static var threads_off := false

## The world's folder.
var dir: String
## Whether every write went well and the files were moved into place (once done).
var ok := true
## The chunks of the save (moved into place when `ok`), and the map's regions whose file could not be written (the
## map is not the world: those go again with a later save, the rest of the save is not dropped).
var chunks: Array[Vector2i] = []
var maps_failed: Array[Vector2i] = []
## The same for the regions of the map of the caves (CaveMap).
var caves_failed: Array[Vector3i] = []
## Whether world.json is part of the save.
var has_world := false
## world.json in place is one read whole or written by its store, then by this save (WorldStore.move_world_at).
var world_good := false
## Whether a task writes it (`start`).
var threaded := false
## The kind of the step taken last (`step`): CHUNK, MAP, TEXT, JOIN or COMMIT.
var last := -1
var _ops: Array = []
var _at := 0
var _beside := PackedStringArray()
var _world_text := ""
var _task := -1


## A save into `store`'s folder.
func _init(store) -> void:
	dir = store.dir
	world_good = store.world_good()


## Whether saves here may be written by a worker thread: the build has threads (not the browser), the device a
## second core.
static func can_thread() -> bool:
	return not threads_off and TableLock.threads()


## Chunk `key`'s record (WorldGen.pack), turned into bytes now: the task never reads the world.
func chunk(key: Vector2i, d: Dictionary) -> void:
	chunks.append(key)
	_ops.append([CHUNK, WorldStore.chunk_path_at(dir, key), var_to_bytes(d)])


## Region `key` of the explored map, its pixels (Minimap.save_region).
func map(key: Vector2i, data: PackedByteArray) -> void:
	_ops.append([MAP, WorldStore.map_path_at(dir, key), data, key])


## Region `key` (x, band, z) of the map of the caves, its pixels (CaveMap.save_region).
func cave(key: Vector3i, data: PackedByteArray) -> void:
	_ops.append([MAP, WorldStore.cave_path_at(dir, key), data, key])


## The file `name` of the world's folder, packed: `data` a Variant's bytes (var_to_bytes; WorldStore.read_var reads it).
func bytes(name: String, data: PackedByteArray) -> void:
	_ops.append([CHUNK, dir + "/" + name, data])


## The JSON file `name` (a player's record, the summary), as text now.
func json(name: String, d: Dictionary) -> void:
	text(name, JSON.stringify(d))


## The file `name` of the text `made`.
func text(name: String, made: String) -> void:
	_ops.append([TEXT, dir + "/" + name, made])


## world.json from its parts' texts (WorldText.texts_of), joined by the task, and the summary of `meta` after it.
func world(parts: Dictionary, meta: Dictionary) -> void:
	has_world = true
	_ops.append([JOIN, parts.duplicate()])
	_ops.append([TEXT, dir + "/" + WorldStore.WORLD, null])
	json(WorldStore.SUMMARY, WorldStore.summary_of(meta))


## Starts writing: in a task with `thread` when this device may (can_thread), else a step a call (`step`).
func start(thread: bool) -> void:
	_ops.append([COMMIT])
	threaded = thread and can_thread()
	if threaded:
		_task = WorkerThreadPool.add_task(run, false, "save")


## Whether the save is written and moved in (or dropped): the task ended, or the last step was taken.
func done() -> bool:
	if threaded:
		return WorkerThreadPool.is_task_completed(_task)
	return _at >= _ops.size()


## Waits for the task, or takes the steps left; then `ok` and the rest tell how it went.
func finish() -> void:
	if threaded:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		return
	run()


## Takes every step left (the task's body).
func run() -> void:
	while step():
		pass


## Takes the next step: one file written beside its place (or a region in its place), world.json joined, or the
## commit; after a failed write only the commit is left, which drops what was written. False when nothing is left.
func step() -> bool:
	if _at >= _ops.size():
		return false
	var op: Array = _ops[_at]
	_at += 1
	last = op[0]
	match last:
		CHUNK:
			if ok:
				ok = WorldStore.write_bytes_beside(op[1], op[2])
				if ok:
					_beside.append(op[1])
		MAP:
			if not WorldStore.write_map_at(op[1], op[2]):
				if op[3] is Vector3i:
					caves_failed.append(op[3])
				else:
					maps_failed.append(op[3])
		JOIN:
			if ok:
				_world_text = WorldText.joined(op[1])
		TEXT:
			if ok:
				ok = WorldStore.write_text_beside(op[1], _world_text if op[2] == null else op[2])
				if ok:
					_beside.append(op[1])
				if op[2] == null:
					_world_text = ""
		COMMIT:
			if ok:
				var moved: Array = WorldStore.move_all(dir, _beside, world_good)
				ok = moved[0]
				world_good = moved[1]
			else:
				WorldStore.drop_beside(_beside)
			_beside.clear()
			_ops.clear()
			_at = 0
			return false
	return true


func _notification(what: int) -> void:
	# A writer let go while its task runs (the game or server ends) waits for it: the task holds no reference to it.
	if what == NOTIFICATION_PREDELETE and threaded and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
