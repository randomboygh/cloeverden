extends "res://src/server/requests_social.gd"
## The requests of one player, done by the rules of the session on the server's side
## (plan/architecture/server.md, Protocol): a request `[kind, seq, args]` is answered
## `[seq, value]` with what the rule returned. A request already answered (its `seq` not
## above the last) is answered as before and not done again: a message sent twice does
## one thing. The args are checked for their types before the rule sees them; a request
## that does not fit is answered null. Chests are named by the cell of the thing that
## holds them (Placed.at); a chest or a placed thing out of the hand's reach
## (WorldActions.within_hand) is as none, so a player moves things only where they
## stand (С6). Each request is done whole before the next of anyone, so a thing taken
## by two players at once goes to one. A line of chat (CHAT) is told on (`chatted`) to
## the server, which hands it to those near, a line to the team (TEAM_CHAT,
## `team_chatted`) to its members; the requests of teams go to the session's Teams;
## lines come no faster than CHAT_LINES in
## CHAT_WINDOW seconds. Over a socket and over the loop (`paced`) the work of the hands is paced as the
## client paces it: each request of PACED adds the seconds its swing takes, and one that
## comes while more than WORK_AHEAD seconds of them are still owed is refused (what a
## client claims or how fast it sends does not make work go faster). What looks wrong is
## told (`flagged`) for the server's log. The server makes one of these per player as
## they join; in single player LocalHost makes it.
## A chain of parts (each calls only itself and the parts before it; callers preload this one):
## requests_base (scripts, limits, fields, helpers) <- requests_hands (digging, gathering, the
## body) <- requests_things (placed things) <- requests_plans (build mode, farm) <- requests_bags
## (workshop, bags) <- requests_social (chat, teams, land, switches, mods) <- requests.


## Answers request `msg`: the reply message.
func handle(msg: Array) -> Array:
	if msg.size() != 3 or not msg[0] is String or not msg[1] is int or not msg[2] is Array:
		return Protocol.reply(-1, null)
	var seq: int = msg[1]
	if seq <= last_seq:
		return last_reply if seq == last_seq else Protocol.reply(seq, null)
	last_seq = seq
	last_reply = Protocol.reply(seq, _do(msg[0], msg[2]))
	return last_reply


## Does request `kind` with `args` by the rules; what the rule gave back. A bag or chest
## lying in the player's bag that the request opened (see _bag) gets its things back. A
## swing of the hands comes back shorter at the playtest pace of work (Character.haste). The
## dead may make only the requests of WHILE_DEAD.
func _do(kind: String, args: Array) -> Variant:
	_opened.clear()
	if who.is_dead() and not kind in WHILE_DEAD:
		# Not flagged: a request sent in the moment of dying is no cheat.
		return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	if kind in SPARING and _too_often():
		return false
	if Carries.busy(who):
		if kind in PARTS:
			session.carries.put_down(who, session.players, _now())
		elif kind in PACED or kind in HANDS:
			who.nag("carry", "[hands_are_full_of_another]" if who.carries != 0 else "[you_are_carried]")
			return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	if who.steed != 0:
		if kind in PARTS:
			session.riding.dismount(who)
		elif kind in PACED or kind in HANDS:
			who.nag("ride", "[get_off_the_horse_first]")
			return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	if not who.zip.is_empty():
		if kind in PARTS:
			session.zips.let_go(who)
		elif kind in PACED or kind in HANDS:
			who.nag("zip", "[hands_hold_the_rope]")
			return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	if who.guard != "":
		if kind in PARTS:
			session.guards.raise(who, false)
		elif kind in PACED or kind in HANDS:
			who.nag("guard", "[lower_the_shield_first]")
			return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	var timed := paced and kind in PACED
	if timed and _ahead() > WORK_AHEAD:
		flagged.emit("pace", "%s: %.1f s of work ahead" % [kind, _owed])
		return {} if kind in [Protocol.DIG, Protocol.PLACE, Protocol.FRONT, Protocol.SHOOT, Protocol.TEND, Protocol.MEND, Protocol.BURY] else false
	var tool_swing: float = who.tool().get("swing", WORK_STEP) if kind == Protocol.GATHER else WORK_STEP
	# Work of one's own ends one's help to another (Crews).
	if kind in PACED and session.crews.helps.has(who.id):
		session.crews.leave(who)
	var recorded := kind in RECORDED
	if recorded:
		history.begin()
	var out: Variant = _rule(kind, args)
	if recorded:
		history.end()
	if out == null:
		flagged.emit("malformed", kind)
	if out is Dictionary and out.has("crew"):
		_crewed(out)
	if out is Dictionary and out.has("swing") and who.haste != 1.0:
		out.swing /= who.haste
		if out.has("time"):
			out.time /= who.haste
	if timed:
		if out is Dictionary and out.has("swing"):
			_owed += maxf(0.0, float(out.swing))
		elif out is bool and out:
			_owed += tool_swing / maxf(1.0, who.haste)
	for k: int in _opened:
		who.inventory.close(k, _opened[k])
	_opened.clear()
	return out


## Swing `out` was work others may join (Crews.worked): it comes back as many times shorter
## as the group at it makes it faster; a tree felled breaks the group up.
func _crewed(out: Dictionary) -> void:
	var pace: float = session.crews.worked(who, out.crew, out.at, float(out.swing), _now(), session.players, float(out.get("taught", -1.0)))
	out.erase("crew")
	out.erase("taught")
	if pace > 1.0:
		out.swing /= pace
		out.time /= pace
	if out.get("felled", false):
		session.crews.finish(who.id)


## Whether one more request of SPARING now is one too many in SPARING_WINDOW; counts it
## when not.
func _too_often() -> bool:
	var now := _now()
	while not _sparing_times.is_empty() and now - _sparing_times[0] > SPARING_WINDOW:
		_sparing_times.pop_front()
	if _sparing_times.size() >= SPARING_TIMES:
		return true
	_sparing_times.append(now)
	return false


## The seconds of the hands' work still owed now (see `paced`).
func _ahead() -> float:
	var now := _now()
	if _owed_at >= 0.0:
		_owed = maxf(0.0, _owed - (now - _owed_at))
	_owed_at = now
	return _owed


## Does request `kind` with `args` by the rules; what the rule gave back.
func _rule(kind: String, args: Array) -> Variant:
	for rule: Callable in [_rule_hands, _rule_things, _rule_plans, _rule_bags, _rule_social]:
		var out: Variant = rule.call(kind, args)
		if out != null:
			return out
	return null
