extends "res://src/client/ui/menu/menu_loading.gd"
## The main menu, part three (main_menu.gd): the pages of its panel and their buttons
## (the first page, «Мультиплеер», «Редакторы»), the screens opened over it (the characters, the worlds,
## joining and hosting, the editors, the settings, «Что нового»), going on where the player was last, playing the
## world asked for, and the panel laid out on the screen with the keyboard's focus.

const WorldStore := preload("res://src/shared/world/world_store.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
## A newer build: the dot on «Что нового», the throbber while it is asked for (_update_dot).
const Updates := preload("res://src/client/net/updates.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const ServersFile := preload("res://src/client/net/servers_file.gd")
## The menu's own screens are compiled when first opened, not at the game's start
## (StartTimes: compiling every script was most of the start).
const LAST_SERVER := "res://src/client/ui/menu/last_server.gd"
const OWN_CHARACTERS := "res://src/client/ui/character/own_characters.gd"
const CHARACTERS := "res://src/client/ui/character/characters_window.gd"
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
const ON_ITS_OWN := ["multi", "editors", "back", "play", "quit", "report"]
## The logo's top as a share of the screen's height, and UI px between it and the column.
const TITLE_AT := 0.1
const GAP := 14
## The least room between a button's name and its tag on one line.
const TAG_GAP := 8
## Msec the buttons take no press after the page moved them by itself: a finger on its way meant another one.
const STEADY_MS := 350
signal opened
signal closed

## Where the cancel button on the loading screen goes, kept over the restart it makes (and over
## the restart that loads another world): "worlds" (the window «Мир», at the world of folder `back_world` when one is said),
## "multi" (the page «Мультиплеер»), "host" (the worlds a server is made of), "join" («Присоединиться», the address `back_world`),
## "" (the first page).
static var back_to := ""
static var back_world := ""
## This menu is in its own scene (start.gd), the rest of the game not there yet: what needs it waits for Main (go_over).
var alone := false
## The button of this page that waits so, "" for none, or for the world itself.
var asked := ""
## What each button does, by name.
var _actions := {}
## True while the menu or the loading screen takes the screen (the landscape may still
## be fading after that).
var is_open := false
## Where «Продолжить» leads: {"url", "title"} a server, {"seed", "options", "day"} a world of this device, {} nowhere; the server
## the player was on last (LastServer), null for none, and until when no button takes a press (STEADY_MS).
var _going := {}
var _server = null
var _steady_at := 0
## The panel's buttons and the page they are of: "top", "multi" or "editors".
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
## The screen open over the menu: WorldList, CharactersWindow, JoinScreen or HostScreen.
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
				if not resume:
					_add_go_on()
				_add_button(_box, "single", "[single_player]", open_worlds)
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
			elif buttons.has("play") and not buttons.play.disabled:
				lit = "play"
			if GlWatch.software():
				_slow_drawing()
			elif StartTimes.slow_code():
				_slow_code()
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


## «Продолжить»: where the character who plays was last (ServersFile.last), said under the word with their name: the server, while
## it is asked and when it answers, else the world of this device. No button with neither.
func _add_go_on() -> void:
	var last := ServersFile.last()
	if last.get("url", "") == "":
		_server = null
	elif _server == null or _server.url != last.url:
		_server = load(LAST_SERVER).new(last.url, last.title)
	_going = _last_world(last)
	var silent := false
	if _server != null:
		_server.ask()
		_server.news = false
		silent = _server.silent()
		if not silent or _going.is_empty():
			_going = {"url": _server.url, "title": _server.title}
	if _going.is_empty():
		return
	var refused: bool = _is_here(_going) and game.save.refused()
	var b := _add_button(_box, "play", "[continue]", Callable() if refused else _go_on)
	var parts := PackedStringArray()
	if ServersFile.player_name() != "":
		parts.append(ServersFile.player_name())
	if _going.has("url"):
		parts.append(_server.words())
	else:
		var test: bool = _going.seed == WorldStore.TEST_SEED
		parts.append(Lang.t("[test_world]" if test else "[demo_world]") if _going.seed < 0 else Lang.f("[seed]", [_going.seed]))
		var own := _own_server()
		if own != null and _is_here(_going) and own.plays(game.save.world_dir()):
			# It is played there then (Main._world_taken).
			parts.append(Lang.t("[on_the_server]"))
		elif _going.day > 0:
			parts.append(Lang.f("[day_n4]", [_going.day]))
	_two_lines("play", " · ".join(parts))
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if refused:
		_missing_bundles()
	elif silent and _server.title != "":
		_note(Lang.f("[s_does_not_answer]", [_server.title]), UiStyle.MUTED)


## The world of this device the character was in last ({} for none), `last` as ServersFile says it: the one this scene is of, or
## another they were in. What a game of before did not say is the one this scene is of.
func _last_world(last: Dictionary) -> Dictionary:
	var here: String = game.save.world_dir()
	if last.get("world", here.get_file()) == here.get_file() and here != "":
		if not game.save.has_save and not game.save.refused():
			return {}
		var sky: Variant = game.save.meta_of("sky")
		var day := int(sky.day) if sky is Dictionary and sky.has("day") else 0
		return {"seed": game.world_seed, "options": game.world_options, "day": game.clock.day if game.clock.gen != null else day}
	for w: Dictionary in WorldStore.list_worlds():
		if w.dir.get_file() == last.get("world", ""):
			return {"seed": w.seed, "options": w.settings, "day": w.day}
	return {}


## Whether `to` is the world this scene was started for, the player in no other's.
func _is_here(to: Dictionary) -> bool:
	return to.has("seed") and to.seed == game.world_seed and to.options == game.world_options and game.link.join_url == ""


func _go_on() -> void:
	var own := _own_server()
	if not _going.has("url"):
		_go_to(_going.seed, _going.options, "")
	elif own != null and own.url() == _going.url:
		_into_own()
	elif _server.locked():
		open_join(_going.url)
	else:
		back_to = ""
		game.link.join_server(_going.url, ServersFile.player_name(), "")


## What came of the question to the last server: «Продолжить» is told anew, but never under a finger.
func _hear_server() -> void:
	if _server == null:
		return
	_server.poll()
	if _server.news and page_now == "top" and buttons.has("play") and _column.visible and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var at: String = _order[_focus]
		fill_page("top")
		_set_focus(maxi(_order.find(at), 0))
		_steady_at = Time.get_ticks_msec() + STEADY_MS


## Whether there is a character to play as; else one is made first (CharactersWindow), then `then` is done.
func _has_character(then: Callable) -> bool:
	if load(OWN_CHARACTERS).any():
		load(OWN_CHARACTERS).give_name()
		return true
	_show_screen(CHARACTERS, [game])
	setup_screen.closed.connect(func(_again: bool) -> void:
		close_setup()
		if load(OWN_CHARACTERS).any():
			then.call())
	return false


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
## the way to the worlds and, where a server can be made, on the way to its window, with what it has only while the
## server runs («running/…») then (NewsMarks); «Редакторы» lit itself.
func _paint_news() -> void:
	_update_dot()
	var ways := {"changes": "changes", "settings": "settings", "own": "host/settings|running", "single": "new|worlds"}
	if host_here:
		var host := "host/settings|running" if game.link.made_here() != null else "host"
		ways.merge({"multi": host, "host": host})
	for k: String in ways:
		var b: Button = buttons.get(k)
		if b != null and is_instance_valid(b):
			NewsMarks.paint(b, ways[k], "dot")
	if buttons.has("editors") and is_instance_valid(buttons.editors):
		NewsMarks.watch(buttons.editors, "editors")


func _exit_tree() -> void:
	NewsMarks.in_world = true
	if _server != null:
		_server.close()


## Button `key` of this page is pressed. In the menu's own scene what needs more than it has waits behind the loading
## screen until the rest of the game is there.
func _press(key: String) -> void:
	if Time.get_ticks_msec() < _steady_at:
		return
	if alone and not (key in ON_ITS_OWN and (key != "play" or _is_here(_going)) or _actions[key] == _host_elsewhere):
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


## Into the world: at once when it is ready, else the loading screen until it is (the
## world loaded first if it was not asked for yet); cancelling goes back to the page
## `from` (see back_to). One with two characters of the player's asks first who goes on.
func play(from := "") -> void:
	if settled:
		close()
		return
	if game.save.refused() and game.link.join_url == "":
		# Not opened: the page says why.
		fill_page("top")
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
		"multi":
			fill_page(page)
		"worlds":
			open_worlds()
		"host":
			open_worlds(-1, true)
		"join":
			open_join(back_world)


## The menu opened on the worlds, at the new one (from the death screen).
func new_world() -> void:
	open()
	open_worlds(1)


## Into the world of `seed_value` and `options`: the one this scene was started for at
## once, any other by a restart that loads it (from its save if it has one); cancelling
## goes back to `from`. `fresh`: its save is deleted first and it is made anew, with the
## mods chosen on «Новый» (SaveGame.replace_world), even the one being played; so is one whose character begins with what is
## `learned` (OwnPlayer.learned).
func _go_to(seed_value: int, options: Dictionary, from: String, fresh := false, learned := {}) -> void:
	fresh = fresh or not learned.is_empty()
	if not fresh and seed_value == game.world_seed and options == game.world_options and game.link.join_url == "":
		play(from)
	else:
		back_to = from
		if not fresh:
			game.save.switch_world(seed_value, options)
		elif not game.save.replace_world(seed_value, options, learned):
			world_taken()
			return
		game.link.leave_server()
		game.restart.call_deferred()


## «Мир» (WorldList), on its tab `tab` when one is said, for a server to be made with `server`: its own window follows then.
## A device without a character gets one first (CharactersWindow).
func open_worlds(tab := -1, server := false) -> void:
	page_now = "multi" if server else page_now
	if not _has_character(open_worlds.bind(tab, server)):
		return
	_show_screen(WORLD_LIST, [game, server])
	if tab >= 0:
		setup_screen.show_tab(tab)
	setup_screen.made.connect(func(fresh: bool, learned: Dictionary) -> void:
		close_setup()
		_go_to(game.settings.value("world_seed"), game.settings.world_options(), "worlds", fresh, learned))
	setup_screen.hosted.connect(open_host)
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		if server:
			fill_page("multi"))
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
## when ""), `error` saying why joining failed. A device without a character gets one first, as for the worlds.
func open_join(url: String, error := "") -> void:
	page_now = "multi"
	if not _has_character(open_join.bind(url, error)):
		return
	_show_screen(JOIN_SCREEN, [game, url, error])
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		fill_page("multi"))
	setup_screen.chosen.connect(func(address: String, name: String, password: String) -> void:
		back_to = "multi"
		game.link.join_server(address, name, password))


## «Создать сервер» over the menu: the server running (one apart from the game once all is known of it), or the settings of one
## to be made of world `of` (a row of WorldStore.list_worlds; of one not made yet HostScreen says what else), or with none of
## them the worlds first.
func open_host(of := {}) -> void:
	page_now = "multi"
	var own := _own_server()
	if own != null and own.config == null and not await own.look_all():
		fill_page("multi")
		return
	var made: bool = game.link.made_here() != null
	if not made and of.is_empty():
		open_worlds(-1, true)
		return
	_show_screen(HOST_SCREEN, [game, of])
	if own != null:
		own.watched = true
	setup_screen.cancelled.connect(func() -> void:
		close_setup()
		fill_page("multi")
		if not made:
			# Back to the worlds, at the same one or the one being made.
			back_world = of.dir
			open_worlds(1 if of.get("new", false) else -1, true))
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
	fill_page("top")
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
