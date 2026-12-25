extends "res://src/server/server_base.gd"
## The server over the network, part 2 (see server.gd): who may come in and who may command
## (access, the roles), and the security log (flag).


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
	for k: String in BY_KEY:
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
	for k in ["banned_names", "listed", "retired"]:
		if d.get(k) is Array:
			access[k] = d[k]
	access.listed_only = d.get("listed_only") == true
	access.owner_named = d.get("owner_named") == true
	return old

## How a key a server gave a player before protocol 16 (OldKeys) is kept in a save: its hash, so
## the world's folder gives nobody the key (the weekly audit's WA-013).
static func kept(key: String) -> String:
	return KEPT + key.sha256_text()

## `key` kept, unless it is kept already (an entry of a save).
static func _kept_once(key: String) -> String:
	return key if key.begins_with(KEPT) else kept(key)

## Player `id`, here now, owns the server: they made it in the game (ServerLink._on_welcome). Whoever the
## world's folder named before does no more, it came from another computer; but one the role was handed to (give_server)
## keeps it.
func make_host(id: int) -> void:
	if access.owner_named:
		return
	for a in players():
		if a.id == id:
			access.owners = {a.key: a.name}
			_save_access()

## The owner's role goes to `a` (the command `owner`): whoever had it is a player like any other from now on.
func give_server(a: Account) -> void:
	var were: Array = access.owners.keys()
	access.owners = {a.key: a.name}
	access.owner_named = true
	for key: String in were + [a.key]:
		access.hosts.erase(key)
	_save_access()
	flag(a, "role", "the server's owner from now on (owner)", 1)
	a.link.hear(0, "", "[you_own_the_server_now]")
	for key: String in were:
		if key != a.key and accounts.has(key):
			accounts[key].link.hear(0, "", Lang.line("[s_owns_the_server_now]", [a.name]))
	_note(a.id, "[s_owns_the_server_now]", [a.name])

## Whether the player of `key` may put their own mod on the server (Protocol.MOD_PUT): the
## owner, and the authors the owner named (`author`); a host by `op` alone may not.
func may_author(key: String) -> bool:
	return role_of(key) == ROLE_OWNER or access.authors.has(key)

## Whether the player of `key` may use the switches and the actions of «Тестирование» here
## (Protocol.CHEATS, KIT, CLEAR_LAND, AI_DEBUG): the server's one setting (Config.cheats) lets
## nobody, its hosts, the hosts and the players named (`cheats add`), or everyone.
func may_cheat(key: String) -> bool:
	match config.cheats:
		"all":
			return true
		"listed":
			return is_host(key) or access.cheaters.has(key)
		"host":
			return is_host(key)
	return false

func is_host(key: String) -> bool:
	return role_of(key) >= ROLE_HOST

## What the player of `key` may command (COMMANDS), by the server's lists, never by
## anything the client says.
func role_of(key: String) -> int:
	if access.owners.has(key):
		return ROLE_OWNER
	if access.hosts.has(key):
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
	var a: Account = accounts.get(key)
	flag(a, what, detail, 1)
	if a != null and what == "pace":
		session.fight_log.note(a.id, a.name, "pace", 1)

## Tells the hosts online (Protocol.NOTED; the owner who made the server in the game is
## one) what happened to player `id` (0: one not let in), but not that player:
## `template` (a phrase of the game) with `values`, put in each one's language.
func _note(id: int, template: String, values: Array) -> void:
	var line := Lang.line(template, values)
	for k in accounts:
		var b: Account = accounts[k]
		if b.peer != null and b.id != id and is_host(k):
			b.link.note(line)
