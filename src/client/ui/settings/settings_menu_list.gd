extends "res://src/client/ui/settings/settings_menu_changes.gd"
## The settings window's part (SettingsMenu) that builds a section's rows: which section has which, the main ones and
## the folded rest, a few a frame, kept from one showing to the next, and how tall they come out.

const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const Content := preload("res://src/shared/content/content.gd")
const ModCache := preload("res://src/client/net/mod_cache.gd")
const ConsentWindow := preload("res://src/client/ui/settings/consent_window.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
## Sections as long as there is something in them: no taller page for them, they scroll.
const LISTS := ["week", "all", "marks", "system", "freezes", "errors", "last", "bench", "play", "place", "mods", "values", "journal", "reports"]
## The room between the quality preset and the settings by hand, or the rows and a
## button.
const GAP := 8

var tab_buttons := {}
## Which of the marked rows the player saw, and the tab they stand on ("settings/interface") (_paint_news).
var _sight: ListSight
var _news_of := ""
## The column the scroll shows: the column of the page shown (`list`) is its only one in sight.
var _holder: VBoxContainer
## The sections of «Настройки» and «Тестирование» once built (optimization row 18, UIAUDIO-4A: a tab built anew took
## 15-30 ms on a PC, ~0.25 s in the phone's browser), by "page/section": {list (its column), choices, actions, noted
## (its _actions and _noted), shape (_shape of its rows when built), lang (Lang.code then)}. Shown again as they are
## while their rows' shape holds, their values refreshed; built anew when it changed (a consent, the cheats, a marker).
var _kept := {}
## The tabs whose part is open, by "page/section": as the player left them, while the game runs.
var _opened := {}
## «Сохранить» beside it on the playtest page: keeps its switches for the next start
## (Settings.save_test), lit green while they are as kept.
var _keep: Button
var _kept_lit := false


## Rows `c` of a page: kept in sight as the focus moves, the window fitted to their values as they step.
func _setup_choices(c: ChoiceRows) -> void:
	c.scroll = scroll
	c.stepped.connect(_stepped)


## A row was stepped: «Сохранить» is lit as the values are.
func _stepped(_index: int) -> void:
	_light_keep()


## Adds rows `rows` (section_rows) to the column shown (`list`) and its rows (`choices`).
func _add_rows(rows: Array) -> void:
	for r in rows:
		if r == null:
			var gap := Control.new()
			gap.custom_minimum_size.y = GAP
			list.add_child(gap)
		elif r is Dictionary and r.has("marker"):
			_add_marker(r.marker)
		elif r is Dictionary and r.has("place"):
			_add_place(r.color, r.place, r.cell, r.tip)
		elif r is Dictionary and r.has("coords"):
			_add_coords()
		elif r is Dictionary and r.has("move_coords"):
			_add_move_coords()
		elif r is Dictionary and r.has("section"):
			list.add_child(Kit.section(r.section, r.title, r.title))
		elif r is Dictionary and r.has("fold"):
			_add_part(r)
		elif r is Dictionary and r.has("player"):
			choices.add(_grid(), r.player, ["[off]", "[on]"], r.shows, r.turns, {"as_is": true})
		elif r is Dictionary and r.has("note"):
			var l := _note(r.note)
			_grid().add_child(l)
			if r.has("id"):
				_noted[r.id] = l
		elif r is Dictionary:
			var b := _add_action(r.action, r.do, r.get("confirm", false), _about_of(r))
			b.disabled = not r.get("works", true)
			b.modulate.a = 0.4 if b.disabled else 1.0
			if r.get("leads", false):
				Kit.leads(b)
			if r.has("id"):
				# What it says of its work never widens the window.
				b.clip_text = true
				b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				_actions[r.id] = b
				# Its novelty mark's id (NewsMarks): "settings/<tab>/<id>".
				b.set_meta("news_id", "%s/%s" % [_filled, r.id])
		else:
			_add_row(r[0], r[1], r[2], r[3], r[4] if r.size() > 4 else "", r[5] if r.size() > 5 else Callable(), _about_of(r))


## Adds the strip «Дополнительные настройки» and under it the part it folds, of the rows `r.fold`: they are built now where
## the player left the part open, else while the tab is looked at (_build_more).
func _add_part(r: Dictionary) -> void:
	var strip := FoldStrip.new("sliders", "[more_settings]")
	strip.tell(str(r.count))
	strip.turned.connect(_turn_part)
	list.add_child(strip)
	var part := FoldPart.new(strip)
	list.add_child(part)
	# The strip takes the focus after the last of the main rows: Enter on it opens or folds the part.
	choices.add_custom(strip.name_label(), func() -> void: _turn_part(not part.open))
	_more.merge({"part": part, "way": _filled, "left": r.fold, "main": choices.rows.size(),
		"marks": r.fold.map(func(row: Variant) -> String:
			return "%s/%s" % [_filled, row.id if row is Dictionary and row.has("id") else key_of(row)])})
	if _opened.has(_filled):
		_build_more()
		choices.unfold()
		part.put(true)


## Builds `n` of the rows not built yet of the tab's part, all of them by itself.
func _build_more(n := 0) -> void:
	if _more.is_empty() or _more.left.is_empty():
		return
	var rows: Array = _more.left if n <= 0 else _more.left.slice(0, n)
	_more.left = _more.left.slice(rows.size())
	var was := list
	list = _more.part.column
	choices.unfold()
	_add_rows(rows)
	if not _more.part.open:
		choices.fold(_more.main)
	list = was
	if _more.left.is_empty():
		_pad_grids()


## The strip of the tab was tapped: what it folds opens (`on`) or folds, the window and its list along with it.
func _turn_part(on: bool) -> void:
	_build_more()
	if on:
		_opened[_more.way] = true
		choices.unfold()
	else:
		_opened.erase(_more.way)
		NewsMarks.saw(_sight, _more.marks)
		choices.fold(_more.main)
	_more.part.turn(on, self, scroll)
	_paint_news(page)


## A part on the move stands as it is to be: something else is about to show.
func _finish_part() -> void:
	if not _more.is_empty():
		_more.part.finish()


## The novelty marks (NewsMarks) of page `which`: a dot on a tab with a marked row under it (a frame on a marked tab
## of «Что нового», seen as it shows), the marked rows of the tab shown lit. Those the player sees (_sight) go out
## once the tab is left (NewsMarks.saw), not when it is filled anew where it stands.
func _paint_news(which: String) -> void:
	var shown := "%s/%s" % [which, sections.get(which, "")]
	if shown != _news_of:
		NewsMarks.saw(_sight)
		_news_of = shown
	if not (which in ["settings", "changes"]):
		return
	for k: String in tab_buttons:
		NewsMarks.paint(tab_buttons[k], "%s/%s" % [which, k])
	if which == "settings":
		# What is new among the folded rows has its dots on their strip.
		var folded: Array = [] if _more.is_empty() or _more.part.open else _more.marks
		if not _more.is_empty():
			NewsMarks.lead(_more.part.strip, folded)
		NewsMarks.paint_page(choices.boxes() + _actions.values().filter(func(b: Button) -> bool:
			return folded.is_empty() or not _more.part.is_ancestor_of(b)), shown, _sight, folded)
	else:
		NewsMarks.see(shown)
		Updates.see()


## A new kept section `key` of rows shaped `shape` (_kept): its column (hidden) and its rows become `list`,
## `choices`, `_actions`, `_noted` and `_more`.
func _new_kept(key: String, shape: Array) -> void:
	list = Kit.column(4)
	list.visible = false
	_holder.add_child(list)
	choices = ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
	_setup_choices(choices)
	_actions = {}
	_noted = {}
	_more = {}
	_filled = key
	_kept[key] = {"list": list, "choices": choices, "actions": _actions, "noted": _noted, "more": _more, "shape": shape,
		"lang": Lang.code}


## Builds one section of «Настройки» not built yet, hidden, as it will show (_kept), while the window is closed: the
## pause menu does it a section a frame (Hud._ahead) so a first tap on a tab builds nothing (UIAUDIO-4B). Whether
## one was built (false: all are).
func build_ahead() -> bool:
	if visible:
		return false
	for sec: Array in tabs_of("settings"):
		var key := "settings/%s" % sec[0]
		if _kept.has(key):
			continue
		var rows := section_rows(sec[0])
		var shape := _shape(rows)
		if shape.is_empty():
			continue
		var was := [list, choices, _actions, _noted, _more]
		_new_kept(key, shape)
		_add_rows(rows)
		# Its heights measured too (_cells), or the window would measure every section's as it opens.
		_height(rows, 1)
		list = was[0]
		choices = was[1]
		_actions = was[2]
		_noted = was[3]
		_more = was[4]
		return true
	return false


## A kept section shown again: the buttons and notes that say how a work goes on themselves (saves_told,
## _bench_picked) say what rows `rows` give again, as a section built anew did.
func _renew_kept(rows: Array) -> void:
	for r: Variant in rows + _part_of(rows):
		if not (r is Dictionary and r.has("id")):
			continue
		var b: Button = _actions.get(r.id)
		if b != null and r.has("action"):
			b.text = r.action
			UiStyle.plain(b)
		var l: Label = _noted.get(r.id)
		if l != null and r.has("note"):
			l.text = r.note


## What rows `rows` (section_rows) show, without their Callables: two lists alike build alike rows. A marker's row
## shows the marker as it is now.
func _shape(rows: Array) -> Array:
	var out := []
	for r: Variant in rows:
		if r == null:
			out.append(null)
		elif r is Dictionary:
			var d := {}
			for k: String in r:
				if k == "fold":
					d[k] = _shape(r[k])
				elif not r[k] is Callable:
					d[k] = r[k]
			if r.has("marker"):
				d.marker = game.markers.list[r.marker].duplicate(true)
			out.append(d)
		else:
			out.append([r[0], r[1], r[4] if r.size() > 4 else "", _about_of(r)])
	return out


## Every row of section `key`, as section_rows tells.
func _all_rows(key: String) -> Array:
	match key:
		"world":
			return _world_rows()
		"server":
			return _server_rows()
		"player":
			return _player_rows()
		"caves":
			return _cave_rows()
		"marks":
			return _marks_rows()
		"debug":
			return _debug_rows()
		"game":
			return _game_rows()
		"other":
			return _other_rows()
		"controls":
			return _controls_rows()
		"interface":
			return _interface_rows()
		"sound":
			return _sound_rows()
		"graphics":
			return _graphics_rows()
	return []


## A consent of «Конфиденциальность» turned on, asked first (ConsentWindow over this
## window: nothing changes but on «Согласиться»), or off, at once; the section «Отладка»
## comes and goes with «Аналитика» (diag_rows).
func _ask_consent(which: String, on: bool) -> void:
	if not on:
		game.settings.set_consent(which, false)
		_fill.call_deferred()
		return
	var w := ConsentWindow.new(which)
	w.answered.connect(_consent_answered.bind(which))
	# A system window as the settings are (Hud.SYSTEM_MENU): opened after them, it stands over them
	# (keep_system_on_top lifted the settings over it, 2026-12-22).
	w.add_to_group("system_menu")
	get_parent().add_child(w)


func _consent_answered(yes: bool, which: String) -> void:
	if yes:
		game.settings.set_consent(which, true)
	_fill()


## The `other` tab: whether the detailed options show too (MainOptions), the saves put into a file and taken from one
## («Сохранения», _saves_rows), the consents to the journal's windows («Конфиденциальность») and, with them, the windows
## («Отладка», diag_rows) and the benchmark (_bench_rows), the mods' files taken from servers, and one's own mods.
func _other_rows() -> Array:
	var s = game.settings
	return [_all_switch()] + _saves_rows() + [
		# The consents to the journal's windows (docs/PRIVACY.md): asked when turned on
		# (ConsentWindow), taken back at a tap.
		_section("shield", "[privacy]"),
		["[analytics]", ["[off]", "[on]"],
			func() -> int: return int(s.analytics),
			func(i: int) -> void: _ask_consent("analytics", i == 1)],
		["[help_improve]", ["[off]", "[on]"],
			func() -> int: return int(s.improve),
			func(i: int) -> void: _ask_consent("improve", i == 1)],
		{"action": "[privacy_policy]", "leads": true, "do": func() -> void: open("privacy", "settings")},
	] + diag_rows() + _bench_rows() + [
		# The mods' files taken from servers (decision 189, ModCache): how much is
		# kept, and a button that empties it (but for the server played on now).
		_section("server", "[server_data]"),
		{"note": Lang.line("[mod_files_from_servers_s]", ["%.1f" % (ModCache.size() / 1048576.0)])},
		{"action": "[clear_server_data]", "confirm": true, "do": func() -> void:
			ModCache.clear(ModCache.in_use(Content.served))
			_fill.call_deferred()},
	] + _own_mods_rows()


## How tall `rows` (see section_rows) stand in the list in `columns` columns: the rows
## between gaps fill a grid, a line of it as tall as its tallest cell.
func _height(rows: Array, columns: int) -> int:
	var h := 0
	var children := 0
	var cells: Array[int] = []
	for r in rows + [null]:
		if r != null and not _is_section(r) and not (r is Dictionary and r.has("fold")):
			cells.append(_cell_height(r))
			continue
		if not cells.is_empty():
			for i in range(0, cells.size(), columns):
				h += cells.slice(i, i + columns).max() + (4 if i > 0 else 0)
			children += 1
			cells.clear()
	for r in rows:
		if r == null:
			h += GAP
			children += 1
		elif _is_section(r):
			h += maxi(Kit.SECTION_H, UiStyle.icon(r.section).get_height())
			children += 1
		elif r is Dictionary and r.has("fold"):
			h += FoldStrip.TALL + (_height(r.fold, columns) if r.get("open", false) else 0)
			children += 2
	return h + maxi(0, children - 1) * 4


## How tall row `r` of section_rows stands: what is said under its name counted, and a note's lines (_note).
func _cell_height(r: Variant) -> int:
	var noted: bool = r is Dictionary and r.has("note")
	var words: Variant = r.note if noted else _about_of(r)
	if words is String and words == "":
		return ARROW
	var key := [Lang.code, r is Array and ChoiceRows.switch_on(r[1]) >= 0, noted, words]
	if not _cells.has(key):
		_cells[key] = ceili(maxf(ARROW, UiStyle.text_tall([words], ROW_WIDTH)) if noted
			else choices.tall(r[1] if r is Array else [], words))
	return _cells[key]

## The heights worked out (_cell_height), by the language, the kind of the cell and its words: measuring them all takes a
## while on a phone, and the window asks for them each time it is laid out.
var _cells := {}


## «Сохранить» green while the playtest switches are as saved.
func _light_keep() -> void:
	var lit: bool = page == "test" and game.settings.test_kept()
	if lit != _kept_lit:
		_kept_lit = lit
		UiStyle.succeed(_keep, lit)


## How tall the longest section of page `which` (see PAGES) stands in `n` columns, its part as the player left it (_opened)
## or `folded`.
func _page_height(which: String, n: int, folded := false) -> int:
	var tallest := 0
	for sec in tabs_of(which):
		if not sec[0] in LISTS:
			var rows := section_rows(sec[0])
			if not folded and _opened.has("%s/%s" % [which, sec[0]]) and not _part_of(rows).is_empty():
				rows.back().open = true
			tallest = maxi(tallest, _height(rows, n))
	return tallest
