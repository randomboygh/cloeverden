extends "res://tools/shot/shot_acts.gd"
## The menus, the body's needs, teams and land in a shot.
## A part of tools/shot.gd (its chain of parts is told there).


## `first_day`: the newcomer's line (NextStep) over the game: `seen` the things had, `bag` what the bag holds now, `bed`
## true: their own bed set down; `done`: this milestone (its title's key) just done, with its tick; `over` true: the last
## word after them all.
func _first_day(d: Dictionary) -> void:
	var line: Control = main.hud.next_step
	main.settings.values.controls_due = false
	for knows in [main.host.workshop.knowledge, main.workshop.knowledge]:
		knows.from_dict({"seen": d.get("seen", []), "events": []})
	var bag = main.host.player.inventory
	bag.slots.fill(null)
	for id: String in d.get("bag", {}):
		bag.add(id, d.bag[id])
	bag.changed.emit()
	for i in 12:
		await process_frame
	main.character.respawns = [["[at_your_bed]", main.player.position]] if d.get("bed", false) else []
	line._left = 1.0
	line._hold_until = 0
	line.step = {}
	line.look_again()
	for s: Dictionary in load("res://src/client/game/first_day.gd").steps(main):
		if s.title == d.get("done", ""):
			line._say_done(s)
	if d.get("over", false):
		line._say_over()
	if d.has("done") or d.has("over"):
		line._hold_until = Time.get_ticks_msec() + 3600000


## `book_hint`: the line of the article needed now (BookHint) over the game, that of event `event` ("hungry"), staying as
## it is, with its dot on the book's button. (`effects` puts the trouble itself into the state.)
func _book_hint(event: String) -> void:
	var line: Control = main.hud.book_hint
	var article: String = line.article_at(event)
	main.settings.values.controls_due = false
	for knows in [main.host.workshop.knowledge, main.workshop.knowledge]:
		knows.events[event] = true
	load("res://src/client/ui/book/book_marks.gd").new(main).renew("g:" + article)
	main.hud.mark_book()
	line.tell(load("res://src/shared/content/content.gd").find("guide", article))
	line._set_in(1.0)
	line.set_process(false)


## The notices of the book as if told in a game that went on (Shots.NOTICES says what a row of `rows` holds).
func _tell_notices(rows: Array) -> void:
	var clock = main.clock
	var at: float = clock.day + clock.time_of_day
	var line := func(words: Variant) -> String:
		return Lang.line(words[0], words.slice(1).map(func(v: Variant) -> Variant:
			return Items.title(v) if v is String and Items.has(v) else v)) if words is Array else words
	main.hud.messages.list.clear()
	for r: Array in rows:
		var then: float = at - r[0] / 24.0
		clock.day = floori(then)
		clock.time_of_day = fposmod(then, 1.0)
		var more: Dictionary = r[2] if r.size() > 2 else {}
		main.hud.messages.tell(more.get("kind", "said"), line.call(r[1]), line.call(more.get("sub", "")), more.get("pages", []))
	clock.day = floori(at)
	clock.time_of_day = fposmod(at, 1.0)


## The menus, the body's needs and moods, teams and land.
func _open_screens(shot: Dictionary) -> void:
	# `pickup_skip`: the ids marked «Не подбирать» (Settings.pickup_skip), not saved.
	main.settings.values.pickup_skip = shot.get("pickup_skip", [])
	# `favourites`: the ids marked «Избранное» (Settings.favourites), not saved.
	main.settings.values.favourites = shot.get("favourites", [])
	if shot.has("music"):
		# The window «Играть» (MusicWindow) of `instrument` on `tab`, folded into its strip
		# of keys over the hotbar with `compact`.
		var music: Dictionary = shot.music
		var script: Script = load("res://src/client/ui/things/music_window.gd")
		# One window: an earlier shot's is closed.
		for c in main.hud.get_children():
			if c.get_script() == script:
				c.free()
		# Its tracks' pictures and its title as the HUD gives them (HudMenus.open_music).
		var instrument: String = music.get("instrument", "pipe")
		var win = script.new(instrument, load("res://src/shared/game/people/music.gd").presets(), load("res://src/client/common/item_icons.gd").of_instruments())
		var items: Script = load("res://src/shared/content/items.gd")
		win.heading = items.title(items.by_track()[instrument])
		win.dock = main.hud.bottom_bar_rect
		main.hud.add_child(win)
		for i in 4:
			await process_frame
		win.show_tab(music.get("tab", 0))
		win.set_compact(music.get("compact", false))
		# `scroll`: [row, by] the keys' rows scrolled; `keys`: the semitones shown held on
		# them; `joined`: playing along with another's melody (the keys dim); `low`: the
		# editor's lowest row shown; `share`: its «Поделиться» shown (a phone's).
		for s: Array in music.get("scroll", []):
			win._shown_piano().scroll(s[0], s[1])
		for semi: int in music.get("keys", []):
			win._shown_piano().show_key(semi, true)
		if music.get("joined", false):
			win._join_keys(true)
		if music.has("low"):
			win._grid.low = music.low
			win._grid.queue_redraw()
		if music.get("share", false):
			win._share_button.visible = true
		# `playing`: [melody, step] of the list shown playing (its pause | stop, its name in the
		# line of what plays); `listen`: the step the editor's melody is shown heard at.
		if music.has("playing"):
			var at: Array = music.playing
			win._play_row(at[0])
			win.show_playing(win.melodies[at[0]].title, at[1], win.MINE)
		if music.has("listen"):
			win._listen_or_pause()
			win.show_playing(win.draft.title, music.listen, win.LISTENED)
		# `kept`: the editor's melody saved and kept by the server («Сохранить» green).
		if music.get("kept", false):
			win._save()
			win.kept(win.melodies)
		for i in 4:
			await process_frame
	if shot.has("skills"):
		# Skills learned: {role: level}, a little on the way to the next (before
		# the book, whose skill cards show them).
		var reg = load("res://src/shared/content/skills.gd")
		for role: String in shot.skills:
			var sk: Dictionary = reg.of_role(role)
			main.host.player.skills.gain(role, lerpf(reg.need(sk, shot.skills[role]), reg.need(sk, shot.skills[role] + 1), 0.4))
		for i in 8:
			await process_frame
	if shot.has("first_day"):
		await _first_day(shot.first_day)
	main.hud.book_hint._gone()
	if shot.has("book_hint"):
		_book_hint(shot.book_hint)
	# `book`: «Книга знаний» open; its `seen` the things had (the knowledge taken anew),
	# `creatures`/`plants` the animals and plants met, `events` the events lived through,
	# `tab` the tab shown, `kind` its kind of things, `card` [what, id] the card open, `search` words in its search field.
	# `album`: the collectible cards had ({id: what is kept of it, Album.PARTS and on}), `wild` the parts that fit any,
	# `shelf` the shelf shown, `viewer` [id, grade] a card on the whole screen.
	# `told`: what was told on the screen (_tell_notices); `card` ["message", kind]: the page of the last of that kind.
	if shot.has("book"):
		var b: Dictionary = shot.book
		# The server's knowledge too, so its next word does not bring the old back.
		# `creatures`, `plants`: {id: [facts]} met.
		var known := {"seen": b.get("seen", []), "creatures": b.get("creatures", {}), "plants": b.get("plants", {}),
			"events": b.get("events", [])}
		# `known`: the recipes known as saved (none: those a skill's level has not opened
		# stay shut, decision 202; left out, a save from before the levels).
		if b.has("known"):
			known["known"] = b.known
		main.host.workshop.knowledge.from_dict(known)
		main.workshop.knowledge.from_dict(known)
		if b.has("album"):
			for who in [main.host.player, main.character]:
				who.album.from_dict({"cards": b.album, "wild": b.get("wild", 0)})
		if b.has("told"):
			_tell_notices(b.told)
		# A book left open by the shot before.
		for c: Node in main.hud.get_children():
			if c.has_method("open_card"):
				c.free()
		var book: Control = main.hud.open_book()
		await process_frame
		book.show_tab(b.get("tab", "items"))
		# `kind`: a kind of things chosen in the «Вещи» tab's column (Items.CATEGORIES).
		if b.has("kind"):
			book._kinds.select(b.kind)
			book.go_kind(b.kind)
		# `search`: its field shown as a pull of the list does, the words typed.
		if b.has("search"):
			book._search.reveal()
			book._search.text = b.search
			book._search.changed.emit()
		if b.has("card"):
			# "?": the first recipe nearly known.
			var almost: Dictionary = main.workshop.knowledge.almost()
			var id: String = b.card[1] if b.card[1] != "?" or almost.is_empty() else almost.keys()[0]
			if b.card[0] == "message":
				for e: Dictionary in main.hud.messages.list:
					id = str(e.no) if e.kind == b.card[1] else id
			book.go_card(b.card[0], id)
		if b.has("shelf"):
			book._album.open(b.shelf)
		if b.has("viewer"):
			# A third one: put together just now, shown so many seconds after it began (CardMaking).
			var viewer: Control = main.hud.show_card(b.viewer[0], b.viewer[1], 1 if b.viewer.size() > 2 else 0)
			for i in roundi(b.viewer[2] * 60.0) if b.viewer.size() > 2 else 0:
				viewer._making._process(1.0 / 60.0)
				viewer.stage._process(1.0 / 60.0)
	if shot.get("menu", false):
		main.hud.toggle_menu()
		if shot.has("page"):
			# A consent asked by an earlier shot is not answered: it goes.
			for c in main.hud.get_children():
				if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("consent_window.gd"):
					c.free()
			# The player's consents to the journal's windows (Settings.analytics), not saved.
			main.settings.analytics = shot.get("consent", false)
			main.settings.improve = shot.get("consent", false)
			if shot.has("mark"):
				DiagReport.new(main).mark(shot.mark)
			for w: String in shot.get("warnings", []):
				Journal.warn("net", w)
			# «Сохранения» of «Другое» shown with no system file dialog (Xvfb has none).
			preload("res://src/client/ui/settings/saves_file.gd").everywhere = shot.get("saves_file", false)
			# «Упрощённый режим» set (`lang` in tools/shot.gd gives the window another language).
			if shot.has("simple_mode"):
				main.settings.set_simple_mode(shot.simple_mode)
			# «Тестирование» as the developer mode has it, with all its tabs (`on_server` sets the mode itself).
			if shot.page == "test" and not shot.has("on_server"):
				main.settings.testing_unlocked = true
			main.hud.open_settings(shot.page)
			# The window keeps the section shown last: an earlier shot may have left another.
			if shot.page in ["settings", "test", "analytics", "details"]:
				main.hud.settings_menu().show_section(shot.get("section",
						{"settings": "game", "test": "world", "analytics": "system", "details": "place"}[shot.page]))
			# `open_part`: what waits under «Дополнительные настройки» open (with `main_options`).
			if shot.get("open_part", false):
				main.hud.settings_menu()._turn_part(true)
				main.hud.settings_menu()._finish_part()
			# What the buttons of «Сохранения» say while they work: [button, key, values, lit].
			for t: Array in shot.get("saves_told", []):
				main.hud.settings_menu().saves_told(t[0], Lang.line(t[1], t[2]), t[3])
			# The consent asked as a tap on its row asks it (ConsentWindow over the settings).
			if shot.has("ask"):
				main.hud.settings_menu()._ask_consent(shot.ask, true)
				await process_frame
				await process_frame
			if shot.has("menu_scroll"):
				# So far down the section (pixels), again once the rows below are laid out.
				for i in 10:
					await process_frame
					main.hud.settings_menu().scroll.scroll_vertical = int(shot.menu_scroll)
			if shot.get("menu_end", false):
				# The bottom of the section (again once the rows below are laid out).
				await process_frame
				main.hud.settings_menu().scroll.scroll_vertical = 100000
				for i in 3:
					await process_frame
				main.hud.settings_menu().scroll.scroll_vertical = 100000
			# «Клавиши» (KeysPage), from the game's own keys: `key_page` lists [action, place, key]
			# tapped in turn, a key 0 left waiting for (lit), any other pressed there.
			if shot.has("key_page"):
				const Keys := preload("res://src/client/input/keys.gd")
				Keys.reset()
				var m: Control = main.hud.settings_menu()
				m.open("keys", "settings")
				await process_frame
				for k: Array in shot["key_page"]:
					m._keys_page._wait(k[0], k[1])
					if k[2] != 0:
						var ev := InputEventKey.new()
						ev.pressed = true
						ev.physical_keycode = k[2]
						m._keys_page.take(ev)
				await process_frame
			# «Витрина интерфейса» on tab `gallery` (UiGallery.SECTIONS).
			if shot.has("gallery"):
				# The one an earlier shot opened goes first (it would show through the shade).
				for c in main.hud.get_children():
					if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("ui_gallery.gd"):
						c.close()
				var gallery: Control = main.hud.settings_menu().open_gallery()
				await process_frame
				gallery.show_section(shot.gallery)
				await process_frame
				# The page scrolled down by so many UI pixels (its end: a big number).
				if shot.has("gallery_scroll"):
					await process_frame
					gallery.scroll_page(shot.gallery_scroll)
					await process_frame
				# A sample window of the «Окна» page open over it (true: the full one).
				if shot.has("sample"):
					gallery.open_sample(shot.sample)
					await process_frame
				# The test window of the streaks of light (GlintLines).
				if shot.get("light_window", false):
					gallery.open_light()
					await process_frame
				# The words at the gallery's own controls (Callouts), come in whole.
				if shot.get("callouts", false):
					var words: Control = gallery.open_callouts()
					while words.modulate.a < 1.0:
						await process_frame
			# Buttons of the window tapped once, by their vars (a two-tap one turns red).
			for b: String in shot.get("press", []):
				(main.hud.settings_menu().get(b) as Button).pressed.emit()
	# «Эффекты и явления» (ScreenEffects) open from «Отладка»: `screen_fx` {"hold": [[owner, key,
	# value]...], "fire": a forest fire called, "rare": the id of a rare phenomenon called, "look": a death look, "once": a method played once, "scroll": UI px, "wait": s}.
	if shot.has("screen_fx"):
		var fx: Dictionary = shot.screen_fx
		var w: Control = main.hud.settings_menu().open_screen_effects()
		await process_frame
		for h: Array in fx.get("hold", []):
			w.hold(h, true)
		if fx.get("fire", false):
			w.call_fire(true)
		if fx.has("rare"):
			main.settings.set_phenomenon(fx.rare)
		if fx.has("look"):
			w.show_death(fx.look)
		await create_timer(fx.get("wait", 0.0)).timeout
		if fx.has("once"):
			w.call(fx.once)
		await process_frame
		w._scroll.scroll_vertical = fx.get("scroll", 0)
		await process_frame
	if shot.get("kit", false):
		main.settings.give_tools()
		await process_frame
		await process_frame
	if shot.has("looks") and not shot.get("bag", false):
		# The player in looks of their own (as hello gives them; the `bag` shots set theirs apart).
		main.host.player.looks = shot.looks
		main.character.looks = shot.looks
		# How far the life lived has them on their way to the next (`looks_life`: LooksLife, the act "days").
		main.host.player.looks_life = shot.get("looks_life", {}).duplicate()
	if shot.has("wear"):
		for w: Variant in (shot.wear if shot.wear is Array else [shot.wear]):
			# A thing to wear, or [thing, dye]: dyed as at a vat.
			var worn: String = w[0] if w is Array else w
			main.host.player.give(worn, 1, 0, main.host.player.inventory.NORMAL, w[1] if w is Array else "")
			main.host.player.wear(main.host.player.inventory.slots.find_custom(
				func(st) -> bool: return st != null and st[0] == worn))
		for on: String in shot.get("wear_dyes", {}):
			# What is worn in a slot of the body dyed (`wear_dyes` {slot: dye}).
			main.host.player.inventory.gear_dye[on] = str(shot.wear_dyes[on])
		main.host.player.inventory.add("resources:fiber", 30)
		main.host.player.inventory.add("resources:stone", 40)
		await process_frame
		await process_frame
		# The client's copy of the bag (and the figure dressed from it) follows the server a few
		# frames later.
		for i in 90:
			if main.character.inventory.gear.size() >= main.host.player.inventory.gear.size():
				break
			await process_frame
		# The figure's sheet in those clothes is drawn over some frames (Player._redraw).
		for i in 600:
			await process_frame
			if main.player._build == null:
				break
	if shot.get("sleepy", false):
		main.host.player.vitals.energy = 0.0
		main.view.sway = 1.0
		for i in 4:
			await process_frame
	if shot.get("visions", false):
		main.host.player.vitals.see_visions(200.0)
		main.view.trip = 1.0
		for i in int(shot.get("frames", 4)):
			await process_frame
	if shot.get("asleep", false):
		# Asleep by the campfire: the dimmed screen, the moon on the clock.
		main.host.player.vitals.energy = 40.0
		main.host.player.vitals.asleep = true
		main.hud.vitals.pinned = true
		# Long enough for the dream to come on whole (CameraRig.DREAM_IN).
		var since_sleep := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since_sleep < 3500:
			await process_frame
	if shot.has("bed"):
		# A mat (and a bedroll) set down in front, tapped: the player lies in it asleep.
		main.player.position = places.flat_near(main.world, main.player.position + Vector3(14.0, 0.0, 9.0))
		for i in 3:
			await process_frame
		for bed: String in shot.bed:
			main.host.player.inventory.add(bed, 1)
			main.player.facing = "e" if bed == shot.bed[0] else "s"
			main.props.put_from_bag(bed)
			for i in 3:
				await process_frame
		main.host.player.vitals.energy = 10.0
		for e in main.placed.things:
			if e.item == shot.bed[0]:
				main.gathering.gather({"prop": e})
		# Long enough for the letters "z" over the sleeper to be in the air together.
		var since := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < 3500:
			await process_frame
	if shot.has("drunk"):
		# That many mugs of strong drink in the body: past three the figure and the camera reel (CameraRig._reel).
		main.host.player.vitals.drink_strong(float(shot.drunk))
		for i in 10:
			await process_frame
	if shot.has("brew"):
		# A fermenting barrel set down by the player opened, holding what `brew` names: [item, count, share fermented].
		for e: Dictionary in main.session.placed.things:
			if e.items != null and e.items.brews != "":
				for k in shot.brew.size():
					var b: Array = shot.brew[k]
					e.items.slots[k] = e.items.stack(b[0], b[1], roundi(float(b[2]) * e.items.ROTTEN))
				e.items.changed.emit()
				for i in 20:
					await process_frame
				for c: Dictionary in main.placed.things:
					if c.cell == e.cell:
						main.hud.open_prop(c)
				break
		for i in 20:
			await process_frame
	if shot.has("tap_prop"):
		# A thing of the furniture tapped out of the build mode (a stool sat on, a bed
		# lain in, sleepy; only a bed asks for that, and a sleepy one sees the picture swim).
		var near := {}
		for e in main.placed.things:
			if e.item == shot.tap_prop and (near.is_empty() or main.player.position.distance_to(main.placed.center(e))
					< main.player.position.distance_to(main.placed.center(near))):
				near = e
		if not near.is_empty() and main.placed.is_bed(near):
			main.host.player.vitals.energy = 10.0
		if not near.is_empty() and shot.has("prop_turn"):
			# Turned first (a bed's head another way, a stool facing elsewhere).
			var turned: Dictionary = main.session.placed.at(near.cell)
			main.session.placed._renew(turned, {"turn": shot.prop_turn})
			for i in 5:
				await process_frame
			near = main.placed.at(near.cell)
		if not near.is_empty():
			main.player.position = main.placed.center(near) + Vector3(0.0, 0.0, 1.5 * CELL)
			main.player.facing = shot.get("facing", "s")
			# Until the server has the body there too.
			var since_walk := Time.get_ticks_msec()
			while Time.get_ticks_msec() - since_walk < 1500 \
					and main.host.player.position.distance_to(main.player.position) > 0.05:
				await process_frame
			print("shot: tapped %s: %s (%.2f away, energy %.0f)" % [near.item, main.gathering.gather({"prop": near}),
				main.host.player.position.distance_to(main.placed.center(near)), main.host.player.vitals.energy])
		# Long enough for the dream to come on whole (CameraRig.DREAM_IN).
		var since_tap := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since_tap < 3500:
			main.view.idle = 0.0
			await process_frame
		print("shot: lies on %s, head %s, at %s" % [main.placed.bed_under(main.player.position), main.player.bed_head,
			main.player.position / CELL])
	if shot.has("level_up"):
		# A skill rose to a new level: the gold edges, the stars, the notice; caught mid-way.
		var reg2 = load("res://src/shared/content/skills.gd")
		main.character.skills.leveled.emit(reg2.of_role(shot.level_up).id, 3)
		var since2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - since2 < 450:
			await process_frame
	if shot.has("thirst"):
		# A thirsty body: the water bar low and red.
		main.host.player.vitals.water = shot.thirst
		main.hud.vitals.pinned = true
		for i in 4:
			await process_frame
	if shot.has("gold"):
		# More health from hardiness and golden health over it: [gold, health].
		var hv = main.host.player.vitals
		for i in 2:
			await process_frame
		hv.fortify(shot.gold[0], 600.0)
		hv.health = shot.gold[1]
		main.hud.vitals.pinned = true
		for i in 4:
			await process_frame
	if shot.has("chill"):
		# A body chilled and wet: the warmth bar low and blue, the drop by it.
		var v = main.host.player.vitals
		v.warmth = shot.chill[0]
		v.wet = shot.chill[1]
		main.hud.vitals.pinned = true
		for i in 4:
			await process_frame
	if shot.has("health"):
		# A weak body: the heart beats red round the screen, caught on a beat.
		main.host.player.vitals.health = shot.health
		for i in 4:
			await process_frame
		main.hud.feedback._beat = 0.045
		main.hud.feedback.queue_redraw()
		await process_frame
	if shot.has("wake"):
		# A swimmer's glowing wake: the way swum laid down behind the player, as if they
		# had come from `wake` (a direction on the ground), freshest nearest.
		var fx = main.effects.water
		var dir := Vector2(shot.wake[0], shot.wake[1]).normalized()
		var at: Vector3 = main.player.position
		fx._trail.clear()
		for i in fx.WAKE_POINTS:
			var back: Vector2 = dir * float(fx.WAKE_STEP) * (i + 0.6)
			fx._trail.append(Vector4(at.x + back.x, at.z + back.y, 1.0 - (i + 1.0) / (fx.WAKE_POINTS + 1.0), at.y + 0.25))
		fx._wake_k = 1.0
		for i in 3:
			await process_frame
	if shot.has("screen_snow"):
		# The glass as after a while in the frost: [not used, frost, snow on the hotbar].
		var air = main.effects.air
		air._frost = shot.screen_snow[1]
		air.hotbar_snow = shot.screen_snow[2]
		# The cold's frame at once, not eased in.
		main.hud.feedback._chill = 1.0
		for i in 4:
			await process_frame
	if shot.has("glass_wind"):
		# The wind across the screen at once, not eased in: drops aslant.
		main.effects.air._wind = shot.glass_wind
		for i in 4:
			await process_frame
	if shot.has("tired"):
		# Out of breath: the stamina bar red, the bolt in the last column.
		main.host.player.vitals.stamina = 3.0
		main.hud.vitals.pinned = true
		for i in 2:
			await process_frame
	if shot.has("hold"):
		# Things in the hands: [left, right].
		for h in 2:
			main.host.player.give(shot.hold[h], 1)
		await process_frame
		await process_frame
		for h in 2:
			main.controls.put_in_hand(shot.hold[h], h)
	if shot.has("pointer"):
		# The mouse pointer held at screen point `pointer` [x, y] (a 1920×1080 window): the cursor frame there and the
		# hint of what the hands do (Hud.show_action_tip), without its second's wait.
		var mp := Vector2(shot.pointer[0], shot.pointer[1])
		main.controls.mouse_pos = mp
		for i in 6:
			main.controls.tip_clock = 10.0
			main.controls.update_tip(0.1)
			await process_frame
		for i in 3:
			main.hud.show_action_tip(main.controls.words.at(mp))
			await process_frame
	if shot.get("seats", false):
		# A figure sitting on each seat (places.seat_people) and on the ground.
		var people := []
		for i in places.seat_people.size():
			var one: Array = places.seat_people[i]
			people.append([20 + i, "", one[0], one[1], ["", ""], 0, false, false, true, "", 0.0, 0, Vector3.INF, {}, false,
				Vector3.INF, "", "sit", {}])
		main.others.take_people(people)
		for i in 30:
			await process_frame
	if shot.has("team"):
		band_dress = shot.get("band", [])
		away_people = shot.get("away", [])
		people_looks = shot.get("people_looks", [])
		_fake_team(main, shot.team)
		# The players hidden by this one (Hidden): [[number, name]…].
		for h: Array in shot.get("hidden", []):
			main.hidden.hide(h[0], h[1])
		# The figures take a few frames to come in.
		for i in 10:
			await process_frame
		if shot.team == "looks" or shot.has("band") or shot.has("away"):
			# Their sheets in their looks are built a part a frame.
			for i in 80:
				await process_frame
		if shot.team == "person":
			var screen: Vector2 = main.view.camera.unproject_position(main.others.people[3].figure.global_position)
			main.hud.person.show_person(3, "Вова", screen * main.view.view_scale + main.view.container.global_position)
		if shot.team.begins_with("trade"):
			await _wait_ms(500)
			_fake_trade(main, shot.team)
		if shot.team.begins_with("duel"):
			if shot.team != "duel_ask":
				await _duel_bag(main)
			await _wait_ms(500)
			_fake_duel(main, shot.team)
			if shot.team in ["duel_fight", "duel_hurry"]:
				# «Бой!» (shown once when a duel is first seen going on) fades away.
				await _wait_ms(1300)
			if shot.team == "duel_hurry":
				# The duel's clock held where its last seconds blink red.
				var t: float = main.duel.now()
				main.duel.clock = func() -> float: return ceilf(t) + 0.2
		if shot.get("team_panel", false):
			main.hud.open_team()
		if shot.has("asks"):
			# The asks over the game (AskList) where the setting «Запросы» puts them (an index of
			# AskList.PLACES): Гена's invitation (not near: the shield) and Боря's asking to trade (his figure).
			main.settings.values.asks_place = int(shot.asks)
			main.team.take_invites([[4, "Гена"]], [])
			await _wait_ms(400)
			main.trade.take([[2, "Боря"]], [], 0)
			main.hud.place_asks()
			await _wait_ms(600)
		for i in 3:
			await process_frame
		if shot.team == "here":
			# The calls just came: their waves run in the picture.
			for c: Array in main.team.calls:
				c[4] = Time.get_ticks_msec() / 1000.0 - 0.5
		# The lights in their hands join the lights' real shadows picked (the shots stop Effects' clock that picks).
		main.effects.pick_shadow_fires(PixelView.screen_plane(main.player.position))
		for i in 3:
			await process_frame
	if shot.has("land"):
		_fake_land(main, shot.land)
		for i in 6:
			await process_frame
		if shot.has("land_home"):
			# The player's bed in it (`land_home`: the game days they have lived): the land is their home.
			var t = main.session.territory
			var by: int = t.claims.values()[0].by
			t.played[by] = shot.land_home
			main.session.placed.put("tools:wooden_bed", Vector3i((main.player.position / main.CELL).floor()) + Vector3i(2, 0, -2), {"by": by})
			var until := Time.get_ticks_msec() + 5000
			while main.land.home == 0 and Time.get_ticks_msec() < until:
				await process_frame
		if shot.get("rights", false):
			# Others may also gather the harvest here; the land in blue.
			main.session.territory.set_rights(_number(0), 255 & ~8, 1 | 16)
			main.session.territory.set_color(_number(0), 1)
			for i in 6:
				await process_frame
			main.hud.toggle_bag()
			main.hud.bag.show_tab("land")
			for i in 6:
				await process_frame
			if shot.get("land_end", false):
				# The bottom of the tab: the colours of the land.
				main.hud.bag.land_page.scroll_vertical = 100000
				for i in 3:
					await process_frame
		if shot.get("decay", false):
			# The land is another's, left long ago: the next tick weakens it and lets
			# its farther squares go; the player stands in it and looks at the tab.
			var t = main.session.territory
			var claim: Dictionary = t.claims.values()[0]
			claim.by = 7
			claim.name = "Вова"
			claim.seen = t.time - main.session.rules.territory_abandon_hours * 3600.0 - 1.0
			for i in 10:
				await process_frame
			main.hud._on_land_entered(main.land.here(), false)
			main.hud.toggle_bag()
			main.hud.bag.show_tab("land")
			for i in 6:
				await process_frame
