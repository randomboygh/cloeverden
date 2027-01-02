extends RefCounted
## A world saved on disk (plan/architecture/simulation.md). The generator makes the
## same world again from its seed and settings, so a save keeps only what the player
## changed. One directory per world, under `root`, named by world_dir:
##   world.json            seed, settings, mods, levels, the clock, the props (JSON)
##   players/<name>.json   a player: position and the sections other modules keep
##   chunks/<cx>_<cz>.bin  a changed chunk: WorldGen.pack, store_var, zstd
##   map/<rx>_<rz>.bin     a region of the map the player explored: its pixels, FastLZ
##   map/marks.json        what the player put on it, and more of it (MapKeeper)
##   backups/              the copies kept of the world (world_backups.gd)
##   world.json.bak        the world.json before the last save, opened when world.json
##                         cannot be read (open_world)
## Files are written beside their place and then moved over it, so a save cut off
## halfway leaves the old file whole. A save of several files (put_beside, commit)
## writes them all beside first and moves them only when every write went well,
## world.json last. On the web user:// is kept in IndexedDB, on
## Android and the desktop it is a folder; the server keeps its worlds the same way
## (src/server/server_store.gd: players/<hash of the key>.json, and players/local.json as
## the game does: the world's own character, OwnPlayer). current.json in the root names the
## world the game starts with.

## The test world's seed (TestGround.SEED), the demo world's (DemoLand.SEED) and the
## benchmark's (BenchLand.SEED): named here, so what only asks whether a world is one of
## them does not compile its plan.
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const SaveMigrations := preload("res://src/shared/world/save_migrations.gd")
const TEST_SEED := -1
const DEMO_SEED := -2
const BENCH_SEED := -3

## The format of world.json and the players' records written now; older ones are made
## into it as they are read (SaveMigrations).
const FORMAT := SaveMigrations.FORMAT
const WORLD := "world.json"
## What the list of worlds shows of one (summary_of), written with world.json so the list
## does not parse every world's whole world.json (audit DATA-106); a world without one,
## or with one of another save, is read from world.json.
const SUMMARY := "summary.json"
## The world.json before the last save (move_world).
const BACKUP := "world.json.bak"
## The folder of the copies kept of the world (WorldBackups), and that of a copy laid out to take the world's place,
## with the file READY once it is whole (`mend`).
const BACKUPS := "backups"
const RESTORED := "restoring"
const READY := "ready.json"
## What a server keeps in the world's folder beside it (ServerStore): its players'
## records and who may come in.
const PLAYERS := "players"
const ACCESS := "access.json"
## Lies in the folder of a world its player gave away as a file (WorldFile): `saved` of world.json as it was then (mark_handed).
const HANDED := "handed.json"
## Added to `root`: the folder a world stands in while one from a file takes its place (WorldFile.mend).
const ASIDE := "_aside"
## The version of the content a world is saved with (`content` in world.json), for the
## translations of older saves (materials_of, Mods.of_world).
const CONTENT := 9
## The materials of a world saved before they were split among the mods (`content`
## below 5), in the order its cells were numbered, by their ids now.
const OLD_MATERIALS: PackedStringArray = ["core:air", "core:grass", "core:dirt", "core:stone", "resources:sand",
	"core:water", "plants:log", "plants:leaves", "materials:planks", "resources:clay", "materials:copper_ore",
	"materials:brick", "resources:scree"]
## The key of world.json a world's own number is under (id_of), and its length.
const ID := "id"
const ID_LENGTH := 32
## Where the worlds are kept (tests keep theirs apart).
static var root := "user://saves"

## The world's directory.
var dir: String
## Keys of the chunks on disk.
var _chunks := {}
## world.json on disk is one this store read whole or wrote: the next save keeps it as
## world.json.bak (a broken one never replaces the backup).
var _world_good := false
## The files written beside their place for `commit` (paths), and the chunks among them.
var _beside: Array[String] = []
var _beside_chunks: Array[Vector2i] = []


## A store over `path`; reads which chunks it has.
func _init(path: String) -> void:
	dir = path
	mend(dir)
	if not DirAccess.dir_exists_absolute(dir + "/chunks"):
		return
	for f in DirAccess.get_files_at(dir + "/chunks"):
		if not f.ends_with(".bin"):
			continue
		var parts := f.get_basename().split("_")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			_chunks[Vector2i(int(parts[0]), int(parts[1]))] = true


## Puts a copy laid out whole in folder `path` (RESTORED, READY) in the place of the world there, file by file moved, world.json
## last: done as the world goes back to it (WorldBackups.restore), and by whoever opens the world next where that was cut off.
static func mend(path: String) -> void:
	var from := path + "/" + RESTORED
	if not FileAccess.file_exists(from + "/" + READY):
		return
	for part: String in ["chunks", PLAYERS, "map"]:
		if DirAccess.dir_exists_absolute(from + "/" + part):
			erase_dir(path + "/" + part)
			DirAccess.rename_absolute(from + "/" + part, path + "/" + part)
	for name: String in [ACCESS, WORLD]:
		if FileAccess.file_exists(from + "/" + name):
			for old: String in [name] if name != WORLD else [SUMMARY, BACKUP, WORLD]:
				DirAccess.remove_absolute(path + "/" + old)
			DirAccess.rename_absolute(from + "/" + name, path + "/" + name)
	if FileAccess.file_exists(from + "/" + WORLD) or not DirAccess.get_directories_at(from).is_empty():
		push_error("the world %s could not go back to its copy whole: the next opening tries again" % path)
		return
	erase_dir(from)


## The directory of the world of `seed_value` and WorldGen `options`: the seed and one
## digit per setting (size, water, mountains, rivers, biomes, then caves unless 1 and
## "r" and the relief, "c" and the climate, "s" and the cave shape, "l" and the landscape and
## "o" and the slopes unless 0, as worlds made before those settings have); the test
## world is "test", the demo world "demo", the benchmark's "bench".
static func world_dir(seed_value: int, options: Dictionary) -> String:
	if seed_value == DEMO_SEED:
		return root + "/demo"
	if seed_value == BENCH_SEED:
		return root + "/bench"
	if seed_value == TEST_SEED:
		# Two test worlds: with the new slopes and with the old ones ("test-o1").
		var slopes := int(options.get("slopes", 0))
		return root + "/test" + ("-o%d" % slopes if slopes != 0 else "")
	var digits := ""
	for k in ["size", "water", "mountains", "rivers", "biomes"]:
		digits += str(int(options.get(k, 1)))
	if int(options.get("caves", 1)) != 1:
		digits += str(int(options.caves))
	if int(options.get("relief", 0)) != 0:
		digits += "r%d" % int(options.relief)
	if int(options.get("climate", 0)) != 0:
		digits += "c%d" % int(options.climate)
	if int(options.get("cave_shape", 0)) != 0:
		digits += "s%d" % int(options.cave_shape)
	if int(options.get("landscape", 0)) != 0:
		digits += "l%d" % int(options.landscape)
	if int(options.get("slopes", 0)) != 0:
		digits += "o%d" % int(options.slopes)
	if int(options.get("shores", 0)) != 0:
		digits += "h%d" % int(options.shores)
	if int(options.get("hillsides", 0)) != 0:
		digits += "g%d" % int(options.hillsides)
	if int(options.get("edges", 0)) != 0:
		digits += "e%d" % int(options.edges)
	if int(options.get("grounds", 0)) != 0:
		digits += "n%d" % int(options.grounds)
	if int(options.get("islands", 0)) != 0:
		digits += "i%d" % int(options.islands)
	if int(options.get("banks", 0)) != 0:
		digits += "b%d" % int(options.banks)
	if int(options.get("swamps", 0)) != 0:
		digits += "w%d" % int(options.swamps)
	if int(options.get("drylands", 0)) != 0:
		digits += "d%d" % int(options.drylands)
	if int(options.get("springs", 0)) != 0:
		digits += "f%d" % int(options.springs)
	if int(options.get("smooth", 0)) != 0:
		digits += "m%d" % int(options.smooth)
	if int(options.get("pools", 0)) != 0:
		digits += "q%d" % int(options.pools)
	if int(options.get("nets", 0)) != 0:
		digits += "t%d" % int(options.nets)
	if int(options.get("start", 0)) != 0:
		digits += "p%d" % int(options.start)
	return "%s/%d-%s" % [root, seed_value, digits]


## The ids of the materials in the order the cells of the world saved as `meta` (its
## world.json) are numbered, for Mat.remap: the save's own list, the core's thirteen for
## one from before the split; empty for a new world.
static func materials_of(meta: Dictionary) -> PackedStringArray:
	return PackedStringArray(meta.get("materials", OLD_MATERIALS if int(meta.get("content", 1)) < 5 else []))


## The world the game starts with: {"seed", "settings"}, empty when none was chosen.
static func read_current() -> Dictionary:
	var d := read_json_at(root + "/current.json")
	if not d.get("seed") is float or not d.get("settings") is Dictionary:
		return {}
	return d


static func write_current(seed_value: int, options: Dictionary) -> void:
	write_json_at(root + "/current.json", {"seed": seed_value, "settings": options})


## The saved worlds, the one saved last first: {"dir", "seed", "settings", "mods", "day",
## "saved", "played", "id", "handed"} each, from their world.json (`mods` empty before they were kept:
## every mod there was; `id` its own number, "" before there were any; `handed`: was_handed).
static func list_worlds() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(root):
		return out
	for name in DirAccess.get_directories_at(root):
		var meta := _short_of("%s/%s" % [root, name])
		if meta.is_empty():
			continue
		var settings := settings_of(meta)
		var mods: Array = Array(meta.get("mods", [])).filter(func(m) -> bool: return m is String)
		out.append({"dir": "%s/%s" % [root, name], "seed": int(meta.seed), "settings": settings, "mods": mods,
			"day": int(meta.get("sky", {}).get("day", 1)), "saved": str(meta.get("saved", "")),
			"played": float(meta.get("played", 0.0)), "id": str(meta.get(ID, "")),
			"handed": was_handed("%s/%s" % [root, name], str(meta.get("saved", "")))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.saved > b.saved)
	return out


## Whether folder `path` holds a saved world, one that can be read or not.
static func has_world(path: String) -> bool:
	return FileAccess.file_exists(path + "/" + WORLD) or FileAccess.file_exists(path + "/" + BACKUP)


## Marks the world in folder `path` as given away to another player as it is saved now, and keeps the number `id` it went by:
## one saved before there were numbers has it nowhere else.
static func mark_handed(path: String, id: String) -> bool:
	return write_json_at(path + "/" + HANDED, {"saved": str(_short_of(path).get("saved", "")), ID: id,
		"at": Time.get_datetime_string_from_system()})


## Whether the world in folder `path`, saved last at `saved`, was given away and not played since (mark_handed).
static func was_handed(path: String, saved: String) -> bool:
	return FileAccess.file_exists(path + "/" + HANDED) and str(read_json_at(path + "/" + HANDED).get("saved", "")) == saved


## What the list of worlds reads of world.json `meta` (list_worlds): its seed, settings,
## mods, day, when it was saved and how long played; and its number (world_of_map).
static func summary_of(meta: Dictionary) -> Dictionary:
	return {"seed": meta.get("seed", 0), "settings": meta.get("settings", {}), "mods": meta.get("mods", []),
		"sky": {"day": meta.get("sky", {}).get("day", 1) if meta.get("sky") is Dictionary else 1},
		"saved": meta.get("saved", ""), "played": meta.get("played", 0.0), ID: meta.get(ID, "")}


## The summary of the world in folder `path` (summary_of) when it is the one of its
## world.json (the same `saved`; written last, not newer), {} otherwise.
static func _summary_at(path: String) -> Dictionary:
	var s := read_json_at(path + "/" + SUMMARY)
	if not s.get("seed") is float or not s.get("settings") is Dictionary or not s.get("saved") is String \
			or not s.get("mods") is Array or not s.get("sky") is Dictionary:
		return {}
	var world := path + "/" + WORLD
	if not FileAccess.file_exists(world) or FileAccess.get_modified_time(path + "/" + SUMMARY) < FileAccess.get_modified_time(world):
		return {}
	return s


## The summary of the world in folder `path`, its whole world.json where there is none; {} for no world.
static func _short_of(path: String) -> Dictionary:
	var s := _summary_at(path)
	return s if not s.is_empty() else read_world(path).meta


## The WorldGen settings of world.json `meta`: every one there is, as saved or by default
## (a world saved before a setting was made has its default); the one reading of them for
## single player, the server and the list of worlds.
static func settings_of(meta: Dictionary) -> Dictionary:
	var out := {}
	var saved: Variant = meta.get("settings")
	for k: String in WorldOptions.DEFAULT_SETTINGS:
		out[k] = int(saved.get(k, WorldOptions.DEFAULT_SETTINGS[k])) if saved is Dictionary else int(WorldOptions.DEFAULT_SETTINGS[k])
	return out


## The world's own number in its world.json `meta`: ID_LENGTH random figures in base 16, made here for a world that
## has none yet (a new one, one saved before there were numbers). A copy of the world's folder keeps it, a world made
## anew gets another. It lets nobody in, and no player is told it as it is (map_name).
static func id_of(meta: Dictionary) -> String:
	var id: Variant = meta.get(ID)
	return id if is_number(id) else Crypto.new().generate_random_bytes(ID_LENGTH / 2).hex_encode()


## Whether `v` is a world's number (id_of) or a name made of one (map_name): ID_LENGTH figures in base 16.
static func is_number(v: Variant) -> bool:
	return v is String and v.length() == ID_LENGTH and v.is_valid_hex_number()


## What the game of player `who` (their device, Seal.name_of) keeps their map of the world numbered `id` under
## (MapKeeper), as its server tells them (the welcome's `map`): the same at every join, whatever the server's address.
## It is another for each player and says nothing of the number: a server cannot name a world that is not its own to a
## game and have the map of it passed on to its own people (Protocol.MAP_PIECE).
static func map_name(id: String, who: String) -> String:
	return ("%s %s" % [id, who]).sha256_text().left(ID_LENGTH)


## The folder of the world of this device that a server plays a copy of, "" for none: `name` is what it told player
## `who` to keep their map of its world under (map_name).
static func world_of_map(name: String, who: String) -> String:
	for folder: String in DirAccess.get_directories_at(root) if DirAccess.dir_exists_absolute(root) else PackedStringArray():
		var id: Variant = _short_of(root + "/" + folder).get(ID)
		if id is String and id != "" and map_name(id, who) == name:
			return root + "/" + folder
	return ""


## True once the world has been saved (its world.json, or the backup of one).
func exists() -> bool:
	return FileAccess.file_exists(dir + "/" + WORLD) or FileAccess.file_exists(dir + "/" + BACKUP)


## Whether a world is saved in folder `path`, its going back to a copy cut off (mend) too; touches nothing there, as somebody
## may be playing it.
static func saved_in(path: String) -> bool:
	return [WORLD, BACKUP, RESTORED + "/" + READY].any(func(f: String) -> bool: return FileAccess.file_exists(path + "/" + f))


## Whether `meta`, a world.json as read, is one this game opens: a format it reads (not
## one of a newer game) and a seed.
static func usable(meta: Dictionary) -> bool:
	return SaveMigrations.readable(meta) and meta.get("seed") is float


## The world.json of the world in folder `path`: {"meta", "backup", "error"}. `meta` is
## world.json, or world.json.bak when world.json cannot be read or is gone (`backup`
## true: a save cut off, a browser's store written in part), made into the format of now
## (SaveMigrations.world); empty for a world never saved. When there is a save but neither file can be read, `meta` is empty and
## `error` says why: such a world is not opened and its folder is not written to (the
## same for single player and the server, audit DATA-4).
static func read_world(path: String) -> Dictionary:
	var main := read_json_at(path + "/" + WORLD)
	if usable(main):
		return {"meta": SaveMigrations.world(main), "backup": false, "error": ""}
	var main_there := FileAccess.file_exists(path + "/" + WORLD)
	var bak := read_json_at(path + "/" + BACKUP)
	if usable(bak):
		return {"meta": SaveMigrations.world(bak), "backup": true, "error": ""}
	if not main_there and not FileAccess.file_exists(path + "/" + BACKUP):
		return {"meta": {}, "backup": false, "error": ""}
	var why := "format %s, 1 to %d read here" % [main.get("format"), FORMAT] if main.has("format") else "not readable"
	return {"meta": {}, "backup": false, "error": "%s/%s: %s, and no readable %s" % [path, WORLD, why, BACKUP]}


## read_world of this store's folder; remembers whether world.json itself was good, so
## the next save keeps it as the backup (move_world).
func open_world() -> Dictionary:
	var got := read_world(dir)
	_world_good = not got.backup and not got.meta.is_empty()
	return got


## The record of a player, `name` its file under the world's folder, made into the format
## of now (SaveMigrations.player); {} when there is none or it is of a format not read here.
func read_player(name: String) -> Dictionary:
	var d := read_json(name)
	return SaveMigrations.player(d) if SaveMigrations.readable(d) else {}


func read_json(name: String) -> Dictionary:
	return read_json_at(dir + "/" + name)


func write_json(name: String, d: Dictionary) -> bool:
	return write_json_at(dir + "/" + name, d)


func has_chunk(key: Vector2i) -> bool:
	return _chunks.has(key)


## The record of chunk `key` (see WorldGen.pack), empty when it cannot be read.
func read_chunk(key: Vector2i) -> Dictionary:
	var f := FileAccess.open_compressed(_chunk_path(key), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	return d if d is Dictionary else {}


## Writes chunk `key` in its place, or with `beside` beside it for `commit` (a part of a
## save of several files).
func write_chunk(key: Vector2i, d: Dictionary, beside := false) -> bool:
	var path := _chunk_path(key)
	if not write_bytes_beside(path, var_to_bytes(d)):
		return false
	if beside:
		if not path in _beside:
			_beside.append(path)
			_beside_chunks.append(key)
		return true
	if not _replace(path):
		return false
	_chunks[key] = true
	return true


## Writes the JSON file `name` (world.json, a player's record) beside its place for
## `commit`; with `pretty` indented to read (the server's saves are not, audit NET-4).
func put_beside(name: String, d: Dictionary, pretty := true) -> bool:
	var path := dir + "/" + name
	if not write_json_beside(path, d, pretty):
		return false
	if not path in _beside:
		_beside.append(path)
	return true


## The chunks written beside their files and not moved yet.
func chunks_beside() -> Array[Vector2i]:
	return _beside_chunks.duplicate()


## Moves every file written beside (write_chunk with `beside`, put_beside) over its
## place, world.json last and its old one kept as world.json.bak: a save whose writes
## all went well. False when a move failed (what was not moved is removed: the next
## save writes it again).
func commit() -> bool:
	var moved := move_all(dir, PackedStringArray(_beside), _world_good)
	_world_good = moved[1]
	for key: Vector2i in _beside_chunks:
		_chunks[key] = true
	_beside.clear()
	_beside_chunks.clear()
	return moved[0]


## Whether world.json in place is one read whole or written here (move_world).
func world_good() -> bool:
	return _world_good


## Takes what SaveWriter `w` did with this store's folder, once it is done: its chunks are on disk when it went
## well, and world.json is the one it left.
func landed(w) -> void:
	_world_good = w.world_good
	if w.ok:
		for key: Vector2i in w.chunks:
			_chunks[key] = true


## Moves the files written beside `paths` (in folder `dir`) over their places, world.json
## last and the summary after it; world.json there, when `world_good` (read whole or
## written by this store), is kept as world.json.bak first. [whether every move went well,
## whether world.json in place is good now]. What was not moved is removed. Touches
## nothing but the files: a worker thread's commit too (SaveWriter).
static func move_all(dir: String, paths: PackedStringArray, world_good: bool) -> Array:
	var ok := true
	var world := dir + "/" + WORLD
	var summary := dir + "/" + SUMMARY
	for path: String in paths:
		if path != world and path != summary:
			ok = _replace(path) and ok
	if world in paths:
		world_good = move_world_at(dir, world_good)
		ok = world_good and ok
	# The summary after world.json: one older than it is not believed (_summary_at).
	if summary in paths:
		ok = _replace(summary) and ok
	if not ok:
		remove_beside(dir)
	return [ok, world_good]


## Removes the files written beside `paths` (a save with a failed write): the ones in
## place stay.
static func drop_beside(paths: PackedStringArray) -> void:
	for path: String in paths:
		DirAccess.remove_absolute(path + ".tmp")


## Drops the files written beside (a save with a failed write): the ones in place stay.
func discard() -> void:
	drop_beside(PackedStringArray(_beside))
	_beside.clear()
	_beside_chunks.clear()


## Writes world.json in its place, the one before kept as world.json.bak.
func write_world(d: Dictionary) -> bool:
	return write_json_beside(dir + "/" + WORLD, d) and move_world()


## Moves the world.json written beside over it; the one there, when it was read whole or
## written here, becomes world.json.bak first. Between the two moves world.json is
## missing and read_world opens the backup.
func move_world() -> bool:
	_world_good = move_world_at(dir, _world_good)
	return _world_good


## move_world in folder `dir`, the world.json there good or not (`world_good`): whether the
## one moved in is.
static func move_world_at(dir: String, world_good: bool) -> bool:
	var path := dir + "/" + WORLD
	if world_good and FileAccess.file_exists(path):
		DirAccess.remove_absolute(dir + "/" + BACKUP)
		var err := DirAccess.rename_absolute(path, dir + "/" + BACKUP)
		if err != OK:
			push_error("cannot keep %s as %s: %s" % [path, BACKUP, error_string(err)])
	return _replace(path)


## The files of the regions of the explored map on disk, their names (read_var takes them) by region key.
func map_files() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(dir + "/map") if DirAccess.dir_exists_absolute(dir + "/map") else PackedStringArray():
		var parts := f.get_basename().split("_")
		if f.ends_with(".bin") and parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			out[Vector2i(int(parts[0]), int(parts[1]))] = "map/" + f
	return out


## The regions of the explored map on disk: their pixels (as write_map took them) by region key.
func read_maps() -> Dictionary:
	var out := map_files()
	for key: Vector2i in out.keys():
		out[key] = read_var(out[key])
		if not out[key] is PackedByteArray:
			out.erase(key)
	return out


## The regions of the map of the caves on disk (map/cave_<x>_<band>_<z>.bin, CaveMap): their pixels by key
## Vector3i(x, band, z). read_maps skips them (their names have four parts).
func read_caves() -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(dir + "/map"):
		return out
	for f in DirAccess.get_files_at(dir + "/map"):
		var parts := f.get_basename().split("_")
		if not f.ends_with(".bin") or parts.size() != 4 or parts[0] != "cave":
			continue
		if not parts[1].is_valid_int() or not parts[2].is_valid_int() or not parts[3].is_valid_int():
			continue
		var data: Variant = read_var("map/" + f)
		if data is PackedByteArray:
			out[Vector3i(int(parts[1]), int(parts[2]), int(parts[3]))] = data
	return out


## What the packed file `name` of the world's folder holds (write_bytes_beside, write_map_at), null when there is none
## or it cannot be read.
func read_var(name: String) -> Variant:
	if not FileAccess.file_exists(dir + "/" + name):
		return null
	var file := FileAccess.open_compressed(dir + "/" + name, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	return file.get_var() if file != null else null


## The file of region `key` (x, band, z) of the map of the caves in folder `dir`.
static func cave_path_at(dir: String, key: Vector3i) -> String:
	return "%s/map/cave_%d_%d_%d.bin" % [dir, key.x, key.y, key.z]


## Writes region `key` of the explored map (its pixels, Minimap.save_region): write_map_at.
func write_map(key: Vector2i, data: PackedByteArray) -> bool:
	return write_map_at(map_path_at(dir, key), data)


## The file of region `key` of the map in folder `dir`.
static func map_path_at(dir: String, key: Vector2i) -> String:
	return "%s/map/%d_%d.bin" % [dir, key.x, key.y]


## Writes a region of the explored map at `path`, packed with FastLZ, about 5 times quicker
## than zstd for a file 2-3 times larger (~130 KB; 1.4 against 7 ms here, audit CPU-4 B),
## and not opened again to check it: the map is not the world. read_maps reads both (the
## file says how it is packed).
static func write_map_at(path: String, data: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open_compressed(path + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_FASTLZ)
	if f == null:
		push_error("cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	var ok := f.store_var(data) and f.get_error() == OK
	f.close()
	if not ok:
		push_error("cannot write %s: the write failed, the file there is kept" % path)
		DirAccess.remove_absolute(path + ".tmp")
		return false
	return _replace(path)


## How many chunks are on disk.
func chunk_count() -> int:
	return _chunks.size()


## Deletes the whole world from disk.
func erase() -> void:
	erase_dir(dir)
	_chunks.clear()
	_beside.clear()
	_beside_chunks.clear()
	_world_good = false


func _chunk_path(key: Vector2i) -> String:
	return chunk_path_at(dir, key)


## The file of chunk `key` in folder `dir`.
static func chunk_path_at(dir: String, key: Vector2i) -> String:
	return "%s/chunks/%d_%d.bin" % [dir, key.x, key.y]


## The JSON object in file `path`, {} when there is none or it cannot be read (no engine
## error: read_world says what is wrong with a save).
static func read_json_at(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


static func write_json_at(path: String, d: Dictionary) -> bool:
	return write_json_beside(path, d) and _replace(path)


## Writes `d` beside `path` (path.tmp), for a move to put in its place: several files
## written first and moved after are a save that is all old or all new but for the
## moves (put_beside, commit).
static func write_json_beside(path: String, d: Dictionary, pretty := true) -> bool:
	return write_text_beside(path, JSON.stringify(d, "\t" if pretty else ""))


## Writes `text` beside `path` (path.tmp), as write_json_beside.
static func write_text_beside(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	return _written(f, path, f.store_string(text))


## Writes the bytes of a Variant (`var_to_bytes`) beside `path`, packed with zstd: the file
## `store_var` would write (its length, then the bytes), so the frame turns a chunk's record
## into bytes and a worker thread packs and writes them (SaveWriter); read_chunk reads it.
static func write_bytes_beside(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open_compressed(path + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		push_error("cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_32(bytes.size())
	return _written(f, path, f.store_buffer(bytes))


## Closes `f`, the file written beside `path`, and tells whether the write went well
## (`stored`, what the store call returned, no error on the file, something on disk). A
## write that failed (a full disk, a storage quota) leaves no `.tmp` behind, so it never
## replaces the good file at `path`.
static func _written(f: FileAccess, path: String, stored: bool) -> bool:
	var ok := stored and f.get_error() == OK
	f.close()
	if ok:
		var back := FileAccess.open(path + ".tmp", FileAccess.READ)
		ok = back != null and back.get_length() > 0
	if not ok:
		push_error("cannot write %s: the write failed, the file there is kept" % path)
		DirAccess.remove_absolute(path + ".tmp")
	return ok


## Removes the files left beside their place in `path` and the folders in it by a save
## cut off before it moved them (*.tmp): what they hold is not the save.
static func remove_beside(path: String) -> int:
	var n := 0
	if not DirAccess.dir_exists_absolute(path):
		return n
	for d in DirAccess.get_directories_at(path):
		n += remove_beside(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".tmp"):
			DirAccess.remove_absolute(path + "/" + f)
			n += 1
	return n


## Moves the file written beside `path` over it.
static func _replace(path: String) -> bool:
	var err := DirAccess.rename_absolute(path + ".tmp", path)
	if err != OK:
		push_error("cannot replace %s: %s" % [path, error_string(err)])
		return false
	return true


## Whether the world in folder `dir` was hosted as a server: it has a list of who may
## come in, or a player's record beside the world's own character's (players/local.json).
static func was_hosted(dir: String) -> bool:
	if FileAccess.file_exists(dir + "/" + ACCESS):
		return true
	var players := dir + "/" + PLAYERS
	if not DirAccess.dir_exists_absolute(players):
		return false
	for f: String in DirAccess.get_files_at(players):
		if f.ends_with(".json") and f != "local.json":
			return true
	return false


## Clears the world's folder `path` for another world to take it: all but the copies kept of it (BACKUPS).
static func clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		if d != BACKUPS:
			erase_dir(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	DirAccess.remove_absolute(path)


## Removes directory `path` with all it holds.
static func erase_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		erase_dir(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	DirAccess.remove_absolute(path)
