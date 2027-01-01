extends RefCounted
## The names of the records' fields as the content editor shows them (RecordForm, the user's
## pick 2026-11-16: names in the game's language with a short line on what each does, the
## YAML's name beside it). Every field of every kind (`src/shared/content/schema/`) has the keys
## `[field.<kind>.<field>]` and `[field.<kind>.<field>.about]`; `tools/lang_check.py` derives
## the same keys from the schema, so a new field only needs its two lines in `lang/`.
## A field of a group keeps the keys of the flat name it had (`old`).

const Content := preload("res://src/shared/content/content.gd")


## The name of field `field` of kind `kind` and its line, as keys.
static func of(kind: String, field: String) -> Array:
	var key := "[field.%s.%s" % [kind, Content.fields(kind).get(field, {}).get("old", field)]
	return [key + "]", key + ".about]"]
