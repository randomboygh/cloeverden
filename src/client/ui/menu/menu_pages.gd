extends "res://src/client/ui/menu/menu_loading.gd"
## The main menu, part three (main_menu.gd): the pages of its panel and their buttons
## (the first page, «Одиночная игра», «Мультиплеер», «Редакторы»), the screens opened over it (a new
## world, the saved worlds, joining and hosting, the editors, the settings, «Что нового»), playing the
## world asked for, and the panel laid out on the screen with the keyboard's focus.

const WorldStore := preload("res://src/shared/world/world_store.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
## A newer build: the dot on «Что нового», the throbber while it is asked for (_update_dot).
const Updates := preload("res://src/client/net/updates.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const WorldKinds := preload("res://src/client/ui/menu/world_kinds.gd")
## The menu's own screens are compiled when first opened, not at the game's start
## (StartTimes: compiling every script was most of the start).
const WORLD_SETUP := "res://src/client/ui/menu/world_setup.gd"
const SETTINGS_MENU := "res://src/client/ui/settings/settings_menu.gd"
const WORLD_LIST := "res://src/client/ui/menu/world_list.gd"
const JOIN_SCREEN := "res://src/client/ui/server/join_screen.gd"
const HOST_SCREEN := "res://src/client/ui/server/host_screen.gd"
const REPORT_WINDOW := "res://src/client/ui/debug/report_window.gd"
const RUN_REPORT := "res://src/client/ui/debug/run_report.gd"
const CONSENT_WINDOW := "res://src/client/ui/settings/consent_window.gd"
const CONTINUE_AS := "res://src/client/ui/character/continue_as.gd"
const LEAVE_SERVER := "res://src/client/ui/server/leave_server.gd"
const SERVER_WORDS := "res://src/client/ui/server/server_words.gd"
const CODE_WINDOW := "res://src/client/ui/character/code_window.gd"
## The page «Редакторы»: [the button, its name, the editor's script, what it is made with after the game].
## Each is a window with a signal `closed`, opened over the menu.
const EDITORS := [
	["game", "[editors_game]", "res://src/client/ui/editor/content_editor.gd", []],
	["models", "[editors_models]", "res://src/client/ui/editor/model_desk.gd", []],
	["music", "[music]", "res://src/client/ui/editor/music_desk.gd", []],
	["pictures", "[editors_pictures]", "res://src/client/ui/editor/works_window.gd", ["pictures"]],
	["books", "[editors_books]", "res://src/client/ui/editor/works_window.gd", ["books"]],
	["looks", "[character]", "res://src/client/ui/editor/looks_window.gd", []],
]
## The buttons the menu's own scene answers itself: the pages, the world asked for (play) and leaving the game.
const ON_ITS_OWN := ["single", "multi", "editors", "back", "play", "quit", "report"]
## The logo's top as a share of the screen's height, and UI px between it and the column.
const TITLE_AT := 0.1
const GAP := 14
## The least room between a button's name and its tag on one line.
const TAG_GAP := 8
signal opened
signal closed

## Where the cancel button on the loading screen goes, kept over the restart it makes (and over
## the restart that loads another world): "single" (the page «Одиночная игра»),
## "worlds" (the list of worlds), "multi" (the page «Мультиплеер»), "" (the first page).
static var back_to := ""
## This menu is in its own scene (start.gd), the rest of the game not there yet: what needs it waits for Main (go_over).
var alone := false
## The button of this page that waits so, "" for none, or for the world itself.
var asked := ""
## What each button does, by name.
var _actions := {}
## True while the menu or the loading screen takes the screen (the landscape may still
## be fading after that).
var is_open := false
## The panel's buttons and the page they are of: "top", "single", "multi" or "editors".
var _box: VBoxContainer
var page_now := "top"
## A server can be made here: a computer or the Android app, not the browser, which takes
## no connections (a shot sets it).
var host_here := OS.has_feature("pc") or OS.has_feature("android")
## Frames until the page shown says where its buttons are (the browser test taps them).
var _announce := 0
## Under the buttons of «Мультиплеер»: why «Создать сервер» is not here.
var note: Label
## Buttons by name, and the names in order of the keyboard focus.
var buttons := {}
var _order := []
var _focus := 0
## The settings, made when first opened (settings_menu).
var _settings: Control = null
## The screen open over the menu: WorldSetup, WorldList or JoinScreen.
var setup_screen: Control
## A world was asked for: the menu goes in once it is ready.
var _want_play := false
## The player has been in the world: Escape goes back there.
var _entered := false
var _fading := false
var _shown := false
## The column's least width it was laid out with (_refit).
var _fit_wide := 0.0
var _column: VBoxContainer
## Holds the panel's buttons: it scrolls when the page is taller than the room for it.
var _scroll: ScrollContainer
## Between the scroll and the buttons: room for its bar while it scrolls.
var _room: MarginContainer


## The server of one's own that runs apart from the game (ServerLink.apart, ApartServer), null for none.
func _own_server() -> Node:
	var node: Node = game.link.apart()
	return node if node != null and node.up() and game.link.hosted == null else null


## Into it. One of another version of the game lets this one not in: its window says so and starts it again (HostScreen).
func _into_own() -> void:
	var own := _own_server()
	if own == null:
		# Gone while the rest of the game was waited for (_press).
		fill_page("multi")
	elif own.same():
		game.link.join_apart()
	else:
		open_host()


## A server apart from the game was found, is gone, or its players came or left: the page shown is filled anew.
func _on_own_server_changed() -> void:
	if is_open and not loading and setup_screen == null and page_now != "editors":
		fill_page(page_now)


## The buttons of `page` in the panel, the one to press first lit (and the keyboard on
## it).
func fill_page(page: String) -> void:
	page_now = page
	Kit.clear(_box)
	buttons.clear()
	_actions.clear()
	_order.clear()
	note = null
	var joined: bool = game.link.join_url != ""
	var on_server: bool = joined and game.link.welcomed() and game.link.join_error == ""
	var own := _own_server()
	var lit := ""
	match page:
		"top":
			# Opened over a running world (the pause menu, the death screen): back into it.
			# The pause's own come with it: a long freeze told of (HudMenus.offer_report), the window of the server made
			# here a touch away.
			var resume: bool = _entered and settled
			if resume:
				_add_button(_box, "resume", "[continue]", close)
				if game.hud.froze > 0 and game.settings.asks_freezes():
					_add_button(_box, "froze", "[send_report]", game.hud.open_report)
				if game.link.mine() != null:
					_add_button(_box, "own", "[server_name]", open_host)
			if game.link.hosted != null:
				# Its bundles are the server's while it runs.
				_add_button(_box, "single", "[single_player]", Callable(), "[server]")
			else:
				Kit.leads(_add_button(_box, "single", "[single_player]", fill_page.bind("single")))
			Kit.leads(_add_button(_box, "multi", "[multiplayer]", fill_page.bind("multi")))
			if own != null:
				_two_lines("multi", Lang.f("[server_players]", [own.server.online()]))
			Kit.leads(_add_button(_box, "editors", "[editors]", fill_page.bind("editors")))
			_add_button(_box, "changes", "[whats_new]", _open_changes)
			if LastLog.crashed:
				_add_button(_box, "report", "[send_report]", open_report, "[after_a_crash]")
			_add_button(_box, "settings", "[settings]", open_settings)
			if game.settings.testing_here():
				_add_button(_box, "test", "[testing]", open_settings.bind("test"))
			_paint_news()
			if OS.has_feature("web"):
				_add_button(_box, "quit", "[quit]", Callable(), "[tab]")
				buttons.quit.tooltip_text = "[in_a_browser_the_game]"
			else:
				_add_button(_box, "quit", "[quit]", ask_to_quit, "[server_stays]" if own != null else "")
			lit = "multi" if joined or game.link.made_here() != null else "single"
			if resume:
				lit = "resume"
			if GlWatch.software():
				_slow_drawing()
			elif StartTimes.slow_code():
				_slow_code()
		"single":
			_caption("[single_player]")
			var refused: bool = game.save.refused() and game.link.join_url == ""
			_add_button(_box, "play", "[continue]", Callable() if refused else _play_single)
			_describe_world(buttons.play)
			if refused:
				_missing_bundles()
			_add_button(_box, "new", "[new_game]", show_world_setup)
			_add_button(_box, "worlds", "[load_game]", open_worlds)
			_paint_news()
			lit = "worlds" if refused else "play"
		"multi":
			_caption("[multiplayer]")
			var hosting: bool = game.link.hosted != null
			if own != null and not joined:
				_add_button(_box, "server", "[into_your_server]", _into_own)
				_two_lines("server", Lang.f("[title_players_of]", [own.told.title, own.server.online(), own.told.max_players]))
			if on_server:
				_add_button(_box, "server", "[back_to_the_server]", play.bind("multi"))
				if not hosting:
					# Out of one's land the character stays a while (Server.linger_of).
					var home: bool = game.land.own(game.land.here())
					_add_button(_box, "leave", "[disconnect]", func() -> void:
						game.link.leave_server()
						game.restart.call_deferred(false), "[leaves_at_once]" if home else "[stays_for_30_s]")
			if hosting:
				_add_button(_box, "join", "[join]", Callable(), "[server]")
			else:
				_add_button(_box, "join", "[join]", open_join.bind(""))
			if host_here:
				_add_button(_box, "host", "[server_running]" if hosting or own != null else "[create_a_server]", open_host,
					load(SERVER_WORDS).span(int(own.told.up / 60.0)) if own != null else "")
			else:
				# Not here, but it says where it is.
				_add_button(_box, "host", "[create_a_server]", _host_elsewhere, "[on_pc]")
				buttons.host.add_theme_color_override("font_color", Color(UiStyle.MUTED, 0.6))
				buttons.host.add_theme_color_override("font_hover_color", Color(UiStyle.MUTED, 0.8))
			_add_button(_box, "code", "[character_code]", open_code)
			_paint_news()
			lit = "server" if on_server or (own != null and not joined) else ("host" if hosting else "join")
		"editors":
			_caption("[editors]")
			for e: Array in EDITORS:
				_add_button(_box, e[0], e[1], open_editor.bind(e[0]))
			lit = "game"
	UiStyle.accent(buttons[lit])
	buttons[lit].add_theme_color_override("font_focus_color", UiStyle.DARK_INK)
	_set_focus(_order.find(lit))
	if is_open:
		_fit()
		# Laid out in two frames: then the page says where its buttons are.
		_announce = 2


## The easter egg opens the developer mode: «Тестирование» comes into the page shown at once.
func _explode() -> void:
	super()
	if page_now == "top" and not buttons.has("test"):
		fill_page("top")


## `text` under the name of button `key`, as tall as «Продолжить».
func _two_lines(key: String, text: String) -> void:
	buttons[key].text = Lang.f("%s\n%s", [buttons[key].text, text])
	buttons[key].custom_minimum_size.y = PLAY_H


## «Продолжить» in two lines, like a row of «Загрузить мир»: the seed and the kind of
## world under the word, the day at the right of it (from the save: the world is not
## loaded yet, or from the clock when it is), or that the world is on the server apart from the game: it is played there
## then (Main._world_taken). Joined to a server it stays one line.
func _describe_world(b: Button) -> void:
	if game.link.join_url != "":
		return
	var test: bool = game.world_seed == WorldStore.TEST_SEED
	var demo: bool = game.world_seed == WorldStore.DEMO_SEED
	var kind: String = "[grounds]" if test else ("[a_castle_town]" if demo else WorldKinds.name_of(game.world_options))
	var called: String = "[test_world]" if test else ("[demo_world]" if demo else Lang.f("[seed]", [game.world_seed]))
	b.text = Lang.f("%s\n%s · %s", [b.text, called, kind])
	b.custom_minimum_size.y = PLAY_H
	var day := -1
	var sky: Variant = game.save.meta_of("sky")
	if game.clock.gen != null:
		day = game.clock.day
	elif game.save.has_save and sky is Dictionary and sky.has("day"):
		day = int(sky.day)
	var own := _own_server()
	var there: bool = own != null and own.plays(game.save.world_dir())
	if day < 0 and not there:
		return
	var l := UiStyle.label("[on_the_server]" if there else Lang.f("[day_n4]", [day]), UiStyle.DARK_INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.offset_left = -120 if there else -80
	l.offset_right = -10
	l.offset_top = 9
	b.add_child(l)


## The head of a page opened from the first one: the arrow back to it in the left corner, the page's name in the middle.
func _caption(text: String) -> void:
	var head := Kit.row(0)
	head.custom_minimum_size.x = WIDTH
	var b := Kit.head_button("prev", "[back]", _press.bind("back"))
	b.mouse_entered.connect(func() -> void: _set_focus(_order.find("back")))
	head.add_child(b)
	buttons.back = b
	_actions.back = fill_page.bind("top")
	_order.append("back")
	var l := UiStyle.label(text, UiStyle.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(l)
	var room := Control.new()
	# As much room as the arrow takes: the name in the middle.
	room.custom_minimum_size.x = b.custom_minimum_size.x
	head.add_child(room)
	_box.add_child(head)


## The world of this device cannot be opened: the bundles it was made with that are not
## here (SaveGame.missing), or its save cannot be read (SaveGame.broken), under «Продолжить».
func _missing_bundles() -> void:
	var missing: Array = game.save.missing
	_note(Lang.f("[world_bundles_missing]", [", ".join(missing)]) if not missing.is_empty() \
		else Lang.t("[world_save_unreadable]"), UiStyle.DANGER)


## The browser draws without the graphics card: why the game is slow, and how to turn
## the card on, under the buttons.
func _slow_drawing() -> void:
	_note(Lang.f("[the_browser_draws_without_the]", [GlWatch.renderer()]), UiStyle.ACCENT)


## The browser runs the game's code uncompiled (StartTimes.slow_code): how to fix it,
## under the buttons.
func _slow_code() -> void:
	_note(Lang.f("[the_browser_runs_the_code_uncompiled]", [roundi(StartTimes.scripts_ms() / 1000.0)]), UiStyle.ACCENT)


## «Создать сервер» away from a computer: where it is, under the buttons.
func _host_elsewhere() -> void:
	if note != null:
		return
	_note(Lang.f("[a_server_is_run_on]", [Protocol.game_name()]), UiStyle.MUTED)
	_fit()


## The words `text` under the page's buttons.
func _note(text: String, color: Color) -> void:
	note = UiStyle.label(text, color)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(WIDTH, 0)
	_box.add_child(note)


func _add_button(parent: Node, key: String, text: String, action: Callable, tag := "") -> Button:
	var b := Kit.button(text, Callable(), WIDTH, BUTTON_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_actions[key] = action
	if action.is_valid():
		b.pressed.connect(_press.bind(key))
		b.mouse_entered.connect(func() -> void: _set_focus(_order.find(key)))
		_order.append(key)
	else:
		b.disabled = true
	if tag != "" and UiStyle.text_width(text) + TAG_GAP + UiStyle.text_width(tag) > WIDTH - 2 * 10:
		# No room for both on a line: the tag under the name, as «Продолжить» tells its world.
		b.text = Lang.f("%s\n%s", [text, tag])
		b.custom_minimum_size.y = PLAY_H
	elif tag != "":
		# What the button waits for or does, at its right edge.
		var l := UiStyle.label(tag, Color(UiStyle.MUTED, 0.6))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -10
		l.offset_bottom = -2
		b.add_child(l)
	parent.add_child(b)
	buttons[key] = b
	return b


## The red dot of «Что нового» while a newer build is out that the player has not looked at (Updates.unseen); the
## throbber in its place while one is asked for or loaded (Updates.busy).
func _update_dot() -> void:
	var b: Button = buttons.get("changes")
	if b != null and is_instance_valid(b):
		Kit.dot(b, Updates.unseen())
		Kit.busy(b, Updates.busy())


## The dots of the page's buttons: the newer build's on «Что нового» and the novelty marks' on it, on «Настройки», on
## the way to «Новая игра» and, where a server can be made, on the way to its window, with what it has only while the
## server runs («running/…») then (NewsMarks); «Редакторы» lit itself.
func _paint_news() -> void:
	_update_dot()
	var ways := {"changes": "changes", "settings": "settings", "own": "host/settings|running", "single": "new|worlds", "new": "new", "worlds": "worlds", "multi": "code"}
	if host_here:
		var host := "host/settings|running" if game.link.made_here() != null else "host"
		ways.merge({"multi": host + "|code", "host": host}, true)
	for k: String in ways:
		var b: Button = buttons.get(k)
		if b != null and is_instance_valid(b):
			NewsMarks.paint(b, ways[k], "dot")
	for k: String in ["editors", "code"]:
		if buttons.has(k) and is_instance_valid(buttons[k]):
			NewsMarks.watch(buttons[k], k)


func _exit_tree() -> void:
	NewsMarks.in_world = true


## Button `key` of this page is pressed. In the menu's own scene what needs more than it has waits behind the loading
## screen until the rest of the game is there.
func _press(key: String) -> void:
	if alone and not (key in ON_ITS_OWN or _actions[key] == _host_elsewhere):
		asked = key
		_show_loading(true)
		game.begin_world()
	else:
		_actions[key].call()


## Main has this menu from here on, as it stands (Main.take_over): what waited for it goes on, a world or a button.
func go_over(main) -> void:
	game = main
	hud = main.hud
	alone = false
	# Said by _exit_tree on the way.
	NewsMarks.in_world = false
	if not loading:
		return
	if asked == "":
		play(back_to)
		return
	var action: Callable = _actions[asked]
	asked = ""
	LoadTrace.finish()
	_show_loading(false)
	action.call()


## The loading asked for in the menu's own scene was left: its page is back.
func back_from_loading() -> void:
	asked = ""
	_want_play = false
	_show_loading(false)
	fill_page(page_now)


## Shows the menu over the game and hides the game's interface.
func open() -> void:
	is_open = true
	NewsMarks.in_world = over_game()
	visible = true
	_screen.visible = true
	_want_play = false
	_show_loading(false)
	var test: bool = game.world_seed == WorldStore.TEST_SEED
	_map_seed.text = "[test_world]" if test else Lang.f("[seed]", [game.world_seed])
	if game.world_seed == WorldStore.DEMO_SEED:
		_map_seed.text = "[demo_world]"
	if game.link.join_url != "":
		_map_seed.text = load(JOIN_SCREEN)._short(game.link.join_url)
	game.hud.visible = false
	fill_page("top")
	_fit()
	opened.emit()
	_ask_consent.call_deferred()


func close() -> void:
	if is_open:
		# The browser test waits for this line before it looks at the game's screen.
		Journal.info("ui", "main menu closed")
		LoadTrace.finish()
		StartTimes.mark("play")
	is_open = false
	NewsMarks.in_world = true
	_want_play = false
	_entered = true
	back_to = ""
	_show_loading(false)
	_screen.visible = false
	if setup_screen != null:
		setup_screen.queue_free()
		setup_screen = null
	if _settings != null:
		_settings.visible = false
	game.hud.visible = true
	# What was seen in the menu has no dot on the way to it any more.
	game.hud.paint_news()
	visible = _backdrop.visible
	closed.emit()


## Made over a world entered without it (Main.menu_ready): no landscape, and the way back in is there from the first.
func enter_at_once() -> void:
	_backdrop.visible = false
	settled = true
	_entered = true


## The painted landscape covers the whole window (see _draw_sky): nothing of the world
## shows.
func hides_world() -> bool:
	return _backdrop.visible and not _fading


## «Играть» of «Одиночная игра»: the world of this scene, or, joined to a server, this
## device's world by a restart that loads it at once.
func _play_single() -> void:
	if game.link.join_url != "":
		back_to = "single"
		game.link.leave_server()
		game.restart.call_deferred()
	else:
		play("single")


## Into the world: at once when it is ready, else the loading screen until it is (the
## world loaded first if it was not asked for yet); cancelling goes back to the page
## `from` (see back_to). One with two characters of the player's asks first who goes on.
func play(from := "single") -> void:
	if settled:
		close()
		return
	if game.save.refused() and game.link.join_url == "":
		# Not opened: the page says why.
		fill_page("single")
		return
	var two: Dictionary = game.save.two_characters()
	if not two.is_empty():
		load(CONTINUE_AS).ask(self, two, from)
		return
	back_to = from
	asked = ""
	_want_play = true
	_show_loading(true)
	game.begin_world()


## The loading screen in place of the menu (`on`), or the menu back.
func _show_loading(on: bool) -> void:
	if on and not loading:
		_load_at = Time.get_ticks_msec()
		_part_at.clear()
		_anew = StartTimes.shaders_anew()
		# The menu's own scene loads the rest of the scripts first: for a window asked for there is nothing more.
		var parts: Array = PARTS.slice(1) if not alone else (PARTS if asked == "" else ["rest"])
		_shares = StartTimes.part_shares(parts, _anew)
		_progress = 0.0
		_phase_shown = ""
		_tip_clock = 0.0
		_tip.text = ""
		_tips_left.clear()
		if setup_screen != null:
			setup_screen.queue_free()
			setup_screen = null
		if _settings != null:
			_settings.visible = false
	loading = on
	_loading.visible = on
	_column.visible = not on and setup_screen == null and (_settings == null or not _settings.visible)
	# At once, not with the menu's next frame: a scene that comes up on the loading screen draws before it.
	_title.visible = _column.visible
	_fx.visible = _column.visible
	if on:
		_fit()
		_update_strip(0.0)


## Opens the page the last loading was asked from (see back_to), after a cancel.
func go_back() -> void:
	var page := back_to
	back_to = ""
	match page:
		"single", "multi":
			fill_page(page)
		"worlds":
			fill_page("single")
			open_worlds()


## The menu opened on the new world's setup (from the death screen).
func new_world() -> void:
	open()
	show_world_setup()


func show_world_setup() -> void:
	_show_screen(WORLD_SETUP, [game])
	setup_screen.cancelled.connect(close_setup)
	setup_screen.done.connect(func(fresh: bool) -> void:
		close_setup()
		_go_to(game.settings.value("world_seed"), game.settings.world_options(), "single", fresh))


## Into the world of `seed_value` and `options`: the one this scene was started for at
## once, any other by a restart that loads it (from its save if it has one); cancelling
## goes back to `from`. `fresh`: its save is deleted first and it is made anew, with the
## mods chosen on «Новый мир» (SaveGame.replace_world), even the one being played.
func _go_to(seed_value: int, options: Dictionary, from: String, fresh := false) -> void:
	if not fresh and seed_value == game.world_seed and options == game.world_options and game.link.join_url == "":
		play(from)
	else:
		back_to = from
		if not fresh:
			game.save.switch_world(seed_value, options)
		elif not game.save.replace_world(seed_value, options):
			world_taken()
			return
		game.link.leave_server()
		game.restart.call_deferred()


func open_worlds() -> void:
	_show_screen(WORLD_LIST, [game])
	setup_screen.cancelled.connect(close_setup)
	setup_screen.chosen.connect(func(seed_value: int, options: Dictionary) -> void:
		close_setup()
		_go_to(seed_value, options, "worlds"))
	setup_screen.updated.connect(func(seed_value: int, options: Dictionary) -> void:
		# Its scene updates it before anything of it is laid out (Main._update_world), so it starts anew even when it is
		# the one behind the menu.
		close_setup()
		back_to = "worlds"
		game.save.switch_world(seed_value, options)
		game.link.leave_server()
		game.restart.call_deferred())


## «Присоединиться» over the menu, the address `url` in its field (the last server's
## when ""), `error` saying why joining failed.
func open_join(url: String, error := "") -> void:
	page_now = "multi"
	_show_screen(JOIN_SCREEN, [game, url, error])
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		fill_page("multi"))
	setup_screen.chosen.connect(func(address: String, name: String, password: String) -> void:
		back_to = "multi"
		game.link.join_server(address, name, password))


## «Создать сервер» over the menu: its settings, or the server running (one apart from the game once all is known of it).
func open_host() -> void:
	page_now = "multi"
	var own := _own_server()
	if own != null and own.config == null and not await own.look_all():
		fill_page("multi")
		return
	_show_screen(HOST_SCREEN, [game])
	if own != null:
		own.watched = true
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		fill_page("multi"))
	setup_screen.play.connect(func() -> void:
		close_setup()
		if own != null and game.link.join_url == "":
			game.link.join_apart()
		else:
			play("multi"))


## «Выход», or the window's cross (Main._notification): a server made in the game asks first whether it is to go on without
## it (LeaveServer), on a computer; asked again meanwhile, the game is left as it is.
func ask_to_quit() -> void:
	if game.link.hosted == null or game.link.apart() == null or loading or (setup_screen != null and setup_screen.has_method("quits")):
		quit()
		return
	var from_world := not is_open
	if from_world:
		open()
	page_now = "top"
	_show_screen(LEAVE_SERVER, [game])
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		if from_world:
			close()
		else:
			fill_page("top"))
	setup_screen.left.connect(quit)


## Closes the game, everything of it saved.
func quit() -> void:
	game.save.flush()
	# Quit, not crashed: the next start offers no report.
	LastLog.running(false)
	Journal.end()
	get_tree().quit()


## «Код персонажа» over the menu.
func open_code() -> void:
	page_now = "multi"
	_show_screen(CODE_WINDOW, [game])
	setup_screen.closed.connect(func() -> void:
		close_setup()
		fill_page("multi"))


## Joining the server failed, or the connection to it was lost: the menu opens on
## «Присоединиться» saying why.
func join_failed(why: String) -> void:
	# No loading goes on any more: a page that dies on this screen did not hang on one.
	LoadTrace.finish()
	open()
	fill_page("multi")
	open_join(game.link.join_url, why)


## The world asked for is played by somebody else on this computer (Main._world_taken): the menu is back and says so.
func world_taken() -> void:
	LoadTrace.finish()
	open()
	back_to = ""
	if _own_server() != null and _own_server().plays(game.save.world_dir()):
		# Not joined, as the server is of another version of the game.
		open_host()
		return
	fill_page("single")
	_note("[world_played_already]", UiStyle.DANGER)
	_fit()


## Puts the screen of script `path`, made with `args`, over the menu in place of the
## column and of any screen up before it; the caller connects its signals to setup_screen.
func _show_screen(path: String, args: Array) -> void:
	if setup_screen != null:
		setup_screen.queue_free()
	_column.visible = false
	setup_screen = load(path).new.callv(args)
	_screen.add_child(setup_screen)


func close_setup() -> void:
	if setup_screen != null:
		setup_screen.queue_free()
		setup_screen = null
	_column.visible = not loading
	_paint_news()
	_fit()


## Settings page `which`: over a game stopped under the menu the interface's own window, the menu stepping aside
## (HudMenus.open_settings), so what is changed is seen in the world and on the interface at once.
func open_settings(which := "settings") -> void:
	if over_game():
		game.hud.open_settings(which)
		return
	_column.visible = false
	settings_menu().open(which)


## The menu stands over a game stopped under it: the pause (HudMenus.toggle_menu).
func over_game() -> bool:
	return _entered and settled and get_tree().paused


## The menu over a stopped game gives its place to a window of the interface (`away`), or takes it back.
func step_aside(away: bool) -> void:
	is_open = not away
	_screen.visible = not away
	visible = not away or _backdrop.visible
	game.hud.visible = away
	if not away:
		fill_page("top")
		_fit()


## «Что нового» over the menu; the cross closes it.
func _open_changes() -> void:
	_column.visible = false
	settings_menu().open("changes", "")


## The report of the last run, which crashed (LastLog), over the menu; sent, its button is gone.
func open_report() -> void:
	_show_screen(REPORT_WINDOW, [load(RUN_REPORT).new(game)])
	setup_screen.told.connect(func() -> void:
		LastLog.crashed = false
		fill_page("top"))
	setup_screen.closed.connect(close_setup)


## Over the menu standing by itself: a consent given to an older version of the policy is asked for anew, once
## (Settings.asks_again).
func _ask_consent() -> void:
	var which: String = game.settings.asks_again
	if which == "" or not is_open or not _column.visible:
		return
	_show_screen(CONSENT_WINDOW, [which, true])
	setup_screen.answered.connect(func(yes: bool) -> void:
		game.settings.set_consent(which, yes)
		close_setup())


## The last benchmark's report over the menu, when it was started from it (Benchmark, back
## from its world).
func open_benchmark() -> void:
	_column.visible = false
	settings_menu().show_benchmark()


## Editor `name` of the page «Редакторы» over the menu (no world: what it changes or makes is seen in the
## next one); the page comes back when it closes.
func open_editor(name: String) -> Control:
	var e: Array = EDITORS.filter(func(x: Array) -> bool: return x[0] == name)[0]
	_column.visible = false
	var editor: Control = load(e[2]).new.callv([game] + e[3])
	editor.closed.connect(func() -> void:
		_column.visible = not loading
		_fit())
	_screen.add_child(editor)
	return editor


## The settings over the menu, made the first time they are asked for.
func settings_menu() -> Control:
	if _settings == null:
		_settings = load(SETTINGS_MENU).new(game)
		_settings.closed.connect(func() -> void:
			_column.visible = not loading
			_paint_news()
			_fit())
		_screen.add_child(_settings)
	return _settings


## Lays the menu out again when the column takes another width after _fit: its list counts the room of
## its bar a frame after a page is filled (Kit.scroll).
func _refit() -> void:
	if _fit_wide > 0.0 and _column.get_combined_minimum_size().x != _fit_wide:
		_fit()


## The menu's column in the middle of the screen, a little below the centre on a tall
## one; the loading card in the middle, its map as large as fits (none on a very short
## screen).
func _fit() -> void:
	_screen.size = size
	_backdrop.size = size
	_backdrop.queue_redraw()
	# The logo at a fixed height of the screen; the column in the middle of the room under
	# it, its top no higher than the name's bottom, so pages of any height leave the name
	# where it is. A page too tall for that (a landscape screen, a large interface) puts
	# the name beside the column where the width allows, or at the very top; what still
	# does not fit scrolls in the panel.
	_title.reset_size()
	_fx.size = size
	# No scrolling (and no bar) unless the page needs it: the scroll as tall as the buttons.
	UiStyle.bar_room(_room, false)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.y = 0.0
	var box_h := _box.get_combined_minimum_size().y
	_column.reset_size()
	# The logo and the column drawn smaller where the screen is narrower than they are (a large
	# interface on a phone held upright).
	_title.scale = Vector2.ONE * minf(1.0, (size.x - 2 * EDGE) / maxf(_title.size.x, 1.0))
	_column.scale = Vector2.ONE * Kit.shrink(_column.size.x, size.x - 2 * EDGE, Kit.up_of(_screen))
	var c := _column.size * _column.scale
	# The logo twice as large where there is room for it over the column (a computer's screen).
	if _title.size.x * 2.0 <= size.x - 2 * EDGE and size.y * TITLE_AT + _title.size.y * 2.0 + GAP + c.y <= size.y - MARGIN:
		_title.scale = Vector2.ONE * 2.0
	var t := _title.size * _title.scale
	var least := _title_least_top()
	var top := maxf(least, size.y * TITLE_AT) + t.y + GAP
	# The most the column may take in height; less than it needs: the buttons scroll.
	var high := c.y
	var beside := false
	if top + c.y <= size.y - MARGIN:
		_title_at = Vector2((size.x - t.x) * 0.5, top - t.y - GAP)
		_column.position = Vector2((size.x - c.x) * 0.5, top + (size.y - MARGIN - top - c.y) * 0.45)
	elif t.x + GAP * 2 + c.x + 16 + 2 * MARGIN <= size.x:
		# Side by side, the pair in the middle of the screen (room for a scroll bar).
		high = minf(c.y, size.y - 2 * MARGIN)
		var left := (size.x - t.x - GAP * 2 - c.x) * 0.5
		_title_at = Vector2(left, (size.y - t.y) * 0.5)
		_column.position = Vector2(left + t.x + GAP * 2, (size.y - high) * 0.5)
		beside = true
	else:
		_title_at = Vector2((size.x - t.x) * 0.5, least)
		top = least + t.y + GAP
		_column.position = Vector2((size.x - c.x) * 0.5, top)
		high = minf(c.y, size.y - MARGIN - top)
	if high < c.y:
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_scroll.custom_minimum_size.y = maxf(box_h - (c.y - high) / _column.scale.y, 40.0)
		UiStyle.bar_room(_room, true, _scroll)
		_column.reset_size()
		if not beside:
			_column.position.x = (size.x - _column.size.x * _column.scale.x) * 0.5
	_title_at = _title_at.floor()
	_title.position = _title_at
	_column.position = _column.position.floor()
	_fit_wide = _column.get_combined_minimum_size().x
	if loading:
		# No world behind it, no map (a window asked for in the menu's own scene).
		for side: int in MAP_SIZES if asked == "" else [0]:
			_set_map_side(side)
			_loading.reset_size()
			if _loading.get_combined_minimum_size().y <= size.y - 2 * MARGIN:
				break
		_loading.reset_size()
		_loading.position = ((size - _loading.size) * 0.5).floor()
	if _settings != null:
		_settings.fit()
	_screen.queue_redraw()


func _set_focus(i: int) -> void:
	if i < 0:
		return
	_focus = posmod(i, _order.size())
	# The keyboard's button in sight when the page scrolls.
	if _scroll != null and buttons.has(_order[_focus]):
		_scroll.ensure_control_visible(buttons[_order[_focus]])
	_screen.queue_redraw()


## A small accent arrow left of the button the keyboard is on (not with touch).
func _draw_focus() -> void:
	if game.controls.touch or not _column.visible:
		return
	var b: Button = buttons[_order[_focus]]
	var at: Vector2 = _screen.get_global_transform().affine_inverse() * b.global_position
	var y := floorf(at.y + b.size.y * 0.5)
	var x := at.x - 10
	for i in 4:
		_screen.draw_rect(Rect2(x + i, y - 3 + i, 1, 7 - 2 * i), UiStyle.ACCENT)
