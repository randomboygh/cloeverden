extends "res://src/shared/content/content_mods.gd"
## Mods, their bundles and their data files. A mod is a folder under `content/` with
## `mod.yaml`; what it adds comes in bundles, a folder per thing (`content/animals/wolf/`
## with `bundle.yaml`), each with its own `data/<kind>.yaml` (materials, items, creatures,
## trees, bushes, recipes, plants, sounds, starts, eras, skills) and its pictures, models, textures and sounds
## beside them (`sprites/`, `models/`, `icons/`, `textures/`, `sounds/`: a sound's files are
## `<name>.wav`, or `<name>_1.wav` ... for its variants; what a bundle lacks is looked for in
## the mod's `common/`, see `asset`). A mod without bundle folders is one bundle with its
## files at its root. A bundle's id is `mod/bundle` (`animals/wolf`), or the mod's id for a
## mod of one bundle (`plants`). Records are namespaced by the mod whatever bundle holds
## them: `wolf` in `animals/wolf` is `animals:wolf`, and a reference without a namespace
## means the mod of the file it is written in (a patch of another mod's record too). A
## later bundle may replace a record of an earlier one by id when
## it says so (`replaces: true`; the same id again without it is a problem), or patch it:
## a record with `patch: true` changes only the fields it gives, and a key with a `+` at
## the end (`diet+: [plants]`, `needs+: {materials:cord: 1}`) adds to a list or an
## amounts field instead of replacing it. Every record may have the COMMON fields
## (`description`, `tags`, `provisional`) besides those of its kind.
##
## What a bundle depends on is read from its records: a reference to a record of another
## bundle (`needs: {materials:clay: 2}`) makes that bundle load first, and when the field
## is hard (the schema's default) and no bundle of the set has the record, the bundle is
## left out with the one that has it as the reason (`dropped`), so a world is made only
## of things that work. A field marked `soft` in the schema (`likes`, `seed`, `fruit`,
## `gives`, `era`, a creature's `biomes` and more: see SCHEMAS) binds nothing and orders nothing: the reference is
## dropped from the record when its target is not loaded, a problem only when `strict` (the
## validator checking the full set). A patch of another bundle's record loads after it and
## is skipped when it is not loaded. Roles (`land`, `prop`, `kind`, `roost`) bind nothing.
## `requires` (hard) and `wants` (order only) in mod.yaml or bundle.yaml add what the
## records do not show, as bundle or mod ids. BUNDLES is the set a world plays with (the
## world remembers it, see WorldStore); `all_bundles()` finds every bundle under
## `content/`. That set is laid down by `resolve` when the world is made; when a saved one
## loads, a recipe that names what the world never got is left out alone (`unmade`), its
## bundle stays. Switch sets through mods.gd, which also refreshes the registries.
##
## Records are checked against SCHEMAS on load: wrong types, values out of range,
## unknown fields, missing fields without a default and broken references are
## reported with the file and the id. The game loads what it can and reports the
## problems; `tools/validate.gd` runs the same checks in CI and fails on any. Names that
## break the naming rules (docs/specifications/BUNDLE_SYSTEM.md, section 3) are only
## warnings (content_names.gd). Every reference field names its link (`rel`, one of ContentLinks.RELATIONS: what the
## record is to the one it names) and, where an action makes it, which (`via`, ACTIONS),
## for the content graph.
## The registries (materials.gd, items.gd, ai_rules.gd, trees.gd, bushes.gd, biomes.gd,
## crafting.gd, plants.gd, starts.gd, eras.gd, skills.gd, tools.gd) read their kind with
## `records(kind)` when their class loads, so the rest of the code keeps using
## `Mat.GRASS`, `Trees.SPECIES` or `AiRules.SPECIES` as before.

const Pictures := preload("res://src/shared/content/pictures.gd")

## Where each loaded record comes from, by "kind/id": {"bundle" that defined it first,
## "replaced" (the bundles whose `replaces` took its place, in order), "patched" (the
## bundles that patched it)}.
static var origins := {}
## The recipes of the bundles loaded left out for want of what they name, recipe id -> the
## bundle that has it (a saved world's: see resolve), "" when no bundle has (a problem).
static var unmade := {}
## kind -> an id a record had before (its `was`) -> its id now.
static var _renamed := {}
## kind -> Array of records in load order; a record's `mod` names its mod (its
## namespace) and `bundle` the bundle its files are in.
static var _kinds := {}
## kind -> id -> the record as written (before conversion), for patches to build on.
static var _raw := {}
static var _loaded := false
## Counts the loads (load_all): the registries (Mods) know from it whether they hold the
## arrays of the last one.
static var generation := 0
## Set by a hot reload (Mods.rescan with `live`): pictures and sounds are read from their
## files (picture, sound), not from what the editor imported when the game started, so
## what was drawn since shows. Only where the files are there (the game run from the
## project's folder); an exported game has only the imports and reads those.
static var live := false


## Records of `kind` from every bundle, checked and with defaults filled in.
static func records(kind: String) -> Array:
	if not _loaded:
		load_all()
	return _kinds.get(kind, [])


## Records of `kind` of the bundles `bundles` alone, whether loaded or not: the loaded
## ones as they are, those of a bundle not loaded read from its files with defaults
## filled in (no patches of theirs, no references checked). The registries are left as
## they are: what is shown of a set not played (the map of «New world», Biomes.refresh).
static func records_of(kind: String, bundles: Array) -> Array:
	var out: Array = records(kind).filter(func(r: Dictionary) -> bool: return r.get("bundle", "") in bundles)
	var kept := problems.duplicate()
	for b in bundles:
		if b in loaded or not universe().has(b):
			continue
		var u: Dictionary = _universe[b]
		for r in u.records.get(kind, []):
			if r.get("patch") == true:
				continue
			var rec: Dictionary = r.duplicate(true)
			rec.erase("replaces")
			rec.mod = u.mod
			rec.bundle = b
			if not rec.get("title") is String:
				rec.title = rec.id
			_check_fields(rec, schema(kind), unwritten(kind), rec.mod, "%s/data/%s.yaml" % [b, kind], rec.id)
			out.append(rec)
	problems = kept
	return out


## How many records the set loaded has, of every kind.
static func record_count() -> int:
	var n := 0
	for kind in SCHEMAS:
		n += records(kind).size()
	return n


## The record with `id` of `kind`, or an empty Dictionary.
static func find(kind: String, id: String) -> Dictionary:
	var list := records(kind)
	var at: int = _at.get(kind, {}).get(id, -1)
	return list[at] if at >= 0 else {}


## Id `id` of `kind` as it is called now: the id of the record whose `was` names it, any
## other as it is (every rename of a record is its `was`, audit DATA-11).
static func canon(kind: String, id: String) -> String:
	if not _loaded:
		load_all()
	return _renamed.get(kind, {}).get(id, id)


## Where the record `id` of `kind` comes from (see origins), empty when it is not loaded.
static func origin(kind: String, id: String) -> Dictionary:
	if not _loaded:
		load_all()
	return origins.get("%s/%s" % [kind, id], {})


## Where record `rec` keeps file `rel` (`sprites/creatures/wolf.png`): in its bundle,
## else in its mod's `common/`; the bundle's path when neither has it. A file named
## `<mod>:<name>` is another mod's (`sprites/creatures/mine:wolf.png`: a picture one's own
## mod gave a record of another, the content editor's patch), in its bundle of the same name.
static func asset(rec: Dictionary, rel: String) -> String:
	var file := rel.get_file()
	var other := file.get_slice(":", 0)
	if file.contains(":") and other.is_valid_identifier():
		rec = {"bundle": other, "mod": other}
		rel = rel.get_base_dir().path_join(file.get_slice(":", 1))
	var own := "%s/%s/%s" % [ROOT, rec.get("bundle", rec.get("mod", "core")), rel]
	var common := "%s/%s/common/%s" % [ROOT, rec.get("mod", "core"), rel]
	if serving() and not _is_served(own) and _is_served(common):
		# The server's before the game's own (see `real`).
		return common
	if exists(own):
		return own
	if exists(common):
		return common
	return own


## Whether file `path` (an `asset`) is there: imported into the game, or a plain file.
static func exists(path: String) -> bool:
	var at := real(path)
	return at != "" and (ResourceLoader.exists(at) or FileAccess.file_exists(at) or built_has(at))


## The image of picture `path` (an `asset`), null when there is none: read from the file
## itself after a hot reload (`live`) or when it is no file of the game's own (the mods
## beside the game, a server's file kept on this device: `real`), else from its import. A server's
## file that is no picture gives way to the game's own of that path.
static func picture(path: String) -> Image:
	var at := real(path)
	var img := _picture_at(at)
	return _picture_at(path) if img == null and serving() and at != path else img


static func _picture_at(at: String) -> Image:
	if at == "":
		return null
	if (live or not at.begins_with("res://")) and FileAccess.file_exists(at):
		var img := Image.load_from_file(at)
		if img != null and not img.is_empty():
			return img
	# A PNG is decoded here, not read back from an imported texture (Pictures): the file
	# itself where it is there (the editor, the tests), else what its import holds.
	if at.ends_with(".png"):
		var img: Image
		if FileAccess.file_exists(at):
			img = Image.new()
			img.load_png_from_buffer(FileAccess.get_file_as_bytes(at))
		else:
			img = Pictures.imported(at)
		if img != null and not img.is_empty():
			if img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)
			return img
	if not ResourceLoader.exists(at):
		return null
	var tex: Texture2D = load(at)
	return tex.get_image() if tex != null else null


## Picture `path` (an `asset`) to be shown as it is, null when there is none: the import itself where the file is
## the game's own (nothing decoded, nothing read back from the GPU, see `picture`), else made of its image.
static func texture(path: String) -> Texture2D:
	var at := real(path)
	if not live and at.begins_with("res://") and ResourceLoader.exists(at):
		return load(at)
	var img := picture(path)
	return ImageTexture.create_from_image(img) if img != null else null


## The sound of file `path` (an `asset`, `.wav`), null when there is none: read from the
## file itself as a picture is (see picture), else from its import.
static func sound(path: String) -> AudioStream:
	var at := real(path)
	if at == "":
		return null
	if (live or not at.begins_with("res://")) and at.ends_with(".wav") and FileAccess.file_exists(at):
		var s := AudioStreamWAV.load_from_file(at)
		if s != null:
			return s
	if not ResourceLoader.exists(at):
		return null
	return load(at)


## The hash that names the mods' files the game plays with (ModFiles.digest): a server's
## while it plays with those (`serve`), else its own for the set loaded, worked out once
## per load of the data (`fresh`: from the files as they are now).
static func playing(fresh := false) -> String:
	if serving():
		return served_digest
	if fresh or _playing_of != generation:
		_playing = own_digest(BUNDLES)
		_playing_of = generation
	return _playing


## The hash that would name the game's own files for the set `bundles`.
static func own_digest(bundles: Array) -> String:
	return ModFiles.digest(ModFiles.of_set(ModFiles.own(ROOT), bundles))


static var _playing := ""
static var _playing_of := -1


## Plays with the files of a server's mods (`table`: a path inside content/ → the file
## that holds it, named by `digest`), or with the game's own again (an empty table);
## everything under content/ is read anew by the next load (Mods.activate, Mods.rescan).
## Nothing changes when the table is the one in use.
static func serve(table: Dictionary, digest := "") -> void:
	var mine := table.is_empty()
	var t := ModFiles.own_table(ROOT) if mine else table
	if t == served and mine == (not serving()) and (mine or digest == served_digest):
		return
	served = t.duplicate()
	served_own = mine
	served_digest = "" if mine else digest
	_list_served()
	_universe = {}
	_loaded = false
	generation += 1


## The files of sound record `rec` (see the `sounds` kind): one, or one per variant.
static func sound_files(rec: Dictionary) -> PackedStringArray:
	var name: String = rec.id.get_slice(":", 1)
	if rec.variants == 1:
		return [asset(rec, "sounds/%s.wav" % name)]
	var out: PackedStringArray = []
	for i in rec.variants:
		out.append(asset(rec, "sounds/%s_%d.wav" % [name, i + 1]))
	return out


## Reads everything under content/ again and loads the set; the registries call their
## own `refresh` after this.
static func refresh() -> void:
	ModFiles.read_extra()
	_universe = {}
	_loaded = false
	load_all()


## Loads BUNDLES: what they need in order, the rest left out (see resolve).
static func load_all() -> void:
	_loaded = true
	generation += 1
	problems = []
	origins = {}
	unmade = {}
	_renamed = {}
	_kinds = {}
	_at = {}
	_raw = {}
	dropped = {}
	for kind in SCHEMAS:
		_kinds[kind] = []
		_at[kind] = {}
		_raw[kind] = {}
	universe()
	var t := Time.get_ticks_usec()
	var set := []
	for b in BUNDLES:
		if _universe.has(b):
			set.append(b)
			problems.append_array(_scan_problems.get(b, []))
		else:
			problems.append("%s: no such bundle" % b)
	# The set of a world being played: what was to be left out of a new one is out already.
	var res := resolve(set, set, true)
	dropped = res.dropped
	loaded = res.order
	for b in loaded:
		_load_bundle(b)
	_put_models_last()
	_leave_unmade()
	_check_refs()
	_check_renames()
	for p in problems:
		push_error("content: " + p)
	load_ms = (Time.get_ticks_usec() - t) / 1000.0


static func _load_bundle(bundle: String) -> void:
	var u: Dictionary = _universe[bundle]
	for kind in SCHEMAS:
		var file := "%s/data/%s.yaml" % [bundle, kind]
		for r in u.records[kind]:
			var rec: Dictionary = r.duplicate()
			var id: String = rec.id
			var raw: Dictionary = _raw[kind]
			for own in ["mod", "bundle"]:
				# Where a record comes from is the folder it lies in, never a field it writes.
				if rec.has(own):
					problems.append("%s: %s.%s: unknown field" % [file, id, own])
					rec.erase(own)
			if rec.get("patch") == true:
				rec.erase("patch")
				if not raw.has(id):
					# The record's bundle is not in the set: the patch waits for it.
					if _owners.get("%s/%s" % [kind, id], []).is_empty():
						problems.append("%s: %s: patches a record no mod has" % [file, id])
					continue
				rec = _patched(raw[id], _qualified(rec, kind, u.mod), file, id, kind)
				origins["%s/%s" % [kind, id]].patched.append(bundle)
			else:
				var replaces: bool = rec.get("replaces") == true
				rec.erase("replaces")
				if raw.has(id) and not replaces:
					# The first record stays: another bundle's is never swapped silently.
					problems.append("%s: %s: %s has it already; a record of the same id replaces it only with `replaces: true`"
						% [file, id, raw[id].bundle])
					continue
				elif replaces and not raw.has(id) and _owners.get("%s/%s" % [kind, id], []).size() < 2:
					problems.append("%s: %s: replaces a record no mod has" % [file, id])
				rec.mod = u.mod
				rec.bundle = bundle
				var key := "%s/%s" % [kind, id]
				if origins.has(key):
					origins[key].replaced.append(bundle)
				else:
					origins[key] = {"bundle": bundle, "replaced": [], "patched": []}
			raw[id] = rec.duplicate()
			if not rec.get("title") is String or rec.title == "":
				problems.append("%s: %s.title: expected a string" % [file, id])
				rec.title = id
			_check_fields(rec, schema(kind), unwritten(kind), rec.mod, file, id)
			for f in rec.provisional:
				if not SCHEMAS[kind].has(f) and not fields(kind).has(f):
					problems.append("%s: %s.provisional: `%s` is no field of %s" % [file, id, f, kind])
			var list_of_kind: Array = _kinds[kind]
			var at: int = _at[kind].get(id, -1)
			if at >= 0:
				list_of_kind[at] = rec
			else:
				_at[kind][id] = list_of_kind.size()
				list_of_kind.append(rec)


## Leaves out the recipes that name by a hard field what is not loaded (`unmade`): nobody
## could make them. What no bundle has is a mistake, and so is any in the validator's full set (`strict`).
static func _leave_unmade() -> void:
	var left := []
	for r: Dictionary in _kinds["recipes"]:
		var fine := true
		for ref: Array in refs("recipes"):
			if ref[1].get("soft", false):
				continue
			var of := target(ref[1])
			for id: String in named(r, ref[0]):
				if not find(of, id).is_empty():
					continue
				var owners: Array = _owners.get("%s/%s" % [of, id], [])
				if owners.is_empty() or strict:
					_broken(r, "recipes", ref[0], of, id, false)
				if fine:
					unmade[r.id] = "" if owners.is_empty() else owners[0]
				fine = false
		if fine:
			left.append(r)
	if left.size() == _kinds["recipes"].size():
		return
	_kinds["recipes"] = left
	_at["recipes"] = {}
	for i in left.size():
		_at["recipes"][left[i].id] = i


## Puts the materials drawn as models of voxels (`models`: a druse) after all others: a material's number is its place in
## the list, and only those before them have one in the atlas of textures (Mat.TILED).
static func _put_models_last() -> void:
	var mats: Array = _kinds["materials"]
	var drawn := mats.filter(func(r: Dictionary) -> bool: return not r.models.is_empty())
	_kinds["materials"] = mats.filter(func(r: Dictionary) -> bool: return r.models.is_empty())
	_kinds["materials"].append_array(drawn)
	for i in mats.size():
		_at["materials"][_kinds["materials"][i].id] = i


## `base` with the fields of `patch` over it; a key ending in `+` adds its list or
## mapping to the field's (to its default when `base` does not write it). The record
## stays its first bundle's (its pictures and sounds are looked for there). A field the
## patch writes wrong stays as `base` has it, with a problem. A group is patched field by field.
static func _patched(base: Dictionary, patch: Dictionary, file: String, id: String, kind: String) -> Dictionary:
	return _patched_by(schema(kind), base, patch, base.mod, file, id)


## `_patched` by the fields `of` (a kind's, or a group's), the record's ids being of `mod`.
static func _patched_by(of: Dictionary, base: Dictionary, patch: Dictionary, mod: String, file: String, id: String) -> Dictionary:
	var out := base.duplicate(true)
	for key in patch:
		if key == "id":
			continue
		var v: Variant = patch[key]
		if not key is String:
			problems.append("%s: %s.%s: unknown field" % [file, id, key])
			continue
		var field: String = key.trim_suffix("+")
		if of.get(field, {}).get("type") == "group" and v != null:
			if v is Dictionary:
				var had: Dictionary = out[field] if out.get(field) is Dictionary else {}
				out[field] = _patched_by(of[field].fields, had, v, mod, file, "%s.%s" % [id, field])
			else:
				problems.append("%s: %s.%s: expected a mapping of its fields; it stays as it was" % [file, id, field])
			continue
		if key.ends_with("+"):
			var had: Variant = out.get(field, of.get(field, {}).get("default"))
			if had is Array and v is Array:
				v = had + v
			elif had is Dictionary and v is Dictionary:
				var merged: Dictionary = had.duplicate()
				merged.merge(v, true)
				v = merged
			else:
				problems.append("%s: %s.%s: `+` adds to a list or a mapping the record has" % [file, id, field])
				continue
		if field != "title" and not of.has(field):
			problems.append("%s: %s.%s: unknown field" % [file, id, field])
			continue
		var what := _convert(v, of[field], mod, [null]) if of.has(field) and v != null else ""
		if what != "":
			problems.append("%s: %s.%s: %s; it stays as it was" % [file, id, field, what])
			continue
		out[field] = v
	return out


## Every reference must name a record that is loaded; a soft one that does not is dropped
## from the record (an entry naming it with it), and reported when strict.
static func _check_refs() -> void:
	for kind in SCHEMAS:
		for field_ref: Array in refs(kind):
			var key: String = field_ref[0]
			var spec: Dictionary = field_ref[1]
			var of := target(spec)
			var soft: bool = spec.get("soft", false)
			for r in _kinds[kind]:
				if "." in key and r[key.get_slice(".", 0)] is Array:
					var field := key.get_slice(".", 0)
					var sub := key.get_slice(".", 1)
					var keep := []
					for e: Dictionary in r[field]:
						var gone: bool = e[sub] != "" and find(of, e[sub]).is_empty()
						if gone:
							_broken(r, kind, key, of, e[sub], soft)
						if not (gone and soft):
							keep.append(e)
					r[field] = keep
					continue
				var at: Dictionary = r[key.get_slice(".", 0)] if "." in key else r
				var name := key.get_slice(".", 1) if "." in key else key
				# (A group no field of was written is one read-only for all: it names nothing.)
				if at.is_read_only():
					continue
				if spec.type == "list":
					var keep := []
					for ref in at[name]:
						if find(of, ref).is_empty():
							_broken(r, kind, key, of, ref, soft)
						if not soft or not find(of, ref).is_empty():
							keep.append(ref)
					at[name] = keep
				elif spec.type in ["amounts", "shares"]:
					for ref in at[name].keys():
						if find(of, ref).is_empty():
							_broken(r, kind, key, of, ref, soft)
							if soft:
								at[name].erase(ref)
				else:
					var ref: String = at[name]
					if ref == "" and spec.get("default") == "":
						continue
					if find(of, ref).is_empty():
						_broken(r, kind, key, of, ref, soft)
						if soft:
							at[name] = ""


## The ids records had before (`was`): each in the record's mod unless it names one, not
## the id of a record still loaded, and claimed by one record only.
static func _check_renames() -> void:
	for kind in SCHEMAS:
		var renamed := {}
		for r in _kinds[kind]:
			for old in r.was:
				var q := qualify(old, r.mod)
				var file := "%s/data/%s.yaml" % [r.bundle, kind]
				if not _valid_id(q):
					problems.append("%s: %s.was: `%s`: an id is `mod:name`" % [file, r.id, old])
				elif not find(kind, q).is_empty():
					problems.append("%s: %s.was: `%s` is a record still" % [file, r.id, q])
				elif renamed.has(q):
					problems.append("%s: %s.was: `%s` was `%s` already" % [file, r.id, renamed[q], q])
				else:
					renamed[q] = r.id
		_renamed[kind] = renamed
