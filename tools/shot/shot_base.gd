extends SceneTree
## The shots' constants and state, made-up saves, servers, teams and land, animals and things round the player.
## A part of tools/shot.gd (its chain of parts is told there).


const Felling := preload("res://src/shared/game/hands/felling.gd")
const Items := preload("res://src/shared/content/items.gd")
const Shellfish := preload("res://src/shared/game/nature/shellfish.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const OwnMods := preload("res://src/shared/content/own_mods.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const EffectsFires := preload("res://src/client/view/effects/effects_fires.gd")
const Shots := preload("res://tools/shot/shots.gd")
const DiagReport := preload("res://src/client/ui/debug/diag_report.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Places := preload("res://tools/shot/places.gd")
const SettingsScript := preload("res://src/client/ui/settings/settings.gd")
const Works := preload("res://src/client/ui/editor/works.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")


const WorldData := preload("res://src/shared/world/world_data.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const TestGround := preload("res://src/shared/world/test_manor.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const ServerAsker := preload("res://src/client/net/server_asker.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const CELL := 0.5
const TEST_SAVES := "user://shot_ground"
## Saves of the world a shot names by `world` ([seed, settings]: a user's spot from
## «Данные для теста»), made anew each run.
const WORLD_SAVES := "user://shot_world"
## The servers made up for «Присоединиться» (_fake_servers, _servers_answer): [address, name, players, the most of
## them, a password asked, how players fight there, minutes a newcomer is safe].
const SERVERS := [["ws://192.168.1.20:7777", "Дача", 2, 8, false, "land", 120],
	["wss://quiet-river-lamp.trycloudflare.com", "У Миши", 0, 4, false, "off", 120],
	["wss://north-pines-water.trycloudflare.com", "Cloeverden", 12, 32, true, "all", 0]]
## The works kept on the device as the shots of the editors have them: the presets, none of the player's.
const SHOT_WORKS := "user://shot_works.json"
## The biomes the player has been in as the shots of «Новый мир» have them (_know_biomes).
const SHOT_BIOMES := "user://shot_biomes.json"

var main: Node
## What stops a body, drawn for the shot (`collide`, _draw_collision).
var _collision: MeshInstance3D
## The crowns' cells, drawn for the shot (`crown_cells`, _draw_crown_cells).
var _crowns: MeshInstance3D
var out_dir := "user://shots"
var names: Array = []
## The band's two others (shot key `band`): [their clothes {slot: item}, their looks], each; none for bare figures.
var band_dress: Array = []
## The others of `team` "away" when the shot names them (`away`): [[why, ago, [x, z], gear, looks, name, state,
## facing, hands, dyes, line], ...].
var away_people: Array = []
## The others of `team` "looks" when the shot names them (`people_looks`): rows of looks, the
## first row nearest; none for the six of the looks' own shot.
var people_looks: Array = []
var phone := false
var keys_only := false
var magenta := false
## The spots and scenes of the shots (see tools/shot/places.gd).
var places := Places.new()
## A finger a shot holds down on the screen (`press`), and where; or the mouse's left button.
var _finger_down := false
var _finger_at := Vector2.ZERO
var _finger_mouse := false
## Campfires a shot set down, taken away after it.
var added_fires := []
## The world setup screen a shot opens (`setup`), and the bundles switched off before it.
var setup: Control = null
var mods_off := ""


## Saved worlds made up for the world list, in a folder of their own.
## The local time `seconds` ago, as a save writes it ("saved").
func _ago(seconds: int) -> String:
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())) - seconds)


func _fake_saves() -> void:
	main.WorldStore.root = "user://shot_saves"
	var worlds := [[main.world_seed, main.world_options, 12, _ago(40 * 60)],
		[48151623, {"size": 0, "water": 2, "mountains": 1, "rivers": 0, "biomes": 1,
			"start": preload("res://src/shared/content/biomes.gd").number_of("biomes:birch_grove")}, 3, _ago(27 * 3600)],
		[777, {"size": 1, "water": 1, "mountains": 2, "rivers": 1, "biomes": 1}, 41, _ago(9 * 86400),
			{"format": main.WorldStore.FORMAT, "position": [212.0, 20.0, -96.0],
			"character": {"looks": {"build": "normal", "hair": "ponytail", "hair_colour": 4, "skin": 1,
				"face": "freckles"}},
			"inventory": {"slots": [], "gear": {"head": "tools:hood", "body": "tools:linen_shirt", "legs": "tools:linen_trousers", "feet": "tools:fur_boots"}}}],
		# One made a few updates ago (UpdateWorld).
		[20261102, {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1, "climate": 1,
			"cave_shape": 1, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1}, 68, _ago(3 * 3600),
			{"format": main.WorldStore.FORMAT, "position": [40.0, 20.0, 30.0], "character": {"looks": {"build": "normal",
			"hair": "short", "hair_colour": 2, "skin": 1}}, "inventory": {"slots": [], "gear": {"body": "tools:linen_shirt",
			"legs": "tools:linen_trousers", "feet": "tools:fur_boots"}}}],
		[-1, main.world_options, 2, _ago(50 * 86400)]]
	for w: Array in worlds:
		var store = main.WorldStore.new(main.WorldStore.world_dir(w[0], w[1]))
		store.write_json(main.WorldStore.WORLD, {"format": main.WorldStore.FORMAT, "seed": w[0], "settings": w[1],
			"sky": {"day": w[2]}, "saved": w[3], "played": 1800.0})
		# Its character where it stood, in looks and clothes of its own (WorldList shows them).
		if w.size() > 4:
			store.write_json("players/local.json", w[4])
	# One world starred (WorldList: it goes first).
	main.settings.values.favorite_worlds = main.WorldStore.world_dir(777, worlds[2][1]).get_file()


## Number `n` a shot names a player by: 0 is the one played, in the world by a number of their own (OwnPlayer).
func _number(n: int) -> int:
	return main.link.my_id(0) if n == 0 else n


## The world played now with a character of the player's own in its folder (OwnPlayer): single player's; with `two` a
## server's of it as well, found by a key a server gave once.
func _fake_own(two: bool) -> void:
	_fake_saves()
	var list = main.link.ServerList
	list.path = "user://shot_servers.cfg"
	list.set_player_name("Аня")
	var cfg := ConfigFile.new()
	cfg.load(list.path)
	cfg.set_value("keys", "ws://127.0.0.1:7777", "0".repeat(32))
	cfg.save(list.path)
	var store = main.WorldStore.new(main.WorldStore.world_dir(main.world_seed, main.world_options))
	store.write_json("players/local.json", _fake_record({"hair": "ponytail", "hair_colour": 4, "skin": 1, "face": "freckles"},
		{"head": "tools:hood", "body": "tools:linen_shirt", "legs": "tools:linen_trousers", "feet": "tools:fur_boots"},
		38, 1.3, 13, _ago(40 * 60)))
	var file := "players/%s.json" % "0".repeat(32).sha256_text().left(32)
	DirAccess.remove_absolute(store.dir + "/" + file)
	if two:
		var server := _fake_record({"hair": "short", "hair_colour": 2, "skin": 1}, {"legs": "tools:linen_trousers"}, 9, 9.6, 5,
			_ago(16 * 86400))
		server.id = 1
		server.name = "Аня"
		store.write_json(file, server)


## A character's record made up: its looks, clothes ({slot: item}), the levels its skills have together, the world's time it
## was born at, the cells of its bag taken and when it was saved.
func _fake_record(looks: Dictionary, gear: Dictionary, levels: int, born: float, things: int, saved: String) -> Dictionary:
	var skills := SkillSet.new()
	while skills.total() < levels:
		for role: String in ["gather", "chop", "dig", "craft"]:
			if skills.total() < levels:
				skills.gain(role, 40.0)
	var filled := Inventory.new()
	for i in things:
		filled.add(Items.IDS[i * 7], 1)
	var bag := filled.to_dict()
	bag.gear = gear
	return {"format": main.WorldStore.FORMAT, "position": [212.0, 20.0, -96.0], "saved": saved, "inventory": bag,
		"skills": skills.to_dict(), "character": {"born": born, "looks": looks}}


## The worlds of _fake_saves as two characters of this device left them («Мир», «Персонаж»), in files of the shots: Аня, who
## plays, lives in two of them, Борис in the third one. She was in the first one last.
func _fake_lives() -> void:
	_fake_saves()
	var list = main.link.ServerList
	list.path = "user://shot_servers.cfg"
	PlayerCode.PlayerKey.path = "user://shot_player.key"
	for file: String in [list.path, PlayerCode.PlayerKey.path, PlayerCode.path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	PlayerCode.forget()
	var boris := {"build": "sturdy", "hair": "short", "hair_colour": 1, "skin": 2, "beard": "full"}
	var anya := {"build": "normal", "hair": "ponytail", "hair_colour": 4, "skin": 1, "face": "freckles"}
	list.set_player_name("Борис")
	list.set_player_looks(boris)
	PlayerCode.add("Аня", anya)
	var linen := {"body": "tools:linen_shirt", "legs": "tools:linen_trousers"}
	var hers := _fake_record(anya, linen, 37, 1.0, 11, _ago(40 * 60)).merged({"id": 1, "key": main.link.own_keys()[0], "played": 94000.0})
	var his := _fake_record(boris, linen, 9, 1.0, 5, _ago(27 * 3600)).merged({"id": 1, "key": PlayerCode.aside()[0].keys[0]})
	for w: Dictionary in main.WorldStore.list_worlds():
		var store = main.WorldStore.new(w.dir)
		if w.seed == 777:
			store.write_json(OwnPlayer.FILE, hers)
			store.write_json(WorldStore.WORLD, WorldStore.read_world(w.dir).meta.merged({"sky": {"day": 41, "season": 2}, "played": 94000.0,
				"saved": _ago(40 * 60), "territory": {"claims": [{"by": 1}, {"by": 1}]}, "tame": [{"owner": 1}, {"owner": 1}]}, true))
			list.set_last({"world": w.dir.get_file()})
		elif w.seed == 20261102:
			store.write_json(OwnPlayer.FILE, hers.merged({"position": [40.0, 20.0, 30.0], "saved": _ago(3 * 3600)}, true))
		elif w.seed == 48151623:
			store.write_json(OwnPlayer.FILE, his)


## The servers of SERVERS joined lately, for «Присоединиться», in a file of their own.
func _fake_servers() -> void:
	var list = main.link.ServerList
	list.path = "user://shot_servers.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(list.path))
	list.set_player_name("Аня")
	for s: Array in SERVERS:
		list.remember(s[0], s[1])


## A device whose player has been on the servers made up, with a character's code of its own (PlayerCode), in files of the
## shots; with `two` another character was played here before.
func _fake_code(two: bool) -> void:
	_fake_servers()
	PlayerCode.PlayerKey.path = "user://shot_player.key"
	for file: String in [PlayerCode.PlayerKey.path, PlayerCode.path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	PlayerCode.forget()
	PlayerCode.mine()
	if two:
		PlayerCode.take(CharacterCode.make(), "Аня")


## The servers made up answer «Присоединиться» `join` what they are (ServerAsker), all but the ones in `silent`
## (indices); nobody is asked for real.
func _servers_answer(join: Control, silent: Array) -> void:
	join._asker.close()
	for i in SERVERS.size():
		var s: Array = SERVERS[i]
		var a := ServerAsker.Ask.new()
		a.ended = INF
		a.state = ServerAsker.SILENT if i in silent else ServerAsker.TOLD
		if i not in silent:
			a.facts = ServerFacts.read(ServerFacts.of(s[1], s[2], s[3], s[4], s[5], s[6]))
		join._asker._asks[s[0]] = a
	join._tell_rows()
	join._tell_about()


## By the spawn: a workbench and a kiln set down in front of the player, what the first
## tools are made of in the bag, an axe being made and a pickaxe queued, the craft tab
## open at the workbench.
## With `forge`, a forge too, to the north, with ore, charcoal and bars in the bag, a copper
## bar being smelted, the craft tab open at the forge.
## With `weave`, a loom to the north and a potter's wheel to the west in place of the chest,
## linen thread, cord and clay in the bag, linen cloth being woven, the craft tab at the loom.
## With `dry`, a drying rack to the north, hides, fat and meat in the bag, leather being
## tanned, the craft tab at the rack.
## A team for the shots of teams: the player (number 1) leads «Лесные» with Боря,
## who stands by them with Вова, not in it; `what` is "invite" (Гена's invitation),
## "person" (Вова's card, tapped), "panel" (the list of everyone in the world on the tab «Команда»), "chat" (Боря says a line, the player answers), "map" (Гена in the team
## too, far away, both on the map), "here" (as "map" with calls «Сюда» of Боря near and Гена far and
## the markers they show the team), "torches" (both hold a torch), "torches_near" (both with a torch among the things
## of the shadows' scene, Shots.others_torches: Боря east of the player, Вова by the birch), "looks" (six others in looks
## of their own, the player in one too), "band" (Боря on a drum, Вова on gusli, beside the player, the notes over
## them, Player.tunes) or "" (the figures alone).
func _fake_team(main: Node, what: String) -> void:
	main.link.welcome["id"] = 1
	main.link.welcome["name"] = "Аня"
	main.team.take_team({"id": 1, "name": "Лесные", "lead": 1, "members": [[1, "Аня"], [2, "Боря"]]})
	var at: Vector3 = main.player.position
	var cell := Vector2i(floori(at.x / main.CELL), floori(at.z / main.CELL))
	if what == "here":
		# Calls «Сюда» (Team.calls): Боря's near the player, Гена's far to the north-east; markers
		# Боря and Гена show the team (Team.marks).
		main.team.take_mates([[2, "Боря", cell + Vector2i(4, 11)], [4, "Гена", cell + Vector2i(70, -50)]])
		main.team.take_call(2, "Боря", cell + Vector2i(6, -8), 30.0)
		main.team.take_call(4, "Гена", cell + Vector2i(90, -60), 30.0)
		main.team.take_marks([[2, "Боря", cell.x - 34, cell.y - 26, 1, "cave", "Пещера"],
			[4, "Гена", cell.x + 52, cell.y + 20, 3, "ore", "Железо"], [2, "Боря", cell.x - 8, cell.y + 44, 4, "", ""]])
	if what == "map":
		# Гена's sack lies where he died, between the two (Team.sacks).
		main.team.take_mates([[2, "Боря", cell + Vector2i(4, 11)], [4, "Гена", cell + Vector2i(70, -50)]],
			[[4, "Гена", cell + Vector2i(-40, 24)]])
	var people := []
	if what == "looks":
		# Six others in a row before the player, each in looks of their own (PEOPLE field
		# 18) and body forms, and the player stocky, bald and bearded in dark glasses.
		var looks := [
			{"build": "thin", "skin": 0, "hair": "long", "hair_colour": 6, "eyes": 4, "face": "freckles"},
			{"build": "stocky", "skin": 4, "hair": "bun", "hair_colour": 0, "eyes": 1, "on_face": "earrings"},
			{"build": "stocky", "skin": 8, "hair": "curls", "hair_colour": 0, "eyes": 0, "face": "beard"},
			{"skin": 6, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "war_paint"},
			{"build": "thin", "skin": 1, "hair": "mohawk", "hair_colour": 11, "eyes": 2, "on_face": "glasses"},
			{"skin": 9, "hair": "ponytail", "hair_colour": 8, "eyes": 5, "face": "scar"},
		]
		# Two in clothes drawn for their forms.
		var gear := [{}, {"body": "tools:grass_cape"}, {"legs": "tools:leg_wraps", "body": "tools:grass_cape"}, {}, {}, {"body": "tools:grass_cape", "legs": "tools:leg_wraps"}]
		for i in looks.size():
			var pos: Vector3 = at + Vector3((i - 2.5) * 1.5, 0.0, 2.5)
			people.append([10 + i, "", pos, Vector2i(0, 1), ["", ""], 0, false, false, true, "", 0.0, 0, Vector3.INF,
				gear[i], false, Vector3.INF, "", "", looks[i]])
		# Rows of others of the shot's own looks instead (LooksLife's steps side by side).
		if not people_looks.is_empty():
			people.clear()
			for r in people_looks.size():
				var row: Array = people_looks[r]
				for i in row.size():
					var pos: Vector3 = at + Vector3((i - (row.size() - 1) * 0.5) * 1.25, 0.0, 1.25 + r * 1.25)
					people.append([10 + r * 10 + i, "", pos, Vector2i(0, 1), ["", ""], 0, false, false, true, "", 0.0, 0,
						Vector3.INF, {"body": "tools:grass_cape", "legs": "tools:leg_wraps"} if row[i].get("dressed", false) else {},
						false, Vector3.INF, "", "", row[i]])
		var mine := {"build": "stocky", "skin": 5, "hair": "bald", "hair_colour": 1, "eyes": 1, "face": "long_beard", "on_face": "dark_glasses"}
		main.host.player.looks = mine
		main.character.looks = mine
		main.others.take_people(people)
		return
	if what == "band":
		for i in 2:
			var p: Array = [[2, "Боря", Vector3(2.5, 0.0, 1.0), "play_drum"], [3, "Вова", Vector3(-2.5, 0.0, 1.0), "play_gusli"]][i]
			var dress: Array = band_dress[i] if i < band_dress.size() else [{}, {}]
			people.append([p[0], p[1], at + p[2], Vector2i(0, 1), ["", ""], 0, false, false, true, "", 0.0, 0,
				Vector3.INF, dress[0], false, Vector3.INF, "", p[3], dress[1]])
		main.others.take_people(people)
		return
	if what == "torches_near":
		for p: Array in [[2, "Боря", Vector3(2.0, 0.0, 0.5), true], [3, "Вова", Vector3(-3.0, 0.0, -5.5), false]]:
			people.append([p[0], p[1], at + p[2], Vector2i(0, 1), ["tools:torch", ""], 0, false, false, true, "", 0.0, 0,
				Vector3.INF, {}, p[3]])
		main.others.take_people(people)
		return
	if what == "away" and not away_people.is_empty():
		# The others the shot names (`away`), each where it says, dressed and in looks of their own, sitting or standing
		# (`state`, "sit"), facing `facing` [x, z], not looking at the game for `why` since `ago` seconds ("" looks), with
		# `hands` ([right, left]) in them, the clothes of `dyes` {slot: dye} dyed, a rod's `line` [x, z] in the water there.
		for i in away_people.size():
			var o: Array = away_people[i]
			var face: Array = o[7] if o.size() > 7 else [0, 1]
			var line := Vector3.INF
			if o.size() > 10:
				line = at + Vector3(float(o[10][0]), 0.0, float(o[10][1])) * CELL
				line.y = main.session.wildlife.water_top(line.x, line.z)
			people.append([10 + i, str(o[5]), at + Vector3(float(o[2][0]), 0.0, float(o[2][1])) * CELL,
				Vector2i(int(face[0]), int(face[1])), o[8] if o.size() > 8 else ["", ""], 0, false, false, true, "", 0.0, 0,
				Vector3.INF, o[3], false, line, "", str(o[6]) if o.size() > 6 else "", o[4], o[9] if o.size() > 9 else {}])
		main.others.take_people(people)
		for i in away_people.size():
			main.others.people[10 + i].figure.set_away(str(away_people[i][0]),
				Time.get_ticks_usec() / 1000000.0 - float(away_people[i][1]))
		return
	if what == "away":
		# Others in a row before the player, each not looking at the game for a reason of
		# their own (Presence, Player.away), and one looking: left alone 1.5 minutes, gone
		# from the game 4, gone 15, in a menu, writing.
		var whys := ["idle", "hidden", "hidden", "menu", "typing", ""]
		var ago := [95.0, 250.0, 900.0, 0.0, 0.0, 0.0]
		var names := ["Боря", "Вова", "Гена", "Даша", "Женя", "Зоя"]
		for i in whys.size():
			var pos: Vector3 = at + Vector3(-3.75 + 2.5 * i, 0.0, -3.5)
			people.append([10 + i, names[i], pos, Vector2i(0, 1), ["", ""], 0, false, false, true, "", 0.0, 0,
				Vector3.INF, {}, false])
		main.others.take_people(people)
		for i in whys.size():
			main.others.people[10 + i].figure.set_away(whys[i], Time.get_ticks_usec() / 1000000.0 - ago[i])
		return
	if what.begins_with("trade"):
		# Things in the bag to offer from (_fake_trade picks them once the client's copy has them).
		for st: Array in [["resources:log", 24], ["tools:stone_axe", 1], ["materials:planks", 6], ["plants:raspberry", 12],
				["tools:copper_pickaxe", 1], ["resources:stone", 20], ["plants:apple", 5], ["tools:torch", 3]]:
			main.host.player.inventory.add(st[0], st[1])
	for p: Array in [[2, "Боря", Vector3(2.0, 0.0, 5.5), true], [3, "Вова", Vector3(-2.5, 0.0, 6.0), false]]:
		# With torches they stand apart, each in a light of their own.
		var pos: Vector3 = at + (p[2] * Vector3(2.5, 0.0, 0.4) if what == "torches" else p[2])
		var hands := ["tools:torch", ""] if what == "torches" else ["", ""]
		people.append([p[0], p[1], pos, Vector2i(0, 1), hands, 0, false, false, true, "", 0.0, 0, Vector3.INF, {}, p[3]])
	main.others.take_people(people)
	# What each did in the world, as the list tells it (Team.roster's days, skills, squares), known
	# before an invitation comes (its card says it).
	main.team.take_roster([[2, "Боря", true, true, 9, 21, 4], [3, "Вова", false, true, 3, 8, 0], [4, "Гена", false, true, 14, 30, 6]])
	main.team.take_invites([[4, "Гена"]] if what == "invite" else [], [[5, 90.0]] if what == "panel" else [])
	if what == "panel":
		# The team of four: Боря far to the north-east, Даша dead waiting to come back, Кира gone two hours
		# (Team.view's time away); everyone in the world, however far: Вова free to invite, Гена already
		# asked, Ева in a team of her own, Жора takes invitations only from those near, Зоя free (Team.roster).
		main.team.take_team({"id": 1, "name": "Лесные", "lead": 1, "members": [[1, "Аня", -1, 12, 34, 8],
			[2, "Боря", -1, 9, 21, 4], [6, "Даша", -1, 5, 12, 0], [10, "Кира", 7300, 20, 47, 12]]})
		main.team.take_mates([[2, "Боря", cell + Vector2i(60, -45)]], [[6, "Даша", cell + Vector2i(-20, 8)]])
		main.team.take_roster([[2, "Боря", true, true, 9, 21, 4], [3, "Вова", false, true, 3, 8, 0],
			[5, "Гена", false, true, 14, 30, 6], [6, "Даша", true, true, 5, 12, 0], [7, "Ева", true, true, 31, 52, 16],
			[8, "Жора", false, false, 1, 2, 0], [9, "Зоя", false, true, 7, 15, 2]])
	if what == "chat":
		main.others.speak(2, "Привет! Пойдём к реке рубить деревья?")
		main.others.speak(1, "Пойдём!")


## A duel with Боря for the shots of duels (Duels, DuelBar): his challenge comes ("duel_ask"), the duel
## counts down to its first blow ("duel_count"), or goes on with Боря at a third of his health
## ("duel_fight"; "duel_hurry" in its last seconds, Боря's health low). The duel is the client's copy alone.
func _fake_duel(main: Node, what: String) -> void:
	if what == "duel_film":
		return
	if what == "duel_ask":
		main.duel.take([[2, "Боря"]], [], 0)
	elif what == "duel_count":
		main.duel.take([], [2, "Боря", 2.4, 180.0, 100, 100], 0)
	elif what == "duel_hurry":
		main.duel.take([], [2, "Боря", 0.0, 9.5, 19, 100], 0)
	else:
		main.duel.take([], [2, "Боря", 0.0, 161.0, 34, 100], 0)


## The player's things for a duel's shots (the duel's hotbar shows the bag's weapons and medicine): an
## iron sword in the left hand (the one hand of a phone held upright), the right one bare, a bow with
## arrows, bandages and poultices in the bag.
func _duel_bag(main: Node) -> void:
	var inv = main.host.player.inventory
	for st: Array in [["tools:iron_sword", 1], ["tools:wooden_bow", 1], ["tools:arrow", 12], ["plants:bandage", 5],
			["plants:poultice", 2]]:
		inv.add(st[0], st[1])
	var waited := 0
	while main.character.count("plants:poultice") < 2 and waited < 120:
		await process_frame
		waited += 1
	main.controls.put_in_hand("", 1, false)
	main.controls.put_in_hand("tools:iron_sword", 0, false)
	await process_frame
	while main.player._build != null:
		await process_frame


## Frame `i` of `count` of a duel with Боря filmed at `fps` frames a second (shot `duel_film`; run the shot
## with `--fixed-fps` as many, so the game's time and the duel's own clock, Duel.clock, go together): the
## countdown from 3, «Бой!», blows each way (the bars shake, flash and run down; the loser's turns red), the
## last one ends it as `end` says (shot `duel_end`): "won" beats Боря, «Победа!»; "lost" beats the player,
## «Поражение». The duel is the client's copy alone; the player's health is set on both copies.
func _duel_film(main: Node, i: int, fps: float, count: int, end := "won") -> void:
	var t := i / fps
	var was := (i - 1) / fps
	main.duel.clock = func() -> float: return t
	# The camera keeps still: a camera left alone drifts (CameraRig.IDLE_TIME).
	main.view.wake()
	if i == 0:
		_film_health(main, 100.0)
		main.duel.take([], [2, "Боря", 3.0, 180.0, 100, 100], 0)
	# [second, Боря's health or -1, the player's or -1]; the other way round when the player loses.
	var blows: Array = [[4.3, 84, -1], [4.9, -1, 86], [5.5, 63, -1], [6.1, 41, -1], [6.7, -1, 69], [7.3, 19, -1]]
	if end == "lost":
		blows = blows.map(func(e: Array) -> Array: return [e[0], e[2], e[1]])
	for e: Array in blows:
		if was < e[0] and t >= e[0]:
			if e[2] >= 0:
				_film_health(main, float(e[2]))
			if e[1] >= 0:
				main.duel.take([], [2, "Боря", 0.0, 180.0 - (t - 3.0), int(e[1]), 100], 0)
	if was < 8.0 and t >= 8.0:
		# The duel's end gives the health back as it was before it (Duels._restore).
		_film_health(main, 100.0)
		main.duel.take([], [], 0)
		main.duel.take_over(end)
	if i == count - 1:
		main.duel.clock = Callable()


## The player's health `h` on the server's copy and the client's.
func _film_health(main: Node, h: float) -> void:
	for v in [main.host.player.vitals, main.character.vitals]:
		v.health = h
		v.extra = 0.0


## A trade with Боря for the shots of trading (TradeWindow): the player offers a stack of logs and two of
## the next (picked) and the stone axe, Боря roast meat, an iron axe and red dye, and agrees ("trade_agree": the player agrees, Боря not yet),
## `ask` instead only Боря's asking comes ("trade_ask"). The trade is the client's copy alone.
func _fake_trade(main: Node, what: String) -> void:
	if what == "trade_ask":
		main.trade.take([[2, "Боря"]], [], 0)
		return
	var bag = main.character.inventory
	var mine := []
	var logs := 0
	for i in bag.slots.size():
		var s = bag.slots[i]
		if s != null and s[0] == "resources:log" and logs < 2:
			# One stack whole, two of the next: it is picked, the row of how many shows.
			mine.append([i, int(s[1]) if logs == 0 else 2])
			logs += 1
		if s != null and s[0] == "tools:stone_axe":
			mine.append([i, 1])
	main.trade.take([], [2, "Боря", mine, [["animals:roasted_meat", 3], ["tools:iron_axe", 1, 40], ["plants:dye_red", 2]],
		what == "trade_agree", what != "trade_agree"], 0)
	if main.hud.trade_window != null and mine.size() > 1:
		main.hud.trade_window._chosen = mine[1][0]
		main.hud.trade_window.refresh()


## Land for the shots of territory: a boundary post set down south of the player and
## squares painted round it into a field with a lane out; `painting` turns the marking on.
func _fake_land(main: Node, painting: bool) -> void:
	var who = main.host.player
	var post := Items.with_prop("post")
	who.inventory.add(post, 1)
	main.player.facing = "s"
	main.props.put_from_bag(post)
	var t = main.session.territory
	if t.claims.is_empty():
		push_warning("shot: the boundary post was not set down")
		return
	var claim: Dictionary = t.claims.values()[0]
	var c: Vector2i = claim.sq
	for ring in 4:
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				t.paint(who, c + Vector2i(dx, dz), true)
	for i in 4:
		t.paint(who, c + Vector2i(4 + i, 0), true)
	main.land.set_painting(painting)


## A build of main with a few changes, a newer one out (still asked for with `asks`) and a build run before
## (src/client/net/updates.gd).
func _fake_updates(asks := false) -> void:
	var Protocol := load("res://src/shared/net/protocol.gd")
	var Updates := load("res://src/client/net/updates.gd")
	var line := func(pr: int, day: int, kind: String, en: String, ru: String) -> Dictionary:
		var at := "2026-11-%02dT12:00:00Z" % day
		return {"pr": pr, "date": at.left(10), "merged": at, "kind": kind, "text": ru, "texts": {"ru": ru, "en": en}}
	var mine := [line.call(757, 18, "new", "The Strength skill raises the weight you carry", "Навык «Сила» поднимает переносимый вес"),
		line.call(755, 17, "better", "Wide tall meadows and rare big ears of grass", "Широкие высокие луга и редкие крупные колосья"),
		line.call(754, 16, "new", "Grass is trodden down where someone walks", "Трава приминается там, где ходят"),
		line.call(749, 14, "fix", "Holes under cut slope corners", "Дыры под срезанными углами склонов"),
		line.call(748, 13, "new", "Flat sandy shores level with the sea", "Пологие песчаные берега вровень с морем")]
	Protocol._build_info = {"version": "0.3.757", "commit": "abc1234", "date": "2026-11-18",
		"merged": mine[0].merged, "changes": mine, "weeks": _news_weeks()}
	Updates.latest = {"version": "0.3.760", "merged": "2026-11-20T12:00:00Z", "changes": [
		line.call(760, 20, "new", "A dot on «What's new» when a newer version is out", "Точка на «Что нового», когда вышла новая версия"),
		line.call(759, 19, "fix", "Cacti no longer stop a boat", "Кактусы больше не останавливают лодку")] + mine}
	Updates.before = "2026-11-15T12:00:00Z"
	Updates.before_version = "0.3.749"
	Updates._noted = true
	Updates._asked = true
	Updates._asker = root if asks else null
	if asks:
		Updates.latest = {}


## The weeks of docs/WEEKLY_NEWS.md as tools/build_info.py puts them into a build ("weeks").
func _news_weeks() -> Array:
	var weeks := []
	var lang := ""
	var week := RegEx.create_from_string("^##\\s+(\\d{4}-\\d{2}-\\d{2})\\s*[–-]+\\s*(\\d{4}-\\d{2}-\\d{2})\\s*$")
	for line: String in FileAccess.get_file_as_string("res://docs/WEEKLY_NEWS.md").split("\n"):
		var m := week.search(line)
		if m != null:
			weeks.append({"from": m.get_string(1), "to": m.get_string(2), "texts": {}})
			lang = ""
		elif line.begins_with("### ") and not weeks.is_empty():
			lang = line.substr(4).strip_edges()
			weeks[-1].texts[lang] = ""
		elif line.begins_with("#"):
			lang = ""
		elif lang != "":
			weeks[-1].texts[lang] += line + "\n"
	return weeks


## Removes folder `dir` with everything in it (the own mod of an earlier editor shot).
func _remove_dir(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_remove_dir(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


## Frames go by until `ms` milliseconds have passed (the build mode's holds and taps go by
## the clock, not by frames).
func _wait_ms(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame


func _weather_index(id: String) -> int:
	for i in main.session.clock.WEATHERS.size():
		if main.session.clock.WEATHERS[i].id == id:
			return i
	return 0


## The middle of the nearest spot a puddle stands on after a long rain (puddles 1, the
## patches world.gdshader draws, Grass.ground_patch) over the whole cell, on ground that keeps
## water, 10 to 40 cells from `at`, standing on it; `at` where there is none.
func _puddle_near(at: Vector3) -> Vector3:
	var w = main.world
	var c := Vector3i((at / CELL).floor())
	# Away from the spawn's campfire: none stand in its warmth.
	for r in range(10, 40):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x := c.x + dx
				var z := c.z + dz
				var y: int = w.surface_y(x, z) - 1
				var m: int = w.get_cell(x, y, z)
				if y < 0 or Mat.shader_bits[m] & Mat.DRAINS != 0 or w.water_col(x, z) != 0:
					continue
				var wet := true
				for k in 9:
					var p := Vector2(x + 0.5 * (k % 3), z + 0.5 * (k / 3)) * CELL
					if Grass.ground_patch(p * 2.2, 17.0) < 0.8:
						wet = false
						break
				if wet:
					return Vector3(x + 0.5, y + 1, z + 0.5) * CELL
	return at


## Puts the sparrows round the player, every third in the air and every third in a
## crown when there is a tree near, and holds them there until the shot is taken.
## One of every species on the land in rows before the player, walking (its second
## frame), or, for `water`, every swimmer in the water near the player; a species
## with tints once in each of them.
func _place_zoo(water: bool) -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	var kinds: Array = []
	for kind in AiRules.SPECIES:
		if kind != AiRules.HUMAN and AiRules.SPECIES[kind].swims == water:
			for t in maxi(1, AiRules.SPECIES[kind].tints.size()):
				kinds.append([kind, t])
	for c in life.animals:
		c.pos = p + Vector3(60.0, 0.0, 60.0)
		c.target = c.pos
		c.think = 100.0
	var spots: Array[Vector3] = []
	if water:
		# The water cells nearest the player, two cells apart.
		var cells: Array[Vector3] = []
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var at := p + Vector3(dx, 0.0, dz) * CELL
				var y: float = life.water_top(at.x, at.z)
				if y > 0.0 and dx % 2 == 0 and dz % 2 == 0:
					cells.append(Vector3(at.x, y - life.DIP * CELL, at.z))
		cells.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(p) < b.distance_to(p))
		spots = cells
	else:
		for i in kinds.size():
			var at := p + Vector3(-4.5 + (i % 5) * 2.2, 0.0, -1.2 + (i / 5) * 2.0)
			spots.append(Vector3(at.x, life.ground(at.x, at.z), at.z))
	var i := 0
	for kt in kinds:
		if i >= spots.size():
			break
		var c = life._add(kt[0], spots[i])
		c.tint = kt[1]
		c.think = 100.0
		c.facing = 1.0 if i % 2 == 0 else -1.0
		c.moving = true
		c.left = i % 2 == 0
		i += 1
	main.creatures._process(0.0)
	main.creatures.set_process(false)


## Fish of species `kinds` in the deep water nearest the player, at depths from just
## under the surface down to Wildlife.DEEPEST, the deeper the farther in a row (each held there).
func _place_depths(kinds: Array) -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	for c in life.animals:
		c.pos = p + Vector3(60.0, 0.0, 60.0)
		c.target = c.pos
		c.think = 100.0
	# Water cells deep enough for the deepest, two cells apart, nearest first.
	var cells: Array[Vector3] = []
	for dz in range(-20, 21, 2):
		for dx in range(-20, 21, 2):
			var at := p + Vector3(dx, 0.0, dz) * CELL
			if maxf(life.water_top(at.x, at.z), life.under_ice(at.x, at.z)) > 0.0 \
					and life.water_room(at.x, at.z) > (life.DEEPEST + life.BED_GAP) * CELL:
				cells.append(at)
	cells.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(p) < b.distance_to(p))
	var steps := 4
	for i in mini(cells.size(), kinds.size() * steps):
		var at: Vector3 = cells[i]
		var dip: float = lerpf(life.DIP, life.DEEPEST, float(i % steps) / (steps - 1)) * CELL
		at.y = maxf(life.water_top(at.x, at.z), life.under_ice(at.x, at.z)) - dip
		var c = life._add(kinds[i / steps], at)
		c.think = 100.0
		c.dip = dip
		c.dip_to = dip
		c.facing = 1.0 if i % 2 == 0 else -1.0
	# The drawn fish are the client's copies: held where they are once they come.
	for f in 10:
		await process_frame
	main.creatures.set_process(false)


## Holes in the ice of the frozen water nearest the player (Ice): an open one over the
## first fish of _place_depths, a crusted one by it, and a campfire on the ice farther on.
## Returns the fires set down.
func _place_ice_holes() -> Array:
	var life = main.session.wildlife
	var w = main.world
	var p: Vector3 = main.player.position
	# The deep frozen cells of _place_depths, nearest first: the first fish is under cols[0].
	var cols: Array[Vector2i] = []
	for dz in range(-20, 21, 2):
		for dx in range(-20, 21, 2):
			var at := p + Vector3(dx, 0.0, dz) * CELL
			if life.under_ice(at.x, at.z) > 0.0 and life.water_room(at.x, at.z) > (life.DEEPEST + life.BED_GAP) * CELL:
				cols.append(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))
	var fires := []
	if cols.is_empty():
		return fires
	cols.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a).distance_to(Vector2(p.x, p.z) / CELL) < Vector2(b).distance_to(Vector2(p.x, p.z) / CELL))
	w.ice_holes[cols[0]] = main.session.clock.now()
	w.ice_holes[cols[0] + Vector2i(-3, 1)] = -1.0
	var fire := cols[mini(cols.size() - 1, 5)] + Vector2i(1, 1)
	var y: int = w.surface_y(fire.x, fire.y)
	if y > 0:
		fires.append(main.session.placed.put(main.session.placed.CAMPFIRE, Vector3i(fire.x, y, fire.y)))
	main.session.ice.changed.emit()
	return fires


## Three open holes cut in the nearest frozen water at least 3 cells deep within 30 cells (a
## torn patch), the player put on the ice 3 cells north of them (the holes toward the camera).
func _by_open_hole() -> void:
	var w = main.world
	var p: Vector3 = main.player.position / CELL
	var best := Vector2i(1 << 20, 0)
	for dz in range(-30, 31):
		for dx in range(-30, 31):
			var c := Vector2i(floori(p.x) + dx, floori(p.z) + dz)
			if Vector2(c - Vector2i(floori(p.x), floori(p.z))).length() >= Vector2(best - Vector2i(floori(p.x), floori(p.z))).length():
				continue
			var ok := true
			for k: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -3), Vector2i(1, -3)]:
				var bits: int = w.water_col(c.x + k.x, c.y + k.y)
				var top: int = w.top_level(bits) if bits != 0 else -1
				if bits == 0 or not w.frozen_at(c.x + k.x, c.y + k.y) or top < 2 or not (bits & (1 << (top - 2))):
					ok = false
					break
			if ok:
				best = c
	if best.x == 1 << 20:
		return
	var now: float = main.session.clock.now()
	for k: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
		w.ice_holes[best + k] = now
	var y: int = w.surface_y(best.x, best.y - 3)
	main.player.position = Vector3(best.x + 0.5, y, best.y - 3 + 0.5) * CELL
	main.chunks.build_around()
	main.session.ice.changed.emit()


## The player set back on the ice over the column it was put on (a lake's column is open water until the shot's
## winter has come), with open holes cut in the ice at `holes` [[x, z], ...] cells off it.
func _on_ice(holes: Array) -> void:
	var w = main.world
	var col := Vector2i(floori(main.player.position.x / CELL), floori(main.player.position.z / CELL))
	for h: Array in holes:
		w.ice_holes[col + Vector2i(int(h[0]), int(h[1]))] = main.session.clock.now()
	main.player.position.y = w.surface_y(col.x, col.y) * CELL
	main.chunks.build_around()
	main.session.ice.changed.emit()


## The player put on the nearest column of thin ice (WorldCells.thin_ice) within 40 cells,
## facing the camera; `break_it` breaks it under the feet (Ice.break_at), as standing on it
## too long does.
func _to_thin_ice(break_it: bool, deep := 0) -> void:
	var w = main.world
	var p: Vector3 = main.player.position / CELL
	var best := Vector2i.ZERO
	var near := INF
	for dz in range(-40, 41):
		for dx in range(-40, 41):
			var c := Vector2i(floori(p.x) + dx, floori(p.z) + dz)
			# Thin ice with thin ice round it, so the hole is a few cells wide.
			# `deep`: at least that many levels of water under the ice (one falling through swims, not wades).
			if w.thin_ice(c.x, c.y) and w.thin_ice(c.x + 1, c.y) and w.thin_ice(c.x, c.y + 1) and Vector2(dx, dz).length() < near \
					and _water_depth(c) >= deep:
				near = Vector2(dx, dz).length()
				best = c
	if near == INF:
		push_warning("no thin ice near the player")
		return
	var top: int = w.top_level(w.water_col(best.x, best.y))
	main.player.position = Vector3(best.x + 0.5, top + 1, best.y + 0.5) * CELL
	if break_it:
		main.session.ice.break_at(best)


## The levels of water from the top down at column `c`, none under it counted after a gap.
func _water_depth(c: Vector2i) -> int:
	var bits: int = main.world.water_col(c.x, c.y)
	var top: int = main.world.top_level(bits)
	var n := 0
	while top - n >= 0 and (bits >> (top - n)) & 1 == 1:
		n += 1
	return n


## Animals `kinds` ([species, frame, height above the ground, view]) in a row before
## the player, far enough apart for their sun shadows, each held in that frame (a flyer
## in the air when its height is above 0), for checking the shadows match the drawings;
## a fifth, Vector2(east, south) in world units from the player, puts one there instead.
func _place_shadow_zoo(kinds: Array) -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	for c in life.animals:
		c.pos = p + Vector3(60.0, 0.0, 60.0)
		c.target = c.pos
		c.think = 100.0
	var put := []
	for i in kinds.size():
		var k: Array = kinds[i]
		var at := p + Vector3(-5.0 + (i % 5) * 2.5, 0.0, -2.0 + (i / 5) * 3.0)
		if k.size() > 4:
			at = p + Vector3(k[4].x, 0.0, k[4].y)
		at.y = life.ground(at.x, at.z) + k[2]
		var c = life._add(k[0], at)
		c.think = 100.0
		c.facing = 1.0
		c.flying = k[2] > 0.0
		put.append(c)
	# The drawn animals are the client's copies: held in their frames once they come.
	for f in 30:
		await process_frame
	main.creatures.set_process(false)
	for look in main.creatures._shown:
		for i in put.size():
			var c = put[i]
			if look.animal.kind == c.kind and Vector2(look.animal.pos.x - c.pos.x, look.animal.pos.z - c.pos.z).length() < 0.3:
				var shown: int = kinds[i][3] * main.creatures.looks[c.kind].frames + kinds[i][1]
				look.sprite.material_override = main.creatures.looks[c.kind].material(look.animal.tint, shown)
				look.sprite.position = PixelView.snap(c.pos)


## A trap two cells north-east of the player with a carrot in it and a hare walking up to
## it, another trap beside it with a hare caught (the shot puts a caught hare in the hand).
func _place_trap() -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	for c in life.animals:
		c.pos = p + Vector3(60.0, 0.0, 60.0)
		c.target = c.pos
		c.think = 100.0
	var gx := floori(p.x / CELL) + 1
	var gz := floori(p.z / CELL) - 2
	var cell := Vector3i(gx, floori(life.ground((gx + 0.5) * CELL, (gz + 0.5) * CELL) / CELL + 0.01), gz)
	# Bare earth round the traps, so the grass hides nothing.
	for dz in range(-2, 5):
		for dx in range(-5, 4):
			var x := gx + dx
			var z := gz + dz
			var y := floori(life.ground((x + 0.5) * CELL, (z + 0.5) * CELL) / CELL + 0.01) - 1
			if main.world.get_cell(x, y, z) == main.Mat.GRASS:
				main.world.set_cell(x, y, z, main.Mat.DIRT)
	for dx in range(-8, 9, 8):
		main.chunks.on_cell_changed(cell + Vector3i(dx, -1, 0))
	var trap: Dictionary = main.session.placed.put("tools:trap", cell)
	trap.items.add("plants:carrot", 1)
	var full: Dictionary = main.session.placed.put("tools:trap", cell + Vector3i(-3, 0, 0))
	full.items.add("tools:live_rabbit", 1)
	var at := (Vector3(cell) + Vector3(2.4, 0.0, 0.7)) * CELL
	var hare = life._add("animals:rabbit", Vector3(at.x, life.ground(at.x, at.z), at.z))
	hare.think = 100.0
	hare.facing = -1.0
	hare.moving = true
	main.creatures._process(0.0)
	main.creatures.set_process(false)


func _place_birds() -> void:
	var life = main.session.wildlife
	var p: Vector3 = main.player.position
	var i := 0
	for c in life.animals:
		if c.kind != "animals:sparrow":
			continue
		c.pos = p + Vector3(-3.0 + (i % 5) * 1.4, 0.0, -2.5 + (i / 5) * 1.2)
		c.pos.y = life.ground(c.pos.x, c.pos.z)
		c.flying = false
		c.perched = false
		c.target = c.pos
		var tree: Variant = life._tree_spot(AiRules.SPECIES[c.kind], p, 7.0) if i % 3 == 2 else null
		if i % 3 == 1:
			c.pos.y = life._canopy(c.pos.x, c.pos.z) + 1.0 + (i % 4) * 0.5
			c.flying = true
			c.target = c.pos + Vector3(5.0, 0.0, 0.0)
		elif tree != null:
			c.pos = tree
			c.perched = true
			c.target = c.pos
		c.facing = 1.0 if i % 2 == 0 else -1.0
		c.think = 100.0
		i += 1
	main.creatures._process(0.0)
	main.creatures.set_process(false)


## On the server a shot started: `host_players` come in (accounts with no game behind them), the ones of
## `host_away` were let cheat and are gone; the first two have fought each other with `host_fights`; then the commands of
## its host, `host_commands`.
func _people_of_host(shot: Dictionary) -> void:
	var net = main.link.hosted.server
	for n: String in shot.get("host_players", []):
		var a = net.add_bot(n)
		a.bot = false
		# Never taken for one whose connection was lost (Server.tick).
		a.left_at = INF
	for n: String in shot.get("host_away", []):
		net.access.cheaters["h:" + n] = n
	if shot.get("host_fights", false):
		_fill_fights(main.link.hosted.session.fight_log, net.players())
	for line: String in shot.get("host_commands", []):
		main.link.hosted.command(line)


## A journal of fights (FightLog) for the tab «Бои»: the first of accounts `people` killed the second three times in a row,
## another who is gone fell in a fight with them; the numbers of that one are out of the ordinary.
func _fill_fights(kept, people: Array) -> void:
	var now: int = kept.unix()
	var a: Array = [people[0].id, people[0].name]
	var b: Array = [people[1].id, people[1].name]
	var gone := [90, "Сергей_2008"]
	for r: Array in [[a, 4, 1, 41, 14, 3, 1, 90.0, 19000.0], [b, 0, 3, 12, 14, 2, 0, 60.0, 15000.0], [gone, 1, 1, 27, 2, 214, 38, 900.0, 8300.0]]:
		for i in kept.COUNTS.size():
			kept.note(r[0][0], r[0][1], kept.COUNTS[i], r[1 + i])
		kept.note(r[0][0], r[0][1], "work", r[7])
		kept.note(r[0][0], r[0][1], "time", r[8])
	for d: Array in [[90000, gone, a, "tools:iron_sword", "", "Лесные", 1, 0], [4000, a, gone, "tools:wooden_bow", "fall", "", 1, 0],
			[1500, a, b, "tools:copper_sword", "", b[1], 1, 0], [1140, a, b, "", "", b[1], 2, 360], [780, a, b, "tools:copper_sword", "", "", 3, 720]]:
		kept.deaths.append({"at": now - d[0], "by": d[1][0], "who": d[1][1], "to": d[2][0], "whom": d[2][1], "item": d[3], "cause": d[4],
			"x": 120 + d[0] % 90, "z": -40, "land": d[5], "n": d[6], "from": now - d[0] - d[7]})


## As if on a server (shot key `on_server`): "host" of one made here for real (its players and commands as
## `_people_of_host` has them), in the developer mode; "let" a guest it lets cheat, "refused" one in the
## developer mode it does not.
func _as_on_server(shot: Dictionary) -> void:
	main.link.join_url = "ws://shot"
	main.settings.testing_unlocked = shot.on_server != "let"
	if shot.on_server == "host":
		main.link.hosted = main.LocalHost.host({"title": "Дача", "port": 7799, "max_players": 8,
			"password": "", "world": "", "seed_value": main.world_seed, "settings": main.world_options}, root)
		for i in 3:
			await process_frame
		_people_of_host(shot)
	main.link.may_cheat = shot.on_server != "refused"
	main.hud.show_testing()
	if shot.on_server == "let" and not shot.get("menu", false):
		# The server's word comes up in the chat.
		main.hud.hear(0, "", "[you_may_cheat_here]", false)
		await create_timer(1.0).timeout


## The server of a shot stopped (`main_menu` "host-running", `on_server` "host").
func _stop_host() -> void:
	if main.link.hosted != null:
		main.link.hosted.command("stop")
		main.link.hosted.queue_free()
		main.link.hosted = null
