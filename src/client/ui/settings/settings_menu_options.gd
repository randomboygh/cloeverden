extends "res://src/client/ui/settings/settings_menu_base.gd"
## The settings window's part (SettingsMenu) with the rows of «Настройки»: Игра, Управление, Интерфейс, Графика, Звук.

const Keys := preload("res://src/client/input/keys.gd")
const MapLayers := preload("res://src/client/ui/map/map_layers.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Items := preload("res://src/shared/content/items.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
## The steps of the interface and the touch controls size.
const SIZES := ["[very_small]", "[small_ui]", "[normal_ui]", "[larger_n2]", "[large_ui]"]
## The minimap sizes (Minimap.SIDES).
const MAP_SIZES := ["[small_map]", "[normal_map]", "[large_map]"]

## "settings", "test", "changes", "analytics", "details", "privacy", "probe" or "parts":
## which page is shown.
var page := ""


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
		# How the cards look in the players' hands (CardFace).
		["[card_look]", ["[card_look_plain]", "[card_look_court]", "[card_look_forest]"],
			func() -> int: return clampi(int(s.values.card_look), 0, 2),
			func(i: int) -> void: s.set_value("card_look", i)],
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
			["[dash_way]", ["[dash_by_stick]", "[dash_by_button]"],
				func() -> int: return clampi(int(s.values.dash_by), 0, 1),
				func(i: int) -> void: s.set_value("dash_by", i)],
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
			["[dash_way]", ["[dash_by_keys]", "[dash_by_key]"],
				func() -> int: return clampi(int(s.values.dash_by), 0, 1),
				func(i: int) -> void: s.set_value("dash_by", i)],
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
		["[smooth_outlines]", ["[outlines_square]", "[outlines_softer]", "[outlines_smooth]"],
			func() -> int: return s.values.outlines,
			func(i: int) -> void: s.set_value("outlines", i)],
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


## A row of the volume setting `key`, «выкл» to «100%» in Volumes.STEPS steps.
func _volume_row(name: String, key: String) -> Array:
	var s = game.settings
	var steps := ["[off]"]
	for i in range(1, Volumes.STEPS + 1):
		steps.append("%d%%" % (100 * i / Volumes.STEPS))
	return [name, steps,
		func() -> int: return s.values[key],
		func(i: int) -> void: s.set_value(key, i)]


## Sets the vibration's step `i` and lets it be felt: a full bag's «no» for the
## important only, a new level's trill for the rest.
func _set_vibration(i: int) -> void:
	game.settings.set_value("vibration", i)
	Vibration.play(game, "full" if i == Vibration.IMPORTANT else "level")


## Brings the values shown up to date (SettingsMenu).
func refresh() -> void:
	pass


## Opens page `which`, «Назад» leading to page `back` (SettingsMenu).
func open(_which: String, _back := "test") -> void:
	pass


## Lights the dots of what is new on page `which` (settings_menu_list.gd).
func _paint_news(_which: String) -> void:
	pass
