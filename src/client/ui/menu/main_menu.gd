extends "res://src/client/ui/menu/menu_pages.gd"
## The main menu (plan/design/ui.md, section 2; plan/architecture/server.md, «Меню и
## экраны»): the first screen, over a painted landscape coloured for the time of day of
## the device's clock (stars only at night). No world is made behind it: the world is
## loaded only once the player picks one. Its first page: «Продолжить» (over a
## running world it closes the menu, back into it; else where the character who plays was last: the server, if it answers, or
## the world of this device, said under the word with their name; decision 454), «Одиночная игра»,
## «Мультиплеер», «Редакторы», «Что нового», «Настройки», «Выход»; «Мультиплеер» and «Редакторы» open pages of their
## own in the same panel, with the arrow «Назад» in its left corner.
## «Одиночная игра» opens the window «Мир» (WorldList): the saved worlds and the new one; on a device without a character
## «Персонаж» comes before it (CharactersWindow). A world other than
## the one the scene was started for is loaded by a restart of the scene (Main.restart),
## which comes up on the loading screen at once. Joined to a server, it leaves
## it for a world of this device.
## «Мультиплеер»: «Присоединиться» opens JoinScreen (a link with `?server=` opens it
## at the start, its address filled in; a failed joining opens it again with why),
## «Создать сервер» opens HostScreen on a computer (on a phone or in the browser a tap
## says it is for a computer); joined, «Вернуться на сервер» and «Отключиться» come
## first. While a server made here runs, its button is «Сервер работает», and what
## would load other bundles under it (single player, joining another server,
## disconnecting) waits until it is stopped.
## «Редакторы»: every editor of the game that needs no world (`EDITORS`, src/client/ui/editor/), each a window
## over the menu, compiled when first opened: the game's records and mods (ContentEditor), the things' models
## (ModelDesk), music (MusicDesk), paintings, rugs and banners, books (WorksWindow), the character (LooksWindow).
## What the player makes in the last ones is kept on the device (Works) and taken from there into a world.
## «Что нового» opens the list of the recent changes of the build (SettingsMenu's
## "changes" page, the cross back to the menu). «Настройки» opens the settings page. "Выход" is disabled in the browser.
## The loading screen takes the place of the menu while the world loads: the map around
## the start painted in as its chunks are made, the seed over it, a tip under it, and at
## the bottom how far the loading has gone, in two lines (what is being done, the seconds
## and the per cent), with the cancel button (a cross), which starts the scene again on the page the
## loading was asked from (see `back_to`). The progress goes evenly: each part of the
## loading (start_world's steps, the chunks, the shaders built ahead, the first frames)
## takes the share of the strip it took of the time the last load (StartTimes.part_shares).
## Once the world's first frames are calm the painted landscape fades out and the game
## shows. Reopened over a world (it is the pause of the game too, HudMenus.toggle_menu, and the way out of the death
## screen) the menu has no landscape and «Продолжить» goes straight back in. The game's interface is hidden
## while the menu is open; the menu takes the scale and the safe rect the interface was
## fitted to. In the developer mode (the easter egg: Settings.testing_unlocked) the build's
## number is written small under the logo, by its right edge. `game` is the Main node.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
## Seconds the painted landscape takes to fade once the world's first frames are calm.
const FADE := 1.2
## The logo with the game's name (tools/art/logo/make_logo.py).
const LOGO := "res://assets/ui/logo.png"
## The sparrow on the logo's board is the creature marked `menu` in the content (the animals mod's
## picture, facing right): sitting and hopping its wings are folded, flying in it beats them.
const MenuGlint := preload("res://src/client/ui/menu/menu_glint.gd")


## The glint and its bloom over the logo's letters (menu_glint.gd).
var _glint: MenuGlint
## The build's version under the logo, shown in the developer mode (see _ready).
var _version: Label


## The build's number, "0.3.513" (tools/build_info.py), "dev" in the editor.
static func version_text() -> String:
	return str(Protocol.build_info().get("version", "dev"))


func _init(g) -> void:
	super(g.hud)
	game = g


func _ready() -> void:
	super()
	if game.link.apart() != null:
		game.link.apart().changed.connect(_on_own_server_changed)
	_backdrop = Control.new()
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_sky)
	add_child(_backdrop)
	_motion = Control.new()
	_motion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motion.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_motion.draw.connect(_draw_motion)
	_backdrop.add_child(_motion)
	_screen = Control.new()
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.draw.connect(_draw_focus)
	add_child(_screen)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 6)
	_column.minimum_size_changed.connect(_refit)
	_screen.add_child(_column)
	var title := TextureRect.new()
	title.texture = load(LOGO)
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glint = MenuGlint.new(title)
	title.material = _glint.logo_material
	title.add_child(_glint)
	# Fixed at the top of the screen, not in the column: the pages differ in height.
	_screen.add_child(title)
	_title = title
	# The build's version under the logo, once the easter egg has opened the playtest
	# switches (Settings.testing_unlocked): which build a screenshot or a report is of.
	_version = UiStyle.label(version_text(), UiStyle.MUTED)
	_version.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	_version.add_theme_constant_override("outline_size", 4)
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version.visible = false
	title.add_child(_version)
	_sparrow = Control.new()
	_sparrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparrow.draw.connect(_draw_sparrow)
	_take_sparrow(AiRules.menu_species())
	title.add_child(_sparrow)
	_sparrow_hit = Control.new()
	_sparrow_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_sparrow_hit.gui_input.connect(_on_sparrow_input)
	title.add_child(_sparrow_hit)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(panel)
	# The buttons scroll when a page is taller than the screen (_fit: a landscape phone
	# with a large interface).
	_box = Kit.words_edge(Kit.column(6))
	_room = MarginContainer.new()
	_room.add_child(_box)
	_scroll = Kit.scroll(_room, false)
	panel.add_child(_scroll)
	fill_page("top")
	# Asks for a newer build a while after the menu shows: a throbber till the answer, then the dot if there is one.
	var updates := Updates.new()
	add_child(updates)
	updates.answered.connect(_update_dot)
	_update_dot()

	_build_loading()
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_screen.add_child(_fx)
	resized.connect(_fit)
	visible = false
	_screen.visible = false


func _process(delta: float) -> void:
	_settle()
	super(delta)
	if _backdrop.visible:
		_time += minf(delta, MOTION_STEP)
		_update_sky()
		_motion.queue_redraw()
	if settled and _backdrop.visible and not _fading and (not is_open or _want_play):
		_fading = true
		var tw := _backdrop.create_tween()
		tw.tween_property(_backdrop, "modulate:a", 0.0, FADE)
		tw.tween_callback(func() -> void:
			_backdrop.visible = false
			visible = is_open)
	if not is_open:
		return
	_hear_server()
	_update_loading(delta)
	_title.visible = _column.visible
	_version.visible = game.settings.testing_unlocked
	if _version.visible:
		# As large as the rest of the interface, whatever the logo's size.
		_version.scale = Vector2.ONE / _title.scale
		_version.position = Vector2(LogoPlaces.BOARD.end.x - _version.size.x * _version.scale.x, LogoPlaces.BOARD.end.y + 4.0)
	_fx.visible = _column.visible
	if _column.visible:
		_move_sparrow(delta)
		_update_fx(delta)
		_glint.advance(delta)
	if settled and _want_play:
		_keep_part_times()
		close()
		return
	if _announce > 0:
		_announce -= 1
		# The first page is told of below, and anew once the developer mode changed it.
		if _announce == 0 and (page_now != "top" or buttons.has("test")) and _column.is_visible_in_tree():
			var rects := []
			for k: String in _order:
				rects.append("%s %s" % [k, buttons[k].get_global_rect()])
			Journal.info("ui", "menu page %s: %s" % [page_now, ", ".join(rects)])
	if not _shown and _column.is_visible_in_tree():
		# Laid out by now; the browser test taps the buttons from this line.
		_shown = true
		# The menu shown only after a world (a scene started again straight into one, the
		# menu opened from the game) is not a step of the loading.
		if not game.world_started:
			StartTimes.mark("menu")
			StartTimes.keep()
		# Up on another page (a cancelled loading goes back to the page it was asked from),
		# the page's own line names its buttons.
		if page_now == "top":
			Journal.info("ui", "main menu shown: single %s, multi %s, sparrow %s%s%s" % [buttons.single.get_global_rect(),
				buttons.multi.get_global_rect(), _sparrow_hit.get_global_rect(),
				", play %s" % buttons.play.get_global_rect() if buttons.has("play") else "",
				", report %s" % buttons.report.get_global_rect() if buttons.has("report") else ""])
	_screen.queue_redraw()


## Up and down pick a button, Enter presses it, Escape goes back a page, from the first
## one back into the world; on the loading screen Escape cancels it. Every key stops
## here while the menu is open, so the game behind it gets none; over a stopped game the
## statistics' key alone goes on to it.
func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not (event is InputEventKey) or over_game() and game.hud.stats_key(event):
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	if loading:
		if event.physical_keycode == KEY_ESCAPE:
			cancel_loading()
		return
	if not _column.visible:
		return
	match event.physical_keycode:
		KEY_UP, KEY_W:
			_set_focus(_focus - 1)
		KEY_DOWN, KEY_S:
			_set_focus(_focus + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			buttons[_order[_focus]].pressed.emit()
		KEY_ESCAPE:
			if page_now != "top":
				fill_page("top")
			elif _entered:
				play()
