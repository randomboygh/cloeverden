extends RefCounted
## The teams of a world (plan/design/territory-pvp.md, decision 50): a player is in
## one team at most; one joins by an invitation of a member, and leaves when they wish.
## The one who made the team leads it (`lead`): only they put a member out; when the
## lead leaves, the member longest in the team leads. A team of one is no team: when
## the last but one leaves, it is gone. Players are named by their number on the server
## (Player.id) and their name as they had it when last seen (`names`), so a team lists
## the members who are not in the world too. An invitation waits INVITE_TIME seconds.
## Kept in the world's save (to_dict, from_dict). Changes are told by `changed`: the
## numbers of the players whose team (or lack of one) is now different.

## Seconds an invitation waits for an answer.
const INVITE_TIME := 120.0
## Seconds after a player turned an invitation down before the same one may invite them
## again (an invitation reaches anyone in the world, the tab's list: no one is asked over
## and over).
const DECLINE_WAIT := 60.0
## Letters a team's name keeps at most.
const NAME_MAX := 24
## A call «Сюда» (call_here, queue 2ж item 5): seconds the teammates see it, how far from it
## (or from the one who called) a teammate is told of it, in world units (64 m: the bell is
## heard twice as far and its mark kept twice as long, `bell_reach`, `bell_call`), and seconds
## before the same player may call again (a new call takes the place of their last).
const CALL_TIME := 30.0
const CALL_REACH := 128.0
const CALL_GAP := 2.0
## The markers a player shares with their team (share): how many at most, the most letters
## of a name and of a picture's id, how many colours (Markers.COLORS on the client).
const SHARED_MAX := 64
const MARK_NAME_MAX := 20
const MARK_ICON_MAX := 16
const MARK_COLORS := 6
## The explored map passed to a teammate standing near (pass_map, backlog 2к item 7): how near the
## two must stand, in world units (12 cells), the most bytes of one piece (a square of the map,
## packed: MapShare on the client), and the bytes a player may pass a second, a budget that fills
## at MAP_RATE up to MAP_BURST (a map of hundreds of pieces goes over a minute or two, never at once).
const MAP_REACH := 6.0
const MAP_PIECE_MOST := 20 << 10
const MAP_RATE := 48 << 10
const MAP_BURST := 96 << 10

## The players whose team changed (they joined, left, were put out, a member came or
## went, the lead or the name changed).
signal changed(ids: Array)
## Player `to` was invited by player `from` named `from_name`.
signal invited(to: int, from: int, from_name: String)
## Player `id` now takes invitations only from one near them, or from anyone (near_only).
signal near_changed(id: int)
## Player `id` called their team to column `cell` (call_here).
signal called(id: int, cell: Vector2i)
## Player `from` passed player `to` piece `piece` of their explored map, its bytes `data` (pass_map).
signal map_passed(from: int, to: int, piece: Variant, data: PackedByteArray)

## The teams by number: {"name", "lead": player, "members": [players, the first come
## first]}.
var teams := {}
## The team of each player in one, by player.
var of := {}
## The last name of each player in a team, by player.
var names := {}
## The invitations waiting, by the player invited: {from player: when (seconds)}.
var invites := {}
## The invitations turned down lately, by the player who turned them down: {from player:
## when (seconds)}; not saved.
var declined := {}
## The players who take invitations only from one near them (set_near_only; the tab
## «Команда», queue 2ж item 3): {player: true}; kept in the save.
var near_only := {}
## When each player last left the world, in seconds of the system clock (Unix time; gone):
## {player: seconds}; kept in the save, for the tab «Команда»'s «был 2 ч назад» (queue 2ж
## item 4).
var last := {}
## The markers each player shows their team (share; the map's «Видна команде»): {player:
## [[x, z, colour, picture id, name]…]}; kept in the save, shown to the team while the
## player is in one, also while they are away.
var shared := {}
## When each player last called (call_here), in seconds of the session: {player: seconds};
## not saved.
var _called := {}
## What each player may still pass of their map (pass_map): {player: [bytes, when (seconds)]}; not saved.
var _map_budget := {}
var next_team := 1


## The team of player `id`, 0 for none.
func team_of(id: int) -> int:
	return int(of.get(id, 0))


## True when players `a` and `b` are in one team (a player is with themselves).
func together(a: int, b: int) -> bool:
	if a == b:
		return true
	var t := team_of(a)
	return t != 0 and t == team_of(b)


## The members of team `t`, the lead first then by when they came; [] for none.
func members(t: int) -> Array:
	var team: Dictionary = teams.get(t, {})
	return team.get("members", []).duplicate()


## Player `from` (named `from_name`) invites player `to` (named `to_name`): false when
## `to` is in a team already, is `from`, has this invitation waiting or turned one of
## `from`'s down less than DECLINE_WAIT seconds ago (declined_lately). A player in no
## team who invites makes a team when the other accepts.
func invite(from: int, from_name: String, to: int, now: float) -> bool:
	if from == to or team_of(to) != 0 or declined_lately(from, to, now):
		return false
	_expire(now)
	var waiting: Dictionary = invites.get(to, {})
	if waiting.has(from):
		return false
	waiting[from] = now
	invites[to] = waiting
	names[from] = from_name
	invited.emit(to, from, from_name)
	return true


## The players who invited `id` and wait for an answer: [[player, name]…].
func invites_of(id: int, now: float) -> Array:
	_expire(now)
	var out := []
	for from: int in invites.get(id, {}):
		out.append([from, str(names.get(from, ""))])
	return out


## The players `id` invited who have not answered yet: [[player, seconds left]…].
func sent_of(id: int, now: float) -> Array:
	_expire(now)
	var out := []
	for to: int in invites:
		if invites[to].has(id):
			out.append([to, maxf(0.0, INVITE_TIME - (now - float(invites[to][id])))])
	return out


## Player `id` (named `name`) accepts the invitation of player `from`: joins their team
## (made now if `from` has none, named after them, `from` leading). False when there is
## no such invitation, `from` left the world's teams meanwhile into another, or `id` is
## in a team.
func accept(id: int, name: String, from: int, now: float) -> bool:
	_expire(now)
	var waiting: Dictionary = invites.get(id, {})
	if not waiting.has(from) or team_of(id) != 0:
		return false
	invites.erase(id)
	names[id] = name
	var t := team_of(from)
	var told := []
	if t == 0:
		t = next_team
		next_team += 1
		teams[t] = {"name": "Team %s" % str(names.get(from, "")), "lead": from, "members": [from]}
		of[from] = t
	told = members(t)
	teams[t].members.append(id)
	of[id] = t
	told.append(id)
	changed.emit(told)
	return true


## True when player `to` turned an invitation of `from` down less than DECLINE_WAIT
## seconds before `now`.
func declined_lately(from: int, to: int, now: float) -> bool:
	var when: Variant = declined.get(to, {}).get(from)
	return when != null and now - float(when) < DECLINE_WAIT


## Player `id` turns down the invitation of `from` (all of them for `from` 0) at `now`
## (seconds; those who invited may not ask again for DECLINE_WAIT seconds).
func decline(id: int, from: int, now := 0.0) -> bool:
	var waiting: Dictionary = invites.get(id, {})
	# Those who invited learn it (their invitations sent, sent_of).
	var told: Array = waiting.keys() if from == 0 else ([from] if waiting.has(from) else [])
	var lately: Dictionary = declined.get(id, {})
	for f in lately.keys():
		if now - float(lately[f]) >= DECLINE_WAIT:
			lately.erase(f)
	for f: int in told:
		lately[f] = now
	if lately.is_empty():
		declined.erase(id)
	else:
		declined[id] = lately
	var done: bool
	if from == 0:
		done = invites.erase(id)
	else:
		done = waiting.erase(from)
		if waiting.is_empty():
			invites.erase(id)
	if not told.is_empty():
		# And the one who turned them down has them on their list no more.
		changed.emit(told + [id])
	return done


## Player `id` leaves their team; false when in none.
func leave(id: int) -> bool:
	var t := team_of(id)
	if t == 0:
		return false
	_out(t, id)
	return true


## The lead `by` puts member `id` out of the team; false when `by` does not lead or
## `id` is not in their team.
func kick(by: int, id: int) -> bool:
	var t := team_of(by)
	if t == 0 or by == id or teams[t].lead != by or team_of(id) != t:
		return false
	_out(t, id)
	return true


## The lead `by` names their team `name` (trimmed, cut to NAME_MAX); false when `by`
## does not lead or the name is empty.
func rename(by: int, name: String) -> bool:
	var t := team_of(by)
	var line := name.strip_edges().replace("\n", " ").left(NAME_MAX)
	if t == 0 or teams[t].lead != by or line == "":
		return false
	teams[t].name = line
	changed.emit(members(t))
	return true


## Player `id` takes invitations only from one near them (`on`), or from anyone in the
## world; true when it changed. The reach is the server's (Requests.TEAM_REACH).
func set_near_only(id: int, on: bool) -> bool:
	if near_only.has(id) == on:
		return false
	if on:
		near_only[id] = true
	else:
		near_only.erase(id)
	near_changed.emit(id)
	return true


## Player `id` is now named `name` (they came in under it): the teams list it so.
func seen(id: int, name: String) -> void:
	if team_of(id) != 0 and names.get(id) != name:
		names[id] = name
		changed.emit(members(team_of(id)))


## Player `id` left the world at `now` (seconds of the system clock).
func gone(id: int, now: float) -> void:
	last[id] = now


## Whole seconds since player `id` last left the world at `now`, -1 when not known.
func away(id: int, now: float) -> int:
	return maxi(0, int(now - float(last[id]))) if last.has(id) else -1


## Player `id` calls their team to column `cell` at `now` (seconds): only in a team, and
## not again within CALL_GAP; true when done (`called`; the server tells the teammates near,
## PlayerLink._on_called).
func call_here(id: int, cell: Vector2i, now: float) -> bool:
	if team_of(id) == 0 or now - float(_called.get(id, -CALL_GAP)) < CALL_GAP:
		return false
	_called[id] = now
	called.emit(id, cell)
	return true


## Player `id` passes piece `piece` of their explored map (`data`, its bytes as packed by the client)
## to teammate `to` at `now` (seconds): only within a team, at most MAP_PIECE_MOST bytes and within
## the budget of MAP_RATE a second; true when passed (`map_passed`; the server tells `to`,
## PlayerLink._on_map_passed). How near the two stand the server checks (Requests, MAP_REACH).
func pass_map(id: int, to: int, piece: Variant, data: PackedByteArray, now: float) -> bool:
	if id == to or team_of(id) == 0 or not together(id, to) or data.is_empty() or data.size() > MAP_PIECE_MOST:
		return false
	var b: Array = _map_budget.get(id, [float(MAP_BURST), now])
	var left := minf(float(MAP_BURST), float(b[0]) + (now - float(b[1])) * MAP_RATE)
	if left < data.size():
		_map_budget[id] = [left, now]
		return false
	_map_budget[id] = [left - data.size(), now]
	map_passed.emit(id, to, piece, data)
	return true


## Player `id` shows their team markers `list` ([[x, z, colour, picture id, name]…], the
## whole list each time; [] for none): entries that do not fit are left out, the rest
## cleaned and cut to SHARED_MAX; true when what is kept changed.
func share(id: int, list: Array) -> bool:
	var good := []
	for m: Variant in list:
		if good.size() >= SHARED_MAX:
			break
		var e := clean_mark(m)
		if not e.is_empty():
			good.append(e)
	if good == shared.get(id, []):
		return false
	if good.is_empty():
		shared.erase(id)
	else:
		shared[id] = good
	return true


## Marker `m` as `shared` keeps it, [] when it is not [int x, int z, int colour, String
## picture, String name] with x and z within the world's reach: the colour clamped, the picture
## id lower-case letters and "_" of MARK_ICON_MAX at most (else none), the name on one line of
## MARK_NAME_MAX letters.
static func clean_mark(m: Variant) -> Array:
	if not (m is Array and m.size() == 5 and m[0] is int and m[1] is int and m[2] is int \
			and m[3] is String and m[4] is String):
		return []
	if absi(m[0]) > 1 << 24 or absi(m[1]) > 1 << 24:
		return []
	var icon: String = m[3]
	if icon.length() > MARK_ICON_MAX or not icon.is_valid_ascii_identifier() or icon.to_lower() != icon:
		icon = ""
	var name := ""
	for ch in (m[4] as String).left(MARK_NAME_MAX * 2):
		name += ch if ch.unicode_at(0) >= 32 and ch.unicode_at(0) != 127 else " "
	return [m[0], m[1], clampi(m[2], 0, MARK_COLORS - 1), icon, name.strip_edges().left(MARK_NAME_MAX)]


## The markers the team of player `id` shows them, theirs left out: [[owner, owner's name,
## x, z, colour, picture id, name]…] by owner ([] in no team).
func shared_for(id: int) -> Array:
	var out := []
	var t := team_of(id)
	if t == 0:
		return out
	for m: int in teams[t].members:
		if m == id or not shared.has(m):
			continue
		for e: Array in shared[m]:
			out.append([m, str(names.get(m, ""))] + e)
	return out


## What player `id` is told of their team: {"id": team, "name", "lead", "members":
## [[player, name]…]} or {} when in none.
func view(id: int) -> Dictionary:
	var t := team_of(id)
	if t == 0:
		return {}
	var out := []
	for m: int in teams[t].members:
		out.append([m, str(names.get(m, ""))])
	return {"id": t, "name": teams[t].name, "lead": teams[t].lead, "members": out}


func to_dict() -> Dictionary:
	var list := []
	for t: int in teams:
		list.append({"id": t, "name": teams[t].name, "lead": teams[t].lead, "members": teams[t].members.duplicate()})
	var named := {}
	for id: int in names:
		named[str(id)] = names[id]
	return {"teams": list, "names": named, "next": next_team, "near_only": near_only.keys(),
		"last": last.keys().map(func(id: int) -> Array: return [id, last[id]]),
		"shared": shared.keys().map(func(id: int) -> Array: return [id, shared[id]])}


func from_dict(d: Dictionary) -> void:
	teams.clear()
	of.clear()
	names.clear()
	invites.clear()
	declined.clear()
	near_only.clear()
	last.clear()
	shared.clear()
	_called.clear()
	for e in d.shared if d.get("shared") is Array else []:
		if e is Array and e.size() == 2 and e[1] is Array:
			# JSON gives numbers back as floats.
			share(int(e[0]), (e[1] as Array).map(func(m: Variant) -> Variant:
				return [int(m[0]), int(m[1]), int(m[2]), m[3], m[4]] if m is Array and m.size() == 5 \
					and (m[0] is float or m[0] is int) and (m[1] is float or m[1] is int) and (m[2] is float or m[2] is int) else m))
	for id in d.near_only if d.get("near_only") is Array else []:
		near_only[int(id)] = true
	for e in d.last if d.get("last") is Array else []:
		if e is Array and e.size() == 2 and (e[1] is float or e[1] is int):
			last[int(e[0])] = float(e[1])
	next_team = int(d.get("next", 1))
	for e in d.teams if d.get("teams") is Array else []:
		if not e is Dictionary:
			continue
		var t := int(e.get("id", 0))
		var list := []
		for m in e.members if e.get("members") is Array else []:
			if not of.has(int(m)):
				list.append(int(m))
		if t <= 0 or list.size() < 2:
			continue
		var lead := int(e.get("lead", list[0]))
		if not list.has(lead):
			lead = list[0]
		teams[t] = {"name": str(e.get("name", "")), "lead": lead, "members": list}
		for m: int in list:
			of[m] = t
		next_team = maxi(next_team, t + 1)
	var named: Dictionary = d.get("names", {})
	for k in named:
		names[int(k)] = str(named[k])
	# One told of their team before the save was read (single player joins first) hears it now, as of the land.
	changed.emit(of.keys())


## Member `id` goes out of team `t`; the lead passes on, and a team left with one is gone.
func _out(t: int, id: int) -> void:
	var team: Dictionary = teams[t]
	var told: Array = team.members.duplicate()
	team.members.erase(id)
	of.erase(id)
	if team.members.size() < 2:
		for m: int in team.members:
			of.erase(m)
		teams.erase(t)
	elif team.lead == id:
		team.lead = team.members[0]
	changed.emit(told)


## Drops the invitations older than INVITE_TIME.
func _expire(now: float) -> void:
	for to: int in invites.keys():
		var waiting: Dictionary = invites[to]
		for from: int in waiting.keys():
			if now - float(waiting[from]) > INVITE_TIME:
				waiting.erase(from)
		if waiting.is_empty():
			invites.erase(to)
