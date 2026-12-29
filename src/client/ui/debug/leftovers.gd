extends RefCounted
## What lies in the player's folder (user://) that nothing will read again, cleared by the game itself: once a run, when
## the warm-up is over, by a task beside the game (clear). Never a thing of the player's: their saves, mods and settings
## are not looked at; the journal, the engine's logs and the mods of servers keep limits of their own (Journal, ModCache).
##
## - SHADERS, the engine's files of what it made of the shaders: their programs on a PC (Compatibility, 11-32 MB for all
##   the 3D ones, 2026-12-22), their code on a phone (Mobile, 7 MB). It names a file by a hash of the shader's code and
##   never deletes one, so every update left the changed shaders' there again. A PC's build knows the names of today's
##   (ShaderEntries.listed): the others go at any start.
## - Where the names are not known (the APK; a PC without OpenGL, which draws through ANGLE) all of them go, but only at
##   the first start since the shaders changed and once there is more than many versions' worth (MOST): the next start
##   makes those it needs anew, and says so (StartTimes.forget_shaders).
## - PIPELINES, the one file of what a phone's driver has built: the engine loads it whole at every start, adds to it
##   and writes it whole again, whatever is in it. It goes by the same rule. Without its folder the engine writes none
##   in this run (it would hold the old ones again); as it next starts it makes the folder.
## - PASSING, the game's own files on their way out or in: deleted within a second, or as their dialog closes, unless
##   the run was cut short; the last text shared as a file stays for the app it went to, till a start a day later.
##
## What went and what the engine keeps now is a line of the report («Analytics» → «System»).

const Journal := preload("res://src/shared/log/journal.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const ShaderEntries := preload("res://src/client/view/shaders/shader_entries.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")

const SELF := "res://src/client/ui/debug/leftovers.gd"
const USER := "user://"
const SHADERS := "shader_cache"
const PIPELINES := "vulkan"
## ModZip.COPY and PACKED, `mod_stage` (where versions before 0.6.2013 unpacked a mod), SavesFile.COPY and PACKED, WorldFile.STAGE, PhotoFile.SHOT, Benchmark.SAVE_DIR, Share.LENT
## (ui_test holds them together: to load those scripts here would make every start longer).
const PASSING := ["mod_import.zip", "mod_export.zip", "mod_stage", "saves_import.zip", "saves_export.zip", "world_import",
	"photo.png", "bench_save", "shared"]
## Bytes a cache may grow to where the names of today's files are not known: the shaders' code (Mobile), and what a driver
## has built of it (Compatibility's programs, a phone's pipelines). Far above what one version leaves: past it an update
## costs two long starts instead of one. At 16 MB for the code a phone where a few versions were played in a day had 35
## and paid so at every update (2026-12-24).
const MOST := 100 << 20
## Seconds since a file was written before it goes: two versions of the game played by turns do not each build their
## shaders at every start, and a zip another window of the game is busy with stays.
const DAY := 86400

## The line of the report, "" until the clearing is over.
static var line := ""
static var _begun := false
## The task clearing now (WorkerThreadPool), -1 for none.
static var _task := -1


## The warm-up is over; `changed`: this was the first start since the shaders changed (StartTimes.keep_shaders).
static func clear(changed: bool) -> void:
	if _begun:
		return
	_begun = true
	var run := Callable(load(SELF), "_run").bind(int(Time.get_unix_time_from_system()) - DAY, changed, MOST,
			Callable(load(SELF), "_over"))
	if TableLock.threads():
		_task = WorkerThreadPool.add_task(run, false, "leftovers")
	else:
		run.call()


## On the task; `over` is called on the main thread.
static func _run(before: int, changed: bool, most: int, over: Callable) -> void:
	var gone := clear_in(USER, ShaderEntries.listed(), before, changed, most)
	over.call_deferred(gone, "" if OS.has_feature("web") else _kept(USER))


static func _over(gone: Dictionary, kept: String) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if gone.anew:
		StartTimes.forget_shaders()
	var told := "nothing to clear"
	if gone.files > 0:
		told = "cleared %d files, %.1f MB%s" % [gone.files, gone.bytes / 1048576.0,
			", the next start builds the shaders anew" if gone.anew else ""]
		Journal.info("start", "files of earlier versions and of runs cut short: %s" % told)
	if kept != "":
		line = "Disk: %s; at this start %s" % [kept, told]


## Clears the folder `root` of what was written before `before` (Unix seconds). `list`: the names of today's shaders
## (ShaderEntries.listed), `most`: how much of them there may be without it. {"files", "bytes"} that went, "anew": the
## next start has shaders to make again.
static func clear_in(root: String, list: Dictionary, before: int, changed: bool, most: int) -> Dictionary:
	var gone := {"files": 0, "bytes": 0, "anew": false}
	var programs := root.path_join(ShaderEntries.CACHE.trim_prefix(USER))
	var shaders := root.path_join(SHADERS)
	if _fits(list, programs):
		_erase_shaders(programs, list.names, before, gone)
	elif changed and _size(shaders)[1] > most:
		_erase_shaders(shaders, [], before, gone)
		# None goes where all were written within a day: then the next start has nothing to make again.
		gone.anew = gone.files > 0
	var pipelines := root.path_join(PIPELINES)
	if changed and _size(pipelines)[1] > MOST:
		_erase(pipelines, gone)
		gone.anew = true
	for name: String in PASSING:
		if _older(root.path_join(name), before):
			_erase(root.path_join(name), gone)
	return gone


## Whether `list` names the files this device's engine makes: in the folder of one of the drivers met at least half of
## its names hold programs, not only the empty entry laid there.
static func _fits(list: Dictionary, programs: String) -> bool:
	if list.is_empty() or not DirAccess.dir_exists_absolute(programs):
		return false
	var empty := ShaderEntries.entry(list.version, list.variants).size()
	for driver in DirAccess.get_directories_at(programs):
		var dir := programs.path_join(driver)
		var built := Array(DirAccess.get_files_at(dir)).filter(func(file: String) -> bool:
			return file.trim_suffix(ShaderEntries.ENDING) in list.names and FileAccess.get_size(dir.path_join(file)) > empty)
		if built.size() * 2 >= list.names.size():
			return true
	return false


## Deletes the engine's files in `dir` and the folders in it but those of shaders `names`. The folders stay: the engine
## makes them only as it starts and may still write there.
static func _erase_shaders(dir: String, names: Array, before: int, gone: Dictionary) -> void:
	for d in DirAccess.get_directories_at(dir):
		_erase_shaders(dir.path_join(d), names, before, gone)
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(ShaderEntries.ENDING) and not file.trim_suffix(ShaderEntries.ENDING) in names \
				and _older(dir.path_join(file), before):
			_erase(dir.path_join(file), gone)


## Deletes the file or the folder `path` with all it holds; adds to `gone`.
static func _erase(path: String, gone: Dictionary) -> void:
	if DirAccess.dir_exists_absolute(path):
		for d in DirAccess.get_directories_at(path):
			_erase(path.path_join(d), gone)
		for file in DirAccess.get_files_at(path):
			_erase(path.path_join(file), gone)
		DirAccess.remove_absolute(path)
		return
	var bytes := FileAccess.get_size(path)
	if DirAccess.remove_absolute(path) == OK:
		gone.files += 1
		gone.bytes += bytes


## Whether there is a file or a folder `path` written before `before`.
static func _older(path: String, before: int) -> bool:
	var at := FileAccess.get_modified_time(path) if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path) else 0
	return at > 0 and at < before


## [files, bytes] in the folder `path`.
static func _size(path: String) -> Array:
	var out := [0, 0]
	if not DirAccess.dir_exists_absolute(path):
		return out
	for file in DirAccess.get_files_at(path):
		out[0] += 1
		out[1] += FileAccess.get_size(path.path_join(file))
	for d in DirAccess.get_directories_at(path):
		var inside := _size(path.path_join(d))
		out[0] += inside[0]
		out[1] += inside[1]
	return out


## What the engine keeps of the shaders in `root`.
static func _kept(root: String) -> String:
	var shaders := _size(root.path_join(SHADERS))
	var pipelines := _size(root.path_join(PIPELINES))
	return "shaders %.1f MB in %d files" % [shaders[1] / 1048576.0, shaders[0]] \
		+ (", the driver's pipelines %.1f MB" % (pipelines[1] / 1048576.0) if pipelines[0] > 0 else "")
