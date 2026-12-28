extends RefCounted
## The one place where saves of older formats are made into the format of now (audit
## DATA-11, GAME-15; docs/systems/saving.md «Formats and migrations»). A save's
## world.json and each player's record carry `format`; reading one (WorldStore.read_world,
## read_player) runs every step from its format up to FORMAT, in order, on the
## Dictionary as JSON gave it, before any module sees it, so a module's from_dict reads
## only the format of now. Old worlds always stay readable: a step is never removed.
## A save of a format newer than this game's is not opened (WorldStore.usable).
##
## A step is a static func `_world_<n>` / `_player_<n>` taking the save of format `n` to
## `n + 1`, called in order by world() / player(). A new step: raise FORMAT, add the
## func and its line there, and a check in tests/unit/world/store_test.gd (`migrations`).
##
## What else old saves need, read by the content as it loads rather than by format:
## renamed records by their `was` field (Content.canon: items, materials, recipes); the
## bundles of a world by its `content` mark (WorldStore.CONTENT, Mods.of_world: the mods
## split off the base, bundles that only add things to make); the numbers in chunk
## files by `numberings` (Numbering.of_world, WorldStore.OLD_MATERIALS for a world of
## `content` below 5); a chunk's own fields as it is read (WorldGen.unpack); the things a
## plan world's generator lays as blocks now (Session.still_set).

## The format saves are written in now.
const FORMAT := 2
## The chest of a save from before things could be placed (format 1, `props`).
const OLD_CHEST := "tools:chest"
const OLD_CAMPFIRE := "core:campfire"


## The format of save `d` (world.json or a player's record), 0 for one with no whole
## number there (not a save).
static func format_of(d: Dictionary) -> int:
	var f: Variant = d.get("format")
	if not (f is float or f is int) or float(f) != floorf(float(f)):
		return 0
	return int(f)


## Whether save `d` is of a format this game reads (1 to FORMAT).
static func readable(d: Dictionary) -> bool:
	var f := format_of(d)
	return f >= 1 and f <= FORMAT


## World.json `meta` of a readable format made into the format of now (changed in place
## and returned).
static func world(meta: Dictionary) -> Dictionary:
	if not readable(meta):
		return meta
	for n in range(format_of(meta), FORMAT):
		match n:
			1:
				_world_1(meta)
	meta.format = FORMAT
	return meta


## A player's record `d` (players/<name>.json) of a readable format made into the format
## of now (changed in place and returned).
static func player(d: Dictionary) -> Dictionary:
	if not readable(d):
		return d
	for n in range(format_of(d), FORMAT):
		match n:
			1:
				_player_1(d)
	d.format = FORMAT
	return d


## Format 1 to 2, world.json: a save from before things could be placed kept its chest
## and campfire by name (`props`, the chest's things in `chest`): they become things
## placed.
static func _world_1(meta: Dictionary) -> void:
	if meta.get("placed") is Array or not meta.get("props") is Dictionary:
		return
	var placed := []
	var props: Dictionary = meta.props
	for name: String in ["chest", "campfire"]:
		var c: Variant = props.get(name)
		if c is Array and c.size() == 3:
			var e := {"item": OLD_CHEST if name == "chest" else OLD_CAMPFIRE, "cell": c}
			if name == "chest" and meta.get("chest") != null:
				e.items = meta.chest
			placed.append(e)
	meta.placed = placed
	meta.erase("props")
	meta.erase("chest")


## Format 1 to 2, a player's record: the crafting jobs saved before jobs had serials
## (`n`) get the next ones.
static func _player_1(d: Dictionary) -> void:
	var queue: Variant = d.get("crafting")
	if not queue is Dictionary or not queue.get("jobs") is Array:
		return
	var serial := int(queue.get("serial", 0)) if queue.get("serial") is float or queue.get("serial") is int else 0
	for j: Variant in queue.jobs:
		if j is Dictionary and not (j.get("n") is float or j.get("n") is int):
			j.n = serial
			serial += 1
	queue.serial = serial
