extends RefCounted
## The rules of poker (Texas Hold'em without a limit) on a party (CardParty), two to six players, chips for branches one to one.
## `free`: each sits down with as many as they like, between hands they come and go, and who has none left stands up;
## `cup`: all begin with the same, the blinds double every CUP_HANDS hands, and the last with chips has them all.
## A hand: two cards each, bets, three cards in the middle, bets, a fourth, bets, a fifth, bets, and the best five of seven take
## the bank, side banks where somebody had fewer chips than the bet. Where nobody can bet any more the cards come one by one
## (`turn` is -1, `run_on`). Chips are never made or lost: `total` is the same before and after all that is done here.
##
## What asks only goes by the open part; what changes a party (`deal`, `act`, `leave`, `time_out`, `run_on`) is the server's.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const HAND := 2
const BOARD := 5
## The cards in the middle on each street.
const STREETS := [0, 3, 4, 5]
## The hand is over: the cards lie open for a while.
const SHOWN := 4
const BIG := 2
const CUP_HANDS := 6
const BIG_MOST := 512
const ACTS := ["fold", "check", "call", "raise"]
## What seven cards may make, the least first.
const KINDS := ["high", "pair", "two_pairs", "three", "straight", "flush", "full_house", "four", "straight_flush"]


# --- What may be done -----------------------------------------------------------------------------

## The seats of the hand still in it.
static func live(p: Dictionary) -> Array:
	return range(p.who.size()).filter(func(s: int) -> bool: return p.dealt[s] and not p.folded[s])


## The highest bet of this street.
static func top_bet(p: Dictionary) -> int:
	return p.bet.max() if not p.bet.is_empty() else 0


## What lies in the bank, this street's bets with it.
static func bank(p: Dictionary) -> int:
	return _sum(p.put)


static func _sum(list: Array) -> int:
	return list.reduce(func(a: int, b: int) -> int: return a + b, 0)


## All the chips of the party.
static func total(p: Dictionary) -> int:
	return _sum(p.chips) + _sum(p.put) + int(p.spare)


## What seat `s` must add to stay, as much as they have at most.
static func to_call(p: Dictionary, s: int) -> int:
	return mini(top_bet(p) - p.bet[s], p.chips[s])


## The least and the most seat `s` may raise the bet to, both 0 where they may not raise.
static func raise_to(p: Dictionary, s: int) -> Array:
	var most: int = p.bet[s] + p.chips[s]
	var others := live(p).any(func(t: int) -> bool: return t != s and p.chips[t] > 0)
	if p.acted[s] or most <= top_bet(p) or not others:
		return [0, 0]
	return [mini(top_bet(p) + p.step, most), most]


## Whether seat `s` still has to say something on this street.
static func _pending(p: Dictionary, s: int) -> bool:
	return p.dealt[s] and not p.folded[s] and p.chips[s] > 0 and (not p.acted[s] or p.bet[s] < top_bet(p))


static func waits(p: Dictionary) -> Array:
	return [p.turn] if Party.going(p) and p.turn >= 0 else []


## The seats that may be dealt a hand.
static func ready(p: Dictionary) -> Array:
	return range(p.who.size()).filter(func(s: int) -> bool: return p.chips[s] > 0 and not p.gone[s])


# --- The seats ------------------------------------------------------------------------------------

## The party's own fields before anybody sat down.
static func begin(p: Dictionary, stake: int) -> void:
	p.merge({"id": 1 + Dice.below(1 << 30), "stake": stake, "chips": [], "gone": [], "idle": [], "spare": 0, "hands": 0, "dealer": -1, "big": BIG,
		"street": 0, "turn": -1, "step": BIG, "board": [], "dealt": [], "folded": [], "acted": [], "bet": [], "put": [], "count": [], "drawn": [],
		"won": [], "shown": []}, true)
	for s in p.who.size():
		_seat(p, stake)


static func _seat(p: Dictionary, chips: int) -> void:
	p.chips.append(chips)
	for k: String in ["gone", "idle", "dealt", "folded", "acted"]:
		p[k].append(false)
	for k: String in ["bet", "put", "count", "drawn", "won"]:
		p[k].append(0)
	p.shown.append([])
	if p.has("hidden"):
		p.hidden.hands.append([])


## One more player sits down with `chips`; dealt in with the next hand.
static func sit(p: Dictionary, id: int, name: String, chips: int) -> void:
	p.who.append(id)
	p.names.append(name)
	_seat(p, chips)


## Takes seat `s` away between hands. What chips they had: the caller gives them back.
static func unseat(p: Dictionary, s: int) -> int:
	var had: int = p.chips[s]
	for k: String in ["who", "names", "chips", "gone", "idle", "dealt", "folded", "acted", "bet", "put", "count", "drawn", "won", "shown"]:
		p[k].remove_at(s)
	if p.dealer >= s:
		p.dealer -= 1
	return had


# --- A hand ---------------------------------------------------------------------------------------

## Shuffles and deals the next hand to all who have chips. The party goes into play. Two at least must be ready.
static func deal(p: Dictionary) -> void:
	var pack: Array = range(Party.CARDS)
	for i in range(pack.size() - 1, 0, -1):
		var j := Dice.below(i + 1)
		var c: int = pack[i]
		pack[i] = pack[j]
		pack[j] = c
	deal_pack(p, pack)


## Deals the pack as it lies: the last card goes first, two to each seat in turn.
static func deal_pack(p: Dictionary, pack: Array) -> void:
	var n: int = p.who.size()
	var on := ready(p)
	p.merge({"stage": "play", "end": "", "street": 0, "board": [], "turn": -1}, true)
	p.hands += 1
	p.big = mini(BIG << ((p.hands - 1) / CUP_HANDS), BIG_MOST) if p.rule == "cup" else BIG
	p.step = p.big
	var hands: Array = []
	for s in n:
		var plays_on: bool = s in on
		hands.append([pack.pop_back(), pack.pop_back()] if plays_on else [])
		p.dealt[s] = plays_on
		p.folded[s] = false
		p.acted[s] = false
		p.bet[s] = 0
		p.put[s] = 0
		p.won[s] = 0
		p.shown[s] = []
		p.count[s] = hands[s].size()
		p.drawn[s] += 1
	p.hidden = {"deck": pack, "hands": hands}
	p.dealer = _after(p, p.dealer, on)
	# Two alone: the dealer has the small blind and speaks first.
	var small: int = p.dealer if on.size() == 2 else _after(p, p.dealer, on)
	var big := _after(p, small, on)
	_bet(p, small, p.big / 2)
	_bet(p, big, p.big)
	_go_on(p, big)


## The next seat of `on` after `s`.
static func _after(p: Dictionary, s: int, on: Array) -> int:
	var n: int = p.who.size()
	for i in range(1, n + 1):
		if posmod(s + i, n) in on:
			return posmod(s + i, n)
	return -1


static func _bet(p: Dictionary, s: int, more: int) -> void:
	var n := mini(more, p.chips[s])
	p.chips[s] -= n
	p.bet[s] += n
	p.put[s] += n


## Seat `s` does `what` (one of ACTS), "raise" to `amount`.
static func act(p: Dictionary, s: int, what: String, amount := 0) -> bool:
	if s < 0 or not s in waits(p):
		return false
	var due := top_bet(p) - int(p.bet[s])
	match what:
		"fold":
			_fold(p, s)
		"check":
			if due > 0:
				return false
		"call":
			if due <= 0:
				return false
			_bet(p, s, due)
		"raise":
			var room := raise_to(p, s)
			if room[1] == 0 or amount < room[0] or amount > room[1]:
				return false
			var by := amount - top_bet(p)
			_bet(p, s, amount - int(p.bet[s]))
			# A raise of less than the step, all one had, does not open the betting anew.
			if by >= p.step:
				p.step = by
				p.acted.fill(false)
		_:
			return false
	p.acted[s] = true
	_go_on(p, s)
	return true


static func _fold(p: Dictionary, s: int) -> void:
	p.folded[s] = true
	p.count[s] = 0


## Whose turn it is after seat `s`; the next street when nobody has to speak, the end when one is left.
static func _go_on(p: Dictionary, s: int) -> void:
	var on := live(p)
	if on.size() < 2:
		_finish(p)
		return
	var pending := range(p.who.size()).filter(func(t: int) -> bool: return _pending(p, t))
	# One who faces no bet and whose rivals are all in has nothing to say.
	if pending.size() == 1 and p.bet[pending[0]] >= top_bet(p) and on.all(func(t: int) -> bool: return t == pending[0] or p.chips[t] == 0):
		pending = []
	p.turn = _after(p, s, pending) if not pending.is_empty() else -1
	if p.turn < 0 and on.filter(func(t: int) -> bool: return p.chips[t] > 0).size() > 1:
		_next_street(p)
	elif p.turn < 0:
		_open_hands(p)


## The next cards into the middle and the betting anew; after the last street the hands are compared.
static func _next_street(p: Dictionary) -> void:
	if p.street + 1 >= STREETS.size():
		_finish(p)
		return
	p.street += 1
	while p.board.size() < STREETS[p.street]:
		p.board = p.board + [p.hidden.deck.pop_back()]
	p.bet.fill(0)
	p.acted.fill(false)
	p.step = p.big
	_go_on(p, p.dealer)


## Nobody can bet any more: the next cards of the middle, asked for by the server's clock.
static func run_on(p: Dictionary) -> void:
	if Party.going(p) and p.turn < 0 and p.street < SHOWN:
		_next_street(p)


static func _open_hands(p: Dictionary) -> void:
	for s: int in live(p):
		p.shown[s] = p.hidden.hands[s].duplicate()


## The hand is over: the bank goes to the best hands, layer by layer where some had fewer chips in it.
static func _finish(p: Dictionary) -> void:
	var on := live(p)
	p.turn = -1
	p.won = shares(p)
	for s in p.who.size():
		p.chips[s] += p.won[s]
		p.put[s] = 0
		p.bet[s] = 0
	if on.size() > 1:
		_open_hands(p)
	p.street = SHOWN


## What each seat gets of the bank.
static func shares(p: Dictionary) -> Array:
	var out: Array = p.who.map(func(_w: Variant) -> int: return 0)
	var on := live(p)
	if on.is_empty():
		return out
	var worth := {}
	for s: int in on:
		worth[s] = value(p.hidden.hands[s] + p.board) if on.size() > 1 else 0
	var levels := {}
	for s: int in on:
		levels[int(p.put[s])] = true
	var tall: Array = levels.keys()
	tall.sort()
	var under := 0
	for i in tall.size():
		var up: int = tall[i]
		var pot := 0
		for s in p.who.size():
			# What somebody who gave up had put over the last bet left goes with the last bank.
			var most: int = p.put[s] if i == tall.size() - 1 else mini(p.put[s], up)
			pot += maxi(most - under, 0)
		var fit := on.filter(func(s: int) -> bool: return p.put[s] >= up)
		var best: int = fit.map(func(s: int) -> int: return worth[s]).max()
		var winners := fit.filter(func(s: int) -> bool: return worth[s] == best)
		for s: int in winners:
			out[s] += pot / winners.size()
		# The odd chips go to the first ones after the dealer.
		var odd := pot % winners.size()
		var s: int = p.dealer
		for k in odd:
			s = _after(p, s, winners)
			out[s] += 1
		under = up
	return out


## After the hands lay open a while. Free: whoever is left without chips, asked to go or was away stands up ([[number, chips], …] to give
## back), then the next hand, or the seats wait for more players; the cup: the next hand, or it is over. `here`: the players in the world.
static func after(p: Dictionary, here: Array) -> Array:
	var back: Array = []
	p.erase("hidden")
	for s in range(p.who.size() - 1, -1, -1):
		p.shown[s] = []
		p.won[s] = 0
		p.dealt[s] = false
		p.count[s] = 0
		if p.rule == "free" and (p.chips[s] == 0 or p.gone[s] or p.idle[s] or not p.who[s] in here):
			var id: int = p.who[s]
			back.append([id, unseat(p, s)])
	p.board = []
	p.street = 0
	if ready(p).size() >= Party.LEAST:
		deal(p)
	elif p.rule == "free":
		p.stage = "seats"
	else:
		back.append_array(_win(p))
	return back


## The cup is over: whoever has the chips has them all.
static func _win(p: Dictionary) -> Array:
	var on := ready(p)
	p.stage = "over"
	p.erase("hidden")
	p.end = "cup" if not on.is_empty() else "closed"
	p.fool = p.who[on[0]] if not on.is_empty() else 0
	var all := total(p)
	p.won = p.who.map(func(id: int) -> int: return all if id == p.fool else 0)
	for k: String in ["chips", "put", "bet"]:
		p[k].fill(0)
	p.spare = 0
	return [[p.fool, all]] if not on.is_empty() else []


## Seat `s` leaves for good while a hand goes on: they give it up. Free: they stand up, and what chips they did not bet go back now;
## the cup: theirs stay in it for its winner. What to give back, [[number, chips]].
static func leave(p: Dictionary, s: int) -> Array:
	if s < 0 or p.gone[s]:
		return []
	p.gone[s] = true
	var had: int = p.chips[s]
	p.chips[s] = 0
	var back: Array = []
	if p.rule == "cup":
		p.spare += had
	elif had > 0:
		back = [[p.who[s], had]]
	if Party.going(p) and p.street < SHOWN and p.dealt[s] and not p.folded[s]:
		var turn: int = p.turn
		_fold(p, s)
		if live(p).size() < 2 or turn == s:
			_go_on(p, s)
	if p.rule == "cup" and ready(p).size() < 2 and _sum(p.put) == 0 and p.street in [0, SHOWN]:
		back.append_array(_win(p))
	return back


## The time of whoever is waited for ran out: they check, or give the hand up.
static func time_out(p: Dictionary) -> void:
	for s: int in waits(p):
		p.idle[s] = true
		act(p, s, "check" if to_call(p, s) == 0 else "fold")


## The chips of everybody as they stood before this hand, for a party that is broken off: [[number, chips], …]. What nobody owns any
## more goes to the one who has the most.
static func refund(p: Dictionary) -> Array:
	var out: Array = []
	for s in p.who.size():
		out.append([p.who[s], int(p.chips[s]) + int(p.put[s])])
	if out.is_empty():
		return out
	if p.spare > 0:
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		out[0][1] += int(p.spare)
	return out.filter(func(one: Array) -> bool: return one[1] > 0)


# --- What the cards are worth ---------------------------------------------------------------------

## What the best five of `cards` are worth: the more the better, the same for hands that share the bank.
static func value(cards: Array) -> int:
	var many := {}
	var suits := {}
	for c: int in cards:
		many[Party.rank(c)] = many.get(Party.rank(c), 0) + 1
		if not suits.has(Party.suit(c)):
			suits[Party.suit(c)] = []
		suits[Party.suit(c)].append(Party.rank(c))
	var flush: Array = []
	for s: int in suits:
		if suits[s].size() >= 5:
			flush = suits[s]
	if not flush.is_empty():
		var high := _straight(flush)
		if high >= 0:
			return _worth(8, [high])
	# The ranks by how many there are of each, then by their height.
	var by: Array = many.keys()
	by.sort_custom(func(a: int, b: int) -> bool: return many[a] > many[b] or many[a] == many[b] and a > b)
	var ranks: Array = many.keys()
	ranks.sort()
	ranks.reverse()
	var first: int = many[by[0]]
	if first == 4:
		return _worth(7, [by[0]] + _rest(ranks, [by[0]], 1))
	if first == 3 and by.size() > 1 and many[by[1]] >= 2:
		return _worth(6, [by[0], by[1]])
	if not flush.is_empty():
		flush.sort()
		flush.reverse()
		return _worth(5, flush.slice(0, 5))
	var run := _straight(ranks)
	if run >= 0:
		return _worth(4, [run])
	if first == 3:
		return _worth(3, [by[0]] + _rest(ranks, [by[0]], 2))
	if first == 2 and by.size() > 1 and many[by[1]] == 2:
		return _worth(2, [by[0], by[1]] + _rest(ranks, [by[0], by[1]], 1))
	if first == 2:
		return _worth(1, [by[0]] + _rest(ranks, [by[0]], 3))
	return _worth(0, ranks.slice(0, 5))


## What kind of hand value `v` is (KINDS).
static func kind(v: int) -> int:
	return v / 371293


static func _worth(of: int, ranks: Array) -> int:
	var v := of
	for i in 5:
		v = v * 13 + (int(ranks[i]) if i < ranks.size() else 0)
	return v


static func _rest(ranks: Array, but: Array, n: int) -> Array:
	return ranks.filter(func(r: int) -> bool: return not r in but).slice(0, n)


## The highest card of a straight among `ranks`, -1 for none; the ace goes under the two as well.
static func _straight(ranks: Array) -> int:
	for high in range(12, 2, -1):
		if range(5).all(func(i: int) -> bool: return posmod(high - i, 13) in ranks):
			return high
	return -1
