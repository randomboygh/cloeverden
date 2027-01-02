extends "res://tests/unit/test_case.gd"
## Whose world it is (OwnPlayer, decision 245): the one record of the world's own character for single player and a
## server, found in the folders of every kind there was before; two characters of one player asked about once, the
## other kept; all that was theirs under another number, 0 above all, theirs by one; what a save says of it; what of it
## a world given away has (handed).

const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Moving := preload("res://src/client/game/moving.gd")
const Land := preload("res://src/client/game/land.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const ServerMainConfig := preload("res://src/server/config.gd")

const DIR := "user://test_saves/own_player"
## Players by their key (Account.key): the one of this device, one key servers gave them before, another's.
const ME := "h:11111111111111111111111111111111aaaa"
const OLD := "h:22222222222222222222222222222222bbbb"
const FRIEND := "h:33333333333333333333333333333333cccc"
## Another character of this device: its key, the one before its code was changed.
const SECOND := "h:44444444444444444444444444444444dddd"
const SECOND_WAS := "h:55555555555555555555555555555555eeee"


func run() -> void:
	_test_new()
	_test_alone()
	_test_from_server()
	_test_two()
	_test_two_choose()
	_test_other_key()
	_test_other_character()
	_test_older_game()
	_test_no_owner()
	_test_unread()
	_test_number()
	_test_renumber()
	_test_texts()
	_test_server_record()
	_test_server_first_save()
	_test_team_land()
	_test_made_animals()
	_test_moving()
	_test_handed()
	_test_change_places()
	_test_change_places_old()
	_test_learned()
	_test_host_of_several()
	_test_maps()
	WorldStore.erase_dir(DIR)


## A world's folder of these files; its world.json as a game reads it.
func _world(files: Dictionary, meta := {}) -> Dictionary:
	WorldStore.erase_dir(DIR)
	DirAccess.make_dir_recursive_absolute(DIR + "/" + WorldStore.PLAYERS)
	for f: String in files:
		WorldStore.write_json_at(DIR + "/" + f, files[f])
	if not meta.is_empty():
		WorldStore.write_json_at(DIR + "/" + WorldStore.WORLD, _meta(meta))
	return JSON.parse_string(JSON.stringify(_meta(meta))) if not meta.is_empty() else {}


func _meta(meta: Dictionary) -> Dictionary:
	return {"format": WorldStore.FORMAT, "seed": 5}.merged(meta, true)


## A character's record with `branches` in the bag, as either game writes it.
func _record(branches: int, more := {}) -> Dictionary:
	var bag := Inventory.new()
	bag.add("resources:branch", branches)
	return {"format": WorldStore.FORMAT, "position": [1.0, 2.0, 3.0], "inventory": bag.to_dict()}.merged(more, true)


func _branches(record: Dictionary) -> int:
	var bag := Inventory.new()
	if record.get("inventory") is Dictionary:
		bag.from_dict(record.inventory)
	return bag.count("resources:branch")


func _files() -> Array:
	var out := Array(DirAccess.get_files_at(DIR + "/" + WorldStore.PLAYERS))
	out.sort()
	return out


func _file(key: String) -> String:
	return OwnPlayer.file_of(OwnPlayer.name_of(key))


func _test_new() -> void:
	var meta := _world({})
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == OwnPlayer.FIRST and own.key == ME and not own.ask and OwnPlayer.is_new(own.record)
		and own.record == {"id": 1, "key": ME}, "a new world's player is its first, known by the device's key: %s" % [own])
	_check(meta.is_empty(), "a new world's world.json stays empty: it would pass for an old save (Numbering.of_world)")
	own = OwnPlayer.settle(DIR, [""], meta)
	_check(own.id == 1 and own.key == "" and own.record == {"id": 1}, "with no key made yet the save does not say whose it is: %s" % [own])


## A world played alone by a game before this: number 0 everywhere, no marks.
func _test_alone() -> void:
	var record := _record(7)
	var note := ["tools:note", 1, 0, null, 0, Notes.make("tools:note", 0, "", "mine")]
	record.inventory.slots = [note, ["tools:chest", 1, 0, {"slots": [null, note]}], record.inventory.slots[0]]
	var meta := _world({OwnPlayer.FILE: record}, {"placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0}]})
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 1 and own.key == ME and not own.ask and _branches(own.record) == 7 and meta.own == 1 and meta.placed[0].by == 1,
		"a world played alone is this player's, by a number of theirs: %s, %s" % [own.id, meta])
	var bag: Array = own.record.inventory.slots
	_check(Notes.read(bag[0][5]).by == 1 and Notes.read(bag[1][3].slots[1][5]).by == 1, "and what they wrote, in the bag and in a chest there: %s" % [bag])
	# Its server had other players: their numbers stay theirs.
	meta = _world({OwnPlayer.FILE: _record(7), _file(FRIEND): _record(1, {"id": 3})}, {"next_player": 4})
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 4 and not own.ask and _files().size() == 2, "a number nobody has had: %s" % own.id)


## A world the player only opened as a server: the character it kept for them, under this device's key or under one a
## server gave them before, is the world's own; the one played last, when there are several.
func _test_from_server() -> void:
	var meta := _world({_file(ME): _record(5, {"id": 2, "name": "Ann"})}, {"next_player": 3})
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 2 and own.key == ME and not own.ask and _branches(own.record) == 5 and own.record.name == "Ann"
		and _files() == ["local.json"], "the character a server kept is the world's own from now on, not a copy: %s" % [_files()])
	meta = _world({_file(ME): _record(5, {"id": 2, "saved": "2026-12-01T10:00:00"}),
		_file(OLD): _record(6, {"id": 9, "saved": "2026-12-05T10:00:00"})}, {"next_player": 10})
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 9 and _branches(own.record) == 6 and _files() == [_file(ME).get_file(), "local.json"],
		"of several the one saved last: %s, %s" % [own.id, _files()])
	WorldStore.write_json_at(DIR + "/" + OwnPlayer.FILE, own.record)
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 9 and not own.ask and _branches(own.record) == 6 and _files().size() == 2, "who is known for the world's own is asked about no other of theirs")


## Two characters of one player: the question; before it is answered single player goes on with the world's own and a
## server with the one it kept, and what either did in the world goes by one number.
func _test_two() -> void:
	var files := {OwnPlayer.FILE: _record(7, {"saved": "2026-12-20T10:00:00"}), _file(ME): _record(5, {"id": 2, "saved": "2026-12-10T10:00:00"})}
	var land := {"claims": [{"id": 1, "center": [0, 0, 0], "by": 0}, {"id": 2, "center": [9, 0, 9], "by": 2}, {"id": 3, "center": [30, 0, 9], "by": 3}]}
	var meta := _world(files, {"next_player": 4, "territory": land})
	var two := OwnPlayer.look(DIR, [ME, OLD])
	_check(two.ask and _branches(two.single) == 7 and _branches(two.server) == 5 and two.file == _file(ME)
		and two.played.single - two.played.server == 10 * 86400, "a world with two characters of a player asks who goes on: %s" % [two.played])
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.ask and own.id == 2 and own.key == "" and _branches(own.record) == 7 and not own.record.has("key")
		and meta.territory.claims.map(func(c: Dictionary) -> int: return int(c.by)) == [2, 2, 3],
		"till then the world's own goes on under the number the others know, all its land theirs: %s %s" % [own.id, meta.territory])
	_check(_files() == [_file(ME).get_file(), "local.json"], "nothing in the folder changes: %s" % [_files()])
	var store := ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(not store.is_own(ME) and _branches(store.read_player(ME)) == 5 and store.next_player() == 4,
		"a server goes on with the one it kept")
	# The key not made yet: it cannot be this device's; the two of the keys of before are asked about all the same.
	var no_key := OwnPlayer.look(DIR, ["", ME])
	_check(no_key.ask and OwnPlayer.look(DIR, [""]).ask == false, "with no key made yet the keys of before tell")


func _test_two_choose() -> void:
	var maps := {"markers": {"list": [[1, 2, 3]]}, "trail": {"spots": [4]}}
	for which: String in ["single", "server"]:
		var files := {OwnPlayer.FILE: _record(7, maps), _file(ME): _record(5, {"id": 2})}
		var meta := _world(files, {"next_player": 4, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0}]})
		_check(not OwnPlayer.choose(DIR, ["", ME], which) and not OwnPlayer.choose(DIR, [ME], "nobody") and _files().size() == 2,
			"with no key to know them by, or no such one, nothing is chosen")
		_check(OwnPlayer.choose(DIR, [ME, OLD], which) and _files() == ["aside_1.json", "local.json"], "%s goes on, the other is kept: %s" % [which, _files()])
		var aside := WorldStore.read_json_at(DIR + "/" + OwnPlayer.file_of("aside_1"))
		var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
		_check(not own.ask and own.id == 2 and own.key == ME and _branches(own.record) == (7 if which == "single" else 5)
			and _branches(aside) == (5 if which == "single" else 7) and meta.placed[0].by == 2,
			"they go on under the number the others know, what both set down is theirs: %s" % [own.id])
		_check(own.record.markers == JSON.parse_string(JSON.stringify(maps.markers)) and own.record.has("trail"), "with the marks on this world's map")
		_check(not OwnPlayer.look(DIR, [ME, OLD]).ask and not OwnPlayer.choose(DIR, [ME, OLD], which), "asked once")
	# A second one put aside later takes the next name.
	_world({OwnPlayer.FILE: _record(1), OwnPlayer.file_of("aside_1"): _record(2), _file(OLD): _record(3, {"id": 2})}, {})
	_check(OwnPlayer.choose(DIR, [ME, OLD], "server") and _files() == ["aside_1.json", "aside_2.json", "local.json"], "one put aside before stays: %s" % [_files()])


## The folder came from another device (copied, or this one's key was lost): whoever plays it alone goes on with its
## character, and is known by their own key from then on.
func _test_other_key() -> void:
	var meta := _world({OwnPlayer.FILE: _record(7, {"id": 3, "key": FRIEND, "was": [6.0]})}, {"own": 3, "next_player": 4,
		"placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 6}, {"item": "tools:chest", "cell": [5, 2, 3], "by": 0}]})
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 3 and own.key == ME and not own.ask and own.record.key == ME and _branches(own.record) == 7,
		"a folder of another device goes on as it was: %s" % [own.id])
	_check(meta.placed[0].by == 3 and meta.placed[1].by == 0, "what they set down under another number is theirs, number 0's is nobody's by now: %s" % [meta.placed])


## The world's own character is another's, and this player has one there too, as a guest: asked whose goes on; the
## other's stays theirs, to come back to by their key.
func _test_other_character() -> void:
	var files := {OwnPlayer.FILE: _record(7, {"id": 1, "key": FRIEND, "markers": {"list": []}}), _file(ME): _record(5, {"id": 2})}
	var world := {"own": 1, "next_player": 3, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 1}, {"item": "tools:chest", "cell": [5, 2, 3], "by": 2}],
		"teams": {"teams": [{"id": 1, "name": "T", "lead": 2, "members": [2, 1]}], "names": {"1": "Friend", "2": "Me"}, "next": 2}}
	var by := func(meta: Dictionary) -> Array: return meta.placed.map(func(e: Dictionary) -> int: return int(e.by))
	var meta := _world(files, world)
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.ask and own.id == 1 and own.key == FRIEND and by.call(meta) == [1, 2], "two players' characters are two: %s" % [own.id])
	var store := ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(store.is_own(FRIEND) and not store.is_own(ME) and _branches(store.read_player(FRIEND)) == 7 and _branches(store.read_player(ME)) == 5,
		"a server lets each in as their own")
	_check(OwnPlayer.choose(DIR, [ME, OLD], "server") and _files() == [_file(FRIEND).get_file(), "local.json"], "one's own goes on: %s" % [_files()])
	meta = _world_again()
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 2 and own.key == ME and not own.ask and _branches(own.record) == 5 and own.record.has("markers") and by.call(meta) == [1, 2]
		and meta.own == 2, "the other's character is a player's like any, with what they set down: %s %s" % [own.id, by.call(meta)])
	store = ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(int(store.read_player(FRIEND).id) == 1 and _branches(store.read_player(FRIEND)) == 7, "who comes back to it by their key")
	# A server that did not know the world's own for theirs has another one of them already: neither is written over.
	_world(files.merged({_file(FRIEND): _record(1, {"id": 6})}), world)
	_check(OwnPlayer.choose(DIR, [ME, OLD], "server") and _files() == [_file(FRIEND).get_file(), "aside_1.json", "local.json"]
		and _branches(WorldStore.read_json_at(DIR + "/" + _file(FRIEND))) == 1 and _branches(WorldStore.read_json_at(DIR + "/" + OwnPlayer.file_of("aside_1"))) == 7,
		"the other's stays beside the one a server has of them: %s" % [_files()])
	# The other's character taken instead: this player goes on as them, their own put aside.
	meta = _world(files, world)
	_check(OwnPlayer.choose(DIR, [ME, OLD], "single") and _files() == ["aside_1.json", "local.json"], "or the other's: %s" % [_files()])
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 1 and own.key == ME and _branches(own.record) == 7 and by.call(meta) == [1, 1], "with what this player set down as well: %s" % [by.call(meta)])
	_check(meta.teams.teams[0].members == [1] and meta.teams.teams[0].lead == 1, "one player is in a team once: %s" % [meta.teams.teams])


## world.json as it lies in the folder.
func _world_again() -> Dictionary:
	return WorldStore.read_world(DIR).meta


## A game before this played the world since: it wrote a record with no marks and number 0 for what was done, and kept
## what world.json says.
func _test_older_game() -> void:
	var meta := _world({OwnPlayer.FILE: _record(7)}, {"own": 3, "next_player": 4, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0},
		{"item": "tools:chest", "cell": [5, 2, 3], "by": 3}, {"item": "tools:chest", "cell": [9, 2, 3]}]})
	var own := OwnPlayer.settle(DIR, [ME], meta)
	_check(own.id == 3 and own.key == ME and meta.placed[0].by == 3 and meta.placed[1].by == 3 and not meta.placed[2].has("by"),
		"the number stays, what was set down since is theirs, nobody's stays nobody's: %s" % [meta.placed])
	meta = _world({OwnPlayer.FILE: _record(7, {"id": 3, "key": ME})}, {"next_player": 4, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0}]})
	own = OwnPlayer.settle(DIR, [ME], meta)
	_check(own.id == 3 and meta.placed[0].by == 3 and meta.own == 3, "the same where the record alone says it: %s" % [meta])
	# It was a server's there too, which took them for a new player: what they did under each number is theirs.
	var files := {OwnPlayer.FILE: _record(7), _file(ME): _record(5, {"id": 4})}
	var world := {"own": 3, "next_player": 5, "placed": [0, 3, 4, 2].map(func(n: int) -> Dictionary: return {"item": "tools:chest", "cell": [n, 2, 3], "by": n})}
	var by := func(m: Dictionary) -> Array: return m.placed.map(func(e: Dictionary) -> int: return int(e.by))
	meta = _world(files, world)
	own = OwnPlayer.settle(DIR, [ME], meta)
	_check(own.ask and own.id == 4 and by.call(meta) == [4, 4, 4, 2], "before they are asked: %s %s" % [own.id, by.call(meta)])
	for which: String in ["single", "server"]:
		meta = _world(files, world)
		var done := OwnPlayer.choose(DIR, [ME], which)
		own = OwnPlayer.settle(DIR, [ME], meta)
		_check(done and not own.ask and own.id == 4 and by.call(meta) == [4, 4, 4, 2], "and whichever goes on, %s: %s %s" % [which, own.id, by.call(meta)])


## A server from the terminal knows no owner but by what the folder says.
func _test_no_owner() -> void:
	var meta := _world({OwnPlayer.FILE: _record(7, {"id": 3, "key": ME})}, {"own": 3, "next_player": 4})
	var own := OwnPlayer.settle(DIR, [], meta)
	_check(own.id == 3 and own.key == ME and not own.ask, "a server from the terminal reads whose world it is: %s" % [own.id])
	var store := ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(store.is_own(ME) and store.has_player(ME) and _branches(store.read_player(ME)) == 7 and not store.is_own(FRIEND) and not store.is_own("")
		and store.player_names() == ["local"], "and lets in whoever holds the key as the world's own character")
	meta = _world({OwnPlayer.FILE: _record(7)}, {"next_player": 4, "placed": [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0}]})
	own = OwnPlayer.settle(DIR, [], meta)
	_check(own.id == 0 and own.key == "" and not own.record.has("id") and not meta.has("own") and meta.placed[0].by == 0,
		"with nothing said there it is nobody's yet, and nothing changes: %s" % [own])
	store = ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(not store.is_own("") and not store.is_own(ME) and store.next_player() == 4, "nobody goes in as its character")
	var bad := OwnPlayer.settle(DIR, [], {})
	_check(bad.id == 0 and bad.key == "" and OwnPlayer.is_new(_without(bad.record, "inventory")), "nor in a new world")


func _without(d: Dictionary, k: String) -> Dictionary:
	var out := d.duplicate()
	out.erase(k)
	return out


## Files that cannot be read, or say what cannot be.
func _test_unread() -> void:
	var meta := _world({OwnPlayer.FILE: _record(7, {"format": WorldStore.FORMAT + 5}), _file(ME): _record(5, {"id": "x"})}, {"own": "?", "next_player": [1]})
	var own := OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(not own.ask and own.id == 1 and OwnPlayer.is_new(own.record), "a record of a newer game and one of no number are not read: %s" % [own])
	meta = _world({OwnPlayer.FILE: _record(7, {"id": -4, "was": "all", "key": 5})}, {"territory": {"claims": 7, "played": []}, "placed": {}, "tame": [3],
		"vessels": "raft", "sea_post": null, "sky_post": {}, "teams": []})
	own = OwnPlayer.settle(DIR, [ME, OLD], meta)
	_check(own.id == 1 and own.key == ME and _branches(own.record) == 7, "a folder written by hand opens: %s" % [own.id])


## The number of the next player new to a world is past every number it knows (WA-020).
func _test_number() -> void:
	_check(OwnPlayer.free_number(DIR + "/nowhere", {}) == 1, "the first player of a world is 1")
	var meta := _world({_file(FRIEND): _record(1, {"id": 6}), OwnPlayer.FILE: _record(1, {"id": 2, "was": [8, 1]})})
	_check(OwnPlayer.free_number(DIR, meta) == 9, "past every record's: %d" % OwnPlayer.free_number(DIR, meta))
	_check(OwnPlayer.free_number(DIR, {"next_player": 30}) == 30 and OwnPlayer.free_number(DIR, {"own": 31}) == 32
		and OwnPlayer.free_number(DIR, {"teams": {"names": {"40": "Ann"}}}) == 41
		and OwnPlayer.free_number(DIR, {"territory": {"claims": [{"by": 50.0}], "played": {"51": 2.0}}}) == 52, "and past those the world's parts name")


## Everything of a world that keeps a player's number.
func _test_renumber() -> void:
	var raft := {"id": 1, "item": "tools:raft", "at": [1, 2, 3], "by": 0, "items": {"slots": [["tools:note", 1, 0, null, 0, Notes.make("tools:note", 0, "", "hold")]]}}
	var meta := {"territory": {"claims": [{"id": 1, "center": [0, 0, 0], "by": 0, "name": ""}, {"id": 2, "center": [9, 0, 9], "by": 2, "name": "Bob"},
			{"id": 3, "center": [20, 0, 9]}],
			"played": {"0": 4.5, "2": 1.0, "5": 2.0}, "skilled": {"0": 9, "5": 3}, "rights": {"0": [255, 1], "5": [255, 3]}, "colors": {"0": 4}},
		"chips_owed": {"0": 30, "2": 7, "5": 12},
		"placed": [{"item": "tools:chest", "by": 0.0, "items": {"slots": [null, ["tools:note", 1, 0, null, 0, Notes.make("tools:note", 0, "", "in it")]]}},
			{"item": "tools:chest", "by": 2}, {"item": "tools:campfire"},
			{"item": "tools:bookcase", "by": 0, "books": ["plants:dye_red", Books.make("tools:book", "", 0, "", "Mine", "words", "")]},
			{"item": "tools:kiln", "by": 2, "items": _kiln([0.0, 2.0])},
			{"item": "tools:game_table", "by": 2, "parties": [{"game": "chess", "who": [0.0, 2.0]}]},
			{"item": "tools:card_table", "by": 2, "parties": [{"game": "durak", "who": [2.0, 0.0], "fool": 0.0}, {"game": "durak", "who": [2.0, 3.0], "fool": 2}]}],
		"tame": [{"kind": "wolf", "owner": 0}, {"kind": "wolf", "owner": 2}, {"kind": "wolf"}, {"kind": "horse", "owner": 2, "bags": ["tools:saddlebags", 1, 0,
			{"slots": [["tools:note", 1, 0, null, 0, Notes.make("tools:note", 0, "", "packed")], null]}]}],
		"place_names": [["top", 1, 2, 3, "Old Oak", 0, "Ann", 1.5], ["lake", 4, 5, 6, "Deep", 2, "Bob", 1.5], "broken"],
		"vessels": [raft, {"id": 2, "item": "tools:raft", "by": -1}],
		"sea_post": [{"at": 1.0, "by": 0, "item": "tools:note", "text": Notes.make("tools:note", 0, "", "far")}, {"at": 2.0, "by": 2}],
		"sky_post": [{"due": 1.0, "by": 0, "item": "tools:sky_lantern_fallen", "text": SeaPost.seal({"slots": [["tools:note", 1, 0, null, 0, Notes.make("tools:note", 0, "", "high")]]})}],
		"thanks": {"given": [{"from": 2, "to": 0}, {"from": 0, "to": 2}], "counts": {"0": 3, "5": 1}},
		"teams": {"teams": [{"id": 1, "lead": 5, "members": [5, 2]}]}}
	OwnPlayer.renumber(meta, [0], 5)
	var land: Dictionary = meta.territory
	_check(land.claims.map(func(c: Dictionary) -> int: return int(c.by)) == [5, 2, 5], "the land is theirs, one of no number too: %s" % [land.claims])
	_check(land.played == {"2": 1.0, "5": 6.5} and land.skilled == {"5": 9} and land.rights == {"5": [255, 3]} and land.colors == {"5": 4},
		"the days add up, the skills are the higher, what they had set for their land stays, else what was set alone: %s" % [land])
	_check(meta.placed[0].by == 5 and meta.placed[1].by == 2 and not meta.placed[2].has("by"), "the things set down")
	_check(Notes.read(meta.tame[3].bags[3].slots[0][5]).by == 5 and meta.tame[3].owner == 2, "what they wrote in an animal's bags: %s" % [meta.tame[3]])
	_check(meta.place_names[0][5] == 5 and meta.place_names[1][5] == 2, "the names they gave to the land: %s" % [meta.place_names])
	var note: Array = meta.placed[0].items.slots[1]
	_check(Notes.read(note[5]).by == 5 and Notes.read(note[5]).body == "in it" and Books.read(meta.placed[3].books[1]).by == 5
		and meta.placed[3].books[0] == "plants:dye_red", "what they wrote, in a chest and a bookcase")
	_check(Array(meta.placed[5].parties[0].who).map(func(n: Variant) -> int: return int(n)) == [5, 2], "the seats at a board: %s" % [meta.placed[5]])
	_check(int(meta.chips_owed["5"]) == 42 and int(meta.chips_owed["2"]) == 7 and not meta.chips_owed.has("0"), "the branches due from a table of cards: %s" % [meta.chips_owed])
	_check(int(meta.placed[6].parties[0].who[1]) == 5 and int(meta.placed[6].parties[0].fool) == 5 and int(meta.placed[6].parties[1].fool) == 2, "and at the cards, the fool of the last party too: %s" % [meta.placed[6]])
	var kiln := Inventory.new(4)
	kiln.from_dict(meta.placed[4].items)
	_check(kiln.works.values().map(func(w: Dictionary) -> int: return w.get("by", -1)) == [5, 2, -1] and kiln.finished == [[5, "materials:brick", 3], [2, "materials:brick", 1]],
		"what they laid into a station, and the points for what is done there: %s, %s" % [kiln.works, kiln.finished])
	_check(meta.tame.map(func(a: Dictionary) -> int: return a.owner) == [5, 2, 5, 2], "the animals tamed: %s" % [meta.tame])
	_check(meta.vessels[0].by == 5 and meta.vessels[1].by == -1 and Notes.read(meta.vessels[0].items.slots[0][5]).by == 5, "the boats, with what is in them")
	_check(meta.sea_post[0].by == 5 and Notes.read(meta.sea_post[0].text).by == 5 and meta.sea_post[1].by == 2, "the bottles at sea")
	_check(meta.sky_post[0].by == 5 and Notes.read(SeaPost.unseal(meta.sky_post[0].text).note[1]).by == 5, "the lanterns in the sky")
	_check(meta.thanks.given[0].to == 5 and meta.thanks.given[1].from == 5 and int(meta.thanks.counts["5"]) == 4, "the thanks: %s" % [meta.thanks])
	_check(meta.teams.teams[0].members == [5, 2] and meta.teams.teams[0].lead == 5, "the teams as they were")
	# The world a session reads from it has it so.
	var before := JSON.stringify(meta)
	OwnPlayer.renumber(meta, [0], 5)
	_check(JSON.stringify(meta) == before, "done again nothing changes")


## What a kiln holds as a save has it (Inventory.to_dict): works of players `by`, one of a save of before with its days
## alone, and the points for others done, owed to the same.
func _kiln(by: Array) -> Dictionary:
	var out := {"slots": [], "works": [], "finished": []}
	for k in by.size():
		out.slots.append(["resources:clay", 4])
		out.works.append([k, 1.5, "materials:brick", 2, [["materials:brick", 1, 1.0]], [], 0, 0, "", by[k]])
		out.finished.append([by[k], "materials:brick", 3 - 2 * k])
	out.slots.append(["materials:brick", 2])
	out.works.append([by.size(), 2.0])
	return out


## Notes, books and bottles signed anew: the number alone changes, whatever else the text holds.
func _test_texts() -> void:
	var note := Notes.make("tools:note", 0, "Ann", "line one\nline two")
	var signed := OwnPlayer.signed_anew("tools:note", note, [0, 3], 7)
	_check(Notes.read(signed) == Notes.read(note).merged({"by": 7}, true), "a note: %s" % [Notes.read(signed)])
	_check(OwnPlayer.signed_anew("tools:note", Notes.make("tools:note", 4, "Bob", "x"), [0, 3], 7) == Notes.make("tools:note", 4, "Bob", "x"), "another's stays theirs")
	var parts := [{"by": 3, "author": "Ann", "text": "first"}, {"by": 4, "author": "Bob", "text": "second"}, {"by": 0, "author": "", "text": "third"}]
	var book := Books.make_parts("tools:book", "", 3, "Ann", "Title", parts, "")
	var again := Books.read(OwnPlayer.signed_anew("tools:book", book, [0, 3], 7))
	_check(again.by == 7 and Books.parts_of(again).map(func(p: Dictionary) -> int: return p.by) == [7, 4, 7]
		and Books.text_of(again) == Books.text_of(Books.read(book)) and again.title == "Title", "a book and its parts: %s" % [again])
	var bottle := SeaPost.seal({"slots": [["tools:note", 1, 0, null, 0, note], ["resources:flint", 1]]})
	var sealed := OwnPlayer.signed_anew("resources:sealed_bottle", bottle, [0], 7)
	_check(Notes.read(SeaPost.unseal(sealed).note[1]).by == 7 and SeaPost.unseal(sealed).thing == SeaPost.unseal(bottle).thing
		and SeaPost.unseal(bottle).thing[0] == "resources:flint", "the note in a sealed bottle, the gift with it as it was: %s" % sealed.c_escape())
	for odd: Array in [["tools:note", ""], ["tools:note", "0"], ["tools:note", "zero\u001eAnn\u001ex"], ["tools:book", "0"], ["no:such", note], ["resources:branch", "0"]]:
		_check(OwnPlayer.signed_anew(odd[0], odd[1], [0], 7) == odd[1], "what does not read as signed stays as it is: %s" % [odd])


## Everyone in a world and their records, as Server.accounts keeps them (ServerStore.save).
class _Server:
	var accounts := {}
	var next_id := 9

	func keeps(_a) -> bool:
		return true


class _Account:
	var key := ""
	var id := 0
	var name := ""
	var bot := false
	var link


## A server's save of the world's own character: in the file single player reads, whose it is said in it, with what the
## game alone keeps of its player; the others' as before.
func _test_server_record() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.of({}), Placed.new())
	var hands := {"active": 1}
	var meta := _world({OwnPlayer.FILE: _record(7, {"id": 3, "key": ME, "hands": {"active": 0}, "build": {"form": 2}})}, {"own": 3, "next_player": 4})
	var own := OwnPlayer.settle(DIR, [ME], meta)
	var store := ServerStore.new(WorldStore.new(DIR), s, {"seed": 5, "settings": {}, "mods": ["core"]}, meta, own)
	var server := _Server.new()
	for e: Array in [[ME, 3, "Ann"], [FRIEND, 4, "Bob"]]:
		var a := _Account.new()
		a.key = e[0]
		a.id = e[1]
		a.name = e[2]
		a.link = PlayerLink.new(s)
		a.link.who.id = e[1]
		var record := store.read_player(a.key)
		if not record.is_empty():
			ServerStore.restore(a.link, record)
		a.link.who.inventory.add("resources:branch", 1)
		server.accounts[a.key] = a
	_check(store.save(server, true) and _files() == [_file(FRIEND).get_file(), "local.json"], "a server saves them where single player reads them: %s" % [_files()])
	var saved := WorldStore.read_json_at(DIR + "/" + OwnPlayer.FILE)
	_check(_branches(saved) == 8 and int(saved.id) == 3 and saved.key == ME and saved.name == "Ann" and saved.build == {"form": 2.0} and int(_world_again().own) == 3,
		"with whose it is and what the game kept of them: %s" % [saved.keys()])
	_check(not WorldStore.read_json_at(DIR + "/" + _file(FRIEND)).has("key"), "nobody else's says so")
	store.own_parts = func() -> Dictionary: return {"hands": hands}
	_check(store.save(server) and WorldStore.read_json_at(DIR + "/" + OwnPlayer.FILE).hands == {"active": 1.0} and own.record.build == {"form": 2.0},
		"the game the server was made in tells its parts as they are now")
	hands.active = 2
	store.take_own_parts()
	store.own_parts = Callable()
	store.leave(server.accounts[ME])
	server.accounts.erase(ME)
	_check(_branches(store.read_player(ME)) == 8 and store.read_player(ME).hands == {"active": 2.0}, "and as they were when it went; left, they come back so before the next save")
	for a in server.accounts.values() + [store]:
		if a is _Account:
			a.link.leave()
	s.close()


## Before the one whose world it is has come in: the first save writes what opening it settled, record and world alike, and
## their number is nobody else's, in a new world too, which has nothing saved to tell it.
func _test_server_first_save() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.of({}), Placed.new())
	var info := {"seed": 5, "settings": {}, "mods": ["core"]}
	var meta := _world({OwnPlayer.FILE: _record(7), _file(OLD): _record(1, {"id": 6, "name": "Ann"})}, {"next_player": 7})
	var store := ServerStore.new(WorldStore.new(DIR), s, info, meta, OwnPlayer.settle(DIR, [ME], meta))
	_check(store.next_player() == 8 and store.save(_Server.new(), true), "a server saves its world with nobody in it")
	var saved := WorldStore.read_json_at(DIR + "/" + OwnPlayer.FILE)
	_check(int(saved.id) == 7 and saved.key == ME and _branches(saved) == 7 and int(_world_again().own) == 7,
		"the world's own character is marked by then: %s of %s" % [saved.id, _world_again().own])
	_world({})
	store = ServerStore.new(WorldStore.new(DIR), s, info, {}, OwnPlayer.settle(DIR, [ME], {}))
	_check(store.next_player() == 2 and not store.has_player(ME), "a guest who comes into a new world before its owner is the second")
	s.close()


## The land of a team is open to one of it who goes on alone, as on the server: to the rules and to the windows.
func _test_team_land() -> void:
	var w := _flat()
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	var told := []
	s.teams.changed.connect(func(ids: Array) -> void: told.append(ids))
	var meta := {"teams": {"teams": [{"id": 1, "name": "T", "lead": 1, "members": [1, 2]}], "names": {"1": "Ann", "2": "Bob", "3": "Eve"}, "next": 2},
		"territory": {"claims": [{"id": 1, "center": [10, 5, 10], "by": 2, "name": "Bob"}, {"id": 2, "center": [30, 5, 30], "by": 3, "name": "Eve"}],
			"squares": [[5, 5, 1], [15, 15, 2]], "next": 3}, "placed": []}
	s.from_saved(meta, Vector3.ZERO, false, 1)
	_check(s.territory.allowed(s.territory.claims[1], 1, "build") and not s.territory.allowed(s.territory.claims[2], 1, "build"),
		"a teammate's land is open, a stranger's is not")
	_check(told.size() == 1 and told[0].has(1), "one told before the save was read hears of their team: %s" % [told])
	var land := Land.new()
	var game := _Game.new()
	game.team.view = {"members": [[1, "Ann"], [2, "Bob"]]}
	land.game = game
	land.take_claims(s.territory.claims_view())
	land.take_squares(s.territory.squares_view(), true)
	game.placed = s.placed
	_check(land.may_build_on(Vector3i(10, 5, 10)) and not land.may_build_on(Vector3i(30, 5, 30)), "the windows of a sign and a book say so too")
	s.territory.set_rights(2, 1, 1)
	land.take_claims(s.territory.claims_view())
	_check(not land.may_build_on(Vector3i(10, 5, 10)) and land.allowed(land.copy.claims[1], "walk"), "unless their owner shut it to the team")
	var team := preload("res://src/client/game/team.gd").new()
	team.view = {"members": [[1, "Ann"], [2, "Bob"]]}
	_check(team.has_team() and team.members().size() == 2, "on a server one is in a team")
	team.game = _Alone.new()
	_check(not team.has_team() and team.members().size() == 2, "alone there is nobody to call, the team's land stays")
	s.close()


## The animals the maker of a world tamed (the demo world's) are the player's whose world it is.
func _test_made_animals() -> void:
	var w := _flat()
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	s.gen = _Maker.new()
	s.from_saved({}, Vector3.INF, false, 5)
	s.wildlife.start(1)
	_check(s.wildlife.tamed_list().map(func(a: Dictionary) -> int: return a.owner) == [5], "a new world's tame animals are its player's: %s" % [s.wildlife.tamed_list()])
	s.gen = null
	s.close()


## The maker of a world with a tame animal.
class _Maker:
	func plan_animals() -> Array:
		return [{"kind": AiRules.SPECIES.keys().filter(func(k: String) -> bool: return k != AiRules.HUMAN)[0], "at": [4.0, 5.0, 4.0]}]


class _Game:
	var link := _Link.new()
	var team := _Team.new()
	var placed = null


class _Team:
	var view := {}

	func members() -> Array:
		return view.get("members", [])


class _Link:
	func my_id(_none := -1) -> int:
		return 1


## Main in single player: no server welcomed it.
class _Alone:
	var link := _NoServer.new()


class _NoServer:
	func welcomed() -> bool:
		return false


## A base moved to another world (Moving): what the player carries does not say whose the old world was.
func _test_moving() -> void:
	var out := Moving.carried(_record(7, {"id": 3, "key": ME, "was": [1], "name": "Ann", "saved": "2026-12-01T10:00:00"}))
	_check(_branches(out) == 7 and OwnPlayer.MARKS.all(func(k: String) -> bool: return not out.has(k)) and not out.has("position")
		and not out.has("name") and not out.has("saved"), "a player moving house brings the character alone: %s" % [out.keys()])


## A world given away: its own character goes among its players, under the key its owner is found by, and the world is
## nobody's till somebody plays it. What is written in the folder stays as it is.
func _test_handed() -> void:
	# As single player of before the numbers saved it: what was set down by nobody is theirs.
	var chests := {"placed": [{"item": "core:chest", "by": 0}, {"item": "core:chest", "by": 2}], "next_player": 3}
	var meta := _world({OwnPlayer.FILE: _record(7, {"markers": {"list": []}, "trail": []}), _file(FRIEND): _record(5, {"id": 2})}, chests)
	var out := OwnPlayer.handed(DIR, [ME, OLD], meta)
	_check(out.file == _file(ME) and _branches(out.record) == 7 and int(out.record.id) == 3 and ["key", "markers", "trail"].all(func(k: String) -> bool: return not out.record.has(k)),
		"the world's own goes under its owner's key, with a number and without its map: %s, %s" % [out.file, out.record.keys()])
	_check(meta.own == 0 and _by(meta) == [3, 2], "what was theirs by no number is by that one: %s" % [_by(meta)])
	_check(_files() == [_file(FRIEND).get_file(), "local.json"] and not WorldStore.read_json_at(DIR + "/" + OwnPlayer.FILE).has("id"), "nothing is written: %s" % [_files()])
	# Whoever plays it next has nothing of nobody's: the 0 of a world given away is nobody's.
	var given := _world({_file(ME): out.record, _file(FRIEND): _record(5, {"id": 2})}, {"placed": [{"item": "core:chest", "by": 0}, {"item": "core:chest", "by": 3}],
		"own": 0, "next_player": 4})
	var theirs := OwnPlayer.settle(DIR, [FRIEND], given)
	_check(theirs.id == 2 and _branches(theirs.record) == 5 and _by(given) == [0, 3] and given.own == 2, "a friend goes on as who they were: %s, %s" % [theirs.id, _by(given)])
	# Given on by the one it was given to, before they played it: there is nobody of its own.
	given = _world({_file(ME): out.record}, {"placed": [{"item": "core:chest", "by": 0}], "own": 0, "next_player": 4})
	var none := OwnPlayer.handed(DIR, ["h:44444444444444444444444444444444dddd"], given)
	_check(none.record.is_empty() and none.file == "" and given.own == 0 and _by(given) == [0], "a world with nobody of its own has none to give: %s" % [none.file])
	# A folder of another player's, copied here: its own is theirs still, not the giver's.
	meta = _world({OwnPlayer.FILE: _record(4, {"id": 1, "key": FRIEND})}, {"own": 1, "next_player": 2})
	out = OwnPlayer.handed(DIR, [ME], meta)
	_check(out.file == _file(FRIEND) and int(out.record.id) == 1, "the one of another's folder goes under that one's key: %s" % out.file)


## Whose each thing set down of the world `meta` is.
func _by(meta: Dictionary) -> Array:
	return meta.placed.map(func(e: Dictionary) -> int: return int(e.by))


## Two characters of one device in one world (decision 454): each has a record, a number and a map of its own, and what it set
## down stays its own whichever plays.
func _test_change_places() -> void:
	var by := func(meta: Dictionary) -> Array: return meta.placed.map(func(e: Dictionary) -> int: return int(e.by))
	var placed := [{"item": "tools:chest", "cell": [1, 2, 3], "by": 1}, {"item": "tools:chest", "cell": [5, 2, 3], "by": 0}]
	var meta := _world({OwnPlayer.FILE: _record(7, {"id": 1, "key": ME, "saved": "2027-01-01T10:00:00"})}, {"own": 1, "next_player": 3, "placed": placed})
	var others := [[FRIEND], [ME, OLD, ""]]
	var found := OwnPlayer.look(DIR, [SECOND, SECOND_WAS], others)
	_check(found.other == ME and not found.ask and found.server.is_empty(), "the world is another character's of the device: %s" % [found.other])
	_check(OwnPlayer.look(DIR, [SECOND, SECOND_WAS]).other == "" and OwnPlayer.look(DIR, [OLD, ME], [[SECOND]]).other == "", "nobody else's, and not one's own")
	var own := OwnPlayer.settle(DIR, [SECOND, SECOND_WAS], meta, others)
	_check(own.id == 3 and own.key == SECOND and not own.ask and OwnPlayer.is_new(own.record) and own.record == {"id": 3, "key": SECOND},
		"the one who was never here begins anew under a number of their own: %s" % [own])
	_check(by.call(meta) == [1, 0] and int(_world_again().own) == 3 and by.call(_world_again()) == [1, 0], "what the other set down stays theirs, nobody's nobody's")
	var aside := WorldStore.read_json_at(DIR + "/" + _file(ME))
	_check(_files() == [_file(ME).get_file(), "local.json"] and _branches(aside) == 7 and int(aside.id) == 1 and not aside.has("key"),
		"the other waits where a server keeps its players: %s" % [_files()])
	var store := ServerStore.new(WorldStore.new(DIR), null, {}, meta, own)
	_check(store.is_own(SECOND) and not store.is_own(ME) and _branches(store.read_player(ME)) == 7 and store.next_player() == 4, "and comes in there as one")
	# The game closed before anything was saved: the next opening finds the same.
	meta = _world_again()
	own = OwnPlayer.settle(DIR, [SECOND], meta, others)
	_check(own.id == 3 and OwnPlayer.is_new(own.record) and by.call(meta) == [1, 0], "opened again before a save it is the same: %s" % [own.id])
	# The second one played; the first comes back, its code changed meanwhile.
	WorldStore.write_json_at(DIR + "/" + OwnPlayer.FILE, _record(2, {"id": 3, "key": SECOND_WAS}))
	meta = _world_again()
	meta.placed.append({"item": "tools:chest", "cell": [9, 2, 3], "by": 3})
	own = OwnPlayer.settle(DIR, [FRIEND, ME, OLD], meta, [[SECOND, SECOND_WAS]])
	_check(own.id == 1 and own.key == FRIEND and _branches(own.record) == 7 and by.call(meta) == [1, 0, 3] and int(meta.own) == 1,
		"each goes on as they were: %s %s" % [own.id, by.call(meta)])
	_check(_files() == [_file(SECOND).get_file(), "local.json"] and _branches(WorldStore.read_json_at(DIR + "/" + _file(SECOND))) == 2,
		"the other one by the key of now: %s" % [_files()])
	# No key yet, and a folder that came from elsewhere: as before.
	_check(OwnPlayer.look(DIR, [""], [[FRIEND]]).other == "", "with no key made yet nobody makes room")
	meta = _world({OwnPlayer.FILE: _record(7, {"id": 3, "key": FRIEND})}, {"own": 3, "next_player": 4})
	own = OwnPlayer.settle(DIR, [SECOND], meta, [[ME, ""]])
	_check(own.id == 3 and _branches(own.record) == 7 and own.record.key == SECOND, "one of nobody here is taken over")


## What goes along into a new world is known there, and the one who knows it is new there all the same.
func _test_learned() -> void:
	var record := _record(7, {"id": 1, "key": ME, "skills": {"wood": [3, 40]}, "album": {"cards": {"a": [1]}}, "knowledge": {"seen": ["resources:branch"],
		"known": ["tools:axe"], "creatures": {"animals:wolf": ["seen"]}, "places": [["cave", 1, 2]], "lands": [], "events": ["start"]}})
	var learned := OwnPlayer.learned(record)
	_check(learned == {"skills": {"wood": [3, 40]}, "knowledge": {"seen": ["resources:branch"], "known": ["tools:axe"]}} and OwnPlayer.is_new(learned)
		and OwnPlayer.learned({}) == {}, "the skills, the things and the recipes, nothing of the world: %s" % [learned])


## A world of before there were keys is of the device's own character; one that a server kept of them too, not asked about yet,
## is not lost.
func _test_change_places_old() -> void:
	var placed := [{"item": "tools:chest", "cell": [1, 2, 3], "by": 0}, {"item": "tools:chest", "cell": [5, 2, 3], "by": 2}]
	var by := func(meta: Dictionary) -> Array: return meta.placed.map(func(e: Dictionary) -> int: return int(e.by))
	for asked: bool in [false, true]:
		var files := {OwnPlayer.FILE: _record(7)}
		if asked:
			files[_file(ME)] = _record(5, {"id": 2})
		var meta := _world(files, {"next_player": 3, "placed": placed})
		var own := OwnPlayer.settle(DIR, [SECOND], meta, [[ME, ""]])
		var first := 3
		_check(own.id == 4 and OwnPlayer.is_new(own.record) and by.call(meta) == [first, 2], "number 0's is theirs who played it: %s %s" % [own.id, by.call(meta)])
		_check(_files() == ([_file(ME).get_file(), "aside_1.json", "local.json"] if asked else [_file(ME).get_file(), "local.json"])
			and _branches(WorldStore.read_json_at(DIR + "/" + _file(ME))) == 7, "both of theirs are kept: %s" % [_files()])
		meta = _world_again()
		own = OwnPlayer.settle(DIR, [ME], meta, [[SECOND]])
		_check(own.id == first and not own.ask and _branches(own.record) == 7 and by.call(meta) == ([first, first] if asked else [first, 2]),
			"back, all is theirs: %s %s" % [own.id, by.call(meta)])


## On a running server the world's own character of another one of the host's is not given to the one who plays now.
func _test_host_of_several() -> void:
	var meta := _world({OwnPlayer.FILE: _record(7, {"id": 1, "key": ME})}, {"own": 1, "next_player": 2})
	var store := ServerStore.new(WorldStore.new(DIR), null, {}, meta, OwnPlayer.settle(DIR, [ME], meta))
	var server := preload("res://src/server/server.gd").new(null, ServerMainConfig.new(), {})
	server.store = store
	server.owned_by([SECOND], [ME], [[ME, OLD, ""]])
	_check(store.is_own(ME) and store.own.keys == [SECOND, ME, OLD], "it stays the first one's, both come in past the lists: %s" % [store.own.keys])
	server.owned_by([SECOND], [ME])
	_check(store.is_own(SECOND), "a code changed is the same player's")
	var config := ServerMainConfig.new()
	config.file = DIR + "/server.cfg"
	config.owner.assign([SECOND])
	config.others = [[ME, OLD, ""], [FRIEND]]
	var read := ServerMainConfig.new()
	_check(config.write(config.file), "the settings are written")
	read.read(config.file)
	_check(read.others == config.others and ServerMainConfig.others_in([[], [3], "x", [ME]]) == [[ME]] and ServerMainConfig.others_in(7) == [],
		"a server of its own reads who they are: %s" % [read.others])


## The map of a world is each character's own (MapKeeper.take_turn), and a copy of the world has all of them.
func _test_maps() -> void:
	_world({}, {"own": 1})
	var draw := func(who: Variant, spot: int) -> void:
		DirAccess.make_dir_recursive_absolute(DIR + "/map")
		WorldStore.write_json_at(DIR + "/" + MapKeeper.MARKS, {"of": who, "spot": spot} if who != null else {"spot": spot})
	var spot := func() -> int: return int(WorldStore.read_json_at(DIR + "/" + MapKeeper.MARKS).get("spot", 0))
	draw.call(ME, 1)
	MapKeeper.take_turn(DIR, [ME], [[SECOND, SECOND_WAS]])
	_check(spot.call() == 1, "one's own map stays")
	MapKeeper.take_turn(DIR, [SECOND, SECOND_WAS], [[ME, ""]])
	_check(spot.call() == 0 and not DirAccess.dir_exists_absolute(DIR + "/map"), "another one of the device's has none here yet")
	draw.call(SECOND_WAS, 2)
	MapKeeper.take_turn(DIR, [ME], [[SECOND, SECOND_WAS]])
	_check(spot.call() == 1, "the first one's comes back")
	var names := WorldBackups.paths(DIR, true)
	_check("map/marks.json" in names and "maps/%s/marks.json" % OwnPlayer.name_of(SECOND) in names, "a copy of the world has both: %s" % [names])
	MapKeeper.take_turn(DIR, [FRIEND, SECOND], [[ME, ""]])
	_check(spot.call() == 2, "and the other's, by a code changed since too")
	draw.call(null, 3)
	MapKeeper.take_turn(DIR, [FRIEND], [[ME, ""]])
	_check(spot.call() == 3, "a map that does not say whose it is is the player's")
	MapKeeper.take_turn(DIR, [SECOND], [[FRIEND]], FRIEND)
	_check(spot.call() == 0, "or theirs who was here till now")
