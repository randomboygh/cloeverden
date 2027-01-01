extends RefCounted
## Draughts and chess on a board set down (backlog 2аг item 12): a game table (an item with `board_game` and a `prop`)
## or a board standing on a common table (`board_game` with `on_table`). Two players near it play a party (BoardParty),
## kept in the thing's record, so it is saved, goes with the table and is seen by everyone near. Anyone who can reach the
## board may sit down to it, on anyone's land; the rules of the games are asked here, on the server. A rule of the server:
## it takes the one acting as `who`, and every change sets the thing down anew (Placed.set_party), so all copies hear of it.

const Party := preload("res://src/shared/game/people/board_party.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardBots := preload("res://src/shared/game/placed/board_bots.gd")
const Items := preload("res://src/shared/content/items.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## The game days without a move after which anybody may close a party.
const STALE := 3.0
## For a rival: whoever comes, no bot.
const ANYBODY := -1
## The microseconds a frame the bots think in, all together.
const THINK_US := 3000
## Which side one asks for on beginning: light, dark or whichever falls.
const ANY_SIDE := 2
## What a player may say at the board (`say`).
const SAYS := ["resign", "draw", "no_draw", "close"]

var placed
var clock
var bots := BoardBots.new()
## Things that hold a party with a clock or a bot, by their key: looked at each step (`step`).
var _watched := {}


func _day() -> float:
	return clock.now() if clock != null else 0.0


## The party at place `slot` of thing `e`, {} for none.
static func party_at(e: Dictionary, slot: int) -> Dictionary:
	var list: Array = e.get("parties", [])
	return list[slot] if slot >= 0 and slot < list.size() else {}


## The party of a board at place `slot` of `e`, {} for none and for one of cards (CardGames), which a table may hold there too.
static func _board_party(e: Dictionary, slot: int) -> Dictionary:
	var p := party_at(e, slot)
	return p if p.get("game") in Party.GAMES else {}


## `who` sits down to the board at place `slot` of `e` and waits for a rival: `game` one of BoardParty.GAMES, `mins` of
## BoardParty.MINUTES, `side` 0, 1 or ANY_SIDE. With `level` a place in BoardParty.BOTS that bot sits down at once. Not while a party stands there.
func begin(who, e: Dictionary, slot: int, game: String, mins: int, side: int, now: float, level := ANYBODY) -> bool:
	if level < ANYBODY or level >= Party.BOTS.size():
		return false
	if not Placed.is_board(e, slot) or not game in Party.GAMES or not mins in Party.MINUTES or side < 0 or side > ANY_SIDE:
		return false
	var p := party_at(e, slot)
	if not p.is_empty() and p.end == "":
		who.nag("board", "[board_is_taken]")
		return false
	if side == ANY_SIDE:
		side = Dice.below(2)
	p = Party.begin(game, mins, side, who.id, who.player_name, now, _day())
	if level != ANYBODY:
		p.who[1 - side] = Party.BOT_ID + level
		p.names[1 - side] = Party.BOTS[level]
	bots.forget([e.key, slot])
	placed.set_party(e, slot, p)
	return true


## `who` takes the empty seat of the party at place `slot` of `e`.
func join(who, e: Dictionary, slot: int, now: float) -> bool:
	var p := _board_party(e, slot)
	if not Party.waiting(p) or Party.side_of(p, who.id) >= 0:
		return false
	p = p.duplicate(true)
	var seat: int = p.who.find(Party.EMPTY)
	p.who[seat] = who.id
	p.names[seat] = str(who.player_name).left(Party.NAME_LONG)
	p.at = now
	p.day = _day()
	placed.set_party(e, slot, p)
	return true


## `who` makes `move` as the move number `n` (from 0) of the party at place `slot` of `e`: theirs to make, and allowed.
func move(who, e: Dictionary, slot: int, n: int, made: String, now: float) -> bool:
	var p := _board_party(e, slot)
	var side := Party.side_of(p, who.id)
	if side < 0 or not Party.going(p) or Party.turn(p) != side or Party.moves(p).size() != n:
		return false
	if Party.ticks(p) and Party.left(p, side, now) <= 0.0:
		_flag(e, slot, p, side)
		return false
	var r = Party.rules(p.game)
	var s := Party.position(p)
	if not made in r.legal(s):
		return false
	p = p.duplicate(true)
	p.left[side] = Party.left(p, side, now)
	p.said += (" " if p.said != "" else "") + r.written(s, made)
	p.moves += (" " if p.moves != "" else "") + made
	p.at = now
	p.run = Party.RUN
	p.day = _day()
	# An offer of a draw answered by a move is turned down; one's own stands till the other has moved.
	if p.offer == 1 - side:
		p.offer = -1
	var over: Array = r.ended(Party.position(p))
	if over.is_empty() and n + 1 >= Party.MOST_MOVES:
		over = [-1, "long"]
	if not over.is_empty():
		p.won = over[0]
		p.end = over[1]
	placed.set_party(e, slot, p)
	return true


## `who` says `what` (one of SAYS) at the board: gives up, offers a draw or takes the one offered, turns it down, or
## closes the party: one still waiting for a rival by the one who began it, any left alone for STALE days by anybody.
func say(who, e: Dictionary, slot: int, what: String) -> bool:
	var p := _board_party(e, slot)
	if p.is_empty() or p.end != "" or not what in SAYS:
		return false
	var side := Party.side_of(p, who.id)
	if what == "close":
		if not may_close(p, side, _day()):
			return false
		placed.set_party(e, slot, {} if Party.moves(p).is_empty() else p.merged({"end": "closed", "won": -1, "offer": -1}, true))
		return true
	if side < 0 or not Party.going(p):
		return false
	match what:
		"resign":
			p = p.merged({"end": "resign", "won": 1 - side, "offer": -1}, true)
		"draw":
			if p.offer == side:
				return false
			p = p.merged({"end": "agreed", "won": -1, "offer": -1} if p.offer == 1 - side else {"offer": side}, true)
		"no_draw":
			if p.offer != 1 - side:
				return false
			p = p.merged({"offer": -1}, true)
	placed.set_party(e, slot, p)
	return true


## Whether one of side `side` (-1 a looker-on) may close party `p` on game day `day`.
static func may_close(p: Dictionary, side: int, day: float) -> bool:
	return p.end == "" and (side >= 0 and Party.waiting(p) or day - p.day >= STALE)


## Thing `e` came into the world (Placed.added): one with a clock or a bot is looked at from now on.
func note(e: Dictionary) -> void:
	if e.get("parties", []).any(func(p: Dictionary) -> bool: return _is_watched(p)):
		_watched[e.key] = true


static func _is_watched(p: Dictionary) -> bool:
	return p.get("end") == "" and p.has("mins") and (p.mins > 0 or BoardBots.side(p) >= 0)


## The bots think for a part of this frame (ServerRunner).
func think() -> void:
	bots.think(THINK_US)


## The bots move and answer; whose time is out has lost; a clock of an earlier run of the server goes on from where it stood.
func step(now: float) -> void:
	for key: Vector3i in _watched.keys():
		var e: Dictionary = placed.by_key(key)
		var on := false
		for slot in e.get("parties", []).size():
			var p := party_at(e, slot)
			if not _is_watched(p):
				continue
			on = true
			if p.mins > 0 and p.run != Party.RUN:
				placed.set_party(e, slot, p.merged({"at": now, "run": Party.RUN}, true))
				break
			var side := Party.turn(p)
			if Party.ticks(p) and Party.left(p, side, now) <= 0.0:
				_flag(e, slot, p, side)
				break
			var does := bots.step([key, slot], p, now)
			if not does.is_empty():
				var done := say(does[0], e, slot, does[2]) if does[1] == "say" else move(does[0], e, slot, Party.moves(p).size(), does[2], now)
				if not done:
					Journal.warn("game", "a bot at a board was refused: %s" % [does.slice(1)])
				break
		if not on:
			_watched.erase(key)


## Side `side` of party `p` ran out of time: the other won, unless it has nothing left to win with.
func _flag(e: Dictionary, slot: int, p: Dictionary, side: int) -> void:
	var wins: bool = Party.rules(p.game).can_win(Party.position(p), 1 - side)
	p = p.merged({"end": "time", "won": 1 - side if wins else -1, "offer": -1}, true)
	p.left = p.left.duplicate()
	p.left[side] = 0.0
	placed.set_party(e, slot, p)
