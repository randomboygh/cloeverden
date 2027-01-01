extends "res://tests/unit/people/board_games_test.gd"
## The bots at draughts and chess (BoardBots, BoardMind): they know every move the rules do, find a mate and what can be taken, play whole
## parties against each other by the rules, and one is played with on the server and picked in the window.

const BoardBots := preload("res://src/shared/game/placed/board_bots.gd")
const BoardMind := preload("res://src/shared/game/people/board_mind.gd")
const ChessMind := preload("res://src/shared/game/people/chess_mind.gd")
const DraughtsMind := preload("res://src/shared/game/people/draughts_mind.gd")
const LONG := 1000000000


func run() -> void:
	_test_same_moves()
	_test_finds()
	_test_bit_by_bit()
	_test_whole_parties()
	_test_with_a_player()
	_test_draw()
	_test_picked()


## The moves of `mind` in position `p`. An Array: the loop of `_test_same_moves` straight over the packed one brings
## the engine down (4.5.1).
func _list(mind, p: Array) -> Array:
	var moves = mind.moves(p, false)
	return Array(moves)


## The moves of `mind` in position `p` as the rules write them, those that leave the king to be taken left out, sorted.
func _named(mind, p: Array) -> Array:
	var out := []
	for m: Variant in _list(mind, p):
		if m is String:
			out.append(m)
			continue
		mind.moves(mind.after(p, m), true)
		if not mind.taken:
			out.append(Chess.square(m >> 6 & 63) + Chess.square(m & 63))
	out.sort()
	return out


## Over parties played at random the minds find the same moves as the rules, and come by them to the same positions.
func _test_same_moves() -> void:
	seed(7)
	var wrong := 0
	var seen := 0
	for i in 24:
		var game: String = Party.GAMES[i % 3]
		var s := Party.first(game)
		for n in 90:
			var mind = ChessMind.new(s) if game == "chess" else DraughtsMind.new(s)
			var p: Array = mind.from(s)
			# A pawn becomes a queen in a bot's thoughts, never less.
			var allowed := {}
			for m: String in Party.rules(game).legal(s):
				allowed[m.left(4) if game == "chess" else m] = true
			var names := allowed.keys()
			names.sort()
			if _named(mind, p) != names:
				wrong += 1
			for m: Variant in _list(mind, p):
				var q: Array = mind.after(p, m)
				var name: String = m if m is String else Chess.square(m >> 6 & 63) + Chess.square(m & 63) + ("q" if m & ChessMind.QUEENS else "")
				var t: Dictionary = Party.rules(game).after(s, name)
				seen += 1
				if q[0] != t.b or q[1] != t.side or q[-1] != mind.from(t)[-1] or game == "chess" and q[2] != t.castle:
					wrong += 1
			if not Party.rules(game).ended(s).is_empty():
				break
			var all: Array = Party.rules(game).legal(s)
			s = Party.rules(game).after(s, all[randi() % all.size()])
	_check(wrong == 0 and seen > 10000, "%d of %d moves are not as the rules have them" % [wrong, seen])


func _found(game: String, s: Dictionary, deep: int) -> BoardMind:
	var m := BoardMind.new(game, s, deep, 0)
	m.think(LONG)
	return m


func _test_finds() -> void:
	_check(_found("chess", _fen("6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1"), 2).choice() == "d1d8", "a mate in one move")
	var two := _found("chess", _fen("7k/8/8/8/8/8/R7/1R4K1 w - - 0 1"), 4)
	_check(two.worth > BoardMind.SURE, "a mate in two is seen: %d" % two.worth)
	_check(_found("chess", _fen("4k3/8/8/3q4/8/2N5/8/4K3 w - - 0 1"), 2).choice() == "c3d5", "a queen left to be taken")
	_check(not _found("chess", _fen("4k3/8/2p5/3p4/8/8/8/3QK3 w - - 0 1"), 1).choice() == "d1d5", "not a pawn that is guarded")
	_check(_found("chess", _fen("7k/5Q2/8/8/8/8/8/K7 b - - 0 1"), 3).choice() == "", "no move where there is none")
	var s := _draughts(["c3", "e3", "g1"], ["f6", "d6", "h8"], 0)
	_check(_found("russian", s, 6).choice() in Draughts.legal(s), "a move at draughts")
	_check(_found("russian", _draughts(["c3", "e3"], ["d4"], 0), 4).worth > BoardMind.SURE, "taking the last man wins")


## Cut into bits of a few positions it comes to the same.
func _test_bit_by_bit() -> void:
	var s := Party.first("chess")
	for m: String in ["e2e4", "e7e5", "g1f3", "b8c6"]:
		s = Chess.after(s, m)
	var whole := _found("chess", s, 2)
	var bits := BoardMind.new("chess", s, 2, 0)
	var n := 0
	while not bits.think(1) and n < 100000:
		n += 1
	_check(n > 100 and bits.worth == whole.worth and bits.looked == whole.looked and bits._choice == whole._choice, "the same in %d bits" % n)


## The stronger bot beats the weak one.
func _test_whole_parties() -> void:
	for game: String in Party.GAMES:
		var s := Party.first(game)
		var refused := 0
		var n := 0
		while Party.rules(game).ended(s).is_empty() and n < 300:
			var level: Dictionary = BoardBots.LEVELS[1 if s.side == 0 else 0]
			var mind := BoardMind.new(game, s, level.deep[0 if game == "chess" else 1], level.spread)
			mind.think(LONG)
			if not mind.choice() in Party.rules(game).legal(s):
				refused += 1
				break
			s = Party.rules(game).after(s, mind.choice())
			n += 1
		_check(refused == 0, "%s: nothing against the rules in %d moves" % [game, n])
		var own := 0
		for p: int in s.b:
			own += 0 if p == 0 else (1 if p < Chess.DARK else -1)
		_check(own >= 0 or Party.rules(game).ended(s)[0] == 0, "%s: the stronger one is not behind: %d" % [game, own])


## The bots of the server think and speak for `secs` from `t` on.
func _let(t: float, secs: float) -> float:
	for i in int(secs / 0.5):
		_s.board_games.think()
		t += 0.5
		_s.board_games.step(t)
	return t


func _test_with_a_player() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key: Vector3i = _s.placed.put("tools:game_table", Vector3i(8, 1, 6)).key
	a.requests.may_cheat = false
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 1, 1]) == false and _party(key).is_empty(), "no bot where one may not cheat")
	a.requests.may_cheat = true
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 1, 1]) == true, "a bot sits down at once")
	var p := _party(key)
	_check(Party.going(p) and p.who == [Party.BOT_ID + 1, 1] and BoardBots.side(p) == 0 and Party.name_of(p, 1) == "Аня", "it has the other side")
	_check(_ask(b, Protocol.BOARD_JOIN, [key, 0]) == false, "the seat is taken")
	var t: float = p.at
	_let(t, 0.5)
	_check(Party.moves(_party(key)).is_empty(), "it does not move at once")
	t = _let(t, 20.0)
	_check(Party.moves(_party(key)).size() == 1 and Party.said(_party(key)).size() == 1, "then it moves, once: %s" % _party(key).moves)
	_check(_ask(a, Protocol.BOARD_MOVE, [key, 0, 1, "e7e5"]) == true, "she answers")
	t = _let(t, 20.0)
	_check(Party.moves(_party(key)).size() == 3, "and it goes on: %s" % _party(key).moves)
	# What a save keeps is enough to go on.
	_check(Party.clean(_party(key)).who == _party(key).who and BoardBots.side(Party.clean(_party(key))) == 0, "the bot is in the save")
	_ask(a, Protocol.BOARD_SAY, [key, 0, "resign"])
	_let(t, 2.0)
	_check(_party(key).won == 0 and _s.board_games._watched.is_empty() and _s.board_games.bots._minds.is_empty(), "nothing is thought of after the end")
	_close([a, b])


func _test_draw() -> void:
	_open()
	var a := _who(1, "Аня")
	var key: Vector3i = _s.placed.put("tools:game_table", Vector3i(8, 1, 6)).key
	a.requests.may_cheat = true
	_ask(a, Protocol.BOARD_BEGIN, [key, 0, "russian", 0, 0, 0])
	_ask(a, Protocol.BOARD_SAY, [key, 0, "draw"])
	var t := _let(_party(key).at, 4.0)
	_check(_party(key).offer == -1 and _party(key).end == "", "a draw at the start is turned down")
	_s.board_games.bots._worth[[key, 0]] = BoardBots.WORSE - 1
	_ask(a, Protocol.BOARD_SAY, [key, 0, "draw"])
	_let(t, 4.0)
	_check(_party(key).end == "agreed", "one that stands badly takes it")
	_close([a])


func _test_picked() -> void:
	var g := Game.new()
	g.thing = {"item": "tools:game_table", "key": Vector3i(3, 1, 3), "cell": Vector3i(3, 1, 3), "parties": [{}]}
	var w := BoardWindow.new(g, g.thing, 0)
	var screen := Control.new()
	screen.size = Vector2(400, 869)
	screen.add_child(w)
	w.size = screen.size
	w._ready()
	_check(BoardWindow.RIVALS.size() == Party.BOTS.size() + 1, "a row for each bot")
	BoardWindow._rival = 3
	w._show()
	_check(w._choices.rows.size() == 3 and w._says.text == Lang.t("[board_for_two]") and w._level() == -1, "no bots while «Testing» has them off")
	g.settings = Switches.new()
	w._show()
	_check(w._choices.rows.size() == 4, "a row for the rival once it has them on")
	_check(w._says.text == Lang.t("[board_with_bot]"), "nobody is waited for")
	w._begin()
	_check(g.asked[-1][1][5] == 2, "the strongest is asked for: %s" % [g.asked[-1]])
	BoardWindow._rival = 0
	w._begin()
	_check(g.asked[-1][1][5] == -1, "or whoever comes")
	screen.free()


class Switches:
	extends RefCounted
	var card_bots := true

	func may_cheat() -> bool:
		return true
