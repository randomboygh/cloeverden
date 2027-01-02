extends "res://tests/unit/test_case.gd"
## The characters of a device and what each has in its worlds (OwnCharacters, decision 454), read from the folders alone; where the
## one who plays was last (ServersFile.last); a character's file for another device (CharacterFile) and its way in there
## (PlayerCode.take_given); the looks picked anew that go to the worlds lived in (Character.take_looks).

const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const CharacterFile := preload("res://src/client/ui/character/character_file.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const ServersFile := preload("res://src/client/net/servers_file.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const PlacedKinds := preload("res://src/shared/game/placed/placed_kinds.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

const TOP := "user://test_own_characters"
const ZIP := TOP + "/one.zip"


func run() -> void:
	var was := [PlayerKey.path, ServerList.path, WorldStore.root]
	WorldStore.erase_dir(TOP)
	_device("a")
	_test_last()
	_test_lives()
	_test_skills_and_land()
	_test_file()
	_test_looks()
	WorldStore.erase_dir(TOP)
	PlayerKey.path = was[0]
	ServerList.path = was[1]
	WorldStore.root = was[2]
	PlayerCode.forget()


## The files of device `name` are those in use from now on.
func _device(name: String) -> void:
	DirAccess.make_dir_recursive_absolute("%s/%s" % [TOP, name])
	PlayerKey.path = "%s/%s/player.key" % [TOP, name]
	ServerList.path = "%s/%s/servers.cfg" % [TOP, name]
	WorldStore.root = "%s/%s/saves" % [TOP, name]
	PlayerCode.forget()


func _all() -> Array:
	var names: Array = PlayerCode.names()
	return OwnCharacters.all(names if not names.is_empty() else [""])


## World `seed_value` with the players' files `files`, saved at `saved`; its folder.
func _world(seed_value: int, saved: String, files: Dictionary) -> String:
	var dir := WorldStore.world_dir(seed_value, WorldStore.settings_of({}))
	WorldStore.write_json_at(dir + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": seed_value, "settings": WorldStore.settings_of({}),
		"mods": [], "saved": saved, "sky": {"day": 3}})
	for f: String in files:
		WorldStore.write_json_at(dir + "/" + f, files[f])
	return dir


func _record(key: String, saved: String, more := {}) -> Dictionary:
	return {"format": WorldStore.FORMAT, "id": 1, "key": key, "position": [1.0, 2.0, 3.0], "inventory": {}, "saved": saved, "character": {"looks": {"skin": 3}}}.merged(more, true)


## What is not known is left out, and a server keeps the world that was known.
func _test_last() -> void:
	_check(ServersFile.last().is_empty() and not OwnCharacters.any(), "a new device knows nobody, who was nowhere")
	ServersFile.set_last({"world": "5-1"})
	_check(ServersFile.last() == {"world": "5-1"}, "the world they were in")
	ServersFile.set_last({"url": "ws://a:1", "title": "Дача"})
	_check(ServersFile.last() == {"url": "ws://a:1", "title": "Дача", "world": "5-1"}, "a server later, the world before it is kept: %s" % ServersFile.last())
	ServersFile.set_last({"world": ""})
	_check(ServersFile.last() == {"world": ""}, "none of theirs")
	ServerList.set_player_name("Аня")
	_check(ServersFile.last() == {"world": ""} and ServersFile.player_name() == "Аня" and OwnCharacters.any(), "beside the name")


## Two characters of a device, the first one made before it had a key: each has the worlds it lived in.
func _test_lives() -> void:
	ServerList.set_player_looks({"skin": 1})
	_check(PlayerCode.add("Вова", {"skin": 2}), "a second one")
	var all := _all()
	_check(all.map(func(c: Dictionary) -> Array: return [c.at, c.name]) == [[-1, "Вова"], [0, "Аня"]] and "" in all[1].keys, "the one who plays first: %s" % [all])
	var hers := _world(5, "2026-12-20T10:00:00", {OwnPlayer.FILE: _record("", "2026-12-20T10:00:00")})
	var both := _world(6, "2026-12-22T10:00:00", {OwnPlayer.FILE: _record(all[0].keys[0], "2026-12-22T10:00:00"),
		OwnPlayer.file_of(OwnPlayer.name_of(all[1].keys[0])): _record(all[1].keys[0], "2026-12-21T10:00:00", {"id": 2})})
	_check(OwnCharacters.record_in(hers, all[0], all).is_empty() and OwnCharacters.record_in(hers, all[1], all).get("id") == 1.0, "a world of before the keys is the first one's")
	_check(OwnCharacters.record_in(both, all[0], all).get("id") == 1.0 and OwnCharacters.record_in(both, all[1], all).get("id") == 2.0, "each finds their own in one of both")
	_check(OwnCharacters.living(hers, all, all[0]).map(func(l: Array) -> String: return l[0].name) == ["Аня"]
		and OwnCharacters.living(hers, all, all[1]).is_empty(), "who lives where the one who plays has not been")
	_check(OwnCharacters.record_in("", all[0], all).is_empty(), "nobody has been in a world not made yet")
	_check(OwnCharacters.last_place(all) == {"world": both.get_file()}, "the one who plays was in their only world")
	ServerList.remember("ws://a:1", "Дача")
	ServerList.set_met("ws://a:1", all[0].keys[0].trim_prefix("h:"))
	_check(OwnCharacters.last_place(all) == {"world": both.get_file(), "url": "ws://a:1", "title": "Дача"}, "on a server later than in it: %s" % OwnCharacters.last_place(all))
	PlayerCode.go_back(0, "Вова")
	_check(ServerList.player_name() == "Аня" and ServerList.player_looks().skin == 1 and OwnCharacters.last_place(_all()) == {"world": both.get_file()},
		"the first one was there last too, and never on the server: %s" % OwnCharacters.last_place(_all()))
	PlayerCode.remove(0)
	_check(OwnCharacters.record_in(both, _all()[0], _all()).get("id") == 2.0, "the other one removed, its life there is not hers")


func _test_skills_and_land() -> void:
	var skills := SkillSet.new()
	for i in 40:
		skills.gain("chop", 40.0)
	skills.gain("dig", 40.0)
	var told := OwnCharacters.skills_of({"skills": skills.to_dict()})
	_check(told.total == skills.total() and told.best[0][1] >= told.best[-1][1] and told.best[0][1] == skills.level(told.best[0][0]), "the best skills first: %s" % told)
	_check(OwnCharacters.skills_of({}) == {"total": 0, "best": []} and OwnCharacters.skills_of({"skills": 5}).total == 0, "none of one who has none")
	_check(OwnCharacters.days_of({"character": {"born": 1.5}}, 11.6) == 10 and OwnCharacters.days_of({}, 3.0) == -1 and OwnCharacters.days_of({"character": {"born": 9.0}}, 3.0) == -1,
		"the days lived, unknown without a birth")
	var bed: String = Items.IDS[Array(Items.IDS).find_custom(func(id: String) -> bool: return PlacedKinds.is_bed({"item": id}) and not PlacedKinds.is_shelter({"item": id}))]
	var meta := {"territory": {"claims": [{"by": 2.0}, {"by": 2.0}, {"by": 1.0}, "?"]}, "tame": [{"owner": 2.0}, {}, 7],
		"placed": [{"item": "tools:chest", "by": 2.0}, {"item": "no:such", "by": 2.0}, {"item": bed, "by": 2.0}, {"item": bed, "by": 1.0}]}
	_check(OwnCharacters.holdings(meta, 2) == {"land": 2, "bed": true, "pets": 1}, "what a world has of them: %s" % OwnCharacters.holdings(meta, 2))
	_check(OwnCharacters.holdings({"territory": [], "placed": 1e18, "tame": "x"}, 2) == {"land": 0, "bed": false, "pets": 0}, "a spoiled one has nothing")


## The file of a character, taken in on another device: it plays there, the one of that device waits.
func _test_file() -> void:
	PlayerCode.mine()
	_check(CharacterFile.pack(-1, ZIP), "packed")
	_check(SavesFile.kind_of(ZIP) == CharacterFile.KIND, "told from other files")
	var who := CharacterFile.read(ZIP)
	_check(who.code == PlayerCode.known() and who.name == "Аня" and not "PRIVATE" in str(who), "it says who it is, and has no device's key")
	_check(not PlayerCode.take_given(who), "here they play already")
	_check(CharacterFile.file_name("Аня Ёж 7!").ends_with("-аня-ёж-7.zip") and CharacterFile.file_name("!").ends_with("-character.zip"), "named after them: %s" % CharacterFile.file_name("Аня Ёж 7!"))
	var theirs := PlayerCode.names()[0]
	_device("b")
	ServerList.set_player_name("Гость")
	_check(PlayerCode.take_given(who) and PlayerCode.names()[0] == theirs and ServerList.player_name() == "Аня" and ServerList.player_looks().skin == 1, "on another device they go on")
	_check(PlayerCode.aside().map(func(a: Dictionary) -> String: return a.name) == ["Гость"], "the one of that device waits aside")
	PlayerCode.go_back(0, "Аня")
	_check(PlayerCode.take_given(who) and PlayerCode.aside().size() == 1, "taken in again, they come back as they are there")
	for broken: Variant in [{}, {"code": "x"}, who.merged({"code": 5}, true), who.merged({"name": 5}, true), who.merged({"moves": [1]}, true), who.merged({"looks": 7}, true)]:
		_check(not PlayerCode.take_given(broken) or broken.has("looks"), "a file that says nothing of a character: %s" % [broken])
	_check(CharacterFile.read(TOP + "/none.zip").is_empty() and not CharacterFile.pack(-1, TOP + "/no/such/one.zip"), "no file, none read, none written")


## Looks picked anew go to one who has lived; those they began with, or picked before the ones they have, do not.
func _test_looks() -> void:
	var c := Character.new()
	c.take_looks({"skin": 2})
	_check(c.looks.skin == 2 and c.looks_at == 0, "a new one has those they came with")
	c.take_looks({"skin": 4})
	_check(c.looks.skin == 2, "and keeps them")
	c.take_looks({"skin": 4, "at": 1000})
	_check(c.looks.skin == 4 and c.looks_at == 1000, "till they are changed")
	c.take_looks({"skin": 5, "at": 900})
	_check(c.looks.skin == 4, "an older change is no news")
	for at: Variant in ["x", -5, 1e300, NAN, [1]]:
		c.take_looks({"skin": 6, "at": at})
	_check(c.looks.skin == 4, "nor is a time that is none")
	var saved := c.to_dict()
	var again := Character.new()
	again.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(again.looks_at == 1000 and again.looks.skin == 4, "kept with them")
	var record := {"character": {"looks": {"skin": 4}, "looks_at": 1000.0}}
	_check(OwnCharacters.in_looks(record, {"skin": 7}).character.looks.skin == 4 and OwnCharacters.in_looks(record, {"skin": 7, "at": 2000}).character.looks.skin == 7,
		"the pictures show them as they come in there")
