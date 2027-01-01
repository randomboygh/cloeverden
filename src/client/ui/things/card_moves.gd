extends RefCounted
## What goes on at the cards' window (CardWindow) as cards and chips on the move (CardFlights): from how party `was` became `p`
## it tells who threw a card, beat one, took the table or drew from the deck, at poker who bet, gave up, showed their hand and got the bank.
## The party itself is shown as it is at once; what is still on its way is only left out where it goes. The card the player plays sets out before
## the server answers (`play`), and goes back into the hand when it is refused. `w` is the window.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const Flights := preload("res://src/client/ui/things/card_flights.gd")
const Cloth := preload("res://src/client/ui/things/card_cloth.gd")

const NONE := Party.NONE
## How long an ended attack lies there before it is swept away, when its last card has just come and when not.
const LOOK := 0.5
const SWEEP := 0.1
## Seconds the table of a party that is over is still seen.
const END := 1.3
## Between two cards dealt round the table.
const DEAL := 0.035
const CHIPS_MOST := 3

var w
var flights: Flights
## When the deck begins to give the player the cards they are about to be told of, by the flights' clock; -1 none are to come.
var _draws_at := -1.0
## The table of a party that is over, and how long it is still seen.
var end_table: Dictionary = {}
var _end_left := 0.0


## Cards move in a window outside the tree too: the tests, whose scripts have none.
var always := false


func _init(window, flights_: Flights) -> void:
	w = window
	flights = flights_


func _seen() -> bool:
	return always or w.is_inside_tree()


## Party `was` became `p`; before the window shows it.
func became(was: Dictionary, p: Dictionary) -> void:
	_draws_at = -1.0
	end_table = {}
	if not _seen() or was.is_empty() or p.is_empty() or was.n == p.n or was.game != p.game:
		flights.finish()
		return
	if not Party.going(was) and not Party.going(p):
		flights.finish()
	elif p.game == "poker":
		if Party.going(p):
			_poker(was, p)
		else:
			flights.finish()
	elif not Party.going(was):
		_deal(p, 0.0)
	elif was.who.size() == p.who.size():
		_durak(was, p)


## Counts the time the table of a party that is over is still seen. True when it has passed just now.
func end_passed(delta: float) -> bool:
	if end_table.is_empty():
		return false
	_end_left -= delta
	if _end_left > 0.0:
		return false
	end_table = {}
	return true


## Whether the cards that decide a hand of poker are still on their way: who got the bank is told after them.
func tells_later() -> bool:
	return w._p.get("game") == "poker" and Party.going(w._p) and w._p.street == Poker.SHOWN and flights.busy()


## Whether cards of the middle are still on their way: what they make of one's hand is told after them.
func tells_hand_later() -> bool:
	return w._p.get("game") == "poker" and Party.going(w._p) and w._p.board.any(flights.hides)


# --- Places ---------------------------------------------------------------------------------------

## The place `spot` (of `c`'s own, [the corner, how large]) as the flights see it.
func _on(c: Control, spot: Callable) -> Callable:
	return func() -> Array:
		var s: Array = spot.call()
		if not is_instance_valid(c):
			return s
		var m := flights.get_global_transform().affine_inverse() * c.get_global_transform()
		return [m * s[0], s[1] * m.get_scale().x]


## Before seat `s`: the `i`-th back in its cell, the player's own hand.
func _seat(s: int, i := 0) -> Callable:
	return func() -> Array:
		if s == w._seat():
			return _on(w.hand, w.hand.spot.bind(NONE)).call()
		var c: Control = w.cell_of(s)
		if c == null:
			return _on(w.cloth, w.cloth.off_spot).call()
		var at := Vector2(10 + i * 5, 23)
		if w._p.get("game") == "poker":
			at = Vector2(8 + i * 12 if c.size.x < 90.0 else c.size.x - 33 + i * 12, 24)
		return _on(c, func() -> Array: return [at, 0.5]).call()


## Where the chips of seat `s` are counted.
func _purse(s: int) -> Callable:
	return func() -> Array:
		var own: bool = s == w._seat()
		var c: Control = w._mine if own else w.cell_of(s)
		if c == null:
			return _on(w.cloth, w.cloth.bank_spot).call()
		return _on(c, func() -> Array: return [Vector2(c.size.x - 60, 8) if own else Vector2(7, 24), 1.0]).call()


func _pair(i: int, over: bool) -> Callable:
	return _on(w.cloth, w.cloth.pair_spot.bind(i, over))


func _here(c: Control, at: Vector2, k: float) -> Callable:
	var s: Array = _on(c, func() -> Array: return [at, k]).call()
	return func() -> Array: return s


# --- The player's own -----------------------------------------------------------------------------

## The player plays `card`: it sets out for its place on the table, the pair of card `on` or a new one.
func play(card: int, on: int) -> void:
	flights.finish()
	if not _seen():
		return
	var table: Array = w._p.table
	var i: int = table.find_custom(func(pair: Array) -> bool: return pair[0] == on) if on != NONE else table.size()
	flights.send(card, _here(w.hand, w.hand.drawn_at(card), w.hand.K), _pair(maxi(i, 0), on != NONE), 0.0, {"stays": true})


## The server refused `card`: it slides back into the hand.
func refused(card: int) -> void:
	var spot := flights.stop(card)
	if not spot.is_empty():
		w.hand.put_at(card, w.hand.get_global_transform().affine_inverse() * (flights.get_global_transform() * spot[0]))


## The player was told their hand, `had` before.
func hand_came(had: Array, cards: Array) -> void:
	if _draws_at < 0.0 or not _seen():
		return
	var i := 0
	var wait := maxf(_draws_at - flights._now, 0.0)
	var poker: bool = w._p.game == "poker"
	var from := _dealer(w._p) if poker else _on(w.cloth, w.cloth.deck_spot)
	var step: float = Flights.NEXT if Party.going(w._p) and had.size() > 0 and not poker else DEAL * w._p.who.size()
	for c: int in cards:
		if (c in had and not poker) or flights.hides(c):
			continue
		flights.send(c, from, _on(w.hand, w.hand.spot.bind(c)), wait + i * step, {"turn": 1})
		i += 1
	if i > 0:
		_draws_at = -1.0


# --- Durak ----------------------------------------------------------------------------------------

func _deal(p: Dictionary, wait: float) -> void:
	_draws_at = flights._now + wait
	var n: int = p.who.size()
	var poker: bool = p.game == "poker"
	var from := _dealer(p) if poker else _on(w.cloth, w.cloth.deck_spot)
	for s in n:
		if s == w._seat():
			continue
		for i: int in p.count[s]:
			flights.send(NONE, from, _seat(s, i), wait + (i * n + s) * DEAL, {"shade": false})


func _durak(was: Dictionary, p: Dictionary) -> void:
	var mine: int = w._seat() if Party.going(p) else Party.seat_of(p, w._me())
	var cleared: bool = not was.table.is_empty() and not p.table.any(func(pair: Array) -> bool: return pair[0] == was.table[0][0])
	var known: bool = cleared and p.get("off", []).any(func(pair: Array) -> bool: return pair[0] == was.table[0][0])
	var lay: Array = (p.off if known else was.table) if cleared else p.table
	var lain := {}
	for pair: Array in was.table:
		for c: int in pair:
			lain[c] = true
	# What has come onto the table since, and from whom.
	var comes := {}
	var gave := {}
	var last := 0.0
	for i in lay.size():
		for o in 2:
			var c: int = lay[i][o]
			if c == NONE or lain.has(c):
				continue
			var s := _who_gave(was, p, o == 1)
			gave[s] = gave.get(s, 0) + 1
			if flights.hides(c):
				comes[c] = flights.left(c)
				flights.let_go(c)
			elif s == mine:
				comes[c] = flights.send(c, _here(w.hand, w.hand.drawn_at(c), w.hand.K), _pair(i, o == 1))
			else:
				comes[c] = flights.send(c, _seat(s), _pair(i, o == 1), 0.0, {"turn": 1})
			last = maxf(last, comes[c])
	if p.stage == "over":
		end_table = was.merged({"table": lay, "stage": "play"}, true)
		_end_left = END
		return
	if not cleared:
		return
	var to: int = p.off_to if known else NONE
	var wait := last + (LOOK if not comes.is_empty() else SWEEP)
	var n := 0
	for i in lay.size():
		for o in 2:
			var c: int = lay[i][o]
			if c == NONE:
				continue
			var more := {"seen": comes.get(c, 0.0), "hides": to != NONE and to == mine, "turn": 0 if to != NONE and to == mine else -1, "fade": to == NONE}
			var goes := _on(w.cloth, w.cloth.off_spot) if to == NONE else (_on(w.hand, w.hand.spot.bind(c)) if to == mine else _seat(to))
			flights.send(c, _pair(i, o == 1), goes, wait + n * 0.03, more)
			n += 1
	wait += Flights.SECS + n * 0.03
	for s in p.who.size():
		var drew: int = p.count[s] - was.count[s] + gave.get(s, 0) - (n if s == to else 0)
		if drew > 0 and s == mine:
			_draws_at = flights._now + wait
		elif drew > 0:
			for i in drew:
				flights.send(NONE, _on(w.cloth, w.cloth.deck_spot), _seat(s, i), wait + i * Flights.NEXT, {"shade": false})


## Whose card came onto the table: who beats, for one that `beats`; else whoever holds fewer now, or leads.
func _who_gave(was: Dictionary, p: Dictionary, beats: bool) -> int:
	if beats:
		return was.def
	var fewer: Array = range(was.who.size()).filter(func(s: int) -> bool: return p.count[s] < was.count[s])
	for s: int in fewer:
		if s != was.def:
			return s
	return was.att if fewer.is_empty() else was.def


# --- Poker ----------------------------------------------------------------------------------------

## The one who deals gives the cards.
func _dealer(p: Dictionary) -> Callable:
	return _seat(p.dealer) if p.dealer >= 0 else _on(w.cloth, w.cloth.bank_spot)


func _poker(was: Dictionary, p: Dictionary) -> void:
	var mine: int = w._seat()
	if not Party.going(was) or p.hands != was.hands:
		var lay: Array = was.board if Party.going(was) else []
		for i in lay.size():
			flights.send(lay[i], _on(w.cloth, w.cloth.board_spot.bind(i)), _on(w.cloth, w.cloth.off_spot), i * 0.03, {"seen": 0.0, "hides": false, "turn": -1, "fade": true})
		_deal(p, 0.35 if not lay.is_empty() else 0.0)
		for s in p.who.size():
			_chips(_purse(s), _on(w.cloth, w.cloth.bank_spot), p.put[s], 0.2)
		return
	if was.who.size() != p.who.size():
		return
	var wait := 0.0
	for s in p.who.size():
		if p.put[s] > was.put[s]:
			_chips(_purse(s), _on(w.cloth, w.cloth.bank_spot), p.put[s] - was.put[s], 0.0)
			wait = Flights.SECS
		if p.folded[s] and not was.folded[s] and s != mine:
			for i in 2:
				flights.send(NONE, _seat(s, i), _on(w.cloth, w.cloth.bank_spot), i * Flights.NEXT, {"fade": true})
	for i in range(was.board.size(), p.board.size()):
		wait = flights.send(p.board[i], _dealer(p), _on(w.cloth, w.cloth.board_spot.bind(i)), wait if i == was.board.size() else wait - 0.1, {"turn": 1})
	var shows := false
	for s in p.who.size():
		if s == mine or p.shown[s].size() != 2 or not was.shown[s].is_empty():
			continue
		shows = true
		for i in 2:
			flights.send(p.shown[s][i], _seat(s, i), _shown(s, i), wait + 0.15, {"seen": 0.0, "turn": 1, "shade": false})
	if shows:
		wait += 0.15 + Flights.SECS
	if p.street == Poker.SHOWN and was.street != Poker.SHOWN:
		for s in p.who.size():
			_chips(_on(w.cloth, w.cloth.bank_spot), _purse(s), p.won[s], wait + 0.3)


## Where card `i` of the hand seat `s` laid open lies (PokerPage.shown_at).
func _shown(s: int, i: int) -> Callable:
	return func() -> Array:
		var c: Control = w.cell_of(s)
		return _seat(s, i).call() if c == null else _on(c, func() -> Array: return [w._poker.shown_at(c, i), 1.0]).call()


## `many` chips go from `from` to `to`, a few of them for all.
func _chips(from: Callable, to: Callable, many: int, wait: float) -> void:
	var kind := 0
	for i in Cloth.WORTH.size():
		if many >= Cloth.WORTH[i]:
			kind = i
	for i in clampi(ceili(many / float(Cloth.WORTH[kind])), 0, CHIPS_MOST) if many > 0 else 0:
		flights.send(NONE, from, to, wait + i * Flights.NEXT, {"chip": kind, "hides": false})
