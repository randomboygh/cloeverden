extends RefCounted
## The player's map kept on their device, whatever world they play: the land and the caves explored (Minimap,
## CaveMap), their markers and what they did to the places (Markers), the way they walked lately (Trail), what they saw
## of others (Seen), the deposits they have seen (Deposits), which pieces of the map their teammates were passed (MapShare) and what was told on the screen
## (MessageLog). All of it lies in the folder `map` of a world's folder (WorldStore): the regions, MARKS, PASSED, SEEN,
## DEPOSITS and NOTICES.
## In a world of this device that is the world's own folder, and the map goes with the world's save (SaveGame: open,
## put, landed). A server keeps no player's map. The game keeps it, in a folder of its own under `root` that goes by the
## name the server tells (the welcome's `map`, WorldStore.map_name: the same at every join, whatever the server's
## address), and writes it by itself (join, update): every INTERVAL seconds, soon after a marker changed or a teammate's
## map was added, and at once when the menu opens, the game is hidden or left (flush) and the connection is gone (close). The worlds of servers
## take at most LIMIT bytes together (trim). A server made here, in this game or apart from it (ServerLink.mine), plays a
## world of this device: its map is the one single player has, in the world's folder.
## Each character of the device has a map of its own of every world: the one who plays has `map`, the others theirs in
## WorldStore.MAPS beside it, and they change places as another one comes in (take_turn).
## Off for tests, tools and bots (`enabled`). `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")

## The markers and the trail (_marks), what teammates were passed (MapShare.to_dict), what was seen of others (Seen.pack),
## the deposits seen (Deposits.pack), what was told on the screen (MessageLog.pack).
const MARKS := "map/marks.json"
const PASSED := "map/passed.bin"
const SEEN := "map/seen.bin"
const DEPOSITS := "map/deposits.bin"
const NOTICES := "map/notices.bin"
const FORMAT := 1
## Seconds between two writes on a server, and from a change that should not wait to the next (_soon).
const INTERVAL := 120.0
const SOON := 10.0
## The most bytes the maps of the servers' worlds take together; in the browser, which holds its files in memory.
const LIMIT := 64 << 20
const LIMIT_WEB := 16 << 20

## The hash of an empty file (_bytes): none is written while there is nothing to keep.
static var _NOTHING := hash(var_to_bytes({}))

## Where the maps of the servers' worlds are kept (tests keep theirs apart).
static var root := "user://maps"

var game
var enabled := true
## The world's folder the map lies in, null while none is kept.
var store: WorldStore = null
## The map is written here, not with the world's save: a server's world.
var _alone := false
var _writer: SaveWriter = null
var _clock := 0.0
## The markers changed since MARKS was written.
var _marks_due := false
## What PASSED, SEEN, DEPOSITS and NOTICES hold (their hashes, by name; 0 as read): they are written only when it is another.
var _was := {}
## Whose the map is (ServerLink.own_keys), "" while the device has no key.
var _of := ""


func _init(g) -> void:
	game = g


## A world of this device was opened, its folder `at`, the player's record there `record`: its map is put back.
func open(at: WorldStore, record: Dictionary) -> void:
	store = at
	take_turn(at.dir, game.link.own_keys(), game.link.other_keys())
	_read(at, record)


## A server's world was joined: its map is put back and kept from now on. The world's own number is the server's word:
## a server that gives none has its map forgotten with the connection.
func join() -> void:
	if not enabled:
		return
	var record := {}
	var from: WorldStore = null
	var made_here: Node = game.link.mine()
	if made_here != null:
		if made_here.saves == null:
			return
		store = WorldStore.new(made_here.store.dir)
		record = store.read_player(OwnPlayer.FILE)
	else:
		var name: String = game.link.map_name()
		if name == "":
			Journal.warn("save", "the server does not say what to keep its map under: it is not kept")
			return
		trim(LIMIT_WEB if OS.has_feature("web") else LIMIT, name)
		store = WorldStore.new(root + "/" + name)
		if DirAccess.dir_exists_absolute(store.dir):
			WorldStore.remove_beside(store.dir)
		else:
			# The first time there: the server may play a copy of a world of this device, whose map the player has.
			var own := WorldStore.world_of_map(name, Seal.name_of(Seal.public_of(PlayerKey.mine())))
			if own != "":
				from = WorldStore.new(own)
				record = from.read_player(OwnPlayer.FILE)
	var others: Array = game.link.other_keys()
	if from == null:
		# A map of before they had one each is of who played here then: not of a character made since.
		var first: Array = others.filter(func(keys: Array) -> bool: return "" in keys)
		take_turn(store.dir, game.link.own_keys(), others, first[0][0] if PlayerCode.made() and not first.is_empty() else "")
	_alone = true
	_read(from if from != null else store, record)
	if from != null:
		_take_over()
	game.seen.watch()


## The map in folder `dir` of a world is that of the character who goes by `keys` from now on: when it is of another one of the
## device (`others`, ServerLink.other_keys), that one's goes into MAPS by its key, and the one that waits there for this one comes
## back. `left_by` is whose a map is that does not say it (MARKS `of`), "" for this one's.
static func take_turn(dir: String, keys: Array, others: Array, left_by := "") -> void:
	if others.is_empty() or keys.is_empty() or keys[0] == "":
		return
	var here := dir + "/map"
	var of := str(WorldStore.read_json_at(dir + "/" + MARKS).get("of", left_by))
	for theirs: Array in others:
		if of == "" or not of in theirs or not DirAccess.dir_exists_absolute(here):
			continue
		var to := "%s/%s/%s" % [dir, WorldStore.MAPS, OwnPlayer.name_of(theirs[0])]
		WorldStore.erase_dir(to)
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var err := DirAccess.rename_absolute(here, to)
		if err != OK:
			Journal.error("save", "the map of another character could not be put aside: %s" % error_string(err))
			return
	if DirAccess.dir_exists_absolute(here):
		return
	for key: String in keys:
		var mine := "%s/%s/%s" % [dir, WorldStore.MAPS, OwnPlayer.name_of(key)]
		if key != "" and DirAccess.dir_exists_absolute(mine):
			DirAccess.rename_absolute(mine, here)
			return


## Puts back the map that lies in `at`. The markers and the trail of a world saved before they had their own file are
## in the record of the world's own character there (`record`, OwnPlayer.OF_MAP).
func _read(at: WorldStore, record: Dictionary) -> void:
	var minimap = game.hud.minimap
	var share = game.hud.map_share
	minimap.load_regions(at.read_maps())
	minimap.caves.load_regions(at.read_caves())
	var marks := at.read_json(MARKS)
	if marks.is_empty():
		marks = record
		_marks_due = record.has("markers") or record.has("trail")
	if marks.get("markers") is Dictionary:
		game.markers.from_dict(marks.markers)
	if marks.get("trail") is Dictionary:
		game.trail.from_dict(marks.trail)
	var passed: Variant = at.read_var(PASSED)
	if passed is Dictionary:
		share.from_dict(passed)
		_was[PASSED] = 0
	var seen: Variant = at.read_var(SEEN) if _alone else null
	if seen is Dictionary:
		game.seen.take(seen)
		_was[SEEN] = 0
	var ores: Variant = at.read_var(DEPOSITS)
	if ores is Dictionary:
		game.deposits.take_kept(ores)
		_was[DEPOSITS] = 0
	var told: Variant = at.read_var(NOTICES)
	if told is Dictionary:
		var messages = game.hud.messages
		messages.take(told)
		_was[NOTICES] = 0
	game.markers.changed.connect(_on_markers)
	share.added.connect(_soon)
	Journal.info("save", "the map of %s: %d regions, %d of caves, %d markers" % [at.dir, minimap.regions.size(),
		minimap.caves.regions.size(), game.markers.count()], true)


## The map read from another folder is written whole into this one.
func _take_over() -> void:
	var minimap = game.hud.minimap
	for key: Vector2i in minimap.regions:
		minimap.unsaved[key] = true
	for key: Vector3i in minimap.caves.regions:
		minimap.caves.unsaved[key] = true
	_marks_due = true


func _on_markers() -> void:
	_marks_due = true
	_soon()


func _soon() -> void:
	_clock = maxf(_clock, INTERVAL - SOON)


# --- With the world's save (SaveGame) ------------------------------------------------------------

## Puts the map into save `w`: with `whole` the regions painted since they were written, the trail, what teammates
## were passed, what was seen of others and what was told; the markers whenever they changed.
func put(w: SaveWriter, whole: bool) -> void:
	var minimap = game.hud.minimap if game.hud != null else null
	if minimap == null:
		return
	if whole:
		for key: Vector2i in minimap.unsaved.keys():
			var data: PackedByteArray = minimap.save_region(key)
			if not data.is_empty():
				w.map(key, data)
		for key: Vector3i in minimap.caves.unsaved.keys():
			var data: PackedByteArray = minimap.caves.save_region(key)
			if not data.is_empty():
				w.cave(key, data)
		var share = game.hud.map_share
		_bytes(w, PASSED, share.to_dict())
		_bytes(w, DEPOSITS, game.deposits.pack())
		var messages = game.hud.messages
		_bytes(w, NOTICES, messages.pack())
		if _alone:
			_bytes(w, SEEN, game.seen.pack())
	if whole or _marks_due:
		w.json(MARKS, _marks())
		_marks_due = false


## Puts file `name` with `what` in it into save `w` when it is not what the file holds.
func _bytes(w: SaveWriter, name: String, what: Dictionary) -> void:
	var packed := var_to_bytes(what)
	var now := hash(packed)
	if now != _was.get(name, _NOTHING):
		_was[name] = now
		w.bytes(name, packed)


## Save `w` was written: what of the map could not be goes again with the next one.
func landed(w: SaveWriter) -> void:
	var minimap = game.hud.minimap if game.hud != null else null
	if minimap == null:
		return
	for key: Vector2i in w.maps_failed:
		minimap.unsaved[key] = true
	for key: Vector3i in w.caves_failed:
		minimap.caves.unsaved[key] = true
	if not w.ok:
		_marks_due = true
		_was.clear()


## MARKS as they are now.
func _marks() -> Dictionary:
	if _of == "":
		_of = game.link.own_keys()[0]
	return {"format": FORMAT, "saved": int(Time.get_unix_time_from_system()), "of": _of, "markers": game.markers.to_dict(),
		"trail": game.trail.to_dict()}


# --- By itself (a server's world) ----------------------------------------------------------------

## A frame of play: a write when it is due, by a worker thread on a PC and in the Android app, a step a frame in the
## browser (SaveWriter).
func update(delta: float) -> void:
	if not _alone:
		return
	game.seen.step()
	if _writer != null:
		if not _writer.threaded:
			_writer.step()
		if _writer.done():
			_land()
		return
	_clock += delta
	if _clock >= INTERVAL:
		_begin()
		_writer.start(true)


## Writes the map now, in this frame, and what the character has on the server; false when it is not written here (single player's goes with the world's save).
func flush() -> bool:
	if not _alone:
		return false
	game.link.keep_life()
	if _writer != null:
		_land()
	_begin()
	_writer.start(false)
	_land()
	return true


## The connection is gone or the scene is going: the map is written the last time. After it this game writes none: the
## player may be in the same world from another window by then.
func close() -> void:
	flush()
	stop()


## Nothing is written here any more: a write under way ends, and what changed since is let go (Settings.wipe_all).
func stop() -> void:
	if _writer != null:
		_land()
	_alone = false


func _begin() -> void:
	_clock = 0.0
	_writer = SaveWriter.new(store)
	put(_writer, true)


func _land() -> void:
	var w := _writer
	_writer = null
	w.finish()
	landed(w)
	if not w.ok:
		Journal.error("save", "the map could not be written into %s: the files before it are kept" % store.dir, true)


## The maps of the servers' worlds take at most `limit` bytes together: the ones written longest ago go first. The one
## asked for now (`keep`, its folder's name) stays, and alone over the limit it loses the regions painted longest ago.
static func trim(limit: int, keep: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	var sum := 0
	var worlds := []
	for name: String in DirAccess.get_directories_at(root):
		var size := 0
		var last := 0
		for f: Array in _files(name):
			size += f[2]
			last = maxi(last, f[0])
		sum += size
		if name != keep:
			worlds.append([last, name, size])
	worlds.sort()
	for w: Array in worlds:
		if sum <= limit:
			return
		WorldStore.erase_dir(root + "/" + w[1])
		sum -= w[2]
		Journal.info("save", "the map of a server's world goes to make room (%d KB): %s" % [w[2] >> 10, w[1]], true)
	if sum <= limit:
		return
	var regions := _files(keep).filter(func(f: Array) -> bool: return f[1].get_file().contains("_"))
	regions.sort()
	for f: Array in regions:
		if sum <= limit:
			return
		DirAccess.remove_absolute(f[1])
		sum -= f[2]


## The files of the map in folder `name` of `root`, those of the device's other characters too: [when it was written, its path, its
## size] each.
static func _files(name: String) -> Array:
	var out := []
	var others := "%s/%s/%s" % [root, name, WorldStore.MAPS]
	var dirs := ["%s/%s/map" % [root, name]]
	if DirAccess.dir_exists_absolute(others):
		dirs.append_array(Array(DirAccess.get_directories_at(others)).map(func(n: String) -> String: return others + "/" + n))
	for dir: String in dirs:
		for f: String in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
			var path := dir + "/" + f
			out.append([FileAccess.get_modified_time(path), path, FileAccess.get_size(path)])
	return out
