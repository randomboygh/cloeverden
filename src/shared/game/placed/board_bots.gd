extends RefCounted
## The rivals at draughts and chess the server plays («Боты в настольных играх» of «Тестирование», the user's wish 2026-12-31 and
## 2027-01-01: only for one who may cheat here): who sits down to a board picks one of three, BoardParty.BOTS,
## in place of waiting for a player. A bot is only a seat of the party, its number telling which it is (BoardParty.level_of);
## it moves and answers an offer of a draw through BoardGames like anybody, a while after the board changed. It finds its move
## by BoardMind, which thinks a little in every frame (`think`, ServerRunner), and never knows more than the board.

const Party := preload("res://src/shared/game/people/board_party.gd")
const BoardMind := preload("res://src/shared/game/people/board_mind.gd")
const CardBots := preload("res://src/shared/game/placed/card_bots.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## By level: "deep" how many moves ahead it looks at chess and at draughts, "spread" how much worse than the best its move may be, in hundredths of
## a pawn, "slips" how often it makes any move at all, "secs" the longest it thinks.
const LEVELS := [
	{"deep": [1, 1], "spread": 70, "slips": 0.15, "secs": 3.0},
	{"deep": [2, 4], "spread": 25, "slips": 0.0, "secs": 4.0},
	{"deep": [5, 9], "spread": 8, "slips": 0.0, "secs": 7.0},
]
## The seconds a bot takes at the least before it moves or answers, from and to.
const WAITS := [1.0, 2.2]
## With a clock a bot gives a move no more than this part of what it has left.
const SHARE := 25.0
## A draw is taken by a bot that stands worse than this, or as good as even after so many moves.
const WORSE := -150
const EVEN := 40
const LONG_PARTY := 60

## What the bots have in mind, by [the thing's key, the place on it]: {"moves" and "offer" of the party it is about, "from" when it came
## to that, "at" when it may speak, "mind" its BoardMind (null while the other is to move), "done"}.
var _minds := {}
## By the same: what the bot's last move was worth to it.
var _worth := {}


## The side a bot plays in party `p`, -1 for none.
static func side(p: Dictionary) -> int:
	for s in Party.SEATS:
		if Party.level_of(p, s) >= 0:
			return s
	return -1


## What the bot of party `p` at `place` does now: [its seat (CardBots.Seat), "move", the move] or [.., "say", the word], [] while nothing.
func step(place: Array, p: Dictionary, now: float) -> Array:
	var s := side(p)
	if s < 0 or not Party.going(p):
		forget(place)
		return []
	var plays := Party.turn(p) == s
	var asked: bool = p.offer == 1 - s
	if not plays and not asked:
		_minds.erase(place)
		return []
	var level: Dictionary = LEVELS[Party.level_of(p, s)]
	var m: Dictionary = _minds.get(place, {})
	if m.get("moves") != p.moves or m.offer != p.offer:
		m = {"moves": p.moves, "offer": p.offer, "from": now, "at": now + Dice.between(WAITS[0], WAITS[1]), "mind": null, "done": false}
		if plays and not asked:
			m.mind = BoardMind.new(p.game, Party.position(p), level.deep[0 if p.game == "chess" else 1], level.spread)
		_minds[place] = m
	if now < m.at:
		return []
	var seat := CardBots.Seat.new(p.who[s])
	if asked:
		_minds.erase(place)
		var worth: int = _worth.get(place, 0)
		var agrees := worth < WORSE or absi(worth) <= EVEN and Party.moves(p).size() >= LONG_PARTY
		return [seat, "say", "draw" if agrees else "no_draw"]
	var secs: float = level.secs
	if p.mins > 0:
		secs = minf(secs, p.left[s] / SHARE)
	if not m.done and now - m.from < secs:
		return []
	# On a slow device it may not have looked at every move even once: it goes on until it has.
	var move: String = m.mind.choice()
	if move == "":
		return []
	if Dice.unit() < level.slips:
		var all: Array = Party.rules(p.game).legal(Party.position(p))
		move = all[Dice.below(all.size())]
	_worth[place] = m.mind.worth
	_minds.erase(place)
	return [seat, "move", move]


## The bots who have a move to find think for `usec` microseconds together.
func think(usec: int) -> void:
	for m: Dictionary in _minds.values():
		if m.mind != null and not m.done:
			var t := Time.get_ticks_usec()
			m.done = m.mind.think(usec)
			usec -= Time.get_ticks_usec() - t
			if usec <= 0:
				return


func forget(place: Array) -> void:
	_minds.erase(place)
	_worth.erase(place)
