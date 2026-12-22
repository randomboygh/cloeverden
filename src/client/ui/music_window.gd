extends "res://src/client/ui/kit/window.gd"
## The window «Играть» an instrument in the hand opens (decision 210, item 2), three tabs:
## «Вживую» — piano keys (PianoKeys), each heard by everyone near while it is held, up to
## ten at once, a finger slid along them striking each; each row scrolls over the
## instrument's keys by its arrows or by a finger kept on its edge key (on a PC also the
## keys 1–8 the lower row's, Shift the upper row's); «Мелодии» — the player's melodies (as
## many as Melody.MOST_MELODIES), each played by the wide ▶ before its name (paused or
## stopped back to its start by the pause | stop it turns into, user 2026-12-15), changed or
## deleted, and a new one or one pasted; «Редактор» — the melody chosen on the note grid
## (NoteGrid, its rows scrolled by a finger outside the table): heard by the same ▶ before its
## name (from the page shown; played to its end, back on its first page), a new melody, its
## changes undone and redone and its notes
## cleared by the buttons after the name, its tracks (the tune and a part for each
## instrument) and after them the square button of the sign the notes written get (none,
## sharp, flat: `show_sign`, user 2026-12-15), its pages, pace and length on one line, copied, pasted or shared as ABC
## notation (MelodyAbc: a pasted tune opens as a new one, from the clipboard or a field when
## the device does not give it, with what did not fit told) and saved into its place or as a
## new one. The window asks, its owner does it: `key_down`, `key_up` (a live key), `try_down`,
## `try_up` (a cell of the grid held: heard only here), `play` (a melody from a step), `stop`,
## `save`, `remove`, `listen`, `hush`.
## The head holds the window's title, the button folding the window, its cross and the tabs;
## under the window, in a frame of its own as if another window (user 2026-12-15), the line
## telling what plays (and what the copying or pasting did), with the same play box before
## the name pausing or stopping it. The window
## stands at one size on every tab (KitWindow.full). It opens folded (`compact`, user
## 2026-12-15): the strip of two rows of keys as tall as two hotbars laid over the bar at the
## bottom of the screen (`dock` gives its place), the world seen and played in round it; ▲
## opens it whole on the tab it was on. While the player plays along with another's melody
## the keys are dim and play nothing.
## The main menu's music editor is this window `whole` (MusicDesk): «Мелодии» and «Редактор»
## only, nothing to fold into and no keys played live.

const Melody := preload("res://src/shared/game/melody.gd")
const MelodyAbc := preload("res://src/shared/game/melody_abc.gd")
const NoteGrid := preload("res://src/client/ui/note_grid.gd")
const PianoKeys := preload("res://src/client/ui/piano_keys.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const SlotStrip := preload("res://src/client/ui/kit/slot_strip.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const Share := preload("res://src/client/common/share.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WORKS_WINDOW := "res://src/client/ui/editor/works_window.gd"

const TABS := ["[play_live]", "[play_melodies]", "[play_editor]"]
## The tracks of the editor: the tune, then a part for each instrument; their pictures.
const TRACK_NAMES := {"main": "[track_tune]", "pipe": "[track_pipe]", "gusli": "[track_gusli]", "drum": "[track_drum]"}
## The paces offered, in beats (two steps) a minute.
const TEMPOS := [60, 70, 80, 90, 100, 110, 120, 130, 140, 160, 180, 200]
## The lengths offered, in steps (Melody.PAGE a page), up to Melody.MOST_STEPS.
const LENGTHS := [16, 32, 48, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384, 448, 512, 640, 768, 896, 1024]
const ROW_H := 30
const GAP := 6
## The steppers' arrows (pages, pace, length) are narrower than a row is tall. Upright the three stand on one line,
## STEP_GAP apart, their arrows narrower still: they fit the window's column (Kit.WIDTH) in every language, else the
## window would widen on this tab and be drawn smaller, its letters smeared.
const STEP_ARROW := 26
const STEP_ARROW_LINE := 22
const STEP_ARROW_PAD := 4
const STEP_GAP := 4
## Changes of the editor's melody that can be undone.
const MOST_UNDO := 100
## Seconds a button asking a second tap (delete, clear, a new melody over changes) waits.
const ASK_WAIT := 3.0
## Seconds a melody asked to play is shown playing before the server tells it is.
const ASKED := 1.5
## Seconds a word of the copying or the pasting stays on the line of what plays; the most
## a copy waits for the next tap and a paste for the clipboard (a browser may ask first).
const SAID := 3.0
const COPY_WAIT := 30.0
const PASTE_WAIT := 10.0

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

## The instrument in the hand (`pipe`, `gusli`, `drum`), its keys (semitones over C4, its
## `note_lowest`, `note_highest`) and its picture by track.
var instrument := "pipe"
var lowest := Melody.LOWEST_SEMI
var highest := Melody.HIGHEST_SEMI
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
## Each melody's play box (`_play_box`): its wide ▶ and its pause | stop.
var _row_start: Array[Button] = []
var _row_pair: Array[Control] = []
var _add: Button
var _paste_row: HBoxContainer
var _paste_field: LineEdit
var _title: LineEdit
var _track_tabs: HBoxContainer
## The square button of the sign the notes written on the grid get (NoteGrid.sign).
var _sign_button: Button
var _grid: NoteGrid
var _page_label: Label
## The editor's play box: its wide ▶ and its pause | stop.
var _listen_start: Button
var _listen_pair: HBoxContainer
var _new_button: Button
var _clear_button: Button
var _copy_button: Button
var _share_button: Button
var _paste_button: Button
var _choices: ChoiceRows
var _ed_body: BoxContainer
var _ed_side: VBoxContainer
var _title_row: HBoxContainer
var _nav: HBoxContainer
## The pages', the pace's and the length's steppers, their values' widths of their own (one
## width when they stand one under another) and the room between them on one line.
var _tempo_value: Label
var _length_value: Label
var _value_w := {}
var _step_gaps: Array[Control] = []
var _step_arrows: Array[Button] = []
var _undo_button: Button
var _redo_button: Button
var _steps: BoxContainer
## The line under the steppers: copy | paste, share, «Сохранить» (user 2026-12-15).
var _copy_line: HBoxContainer
var _keep: Button
## The save asked of the server and not yet told kept: [the place, the melody sent] ([] none).
## Kept (`kept`), «Сохранить» stands green until the melody in the editor changes (user
## 2026-12-15), `_kept_lit`.
var _saving: Array = []
var _kept_lit := false
## The window's title (the instrument's name; its owner sets it before showing it) and the
## list's «Вставить».
var heading := ""
var _list_paste: Button
## The editor's melody as it was after each change (notes, pace, length): back (`undo`) and
## forth (`redo`); `_kept` the state now.
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _kept: Dictionary
var _head_row: VBoxContainer
## The line of what plays: its words and its play box (a melody's: the wide ▶, off while
## nothing plays); what it drives (`_foot_on`: "" none, "row" the list's melody `_foot_slot`,
## "listen" the editor's, "heard" one heard but not begun here: only stopped), the one played
## or paused here last ("row", "listen" or ""), and what `show_playing` last told.
var _playing: Label
var _foot_start: Button
var _foot_pair: HBoxContainer
var _foot_on := ""
var _foot_last := ""
var _foot_slot := -1
var _heard_text := ""
var _heard_kind := 0
## When (ms) music was paused or stopped here: heard a moment longer (the server's answer on its
## way), it is not shown as heard from elsewhere.
var _let_ms := -100000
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
## The step the player's own melody is at (-1: none plays).
var _mine_step := -1
## Whether the player plays along with another's melody (the keys dim).
var _joined := false
## Until when (ms) the line of what plays keeps a word of the copying or pasting.
var _said_until := 0
## The clipboard asked for a melody's text: the seconds it may still take (<= 0: not asked).
var _paste_left := 0.0
## The computer's keys held: keycode → semitone.
var _keys_held := {}
## Folded into the strip of keys at the bottom (`set_compact`): how the window opens.
var compact := false
## With no world under it (the main menu's editor, MusicDesk): never folded, no «Вживую».
var whole := false
## The room of the bar at the bottom of the screen (the hotbar's height, as wide as a bar
## may stand there: a Rect2 in the screen's pixels): the strip lies over it, twice as tall,
## no wider than it. None: a hotbar's room across the bottom.
var dock := Callable()
var _strip: HBoxContainer
var _strip_piano: PianoKeys
var _strip_side: Array[Button] = []
## The keys' arrows: [button, its piano, the row, the way it scrolls].
var _arrows: Array = []
var _shrink: Button
var _cross: Button
## The window's parts in a frame of their own, and under it the frame of the line telling
## what plays (`_bottom_row`), as two windows (`_split`).
var _main: PanelContainer
var _foot: PanelContainer
var _bottom_row: HBoxContainer


func _init(instr: String, mine: Array, pics := {}) -> void:
	instrument = instr
	melodies = mine
	pictures = pics
	full = true


func _ready() -> void:
	build("", GAP)
	_split()
	_head_row = _head()
	box.add_child(_head_row)
	_pages.append(_live_page())
	_pages.append(_melodies_page())
	_pages.append(_editor_page())
	for p in _pages:
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(p)
	_bottom_row = _bottom()
	_foot.add_child(_bottom_row)
	_strip = _compact_strip()
	_strip.visible = false
	box.add_child(_strip)
	for p: PianoKeys in [_piano, _strip_piano]:
		p.set_range(lowest, highest)
	_show_arrows()
	edit(0 if not melodies.is_empty() else melodies.size())
	show_tab(1 if whole else 0)
	show_fitted()
	# Once more after the HUD has placed its bar: the HUD takes its new size (and tells it) before
	# it moves the hotbar, so the strip fitted at once lay over where the bar stood before (back
	# from the background, the strip stayed a bar's height up, user 2026-12-15).
	get_parent().resized.connect(_fit_docked, CONNECT_DEFERRED)
	set_compact(not whole)


## One window drawn as two (user 2026-12-15): the window's own frame comes off; its parts
## stand in a frame of their own (`_main`, the column `box` in it) and, GAP under it, the line
## of what plays in another (`_foot`), as if the window ended over it.
func _split() -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.remove_child(box)
	var stack := Kit.column(GAP)
	panel.add_child(stack)
	_main = PanelContainer.new()
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_child(box)
	stack.add_child(_main)
	_foot = PanelContainer.new()
	stack.add_child(_foot)


func show_tab(i: int) -> void:
	tab = i
	for j in _pages.size():
		_pages[j].visible = j == i and not compact
		TabRow.light(_tabs.get_child(j), j == i)
	_asks.disarm()


## The head: the window's title (its instrument) in the middle of a row with the buttons
## folding the window into its strip of keys and closing it on the right (the cross in the
## corner, as the inventory's) and as much room on the left; the tabs joined under it.
func _head() -> VBoxContainer:
	var head := Kit.column(GAP)
	var top := Kit.row(4)
	var room := Control.new()
	room.custom_minimum_size = Vector2(ROW_H if whole else 2 * ROW_H + 4, ROW_H)
	top.add_child(room)
	var title := Kit.title(heading if heading != "" else str(TRACK_NAMES.get(instrument, "")))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(title)
	_shrink = TabRow.icon_button(UiStyle.icon("down"), "[play_compact]", set_compact.bind(true))
	_shrink.custom_minimum_size = Vector2(ROW_H, ROW_H)
	_shrink.visible = not whole
	top.add_child(_shrink)
	_cross = TabRow.icon_button(UiStyle.icon("close"), "[close]", back)
	_cross.custom_minimum_size = Vector2(ROW_H, ROW_H)
	top.add_child(_cross)
	head.add_child(top)
	var parts := []
	for i in TABS.size():
		parts.append([TABS[i], "", show_tab.bind(i)])
	_tabs = TabRow.tabs(parts, ROW_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(_tabs.get_child(0) as Button).visible = not whole
	head.add_child(_tabs)
	return head


## Buttons joined as one (their frames overlapping): `parts` [icon, tooltip, action] each.
static func _pair_of(parts: Array) -> HBoxContainer:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", -2)
	for part: Array in parts:
		pair.add_child(Kit.icon_button(part[0], part[1], part[2], ROW_H))
	return pair


## A melody's play box (user 2026-12-15): a ▶ as wide as two buttons while it is still
## (`on_play`); played, pause | stop joined in its place (`on_play` again, `on_stop`), paused
## ▶ | stop (`_show_box`). Its children: the wide ▶, the pair.
static func _play_box(tip: String, on_play: Callable, on_stop: Callable) -> HBoxContainer:
	var holder := HBoxContainer.new()
	var start := Kit.icon_button("play", tip, on_play, ROW_H)
	start.custom_minimum_size.x = 2 * ROW_H - 2
	holder.add_child(start)
	var pair := _pair_of([["pause", "[pause]", on_play], ["stop", "[stop_to_start]", on_stop]])
	pair.visible = false
	holder.add_child(pair)
	return holder


## A play box shown as its melody is: playing (`on`), paused, or still (the wide ▶ alone).
static func _show_box(start: Button, pair: Control, on: bool, paused: bool, tip: String) -> void:
	start.visible = not on and not paused
	pair.visible = not start.visible
	var b: Button = pair.get_child(0)
	b.icon = UiStyle.icon("pause" if on else "play")
	b.tooltip_text = "[pause]" if on else tip


# --- The keys ------------------------------------------------------------------

## Piano keys sounding while held, live, between their rows' arrows (as the hotbar's):
## [the arrows on the left, the keys, the arrows on the right].
func _keys_block(gap: float) -> HBoxContainer:
	var block := Kit.row(4)
	var p := PianoKeys.new()
	p.row_gap = gap
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.down.connect(func(semi: int) -> void: key_down.emit(semi))
	p.up.connect(func(semi: int) -> void: key_up.emit(semi))
	p.scrolled.connect(_scrolled.bind(p))
	for way: int in [-1, 1]:
		var side := Kit.column(int(gap))
		for row in p.firsts.size():
			var tip := "[keys_lower]" if way < 0 else "[keys_higher]"
			var b := Kit.framed_button("prev" if way < 0 else "next", tip, _scroll_keys.bind(p, row, way),
				Vector2(SlotStrip.ARROW, 0))
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			side.add_child(b)
			_arrows.append([b, p, row, way])
		block.add_child(side)
		if way < 0:
			block.add_child(p)
	block.set_meta("piano", p)
	return block


func _scroll_keys(p: PianoKeys, row: int, way: int) -> void:
	p.scroll(row, way)


## A piano's row scrolled: the other piano of the window shows the same keys.
func _scrolled(_row: int, p: PianoKeys) -> void:
	var other := _strip_piano if p == _piano else _piano
	if other != null:
		other.follow(p.firsts)
	_show_arrows()


func _show_arrows() -> void:
	for a: Array in _arrows:
		var p: PianoKeys = a[1]
		(a[0] as Button).disabled = not p.active or not p.can_scroll(a[2], a[3])


# --- Folded: the strip of keys over the hotbar ------------------------------------

## The keys in two rows (the upper on top) between their arrows and, on the right, the
## buttons to open the whole window again and to close it, each as tall as a row.
func _compact_strip() -> HBoxContainer:
	var strip := Kit.row(4)
	var block := _keys_block(4)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip_piano = block.get_meta("piano")
	strip.add_child(block)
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
	_head_row.visible = not on
	for j in _pages.size():
		_pages[j].visible = j == tab and not on
	_foot.visible = not on
	_strip.visible = on
	for c in get_children():
		if c.get_script() == Shade:
			(c as Control).visible = not on
	mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if not on:
		panel.custom_minimum_size = Vector2.ZERO
		show_tab(tab)
	fit()


func _fit_docked() -> void:
	if compact and is_inside_tree():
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
	drawn = 1.0
	panel.scale = Vector2.ONE
	var s := panel.size
	var x := clampf(floorf(bar.get_center().x - s.x * 0.5), bar.position.x, maxf(bar.position.x, bar.end.x - s.x))
	panel.position = Vector2(x, bar.end.y - s.y)
	move_to_front()


# --- «Вживую» ------------------------------------------------------------------

func _live_page() -> Control:
	var page := Kit.column(GAP)
	var about := "[play_live_drum_about]" if instrument == "drum" else "[play_live_about]"
	page.add_child(Kit.note(about))
	# The upper row on top, as the grid has it; the keys take the page's height.
	var block := _keys_block(GAP)
	block.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piano = block.get_meta("piano")
	_piano.custom_minimum_size.y = 160
	page.add_child(block)
	return page


## A key of the keyboard (1–8: a white key of the lower row, with Shift of the upper) as
## [row, key], or [] for none.
static func key_place(keycode: Key, shift: bool) -> Array:
	var k := int(keycode) - int(KEY_1)
	if k < 0 or k >= PianoKeys.KEYS:
		return []
	return [0 if shift else 1, k]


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
	if not is_visible_in_tree() or typing():
		return
	if not compact and tab == 2 and e.ctrl_pressed and e.physical_keycode in [KEY_Z, KEY_Y]:
		get_viewport().set_input_as_handled()
		if e.physical_keycode == KEY_Y or e.shift_pressed:
			redo()
		else:
			undo()
		return
	if not compact and tab != 0 or _joined:
		return
	var place := key_place(e.physical_keycode, e.shift_pressed)
	if not place.is_empty():
		get_viewport().set_input_as_handled()
		if _keys_held.has(e.physical_keycode):
			return
		var semi := _shown_piano().white_semi(place[0], place[1])
		_keys_held[e.physical_keycode] = semi
		_shown_piano().show_key(semi, true)
		key_down.emit(semi)


func _shown_piano() -> PianoKeys:
	return _strip_piano if compact else _piano


## The keys dim and play nothing while the player plays along with another's melody.
func _join_keys(on: bool) -> void:
	if on == _joined:
		return
	_joined = on
	for p: PianoKeys in [_piano, _strip_piano]:
		p.set_active(not on)
	for code in _keys_held.keys():
		key_up.emit(_keys_held[code])
		_shown_piano().show_key(_keys_held[code], false)
	_keys_held.clear()
	_show_arrows()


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
	_row_start.clear()
	_row_pair.clear()
	for i in melodies.size():
		var m: Dictionary = melodies[i]
		var row := Kit.row(4)
		var num := UiStyle.label(str(i + 1), UiStyle.MUTED)
		num.custom_minimum_size.x = 20
		row.add_child(num)
		# Before the name: ▶, pause | stop while it plays (back to the start).
		var play_box := _play_box("[play_melody]", _play_row.bind(i), _stop_row.bind(i))
		_row_start.append(play_box.get_child(0))
		_row_pair.append(play_box.get_child(1))
		row.add_child(play_box)
		var name := UiStyle.label(_name_of(m))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name)
		var time := UiStyle.label(_time(Melody.seconds(m)), UiStyle.MUTED)
		row.add_child(time)
		row.add_child(Kit.icon_button("build_draw", "[edit_melody]", _edit_tab.bind(i), ROW_H))
		row.add_child(_asks.guard(Kit.icon_button("trash", "[delete_melody]", Callable(), ROW_H), _remove.bind(i)))
		_list.add_child(row)
	# A new melody and one pasted, opened in the editor (over its unsaved changes after a
	# second tap); none past the most.
	var add_row := Kit.row(GAP)
	var full_list := melodies.size() >= Melody.MOST_MELODIES
	_add = Kit.button("[melody_new]")
	_add.icon = UiStyle.icon("plus")
	_add.pressed.connect(_new_melody.bind(_add))
	_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_paste = Kit.button("[melody_paste_short]")
	_list_paste.icon = UiStyle.icon("paste")
	_list_paste.pressed.connect(_paste.bind(_list_paste))
	_list_paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b: Button in [_add, _list_paste, _new_button, _paste_button]:
		if b != null:
			b.disabled = full_list
	add_row.add_child(_add)
	add_row.add_child(_list_paste)
	if not whole:
		add_row.add_child(NewsMarks.watch(Kit.icon_button("device", "[works_device]", open_works, ROW_H), "works"))
	_list.add_child(add_row)
	_show_buttons()


static func _time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _edit_tab(i: int) -> void:
	edit(i)
	show_tab(2)


## Plays melody `i` from where it was paused (else from its start), or pauses it.
func _play_row(i: int) -> void:
	_foot_last = "row"
	_foot_slot = i
	if _playing_slot == i:
		_let_ms = Time.get_ticks_msec()
		_paused[i] = maxi(_mine_step, 0)
		_playing_slot = -1
		stop.emit()
	else:
		_playing_slot = i
		_asked_ms = Time.get_ticks_msec()
		play.emit(i, int(_paused.get(i, 0)))
		_paused.erase(i)
	_show_buttons()


## Stops melody `i` if it plays, and forgets where it was paused: it starts from its start.
func _stop_row(i: int) -> void:
	_let_ms = Time.get_ticks_msec()
	if _playing_slot == i:
		_playing_slot = -1
		stop.emit()
	_paused.erase(i)
	if _foot_last == "row" and _foot_slot == i:
		_foot_last = ""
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
	if _foot_slot == i:
		_foot_slot = -1
		if _foot_last == "row":
			_foot_last = ""
	elif _foot_slot > i:
		_foot_slot -= 1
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
	_unsaved()


func _editor_page() -> Control:
	var page := Kit.column(GAP)
	# The field a melody's text is pasted into when the clipboard cannot be read.
	_paste_row = Kit.row(4)
	_paste_field = Kit.field("[melody_paste_here]")
	_paste_field.text_changed.connect(_paste_typed)
	_paste_row.add_child(_paste_field)
	_paste_row.add_child(Kit.icon_button("close", "[close]", _close_paste, Kit.FIELD_H))
	_paste_row.visible = false
	page.add_child(_paste_row)
	# The name: before it the melody heard (▶, pause | stop while heard), after it a new
	# melody, undo | redo and clearing (user 2026-12-15).
	_title_row = Kit.row(4)
	var listen_box := _play_box("[listen]", _listen_or_pause, _stop_listening)
	_listen_start = listen_box.get_child(0)
	_listen_pair = listen_box.get_child(1)
	_title_row.add_child(listen_box)
	_title = Kit.field("[melody_name]", 0, Melody.MOST_TITLE, ROW_H)
	_title.text_changed.connect(_title_typed)
	_title_row.add_child(_title)
	_new_button = Kit.icon_button("plus", "[melody_new]", Callable(), ROW_H)
	_new_button.pressed.connect(_new_melody.bind(_new_button))
	_title_row.add_child(_new_button)
	var history := _pair_of([["undo", "[undo_ctrl_z]", undo], ["redo", "[redo_ctrl_y]", redo]])
	_undo_button = history.get_child(0)
	_redo_button = history.get_child(1)
	_title_row.add_child(history)
	_clear_button = _asks.guard(Kit.icon_button("build_erase", "[melody_clear]", Callable(), ROW_H), _clear)
	_title_row.add_child(_clear_button)
	page.add_child(_title_row)
	var parts := []
	for t: String in Melody.TRACKS:
		parts.append([TRACK_NAMES[t], "", _show_track.bind(t)])
	_track_tabs = TabRow.tabs(parts, ROW_H)
	_track_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# After the tracks, a square button of the sign the notes written get: none, sharp, flat
	# in turn, lit while it is a sharp or a flat (user 2026-12-15).
	var track_row := Kit.row(4)
	track_row.add_child(_track_tabs)
	_sign_button = Kit.icon_button("natural", "[melody_sign_none]", _next_sign, ROW_H)
	track_row.add_child(_sign_button)
	page.add_child(track_row)
	_ed_body = VBoxContainer.new()
	_ed_body.add_theme_constant_override("separation", GAP)
	_ed_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_ed_body)
	_grid = NoteGrid.new()
	_grid.tooltip_text = "[melody_notes_about]"
	_grid.held.connect(func(semi: int) -> void: try_down.emit(semi))
	_grid.let_go.connect(func(semi: int) -> void: try_up.emit(semi))
	_grid.changed.connect(_edited)
	_ed_body.add_child(_grid)
	_ed_side = Kit.column(GAP)
	_ed_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ed_body.add_child(_ed_side)
	_nav = Kit.row(2)
	_nav.add_child(Kit.icon_button("prev", "[page_back]", _turn.bind(-1), ROW_H))
	# The page shown over the shade every stepper's value has (user 2026-12-15).
	_page_label = UiStyle.label("")
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.custom_minimum_size.y = ROW_H
	_page_label.add_theme_stylebox_override("normal", ChoiceRows.value_shade())
	_nav.add_child(_page_label)
	_nav.add_child(Kit.icon_button("next", "[page_on]", _turn.bind(1), ROW_H))
	_step_arrows = [_nav.get_child(0), _nav.get_child(2)]
	# The pages, the length and the pace as steppers of a value with its unit (user 2026-12-15):
	# on one line under the grid when upright, one under another in the narrow side when wide.
	_steps = BoxContainer.new()
	_steps.add_child(_nav)
	_ed_side.add_child(_steps)
	var tempos: Array = TEMPOS.map(func(v: int) -> String: return Lang.f("[bpm_n]", [v]))
	var lengths: Array = LENGTHS.map(func(v: int) -> String: return Lang.f("[pages_n]", [v / Melody.PAGE]))
	_value_w = {"page": _widest(["%d/%d" % [Melody.MOST_STEPS / Melody.PAGE, Melody.MOST_STEPS / Melody.PAGE]]),
		"tempo": _widest(tempos), "length": _widest(lengths)}
	_choices = ChoiceRows.new(0.0, 0.0, ROW_H)
	for kind: String in ["length", "tempo"]:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_step_gaps.append(gap)
		_steps.add_child(gap)
		var row: HBoxContainer
		if kind == "tempo":
			row = _choices.add(_steps, "", tempos, func() -> int: return _nearest(TEMPOS, roundi(30.0 / draft.beat)),
				_set_tempo, {"stop": true})
			_tempo_value = row.get_child(2)
		else:
			row = _choices.add(_steps, "", lengths, func() -> int: return _nearest(LENGTHS, draft.steps),
				func(i: int) -> void: _set_length(LENGTHS[i]), {"stop": true})
			_length_value = row.get_child(2)
		# The stepper alone: no name (its unit says what it is), as wide as its parts.
		row.get_child(0).visible = false
		row.size_flags_horizontal = Control.SIZE_FILL
		_step_arrows.append_array([row.get_child(1), row.get_child(3)])
	# Under them, before «Сохранить» (user 2026-12-15): copy | paste joined, share (a phone's).
	_copy_line = Kit.row(GAP)
	var text_pair := _pair_of([["copy", "[copy]", _copy], ["paste", "[melody_paste]", Callable()]])
	_copy_button = text_pair.get_child(0)
	_paste_button = text_pair.get_child(1)
	_paste_button.pressed.connect(_paste.bind(_paste_button))
	_paste_button.disabled = melodies.size() >= Melody.MOST_MELODIES
	_new_button.disabled = _paste_button.disabled
	if not whole:
		text_pair.add_child(NewsMarks.watch(Kit.icon_button("device", "[works_device]", open_works, ROW_H), "works"))
	_copy_line.add_child(text_pair)
	_share_button = Kit.icon_button("share", "[share]", _share, ROW_H)
	_share_button.visible = Share.available()
	_copy_line.add_child(_share_button)
	_keep = Kit.accent_button("[save]", _save)
	_keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_copy_line.add_child(_keep)
	_ed_side.add_child(_copy_line)
	_arrange()
	return page


func _set_tempo(i: int) -> void:
	draft.beat = 30.0 / TEMPOS[i]
	_edited()


## The width of the widest of `texts` as shown, with a little room.
static func _widest(texts: Array) -> float:
	var w := 0.0
	for t: String in texts:
		w = maxf(w, UiStyle.text_width(t))
	return ceilf(w) + 3.0


## The steppers for the screen's shape (`_wide`: the grid on the left, the rest beside it): on
## one line, each value as wide as its own, or one under another across the side.
func _arrange() -> void:
	_steps.vertical = _wide
	_steps.add_theme_constant_override("separation", GAP if _wide else STEP_GAP)
	for gap in _step_gaps:
		gap.visible = not _wide
	for arrow: Button in _step_arrows:
		arrow.custom_minimum_size.x = STEP_ARROW if _wide else STEP_ARROW_LINE
		TabRow.set_pad(arrow, TabRow.PAD if _wide else STEP_ARROW_PAD)
	var most: float = _value_w.values().max()
	_page_label.custom_minimum_size.x = most if _wide else _value_w.page
	_tempo_value.custom_minimum_size.x = most if _wide else _value_w.tempo
	_length_value.custom_minimum_size.x = most if _wide else _value_w.length
	# One under another, they reach across the side as the line under them does.
	for value: Label in [_page_label, _tempo_value, _length_value]:
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _wide else Control.SIZE_FILL


## The melody in the editor changed (a stroke, cleared, its pace or length): the state before
## can be gone back to (`undo`), what was undone is forgotten.
func _edited() -> void:
	var now := _state()
	if now == _kept:
		return
	_undo.append(_kept)
	if _undo.size() > MOST_UNDO:
		_undo.pop_front()
	_redo.clear()
	_kept = now
	_show_history()
	_unsaved()


func _state() -> Dictionary:
	return {"tracks": (draft.tracks as Dictionary).duplicate(true), "beat": draft.beat, "steps": draft.steps}


## Back to the editor's melody before its last change.
func undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_state())
	_restore(_undo.pop_back())


## The change undone last, done again.
func redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_state())
	_restore(_redo.pop_back())


func _restore(state: Dictionary) -> void:
	draft.tracks = (state.tracks as Dictionary).duplicate(true)
	draft.beat = state.beat
	draft.steps = state.steps
	_kept = _state()
	_grid.show_melody(draft, _grid.track, mini(_grid.page, _grid.pages() - 1))
	_show_page()
	_choices.refresh()
	_show_history()
	_unsaved()


func _show_history() -> void:
	if _undo_button != null:
		_undo_button.disabled = _undo.is_empty()
		_redo_button.disabled = _redo.is_empty()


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
	_edited()


## Opens melody `i` in the editor (a copy, until saved); `i` == melodies.size() a new one.
func edit(i: int) -> void:
	slot = clampi(i, 0, melodies.size())
	_open(melodies[slot] if slot < melodies.size() else Melody.blank())


## Melody `m` in the editor (a copy).
func _open(m: Dictionary) -> void:
	draft = m.duplicate(true)
	_unsaved()
	# A preset's name is a translation key: a field shows its words, not the key.
	var named: String = draft.title
	_title.text = atr(named) if named.begins_with("[") and named.ends_with("]") else named
	_grid.show_melody(draft, "main", 0)
	_grid.show_rows_of(draft)
	_show_track("main")
	_listen_paused = -1
	_show_page()
	_choices.refresh()
	# A melody opened anew: nothing of another to undo.
	_undo.clear()
	_redo.clear()
	_kept = _state()
	_show_history()
	_show_buttons()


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
	_edited()


func _save() -> void:
	if slot >= Melody.MOST_MELODIES:
		return
	var m: Dictionary = draft.duplicate(true)
	# The server keeps no more than Melody.MOST_KEPT_NOTES notes of a player's melodies.
	var notes := Melody.count(Melody.clean(m))
	for i in melodies.size():
		if i != slot:
			notes += Melody.count(melodies[i])
	if notes > Melody.MOST_KEPT_NOTES:
		_say("[melody_too_many_notes]")
		return
	_saving = [slot, Melody.clean(m)]
	save.emit(slot, m)
	saved(slot, m)


## The server's melodies of the player came (Protocol.MELODIES, after a save or a deletion):
## the melody saved last is among them as it was sent, so «Сохранить» turns green
## (UiStyle.succeed) until the melody in the editor changes.
func kept(list: Array) -> void:
	if _saving.is_empty():
		return
	var at: int = _saving[0]
	var sent: Variant = _saving[1]
	if not sent is Dictionary or at >= list.size() or not list[at] is Dictionary:
		return
	var got: Dictionary = list[at]
	if got.get("tracks") == sent.tracks and is_equal_approx(float(got.get("beat", 0.0)), sent.beat) \
			and got.get("steps") == sent.steps:
		_saving = []
		_kept_lit = true
		UiStyle.succeed(_keep, true)


## The melody in the editor changed (or another opened): what was saved is not what it shows,
## «Сохранить» amber again.
func _unsaved() -> void:
	_saving = []
	if _kept_lit:
		_kept_lit = false
		UiStyle.accent(_keep)


## The melody in the editor as ABC notation, its name in words.
func melody_text() -> String:
	return MelodyAbc.write(Melody.clean(draft), _title.text.strip_edges())


## «Скопировать»: the melody's text into the clipboard; a browser that lets it only in a
## tap of its own copies at the next one (Clipboard), the line asks for it.
func _copy() -> void:
	if Clipboard.copy(melody_text()):
		_copied()
		return
	_say("[copy_tap_again]", COPY_WAIT)
	_wait_copied(COPY_WAIT)


func _wait_copied(left: float) -> void:
	if not is_inside_tree() or left <= 0.0:
		return
	if Clipboard.copied():
		_copied()
		return
	get_tree().create_timer(0.2).timeout.connect(_wait_copied.bind(left - 0.2))


func _copied() -> void:
	_say("[melody_copied]")
	UiStyle.succeed(_copy_button, true)
	get_tree().create_timer(SAID).timeout.connect(_unlit_copy)


func _unlit_copy() -> void:
	if is_instance_valid(_copy_button):
		UiStyle.succeed(_copy_button, false)


## «Поделиться»: the melody's text to the device's sharing (Share).
func _share() -> void:
	Share.text(melody_text())


## «Вставить»: a melody's text from the clipboard opened as a new melody (over unsaved
## changes after a second tap); the device may take a moment, or not give it: then a field
## takes the text pasted by hand.
func _paste(b: Variant) -> void:
	if b is Button and changed() and not _asks.ask(b):
		return
	Clipboard.ask_paste()
	_paste_left = PASTE_WAIT
	_say("[melody_pasting]", PASTE_WAIT)


## The clipboard answered (or not, `got` false): its melody opened, or the field shown.
func _pasted(got: bool, text: String) -> void:
	_paste_left = 0.0
	if not got:
		show_tab(2)
		_paste_row.visible = true
		_paste_field.grab_focus()
		_say("[melody_paste_by_hand]")
		return
	if not _take_text(text):
		_say("[melody_paste_none]")


## Opens the tune written in `text` (ABC) as a new melody, telling what of it did not fit;
## false when there is none in it.
func _take_text(text: String) -> bool:
	var got := MelodyAbc.read(text)
	if got.melody == null or melodies.size() >= Melody.MOST_MELODIES:
		return false
	slot = melodies.size()
	_open(got.melody)
	_close_paste()
	show_tab(2)
	var changes := PackedStringArray()
	if int(got.moved) != 0:
		changes.append(Lang.t("[abc_moved]"))
	if int(got.dropped) > 0:
		changes.append(Lang.f("[abc_dropped]", [int(got.dropped)]))
	if int(got.cut) > 0:
		changes.append(Lang.f("[abc_cut]", [int(got.cut)]))
	if got.rounded:
		changes.append(Lang.t("[abc_rounded]"))
	if changes.is_empty():
		_say("[melody_pasted]")
	else:
		_say(Lang.f("[melody_pasted_with]", [", ".join(changes)]), SAID * 2.0)
	return true


## «Мои работы на устройстве» over this window: the melodies kept there (WorksWindow), one to open in the editor as
## a new one of the player's (saved as any), or the one in the editor to keep.
func open_works() -> void:
	var works: Control = load(WORKS_WINDOW).new(null, "melodies", true)
	works.current = func() -> Dictionary: return draft
	works.taken.connect(func(m: Dictionary) -> void:
		if melodies.size() >= Melody.MOST_MELODIES:
			_say("[sea_tune_full]")
			return
		slot = melodies.size()
		_open(m)
		show_tab(2))
	works.closed.connect(func() -> void:
		panel.visible = true
		fit())
	panel.visible = false
	add_child(works)


func _paste_typed(text: String) -> void:
	if text.strip_edges() != "" and not _take_text(text):
		_say("[melody_paste_none]")


func _close_paste() -> void:
	_paste_field.text = ""
	_paste_row.visible = false


## The sign the grid's notes are written with goes on to the next: none, sharp, flat.
func _next_sign() -> void:
	show_sign([1, -1, 0][[0, 1, -1].find(_grid.sign)])


## The grid writes notes with sign `which` (1 sharp, -1 flat, 0 none); its button shows it.
func show_sign(which: int) -> void:
	_grid.sign = which
	_sign_button.icon = UiStyle.icon(["flat_dark", "natural", "sharp_dark"][which + 1])
	_sign_button.tooltip_text = ["[melody_sign_flat]", "[melody_sign_none]", "[melody_sign_sharp]"][which + 1]
	if which == 0:
		UiStyle.plain(_sign_button)
	else:
		UiStyle.accent(_sign_button)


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
	_foot_last = "listen"
	if _listening:
		_let_ms = Time.get_ticks_msec()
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


## The editor's melody stopped, back to its start: the first page shown, played from there.
func _stop_listening() -> void:
	_let_ms = Time.get_ticks_msec()
	if _listening:
		_listening = false
		hush.emit()
	if _foot_last == "listen":
		_foot_last = ""
	_listen_paused = -1
	_grid.played = -1
	_grid.page = 0
	_grid.queue_redraw()
	_show_page()
	_show_buttons()


## The play boxes as what plays: pause | stop on the melody playing, ▶ | stop on one paused,
## the wide ▶ on the rest.
func _show_buttons() -> void:
	for i in _row_start.size():
		_show_box(_row_start[i], _row_pair[i], i == _playing_slot, _paused.has(i), "[play_melody]")
	if _listen_start != null:
		_show_box(_listen_start, _listen_pair, _listening, _listen_paused >= 0, "[listen]")
	if _foot_start != null:
		_show_foot()


# --- The line of what plays, in its own frame under the window ---------------------

## [the play box of what plays (user 2026-12-15: on the left, as a melody's)][its name, or
## «Ничего не играет»].
func _bottom() -> Control:
	var row := Kit.row(4)
	var foot_box := _play_box("[play_melody]", _foot_play, _foot_stop)
	_foot_start = foot_box.get_child(0)
	_foot_start.disabled = true
	_foot_pair = foot_box.get_child(1)
	row.add_child(foot_box)
	_playing = UiStyle.label("[nothing_plays]", UiStyle.MUTED)
	_playing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playing.clip_text = true
	_playing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_playing)
	return row


## The line as what plays: the melody played here (the editor's or the list's; the one begun
## last when both), else one heard but begun elsewhere (one's own from before the window
## opened, one played along with: ❚❚ off, ■ stops it), else the one paused here last (▶ | ■);
## else none (the wide ▶, off).
func _show_foot() -> void:
	var now := Time.get_ticks_msec()
	var on := ""
	var playing := true
	if _listening and (_foot_last == "listen" or _playing_slot < 0):
		on = "listen"
	elif _playing_slot >= 0:
		on = "row"
		_foot_slot = _playing_slot
	elif _heard_kind != NONE and now - _let_ms > ASKED * 1000.0:
		on = "heard"
	else:
		playing = false
		if _foot_last == "listen" and _listen_paused >= 0:
			on = "listen"
		elif _foot_last == "row" and _paused.has(_foot_slot) and _foot_slot < melodies.size():
			on = "row"
	_foot_on = on
	_show_box(_foot_start, _foot_pair, playing and on != "", not playing and on != "", "[play_melody]")
	(_foot_pair.get_child(0) as Button).disabled = on == "heard"
	(_foot_pair.get_child(1) as Button).tooltip_text = "[stop_playing]" if on == "heard" else "[stop_to_start]"
	if now < _said_until:
		return
	var text := "[nothing_plays]"
	match on:
		"listen":
			text = _heard_text if _heard_kind == LISTENED else _name_of(draft)
		"row":
			text = _heard_text if playing and _heard_kind == MINE else _name_of(melodies[_foot_slot])
		"heard":
			text = _heard_text
	_playing.text = text


static func _name_of(m: Dictionary) -> String:
	return m.title if m.title != "" else "[melody_untitled]"


## The line's ▶ / ❚❚: the melody it shows played on or paused.
func _foot_play() -> void:
	if _foot_on == "row":
		_play_row(_foot_slot)
	elif _foot_on == "listen":
		_listen_or_pause()


## The line's ■: the melody it shows stopped back to its start (one heard but not begun here:
## all the player's music stopped).
func _foot_stop() -> void:
	if _foot_on == "row":
		_stop_row(_foot_slot)
	elif _foot_on == "listen":
		_stop_listening()
	else:
		_stop_all()


func _stop_all() -> void:
	_playing_slot = -1
	_listening = false
	_paused.clear()
	_listen_paused = -1
	_foot_last = ""
	_let_ms = Time.get_ticks_msec()
	stop.emit()
	_show_buttons()


## The line of what plays says `text` for `seconds` (what plays shows again after it).
func _say(text: String, seconds := SAID) -> void:
	_playing.text = text
	_said_until = Time.get_ticks_msec() + int(seconds * 1000.0)


## Whose music `heard` tells: none, the editor's listened to, the player's own melody, a
## melody the player plays along with.
const NONE := 0
const LISTENED := 1
const MINE := 2
const JOINED := 3


## Tells what plays: `text` a key or a Lang.line ("" none), `kind` whose it is, the step it is at.
func show_playing(text: String, step := -1, kind := NONE) -> void:
	var now := Time.get_ticks_msec()
	_heard_text = text
	_heard_kind = kind if text != "" else NONE
	var was := [_playing_slot, _listening]
	_mine_step = step if kind == MINE else -1
	_join_keys(kind == JOINED)
	# A melody the grid followed and no longer heard (played to its end, not paused here).
	var ended := false
	if kind != MINE and _playing_slot >= 0 and now - _asked_ms > ASKED * 1000.0:
		ended = _playing_slot == slot
		_playing_slot = -1
	if kind != LISTENED and _listening and now - _listen_ms > ASKED * 1000.0:
		_listening = false
		_listen_paused = -1
		ended = true
	var shown := -1
	if kind == LISTENED or kind == MINE and _playing_slot == slot:
		shown = step
	_grid.played = shown
	if ended and shown < 0 and _grid.page != 0:
		# Back to the melody's start, as its ■ does (user 2026-12-15): ▶ plays it from there.
		_grid.page = 0
		_show_page()
	elif shown >= 0 and _grid.page != shown / Melody.PAGE:
		_grid.page = shown / Melody.PAGE
		_show_page()
	_grid.queue_redraw()
	if was != [_playing_slot, _listening]:
		_show_buttons()
	else:
		_show_foot()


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
	# Wide and low (a phone on its side): the grid on the left, its controls on the right.
	# The window stands at one size (`full`): the grid takes the room the rest leaves.
	var wide := screen.x > screen.y * 1.2
	if wide != _wide:
		_wide = wide
		var body: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
		body.add_theme_constant_override("separation", GAP)
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var page := _ed_body.get_parent()
		var at := _ed_body.get_index()
		_ed_body.remove_child(_grid)
		_ed_body.remove_child(_ed_side)
		page.remove_child(_ed_body)
		_ed_body.free()
		_ed_body = body
		page.add_child(_ed_body)
		page.move_child(_ed_body, mini(at, page.get_child_count() - 1))
		_ed_body.add_child(_grid)
		_ed_body.add_child(_ed_side)
		_grid.size_flags_stretch_ratio = 1.6 if wide else 1.0
		_ed_side.size_flags_vertical = Control.SIZE_FILL
		_arrange()
	_list_scroll.custom_minimum_size.y = 0


func back() -> void:
	queue_free()


## Whether a text is being typed (the melody's name, a melody pasted): the game's keys wait.
func typing() -> bool:
	return _title != null and _title.has_focus() or _paste_field != null and _paste_field.has_focus()


## What plays, asked of the owner (`heard`: [text, step, kind]) every HEARD_EVERY seconds.
var heard := Callable()
const HEARD_EVERY := 0.1
var _heard_left := 0.0


func _process(delta: float) -> void:
	if _paste_left > 0.0:
		_paste_left -= delta
		var state := Clipboard.paste_state()
		if state == Clipboard.PASTE_GOT:
			_pasted(true, Clipboard.pasted_text())
		elif state == Clipboard.PASTE_FAILED or _paste_left <= 0.0:
			_pasted(false, "")
	_heard_left -= delta
	if _heard_left > 0.0 or not heard.is_valid():
		return
	_heard_left = HEARD_EVERY
	var h: Array = heard.call()
	show_playing(h[0], h[1], h[2] if h.size() > 2 else NONE)
