extends RefCounted
## The system's own file dialog (DisplayServer.file_dialog_show: open or save one file),
## with a callback that is safe when the game quits. Godot's Android display server keeps
## the last dialog's callback until the display server itself is freed, after the scripts
## are gone (Main::cleanup → finalize_display, Godot 4.5.1): a lambda kept there frees its
## GDScript then and locks the mutex of the GDScript language already freed, a native crash
## on quitting after any pick (v0.5.1005). So the dialog is given a plain callable on this
## script (an object id and a name, nothing to free), and the caller's `done` waits in a
## static var, freed with the scripts.

const PATH := "res://src/client/ui/settings/system_file_dialog.gd"

## The caller's callbacks while a dialog is open.
static var _done := Callable()
static var _left := Callable()


## Opens the dialog: `save` asks where to write `file_name`, else one file is picked;
## `filters` as DisplayServer takes them ("*.zip;ZIP;application/zip"). `done(path: String)`
## gets the path chosen; `left()`, when given, is called when the dialog is left; `folder`, when
## given, is where it opens. On Android the path is one Godot makes of the file's address and
## a file the save dialog makes is deleted again (Godot 4.5.1): AndroidFiles reads and writes
## the shared storage there.
static func show(title: String, file_name: String, save: bool, filters: PackedStringArray, done: Callable,
		left := Callable(), folder := "") -> void:
	_done = done
	_left = left
	DisplayServer.file_dialog_show(title, folder, file_name, false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if save else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		filters, Callable(load(PATH), "_closed"))


## The dialog closed (deferred by the display server).
static func _closed(ok: bool, paths: PackedStringArray, _filter: int) -> void:
	var done := _done
	var left := _left
	_done = Callable()
	_left = Callable()
	if ok and not paths.is_empty():
		if done.is_valid():
			done.call(paths[0])
	elif left.is_valid():
		left.call()
