extends "res://src/client/ui/settings/settings_menu_test.gd"
## The settings window's part (SettingsMenu) with what goes to a file and comes from one: the saves and one's own mods.

const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModImport := preload("res://src/client/ui/settings/mod_import.gd")
## «Сохранения» of «Другое»: the saves put into a file and taken from one.
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const LoadFile := preload("res://src/client/ui/menu/load_file.gd")
## Milliseconds a frame gives to packing the saves (SavesFile.step).
const SAVES_STEP_MS := 12

## The action buttons of the rows given an "id", by it: «Выгрузить в файл» and «Загрузить из
## файла» say on themselves how their work goes.
var _actions := {}
## The packing of the saves under way (SavesFile), null when none is.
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
	if _saves_job != null or LoadFile.busy:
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


## «Загрузить из файла» (the second tap): any file of the game's (LoadFile), the player sure already that saves come in place of
## what is here. On a phone where only Godot's own picker could be shown, one left (or a file it gave no path for) has the button
## say where to pick.
func _import_saves() -> void:
	if _saves_job == null:
		LoadFile.ask(game, self, _world_came, true)


## A world another player gave is here.
func _world_came(w: Dictionary) -> void:
	tell(Lang.line("[world_is_here_day]", [w.day]))


# What LoadFile asks of the window over which a file is taken.

func tell(text: String, ok: Variant = true) -> void:
	saves_told("import_saves", text if text != "" else "[import_saves]", ok if text != "" else null)


func _cover(window: Control) -> void:
	window.add_to_group("system_menu")
	visible = false
	get_parent().add_child(window)


func _uncover(window: Control) -> void:
	window.queue_free()
	visible = true


func start_again() -> void:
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
