extends "res://src/client/ui/settings/settings_menu_list.gd"
## The settings window and the playtest window, a window of the kit opened from the pause menu. Both are
## lists of rows "name ‹ value ›": a tap or a click on an arrow picks the next value,
## which suits a thumb as well as a mouse; the keyboard moves between rows with the
## arrows and changes a value with Left / Right or Enter. Values come from and go to
## Settings (plan/design/ui.md, section 6). Both pages are split into sections by tabs
## under the title (see PAGES): the settings into Игра (the language, time, death, what is
## done by itself, building, other players), Управление (the stick and the buttons or the
## keys, the camera), Интерфейс (sizes, hints, which HUD buttons show, what the maps show),
## Графика (it starts with the quality preset, any change by hand makes it «своё»), Звук
## (the volumes, see Sound) and Другое; the playtest page into Мир, Сервер, Игрок, Пещеры,
## Маркеры, Отладка, with buttons for what is done once (into the test world, the tools into
## the bag, to a marker set on the map: Маркеры lists them with their colour and column;
## Сервер: the playtest server on GitHub apart from the server played on or made here,
## see _server_rows). A tab begins with its main options (MainOptions); the rest wait under the
## strip «Дополнительные настройки» at its end, which opens them (_add_part), or stand in their
## places while «Показать все настройки» of «Другое» is on; what an option does is said under
## its name where the name does not say it (ABOUT). On a server that lets the player cheat the
## playtest page opens without the developer mode too, with its CHEAT_TABS alone. It also
## shows the version of the build and opens the list of recent changes ("changes" page,
## its legend of kinds above the buttons; the main menu opens it too), no taller than the
## settings and scrolling, made CHANGES_STEP changes at a time as it is scrolled down; its tab
## «Итоги недели» tells each week shortly for a player (docs/WEEKLY_NEWS.md, _add_weeks).
## With the player's consent («Другое» → «Конфиденциальность», ConsentWindow, the policy
## on the "privacy" page) «Другое» has the section «Отладка» (diag_rows) with the journal's
## windows: «Аналитика» ("analytics" page) and «Подробные данные» ("details"), their tabs
## (pictures, the one shown named) and texts from DiagReport (docs/systems/logs.md), a tab
## or the whole copied, the whole shared; and «Бенчмарк» (_bench_rows), its report a tab of
## «Аналитика».
## All the pages are as wide: one or two columns of rows (see layout) and room for the bar.
## A chain of parts by topic: settings_menu_base ← _options ← _test ← _files ← _debug ← _changes ← _list ← this one, the
## window itself. What a part needs of a later one the base declares empty (_fill, refresh, open, _all_rows, _paint_news).

const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
## Room kept for the scroll bar on every page, so all of them are as wide: the bar and
## a gap on each side of the rows, so the bar never touches the arrows.
const BAR_GAP := UiStyle.BAR_GAP
const BAR_ROOM := Kit.BAR_ROOM
## Sections with nothing to set yet: their tabs are dimmed, «скоро».
const SOON := []
const TAB_HEIGHT := 32
## So many tabs in a row have names alone; more have pictures, the one shown its name beside it.
const TABS_NAMED := 3
## How tall the buttons under the rows are.
const ROW_TALL := 32

signal closed

var _tabs: HBoxContainer
## The page the tabs were made for.
var _tabs_page := ""
## Its row: before it, while «Что нового» is asked for (_tell_version), a throbber.
var _version_row: HBoxContainer
var _changes: Button
## «Очистить журнал» on the freezes' page (two taps, TwoTap).
var clear: Button
var _share: Button
## Over the bottom row on the report page: «Скопировать вкладку» (the tab shown, tab_text)
## and «Скопировать всё» (the whole report, shown_text).
var copy_row: HBoxContainer
var copy_tab: Button
var _copy_all: Button
## Where the pages left for their own (SUB_PAGES) were scrolled, for «Назад».
var _scrolls := ScrollKeep.new()
## What «Тестирование» shows of who may cheat (_cheats_now), as its page was last made.
var _cheats_shown := []
## «Идеи и отзывы» on the changes page: the players' talk on GitHub (Updates.open_feedback).
var _feedback: Button
## How tall the list's window stands on a page with tabs: its longest section's
## (_page_height), so the tabs do not move. The window's height, not the rows': a tab
## shorter than it leaves room under its rows and shows no scroll bar.
var _tall := 0
## The kinds of change and their icons, under the changes.
var _legend: PanelContainer
var _legend_grid: GridContainer
## The rows of the pages made anew each time they show (_plain: the changes, the journal's tabs, the keys…).
var _plain_choices := choices
## The column of the pages made anew each time they show.
var _plain: VBoxContainer
## The benchmark's: false builds every section anew each time it shows, as before optimization row 18.
var keep := true
## The rows, as the tests read them.
var shown_rows: Array[Dictionary]:
	get:
		return choices.rows
var _head_row: HBoxContainer
## «По умолчанию» on the settings page: the first tap asks, the second puts every
## setting back as it comes (Settings.reset).
var defaults_button: Button


func _ready() -> void:
	visible = false
	# The world behind is blurred and darkened already (Hud.system_menu_open).
	backdrop = Color.TRANSPARENT
	build("", 6, Kit.WIDTH)
	_head_row = make_head("")
	box.add_child(_head_row)
	_version_row = Kit.row(5)
	_version_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_version_row)
	_throbber = Kit.throbber()
	_version_row.add_child(_throbber)
	_version = UiStyle.label("", UiStyle.MUTED)
	_version_row.add_child(_version)
	# The tabs joined as one, as tall as the window's buttons (TabRow.tabs).
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", -2)
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_tabs)
	# The rows scroll when the window is taller than a small screen with a big interface.
	# The rows keep their place whether the bar shows or not: a little room on the left,
	# the bar's on the right.
	_holder = Kit.column(0)
	scroll = Kit.scroll(_holder)
	_sight = ListSight.new(scroll)
	_plain = Kit.column(4)
	_holder.add_child(_plain)
	list = _plain
	box.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_legend = PanelContainer.new()
	_legend.add_theme_stylebox_override("panel", UiStyle.field())
	box.add_child(_legend)
	_legend_grid = GridContainer.new()
	_legend_grid.add_theme_constant_override("h_separation", 12)
	_legend_grid.add_theme_constant_override("v_separation", 4)
	_legend_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_legend.add_child(_legend_grid)
	for k in CHANGE_KINDS:
		_legend_grid.add_child(_change_line(k, CHANGE_KINDS[k], UiStyle.MUTED, 0))
	var keep := Kit.row(6)
	box.add_child(keep)
	_keep = _bottom(keep, "[save]", _keep_test)
	defaults_button = _bottom(keep, "[defaults]", Callable())
	_asks.guard(defaults_button, _reset)
	copy_row = Kit.row(6)
	box.add_child(copy_row)
	copy_tab = _bottom(copy_row, "[copy_tab]", func() -> void: _copy_text(copy_tab, tab_text))
	_copy_all = _bottom(copy_row, "[copy_all]", func() -> void: _copy_text(_copy_all, shown_text))
	# «Обновить» (the main one, when shown) last: the main button stands on the right of its row, the others left
	# of it (Kit's rule).
	var buttons := Kit.row(6)
	_buttons = buttons
	box.add_child(buttons)
	_changes = Kit.leads(_bottom(buttons, "[whats_new]", open.bind("changes", "test")))
	_feedback = _bottom(buttons, "[ideas_and_feedback]", Updates.open_feedback)
	copy = _bottom(buttons, "[copy]", _copy_shown)
	_share = _bottom(buttons, "[share]", _share_shown)
	clear = _bottom(buttons, "[clear_the_tab]", Callable())
	_asks.guard(clear, _clear_tab)
	_update = _bottom(buttons, "[update]", _update_game)
	UiStyle.accent(_update)
	_setup_choices(choices)
	show_fitted()


## A button of the bottom row, sharing its width with the others.
func _bottom(row: Node, text: String, action: Callable) -> Button:
	var b := Kit.button(text, action, 0, ROW_TALL)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b


## Opens page `which`; from the changes, freezes and report pages «Назад» goes to page
## `back`, or closes the window when it is "".
func open(which: String, back := "test") -> void:
	# A page left for one of its own (SUB_PAGES): «Назад» brings it back where it was scrolled.
	if which in SUB_PAGES and page != "" and not (page in SUB_PAGES) and visible:
		_scrolls.keep(page, [scroll])
	page = which
	if which in SUB_PAGES:
		_back_to = back
	if which == "changes":
		week_at = 0
	_fill()


## Whether the world behind should be seen sharp: the settings on «Графика», where a
## change is looked at in the world (Hud.system_menu_open).
func shows_world() -> bool:
	return visible and page == "settings" and sections.get("settings", "") == "graphics"


## Shows section `key` of the page shown (see PAGES).
func show_section(key: String) -> void:
	sections[page] = key
	_fill()


## The tabs of page `which` (see PAGES), made when the page changes.
func _make_tabs(which: String) -> void:
	var tabs := tabs_of(which)
	var touch: bool = game.controls.touch
	var made := "%s %d %s" % [which, tabs.size(), touch]
	if _tabs_page == made:
		return
	_tabs_page = made
	Kit.clear(_tabs)
	tab_buttons.clear()
	for sec in tabs:
		var key: String = sec[0]
		var b := TabRow.small_button(sec[1], show_section.bind(key))
		b.custom_minimum_size.y = TAB_HEIGHT
		b.disabled = key in SOON
		b.tooltip_text = "[soon_n2]" if b.disabled else ""
		if tabs.size() > TABS_NAMED:
			# A picture each, the one shown with its name too (_light_tabs): five or six names do
			# not stand across an upright phone (the user's asks 2026-12-02 and 2026-12-08).
			b.icon = UiStyle.centred(UiStyle.icon("keyboard" if key == "controls" and not touch else sec[2]))
			b.expand_icon = false
			b.tooltip_text = sec[1]
			b.custom_minimum_size.x = TAB_HEIGHT
		_tabs.add_child(b)
		tab_buttons[key] = b


## Lights the tab shown of the page. Of tabs with pictures it alone has its name; one of the journal's windows has its
## count beside either, with no « · » before it («Фризы 3», DiagReport.count).
func _light_tabs() -> void:
	for sec: Array in tabs_of(page):
		var b: Button = tab_buttons[sec[0]]
		var on: bool = sec[0] == sections[page]
		TabRow.light(b, on)
		if b.icon == null:
			continue
		var n: int = diag.count(sec[0]) if page in SHARED_TABS else 0
		var words := ([Lang.t(sec[1])] if on else []) + ([str(n)] if n > 0 else [])
		b.text = " ".join(words)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if words.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
		TabRow.dark_icon(b, on)


## Builds the rows of the page (and section) shown and shows them.
func _fill() -> void:
	_finish_part()
	Kit.clear(_plain)
	_asks.disarm()
	var which := page
	var info := build_info()
	_tell_version()
	_version_row.visible = not which in ["settings", "keys", "bench"]
	_changes.visible = which == "test"
	_feedback.visible = which == "changes"
	clear.visible = which in SHARED_TABS and sections[which] in DiagReport.CLEARS
	_light_update()
	copy.visible = which == "probe"
	copy_row.visible = which in SHARED_TABS
	for b: Button in [copy, copy_tab, _copy_all]:
		UiStyle.succeed(b, false)
	copy.text = "[copy]"
	copy_tab.text = "[copy_tab]"
	_copy_all.text = "[copy_all]"
	# The phone's sharing: the browser's, or the Android app's own chooser. A browser without it saves the file.
	_share.visible = which in SHARED_TABS and Share.takes_file()
	_share.text = "[share]" if Share.available() else "[download_report]"
	_show_buttons()
	show_arrow(_leads_back())
	defaults_button.visible = which in ["settings", "test", "keys"]
	# Kept switches begin the developer mode's games, not a server's (SettingsBase.TEST_SAVED).
	_keep.visible = which == "test" and game.settings.testing_unlocked
	_cheats_shown = _cheats_now() if which == "test" else []
	_kept_lit = which == "test" and game.settings.test_kept()
	UiStyle.succeed(_keep, _kept_lit)
	_tabs.visible = PAGES.has(which) or which == "changes"
	_legend.visible = which == "changes" and sections.changes == "all" and not info.changes.is_empty()
	# A section gone since it was shown («Отладка» once the consent was taken back): the first.
	var tabs := tabs_of(which)
	if not tabs.is_empty() and not tabs.any(func(t: Array) -> bool: return t[0] == sections.get(which, "")):
		sections[which] = tabs[0][0]
	_make_tabs(which)
	_light_tabs()
	# A section of «Настройки» or «Тестирование» built before and alike now is shown as it is (_kept).
	var key := "%s/%s" % [which, sections.get(which, "")]
	var rows: Array = section_rows(sections[which]) if PAGES.has(which) and not which in SHARED_TABS else []
	var shape := _shape(rows) if PAGES.has(which) and not which in SHARED_TABS else []
	if not keep:
		for e: Dictionary in _kept.values():
			e.list.queue_free()
		_kept.clear()
	var kept: Dictionary = _kept.get(key, {})
	var reuse: bool = not kept.is_empty() and kept.shape == shape and kept.lang == Lang.code
	if not kept.is_empty() and not reuse:
		kept.list.queue_free()
		_kept.erase(key)
	if not shape.is_empty() and reuse:
		list = kept.list
		choices = kept.choices
		_actions = kept.actions
		_noted = kept.noted
		_more = kept.more
		_filled = key
	elif not shape.is_empty():
		_new_kept(key, shape)
	else:
		_filled = ""
		_more = {}
		list = _plain
		choices = _plain_choices
		choices.clear()
	for c in _holder.get_children():
		c.visible = c == list
	if which == "changes":
		head_title.text = "[whats_new]"
		if sections.changes == "week":
			_add_weeks(info.get("weeks", []))
		else:
			_add_changes(info.changes)
	elif which in SHARED_TABS:
		head_title.text = "[analytics]" if which == "analytics" else "[detailed_data]"
		_add_diag(which, sections[which])
	elif which == "privacy":
		# The short name: the long one is wider than an upright phone in the title's font.
		head_title.text = "[privacy]"
		list.add_child(_paragraph("[privacy_policy_text]", UiStyle.INK))
	elif which == "probe":
		head_title.text = "[shader_probe]"
		shown_text = ShaderProbe.report()
		list.add_child(_paragraph(shown_text, UiStyle.INK))
	elif which == "keys":
		head_title.text = "[keys_title]"
		_keys_page.fill()
	elif which == "bench":
		head_title.text = "[benchmark]"
		_bench_page.fill()
	elif which == "parts":
		head_title.text = "[what_is_drawn]"
		_add_parts()
	else:
		head_title.text = "[settings]" if which == "settings" else "[testing]"
		# Its grids in as many columns as the window has now (layout may have changed them meanwhile).
		for c in _grids():
			c.columns = _columns
		_pad_grids()
		if reuse:
			_renew_kept(rows)
		if not reuse:
			_add_rows(rows)
			_pad_grids()
	_paint_news(which)
	visible = true
	refresh()
	choices.set_focus(0)
	scroll.scroll_vertical = 0
	fit()


## "Назад": the changes, freezes and report pages go back to where they were opened
## from (see open), the other pages close.
## «По умолчанию», on its second tap: the settings as they come.
func _reset() -> void:
	if page == "keys":
		_keys_page.reset()
	elif page == "test":
		game.settings.reset_test()
	else:
		game.settings.reset()
	_fill()


func _keep_test() -> void:
	game.settings.save_test()
	_light_keep()


func back() -> void:
	go_back()


func go_back() -> void:
	if _leads_back():
		# A page opened from a page of its own («Бенчмарк» → its report) leads on to the settings.
		open(_back_to, "settings")
		_scrolls.restore(page, [scroll])
	else:
		close()


func close() -> void:
	_finish_part()
	NewsMarks.saw(_sight)
	_news_of = ""
	visible = false
	page = ""
	_scrolls.forget()
	closed.emit()


## Updates every value label from the game state (values change by hotkeys too, and the
## clock runs while the playtest page is open).
func refresh() -> void:
	if page == "test" and _cheats_shown != _cheats_now():
		_refill()
		return
	_light_keep()
	choices.refresh()

## Seconds between the updates of the shown values while the window is open.
const REFRESH_EVERY := 0.5

var _refresh_in := 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	if _awaits and not Updates.asking():
		_answered()
	if shown_rows.is_empty():
		return
	# The folded rows are built while the tab is looked at, a row a frame, so that the part opens at once.
	_build_more(1)
	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = REFRESH_EVERY
		refresh()


## Hidden, the window is laid out as it opens (_fill).
func fit() -> void:
	if visible:
		super()


## The settings page puts its rows in two columns on a wide screen too low for them in one; the
## playtest and changes pages are no taller than the settings and scroll, a bar at the
## side.
func layout(screen: Vector2) -> void:
	# The most the window may stand (Kit.window_tall).
	var most := screen.y - 2 * MARGIN
	var rest := _head_row.size.y + 6 + 2 * 6
	if _buttons.visible:
		rest += ROW_TALL + 6
	if defaults_button.visible:
		rest += defaults_button.size.y + 6
	if copy_row.visible:
		rest += ROW_TALL + 6
	# As on the settings page, whose tabs the changes page has not.
	var room := most - rest - TAB_HEIGHT - 6
	# Every page takes the columns the settings need, so all are as wide; their parts folded, so that none opened or folded
	# changes them.
	var n := 2 if _page_height("settings", 1, true) > room and Kit.double_fits(screen) else 1
	if n != _columns and page in SUB_PAGES:
		_columns = n
		_fill()
		return
	_set_columns(n)
	_legend_grid.columns = CHANGE_KINDS.size() if n > 1 else 2
	if _version_row.visible:
		room -= _version_row.size.y + 6
	if _legend.visible:
		room -= _legend.get_combined_minimum_size().y + 6
	if not _tabs.visible:
		room += TAB_HEIGHT + 6
	# The list's height asked, not its size reset: reset_size shrank it to its least width
	# until the next layout of its box, which a page made anew in place («Очистить данные
	# серверов») did not bring, so its rows moved sideways.
	# A page with tabs keeps one height whatever its tab: its longest section's
	# (_page_height), and a tab whose rows stand taller (wrapped names and notes, a long
	# list of markers) scrolls in it; the window never grows or shrinks on a tab.
	var tall := list.get_combined_minimum_size().y
	if PAGES.has(page):
		tall = _tall
	if page in SHARED_TABS or page == "changes":
		# Their tabs are lists of any length: the window stands as tall as the settings', whatever
		# the tab, so the tabs never move; a longer tab scrolls.
		tall = _page_height("settings", _columns)
	var high := minf(tall, room)
	scroll.custom_minimum_size = Vector2(content_width() + BAR_ROOM, high)
	# `rest` above is the parts' sizes as last laid out (a line shown anew has none yet), so
	# the panel is measured too: a list cut by the common height makes up the difference,
	# and every such page («Настройки», «Что нового», «Аналитика», «Подробные данные»…)
	# stands exactly Kit.window_tall high (user 2026-12-01).
	var over := panel.get_combined_minimum_size().y - most
	if over > 0.0 or (over < 0.0 and tall > high):
		scroll.custom_minimum_size.y = clampf(high - over, minf(60.0, high), maxf(tall, high))


## Puts the rows in `n` columns; a page with tabs is as tall as its longest section, so
## the tabs do not move. Only the window takes that height (_tall), never the rows: rows
## made that tall scrolled every tab, the short ones too, once the window was lower.
func _set_columns(n: int) -> void:
	_columns = n
	for c in _grids():
		c.columns = n
	_pad_grids()
	_tall = _page_height(page, n)


## The answer «Что нового» waited for is here, or none came. What a newer build brings comes on top at once, unless the
## player reads on already, further down or in an older week: then «Обновить» alone tells of it, and the red dot on the
## way here once the window is closed.
func _answered() -> void:
	if Updates.newer() and scroll.scroll_vertical == 0 and week_at == 0:
		_fill()
		return
	_tell_version()
	_light_update()
	fit()


## A key pressed while «Клавиши» waits for one is the new key (KeysPage.take), before the
## window's own keys and the game's.
func _input(event: InputEvent) -> void:
	if visible and page == "keys" and _keys_page.take(event):
		get_viewport().set_input_as_handled()


## Arrows and Enter on the keyboard, Escape closes.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed):
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			if not event.echo:
				go_back()
		KEY_UP, KEY_W, KEY_DOWN, KEY_S when shown_rows.is_empty():
			var down: bool = event.physical_keycode in [KEY_DOWN, KEY_S]
			scroll.scroll_vertical += 24 if down else -24
		KEY_ENTER, KEY_SPACE when not shown_rows.is_empty():
			choices.step(choices.focus, 1)
		_:
			if not choices.key(event):
				return
	get_viewport().set_input_as_handled()


## Screen rectangles of the arrows, for the F3 debug line and the browser smoke test; a row with a switch has none.
func debug_rects() -> Dictionary:
	var out := {}
	for r in shown_rows:
		var b: Button = r.right
		out[r.name.text] = b.get_global_rect() if b != null and b.is_visible_in_tree() else Rect2()
	return out
