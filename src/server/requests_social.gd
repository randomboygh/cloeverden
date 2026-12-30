extends "res://src/server/requests_bags.gd"
## A player's requests on the server, part 6 (see requests.gd): the others: chat, teams, land, what the
## animals think, the playtest switches, own mods.


## Does request `kind` with `args` when it is one of this part's; what the rule gave
## back, null for another kind or args that do not fit.
func _rule_social(kind: String, args: Array) -> Variant:
	match kind:
		Protocol.CHAT:
			if _fit(args, [TYPE_STRING]):
				return _chat(args[0])
		Protocol.TEAM_INVITE:
			if _fit(args, [TYPE_INT]):
				var other = _player(args[0])
				# However far (the tab's list, ROSTER): one alive in the world.
				if other == null:
					return false
				if session.teams.team_of(other.id) != 0:
					who.nag("team", Lang.line("[is_already_in_a_team]", [other.player_name]))
					return false
				if session.teams.near_only.has(other.id) and (other.position.distance_to(who.position) > TEAM_REACH or _told(other.id) == null):
					who.nag("team", Lang.line("[takes_invitations_only_from_those]", [other.player_name]))
					return false
				if session.teams.declined_lately(who.id, other.id, _now()):
					who.nag("team", Lang.line("[turned_down_your_invitation_ask]", [other.player_name]))
					return false
				return session.teams.invite(who.id, who.player_name, other.id, _now())
		Protocol.TRADE_ASK:
			if _fit(args, [TYPE_INT]):
				return session.trades.ask(who, _faced(args[0], "trade", "[come_closer_to_trade]"), _now())
		Protocol.TRADE_ANSWER:
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				return session.trades.answer(who, _player(args[0]), args[0], args[1], _now())
		Protocol.TRADE_PUT:
			# A slot of the player's own bag only; the count is clamped to the stack.
			if _fit(args, [TYPE_INT, TYPE_INT]) and args[0] >= 0 and args[0] < who.inventory.slots.size() \
					and args[1] >= 0 and args[1] <= 1 << 20:
				return session.trades.put(who, args[0], args[1])
		Protocol.TRADE_READY:
			if _fit(args, [TYPE_BOOL]):
				return session.trades.ready(who, args[0], session.players)
		Protocol.TRADE_CANCEL:
			if _fit(args, []):
				return session.trades.cancel(who, session.players)
		Protocol.DUEL_ASK:
			if _fit(args, [TYPE_INT]):
				return session.duels.ask(who, _faced(args[0], "duel", "[come_closer_to_challenge]"), _now())
		Protocol.DUEL_ANSWER:
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				return session.duels.answer(who, _player(args[0]), args[0], args[1], _now())
		Protocol.DUEL_BOT:
			if may_cheat and _fit(args, [TYPE_INT]):
				if log_cheats:
					flagged.emit("cheats", "duel_bot")
				if session.duel_bots == null:
					session.duel_bots = DuelBots.new(session)
				return session.duel_bots.call_rival(who, args[0])
			return false
		Protocol.DUEL_YIELD:
			if _fit(args, []):
				return session.duels.give_up(who, session.players)
		Protocol.CARRY_ASK:
			if _fit(args, [TYPE_INT]):
				return session.carries.ask(who, _faced(args[0], "carry", "[come_closer_to_carry]"), _now())
		Protocol.CARRY_ANSWER:
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				return session.carries.answer(who, _player(args[0]), args[0], args[1], _now())
		Protocol.CARRY_DOWN:
			if _fit(args, []):
				return session.carries.put_down(who, session.players, _now())
		Protocol.RIDE_OFF:
			if _fit(args, []):
				return session.riding.get_off(who)
		Protocol.TEAM_ACCEPT:
			if _fit(args, [TYPE_INT]):
				return session.teams.accept(who.id, who.player_name, args[0], _now())
		Protocol.TEAM_DECLINE:
			if _fit(args, [TYPE_INT]):
				return session.teams.decline(who.id, args[0], _now())
		Protocol.TEAM_NEAR_ONLY:
			if _fit(args, [TYPE_BOOL]):
				return session.teams.set_near_only(who.id, args[0])
		Protocol.CALL_HERE:
			# Anywhere in the world's reach (the map shows far); not while dead (WHILE_DEAD).
			if _fit(args, [TYPE_VECTOR2I]) and absi(args[0].x) <= 1 << 24 and absi(args[0].y) <= 1 << 24:
				return session.teams.call_here(who.id, args[0], _now())
		Protocol.MARKS_SHARE:
			if _fit(args, [TYPE_ARRAY]) and (args[0] as Array).size() <= session.teams.SHARED_MAX:
				return session.teams.share(who.id, args[0])
		Protocol.MAP_PIECE:
			# The teammate alive and standing near; the bytes are only passed on, the teammate's game
			# reads them as it reads anything a socket sends (MapShare.take).
			# A piece of the land (Vector2i) or of the caves (Vector3i: x, band, z; CaveMap.PIECE_PX),
			# or of the deposits seen, band 15 (Deposits.PIECE_BAND).
			var cave_piece: bool = _fit(args, [TYPE_INT, TYPE_VECTOR3I, TYPE_PACKED_BYTE_ARRAY]) and absi(args[1].x) <= 1 << 20 \
				and args[1].y >= 0 and args[1].y < 16 and absi(args[1].z) <= 1 << 20
			if cave_piece or _fit(args, [TYPE_INT, TYPE_VECTOR2I, TYPE_PACKED_BYTE_ARRAY]) and absi(args[1].x) <= 1 << 20 \
					and absi(args[1].y) <= 1 << 20:
				var mate = _player(args[0])
				if mate == null or mate.position.distance_to(who.position) > session.teams.MAP_REACH:
					return false
				return session.teams.pass_map(who.id, mate.id, args[1], args[2], _now())
		Protocol.TEAM_LEAVE:
			return session.teams.leave(who.id)
		Protocol.TEAM_KICK:
			if _fit(args, [TYPE_INT]):
				return session.teams.kick(who.id, args[0])
		Protocol.TEAM_NAME:
			if _fit(args, [TYPE_STRING]):
				return session.teams.rename(who.id, Protocol.clean_text(args[0], 24))
		Protocol.TEAM_CHAT:
			if _fit(args, [TYPE_STRING]) and session.teams.team_of(who.id) != 0:
				return _chat(args[0], true)
		Protocol.MELODY_SAVE:
			if _fit(args, [TYPE_INT, TYPE_DICTIONARY]):
				var m: Dictionary = args[1]
				if m.get("title") is String:
					m.title = Protocol.clean_text(m.title, Melody.MOST_KEY)
				return session.music.save(who, args[0], m)
		Protocol.MELODY_DELETE:
			if _fit(args, [TYPE_INT]):
				return session.music.delete(who, args[0])
		Protocol.ALBUM_MAKE:
			if _fit(args, [TYPE_STRING, TYPE_INT]):
				return who.album.make(args[0], args[1])
		Protocol.ALBUM_WILD:
			if _fit(args, [TYPE_STRING]):
				return who.album.use_wild(args[0], session.clock.day)
		Protocol.ALBUM_TAKE:
			if _fit(args, [TYPE_STRING, TYPE_INT]):
				return CardThings.take_out(who, args[0], args[1])
		Protocol.ALBUM_PUT:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return CardThings.put_in(who, args[0])
		Protocol.PLAY_MELODY:
			if _fit(args, [TYPE_INT, TYPE_INT]):
				return session.music.play(who, args[0], _now(), args[1])
		Protocol.PLAY_JOIN:
			if _fit(args, [TYPE_INT]):
				return session.music.join(who, _told(args[0]))
		Protocol.PLAY_STOP:
			return session.music.stop(who)
		Protocol.PRESENCE:
			if _fit(args, [TYPE_STRING, TYPE_FLOAT]):
				return Presence.tell(who, args[0], args[1], _now())
		Protocol.RESOW:
			if _fit(args, [TYPE_BOOL]):
				who.resow = args[0]
				return true
		Protocol.TIME:
			if args.is_empty():
				return _now()
			if _fit(args, [TYPE_FLOAT]) and args[0] >= 0.0:
				ping = minf(args[0], Protocol.PING_MOST)
				return _now()
		Protocol.KITE:
			return Kites.toggle(who)
		Protocol.CREW_JOIN:
			if _fit(args, [TYPE_INT]):
				return session.crews.join(who, _told(args[0]), _now())
		Protocol.PLAY_NOTE:
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				return session.music.note(who, args[0], args[1], _now())
		Protocol.LAND_PAINT:
			if _fit(args, [TYPE_VECTOR2I, TYPE_BOOL]):
				return session.territory.paint(who, args[0], args[1])
		Protocol.LAND_RIGHTS:
			if _fit(args, [TYPE_INT, TYPE_INT]):
				return session.territory.set_rights(who.id, args[0], args[1])
		Protocol.LAND_COLOR:
			if _fit(args, [TYPE_INT]):
				return session.territory.set_color(who.id, args[0])
		Protocol.AI_DEBUG:
			if _fit(args, [TYPE_BOOL]):
				ai_debug = args[0] and may_debug
				return ai_debug
		Protocol.CHEATS:
			if may_cheat and _fit(args, [TYPE_DICTIONARY]):
				if log_cheats:
					var names: Array = args[0].keys().slice(0, 16).map(func(k) -> String: return Protocol.clean_text(str(k), 24))
					flagged.emit("cheats", ", ".join(names))
				return Cheats.apply(session, who, args[0], day_speed, own_rules)
			return false
		Protocol.KIT:
			if may_cheat and _fit(args, []):
				if log_cheats:
					flagged.emit("cheats", "kit")
				Cheats.give_kit(who)
				return true
			return false
		Protocol.ALBUM_KIT:
			if may_cheat and _fit(args, []):
				if log_cheats:
					flagged.emit("cheats", "album_kit")
				Cheats.give_cards(who)
				return true
			return false
		Protocol.CLEAR_LAND:
			if may_cheat and _fit(args, []):
				if log_cheats:
					flagged.emit("cheats", "clear_land")
				return session.territory.clear_painted()
			return false
		Protocol.MOD_PUT:
			if _fit(args, [TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_PACKED_BYTE_ARRAY]):
				return _mod_put(args[0], args[1], args[2], args[3])
	return null


## A piece `piece` of `pieces` of the zip of own mod `mod` (Protocol.MOD_PUT): only from
## one who may (the owner, an author), pieces in order and within MOD_PIECE and MOD_PIECES,
## a mod at most each MOD_PUT_EVERY seconds; the last hands the whole to `author`. One who
## may not is told so ([editor_server_authors_only]: any player's editor tries, the right
## can come while they play); anything else drops what came so far and is answered false
## (and told, `flagged`).
func _mod_put(mod: String, piece: int, pieces: int, bytes: PackedByteArray) -> Variant:
	if not may_author or not author.is_valid():
		_put_mod = ""
		_put_bytes = PackedByteArray()
		return {"files": 0, "skipped": 0, "error": "[editor_server_authors_only]"}
	var fits := mod.length() <= 32 and pieces >= 1 and pieces <= Protocol.MOD_PIECES and bytes.size() <= Protocol.MOD_PIECE \
		and not bytes.is_empty() and piece >= 0 and piece < pieces
	var next := piece == 0 or (mod == _put_mod and pieces == _put_pieces and piece == _put_got)
	if not fits or not next:
		_put_mod = ""
		_put_bytes = PackedByteArray()
		flagged.emit("malformed", "mod_put piece %d of %d (%d bytes)" % [piece, pieces, bytes.size()])
		return false
	if piece == 0:
		if _now() - _put_at < MOD_PUT_EVERY:
			flagged.emit("pace", "mod_put again after %.1f s" % (_now() - _put_at))
			return false
		_put_mod = mod
		_put_pieces = pieces
		_put_bytes = PackedByteArray()
		_put_got = 0
	_put_bytes.append_array(bytes)
	_put_got += 1
	if _put_got < _put_pieces:
		return true
	_put_at = _now()
	var whole := _put_bytes
	_put_mod = ""
	_put_bytes = PackedByteArray()
	return author.call(mod, whole)


## A line of chat: made safe and cut to CHAT_MAX (Protocol.clean_text; a command to COMMAND_MAX), told to the
## server (to the team's members with `team`); false for an empty one or one too soon after CHAT_LINES others.
func _chat(text: String, team := false) -> bool:
	var line := Protocol.clean_text(text, COMMAND_MAX)
	if team or not line.begins_with("/"):
		line = line.left(CHAT_MAX)
	if line == "":
		return false
	var now := Time.get_ticks_msec() / 1000.0
	while not _chat_times.is_empty() and now - _chat_times[0] > CHAT_WINDOW:
		_chat_times.pop_front()
	if _chat_times.size() >= CHAT_LINES:
		who.nag("chat", "[not_so_often_wait_a]")
		return false
	_chat_times.append(now)
	if team:
		team_chatted.emit(line)
	else:
		chatted.emit(line)
	return true
