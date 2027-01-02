extends "res://tests/unit/test_case.gd"
## The copies kept of a world (WorldBackups, 2п item 3, decision 227; single player's, WorldCopies, 454): when one is due, what is in it, the oldest
## going, a copying cut off, the world going back to one, also where the process stopped in the middle (WorldStore.mend); the
## settings and commands about them and their page in the server's window.

const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const WorldCopies := preload("res://src/client/common/world_copies.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const Config := preload("res://src/server/config.gd")
const Server := preload("res://src/server/server.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const BackupsPage := preload("res://src/client/ui/server/backups_page.gd")

const DIR := "user://test_saves/world_backups"
const HOUR := 3600


func run() -> void:
	_test_due()
	_test_copy()
	_test_back()
	_test_cut_off()
	_test_single_player()
	_test_settings()
	_test_commands()
	_test_page()
	WorldStore.erase_dir(DIR)


## A world on the disk with `chunks`, played `ran` seconds; its world.json.
func _world(chunks: Array, ran := 100.0, day := 3) -> Dictionary:
	for part in ["chunks", "players", "map"]:
		WorldStore.erase_dir(DIR + "/" + part)
	var meta := {"format": WorldStore.FORMAT, "seed": 5, "mods": [], "saved": "2026-12-26T10:00:00", "sky": {"day": day, "ran": ran}}
	WorldStore.write_json_at(DIR + "/" + WorldStore.WORLD, meta)
	WorldStore.write_json_at(DIR + "/players/ann.json", {"id": 1, "day": day})
	WorldStore.write_json_at(DIR + "/map/marks.json", {"day": day})
	WorldStore.write_json_at(DIR + "/" + WorldStore.ACCESS, {"banned_names": ["day %d" % day]})
	DirAccess.make_dir_recursive_absolute(DIR + "/chunks")
	for c: String in chunks:
		WorldStore.write_bytes_beside("%s/chunks/%s.bin" % [DIR, c], c.to_utf8_buffer())
		DirAccess.rename_absolute("%s/chunks/%s.bin.tmp" % [DIR, c], "%s/chunks/%s.bin" % [DIR, c])
	return meta


func _made(b: WorldBackups, meta: Dictionary) -> void:
	b.begin(meta)
	while b.copying():
		OS.delay_msec(1)
		b.update()


func _test_due() -> void:
	WorldStore.erase_dir(DIR)
	var b := WorldBackups.new(DIR)
	var now := 1000 * HOUR
	_check(b.due(5.0, now), "a world played before and never copied is copied at once")
	b.list = [{"name": "x", "at": now - 23 * HOUR, "why": "planned", "day": 1, "ran": 5.0, "size": 1}]
	_check(not b.due(9.0, now) and b.due(9.0, now + HOUR), "then once a day")
	_check(not b.due(5.0, now + 50 * HOUR), "but not while nobody has been in the world since")
	_check(b.due(9.0, now - 30 * HOUR), "a clock put back stops nothing")
	b.every = WorldBackups.OFF
	_check(not b.due(9.0, now + 50 * HOUR), "none by themselves when they are off")
	b.every = WorldBackups.AT_START
	_check(b.due(9.0, now), "one as the server starts")
	b.list[0].at = now - 60
	_check(not b.due(9.0, now), "not again and again where it crashes right after")
	b.list[0].at = now - 5 * HOUR
	b.wants(5.0)
	_check(not b.due(9.0, now), "and none later on")
	var fresh := WorldBackups.new(DIR, true)
	_check(not fresh.wants(1.0) and not fresh.busy() and fresh.ask() and fresh.wants(1.0) and not fresh.ask(), "a new world waits its hours, unless the host asks")


func _test_copy() -> void:
	WorldStore.erase_dir(DIR)
	var meta := _world(["0_0", "1_-2"])
	var b := WorldBackups.new(DIR)
	b.keep = 2
	_made(b, meta)
	_check(b.list.size() == 1 and not b.busy() and b.list[0].day == 3 and b.list[0].size > 0, "a copy is made: %s" % [b.list])
	var at: String = "%s/backups/%s" % [DIR, b.list[0].name]
	_check(FileAccess.get_file_as_bytes(at + "/chunks/1_-2.bin") == FileAccess.get_file_as_bytes(DIR + "/chunks/1_-2.bin") and FileAccess.file_exists(at + "/players/ann.json")
		and FileAccess.file_exists(at + "/access.json") and not DirAccess.dir_exists_absolute(at + "/map"), "with the world's files, not the player's map")
	var first: String = b.list[0].name
	b.wanted = WorldBackups.ASKED
	_made(b, meta)
	_made(b, meta)
	_check(b.list.size() == 2 and not DirAccess.dir_exists_absolute(at) and b.list[1].why == "asked", "the oldest goes when there are more than are kept: %s" % [b.list])
	_check(WorldBackups.listed(DIR) == b.list and b.find("1") == b.list[0].name and b.find(b.list[1].name) == b.list[1].name
		and b.find("3") == "" and b.find("0") == "" and b.find(first) == "" and b.find("../x") == "", "they are read again as they are, and named by number or name")
	_check(not SavesFile.listed("user://test_saves", "").any(func(f: Array) -> bool: return f[0].contains("backups"))
		and SavesFile._is_copy("w/backups/x/world.json") and not SavesFile._is_copy("backups/world.json"), "the export of the saves leaves them at home")
	DirAccess.make_dir_recursive_absolute(DIR + "/backups/2026-01-01_00-00-00.tmp/chunks")
	b.begin(meta)
	b.stop()
	_check(not b.copying() and WorldBackups.listed(DIR).size() <= 2 and DirAccess.get_directories_at(DIR + "/backups").size() == WorldBackups.listed(DIR).size(),
		"one cut off leaves nothing half made: %s" % [DirAccess.get_directories_at(DIR + "/backups")])


func _test_back() -> void:
	WorldStore.erase_dir(DIR)
	var b := WorldBackups.new(DIR)
	_made(b, _world(["0_0", "1_1"]))
	_world(["0_0", "5_5"], 900.0, 8)
	WorldStore.write_json_at(DIR + "/" + WorldStore.BACKUP, {"seed": 1})
	WorldStore.write_json_at(DIR + "/" + WorldStore.SUMMARY, {"seed": 1})
	_check(b.restore(b.list[0].name), "the world goes back")
	_check(int(WorldStore.read_world(DIR).meta.sky.day) == 3 and Array(DirAccess.get_files_at(DIR + "/chunks")) == ["0_0.bin", "1_1.bin"]
		and int(WorldStore.read_json_at(DIR + "/players/ann.json").day) == 3, "the chunks changed since are as they were, the players too")
	_check(WorldStore.read_json_at(DIR + "/access.json").banned_names == ["day 8"] and int(WorldStore.read_json_at(DIR + "/map/marks.json").day) == 8,
		"who was banned since stays so, and the map explored")
	_check(not FileAccess.file_exists(DIR + "/" + WorldStore.BACKUP) and not FileAccess.file_exists(DIR + "/" + WorldStore.SUMMARY)
		and not DirAccess.dir_exists_absolute(DIR + "/" + WorldStore.RESTORED) and b.list.size() == 1, "nothing of the world before is left to be opened instead")
	DirAccess.remove_absolute("%s/backups/%s/world.json" % [DIR, b.list[0].name])
	_check(not b.restore(b.list[0].name) and int(WorldStore.read_world(DIR).meta.sky.day) == 3, "a copy with no world in it changes nothing")


## The process stopped as the files were taking their places: whoever opens the world next ends it.
func _test_cut_off() -> void:
	WorldStore.erase_dir(DIR)
	_world(["7_7"], 900.0, 8)
	var stage := DIR + "/" + WorldStore.RESTORED
	DirAccess.make_dir_recursive_absolute(stage + "/chunks")
	WorldStore.write_json_at(stage + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 5, "sky": {"day": 2}})
	_check(int(WorldStore.new(DIR).open_world().meta.sky.day) == 8, "one not laid out whole is left alone")
	WorldStore.write_json_at(stage + "/" + WorldStore.READY, {})
	# The players' records were moved already.
	var store := WorldStore.new(DIR)
	_check(int(store.open_world().meta.sky.day) == 2 and store.chunk_count() == 0 and FileAccess.file_exists(DIR + "/players/ann.json")
		and not DirAccess.dir_exists_absolute(stage), "a whole one takes its place as the world is opened")


## Single player's copies (WorldCopies) beside a server's, made a few files at a time where there are no threads, and the one
## made before the whole folder is another world's.
func _test_single_player() -> void:
	WorldStore.erase_dir(DIR)
	var server := WorldBackups.new(DIR)
	_made(server, _world(["0_0"]))
	_made(server, _world(["0_0"]))
	TableLock.threads_off = true
	var b := WorldCopies.of(DIR)
	_check(b.keep == WorldCopies.KEPT and b.list.size() == 2, "it knows of the server's")
	b.keep = 1
	b.begin(_world(["0_0", "1_1"], 200.0, 4))
	_check(b.copying(), "with no thread it goes on a few files at a time")
	while b.copying():
		b.update()
	_check(b.made() and b.list.size() == 3 and b.list[0].game and WorldBackups.listed(DIR) == b.list, "a copy is made: %s" % [b.list])
	b.begin(_world(["0_0", "1_1"], 300.0, 5))
	b.stop()
	_check(not b.copying() and not b.made() and WorldBackups.listed(DIR).size() == 3, "one cut off leaves nothing")
	TableLock.threads_off = false
	_check(WorldCopies.before_now(DIR, WorldBackups.ANEW), "a world is copied before another takes its folder")
	var list := WorldBackups.listed(DIR)
	_check(list.size() == 4 and list[0].why == "anew" and list[0].game and list.filter(func(c: Dictionary) -> bool: return not c.game).size() == 2,
		"neither kind pushes out the other's: %s" % [list])
	WorldStore.clear_dir(DIR)
	_check(DirAccess.get_files_at(DIR).is_empty() and Array(DirAccess.get_directories_at(DIR)) == [WorldStore.BACKUPS], "the folder is cleared but for the copies")
	_check(WorldCopies.before_now(DIR, WorldBackups.FILE) and WorldBackups.listed(DIR).size() == 4, "a folder with no world in it is no copy, and no loss")
	_check(b.restore(list[0].name) and int(WorldStore.read_json_at(DIR + "/map/marks.json").day) == 5 and int(WorldStore.read_world(DIR).meta.sky.day) == 5,
		"it comes back with the map explored")
	b = WorldCopies.of(DIR)
	b.keep = 1
	b.trim()
	_check(WorldBackups.listed(DIR) == b.list and b.list.size() == 3 and b.list[0].why == "anew", "those past what is kept go")


func _test_settings() -> void:
	var c := Config.new()
	_check(c.backup_every == 24.0 and c.backup_keep == 7 and c.shown().backup_every == 24.0, "once a day, seven kept")
	c.take_args(PackedStringArray(["--backup-every", "start", "--backup-keep", "900", "--restore", "2"]))
	_check(c.backup_every == 0.0 and c.backup_keep == 100 and c.restore == "2", "the command line says otherwise")
	c.take_args(PackedStringArray(["--backup-every", "off"]))
	_check(c.backup_every == -1.0 and Config._hours(0.001) == 0.25 and Config._hours(NAN) == 24.0, "off, and no copying without end")
	var path := DIR + "/server.cfg"
	c.backup_every = 6.0
	c.write(path)
	var again := Config.new()
	again.read(path)
	_check(again.backup_every == 6.0 and again.backup_keep == 100 and again.restore == "", "the file keeps them, and never the way back")


func _test_commands() -> void:
	var net := Server.new(null, Config.new(), {})
	for line in ["backup", "backups", "restore 1"]:
		_check(net.command(line, Server.ROLE_HOST).contains("owner") and net.command(line, Server.ROLE_OWNER).contains("not saved"),
			"«%s» is the owner's, and says so where nothing is saved" % line)
	WorldStore.erase_dir(DIR)
	net.backups = WorldBackups.new(DIR, true)
	var gone: Array = []
	net.go_back = func(name: String) -> String:
		gone.append(name)
		return ""
	_check(net.command("backups").contains("no copies") and net.command("restore 1").contains("no copies") and gone.is_empty(), "there are none yet")
	_check(net.command("backup").contains("being copied") and net.command("backup").contains("already"), "one asked for is made once")
	_made(net.backups, _world([]))
	_check(net.command("backups").contains("1. ") and net.command("restore 7").contains("1. ") and gone.is_empty(), "a number there is not lists them")
	net.command("restore 1")
	_check(gone == [net.backups.list[0].name], "the world goes back to the one named")


func _test_page() -> void:
	_check(BackupsPage.when(20000 * 86400 + 9 * HOUR + 300, 20000 * 86400 + 60000).ends_with(", 09:05")
		and BackupsPage.when(20000 * 86400, 20005 * 86400) == "04.10.2024, 00:00", "when: %s" % BackupsPage.when(20000 * 86400, 20005 * 86400))
	var ran: Array = []
	var page := BackupsPage.new(func(line: String) -> void: ran.append(line))
	var told := {"every": 24.0, "keep": 7, "busy": false, "list": []}
	page.show_backups(told)
	_check(page._none.visible and page._rows.get_child_count() == 0 and not page._make.disabled, "none yet")
	told.list = [{"name": "b", "at": 2000000, "why": "before", "day": 4, "ran": 1.0, "size": 5000}, {"name": "a", "at": 1000000, "why": "planned", "day": 2, "ran": 1.0, "size": 5000}]
	page.show_backups(told)
	var back: Button = page._rows.get_child(1).act
	back.pressed.emit()
	page.show_backups(told)
	_check(page._rows.get_child_count() == 2 and ran.is_empty() and back.text == "[go_back_for_sure]", "going back asks first, and a look at the server does not forget it")
	back.pressed.emit()
	page._make.pressed.emit()
	_check(ran == ["restore a", "backup"], "then it is the host's command: %s" % [ran])
	_check(BackupsPage.how_often(24) == "[backups_daily]" and Lang.f("%s", [BackupsPage.how_often(6.0)]).contains("6"), "how often, in words")
	page.free()
