extends RefCounted
## The server inside the game, for single player (plan/architecture/server.md, decision
## 153): the one place the client loads the server's code. The player joins it as a
## link (PlayerLink) and talks to it through a Connection over a loop: the request's
## bytes go into the link, the state it changed comes back as events before the reply,
## and `flush` after each tick brings the rest. So the game is played through the
## protocol even alone, what it costs is measured here (Connection's counters), and
## nothing works only over the loop. The server's loop is a node under the tree's root
## (Runner): it ticks the session and has the world made before the client's frame, and
## it is stopped when the client's scene leaves the tree (Main), unless kept (С5). The
## world is the player's own: the playtest switches go as requests (Protocol.CHEATS), as
## on a playtest server, and the game's settings of the world (set_world) are the server's.
## The player's link is a socket's in all but sending the world: the body told is checked
## (in the game only in the developer mode, check_own_moves) and the hands' work paced as over a socket
## (Player.check_moves, Requests.paced), and the
## playtest's actions are requests (Protocol.KIT, CLEAR_LAND), so a rule that works alone
## works on a server (2026-11-27 audit NET-11). The world is not sent: the client draws the
## session's own (one process). `player` and `workshop` are the save's (main_world.gd).
## On a computer the menu's «Создать сервер» makes here the server of the terminal
## (src/server/server_main.gd, `host`), which the game then joins over a socket; or starts it
## as a process of its own, without a window, which goes on when the game is closed (`launch`,
## ApartServer).

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Runner := preload("res://src/server/runner.gd")
const ServerLoad := preload("res://src/server/server_load.gd")
const RealWeather := preload("res://src/server/real_weather.gd")
const Connection := preload("res://src/client/net/connection.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
## The server made from the menu: compiled only when one is made; its settings.
const SERVER_MAIN := "res://src/server/server_main.gd"
const SERVER_CONFIG := "res://src/server/config.gd"
const TUNNEL := "res://src/server/tunnel.gd"
## Where the engine's own log of a server apart goes: the game's (user://logs/godot.log) is left alone.
const SERVER_LOG := "user://logs/server.log"
## How it is started on Linux: with an output of its own, for a write into the game's kills it once whoever read that is gone
## (a launcher, a pipe). `exec` keeps the number of the process; the engine gives it a session of its own itself.
const DETACHED := "exec \"$0\" \"$@\" </dev/null >/dev/null 2>&1"

var session
var link: PlayerLink
var runner: Runner
## The weather of the real world pinned on the session's clock while the game's setting
## asks (Settings.apply); with the loop only.
var real_weather: RealWeather
## The player's character and workshop on the server.
var player
var workshop


## Makes the server's loop for `s` (Session) under `tree_root`; with none (tests), there
## is no loop and the test steps the session itself.
func _init(s, tree_root: Node = null) -> void:
	session = s
	if tree_root != null:
		runner = Runner.new(s)
		# The rules step 20 times a second whatever the frame rate (optimization row 22).
		runner.tick = Runner.LOCAL_TICK
		tree_root.add_child(runner)
		# Nobody to keep the land from: as many claims as the player likes (Territory.most_claims).
		s.rules.territory_claims = 0
		real_weather = RealWeather.new()
		real_weather.clock = s.clock
		runner.add_child(real_weather)


## What the game `game` holds, for the page of its statistics: "chunks", "animals", "things" and "memory", the bytes of this
## process, -1 where the system does not say (ServerLoad).
static func held(game) -> Dictionary:
	return ServerLoad.held(game).merged({"memory": ServerLoad.memory()})


## The server the menu makes (С5.2) with the settings `values` (Config's: title, port,
## max_players, password, world, seed_value, settings), started at once: its world
## opened (its bundles activated) and listening; the node goes under `tree_root` at the
## end of the frame and outlives the game's scene. Its `failed` says why it did not
## start; its settings are written to the server's settings file, so a server from the
## terminal starts the same. `own_keys`: who the player of this game is to a server
## (ServerLink.own_keys), so the world's own character is theirs (OwnPlayer); `other_keys`: who their other characters are.
static func host(values: Dictionary, tree_root: Node, own_keys: Array = [], other_keys: Array = []) -> Node:
	var node: Node = load(SERVER_MAIN).new()
	node.name = "HostedServer"
	node.hosted = true
	node.own_keys = own_keys
	node.other_keys = other_keys
	node.config.read()
	node.config.take(values)
	node.config.owner.assign(own_keys)
	node.config.others = other_keys
	node.config.console = false
	if node.start():
		node.config.write()
		tree_root.add_child.call_deferred(node)
	return node


## Starts the server with the settings `values` (as `host`) as a process of its own, without a window: it goes on when
## the game is closed. The settings go to it in the server's settings file, the password too, so that no word of them is
## on a command line; how it gets on is seen by ApartServer. The world must be let go by the game first. The number of the
## process, -1 when the system started none.
static func launch(values: Dictionary, own_keys: Array = [], other_keys: Array = []) -> int:
	var c = load(SERVER_CONFIG).new()
	c.read()
	c.take(values)
	c.owner.assign(own_keys)
	c.others = other_keys
	if not c.write():
		return -1
	var args := PackedStringArray(["--headless", "--log-file", ProjectSettings.globalize_path(SERVER_LOG)])
	if OS.has_feature("editor"):
		# From the sources: the engine is told where they are.
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--server", "--no-console"])
	if c.file != c.FILE:
		args.append_array(["--config", c.file])
	DirAccess.make_dir_recursive_absolute(SERVER_LOG.get_base_dir())
	if OS.has_feature("linux"):
		return OS.create_process("/bin/sh", PackedStringArray(["-c", DETACHED, OS.get_executable_path()]) + args)
	return OS.create_process(OS.get_executable_path(), args)


## The settings of the server the menu makes, as its window «Создать сервер» shows
## them (Config.shown): those of the server's settings file, or the defaults when `saved` is
## off.
static func server_settings(saved := true) -> Dictionary:
	var c = load(SERVER_CONFIG).new()
	if saved:
		c.read()
	return c.shown()


## Whether the player is to be asked before a server's tunnel: cloudflared is not on this computer, but the game can
## download it (Tunnel.must_ask).
static func tunnel_asks() -> bool:
	var c = load(SERVER_CONFIG).new()
	c.read()
	return load(TUNNEL).must_ask(c.cloudflared)


## The settings (Config) of a server as it told them itself, `values` (Config.shown): for the window of a server apart.
static func config_of(values: Dictionary):
	var c = load(SERVER_CONFIG).new()
	c.take(values)
	return c


## Stops the server's loop and frees it at the end of the frame (Main calls this while
## the tree is taking its scene out, when a child cannot be removed at once); the session
## lets its players go (Session.close).
func stop() -> void:
	if runner == null:
		return
	runner.set_process(false)
	runner.queue_free()
	runner = null
	real_weather = null
	session.close()


## The player joins the server by their number in the world `id` (OwnPlayer); the client's connection to it.
func join(id := OwnPlayer.FIRST) -> Connection:
	link = PlayerLink.new(session)
	link.who.id = id
	# The world is the player's own: they may see what the animals have in mind and use
	# the playtest switches (Settings.send_cheats), the developer mode's only (Settings.set_testing).
	link.requests.may_debug = true
	link.requests.may_cheat = true
	link.requests.may_host = true
	link.who.check_moves = true
	link.requests.paced = true
	player = link.who
	workshop = link.workshop
	return Connection.new(deliver)


## The game's settings of this world, as a server's are of its Config (Settings.apply):
## the pace of its clock `day_speed` (the playtest's «Ход времени» multiplies it, Cheats),
## the days of a season `season_days`, the real world's time, season and weather, what a death takes
## (Rules.death_loss).
func set_world(day_speed: float, season_days: float, real_time: bool, real_season: bool, real_weather_on: bool,
		death_loss: String) -> void:
	if link != null:
		# The clock that runs takes it at once, as many times quicker as the playtest has it.
		session.clock.time_speed *= day_speed / link.requests.day_speed
		link.requests.day_speed = day_speed
	session.clock.season_days = season_days
	session.clock.real_time = real_time
	session.clock.real_season = real_season
	session.rules.death_loss = death_loss
	if real_weather != null:
		real_weather.enabled = real_weather_on


## The number of the player of this device (what the things they set down keep as `by`).
func player_id() -> int:
	return player.id


## Puts the server's body at `at` (world units) at once, where the client put its own:
## the save's place, the spawn found once the ground is known, a test's. The body told is
## checked (Player.check_moves), so a jump the body did not walk would be refused.
func place(at: Vector3) -> void:
	player.teleport(at)


## For the picture tools and tests that put the body anywhere and work the hands at any
## pace (tools/shot.gd, net_requests_test): the body told and the hands' work are taken as
## they come, unchecked. Never in the game.
func trust_client() -> void:
	_trusted = true
	player.check_moves = false
	link.requests.paced = false


## Whether the body told is checked (Player.check_moves): in the game only in the developer mode (Settings.apply,
## the user's pick 2026-12-10). Checked, the server walks the body again from each INPUT, so a phone ran the body's
## step twice a frame (~0.3 ms on a PC, several on a phone); the developer still meets what a socket's player
## would. The hands' work stays paced either way; trust_client's tools and tests keep their own.
func check_own_moves(on: bool) -> void:
	if player != null and not _trusted:
		player.check_moves = on


## The way the vessel the player rows points, as the client's body turned it (Body.heading). A body told but not walked again
## here (check_own_moves) turns nothing: the vessel went on pointing the way it was boarded for all that asks the server, and
## turned back to it as its rower stepped off.
func steer(way: float) -> void:
	if player != null and not player.check_moves:
		player.body.heading = way


var _trusted := false


## The looks picked on the «Персонаж» tab (ServerList) go to the character when it has
## none: a new one, or one saved before there were looks. Called after the save is read.
func take_looks() -> void:
	if player.looks.is_empty():
		player.looks = Looks.picked(ServerList.player_looks())


## Takes the message in `bytes` to the server and gives back what the server sends:
## for a request, what it changed (the world's stream and the zone's chunks wait for the
## frame's flush), then the reply; nothing for an event (INPUT), as a socket does
## (ServerHandshake; audit NET-110).
func deliver(bytes: PackedByteArray) -> Array:
	var reply: Variant = link.handle(bytes)
	if not reply is PackedByteArray:
		return []
	var back: Array = Array(link.flush(0))
	back.append(reply)
	return back


## Brings the client's connection `net` the events of the tick.
func flush(net: Connection) -> void:
	for b in link.flush():
		net.receive(b)


## Stops the server's steps as the pause does (`on`, the death screen: Runner.held) or lets them go.
func hold(on: bool) -> void:
	if is_instance_valid(runner):
		runner.held = on


## How many players the session of this device has (the host and its bots, the joined).
func player_count() -> int:
	return session.players.size()
