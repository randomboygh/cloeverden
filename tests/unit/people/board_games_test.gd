extends "res://tests/unit/test_case.gd"
## Draughts and chess on a board set down: the rules (every move counted against the known numbers, how moves are written,
## how a game ends), a party begun, joined, played and ended on the server (BoardGames), its clock, what a save and a
## client's copy keep of it, and the pieces standing on the board in the world (BoardModel).

const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const Draughts := preload("res://src/shared/game/people/draughts_rules.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const BoardModel := preload("res://src/client/view/models/board_model.gd")
const Look := preload("res://src/client/ui/things/board_look.gd")
const BoardWindow := preload("res://src/client/ui/things/board_window.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")

const CELL := WorldData.CELL
const MATE := ["f2f3", "e7e5", "g2g4", "d8h4"]

var _s: Session
var _n := 0


func run() -> void:
	_test_counts()
	_test_written()
	_test_chess_ends()
	_test_draughts()
	_test_clean()
	_test_party()
	_test_draw_and_resign()
	_test_clock()
	_test_stale()
	_test_board_on_table()
	_test_kept()
	_test_models()
	_test_touch()
	_test_taken()
	_test_news()
	_test_window()
	_test_moves()


## How many ways there are to make `n` moves from `s`.
func _ways(rules, s: Dictionary, n: int) -> int:
	var list: Array = rules.legal(s)
	if n == 1:
		return list.size()
	var sum := 0
	for m: String in list:
		sum += _ways(rules, rules.after(s, m), n - 1)
	return sum


## A chess position by its FEN.
func _fen(text: String) -> Dictionary:
	var p := text.split(" ")
	var b := PackedByteArray()
	b.resize(64)
	var i := 0
	for c in p[0].replace("/", ""):
		if c.is_valid_int():
			i += c.to_int()
		else:
			b[i] = " pnbrqk".find(c.to_lower()) + (Chess.DARK if c == c.to_lower() else 0)
			i += 1
	var open := 0
	for k in 4:
		if "KQkq"[k] in p[2]:
			open |= 1 << k
	return {"b": b, "side": 0 if p[1] == "w" else 1, "castle": open, "pass": Chess.square_of(p[3]), "quiet": 0, "seen": {}}


## The moves of chess and draughts, counted: the numbers are those every engine is tested by.
func _test_counts() -> void:
	_check(_ways(Chess, Chess.start(), 3) == 8902, "chess from the start")
	_check(_ways(Chess, _fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -"), 2) == 2039, "castling, pins, taking in passing")
	_check(_ways(Chess, _fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -"), 3) == 2812, "taking in passing that would open the king")
	_check(_ways(Chess, _fen("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq -"), 2) == 264, "promotion under check")
	_check(_ways(Chess, _fen("rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ -"), 2) == 1486, "promotion with a taking")
	_check(_ways(Draughts, Draughts.start(false), 5) == 7482, "Russian draughts from the start")
	_check(_ways(Draughts, Draughts.start(true), 5) == 7361, "English draughts from the start")


func _said(rules, s: Dictionary, moves: Array) -> Array:
	var out := []
	for m: String in moves:
		_check(m in rules.legal(s), "%s is allowed" % m)
		out.append(rules.written(s, m))
		s = rules.after(s, m)
	return out


func _test_written() -> void:
	_check(_said(Chess, Chess.start(), ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5", "a7a6", "b5c6", "d7c6", "e1g1"])
		== ["e4", "e5", "Nf3", "Nc6", "Bb5", "a6", "Bxc6", "dxc6", "O-O"], "moves of chess as they are written down")
	_check(_said(Chess, Chess.start(), MATE)[3] == "Qh4#", "a mate has its sign")
	_check(Chess.written(_fen("4k3/P7/8/8/8/8/8/R3K2R w KQ -"), "a7a8q") == "a8=Q+", "a promotion with check")
	_check(Chess.written(_fen("4k3/8/8/8/8/8/4K3/R6R w - -"), "a1d1") == "Rad1", "which of two rooks")
	_check(_said(Draughts, Draughts.start(false), ["c3d4", "d6c5", "b2c3", "f6g5"]) == ["c3-d4", "d6-c5", "b2-c3", "f6-g5"], "moves of draughts")


func _ended_by(rules, s: Dictionary) -> Array:
	return rules.ended(s)


func _test_chess_ends() -> void:
	var s := Chess.start()
	for m: String in MATE:
		_check(_ended_by(Chess, s).is_empty(), "not over before the mate")
		s = Chess.after(s, m)
	_check(_ended_by(Chess, s) == [1, "mate"], "the dark ones mate: %s" % [_ended_by(Chess, s)])
	_check(_ended_by(Chess, _fen("7k/5Q2/6K1/8/8/8/8/8 b - -")) == [-1, "stalemate"], "a stalemate is a draw")
	_check(_ended_by(Chess, _fen("7k/8/6K1/8/8/8/8/2B5 b - -")) == [-1, "bare"], "a bishop alone cannot win")
	s = Chess.start()
	for m: String in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6", "f3g1", "f6g8"]:
		s = Chess.after(s, m)
	_check(_ended_by(Chess, s) == [-1, "repeated"], "the same position a third time")


func _draughts(light: Array, dark: Array, side: int, english := false) -> Dictionary:
	var s := Draughts.start(english)
	var b := PackedByteArray()
	b.resize(64)
	for list: Array in [light, dark]:
		for name: String in list:
			var dame := name.begins_with("K")
			b[Chess.square_of(name.right(2))] = (Draughts.DAME if dame else Draughts.MAN) + (Chess.DARK if list == dark else 0)
	return s.merged({"b": b, "side": side, "seen": {}}, true)


func _test_draughts() -> void:
	_check(Draughts.legal(_draughts(["c3", "g1"], ["d4", "f6"], 0)) == (["c3e5g7"] as Array[String]), "who can take must, to the end")
	_check(not Draughts.legal(_draughts(["e5"], ["d4"], 0, true)).any(func(m: String) -> bool: return m == "e5c3"), "an English man takes no way back")
	_check("e5c3" in Draughts.legal(_draughts(["e5"], ["d4"], 0)), "a Russian one does")
	var s := Draughts.after(_draughts(["a7"], ["h2"], 0), "a7b8")
	_check(s.b[Chess.square_of("b8")] == Draughts.DAME, "a man on the last row is a king")
	_check(Draughts.ended(_draughts(["a3"], ["b4", "c5"], 0)) == [1, "no_moves"], "who has no move has lost: %s" % [Draughts.ended(_draughts(["a3"], ["b4", "c5"], 0))])
	_check(Draughts.start(true).side == 1 and Party.turn(Party.begin("english", 0, 0, 1, "", 0.0, 0.0)) == 1, "the dark ones begin the English game")


## A record from a save or a socket: every field of its type and in its bounds.
func _test_clean() -> void:
	var p := Party.begin("chess", 5, 1, 7, "Аня", 10.0, 2.0)
	_check(Party.clean(JSON.parse_string(JSON.stringify(p))) == p, "a party comes back from a save as it was")
	for bad: Variant in [null, 5, [], {}, p.merged({"game": "go"}, true), p.merged({"who": [1]}, true), p.merged({"who": ["a", "b"]}, true), p.merged({"moves": 5}, true),
			p.merged({"left": [INF, 0.0]}, true), p.merged({"names": "ab"}, true)]:
		_check(Party.clean(bad).is_empty(), "no party: %s" % [bad])
	var odd := Party.clean(p.merged({"mins": 7, "end": "won", "won": 9, "offer": 40, "at": NAN, "moves": "e2e4 zz", "said": "e4"}, true))
	_check(odd.mins == 0 and odd.end == "" and odd.won == -1 and odd.offer == 1 and odd.at == 0.0 and odd.moves == "", "what is out of bounds is brought in: %s" % [odd])
	# Words that are no moves of the game do no harm to who looks at them.
	for game: String in Party.GAMES:
		for word: String in ["zz", "a", "e2", "e2e9", "e2e4e4e4", "????", "h8a1q", "e7e8k"]:
			var s := Party.position(Party.clean(p.merged({"game": game, "moves": word, "said": word}, true)))
			_check(s.b.size() == 64, "%s plays on after %s" % [game, word])


func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	return link


func _open() -> void:
	var w := _flat(64)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))


func _close(links: Array) -> void:
	for link in links:
		link.leave()
	_s.close()
	_s = null


func _ask(link, kind: String, args: Array) -> Variant:
	_n += 1
	link.requests._sparing_times.clear()
	return link.requests.handle(Protocol.request(kind, _n, args))[1]


func _party(key: Vector3i, slot := 0) -> Dictionary:
	return BoardGames.party_at(_s.placed.by_key(key), slot)


## A whole game of chess between two, a third looking on.
func _test_party() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var c := _who(3, "Вера")
	var key: Vector3i = _s.placed.put("tools:game_table", Vector3i(11, 1, 10), {"by": 9}).key
	var stool: Vector3i = _s.placed.put("tools:stool", Vector3i(9, 1, 8), {"by": 9}).key
	_check(_party(key).is_empty() and _ask(a, Protocol.BOARD_JOIN, [key, 0]) == false, "nobody plays yet")
	_check(_ask(a, Protocol.BOARD_BEGIN, [stool, 0, "chess", 0, 0, -1]) == false, "a stool is no board")
	for bad: Array in [[key, 1, "chess", 0, 0, -1], [key, -1, "chess", 0, 0, -1], [key, 0, "go", 0, 0, -1], [key, 0, "chess", 7, 0, -1], [key, 0, "chess", 0, 3, -1], [key, 0, "chess", 0, -1, -1],
			[key, 0, "chess", 0, 0, -2], [key, 0, "chess", 0, 0, 3]]:
		_check(_ask(a, Protocol.BOARD_BEGIN, bad) == false, "not begun: %s" % [bad])
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 0, -1]) == true and Party.waiting(_party(key)), "she sits down and waits")
	_check(_ask(a, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == false, "no move without a rival")
	_check(_ask(a, Protocol.BOARD_JOIN, [key, 0]) == false and _ask(b, Protocol.BOARD_BEGIN, [key, 0, "russian", 0, 0, -1]) == false, "she cannot be her own rival, nor is the board free")
	_check(_ask(b, Protocol.BOARD_JOIN, [key, 0]) == true and _party(key).names == ["Аня", "Боря"] and _party(key).who == [1, 2], "he sits down")
	_check(_ask(c, Protocol.BOARD_JOIN, [key, 0]) == false and _ask(c, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == false
		and _ask(c, Protocol.BOARD_SAY, [key, 0, "resign"]) == false, "a third one only looks on")
	_check(_ask(b, Protocol.BOARD_MOVE, [key, 0, 0, "e7e5"]) == false, "not his turn")
	_check(_ask(a, Protocol.BOARD_MOVE, [key, 0, 0, "e2e5"]) == false and _ask(a, Protocol.BOARD_MOVE, [key, 0, 1, "e2e4"]) == false, "no such move, nor a number ahead")
	for i in MATE.size():
		var link: PlayerLink = [a, b][i % 2]
		_check(_ask(link, Protocol.BOARD_MOVE, [key, 0, i, MATE[i]]) == true, "move %d" % i)
	var p := _party(key)
	_check(p.end == "mate" and p.won == 1 and p.said == "f3 e5 g4 Qh4#", "he won: %s" % [p])
	_check(_ask(a, Protocol.BOARD_MOVE, [key, 0, 4, "e2e4"]) == false and _ask(a, Protocol.BOARD_SAY, [key, 0, "resign"]) == false, "nothing after the end")
	_check(_ask(c, Protocol.BOARD_BEGIN, [key, 0, "russian", 10, 2, -1]) == true and _party(key).game == "russian" and 3 in _party(key).who, "a new party on the same board")
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "close"]) == false and _ask(c, Protocol.BOARD_SAY, [key, 0, "close"]) == true and _party(key).is_empty(),
		"one waiting for a rival is closed by who began it")
	_close([a, b, c])


func _started(a, b, game := "chess", mins := 0) -> Vector3i:
	var key: Vector3i = _s.placed.put("tools:game_table", Vector3i(11, 1, 10), {"by": 9}).key
	_ask(a, Protocol.BOARD_BEGIN, [key, 0, game, mins, 0, -1])
	_ask(b, Protocol.BOARD_JOIN, [key, 0])
	return key


func _test_draw_and_resign() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key := _started(a, b)
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "no_draw"]) == false and _ask(a, Protocol.BOARD_SAY, [key, 0, "tea"]) == false, "nothing to turn down")
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "draw"]) == true and _party(key).offer == 0 and _ask(a, Protocol.BOARD_SAY, [key, 0, "draw"]) == false, "she offers a draw, once")
	_check(_ask(b, Protocol.BOARD_SAY, [key, 0, "no_draw"]) == true and _party(key).offer == -1 and _party(key).end == "", "he turns it down")
	_ask(b, Protocol.BOARD_SAY, [key, 0, "draw"])
	_check(_ask(a, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"]) == true and _party(key).offer == -1, "a move turns it down too")
	_ask(b, Protocol.BOARD_SAY, [key, 0, "draw"])
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "draw"]) == true and _party(key).end == "agreed" and _party(key).won == -1, "a draw both want")
	_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 0, -1])
	_ask(b, Protocol.BOARD_JOIN, [key, 0])
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "resign"]) == true and _party(key).won == 1 and _party(key).end == "resign", "who gives up has lost")
	_close([a, b])


func _test_clock() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key := _started(a, b, "chess", 5)
	var games = _s.board_games
	var e := func() -> Dictionary: return _s.placed.by_key(key)
	var t: float = _party(key).at
	games.step(t + 1000.0)
	_check(_party(key).end == "", "the clock waits for the first moves of both")
	_check(games.move(a.who, e.call(), 0, 0, "e2e4", t + 5.0) and games.move(b.who, e.call(), 0, 1, "e7e5", t + 9.0) and _party(key).left == [300.0, 300.0], "they cost no time")
	# Nearly: the clock counts from the start, and a difference across a power of two (512 s) is rounded.
	_check(games.move(a.who, e.call(), 0, 2, "g1f3", t + 29.0) and is_equal_approx(_party(key).left[0], 280.0) and _party(key).left[1] == 300.0, "then a move costs its seconds: %s" % [_party(key).left])
	games.step(t + 328.0)
	_check(_party(key).end == "", "he has a second left")
	_check(not games.move(b.who, e.call(), 0, 3, "b8c6", t + 330.0) and _party(key).end == "time" and _party(key).won == 0, "a move after the time is a loss")
	_ask(a, Protocol.BOARD_BEGIN, [key, 0, "russian", 5, 0, -1])
	_ask(b, Protocol.BOARD_JOIN, [key, 0])
	t = _party(key).at
	games.move(a.who, e.call(), 0, 0, "c3d4", t)
	games.move(b.who, e.call(), 0, 1, "d6c5", t)
	# The server was started anew: its clock says other seconds.
	_s.placed.set_party(e.call(), 0, _party(key).merged({"run": 1, "at": 99999.0}, true))
	_check(Party.left(_party(key), 0, t + 50.0) == 300.0, "no time goes while the server is off")
	games.step(3.0)
	_check(_party(key).run == Party.RUN and _party(key).at == 3.0 and Party.left(_party(key), 0, 13.0) == 290.0, "it goes on from where it stood")
	games.step(400.0)
	_check(_party(key).end == "time" and _party(key).won == 1 and _party(key).left[0] == 0.0, "whose time is out has lost")
	games.step(401.0)
	_check(games._watched.is_empty(), "a party that is over is looked at no more")
	_close([a, b])


func _test_stale() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var c := _who(3, "Вера")
	var key := _started(a, b)
	_ask(a, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"])
	_check(_ask(a, Protocol.BOARD_SAY, [key, 0, "close"]) == false, "a party that goes on is not closed")
	var p := _party(key)
	_check(not BoardGames.may_close(p, 0, p.day + 2.9) and BoardGames.may_close(p, -1, p.day + 3.0), "three days without a move and anybody may")
	_s.placed.set_party(_s.placed.by_key(key), 0, p.merged({"day": p.day - 3.0}, true))
	_check(_ask(c, Protocol.BOARD_SAY, [key, 0, "close"]) == true and _party(key).end == "closed" and _party(key).won == -1, "it is closed with nobody winning")
	_close([a, b, c])


## A board laid on a common table.
func _test_board_on_table() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var e: Dictionary = _s.placed.put("tools:table", Vector3i(11, 1, 10), {"by": 1})
	var key: Vector3i = e.key
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, 0, "chess", 0, 0, -1]) == false, "a bare table is no board")
	a.who.inventory.add("tools:game_board", 1)
	a.who.hands = ["tools:game_board", ""]
	a.who.active = 0
	_check(_s.placed.tap_top(a.who, e, e.cell), "the board is laid on the table")
	e = _s.placed.by_key(key)
	var slot: int = e.top.find("tools:game_board")
	_check(slot >= 0 and e.parties.size() == e.top.size() and a.who.inventory.count("tools:game_board") == 0, "and lies there: %s" % [e.top])
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, slot, "russian", 0, 0, -1]) == true and _ask(b, Protocol.BOARD_JOIN, [key, slot]) == true, "a party is played on it")
	_check(_ask(a, Protocol.BOARD_BEGIN, [key, (slot + 1) % 4, "russian", 0, 0, -1]) == false, "not beside it")
	_check(not _s.placed.tap_top(a.who, _s.placed.by_key(key), e.cell) and _party(key, slot).who == [1, 2], "the board is not taken from under them")
	_ask(a, Protocol.BOARD_SAY, [key, slot, "resign"])
	_check(_s.placed.tap_top(a.who, _s.placed.by_key(key), e.cell) and a.who.inventory.count("tools:game_board") == 1, "after the party it is")
	_check(_s.placed.by_key(key).get("parties", []).is_empty(), "and its party went with it")
	_close([a, b])


## The save, a table moved, and a copy told of it.
func _test_kept() -> void:
	_open()
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	var key := _started(a, b)
	_ask(a, Protocol.BOARD_MOVE, [key, 0, 0, "e2e4"])
	var e: Dictionary = _s.placed.by_key(key)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Placed.record(e)))
	var more := Placed.more_of(d)
	_check(more.parties.size() == 1 and Party.clean(more.parties[0]) == _party(key), "a save keeps the party")
	var again: Dictionary = _s.placed.put("tools:game_table", Vector3i(20, 1, 20), more)
	_check(BoardGames.party_at(again, 0) == _party(key), "and gives it back")
	_check(not Placed.record(_s.placed.put("tools:game_table", Vector3i(30, 1, 30))).has("parties"), "a board nobody played on says nothing of it")
	_check(_s.placed.put("tools:stool", Vector3i(34, 1, 30), {"parties": [_party(key)]}).get("parties", []).is_empty(), "nor has a stool a party")
	_close([a, b])


func _test_models() -> void:
	var table := {"item": "tools:game_table", "cell": Vector3i.ZERO, "parties": [{}]}
	var places := BoardModel.places(table)
	_check(places.size() == 1 and places[0] == "c" + Chess.start().b.hex_encode(), "a fresh board shows chess set up")
	var p := Party.begin("russian", 0, 0, 1, "", 0.0, 0.0)
	table.parties = [p]
	_check(BoardModel.places(table)[0].begins_with("d"), "one of a party of draughts its men")
	var on := {"item": "tools:table", "cell": Vector3i.ZERO, "top": ["", "tools:game_board", "tools:table_jug" if Items.has("tools:table_jug") else "", ""], "parties": [{}, {}, {}, {}]}
	places = BoardModel.places(on)
	_check(places[0] == "" and places[1] != "" and places[2] == "", "only where a board lies: %s" % [places])
	_check(BoardModel.places({"item": "tools:stool", "cell": Vector3i.ZERO}).is_empty(), "a stool has none")
	var bare = preload("res://src/client/view/models/voxel_props.gd").prop("game_table")
	var set = BoardModel.with_pieces(bare, "tools:game_table", BoardModel.places(table))
	# 24 men, each on a square of 2 by 2 voxels.
	_check(set.voxels.size() == bare.voxels.size() + 24 * 4, "every man stands on it: %d" % (set.voxels.size() - bare.voxels.size()))


## A piece moved on the board of the window by touches.
func _test_touch() -> void:
	var look := Look.new()
	var made: Array = []
	look.made.connect(func(m: String) -> void: made.append(m))
	var at := func(name: String) -> int: return Chess.square_of(name)
	look.show_position("chess", Chess.start(), "", true, false)
	look.touch(at.call("e2"))
	_check(look._targets().keys().size() == 2 and look._targets().has(at.call("e4")), "a pawn may go one or two squares")
	look.touch(at.call("d1"))
	_check(look._path.is_empty() or look._path == [at.call("e2")], "a queen shut in is not picked")
	look.touch(at.call("g1"))
	look.touch(at.call("f3"))
	_check(made == ["g1f3"], "another piece picked and moved: %s" % [made])
	look.show_position("chess", Chess.start(), "", false, false)
	_check(not look.touch(at.call("e2")) and look._path.is_empty(), "one who may not move picks nothing")
	made.clear()
	look.show_position("chess", _fen("1n2k3/P7/8/8/8/8/8/4K3 w - -"), "", true, false)
	look.touch(at.call("a7"))
	look.touch(at.call("a8"))
	_check(made.is_empty() and look._becomes.size() == 4, "a pawn on the last row asks what it becomes")
	look.touch(at.call("a7"))
	_check(made == ["a7a8n"], "a knight, on the second square: %s" % [made])
	made.clear()
	# Two ways of taking: over d4 and f6, or over b4 and on.
	look.show_position("russian", _draughts(["c3"], ["d4", "f6", "b4"], 0), "", true, false)
	_check(look._must(at.call("c3")), "who must take is shown")
	look.touch(at.call("c3"))
	look.touch(at.call("g7"))
	_check(made == ["c3e5g7"], "a taking of two by a touch at its end: %s" % [made])
	made.clear()
	look.touch(at.call("c3"))
	look.touch(at.call("a5"))
	_check(made == ["c3a5"], "or the other one")
	look.free()


func _test_taken() -> void:
	var s := _fen("rnbqkbnr/ppp1pppp/8/8/8/8/PPPP1PPP/RNB1KBNR w KQkq -")
	_check(BoardWindow.taken("chess", s, 0) == [Chess.QUEEN, Chess.PAWN] and BoardWindow.taken("chess", s, 1) == [Chess.PAWN + Chess.DARK], "what is gone, the strongest first")
	_check(BoardWindow.taken("chess", _fen("4k3/8/8/8/8/8/8/QQ2K3 w - -"), 0).count(Chess.PAWN) == 7, "a pawn that became a queen is not taken")
	_check(BoardWindow.taken("russian", _draughts(["c3", "Ke1"], ["d4"], 0), 0).size() == 10, "ten men of twelve")


## What is told while the window is shut.
func _test_news() -> void:
	var p := Party.begin("chess", 0, 0, 1, "Аня", 0.0, 0.0)
	var on := p.merged({"who": [1, 2], "names": ["Аня", "Боря"]}, true)
	_check(BoardPlay.news(p, on, 0).contains("Боря") and BoardPlay.news(p, on, -1) == "", "he sat down: told to her alone")
	var mine := on.merged({"moves": "e2e4", "said": "e4"}, true)
	_check(BoardPlay.news(on, mine, 0) == "" and BoardPlay.news(on, mine, 1).contains("e4"), "a move is told to the rival")
	_check(BoardPlay.news(on, on.merged({"offer": 1}, true), 0) != "" and BoardPlay.news(on, on.merged({"offer": 1}, true), 1) == "", "so is a draw offered")
	_check(BoardPlay.news(mine, mine.merged({"end": "agreed"}, true), 0) == "[board_party_over]", "and the end")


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
	var thing := {}
	var asked: Array = []

	func by_key(_key: Vector3i) -> Dictionary:
		return thing

	func my_id(_none := 0) -> int:
		return 1

	func may_build_on(_cell: Vector3i) -> bool:
		return true

	func now() -> float:
		return 1.0

	func server_now() -> float:
		return 100.0

	func request(kind: String, args: Array):
		asked.append([kind, args])
		return self

	func then(_done: Callable):
		return self


func _test_window() -> void:
	var g := Game.new()
	g.thing = {"item": "tools:game_table", "key": Vector3i(3, 1, 3), "cell": Vector3i(3, 1, 3), "parties": [{}]}
	var w := BoardWindow.new(g, g.thing, 0)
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
	_check(not pressed.call("[board_take_off]") and pressed.call("[board_sit_down]") and g.asked[-1][0] == Protocol.BOARD_BEGIN, "a game is begun, the table is not taken off itself")
	_check(w.board.side == Look.MOST and w.panel.size.y <= 869 - 16, "the board is as large as it gets")
	g.thing.parties = [Party.begin("chess", 5, 0, 1, "Аня", 90.0, 1.0)]
	g.added.emit(g.thing)
	_check(pressed.call("[board_stand_up]") and g.asked[-1][1][2] == "close", "one who waits may stand up")
	g.thing.parties = [g.thing.parties[0].merged({"who": [1, 2], "names": ["Аня", "Боря"]}, true)]
	g.renewed.emit(g.thing, false)
	w.board.touch(Chess.square_of("e2"))
	w.board.touch(Chess.square_of("e4"))
	_check(g.asked[-1] == [Protocol.BOARD_MOVE, [Vector3i(3, 1, 3), 0, 0, "e2e4"]] and w._sent == "e2e4", "a move is asked for: %s" % [g.asked[-1]])
	w._moved(false, "e2e4")
	_check(w._sent == "" and w.board._legal.size() == 20, "refused, it goes back")
	g.thing.parties = [g.thing.parties[0].merged({"moves": " ".join(MATE.slice(0, 3)), "said": "f3 e5 g4", "offer": 1}, true)]
	g.renewed.emit(g.thing, false)
	_check(w.line._cells.size() == 3 and w.board._legal.is_empty(), "the line has every move, and it is not her turn")
	w._look_back(1)
	_check(w.board._s.b[Chess.square_of("e7")] != 0 and w.board._s.b[Chess.square_of("f3")] != 0, "the board as it was after the first move")
	w._step(1)
	w._step(1)
	_check(w._at == -1 and w._on.disabled, "and back to the last")
	_check(pressed.call("[board_agree_to_draw]") and g.asked[-1][1][2] == "draw", "a draw offered is taken")
	g.thing.parties = [g.thing.parties[0].merged({"offer": -1}, true)]
	g.renewed.emit(g.thing, false)
	var n := g.asked.size()
	pressed.call("[give_up]")
	_check(g.asked.size() == n, "giving up asks first")
	pressed.call("[give_up]")
	_check(g.asked[-1][1][2] == "resign", "and is done at the second tap")
	g.thing.parties = [g.thing.parties[0].merged({"end": "resign", "won": 1}, true)]
	g.renewed.emit(g.thing, false)
	_check(pressed.call("[board_new_game]") and w._setting_up(), "a new game over the old one")
	screen.free()


## Pieces go to their squares: the rook of a castling along, one taken leaves, a step back, a long taking gone over in part, a king that falls.
func _test_moves() -> void:
	var b := Look.new()
	b.moves.always = true
	var show := func(of: String, s: Dictionary, last: String) -> void: b.show_position(of, s, last, true, false)
	var s := _fen("4k3/8/8/3p4/4P3/8/8/4K2R w K -")
	show.call("chess", s, "")
	_check(b.moves._goes.is_empty(), "a position come to stands still")
	show.call("chess", Chess.after(s, "e1g1"), "e1g1")
	_check(b.moves._goes.size() == 2 and b.moves.hides(Chess.square_of("g1")) and b.moves.hides(Chess.square_of("f1")), "king and rook go together")
	show.call("chess", s, "")
	_check(b.moves._goes.size() == 2 and b.moves.hides(Chess.square_of("e1")) and b.moves.hides(Chess.square_of("h1")), "and go back")
	var took := Chess.after(s, "e4d5")
	show.call("chess", took, "e4d5")
	_check(b.moves._goes.size() == 1 and b.moves._gone.size() == 1 and b.moves._gone[0].s == Chess.square_of("d5"), "the one taken leaves")
	for i in 30:
		b.moves._process(0.05)
	_check(b.moves._goes.is_empty() and b.moves._gone.is_empty() and not b.moves.hides(Chess.square_of("d5")) and not b.moves.is_processing(), "then all stands still")
	b.fall(1)
	_check(b.moves.hides(Chess.square_of("e8")), "the king of a lost game falls")
	b.fall(-1)
	var d := _draughts(["a1"], ["b2", "d4", "f6"], 0)
	show.call("russian", d, "")
	show.call("russian", Draughts.after(d, "a1c3e5g7"), "a1c3e5g7")
	_check(b.moves._goes[0].points.size() == 4 and b.moves._gone.size() == 3 and b.moves._gone[0].at != b.moves._gone[2].at, "a long taking goes square by square")
	b.free()
