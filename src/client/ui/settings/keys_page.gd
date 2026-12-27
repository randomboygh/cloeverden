extends RefCounted
## «Клавиши» ("keys" page of settings_menu.gd, opened from «Интерфейс» on a computer): every
## action of the key table (Keys) under its group's strip, a row each: its name and its two
## keys as buttons. A tap on a key waits for the next key pressed (lit amber): that key is
## bound there and taken from any action that had it (the line on top says from which);
## Backspace or Delete empties the place, Esc gives up. «По умолчанию» puts every key back.
## The playtest keys show only in developer mode, where they work.

const Keys := preload("res://src/client/input/keys.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The width of a key's button, in UI pixels; the name takes the rest of the row.
const KEY_WIDTH := 76

## The settings window this page is shown in.
var menu
## The key waited for: {"id", "slot"}, or empty.
var _waiting := {}
## Action id → its key buttons.
var _buttons := {}
## The line on top: how to change a key, then what the last change did.
var _line: Label


func _init(settings_menu) -> void:
	menu = settings_menu


## Adds the page's rows to the menu's list (settings_menu._fill).
func fill() -> void:
	_waiting = {}
	_buttons = {}
	_line = menu._paragraph("[keys_how]", UiStyle.MUTED)
	menu.list.add_child(_line)
	for g: Array in Keys.GROUPS:
		if g[0] == "test" and not menu.game.settings.testing_unlocked:
			continue
		menu.list.add_child(Kit.section(g[1], g[2], g[2]))
		for a: Array in Keys.ACTIONS:
			if a[1] == g[0]:
				menu._grid().add_child(_row(a[0], a[2]))
	_show_keys()


## The row of action `id` named `name`: the name, then its key buttons.
func _row(id: String, name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(menu.ROW_WIDTH, menu.ARROW)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := UiStyle.label(name)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var list := []
	for slot in Keys.SLOTS:
		var b := Kit.button("", _wait.bind(id, slot), KEY_WIDTH, menu.ARROW)
		b.clip_text = true
		row.add_child(b)
		list.append(b)
	_buttons[id] = list
	return row


## Shows every action's keys as bound now, the one waited for lit.
func _show_keys() -> void:
	for id: String in _buttons:
		var keys := Keys.keys_of(id)
		for slot in Keys.SLOTS:
			var b: Button = _buttons[id][slot]
			var waits: bool = _waiting.get("id", "") == id and _waiting.get("slot", -1) == slot
			b.text = "…" if waits else (Keys.name_of(keys[slot]) if slot < keys.size() else "—")
			TabRow.light(b, waits)
			b.add_theme_color_override("font_color", UiStyle.DARK_INK if waits
					else UiStyle.INK if slot < keys.size() else UiStyle.MUTED)


## A tap on key `slot` of action `id`: waits for the key pressed next (a second tap gives up).
func _wait(id: String, slot: int) -> void:
	if _waiting.get("id", "") == id and _waiting.get("slot", -1) == slot:
		_waiting = {}
		_line.text = "[keys_how]"
	else:
		_waiting = {"id": id, "slot": slot}
		_line.text = Lang.f("[keys_press_new]", [Keys.action(id)[2]])
	_show_keys()


## Whether the page is waiting for a key.
func waiting() -> bool:
	return not _waiting.is_empty()


## A key pressed while the page waits for one (settings_menu._input): binds it, empties the
## place (Backspace, Delete) or gives up (Esc). Returns whether the event was taken.
func take(event: InputEvent) -> bool:
	if _waiting.is_empty() or not event is InputEventKey:
		return false
	if not event.pressed or event.echo:
		return true
	var code: int = event.physical_keycode
	var id: String = _waiting.id
	var slot: int = _waiting.slot
	_waiting = {}
	_line.text = "[keys_how]"
	if code == KEY_ESCAPE or code == KEY_NONE:
		pass
	elif code == KEY_BACKSPACE or code == KEY_DELETE:
		Keys.bind(id, slot, KEY_NONE)
		_changed()
	else:
		var taken := Keys.bind(id, slot, code)
		if taken != "":
			_line.text = Lang.f("[keys_taken_from]", [Keys.name_of(code), Keys.action(taken)[2]])
		_changed()
	_show_keys()
	return true


## Every key back to the game's own («По умолчанию»).
func reset() -> void:
	Keys.reset()
	_changed()


## Saves the keys and lets the HUD's hints follow them.
func _changed() -> void:
	menu.game.settings.save()
	if menu.game.hud != null:
		menu.game.hud.keys_changed()
