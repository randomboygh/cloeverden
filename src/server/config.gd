extends RefCounted
## The settings of a server (plan/architecture/server.md, «Хозяин сервера»): read from
## `user://server.cfg` (the window «Создать сервер» will write the same file, С5, so a
## server set up there starts from the terminal the same), then the user arguments of
## the command line over it: `godot --headless -- --server [--config <file>] [--port N]
## [--world <folder>] [--seed N] [--players N] [--password <word>] [--name <title>] [--motd <text>]
## [--autosave <seconds>] [--backup-every off|start|<hours>] [--backup-keep N] [--restore <copy>] [--no-save] [--no-lan] [--pvp off|land|all] [--death nothing|bag|all]
## [--cheats off|host|listed|all] [--tunnel [--cloudflared <file>]] [--tunnel-fetch]
## [--real-weather] [--real-time] [--real-season] [--day-minutes N] [--season-days N] [--wait-empty] [--no-console]
## [--playtest [--minutes N] [--bots N] [--bot-logs <folder>]]`. The
## world is a folder of the game's own saves (WorldStore.root: a name under it, or a
## path), or the world of `seed_value` and `settings` (a new one when it has no save).

const WorldOptions := preload("res://src/shared/world/world_options.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")

## What a new world is made with: as «New world» gives it (the client's `Settings.DEFAULTS`, `world_*`: server_config_test
## compares), and what a server takes for the settings nobody named (world_of).
const NEW_SETTINGS := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1,
	"climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
	"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "smooth": 1, "pools": 1, "nets": 1, "start": 0}
const FILE := "user://server.cfg"
## Where read and write go when given no path: FILE, but server_test keeps its own.
static var file := FILE
## The settings file read last, where `keep` writes.
var _read_from := ""
## Who may cheat (`cheats`): nobody, the hosts, the hosts and the players named, everyone.
const CHEATS := ["off", "host", "listed", "all"]
## Players a server takes at most, by default; the port by default.
const PLAYERS := 8
const PORT := Protocol.PORT

## The server's name, for the players.
var title := Protocol.game_name()
## The message of the day (Motd): the host's words to everyone who comes in, "" none.
var motd := "":
	set(v):
		motd = Motd.clean(v)
var port := PORT
var max_players := PLAYERS
## The word a player must give to come in; "" asks none.
var password := ""
## The folder of the world's save: a name under WorldStore.root ("20261018-11111") or a
## path; "" for the world of `seed_value` and `settings`.
var world := ""
var seed_value := 20261018
## WorldGen's settings of a new world, today's land where the file says nothing.
var settings: Dictionary = NEW_SETTINGS.duplicate():
	set(v):
		settings = v
		_unnamed = []
## Those of `settings` nobody named, neither the file nor the game's window (world_of).
var _unnamed: Array = WorldOptions.SETTING_KEYS.duplicate()
## The bundles of a new world; empty for every bundle there is.
var mods: Array = []
## The terminal is read for commands (not in tests, nor on a server the game starts apart from itself: LocalHost.launch).
var console := true
## The address to listen on: "*" every one of this machine's.
var bind := "*"
## Seconds between saves of the world (ServerStore); the world is not saved at all
## when `save` is off (a test world tried out).
var autosave := 10.0
var save := true
## Copies of the world (WorldBackups): hours between two, 0 one at each start, under 0 none by themselves; how many are kept.
var backup_every := 24.0
var backup_keep := 7
## The copy the world goes back to (its number in the list or its name) before the server ends: `--restore`, which starts
## nothing. "" none.
var restore := ""
## Access from the internet through a Cloudflare quick tunnel (Tunnel, С7), and the
## cloudflared to run ("" to look for it beside the game and on the PATH).
var tunnel := false
var cloudflared := ""
## The host agreed that the game downloads cloudflared where there is none (TunnelFetch), and keeps it new.
var tunnel_fetch := false
## Found by the games of the home network by itself (LanBeacon, docs/systems/network/lan.md).
var lan := true
## Minutes a day of the world lasts (the game's own «Длина суток» is 40 by default):
## the clock's pace is Clock.DAY_LENGTH over it (day_speed).
var day_minutes := 40.0
## Days a season of the world lasts (the game's own «Длина сезона» is 14 by default;
## Clock.season_days).
var season_days := 14.0
## The world stands still while nobody is in it: its time, the plants, the food, the land wait for the players.
var wait_empty := true
## Who the player of this computer is to a server (ServerLink.own_keys), as the game that made the server last says:
## whose the worlds here are (OwnPlayer.settle).
var owner: Array[String] = []
## Who the other characters of that player are, the keys of each (ServerLink.other_keys): a world's own one of them stays theirs.
var others: Array = []
## The game makes the server a process of its own (LocalHost.launch): what its window was set to last. Nothing to a server.
var apart := false
## The weather is the real one where the server is (RealWeather).
var real_weather := false
## The time of day and the season follow the server's clock and calendar (Clock.real_time,
## Clock.real_season).
var real_time := false
var real_season := false
## Who may use the switches of «Тестирование» here (Server.may_cheat): one of CHEATS, "off" as
## the server comes; the players named for "listed" are kept with the world (Server.access).
var cheats := "off":
	set(v):
		cheats = v if v in CHEATS else "off"
## A playtest server (.github/workflows/playtest.yml, PlaytestHost): every player may
## use «/test» (bots, an hour more, stop), it ends after `minutes` (0 never), and starts
## `bots` bots, their logs in `bot_logs` ("" for user://). Only from the command line.
var playtest := false
var minutes := 0
var bots := 0
var bot_logs := ""
## The rules of play over their defaults (the section [rules]: keys of Rules.to_dict,
## such as territory_decay = "rights").
var rules := {}
## Where players may fight players (Rules.pvp, kept in `rules`): "off", "land" (by the
## owners' rights in their land, everywhere else) or "all".
var pvp: String:
	get:
		return _pvp(str(rules.get("pvp", "land")))
	set(v):
		rules["pvp"] = _pvp(v)
## What a death takes (Rules.death_loss, kept in `rules`): "nothing", "bag" or "all".
var death_loss: String:
	get:
		return Rules.of(rules).death_loss
	set(v):
		rules["death_loss"] = Rules.of({"death_loss": v}).death_loss


## Reads `path` (a ConfigFile); a file that is not there leaves the defaults.
func read(path := "") -> void:
	if path == "":
		path = file
	_read_from = path
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	title = str(cfg.get_value("server", "title", title))
	motd = str(cfg.get_value("server", "motd", motd))
	port = clampi(int(cfg.get_value("server", "port", port)), 1, 65535)
	max_players = maxi(1, int(cfg.get_value("server", "players", max_players)))
	password = str(cfg.get_value("server", "password", password))
	bind = str(cfg.get_value("server", "bind", bind))
	autosave = maxf(1.0, float(cfg.get_value("server", "autosave", autosave)))
	save = bool(cfg.get_value("server", "save", save))
	backup_every = _hours(float(cfg.get_value("server", "backup_every", backup_every)))
	backup_keep = _copies(int(cfg.get_value("server", "backup_keep", backup_keep)))
	tunnel = bool(cfg.get_value("server", "tunnel", tunnel))
	cloudflared = str(cfg.get_value("server", "cloudflared", cloudflared))
	tunnel_fetch = bool(cfg.get_value("server", "tunnel_fetch", tunnel_fetch))
	lan = bool(cfg.get_value("server", "lan", lan))
	real_weather = bool(cfg.get_value("server", "real_weather", real_weather))
	real_time = bool(cfg.get_value("server", "real_time", real_time))
	real_season = bool(cfg.get_value("server", "real_season", real_season))
	day_minutes = _day(float(cfg.get_value("server", "day_minutes", day_minutes)))
	season_days = _season(float(cfg.get_value("server", "season_days", season_days)))
	wait_empty = bool(cfg.get_value("server", "wait_empty", wait_empty))
	apart = bool(cfg.get_value("server", "apart", apart))
	cheats = str(cfg.get_value("server", "cheats", cheats))
	var whose: Variant = cfg.get_value("server", "owner", owner)
	if whose is Array:
		owner.assign(whose.filter(func(k: Variant) -> bool: return k is String))
	others = others_in(cfg.get_value("server", "others", others))
	world = str(cfg.get_value("world", "folder", world))
	seed_value = int(cfg.get_value("world", "seed", seed_value))
	for k: String in settings:
		if cfg.has_section_key("world", k):
			_unnamed.erase(k)
		var v: Variant = cfg.get_value("world", k, settings[k])
		# The biome the world starts in by its id, as a host writes it by hand («biomes:taiga»), or its number.
		settings[k] = Biomes.number_of(v) if k == "start" and v is String and v.contains(":") else int(v)
	var m: Variant = cfg.get_value("world", "mods", mods)
	mods = Array(m) if m is Array or m is PackedStringArray else mods
	if cfg.has_section("rules"):
		for k: String in cfg.get_section_keys("rules"):
			rules[k] = cfg.get_value("rules", k)


## The keys of characters in `said` (`others`) that are some.
static func others_in(said: Variant) -> Array:
	return said.filter(func(keys: Variant) -> bool: return keys is Array and not keys.is_empty() and keys.all(
		func(k: Variant) -> bool: return k is String)) if said is Array else []


## Writes the settings to `path`.
func write(path := "") -> bool:
	if path == "":
		path = file
	var cfg := ConfigFile.new()
	cfg.set_value("server", "title", title)
	cfg.set_value("server", "motd", motd)
	cfg.set_value("server", "port", port)
	cfg.set_value("server", "players", max_players)
	cfg.set_value("server", "password", password)
	cfg.set_value("server", "bind", bind)
	cfg.set_value("server", "autosave", autosave)
	cfg.set_value("server", "save", save)
	cfg.set_value("server", "backup_every", backup_every)
	cfg.set_value("server", "backup_keep", backup_keep)
	cfg.set_value("server", "tunnel", tunnel)
	cfg.set_value("server", "cloudflared", cloudflared)
	cfg.set_value("server", "tunnel_fetch", tunnel_fetch)
	cfg.set_value("server", "lan", lan)
	cfg.set_value("server", "real_weather", real_weather)
	cfg.set_value("server", "real_time", real_time)
	cfg.set_value("server", "real_season", real_season)
	cfg.set_value("server", "day_minutes", day_minutes)
	cfg.set_value("server", "season_days", season_days)
	cfg.set_value("server", "wait_empty", wait_empty)
	cfg.set_value("server", "apart", apart)
	cfg.set_value("server", "cheats", cheats)
	cfg.set_value("server", "owner", owner)
	cfg.set_value("server", "others", others)
	cfg.set_value("world", "folder", world)
	cfg.set_value("world", "seed", seed_value)
	for k: String in settings:
		cfg.set_value("world", k, settings[k])
	cfg.set_value("world", "mods", mods)
	for k: String in rules:
		cfg.set_value("rules", k, rules[k])
	return cfg.save(path) == OK


## Writes the one setting `key` as it is now into the file the settings were read from, the rest
## of it, its comments too, left as it stands: what a command changed while the server runs (Server.keep_setting),
## without the arguments it was started with.
func keep(key: String) -> bool:
	return keep_all([key])


## As `keep`, every one of `keys` (ServerMain.apply_settings).
func keep_all(keys: Array) -> bool:
	var path := read_from()
	var cfg := ConfigFile.new()
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	# A file that cannot be read is left as it is.
	if FileAccess.file_exists(path) and (FileAccess.get_open_error() != OK or cfg.parse(text) != OK):
		return false
	var changes := {"server": {}, "rules": {}}
	for key: String in keys:
		if key == "rules":
			changes.rules = rules
		else:
			changes.server["players" if key == "max_players" else key] = get(key)
	for section: String in changes:
		for k: String in changes[section]:
			var v: Variant = changes[section][k]
			if not cfg.has_section_key(section, k) or cfg.get_value(section, k) != v:
				cfg.set_value(section, k, v)
				text = _with(text, section, k, var_to_str(v))
	# The host's notes in the file stay; where the lines are laid out some way `_with` does not read, they go and the
	# settings are right all the same.
	var again := ConfigFile.new()
	if again.parse(text) != OK or again.encode_to_text() != _in_order_of(again, cfg):
		return cfg.save(path) == OK
	var f := FileAccess.open(path, FileAccess.WRITE)
	return f != null and f.store_string(text)


## `cfg` as text, its sections and keys in the order `like` has them.
static func _in_order_of(like: ConfigFile, cfg: ConfigFile) -> String:
	var out := ConfigFile.new()
	for from: ConfigFile in [like, cfg]:
		for section in from.get_sections():
			for k in from.get_section_keys(section):
				if cfg.has_section_key(section, k):
					out.set_value(section, k, cfg.get_value(section, k))
	return out.encode_to_text()


## The settings file's `text` with `key` of `section` set to `value` (as written there), its comments and all its other
## lines as they are: over the value there was, else at the section's end, in a section of its own when there is none.
static func _with(text: String, section: String, key: String, value: String) -> String:
	var lines := text.split("\n")
	var inside := false
	# The line after the section's last setting, where a new key goes.
	var end := -1
	var i := 0
	while i < lines.size():
		var line := lines[i].strip_edges()
		var last := i
		if line.begins_with("["):
			inside = line.get_slice("]", 0) == "[" + section
		elif line != "" and not line.begins_with(";") and line.contains("="):
			# A value goes on over the lines its quotes and brackets are open for.
			var from := lines[i].find("=") + 1
			var value_end := _value_end(lines[i], from)
			var whole := lines[i]
			while value_end < 0 and last + 1 < lines.size():
				last += 1
				whole += "\n" + lines[last]
				value_end = _value_end(whole, from)
			if inside and line.get_slice("=", 0).strip_edges() == key:
				var rest := whole.substr(value_end) if value_end >= 0 else ""
				return "\n".join(lines.slice(0, i) + PackedStringArray([whole.left(from) + value + rest]) + lines.slice(last + 1))
		if inside and line != "" and not line.begins_with(";"):
			end = last + 1
		i = last + 1
	if end < 0:
		return (text.strip_edges(false) + "\n\n" if text.strip_edges() != "" else "") + "[%s]\n%s=%s\n" % [section, key, value]
	lines.insert(end, "%s=%s" % [key, value])
	return "\n".join(lines)


## Where the value that begins at `from` of `text` ends (a comment after it, the blanks before that one, or the text's
## end), -1 when a quote or a bracket is still open there.
static func _value_end(text: String, from: int) -> int:
	var depth := 0
	var quoted := false
	var i := from
	while i < text.length():
		var c := text[i]
		if quoted:
			if c == "\\":
				i += 1
			elif c == "\"":
				quoted = false
		elif c == "\"":
			quoted = true
		elif c in "[{(":
			depth += 1
		elif c in "]})":
			depth -= 1
		elif c == ";" and depth == 0:
			break
		i += 1
	return from + text.substr(from, i - from).strip_edges(false).length() if not quoted and depth == 0 else -1


## Takes the command line's user `args` (after `--`) over what was read; the settings
## file named by `--config` is read first. A playtest server lets everyone cheat unless
## `--cheats` says otherwise.
func take_args(args: PackedStringArray) -> void:
	var i := args.find("--config")
	if i >= 0 and i + 1 < args.size():
		read(args[i + 1])
	var j := 0
	while j < args.size():
		var next := args[j + 1] if j + 1 < args.size() else ""
		match args[j]:
			"--port":
				port = clampi(int(next), 1, 65535)
				j += 1
			"--players":
				max_players = maxi(1, int(next))
				j += 1
			"--password":
				password = next
				j += 1
			"--name":
				title = next
				j += 1
			"--motd":
				motd = Motd.typed(next)
				j += 1
			"--world":
				world = next
				j += 1
			"--seed":
				seed_value = int(next)
				world = ""
				j += 1
			"--bind":
				bind = next
				j += 1
			"--autosave":
				autosave = maxf(1.0, float(next))
				j += 1
			"--pvp":
				pvp = _pvp(next)
				j += 1
			"--death":
				death_loss = next
				j += 1
			"--cheats":
				cheats = next
				j += 1
			"--backup-every":
				backup_every = -1.0 if next == "off" else (0.0 if next == "start" else _hours(float(next)))
				j += 1
			"--backup-keep":
				backup_keep = _copies(int(next))
				j += 1
			"--restore":
				restore = next if next != "" else "?"
				j += 1
			"--no-save":
				save = false
			"--tunnel":
				tunnel = true
			"--tunnel-fetch":
				tunnel_fetch = true
				tunnel = true
			"--no-tunnel":
				tunnel = false
			"--no-lan":
				lan = false
			"--real-weather":
				real_weather = true
			"--no-real-weather":
				real_weather = false
			"--real-time":
				real_time = true
			"--no-real-time":
				real_time = false
			"--real-season":
				real_season = true
			"--no-real-season":
				real_season = false
			"--day-minutes":
				day_minutes = _day(float(next))
				j += 1
			"--season-days":
				season_days = _season(float(next))
				j += 1
			"--wait-empty":
				wait_empty = true
			"--no-wait-empty":
				wait_empty = false
			"--no-console":
				console = false
			"--playtest":
				playtest = true
				if not args.has("--cheats"):
					cheats = "all"
			"--minutes":
				minutes = maxi(0, int(next))
				j += 1
			"--bots":
				bots = maxi(0, int(next))
				j += 1
			"--bot-logs":
				bot_logs = next
				j += 1
			"--cloudflared":
				cloudflared = next
				tunnel = true
				j += 1
		j += 1


## The settings file read last (FILE when none was).
func read_from() -> String:
	return _read_from if _read_from != "" else file


## The settings the window «Создать сервер» shows and changes (LocalHost.server_settings), `rules` with every rule
## (Rules.to_dict), the file's over their defaults.
func shown() -> Dictionary:
	return {"title": title, "motd": motd, "port": port, "max_players": max_players, "password": password,
		"autosave": autosave, "backup_every": backup_every, "backup_keep": backup_keep, "tunnel": tunnel, "tunnel_fetch": tunnel_fetch, "cheats": cheats, "real_weather": real_weather,
		"real_time": real_time, "real_season": real_season, "wait_empty": wait_empty, "apart": apart,
		"day_minutes": day_minutes, "season_days": season_days, "rules": Rules.of(rules).to_dict()}


## Puts `values` in place of the settings they name (LocalHost.host); its rules over those there are, the others stay.
func take(values: Dictionary) -> void:
	for k: String in values:
		if k == "rules":
			rules.merge(values.rules, true)
		else:
			set(k, values[k])


## The path of the world's save folder: `world` as given when it is a path, else under
## WorldStore.root; the folder of `seed_value` and `settings` when `world` is "".
func world_path() -> String:
	if world == "":
		return world_of(seed_value)
	if world.contains("://") or world.begins_with("/"):
		return world
	return WorldStore.root + "/" + world


## The folder of the world of `seed_number` and `settings`. A setting nobody named may have been another when the world was
## made: none at all before NEW_SETTINGS, or not there yet in a version before this one. So with no world of today's
## settings there the unnamed ones go back to the old land one by one, the newest first, till a saved world is found.
func world_of(seed_number: int) -> String:
	var today := WorldStore.world_dir(seed_number, settings)
	var then := settings.duplicate()
	var dir := today
	for i in range(_unnamed.size() - 1, -2, -1):
		if _saved_in(dir):
			return dir
		if i >= 0:
			then[_unnamed[i]] = WorldOptions.DEFAULT_SETTINGS[_unnamed[i]]
			dir = WorldStore.world_dir(seed_number, then)
	return today


## Whether a world is saved in folder `path`, its going back to a copy cut off (WorldStore.mend) too; touches nothing there,
## as somebody may be playing it.
static func _saved_in(path: String) -> bool:
	return [WorldStore.WORLD, WorldStore.BACKUP, WorldStore.RESTORED + "/" + WorldStore.READY].any(func(f: String) -> bool:
		return FileAccess.file_exists(path + "/" + f))


## `m` if it is one of the modes of fighting (Rules.pvp), else "land".
static func _pvp(m: String) -> String:
	return m if m in ["off", "land", "all"] else "land"


## The clock's pace for a day of `day_minutes` (Clock.time_speed).
func day_speed() -> float:
	return Clock.DAY_LENGTH / (day_minutes * 60.0)


## Minutes of a day, kept between 4 (the clock's own pace) and a real day.
static func _day(m: float) -> float:
	return clampf(m, 4.0, 1440.0) if is_finite(m) else 40.0


## Hours between two copies of the world, kept between a quarter and a month; 0 and less as they are (backup_every).
static func _hours(h: float) -> float:
	if not is_finite(h):
		return 24.0
	return clampf(h, 0.25, 720.0) if h > 0.0 else (0.0 if h == 0.0 else -1.0)


static func _copies(n: int) -> int:
	return clampi(n, 1, 100)


## Days of a season, kept between 1 and a real season (91).
static func _season(d: float) -> float:
	return clampf(d, 1.0, 91.0) if is_finite(d) else 14.0
