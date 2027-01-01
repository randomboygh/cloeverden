extends RefCounted
## The rules of draughts on 64 squares for the board games (BoardParty), Russian and English. A position is a Dictionary
## as ChessRules' ("b", "side", "quiet", "seen", and "english": whose rules). Who can take must; which of the takings is
## free to choose, but it is gone on with to its end. Russian: a man takes backwards too, a king goes and takes any way
## along a diagonal, a man that reaches the last row in the middle of taking goes on as a king. English: a man takes
## only forwards, a king goes a step, a man that reaches the last row stops there; the dark ones begin. Who has no move
## has lost. What is taken goes off the board after the whole move, and is not jumped twice.
## A move is the names of the squares gone over, one after another: "c3d4", "c3e5g7". Pure: no node, no world.

const Chess := preload("res://src/shared/game/people/chess_rules.gd")

const MAN := 1
const DAME := 2
const DARK := Chess.DARK
## Half-moves of kings alone, nothing taken, after which it is a draw: fifteen moves each, forty by the English rules.
const QUIET_MOST := 30
const QUIET_ENGLISH := 80
const SEEN_MOST := 3


static func start(english: bool) -> Dictionary:
	var b := PackedByteArray()
	b.resize(64)
	for at in 64:
		if (at / 8 + at % 8) % 2 == 1:
			b[at] = MAN + DARK if at / 8 < 3 else (MAN if at / 8 > 4 else 0)
	var s := {"b": b, "side": 1 if english else 0, "quiet": 0, "seen": {}, "english": english}
	s.seen[_key(s)] = 1
	return s


static func _key(s: Dictionary) -> String:
	return "%s%d" % [s.b.hex_encode(), s.side]


## The row the men of side `side` become kings on.
static func _last(side: int) -> int:
	return 0 if side == 0 else 7


## Every move allowed in position `s`: only takings when there is one.
static func legal(s: Dictionary) -> Array[String]:
	var takes: Array[String] = []
	var goes: Array[String] = []
	for at in 64:
		var p: int = s.b[at]
		if p == 0 or Chess.side_of(p) != s.side:
			continue
		var b: PackedByteArray = s.b.duplicate()
		b[at] = 0
		_take_on(b, s.english, p, at, {}, Chess.square(at), takes)
		if not takes.is_empty():
			continue
		for d: Vector2i in Chess.SLANT:
			if p & 7 == MAN and d.y != (-1 if s.side == 0 else 1):
				continue
			var q := Chess._step(at, d)
			while q >= 0 and b[q] == 0:
				goes.append(Chess.square(at) + Chess.square(q))
				if p & 7 == MAN or s.english:
					break
				q = Chess._step(q, d)
	return takes if not takes.is_empty() else goes


## The squares piece `p` on `at` may land on taking something there: [landing, taken]; `gone` what it took already.
static func _jumps(b: PackedByteArray, english: bool, p: int, at: int, gone: Dictionary) -> Array:
	var out := []
	var side := Chess.side_of(p)
	var far := p & 7 == DAME and not english
	for d: Vector2i in Chess.SLANT:
		if english and p & 7 == MAN and d.y != (-1 if side == 0 else 1):
			continue
		var q := Chess._step(at, d)
		while far and q >= 0 and b[q] == 0:
			q = Chess._step(q, d)
		if q < 0 or b[q] == 0 or Chess.side_of(b[q]) == side or gone.has(q):
			continue
		var land := Chess._step(q, d)
		var lands := []
		while land >= 0 and b[land] == 0:
			lands.append([land, q])
			if not far:
				break
			land = Chess._step(land, d)
		if far and lands.size() > 1:
			# A king lands where it can go on taking, when there is such a square.
			var on := gone.duplicate()
			on[q] = true
			var further := lands.filter(func(l: Array) -> bool: return not _jumps(b, english, p, l[0], on).is_empty())
			if not further.is_empty():
				lands = further
		out.append_array(lands)
	return out


static func _take_on(b: PackedByteArray, english: bool, p: int, at: int, gone: Dictionary, way: String, out: Array[String]) -> void:
	var jumps := _jumps(b, english, p, at, gone)
	if jumps.is_empty():
		if not gone.is_empty():
			out.append(way)
		return
	for j: Array in jumps:
		var on := gone.duplicate()
		on[j[1]] = true
		var name := way + Chess.square(j[0])
		var crowned: bool = p & 7 == MAN and j[0] / 8 == _last(Chess.side_of(p))
		if crowned and english:
			out.append(name)
			continue
		_take_on(b, english, (DAME + (p & DARK)) if crowned else p, j[0], on, name, out)


## Where `move` takes the piece it begins with on squares `b`: [the square it ends on, what the piece is then, the squares it took].
static func goes(b: PackedByteArray, move: String) -> Array:
	var at := Chess.square_of(move.left(2))
	var p: int = b[at]
	var took := []
	var end := at
	for i in range(2, move.length() - 1, 2):
		var q := Chess.square_of(move.substr(i, 2))
		if q < 0:
			break
		var d := Vector2i(signi(q % 8 - end % 8), signi(q / 8 - end / 8))
		var c := Chess._step(end, d) if d != Vector2i.ZERO else -1
		while c >= 0 and c != q:
			if b[c] != 0 and c != at:
				took.append(c)
			c = Chess._step(c, d)
		if q / 8 == _last(Chess.side_of(p)):
			p = DAME + (p & DARK)
		end = q
	return [end, p, took]


## Position `s` after `move`, which is not asked whether it is allowed (`legal`).
static func after(s: Dictionary, move: String) -> Dictionary:
	var out := {"b": s.b.duplicate(), "side": 1 - int(s.side), "quiet": s.quiet + 1, "seen": s.seen.duplicate(), "english": s.english}
	var at := Chess.square_of(move.substr(0, 2))
	if at < 0 or s.b[at] == 0:
		return out
	var way := goes(s.b, move)
	var took: Array = way[2]
	out.b[at] = 0
	for c: int in took:
		out.b[c] = 0
	out.b[way[0]] = way[1]
	if not took.is_empty() or s.b[at] & 7 == MAN:
		out.quiet = 0
		out.seen = {}
	var key := _key(out)
	out.seen[key] = int(out.seen.get(key, 0)) + 1
	return out


## `move` of position `s` as it is written down: "c3-d4", "c3:g7", every square where the first and the last do not tell it.
static func written(s: Dictionary, move: String) -> String:
	var squares := []
	for i in range(0, move.length(), 2):
		squares.append(move.substr(i, 2))
	var from := Chess.square_of(squares[0])
	if after(s, move).b.count(0) == s.b.count(0):
		return "-".join(squares)
	var alike := legal(s).filter(func(m: String) -> bool: return Chess.square_of(m.substr(0, 2)) == from and m.ends_with(squares[-1]))
	return ":".join([squares[0], squares[-1]] if alike.size() == 1 else squares)


## How the game stands in position `s`: [] it goes on, else [who won (0, 1, -1 a draw), why].
static func ended(s: Dictionary) -> Array:
	if legal(s).is_empty():
		return [1 - int(s.side), "no_moves"]
	if s.quiet >= (QUIET_ENGLISH if s.english else QUIET_MOST):
		return [-1, "quiet"]
	if s.seen.values().any(func(n: int) -> bool: return n >= SEEN_MOST):
		return [-1, "repeated"]
	return []


## Whether side `side` could still win: it has a piece.
static func can_win(s: Dictionary, side: int) -> bool:
	for p: int in s.b:
		if p != 0 and Chess.side_of(p) == side:
			return true
	return false
