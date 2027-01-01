extends "res://src/client/ui/settings/settings_menu_test.gd"
## The settings window's part (SettingsMenu) with what goes to a file and comes from one: the saves and one's own mods.

const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModImport := preload("res://src/client/ui/settings/mod_import.gd")
## «Сохранения» of «Другое»: the saves put into a file and taken from one.
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const FileWorlds := preload("res://src/client/ui/menu/file_worlds.gd")
const FileCharacter := preload("res://src/client/ui/character/file_character.gd")
## Milliseconds a frame gives to packing or taking the saves (SavesFile.step), and seconds the
## result shows before the game starts again with the saves taken.
const SAVES_STEP_MS := 12
const SAVES_SHOWN := 1.5

## The action buttons of the rows given an "id", by it: «Выгрузить в файл» and «Загрузить из
## файла» say on themselves how their work goes.
var _actions := {}
## The packing or the taking of the saves under way (SavesFile), null when none is.
var _saves_job: SavesFile = null


## «Сохранения» (SavesFile): how many worlds are saved here, «Выгрузить в файл» (the worlds,
## the settings and one's own mods packed into a zip kept where the player says, on a phone in
## the folder the note names) and «Загрузить из файла» (asked first: a zip of saves taken in,
## its settings in place of these, then the game starts again from the menu); none where the
## system has no file dialogs.
func _saves_rows() -> Array:
	if not SavesFile.can_use():
		return []
	var about := Lang.line("[saves_file_about_phone_s]", [SavesFile.phone_folder()]) if OS.has_feature("android") \
		else "[saves_file_about]"
	return [
		_section("chest", "[saves]"),
		{"note": Lang.line("[worlds_saved_here_d]", [SavesFile.world_count()]), "main": true},
		{"note": about, "main": true},
		{"action": "[export_saves]", "do": _export_saves, "id": "export_saves"},
		{"action": "[import_saves]", "do": _import_saves, "id": "import_saves", "confirm": true},
	]


## «Выгрузить в файл»: the world in play saved first, the saves packed a few files a frame (the
## button says how far), then handed to the player (SavesFile.hand_over: the system's save
## dialog, the browser's download, a phone's Downloads); the button says how it went (on a
## phone, the folder).
func _export_saves() -> void:
	if _saves_job != null:
		return
	game.save.flush()
	var job := SavesFile.new()
	if not job.pack(SavesFile.PACKED):
		saves_told("export_saves", job.out.error, false)
		return
	_saves_job = job
	while not job.step(SAVES_STEP_MS):
		saves_told("export_saves", Lang.line("[packing_saves_d]", [job.percent()]))
		await get_tree().process_frame
	_saves_job = null
	var got := job.out
	saves_told("export_saves", "[export_saves]")
	SavesFile.hand_over(SavesFile.file_name(), func(where: String) -> void:
		if where == "":
			saves_told("export_saves", "[the_file_could_not_be_written]", false)
		elif OS.has_feature("android"):
			saves_told("export_saves", Lang.line("[saves_put_in_s_d]", [where, got.worlds]), true)
		else:
			saves_told("export_saves", Lang.line("[saves_exported_d_s]", [got.worlds, _megabytes(got.bytes)]), true),
		func() -> void: pass)


## «Загрузить из файла» (the second tap): a zip picked (SavesFile.pick), the world in play no more
## saved and the settings no more written, the saves taken a few files a frame (the button says
## how far, then what came), the player asked first whether the worlds here that were saved earlier give their place to
## the file's (FileWorlds), then who goes on where the file brought another character of
## theirs (FileCharacter), and the game started again from the menu, which reads them anew.
## On a phone where only Godot's own picker could be shown, one left (or a file it gave no path
## for) has the button say where to pick.
func _import_saves() -> void:
	if _saves_job != null:
		return
	SavesFile.pick(_take_saves, _saves_not_picked if OS.has_feature("android") else Callable())


func _saves_not_picked() -> void:
	saves_told("import_saves", Lang.line("[pick_the_file_in_s]", [SavesFile.phone_folder()]))


## Takes the zip copied to SavesFile.COPY (or says `error`).
func _take_saves(error: String) -> void:
	if error != "" or _saves_job != null:
		if error != "":
			saves_told("import_saves", error, false)
		DirAccess.remove_absolute(SavesFile.COPY)
		return
	# The world in play saved as it is now (a world of the file saved earlier then stays), and
	# nothing written over what comes in until the game starts again.
	game.save.flush()
	var was: bool = game.save.active
	game.save.active = false
	game.settings.frozen = true
	var job := SavesFile.new()
	# Set while the player is asked too: no second file is picked meanwhile.
	_saves_job = job
	var answer := FileWorlds.TAKE
	var replaced := job.replaces(SavesFile.COPY)
	if not replaced.is_empty():
		var w := FileWorlds.new(replaced)
		w.add_to_group("system_menu")
		visible = false
		get_parent().add_child(w)
		answer = await w.chosen
		w.queue_free()
		visible = true
	if answer == FileWorlds.NOTHING:
		_saves_job = null
		DirAccess.remove_absolute(SavesFile.COPY)
		game.save.active = was
		game.settings.frozen = false
		saves_told("import_saves", "[import_saves]")
		return
	if not job.take(SavesFile.COPY, "user://", ModFiles.extra_dir, answer == FileWorlds.KEEP):
		_saves_job = null
		# One world, given by another player, has a place of its own.
		var why: String = "[a_file_of_one_world]" if SavesFile.kind_of(SavesFile.COPY) == SavesFile.ONE_WORLD else job.out.error
		DirAccess.remove_absolute(SavesFile.COPY)
		game.save.active = was
		game.settings.frozen = false
		saves_told("import_saves", why, false)
		return
	while not job.step(SAVES_STEP_MS):
		saves_told("import_saves", Lang.line("[taking_saves_d]", [job.percent()]))
		await get_tree().process_frame
	DirAccess.remove_absolute(SavesFile.COPY)
	var got := job.out
	if got.files == 0:
		_saves_job = null
		game.save.active = was
		game.settings.frozen = false
		saves_told("import_saves", "[the_worlds_here_stayed]" if got.kept > 0 else "[no_saves_in_the_file]", false)
		return
	if got.kept > 0:
		saves_told("import_saves", Lang.line("[saves_imported_d_kept_d]", [got.worlds, got.kept]), true)
	else:
		saves_told("import_saves", Lang.line("[saves_imported_d]", [got.worlds]), true)
	if got.mods > 0:
		game.settings.reload_mods()
	if job.asks():
		var called := job.called()
		var w := FileCharacter.new(called[0], called[1])
		w.add_to_group("system_menu")
		visible = false
		get_parent().add_child(w)
		var from_file: bool = await w.chosen
		job.settle(from_file)
	else:
		await get_tree().create_timer(SAVES_SHOWN).timeout
	game.restart(false)


## Says on button `id` of «Сохранения» how its work goes: `text`, lit as done (`ok` true), as
## failed (false), or as it was (null). Public: the screenshots show the buttons at work.
func saves_told(id: String, text: String, ok: Variant = null) -> void:
	var b: Button = _actions.get(id)
	if b == null or not is_instance_valid(b):
		return
	b.text = text
	if ok == null:
		UiStyle.plain(b)
	elif ok:
		UiStyle.succeed(b, true)
	else:
		UiStyle.arm(b, true)


## `bytes` in megabytes with one decimal, as a word of the player's language reads it.
static func _megabytes(bytes: int) -> String:
	return "%.1f" % (bytes / 1048576.0)


## One's own mods on a phone (ModFiles.extra_dir: a folder of the app laid over the
## game's mods): how many files are there, a button that unpacks a zip of mods picked with
## the system's file picker into it (ModImport) and one that deletes them; nothing where
## there is no such folder.
func _own_mods_rows() -> Array:
	if ModFiles.extra_dir == "":
		return []
	var rows := [_section("hammer", "[your_own_mods]"),
		{"note": Lang.line("[own_mod_files_d]", [ModFiles.extra().size()])}]
	if ModImport.can_pick():
		rows.append({"action": "[import_mods_from_a_zip]", "do": func() -> void: ModImport.pick(_imported)})
	if not ModFiles.extra().is_empty():
		rows.append({"action": "[delete_your_own_mods]", "confirm": true, "do": func() -> void:
			ModImport.clear(ModFiles.extra_dir)
			game.settings.reload_mods()
			_fill.call_deferred()})
	rows.append({"note": Lang.line("[a_zip_of_mods_laid]", [ModFiles.extra_dir])})
	return rows


## A zip of mods was unpacked (ModImport.unpack, `got`): the mods are read again and the
## player told how it went.
func _imported(got: Dictionary) -> void:
	if got.error != "":
		if game.hud != null:
			game.hud.toast(got.error)
		return
	game.settings.reload_mods()
	if game.hud != null:
		game.hud.toast(Lang.line("[mod_files_imported_d_left]", [got.files, got.skipped]))
	_fill.call_deferred()
