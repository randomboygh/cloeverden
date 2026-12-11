extends RefCounted
## The saves kept under a former name of the game, moved into today's folder as the game starts
## (docs/RENAMING.md). On PC `user://` is <the system's data folder>/`config/custom_user_dir_name`,
## which follows the game's name: after a rename the worlds, the settings and `server.cfg` lie in
## the former folder. Its files and folders go over into today's one (one already there stays, such
## as the logs the engine has just begun), then the former folder is deleted: the game no longer
## uses it. The browser keeps `/userfs` whatever the name and Android an app's own folder: nothing
## to move there. Called first thing by Main (a server from the terminal starts there too), before
## anything reads `user://`.

## The former folders, inside the system's data folder, newest first (tools/rename.py adds one).
const FORMER := ["godot/app_userdata/Survivium"]


## Moves what a former folder holds into `user://`; the number of files and folders moved, 0
## when there was none.
static func move() -> int:
	if OS.has_feature("web") or OS.has_feature("android"):
		return 0
	var here := OS.get_user_data_dir()
	var moved := 0
	for name: String in FORMER:
		var old := OS.get_data_dir().path_join(name)
		if old != here:
			moved += move_folder(old, here)
	return moved


## Moves what the folder `old` holds into the folder `here` and deletes `old`; the number of files
## and folders moved, 0 when `old` is not there.
static func move_folder(old: String, here: String) -> int:
	if not DirAccess.dir_exists_absolute(old):
		return 0
	var moved := _move_into(old, here)
	_remove(old)
	return moved


## Moves each entry of `from` into `to`: a whole folder when `to` has none of that name, else
## its entries one by one; a file `to` already has stays where it was.
static func _move_into(from: String, to: String) -> int:
	DirAccess.make_dir_recursive_absolute(to)
	var dir := DirAccess.open(from)
	if dir == null:
		return 0
	dir.include_hidden = true
	var moved := 0
	for f: String in dir.get_files():
		var dst := to.path_join(f)
		if not FileAccess.file_exists(dst) and DirAccess.rename_absolute(from.path_join(f), dst) == OK:
			moved += 1
	for d: String in dir.get_directories():
		var dst := to.path_join(d)
		if not DirAccess.dir_exists_absolute(dst):
			if DirAccess.rename_absolute(from.path_join(d), dst) == OK:
				moved += 1
				continue
		moved += _move_into(from.path_join(d), dst)
	return moved


## Deletes a folder with what is left in it.
static func _remove(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.include_hidden = true
	for f: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in dir.get_directories():
		_remove(path.path_join(d))
	DirAccess.remove_absolute(path)
