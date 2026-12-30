extends "res://tests/unit/people/poker_test.gd"
## The bots at a table for cards (CardBots, Protocol.CARD_BOT): whole parties of bots by the rules alone, what they make of their
## cards, one player alone with them on the server, and the table left to them.

const CardBots := preload("res://src/shared/game/placed/card_bots.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")


func run() -> void:
	_test_durak_alone()
	_test_poker_alone()
	_test_sense()
	_test_with_a_player()
	_test_cup_with_a_player()
	_test_button()


## Bots play durak to its end, and nothing they say is against the rules.
func _test_durak_alone() -> void:
	var refused := 0
	var longest := 0
	for i in 60:
		var p := Party.begin("durak", "pass" if i % 2 == 0 else "throw", 0, Party.BOT_ID, "a", 0.0, 1.0)
		for k in 1 + i % 5:
			p.who.append(Party.BOT_ID + 1 + k)
			p.names.append("b")
		Durak.deal(p)
		var said := 0
		while p.stage == "play" and said < 2000:
			var s: int = Durak.waits(p)[0]
			var w := CardBots.choose(Party.open(p), s, p.hidden.hands[s])
			var ok := false
			match w[0]:
				"throw": ok = Durak.throw(p, s, w[1])
				"beat": ok = Durak.beat(p, s, w[2], w[1])
				"pass": ok = Durak.pass_on(p, s, w[1])
				"take": ok = Durak.take(p, s)
				"done": ok = Durak.done(p, s)
			said += 1
			if not ok:
				refused += 1
				Durak.time_out(p)
		longest = maxi(longest, said)
		_check(p.stage == "over", "party %d comes to its end: %s" % [i, p.end])
	_check(refused == 0, "nothing a bot says is refused: %d" % refused)
	_check(longest < 600, "no party goes round and round: %d" % longest)


## The same at poker: every chip is there, and hands are won both with the cards laid open and without.
func _test_poker_alone() -> void:
	var refused := 0
	var opened := 0
	var given_up := 0
	for i in 12:
		var p := Party.begin("poker", "cup", 0, Party.BOT_ID, "a", 0.0, 1.0)
		Poker.begin(p, 50)
		for k in 1 + i % 5:
			Poker.sit(p, Party.BOT_ID + 1 + k, "b", 50)
		var all := Poker.total(p)
		Poker.deal(p)
		var said := 0
		while p.stage == "play" and said < 3000:
			said += 1
			if p.street == Poker.SHOWN:
				if p.shown.any(func(h: Array) -> bool: return not h.is_empty()):
					opened += 1
				else:
					given_up += 1
				Poker.after(p, p.who)
			elif p.turn < 0:
				Poker.run_on(p)
			else:
				var s: int = p.turn
				var won := 0.0
				for t in 12:
					won += CardBots._try(p.hidden.hands[s], p.board)
				var w := CardBots.choose(Party.open(p), s, p.hidden.hands[s], won / 12.0)
				if not Poker.act(p, s, w[0], w[1]):
					refused += 1
					Poker.time_out(p)
			if p.stage == "play" and Poker.total(p) != all:
				_check(false, "chips are made or lost: %d of %d" % [Poker.total(p), all])
				return
		_check(p.stage == "over" and p.won.max() == all, "cup %d has its winner after %d words" % [i, said])
	_check(refused == 0, "nothing a bot says is refused: %d" % refused)
	_check(opened > 10 and given_up > 10, "hands end both ways: %d opened, %d given up" % [opened, given_up])


## A good hand is told from a bad one, and trumps are not wasted.
func _test_sense() -> void:
	var good := func(hand: String, board: String) -> float:
		var won := 0.0
		for i in 200:
			won += CardBots._try(_cards(hand), _cards(board))
		return won / 200.0
	var best: float = good.call("As Ah", "")
	var worst: float = good.call("7s 2h", "")
	_check(best > 0.72 and worst < 0.45, "two aces and nothing: %.2f, %.2f" % [best, worst])
	_check(good.call("As Ks", "Qs Js 10s") == 1.0, "the best hand there is always wins")
	var p := Party.begin("poker", "free", 0, 1, "a", 0.0, 1.0)
	Poker.begin(p, 100)
	Poker.sit(p, Party.BOT_ID, "b", 100)
	Poker.deal(p)
	p.merge({"turn": 1, "street": 1, "bet": [60, 0], "put": [70, 10], "chips": [30, 90], "acted": [true, false], "step": 60, "board": _cards("2h 7h Kh")}, true)
	var said := {}
	for i in 60:
		for g: float in [0.2, 0.95]:
			var w: String = CardBots.choose(p, 1, _cards("As Ad"), g)[0]
			said[[g, w]] = said.get([g, w], 0) + 1
	_check(said.get([0.2, "fold"], 0) == 60 and not said.has([0.95, "fold"]) and said.has([0.95, "raise"]) and said.has([0.95, "call"]), "a bad hand is given up, a good one is not: %s" % said)
	var d := Party.begin("durak", "throw", 0, 1, "a", 0.0, 1.0)
	d.who.append(Party.BOT_ID)
	d.names.append("b")
	Durak.deal(d)
	d.merge({"trump": _c("6h"), "deck": 12, "table": [], "att": 1, "def": 0, "most": 6}, true)
	_check(CardBots.choose(d, 1, _cards("6h 9s Kc 7d"))[1] == _c("7d"), "the least card leads, not a trump")
	d.merge({"table": [[_c("8s"), Party.NONE]], "att": 0, "def": 1}, true)
	_check(CardBots.choose(d, 1, _cards("6h 9s Ks 7d")) == ["beat", _c("9s"), _c("8s")], "beaten with the least that does")
	_check(CardBots.choose(d, 1, _cards("Ah 7c 7d"))[0] == "take", "the ace of trumps is spared")
	d.deck = 0
	_check(CardBots.choose(d, 1, _cards("Ah 7c 7d"))[0] == "beat", "but not once the deck is out")


## One player calls bots, plays a hand of poker with them and stands up.
func _test_with_a_player() -> void:
	var key := _open()
	var a := _who(1, 100)
	var b := _who(2, 0)
	a.requests.may_cheat = false
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 60, 40])
	_check(_ask(a, Protocol.CARD_BOT, [key, 0]) == false and _party(key).who.size() == 1, "no bot where one may not cheat")
	a.requests.may_cheat = true
	b.requests.may_cheat = true
	_check(_ask(b, Protocol.CARD_BOT, [key, 0]) == false, "nor for one who does not sit there")
	for i in 5:
		_check(_ask(a, Protocol.CARD_BOT, [key, 0]) == true, "bot %d sits down" % i)
	var p := _party(key)
	_check(_ask(a, Protocol.CARD_BOT, [key, 0]) == false and p.who.size() == 6 and p.chips == [40, 40, 40, 40, 40, 40], "six at most, all with as many chips")
	var names := {}
	for s in range(1, 6):
		names[Party.name_of(p, s)] = true
	_check(names.size() == 5 and not names.keys().any(func(n: String) -> bool: return "[" in n), "each has a name of its own: %s" % [names.keys()])
	_check(_act(a, key, "start") == true, "the cards are dealt")
	var now: float = _party(key).at
	var hands := 0
	for i in 6000:
		now += 0.25
		_s.card_games.step(now)
		p = _party(key)
		if p.is_empty() or p.stage != "play" or p.hands >= 4:
			break
		hands = maxi(hands, p.hands)
		if p.turn == 0:
			_act(a, key, "check" if Poker.to_call(p, 0) == 0 else "call")
	_check(hands >= 3 or p.is_empty() or p.stage == "seats" or p.get("hands", 0) >= 4, "hands go one after another: %d, %s" % [hands, p])
	if not p.is_empty() and Party.seat_of(p, a.who.id) >= 0:
		_check(_act(a, key, "leave") == true, "the player stands up")
	_check(_party(key).is_empty(), "nobody but bots left: the table is free")
	_s.card_games.step(now + 1.0)
	_check(_s.card_games.owed.is_empty() and _s.card_games._stakes.is_empty(), "nothing is due to a bot: %s" % [_s.card_games.owed])
	_close([a, b])


## A cup of durak and of poker against one bot, to the end; the bot stays for the next.
func _test_cup_with_a_player() -> void:
	for of: String in ["durak", "poker"]:
		var key := _open()
		var a := _who(1, 100)
		a.requests.may_cheat = true
		_ask(a, Protocol.CARD_BEGIN, [key, 0, of, "cup" if of == "poker" else "throw", 0, 20 if of == "poker" else 0])
		_ask(a, Protocol.CARD_BOT, [key, 0])
		_act(a, key, "start")
		var now: float = _party(key).at
		for i in 20000:
			now += 0.5
			_s.card_games.step(now)
			var p := _party(key)
			if p.is_empty() or p.stage == "over":
				break
			var rules := CardGames.rules(p)
			if 0 in rules.waits(p):
				var hand: Array = _ask(a, Protocol.CARD_HAND, [key, 0])[1]
				var w := CardBots.choose(p, 0, hand)
				_ask(a, Protocol.CARD_ACT, [key, 0, p.n, w[0], w[1], w[2]])
		var over := _party(key)
		_check(over.get("stage") == "over", "%s is played to its end: %s" % [of, over.get("stage")])
		if of == "poker":
			var mine: bool = over.fool == a.who.id
			_check(_has(a) == (120 if mine else 80), "the winner has it all: %d" % _has(a))
		_check(_act(a, key, "again") == true and _party(key).who.size() == 2 and Party.is_bot(_party(key).who[1]), "the bot stays for the next one")
		_check(_act(a, key, "leave") == true and _party(key).is_empty(), "and goes with the player")
		_close([a])


## The window's button is there only with the switch of «Testing».
func _test_button() -> void:
	var g := Stub.Game.new()
	g.thing = {"item": "tools:card_table", "key": Vector3i(3, 1, 3), "cell": Vector3i(3, 1, 3), "parties": [Party.begin("durak", "throw", 60, 1, "a", 0.0, 1.0)]}
	for on: bool in [false, true]:
		g.settings = Switches.new(on)
		var w := CardWindow.new(g, g.thing, 0)
		var screen := Control.new()
		screen.size = Vector2(400, 869)
		screen.add_child(w)
		w.size = screen.size
		w._ready()
		var button := w._foot.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "[card_call_bot]")
		_check(button.size() == int(on), "the button with the switch %s" % on)
		if on:
			button[0].pressed.emit()
			_check(g.asked[-1] == [Protocol.CARD_BOT, [Vector3i(3, 1, 3), 0]], "a bot is called")
		screen.free()


class Switches:
	extends RefCounted
	var values := {"card_look": 1}
	var card_bots := false

	func _init(on: bool) -> void:
		card_bots = on

	func value(key: String, _default: Variant = null) -> Variant:
		return values.get(key)

	func may_cheat() -> bool:
		return true
