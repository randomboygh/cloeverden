extends RefCounted
## Chess as a bot thinks of it (BoardMind): the moves of ChessRules found many times faster, and what a position is worth. A
## position is an Array [the squares, whose move, castlings open, the square taken on in passing, its worth for the light side],
## the first four as ChessRules has them. A move is a number: how soon to look at it << 13, whether a pawn becomes a queen << 12,
## from << 6, to. A move may leave the king to be taken: the answer then finds `taken`, and that is how such a move is known. The
## first move of each line comes from ChessRules itself, so a bot never makes one that is not allowed.

const Chess := preload("res://src/shared/game/people/chess_rules.gd")

const QUEENS := 1 << 12
const WORTH := [0, 100, 320, 330, 500, 900, 0]
## What is left beside pawns and kings under which the kings come out.
const LATE := 2600
## How far a move that takes goes before one that does not.
const TAKES := 2000

## By square: the squares a knight and a king reach, and the lines of eight ways, the four straight ones first.
static var _hops: Array[PackedInt32Array] = []
static var _near: Array[PackedInt32Array] = []
static var _rays: Array[Array] = []

## The king of the other side could be taken in the position `moves` was last asked of.
var taken := false
## What a piece is worth on a square, the dark ones less than nothing: [piece << 6 | square].
var _worth := PackedInt32Array()


static func _make_ways() -> void:
	for at in 64:
		for list: Array in [[_hops, Chess.HOPS], [_near, Chess.STRAIGHT + Chess.SLANT]]:
			var to := PackedInt32Array()
			for d: Vector2i in list[1]:
				if Chess._step(at, d) >= 0:
					to.append(Chess._step(at, d))
			list[0].append(to)
		var lines := []
		for d: Vector2i in Chess.STRAIGHT + Chess.SLANT:
			var line := PackedInt32Array()
			var q := Chess._step(at, d)
			while q >= 0:
				line.append(q)
				q = Chess._step(q, d)
			lines.append(line)
		_rays.append(lines)


## `s`: the position the bot thinks of, which tells how late in the game it is.
func _init(s: Dictionary) -> void:
	if _rays.is_empty():
		_make_ways()
	var heavy := [0, 0]
	for p: int in s.b:
		if p & 7 > Chess.PAWN:
			heavy[p >> 3] += WORTH[p & 7]
	var late: bool = heavy[0] + heavy[1] < LATE
	_worth.resize(16 << 6)
	for side in 2:
		var bare: bool = s.b.count(Chess.PAWN + side * Chess.DARK) == 0 and heavy[side] == 0
		var hunted: int = s.b.find(Chess.KING + (1 - side) * Chess.DARK) if heavy[1 - side] == 0 else -1
		for kind in range(Chess.PAWN, Chess.KING + 1):
			for at in 64:
				# Rows from one's own side of the board.
				var row: int = 7 - at / 8 if side == 0 else at / 8
				var worth: int = WORTH[kind] + _place(kind, row, at % 8, late)
				if kind == Chess.KING:
					if bare:
						# Driven to the edge, a king alone is mated.
						worth = -20 * _out(row, at % 8)
					elif hunted >= 0:
						worth = -8 * maxi(absi(at / 8 - hunted / 8), absi(at % 8 - hunted % 8))
				_worth[(kind + side * Chess.DARK) << 6 | at] = worth if side == 0 else -worth


## How far from the middle a square is: 0 to 6.
static func _out(row: int, file: int) -> int:
	return (absi(2 * row - 7) + absi(2 * file - 7)) / 2 - 1


## What standing there adds to a piece, `row` from its own side.
static func _place(kind: int, row: int, file: int, late: bool) -> int:
	match kind:
		Chess.PAWN:
			if late:
				return row * row * 3
			return [0, 0, 4, 12, 20, 32, 60, 0][row] + (14 if file in [3, 4] and row in [3, 4] else 0) - (16 if file in [3, 4] and row == 1 else 0)
		Chess.KNIGHT:
			return 20 - 11 * _out(row, file)
		Chess.BISHOP:
			return 12 - 5 * _out(row, file) - (8 if row == 0 else 0)
		Chess.ROOK:
			return (20 if row == 6 else 0) + (6 if file in [3, 4] else 0)
		Chess.QUEEN:
			return 4 - 2 * _out(row, file)
	if late:
		return 20 - 9 * _out(row, file)
	return (24 if file in [1, 2, 6] else (8 if file in [0, 7] else -10)) - 24 * row


## Position `s` of ChessRules as it is thought of.
func from(s: Dictionary) -> Array:
	var sum := 0
	for at in 64:
		sum += _worth[s.b[at] << 6 | at]
	return [s.b, int(s.side), int(s.castle), int(s.pass), sum]


## What position `p` is worth to the one to move; `_moves` what may be done in it.
func value(p: Array, _moves) -> int:
	return p[4] if p[1] == 0 else -p[4]


## Whether the one to move may leave it at that where only the takings are looked at: nobody has to take.
func may_stay(_moves) -> bool:
	return true


## Whether the one to move has lost when there is no move left: it is a draw otherwise.
func lost(p: Array) -> bool:
	var b: PackedByteArray = p[0]
	return Chess.attacked(b, b.find(Chess.KING + p[1] * Chess.DARK), 1 - p[1])


## The moves of position `p`, the best to look at last; only the takings with `takes`.
func moves(p: Array, takes: bool) -> PackedInt32Array:
	var b: PackedByteArray = p[0]
	var side: int = p[1]
	var out := PackedInt32Array()
	taken = false
	for at in 64:
		var piece := b[at]
		if piece == 0 or piece >> 3 != side:
			continue
		var kind := piece & 7
		if kind == Chess.PAWN:
			_pawn(b, at, side, p[3], takes, out)
		elif kind == Chess.KNIGHT or kind == Chess.KING:
			for q: int in (_hops if kind == Chess.KNIGHT else _near)[at]:
				var on := b[q]
				if on == 0:
					if not takes:
						out.append(_quiet(piece, at, q))
				elif on >> 3 != side:
					out.append(_taking(on, kind, at, q))
			if kind == Chess.KING and not takes and p[2] & (3 << (side * 2)):
				_castlings(p, at, out)
		else:
			var lines: Array = _rays[at]
			for i in range(4 if kind == Chess.BISHOP else 0, 4 if kind == Chess.ROOK else 8):
				for q: int in lines[i]:
					var on := b[q]
					if on == 0:
						if not takes:
							out.append(_quiet(piece, at, q))
						continue
					if on >> 3 != side:
						out.append(_taking(on, kind, at, q))
					break
		if taken:
			return out
	out.sort()
	return out


func _quiet(piece: int, at: int, q: int) -> int:
	var gain := _worth[piece << 6 | q] - _worth[piece << 6 | at]
	return clampi(500 + (gain if piece < Chess.DARK else -gain), 0, 1500) << 13 | at << 6 | q


func _taking(on: int, kind: int, at: int, q: int) -> int:
	if on & 7 == Chess.KING:
		taken = true
	return (TAKES + (on & 7) * 16 - kind) << 13 | at << 6 | q


func _pawn(b: PackedByteArray, at: int, side: int, passing: int, takes: bool, out: PackedInt32Array) -> void:
	var up := -8 if side == 0 else 8
	var q := at + up
	if q < 0 or q > 63:
		return
	var queens := q < 8 or q > 55
	if b[q] == 0:
		if queens:
			out.append((TAKES + 100) << 13 | QUEENS | at << 6 | q)
		elif not takes:
			out.append(_quiet(b[at], at, q))
			if at >> 3 == (6 if side == 0 else 1) and b[q + up] == 0:
				out.append(_quiet(b[at], at, q + up))
	for x: int in [-1, 1]:
		var file := (at & 7) + x
		if file < 0 or file > 7:
			continue
		var on := b[q + x]
		if on != 0 and on >> 3 != side:
			out.append(_taking(on, Chess.PAWN, at, q + x) | (QUEENS if queens else 0))
		elif q + x == passing:
			out.append(_taking(Chess.PAWN, Chess.PAWN, at, q + x))


func _castlings(p: Array, at: int, out: PackedInt32Array) -> void:
	var b: PackedByteArray = p[0]
	if at != (60 if p[1] == 0 else 4) or (b[at + 1] | b[at + 2]) != 0 and (b[at - 1] | b[at - 2] | b[at - 3]) != 0:
		return
	var found := []
	Chess._castlings({"b": b, "side": p[1], "castle": p[2]}, at, found)
	for m: Array in found:
		out.append(_quiet(b[at], at, m[1]))


## Position `p` after move `m` of its `moves`.
func after(p: Array, m: int) -> Array:
	var b: PackedByteArray = p[0].duplicate()
	var at := m >> 6 & 63
	var to := m & 63
	var piece := b[at]
	var kind := piece & 7
	var sum: int = p[4] - _worth[piece << 6 | at] - _worth[b[to] << 6 | to]
	var castle: int = p[2]
	var passing := -1
	b[at] = 0
	if kind == Chess.PAWN:
		if to == p[3]:
			var gone := at & 56 | to & 7
			sum -= _worth[b[gone] << 6 | gone]
			b[gone] = 0
		elif absi(to - at) == 16:
			passing = (at + to) >> 1
		if m & QUEENS:
			piece += Chess.QUEEN - Chess.PAWN
	elif kind == Chess.KING and absi(to - at) == 2:
		var rook := at + 3 if to > at else at - 4
		var beside := (at + to) >> 1
		sum += _worth[b[rook] << 6 | beside] - _worth[b[rook] << 6 | rook]
		b[beside] = b[rook]
		b[rook] = 0
	b[to] = piece
	sum += _worth[piece << 6 | to]
	if castle != 0:
		for q: int in [at, to]:
			match q:
				60: castle &= ~3
				4: castle &= ~12
				63: castle &= ~1
				56: castle &= ~2
				7: castle &= ~4
				0: castle &= ~8
	return [b, 1 - p[1], castle, passing, sum]
