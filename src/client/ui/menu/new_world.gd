extends VBoxContainer
## The world to make: the tab «Новый» of «Мир» (WorldList) and «Новый мир…» of «Создать сервер» (WorldSetup). How the character
## who plays begins there («С нуля», or «С навыками…» of one of their worlds: SkillsFrom; not with `plain`), the seed (typed in
## or rolled with the dice), a kind of world that sets the rest at once, and the settings of WorldGen one by one
## as rows "name ‹ value ›" like the settings window, with a map of the land round the
## start (the middle of the world till it is found) drawn a few rows a frame as the choice
## changes, the start a dot on it, and under it what lies near the start (StartLine).
## The map is in a frame as large as the character's of «Персонаж» (FigureStage), with four arrows at its sides that move it
## 2/3 of its size that way: the part still in sight is moved, only the new strip is drawn. The row «Старт» opens a page of
## the biomes a world may start in that the player has been in, with their pictures (StartPage): the one picked is
## shown by the map and the line at once, a note says when it has no place fit for a start (the world
## starts on a meadow then). The first time, the maps of the worlds played before the game kept the biomes are
## looked through for them while the page is open (MapBiomes). The mods of the new world
## are a page of their own, opened from the row «Моды», with a page per mod of several
## bundles, each left with "Назад" (or Escape). "Создать мир" (or Enter) keeps the choice in Settings and says `done`.
## The window it stands in lays it out (`lay`), shows the arrow back of its pages (`paged`) and gives it the keys (`key`).
## `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldKinds := preload("res://src/client/ui/menu/world_kinds.gd")
## By path: only the mods page needs it (ui_test START_LINES).
const MOD_GOES := "res://src/client/ui/menu/mod_goes.gd"
const WorldStore := preload("res://src/shared/world/world_store.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const LandMap := preload("res://src/client/ui/map/land_map.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const StartLine := preload("res://src/client/ui/menu/start_line.gd")
const StartPage := preload("res://src/client/ui/menu/start_page.gd")
const MapBiomes := preload("res://src/client/ui/map/map_biomes.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")

const VALUE_WIDTH := 84
const ARROW := 32
## The names of the rows, as wide on every page (the mods' are the longest), so the
## panel keeps its size from page to page: what the value and arrows leave of a window's
## row (Kit.ROW).
const NAME_WIDTH := Kit.ROW - VALUE_WIDTH - 2 * ARROW - 3 * 2
## The map: cells per pixel of it (LandMap).
const MAP_STEP := 32
## Screen pixels a pixel of the figure the map's frame would hold, in «Мир», where the strip of the character takes its room.
const MAP_PIXELS := 5
const LEVELS := ["[few]", "[medium_amount]", "[many]"]
## The rows as novelty marks (NewsMarks), the way to them «Одиночная игра» of the main menu and the tab «Новый»; the row «Старт».
const NEWS := "new"
const NEWS_START := NEWS + "/start"
## The land's amounts are scales: they stop at their ends, the arrow there off.
const STOP := {"stop": true}
const KINDS := WorldKinds.KINDS
const OPTIONS := WorldKinds.OPTIONS

## `fresh`: a world of this seed and these settings was saved, and the player chose to
## make it anew (with the mods chosen now) in its place.
signal done(fresh: bool)
## «С навыками…» was pressed: of which world, the window asks (begin_with).
signal skills_asked
## The page asks for other room: its window is to be fitted again.
signal refit
## A page of its own is open over the world's rows (`on`): «Назад» leads back to them.
signal paged(on: bool)

var game
## The rows of the page shown (ChoiceRows of the kit).
var _choices := ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
## The page of rows shown: "world" (the seed and the land), "start" (the biomes to start in),
## "mods" or "mod:<id>" (its bundles).
var _page := "world"
var _box: BoxContainer
## What stands over the rows, beside them on a wide screen: how the character begins and the map; and the rows with what is
## under them.
var _over: VBoxContainer
var _under: VBoxContainer
var _list: VBoxContainer
## The rows scroll when the panel is taller than the screen (a phone in landscape).
var _scroll: ScrollContainer
## Which of the marked rows the player saw (_paint_news).
var _sight: ListSight
var _seed: LineEdit
## The map (LandMap) of the land round the middle of the world, the start a dot on it,
## in a frame as large as the figure's of «Персонаж» (layout), centred in its room.
var _map_room: CenterContainer
var land: LandMap
## What lies near the start, under the map, and the note that the biome chosen has no place fit for one.
var _near: StartLine
var _missed_note: Label
## The biomes of the page «Старт» while it is shown, and the biome's name in the row «Старт».
var _starts: StartPage = null
var _start_name: Label = null
## The maps of the worlds played before, looked through for biomes, and the start the map is drawn for.
var _maps := MapBiomes.new()
var _start_drawn := 0
## The starts «Случайный биом» has had since it was pressed, until one with a place fit for a start came up.
var _rolled: Array[int] = []
var _start_button: Button
## Asks a second tap of «Создать мир» when it would make a saved world anew.
var _replace := TwoTap.new()
## Says that a world of this seed and these settings is saved, and what «Создать мир» does to it.
var _saved_note: Label
## Whether that world is saved.
var _saved := false
var _shown := false
## The height of the world's rows, the first page's: every page is given it (the
## longer ones scroll), so the panel does not change size from page to page.
var _rows_height := 0.0
## The words of the button that makes the world: «Создать мир», or what the window does with it («Выбрать этот мир» for a
## server, HostScreen); and whether the world is made with no word of how the character begins. Set before it is shown.
var finish := "[create_a_world]"
var plain := false
## What the character who plays takes along (OwnPlayer.learned), {} for nothing, and the row that says so.
var learned := {}
var _begins: HBoxContainer = null
var _how: Label
## Who the character is called (OwnCharacters.name_of), set before it is shown.
var who := ""


func _init(g) -> void:
	game = g


func _ready() -> void:
	_box = BoxContainer.new()
	add_child(_box)
	_over = Kit.column(8)
	_box.add_child(_over)
	if not plain:
		_begin_row()
	_map_room = CenterContainer.new()
	_over.add_child(_map_room)
	var map_column := Kit.column(6)
	_map_room.add_child(map_column)
	land = LandMap.new()
	land.step = MAP_STEP
	land.start_changed.connect(_show_near)
	map_column.add_child(land)
	_near = StartLine.new()
	map_column.add_child(_near)
	_list = Kit.column(4)
	# Inset as the settings' rows (the kit's rule): BAR_GAP from the frame's sides.
	_scroll = Kit.scroll(_list)
	_sight = ListSight.new(_scroll)
	_under = Kit.column(8)
	_box.add_child(_under)
	_under.add_child(_scroll)
	if not plain:
		# The halves of its window, as its other tab has them.
		for half: Control in [_over, _under]:
			half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			half.size_flags_stretch_ratio = 1.0
	_choices.scroll = _scroll
	_choices.stepped.connect(_on_stepped)
	_build_rows()
	_choices.set_focus(1)
	_missed_note = Kit.note("", 0.0, UiStyle.DANGER)
	_missed_note.visible = false
	_under.add_child(_missed_note)
	_saved_note = Kit.note("[a_world_with_this_seed]", 0.0, UiStyle.DANGER)
	_saved_note.visible = false
	_under.add_child(_saved_note)
	_start_button = Kit.accent_button(finish, _start, 0, 36)
	_under.add_child(_start_button)
	_restart_map(true)
	_light_arrow()
	_paint_news()


## The novelty marks (NewsMarks): the world's rows lit. Those the player saw go out once the page is left (NewsMarks.saw).
func _paint_news() -> void:
	if _page == "world":
		NewsMarks.paint_page(_choices.boxes(), NEWS, _sight)


## Fills the list with the rows of `_page`: the seed, the kind of world and the land's
## settings with the row «Моды» last, or the mods, or the bundles of one mod.
func _build_rows() -> void:
	Kit.clear(_list)
	_choices.clear()
	_starts = null
	var s = game.settings
	if _page == "start":
		_starts = StartPage.new()
		_starts.fill(StartPage.biomes_of(s.world_mods()), KnownBiomes.start(s), not _maps.done())
		_starts.picked.connect(func(number: int) -> void:
			_rolled.clear()
			_pick_start(number))
		_starts.rolled.connect(func() -> void:
			_rolled.assign([KnownBiomes.start(s)])
			_roll_start())
		_list.add_child(_starts)
		return
	if _page != "world":
		_mod_rows(s)
		_choices.refresh()
		return
	_seed_row()
	_start_row()
	# "Свой" is what the rows below make, not a choice of its own.
	_add_row("[world_type]", KINDS.map(func(k: Array) -> String: return k[0]) + ["[custom]"],
		_kind, func(i: int) -> void:
			if i < KINDS.size():
				for j in OPTIONS.size():
					s.values["world_" + OPTIONS[j]] = KINDS[i][1][j]
				s.save(), {"skip": KINDS.size()})
	_add_row("[continents]", ["[small_continents]", "[medium_continents]", "[huge]"], _getter("size"), _setter("size"), STOP)
	_add_row("[water]", LEVELS, _getter("water"), _setter("water"), STOP)
	_add_row("[mountains]", LEVELS, _getter("mountains"), _setter("mountains"), STOP)
	_add_row("[rivers_and_lakes]", LEVELS, _getter("rivers"), _setter("rivers"), STOP)
	_add_row("[biomes]", ["[small_biomes]", "[normal_biomes]", "[large_biomes]"], _getter("biomes"), _setter("biomes"), STOP)
	_add_row("[caves]", LEVELS, _getter("caves"), _setter("caves"), STOP)
	# Buildings outside anyone's land decay where nobody comes (Decay.on); kept by the world.
	_add_row("[building_decay]", ["[off]", "[on]"], _getter("decay"), _setter("decay"))
	_mods_row()
	_choices.refresh()


## The rows of the mods page, one per mod besides the base game («выкл», «вкл» or how
## many of its bundles are on, with a button to its page when it has several), or of a
## mod's page, one per bundle (under one left out for want of another, which, and what
## that one wants in turn: _why_line), each with how many others go out with it (ModGoes).
## A world is made with what is switched on and keeps it (a saved world's set cannot change here).
func _mod_rows(s) -> void:
	var state: Dictionary = Mods.resolve(s.world_mods_on())
	var on: Array = state.order
	var goes = load(MOD_GOES).new(on, state.dropped)
	if _page == "mods":
		for mod: String in Mods.available():
			if mod != "core":
				_whole_mod_row(s, mod, on, Mods.bundles(mod).size() > 1, goes.named(Mods.mod_title(mod), Mods.bundles(mod)))
		goes.pale(_choices.rows)
		return
	var mod := _page.trim_prefix("mod:")
	# First the mod as a whole, as on the mods page: it switches all its bundles.
	_whole_mod_row(s, mod, on, false, goes.named(Mods.mod_title(mod), Mods.bundles(mod)))
	# The bundles by their names, so the player reads a list, not the folders' order.
	var bundles: Array = Mods.bundles(mod).duplicate()
	bundles.sort_custom(func(a: String, b: String) -> bool: return Mods.title(a).naturalnocasecmp_to(Mods.title(b)) < 0)
	for bundle: String in bundles:
		var b := bundle
		_add_row(goes.named(Mods.title(bundle), [bundle]), ["[off]", "[on]"],
			func() -> int: return 1 if b in on else 0,
			func(i: int) -> void: s.set_world_mod(b, i == 1), {"direct": true})
		_why_line(Mods.why(bundle, state.dropped))
	goes.pale(_choices.rows)


## The row of mod `mod` as a whole: on when all its bundles are (of those switched on,
## `on`), "2 из 6" when some are; its switch turns all of them on or off; with `open`, a
## button opens its page of bundles; `name` is the row's.
func _whole_mod_row(s, mod: String, on: Array, open: bool, name: String) -> void:
	var mine: Array = Mods.bundles(mod)
	var lit: int = mine.filter(func(b: String) -> bool: return b in on).size()
	var opts := {"direct": true,
		"show": Lang.f("[of_n2]", [lit, mine.size()]) if lit > 0 and lit < mine.size() else ""}
	if open:
		opts.open = _show_page.bind("mod:" + mod)
	_add_row(name, ["[off]", "[on]"],
		func() -> int: return 1 if lit == mine.size() else 0,
		func(i: int) -> void: s.set_world_mod(mod, i == 1), opts)


## A line under the row of a bundle left out for want of another: what it needs, and what
## that one needs in turn, to the one switched off («нужен «Дерево», а ему «Волокно»»).
func _why_line(chain: Array) -> void:
	if chain.is_empty():
		return
	var parts: PackedStringArray = []
	for need: String in chain:
		parts.append(Lang.f("[needs]" if parts.is_empty() else "[and_it_needs]", [Mods.title(need)]))
	var label := UiStyle.label(", ".join(parts), UiStyle.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Indented, and further from the next row than from its own.
	var box := MarginContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("margin_left", 12)
	box.add_theme_constant_override("margin_bottom", 10)
	box.add_child(label)
	_list.add_child(box)


## Shows page `page` (see _page) and fits the panel to its rows.
func _show_page(page: String) -> void:
	NewsMarks.saw(_sight)
	_page = page
	if page == "start":
		NewsMarks.see(NEWS_START)
	_build_rows()
	_light_arrow()
	_paint_news()
	_choices.set_focus(1 if _page == "world" else 0)
	refit.emit()
	_see_start()


## The arrow «Назад» stands on the pages opened from the world's rows.
func _light_arrow() -> void:
	paged.emit(_page != "world")


## «Назад»: a mod's page goes back to the mods, the mods page to the world's rows; false on those, from where the window closes.
func back() -> bool:
	if _page == "world":
		return false
	_show_page("mods" if _page.begins_with("mod:") else "world")
	return true


## The page is left, for another tab of its window: the marked rows the player saw are out (NewsMarks.saw).
func leave() -> void:
	NewsMarks.saw(_sight)


func _exit_tree() -> void:
	NewsMarks.saw(_sight)


func _getter(option: String) -> Callable:
	return func() -> int: return game.settings.values["world_" + option]


func _setter(option: String) -> Callable:
	return func(i: int) -> void:
		game.settings.values["world_" + option] = i
		game.settings.save()


## The kind of world the settings match, or "Свой" after the last kind.
func _kind() -> int:
	var now: Array = OPTIONS.map(func(o: String) -> int: return game.settings.values["world_" + o])
	for i in KINDS.size():
		if KINDS[i][1] == now:
			return i
	return KINDS.size()


func _seed_row() -> void:
	var row := Kit.row(2)
	_list.add_child(row)
	var label := _choices.name_label("[seed_n2]")
	row.add_child(label)
	_seed = Kit.field("", VALUE_WIDTH + ARROW + 2, 10, ARROW)
	_seed.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_seed.text = str(game.settings.value("world_seed"))
	_seed.text_changed.connect(func(t: String) -> void:
		var digits := ""
		for ch in t:
			if ch >= "0" and ch <= "9":
				digits += ch
		if digits != t:
			_seed.text = digits
			_seed.caret_column = digits.length()
		if not digits.is_empty():
			game.settings.keep("world_seed", int(digits))
			_restart_map(true))
	_seed.text_submitted.connect(func(_t: String) -> void: _seed.release_focus())
	row.add_child(_seed)
	row.add_child(Kit.icon_button("dice", "[random_seed]", func() -> void:
		var v := randi_range(1, 999999999)
		_seed.text = str(v)
		game.settings.keep("world_seed", v)
		_restart_map(true), ARROW))
	_choices.add_custom(label)


## The row «Старт»: the biome the world starts in, and an arrow that opens the page of them.
func _start_row() -> void:
	var row := Kit.row(2)
	_list.add_child(row)
	var label := _choices.name_label("[start_n2]")
	row.add_child(label)
	var value := UiStyle.label(StartPage.title_of(_start_biome()))
	_start_name = value
	value.custom_minimum_size = Vector2(VALUE_WIDTH + ARROW + 2, ARROW)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# A long name takes two lines, which the row has the height for.
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.max_lines_visible = 2
	value.add_theme_stylebox_override("normal", ChoiceRows.value_shade())
	row.add_child(value)
	row.set_meta("news_id", NEWS_START)
	var index := _choices.add_custom(label, _show_page.bind("start"))
	row.add_child(Kit.icon_button("next", "[choose_the_start]", func() -> void:
		_choices.set_focus(index)
		_show_page("start"), ARROW))


## The biome the world starts in, an entry of StartPage.biomes_of ([] when the mods chosen have not even the usual one).
func _start_biome() -> Array:
	return StartPage.find(game.settings.world_mods(), KnownBiomes.start(game.settings))


func _pick_start(number: int) -> void:
	game.settings.keep("world_start", number)
	_restart_map(true)


## «Случайный биом»: one of the starts it has not had yet, any of them as likely.
func _roll_start() -> void:
	var numbers := StartPage.opened(StartPage.biomes_of(game.settings.world_mods())).map(func(e: Array) -> int: return e[1])
	var left := numbers.filter(func(n: int) -> bool: return not n in _rolled)
	if left.is_empty():
		_rolled.clear()
		_show_near()
		return
	_rolled.append(left.pick_random())
	_pick_start(_rolled[-1])
	if _starts != null:
		_starts.light(_rolled[-1])
		_see_start()


## Scrolls the page «Старт» to the biome chosen.
func _see_start() -> void:
	if _starts != null and _starts.lit() != null:
		ScrollKeep.see(_scroll, _starts.lit())


## What lies near the start under the map, or that it is looked for; the note when the biome chosen has no place for one.
func _show_near() -> void:
	if land.missed and not _rolled.is_empty():
		# «Случайный биом» met one without a place: another, once the map is out of its frame's work.
		_roll_start.call_deferred()
		return
	if land.marked:
		_rolled.clear()
	var biome := _start_biome()
	_near.show_look(land.near, [] if land.missed else biome)
	var note := land.missed and not biome.is_empty()
	if note:
		_missed_note.text = Lang.f("[start_missed]", [StartPage.title_of(biome)])
	if note != _missed_note.visible:
		_missed_note.visible = note
		refit.emit()


## The row «Моды»: how many of the mods besides the base game are on, and an arrow
## that opens their page.
func _mods_row() -> void:
	var row := Kit.row(2)
	_list.add_child(row)
	var label := _choices.name_label("[mods_n2]")
	row.add_child(label)
	var value := UiStyle.label()
	value.custom_minimum_size = Vector2(VALUE_WIDTH + ARROW + 2, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var all: int = Mods.all().filter(func(b: String) -> bool: return Mods.mod_of(b) != "core").size()
	var on: int = game.settings.world_mods().filter(func(b: String) -> bool: return Mods.mod_of(b) != "core").size()
	value.text = Lang.f("[of_n2]", [on, all]) if on < all else "[all_n2]"
	row.add_child(value)
	var index := _choices.add_custom(label, _show_page.bind("mods"))
	row.add_child(Kit.icon_button("next", "[choose_the_mods_of_the]", func() -> void:
		_choices.set_focus(index)
		_show_page("mods"), ARROW))


## A row "name ‹ value ›" of `values` read by `getter` and set by `setter` (ChoiceRows'
## options `opts`: a mod's row shows "2 из 6" for its value, opens its bundles' page by
## an extra button, and its arrows go straight to off or on).
func _add_row(name: String, values: Array, getter: Callable, setter: Callable, opts := {}) -> void:
	_choices.add(_list, name, values, getter, setter, opts)


## After a row was stepped: the map of the new land, or a mods' page made anew (what a
## mod's switch did to the others shows only on rows made anew).
func _on_stepped(i: int) -> void:
	if _page == "world":
		_restart_map()
	else:
		# A biome switched on or off shows on the map.
		_restart_map()
		# The page stays where it was scrolled to: the rows made anew are not laid out
		# yet, and keeping the focused one in sight would take the list to its top.
		var at := _scroll.scroll_vertical
		_build_rows()
		_choices.scroll = null
		_choices.set_focus(i)
		_choices.scroll = _scroll
		refit.emit()
		# Once the rows made anew are laid out (a shorter list for a frame would pull it up).
		ScrollKeep.put(_scroll, at)


## Side by side on a wide screen, the map over the rows on a tall one; centred. Every
## page has the same room, as wide as a row with a scroll bar beside it and as tall as
## the world's rows: a longer page (the mods) scrolls in it, and the panel never jumps. When the window is taller than
## the screen `screen` (`rest` of it is not this page's) the rows scroll in less, so the buttons stay in sight.
func lay(screen: Vector2, rest: float) -> void:
	_box.vertical = UiStyle.portrait(screen) if plain else not Kit.double_fits(screen)
	_box.add_theme_constant_override("separation", 10 if plain else (8 if _box.vertical else Kit.COLUMN_GAP))
	if _rows_height <= 0.0 or _page == "world":
		_list.reset_size()
		_rows_height = _list.get_combined_minimum_size().y
	# The rows keep BAR_GAP from each side (UiStyle.inset), and the bar its own width
	# beside them when shown: given always, the panel is as wide with it as without.
	var bar := 2 * UiStyle.BAR_GAP + _scroll.get_v_scroll_bar().get_combined_minimum_size().x
	_scroll.custom_minimum_size = Vector2(_choices.width() + bar, _rows_height)
	# The notes wrap as wide as the rows, never wider.
	for note: Label in [_saved_note, _missed_note]:
		note.custom_minimum_size.x = _scroll.custom_minimum_size.x
		# At once: how tall it is goes by it.
		note.size.x = note.custom_minimum_size.x
	_fit_map()
	var over := get_combined_minimum_size().y + rest - screen.y
	if over > 0.0:
		_scroll.custom_minimum_size.y = maxf(_rows_height - over, ARROW * 2)


func _start() -> void:
	# The other pages (the start, the mods) stand in the place of the seed's row: its field is gone there.
	if _page == "world" and _seed.text.is_empty():
		_seed.text = str(game.settings.value("world_seed"))
	# Over a saved world only on the second tap: it is made anew, the save gone.
	var fresh := _saved
	if fresh and not _replace.ask(_start_button):
		return
	game.settings.save()
	done.emit(fresh)


## Whether a world of the seed and settings chosen is saved: then the note says that
## «Создать мир» makes it anew in its place (its mods as chosen now), on a second tap.
## Else creating it would only open that save, mods and all.
func _check_saved() -> void:
	var dir := WorldStore.world_dir(int(game.settings.value("world_seed")), game.settings.world_options())
	var saved := FileAccess.file_exists(dir + "/" + WorldStore.WORLD)
	# A world hosted on this device: its players' characters go too (its access stays,
	# SaveGame.replace_world).
	var key := "[a_hosted_world_with_this]" if saved and WorldStore.was_hosted(dir) else "[a_world_with_this_seed]"
	_replace.disarm()
	if saved == _saved and key == _saved_note.text:
		return
	_saved = saved
	_saved_note.text = key
	_saved_note.visible = saved
	refit.emit()


# --- The map ----------------------------------------------------------------------

## The map's frame as large as the character's of «Персонаж» (FigureStage) on this screen: LandMap.fit_to.
func _fit_map() -> void:
	var px: int = (FigureStage.PIXELS if _box.vertical else FigureStage.PIXELS_WIDE) if plain else MAP_PIXELS
	land.fit_to(Vector2(FigureStage.CROP.size.x, FigureStage.CROP.size.y + FigurePreview.STAND_BELOW) * px + UiStyle.stage().get_minimum_size())


## The map drawn anew round its middle (another seed or start takes it back to the world's middle), and
## then to the start where that is out of sight (LandMap `to_start`): the usual start lies near the
## middle and moves with the biomes chosen (a meadow nearer or farther) while the land does not, so a map
## always round it seemed to move the world. The arrows move it on.
func _restart_map(to_middle := false) -> void:
	var options: Dictionary = game.settings.world_options()
	_start_drawn = options.start
	land.show_land(int(game.settings.value("world_seed")), options, game.settings.world_mods(),
		Vector2i.ZERO if to_middle else land.middle, null, to_middle or (land.marked and land.in_sight(land.marked_at)))
	_check_saved()


## The map moved by an arrow (LandMap.move), as the shots ask.
func _move_map(dir: Vector2i) -> void:
	land.move(dir)


func _process(_delta: float) -> void:
	if not _shown:
		# Laid out by now; the browser test taps the button from this line.
		_shown = true
		Journal.info("ui", "world setup shown: start %s" % _start_button.get_global_rect())
	if not _maps.done():
		_look_through_maps()


## A little more of the maps of the worlds played before: the biomes found in them come onto the page «Старт», and the
## one chosen for the start before the game asked where the player had been is the start again.
func _look_through_maps() -> void:
	var found := _maps.step()
	if found and KnownBiomes.start(game.settings) != _start_drawn:
		_restart_map(true)
		if _page == "world":
			_start_name.text = StartPage.title_of(_start_biome())
	if _page == "start" and (found or _maps.done()):
		var at := _scroll.scroll_vertical
		_build_rows()
		ScrollKeep.put(_scroll, at)


## Up and down pick a row, left and right change it (right opens the mods from «Моды»), Enter makes the world. Whether `event`
## was taken.
func key(event: InputEvent) -> bool:
	if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not event.echo:
			_start()
		return true
	if _starts == null:
		return _choices.key(event)
	if not _starts.step(ChoiceRows.way(event)):
		return false
	_see_start()
	return true


# --- How the character begins ----------------------------------------------------------------------

## «Как Аня начнёт в этом мире»: «С нуля» or «С навыками…», which asks of which world (SkillsFrom; the window shows it).
func _begin_row() -> void:
	_how = Kit.caption("")
	_how.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_over.add_child(_how)
	_begins = TabRow.tabs([["[from_scratch]", "", begin_with.bind({})], ["[with_skills_dots]", "[with_skills_tip]", func() -> void: skills_asked.emit()]],
		Kit.BUTTON_H)
	for b: Button in _begins.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_over.add_child(_begins)
	named(who)


## Character `name` is the one to begin, with nothing till asked anew.
func named(name: String) -> void:
	who = name
	_how.text = Lang.f("[how_s_begins_here]", [name])
	begin_with({})


## The character begins with what is `learned` in another world (OwnPlayer.learned; {}: with nothing), `total` skills.
func begin_with(what: Dictionary, total := 0) -> void:
	learned = what
	if _begins == null:
		return
	_begins.get_child(1).text = Lang.f("[with_skills_d_dots]", [total]) if not what.is_empty() else "[with_skills_dots]"
	for i in 2:
		TabRow.light(_begins.get_child(i), i == (0 if what.is_empty() else 1))
