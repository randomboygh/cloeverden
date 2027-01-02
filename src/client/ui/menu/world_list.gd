extends "res://src/client/ui/kit/window.gd"
## «Мир» (decision 454), what «Одиночная игра» opens: who plays, a strip with «Сменить» (CharactersWindow), and two tabs.
## «Мои»: the saved worlds (WorldStore.list_worlds), a row each in two lines, its seed and when it was saved, and what the
## character who plays is there, the starred ones first, then the one saved last first. Tapping a row picks that world (lit);
## over the list (beside it on a wide screen) the character as it is THERE (FigureStage: its looks and clothes by the world's
## record of it, OwnCharacters), the map of the land round where it stood (LandMap, drawn by the generator as on «Новый»), its
## place a dot, and what it has in that world (WorldLife), or that it has not been there and who of the device's characters
## lives in it, each to be picked at once. «Играть» (or Enter, or a second tap on the row picked) plays the world picked
## (`chosen`); where the character would begin from nothing the button says so and a second tap does not do it.
## The star at a row's start marks the world a favourite (Settings.favorite_worlds): it goes to the top, and its trash button is
## greyed until the star is taken off. The square trash button at a row's end turns red on the first tap and deletes the world
## from the device on the second. The world being played cannot be deleted (its button is greyed). «В файл…» (WorldToFile),
## «Копии…» (CopiesWindow) and «Загрузить…», any file of the game's (LoadFile).
## In developer mode (Settings.testing_unlocked) the test world comes first (the one with slopes 1, shores 0) and the demo world
## last (DemoLand: a walled town and a castle on an island, its map the island round its start), saved or not; otherwise neither
## is shown. A test or demo world's trash button resets it instead: two taps forget its save, so it is laid out anew.
## «Новый» (NewWorld): the world to make (`made`), shown first while no world is saved.
## `for_server`: «Создать сервер» opens it for the world of the server to be made; then its button is «Дальше: сервер», which the
## server's own window follows (HostScreen), and a world of before is updated only from «Одиночная игра».
## The records are read a world a frame, the whole of the world picked in a thread where there are any. `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Ago := preload("res://src/client/common/ago.gd")
const WorldKinds := preload("res://src/client/ui/menu/world_kinds.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const CharacterRow := preload("res://src/client/ui/character/character_row.gd")
const WorldLife := preload("res://src/client/ui/character/world_life.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const LandMap := preload("res://src/client/ui/map/land_map.gd")
const StartPage := preload("res://src/client/ui/menu/start_page.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
## The windows over this one, compiled when first opened.
const WorldUpdate := preload("res://src/shared/game/world_update.gd")
const NEW_WORLD := "res://src/client/ui/menu/new_world.gd"
const SKILLS_FROM := "res://src/client/ui/character/skills_from.gd"
const CHARACTERS := "res://src/client/ui/character/characters_window.gd"
const WORLD_TO_FILE := "res://src/client/ui/menu/world_to_file.gd"
const HAND_WORLD := "res://src/client/ui/menu/hand_world.gd"
const LOAD_FILE := "res://src/client/ui/menu/load_file.gd"
const COPIES := "res://src/client/ui/menu/copies_window.gd"
const UPDATE_WORLD := "res://src/client/ui/menu/update_world.gd"
const CONTINUE_AS := "res://src/client/ui/character/continue_as.gd"
## The demo world's plan, compiled only when its row is picked (its seed, settings, start).
const DEMO_WORLD := "res://src/shared/world/demo_world.gd"

const ROW_H := 36
const ROWS_GAP := 4
## The trash and star buttons are square.
const DELETE_WIDTH := ROW_H
## Rows shown before the list scrolls, at most and at least.
const ROWS_MOST := 4
const ROWS_LEAST := 2
## Screen pixels a pixel of the figure, and the map's frame as large as its.
const FIGURE_PIXELS := 4
## Cells of the world a pixel of the map: closer than «Новый»'s, the land round one place.
const MAP_STEP := 8
## UI px: how tall what the character has in the world stands at least, as its facts and two rows of the bag, so the window
## keeps its size from world to world; and two lines of `_about`.
const LIFE_H := 168
const ABOUT_H := 24
## As many worlds are seen with «Загрузить…» in a row of its own, or it stands beside the other two.
const ROWS_WITH_LOAD := 3
## Seconds a world stays picked before the whole of it is read, and msec a frame its files are weighed.
const READ_AFTER := 0.15
const WEIGH_MS := 3
## The button's words where a server is made of the world.
const NEXT := "[next_the_server]"

signal chosen(seed_value: int, options: Dictionary)
## The world of the settings (Settings.world_seed, world_options) is to be made, `fresh` in the place of one saved
## (NewWorld.done), its character with what is `learned` (OwnPlayer.learned).
signal made(fresh: bool, learned: Dictionary)
## The world of a server to be made (`for_server`), as HostScreen takes it: a row of WorldStore.list_worlds, or one not made yet.
signal hosted(world: Dictionary)
signal cancelled
## The world of `seed_value` and `options` is to be updated (WorldUpdate.asked).
signal updated(seed_value: int, options: Dictionary)

var game
var for_server := false
var tab := 0
## How tall «Мои» stood last on an upright screen.
var _tall := 0.0
var _head: BoxContainer
## The strip's place, and every character of the device, the one who plays first (OwnCharacters.all).
var _strip: VBoxContainer
var all: Array = []
var _tabs: HBoxContainer
## «Мои»: its two parts, the left one scrolled on a wide screen.
var _mine: BoxContainer
var _left: VBoxContainer
var _left_scroll: ScrollContainer
var _right: VBoxContainer
## The figure and the map side by side, hidden with no world to show, and what the character has there.
var _looks: BoxContainer
var _life: WorldLife
## The world picked in a line: its day and season, kind, time played and how large it is.
var _about: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
var stage: FigureStage
var land: LandMap
var _play: Button
## «В файл…», null where there are no files to give (SavesFile.can_use), «Загрузить…» and the row they stand in.
var _hand: Button = null
var _load: Button = null
var _files: HBoxContainer
## «Копии (3)…» of the world picked.
var _copies: Button
## «Обновить мир…», shown for a world of the land before the one made now (UpdateWorld.old).
var _update: Button
## What came of a file taken in, or why a world is not given away or deleted.
var _told: Label
## The worlds listed (as list_worlds gives them), the row of each, the record each has of the character who plays (null till
## it is read), and the one picked.
var worlds: Array = []
## No world is saved on the device, not even one of the developer mode's.
var _none_saved := false
var _picks: Array[Button] = []
var _records: Array = []
var picked := -1
## «Новый», made when first shown (NewWorld).
var page: Control = null
## The trash buttons: two taps each.
var _bins := TwoTap.new()
## The world picked as its folder says, read and weighed after the pick, {} for one not saved yet: {"dir", "wait" seconds till it
## is read, "task" of the thread (-1: none), "got" {"meta"} once "read", "files" left to weigh once they are listed, "bytes", "known" all}.
var _whole := {}


func _init(g, server := false) -> void:
	game = g
	for_server = server


func _ready() -> void:
	build("[world]", 8, Kit.WIDTH)
	_head = BoxContainer.new()
	_head.add_theme_constant_override("separation", 8)
	box.add_child(_head)
	_strip = Kit.column(0)
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.size_flags_stretch_ratio = 1.0
	_head.add_child(_strip)
	_tabs = TabRow.tabs([["[my_ones]", "", show_tab.bind(0)], ["[new_one]", "", show_tab.bind(1)]], Kit.BUTTON_H)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(_tabs)
	NewsMarks.paint(_tabs.get_child(1), "new", "dot")
	_make_mine()
	_fill_strip()
	_fill()
	if for_server and game.link.host_error != "":
		# One that was to start by itself did not (ServerLink.show_apart_failed).
		tell(game.link.host_error, false)
		game.link.host_error = ""
	if WorldUpdate.failed != "":
		tell(WorldUpdate.failed, false)
		WorldUpdate.failed = ""
	# The worlds of the developer mode stand on «Мои» before they are ever played.
	show_tab(1 if worlds.is_empty() or _none_saved else 0)
	show_fitted()


func back() -> void:
	if tab == 1 and page != null and page.back():
		return
	close()


func close() -> void:
	if page != null:
		# Before the menu lights the way to it anew.
		page.leave()
	cancelled.emit()


## Shows tab `i`: 0 «Мои», 1 «Новый».
func show_tab(i: int) -> void:
	if i == 0 and page != null:
		page.leave()
	elif i == 1 and page == null:
		_make_page()
	tab = i
	for j in 2:
		TabRow.light(_tabs.get_child(j), j == i)
	_mine.visible = i == 0
	if page != null:
		page.visible = i == 1
		# An inner page of «Новый» left by the tabs is not where the window opens it again.
		while i == 0 and page.back():
			pass
	show_arrow(false)
	if is_inside_tree():
		fit()


# --- Who plays ------------------------------------------------------------------------------------

func _fill_strip() -> void:
	all = OwnCharacters.all(game.link.own_keys())
	Kit.clear(_strip)
	_strip.add_child(CharacterRow.strip(OwnCharacters.bare(all[0]), OwnCharacters.name_of(all[0]), Lang.t("[your_character]"), "[change_who_plays]",
		change))


## «Сменить» (CharactersWindow).
func change() -> void:
	var w: Control = load(CHARACTERS).new(game)
	w.closed.connect(func(again: bool) -> void:
		_uncover(w)
		character_came(again))
	_cover(w)


## Another character plays from now on, or this one in other looks; `again`: the game has to start again for it.
func character_came(again: bool) -> void:
	if again:
		start_again()
		return
	_fill_strip()
	_fill()
	if page != null:
		page.named(OwnCharacters.name_of(all[0]))


## «Выбрать» at one of those who live in the world picked: character `at` plays from now on.
func _take(at: int) -> void:
	if game.link.on_server():
		tell("[leave_the_server_first]", false)
		return
	character_came(game.save.change_player(func() -> bool: return PlayerCode.go_back(at, all[0].name)))


# --- «Новый» --------------------------------------------------------------------------------------

func _make_page() -> void:
	page = load(NEW_WORLD).new(game)
	page.who = OwnCharacters.name_of(all[0])
	if for_server:
		page.finish = NEXT
	page.done.connect(func(fresh: bool) -> void:
		if for_server:
			hosted.emit({"dir": "", "seed": int(game.settings.value("world_seed")), "settings": game.settings.world_options(),
				"mods": game.settings.world_mods(), "day": 0, "new": true, "fresh": fresh, "learned": page.learned})
		else:
			made.emit(fresh, page.learned))
	page.paged.connect(show_arrow)
	page.refit.connect(func() -> void:
		if is_inside_tree() and tab == 1:
			fit())
	page.skills_asked.connect(_ask_skills)
	box.add_child(page)


## «С навыками…»: of which world of the character's (SkillsFrom).
func _ask_skills() -> void:
	var w: Control = load(SKILLS_FROM).new(all)
	w.closed.connect(func() -> void: _uncover(w))
	w.picked.connect(func(learned: Dictionary, total: int) -> void:
		_uncover(w)
		page.begin_with(learned, total))
	_cover(w)


# --- «Мои» ----------------------------------------------------------------------------------------

func _make_mine() -> void:
	_mine = BoxContainer.new()
	box.add_child(_mine)
	_left = Kit.column(8)
	_left_scroll = Kit.scroll(_left, false)
	_right = Kit.column(8)
	for half: Control in [_left_scroll, _right]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.size_flags_stretch_ratio = 1.0
		_mine.add_child(half)
	_looks = Kit.row(8)
	_looks.alignment = BoxContainer.ALIGNMENT_CENTER
	_left.add_child(_looks)
	stage = FigureStage.new()
	stage.preview.set_pixels(FIGURE_PIXELS)
	_looks.add_child(stage)
	land = LandMap.new()
	land.step = MAP_STEP
	land.seek = false
	land.tip = "[the_land_round_your_character]"
	_looks.add_child(land)
	_life = WorldLife.new()
	_life.custom_minimum_size.y = LIFE_H
	_life.picked.connect(_take)
	_left.add_child(_life)
	_about = Kit.note("")
	_about.custom_minimum_size.y = ABOUT_H
	_right.add_child(_about)
	_rows = Kit.column(ROWS_GAP)
	# A finger dragged over the world buttons scrolls them too.
	_scroll = Kit.scroll(_rows, false)
	_right.add_child(_scroll)
	_told = Kit.note("", 0.0, UiStyle.GOOD)
	_told.visible = false
	_right.add_child(_told)
	_update = Kit.button("[update_world_dots]", update)
	_update.tooltip_text = "[update_world_tip]"
	_update.visible = false
	_right.add_child(_update)
	_file_buttons()
	_play = Kit.accent_button("[play]", play, 0, ROW_H)
	_right.add_child(_play)


## «В файл…» and «Копии…» of the world picked, and «Загрузить…», any file of the game's (LoadFile).
func _file_buttons() -> void:
	_files = Kit.row(6)
	_right.add_child(_files)
	_copies = Kit.button("[copies_dots]", show_copies)
	_copies.tooltip_text = "[copies_tip]"
	NewsMarks.watch(_copies, "worlds/copies")
	if SavesFile.can_use():
		_hand = Kit.button("[to_a_file_dots]", to_file)
		_hand.tooltip_text = "[to_a_file_tip]"
		NewsMarks.watch(_hand, "worlds/hand")
		_files.add_child(_hand)
		_load = Kit.button("[load_dots]", from_file)
		_load.tooltip_text = "[load_tip]"
		_right.add_child(NewsMarks.watch(_load, "worlds/from_file"))
	_files.add_child(_copies)
	for b: Button in [_hand, _copies, _load]:
		if b != null:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_stretch_ratio = 1.0


## «Загрузить…» in the row of the other two (`on`), where the window is short of room, or under them.
func _one_row(on: bool) -> void:
	var to: Control = _files if on else _right
	if _load == null or _load.get_parent() == to:
		return
	_load.reparent(to, false)
	if not on:
		_right.move_child(_load, _files.get_index() + 1)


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


## «Мир в файл» (WorldToFile) of the world picked: for the player's own, or for another (`hand`).
func to_file() -> void:
	var w: Dictionary = worlds[picked]
	if _played(w.dir):
		return
	var window: Control = load(WORLD_TO_FILE).new(game, w)
	window.closed.connect(func() -> void: _uncover(window))
	window.for_friend.connect(func() -> void:
		_uncover(window)
		hand())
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
	var two := OwnPlayer.look(w.dir, game.link.own_keys(), game.link.other_keys())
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


## The game starts again from the menu, with this window open at the world picked: what it had begun with is not that any more.
func start_again() -> void:
	game.menu.back_to = "host" if for_server else "worlds"
	game.menu.back_world = worlds[picked].dir if picked >= 0 else ""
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


## Plays the world picked.
func play() -> void:
	if picked < 0 or picked >= worlds.size():
		return
	var w: Dictionary = worlds[picked]
	if for_server:
		hosted.emit(w)
	else:
		chosen.emit(int(w.seed), w.settings)


## Upright: the figure, the map and what the character has there over the list; on a screen with room for two parts beside it,
## scrolled, the strip of who plays beside the tabs. The map's frame as large as the figure's. As many worlds as there is room
## for: upright the window may stand taller than the others' two thirds of the screen (the look the owner approved 2027-01-02),
## and «Новый» as tall as «Мои» stood.
func layout(screen: Vector2) -> void:
	var double := Kit.double_fits(screen, MARGIN)
	box.custom_minimum_size.x = Kit.WIDTH_DOUBLE if double else Kit.WIDTH
	for two: BoxContainer in [_head, _mine]:
		two.vertical = not double
		two.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else 8)
	if tab == 1:
		page.lay(Vector2(screen.x, maxf(screen.y, _tall + 2 * MARGIN)), 2 * MARGIN + panel.get_combined_minimum_size().y - page.get_combined_minimum_size().y)
		return
	land.fit_to(stage.get_combined_minimum_size())
	_left_scroll.visible = picked >= 0
	_left_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if double else ScrollContainer.SCROLL_MODE_DISABLED
	_left_scroll.custom_minimum_size.y = 0.0
	_one_row(double)
	var room: float = (screen.y if double else get_parent().size.y / drawn) - 2 * MARGIN
	var most := clampi(worlds.size(), 1, ROWS_MOST)
	for note: Label in [_about, _told]:
		# At once: how tall it is goes by it.
		note.size.x = Kit.ROW
	if not double:
		_see_rows(mini(most, ROWS_WITH_LOAD))
		if panel.get_combined_minimum_size().y > room:
			_one_row(true)
		for n in range(most, ROWS_LEAST - 1, -1):
			_see_rows(n)
			if panel.get_combined_minimum_size().y <= room:
				break
		_tall = minf(panel.get_combined_minimum_size().y, room)
		return
	_tall = 0.0
	_see_rows(mini(most, ROWS_LEAST))
	var least := _right.get_combined_minimum_size().y
	var body := least + (most - mini(most, ROWS_LEAST)) * (ROW_H + ROWS_GAP)
	if picked >= 0:
		body = maxf(body, _left.get_combined_minimum_size().y)
	body = clampf(body, least, maxf(least, room - (panel.get_combined_minimum_size().y - _mine.get_combined_minimum_size().y)))
	_left_scroll.custom_minimum_size.y = body
	_scroll.custom_minimum_size.y += body - least


## The list is `n` rows tall.
func _see_rows(n: int) -> void:
	_scroll.custom_minimum_size.y = n * (ROW_H + ROWS_GAP) - ROWS_GAP


## One row per saved world: the test world first (developer mode), then the starred ones,
## then the rest, each part the one saved last first, then the demo world (developer mode).
func _fill() -> void:
	var was: Dictionary = worlds[picked] if picked >= 0 and picked < worlds.size() else {"dir": game.menu.back_world if game.menu != null else ""}
	if game.menu != null:
		game.menu.back_world = ""
	Kit.clear(_rows)
	_bins.disarm()
	_picks.clear()
	_records.clear()
	var stars: Array = game.settings.favorite_worlds()
	var saved := WorldStore.list_worlds()
	_none_saved = saved.is_empty()
	saved = saved.filter(func(w: Dictionary) -> bool:
		return w.seed != WorldStore.TEST_SEED and w.seed != WorldStore.DEMO_SEED)
	var starred := saved.filter(func(w: Dictionary) -> bool: return w.dir.get_file() in stars)
	var rest := saved.filter(func(w: Dictionary) -> bool: return not w.dir.get_file() in stars)
	var dev: bool = game.settings.testing_unlocked
	worlds = (test_worlds() if dev else []) + starred + rest + (demo_worlds() if dev else [])
	if worlds.is_empty():
		var none := Kit.caption("[no_saved_worlds_yet]")
		none.custom_minimum_size.y = ROW_H
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Kit.text_room(none)
		_rows.add_child(none)
	for i in worlds.size():
		_records.append(null)
		_add_row(i, worlds[i].dir.get_file() in stars)
	# The same world picked again, else the one being played, else the first.
	var at := -1
	for i in worlds.size():
		if was.dir != "" and worlds[i].dir == was.dir or was.has("seed") and was.dir == "" and worlds[i].seed == was.seed:
			at = i
	if at < 0:
		for i in worlds.size():
			if at < 0 and _is_current(worlds[i]):
				at = i
	picked = -1
	_pick(maxi(at, 0) if not worlds.is_empty() else -1)


## The row of world `i`, `star`: one of the favourites.
func _add_row(i: int, star: bool) -> void:
	var w: Dictionary = worlds[i]
	var test: bool = w.seed == WorldStore.TEST_SEED
	var demo: bool = w.seed == WorldStore.DEMO_SEED
	var row := Kit.row(4)
	_rows.add_child(row)
	star = star and not test and not demo
	var fav := Kit.icon_button("star" if star else "star_off",
		"[take_the_star_off]" if star else "[star_the_world]", _star.bind(w.dir, not star), DELETE_WIDTH)
	if test or demo:
		# The test world is first anyway, the demo world last.
		fav.disabled = true
		fav.icon = null
	row.add_child(fav)
	var pick := Kit.button("", _pick.bind(i), 0, ROW_H)
	pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pick.clip_text = true
	pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if w.saved != "":
		pick.tooltip_text = Lang.f("[saved_played_min]", [Measure.stamp(w.saved), int(w.played / 60.0)])
	if _is_current(w):
		pick.tooltip_text += "\n" + Lang.t("[this_world_is_being_played]")
	if not w.mods.is_empty():
		pick.tooltip_text += Lang.f("[mods]", [Mods.summary(Mods.expand(w.mods))])
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Every row as wide as the list, its delete button at the same place.
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pick)
	_picks.append(pick)
	_name_row(i)
	var del := Kit.icon_button("trash", "[delete_the_world_tap_twice]", Callable(), DELETE_WIDTH)
	if test or demo:
		del.tooltip_text = "[reset_the_test_world_tap]" if test else "[reset_the_demo_world_tap]"
		if w.dir == "":
			# Not made yet: nothing to reset.
			del.disabled = true
		else:
			_bins.guard(del, _reset.bind(w.settings, int(w.seed)))
	elif _is_current(w) or _on_server(w):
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


## The words of row `i`: the world and when it was played, and under it what the character is there once that is read.
func _name_row(i: int) -> void:
	var w: Dictionary = worlds[i]
	var words: String = Lang.f("[seed]", [w.seed])
	if int(w.seed) < 0:
		words = Lang.t("[test_world]" if w.seed == WorldStore.TEST_SEED else "[demo_world]")
	var when := Lang.t("[on_the_server]") if _on_server(w) else (Lang.t("[world_given_away]") if w.get("handed", false)
		else Ago.text(w.saved, Time.get_datetime_string_from_system()))
	var name := OwnCharacters.name_of(all[0])
	var life := " "
	if _records[i] != null:
		life = Lang.f("[s_is_here_first]", [name]) if _records[i].is_empty() \
			else "%s: %s" % [name, WorldLife.told_of(_records[i], _now_of(w))]
	_picks[i].text = "%s%s\n%s" % [words, " · " + when if when != "" else "", life]


## The moment of world `w` (Clock.now) as the list of worlds knows it: its day.
static func _now_of(w: Dictionary) -> float:
	return float(w.day) + 0.999


## What the character who plays is in world `i`: its record there (OwnCharacters.record_in), read once.
func _record(i: int) -> Dictionary:
	if _records[i] == null:
		_records[i] = OwnCharacters.record_in(worlds[i].dir, all[0], all)
		_name_row(i)
	return _records[i]


## A row's record a frame, then the whole of the world picked: its world.json, and how much room it takes.
func _process(delta: float) -> void:
	var at := _records.find(null)
	if at >= 0:
		_record(at)
	elif not _whole.is_empty() and not _whole.known and is_visible_in_tree():
		_read_whole(delta)


func _read_whole(delta: float) -> void:
	if not _whole.read:
		_whole.wait -= delta
		if _whole.task >= 0:
			if not WorkerThreadPool.is_task_completed(_whole.task):
				return
			_end_task()
		elif _whole.wait > 0.0:
			return
		elif TableLock.threads():
			_whole.task = WorkerThreadPool.add_task(_read_meta.bind(_whole.dir, _whole.got), false, "a world read for its row")
			return
		else:
			_read_meta(_whole.dir, _whole.got)
		_whole.read = true
		_show_life()
		_tell_about()
		return
	if not _whole.has("files"):
		_whole.files = _files_in(_whole.dir)
	var began := Time.get_ticks_msec()
	while not _whole.files.is_empty() and Time.get_ticks_msec() - began < WEIGH_MS:
		_whole.bytes += maxi(FileAccess.get_size(_whole.files[-1]), 0)
		_whole.files.resize(_whole.files.size() - 1)
	if _whole.files.is_empty():
		_whole.known = true
		_tell_about()


## The world.json of folder `dir` into `got`.
static func _read_meta(dir: String, got: Dictionary) -> void:
	got.meta = WorldStore.read_world(dir).meta


func _end_task() -> void:
	if int(_whole.get("task", -1)) >= 0:
		WorkerThreadPool.wait_for_task_completion(_whole.task)
		_whole.task = -1


func _exit_tree() -> void:
	_end_task()


## Every file under folder `dir`.
static func _files_in(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files_in(dir + "/" + d))
	return out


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


## Picks world `i` (lit; -1: none): what the character who plays is there and its land shown. A second tap on the
## world picked plays it, where they have been before.
func _pick(i: int) -> void:
	if i == picked and i >= 0:
		if not _record(i).is_empty():
			play()
		return
	picked = i
	for j in _picks.size():
		if j == i:
			UiStyle.accent(_picks[j])
		else:
			UiStyle.plain(_picks[j])
	_play.disabled = i < 0
	if _hand != null:
		# The testing worlds are the game's own.
		_hand.disabled = i < 0 or int(worlds[i].seed) < 0
	var kept := WorldBackups.listed(worlds[i].dir).size() if i >= 0 and int(worlds[i].seed) >= 0 else 0
	_copies.disabled = i < 0 or int(worlds[i].seed) < 0
	_copies.text = Lang.f("[copies_d_dots]", [kept]) if kept > 0 else "[copies_dots]"
	_update.visible = i >= 0 and not for_server and load(UPDATE_WORLD).old(worlds[i]) and not _on_server(worlds[i])
	_about.visible = i >= 0
	_end_task()
	_whole = {}
	if i < 0:
		land.clear()
		return
	var w: Dictionary = worlds[i]
	if w.dir != "":
		_whole = {"dir": w.dir, "wait": READ_AFTER, "task": -1, "got": {}, "read": false, "bytes": 0, "known": false}
	var record := _record(i)
	SavedCharacter.dress(stage.preview, record if not record.is_empty() else OwnCharacters.bare(all[0]))
	_play.text = NEXT if for_server else "[play_on_the_server]" if _on_server(w) else ("[play]" if not record.is_empty() else "[begin_here_from_scratch]")
	_show_life()
	_tell_about()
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


## What the character has in the world picked (WorldLife), or who lives there instead of them.
func _show_life() -> void:
	var w: Dictionary = worlds[picked]
	var record := _record(picked)
	if record.is_empty():
		_life.show_first(all[0], OwnCharacters.living(w.dir, all, all[0]) if w.dir != "" else [], _now_of(w))
	else:
		_life.show_life(all[0], record, _whole.got.get("meta", {}) if not _whole.is_empty() else {}, _now_of(w))


## The world picked in a line: «Мир: день 41, осень · горы · 26 ч игры · 24 МБ», each part as soon as it is known.
func _tell_about() -> void:
	var w: Dictionary = worlds[picked]
	var meta: Dictionary = _whole.got.get("meta", {}) if not _whole.is_empty() else {}
	var sky: Variant = meta.get("sky")
	var season := Lang.t(Clock.SEASONS[posmod(int(sky.season), 4)]).to_lower() if sky is Dictionary and sky.get("season") is float else ""
	var parts := PackedStringArray([Lang.f("[the_world_day_d_s]", [w.day, season]) if season != "" else Lang.f("[the_world_day_d]", [w.day])])
	if int(w.seed) >= 0:
		parts.append(start_or_kind(w.settings))
	if w.played >= 60.0:
		parts.append(Lang.f("[s_of_play]", [Ago.span(w.played)]))
	if not _whole.is_empty() and _whole.known:
		parts.append(Lang.f("[world_file_mb]", ["%.*f" % [0 if _whole.bytes >= 10485760 else 1, maxf(_whole.bytes / 1048576.0, 0.1)]]))
	_about.text = " · ".join(parts)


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


## Up and down pick a world, Enter plays it; on «Новый» the keys are its own (NewWorld.key).
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		var took := false
		if tab == 1:
			took = page.key(event)
		elif worlds.is_empty():
			pass
		elif k == KEY_UP or k == KEY_DOWN:
			took = true
			var to := clampi(picked + (1 if k == KEY_DOWN else -1), 0, worlds.size() - 1)
			if to != picked:
				_pick(to)
			_scroll.ensure_control_visible(_picks[picked])
		elif (k == KEY_ENTER or k == KEY_KP_ENTER) and not event.echo:
			took = true
			play()
		if took:
			get_viewport().set_input_as_handled()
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
