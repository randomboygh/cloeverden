extends Control
## The board of draughts and chess in its window (BoardWindow): its squares, the pieces on them (assets/ui/board_pieces.png,
## drawn by tools/art/board/board_pieces.py), the last move, and the moving of a piece: a tap on one of the player's own
## lights the squares it may go to, a tap there, or letting go of it there, makes the move (`made`). In draughts a taking
## of several is gone over square by square, or at once to its end where only one way leads there; those that must take
## are framed. Pieces go to their squares before one's eyes, and one may be dragged (BoardMoves). A pawn on its last row
## asks what it becomes on the board itself. The rules are the shared ones
## (ChessRules, DraughtsRules); the server asks them again.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")

const Moves := preload("res://src/client/ui/things/board_moves.gd")
const PIECES := preload("res://assets/ui/board_pieces.png")
## A piece in the picture and how much larger it is drawn; the signs of the moves' line under the pieces.
const PIECE := Vector2(17, 21)
const TIMES := 2.0
const SIGN := Vector2(7, 7)
## The board's frame.
const EDGE := 5
## The least and the most a square is wide, in UI pixels.
const LEAST := 30
const MOST := 42

const LIGHT := Color("#cda46c")
const DARK := Color("#865834")
const RIM := Color("#1c100a")
const WOOD := Color("#6b4426")
const WOOD_LIT := Color("#8a5c36")
const LAST := Color(0.95, 0.75, 0.25, 0.34)
const PICKED := Color(0.56, 0.82, 0.42, 0.55)
const MAY := Color("#8fd16a")
const TAKES := Color("#e0613f")
const MUST := Color("#e9b44c")

## The player made move `move`, one the rules allow.
signal made(move: String)

var side := MOST
var game := "chess"
## The position shown (Party.position) and the squares of the last move in it.
var _s: Dictionary = {}
var _last: Array[int] = []
## Seen from the dark side.
var turned := false
## Whether the player may move now, and the moves the rules allow them.
var _legal: Array[String] = []
## The squares gone over of the move being made, the piece's own first.
var _path: Array[int] = []
## The promotions to pick one of.
var _becomes: Array[String] = []
var _pressed_at := -1
## The move that led to the position shown, and how many of its squares the player's piece has gone over already.
var _by := ""
var _gone_over := 0
## Where the finger let go of the piece just moved, Vector2.INF when it was not dragged.
var _let_go := Vector2.INF
var moves: Moves
## The board was shown before: a game found lost has its king lying already.
var _seen := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	moves = Moves.new(self)
	moves.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(moves)
	set_side(MOST)


func set_side(to: int) -> void:
	side = to
	custom_minimum_size = Vector2.ONE * (side * 8 + 2 * EDGE)
	queue_redraw()


## Shows position `s` of game `of`, reached by move `last` ("" none); `may` the player moves in it.
func show_position(of: String, s: Dictionary, last: String, may: bool, seen_from_dark: bool) -> void:
	_go_to(of, s, last, seen_from_dark)
	game = of
	_s = s
	_by = last
	_last = squares_of(last)
	turned = seen_from_dark
	_legal.assign(Party.rules(of).legal(s) if may else [])
	_path.clear()
	_becomes.clear()
	queue_redraw()


## Sets the pieces going from the position shown to `s`, one move on by `last` or one back; anything else is shown at once.
func _go_to(of: String, s: Dictionary, last: String, seen_from_dark: bool) -> void:
	var was := _s
	if not was.is_empty() and was.b == s.b and game == of and turned == seen_from_dark:
		return
	moves.fall(-1)
	moves.hold(-1)
	moves.finish()
	if was.is_empty() or game != of or turned != seen_from_dark or not (is_inside_tree() or moves.always):
		return
	var r = Party.rules(of)
	if last != "" and r.after(was, last).b == s.b:
		moves.go(was, s, last, false, _gone_over, _let_go)
	elif _by != "" and r.after(s, _by).b == was.b:
		moves.go(was, s, _by, true)
	_gone_over = 0
	_let_go = Vector2.INF


## The king of side `side` falls, the game lost (-1: none has); chess alone.
func fall(side_: int) -> void:
	moves.fall(_s.b.find(Chess.KING + side_ * Chess.DARK) if side_ >= 0 and game == "chess" and not _s.is_empty() else -1, not moves.is_processing() and not _seen)
	_seen = true


## The piece on square `s` now, where the one being moved stands for the moment.
func piece_on(s: int) -> int:
	if _path.size() > 1:
		return _s.b[_path[0]] if s == _path[-1] else (0 if s == _path[0] else _s.b[s])
	return _s.b[s]


## The corner of the picture of a piece that stands on square `s`.
func stands_at(s: int) -> Vector2:
	return _corner(s) + Vector2(floorf((side - PIECE.x * TIMES) / 2.0), side - 4 - PIECE.y * TIMES)


## The squares move `move` goes over.
static func squares_of(move: String) -> Array[int]:
	var out: Array[int] = []
	for i in move.length() / 2:
		out.append(Chess.square_of(move.substr(i * 2, 2)))
	return out


## The picture's part with piece `p` (its number in the rules) of game `of`.
static func region_of(of: String, p: int) -> Rect2:
	var row := (0 if of == "chess" else 2) + (1 if p & Chess.DARK else 0)
	return Rect2(Vector2((p & 7) - 1, row) * PIECE, PIECE)


## The picture's part with the sign of the piece written `letter` (ChessRules.LETTERS).
static func sign_of(letter: String) -> Rect2:
	return Rect2(Vector2((Chess.LETTERS.find(letter) - 1) * SIGN.x, PIECE.y * 4), SIGN)


## The moves that begin as `_path` does.
func _ways() -> Array:
	return _legal.filter(func(m: String) -> bool: return squares_of(m).slice(0, _path.size()) == _path)


## Where the piece picked may go on to: the next square of each way, and the last one of a way none other ends at.
func _targets() -> Dictionary:
	var out := {}
	if _path.is_empty():
		return out
	var ends := {}
	for m: String in _ways():
		var over := squares_of(m)
		if over.size() > _path.size():
			out[over[_path.size()]] = true
			ends[over[-1]] = ends.get(over[-1], 0) + (1 if m.length() % 2 == 0 or m.ends_with("q") else 0)
	for s: int in ends:
		if ends[s] == 1:
			out[s] = true
	return out


## The player touched square `s`. True when the touch meant something.
func touch(s: int) -> bool:
	if not _becomes.is_empty():
		var i := _picks().find(s)
		var move := _becomes[i] if i >= 0 else ""
		_becomes.clear()
		_path.clear()
		queue_redraw()
		if move != "":
			made.emit(move)
		return true
	if _legal.is_empty() or s < 0:
		return false
	queue_redraw()
	if _path.size() < 2 and _legal.any(func(m: String) -> bool: return squares_of(m)[0] == s):
		_path.assign([s] if _path != [s] else [])
		return true
	if not _targets().has(s):
		if _path.size() < 2:
			_path.clear()
		return false
	var ways := _ways()
	var next := ways.filter(func(m: String) -> bool: return squares_of(m)[_path.size()] == s)
	if next.is_empty():
		next = ways.filter(func(m: String) -> bool: return squares_of(m)[-1] == s)
	if next.size() > 1 and next[0].length() % 2 == 1:
		_becomes.assign(next)
	elif next.size() == 1:
		_gone_over = _path.size() - 1
		_path.clear()
		made.emit(next[0])
		_gone_over = 0
	else:
		_path.append(s)
		moves.step(_path[-2], s, _let_go)
	return true


## The squares the pieces to become are shown on: from the pawn's last square towards the middle, the queen first.
func _picks() -> Array[int]:
	var out: Array[int] = []
	var at := squares_of(_becomes[0])[1]
	_becomes.sort_custom(func(a: String, b: String) -> bool: return "qnrb".find(a[-1]) < "qnrb".find(b[-1]))
	for i in _becomes.size():
		out.append(at + 8 * i * (1 if at < 8 else -1))
	return out


func _square_at(at: Vector2) -> int:
	var q := ((at - Vector2.ONE * EDGE) / side).floor()
	if q.x < 0 or q.y < 0 or q.x > 7 or q.y > 7:
		return -1
	var s := int(q.y) * 8 + int(q.x)
	return 63 - s if turned else s


## The corner of square `s` on the control.
func _corner(s: int) -> Vector2:
	var k := 63 - s if turned else s
	return Vector2(EDGE + k % 8 * side, EDGE + k / 8 * side)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _pressed_at >= 0 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		# A piece picked follows the finger once it leaves its square.
		if not _path.is_empty() and _path[-1] == _pressed_at and (moves.holds() or _square_at(event.position) != _pressed_at):
			moves.hold(_pressed_at, event.position)
			accept_event()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var s := _square_at(event.position)
	if event.pressed:
		_pressed_at = s
		touch(s)
	else:
		# Dragged: let go of over a square it may go to.
		if s != _pressed_at and _becomes.is_empty() and _targets().has(s):
			_let_go = moves.held_at() if moves.holds() else Vector2.INF
			moves.hold(-1)
			touch(s)
			_let_go = Vector2.INF
		elif moves.holds():
			moves.drop(_pressed_at)
		_pressed_at = -1
	accept_event()


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, Vector2.ONE * (side * 8 + 2 * EDGE))
	draw_rect(all, RIM)
	draw_rect(all.grow(-1), WOOD)
	draw_rect(Rect2(1, 1, all.size.x - 2, 1), WOOD_LIT)
	draw_rect(all.grow(1 - EDGE), RIM)
	if _s.is_empty():
		return
	for s in 64:
		_draw_square(s)
	var targets := _targets()
	# From the far row to the near one: a tall piece stands over the square behind it.
	for k in 64:
		var s := 63 - k if turned else k
		var p := piece_on(s)
		if p != 0 and not moves.hides(s):
			piece(self, game, p, stands_at(s), true)
		if targets.has(s):
			var at := _corner(s)
			if p == 0:
				var mid := at + Vector2.ONE * floorf(side / 2.0)
				draw_rect(Rect2(mid - Vector2(5, 7), Vector2(10, 14)), MAY)
				draw_rect(Rect2(mid - Vector2(7, 5), Vector2(14, 10)), MAY)
			else:
				draw_rect(Rect2(at + Vector2.ONE, Vector2.ONE * (side - 2)), TAKES, false, 2)
	if not _becomes.is_empty():
		_draw_picks()


func _draw_square(s: int) -> void:
	var r := s / 8
	var f := s % 8
	var q := Rect2(_corner(s), Vector2.ONE * side)
	var c := LIGHT if (r + f) % 2 == 0 else DARK
	draw_rect(q, c)
	# The grain of the wood.
	for i in 4:
		var h := posmod(r * 73 + f * 151 + i * 37, 19)
		draw_rect(Rect2(q.position + Vector2((h * 2) % (side - 18), 4 + i * (side / 4) + (h % 3) * 2), Vector2(10 + (h % 5) * 2, 2)), c.darkened(0.07))
	if s in _last:
		draw_rect(q, LAST)
	if s in _path:
		draw_rect(q, PICKED)
	elif _path.is_empty() and game != "chess" and not _legal.is_empty() and _must(s):
		draw_rect(q.grow(-1), MUST, false, 2)
	# The names of the files and the rows in the corners of the near row and the left file.
	var k := 63 - s if turned else s
	var ink := DARK if (r + f) % 2 == 0 else LIGHT
	if k % 8 == 0:
		draw_string(UiStyle.font(), q.position + Vector2(2, 9), str(8 - r), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, ink)
	if k / 8 == 7:
		draw_string(UiStyle.font(), q.position + Vector2(side - 7, side - 3), Chess.FILES[f], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, ink)


## Whether the piece on `s` is one of those that must take now.
func _must(s: int) -> bool:
	return _legal.any(func(m: String) -> bool:
		var over := squares_of(m)
		if over[0] != s:
			return false
		var way := Vector2i(over[1] % 8 - s % 8, over[1] / 8 - s / 8)
		# A taking passes over a piece of the other side.
		for i in range(1, absi(way.x)):
			if _s.b[s + signi(way.x) * i + signi(way.y) * i * 8] != 0:
				return true
		return false)


func _draw_picks() -> void:
	draw_rect(Rect2(Vector2.ONE * EDGE, Vector2.ONE * side * 8), Color(0.05, 0.03, 0.02, 0.5))
	var squares := _picks()
	for i in squares.size():
		var q := Rect2(_corner(squares[i]), Vector2.ONE * side)
		draw_rect(q, UiStyle.INK)
		draw_rect(q, MUST, false, 2)
		piece(self, game, Chess.BECOMES[_becomes[i][-1]] + (_s.b[_path[0]] & Chess.DARK), q.position + Vector2(floorf((side - PIECE.x * TIMES) / 2.0), side - 4 - PIECE.y * TIMES), false)


## Draws piece `p` of game `of` on `c` with its corner at `at`, `times` as large as its picture; with the shade under it.
static func piece(c: CanvasItem, of: String, p: int, at: Vector2, shade: bool, times := TIMES, tint := Color.WHITE) -> void:
	if shade:
		c.draw_rect(Rect2(at + Vector2(3, PIECE.y - 2) * times, Vector2(13, 2) * times), Color(0, 0, 0, 0.22))
	c.draw_texture_rect_region(PIECES, Rect2(at, PIECE * times), region_of(of, p), tint)
