extends "res://src/client/ui/kit/window.gd"
## «Сохранить персонажа» («Сохранить…» of «Персонаж», CharactersWindow): what brings a character of this device to another one
## of the player's. Its code (PlayerCode), hidden behind dots each time the window opens and whenever the game is left for
## another app, with «Показать» and «Скопировать» (without showing it); «Сменить код» in two taps, for the one who plays; and a
## file with its name, looks and code (CharacterFile). On a wide screen the two halves stand side by side.

const Lang := preload("res://src/shared/content/lang.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const CharacterFile := preload("res://src/client/ui/character/character_file.gd")

## This script, for the callable the system's dialog keeps (it holds no window).
const PATH := "res://src/client/ui/character/save_character.gd"
const GAP := 6
## Seconds between two looks whether the clipboard has the code (Clipboard).
const LOOK_EVERY := 0.2
## The room between the groups of a code in the well.
const GROUPS_GAP := 14

signal closed

var _who := {}
var _halves: BoxContainer
var _by_code: VBoxContainer
var _by_file: VBoxContainer
var _groups: Array[Label] = []
var _code := ""
var _shown := false
var _show: Button
var _copy: Button
## What is told of the code, and what came of the file.
var _about: Label
var _told: Label
var _taps := TwoTap.new()


## `who`: a character of OwnCharacters.all.
func _init(who: Dictionary) -> void:
	_who = who


func _ready() -> void:
	build("[save_the_character]", 8)
	box.add_child(Kit.note("[save_the_character_about]"))
	_halves = BoxContainer.new()
	box.add_child(_halves)
	_by_code = Kit.column(GAP)
	_by_file = Kit.column(GAP)
	for half: VBoxContainer in [_by_code, _by_file]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_halves.add_child(half)
	_fill()
	show_fitted()


## The code comes once a browser has made the device's key pair it is worked out of (PlayerCode.mine).
func _process(_delta: float) -> void:
	if PlayerCode.mine() != "":
		_fill()


func back() -> void:
	closed.emit()


## The game left for another app: what its picture there shows is no code.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and _shown:
		_reveal(false)


func _fill() -> void:
	Kit.clear(_by_code)
	Kit.clear(_by_file)
	_groups.clear()
	_taps.disarm()
	_by_code.add_child(Kit.section("key", "", "[code_n]"))
	_by_file.add_child(Kit.section("chest", "", "[file_n]"))
	var given := PlayerCode.given(_who.at)
	set_process(given.is_empty())
	_code = given.get("code", "")
	if _code == "":
		_by_code.add_child(Kit.note("[your_code_will_come]"))
	else:
		if _who.at < 0:
			ServerList.knows_code(true)
		_code_parts()
	_told = Kit.note("[what_the_character_file_has]")
	_by_file.add_child(_told)
	var save := Kit.button("[save_to_a_file]", to_file)
	save.disabled = _code == "" or not SavesFile.can_use()
	if not SavesFile.can_use():
		_told.text = "[no_files_here]"
	_by_file.add_child(save)
	_reveal(false)


func _code_parts() -> void:
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiStyle.well())
	var row := Kit.row(GROUPS_GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	well.add_child(row)
	for i in range(0, CharacterCode.LENGTH, CharacterCode.GROUP):
		var l := UiStyle.label("", UiStyle.INK)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
		row.add_child(l)
		_groups.append(l)
	_by_code.add_child(well)
	var buttons := Kit.row(GAP)
	_show = Kit.button("[show_code]", func() -> void: _reveal(not _shown))
	_copy = Kit.button("[copy]", _copy_code)
	_copy.icon = UiStyle.icon("copy")
	for b: Button in [_show, _copy]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		buttons.add_child(b)
	_by_code.add_child(buttons)
	_about = Kit.note("")
	_by_code.add_child(_about)
	_about.visible = false
	if _who.at < 0:
		_by_code.add_child(Kit.button("[change_code]", _change_code))
		var waits := PlayerCode.not_met()
		if not waits.is_empty():
			_tell(Lang.line("[new_code_works_after_a_visit]" if PlayerCode.changed() else "[code_works_after_a_visit]", [", ".join(waits)]), UiStyle.ACCENT)


func _tell(text: String, color: Color) -> void:
	_about.text = text
	_about.add_theme_color_override("font_color", color)
	_about.visible = true


func _reveal(on: bool) -> void:
	_shown = on
	for i in _groups.size():
		_groups[i].text = _code.substr(i * CharacterCode.GROUP, CharacterCode.GROUP) if on else "•".repeat(CharacterCode.GROUP)
		_groups[i].add_theme_color_override("font_color", UiStyle.INK if on else UiStyle.MUTED)
	if not _groups.is_empty():
		_show.text = "[hide_code]" if on else "[show_code]"
		_show.icon = UiStyle.icon("eye_off" if on else "eye")


func _copy_code() -> void:
	if Clipboard.copy(CharacterCode.shown(_code)):
		_copied()
	else:
		_copy.text = "[copy_tap_again]"
		UiStyle.succeed(_copy, false)
		_look_copied()


func _copied() -> void:
	_copy.text = "[copied]"
	UiStyle.succeed(_copy, true)


func _look_copied() -> void:
	if not is_instance_valid(_copy) or _copy.text != "[copy_tap_again]":
		return
	if Clipboard.copied():
		_copied()
	else:
		get_tree().create_timer(LOOK_EVERY).timeout.connect(_look_copied)


## «Сменить код»: the first tap tells what comes of it, the second does it.
func _change_code() -> void:
	if not _taps.ask(_by_code.get_child(_about.get_index() + 1)):
		_tell("[change_code_about]", UiStyle.ACCENT)
		return
	PlayerCode.change()
	_fill()
	_tell("[code_changed]", UiStyle.GOOD)
	_reveal(true)


func to_file() -> void:
	if not CharacterFile.pack(_who.at):
		_filed("")
		return
	# The window may be left while the system's dialog asks where to.
	SavesFile.hand_over(CharacterFile.file_name(_who.name), Callable(load(PATH), "_handed").bind(self), func() -> void: pass,
		"[save_the_character]")


static func _handed(where: String, window) -> void:
	if is_instance_valid(window):
		window._filed(where)


## The file went to `where` ("": nowhere).
func _filed(where: String) -> void:
	_told.text = Lang.line("[character_file_in_s]", [where]) if where != "" else "[the_file_could_not_be_written]"
	_told.add_theme_color_override("font_color", UiStyle.GOOD if where != "" else UiStyle.DANGER)


## The two halves one over the other, or side by side where the screen has the room.
func layout(screen: Vector2) -> void:
	var double := Kit.double_fits(screen, MARGIN)
	_halves.vertical = not double
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else GAP + 2)
	for half: VBoxContainer in [_by_code, _by_file]:
		half.custom_minimum_size.x = Kit.ROW if double else Kit.WIDTH
