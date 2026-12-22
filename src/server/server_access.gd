extends "res://src/server/server_base.gd"
## The server over the network, part 2 (see server.gd): who may come in and who may command
## (access, the keys kept as hashes, the roles), and the security log (flag).


## Loads who may come in from the world's save (the server's scene, at start).
func load_access() -> void:
	if store == null:
		return
	if take_access(store.read_access()):
		_save_access()

## Takes who may come in from `d` (the save's access.json); true when it kept keys as they
## are (a save from before they were hashed), now hashed.
func take_access(d: Dictionary) -> bool:
	var old := false
	for k in ["banned_keys", "hosts", "owners", "authors", "cheaters"]:
		if d.get(k) is Dictionary:
			access[k] = {}
			for key in d[k]:
				# A save from before the keys were hashed is hashed now (and saved so).
				old = old or not str(key).begins_with(KEPT)
				access[k][_kept_once(str(key))] = d[k][key]
	if d.get("listed_keys") is Dictionary:
		access.listed_keys = {}
		for name in d.listed_keys:
			old = old or not str(d.listed_keys[name]).begins_with(KEPT)
			access.listed_keys[name] = _kept_once(str(d.listed_keys[name]))
	for k in ["banned_names", "listed"]:
		if d.get(k) is Array:
			access[k] = d[k]
	access.listed_only = d.get("listed_only") == true
	return old

## How a player's key is kept in `access`: its hash, so the world's folder gives nobody
## the owner's key (the weekly audit's WA-013).
static func kept(key: String) -> String:
	return KEPT + key.sha256_text()

## `key` kept, unless it is kept already (an entry of a save).
static func _kept_once(key: String) -> String:
	return key if key.begins_with(KEPT) else kept(key)

## kept(`key`), remembered for the players here: the roles are looked up on every
## message, a hash each time would be wasted (2026-11-27 audit NET-8).
func _kept_of(key: String) -> String:
	var h: Variant = _hashes.get(key)
	if h == null:
		h = kept(key)
		if accounts.has(key):
			_hashes[key] = h
	return h

## The player here whose key is kept as `h`, null when none is.
func _kept_account(h: String) -> Account:
	for key in accounts:
		if _kept_of(key) == h:
			return accounts[key]
	return null

## The player of `key` owns the server: they made it in the game (ServerLink._on_welcome).
func make_host(key: String) -> void:
	var a: Account = accounts.get(key)
	access.owners[kept(key)] = a.name if a != null else str(access.owners.get(kept(key), ""))
	_save_access()

## Whether the player of `key` may put their own mod on the server (Protocol.MOD_PUT): the
## owner, and the authors the owner named (`author`); a host by `op` alone may not.
func may_author(key: String) -> bool:
	return role_of(key) == ROLE_OWNER or access.authors.has(_kept_of(key))

## Whether the player of `key` may use the switches and the actions of «Тестирование» here
## (Protocol.CHEATS, KIT, CLEAR_LAND, AI_DEBUG): the server's one setting (Config.cheats) lets
## nobody, its hosts, the hosts and the players named (`cheats add`), or everyone.
func may_cheat(key: String) -> bool:
	match config.cheats:
		"all":
			return true
		"listed":
			return is_host(key) or access.cheaters.has(_kept_of(key))
		"host":
			return is_host(key)
	return false

func is_host(key: String) -> bool:
	return role_of(key) >= ROLE_HOST

## What the player of `key` may command (COMMANDS), by the server's lists, never by
## anything the client says.
func role_of(key: String) -> int:
	var h := _kept_of(key)
	if access.owners.has(h):
		return ROLE_OWNER
	if access.hosts.has(h):
		return ROLE_HOST
	return ROLE_PLAYER

## Why one of `role` may not give command `name` with `rest` after it ("" when they may):
## the one table of who may do what (COMMANDS, and TEST_ROLES for «test» by its first
## word, which any player may give on a playtest server; audit NET-8).
func refusal(name: String, rest: String, role: int) -> String:
	if not COMMANDS.has(name):
		return "unknown command «%s»; help lists them" % name.left(32)
	if name != "test":
		return "«%s» is for the server's owner only" % name if role < COMMANDS[name] else ""
	if config.playtest:
		return ""
	if role < ROLE_HOST:
		return "[test_is_only_for_the]"
	var sub := rest.strip_edges().get_slice(" ", 0)
	if role < TEST_ROLES.get(sub, ROLE_HOST):
		return "Only the server's owner can stop it" if sub == "stop" else "Only the server's owner can change its world or mods"
	return ""

func _save_access() -> void:
	if store != null:
		store.write_access(access)

## Notes in the security log that something looked wrong (`what` its kind, `detail` in
## words, `level` 0 a note, 1 a warning, 2 what put one out) with player `a` (null: a
## connection not let in); a line for the terminal, at most one of a kind about one
## player in SECURITY_EVERY seconds (the others counted into it). Nothing secret is
## written: no keys, no passwords.
func flag(a: Account, what: String, detail: String, level := 1) -> void:
	var now := _now()
	var e := {"at": Time.get_datetime_string_from_system(), "id": a.id if a != null else 0,
		"name": a.name if a != null else "", "what": what, "detail": detail, "level": level}
	security_log.append(e)
	while security_log.size() > SECURITY_KEPT:
		security_log.pop_front()
	_prune(now)
	var k := "%d:%s" % [e.id, what]
	var last: Array = _flag_at.get(k, [-INF, 0])
	if level < 2 and now - last[0] < SECURITY_EVERY:
		_flag_at[k] = [last[0], last[1] + 1]
		return
	_flag_at[k] = [now, 0]
	_say("security: " + _security_line(e) + (" (and %d more)" % last[1] if last[1] > 0 else ""))

## Drops, at most once a PRUNE_EVERY, the addresses whose wrong passwords are all past
## PASSWORD_WINDOW (whose new players past NEW_WINDOW, whose questions past ABOUT_WINDOW) and the kinds of flag last written more than SECURITY_EVERY ago with
## none counted since, which would otherwise pile up over a long run or a spray of
## addresses (what is dropped would be forgotten by the next look anyway).
func _prune(now: float) -> void:
	if now - _pruned_at < PRUNE_EVERY:
		return
	_pruned_at = now
	for address: String in _wrong.keys():
		var times: Array = _wrong[address]
		if times.is_empty() or now - float(times[-1]) >= PASSWORD_WINDOW:
			_wrong.erase(address)
	for address: String in _new_at.keys():
		var came: Array = _new_at[address]
		if came.is_empty() or now - float(came[-1]) >= NEW_WINDOW:
			_new_at.erase(address)
	for address: String in _asked.keys():
		var asks: Array = _asked[address]
		if asks.is_empty() or now - float(asks[-1]) >= ABOUT_WINDOW:
			_asked.erase(address)
	for k: String in _flag_at.keys():
		var last: Array = _flag_at[k]
		if last[1] == 0 and now - float(last[0]) >= SECURITY_EVERY:
			_flag_at.erase(k)

static func _security_line(e: Dictionary) -> String:
	return "%s [%s] %s%s: %s" % [e.at, ["note", "warning", "action"][clampi(e.level, 0, 2)], e.what,
		" — %s (%d)" % [e.name, e.id] if e.id != 0 else "", e.detail]

## A request of the player of `key` looked wrong (Requests.flagged).
func _on_flagged(what: String, detail: String, key: String) -> void:
	flag(accounts.get(key), what, detail, 1)

## Tells the hosts online (Protocol.NOTED; the owner who made the server in the game is
## one) what happened to player `id` (0: one not let in), but not that player:
## `template` (a phrase of the game) with `values`, put in each one's language.
func _note(id: int, template: String, values: Array) -> void:
	var line := Lang.line(template, values)
	for k in accounts:
		var b: Account = accounts[k]
		if b.peer != null and b.id != id and is_host(k):
			b.link.note(line)
