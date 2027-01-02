extends "res://src/client/ui/kit/window.gd"
## «Мир в файл» («Сохранить в файл…» of «Мир», WorldList): the world picked becomes a file, for the player's own other device, with their
## character and their map of it (WorldFile.run), or for another player, without the map, the code and the passwords («Передать
## мир», HandWorld, which says first what goes and what does not).

const Lang := preload("res://src/shared/content/lang.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")

## This script, for the callable the system's dialog keeps (it holds no window).
const PATH := "res://src/client/ui/menu/world_to_file.gd"
const ROW_H := 54

signal closed
## The world is to be given to another player.
signal for_friend

var game
## The world: a row of WorldStore.list_worlds.
var world := {}
var _mine: Button
var _friend: Button
var _told: Label
var _job: WorldFile = null


func _init(g, w: Dictionary) -> void:
	game = g
	world = w


func _ready() -> void:
	build("[world_to_a_file]", 8, Kit.WIDTH)
	box.add_child(Kit.note(" · ".join([Lang.f("[seed]", [world.seed]), WorldList.start_or_kind(world.settings), Lang.f("[day_n4]", [world.day])])))
	_mine = Kit.accent_button(Lang.f("%s\n%s", ["[for_yourself]", "[with_your_character_and_map]"]), to_own, 0, ROW_H)
	box.add_child(_mine)
	_friend = Kit.button(Lang.f("%s\n%s", ["[for_a_friend]", "[without_map_code_passwords]"]), func() -> void: for_friend.emit(), 0, ROW_H)
	box.add_child(_friend)
	_told = Kit.note("")
	_told.visible = false
	box.add_child(_told)
	show_fitted()


func back() -> void:
	if _job == null:
		closed.emit()


func to_own() -> void:
	if _job != null:
		return
	var given := PlayerCode.given()
	_job = WorldFile.new()
	_mine.disabled = true
	_friend.disabled = true
	var packed: bool = not given.is_empty() and await _job.run(game, world,
		func(percent: int) -> void: _tell(Lang.line("[packing_saves_d]", [percent]), UiStyle.MUTED), given)
	var error: String = _job.out.error
	_job = null
	_mine.disabled = false
	_friend.disabled = false
	if not packed:
		_tell(error if error != "" else "[your_code_will_come]", UiStyle.DANGER)
		return
	# The window may be left while the system's dialog asks where to.
	SavesFile.hand_over(WorldFile.file_name(world), Callable(load(PATH), "_handed").bind(self), func() -> void: pass, "[world_to_a_file]")


## The file went to `where` ("": nowhere) from `window`, there still or not.
static func _handed(where: String, window) -> void:
	if is_instance_valid(window):
		if where == "":
			window._tell("[the_file_could_not_be_written]", UiStyle.DANGER)
		else:
			window._tell(Lang.line("[own_world_file_in_s]", [where]), UiStyle.GOOD)


func _tell(text: String, color: Color) -> void:
	_told.text = text
	_told.add_theme_color_override("font_color", color)
	_told.visible = true
