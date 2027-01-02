extends "res://src/server/server_handshake.gd"
## The server over the network (plan/architecture/server.md, С3): listens on a port,
## takes WebSocket connections, lets players in by name and their device's key (Protocol.HELLO, ENTER), hands
## each player's messages to their link (PlayerLink) and sends the links' events after
## each tick (flush). A player whose connection is lost keeps their character in the
## world LINGER seconds, so a page reloaded comes back to it, and so a fight is not left by leaving
## the game; one who leaves standing in
## their own or their team's land (Territory.at_home) is gone at once (linger_of). The host's commands (command): who,
## say, kick, stop, give, tp, ban, whitelist, op. A line of chat (Protocol.CHAT, С6) is
## heard by the players within CHAT_RANGE of who said it (HEARD), a line to the team
## (TEAM_CHAT) by its members wherever they are; one that begins with
## "/" is a command, done for the server's hosts (`access.hosts`: the keys `op` gave,
## and the player who made the server in the game) and answered to them alone. Each message is one binary frame; the reply to ENTER goes before
## the events of joining (the client knows who it is before its copies fill), and the
## events of any other request before its reply, as over the loop. With a `store`
## (ServerStore, С4) a character that leaves the world is saved and a player who comes
## back, after a restart too, gets it again; stop saves everything.
## It is a chain of parts: server_base.gd (the fields) <- server_access.gd <-
## server_accounts.gd <- server_mods.gd <- server_commands.gd <- server_handshake.gd <-
## server.gd (listening, the poll, the flush); each part calls only itself and the parts
## before it, and callers preload this one.


## Listens on the config's port; the error if the port is taken.
func listen() -> Error:
	# The mods' files are listed now, not when the first player says hello.
	content.ready()
	_say_skipped()
	var err := tcp.listen(config.port, config.bind)
	listening = err == OK
	return err

## Takes what came over the connections: new ones, hellos, requests and inputs; drops
## the connections closed and the characters that waited long enough.
func poll() -> void:
	var now := _now()
	slowest = ["", 0]
	while tcp.is_connection_available():
		var peer := Peer.new()
		var stream := tcp.take_connection()
		peer.address = stream.get_connected_host()
		if not _local(peer.address) and _pending(peer.address) >= PENDING_PER_ADDRESS:
			stream.disconnect_from_host()
			flag(null, "connections", "too many connections without a hello from " + peer.address, 1)
			continue
		if _pending() >= PENDING_MAX:
			var oldest := _oldest_pending()
			oldest.ws.close(CLOSE_REFUSED, Protocol.HELLO_FIRST)
			peers.erase(oldest)
			flag(null, "connections", "too many connections without a hello: the oldest, from %s, put out" % oldest.address, 1)
		peer.ws = WebSocketPeer.new()
		peer.ws.inbound_buffer_size = INBOUND
		peer.ws.outbound_buffer_size = BUFFER
		peer.ws.max_queued_packets = QUEUED_MAX
		peer.since = now
		peer.heard_at = now
		if peer.ws.accept_stream(stream) == OK:
			peers.append(peer)
	for peer in peers.duplicate():
		var ws: WebSocketPeer = peer.ws
		ws.poll()
		var state := ws.get_ready_state()
		_take_waiting(peer, now)
		# What came before a close (a goodbye) is read still.
		while ws.get_available_packet_count() > 0:
			var bytes := ws.get_packet()
			got += bytes.size()
			peer.heard_at = now
			var input := Protocol.is_input(bytes)
			if _within_rate(peer, now, input):
				bytes = _opened(peer, bytes)
				if not bytes.is_empty():
					_take_in_turn(peer, bytes, now, input)
			elif peer.seal != null:
				peer.seal.skip()
		if peer.feed != null and state == WebSocketPeer.STATE_OPEN and peer.close_code == 0:
			if not peer.feed.queue.is_empty():
				peer.fetched_at = now
			for b in content.pieces(peer.feed, now, ws.get_current_outbound_buffered_amount()):
				if not _put(peer, b):
					break
			if content.changed != "":
				_say("mods: %s is not the file it was at the last reload: `reload` reads the mods' data again" % content.changed)
				content.changed = ""
		if peer.close_code != 0 and state == WebSocketPeer.STATE_OPEN:
			peer.close_in -= 1
			if peer.close_in <= 0:
				ws.close(peer.close_code, peer.close_reason)
		match state:
			WebSocketPeer.STATE_OPEN:
				# One that never said hello; a connection closing (kicked, refused,
				# elsewhere) has no account either, and goes its own way.
				if peer.account == null and peer.close_code == 0 and (now - peer.since > (_fetch_life() if peer.fetching else HELLO_WAIT)
						or peer.fetching and now - peer.fetched_at > FETCH_IDLE):
					ws.close(CLOSE_REFUSED, Protocol.HELLO_FIRST)
				# A player heard nothing from for so long is gone (a phone off the network,
				# a page hidden): the character starts to linger now, not when the OS
				# gives up on the socket minutes later (2026-11-27 audit NET-14).
				elif peer.account != null and peer.close_code == 0 and now - peer.heard_at > dead_after:
					var a: Account = peer.account
					flag(a, "silent", "nothing heard for %d s: closed" % int(now - peer.heard_at), 1)
					_say("%s (%d): nothing heard for %d s, connection closed" % [a.name, a.id, int(now - peer.heard_at)])
					peer.close_now(CLOSE_SILENT, "[connection_silent]")
			WebSocketPeer.STATE_CLOSING:
				# A peer that reads nothing never answers the close: dropped without one.
				if peer.closing_at < 0.0:
					peer.closing_at = now
				elif now - peer.closing_at > CLOSE_GRACE:
					ws.close(-1)
			WebSocketPeer.STATE_CONNECTING:
				if now - peer.since > HANDSHAKE_WAIT:
					ws.close(CLOSE_REFUSED, Protocol.HELLO_FIRST)
			WebSocketPeer.STATE_CLOSED:
				_dropped(peer)
	for key in accounts.keys():
		var a: Account = accounts[key]
		if a.peer == null and not a.bot and now - a.left_at >= a.linger:
			_forget(a, "[the_character_of_s_left]")

## Sends each player the events of the tick; the rules of play to all when they changed
## (Protocol.RULES), the message of the day too (Protocol.MOTD), and to each whether they may cheat (_tell_cheats). The world is streamed to a player only while little waits to go out
## to them (stream_room, 2026-11-27 audit NET-1).
func flush() -> void:
	_tell_cheats()
	_note_fighters(_now())
	if session != null and session.rules != null:
		var d: Dictionary = session.rules.to_dict()
		if d != _rules_sent:
			_rules_sent = d
			for key in accounts:
				accounts[key].link.rules(d)
	if config.motd != _motd_sent:
		_motd_sent = config.motd
		for key in accounts:
			accounts[key].link.motd(config.motd)
	for key in accounts:
		var a: Account = accounts[key]
		if a.peer != null and a.peer.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			var room := maxi(0, stream_room - a.peer.ws.get_current_outbound_buffered_amount())
			var t := Time.get_ticks_usec()
			for b in a.link.flush(room):
				if not _put(a.peer, b):
					break
			a.spent += (Time.get_ticks_usec() - t) / 1000000.0
		elif a.peer == null:
			# Lingering without a connection, or a bot: nothing piles up (rejoin sends it all).
			a.link.drop_events()

## Every NOTED_EVERY seconds at `now` the journal of fights (FightLog) takes what each connected player did since: the
## seconds they were here, the server's work their requests took, their steps refused (Player.refused_moves).
func _note_fighters(now: float) -> void:
	var passed := now - _noted_at
	if session == null or passed < NOTED_EVERY:
		return
	if _noted_at >= 0.0:
		for key in accounts:
			var a: Account = accounts[key]
			if a.bot or a.peer == null:
				continue
			var refused: int = a.link.who.refused_moves
			for n: Array in [["time", passed], ["work", a.work], ["steps", maxi(0, refused - a.refused)]]:
				session.fight_log.note(a.id, a.name, n[0], n[1])
			a.refused = refused
			a.work = 0.0
	_noted_at = now
