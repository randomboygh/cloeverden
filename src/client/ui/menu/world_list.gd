extends "res://src/client/ui/kit/window.gd"
## «Загрузить игру»: the saved worlds (see WorldStore.list_worlds), a row each with its seed, kind (or the
## biome its host chose to start in) and day (and when it was saved, in the tooltip), the starred ones first, then the
## one saved last first. Tapping a row picks that world (lit); beside the list its
## character (FigureStage: the looks and the clothes of its save, players/local.json) and
## the map of the land round where it stood (LandMap, drawn by the generator as on «Новая
## игра»), its place a dot. «Играть» (or Enter, or a second tap on the row picked) plays the
## world picked (`chosen`). The star at a row's start marks the world a favourite
## (Settings.favorite_worlds): it goes to the top, and its trash button is greyed until the
## star is taken off. The square trash button at a row's end turns red on the first tap and
## deletes the world from the device on the second. The world being played cannot be deleted
## (its button is greyed). In developer mode (Settings.testing_unlocked) the test world comes
## first (the one with slopes 1, shores 0) and the demo world last (DemoLand: a walled town and
## a castle on an island, its map the island round its start), saved or not; otherwise neither
## is shown, and with no world saved the window only says so. A test or demo world's trash
## button resets it instead: two taps forget its save, so it is laid out anew (played, at
## once). "Назад" (or Escape) leaves. It covers the whole screen over a shade of the world
## behind, the panel in the middle: on an upright screen the figure and the map side by side
## over the list, on a wide one beside it. `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldKinds := preload("res://src/client/ui/menu/world_kinds.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const LandMap := preload("res://src/client/ui/map/land_map.gd")
const StartPage := preload("res://src/client/ui/menu/start_page.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
## The windows of a world's file, compiled when first opened.
const WorldUpdate := preload("res://src/shared/game/world_update.gd")
const HAND_WORLD := "res://src/client/ui/menu/hand_world.gd"
const LOAD_FILE := "res://src/client/ui/menu/load_file.gd"
const COPIES := "res://src/client/ui/menu/copies_window.gd"
const UPDATE_WORLD := "res://src/client/ui/menu/update_world.gd"
const CONTINUE_AS := "res://src/client/ui/character/continue_as.gd"
## The demo world's plan, compiled only when its row is picked (its seed, settings, start).
const DEMO_WORLD := "res://src/shared/world/demo_world.gd"

const ROW_H := 36
## The trash and star buttons are square.
const DELETE_WIDTH := ROW_H
const ROW_WIDTH := Kit.ROW - 2 * (DELETE_WIDTH + 4)
## Rows shown before the list scrolls.
const VISIBLE_ROWS := 5
## Screen pixels a pixel of the figure, and the map's frame as large as its.
const FIGURE_PIXELS := 4
## Cells of the world a pixel of the map: closer than «Новая игра»'s, the land round one place.
const MAP_STEP := 8

signal chosen(seed_value: int, options: Dictionary)
signal cancelled
## The world of `seed_value` and `options` is to be updated (WorldUpdate.asked).
signal updated(seed_value: int, options: Dictionary)

var game
var _body: BoxContainer
## The figure and the map side by side, hidden with no world to show.
var _looks: BoxContainer
var _rows: VBoxContainer
var _scroll: ScrollContainer
var stage: FigureStage
var land: LandMap
var _play: Button
## «Передать мир…», null where there are no files to give (SavesFile.can_use).
var _hand: Button = null
## «Копии (3)…» of the world picked.
var _copies: Button
## «Обновить мир…», shown for a world of the land before the one made now (UpdateWorld.old).
var _update: Button
## What came of a file taken in, or why a world is not given away or deleted.
var _told: Label
## The worlds listed (as list_worlds gives them), the row of each, and the one picked.
var worlds: Array = []
var _picks: Array[Button] = []
var picked := -1
## The trash buttons: two taps each.
var _bins := TwoTap.new()


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[load_game]", 8, Kit.WIDTH)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	box.add_child(_body)
	_looks = Kit.row(8)
	_looks.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(_looks)
	stage = FigureStage.new()
	stage.preview.set_pixels(FIGURE_PIXELS)
	_looks.add_child(stage)
	land = LandMap.new()
	land.step = MAP_STEP
	land.seek = false
	land.tip = "[the_land_round_your_character]"
	_looks.add_child(land)
	_rows = Kit.column(4)
	# A finger dragged over the world buttons scrolls them too.
	_scroll = Kit.scroll(_rows, false)
	_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_body.add_child(_scroll)
	_told = Kit.note("", 0.0, UiStyle.GOOD)
	_told.visible = false
	box.add_child(_told)
	_update = Kit.button("[update_world_dots]", update)
	_update.tooltip_text = "[update_world_tip]"
	_update.visible = false
	box.add_child(_update)
	_file_buttons()
	_play = Kit.accent_button("[play]", play, 0, ROW_H)
	box.add_child(_play)
	_fill()
	if WorldUpdate.failed != "":
		tell(WorldUpdate.failed, false)
		WorldUpdate.failed = ""
	show_fitted()


func back() -> void:
	cancelled.emit()


## «Передать мир…» and «Копии…» of the world picked, and under them «Загрузить…», any file of the game's (LoadFile).
func _file_buttons() -> void:
	var row := Kit.row(6)
	box.add_child(row)
	_copies = Kit.button("[copies_dots]", show_copies)
	_copies.tooltip_text = "[copies_tip]"
	NewsMarks.watch(_copies, "worlds/copies")
	var both: Array[Button] = [_copies]
	if SavesFile.can_use():
		_hand = Kit.button("[hand_world_dots]", hand)
		_hand.tooltip_text = "[hand_world_tip]"
		NewsMarks.watch(_hand, "worlds/hand")
		both.push_front(_hand)
		var from := Kit.button("[load_dots]", from_file)
		from.tooltip_text = "[load_tip]"
		box.add_child(NewsMarks.watch(from, "worlds/from_file"))
	for b in both:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		row.add_child(b)


## «Копии мира» (CopiesWindow) of the world picked; back in one of them, it is shown anew.
func show_copies() -> void:
	var w: Dictionary = worlds[picked]
	if _played(w.dir):
		return
	var window: Control = load(COPIES).new(game, w)
	window.closed.connect(func(went_back: bool) -> void:
		if went_back and game.save.world_dir() == w.dir:
			start_again()
			return
		_uncover(window)
		if went_back:
			_fill()
			tell(Lang.line("[world_went_back]", [worlds[picked].day])))
	_cover(window)


## «Передать мир» (HandWorld) of the world picked, over this window; not of one a server apart from the game or another
## window of it plays. Where two characters of the player's are in it, the one that goes along is asked first (ContinueAs).
func hand() -> void:
	var w: Dictionary = worlds[picked]
	if _played(w.dir):
		return
	_hand.disabled = true
	# Which of the characters is theirs goes by their code: a browser may be making it still.
	while PlayerCode.mine() == "":
		await get_tree().process_frame
	_hand.disabled = false
	var two := OwnPlayer.look(w.dir, game.link.own_keys())
	if not two.ask:
		_hand_over(w)
		return
	two.now = float(w.day) + 0.999
	var who: Control = load(CONTINUE_AS).new(two)
	who.cancelled.connect(func() -> void: _uncover(who))
	who.chosen.connect(func(which: String) -> void:
		who.queue_free()
		var plays: bool = game.save.world_dir() == w.dir
		if plays:
			game.save.flush()
			game.save.active = false
		OwnPlayer.choose(w.dir, game.link.own_keys(), which)
		_hand_over(w, plays))
	_cover(who)


## «Обновить мир» (UpdateWorld) of the world picked.
func update() -> void:
	var w: Dictionary = worlds[picked]
	if _played(w.dir):
		return
	var window: Control = load(UPDATE_WORLD).new(game, w)
	window.closed.connect(func() -> void: _uncover(window))
	window.asked.connect(func() -> void:
		window.queue_free()
		updated.emit(int(w.seed), w.settings))
	_cover(window)


## The window of world `w`; `changed`: it is the one this scene began with, and it is another one in its folder already.
func _hand_over(w: Dictionary, changed := false) -> void:
	var window: Control = load(HAND_WORLD).new(game, w)
	window.closed.connect(func(given: bool) -> void:
		if changed or window.stopped:
			start_again()
			return
		_uncover(window)
		if given:
			_fill())
	_cover(window)


## The game starts again from the menu, with this window open: the world it had began with is not that any more.
func start_again() -> void:
	game.menu.back_to = "worlds"
	game.restart(false)


## «Загрузить…» (LoadFile): a world another player gave is the one picked here once it is taken in.
func from_file() -> void:
	load(LOAD_FILE).ask(game, self, func(w: Dictionary) -> void:
		_fill()
		for i in worlds.size():
			if worlds[i].dir == w.dir and i != picked:
				_pick(i)
				_scroll.ensure_control_visible.call_deferred(_picks[i])
		tell(Lang.line("[world_is_here_day]", [w.day])))


## Says `text` under the list, in red for what went wrong.
func tell(text: String, ok := true) -> void:
	_told.text = text
	_told.add_theme_color_override("font_color", UiStyle.GOOD if ok else UiStyle.DANGER)
	_told.visible = text != ""


## Opens `window` over this one, which hides until it is left (_uncover).
func _cover(window: Control) -> void:
	visible = false
	set_process_unhandled_input(false)
	get_parent().add_child(window)


func _uncover(window: Control) -> void:
	window.queue_free()
	visible = true
	set_process_unhandled_input(true)
	fit.call_deferred()


## Plays the world picked.
func play() -> void:
	if picked < 0 or picked >= worlds.size():
		return
	var w: Dictionary = worlds[picked]
	chosen.emit(int(w.seed), w.settings)


## Upright: the figure and the map over the list; wide: beside it. The map's frame as
## large as the figure's.
func layout(screen: Vector2) -> void:
	_body.vertical = UiStyle.portrait(screen)
	land.fit_to(stage.get_combined_minimum_size())


## One row per saved world: the test world first (developer mode), then the starred ones,
## then the rest, each part the one saved last first, then the demo world (developer mode).
func _fill() -> void:
	var was: Dictionary = worlds[picked] if picked >= 0 and picked < worlds.size() else {}
	Kit.clear(_rows)
	_bins.disarm()
	_picks.clear()
	var stars: Array = game.settings.favorite_worlds()
	var saved := WorldStore.list_worlds().filter(func(w: Dictionary) -> bool:
		return w.seed != WorldStore.TEST_SEED and w.seed != WorldStore.DEMO_SEED)
	var starred := saved.filter(func(w: Dictionary) -> bool: return w.dir.get_file() in stars)
	var rest := saved.filter(func(w: Dictionary) -> bool: return not w.dir.get_file() in stars)
	var dev: bool = game.settings.testing_unlocked
	worlds = (test_worlds() if dev else []) + starred + rest + (demo_worlds() if dev else [])
	if worlds.is_empty():
		var none := Kit.caption("[no_saved_worlds_yet]")
		none.custom_minimum_size = Vector2(ROW_WIDTH + 2 * (DELETE_WIDTH + 4), ROW_H)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Kit.text_room(none)
		_rows.add_child(none)
	for i in worlds.size():
		var w: Dictionary = worlds[i]
		var current := _is_current(w)
		var test: bool = w.seed == WorldStore.TEST_SEED
		var demo: bool = w.seed == WorldStore.DEMO_SEED
		var star: bool = not test and not demo and w.dir.get_file() in stars
		var row := Kit.row(4)
		_rows.add_child(row)
		var fav := Kit.icon_button("star" if star else "star_off",
			"[take_the_star_off]" if star else "[star_the_world]", _star.bind(w.dir, not star), DELETE_WIDTH)
		if test or demo:
			# The test world is first anyway, the demo world last.
			fav.disabled = true
			fav.icon = null
		row.add_child(fav)
		var served := _on_server(w)
		var when := "[on_the_server]" if served else ("[world_given_away]" if w.get("handed", false)
			else ago(w.saved, Time.get_datetime_string_from_system()))
		var pick := Kit.button(Lang.f("[seed_day]", [w.seed, start_or_kind(w.settings), w.day]) if when == ""
			else Lang.f("[seed_day_ago]", [w.seed, when, start_or_kind(w.settings), w.day]), _pick.bind(i), ROW_WIDTH, ROW_H)
		if test:
			pick.text = Lang.f("[test_world_day]", [w.day])
		elif demo:
			pick.text = Lang.f("[demo_world_day]", [w.day])
		if w.saved != "":
			pick.tooltip_text = Lang.f("[saved_played_min]", [Measure.stamp(w.saved), int(w.played / 60.0)])
		if current:
			pick.tooltip_text += "\n" + Lang.t("[this_world_is_being_played]")
		if not w.mods.is_empty():
			pick.tooltip_text += Lang.f("[mods]", [Mods.summary(Mods.expand(w.mods))])
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Every row as wide as the widest, its delete button at the same place.
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pick)
		_picks.append(pick)
		var del := Kit.icon_button("trash", "[delete_the_world_tap_twice]", Callable(), DELETE_WIDTH)
		if test or demo:
			del.tooltip_text = "[reset_the_test_world_tap]" if test else "[reset_the_demo_world_tap]"
			if w.dir == "":
				# Not made yet: nothing to reset.
				del.disabled = true
			else:
				_bins.guard(del, _reset.bind(w.settings, int(w.seed)))
		elif current or served:
			# The world being played stays.
			del.tooltip_text = "[this_world_is_being_played]"
			del.disabled = true
		elif star:
			# A favourite stays until its star is taken off.
			del.tooltip_text = "[take_the_star_off_to]"
			del.disabled = true
		else:
			_bins.guard(del, _delete.bind(w.dir))
		row.add_child(del)
	var shown := mini(maxi(worlds.size(), 1), VISIBLE_ROWS)
	# As wide as its rows and the bar's room (Kit.scroll), however many there are.
	_scroll.custom_minimum_size.y = shown * (ROW_H + 4) - 4
	# The same world picked again, else the one being played, else the first.
	var at := -1
	for i in worlds.size():
		if not was.is_empty() and worlds[i].dir == was.dir and worlds[i].seed == was.seed:
			at = i
	if at < 0:
		for i in worlds.size():
			if at < 0 and _is_current(worlds[i]):
				at = i
	picked = -1
	_pick(maxi(at, 0) if not worlds.is_empty() else -1)


## How long before `now` the world was saved last, in words ("[ago_today]", "[ago_hours]" ...);
## both are "YYYY-MM-DDTHH:MM:SS" in local time. "" when `saved` is not a time (a world not made yet).
static func ago(saved: String, now: String) -> String:
	if saved == "" or now == "":
		return ""
	return ago_unix(Time.get_unix_time_from_datetime_string(saved), Time.get_unix_time_from_datetime_string(now))


## How long before `at` time `then` was (both whole seconds), in words as `ago` says it.
static func ago_unix(then: int, at: int) -> String:
	if then <= 0 or at < then:
		return ""
	var minutes := int((at - then) / 60.0)
	if minutes < 1:
		return Lang.t("[ago_now]")
	if minutes < 60:
		return Lang.f("[ago_minutes]", [minutes])
	var days := int(floor(at / 86400.0) - floor(then / 86400.0))
	if days == 0:
		return Lang.f("[ago_hours]", [minutes / 60]) if minutes < 360 else Lang.t("[ago_today]")
	if days == 1:
		return Lang.t("[ago_yesterday]")
	if days < 7:
		return Lang.f("[ago_days]", [days])
	if days < 14:
		return Lang.t("[ago_last_week]")
	if days < 30:
		return Lang.f("[ago_weeks]", [days / 7])
	if days < 60:
		return Lang.t("[ago_last_month]")
	if days < 365:
		return Lang.f("[ago_months]", [days / 30])
	return Lang.t("[ago_long]")


## Whether world `w` is the one being played on this device.
func _is_current(w: Dictionary) -> bool:
	return w.seed == game.world_seed and w.settings == game.world_options and game.link.join_url == ""


## Whether world `w` is played by the server of one's own that runs apart from the game: it is entered through the server.
func _on_server(w: Dictionary) -> bool:
	var node: Node = game.link.apart()
	return node != null and node.plays(w.dir)


## Whether somebody else on this computer plays the world of folder `dir` (SaveGame.taken), said under the list.
func _played(dir: String) -> bool:
	var yes: bool = game.save.taken(dir)
	tell("[world_played_already]" if yes else "", false)
	return yes


## Picks world `i` (lit; -1: none): its character and its land shown. A second tap on the
## world picked plays it.
func _pick(i: int) -> void:
	if i == picked and i >= 0:
		play()
		return
	picked = i
	for j in _picks.size():
		if j == i:
			UiStyle.accent(_picks[j])
		else:
			UiStyle.plain(_picks[j])
	_play.disabled = i < 0
	_play.text = "[play_on_the_server]" if i >= 0 and _on_server(worlds[i]) else "[play]"
	if _hand != null:
		# The testing worlds are the game's own.
		_hand.disabled = i < 0 or int(worlds[i].seed) < 0
	var kept := WorldBackups.listed(worlds[i].dir).size() if i >= 0 and int(worlds[i].seed) >= 0 else 0
	_copies.disabled = i < 0 or int(worlds[i].seed) < 0
	_copies.text = Lang.f("[copies_d_dots]", [kept]) if kept > 0 else "[copies_dots]"
	_update.visible = i >= 0 and load(UPDATE_WORLD).old(worlds[i]) and not _on_server(worlds[i])
	_looks.visible = i >= 0
	if i < 0:
		land.clear()
		return
	var w: Dictionary = worlds[i]
	var record := WorldStore.read_json_at(w.dir + "/" + OwnPlayer.FILE) if w.dir != "" else {}
	SavedCharacter.dress(stage.preview, record)
	# The land round where it stood; a world never entered (the test world not made) round
	# its start, looked for; the demo world's land is its plan's seed's, round its start.
	var p: Variant = record.get("position")
	var bundles: Variant = w.mods if not w.mods.is_empty() else null
	var land_seed := int(w.seed)
	var land_settings: Dictionary = w.settings
	var start := Vector2i.ZERO
	if w.seed == WorldStore.DEMO_SEED:
		var plan: Dictionary = load(DEMO_WORLD).plan()
		land_seed = int(plan.get("seed", 1))
		land_settings = plan.get("settings", {})
		var at: Array = plan.get("spawn", [0, 0])
		start = Vector2i(int(at[0]), int(at[1]))
	if p is Array and p.size() == 3 and (p[0] is float or p[0] is int) and (p[2] is float or p[2] is int):
		var cell := Vector2i(floori(float(p[0]) / WorldData.CELL), floori(float(p[2]) / WorldData.CELL))
		land.seek = false
		land.show_land(land_seed, land_settings, bundles, cell, cell)
	elif w.seed == WorldStore.DEMO_SEED:
		land.seek = false
		land.show_land(land_seed, land_settings, bundles, start, start)
	else:
		land.seek = true
		land.show_land(land_seed, land_settings, bundles, Vector2i.ZERO)


## Stars world `dir` or takes its star off; the list made anew, the same world picked.
func _star(dir: String, on: bool) -> void:
	game.settings.set_favorite(dir, on)
	_fill()


## Deletes the world (on the trash's second tap); one played in another window of the game or by a server stays.
func _delete(dir: String) -> void:
	if not _played(dir):
		WorldStore.new(dir).erase()
		Journal.info("save", "world deleted: %s" % dir, true)
	_fill()
	fit.call_deferred()


## Forgets the test or demo world's save (Settings.reset_test_world), on the second tap.
func _reset(options: Dictionary, seed_value: int) -> void:
	Journal.info("save", "%s world reset" % ("demo" if seed_value == WorldStore.DEMO_SEED else "test"))
	tell("" if game.settings.reset_test_world(options, seed_value) else "[world_played_already]", false)
	_fill()
	fit.call_deferred()


## Up and down pick a world, Enter plays it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not worlds.is_empty():
		var k: int = event.physical_keycode
		if k == KEY_UP or k == KEY_DOWN:
			get_viewport().set_input_as_handled()
			_pick(clampi(picked + (1 if k == KEY_DOWN else -1), 0, worlds.size() - 1))
			if picked >= 0:
				_scroll.ensure_control_visible(_picks[picked])
			return
		if (k == KEY_ENTER or k == KEY_KP_ENTER) and not event.echo:
			get_viewport().set_input_as_handled()
			play()
			return
	super(event)


## The test world (slopes 1): its save where it has one, else a
## row to make it ("dir" empty, day 1). Their settings are the full set
## (LandLayout.SETTING_KEYS), as the game keeps a world's (SaveGame.choose_world).
static func test_worlds() -> Array:
	var saved := WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.seed == WorldStore.TEST_SEED)
	var out := []
	for slopes in [1]:
		var options := {}
		for k: String in LandLayout.SETTING_KEYS:
			options[k] = LandLayout.DEFAULT_SETTINGS[k]
		options.slopes = slopes
		var found := {}
		for w: Dictionary in saved:
			if int(w.settings.get("slopes", 0)) == slopes and found.is_empty():
				found = w
		if found.is_empty():
			found = {"dir": "", "seed": WorldStore.TEST_SEED, "settings": options, "mods": [], "day": 1, "saved": "",
				"played": 0.0}
		out.append(found)
	return out


## The demo world (DemoLand): its save where it has one, else a row to make it ("dir"
## empty, day 1) with the full default settings (its land is its plan's whatever they are).
static func demo_worlds() -> Array:
	for w: Dictionary in WorldStore.list_worlds():
		if w.seed == WorldStore.DEMO_SEED:
			return [w]
	var options := {}
	for k: String in LandLayout.SETTING_KEYS:
		options[k] = LandLayout.DEFAULT_SETTINGS[k]
	return [{"dir": "", "seed": WorldStore.DEMO_SEED, "settings": options, "mods": [], "day": 1, "saved": "",
		"played": 0.0}]


## What tells the world of `settings` in a list, small: the biome chosen to start in, else its kind.
static func start_or_kind(settings: Dictionary) -> String:
	var start := StartPage.title_for(int(settings.get("start", 0)))
	return WorldKinds.name_of(settings) if start == "" else Lang.t(start).to_lower()
