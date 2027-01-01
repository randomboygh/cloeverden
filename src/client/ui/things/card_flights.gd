extends Control
## The cards and chips on the move over the cards' window (CardWindow): each goes from one place to another, turning over on its way
## where its side changes. A place is a Callable giving [the corner, how large], asked anew every frame, as the window may be laid
## out meanwhile. Whoever draws the place a card goes to leaves it out while it is on its way (`hides`) and is drawn anew when
## it has come (`landed`). Nothing is worked out here while nothing moves.

const Party := preload("res://src/shared/game/people/card_party.gd")
const Face := preload("res://src/client/ui/things/card_face.gd")

## Seconds a card goes, and between two cards that follow each other.
const SECS := 0.28
const NEXT := 0.07
## How high a card is lifted on its way, by its shade.
const LIFT := 7.0

## Something came to its place: what was hidden there shows.
signal landed

var look := Face.COURT
## {"card" (NONE a back), "chip" (-1 none), "from", "to", "seen" and "at" since when it is drawn and moves, "secs", "turn" its side
## changes: 1 to its face, -1 to its back, "fade", "shade", "hides" whether its place waits for it, "stays" it lies there until let go}.
var _all: Array[Dictionary] = []
var _now := 0.0


func _init(look_: int) -> void:
	look = look_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Sends card `card` from `from` to `to`, `wait` seconds from now; `more` as in `_all`. Gives the seconds until it has come.
func send(card: int, from: Callable, to: Callable, wait := 0.0, more := {}) -> float:
	var one := {"card": card, "chip": -1, "from": from, "to": to, "at": _now + wait, "seen": _now + wait, "secs": SECS, "turn": 0, "fade": false,
		"shade": true, "hides": card != Party.NONE, "stays": false}
	one.merge(more, true)
	# What lies there before it goes is seen from the `seen` given, in seconds from now.
	if more.has("seen"):
		one.seen = _now + float(more.seen)
	_all.append(one)
	set_process(true)
	queue_redraw()
	return wait + one.secs


## Whether card `card` is on its way to where it belongs.
func hides(card: int) -> bool:
	return _all.any(func(one: Dictionary) -> bool: return one.card == card and one.hides)


func busy() -> bool:
	return not _all.is_empty()


## Seconds until card `card` has come to its place, 0 when it is not on its way.
func left(card: int) -> float:
	for one in _all:
		if one.card == card and one.hides:
			return maxf(one.at + one.secs - _now, 0.0)
	return 0.0


## A card that stays where it came (`stays`) goes as soon as it has come: its place shows it by itself now.
func let_go(card: int) -> void:
	for one in _all:
		if one.card == card:
			one.stays = false
	_clear()


## Card `card` is taken off its way. Where it was: [the corner, how large], [] when it was not on its way.
func stop(card: int) -> Array:
	for one in _all:
		if one.card == card:
			var spot := _spot(one)
			_all.erase(one)
			queue_redraw()
			landed.emit()
			return spot
	return []


## Everything is where it belongs at once.
func finish() -> void:
	if not _all.is_empty():
		_all.clear()
		_clear()
		landed.emit()


func _process(delta: float) -> void:
	# A long frame does not make a card jump.
	_now += minf(delta, 0.05)
	_clear()


func _clear() -> void:
	var n := _all.size()
	_all = _all.filter(func(one: Dictionary) -> bool: return one.stays or _now < one.at + one.secs)
	queue_redraw()
	if _all.size() < n:
		landed.emit()
	if _all.is_empty():
		set_process(false)


## How far on its way it is, 0..1: quick at first, then slower.
func _way(one: Dictionary) -> float:
	var t := clampf((_now - one.at) / one.secs, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


func _spot(one: Dictionary) -> Array:
	var t := _way(one)
	# Before it goes, and once it has come, the other end may have no place.
	var a: Array = one.from.call() if t < 1.0 else one.to.call()
	var b: Array = one.to.call() if t > 0.0 else a
	return [a[0].lerp(b[0], t), lerpf(a[1], b[1], t)]


func _draw() -> void:
	for one in _all:
		if _now < one.seen:
			continue
		var spot := _spot(one)
		var t := _way(one)
		var at: Vector2 = spot[0]
		var k: float = spot[1]
		var tint := Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, t) if one.fade else 1.0)
		if one.chip >= 0:
			Face.chip(self, one.chip, at, k, tint)
			continue
		if one.card == Party.NONE and one.fade and tint.a <= 0.0:
			continue
		var up := sin(t * PI) * LIFT
		var side: int = one.card
		var wide := 1.0
		if one.turn != 0:
			wide = maxf(absf(cos(t * PI)), 0.06)
			if (t < 0.5) == (one.turn > 0):
				side = Party.NONE
		var size_ := Face.SIZE * k
		draw_set_transform(Vector2(at.x + size_.x * (1.0 - wide) / 2.0, at.y - up), 0.0, Vector2(wide, 1.0))
		if up > 1.0 and one.shade:
			Face.shade(self, Vector2(2.0, up + 2.0), k, 0.22 * tint.a)
		Face.card(self, side, Vector2.ZERO, k, look, tint, one.shade and up <= 1.0)
		draw_set_transform(Vector2.ZERO)
