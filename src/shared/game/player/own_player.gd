extends RefCounted
## The character of the one whose world it is (backlog 2ю item 2, decision 245): a world has one, in single player and
## on a server alike, and `players/local.json` is their record for both (SaveGame, ServerStore). Besides what a server
## keeps of every player it says whose it is (MARKS): by which number the world knows them, `id`, and which player they
## are to a server, `key` (Account.key: a hash, no secret), so a server of this folder puts whoever holds that key into
## this character. A folder copied to another device goes on as before: whoever plays it takes the character over.
##
## Before that single player went by number 0 and a server took the host for a new player, so a world may hold two
## characters of one player: local.json and players/<hash>.json. The game asks once which of them goes on (`look`,
## `choose`); the other stays in the folder, players/aside_<n>.json. What either of them claimed, set down, tamed and
## wrote is the player's whichever it is: opening the world gives it all one number (`settle`). Number 0 is nobody's.
##
## A device has several characters (decision 454, PlayerCode), each with a life of its own here. The world's own is that of the
## one who plays: as another of them comes in, the record of the one before goes to the players' of a server, and
## theirs takes its place (`_change_places`), so what either claimed, set down and tamed stays theirs, as two neighbours'.

const Journal := preload("res://src/shared/log/journal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const SaveMigrations := preload("res://src/shared/world/save_migrations.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const Items := preload("res://src/shared/content/items.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const OwnTreasure := preload("res://src/shared/game/placed/own_treasure.gd")

const FILE := WorldStore.PLAYERS + "/local.json"
## What the record says of whose it is, not of the character; `was`: the numbers of the character not chosen, theirs too.
const MARKS := ["id", "key", "was"]
## What a record of before holds of the map of the world (its markers, the way walked), since kept with the map: not the
## character's, so whichever goes on has it till then.
const OF_MAP := ["markers", "trail"]
## Where what a station makes by itself says whose it is (Inventory.to_dict): the place of the player's number in a work
## laid in, and in one done whose maker is still owed the points.
const MAKERS := {"works": 9, "finished": 0}
## The number of the player of a new world.
const FIRST := 1


## What the player of `key` (Account.key) is named by in a world's folder: the first half of the hash in it.
static func name_of(key: String) -> String:
	return key.get_slice(":", 1).left(OldKeys.NAMED)


## The record's file of the player named `name` there.
static func file_of(name: String) -> String:
	return "%s/%s.json" % [WorldStore.PLAYERS, name]


## The characters the world in folder `dir` keeps for the player a server knows by `keys` (that of their code first, "" while
## there is none; then those of before, ServerLink.own_keys): {"single": the world's own, "server": the one a server kept
## for them (the one saved last, of several), {} for none, "file": where that one lies, "ask": whether it is to be asked
## who goes on (not when the world's own is this player's already), "played": {"single", "server": when each was saved, in
## unix seconds}, "other": the key of the character of `others` whose the world's own is, "" for none}. `others`: the keys of each
## other character of the device (ServerLink.other_keys), "" among those of the one whose every world without a word is.
static func look(dir: String, keys: Array, others := []) -> Dictionary:
	var own := _read(dir, FILE)
	var guest := {}
	var file := ""
	for key: String in keys:
		if key == "":
			continue
		var f := file_of(name_of(key))
		var d := _read(dir, f)
		if _number(d.get("id")) != 0 and (file == "" or str(d.get("saved", "")) > str(guest.get("saved", ""))):
			guest = d
			file = f
	var whose := str(own.get("key", ""))
	var other := ""
	if not own.is_empty() and not keys.is_empty() and keys[0] != "" and (whose == "" or not whose in keys):
		for theirs: Array in others:
			if whose in theirs:
				other = theirs[0]
	return {"single": own, "server": guest, "file": file, "other": other,
		"ask": other == "" and not own.is_empty() and not guest.is_empty() and (keys[0] == "" or not whose in keys),
		"played": {"single": _saved(dir, FILE, own), "server": _saved(dir, file, guest)}}


## The player of `keys` goes on in the world of folder `dir` as the character `which` of `look` ("single", "server"),
## the world's own from now on; the other one stays beside it. A world's own of another player (`key`) not chosen is kept
## as a server keeps its players: they come back to it by their key. Whether it is done.
static func choose(dir: String, keys: Array, which: String) -> bool:
	var found := look(dir, keys)
	if not found.ask or keys[0] == "" or not which in ["single", "server"]:
		return false
	var own: Dictionary = found.single
	var other := str(own.get("key", ""))
	var record: Dictionary = found[which].duplicate()
	var id := _number(record.get("id"))
	var theirs := _numbers(own) + _numbers(found.server)
	if other == "":
		# Two of one player go by the number the others met them under, and what the world says of its own is theirs.
		id = _number(found.server.id)
		theirs.append(_number(WorldStore.read_world(dir).meta.get("own")))
	elif which == "server":
		theirs = _numbers(record)
	record.merge({"id": id, "key": keys[0], "was": _others(theirs, id)}, true)
	if which == "single":
		return WorldStore.write_json_at(dir + "/" + FILE, record) and _move(dir, found.file, _aside(dir))
	for part: String in OF_MAP:
		if own.has(part) and not record.has(part):
			record[part] = own[part]
	var to := file_of(name_of(other)) if other != "" else ""
	if to == "" or FileAccess.file_exists(dir + "/" + to):
		to = _aside(dir)
	if not _move(dir, FILE, to) or not WorldStore.write_json_at(dir + "/" + FILE, record):
		return false
	DirAccess.remove_absolute(dir + "/" + found.file)
	return true


## Opens the world's own character: the world of folder `dir`, whose world.json is `meta` ({} for a new one), for the
## player of `keys` (look; [] on a server that knows no owner). {"record": theirs with the MARKS (is_new: the marks
## alone), "id": their number, 0 when nothing tells it, "key": which player of a server they are, "" when not known yet,
## "keys": `keys`, "ask": as `look` says; until it is asked single player goes on with the world's own and a server with the one it
## kept}. What was theirs under another number, 0 before all, is of `id` from now on, in `meta` too, which says it
## (`own`, as every save writes it: single player of a game before this keeps that, but no marks in the record). The
## content laid out is that of the world: it tells the notes and books among the things. The world's own of another character of
## the device (`others`, look) makes room first: then the folder is written, so nobody else may play the world meanwhile.
static func settle(dir: String, keys: Array, meta: Dictionary, others := []) -> Dictionary:
	var found := look(dir, keys, others)
	if found.other != "":
		return _change_places(dir, keys, meta, found)
	var record: Dictionary = found.single
	if record.is_empty() and not found.server.is_empty() and _move(dir, found.file, FILE):
		record = found.server
	return _settled(dir, keys, meta, found, record)


## What a file of the world in folder `dir` has of its own character, for the player of `keys` to give the world away
## (WorldFile): {"record": theirs as a server keeps any player's, "file": under what name, "" where the world has none}. The
## one who opens the file finds their own character so, and whose world it was finds this one by the key. `meta`, the
## world.json that goes into the file, is changed for it: what was theirs under another number is of their one (settle), and
## the world is nobody's (`own` 0). Nothing is written. Not for a world that asks who goes on first (look).
static func handed(dir: String, keys: Array, meta: Dictionary) -> Dictionary:
	var found := look(dir, keys)
	var record: Dictionary = found.single
	var file := ""
	if not record.is_empty():
		var whose := str(record.get("key", ""))
		_settled(dir, keys, meta, found, record)
		if whose == "" or whose in keys:
			whose = keys[0]
		file = file_of(name_of(whose))
		for part: String in ["key"] + OF_MAP:
			record.erase(part)
	meta.own = 0
	return {"record": record, "file": file}


## `settle` where the world's own of those `found` is another character of the device's (`found.other`): its record goes where a
## server keeps its players', by its key, and the character of `keys` goes on as the one it was here, or as a new one. Each file is
## whole before the next one counts on it, so cut off anywhere the next opening does the rest. Where it could not be written the other
## one goes on, and nothing of it is lost.
static func _change_places(dir: String, keys: Array, meta: Dictionary, found: Dictionary) -> Dictionary:
	var was: Dictionary = found.single
	_settled(dir, [found.other], meta, {"single": was, "ask": false}, was)
	var theirs := was.duplicate()
	theirs.erase("key")
	var file := file_of(name_of(found.other))
	var there := _read(dir, file)
	var ok := true
	if not there.is_empty() and _number(there.get("id")) != int(was.id):
		# A server kept one for them too, and they were not asked yet which goes on: this one does, both are theirs.
		theirs.was = _others(_numbers(was) + _numbers(there), int(was.id))
		ok = _move(dir, file, _aside(dir))
	if not ok or not is_new(was) and not WorldStore.write_json_at(dir + "/" + file, theirs):
		Journal.error("save", "the world's own character could not make room for another one of the player's")
		return {"record": was, "id": int(was.id), "key": found.other, "keys": keys, "ask": false}
	var record: Dictionary = found.server
	var id := _number(record.get("id"))
	if id == 0:
		id = free_number(dir, meta)
	record.merge({"id": id, "key": keys[0]}, true)
	if not meta.is_empty():
		meta.own = id
		WorldStore.write_json_at(dir + "/" + WorldStore.WORLD, meta)
	if WorldStore.write_json_at(dir + "/" + FILE, record) and found.file != "":
		DirAccess.remove_absolute(dir + "/" + found.file)
	Journal.info("save", "another character of the player's goes on in the world: number %d, %d before" % [id, int(was.id)])
	return _settled(dir, keys, meta, {"single": record, "ask": false}, record)


## `settle` for the character `record` of those `found` (look).
static func _settled(dir: String, keys: Array, meta: Dictionary, found: Dictionary, record: Dictionary) -> Dictionary:
	var said := _number(record.get("id"))
	var written := _number(meta.get("own"))
	var id := said if said != 0 else written
	var theirs := _numbers(record)
	if found.ask and not record.has("key"):
		theirs.append(id)
		id = _number(found.server.id)
	elif id == 0 and not keys.is_empty():
		id = free_number(dir, meta)
	if id != 0:
		theirs = _others(theirs, id)
		if (said != id or written != id) and not (found.single.is_empty() and meta.has("own")):
			# Not both files say it: one was written by a game that knows no number but 0. A world that says whose it was and
			# has no character of its own was given away (handed), or its owner never had one: its 0 is nobody's.
			theirs.append(0)
		if not theirs.is_empty():
			renumber(meta, theirs, id)
			renumber_player(record, theirs, id)
		if not meta.is_empty():
			meta.own = id
		record.id = id
	if not found.ask and not keys.is_empty() and keys[0] != "":
		record.key = keys[0]
	return {"record": record, "id": id, "key": str(record.get("key", "")), "keys": keys, "ask": found.ask}


## What the character of `record` takes along into a new world of the player's who asked for it (SaveGame.replace_world): the
## skills, and what it knows of things and recipes. Nothing that is of the world it lives in: no things, cards, places or beasts.
static func learned(record: Dictionary) -> Dictionary:
	var out := {}
	if record.get("skills") is Dictionary:
		out.skills = record.skills.duplicate(true)
	var knows: Variant = record.get("knowledge")
	if knows is Dictionary:
		out.knowledge = {}
		for part: String in ["seen", "known"]:
			if knows.has(part):
				out.knowledge[part] = knows[part]
	return out


## Whether `record` is of a player who has not been in the world yet: it says whose it is and, at most, what they know from
## another one (learned).
static func is_new(record: Dictionary) -> bool:
	return not record.has("inventory")


## The number the next player new to the world of folder `dir` and world.json `meta` gets: the one it says, but past every
## number it knows (its players' records, the teams' names, who set the land claimed, whose days are counted), since a
## single player's save of a world once dropped "next_player" and a newcomer got an old player's number, land and team
## (WA-020).
static func free_number(dir: String, meta: Dictionary) -> int:
	var known := [FIRST - 1, _number(meta.get("next_player")) - 1, _number(meta.get("own"))]
	var players := dir + "/" + WorldStore.PLAYERS
	if DirAccess.dir_exists_absolute(players):
		for f: String in DirAccess.get_files_at(players):
			if f.ends_with(".json"):
				known.append_array(_numbers(WorldStore.read_json_at(players + "/" + f)))
	known.append_array(_dict(_dict(meta.get("teams")).get("names")).keys().map(_number))
	var land := _dict(meta.get("territory"))
	known.append_array(_dict(land.get("played")).keys().map(_number))
	for claim: Dictionary in _dicts(land.get("claims")):
		known.append(_number(claim.get("by")))
	return int(known.max()) + 1


# --- One number for all that is theirs ------------------------------------------------------------

## What in world.json `meta` is of one of the players `from` is of player `to`: their land with its rights, colours and days
## (one's own go before another's, the days add up), their place in a team, the things they set down, what they laid into
## stations, their tamed animals, boats and bottles at sea, and what they wrote, wherever it lies there.
static func renumber(meta: Dictionary, from: Array, to: int) -> void:
	var land := _dict(meta.get("territory"))
	for claim: Dictionary in _dicts(land.get("claims")):
		_change(claim, "by", from, to, true)
	for part: String in ["played", "skilled", "rights", "colors"]:
		_join(_dict(land.get(part)), part, from, to)
	for t: Dictionary in _dicts(_dict(meta.get("teams")).get("teams")):
		_change(t, "lead", from, to)
		if t.get("members") is Array:
			var members := []
			for m: Variant in t.members:
				var n := to if _number(m) in from else _number(m)
				if not n in members:
					members.append(n)
			t.members = members
	for e: Dictionary in _dicts(meta.get("placed")):
		_change(e, "by", from, to)
		if e.get("text") is String:
			e.text = signed_anew(str(e.get("item", "")), e.text, from, to)
		if e.get("books") is Array:
			e.books = e.books.map(func(t: Variant) -> Variant: return Books.signed_anew(t, from, to) if t is String else t)
		if e.get("notes") is Array:
			e.notes = e.notes.map(func(t: Variant) -> Variant: return Notes.signed_anew(t, from, to) if t is String else t)
		for party: Dictionary in _dicts(e.get("parties")):
			if party.get("who") is Array:
				party.who = party.who.map(func(n: Variant) -> Variant: return to if (n is int or n is float) and int(n) in from else n)
			_change(party, "fool", from, to)
		_renumber_bag(e.get("items"), from, to)
	for a: Dictionary in _dicts(meta.get("tame")):
		_change(a, "owner", from, to, true)
		# What lies in its saddlebags or its cart (Tack.to_data: one slot).
		_renumber_bag({"slots": [a.get("bags")]}, from, to)
	for v: Dictionary in _dicts(meta.get("vessels")):
		_change(v, "by", from, to)
		_renumber_bag(v.get("items"), from, to)
	# A chest a player buried (OwnTreasure.to_saved after its column): who did, and what they wrote in it.
	for b: Variant in meta.get("buried") if meta.get("buried") is Array else []:
		if b is Array and b.size() == 8:
			if (b[3] is int or b[3] is float) and int(b[3]) in from:
				b[3] = to
			_renumber_bag(b[4], from, to)
	for e: Dictionary in _dicts(meta.get("sea_post")) + _dicts(meta.get("sky_post")):
		_change(e, "by", from, to)
		if e.get("text") is String:
			e.text = signed_anew(str(e.get("item", "")), e.text, from, to)
	# The thanks said to them and by them (Thanks.to_saved).
	var thanks := _dict(meta.get("thanks"))
	for t: Dictionary in _dicts(thanks.get("given")):
		_change(t, "from", from, to)
		_change(t, "to", from, to)
	_join(_dict(thanks.get("counts")), "played", from, to)
	# The names they gave to the land (PlaceNames.to_saved), theirs to mend for a day.
	for e: Variant in meta.get("place_names") if meta.get("place_names") is Array else []:
		if e is Array and e.size() == 8 and (e[5] is int or e[5] is float) and int(e[5]) in from:
			e[5] = to
	# The branches they are to get back from a table of cards (CardGames.owed).
	_join(_dict(meta.get("chips_owed")), "played", from, to)


## The same of a player's record: what they wrote in their bag.
static func renumber_player(record: Dictionary, from: Array, to: int) -> void:
	_renumber_bag(record.get("inventory"), from, to)


## Text `text` of a thing of item `id` signed by player `to` where one of the players `from` signed it.
static func signed_anew(id: String, text: String, from: Array, to: int) -> String:
	id = Items.canon(id)
	if text == "" or not Items.has(id):
		return text
	if Notes.is_note(id):
		return Notes.signed_anew(text, from, to)
	if Books.is_book(id):
		return Books.signed_anew(text, from, to)
	if OwnTreasure.is_map(id):
		return OwnTreasure.signed_anew(text, from, to)
	return SeaPost.signed_anew(text, from, to) if SeaPost.sealed(id) else text


## The things of `bag` (Inventory.to_dict), and of the bags and chests in it; in a station, the works too (MAKERS).
static func _renumber_bag(bag: Variant, from: Array, to: int) -> void:
	if not bag is Dictionary or not bag.get("slots") is Array:
		return
	for s: Variant in bag.slots:
		if not s is Array or s.is_empty() or not s[0] is String:
			continue
		if s.size() > 5 and s[5] is String:
			s[5] = signed_anew(s[0], s[5], from, to)
		if s.size() > 3:
			_renumber_bag(s[3], from, to)
	for part: String in MAKERS:
		if bag.get(part) is Array:
			var at: int = MAKERS[part]
			for w: Variant in bag[part]:
				if w is Array and w.size() > at and (w[at] is int or w[at] is float) and int(w[at]) in from:
					w[at] = to


## Number `field` of `d` one of `from`: `to` instead; one left out counts as 0 where `least` says so.
static func _change(d: Dictionary, field: String, from: Array, to: int, least := false) -> void:
	var v: Variant = d.get(field, 0 if least else null)
	if (v is int or v is float) and int(v) in from:
		d[field] = to


## What Territory keeps by the players' numbers in its `part`: that of all of `from` joins `to`'s.
static func _join(by_id: Dictionary, part: String, from: Array, to: int) -> void:
	for n: int in from:
		var k := str(n)
		if not by_id.has(k):
			continue
		var theirs: Variant = by_id[k]
		by_id.erase(k)
		var mine: Variant = by_id.get(str(to))
		if mine == null:
			by_id[str(to)] = theirs
		elif part == "played":
			by_id[str(to)] = float(mine) + float(theirs)
		elif part == "skilled":
			by_id[str(to)] = maxi(int(mine), int(theirs))


# --- Reading what may be anything -----------------------------------------------------------------

static func _read(dir: String, file: String) -> Dictionary:
	var d := WorldStore.read_json_at(dir + "/" + file)
	return SaveMigrations.player(d) if SaveMigrations.readable(d) else {}


## When `record` of `file` was saved, in unix seconds (0 for none): as it says, in local time, else as its file.
static func _saved(dir: String, file: String, record: Dictionary) -> int:
	if record.is_empty():
		return 0
	var said := str(record.get("saved", ""))
	if said != "":
		return int(Time.get_unix_time_from_datetime_string(said)) - int(Time.get_time_zone_from_system().bias) * 60
	return int(FileAccess.get_modified_time(dir + "/" + file))


static func _move(dir: String, file: String, to: String) -> bool:
	var err := DirAccess.rename_absolute(dir + "/" + file, dir + "/" + to)
	if err != OK:
		Journal.error("save", "the record of a world's own character could not take another name: %s" % error_string(err))
	return err == OK


## A name not taken for the character not chosen.
static func _aside(dir: String) -> String:
	var n := 1
	while FileAccess.file_exists(dir + "/" + file_of("aside_%d" % n)):
		n += 1
	return file_of("aside_%d" % n)


## Player's number `v` of a save (a number, or the text of one: a key of JSON), 0 for what is none.
static func _number(v: Variant) -> int:
	if v is String:
		return maxi(0, v.to_int()) if v.is_valid_int() else 0
	return maxi(0, int(v)) if v is int or v is float and is_finite(v) else 0


## The numbers a player's record says are theirs.
static func _numbers(record: Dictionary) -> Array:
	var was: Variant = record.get("was")
	return [_number(record.get("id"))] + (was.map(_number) if was is Array else [])


## The numbers of `list` other than `id`, each once.
static func _others(list: Array, id: int) -> Array:
	var out := []
	for n: int in list:
		if n != 0 and n != id and not n in out:
			out.append(n)
	return out


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _dicts(v: Variant) -> Array:
	return v.filter(func(e: Variant) -> bool: return e is Dictionary) if v is Array else []
