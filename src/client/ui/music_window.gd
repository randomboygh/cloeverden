extends "res://src/client/ui/kit/window.gd"
## The window «Играть» an instrument in the hand opens (decision 210, item 2), three tabs:
## «Вживую» — the notes as keys, each heard by everyone near as it is pressed (on a PC also
## the keys 1–8, Shift an octave up); «Мелодии» — the player's Melody.SLOTS melodies, each
## to play or to change; «Редактор» — the melody chosen on the note grid (NoteGrid): its
## name, its tracks (the tune and a part for each instrument), its pace and length, heard
## from the page shown and saved into its place. The window asks, its owner does it:
## `note` (a key pressed), `play` (a melody from its start), `stop`, `save`, `listen`.
## Under the tabs a line tells what is playing and stops it. «Вживую» folds into a strip of
## two rows of keys as tall as two hotbars (`compact`, user 2026-12-14), laid over the bar
## at the bottom of the screen (`dock` gives its place), the world seen and played in round it.

const Melody := preload("res://src/shared/game/melody.gd")
const NoteGrid := preload("res://src/client/ui/note_grid.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const TABS := ["[play_live]", "[play_melodies]", "[play_editor]"]
## The tracks of the editor: the tune, then a part for each instrument; their pictures.
const TRACK_NAMES := {"main": "[track_tune]", "pipe": "[track_pipe]", "gusli": "[track_gusli]", "drum": "[track_drum]"}
## The paces offered, in beats (two steps) a minute.
const TEMPOS := [60, 70, 80, 90, 100, 110, 120, 130, 140, 160, 180, 200]
const LENGTHS := [16, 32, 48, 64, 80, 96, 112, 128]
const ROW_H := 30
const GAP := 6

signal note(row: int)
signal play(slot: int)
signal stop
signal save(slot: int, melody: Dictionary)
signal listen(melody: Dictionary, from_step: int)

## The instrument in the hand (`pipe`, `gusli`, `drum`) and its picture by track.
var instrument := "pipe"
var pictures := {}
## The player's melodies (Melody dictionaries), SLOTS of them.
var melodies: Array = []
## The melody being written: a copy of `melodies[slot]` until saved.
var slot := 0
var draft: Dictionary
var tab := 0

var _tabs: HBoxContainer
var _pages: Array[Control] = []
var _keys: Array[Button] = []
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _title: LineEdit
var _track_tabs: HBoxContainer
var _grid: NoteGrid
var _page_label: Label
var _hold_tabs: HBoxContainer
var _choices: ChoiceRows
var _ed_body: BoxContainer
var _ed_side: VBoxContainer
var _playing: Label
var _stop: Button
var _wide := false
## Folded into the strip of keys at the bottom (`set_compact`); the last choice is kept for
## the next window while the game runs.
var compact := false
static var _last_compact := false
## The room of the bar at the bottom of the screen (the hotbar's height, as wide as a bar
## may stand there: a Rect2 in the screen's pixels): the strip lies over it, twice as tall,
## no wider than it. None: a hotbar's room across the bottom.
var dock := Callable()
var _strip: HBoxContainer
var _strip_rows: Array[HBoxContainer] = []
var _strip_side: Array[Button] = []
var _shrink: Button
var _bottom_row: HBoxContainer


func _init(instr: String, mine: Array, pics := {}) -> void:
	instrument = instr
	melodies = mine
	pictures = pics
	full = true


func _ready() -> void:
	build("", GAP)
	var parts := []
	for i in TABS.size():
		parts.append([TABS[i], "", show_tab.bind(i)])
	_tabs = TabRow.tabs(parts, ROW_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_pages.append(_live_page())
	_pages.append(_melodies_page())
	_pages.append(_editor_page())
	for p in _pages:
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(p)
	_bottom_row = _bottom()
	box.add_child(_bottom_row)
	_strip = _compact_strip()
	_strip.visible = false
	box.add_child(_strip)
	edit(0)
	show_tab(0)
	show_fitted()
	if _last_compact:
		set_compact(true)


func show_tab(i: int) -> void:
	tab = i
	for j in _pages.size():
		_pages[j].visible = j == i and not compact
		TabRow.light(_tabs.get_child(j), j == i)
	_shrink.visible = i == 0


# --- Folded: the strip of keys over the hotbar ------------------------------------

## The keys of both octaves in two rows (the upper on top) and, on the right, the buttons
## to open the whole window again and to close it, each as tall as a row.
func _compact_strip() -> HBoxContainer:
	var strip := Kit.row(4)
	var keys := Kit.column(4)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for first: int in [7, 0]:
		var row := Kit.row(4)
		for k in 8:
			var r: int = first + k
			var b := Kit.button(NoteGrid.NAMES[r % 7], Callable(), 0, Kit.SQUARE)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.button_down.connect(_key.bind(r))
			_narrow(b)
			row.add_child(b)
		keys.add_child(row)
		_strip_rows.append(row)
	strip.add_child(keys)
	var side := Kit.column(4)
	_strip_side = [Kit.icon_button("up", "[play_expand]", set_compact.bind(false)),
		Kit.icon_button("close", "[close]", back)]
	for b in _strip_side:
		side.add_child(b)
	strip.add_child(side)
	return strip


## Key `b` with little room beside its name, so eight of them fit across a phone held upright.
static func _narrow(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		# The game's own button (the theme is not the key's yet: it is out of the tree).
		var box: StyleBox = UiStyle.theme().get_stylebox(state, "Button").duplicate()
		box.content_margin_left = 1
		box.content_margin_right = 1
		b.add_theme_stylebox_override(state, box)


## Folds the window into the strip of keys at the bottom (`on`), or opens it whole again.
## Folded, it darkens nothing and lets every touch outside the strip through to the game.
func set_compact(on: bool) -> void:
	compact = on
	_last_compact = on
	if on:
		show_tab(0)
	_tabs.visible = not on
	for j in _pages.size():
		_pages[j].visible = j == tab and not on
	_bottom_row.visible = not on
	_strip.visible = on
	for c in get_children():
		if c.get_script() == Shade:
			(c as Control).visible = not on
	mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if not on:
		panel.custom_minimum_size = Vector2.ZERO
	fit()


## The hotbar's room when the owner tells none: a bar of hotbar cells at the bottom.
const BAR_H := 52.0
## The widest the strip stands, in UI pixels (a key as wide as a hotbar cell and a half).
const STRIP_MOST := 560.0


func fit() -> void:
	if not compact:
		super.fit()
		return
	var screen: Vector2 = get_parent().size
	position = Vector2.ZERO
	size = screen
	var bar: Rect2 = dock.call() if dock.is_valid() else Rect2(0, screen.y - MARGIN - BAR_H, screen.x, BAR_H)
	var h := floorf(2.0 * bar.size.y)
	var w := minf(bar.size.x, STRIP_MOST)
	# The keys share the height inside the frame: a row each, as a hotbar's cells.
	var row_h := floorf((h - UiStyle.PAD.y - UiStyle.PAD.w - 4) * 0.5)
	for row in _strip_rows:
		for b: Button in row.get_children():
			b.custom_minimum_size.y = row_h
	for b in _strip_side:
		b.custom_minimum_size = Vector2(Kit.SQUARE, row_h)
	panel.custom_minimum_size = Vector2(w, h)
	panel.reset_size()
	var s := panel.size
	var x := clampf(floorf(bar.get_center().x - s.x * 0.5), bar.position.x, maxf(bar.position.x, bar.end.x - s.x))
	panel.position = Vector2(x, bar.end.y - s.y)
	move_to_front()


# --- «Вживую» ------------------------------------------------------------------

func _live_page() -> Control:
	var page := Kit.column(GAP)
	var about := "[play_live_drum_about]" if instrument == "drum" else "[play_live_about]"
	page.add_child(Kit.note(about))
	# The upper octave on top, as the grid has it; the keys share the page's height.
	for first: int in [7, 0]:
		var name := "[upper_octave]" if first == 7 else "[lower_octave]"
		if instrument == "drum":
			name = "[drum_rim]" if first == 7 else "[drum_middle]"
		page.add_child(Kit.section("music", "", name))
		var row := Kit.row(4)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for k in 8:
			var r: int = first + k
			var b := Kit.button(NoteGrid.NAMES[r % 7], Callable(), 0, 44)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.button_down.connect(_key.bind(r))
			row.add_child(b)
			_keys.append(b)
		page.add_child(row)
	return page


func _key(row: int) -> void:
	note.emit(row)


## A key of the keyboard (1–8, Shift an octave up) as a note's row, or -1.
static func key_row(keycode: Key, shift: bool) -> int:
	var k := int(keycode) - int(KEY_1)
	if k < 0 or k > 7:
		return -1
	return mini(k + (7 if shift else 0), Melody.ROWS - 1)


## Keys 1–8 play the live keys before the hotbar takes them (Keys slot_1..8): heard here
## in `_input`, ahead of the game's own.
func _input(event: InputEvent) -> void:
	if tab != 0 or not is_visible_in_tree() or typing():
		return
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	var r := key_row(e.physical_keycode, e.shift_pressed)
	if r >= 0:
		get_viewport().set_input_as_handled()
		note.emit(r)


# --- «Мелодии» ----------------------------------------------------------------

func _melodies_page() -> Control:
	_list = Kit.column(4)
	_list_scroll = Kit.scroll(_list)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fill_list()
	return _list_scroll


func _fill_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	for i in Melody.SLOTS:
		var m: Dictionary = melodies[i] if i < melodies.size() else Melody.blank()
		var row := Kit.row(4)
		var num := UiStyle.label(str(i + 1), UiStyle.MUTED)
		num.custom_minimum_size.x = 20
		row.add_child(num)
		var name := UiStyle.label(m.title if m.title != "" else "[melody_untitled]")
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name)
		var time := UiStyle.label(_time(Melody.seconds(m)), UiStyle.MUTED)
		row.add_child(time)
		row.add_child(Kit.icon_button("play", "[play_melody]", play.emit.bind(i)))
		row.add_child(Kit.icon_button("build_draw", "[edit_melody]", _edit_tab.bind(i)))
		_list.add_child(row)


static func _time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _edit_tab(i: int) -> void:
	edit(i)
	show_tab(2)


# --- «Редактор» ---------------------------------------------------------------

func _title_typed(t: String) -> void:
	draft.title = t


func _editor_page() -> Control:
	var page := Kit.column(GAP)
	_title = Kit.field("[melody_name]", 0, Melody.MOST_TITLE)
	_title.text_changed.connect(_title_typed)
	page.add_child(_title)
	var parts := []
	for t: String in Melody.TRACKS:
		parts.append([TRACK_NAMES[t], "", _show_track.bind(t)])
	_track_tabs = TabRow.tabs(parts, ROW_H)
	page.add_child(_track_tabs)
	_ed_body = VBoxContainer.new()
	_ed_body.add_theme_constant_override("separation", GAP)
	page.add_child(_ed_body)
	_grid = NoteGrid.new()
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ed_body.add_child(_grid)
	_ed_side = Kit.column(GAP)
	_ed_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ed_body.add_child(_ed_side)
	var nav := Kit.row(4)
	nav.add_child(Kit.icon_button("prev", "[page_back]", _turn.bind(-1)))
	_page_label = UiStyle.label("")
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.custom_minimum_size.x = 48
	nav.add_child(_page_label)
	nav.add_child(Kit.icon_button("next", "[page_on]", _turn.bind(1)))
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(room)
	_hold_tabs = TabRow.tabs([["[notes_put]", "[notes_put_about]", _hold.bind(false)],
		["[notes_hold]", "[notes_hold_about]", _hold.bind(true)]], ROW_H)
	nav.add_child(_hold_tabs)
	_ed_side.add_child(nav)
	_choices = ChoiceRows.new(100, 48)
	_choices.add(_ed_side, "[tempo]", TEMPOS.map(func(v: int) -> String: return str(v)),
		func() -> int: return _nearest(TEMPOS, roundi(30.0 / draft.beat)),
		func(i: int) -> void: draft.beat = 30.0 / TEMPOS[i], {"stop": true})
	_choices.add(_ed_side, "[melody_length]", LENGTHS.map(func(v: int) -> String: return str(v)),
		func() -> int: return _nearest(LENGTHS, draft.steps),
		func(i: int) -> void: _set_length(LENGTHS[i]), {"stop": true})
	var buttons := Kit.row(4)
	var hear := Kit.button("[listen]", func() -> void: listen.emit(draft, _grid.page * Melody.PAGE))
	hear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(hear)
	var keep := Kit.accent_button("[save]", func() -> void: save.emit(slot, draft.duplicate(true)))
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(keep)
	_ed_side.add_child(buttons)
	return page


static func _nearest(values: Array, v: int) -> int:
	var best := 0
	for i in values.size():
		if absi(values[i] - v) < absi(values[best] - v):
			best = i
	return best


func _set_length(steps: int) -> void:
	draft.steps = steps
	draft = Melody.clean(draft)
	_grid.show_melody(draft, _grid.track, mini(_grid.page, _grid.pages() - 1))
	_show_page()


## Opens melody `i` in the editor (a copy, until saved).
func edit(i: int) -> void:
	slot = i
	var m: Dictionary = melodies[i] if i < melodies.size() else Melody.blank()
	draft = m.duplicate(true)
	# A preset's name is a translation key: a field shows its words, not the key.
	var named: String = draft.title
	_title.text = atr(named) if named.begins_with("[") and named.ends_with("]") else named
	_grid.show_melody(draft, "main", 0)
	_show_track("main")
	_hold(false)
	_show_page()
	_choices.refresh()


func _show_track(t: String) -> void:
	_grid.track = t
	_grid.queue_redraw()
	var i := 0
	for name: String in Melody.TRACKS:
		var b: Button = _track_tabs.get_child(i)
		var on := name == t
		var pic: Texture2D = pictures.get(name)
		b.text = TRACK_NAMES[name] if on or pic == null else ""
		b.icon = UiStyle.centred(pic) if pic != null else null
		b.expand_icon = false
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = TRACK_NAMES[name]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if on else Control.SIZE_FILL
		b.custom_minimum_size.x = 0 if on else 40
		TabRow.light(b, on)
		i += 1


func _hold(on: bool) -> void:
	_grid.holding = on
	TabRow.light(_hold_tabs.get_child(0), not on)
	TabRow.light(_hold_tabs.get_child(1), on)


func _turn(by: int) -> void:
	_grid.page = clampi(_grid.page + by, 0, _grid.pages() - 1)
	_grid.queue_redraw()
	_show_page()


func _show_page() -> void:
	_page_label.text = "%d/%d" % [_grid.page + 1, _grid.pages()]


# --- The line under the tabs ---------------------------------------------------

func _bottom() -> Control:
	var row := Kit.row(4)
	_playing = UiStyle.label("[nothing_plays]", UiStyle.MUTED)
	_playing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playing.clip_text = true
	_playing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Kit.text_room(_playing)
	row.add_child(_playing)
	_stop = Kit.icon_button("halt", "[stop_playing]", stop.emit)
	_stop.disabled = true
	row.add_child(_stop)
	_shrink = Kit.icon_button("down", "[play_compact]", set_compact.bind(true))
	row.add_child(_shrink)
	row.add_child(Kit.button("[close]", back))
	return row


## Tells what plays (`text` a key or a Lang.line, "" none) and at which step of the
## melody open in the editor (-1: not it).
func show_playing(text: String, step := -1) -> void:
	_playing.text = text if text != "" else "[nothing_plays]"
	_stop.disabled = text == ""
	_grid.played = step
	if step >= 0 and _grid.page != step / Melody.PAGE:
		_grid.page = step / Melody.PAGE
		_show_page()
	_grid.queue_redraw()


func saved(i: int, m: Dictionary) -> void:
	while melodies.size() <= i:
		melodies.append(Melody.blank())
	melodies[i] = m
	_fill_list()


func layout(screen: Vector2) -> void:
	var size := full_size(screen)
	var width := full_width(screen)
	# Wide and low (a phone on its side): the grid on the left, its controls on the right.
	var wide := screen.x > screen.y * 1.2
	if wide != _wide:
		_wide = wide
		var body: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
		body.add_theme_constant_override("separation", GAP)
		var page := _ed_body.get_parent()
		var at := _ed_body.get_index()
		_ed_body.remove_child(_grid)
		_ed_body.remove_child(_ed_side)
		page.remove_child(_ed_body)
		_ed_body.queue_free()
		_ed_body = body
		page.add_child(_ed_body)
		page.move_child(_ed_body, mini(at, page.get_child_count() - 1))
		_ed_body.add_child(_grid)
		_ed_body.add_child(_ed_side)
	# What the editor's page holds besides the grid: the name, the tracks, (below the grid
	# when upright) the pages, two rows and the buttons; the tabs and the bottom line.
	var fixed := 2 * ROW_H + 2 * GAP + Kit.FIELD_H + ROW_H + GAP + UiStyle.PAD.y + UiStyle.PAD.w + 2 * GAP
	if wide:
		_grid.fit(width * 0.62, size.y - fixed)
		_ed_side.custom_minimum_size.x = 0
	else:
		_grid.fit(width, size.y - fixed - 4 * ROW_H - 4 * GAP)
	_list_scroll.custom_minimum_size.y = 0


func back() -> void:
	queue_free()


## Whether the melody's name is being typed (the game's keys wait meanwhile).
func typing() -> bool:
	return _title != null and _title.has_focus()


## What plays, asked of the owner (`heard`: [text, step]) every HEARD_EVERY seconds.
var heard := Callable()
const HEARD_EVERY := 0.1
var _heard_left := 0.0


func _process(delta: float) -> void:
	_heard_left -= delta
	if _heard_left > 0.0 or not heard.is_valid():
		return
	_heard_left = HEARD_EVERY
	var h: Array = heard.call()
	show_playing(h[0], h[1])
