extends RefCounted
## One player carries another on their back (the user's ask, 2026-12-23). One of the player's own team is taken up at
## once; anybody else is asked first (CARRY_ASK, the player's card) and answers (CARRY_ANSWER). The one who carries goes
## slower, the stronger the faster (Character.carry_pace), and may jump; neither works with their hands (HANDS, refused by
## Requests). The one carried is where the carrier is (Character.carry_to), whatever their game says. Either ends it
## (CARRY_DOWN): the carrier by the action button, the other by a jump or a step. It ends by itself when either dies,
## leaves, falls asleep, swims, sits in a vessel or fights a duel, and when they are parted by a leap (a teleport). Not
## kept in the save. A rule of the server: it takes the one acting as `who` and tells what changed by `changed`.

const Lang := preload("res://src/shared/content/lang.gd")

## The farthest one may take another up from (world units), and how far the two may be apart before it ends.
const REACH := 3.0
const PARTED := 4.0
## Seconds an asking waits for its answer; before one who said no, or got off, may be asked or taken again by the same one.
const ASK_TIME := 30.0
const DECLINE_WAIT := 20.0
const OFF_WAIT := 3.0

## What players `ids` are told of it changed: their CARRY event is due.
signal changed(ids: Array)

## The teams (Teams) and the duels (Duels); each null for none.
var teams
var duels
## The askings waiting: asked id -> {asker id: [asker's name, until]}.
var asks := {}
## Who may not take whom up for now: "carrier:other" -> until (session seconds).
var waits := {}
## Who carries whom: carried id -> carrier id.
var pairs := {}


## `who` takes `other` on their back: at once in one team, else asks them. False when it cannot be.
func ask(who, other, now: float) -> bool:
	if other == null or other == who or not fit(who) or pairs.has(other.id):
		return false
	if who.position.distance_to(other.position) > REACH:
		who.nag("carry", "[come_closer_to_carry]")
		return false
	if not fit(other):
		who.nag("carry", Lang.line("[cannot_be_carried_now]", [other.player_name]))
		return false
	if float(waits.get("%d:%d" % [who.id, other.id], 0.0)) > now:
		who.nag("carry", Lang.line("[does_not_want_to_be_carried]", [other.player_name]))
		return false
	if teams != null and teams.together(who.id, other.id):
		_take_up(who, other)
		return true
	var mine: Dictionary = asks.get(other.id, {})
	mine[who.id] = [str(who.player_name), now + ASK_TIME]
	asks[other.id] = mine
	changed.emit([who.id, other.id])
	return true


## `who` answers the asking of player `from_id` (`from`, null when gone): `yes` and they are on their back.
func answer(who, from, from_id: int, yes: bool, now: float) -> bool:
	var mine: Dictionary = asks.get(who.id, {})
	if not mine.has(from_id) or float(mine[from_id][1]) < now:
		return false
	_drop_ask(who.id, from_id)
	changed.emit([who.id, from_id])
	if not yes:
		waits["%d:%d" % [from_id, who.id]] = now + DECLINE_WAIT
		if from != null:
			from.say(Lang.line("[does_not_want_to_be_carried]", [who.player_name]))
		return true
	if from == null or not fit(from) or not fit(who):
		return false
	if who.position.distance_to(from.position) > REACH:
		who.nag("carry", "[come_closer_to_carry]")
		return false
	_take_up(from, who)
	return true


## `who` puts down the one they carry, or gets off the one who carries them. Whether there was one.
func put_down(who, players: Array, now: float) -> bool:
	var rider: int = who.id if pairs.has(who.id) else who.carries
	if not pairs.has(rider):
		return false
	if rider == who.id:
		waits["%d:%d" % [pairs[rider], rider]] = now + OFF_WAIT
	_end(rider, players)
	return true


## Whether `who` carries another or is carried.
static func busy(who) -> bool:
	return who.carried_by != 0 or who.carries != 0


## Whether `who` can carry or be carried now.
func fit(who) -> bool:
	return not busy(who) and _able(who)


func _able(who) -> bool:
	return not who.is_dead() and not who.asleep() and who.vessel == 0 and who.riding == "" and who.steed == 0 \
		and not (who.body != null and who.body.swimming) and not (duels != null and duels.in_duel(who.id))


## Every step: the askings past their time go, a pair that can no longer be is parted, and each one carried goes where
## the carrier is.
func step(players: Array, now: float) -> void:
	for to: int in asks.keys():
		for from: int in asks[to].keys():
			if float(asks[to][from][1]) < now or _of(players, from) == null or _of(players, to) == null:
				_drop_ask(to, from)
				changed.emit([to, from])
	for k: String in waits.keys():
		if float(waits[k]) < now:
			waits.erase(k)
	for rider: int in pairs.keys():
		var a = _of(players, pairs[rider])
		var b = _of(players, rider)
		if a == null or b == null or not _able(a) or not _able(b) or a.position.distance_to(b.position) > PARTED:
			_end(rider, players)
		else:
			b.carry_to(a.position)


## Player `who` leaves the world: nobody carries them, nor they anybody, and their askings go.
func forget(who, players: Array) -> void:
	if not (who.get("id") is int):
		return
	put_down(who, players, 0.0)
	var told := []
	for to: int in asks.keys():
		if to == who.id:
			told.append_array(asks[to].keys())
			asks.erase(to)
		elif asks[to].has(who.id):
			_drop_ask(to, who.id)
			told.append(to)
	if not told.is_empty():
		changed.emit(told)


## What player `id` is told (Protocol.CARRY): [askings waiting for them [[id, name]…], who carries them (0 nobody),
## that one's name, whom they carry (0 nobody)].
func view(id: int, players: Array) -> Array:
	var waiting := []
	for from: int in asks.get(id, {}):
		waiting.append([from, asks[id][from][0]])
	waiting.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var me = _of(players, id)
	if me == null:
		return [waiting, 0, "", 0]
	var by = _of(players, me.carried_by) if me.carried_by != 0 else null
	return [waiting, me.carried_by, str(by.player_name) if by != null else "", me.carries]


func _take_up(who, other) -> void:
	pairs[other.id] = who.id
	who.carries = other.id
	other.carried_by = who.id
	other.carry_to(who.position)
	# Nobody else's asking to either stands any more.
	var told := [who.id, other.id]
	for id: int in [who.id, other.id]:
		told.append_array(asks.get(id, {}).keys())
		asks.erase(id)
		for to: int in asks.keys():
			if asks[to].has(id):
				_drop_ask(to, id)
				told.append(to)
	changed.emit(told)


## Player `rider` is carried no more: they stand where they were carried to.
func _end(rider: int, players: Array) -> void:
	var carrier: int = pairs[rider]
	pairs.erase(rider)
	var a = _of(players, carrier)
	var b = _of(players, rider)
	if a != null:
		a.carries = 0
	if b != null:
		b.carried_by = 0
		b.let_down()
	changed.emit([carrier, rider])


func _drop_ask(to: int, from: int) -> void:
	asks[to].erase(from)
	if asks[to].is_empty():
		asks.erase(to)


static func _of(players: Array, id: int) -> Variant:
	for p in players:
		if p.get("id") == id:
			return p
	return null
