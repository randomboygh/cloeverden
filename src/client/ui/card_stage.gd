extends Control
## One collectible card alive: it rocks by itself as its grade does (paper flutters, metal is slow and heavy, the gem
## floats), turns after the finger, springing back when let go, and after the phone itself in the Android app
## (gravity), and flips over into another grade with a sweep of light and sparks. The knowledge book's page of a card
## (AlbumCard) and the card on the whole screen (CardViewer) hold one.

const CardFace := preload("res://src/client/ui/card_face.gd")
const CardNames := preload("res://src/client/ui/card_names.gd")

## The card was tapped, not turned.
signal tapped

## How each grade rocks: [how far (rad), how fast] nodding, aside and in its plane, [how far, how fast] up and down in
## the card's pixels, and the paper's quick flutter.
const SWAY := [
	{"x": Vector2(0.085, 1.5), "y": Vector2(0.12, 1.15), "z": Vector2(0.030, 0.9), "up": Vector2(2.0, 1.3), "quick": 0.035},
	{"x": Vector2(0.075, 0.62), "y": Vector2(0.15, 0.5), "z": Vector2(0.012, 0.45), "up": Vector2(1.5, 0.6), "quick": 0.0},
	{"x": Vector2(0.10, 0.74), "y": Vector2(0.20, 0.58), "z": Vector2(0.014, 0.5), "up": Vector2(2.5, 0.7), "quick": 0.0},
	{"x": Vector2(0.11, 0.70), "y": Vector2(0.23, 0.54), "z": Vector2(0.016, 0.45), "up": Vector2(3.0, 0.65), "quick": 0.0},
	{"x": Vector2(0.13, 0.80), "y": Vector2(0.26, 0.62), "z": Vector2(0.026, 0.5), "up": Vector2(5.0, 0.8), "quick": 0.0},
]
## The sparks a card of each grade flies apart in when it is made; the gem's are of every colour.
const SPARKS := [[Color("e6d3a5"), Color("c4a872")], [Color("df8c50"), Color("57a48d")], [Color("e6eef5"), Color("9be8ff")],
	[Color("f6cd52"), Color("fffce4")], []]
## How far a finger at the card's edge turns it (rad): nodding, aside.
const REACH := Vector2(0.55, 0.68)
## The spring that turns it: how strongly it pulls and how much it is held back, held by a finger and let go.
const HELD := Vector2(170.0, 21.0)
const FREE := Vector2(74.0, 6.2)
## A flip: its seconds, the part of it till the card stands edge on and is changed, how near it comes.
const FLIP := 0.74
const EDGE_ON := 0.42
const NEARER := 60.0
## Seconds between the sweeps of light over a card of metal, and how fast one goes.
const GLINT_EVERY := 5.5
const GLINT_PACE := 2.6
## How far a finger may move and still have tapped, in the control's pixels.
const TAP := 8.0
## How far the phone's own turn turns the card, and in how many seconds the way it is held becomes its rest.
const LEAN := 0.9
const LEAN_MOST := 0.5
const LEAN_REST := 4.0

var face := CardFace.new()
var _names := CardNames.new()
var _air := Control.new()
var _tilt := Vector2.ZERO
var _pace := Vector2.ZERO
var _want := Vector2.ZERO
var _held := false
var _pressed_at := Vector2.INF
var _time := 0.0
var _flip := 1.0
## How far the card was turned aside and how near it was when the flip under way began: one asked for in the middle of
## another goes on from there.
var _from := Vector2.ZERO
var _next: Array = []
var _glint_at := 2.5
var _sparks: Array = []
## The way the phone was held when the card came, slowly following how it is held now; INF before it is known.
var _rest := Vector3.INF
var _lean := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_names)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.moving = true
	add_child(face)
	_air.set_anchors_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.draw.connect(_draw_sparks)
	add_child(_air)


## Shows card `card` (a record) in grade `grade`, `parts` of it when it is a sketch not whole yet. `flip`: it turns over
## into it; `made`: with sparks, as put together just now.
func show_card(card: Dictionary, grade: int, parts := 4, flip := false, made := false) -> void:
	if flip and not face.card.is_empty() and not _unseen():
		_next = [card, grade, parts, made]
		# Before it stands edge on the card has yet to change: into this one then. Later it turns away once more.
		if _flip >= EDGE_ON:
			_from = _flipped()
			_flip = 0.0
		return
	_next = []
	_flip = 1.0
	_put(card, grade, parts)


func _put(card: Dictionary, grade: int, parts: int) -> void:
	if face.card.is_empty() or face.card.id != card.id:
		_names.write([card.title])
	face.show_card(card, grade, _names, 0, parts)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_pressed_at = event.position
			_aim(event.position)
		else:
			if _held and _pressed_at.distance_to(event.position) < TAP:
				tapped.emit()
			_let_go()
		accept_event()
	elif event is InputEventMouseMotion:
		if _held:
			_aim(event.position)
			accept_event()
		elif not DisplayServer.is_touchscreen_available():
			# The pointer over it alone turns it a little.
			_aim(event.position)
			_want *= 0.55


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not _held:
		_want = Vector2.ZERO
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_let_go()
		_rest = Vector3.INF


func _unseen() -> bool:
	return is_inside_tree() and not is_visible_in_tree()


func _let_go() -> void:
	_held = false
	_want = Vector2.ZERO


## The finger at `at` presses the card there: that side goes back.
func _aim(at: Vector2) -> void:
	var p := (at / size.max(Vector2.ONE) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	_want = Vector2(-p.y * REACH.x, p.x * REACH.y)


func _process(delta: float) -> void:
	if _unseen() or face.card.is_empty():
		return
	var dt := minf(delta, 0.05)
	_time += dt
	_follow_phone(dt)
	var spring := HELD if _held else FREE
	_pace += ((_want + _lean - _tilt) * spring.x - _pace * spring.y) * dt
	_tilt += _pace * dt
	var over := 0.0
	var near := 0.0
	var shine := -9.0
	if _flip < 1.0:
		var was := _flip
		_flip = minf(1.0, _flip + dt / FLIP)
		if was < EDGE_ON and _flip >= EDGE_ON and not _next.is_empty():
			_put(_next[0], _next[1], _next[2])
			if _next[3]:
				_burst(_next[1])
			_next = []
		var at := _flipped()
		over = at.x
		near = at.y
		if _flip >= EDGE_ON:
			shine = -1.0 + 3.2 * (_flip - EDGE_ON) / (1.0 - EDGE_ON)
		_glint_at = _time + 4.0
	elif face.grade > 0 and _time > _glint_at:
		shine = -1.0 + (_time - _glint_at) * GLINT_PACE
		if shine > 2.4:
			_glint_at = _time + GLINT_EVERY
	var s: Dictionary = SWAY[face.grade]
	var k := 0.25 if _held else 1.0
	face.turn = Vector3(_wave(s.x, 1.3) * k + s.quick * sin(_time * 9.1) * sin(_time * 1.7) * k + _tilt.x,
		_wave(s.y, 0.0) * k + _tilt.y + over, _wave(s.z, 0.7) * k)
	face.lift = Vector3(0.0, _wave(s.up, 2.0) * k, near)
	face.moment = _time
	face.shine = shine
	_fly(dt)


## How far the flip turns the card aside now (rad) and how near it brings it.
func _flipped() -> Vector2:
	if _flip >= 1.0:
		return Vector2.ZERO
	var near := sin(_flip * PI) * NEARER
	if _flip < EDGE_ON:
		var out := _flip / EDGE_ON
		return Vector2(lerpf(_from.x, 1.5, out * out), near + _from.y * (1.0 - out))
	var o := (_flip - EDGE_ON) / (1.0 - EDGE_ON)
	return Vector2(-1.5 * pow(1.0 - o, 3.0) * cos(o * 4.2), near)


func _wave(a: Vector2, at: float) -> float:
	return a.x * sin(_time * a.y * 2.0 + at)


## The Android app (project.godot `sensors/enable_gravity`): the card leans as the phone does, so the eye looks into its
## window from the side it came to, as into a box in the phone; held another way for a while, the card comes to rest
## there. No gravity is told (a PC, the web page): nothing.
func _follow_phone(dt: float) -> void:
	var g := Input.get_gravity()
	if g.length_squared() < 1.0:
		_lean = Vector2.ZERO
		return
	g = g.normalized()
	if not _rest.is_finite():
		_rest = g
	_rest = _rest.lerp(g, minf(1.0, dt / LEAN_REST))
	# The nod is the turn from the rest about the screen's level line: held upright the pull's own height hardly changes.
	_lean = Vector2(_rest.y * g.z - _rest.z * g.y, g.x - _rest.x).clampf(-LEAN_MOST, LEAN_MOST) * LEAN


func _burst(grade: int) -> void:
	var middle := size * 0.5
	for i in 26 + grade * 14:
		var a := randf() * TAU
		var way := Vector2.from_angle(a)
		var c: Color = Color.from_hsv(randf(), 0.45, 1.0) if grade >= SPARKS.size() - 1 else SPARKS[grade][i % 2]
		_sparks.append([middle + way * Vector2(34.0, 52.0), way * (40.0 + randf() * (90.0 + grade * 34.0)) - Vector2(0.0, 30.0),
			0.5 + randf() * 0.7, c])


func _fly(dt: float) -> void:
	if _sparks.is_empty():
		return
	for s: Array in _sparks:
		s[0] += s[1] * dt
		s[1] = Vector2(s[1].x * 0.985, s[1].y + 90.0 * dt)
		s[2] -= dt
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	_air.queue_redraw()


func _draw_sparks() -> void:
	for s: Array in _sparks:
		var side := 3.0 if s[2] > 0.4 else 2.0 if s[2] > 0.2 else 1.0
		_air.draw_rect(Rect2((s[0] as Vector2).floor(), Vector2(side, side)), s[3])
