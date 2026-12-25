extends "res://src/client/ui/kit/window.gd"
## «Передать мир» (decision 245, backlog 2ю item 6): the world picked on «Загрузить игру» becomes a file for another
## player (WorldFile). First what goes and what does not: its characters side by side (WorldPeople), the lines of the file,
## what is left here; «Сохранить файл» packs it a few files a frame (the button says how far) and hands it to the system,
## as the saves' file (SavesFile.hand_over). Then where the file is and what the other player does with it, step by step; on
## a phone «Отправить…» opens the system's own sharing with it. On a wide screen the two halves stand side by side.
## The world played behind the menu is written before it is packed and no more once it is given: whoever opened this window
## starts the scene again then (WorldList), so nobody plays on in what is another player's now without choosing it.

const Lang := preload("res://src/shared/content/lang.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const SavesFile := preload("res://src/client/ui/saves_file.gd")
const WorldFile := preload("res://src/client/ui/world_file.gd")
const WorldPeople := preload("res://src/client/ui/world_people.gd")
const WorldList := preload("res://src/client/ui/world_list.gd")

## This script, for the callable the system's dialog keeps (it holds no window).
const PATH := "res://src/client/ui/hand_world.gd"
const ROW_H := 36
## Time a frame the packing may take.
const STEP_MS := 12
## What goes into the file and what does not, a line each.
const GOES := ["[world_file_has_the_world]", "[world_file_has_characters]"]
const STAYS := ["[world_file_has_no_keys]", "[world_file_has_no_map]"]
## What the player and the one they give the world to do next.
const STEPS := ["[hand_world_step_send]", "[hand_world_step_take]", "[hand_world_step_join]"]

## It was left; `given`: with the file saved, so the list shows the world anew.
signal closed(given: bool)

var game
## The world given away: a row of WorldStore.list_worlds.
var world := {}
var given := false
## It was played behind the menu and is not saved any more.
var stopped := false
var _body: BoxContainer
var _halves: Array[VBoxContainer] = []
var _buttons: HBoxContainer
var _save: Button
var _error: Label
var _job: WorldFile = null


func _init(g, w: Dictionary) -> void:
	game = g
	world = w


func _ready() -> void:
	build("[hand_world]", 8, Kit.WIDTH)
	var name_of := UiStyle.label(Lang.f("[seed_kind_day]", [world.seed, WorldList.start_or_kind(world.settings), world.day]), UiStyle.INK)
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_of)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", Kit.COLUMN_GAP)
	box.add_child(_body)
	for i in 2:
		_halves.append(Kit.column(8))
		_halves[i].custom_minimum_size.x = Kit.ROW
		_halves[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(_halves[i])
	_error = Kit.note("", 0.0, UiStyle.DANGER)
	_error.visible = false
	box.add_child(_error)
	_buttons = Kit.row(6)
	box.add_child(_buttons)
	_ask()
	show_fitted()


func back() -> void:
	if _job == null:
		closed.emit(given)


## Before the file is made: who and what goes in it.
func _ask() -> void:
	var people := WorldPeople.new()
	people.show_people(WorldFile.people(world.dir, game.link.own_keys()))
	_halves[0].add_child(people)
	_halves[0].add_child(_note("[hand_world_characters]"))
	_halves[1].add_child(Kit.section("sack", "", "[in_the_file]"))
	var goes := GOES.duplicate()
	var mods := Array(WorldFile.own_mods(world.mods))
	if not mods.is_empty():
		goes.append(Lang.line("[world_file_has_mods]", [", ".join(mods.map(func(m: String) -> String: return Lang.t(Mods.mod_title(m))))]))
	for text: String in goes:
		_halves[1].add_child(_line(Kit.picture("tick"), text))
	for text: String in STAYS:
		_halves[1].add_child(_line(Kit.picture("close"), text, UiStyle.MUTED))
	_halves[1].add_child(_note("[hand_world_stays]"))
	_buttons.add_child(Kit.button("[back]", back, 96, ROW_H))
	_save = Kit.accent_button("[save_the_file]", save, 0, ROW_H)
	_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons.add_child(_save)


## Packs the world and hands the file over, unless somebody else on this computer plays it by now (SaveGame.taken). The world in
## play is written first and not again till it is packed: the file is of one moment.
func save() -> void:
	if _job != null:
		return
	if game.save.taken(world.dir):
		_tell("[world_played_already]")
		return
	var job := WorldFile.new()
	game.save.flush()
	var was: bool = game.save.active
	game.save.active = false
	var ok := job.pack(world.dir, game.link.own_keys(), SavesFile.PACKED)
	_job = job
	_save.disabled = true
	while ok and not job.step(STEP_MS):
		_save.text = Lang.line("[packing_saves_d]", [job.percent()])
		await get_tree().process_frame
	_save.disabled = false
	_save.text = "[save_the_file]"
	_job = null
	game.save.active = was
	if job.out.error != "":
		_tell(job.out.error)
		return
	# The window may be left while the system's dialog asks where to.
	SavesFile.hand_over(WorldFile.file_name(world), Callable(load(PATH), "_handed").bind(self, job), func() -> void: pass,
		"[hand_world]")


## The file went to `where` ("": nowhere) from `window`, there still or not.
static func _handed(where: String, window, job: WorldFile) -> void:
	if not is_instance_valid(window):
		if where != "":
			job.mark()
	elif where == "":
		window._tell("[the_file_could_not_be_written]")
	else:
		window.stopped = window.game.save.active and window.game.save.world_dir() == window.world.dir
		if window.stopped:
			window.game.save.active = false
		job.mark()
		window.show_given(job.out.bytes, SavesFile.phone_folder() if OS.has_feature("android") else "", SavesFile.can_share())


func _tell(error: String) -> void:
	_error.text = error
	_error.visible = true


## The file of `bytes` is saved, on a phone in `folder` ("" elsewhere, where the player said): what to do with it; `shares`:
## it can go to another app from here.
func show_given(bytes: int, folder: String, shares: bool) -> void:
	given = true
	_error.visible = false
	for half in _halves:
		Kit.clear(half)
	Kit.clear(_buttons)
	_halves[0].add_child(Kit.section("tick", "", "[world_file_ready]"))
	var called := _note(WorldFile.file_name(world), UiStyle.ACCENT)
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_halves[0].add_child(called)
	var size := "%.1f" % (bytes / 1048576.0)
	_halves[0].add_child(_note(Lang.line("[world_file_in_s]", [size, folder]) if folder != "" else Lang.line("[world_file_mb]", [size])))
	_halves[0].add_child(_note("[hand_world_stayed]"))
	_halves[1].add_child(Kit.section("person", "", "[hand_world_next]"))
	for i in STEPS.size():
		_halves[1].add_child(_line(UiStyle.label(str(i + 1), UiStyle.ACCENT), STEPS[i]))
	var done := Kit.button("[close]", back, 96, ROW_H) if shares else Kit.accent_button("[close]", back, 0, ROW_H)
	_buttons.add_child(done)
	if shares:
		var send := Kit.accent_button("[send_the_file]", SavesFile.share, 0, ROW_H)
		send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons.add_child(send)
	else:
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fit.call_deferred()


## Words `text` with `mark` before them, the mark by their first line.
func _line(mark: Control, text: String, color := UiStyle.INK) -> Control:
	var row := Kit.row(6)
	mark.custom_minimum_size.x = 12
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if mark is Label:
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		mark.custom_minimum_size.y = UiStyle.font().get_height(UiStyle.FONT_SIZE)
	row.add_child(mark)
	row.add_child(Kit.note(text, 0.0, color))
	var inset := UiStyle.inset(row)
	inset.add_theme_constant_override("margin_right", 0)
	return inset


func _note(text: String, color := UiStyle.MUTED) -> Label:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	return l


## Upright one half over the other; on a wide screen with room for both side by side, as wide as they ask: the box keeps the
## width it is built with, by which the window is drawn after the screen turned (KitWindow.shape).
func layout(screen: Vector2) -> void:
	_body.vertical = not Kit.double_fits(screen, MARGIN)
