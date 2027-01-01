extends RefCounted
## The rules of durak on a party (CardParty), 36 cards, two to six players, each for themself. `throw`: everyone but the one
## beating throws cards of the ranks on the table; `pass` lets the one beating also hand the attack on with a card of its
## rank while nothing is beaten yet. No more than six cards are thrown at a time, five until something is beaten off, and no
## more than the one beating held. Who holds cards alone when the deck is out is the fool, and the next party is led at them.
##
## What asks only (`can_…`, `waits`, `beats`) goes by the open part and one's own cards, so the window asks the same. What
## changes a party (`deal`, `throw`, `beat`, `pass_on`, `take`, `done`, `leave`, `time_out`) is the server's: it needs `hidden`,
## changes the party given and says whether it was allowed.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## The least rank of the pack: the six.
const LEAST_RANK := 4
const HAND := 6
const MOST := 6
const FIRST_MOST := 5


# --- What may be done -----------------------------------------------------------------------------

## Whether card `with` beats `card` when `trump` lies under the deck.
static func beats(card: int, with: int, trump: int) -> bool:
	if Party.suit(card) == Party.suit(with):
		return Party.rank(with) > Party.rank(card)
	return Party.suit(with) == Party.suit(trump)


## The cards on the table not beaten yet.
static func unbeaten(p: Dictionary) -> Array:
	return p.table.filter(func(pair: Array) -> bool: return pair[1] == Party.NONE).map(func(pair: Array) -> int: return pair[0])


static func _ranks(p: Dictionary) -> Dictionary:
	var out := {}
	for pair: Array in p.table:
		for c: int in pair:
			if c != Party.NONE:
				out[Party.rank(c)] = true
	return out


## Whether seat `s` still plays: they hold cards, or will draw some.
static func plays(p: Dictionary, s: int) -> bool:
	return not p.gone[s] and (p.count[s] > 0 or p.deck > 0)


## Those of `hand` that seat `s` may throw now.
static func can_throw(p: Dictionary, s: int, hand: Array) -> Array:
	if not Party.going(p) or s < 0 or s == p.def or p.gone[s] or p.table.size() >= p.most:
		return []
	if p.table.is_empty():
		return hand.duplicate() if s == p.att else []
	var ranks := _ranks(p)
	return hand.filter(func(c: int) -> bool: return ranks.has(Party.rank(c)))


## The cards on the table seat `s` may beat with `card`.
static func can_beat(p: Dictionary, s: int, card: int) -> Array:
	if not Party.going(p) or s != p.def or p.taking:
		return []
	return unbeaten(p).filter(func(c: int) -> bool: return beats(c, card, p.trump))


## Whether seat `s` may hand the attack on with `card`: the next one must hold enough to beat it all.
static func can_pass(p: Dictionary, s: int, card: int) -> bool:
	if not Party.going(p) or p.rule != "pass" or s != p.def or p.taking or p.table.is_empty() or unbeaten(p).size() < p.table.size():
		return false
	var to := _next(p, s)
	return Party.rank(card) == Party.rank(p.table[0][0]) and to != s and p.table.size() + 1 <= mini(_limit(p), p.count[to])


## The seats the party waits for now.
static func waits(p: Dictionary) -> Array:
	if not Party.going(p):
		return []
	if p.table.is_empty():
		return [p.att]
	if not p.taking and not unbeaten(p).is_empty():
		return [p.def]
	return range(p.who.size()).filter(func(s: int) -> bool: return s != p.def and not p.gone[s] and not p.said[s] and p.count[s] > 0)


static func _limit(p: Dictionary) -> int:
	return FIRST_MOST if p.first else MOST


## The next seat after `s` that still plays, `s` itself when there is none.
static func _next(p: Dictionary, s: int) -> int:
	for i in range(1, p.who.size()):
		var t: int = (s + i) % p.who.size()
		if plays(p, t):
			return t
	return s


# --- What is done ---------------------------------------------------------------------------------

## Shuffles the pack and deals: the party goes from its seats into play.
static func deal(p: Dictionary) -> void:
	var pack: Array = range(Party.CARDS).filter(func(c: int) -> bool: return Party.rank(c) >= LEAST_RANK)
	for i in range(pack.size() - 1, 0, -1):
		var j := Dice.below(i + 1)
		var c: int = pack[i]
		pack[i] = pack[j]
		pack[j] = c
	deal_pack(p, pack)


## Deals the pack as it lies: its first card is the trump, the last one goes first.
static func deal_pack(p: Dictionary, pack: Array) -> void:
	var seats: int = p.who.size()
	var hands: Array = []
	for s in seats:
		hands.append([])
	for i in HAND:
		for s in seats:
			hands[s].append(pack[pack.size() - 1 - i * seats - s])
	p.merge({"stage": "play", "end": "", "trump": pack[0], "hidden": {"deck": pack.slice(0, pack.size() - HAND * seats), "hands": hands},
		"count": [], "drawn": [], "gone": [], "idle": [], "said": [], "table": [], "off": [], "off_to": Party.NONE, "taking": false, "first": true, "att": 0, "def": 0, "most": 0}, true)
	for s in seats:
		p.count.append(HAND)
		p.drawn.append(1)
		for k: String in ["gone", "idle", "said"]:
			p[k].append(false)
	p.deck = p.hidden.deck.size()
	var fool := Party.seat_of(p, p.fool)
	if fool >= 0:
		_lead(p, (fool + seats - 1) % seats)
	else:
		_lead(p, _least_trump(p))


## The seat with the least trump, whichever falls when nobody has one.
static func _least_trump(p: Dictionary) -> int:
	var best := Dice.below(p.who.size())
	var least := Party.RANKS
	for s in p.who.size():
		for c: int in p.hidden.hands[s]:
			if Party.suit(c) == Party.suit(p.trump) and Party.rank(c) < least:
				least = Party.rank(c)
				best = s
	return best


## A new attack, led by seat `s`.
static func _lead(p: Dictionary, s: int) -> void:
	p.att = s
	p.def = _next(p, s)
	p.table = []
	p.taking = false
	p.said.fill(false)
	p.most = mini(_limit(p), p.count[p.def])


static func _give_out(p: Dictionary, s: int, card: int) -> void:
	p.hidden.hands[s].erase(card)
	p.count[s] = p.hidden.hands[s].size()
	p.drawn[s] += 1


## Seat `s` throws `card`.
static func throw(p: Dictionary, s: int, card: int) -> bool:
	if s < 0 or not Party.going(p) or not card in can_throw(p, s, p.hidden.hands[s]):
		return false
	_give_out(p, s, card)
	p.table = p.table + [[card, Party.NONE]]
	_settle(p)
	return true


## Seat `s` beats `card` on the table with `with`.
static func beat(p: Dictionary, s: int, card: int, with: int) -> bool:
	if s < 0 or not Party.going(p) or not with in p.hidden.hands[s] or not card in can_beat(p, s, with):
		return false
	var known := _ranks(p)
	_give_out(p, s, with)
	p.table = p.table.map(func(pair: Array) -> Array: return [card, with] if pair[0] == card else pair)
	if not known.has(Party.rank(with)):
		p.said.fill(false)
	_settle(p)
	return true


## Seat `s` hands the attack on with `card`: they lead it now, the next one beats.
static func pass_on(p: Dictionary, s: int, card: int) -> bool:
	if s < 0 or not Party.going(p) or not card in p.hidden.hands[s] or not can_pass(p, s, card):
		return false
	_give_out(p, s, card)
	p.table = p.table + [[card, Party.NONE]]
	p.att = s
	p.def = _next(p, s)
	p.said.fill(false)
	p.most = mini(_limit(p), p.count[p.def])
	_settle(p)
	return true


## Seat `s` takes what lies on the table; the others may throw more first.
static func take(p: Dictionary, s: int) -> bool:
	if not Party.going(p) or s != p.def or p.taking or unbeaten(p).is_empty():
		return false
	p.taking = true
	p.said.fill(false)
	_settle(p)
	return true


## Seat `s` throws no more.
static func done(p: Dictionary, s: int) -> bool:
	if not s in waits(p) or s == p.def or p.table.is_empty():
		return false
	p.said[s] = true
	_settle(p)
	return true


## Who has nothing to throw is not waited for; when nobody is, the attack is over.
static func _settle(p: Dictionary) -> void:
	if p.table.is_empty() or not p.taking and not unbeaten(p).is_empty():
		return
	for s in p.who.size():
		if can_throw(p, s, p.hidden.hands[s]).is_empty():
			p.said[s] = true
	if waits(p).is_empty():
		_finish(p)


## The attack is over: what was not beaten is taken, everyone draws, the next one leads.
static func _finish(p: Dictionary) -> void:
	var from: int = p.def
	p.off = p.table
	p.off_to = p.def if p.taking else Party.NONE
	if p.taking:
		for pair: Array in p.table:
			p.hidden.hands[p.def].append_array(pair.filter(func(c: int) -> bool: return c != Party.NONE))
		p.count[p.def] = p.hidden.hands[p.def].size()
		p.drawn[p.def] += 1
	else:
		p.first = false
	p.table = []
	var seats: int = p.who.size()
	for i in seats:
		var s: int = (p.att + i) % seats
		if s != p.def:
			_draw(p, s)
	_draw(p, p.def)
	if p.taking or not plays(p, from):
		from = _next(p, from)
	if not _over(p, 0):
		_lead(p, from)


static func _draw(p: Dictionary, s: int) -> void:
	var hand: Array = p.hidden.hands[s]
	if p.gone[s] or hand.size() >= HAND or p.hidden.deck.is_empty():
		return
	while hand.size() < HAND and not p.hidden.deck.is_empty():
		hand.append(p.hidden.deck.pop_back())
	p.count[s] = hand.size()
	p.drawn[s] += 1
	p.deck = p.hidden.deck.size()


## Ends the party when fewer than two still play. `left` who has just left it, 0 nobody.
static func _over(p: Dictionary, left: int) -> bool:
	var on: Array = range(p.who.size()).filter(func(s: int) -> bool: return plays(p, s))
	if on.size() > 1:
		return false
	p.stage = "over"
	p.table = []
	p.erase("hidden")
	if left != 0:
		p.end = "left"
		p.fool = left
	else:
		p.end = "draw" if on.is_empty() else "fool"
		p.fool = 0 if on.is_empty() else p.who[on[0]]
	return true


## Seat `s` leaves the party for good: their cards go out of it.
static func leave(p: Dictionary, s: int) -> bool:
	if not Party.going(p) or s < 0 or p.gone[s]:
		return false
	p.gone[s] = true
	p.hidden.hands[s] = []
	p.count[s] = 0
	p.drawn[s] += 1
	if _over(p, p.who[s]):
		return true
	if s == p.def:
		# What lay before them goes with them.
		p.first = p.first and p.table.is_empty()
		p.taking = false
		p.table = []
		for i in p.who.size():
			_draw(p, (p.att + i) % p.who.size())
		if not _over(p, 0):
			_lead(p, _next(p, s))
	elif p.table.is_empty():
		_lead(p, _next(p, s) if s == p.att else p.att)
	else:
		_settle(p)
	return true


## The time of those waited for ran out: who leads throws the least card, who beats takes, the others throw no more.
static func time_out(p: Dictionary) -> void:
	for s: int in waits(p):
		p.idle[s] = true
		if p.table.is_empty():
			var hand: Array = p.hidden.hands[s].duplicate()
			hand.sort_custom(func(a: int, b: int) -> bool: return worth(a, p.trump) < worth(b, p.trump))
			throw(p, s, hand[0])
			return
		if s == p.def:
			take(p, s)
			return
	for s: int in waits(p):
		p.said[s] = true
	_settle(p)


## What a card is worth in the hand: trumps over all, then by rank.
static func worth(card: int, trump: int) -> int:
	return Party.rank(card) * 4 + Party.suit(card) + (100 if Party.suit(card) == Party.suit(trump) else 0)
