extends Control
## The pieces on the move over the board of draughts and chess (BoardLook): one goes square by square to where it was moved, one taken
## is lifted off as it is passed, the rook of a castling goes along, a piece follows the finger that drags it, and the king of a
## lost game falls. The board under it is drawn as it is after the move, without the pieces this draws (`hides`).

const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")

## Seconds a piece goes from square to square, more for a far one, and a taken one is seen leaving.
const HOP := 0.2
const FAR := 0.022
const GONE := 0.3
const FALL := 0.5
## How high a piece is lifted on its way and under the finger, in UI pixels.
const LIFT := 6.0
const HELD := 12.0

## The BoardLook it lies on.
var board
## Pieces move on a board outside the tree too: the tests, whose scripts have none.
var always := false
## The pieces on their way: {"p" its number, "points" the corners it goes over, "times" when it is at each}; the taken ones:
## {"p", "s" its square, "at" when it leaves}.
var _goes: Array[Dictionary] = []
var _gone: Array[Dictionary] = []
var _now := 0.0
## The squares whose piece is drawn here.
var _hidden := {}
## The square of the piece under the finger, and where that is.
var _held := -1
var _finger := Vector2.ZERO
## The square of the king that fell, and when.
var _fallen := -1
var _fell_at := 0.0


func _init(board_) -> void:
	board = board_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func hides(s: int) -> bool:
	return _hidden.has(s) or s == _held or s == _fallen


## The position became `s` from `was` by `move`, or went back by it (`back`); the squares before number `from` were gone over already.
## `at`: where the finger let go of the piece, Vector2.INF when it did not hold it.
func go(was: Dictionary, s: Dictionary, move: String, back: bool, from := 0, at := Vector2.INF) -> void:
	_goes.clear()
	_gone.clear()
	_hidden.clear()
	_now = 0.0
	var over: Array[int] = board.squares_of(move)
	if back:
		over.reverse()
	over = over.slice(clampi(from, 0, over.size() - 1))
	var p: int = s.b[over[-1]] if back else was.b[board.squares_of(move)[0]]
	_send(p, over, at)
	var steps: Array = _goes[0].times
	if board.game == "chess" and p & 7 == Chess.KING and absi(over[-1] - over[0]) == 2:
		# The rook of a castling, from its corner to the king's other side, or back.
		var short: bool = maxi(over[0], over[-1]) % 8 == 6
		var row: int = over[0] / 8 * 8
		var ways: Array[int] = [row + (7 if short else 0), row + (5 if short else 3)]
		if back:
			ways.reverse()
		_send(s.b[ways[1]], ways, Vector2.INF)
	elif not back:
		for q in 64:
			if was.b[q] == 0 or s.b[q] == was.b[q] or (q == over[0] or board.squares_of(move)[0] == q):
				continue
			_gone.append({"p": was.b[q], "s": q, "at": _passed(over, steps, q)})
	set_process(true)
	queue_redraw()


## When the piece that goes over `over`, at each at `steps`, passes square `q`.
func _passed(over: Array[int], steps: Array, q: int) -> float:
	var c := Vector2(q % 8, q / 8)
	for i in range(1, over.size()):
		var a := Vector2(over[i - 1] % 8, over[i - 1] / 8)
		var b := Vector2(over[i] % 8, over[i] / 8)
		var on := Geometry2D.get_closest_point_to_segment(c, a, b)
		if on.distance_squared_to(c) < 0.01:
			return lerpf(steps[i - 1], steps[i], a.distance_to(c) / maxf(a.distance_to(b), 0.01)) * 0.9
	return steps[-1] * 0.8


func _send(p: int, over: Array[int], at: Vector2) -> void:
	var points: Array = over.map(func(q: int) -> Vector2: return board.stands_at(q))
	if at != Vector2.INF:
		points[0] = at
	var times: Array = [0.0]
	for i in range(1, points.size()):
		times.append(times[-1] + HOP + FAR * points[i].distance_to(points[i - 1]) / board.side)
	_goes.append({"p": p, "points": points, "times": times})
	_hidden[over[-1]] = true


## Everything stands where it belongs at once.
func finish() -> void:
	_goes.clear()
	_gone.clear()
	_hidden.clear()
	queue_redraw()


## The piece on `s` follows the finger at `at`; -1: it is let go.
func hold(s: int, at := Vector2.ZERO) -> void:
	_held = s
	_finger = at
	queue_redraw()
	board.queue_redraw()


func holds() -> bool:
	return _held >= 0


## The player's piece goes one square of a longer taking on, from `from` to `to`; `at` as in `go`.
func step(from: int, to: int, at: Vector2) -> void:
	finish()
	_now = 0.0
	_send(board.piece_on(to), [from, to] as Array[int], at)
	set_process(true)


## Where the piece under the finger is drawn.
func held_at() -> Vector2:
	return _finger - Vector2(board.PIECE.x / 2.0, board.PIECE.y * 0.75) * board.TIMES - Vector2(0, HELD)


## The piece on `s` goes back from under the finger.
func drop(s: int) -> void:
	var at := held_at()
	hold(-1)
	finish()
	_now = 0.0
	_send(board.piece_on(s), [s, s] as Array[int], at)
	set_process(true)


## The king on square `s` falls (-1: none has); it lies there at once when `lies`.
func fall(s: int, lies := false) -> void:
	if s == _fallen:
		return
	_fallen = s
	_fell_at = 0.0 if lies else FALL + (_goes[0].times[-1] - _now if not _goes.is_empty() else 0.0)
	set_process(_fell_at > 0.0 or not _goes.is_empty() or not _gone.is_empty())
	queue_redraw()
	board.queue_redraw()


func _process(delta: float) -> void:
	# A long frame does not make a piece jump.
	_now += minf(delta, 0.05)
	_fell_at = maxf(_fell_at - minf(delta, 0.05), 0.0)
	var n := _hidden.size()
	if _goes.all(func(one: Dictionary) -> bool: return _now >= one.times[-1]):
		_goes.clear()
		_hidden.clear()
	_gone = _gone.filter(func(one: Dictionary) -> bool: return _now < one.at + GONE)
	if n != _hidden.size():
		board.queue_redraw()
	queue_redraw()
	set_process(not _goes.is_empty() or not _gone.is_empty() or _fell_at > 0.0)


func _draw() -> void:
	for one in _gone:
		var t := clampf((_now - one.at) / GONE, 0.0, 1.0)
		board.piece(self, board.game, one.p, board.stands_at(one.s) - Vector2(0, t * 14.0), t == 0.0, board.TIMES, Color(1, 1, 1, 1.0 - t))
	if _fallen >= 0:
		_draw_fallen()
	for one in _goes:
		var i := 1
		while i < one.times.size() - 1 and _now > one.times[i]:
			i += 1
		var t := clampf((_now - one.times[i - 1]) / (one.times[i] - one.times[i - 1]), 0.0, 1.0)
		var soft := smoothstep(0.0, 1.0, t)
		_lifted(one.p, one.points[i - 1].lerp(one.points[i], soft), sin(t * PI) * LIFT)
	if _held >= 0:
		_lifted(board.piece_on(_held), held_at() + Vector2(0, HELD), HELD)


## Piece `p` `up` over where it would stand at `at`, its shade left there.
func _lifted(p: int, at: Vector2, up: float) -> void:
	draw_rect(Rect2((at + Vector2(3, board.PIECE.y - 2) * board.TIMES).round(), Vector2(13, 2) * board.TIMES), Color(0, 0, 0, 0.22))
	board.piece(self, board.game, p, (at - Vector2(0, up)).round(), false)


func _draw_fallen() -> void:
	var t := 1.0 - clampf(_fell_at / FALL, 0.0, 1.0)
	# It tips over its foot, faster and faster, and comes to lie in the middle of its square.
	var size_: Vector2 = board.PIECE * board.TIMES
	var foot: Vector2 = board.stands_at(_fallen) + Vector2(size_.x * 0.75, size_.y)
	draw_set_transform(foot - Vector2(size_.x * 0.7, size_.x * 0.2) * t * t, PI / 2.0 * t * t)
	board.piece(self, board.game, board.piece_on(_fallen), Vector2(-size_.x * 0.75, -size_.y), t == 0.0)
	draw_set_transform(Vector2.ZERO)
