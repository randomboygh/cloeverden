extends RefCounted
## Draughts as a bot thinks of them (BoardMind, beside ChessMind): the moves of DraughtsRules found faster, and what a position is
## worth. A position is an Array [the squares, whose move, its worth for the light side]; a move is from << 6 | to, or the name
## of a taking as the rules write it (DraughtsRules._take_on finds those, they are few).

const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const Draughts := preload("res://src/shared/game/people/draughts_rules.gd")

const MAN := 100
const KING := 300
## An English king goes only a step.
const KING_ENGLISH := 150

## By square: the lines of the four slanting ways, as Chess.SLANT has them (the last two go up the board).
static var _rays: Array[Array] = []

## No king is ever taken (ChessMind).
var taken := false
var _english := false
var _worth := PackedInt32Array()


func _init(s: Dictionary) -> void:
	if _rays.is_empty():
		for at in 64:
			var lines := []
			for d: Vector2i in Chess.SLANT:
				var line := PackedInt32Array()
				var q := Chess._step(at, d)
				while q >= 0:
					line.append(q)
					q = Chess._step(q, d)
				lines.append(line)
			_rays.append(lines)
	_english = s.english
	_worth.resize(16 << 6)
	for at in 64:
		var middle := 4 - (absi(2 * (at / 8) - 7) + absi(2 * (at % 8) - 7)) / 2
		for side in 2:
			var row: int = 7 - at / 8 if side == 0 else at / 8
			# The men of the first row keep the other's from becoming kings.
			var man := MAN + row * 3 + middle + (8 if row == 0 else 0)
			var king := (KING_ENGLISH if _english else KING) + middle * 3
			_worth[(Draughts.MAN + side * Chess.DARK) << 6 | at] = man if side == 0 else -man
			_worth[(Draughts.DAME + side * Chess.DARK) << 6 | at] = king if side == 0 else -king


func from(s: Dictionary) -> Array:
	var sum := 0
	for at in 64:
		sum += _worth[s.b[at] << 6 | at]
	return [s.b, int(s.side), sum]


func value(p: Array, _moves) -> int:
	return p[2] if p[1] == 0 else -p[2]


## Who can take must.
func may_stay(list) -> bool:
	return list.is_empty()


## Who has no move has lost.
func lost(_p: Array) -> bool:
	return true


## The moves of position `p`, the best to look at last; only the takings with `takes`.
func moves(p: Array, takes: bool) -> Array:
	var b: PackedByteArray = p[0]
	var side: int = p[1]
	var goes := []
	var names: Array[String] = []
	for at in 64:
		var piece := b[at]
		if piece == 0 or piece >> 3 != side:
			continue
		var man := piece & 7 == Draughts.MAN
		var lines: Array = _rays[at]
		var can := false
		for i in 4:
			var ahead := (i > 1) == (side == 0)
			var line: PackedInt32Array = lines[i]
			var n := line.size()
			var k := 0
			while k < n and b[line[k]] == 0:
				if not takes and names.is_empty() and (ahead or not man):
					goes.append(at << 6 | line[k])
				k += 1
				if man or _english:
					break
			if k > 0 and (man or _english):
				continue
			if k + 1 < n and b[line[k]] >> 3 != side and b[line[k + 1]] == 0 and (ahead or not man or not _english):
				can = true
		if can:
			var left := b.duplicate()
			left[at] = 0
			Draughts._take_on(left, _english, piece, at, {}, Chess.square(at), names)
	if not names.is_empty():
		names.sort_custom(func(x: String, y: String) -> bool: return x.length() < y.length())
		return names
	return goes


func after(p: Array, m: Variant) -> Array:
	var b: PackedByteArray = p[0].duplicate()
	var sum: int = p[2]
	var at := 0
	var to := 0
	var piece := 0
	if m is int:
		at = m >> 6
		to = m & 63
		piece = b[at]
		if piece & 7 == Draughts.MAN and to >> 3 == (0 if p[1] == 0 else 7):
			piece += Draughts.DAME - Draughts.MAN
	else:
		at = Chess.square_of(m.left(2))
		var way := Draughts.goes(b, m)
		to = way[0]
		piece = way[1]
		for q: int in way[2]:
			sum -= _worth[b[q] << 6 | q]
			b[q] = 0
	sum += _worth[piece << 6 | to] - _worth[b[at] << 6 | at]
	b[at] = 0
	b[to] = piece
	return [b, 1 - p[1], sum]
