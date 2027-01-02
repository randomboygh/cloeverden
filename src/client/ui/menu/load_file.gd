extends RefCounted
## Every button that loads a file (decision 454): «Загрузить…» of the windows that list worlds (WorldList; «Мир» of «Создать
## сервер», HostScreen) and «Загрузить из файла» of the settings. The system's picker for a zip (SavesFile.pick), and what is
## in it is taken by what the zip says it is: all the saves of a device (SavesFile), one world given by another player
## (WorldFile, shown by TakeWorld first), a character of the player's (CharacterFile) or mods. Whatever takes the place of a world here has it copied first (WorldCopies).
##
## The window that asked, `over`, hides while another is shown (`_cover`, `_uncover`), says how it goes (`tell(text, ok)`; ok
## null: still under way) and has the game start again where the world the scene began with is another now (`start_again`). All static.

const Content := preload("res://src/shared/content/content.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const OwnMods := preload("res://src/shared/content/own_mods.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const WorldCopies := preload("res://src/client/common/world_copies.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const TakeWorld := preload("res://src/client/ui/menu/take_world.gd")
const TakeSaves := preload("res://src/client/ui/menu/take_saves.gd")
const FileWorlds := preload("res://src/client/ui/menu/file_worlds.gd")
const FileCharacter := preload("res://src/client/ui/character/file_character.gd")
const CharacterFile := preload("res://src/client/ui/character/character_file.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## This script, for the picker's callable (nothing it keeps to free).
const PATH := "res://src/client/ui/menu/load_file.gd"
## Milliseconds a frame gives to taking the saves, and seconds the result shows before the game starts again with them.
const STEP_MS := 12
const SHOWN := 1.5

## Saves are being taken, the player asked about them included: no other file is meanwhile.
static var busy := false


## Asks for a file over window `over`; `done(world)` once a world of another player is here (a row of WorldStore.list_worlds).
## `sure`: the player said already that the saves of a file are to come in place of what is here.
static func ask(game, over, done: Callable, sure := false) -> void:
	if busy:
		return
	over.tell("")
	SavesFile.pick(Callable(load(PATH), "picked").bind(game, over, done, sure), func() -> void:
		if OS.has_feature("android") and is_instance_valid(over):
			over.tell(Lang.line("[pick_the_file_in_s]", [SavesFile.phone_folder()]), false), "[load_a_file]")


## The file picked lies at SavesFile.COPY (or `error` says why not).
static func picked(error: String, game, over, done: Callable, sure := false) -> void:
	if not is_instance_valid(over) or busy:
		return
	if error != "":
		_leave(over, error)
		return
	match SavesFile.kind_of(SavesFile.COPY):
		SavesFile.KIND when sure:
			take_saves(game, over)
		SavesFile.KIND:
			var w := TakeSaves.new(game)
			w.closed.connect(func() -> void:
				DirAccess.remove_absolute(SavesFile.COPY)
				over._uncover(w))
			over._cover(w)
		SavesFile.ONE_WORLD:
			_take_world(game, over, done)
		CharacterFile.KIND:
			_take_character(game, over)
		_:
			_take_mods(game, over)


static func _leave(over, error: String) -> void:
	DirAccess.remove_absolute(SavesFile.COPY)
	over.tell(error, false)


# --- One world ------------------------------------------------------------------------------------

static func _take_world(game, over, done: Callable) -> void:
	# Which of the characters is the player's goes by their code: a browser may be making it still.
	while PlayerCode.mine() == "":
		await over.get_tree().process_frame
	# The world in play is told from the file's as it is now.
	game.save.flush()
	var file := WorldFile.new()
	var is_one := file.open(SavesFile.COPY, game.link.own_keys())
	if is_one and not game.save.taken(file.world.dir):
		show_file(game, over, file, done)
		return
	file.close()
	_leave(over, "[world_played_already]" if is_one else file.out.error)


## Shows what `file` (opened) holds over window `over`.
static func show_file(game, over, file: WorldFile, done: Callable) -> void:
	var w := TakeWorld.new(game, file)
	var leave := func() -> void:
		DirAccess.remove_absolute(SavesFile.COPY)
		over._uncover(w)
	w.cancelled.connect(leave)
	w.taken.connect(func(world: Dictionary) -> void:
		leave.call()
		if w.again or game.save.world_dir() == world.dir:
			over.start_again()
		else:
			done.call(world))
	over._cover(w)


# --- A character ----------------------------------------------------------------------------------

## The character of the file plays from now on, the one of till now stays beside (PlayerCode.take_given). Window `over` says so,
## but for the one of the characters, which shows it (`character_came`).
static func _take_character(game, over) -> void:
	# Whether it is the one who plays goes by their code: a browser may be making it still.
	while PlayerKey.known() != null and PlayerCode.mine() == "":
		await over.get_tree().process_frame
	var who := CharacterFile.read()
	if who.is_empty() or game.link.on_server():
		_leave(over, "[leave_the_server_first]" if not who.is_empty() else "[no_character_in_the_file]")
		return
	DirAccess.remove_absolute(SavesFile.COPY)
	var came := [false]
	var again: bool = game.save.change_player(func() -> bool:
		came[0] = PlayerCode.take_given(who)
		return came[0])
	if not came[0]:
		over.tell("[this_character_plays_already]", true)
	elif over.has_method("character_came"):
		over.character_came(again)
	elif again:
		over.start_again()
	else:
		over.tell(Lang.line("[character_s_plays_now]", [str(who.get("name", ""))]), true)


# --- Mods -----------------------------------------------------------------------------------------

## A zip with the files of mods goes where one's own mods lie, never over the game's own where those lie there too.
static func _take_mods(game, over) -> void:
	var others := Mods.available().filter(func(m: String) -> bool: return not m in OwnMods.list()) if Content.beside() else []
	var got := ModZip.unpack_bytes(FileAccess.get_file_as_bytes(SavesFile.COPY), SavesFile.picked_name, OwnMods.root(), others)
	if got.error != "":
		_leave(over, "[nothing_of_the_game_in_it]" if got.error == "[no_mod_files_in_the_zip]" else got.error)
		return
	DirAccess.remove_absolute(SavesFile.COPY)
	game.settings.reload_mods()
	over.tell(Lang.line("[mod_files_imported_d_left]", [got.files, got.skipped]), true)


# --- All the saves --------------------------------------------------------------------------------

## Takes the saves of the zip at SavesFile.COPY: the world in play no more saved and the settings no more written, the player
## asked whether the worlds here that were saved earlier give their place to the file's (FileWorlds), those that do copied
## first, the files taken a few a frame (`over` says how far, then what came), then the player asked who goes on where the file
## brought another character of theirs (FileCharacter), and the game started again from the menu, which reads them anew.
static func take_saves(game, over) -> void:
	var tree: SceneTree = game.get_tree()
	# The world in play saved as it is now (a world of the file saved earlier then stays), and nothing written over what comes
	# in until the game starts again.
	game.save.flush()
	var was: bool = game.save.active
	game.save.active = false
	game.settings.frozen = true
	busy = true
	var stay := func(why: String, ok: Variant) -> void:
		busy = false
		DirAccess.remove_absolute(SavesFile.COPY)
		game.save.active = was
		game.settings.frozen = false
		over.tell(why, ok)
	var job := SavesFile.new()
	var answer := FileWorlds.TAKE
	var replaced := job.replaces(SavesFile.COPY)
	if not replaced.is_empty():
		var w := FileWorlds.new(replaced)
		over._cover(w)
		answer = await w.chosen
		over._uncover(w)
	if answer == FileWorlds.NOTHING:
		stay.call("", null)
		return
	for w: Dictionary in replaced if answer == FileWorlds.TAKE else []:
		over.tell("[copying_the_world]", null)
		if not await WorldCopies.before(w.dir, WorldBackups.FILE, tree):
			stay.call("[copy_could_not_be_made]", false)
			return
	if not job.take(SavesFile.COPY, "user://", ModFiles.extra_dir, answer == FileWorlds.KEEP):
		stay.call(job.out.error, false)
		return
	while not job.step(STEP_MS):
		over.tell(Lang.line("[taking_saves_d]", [job.percent()]), null)
		await tree.process_frame
	var got := job.out
	if got.files == 0:
		stay.call("[the_worlds_here_stayed]" if got.kept > 0 else "[no_saves_in_the_file]", false)
		return
	DirAccess.remove_absolute(SavesFile.COPY)
	over.tell(Lang.line("[saves_imported_d_kept_d]", [got.worlds, got.kept]) if got.kept > 0
		else Lang.line("[saves_imported_d]", [got.worlds]), true)
	if got.mods > 0:
		game.settings.reload_mods()
	if job.asks():
		var called := job.called()
		var w := FileCharacter.new(called[0], called[1])
		over._cover(w)
		var from_file: bool = await w.chosen
		job.settle(from_file)
	else:
		await tree.create_timer(SHOWN).timeout
	busy = false
	game.restart(false)
