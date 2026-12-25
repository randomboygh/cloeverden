extends RefCounted
## The note a server of its own leaves for the games of this computer, beside the settings file it was started with: which
## world it plays, whose door is asked then (Knock), or why it could not start. The game finds by it a server that was
## left running, by itself or by the start scripts (ApartServer); one that crashed leaves a note and no door.

const WorldStore := preload("res://src/shared/world/world_store.gd")

## The note beside the settings a server is started with by default (Config.FILE); a test points it elsewhere.
static var path := beside("user://server.cfg")


## The note of a server started with the settings file `settings`; "" for a file outside the game's own folder.
static func beside(settings: String) -> String:
	return settings.get_basename() + "_run.json" if settings.begins_with("user://") else ""


## Writes the note of this process at `at`: {"world": the folder of the world it plays} or {"failed": why it did not start}.
static func write(at: String, d: Dictionary) -> void:
	if at != "":
		WorldStore.write_json_at(at, d.merged({"pid": OS.get_process_id()}))


static func read(at := path) -> Dictionary:
	return WorldStore.read_json_at(at)


## Takes the note at `at` away: this process's own, or whosesoever it is with `any`.
static func clear(at := path, any := true) -> void:
	if at != "" and FileAccess.file_exists(at) and (any or int(read(at).get("pid", 0)) == OS.get_process_id()):
		DirAccess.remove_absolute(at)
