extends RefCounted
## Duels by consent (queue 2ж item 8, decision 218): one challenges another standing near (the
## player's card, DUEL_ASK), the other accepts (DUEL_ANSWER); after COUNTDOWN seconds the two may
## hit each other whatever the server's PvP, teams or a newcomer's protection say (Fights.why_not
## asks `fighting`), and a blow of one at the other never takes the last unit of health: the one
## it would bring to it loses (Fights.strike asks `blow`). Nothing else changes for a duel: a
## third player hits a duellist only as PvP lets them, a beast or a fall still kills. The duel
## ends when one is beaten, gives up (DUEL_YIELD), runs farther than SLACK from where it began
## (the one farther away gives up), dies, leaves the world, or after LENGTH seconds (a draw).
## Then both get back the health they had at its start (if they have less): a friendly fight
## costs nothing. Its end is told to both and to the players near them (`ended`). Off on a
## server whose Rules.duels is false. A rule of the server: it takes the one acting as `who`
## and tells what changed by `changed`.

const Lang := preload("res://src/shared/content/lang.gd")
const Choices := preload("res://src/shared/game/player/choices.gd")

## The farthest one may challenge another (world units), and how far either may go from the
## duel's middle before they count as giving up.
const REACH := 12.0
const SLACK := 24.0
## Seconds a challenge waits for its answer; before one turned down may challenge the same
## player again; from the yes to the first blow; the most a duel lasts.
const ASK_TIME := 30.0
const DECLINE_WAIT := 20.0
const COUNTDOWN := 3.0
const LENGTH := 180.0
## Seconds between the reports of the other's health (DUEL) while nothing else changes.
const REPORT_EVERY := 1.0
## The health a beaten duellist keeps.
const LEAST := 1.0
## How far the end of a duel is heard (world units; as far as the chat, Server.CHAT_RANGE).
const HEARD := 30.0

## The duel or the challenges of players `ids` changed: their DUEL event is due.
signal changed(ids: Array)
## A duel of players `ids` ended as line `how` with `names` tells, at world point `at`: told to
## the other players within HEARD of it, as a line of the chat.
signal ended(how: String, names: Array, ids: Array, at: Vector3)
## A duel of player `id` ended for them: "won", "lost", "draw" (its time ran out) or "off" (broken off).
signal over(id: int, outcome: String)
## Player `id` fought a duel with another player to its end (not broken off, nor with a rival the server plays).
signal fought(id: int)

## The rivals the server plays (src/server/duel_bots.gd), the easiest first: their names, which each game puts into
## its own language (called).
const BOTS := Choices.DUEL_BOTS

## The rules (Rules.duels).
var rules
## The challenges waiting: challenged id → {challenger id: [challenger's name, until]}.
var asks := {}
## Who was turned down by whom lately: "asker:asked" → until (session seconds).
var declined := {}
## The duels going on, each under both ids (one Dictionary): {"ids": [a, b], "names": {id: name},
## "start": session seconds of the first blow, "until": of its end, "at": its middle (world point),
## "kept": {id: [health, golden health] at the start}, "told": the last report}.
var duels := {}
## The numbers of the rivals the server plays now: id → true.
var bots := {}


## Whether the server lets players duel.
func on() -> bool:
	return rules == null or bool(rules.duels)


## `who` challenges `other` (characters). Refused (false) when duels are off, either is dead or
## in a duel, `other` is `who`, out of REACH, or turned `who` down lately.
func ask(who, other, now: float) -> bool:
	if not on():
		who.nag("duel", "[duels_are_off_on_this_server]")
		return false
	if other == null or other == who or who.is_dead() or other.is_dead() or duels.has(who.id) or duels.has(other.id):
		return false
	if who.position.distance_to(other.position) > REACH:
		who.nag("duel", "[come_closer_to_challenge]")
		return false
	if float(declined.get("%d:%d" % [who.id, other.id], 0.0)) > now:
		who.nag("duel", Lang.line("[turned_down_your_duel]", [other.player_name]))
		return false
	var mine: Dictionary = asks.get(other.id, {})
	mine[who.id] = [str(who.player_name), now + ASK_TIME]
	asks[other.id] = mine
	changed.emit([who.id, other.id])
	return true


## `who` answers the challenge of player `from_id` (`from`, null when gone): `yes` starts the
## duel, its first blow COUNTDOWN seconds on.
func answer(who, from, from_id: int, yes: bool, now: float) -> bool:
	var mine: Dictionary = asks.get(who.id, {})
	if not mine.has(from_id) or float(mine[from_id][1]) < now:
		return false
	mine.erase(from_id)
	if mine.is_empty():
		asks.erase(who.id)
	if not yes:
		declined["%d:%d" % [from_id, who.id]] = now + DECLINE_WAIT
		if from != null:
			from.say(Lang.line("[declined_the_duel]", [who.player_name]))
		changed.emit([who.id, from_id])
		return true
	if not on() or from == null or from.is_dead() or who.is_dead() or duels.has(who.id) or duels.has(from_id) \
			or who.position.distance_to(from.position) > SLACK:
		changed.emit([who.id, from_id])
		return false
	var d := {"ids": [from_id, who.id], "names": {from_id: str(from.player_name), who.id: str(who.player_name)},
		"start": now + COUNTDOWN, "until": now + COUNTDOWN + LENGTH, "at": (from.position + who.position) * 0.5,
		"kept": {from_id: _health(from), who.id: _health(who)}, "told": now}
	duels[from_id] = d
	duels[who.id] = d
	# Their other challenges are void now: everyone in them is told.
	var told := [from_id, who.id]
	for id: int in [from_id, who.id]:
		told.append_array(asks.get(id, {}).keys())
		asks.erase(id)
		for to: int in asks.keys():
			if asks[to].erase(id):
				told.append(to)
			if asks[to].is_empty():
				asks.erase(to)
	changed.emit(told)
	return true


## `who` gives the duel up (the other wins), or takes their challenge back. Whether there was one.
func give_up(who, players: Array) -> bool:
	if duels.has(who.id):
		var d: Dictionary = duels[who.id]
		_end(d, players, "[s_gave_up_the_duel_to]", [who.player_name, d.names[_other(d, who.id)]], _other(d, who.id))
		return true
	var ids := [who.id]
	for to: int in asks.keys():
		if asks[to].erase(who.id):
			ids.append(to)
		if asks[to].is_empty():
			asks.erase(to)
	if ids.size() > 1:
		changed.emit(ids)
		return true
	return false


## Whether players `a` and `b` duel each other now (past the countdown).
func fighting(a: int, b: int, now: float) -> bool:
	var d: Dictionary = duels.get(a, {})
	return not d.is_empty() and _other(d, a) == b and now >= float(d.start)


## Whether players `a` and `b` are in one duel still counting down to its first blow.
func counting(a: int, b: int, now: float) -> bool:
	var d: Dictionary = duels.get(a, {})
	return not d.is_empty() and _other(d, a) == b and now < float(d.start)


## `name` of a duellist as it is read: a rival's of the server (BOTS) in the language in use, a player's as it is.
static func called(name: String) -> String:
	return Lang.t(name) if name in BOTS else name


## The duel of player `id` stood still for `seconds` (the game was paused): all its times come as much later.
func wait_out(id: int, seconds: float) -> void:
	var d: Dictionary = duels.get(id, {})
	if d.is_empty():
		return
	for k: String in ["start", "until", "told"]:
		d[k] = float(d[k]) + seconds
	changed.emit(d.ids)


## Whether player `id` is in a duel.
func in_duel(id: int) -> bool:
	return duels.has(id)


## The health a blow of `damage` by `who` takes from `other` in their duel: all of it, unless
## it would bring `other` to LEAST or below, which ends the duel, `who` the winner, and takes
## none (both get their health back at the end anyway).
func blow(who, other, damage: float, players: Array) -> float:
	var d: Dictionary = duels.get(who.id, {})
	if d.is_empty():
		return damage
	var v = other.vitals
	var left: float = float(v.health) + float(v.get("extra") if v.get("extra") != null else 0.0)
	d.told = -INF
	changed.emit(d.ids)
	if left - damage > LEAST:
		return damage
	_end(d, players, "[s_won_the_duel_against]", [who.player_name, other.player_name], who.id)
	return 0.0


## Every step: a challenge past its time goes; a duel with one dead or gone breaks off, one past
## its time is a draw, one with a duellist farther than SLACK from its middle is given up by
## them; while it goes on the other's health is reported every REPORT_EVERY seconds.
func step(players: Array, now: float) -> void:
	for to: int in asks.keys():
		var gone := []
		for from: int in asks[to]:
			if float(asks[to][from][1]) < now or _of(players, from) == null or _of(players, to) == null:
				gone.append(from)
		for from: int in gone:
			asks[to].erase(from)
		if asks[to].is_empty():
			asks.erase(to)
		if not gone.is_empty():
			changed.emit(gone + [to])
	for k: String in declined.keys():
		if float(declined[k]) < now:
			declined.erase(k)
	var seen := {}
	for id: int in duels.keys():
		var d: Dictionary = duels.get(id, {})
		if d.is_empty() or seen.has(d):
			continue
		seen[d] = true
		var a = _of(players, d.ids[0])
		var b = _of(players, d.ids[1])
		if a == null or b == null or a.is_dead() or b.is_dead():
			_end(d, players, "[the_duel_broke_off]", [])
			continue
		if now >= float(d.until):
			_end(d, players, "[the_duel_of_s_and_s_is_a_draw]", [a.player_name, b.player_name])
			continue
		var at: Vector3 = d.at
		var off_a: float = a.position.distance_to(at)
		var off_b: float = b.position.distance_to(at)
		if maxf(off_a, off_b) > SLACK:
			var ran = a if off_a >= off_b else b
			var stayed = b if ran == a else a
			_end(d, players, "[s_ran_from_the_duel_with]", [ran.player_name, stayed.player_name], stayed.id)
			continue
		if now - float(d.told) >= REPORT_EVERY:
			d.told = now
			changed.emit(d.ids)


## Player `who` leaves the world: their duel ends, their challenges go.
func forget(who, players: Array) -> void:
	if not (who.get("id") is int):
		return
	if duels.has(who.id):
		_end(duels[who.id], players, "[the_duel_broke_off]", [])
	give_up(who, players)
	if asks.erase(who.id):
		changed.emit([who.id])


## What player `id` is told of duels (Protocol.DUEL): [challenges waiting for them [[id, name]…],
## the duel ([] none: [other's id, other's name, seconds to its first blow (0 when it goes on),
## seconds left, the other's health and the most they can have (whole units)]), the player they
## challenged and wait for (0 none)].
func view(id: int, players: Array, now: float) -> Array:
	var waiting := []
	for from: int in asks.get(id, {}):
		waiting.append([from, asks[id][from][0]])
	waiting.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var asked := 0
	for to: int in asks:
		if asks[to].has(id):
			asked = to
	var d: Dictionary = duels.get(id, {})
	if d.is_empty():
		return [waiting, [], asked]
	var other := _other(d, id)
	var them = _of(players, other)
	var health := 0
	var most := 0
	if them != null:
		health = ceili(float(them.vitals.health) + float(them.vitals.get("extra") if them.vitals.get("extra") != null else 0.0))
		most = ceili(float(them.vitals.get("most") if them.vitals.get("most") != null else 100.0))
	return [waiting, [other, d.names[other], snappedf(maxf(0.0, float(d.start) - now), 0.1),
		snappedf(maxf(0.0, float(d.until) - maxf(now, float(d.start))), 0.1), health, most], asked]


## Ends duel `d`, won by player `winner` (0: a draw, or broken off when `names` is empty): both get
## back the health they had at its start (if they have less), each is told line `how` with
## `names` and how it ended for them (`over`), and so are the players near its middle (`ended`).
func _end(d: Dictionary, players: Array, how: String, names: Array, winner := 0) -> void:
	for id: int in d.ids:
		duels.erase(id)
		var p = _of(players, id)
		if p != null and not p.is_dead():
			_restore(p, d.kept[id])
	var line := Lang.line(how, names) if not names.is_empty() else how
	for id: int in d.ids:
		var p = _of(players, id)
		if p != null:
			p.say(line)
		var outcome := "off" if names.is_empty() else ("draw" if winner == 0 else ("won" if id == winner else "lost"))
		over.emit(id, outcome)
		if outcome != "off" and not d.ids.any(func(i: int) -> bool: return bots.has(i)):
			fought.emit(id)
	changed.emit(d.ids)
	if not names.is_empty():
		ended.emit(how, names, d.ids, d.at)


## The health and golden health of character `p`.
static func _health(p) -> Array:
	var v = p.vitals
	return [float(v.health), float(v.get("extra") if v.get("extra") != null else 0.0)]


## Character `p` gets back health `kept` ([health, golden]) where they have less (the golden
## health lasts only while its time does: Vitals.extra_time).
static func _restore(p, kept: Array) -> void:
	var v = p.vitals
	v.health = maxf(float(v.health), float(kept[0]))
	if v.get("extra") != null and float(v.get("extra_time")) > 0.0:
		v.extra = maxf(float(v.extra), float(kept[1]))


static func _other(d: Dictionary, id: int) -> int:
	return d.ids[1] if d.ids[0] == id else d.ids[0]


static func _of(players: Array, id: int) -> Variant:
	for p in players:
		if p.get("id") == id:
			return p
	return null
