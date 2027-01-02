extends "res://src/client/ui/kit/window.gd"
## «Создать сервер» (plan/architecture/server.md, «Меню и экраны»; a computer, the Android app): the
## window of the server made in the game (ServerLink.hosted, LocalHost.host). Before it runs:
## four tabs joined as one (TabRow.tabs), the window as tall on each (its longest). «Персонаж»: the host's character (CharacterPage:
## the figure big, turned by a drag or left and right, and its name). «Мир»: «Новый мир…» (WorldSetup over this
## window, as in single play: the seed, the kind, the map, the mods; the world set up
## there comes first in the list, chosen, and is made when the server starts) over the
## saved worlds, a button each (the one played last first; the test world always among
## them, the demo world in developer mode only, a new one of the last seed when none of the player's own is saved), the chosen
## one lit; up and down choose too. «Настройки»: everything else a server takes (Config and its rules, Rules): the port,
## how many players, how often the world is saved, whom it lets cheat («Читы», _build_cheats),
## how long a day lasts, «Погода с улицы» (RealWeather), animal attacks, tool wear, where players may fight players
## («PvP»: выключен, по правам территорий, везде) and the fights' numbers, the land's
## numbers and its decay, «По умолчанию» (two taps); all from the server's settings file
## (LocalHost.server_settings), which the server writes back; what a setting does is said under its name where the
## name does not say it (ABOUT); all but the main ones (MainOptions) wait under a strip that opens them. «Сервер», the last: the
## server's name, a password, its message of the day (MotdField) and «Доступ из интернета» (a Cloudflare quick
## tunnel, Tunnel; where cloudflared is not here, TunnelAsk asks whether to download it), and under it «Запустить сервер» (on this tab only), which starts the game again with the server made and joined (ServerLink.host_server),
## The cross (or Escape) says `cancelled`. While it runs: the port and the players, the
## addresses for friends in the home network (one is copied by «Скопировать адрес», shared by «Поделиться адресом» on a phone), the
## address from the internet once the tunnel gives it, or how it stands (_tunnel_words), «Поделиться ссылкой» (SharePage)
## and «Скопировать ссылку»: the game's page that opens «Присоединиться» with it, the
## players with «Выгнать» and «В бан» (two taps), the server's last lines and a field for
## the host's commands (Server.command: give, tp, ban, whitelist…) on the tab «Сервер»;
## on the tab «Настройки» the same rows as before it runs, each change made at once
## (ServerMain.apply_settings; the port faded, it holds until the server starts again), the message of the day among
## them;
## the sections of «Настройки» parted by strips with an icon (Kit.section);
## on the tab «Доступ» «Только по списку», the list with «Убрать» and «Добавить», the
## blocked with «Разбанить» and «Заблокировать» (the same commands); «Играть» says `play` (into its world),
## «Остановить сервер» asks again and stops it (ServerLink.stop_server), the cross leaves it
## running. It covers the whole screen over a shade of the world behind (a window of the
## UI kit, its choices ChoiceRows, «Остановить сервер» a TwoTap). `game` is the Main node.

const PageEnd := preload("res://src/client/ui/kit/page_end.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const Share := preload("res://src/client/common/share.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const MainOptions := preload("res://src/client/ui/settings/main_options.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")
const WorldSetup := preload("res://src/client/ui/menu/world_setup.gd")
const CharacterPage := preload("res://src/client/ui/character/character_page.gd")
const MotdField := preload("res://src/client/ui/server/motd_field.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")
const ContinueAs := preload("res://src/client/ui/character/continue_as.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const FightsPage := preload("res://src/client/ui/server/fights_page.gd")
const LoadRow := preload("res://src/client/ui/server/load_row.gd")
const LoadPage := preload("res://src/client/ui/server/load_page.gd")
const BackupsPage := preload("res://src/client/ui/server/backups_page.gd")
const SharePage := preload("res://src/client/ui/server/share_page.gd")
const TunnelAsk := preload("res://src/client/ui/server/tunnel_ask.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const WORLD_FROM_FILE := "res://src/client/ui/menu/world_from_file.gd"

const WIDTH := Kit.ROW
const NAME_WIDTH := 80
const ROW_H := 30
const ARROW := 30
## The value between a choice's arrows: the rest of the window's width.
const VALUE_WIDTH := WIDTH - NAME_WIDTH - 2 * ARROW - 3 * 2
## Lines of the server's log kept in its well (scrolled to the newest), the well's
## height in lines, and seconds between two looks at the server.
const LOG_SHOWN := 20
## Letters of a command typed: the longest is the message of the day (Motd.MOST), its new lines written out.
const COMMAND_MOST := 1024
const LOG_TALL := 12
const REFRESH := 0.5
## Where players may fight players (Config.pvp), and their words.
const PVP_MODES := ["off", "land", "all"]
const PVP_TITLES := ["[off_pvp]", "[by_territories]", "[everywhere]"]
## The width of the button beside a name («Доступ»), of «Выгнать» and «В бан».
const NAME_BUTTON := 124
const PLAYER_BUTTON := 72
## The room of a player's ping before them.
const PING_WIDTH := 48
const OWNER_BUTTON := 148
## A name's room beside its buttons, at least: it takes what they leave of the row and is cut there, so that buttons with
## longer words (another language) do not widen the window, which would then be drawn smaller (KitWindow.shape).
const NAME_LEAST := 60
## Players a server may be set to take.
const PLAYER_COUNTS := [2, 4, 8, 16, 32]
## «Настройки»: the rows' names and values narrower, more of them in a row's width.
const SET_NAME := 110
const SET_VALUE := WIDTH - SET_NAME - 2 * ARROW - 3 * 2
## The choices of the tab «Настройки» (a value of the settings file that is none of them
## is shown among them): seconds between saves, minutes of a day, health a blow takes for
## each point of the weapon's power, minutes a newcomer is protected, seconds a fight
## holds, the land (Rules: territory_*), hours before abandoned land decays and between
## its stages, how it decays.
const SAVE_SECONDS := [10.0, 30.0, 60.0, 300.0]
## Hours between two copies of the world (Config.backup_every: -1 none, 0 one at each start) and how many are kept.
const BACKUP_HOURS := [-1.0, 0.0, 1.0, 3.0, 6.0, 12.0, 24.0]
const BACKUPS_KEPT := [3, 7, 14, 30]
const DAY_MINUTES := [4.0, 8.0, 20.0, 40.0, 80.0, 120.0, 240.0, 1440.0]
## Days of a season offered (Config.season_days).
const SEASON_DAYS := [3.0, 7.0, 14.0, 21.0, 28.0]
const PVP_DAMAGE := [1, 2, 4, 6, 8]
const NEWCOMER_MINUTES := [0, 30, 60, 120, 240, 480]
const FIGHT_SECONDS := [15.0, 30.0, 45.0, 60.0, 90.0, 120.0]
## The peaceful circle's radius (cells, shown in metres) and the seconds of protection after coming back to life.
const PEACE_RADIUS := [0, 16, 24, 32, 48, 64]
const REVIVE_SECONDS := [0.0, 15.0, 30.0, 60.0, 120.0]
const TERRITORY_START := [16, 32, 64, 128, 256]
const TERRITORY_PER_LEVEL := [0, 4, 8, 16]
const TERRITORY_RADIUS := [8, 12, 16, 24, 32, 48]
const TERRITORY_LEVELS := [2, 4, 8, 16]
const ABANDON_HOURS := [24.0, 48.0, 72.0, 120.0, 168.0]
const DECAY_HOURS := [6.0, 12.0, 24.0, 48.0]
## The most days a home is guarded for (0: as any land), the claims a newcomer may set (0: no limit) and the skill
## levels that give one more (0: none).
const HOME_DAYS := [0, 7, 14, 30, 60]
const CLAIMS := [0, 1, 2, 3, 5, 10]
const CLAIM_LEVELS := [0, 5, 10, 20, 30]
## Game days a stage of building decay takes (Rules.building_decay_days).
const BUILDING_DECAY_DAYS := [3.0, 5.0, 10.0, 20.0, 40.0]
const DECAY_MODES := ["rights", "radius", "both"]
const DECAY_TITLES := ["[rights]", "[radius]", "[rights_and_radius]"]
const DAY_LENGTH := Clock.DAY_LENGTH
## Milliseconds in which a server apart from the game has surely answered with what was changed here.
const HEARD_IN := 1500
## The rules (Rules.to_dict keys) the tab «Настройки» sets.
const WINDOW_RULES := ["animal_attacks", "tool_wear", "pvp", "pvp_damage", "newcomer_minutes", "fight_tag",
	"peace_radius", "revive_shield", "duels", "territory_start", "territory_per_level", "territory_radius", "territory_levels",
	"territory_abandon_hours", "territory_decay_hours", "territory_decay", "territory_home_days", "territory_claims",
	"territory_claim_levels", "building_decay", "building_decay_days", "death_loss"]

## What a setting does, said under its name where the name does not say it (as SettingsMenu.ABOUT); a list, a text for each value.
const ABOUT := {
	"[port]": "[port_about]",
	"[players_max]": "[players_max_about]",
	"[save_every]": "[save_every_about]",
	"[backup_every]": "[backup_every_about]",
	"[backup_keep]": "[backup_keep_about]",
	"[world_waits]": "[world_waits_about]",
	"[real_time]": "[real_time_about]",
	"[real_season]": "[real_season_about]",
	"[real_weather]": "[real_weather_about]",
	"[animals_attack]": "[animals_attack_about]",
	"PvP": ["[pvp_off_means]", "[pvp_land_means]", "[pvp_all_means]"],
	"[fight_damage]": "[fight_damage_about]",
	"[newcomer_shield]": "[newcomer_shield_about]",
	"[fight_lasts]": "[fight_lasts_about]",
	"[peace_circle]": "[peace_circle_about]",
	"[revive_shield]": "[revive_shield_about]",
	"[duels]": "[duels_about]",
	"[starting_land]": "[starting_land_about]",
	"[per_level]": "[per_level_about]",
	"[reach]": "[reach_about]",
	"[levels]": "[levels_about]",
	"[posts_at_first]": "[posts_at_first_about]",
	"[post_per_levels]": "[post_per_levels_about]",
	"[abandoned_after]": "[abandoned_after_about]",
	"[decay_step]": "[decay_step_about]",
	"[decay]": "[decay_about]",
	"[home_lasts]": "[home_lasts_about]",
	"[building_decay]": "[building_decay_about]",
	"[building_decay_stage]": "[building_decay_stage_about]",
}

## The tabs before it runs: «Персонаж», «Мир», then «Настройки» and «Сервер» with
## «Запустить сервер» (user 2026-12-01: the server's tab last).
const SETUP_SETTINGS := 2
const SETUP_SERVER := 3

signal cancelled
signal play

var game
## Holds the window's rows: it scrolls when they are taller than the screen (a landscape
## phone, a large interface).
var _scroll: ScrollContainer
## Which of the marked rows the player saw (_paint_news).
var _sight: ListSight
## Between the scroll and the rows: room for its bar while it scrolls.
var _room: MarginContainer
var _box: VBoxContainer
## The saved worlds to choose from ({dir, seed, settings, day, …}; a new one has "new"
## and its "mods", and "fresh" when it is made anew over a save of its seed), the one
## chosen, their buttons on «Мир».
var worlds: Array = []
var world := 0
var _world_list: VBoxContainer
## «Новый мир…» and «Кем продолжать?» open over this window (hidden meanwhile), or null.
var new_world_entry: Control = null
var who_entry: Control = null
## The rows of the tab shown (up and down, left and right go through them).
var _choices := ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
## The tabs, their pages and their rows; the tab shown.
var _tabs: HBoxContainer
var _pages: Array[VBoxContainer] = []
var _rows: Array = []
var _tab := 0
## «Персонаж» before it runs: the host's character.
var _character: CharacterPage = null
## The settings as the window has them (LocalHost.server_settings: Config's, `rules` Rules.to_dict).
var _set := {}
## «Настройки»: the strip (its icon and title) that waits for the first setting under it, whether the settings built now are
## the main ones (MainOptions) or the rest, the part that holds the rest, null while all show in their places, how many
## rows there are before it and the novelty marks' ids of those in it.
var _due := []
var _main_now := true
var _part: FoldPart
var _part_from := 0
var _part_marks := []
## «Читы» of «Настройки»: the players of «выбранным» and what is shown of them now (_show_cheats).
var _cheaters: VBoxContainer
var _shown_cheats := []
var _title: LineEdit
var _motd: MotdField
## When something was changed in «Настройки» of the server that runs last, in milliseconds of the game.
var _told_at := -HEARD_IN
var _port: LineEdit
var _password: LineEdit
var _tunnel: Switch
## «Отдельно от игры»: the server is made a process of its own (ServerLink.host_apart), on a computer.
var _apart: Switch
## The tunnel's state and its link's buttons while the server runs, the one that has cloudflared downloaded, the page of
## «Поделиться ссылкой» (null while it is shut), and the question about the download before the server starts.
var _tunnel_label: Label
var _tunnel_copy: Button
var _tunnel_share: Button
var _tunnel_get: Button
## «Поделиться адресом»: the same page for the home network, only where the device has sharing of its own (Share: the Android app).
var _home_share: Button
var _share: SharePage = null
var tunnel_entry: TunnelAsk = null
var _error: Label
## While the server runs: its state, its players and its log, looked at every REFRESH.
var _state: Label
var _people: VBoxContainer
var _log: Label
var _stop: Button
## «Перезапустить»: the server apart is of another version of the game.
var _again: Button
## «Запустить сервер» before it runs, shown on «Сервер» only.
var _start_button: Button = null
## «Остановить сервер» asks first.
var _asks := TwoTap.new()
var _clock := 0.0
var _shown_people = null
## The label of each player's ping, by their number.
var _pings := {}
var _log_scroll: ScrollContainer
## Where `_button` puts its buttons: the page being made, else the rows.
var _into: VBoxContainer = null
## «Доступ»: the switch «Только по списку», the names on the list and those blocked, as
## shown ([listed_only, listed, blocked]); «В бан» on a player's row asks first.
var _listed_only: Switch
var _listed: VBoxContainer
var _banned: VBoxContainer
var _shown_access = null
## «Бои»: the journal of the players' fights.
var _fights: FightsPage
var _bans := TwoTap.new(3.0)
## «Доступ»: who the owner is and who may become one (_fill_owner), as shown last.
var _owner_strip: Control
var _owner: Label
var _heirs: VBoxContainer
var _owns := TwoTap.new(4.0)
var _shown_owner = null
## «По умолчанию» of «Настройки» asks first (apart from «Остановить сервер»).
var _resets := TwoTap.new(4.0)
## «Нагрузка»: its line on the tab «Сервер» (null of a server of another version, which may tell it otherwise), the page it
## opens (null while it is shut) and what gives way to that page.
var _load_row: LoadRow = null
var _load: LoadPage = null
## «Копии мира»: its line there (null where there is none: a server of another version, a world not saved) and its page.
var _backups_row: Button = null
var _backups: BackupsPage = null
var _covered: Array[Control] = []
## The page shown over the tabs now (_show_over), null for none.
var _over: Control = null


func _init(g) -> void:
	game = g


func _ready() -> void:
	build()
	_box = Kit.column(6)
	# The rows scroll when they are taller than the screen (layout), the bar's room
	# beside them only then; the setup's tabs over them and its buttons under them.
	_room = MarginContainer.new()
	_room.add_child(_box)
	_scroll = Kit.scroll(_room, false)
	_sight = ListSight.new(_scroll)
	# The rows keep the settings' insets (the kit's rule), the bar's room beside them.
	UiStyle.inset_room(_room)
	if running():
		box.add_child(make_head("[server_running]"))
		_build_running()
	else:
		box.add_child(make_head("[create_a_server]"))
		_build_setup()
	show_fitted()
	# Rows shown or added later (an error, the players) fit the window again.
	_box.minimum_size_changed.connect(fit, CONNECT_DEFERRED)


func back() -> void:
	if _over != null:
		NewsMarks.saw(_sight)
		_show_over("", null)
		return
	close()


func close() -> void:
	NewsMarks.saw(_sight)
	cancelled.emit()


func _exit_tree() -> void:
	NewsMarks.saw(_sight)
	if game.link.apart() != null:
		game.link.apart().watched = false


## The server made here is running, in the game or apart from it.
func running() -> bool:
	return game.link.made_here() != null


## The server that runs is one apart from the game (ApartServer): what is shown of it is what it told last.
func _runs_apart() -> bool:
	return running() and game.link.made_here() == game.link.apart()


# --- Before it runs --------------------------------------------------------------

func _build_setup() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://server.cfg")
	_set = game.LocalHost.server_settings()
	if not cfg.has_section_key("server", "day_minutes"):
		# Never hosted yet: the day as long as in the host's own game («Длина суток»).
		_set.day_minutes = roundf(DAY_LENGTH / game.settings.time_speed() / 60.0)
	if not cfg.has_section_key("server", "season_days"):
		_set.season_days = game.settings.season_days()
	if not cfg.has_section_key("rules", "death_loss"):
		_set.rules.death_loss = game.settings.death_loss()
	worlds = WorldStore.list_worlds()
	if not worlds.any(func(w: Dictionary) -> bool: return w.seed != WorldStore.TEST_SEED and w.seed != WorldStore.DEMO_SEED):
		# No world of its own saved yet: the one the first screen sets up, new.
		worlds.push_front(_new_entry(false))
	if not worlds.any(func(w: Dictionary) -> bool: return w.seed == WorldStore.TEST_SEED):
		# The test world may be a server too, laid out anew when it has no save.
		worlds.append({"dir": "", "seed": WorldStore.TEST_SEED, "settings": {}, "day": 1})
	if not game.settings.testing_unlocked:
		# The demo world is offered in developer mode only, saved or not (WorldList).
		worlds = worlds.filter(func(w: Dictionary) -> bool: return w.seed != WorldStore.DEMO_SEED)
	elif not worlds.any(func(w: Dictionary) -> bool: return w.seed == WorldStore.DEMO_SEED):
		# There it may be a server too, built from its plan when it has no save.
		worlds.append({"dir": "", "seed": WorldStore.DEMO_SEED, "settings": {}, "day": 1})
	for i in worlds.size():
		if worlds[i].seed == game.world_seed and worlds[i].settings == game.world_options:
			world = i
	_make_tabs(["[character]", "[world_n3]", "[settings]", "[server_name]"])
	_rows = [ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW), _choices, ChoiceRows.new(SET_NAME, SET_VALUE, ARROW),
		ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)]
	# The host's own character (CharacterPage), the figure over its rows.
	_character = CharacterPage.new(WIDTH, false)
	_character.vertical = true
	_pages[0].add_child(_character)
	_build_worlds(_pages[1])
	_show_character()
	_build_settings(_pages[SETUP_SETTINGS], _rows[SETUP_SETTINGS])
	_build_making(_pages[SETUP_SERVER], _rows[SETUP_SERVER])
	_error = Kit.note(game.link.host_error, 0.0, UiStyle.DANGER)
	_error.visible = game.link.host_error != ""
	box.add_child(_error)
	# Only on «Сервер», the last tab: the server is started once all is set (user 2026-12-01).
	_start_button = _button("[start_the_server]", _start, true, false)
	box.add_child(_start_button)
	show_tab(0)


## «Мир»: «Новый мир…» over the worlds to choose from.
func _build_worlds(page: VBoxContainer) -> void:
	var ways := Kit.row(4)
	page.add_child(ways)
	ways.add_child(_button("[new_world_dots]", open_new_world, false, false))
	if SavesFile.can_use():
		var from := _button("[from_a_file_dots]", world_from_file, false, false)
		from.tooltip_text = "[from_a_file_tip]"
		NewsMarks.watch(from, "worlds/from_file")
		ways.add_child(from)
	for b: Button in ways.get_children():
		b.custom_minimum_size.x = 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
	page.add_child(Kit.caption("[worlds_to_host]"))
	_world_list = Kit.column(6)
	page.add_child(_world_list)
	page.add_child(Kit.note("[a_new_world_is_set_up]"))
	_fill_worlds()


## A button for each world of `worlds`, the chosen one lit.
func _fill_worlds() -> void:
	Kit.clear(_world_list)
	for i in worlds.size():
		var b := Kit.button(_world_title(worlds[i]), choose_world.bind(i), WIDTH, ROW_H + 4)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = _world_tip(worlds[i])
		if i == world:
			UiStyle.accent(b)
		_world_list.add_child(b)


## Makes world `i` of the list the server's.
func choose_world(i: int) -> void:
	if i < 0 or i >= worlds.size():
		return
	world = i
	_fill_worlds()
	_show_character()


## The characters the chosen world keeps for the player (OwnPlayer.look), with the world's time (`now`).
func _own_characters() -> Dictionary:
	var w: Dictionary = worlds[world]
	var two := OwnPlayer.look(str(w.dir), game.link.own_keys()) if str(w.dir) != "" and not w.get("new", false) else {}
	# The day alone is told by the list of worlds: its end, so none lived is fewer than there were.
	two.now = float(w.get("day", 1)) + 0.999
	return two


## «Персонаж»: the character the chosen world keeps for the player, or the looks of a new one.
func _show_character() -> void:
	var two := _own_characters()
	var which := "server" if two.get("single", {}).is_empty() else "single"
	if two.get("ask", false):
		which = "server" if two.played.server > two.played.single else "single"
		_character.show_saved(two[which], [], "[two_characters_asked_later]")
		return
	var record: Dictionary = two.get(which, {})
	_character.show_saved(record, SavedCharacter.facts(record, two.now), "[you_go_on_as_this_one]")


## A world not saved yet, of the seed, settings and mods «Новый мир» has now; `fresh`:
## a save of that seed and those settings is made anew in its place.
func _new_entry(fresh: bool) -> Dictionary:
	return {"dir": "", "seed": int(game.settings.value("world_seed")), "settings": game.settings.world_options(),
		"mods": game.settings.world_mods(), "day": 0, "new": true, "fresh": fresh}


## «Новый мир…»: WorldSetup over this window, which hides until it is left.
func open_new_world() -> void:
	if new_world_entry != null:
		return
	new_world_entry = WorldSetup.new(game)
	new_world_entry.finish = "[choose_this_world]"
	new_world_entry.with_character = false
	new_world_entry.done.connect(new_world_made)
	new_world_entry.cancelled.connect(_close_new_world)
	_cover(new_world_entry)


## «Из файла…»: a world another player gave (WorldFromFile), taken in and chosen.
func world_from_file() -> void:
	load(WORLD_FROM_FILE).ask(game, self, func(w: Dictionary) -> void:
		worlds = worlds.filter(func(o: Dictionary) -> bool: return o.dir != w.dir or o.dir == "")
		worlds.push_front(w)
		choose_world(0)
		show_tab(1))


## The game starts again from the menu, with this window open: the world it had began with is not that any more.
func start_again() -> void:
	game.link.show_host = true
	game.restart(false)


## Says `text` under the tabs: what became of a world's file.
func tell(text: String, ok := true) -> void:
	_error.text = text
	_error.add_theme_color_override("font_color", UiStyle.GOOD if ok else UiStyle.DANGER)
	_error.visible = text != ""


func _close_new_world() -> void:
	if new_world_entry != null:
		_uncover(new_world_entry)
		new_world_entry = null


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


## The world set up on «Новый мир» goes first in the list, chosen, in place of a new one
## chosen before and of its own save (made anew when the server starts, `fresh`).
func new_world_made(fresh: bool) -> void:
	var w := _new_entry(fresh)
	var dir := WorldStore.world_dir(w.seed, w.settings)
	worlds = worlds.filter(func(o: Dictionary) -> bool:
		return not o.get("new", false) and not (o.dir == dir and o.seed != WorldStore.TEST_SEED))
	worlds.push_front(w)
	world = 0
	_fill_worlds()
	_show_character()
	_close_new_world()
	show_tab(1)


## «Сервер»: the name, the password, the message of the day and the access from the internet.
func _build_making(page: VBoxContainer, rows: ChoiceRows) -> void:
	_title = _field(page, rows, "[title]", str(_set.title))
	_title.max_length = 32
	_password = _field(page, rows, "[password]", str(_set.password))
	_password.placeholder_text = "[no_password]"
	_build_motd(page)
	# A phone runs no cloudflared (Tunnel needs OS.execute_with_pipe): the home network only.
	var phone := not OS.has_feature("pc")
	_tunnel = Kit.check("[access_from_the_internet]", bool(_set.tunnel) and not phone, WIDTH, ROW_H)
	_tunnel.visible = not phone
	page.add_child(_tunnel)
	page.add_child(Kit.note("[players_from_the_home_network_phone]" if phone else "[players_from_the_home_network]"))
	_apart = Kit.check("[apart_from_the_game]", bool(_set.apart), WIDTH, ROW_H)
	_apart.visible = game.link.apart() != null
	_apart.set_meta("news_id", "host/server/apart_from_the_game")
	page.add_child(_apart)
	if _apart.visible:
		page.add_child(Kit.note("[apart_from_the_game_about]"))
		page.add_child(Kit.gap(4))
	page.add_child(Kit.note("[port_player_count_day_length]"))
	rows.refresh()


## «Настройки»: everything else the server takes (Config, its rules: Rules), each row with its value from the server's
## settings file: the main ones while «Показать все настройки» is off (MainOptions), then a strip that opens the rest under
## it; «По умолчанию» back to the defaults, of those folded too.
func _build_settings(page: VBoxContainer, rows: ChoiceRows) -> void:
	_main_now = true
	_add_settings(page, rows)
	if not MainOptions.all:
		var strip := FoldStrip.new("sliders", "[more_settings]")
		strip.custom_minimum_size.x = WIDTH
		strip.turned.connect(_turn_part)
		page.add_child(Kit.gap(4))
		page.add_child(strip)
		_part = FoldPart.new(strip, page.get_theme_constant("separation"))
		page.add_child(_part)
		rows.add_custom(strip.name_label(), func() -> void: _turn_part(not _part.open))
		_part_from = rows.rows.size()
		_part_marks = []
		_main_now = false
		_add_settings(_part.column, rows)
		strip.tell(str(_part_marks.size()))
		rows.fold(_part_from)
	var defaults := Kit.button("[defaults]", Callable(), WIDTH, ROW_H + 4)
	_resets.guard(defaults, _defaults)
	page.add_child(defaults)
	rows.refresh()


## The strip of «Настройки» was tapped: the rest of the settings open under it (`on`) or fold, the window along with them.
func _turn_part(on: bool) -> void:
	var rows: ChoiceRows = _rows[1 if running() else SETUP_SETTINGS]
	if on:
		rows.unfold()
	else:
		NewsMarks.saw(_sight, _part_marks)
		rows.fold(_part_from)
	_part.turn(on, self, _scroll)
	_paint_news()


## The settings built now (_main_now) into `page`, under the strips of their sections.
func _add_settings(page: VBoxContainer, rows: ChoiceRows) -> void:
	_strip("power", "[server_name]")
	if running() and _main_now:
		_build_called(page, rows)
	if _shows(page, "[port]"):
		_port = _field(page, rows, "[port]", str(_set.port), ABOUT["[port]"])
		_port.max_length = 5
		_port.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		if running():
			# It holds until the server starts again.
			_port.editable = false
			_port.tooltip_text = "[port_after_restart]"
	_pick(page, rows, "[players_max]", "max_players", PLAYER_COUNTS, _count)
	_pick(page, rows, "[save_every]", "autosave", SAVE_SECONDS, _seconds)
	_pick(page, rows, "[backup_every]", "backup_every", BACKUP_HOURS, BackupsPage.how_often)
	_pick(page, rows, "[backup_keep]", "backup_keep", BACKUPS_KEPT, _count)
	if running() and _main_now:
		_build_motd(page)
	_build_cheats(page, rows)
	_strip("sun_cloud", "[world_n3]")
	_pick(page, rows, "[day_length]", "day_minutes", DAY_MINUTES, _minutes)
	_pick(page, rows, "[season_length]", "season_days", SEASON_DAYS, _days)
	if game.link.apart() != null:
		# In the game alone (a phone) the host is always there.
		_check(page, rows, "[world_waits]", "wait_empty")
	_check(page, rows, "[real_time]", "real_time")
	_check(page, rows, "[real_season]", "real_season")
	_check(page, rows, "[real_weather]", "real_weather", "[the_weather_in_the_world]")
	_check(page, rows, "[animals_attack]", "animal_attacks")
	_check(page, rows, "[tool_wear]", "tool_wear")
	_strip("map_grave", "[death]")
	_pick(page, rows, "[what_is_lost]", "death_loss", ServerWords.LOSSES.keys(), func(k: String) -> String: return ServerWords.LOSSES[k],
		ServerWords.LOSSES_MEAN.values())
	_strip("shield", "[fights]")
	_pick(page, rows, "PvP", "pvp", PVP_MODES, func(m: String) -> String: return PVP_TITLES[PVP_MODES.find(m)])
	_pick(page, rows, "[fight_damage]", "pvp_damage", PVP_DAMAGE, _count)
	_pick(page, rows, "[newcomer_shield]", "newcomer_minutes", NEWCOMER_MINUTES, _minutes)
	_pick(page, rows, "[fight_lasts]", "fight_tag", FIGHT_SECONDS, _seconds)
	_pick(page, rows, "[peace_circle]", "peace_radius", PEACE_RADIUS, _metres)
	_pick(page, rows, "[revive_shield]", "revive_shield", REVIVE_SECONDS, _seconds)
	_check(page, rows, "[duels]", "duels")
	_strip("flag", "[land]")
	_pick(page, rows, "[starting_land]", "territory_start", TERRITORY_START, _count)
	_pick(page, rows, "[per_level]", "territory_per_level", TERRITORY_PER_LEVEL, _count)
	_pick(page, rows, "[reach]", "territory_radius", TERRITORY_RADIUS, _count)
	_pick(page, rows, "[levels]", "territory_levels", TERRITORY_LEVELS, _count)
	_pick(page, rows, "[posts_at_first]", "territory_claims", CLAIMS, _or_none.bind("[n_for_a_newcomer]", "[without_limit]"))
	_pick(page, rows, "[post_per_levels]", "territory_claim_levels", CLAIM_LEVELS, _or_none.bind("[per_skill_levels]", "[no_n2]"))
	_strip("clock", "[abandoned]")
	_pick(page, rows, "[abandoned_after]", "territory_abandon_hours", ABANDON_HOURS, _hours)
	_pick(page, rows, "[decay_step]", "territory_decay_hours", DECAY_HOURS, _hours)
	_pick(page, rows, "[decay]", "territory_decay", DECAY_MODES, func(m: String) -> String: return DECAY_TITLES[DECAY_MODES.find(m)])
	_pick(page, rows, "[home_lasts]", "territory_home_days", HOME_DAYS, _or_none.bind("[up_to_real_days]", "[as_any_land]"))
	_check(page, rows, "[building_decay]", "building_decay")
	_pick(page, rows, "[building_decay_stage]", "building_decay_days", BUILDING_DECAY_DAYS, _days)


## The server's name and password while it runs (before that they stand on «Сервер», _build_making): they hold once the
## field lets the keys go. Who plays stays; who comes in is asked the new password.
func _build_called(page: VBoxContainer, rows: ChoiceRows) -> void:
	_show_strip(page)
	_title = _field(page, rows, "[title]", str(_set.title))
	_title.max_length = ServerFacts.TITLE_MOST
	_title.focus_exited.connect(_put_title)
	_title.tree_exiting.connect(_put_title)
	_password = _field(page, rows, "[password]", str(_set.password), "[password_while_it_runs]")
	_password.placeholder_text = "[no_password]"
	_password.focus_exited.connect(_put_password)
	_password.tree_exiting.connect(_put_password)


func _put_title() -> void:
	var called := Protocol.clean_text(_title.text, ServerFacts.TITLE_MOST)
	if called == "":
		# A server goes by some name: the one it has.
		called = str(_set.title)
	_title.text = called
	if called != str(_set.title):
		_put("title", called)


func _put_password() -> void:
	if _password.text != str(_set.password):
		_put("password", _password.text)


## «Читы»: the one setting of whom the server lets use «Тестирование» (Config.cheats, ServerLink.CHEATS) and, while
## the server runs with «выбранным», a switch for each player (kept with the world by the command «cheats»).
func _build_cheats(page: VBoxContainer, rows: ChoiceRows) -> void:
	_strip("star", "[cheats]")
	if not _shows(page, "[cheats_allow]"):
		return
	var words: Dictionary = game.link.CHEATS
	var whom: Array = words.keys()
	var row := rows.add(page, "[cheats_allow]", whom.map(func(k: String) -> String: return words[k][0]),
		func() -> int: return whom.find(_cheats_now()), func(i: int) -> void: _set_cheats(whom[i]),
		{"stop": true, "wrap": true, "about": whom.map(func(k: String) -> String: return words[k][1])})
	row.set_meta("news_id", _news_id("[cheats_allow]"))
	_cheaters = Kit.column(4)
	page.add_child(_cheaters)
	_shown_cheats = []
	_show_cheats()


## Whom the server lets cheat: as it runs now, or as it is to start.
func _cheats_now() -> String:
	return game.link.host_cheats() if running() else str(_set.cheats)


func _set_cheats(whom: String) -> void:
	_set.cheats = whom
	if running():
		_run("cheats " + whom)
	_show_cheats()


## The players to switch «Читы» on for while it is «выбранным»: those on the server, then the ones let who are away; made
## anew only as they change.
func _show_cheats() -> void:
	var now := _cheats_now()
	var players: Array = game.link.cheat_players() if now == "listed" else []
	if _shown_cheats == [now, players]:
		return
	_shown_cheats = [now, players]
	Kit.clear(_cheaters)
	_cheaters.visible = now == "listed"
	if players.is_empty():
		_cheaters.add_child(Kit.note("[players_come_here_as_they_join]", WIDTH))
	for p: Array in players:
		var c := Kit.check(p[0] if p[3] else "%s · %s" % [p[0], Lang.t("[not_in_the_game]")], p[2], WIDTH, ROW_H)
		c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		c.toggled.connect(func(on: bool) -> void: _run("cheats %s %s" % ["add" if on else "remove", p[1]]))
		_cheaters.add_child(c)
	fit.call_deferred()


## The server's message of the day (MotdField): before it starts on «Сервер», kept with the rest by settings();
## while it runs on «Настройки», told to those who play once the host is done writing.
func _build_motd(page: VBoxContainer) -> void:
	_motd = MotdField.new(str(_set.motd), WIDTH)
	_motd.told.connect(_put_motd)
	page.add_child(_motd)


## The host wrote the message `text`. It alone goes to the server that runs (the other settings keep what the
## command `motd` may have written since: _live).
func _put_motd(text: String) -> void:
	_set.motd = text
	if running():
		game.link.apply_host_settings({"motd": text})


## A section strip of «Настройки» (Kit.section): it comes with the first setting under it (_shows).
func _strip(icon: String, title: String) -> void:
	_due = [icon, title]


## Puts the strip of the section begun (_strip) into `page`, unless it stands there.
func _show_strip(page: VBoxContainer) -> void:
	if _due.is_empty():
		return
	var strip := Kit.section(_due[0], _due[1], _due[1])
	strip.custom_minimum_size.x = WIDTH
	page.add_child(strip)
	_due = []


## Whether the setting called `caption` is one of those built now (_main_now), the strip of its section, as wide as the
## rows, put before it.
func _shows(page: VBoxContainer, caption: String) -> bool:
	if MainOptions.shows("host/settings", MainOptions.bare(caption)) != _main_now:
		return false
	if not _main_now:
		_part_marks.append(_news_id(caption))
	_show_strip(page)
	return true


## The rules «Настройки» shows, of `_set.rules`: the playtest's switches (free building,
## instant crafting) are left as the server has them.
func _rules_shown() -> Dictionary:
	var out := {}
	for k in WINDOW_RULES:
		if _set.rules.has(k):
			out[k] = _set.rules[k]
	return out


## The setting `key` of `_set` (or its rules), as the server's settings file has it.
func _value(key: String) -> Variant:
	return _set.rules[key] if _set.rules.has(key) else _set[key]


func _put(key: String, v: Variant) -> void:
	if _set.rules.has(key):
		_set.rules[key] = v
		_live({"rules": {key: v}})
	else:
		_set[key] = v
		_live({key: v})


## While the server runs, `values`, what «Настройки» changed and no more, take effect at once (ServerMain.apply_settings;
## «Читы» by the command of its own, _set_cheats).
func _live(values: Dictionary) -> void:
	if running():
		_told_at = Time.get_ticks_msec()
		game.link.apply_host_settings(values)


## The rules of «Настройки» as the server that runs plays by them now: «Тестирование» changes some of them too. What was
## changed here is not looked at till the server has surely heard of it.
func _take_rules() -> void:
	if Time.get_ticks_msec() - _told_at < HEARD_IN:
		return
	var now: Dictionary = game.link.host_rules()
	var other := false
	for k: String in WINDOW_RULES:
		if now.has(k) and _set.rules.has(k) and now[k] != _set.rules[k]:
			_set.rules[k] = now[k]
			other = true
	if other:
		_rows[1].refresh()


## A row «name ‹ value ›» choosing setting `key` among `options` (the file's value among
## them, in its place, when it is none of them), each shown by `word`; `about` stands for what ABOUT says of it.
func _pick(page: VBoxContainer, rows: ChoiceRows, caption: String, key: String, options: Array, word: Callable, about = null) -> void:
	if not _shows(page, caption):
		return
	var list := options.duplicate()
	var now: Variant = _value(key)
	if not _has(list, now):
		list.append(now)
		if not now is String:
			list.sort()
	var opts := {"stop": true, "wrap": true}
	about = ABOUT.get(caption) if about == null else about
	if about != null:
		opts.about = about
	var row := rows.add(page, caption, list.map(word), func() -> int: return _find(list, _value(key)),
		func(i: int) -> void: _put(key, list[i]), opts)
	row.set_meta("news_id", _news_id(caption))


## The mark (NewsMarks) of the setting called `caption`.
static func _news_id(caption: String) -> String:
	return "host/settings/" + MainOptions.bare(caption)


## Where `v` is in `list`, numbers compared as numbers (the file gives 40.0 for 40).
static func _find(list: Array, v: Variant) -> int:
	for i in list.size():
		if typeof(v) == typeof(list[i]) and v == list[i]:
			return i
		if (v is int or v is float) and (list[i] is int or list[i] is float) and is_equal_approx(float(v), float(list[i])):
			return i
	return -1


static func _has(list: Array, v: Variant) -> bool:
	return _find(list, v) >= 0


## A switch for setting `key`, `tip` the tooltip of all its parts (ButtonTips asks the part under the pointer alone).
func _check(page: VBoxContainer, rows: ChoiceRows, caption: String, key: String, tip := "") -> void:
	if not _shows(page, caption):
		return
	var row := rows.add(page, caption, ["[off]", "[on]"], func() -> int: return int(bool(_value(key))),
		func(i: int) -> void: _put(key, i == 1), {"about": ABOUT[caption]} if ABOUT.has(caption) else {})
	row.set_meta("news_id", _news_id(caption))
	var made: Dictionary = rows.rows.back()
	for part: Control in [made.name, made.words, made.switch]:
		if part != null:
			part.tooltip_text = tip


## «По умолчанию» (second tap): the settings of the tab back to the server's defaults;
## the world, the name, the password, the message of the day and the tunnel stay.
func _defaults() -> void:
	var d: Dictionary = game.LocalHost.server_settings(false)
	for k in ["max_players", "autosave", "backup_every", "backup_keep", "day_minutes", "season_days", "wait_empty", "real_time", "real_season", "real_weather"]:
		_set[k] = d[k]
	_set.rules = d.rules
	var values := _set.duplicate()
	values.rules = _rules_shown()
	for k in ["title", "password", "motd"]:
		values.erase(k)
	if not running():
		_set.port = d.port
		_port.text = str(d.port)
	_live(values)
	_set_cheats(d.cheats)
	_rows[1 if running() else SETUP_SETTINGS].refresh()


## The tabs `names` joined as one, a button tall, over the rows (TabRow.tabs), and a
## page of rows for each.
func _make_tabs(names: Array) -> void:
	var parts := []
	for i in names.size():
		parts.append([names[i], "", show_tab.bind(i)])
	_tabs = TabRow.tabs(parts, ROW_H)
	_tabs.custom_minimum_size.x = WIDTH
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	box.add_child(_scroll)
	for i in names.size():
		_pages.append(Kit.column(6))
		_box.add_child(_pages[i])


## Shows tab `i` (before it runs: 0 «Персонаж», 1 «Мир», 2 «Настройки», 3 «Сервер»; while it runs: 0 «Сервер»,
## 1 «Настройки», 2 «Доступ», 3 «Бои»), its tab lit, its rows from the top.
func show_tab(i: int) -> void:
	if _part != null:
		_part.finish()
	NewsMarks.saw(_sight)
	_tab = i
	if _start_button != null:
		_start_button.visible = i == SETUP_SERVER
	for j in _pages.size():
		_pages[j].visible = j == i
		TabRow.light(_tabs.get_child(j), j == i)
	_choices = _rows[i]
	_choices.scroll = _scroll
	_scroll.scroll_vertical = 0
	_paint_news()
	fit.call_deferred()


## The novelty marks (NewsMarks) of «Настройки», of «Сервер» before it runs and of «Доступ» while it does: a dot on the tab, its
## marked rows lit while it shows. Those the player saw go out once it is left (another tab, the window closed: NewsMarks.saw).
func _paint_news() -> void:
	var at := 1 if running() else SETUP_SETTINGS
	var folded: Array = [] if _part == null or _part.open else _part_marks
	if _part != null:
		NewsMarks.lead(_part.strip, folded)
	_paint_tab(at, "host/settings", _rows[at].boxes(), folded)
	if running():
		if _load_row != null:
			NewsMarks.paint(_tabs.get_child(0), "running/load", "dot")
		if _backups_row != null:
			NewsMarks.paint(_tabs.get_child(0), "running/backups", "dot")
		_paint_tab(2, "running/access", [_owner_strip])
	else:
		_paint_tab(SETUP_SERVER, "host/server", [_apart])


## The marks under `way` of tab `at`, whose rows are `parts`; those of `folded` wait under a strip.
func _paint_tab(at: int, way: String, parts: Array, folded := []) -> void:
	NewsMarks.paint(_tabs.get_child(at), way, "dot")
	if _tab == at:
		NewsMarks.paint_page(parts, way, _sight, folded)


static func _count(n: Variant) -> String:
	return str(int(n))


## `n` cells in metres, «нет» for none.
static func _metres(n: Variant) -> String:
	return Lang.f("[m]", [roundi(int(n) * WorldData.CELL)]) if int(n) > 0 else "[no_n2]"


static func _seconds(n: Variant) -> String:
	var s := int(n)
	if s == 0:
		return "[no_n2]"
	return Lang.f("[min]", [s / 60]) if s >= 60 and s % 60 == 0 else Lang.f("[s]", [s])


static func _minutes(n: Variant) -> String:
	var m := int(n)
	if m == 0:
		return "[no_n2]"
	return Lang.f("[h]", [m / 60]) if m >= 120 and m % 60 == 0 else Lang.f("[min]", [m])


static func _days(n: Variant) -> String:
	var d := snappedf(float(n), 0.01)
	return Lang.f("[n_days]", [str(int(d)) if d == floorf(d) else str(d)])


static func _hours(n: Variant) -> String:
	var h := roundi(float(n))
	return Lang.f("[h]", [h])


## `n` in the words of `line` (a line with a number), `none` for 0.
static func _or_none(n: Variant, line: String, none: String) -> String:
	return Lang.f(line, [int(n)]) if int(n) > 0 else none


## A text field of `page` after its name `caption`, what it is for (`about`) said under the two where it is given.
func _field(page: VBoxContainer, rows: ChoiceRows, caption: String, text: String, about := "") -> LineEdit:
	var row := Kit.row(4)
	var l := rows.name_label(caption)
	l.custom_minimum_size.y = ROW_H
	row.add_child(l)
	var f := Kit.field("", WIDTH - rows.name_width - 4, maxi(Kit.FIELD_MOST, text.length()), ROW_H)
	f.text = text
	f.text_submitted.connect(func(_t: String) -> void: f.release_focus())
	row.add_child(f)
	page.add_child(row if about == "" else ChoiceRows.told(row, about, WIDTH))
	rows.add_custom(l)
	return f


## A button of the window: in its rows (`in_rows`) or for the caller to place.
func _button(text: String, action: Callable, accent := false, in_rows := true) -> Button:
	var b: Button = (Kit.accent_button if accent else Kit.button).call(text, action, WIDTH, ROW_H + 4)
	if in_rows:
		(_into if _into != null else _box).add_child(b)
	return b


## The words for world `w` of the list: its seed, kind and day, or that it is new.
func _world_title(w: Dictionary) -> String:
	if w.seed == WorldStore.TEST_SEED:
		return Lang.f("[test_world_day]", [w.get("day", 1)])
	if w.seed == WorldStore.DEMO_SEED:
		return Lang.f("[demo_world_day]", [w.get("day", 1)])
	var kind := WorldList.start_or_kind(w.settings)
	if w.get("new", false):
		return Lang.f("[seed_kind_new]", [w.seed, kind])
	var said := Lang.f("[seed_kind_day]", [w.seed, kind, w.day])
	return "%s · %s" % [said, Lang.t("[world_given_away]")] if w.get("handed", false) else said


## When world `w` was saved and how long it was played, and its mods.
func _world_tip(w: Dictionary) -> String:
	if w.get("new", false):
		if w.get("fresh", false):
			return Lang.t("[made_anew_when_the_server_starts]")
		return Lang.t("[made_when_the_server_starts]")
	var tip := Lang.f("[saved_played_min]", [Measure.stamp(str(w.get("saved", ""))), int(w.get("played", 0.0) / 60.0)])
	if not w.get("mods", []).is_empty():
		tip += Lang.f("[mods]", [Mods.summary(Mods.expand(w.mods))])
	return tip


## The settings as Config takes them, and the host's name; "" in "why" when they do.
func settings() -> Dictionary:
	var port := int(_port.text) if _port.text.is_valid_int() else 0
	var out := {"title": _title.text.strip_edges(), "motd": _motd.text(), "port": port, "max_players": int(_set.max_players),
		"password": _password.text, "tunnel": _tunnel.button_pressed, "tunnel_fetch": bool(_set.tunnel_fetch), "apart": _apart.visible and _apart.button_pressed,
		"wait_empty": bool(_set.wait_empty), "real_weather": bool(_set.real_weather),
		"autosave": float(_set.autosave), "day_minutes": float(_set.day_minutes),
		"season_days": float(_set.season_days), "real_time": bool(_set.real_time),
		"real_season": bool(_set.real_season), "cheats": str(_set.cheats), "rules": _rules_shown(),
		"player": ServerList.player_name() if ServerList.player_name() != "" else "[host]"}
	if worlds.is_empty():
		out.world = ""
		out.seed_value = int(game.settings.value("world_seed"))
		out.settings = game.settings.world_options()
	else:
		out.world = str(worlds[world].dir)
		out.seed_value = int(worlds[world].seed)
		out.settings = worlds[world].settings
		if worlds[world].get("new", false):
			# A world made when the server starts: of the bundles chosen for it.
			out.mods = worlds[world].mods
	out.why = ""
	if port < 1024 or port > 65535:
		out.why = "[the_port_is_a_number_n2]"
	elif out.title == "":
		out.why = "[enter_a_title]"
	return out


func _start() -> void:
	var s := settings()
	if s.why != "":
		if not s.port in range(1024, 65536):
			show_tab(SETUP_SETTINGS)
			if _part != null and not _part.open:
				_rows[SETUP_SETTINGS].unfold()
				_part.put(true)
			_port.grab_focus()
		elif s.title == "":
			show_tab(SETUP_SERVER)
			_title.grab_focus()
		_error.text = s.why
		_error.visible = true
		fit.call_deferred()
		return
	s.erase("why")
	if s.tunnel and not s.tunnel_fetch and game.LocalHost.tunnel_asks():
		_ask_tunnel(s)
	else:
		_go_on(s)


## «Нужна программа cloudflared» over this window: the server of settings `s` starts with it downloaded, or without the
## internet this time (the switch stays as it was set).
func _ask_tunnel(s: Dictionary) -> void:
	tunnel_entry = TunnelAsk.new()
	tunnel_entry.cancelled.connect(_close_tunnel_ask)
	tunnel_entry.answered.connect(func(fetch: bool) -> void:
		if tunnel_entry == null:
			return
		_close_tunnel_ask()
		s.tunnel_fetch = fetch
		s.tunnel = fetch
		_go_on(s))
	_cover(tunnel_entry)


## A window left lives on till the frame's end, so a second key or tap of that frame comes from it too.
func _close_tunnel_ask() -> void:
	if tunnel_entry != null:
		_uncover(tunnel_entry)
		tunnel_entry = null


func _go_on(s: Dictionary) -> void:
	var two := _own_characters()
	# The answer is kept by the device's key, made now if it has none yet.
	if two.get("ask", false) and PlayerKey.mine() != null:
		_ask_who(two, s)
	else:
		_make(s)


## «Кем продолжать?» over this window: the world chosen holds two characters of the player's (`two`, _own_characters).
## The one chosen goes into the server of settings `s`; the cross is back here, with nothing changed.
func _ask_who(two: Dictionary, s: Dictionary) -> void:
	who_entry = ContinueAs.new(two)
	who_entry.cancelled.connect(func() -> void:
		if who_entry != null:
			_uncover(who_entry)
			who_entry = null)
	who_entry.chosen.connect(func(which: String) -> void:
		# This scene is left: what it plays is written now, and nothing of it after the choice.
		game.save.flush()
		game.save.active = false
		OwnPlayer.choose(s.world, game.link.own_keys(), which)
		_make(s))
	_cover(who_entry)


## Has the server of settings `s` made and joined, by the scene started again; one apart from the game starts first.
func _make(s: Dictionary) -> void:
	if not worlds.is_empty() and worlds[world].get("fresh", false):
		# Set up anew over a save of its seed: that save goes (its hosts and bans stay).
		if not game.save.replace_world(s.seed_value, s.settings):
			_error.text = "[world_played_already]"
			_error.visible = true
			fit.call_deferred()
			return
	# The journal never keeps the password; the rest names the host and the world (detail).
	var told := s.duplicate()
	told.password = "(set)" if str(s.password) != "" else ""
	Journal.info("server", "host: %s" % [told], true)
	if s.apart:
		_start_button.disabled = true
		_start_button.text = "[the_server_is_starting]"
		game.link.host_apart(s)
	else:
		game.link.host_server(s)


# --- While it runs ---------------------------------------------------------------

func _build_running() -> void:
	var node: Node = game.link.made_here()
	_make_tabs(["[server_name]", "[settings]", "[access]", "[fights]"])
	_rows = [_choices, ChoiceRows.new(SET_NAME, SET_VALUE, ARROW), ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW),
		ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)]
	_set = node.config.shown()
	var p := _pages[0]
	_into = p
	_state = Kit.note("", 0.0, UiStyle.INK)
	p.add_child(_state)
	# One apart from the game that another version of it runs lets this one not in: started again, it is of this version, but
	# for a world a newer game has saved.
	var other: bool = _runs_apart() and not node.same()
	var newer: bool = other and game.link.version_age(node.told) > 0
	if other:
		p.add_child(Kit.note(game.link.version_note(node.told) if newer else Lang.f("[server_of_another_version]", [node.told.build]),
			0.0, UiStyle.DANGER))
	else:
		_load_row = LoadRow.new(_show_load_page)
		p.add_child(NewsMarks.watch(_load_row, "running/load"))
		if node.saves != null:
			_backups_row = Kit.leads(Kit.button("", _show_backups_page, WIDTH))
			p.add_child(NewsMarks.watch(_backups_row, "running/backups"))
	p.add_child(Kit.note("[address_for_friends_on_the]"))
	var addresses := addresses_of(node.config.port)
	for a: String in addresses:
		p.add_child(UiStyle.label(a, UiStyle.ACCENT))
	if addresses.is_empty():
		p.add_child(Kit.note("[no_network_this_computer_only]"))
	else:
		var copy := _button("[copy_the_address]", func() -> void:
			Clipboard.copy(addresses[0]))
		copy.tooltip_text = addresses[0]
		if Share.available():
			_home_share = Kit.leads(_button("[share_the_address]", _show_home_page.bind(addresses[0])))
	if node.tunnel != null:
		p.add_child(Kit.caption("[from_the_internet]"))
		_tunnel_label = Kit.note("", 0.0, UiStyle.ACCENT)
		p.add_child(_tunnel_label)
		_tunnel_get = _button("[tunnel_get]", func() -> void:
			game.link.apply_host_settings({"tunnel_fetch": true})
			_clock = 0.0)
		_tunnel_share = Kit.leads(_button("[share_the_link]", _show_share_page))
		_tunnel_copy = _button("[copy_the_link]", func() -> void:
			if game.link.made_here().tunnel != null:
				Clipboard.copy(game.link.made_here().tunnel.link()))
	p.add_child(Kit.caption("[players]"))
	_people = Kit.column(4)
	p.add_child(_people)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiStyle.well())
	p.add_child(well)
	_log_scroll = ScrollContainer.new()
	_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_scroll.custom_minimum_size = Vector2(WIDTH - 2 * UiStyle.WELL_PAD,
		LOG_TALL * UiStyle.font().get_height(UiStyle.FONT_SIZE))
	well.add_child(_log_scroll)
	DragScroll.attach(_log_scroll)
	_log = UiStyle.label("", UiStyle.MUTED)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.custom_minimum_size = Vector2(WIDTH - 2 * UiStyle.WELL_PAD - UiStyle.SCROLL_BAR - 2, 0)
	_log_scroll.add_child(_log)
	# The host's commands, as in the terminal; what they answer goes into the log.
	var command := Kit.field("[command_help_the_list]", 0.0, COMMAND_MOST, ROW_H)
	command.text_submitted.connect(func(line: String) -> void:
		if line.strip_edges() == "":
			return
		node.say("> " + line)
		for out in node.command(line).split("\n", false):
			node.say(out)
		command.clear()
		_clock = 0.0)
	p.add_child(command)
	_build_settings(_pages[1], _rows[1])
	_build_access(_pages[2])
	_fights = FightsPage.new()
	_pages[3].add_child(_fights)
	NewsMarks.watch(_tabs.get_child(3), "running/fights")
	if not other:
		box.add_child(_button("[play]", play.emit, true, false))
	elif not newer:
		_again = _button("[start_it_again]", _start_again, true, false)
		box.add_child(_again)
	_stop = _button("[stop_the_server]", Callable(), false, false)
	box.add_child(_stop)
	_asks.paint = _paint_stop
	_asks.guard(_stop, _stop_server)
	show_tab(0)
	_refresh()


## «Доступ»: «Только по списку», the names on the list with «Убрать» and a field to add
## one, the names blocked with «Разбанить» and a field to block one: the server's
## commands whitelist, ban and unban (Server.access, kept in the world's save).
func _build_access(p: VBoxContainer) -> void:
	_listed_only = Kit.check("[list_only]", false, WIDTH, ROW_H)
	_listed_only.toggled.connect(func(on: bool) -> void: _run("whitelist " + ("on" if on else "off")))
	p.add_child(_listed_only)
	p.add_child(Kit.note("[list_only_note]"))
	p.add_child(Kit.caption("[on_the_list]"))
	_listed = Kit.column(4)
	p.add_child(_listed)
	p.add_child(_name_field("[player_name_hint]", "[add_name]", func(n: String) -> void: _run("whitelist add " + n)))
	p.add_child(Kit.caption("[banned]"))
	_banned = Kit.column(4)
	p.add_child(_banned)
	p.add_child(_name_field("[player_name_hint]", "[ban_name]", func(n: String) -> void: _run("ban " + n)))
	_owner_strip = Kit.section("key", "", "[server_owner]")
	_owner_strip.set_meta("news_id", "running/access/owner")
	p.add_child(_owner_strip)
	_owner = Kit.note("", 0.0, UiStyle.INK)
	p.add_child(_owner)
	p.add_child(Kit.note("[server_owner_note]"))
	_heirs = Kit.column(4)
	p.add_child(_heirs)


## «Владелец»: who the server's owner is (Server.access) and those here now who are not, each with «Сделать владельцем»
## (two taps): the command `owner`.
func _fill_owner(owners: Array, others: Array) -> void:
	_owner.text = ", ".join(owners) if not owners.is_empty() else Lang.t("[nobody_listed]")
	Kit.clear(_heirs)
	if others.is_empty():
		_heirs.add_child(Kit.note("[no_one_to_own]", WIDTH))
	for o: Array in others:
		var row := Kit.row(4)
		var l := UiStyle.label(o[0])
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.custom_minimum_size = Vector2(NAME_LEAST, ROW_H)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		row.add_child(l)
		row.add_child(_owns.guard(Kit.button("[make_owner]", Callable(), OWNER_BUTTON, ROW_H), _run.bind("owner %d" % o[1])))
		_heirs.add_child(row)


## A field for a player's name with a button that gives the name to `action`.
func _name_field(hint: String, text: String, action: Callable) -> HBoxContainer:
	var row := Kit.row(4)
	var f := Kit.field(hint, WIDTH - NAME_BUTTON - 4, 32, ROW_H)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var give := func() -> void:
		var n := f.text.strip_edges()
		if n != "":
			action.call(n)
			f.clear()
		f.release_focus()
	f.text_submitted.connect(func(_t: String) -> void: give.call())
	row.add_child(f)
	row.add_child(Kit.button(text, give, NAME_BUTTON, ROW_H))
	return row


## Runs the host's command `line` as the field under the log does: it and its answer
## go into the log, and the window shows what it changed at once.
func _run(line: String) -> void:
	game.link.host_command(line)
	_clock = 0.0
	_refresh()


## Names under a caption, each with a button doing `action` with it; «никого» for none.
func _fill_names(column: VBoxContainer, names: Array, text: String, action: Callable) -> void:
	Kit.clear(column)
	if names.is_empty():
		column.add_child(Kit.caption("[nobody_listed]"))
	for n: String in names:
		var row := Kit.row(4)
		var l := UiStyle.label(n)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.custom_minimum_size = Vector2(NAME_LEAST, ROW_H)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		row.add_child(l)
		row.add_child(Kit.button(text, func() -> void: action.call(n), NAME_BUTTON, ROW_H))
		column.add_child(row)


## The addresses of this computer in its networks, as a friend there types them.
static func addresses_of(port: int) -> Array[String]:
	var out: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			out.append("ws://%s:%d" % [ip, port])
	out.sort()
	return out


## «Остановить сервер» waiting for its second tap: red, asking.
func _paint_stop(b: Button, on: bool) -> void:
	UiStyle.arm(b, on)
	b.text = "[stop_it_for_sure]" if on else "[stop_the_server]"


## Stops the server (on the second tap).
func _stop_server() -> void:
	_stop.disabled = true
	_stop.text = "[stopping]"
	game.link.stop_server()


## Has a server of this version of the game take over from the one that runs (ServerLink.renew_apart).
func _start_again() -> void:
	if not running():
		# It has just gone: the window closes by itself (_process).
		return
	_stop.disabled = true
	_again.disabled = true
	_again.text = "[the_server_is_starting]"
	# The server is gone for a while, which is no reason to close this window.
	set_process(false)
	game.link.renew_apart()


func _process(delta: float) -> void:
	if _state == null:
		return
	if not running():
		# One apart from the game is gone: there is nothing to look after here.
		cancelled.emit()
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = REFRESH
		_refresh()


## The port, the players and the log as the server has them now.
func _refresh() -> void:
	var node: Node = game.link.made_here()
	if node == null or node.server == null or node.config == null:
		return
	var net = node.server
	_state.text = Lang.f("[port_players_of]", [node.config.port, net.online(), node.config.max_players,
		"[password_n2]" if node.config.password != "" else ""])
	if _runs_apart():
		_state.text = Lang.f("%s\n%s%s", [Lang.f("[runs_apart_for]", [ServerWords.span(int(node.told.get("up", 0.0) / 60.0))]),
			_state.text, "[world_is_waiting]" if node.told.get("waits", false) else ""])
	if _load_row != null:
		var load_told: Dictionary = node.load_told()
		_load_row.show_load(load_told)
		if _load != null:
			_load.show_load(load_told)
	if _backups_row != null:
		var copies: Dictionary = node.backups_told()
		_backups_row.text = BackupsPage.row_text(copies)
		if _backups != null:
			_backups.show_backups(copies)
	# The command `motd` writes it too.
	_motd.show_text(node.config.motd)
	_take_rules()
	if _tunnel_label != null and node.tunnel != null:
		var t: Dictionary = node.tunnel.told()
		var said := _tunnel_words(t)
		if said != _tunnel_label.text:
			var up: bool = t.get("url", "") != ""
			_tunnel_label.text = said
			_tunnel_label.add_theme_color_override("font_color", UiStyle.ACCENT if up
				else (UiStyle.DANGER if t.get("state") in ["missing", "again"] else UiStyle.MUTED))
			_tunnel_get.visible = t.get("state") == "missing" and game.LocalHost.tunnel_asks()
			_tunnel_share.visible = up
			_tunnel_copy.visible = up
			_tunnel_copy.tooltip_text = t.get("link", "")
			fit.call_deferred()
		if _share != null:
			_share.show_link(t.get("link", ""))
	var people := []
	for a in net.players():
		people.append([a.name, a.id, a.peer != null])
	if people != _shown_people:
		_shown_people = people
		Kit.clear(_people)
		_pings.clear()
		if people.is_empty():
			_people.add_child(Kit.caption("[nobody_yet]"))
		for p: Array in people:
			var row := Kit.row(4)
			var l := UiStyle.label("%s%s" % [p[0], "" if p[2] else Lang.t("[no_connection]")])
			l.custom_minimum_size = Vector2(NAME_LEAST, ROW_H)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.clip_text = true
			row.add_child(l)
			var id: int = p[1]
			var ping := UiStyle.label()
			ping.custom_minimum_size.x = PING_WIDTH
			ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ping.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(ping)
			_pings[id] = ping
			row.add_child(Kit.button("[kick]", _run.bind("kick %d" % id), PLAYER_BUTTON, ROW_H))
			row.add_child(_bans.guard(Kit.button("[ban_player]", Callable(), PLAYER_BUTTON, ROW_H), _run.bind("ban %d" % id)))
			_people.add_child(row)
		fit.call_deferred()
	# By the server's own numbers: a server that runs apart (ApartServer) tells them the same.
	for r: Array in node.load_told().get("players", []):
		if _pings.has(r[0]):
			_pings[r[0]].text = Lang.f("[load_ms]", [r[2]]) if r[2] >= 0 else ""
			_pings[r[0]].add_theme_color_override("font_color", LoadRow.ping_color(r[2]))
	var acc: Dictionary = net.access
	var blocked: Array = acc.banned_names.duplicate()
	for key in acc.banned_keys:
		var n := str(acc.banned_keys[key]).to_lower()
		if not n in blocked:
			blocked.append(n)
	var shown := [acc.listed_only, acc.listed.duplicate(), blocked]
	if shown != _shown_access:
		_shown_access = shown
		_listed_only.show_value(acc.listed_only)
		_fill_names(_listed, acc.listed, "[take_off_list]", func(n: String) -> void: _run("whitelist remove " + n))
		_fill_names(_banned, blocked, "[unban]", func(n: String) -> void: _run("unban " + n))
		fit.call_deferred()
	var mine: Array = game.link.own_keys()
	var owned := [acc.owners.keys().map(func(key: String) -> String:
			return "%s (%s)" % [acc.owners[key], Lang.t("[you]")] if key in mine else str(acc.owners[key])),
		net.players().filter(func(a) -> bool: return a.peer != null and not a.bot and not acc.owners.has(a.key))
			.map(func(a) -> Array: return [a.name, a.id])]
	if owned != _shown_owner:
		_shown_owner = owned
		_fill_owner(owned[0], owned[1])
		fit.call_deferred()
	_fights.show_log(node.session.fight_log, people.map(func(p: Array) -> int: return p[1]))
	# Changed by a command or in «Тестирование» too.
	_show_cheats()
	_rows[1].refresh()
	var lines: Array = node.log_lines.slice(-LOG_SHOWN)
	var text := "\n".join(lines.map(func(t: String) -> String: return t.get_slice("] ", 1)))
	if text != _log.text:
		# Read elsewhere in a page that scrolls whole (layout), the page stays where it is.
		var bar := _scroll.get_v_scroll_bar()
		var at_end := bar.value >= bar.max_value - bar.page - 1.0
		_log.text = text
		_to_newest.call_deferred(at_end)


## Opens the page «Нагрузка сервера» in place of the tabs and of the buttons under them (_show_over).
func _show_load_page() -> void:
	_load = LoadPage.new()
	_show_over("[load_title]", _load)


## The words for how the tunnel stands, `t` (Tunnel.told): its address, or what it waits for.
static func _tunnel_words(t: Dictionary) -> String:
	match t.get("state"):
		"up":
			return t.url
		"missing":
			return "[tunnel_missing]"
		"fetching":
			return Lang.f("[tunnel_fetching]", [roundi(t.share * 100.0)])
		"again":
			return Lang.f("[tunnel_again]", [int(t.wait)])
	return "[tunnel_starting]"


## The page «Поделиться ссылкой».
func _show_share_page() -> void:
	var node: Node = game.link.made_here()
	_share = SharePage.new(node.config.title, node.config.password != "")
	_show_over("[share_the_link]", _share)


## The page «Поделиться адресом», for friends in the home network. It is not `_share`: the tunnel's link never comes into it.
func _show_home_page(address: String) -> void:
	var c = game.link.made_here().config
	var page := SharePage.new(c.title, c.password != "", true)
	page.show_link(address)
	_show_over("[share_the_address]", page)


## The same of the page «Копии мира».
func _show_backups_page() -> void:
	_backups = BackupsPage.new(_run)
	_show_over("[backups_title]", _backups)


## Puts `page`, titled `title`, in place of the tabs and of the buttons under them; with null (the arrow «Назад») it goes and
## they are as they were.
func _show_over(title: String, page: Control) -> void:
	var on := page != null
	head_title.text = title if on else "[server_running]"
	show_arrow(on)
	if on:
		_covered.assign(box.get_children().filter(func(c: Control) -> bool:
			return c.visible and c != head_title.get_parent() and c != _scroll))
		# The tabs are the widest of what the window holds: it stays as wide without them.
		box.custom_minimum_size.x = box.size.x
		_over = page
		_box.add_child(page)
		_pages[_tab].visible = false
		_scroll.scroll_vertical = 0
	else:
		_over.queue_free()
		_box.remove_child(_over)
		_over = null
		_load = null
		_backups = null
		_share = null
		box.custom_minimum_size.x = 0.0
		_pages[_tab].visible = true
	for c in _covered:
		c.visible = not on
	if not on:
		_covered.clear()
	_refresh()
	fit.call_deferred()


## The log's well scrolled to its last line, or the page it stands in whole, if that was at its end (`page`).
func _to_newest(page := false) -> void:
	if _log_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		if page:
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
		return
	_log_scroll.scroll_vertical = int(_log_scroll.get_v_scroll_bar().max_value)


# --- Common ----------------------------------------------------------------------

## As tall as its longest tab, whichever is shown, so the window never changes its height
## on a tab (user 2026-12-01), or as the screen lets it: then every tab scrolls, the bar's
## room beside them (none, and no bar, unless the rows need it).
func layout(screen: Vector2) -> void:
	if _character != null:
		# The figure as big as the inventory draws it on this screen.
		_character.set_wide(screen.x > screen.y)
		_character.board.see_rows()
	if _log_scroll != null:
		_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	UiStyle.bar_room(_room, false)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tallest := _tallest_page()
	var rows := tallest
	if _start_button != null and not _start_button.visible:
		# The room «Запустить сервер» takes on «Сервер» stays with the rows on the others.
		rows += _start_button.get_combined_minimum_size().y + box.get_theme_constant("separation")
	# So does the room of what gave way to «Нагрузка сервера».
	for c in _covered:
		rows += c.get_combined_minimum_size().y + box.get_theme_constant("separation")
	_scroll.custom_minimum_size.y = rows
	panel.reset_size()
	var s := panel.size
	if s.y + 2 * MARGIN > screen.y:
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_scroll.custom_minimum_size.y = maxf(rows - (s.y + 2 * MARGIN - screen.y), 60.0)
		UiStyle.bar_room(_room, true, _scroll)
		# One scroll, the page's: the looks' pictures and the log stand in it whole.
		if _character != null:
			_character.board.see_all()
		if _log_scroll != null:
			_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED


## The height of the tallest tab's rows. A hidden page is never laid out, so a wrapped
## text straight in it is given the page's width first (its height follows from it).
func _tallest_page() -> float:
	var tallest := 0.0
	for page in _pages:
		for c in page.get_children():
			if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF and c.custom_minimum_size.x <= 0.0:
				c.custom_minimum_size.x = WIDTH
		tallest = maxf(tallest, page.get_combined_minimum_size().y + PageEnd.lacks(page))
	return tallest


func _unhandled_input(event: InputEvent) -> void:
	if not running() and _tab == 0 and _character.key(event):
		get_viewport().set_input_as_handled()
		return
	if _choices.key(event):
		get_viewport().set_input_as_handled()
		return
	if not running() and _tab == 1 and event is InputEventKey and event.pressed \
			and event.physical_keycode in [KEY_UP, KEY_DOWN]:
		# Up and down choose among the worlds.
		choose_world(clampi(world + (1 if event.physical_keycode == KEY_DOWN else -1), 0, worlds.size() - 1))
		get_viewport().set_input_as_handled()
		return
	super(event)
