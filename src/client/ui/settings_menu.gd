extends "res://src/client/ui/kit/window.gd"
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

const Keys := preload("res://src/client/input/keys.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Duels := preload("res://src/shared/game/duels.gd")
const MapLayers := preload("res://src/client/ui/map_layers.gd")
const ServerWords := preload("res://src/client/ui/server_words.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")
const MainOptions := preload("res://src/client/ui/main_options.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const Settings := preload("res://src/client/settings.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Items := preload("res://src/shared/content/items.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Calendar := preload("res://src/shared/game/calendar.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Moving := preload("res://src/client/game/moving.gd")
const Relocation := preload("res://src/shared/game/relocation.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const Share := preload("res://src/client/common/share.gd")
const Content := preload("res://src/shared/content/content.gd")
const ModCache := preload("res://src/client/net/mod_cache.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const ModImport := preload("res://src/client/mod_import.gd")
## «Сохранения» of «Другое»: the saves put into a file and taken from one.
const SavesFile := preload("res://src/client/ui/saves_file.gd")
const FileCharacter := preload("res://src/client/ui/file_character.gd")
const StartTimes := preload("res://src/client/ui/start_times.gd")
const PlayWindow := preload("res://src/client/ui/play_window.gd")
const DiagReport := preload("res://src/client/ui/diag_report.gd")
const ConsentWindow := preload("res://src/client/ui/consent_window.gd")
const ShaderProbe := preload("res://src/client/view/shader_probe.gd")
const GlWatch := preload("res://src/client/ui/gl_watch.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
## A newer build, the changes it brings and those new since the build run before (changes page).
const Updates := preload("res://src/client/net/updates.gd")
const Choices := preload("res://src/client/common/choices.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
## «Витрина интерфейса», loaded only when opened.
const GALLERY := "res://src/client/ui/ui_gallery.gd"
const SCREEN_EFFECTS := "res://src/client/ui/screen_effects.gd"
const KeysPage := preload("res://src/client/ui/keys_page.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")

## Room for a name of 18 letters of the 8 px font; a longer one wraps onto a second line.
const NAME_WIDTH := 150
## Room for the longest value («песчаная буря»); anything longer is cut, so a value
## never widens its row and moves the window.
const ARROW := 32
const VALUE_WIDTH := Kit.ROW - NAME_WIDTH - 2 * ARROW - 3 * 2
## How long a button that asks first (TwoTap) waits for the second tap, in seconds.
const CONFIRM_WAIT := 4.0
## Seconds a browser's copy is waited for after a copy button asked for another tap.
const COPY_WAIT := 30.0
## Milliseconds a frame gives to packing or taking the saves (SavesFile.step), and seconds the
## result shows before the game starts again with the saves taken.
const SAVES_STEP_MS := 12
const SAVES_SHOWN := 1.5
## The kinds of change in «Что нового» and their names (tools/build_info.py KINDS).
const CHANGE_KINDS := {
	"new": "[new_n2]", "better": "[improved]", "fix": "[fixed]", "fast": "[optimized]", "inside": "[core]",
}
## How many changes the changes page makes at once: the first ones when it opens, the
## next when it is scrolled near their end (the build holds 500, tools/build_info.py).
const CHANGES_STEP := 40
## A row across, and the room between two columns of rows (see layout).
const ROW_WIDTH := Kit.ROW
const COLUMN_GAP := Kit.COLUMN_GAP
## Room kept for the scroll bar on every page, so all of them are as wide: the bar and
## a gap on each side of the rows, so the bar never touches the arrows.
const BAR_GAP := UiStyle.BAR_GAP
const BAR_ROOM := Kit.BAR_ROOM
const HOURS := ["[night]", "[morning]", "[day_n5]", "[evening]"]
const HOUR_OF := [0.0, 7.0, 12.0, 19.0]
## Moonlight picks of the playtest page: name and light (see Settings.set_moon).
const MOONS := [["[new_moon]", 0.0], ["[crescent]", 0.4], ["[full_moon]", 1.0]]
## Wind picks of the playtest page (Settings.WIND_STRENGTHS, WIND_DIRS): the names, the
## first of each is the weather's own.
const WIND_NAMES := ["[by_itself]", "[wind_calm]", "[wind_breeze]", "[wind_fresh]", "[wind_gale]", "[wind_blizzard]"]
const WIND_DIR_NAMES := ["[by_itself]", "[wind_to_n]", "[wind_to_ne]", "[wind_to_e]", "[wind_to_se]", "[wind_to_s]",
	"[wind_to_sw]", "[wind_to_w]", "[wind_to_nw]"]
## The sections of the pages with tabs: key, tab name and picture (DiagReport.TABS has those of the journal's windows).
const PAGES := {
	"settings": [["game", "[game]", "go"], ["controls", "[controls_tab]", "finger"], ["interface", "[interface]", "cells"],
		["graphics", "[graphics]", "device"], ["sound", "[sound]", "speaker"], ["other", "[other_tab]", "sliders"]],
	"test": [["world", "[world_n3]", "sun_cloud"], ["server", "[server_name]", "server"], ["player", "[player_n2]", "person"],
		["caves", "[caves]", "card_place"], ["marks", "[markers]", "flag"], ["debug", "[debug]", "gauge"]],
	"analytics": DiagReport.TABS["analytics"],
	"details": DiagReport.TABS["details"],
}
## The tabs of «Тестирование» of a player who may cheat on a server without the developer mode
## (Settings.testing_here): those of the cheats.
const CHEAT_TABS := ["world", "player", "marks"]
## The tabs of «Что нового»: the week in brief (build_info "weeks") and every change, one by one.
const CHANGE_TABS := [["week", "[week_in_brief]"], ["all", "[all_changes]"]]
## Sections with nothing to set yet: their tabs are dimmed, «скоро».
const SOON := []
## Sections as long as there is something in them: no taller page for them, they scroll.
const LISTS := ["week", "all", "marks", "system", "freezes", "errors", "last", "bench", "play", "place", "mods", "values", "journal", "reports"]
## The journal's windows (DiagReport): their tabs pictures, the one shown named, so they never
## widen the window (_make_tabs, _add_diag); as tall as the settings, whatever their tab.
const SHARED_TABS := ["analytics", "details"]
## The pages opened from another, whose «Назад» goes back to it.
const SUB_PAGES := ["changes", "analytics", "details", "privacy", "probe", "parts", "keys"]
## The room between the quality preset and the settings by hand, or the rows and a
## button.
const GAP := 8
const TAB_HEIGHT := 32
## So many tabs in a row have names alone; more have pictures, the one shown its name beside it.
const TABS_NAMED := 3
## How tall the buttons under the rows are.
const ROW_TALL := 32
## The steps of the interface and the touch controls size.
const SIZES := ["[very_small]", "[small_ui]", "[normal_ui]", "[larger_n2]", "[large_ui]"]
## The minimap sizes (Minimap.SIDES).
const MAP_SIZES := ["[small_map]", "[normal_map]", "[large_map]"]
## The rows that are a scale from less to more (volume, sizes, speeds, quality): they
## stop at their ends instead of going round (the user's ask 2026-11-12); the rows of
## kinds (language, weather, the hour) go round.
const SCALES := ["[volume]", "[nature]", "[interface]", "[how_often]", "[interface_size]", "[controls_size]",
	"[minimap]", "[scale]", "[quality]", "[shadow_quality]", "[day_length]", "[season_length]", "[flow_of_time]", "[player_speed]",
	"[skill_growth]", "[darkening_per_level]", "[line_height]", "[ahead_first_layers]", "[ahead_stretch]",
	"[above_first_layers]", "[above_stretch]", "[density_of_the_first]", "[shadow_map]", "[building_decay_stage]"]

## What an option does, said under its name (ChoiceRows, "about"): only where the name does not say it (the user's ask,
## 2026-12-24), in a line of an upright phone's window, two at most. What changes with the value or the device is given
## with its row (_about_of).
const ABOUT := {
	"[autopilot_plays]": "[autopilot_plays_about]",
	"[real_time]": "[real_time_about]",
	"[real_season]": "[real_season_about]",
	"[real_weather]": "[real_weather_about]",
	"[simple_mode]": "[simple_mode_about]",
	"[auto_pickup]": "[auto_pickup_about]",
	"[over_the_load]": "[over_the_load_about]",
	"[take_the_right_tool]": "[take_the_right_tool_about]",
	"[resow_when_reaping]": "[resow_when_reaping_about]",
	"[eat_and_drink_by_itself]": "[eat_and_drink_by_itself_about]",
	"[walk_to_a_tap]": "[walk_to_a_tap_about]",
	"[duel_rival]": "[duel_rival_about]",
	"[make_with_parts]": "[make_with_parts_about]",
	"[door_in_a_room]": "[door_in_a_room_about]",
	"[make_lacking_setting]": "[make_lacking_setting_about]",
	"[all_of_these]": "[all_of_these_about]",
	"[quarry_by_levels]": "[quarry_by_levels_about]",
	"[plants_and_mowing]": "[plants_and_mowing_about]",
	"[seed_by_the_stump]": "[seed_by_the_stump_about]",
	"[fishing_and_panning]": "[fishing_and_panning_about]",
	"[sharpen_by_itself]": "[sharpen_by_itself_about]",
	"[torch_in_the_dark]": "[torch_in_the_dark_about]",
	"[bandage_by_itself]": "[bandage_by_itself_about]",
	"[follow_a_player]": "[follow_a_player_about]",
	"[fight_effects]": "[fight_effects_about]",
	"[pause_when_away]": "[pause_when_away_about]",
	"[things_from_the_bag]": "[things_from_the_bag_about]",
	"[ground_under_a_figure]": "[ground_under_a_figure_about]",
	"[controls_size]": "[controls_size_about]",
	"[stick_kind]": "[stick_kind_about]",
	"[windows]": "[windows_about]",
	"[asks_place]": "[asks_place_about]",
	"[fade_when_idle]": "[fade_when_idle_about]",
	"[news_marks]": "[news_marks_about]",
	"[newcomer_hints]": "[newcomer_hints_about]",
	"[death_words]": "[death_words_about]",
	"[map_shows_things]": "[map_shows_things_about]",
	"[map_shows_sacks]": "[map_shows_sacks_about]",
	"[map_shows_places]": "[map_shows_places_about]",
	"[map_shows_trail]": "[map_shows_trail_about]",
	"[map_shows_treasure]": "[map_shows_treasure_about]",
	"[map_shows_bells]": "[map_shows_bells_about]",
	"[map_shows_land]": "[map_shows_land_about]",
	"[level_and_cut]": "[level_and_cut_about]",
	"[stats_button]": "[stats_button_about]",
	"[second_hand_upright]": "[second_hand_upright_about]",
	"[two_finger_camera]": "[two_finger_camera_about]",
	"[key_hints]": "[key_hints_about]",
	"[action_hints]": "[action_hints_about]",
	"[how_often]": "[how_often_about]",
	"[quality]": "[quality_about]",
	"[scale]": "[scale_about]",
	"[fps_limit]": "[fps_limit_about]",
	"[vsync]": "[vsync_about]",
	"[trees_detail]": "[trees_detail_about]",
	"[weather_and_fire]": "[weather_and_fire_about]",
	"[precipitation_in_depth]": "[precipitation_in_depth_about]",
	"[life_in_the_air]": "[life_in_the_air_about]",
	"[breath_and_dust]": "[breath_and_dust_about]",
	"[heat_shimmer]": "[heat_shimmer_about]",
	"[fog]": "[fog_about]",
	"[haze_at_the_edge]": "[haze_at_the_edge_about]",
	"[screen_effect]": "[screen_effect_about]",
	"[chromatic_aberration]": "[chromatic_aberration_about]",
	"[soft_glow]": "[soft_glow_about]",
	"[tilt_shift]": "[tilt_shift_about]",
	"[palette]": "[palette_about]",
	"[retro_pixel]": "[retro_pixel_about]",
	"[analytics]": "[analytics_about]",
	"[help_improve]": "[help_improve_about]",
	"[show_all_settings]": "[show_all_settings_about]",
	"[phenomenon]": "[phenomenon_about]",
	"[building_decay_stage]": "[building_decay_stage_about]",
	"[all_survival]": "[all_of_these_about]",
	"[building]": "[building_about]",
	"[overload]": "[overload_about]",
	"[endless_resources]": "[endless_resources_about]",
	"[free_items]": "[free_items_about]",
	"[respawn_n2]": "[respawn_n2_about]",
	"[give_tools]": "[give_tools_about]",
	"[gentle_death]": "[gentle_death_about]",
	"[clear_territory]": "[clear_territory_about]",
	"[darkening_per_level]": "[darkening_per_level_about]",
	"[line_height]": "[line_height_about]",
	"[cut_behind]": "[cut_behind_about]",
	"[ahead_first_layers]": "[ahead_first_layers_about]",
	"[ahead_stretch]": "[ahead_stretch_about]",
	"[above_first_layers]": "[above_first_layers_about]",
	"[above_stretch]": "[above_stretch_about]",
	"[density_of_the_first]": "[density_of_the_first_about]",
	"[shadow_map]": "[shadow_map_about]",
	"[statistics]": "[statistics_about]",
	"[debug_hints]": "[debug_hints_about]",
	"[animal_ai_debug]": "[animal_ai_debug_about]",
	"[key_log]": "[key_log_about]",
	"[level_overview]": "[level_overview_about]",
	"[perspective_view]": "[perspective_view_about]",
	"[break_down_draw_calls]": "[break_down_draw_calls_about]",
	"[what_is_drawn]": "[what_is_drawn_about]",
	"[shader_probe]": "[shader_probe_about]",
	"[ui_gallery]": "[ui_gallery_about]",
	"[screen_effects]": "[screen_effects_about]",
	"[reload_mod_data]": "[reload_mod_data_about]",
	"[shader_probe_again]": "[shader_probe_again_about]",
	"[clear_all_data]": "[clear_all_data_about]",
	"[start_the_test_server]": "[start_the_test_server_about]",
}

signal closed

var game
## "settings", "test", "changes", "analytics", "details", "privacy", "probe" or "parts":
## which page is shown.
var page := ""
## The section shown on each page with tabs (see PAGES); kept between openings.
## The week «Итоги недели» shows: 0 the newest, more the older (_add_weeks); the newest again as
## «Что нового» opens.
var week_at := 0
var sections := {"settings": "game", "test": "world", "changes": "week", "analytics": "system", "details": "place"}
var _tabs: HBoxContainer
var tab_buttons := {}
## «Клавиши» (the "keys" page).
var _keys_page
## The page the tabs were made for.
var _tabs_page := ""
var _version: Label
## Its row: before it, while «Что нового» is asked for (_tell_version), a throbber.
var _version_row: HBoxContainer
var _throbber: Control
## The page «Что нового» shows and waits for the answer.
var _awaits := false
var _changes: Button
## «Очистить журнал» on the freezes' page (two taps, TwoTap).
var clear: Button
## «Скопировать» and «Поделиться» in the same row on the freezes' and the report page:
## the text of the page shown (shown_text).
var copy: Button
var _share: Button
var shown_text := ""
## Over the bottom row on the report page: «Скопировать вкладку» (the tab shown, tab_text)
## and «Скопировать всё» (the whole report, shown_text).
var copy_row: HBoxContainer
var copy_tab: Button
var _copy_all: Button
var tab_text := ""
## Where «Назад» goes from the changes, freezes and report pages: a page, or "" to close.
var _back_to := "test"
## Where the pages left for their own (SUB_PAGES) were scrolled, for «Назад».
var _scrolls := ScrollKeep.new()
## What «Тестирование» shows of who may cheat (_cheats_now), as its page was last made.
var _cheats_shown := []
## What the journal's windows show (made when first opened).
var diag: DiagReport = null
## «Как я играю» shown in place of this window (_open_play), null closed.
var play_window: PlayWindow = null
## «Сообщить о проблеме» on «Отметки»: the player's words and the button.
var mark_field: LineEdit
var mark: Button
## The shader probe running (ShaderProbe), null when none.
var _probe: Node = null
## The changes of the changes page not made yet (see CHANGES_STEP), and the PR made last.
var _changes_left := []
var _changes_pr := -1
## The group of the change made last: "coming" (the newer build brings it), "new" (came since the
## build run before), "old"; a strip parts the groups when there is more than "old".
var _changes_group := ""
var _changes_group_strips := false
## «Обновить» on the changes page while a newer build is out (Updates.update).
var _update: Button
## «Идеи и отзывы» on the changes page: the players' talk on GitHub (Updates.open_feedback).
var _feedback: Button
var scroll: ScrollContainer
## Which of the marked rows the player saw, and the tab they stand on ("settings/interface") (_paint_news).
var _sight: ListSight
var _news_of := ""
var list: VBoxContainer
## How tall the list's window stands on a page with tabs: its longest section's
## (_page_height), so the tabs do not move. The window's height, not the rows': a tab
## shorter than it leaves room under its rows and shows no scroll bar.
var _tall := 0
## The kinds of change and their icons, under the changes.
var _legend: PanelContainer
var _legend_grid: GridContainer
## Rows of the page: {"key", "values": Array of String, "get": Callable, "set": Callable, "label": Label}
## The rows «name ‹ value ›» of the page shown (ChoiceRows of the kit).
var choices := ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
## The rows of the pages made anew each time they show (_plain: the changes, the journal's tabs, the keys…).
var _plain_choices := choices
## The column the scroll shows: the column of the page shown (`list`) is its only one in sight.
var _holder: VBoxContainer
## The column of the pages made anew each time they show.
var _plain: VBoxContainer
## The sections of «Настройки» and «Тестирование» once built (optimization row 18, UIAUDIO-4A: a tab built anew took
## 15-30 ms on a PC, ~0.25 s in the phone's browser), by "page/section": {list (its column), choices, actions, noted
## (its _actions and _noted), shape (_shape of its rows when built), lang (Lang.code then)}. Shown again as they are
## while their rows' shape holds, their values refreshed; built anew when it changed (a consent, the cheats, a marker).
var _kept := {}
## The section of _kept whose rows `list` was made for ("settings/interface"), "" for a page built anew each time.
var _filled := ""
## The benchmark's: false builds every section anew each time it shows, as before optimization row 18.
var keep := true
## The rows, as the tests read them.
var shown_rows: Array[Dictionary]:
	get:
		return choices.rows
## The buttons that ask first: «Очистить журнал», «По умолчанию», the actions with "confirm".
var _asks := TwoTap.new(CONFIRM_WAIT)
## The action buttons of the rows given an "id", by it: «Выгрузить в файл» and «Загрузить из
## файла» say on themselves how their work goes.
var _actions := {}
## The notes kept by their "id" (see section_rows), changed in place.
var _noted := {}
## The part of the tab shown with its detailed options (_add_part), {} on a page without: {"part": FoldPart, "way": the
## tab ("settings/game"), "left": the rows of section_rows not built yet, "main": how many rows `choices` has without
## them, "marks": the ids of their novelty marks}.
var _more := {}
## The tabs whose part is open, by "page/section": as the player left them, while the game runs.
var _opened := {}
## The packing or the taking of the saves under way (SavesFile), null when none is.
var _saves_job: SavesFile = null
var _head_row: HBoxContainer
## The row of the pages' own buttons, hidden on one that has none.
var _buttons: HBoxContainer
## «По умолчанию» on the settings page: the first tap asks, the second puts every
## setting back as it comes (Settings.reset).
var defaults_button: Button
## «Сохранить» beside it on the playtest page: keeps its switches for the next start
## (Settings.save_test), lit green while they are as kept.
var _keep: Button
var _kept_lit := false
## Rows side by side: 2 on a wide screen too low for them in one column (see layout).
var _columns := 1


func _init(g) -> void:
	_keys_page = KeysPage.new(self)
	# A system window: the world behind blurs (Hud.SYSTEM_MENU), but not on «Графика».
	add_to_group("system_menu")
	game = g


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


## Rows `c` of a page: kept in sight as the focus moves, the window fitted to their values as they step.
func _setup_choices(c: ChoiceRows) -> void:
	c.scroll = scroll
	c.stepped.connect(_stepped)


## A row was stepped: «Сохранить» is lit as the values are.
func _stepped(_index: int) -> void:
	_light_keep()


## A button of the bottom row, sharing its width with the others.
func _bottom(row: Node, text: String, action: Callable) -> Button:
	var b := Kit.button(text, action, 0, ROW_TALL)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b


## Opens «Витрина интерфейса» (ui_gallery.gd, made when asked) over this window, which
## hides meanwhile (its rows would scroll under a finger dragged over the gallery).
## Returns the gallery.
func open_gallery() -> Control:
	var gallery: Control = load(GALLERY).new(game)
	# A system window: the world behind blurs (Hud.SYSTEM_MENU).
	gallery.add_to_group("system_menu")
	gallery.closed.connect(func() -> void: visible = true)
	visible = false
	get_parent().add_child(gallery)
	return gallery


## Opens «Эффекты экрана» (screen_effects.gd, made when asked) with the game running:
## this window and the pause menu close, as for the draw calls' count, so each effect is
## seen over the world as it plays. Returns the window.
func open_screen_effects() -> Control:
	_to_the_game()
	# One at a time: the one open goes, letting its effects go.
	for c in get_parent().get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path == SCREEN_EFFECTS:
			c.close()
	var w: Control = load(SCREEN_EFFECTS).new(game)
	get_parent().add_child(w)
	return w


## This window and the pause menu under it close: what was asked for shows in the game going on.
func _to_the_game() -> void:
	close()
	if get_tree().paused:
		game.hud.toggle_menu()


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
	_version_row.visible = which != "settings" and which != "keys"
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


## Adds rows `rows` (section_rows) to the column shown (`list`) and its rows (`choices`).
func _add_rows(rows: Array) -> void:
	for r in rows:
		if r == null:
			var gap := Control.new()
			gap.custom_minimum_size.y = GAP
			list.add_child(gap)
		elif r is Dictionary and r.has("marker"):
			_add_marker(r.marker)
		elif r is Dictionary and r.has("place"):
			_add_place(r.color, r.place, r.cell, r.tip)
		elif r is Dictionary and r.has("coords"):
			_add_coords()
		elif r is Dictionary and r.has("move_coords"):
			_add_move_coords()
		elif r is Dictionary and r.has("section"):
			list.add_child(Kit.section(r.section, r.title, r.title))
		elif r is Dictionary and r.has("fold"):
			_add_part(r)
		elif r is Dictionary and r.has("player"):
			choices.add(_grid(), r.player, ["[off]", "[on]"], r.shows, r.turns, {"as_is": true})
		elif r is Dictionary and r.has("note"):
			var l := _note(r.note)
			_grid().add_child(l)
			if r.has("id"):
				_noted[r.id] = l
		elif r is Dictionary:
			var b := _add_action(r.action, r.do, r.get("confirm", false), _about_of(r))
			b.disabled = not r.get("works", true)
			b.modulate.a = 0.4 if b.disabled else 1.0
			if r.get("leads", false):
				Kit.leads(b)
			if r.has("id"):
				# What it says of its work never widens the window.
				b.clip_text = true
				b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				_actions[r.id] = b
				# Its novelty mark's id (NewsMarks): "settings/<tab>/<id>".
				b.set_meta("news_id", "%s/%s" % [_filled, r.id])
		else:
			_add_row(r[0], r[1], r[2], r[3], r[4] if r.size() > 4 else "", r[5] if r.size() > 5 else Callable(), _about_of(r))


## Adds the strip «Дополнительные настройки» and under it the part it folds, of the rows `r.fold`: they are built now where
## the player left the part open, else while the tab is looked at (_build_more).
func _add_part(r: Dictionary) -> void:
	var strip := FoldStrip.new("sliders", "[more_settings]")
	strip.tell(str(r.count))
	strip.turned.connect(_turn_part)
	list.add_child(strip)
	var part := FoldPart.new(strip)
	list.add_child(part)
	# The strip takes the focus after the last of the main rows: Enter on it opens or folds the part.
	choices.add_custom(strip.name_label(), func() -> void: _turn_part(not part.open))
	_more.merge({"part": part, "way": _filled, "left": r.fold, "main": choices.rows.size(),
		"marks": r.fold.map(func(row: Variant) -> String:
			return "%s/%s" % [_filled, row.id if row is Dictionary and row.has("id") else key_of(row)])})
	if _opened.has(_filled):
		_build_more()
		choices.unfold()
		part.put(true)


## Builds `n` of the rows not built yet of the tab's part, all of them by itself.
func _build_more(n := 0) -> void:
	if _more.is_empty() or _more.left.is_empty():
		return
	var rows: Array = _more.left if n <= 0 else _more.left.slice(0, n)
	_more.left = _more.left.slice(rows.size())
	var was := list
	list = _more.part.column
	choices.unfold()
	_add_rows(rows)
	if not _more.part.open:
		choices.fold(_more.main)
	list = was
	if _more.left.is_empty():
		_pad_grids()


## The strip of the tab was tapped: what it folds opens (`on`) or folds, the window and its list along with it.
func _turn_part(on: bool) -> void:
	_build_more()
	if on:
		_opened[_more.way] = true
		choices.unfold()
	else:
		_opened.erase(_more.way)
		NewsMarks.saw(_sight, _more.marks)
		choices.fold(_more.main)
	_more.part.turn(on, self, scroll)
	_paint_news(page)


## A part on the move stands as it is to be: something else is about to show.
func _finish_part() -> void:
	if not _more.is_empty():
		_more.part.finish()


## The novelty marks (NewsMarks) of page `which`: a dot on a tab with a marked row under it (a frame on a marked tab
## of «Что нового», seen as it shows), the marked rows of the tab shown lit. Those the player sees (_sight) go out
## once the tab is left (NewsMarks.saw), not when it is filled anew where it stands.
func _paint_news(which: String) -> void:
	var shown := "%s/%s" % [which, sections.get(which, "")]
	if shown != _news_of:
		NewsMarks.saw(_sight)
		_news_of = shown
	if not (which in ["settings", "changes"]):
		return
	for k: String in tab_buttons:
		NewsMarks.paint(tab_buttons[k], "%s/%s" % [which, k])
	if which == "settings":
		# What is new among the folded rows has its dots on their strip.
		var folded: Array = [] if _more.is_empty() or _more.part.open else _more.marks
		if not _more.is_empty():
			NewsMarks.lead(_more.part.strip, folded)
		NewsMarks.paint_page(choices.boxes() + _actions.values().filter(func(b: Button) -> bool:
			return folded.is_empty() or not _more.part.is_ancestor_of(b)), shown, _sight, folded)
	else:
		NewsMarks.see(shown)
		Updates.see()


## The rows of the folded part among `rows` (section_rows), none where there is none.
static func _part_of(rows: Array) -> Array:
	return rows.back().fold if not rows.is_empty() and rows.back() is Dictionary and rows.back().has("fold") else []


## A new kept section `key` of rows shaped `shape` (_kept): its column (hidden) and its rows become `list`,
## `choices`, `_actions`, `_noted` and `_more`.
func _new_kept(key: String, shape: Array) -> void:
	list = Kit.column(4)
	list.visible = false
	_holder.add_child(list)
	choices = ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
	_setup_choices(choices)
	_actions = {}
	_noted = {}
	_more = {}
	_filled = key
	_kept[key] = {"list": list, "choices": choices, "actions": _actions, "noted": _noted, "more": _more, "shape": shape,
		"lang": Lang.code}


## Builds one section of «Настройки» not built yet, hidden, as it will show (_kept), while the window is closed: the
## pause menu does it a section a frame (Hud._ahead) so a first tap on a tab builds nothing (UIAUDIO-4B). Whether
## one was built (false: all are).
func build_ahead() -> bool:
	if visible:
		return false
	for sec: Array in tabs_of("settings"):
		var key := "settings/%s" % sec[0]
		if _kept.has(key):
			continue
		var rows := section_rows(sec[0])
		var shape := _shape(rows)
		if shape.is_empty():
			continue
		var was := [list, choices, _actions, _noted, _more]
		_new_kept(key, shape)
		_add_rows(rows)
		# Its heights measured too (_cells), or the window would measure every section's as it opens.
		_height(rows, 1)
		list = was[0]
		choices = was[1]
		_actions = was[2]
		_noted = was[3]
		_more = was[4]
		return true
	return false


## A kept section shown again: the buttons and notes that say how a work goes on themselves (saves_told,
## _bench_picked) say what rows `rows` give again, as a section built anew did.
func _renew_kept(rows: Array) -> void:
	for r: Variant in rows + _part_of(rows):
		if not (r is Dictionary and r.has("id")):
			continue
		var b: Button = _actions.get(r.id)
		if b != null and r.has("action"):
			b.text = r.action
			UiStyle.plain(b)
		var l: Label = _noted.get(r.id)
		if l != null and r.has("note"):
			l.text = r.note


## What rows `rows` (section_rows) show, without their Callables: two lists alike build alike rows. A marker's row
## shows the marker as it is now.
func _shape(rows: Array) -> Array:
	var out := []
	for r: Variant in rows:
		if r == null:
			out.append(null)
		elif r is Dictionary:
			var d := {}
			for k: String in r:
				if k == "fold":
					d[k] = _shape(r[k])
				elif not r[k] is Callable:
					d[k] = r[k]
			if r.has("marker"):
				d.marker = game.markers.list[r.marker].duplicate(true)
			out.append(d)
		else:
			out.append([r[0], r[1], r[4] if r.size() > 4 else "", _about_of(r)])
	return out


## «Не подбирать»: the things marked in the bag (Settings.pickup_skip) by name, and a button taking every
## mark off; none while nothing is marked.
func _skip_rows() -> Array:
	var ids: Array = game.settings.skip_list()
	if ids.is_empty():
		return []
	var names := ", ".join(ids.map(func(id: String) -> String: return Lang.t(Items.title(id))))
	return [{"note": Lang.f("[not_picked_up_list]", [names])},
		{"action": "[pick_up_everything_again]", "do": func() -> void:
			game.settings.set_value("pickup_skip", [])
			_fill.call_deferred()}]


## The rows of section `key` (see PAGES): [name, values, getter, setter] each, and
## [..., the value shown when the getter gives -1] for the quality preset, [..., "",
## a Callable telling whether the row works now] for a row that is dimmed and does
## nothing while another setting overrides it; null is a
## gap; {"action": text, "do": Callable} a button that does something once (with
## "confirm": true only on a second tap, see _add_action; with "leads": true it opens
## a page of this window, SUB_PAGES, and has the arrow «>», Kit.leads);
## {..., "id": name} keeps the button in _actions (a note in _noted);
## {"marker": index} a marker with its button that takes the player there; {"place":
## name, "cell", "color", "tip"} the same for another place; {"note": text} a line of text;
## {"player": name, "who", "shows", "turns"} a switch with a player's name.
## Of them all the main ones while «Показать все настройки» is off (MainOptions), then {"fold": the rest, "count": how many
## options they are}: a strip that opens them under it (_add_part).
func section_rows(key: String) -> Array:
	var where := "%s/%s" % ["settings" if PAGES.settings.any(func(t: Array) -> bool: return t[0] == key) else "test", key]
	var parts := split_rows(where, _all_rows(key))
	if parts[1].is_empty():
		return parts[0]
	var count := options_of(parts[1])
	if where.begins_with("test/") and game.settings.testing_unlocked:
		# Its tabs of detailed options alone come with the switch of «Настройки»; who only cheats on a server has none.
		parts[1] += [null, _all_switch("[show_all_settings_test_about]")]
	return parts[0] + [null, {"fold": parts[1], "count": count}]


## The key row `r` (section_rows) goes by in MainOptions: its name or its button's words, "" for a row of neither.
static func key_of(r: Variant) -> String:
	return MainOptions.bare(str(r[0]) if r is Array else str(r.get("action", "")) if r is Dictionary else "")


## `rows` of page `where` ("settings/game") in two: the main ones, each strip with those under it alone, a strip of none
## left out with its notes, and the rest, under strips of its own. A row that is no option stays where it says it does
## ("main": true). A page not named in MainOptions is main as a whole, and so is every page while all are asked for.
static func split_rows(where: String, rows: Array) -> Array:
	if MainOptions.all or not MainOptions.MAIN.has(where):
		return [rows, []]
	var out := [[], []]
	var strips := [null, null]
	for r: Variant in rows:
		if r is Dictionary and r.has("section"):
			strips = [r, r]
			continue
		var i := 0 if r is Dictionary and r.get("main", false) or key_of(r) in MainOptions.MAIN[where] else 1
		if r == null and (out[1].is_empty() or strips[1] != null):
			# A gap before nothing.
			continue
		if strips[i] != null:
			out[i].append(strips[i])
			strips[i] = null
		out[i].append(r)
	return out


## How many options there are among `rows`.
static func options_of(rows: Array) -> int:
	return rows.filter(func(r: Variant) -> bool: return key_of(r) != "").size()


## The switch «Показать все настройки», `about` said under it.
func _all_switch(about := "") -> Array:
	var s = game.settings
	var row := ["[show_all_settings]", ["[off]", "[on]"], func() -> int: return int(s.values.all_settings), func(i: int) -> void: _show_all(i == 1)]
	return row if about == "" else row + ["", Callable(), about]


## «Показать все настройки» turned on or off: the page made anew where it stands.
func _show_all(on: bool) -> void:
	game.settings.set_value("all_settings", on)
	_refill.call_deferred()


## Every row of section `key`, as section_rows tells.
func _all_rows(key: String) -> Array:
	match key:
		"world":
			return _world_rows()
		"server":
			return _server_rows()
		"player":
			return _player_rows()
		"caves":
			return _cave_rows()
		"marks":
			return _marks_rows()
		"debug":
			return _debug_rows()
		"game":
			return _game_rows()
		"other":
			return _other_rows()
		"controls":
			return _controls_rows()
		"interface":
			return _interface_rows()
		"sound":
			return _sound_rows()
		"graphics":
			return _graphics_rows()
	return []


## Which phenomenon the server holds (Calendar.PINNED), counted from 1 in the order of Phenomena.ALL, 0 for none.
static func _phenomenon_held(calendar) -> int:
	for p: Array in calendar.running:
		if p[1] == Calendar.PINNED:
			return Phenomena.index(p[0]) + 1
	return 0


## The `world` tab, in three sections (playtest switches, faded where they do not work now):
## time (season, hour, flow, moon, rare phenomenon), weather (weather, air, wind) and buildings (decay step).
func _world_rows() -> Array:
	var s = game.settings
	var clock = game.clock
	return _cheats_note("[changes_here_are_for_all]") + [
		_section("clock", "[time]"),
		["[season]", clock.SEASONS,
			func() -> int: return clock.season,
			func(i: int) -> void: s.set_season(i), "", func() -> bool: return _may() and not s.values.real_season],
		["[time_of_day]", HOURS,
			func() -> int:
				var h: float = clock.time_of_day * 24.0
				var best := 0
				for i in HOUR_OF.size():
					if h >= HOUR_OF[i] - 0.5:
						best = i
				return best,
			func(i: int) -> void: s.set_hour(HOUR_OF[i]), "", _may_time],
		["[hour]", range(24).map(func(h: int) -> String: return "%02d:00" % h),
			func() -> int: return int(clock.time_of_day * 24.0) % 24,
			func(i: int) -> void: s.set_hour(i), "", _may_time],
		["[flow_of_time]", Settings.TIME_BOOSTS.map(func(v: float) -> String: return "[stopped]" if v == 0.0 else ("[normal_ui]" if v == 1.0 else "×%d" % int(v))),
			func() -> int: return Settings.TIME_BOOSTS.find(s.time_boost),
			func(i: int) -> void: s.set_time_boost(Settings.TIME_BOOSTS[i]), "", _may_time],
		["[moon]", ["[by_phase]"] + MOONS.map(func(m: Array) -> String: return m[0]),
			func() -> int:
				for i in MOONS.size():
					if is_equal_approx(clock.moon_pin, MOONS[i][1]):
						return i + 1
				return 0,
			func(i: int) -> void: s.set_moon(-1.0 if i == 0 else MOONS[i - 1][1]), "", _may],
		["[phenomenon]", ["[by_calendar]"] + Phenomena.ALL.map(func(r: Dictionary) -> String: return r.title),
			func() -> int: return _phenomenon_held(clock.calendar),
			func(i: int) -> void: s.set_phenomenon("" if i == 0 else Phenomena.ALL[i - 1].id), "", _may],
		_section("rain", "[weather]"),
		["[weather]", ["[by_itself]"] + clock.WEATHERS.map(func(w: Dictionary) -> String: return w.name.to_lower()),
			func() -> int: return 0 if clock.weather_auto else clock.weather + 1,
			func(i: int) -> void: s.set_weather(i - 1), "", func() -> bool: return _may() and not s.values.real_weather],
		["[temperature]", ["[by_itself]"] + Settings.AIR_TEMPS.slice(1).map(func(t: float) -> String: return "%d°" % int(t)),
			func() -> int: return s.air_temp,
			func(i: int) -> void: s.set_air_temp(i), "", _may],
		["[wind_strength]", WIND_NAMES,
			func() -> int: return s.wind_strength,
			func(i: int) -> void: s.set_wind_strength(i), "", _may],
		["[wind_direction]", WIND_DIR_NAMES,
			func() -> int: return s.wind_dir,
			func(i: int) -> void: s.set_wind_dir(i), "", _may],
		_section("flag", "[land_and_buildings]"),
		["[building_decay_stage]", Settings.DECAY_DAYS.map(func(v: float) -> String: return "[normal_ui]" if v == 0.0 else Lang.f("[n_days]", [str(int(v)) if v == floorf(v) else str(v)])),
			func() -> int: return s.decay_days,
			func(i: int) -> void: s.set_decay_days(i), "", _may],
		{"action": "[clear_territory]", "do": func() -> void: s.clear_land(), "confirm": true,
			"works": s.may_cheat()},
	] + (_moving_rows() if s.testing_unlocked else [])


## The section «Переезд» of the `world` tab (Moving, single player): where to (a new world, a saved one), the columns
## there (typed, may be left empty), the radius of what goes, whether a copy stays, and the button.
func _moving_rows() -> Array:
	var single: bool = game.host != null and game.link.join_url == ""
	var rows := [_section("go", "[moving_house]"), {"note": "[moving_takes_what_you_built]"}]
	if not single:
		rows.append({"note": "[moving_only_in_single_player]"})
		return rows
	var names := ["[a_new_world]"]
	for w: Dictionary in Moving.others(game.world_seed, game.world_options):
		var called: String = Lang.f("[world_day]", [w.seed, w.day])
		if w.seed == WorldStore.TEST_SEED or w.seed == WorldStore.DEMO_SEED:
			called = "[test_world_n2]" if w.seed == WorldStore.TEST_SEED else "[demo_world_n2]"
		names.append(called)
	Moving.to = clampi(Moving.to, 0, names.size() - 1)
	var may := func() -> bool: return game.settings.may_cheat()
	rows += [
		["[move_to]", names, func() -> int: return Moving.to, func(i: int) -> void: Moving.to = i, "", may],
		{"move_coords": true},
		["[moving_radius_cells]", Relocation.RADII.map(func(r: int) -> String: return str(r)),
			func() -> int: return maxi(0, Relocation.RADII.find(Moving.radius)),
			func(i: int) -> void: Moving.radius = Relocation.RADII[i], "", may],
		["[keep_a_copy_here]", ["[off]", "[on]"], func() -> int: return int(Moving.keep_copy),
			func(i: int) -> void: Moving.keep_copy = i == 1, "", may],
		{"action": "[move_house]", "confirm": true, "works": game.settings.may_cheat(), "do": func() -> void:
			var why: String = game.moving.start()
			if why != "":
				game.hud.toast(why)},
	]
	return rows


## The `player` tab: the playtest switches of movement, work and survival, and the
## actions (tools given, the place of death).
func _player_rows() -> Array:
	var s = game.settings
	return _cheats_note("[some_changes_are_for_all]") + [
		_section("person", "[movement]"),
		["[player_speed]", Settings.PLAYER_SPEEDS.map(func(v: float) -> String: return "×%d" % int(v)),
			func() -> int: return Settings.PLAYER_SPEEDS.find(s.player_speed),
			func(i: int) -> void: s.set_player_speed(Settings.PLAYER_SPEEDS[i]), "", _may],
		["[jumps]", ["[from_the_ground]", "[and_in_the_air]"],
			func() -> int: return int(s.air_jumps),
			func(i: int) -> void: s.set_air_jumps(i == 1), "", _may],
		["[noclip]", ["[off]", "[on]"],
			func() -> int: return int(s.noclip),
			func(i: int) -> void: s.set_noclip(i == 1), "", _may],
		_section("hammer", "[work_and_things]"),
		["[building]", ["[from_the_bag]", "[free]"],
			func() -> int: return int(s.free_build),
			func(i: int) -> void: s.set_free_build(i == 1), "", _may],
		["[tool_wear]", ["[off]", "[on]"],
			func() -> int: return int(s.tool_wear),
			func(i: int) -> void: s.set_tool_wear(i == 1), "", _may],
		["[overload]", ["[on]", "[off]"],
			func() -> int: return int(s.no_overload),
			func(i: int) -> void: s.set_no_overload(i == 1), "", _may],
		["[endless_resources]", ["[off]", "[on]"],
			func() -> int: return int(s.endless_resources),
			func(i: int) -> void: s.set_endless_resources(i == 1), "", _may],
		["[crafting]", ["[takes_time]", "[instant]"],
			func() -> int: return int(s.instant_craft),
			func(i: int) -> void: s.set_instant_craft(i == 1), "", _may],
		["[free_items]", ["[off]", "[on]"],
			func() -> int: return int(s.free_items),
			func(i: int) -> void: s.set_free_items(i == 1), "", _may],
		["[skill_growth]", Settings.SKILL_RATES.map(func(v: float) -> String: return "×%d" % int(v)),
			func() -> int: return Settings.SKILL_RATES.find(s.skill_rate),
			func(i: int) -> void: s.set_skill_rate(Settings.SKILL_RATES[i]), "", _may],
		_section("shield", "[survival]"),
		# All the survival switches at once: on while each is as the game comes.
		["[all_survival]", ["[off]", "[on]"],
			func() -> int: return int(s.survival_on()),
			func(i: int) -> void: s.set_survival(i == 1), "", _may],
		["[invulnerability]", ["[off]", "[on]"],
			func() -> int: return int(s.invulnerable),
			func(i: int) -> void: s.set_invulnerable(i == 1), "", _may],
		["[hunger]", ["[on]", "[off]"],
			func() -> int: return int(s.no_hunger),
			func(i: int) -> void: s.set_no_hunger(i == 1), "", _may],
		["[thirst]", ["[on]", "[off]"],
			func() -> int: return int(s.no_thirst),
			func(i: int) -> void: s.set_no_thirst(i == 1), "", _may],
		["[illness]", ["[on]", "[off]"],
			func() -> int: return int(s.no_illness),
			func(i: int) -> void: s.set_no_illness(i == 1), "", _may],
		["[fatigue]", ["[on]", "[off]"],
			func() -> int: return int(s.no_fatigue),
			func(i: int) -> void: s.set_no_fatigue(i == 1), "", _may],
		["[cold_and_heat]", ["[on]", "[off]"],
			func() -> int: return int(s.no_cold),
			func(i: int) -> void: s.set_no_cold(i == 1), "", _may],
		["[fall_damage]", ["[on]", "[off]"],
			func() -> int: return int(s.no_fall_damage),
			func(i: int) -> void: s.set_no_fall_damage(i == 1), "", _may],
		["[animal_attacks]", ["[off]", "[on]"],
			func() -> int: return int(s.animal_attacks),
			func(i: int) -> void: s.set_animal_attacks(i == 1), "", _may],
		["[respawn_n2]", ["[at_the_campfire]", "[and_where_you_fell]"],
			func() -> int: return int(s.revive_at_death),
			func(i: int) -> void: s.revive_at_death = i == 1, "", _may],
	] + _pilot_rows() + _duel_rows() + [
		_section("go", "[actions]"),
		# Given by requests, as the other actions.
		{"action": "[give_tools]", "do": func() -> void: s.give_tools(), "works": s.may_cheat()},
		{"action": "[give_cards]", "do": func() -> void: s.give_cards(), "works": s.may_cheat()},
		{"action": "[gentle_death]", "do": func() -> void: s.slow_death(), "works": s.may_cheat()},
		{"action": "[to_the_place_of_the]", "do": func() -> void: s.go_to_death(), "works": s.may_cheat()},
	]


## The section «Автопилот» of the `player` tab (Autopilot): the player plays by itself.
func _pilot_rows() -> Array:
	var pilot = game.controls.pilot if game.get("controls") != null else null
	return [
		_section("walk_to", "[autopilot]"),
		["[autopilot_plays]", ["[off]", "[on]"],
			func() -> int: return int(pilot != null and pilot.on),
			func(i: int) -> void: game.settings.set_autopilot(i == 1), "", _may],
	]


## The section «Дуэль с ботом» of the `player` tab (Protocol.DUEL_BOT): how good the rival is, the button that calls it
## and how the duels with it ended.
func _duel_rows() -> Array:
	var s = game.settings
	var level: int = s.values.duel_bot
	return [
		_section("duel", "[duel_with_a_bot]"),
		["[duel_rival]", Duels.BOTS,
			func() -> int: return s.values.duel_bot,
			func(i: int) -> void:
				s.set_value("duel_bot", i)
				_refill.call_deferred(), "", _may],
		{"action": "[call_to_a_duel]", "do": func() -> void: s.call_duel_bot(), "works": s.may_cheat()},
		{"note": Lang.f("[duel_bot_score]", [s.values.duel_bot_won[level], s.values.duel_bot_fought[level]]), "main": true},
	]


## The `caves` tab: how much darker each level under the sea gets, and the view in
## layers (CaveLayers).
func _cave_rows() -> Array:
	var s = game.settings
	var counts: Array = Choices.LAYER_FIRSTS.map(func(v: int) -> String: return str(v))
	var stretches: Array = Choices.LAYER_STRETCHES.map(func(v: int) -> String: return str(v))
	var lines: Array = Choices.LAYER_LINES.map(func(v: int) -> String: return "%+d" % v if v != 0 else "[0_feet]")
	var percents := func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
	var rows := [
		# For the whole world: how much darker each level under the sea gets.
		_section("moon", "[depth]"),
		["[darkening_per_level]", Choices.DEPTH_STEPS.map(percents),
			func() -> int: return s.values.cut_depth,
			func(i: int) -> void: s.set_value("cut_depth", i)],
		_section("cells", "[layers]"),
	]
	# The view in layers (CaveLayers).
	var settings := [["[line_height]", "layer_line", lines],
		["[cut_behind]", "layer_back", Choices.LAYER_BACKS.map(func(v: int) -> String: return str(v))],
		["[ahead_first_layers]", "layer_front_from", counts],
		["[ahead_stretch]", "layer_front_stretch", stretches],
		["[above_first_layers]", "layer_above_from", counts],
		["[above_stretch]", "layer_above_stretch", stretches],
		["[density_of_the_first]", "layer_density", Choices.LAYER_DENSITIES.map(percents)]]
	for r: Array in settings:
		var setting: String = r[1]
		rows.append([r[0], r[2],
			func() -> int: return s.values[setting],
			func(i: int) -> void: s.set_value(setting, i)])
	return rows


## The `marks` tab: the respawn points and the markers, each with a button that takes
## the player there.
func _marks_rows() -> Array:
	var marks := _cheats_note()
	marks.append({"coords": true})
	for p: Array in game.character.respawn_points():
		var at: Vector3 = p[1] / game.character.CELL
		marks.append({"place": p[0], "cell": Vector2i(floori(at.x), floori(at.z)),
			"color": UiStyle.INK, "tip": "[teleport_to_a_respawn_point]"})
	if game.markers != null:
		for i in game.markers.count():
			marks.append({"marker": i})
	if game.markers == null or game.markers.count() == 0:
		marks.append({"note": Lang.f("[no_markers_put_them_on]", [Keys.names("map")])})
	return marks


## The section «Отладка» of «Другое», there only with the player's consent
## (Settings.analytics): the windows of the journal (DiagReport), «Подробные данные» only
## with «Помощь в улучшении».
func diag_rows() -> Array:
	var s = game.settings
	if not s.analytics:
		return []
	var rows := [
		_section("chart", "[debug]"),
		{"action": "[analytics]", "about": "", "leads": true, "do": func() -> void: open("analytics", "settings")},
	]
	if s.improve:
		rows.append({"action": "[detailed_data]", "leads": true, "do": func() -> void: open("details", "settings")})
		rows.append({"action": "[how_i_play]", "about": "[how_i_play_about]", "leads": true, "do": _open_play})
	rows.append({"note": "[logs_stay_here]", "main": true})
	return rows


## «Как я играю» (PlayWindow) over the settings.
func _open_play() -> void:
	play_window = PlayWindow.new(DiagReport.PlayLog.of(game))
	play_window.add_to_group("system_menu")
	# In place of the settings, not over them: their letters would show through.
	hide()
	play_window.closed.connect(func() -> void:
		play_window = null
		show())
	get_parent().add_child(play_window)


## A consent of «Конфиденциальность» turned on, asked first (ConsentWindow over this
## window: nothing changes but on «Согласиться»), or off, at once; the section «Отладка»
## comes and goes with «Аналитика» (diag_rows).
func _ask_consent(which: String, on: bool) -> void:
	if not on:
		game.settings.set_consent(which, false)
		_fill.call_deferred()
		return
	var w := ConsentWindow.new(which)
	w.answered.connect(_consent_answered.bind(which))
	# A system window as the settings are (Hud.SYSTEM_MENU): opened after them, it stands over them
	# (keep_system_on_top lifted the settings over it, 2026-12-22).
	w.add_to_group("system_menu")
	get_parent().add_child(w)


func _consent_answered(yes: bool, which: String) -> void:
	if yes:
		game.settings.set_consent(which, true)
	_fill()


## The `debug` tab: what is shown on screen, how the world is seen, the tools that look into the drawing (the picture's
## parts, the draw calls, the shader probe, the interface's gallery) or try the report of a freeze, and what cannot be
## undone (wiping all data).
func _debug_rows() -> Array:
	var s = game.settings
	return [
		_section("chart", "[on_screen]"),
		["[statistics]", ["[off]", "[on]"],
			func() -> int: return int(game.perf.visible),
			func(i: int) -> void:
				if game.perf.visible != (i == 1):
					game.hud.toggle_stats()],
		["[debug_hints]", ["[off]", "[on]"],
			func() -> int: return int(s.debug_tips),
			func(i: int) -> void: s.debug_tips = i == 1],
		["[animal_ai_debug]", ["[off]", "[on]"],
			func() -> int: return int(s.ai_debug),
			func(i: int) -> void: s.set_ai_debug(i == 1)],
		["[key_log]", ["[off]", "[on]"],
			func() -> int: return int(s.keys_log),
			func(i: int) -> void: s.keys_log = i == 1],
		_section("eye", "[look]"),
		["[level_overview]", ["±%d" % game.chunks.VIEW_REACH, "[all_n2]"],
			func() -> int: return int(s.free_view),
			func(i: int) -> void: s.free_view = i == 1],
		["[first_person_view]", ["[off]", "[on]"],
			func() -> int: return int(s.first_person),
			func(i: int) -> void: s.first_person = i == 1],
		["[perspective_view]", ["[off]", "30°", "50°", "70°"],
			func() -> int: return s.perspective,
			func(i: int) -> void: s.perspective = i],
		["[shadow_map]", Settings.SHADOW_MAPS.map(func(v: int) -> String: return str(v)),
			func() -> int: return s.shadow_map,
			func(i: int) -> void: s.set_shadow_map(i)],
		_section("hammer", "[tools]"),
		{"action": "[break_down_draw_calls]", "do": func() -> void:
			_to_the_game()
			game.draw_census.start()},
		{"action": "[what_is_drawn]", "leads": true, "do": func() -> void: open("parts")},
		{"action": "[shader_probe]", "leads": true, "do": _run_probe},
		{"action": "[shader_probe_again]", "do": func() -> void:
			ShaderProbe.clear()
			_run_probe(), "confirm": true},
		{"action": "[ui_gallery]", "do": func() -> void: open_gallery()},
		{"action": "[screen_effects]", "do": func() -> void: open_screen_effects()},
		{"action": "[reload_mod_data]", "do": func() -> void: s.reload_mods()},
		{"action": Lang.f("[try_the_report]", [roundi(game.perf.TRY_MS / 1000.0)]), "do": func() -> void:
			_to_the_game()
			game.perf.try_stall()},
		_section("trash", "[danger]"),
		{"action": "[clear_all_data]", "do": func() -> void: s.wipe_all(), "confirm": true},
	]


## The `game` tab: the language, the clock, the weather and the deaths of a game of this device (set by the server on
## one), what the game does by itself, building, and what has to do with other players.
func _game_rows() -> Array:
	var s = game.settings
	var clock = game.clock
	return [
		["[language]", Lang.LANGS.map(func(l: Array) -> String: return l[1]),
			func() -> int: return maxi(0, Lang.LANGS.map(func(l: Array) -> String: return l[0]).find(Lang.code)),
			func(i: int) -> void:
				s.set_language(Lang.LANGS[i][0])
				_fill.call_deferred()],
		["[measures]", ["[as_the_device]", "[measures_metric]", "[measures_imperial]"],
			func() -> int: return int(s.values.units),
			func(i: int) -> void: s.set_value("units", i)],
		["[clock_format]", ["[as_the_device]", "[clock_24]", "[clock_12]"],
			func() -> int: return int(s.values.clock_format),
			func(i: int) -> void: s.set_value("clock_format", i)],
		# The last day of a year: the day and the month cannot be taken for one another.
		["[date_format]", ["[as_the_device]"] + range(Measure.DATES.size()).map(func(i: int) -> String: return Measure.date_as(i, 31, 12, 2026)),
			func() -> int: return int(s.values.date_format),
			func(i: int) -> void: s.set_value("date_format", i)],
		# The pause menu over a game on this device sent to the background (Away).
		["[pause_when_away]", ["[off]", "[on]"],
			func() -> int: return int(s.values.pause_away),
			func(i: int) -> void: s.set_value("pause_away", i == 1)],
		_section("clock", "[time_and_weather]"),
		# Shorter to the left, longer to the right (the user's pick, 2026-12-04): TIME_SPEEDS
		# goes from the slowest clock, so the row shows it backwards.
		["[day_length]", range(Settings.TIME_SPEEDS.size() - 1, -1, -1).map(func(i: int) -> String:
				return Lang.f("[min]", [roundi(clock.DAY_LENGTH / Settings.TIME_SPEEDS[i] / 60.0)])),
			func() -> int: return Settings.TIME_SPEEDS.size() - 1 - s.values.time_speed,
			func(i: int) -> void: s.set_value("time_speed", Settings.TIME_SPEEDS.size() - 1 - i), "", _solo_time],
		["[season_length]", Settings.SEASON_DAYS.map(func(d: float) -> String: return Lang.f("[n_days]", [str(roundi(d))])),
			func() -> int: return s.values.season_days,
			func(i: int) -> void: s.set_value("season_days", i), "", _solo_season],
		# Switches, as on the server's window (the user's ask, 2026-12-04).
		["[real_time]", ["[off]", "[on]"],
			func() -> int: return int(s.values.real_time),
			func(i: int) -> void: s.set_value("real_time", i == 1), "", _solo],
		["[real_season]", ["[off]", "[on]"],
			func() -> int: return int(s.values.real_season),
			func(i: int) -> void: s.set_value("real_season", i == 1), "", _solo],
		["[real_weather]", ["[off]", "[on]"],
			func() -> int: return int(s.values.real_weather),
			func(i: int) -> void: s.set_value("real_weather", i == 1), "", _solo],
	] + ([{"note": "[set_by_the_server]", "main": true}] if game.link.join_url != "" else []) + _death_rows() + _auto_rows() + [
		# The build mode: a door, a window, furniture from the bag set into the blueprint as a
		# ghost (built after its blocks) or set down at once (the user's pick, 2026-11-26, 2А).
		_section("hammer", "[building]"),
		["[things_from_the_bag]", ["[by_blueprint]", "[at_once]"],
			func() -> int: return int(s.values.build_things),
			func(i: int) -> void: s.set_value("build_things", i)],
		# A figure drawn on uneven ground cuts into a slope and stands on legs out of it (Plans.earthwork), or takes the
		# ground as it lies (the user's picks, 2026-11-26 and 2026-12-22).
		["[ground_under_a_figure]", ["[cut_and_legs]", "[as_it_lies]"],
			func() -> int: return int(s.values.build_level),
			func(i: int) -> void: s.set_value("build_level", i)],
		_section("team", "[other_players]"),
		# Invitations to a team from anyone in the world or only from one near (Team.sync_near_only:
		# told to the server played on now and to every server on joining).
		["[invitations]", ["[from_everyone]", "[only_from_those_near]"],
			func() -> int: return int(s.values.invites_near_only),
			func(i: int) -> void:
				s.set_value("invites_near_only", i == 1)
				game.team.sync_near_only()],
		# Where the asks of other players stand (AskList.PLACES).
		["[asks_place]", ["[asks_top]", "[asks_left]", "[asks_bottom]"],
			func() -> int: return clampi(int(s.values.asks_place), 0, 2),
			func(i: int) -> void: s.set_value("asks_place", i)],
		["[chat_and_gestures]", ["[online]", "[always]"],
			func() -> int: return int(s.values.solo_social),
			func(i: int) -> void: s.set_value("solo_social", i == 1)],
		# The words over the crosses and the sacks of deaths (SignLabels.show_deaths).
		["[death_words]", ["[hidden]", "[shown]"],
			func() -> int: return int(s.values.death_words),
			func(i: int) -> void: s.set_value("death_words", i == 1)],
	]


## «Смерть» of the `game` tab: what a death takes in the worlds of this device (Rules.death_loss) and what
## that means; on a server its own rule, faded.
func _death_rows() -> Array:
	var s = game.settings
	return [
		_section("map_grave", "[death]"),
		["[what_is_lost]", ServerWords.LOSSES.values(), _death_loss,
			func(i: int) -> void: s.set_value("death_loss", i), "", _solo, ServerWords.LOSSES_MEAN.values()],
	] + ([] if _solo() else [{"note": "[death_set_by_the_server]", "main": true}])


## Which of Rules.DEATH_LOSSES holds where the game is now.
func _death_loss() -> int:
	var s = game.settings
	return s.values.death_loss if _solo() else Rules.DEATH_LOSSES.find(game.rules.death_loss)


## «Автоматические действия» of the `game` tab: every switch of a thing the game does by itself
## (Settings.AUTOMATIONS and the pickup), under «Упрощённый режим» that turns them all on or off at once
## (Settings.set_simple_mode; lit while every one is on, the user's ask 2026-12-20).
func _auto_rows() -> Array:
	var s = game.settings
	return [
		_section("star", "[automatic_actions]"),
		["[simple_mode]", ["[off]", "[on]"],
			func() -> int: return int(s.simple_mode() == 1),
			func(i: int) -> void:
				s.set_simple_mode(i == 1)
				refresh.call_deferred()],
		# Which things lying near fly into the bag by themselves, past the load too (Gathering).
		["[auto_pickup]", ["[everything]", "[whats_there]", "[food_n2]", "[nothing]"],
			func() -> int: return s.values.pickup,
			func(i: int) -> void: s.set_value("pickup", i)],
		["[over_the_load]", ["[dont_take]", "[take]"],
			func() -> int: return int(s.values.pickup_heavy),
			func(i: int) -> void: s.set_value("pickup_heavy", i == 1)],
	] + _skip_rows() + [
		# The right tool from the bag into the hand by itself (AutoTool).
		["[take_the_right_tool]", ["[off]", "[on]"],
			func() -> int: return int(s.values.auto_tool),
			func(i: int) -> void: s.set_value("auto_tool", i == 1)],
		# A bed reaped is sown again from the bag or its harvest (ActionsFarm.resow).
		["[resow_when_reaping]", ["[off]", "[on]"],
			func() -> int: return int(s.values.resow),
			func(i: int) -> void: s.set_value("resow", i == 1)],
		# The body eats and drinks from the bag by itself when hungry or thirsty (QuickNeeds).
		["[eat_and_drink_by_itself]", ["[off]", "[on]"],
			func() -> int: return int(s.values.auto_eat),
			func(i: int) -> void: s.set_value("auto_eat", i == 1)],
		# A tap beyond the reach walks there and does what it does (TapWalk).
		["[walk_to_a_tap]", ["[off]", "[on]"],
			func() -> int: return int(s.values.tap_walk),
			func(i: int) -> void: s.set_value("tap_walk", i == 1)],
		# A thing whose parts are short made with them: the parts queued before it where
		# what is there makes them (decision 217; off by default, the user's pick 2026-12-19).
		["[make_with_parts]", ["[off]", "[on]"],
			func() -> int: return int(s.values.craft_parts),
			func(i: int) -> void: s.set_value("craft_parts", i == 1)],
		# A room drawn gets the ghost of a door of the bag in its wall on the player's side
		# (Plans.room_door; backlog 2з item 3, off by default).
		["[door_in_a_room]", ["[off]", "[on]"],
			func() -> int: return int(s.values.build_room_door),
			func(i: int) -> void: s.set_value("build_room_door", i == 1)],
		# «Создавать недостающие блоки»: the auto build queues what the blueprint near lacks,
		# with its parts, and waits for it (BuildMode.make_lacking; backlog 2з item 5, off by default).
		["[make_lacking_setting]", ["[off]", "[on]"],
			func() -> int: return int(s.values.build_make_lacking),
			func(i: int) -> void: s.set_value("build_make_lacking", i == 1)],
	] + _work_rows()


## «Автоматическая работа» of the `game` tab (the user's pick 2026-12-25: a switch each and one over them all): the lock on
## the action button and what it goes on with (WorkLock), faded while the lock is off, what the body sees to by itself
## (SelfCare) and following a player (FollowWalk). The one over them is lit while every one is on, as «Упрощённый режим».
func _work_rows() -> Array:
	var s = game.settings
	var locks := func() -> bool: return bool(s.values.work_lock)
	var row := func(title: String, key: String, may := Callable()) -> Array:
		return [title, ["[off]", "[on]"],
			func() -> int: return int(s.values[key]),
			func(i: int) -> void:
				s.set_value(key, i == 1)
				refresh.call_deferred()] + (["", may] if may.is_valid() else [])
	return [
		_section("work_lock", "[work_by_itself]"),
		["[all_of_these]", ["[off]", "[on]"],
			func() -> int: return int(s.works_on()),
			func(i: int) -> void:
				s.set_works(i == 1)
				refresh.call_deferred()],
		row.call("[work_lock]", "work_lock") + ["", Callable(), _lock_about()],
		row.call("[quarry_by_levels]", "work_quarry", locks),
		row.call("[plants_and_mowing]", "work_plants", locks),
		row.call("[seed_by_the_stump]", "work_seeds", locks),
		row.call("[fishing_and_panning]", "work_fish", locks),
		row.call("[sharpen_by_itself]", "auto_sharpen"),
		row.call("[torch_in_the_dark]", "auto_torch"),
		row.call("[bandage_by_itself]", "auto_bandage"),
		row.call("[follow_a_player]", "follow_player"),
	]


## How the lock on the action button is shut: by a finger, or by its key, named as it is bound now.
func _lock_about() -> String:
	var keys := Keys.names("work_lock")
	return "[work_lock_about]" if game.controls.touch or keys == "" else Lang.f("[work_lock_about_key]", [keys])


## The `other` tab: whether the detailed options show too (MainOptions), the saves put into a file and taken from one
## («Сохранения», _saves_rows), the consents to the journal's windows («Конфиденциальность») and, with them, the windows
## («Отладка», diag_rows) and the benchmark (_bench_rows), the mods' files taken from servers, and one's own mods.
func _other_rows() -> Array:
	var s = game.settings
	return [_all_switch()] + _saves_rows() + [
		# The consents to the journal's windows (docs/PRIVACY.md): asked when turned on
		# (ConsentWindow), taken back at a tap.
		_section("shield", "[privacy]"),
		["[analytics]", ["[off]", "[on]"],
			func() -> int: return int(s.analytics),
			func(i: int) -> void: _ask_consent("analytics", i == 1)],
		["[help_improve]", ["[off]", "[on]"],
			func() -> int: return int(s.improve),
			func(i: int) -> void: _ask_consent("improve", i == 1)],
		{"action": "[privacy_policy]", "leads": true, "do": func() -> void: open("privacy", "settings")},
	] + diag_rows() + _bench_rows() + [
		# The mods' files taken from servers (decision 189, ModCache): how much is
		# kept, and a button that empties it (but for the server played on now).
		_section("server", "[server_data]"),
		{"note": Lang.line("[mod_files_from_servers_s]", ["%.1f" % (ModCache.size() / 1048576.0)])},
		{"action": "[clear_server_data]", "confirm": true, "do": func() -> void:
			ModCache.clear(ModCache.in_use(Content.served))
			_fill.call_deferred()},
	] + _own_mods_rows()


## The `controls` tab: the controls card, the stick and the buttons of a touch screen or a computer's keys, and what
## turns the camera.
func _controls_rows() -> Array:
	var s = game.settings
	var touch: bool = game.controls.touch
	var rows := []
	# The controls card again (ControlsCard, Hud.open_controls): it stands over the world, so only in one.
	if game.ready_to_play and not (game.menu != null and game.menu.is_open):
		rows.append({"action": "[controls_card]", "id": "controls_card", "do": func() -> void: game.hud.open_controls()})
	if touch:
		rows += [
			_section("finger", "[stick_and_buttons]"),
			["[controls_size]", SIZES,
				func() -> int: return s.values.control_size,
				func(i: int) -> void: s.set_value("control_size", i)],
			["[controls_hand]", ["[right_handed]", "[left_handed]"],
				func() -> int: return int(s.values.left_handed),
				func(i: int) -> void: s.set_value("left_handed", i == 1)],
			["[stick_kind]", ["[stick_fixed]", "[stick_floating]"],
				func() -> int: return int(s.values.floating_stick),
				func(i: int) -> void: s.set_value("floating_stick", i == 1)],
			["[second_hand_upright]", ["[hidden]", "[shown]"],
				func() -> int: return int(s.values.second_hand),
				func(i: int) -> void: s.set_value("second_hand", i == 1)],
			# Faded and «нет» where the browser or the device cannot buzz (Safari, some phones' own browsers).
			# The steps of Vibration: off, only the important, the usual, all.
			["[vibration]", ["[off]", "[vibration_important]", "[vibration_usual]", "[everything]"],
				func() -> int: return int(s.values.vibration) if Vibration.supported() else -1,
				_set_vibration, "[no_n2]", Vibration.supported],
		]
	else:
		rows += [
			_section("keyboard", "[keyboard]"),
			{"action": "[keys_title]", "leads": true, "do": func() -> void: open("keys", "settings")},
			["[action_hints]", ["[off]", "[on]"],
				func() -> int: return int(s.values.action_hints),
				func(i: int) -> void: s.set_value("action_hints", i == 1)],
			["[key_hints]", ["[off]", "[on]"],
				func() -> int: return int(s.values.show_help),
				func(i: int) -> void: s.set_value("show_help", i == 1)],
		]
	rows.append(_section("eye", "[keys_camera]"))
	if touch:
		# Two fingers on the world turn the camera and, pinched, step «Масштаб» (CameraGestures; off by default).
		rows.append(["[two_finger_camera]", ["[off]", "[on]"],
			func() -> int: return int(s.values.camera_gestures),
			func(i: int) -> void: s.set_value("camera_gestures", i == 1)])
	rows += [
		# Hidden, folded into one button that opens the cross a while, or open (Hud.set_cross).
		["[camera_buttons]", ["[off]", "[cross_folded]", "[cross_open]"],
			func() -> int: return 0 if not s.values.camera_buttons else 1 + int(s.values.camera_cross),
			func(i: int) -> void: s.set_camera_cross(i)],
		# Hidden, folded into one button that opens the column a while, or open (Hud.set_level_fold).
		["[level_and_cut]", ["[off]", "[cross_folded]", "[cross_open]"],
			func() -> int: return 0 if not s.values.level_buttons else 1 + int(not s.values.level_folded),
			func(i: int) -> void: s.set_level_column(i)],
	]
	return rows


## The `interface` tab: how it looks, its hints, which buttons show and what the maps show.
func _interface_rows() -> Array:
	var s = game.settings
	var rows := [
		_section("cells", "[look]"),
		["[interface_size]", SIZES,
			func() -> int: return s.values.ui_size,
			func(i: int) -> void: s.set_value("ui_size", i)],
		["[minimap]", MAP_SIZES,
			func() -> int: return s.values.minimap_size,
			func(i: int) -> void: s.set_value("minimap_size", i)],
	]
	if game.controls.touch:
		# Where the bag's window stands on a phone held upright (Hud.set_low_windows).
		rows.append(["[windows]", ["[middle]", "[windows_over_bar]", "[windows_to_bottom]"],
			func() -> int: return clampi(int(s.values.low_windows), 0, 2),
			func(i: int) -> void: s.set_value("low_windows", i)])
	rows += [
		# Left alone, the buttons fade, then the always-on screen comes (HudFade).
		["[fade_when_idle]", ["[off]", "[fade_only]", "[fade_and_clock]"],
			func() -> int: return clampi(int(s.values.fade_hud), 0, 2),
			func(i: int) -> void: s.set_value("fade_hud", i)],
		_section("tip", "[hints]"),
		# The line «next step» of a newcomer's first day (NextStep).
		["[newcomer_hints]", ["[off]", "[on]"],
			func() -> int: return int(s.values.first_steps),
			func(i: int) -> void: s.set_value("first_steps", i == 1)],
		# The lights of the new and changed parts of the interface (NewsMarks) and the red dots
		# of something unread (Kit.dot): both, only the dots, none.
		["[news_marks]", ["[all_n2]", "[unread_only]", "[off]"],
			func() -> int: return clampi(int(s.values.news_marks), 0, 2),
			func(i: int) -> void:
				s.set_value("news_marks", i)
				_paint_news(page)],
		_section("menu", "[buttons_n2]"),
		["[photo_mode_button]", ["[hidden]", "[shown]"],
			func() -> int: return int(s.values.photo_button),
			func(i: int) -> void: s.set_value("photo_button", i == 1)],
		["[stats_button]", ["[hidden]", "[shown]"],
			func() -> int: return int(s.values.stats_button),
			func(i: int) -> void: s.set_value("stats_button", i == 1)],
		# What the maps show (MapLayers, the same switches as the whole map's window «Показывать на карте»).
		_section("map_layers", "[show_on_the_map]"),
	]
	for k: Array in MapLayers.KINDS:
		var kind: String = k[0]
		rows.append([k[2], ["[off]", "[on]"],
			func() -> int: return int(not MapLayers.parse(str(s.values.map_hidden)).has(kind)),
			func(i: int) -> void: s.show_on_map(kind, i == 1)])
	return rows


## The `sound` tab: the music and the sounds, each under its strip.
func _sound_rows() -> Array:
	var s = game.settings
	# The music and the sounds on one tab, each under its strip.
	return [
		_section("music", "[music]"),
		_volume_row("[volume]", "music_volume"),
		["[how_often]", ["[rarely]", "[sometimes]", "[often]"],
			func() -> int: return s.values.music_often,
			func(i: int) -> void: s.set_value("music_often", i)],
		_section("speaker", "[sounds]"),
		_volume_row("[volume]", "sound_volume"),
		_volume_row("[nature]", "nature_volume"),
		_volume_row("[interface]", "ui_volume"),
	]


## The `graphics` tab: the quality preset, the screen, light and shadows, the effects, fog.
func _graphics_rows() -> Array:
	var s = game.settings
	var rows := [
		# «Авто» first, then the presets from the best (Settings.QUALITIES goes the other
		# way, «авто» past them); «своё» when the settings are a mix of the player's own.
		["[quality]", ["[auto_quality]", "[high]", "[medium_quality]", "[low]"],
			func() -> int: return -1 if s.quality() < 0 else Settings.QUALITIES.size() - s.quality(),
			func(i: int) -> void: s.set_quality(Settings.QUALITIES.size() - i), "[custom_quality]"],
		_section("cells", "[screen_n2]"),
	]
	# A computer's window: with its frame, without one over the whole screen, or full
	# screen (Settings `window_mode`); a browser has full screen on or off.
	if s.can_window_mode():
		rows.append(["[screen_mode]", ["[windowed]", "[borderless_window]", "[full_screen]"],
			func() -> int: return s.values.window_mode,
			func(i: int) -> void: s.set_value("window_mode", i)])
	elif s.can_fullscreen():
		rows.append(["[full_screen]", ["[off]", "[on]"],
			func() -> int: return int(s.fullscreen()),
			func(i: int) -> void: s.set_fullscreen(i == 1)])
	rows.append_array([
		["[scale]", SIZES,
			func() -> int: return s.values.pixel_scale,
			func(i: int) -> void: s.set_value("pixel_scale", i)],
		# None, «ровно» (a divisor of the screen's rate the device keeps, FramePace), or a fixed rate.
		["[fps_limit]", Settings.FPS_LIMITS.map(func(v: int) -> String:
				return "[no_n2]" if v == 0 else "[steady_fps]" if v == Settings.STEADY_FPS else str(v)),
			func() -> int: return s.values.fps_limit,
			func(i: int) -> void: s.set_value("fps_limit", i)],
	])
	# A computer's vsync (Settings `vsync`): on, adaptive, off; a phone and a browser keep the screen's own pace.
	if s.can_window_mode():
		rows.append(["[vsync]", ["[on]", "[vsync_adaptive]", "[off]"],
			func() -> int: return s.values.vsync,
			func(i: int) -> void: s.set_value("vsync", i)])
	rows.append_array([
		["[screen_shake]", ["[off]", "[on]"],
			func() -> int: return int(s.values.shake),
			func(i: int) -> void: s.set_value("shake", i == 1)],
		["[fight_effects]", ["[off]", "[soft_effects]", "[bright_effects]"],
			func() -> int: return s.values.fight_fx,
			func(i: int) -> void: s.set_value("fight_fx", i)],
		_section("sun", "[light_and_shadows]"),
		# Every shadow in one row, the things' too (user 2026-12-11, Settings `shadow_quality`).
		["[shadow_quality]", ["[off]", "[low]", "[medium_quality]", "[high]", "[very_high]"],
			func() -> int: return s.values.shadow_quality,
			func(i: int) -> void: s.set_value("shadow_quality", i)],
		["[sun_rays]", ["[off]", "[on]"],
			func() -> int: return int(s.values.sun_rays),
			func(i: int) -> void: s.set_value("sun_rays", i == 1)],
		# Lighter trees (Settings `light_trees`, TreeVolumes.set_light): on in every preset, «подробные» by hand.
		["[trees_detail]", ["[detailed_trees]", "[light_trees]"],
			func() -> int: return int(s.values.light_trees),
			func(i: int) -> void: s.set_value("light_trees", i == 1)],
		["[contour_round_things]", ["[off]", "[on]"],
			func() -> int: return int(s.values.contour),
			func(i: int) -> void: s.set_value("contour", i == 1)],
		# The effects, from the weather everyone sees to the small touches (the user's
		# ask 2026-11-15); each goes off on «низкое», some on «среднее» (Settings.QUALITIES).
		_section("rain", "[effects]"),
		["[weather_and_fire]", ["[off]", "[on]"],
			func() -> int: return int(s.values.effects),
			func(i: int) -> void: s.set_value("effects", i == 1)],
		["[precipitation_in_depth]", ["[off]", "[on]"],
			func() -> int: return int(s.values.deep_fall),
			func(i: int) -> void: s.set_value("deep_fall", i == 1)],
		["[on_the_water]", ["[off]", "[rings_and_glints]", "[with_reflections]"],
			func() -> int: return s.values.water_fx,
			func(i: int) -> void: s.set_value("water_fx", i)],
		["[life_in_the_air]", ["[off]", "[on]"],
			func() -> int: return int(s.values.nature_fx),
			func(i: int) -> void: s.set_value("nature_fx", i == 1)],
		["[breath_and_dust]", ["[off]", "[on]"],
			func() -> int: return int(s.values.body_fx),
			func(i: int) -> void: s.set_value("body_fx", i == 1)],
		["[heat_shimmer]", ["[off]", "[on]"],
			func() -> int: return int(s.values.heat_fx),
			func(i: int) -> void: s.set_value("heat_fx", i == 1)],
		["[drops_on_the_screen]", ["[off]", "[on]"],
			func() -> int: return int(s.values.drops_fx),
			func(i: int) -> void: s.set_value("drops_fx", i == 1)],
		_section("fog", "[fog_and_haze]"),
		["[fog]", ["[simple]", "[on_the_ground]"],
			func() -> int: return int(s.values.fog),
			func(i: int) -> void: s.set_value("fog", i == 1)],
		["[haze_at_the_edge]", ["[off]", "[on]"],
			func() -> int: return int(s.values.edge_mist),
			func(i: int) -> void: s.set_value("edge_mist", i == 1)],
		# The retro looks go last: few players use them.
		_section("cells", "[retro_screen]"),
		["[screen_effect]", ["[off]", "[crt_soft]", "[crt_old]", "[crt_tape]", "[crt_lcd]", "[crt_lcd_dark]", "[crt_ink]"],
			func() -> int: return s.values.crt,
			func(i: int) -> void: s.set_value("crt", i)],
		["[chromatic_aberration]", ["[off]", "[on]"],
			func() -> int: return int(s.values.chroma),
			func(i: int) -> void: s.set_value("chroma", i == 1)],
		["[soft_glow]", ["[off]", "[glow_weak]", "[glow_strong]"],
			func() -> int: return s.values.soft_glow,
			func(i: int) -> void: s.set_value("soft_glow", i)],
		["[tilt_shift]", ["[off]", "[glow_weak]", "[glow_strong]"],
			func() -> int: return s.values.tilt_shift,
			func(i: int) -> void: s.set_value("tilt_shift", i)],
		["[palette]", ["[off]", "[fx_nes]", "[fx_1bit]", "[fx_cga]", "[fx_lilac]"],
			func() -> int: return s.values.palette,
			func(i: int) -> void: s.set_value("palette", i)],
		["[retro_pixel]", ["1×", "2×", "4×"],
			func() -> int: return s.values.retro_pixel,
			func(i: int) -> void: s.set_value("retro_pixel", i)],
	])
	return rows


## Whether the game is of this device (not on a server): on a server its clock and
## weather are the server's (HostScreen «Настройки»), and the rows that set them here
## are faded.
func _solo() -> bool:
	return game.link.join_url == ""


## Whether the day length works: in a game of this device whose clock does not follow
## the device's time.
func _solo_time() -> bool:
	return _solo() and not game.settings.value("real_time")


## Whether the season length works: in a game of this device whose seasons do not follow
## the device's calendar.
func _solo_season() -> bool:
	return _solo() and not game.settings.value("real_season")


## Whether the playtest switches work: on a server only while it lets the player cheat
## (Settings.may_cheat).
func _may() -> bool:
	return game.settings.may_cheat()


## Whether a playtest switch of the clock works: cheats allowed and the clock not
## following the device's time.
func _may_time() -> bool:
	return _may() and not game.settings.value("real_time")


## «Сохранения» (SavesFile): how many worlds are saved here, «Выгрузить в файл» (the worlds,
## the settings and one's own mods packed into a zip kept where the player says, on a phone in
## the folder the note names) and «Загрузить из файла» (asked first: a zip of saves taken in,
## its settings in place of these, then the game starts again from the menu); none where the
## system has no file dialogs.
func _saves_rows() -> Array:
	if not SavesFile.can_use():
		return []
	var about := Lang.line("[saves_file_about_phone_s]", [SavesFile.phone_folder()]) if OS.has_feature("android") \
		else "[saves_file_about]"
	return [
		_section("chest", "[saves]"),
		{"note": Lang.line("[worlds_saved_here_d]", [SavesFile.world_count()]), "main": true},
		{"note": about, "main": true},
		{"action": "[export_saves]", "do": _export_saves, "id": "export_saves"},
		{"action": "[import_saves]", "do": _import_saves, "id": "import_saves", "confirm": true},
	]


## «Выгрузить в файл»: the world in play saved first, the saves packed a few files a frame (the
## button says how far), then handed to the player (SavesFile.hand_over: the system's save
## dialog, the browser's download, a phone's Downloads); the button says how it went (on a
## phone, the folder).
func _export_saves() -> void:
	if _saves_job != null:
		return
	game.save.flush()
	var job := SavesFile.new()
	if not job.pack(SavesFile.PACKED):
		saves_told("export_saves", job.out.error, false)
		return
	_saves_job = job
	while not job.step(SAVES_STEP_MS):
		saves_told("export_saves", Lang.line("[packing_saves_d]", [job.percent()]))
		await get_tree().process_frame
	_saves_job = null
	var got := job.out
	saves_told("export_saves", "[export_saves]")
	SavesFile.hand_over(SavesFile.file_name(), func(where: String) -> void:
		if where == "":
			saves_told("export_saves", "[the_file_could_not_be_written]", false)
		elif OS.has_feature("android"):
			saves_told("export_saves", Lang.line("[saves_put_in_s_d]", [where, got.worlds]), true)
		else:
			saves_told("export_saves", Lang.line("[saves_exported_d_s]", [got.worlds, _megabytes(got.bytes)]), true),
		func() -> void: pass)


## «Загрузить из файла» (the second tap): a zip picked (SavesFile.pick), the world in play no more
## saved and the settings no more written, the saves taken a few files a frame (the button says
## how far, then what came), the player asked who goes on where the file brought another character of
## theirs (FileCharacter), and the game started again from the menu, which reads them anew.
## On a phone where only Godot's own picker could be shown, one left (or a file it gave no path
## for) has the button say where to pick.
func _import_saves() -> void:
	if _saves_job != null:
		return
	SavesFile.pick(_take_saves, _saves_not_picked if OS.has_feature("android") else Callable())


func _saves_not_picked() -> void:
	saves_told("import_saves", Lang.line("[pick_the_file_in_s]", [SavesFile.phone_folder()]))


## Takes the zip copied to SavesFile.COPY (or says `error`).
func _take_saves(error: String) -> void:
	if error != "" or _saves_job != null:
		if error != "":
			saves_told("import_saves", error, false)
		DirAccess.remove_absolute(SavesFile.COPY)
		return
	# The world in play saved as it is now (a world of the file saved earlier then stays), and
	# nothing written over what comes in until the game starts again.
	game.save.flush()
	var was: bool = game.save.active
	game.save.active = false
	game.settings.frozen = true
	var job := SavesFile.new()
	if not job.take(SavesFile.COPY):
		# One world, given by another player, has a place of its own.
		var why: String = "[a_file_of_one_world]" if SavesFile.kind_of(SavesFile.COPY) == SavesFile.ONE_WORLD else job.out.error
		DirAccess.remove_absolute(SavesFile.COPY)
		game.save.active = was
		game.settings.frozen = false
		saves_told("import_saves", why, false)
		return
	_saves_job = job
	while not job.step(SAVES_STEP_MS):
		saves_told("import_saves", Lang.line("[taking_saves_d]", [job.percent()]))
		await get_tree().process_frame
	DirAccess.remove_absolute(SavesFile.COPY)
	var got := job.out
	if got.files == 0:
		_saves_job = null
		game.save.active = was
		game.settings.frozen = false
		saves_told("import_saves", "[the_worlds_here_are_newer]" if got.kept > 0 else "[no_saves_in_the_file]", false)
		return
	if got.kept > 0:
		saves_told("import_saves", Lang.line("[saves_imported_d_kept_d]", [got.worlds, got.kept]), true)
	else:
		saves_told("import_saves", Lang.line("[saves_imported_d]", [got.worlds]), true)
	if got.mods > 0:
		game.settings.reload_mods()
	if job.asks():
		var called := job.called()
		var w := FileCharacter.new(called[0], called[1])
		w.add_to_group("system_menu")
		visible = false
		get_parent().add_child(w)
		var from_file: bool = await w.chosen
		job.settle(from_file)
	else:
		await get_tree().create_timer(SAVES_SHOWN).timeout
	game.restart(false)


## Says on button `id` of «Сохранения» how its work goes: `text`, lit as done (`ok` true), as
## failed (false), or as it was (null). Public: the screenshots show the buttons at work.
func saves_told(id: String, text: String, ok: Variant = null) -> void:
	var b: Button = _actions.get(id)
	if b == null or not is_instance_valid(b):
		return
	b.text = text
	if ok == null:
		UiStyle.plain(b)
	elif ok:
		UiStyle.succeed(b, true)
	else:
		UiStyle.arm(b, true)


## `bytes` in megabytes with one decimal, as a word of the player's language reads it.
static func _megabytes(bytes: int) -> String:
	return "%.1f" % (bytes / 1048576.0)


## One's own mods on a phone (ModFiles.extra_dir: a folder of the app laid over the
## game's mods): how many files are there, a button that unpacks a zip of mods picked with
## the system's file picker into it (ModImport) and one that deletes them; nothing where
## there is no such folder.
func _own_mods_rows() -> Array:
	if ModFiles.extra_dir == "":
		return []
	var rows := [_section("hammer", "[your_own_mods]"),
		{"note": Lang.line("[own_mod_files_d]", [ModFiles.extra().size()])}]
	if ModImport.can_pick():
		rows.append({"action": "[import_mods_from_a_zip]", "do": func() -> void: ModImport.pick(_imported)})
	if not ModFiles.extra().is_empty():
		rows.append({"action": "[delete_your_own_mods]", "confirm": true, "do": func() -> void:
			ModImport.clear(ModFiles.extra_dir)
			game.settings.reload_mods()
			_fill.call_deferred()})
	rows.append({"note": Lang.line("[a_zip_of_mods_laid]", [ModFiles.extra_dir])})
	return rows


## A zip of mods was unpacked (ModImport.unpack, `got`): the mods are read again and the
## player told how it went.
func _imported(got: Dictionary) -> void:
	if got.error != "":
		if game.hud != null:
			game.hud.toast(got.error)
		return
	game.settings.reload_mods()
	if game.hud != null:
		game.hud.toast(Lang.line("[mod_files_imported_d_left]", [got.files, got.skipped]))
	_fill.call_deferred()


## On a server, over the switches of a tab: that it does not let the player cheat and who lets
## (Settings.may_cheat), else `shared`, which of them change the world for everyone there.
func _cheats_note(shared := "") -> Array:
	if game.link.join_url == "":
		return []
	if not game.settings.may_cheat():
		return [{"note": "[cheats_are_off_here]" if game.link.mine() != null else "[cheats_you_may_not]", "main": true}]
	return [{"note": shared, "main": true}] if shared != "" else []


## «Читы» of the «Сервер» tab: the one setting of the server made here, as its window has it
## (HostScreen), whom it lets cheat, with a switch for each player of «выбранным»; of another
## server, whether it lets this player.
func _cheats_rows() -> Array:
	var link = game.link
	var rows := [_section("star", "[cheats]")]
	if link.mine() == null:
		rows.append({"note": "[cheats_you_may]" if game.settings.may_cheat() else "[cheats_you_may_not]"})
		return rows
	var whom: Array = link.CHEATS.keys()
	rows += [["[cheats_allow]", whom.map(func(k: String) -> String: return link.CHEATS[k][0]),
			func() -> int: return whom.find(link.host_cheats()),
			func(i: int) -> void:
				link.host_command("cheats " + whom[i])
				_refill.call_deferred()],
		{"note": link.CHEATS[link.host_cheats()][1]}]
	if link.host_cheats() != "listed":
		return rows
	var players: Array = link.cheat_players()
	for p: Array in players:
		rows.append({"player": p[0] if p[3] else "%s · %s" % [p[0], Lang.t("[not_in_the_game]")], "who": p[1],
			"shows": func() -> int: return int(link.cheat_players().any(func(o: Array) -> bool: return o[1] == p[1] and o[2])),
			"turns": func(i: int) -> void: link.host_command("cheats %s %s" % ["add" if i == 1 else "remove", p[1]])})
	if players.is_empty():
		rows.append({"note": "[players_come_here_as_they_join]"})
	return rows


## What the page tells of who may cheat: it is made anew once this changed (refresh).
func _cheats_now() -> Array:
	return [game.settings.may_cheat(), game.link.host_cheats(), game.link.cheat_players()]


## The page made anew where it stands scrolled.
func _refill() -> void:
	var at := scroll.scroll_vertical
	_fill()
	ScrollKeep.put(scroll, at)


## The «Сервер» tab: the playtest server on GitHub (started, joined, given an hour more,
## stopped) apart from the server this game is on or makes of its world (bots, its
## world, who may cheat there), each under its own heading.
func _server_rows() -> Array:
	var s = game.settings
	var joined: bool = game.link.join_url != ""
	var playtest: bool = joined and game.link.welcome_says("playtest")
	var host: bool = joined and (game.link.mine() != null or game.link.welcome_says("host"))
	var rows := [_section("server", "[test_server_github]")]
	if playtest:
		rows += [
			{"action": "[keep_the_server_an_hour]", "do": func() -> void: s.test_server("hour")},
			{"action": "[stop_the_test_server]", "do": func() -> void: s.test_server("stop"), "confirm": true},
		]
	else:
		rows += [
			{"action": "[start_the_test_server]", "do": func() -> void: s.start_test_server()},
			{"action": "[join_the_test_server]", "do": func() -> void: s.join_test_server()},
		]
	rows.append(_section("power", "[this_server]" if joined else "[your_own_server]"))
	if not joined:
		if s.can_host():
			rows += [{"note": "[bots_only_come_to_a]"},
				{"action": "[make_the_world_a_server]", "do": func() -> void: s.host_with_bot()}]
		else:
			rows.append({"note": "[your_own_server_and_bots]"})
		return rows
	if not playtest and not host:
		rows.append({"note": "[the_bots_and_the_world]"})
		return rows + _cheats_rows()
	rows += [
		{"action": "[add_a_bot]", "do": func() -> void: s.test_server("bot+")},
		{"action": "[remove_a_bot]", "do": func() -> void: s.test_server("bot-")},
		null,
		{"action": "[test_world_on_the_server]", "do": func() -> void: s.test_server("new test"), "confirm": true},
		{"action": "[new_world_on_the_server]", "do": func() -> void: s.test_server("new"), "confirm": true},
	]
	if game.link.mine() != null:
		# The server is made here: its worlds are this device's.
		for w: Dictionary in s.server_worlds():
			var called: String = Lang.f("[world_day]", [w.seed, w.day])
			if w.seed == WorldStore.TEST_SEED or w.seed == WorldStore.DEMO_SEED:
				called = "[test_world_n2]" if w.seed == WorldStore.TEST_SEED else "[demo_world_n2]"
			rows.append({"action": called,
				"do": func() -> void: s.test_server("world " + str(w.dir).get_file()), "confirm": true})
	else:
		rows.append({"action": "[the_servers_worlds_list_in]", "do": func() -> void: s.test_server("worlds")})
	if game.link.mine() != null:
		rows.append({"action": "[stop_the_server]", "do": func() -> void: game.link.stop_server(), "confirm": true})
	elif not playtest:
		rows.append({"action": "[stop_the_server]", "do": func() -> void: s.test_server("stop"), "confirm": true})
	if game.link.hosted == null:
		# A server that is its own process: files put over its mods' own, for the games that
		# join to take (decision 189).
		rows += [_section("hammer", "[test_mod]"),
			{"note": "[the_test_mod_changes_a]"},
			["[with_the_test_mod]", ["[off]", "[on]"],
				func() -> int: return int(s.test_mod()),
				func(i: int) -> void: s.set_test_mod(i == 1)],
			{"action": "[change_the_mod_and_reload]", "do": func() -> void: s.test_server("mod next")},
		]
	return rows + _cheats_rows()


## A row of the volume setting `key`, «выкл» to «100%» in Volumes.STEPS steps.
func _volume_row(name: String, key: String) -> Array:
	var s = game.settings
	var steps := ["[off]"]
	for i in range(1, Volumes.STEPS + 1):
		steps.append("%d%%" % (100 * i / Volumes.STEPS))
	return [name, steps,
		func() -> int: return s.values[key],
		func(i: int) -> void: s.set_value(key, i)]


## How tall `rows` (see section_rows) stand in the list in `columns` columns: the rows
## between gaps fill a grid, a line of it as tall as its tallest cell.
func _height(rows: Array, columns: int) -> int:
	var h := 0
	var children := 0
	var cells: Array[int] = []
	for r in rows + [null]:
		if r != null and not _is_section(r) and not (r is Dictionary and r.has("fold")):
			cells.append(_cell_height(r))
			continue
		if not cells.is_empty():
			for i in range(0, cells.size(), columns):
				h += cells.slice(i, i + columns).max() + (4 if i > 0 else 0)
			children += 1
			cells.clear()
	for r in rows:
		if r == null:
			h += GAP
			children += 1
		elif _is_section(r):
			h += maxi(Kit.SECTION_H, UiStyle.icon(r.section).get_height())
			children += 1
		elif r is Dictionary and r.has("fold"):
			h += FoldStrip.TALL + (_height(r.fold, columns) if r.get("open", false) else 0)
			children += 2
	return h + maxi(0, children - 1) * 4


## How tall row `r` of section_rows stands: what is said under its name counted, and a note's lines (_note).
func _cell_height(r: Variant) -> int:
	var noted: bool = r is Dictionary and r.has("note")
	var words: Variant = r.note if noted else _about_of(r)
	if words is String and words == "":
		return ARROW
	var key := [Lang.code, r is Array and ChoiceRows.switch_on(r[1]) >= 0, noted, words]
	if not _cells.has(key):
		_cells[key] = ceili(maxf(ARROW, UiStyle.text_tall([words], ROW_WIDTH)) if noted
			else choices.tall(r[1] if r is Array else [], words))
	return _cells[key]


## The heights worked out (_cell_height), by the language, the kind of the cell and its words: measuring them all takes a
## while on a phone, and the window asks for them each time it is laid out.
var _cells := {}


static func _is_section(r: Variant) -> bool:
	return r is Dictionary and r.has("section")


## A section strip of a page (Kit.section): its icon and name.
static func _section(icon: String, title: String) -> Dictionary:
	return {"section": icon, "title": title}


## The version of this build and its recent changes, newest first:
## {"version", "commit", "date", "changes": [{"pr", "date", "text", "texts": {code: text}}]}.
static func build_info() -> Dictionary:
	var info := {"version": "dev", "commit": "", "date": "", "changes": []}
	info.merge(Protocol.build_info(), true)
	return info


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


## «Сохранить» green while the playtest switches are as saved.
func _light_keep() -> void:
	var lit: bool = page == "test" and game.settings.test_kept()
	if lit != _kept_lit:
		_kept_lit = lit
		UiStyle.succeed(_keep, lit)


## Whether the page shown was opened from another one of this window: the arrow «Назад» goes back to it.
func _leads_back() -> bool:
	return page in SUB_PAGES and _back_to != ""


## The row of the page's buttons, while any of them shows.
func _show_buttons() -> void:
	_buttons.visible = _buttons.get_children().any(func(b: Control) -> bool: return b.visible)


func back() -> void:
	go_back()


func go_back() -> void:
	if _leads_back():
		open(_back_to)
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


## How wide the rows of every page stand: one or two columns.
func content_width() -> int:
	return _columns * ROW_WIDTH + (_columns - 1) * COLUMN_GAP


## Puts the rows in `n` columns; a page with tabs is as tall as its longest section, so
## the tabs do not move. Only the window takes that height (_tall), never the rows: rows
## made that tall scrolled every tab, the short ones too, once the window was lower.
func _set_columns(n: int) -> void:
	_columns = n
	for c in _grids():
		c.columns = n
	_pad_grids()
	_tall = _page_height(page, n)


## The tabs of page `which` (PAGES).
func tabs_of(which: String) -> Array:
	if which == "test" and not game.settings.testing_unlocked:
		return PAGES.test.filter(func(t: Array) -> bool: return t[0] in CHEAT_TABS)
	if which in SHARED_TABS:
		if diag == null:
			diag = DiagReport.new(game)
		return diag.tabs(which)
	if which == "changes":
		return CHANGE_TABS
	# A tab of detailed options alone comes with them (MainOptions).
	return PAGES.get(which, []).filter(func(t: Array) -> bool: return MainOptions.has_page("%s/%s" % [which, t[0]]))


## How tall the longest section of page `which` (see PAGES) stands in `n` columns, its part as the player left it (_opened)
## or `folded`.
func _page_height(which: String, n: int, folded := false) -> int:
	var tallest := 0
	for sec in tabs_of(which):
		if not sec[0] in LISTS:
			var rows := section_rows(sec[0])
			if not folded and _opened.has("%s/%s" % [which, sec[0]]) and not _part_of(rows).is_empty():
				rows.back().open = true
			tallest = maxi(tallest, _height(rows, n))
	return tallest


## One wrapped paragraph a change, as wide as the rows of the other pages: first what a newer
## build brings (Updates.coming), then what came since the build run before (Updates.is_new), then
## the rest, dimmed, each group under its strip.
func _add_changes(changes: Array) -> void:
	_changes_left = []
	for c: Dictionary in Updates.coming():
		_changes_left.append(c.merged({"group": "coming"}))
	for c: Dictionary in changes:
		_changes_left.append(c.merged({"group": "new" if Updates.is_new(c) else "old"}))
	if _changes_left.is_empty():
		list.add_child(_paragraph("[the_list_of_changes_appears]", UiStyle.MUTED))
		return
	_changes_pr = -1
	_changes_group_strips = _changes_left[0].group != "old"
	_changes_group = "" if _changes_group_strips else "old"
	_more_changes()


## «Итоги недели»: one week of `weeks` (newest first, tools/build_info.py) and of the newer build's
## (week_groups), the one `week_at` picks, under a row of its days between arrows to the older
## (left) and the newer (right) one. As in «Все изменения», a strip tells a week the update
## brings, one with changes since the build run before and, once either is there, the earlier
## ones, dimmed. Its text in the game's language (else English): the first line a headline,
## «@<icon> <title>» lines the strips of its parts (docs/WEEKLY_NEWS.md), «- » lines points of a
## list, the rest paragraphs.
func _add_weeks(weeks: Array) -> void:
	_changes_left = []
	weeks = week_groups(weeks, Updates.latest.get("weeks", []), Updates.merged_of(build_info()), Updates.before)
	if weeks.is_empty():
		list.add_child(_paragraph("[the_week_in_brief_appears]", UiStyle.MUTED))
		return
	week_at = clampi(week_at, 0, weeks.size() - 1)
	var w: Dictionary = weeks[week_at]
	# The earlier weeks dimmed only when there is something to tell them from.
	var strips := weeks.any(func(x: Dictionary) -> bool: return x.group != "old")
	var dim: bool = strips and w.group == "old"
	var bar := Kit.row(4)
	bar.custom_minimum_size.x = content_width()
	var older := Kit.icon_button("prev", "[older_week]", _turn_week.bind(1))
	older.disabled = week_at >= weeks.size() - 1
	bar.add_child(older)
	var days := Label.new()
	days.text = week_days(str(w.get("from", "")), str(w.get("to", "")))
	days.add_theme_color_override("font_color", UiStyle.MUTED if dim or (not strips and week_at > 0) else UiStyle.ACCENT)
	days.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	days.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	days.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(days)
	var newer := Kit.icon_button("next", "[newer_week]", _turn_week.bind(-1))
	newer.disabled = week_at == 0
	bar.add_child(newer)
	list.add_child(bar)
	if strips:
		list.add_child(_group_strip(w.group))
	var ink := UiStyle.MUTED if dim else UiStyle.INK
	var first := true
	for line: String in week_text(w).split("\n"):
		line = line.strip_edges()
		if line == "":
			continue
		if line.begins_with("@"):
			var cut := line.find(" ")
			var icon := line.substr(1, cut - 1) if cut > 0 else line.substr(1)
			var title := line.substr(cut + 1).strip_edges() if cut > 0 else ""
			list.add_child(Kit.section(icon if UiStyle.has_icon(icon) else "star", title, title))
		elif first or not line.begins_with("- "):
			list.add_child(_paragraph(line, ink))
		else:
			list.add_child(_point(line.substr(2), ink))
		first = false


## The weeks «Итоги недели» turns through, newest first, each with its "group" as a change's in
## «Все изменения»: "coming", a week only the newer build has (`latest`, the newer build's
## "weeks"); "new", a week of this build (`weeks`, merged `own`) ending after the build run before
## was merged (`before`, Updates.before); "old", the rest.
static func week_groups(weeks: Array, latest: Array, own: String, before: String) -> Array:
	var out := []
	var have := {}
	for w: Variant in weeks:
		if w is Dictionary:
			have[str(w.get("from", ""))] = true
	for w: Variant in latest:
		if w is Dictionary and not have.has(str(w.get("from", ""))):
			out.append(w.merged({"group": "coming"}))
	for w: Variant in weeks:
		if w is Dictionary:
			var fresh := before != "" and own != "" and str(w.get("to", "")) + "T23:59:59Z" > before
			out.append(w.merged({"group": "new" if fresh else "old"}))
	return out


## The arrows of «Итоги недели»: `by` weeks older (1) or newer (-1).
func _turn_week(by: int) -> void:
	week_at = maxi(0, week_at + by)
	_fill()


## The text of week `w` in the game's language, else English, else any.
static func week_text(w: Dictionary) -> String:
	var texts = w.get("texts", {})
	if not texts is Dictionary or texts.is_empty():
		return ""
	for code: String in [Lang.code, "en"]:
		if texts.has(code):
			return str(texts[code])
	return str(texts.values()[0])


## The days of a week as numbers, «14.12 – 20.12.2026», from its Monday and Sunday "YYYY-MM-DD".
static func week_days(from: String, to: String) -> String:
	var a := from.split("-")
	var b := to.split("-")
	if a.size() != 3 or b.size() != 3:
		return from + " – " + to
	return a[2] + "." + a[1] + " – " + b[2] + "." + b[1] + "." + b[0]


## A point of a list: a dot and its wrapped text beside it, as wide as the rows.
func _point(text: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var dot := UiStyle.label("•", UiStyle.ACCENT)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(dot)
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(content_width() - 6 - 8, 0)
	row.add_child(l)
	return row


## The strip over a group of changes (see _changes_group).
static func _group_strip(group: String) -> HBoxContainer:
	match group:
		"coming":
			var v := Lang.f("[update_to]", [Updates.latest.get("version", "")])
			return Kit.section("up", v, v)
		"new":
			var t := Lang.f("[new_since]", [Updates.before_version]) if Updates.before_version != "" \
					else Lang.t("[new_since_last_run]")
			return Kit.section("star", t, t)
	return Kit.section("clock", "[earlier]", "[earlier]")


## «Обновить»: the newer build (the web page reloads, the others download it).
func _update_game() -> void:
	Updates.update()
	_light_update()


## «Обновить», there while a newer build is out; while the browser takes that in, it says so, under a throbber.
func _light_update() -> void:
	_update.visible = page == "changes" and Updates.newer()
	_update.disabled = Updates.loading
	_update.text = "[loading]" if Updates.loading else "[update]"
	Kit.busy(_update, Updates.loading)
	_show_buttons()


## The build's line under the title; on «Что нового», while a newer build is asked for, that it is.
func _tell_version() -> void:
	_awaits = page == "changes" and Updates.asking()
	_throbber.visible = _awaits
	var info := build_info()
	_version.text = "[checking_for_updates]" if _awaits else Lang.f("[version]", [info.version, info.commit, info.date])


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


## The text of a change in the game's language, else English, else the one `text` holds (Russian
## in the lines written first; PRs give "What's new (xx)" lines per language, tools/build_info.py).
static func change_text(c: Dictionary) -> String:
	var texts = c.get("texts", {})
	if texts is Dictionary:
		for code: String in [Lang.code, "en"]:
			if texts.has(code):
				return str(texts[code])
	return str(c.get("text", ""))


## The next CHANGES_STEP changes at the end of the changes page.
func _more_changes() -> void:
	for c: Dictionary in _changes_left.slice(0, CHANGES_STEP):
		if c.group != _changes_group:
			_changes_group = c.group
			_changes_pr = -1
			list.add_child(_group_strip(c.group))
		if int(c.pr) != _changes_pr:
			_changes_pr = int(c.pr)
			list.add_child(_paragraph("#%d · %s" % [_changes_pr, merged_at(c)], UiStyle.ACCENT))
		# The old ones dimmed only when there is something to tell them from.
		var dim: bool = c.group == "old" and _changes_group_strips
		list.add_child(_change_line(str(c.get("kind", "new")), change_text(c), UiStyle.MUTED if dim else UiStyle.INK,
				content_width()))
	_changes_left = _changes_left.slice(CHANGES_STEP)


## Scrolled within a screen of the end of the changes made: the next ones.
func _on_scrolled(value: float) -> void:
	if page != "changes" or sections.changes != "all" or _changes_left.is_empty():
		return
	var bar := scroll.get_v_scroll_bar()
	if value + bar.page >= bar.max_value - scroll.size.y:
		_more_changes()


## Tab `key` of a window of the journal (`which`: "analytics" or "details", DiagReport): its
## paragraphs, «Отметки» with the field and the button of «Сообщить о проблеме», «Бенчмарк»
## with the last report. «Скопировать вкладку» takes the tab, «Скопировать всё» and
## «Поделиться» the whole window (DiagReport.page_text).
func _add_diag(which: String, key: String) -> void:
	tab_text = diag.tab_text(key, which)
	shown_text = diag.page_text(which)
	if key == "reports":
		_add_mark_field()
	var looks := {"ink": UiStyle.INK, "muted": UiStyle.MUTED, "danger": UiStyle.DANGER, "accent": UiStyle.ACCENT}
	for p: Array in diag.paragraphs(key):
		if p[1] == "strip":
			list.add_child(Kit.section("chart", p[0].trim_prefix("## "), p[0].trim_prefix("## ")))
		else:
			list.add_child(_paragraph(p[0], looks[p[1]]))


## «Сообщить о проблеме» on «Отметки»: a field for a few words and the button that marks the
## moment in the journal (DiagReport.mark), the window showing the mark at once.
func _add_mark_field() -> void:
	mark_field = Kit.field("[what_happened]", 0, 200)
	list.add_child(mark_field)
	mark = _add_action("[report_a_problem]", _mark_moment)


func _mark_moment() -> void:
	diag.mark(mark_field.text)
	_fill.call_deferred()


## «Что рисуется» (RenderToggles): a row for each part of the picture, shown or hidden,
## to find which of them draws a fault; «Показать всё» first.
func _add_parts() -> void:
	var toggles = game.render_toggles
	_add_action("[show_all]", func() -> void:
		toggles.show_all()
		refresh())
	_grid().add_child(_note("[what_is_drawn_note]"))
	for g: Array in toggles.groups():
		var name: String = g[0]
		_add_row(name, ["[shown]", "[hidden]"],
			func() -> int: return int(toggles.is_hidden(name)),
			func(i: int) -> void: toggles.set_hidden(name, i == 1))


## The section «Бенчмарк» of «Другое», with «Отладка» (the player's consent: the report is a
## tab of «Аналитика», DiagReport.tabs): what it does, the quick check on a second tap (BenchQuick), which runs
## (BenchPlans.KINDS: a switch each, any together) and «Запустить» on a second tap, or the case being timed while it
## runs (Benchmark).
func _bench_rows() -> Array:
	var bench = game.get("benchmark")
	if bench == null or not game.settings.analytics:
		return []
	if not bench.changed.is_connected(_bench_changed):
		bench.changed.connect(_bench_changed)
	var rows := [_section("gauge", "[benchmark]"), {"note": "[benchmark_note]"}]
	if bench.running:
		rows.append({"note": Lang.f("[benchmark_progress]", [bench.step, bench.steps]) + "\n" + bench.case_name})
	else:
		# The quick check by itself, one tap from here whatever is turned on below (the user's ask 2026-12-26).
		rows.append({"action": "[benchmark_quick]", "about": "[benchmark_quick_note]", "confirm": true,
			"do": func() -> void: bench.run([bench.Quick.KIND]), "works": bench.can_start(), "id": "bench_quick"})
		# Which runs, any of them together (the user's asks 2026-12-13): a switch each, what it times under it, then how
		# many cases those turned on time and about how long.
		for i in bench.KINDS.size():
			var k: String = bench.KINDS[i]
			rows.append([bench.KIND_NAMES[i], ["[off]", "[on]"],
				func() -> int: return int(bench.is_picked(k)),
				func(on: int) -> void:
					bench.pick(k, on == 1)
					_bench_picked(), "", Callable(), bench.KIND_NOTES[i]])
		rows.append({"note": _bench_count(), "id": "bench_count"})
		rows.append({"action": "[run_benchmark]", "do": func() -> void: bench.run(bench.picked), "confirm": true,
			"works": bench.can_start() and not bench.picked.is_empty(), "id": "bench_run"})
	return rows


## What the runs turned on in «Бенчмарк» time: how many cases and about how long (Benchmark.estimate).
func _bench_count() -> String:
	var bench = game.benchmark
	if bench.picked.is_empty():
		return "[benchmark_none_picked]"
	var est: Array = bench.estimate(bench.picked)
	return Lang.f("[benchmark_picked]", [est[0], est[1]])


## A run turned on or off in «Бенчмарк»: the count under the switches and «Запустить» follow it, the page not made
## anew (it would scroll back to its top).
func _bench_picked() -> void:
	var note: Label = _noted.get("bench_count")
	if note != null and is_instance_valid(note):
		note.text = _bench_count()
	var b: Button = _actions.get("bench_run")
	var bench = game.benchmark
	if b != null and is_instance_valid(b):
		b.disabled = not bench.can_start() or bench.picked.is_empty()
		b.modulate.a = 0.4 if b.disabled else 1.0


## The last benchmark's report: its tab of «Аналитика», «Назад» to «Другое», where it was
## started (Benchmark, at the end of a run).
func show_benchmark() -> void:
	sections["settings"] = "other"
	sections["analytics"] = "bench"
	open("analytics" if game.settings.analytics else "settings", "settings")


## A case started or the run ended: «Другое» shows it, «Аналитика» its tab.
func _bench_changed() -> void:
	if visible and (page == "settings" and sections.settings == "other" or page == "analytics"):
		_fill()


## «Очистить» on a tab of the journal's windows (DiagReport.CLEARS).
func _clear_tab() -> void:
	if diag == null:
		diag = DiagReport.new(game)
	diag.clear(sections[page])
	_asks.disarm()
	_fill()


## «Проверка шейдеров»: draws the shaders one at a time (ShaderProbe), going on after
## the step the last run crashed on; its page shows each step as it ends.
func _run_probe() -> void:
	if _probe == null:
		_probe = ShaderProbe.new()
		_probe.stepped.connect(_probe_stepped)
		_probe.finished.connect(_probe_stepped)
		_probe.tree_exited.connect(func() -> void: _probe = null)
		game.add_child(_probe)
	open("probe", "test")


func _probe_stepped() -> void:
	if visible and page == "probe":
		_fill()


## «Скопировать»: the text of the page shown into the clipboard.
func _copy_shown() -> void:
	_copy_text(copy, shown_text)


## Puts `text` into the clipboard; button `b` says so, green. A browser that let no copy
## through at once copies at the next tap on the page (Clipboard): the button asks for it
## and turns green once the text is there.
func _copy_text(b: Button, text: String) -> void:
	if Clipboard.copy(text):
		_copied(b)
		return
	b.text = "[copy_tap_again]"
	UiStyle.succeed(b, false)
	_wait_copied(b, COPY_WAIT)


func _wait_copied(b: Button, left: float) -> void:
	if not is_instance_valid(b) or b.text != "[copy_tap_again]" or left <= 0.0:
		return
	if Clipboard.copied():
		_copied(b)
		return
	get_tree().create_timer(0.2).timeout.connect(_wait_copied.bind(b, left - 0.2))


func _copied(b: Button) -> void:
	b.text = "[copied]"
	UiStyle.succeed(b, true)


## «Поделиться» («Скачать отчёт»): the whole report of the window shown to the phone's sharing as a file
## (another app may keep only the beginning of a long message), as words where no file could be lent.
func _share_shown() -> void:
	if not Share.file(shown_text, diag.file_name(page)):
		Share.text(shown_text)


## When change `c` was merged, in this device's time: "2026-10-23 18:32"; only the date
## for a build from before the time was kept.
static func merged_at(c: Dictionary) -> String:
	var utc := str(c.get("merged", ""))
	if utc == "":
		return str(c.get("date", ""))
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	if OS.has_feature("web"):
		# The browser knows the player's time zone surely.
		bias = int(JavaScriptBridge.eval("-new Date().getTimezoneOffset()", true))
	var t := Time.get_unix_time_from_datetime_string(utc.trim_suffix("Z")) + bias * 60
	return Time.get_datetime_string_from_unix_time(t, true).left(16)


## A line of «Что нового» with the icon of its kind (CHANGE_KINDS) in front; `width` 0
## keeps it to its text.
func _change_line(kind: String, text: String, color: Color, width: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon("change_" + (kind if CHANGE_KINDS.has(kind) else "new"))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.custom_minimum_size = Vector2(8, UiStyle.FONT_SIZE)
	row.add_child(icon)
	var l := UiStyle.label(text, color)
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width - 8 - 6, 0)
	row.add_child(l)
	return row


func _paragraph(text: String, color: Color) -> Label:
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(content_width(), 0)
	return l


## A row "name ‹ value ›"; `other` is shown when `getter` gives -1 (none of `values`);
## while `works` (if given) says false the row is faded and its arrows do nothing; `about` stands
## under its name (_about_of).
## A row of SCALES stops at its ends, the arrow towards the end it is at off.
func _add_row(name: String, values: Array, getter: Callable, setter: Callable, other := "", works := Callable(),
		about: Variant = "") -> void:
	var opts := {"other": other, "works": works, "wrap": true, "stop": name in SCALES}
	if about is Array or about != "":
		opts.about = about
	var row := choices.add(_grid(), name, values, getter, setter, opts)
	if _filled.begins_with("settings/"):
		# Its novelty mark's id (NewsMarks): "settings/<tab>/<name's key>".
		row.set_meta("news_id", "%s/%s" % [_filled, MainOptions.bare(name)])


## What is said under the name of row `r` (section_rows) or under its button: its own text, or texts, one for each value
## (its seventh element), else the one ABOUT has; "" for none.
static func _about_of(r: Variant) -> Variant:
	if r is Array:
		return r[6] if r.size() > 6 else ABOUT.get(r[0], "")
	return r.get("about", ABOUT.get(r.get("action", ""), "")) if r is Dictionary else ""


## A button as wide as a row that does `action` once (a way into the test world), `about` it under it; with
## `confirm` only when tapped twice. Returns the button.
func _add_action(text: String, action: Callable, confirm := false, about := "") -> Button:
	var b := Kit.button(text, Callable(), ROW_WIDTH, ARROW)
	# As wide as the rows: the column's whole width (UiStyle.inset's room on each side).
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if confirm:
		_asks.guard(b, action)
	else:
		b.pressed.connect(action)
	_grid().add_child(b if about == "" else ChoiceRows.told(b, about, ROW_WIDTH))
	return b


## A marker (game.markers, `i`) as a row: its colour, its name (the colour's when it has
## none) and column, and a button that takes the player there and back into the game.
func _add_marker(i: int) -> void:
	var m: Dictionary = game.markers.list[i]
	_add_place(Markers.color_of(m), m.name if m.name != "" else Markers.COLORS[m.color][0], m.cell,
		"[teleport_to_a_marker]")


## The row of the typed place: "X [..] Y [..]" and a button that takes the player to that
## column, at the height of its ground (Character.travel_to_column), as a marker's does.
## Pasting "x -2627, y -1974" (as «Подробные данные» → «Место» shows it) into either field fills both.
func _add_coords() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(ROW_WIDTH, ARROW)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid().add_child(row)
	var fields: Array[LineEdit] = []
	for axis: String in ["X", "Y"]:
		var l := UiStyle.label(axis)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		var f := Kit.field("", 0.0, 24, ARROW)
		f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
		row.add_child(f)
		fields.append(f)
	var b := Kit.button("[go]", Callable(), 0, ARROW)
	b.tooltip_text = "[teleport_to_coordinates]"
	b.disabled = not game.settings.may_cheat()
	b.modulate.a = 0.4 if b.disabled else 1.0
	b.pressed.connect(func() -> void:
		var cell: Variant = parse_coords(fields[0].text, fields[1].text)
		if cell == null:
			game.hud.toast("[enter_the_coordinates]")
			return
		game.character.travel_to_column(cell)
		close()
		if get_tree().paused:
			game.hud.toggle_menu())
	row.add_child(b)


## The columns a move goes to (Moving.at_x, at_z), typed: empty for near where the player was in that world, or its
## spawn.
func _add_move_coords() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(ROW_WIDTH, ARROW)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid().add_child(row)
	var l := UiStyle.label("[move_to_x_y]")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	for axis: String in ["x", "z"]:
		var f := Kit.field(Moving.at_x if axis == "x" else Moving.at_z, 0.0, 24, ARROW)
		f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
		f.placeholder_text = "X" if axis == "x" else "Y"
		f.text_changed.connect(func(t: String) -> void:
			if axis == "x":
				Moving.at_x = t
			else:
				Moving.at_z = t)
		row.add_child(f)


## The column typed as `x` and `y`: whole numbers, or the two numbers of a line like
## "x -2627, y -1974" in `x`; null when there are not two numbers.
static func parse_coords(x: String, y: String) -> Variant:
	var found := []
	var re := RegEx.create_from_string("-?\\d+")
	for text: String in [x, y]:
		for m in re.search_all(text):
			found.append(int(m.get_string()))
	var most := 1000000
	if found.size() < 2:
		return null
	var cell := Vector2i(found[0], found[1])
	if absi(cell.x) > most or absi(cell.y) > most:
		return null
	return cell


## A place as a row: a swatch of `color`, `name` and the column `cell`, and a button
## that takes the player there (its tooltip `tip`) and back into the game.
func _add_place(color: Color, name: String, cell: Vector2i, tip: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(ROW_WIDTH, ARROW)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid().add_child(row)
	row.add_child(Kit.swatch(color))
	# `name` is a key ("[red]", a respawn point's place): its words, first letter capital.
	var title := Lang.t(name)
	title = title.left(1).to_upper() + title.substr(1)
	var label := UiStyle.label("%s · X %d, Y %d" % [title, cell.x, cell.y])
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var b := Kit.button("[go]", Callable(), 0, ARROW)
	b.tooltip_text = tip
	# On a server a place is gone to as a cheat (Settings.may_cheat, travel_to_column).
	b.disabled = not game.settings.may_cheat()
	b.modulate.a = 0.4 if b.disabled else 1.0
	b.pressed.connect(func() -> void:
		game.character.travel_to_column(cell)
		close()
		if get_tree().paused:
			game.hud.toggle_menu())
	row.add_child(b)


## A line of muted text as wide as a row.
func _note(text: String) -> Label:
	var l := Kit.note(text, ROW_WIDTH)
	l.custom_minimum_size.y = ARROW
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## The grids of `list`, those of its folded part too.
func _grids() -> Array:
	var parts := list.get_children()
	if not _more.is_empty():
		parts += _more.part.column.get_children()
	return parts.filter(func(c: Node) -> bool: return c is GridContainer)


## Fills the last line of every grid of `list` with an empty cell as wide as a row, so a lone row
## stands as wide as the rows of a full line: the columns are one width however many rows there are.
func _pad_grids() -> void:
	for c: GridContainer in _grids():
		for k in c.get_children():
			if k.has_meta("pad"):
				c.remove_child(k)
				k.queue_free()
		var left: int = c.get_child_count() % c.columns
		for _i in range(0 if left == 0 else c.columns - left):
			var pad := Control.new()
			pad.set_meta("pad", true)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pad.custom_minimum_size.x = ROW_WIDTH
			pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.add_child(pad)


## The grid the next row goes into (see layout): the last one, or a new one after a gap.
func _grid() -> GridContainer:
	var last: Node = list.get_child(list.get_child_count() - 1) if list.get_child_count() > 0 else null
	if last is GridContainer:
		return last
	var grid := GridContainer.new()
	grid.columns = _columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", COLUMN_GAP)
	grid.add_theme_constant_override("v_separation", 4)
	list.add_child(grid)
	return grid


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


## Sets the vibration's step `i` and lets it be felt: a full bag's «no» for the
## important only, a new level's trill for the rest.
func _set_vibration(i: int) -> void:
	game.settings.set_value("vibration", i)
	Vibration.play(game, "full" if i == Vibration.IMPORTANT else "level")
