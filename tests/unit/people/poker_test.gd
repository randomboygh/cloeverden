extends "res://tests/unit/test_case.gd"
## Poker at a table for cards: what hands are worth, the bets and the side banks on hands laid by hand, parties at random in
## which no chip is made or lost, and the branches given for chips on the server (CardGames), whatever becomes of the table.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const CardGames := preload("res://src/shared/game/placed/card_games.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const CardWindow := preload("res://src/client/ui/things/card_window.gd")
const PokerPage := preload("res://src/client/ui/things/poker_page.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const CardTableModel := preload("res://src/client/view/models/card_table_model.gd")
const Stub := preload("res://tests/unit/people/card_games_test.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const CELL := WorldData.CELL
const BRANCH := "resources:branch"

var _s: Session
var _n := 0


func run() -> void:
	_test_worth()
	_test_bets()
	_test_side_banks()
	_test_random()
	_test_server()
	_test_table_gone()
	_test_away()
	_test_cup()
	_test_run_on()
	_test_window()
	_test_told()


static func _c(name: String) -> int:
	return "schd".find(name.right(1)) * 13 + ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"].find(name.left(-1))


static func _cards(text: String) -> Array:
	return Array(text.split(" ", false)).map(_c)


func _test_worth() -> void:
	# From the least to the best, each better than the one before it.
	var hands := ["As Kd 9h 7c 5s 3d 2h", "2s 2d 9h 7c 5s Kd Ah", "3s 3d 9h 7c 5s Kd Ah", "3s 3d 5h 5c 9s Kd Ah", "3s 3d Ah Ac 9s Kd 5h", "3s 3d 3h Ac 9s Kd 5h",
		"As 2d 3h 4c 5s Kd Kh", "2s 3d 4h 5c 6s Kd Kh", "10s Jd Qh Kc As 2d 2h", "2s 4s 9s Js Ks Ad Ah", "3s 4s 9s Js Ks Ad Ah", "2s 2d 2h 3c 3s Ad Kh", "3s 3d 3h 2c 2s Ad Ah",
		"2s 2d 2h 2c 3s Ad Kh", "2s 2d 2h 2c 3s 4d Ah", "As 2s 3s 4s 5s Kd Kh", "9s 10s Js Qs Ks Ad Ah"]
	var kinds := [0, 1, 1, 2, 2, 3, 4, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8]
	var last := -1
	for i in hands.size():
		var v := Poker.value(_cards(hands[i]))
		var same: bool = hands[i] == "2s 2d 2h 2c 3s 4d Ah"
		_check((v > last or same and v == last) and Poker.kind(v) == kinds[i], "%s is %s" % [hands[i], Poker.KINDS[Poker.kind(v)]])
		last = v
	_check(Poker.value(_cards("As Ad 9h 7c 5s 3d 2h")) == Poker.value(_cards("Ac Ah 9s 7d 5c 3h 2s")), "suits are worth the same")
	_check(Poker.value(_cards("As Ad Kh Kc Qs Qd 2h")) == Poker.value(_cards("As Ad Kh Kc Qs 3d 2h")), "of three pairs two count")
	_check(Poker.value(_cards("As Ad Ah Kc Ks Kd 2h")) == Poker.value(_cards("As Ad Ah Kc Ks 3d 2h")), "of two threes one is the pair")


## A party of seats with `chips`, dealt so that the seats hold `hands` and `board` comes.
func _dealt(chips: Array, hands: Array, board: String, rule := "free") -> Dictionary:
	var p := Party.begin("poker", rule, 0, 1, "x", 0.0, 0.0)
	Poker.begin(p, chips[0])
	for s in range(1, chips.size()):
		Poker.sit(p, s + 1, "x", chips[s])
	var front: Array = []
	for h: String in hands:
		front += _cards(h)
	front += _cards(board)
	var pack: Array = range(52).filter(func(c: int) -> bool: return not c in front)
	front.reverse()
	Poker.deal_pack(p, pack + front)
	return p


func _test_bets() -> void:
	var p := _dealt([100, 100, 100], ["As Ad", "Ks Kd", "7s 2d"], "Ah 9c 8c 4d 3h")
	_check(p.dealer == 0 and p.bet == [0, 1, 2] and p.turn == 0, "the blinds, then who sits after them: %s" % [p.bet])
	_check(not Poker.act(p, 1, "call") and not Poker.act(p, 0, "check") and Poker.raise_to(p, 0) == [4, 100], "in turn, and a bet is not checked")
	_check(not Poker.act(p, 0, "raise", 3) and not Poker.act(p, 0, "raise", 101) and Poker.act(p, 0, "raise", 10), "a raise is as much as the last one")
	_check(Poker.raise_to(p, 1) == [18, 100] and Poker.act(p, 1, "call") and Poker.act(p, 2, "fold") and p.board.size() == 3 and p.turn == 1, "three cards in the middle, the first after the dealer speaks")
	_check(Poker.act(p, 1, "check") and Poker.act(p, 0, "check") and p.board.size() == 4, "nobody bets: a fourth")
	_check(Poker.act(p, 1, "raise", 20) and Poker.act(p, 0, "call") and Poker.act(p, 1, "check") and Poker.act(p, 0, "check"), "to the end")
	_check(p.street == Poker.SHOWN and p.won == [62, 0, 0] and p.chips == [132, 70, 98] and p.shown[1] == _cards("Kd Ks").map(func(c: int) -> int: return c) or p.shown[1].size() == 2, "three aces take the bank: %s %s" % [p.won, p.chips])
	_check(p.won == [62, 0, 0] and p.shown[2].is_empty(), "who gave up shows nothing")
	p = _dealt([50, 50], ["As Ad", "Ks Kd"], "2h 9c 8c 4d 3h")
	_check(p.dealer == p.turn and p.bet[p.dealer] == 1, "two alone: the dealer has the small blind and begins")
	Poker.act(p, p.turn, "call")
	_check(p.street == 0 and p.turn == 1 - p.dealer, "the big blind may still raise")
	Poker.act(p, p.turn, "fold")
	_check(p.street == Poker.SHOWN and p.shown.all(func(h: Array) -> bool: return h.is_empty()) and p.chips.max() == 52, "all give up: the last takes it and shows nothing")


func _test_side_banks() -> void:
	# The short one has the best hand, the middle one the next, the tall one the worst.
	var p := _dealt([200, 20, 60], ["7s 2d", "As Ad", "Ks Kd"], "2h 9c 8c 4d 3h")
	Poker.act(p, 0, "raise", 200)
	Poker.act(p, 1, "call")
	Poker.act(p, 2, "call")
	_check(p.turn == -1 and p.street == 0 and p.shown[0].size() == 2, "nobody can bet: the hands lie open")
	for i in 4:
		Poker.run_on(p)
	_check(p.street == Poker.SHOWN and p.won == [140, 60, 80] and p.chips == [140, 60, 80], "the banks by what each had in them: %s" % [p.won])
	p = _dealt([31, 31, 31], ["As 2d", "Ad 2s", "7h 7c"], "Ah Kc Qc 9d 8h")
	Poker.act(p, 0, "raise", 31)
	Poker.act(p, 1, "call")
	Poker.act(p, 2, "fold")
	for i in 4:
		Poker.run_on(p)
	_check(p.won == [32, 32, 0] and p.chips == [32, 32, 29], "the same hands share the bank: %s" % [p.won])
	p = _dealt([100, 30, 100], ["As Ad", "Ks Kd", "7s 2d"], "2h 9c 8c 4d 3h")
	Poker.act(p, 0, "raise", 25)
	Poker.act(p, 1, "raise", 30)
	Poker.act(p, 2, "call")
	_check(p.turn == 0 and Poker.raise_to(p, 0) == [0, 0] and Poker.act(p, 0, "call"), "a raise too short does not open the bets anew")


## Parties of both kinds at random: chips are never made or lost, the record goes through a save, and they go on.
func _test_random() -> void:
	var bad := ""
	var cups := 0
	for round in 60:
		var cup := round % 2 == 0
		var p := Party.begin("poker", "cup" if cup else "free", 0, 1, "1", 0.0, 0.0)
		Poker.begin(p, 50)
		for s in 1 + round % 5:
			Poker.sit(p, s + 2, str(s + 2), 50 if cup else 5 + Dice.below(80))
		var all := Poker.total(p)
		var back := 0
		Poker.deal(p)
		for step in 1500:
			if p.stage != "play" or bad != "":
				break
			var given: Array = []
			if p.street == Poker.SHOWN:
				given = Poker.after(p, p.who)
			elif p.turn < 0:
				Poker.run_on(p)
			elif Dice.below(60) == 0:
				Poker.time_out(p)
			elif Dice.below(80) == 0:
				given = Poker.leave(p, Dice.below(p.who.size()))
			else:
				var room := Poker.raise_to(p, p.turn)
				var what: String = ["check", "call", "call", "raise", "fold"][Dice.below(5)]
				Poker.act(p, p.turn, what, room[0] + Dice.below(maxi(room[1] - room[0], 0) + 1) if Dice.below(3) == 0 else room[0])
			for one: Array in given:
				back += one[1]
			if Poker.total(p) + back != all or p.chips.any(func(n: int) -> bool: return n < 0):
				bad = "round %d step %d: %d and %d of %d: %s" % [round, step, Poker.total(p), back, all, p]
			elif p.stage == "play" and Party.clean(JSON.parse_string(JSON.stringify(p))) != p:
				bad = "round %d step %d is saved otherwise: %s" % [round, step, p]
		if cup and p.stage == "over":
			cups += 1
			if back != all or p.fool == 0:
				bad = "the cup of round %d gives %d of %d" % [round, back, all]
	_check(bad == "" and cups == 30, "sixty parties at random keep every chip: %d cups %s" % [cups, bad])


# --- The server -----------------------------------------------------------------------------------

func _who(id: int, branches: int) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = str(id)
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	link.who.inventory.add(BRANCH, branches)
	return link


func _open() -> Vector3i:
	var w := _flat(64)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	return _s.placed.put("tools:card_table", Vector3i(12, 1, 10), {"by": 9}).key


func _close(links: Array) -> void:
	for link in links:
		_s.players.erase(link.who)
		link.leave()
	_s.close()
	_s = null


func _ask(link, kind: String, args: Array) -> Variant:
	_n += 1
	link.requests._sparing_times.clear()
	return link.requests.handle(Protocol.request(kind, _n, args))[1]


func _party(key: Vector3i) -> Dictionary:
	return BoardGames.party_at(_s.placed.by_key(key), 0)


func _act(link, key: Vector3i, what: String, amount := -1) -> Variant:
	return _ask(link, Protocol.CARD_ACT, [key, 0, _party(key).get("n", 0), what, amount, -1])


func _has(link) -> int:
	return link.who.inventory.count(BRANCH)


func _test_server() -> void:
	var key := _open()
	var a := _who(1, 100)
	var b := _who(2, 60)
	var c := _who(3, 10)
	_check(CardGames.chip() == BRANCH, "branches are played for")
	for sum: int in [0, 1, -5, 101, 1 << 40]:
		_check(_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 60, sum]) == false and _has(a) == 100, "nobody sits down with %d" % sum)
	_check(_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 60, 37]) == true and _has(a) == 63 and _party(key).chips == [37], "branches go for chips, any number of them")
	_check(_ask(b, Protocol.CARD_JOIN, [key, 0, 61]) == false and _ask(b, Protocol.CARD_JOIN, [key, 0, 60]) == true and _has(b) == 0, "no more than one has")
	_check(_act(b, key, "leave") == true and _has(b) == 60 and _party(key).chips == [37], "who stands up has them back")
	_ask(b, Protocol.CARD_JOIN, [key, 0, 40])
	_check(_act(a, key, "start") == true and _party(key).stage == "play", "the cards are dealt")
	_check(_ask(a, Protocol.CARD_HAND, [key, 0])[1] == _party(key).hidden.hands[0] and not str(Placed.told(_s.placed.by_key(key))).contains("hidden"), "each sees their own two")
	_check(_ask(c, Protocol.CARD_JOIN, [key, 0, 10]) == true and not _party(key).dealt[2], "one more sits down meanwhile, for the next hand")
	var links := [a, b, c]
	var p := _party(key)
	var first: int = p.turn
	_check(_act(links[1 - first], key, "call") == false and _act(links[first], key, "raise", 20) == true, "a raise in turn")
	_check(_ask(links[1 - first], Protocol.CARD_ACT, [key, 0, _party(key).n - 1, "call", -1, -1]) == false, "what was said of the table before is not taken")
	_check(_act(links[1 - first], key, "fold") == true and _party(key).street == Poker.SHOWN, "given up")
	var now: float = _party(key).at
	_s.card_games.step(now + CardGames.SHOW_SECS + 0.1)
	p = _party(key)
	_check(p.hands == 2 and p.dealt == [true, true, true] and Poker.total(p) == 87, "the next hand by itself, for all three")
	var had := _has(a)
	var held: int = p.chips[0]
	var put: int = p.put[0]
	_check(_act(a, key, "leave") == true and _has(a) == had + held and _party(key).gone[0] and _party(key).put[0] == put, "who goes in the middle of a hand leaves what they bet")
	_check(_act(a, key, "leave") == false and _has(a) == had + held, "once")
	_close([a, b, c])


## The table broken with chips on it, moved, and a party closed by others: everyone has theirs back, once.
func _test_table_gone() -> void:
	var key := _open()
	var a := _who(1, 100)
	var b := _who(2, 100)
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 0, 50])
	_ask(b, Protocol.CARD_JOIN, [key, 0, 30])
	_act(a, key, "start")
	_s.card_games.step(1.0)
	var e: Dictionary = _s.placed.by_key(key)
	var more := Placed.more_of(Placed.saved(e))
	_s.placed.take_away(e)
	var moved: Dictionary = _s.placed.put("tools:card_table", Vector3i(16, 1, 10), more)
	_s.card_games.step(2.0)
	_check(_has(a) == 50 and _has(b) == 70 and Poker.total(moved.parties[0]) == 80, "a table moved keeps its party")
	_s.placed.take_away(_s.placed.by_key(moved.key))
	_s.card_games.step(3.0)
	_s.card_games.step(4.0)
	_check(_has(a) == 100 and _has(b) == 100 and _s.card_games.owed.is_empty(), "a table gone gives all of it back, once: %d %d" % [_has(a), _has(b)])
	_close([a, b])


## One who left the world: their turns pass, their chips wait for them, through a save too.
func _test_away() -> void:
	var key := _open()
	var a := _who(1, 100)
	var b := _who(2, 100)
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 0, 50])
	_ask(b, Protocol.CARD_JOIN, [key, 0, 50])
	_act(a, key, "start")
	_s.players.erase(b.who)
	var now := 1000.0
	for i in 60:
		now += 8.0
		_s.card_games.step(now)
		var p := _party(key)
		if Party.going(p) and p.turn == 0:
			_s.card_games.act(a.who, _s.placed.by_key(key), 0, p.n, "call" if Poker.to_call(p, 0) > 0 else "check", -1, -1, now)
	_check(_party(key).stage == "seats" and _party(key).who == [1] and _has(b) == 50, "who is away is out of the party after the hand")
	var owed: Dictionary = JSON.parse_string(JSON.stringify(_s.card_games.to_saved()))
	_check(owed.has("2") and int(owed["2"]) + _party(key).chips[0] == 100, "what is left of theirs waits for them: %s" % [owed])
	_s.card_games.from_saved(owed)
	_s.players.append(b.who)
	_s.card_games.step(now + 1.0)
	_s.card_games.step(now + 2.0)
	_act(a, key, "leave")
	_check(_has(a) + _has(b) == 200 and _s.card_games.owed.is_empty() and _party(key).is_empty(), "and is given as they come back: %d %d" % [_has(a), _has(b)])
	_close([a, b])


func _test_cup() -> void:
	var key := _open()
	var a := _who(1, 100)
	var b := _who(2, 100)
	var c := _who(3, 10)
	_check(_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "cup", 60, 37]) == false and _ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "cup", 60, 20]) == true, "a cup has its stakes")
	_check(_ask(c, Protocol.CARD_JOIN, [key, 0, 5]) == false and _ask(b, Protocol.CARD_JOIN, [key, 0, 90]) == true and _party(key).chips == [20, 20] and _has(b) == 80, "all with the same")
	_act(a, key, "start")
	c.who.inventory.add(BRANCH, 50)
	_check(_ask(c, Protocol.CARD_JOIN, [key, 0, 20]) == false, "nobody comes in later")
	var now: float = _party(key).at
	for i in 400:
		var p := _party(key)
		if p.stage != "play":
			break
		now += 10.0
		if p.turn >= 0:
			var room := Poker.raise_to(p, p.turn)
			var link = [a, b][p.turn]
			_s.card_games.act(link.who, _s.placed.by_key(key), 0, p.n, "raise" if room[1] > 0 else ("call" if Poker.to_call(p, p.turn) > 0 else "check"), room[1], -1, now)
		else:
			_s.card_games.step(now)
	var over := _party(key)
	_check(over.stage == "over" and over.end == "cup" and _has([a, b][over.who.find(over.fool)]) == 120 and _has(a) + _has(b) == 200, "the last one has it all: %s, %d %d" % [over.end, _has(a), _has(b)])
	_s.card_games.step(now + 100.0)
	_check(_has(a) + _has(b) == 200, "once")
	_check(_act(b, key, "again") == true and _party(key).rule == "cup" and _party(key).chips == [20], "and another cup for the same")
	_act(b, key, "leave")
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "cup", 60, 20])
	_ask(b, Protocol.CARD_JOIN, [key, 0, 0])
	_act(a, key, "start")
	var had := _has(b)
	_check(_act(a, key, "leave") == true, "one leaves the cup")
	for i in 3:
		_s.card_games.step(_party(key).at + 20.0)
	_check(_party(key).stage == "over" and _has(b) == had + 40, "theirs goes to the winner: %d" % (_has(b) - had))
	_close([a, b, c])


## All in with a clock on: the cards of the middle come one by one though nobody is waited for, looked at many times a second.
func _test_run_on() -> void:
	var key := _open()
	var a := _who(1, 50)
	var b := _who(2, 50)
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "poker", "free", 60, 50])
	_ask(b, Protocol.CARD_JOIN, [key, 0, 50])
	_act(a, key, "start")
	var links := [a, b]
	_act(links[_party(key).turn], key, "raise", 50)
	_act(links[_party(key).turn], key, "call")
	var now: float = _party(key).at
	_check(_party(key).turn == -1 and _party(key).street == 0, "nobody can bet any more")
	for i in 100:
		now += 0.1
		_s.card_games.step(now)
	_check(_party(key).street == Poker.SHOWN and _party(key).board.size() == 5, "the cards came by themselves: %d" % _party(key).street)
	_close([a, b])


## The window by its buttons: a party set up with any sum the bag has, the bet to raise to, whose turn it is, how a hand ends.
func _test_window() -> void:
	var g := Stub.Game.new()
	g.thing = {"item": "tools:card_table", "key": Vector3i(3, 1, 3), "cell": Vector3i(3, 1, 3), "parties": [{}]}
	var w := CardWindow.new(g, g.thing, 0)
	var screen := Control.new()
	screen.size = Vector2(400, 869)
	screen.add_child(w)
	w.size = screen.size
	w._ready()
	var pressed := func(text: String) -> bool:
		for b: Button in w._foot.find_children("*", "Button", true, false):
			if b.text == text and not b.disabled:
				b.pressed.emit()
				return true
		return false
	var show := func(p: Dictionary) -> void:
		p.n = int(w._p.get("n", 0)) + 1
		g.thing.parties = [Party.open(p)]
		g.renewed.emit(g.thing, false)
	CardWindow._game = 1
	CardWindow._rule = {"durak": 0, "poker": 0}
	CardWindow._sum = 50
	w._show()
	_check(w.sum_now() == 50 and "86" in w._says.text, "it says how many branches there are: %s" % w._says.text)
	w._step_sum(1)
	_check(w.sum_now() == 60, "a step up is ten")
	w._sum_field.text_changed.emit("900")
	_check(w.sum_now() == 86, "no more than the bag has")
	w._sum_field.text_changed.emit("37")
	_check(pressed.call("[card_sit_down]") and g.asked[-1][1].slice(2) == ["poker", "free", 60, 37], "any sum is sat down with: %s" % [g.asked[-1]])
	CardWindow._rule.poker = 1
	CardWindow._stake = 1
	w._show()
	_check(w._sum_field == null and pressed.call("[card_sit_down]") and g.asked[-1][1].slice(2) == ["poker", "cup", 60, 50], "a cup has its stakes: %s" % [g.asked[-1]])
	var p := Party.begin("poker", "free", 60, 1, "a", 0.0, 1.0)
	Poker.begin(p, 100)
	Poker.sit(p, 2, "b", 100)
	Poker.deal(p)
	p.turn = 0
	p.merge({"bet": [2, 12], "put": [20, 30], "chips": [80, 70], "acted": [false, true], "step": 10, "street": 1, "board": _cards("2h 7h Kh")}, true)
	p.hidden.hands[0] = _cards("Ah Qh")
	show.call(p)
	w._got_hand([p.drawn[0], p.hidden.hands[0]])
	_check(w._held() == _cards("Ah Qh") and w.playable().is_empty() and Lang.t("[poker_flush]") in w._says.text, "her own hand and what it makes: %s" % w._says.text)
	_check(w._poker.raise_now() == 22 and w._poker._acts[2].text == Lang.f("[poker_call]", [10]), "the least raise, and what it takes to stay: %d" % w._poker.raise_now())
	pressed.call("[poker_whole_bank]")
	_check(w._poker.raise_now() == 72, "the bank after the call: %d" % w._poker.raise_now())
	pressed.call("[poker_all]")
	w._poker._step(1)
	_check(w._poker.raise_now() == 82 and pressed.call("[poker_raise]") and g.asked[-1][1].slice(3) == ["raise", 82, -1], "all of it, no more: %s" % [g.asked[-1]])
	_check(pressed.call(Lang.f("[poker_call]", [10])) and g.asked[-1][1][3] == "call" and pressed.call("[card_pass]") and g.asked[-1][1][3] == "fold", "called or given up")
	p.turn = 1
	show.call(p)
	_check(not pressed.call("[card_pass]") and not pressed.call("[poker_check]") and not pressed.call("[poker_all]"), "nothing is said out of turn")
	var asked := g.asked.size()
	pressed.call("[card_stand_up]")
	_check(g.asked.size() == asked and pressed.call("[card_stand_up]") and g.asked[-1][1][3] == "leave", "standing up is asked twice")
	p.merge({"street": Poker.SHOWN, "turn": -1, "won": [50, 0], "bet": [0, 0], "shown": [_cards("Ah Qh"), _cards("9c 9d")], "board": _cards("2h 7h Kh 3s 4d")}, true)
	show.call(p)
	_check("50" in w._says.text and Lang.t("[poker_flush]") in w._says.text, "who took the bank and with what: %s" % w._says.text)
	# One who only looks on may sit down while it goes on.
	p.who = [7, 2]
	show.call(p)
	_check(w._seat() == -1 and pressed.call("[card_sit_down]") and g.asked[-1][0] == Protocol.CARD_JOIN and g.asked[-1][1][2] == 37, "a seat is taken with the sum: %s" % [g.asked[-1]])
	show.call(p.merged({"stage": "over", "end": "cup", "fool": 2, "won": [0, 200]}, true))
	_check("200" in w._says.text and "b" in w._says.text, "the cup is won: %s" % w._says.text)
	CardWindow._game = 0
	CardWindow._rule = {"durak": 0, "poker": 0}
	screen.free()


## What is said while the window is shut, and what lies on the table for all to see.
func _test_told() -> void:
	var was := Party.begin("poker", "free", 60, 1, "a", 0.0, 1.0)
	Poker.begin(was, 100)
	Poker.sit(was, 2, "b", 100)
	Poker.deal(was)
	was.turn = 1
	var p := was.duplicate(true)
	_check(BoardPlay.card_news(was, p, 0) == "", "no word of another's turn")
	p.turn = 0
	_check(BoardPlay.card_news(was, p, 0) == "[card_your_turn]" and BoardPlay.card_news(p, p, 0) == "", "one's own is told, once")
	p.merge({"street": Poker.SHOWN, "turn": -1, "won": [40, 0]}, true)
	_check("40" in BoardPlay.card_news(was, p, 0) and BoardPlay.card_news(was, p, 1) == "", "so is a bank won")
	var said := CardTableModel.text(Party.open(was))
	_check(CardTableModel.tells(said) and said.begins_with("p22//") and not "hidden" in said, "two backs before each: %s" % said)
	_check(CardTableModel.text(Party.open(was.merged({"board": _cards("2h 7c 9s")}, true))) != said, "and the cards of the middle")
