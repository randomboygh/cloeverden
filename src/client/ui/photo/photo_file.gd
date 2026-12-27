extends RefCounted
## Where the photo mode's pictures go (PhotoMode.shoot): a PNG named by the date and the time.
## In the browser the page downloads it; on Android it goes into the phone's Pictures/<the game>
## through MediaStore (AndroidFiles.to_pictures), where the gallery shows it; on a computer into
## the system's Pictures/<the game> (the game's own folder `photos` where there is none). save()
## answers with the line to tell the player and, on Android, the picture's address to share it.

const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const AndroidFiles := preload("res://src/client/ui/settings/android_files.gd")

## Where the PNG is written before Android takes it.
const SHOT := "user://photo.png"
## The folder of the game's own data a computer with no Pictures keeps them in.
const OWN := "photos"


## The picture's file name: the game and when it was taken, «cloeverden-2026-12-17-130422.png».
static func file_name() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%s-%04d-%02d-%02d-%02d%02d%02d.png" % [Protocol.game_name().to_lower(), t.year, t.month, t.day,
		t.hour, t.minute, t.second]


## Saves PNG `png` as `name`; [the line that tells the player where it went (or that it failed),
## the picture's address on Android (a Java Uri) or null].
static func save(png: PackedByteArray, name: String) -> Array:
	if png.is_empty():
		Journal.warn("ui", "photo: the picture could not be packed")
		return ["[photo_failed]", null]
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png, name, "image/png")
		Journal.info("ui", "photo: downloaded %s, %d bytes" % [name, png.size()])
		return ["[photo_downloaded]", null]
	if OS.has_feature("android"):
		if not _write(SHOT, png):
			return ["[photo_failed]", null]
		var uri: Variant = AndroidFiles.to_pictures(SHOT, Protocol.game_name(), name) if AndroidFiles.usable() else null
		DirAccess.remove_absolute(SHOT)
		if uri == null:
			return ["[photo_failed]", null]
		Journal.info("ui", "photo: saved %s to the gallery, %d bytes" % [name, png.size()])
		return [Lang.line("[photo_saved_to]", ["Pictures/%s" % Protocol.game_name()]), uri]
	var dir := folder()
	var path := dir.path_join(name)
	if DirAccess.make_dir_recursive_absolute(dir) != OK or not _write(path, png):
		return ["[photo_failed]", null]
	Journal.info("ui", "photo: saved %d bytes to %s" % [png.size(), path], true)
	return [Lang.line("[photo_saved_to]", [dir]), null]


## The folder a computer keeps the pictures in.
static func folder() -> String:
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures == "":
		return OS.get_user_data_dir().path_join(OWN)
	return pictures.path_join(Protocol.game_name())


static func _write(path: String, bytes: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		Journal.warn("ui", "photo: could not write the picture (%s)" % error_string(FileAccess.get_open_error()))
		return false
	f.store_buffer(bytes)
	f.close()
	return true
