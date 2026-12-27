extends "res://tests/unit/test_case.gd"
## The biomes the player has been in (KnownBiomes), those a new world may be started in: kept on the device, what another
## game of it or another device's file of saves adds; the maps of the worlds played before the game kept them, looked
## through once (MapBiomes); what the settings of a new world and the page «Старт» make of them.

const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const MapBiomes := preload("res://src/client/ui/map/map_biomes.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const StartPage := preload("res://src/client/ui/menu/start_page.gd")

const FILE := "user://test_known_biomes.json"
const SAVES := "user://test_known_biomes_saves"
## A world whose first region has more than one biome to start in.
const SEED := 73757


func run() -> void:
	var was := [KnownBiomes.path, WorldStore.root]
	KnownBiomes.path = FILE
	WorldStore.root = SAVES
	for test: Callable in [_test_kept, _test_spoiled, _test_old_maps, _test_every_biome_known, _test_joined, _test_start]:
		_nothing_kept()
		test.call()
	_nothing_kept()
	KnownBiomes.path = was[0]
	WorldStore.root = was[1]


## A device the game has not kept a biome on yet, no world saved.
func _nothing_kept() -> void:
	DirAccess.remove_absolute(FILE)
	WorldStore.erase_dir(SAVES)
	KnownBiomes.forget()


func _number(id: String) -> int:
	return Biomes.number_of("biomes:" + id)


func _test_kept() -> void:
	_check(KnownBiomes.opens(0) and not KnownBiomes.opens(_number("beach")), "at first only the usual start is open")
	KnownBiomes.visit(-1)
	KnownBiomes.visit(Biomes.NONE)
	_check(not FileAccess.file_exists(FILE), "land of no biome is nothing to keep")
	KnownBiomes.visit(Biomes.index("biomes:beach"))
	_check(KnownBiomes.has("biomes:beach") and KnownBiomes.opens(_number("beach")) and not KnownBiomes.opens(_number("taiga")),
		"the biome the player stands in is known, no other")
	KnownBiomes.forget()
	_check(KnownBiomes.has("biomes:beach"), "the next game knows it")
	# Another game of this device (a second window) found the taiga meanwhile.
	WorldStore.write_json_at(FILE, {"been": ["biomes:beach", "biomes:taiga"], "old": []})
	KnownBiomes.visit(Biomes.index("biomes:swamp"))
	KnownBiomes.forget()
	_check(["beach", "taiga", "swamp"].all(func(id: String) -> bool: return KnownBiomes.has("biomes:" + id)),
		"what another game found meanwhile stays")
	_check(not KnownBiomes.add(["biomes:swamp", ""]) and KnownBiomes.add(["biomes:swamp", "biomes:forest"]), "only what is new is news")


func _test_spoiled() -> void:
	WorldStore.write_json_at(FILE, {"been": [1, "", "x".repeat(1000), ["biomes:taiga"], "biomes:beach"], "old": "all"})
	_check(KnownBiomes.has("biomes:beach") and KnownBiomes._read().been.size() == 1 and KnownBiomes.old().is_empty(),
		"of a file spoiled only names are read")
	_write_file(FILE, "{")
	KnownBiomes.forget()
	_check(not KnownBiomes.has("biomes:beach") and KnownBiomes.opens(0), "a file cut off holds nothing")


## A world as a new game makes it, saved in a folder of its own; the biomes in the middles of the chunks of its region
## (0, 0) in rows `own` (seen by the player) and `passed` (a teammate's piece of the map).
func _save_world(folder: String, seed_value: int, own: Array, passed := []) -> void:
	var settings := {}
	for k: String in WorldGen.DEFAULT_SETTINGS:
		settings[k] = Settings.DEFAULTS.get("world_" + k, WorldGen.DEFAULT_SETTINGS[k])
	WorldStore.write_json_at("%s/%s/%s" % [SAVES, folder, WorldStore.WORLD], {"format": WorldStore.FORMAT, "seed": seed_value,
		"settings": settings, "mods": Mods.all(), "saved": "2026-12-01T10:00:00"})
	var map := Image.create_empty(Minimap.REGION_PX, Minimap.REGION_PX, false, Image.FORMAT_RGBA8)
	for rows: Array in [[own, 255], [passed, Minimap.PALE]]:
		for z: int in rows[0]:
			map.fill_rect(Rect2i(0, z * Minimap.CHUNK_PX, Minimap.REGION_PX, Minimap.CHUNK_PX), Color8(90, 120, 60, rows[1]))
	WorldStore.new("%s/%s" % [SAVES, folder]).write_map(Vector2i.ZERO, map.get_data())


## The biomes the generator of such a world lays in the middles of the chunks of rows `rows` of its region (0, 0).
func _biomes_there(folder: String, rows: Array) -> Array:
	var meta := WorldStore.read_world("%s/%s" % [SAVES, folder]).meta as Dictionary
	var gen := WorldGen.new(int(meta.seed), 48, WorldStore.settings_of(meta), false)
	var out := {}
	for z: int in rows:
		for x in Minimap.REGION:
			out[Biomes.of(gen.biome_of(x * WorldData.CHUNK + WorldData.CHUNK / 2, z * WorldData.CHUNK + WorldData.CHUNK / 2)).id] = true
	return out.keys()


## Looks through the maps to the end; how many steps it took.
func _look() -> int:
	var maps := MapBiomes.new()
	var steps := 0
	while not maps.done() and steps < 10000:
		maps.step()
		steps += 1
	return steps


func _test_old_maps() -> void:
	var own := [0, 1, 14, 15, 30, 31]
	var passed := range(4, 12)
	_save_world("1-old", SEED, own, passed)
	_save_world("2-older", SEED + 1, [])
	_save_world("demo", WorldStore.DEMO_SEED, [3])
	DirAccess.make_dir_recursive_absolute(SAVES + "/no-world")
	var tables := Biomes.tables()
	_check(KnownBiomes.old().size() == 4, "every world saved before is one to look through")
	_check(_look() > 0 and Biomes.tables() == tables, "they are looked through, the game's own biomes left as they were")
	var there := _biomes_there("1-old", own)
	var known: Array = KnownBiomes._read().been
	there.sort()
	known.sort()
	_check(known == there and there.size() > 1, "the biomes the player saw are known, not those a teammate's map showed: %s, there are %s" % [known, there])
	KnownBiomes.forget()
	_check(KnownBiomes.old().is_empty() and _look() == 0, "no world is looked through twice")
	# A world of the game that keeps the biomes itself is not looked through: only where the player stood counts.
	_save_world("3-new", SEED + 2, [0])
	_check(KnownBiomes.old().is_empty(), "a world begun since is not an old one")
	# Left in the middle, the look goes on the next time.
	_nothing_kept()
	_save_world("1-old", SEED, own, passed)
	var left := MapBiomes.new()
	left.step()
	if not left.done():
		_check(KnownBiomes.old() == ["1-old"], "a world not looked through to its end is still an old one")
	_look()
	known = KnownBiomes._read().been
	known.sort()
	_check(known == there and KnownBiomes.old().is_empty(), "looked through to the end the next time")


func _test_every_biome_known() -> void:
	_save_world("1-old", SEED, [0])
	KnownBiomes.add(Content.records_of("biomes", Mods.all()).filter(func(r: Dictionary) -> bool:
		return r.start != "" and not r.spawn).map(func(r: Dictionary) -> String: return r.id))
	_check(KnownBiomes.old() == ["1-old"] and MapBiomes.new().done() and KnownBiomes.old().is_empty(),
		"with every start open the maps have nothing to tell")


## The files of saves (SavesFile) of a game that kept the biomes and of one that did not.
func _test_joined() -> void:
	DirAccess.make_dir_recursive_absolute(SAVES + "/of-here")
	DirAccess.make_dir_recursive_absolute(SAVES + "/came")
	var taken := func(bytes: String, came: Array) -> Dictionary:
		return JSON.parse_string(KnownBiomes.joined(FILE, SAVES, bytes.to_utf8_buffer(), came).get_string_from_utf8())
	var theirs := JSON.stringify({"been": ["biomes:taiga", "biomes:beach"], "old": ["came", "left-there"]})
	var got: Dictionary = taken.call(theirs, ["came"])
	_check(got.been == ["biomes:taiga", "biomes:beach"] and got.old == ["of-here", "came"],
		"to a device that kept no biomes: theirs, and the worlds of both to look through: %s" % got)
	WorldStore.write_json_at(FILE, {"been": ["biomes:beach", "biomes:swamp"], "old": ["came"]})
	got = taken.call(JSON.stringify({"been": ["biomes:taiga", "biomes:beach"], "old": []}), ["came"])
	_check(got.been == ["biomes:beach", "biomes:swamp", "biomes:taiga"] and got.old.is_empty(),
		"beside those of here, a world taken in as old as its own device says: %s" % got)
	got = taken.call("", ["came", "came-too"])
	_check(got.been == ["biomes:beach", "biomes:swamp"] and got.old == ["came", "came-too"],
		"a file of saves without them: the maps of its worlds are looked through: %s" % got)


## What a new world starts in, and what the page «Старт» offers.
func _test_start() -> void:
	var settings = Settings.new(null)
	settings.values.world_start = _number("taiga")
	_check(KnownBiomes.start(settings) == 0 and settings.world_options().start == 0, "a biome chosen that the player has not been in is no start")
	var all := StartPage.biomes_of(settings.world_mods())
	var shown := StartPage.opened(all)
	_check(all.size() > 2 and shown.size() == 1 and shown[0][1] == 0, "a newcomer is offered the usual start alone")
	KnownBiomes.visit(Biomes.index("biomes:taiga"))
	shown = StartPage.opened(all)
	_check(KnownBiomes.start(settings) == _number("taiga") and settings.world_options().start == _number("taiga") and shown.size() == 2,
		"once they were there it is the start, and one of the page's")
	settings.values.world_mods_off = "biomes/taiga"
	_check(KnownBiomes.start(settings) == 0, "but not while its mod is off")
