extends SceneTree
## Parses every mod's YAML file under content/ and writes them to Content.PARSED (md5 of a
## file's text → its value, each file's path → that md5: an exported game looks its built-in
## files up by their paths; packed, Content.pack_parsed), which the game reads instead of parsing them at its start;
## and writes the list of the mods' files with the hash of each to ModFiles.LISTED, by
## which an exported game knows its built-in mods when a server's are others (decision
## 189: the browser and a phone hold the pictures and sounds only as imported).
## A 3D tree's or bush's volume.yaml is kept with its base64 values decoded (TreeVolumes.baked).
## And the list of the game's scripts, by which an exported game loads the rest of itself behind the main menu
## (script_order.gd).
## CI runs it before each export; a file edited after it is parsed by the game as before.
##     godot --headless --path . --script res://tools/content_cache.gd

const Content := preload("res://src/shared/content/content.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const ScriptOrder := preload("res://tools/script_order.gd")


func _init() -> void:
	var parsed := Content.parsed_cache()
	var volumes := []
	for path: String in _volumes(Content.ROOT, []):
		var key := FileAccess.get_file_as_string(path).md5_text()
		if parsed.has(key) and not key in volumes:
			parsed[key] = TreeVolumes.baked(parsed[key])
			volumes.append(key)
	var files := ModFiles.scan(ModFiles.BUILT_IN)
	var scripts := ScriptOrder.write()
	if not _write(Content.PARSED, Content.pack_parsed(parsed, volumes)) or not _write(ModFiles.LISTED, ModFiles.pack(files)) \
			or scripts < 0:
		quit(1)
		return
	print("%s: %d files parsed, %d volumes decoded, %d KB" % [Content.PARSED, parsed[Content.PATHS].size(),
		volumes.size(), FileAccess.get_size(Content.PARSED) >> 10])
	print("%d scripts in the order they load behind the main menu" % scripts)
	print("%s: %d files, %d KB, %s" % [ModFiles.LISTED, files.size(), ModFiles.total(files) >> 10, ModFiles.digest(files)])
	quit()


func _write(path: String, value: Variant) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("cannot write %s" % path)
		return false
	f.store_var(value)
	f.close()
	return true


func _volumes(dir: String, out: Array) -> Array:
	for f in DirAccess.get_files_at(dir):
		if f == "volume.yaml":
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_volumes(dir.path_join(d), out)
	return out
