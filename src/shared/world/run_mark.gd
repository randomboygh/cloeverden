extends RefCounted
## The mark «a run is going» in a world's save folder (backlog 2п item 2): written by whoever plays the world, removed
## when they stop as they should (the terminal's `stop`, the window's «Остановить», the game closed or gone to another
## world). A mark found at the start means the run before ended otherwise: a crash, the process killed, the phone's app
## closed by the system; a server says so in its log and its window («прошлый запуск оборвался»). The release's start
## scripts (assets/pc/run-server.sh, .bat) start a crashed server again; this mark tells what happened to the world.
## Whether the one who wrote it still plays the world the mark alone cannot say: on Linux the engine can ask only of its
## own children, and after a restart of the machine a process's number may be another's. So it names the door of that
## process (`port` and `word`: Door), which is asked (Knock; 2ю item 5). A server of its own writes its mark again every
## little while (`touch`): one too busy to answer is told by it from one long gone.

const FILE := "running.json"

## The world's folder.
var dir := ""
## What the mark found at the start (begin): {} when the last run stopped as it should,
## else the mark of that run: "started" (date and time), "build" and "pid".
var found := {}
var _text := ""


func _init(folder: String) -> void:
	dir = folder


## Reads the mark the last run left (found) and writes this run's, with what `more` says of it. Nothing in an empty
## folder name (a world not saved).
func begin(build: String, more := {}) -> Dictionary:
	found = {}
	if dir == "":
		return found
	if FileAccess.file_exists(dir.path_join(FILE)):
		var old := read(dir)
		found = {"started": str(old.get("started", "")), "build": str(old.get("build", "")),
			"pid": int(old.pid) if old.get("pid") is float else 0}
	DirAccess.make_dir_recursive_absolute(dir)
	var mark := {"started": Time.get_datetime_string_from_system(false, true), "build": build, "pid": OS.get_process_id()}
	mark.merge(more, true)
	_text = JSON.stringify(mark)
	touch()
	return found


## Writes this run's mark, once more after `begin`.
func touch() -> void:
	if dir == "" or _text == "":
		return
	var path := dir.path_join(FILE)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	# The door's word is for the programs of this account alone.
	FileAccess.set_unix_permissions(path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	f.store_string(_text)
	f.close()


## The run stopped as it should: the mark goes (one that another run wrote over it is left), and with it the folder of a
## new world nothing was saved into.
func end() -> void:
	if dir == "":
		return
	var path := dir.path_join(FILE)
	if FileAccess.file_exists(path):
		if FileAccess.get_file_as_string(path) != _text:
			return
		DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(dir) and DirAccess.get_files_at(dir).is_empty() and DirAccess.get_directories_at(dir).is_empty():
		DirAccess.remove_absolute(dir)
	dir = ""


## The mark in the world's folder `at`, {} for none or one that cannot be read.
static func read(at: String) -> Dictionary:
	var path := at.path_join(FILE)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


## Seconds since the mark in folder `at` was written last, INF for none.
static func age(at: String) -> float:
	var path := at.path_join(FILE)
	if not FileAccess.file_exists(path):
		return INF
	return absf(Time.get_unix_time_from_system() - FileAccess.get_modified_time(path))
