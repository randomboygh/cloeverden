extends "res://tests/unit/test_case.gd"
## One world as a file for another player (WorldFile, decision 245): what goes into it and that nothing of its giver's that
## lets anybody in does; how it comes to another device and back, whose character is whose there; what a file made by hand
## may not do; the mods that come with it; the way a world gives its place to it.

const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const SaveChoice := preload("res://src/client/save_choice.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const CharacterFile := preload("res://src/client/ui/character/character_file.gd")

const TOP := "user://test_world_file"
const ZIP := TOP + "/world.zip"
## Players by their key (Account.key): the giver, a key servers gave them before, two others.
const ME := "h:11111111111111111111111111111111aaaa"
const OLD := "h:22222222222222222222222222222222bbbb"
const FRIEND := "h:33333333333333333333333333333333cccc"
const GUEST := "h:44444444444444444444444444444444dddd"
const ID := "0123456789abcdef0123456789abcdef"
const SEED := 5
## What of the giver's must be nowhere in the file.
const SECRETS := ["ABCD-EFGH-JKLM-NPQR", "PRIVATE KEY", "the password", "the notes of another world"]


## What SaveChoice asks of the game: the world to start and what «Новый мир» is set to.
class Setup:
	func world_mods() -> Array:
		return []

	func world_options() -> Dictionary:
		return {}

	func value(_id: String) -> int:
		return 1


class Game:
	var settings := Setup.new()
	var world_seed := 0
	var world_options := {}
	var world_mods := []


func run() -> void:
	WorldStore.erase_dir(TOP)
	_test_given()
	_test_taken()
	_test_new_there()
	_test_back()
	_test_in_place()
	_test_refused()
	_test_left_out()
	_test_chunks()
	_test_mods()
	_test_map()
	_test_to_own()
	WorldStore.erase_dir(TOP)


## The worlds, the maps and the player's own files of device `name` are those in use from now on.
func _device(name: String) -> void:
	WorldStore.root = "%s/%s/saves" % [TOP, name]
	MapKeeper.root = "%s/%s/maps" % [TOP, name]
	PlayerKey.path = "%s/%s/player.key" % [TOP, name]
	PlayerCode.forget()


func _dir() -> String:
	return WorldStore.world_dir(SEED, WorldStore.settings_of({}))


## Writes `files` (Dictionaries as JSON, texts as they are) into the world's folder of the device in use, made anew.
func _world(files: Dictionary) -> void:
	WorldStore.erase_dir(_dir())
	for f: String in files:
		if files[f] is PackedByteArray:
			DirAccess.make_dir_recursive_absolute((_dir() + "/" + f).get_base_dir())
			SavesFile._write(_dir() + "/" + f, files[f])
		else:
			_write_file(_dir() + "/" + f, files[f] if files[f] is String else JSON.stringify(files[f]))


func _meta(more := {}) -> Dictionary:
	return {"format": WorldStore.FORMAT, "content": WorldStore.CONTENT, "seed": SEED, "settings": WorldStore.settings_of({}),
		"mods": ["core"], "materials": ["core:air", "core:stone"], WorldStore.ID: ID, "saved": "2026-12-20T10:00:00", "played": 3600.0, "sky": {"day": 40}, "own": 1,
		"next_player": 4, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 1}, {"item": "tools:chest", "cell": [5, 2, 3], "by": 2},
		{"item": "tools:chest", "cell": [9, 2, 3], "by": 0}]}.merged(more, true)


## The file of chunk x, z as the game writes one, of two levels: the lower stone, the upper air.
func _chunk(x: int, z: int, more := {}) -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(512)
	for i in 256:
		cells[i] = 1
	var d := {"key": Vector2i(x, z), "levels": 2, "cells": cells, "natural": cells, "shapes": cells, "trees": [], "planted": [[1, 2, 0, 3]], "order": 0}
	for name: String in ["air", "water", "leaf", "logs", "wild", "sloped", "corner"]:
		d[name] = PackedInt64Array()
		d[name].resize(256)
	d.air.fill(2)
	var path := TOP + "/chunk.bin"
	DirAccess.make_dir_recursive_absolute(TOP)
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(d.merged(more, true))
	f.close()
	return FileAccess.get_file_as_bytes(path)


func _record(branches: int, id: int, more := {}) -> Dictionary:
	var bag := Inventory.new()
	bag.add("resources:branch", branches)
	return {"format": WorldStore.FORMAT, "id": id, "position": [1.0, 2.0, 3.0], "inventory": bag.to_dict()}.merged(more, true)


func _branches(record: Dictionary) -> int:
	var bag := Inventory.new()
	if record.get("inventory") is Dictionary:
		bag.from_dict(record.inventory)
	return bag.count("resources:branch")


func _file(key: String) -> String:
	return OwnPlayer.file_of(OwnPlayer.name_of(key))


func _read(file: String) -> Dictionary:
	return WorldStore.read_json_at(_dir() + "/" + file)


## The world the giver played alone and as a server, with a friend and a guest: everything a folder may hold.
func _full(more := {}) -> Dictionary:
	return {WorldStore.WORLD: _meta(more), WorldStore.BACKUP: _meta(), WorldStore.SUMMARY: "{}",
		WorldStore.ACCESS: {"owners": {ME: "Ann"}, "owner_named": true, "hosts": {FRIEND: "Bob"}, "authors": {FRIEND: "Bob"}, "cheaters": [GUEST],
			"banned_keys": {GUEST: "Eve"}, "banned_names": ["eve"], "listed": ["bob"], "listed_keys": {FRIEND: "Bob"}, "listed_only": true,
			"retired": ["ann"], "password": "the password"},
		OwnPlayer.FILE: _record(7, 1, {"key": ME, "name": "Ann", "saved": "2026-12-20T10:00:00", "markers": {"list": ["the notes of another world"]}}),
		_file(FRIEND): _record(5, 2, {"name": "Bob", "saved": "2026-12-19T10:00:00"}),
		_file(GUEST): _record(3, 3, {"name": "Eve", "saved": "2026-12-18T10:00:00"}),
		OwnPlayer.file_of("aside_1"): _record(1, 1), "chunks/0_0.bin": _chunk(0, 0), "chunks/-3_12.bin": _chunk(-3, 12), "chunks/1_1.bin.tmp": "half",
		"map/0_0.bin": "the giver's map", "map/marks.json": {"saved": 1.0}, "player.code": "ABCD-EFGH-JKLM-NPQR", "server.cfg": "the password"}


## Packs the world of the device in use for the player of `keys`.
func _give(keys := [ME, OLD]) -> WorldFile:
	var job := WorldFile.new()
	if job.pack(_dir(), keys, ZIP):
		while not job.step(1000):
			pass
	return job


## Takes the file in for the player of `keys`.
func _take(keys: Array, mods := TOP + "/mods") -> WorldFile:
	var job := WorldFile.new()
	if job.open(ZIP, keys, mods):
		job.take()
		while not job.step(1000):
			pass
	return job


## A zip of `files` ([name, bytes or text] each) with the note of a world's file, unless one is among them.
func _zip(files: Array) -> void:
	var zip := ZIPPacker.new()
	zip.open(ZIP)
	if not files.any(func(f: Array) -> bool: return f[0] == SavesFile.MANIFEST):
		files = [[SavesFile.MANIFEST, JSON.stringify({"kind": WorldFile.KIND, "format": 1})]] + files
	for f: Array in files:
		zip.start_file(f[0])
		zip.write_file(f[1] if f[1] is PackedByteArray else str(f[1]).to_utf8_buffer())
		zip.close_file()
	zip.close()


## The files of the zip: {name: bytes}.
func _unzip() -> Dictionary:
	var out := {}
	var zip := ZIPReader.new()
	zip.open(ZIP)
	for f in zip.get_files():
		out[f] = zip.read_file(f)
	zip.close()
	return out


func _test_given() -> void:
	_device("a")
	_world(_full())
	var before := {}
	for f in ["world.json", "access.json", OwnPlayer.FILE, _file(FRIEND)]:
		before[f] = FileAccess.get_file_as_bytes(_dir() + "/" + f)
	var job := _give()
	var files := _unzip()
	var names := files.keys()
	names.sort()
	var want := [SavesFile.MANIFEST, "world/world.json", "world/access.json", "world/" + _file(ME), "world/" + _file(FRIEND), "world/" + _file(GUEST),
		"world/chunks/0_0.bin", "world/chunks/-3_12.bin"]
	want.sort()
	_check(job.out.error == "" and names == want and job.out.files == want.size() and job.out.bytes > 0 and job.percent() == 100,
		"the file holds the world and those who played in it: %s, %s" % [names, job.out])
	var all := "".join(files.values().map(func(b: PackedByteArray) -> String: return b.get_string_from_utf8()))
	for s: String in SECRETS:
		_check(not all.contains(s), "nothing in it lets anybody in or tells of another place: %s" % s)
	var access: Dictionary = JSON.parse_string(files["world/access.json"].get_string_from_utf8())
	_check(access == {"banned_keys": {GUEST: "Eve"}, "banned_names": ["eve"], "listed": ["bob"], "listed_keys": {FRIEND: "Bob"}, "listed_only": true,
		"retired": ["ann"]}, "who may come in goes along, who rules there does not: %s" % access)
	var mine: Dictionary = JSON.parse_string(files["world/" + _file(ME)].get_string_from_utf8())
	_check(_branches(mine) == 7 and int(mine.id) == 1 and mine.name == "Ann" and not mine.has("key") and not mine.has("markers"),
		"the giver's own character is a player's like any, without their map: %s" % [mine.keys()])
	var meta: Dictionary = JSON.parse_string(files["world/world.json"].get_string_from_utf8())
	_check(int(meta.own) == 0 and meta.id == ID and int(meta.placed[0].by) == 1, "the world in the file is nobody's, and is the same one: %s" % [meta.own])
	for f: String in before:
		_check(FileAccess.get_file_as_bytes(_dir() + "/" + f) == before[f], "%s of the world here is as it was" % f)

	_check(not WorldStore.list_worlds()[0].handed, "a file made is not given yet")
	job.mark()
	_check(WorldStore.list_worlds()[0].handed and _read(WorldStore.HANDED).id == ID, "the world here is told as given away")
	WorldStore.write_json_at(_dir() + "/world.json", _meta({"saved": "2026-12-21T10:00:00"}))
	_check(not WorldStore.list_worlds()[0].handed, "till it is played again")
	var people := WorldFile.people(_dir(), [ME])
	_check(people.map(func(p: Dictionary) -> Array: return [p.name, p.mine]) == [["Ann", true], ["Bob", false], ["Eve", false]],
		"those who played there, the player first, then who was there last: %s" % [people.map(func(p: Dictionary) -> String: return p.name)])
	# With two characters of the giver's in it the world is not packed till they are asked which one it is (ContinueAs).
	_world({WorldStore.WORLD: _meta(), OwnPlayer.FILE: _record(7, 0), _file(ME): _record(4, 2)})
	_check(_give().out.error != "" and WorldFile.new().pack(TOP + "/nowhere", [ME], ZIP) == false, "a world of two characters of theirs asks first")
	_check(_give([""]).out.error != "", "nor one whose character is not known by a key yet")


## The friend takes it: their own character goes on, the giver finds theirs by the key.
func _test_taken() -> void:
	_device("a")
	_world(_full())
	_give()
	_device("b")
	var job := WorldFile.new()
	_check(job.open(ZIP, [FRIEND, GUEST.left(8)], TOP + "/mods"), "the friend's game opens the file: %s" % job.out.error)
	var w := job.world
	_check(w.seed == SEED and w.day == 40 and w.dir == _dir() and w.id == ID and w.here.is_empty() and w.missing.is_empty() and not job.asks()
		and w.people.map(func(p: Dictionary) -> Array: return [p.name, p.mine]) == [["Bob", true], ["Ann", false], ["Eve", false]],
		"and shows which world it is and who is in it: %s" % [w.people.map(func(p: Dictionary) -> String: return p.name)])
	_check(not DirAccess.dir_exists_absolute(WorldStore.root), "nothing is written before it is taken")
	job.close()
	job = _take([FRIEND])
	_check(job.out.error == "" and job.out.skipped == 0 and not DirAccess.dir_exists_absolute(WorldFile.STAGE)
		and not DirAccess.dir_exists_absolute(WorldFile._aside()), "it is taken whole: %s" % job.out)
	var own := _read(OwnPlayer.FILE)
	var meta: Dictionary = WorldStore.read_world(_dir()).meta
	_check(_branches(own) == 5 and own.key == FRIEND and int(own.id) == 2 and int(meta.own) == 2 and meta.id == ID,
		"the world is theirs, and they go on in it as who they were: %s" % [meta.own])
	_check(meta.placed.map(func(e: Dictionary) -> int: return int(e.by)) == [1, 2, 0], "what each set down is theirs still, nobody's is nobody's: %s" % [meta.placed])
	var other := OwnPlayer.look(_dir(), [ME])
	_check(_branches(other.server) == 7 and int(other.server.id) == 1 and not FileAccess.file_exists(_dir() + "/" + _file(FRIEND)),
		"the one who gave it away is known there by their key")
	var access := _read(WorldStore.ACCESS)
	_check(access.banned_keys.has(GUEST) and not access.has("owners") and not access.has("hosts") and not access.has("cheaters"),
		"nobody rules there but who makes the server: %s" % [access.keys()])
	_check(FileAccess.get_file_as_bytes(_dir() + "/chunks/-3_12.bin") == _chunk(-3, 12) and not DirAccess.dir_exists_absolute(_dir() + "/map"),
		"the land came, no map of the giver's")
	var listed := WorldStore.list_worlds()
	_check(listed.size() == 1 and listed[0].day == 40 and listed[0].id == ID and not listed[0].handed, "it is among the worlds here: %s" % [listed])


## Taken by one who has not played there: a number nobody has had, the world's own character is made as they come in.
func _test_new_there() -> void:
	_device("c")
	var job := _take(["h:55555555555555555555555555555555eeee"])
	var meta: Dictionary = WorldStore.read_world(_dir()).meta
	_check(job.out.error == "" and int(meta.own) == 4 and not FileAccess.file_exists(_dir() + "/" + OwnPlayer.FILE)
		and not job.world.people.any(func(p: Dictionary) -> bool: return p.mine), "somebody new there starts as a new player: %s" % [meta.own])
	var own := OwnPlayer.settle(_dir(), ["h:55555555555555555555555555555555eeee"], meta)
	_check(own.id == 4 and OwnPlayer.is_new(own.record) and _branches(OwnPlayer.look(_dir(), [ME]).server) == 7, "and nobody's character is theirs")


## The world comes back to who gave it away, played on by the friend.
func _test_back() -> void:
	_device("b")
	WorldStore.write_json_at(_dir() + "/world.json", _meta({"own": 2, "saved": "2026-12-22T10:00:00", "sky": {"day": 55}}))
	WorldStore.write_json_at(_dir() + "/" + _file(ME), _record(9, 1, {"name": "Ann"}))
	_give([FRIEND])
	_device("a")
	var job := WorldFile.new()
	_world(_full())
	WorldStore.mark_handed(_dir(), ID)
	_check(job.open(ZIP, [ME, OLD], TOP + "/mods") and not job.other() and not job.asks(), "the world given away and not played since gives its place unasked")
	job.close()
	# Older than the one here: somebody took the wrong file.
	WorldStore.write_json_at(_dir() + "/world.json", _meta({"saved": "2026-12-23T10:00:00"}))
	WorldStore.mark_handed(_dir(), ID)
	job = WorldFile.new()
	_check(job.open(ZIP, [ME, OLD], TOP + "/mods") and job.asks(), "but not to an older one of its own")
	job.close()
	DirAccess.remove_absolute(_dir() + "/" + WorldStore.HANDED)
	job = WorldFile.new()
	_check(job.open(ZIP, [ME, OLD], TOP + "/mods") and job.asks() and not job.other(), "one played since is asked about")
	job.close()
	WorldStore.write_json_at(_dir() + "/world.json", _meta({"id": ID.reverse()}))
	job = WorldFile.new()
	_check(job.open(ZIP, [ME, OLD], TOP + "/mods") and job.asks() and job.other(), "and so is another world of the same seed and settings")
	job.close()
	job = _take([ME, OLD])
	_check(job.out.error == "" and _branches(_read(OwnPlayer.FILE)) == 9 and _read(OwnPlayer.FILE).key == ME and _read("world.json").id == ID
		and _branches(OwnPlayer.look(_dir(), [FRIEND]).server) == 5 and not FileAccess.file_exists(_dir() + "/" + WorldStore.HANDED)
		and not FileAccess.file_exists(_dir() + "/map/0_0.bin"),
		"the one who gave it goes on in it as who they are there now, and nothing of the world it took the place of is left")

	# A world saved before there were numbers gets its number as it is given away, and is known by it when it is back.
	var old := _meta()
	old.erase(WorldStore.ID)
	_world({WorldStore.WORLD: old, OwnPlayer.FILE: _record(7, 1, {"key": ME})})
	_give().mark()
	var id: String = JSON.parse_string(_unzip()["world/world.json"].get_string_from_utf8()).id
	_check(WorldStore.is_number(id) and _read(WorldStore.HANDED).id == id and not _read("world.json").has(WorldStore.ID), "a number is made for it: %s" % id)
	_give()
	_check(JSON.parse_string(_unzip()["world/world.json"].get_string_from_utf8()).id == id, "the same one however many times it is given")
	job = WorldFile.new()
	_check(job.open(ZIP, [ME], TOP + "/mods") and not job.other() and not job.asks(), "and it is the same world when it comes back")
	job.close()


## The world here gives its place in one move: what a run cut short leaves is one of the two, whole.
func _test_in_place() -> void:
	_device("d")
	_world({WorldStore.WORLD: _meta({"sky": {"day": 1}}), "chunks/5_5.bin": "of the one here"})
	# Between the two moves the game was stopped: the one here lies aside, its place is empty.
	DirAccess.make_dir_recursive_absolute(WorldFile._aside())
	DirAccess.rename_absolute(_dir(), WorldFile._aside() + "/" + _dir().get_file())
	_check(WorldStore.list_worlds().is_empty(), "a world set aside is not among the worlds")
	WorldStore.write_current(SEED, WorldStore.settings_of({}))
	var game := Game.new()
	var choice := SaveChoice.new(game)
	choice.choose_world()
	_check(choice.has_save and game.world_seed == SEED and FileAccess.get_file_as_string(_dir() + "/chunks/5_5.bin") == "of the one here"
		and not DirAccess.dir_exists_absolute(WorldFile._aside()), "it is back in its place at the next start")
	# After both the one aside has given its place.
	DirAccess.make_dir_recursive_absolute(WorldFile._aside() + "/" + _dir().get_file())
	_write_file(WorldFile._aside() + "/" + _dir().get_file() + "/world.json", "{}")
	WorldFile.mend()
	_check(WorldStore.list_worlds()[0].day == 1 and not DirAccess.dir_exists_absolute(WorldFile._aside()), "one whose place is taken goes")
	# The file's world cannot take the place: the one here stays.
	var job := WorldFile.new()
	_check(job.open(ZIP, [ME], TOP + "/mods") and job.asks(), "the file is one again")
	job._dir = _dir()
	WorldStore.erase_dir(WorldFile.STAGE)
	_check(not job._swap() and FileAccess.get_file_as_string(_dir() + "/chunks/5_5.bin") == "of the one here"
		and not DirAccess.dir_exists_absolute(WorldFile._aside()), "nothing came, and the one here is as it was")
	job.close()


## What is no file of a world, or of one this game cannot take, says so; nothing is written.
func _test_refused() -> void:
	_device("e")
	var refused := func(files: Array) -> String:
		_zip(files)
		var job := WorldFile.new()
		return "opened" if job.open(ZIP, [ME], TOP + "/mods") else job.out.error
	var world := func(more: Dictionary) -> Array:
		return ["world/world.json", JSON.stringify(_meta(more))]
	_write_file(ZIP, "no zip at all")
	var none := WorldFile.new()
	_check(not none.open(ZIP, [ME], TOP + "/mods") and none.out.error == "[this_is_not_a_zip]", "a file that is no zip: %s" % none.out.error)
	_check(refused.call([[SavesFile.MANIFEST, JSON.stringify({"kind": SavesFile.KIND})]]) == "[a_file_of_all_saves]", "the player's own saves are told apart")
	_check(SavesFile.kind_of(ZIP) == SavesFile.KIND, "by what the zip says it is")
	var saves := SavesFile.new()
	_zip([world.call({})])
	_check(not saves.take(ZIP, TOP + "/e", "") and SavesFile.kind_of(ZIP) == SavesFile.ONE_WORLD, "and a world's file is not taken for them")
	_check(refused.call([world.call({})]) == "opened", "one made by hand as it should be opens")
	for case: Array in [["no note", [[SavesFile.MANIFEST, "[]"], world.call({})]], ["another note", [[SavesFile.MANIFEST, "{\"kind\": \"mods\"}"], world.call({})]],
			["no world", []], ["a world that is no JSON", [["world/world.json", "{"]]], ["no seed", [["world/world.json", JSON.stringify({"format": 2})]]],
			["the seed of a testing world", [world.call({"seed": -1})]], ["a day that is no number", [world.call({"sky": {"day": [1]}})]],
			["a sky that is none", [world.call({"sky": [1]})]], ["settings that are none", [world.call({"settings": 5})]],
			["a setting that is no number", [world.call({"settings": {"size": {}}})]], ["mods that are no list", [world.call({"mods": "core"})]],
			["a time that is no text", [world.call({"saved": 7})]], ["hours that are no number", [world.call({"played": "much"})]],
			["a file twice", [world.call({}), ["world/chunks/0_0.bin", "a"], ["world/chunks/0_0.bin", "b"]]]]:
		_check(refused.call(case[1]) == "[not_a_file_of_a_world]", "%s: %s" % [case[0], refused.call(case[1])])
	_check(refused.call([world.call({"format": WorldStore.FORMAT + 1})]) == "[file_of_a_newer_game]"
		and refused.call([[SavesFile.MANIFEST, JSON.stringify({"kind": WorldFile.KIND, "format": 2})], world.call({})]) == "[file_of_a_newer_game]",
		"a newer game's says so")
	_check(not DirAccess.dir_exists_absolute(WorldStore.root) and not DirAccess.dir_exists_absolute(WorldFile.STAGE), "nothing was written")

	# A number no JSON has a word for (read, 1e999 is infinity; written, it is no number at all).
	var endless := func(more: Dictionary) -> Array:
		return ["world/world.json", JSON.stringify(_meta(more)).replace("\"endless\"", "1e999")]
	for more: Dictionary in [{"settings": {"size": "endless"}}, {"sky": {"day": "endless"}}, {"played": "endless"}]:
		_check(refused.call([endless.call(more)]) == "[not_a_file_of_a_world]", "one without end in the list of worlds: %s" % [more])
	_world({WorldStore.WORLD: _meta({"sky": {"day": 7}})})
	_zip([endless.call({"placed": [{"item": "tools:chest", "cell": [1, 2, "endless"], "by": 1}]})])
	var job := _take([ME])
	_check(job.out.error == "[the_world_could_not_be_taken]" and WorldStore.list_worlds().size() == 1 and WorldStore.list_worlds()[0].day == 7
		and not DirAccess.dir_exists_absolute(WorldFile.STAGE), "one deeper in it: the world here stays, a file nobody could open again takes no place: %s" % job.out)


## What a file made by hand may not bring: names of no file of a world, one's own character marked by hand, a ruler.
func _test_left_out() -> void:
	_device("f")
	var bad := ["world/../../evil.cfg", "world/players/../../x.json", "world/players/local.json", "world/players/aside_1.json",
		"world/players/%s.JSON" % OwnPlayer.name_of(ME), "world/map/0_0.bin", "world/map/marks.json", "world/handed.json", "world/world.json.bak",
		"world/chunks/a_b.bin", "world/chunks/0_0.bin.tmp", "world/chunks/00_1.bin", "world/chunks/x/0_0.bin", "user/player.key", "user/saves/current.json",
		"content/core/data/items.yaml", "content/../x.yaml", "content/mine/data/items.yaml", "x.txt"]
	_zip([["world/world.json", JSON.stringify(_meta({"own": 3}))], ["world/access.json", JSON.stringify({"owners": {ME: "Eve"}, "owner_named": true,
		"hosts": [], "banned_keys": [], "banned_names": ["bob"], "listed_only": "yes"})], ["world/chunks/0_0.bin", _chunk(0, 0)]]
		+ bad.map(func(n: String) -> Array: return [n, "evil"]))
	var job := _take([FRIEND])
	var here := []
	for f in SavesFile._files_in(TOP + "/f", ""):
		here.append(f)
	here.sort()
	var at := "saves/%s/" % _dir().get_file()
	_check(job.out.error == "" and job.out.skipped == bad.size() and here == [at + "access.json", at + "chunks/0_0.bin", at + "summary.json", at + "world.json"],
		"only what a world is made of comes: %s, %s" % [job.out, here])
	_check(_read(WorldStore.ACCESS) == {"banned_names": ["bob"]}, "no ruler comes with it, nor lists that are none: %s" % _read(WorldStore.ACCESS))
	_check(int(_read("world.json").own) == 4 and not DirAccess.dir_exists_absolute(TOP + "/mods"), "whatever it says of whose it is: %s" % _read("world.json").own)
	# A name is shown as the game shows any: cleaned and cut.
	_zip([["world/world.json", JSON.stringify(_meta())], ["world/" + _file(GUEST), JSON.stringify(_record(1, 2, {"name": "x".repeat(500) + "\n[b]"}))],
		["world/" + _file(ME), JSON.stringify({"format": 2, "inventory": "none"})]])
	job = WorldFile.new()
	_check(job.open(ZIP, [ME], TOP + "/mods") and job.world.people.size() == 1 and job.world.people[0].name.length() <= WorldFile.NAME_MOST,
		"those shown are players, their names no longer than one is: %s" % [job.world.people.map(func(p: Dictionary) -> String: return p.name)])
	job.close()
	var bag := Inventory.new()
	bag.from_dict({"slots": [["resources:branch", []], ["resources:branch", null], ["resources:branch", 2]]})
	var none := Inventory.new()
	none.from_dict({"slots": 5})
	_check(bag.count("resources:branch") == 2 and none.count("resources:branch") == 0, "a bag broken by hand is read as far as it can be")


## The land in a file made by hand: a chunk the game would never be done with, or that asks for all the memory there is, is
## left out, and the rest of the world comes.
func _test_chunks() -> void:
	_device("g")
	var good := _chunk(4, 4)
	var said := func(at: int, number: int) -> PackedByteArray:
		var bytes := good.duplicate()
		bytes.encode_u32(at, number)
		return bytes
	var cells := PackedByteArray()
	cells.resize(512)
	cells[300] = 2
	var high := PackedInt64Array()
	high.resize(256)
	high[9] = 4
	var bad := {"no file of a chunk": "a chunk".to_utf8_buffer(), "none at all": PackedByteArray(), "cut short": good.slice(0, good.size() / 2),
		"the ground of another place": _chunk(4, 5), "a material there is none of": _chunk(4, 4, {"cells": cells}),
		"cells of no level": _chunk(4, 4, {"cells": cells.slice(0, 40)}), "a level over the top": _chunk(4, 4, {"wild": high}),
		"no levels": _chunk(4, 4, {"levels": 0}), "a level that is none": _chunk(4, 4, {"levels": true}), "a tree that is none": _chunk(4, 4, {"planted": [null]}),
		"trees that are none": _chunk(4, 4, {"planted": 1e300}), "the size of all memory": said.call(12, 0xffffffff), "pieces of a byte": said.call(8, 1),
		"pieces of all memory": said.call(8, 0xffffffff), "none of any size": said.call(8, 0), "a piece longer than the file": said.call(16, 0xfffffff0),
		"packed in another way": said.call(4, 0)}
	var taken := []
	for why: String in bad:
		_zip([["world/world.json", JSON.stringify(_meta())], ["world/chunks/4_4.bin", bad[why]], ["world/chunks/0_0.bin", _chunk(0, 0)]])
		WorldStore.erase_dir(_dir())
		var job := _take([ME])
		if job.out.error != "" or job.out.skipped != 1 or WorldStore.new(_dir()).chunk_count() != 1:
			taken.append(why)
	_check(taken.is_empty(), "of a chunk made by hand nothing comes, of the rest all: %s" % [taken])
	# The number of a material is looked for in the order the chunk was written in (Numbering).
	var orders := {"numberings": [{"materials": ["core:air", "core:stone"]}, {"materials": ["core:air", "core:stone", "core:dirt"]}]}
	_zip([["world/world.json", JSON.stringify(_meta(orders))], ["world/chunks/4_4.bin", _chunk(4, 4, {"cells": cells, "order": 1})],
		["world/chunks/5_4.bin", _chunk(5, 4, {"cells": cells})]])
	var job := _take([ME])
	var store := WorldStore.new(_dir())
	_check(job.out.skipped == 1 and store.has_chunk(Vector2i(4, 4)) and not store.has_chunk(Vector2i(5, 4)) and store.read_chunk(Vector2i(4, 4)).cells == cells,
		"each chunk by the materials it was written with: %s" % job.out)


## The mods of the world that the game has not come with it, whole; the game's own are never written over.
func _test_mods() -> void:
	_device("a")
	ModFiles.extra_dir = TOP + "/a_mods"
	ModFiles.read_extra()
	for f: String in ["mine/mod.yaml", "mine/data/items.yaml", "mine/notes.txt", "other/mod.yaml", "core/data/items.yaml", "bare/data/items.yaml"]:
		_write_file(ModFiles.extra_dir + "/" + f, "# " + f)
	_world({WorldStore.WORLD: _meta({"mods": ["core", "mine", "bare", 5, "gone/part"]}), OwnPlayer.FILE: _record(7, 1, {"key": ME})})
	_check(Array(WorldFile.own_mods(["core", "mine", "mine/part", "bare", "../x", 5])) == ["mine"], "a mod of one's own the world is played with")
	var job := _give()
	var names := _unzip().keys().filter(func(n: String) -> bool: return n.begins_with("content/"))
	names.sort()
	_check(job.out.error == "" and names == ["content/mine/data/items.yaml", "content/mine/mod.yaml"],
		"goes along, no other one does, nor what is changed in the game's own: %s" % [names])
	ModFiles.extra_dir = ""
	ModFiles.read_extra()
	_device("g")
	var mods := TOP + "/g_mods"
	job = WorldFile.new()
	_check(job.open(ZIP, [FRIEND], mods) and job.world.brings == ["mine"] and job.world.missing == ["bare", "gone/part"],
		"what comes and what is not there is told: %s, %s" % [job.world.brings, job.world.missing])
	job.take()
	_check(job._todo[-1][0] == "content/mine/mod.yaml", "what makes it a mod comes last: %s" % [job._todo[-1]])
	job.step(-1)
	job.close()
	DirAccess.remove_absolute(mods + "/mine/mod.yaml")
	job = _take([FRIEND], mods)
	_check(job.out.error == "" and job.out.mods == 2 and FileAccess.get_file_as_string(mods + "/mine/data/items.yaml") == "# mine/data/items.yaml"
		and FileAccess.file_exists(mods + "/mine/mod.yaml"), "one that came in part comes again: %s" % job.out)
	_write_file(mods + "/mine/data/items.yaml", "# the player's")
	job = _take([FRIEND], mods)
	_check(job.world.brings.is_empty() and job.out.mods == 0 and job.out.skipped == 2 and FileAccess.get_file_as_string(mods + "/mine/data/items.yaml") == "# the player's",
		"one there already stays as it is: %s" % job.out)
	_zip([["world/world.json", JSON.stringify(_meta())]] + ["core", "Bad", "..", "good"].map(func(m: String) -> Array: return ["content/%s/mod.yaml" % m, "x"])
		+ [["content/good/run.gd", "x"], ["content/good/a/../../b.yaml", "x"], ["content/good/x.png", "no picture"]])
	job = _take([FRIEND], TOP + "/h_mods")
	_check(job.world.brings == ["good"] and job.out.mods == 1 and Array(SavesFile._files_in(TOP + "/h_mods", "")) == ["good/mod.yaml"],
		"only a mod's own files, and none of the game's: %s, %s" % [job.world.brings, SavesFile._files_in(TOP + "/h_mods", "")])


## The player's own map of the world, drawn on its former server or here, is the world's from now on: the one written last.
func _test_map() -> void:
	_device("i")
	PlayerKey.prepare()
	var who := Seal.name_of(Seal.public_of(PlayerKey.mine()))
	var kept := "%s/%s/map/" % [MapKeeper.root, WorldStore.map_name(ID, who)]
	_zip([["world/world.json", JSON.stringify(_meta())], ["world/chunks/0_0.bin", _chunk(0, 0)]])
	_take([FRIEND])
	_check(not DirAccess.dir_exists_absolute(_dir() + "/map"), "no map where the player has none of it")
	_write_file(kept + "0_0.bin", "of the server")
	_write_file(kept + "1_1.bin.tmp", "half")
	_write_file(kept + "marks.json", "{\"saved\": 2000}")
	_take([FRIEND])
	_check(FileAccess.get_file_as_string(_dir() + "/map/0_0.bin") == "of the server" and not FileAccess.file_exists(_dir() + "/map/1_1.bin.tmp"),
		"the one drawn on its former server")
	_write_file(_dir() + "/map/0_0.bin", "of here")
	_write_file(_dir() + "/map/marks.json", "{\"saved\": 3000}")
	_take([FRIEND])
	_check(FileAccess.get_file_as_string(_dir() + "/map/0_0.bin") == "of here", "the one of the world here, written later")
	DirAccess.remove_absolute(_dir() + "/" + WorldStore.SUMMARY)
	WorldStore.write_json_at(_dir() + "/world.json", _meta({"id": ID.reverse()}))
	_take([FRIEND])
	_check(FileAccess.get_file_as_string(_dir() + "/map/0_0.bin") == "of the server", "but not that of another world in its place")


## A file for the player's own other device has the character and the map, which the one for a friend has not: there the character
## plays on, though another one was there. So does one of two who live in the world, whichever of them has it now.
func _test_to_own() -> void:
	_device("own_a")
	_world(_full({"placed": []}))
	var who := {"code": CharacterCode.make(), "moves": [], "name": "Ann", "looks": {"skin": 2}}
	var key: String = PlayerCode.keys_of_given(who)[0]
	var job := WorldFile.new()
	_check(job.pack(_dir(), [ME, OLD], ZIP, [], who), "packed")
	while not job.step(1000):
		pass
	var files := _unzip()
	_check(files.has(CharacterFile.CHARACTER) and files.get("world/map/0_0.bin", PackedByteArray()).get_string_from_utf8() == "the giver's map", "with the character and the map: %s" % [files.keys()])
	_check(SavesFile.kind_of(ZIP) == SavesFile.ONE_WORLD and not files.has("world/player.code") and not "the password" in str(files[("world/" + WorldStore.ACCESS)].get_string_from_utf8()),
		"a world's file as any other, without the passwords")
	_give()
	_check(not _unzip().has(CharacterFile.CHARACTER) and not _unzip().has("world/map/0_0.bin"), "the one for a friend has neither")
	# The world of two characters of the device, the other one its own now: the file is of the one who plays.
	_world({WorldStore.WORLD: _meta({"placed": []}), OwnPlayer.FILE: _record(4, 1, {"key": OLD}), _file(key): _record(9, 2, {"key": key}),
		"map/0_0.bin": "of the other one", "%s/%s/0_0.bin" % [WorldStore.MAPS, OwnPlayer.name_of(key)]: "of theirs"})
	job = WorldFile.new()
	_check(job.pack(_dir(), [key], ZIP, [[OLD]], who), "packed for one of two")
	while not job.step(1000):
		pass
	_check(_unzip()["world/map/0_0.bin"].get_string_from_utf8() == "of theirs", "with their own map")
	_device("own_b")
	job = WorldFile.new()
	_check(job.open(ZIP, [FRIEND], TOP + "/mods") and job.world.who.name == "Ann" and job.world.people.filter(func(p: Dictionary) -> bool: return p.mine).size() == 1,
		"on the other device it says who comes with it: %s" % [job.world])
	job.taken_by([key])
	job.take()
	while not job.step(1000):
		pass
	var found := OwnPlayer.look(_dir(), [key], [[FRIEND]])
	_check(job.out.error == "" and _branches(found.single if found.single.get("key") == key else found.server) == 9 and FileAccess.get_file_as_string(_dir() + "/map/0_0.bin") == "of theirs",
		"there they go on with all they had, the map too: %s" % [found])
