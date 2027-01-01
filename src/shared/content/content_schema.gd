extends RefCounted
## The first part of the mods' data (content.gd, which says how mods, bundles and their
## records are laid out and loaded): the schema of every kind of record (SCHEMAS, a file a
## kind in schema/), the links a reference names (content_links.gd), the fields every record and manifest
## has, and the questions about a kind's fields: its whole schema, its reference fields,
## the kind a reference names, the ids a record names, a qualified id.
##
## The mods' data is one script split by topic (decision 168, as decision 145):
## content_schema.gd <- content_fields.gd <- content_mods.gd <- content.gd; each part
## extends the one before and calls only what it or an earlier part defines, and callers
## know only content.gd.

## Field types: bool, int, float, string, word (a lowercase word, an open class: a tool's,
## a station's; a mod may bring a new one), color ("#rrggbb"), vec3 ([x, y, z]),
## enum (one of `values`), list (of `of`, with `len` or at `least` so many items),
## ref:<kind> (an id of a record of that kind; an empty default means none; `soft` when
## the record lives without it; `rel` names the link and `via` the action, see content_links.gd),
## (any field) `way` {via, from, tool, act}: set (not its default), the record comes about by `via` (an action, or
## "wash", "net", "special"...) from what `from` names ("<kind>.<field>:<value>": every record of the kind with
## that value; "<kind>.@<field>": the one the record's own field names), with a tool of class `tool` in the bag
## (the content's ways, content_ways.gd),
## sound (the bare name of a sound, found at play time in
## the last loaded bundle that has one), amounts (a mapping of ids of `of` to how many,
## at least 1 each), shares (a mapping to shares 0..1: of the names in `keys`, or of ids of
## `of`), entries (a list of mappings, each with the fields of `fields`, checked like a
## record's: the camp of a start). `min`/`max` bound numbers, in a list each item. A field
## without `default` is required. `id` and `title` are implied for every kind.
const SCHEMAS := {
	"materials": preload("res://src/shared/content/schema/materials_schema.gd").FIELDS,
	"items": preload("res://src/shared/content/schema/items_schema.gd").FIELDS,
	"creatures": preload("res://src/shared/content/schema/creatures_schema.gd").FIELDS,
	"trees": preload("res://src/shared/content/schema/trees_schema.gd").FIELDS,
	"bushes": preload("res://src/shared/content/schema/bushes_schema.gd").FIELDS,
	"biomes": preload("res://src/shared/content/schema/biomes_schema.gd").FIELDS,
	"recipes": preload("res://src/shared/content/schema/recipes_schema.gd").FIELDS,
	"sounds": preload("res://src/shared/content/schema/sounds_schema.gd").FIELDS,
	"music": preload("res://src/shared/content/schema/music_schema.gd").FIELDS,
	"illnesses": preload("res://src/shared/content/schema/illnesses_schema.gd").FIELDS,
	"pot_kinds": preload("res://src/shared/content/schema/pot_kinds_schema.gd").FIELDS,
	"natures": preload("res://src/shared/content/schema/natures_schema.gd").FIELDS,
	"phenomena": preload("res://src/shared/content/schema/phenomena_schema.gd").FIELDS,
	"camps": preload("res://src/shared/content/schema/camps_schema.gd").FIELDS,
	"cards": preload("res://src/shared/content/schema/cards_schema.gd").FIELDS,
	"blueprints": preload("res://src/shared/content/schema/blueprints_schema.gd").FIELDS,
	"melodies": preload("res://src/shared/content/schema/melodies_schema.gd").FIELDS,
	"starts": preload("res://src/shared/content/schema/starts_schema.gd").FIELDS,
	"terrain": preload("res://src/shared/content/schema/terrain_schema.gd").FIELDS,
	"eras": preload("res://src/shared/content/schema/eras_schema.gd").FIELDS,
	"guide": preload("res://src/shared/content/schema/guide_schema.gd").FIELDS,
	"skills": preload("res://src/shared/content/schema/skills_schema.gd").FIELDS,
	"plants": preload("res://src/shared/content/schema/plants_schema.gd").FIELDS,
}
## Fields every record may have besides its kind's: a text for the player, tags for
## reports and search (they decide nothing in the engine), which of the record's numbers
## are provisional, still to be balanced, and the ids it had before (`was`), so a save
## that names one finds it (see canon).
const COMMON := {
	"description": {"type": "string", "default": ""},
	"tags": {"type": "list", "of": "string", "default": []},
	"provisional": {"type": "list", "of": "string", "default": []},
	"was": {"type": "list", "of": "string", "default": []},
}
const MOD_SCHEMA := {
	"title": {"type": "string"},
	"version": {"type": "string"},
	"api": {"type": "int", "min": 1, "max": 1},
	"requires": {"type": "list", "of": "string", "default": []},
	"wants": {"type": "list", "of": "string", "default": []},
	# One's own mod, made by the content editor (OwnMods): its files are the editor's to write.
	"own": {"type": "bool", "default": false},
	# Files of the mod made or finished by hand, as paths inside its folder: the art generators
	# of tools/ leave them as they are (tools/hand_art.gd). The game does not read it.
	"hand": {"type": "list", "of": "string", "default": []},
}
const BUNDLE_SCHEMA := {
	"title": {"type": "string"},
	"requires": {"type": "list", "of": "string", "default": []},
	"wants": {"type": "list", "of": "string", "default": []},
	# Its creatures come into the worlds begun without it too, to the lands of their biomes (Mods.additive:
	# otherwise a bundle with creatures joins none); one with cells or things that grow never does.
	"joins": {"type": "bool", "default": false},
	# As a mod's: the bundle's files made or finished by hand (tools/hand_art.gd).
	"hand": {"type": "list", "of": "string", "default": []},
}
## kind -> id -> the place of its record in `_kinds[kind]`, so `find` is a lookup.
static var _at := {}
static var _schemas := {}
## unwritten by kind.
static var _unwritten := {}
## refs by kind.
static var _refs := {}


## The default of field `field` of records of `kind` (null for none).
static func default_of(kind: String, field: String) -> Variant:
	return schema(kind).get(field, {}).get("default")


## The fields of a record of `kind`: its kind's and the COMMON ones.
static func schema(kind: String) -> Dictionary:
	if not _schemas.has(kind):
		var all: Dictionary = SCHEMAS[kind].duplicate()
		all.merge(COMMON)
		_schemas[kind] = all
	return _schemas[kind]


## What a record of `kind` has in the fields it does not write (unwritten_in of its schema).
static func unwritten(kind: String) -> Array:
	if not _unwritten.has(kind):
		_unwritten[kind] = unwritten_in(schema(kind))
	return _unwritten[kind]


## What a record that writes none of the fields of `schema` has: [the defaults by field, the
## names of the fields without one, which it must write].
static func unwritten_in(schema: Dictionary) -> Array:
	var defaults := {}
	var must := []
	for key: String in schema:
		if schema[key].has("default"):
			defaults[key] = schema[key].default
		else:
			must.append(key)
	return [defaults, must]


## The reference fields of records of `kind`, those of their entries too: [key, spec]
## each, `key` the field's name or "field.sub" for field `sub` of the entries of `field`
## (see named), `spec` the reference's own (with its `rel`).
static func refs(kind: String) -> Array:
	# SCHEMAS is constant: worked out once a kind (every record of the start asks).
	if _refs.has(kind):
		return _refs[kind]
	var out := []
	for key: String in SCHEMAS[kind]:
		var spec: Dictionary = SCHEMAS[kind][key]
		if spec.type == "entries":
			for sub: String in spec.fields:
				if target(spec.fields[sub]) != "":
					out.append(["%s.%s" % [key, sub], spec.fields[sub]])
		elif target(spec) != "":
			out.append([key, spec])
	_refs[kind] = out
	return out


## The kind the reference field of `spec` names (`items` for a `ref:items`, a list or a
## mapping of them), "" when it is no reference.
static func target(spec: Dictionary) -> String:
	var type: String = spec.get("of", "") if spec.type in ["list", "amounts", "shares"] else spec.type
	return type.substr(4) if type.begins_with("ref:") else ""


## The ids record `r` names by its reference field `key` (see refs), "" left out.
static func named(r: Dictionary, key: String) -> Array:
	var values := []
	if "." in key:
		var sub := key.get_slice(".", 1)
		var entries: Variant = r.get(key.get_slice(".", 0))
		for e: Variant in (entries if entries is Array else []):
			if e is Dictionary:
				values.append(e.get(sub))
	else:
		var v: Variant = r.get(key)
		values = v.duplicate() if v is Array else (v.keys() if v is Dictionary else [v])
	return values.filter(func(id: Variant) -> bool: return id is String and id != "")


## `name` -> `mod:name`; an id that already has a namespace stays as it is.
static func qualify(id: String, mod: String) -> String:
	return id if ":" in id else "%s:%s" % [mod, id]


static func _valid_id(id: String) -> bool:
	var parts := id.split(":")
	if parts.size() != 2:
		return false
	for p in parts:
		if p == "" or not p.is_valid_ascii_identifier() or p != p.to_lower():
			return false
	return true
