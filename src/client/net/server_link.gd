extends RefCounted
## The game's way onto a server (С3.2, С5.2, decisions 153 and 189), kept apart from the
## scene Main builds: which server to join and as whom (`join`, set by «Присоединиться»,
## `--join` or a test), the socket to it and its welcome, why joining failed, the server
## made here from the menu (`hosted`), the server's mods' files taken before the game is
## let in (ModFetch) and joining again a server that goes over to another world. Joining,
## leaving, hosting and other mods all start the scene again (Main.restart): what must
## live over that restart is static here, the rest belongs to the scene's own link
## (`game.link`). Main asks it in order: start_hosting and read_join before anything is
## built, world_mods and use_mods for the bundles, open for the socket, wait_welcome
## while the loading screen shows.

const Journal := preload("res://src/shared/log/journal.gd")
const Socket := preload("res://src/client/net/socket.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const ApartServer := preload("res://src/client/net/apart_server.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const ModFetch := preload("res://src/client/net/mod_fetch.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Content := preload("res://src/shared/content/content.gd")
const ModFiles := preload("res://src/shared/content/mod_files.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")

## The host changed what a death takes (Rules.death_loss) while the player is here (take_rules).
signal loss_changed(loss: String)

const MODS_TRIES := 3
## Seconds to wait for a server's welcome.
const JOIN_WAIT := 15.0
## Seconds a server going over to another world (Protocol.CLOSE_RENEW) is given to come
## back, and between two tries to join it again.
const REJOIN_WAIT := 60.0
const REJOIN_EVERY := 2.0
## Seconds a game whose connection was lost tries to join again (the character waits
## Server.LINGER for its player).
const REJOIN_LOST := 30.0
## Whom a server lets cheat by its one setting (Config.CHEATS), in the words of its window and of
## «Тестирование»: to whom, and what it means.
const CHEATS := {
	"off": ["[cheats_for_nobody]", "[cheats_for_nobody_about]"],
	"host": ["[cheats_for_the_host]", "[cheats_for_the_host_about]"],
	"listed": ["[cheats_for_the_chosen]", "[cheats_for_the_chosen_about]"],
	"all": ["[cheats_for_everyone]", "[cheats_for_everyone_about]"]}

## The bundles a server far away plays with, when they are not the ones loaded: the
## scene is started again with them (decision 153, 5А).
static var pending_mods: Array = []
## How many addresses of the hosted server's tunnel the player was told of (tunnel_news).
static var _links_told := 0
## The mods' files of the server joined when they are not the game's own (decision 189):
## {"url", "digest", "table" (a path inside content/ → the file that holds it, ModFetch)},
## kept over the restarts of the scene while the game is on that server (use_mods);
## and how many times in a row the server said its files are others (a server whose
## files keep changing is given up, MODS_TRIES).
static var server_mods := {}
static var mods_tries := 0
## The set (its hash) the player was told is large to take (ModFetch.ASK_ABOVE): joining
## again takes it.
static var mods_allowed := ""
## The server that has not met the character whose code was entered here (Protocol.WHY_NEW) and that character (_here_anew),
## as the player was told: joining again begins anew there.
static var new_allowed := ""
## The server to join, kept over a restart of the scene ({url, name, password}): set
## by the «Присоединиться» screen (join_server) or `--join`, emptied when the player goes
## back to a world of their own (leave_server).
static var join := {}
## The command line and the page's address are read once, at the first start.
static var _args_read := false
## The address of `?server=` on the web: the menu opens «Присоединиться» with it.
static var offered := ""
## The server made from the menu on a computer (С5.2, LocalHost.host): it lives under
## the tree's root over the restarts, and the game joins it over a socket. `host_ask`
## holds its settings over the restart that starts it; `host_error` why it did not
## start; `show_host` opens the menu on its window after that restart, and `host_world` is the world of it, as HostScreen has it.
static var hosted: Node = null
static var host_ask := {}
static var host_error := ""
static var show_host := false
static var host_world := {}
## Until when (msec) a server going over to another world is tried again.
static var rejoin_until := 0
## What the loading screen says meanwhile.
static var rejoin_text := "[the_server_is_moving_to_n2]"

## The Main node.
var game
## The socket to the server far away, null in a world of this device; the address joined
## (from `join`, or set by a test before the scene starts), the player's name, the
## password given, the welcome the server gave and why joining failed (words for the
## loading screen and «Присоединиться», MainMenu.join_failed).
var socket: Socket
var join_url := ""
var player_name := "[player_n2]"
var join_password := ""
var welcome := {}
var join_error := ""
## The server's message of the day ("" none), and whether it was told since the welcome (take_motd).
var motd := ""
var _motd_told := false
## Whether the server's rules of play were told since the welcome (take_rules).
var _rules_told := false
## This welcome is of a game joined again by itself (`rejoin_until`), not by the player.
var returned := false
## The server made here goes over to one apart from the game (hand_over).
var _handing := false
## The server joined is the one of this computer that runs apart from the game.
var _joined_apart := false
## The server's mods' files being taken before the game is let in (_take_mods), null
## when none are.
var mod_fetch: ModFetch
## Whether the server joined lets this player cheat, who may there by its one setting
## (Config.CHEATS) and the clock's own pace (Protocol.CHEATS_MAY, take_cheats).
var may_cheat := false
var cheats := "off"
var day_speed := 1.0
## The hello was said (_say_hello).
var _said := false


func _init(game_: Node) -> void:
	game = game_


## The address to join: the one a test set, else the one of `join` (from the
## «Присоединиться» screen, or the command line's `--join <url>`, `--name`,
## `--password` read at the first start). On the web `?server=` only fills the
## «Присоединиться» screen (offered).
func read_join() -> void:
	if not _args_read:
		_args_read = true
		var args := OS.get_cmdline_user_args()
		var given := {"url": "", "name": "[player_n2]", "password": ""}
		for i in args.size() - 1:
			match args[i]:
				"--join":
					given.url = args[i + 1]
				"--name":
					given.name = args[i + 1]
				"--password":
					given.password = args[i + 1]
		if given.url != "" and given.password == "":
			given.password = OS.get_environment(Protocol.PASSWORD_ENV)
		if given.url != "":
			join = given
		if OS.has_feature("web"):
			var v: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('server') || ''", true)
			if v is String:
				offered = v
	if join_url == "" and not join.is_empty():
		join_url = join.url
		player_name = join.name
		join_password = join.password


## Whether the world is this device's alone, with no other players: only then may its pace change or it stand still
## (the death screen and its slow motion, the photo mode, the knowledge book).
func alone() -> bool:
	return game.host != null and join_url == "" and game.host.player_count() <= 1


## Starts the game again joined to the server of `url` as `name`.
func join_server(url: String, name: String, password: String) -> void:
	join = {"url": url, "name": name, "password": password}
	mods_tries = 0
	# After the tap that asked it is over (its sound played in this scene).
	game.restart.call_deferred()


## The next start is a world of this device's own again, not the server's.
func leave_server() -> void:
	join = {}


## The loading was cancelled: a server's world is left (a server made here keeps
## running and its window opens: the world loads behind it again).
func cancel() -> void:
	if hosted != null:
		show_host = true
	elif join_url != "":
		leave_server()


## Starts the game again with a server made here of the settings `values` (Config's,
## and "player": the host's name), joined to it (see start_hosting).
func host_server(values: Dictionary) -> void:
	host_ask = values.duplicate()
	game.restart.call_deferred(false)


## Before anything of the scene is built: the server of `host_ask`, when one was asked
## for, is made (its world's bundles activated), and the game joins it at its port as the
## host, with those bundles; the menu opens on the server's window.
func start_hosting() -> void:
	if host_ask.is_empty():
		return
	var values := host_ask
	host_ask = {}
	show_host = true
	var player := _ready_to_host(values)
	var node := LocalHost.host(values, game.get_tree().root, own_keys(), other_keys())
	if node.failed != "":
		host_error = node.failed
		node.free()
		return
	host_error = ""
	hosted = node
	join = {"url": "ws://127.0.0.1:%d" % node.config.port, "name": player, "password": node.config.password}
	pending_mods = node.mods.duplicate()
	Journal.info("server", "hosting: port %d, world %s" % [node.config.port, node.store.dir], true)


## The settings `values` of a server about to be made here made whole; the name its host goes in under.
func _ready_to_host(values: Dictionary) -> String:
	var player := str(values.get("player", "[host]"))
	values.erase("player")
	# The day lasts on the server made here as its window says, else as in the host's
	# own game («Длина суток»).
	if game.settings != null and not values.has("day_minutes"):
		values["day_minutes"] = Clock.DAY_LENGTH / game.settings.time_speed() / 60.0
	if game.settings != null and not values.has("season_days"):
		values["season_days"] = game.settings.season_days()
	# The key first, if this device has none yet: the host goes in as the world's own character, known by it.
	PlayerKey.mine()
	return player


## Starts a server with the settings `values` (host_server's) apart from the game, as a process without a window that
## goes on when the game is closed (ApartServer.launch): the world this scene plays is saved and let go first. The game
## starts again once the server listens, joined to it, or once it did not start (`host_error`), and the menu opens on its
## window.
func host_apart(values: Dictionary) -> void:
	values = values.duplicate()
	_start_apart(values, _ready_to_host(values))


## Has a server of this game's version take over from the one apart, which runs another (ApartServer.same: the game was
## updated meanwhile) and lets it not in: its world and its settings stay.
func renew_apart() -> void:
	var values := _settings_of(ApartServer.one)
	# As in _ready_to_host: the start scripts may have started that one, on a device that has no key yet.
	PlayerKey.mine()
	await stop_apart()
	if game.is_inside_tree():
		_start_apart(values, _host_name())


## The settings of the server `node` made here, with the world it plays, for one that takes its place.
func _settings_of(node: Node) -> Dictionary:
	var values: Dictionary = node.config.shown()
	values.world = node.store.dir
	return values


func _start_apart(values: Dictionary, player: String) -> void:
	game.save.flush()
	game.save.let_go()
	var server: ApartServer = ApartServer.one
	# Asked again with one on its way (its window left and opened anew): that one is waited for. A second would find the
	# world taken, and its note would take the place of the first one's, which then runs with the game knowing nothing of it.
	if not server.starting:
		server.launch(values, own_keys(), other_keys())
	while server.starting:
		await game.get_tree().process_frame
		if not game.is_inside_tree():
			return
	show_host = true
	host_error = server.failed
	if server.up():
		_join_apart(player)
	game.restart(false)


## Starts the game again joined to the server apart from it, as its host, under the player's own name.
func join_apart() -> void:
	_join_apart(_host_name())
	# After the tap that asked it is over (join_server).
	game.restart.call_deferred()


func _host_name() -> String:
	return ServerList.player_name() if ServerList.player_name() != "" else "[host]"


## The world asked for is on a server of its own, whose door `knock` stands at: the game goes into it through the server.
## False when that one is gone by now, busy, or of another version of the game.
func join_through(knock) -> bool:
	var node: ApartServer = ApartServer.one
	if node == null or knock.line == null:
		return false
	node.adopt(knock)
	while node.state == ApartServer.ASKING or (node.state == ApartServer.UP and not node.up()):
		await game.get_tree().process_frame
		if not game.is_inside_tree():
			return true
	if not node.up() or not node.same():
		return false
	join_apart()
	return true


## Leaves the server made in the game running as the game is closed: a server apart from it, of the same settings, takes its
## world over, and the games of those on it come in again by themselves (Protocol.CLOSE_RENEW). True once that one listens;
## when it does not start (ApartServer.failed) the world is this device's own again.
func hand_over() -> bool:
	var node := hosted
	if node == null or _handing:
		return false
	_handing = true
	give_own_parts()
	var values := _settings_of(node)
	node.leave_to_another()
	await node.stopped
	node.queue_free()
	hosted = null
	join = {}
	var next: ApartServer = ApartServer.one
	next.launch(values, own_keys(), other_keys())
	while next.starting:
		await game.get_tree().process_frame
	_handing = false
	return next.up()


## The server apart from the game did not start (hand_over): the game starts again with no server, the menu on the window
## that makes one, which says why.
func show_apart_failed() -> void:
	show_host = true
	host_error = ApartServer.one.failed
	game.restart(false)


func _join_apart(player: String) -> void:
	var told: Dictionary = ApartServer.one.told
	join = {"url": ApartServer.one.url(), "name": player, "password": str(told.get("password", ""))}
	pending_mods = Array(told.get("mods", []))
	mods_tries = 0


## What the game knows of a server of its own apart from it (ApartServer): null on a phone, in a browser and in tests.
static func apart() -> Node:
	return ApartServer.one


## The server made here, in the game or apart from it, null for none: the one whose window the menu has (HostScreen).
static func made_here() -> Node:
	if hosted != null:
		return hosted
	return ApartServer.one if ApartServer.one != null and ApartServer.one.up() else null


## The server made here when this game is on it, its player its host; null on a server of another's and in a world of this
## device alone.
func mine() -> Node:
	if hosted != null:
		return hosted
	return ApartServer.one if _on_apart() else null


## Whether this game is on the server of its own that runs apart from it.
func _on_apart() -> bool:
	return hosted == null and made_here() != null and join_url != "" and join_url == ApartServer.one.url()


## Whether the tunnel of the server this game hosts has given an address the player was not told of yet: "first", "another"
## when friends had one before, "" for no news. Kept over the scenes, for the server outlives them.
func tunnel_news() -> String:
	var node := mine()
	var n: int = node.tunnel.links if node != null and node.tunnel != null else 0
	var before := _links_told
	_links_told = n
	if n <= before:
		return ""
	return "first" if n == 1 else "another"


## Stops the server made here: it saves the world and closes the connections, then the
## game, if it was on it, starts again in a world of this device.
func stop_server() -> void:
	if hosted != null:
		if not hosted.stopped.is_connected(_on_server_stopped):
			hosted.stopped.connect(_on_server_stopped)
		hosted.command("stop")
	elif made_here() != null:
		made_here().stop()


## Stops the server of its own, if one is up, and waits till it is gone (ApartServer.GONE_WITHIN at most): what it plays is
## about to be wiped.
func stop_apart() -> void:
	var node: ApartServer = ApartServer.one
	if node == null or not node.up():
		return
	node.stop()
	var since := Time.get_ticks_msec()
	while node.up() and Time.get_ticks_msec() - since < ApartServer.GONE_WITHIN * 1000.0 and game.is_inside_tree():
		await game.get_tree().process_frame


func _on_server_stopped() -> void:
	if hosted != null:
		hosted.queue_free()
	hosted = null
	join = {}
	game.restart(false)


## The server apart from the game, which was on it (open), is gone and its world let go: at the word of its host, else the
## connection tells (_on_socket_closed).
func _on_apart_stopped() -> void:
	if ApartServer.one.stopping:
		join = {}
		game.restart(false)


## The server made here, which the game is on, is stopping: its connections closing are not a failure.
func server_stopping() -> bool:
	if hosted != null:
		return hosted.server != null and hosted.server.stopping
	return _joined_apart and ApartServer.one.stopping


## The bundles the world of a server plays with: those of the server made here (which a
## world it went over to may have changed; one Mods for both), else the ones a server far
## away named (`pending_mods`), else the settings' until its welcome says.
func world_mods() -> Array:
	var mods: Array = game.settings.world_mods()
	if hosted != null:
		mods = hosted.mods.duplicate()
	elif not pending_mods.is_empty():
		mods = pending_mods
	pending_mods = []
	return mods


## Loads the bundles of the world (`game.world_mods`) from the mods' files it plays with:
## on a server whose files were taken (`server_mods`), those; else the game's own. What
## was read of the other files before (phrases, models, icons, the figure's pictures, the
## sounds) is read anew.
func use_mods() -> void:
	var was := Content.served_digest
	if join_url != "" and hosted == null and server_mods.get("url", "") == join_url:
		Content.serve(server_mods.table, server_mods.digest)
	else:
		server_mods = {}
		Content.serve({})
	Mods.activate(game.world_mods)
	if Content.served_digest != was:
		game.mod_reload.forget_files()
		game.sound.read_records()


## Opens the socket to the server and says hello; the welcome comes while the scene
## is built (see wait_welcome).
func open() -> void:
	socket = Socket.new()
	socket.closed.connect(_on_socket_closed)
	_joined_apart = _on_apart()
	if _joined_apart:
		ApartServer.one.stopped.connect(_on_apart_stopped)
	if socket.open(join_url) != OK:
		join_error = "[invalid_server_address]"
		return
	game.net = socket.net
	game.mod_reload.watch_server(game.net)
	_say_hello()


## Says hello with this device's key, once it is there: a browser makes the first one in the
## background (PlayerKey), wait_welcome asks again meanwhile.
func _say_hello() -> void:
	# A bot comes in new each time, a character of its own: bots started side by side share this device's key.
	var key: CryptoKey = Seal.make_key() if game.bot != null else PlayerKey.mine()
	if key == null:
		return
	if _joined_apart and game.bot == null and not ApartServer.one.knows(own_keys(), other_keys()):
		# Asked again meanwhile too.
		return
	_said = true
	var character := {}
	if game.bot == null:
		character = PlayerCode.who()
		# Not the server made here: its world is this device's.
		character.asks = character.asks and mine() == null and new_allowed != _here_anew()
	# The hello names the mods' files the game plays with, set by now (use_mods); a
	# server made here is told its own.
	var mods := ""
	if hosted != null and hosted.server != null:
		hosted.server.content.ready()
		mods = hosted.server.content.digest
	# The looks picked (the «Персонаж» tab) are taken only by a new character: one met
	# again keeps the looks saved with the world.
	# A bot looks its own way at random.
	var looks := ServerList.player_looks() if game.bot == null else Looks.random(RandomNumberGenerator.new())
	var old: Array[String] = []
	if game.bot == null:
		old = _old_keys()
	var who := Seal.name_of(Seal.public_of(key))
	socket.hello(key, sent_name(player_name, who, mine() != null), join_password, mods, looks, old, character).then(_on_welcome)


## Who the player of this device is to a server, as it says so (Account.key): by the code of their character ("" while
## the device has neither a code nor a key to work one out of) and by the codes given up for it (PlayerCode.names); the
## device's own character by the device's key, as before protocol 32, and by the keys servers gave before protocol 16 too.
func own_keys() -> Array[String]:
	var out := PlayerCode.names()
	if out.is_empty():
		out.append("")
	var pair := PlayerKey.known()
	if pair != null and not PlayerCode.entered():
		out.append(Seal.KEPT + Seal.name_of(Seal.public_of(pair)))
	for old in _old_keys():
		out.append(Seal.KEPT + old.sha256_text())
	return out


## Whether the player is on a server now, one made here too: it has them as who they came in as, so nobody else may play on.
func on_server() -> bool:
	return hosted != null or join_url != "" and welcomed() and join_error == ""


## The looks of the character who plays were changed in a window of the game: a world of one's own behind it has them at once.
func looks_changed() -> void:
	if hosted == null and join_url == "" and game.host != null:
		game.host.take_looks()


## The player is in a world: a character whose looks this device does not know (one brought by its code alone) has them here.
func know_looks() -> void:
	var looks: Dictionary = game.character.looks
	if game.bot == null and not looks.is_empty() and ServerList.player_looks().is_empty():
		ServerList.set_player_looks(looks)


## Who the other characters of this device are to a server (PlayerCode.others): the world's own one of them is theirs, not the
## player's.
func other_keys() -> Array:
	return PlayerCode.others()


## What `new_allowed` is for this server and the player's character of now.
func _here_anew() -> String:
	return "%s %s" % [join_url, own_keys()[0]]


## The keys servers gave before protocol 16 (ServerList.old_keys): the device's own character's, none of one whose code was
## entered here.
func _old_keys() -> Array[String]:
	var none: Array[String] = []
	return none if PlayerCode.entered() else ServerList.old_keys(join_url)


## The saves of the server made here (ServerStore) when this player is the one whose world it is there (OwnPlayer), null
## else.
func own_saves():
	var saves = hosted.saves if hosted != null else null
	return saves if saves != null and own_keys().any(saves.is_own) else null


## The record of the character this player goes in as when the server knows it for the world's own, {} else: what the game
## alone keeps of it comes from there.
func own_record() -> Dictionary:
	var saves = own_saves()
	if saves != null:
		return saves.own.record
	return WorldStore.new(mine().store.dir).read_player(OwnPlayer.FILE) if _own_apart() else {}


## Whether the game is on the server apart from it, which knows this player for the one whose world it is.
func _own_apart() -> bool:
	var whose := str(ApartServer.one.told.get("own", "")) if _on_apart() else ""
	return whose != "" and whose in own_keys()


## The game leaves the server made here: what it alone keeps of the character of the one whose world it is goes to it as
## it is now.
func give_own_parts() -> void:
	var saves = own_saves()
	if saves != null:
		saves.take_own_parts()
	elif ApartServer.one != null:
		ApartServer.one.tell_own()
		ApartServer.one.own_parts = Callable()
		ApartServer.one.joined = false


## The name the hello carries for `name`: a player's own as it is; one the game gave
## (a key, `[host]` or `[player_n2]`, when none was set) in words, since the server lets no
## key in as a name. The host's stays «Хозяин»; a player's gets a number of four figures
## (from `who` they are to servers, Seal.name_of: the same each time) so two without a name are not one.
static func sent_name(name: String, who: String, host: bool) -> String:
	if not Lang.is_key(name):
		return name
	var words := Lang.t(name)
	if Lang.is_key(words) or words.strip_edges() == "":
		words = "Player"
	if host:
		return words
	var n: int = absi(who.hash()) % 9000 + 1000
	return "%s %d" % [words, n]


func _on_welcome(v: Variant) -> void:
	if not v is Dictionary or v.get("ok") != true:
		var why: String = v.get("why", "") if v is Dictionary else ""
		if why == Protocol.WHY_MODS and _take_mods(v):
			return
		if why == Protocol.WHY_VERSION:
			join_error = version_note(v)
			return
		if why == Protocol.WHY_NEW:
			new_allowed = _here_anew()
		join_error = {Protocol.WHY_PASSWORD: "[wrong_password]", Protocol.WHY_FULL: "[server_is_full]",
			Protocol.WHY_NAME: "[a_name_is_required]", Protocol.WHY_BANNED: "[the_server_host_has_banned]",
			Protocol.WHY_LIST: "[this_server_lets_in_only]",
			Protocol.WHY_TAKEN: "[this_name_is_already_taken]", Protocol.WHY_CHANGED: "[code_was_changed]",
			Protocol.WHY_NEW: "[character_is_new_here]",
			Protocol.WHY_WAIT: "[too_many_attempts_wait_a]"}.get(why, "[the_server_did_not_let]")
		return
	if not v.get("seed") is int or not v.get("settings") is Dictionary or not v.get("mods") is Array \
			or not v.get("materials") is Array or not v.get("at") is Vector3:
		join_error = "[the_server_answered_in_an]"
		return
	welcome = v
	returned = Time.get_ticks_msec() < rejoin_until
	rejoin_until = 0
	socket.watch()
	mods_tries = 0
	if game.bot == null:
		ServerList.remember(join_url, str(v.get("title", "")))
		ServerList.set_met(join_url, own_keys()[0].trim_prefix(Seal.KEPT))
		ServerList.set_last({"url": join_url, "title": str(v.get("title", ""))})
	game.hidden.join()
	# The player who made the server here is its host: commands in the chat are theirs.
	if hosted != null and hosted.server != null:
		hosted.server.make_host(my_id())
	elif _on_apart():
		ApartServer.one.joined = true
		ApartServer.one.make_host(my_id())
	var saves = own_saves()
	if saves != null:
		saves.own_parts = game.save.own_parts
	elif _own_apart():
		ApartServer.one.own_parts = game.save.own_parts


## Keeps what the character has on this server by now, for «Присоединиться» (ServerList.life).
func keep_life() -> void:
	if welcome.is_empty() or game.bot != null or game.character == null or game.character.born < 0.0:
		return
	var skills = game.character.skills
	ServerList.set_life(join_url, str(welcome.get("title", "")), own_keys()[0].trim_prefix(Seal.KEPT),
		maxi(int(game.clock.now() - game.character.born), 0) + 1, skills.total())


## The server's message of the day is `text` (Protocol.MOTD): made safe here too, the server is someone else's.
## The first one comes with the welcome; one the host changed while the player is here is said in the chat.
func take_motd(text: String) -> void:
	var was := motd
	motd = Motd.clean(text)
	if _motd_told and motd != was and motd != "" and game.hud != null:
		game.hud.hear(0, "[server_name]", Motd.one_line(motd))
	_motd_told = true


## The server's rules of play are `d` (Protocol.RULES, plain values): the game's own. The first come with the welcome;
## another loss at a death (Rules.death_loss) set while the player is here is told by `loss_changed`.
func take_rules(d: Dictionary) -> void:
	var was: String = game.rules.death_loss
	game.rules.from_dict(d)
	game.settings.take_shared()
	if _rules_told and game.rules.death_loss != was:
		loss_changed.emit(game.rules.death_loss)
	_rules_told = true


## The name of the server joined, as its welcome told it ("" none).
func server_title() -> String:
	return Protocol.clean_text(str(welcome.get("title", "")), ServerFacts.TITLE_MOST)


## Which of the two is older, by what a server of another version said of itself (the refusal `v`, or HostDoor's answer):
## -1 the server, 1 this game, 0 not known. Told by when each build was merged, else by the protocols; a server of before
## the refusal told its version (decision 227) is the older.
static func version_age(v: Dictionary) -> int:
	if not v.get("build") is String:
		return -1
	var merged: String = v.get("merged") if v.get("merged") is String else ""
	var protocol: int = v.get("protocol") if v.get("protocol") is int else Protocol.VERSION
	if merged != "" and Protocol.build_merged() != "" and merged != Protocol.build_merged():
		return -1 if merged < Protocol.build_merged() else 1
	if protocol != Protocol.VERSION:
		return -1 if protocol < Protocol.VERSION else 1
	return 0


## Why a server of another version did not let this game in (the refusal `v`), and who of the two is to update.
static func version_note(v: Dictionary) -> String:
	var mine := Protocol.build_version()
	var build: Variant = v.get("build")
	if not build is String:
		return "[the_server_s_game_is_older]"
	var older := version_age(v)
	var theirs := Protocol.clean_text(build, 32)
	if older < 0:
		return Lang.line("[the_server_s_game_is_older_s]", [theirs, mine])
	if older > 0:
		return Lang.line("[your_game_is_older_s_s]", [mine, theirs])
	return Lang.line("[another_game_version_s_s]", [mine, theirs])


## The server plays with other mods' files than this game (the refusal `v`,
## Protocol.WHY_MODS): with its own files for the server's bundles when those are the
## same, else with the server's, taken over this connection (ModFetch; wait_welcome shows
## how it goes); then the scene starts again with them and says hello anew. False when
## the refusal is not one to act on (join_error says why).
func _take_mods(v: Dictionary) -> bool:
	var list: Variant = v.get("mods")
	var digest: Variant = v.get("content")
	mods_tries += 1
	if not list is Array or list.size() > 4096 or not ModFiles.valid_hash(digest) or hosted != null:
		join_error = "[the_server_answered_in_an]"
		return true
	for b: Variant in list:
		if not b is String or b.length() > 128:
			join_error = "[the_server_answered_in_an]"
			return true
	if mods_tries > MODS_TRIES:
		join_error = "[the_servers_mod_data_keeps]"
		return true
	Journal.info("mods", "the server plays with other mod files (%s, %d KB)" % [digest, int(v.get("size", 0)) >> 10])
	pending_mods = Array(list)
	server_mods = {}
	Content.serve({})
	if Content.own_digest(pending_mods) == digest:
		# The same files, other bundles: this game's own will do.
		game.restart.call_deferred()
		return true
	mod_fetch = ModFetch.new()
	mod_fetch.no_ask = game.bot != null
	mod_fetch.finished.connect(_on_mods_taken)
	mod_fetch.begin(game.net, digest, pending_mods)
	return true


func _on_mods_taken(ok: bool) -> void:
	if not game.is_inside_tree():
		return
	if not ok:
		join_error = mod_fetch.error
		pending_mods = []
		return
	Journal.info("mods", "the server's mod files: %d taken (%d KB), %d in all" % [mod_fetch.files, mod_fetch.got >> 10, mod_fetch.table.size()])
	server_mods = {"url": join_url, "digest": mod_fetch.digest, "table": mod_fetch.table}
	game.restart.call_deferred()


func _on_socket_closed(code: int, reason: String) -> void:
	if not game.is_inside_tree():
		return
	# Now, not when this scene goes: the player may be in again from another window by then.
	game.map_keeper.close()
	if _handing:
		# The game is being closed, the server stays (hand_over).
		return
	if code == Protocol.CLOSE_RENEW and not welcome.is_empty():
		# The server goes over to another world: in again once it is up.
		Journal.info("net", "the server goes over to another world: joining again")
		rejoin_until = Time.get_ticks_msec() + int(REJOIN_WAIT * 1000.0)
		rejoin_text = Protocol.STARTS_AGAIN if reason == Protocol.STARTS_AGAIN else "[the_server_is_moving_to_n2]"
		if game.hud != null:
			game.hud.set_loading(rejoin_text)
		game.restart.call_deferred()
		return
	if server_stopping():
		return
	if not welcome.is_empty() and hosted == null and lost(code):
		# The connection dropped while playing (a phone between networks, a page hidden
		# too long, a link too slow): in again, while the character waits for its player
		# (2026-11-27 audit NET-14).
		Journal.info("net", "the connection to the server was lost (%d): joining again" % code)
		rejoin_until = Time.get_ticks_msec() + int(REJOIN_LOST * 1000.0)
		rejoin_text = "[connection_lost_reconnecting]"
		if game.hud != null:
			game.hud.set_loading("[connection_lost_reconnecting]")
		game.restart.call_deferred()
		return
	if mod_fetch != null and mod_fetch.state in ["list", "ask", "files"]:
		mod_fetch.stop()
	if join_error == "" and welcome.is_empty():
		# A browser says nothing of a server that is not there but a code without words.
		join_error = "[the_server_does_not_respond]" if code < 0 or reason == "" else Lang.line("[the_server_closed_the_door]", [reason])
	elif join_error == "":
		join_error = "[connection_to_the_server_lost]" if code < 0 else (Lang.line("[server_n3]", [reason]) if reason != "" else "[the_server_closed_the_connection]")
		if game.hud != null:
			game.hud.set_loading(join_error)
		if game.menu != null:
			game.menu.join_failed(join_error)


## Seconds since the server was last heard over the net (Socket.quiet); 0 without one.
func quiet() -> float:
	return socket.quiet() if socket != null else 0.0


## Whether a socket closed with `code` was lost rather than closed on purpose: no code
## (gone, or given up by Socket), a browser's "abnormal closure", or the server's
## closes for silence, slowness and a message that was not the game's.
static func lost(code: int) -> bool:
	return code < 0 or code == 1006 or code in [Protocol.CLOSE_SILENT, Protocol.CLOSE_SLOW, Protocol.CLOSE_SEAL]


## Waits for the server's welcome under the loading screen, taking the server's mods'
## files meanwhile when it plays with others (the scene starts again with them). True
## once the welcome is in hand; false when the scene is going (cancelled, or started
## again for the mods or for a server making its other world) or joining failed, which
## the loading screen and «Присоединиться» are told.
func wait_welcome() -> bool:
	var since := Time.get_ticks_msec()
	while welcome.is_empty() and join_error == "":
		if not _said:
			_say_hello()
		if mod_fetch != null:
			mod_fetch.update()
			_show_mods_taken()
			if mod_fetch.state == "ask":
				# A lot to take: the player is told how much and joins again to agree.
				if mods_allowed == mod_fetch.digest:
					mod_fetch.allow()
				else:
					mods_allowed = mod_fetch.digest
					join_error = Lang.line("[the_server_asks_to_download]", [_mb(mod_fetch.want)])
		elif Time.get_ticks_msec() - since > JOIN_WAIT * 1000.0:
			join_error = "[the_server_does_not_respond]"
			break
		await game.get_tree().process_frame
		# The loading was cancelled: the scene is out of the tree, going.
		if not game.is_inside_tree():
			return false
	if join_error != "" and Time.get_ticks_msec() < rejoin_until:
		# The server is making its other world, or the connection was lost: tried again
		# a little later.
		game.hud.set_loading(rejoin_text)
		await game.get_tree().create_timer(REJOIN_EVERY).timeout
		if game.is_inside_tree():
			game.restart()
		return false
	if join_error != "":
		game.hud.set_loading(join_error)
		Journal.warn("net", "join %s failed: %s" % [join_url, join_error], true)
		if game.menu != null:
			game.menu.join_failed(join_error)
		return false
	return true


## The loading screen while the server's mods' files are taken: how much of them came.
func _show_mods_taken() -> void:
	if game.hud == null or mod_fetch == null:
		return
	var text := ""
	if mod_fetch.state == "files":
		text = Lang.line("[mod_data_s_of_s_mb]", [_mb(mod_fetch.got), _mb(mod_fetch.want)])
	elif mod_fetch.state == "list":
		text = "[mod_data]"
	if text != "" and text != game.loading_stage:
		# The menu's loading card names the stage; the plain line shows without a menu.
		game.loading_stage = text
		game.hud.set_loading(text)


## `bytes` as megabytes with one digit after the point.
static func _mb(bytes: int) -> String:
	return "%.1f" % (bytes / 1048576.0)


# --- What the other modules ask of the server's welcome and the server made here (UI-4) ---

## This player's number in the world: as the server's welcome says, in a world of this device the one its own character
## goes by (OwnPlayer); `none` before either.
func my_id(none := -1) -> int:
	if game.host != null:
		return game.host.player_id()
	return int(welcome.get("id", none))


## Whether a server welcomed this game (a server's world, not one of this device).
func welcomed() -> bool:
	return not welcome.is_empty()


## Whether the welcome says `key` (the server's "playtest", "host").
func welcome_says(key: String) -> bool:
	return welcome.get(key) == true


## What the server tells this player to keep their map of its world under (WorldStore.map_name), "" for nothing of
## the kind.
func map_name() -> String:
	var name: Variant = welcome.get("map")
	return name if WorldStore.is_number(name) else ""


## Sends what was asked of the server so far now, not with the next frame's poll (a hidden
## page may draw no more frames: PresenceWatch).
func flush() -> void:
	if socket != null:
		socket.poll()


## Leaves the server: the socket is closed by this side.
func leave() -> void:
	if socket != null:
		socket.leave()


## Leaves the server it was let into, as it cannot be played on: `why` stands on the loading screen and in the window
## for joining.
func give_up(why: String) -> void:
	if join_error != "":
		return
	join_error = why
	Journal.warn("net", "left %s: %s" % [join_url, why], true)
	leave()
	if game.hud != null:
		game.hud.set_loading(why)
	if game.menu != null:
		game.menu.join_failed(why)


## The server said whether this player may cheat there (Protocol.CHEATS_MAY): the switches of
## «Тестирование» go to it or out of effect (Settings.cheats_told).
func take_cheats(may: bool, who_may: String, pace: float) -> void:
	var could := may_cheat
	may_cheat = may
	cheats = who_may
	day_speed = maxf(pace, 0.0001)
	game.settings.cheats_told(could)


## Runs the command `line` on the server made here, told in its log with what it answers.
func host_command(line: String) -> void:
	var node := made_here()
	if node == null:
		return
	node.say("> " + line)
	for out: String in node.command(line).split("\n", false):
		node.say(out)


## Whom the server made here lets cheat (Config.cheats; the command «cheats» changes it), else
## what the server joined told.
func host_cheats() -> String:
	var node := made_here()
	return node.config.cheats if node != null and node.config != null else cheats


## The players the server made here lets cheat or may, while its setting is "listed", but its
## hosts (they may as it is): [name, what the commands «cheats add» and «cheats remove» call
## them, let, here] each, those here first, then the ones let who are away.
func cheat_players() -> Array:
	var out := []
	var node := made_here()
	if node == null or node.server == null:
		return out
	var net = node.server
	var here := {}
	for a in net.players():
		here[a.key] = true
		if not a.bot and not net.is_host(a.key):
			out.append([a.name, str(a.id), net.access.cheaters.has(a.key), true])
	for h: String in net.access.cheaters:
		if not here.has(h):
			var name := str(net.access.cheaters[h])
			out.append([name, name, true, false])
	return out


## «Настройки» of the server made here, changed while it runs (ServerMain.apply_settings).
func apply_host_settings(values: Dictionary) -> void:
	var node := made_here()
	if node != null and node.has_method("apply_settings"):
		if values.has("password") and mine() != null:
			# The host comes in again by the new one.
			join_password = str(values.password)
			if not join.is_empty():
				join.password = join_password
		node.apply_settings(values)


## The rules (Rules.to_dict) the server made here plays by now: those of its settings but for what «Тестирование» has
## switched meanwhile. {} while they are not known.
func host_rules() -> Dictionary:
	var node := made_here()
	if node == null:
		return {}
	if node == apart():
		return node.told.get("rules", {})
	return node.session.rules.to_dict() if node.session != null else {}


## The server made here reads the mods again with this game (Server.mods_reread).
func reread_host_mods() -> void:
	if hosted != null and hosted.server != null:
		hosted.server.mods_reread()
