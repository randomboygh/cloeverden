extends RefCounted
## The characters of this device and what each has in the worlds kept here, read from the worlds' folders without entering any
## (decision 454): for the windows «Мир» (WorldList), «Персонаж» (CharactersWindow) and «Навыки из мира» (SkillsFrom). A
## character is {"at": its place in PlayerCode.aside, -1 for the one who plays, "name", "looks", "keys": who it is to a server
## and in a world's folder (PlayerCode), "until": when it was set aside, unix seconds}; what it has in a world is the record the
## world keeps of it (OwnPlayer). All static; a record is read from the disk each time it is asked for.

const Ago := preload("res://src/client/common/ago.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Items := preload("res://src/shared/content/items.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const PlacedKinds := preload("res://src/shared/game/placed/placed_kinds.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const MadeName := preload("res://src/client/ui/character/made_name.gd")


## Whether this device has a character: one who was named, or has a code or a key of theirs.
static func any() -> bool:
	return PlayerCode.somebody()


## A character of a game of before, which asked for no name, gets one made up (MadeName).
static func give_name() -> void:
	if not ServerList.has_name():
		ServerList.set_player_name(MadeName.pick(MadeName.list_for(ServerList.player_looks())), true)


## Every character of this device, the one who plays first (`own_keys`: who they are, ServerLink.own_keys), then the others,
## the one set aside last first.
static func all(own_keys: Array) -> Array:
	var out := [{"at": -1, "name": ServerList.player_name(), "looks": ServerList.player_looks(), "keys": own_keys, "until": 0}]
	var aside := PlayerCode.aside()
	for i in aside.size():
		out.append(aside[i].merged({"at": i}))
	return out


## What character `who` of `all` is called, «Персонаж» for one of no name.
static func name_of(who: Dictionary) -> String:
	return who.name if who.name != "" else Lang.t("[character]")


## The record the world in folder `dir` keeps of character `who` of `all`, in the looks it comes in there with; {} where it has
## not been. The world's own one of nobody here (a folder from another device) is the one's who plays.
static func record_in(dir: String, who: Dictionary, all: Array) -> Dictionary:
	if dir == "":
		return {}
	var others := all.filter(func(c: Dictionary) -> bool: return c.at != who.at).map(func(c: Dictionary) -> Array: return c.keys) + PlayerCode.gone()
	var found := OwnPlayer.look(dir, who.keys, others)
	var record: Dictionary = found.single
	var whose := str(record.get("key", ""))
	if found.other != "" or record.is_empty() or who.at >= 0 and not whose in who.keys:
		record = found.server
	return {} if OwnPlayer.is_new(record) else in_looks(record, who.looks)


## `record` in the looks its character gets on entering (Character.take_looks): those picked `looks`, where they are newer.
static func in_looks(record: Dictionary, looks: Dictionary) -> Dictionary:
	var own: Dictionary = record.character if record.get("character") is Dictionary else {}
	if own.get("looks") is Dictionary and not own.looks.is_empty() and Looks.picked_at(looks) <= Looks.picked_at({"at": own.get("looks_at")}):
		return record
	var out := record.duplicate()
	out.character = own.merged({"looks": Looks.picked(looks)}, true)
	return out


## A record of nothing but the looks of character `who`: for a picture of it (SavedCharacter.dress).
static func bare(who: Dictionary) -> Dictionary:
	return {"character": {"looks": Looks.picked(who.looks)}}


## Each character of `all` but `but` who has been in the world of folder `dir`: [character, record].
static func living(dir: String, all: Array, but: Dictionary) -> Array:
	var out := []
	for c: Dictionary in all:
		if c.at != but.at:
			var record := record_in(dir, c, all)
			if not record.is_empty():
				out.append([c, record])
	return out


## Where the character who plays, the first of `all`, was last (ServerList.set_last): the world of this device saved last that has
## them, and the server if they were on one later.
static func last_place(all: Array) -> Dictionary:
	var out := {"world": ""}
	var at := 0
	for w: Dictionary in WorldStore.list_worlds():
		var record := record_in(w.dir, all[0], all) if w.seed >= 0 else {}
		var when := int(Time.get_unix_time_from_datetime_string(str(record.get("saved", w.saved)))) if not record.is_empty() else 0
		if when > at:
			at = when
			out.world = w.dir.get_file()
	for s: Dictionary in ServerList.met_by(all[0].keys):
		if Ago.local(s.at) > at:
			at = Ago.local(s.at)
			out.merge({"url": s.url, "title": s.title}, true)
	return out


## The skills of `record`: {"total": its levels together, "best": [[id, level], …] the highest first, those of none left out}.
static func skills_of(record: Dictionary) -> Dictionary:
	var skills := SkillSet.new()
	if record.get("skills") is Dictionary:
		skills.from_dict(record.skills)
	var best := []
	for id: String in Skills.BY_ID:
		if skills.level(id) > 0:
			best.append([id, skills.level(id)])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return {"total": skills.total(), "best": best}


## The game days the character of `record` has lived by the time `now` of its world (Clock.now), -1 unknown.
static func days_of(record: Dictionary, now: float) -> int:
	var character: Variant = record.get("character")
	var born: Variant = character.get("born") if character is Dictionary else null
	return int(now - born) if (born is float or born is int) and born >= 0.0 and now >= born else -1


## What the world of world.json `meta` has of the player numbered `id`: {"land": plots, "bed": whether they have one,
## "pets": their tamed animals}.
static func holdings(meta: Dictionary, id: int) -> Dictionary:
	var out := {"land": 0, "bed": false, "pets": 0}
	var land: Variant = meta.get("territory")
	for c: Variant in land.claims if land is Dictionary and land.get("claims") is Array else []:
		if c is Dictionary and int(c.get("by", 0)) == id:
			out.land += 1
	for e: Variant in meta.get("placed") if meta.get("placed") is Array else []:
		if e is Dictionary and not out.bed and e.get("item") is String and int(e.get("by", 0)) == id and Items.has(Items.canon(e.item)):
			var thing := {"item": Items.canon(e.item)}
			out.bed = PlacedKinds.is_bed(thing) and not PlacedKinds.is_shelter(thing)
	for a: Variant in meta.get("tame") if meta.get("tame") is Array else []:
		if a is Dictionary and int(a.get("owner", 0)) == id:
			out.pets += 1
	return out


## The bag of `record` (Inventory).
static func bag_of(record: Dictionary) -> Inventory:
	var bag := Inventory.new()
	if record.get("inventory") is Dictionary:
		bag.from_dict(record.inventory)
	return bag
