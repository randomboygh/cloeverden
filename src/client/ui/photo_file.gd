extends RefCounted
## Where the photo mode's pictures go (PhotoMode.shoot): a PNG named by the date and the time.
## In the browser the page downloads it; on Android it goes into the phone's Pictures/<the game>
## through MediaStore (AndroidFiles.to_pictures), where the gallery shows it; on a computer into
## the system's Pictures/<the game> (the game's own folder `photos` where there is none). save()
## answers with the line to tell the player.

const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const AndroidFiles := preload("res://src/client/ui/android_files.gd")

## Where the PNG is written before Android takes it.
const SHOT := "user://photo.png"
## The folder of the game's own data a computer with no Pictures keeps them in.
const OWN := "photos"


## The picture's file name: the game and when it was taken, «cloeverden-2026-12-17-130422.png».
static func file_name() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%s-%04d-%02d-%02d-%02d%02d%02d.png" % [Protocol.game_name().to_lower(), t.year, t.month, t.day,
		t.hour, t.minute, t.second]


## Saves picture `img`; the line that tells the player where it went (or that it failed).
static func save(img: Image) -> String:
	var name := file_name()
	var png := img.save_png_to_buffer()
	if png.is_empty():
		Journal.warn("ui", "photo: the picture could not be packed")
		return "[photo_failed]"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png, name, "image/png")
		Journal.info("ui", "photo: downloaded %s, %d bytes" % [name, png.size()])
		return "[photo_downloaded]"
	if OS.has_feature("android"):
		if not _write(SHOT, png):
			return "[photo_failed]"
		var ok := AndroidFiles.usable() and AndroidFiles.to_pictures(SHOT, Protocol.game_name(), name)
		DirAccess.remove_absolute(SHOT)
		if not ok:
			return "[photo_failed]"
		Journal.info("ui", "photo: saved %s to the gallery, %d bytes" % [name, png.size()])
		return Lang.line("[photo_saved_to]", ["Pictures/%s" % Protocol.game_name()])
	var dir := folder()
	var path := dir.path_join(name)
	if DirAccess.make_dir_recursive_absolute(dir) != OK or not _write(path, png):
		return "[photo_failed]"
	Journal.info("ui", "photo: saved %d bytes to %s" % [png.size(), path], true)
	return Lang.line("[photo_saved_to]", [dir])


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
