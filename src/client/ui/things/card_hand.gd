extends Control
## The player's own cards in the cards' window (CardWindow), one over another, in as many rows as they need: those that may
## be played stand higher, the others are dim on the player's turn; a tap on one says which (`touched`). When the hand
## changes the cards slide to their new places; a tap goes by the places.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Party := preload("res://src/shared/game/people/card_party.gd")
const Face := preload("res://src/client/ui/things/card_face.gd")

const K := 2.0
const IN_ROW := 12
const LARGE := 3.0
## How far a card reaches out over the others, a picked one twice as far.
const UP := 8.0
## A row lies over the one before it, the corners of whose cards stay seen.
const NEXT_ROW := 42.0
const FAR := 56.0
## How quickly a card slides to its place: the share of the way left after a second is e to the minus this.
const SLIDE := 16.0
const DIM := Color(0.55, 0.52, 0.5)

signal touched(card: int)

var look := Face.COURT
var _cards: Array = []
var _may: Array = []
var _picked := Party.NONE
## Whether the party waits for the player: then what may not be played is dim.
var _asked := false
## The two cards of poker, large and in the middle; nothing to touch.
var large := false
## Where each card is drawn now: on its way to its place.
var _at := {}
## The size the places were worked out for: after another one the cards stand where they belong at once.
var _for := Vector2.ZERO
## The cards on their way here are not drawn yet (CardFlights.hides).
var hides := func(_card: int) -> bool: return false


func _init(look_: int) -> void:
	look = look_
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_size_up()


func show_cards(cards: Array, may: Array, picked: int, asked: bool) -> void:
	_asked = asked
	_cards = cards
	_may = may
	_picked = picked
	_size_up()
	for c: int in _at.keys():
		if not c in cards:
			_at.erase(c)
	set_process(true)
	queue_redraw()


## The cards slide where they belong.
func _process(delta: float) -> void:
	var moves := false
	var share := 1.0 if size != _for else 1.0 - exp(-SLIDE * minf(delta, 0.05))
	_for = size
	for i in _cards.size():
		var to := _place(i)
		var at: Vector2 = _at.get(_cards[i], to)
		at = at.lerp(to, share)
		if at.distance_squared_to(to) < 0.3:
			at = to
		moves = moves or at != to
		_at[_cards[i]] = at
	queue_redraw()
	set_process(moves)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		set_process(true)


## Card `i`'s place, large cards' too.
func _place(i: int) -> Vector2:
	return Vector2(floorf(size.x / 2.0) - 81 + i * 84, 4) if large else place(i)


## Where card `card` is or comes to, [the corner, how large] (CardFlights); the middle of the hand for one not in it yet.
func spot(card: int) -> Array:
	var i := _cards.find(card)
	var k := LARGE if large else K
	return [_place(i) if i >= 0 else Vector2((size.x - Face.SIZE.x * k) / 2.0, 2 * UP), k]


## Where card `card` is drawn now.
func drawn_at(card: int) -> Vector2:
	return _at.get(card, spot(card)[0])


## Card `card` is put at `at` and slides to its place from there.
func put_at(card: int, at: Vector2) -> void:
	_at[card] = at
	set_process(true)


func _rows() -> int:
	return maxi(ceili(_cards.size() / float(IN_ROW)), 1)


func _size_up() -> void:
	if large:
		custom_minimum_size = Vector2(0, Face.SIZE.y * LARGE + 8)
		return
	custom_minimum_size = Vector2(0, Face.SIZE.y * K + 2 * UP + 4 + (_rows() - 1) * NEXT_ROW)


## Where card `i` of the hand lies.
func place(i: int) -> Vector2:
	var rows := _rows()
	var each := ceili(_cards.size() / float(rows))
	var row := i / each if each > 0 else 0
	var step := minf(FAR, (size.x - Face.SIZE.x * K - K) / maxf(each - 1, 1.0))
	var up := 2.0 if _cards[i] == _picked else (1.0 if _cards[i] in _may else 0.0)
	return Vector2(floorf((i - row * each) * step), 2 * UP - up * UP + row * NEXT_ROW)


## The card at point `at`, Party.NONE for none.
func card_at(at: Vector2) -> int:
	for i in range(_cards.size() - 1, -1, -1):
		if Rect2(place(i), Face.SIZE * K).has_point(at):
			return _cards[i]
	return Party.NONE


func _gui_input(event: InputEvent) -> void:
	if not large and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var card := card_at(event.position)
		if card != Party.NONE:
			touched.emit(card)
		accept_event()


func _draw() -> void:
	for i in _cards.size():
		var c: int = _cards[i]
		if hides.call(c):
			continue
		var lit: bool = _asked if large else (not _asked or c in _may)
		Face.card(self, c, _at.get(c, _place(i)) if size == _for else _place(i), LARGE if large else K, look, Color.WHITE if lit else DIM)
