extends RefCounted
## «Из файла…» of the windows that list worlds («Загрузить игру», WorldList; «Мир» of «Создать сервер», HostScreen): the
## system's picker for a zip (SavesFile.pick), the world in it looked at (TakeWorld over the window that asked) and taken in.
## The one that asked hides its rows meanwhile (`_cover`, `_uncover`), says what went wrong (`tell`) and, where the file's took
## the place of the world the scene began with, has the game start again (`start_again`). All static.

const PlayerCode := preload("res://src/client/net/player_code.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const TakeWorld := preload("res://src/client/ui/menu/take_world.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## This script, for the picker's callable (nothing it keeps to free).
const PATH := "res://src/client/ui/menu/world_from_file.gd"


## Asks for a file over window `over`; `done(world)` once its world is here (a row of WorldStore.list_worlds).
static func ask(game, over, done: Callable) -> void:
	over.tell("")
	SavesFile.pick(Callable(load(PATH), "_picked").bind(game, over, done), func() -> void:
		if OS.has_feature("android") and is_instance_valid(over):
			over.tell(Lang.line("[pick_the_file_in_s]", [SavesFile.phone_folder()]), false), "[from_a_file_tip]")


static func _picked(error: String, game, over, done: Callable) -> void:
	if not is_instance_valid(over):
		return
	if error == "":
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
		error = "[world_played_already]" if is_one else file.out.error
	DirAccess.remove_absolute(SavesFile.COPY)
	over.tell(error, false)


## Shows what `file` (opened) holds over window `over`.
static func show_file(game, over, file: WorldFile, done: Callable) -> void:
	var w := TakeWorld.new(game, file)
	var leave := func() -> void:
		DirAccess.remove_absolute(SavesFile.COPY)
		over._uncover(w)
	w.cancelled.connect(leave)
	w.taken.connect(func(world: Dictionary) -> void:
		leave.call()
		if game.save.world_dir() == world.dir:
			over.start_again()
		else:
			done.call(world))
	over._cover(w)
