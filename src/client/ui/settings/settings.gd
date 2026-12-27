extends "res://src/client/ui/settings/settings_playtest.gd"
## Game settings: what the player can change and keep between runs (time speed,
## graphics, interface, the world made at the start) and the playtest switches that
## are not saved (season, weather, time of day, fast forward, player speed, free building). Every value lives here;
## `apply` pushes them into the modules, so the menu, the hotkeys and the tools all go
## through the same place.
## Saved as user://settings.cfg (IndexedDB in the browser). `game` is the Main node.
## It is a chain of parts: settings_base.gd (the tables and fields) <- settings_store.gd
## (load, save) <- settings_apply.gd (apply) <- settings_fullscreen.gd <-
## settings_playtest.gd (the playtest switches) <- settings.gd (the developer's actions of
## «Тестирование»: tools, the test server, the test world, wiping); each part calls only
## itself and the parts before it, and callers preload this one.

## By path: the main menu's own scene has the settings, not what is of servers.
const PLAYER_CODE := "res://src/client/net/player_code.gd"
const SERVER_LIST := "res://src/client/net/server_list.gd"


## Reads the data of the world's mods again and puts it into the game (ModReload).
func reload_mods() -> void:
	game.mod_reload.reload()


## Takes back the land every player painted in this world, each post keeping only its
## own square (Protocol.CLEAR_LAND, Territory.clear_painted; the test page's «Очистка
## территории»): in a world of this device, or on a server whose switches the player may
## use (may_cheat), as the other playtest actions.
func clear_land() -> void:
	if game.net == null or not may_cheat():
		game.character.say("[cheats_you_may_not]")
		return
	game.net.request(Protocol.CLEAR_LAND, []).then(func(n: Variant) -> void:
		if n is int:
			game.hud.toast(Lang.line("[marking_removed_plots]", [n]) if n > 0 else "[no_marking]"))


## Puts the playtest kit into the bag (Protocol.KIT, Cheats.give_kit: the best tool of
## each class, a light, the biggest bag, put on when the back is bare), where the playtest
## switches may be used (may_cheat).
func give_tools() -> void:
	if game.net == null or not may_cheat():
		game.character.say("[cheats_you_may_not]")
		return
	game.net.request(Protocol.KIT, [])


## Puts every collectible card in each of its grades into the album (Protocol.ALBUM_KIT), where the playtest switches may
## be used (may_cheat).
func give_cards() -> void:
	if game.net == null or not may_cheat():
		game.character.say("[cheats_you_may_not]")
		return
	game.net.request(Protocol.ALBUM_KIT, [])


## Opens the page of the playtest server on GitHub (Playtest.open_page): «Run workflow»
## there starts the test world with bots for two hours.
func start_test_server() -> void:
	Playtest.open_page()
	_note("[press_run_workflow_then_join]")


## Joins the playtest server running now (Playtest.find) under the name last used.
func join_test_server() -> void:
	_note("[looking_for_the_test_server]")
	Playtest.find(game, func(url: String, why: String) -> void:
		if url == "":
			_note(why)
			return
		var name: String = load(SERVER_LIST).player_name()
		game.link.join_server(url, name if name != "" else "[player_n2]", ""))


## A world of this device can be made a server here (LocalHost.host): on a computer,
## not in the browser.
func can_host() -> bool:
	return not OS.has_feature("web") and OS.get_name() in ["Linux", "Windows", "macOS", "FreeBSD"]


## Makes the world played a server on this computer with a bot on it (Config.bots,
## TestCommands): saved first, then hosted as «Создать сервер» would with the server's
## last settings (user://server.cfg), and joined as its owner.
func host_with_bot() -> void:
	if not can_host() or game.link.join_url != "" or game.save.store == null:
		return
	game.save.flush()
	var name: String = load(SERVER_LIST).player_name()
	game.link.host_server({"world": game.save.world_dir(), "seed_value": int(game.world_seed),
		"settings": game.world_options, "bots": 1,
		"player": name if name != "" else "[host]"})


## The worlds of this device a server made here may go over to (TestCommands
## «world»), the latest first, the one it plays left out.
func server_worlds() -> Array:
	return WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.seed != game.world_seed).slice(0, 8)


## Whether the server joined plays with its test mod («/test mod», TestMod): the mod's
## own file is among the server's files the game plays with; what was just asked for is
## shown until the server's reload comes (TEST_MOD_WAIT seconds at most).
func test_mod() -> bool:
	var real: bool = Content.served.has(ModFiles.TEST_MARK)
	if _test_mod_asked >= 0 and (real == (_test_mod_asked == 1) or Time.get_ticks_msec() - _test_mod_asked_at > TEST_MOD_WAIT * 1000.0):
		_test_mod_asked = -1
	return _test_mod_asked == 1 if _test_mod_asked >= 0 else real


func set_test_mod(on: bool) -> void:
	if on == test_mod():
		return
	_test_mod_asked = int(on)
	_test_mod_asked_at = Time.get_ticks_msec()
	test_server("mod on" if on else "mod off")


## Asks the server joined for `what` («/test `what`», TestCommands.command): its answer
## comes back in the chat.
func test_server(what: String) -> void:
	if game.link.join_url == "" or game.net == null:
		return
	game.net.request(Protocol.CHAT, ["/test " + what])
	_note("[sent_to_the_test_server]")


func in_test_world() -> bool:
	return game.world_seed == WorldStore.TEST_SEED


## Forgets the save of the test world with the world settings `options` (of them only
## the slopes count), so it is laid out anew from TestGround, or of the demo world
## (`seed_value` WorldStore.DEMO_SEED), built anew from its plan; when it is the world being
## played, goes into it again at once without saving it first. False when another window of the
## game or a server plays it: it stays.
func reset_test_world(options := {}, seed_value := WorldStore.TEST_SEED) -> bool:
	var dir := WorldStore.world_dir(seed_value, options)
	if game.save.taken(dir):
		return false
	var same := int(options.get("slopes", 0)) == int(game.world_options.get("slopes", 0))
	if game.world_seed == seed_value and same and game.save.store != null:
		game.save.active = false
		game.save.erase_world()
		WorldStore.write_current(seed_value, game.world_options)
		game.restart()
	else:
		WorldStore.new(dir).erase()
	return true


## Forgets everything the game keeps on this device (the worlds with their maps and
## markers, the settings, who the player is to servers) and starts again as on the first start, from the main menu,
## without saving the world being played first: the saves under way end before their folders go, and none comes after.
## A server of one's own that runs apart from the game is stopped for it.
func wipe_all() -> void:
	game.save.settle()
	game.save.active = false
	game.map_keeper.stop()
	await game.link.stop_apart()
	wipe_data()
	load(PLAYER_CODE).forget()
	game.restart(false)


## Removes what lies under `root` (user:// itself unless a test gives another), but the
## engine's own logs and caches on the desktop. On the web user:// lives in IndexedDB
## and is written back when a file is closed, so a file is written and closed after
## the removals to carry them there.
static func wipe_data(root := "user://") -> void:
	for f in DirAccess.get_files_at(root):
		DirAccess.remove_absolute(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		# The game's journal (Journal) stays with the engine's logs: the run goes on writing it.
		if not d in ["logs", "journal", "vulkan"] and not d.contains("cache"):
			WorldStore.erase_dir(root.path_join(d))
	var mark := root.path_join(".wiped")
	var f := FileAccess.open(mark, FileAccess.WRITE)
	if f != null:
		f.close()
		DirAccess.remove_absolute(mark)
