extends "res://src/client/save_choice.gd"
## Saving the game on this device (see WorldStore for the files). The world the
## game starts with is picked by its first part (save_choice.gd); when it
## was saved, the chunks the player changed come back from the save as the generator
## reaches them, and the player, the clock and the props are put back. Once the
## player has entered the world, the changed chunks and the player are saved every
## INTERVAL seconds, and all at once when the menu opens, the game loses focus or quits;
## so is the player's map (MapKeeper), its regions with every MAP_EVERY-th
## save. The frame takes the save (the chunks packed, the records); a worker thread writes
## its files and moves them in on a PC and in the Android app (SaveWriter, optimization row
## 17), the browser a step a frame (a chunk, a region, world.json, the moves: row 9). world.json is written as the server writes it
## (WorldText): joined from its parts' texts, each made again only when it changed, and
## only when a part but the clock changed or a minute went by (audit DATA-103). What goes in, the systems of src/shared tell themselves
## (Clock, Placed, Character, the bag: to_dict or to_list); other modules keep their
## part of the player with track(). Older saves are translated by the store
## (Numbering.of_world, Mods.of_world), the same way for the server. Off for tests
## and tools (`enabled`). `game` is the Main node.

const WorldText := preload("res://src/shared/world/world_text.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Session := preload("res://src/shared/game/session.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const WorldCopies := preload("res://src/client/common/world_copies.gd")
const Knock := preload("res://src/shared/world/knock.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")

## Seconds between saves while playing.
const INTERVAL := 30.0
## The regions of the map (Minimap) go with one save of this many while playing (every 2 minutes) and with every save
## all at once: a crash loses at most that much of the map explored, not of the world (audit CPU-4 B).
const MAP_EVERY := 4
## What the frame's breakdown names a step of a save a frame (SaveWriter.step) by.
const STEP_MARKS := {SaveWriter.CHUNK: "[chunk]", SaveWriter.MAP: "[map]"}
## In the browser: the page calls the game when it is hidden or left (a phone app sent to
## the background, the tab closed), where the engine draws no frame to deliver its focus
## going nor to write its files to the browser's store after it (strict, no `arguments`:
## CLAUDE.md). The callback is set by `_init`.
const PAGE := """
(function () {
	'use strict';
	if (window.cloeverden_save) {
		return;
	}
	var me = { hidden: null };
	function hide() {
		if (me.hidden) {
			me.hidden();
		}
	}
	document.addEventListener('visibilitychange', function () {
		if (document.visibilityState === 'hidden') {
			hide();
		}
	});
	window.addEventListener('pagehide', hide);
	window.cloeverden_save = me;
})();
"""
## Writes the files to the browser's store now, and keeps those it does not have yet in a draft for the next page, as this
## one may be gone before the store has them (tools/web_patch.py adds the function, tools/web_draft.js is the draft).
const STORE_NOW := "if (window.cloeverden_fs_sync) { window.cloeverden_fs_sync(); }"

## The record of the world's own character (OwnPlayer), their number in the world, and whether two characters of the
## player's are in it and the game has not asked yet which goes on: this one does meanwhile.
var player_record := {}
var own_id := OwnPlayer.FIRST
var asks := false
## Seconds the player's character has been in this world, whoever else of the device plays it.
var own_played := 0.0
## The world could not be settled for the character who plays, for somebody else plays it: it is read anew before it is taken.
var _unsettled := false
## The world held while this scene plays it (`take`), null before, and where no other process can open it: on a phone, in a
## browser.
var hold: WorldHold = null
## When the files of the world were written last, as it was read (_written_at).
var _read_at := []
## No camp of the start in a new world: a move to another world brings the player's own (Moving).
var no_camp := false
## The player was put back where the save had them (else they start at the spawn).
var player_placed := false
## The copies kept of this world (WorldCopies), made once a day between two saves: of the files as the last save left them,
## at first as they were before this play. Null for a world of the game's own (the test one).
var copies: WorldBackups = null
## Saving runs once the player has been in the world; switched off, the save under way is ended first (the world's
## folder may be erased or read next).
var active := false:
	set(value):
		if not value:
			settle()
		active = value
## Objects that keep a part of the player (to_dict, from_dict), by section name.
var sections := {}
## The save under way (SaveWriter): its files written by a worker thread on a PC and in the Android app, else a
## step a frame (the browser); null with none. It was taken all in one frame (`_begin`: the chunks packed, the player
## and world.json), so the files are of one moment though written later (a dug block cannot be both in the bag and in
## its chunk after a crash; audit DATA-104). With it: world.json's parts as the save took them and whether it writes
## world.json (`_world_parts`, `_with_world`).
var _writer: SaveWriter = null
var _world_parts := {}
var _with_world := false
## Saves begun while playing (the map's regions go every MAP_EVERY of them).
var _saves := 0
## The saves ended, for the page of the statistics (`told`): how many, how many of them failed, when the last one ended (ms
## since the start, -1 none yet) and how long it took; when the one under way began.
var _done := 0
var _failed := 0
var _done_at := -1
var _took_ms := 0
var _begun_at := 0
## current.json names this world (written by this save once, or by switch_world and replace_world for another).
var _current_kept := false
## Saves a step a frame where a worker thread could write them, as a browser does (optimization row 9): the tests' switch.
var no_thread := false
## The benchmark's autosave case (bench_start): {"saves", "worst" (µs, the slowest frame of a save's work)}, null
## when not timed.
var _bench = null
var _clock := 0.0
## The parts of world.json and of the player's record as text, kept from save to save.
var _text := WorldText.new()
var _player_text := WorldText.new()


## The page's call when it is hidden (PAGE), kept while this save is.
var _on_hidden = null


func _init(g) -> void:
	super(g)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PAGE, true)
		_on_hidden = JavaScriptBridge.create_callback(_page_hidden)
		JavaScriptBridge.get_interface("cloeverden_save").hidden = _on_hidden


## The page was hidden or left: everything is saved (on a server the player's map, MapKeeper) and written to the
## browser's store at once, not in the next frame, which a hidden page does not draw (WA-057).
func _page_hidden(_args: Array) -> void:
	flush()
	if game.map_keeper.flush() or active:
		JavaScriptBridge.eval(STORE_NOW, true)


## Reads the world's own character, once the content of the world is laid out: what is theirs in it goes by one number
## (OwnPlayer.settle).
func read_player() -> void:
	if store == null or refused():
		return
	var keys: Array = game.link.own_keys()
	var others: Array = game.link.other_keys()
	var left_by: String = OwnPlayer.look(store.dir, keys, others).other if not others.is_empty() else ""
	if left_by != "" and taken(store.dir):
		_unsettled = true
		others = []
	elif left_by != "":
		# At once, with the record: the world may be entered only at another start, and then it says no more whose it was.
		MapKeeper.take_turn(store.dir, keys, others, left_by)
	var own := OwnPlayer.settle(store.dir, keys, meta, others)
	player_record = own.record
	own_id = own.id
	asks = own.ask
	# A record of before it was counted is of a world played alone.
	own_played = float(player_record.get("played", 0.0 if OwnPlayer.is_new(player_record) else played))
	_read_at = _written_at()


## Asks whether somebody else on this computer plays the world chosen: before it is loaded, since only one may write it. Null
## where nobody can (a world that is not saved, too).
func knock() -> Knock:
	return Knock.new(store.dir) if enabled and store != null and OS.has_feature("pc") else null


## The world, which nobody else plays (`knock`), is this scene's from now on, till it lets it go. False when somebody has
## played it since it was read: what was read is not the world any more.
func take() -> bool:
	if not enabled or store == null or not OS.has_feature("pc"):
		return true
	var same := _written_at() == _read_at and not _unsettled
	hold = WorldHold.new(store.dir, WorldHold.GAME, Protocol.build_version())
	# Over the scene: it lets the world go itself, once the last of it is written.
	game.get_tree().root.add_child.call_deferred(hold)
	return same


## Whether somebody else on this computer plays the world of folder `dir`: it is not to be deleted nor made anew then.
func taken(dir: String) -> bool:
	return not (hold != null and hold.dir == dir) and WorldHold.taken(dir)


## The world is let go, the save under way ended: nothing more of this scene is written into it, and others may play it.
func let_go() -> void:
	active = false
	if hold != null:
		hold.release()
		hold.queue_free()
		hold = null


## When each part of the world's folder that a game or a server writes was written last (unix seconds, 0 for one not
## there): the mark of who plays it is written with a server's start and every little while after.
func _written_at() -> Array:
	return [WorldStore.WORLD, WorldStore.PLAYERS, "chunks", RunMark.FILE].map(func(part: String) -> int:
		return FileAccess.get_modified_time(store.dir + "/" + part))


## The two characters of the player's in the world when it is to be asked which goes on (OwnPlayer.look, with the time
## of the world, `now`), {} when it is not. Only a device with a key keeps the answer: it is made now (a browser's page
## makes it in the background: asked at a later start).
func two_characters() -> Dictionary:
	if not asks or PlayerKey.mine() == null and game.link.own_keys()[0] == "":
		return {}
	var two := OwnPlayer.look(store.dir, game.link.own_keys())
	var clock := Clock.new()
	Session.read_clock(clock, meta)
	two.now = clock.now()
	return two if two.ask else {}


## Character `which` of two_characters goes on in the world, once it is read again; nothing more of this scene is written
## into it.
func go_on_as(which: String) -> void:
	active = false
	OwnPlayer.choose(store.dir, game.link.own_keys(), which)


## Another of the player's characters goes on from here on: `change` makes it so (PlayerCode), false when it did not. The world of
## this scene is saved first as the one's of till now and read anew. Returns whether the game has to start again for it, for
## the world is laid out already.
func change_player(change: Callable) -> bool:
	flush()
	if not change.call():
		return false
	# «Продолжить» leads where this one was last, not where the other was.
	ServerList.set_last(OwnCharacters.last_place(OwnCharacters.all(game.link.own_keys())))
	if game.world_started:
		return true
	if store != null and not refused() and game.link.join_url == "":
		read_player()
	return false


## Makes `seed_value` and `options` the world to start next time; the world being
## played is saved first.
func switch_world(seed_value: int, options: Dictionary) -> void:
	flush()
	# Joined to a server the save is off, but the world asked for is the next one.
	if enabled or game.link.join_url != "":
		WorldStore.write_current(seed_value, options)
		_current_kept = true


## Makes `seed_value` and `options` the world to start next time, made anew: its save
## is deleted (the world being played is not saved over it again), so it starts with the
## bundles chosen on «Новый мир», not the ones it was saved with; a server's access list
## stays, and a copy of the world as it was (WorldCopies). The player begins there with what is `learned` (OwnPlayer.learned). False, with nothing done, when somebody else on this computer plays it (taken).
func replace_world(seed_value: int, options: Dictionary, learned := {}) -> bool:
	var dir := WorldStore.world_dir(seed_value, options)
	if taken(dir):
		Journal.warn("save", "world %s is not made anew: it is played" % dir, true)
		return false
	if store != null and store.dir == dir:
		flush()
		active = false
		has_save = false
	else:
		flush()
	# A world hosted here keeps who may come in (bans, hosts, the list): the host's, not
	# the world's; its players' characters go with the world (WA-023).
	var access := WorldStore.read_json_at(dir + "/" + WorldStore.ACCESS)
	if not WorldCopies.before_now(dir, WorldBackups.ANEW):
		Journal.warn("save", "world %s is made anew with no copy of it kept" % dir, true)
	WorldStore.clear_dir(dir)
	if not access.is_empty():
		WorldStore.write_json_at(dir + "/" + WorldStore.ACCESS, access)
	if not learned.is_empty():
		var record := learned.merged({"format": WorldStore.FORMAT, "id": OwnPlayer.FIRST})
		PlayerKey.mine()
		if game.link.own_keys()[0] != "":
			record.key = game.link.own_keys()[0]
		DirAccess.make_dir_recursive_absolute(dir + "/" + WorldStore.PLAYERS)
		WorldStore.write_json_at(dir + "/" + OwnPlayer.FILE, record)
	Journal.info("save", "world %s made anew" % dir, true)
	if enabled or game.link.join_url != "":
		WorldStore.write_current(seed_value, options)
		_current_kept = true
	return true


## Whether the save keeps where the player stood (restore_player puts them there).
func has_place() -> bool:
	var p: Variant = player_record.get("position")
	return has_save and p is Array and p.size() == 3


## Puts the saved player back into the scene just built.
func restore_player() -> void:
	var p: Variant = player_record.get("position")
	if has_place():
		game.player.position = Vector3(p[0], p[1], p[2])
		player_placed = true


## Puts the saved clock and season back into `clock` (the server's), before the session
## is made over it (Session.read_clock).
func restore_clock(clock) -> void:
	Session.read_clock(clock, meta if has_save else {})


## Puts what the save holds into the session (Session.from_saved, the code the server
## opens its worlds with): the land, the plans, the tamed animals, the boats, the ice, the
## decay and the things placed, or the camp of the start next to the player in a new world
## (the near chunks are built by then, so the ground under it is known). A new world's
## decay is as «Новый мир» set it (off in one that never decays, Session.from_saved). The
## teams and fights a server kept stay in `meta`.
func restore_world() -> void:
	var session = game.session
	session.from_saved(meta if has_save else {}, Vector3.INF if no_camp else game.player.position, false, own_id)
	if not has_save:
		session.decay.on = session.decay.on and int(game.settings.value("world_decay", 1)) != 0


## Keeps `obj` (with to_dict() and from_dict(d)) in the player's section `name`; it
## gets what was saved there at once.
func track(name: String, obj) -> void:
	sections[name] = obj
	if player_record.get(name) is Dictionary:
		obj.from_dict(player_record[name])


## The player has entered the world: saving starts.
func begin() -> void:
	active = enabled and not refused()
	if active:
		ServerList.set_last({"world": store.dir.get_file()})
	if active and game.world_seed >= 0:
		copies = WorldCopies.of(store.dir, not has_save)
	if active and not asks and not player_record.has("key"):
		# The save says whose world it is by their key: made meanwhile, if there is none (player_parts).
		_who()


func update(delta: float) -> void:
	if not active:
		return
	played += delta
	own_played += delta
	_clock += delta
	_text.tick(delta)
	var from := Time.get_ticks_usec()
	if _writer != null:
		if not _writer.threaded:
			# The browser keeps the files in its own store, written after the frame.
			_writer.step()
			game.perf.mark("save", STEP_MARKS.get(_writer.last, "[world_n2]"))
		if not _writer.done():
			if not _writer.threaded:
				_bench_frame(from)
			return
		_land()
		game.perf.mark("save", "[world_n2]")
		_bench_frame(from)
		return
	if copies != null and _copy():
		game.perf.mark("save", "[world_n2]")
		return
	if _bench != null:
		_bench_dirty()
	if _clock >= INTERVAL:
		_clock = 0.0
		_saves += 1
		_begin(_saves % MAP_EVERY == 0, false)
		_writer.start(not no_thread)
		# The snapshot is the frame's work: packing the chunks and the world's record (audit CPU-4).
		game.perf.mark("save", "[snapshot]")
		_bench_frame(from)


## Copies the world when its copy is due; whether it is being copied: the files stand still till it is.
func _copy() -> bool:
	var session = game.session
	if copies.copying():
		copies.update()
	elif copies.wants(session.clock.ran):
		copies.begin(meta)
	return copies.copying()


## Saves everything now (the save under way ended first), in this frame: the menu, the game hidden or left.
func flush() -> void:
	if not active:
		return
	settle()
	_begin(true, true)
	_writer.start(false)
	_land()
	_clock = 0.0


## Whether a save is under way, and whether a worker thread writes it.
func writing() -> bool:
	return _writer != null


func by_thread() -> bool:
	return _writer != null and _writer.threaded


## Ends the save under way now: waits for its thread, or takes its steps left. A copy being made is cut off and made anew.
func settle() -> void:
	if copies != null:
		copies.stop()
	if _writer != null:
		_land()


## Takes a save (SaveWriter, not started): the chunks changed (packed now), the player's record, world.json when it is
## due (WorldText.due) or `whole` (the menu, the game hidden or left) and the map (MapKeeper.put), with `maps` its regions
## painted since they were written.
func _begin(maps: bool, whole: bool) -> void:
	_begun_at = Time.get_ticks_msec()
	var world: WorldData = game.world
	var w := SaveWriter.new(store)
	for key: Vector2i in world.unsaved:
		if world.has_chunk(key):
			w.chunk(key, game.gen.pack(key))
	world.unsaved.clear()
	game.map_keeper.put(w, maps)
	var now := _world_record()
	meta = now.meta
	player_record = now.player
	_world_parts = now.parts
	_with_world = whole or not has_save or _text.due(_world_parts)
	w.text(OwnPlayer.FILE, WorldText.joined(_player_text.parts_of(player_record)))
	if _with_world:
		w.world(_world_parts, meta)
	_writer = w


## The saves so far, as ServerStore.told says a server's: how many, how many failed, how long ago the last was (s, -1 none
## yet), how long it took (ms); {} where the world is not saved.
func told() -> Dictionary:
	if not active:
		return {}
	return {"count": _done, "failed": _failed, "ago": (Time.get_ticks_msec() - _done_at) / 1000.0 if _done_at >= 0 else -1.0, "ms": _took_ms}


## Ends the save under way (waiting for it): every file written beside moved into place at once, or, when a file
## could not be written or moved, the files before kept and its chunks written again by the next save; this world
## kept as the one to start next time when it is not yet.
func _land() -> void:
	var w := _writer
	_writer = null
	w.finish()
	store.landed(w)
	game.map_keeper.landed(w)
	_done += 1
	_failed += 0 if w.ok else 1
	_done_at = Time.get_ticks_msec()
	_took_ms = _done_at - _begun_at
	if not w.ok:
		for key: Vector2i in w.chunks:
			game.world.unsaved[key] = true
		_world_parts = {}
		Journal.error("save", "the save of %s failed: the files before it are kept" % store.dir, true)
		return
	if _with_world:
		_text.written(_world_parts)
	_world_parts = {}
	# current.json says the same world on every save after the first (audit CPU-4 A: 0.1-4 ms each time); one written
	# since by switch_world or replace_world is that world's, not this one's.
	if not _current_kept:
		WorldStore.write_current(game.world_seed, game.world_options)
		_current_kept = true
	has_save = true


## world.json and the player's record as they are now: {"meta" (but the things placed),
## "parts" (WorldText.texts_of), "player"}. What the session saves, the same code as the
## server's (Session.to_saved). What a server keeps in this world that single player does
## not (its teams, fights and next player's number, ServerStore._world_meta: the folder is
## the same) stays as it was saved; only single player's part is written over (WA-020).
func _world_record() -> Dictionary:
	var info := {"seed": game.world_seed, "settings": game.world_options, "mods": game.world_mods}
	var own: Dictionary = game.session.to_saved(info, str(meta.get("created", "")), played, false, false)
	var m := meta.duplicate()
	# The things placed come from the session (WorldText), not as they were read.
	m.erase("placed")
	m.merge(own, true)
	# A world saved before there were numbers gets its own with this save.
	m[WorldStore.ID] = WorldStore.id_of(meta)
	m.own = own_id
	return {"meta": m, "parts": _text.texts_of(m, game.session.placed), "player": player_parts()}


## The player's record as it is now: the place, every part kept (track) and the melodies, a list, not a
## dictionary, as a server keeps them (ServerStore.record_of); what only a server keeps of them (their name) stays as
## it was saved. It says whose it is (OwnPlayer) once the device has its key.
func player_parts() -> Dictionary:
	var p: Vector3 = game.player.position
	var record := player_record.duplicate()
	for part: String in OwnPlayer.OF_MAP:
		# The map has them by now (MapKeeper), written with this very save.
		record.erase(part)
	record.merge({"format": WorldStore.FORMAT, "id": own_id, "position": [p.x, p.y, p.z],
		"melodies": Music.to_saved(game.host.player), "saved": Time.get_datetime_string_from_system()}, true)
	record.merge(own_parts(), true)
	if not asks and not record.has("key"):
		var who := _who()
		if who != "":
			record.key = who
	return record


## By what the worlds know the player (ServerLink.own_keys), "" while the device has neither a code nor a pair: that one is made
## meanwhile.
func _who() -> String:
	var who: String = game.link.own_keys()[0]
	if who == "" and PlayerKey.prepare():
		who = game.link.own_keys()[0]
	return who


## The parts of the player this game keeps (track): in a server's world only what is no business of the server's (the
## hands, the bars), which the server made here asks for with the character of the one whose world it is (ServerStore).
func own_parts() -> Dictionary:
	var out := {"played": own_played}
	for name: String in sections:
		out[name] = sections[name].to_dict()
	return out


# --- The benchmark's autosave case (optimization row 9) -----------------------------------------

## Saves the world played (the benchmark's, never saved otherwise) into folder `dir`, made anew, as saves go while
## playing, the next begun as soon as one ends, each with the chunks round the player and the map's region under them
## changed (as a walk changes them). bench_stop puts it back.
func bench_start(dir: String) -> void:
	settle()
	WorldStore.erase_dir(dir)
	store = WorldStore.new(dir)
	has_save = false
	_current_kept = true
	_saves = 0
	_clock = INTERVAL
	_bench = {"saves": 0, "worst": 0}
	active = true


## Ends the autosave case: the save it was writing is ended at once, its folder deleted, the save off again.
## {"saves" (ended), "worst" (ms, the slowest frame of a save's work)}.
func bench_stop() -> Dictionary:
	var out := {"saves": 0, "worst": 0.0}
	if _bench == null:
		return out
	out = {"saves": _bench.saves, "worst": _bench.worst / 1000.0}
	_bench = null
	active = false
	WorldStore.erase_dir(store.dir)
	store = null
	has_save = false
	return out


## The chunks round the player and the region of the map under them changed, as a walk changes them, and the next
## save due now.
func _bench_dirty() -> void:
	var cell: Vector3 = (game.player.position / WorldData.CELL).floor()
	var key := WorldData.chunk_key(int(cell.x), int(cell.z))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if game.world.has_chunk(key + Vector2i(dx, dz)):
				game.world.unsaved[key + Vector2i(dx, dz)] = true
	var minimap = game.hud.minimap if game.hud != null else null
	if minimap != null:
		var r := Vector2i(key.x >> minimap.REGION_SHIFT, key.y >> minimap.REGION_SHIFT)
		if minimap.regions.has(r):
			minimap.unsaved[r] = true
	_clock = INTERVAL


## Counts a frame of the autosave case's save work begun at `from` (µs), and a save ended.
func _bench_frame(from: int) -> void:
	if _bench == null:
		return
	_bench.worst = maxi(_bench.worst, Time.get_ticks_usec() - from)
	if _writer == null:
		_bench.saves += 1


# --- What the other modules ask of the save (UI-4) -----------------------------------------

## Erases the world saved (its folder).
func erase_world() -> void:
	if store != null:
		store.erase()
