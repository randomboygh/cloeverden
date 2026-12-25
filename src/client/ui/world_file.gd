extends RefCounted
## One world as a file to give to another player («Загрузить игру» → «Передать мир…», decision 245, backlog 2ю item 6), and
## such a file taken in («Из файла…»). It is made to be given away, so nothing of its giver's is in it that lets anybody in
## anywhere: no code of a character, no key, no password, no server's settings and not the map of the one who gives it. The
## saves' file (SavesFile) has all of these and is for the player's own other device.
##
## The zip: SavesFile.MANIFEST with `kind` KIND, which a game that knows no such file refuses as no file of saves, and
## under WORLD the folder of the world as a server keeps it (WorldStore): world.json, the chunks changed, the characters of
## all who played there by the hash of their key (the giver's too: OwnPlayer.handed), who is banned and who is on the list
## (LISTS; no owner, host, author or cheater: whoever makes the server names their own). `content/<path>`: one's own mods'
## files (ModFiles.extra) of the bundles the world is played with. Not in it: the map explored, the characters set aside,
## the backup, what else lies in the folder.
##
## Taking it in: nothing the file says is trusted. Only names of the shapes above are read, each no larger than its kind
## may be by the zip's own list; the lists are read again by name; world.json is written anew with the number of the player
## who takes it (OwnPlayer.settle: their character is found by their key). It is laid out in STAGE and takes the place of
## the folder in one move, so a run cut short leaves what was there. A mod's file goes only where there is none of that name.
## The map the player drew of that world on its former server becomes the world's own (_bring_map).
##
## An object packs one file or takes one, a few files a `step`, as SavesFile does. No interface in it: HandWorld, TakeWorld.

const Journal := preload("res://src/shared/log/journal.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const SaveMigrations := preload("res://src/shared/world/save_migrations.gd")
const OwnPlayer := preload("res://src/shared/game/own_player.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const SavesFile := preload("res://src/client/ui/saves_file.gd")

const KIND := "world"
const FORMAT := 1
## The world's folder in the zip.
const WORLD := "world/"
## What of access.json goes along, by what it is: who may not come in and who may, and the names given up for others.
const LISTS := {"banned_keys": TYPE_DICTIONARY, "banned_names": TYPE_ARRAY, "listed": TYPE_ARRAY,
	"listed_keys": TYPE_DICTIONARY, "retired": TYPE_ARRAY, "listed_only": TYPE_BOOL}
## Where a world taken in is laid out, and the one it takes the place of until it has.
const STAGE := "user://world_import"
const BEFORE := "user://world_before"
## The most a file of each kind may take, in bytes: world.json, access.json, a character, a chunk; and how many there are.
const WORLD_MAX := 128 << 20
const ACCESS_MAX := 4 << 20
const PLAYER_MAX := 4 << 20
const CHUNK_MAX := 4 << 20
const FILES_MAX := 200000
## Characters read to be shown (people), at most, and the letters of a name.
const SHOWN := 64
const NAME_MOST := 24

## What the packing or the taking came to: "files", "bytes" of the zip packed, "skipped" files left out, "mods" files of
## mods taken, "error" a key of what went wrong or "".
var out := {"files": 0, "bytes": 0, "skipped": 0, "mods": 0, "error": ""}
## The world in the file `open`ed: a row as WorldStore.list_worlds gives one, `dir` where it goes, with `people` (of),
## `here` the row of the world that stands there now ({} for none) and `missing` the bundles this game has not.
var world := {}
## What is to do: [name in the zip, path or bytes] each, and how far it has gone.
var _todo: Array = []
var _at := 0
var _zip := ""
var _packer: ZIPPacker
var _reader: ZIPReader
var _sizes := {}
var _meta := {}
var _dir := ""
var _keys: Array = []


## The name the file of world `w` (a row of WorldStore.list_worlds) is offered under.
static func file_name(w: Dictionary) -> String:
	return "%s-world-%d-day-%d.zip" % [Protocol.game_name().to_lower().replace(" ", "-"), int(w.seed), int(w.day)]


## Those who have a character in the world of folder `dir`, the player of `keys` first, then those saved last: {"name",
## "record", "mine", "saved"} each, SHOWN at most.
static func people(dir: String, keys: Array) -> Array:
	var records := {}
	var at := dir + "/" + WorldStore.PLAYERS
	var files := Array(DirAccess.get_files_at(at)) if DirAccess.dir_exists_absolute(at) else []
	for f: String in files.filter(func(n: String) -> bool: return n == OwnPlayer.FILE.get_file() or _is_player(n)).slice(0, SHOWN):
		records[WorldStore.PLAYERS + "/" + f] = WorldStore.read_json_at(at + "/" + f)
	return _people(records, keys)


## `people` of the records `records` by their files. The world's own character is the player's, as whoever plays it goes on
## as that one, but for a copy of somebody else's world where the player has one of their own.
static func _people(records: Dictionary, keys: Array) -> Array:
	var mine := keys.filter(func(k: String) -> bool: return k != "").map(func(k: String) -> String:
		return OwnPlayer.file_of(OwnPlayer.name_of(k)))
	var own := OwnPlayer.FILE if records.has(OwnPlayer.FILE) else ""
	var list := []
	for file: String in records:
		var d: Dictionary = records[file]
		if not SaveMigrations.readable(d) or not d.get("inventory") is Dictionary:
			continue
		list.append({"name": Protocol.clean_text(str(d.get("name", "")), NAME_MOST), "record": d,
			"mine": file == own if own != "" else file in mine, "saved": str(d.get("saved", ""))})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.mine and not b.mine if a.mine != b.mine else a.saved > b.saved)
	return list


# --- Giving it away -------------------------------------------------------------------------------

## Starts packing the world of folder `dir` into the zip `to` for the player of `keys` (ServerLink.own_keys) to give away,
## with the files of their own mods `mods` ({path inside content/: where it lies}); false (with `out.error`) when it cannot be.
func pack(dir: String, keys: Array, to: String, mods := own_mods(dir)) -> bool:
	_dir = dir
	_zip = to
	_meta = WorldStore.read_world(dir).meta
	if _meta.is_empty() or keys.is_empty() or keys[0] == "" or OwnPlayer.look(dir, keys).ask:
		out.error = "[the_world_cannot_be_read]"
		return false
	_meta[WorldStore.ID] = _id_of(dir, _meta)
	var given := _meta.duplicate()
	var own := OwnPlayer.handed(dir, keys, given)
	_packer = ZIPPacker.new()
	if _packer.open(to) != OK:
		_packer = null
		out.error = "[the_file_could_not_be_written]"
		return false
	_todo = [[SavesFile.MANIFEST, _text({"kind": KIND, "format": FORMAT, "game": Protocol.game_name(),
		"version": Protocol.build_version(), "platform": OS.get_name(), "made": Time.get_datetime_string_from_system()}, "\t")],
		[WORLD + WorldStore.WORLD, _text(given)]]
	var access := lists_of(WorldStore.read_json_at(dir + "/" + WorldStore.ACCESS))
	if not access.is_empty():
		_todo.append([WORLD + WorldStore.ACCESS, _text(access)])
	if own.file != "":
		_todo.append([WORLD + own.file, _text(own.record)])
	var players := dir + "/" + WorldStore.PLAYERS
	for f in DirAccess.get_files_at(players) if DirAccess.dir_exists_absolute(players) else PackedStringArray():
		var file := WorldStore.PLAYERS + "/" + f
		if _is_player(f) and file != own.file:
			_todo.append([WORLD + file, dir + "/" + file])
	var chunks := dir + "/chunks"
	for f in DirAccess.get_files_at(chunks) if DirAccess.dir_exists_absolute(chunks) else PackedStringArray():
		if _is_chunk(f):
			_todo.append([WORLD + "chunks/" + f, chunks + "/" + f])
	for rel: String in mods:
		_todo.append(["content/" + rel, mods[rel]])
	return true


## The files of one's own mods (ModFiles.extra) the world of folder `dir` is played with: {path inside content/: where it
## lies}. Those of other mods stay: a list of what the player has is nobody's business.
static func own_mods(dir: String) -> Dictionary:
	var found := {}
	var mine := ModFiles.extra()
	if mine.is_empty():
		return found
	var bundles := Mods.of_world(WorldStore.read_world(dir).meta)
	var mods := {}
	for b: String in bundles:
		mods[b.get_slice("/", 0)] = true
	for rel: String in ModFiles.of_set(mine, bundles):
		if mods.has(rel.get_slice("/", 0)):
			found[rel] = ModFiles.extra_dir.path_join(rel)
	return found


## Of a server's lists `access` those that go along with its world (LISTS), as they may be; {} for none.
static func lists_of(access: Dictionary) -> Dictionary:
	var found := {}
	for k: String in LISTS:
		if typeof(access.get(k)) == LISTS[k]:
			found[k] = access[k]
	return found


## The number of the world of folder `dir` and world.json `meta`: one saved before there were any got it when it was given
## away first (WorldStore.mark_handed).
static func _id_of(dir: String, meta: Dictionary) -> String:
	var id: Variant = meta.get(WorldStore.ID, WorldStore.read_json_at(dir + "/" + WorldStore.HANDED).get(WorldStore.ID))
	return id if WorldStore.is_number(id) else WorldStore.id_of({})


# --- Taking it in ---------------------------------------------------------------------------------

## Reads what zip `zip` is for the player of `keys` (`world`); false (with `out.error`) when it is no file of a world this
## game can take. Nothing is written yet.
func open(zip: String, keys: Array) -> bool:
	_zip = zip
	_keys = keys
	_reader = ZIPReader.new()
	if _reader.open(zip) != OK:
		_reader = null
		return _refuse("[this_is_not_a_zip]")
	_sizes = ModZip.sizes_at(zip)
	var note := _json(SavesFile.MANIFEST, WORLD_MAX)
	if note.get("kind") == SavesFile.KIND:
		return _refuse("[a_file_of_all_saves]")
	if note.get("kind") != KIND or _sizes.size() > FILES_MAX:
		return _refuse("[not_a_file_of_a_world]")
	var read := _json(WORLD + WorldStore.WORLD, WORLD_MAX)
	if int(note.get("format", 0)) > FORMAT or read.has("format") and not SaveMigrations.readable(read):
		return _refuse("[file_of_a_newer_game]")
	if not WorldStore.usable(read) or int(read.seed) < 0:
		return _refuse("[not_a_file_of_a_world]")
	_meta = SaveMigrations.world(read)
	_meta[WorldStore.ID] = WorldStore.id_of(_meta)
	var settings := WorldStore.settings_of(_meta)
	_dir = WorldStore.world_dir(int(_meta.seed), settings)
	var records := {}
	for name: String in _sizes:
		if name.begins_with(WORLD + WorldStore.PLAYERS + "/") and _place(name) != "" and records.size() < SHOWN:
			records[name.trim_prefix(WORLD)] = _json(name, PLAYER_MAX)
	var here := WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.dir == _dir)
	var sky: Variant = _meta.get("sky")
	world = {"dir": _dir, "seed": int(_meta.seed), "settings": settings, "mods": Array(_meta.get("mods", [])),
		"day": int(sky.get("day", 1)) if sky is Dictionary else 1, "saved": str(_meta.get("saved", "")),
		"played": float(_meta.get("played", 0.0)), "id": _meta[WorldStore.ID], "handed": false,
		"people": _people(records, keys), "here": here[0] if not here.is_empty() else {}, "missing": Mods.missing(_meta)}
	return true


## Whether the world that stands where the file's goes is another one, of the same seed and settings.
func other() -> bool:
	return not world.here.is_empty() and world.here.id != world.id


## Whether the player is to say that the file's world takes the place of the one here (`world.here`): not when that is the
## same one, given away and not played since.
func asks() -> bool:
	return not world.here.is_empty() and (other() or not world.here.handed)


func _refuse(why: String) -> bool:
	out.error = why
	close()
	return false


## The file is not taken in.
func close() -> void:
	if _reader != null:
		_reader.close()
		_reader = null


## Starts taking the file `open`ed in, its own mods' files into `mods` ("" for nowhere): those of here stay.
func take(mods := ModFiles.extra_dir) -> void:
	WorldStore.erase_dir(STAGE)
	_todo = []
	_at = 0
	var total := 0
	for name: String in _sizes:
		var path := _place(name)
		if path == "" and mods != "" and name.begins_with("content/") and _sizes[name] <= ModFiles.FILE_MAX:
			var rel := name.trim_prefix("content/")
			path = mods.path_join(rel) if ModFiles.valid_path(rel) and not FileAccess.file_exists(mods.path_join(rel)) else ""
		if path == "" or total + _sizes[name] > SavesFile.ALL_MAX:
			out.skipped += 1
			continue
		if name in [WORLD + WorldStore.WORLD, WORLD + WorldStore.ACCESS]:
			continue
		total += _sizes[name]
		_todo.append([name, path])


## Where file `name` of the zip is laid out, "" for one that is none of a world's or larger than its kind may be.
func _place(name: String) -> String:
	if not name.begins_with(WORLD):
		return ""
	var rel := name.trim_prefix(WORLD)
	var folder := rel.get_base_dir()
	var file := rel.get_file()
	var most := 0
	if rel == WorldStore.WORLD:
		most = WORLD_MAX
	elif rel == WorldStore.ACCESS:
		most = ACCESS_MAX
	elif folder == WorldStore.PLAYERS and _is_player(file):
		most = PLAYER_MAX
	elif folder == "chunks" and _is_chunk(file):
		most = CHUNK_MAX
	return STAGE.path_join(rel) if _sizes.has(name) and _sizes[name] <= most else ""


## Whether `file` is named as a server's record of a player: the first half of the hash in their key.
static func _is_player(file: String) -> bool:
	var name := file.trim_suffix(".json")
	return file.ends_with(".json") and name.length() == OldKeys.NAMED and name.is_valid_hex_number() and name == name.to_lower()


## Whether `file` is named as a chunk's: where it lies.
static func _is_chunk(file: String) -> bool:
	var at := file.trim_suffix(".bin").split("_")
	return file.ends_with(".bin") and at.size() == 2 and str(at[0].to_int()) == at[0] and str(at[1].to_int()) == at[1]


## Does the next files for at most `budget_ms`; true once all are done: then the zip is packed, or the world stands in its
## place (`out.error` says when it does not).
func step(budget_ms: int) -> bool:
	var t := Time.get_ticks_msec()
	while _at < _todo.size():
		var f: Array = _todo[_at]
		_at += 1
		var bytes: PackedByteArray = f[1] if f[1] is PackedByteArray else (FileAccess.get_file_as_bytes(f[1]) if _packer != null
			else _reader.read_file(f[0]))
		if _packer != null:
			_count(not (bytes.is_empty() and f[1] is String and FileAccess.get_open_error() != OK) and _put(f[0], bytes))
		else:
			var is_mod: bool = f[0].begins_with("content/")
			var ok := (not is_mod or ModFiles.may_be(bytes, f[0].get_extension())) and SavesFile._write(f[1], bytes)
			_count(ok)
			if is_mod and ok:
				out.mods += 1
		if Time.get_ticks_msec() - t >= budget_ms:
			return false
	if _packer != null:
		_packed()
	elif _reader != null:
		_land()
	return true


func _count(ok: bool) -> void:
	out["files" if ok else "skipped"] += 1


## How far it has gone, in per cent.
func percent() -> int:
	return 100 if _todo.is_empty() else mini(100, roundi(100.0 * _at / _todo.size()))


## The zip is whole: the world here is marked as given away.
func _packed() -> void:
	var ok: bool = _packer.close() == OK and out.skipped == 0
	_packer = null
	if not ok:
		DirAccess.remove_absolute(_zip)
		out.error = "[the_file_could_not_be_written]"
		return
	out.bytes = FileAccess.get_size(_zip)
	Journal.info("save", "a world packed to be given away: %d files, %d bytes" % [out.files, out.bytes])


## The one who packed it has the file now: the world here says that it was given away (WorldStore.mark_handed).
func mark() -> void:
	WorldStore.mark_handed(_dir, _meta)


## All is laid out in STAGE: the player's own character is found among those there, world.json written, and the folder put
## in the place of the one here.
func _land() -> void:
	var access := lists_of(_json(WORLD + WorldStore.ACCESS, ACCESS_MAX))
	close()
	# Whatever the file says of whose the world is, it is nobody's until the one who takes it is found.
	_meta.own = 0
	var own := OwnPlayer.settle(STAGE, _keys, _meta)
	var ok: bool = OwnPlayer.is_new(own.record) or WorldStore.write_json_at(STAGE + "/" + OwnPlayer.FILE, own.record)
	if not access.is_empty():
		ok = WorldStore.write_json_at(STAGE + "/" + WorldStore.ACCESS, access) and ok
	_bring_map()
	ok = SavesFile._write(STAGE + "/" + WorldStore.WORLD, _text(_meta)) and ok
	ok = SavesFile._write(STAGE + "/" + WorldStore.SUMMARY, _text(WorldStore.summary_of(_meta))) and ok
	if out.mods > 0:
		ModFiles.read_extra()
	if not ok or not _swap():
		out.error = "[the_world_could_not_be_taken]"
		WorldStore.erase_dir(STAGE)
		return
	Journal.info("save", "a world taken from a file into %s: %d files, %d of mods, %d left out" % [_dir, out.files, out.mods,
		out.skipped], true)


## The player's own map of this world goes into its folder: the one they drew on its former server (MapKeeper keeps it by
## the world's number and the player's key), else that of the same world here, whichever was written last.
func _bring_map() -> void:
	var from := ""
	var latest := -1.0
	var places := []
	if not world.here.is_empty() and not other():
		places.append(_dir + "/map")
	if PlayerKey.known() != null:
		places.append("%s/%s/map" % [MapKeeper.root, WorldStore.map_name(world.id, Seal.name_of(Seal.public_of(PlayerKey.known())))])
	for at: String in places:
		var said: Variant = WorldStore.read_json_at(at + "/" + MapKeeper.MARKS.get_file()).get("saved", 0.0)
		if DirAccess.dir_exists_absolute(at) and (said is float or said is int) and float(said) > latest:
			from = at
			latest = float(said)
	if from == "":
		return
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".tmp"):
			SavesFile._write(STAGE + "/map/" + f, FileAccess.get_file_as_bytes(from + "/" + f))


## Puts STAGE in the place of the world's folder; the one there comes back when that fails.
func _swap() -> bool:
	WorldStore.erase_dir(BEFORE)
	var was := DirAccess.dir_exists_absolute(_dir)
	DirAccess.make_dir_recursive_absolute(_dir.get_base_dir())
	if was and DirAccess.rename_absolute(_dir, BEFORE) != OK:
		return false
	if DirAccess.rename_absolute(STAGE, _dir) != OK:
		if was:
			DirAccess.rename_absolute(BEFORE, _dir)
		return false
	WorldStore.erase_dir(BEFORE)
	return true


## The JSON object in file `name` of the zip, {} for none, one that cannot be read or one larger than `most`.
func _json(name: String, most: int) -> Dictionary:
	if not _sizes.has(name) or _sizes[name] > most:
		return {}
	var json := JSON.new()
	return json.data if json.parse(_reader.read_file(name).get_string_from_utf8()) == OK and json.data is Dictionary else {}


static func _text(d: Dictionary, indent := "") -> PackedByteArray:
	return JSON.stringify(d, indent).to_utf8_buffer()


## One file into the zip being packed.
func _put(name: String, bytes: PackedByteArray) -> bool:
	if _packer.start_file(name) != OK:
		return false
	var ok := _packer.write_file(bytes) == OK
	return _packer.close_file() == OK and ok
