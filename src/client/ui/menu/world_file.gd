extends RefCounted
## One world as a file to give to another player («Мир» → «Сохранить в файл…» → «Передать мир», decision 245, backlog 2ю item 6), and
## such a file taken in («Загрузить…»). It is made to be given away, so nothing of its giver's is in it that lets anybody in
## anywhere: no code of a character, no key, no password, no server's settings and not the map of the one who gives it. The
## saves' file (SavesFile) has all of these and is for the player's own other device.
##
## The zip: SavesFile.MANIFEST with `kind` KIND, which a game that knows no such file refuses as no file of saves, and
## under WORLD the folder of the world as a server keeps it (WorldStore): world.json, the chunks changed, the characters of
## all who played there by the hash of their key (the giver's too: OwnPlayer.handed), who is banned and who is on the list
## (LISTS; no owner, host, author or cheater: whoever makes the server names their own). `content/<path>`: the files of the
## mods it is played with that the game does not bring itself (own_mods). Not in it: the map explored, the characters set aside,
## the backup, what else lies in the folder.
##
## Taking it in: nothing the file says is trusted. Only names of the shapes above are read, each no larger than its kind
## may be by the zip's own list; the lists are read again by name; world.json is written anew with the number of the player
## who takes it (OwnPlayer.settle: their character is found by their key). It is laid out in STAGE and takes the place of
## the folder in one move, so a run cut short leaves what was there (_swap, mend). A mod comes whole and only where there is
## none of its name, the game's own never (`brings`). The map the player drew of that world on its former server becomes the
## world's own (_bring_map).
##
## «Для себя» («Мир в файл», WorldToFile) is the same file with the player's own map of the world and their character beside it
## (CharacterFile.CHARACTER): on another device of theirs the character plays from then on, and finds itself in the world.
##
## An object packs one file or takes one, a few files a `step`, as SavesFile does. No interface in it: HandWorld, TakeWorld.

const Journal := preload("res://src/shared/log/journal.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const SaveMigrations := preload("res://src/shared/world/save_migrations.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const OwnMods := preload("res://src/shared/content/own_mods.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const CharacterFile := preload("res://src/client/ui/character/character_file.gd")

const KIND := SavesFile.ONE_WORLD
const FORMAT := 1
## The world's folder in the zip, and that of the mods that come with it.
const WORLD := "world/"
const CHUNKS := WORLD + "chunks/"
const MAP := WORLD + "map/"
const MODS := "content/"
## What makes a folder a mod: written last of its files, so one that came in part is none and comes again.
const MOD := "/mod.yaml"
## What of access.json goes along, by what it is: who may not come in and who may, and the names given up for others.
const LISTS := {"banned_keys": TYPE_DICTIONARY, "banned_names": TYPE_ARRAY, "listed": TYPE_ARRAY,
	"listed_keys": TYPE_DICTIONARY, "retired": TYPE_ARRAY, "listed_only": TYPE_BOOL}
## Where a world taken in is laid out before it takes its place.
const STAGE := "user://world_import"
## The most a file of each kind may take, in bytes: world.json, access.json (and the zip's own note), a character, a chunk; and
## how many of them a zip may hold (its list counts no more, ModZip.sizes_at).
const WORLD_MAX := 64 << 20
const ACCESS_MAX := 4 << 20
const PLAYER_MAX := 4 << 20
const CHUNK_MAX := 4 << 20
## The most a chunk's record unpacks to (_chunk_of), as a server's (RemoteGen.CHUNK_MOST), and the pieces the engine packs a
## file in.
const CHUNK_MOST := 8 << 20
const BLOCK := 4096
## The columns of a chunk (WorldData.LAYER).
const COLUMNS := 256
const FILES_MAX := 65000
## Time a frame the packing may take (run).
const STEP_MS := 12
## Characters read to be shown (people), at most, and the letters of a name.
const SHOWN := 64
## Letters of the name of a file of the map, at most.
const MAP_NAME := 40
const NAME_MOST := 24

## What the packing or the taking came to: "files", "bytes" of the zip packed, "skipped" files left out, "mods" files of
## mods taken, "error" a key of what went wrong or "".
var out := {"files": 0, "bytes": 0, "skipped": 0, "mods": 0, "error": ""}
## The world in the file `open`ed: a row as WorldStore.list_worlds gives one, `dir` where it goes, with `people` (of),
## `here` the row of the world that stands there now ({} for none), `brings` the mods that come with it and `missing` the
## bundles of it that this game has not and that do not come.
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
## The folder the mods that come go into (OwnMods.root).
var _mods := ""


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

## Starts packing the world of folder `dir` into the zip `to` for the player of `keys` (ServerLink.own_keys) to give away; false
## (with `out.error`) when it cannot be. Nothing may write into the folder till it is done.
##
## `others`: the keys of the device's other characters (ServerLink.other_keys), one of whom may be the world's own. `given_as`: the
## player's character (PlayerCode.given), for a file of their own.
func pack(dir: String, keys: Array, to: String, others := [], given_as := {}) -> bool:
	_dir = dir
	_zip = to
	_meta = WorldStore.read_world(dir).meta
	var whose: String = OwnPlayer.look(dir, keys, others).other if not keys.is_empty() else ""
	var of := keys if whose == "" else [whose]
	if _meta.is_empty() or keys.is_empty() or keys[0] == "" or OwnPlayer.look(dir, of).ask:
		out.error = "[the_world_cannot_be_read]"
		return false
	_meta[WorldStore.ID] = _id_of(dir, _meta)
	var given := _meta.duplicate()
	var own := OwnPlayer.handed(dir, of, given)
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
	for mod in own_mods(_meta.get("mods", [])):
		var files: Array[String] = []
		ModZip._files(OwnMods.root().path_join(mod), "", files)
		for f in files:
			if ModFiles.valid_path(mod.path_join(f)):
				_todo.append([MODS + mod.path_join(f), OwnMods.root().path_join(mod).path_join(f)])
	if not given_as.is_empty():
		_todo.append([CharacterFile.CHARACTER, _text(given_as)])
		var map := _map_of(dir, keys)
		for f in DirAccess.get_files_at(map) if DirAccess.dir_exists_absolute(map) else PackedStringArray():
			if _is_map(f):
				_todo.append([MAP + f, map + "/" + f])
	if _todo.size() > FILES_MAX:
		_packer.close()
		_packer = null
		DirAccess.remove_absolute(to)
		out.error = "[the_file_could_not_be_written]"
		return false
	return true


## The folder of the map that the player of `keys` drew of the world in folder `dir`: it waits beside the world's own where another
## character of the device played there last (MapKeeper.take_turn).
static func _map_of(dir: String, keys: Array) -> String:
	for key: String in keys:
		var waits := "%s/%s/%s" % [dir, WorldStore.MAPS, OwnPlayer.name_of(key)]
		if key != "" and DirAccess.dir_exists_absolute(waits):
			return waits
	return dir + "/map"


## Packs world `w` (a row of WorldStore.list_worlds) into SavesFile.PACKED a few files a frame, `told` how far in percent: the
## world in play is written first and not again till it is done, so the file is of one moment. Whether it is packed
## (`out.error` says why not: somebody else on this computer plays it, SaveGame.taken).
func run(game, w: Dictionary, told: Callable, given_as := {}) -> bool:
	if game.save.taken(w.dir):
		out.error = "[world_played_already]"
		return false
	game.save.flush()
	var was: bool = game.save.active
	game.save.active = false
	if pack(w.dir, game.link.own_keys(), SavesFile.PACKED, game.link.other_keys(), given_as):
		while not step(STEP_MS):
			told.call(percent())
			await game.get_tree().process_frame
	game.save.active = was
	return out.error == ""


## The mods of a world's `bundles` (world.json's `mods`) that the game does not bring itself and that lie here: one's own, those
## taken from others. The other player has none of them. What else lies there stays: a list of it is nobody's business.
static func own_mods(bundles: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for b: Variant in bundles:
		var mod: String = b.get_slice("/", 0) if b is String else ""
		if OwnMods.valid_id(mod) and not mod in found and not _built_in(mod) \
				and FileAccess.file_exists(OwnMods.root().path_join(mod) + MOD):
			found.append(mod)
	return found


## Whether mod `mod` is one the game itself brings.
static func _built_in(mod: String) -> bool:
	return DirAccess.dir_exists_absolute(ModFiles.BUILT_IN.path_join(mod))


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
## game can take. Nothing is written yet. The mods that come would go into the folder `mods`.
func open(zip: String, keys: Array, mods := OwnMods.root()) -> bool:
	# What stops halfway on something nobody thought of is none either.
	out.error = "[not_a_file_of_a_world]"
	_zip = zip
	_keys = keys
	_mods = mods
	_reader = ZIPReader.new()
	if _reader.open(zip) != OK:
		_reader = null
		return _refuse("[this_is_not_a_zip]")
	_sizes = ModZip.sizes_at(zip)
	var note := _json(SavesFile.MANIFEST, ACCESS_MAX)
	if note.get("kind") == SavesFile.KIND:
		return _refuse("[a_file_of_all_saves]")
	# Every file is weighed by the zip's list before it is read: one that is not in it, or twice, could be of any size.
	var names := _reader.get_files()
	if note.get("kind") != KIND or names.size() != _sizes.size() or names.size() > FILES_MAX \
			or not Array(names).all(func(n: String) -> bool: return _sizes.has(n)):
		return _refuse("[not_a_file_of_a_world]")
	var read := _json(WORLD + WorldStore.WORLD, WORLD_MAX)
	if _number(note.get("format")) > FORMAT or read.has("format") and not SaveMigrations.readable(read):
		return _refuse("[file_of_a_newer_game]")
	if not WorldStore.usable(read) or int(read.seed) < 0 or not _listable(read):
		return _refuse("[not_a_file_of_a_world]")
	_meta = SaveMigrations.world(read)
	_meta[WorldStore.ID] = WorldStore.id_of(_meta)
	var settings := WorldStore.settings_of(_meta)
	_dir = WorldStore.world_dir(int(_meta.seed), settings)
	# A character comes only as one this game could have written (PlayerCode.take_given looks at it again).
	var who := _json(CharacterFile.CHARACTER, CharacterFile.MOST)
	var theirs := PlayerCode.keys_of_given(who)
	var records := {}
	var brings := []
	for name: String in _sizes:
		if name.begins_with(WORLD + WorldStore.PLAYERS + "/") and _place(name) != "" and records.size() < SHOWN:
			records[name.trim_prefix(WORLD)] = _json(name, PLAYER_MAX)
		elif name == MODS + name.get_slice("/", 1) + MOD:
			var mod := name.get_slice("/", 1)
			if OwnMods.valid_id(mod) and not _built_in(mod) and not FileAccess.file_exists(mods.path_join(mod) + MOD):
				brings.append(mod)
	world = {"dir": _dir, "seed": int(_meta.seed), "settings": settings, "mods": _meta.get("mods", []).filter(func(m: Variant) -> bool: return m is String),
		"day": int(_meta.get("sky", {}).get("day", 1)), "saved": _meta.get("saved", ""), "played": float(_meta.get("played", 0.0)),
		"id": _meta[WorldStore.ID], "handed": false, "people": _people(records, theirs + keys), "who": who if not theirs.is_empty() else {}, "here": _here(), "brings": brings,
		"missing": Mods.missing(_meta).filter(func(b: String) -> bool: return not b.get_slice("/", 0) in brings)}
	out.error = ""
	return true


## Whether what a list of worlds reads of world.json `meta` is all of the kind it takes it for (WorldStore.list_worlds): one
## that is not would leave the player without the whole list.
static func _listable(meta: Dictionary) -> bool:
	var settings: Variant = meta.get("settings", {})
	var sky: Variant = meta.get("sky", {})
	return settings is Dictionary and settings.values().all(_finite) and sky is Dictionary and _finite(sky.get("day", 1.0)) \
		and meta.get("mods", []) is Array and meta.get("saved", "") is String and _finite(meta.get("played", 0.0))


static func _finite(v: Variant) -> bool:
	return v is float and is_finite(v)


static func _number(v: Variant) -> float:
	return v if v is float else 0.0


## The row of the world that stands where the file's goes, {} for none. One given away before there were numbers says which
## one it is beside it (WorldStore.mark_handed).
func _here() -> Dictionary:
	for w: Dictionary in WorldStore.list_worlds():
		if w.dir == _dir:
			if w.id == "":
				w.id = str(WorldStore.read_json_at(_dir + "/" + WorldStore.HANDED).get(WorldStore.ID, ""))
			return w
	return {}


## Whether the world that stands where the file's goes is another one, of the same seed and settings.
func other() -> bool:
	return not world.here.is_empty() and world.here.id != world.id


## Whether the player is to say that the file's world takes the place of the one here (`world.here`): not when that is the
## same one, given away, not played since and no later than the file's.
func asks() -> bool:
	return not world.here.is_empty() and (other() or not world.here.handed or world.here.saved > world.saved)


func _refuse(why: String) -> bool:
	out.error = why
	close()
	return false


## The player goes on as the character that came with the file (`world.who`), or as they were: `keys` are theirs now.
func taken_by(keys: Array) -> void:
	_keys = keys


## The file is not taken in.
func close() -> void:
	if _reader != null:
		_reader.close()
		_reader = null


## Starts taking the file `open`ed in, with the mods it brings.
func take() -> void:
	WorldStore.erase_dir(STAGE)
	_todo = []
	_at = 0
	var last := []
	var total := 0
	for name: String in _sizes:
		if name == SavesFile.MANIFEST or name.ends_with("/"):
			continue
		var path := _place(name)
		if name.begins_with(MODS) and name.get_slice("/", 1) in world.brings and _sizes[name] <= ModFiles.FILE_MAX \
				and ModFiles.valid_path(name.trim_prefix(MODS)):
			path = _mods.path_join(name.trim_prefix(MODS))
		if path == "" or total + _sizes[name] > SavesFile.ALL_MAX:
			out.skipped += 1
			continue
		total += _sizes[name]
		if name == MODS + name.get_slice("/", 1) + MOD:
			last.append([name, path])
		elif not name in [WORLD + WorldStore.WORLD, WORLD + WorldStore.ACCESS]:
			# Those two are written anew as the world lands (_land).
			_todo.append([name, path])
	_todo.append_array(last)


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
	elif folder == "chunks" and _is_chunk(file) or folder == "map" and _is_map(file) and not world.get("who", {}).is_empty():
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


## Whether `file` is named as one of the player's map (MapKeeper).
static func _is_map(file: String) -> bool:
	return file.get_extension() in ["bin", "json"] and file.length() <= MAP_NAME \
		and ("_" + file.get_basename().replace("-", "_")).is_valid_ascii_identifier()


## The record in `bytes`, a chunk's file (WorldStore.write_chunk), {} when it is none. The engine makes the room such a
## file names before it reads on, so what the file says of its sizes is weighed here first.
static func _chunk_of(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 20 or bytes.slice(0, 4).get_string_from_ascii() != "GCPF" or bytes.decode_u32(4) != FileAccess.COMPRESSION_ZSTD \
			or bytes.decode_u32(8) != BLOCK or bytes.decode_u32(12) > CHUNK_MOST:
		return {}
	var size := bytes.decode_u32(12)
	var blocks := size / BLOCK + 1
	var at := 16 + blocks * 4
	var raw := PackedByteArray()
	for i in blocks if at <= bytes.size() else 0:
		var packed := bytes.decode_u32(16 + i * 4)
		var holds := mini(BLOCK, size - i * BLOCK)
		if packed > bytes.size() - at:
			return {}
		if holds > 0:
			raw.append_array(bytes.slice(at, at + packed).decompress(holds, FileAccess.COMPRESSION_ZSTD))
		at += packed
	if raw.size() != size or size < 8 or raw.decode_u32(0) != size - 4:
		return {}
	var d: Variant = bytes_to_var(raw.slice(4))
	return d if d is Dictionary else {}


## Whether `bytes`, the file `file` of a chunk, hold one the game can lay out at that place: a number no material has, a level over
## the world's top or no tree among those it planted would hold it there for good. A chunk left out is made as it was at first.
func _chunk_fits(file: String, bytes: PackedByteArray) -> bool:
	var d := _chunk_of(bytes)
	var at := file.trim_suffix(".bin").split("_")
	if not d.get("key") is Vector2i or d.key != Vector2i(at[0].to_int(), at[1].to_int()) or not d.get("levels") is int \
			or d.levels < 1 or d.levels > 62:
		return false
	for name: String in ["cells", "natural", "shapes"]:
		if not d.get(name) is PackedByteArray or d[name].size() != COLUMNS * d.levels:
			return false
	for name: String in ["air", "water", "leaf", "logs", "wild", "sloped", "corner"]:
		if not d.get(name) is PackedInt64Array or d[name].size() != COLUMNS:
			return false
		for levels: int in d[name]:
			if levels >> d.levels != 0:
				return false
	var planted: Variant = d.get("planted", [])
	return Array(d.cells).max() < _materials(d.get("order", 0)) and planted is Array and planted.all(func(t: Variant) -> bool: return t is Array)


## How many materials the cells of a chunk are numbered in that names `order` of the world's `numberings` (Numbering.of_world).
func _materials(order: Variant) -> int:
	var orders: Variant = _meta.get("numberings")
	if not orders is Array or orders.is_empty():
		return WorldStore.materials_of(_meta).size()
	var of: Variant = orders[order if order is int and order >= 0 and order < orders.size() else 0]
	return of.materials.size() if of is Dictionary and of.get("materials") is Array else 0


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
			var is_mod: bool = f[0].begins_with(MODS)
			var fits: bool = ModFiles.may_be(bytes, f[0].get_extension()) if is_mod \
				else not f[0].begins_with(CHUNKS) or _chunk_fits(f[0].get_file(), bytes)
			var ok := fits and SavesFile._write(f[1], bytes)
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


## The zip is whole, unless a file was left out.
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
	WorldStore.mark_handed(_dir, _meta[WorldStore.ID])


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
	# Read back as the game will: a number JSON has no word for (1e999 comes in as infinity) would leave a world nobody opens.
	ok = ok and WorldStore.usable(WorldStore.read_json_at(STAGE + "/" + WorldStore.WORLD))
	ok = ok and (OwnPlayer.is_new(own.record) or not WorldStore.read_json_at(STAGE + "/" + OwnPlayer.FILE).is_empty())
	if out.mods > 0:
		ModFiles.read_extra()
	if not ok or not _swap():
		out.error = "[the_world_could_not_be_taken]"
		WorldStore.erase_dir(STAGE)
		return
	Journal.info("save", "a world taken from a file into %s: %d files, %d of mods, %d left out" % [_dir, out.files, out.mods,
		out.skipped], true)


## The player's own map of this world goes into its folder, where the file brought none: the one they drew on its former server (MapKeeper keeps it by
## the world's number and the player's key), else that of the same world here, whichever was written last.
func _bring_map() -> void:
	var from := ""
	var latest := -1.0
	var places := []
	if not world.here.is_empty() and not other():
		places.append(_dir + "/map")
	if PlayerKey.known() != null:
		places.append("%s/%s/map" % [WorldStore.root.get_base_dir().path_join(SavesFile.MAPS),
			WorldStore.map_name(world.id, Seal.name_of(Seal.public_of(PlayerKey.known())))])
	for at: String in places:
		var said: Variant = WorldStore.read_json_at(at + "/" + SavesFile.MAP_SAVED.get_file()).get("saved", 0.0)
		if DirAccess.dir_exists_absolute(at) and (said is float or said is int) and float(said) > latest:
			from = at
			latest = float(said)
	if from == "":
		return
	if not DirAccess.dir_exists_absolute(STAGE + "/map"):
		_bring(from, "map")
	# What the player's other characters drew there waits beside it (MapKeeper.take_turn).
	var others := from.get_base_dir() + "/" + WorldStore.MAPS
	for name in DirAccess.get_directories_at(others) if DirAccess.dir_exists_absolute(others) else PackedStringArray():
		_bring(others + "/" + name, WorldStore.MAPS + "/" + name)


## The files of folder `from` go into folder `to` of STAGE.
static func _bring(from: String, to: String) -> void:
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".tmp"):
			SavesFile._write("%s/%s/%s" % [STAGE, to, f], FileAccess.get_file_as_bytes(from + "/" + f))


## Puts STAGE in the place of the world's folder, which stands aside till then: it is back when that fails.
func _swap() -> bool:
	mend()
	DirAccess.make_dir_recursive_absolute(WorldStore.root)
	DirAccess.make_dir_recursive_absolute(_aside())
	var ok := not DirAccess.dir_exists_absolute(_dir) or DirAccess.rename_absolute(_dir, _aside().path_join(_dir.get_file())) == OK
	ok = ok and DirAccess.rename_absolute(STAGE, _dir) == OK
	mend()
	return ok


## Where a world stands while the file's takes its place: beside the worlds, under its folder's name.
static func _aside() -> String:
	return WorldStore.root + WorldStore.ASIDE


## A world set aside (_swap) whose place is empty goes back into it: the file's never came, the game was stopped midway
## (SaveChoice.choose_world looks at the start). One whose place is taken has given it.
static func mend() -> void:
	if not DirAccess.dir_exists_absolute(_aside()):
		return
	for name in DirAccess.get_directories_at(_aside()):
		var place := WorldStore.root.path_join(name)
		if DirAccess.dir_exists_absolute(place):
			# The copies kept of the one that gave its place stay with the folder (WorldCopies).
			DirAccess.rename_absolute(_aside().path_join(name).path_join(WorldStore.BACKUPS), place.path_join(WorldStore.BACKUPS))
			WorldStore.erase_dir(_aside().path_join(name))
		elif DirAccess.rename_absolute(_aside().path_join(name), place) == OK:
			Journal.warn("save", "%s is back in its place: the world from a file did not take it" % place, true)
	DirAccess.remove_absolute(_aside())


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
