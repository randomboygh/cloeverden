extends "res://src/server/server_commands.gd"
## The server over the network, part 6 (see server.gd): a connection's messages, the hello, letting
## a player in and why one is refused.

const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")


## Message `bytes` as it came over `peer`, its tag taken off: the hello is in plain, every other one
## sealed (Seal). Each is opened as it comes, for its place among all that came is in its tag,
## though it may wait to be done (_take_in_turn). Empty when there is nothing to do with it; a
## wrong tag ends the connection.
func _opened(peer: Peer, bytes: PackedByteArray) -> PackedByteArray:
	if peer.seal == null:
		return bytes
	if peer.close_code == CLOSE_SEAL:
		return PackedByteArray()
	var t := Time.get_ticks_usec()
	bytes = peer.seal.open(bytes)
	_count_work(peer, (Time.get_ticks_usec() - t) / 1000000.0)
	if bytes.is_empty() and peer.close_code == 0:
		# Changed or added on the way, or the hello named a key its sender has not.
		flag(peer.account, "seal", "a message without the right tag from %s: closed" % peer.address, 1 if peer.account == null else 2)
		peer.close_now(CLOSE_SEAL, "[connection_to_the_server_lost]")
	return bytes

## Takes message `bytes` of `peer` now, or keeps it for its turn: until the server has time for
## this connection's requests again (WORK_SHARE). An INPUT (`input`) is taken at once always.
func _take_in_turn(peer: Peer, bytes: PackedByteArray, now: float, input: bool) -> void:
	if input:
		_take(peer, bytes)
	elif peer.waiting.is_empty() and _has_time(peer, now):
		_take_counted(peer, bytes)
	else:
		_keep_waiting(peer, bytes)

## Takes the messages of `peer` that wait for their turn, as many as the server has time for;
## each finds in the hands what they held when it came.
func _take_waiting(peer: Peer, now: float) -> void:
	while not peer.waiting.is_empty() and _has_time(peer, now):
		var kept: Array = peer.waiting.pop_front()
		peer.waiting_bytes -= kept[0].size()
		var who = peer.account.link.who if peer.account != null else null
		if who == null:
			_take_counted(peer, kept[0])
			continue
		var told: Array = who.grip()
		who.take_grip(kept[1])
		_take_counted(peer, kept[0])
		who.take_grip(told)

## Takes message `bytes` of `peer` and counts the work it was; a player let in by it is not
## counted the work of joining (REJOIN_GAP limits that).
func _take_counted(peer: Peer, bytes: PackedByteArray) -> void:
	var was := peer.account
	var t := Time.get_ticks_usec()
	_take(peer, bytes)
	if was != null or peer.account == null:
		_count_work(peer, (Time.get_ticks_usec() - t) / 1000000.0)

func _take(peer: Peer, bytes: PackedByteArray) -> void:
	var t := Time.get_ticks_usec()
	var msg := Protocol.decode(bytes)
	_take_message(peer, msg, bytes)
	t = Time.get_ticks_usec() - t
	if t > slowest[1]:
		slowest = [msg[0].left(KIND_MOST).c_escape() if not msg.is_empty() and msg[0] is String else "?", t]

## Does message `msg` of `peer`, made of `bytes`.
func _take_message(peer: Peer, msg: Array, bytes: PackedByteArray) -> void:
	var open := peer.ws.get_ready_state() == WebSocketPeer.STATE_OPEN
	if peer.account == null:
		# One refused, kicked or gone elsewhere says nothing more.
		if not open or peer.close_code != 0:
			return
		if peer.seal == null and msg.size() == 3 and msg[0] is String and msg[0] == Protocol.ABOUT and msg[1] is int:
			_tell_about(peer, msg[1])
		elif peer.seal == null:
			_hello(peer, msg, bytes)
		elif not (peer.fetching and _mods_asked(peer, msg)):
			_enter(peer, msg)
		return
	var link: PlayerLink = peer.account.link
	if msg.is_empty() or not msg[0] is String:
		flag(peer.account, "malformed", "not a message (%d bytes)" % bytes.size(), 1)
		return
	if open and _mods_asked(peer, msg):
		return
	if msg.size() == 2 and msg[0] == Protocol.PING:
		# Only to be heard (Peer.heard_at).
		return
	if msg.size() == 2 and msg[0] == Protocol.BYE:
		peer.account.linger = linger_of(peer.account)
		if open:
			peer.close_after(1000, "[bye]")
		return
	# The playtest switches (Protocol.CHEATS) and what the animals have in mind (AI_DEBUG) by
	# the server's one setting (may_cheat), looked at with each message: taken away, it
	# stops them at once.
	link.requests.may_cheat = may_cheat(peer.account.key)
	link.requests.may_debug = link.requests.may_cheat
	link.requests.log_cheats = not config.playtest
	link.requests.day_speed = config.day_speed()
	link.requests.own_rules = config.rules
	link.requests.ai_debug = link.requests.ai_debug and link.requests.may_debug
	link.requests.may_author = may_author(peer.account.key)
	link.requests.may_host = is_host(peer.account.key)
	var reply: Variant = link.handle_msg(msg)
	if reply is PackedByteArray and open:
		# What the request changed goes before its reply; the world's stream and the
		# zone's chunks wait for the frame's flush (audit NET-1, NET-3).
		for b in link.flush(0):
			if not _put(peer, b):
				return
		_put(peer, reply)

## The first message must be a HELLO request, `msg` made of `bytes`: the connection is sealed to
## the key it names (Seal), so only the device that key is of can go on. Who the player is comes with ENTER.
func _hello(peer: Peer, msg: Array, bytes: PackedByteArray) -> void:
	if msg.size() != 3 or not msg[0] is String or msg[0] != Protocol.HELLO or not msg[1] is int or not msg[2] is Array:
		peer.ws.close(CLOSE_REFUSED, Protocol.HELLO_FIRST)
		return
	var args: Array = msg[2]
	if args.size() > 2 and args[2] is String:
		peer.name = Protocol.clean_text(args[2], NAME_MAX)
	if not _speaks(args):
		_refuse(peer, msg[1], Protocol.WHY_VERSION)
		return
	var secret := Seal.random(Seal.SECRET)
	if _put(peer, Protocol.encode(Protocol.reply(msg[1], {"ok": true, "secret": Seal.hide(args[3], secret)}))):
		peer.seal = Seal.new(secret, bytes, true)
		peer.device = Seal.name_of(args[3])

## Whether `args` are a HELLO of this version of the game.
static func _speaks(args: Array) -> bool:
	return args.size() == 5 and args[0] is int and args[0] == Protocol.VERSION and args[1] is String \
		and args[1] == Protocol.code_version() and args[2] is String and Seal.is_public(args[3]) \
		and args[4] is PackedByteArray and args[4].size() == Seal.SALT

## Tells `peer`, whose request `seq` was a HELLO or an ENTER, that it is not let in, and closes.
func _refuse(peer: Peer, seq: int, why: String) -> void:
	_say("%s: refused (%s) from %s" % [peer.name, why, peer.address])
	if not why in [Protocol.WHY_WAIT, Protocol.WHY_NEW]:
		_note(0, "[not_let_in_s_s]", [peer.name, WHY_NOTES.get(why, "[the_server_did_not_let]")])
	if why in [Protocol.WHY_PASSWORD, Protocol.WHY_WAIT, Protocol.WHY_BANNED, Protocol.WHY_LIST, Protocol.WHY_CHANGED]:
		flag(null, "login", "%s: refused (%s) from %s" % [peer.name, why, peer.address], 1)
	var refusal := {"ok": false, "why": why}
	if why == Protocol.WHY_VERSION:
		# Which of the two is older, for the player to know who updates (decision 227).
		refusal.merge({"build": Protocol.build_version(), "merged": Protocol.build_merged(), "protocol": Protocol.VERSION})
	_put(peer, Protocol.encode(Protocol.reply(seq, refusal)))
	peer.close_after(CLOSE_REFUSED, why)

## The first sealed message must be an ENTER request: the player shows that they hold the code of their character
## (CharacterCode.holds) and is let in or refused.
func _enter(peer: Peer, msg: Array) -> void:
	if msg.size() != 3 or not msg[0] is String or msg[0] != Protocol.ENTER or not msg[1] is int or not msg[2] is Array:
		peer.ws.close(CLOSE_REFUSED, "hello first")
		return
	var seq: int = msg[1]
	var args: Array = msg[2]
	if args.size() != 5 or not args[0] is PackedByteArray or not args[1] is String or not args[2] is Dictionary \
			or not OldKeys.is_hidden(args[3]) or not CharacterCode.is_shown(args[4]):
		_refuse(peer, seq, Protocol.WHY_VERSION)
		return
	var shown: Array = args[4]
	if not CharacterCode.holds(peer.seal, shown):
		flag(null, "code", "%s names a character without its code, from %s: closed" % [peer.name, peer.address], 1)
		peer.close_now(CLOSE_SEAL, "[connection_to_the_server_lost]")
		return
	peer.key = KEPT + CharacterCode.name_of(shown[0])
	var right: bool = config.password == "" or _same(args[0].hex_encode(), peer.seal.proof(config.password).hex_encode())
	if right:
		_come_over(peer, shown, args[3])
	var why := _refusal(peer.key, peer.name, right, peer.address, shown[4])
	if why != "":
		_refuse(peer, seq, why)
		return
	content.ready()
	if args[1] != content.digest:
		# Welcome but for the mods' files: the game takes the server's over this connection
		# and asks to be let in again (on this one, or on another after it started again).
		if not peer.fetching:
			if _fetching() >= FETCHING_MAX or not _local(peer.address) and _fetching(peer.address) >= FETCHING_PER_ADDRESS:
				_put(peer, Protocol.encode(Protocol.reply(seq, {"ok": false, "why": Protocol.WHY_WAIT})))
				peer.close_after(CLOSE_REFUSED, Protocol.WHY_WAIT)
				return
			_say("%s: plays with other mod files, is offered the server's (%d KB) from %s"
				% [peer.name, content.size >> 10, peer.address])
			peer.fetching = true
			peer.since = _now()
			# Only a piece asked for or sent keeps it from FETCH_IDLE after this, not an ENTER
			# said again (2026-12-03 audit NET-104).
			peer.fetched_at = _now()
		_put(peer, Protocol.encode(Protocol.reply(seq, {"ok": false, "why": Protocol.WHY_MODS,
			"mods": content.bundles, "content": content.digest, "size": content.size})))
		return
	var name := peer.name
	var key := peer.key
	var a: Account = accounts.get(key)
	if a != null:
		if a.peer != null:
			# The same player from another device or tab: the old connection goes.
			a.peer.close_after(CLOSE_ELSEWHERE, "[you_logged_in_from_another]")
			a.peer.account = null
		a.name = name
		a.link.who.player_name = name
		a.link.rejoin()
		# The game begins with its own switches as they come and is told anew whether it may
		# cheat: what the character kept of them while it waited goes.
		Cheats.put_back(a.link.who)
		a.cheats_told = []
		_say("%s (%d): back online from %s" % [a.name, a.id, peer.address])
		_note(a.id, "[s_is_back_on_the]", [a.name])
	else:
		# One who was here before (the character left the world, or the server was
		# restarted) comes back to it by the key.
		var record: Dictionary = store.read_player(key) if store != null else {}
		a = Account.new()
		a.key = key
		var own: bool = store != null and store.is_own(key)
		# One whose world it is may have a record before they were ever here: their number, and what they know from
		# another world of theirs (OwnPlayer.learned).
		var fresh: bool = OwnPlayer.is_new(record)
		if record.is_empty():
			# The one whose world it is has their number before they come (OwnPlayer).
			a.id = int(store.own.id) if own else next_id
			if not moved_keys.has(key) and not own:
				_new_at.get_or_add(_where(peer.address), []).append(_now())
		else:
			a.id = int(record.id)
		next_id = maxi(next_id, a.id + 1)
		a.name = name
		a.link = PlayerLink.new(session)
		a.link.snap_every = SNAP_EVERY
		a.link.people_every = PEOPLE_EVERY
		a.link.mates_every = MATES_EVERY
		a.link.send_world = true
		a.link.who.id = a.id
		a.link.who.player_name = a.name
		a.link.who.check_moves = true
		a.link.requests.paced = true
		a.link.requests.flagged.connect(_on_flagged.bind(a.key))
		a.link.requests.author = put_mod.bind(a.key)
		a.link.requests.chatted.connect(_on_chat.bind(a.key))
		a.link.requests.team_chatted.connect(_on_team_chat.bind(a.key))
		if not record.is_empty():
			ServerStore.restore(a.link, record)
		if fresh:
			a.came_at = _now()
			a.link.who.start_bag()
			a.link.who.teleport(world_info.spawn)
		# The looks the player comes with go to a new character (or one saved before
		# there were looks); one met again keeps its own.
		if a.link.who.looks.is_empty():
			a.link.who.looks = Looks.picked(args[2])
		a.link.who.find_home(session.placed, world_info.spawn)
		session.teams.seen(a.id, a.name)
		session.territory.seen(a.id, a.name)
		accounts[a.key] = a
		if not wild:
			wild = true
			session.start_wildlife(int(world_info.seed))
		_say("%s (%d): %s from %s (%d of %d)" % [a.name, a.id, "joins" if fresh else "returns",
			peer.address, online() + 1, config.max_players])
		_note(a.id, "[s_joined_the_server_for]" if fresh else "[s_is_back_on_the]", [a.name])
	a.peer = peer
	a.rejoins = a.rejoins_now(_now()) - 1.0
	a.rejoins_at = _now()
	a.left_at = -1.0
	a.linger = LINGER
	peer.account = a
	if access.listed.has(name.to_lower()) and not access.listed_keys.has(name.to_lower()):
		# A name on the list is the first key's that comes with it.
		access.listed_keys[name.to_lower()] = a.key
		_save_access()
	var welcome := {"ok": true, "id": a.id, "name": a.name, "at": a.link.who.position,
		"title": config.title, "playtest": config.playtest, "host": is_host(a.key), "map": map_name(peer.device)}
	welcome.merge(world_info)
	if session != null and session.rules != null:
		a.link.rules(session.rules.to_dict())
	a.link.motd(config.motd)
	peer.heard_at = _now()
	if not _put(peer, Protocol.encode(Protocol.reply(seq, welcome))):
		return
	for b in a.link.flush(stream_room):
		if not _put(peer, b):
			return

## Answers request `seq` of one who has not joined, what the server is (Protocol.ABOUT). The one who asked closes
## (ServerAsker): a slow frame would meet the answer and the server's own close at once, and a socket closed drops
## what it had not given yet. One that stays is closed as any that says no hello (HELLO_WAIT).
func _tell_about(peer: Peer, seq: int) -> void:
	if not _may_tell(peer.address, _now()):
		flag(null, "about", "asked what the server is too often from " + peer.address, 1)
		peer.ws.close(CLOSE_REFUSED, Protocol.WHY_WAIT)
		return
	_put(peer, Protocol.encode(Protocol.reply(seq, facts())))

## Whether `address` is told what the server is: ABOUT_ASKS times in ABOUT_WINDOW seconds at most.
func _may_tell(address: String, now: float) -> bool:
	_prune(now)
	var where := _where(address)
	if _recent(_asked, where, now, ABOUT_WINDOW).size() >= (ABOUT_ASKS if where == address else ABOUT_ASKS_LOCAL):
		return false
	_asked.get_or_add(where, []).append(now)
	return true

## What the server knew the player by until now goes over to the code they show (`shown`, CharacterCode.show; its signature
## is right): the codes given up for it, the key pair of their device (games before protocol 32; not when the code was
## entered there, the device was another's then), and the keys servers gave before protocol 16 (`hidden`, OldKeys). So do
## their character (_one_of) and all that `access` says of them, bans too.
## A code given up is remembered: whoever still holds it is told so (_refusal), and put out if they are here. Looked
## through once a connection; codes change no more often than new players come (_too_many_new).
func _come_over(peer: Peer, shown: Array, hidden: PackedByteArray) -> void:
	if store == null or peer.looked:
		return
	peer.looked = true
	var given_up: Array = []
	if not _too_many_new(peer.address):
		given_up = CharacterCode.before(shown, func(name: String) -> bool: return _here(KEPT + name) or _listed(KEPT + name)) \
			.map(func(name: String) -> String: return KEPT + name)
	if not given_up.is_empty():
		_new_at.get_or_add(_where(peer.address), []).append(_now())
	var until_now: Array = given_up + ([] if shown[3] else [KEPT + peer.device])
	var known: Array = [peer.key] + until_now
	var older: Array = []
	if not hidden.is_empty() and (known.any(store.is_own) or not known.any(_here)):
		older = _of_old_keys(peer.seal, hidden)
	# The lists first: cut off between the two, the next time finds the character still.
	var told := not given_up.is_empty()
	for key: String in until_now + older:
		for k: String in BY_KEY:
			if access[k].has(key):
				access[k][peer.key] = access[k][key]
				access[k].erase(key)
				told = true
		for name in access.listed_keys:
			if access.listed_keys[name] == key:
				access.listed_keys[name] = peer.key
				told = true
	access.retired.append_array(given_up.map(ServerStore.player_name))
	access.retired = access.retired.slice(-RETIRED)
	if told:
		_save_access()
	for key: String in given_up:
		if accounts.has(key):
			_give_way(accounts[key], "[code_was_changed]")
	_one_of(peer, until_now, older)

## The character of the player of `peer.key`, of those the server knew them by `until_now`: the world's own when it is
## theirs (OwnPlayer), else the one who has been here longest, for a code entered on a new device before the server had met
## it by the old one began a character anew. The others stay in the folder, set aside. With none of all these, the one of
## the `older` keys saved last.
func _one_of(peer: Peer, until_now: Array, older: Array) -> void:
	if store.is_own(peer.key):
		return
	var from: String = ""
	for key: String in until_now:
		if store.is_own(key):
			from = key
	if until_now.any(store.has_player) and accounts.has(peer.key):
		# Their record is compared as it is now.
		_give_way(accounts[peer.key], "[you_logged_in_from_another]")
	if from == "":
		from = store.longest([peer.key] + until_now, session.territory.played)
	if from == "":
		from = store.longest(older, {})
	if from != "" and from != peer.key and store.come_over(from, peer.key):
		_say("%s: the character goes over to the player's code" % peer.name)
	for key: String in until_now:
		if key != from:
			store.set_aside(key)

## The keys of `hidden` (OldKeys) that a record or a list here is named after, as they are kept.
func _of_old_keys(seal: Seal, hidden: PackedByteArray) -> Array:
	var names := {}
	for name: String in store.player_names():
		names[name] = true
	for k: String in BY_KEY:
		for key: String in access[k]:
			names[ServerStore.player_name(key)] = true
	for key: String in access.listed_keys.values():
		names[ServerStore.player_name(key)] = true
	return OldKeys.find(seal, hidden, names.keys()).map(kept)

## Takes the character of `a` out of the world, kept as it is, for the same character comes in by another way; the one on
## it is told `why`.
func _give_way(a: Account, why: String) -> void:
	if a.peer != null:
		a.peer.close_after(CLOSE_ELSEWHERE, why)
	_forget(a)

## The player whose computer this server is on goes by `keys` from now on, by `were` until now (ServerMain.know_owner): the
## world's own character that was theirs stays theirs, and nobody's becomes theirs, as in single player (OwnPlayer.settle).
## Not when they have a character of their own here or gave the first of `keys` up, nor while it is played, nor when it is another
## character of theirs (`others`, the keys of each), who plays apart. By any of all these keys they come in past the lists (_refusal).
func owned_by(keys: Array, were: Array, others := []) -> void:
	if store == null:
		return
	store.own.keys = keys + ServerStore.all_of(others)
	if others.any(func(theirs: Array) -> bool: return str(store.own.get("key", "")) in theirs):
		return
	if keys[0] == "" or keys.any(_here) or access.retired.has(ServerStore.player_name(keys[0])):
		return
	var was := str(store.own.get("key", ""))
	if not (store.own_is_nobodys() if was == "" else was in were):
		return
	var a: Account = accounts.get(was)
	if a != null:
		if a.peer != null:
			return
		_forget(a)
	store.give_own(keys[0])
	_say("the world's own character is from now on that of this computer's player")

## Whether the player of `key` has a character in this world, or it is theirs (OwnPlayer; a new one has no record of them yet).
func _here(key: String) -> bool:
	return accounts.has(key) or store != null and (store.is_own(key) or store.has_player(key))

## Whether a list of `access` names the player of `key`.
func _listed(key: String) -> bool:
	return BY_KEY.any(func(k: String) -> bool: return access[k].has(key)) or access.listed_keys.values().has(key)

## Whether no more new players may come from `address` for now (NEW_PLAYERS).
func _too_many_new(address: String) -> bool:
	return _recent(_new_at, _where(address), _now(), NEW_WINDOW).size() >= (NEW_PLAYERS_LOCAL if _local(address) else NEW_PLAYERS)

## Why the player of `key` who goes by `name` is not let in from `address`, the password they gave
## `right` or not; "" when they are. One who `asks` is told that they are new here (Protocol.WHY_NEW).
func _refusal(key: String, name: String, right: bool, address := "", asks := false) -> String:
	if name == "":
		return Protocol.WHY_NAME
	var now := _now()
	# A player the server knows is never held up by others' tries: behind a tunnel
	# everyone comes from this machine.
	var known: bool = _here(key) or moved_keys.has(key)
	var was: Account = accounts.get(key)
	if was != null and was.rejoins_now(now) < 1.0:
		return Protocol.WHY_WAIT
	_prune(now)
	var low := name.to_lower()
	# Behind a tunnel all come from here: the wrong passwords count by the name tried, and
	# all of them only past a higher bar (2026-12-03 audit NET-104).
	var where := _where(address)
	var local := where != address
	var wrong := _recent(_wrong, where, now, PASSWORD_WINDOW)
	var named := _recent(_wrong, where + "|" + low, now, PASSWORD_WINDOW) if local else wrong
	if not known and (named.size() >= PASSWORD_TRIES or local and wrong.size() >= PASSWORD_TRIES_LOCAL):
		return Protocol.WHY_WAIT
	if not right:
		_wrong.get_or_add(where, []).append(now)
		if local:
			_wrong.get_or_add(where + "|" + low, []).append(now)
		return Protocol.WHY_PASSWORD
	# Whoever's computer this is comes in whatever the lists say: those may have come with a world given away.
	var home: bool = store != null and key in store.own.get("keys", [])
	if not home and (access.banned_keys.has(key) or access.banned_names.has(low)):
		return Protocol.WHY_BANNED
	if not known and access.retired.has(ServerStore.player_name(key)):
		return Protocol.WHY_CHANGED
	if not known and asks:
		return Protocol.WHY_NEW
	if not home and access.listed_only and (not access.listed.has(low)
			or access.listed_keys.has(low) and access.listed_keys[low] != key):
		return Protocol.WHY_LIST
	# A name that is a key (`[bag_is_full]`) would be put into words where it is shown, as
	# if the game said it.
	if low in RESERVED_NAMES or Lang.is_key(name):
		return Protocol.WHY_TAKEN
	for other in accounts:
		if other != key and accounts[other].name.to_lower() == low:
			return Protocol.WHY_TAKEN
	if not accounts.has(key) and accounts.size() >= config.max_players:
		return Protocol.WHY_FULL
	if not known and _too_many_new(address):
		return Protocol.WHY_WAIT
	return ""

## The times in `d[k]` within the last `window` seconds before `now`, kept there (an empty
## list is dropped).
static func _recent(d: Dictionary, k: String, now: float, window: float) -> Array:
	var times: Array = d.get(k, []).filter(func(t: float) -> bool: return now - t < window)
	if times.is_empty():
		d.erase(k)
		return times
	d[k] = times
	return times
