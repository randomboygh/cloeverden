extends "res://tests/unit/test_case.gd"
## Card games: the rules of durak (each on a table laid by hand, then whole parties played at random), a party begun, joined
## and played on the server (CardGames), what of it a player is told, its clock, the save, and the window.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const CardGames := preload("res://src/shared/game/placed/card_games.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const CardWindow := preload("res://src/client/ui/things/card_window.gd")
const CardTableModel := preload("res://src/client/view/models/card_table_model.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const CELL := WorldData.CELL

var _s: Session
var _n := 0


func run() -> void:
	_test_deal()
	_test_beat()
	_test_throw()
	_test_pass_on()
	_test_ends()
	_test_whole_parties()
	_test_server()
	_test_told()
	_test_clock()
	_test_pack_on_table()
	_test_news()
	_test_model()
	_test_window()
	_test_moves()
	_test_names()


## Card `name`: its rank ("6".."10", J, Q, K, A) and its suit (s, c, h, d).
static func _c(name: String) -> int:
	return "schd".find(name.right(1)) * 13 + ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"].find(name.left(-1))


static func _cards(text: String) -> Array:
	return Array(text.split(" ", false)).map(_c)


## A party in play: `hands` by seat, trumps hearts, seat 0 leads; `deck` cards left.
func _laid(hands: Array, deck := "", rule := "throw") -> Dictionary:
	var p := Party.begin("durak", rule, 0, 1, "", 0.0, 0.0)
	p.who = range(1, hands.size() + 1)
	p.names = hands.map(func(_h: Variant) -> String: return "x")
	var pack: Array = range(52).filter(func(c: int) -> bool: return Party.rank(c) >= 4)
	Durak.deal_pack(p, pack)
	p.trump = _c("6h")
	p.first = false
	p.hidden = {"deck": _cards(deck), "hands": hands.map(_cards)}
	p.deck = p.hidden.deck.size()
	for s in hands.size():
		p.count[s] = p.hidden.hands[s].size()
	Durak._lead(p, 0)
	return p


func _test_deal() -> void:
	var p := Party.begin("durak", "throw", 60, 1, "Аня", 0.0, 0.0)
	p.who = [1, 2, 3]
	p.names = ["a", "b", "c"]
	Durak.deal(p)
	var all: Array = p.hidden.deck + p.hidden.hands[0] + p.hidden.hands[1] + p.hidden.hands[2]
	all.sort()
	_check(p.deck == 18 and p.count == [6, 6, 6] and all == range(52).filter(func(c: int) -> bool: return c % 13 >= 4), "36 cards are dealt, six each")
	_check(p.trump == p.hidden.deck[0] and p.most == 5 and p.def == (p.att + 1) % 3, "the trump lies under the deck, five cards at first")
	p.stage = "over"
	p.fool = 2
	Durak.deal(p)
	_check(p.def == 1 and p.att == 0, "the fool is led at: %s" % [[p.att, p.def]])


func _test_beat() -> void:
	_check(Durak.beats(_c("7s"), _c("9s"), _c("6h")) and not Durak.beats(_c("9s"), _c("7s"), _c("6h")) and not Durak.beats(_c("7s"), _c("As"), _c("6s")) == false, "a higher card of the suit beats")
	_check(Durak.beats(_c("As"), _c("6h"), _c("7h")) and not Durak.beats(_c("6h"), _c("As"), _c("7h")) and not Durak.beats(_c("7s"), _c("Ad"), _c("6h")), "a trump beats any other suit")
	var p := _laid(["7s 8s", "9s 6h 8d", "7d Kc"], "6s 6c 6d 7c 8c 9c 10c")
	_check(not Durak.throw(p, 2, _c("7d")) and not Durak.throw(p, 0, _c("9s")) and Durak.throw(p, 0, _c("7s")), "the leader begins, with a card of theirs")
	_check(Durak.waits(p) == [1] and not Durak.beat(p, 0, _c("7s"), _c("8s")) and not Durak.beat(p, 1, _c("7s"), _c("8d")), "the next one beats")
	_check(not Durak.done(p, 0), "nobody says «no more» while a card is not beaten")
	_check(Durak.beat(p, 1, _c("7s"), _c("9s")) and p.table == [[_c("7s"), _c("9s")]], "with a higher card")
	_check(Durak.waits(p) == [2] and p.said[0], "who has nothing to throw is not waited for: %s" % [Durak.waits(p)])
	_check(Durak.done(p, 2) and p.table.is_empty() and p.att == 1 and p.def == 2, "beaten off: the one who beat leads")
	_check(p.count == [6, 2, 4], "they draw in turn, the leader first, the one who beat last: %s" % [p.count])


func _test_throw() -> void:
	var p := _laid(["7s 7c Ks", "9s Qd", "7d 9d 9c"])
	Durak.throw(p, 0, _c("7s"))
	_check(Durak.throw(p, 2, _c("7d")) and not Durak.throw(p, 0, _c("7c")), "no more cards than the other holds")
	_check(not Durak.throw(p, 2, _c("9d")), "nor of a rank that is not on the table")
	_check(Durak.take(p, 1) and p.stage == "play" and p.count[1] == 4 and p.att == 2 and p.def == 0, "who takes misses the lead: %s" % [p])
	p = _laid(["7s 7c Ks", "9s Qd Qs Qc", "7d 9d 9c"])
	Durak.throw(p, 0, _c("7s"))
	Durak.take(p, 1)
	_check(p.taking and Durak.waits(p) == [0, 2] and not Durak.take(p, 1) and not Durak.beat(p, 1, _c("7s"), _c("9s")), "more may be thrown after them")
	_check(Durak.throw(p, 2, _c("7d")) and Durak.done(p, 0) and p.count == [2, 6, 2], "and all of it is taken: %s" % [p.count])


func _test_pass_on() -> void:
	var p := _laid(["7s Ks", "7d 7c 9s", "Qd Qs Qc"], "", "pass")
	Durak.throw(p, 0, _c("7s"))
	_check(not Durak.pass_on(p, 1, _c("9s")) and Durak.pass_on(p, 1, _c("7d")) and p.att == 1 and p.def == 2 and p.table.size() == 2, "a card of the rank hands the attack on")
	p = _laid(["7s Ks", "7d 7c 9s", "Qd"], "", "pass")
	Durak.throw(p, 0, _c("7s"))
	_check(not Durak.pass_on(p, 1, _c("7d")), "not to one with too few cards")
	p = _laid(["7s Ks", "7d 7c 9s", "Qd Qs Qc"])
	Durak.throw(p, 0, _c("7s"))
	_check(not Durak.pass_on(p, 1, _c("7d")), "nor in the plain game")


func _test_ends() -> void:
	var p := _laid(["7s", "9s Ks"])
	Durak.throw(p, 0, _c("7s"))
	Durak.beat(p, 1, _c("7s"), _c("9s"))
	_check(p.stage == "over" and p.end == "fool" and p.fool == 2 and not p.has("hidden"), "who is left with cards is the fool")
	p = _laid(["7s", "9s"])
	Durak.throw(p, 0, _c("7s"))
	Durak.beat(p, 1, _c("7s"), _c("9s"))
	_check(p.stage == "over" and p.end == "draw" and p.fool == 0, "nobody left: a draw")
	p = _laid(["7s 8s", "9s Ks", "7d"], "6s 6c 6d 7c 8c 9c 10c")
	Durak.throw(p, 0, _c("7s"))
	_check(Durak.leave(p, 1) and p.stage == "play" and p.att == 2 and p.def == 0 and p.table.is_empty(), "one leaves, two go on: %s" % [p])
	_check(Durak.leave(p, 0) and p.end == "left" and p.fool == 1, "who leaves the last one alone is the fool")


## Whole parties by moves at random, in both rules, two to six players: no card is lost, they end, and somebody is always
## waited for.
func _test_whole_parties() -> void:
	var ends := {}
	var bad := ""
	for round in 60:
		var seats := 2 + round % 5
		var p := Party.begin("durak", "pass" if round % 2 else "throw", 0, 1, "", 0.0, 0.0)
		p.who = range(1, seats + 1)
		p.names = p.who.map(str)
		Durak.deal(p)
		var steps := 0
		while p.stage == "play" and steps < 3000 and bad == "":
			steps += 1
			var waited: Array = Durak.waits(p)
			if waited.is_empty() or Party.clean(JSON.parse_string(JSON.stringify(p))) != p:
				bad = "party %d, step %d: %s" % [round, steps, p]
				break
			var s: int = waited[Dice.below(waited.size())]
			var hand: Array = p.hidden.hands[s]
			if Dice.below(40) == 0:
				Durak.time_out(p)
			elif Dice.below(300) == 0:
				Durak.leave(p, s)
			elif s == p.def:
				var card: int = hand[Dice.below(hand.size())]
				var on := Durak.can_beat(p, s, card)
				if not (Durak.pass_on(p, s, card) or not on.is_empty() and Durak.beat(p, s, on[0], card)) and Dice.below(6) == 0:
					Durak.take(p, s)
			else:
				var may := Durak.can_throw(p, s, hand)
				if may.is_empty() or not Durak.throw(p, s, may[Dice.below(may.size())]) or Dice.below(3) == 0:
					Durak.done(p, s)
		ends[p.end] = ends.get(p.end, 0) + 1
	_check(bad == "" and not ends.has("") and ends.get("fool", 0) > 30, "sixty parties at random go to their end: %s %s" % [ends, bad])


# --- The server -----------------------------------------------------------------------------------

func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	if not link.who in _s.players:
		_s.players.append(link.who)
	return link


func _open() -> void:
	var w := _flat(64)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))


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


func _party(key: Vector3i, slot := 0) -> Dictionary:
	return BoardGames.party_at(_s.placed.by_key(key), slot)


func _act(link, key: Vector3i, what: String, card := -1, on := -1) -> Variant:
	return _ask(link, Protocol.CARD_ACT, [key, 0, _party(key).get("n", 0), what, card, on])


func _table() -> Vector3i:
	return _s.placed.put("tools:card_table", Vector3i(12, 1, 10), {"by": 9}).key


func _test_server() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var c := _who(3, "Вера")
	var key := _table()
	for bad: Array in [[key, 0, "whist", "throw", 60, 0], [key, 0, "durak", "x", 60, 0], [key, 0, "durak", "throw", 7, 0], [key, 1, "durak", "throw", 60, 0]]:
		_check(_ask(a, Protocol.CARD_BEGIN, bad) == false, "no such party: %s" % [bad])
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 0, -1]) == false, "no chess at a card table")
	_check(_ask(a, Protocol.CARD_BEGIN, [key, 0, "durak", "throw", 60, 0]) == true and _act(a, key, "start") == false, "one waits for others")
	_check(_ask(b, Protocol.CARD_BEGIN, [key, 0, "durak", "throw", 60, 0]) == false and _ask(b, Protocol.CARD_JOIN, [key, 0, 0]) == true
		and _ask(b, Protocol.CARD_JOIN, [key, 0, 0]) == false, "another sits down, once")
	_check(_act(c, key, "start") == false and _ask(c, Protocol.CARD_JOIN, [key, 0, 0]) == true and _act(c, key, "leave") == true and _party(key).who == [1, 2], "a third one sits down and stands up")
	for who: PlayerLink in [b, c]:
		_check(_ask(who, Protocol.BOARD_JOIN, [key, 0]) == false and _ask(who, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == false
			and _ask(who, Protocol.BOARD_SAY, [key, 0, "resign"]) == false and _party(key).who == [1, 2], "the asks of a board do nothing to a party of cards")
	_check(_act(b, key, "start") == true and _party(key).stage == "play", "they begin")
	_check(_ask(c, Protocol.CARD_JOIN, [key, 0, 0]) == false and _ask(c, Protocol.CARD_HAND, [key, 0]) == [] and _act(c, key, "take") == false, "nobody else comes in, or sees a hand")
	var links := [a, b]
	var hand: Array = _ask(a, Protocol.CARD_HAND, [key, 0])
	_check(hand.size() == 2 and hand[1] == _party(key).hidden.hands[0], "each is told their own cards")
	var steps := 0
	while _party(key).stage == "play" and steps < 2000:
		steps += 1
		var p := _party(key)
		var s: int = Durak.waits(p)[0]
		var cards: Array = _ask(links[s], Protocol.CARD_HAND, [key, 0])[1]
		if s == p.def:
			var beaten := false
			for card: int in cards:
				var on := Durak.can_beat(p, s, card)
				if not on.is_empty():
					beaten = _act(links[s], key, "beat", card, on[0])
					break
			if not beaten:
				_check(_act(links[s], key, "take") == true, "they take")
		else:
			var may := Durak.can_throw(p, s, cards)
			_check(_act(links[s], key, "throw", may[0]) == true, "they throw")
	_check(_party(key).stage == "over" and steps > 10, "a whole party by requests: %d" % steps)
	var fool: int = _party(key).fool
	_check(_act(b, key, "again") == true and _party(key).who == [2] and _party(key).stage == "seats" and _party(key).fool == fool, "one more, the fool is remembered")
	_s.players.erase(b.who)
	_ask(a, Protocol.CARD_JOIN, [key, 0, 0])
	_check(_act(a, key, "start") == false and _party(key).who == [1], "who is in the world no more does not play")
	_check(_act(a, key, "leave") == true and _party(key).is_empty(), "the last one stands up: the table is free")
	_close([a, b, c])


## What of a party goes to the players, and what the save keeps.
func _test_told() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key := _table()
	_ask(a, Protocol.CARD_BEGIN, [key, 0, "durak", "throw", 0, 0])
	_ask(b, Protocol.CARD_JOIN, [key, 0, 0])
	_act(a, key, "start")
	var e: Dictionary = _s.placed.by_key(key)
	var told: Dictionary = Placed.told(e)
	_check(e.parties[0].has("hidden") and told.parties.size() == 1 and not told.parties[0].has("hidden") and not str(told).contains("hands"),
		"no player is told what lies hidden")
	_check(not str(Placed.far_record(e, true)).contains("parties"), "from afar nothing at all")
	var more := Placed.more_of(JSON.parse_string(JSON.stringify(Placed.saved(e))))
	var again: Dictionary = _s.placed.put("tools:card_table", Vector3i(20, 1, 20), more)
	_check(again.parties[0] == e.parties[0], "the save has all of it")
	var bare: Dictionary = _s.placed.put("tools:card_table", Vector3i(30, 1, 30), Placed.more_of(told))
	_check(Party.going(bare.parties[0]), "a copy shows the party")
	_s.card_games.step(1.0)
	_check(_s.placed.by_key(bare.key).get("parties", [{}])[0].is_empty() and Party.going(_party(key)), "on a server a party without its cards is over")
	var broken: Dictionary = e.parties[0].duplicate(true)
	broken.hidden.hands[0][0] = broken.hidden.hands[1][0]
	_check(not Party.clean(broken).has("hidden") and Party.clean({"game": "durak"}).is_empty() and Party.clean(broken.merged({"who": [1]}, true)).is_empty(), "a spoilt record is not believed")
	_close([a, b])


func _test_clock() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key := _table()
	var games = _s.card_games
	games.begin(a.who, _s.placed.by_key(key), 0, "durak", "throw", 30, 0, 100.0)
	games.join(b.who, _s.placed.by_key(key), 0, 0, 100.0)
	games.act(a.who, _s.placed.by_key(key), 0, 2, "start", -1, -1, 100.0)
	var p := _party(key)
	_check(is_equal_approx(CardGames.left(p, 110.0), 20.0), "twenty seconds left of thirty")
	games.step(129.0)
	_check(_party(key).table.is_empty(), "there is time yet")
	games.step(131.0)
	p = _party(key)
	_check(p.table.size() == 1 and p.idle[p.att], "whose time is out leads the least card")
	games.step(150.0)
	_check(_party(key).table.size() == 1, "the other has a time of their own")
	for i in 400:
		games.step(200.0 + i * 40.0)
	_check(_party(key).stage == "over", "a party left by both goes to its end by itself")
	_close([a, b])


## A pack laid on a common table.
func _test_pack_on_table() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var e: Dictionary = _s.placed.put("tools:table", Vector3i(11, 1, 10), {})
	var key: Vector3i = e.key
	a.who.inventory.add("tools:card_deck", 1)
	a.who.hands = ["tools:card_deck", ""]
	a.who.active = 0
	_check(_s.placed.tap_top(a.who, e, e.cell), "a pack is laid on the table")
	e = _s.placed.by_key(key)
	var slot: int = e.top.find("tools:card_deck")
	_check(_ask(a, Protocol.CARD_BEGIN, [key, slot, "durak", "pass", 0, 0]) == true and _ask(b, Protocol.CARD_JOIN, [key, slot, 0]) == true, "and played with")
	_ask(a, Protocol.CARD_ACT, [key, slot, 0, "start", -1, -1])
	_check(not _s.placed.tap_top(a.who, _s.placed.by_key(key), e.cell), "not taken from under a party")
	_ask(a, Protocol.CARD_ACT, [key, slot, 0, "leave", -1, -1])
	_check(_party(key, slot).end == "left" and _s.placed.tap_top(a.who, _s.placed.by_key(key), e.cell) and a.who.inventory.count("tools:card_deck") == 1, "after it, it is")
	_close([a, b])


## What is told while the window is shut.
func _test_news() -> void:
	var seats := Party.begin("durak", "throw", 0, 1, "Аня", 0.0, 0.0)
	var p := _laid(["7s 8s", "9s 6h", "7d Kc"], "6s 6c")
	_check(BoardPlay.card_news(seats, p, 1) == "[card_dealt]" and BoardPlay.card_news(seats, p, -1) == "" and BoardPlay.lain(seats, p), "the cards are dealt")
	var after: Dictionary = p.duplicate(true)
	Durak.throw(after, 0, _c("7s"))
	_check(BoardPlay.card_news(p, after, 1) == "[card_your_turn]" and BoardPlay.card_news(p, after, 2) == "" and BoardPlay.lain(p, after), "it is one's turn")
	var over: Dictionary = after.merged({"stage": "over", "end": "fool", "fool": 2}, true)
	_check("x" in BoardPlay.card_news(after, over, 0) and BoardPlay.card_news(over, over, 0) == "", "it is over, told once")


## The cards on the table in the world.
func _test_model() -> void:
	_check(CardTableModel.text({}) == "k", "a pack nobody plays with")
	var p := _laid(["7s 8s 9c 10c", "9s", "7d Kc"], "6h 6s 6c")
	Durak.throw(p, 0, _c("7s"))
	_check(CardTableModel.text(p) == "k312/1r/i-", "what is seen of the party: %s" % CardTableModel.text(p))
	for large: bool in [true, false]:
		var m = preload("res://src/client/view/models/voxel_model.gd").new()
		p.table = [[1, 2], [3, 4], [5, 6], [7, 8], [9, 10], [11, 12]]
		CardTableModel.lay(m, CardTableModel.text(p), Vector3i.ZERO, large)
		var most := 32 if large else 8
		_check(m.voxels.keys().all(func(v: Vector3i) -> bool: return v.x >= 0 and v.z >= 0 and v.x < most and v.z < most), "the cards stay on the table, large %s" % large)


## What the window reads of Main.
class Game:
	extends RefCounted
	signal added(e: Dictionary)
	signal renewed(e: Dictionary, whose: bool)
	var placed = self
	var link = self
	var land = self
	var clock = self
	var instruments = self
	var net = self
	var settings = null
	var character = self
	var branches := 86
	var thing := {}
	var asked: Array = []

	func by_key(_key: Vector3i) -> Dictionary:
		return thing

	func count(_id: String) -> int:
		return branches

	func my_id(_none := 0) -> int:
		return 1

	func may_build_on(_cell: Vector3i) -> bool:
		return true

	func now() -> float:
		return 1.0

	func server_now() -> float:
		return 0.0

	func request(kind: String, args: Array):
		asked.append([kind, args])
		return self

	func then(_done: Callable):
		return self


func _test_window() -> void:
	var g := Game.new()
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
	var hold := func(p: Dictionary, s: int) -> void: w._got_hand([p.drawn[s], p.hidden.hands[s]])
	_check(pressed.call("[card_sit_down]") and g.asked[-1] == [Protocol.CARD_BEGIN, [Vector3i(3, 1, 3), 0, "durak", "throw", 60, 0]], "a party is begun: %s" % [g.asked])
	show.call(Party.begin("durak", "throw", 60, 1, "Аня", 0.0, 1.0))
	_check(not pressed.call("[card_start]") and pressed.call("[card_stand_up]") and g.asked[-1][1][3] == "leave", "one waits, or stands up")
	var p := _laid(["7s 8s 9c", "9s 6h 8d Kc", "7d Kd"], "6s 6c", "pass")
	show.call(p)
	_check(g.asked[-1][0] == Protocol.CARD_HAND and w.playable().is_empty(), "the hand is asked for")
	hold.call(p, 0)
	_check(w.playable().size() == 3 and w._held() == _cards("7s 8s 9c"), "any card leads: %s" % [w._held()])
	w.play(_c("7s"))
	_check(g.asked[-1][0] == Protocol.CARD_ACT and g.asked[-1][1].slice(3) == ["throw", _c("7s"), -1] and w._held() == _cards("8s 9c") and w.playable().is_empty(), "it is thrown and gone from the hand")
	w._done(false, _c("7s"))
	_check(w._held().size() == 3, "refused, it comes back")
	# She beats now: seat 1 is hers.
	Durak.throw(p, 0, _c("7s"))
	p.who = [2, 1, 3]
	show.call(p)
	hold.call(p, 1)
	_check(w.playable() == _cards("9s 6h"), "what beats is lit, what does not is not: %s" % [w.playable()])
	var n := g.asked.size()
	w.play(_c("8d"))
	_check(g.asked.size() == n, "a card that beats nothing is not played")
	w.play(_c("9s"))
	_check(g.asked[-1][1].slice(3) == ["beat", _c("9s"), _c("7s")], "one that beats the only card there is played at once")
	w._done(false, _c("9s"))
	p.hidden.hands[1] = _cards("7h Kc")
	p.count[1] = 2
	p.drawn[1] += 1
	show.call(p)
	hold.call(p, 1)
	n = g.asked.size()
	w.play(_c("7h"))
	_check(g.asked.size() == n and w._picked == _c("7h") and pressed.call("[durak_pass_on]") and g.asked[-1][1].slice(3, 5) == ["pass", _c("7h")], "one that beats and passes on is asked about")
	w._done(false, _c("7h"))
	w._beat_on(_c("7s"))
	_check(g.asked[-1][1].slice(3) == ["beat", _c("7h"), _c("7s")], "a touch of the card on the table beats it with the only one that can")
	w._done(false, _c("7h"))
	_check(pressed.call("[durak_take]") and g.asked[-1][1][3] == "take", "or it is taken")
	n = g.asked.size()
	pressed.call("[card_leave]")
	_check(g.asked.size() == n and pressed.call("[card_leave]") and g.asked[-1][1][3] == "leave", "leaving is asked twice")
	var hand := CardWindow.Hand.new(0)
	hand.size = Vector2(332, 140)
	hand.show_cards(range(26), [], -1, true)
	_check(hand._rows() == 3 and hand.card_at(hand.place(25) + Vector2(5, 5)) == 25 and hand.card_at(hand.place(0) + Vector2(5, 5)) == 0 and hand.place(8).x + 52 <= 332, "a large hand lies in rows")
	hand.free()
	show.call(p.merged({"stage": "over", "end": "fool", "fool": 2}, true))
	_check("x" in w._says.text and pressed.call("[card_again]") and g.asked[-1][1][3] == "again", "it is over, once more: %s" % w._says.text)
	_check(pressed.call("[board_new_game]") and w._setting_up(), "or another one is set up")
	screen.free()


## A window with party `p`, its player in seat 0 holding `hand`.
func _shown(g: Game, p: Dictionary):
	g.thing = {"item": "tools:card_table", "key": Vector3i(3, 1, 3), "cell": Vector3i(3, 1, 3), "parties": [Party.open(p)]}
	var w := CardWindow.new(g, g.thing, 0)
	var screen := Control.new()
	screen.size = Vector2(400, 869)
	screen.add_child(w)
	w.size = screen.size
	w._ready()
	w.moves.always = true
	w._got_hand([p.drawn[0], p.hidden.hands[0].duplicate()])
	return w


## Cards go from place to place: the one played at once, the last of an attack before the table is swept, those drawn after it.
func _test_moves() -> void:
	var p := _laid(["7s 8d 9c", "9s Kc"], "6s 6c 10c Jc Qd Kd Ad 7c 8c 9d")
	var g := Game.new()
	var w: CardWindow = _shown(g, p)
	var show := func(party: Dictionary) -> void:
		party.n += 1
		g.thing.parties = [Party.open(party).duplicate(true)]
		g.renewed.emit(g.thing, false)
	var flights = w.moves.flights
	_check(not flights.busy(), "nothing moves in a party one comes to")
	w.play(_c("7s"))
	_check(flights.hides(_c("7s")), "a card played sets out at once")
	w._done(false, _c("7s"))
	_check(not flights.busy() and w._held().size() == 3, "refused, it is back in the hand")
	w.play(_c("7s"))
	Durak.throw(p, 0, _c("7s"))
	show.call(p)
	w._got_hand([p.drawn[0], p.hidden.hands[0].duplicate()])
	_check(flights._all.size() == 1, "the server's word of it sends no second one")
	for i in 20:
		flights._process(0.05)
	_check(not flights.busy(), "it has come, and lies there")
	# Beaten with the last card that can be: the table is clear in the same word, and all draw.
	Durak.beat(p, 1, _c("7s"), _c("9s"))
	Durak.done(p, 0)
	_check(p.table.is_empty() and p.off == [[_c("7s"), _c("9s")]] and p.off_to == Party.NONE, "what lay there last is told: %s" % [p.off])
	show.call(p)
	w._got_hand([p.drawn[0], p.hidden.hands[0].duplicate()])
	_check(flights._all.filter(func(one: Dictionary) -> bool: return one.card == _c("9s")).size() == 2, "the card that beat comes, then goes")
	var drew: Array = p.hidden.hands[0].filter(func(c: int) -> bool: return not c in _cards("8d 9c"))
	_check(drew.size() == 4 and drew.all(flights.hides), "the cards drawn are on their way into the hand: %s" % [drew])
	for i in 80:
		flights._process(0.05)
	_check(not flights.busy() and w._held().size() == 6, "and come")
	w.get_parent().free()
	# The last card of a party is seen on its table before the end's page clears it.
	p = _laid(["7s 8d", "9s", "Kc"], "")
	p.gone[2] = true
	w = _shown(g, p)
	Durak.throw(p, 0, _c("7s"))
	show.call(p)
	Durak.beat(p, 1, _c("7s"), _c("9s"))
	show.call(p)
	_check(p.stage == "over" and w.moves.end_table.table == [[_c("7s"), _c("9s")]] and w.cloth._p.table.size() == 1, "the end: %s %s" % [p.stage, w.moves.end_table.get("table")])
	w._process(2.0)
	_check(w.moves.end_table.is_empty() and w.cloth._p.is_empty(), "then it is cleared")
	w.get_parent().free()


## A world played alone tells of no names: one's own stands on the table all the same.
func _test_names() -> void:
	var was := ServerList.path
	ServerList.path = "user://test_names.cfg"
	ServerList.set_player_name("Мира")
	var p := _laid(["7s", "9s", "8s"], "6s")
	p.names = ["", "Боря", ""]
	var e := {"parties": [p]}
	_check(BoardPlay.party_of(e, 0, 1).names == ["Мира", "Боря", Lang.t("[player_n2]")] and p.names[0] == "", "a seat without a name gets one: %s" % [BoardPlay.party_of(e, 0, 1).names])
	DirAccess.remove_absolute(ServerList.path)
	ServerList.path = was
