extends RefCounted
## The copies of one's own worlds in single player (decision 454): SaveGame keeps them of the world it saves, once a day, and
## whatever puts another world in the place of one copies that first (`before`): a world of a file (TakeWorld, SavesFile), one
## made anew (SaveGame.replace_world), a copy the world goes back to (`go_back`, the window «Copies», CopiesWindow). The
## copies themselves are WorldBackups, as a server's. All static.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const Mods := preload("res://src/shared/content/mods.gd")

## How many are kept of a world; in the browser, which holds its files in memory, one.
const KEPT := 3
const KEPT_WEB := 1


static func kept() -> int:
	return KEPT_WEB if OS.has_feature("web") else KEPT


## The copies of the world in folder `dir`; `new_world`: it has no save yet.
static func of(dir: String, new_world := false) -> WorldBackups:
	var b := WorldBackups.new(dir, new_world)
	b.game = true
	b.keep = kept()
	return b


## Copies the world in folder `dir`, which nobody writes now, as it lies on the disk before another takes its place, `why` of
## WorldBackups, while the frames of `tree` go on. False when it could not be. One that cannot be read is no
## loss, and no copy.
static func before(dir: String, why: String, tree: SceneTree) -> bool:
	var read := WorldStore.read_world(dir)
	return read.meta.is_empty() or await _make(of(dir), why, read.meta, tree)


## `before` in one go, for a scene that is left at once.
static func before_now(dir: String, why: String) -> bool:
	var read := WorldStore.read_world(dir)
	if read.meta.is_empty():
		return true
	var b := of(dir)
	b.wanted = why
	b.begin(read.meta, false)
	return b.made()


static func _make(b: WorldBackups, why: String, meta: Dictionary, tree: SceneTree) -> bool:
	b.wanted = why
	b.begin(meta)
	while b.copying():
		await tree.process_frame
		b.update()
	return b.made()


## Puts the world in folder `dir`, which nobody writes now, back to its copy `name`, the world as it is now copied first. The
## key of why not, "" when it did.
static func go_back(dir: String, name: String, tree: SceneTree) -> String:
	var b := of(dir)
	var copy := b.read(name)
	if copy.meta.is_empty():
		return "[copy_cannot_be_read]"
	if not Mods.missing(copy.meta).is_empty():
		return "[copy_needs_mods]"
	var now := WorldStore.read_world(dir)
	if not now.meta.is_empty():
		# The one it goes back to is not pushed out by the one made now.
		b.keep = b.list.size() + 1
		if not await _make(b, WorldBackups.BEFORE, now.meta, tree):
			return "[copy_could_not_be_made]"
	if not b.restore(name):
		return "[copy_could_not_be_made]"
	b.keep = kept()
	b.trim()
	Journal.info("save", "the world %s is as of its copy %s" % [dir, name], true)
	return ""
