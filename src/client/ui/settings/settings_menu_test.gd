extends "res://src/client/ui/settings/settings_menu_options.gd"
## The settings window's part (SettingsMenu) with the rows of «Тестирование»: Мир, Игрок, Пещеры, Маркеры, Сервер, and
## the fields that take the player to a place.

const Duels := preload("res://src/shared/game/people/duels.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Calendar := preload("res://src/shared/game/nature/calendar.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Moving := preload("res://src/client/game/moving.gd")
const Relocation := preload("res://src/shared/game/people/relocation.gd")
const Choices := preload("res://src/client/common/choices.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const HOURS := ["[night]", "[morning]", "[day_n5]", "[evening]"]
const HOUR_OF := [0.0, 7.0, 12.0, 19.0]
## Moonlight picks of the playtest page: name and light (see Settings.set_moon).
const MOONS := [["[new_moon]", 0.0], ["[crescent]", 0.4], ["[full_moon]", 1.0]]
## Wind picks of the playtest page (Settings.WIND_STRENGTHS, WIND_DIRS): the names, the
## first of each is the weather's own.
const WIND_NAMES := ["[by_itself]", "[wind_calm]", "[wind_breeze]", "[wind_fresh]", "[wind_gale]", "[wind_blizzard]"]
const WIND_DIR_NAMES := ["[by_itself]", "[wind_to_n]", "[wind_to_ne]", "[wind_to_e]", "[wind_to_se]", "[wind_to_s]",
	"[wind_to_sw]", "[wind_to_w]", "[wind_to_nw]"]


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
		{"action": "[call_a_whale]", "do": func() -> void: s.send_cheats({"whale": true}), "works": s.may_cheat()},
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
	] + _pilot_rows() + _duel_rows() + _card_rows() + [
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


## The section «Карты» of the `player` tab: bots may be called to a table for cards (Protocol.CARD_BOT).
func _card_rows() -> Array:
	var s = game.settings
	return [
		_section("cards", "[card_games]"),
		["[card_bots]", ["[off]", "[on]"],
			func() -> int: return int(s.card_bots),
			func(i: int) -> void: s.set_card_bots(i == 1), "", _may],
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
	# Before they are a cell, which keeps only the lower half of a long number.
	if found[0] < -most or found[0] > most or found[1] < -most or found[1] > most:
		return null
	return Vector2i(found[0], found[1])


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
