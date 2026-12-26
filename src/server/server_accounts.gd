extends "res://src/server/server_access.gd"
## The server over the network, part 3 (see server.gd): a player leaving: kicked, the server
## stopping, a connection lost and the character lingering, too many messages.


## Puts `a` out with `why` (words for the player) and takes the character out of the world;
## the hosts are told `note` (a template with the name in it, see note).
func kick(a: Account, why: String, code := CLOSE_KICKED, note := "[the_host_disconnected_s]") -> void:
	flag(a, "kick", why, 2)
	_note(a.id, note, [a.name])
	if a.peer != null:
		_put(a.peer, Protocol.encode(Protocol.event(Protocol.KICK, [why])))
		a.peer.close_after(code, why)
		a.peer.account = null
		a.peer = null
	_forget(a)

## Closes every connection, telling the players `why`; the characters leave the world.
func stop(why := "[server_stopped]", code := CLOSE_STOP) -> void:
	if store != null and not stopping:
		if store.save(self, true):
			_say("world saved")
		else:
			_say("the world could not be saved: see the errors above")
	stopping = true
	for peer in peers:
		if peer.ws.get_ready_state() in [WebSocketPeer.STATE_OPEN, WebSocketPeer.STATE_CONNECTING]:
			peer.ws.close(code, why)
	for key in accounts.keys():
		_forget(accounts[key], "")
	if listening:
		tcp.stop()
		listening = false

## Whether one more message of `peer` may be read now (MSG_RATE; an INPUT, `input`, by
## INPUT_RATE apart, so a fast screen's moves never take a request's room); one that keeps
## sending past it is put out.
func _within_rate(peer: Peer, now: float, input := false) -> bool:
	if peer.tokens_at >= 0.0:
		var dt := now - peer.tokens_at
		peer.tokens = minf(MSG_BURST, peer.tokens + dt * MSG_RATE)
		peer.inputs = minf(INPUT_BURST, peer.inputs + dt * INPUT_RATE)
		peer.refused = maxf(0.0, peer.refused - dt * MSG_RATE * FLOOD_FADE)
	peer.tokens_at = now
	if input:
		if peer.inputs >= 1.0:
			peer.inputs -= 1.0
			return true
		# A newer one follows: let go without a word, a flood of them is still put out.
		peer.refused += INPUT_REFUSED
		_flood_out(peer)
		return false
	if peer.tokens >= 1.0:
		peer.tokens -= 1.0
		return true
	peer.refused += 1.0
	if not _flood_out(peer) and int(peer.refused) % int(MSG_RATE) == 1:
		flag(peer.account, "flood", "messages more often than %d a second are not read" % int(MSG_RATE), 1)
	return false

## Whether the server has time for a message of `peer` now (WORK_SHARE).
static func _has_time(peer: Peer, now: float) -> bool:
	if peer.worked_at >= 0.0:
		peer.worked = maxf(0.0, peer.worked - (now - peer.worked_at) * WORK_SHARE)
	peer.worked_at = now
	return peer.worked < WORK_BURST

## Counts `seconds` of the server's work to `peer`.
static func _count_work(peer: Peer, seconds: float) -> void:
	peer.worked = minf(WORK_MOST, peer.worked + seconds)
	if peer.account != null:
		peer.account.work += seconds
		peer.account.spent += seconds

## Keeps message `bytes` of `peer` for its turn (Server._take_waiting); one with too many of
## them waiting is put out, and says nothing more.
func _keep_waiting(peer: Peer, bytes: PackedByteArray) -> void:
	if peer.close_code != 0:
		return
	peer.waiting.append([bytes, peer.account.link.who.grip() if peer.account != null else []])
	peer.waiting_bytes += bytes.size()
	if peer.waiting.size() > WAITING_MOST or peer.waiting_bytes > WAITING_BYTES:
		_put_out_flood(peer)
	elif peer.waiting.size() == WAITING_NOTED:
		flag(peer.account, "load", "its requests take over %d%% of the server's time: %d of them wait" % [int(WORK_SHARE * 100.0), WAITING_NOTED], 1)

## Puts `peer` out when it was refused FLOOD_KICK seconds' worth of messages; whether it was.
func _flood_out(peer: Peer) -> bool:
	if peer.refused <= FLOOD_KICK * MSG_RATE or peer.close_code != 0:
		return false
	_put_out_flood(peer)
	return true

## Puts `peer` out for a flood.
func _put_out_flood(peer: Peer) -> void:
	peer.waiting.clear()
	peer.waiting_bytes = 0
	flag(peer.account, "flood", "too many messages: put out", 2)
	if peer.account != null:
		kick(peer.account, "[too_many_messages]", CLOSE_FLOOD, "[s_was_disconnected_too_many]")
	else:
		peer.close_after(CLOSE_FLOOD, "[too_many_messages]")

## The connection `peer` is closed: its player waits for them to come back.
func _dropped(peer: Peer) -> void:
	peers.erase(peer)
	var a := peer.account
	if a == null:
		return
	peer.account = null
	if a.peer != peer:
		return
	a.peer = null
	a.left_at = _now()
	# The others see the character lingering as gone from the game (Presence).
	Presence.lost(a.link.who, _now())
	a.linger = minf(a.linger, linger_of(a))
	if a.linger > 0.0:
		_say("%s (%d): connection lost, the character waits %d s" % [a.name, a.id, int(a.linger)])
		_note(a.id, "[s_lost_the_connection_the]", [a.name, int(a.linger)])
	else:
		_say("%s (%d): left on their own land" % [a.name, a.id])
		_note(a.id, "[s_left_the_server]", [a.name])

## Seconds the character of `a` stays in the world once they leave: none in their own
## or their team's land, else LINGER (decision on leaving, plan/design/territory-pvp.md).
func linger_of(a: Account) -> float:
	return 0.0 if session.territory.at_home(a.link.who) else LINGER

## The character of `a` leaves the world, kept as it left for the next save (on stop the
## snapshot has it already); the hosts are told `note` (none: "").
func _forget(a: Account, note := "") -> void:
	if not accounts.has(a.key):
		return
	if store != null and not stopping:
		# Its record as it is now goes into the next snapshot, written with the world
		# then: a thing moved between a chest and the bag is saved in one of them, never
		# both or neither; no save per leave (ServerStore.leave, audit NET-4).
		store.leave(a, keeps(a))
	accounts.erase(a.key)
	if a.peer != null:
		a.peer.account = null
		a.peer = null
	a.link.leave()
	_say("%s (%d): the character left the world" % [a.name, a.id])
	if note != "" and not stopping:
		_note(a.id, note, [a.name])

## Whether the world saves the record of `a` (ServerStore.save): not a bot's, nor one of
## a player new to the world who has been in it less than NEWCOMER_KEPT seconds and is
## in no team and has claimed no land (2026-11-27 audit NET-17); the one whose world it is, always.
func keeps(a: Account) -> bool:
	if a.bot:
		return false
	if a.came_at < 0.0 or _now() - a.came_at >= newcomer_kept or store != null and store.is_own(a.key):
		return true
	return session.teams.team_of(a.id) != 0 or session.territory.used(a.id) > 0

## Sends `bytes` to `peer`, with its seal's tag once it has one; false when it is not sent. A connection that cannot take it
## (its buffer full: a link too slow, or a peer that reads nothing) has lost a part of
## the world for good, so it is closed (CLOSE_SLOW) and its game joins again, which brings
## everything (2026-11-27 audit NET-1).
func _put(peer: Peer, bytes: PackedByteArray) -> bool:
	if peer.close_code != 0 and peer.close_in <= 0:
		return false
	var err := ERR_OUT_OF_MEMORY
	if peer.ws.get_current_outbound_buffered_amount() + bytes.size() + Seal.TAG <= peer.room:
		err = peer.ws.put_packet(bytes) if peer.seal == null else peer.seal.put(peer.ws, bytes)
	if err == OK:
		sent += bytes.size()
		if peer.account != null:
			peer.account.sent += bytes.size()
		return true
	if peer.close_code == 0:
		var a := peer.account
		flag(a, "slow", "the connection could not take a frame of %d bytes (%d waiting): closed" \
			% [bytes.size(), peer.ws.get_current_outbound_buffered_amount()], 1)
		if a != null:
			_say("%s (%d): connection too slow, closed" % [a.name, a.id])
		peer.close_now(CLOSE_SLOW, "[connection_too_slow]")
	return false

