extends RefCounted
## The saves as one file («Настройки» → «Другое» → «Сохранения», the user's ask 2026-12-12):
## «Выгрузить в файл» packs the worlds, the settings and one's own mods into a zip kept where
## the player says (the system's save dialog; the browser downloads it; on Android it goes into
## Download/<the game> through MediaStore, AndroidFiles), «Загрузить из файла» takes such a zip
## back in (the system's file picker, on Android one the game opens itself and reads by the
## address it answers with, AndroidFiles; a file input of the page in the browser). So the saves
## go to another device or are kept aside.
##
## The zip: MANIFEST (what it is: {"kind": "saves", the game, its version, the platform,
## when}), `user/<path>` for the files of user:// that KEPT names (the worlds' folder, the player's maps of the
## servers' worlds, the settings' files), `content/<path>` for one's own mods (ModFiles.extra_dir). A packing or a
## taking is an object of this script that does a few files a `step`, so the menu shows how
## far it is and the frame never stops long. Taking in: a world of here stays when it was saved
## later than the file's (else the player is asked, `replaces`, and the file's takes its folder whole), and so does a map of a server's world; the mods' and
## the settings' files of the zip take the place of those here, the settings last. The player's character on servers (the
## code and the device's key pair, PlayerCode) comes too: at once to a device whose player has been on no server yet; where
## another one plays the player is asked who goes on (`asks`, FileCharacter, then `settle`), and the list of servers with
## the player's name waits for the answer, for it is that character's. The maps come with a character new here (their names
## are of its device, WorldStore.map_name); nothing else is written
## (the paths of KEPT, the mods' valid paths), and each file's size is read from the zip's
## own list before it is unpacked (ModZip.sizes_at). The caller then starts the game again
## from the menu (Main.restart), which reads them all anew.

const Journal := preload("res://src/shared/log/journal.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const SystemFileDialog := preload("res://src/client/ui/settings/system_file_dialog.gd")
const AndroidFiles := preload("res://src/client/ui/settings/android_files.gd")
const PicturePick := preload("res://src/client/ui/editor/picture_pick.gd")
const Share := preload("res://src/client/common/share.gd")
const Works := preload("res://src/client/ui/editor/works.gd")
const BuildCopies := preload("res://src/client/input/building/build_copies.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const ServerList := preload("res://src/client/net/server_list.gd")

## The folder of the worlds under user:// (WorldStore.root's name) and of the maps of the servers' worlds
## (MapKeeper.root's), a folder a world in each; and the file of a map that says when it was saved (MapKeeper.MARKS).
const WORLDS := "saves"
const MAPS := "maps"
const MAP_SAVED := "map/marks.json"
## The files of the device's key pair (PlayerKey.path's name), of the player's code (PlayerCode.path's), of the servers
## joined (ServerList.path's), of the editors' works (Works.PATH's) and of the biomes the player was in (KnownBiomes.path's).
const KEY := "player.key"
const CODE := "player.code"
const SERVERS := "servers.cfg"
const WORKS := "works.json"
const BIOMES := "biomes.json"
## The copies of buildings (BuildCopies.PATH's name).
const COPIES := "building_copies.json"
## What of user:// the zip holds: the worlds, the maps and the settings' files (Settings, ServerList,
## who the player is to servers, the server's config, BookMarks, Updates, NewsMarks, what is pinned on the screen and the
## newcomer's hints), the works of the editors (Works), the biomes the player was in (KnownBiomes) and the copies of buildings
## (BuildCopies): these three are taken in beside those of here, none of which goes. A file the
## game keeps for the player from now on goes here too; caches, logs and the journal stay out.
const KEPT := [WORLDS, MAPS, "settings.cfg", SERVERS, KEY, CODE, "server.cfg", "book.cfg", "versions.cfg", "news.cfg",
	"pinned.cfg", "pinned_errands.cfg", "first_day.cfg", WORKS, BIOMES, COPIES]
## The zip's own note, what it says it is, and the way its files are laid out.
const MANIFEST := "saves.json"
const KIND := "saves"
const FORMAT := 1
## What the note says of a zip with one world for another player (WorldFile).
const ONE_WORLD := "world"
## Where the zip is packed before it is handed over, and where one picked is copied to be read.
const PACKED := "user://saves_export.zip"
const COPY := "user://saves_import.zip"
## How often the game looks whether the picker it opened on Android answered, how long it waits
## for an answer once it is back from the picker (a gap of BACK_GAP_MS between two looks: the
## picker covered it), and how long while no gap came (AndroidFiles.open_picker).
const LOOK_S := 0.25
const BACK_GAP_MS := 2000
const BACK_MS := 5000
const OPEN_MS := 300000
## This script, for the looks' plain callable (nothing the timer keeps to free).
const PATH := "res://src/client/ui/settings/saves_file.gd"
## Bytes of one file of the zip taken at most (by the zip's list), and of all of them.
const FILE_MAX := 128 << 20
## Bytes at most of a file that says who the player is (KEY, CODE, SERVERS).
const WHO_MAX := 1 << 20
const ALL_MAX := 2048 << 20
## Folders a world's file may lie in at most under its world's folder, and letters in a name.
const DEPTH := 4
const NAME_MAX := 64
## Bytes a copy moves at once.
const BLOCK := 1 << 20
const FILTERS := ["*.zip;ZIP;application/zip"]

## The menu shows «Сохранения» where the system has no file dialogs either (the screenshots
## under Xvfb).
static var everywhere := false

## The picker the game opened on Android: whom its file goes to (`done` of pick), when it opened,
## when the game last looked, and when it came back from the picker (0 before).
static var _picked := Callable()
## The name of the file picked last, or its address: a zip of one mod is called by it (ModZip.mod_name).
static var picked_name := ""
static var _opened_at := 0
static var _looked_at := 0
static var _back_at := 0
## The file handed over last on Android: its address in the shared Downloads (a Java Uri), null for none.
static var _shared: Variant = null

## What the packing or the taking came to: "files" packed or taken, "worlds" packed or taken,
## "kept" worlds of here that stayed (saved later than the file's), "skipped" files left out,
## "mods" own mods' files and "settings" settings' files taken, "bytes" of the zip packed,
## "error" a key of what went wrong or "".
var out := {"files": 0, "worlds": 0, "kept": 0, "skipped": 0, "mods": 0, "settings": 0, "bytes": 0, "error": ""}
## What is to do: [name in the zip, path] each, and how far it has gone.
var _todo: Array = []
var _at := 0
var _packer: ZIPPacker
var _reader: ZIPReader
var _zip := ""
## Where the files of user:// are taken to, and the folders' names of the worlds taken in.
var _root := ""
var _came: Array = []
## The player's character in the file (PlayerCode.of_file), what it is to this device (PlayerCode.meets), what the player is
## called there and here, and the list of servers that waits for the answer who goes on.
var _character := {}
var _meets := ""
var _there := ""
var _their_looks := {}
var _here := ""
var _servers := PackedByteArray()


## Whether the saves can be put into a file and taken from one here: in the browser, on an
## Android with the shared Downloads (AndroidFiles.usable), or with the system's file dialogs
## (a computer that has them).
static func can_use() -> bool:
	if everywhere or OS.has_feature("web"):
		return true
	if OS.has_feature("android"):
		return AndroidFiles.usable()
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


## The folder of the shared Downloads the file goes to on Android (named after the game, as
## the system's file picker shows it).
static func phone_folder() -> String:
	return "Download/" + Protocol.game_name()


## The worlds saved in folder `worlds` (each a folder with its world.json or its backup).
static func world_count(worlds := WorldStore.root) -> int:
	var n := 0
	if DirAccess.dir_exists_absolute(worlds):
		for d in DirAccess.get_directories_at(worlds):
			var at := worlds.path_join(d)
			if FileAccess.file_exists(at.path_join(WorldStore.WORLD)) or FileAccess.file_exists(at.path_join(WorldStore.BACKUP)):
				n += 1
	return n


## The name the zip is offered under: the game's, "saves", the day and the minute (a second
## file of the day keeps a name of its own; MediaStore would number it).
static func file_name() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%s-saves-%04d-%02d-%02d-%02d%02d.zip" % [Protocol.game_name().to_lower().replace(" ", "-"),
		now.year, now.month, now.day, now.hour, now.minute]


## Starts packing the saves under `root` (user://) and one's own mods in folder `mods` into the
## zip `to`; false (with `out.error`) when there is nothing to pack or the zip cannot be made.
func pack(to: String, root := "user://", mods := ModFiles.extra_dir) -> bool:
	_todo = listed(root, mods)
	_zip = to
	if _todo.is_empty():
		out.error = "[no_saves_here]"
		return false
	_packer = ZIPPacker.new()
	if _packer.open(to) != OK:
		_packer = null
		out.error = "[the_file_could_not_be_written]"
		return false
	out.worlds = world_count(root.path_join(WORLDS))
	_put(MANIFEST, JSON.stringify({"kind": KIND, "format": FORMAT, "game": Protocol.game_name(),
		"version": Protocol.build_version(), "platform": OS.get_name(),
		"made": Time.get_datetime_string_from_system(), "worlds": out.worlds}, "\t").to_utf8_buffer())
	return true


## The files `pack` puts into the zip: [name in the zip, path] each (the half-written `.tmp`
## of a save cut off left out, and the mark of who plays a world now).
static func listed(root: String, mods: String) -> Array:
	var out_files := []
	for top: String in KEPT:
		var at := root.path_join(top)
		if top in [WORLDS, MAPS]:
			for rel in _files_in(at, ""):
				if not rel.ends_with(".tmp") and rel.get_file() != RunMark.FILE and not _is_copy(rel):
					out_files.append(["user/%s/%s" % [top, rel], at.path_join(rel)])
		elif FileAccess.file_exists(at):
			out_files.append(["user/" + top, at])
	if mods != "":
		for rel in _files_in(mods, ""):
			if ModFiles.valid_path(rel):
				out_files.append(["content/" + rel, mods.path_join(rel)])
	return out_files


## Starts taking the saves of the zip `zip` into `root` (user://) and one's own mods into
## folder `mods`; false (with `out.error`) when it is no zip of saves. Which worlds come in is
## decided here (`_comes_in`; never one played now), and the folders of here they take the place of are cleared. With
## `keep` no world of here gives its place, and the rest comes: what the player answered about `replaces`.
func take(zip: String, root := "user://", mods := ModFiles.extra_dir, keep := false) -> bool:
	_zip = zip
	_root = root
	_reader = ZIPReader.new()
	if _reader.open(zip) != OK:
		_reader = null
		out.error = "[this_is_not_a_zip]"
		return false
	var names := _reader.get_files()
	var note: Variant = JSON.parse_string(_reader.read_file(MANIFEST).get_string_from_utf8()) if MANIFEST in names else null
	if not note is Dictionary or note.get("kind") != KIND:
		_reader.close()
		_reader = null
		out.error = "[not_a_file_of_saves]"
		return false
	var sizes := ModZip.sizes_at(zip)
	var maps := _meet(sizes)
	var worlds := {}
	var summaries := []
	var settings := []
	var total := 0
	for name in names:
		if name.ends_with("/") or name == MANIFEST or name.get_file() == RunMark.FILE:
			continue
		var path := target(name, root, mods)
		var size: int = sizes.get(name, -1)
		if path == "" or size < 0 or size > FILE_MAX or total + size > ALL_MAX \
				or (name.begins_with("content/") and size > ModFiles.FILE_MAX):
			out.skipped += 1
			continue
		if name in ["user/" + KEY, "user/" + CODE] or name == "user/" + SERVERS and asks():
			continue
		var parts := name.split("/")
		if parts[0] == "user" and parts[1] == MAPS and not maps:
			continue
		if parts[0] == "user" and parts[1] in [WORLDS, MAPS] and parts.size() > 3:
			var w := parts[1] + "/" + parts[2]
			if not worlds.has(w):
				var here := root.path_join(w)
				worlds[w] = _comes_in(w, names, sizes, here) and not (parts[1] == WORLDS \
					and (WorldHold.taken(here) or keep and WorldStore.has_world(here)))
				if worlds[w]:
					# The copies kept of the one here stay (WorldCopies): the caller made one before.
					WorldStore.clear_dir(here)
					if _saved(names, w):
						out.worlds += 1
						_came.append(parts[2])
				elif parts[1] == WORLDS:
					out.kept += 1
			if not worlds[w]:
				continue
		total += size
		# A summary after its world.json (WorldStore._summary_at reads one only when it is
		# not older), the settings last of all.
		if parts[0] == "user" and parts.size() == 2:
			settings.append([name, path])
		elif parts[parts.size() - 1] == WorldStore.SUMMARY:
			summaries.append([name, path])
		else:
			_todo.append([name, path])
	_todo.append_array(summaries)
	_todo.append_array(settings)
	return true


## The worlds of here that those of the zip `zip` would take the place of: {"dir", "seed", "here", "there": {"day", "saved"} each}.
## Both may have been played since they were one world, which nothing in them tells, so the player is asked (FileWorlds)
## before `take` clears any.
func replaces(zip: String, root := "user://") -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if kind_of(zip) != KIND:
		return found
	_reader = ZIPReader.new()
	if _reader.open(zip) == OK:
		var names := _reader.get_files()
		var sizes := ModZip.sizes_at(zip)
		for dir in DirAccess.get_directories_at(root.path_join(WORLDS)):
			var w := WORLDS + "/" + dir
			var here := root.path_join(w)
			if not WorldStore.has_world(here) or not _saved(names, w) or not _comes_in(w, names, sizes, here) or WorldHold.taken(here):
				continue
			var mine: Dictionary = WorldStore.read_world(here).meta
			found.append({"dir": here, "seed": int(mine.get("seed", 0)), "here": _when(mine), "there": _when(_world_in(w, names, sizes))})
		_reader.close()
	_reader = null
	return found


## The day of the world of world.json `meta` and when it was saved.
static func _when(meta: Dictionary) -> Dictionary:
	var sky: Variant = meta.get("sky")
	var day: Variant = sky.get("day") if sky is Dictionary else null
	return {"day": int(day) if day is float or day is int else 1, "saved": str(meta.get("saved", ""))}


## The world.json of folder `w` of the zip of `names` (their `sizes`), or its backup; {} for none that says when it was saved.
func _world_in(w: String, names: PackedStringArray, sizes: Dictionary) -> Dictionary:
	for file: String in [WorldStore.WORLD, WorldStore.BACKUP]:
		var name := "user/%s/%s" % [w, file]
		var size := int(sizes.get(name, -1))
		if name in names and size >= 0 and size <= FILE_MAX:
			var d: Variant = JSON.parse_string(_reader.read_file(name).get_string_from_utf8())
			if d is Dictionary and d.get("saved") is String:
				return d
	return {}


## What the zip `zip` says it is (`kind` of its MANIFEST), "" where it says nothing.
static func kind_of(zip: String) -> String:
	var reader := ZIPReader.new()
	if reader.open(zip) != OK:
		return ""
	var note: Variant = JSON.parse_string(reader.read_file(MANIFEST).get_string_from_utf8()) if reader.file_exists(MANIFEST) else null
	reader.close()
	return str(note.get("kind", "")) if note is Dictionary else ""


## Reads who the player is in the zip, whose files have `sizes`; whether the maps of the servers' worlds are to come: a map goes
## by the key pair of the device it was drawn on, which comes with a character new here.
func _meet(sizes: Dictionary) -> bool:
	var texts := {}
	for file: String in [KEY, CODE, SERVERS]:
		var size: int = sizes.get("user/" + file, -1)
		texts[file] = _reader.read_file("user/" + file) if size > 0 and size <= WHO_MAX else PackedByteArray()
	_character = PlayerCode.of_file(texts[KEY].get_string_from_utf8(), texts[CODE].get_string_from_utf8())
	_meets = PlayerCode.meets(_character)
	if _meets == PlayerCode.OTHER and ServerList.recent().is_empty():
		_meets = PlayerCode.FIRST
	_here = ServerList.player_name()
	_there = ServerList.name_in(texts[SERVERS].get_string_from_utf8())
	_their_looks = ServerList.looks_in(texts[SERVERS].get_string_from_utf8())
	if asks():
		_servers = texts[SERVERS]
	var pair := PlayerKey.known()
	return _meets in [PlayerCode.FIRST, PlayerCode.OTHER] or not _character.is_empty() and pair != null and _character.key == pair.save_to_string()


## Whether the file brought another character than the one who plays here: the player says who goes on (settle).
func asks() -> bool:
	return _meets == PlayerCode.OTHER


## What the player is called in the file and here.
func called() -> PackedStringArray:
	return PackedStringArray([_there, _here])


## The character of the file goes on here (`from_file`), the servers it was on with it, or the one of here does; the other one
## is set aside (PlayerCode).
func settle(from_file: bool) -> void:
	var looks := ServerList.player_looks()
	if from_file and not _servers.is_empty():
		_write(_root.path_join(SERVERS), _servers)
	PlayerCode.bring(_character, from_file, _there, _here, _their_looks, looks)


## Where file `name` of a zip of saves goes: a path under `root` (user://) for one of KEPT, under
## `mods` for one's own mods; "" for one that may not be taken.
static func target(name: String, root: String, mods: String) -> String:
	var parts := name.split("/")
	if parts.size() < 2 or name.contains("\\") or name.contains(":"):
		return ""
	if parts[0] == "content":
		var rel := name.trim_prefix("content/")
		return mods.path_join(rel) if mods != "" and ModFiles.valid_path(rel) else ""
	if parts[0] != "user" or not parts[1] in KEPT:
		return ""
	if not parts[1] in [WORLDS, MAPS]:
		return root.path_join(parts[1]) if parts.size() == 2 else ""
	if parts.size() < 3 or parts.size() > 3 + DEPTH:
		return ""
	for p in parts.slice(2):
		if not _plain(p):
			return ""
	return root.path_join(name.trim_prefix("user/"))


## Whether `part` of a path is a plain name: letters, digits, `_`, `-`, `.`, not `.`
## or `..` and no half-written `.tmp`.
static func _plain(part: String) -> bool:
	if part == "" or part == "." or part == ".." or part.length() > NAME_MAX or part.ends_with(".tmp"):
		return false
	for i in part.length():
		var c := part.unicode_at(i)
		if not (c >= 0x30 and c <= 0x39 or c >= 0x41 and c <= 0x5A or c >= 0x61 and c <= 0x7A
				or c == 0x5F or c == 0x2D or c == 0x2E):
			return false
	return true


## Whether `rel` (a path under WORLDS) is of the copies a server keeps of a world: they stay at home, being as large as the
## world each.
static func _is_copy(rel: String) -> bool:
	return rel.get_slice("/", 1) in [WorldStore.BACKUPS, WorldStore.RESTORED]


## Whether folder `w` (WORLDS/<world> or MAPS/<name>) of the zip of `names` (their `sizes`) comes in, in place of
## folder `here`: none is here, or the zip's was saved later (the "saved" of their world.json
## or its backup, of the maps' MAP_SAVED).
func _comes_in(w: String, names: PackedStringArray, sizes: Dictionary, here: String) -> bool:
	if not DirAccess.dir_exists_absolute(here):
		return true
	if not w.begins_with(MAPS):
		return str(_world_in(w, names, sizes).get("saved", "")) > str(WorldStore.read_world(here).meta.get("saved", ""))
	var name := "user/%s/%s" % [w, MAP_SAVED]
	var size := int(sizes.get(name, -1))
	if not name in names or size < 0 or size > FILE_MAX:
		return false
	var mine: Variant = WorldStore.read_json_at(here.path_join(MAP_SAVED)).get("saved", 0.0)
	var d: Variant = JSON.parse_string(_reader.read_file(name).get_string_from_utf8())
	return d is Dictionary and typeof(d.get("saved")) == typeof(mine) and d.saved > mine


## Whether folder `w` (_comes_in) of the zip of `names` holds a saved world (its world.json or the
## backup of one).
static func _saved(names: PackedStringArray, w: String) -> bool:
	return "user/%s/%s" % [w, WorldStore.WORLD] in names or "user/%s/%s" % [w, WorldStore.BACKUP] in names


## Does the next files for at most `budget_ms`; true once all are done (the zip closed).
func step(budget_ms: int) -> bool:
	var t := Time.get_ticks_msec()
	while _at < _todo.size():
		var f: Array = _todo[_at]
		_at += 1
		if _packer != null:
			var bytes := FileAccess.get_file_as_bytes(f[1])
			if (bytes.is_empty() and FileAccess.get_open_error() != OK) or not _put(f[0], bytes):
				out.skipped += 1
			else:
				out.files += 1
		elif _reader != null:
			var bytes := _reader.read_file(f[0])
			if f[0] == "user/" + WORKS:
				bytes = Works.joined(f[1], bytes)
			elif f[0] == "user/" + BIOMES:
				bytes = KnownBiomes.joined(f[1], _root.path_join(WORLDS), bytes, _came)
			elif f[0] == "user/" + COPIES:
				bytes = BuildCopies.joined(f[1], bytes)
			if _write(f[1], bytes):
				out.files += 1
				if f[0].begins_with("content/"):
					out.mods += 1
				elif f[0].count("/") == 1:
					out.settings += 1
			else:
				out.skipped += 1
		if Time.get_ticks_msec() - t >= budget_ms:
			return false
	_finish()
	return true


## How far it has gone, in per cent.
func percent() -> int:
	return 100 if _todo.is_empty() else mini(100, roundi(100.0 * _at / _todo.size()))


func _finish() -> void:
	if _packer != null:
		_packer.close()
		_packer = null
		var f := FileAccess.open(_zip, FileAccess.READ)
		out.bytes = f.get_length() if f != null else 0
		Journal.info("save", "saves packed: %d files (%d worlds), %d left out, %d bytes" % [out.files, out.worlds, out.skipped, out.bytes])
	elif _reader != null:
		if not _came.is_empty() and not _reader.file_exists("user/" + BIOMES):
			# A zip from before the game kept the biomes: the maps of its worlds tell them.
			var path := _root.path_join(BIOMES)
			_write(path, KnownBiomes.joined(path, _root.path_join(WORLDS), PackedByteArray(), _came))
		KnownBiomes.forget()
		if not asks():
			settle(true)
		_reader.close()
		_reader = null
		if out.mods > 0:
			ModFiles.read_extra()
		Journal.info("save", "saves taken from a file: %d files (%d worlds, %d kept here as newer, %d own mods' files, %d settings' files), %d left out"
			% [out.files, out.worlds, out.kept, out.mods, out.settings, out.skipped])


## One file into the zip being packed.
func _put(name: String, bytes: PackedByteArray) -> bool:
	if _packer.start_file(name) != OK:
		return false
	var ok := _packer.write_file(bytes) == OK
	return _packer.close_file() == OK and ok


## Writes `bytes` as file `path` (its folders made); whether it was written.
static func _write(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_buffer(bytes)
	f.close()
	return ok


## The files under folder `dir` (paths from it, `rel` the part walked), every folder down.
static func _files_in(dir: String, rel: String) -> Array[String]:
	var found: Array[String] = []
	var at := dir.path_join(rel)
	if not DirAccess.dir_exists_absolute(at):
		return found
	for f in DirAccess.get_files_at(at):
		found.append(rel.path_join(f) if rel != "" else f)
	for d in DirAccess.get_directories_at(at):
		found.append_array(_files_in(dir, rel.path_join(d) if rel != "" else d))
	return found


## Copies file `from` to `to` a block at a time; whether all of it was written.
static func copy_file(from: String, to: String) -> bool:
	var src := FileAccess.open(from, FileAccess.READ)
	var dst := FileAccess.open(to, FileAccess.WRITE) if src != null else null
	if dst == null:
		return false
	var left := src.get_length()
	while left > 0:
		var block := src.get_buffer(mini(left, BLOCK))
		if block.is_empty() or not dst.store_buffer(block):
			dst.close()
			return false
		left -= block.size()
	dst.close()
	return true


## Hands the zip packed at PACKED to the player as file `name`: the browser downloads it; on
## Android it goes into phone_folder() (MediaStore; Godot's own save dialog deletes the file it
## makes there and gives a path the game may not write, AndroidFiles); elsewhere the system's
## save dialog, `title` over it, asks where it goes. `done(where: String)` gets the file's name there ("" when it
## could not be written), `left()` is called when the dialog is left. PACKED goes after.
static func hand_over(name: String, done: Callable, left: Callable, title := "[export_saves]") -> void:
	_shared = null
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(PACKED), name, "application/zip")
		DirAccess.remove_absolute(PACKED)
		done.call(name)
		return
	if OS.has_feature("android"):
		_shared = AndroidFiles.to_downloads(PACKED, Protocol.game_name(), name)
		var ok := _shared != null
		if not ok:
			# Android 11 and later let the game make a file of the Downloads by its path too.
			var folder := AndroidFiles.downloads(Protocol.game_name())
			ok = folder != "" and DirAccess.make_dir_recursive_absolute(folder) == OK \
				and copy_file(PACKED, folder.path_join(name))
		DirAccess.remove_absolute(PACKED)
		Journal.info("save", "saves file written to %s/%s: %s" % [phone_folder(), name, ok], true)
		done.call(phone_folder() if ok else "")
		return
	SystemFileDialog.show(Lang.t(title), name, true, PackedStringArray(FILTERS),
		func(path: String) -> void:
			var ok := copy_file(PACKED, path)
			DirAccess.remove_absolute(PACKED)
			Journal.info("save", "saves file written to %s: %s" % [path, ok], true)
			done.call(path.uri_decode().get_file() if ok else ""),
		func() -> void:
			DirAccess.remove_absolute(PACKED)
			left.call())


## Whether the file handed over last can go straight to another app of the phone (share).
static func can_share() -> bool:
	return _shared != null and Share.available()


## Opens the phone's own sharing with the file handed over last.
static func share() -> void:
	Share.stored(_shared, AndroidFiles.MIME)


## Opens the system's file picker (a file input of the page in the browser) for a zip; once one is
## picked it is copied to COPY and `done(error: String)` called: "" when it was, else a key of
## what went wrong. On Android the game opens the picker itself, in phone_folder(), and reads the
## file by the address it answers with, whoever's file it is and wherever it lies (AndroidFiles);
## only where it cannot is Godot's own picker shown (no path for another app's file picked through
## the Downloads or Recent): `left()`, when given, is called then and when that picker is left.
static func pick(done: Callable, left := Callable(), title := "[import_saves]") -> void:
	if OS.has_feature("web"):
		PicturePick.pick(func(bytes: PackedByteArray, name: String) -> void:
			picked_name = name
			done.call("" if _write(COPY, bytes) else "[the_file_could_not_be_read]"), true)
		return
	var android := OS.has_feature("android")
	var folder := AndroidFiles.downloads(Protocol.game_name()) if android else ""
	if android and AndroidFiles.open_picker(folder):
		_picked = done
		_opened_at = Time.get_ticks_msec()
		_looked_at = _opened_at
		_back_at = 0
		_look_later()
		return
	SystemFileDialog.show(Lang.t(title), "", false, PackedStringArray(FILTERS),
		func(path: String) -> void:
			picked_name = path
			var ok := copy_file(path, COPY)
			if not ok and android:
				ok = AndroidFiles.copy_picked(path, COPY)
			Journal.info("save", "saves file picked: %s: %s" % [path, ok], true)
			done.call("" if ok else "[the_file_could_not_be_read]"),
		func() -> void:
			Journal.info("save", "saves file picker came back with no file")
			if left.is_valid():
				left.call(),
		folder)


## Looks again (_look) LOOK_S later, the tree paused or not.
static func _look_later() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.create_timer(LOOK_S, true, false, true).timeout.connect(Callable(load(PATH), "_look"))


## Looks whether the picker the game opened answered (AndroidFiles.picker_answer): the file it
## gave is copied to COPY and `done` of pick called; nothing is called when none was picked. A
## picker that covered the game and left no answer once it is back, or one that never covered it
## in OPEN_MS, is taken as one that failed.
static func _look() -> void:
	if not _picked.is_valid():
		return
	var now := Time.get_ticks_msec()
	if _back_at == 0 and now - _looked_at > BACK_GAP_MS:
		_back_at = now
	_looked_at = now
	var answer := AndroidFiles.picker_answer()
	var done := _picked
	if answer.is_empty():
		var since := _back_at if _back_at > 0 else _opened_at
		if now - since < (BACK_MS if _back_at > 0 else OPEN_MS):
			_look_later()
			return
		_picked = Callable()
		Journal.warn("save", "saves file picker: no answer came back")
		done.call("[the_file_could_not_be_read]")
		return
	_picked = Callable()
	var uri: String = answer.uri
	if uri == "":
		Journal.info("save", "saves file picker came back with no file")
		return
	picked_name = uri
	var ok := AndroidFiles.copy_uri(uri, COPY)
	Journal.info("save", "saves file picked: %s: %s" % [uri, ok], true)
	done.call("" if ok else "[the_file_could_not_be_read]")
