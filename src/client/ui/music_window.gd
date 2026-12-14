extends "res://src/client/ui/kit/window.gd"
## The window «Играть» an instrument in the hand opens (decision 210, item 2), three tabs:
## «Вживую» — piano keys (PianoKeys), each heard by everyone near while it is held, up to
## ten at once, a finger slid along them striking each (on a PC also the keys 1–8, Shift an
## octave up); «Мелодии» — the player's melodies (as many as Melody.MOST_MELODIES), each to
## play or pause, to change or to delete, and a new one; «Редактор» — the melody chosen on
## the note grid (NoteGrid): its name, its tracks (the tune and a part for each
## instrument), its pace and length, heard from the page shown (played and paused), cleared,
## saved into its place or as a new one. The window asks, its owner does it: `key_down`,
## `key_up` (a live key), `try_down`, `try_up` (a cell of the grid held: heard only here),
## `play` (a melody from a step), `stop`, `save`, `remove`, `listen`, `hush`.
## Under the tabs a line tells what is playing and stops it. «Вживую» folds into a strip of
## two rows of keys as tall as two hotbars (`compact`, user 2026-12-14), laid over the bar
## at the bottom of the screen (`dock` gives its place), the world seen and played in round it.

const Melody := preload("res://src/shared/game/melody.gd")
const NoteGrid := preload("res://src/client/ui/note_grid.gd")
const PianoKeys := preload("res://src/client/ui/piano_keys.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const TABS := ["[play_live]", "[play_melodies]", "[play_editor]"]
## The tracks of the editor: the tune, then a part for each instrument; their pictures.
const TRACK_NAMES := {"main": "[track_tune]", "pipe": "[track_pipe]", "gusli": "[track_gusli]", "drum": "[track_drum]"}
## The paces offered, in beats (two steps) a minute.
const TEMPOS := [60, 70, 80, 90, 100, 110, 120, 130, 140, 160, 180, 200]
const LENGTHS := [16, 32, 48, 64, 80, 96, 112, 128]
const ROW_H := 30
const GAP := 6
## Seconds a button asking a second tap (delete, clear, a new melody over changes) waits.
const ASK_WAIT := 3.0
## Seconds a melody asked to play is shown playing before the server tells it is.
const ASKED := 1.5

signal key_down(semi: int)
signal key_up(semi: int)
signal try_down(semi: int)
signal try_up(semi: int)
signal play(slot: int, from_step: int)
signal stop
signal save(slot: int, melody: Dictionary)
signal remove(slot: int)
signal listen(melody: Dictionary, from_step: int)
signal hush

## The instrument in the hand (`pipe`, `gusli`, `drum`) and its picture by track.
var instrument := "pipe"
var pictures := {}
## The player's melodies (Melody dictionaries).
var melodies: Array = []
## The melody being written: a copy of `melodies[slot]` until saved; `slot` ==
## melodies.size() for a new one.
var slot := 0
var draft: Dictionary
var tab := 0

var _tabs: HBoxContainer
var _pages: Array[Control] = []
var _piano: PianoKeys
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _row_play: Array[Button] = []
var _add: Button
var _title: LineEdit
var _track_tabs: HBoxContainer
var _grid: NoteGrid
var _page_label: Label
var _listen_button: Button
var _new_button: Button
var _clear_button: Button
var _choices: ChoiceRows
var _ed_body: BoxContainer
var _ed_side: VBoxContainer
var _playing: Label
var _stop: Button
var _wide := false
var _asks := TwoTap.new(ASK_WAIT)
## The melody of the list the player plays (-1 none), when it was asked (ms), and the step
## each paused one was paused at (slot → step).
var _playing_slot := -1
var _asked_ms := -100000
var _paused := {}
## The editor's melody listened to: when it was asked (ms), the step it was paused at (-1
## none) and the page shown then.
var _listening := false
var _listen_ms := -100000
var _listen_paused := -1
var _listen_page := 0
## The computer's keys held: keycode → semitone.
var _keys_held := {}
## Folded into the strip of keys at the bottom (`set_compact`); the last choice is kept for
## the next window while the game runs.
var compact := false
static var _last_compact := false
## The room of the bar at the bottom of the screen (the hotbar's height, as wide as a bar
## may stand there: a Rect2 in the screen's pixels): the strip lies over it, twice as tall,
## no wider than it. None: a hotbar's room across the bottom.
var dock := Callable()
var _strip: HBoxContainer
var _strip_piano: PianoKeys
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
	edit(0 if not melodies.is_empty() else melodies.size())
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
	_asks.disarm()


## The keys of a piano (PianoKeys) sounding while held, live.
func _new_piano() -> PianoKeys:
	var p := PianoKeys.new()
	p.down.connect(func(semi: int) -> void: key_down.emit(semi))
	p.up.connect(func(semi: int) -> void: key_up.emit(semi))
	return p


# --- Folded: the strip of keys over the hotbar ------------------------------------

## The keys of both octaves in two rows (the upper on top) and, on the right, the buttons
## to open the whole window again and to close it, each as tall as a row.
func _compact_strip() -> HBoxContainer:
	var strip := Kit.row(4)
	_strip_piano = _new_piano()
	_strip_piano.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip_piano.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip.add_child(_strip_piano)
	var side := Kit.column(4)
	_strip_side = [Kit.icon_button("up", "[play_expand]", set_compact.bind(false)),
		Kit.icon_button("close", "[close]", back)]
	for b in _strip_side:
		side.add_child(b)
	strip.add_child(side)
	return strip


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
	# The keys take the height inside the frame, a row each, as a hotbar's cells.
	var inner := h - UiStyle.PAD.y - UiStyle.PAD.w
	var row_h := floorf((inner - 4) * 0.5)
	_strip_piano.custom_minimum_size.y = inner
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
	# The upper octave on top, as the grid has it; the keys take the page's height.
	_piano = _new_piano()
	_piano.row_gap = GAP
	_piano.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piano.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_piano.custom_minimum_size.y = 160
	page.add_child(_piano)
	return page


## A key of the keyboard (1–8, Shift an octave up) as a note's row, or -1.
static func key_row(keycode: Key, shift: bool) -> int:
	var k := int(keycode) - int(KEY_1)
	if k < 0 or k > 7:
		return -1
	return mini(k + (7 if shift else 0), Melody.ROWS - 1)


## Keys 1–8 play the live keys before the hotbar takes them (Keys slot_1..8): heard here
## in `_input`, ahead of the game's own, held as long as the key is.
func _input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or e.echo:
		return
	if not e.pressed:
		if _keys_held.has(e.physical_keycode):
			var semi: int = _keys_held[e.physical_keycode]
			_keys_held.erase(e.physical_keycode)
			_shown_piano().show_key(semi, false)
			key_up.emit(semi)
		return
	if tab != 0 or not is_visible_in_tree() or typing():
		return
	var r := key_row(e.physical_keycode, e.shift_pressed)
	if r >= 0:
		get_viewport().set_input_as_handled()
		if _keys_held.has(e.physical_keycode):
			return
		var semi: int = Melody.SEMITONES[r]
		_keys_held[e.physical_keycode] = semi
		_shown_piano().show_key(semi, true)
		key_down.emit(semi)


func _shown_piano() -> PianoKeys:
	return _strip_piano if compact else _piano


# --- «Мелодии» ----------------------------------------------------------------

func _melodies_page() -> Control:
	_list = Kit.column(4)
	_list_scroll = Kit.scroll(_list)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fill_list()
	return _list_scroll


func _fill_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_row_play.clear()
	for i in melodies.size():
		var m: Dictionary = melodies[i]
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
		var p := Kit.icon_button("play", "[play_melody]", _play_row.bind(i))
		_row_play.append(p)
		row.add_child(p)
		row.add_child(Kit.icon_button("build_draw", "[edit_melody]", _edit_tab.bind(i)))
		row.add_child(_asks.guard(Kit.icon_button("trash", "[delete_melody]"), _remove.bind(i)))
		_list.add_child(row)
	_add = Kit.button("[melody_new]", _new_melody.bind(null))
	_add.icon = UiStyle.icon("plus")
	_add.disabled = melodies.size() >= Melody.MOST_MELODIES
	_list.add_child(_add)
	_show_buttons()


static func _time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _edit_tab(i: int) -> void:
	edit(i)
	show_tab(2)


## Plays melody `i` from where it was paused (else from its start), or pauses it.
func _play_row(i: int) -> void:
	if _playing_slot == i:
		_paused[i] = _grid_step_of_mine()
		_playing_slot = -1
		stop.emit()
	else:
		_playing_slot = i
		_asked_ms = Time.get_ticks_msec()
		play.emit(i, int(_paused.get(i, 0)))
		_paused.erase(i)
	_show_buttons()


func _remove(i: int) -> void:
	if i < 0 or i >= melodies.size():
		return
	remove.emit(i)
	melodies.remove_at(i)
	_paused.clear()
	if _playing_slot == i:
		_playing_slot = -1
	elif _playing_slot > i:
		_playing_slot -= 1
	if slot == i:
		edit(melodies.size())
	elif slot > i:
		slot -= 1
	_fill_list()


## A new melody in the editor (written into a new place when saved); `b` the button that
## asked: over unsaved changes it asks a second tap first.
func _new_melody(b: Variant) -> void:
	if melodies.size() >= Melody.MOST_MELODIES:
		return
	if b is Button and changed() and not _asks.ask(b):
		return
	edit(melodies.size())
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
	_grid.tooltip_text = "[melody_notes_about]"
	_grid.held.connect(func(row: int) -> void: try_down.emit(Melody.SEMITONES[row]))
	_grid.let_go.connect(func(row: int) -> void: try_up.emit(Melody.SEMITONES[row]))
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
	_listen_button = Kit.icon_button("play", "[listen]", _listen_or_pause)
	nav.add_child(_listen_button)
	_ed_side.add_child(nav)
	_choices = ChoiceRows.new(100, 48)
	_choices.add(_ed_side, "[tempo]", TEMPOS.map(func(v: int) -> String: return str(v)),
		func() -> int: return _nearest(TEMPOS, roundi(30.0 / draft.beat)),
		func(i: int) -> void: draft.beat = 30.0 / TEMPOS[i], {"stop": true})
	_choices.add(_ed_side, "[melody_length]", LENGTHS.map(func(v: int) -> String: return str(v)),
		func() -> int: return _nearest(LENGTHS, draft.steps),
		func(i: int) -> void: _set_length(LENGTHS[i]), {"stop": true})
	var buttons := Kit.row(4)
	_new_button = Kit.icon_button("plus", "[melody_new]")
	_new_button.pressed.connect(func() -> void: _new_melody(_new_button))
	buttons.add_child(_new_button)
	_clear_button = _asks.guard(Kit.icon_button("build_erase", "[melody_clear]"), _clear)
	buttons.add_child(_clear_button)
	var keep := Kit.accent_button("[save]", _save)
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


## Opens melody `i` in the editor (a copy, until saved); `i` == melodies.size() a new one.
func edit(i: int) -> void:
	slot = clampi(i, 0, melodies.size())
	var m: Dictionary = melodies[slot] if slot < melodies.size() else Melody.blank()
	draft = m.duplicate(true)
	# A preset's name is a translation key: a field shows its words, not the key.
	var named: String = draft.title
	_title.text = atr(named) if named.begins_with("[") and named.ends_with("]") else named
	_grid.show_melody(draft, "main", 0)
	_show_track("main")
	_listen_paused = -1
	_show_page()
	_choices.refresh()


## Whether the melody in the editor differs from the one kept in its place.
func changed() -> bool:
	var kept: Dictionary = melodies[slot] if slot < melodies.size() else Melody.blank()
	var title: String = kept.title
	if title.begins_with("[") and title.ends_with("]") and draft.title == atr(title):
		return Melody.clean(draft).tracks != kept.tracks or draft.beat != kept.beat or draft.steps != kept.steps
	return Melody.clean(draft) != Melody.clean(kept)


## Takes every note of the melody in the editor away (its name, pace and length stay).
func _clear() -> void:
	draft.tracks = {"main": []}
	_grid.show_melody(draft, _grid.track, _grid.page)
	_listen_paused = -1


func _save() -> void:
	if slot >= Melody.MOST_MELODIES:
		return
	var m: Dictionary = draft.duplicate(true)
	save.emit(slot, m)
	saved(slot, m)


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


func _turn(by: int) -> void:
	_grid.page = clampi(_grid.page + by, 0, _grid.pages() - 1)
	_grid.queue_redraw()
	_show_page()


func _show_page() -> void:
	_page_label.text = "%d/%d" % [_grid.page + 1, _grid.pages()]


## The editor's melody heard from where it was paused (the same page still shown) or from
## the page shown; or paused.
func _listen_or_pause() -> void:
	if _listening:
		_listen_paused = maxi(_grid.played, 0)
		_listen_page = _grid.page
		_listening = false
		hush.emit()
	else:
		var from: int = _listen_paused if _listen_paused >= 0 and _listen_page == _grid.page else _grid.page * Melody.PAGE
		_listening = true
		_listen_ms = Time.get_ticks_msec()
		listen.emit(draft, mini(from, int(draft.steps) - 1))
	_show_buttons()


## The play buttons as what plays: a pause on the one playing.
func _show_buttons() -> void:
	for i in _row_play.size():
		var on := i == _playing_slot
		_row_play[i].icon = UiStyle.icon("pause" if on else "play")
		_row_play[i].tooltip_text = "[pause]" if on else "[play_melody]"
	if _listen_button != null:
		_listen_button.icon = UiStyle.icon("pause" if _listening else "play")
		_listen_button.tooltip_text = "[pause]" if _listening else "[listen]"


# --- The line under the tabs ---------------------------------------------------

func _bottom() -> Control:
	var row := Kit.row(4)
	_playing = UiStyle.label("[nothing_plays]", UiStyle.MUTED)
	_playing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playing.clip_text = true
	_playing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Kit.text_room(_playing)
	row.add_child(_playing)
	_stop = Kit.icon_button("halt", "[stop_playing]", _stop_all)
	_stop.disabled = true
	row.add_child(_stop)
	_shrink = Kit.icon_button("down", "[play_compact]", set_compact.bind(true))
	row.add_child(_shrink)
	row.add_child(Kit.button("[close]", back))
	return row


func _stop_all() -> void:
	_playing_slot = -1
	_listening = false
	_paused.clear()
	_listen_paused = -1
	stop.emit()
	_show_buttons()


var _mine_step := -1


func _grid_step_of_mine() -> int:
	return maxi(_mine_step, 0)


## Tells what plays: `text` a key or a Lang.line ("" none), `kind` whose it is (Heard), the
## step it is at.
func show_playing(text: String, step := -1, kind := 0) -> void:
	_playing.text = text if text != "" else "[nothing_plays]"
	_stop.disabled = text == ""
	var now := Time.get_ticks_msec()
	var was := [_playing_slot, _listening]
	_mine_step = step if kind == MINE else -1
	if kind != MINE and _playing_slot >= 0 and now - _asked_ms > ASKED * 1000.0:
		_playing_slot = -1
	if kind != LISTENED and _listening and now - _listen_ms > ASKED * 1000.0:
		_listening = false
		_listen_paused = -1
	var shown := -1
	if kind == LISTENED or kind == MINE and _playing_slot == slot:
		shown = step
	_grid.played = shown
	if shown >= 0 and _grid.page != shown / Melody.PAGE:
		_grid.page = shown / Melody.PAGE
		_show_page()
	_grid.queue_redraw()
	if was != [_playing_slot, _listening]:
		_show_buttons()


## Melody `m` was saved into place `i` (a new one when `i` is past the last).
func saved(i: int, m: Dictionary) -> void:
	if i >= melodies.size():
		i = melodies.size()
		melodies.append(m)
	else:
		melodies[i] = m
	if slot == i:
		draft = m.duplicate(true)
		_grid.show_melody(draft, _grid.track, _grid.page)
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


## Whose music `heard` tells: none, the editor's listened to, the player's own melody.
const NONE := 0
const LISTENED := 1
const MINE := 2
## What plays, asked of the owner (`heard`: [text, step, kind]) every HEARD_EVERY seconds.
var heard := Callable()
const HEARD_EVERY := 0.1
var _heard_left := 0.0


func _process(delta: float) -> void:
	_heard_left -= delta
	if _heard_left > 0.0 or not heard.is_valid():
		return
	_heard_left = HEARD_EVERY
	var h: Array = heard.call()
	show_playing(h[0], h[1], h[2] if h.size() > 2 else NONE)
