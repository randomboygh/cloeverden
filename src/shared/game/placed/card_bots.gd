extends RefCounted
## The players of cards the server plays («Боты за карточным столом» of «Тестирование», Protocol.CARD_BOT; the user's wish
## 2026-12-30): one who may cheat here calls them to the table they sit at, to durak and to poker, and may so play alone. A bot is
## only a seat of the party, its number from CardParty.BOT_ID up; it says its word through CardGames.act like anybody, a while
## after the table changed. It knows what a player at its seat does: the open part of the party and its own hand (`choose`). Its
## chips come from nowhere and go nowhere, so branches are won from bots: that is why only those who may cheat call them. Where
## no player is left at the table, the party is taken off it (CardGames).

const Party := preload("res://src/shared/game/people/card_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## The seconds a bot thinks, the least and the most.
const THINKS := [1.0, 2.4]
## The deals a hand of poker is tried on while its bot thinks, one a step: what they come to is how good it is.
const TRIES := 60
## Durak: the cards left in the deck over which a bot spares its trumps, and the rank from which it does not throw in more.
const SPARES := 6
const HIGH := 9


## One who acts at the table for a bot, as CardGames asks of a player.
class Seat:
	extends RefCounted
	var id := 0
	var player_name := ""

	func _init(number: int) -> void:
		id = number

	func nag(_about: String, _text: String) -> void:
		pass


## What the bots of a table have in mind, by [its key, the place on it]: {"n" the change they saw last, "at" when the next of them
## speaks, "seat" which, "tries", "wins" of its hand}.
var _minds := {}


## A number and a name for one more bot of party `p`.
static func one_more(p: Dictionary) -> Array:
	var names := Party.BOTS.filter(func(b: String) -> bool: return not b in p.names)
	var id := Party.BOT_ID + Dice.below(Party.BOTS_MOST)
	while id in p.who:
		id = Party.BOT_ID + Dice.below(Party.BOTS_MOST)
	return [id, names[Dice.below(names.size())]]


## The next bot party `p` at `place` waits for speaks once it has thought: [its Seat, what it says, the card or the bet, the card on the table],
## [] while nobody does.
func step(place: Array, p: Dictionary, now: float) -> Array:
	var waited: Array = (Poker if p.game == "poker" else Durak).waits(p).filter(func(s: int) -> bool: return Party.is_bot(p.who[s]))
	if waited.is_empty():
		_minds.erase(place)
		return []
	var mind: Dictionary = _minds.get(place, {})
	if mind.get("n") != p.n or not mind.seat in waited:
		mind = {"n": p.n, "at": now + Dice.between(THINKS[0], THINKS[1]), "seat": waited[Dice.below(waited.size())], "tries": 0, "wins": 0.0}
		_minds[place] = mind
	var s: int = mind.seat
	var hand: Array = p.hidden.hands[s]
	if p.game == "poker" and mind.tries < TRIES:
		mind.wins += _try(hand, p.board)
		mind.tries += 1
	if now < mind.at:
		return []
	_minds.erase(place)
	return [Seat.new(p.who[s])] + choose(Party.open(p), s, hand, mind.wins / maxf(mind.tries, 1.0))


## What a bot at seat `s` with `hand` does in party `p`, of which it knows the open part: [what, the card or the bet, the card on the table].
## `good`: at poker, the share of deals its hand wins against one other.
static func choose(p: Dictionary, s: int, hand: Array, good := 0.5) -> Array:
	if p.game == "poker":
		return _bet(p, s, good)
	return _beat(p, s, hand) if s == p.def else _throw(p, s, hand)


# --- Durak ----------------------------------------------------------------------------------------

## What it costs to part with card `c`: its rank, a trump more than any other.
static func _cost(p: Dictionary, c: int) -> int:
	return Party.rank(c) + (Party.RANKS if Party.suit(c) == Party.suit(p.trump) else 0)


static func _cheapest(p: Dictionary, cards: Array) -> int:
	var best := Party.NONE
	for c: int in cards:
		if best == Party.NONE or _cost(p, c) < _cost(p, best):
			best = c
	return best


static func _throw(p: Dictionary, s: int, hand: Array) -> Array:
	var card := _cheapest(p, Durak.can_throw(p, s, hand))
	if card == Party.NONE:
		return ["done", Party.NONE, Party.NONE]
	# The first card is thrown whatever it costs; more of them while they are cheap.
	var spares: bool = p.deck > 0 and _cost(p, card) >= HIGH
	return ["done", Party.NONE, Party.NONE] if spares and not p.table.is_empty() else ["throw", card, Party.NONE]


static func _beat(p: Dictionary, s: int, hand: Array) -> Array:
	var left := hand.duplicate()
	var first := []
	for on: int in Durak.unbeaten(p):
		var with := _cheapest(p, left.filter(func(c: int) -> bool: return on in Durak.can_beat(p, s, c)))
		if with == Party.NONE:
			first = []
			break
		left.erase(with)
		if first.is_empty():
			first = ["beat", with, on]
	var on_with := _cheapest(p, hand.filter(func(c: int) -> bool: return Durak.can_pass(p, s, c)))
	if on_with != Party.NONE and (first.is_empty() or _cost(p, on_with) < Party.RANKS):
		return ["pass", on_with, Party.NONE]
	# A high trump is not given for one card while there is much to draw.
	if first.is_empty() or p.deck > SPARES and _cost(p, first[1]) >= Party.RANKS + HIGH:
		return ["take", Party.NONE, Party.NONE]
	return first


# --- Poker ----------------------------------------------------------------------------------------

## One deal by chance of the cards nobody at the seat with `hand` sees: 1 when it beats one other hand, a half when they are even.
static func _try(hand: Array, board: Array) -> float:
	var out := hand + board
	var need := Poker.BOARD - board.size() + Poker.HAND
	var more: Array = []
	while more.size() < need:
		var c := Dice.below(Party.CARDS)
		if not c in out and not c in more:
			more.append(c)
	var middle: Array = board + more.slice(Poker.HAND)
	var mine := Poker.value(hand + middle)
	var theirs := Poker.value(more.slice(0, Poker.HAND) + middle)
	return 0.5 if mine == theirs else (1.0 if mine > theirs else 0.0)


static func _bet(p: Dictionary, s: int, good: float) -> Array:
	var due := Poker.to_call(p, s)
	var bank := Poker.bank(p)
	var others := maxi(Poker.live(p).size() - 1, 1)
	# Against several: each of them may have the better hand.
	var share := good / maxf(good + others * (1.0 - good), 0.01)
	var room := Poker.raise_to(p, s)
	var dares := Dice.unit()
	if room[1] > 0 and (share > 1.4 / (others + 1.0) and dares < 0.5 or due == 0 and dares > 0.95):
		var to := Poker.top_bet(p) + int((bank + due) * Dice.between(0.4, 0.9))
		# All of it only with a hand that is worth it.
		var most: int = room[1] if good > 0.8 else maxi(room[0], room[1] / 2)
		if room[0] < room[1] or good > 0.8:
			return ["raise", clampi(to, room[0], mini(most, room[1])), Party.NONE]
	if due == 0:
		return ["check", Party.NONE, Party.NONE]
	# The first bets are small: most hands stay to see the cards of the middle.
	var cheap: bool = p.street == 0 and due <= p.big and good > 0.38
	var dear: bool = due > p.chips[s] / 2 and good < 0.6
	return ["call" if cheap or not dear and share >= due / float(bank + due) else "fold", Party.NONE, Party.NONE]
