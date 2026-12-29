extends RefCounted
## The rules of chess for the board games (BoardParty): every move allowed, castling, taking in passing and promotion
## with them, how a move is written down, and when a game is over. A position is a Dictionary: "b" its 64 squares row by
## row from the eighth rank down, a file a column; "side" whose move it is (0 light, 1 dark); "castle" the castlings
## still open (a bit each: light short, light long, dark short, dark long); "pass" the square a pawn may be taken on in
## passing, -1 none; "quiet" the moves since a pawn moved or anything was taken; "seen" how often each position came.
## A move is the names of its squares and the letter of what a pawn becomes: "e2e4", "e7e8q". Pure: no node, no world.

const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6
## Added to a piece of the dark side.
const DARK := 8
const LETTERS := ["", "", "N", "B", "R", "Q", "K"]
const FILES := "abcdefgh"
const BECOMES := {"q": QUEEN, "r": ROOK, "b": BISHOP, "n": KNIGHT}
const STRAIGHT := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SLANT := [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const HOPS := [Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(1, -2), Vector2i(2, -1), Vector2i(-1, -2), Vector2i(-2, -1)]
## Half-moves with no pawn moved and nothing taken after which it is a draw (fifty moves), and how often a position may come.
const QUIET_MOST := 100
const SEEN_MOST := 3


static func square(s: int) -> String:
	return FILES[s % 8] + str(8 - s / 8)


## The square of name `t` ("e4"), -1 for none.
static func square_of(t: String) -> int:
	var f := FILES.find(t[0]) if t.length() == 2 else -1
	var r := 8 - t[1].to_int() if f >= 0 else -1
	return r * 8 + f if f >= 0 and r >= 0 and r < 8 else -1


static func start() -> Dictionary:
	var b := PackedByteArray()
	b.resize(64)
	for f in 8:
		var p: int = [ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK][f]
		b[f] = p + DARK
		b[8 + f] = PAWN + DARK
		b[48 + f] = PAWN
		b[56 + f] = p
	var s := {"b": b, "side": 0, "castle": 15, "pass": -1, "quiet": 0, "seen": {}}
	s.seen[_key(s)] = 1
	return s


static func side_of(p: int) -> int:
	return p >> 3


static func _key(s: Dictionary) -> String:
	return "%s%d%d%d" % [s.b.hex_encode(), s.side, s.castle, s.pass]


## The square `d` away from `at`, -1 off the board.
static func _step(at: int, d: Vector2i) -> int:
	var f := at % 8 + d.x
	var r := at / 8 + d.y
	return r * 8 + f if f >= 0 and f < 8 and r >= 0 and r < 8 else -1


## Whether a piece of side `by` attacks square `at`.
static func attacked(b: PackedByteArray, at: int, by: int) -> bool:
	var add := by * DARK
	for d: Vector2i in HOPS:
		var q := _step(at, d)
		if q >= 0 and b[q] == KNIGHT + add:
			return true
	for x in [-1, 1]:
		var q := _step(at, Vector2i(x, 1 if by == 0 else -1))
		if q >= 0 and b[q] == PAWN + add:
			return true
	for i in 8:
		var d: Vector2i = STRAIGHT[i] if i < 4 else SLANT[i - 4]
		var q := _step(at, d)
		if q >= 0 and b[q] == KING + add:
			return true
		while q >= 0 and b[q] == 0:
			q = _step(q, d)
		if q >= 0 and (b[q] == QUEEN + add or b[q] == (ROOK if i < 4 else BISHOP) + add):
			return true
	return false


## Whether the one to move stands in check.
static func in_check(s: Dictionary) -> bool:
	var king: int = s.b.find(KING + s.side * DARK)
	return king >= 0 and attacked(s.b, king, 1 - s.side)


## Every move allowed in position `s`.
static func legal(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Array in _moves(s):
		var b: PackedByteArray = s.b.duplicate()
		_put(b, s, m[0], m[1], m[2])
		var king := b.find(KING + s.side * DARK)
		if king < 0 or not attacked(b, king, 1 - s.side):
			out.append(square(m[0]) + square(m[1]) + m[2])
	return out


## The moves of the pieces, the king left in check or not: [from, to, what a pawn becomes].
static func _moves(s: Dictionary) -> Array:
	var b: PackedByteArray = s.b
	var side: int = s.side
	var out := []
	for at in 64:
		var p := b[at]
		if p == 0 or side_of(p) != side:
			continue
		match p & 7:
			PAWN:
				_pawn(s, at, out)
			KNIGHT:
				_steps(b, at, HOPS, false, out)
			BISHOP:
				_steps(b, at, SLANT, true, out)
			ROOK:
				_steps(b, at, STRAIGHT, true, out)
			QUEEN:
				_steps(b, at, STRAIGHT, true, out)
				_steps(b, at, SLANT, true, out)
			KING:
				_steps(b, at, STRAIGHT, false, out)
				_steps(b, at, SLANT, false, out)
				_castlings(s, at, out)
	return out


static func _steps(b: PackedByteArray, at: int, ways: Array, far: bool, out: Array) -> void:
	for d: Vector2i in ways:
		var q := _step(at, d)
		while q >= 0:
			if b[q] == 0 or side_of(b[q]) != side_of(b[at]):
				out.append([at, q, ""])
			if b[q] != 0 or not far:
				break
			q = _step(q, d)


static func _pawn(s: Dictionary, at: int, out: Array) -> void:
	var b: PackedByteArray = s.b
	var up := -1 if s.side == 0 else 1
	var to := []
	var q := _step(at, Vector2i(0, up))
	if q >= 0 and b[q] == 0:
		to.append(q)
		if at / 8 == (6 if s.side == 0 else 1) and b[q + up * 8] == 0:
			to.append(q + up * 8)
	for x in [-1, 1]:
		q = _step(at, Vector2i(x, up))
		if q >= 0 and (b[q] != 0 and side_of(b[q]) != s.side or q == s.pass):
			to.append(q)
	for t: int in to:
		if t / 8 in [0, 7]:
			for what: String in BECOMES:
				out.append([at, t, what])
		else:
			out.append([at, t, ""])


static func _castlings(s: Dictionary, at: int, out: Array) -> void:
	var b: PackedByteArray = s.b
	var side: int = s.side
	var home := 60 if side == 0 else 4
	if at != home or attacked(b, home, 1 - side):
		return
	var rook := ROOK + side * DARK
	if s.castle & (1 << (side * 2)) and b[home + 3] == rook and b[home + 1] == 0 and b[home + 2] == 0 \
			and not attacked(b, home + 1, 1 - side):
		out.append([home, home + 2, ""])
	if s.castle & (2 << (side * 2)) and b[home - 4] == rook and b[home - 1] == 0 and b[home - 2] == 0 and b[home - 3] == 0 \
			and not attacked(b, home - 1, 1 - side):
		out.append([home, home - 2, ""])


## Puts the piece on `from` to `to` in `b`, with what goes along: the rook of a castling, a pawn taken in passing, a
## pawn that becomes `what`.
static func _put(b: PackedByteArray, s: Dictionary, from: int, to: int, what: String) -> void:
	var p := b[from]
	if p & 7 == PAWN and to == s.pass and b[to] == 0 and from % 8 != to % 8:
		b[(from / 8) * 8 + to % 8] = 0
	if p & 7 == KING and from / 8 == to / 8 and absi(to - from) == 2:
		var rook := from + 3 if to > from else from - 4
		if rook >= 0 and rook < 64:
			b[(from + to) / 2] = b[rook]
			b[rook] = 0
	b[from] = 0
	b[to] = p if what == "" else int(BECOMES.get(what, QUEEN)) + (p & DARK)


## Position `s` after `move`, which is not asked whether it is allowed (`legal`); a move that is none changes only whose move it is.
static func after(s: Dictionary, move: String) -> Dictionary:
	var from := square_of(move.substr(0, 2))
	var to := square_of(move.substr(2, 2))
	var out := {"b": s.b.duplicate(), "side": 1 - int(s.side), "castle": s.castle, "pass": -1, "quiet": s.quiet + 1, "seen": s.seen}
	if from < 0 or to < 0 or s.b[from] == 0:
		return out
	var p: int = s.b[from] & 7
	if p == PAWN or s.b[to] != 0:
		out.quiet = 0
		out.seen = {}
	else:
		out.seen = s.seen.duplicate()
	_put(out.b, s, from, to, move.substr(4, 1))
	for q: int in [from, to]:
		match q:
			60:
				out.castle &= ~3
			4:
				out.castle &= ~12
			63:
				out.castle &= ~1
			56:
				out.castle &= ~2
			7:
				out.castle &= ~4
			0:
				out.castle &= ~8
	if p == PAWN and absi(to - from) == 16:
		# Only where a pawn stands to take it, so that the same position is known again.
		for x in [-1, 1]:
			var q := _step(to, Vector2i(x, 0))
			if q >= 0 and out.b[q] == PAWN + out.side * DARK:
				out.pass = (from + to) / 2
	var key := _key(out)
	out.seen[key] = int(out.seen.get(key, 0)) + 1
	return out


## `move` of position `s` as it is written down: "Nf3", "exd5", "O-O", "e8=Q+", "Qh7#".
static func written(s: Dictionary, move: String) -> String:
	var from := square_of(move.substr(0, 2))
	var to := square_of(move.substr(2, 2))
	var p: int = s.b[from] & 7
	var out := ""
	if p == KING and absi(to - from) == 2:
		out = "O-O" if to > from else "O-O-O"
	else:
		var takes: bool = s.b[to] != 0 or p == PAWN and from % 8 != to % 8
		out = LETTERS[p]
		if p == PAWN and takes:
			out = FILES[from % 8]
		elif p != PAWN and p != KING:
			var file := false
			var rank := false
			var other := false
			for m in legal(s):
				var q := square_of(m.substr(0, 2))
				if q != from and m.substr(2, 2) == square(to) and s.b[q] == s.b[from]:
					other = true
					file = file or q % 8 == from % 8
					rank = rank or q / 8 == from / 8
			if other:
				out += square(from) if file and rank else (str(8 - from / 8) if file else FILES[from % 8])
		out += ("x" if takes else "") + square(to)
		if move.length() > 4:
			out += "=" + move[4].to_upper()
	var next := after(s, move)
	if in_check(next):
		out += "#" if legal(next).is_empty() else "+"
	return out


## How the game stands in position `s`: [] it goes on, else [who won (0, 1, -1 a draw), why].
static func ended(s: Dictionary) -> Array:
	if legal(s).is_empty():
		return [1 - int(s.side), "mate"] if in_check(s) else [-1, "stalemate"]
	if not can_win(s, 0) and not can_win(s, 1):
		return [-1, "bare"]
	if s.quiet >= QUIET_MOST:
		return [-1, "quiet"]
	if s.seen.values().any(func(n: int) -> bool: return n >= SEEN_MOST):
		return [-1, "repeated"]
	return []


## Whether side `side` has enough left to mate with at all: more than a king and one knight or bishop, or anything of
## the other's that could stand in its king's way (two bishops on squares of one colour do not count).
static func can_win(s: Dictionary, side: int) -> bool:
	var own := []
	var others := []
	for at in 64:
		var p: int = s.b[at]
		if p != 0 and p & 7 != KING:
			(own if side_of(p) == side else others).append([p & 7, (at / 8 + at % 8) % 2])
	if own.is_empty():
		return false
	if own.size() > 1 or not own[0][0] in [KNIGHT, BISHOP]:
		return true
	if own[0][0] == KNIGHT:
		return others.any(func(o: Array) -> bool: return o[0] != QUEEN)
	return others.any(func(o: Array) -> bool: return o[0] in [PAWN, KNIGHT] or o[0] == BISHOP and o[1] != own[0][1])
