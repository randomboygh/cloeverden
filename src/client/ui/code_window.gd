extends "res://src/client/ui/kit/window.gd"
## «Код персонажа» (backlog 2ю item 4, docs/systems/network/identity.md): the code by which every server knows the
## player's character (PlayerCode), opened from «Мультиплеер» and from «Персонаж» of «Присоединиться». Two halves, one
## over the other upright, side by side on a wide screen:
## «Ваш код»: hidden behind dots each time the window opens and whenever the game is left for another app, «Показать»,
## «Скопировать» (without showing it), who has it may come in with it, «Сменить код» in two taps, and the servers that
## have not met the player by this code yet. A device that never came to a server has none.
## «Код с другого устройства»: a field and a button that pastes into it; as it is typed the line over it tells how many
## symbols are left or that one is wrong. «Играть этим персонажем» goes on as that character; this device's own is set
## aside and waits below, «Вернуть». Neither while the player is on a server: it has them as who they came in as.

const Lang := preload("res://src/shared/content/lang.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")

const GAP := 6
const ROW_H := 34
## Seconds between two looks whether the clipboard has the code, or its text has come (Clipboard).
const LOOK_EVERY := 0.2
## The room between the groups of a code in the well.
const GROUPS_GAP := 14
## The width of «Назад» and of «Вернуть» in the row of a character set aside.
const SMALL := 96
## The lines the words over the code and those over the field keep the room of, so that the window stands still as they
## change.
const ABOUT_LINES := 4
const STATE_LINES := 2

signal closed

## The game, or the menu's stand-in for it (start.gd).
var game
var _halves: BoxContainer
var _own: VBoxContainer
var _other: VBoxContainer
## The labels of the code's groups; whether it is shown.
var _groups: Array[Label] = []
var _shown := false
var _show: Button
var _copy: Button
var _change: Button
var _warning: Label
var _field: LineEdit
## The line over the field: what it is for, then how far the code typed is.
var _state: Label
var _foot: HBoxContainer
var _back: Button
var _go: Button
var _taps := TwoTap.new()
## What the last thing done came to, said in green in the place of what the code is for; "" none.
var _done := ""


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[character_code]", 8)
	_halves = BoxContainer.new()
	box.add_child(_halves)
	_own = Kit.column(GAP)
	_other = Kit.column(GAP)
	for half: VBoxContainer in [_own, _other]:
		half.custom_minimum_size.x = Kit.WIDTH
		_halves.add_child(half)
	_fill_other()
	_foot = Kit.row(GAP)
	_back = Kit.button("[back]", back, SMALL, ROW_H)
	_foot.add_child(_back)
	_go = Kit.accent_button("[play_this_character]", _take, 0, ROW_H)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(_go)
	box.add_child(_foot)
	# One that has been on servers has a character there: its code is worked out as it is first asked for.
	set_process(PlayerCode.known() == "" and not ServerList.recent().is_empty() and PlayerCode.mine() == "")
	_fill_own()
	_tell()
	show_fitted()


## While a browser makes the device's key pair the code is worked out of (PlayerCode.mine).
func _process(_delta: float) -> void:
	if PlayerCode.mine() != "":
		set_process(false)
		_fill_own()
		_tell()


## Whether the player is on a server now, one made here too.
func _on_server() -> bool:
	return game.link.hosted != null or game.link.join_url != "" and game.link.welcomed() and game.link.join_error == ""


## The two halves one over the other, or side by side where the screen has the room.
func layout(screen: Vector2) -> void:
	var double := Kit.double_fits(screen, MARGIN)
	_halves.vertical = not double
	_halves.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else GAP + 2)
	for half: VBoxContainer in [_own, _other]:
		half.custom_minimum_size.x = Kit.ROW if double else Kit.WIDTH
	# Side by side each button stands under its half.
	_foot.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else GAP)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL if double else Control.SIZE_FILL


func back() -> void:
	closed.emit()


## The game left for another app: what its picture there shows is no code.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and _shown:
		_reveal(false)


# «Ваш код».

func _fill_own() -> void:
	Kit.clear(_own)
	_groups.clear()
	_taps.disarm()
	_shown = false
	_own.add_child(Kit.section("key", "[your_code]", "[your_code]"))
	if PlayerCode.known() == "":
		_say(_own, "[your_code_will_come]")
		return
	ServerList.knows_code(true)
	var about := _say(_own, _done if _done != "" else "[your_code_about]", UiStyle.GOOD if _done != "" else UiStyle.MUTED)
	_keep_lines(about, ABOUT_LINES)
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
	_own.add_child(well)
	var buttons := Kit.row(GAP)
	_show = Kit.button("[show_code]", func() -> void: _reveal(not _shown))
	_copy = Kit.button("[copy]", _copy_code)
	_copy.icon = UiStyle.icon("copy")
	for b: Button in [_show, _copy]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		buttons.add_child(b)
	_own.add_child(buttons)
	_warning = _say(_own, "[who_knows_the_code]", UiStyle.ACCENT)
	_keep_lines(_warning, STATE_LINES)
	_change = Kit.button("[change_code]", _change_code)
	_own.add_child(_change)
	var waits := PlayerCode.not_met()
	if not waits.is_empty():
		_say(_own, Lang.f("[new_code_works_after_a_visit]" if PlayerCode.changed() else "[code_works_after_a_visit]", [", ".join(waits)]),
			UiStyle.ACCENT)
	_say(_own, "[code_leaves_worlds]")
	_reveal(false)


func _reveal(on: bool) -> void:
	_shown = on
	var code := PlayerCode.known()
	for i in _groups.size():
		_groups[i].text = code.substr(i * CharacterCode.GROUP, CharacterCode.GROUP) if on else "•".repeat(CharacterCode.GROUP)
		_groups[i].add_theme_color_override("font_color", UiStyle.INK if on else UiStyle.MUTED)
	_show.text = "[hide_code]" if on else "[show_code]"
	_show.icon = UiStyle.icon("eye_off" if on else "eye")


func _copy_code() -> void:
	# A phone's keyboard closed first: under it a browser copies only later (Clipboard).
	if _field.has_focus():
		_field.release_focus()
	if Clipboard.copy(CharacterCode.shown(PlayerCode.known())):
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
	if not _taps.ask(_change):
		_warning.text = "[change_code_about]"
		return
	PlayerCode.change()
	_done = "[code_changed]"
	_fill_own()
	_reveal(true)
	_tell()


# «Код с другого устройства».

func _fill_other() -> void:
	Kit.clear(_other)
	_other.add_child(Kit.section("device", "[code_of_another_device]", "[code_of_another_device]"))
	_state = _say(_other, "")
	_keep_lines(_state, STATE_LINES)
	var row := Kit.row(4)
	_field = Kit.field("[code_hint]", 0, 0, Kit.BUTTON_H)
	_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	_field.text_changed.connect(func(_t: String) -> void: _tell())
	_field.text_submitted.connect(func(_t: String) -> void: _take())
	row.add_child(_field)
	row.add_child(Kit.icon_button("paste", "[paste]", _paste, Kit.BUTTON_H))
	_other.add_child(row)
	var aside := PlayerCode.aside()
	if aside.is_empty():
		return
	_other.add_child(Kit.section("person", "[characters_of_before]", "[characters_of_before]"))
	for i in aside.size():
		var line := Kit.row(GAP)
		var words := UiStyle.label(_of_before(aside[i]))
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.add_theme_constant_override("line_spacing", 4)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Kit.text_room(words)
		line.add_child(words)
		var b := Kit.button("[bring_back]", _go_back.bind(i), SMALL)
		b.disabled = _on_server()
		line.add_child(b)
		_other.add_child(line)


## The two lines of a character set aside: its name and when it was played here last.
static func _of_before(a: Dictionary) -> String:
	var d := Time.get_datetime_dict_from_unix_time(a.until + Time.get_time_zone_from_system().bias * 60)
	var name: String = a.name if a.name != "" else Lang.t("[character]")
	return "%s\n%s" % [name, Lang.f("[was_here_till]", ["%02d.%02d.%d" % [d.day, d.month, d.year]])]


## The line over the field: how far the code typed is, and what «Играть этим персонажем» would do.
func _tell() -> void:
	var typed := CharacterCode.symbols_of(_field.text)
	var code := CharacterCode.read(_field.text)
	var strange := ""
	for c in typed:
		if not c in CharacterCode.SYMBOLS:
			strange = c
			break
	var text := "[code_of_another_device_about]" if not _on_server() else "[leave_the_server_first]"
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
	elif _on_server():
		code = ""
	else:
		text = "[code_is_right_yours_stays]" if PlayerCode.known() != "" else "[code_is_right]"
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
			_field.text = Clipboard.pasted_text().strip_edges().left(64)
			_tell()
		Clipboard.PASTE_WAITING:
			get_tree().create_timer(LOOK_EVERY).timeout.connect(_look_pasted)
		_:
			# The browser gives no text by itself: the field takes it from the keyboard's own menu.
			_field.grab_focus()


func _take() -> void:
	if _go.disabled or not PlayerCode.take(CharacterCode.read(_field.text), ServerList.player_name()):
		return
	_field.release_focus()
	_done = "[this_character_plays_now]"
	_fill_other()
	_fill_own()
	_tell()


func _go_back(i: int) -> void:
	if PlayerCode.go_back(i, ServerList.player_name()):
		_done = "[your_character_is_back]"
		_fill_other()
		_fill_own()
		_tell()


## Label `l` as tall as `lines` lines, its words in the middle when they are fewer.
static func _keep_lines(l: Label, lines: int) -> void:
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := UiStyle.font()
	l.custom_minimum_size.y = lines * f.get_height(UiStyle.FONT_SIZE) + (lines - 1) * l.get_theme_constant("line_spacing")


func _say(to: VBoxContainer, text: String, color := UiStyle.MUTED) -> Label:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	to.add_child(l)
	return l
