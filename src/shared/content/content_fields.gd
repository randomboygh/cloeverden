extends "res://src/shared/content/content_schema.gd"
## The mods' data, part two (content.gd): a YAML file read (from the cache the build
## parsed, PARSED, or parsed now) and the fields of a record checked against its schema,
## converted to the engine's types and filled with their defaults; what is wrong goes
## into `problems`.

const Yaml := preload("res://src/shared/content/yaml.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
## The mods' YAML files parsed when the game was built (tools/content_cache.gd, run by CI
## before an export; not in git): md5 of a file's text → its value, packed in groups
## (pack_parsed). A file whose text is not in it (edited since, or no cache at all, as in
## the editor) is parsed as before.
const PARSED := "res://content_cache.bin"

## The mods built into the game.
const BUILT_IN := "res://content"
## Where the mods are read from (decision 186): in a game exported for a computer, the
## folder `content/` beside its program when it holds the core mod (the builds ship all
## the mods there as plain files; one's own mods are folders beside them, and an update
## replaces only the built-in ones); else, and in the editor, the browser and on a phone,
## the copy built in.
static var ROOT := find_root(OS.get_executable_path().get_base_dir(),
		OS.has_feature("template") and OS.has_feature("pc"))


## The mods' folder for a game whose program is in `exe_dir`: `exe_dir/content` when
## `beside` (an exported game on a computer) and it has `core/mod.yaml`, else BUILT_IN.
static func find_root(exe_dir: String, beside: bool) -> String:
	var dir := exe_dir.path_join("content")
	if beside and FileAccess.file_exists(dir.path_join("core/mod.yaml")):
		return dir
	return BUILT_IN


## Whether the mods are read from plain files beside the game (find_root), not from the
## copy built in: their pictures and sounds are then read from the files themselves.
static func beside() -> bool:
	return not ROOT.begins_with("res://")


## The files of a server's mods, played with in place of this game's own while the game is
## on that server (decision 189; Content.serve): a path inside content/ → the file that
## holds its bytes (this game's own file when it is the same, the built-in copy's, or one
## kept from a server, ModCache). Empty while the game plays with its own, unless one's
## own mods are laid over the game's (ModFiles.extra, a phone): then it is the table of
## those (`served_own`, `lay_own`). Every path of a mod's file stays `ROOT/…` as before
## and is looked up here when it is read (`real`), and the folders are listed from the
## table, so only the mods, bundles and records the server has are there.
static var served := {}
## `served` is the game's own files, not a server's.
static var served_own := true
## The hash that names the served set (ModFiles.digest), "" with the game's own files.
static var served_digest := ""
## The folders of `served`: a path inside content/ ("" the root) → [its folders, its files].
static var _served_dirs := {}


## Whether the game plays with a server's files (`served`).
static func serving() -> bool:
	return not served.is_empty() and not served_own


## While the game plays with its own files, reads them with one's own mods laid over
## (ModFiles.own_table), as they are now.
static func lay_own() -> void:
	if serving():
		return
	var t := ModFiles.own_table(ROOT)
	if t != served:
		served = t
		_list_served()


## The file that holds `path` (a path under ROOT): itself with the game's own mods, the
## one the served table names with a server's. A picture, a sound, phrases or a model a server's list
## lacks are the game's own (the engine dies on a picture that is not there, and a server may name
## few or none); what says what there is in the game (`_rules`) is the server's alone: "" then.
static func real(path: String) -> String:
	if served.is_empty() or not path.begins_with(ROOT + "/"):
		return path
	var rel := path.substr(ROOT.length() + 1)
	return served.get(rel, "" if served_own or _rules(rel) else path)


## Whether file `rel` (a path inside content/) says what there is in the game: a mod, a bundle, their records.
static func _rules(rel: String) -> bool:
	return rel.get_file() in ["mod.yaml", "bundle.yaml"] or rel.get_base_dir().get_file() == "data"


## Whether the server played on named file `path` itself (see `real`).
static func _is_served(path: String) -> bool:
	return served.has(_inside(path))


## Whether `path` is a plain file of the mods (a YAML: pictures and sounds are asked of
## Content.exists, which knows the imported ones).
static func file_exists(path: String) -> bool:
	var at := real(path)
	return at != "" and (FileAccess.file_exists(at) or built_has(at))


## The text of file `path` of the mods, "" when there is none.
static func text(path: String) -> String:
	var at := real(path)
	return FileAccess.get_file_as_string(at) if at != "" and FileAccess.file_exists(at) else ""


## The folders and the files in folder `dir` of the mods (ROOT or under it), by name.
static func dirs_at(dir: String) -> PackedStringArray:
	if served.is_empty():
		return DirAccess.get_directories_at(dir)
	return _served_dirs.get(_inside(dir), [PackedStringArray(), PackedStringArray()])[0]


static func files_at(dir: String) -> PackedStringArray:
	if served.is_empty():
		return DirAccess.get_files_at(dir)
	return _served_dirs.get(_inside(dir), [PackedStringArray(), PackedStringArray()])[1]


static func dir_exists(dir: String) -> bool:
	if served.is_empty():
		return DirAccess.dir_exists_absolute(dir)
	return _served_dirs.has(_inside(dir))


## `dir` (ROOT or a folder under it) as a path inside content/.
static func _inside(dir: String) -> String:
	return "" if dir == ROOT else dir.trim_prefix(ROOT + "/")


## Fills `_served_dirs` from the paths of `served`, each list sorted by name as a folder
## on disk is listed.
static func _list_served() -> void:
	_served_dirs = {}
	var folders := {}
	var files := {}
	for rel: String in served:
		var dir := rel.get_base_dir()
		if not files.has(dir):
			files[dir] = []
		files[dir].append(rel.get_file())
		while true:
			if not folders.has(dir):
				folders[dir] = {}
			if dir == "":
				break
			var up := dir.get_base_dir()
			if not folders.has(up):
				folders[up] = {}
			folders[up][dir.get_file()] = true
			dir = up
	for dir: String in folders:
		var d: Array = folders[dir].keys()
		d.sort()
		var f: Array = files.get(dir, [])
		f.sort()
		_served_dirs[dir] = [PackedStringArray(d), PackedStringArray(f)]
## The validator's mode: a soft reference to nothing is a problem too.
static var strict := false

## Problems found by the last load, "file: id.field: what".
static var problems: PackedStringArray = []
## The values of PARSED unpacked so far, md5 → value, and its PATHS: read on the first file (null until then, {} without
## one) and let go by release_parsed.
static var _parsed: Variant = null
## The groups of PARSED not unpacked yet (pack_parsed): name → [bytes it unpacks to, the packed bytes].
static var _shut := {}
## How many times PARSED was read from disk (_read), for the report and the tests.
static var parsed_reads := 0
## Whether PARSED is kept once read: so through the start, until release_parsed; after it a read (a hot reload,
## another language) lets it go again at the end of its frame.
static var _keep_parsed := true
## The key of PARSED that holds the md5 of each built-in file's text by its path (res://content/...): the files the
## build parsed, as they are in its pack.
const PATHS := "paths"
## Whether the built-in files are the build's own, unchanged since it parsed them (an exported game: its pack is
## read-only), so a file's value is looked up by its path (PATHS) without reading its text, which costs: the 3D
## trees' volume.yaml are some 60 MB of text, read and hashed in about a second on a phone.
static var built_parsed := OS.has_feature("template")
## How many files _read took from PARSED and how many it parsed, for the report.
static var cached_files := 0
static var parsed_files := 0


## Checks the fields `rec` writes against `schema`, converting values to their engine
## types (Color, Vector3, qualified ids), and fills in the others from `unwritten`
## (unwritten_in of the schema): a kind has some 130 fields and a record writes a dozen,
## so the defaults are laid in at once, not looked up field by field.
## A group's are checked the same way (`group`), its fields named `id.group.field`.
static func _check_fields(rec: Dictionary, schema: Dictionary, unwritten: Array, mod: String, file: String, id: String,
		group := false) -> void:
	for key in rec.keys():
		if not schema.has(key):
			if group or key != "id" and key != "title" and key != "mod" and key != "bundle":
				problems.append("%s: %s.%s: unknown field" % [file, id, key])
			continue
		if rec[key] == null:
			rec.erase(key)
			continue
		var spec: Dictionary = schema[key]
		if spec.type == "group":
			if rec[key] is Dictionary:
				rec[key] = rec[key].duplicate()
				_check_fields(rec[key], spec.fields, [unwritten[0][key], []], mod, file, "%s.%s" % [id, key], true)
			else:
				problems.append("%s: %s.%s: expected a mapping of its fields" % [file, id, key])
				rec.erase(key)
			continue
		var out := [null]
		var what := _convert(rec[key], spec, mod, out)
		if what != "":
			problems.append("%s: %s.%s: %s" % [file, id, key, what])
			rec[key] = spec.default if spec.has("default") else _zero(spec)
		else:
			rec[key] = out[0]
	for key: String in unwritten[1]:
		if not rec.has(key):
			problems.append("%s: %s.%s: missing" % [file, id, key])
			rec[key] = _zero(schema[key])
	rec.merge(unwritten[0])


## Converts `v` by `spec` into out[0]; returns what is wrong, or "".
static func _convert(v: Variant, spec: Dictionary, mod: String, out: Array) -> String:
	var type: String = spec.type
	match type:
		"bool":
			if not v is bool:
				return "expected true or false"
			out[0] = v
		"int":
			if not v is int:
				return "expected a whole number"
			out[0] = v
			return _bounds(v, spec)
		"float":
			if not (v is float or v is int):
				return "expected a number"
			out[0] = float(v)
			return _bounds(v, spec)
		"string":
			if not v is String:
				return "expected a string"
			out[0] = v
		"sound":
			# The name of a sound, kept as written: the client finds the record of that
			# name in the last loaded mod that has one (Sound.resolve), silence when none,
			# so a mod may name sounds no mod it requires gives.
			if not v is String:
				return "expected the name of a sound"
			out[0] = v
		"word":
			if not v is String or not v.is_valid_ascii_identifier() or v != v.to_lower():
				return "expected a lowercase word, like axe"
			out[0] = v
		"enum":
			if not v is String or not v in spec["values"]:
				return "expected one of %s" % ", ".join(spec["values"])
			out[0] = v
		"color":
			if not v is String or not Color.html_is_valid(v) or not v.begins_with("#"):
				return "expected a colour like \"#5a8f3c\""
			out[0] = Color.html(v)
		"vec3":
			if not v is Array or v.size() != 3:
				return "expected [x, y, z]"
			for n in v:
				if not (n is float or n is int):
					return "expected [x, y, z] of numbers"
			out[0] = Vector3(v[0], v[1], v[2])
		"list":
			if not v is Array:
				return "expected a list"
			if spec.has("len") and v.size() != spec.len:
				return "expected %d items" % spec.len
			if spec.has("least") and v.size() < spec.least:
				return "expected at least %d items" % spec.least
			var items := []
			var item_spec := spec.duplicate()
			item_spec.type = spec.of
			item_spec.erase("len")
			item_spec.erase("least")
			for n in v:
				var one := [null]
				var what := _convert(n, item_spec, mod, one)
				if what != "":
					return what
				items.append(one[0])
			out[0] = items
		"amounts":
			if not v is Dictionary or v.is_empty():
				return "expected a mapping of ids to how many, like {branch: 2}"
			var amounts := {}
			for k in v:
				if not k is String or k == "":
					return "expected ids as keys"
				if not v[k] is int or v[k] < 1:
					return "`%s`: expected a whole number of at least 1" % k
				if spec.get("of", "") == "word":
					if not k.is_valid_ascii_identifier() or k != k.to_lower():
						return "`%s`: expected a lowercase word, like fish" % k
					amounts[k] = v[k]
				else:
					amounts[qualify(k, mod)] = v[k]
			out[0] = amounts
		"shares":
			var named: bool = spec.has("keys")
			if not v is Dictionary or (v.is_empty() and named):
				return "expected a mapping of %s to shares 0..1, like {%s: 0.5}" % [", ".join(spec.keys), spec.keys[0]] if named \
					else "expected a mapping of ids to shares 0..1, like {oak: 0.5}"
			var shares := {}
			for k in v:
				if not k is String or k == "" or (named and not k in spec.keys):
					return "`%s`: expected one of %s" % [k, ", ".join(spec.keys)] if named else "expected ids as keys"
				if not (v[k] is float or v[k] is int) or v[k] < 0.0 or v[k] > 1.0:
					return "`%s`: expected a share from 0 to 1" % k
				shares[k if named else qualify(k, mod)] = float(v[k])
			out[0] = shares
		"colors":
			if not v is Dictionary:
				return "expected a mapping of %s to colours, like {%s: \"#e8e0c8\"}" % [", ".join(spec.keys), spec.keys[0]]
			var colors := {}
			for k in v:
				if not k is String or not k in spec.keys:
					return "`%s`: expected one of %s" % [k, ", ".join(spec.keys)]
				if not v[k] is String or not Color.html_is_valid(v[k]) or not v[k].begins_with("#"):
					return "`%s`: expected a colour like \"#5a8f3c\"" % k
				colors[k] = Color.html(v[k])
			out[0] = colors
		"map":
			# A mapping of words (or letters) to values of type `of` (with `item_of`: lists of that).
			if not v is Dictionary:
				return "expected a mapping, like {wall: materials:planks}"
			var mapped := {}
			var value_spec := spec.duplicate()
			value_spec.type = spec.of
			value_spec.erase("of")
			if spec.has("item_of"):
				value_spec.of = spec.item_of
				value_spec.erase("item_of")
			for k in v:
				if not k is String or k == "":
					return "expected words as keys"
				var one := [null]
				var what := _convert(v[k], value_spec, mod, one)
				if what != "":
					return "`%s`: %s" % [k, what]
				mapped[k] = one[0]
			out[0] = mapped
		"layers":
			# Layers of rows of letters (a ready blueprint's): a list of lists of strings, each row `width` long.
			if not v is Array:
				return "expected a list of layers, like [[\"AA\", \"AA\"]]"
			var layers := []
			for layer in v:
				if not layer is Array:
					return "expected each layer as a list of rows"
				for row in layer:
					if not row is String:
						return "expected each row as a string of letters"
				layers.append(layer.duplicate())
			out[0] = layers
		"entries":
			if not v is Array:
				return "expected a list of mappings, like [{%s}]" % ", ".join(spec.fields.keys().map(func(k: String) -> String: return k + ": …"))
			var entries := []
			for i in v.size():
				if not v[i] is Dictionary:
					return "entry %d: expected a mapping" % (i + 1)
				var e: Dictionary = v[i].duplicate()
				var what := _entry(e, spec.fields, mod)
				if what != "":
					return "entry %d: %s" % [i + 1, what]
				entries.append(e)
			out[0] = entries
		_:
			if type.begins_with("ref:"):
				if not v is String or v == "":
					return "expected an id"
				out[0] = qualify(v, mod)
			else:
				return "unknown type %s in the schema" % type
	return ""


## Checks entry `e` of an `entries` field against `fields` like a record's fields (see
## _check_fields), converting its values and filling in defaults (one written out, as the editor
## writes a copy, is right as it is: an empty reference is none); returns what is wrong, or "".
static func _entry(e: Dictionary, fields: Dictionary, mod: String) -> String:
	for key: Variant in e:
		if not fields.has(key):
			return "`%s`: unknown field" % key
	for key: String in fields:
		var spec: Dictionary = fields[key]
		if not e.has(key) or e[key] == null:
			if not spec.has("default"):
				return "`%s`: missing" % key
			e[key] = spec.default
			continue
		if spec.has("default") and typeof(e[key]) == typeof(spec.default) and e[key] == spec.default:
			continue
		var one := [null]
		var what := _convert(e[key], spec, mod, one)
		if what != "":
			return "`%s`: %s" % [key, what]
		e[key] = one[0]
	return ""


static func _bounds(v: Variant, spec: Dictionary) -> String:
	if spec.has("min") and v < spec.min:
		return "must be at least %s" % spec.min
	if spec.has("max") and v > spec.max:
		return "must be at most %s" % spec.max
	return ""


## A harmless stand-in for a missing or broken value, so the game can go on.
static func _zero(spec: Dictionary) -> Variant:
	match spec.type:
		"bool":
			return false
		"int":
			return int(spec.get("min", 0))
		"float":
			return float(spec.get("min", 0.0))
		"enum":
			return spec["values"][0]
		"color":
			return Color.MAGENTA
		"vec3":
			return Vector3.ZERO
		"amounts", "shares", "colors", "map":
			return {}
		"entries", "layers":
			return []
		"list":
			var items := []
			var item_spec := spec.duplicate()
			item_spec.type = spec.of
			for i in spec.get("len", spec.get("least", 0)):
				items.append(_zero(item_spec))
			return items
	return ""


static func _broken(r: Dictionary, kind: String, key: String, of: String, ref: String, soft: bool) -> void:
	if not soft or strict:
		problems.append("%s/data/%s.yaml: %s.%s: no %s `%s`" % [r.bundle, kind, r.id, key, of, ref])


## The value of YAML file `path` of the mods, from PARSED when the build has it there (a big file, the 3D trees'
## volume.yaml, costs seconds on a phone to parse): null with a problem when it is missing or malformed.
static func parsed(path: String) -> Variant:
	return _read(path)


## Whether an exported game's pack leaves built-in file `at` out (the web's volume.yaml and languages,
## export_presets.cfg's exclude_filter) but PARSED holds its value by its path: it is there as far as a read goes.
static func built_has(at: String) -> bool:
	if not built_parsed or not at.begins_with(BUILT_IN + "/"):
		return false
	_load_parsed()
	return _parsed.get(PATHS, {}).has(at)


static func _load_parsed() -> void:
	if _parsed != null:
		return
	var c := FileAccess.open(PARSED, FileAccess.READ)
	parsed_reads += 1
	if not _keep_parsed:
		_release_later()
	_take_parsed(c.get_var() if c != null else null)


## Takes `packed` (pack_parsed) as PARSED's; without it, or with what is no such thing, every file is parsed now.
static func _take_parsed(packed: Variant) -> void:
	_parsed = {}
	_shut = {}
	var paths: Variant = _unpacked(packed.get(PATHS)) if packed is Dictionary else null
	if paths is Dictionary:
		_parsed[PATHS] = paths
		_shut = packed
		_shut.erase(PATHS)


static func _read(path: String) -> Variant:
	var at := real(path)
	_load_parsed()
	if built_parsed and at.begins_with(BUILT_IN + "/"):
		var known: String = _parsed.get(PATHS, {}).get(at, "")
		if known != "" and _in_parsed(known, at):
			return _cached(known)
	var f := FileAccess.open(at, FileAccess.READ) if at != "" else null
	if f == null:
		problems.append("%s: cannot read" % path.trim_prefix(ROOT + "/"))
		return null
	var text := f.get_as_text()
	if not _parsed.is_empty():
		var key := text.md5_text()
		if _in_parsed(key, at):
			return _cached(key)
	parsed_files += 1
	return parse_text(text, path.trim_prefix(ROOT + "/"))


## Lets PARSED go: memory held for nothing once the start has read the records, the phrases and the 3D trees' volumes
## (TreeVolumes, a server of its own once its world is open). A later read (a hot reload, another language) reads it
## from disk again and lets it go at the end of that frame.
static func release_parsed() -> void:
	_keep_parsed = false
	_parsed = null
	_shut = {}


static func _release_later() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not tree.process_frame.is_connected(release_parsed):
		tree.process_frame.connect(release_parsed, CONNECT_ONE_SHOT)


## Whether PARSED holds a value under `key`, the md5 of file `at`'s text; unpacks the group that `at` is in.
static func _in_parsed(key: String, at: String) -> bool:
	var group := _group_of(at)
	if _shut.has(group):
		var values: Variant = _unpacked(_shut[group])
		_shut.erase(group)
		if values is Dictionary:
			_parsed.merge(values)
	return _parsed.has(key) or _shut.has(key)


## The value PARSED holds under `key`: a copy, as its records are changed by who reads them (ids qualified...). One that
## lies alone (a 3D tree's volume, megabytes read once) is unpacked for the reader and not kept.
static func _cached(key: String) -> Variant:
	cached_files += 1
	if _shut.has(key):
		return _unpacked(_shut[key])
	var v: Variant = _parsed[key]
	return v.duplicate(true) if v is Dictionary or v is Array else v


## The group of PARSED that file `path` lies in: its language's for a file of phrases, else "rest".
static func _group_of(path: String) -> String:
	return "lang/" + path.get_file().get_basename() if path.get_base_dir().get_file() == "lang" else "rest"


## `parsed` (parsed_cache) as PARSED is written: PATHS, a group of values for each language and one for the rest
## (_group_of), and the values of `alone` by their own md5, each packed. A start unpacks what it reads: the records and
## two languages of ten, and one 3D tree's volume at a time.
static func pack_parsed(parsed: Dictionary, alone: Array) -> Dictionary:
	var groups := {}
	for path: String in parsed[PATHS]:
		var key: String = parsed[PATHS][path]
		if key in alone:
			continue
		var group := _group_of(path)
		if not groups.has(group):
			groups[group] = {}
		groups[group][key] = parsed[key]
	var out := {PATHS: _packed(parsed[PATHS])}
	for group: String in groups:
		out[group] = _packed(groups[group])
	for key: String in alone:
		out[key] = _packed(parsed[key])
	return out


## `value` packed: [the bytes it unpacks to, the packed bytes].
static func _packed(value: Variant) -> Array:
	var bytes := var_to_bytes(value)
	return [bytes.size(), bytes.compress(FileAccess.COMPRESSION_ZSTD)]


static func _unpacked(packed: Variant) -> Variant:
	if not packed is Array:
		return null
	return bytes_to_var((packed[1] as PackedByteArray).decompress(packed[0], FileAccess.COMPRESSION_ZSTD))


## Every YAML file under content/ parsed, for PARSED: md5 of its text → its value, and under PATHS each file's path
## → that md5; a malformed file is left out (the game parses it and reports it).
static func parsed_cache() -> Dictionary:
	var out := {}
	var paths := {}
	var files := []
	_yaml_files(ROOT, files)
	for path: String in files:
		var text := FileAccess.get_file_as_string(path)
		var had := problems.size()
		var value: Variant = parse_text(text, path.trim_prefix(ROOT + "/"))
		if problems.size() > had:
			problems.resize(had)
			continue
		out[text.md5_text()] = value
		paths[path] = text.md5_text()
	out[PATHS] = paths
	return out


static func _yaml_files(dir: String, files: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".yaml"):
			files.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_yaml_files(dir.path_join(d), files)


## The value of YAML `text` (of `file`, for the problem), null with a problem when malformed.
static func parse_text(text: String, file: String) -> Variant:
	var yaml := Yaml.new()
	var value: Variant = yaml.parse(text, file)
	if yaml.error != "":
		problems.append(yaml.error)
		return null
	return value
