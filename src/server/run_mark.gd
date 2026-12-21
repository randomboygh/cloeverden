extends RefCounted
## The mark «a run is going» in a world's save folder (backlog 2п item 2): written when a
## server opens the world, removed when it stops as it should (the terminal's `stop`, the
## window's «Остановить», the game closed). A mark found at the start means the run
## before ended otherwise: a crash, the process killed, the phone's app closed by the
## system; the server says so in its log and its window («прошлый запуск оборвался»).
## Whether the marked process still runs is not asked: on Linux the engine can ask only of
## its own children, and after a restart of the machine its number may be another's. The
## release's start scripts (assets/pc/run-server.sh, .bat) start a crashed server again;
## this mark tells what happened to the world.

const FILE := "running.json"

## The world's folder.
var dir := ""
## What the mark found at the start (begin): {} when the last run stopped as it should,
## else the mark of that run: "started" (date and time), "build" and "pid".
var found := {}


func _init(folder: String) -> void:
	dir = folder


## Reads the mark the last run left (found) and writes this run's. Nothing in an empty
## folder name (a world not saved).
func begin(build: String) -> Dictionary:
	found = {}
	if dir == "":
		return found
	var path := dir.path_join(FILE)
	if FileAccess.file_exists(path):
		var text := FileAccess.get_file_as_string(path)
		var old: Variant = JSON.parse_string(text)
		found = old if old is Dictionary else {}
		found["started"] = str(found.get("started", ""))
		found["build"] = str(found.get("build", ""))
		var pid := int(found.get("pid", 0)) if found.get("pid") is float else 0
		found["pid"] = pid
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"started": Time.get_datetime_string_from_system(false, true),
			"build": build, "pid": OS.get_process_id()}))
		f.close()
	return found


## The run stopped as it should: the mark goes (a mark of another process is left).
func end() -> void:
	if dir == "":
		return
	var path := dir.path_join(FILE)
	if not FileAccess.file_exists(path):
		return
	var mark: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if mark is Dictionary and mark.get("pid") is float and int(mark.pid) != OS.get_process_id():
		return
	DirAccess.remove_absolute(path)
	dir = ""
