extends SceneTree
## Writes the pictures canvases come painted with (tools/art/things/painting_art.gd) into their items'
## `canvas_picture` in the mod's data/items.yaml: the line replaced, or added after the record's
## `canvas_frames` (else `canvas_at` or `canvas_fringe`). Run after changing a picture (data only, no `--import`):
## godot --headless --path . --script res://tools/art/make_paintings.gd

const Items := preload("res://src/shared/content/items.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const PaintingArt := preload("res://tools/art/things/painting_art.gd")


func _init() -> void:
	var by_file := {}
	for id: String in Items.IDS:
		if not Picture.is_canvas(id):
			continue
		var text := PaintingArt.painting(id)
		if text == "":
			continue
		var path := _file_of(id.get_slice(":", 0), id.get_slice(":", 1))
		if path == "":
			printerr("no items.yaml holds %s" % id)
			continue
		by_file.get_or_add(path, {})[id.get_slice(":", 1)] = text
	for path: String in by_file:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		var out := PackedStringArray()
		var record := ""
		var pending := ""
		for line in lines:
			if line.begins_with("- id: "):
				if pending != "":
					printerr("%s: no canvas_frames, canvas_at or canvas_fringe in %s" % [path, record])
				record = line.substr(6).strip_edges()
				pending = by_file[path].get(record, "")
			if by_file[path].has(record) and line.begins_with("  canvas_picture:"):
				continue
			out.append(line)
			if pending != "" and (line.begins_with("  canvas_frames:") or (line.begins_with("  canvas_at:") or line.begins_with("  canvas_fringe:")) and not _has_frames(lines, record)):
				out.append("  canvas_picture: \"%s\"" % pending)
				print("wrote %s %s: %d letters" % [path, record, pending.length()])
				pending = ""
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("\n".join(out))
		f.close()
	quit(0)


## The items.yaml of mod `mod` with a record `name`, "" for none.
static func _file_of(mod: String, name: String) -> String:
	var root := "res://content/%s/" % mod
	for bundle in DirAccess.get_directories_at(root):
		var path := root + bundle + "/data/items.yaml"
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains("- id: %s\n" % name):
			return path
	return ""


## Whether record `record` of `lines` has a `canvas_frames` line.
static func _has_frames(lines: PackedStringArray, record: String) -> bool:
	var inside := false
	for line in lines:
		if line.begins_with("- id: "):
			inside = line.substr(6).strip_edges() == record
		elif inside and line.begins_with("  canvas_frames:"):
			return true
	return false
