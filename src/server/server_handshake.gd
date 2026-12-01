extends "res://src/server/server_commands.gd"
## The server over the network, part 6 (see server.gd): a connection's messages, the hello and
## why one is refused.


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
	# What the animals have in mind only a host may see (Protocol.AI_DEBUG), anyone on a
	# playtest server; the playtest switches (Protocol.CHEATS) the same: a role taken away
	# stops them.
	link.requests.may_debug = is_host(peer.account.key) or config.playtest
	link.requests.may_cheat = config.playtest or is_host(peer.account.key)
	link.requests.log_cheats = not config.playtest
	link.requests.day_speed = config.day_speed()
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

## The first message must be a HELLO request; the player is let in or refused.
func _hello(peer: Peer, bytes: PackedByteArray) -> void:
	var msg := Protocol.decode(bytes)
	if msg.size() != 3 or not msg[0] is String or msg[0] != Protocol.HELLO or not msg[1] is int or not msg[2] is Array:
		peer.ws.close(CLOSE_REFUSED, "hello first")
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
		peer.ws.put_packet(Protocol.encode(Protocol.reply(seq, {"ok": false, "why": why})))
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
		_say("%s (%d): back online from %s" % [a.name, a.id, peer.address])
		_note(a.id, "[s_is_back_on_the]", [a.name])
	else:
		# One who was here before (the character left the world, or the server was
		# restarted) comes back to it by the key.
		var record: Dictionary = store.read_player(key) if store != null and key != "" else {}
		a = Account.new()
		if record.is_empty():
			a.id = next_id
			a.key = Crypto.new().generate_random_bytes(16).hex_encode()
			_new_at.append(_now())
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
			a.link.who.looks = Looks.clean(args[6] if args.size() == 7 else {})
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
	peer.heard_at = _now()
	if not _put(peer, Protocol.encode(Protocol.reply(seq, welcome))):
		return
	for b in a.link.flush(stream_room):
		if not _put(peer, b):
			return

## Why the HELLO with `args` from `address` is refused, "" when it is not.
func _refusal(args: Array, address := "") -> String:
	if not args.size() in [6, 7] or not args[0] is int or not args[1] is String or not args[2] is String \
			or not args[3] is String or not args[4] is String or args[3].length() > 64 or not args[5] is String \
			or args.size() == 7 and not args[6] is Dictionary:
		return Protocol.WHY_VERSION
	if args[0] != Protocol.VERSION or args[1] != Protocol.build_version():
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
	var known: bool = accounts.has(args[3]) or store != null and args[3] != "" and not store.read_player(args[3]).is_empty()
	_prune(now)
	var wrong: Array = _wrong.get(address, []).filter(func(t: float) -> bool: return now - t < PASSWORD_WINDOW)
	_wrong[address] = wrong
	if wrong.size() >= PASSWORD_TRIES and not known:
		return Protocol.WHY_WAIT
	if config.password != "" and not _same(args[4], config.password):
		wrong.append(now)
		return Protocol.WHY_PASSWORD
	if wrong.is_empty():
		_wrong.erase(address)
	var low := name.to_lower()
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
	if not known:
		while not _new_at.is_empty() and now - _new_at[0] > NEW_WINDOW:
			_new_at.pop_front()
		if _new_at.size() >= NEW_PLAYERS:
			return Protocol.WHY_WAIT
	return ""
