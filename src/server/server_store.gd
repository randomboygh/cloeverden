extends RefCounted
## The server's save (plan/architecture/server.md, С4): the world it plays and every
## player who came, in the folder of a world as the game keeps it (WorldStore), so a
## world saved in the game opens on the server and the other way round. A save is one
## snapshot, all in one frame (no tick between: an item moved from a chest into a bag
## is in one of them): the chunks the players changed (WorldData.unsaved), the record
## of each player in the world, players/<hash of their key>.json (number, name, where
## the body is, the bag, the body's state, the character, what they know, their queue)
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
## last written, without indents. world.json is joined from the JSON text of its parts,
## each made again only when its data changed (its hash), and the things placed each
## only when that thing changed (_placed_text): a big world's save does not stringify
## every chest each time (audit NET-4). On stop (`whole`) world.json is always written. Ctrl+C ends the
## process at once (Godot does not tell the script): what happened since the last save
## is lost, the save itself is whole.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")

const PLAYERS := WorldStore.PLAYERS
## The parts of a player's record, as the game's save names them (save_game.gd).
const SECTIONS := ["inventory", "vitals", "character", "knowledge", "crafting", "skills"]

var store: WorldStore
var session
## The world's seed, WorldGen settings and bundles (for world.json).
var info := {}
## world.json as read, or as last written but the things placed.
var meta := {}
## Seconds between saves.
var every := 10.0
## Seconds played in this world, over all runs.
var played := 0.0
## Saves done, and those that failed (a file could not be written or moved).
var saves := 0
var failed := 0
## The soonest a save follows the one before when a player left (`leave`).
const SOON := 3.0
var _clock := 0.0
## Players who left since the last save: their records as they left, by file.
var _leaving := {}
## A player left: the next save comes SOON.
var _soon := false
## The records written by the last saves, by file (without `saved`): an unchanged one is
## not written again.
var _written := {}
## world.json is written again at the latest this many seconds after the last time when
## only the clock moved (CLOCK_PARTS): a crash loses at most this much of the clock.
const WORLD_EVERY := 60.0
## The parts of world.json that change with time alone.
const CLOCK_PARTS := ["sky", "played", "saved"]
## Seconds since world.json was last written.
var _since_world := 0.0
## The parts of world.json last written but CLOCK_PARTS, as JSON text by name.
var _world_written := {}
## The JSON text of each part of world.json as last made, by name: [hash of its data, text].
var _part_texts := {}
## The JSON text of each thing placed as last made, by _thing_key: [cell, item, text].
var _thing_texts := {}


func _init(s: WorldStore, sess, world_info: Dictionary, old_meta := {}) -> void:
	store = s
	session = sess
	info = world_info
	meta = old_meta
	played = float(meta.get("played", 0.0))


## The file of the player with `key`: a hash of it, so the folder does not hold the keys.
static func player_file(key: String) -> String:
	return "%s/%s.json" % [PLAYERS, key.sha256_text().left(32)]


## The number the next new player gets: the saved one, but past every number the
## world already knows (a player's file, a name in the teams, land set or days played),
## since a single player's save of this world once dropped "next_player" and a newcomer
## got an old player's number, land and team (WA-020).
func next_player() -> int:
	var next := maxi(1, int(meta.get("next_player", 1)))
	for id: int in known_players():
		next = maxi(next, id + 1)
	return next


## The numbers of the players the world knows: its players' files, the teams' names, who
## set the land claimed and whose days are counted.
func known_players() -> Array:
	var ids := {}
	var dir := store.dir + "/" + PLAYERS
	if DirAccess.dir_exists_absolute(dir):
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".json"):
				var d := store.read_json(PLAYERS + "/" + f)
				if d.get("id") is float:
					ids[int(d.id)] = true
	for d: Dictionary in _leaving.values():
		ids[int(d.id)] = true
	for id in session.teams.names:
		ids[int(id)] = true
	for claim: Dictionary in session.territory.claims.values():
		ids[int(claim.get("by", 0))] = true
	for id in session.territory.played:
		ids[int(id)] = true
	return ids.keys()


## The record of the player with `key`, {} for one who never came: as they left when
## that is not saved yet, else from the save.
func read_player(key: String) -> Dictionary:
	var file := player_file(key)
	if _leaving.has(file):
		# As it would come back from the file (JSON numbers are floats).
		return JSON.parse_string(JSON.stringify(_leaving[file]))
	var d := store.read_player(file)
	return d if d.get("id") is float else {}


## Removes what a save cut off left beside its files; how many.
func clean() -> int:
	return WorldStore.remove_beside(store.dir)


## Counts the time; saves every `every` seconds, and SOON after the last save when a
## player left.
func update(delta: float, server) -> void:
	played += delta
	_clock += delta
	_since_world += delta
	if _clock >= every or _soon and _clock >= SOON:
		save(server)


## The character of account `a` leaves the world: its record as it is now goes into the
## next save, which comes soon (see above); a rejoin before it gets it back (read_player).
## Not `kept` (a newcomer who made nothing their own, Server.keeps): no record, the world
## is saved all the same.
func leave(a, kept := true) -> void:
	if a.bot:
		return
	if kept:
		_leaving[player_file(a.key)] = record_of(a)
	_soon = true


## Saves the chunks changed, world.json and every player in the world as one snapshot
## (see above; `whole`: world.json even when only the clock moved, on stop); false when a
## file could not be written (the old ones stay).
func save(server, whole := false) -> bool:
	_clock = 0.0
	_soon = false
	var ok := true
	var world = session.world
	var chunks: Array[Vector2i] = []
	for key: Vector2i in world.unsaved.keys():
		world.unsaved.erase(key)
		if not world.has_chunk(key):
			continue
		chunks.append(key)
		ok = store.write_chunk(key, session.gen.pack(key), true) and ok
	var players := _leaving.duplicate()
	for a in server.accounts.values():
		# The server's own bots (Server.add_bot) come new each time, and a newcomer who
		# made nothing their own is not kept yet (Server.keeps): not saved.
		if server.keeps(a):
			players[player_file(a.key)] = record_of(a)
	var changed := {}
	for name: String in players:
		var rec: Dictionary = players[name].duplicate()
		rec.erase("saved")
		if rec != _written.get(name, {}):
			changed[name] = rec
			ok = ok and store.put_beside(name, players[name], false)
	var world_meta := _world_meta(server.next_id)
	var parts := _part_texts_of(world_meta)
	var lasting := parts.duplicate()
	for name: String in CLOCK_PARTS:
		lasting.erase(name)
	var write_world := whole or _since_world >= WORLD_EVERY or lasting != _world_written
	if write_world:
		ok = ok and store.put_text_beside(WorldStore.WORLD, _joined(parts)) and store.put_summary(world_meta)
	if ok:
		ok = store.commit()
	else:
		store.discard()
	if ok:
		meta = world_meta
		_written.merge(changed, true)
		_leaving.clear()
		if write_world:
			_world_written = lasting
			_since_world = 0.0
	saves += 1
	if not ok:
		# Its chunks are written again by the next save.
		for key in chunks:
			world.unsaved[key] = true
		failed += 1
		Journal.error("save", "the save of %s failed (%d of %d saves): the files before it are kept" % [store.dir, failed, saves])
	return ok


## Who the host blocked and the list of who may come in (Server.access), "" none yet.
const ACCESS := WorldStore.ACCESS


func read_access() -> Dictionary:
	return store.read_json(ACCESS)


func write_access(access: Dictionary) -> bool:
	return store.write_json(ACCESS, access)


## The record of account `a`: who they are and their character as it is.
static func record_of(a) -> Dictionary:
	var who = a.link.who
	var p: Vector3 = who.position
	return {"format": WorldStore.FORMAT, "id": a.id, "name": a.name, "position": [p.x, p.y, p.z],
		"inventory": who.inventory.to_dict(), "vitals": who.vitals.to_dict(), "character": who.to_dict(),
		"knowledge": a.link.workshop.knowledge.to_dict(), "crafting": a.link.workshop.queue.to_dict(),
		"skills": who.skills.to_dict(), "saved": Time.get_datetime_string_from_system()}


## Puts the character of `record` into the new link's player: the bag, the body, what
## they know and their queue, and the body where it was.
static func restore(link, record: Dictionary) -> void:
	var who = link.who
	var parts := {"inventory": who.inventory, "vitals": who.vitals, "character": who,
		"knowledge": link.workshop.knowledge, "crafting": link.workshop.queue, "skills": who.skills}
	for name: String in SECTIONS:
		if record.get(name) is Dictionary:
			parts[name].from_dict(record[name])
	link.workshop.settle()
	var p: Variant = record.get("position")
	if p is Array and p.size() == 3:
		who.teleport(Vector3(p[0], p[1], p[2]))


## world.json but the things placed (_placed_text): what the session saves
## (Session.to_saved, the code single player saves with too) with the teams and fights,
## and the next player's number.
func _world_meta(next_id: int) -> Dictionary:
	var out: Dictionary = session.to_saved(info, str(meta.get("created", "")), played, true, false)
	out.next_player = next_id
	return out


## The JSON text of each part of world.json (`d` and the things placed), by name: the
## text made before when the part's data hashes the same.
func _part_texts_of(d: Dictionary) -> Dictionary:
	var out := {}
	var kept := {}
	for name: String in d:
		var h := hash(d[name])
		var was: Array = _part_texts.get(name, [])
		var text: String = was[1] if not was.is_empty() and was[0] == h else JSON.stringify(d[name])
		kept[name] = [h, text]
		out[name] = text
	_part_texts = kept
	out.placed = _placed_text()
	return out


## The things placed as JSON text, as Placed.to_list() would be: each thing's text made
## again only when the thing changed (_thing_key) or is new; texts of things gone are dropped.
func _placed_text() -> String:
	var placed = session.placed
	var texts := PackedStringArray()
	var kept := {}
	for list: Array in [placed.things, placed.lights]:
		for e: Dictionary in list:
			var key := _thing_key(e)
			var was: Variant = _thing_texts.get(key)
			if was == null or was[0] != e.cell or was[1] != e.item:
				was = [e.cell, e.item, JSON.stringify(placed.record(e))]
			kept[key] = was
			texts.append(was[2])
	_thing_texts = kept
	return "[" + ",".join(texts) + "]"


## What thing `e` is now, as a number that changes with any of its fields (the engine's
## hash of its dictionary, which holds its Inventory as itself) or what it holds (the
## Inventory's `stamp`): cheap, nothing of a chest's slots is read.
static func _thing_key(e: Dictionary) -> int:
	var h := e.hash()
	var inv: Variant = e.get("items")
	if inv != null:
		h = (h << 32) ^ inv.stamp
	return h


## world.json's text from its parts' JSON texts (_part_texts_of), the names in order.
static func _joined(parts: Dictionary) -> String:
	var names := parts.keys()
	names.sort()
	var out := PackedStringArray()
	for name: String in names:
		out.append(JSON.stringify(name) + ":" + parts[name])
	return "{" + ",".join(out) + "}"
