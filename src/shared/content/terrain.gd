extends RefCounted
## The world generator's numbers, read from `content/*/data/terrain.yaml` (see Content): the
## noises the land is made of ([frequency, octaves] each), the world settings' tables and how
## high, wide and far mountains, rivers, lakes, shores and climates run. Every world is laid
## out by core's record (DEFAULT) as the loaded bundles patch it; a generator copies the
## numbers into its fields when it is made (LandBase._terrain), so a hot reload changes only
## the worlds made after it. Shared: the server and the client lay the land out alike (the
## mods' hash a game joins with makes sure they read the same).

const Content := preload("res://src/shared/content/content.gd")

## The record every world is laid out by.
const DEFAULT := "core:default"

## The record of DEFAULT as loaded, every field of the schema filled (its default when no
## loaded mod writes it).
static var TERRAIN := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	var found := Content.find("terrain", DEFAULT)
	TERRAIN = {"id": DEFAULT, "title": DEFAULT}
	for key: String in Content.SCHEMAS.terrain:
		var d: Variant = found.get(key, Content.SCHEMAS.terrain[key].default)
		TERRAIN[key] = d.duplicate() if d is Array else d


## What is wrong with the loaded numbers for the generator, if anything: a low shore that
## fades out before it starts.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	if TERRAIN.shore_fade_to <= TERRAIN.shore_fade_from:
		out.append("terrain: %s: shore_fade_to must be over shore_fade_from" % TERRAIN.id)
	return out
