extends RefCounted
## Saving the game on this device (see WorldStore for the files). Picks the world the
## game starts with: the one played last, else the one the settings ask for; when it
## was saved, the chunks the player changed come back from the save as the generator
## reaches them, and the player, the clock and the props are put back. Once the
## player has entered the world, the changed chunks and the player are saved every
## INTERVAL seconds, a few chunks a frame, and all at once when the menu opens, the
## game loses focus or quits; so are the regions of the map the player explored
## (Minimap), one a frame among the chunks. world.json is written as the server writes it
## (WorldText): joined from its parts' texts, each made again only when it changed, and
## only when a part but the clock changed or a minute went by (audit DATA-103). What goes in, the systems of src/shared tell themselves
## (Clock, Placed, Character, the bag: to_dict or to_list); other modules keep their
## part of the player with track(). Older saves are translated by the store
## (Numbering.of_world, Mods.of_world), the same way for the server. Off for tests
## and tools (`enabled`). `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldText := preload("res://src/shared/world/world_text.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Session := preload("res://src/shared/game/session.gd")

const PLAYER := "players/local.json"
## Seconds between saves while playing.
const INTERVAL := 30.0
## Chunks written in one frame of a save while playing (under a millisecond each
## on a desktop, a zstd file of about a kilobyte).
const CHUNKS_PER_FRAME := 1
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
## Writes the files to the browser's store now (tools/web_patch.py adds the function).
const STORE_NOW := "if (window.cloeverden_fs_sync) { window.cloeverden_fs_sync(); }"

var game
var enabled := true
## The next world chosen is the benchmark's (Benchmark.start): made anew and never saved,
## the world to start next time (current.json) left as it was; once.
static var bench_next := false
var store: WorldStore
## The world has a save (read at the start or written since): its world.json and
## the player's record.
var has_save := false
var meta := {}
## The mods and bundles the save was made with that are not here (Mods.missing): the
## world is not opened (main.begin_world, the menu says why) and nothing is written to
## its save.
var missing: Array = []
## Why the save of the world cannot be opened (neither world.json nor world.json.bak can
## be read, WorldStore.read_world), "" when it can: it is not opened and nothing is
## written into its folder, the same as missing bundles (audit DATA-4).
var broken := ""
var player_record := {}
## The player was put back where the save had them (else they start at the spawn).
var player_placed := false
## Saving runs once the player has been in the world.
var active := false
## Seconds played in this world, over all runs.
var played := 0.0
## Objects that keep a part of the player (to_dict, from_dict), by section name.
var sections := {}
## The chunks of the save under way, written a few a frame, and the regions of the map.
## The chunks are packed and the player and world.json taken all at the start of a save
## (`_packed`, `_world_now`: {"meta", "parts", "player"}), so the files are of one moment though
## written over frames (a dug block cannot be both in the bag and in its chunk after a
## crash; audit DATA-104).
var _queue: Array[Vector2i] = []
var _packed := {}
var _world_now := {}
var _maps: Array[Vector2i] = []
var _writing := false
var _clock := 0.0
## world.json's parts as text, kept from save to save.
var _text := WorldText.new()


## The page's call when it is hidden (PAGE), kept while this save is.
var _on_hidden = null


func _init(g) -> void:
	game = g
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PAGE, true)
		_on_hidden = JavaScriptBridge.create_callback(_page_hidden)
		JavaScriptBridge.get_interface("cloeverden_save").hidden = _on_hidden


## The page was hidden or left: everything is saved and written to the browser's store at
## once, not in the next frame, which a hidden page does not draw (WA-057).
func _page_hidden(_args: Array) -> void:
	if not active:
		return
	flush()
	JavaScriptBridge.eval(STORE_NOW, true)


## Sets the seed, settings and bundles of the world to start (game.world_seed,
## world_options, world_mods) and reads its save if it has one. A saved world keeps the
## bundles it was made with, and those new to it that only add things to make join it;
## a new one takes the set chosen on «Новый мир». A save whose bundles are not all here
## is not opened (`missing`).
func choose_world() -> void:
	if bench_next:
		bench_next = false
		enabled = false
		# Every bundle here, whatever «Новый мир» switched off: the same land on every device.
		game.world_mods = Mods.resolve(Mods.all()).order
		game.world_seed = WorldStore.BENCH_SEED
		game.world_options = {}
		return
	var current := WorldStore.read_current() if enabled else {}
	game.world_mods = game.settings.world_mods()
	if current.is_empty():
		game.world_seed = game.settings.value("world_seed")
		game.world_options = game.settings.world_options()
	else:
		game.world_seed = int(current.seed)
		game.world_options = WorldStore.settings_of(current)
	if not enabled:
		return
	store = WorldStore.new(WorldStore.world_dir(game.world_seed, game.world_options))
	if not store.exists():
		return
	var opened := store.open_world()
	if opened.error != "":
		broken = opened.error
		Journal.error("save", "cannot read the save %s; it is not opened and its folder is left as it is" % broken, true)
		return
	meta = opened.meta
	if opened.backup:
		Journal.warn("save", "world.json of %s cannot be read: opened world.json.bak, the save before" % store.dir, true)
	missing = Mods.missing(meta)
	if not missing.is_empty():
		push_warning("save %s needs bundles that are not here: %s; it is not opened" % [store.dir, ", ".join(missing)])
		meta = {}
		return
	has_save = true
	# What a save cut off left beside its files is not the save.
	WorldStore.remove_beside(store.dir)
	# The bundles it was saved with, the mods split out of the base game since and the
	# bundles new to it that only add things to make (Mods.of_world); its items and cells
	# are renamed as they load (Items.canon, Mat.remap: the records' `was`).
	game.world_mods = Mods.of_world(meta)
	player_record = store.read_player(PLAYER)
	played = meta.get("played", 0.0)
	Journal.info("save", "save %s: %d chunks, %.0f s played" % [store.dir, store.chunk_count(), played], true)


## Makes `seed_value` and `options` the world to start next time; the world being
## played is saved first.
func switch_world(seed_value: int, options: Dictionary) -> void:
	flush()
	# Joined to a server the save is off, but the world asked for is the next one.
	if enabled or game.link.join_url != "":
		WorldStore.write_current(seed_value, options)


## Makes `seed_value` and `options` the world to start next time, made anew: its save
## is deleted (the world being played is not saved over it again), so it starts with the
## bundles chosen on «Новый мир», not the ones it was saved with; a server's access list
## stays.
func replace_world(seed_value: int, options: Dictionary) -> void:
	var dir := WorldStore.world_dir(seed_value, options)
	if store != null and store.dir == dir:
		active = false
		has_save = false
	else:
		flush()
	# A world hosted here keeps who may come in (bans, hosts, the list): the host's, not
	# the world's; its players' characters go with the world (WA-023).
	var access := WorldStore.read_json_at(dir + "/" + WorldStore.ACCESS)
	WorldStore.new(dir).erase()
	if not access.is_empty():
		WorldStore.write_json_at(dir + "/" + WorldStore.ACCESS, access)
	Journal.info("save", "world %s made anew" % dir, true)
	if enabled or game.link.join_url != "":
		WorldStore.write_current(seed_value, options)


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
	session.from_saved(meta if has_save else {}, game.player.position, false)
	if not has_save:
		session.decay.on = session.decay.on and int(game.settings.value("world_decay", 1)) != 0


## Keeps `obj` (with to_dict() and from_dict(d)) in the player's section `name`; it
## gets what was saved there at once.
func track(name: String, obj) -> void:
	sections[name] = obj
	if player_record.get(name) is Dictionary:
		obj.from_dict(player_record[name])


## Whether the world chosen cannot be opened: bundles missing or its save unreadable
## (the menu says why, main.begin_world does not start it).
func refused() -> bool:
	return not missing.is_empty() or broken != ""


## The player has entered the world: saving starts.
func begin() -> void:
	active = enabled and not refused()


func update(delta: float) -> void:
	if not active:
		return
	played += delta
	_clock += delta
	_text.tick(delta)
	if not _writing and _clock >= INTERVAL:
		_clock = 0.0
		_writing = true
		_take_unsaved()
	if not _writing:
		return
	# The browser keeps the files in its own store, written after the frame.
	var wrote := "[chunk]"
	var n := 0
	while not _queue.is_empty() and n < CHUNKS_PER_FRAME:
		_write_chunk(_queue.pop_back())
		n += 1
	if n == 0 and not _maps.is_empty():
		_write_map(_maps.pop_back())
		wrote = "[map]"
	if _queue.is_empty() and _maps.is_empty():
		_write_world()
		wrote = "[world_n2]"
		_writing = false
	game.perf.mark("save", wrote)


## Saves everything now.
func flush() -> void:
	if not active:
		return
	_take_unsaved()
	while not _queue.is_empty():
		_write_chunk(_queue.pop_back())
	while not _maps.is_empty():
		_write_map(_maps.pop_back())
	_write_world(true)
	_writing = false
	_clock = 0.0


func _take_unsaved() -> void:
	var world: WorldData = game.world
	for key: Vector2i in world.unsaved:
		if not _queue.has(key):
			_queue.append(key)
	world.unsaved.clear()
	for key: Vector2i in _queue:
		if world.has_chunk(key):
			_packed[key] = game.gen.pack(key)
	_world_now = _world_record()
	var minimap = game.hud.minimap if game.hud != null else null
	if minimap != null:
		for key: Vector2i in minimap.unsaved:
			if not _maps.has(key):
				_maps.append(key)


## Writes region `key` of the explored map; it is kept unsaved when that fails.
func _write_map(key: Vector2i) -> void:
	var map = game.hud.minimap
	var data: PackedByteArray = map.save_region(key)
	if not data.is_empty() and not store.write_map(key, data):
		map.unsaved[key] = true


## Writes chunk `key` beside its file; it is moved into place with world.json
## (_write_world), so a save cut off between frames leaves the chunks and world.json of
## the save before (audit NET-15).
func _write_chunk(key: Vector2i) -> void:
	var d: Variant = _packed.get(key)
	_packed.erase(key)
	if d == null:
		return
	if not store.write_chunk(key, d, true):
		game.world.unsaved[key] = true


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
	var p: Vector3 = game.player.position
	var record := {"format": WorldStore.FORMAT, "position": [p.x, p.y, p.z]}
	for name: String in sections:
		record[name] = sections[name].to_dict()
	return {"meta": m, "parts": _text.texts_of(m, game.session.placed), "player": record}


## The chunks written beside, the player and world.json moved into place together, and
## this world as the one to start next time; when a file cannot be written or moved the
## files before stay and the chunks are written again by the next save. world.json only
## when it is due (WorldText.due) or `whole` (the menu, the game hidden or left).
func _write_world(whole := false) -> void:
	if _world_now.is_empty():
		_world_now = _world_record()
	meta = _world_now.meta
	player_record = _world_now.player
	var parts: Dictionary = _world_now.parts
	_world_now = {}
	var chunks := store.chunks_beside()
	var write_world := whole or not has_save or _text.due(parts)
	var ok := store.put_beside(PLAYER, player_record)
	if write_world:
		ok = ok and store.put_text_beside(WorldStore.WORLD, WorldText.joined(parts)) and store.put_summary(meta)
	if ok:
		ok = store.commit()
	else:
		store.discard()
	if not ok:
		for key in chunks:
			game.world.unsaved[key] = true
		Journal.error("save", "the save of %s failed: the files before it are kept" % store.dir, true)
		return
	if write_world:
		_text.written(parts)
	WorldStore.write_current(game.world_seed, game.world_options)
	has_save = true



# --- What the other modules ask of the save (UI-4) -----------------------------------------

## The folder of the world saved, "" with none.
func world_dir() -> String:
	return store.dir if store != null else ""


## Erases the world saved (its folder).
func erase_world() -> void:
	if store != null:
		store.erase()


## What the world's save said of `key` (its meta: "sky", ...), null for nothing.
func meta_of(key: String) -> Variant:
	return meta.get(key)
