extends "res://tools/shot/shot_build.gd"
## The world setup, the main menu, the map and the HUD in a shot.
## A part of tools/shot.gd (its chain of parts is told there).


## The world setup, the main menu, the map, the revive and the HUD.
func _open_setup_and_menus(shot: Dictionary) -> void:
	setup = null
	mods_off = main.settings.values.world_mods_off
	if shot.get("setup", false):
		# The bundles switched off for new worlds, for this shot only (not saved).
		main.settings.values.world_mods_off = shot.get("mods_off", mods_off)
		# The biome the new world starts in (`start`, its id), and the biomes the player has been in (`known`, their ids;
		# every one there is without it).
		main.settings.values.world_start = Biomes.number_of(shot.start) if shot.has("start") else 0
		_know_biomes(shot.get("known", Array(Biomes.IDS)))
		# The tab «Новый» of «Персонаж», or of «Мир»; a page of that one other than the first ("mods").
		var who: bool = shot.setup is String and shot.setup == "character"
		setup = load("res://src/client/ui/character/characters_window.gd" if who else "res://src/client/ui/menu/world_list.gd").new(main)
		main.hud.add_child(setup)
		setup.show_tab(1)
		if shot.has("looks"):
			# Looks picked on «Персонаж» (not kept on the device).
			setup.page.looks = Looks.clean(shot.looks)
			setup.page._show_looks()
		if not who and shot.setup is String:
			setup.page._show_page(shot.setup)
		# The map of the setup screen is drawn a few rows a frame.
		for i in 120:
			await process_frame
		# The map moved by its arrows ([x, y] each, x east, y south), each move drawn.
		for m: Array in shot.get("map_moves", []):
			setup.page._move_map(Vector2i(m[0], m[1]))
			for i in 90:
				await process_frame
	if shot.has("main_menu"):
		# The painted landscape at the hour asked (the device's clock otherwise).
		main.MainMenu.hour_override = shot.get("menu_hour", -1.0)
		# The New Year hat on the name's last letter whatever the date (`menu_hat`).
		main.MainMenu.MenuGlint.hat_override = 1 if shot.get("menu_hat", false) else -1
		# A larger interface, as a landscape phone's (the menu must still fit).
		if shot.has("ui_size"):
			main.settings.set_value("ui_size", shot.ui_size)
			await process_frame
		if shot.get("updates", false):
			_fake_updates(shot.get("asks", false))
		main._build_menu()
		# The landscape only for "sky" and "loading": the world is built already, so it
		# would fade (the menu holds it while it is open and no world was asked for).
		var painted: bool = shot.main_menu in ["sky", "loading"] or shot.get("painted", false)
		main.menu._backdrop.visible = painted
		main.menu._fading = not painted
		main.menu.settled = not painted
		await process_frame
		if shot.main_menu == "loading":
			# The loading screen held at a part of the shaders built ahead.
			main.menu.shown_progress = shot.get("progress", 0.62)
			main.menu._show_loading(true)
			main.menu._update_strip(0.0)
			# A caption with numbers is [template, value...] (Lang.line).
			var caption: Variant = shot.get("caption", main.menu.WARM_CAPTION)
			main.menu._phase_shown = Lang.line(caption[0], caption.slice(1)) if caption is Array else caption
			main.menu._update_strip(0.0)
			if shot.get("anew", false):
				# The line for a start that builds the shaders anew, in place of the tips.
				main.menu._say_anew()
				main.menu._tip_clock = INF
			for i in 3:
				await process_frame
		if shot.main_menu == "setup":
			main.menu.open_worlds(1)
			for i in 120:
				await process_frame
		if shot.main_menu == "changes":
			# The tab of «Что нового» (`changes_tab`): «Итоги недели» as it opens, or "all".
			main.menu.settings_menu().sections["changes"] = shot.get("changes_tab", "week")
			# `week_groups`: the newest week only in the newer build, the build merged on the Sunday
			# before and run first after 5 December: a week coming, two new, the earlier ones.
			if shot.get("week_groups", false):
				var Protocol := load("res://src/shared/net/protocol.gd")
				var Updates := load("res://src/client/net/updates.gd")
				var weeks: Array = _news_weeks()
				Protocol._build_info.weeks = weeks.slice(1)
				Protocol._build_info.merged = "2026-12-13T21:00:00Z"
				Updates.latest.weeks = weeks.slice(0, 1)
				Updates.latest.merged = "2026-12-20T21:00:00Z"
				Updates.before = "2026-12-05T12:00:00Z"
			main.menu._open_changes()
			# An older week of «Итоги недели» (`week_at`), as its left arrow turns to.
			if shot.has("week_at"):
				main.menu.settings_menu()._turn_week(int(shot.week_at))
			await process_frame
		if shot.main_menu in ["go_on", "characters"]:
			# «Продолжить» of who played last, and «Персонаж» with two of them.
			_fake_lives()
			main.menu.fill_page("top")
			if shot.main_menu == "characters":
				main.menu.open_worlds()
				main.menu.setup_screen.change()
			for i in 60:
				await process_frame
		if shot.main_menu == "worlds":
			_fake_lives()
			if shot.get("no_worlds", false):
				main.WorldStore.erase_dir(main.WorldStore.root)
			# In the developer mode the test and the demo world show too (WorldList.test_worlds, demo_worlds).
			main.settings.testing_unlocked = shot.get("dev", false)
			main.menu.open_worlds()
			await process_frame
			# A world picked by its row (`world_pick`, from the end when negative); its figure
			# and map are drawn over frames.
			var list = main.menu.setup_screen
			if shot.has("world_pick") and list != null:
				var at := posmod(int(shot.world_pick), list.worlds.size())
				# Picked again it would be played.
				if at != list.picked:
					list._pick(at)
			# The rest of the world picked is read a moment later.
			await create_timer(0.6).timeout
			for i in 150:
				await process_frame
			if shot.get("update", false):
				# «Обновить мир» of the world picked.
				list.update()
				for i in 10:
					await process_frame
			if shot.get("hand", false):
				# «Передать мир» of the world picked.
				list._hand_over(list.worlds[list.picked])
				for i in 10:
					await process_frame
		if shot.main_menu == "report":
			main.menu.open_report()
			for i in 3:
				await process_frame
		if shot.get("dev", false):
			main.settings.testing_unlocked = true
			for i in 3:
				await process_frame
		if shot.main_menu == "dev":
			# The developer mode gives the consents (Settings.set_testing): «Другое» has «Отладка».
			main.settings.analytics = true
			main.settings.improve = true
			main.menu.open_settings()
			main.menu.settings_menu().show_section("other")
			for i in 3:
				await process_frame
		if shot.main_menu == "editors":
			await _open_editors(shot)
		if shot.get("egg", false):
			# The easter egg caught a moment after the sparrow blew up.
			main.menu._explode()
			# Stepped by hand at 20 steps a second: software frames are too slow for it.
			main.menu.set_process(false)
			for i in int(shot.get("egg_ms", 1300) / 50):
				main.menu._update_fx(0.05)
			main.menu._sparrow.queue_redraw()
			await process_frame
		if shot.main_menu == "resume":
			main.menu._entered = true
			main.menu.fill_page("top")
			await process_frame
		if shot.main_menu == "multi":
			# A phone's menu on a touch screen: «Создать сервер» is not there.
			main.menu.host_here = not shot.get("touch", false)
			main.menu.fill_page("multi")
			if shot.get("press_host", false):
				main.menu.buttons.host.pressed.emit()
			await process_frame
		if shot.main_menu == "continue":
			# «Кем продолжать?» about the world played now, two characters of it made up.
			_fake_own(true)
			main.menu.fill_page("top")
			var two: Dictionary = OwnPlayer.look(main.WorldStore.world_dir(main.world_seed, main.world_options), main.link.own_keys())
			two.now = 24.4
			load(main.menu.CONTINUE_AS).ask(main.menu, two, "")
			for i in 60:
				await process_frame
		if shot.main_menu in ["host", "host-running"]:
			if shot.has("own"):
				# The world played now with a character of the host's: "one", or "two" to choose from.
				_fake_own(shot.own == "two")
			if shot.main_menu == "host-running":
				# A server for real, on a port of its own, stopped after the shot.
				main.link.hosted = main.LocalHost.host({"title": "Дача", "port": 7799, "max_players": 8,
					"password": "", "world": "", "seed_value": main.world_seed, "settings": main.world_options}, root)
				for i in 3:
					await process_frame
				_people_of_host(shot)
			main.menu.fill_page("multi")
			main.menu.open_host()
			if shot.has("host_tab"):
				main.menu.setup_screen.show_tab(shot.host_tab)
			if shot.get("open_part", false):
				# The rest of its settings, under «Дополнительные настройки» (with `main_options`).
				main.menu.setup_screen._turn_part(true)
				main.menu.setup_screen._part.finish()
			if shot.has("host_backups"):
				# Copies of its world made up: [hours ago, why, day, bytes] each; "open" shows their page, a tap on the second's button.
				var copies = main.link.hosted.saves.backups
				copies.every = 24.0
				copies.list.clear()
				var now := int(Time.get_unix_time_from_system())
				for c: Array in shot.host_backups:
					copies.list.append({"name": "shot%d" % copies.list.size(), "at": now - int(c[0] * 3600.0), "why": c[1], "day": c[2], "ran": INF, "size": c[3]})
				main.menu.setup_screen._refresh()
				if shot.get("host_page", false):
					main.menu.setup_screen._backups_row.pressed.emit()
					main.menu.setup_screen._refresh()
				if shot.get("host_asks", false):
					main.menu.setup_screen._backups._asks.wait = 0.0
					main.menu.setup_screen._backups._rows.get_child(1).get_child(1).pressed.emit()
			if shot.get("host_end", false):
				# The bottom of the tab.
				await process_frame
				main.menu.setup_screen._scroll.scroll_vertical = 100000
			if shot.has("host_scroll"):
				# A part further down the tab (HUD pixels).
				await process_frame
				main.menu.setup_screen._scroll.scroll_vertical = int(shot.host_scroll)
			if shot.get("host_new_world", false):
				# A world set up on «Новый мир…», back in the list, chosen.
				main.settings.values.world_seed = 91234
				main.menu.setup_screen.new_world_made(false)
			if shot.get("host_open_new", false):
				main.menu.setup_screen.open_new_world()
			# The character's sheet is built a little a frame (FigurePreview).
			for i in 30:
				await process_frame
		if shot.main_menu == "code":
			# With `code_shown` another device's code is typed in too, and a character of before waits below.
			_fake_code(shot.get("code_shown", false))
			main.menu.fill_page("multi")
			main.menu.open_code()
			if shot.get("code_shown", false):
				var cw: Control = main.menu.setup_screen
				cw._reveal(true)
				cw._field.text = CharacterCode.shown(CharacterCode.make())
				cw._tell()
			for i in 5:
				await process_frame
		if shot.main_menu == "join":
			_fake_servers()
			main.menu.fill_page("multi")
			main.menu.open_join("", shot.get("error", ""))
			_servers_answer(main.menu.setup_screen, shot.get("join_silent", []))
			if shot.has("join_tab"):
				main.menu.setup_screen.show_tab(shot.join_tab)
			if shot.has("join_lan") and main.menu.setup_screen._lan != null:
				# Servers of the home network made up (LanFinder.found), heard for ever.
				var js: Control = main.menu.setup_screen
				js._lan.close()
				for c: Dictionary in shot.join_lan:
					var card := c.duplicate()
					card.seen = INF
					js._lan.found[card.url] = card
				js._fill_lan()
				js.fit.call_deferred()
			# The character's sheet is built a little a frame (FigurePreview).
			for i in 30:
				await process_frame
		await process_frame
	if shot.get("works", false):
		await _open_works()
	# The kinds the maps leave out (MapLayers.KINDS, backlog 2к item 6), on the minimap too.
	if shot.has("map_hidden"):
		main.hud.minimap.set_hidden(shot.map_hidden)
	if shot.has("deposits"):
		# The deposits seen (Deposits): [item, cells east, cells south, days ago] each.
		for d: Array in shot.deposits:
			var at := Vector3i(main.hud.minimap.player_cell.x + d[1], main.player.level(), main.hud.minimap.player_cell.y + d[2])
			main.deposits._note(main.deposits._key_of(at), d[0], at, main.clock.day - d[3])
		main.deposits._marks = null
		main.deposits.changed.emit()
	if shot.has("cave_seen"):
		_cave_seen(shot)
	if shot.get("map", false):
		main.hud.map_view.open()
		main.hud.map_view.zoom_index = shot.get("map_zoom", main.hud.map_view.FIRST_ZOOM)
		main.hud.map_view.redraw()
		if shot.has("map_tap"):
			var mv: Control = main.hud.map_view
			if shot.has("deposits"):
				# A deposit is tapped where it was drawn.
				RenderingServer.render_loop_enabled = true
				for i in 3:
					await process_frame
			mv.tap(mv.point_of(Vector2(main.hud.minimap.player_cell + Vector2i(shot.map_tap[0], shot.map_tap[1]))))
		if shot.get("map_walk", false):
			# «Идти сюда» in the window open (MarkerWalk, backlog 2к item 8): the map closes, the body walks
			# for `walk_frames` frames.
			main.hud.map_view._walk_there()
			for i in shot.get("walk_frames", 60):
				await process_frame
		if shot.has("map_find"):
			# The search open with these words, or, after "=", a kind of deposit looked for.
			var words: String = shot.map_find
			if words.begins_with("="):
				main.hud.map_view._look_for(words.trim_prefix("="))
			else:
				main.hud.map_view.toggle_search()
				main.hud.map_view.search._field.text = words
				main.hud.map_view.search._fill()
		if shot.get("map_layers", false):
			# The window of what the maps show, open beside its button.
			main.hud.map_view.toggle_layers()
		if shot.has("map_hold"):
			# A finger held on the map for a call «Сюда», its ring two thirds full (MapView._hold_step).
			var mv: Control = main.hud.map_view
			mv._press_at = mv.point_of(Vector2(main.hud.minimap.player_cell + Vector2i(shot.map_hold[0], shot.map_hold[1])))
			mv._hold_from = Time.get_ticks_msec() - 380
			mv.set_process(false)
			mv._top.queue_redraw()
		if shot.get("team", "") == "here":
			# The calls just came: their waves run in the picture.
			for c: Array in main.team.calls:
				c[4] = Time.get_ticks_msec() / 1000.0 - 0.5
		await process_frame
		await process_frame
	if shot.get("stats_page", false):
		# «Статистика игры», which a tap on the statistics opens (StatsWindow), with the numbers of the shots' own run.
		main.hud.open_stats()
		for i in 12:
			await process_frame
	if shot.get("revive", false):
		# The key hints come back with the interface; they would hide the sack.
		main.hud.show_keys(false)
		await process_frame
	if not shot.get("hud", true):
		main.hud.visible = false
		await process_frame
		await process_frame
	if shot.has("photo"):
		# The photo mode (PhotoMode): {frame, filter, aspect, zoom (a step of ZOOMS), move [x, z] world
		# units of the free camera from the player, buttons false to hide them, list "frame" / "filter" /
		# "aspect" / "sky" open, freeze true, shoot true to save its PNG, glass (an index of GLASSES), screen [look, palette, pixel] (Crt's indices), sky [sun, season, weather, moon] (indices
		# as PhotoMode's, -1 as in the world), each_sky [[sun, season, weather], ...]: photo-sky-NN.png
		# each, taken `sky_frames` frames (10) after the pick}.
		var p: Dictionary = shot.photo
		main.hud.open_photo()
		# Still on from the run's shot before (enter does nothing then): the HUD shown again between shots hides.
		main.hud.visible = false
		var ph = main.hud.photo
		ph._set_frame(int(p.get("frame", 0)))
		ph._set_filter(int(p.get("filter", 0)))
		ph._set_aspect(int(p.get("aspect", 0)))
		if p.has("sky"):
			ph.sun = int(p.sky[0])
			ph.season = int(p.sky[1])
			ph.weather = int(p.sky[2])
			ph.moon = int(p.sky[3]) if p.sky.size() > 3 else -1
			ph._apply_sky()
		if p.has("glass"):
			ph._set_glass(int(p.glass))
		if p.has("screen"):
			ph.crt_look = int(p.screen[0])
			ph.palette = int(p.screen[1])
			ph.pixel = int(p.screen[2])
			ph._apply_screen()
		if p.get("freeze", false):
			ph.toggle_freeze()
		if p.has("list"):
			ph._toggle_list(p.list)
		if p.has("zoom"):
			ph.zoom_by(int(p.zoom) - ph.zoom)
		if p.has("move"):
			main.view.free_at += Vector3(float(p.move[0]), 0.0, float(p.move[1]))
		if not p.get("buttons", true):
			ph._show_buttons(false)
		if p.get("quiet", false):
			ph._note_left = 0.01
		for i in 40:
			await process_frame
		if p.get("each_filter", false):
			# Every filter in turn: photo-filter-NN.png.
			for f in ph.FILTERS.size():
				ph._set_filter(f)
				for i in 4:
					await process_frame
				root.get_texture().get_image().save_png(out_dir.path_join("photo-filter-%02d.png" % f))
		if p.has("each_sky"):
			for n in p.each_sky.size():
				var k: Array = p.each_sky[n]
				ph.sun = int(k[0])
				ph.season = int(k[1])
				ph.weather = int(k[2])
				ph.moon = int(k[3]) if k.size() > 3 else -1
				ph._apply_sky()
				for i in int(p.get("sky_frames", 10)):
					await process_frame
				root.get_texture().get_image().save_png(out_dir.path_join("photo-sky-%02d.png" % n))
		if p.has("print"):
			# «On a canvas» (PhotoWindow): {give [[item, count], ...] into the bag first, canvas, frame, nearer (steps),
			# move [x, z] in points, make true to put it on the canvas}.
			var k: Dictionary = p.print
			for g: Array in k.get("give", []):
				main.host.player.inventory.add(g[0], g[1])
			for i in 5:
				await process_frame
			await ph.open_print()
			var w = ph.print_window
			if k.has("canvas"):
				w.choose(k.canvas)
			w.set_frame(int(k.get("frame", 0)))
			w.go_nearer(int(k.get("nearer", 0)))
			if k.has("move"):
				w._moved(Vector2(k.move[0], k.move[1]))
			if k.get("make", false):
				w.make()
			for i in 20:
				await process_frame
		if p.get("shoot", false):
			await ph.shoot()
			for i in 20:
				await process_frame
	if not main.effects.lamps.is_empty():
		# The lights set down light the world (their flicker clock is stopped above),
		# and the drawn fire shadows make their maps, a few rows a frame.
		main.effects._light_lamps(PixelView.screen_plane(main.player.position), main.sky)
		for i in 30:
			await process_frame
	if shot.has("tumbleweeds"):
		main.effects.nature.tumbleweeds.scatter(shot.tumbleweeds, main.sky.wind_now)
		await process_frame
		await process_frame


## Shot key `cave_seen` (cells, the map of the caves, backlog 2к item 9): the caves round the player as if they had
## walked them all: CaveMap.look from every place to stand in a cave on every `cave_every`th column within that many
## cells, and the maps put in cave mode where the player stands.
func _cave_seen(shot: Dictionary) -> void:
	var w = main.world
	var mm = main.hud.minimap
	var p: Vector3 = main.player.position
	var start := Vector3i(floori(p.x / 0.5), main.player.level(), floori(p.z / 0.5))
	var most: int = shot.cave_seen
	var every: int = shot.get("cave_every", 3)
	for dz in range(-most, most + 1, every):
		for dx in range(-most, most + 1, every):
			var x := start.x + dx
			var z := start.z + dz
			for y in range(1, w.size_y - 2):
				if w.get_cell(x, y, z) == 0 and w.get_cell(x, y + 1, z) == 0 and w.get_cell(x, y - 1, z) != 0 \
						and mm.CaveMap.in_cave(w, x, y, z):
					mm.caves._looked = Vector3i(0, -1000, 0)
					mm.caves.look(w, x, y, z)
					mm.caves.step(1 << 40)
	mm.caves._looked = Vector3i(0, -1000, 0)
	mm.set_level(w, Vector2i(start.x, start.z), start.y)
	mm.flush()


## An editor of the main menu's page «Редакторы» (`main_menu` "editors"): `editor`, the content editor on that kind of
## records, record `record` open when given (`editor_mod`: an own mod made in a folder of the shots, nothing of the
## player's); `desk`, another of them by its name (MenuPages.EDITORS), on the kind of canvases `desk_group`, with
## `desk_open` the first work of its list open, with `desk_tab` its tab shown.
func _open_editors(shot: Dictionary) -> void:
	main.menu.fill_page("editors")
	if shot.has("desk"):
		_own_works()
		var desk: Control = main.menu.open_editor(shot.desk)
		await process_frame
		if shot.has("desk_group"):
			desk.show_group(shot.desk_group)
		if shot.get("desk_open", false):
			desk.pick(desk._tiles.keys()[0])
			desk.open_picked()
			await process_frame
			desk = desk.get_parent().get_child(-1)
		if shot.has("desk_tab"):
			desk.show_tab(shot.desk_tab)
		# The tiles' pictures and the character's sheet are drawn a little a frame.
		for i in 40:
			await process_frame
	if shot.has("editor"):
		if shot.has("editor_mod"):
			ModFiles.extra_dir = "user://shot_content"
			_remove_dir(ModFiles.extra_dir.path_join(shot.editor_mod))
			OwnMods.make(shot.editor_mod)
		var editor: Control = main.menu.open_editor("game")
		await process_frame
		editor._set_kind(editor.KINDS.map(func(k: Array) -> String: return k[0]).find(shot.editor))
		# `zips`: «Export zip» and «Import zip» shown, as where the system has a file dialog.
		if shot.get("zips", false):
			for b: Control in editor._export.get_parent().get_children():
				b.visible = true
		if shot.has("record"):
			editor.open(shot.record)
		# `copy`: the id typed into «Copy»'s row; `copy_make`: the copy made (and opened).
		if shot.has("copy"):
			editor._toggle_copy()
			editor._copy_field.text = shot.copy
			if shot.get("copy_make", false):
				editor.copy_record()
		# `texts`: the title or description typed in the game's language.
		for field: String in shot.get("texts", {}):
			(editor.form.texts[field][1] as LineEdit).text = shot.texts[field]
			(editor.form.texts[field][1] as LineEdit).text_changed.emit(shot.texts[field])
		# `edit`: field -> text typed into the form.
		for field: String in shot.get("edit", {}):
			var f: Array = editor.form.fields[field]
			(f[2] as LineEdit).text = shot.edit[field]
			editor.form._mark(field)
		if shot.get("edit_check", false):
			editor.save()
		# `picture`: [field, a PNG of the game] taken in as if picked on the device.
		if shot.has("picture"):
			editor.set_picture(FileAccess.get_file_as_bytes(shot.picture[1]), shot.picture[1].get_file(), shot.picture[0])
		# `voxel`: the voxel editor opened on that model field, on level `voxel_level`,
		# with `voxel_paint` ([x, z] each) painted there in amber, turned `voxel_turn`.
		if shot.has("voxel"):
			await process_frame
			var v: Control = editor.edit_model(shot.voxel)
			await process_frame
			v._set_level(shot.get("voxel_level", 0))
			v.set_colour(Color("#e9b44c"))
			for at: Array in shot.get("voxel_paint", []):
				v.grid.use(Vector2i(at[0], at[1]), at == shot.voxel_paint[0])
			v._changed()
			v.preview.turn_to(shot.get("voxel_turn", 0.6))
			v.preview._rest = 1000.0
			# `voxel_save`: «Save» tapped (the model written into the shots' own mod).
			if shot.get("voxel_save", false):
				v.save()
		# `close_ask`: the cross tapped once (with a change not saved it asks a second tap).
		if shot.get("close_ask", false):
			editor._close_asked()
		# `scroll_to`: the form scrolled to that field.
		if shot.has("scroll_to"):
			await process_frame
			await process_frame
			editor._scroll.ensure_control_visible(editor.form.fields[shot.scroll_to][2])
		await process_frame


## «Мои работы на устройстве» (WorksWindow) over the painter's, the book's or the music window the shot opened
## (`works`).
func _open_works() -> void:
	_own_works()
	var over = main.hud.sign_window
	if over == null:
		over = main.hud.get_children().filter(func(c: Node) -> bool: return c.has_method("open_works") and c.visible)[-1]
	over.open_works()
	for i in 40:
		await process_frame


func _own_works() -> void:
	Works.path = SHOT_WORKS
	DirAccess.remove_absolute(SHOT_WORKS)


## The player has been in biomes `ids` and no others, and no world of the tool is looked through for more (MapBiomes).
func _know_biomes(ids: Array) -> void:
	KnownBiomes.path = SHOT_BIOMES
	WorldStore.write_json_at(SHOT_BIOMES, {"been": ids, "old": []})
	KnownBiomes.forget()
