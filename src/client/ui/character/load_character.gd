extends "res://src/client/ui/kit/window.gd"
## «Загрузить персонажа» («Загрузить…» of «Персонаж», CharactersWindow): a character of the player's from another device goes on
## here, by its code (typed or pasted; as it is typed the line over the field tells how many symbols are left or that one is
## wrong) or from a file (LoadFile takes any of the game's: a character, all the saves, a world, mods). The one who played here
## till now stays among the characters of the device. On a wide screen the two halves stand side by side.

const Lang := preload("res://src/shared/content/lang.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const LOAD_FILE := "res://src/client/ui/menu/load_file.gd"

const GAP := 6
const ROW_H := 36
## Seconds between two looks whether the clipboard's text has come (Clipboard).
const LOOK_EVERY := 0.2
## The lines the words over the field keep the room of, so that the window stands still as they change.
const STATE_LINES := 2

## It was left; `came`: another character plays now.
signal closed(came: bool)

var game
## Whether the game starts again once the window is left: the world behind it is another character's.
var starts_again := false
var _halves: BoxContainer
var _field: LineEdit
## The line over the field: what it is for, then how far the code typed is; and what came of a file.
var _state: Label
var _told: Label
var _go: Button


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[load_the_character]", 8)
	_halves = BoxContainer.new()
	box.add_child(_halves)
	var by_code := Kit.column(GAP)
	var by_file := Kit.column(GAP)
	for half: VBoxContainer in [by_code, by_file]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_halves.add_child(half)
	by_code.add_child(Kit.section("key", "", "[by_code]"))
	_state = Kit.note("")
	_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state.custom_minimum_size.y = STATE_LINES * UiStyle.font().get_height(UiStyle.FONT_SIZE) + (STATE_LINES - 1) * _state.get_theme_constant("line_spacing")
	by_code.add_child(_state)
	var row := Kit.row(4)
	_field = Kit.field("[code_hint]", 0, CharacterCode.TEXT_MOST, Kit.BUTTON_H)
	_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	_field.text_changed.connect(func(_t: String) -> void: _tell())
	_field.text_submitted.connect(func(_t: String) -> void: by_its_code())
	row.add_child(_field)
	row.add_child(Kit.icon_button("paste", "[paste]", _paste, Kit.BUTTON_H))
	by_code.add_child(row)
	_go = Kit.accent_button("[load_by_code]", by_its_code, 0, ROW_H)
	by_code.add_child(_go)
	by_file.add_child(Kit.section("chest", "", "[from_a_file]"))
	_told = Kit.note("[a_file_of_all_saves_will_do]")
	by_file.add_child(_told)
	var pick := Kit.button("[pick_a_file_dots]", func() -> void: load(LOAD_FILE).ask(game, self, _taken_in), 0, ROW_H)
	pick.disabled = not SavesFile.can_use()
	if pick.disabled:
		_told.text = "[no_files_here]"
	by_file.add_child(pick)
	_tell()
	show_fitted()


func back() -> void:
	closed.emit(starts_again)


func layout(screen: Vector2) -> void:
	var double := Kit.double_fits(screen, MARGIN)
	_halves.vertical = not double
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else GAP + 2)
	for half: VBoxContainer in _halves.get_children():
		half.custom_minimum_size.x = Kit.ROW if double else Kit.WIDTH


## The line over the field: how far the code typed is, and what «Загрузить по коду» would do.
func _tell() -> void:
	var typed := CharacterCode.symbols_of(_field.text)
	var code := CharacterCode.read(_field.text)
	var strange := ""
	for c in typed:
		if not c in CharacterCode.SYMBOLS:
			strange = c
			break
	var text := "[load_by_code_about]"
	var color := UiStyle.MUTED
	if typed == "":
		pass
	elif strange != "":
		text = Lang.f("[no_such_symbol]", [strange])
		color = UiStyle.DANGER
	elif typed.length() < CharacterCode.LENGTH:
		text = Lang.f("[symbols_left]", [CharacterCode.LENGTH - typed.length()])
	elif code == "":
		text = "[code_is_wrong]"
		color = UiStyle.DANGER
	elif code == PlayerCode.known():
		text = "[code_is_yours]"
		code = ""
	elif PlayerCode.given_up(code):
		text = "[you_changed_this_code]"
		color = UiStyle.DANGER
		code = ""
	else:
		text = "[code_is_right]"
		color = UiStyle.GOOD
	_state.text = text
	_state.add_theme_color_override("font_color", color)
	_go.disabled = code == ""


func _paste() -> void:
	Clipboard.ask_paste()
	_look_pasted()


func _look_pasted() -> void:
	match Clipboard.paste_state():
		Clipboard.PASTE_GOT:
			_field.text = Clipboard.pasted_text().strip_edges().left(CharacterCode.TEXT_MOST)
			_tell()
		Clipboard.PASTE_WAITING:
			get_tree().create_timer(LOOK_EVERY).timeout.connect(_look_pasted)
		_:
			# The browser gives no text by itself: the field takes it from the keyboard's own menu.
			_field.grab_focus()


func by_its_code() -> void:
	if _go.disabled:
		return
	_field.release_focus()
	starts_again = game.save.change_player(func() -> bool:
		return PlayerCode.take(CharacterCode.read(_field.text), ServerList.player_name()))
	closed.emit(true)


# --- What LoadFile asks of the window over which a file is taken ------------------------------------

## A world of another player came with the file: it is in the list of worlds.
func _taken_in(w: Dictionary) -> void:
	tell(Lang.line("[world_is_here_day]", [w.day]))


func tell(text: String, ok: Variant = true) -> void:
	_told.text = text if text != "" else "[a_file_of_all_saves_will_do]"
	_told.add_theme_color_override("font_color", UiStyle.MUTED if text == "" or ok == null else (UiStyle.GOOD if ok else UiStyle.DANGER))


## The file had a character, who goes on here (`again`: once the game starts again).
func character_came(again: bool) -> void:
	starts_again = again
	closed.emit(true)


func start_again() -> void:
	game.restart(false)
