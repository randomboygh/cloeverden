extends RefCounted
## The server's save (plan/architecture/server.md, С4): the world it plays and every
## player who came, in the folder of a world as the game keeps it (WorldStore), so a
## world saved in the game opens on the server and the other way round. A save is one
## snapshot, all in one frame (no tick between: an item moved from a chest into a bag
## is in one of them): the chunks the players changed (WorldData.unsaved), the record
## of each player in the world, players/<half of the hash in their key>.json (number, name, where
## the body is, the bag, the body's state, the character, what they know, their queue; of the one whose
## world it is players/local.json, the record single player plays with too: OwnPlayer)
## and world.json (seed, settings, bundles, materials, the clock, the things placed
## with what chests hold, the teams, the land claimed, the next player's number) are
## all written beside their files first, and moved over them only when every write
## went well, world.json last and the one before kept as world.json.bak (WorldStore.commit,
## audit NET-15). A save cut off leaves the old files whole and its own *.tmp, which the
## next start removes. A failed save is logged and counted (`failed`, the `who` command)
## and its chunks stay unsaved for the next one. The server saves every `every` seconds
## (Config.autosave) and on stop; a character leaving the world is kept as it left
## (`leave`: its record, read back by a rejoin) and saved soon, by the next save SOON
## seconds after the one before at the earliest, in the same snapshot as the world, so
## no number of leaves makes more saves (audit NET-4). Only what changed is written: the
## chunks changed, the records of the players that changed since the save before, and
## world.json when a part of it but the clock changed, or WORLD_EVERY seconds after it was
## last written, joined from the JSON text of its parts made again only when they changed
## (WorldText, the same as single player's: a big world's save does not stringify every
## chest each time, audit NET-4). On stop (`whole`) world.json is always written. Ctrl+C ends the
## process at once (Godot does not tell the script): what happened since the last save
## is lost, the save itself is whole.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldText := preload("res://src/shared/world/world_text.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")

const PLAYERS := WorldStore.PLAYERS
## The parts of a player's record, as the game's save names them (save_game.gd).
const SECTIONS := ["inventory", "vitals", "character", "knowledge", "crafting", "skills", "finds", "album"]

var store: WorldStore
var session
## The world's seed, WorldGen settings and bundles (for world.json).
var info := {}
## world.json as read, or as last written but the things placed.
var meta := {}
## Whose world it is (OwnPlayer.settle), {} on a server that knows no owner: the player of `own.key` has
## the world's own character; `own.keys` are those the player of this computer goes by, whichever of their characters plays
## (Server.owned_by).
var own := {}
## Asks the game that made the server for what it alone keeps of its player (SaveGame.own_parts); not valid without one.
var own_parts := Callable()
## Seconds between saves.
var every := 10.0
## Seconds played in this world, over all runs.
var played := 0.0
## Saves done, and those that failed (a file could not be written or moved).
var saves := 0
var failed := 0
## When the last save was done (msec, -1 none yet), how long it took from its first step to its files in place and how much
## of that the world stood still for it, ms (ServerLoad).
var saved_at := -1
var took_ms := 0
var held_ms := 0.0
var _began_us := 0
var _held_us := 0
## The soonest a save follows the one before when a player left (`leave`).
const SOON := 3.0
var _clock := 0.0
## The copies of the world; the save under way is written to be copied (WorldBackups.wants).
var backups: WorldBackups
var _to_copy := false
## The save under way (SaveWriter: its files written by a worker thread, `update`), null with none; with it what it
## took: {"meta", "changed" (records by file), "leaving" (those who had left), "parts", "world" (world.json written)}.
var _writer: SaveWriter = null
var _job := {}
## Players who left since the last save: their records as they left, by file.
var _leaving := {}
## A player left: the next save comes SOON.
var _soon := false
## The records written by the last saves, by file (without `saved`): an unchanged one is
## not written again.
var _written := {}
## world.json is written again at the latest this many seconds after the last time when
## only the clock moved (CLOCK_PARTS): a crash loses at most this much of the clock.
const WORLD_EVERY := WorldText.WORLD_EVERY
## The parts of world.json that change with time alone.
const CLOCK_PARTS := WorldText.CLOCK_PARTS
## world.json's parts as text, kept from save to save.
var _text := WorldText.new()


func _init(s: WorldStore, sess, world_info: Dictionary, old_meta := {}, whose := {}) -> void:
	store = s
	backups = WorldBackups.new(s.dir, not s.exists())
	session = sess
	info = world_info
	meta = old_meta.duplicate()
	meta[WorldStore.ID] = WorldStore.id_of(meta)
	own = whose
	played = float(meta.get("played", 0.0))
	if str(own.get("key", "")) != "" and not OwnPlayer.is_new(own.record):
		# As settled, with the world: the first save writes both.
		_leaving[OwnPlayer.FILE] = own.record.duplicate()


## Whether the player of `key` (Server's Account.key) is the one whose world it is.
func is_own(key: String) -> bool:
	return key != "" and key == str(own.get("key", ""))


## The keys of all characters `others` (Config.others) in one list.
static func all_of(others: Array) -> Array:
	var out := []
	for keys: Array in others:
		out.append_array(keys.filter(func(k: String) -> bool: return k != ""))
	return out


## What the player of `key` is named by in the folder: the first half of the hash in it.
static func player_name(key: String) -> String:
	return OwnPlayer.name_of(key)


## The file of the player of `key`.
static func player_file(key: String) -> String:
	return OwnPlayer.file_of(player_name(key))


## Where the record of the player of `key` is here: the one whose world it is has the world's own character.
func file_of(key: String) -> String:
	return OwnPlayer.FILE if is_own(key) else player_file(key)


## What the players with a record are named by (player_name; single player's own is "local").
func player_names() -> Array[String]:
	var out: Array[String] = []
	var dir := store.dir + "/" + PLAYERS
	if DirAccess.dir_exists_absolute(dir):
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".json"):
				out.append(f.get_basename())
	return out


## The number the next new player gets (OwnPlayer.free_number), past that of the one whose world it is.
func next_player() -> int:
	return maxi(int(own.get("id", 0)) + 1, OwnPlayer.free_number(store.dir, meta))


## Whether the player of `key` has a record.
func has_player(key: String) -> bool:
	var file := file_of(key)
	return _leaving.has(file) or FileAccess.file_exists(store.dir + "/" + file)


## The record of the player of `key`, {} for one who never came: as they left when
## that is not saved yet, else from the save.
func read_player(key: String) -> Dictionary:
	return _read(file_of(key))


func _read(file: String) -> Dictionary:
	if _leaving.has(file):
		# As it would come back from the file (JSON numbers are floats).
		return JSON.parse_string(JSON.stringify(_leaving[file]))
	var d := store.read_player(file)
	return d if d.get("id") is float else {}


## Puts what the game that made the server alone keeps of its player (own_parts), as it is now, into the record of the
## one whose world it is: with every save, and as the game's scene goes.
func take_own_parts() -> void:
	if own_parts.is_valid():
		own.record.merge(own_parts.call(), true)


## Of the players of `keys` the one whose character has been in this world longest (`played`: number → days, Territory),
## the one saved last of those alike; "" when none has one.
func longest(keys: Array, played: Dictionary) -> String:
	var out := ""
	var days := 0.0
	var saved := ""
	for key: String in keys:
		var d := read_player(key)
		if d.is_empty():
			continue
		var lived := float(played.get(int(d.id), 0.0))
		if out == "" or lived > days or lived == days and str(d.get("saved", "")) > saved:
			out = key
			days = lived
			saved = str(d.get("saved", ""))
	return out


## The character of the player of `from` is that of the player of `key` from now on: their record takes the name of theirs;
## one `key` had here is set aside. The one whose world it is stays that. Whether it is done.
func come_over(from: String, key: String) -> bool:
	settle()
	set_aside(key)
	if is_own(from):
		give_own(key)
		return true
	_soon = true
	return _rename(file_of(from), file_of(key))


## Whether the world has a character of its own that is nobody's yet: it was played alone by one who had no key then. A
## number without a record is not one (a world given away, whose former player has it still).
func own_is_nobodys() -> bool:
	return str(own.get("key", "")) == "" and int(own.get("id", 0)) != 0 and not OwnPlayer.is_new(own.record)


## The world's own character is that of the player of `key` from now on, whoever's it was.
func give_own(key: String) -> void:
	settle()
	_soon = true
	# While it is nobody's yet, nobody has been in the world as it since the world was opened (OwnPlayer.settle).
	var record: Dictionary = _read(OwnPlayer.FILE) if str(own.get("key", "")) != "" else own.record.duplicate()
	own.key = key
	own.record.key = key
	if not OwnPlayer.is_new(record):
		record.key = key
		_leaving[OwnPlayer.FILE] = record


## The character of the player of `key` stays in the folder under a name nobody comes in by, if they have one here.
func set_aside(key: String) -> void:
	if is_own(key) or not has_player(key):
		return
	settle()
	_soon = true
	var n := 1
	while _leaving.has(_aside(n)) or FileAccess.file_exists(store.dir + "/" + _aside(n)):
		n += 1
	_rename(file_of(key), _aside(n))


static func _aside(n: int) -> String:
	return OwnPlayer.file_of("aside_%d" % n)


## The record of file `from` is that of file `to`: the one saved, and the one that waits for the next save.
func _rename(from: String, to: String) -> bool:
	if _leaving.has(from):
		_leaving[to] = _leaving[from]
		_leaving.erase(from)
	_written.erase(from)
	if not FileAccess.file_exists(store.dir + "/" + from):
		return true
	var err := DirAccess.rename_absolute(store.dir + "/" + from, store.dir + "/" + to)
	if err != OK:
		Journal.error("save", "a player's record could not take another name: %s" % error_string(err))
	return err == OK


## Removes what a save cut off left beside its files; how many.
func clean() -> int:
	return WorldStore.remove_beside(store.dir)


## Counts the time; saves every `every` seconds, and SOON after the last save when a
## player left; its files written by a worker thread where there are threads, ended by the
## first update after.
func update(delta: float, server) -> void:
	played += delta
	_clock += delta
	_text.tick(delta)
	if _writer != null:
		if not _writer.done():
			return
		_land()
	if backups.copying():
		# The files stand still till they are copied.
		backups.update()
		return
	if _writer == null and backups.wants(session.clock.ran):
		_to_copy = true
		save(server, true, true)
	elif _clock >= every or _soon and _clock >= SOON:
		save(server, false, true)


## The character of account `a` leaves the world: its record as it is now goes into the
## next save, which comes soon (see above); a rejoin before it gets it back (read_player).
## Not `kept` (a newcomer who made nothing their own, Server.keeps): no record, the world
## is saved all the same.
func leave(a, kept := true) -> void:
	if a.bot:
		return
	if kept:
		_leaving[file_of(a.key)] = _record(a)
	_soon = true


## Saves the chunks changed, world.json and every player in the world as one snapshot
## (see above; `whole`: world.json even when only the clock moved, on stop); false when a
## file could not be written (the old ones stay). The save under way is ended first. With
## `thread` a worker thread writes the files where there are threads (SaveWriter), `update`
## ends it and true is said at once; else they are written now.
func save(server, whole := false, thread := false) -> bool:
	settle()
	_began_us = Time.get_ticks_usec()
	_clock = 0.0
	_soon = false
	var w := SaveWriter.new(store)
	var world = session.world
	for key: Vector2i in world.unsaved.keys():
		world.unsaved.erase(key)
		if world.has_chunk(key):
			w.chunk(key, session.gen.pack(key))
	var players := _leaving.duplicate()
	for a in server.accounts.values():
		# The server's own bots (Server.add_bot) come new each time, and a newcomer who
		# made nothing their own is not kept yet (Server.keeps): not saved.
		if server.keeps(a):
			players[file_of(a.key)] = _record(a)
	var changed := {}
	for name: String in players:
		var rec: Dictionary = players[name].duplicate()
		rec.erase("saved")
		if rec != _written.get(name, {}):
			changed[name] = rec
			w.json(name, players[name])
	var world_meta := _world_meta(server.next_id)
	var parts := _text.texts_of(world_meta, session.placed)
	var write_world := _text.due(parts, whole)
	if write_world:
		w.world(parts, world_meta)
	_job = {"meta": world_meta, "changed": changed, "leaving": _leaving.duplicate(), "parts": parts, "world": write_world}
	_writer = w
	w.start(thread)
	_held_us = Time.get_ticks_usec() - _began_us
	return true if w.threaded else _land()


## Ends the save under way now (waits for its thread), and lets the files go from a copying (it is done anew after that).
func settle() -> void:
	if _writer != null:
		_land()
	backups.stop()


## Ends the save under way (waiting for it): what it wrote is what was saved; when it failed, its chunks are written
## again by the next save. Whether it went well.
func _land() -> bool:
	var w := _writer
	var job := _job
	var t := Time.get_ticks_usec()
	_writer = null
	_job = {}
	w.finish()
	store.landed(w)
	saves += 1
	saved_at = Time.get_ticks_msec()
	took_ms = (Time.get_ticks_usec() - _began_us) / 1000
	held_ms = (_held_us + Time.get_ticks_usec() - t) / 1000.0
	var to_copy := _to_copy
	_to_copy = false
	if w.ok:
		meta = job.meta
		_written.merge(job.changed, true)
		# A player who left again since the save was taken keeps the newer record for the next.
		for name: String in job.leaving:
			if is_same(_leaving.get(name), job.leaving[name]):
				_leaving.erase(name)
		if job.world:
			_text.written(job.parts)
		if to_copy:
			backups.begin(meta)
		return true
	if to_copy:
		backups.give_up()
	for key: Vector2i in w.chunks:
		session.world.unsaved[key] = true
	failed += 1
	Journal.error("save", "the save of %s failed (%d of %d saves): the files before it are kept" % [store.dir, failed, saves])
	return false


## The saves, for the server's window (ServerLoad.told): how many, how many failed, how often, how long ago the last was (s, -1
## none yet), how long it took and the world stood still for it (ms).
func told() -> Dictionary:
	return {"count": saves, "failed": failed, "every": every, "ago": (Time.get_ticks_msec() - saved_at) / 1000.0 if saved_at >= 0 else -1.0,
		"ms": took_ms, "held": held_ms}


## Who the host blocked and the list of who may come in (Server.access), "" none yet.
const ACCESS := WorldStore.ACCESS


func read_access() -> Dictionary:
	return store.read_json(ACCESS)


func write_access(access: Dictionary) -> bool:
	return store.write_json(ACCESS, access)


## The record of account `a` as the save keeps it (record_of): that of the one whose world it is says so too, and has
## what the server knows nothing of (take_own_parts).
func _record(a) -> Dictionary:
	var out := record_of(a)
	if is_own(a.key):
		take_own_parts()
		out.merge(own.record)
	return out


## The record of account `a`: who they are and their character as it is.
static func record_of(a) -> Dictionary:
	var who = a.link.who
	var p: Vector3 = who.position
	return {"format": WorldStore.FORMAT, "id": a.id, "name": a.name, "position": [p.x, p.y, p.z],
		"inventory": who.inventory.to_dict(), "vitals": who.vitals.to_dict(), "character": who.to_dict(),
		"knowledge": a.link.workshop.knowledge.to_dict(), "crafting": a.link.workshop.to_dict(),
		"skills": who.skills.to_dict(), "finds": who.finds.to_dict(), "album": who.album.to_dict(),
		"melodies": Music.to_saved(who),
		"saved": Time.get_datetime_string_from_system()}


## Puts the character of `record` into the new link's player: the bag, the body, what
## they know and their queue, and the body where it was.
static func restore(link, record: Dictionary) -> void:
	var who = link.who
	var parts := {"inventory": who.inventory, "vitals": who.vitals, "character": who,
		"knowledge": link.workshop.knowledge, "crafting": link.workshop, "skills": who.skills,
		"finds": who.finds, "album": who.album}
	for name: String in SECTIONS:
		if record.get(name) is Dictionary:
			parts[name].from_dict(record[name])
	link.workshop.settle()
	Music.from_saved(who, record.get("melodies"))
	var p: Variant = record.get("position")
	if p is Array and p.size() == 3:
		who.teleport(Vector3(p[0], p[1], p[2]))


## world.json but the things placed (WorldText adds them): what the session saves
## (Session.to_saved, the code single player saves with too) with the teams and fights,
## the world's own number, the next player's and that of the one whose world it is (OwnPlayer).
func _world_meta(next_id: int) -> Dictionary:
	var out: Dictionary = session.to_saved(info, str(meta.get("created", "")), played, true, false)
	out[WorldStore.ID] = world_id()
	out.next_player = next_id
	if int(own.get("id", 0)) != 0:
		out.own = own.id
	elif meta.has("own"):
		# A world given away is nobody's as long as no one it could belong to plays it (OwnPlayer.handed).
		out.own = meta.own
	return out


## The world's own number (WorldStore.id_of).
func world_id() -> String:
	return meta[WorldStore.ID]
