extends "res://src/client/ui/kit/window.gd"
## «Мир из файла» (decision 245, backlog 2ю item 6): the world a file given by another player holds (WorldFile), shown before
## anything of it is written: which one, its characters side by side with the player's own first, if there is one, and, where
## that world or another of the same seed stands here already, the two next to each other: the one here gives its place only
## on a second tap, a copy of it kept (WorldCopies). «Взять мир» takes it in a few files a frame (the button says how far) and says `taken`; the cross or Escape
## leaves it, `cancelled`. Opened from «Мир» (WorldList) and «Создать сервер» → «Мир» (HostScreen) by LoadFile.

const Lang := preload("res://src/shared/content/lang.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const WorldCopies := preload("res://src/client/common/world_copies.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const WorldPeople := preload("res://src/client/ui/menu/world_people.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const Ago := preload("res://src/client/common/ago.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")

const ROW_H := 36
const STEP_MS := 12
## Mods named at most, and the letters of one.
const NAMED := 6
const NAME_MOST := 32
## UI px between the two worlds told side by side.
const CARDS_GAP := 8

## The world of the file is here now: its row, as WorldStore.list_worlds gives one.
signal taken(world: Dictionary)
signal cancelled

var game
var file: WorldFile
var _body: BoxContainer
var _halves: Array[VBoxContainer] = []
var _take: Button
var _error: Label
var _busy := false
## Whether the game starts again for the character that came with the file (SaveGame.change_player).
var again := false
var _asks := TwoTap.new(4.0)


func _init(g, opened: WorldFile) -> void:
	game = g
	file = opened


func _ready() -> void:
	build("[world_from_a_file]", 8, Kit.WIDTH)
	var w := file.world
	var name_of := UiStyle.label(Lang.f("[seed_kind_day]", [w.seed, WorldList.start_or_kind(w.settings), w.day]), UiStyle.INK)
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_of)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", Kit.COLUMN_GAP)
	box.add_child(_body)
	for i in 2 if file.asks() else 1:
		_halves.append(Kit.column(8))
		_halves[i].custom_minimum_size.x = Kit.ROW
		_halves[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(_halves[i])
	if not w.people.is_empty():
		var people := WorldPeople.new()
		people.show_people(w.people)
		_halves[0].add_child(people)
	_halves[0].add_child(_note("[your_character_is_there]" if w.people.any(func(p: Dictionary) -> bool: return p.mine)
		else "[you_are_new_there]"))
	if not w.who.is_empty():
		_halves[0].add_child(_note(Lang.line("[its_character_plays_s]", [str(w.who.get("name", ""))]), UiStyle.ACCENT))
	if not w.brings.is_empty():
		_halves[0].add_child(_note(Lang.line("[world_brings_mods]", [_names(w.brings)])))
	if not w.missing.is_empty():
		_halves[0].add_child(_note(Lang.line("[world_needs_mods]", [_names(w.missing)]), UiStyle.DANGER))
	if file.asks():
		_compare(_halves[1])
	_error = Kit.note("", 0.0, UiStyle.DANGER)
	_error.visible = false
	box.add_child(_error)
	_take = Kit.accent_button("[replace_the_one_here]" if file.asks() else "[take_the_world]", Callable(), 0, ROW_H)
	box.add_child(_take)
	if file.asks():
		_asks.paint = func(b: Button, on: bool) -> void:
			UiStyle.arm(b, on)
			b.text = "[replace_it_for_sure]" if on else "[replace_the_one_here]"
			if not on:
				UiStyle.accent(b)
		_asks.guard(_take, take)
	else:
		_take.pressed.connect(take)
	show_fitted()


func back() -> void:
	if not _busy:
		file.close()
		cancelled.emit()


## The world here and the one in the file, a card each.
func _compare(half: VBoxContainer) -> void:
	var here: Dictionary = file.world.here
	half.add_child(Kit.section("warning", "", "[another_world_is_here]" if file.other() else "[this_world_is_here]"))
	var cards := Kit.row(CARDS_GAP)
	half.add_child(cards)
	var there := file.world.duplicate()
	here = here.duplicate()
	here.people = WorldFile.people(here.dir, game.link.own_keys())
	for card: Array in [["[world_here]", here], ["[in_the_file]", there]]:
		var well := PanelContainer.new()
		well.add_theme_stylebox_override("panel", UiStyle.well())
		well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		well.size_flags_stretch_ratio = 1.0
		cards.add_child(well)
		var column := Kit.column(6)
		well.add_child(column)
		column.add_child(UiStyle.label(card[0], UiStyle.ACCENT))
		var w: Dictionary = card[1]
		column.add_child(SavedCharacter.rows([["[day_word]", str(int(w.day))],
			["[was_saved]", Ago.text(w.saved, Time.get_datetime_string_from_system())],
			["[characters_n]", str(w.people.size())]], (Kit.ROW - CARDS_GAP) * 0.5 - 2 * UiStyle.WELL_PAD))
	half.add_child(_note("[another_world_gives_place]" if file.other() else "[this_world_gives_place]"))


## Takes the world in, unless somebody else on this computer plays the one it takes the place of by now (SaveGame.taken). The
## world in play is not written meanwhile, and no more where it is the one that gives its place.
func take() -> void:
	if _busy:
		return
	_asks.disarm()
	if game.save.taken(file.world.dir):
		_tell("[world_played_already]")
		return
	if not file.world.who.is_empty() and game.link.on_server():
		_tell("[leave_the_server_first]")
		return
	_busy = true
	_take.disabled = true
	if not file.world.who.is_empty():
		# The world is theirs: they are found in it by their key as it lands.
		again = game.save.change_player(PlayerCode.take_given.bind(file.world.who))
		file.taken_by(game.link.own_keys())
	var was: bool = game.save.active
	game.save.active = false
	if not file.world.here.is_empty():
		_take.text = "[copying_the_world]"
		if not await WorldCopies.before(file.world.dir, WorldBackups.FILE, get_tree()):
			_busy = false
			_take.disabled = false
			game.save.active = was
			_take.text = "[replace_the_one_here]"
			_tell("[copy_could_not_be_made]")
			return
	file.take()
	while not file.step(STEP_MS):
		_take.text = Lang.line("[taking_saves_d]", [file.percent()])
		await get_tree().process_frame
	_busy = false
	if file.out.mods > 0:
		game.settings.reload_mods()
	if file.out.error != "":
		game.save.active = was
		_take.text = "[take_the_world]"
		_tell(file.out.error)
		return
	game.save.active = was and game.save.world_dir() != file.world.dir
	taken.emit(file.world)


func _tell(error: String) -> void:
	_error.text = error
	_error.visible = true


## The first of the mods or bundles `list` in a line: a file may say any number of them.
static func _names(list: Array) -> String:
	return ", ".join(list.slice(0, NAMED).map(func(n: String) -> String: return n.left(NAME_MOST))) + ("…" if list.size() > NAMED else "")


func _note(text: String, color := UiStyle.MUTED) -> Label:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	return l


## Upright one half over the other; on a wide screen with room for both side by side, as wide as they ask: the box keeps the
## width it is built with, by which the window is drawn after the screen turned (KitWindow.shape).
func layout(screen: Vector2) -> void:
	_body.vertical = not Kit.double_fits(screen, MARGIN)
