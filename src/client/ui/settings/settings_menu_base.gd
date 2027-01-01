extends "res://src/client/ui/kit/window.gd"
## The settings window's first part (SettingsMenu, a chain of parts by topic): its tables, fields and helpers every page's
## rows use: a section's heading, a paragraph, a note, a button, who may change what, a page's rows and their keys.

const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const MainOptions := preload("res://src/client/ui/settings/main_options.gd")
const DiagReport := preload("res://src/client/ui/debug/diag_report.gd")
const KeysPage := preload("res://src/client/ui/settings/keys_page.gd")
const BenchPage := preload("res://src/client/ui/settings/bench_page.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
## Room for a name of 18 letters of the 8 px font; a longer one wraps onto a second line.
const NAME_WIDTH := 150
## Room for the longest value («песчаная буря»); anything longer is cut, so a value
## never widens its row and moves the window.
const ARROW := 32
const VALUE_WIDTH := Kit.ROW - NAME_WIDTH - 2 * ARROW - 3 * 2
## How long a button that asks first (TwoTap) waits for the second tap, in seconds.
const CONFIRM_WAIT := 4.0
## A row across, and the room between two columns of rows (see layout).
const ROW_WIDTH := Kit.ROW
const COLUMN_GAP := Kit.COLUMN_GAP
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
## The journal's windows (DiagReport): their tabs pictures, the one shown named, so they never
## widen the window (_make_tabs, _add_diag); as tall as the settings, whatever their tab.
const SHARED_TABS := ["analytics", "details"]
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
	"[card_bots]": "[card_bots_about]",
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
	"[card_look]": "[card_look_about]",
	"[fade_when_idle]": "[fade_when_idle_about]",
	"[news_marks]": "[news_marks_about]",
	"[newcomer_hints]": "[newcomer_hints_about]",
	"[death_words]": "[death_words_about]",
	"[map_shows_things]": "[map_shows_things_about]",
	"[map_shows_sacks]": "[map_shows_sacks_about]",
	"[map_shows_places]": "[map_shows_places_about]",
	"[map_shows_deposits]": "[map_shows_deposits_about]",
	"[map_shows_trail]": "[map_shows_trail_about]",
	"[map_shows_treasure]": "[map_shows_treasure_about]",
	"[map_shows_bells]": "[map_shows_bells_about]",
	"[map_shows_land]": "[map_shows_land_about]",
	"[map_shows_lairs]": "[map_shows_lairs_about]",
	"[map_shows_parts]": "[map_shows_parts_about]",
	"[map_shows_decor]": "[map_shows_decor_about]",
	"[level_and_cut]": "[level_and_cut_about]",
	"[stats_button]": "[stats_button_about]",
	"[dash_way]": "[dash_way_about]",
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
	"[smooth_outlines]": "[smooth_outlines_about]",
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

var game
## «Клавиши» (the "keys" page).
var _keys_page
## «Бенчмарк» (BenchPage).
var _bench_page
## What the journal's windows show (made when first opened).
var diag: DiagReport = null
var scroll: ScrollContainer
var list: VBoxContainer
## Rows of the page: {"key", "values": Array of String, "get": Callable, "set": Callable, "label": Label}
## The rows «name ‹ value ›» of the page shown (ChoiceRows of the kit).
var choices := ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
## The section of _kept whose rows `list` was made for ("settings/interface"), "" for a page built anew each time.
var _filled := ""
## The buttons that ask first: «Очистить журнал», «По умолчанию», the actions with "confirm".
var _asks := TwoTap.new(CONFIRM_WAIT)
## The part of the tab shown with its detailed options (_add_part), {} on a page without: {"part": FoldPart, "way": the
## tab ("settings/game"), "left": the rows of section_rows not built yet, "main": how many rows `choices` has without
## them, "marks": the ids of their novelty marks}.
var _more := {}
## Rows side by side: 2 on a wide screen too low for them in one column (see layout).
var _columns := 1


func _init(g) -> void:
	_keys_page = KeysPage.new(self)
	_bench_page = BenchPage.new(self)
	# A system window: the world behind blurs (Hud.SYSTEM_MENU), but not on «Графика».
	add_to_group("system_menu")
	game = g


## The rows of the folded part among `rows` (section_rows), none where there is none.
static func _part_of(rows: Array) -> Array:
	return rows.back().fold if not rows.is_empty() and rows.back() is Dictionary and rows.back().has("fold") else []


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


## Whether what is done to the world at once (its clock, a gift, a teleport) works: not from the main menu before a world
## is begun, where the switches kept for it work already.
func _may_now() -> bool:
	return game.net != null and _may()


## Whether a playtest pick of the hour works.
func _may_hour() -> bool:
	return _may_now() and _may_time()


## Whether a playtest switch of the clock works: cheats allowed and the clock not
## following the device's time.
func _may_time() -> bool:
	return _may() and not game.settings.value("real_time")


## On a server, over the switches of a tab: that it does not let the player cheat and who lets
## (Settings.may_cheat), else `shared`, which of them change the world for everyone there. Before a world is begun, that
## the faded ones wait for it.
func _cheats_note(shared := "") -> Array:
	if game.link.join_url == "":
		return [{"note": "[faded_ones_need_a_world]", "main": true}] if game.net == null else []
	if not game.settings.may_cheat():
		return [{"note": "[cheats_are_off_here]" if game.link.mine() != null else "[cheats_you_may_not]", "main": true}]
	return [{"note": shared, "main": true}] if shared != "" else []


## What the page tells of who may cheat: it is made anew once this changed (refresh).
func _cheats_now() -> Array:
	return [game.settings.may_cheat(), game.link.host_cheats(), game.link.cheat_players()]


## The page made anew where it stands scrolled.
func _refill() -> void:
	var at := scroll.scroll_vertical
	_fill()
	ScrollKeep.put(scroll, at)


static func _is_section(r: Variant) -> bool:
	return r is Dictionary and r.has("section")


## A section strip of a page (Kit.section): its icon and name.
static func _section(icon: String, title: String) -> Dictionary:
	return {"section": icon, "title": title}


## How wide the rows of every page stand: one or two columns.
func content_width() -> int:
	return _columns * ROW_WIDTH + (_columns - 1) * COLUMN_GAP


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


## Fills the window with the page it shows, anew (SettingsMenu).
func _fill() -> void:
	pass


## Every row of section `key`, the main ones and the rest (settings_menu_list.gd).
func _all_rows(_key: String) -> Array:
	return []
