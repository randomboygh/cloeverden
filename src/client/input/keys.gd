extends RefCounted
## The game's keys: one table of the actions a key does (ACTIONS), the keys each is bound to,
## and the player's own bindings over the defaults, set in «Настройки → Управление → Клавиши»
## (keys_page.gd) and kept in section "keys" of the settings' file (load_from, save_to). Every
## handler of a game key asks here (`hit` for a press, `held` for a key held down) instead of
## naming a keycode, and every hint naming a key (the help in the corner, the hotbar's numbers,
## the buttons' tips) takes its name from here (`name_of`, `names`), so they follow a rebinding.
##
## Keys are physical keycodes: the place on the keyboard, whatever its layout. A key does one
## action: `bind` takes it from another action that had it. Fixed, never in the table: Esc (the
## menu, back, a way out of anything, also of a rebinding), Ctrl+Z / Ctrl+Y in the build mode,
## the mouse's buttons and wheel, and the arrows, Enter and Space in the menus' lists.
## A gamepad later adds its own column to the same table (docs/systems/input.md).

const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The groups of the table, in the order the keys page shows them: key, icon, name.
const GROUPS := [
	["move", "person", "[keys_moving]"],
	["hands", "take", "[keys_hands]"],
	["windows", "menu", "[keys_windows]"],
	["camera", "turn_right", "[keys_camera]"],
	["build", "hammer", "[keys_building]"],
	["test", "chart", "[keys_testing]"],
]
## Every action: id, its group, its name (a phrase), its default keys (one or two).
## The test group works only in developer mode (Controls._playtest_keys) and is shown there only.
const ACTIONS := [
	["walk_up", "move", "[key_walk_up]", [KEY_W, KEY_UP]],
	["walk_down", "move", "[key_walk_down]", [KEY_S, KEY_DOWN]],
	["walk_left", "move", "[key_walk_left]", [KEY_A, KEY_LEFT]],
	["walk_right", "move", "[key_walk_right]", [KEY_D, KEY_RIGHT]],
	["jump", "move", "[key_jump]", [KEY_SPACE]],
	["dive", "move", "[key_dive]", [KEY_U]],
	["sneak", "move", "[key_sneak]", [KEY_SHIFT]],
	["dash", "move", "[key_dash]", [KEY_N]],
	["act", "hands", "[key_act]", [KEY_F]],
	["work_lock", "hands", "[key_work_lock]", [KEY_L]],
	["tool", "hands", "[key_tool]", [KEY_V]],
	["whistle", "hands", "[key_whistle]", [KEY_J]],
	["action_hint", "hands", "[key_action_hint]", [KEY_ALT]],
	["slot_1", "hands", "[key_slot_1]", [KEY_1]],
	["slot_2", "hands", "[key_slot_2]", [KEY_2]],
	["slot_3", "hands", "[key_slot_3]", [KEY_3]],
	["slot_4", "hands", "[key_slot_4]", [KEY_4]],
	["slot_5", "hands", "[key_slot_5]", [KEY_5]],
	["slot_6", "hands", "[key_slot_6]", [KEY_6]],
	["slot_7", "hands", "[key_slot_7]", [KEY_7]],
	["slot_8", "hands", "[key_slot_8]", [KEY_8]],
	["bag", "windows", "[key_bag]", [KEY_I, KEY_TAB]],
	["book", "windows", "[knowledge_book]", [KEY_K]],
	["map", "windows", "[key_map]", [KEY_M]],
	["chat", "windows", "[key_chat]", [KEY_ENTER, KEY_KP_ENTER]],
	["gestures", "windows", "[key_gestures]", [KEY_C]],
	["help", "windows", "[key_help]", [KEY_H]],
	["photo", "windows", "[key_photo]", [KEY_P]],
	["stats", "windows", "[key_stats]", [KEY_F3]],
	["cut_down", "camera", "[key_cut_down]", [KEY_Q, KEY_PAGEDOWN]],
	["cut_up", "camera", "[key_cut_up]", [KEY_E, KEY_PAGEUP]],
	["cut_reset", "camera", "[key_cut_reset]", [KEY_R]],
	["turn_left", "camera", "[key_turn_left]", [KEY_BRACKETLEFT]],
	["turn_right", "camera", "[key_turn_right]", [KEY_BRACKETRIGHT]],
	["tilt_down", "camera", "[key_tilt_down]", [KEY_MINUS]],
	["tilt_up", "camera", "[key_tilt_up]", [KEY_EQUAL]],
	["turn_reset", "camera", "[key_turn_reset]", [KEY_BACKSLASH]],
	["shadows", "camera", "[key_shadows]", [KEY_G]],
	["leave_mode", "build", "[key_leave_mode]", [KEY_B]],
	["build_turn", "build", "[key_build_turn]", [KEY_Y]],
	["next_season", "test", "[key_next_season]", [KEY_Z]],
	["rain", "test", "[key_rain]", [KEY_X]],
	["fast_time", "test", "[key_fast_time]", [KEY_T]],
	["ai_debug", "test", "[key_ai_debug]", [KEY_F4]],
]
## The meta of a control whose hint names a key (`tip`, ButtonTips).
const TIP := &"key_tip"
## How many keys an action can have.
const SLOTS := 2
## Keys never bound: they keep their fixed work (see above).
const FIXED := [KEY_ESCAPE]
## The names of the keys whose own name is long or not what is printed on them; a phrase where
## it has words (Пробел).
const NAMES := {
	KEY_SPACE: "[key_name_space]", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_MINUS: "-",
	KEY_EQUAL: "=", KEY_BACKSLASH: "\\", KEY_SLASH: "/", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'",
	KEY_COMMA: ",", KEY_PERIOD: ".", KEY_QUOTELEFT: "`", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn",
	KEY_UP: "[key_name_up]", KEY_DOWN: "[key_name_down]", KEY_LEFT: "[key_name_left]",
	KEY_RIGHT: "[key_name_right]", KEY_KP_ENTER: "NumEnter", KEY_BACKSPACE: "Bksp", KEY_DELETE: "Del",
	KEY_INSERT: "Ins", KEY_CTRL: "Ctrl", KEY_CAPSLOCK: "Caps",
}

## The player's bindings that differ from the defaults: action id → its keys.
static var _own := {}
## Key → the action it does, made from the defaults and _own (`_index`).
static var _by_key := {}
## Action id → its keys, as bound now.
static var _keys := {}
## Bumped at each change, so a hint shown can tell it is old (Hud, the hotbar).
static var version := 0


## The keys of action `id` as bound now (physical keycodes, 0 to SLOTS).
static func keys_of(id: String) -> Array:
	if _keys.is_empty():
		_index()
	return _keys.get(id, [])


## The action key `code` does, or "".
static func action_of(code: int) -> String:
	if _keys.is_empty():
		_index()
	return _by_key.get(code, "")


## Whether `event` is a press (or a release, as it is) of a key of action `id`.
static func hit(event: InputEvent, id: String) -> bool:
	return event is InputEventKey and event.physical_keycode != KEY_NONE \
			and event.physical_keycode in keys_of(id)


## Whether a key of action `id` is held down now.
static func held(id: String) -> bool:
	for k: int in keys_of(id):
		if Input.is_physical_key_pressed(k):
			return true
	return false


## The hotbar slot (0..7) that `event` picks, or -1.
static func slot_of(event: InputEvent) -> int:
	if not event is InputEventKey:
		return -1
	var id := action_of(event.physical_keycode)
	return int(id.substr(5)) - 1 if id.begins_with("slot_") else -1


## The name of key `code` as a player reads it: a phrase for the few with words.
static func name_of(code: int) -> String:
	if NAMES.has(code):
		return NAMES[code]
	return OS.get_keycode_string(code)


## The names of action `id`'s keys, the first only unless `all`; "" when it has none.
## Names that are phrases are translated here: the result goes into templates as it is.
static func names(id: String, all := false) -> String:
	var out: PackedStringArray = []
	for k: int in keys_of(id):
		out.append(Lang.t(name_of(k)))
		if not all:
			break
	return " / ".join(out)


## The table row of action `id` (see ACTIONS), or [].
static func action(id: String) -> Array:
	for a: Array in ACTIONS:
		if a[0] == id:
			return a
	return []


## The default keys of action `id`.
static func defaults_of(id: String) -> Array:
	var a := action(id)
	return a[3] if not a.is_empty() else []


## Binds key `code` to slot `slot` of action `id` (code 0 clears the slot). The key is taken
## from any other action that had it. Returns the action it was taken from, or "".
static func bind(id: String, slot: int, code: int) -> String:
	if code in FIXED or action(id).is_empty():
		return ""
	var taken := ""
	if code != KEY_NONE:
		var had := action_of(code)
		if had != "" and had != id:
			taken = had
			_put(had, keys_of(had).filter(func(k: int) -> bool: return k != code))
	var keys: Array = keys_of(id).duplicate()
	keys.erase(code)
	if code == KEY_NONE:
		if slot < keys.size():
			keys.remove_at(slot)
	else:
		keys.insert(mini(slot, keys.size()), code)
	_put(id, keys.slice(0, SLOTS))
	Journal.info("input", "key %d bound to %s" % [code, id] if code != KEY_NONE else "key slot %d of %s cleared" % [slot, id])
	return taken


## Every action back to its default keys.
static func reset() -> void:
	_own = {}
	_index()
	Journal.info("input", "keys back to their defaults")


## Whether every key is as the game comes.
static func are_defaults() -> bool:
	return _own.is_empty()


static func _put(id: String, keys: Array) -> void:
	if keys == defaults_of(id):
		_own.erase(id)
	else:
		_own[id] = keys
	_index()


## Rebuilds _keys and _by_key: the defaults, then the player's own; a key bound by the player
## to one action leaves the defaults of another.
static func _index() -> void:
	_keys = {}
	_by_key = {}
	var mine := {}
	for id: String in _own:
		for k: int in _own[id]:
			mine[k] = id
	for a: Array in ACTIONS:
		var id: String = a[0]
		var keys: Array = _own[id] if _own.has(id) else a[3].filter(func(k: int) -> bool:
			return mine.get(k, id) == id)
		_keys[id] = keys
		for k: int in keys:
			_by_key[k] = id
	version += 1


## Reads the player's bindings from section "keys" of `cfg` (settings_store.gd): each an
## array of whole keycodes; anything else, an unknown action or a fixed key is left out.
static func load_from(cfg: ConfigFile) -> void:
	_own = {}
	if cfg.has_section("keys"):
		for id: String in cfg.get_section_keys("keys"):
			var v: Variant = cfg.get_value("keys", id)
			if action(id).is_empty() or not v is Array:
				continue
			var keys := []
			for k: Variant in v:
				if (k is int or k is float) and int(k) > 0 and not int(k) in FIXED and not int(k) in keys:
					keys.append(int(k))
			_own[id] = keys.slice(0, SLOTS)
	_index()


## Writes the player's bindings into section "keys" of `cfg`.
static func save_to(cfg: ConfigFile) -> void:
	for id: String in _own:
		cfg.set_value("keys", id, _own[id])


## The help in the corner of a computer's screen (Hud._keys): a line a few actions, their keys
## as bound now, in the language in use. An action with no key shows «?».
static func help() -> String:
	var walk := PackedStringArray()
	var short := true
	for id: String in ["walk_up", "walk_left", "walk_down", "walk_right"]:
		var n := _first(id)
		short = short and n.length() == 1
		walk.append(n)
	var lines := PackedStringArray([
		Lang.f("[key_help_walk]", ["".join(walk) if short else " ".join(walk), _first("jump")]),
		Lang.t("[key_help_mouse]"),
		Lang.f("[key_help_act]", [_first("act")]),
		Lang.f("[key_help_tool]", [_first("tool")]),
		Lang.f("[key_help_slots]", [_first("slot_1") + "–" + _first("slot_8")]),
		Lang.f("[key_help_bag]", [_first("bag")]),
		Lang.f("[key_help_book]", [_first("book")]),
		Lang.f("[key_help_cut]", [_first("cut_down"), _first("cut_up"), _first("cut_reset")]),
		Lang.f("[key_help_camera]", [_first("turn_left"), _first("turn_right"), _first("tilt_down"),
			_first("tilt_up"), _first("turn_reset")]),
		Lang.f("[key_help_stats]", [_first("stats")]),
		Lang.f("[key_help_hide]", [_first("help")]),
	])
	return "\n".join(lines)


## The name of action `id`'s first key, «?» with none.
static func _first(id: String) -> String:
	var n := names(id)
	return n if n != "" else "?"


## Gives control `c` hint `template` («Чат (%s)») naming the key of action `id` as bound when
## the hint shows (ButtonTips).
static func tip(c: Control, template: String, id: String) -> void:
	c.tooltip_text = template
	c.set_meta(TIP, id)


## The system's back gesture or button is Escape, marked `back`: in the world with nothing open the menu waits for a
## second one (Hud), an edge swipe of a thumb on the stick is no ask for it (2026-11-20).
static func press_back() -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		key.set_meta("back", true)
		Input.parse_input_event(key)
