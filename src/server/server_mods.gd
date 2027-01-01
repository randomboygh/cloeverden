extends "res://src/server/server_accounts.gd"
## The server over the network, part 4 (see server.gd): the mods the world plays with: reloading
## them, a mod put by its author, the files sent to games that lack them.


## Reads the mods' data under content/ again (the command `reload`, a hot reload): the
## rules play with it at once (Session.reread); the materials of the cells stay those the
## world was made with (Mods.cells_kept). The players are told; their own games read
## their own files (a game on the same computer by itself, ModReload). The words to print.
func reload_mods() -> String:
	return _reloaded(Mods.rescan(true), content.read())

## Puts the files `over` ({path inside content/: a file}) over the mods' own, or with {}
## takes them away, and reads the mods' data again with them: the test mod of a server
## for checking (TestCommands). Only for a server that is its own process: one made in a
## game reads what the game reads. The answer, as of reload_mods.
func mods_over(over: Dictionary) -> String:
	ContentHost.over = over.duplicate()
	var changed := content.read()
	Content.serve(content.table() if not over.is_empty() else {})
	return _reloaded(Mods.rescan(true), changed)

## The mods' data was read again with `problems`: the rules play with it, the players
## are told, and their games too when the files `changed`; the answer for the console.
func _reloaded(problems: Array, changed: bool) -> String:
	_mods_told(changed)
	for key in accounts:
		accounts[key].link.hear(0, "", "[the_server_reloaded_the_mod]")
	var out: Array[String] = ["mod data read again" if problems.is_empty() else "mod data read again, problems: %d" % problems.size()]
	for p in problems.slice(0, 10):
		out.append("  " + p)
	if Mods.cells_kept:
		out.append("the cells' materials changed: this world keeps the old ones, a new world takes the new")
	return "\n".join(out)

## The mods' data was read again (reload_mods; a server made in the game: by the game's
## own hot reload, ModReload): the rules play with it, and when the files are not the ones
## they were the players' games are told, to take what changed (Protocol.MODS). A server
## made in the game shares the bundles loaded with it: those the game's content editor
## joined (ContentEditor.join, one's own mod) join the world's too.
func mods_reread() -> void:
	var added: Array = Content.BUNDLES.filter(func(b: String) -> bool: return not b in world_info.get("mods", []))
	if not added.is_empty() and world_info.get("mods") is Array:
		_join_bundles(added)
	_mods_told(content.read(world_info.get("mods", [])))

## Player `key`'s own mod `mod` came whole as zip `bytes` (Protocol.MOD_PUT, a host's
## content editor; Requests.may_author, the owner's or an author's): it takes the place of what the server had of it
## in its own mods' folder (OwnMods.root, ModZip.unpack_mod: only an own mod, never one of
## the game's or another's that is not own), its bundles join the world's (kept in its
## save), and the mods' data is read again and sent to every player (reload_mods). What
## was made of it: {"files", "skipped", "error": a key or ""}.
func put_mod(mod: String, bytes: PackedByteArray, key: String) -> Dictionary:
	var a: Account = accounts.get(key)
	var out := {"files": 0, "skipped": 0, "error": ""}
	if not may_author(key):
		out.error = "[editor_server_authors_only]"
		return out
	var known := mod in Mods.available() or DirAccess.dir_exists_absolute(Content.ROOT.path_join(mod)) \
		or DirAccess.dir_exists_absolute(OwnMods.root().path_join(mod))
	if not OwnMods.valid_id(mod) or known and not OwnMods.own(mod):
		flag(a, "author", "mod `%s` is not an own mod here" % mod.left(32), 1)
		out.error = "[editor_server_not_own]"
		return out
	var got := ModZip.unpack_mod(bytes, mod, OwnMods.root())
	out.files = got.files
	out.skipped = got.skipped
	out.error = got.error
	_say("%s put mod %s: %d files, %d left out%s" % [a.name if a != null else key.left(8), mod, got.files, got.skipped,
		"" if got.error == "" else ", " + str(got.error)])
	if got.error != "":
		return out
	Content.refresh()
	_join_bundles(Mods.bundles(mod))
	Mods.choose(world_info.mods)
	_reloaded(Mods.rescan(true), content.read(world_info.mods))
	return out

## `bundles` join the world's set (its save keeps them: the one Array of the server, its
## save and ServerMain), in the order their needs ask (Mods.resolve).
func _join_bundles(bundles: Array) -> void:
	var mods: Array = world_info.mods
	var order: Array = Mods.resolve(mods + bundles.filter(func(b: String) -> bool: return not b in mods), mods).order
	mods.clear()
	mods.append_array(order)

## Tells the host of the mods' files left out of what the players are given.
func _say_skipped() -> void:
	if not ModFiles.skipped.is_empty():
		_say("mods: %d files are not given to the players (a name with other than plain letters, or over %d MB): %s" % [
			ModFiles.skipped.size(), ModFiles.FILE_MAX >> 20, ", ".join(ModFiles.skipped.slice(0, 5))])
		ModFiles.skipped.clear()

func _mods_told(changed: bool) -> void:
	_say_skipped()
	if session != null:
		session.reread()
	if changed:
		for key in accounts:
			accounts[key].link.mods_changed(content.digest, content.size, content.bundles)

## Whether `msg` asks for the mods' files (Protocol.MOD_LIST, MOD_FILES), which is then
## done for `peer`: the list goes at once, the files by pieces (poll). One that asks for
## what is no list of hashes, or far more than the files there are, is not answered.
func _mods_asked(peer: Peer, msg: Array) -> bool:
	if msg.size() != 2 or not msg[0] is String or not msg[0] in [Protocol.MOD_LIST, Protocol.MOD_FILES]:
		return false
	if peer.feed == null:
		peer.feed = ContentHost.Feed.new()
	if msg[0] == Protocol.MOD_LIST:
		var list := content.list_msg(peer.feed)
		if not list.is_empty():
			_put(peer, list)
	elif not msg[1] is Array or msg[1].size() != 1 or not content.ask(peer.feed, msg[1][0]):
		flag(peer.account, "malformed", "mod files asked for the wrong way", 1)
	else:
		# Only a piece asked for keeps the place (FETCH_IDLE), not the list asked again
		# (2026-12-03 audit NET-104).
		peer.fetched_at = _now()
	return true
