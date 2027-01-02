extends Node
## The server run from the terminal (plan/architecture/server.md, С3): the root of
## scenes/server.tscn, which main.gd changes to on `--server` before building anything
## of the client (`godot --headless --path . -- --server [--port N] [--world <folder>]
## [--seed N] [--players N] [--password <word>] [--config <file>] [--tunnel]
## [--real-weather] [--playtest …]`, see Config; a playtest server: PlaytestHost; bots and
## other worlds on «/test»: TestCommands; with
## `--tunnel` it runs cloudflared beside it and logs the address friends join from the internet, Tunnel, С7; with `--real-weather` the
## world's weather is the real one where the server is, RealWeather). It opens
## the world the way the game does (a save under user://saves: the bundles it was made
## with, its materials, clock and things; else a new world of the seed and settings),
## makes the ground round the spawn and the camp there in a new world, lets the animals
## come, and listens (Server). The server's loop (src/server/runner.gd, never paused)
## ticks the session before each frame; then the connections are polled, the terminal's
## lines done (Console) and the events of the tick sent. The animals come when the
## first player does (Server). The world and the players are saved (ServerStore, С4)
## every Config.autosave seconds, when a character leaves and on stop.
## The same node is the server made from the menu on a computer («Создать сервер», С5.2;
## `hosted`, made by LocalHost.host): its settings are given, not read; it is started
## at once (`start`), lives under the tree's root over the game's restarts, does not
## cap the frames nor read the terminal, goes on while the game is paused, and keeps
## the last lines of its log for the window; once stopped it says `stopped`.

const Journal := preload("res://src/shared/log/journal.gd")
const Config := preload("res://src/server/config.gd")
const Console := preload("res://src/server/console.gd")
const Server := preload("res://src/server/server.gd")
const Runner := preload("res://src/server/runner.gd")
const ServerStore := preload("res://src/server/server_store.gd")
const ServerLoad := preload("res://src/server/server_load.gd")
const Tunnel := preload("res://src/server/tunnel.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const Knock := preload("res://src/shared/world/knock.gd")
const HostDoor := preload("res://src/server/host_door.gd")
const ServerNote := preload("res://src/shared/world/server_note.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const LanBeacon := preload("res://src/server/lan_beacon.gd")
const Lan := preload("res://src/shared/net/lan.gd")
const RealWeather := preload("res://src/server/real_weather.gd")
const PlaytestHost := preload("res://src/server/playtest_host.gd")
const TestCommands := preload("res://src/server/test_commands.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Session := preload("res://src/shared/game/session.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Numbering := preload("res://src/shared/world/numbering.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
## The test world's plan, compiled only for the test world (WorldStore.TEST_SEED), the
## demo world's (WorldStore.DEMO_SEED) and the benchmark's (WorldStore.BENCH_SEED).
const TEST_GROUND := "res://src/shared/world/test_manor.gd"
const DEMO_WORLD := "res://src/shared/world/demo_world.gd"
const BENCH_LAND := "res://src/shared/world/bench_land.gd"
const Mods := preload("res://src/shared/content/mods.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")

## Frames a second: the tick's steps, and the time the world is made in (Runner).
const FPS := 60
## Chunks each way round the spawn made before the server listens: the spawn is looked
## for within 24 cells of the guess (WorldGen.find_spawn).
const SPAWN_REACH := 2
## Seconds to wait for the connections to close after stop.
const STOP_WAIT := 1.0
## Lines of the log kept for the window.
const LOG_LINES := 60
## The process's exit code when the server could not start (the world not opened, the
## port taken): the start scripts (assets/pc/) do not start it again, as they do after a
## crash; a stop is 0.
const START_FAILED := 2

## The server has stopped (the connections closed, the world saved).
signal stopped
## A new world is played in place of the old one (renew), `server` a new one.
signal renewed

## The settings; a test sets them before adding the node to the tree.
var config := Config.new()
var session: Session
var runner: Runner
var server: Server
var console: Console
var store: WorldStore
## The save, null with `--no-save`.
var saves: ServerStore
## The world held while it is played (WorldHold), null with `--no-save`: no other process of this computer opens it
## meanwhile, and the game finds and looks after a server of its own through its door (HostDoor).
var hold: WorldHold
var _host_door := HostDoor.new(self)
## The mark «a run is going» in the save's folder (RunMark), null with `--no-save`; its
## `found` is not empty when the run before ended without a stop (a crash).
var run_mark: RunMark
## When it was started (msec of this process), and the note a server of its own leaves the games here (ServerNote), "" none.
var started_ms := 0
var _note := ""
## The world's seed and WorldGen settings, and where the players start, in world units.
var seed_value := 0
var settings := {}
## The bundles the world is played with, in order (Mods.activate).
var mods: Array = []
var spawn := Vector3.ZERO
## The world had a save (its clock and things came from it).
var had_save := false
## The process ends once the server stopped (a test keeps it).
var quit_on_stop := true
## Made in the game from the menu (see the top).
var hosted := false
## Who the player who made it in the game is to a server (ServerLink.own_keys); of a server of its own as the settings
## say (Config.owner), none when it was never made in the game; whose the world played is by them (OwnPlayer.settle).
var own_keys: Array = []
## Who the other characters of that player are (Config.others).
var other_keys: Array = []
var _own := {}
## Why it could not start, "" when it did (or has not tried).
var failed := ""
## The last lines of the log, the newest last.
var log_lines: Array[String] = []
## How it keeps up.
var meter := ServerLoad.new()
## The tunnel from the internet (С7), null without `tunnel` in the settings.
var tunnel: Tunnel
## Its state as the log told it last (_tell_tunnel).
var _tunnel_was := Tunnel.OFF
## The server's card in the home network (LanBeacon): null when Config.lan is off or it
## listens only on this machine.
var beacon: LanBeacon
## The weather of the real world on the world's clock, null without `real_weather` in
## the settings.
var real_weather: RealWeather
## «/test …»: bots and other worlds (TestCommands); the playtest server's time
## (PlaytestHost), null on another server.
var test_commands: TestCommands
var playtest_host: PlaytestHost
var _started := false
var _stop_at := -1.0
var _meta := {}
## Why the world was not opened, for the player (failed), when its bundles are not all
## here (Mods.missing); "" otherwise.
var _refusal := ""
## The seed of the world renew asked for, while the players are put out; null otherwise;
## and its save's folder ("" for the world of the seed).
var _renew_seed: Variant = null
var _renew_folder := ""
## The copy of this world it goes back to then (restore), "" for none.
var _renew_copy := ""
## The keys of the players here when the world changes (Server.moved_keys).
var _moved_keys := {}


func _ready() -> void:
	if hosted:
		process_mode = Node.PROCESS_MODE_ALWAYS
	elif not _started and OS.get_cmdline_user_args().has("--restore"):
		config.read()
		config.take_args(OS.get_cmdline_user_args())
		Journal.begin("server", "%s %s" % [Protocol.game_name(), Protocol.build_version()])
		var ok := _restore_alone()
		_unmark_run()
		set_process(false)
		get_tree().quit(0 if ok else START_FAILED)
		return
	if not _started and not start():
		get_tree().quit(START_FAILED)


## Opens the world and listens; false (and `failed` says why) when it cannot.
func start() -> bool:
	var ok := _start()
	if not ok:
		# The world is let go: the game may play it, or another server.
		_unmark_run()
	_write_note({"failed": failed} if not ok else ({"world": hold.dir} if hold != null else {}))
	return ok


func _start() -> bool:
	_started = true
	started_ms = Time.get_ticks_msec()
	if not hosted:
		Engine.max_fps = FPS
		config.read()
		config.take_args(OS.get_cmdline_user_args())
		own_keys = config.owner.duplicate()
		other_keys = config.others.duplicate()
		_note = ServerNote.beside(config.read_from())
		# A server of its own keeps its journal (a game's server writes into the game's).
		Journal.begin("server", "%s %s" % [Protocol.game_name(), Protocol.build_version()])
	say("%s, build %s, protocol %d" % [Protocol.game_name(), Protocol.build_version(), Protocol.VERSION])
	if not _open_world():
		failed = _refusal if _refusal != "" else Lang.line("[the_world_could_not_be_opened]",
			[str(log_lines.back()).get_slice("] ", 1) if not log_lines.is_empty() else ""])
		return false
	_make_server()
	server.moved_keys = _moved_keys
	_moved_keys = {}
	_open_saves()
	# A server of its own draws no trees (TreeVolumes): its mods' parsed files are read, let them go.
	if not hosted:
		Content.release_parsed()
	if config.console and not hosted and OS.get_stdin_type() != OS.STD_HANDLE_INVALID:
		console = Console.new()
		console.start()
	var err := server.listen()
	if err != OK:
		say("cannot listen on port %d (%s)" % [config.port, error_string(err)])
		failed = Lang.line("[port_is_taken]", [config.port])
		server = null
		return false
	say("listening on port %d, at most %d players%s" % [config.port, config.max_players,
		", password required" if config.password != "" else ""])
	if config.tunnel:
		open_tunnel()
	open_beacon()
	if config.real_weather:
		_start_weather()
	if config.playtest and not hosted:
		playtest_host = PlaytestHost.new(self)
		add_child(playtest_host)
	test_commands = TestCommands.new(self)
	add_child(test_commands)
	return true


## The weather of the real world where the server is, pinned on the world's clock.
func _start_weather() -> void:
	real_weather = RealWeather.new()
	real_weather.clock = session.clock
	real_weather.report = say
	real_weather.enabled = true
	add_child(real_weather)
	say("real weather: finding where the server is…")


## The settings that change while the server runs (the window «Создать сервер» →
## «Настройки» of a server made in the game): of `values` (LocalHost.server_settings'
## keys) how many players it takes, how often it saves, how long a day lasts, the real
## weather, the name, the password (asked of those who come in from then on), the message of the day and the rules (over
## Config.rules); the port and the tunnel hold until it starts again. They take effect at once and go into its settings
## file. Only what `values` names changes: what «Тестирование» has switched otherwise meanwhile (Cheats) stays.
func apply_settings(values: Dictionary) -> void:
	# How many times quicker than its own day the clock goes now («Ход времени» of «Тестирование»).
	var boost: float = session.clock.time_speed / config.day_speed() if session != null else 1.0
	if values.has("title"):
		var called := Protocol.clean_text(str(values.title), ServerFacts.TITLE_MOST)
		if called != "":
			config.title = called
	if values.has("password"):
		config.password = str(values.password)
	if values.has("max_players"):
		config.max_players = maxi(1, int(values.max_players))
	if values.has("autosave"):
		config.autosave = maxf(1.0, float(values.autosave))
	if values.has("backup_every"):
		config.backup_every = config._hours(float(values.backup_every))
	if values.has("backup_keep"):
		config.backup_keep = config._copies(int(values.backup_keep))
	if values.has("day_minutes"):
		config.day_minutes = config._day(float(values.day_minutes))
	if values.has("season_days"):
		config.season_days = config._season(float(values.season_days))
	if values.has("real_weather"):
		config.real_weather = bool(values.real_weather)
	if values.has("real_time"):
		config.real_time = bool(values.real_time)
	if values.has("real_season"):
		config.real_season = bool(values.real_season)
	if values.has("wait_empty"):
		config.wait_empty = bool(values.wait_empty)
	if values.has("motd"):
		config.motd = str(values.motd)
	if values.has("tunnel_fetch"):
		# The host agreed to the download while the server runs: a tunnel that waits for the program goes on.
		config.tunnel_fetch = bool(values.tunnel_fetch)
		if config.tunnel_fetch and tunnel != null and tunnel.state == Tunnel.MISSING:
			close_tunnel()
			open_tunnel()
	if values.get("rules") is Dictionary:
		config.rules.merge(values.rules, true)
	if session != null:
		if values.get("rules") is Dictionary:
			session.rules.from_dict(values.rules)
		session.clock.time_speed = config.day_speed() * boost
		session.clock.season_days = config.season_days
		session.clock.real_time = config.real_time
		session.clock.real_season = config.real_season
	if saves != null:
		saves.every = config.autosave
		saves.backups.every = config.backup_every
		saves.backups.keep = config.backup_keep
	if config.real_weather and real_weather == null and session != null:
		_start_weather()
	elif real_weather != null:
		real_weather.enabled = config.real_weather
	# What was changed and no more: a server from the terminal has arguments of this run too.
	config.keep_all(values.keys().filter(func(k: Variant) -> bool: return k is String and k in config))
	say("settings changed: %d players, autosave %ds, day %d min, season %d days, real weather %s, pvp %s, a death takes %s" % [
		config.max_players, roundi(config.autosave), roundi(config.day_minutes), roundi(config.season_days),
		"on" if config.real_weather else "off", config.pvp, config.death_loss])


## The save of the world opened (ServerStore), and who may come in from it.
func _open_saves() -> void:
	saves = null
	if not config.save:
		say("the world is not saved (--no-save)")
		return
	saves = ServerStore.new(store, session, {"seed": seed_value, "settings": settings, "mods": mods}, _meta, _own)
	saves.every = config.autosave
	_tell_cut_short()
	var left := saves.clean()
	if left > 0:
		say("a save was cut short: %d unfinished files removed, the world is as of the save before" % left)
	saves.backups.every = config.backup_every
	saves.backups.keep = config.backup_keep
	saves.backups.report = say
	if had_save and store.world_good() and saves.backups.wants(session.clock.ran):
		# As the last run left it, before this one writes anything.
		saves.backups.begin(_meta)
	server.store = saves
	server.backups = saves.backups
	server.load_access()
	server.next_id = saves.next_player()


## The player of this computer, whose worlds are played here, goes by `keys` now (ServerLink.own_keys): this world's own
## character is theirs (Server.owned_by) unless it is one of `others`, their other characters, and the settings say so from the
## next start on (Config.owner, others).
func know_owner(keys: Array, others := []) -> void:
	server.owned_by(keys, config.owner, others)
	if keys == config.owner and others == config.others:
		return
	own_keys = keys.duplicate()
	other_keys = others.duplicate()
	config.owner.assign(keys)
	config.others = others.duplicate()
	config.keep_all(["owner", "others"])


## Holds the world of folder `dir` (WorldHold), so nobody else on this computer opens it while it is played here; false
## when somebody plays it already: the game itself, the server made in another window of it, another server.
func _hold_world(dir: String) -> bool:
	if not config.save:
		return true
	var knock := Knock.new(dir)
	if knock.wait():
		knock.close()
		say("the world %s is played already on this computer: %s" % [dir, knock.card])
		_refusal = "[world_played_already]"
		return false
	hold = WorldHold.new(dir, WorldHold.HOSTED if hosted else WorldHold.SERVER, Protocol.build_version(),
		_host_door.answer if not hosted else Callable())
	add_child(hold)
	run_mark = hold.mark
	return true


## Says when the run of the world before this one was cut short (RunMark.found; a crash: the start scripts start the
## server again).
func _tell_cut_short() -> void:
	var last := run_mark.found if run_mark != null else {}
	if last.is_empty():
		return
	say(Lang.t(Lang.line("[last_run_cut_short]", [last.started])))
	var saved := str(_meta.get("saved", "")).replace("T", " ")
	if had_save and saved != "":
		say(Lang.t(Lang.line("[world_as_of_save]", [saved])))


## The world is let go, all of it written: its mark goes (the run ended as it should), the door is shut.
func _unmark_run() -> void:
	if hold != null:
		hold.release()
		hold.queue_free()
		hold = null
		run_mark = null


## Leaves the note `d` for the games of this computer (ServerNote), a server of its own; {} takes it away.
func _write_note(d: Dictionary) -> void:
	if d.is_empty():
		ServerNote.clear(_note, false)
	else:
		ServerNote.write(_note, d)


func _make_server() -> void:
	server = Server.new(session, config, {"seed": seed_value, "settings": settings, "mods": mods,
		"materials": Array(Mat.IDS), "spawn": spawn, "start": session.peace.spots})
	server.keep_setting = config.keep
	server.load_words = func() -> PackedStringArray: return meter.words(self)
	server.go_back = restore


## Plays the world of `new_seed` in place of this one, or the one saved in `folder` (a
## name under WorldStore.root): this one is saved (Server.stop), the players are put out
## to come in again (Protocol.CLOSE_RENEW: their games do it by themselves), the port, the tunnel
## and who may give commands stay. False while stopping.
func renew(new_seed: int, folder := "") -> bool:
	if server == null or server.stopping:
		return false
	# A save whose bundles are not all here is not opened: the server would stop.
	var path := config.world_of(new_seed)
	if folder != "":
		path = folder if folder.contains("://") or folder.begins_with("/") else WorldStore.root + "/" + folder
	var opened := WorldStore.read_world(path)
	if opened.error != "":
		say("cannot read the save %s; this world stays" % opened.error)
		return false
	var missing := Mods.missing(opened.meta)
	if not missing.is_empty():
		say("the world %s needs bundles that are not here: %s; this world stays" % [path, ", ".join(missing)])
		return false
	if config.save and (hold == null or path != hold.dir) and Knock.new(path).wait():
		say("the world %s is played already on this computer; this world stays" % path)
		return false
	say("another world (%s): everyone leaves and comes in again" % (folder if folder != "" else str(new_seed)))
	_move_out(new_seed, folder, "[the_server_moves_to_another_world]")
	return true


## Puts the world back to its copy `name` (WorldBackups): it is saved and copied as it is now, the players are put out to come
## in again, as by `renew`. Why not, "" when it is on its way.
func restore(name: String) -> String:
	if server == null or server.stopping or saves == null:
		return "the world is not saved: it has no copies"
	var why := _copy_refused(saves.backups, name)
	if why != "":
		return why
	say("the world goes back to its copy %s: everyone leaves and comes in again" % name)
	_renew_copy = name
	_move_out(seed_value, store.dir, "[the_world_goes_back]")
	return ""


## Why the world cannot go back to copy `name` of `backups`, "" when it can.
func _copy_refused(backups: WorldBackups, name: String) -> String:
	var opened := backups.read(name)
	if opened.meta.is_empty():
		return "the copy %s cannot be read" % name
	var missing := Mods.missing(opened.meta)
	return "the copy %s needs bundles that are not here: %s" % [name, ", ".join(missing)] if not missing.is_empty() else ""


## Everyone is put out, told `why`, to come in again to the world of `new_seed` or of `folder` (_swap_world).
func _move_out(new_seed: int, folder: String, why: String) -> void:
	_renew_seed = new_seed
	_renew_folder = folder
	# Those here now come back to the other world as known (Server.moved_keys).
	_moved_keys = server.moved_keys.duplicate()
	for key: String in server.accounts:
		if not server.accounts[key].bot:
			_moved_keys[key] = true
	server.stop(why, Protocol.CLOSE_RENEW)


## The players are out: the old world goes, the new one is made, and the server listens
## again (renew); stops when the new world cannot be made or the port listened on.
func _swap_world() -> void:
	config.seed_value = int(_renew_seed)
	config.world = _renew_folder
	_renew_seed = null
	_renew_folder = ""
	_stop_at = -1.0
	if _renew_copy != "":
		_go_back(saves.backups, _renew_copy, saves.meta)
		_renew_copy = ""
	_unmark_run()
	remove_child(runner)
	runner.queue_free()
	session.close()
	had_save = false
	_meta = {}
	var access: Dictionary = server.access
	if not _open_world():
		_quit()
		return
	if real_weather != null:
		real_weather.clock = session.clock
	_make_server()
	server.moved_keys = _moved_keys
	_moved_keys = {}
	_open_saves()
	# The hosts and the blocked stay the server's, whichever world it plays.
	for k: String in Server.BY_KEY + ["listed_keys"]:
		server.access[k].merge(access[k])
	for k in ["banned_names", "listed"]:
		for v in access[k]:
			if not v in server.access[k]:
				server.access[k].append(v)
	server.access.listed_only = server.access.listed_only or access.listed_only
	# Written into the new world's access.json, so a restart there keeps them.
	server._save_access()
	if server.listen() != OK:
		say("cannot listen on port %d again" % config.port)
		_quit()
		return
	say("listening on port %d again, world %d" % [config.port, seed_value])
	if hold != null:
		_write_note({"world": hold.dir})
	renewed.emit()


## The world, saved and played by nobody now, is copied as it is (`meta` its world.json) and takes its copy `name`; it stays
## as it is when either fails.
func _go_back(backups: WorldBackups, name: String, meta: Dictionary) -> bool:
	backups.stop()
	backups.wanted = WorldBackups.BEFORE
	# The one it goes back to is not pushed out by the one made now.
	var keep := backups.keep
	backups.keep = backups.list.size() + 1
	var had := backups.list.size()
	backups.begin(meta, false)
	backups.keep = keep
	var ok := backups.list.size() > had and backups.restore(name)
	say("the world is as of its copy %s" % name if ok else "the world could not go back to its copy %s: it stays as it was" % name)
	return ok


## `--restore`: the world goes back to a copy of its own, and nothing is started. True when it did; the copies there are are
## listed where the one asked for is none of them.
func _restore_alone() -> bool:
	var dir := config.world_path()
	if not DirAccess.dir_exists_absolute(dir):
		say("no world %s" % dir)
		return false
	config.save = true
	if not _hold_world(dir):
		return false
	var backups := WorldBackups.new(dir)
	backups.report = say
	var name := backups.find(config.restore)
	if name == "":
		for line in backups.words():
			say(line)
		return false
	var why := _copy_refused(backups, name)
	if why != "":
		say(why)
		return false
	var now := WorldStore.read_world(dir)
	if now.error == "" and not now.meta.is_empty():
		return _go_back(backups, name, now.meta)
	# What cannot be read is no loss, and no copy.
	var ok := backups.restore(name)
	say("the world is as of its copy %s" % name if ok else "the copy %s could not be laid out: is there room on the disk?" % name)
	return ok


## Stops as by `stop`, but the players' games come in again by themselves (Protocol.CLOSE_RENEW): the game this server was
## made in is being closed, and one apart from it takes the world over at the same port (ServerLink.hand_over).
func leave_to_another() -> void:
	server.stop(Protocol.STARTS_AGAIN, Protocol.CLOSE_RENEW)


## Starts the tunnel from the internet (Tunnel); its address comes a few seconds later.
func open_tunnel() -> void:
	if tunnel != null:
		return
	tunnel = Tunnel.new()
	tunnel.fetches = config.tunnel_fetch
	tunnel.host = self
	tunnel.start(config.port, config.cloudflared)
	_tell_tunnel(Tunnel.OFF)
	_tunnel_was = tunnel.state


## Says in the log how the tunnel stands when that is another than `was`.
func _tell_tunnel(was: String) -> void:
	if tunnel.state == was:
		return
	match tunnel.state:
		Tunnel.FETCHING:
			say("tunnel: downloading cloudflared from github.com/cloudflare/cloudflared…")
		Tunnel.STARTING:
			say("tunnel: starting %s…" % tunnel.program)
		Tunnel.MISSING:
			say("tunnel: %s%s" % [tunnel.failed, "; or start with --tunnel-fetch to have it downloaded" if Tunnel.must_ask(config.cloudflared) else ""])
		Tunnel.AGAIN:
			say("tunnel: %s; again in %d s" % [tunnel.failed, tunnel.wait()])


## Starts answering the games of the home network (LanBeacon), unless Config.lan is off,
## the server listens only on this machine or the build has no UDP (the browser).
func open_beacon() -> void:
	if beacon != null or not config.lan or OS.has_feature("web") \
			or config.bind.begins_with("127.") or config.bind == "localhost" or config.bind == "::1":
		return
	beacon = LanBeacon.new()
	beacon.open()


func close_beacon() -> void:
	if beacon != null:
		beacon.close()
		beacon = null


## The card the beacon sends: the port and what the server tells of itself (Server.facts).
func _lan_card() -> PackedByteArray:
	return Lan.card(config.port, server.facts())


func close_tunnel() -> void:
	if tunnel != null:
		tunnel.stop()
		tunnel = null


## Opens the save or makes the world; false when the save cannot be read.
func _open_world() -> bool:
	var dir := config.world_path()
	# Before anything of it is read: who plays it now is writing it.
	if (config.world == "" or DirAccess.dir_exists_absolute(dir)) and not _hold_world(dir):
		return false
	store = WorldStore.new(dir)
	var meta := {}
	seed_value = config.seed_value
	settings = config.settings.duplicate()
	if store.exists():
		# world.json, or its backup when it cannot be read; neither: the folder is left
		# as it is (audit DATA-4).
		var opened := store.open_world()
		if opened.error != "":
			say("cannot read the save %s; the folder is left as it is" % opened.error)
			for line in WorldBackups.new(dir).words() if not WorldBackups.listed(dir).is_empty() else PackedStringArray():
				say(line.replace("restore <number>", "a start with --restore <number>"))
			_refusal = "[world_save_unreadable]"
			return false
		meta = opened.meta
		if opened.backup:
			say("world.json of %s cannot be read: opened world.json.bak, the save before" % store.dir)
		var missing := Mods.missing(meta)
		if not missing.is_empty():
			say("cannot open the world %s: the bundles %s it was made with are not here; put the mods back (the save is left as it is)"
				% [store.dir, ", ".join(missing)])
			_refusal = Lang.line("[world_bundles_missing]", [", ".join(missing)])
			return false
		had_save = true
		_meta = meta
		seed_value = int(meta.seed)
		settings = WorldStore.settings_of(meta)
		say("world %s: %d chunks saved" % [store.dir, store.chunk_count()])
	elif config.world != "":
		say("no world %s" % store.dir)
		return false
	else:
		say("new world %d %s" % [seed_value, settings])
	mods = Mods.of_world(meta) if had_save else Mods.resolve(config.mods if not config.mods.is_empty() else Mods.all()).order
	for problem in Mods.activate(mods):
		say("content: " + str(problem))
	# Whose world it is, by the content just laid out: what is theirs goes by one number (OwnPlayer).
	_own = OwnPlayer.settle(store.dir, own_keys, meta, other_keys) if config.save else {}
	if config.save:
		_own.keys = own_keys + ServerStore.all_of(other_keys)
	if _own.get("ask", false):
		say("two characters of the host's are in this world and the game has not asked who goes on: they play on as the server's")
	var t0 := Time.get_ticks_msec()
	var maker: GDScript = WorldGen
	if seed_value == WorldStore.TEST_SEED:
		maker = load(TEST_GROUND)
	elif seed_value == WorldStore.DEMO_SEED:
		maker = load(DEMO_WORLD)
	elif seed_value == WorldStore.BENCH_SEED:
		maker = load(BENCH_LAND)
	var gen = maker.new(seed_value, 48, settings) if maker != WorldGen else WorldGen.new(seed_value, 48, settings, false)
	if maker == WorldGen and not gen.take_start(meta):
		gen.seek_spawn(-1)
		if gen.start_missed:
			var chosen: String = Biomes.of(Biomes.start_of(gen.settings.start)).get("id", str(gen.settings.start))
			say("no place for a start in the biome %s: the world starts on a meadow" % chosen)
	gen.saved = store
	gen.number_by(Numbering.of_world(meta if had_save else {}))
	var clock := Clock.new()
	clock.time_speed = config.day_speed()
	clock.season_days = config.season_days
	clock.real_time = config.real_time
	clock.real_season = config.real_season
	Session.read_clock(clock, meta if had_save else {})
	var placed := Placed.new()
	placed.read_footprints()
	session = Session.new(gen.world, gen, clock, Rules.of(config.rules), placed)
	# The ground round the spawn, so the players start on it and the camp has a place. A world played before is
	# started at the point its save keeps (Session.start_kept), not where the ground is free by now.
	var guess: Vector3i = gen.spawn_guess
	var kept: Variant = Session.start_kept(meta if had_save else {})
	if kept is Vector2:
		guess = Vector3i(floori(kept.x), guess.y, floori(kept.y))
	var key := WorldData.chunk_key(guess.x, guess.z)
	for dz in range(-SPAWN_REACH, SPAWN_REACH + 1):
		for dx in range(-SPAWN_REACH, SPAWN_REACH + 1):
			session.make_chunk(key + Vector2i(dx, dz))
	var cell := WorldGen.find_spawn(gen.world, guess, gen.settings.start != 0)
	spawn = (Vector3(cell) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	# What the save holds, the same code as single player's (Session.from_saved); a new
	# world gets the camp of the start at the spawn.
	session.from_saved(meta if had_save else {}, spawn, true, int(_own.get("id", 0)))
	runner = Runner.new(session)
	runner.pausable = false
	runner.playing = true
	add_child(runner)
	say("spawn %d, %d, %d; the land around made in %d ms" % [cell.x, cell.y, cell.z, Time.get_ticks_msec() - t0])
	return true


func _process(delta: float) -> void:
	if server == null:
		return
	if console != null:
		for line in console.lines():
			var out := server.command(line)
			if out != "":
				Journal.info("server", Lang.t(out), true)
	var took := runner.took_us
	var t := Time.get_ticks_usec()
	server.poll()
	t = runner.took("requests", t)
	server.flush()
	runner.took("sending", t)
	_wait_for_players()
	if beacon != null and not server.stopping:
		beacon.poll(_lan_card, Time.get_ticks_msec() / 1000.0)
	if tunnel != null and not server.stopping:
		if tunnel.poll():
			say("from the internet: %s" % tunnel.url)
			say("link for friends: %s" % tunnel.link())
		_tell_tunnel(_tunnel_was)
		_tunnel_was = tunnel.state
	if saves != null and not server.stopping:
		t = Time.get_ticks_usec()
		saves.update(delta, server)
		runner.took("saving", t)
	meter.slowest = server.slowest
	meter.note(took, self)
	for line in server.lines:
		say(line)
	server.lines.clear()
	if server.stopping:
		var now := Time.get_ticks_msec() / 1000.0
		if _stop_at < 0.0:
			_stop_at = now + STOP_WAIT
		if server.done() or now >= _stop_at:
			if _renew_seed != null:
				_swap_world()
			else:
				_quit()


## The world is saved when the window closes (a server made from the game's menu, which
## has a window) or the app is sent to the background: the autosave may be seconds away.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] \
			and saves != null and server != null and not server.stopping:
		saves.save(server, true)


func _exit_tree() -> void:
	_unmark_run()
	if failed == "":
		# Why it could not start is for the game that started it to read.
		_write_note({})
	close_tunnel()
	close_beacon()
	if session != null:
		session.close()


func _quit() -> void:
	if console != null:
		console.stop()
	close_tunnel()
	close_beacon()
	_unmark_run()
	_write_note({})
	say("server stopped")
	set_process(false)
	stopped.emit()
	if quit_on_stop and not hosted:
		get_tree().quit()


## How it keeps up (ServerLoad.told), for its window.
func load_told() -> Dictionary:
	return meter.told(self)


## The copies of the world (WorldBackups.told), for its window; {} where it is not saved.
func backups_told() -> Dictionary:
	return saves.backups.told() if saves != null else {}


## Does the host's command `line` as the terminal would; the words it printed.
func command(line: String) -> String:
	var out := server.command(line)
	if out != "":
		Journal.info("server", Lang.t(out), true)
	return out


## A line of the server's log, with the time.
func say(text: String) -> void:
	var line := "[%s] %s" % [Time.get_time_string_from_system(), text]
	Journal.info("server", line, true)
	log_lines.append(line)
	if log_lines.size() > LOG_LINES:
		log_lines.pop_front()


## Has the world stand still while nobody is in it (Config.wait_empty; Runner.waiting): the characters that wait for their
## players a while (Server.LINGER) are in it still.
func _wait_for_players() -> void:
	var now := config.wait_empty and server.accounts.is_empty()
	if now != runner.waiting and not server.stopping:
		runner.waiting = now
		say("nobody is in the world: it waits" if now else "the world goes on")

