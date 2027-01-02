extends RefCounted
## The copies of buildings a player keeps (the build mode's copy tool, backlog 2з item 7; the user's pick 5В): a list
## kept on the device apart from every world (user://building_copies.json), so a copy taken in one world is laid in
## another; the newest first, at most MOST. Plain data each (Plans.copy_to_plain).

const Plans := preload("res://src/shared/game/plans/plans.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const PATH := "user://building_copies.json"
const MOST := 20


## The copies kept (Plans.capture's shape), the newest first; none when the file is missing or broken.
static func read(path := PATH) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Array:
		Journal.warn("build", "the copies of buildings could not be read: %s" % path)
		return out
	for d: Variant in parsed:
		var copy := Plans.copy_from_plain(d)
		if not copy.is_empty() and out.size() < MOST:
			out.append(copy)
	return out


## Keeps `copies` (the newest first, at most MOST of them).
static func write(copies: Array, path := PATH) -> void:
	var plain: Array = []
	for copy: Dictionary in copies.slice(0, MOST):
		plain.append(Plans.copy_to_plain(copy))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		Journal.warn("build", "the copies of buildings could not be written: %s" % path)
		return
	f.store_string(JSON.stringify(plain))


## The copies of the file at `file` and after them those of another such file, `bytes`, that are not here (a device's saves
## taken in, SavesFile), at most MOST, together as a file.
static func joined(file: String, bytes: PackedByteArray) -> PackedByteArray:
	var all: Array = []
	for text: String in [FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else "", bytes.get_string_from_utf8()]:
		var json := JSON.new()
		if json.parse(text) == OK and json.data is Array:
			for copy: Variant in json.data:
				if copy is Dictionary and not all.has(copy):
					all.append(copy)
	return JSON.stringify(all.slice(0, MOST)).to_utf8_buffer()
