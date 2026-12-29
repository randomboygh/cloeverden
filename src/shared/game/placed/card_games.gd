extends RefCounted
## Card games at a table for them (an item with `card_game` and a `prop`) or round a pack laid on a common table (`card_game`
## with `on_table`): two to six players, the party (CardParty) kept in the thing's record as the board games' is (BoardGames).
## The hands and the deck lie in its `hidden`, which only the save and this server know: Placed.told leaves it out, and each
## player asks for their own cards (`hand`). Anyone in reach may sit down, on anyone's land, till the party begins. A rule of
## the server: it takes the one acting as `who`, and every change sets the thing down anew (Placed.set_party).

const Party := preload("res://src/shared/game/people/card_party.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")

## The seconds one whose time ran out last has for a move, till they make one themself.
const IDLE_SECS := 5.0
## What a player may do at the table (`act`).
const ACTS := ["start", "leave", "again", "close", "throw", "beat", "pass", "take", "done"]

var placed
var clock
## The players in the world (Session.players).
var players: Array = []
## Things with a party that goes on, by their key: looked at each step (`step`).
var _watched := {}


func _day() -> float:
	return clock.now() if clock != null else 0.0


## `who` sits down to a new party at place `slot` of `e` and waits for others. Not while one stands there.
func begin(who, e: Dictionary, slot: int, game: String, rule: String, secs: int, now: float) -> bool:
	if not Placed.is_card_place(e, slot) or not game in Party.GAMES or not rule in Party.RULES[game] or not secs in Party.SECS:
		return false
	var was := BoardGames.party_at(e, slot)
	if not was.is_empty() and was.stage != "over":
		who.nag("board", "[board_is_taken]")
		return false
	var p := Party.begin(game, rule, secs, who.id, str(who.player_name), now, _day())
	p.fool = was.get("fool", 0)
	p.n = int(was.get("n", 0)) + 1
	placed.set_party(e, slot, p)
	return true


## `who` takes a free seat of the party that waits at place `slot` of `e`.
func join(who, e: Dictionary, slot: int, now: float) -> bool:
	var p := _party(e, slot)
	if not Party.waiting(p) or Party.seat_of(p, who.id) >= 0 or p.who.size() >= Party.SEATS:
		return false
	p.who.append(who.id)
	p.names.append(str(who.player_name).left(Party.NAME_LONG))
	_put(e, slot, p, now)
	return true


## The cards of `who` at place `slot` of `e`: [the number their hand goes by (`drawn`), the cards]; [] for none.
func hand(who, e: Dictionary, slot: int) -> Array:
	var p := _party(e, slot)
	var s := Party.seat_of(p, who.id)
	return [p.drawn[s], p.hidden.hands[s]] if s >= 0 and p.has("hidden") else []


## `who` does `what` (one of ACTS) in the party at place `slot` of `e`, seen by them after its change number `n`: with their
## card `card`, on card `on` of the table where it takes one.
func act(who, e: Dictionary, slot: int, n: int, what: String, card: int, on: int, now: float) -> bool:
	var p := _party(e, slot)
	if p.is_empty() or not what in ACTS:
		return false
	var s := Party.seat_of(p, who.id)
	if what == "close":
		if not may_close(p, _day()):
			return false
		placed.set_party(e, slot, {})
		return true
	if s < 0:
		return false
	if what == "again":
		return p.stage == "over" and begin(who, e, slot, p.game, p.rule, p.secs, now)
	if p.stage == "seats":
		return _at_seats(e, slot, p, s, what, now)
	if p.stage != "play" or not p.has("hidden"):
		return false
	var waited: Array = Durak.waits(p)
	var ok := false
	match what:
		"leave":
			ok = Durak.leave(p, s)
		"throw":
			ok = Durak.throw(p, s, card)
		"beat":
			ok = Durak.beat(p, s, on, card)
		"pass":
			ok = Durak.pass_on(p, s, card)
		"take":
			ok = Durak.take(p, s)
		"done":
			# Said of the table as it was seen: another card may have come since.
			ok = n == p.n and Durak.done(p, s)
	if not ok:
		return false
	p.idle[s] = false
	# One of several who throws no more leaves the others the time they had.
	var same: bool = what == "done" and Durak.waits(p).all(func(t: int) -> bool: return t in waited) and not Durak.waits(p).is_empty() and not p.table.is_empty()
	_put(e, slot, p, p.at if same else now)
	return true


func _at_seats(e: Dictionary, slot: int, p: Dictionary, s: int, what: String, now: float) -> bool:
	match what:
		"start":
			# Who sat down and is in the world no more does not play.
			for t in range(p.who.size() - 1, -1, -1):
				if not players.any(func(one) -> bool: return one.id == p.who[t]):
					_unseat(p, t)
			if p.who.size() >= Party.LEAST:
				Durak.deal(p)
			elif not p.who.is_empty():
				_put(e, slot, p, now)
				return false
		"leave":
			_unseat(p, s)
		_:
			return false
	if p.who.is_empty():
		placed.set_party(e, slot, {})
	else:
		_put(e, slot, p, now)
	return true


static func _unseat(p: Dictionary, s: int) -> void:
	p.who.remove_at(s)
	p.names.remove_at(s)


## Whether anybody may close party `p` on game day `day`: one left alone for BoardGames.STALE days.
static func may_close(p: Dictionary, day: float) -> bool:
	return p.stage != "over" and day - p.day >= BoardGames.STALE


## The seconds left at `now` of the server's clock of run `run` to those party `p` waits for, -1.0 without a clock.
static func left(p: Dictionary, now: float, run := BoardParty.RUN) -> float:
	if not Party.going(p) or p.secs == 0:
		return -1.0
	var waited: Array = Durak.waits(p)
	var secs: float = IDLE_SECS if waited.all(func(s: int) -> bool: return p.idle[s]) else float(p.secs)
	return clampf(secs - (now - p.at if p.run == run else 0.0), 0.0, secs)


## A copy of the party of cards at place `slot` of `e` to change, {} for none.
func _party(e: Dictionary, slot: int) -> Dictionary:
	return BoardGames.party_at(e, slot).duplicate(true) if Placed.is_card_place(e, slot) else {}


func _put(e: Dictionary, slot: int, p: Dictionary, at: float) -> void:
	p.n += 1
	p.at = at
	p.run = BoardParty.RUN
	p.day = _day()
	placed.set_party(e, slot, p)


## Thing `e` came into the world (Placed.added): one with a party that goes on is looked at from now on.
func note(e: Dictionary) -> void:
	for slot in e.get("parties", []).size():
		if Placed.is_card_place(e, slot) and Party.going(e.parties[slot]):
			_watched[e.key] = true


## Whose time is out moves as it must (DurakRules.time_out); a clock of an earlier run of the server begins anew, and a party
## whose cards nobody knows (a record that came without them) is taken off the table.
func step(now: float) -> void:
	for key: Vector3i in _watched.keys():
		var e: Dictionary = placed.by_key(key)
		var on := false
		for slot in e.get("parties", []).size():
			var seen := BoardGames.party_at(e, slot)
			if not Placed.is_card_place(e, slot) or not Party.going(seen):
				continue
			on = true
			if not seen.has("hidden"):
				placed.set_party(e, slot, {})
				break
			if seen.secs == 0:
				continue
			if seen.run != BoardParty.RUN:
				placed.set_party(e, slot, seen.merged({"at": now, "run": BoardParty.RUN}, true))
				break
			if left(seen, now) <= 0.0:
				var p: Dictionary = seen.duplicate(true)
				Durak.time_out(p)
				var day: float = p.day
				_put(e, slot, p, now)
				# Nobody was there: the day of the last act stays, so that the party may be closed.
				placed.by_key(key).parties[slot].day = day
				break
		if not on:
			_watched.erase(key)
