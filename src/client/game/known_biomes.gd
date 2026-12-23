extends RefCounted
## The biomes the player has been in, in any world of this device and on servers: those a new world may be started in
## («Старт» of «New world», StartPage; the usual start is always there). Standing in a biome opens it, not seeing it on
## the map (`visit`, called by the HUD). Kept in user://biomes.json, apart from the worlds: deleting one closes nothing.
## The worlds saved before the game kept this are in `old` until their maps are looked through (MapBiomes): nothing else
## tells where the player was in them, so what their maps show is known.
## The settings load this by its path, once a new world's options are asked for: the main menu's scene goes without it.

const Biomes := preload("res://src/shared/content/biomes.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")

## The most names of a kind taken from the file, and letters in one: it may come from another device (SavesFile).
const MOST := 1000
const NAME_MAX := 128

## Where it is kept; the scene tests keep theirs apart (scene_case.gd).
static var path := "user://biomes.json"
## What the file holds, once read: `been` the biomes' ids, `old` the folders of the worlds to look through.
static var _kept := {}
## The biome the player stood in at the last look (`visit` is called ten times a second).
static var _at := ""


## Whether the player has been in biome `id`.
static func has(id: String) -> bool:
	return id in _read().been


## Whether the player may start a world by number `number` (Biomes.start_number): the usual start, or a biome known.
static func opens(number: int) -> bool:
	return number == 0 or _read().been.any(func(id: String) -> bool: return Biomes.number_of(id) == number)


## The biome a new world starts in by settings `settings` (Biomes.start_number): the one chosen on «Новый мир», 0 (the
## usual start) while the player has not been in it (chosen before the game asked for that) or its mod is switched off.
static func start(settings: Object) -> int:
	var number := int(settings.value("world_start"))
	return number if number != 0 and opens(number) and Biomes.may_start(number, settings.world_mods()) else 0


## The player stands in biome `b` (an index of Biomes, -1 not known yet).
static func visit(b: int) -> void:
	var id: String = Biomes.of(b).get("id", "")
	if id != _at:
		_at = id
		add([id])


## The biomes `ids` are known from now on; whether one of them was not.
static func add(ids: Array) -> bool:
	if ids.all(func(id: String) -> bool: return id == "" or has(id)):
		return false
	# What another game of this device found meanwhile stays.
	_kept = {}
	for id: String in ids:
		if id != "" and not has(id):
			_kept.been.append(id)
	WorldStore.write_json_at(path, _kept)
	return true


## The folders (their names) of the worlds whose maps are still to be looked through.
static func old() -> Array:
	return _read().old.duplicate()


## The maps of worlds `worlds` were looked through.
static func looked(worlds: Array) -> void:
	if worlds.is_empty():
		return
	_kept = {}
	_read().old = old().filter(func(w: String) -> bool: return not w in worlds)
	WorldStore.write_json_at(path, _kept)


## Forgets what was read of the file (Caches.forget_marks).
static func forget() -> void:
	_kept = {}
	_at = ""


static func _read() -> Dictionary:
	if _kept.is_empty():
		_kept = _held(path, WorldStore.root)
	return _kept


## What file `file` holds. Where there is none, this game has not kept the biomes yet: every world of folder `worlds`
## is old.
static func _held(file: String, worlds: String) -> Dictionary:
	if FileAccess.file_exists(file):
		return _clean(WorldStore.read_json_at(file))
	return {"been": [], "old": Array(DirAccess.get_directories_at(worlds)) if DirAccess.dir_exists_absolute(worlds) else []}


static func _clean(d: Dictionary) -> Dictionary:
	var out := {}
	for kind: String in ["been", "old"]:
		var names: Array = d[kind] if d.get(kind) is Array else []
		out[kind] = names.filter(func(n: Variant) -> bool: return n is String and n != "" and n.length() <= NAME_MAX).slice(0, MOST)
	return out


## The file at `file` (the worlds beside it in folder `worlds`) with what another device's knows, as a file (SavesFile):
## `bytes` is that file, empty when its game kept none yet, `came` the folders of its worlds that were taken in.
static func joined(file: String, worlds: String, bytes: PackedByteArray, came: Array) -> PackedByteArray:
	var here := _held(file, worlds)
	var json := JSON.new()
	var known := json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary
	var theirs := _clean(json.data if known else {"old": came})
	for id: String in theirs.been:
		if not id in here.been:
			here.been.append(id)
	# A world taken in is as old as its own device says, whatever a world of that name was here.
	here.old = here.old.filter(func(w: String) -> bool: return not w in came) + theirs.old.filter(func(w: String) -> bool: return w in came)
	return JSON.stringify(here, "\t").to_utf8_buffer()
