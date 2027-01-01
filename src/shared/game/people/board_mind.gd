extends RefCounted
## How a bot finds its move at chess and draughts (BoardBots): it looks some moves ahead, and where it stops, at the takings to
## their end, and holds the other for as clever as itself (alpha-beta). It looks a move deeper each time round, so that it may be
## stopped at any moment after the first. It thinks a bit at a time (`think`), as the server must go on meanwhile: what it is in the
## middle of is kept in lists, one place a move ahead. What the games are like is told by ChessMind and DraughtsMind; the first
## moves and the draws by repetition come from the rules themselves. Pure: no node, no world.

const Party := preload("res://src/shared/game/people/board_party.gd")
const ChessMind := preload("res://src/shared/game/people/chess_mind.gd")
const DraughtsMind := preload("res://src/shared/game/people/draughts_mind.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## What a game won is worth, less a little for each move it takes.
const WON := 100000
## Nearer to WON than this, the end is in sight.
const SURE := WON - 1000
## The king could be taken: the move before was none.
const TAKEN := 1000000
const MOST := 10000000
## Takings looked at after the last move of a line, in chess and in draughts, where they cannot be left.
const ON := {true: 6, false: 20}

## What the move it would make is worth to it, in hundredths of a pawn.
var worth := 0
## How deep it has looked to the end, and the positions looked at.
var deep := 0
var looked := 0

var _rules
var _mind
var _s: Dictionary
var _most_deep := 1
var _spread := 0
## The moves allowed: [the move, the position after it (null until looked at), what it was found worth, whether it makes a draw].
var _first: Array = []
var _made := 0
var _at := 0
var _best := -MOST
var _choice: Array[String] = []
var _on := 0
## By the move ahead: the position, its moves, the next of them to look at, how deep on, the bounds, the best found.
var _p: Array = []
var _list: Array = []
var _i := PackedInt32Array()
var _deep := PackedInt32Array()
var _low := PackedInt32Array()
var _high := PackedInt32Array()
var _found := PackedInt32Array()
var _top := -1


## Thinks of position `s` of game `game`, at most `most_deep` moves ahead; any move not worse than the best by more than `spread` will do.
func _init(game: String, s: Dictionary, most_deep: int, spread: int) -> void:
	_rules = Party.rules(game)
	_mind = ChessMind.new(s) if game == "chess" else DraughtsMind.new(s)
	_on = ON[game == "chess"]
	_s = s
	_most_deep = most_deep
	_spread = spread
	for m: String in _rules.legal(s):
		_first.append([m, null, 0, false])


## The move found, "" while there is none yet.
func choice() -> String:
	return _choice[Dice.below(_choice.size())] if not _choice.is_empty() else ""


## Thinks for `usec` microseconds more; true when there is nothing more to think about.
func think(usec: int) -> bool:
	var until := Time.get_ticks_usec() + usec
	while true:
		if _top >= 0:
			_go_on()
		elif _made < _first.size():
			_make_first()
		elif not _next():
			return true
		if Time.get_ticks_usec() >= until:
			return false
	return false


## The position after one of the first moves.
func _make_first() -> void:
	var s: Dictionary = _rules.after(_s, _first[_made][0])
	_first[_made][1] = _mind.from(s)
	_first[_made][3] = s.seen.values().max() >= _rules.SEEN_MOST - 1
	_made += 1


## The next of the first moves, one deeper when all were looked at; false at the end.
func _next() -> bool:
	if _at == _first.size():
		_first.sort_custom(func(x: Array, y: Array) -> bool: return x[2] > y[2])
		_choice.clear()
		for f: Array in _first:
			if f[2] >= _best - _spread:
				_choice.append(f[0])
		worth = _best
		deep += 1
		_at = 0
		_best = -MOST
		if deep >= _most_deep or _first.size() < 2 or absi(worth) > SURE:
			return false
	var f: Array = _first[_at]
	if f[3]:
		_back(0)
	else:
		_enter(f[1], deep, -MOST, MOST if _best == -MOST else _spread + 1 - _best)
	return true


## Looks at position `p`, `on` moves ahead from it.
func _enter(p: Array, on: int, low: int, high: int) -> void:
	looked += 1
	var list = _mind.moves(p, on <= 0)
	if _mind.taken:
		_back(-TAKEN)
		return
	var found := -MOST
	if on <= 0 and (_mind.may_stay(list) or on <= -_on):
		found = _mind.value(p, list)
		if found >= high or list.is_empty() or on <= -_on:
			_back(-found)
			return
	_top += 1
	if _top == _p.size():
		_p.append(null)
		_list.append(null)
		for a: PackedInt32Array in [_i, _deep, _low, _high, _found]:
			a.append(0)
	_p[_top] = p
	_list[_top] = list
	_i[_top] = list.size() - 1
	_deep[_top] = on
	_low[_top] = low
	_high[_top] = high
	_found[_top] = found


func _go_on() -> void:
	var t := _top
	var i := _i[t]
	var found := _found[t]
	if i >= 0 and found < _high[t]:
		_i[t] = i - 1
		_enter(_mind.after(_p[t], _list[t][i]), _deep[t] - 1, -_high[t], -maxi(_low[t], found))
		return
	if _deep[t] > 0 and found <= -TAKEN:
		# No move at all, or none that keeps the king.
		found = t + 1 - WON if _mind.lost(_p[t]) else 0
	_top -= 1
	_back(-found)


## A position was found worth `v` to the one who made the move to it.
func _back(v: int) -> void:
	if _top >= 0:
		_found[_top] = maxi(_found[_top], v)
		return
	_first[_at][2] = v
	_best = maxi(_best, v)
	_at += 1
