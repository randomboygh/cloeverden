extends "res://src/server/server_commands.gd"
## The server over the network, part 6 (see server.gd): a connection's messages, the hello and
## why one is refused.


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
	var open := peer.ws.get_ready_state() == WebSocketPeer.STATE_OPEN
	if peer.account == null:
		# One refused, kicked or gone elsewhere says nothing more.
		if open and peer.close_code == 0 and not (peer.fetching and _mods_asked(peer, Protocol.decode(bytes))):
			_hello(peer, bytes)
		return
	var link: PlayerLink = peer.account.link
	var msg := Protocol.decode(bytes)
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
	var reply: Variant = link.handle_msg(msg)
	if reply is PackedByteArray and open:
		# What the request changed goes before its reply; the world's stream and the
		# zone's chunks wait for the frame's flush (audit NET-1, NET-3).
		for b in link.flush(0):
			if not _put(peer, b):
				return
		_put(peer, reply)

## The first message must be a HELLO request (the player is let in or refused) or the question what the
## server is.
func _hello(peer: Peer, bytes: PackedByteArray) -> void:
	var msg := Protocol.decode(bytes)
	if msg.size() == 3 and msg[0] is String and msg[0] == Protocol.ABOUT and msg[1] is int:
		_tell_about(peer, msg[1])
		return
	if msg.size() != 3 or not msg[0] is String or msg[0] != Protocol.HELLO or not msg[1] is int or not msg[2] is Array:
		peer.ws.close(CLOSE_REFUSED, Protocol.HELLO_FIRST)
		return
	var seq: int = msg[1]
	var args: Array = msg[2]
	var why := _refusal(args, peer.address)
	if why != "":
		var who_said := Protocol.clean_text(str(args[2]), NAME_MAX) if args.size() > 2 else "?"
		_say("%s: refused (%s) from %s" % [who_said, why, peer.address])
		if why != Protocol.WHY_WAIT:
			_note(0, "[not_let_in_s_s]", [who_said, WHY_NOTES.get(why, "[the_server_did_not_let]")])
		if why in [Protocol.WHY_PASSWORD, Protocol.WHY_WAIT, Protocol.WHY_BANNED, Protocol.WHY_LIST]:
			flag(null, "login", "%s: refused (%s) from %s" % [who_said, why, peer.address], 1)
		var refusal := {"ok": false, "why": why}
		if why == Protocol.WHY_VERSION:
			# Which of the two is older, for the player to know who updates (decision 227).
			refusal.merge({"build": Protocol.build_version(), "merged": Protocol.build_merged(), "protocol": Protocol.VERSION})
		peer.ws.put_packet(Protocol.encode(Protocol.reply(seq, refusal)))
		peer.close_after(CLOSE_REFUSED, why)
		return
	content.ready()
	if args[5] != content.digest:
		# Welcome but for the mods' files: the game takes the server's over this connection
		# and says hello again (on this one, or on another after it started again).
		if not peer.fetching:
			if _fetching() >= FETCHING_MAX or not _local(peer.address) and _fetching(peer.address) >= FETCHING_PER_ADDRESS:
				peer.ws.put_packet(Protocol.encode(Protocol.reply(seq, {"ok": false, "why": Protocol.WHY_WAIT})))
				peer.close_after(CLOSE_REFUSED, Protocol.WHY_WAIT)
				return
			_say("%s: plays with other mod files, is offered the server's (%d KB) from %s"
				% [Protocol.clean_text(args[2], NAME_MAX), content.size >> 10, peer.address])
			peer.fetching = true
			peer.since = _now()
			# Only a piece asked for or sent keeps it from FETCH_IDLE after this, not a hello
			# said again (2026-12-03 audit NET-104).
			peer.fetched_at = _now()
		peer.ws.put_packet(Protocol.encode(Protocol.reply(seq, {"ok": false, "why": Protocol.WHY_MODS,
			"mods": content.bundles, "content": content.digest, "size": content.size})))
		return
	var name := Protocol.clean_text(args[2], NAME_MAX)
	var key: String = args[3]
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
		var record: Dictionary = store.read_player(key) if store != null and key != "" else {}
		a = Account.new()
		if record.is_empty():
			a.id = next_id
			# A key of the server's shape is taken as it comes: one given by another world
			# of this server (/test world, new) brings its player back to their roles here,
			# and to their character there on the way back (2026-12-03 audit NET-105).
			a.key = key if _key_shaped(key) else Crypto.new().generate_random_bytes(16).hex_encode()
			if not moved_keys.has(kept(key)):
				_new_at.get_or_add(_where(peer.address), []).append(_now())
		else:
			a.id = int(record.id)
			a.key = key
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
		if record.is_empty():
			a.came_at = _now()
			a.link.who.start_bag()
			a.link.who.teleport(world_info.spawn)
		else:
			ServerStore.restore(a.link, record)
		# The looks the player comes with go to a new character (or one saved before
		# there were looks); one met again keeps its own.
		if a.link.who.looks.is_empty():
			a.link.who.looks = Looks.picked(args[6] if args.size() == 7 else {})
		a.link.who.find_home(session.placed)
		session.teams.seen(a.id, a.name)
		accounts[a.key] = a
		if not wild:
			wild = true
			session.start_wildlife(int(world_info.seed))
		_say("%s (%d): %s from %s (%d of %d)" % [a.name, a.id, "joins" if record.is_empty() else "returns",
			peer.address, online() + 1, config.max_players])
		_note(a.id, "[s_joined_the_server_for]" if record.is_empty() else "[s_is_back_on_the]", [a.name])
	a.peer = peer
	a.rejoins = a.rejoins_now(_now()) - 1.0
	a.rejoins_at = _now()
	a.left_at = -1.0
	a.linger = LINGER
	peer.account = a
	if access.listed.has(name.to_lower()) and not access.listed_keys.has(name.to_lower()):
		# A name on the list is the first key's that comes with it.
		access.listed_keys[name.to_lower()] = kept(a.key)
		_save_access()
	var welcome := {"ok": true, "id": a.id, "key": a.key, "name": a.name, "at": a.link.who.position,
		"title": config.title, "playtest": config.playtest, "host": is_host(a.key)}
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

## Answers request `seq` of one who has not joined, what the server is (Protocol.ABOUT), and closes.
func _tell_about(peer: Peer, seq: int) -> void:
	if not _may_tell(peer.address, _now()):
		flag(null, "about", "asked what the server is too often from " + peer.address, 1)
		peer.ws.close(CLOSE_REFUSED, Protocol.WHY_WAIT)
		return
	peer.ws.put_packet(Protocol.encode(Protocol.reply(seq, facts())))
	peer.close_after(1000, "[bye]")

## Whether `address` is told what the server is: ABOUT_ASKS times in ABOUT_WINDOW seconds at most.
func _may_tell(address: String, now: float) -> bool:
	_prune(now)
	var where := _where(address)
	if _recent(_asked, where, now, ABOUT_WINDOW).size() >= (ABOUT_ASKS if where == address else ABOUT_ASKS_LOCAL):
		return false
	_asked.get_or_add(where, []).append(now)
	return true

## Why the HELLO with `args` from `address` is refused, "" when it is not.
func _refusal(args: Array, address := "") -> String:
	if not args.size() in [6, 7] or not args[0] is int or not args[1] is String or not args[2] is String \
			or not args[3] is String or not args[4] is String or args[3].length() > 64 or not args[5] is String \
			or args.size() == 7 and not args[6] is Dictionary:
		return Protocol.WHY_VERSION
	if args[0] != Protocol.VERSION or args[1] != Protocol.code_version():
		return Protocol.WHY_VERSION
	# A bot's key is no one's (BOT_KEY): one who came with it would play the bot, its moves
	# unchecked, and go by a key the server knows past the limits below.
	if args[3].begins_with(BOT_KEY):
		return Protocol.WHY_VERSION
	var name := Protocol.clean_text(args[2], NAME_MAX)
	if name == "":
		return Protocol.WHY_NAME
	var now := _now()
	# A player the server knows (by the key it gave) is never held up by others' tries:
	# behind a tunnel everyone comes from this machine.
	var known: bool = accounts.has(args[3]) or store != null and args[3] != "" and not store.read_player(args[3]).is_empty() \
		or args[3] != "" and moved_keys.has(kept(args[3]))
	var was: Account = accounts.get(args[3])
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
	if config.password != "" and not _same(args[4], config.password):
		_wrong.get_or_add(where, []).append(now)
		if local:
			_wrong.get_or_add(where + "|" + low, []).append(now)
		return Protocol.WHY_PASSWORD
	if access.banned_keys.has(kept(args[3])) or access.banned_names.has(low):
		return Protocol.WHY_BANNED
	if access.listed_only and (not access.listed.has(low)
			or access.listed_keys.has(low) and access.listed_keys[low] != kept(args[3])):
		return Protocol.WHY_LIST
	# A name that is a key (`[bag_is_full]`) would be put into words where it is shown, as
	# if the game said it.
	if low in RESERVED_NAMES or Lang.is_key(name):
		return Protocol.WHY_TAKEN
	for key in accounts:
		if key != args[3] and accounts[key].name.to_lower() == low:
			return Protocol.WHY_TAKEN
	if not accounts.has(args[3]) and accounts.size() >= config.max_players:
		return Protocol.WHY_FULL
	if not known and _recent(_new_at, where, now, NEW_WINDOW).size() >= (NEW_PLAYERS_LOCAL if local else NEW_PLAYERS):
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

## Whether `key` has the shape of the keys the server gives (32 hex digits).
static func _key_shaped(key: String) -> bool:
	if key.length() != 32:
		return false
	for c in key:
		if not c in "0123456789abcdef":
			return false
	return true
