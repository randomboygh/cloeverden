extends RefCounted
## The copies a server keeps of its world (2п item 3, decision 227): each a folder of the world's own BACKUPS, named by when
## it was made (UTC), with the world's files as they lie in its folder (`paths`: world.json, the changed chunks, the players'
## records, who may come in) and NOTE beside them, which says when, why and of which day it is. The explored map is not in
## it: that is a player's memory of the land, not the world, and stays as it is when the world goes back.
##
## ServerStore makes them (`update`, `wants`): the files are copied by a worker thread between two saves, so a copy is one
## save whole and no tick waits for it; no save is written meanwhile, and one that must be (a stop) cuts the copying off
## (`stop`). `due` says when: as the server starts, or once the newest is `every` hours old, and never of a world nobody has
## been in since. A copy is made in a folder ending with HALF and takes its name when whole; only then the oldest past `keep` go.
##
## `restore` lays the files of a copy out in the world's folder RESTORED and has them take their places in one go
## (WorldStore.mend, which ends that too where the process was stopped in the middle). The world must be played by nobody
## then: ServerMain.restore puts the players out first and copies the world as it is before.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")

const NOTE := "backup.json"
const HALF := ".tmp"
## Why one was made (NOTE's "why"): by the schedule, the host asked, before the world went back to another.
const PLANNED := "planned"
const ASKED := "asked"
const BEFORE := "before"
## `every`: none are made by themselves; one at each start; else the hours between two.
const OFF := -1.0
const AT_START := 0.0
## Seconds between two of those made as the server starts (one that crashes again and again would push the good ones out),
## and before another try after one failed.
const SOONEST := 600
## Seconds between two looks whether one is due.
const LOOK_EVERY := 5.0

var dir: String
## As Config has them (backup_every, backup_keep).
var every := 24.0
var keep := 7
## Says a line in the server's log.
var report := Callable()
## The copies there are, the newest first: {"name", "at" (Unix time), "why", "day", "ran", "size"}.
var list: Array[Dictionary] = []
## Why one is to be made now, "" when none is; it stays until one is made or fails.
var wanted := ""
var _starts := true
## From when on `every` is counted where there is no copy yet; no try before `_not_before`; when `due` looks next (msec).
var _since := 0
var _not_before := 0
var _look_at := 0
var _task := -1
var _copying := false
var _stopped := false
var _ok := false
var _note := {}
var _paths := PackedStringArray()
var _gone: Array[String] = []


## The copies of the world in folder `world`; `new_world`: it has no save yet.
func _init(world: String, new_world := false) -> void:
	dir = world
	list = listed(world)
	_starts = not new_world
	if new_world:
		_since = _now()


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


# --- When ------------------------------------------------------------------------

## Whether one is to be made now; `ran`: the seconds the world has been played (Clock.ran).
func wants(ran: float) -> bool:
	if wanted == "" and Time.get_ticks_msec() >= _look_at:
		_look_at = Time.get_ticks_msec() + int(LOOK_EVERY * 1000.0)
		if due(ran, _now()):
			wanted = PLANNED
		_starts = false
	return wanted != ""


## Whether the schedule asks for one at `now` (Unix time) of the world played `ran` seconds.
func due(ran: float, now: int) -> bool:
	if every < 0.0 or now < _not_before:
		return false
	var last := _since
	if not list.is_empty():
		if is_equal_approx(list[0].ran, snappedf(ran, 0.01)):
			return false
		last = list[0].at
	# A clock put back must not stop them for as long.
	if every == AT_START:
		return _starts and (now - last >= SOONEST or now < last)
	return now - last >= every * 3600.0 or now < last


## The host asks for one now; false while one is being made or waits.
func ask() -> bool:
	if busy():
		return false
	wanted = ASKED
	return true


## Whether one is being made or is to be.
func busy() -> bool:
	return _copying or wanted != ""


func copying() -> bool:
	return _copying


# --- Making one --------------------------------------------------------------------

## Starts copying the world as it lies on the disk, why by `wanted`; `meta` its world.json. By a worker thread, or at once
## where there is none or `thread` is off.
func begin(meta: Dictionary, thread := true) -> void:
	var sky: Dictionary = meta.sky if meta.get("sky") is Dictionary else {}
	var at := _now()
	while DirAccess.dir_exists_absolute(_at(name_of(at))) or not list.is_empty() and list.any(func(b: Dictionary) -> bool: return b.at == at):
		at += 1
	_note = {"name": name_of(at), "at": at, "why": wanted if wanted != "" else ASKED, "day": int(sky.get("day", 1)),
		"ran": snappedf(float(sky.get("ran", 0.0)), 0.01), "size": 0}
	_paths = paths(dir)
	_gone.clear()
	for b in list.slice(maxi(keep, 1) - 1):
		_gone.append(b.name)
	_ok = false
	_stopped = false
	_copying = true
	if thread and TableLock.threads():
		_task = WorkerThreadPool.add_task(_copy, false, "world backup")
	else:
		_copy()
		update()


## Ends the copying once it is done.
func update() -> void:
	if not _copying or _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return
	_wait()
	if _stopped:
		return
	if not _ok:
		give_up()
		return
	wanted = ""
	list = list.filter(func(b: Dictionary) -> bool: return not b.name in _gone)
	list.push_front(_note)
	_say("copy of the world made: %s, %s, %d kept" % [_note.name, String.humanize_size(_note.size), list.size()])


## The world could not be saved or copied: the schedule tries again later.
func give_up() -> void:
	wanted = ""
	_not_before = _now() + SOONEST
	_say("the copy of the world could not be made: is there room on the disk?")


## Cuts the copying off: a save must be written. It is made anew after that (`wanted` stays).
func stop() -> void:
	if _copying:
		_stopped = true
		_wait()


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_copying = false


## Copies the files and takes away the copies past `keep` (a worker thread's task: files and its own members alone).
func _copy() -> void:
	var half := _at(_note.name) + HALF
	_clean()
	var size := _copy_files(dir, half, _paths)
	_note.size = size
	_ok = size >= 0 and not _stopped and WorldStore.write_json_at(half + "/" + NOTE, _note) \
		and DirAccess.rename_absolute(half, _at(_note.name)) == OK
	if not _ok:
		WorldStore.erase_dir(half)
		return
	for name in _gone:
		WorldStore.erase_dir(_at(name))


## Copies files `names` of folder `from` into folder `to`; their bytes, -1 when one could not be or it was cut off.
func _copy_files(from: String, to: String, names: PackedStringArray) -> int:
	var size := 0
	for part: String in ["/chunks", "/" + WorldStore.PLAYERS]:
		if DirAccess.make_dir_recursive_absolute(to + part) != OK:
			return -1
	for name in names:
		if _stopped:
			return -1
		var bytes := FileAccess.get_file_as_bytes(from + "/" + name)
		if bytes.is_empty() and FileAccess.file_exists(from + "/" + name):
			# A file with nothing in it is none to whoever reads it.
			continue
		var f := FileAccess.open(to + "/" + name, FileAccess.WRITE) if not bytes.is_empty() else null
		if f == null or not f.store_buffer(bytes):
			return -1
		f.flush()
		if f.get_error() != OK:
			return -1
		size += bytes.size()
	return size


## Takes away what a copying cut off with the process left.
func _clean() -> void:
	var at := dir + "/" + WorldStore.BACKUPS
	for d in DirAccess.get_directories_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
		if d.ends_with(HALF):
			WorldStore.erase_dir(at + "/" + d)


# --- Going back ----------------------------------------------------------------------

## Puts copy `name` in the place of the world, whose files nobody writes now; who may come in stays as it is, so nobody put
## out since is let in again. False when the copy could not be laid out: the world is as it was then.
func restore(name: String) -> bool:
	stop()
	var stage := dir + "/" + WorldStore.RESTORED
	WorldStore.erase_dir(stage)
	var names := paths(_at(name))
	var kept := names.find(WorldStore.ACCESS)
	if kept >= 0 and not WorldStore.read_json_at(dir + "/" + WorldStore.ACCESS).is_empty():
		names.remove_at(kept)
	_stopped = false
	if not WorldStore.WORLD in names or _copy_files(_at(name), stage, names) < 0 \
			or not WorldStore.write_json_at(stage + "/" + WorldStore.READY, {"from": name}):
		WorldStore.erase_dir(stage)
		return false
	WorldStore.mend(dir)
	return true


## The world.json of copy `name`, as WorldStore.read_world says it.
func read(name: String) -> Dictionary:
	return WorldStore.read_world(_at(name))


## The copy the host means by `said`: its number in the list from 1, the newest, or its name; "" for none.
func find(said: String) -> String:
	if said.is_valid_int() and int(said) >= 1 and int(said) <= list.size():
		return list[int(said) - 1].name
	return said if list.any(func(b: Dictionary) -> bool: return b.name == said) else ""


# --- The files --------------------------------------------------------------------------

func _at(name: String) -> String:
	return "%s/%s/%s" % [dir, WorldStore.BACKUPS, name]


## The name of a copy made at Unix time `at`.
static func name_of(at: int) -> String:
	return Time.get_datetime_string_from_unix_time(at).replace("T", "_").replace(":", "-")


## The files of the world in folder `world` that a copy holds, by their paths in it.
static func paths(world: String) -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in [WorldStore.WORLD, WorldStore.ACCESS]:
		if FileAccess.file_exists(world + "/" + name):
			out.append(name)
	for part: Array in [["chunks", ".bin"], [WorldStore.PLAYERS, ".json"]]:
		var at: String = world + "/" + part[0]
		for f in DirAccess.get_files_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
			if f.ends_with(part[1]):
				out.append(part[0] + "/" + f)
	return out


## The copies in the folder of world `world`, the newest first (`list`).
static func listed(world: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := world + "/" + WorldStore.BACKUPS
	for name in DirAccess.get_directories_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
		var d := WorldStore.read_json_at("%s/%s/%s" % [at, name, NOTE])
		if name.ends_with(HALF) or not d.get("at") is float:
			continue
		out.append({"name": name, "at": int(d.at), "why": str(d.get("why", ASKED)), "day": _number(d.get("day")),
			"ran": float(d.ran) if d.get("ran") is float else -1.0, "size": _number(d.get("size"))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return out


static func _number(v: Variant) -> int:
	return int(v) if v is float else 0


## How the copies stand, for the server's window (BackupsPage).
func told() -> Dictionary:
	return {"every": every, "keep": keep, "busy": busy(), "list": list}


## The copies in words, for the terminal (the command `backups`).
func words() -> PackedStringArray:
	if list.is_empty():
		return PackedStringArray(["no copies of this world yet; backup makes one"])
	var out := PackedStringArray(["copies of this world, the newest first (UTC); restore <number> puts the world back to one:"])
	for i in list.size():
		var b := list[i]
		out.append("  %d. %s, day %d, %s%s" % [i + 1, b.name, b.day, String.humanize_size(b.size),
			{ASKED: ", made by hand", BEFORE: ", before the world went back"}.get(b.why, "")])
	return out


func _say(text: String) -> void:
	if report.is_valid():
		report.call(text)
	else:
		Journal.info("save", text, true)


func _notification(what: int) -> void:
	# One let go while its task runs waits for it: the task holds no reference to it.
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		_stopped = true
		WorkerThreadPool.wait_for_task_completion(_task)
