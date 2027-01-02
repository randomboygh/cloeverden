extends "res://tests/unit/test_case.gd"
## The player's map kept on their device (MapKeeper): the one of a server's world by the name the server gives it, the
## one of a world of this device in the world's folder; what comes back on the next visit, when it is written, whose
## makes room for whose, and what is left of files spoiled. What was seen of others: far_world_test.gd (Seen).

const MapKeeper := preload("res://src/client/map_keeper.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const MapShare := preload("res://src/client/ui/map/map_share.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Trail := preload("res://src/client/game/trail.gd")
const Deposits := preload("res://src/client/game/deposits.gd")
const Seen := preload("res://src/client/game/seen.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")

## Where the maps of the servers' worlds and the worlds of this device are here, and the device's key.
const MAPS := "user://test_maps"
const SAVES := "user://test_maps_saves"
const KEY := "user://test_maps.key"
## A piece of the map in the middle of region (0, 0), and what was seen of a stranger.
const PIECE := Vector2i(3, 5)
const SEEN := {"things": {Vector2i(2, 3): [["tools:chest", Vector3i(33, 40, 50), 7]]}, "land": {Vector2i(2, 3): {Vector2i(16, 25): 4}},
	"claims": {4: [7, 2, Vector3i(33, 40, 50)]}, "boats": {}}


func run() -> void:
	var was := [MapKeeper.root, WorldStore.root, PlayerKey.path, PlayerKey._made]
	MapKeeper.root = MAPS
	WorldStore.root = SAVES
	PlayerKey.path = KEY
	PlayerKey._made = null
	for dir: String in [MAPS, SAVES]:
		WorldStore.erase_dir(dir)
	_test_next_visit()
	_test_when()
	_test_not_kept()
	_test_own_world()
	_test_copy_of_own()
	_test_made_here()
	_test_room()
	_test_spoiled()
	for dir: String in [MAPS, SAVES]:
		WorldStore.erase_dir(dir)
	DirAccess.remove_absolute(KEY)
	MapKeeper.root = was[0]
	WorldStore.root = was[1]
	PlayerKey.path = was[2]
	PlayerKey._made = was[3]


## A game with a map, as MapKeeper and Seen know one; `name` is what the server says to keep the map under.
class Game extends RefCounted:
	var hud := {"minimap": Minimap.new(), "map_share": MapShare.new(), "messages": MessageLog.new()}
	var markers := Markers.new()
	var trail := Trail.new()
	var link := Link.new()
	var placed := Things.new()
	var land := Ground.new()
	var team := Mates.new()
	var boats := {"vessels": {}}
	var seen: Seen
	var deposits := Deposits.new()
	var keeper: MapKeeper

	func _init(name := "") -> void:
		link.name = name
		hud.map_share.minimap = hud.minimap
		hud.map_share.game = self
		seen = Seen.new(self)
		keeper = MapKeeper.new(self)

	## The player explored region `key`, all of `color`, and band 2 of the caves under it.
	func explore(key: Vector2i, color: Color) -> void:
		hud.minimap.region(key).image.fill(color)
		hud.minimap.unsaved[key] = true
		hud.minimap.bump(PIECE)
		hud.minimap.caves.region(Vector3i(key.x, 2, key.y)).image.fill(color.darkened(0.5))
		hud.minimap.caves.unsaved[Vector3i(key.x, 2, key.y)] = true

	## All the player has of the world, to compare.
	func all() -> Dictionary:
		var out := {"markers": markers.to_dict(), "trail": trail.to_dict(), "sent": hud.map_share.sent.duplicate(true),
			"stamps": hud.minimap.stamps.duplicate(), "seen": seen.pack(), "deposits": deposits.pack().duplicate(true), "told": _told(), "land": {}, "caves": {}}
		for key: Vector2i in hud.minimap.regions:
			out.land[key] = hash(hud.minimap.regions[key].image.get_data())
		for key: Vector3i in hud.minimap.caves.regions:
			out.caves[key] = hash(hud.minimap.caves.regions[key].image.get_data())
		return out

	## What was told on the screen, without the numbers the entries go by.
	func _told() -> Array:
		return hud.messages.list.map(func(e: Dictionary) -> Dictionary: return e.merged({"no": 0}, true))

	func drop() -> void:
		for node: Node in [hud.minimap, hud.map_share]:
			node.free()
		if link.hosted != null:
			link.hosted.free()
		seen.game = null
		keeper.game = null


class Link extends RefCounted:
	var name := ""
	var hosted: Node = null
	## How often what the character has there was kept.
	var lives := 0

	func map_name() -> String:
		return name

	func mine() -> Node:
		return hosted

	func own_keys() -> Array:
		return ["one"]

	func other_keys() -> Array:
		return []

	func keep_life() -> void:
		lives += 1


## A server made here, in this game or apart from it, over the world in folder `dir`; `saves` is null for a world not saved.
class Made extends Node:
	var saves: Variant = true
	var store := {"dir": ""}


class Things extends RefCounted:
	signal added(e: Dictionary)
	signal removed(e: Dictionary)
	signal renewed(e: Dictionary, whose: bool)

	func in_chunk(_key: Vector2i) -> Array:
		return []


class Ground extends RefCounted:
	var copy := Territory.new()

	func me() -> int:
		return 1


class Mates extends RefCounted:
	signal changed
	var mates: Array = []

	func members() -> Array:
		return []


## A name as a server gives it.
static func _name(of: String) -> String:
	return WorldStore.map_name("%032x" % hash(of), "me")


## The files in folder `dir`/map, sorted.
static func _files(dir: String) -> Array:
	return Array(DirAccess.get_files_at(dir + "/map")) if DirAccess.dir_exists_absolute(dir + "/map") else []


## A visit to the world of `name` that explored, set a marker, passed a teammate a piece, saw a stranger's chest and was
## told something.
func _visit(name: String) -> Game:
	var g := Game.new(name)
	g.keeper.join()
	g.explore(Vector2i(0, 0), Color.GREEN)
	g.explore(Vector2i(-1, 4), Color.BLUE)
	g.markers.add(Vector2i(-70, 12), 3, "home", "Дом")
	g.markers.set_shared(0, true)
	g.markers.add(Vector2i(5, 6), 1)
	g.markers.hide_place(["ruins", 10, 20])
	for z in 6:
		g.trail.walk(1.0, Vector2i(z * z, z * 5))
	g.hud.map_share.sent[7] = {PIECE: 1}
	g.hud.map_share.since[7] = int(Time.get_unix_time_from_system()) - 100
	g.seen.take(SEEN)
	g.deposits._note(Vector3i(0, 1, 0), "materials:copper_ore", Vector3i(3, 20, 4), 5)
	g.deposits.hidden.append(["resources:clay", Vector3i(90, 20, 4)])
	g.hud.messages.tell(MessageLog.SAID, "[the_bag_is_full]")
	g.hud.messages.tell(MessageLog.CARD, "Deer", "2 of 4", [["card", "core:deer"]])
	return g


## Lets the keeper write what it began, a frame a time; how many frames it took.
func _wait(k: MapKeeper) -> int:
	var frames := 0
	var end := Time.get_ticks_msec() + 20000
	while k._writer != null and Time.get_ticks_msec() < end:
		k.update(0.0)
		frames += 1
		if k._writer != null and k._writer.threaded:
			OS.delay_msec(1)
	_check(k._writer == null, "the map is written in the end")
	return frames


## All the player has of a server's world is there on the next visit, by the name the server gives, and in no other world;
## what did not change is not written again.
func _test_next_visit() -> void:
	var name := _name("next")
	var a := _visit(name)
	var had := a.all()
	_check(had.land.size() == 2 and had.caves.size() == 2 and had.markers.list.size() == 2 and not had.seen.is_empty()
		and had.told.size() == 2 and had.deposits.size() == 2, "there is something to keep")
	_check(a.keeper.flush() and _files(MAPS + "/" + name).size() == 9, "it is written: %s" % [_files(MAPS + "/" + name)])
	_check(not FileAccess.file_exists(MAPS + "/" + name + "/world.json"), "a map is no world")
	a.drop()
	var b := Game.new(name)
	b.keeper.join()
	var now := b.all()
	for what: String in had:
		_check(now[what] == had[what], "the next visit has the %s: %s for %s" % [what, now[what], had[what]])
	_check(b.hud.minimap.unsaved.is_empty() and b.hud.minimap.caves.unsaved.is_empty(), "nothing of it is new")
	b.keeper.flush()
	WorldStore.erase_dir(MAPS + "/" + name)
	b.trail.walk(1.0, Vector2i(900, 900))
	b.keeper.flush()
	_check(_files(MAPS + "/" + name) == ["marks.json"], "what did not change is not written again: %s" % [_files(MAPS + "/" + name)])
	b.explore(Vector2i(0, 0), Color.RED)
	b.seen.take({})
	b.hud.messages.tell(MessageLog.SAID, "[too_far]")
	b.keeper.flush()
	_check(_files(MAPS + "/" + name) == ["0_0.bin", "cave_0_2_0.bin", "marks.json", "notices.bin", "passed.bin", "seen.bin"],
		"what did is: %s" % [_files(MAPS + "/" + name)])
	b.drop()
	var c := Game.new(name)
	c.keeper.join()
	_check(c.seen.pack().is_empty() and c.hud.minimap.regions.size() == 1, "what was forgotten does not come back")
	c.drop()
	# Nor when it was forgotten before the first write of a visit.
	_visit(name).keeper.close()
	var d := Game.new(name)
	d.keeper.join()
	_check(not d.seen.pack().is_empty() and not d.hud.map_share.sent.is_empty(), "there is something to forget")
	d.seen.take({})
	d.hud.map_share.sent.clear()
	d = _swap(d, name)
	_check(d.seen.pack().is_empty() and d.hud.map_share.sent.is_empty(), "what was forgotten at once does not come back either")
	d.drop()
	var other := Game.new(_name("other"))
	other.keeper.join()
	_check(other.hud.minimap.regions.is_empty() and other.markers.count() == 0 and other.trail.cells.is_empty()
		and other.hud.map_share.sent.is_empty() and other.seen.pack().is_empty() and other.hud.messages.list.is_empty(),
		"in another world the map is empty, and nothing was told")
	other.drop()


## The map of a server's world is written every INTERVAL seconds of play, SOON after a marker changed, and at the end of
## the visit for the last time: by then the player may be in from another window.
func _test_when() -> void:
	for threads: bool in [true, false]:
		SaveWriter.threads_off = not threads
		var name := _name("when")
		var dir := MAPS + "/" + name
		WorldStore.erase_dir(dir)
		var g := Game.new(name)
		g.keeper.join()
		g.explore(Vector2i.ZERO, Color.GREEN)
		g.keeper.update(MapKeeper.INTERVAL - 1.0)
		_check(g.keeper._writer == null and _files(dir).is_empty(), "not before its time")
		g.keeper.update(1.0)
		var frames := _wait(g.keeper)
		_check(_files(dir) == ["0_0.bin", "cave_0_2_0.bin", "marks.json"], "every %d s: %s" % [MapKeeper.INTERVAL, _files(dir)])
		if not threads:
			_check(frames >= 4, "a file a frame where there are no threads: %d frames" % frames)
		var store := WorldStore.new(dir)
		g.markers.add(Vector2i(1, 2), 1, "", "one")
		g.keeper.update(MapKeeper.SOON - 1.0)
		g.markers.add(Vector2i(3, 4), 1, "", "two")
		_check(store.read_json(MapKeeper.MARKS).markers.list.is_empty() and g.keeper._writer == null, "a marker does not wait that long")
		g.keeper.update(1.0)
		_wait(g.keeper)
		_check(store.read_json(MapKeeper.MARKS).markers.list.size() == 2, "nor is it put off by the next one")
		g.hud.map_share.added.emit()
		g.keeper.update(MapKeeper.SOON)
		_check(g.keeper._writer != null, "nor what a teammate's map added")
		# Hidden or left while it writes: that one is ended, and what came since goes at once.
		g.markers.add(Vector2i(5, 6), 1, "", "three")
		_check(g.keeper.flush() and g.keeper._writer == null and store.read_json(MapKeeper.MARKS).markers.list.size() == 3,
			"the game hidden writes at once")
		g.markers.add(Vector2i(7, 8), 1, "", "four")
		g.keeper.close()
		_check(store.read_json(MapKeeper.MARKS).markers.list.size() == 4, "and the end of the visit")
		g.markers.add(Vector2i(9, 10), 1, "", "five")
		g.keeper.update(MapKeeper.INTERVAL * 2.0)
		_check(not g.keeper.flush() and g.keeper._writer == null and store.read_json(MapKeeper.MARKS).markers.list.size() == 4,
			"after it this game writes none")
		# All the player's data is cleared while it writes: that one ends first, and none comes after, not even as the scene goes.
		g = _swap(g, name)
		g.markers.add(Vector2i(11, 12), 1, "", "six")
		g.keeper.update(MapKeeper.INTERVAL)
		_check(g.keeper._writer != null, "a write under way")
		g.keeper.stop()
		_check(g.keeper._writer == null and store.read_json(MapKeeper.MARKS).markers.list.size() == 5, "ends when it is stopped")
		WorldStore.erase_dir(dir)
		g.markers.add(Vector2i(13, 14), 1, "", "seven")
		g.keeper.close()
		_check(not DirAccess.dir_exists_absolute(dir), "and nothing comes back after it")
		# A write that fails (a folder in the file's place): all of it goes again with the next.
		g = _swap(g, name)
		g.explore(Vector2i.ZERO, Color.RED)
		g.seen.take(SEEN)
		DirAccess.make_dir_recursive_absolute(dir + "/" + MapKeeper.SEEN + ".tmp")
		g.keeper.flush()
		_check(store.read_var(MapKeeper.SEEN) == null and not FileAccess.file_exists(dir + "/" + MapKeeper.MARKS), "a write that fails")
		DirAccess.remove_absolute(dir + "/" + MapKeeper.SEEN + ".tmp")
		g.keeper.flush()
		_check(store.read_var(MapKeeper.SEEN) == SEEN, "goes again")
		g.drop()
	SaveWriter.threads_off = false


## The next visit after `g`'s, which ends.
func _swap(g: Game, name: String) -> Game:
	g.keeper.close()
	g.drop()
	var next := Game.new(name)
	next.keeper.join()
	return next


## A server that gives no name for its world has no map kept, nor has a tool or a bot.
func _test_not_kept() -> void:
	WorldStore.erase_dir(MAPS)
	for off: bool in [false, true]:
		var g := Game.new(_name("off") if off else "")
		g.keeper.enabled = not off
		g.keeper.join()
		g.explore(Vector2i.ZERO, Color.GREEN)
		g.markers.add(Vector2i(1, 2), 1)
		g.keeper.update(MapKeeper.INTERVAL * 2.0)
		_check(not g.keeper.flush() and not DirAccess.dir_exists_absolute(MAPS), "nothing is written (%s)" % ["a tool" if off else "no name"])
		g.keeper.close()
		g.drop()


## In a world of this device the map goes with the world's save; one saved before the map had its own files has the
## markers and the trail in the player's record.
func _test_own_world() -> void:
	var store := WorldStore.new(SAVES + "/own")
	var old := Game.new()
	old.markers.add(Vector2i(8, 9), 2, "cave", "Old")
	old.trail.walk(1.0, Vector2i(3, 3))
	var record: Dictionary = JSON.parse_string(JSON.stringify({"markers": old.markers.to_dict(), "trail": old.trail.to_dict()}))
	old.drop()
	var a := Game.new()
	a.keeper.open(store, record)
	_check(a.markers.count() == 1 and a.markers.list[0].name == "Old" and a.trail.cells.size() == 1, "an old record gives its markers and trail")
	a.keeper.update(MapKeeper.INTERVAL * 2.0)
	_check(not a.keeper.flush() and _files(store.dir).is_empty(), "nothing is written but with the world's save")
	_save(a.keeper, store, false)
	_check(_files(store.dir) == ["marks.json"], "the markers go to the map's file with the next save")
	a.explore(Vector2i(2, 2), Color.GREEN)
	a.seen.take(SEEN)
	a.hud.messages.tell(MessageLog.SAID, "[too_far]")
	WorldStore.erase_dir(store.dir)
	_save(a.keeper, store, false)
	_check(_files(store.dir).is_empty(), "a save without the map has none of it")
	a.markers.add(Vector2i(1, 1), 0, "", "New")
	_save(a.keeper, store, false)
	_check(_files(store.dir) == ["marks.json"], "but the markers when they changed")
	# A save dropped whole: the markers go again with the next.
	a.markers.add(Vector2i(2, 1), 0, "", "Newer")
	var bad := SaveWriter.new(store)
	a.keeper.put(bad, false)
	bad.ok = false
	a.keeper.landed(bad)
	_save(a.keeper, store, false)
	_check(store.read_json(MapKeeper.MARKS).markers.list.size() == 3, "the markers of a save that failed go with the next one")
	var w := _save(a.keeper, store, true)
	_check(_files(store.dir) == ["2_2.bin", "cave_2_2_2.bin", "marks.json", "notices.bin"], "one with it has it all, and nothing of what others have: %s" % [_files(store.dir)])
	# What of it could not be written goes with the next one.
	w.ok = false
	w.maps_failed.append(Vector2i(2, 2))
	w.caves_failed.append(Vector3i(2, 2, 2))
	a.keeper.landed(w)
	WorldStore.erase_dir(store.dir)
	_save(a.keeper, store, true)
	_check(_files(store.dir) == ["2_2.bin", "cave_2_2_2.bin", "marks.json", "notices.bin"], "what failed goes again: %s" % [_files(store.dir)])
	var had := a.all()
	a.drop()
	var b := Game.new()
	b.keeper.open(store, record)
	var now := b.all()
	_check(now.markers == had.markers and now.land == had.land and now.caves == had.caves and now.trail == had.trail,
		"the next start has it, not the old record's: %s" % now.markers)
	b.drop()


## A save of the world in `store`, the map with it (`whole`: its regions too).
func _save(k: MapKeeper, store: WorldStore, whole: bool) -> SaveWriter:
	var w := SaveWriter.new(store)
	k.put(w, whole)
	w.start(false)
	w.finish()
	k.landed(w)
	return w


## A server that plays a copy of a world of this device (its folder carried over): the first time there the player has
## the map they had of it in single player, and the two part from then on. A server that plays another world, or the
## same one for another player, brings none.
func _test_copy_of_own() -> void:
	var id := WorldStore.id_of({})
	var own := WorldStore.new(SAVES + "/own2")
	WorldStore.new(SAVES + "/older").write_world({"format": WorldStore.FORMAT, "seed": 1.0})
	own.write_world({"format": WorldStore.FORMAT, "seed": 2.0, WorldStore.ID: id})
	var a := Game.new()
	a.keeper.open(own, {})
	a.explore(Vector2i(7, 7), Color.GREEN)
	a.markers.add(Vector2i(8, 9), 2, "home", "Home")
	_save(a.keeper, own, true)
	var had := a.all()
	a.drop()
	var before := _files(own.dir)
	var me := Seal.name_of(Seal.public_of(PlayerKey.mine()))
	for theirs: String in [WorldStore.map_name(id, "another"), WorldStore.map_name(WorldStore.id_of({}), me)]:
		var no := Game.new(theirs)
		no.keeper.join()
		_check(no.hud.minimap.regions.is_empty() and no.markers.count() == 0, "another world, or another player's, brings none")
		no.drop()
	var name := WorldStore.map_name(id, me)
	var b := Game.new(name)
	b.keeper.join()
	var now := b.all()
	_check(now.land == had.land and now.caves == had.caves and now.markers == had.markers, "the copy on a server has the map of the world: %s" % now)
	b.keeper.flush()
	_check(_files(MAPS + "/" + name) == before, "all of it is kept for the server's: %s" % [_files(MAPS + "/" + name)])
	b.markers.remove(0)
	b.explore(Vector2i(8, 8), Color.RED)
	b.keeper.close()
	b.drop()
	_check(_files(own.dir) == before and own.read_json(MapKeeper.MARKS).markers.list.size() == 1, "the world of this device keeps its own as it was")
	var c := Game.new(name)
	c.keeper.join()
	_check(c.hud.minimap.regions.size() == 2 and c.markers.count() == 0, "from then on the server's is its own")
	c.drop()


## A server made in this game plays a world of this device, whose map is the one single player has. One of a world not
## saved keeps none.
func _test_made_here() -> void:
	WorldStore.erase_dir(MAPS)
	var store := WorldStore.new(SAVES + "/made")
	var first := Game.new()
	first.markers.add(Vector2i(8, 9), 2, "home", "Old")
	store.write_json(OwnPlayer.FILE, {"format": WorldStore.FORMAT, "markers": first.markers.to_dict()})
	first.drop()
	var a := Game.new(_name("made"))
	a.link.hosted = Made.new()
	a.link.hosted.store.dir = store.dir
	a.keeper.join()
	_check(a.markers.count() == 1, "the host has the markers set in single player")
	a.explore(Vector2i(1, 1), Color.GREEN)
	a.seen.take(SEEN)
	a.keeper.close()
	_check(_files(store.dir) == ["1_1.bin", "cave_1_2_1.bin", "marks.json", "seen.bin"] and not DirAccess.dir_exists_absolute(MAPS),
		"the map goes into the world's folder: %s" % [_files(store.dir)])
	a.drop()
	var b := Game.new()
	b.keeper.open(store, store.read_player(OwnPlayer.FILE))
	_check(b.hud.minimap.regions.size() == 1 and b.markers.count() == 1 and b.seen.pack().is_empty(),
		"single player has it, without what is told there anyway")
	b.explore(Vector2i(1, 1), Color.RED)
	_save(b.keeper, store, true)
	_check(store.read_var(MapKeeper.SEEN) == SEEN, "and leaves what the host saw of others")
	b.drop()
	var c := Game.new(_name("made"))
	c.link.hosted = Made.new()
	c.link.hosted.saves = null
	c.link.hosted.store.dir = store.dir
	c.keeper.join()
	_check(c.markers.count() == 0 and not c.keeper.flush() and not DirAccess.dir_exists_absolute(MAPS), "of a world not saved nothing is kept")
	c.drop()


## The maps of the servers' worlds have so much room together: the world the player was in longest ago goes first, the one
## asked for stays, and loses what it had longest only when it alone is over.
func _test_room() -> void:
	WorldStore.erase_dir(MAPS)
	MapKeeper.trim(100, "x")
	_check(not DirAccess.dir_exists_absolute(MAPS), "no maps, nothing to do")
	var kb := func(n: int) -> String:
		return "x".repeat(n * 1024)
	_write_file(MAPS + "/zz/map/0_0.bin", kb.call(40))
	_write_file(MAPS + "/kept/map/9_9.bin", kb.call(10))
	_write_file(MAPS + "/kept/map/cave_0_1_0.bin", kb.call(10))
	OS.delay_msec(1100)
	_write_file(MAPS + "/aa/map/0_0.bin", kb.call(40))
	_write_file(MAPS + "/kept/map/1_1.bin", kb.call(10))
	_write_file(MAPS + "/kept/map/marks.json", kb.call(10))
	MapKeeper.trim(120 << 10, "kept")
	_check(DirAccess.get_directories_at(MAPS).size() == 3, "within the limit all stay")
	MapKeeper.trim(119 << 10, "kept")
	_check(Array(DirAccess.get_directories_at(MAPS)) == ["aa", "kept"], "over it the one written longest ago goes: %s" % [DirAccess.get_directories_at(MAPS)])
	MapKeeper.trim(40 << 10, "kept")
	_check(Array(DirAccess.get_directories_at(MAPS)) == ["kept"] and _files(MAPS + "/kept").size() == 4, "then the next")
	MapKeeper.trim(25 << 10, "kept")
	_check(_files(MAPS + "/kept") == ["1_1.bin", "marks.json"], "alone over it, it loses the regions painted longest ago: %s" % [_files(MAPS + "/kept")])
	MapKeeper.trim(0, "kept")
	_check(_files(MAPS + "/kept") == ["marks.json"], "and its markers never")


## What is no map in the files is left, and the game goes on with what is.
func _test_spoiled() -> void:
	var name := _name("spoiled")
	var dir := MAPS + "/" + name
	_visit(name).keeper.close()
	var junk := {MapKeeper.MARKS: {"markers": {"list": [[1], "x", [1, 2, 99, 5, 6]], "hidden": 5, "places": [1]}, "trail": {"points": 3}},
		MapKeeper.PASSED: {"sent": {7: {PIECE: 1}}, "since": 3, "land": {}, "caves": {}}, MapKeeper.SEEN: ["x"]}
	var store := WorldStore.new(dir)
	for round in 3:
		for f: String in junk:
			match round:
				0:
					_write_file(dir + "/" + f, "{broken")
				1:
					_write_file(dir + "/" + f, "")
				2:
					if f == MapKeeper.MARKS:
						store.write_json(f, junk[f])
					else:
						WorldStore.write_bytes_beside(dir + "/" + f, var_to_bytes(junk[f]))
						WorldStore._replace(dir + "/" + f)
		if round == 2:
			WorldStore.write_map_at(dir + "/map/0_0.bin", PackedByteArray([1, 2, 3]))
		var g := Game.new(name)
		g.keeper.join()
		_check(g.hud.minimap.regions.size() == (2 if round < 2 else 1) and g.markers.count() == (1 if round == 2 else 0) and g.hud.map_share.sent.is_empty()
			and g.seen.pack().is_empty() and g.trail.cells.is_empty(), "spoiled files (%d): %s" % [round, g.all()])
		g.markers.add(Vector2i.ONE, 1)
		_check(g.keeper.flush() and store.read_json(MapKeeper.MARKS).markers.list.size() == g.markers.count(), "and it writes on")
		g.drop()
