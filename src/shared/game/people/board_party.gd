extends RefCounted
## A party of a board game (backlog 2аг item 12) as plain data, kept in the record of the thing its board is part of
## (Placed, `parties`: one for each place a board may stand on) and told to everyone near with it. {} for no party, else:
## "game" one of GAMES; "who" the players' numbers by side (0 light, 1 dark; EMPTY an empty seat) and "names" theirs;
## "moves" the moves made, words apart by a space (ChessRules, DraughtsRules), and "said" the same as they are written
## down; "mins" the minutes each has for the whole party (0 no clock); "left" the seconds each had left when the one to
## move began to think, at "at" by the server's clock of run "run"; "day" the game day of the last move; "offer" who
## offers a draw (-1 nobody); "end" why it is over ("" it goes on, one of ENDS) and "won" who won (-1 nobody).
## The seats are lists, so a game of more players keeps its party the same way. No node, no world.

const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const Draughts := preload("res://src/shared/game/people/draughts_rules.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const GAMES := ["chess", "russian", "english"]
const MINUTES := [0, 5, 10, 30]
const ENDS := ["mate", "stalemate", "bare", "quiet", "repeated", "no_moves", "resign", "time", "agreed", "closed", "long"]
const EMPTY := -1
const SEATS := 2
## The most moves of a party: it is a draw then, so its record never grows without end.
const MOST_MOVES := 1000
## The longest move: a taking over as many squares as draughts can go in one.
const MOVE_LONG := 40
## The longest name kept of a player.
const NAME_LONG := 64
## The seats the server plays itself: their numbers begin here, over any player's own and under the rivals of duels. At a board the
## number is BOT_ID and the level, one of BOTS (BoardBots), its name a key each game puts into its own language.
const BOT_ID := 1 << 28
const BOTS := ["[card_bot_hare]", "[card_bot_fox]", "[card_bot_owl]"]
## Positions remembered: the one after the moves of each party looked at lately.
const REMEMBERED := 8

## The run of this program: seconds of the server's clock say nothing in the next one (`at`).
static var RUN := int(Time.get_unix_time_from_system())
## [game, moves, position], the last used last.
static var _known: Array = []


static func rules(game: String):
	return Chess if game == "chess" else Draughts


static func begin(game: String, mins: int, side: int, id: int, name: String, now: float, day: float) -> Dictionary:
	var p := {"game": game, "who": [EMPTY, EMPTY], "names": ["", ""], "moves": "", "said": "", "mins": mins,
		"left": [mins * 60.0, mins * 60.0], "at": now, "run": RUN, "day": day, "offer": -1, "end": "", "won": -1}
	p.who[side] = id
	p.names[side] = name.left(NAME_LONG)
	return p


## Whether both seats are taken and the party goes on.
static func going(p: Dictionary) -> bool:
	return not p.is_empty() and p.end == "" and not EMPTY in p.who


static func waiting(p: Dictionary) -> bool:
	return not p.is_empty() and p.end == "" and EMPTY in p.who


## The side player `id` plays, -1 for one who only looks on.
static func side_of(p: Dictionary, id: int) -> int:
	return p.who.find(id) if not p.is_empty() and id != EMPTY else -1


## How strong the bot on side `side` is (a place in BOTS), -1 where a player or nobody sits.
static func level_of(p: Dictionary, side: int) -> int:
	var level: int = p.who[side] - BOT_ID
	return level if level >= 0 and level < BOTS.size() else -1


## The name of who plays side `side` as it is read.
static func name_of(p: Dictionary, side: int) -> String:
	var level := level_of(p, side)
	return Lang.t(BOTS[level]) if level >= 0 else Protocol.clean_text(p.names[side], NAME_LONG)


static func moves(p: Dictionary) -> PackedStringArray:
	return p.moves.split(" ", false) if not p.is_empty() else PackedStringArray()


static func said(p: Dictionary) -> PackedStringArray:
	return p.said.split(" ", false) if not p.is_empty() else PackedStringArray()


static func first(game: String) -> Dictionary:
	return Chess.start() if game == "chess" else Draughts.start(game == "english")


## The position of party `p` after its first `n` moves (-1: all). Not to be changed by the caller.
static func position(p: Dictionary, n := -1) -> Dictionary:
	var list := moves(p)
	if n >= 0:
		list = list.slice(0, n)
	var text := " ".join(list)
	var from := 0
	var s: Dictionary = {}
	for i in range(_known.size() - 1, -1, -1):
		var k: Array = _known[i]
		if k[0] == p.game and k[3] >= from and (k[1] == text or k[1] == "" or text.begins_with(k[1] + " ")):
			from = k[3]
			s = k[2]
			if k[1] == text:
				return s
	if s.is_empty():
		s = first(p.game)
	var r = rules(p.game)
	for i in range(from, list.size()):
		s = r.after(s, list[i])
	_known.append([p.game, text, s, list.size()])
	if _known.size() > REMEMBERED:
		_known.pop_front()
	return s


## Whose move it is.
static func turn(p: Dictionary) -> int:
	return (moves(p).size() + (1 if p.game == "english" else 0)) % 2


## Whether the clock runs: it starts once each has made a move.
static func ticks(p: Dictionary) -> bool:
	return going(p) and p.mins > 0 and moves(p).size() >= SEATS


## The seconds side `side` has left at `now` of the server's clock of run `run` (a client is told of its server's alone).
static func left(p: Dictionary, side: int, now: float, run := RUN) -> float:
	var t: float = p.left[side]
	if ticks(p) and turn(p) == side and p.run == run:
		t -= maxf(now - p.at, 0.0)
	return maxf(t, 0.0)


## Party `d` of a save or another's record, every field of its type and within its bounds; {} for what is none. The
## moves are not asked whether they are allowed: the rules take any word for a move without harm.
static func clean(d: Variant) -> Dictionary:
	if not d is Dictionary or not d.get("game") in GAMES or not _of(d.get("who"), SEATS) or not _of(d.get("left"), SEATS) \
			or not d.get("names") is Array or d.names.size() != SEATS or not d.get("moves") is String or not d.get("said") is String:
		return {}
	var mins := int(_number(d.get("mins"), 0.0))
	var end: String = d.end if d.get("end") in ENDS else ""
	var most: float = maxi(mins, 0) * 60.0
	var p := {"game": d.game, "who": d.who.map(func(n) -> int: return int(n)), "names": d.names.map(func(n) -> String: return str(n).left(NAME_LONG)),
		"moves": "", "said": "", "mins": mins if mins in MINUTES else 0,
		"left": d.left.map(func(n) -> float: return clampf(float(n), 0.0, most)),
		"at": _number(d.get("at"), 0.0), "run": int(_number(d.get("run"), 0.0)), "day": _number(d.get("day"), 0.0),
		"offer": clampi(int(_number(d.get("offer"), -1.0)), -1, SEATS - 1), "end": end, "won": -1}
	if end != "":
		p.won = clampi(int(_number(d.get("won"), -1.0)), -1, SEATS - 1)
	if d.moves.length() > MOST_MOVES * (MOVE_LONG + 1) or d.said.length() > MOST_MOVES * (MOVE_LONG + 1) * 2:
		return p
	var made: PackedStringArray = d.moves.split(" ", false)
	var wrote: PackedStringArray = d.said.split(" ", false)
	if made.size() == wrote.size() and made.size() <= MOST_MOVES:
		p.moves = " ".join(made)
		p.said = " ".join(wrote)
	return p


static func _of(list: Variant, n: int) -> bool:
	return list is Array and list.size() == n and list.all(func(x: Variant) -> bool: return (x is int or x is float) and is_finite(x))


static func _number(x: Variant, other: float) -> float:
	return float(x) if (x is int or x is float) and is_finite(x) else other
