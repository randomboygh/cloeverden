extends RefCounted
## A press held, one rule for the whole client (the user's ask of 2026-12-29): a tap does the main thing at once, a press
## held still for HOLD_MS opens the menu of the rest (HoldMenu, HoldList) or takes the thing up (the bag, the build mode).
## There is no double tap anywhere. Whoever waits for a hold says so (`begin`) and that it is over (`end`): from RING_MS on
## a ring of pixels fills round the finger (HoldRing on the HUD; the map draws its own), and as it is full the phone buzzes.
## Work that goes on while it is held (the ground, a tree, a wild beast) has no ring.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

## How long a press is held, ms, and from when on its ring shows: a quick tap shows none.
const HOLD_MS := 350
const RING_MS := 120
## How far a held finger may move and still be held, in UI pixels.
const SLIP := 10.0
## The buzz of a hold come to its end, ms.
const BUZZ_MS := 20
## The finger given for the mouse's left button, where a finger is a touch's index.
const MOUSE := -2
## The ring's radius and thickness, in its own pixels, and how many parts it fills by.
const RADIUS := 24
const THICK := 3

## The press that is held now: who waits for it (an object's id, 0 none), where the finger is (screen pixels), since when.
static var _who := 0
static var _at := Vector2.ZERO
static var _since := 0
## The ring's pixels in the order they fill, clockwise from the top.
static var _dots: Array[Vector2i] = []


## `who` waits for a press at screen point `at` to be held.
static func begin(who: Object, at: Vector2) -> void:
	_who = who.get_instance_id()
	_at = at
	_since = Time.get_ticks_msec()


## `who` waits no more: lifted, moved off, or the hold is done.
static func end(who: Object) -> void:
	if _who == who.get_instance_id():
		_who = 0


## The hold of `who` has come to its end: the ring goes, the phone buzzes.
static func done(who: Object, game) -> void:
	end(who)
	if game != null:
		Vibration.buzz(game, BUZZ_MS)


## The finger of the press moved to `at`.
static func move(who: Object, at: Vector2) -> void:
	if _who == who.get_instance_id():
		_at = at


static func waiting() -> bool:
	return _who != 0


static func at() -> Vector2:
	return _at


## How full the ring is now, 0..1; -1 for none.
static func share() -> float:
	return share_of(Time.get_ticks_msec() - _since) if _who != 0 else -1.0


## How full the ring of a press held `ms` is, 0..1; -1 before it shows and past its end.
static func share_of(ms: int) -> float:
	return -1.0 if ms < RING_MS or ms > HOLD_MS + 100 else clampf(float(ms - RING_MS) / (HOLD_MS - RING_MS), 0.0, 1.0)


## Draws the ring round `middle` on `c`, `full` of it in `color` and the rest dark.
static func draw_ring(c: CanvasItem, middle: Vector2, full: float, color := UiStyle.ACCENT) -> void:
	if _dots.is_empty():
		_make_dots()
	var m := middle.floor()
	var lit := roundi(_dots.size() * full)
	for i in _dots.size():
		c.draw_rect(Rect2(m + Vector2(_dots[i]), Vector2.ONE), color if i < lit else Color(UiStyle.DARK_INK, 0.6))


static func _make_dots() -> void:
	for y in range(-RADIUS, RADIUS + 1):
		for x in range(-RADIUS, RADIUS + 1):
			var d := Vector2(x, y).length()
			if d <= RADIUS + 0.3 and d > RADIUS - THICK + 0.3:
				_dots.append(Vector2i(x, y))
	_dots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _turn(a) < _turn(b))


static func _turn(p: Vector2i) -> float:
	return fposmod(atan2(p.x, -p.y), TAU)
