extends Control
## The lock on the action button (WorkLock), drawn over the button and past its edges. While the button is held and there
## is work to go on with, a narrow slot stands at its corner, an open lock at the top of it and arrows running down;
## the finger pulling down brings the lock down with it (TouchButton.pull) onto the button, where it snaps shut and
## stays as a badge. While it is shut, lights run round the button's edge; they stand still while the body rests.

const UiStyle := preload("res://src/client/common/ui_style.gd")

## The slot comes this long after the button was pressed (a tap shows nothing), over this long, and goes again when it
## was not pulled for this long, seconds.
const HINT_AFTER := 0.35
const HINT_FADE := 0.12
const HINT_STAYS := 2.5
## How long the lock takes to snap shut, seconds.
const SNAP := 0.2
## The badge's side and its middle from the button's upper corner (the one away from the thumb); how far over it the lock
## hangs open.
const BADGE := 26.0
const SEAT := Vector2(9, 9)
const HANGS := 27.0
## The lights: how many, how long each is and how fast they run, in the button's pixels.
const LIGHTS := 3
const LIGHT_LONG := 26.0
const LIGHT_PACE := 52.0
const LIGHT := Color("#fff3cf")

## Which of the looks shown is drawn (the mock-ups).
static var look := "a"

var game
var button
var _held := 0.0
var _snap := 0.0
var _run := 0.0
var _may := false
var _drawn := false


func _init(g, b) -> void:
	game = g
	button = b
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if game.get("controls") == null or not is_visible_in_tree():
		return
	var lock = game.controls.work_lock
	if button._finger != button.NONE and not lock.on:
		if _held == 0.0:
			_may = false
		_held += delta
		button.pulls = lock.allowed() and not game.controls.mode().on
		if not _may and _held >= HINT_AFTER * 0.5:
			_may = button.pulls and not lock.at_work().is_empty()
	else:
		_held = 0.0
	if lock.on:
		_snap = minf(SNAP, _snap + delta)
		if not lock.resting():
			_run += delta
	else:
		_snap = 0.0
	var draws: bool = lock.on or _hint() > 0.0
	if draws or _drawn:
		queue_redraw()
	_drawn = draws


## How plain the slot shows now, 0 to 1.
func _hint() -> float:
	if not _may or _held <= HINT_AFTER:
		return 0.0
	var fades := 0.0 if button.pull > 0.0 else clampf((_held - HINT_AFTER - HINT_STAYS) / HINT_FADE, 0.0, 1.0)
	return clampf((_held - HINT_AFTER) / HINT_FADE, 0.0, 1.0) - fades


func _draw() -> void:
	var lock = game.controls.work_lock
	if lock.on:
		_draw_shut()
	else:
		_draw_slot(_hint(), button.pull)


## The middle of the shut lock's badge.
func _seat() -> Vector2:
	return Vector2(size.x - SEAT.x if game.hud.left_handed else SEAT.x, SEAT.y)


func _draw_shut() -> void:
	var k := _snap / SNAP
	if look == "a":
		_draw_lights()
	if look == "b":
		_picture("work_lock_big", Vector2(size.x * 0.5, 27.0 - roundf((1.0 - k) * (1.0 - k) * 8.0)))
		return
	# It comes down the last pixels, a little past its place, and settles.
	var drop := roundf(sin(k * PI) * 2.0)
	_plate(Rect2(_seat() - Vector2.ONE * BADGE * 0.5, Vector2.ONE * BADGE), 1.0)
	_picture("work_lock", _seat() + Vector2(0, drop))


func _draw_slot(alpha: float, pull: float) -> void:
	if alpha <= 0.0:
		return
	var foot := _seat()
	var top := foot - Vector2(0, HANGS)
	_plate(Rect2(top - Vector2.ONE * BADGE * 0.5, Vector2(BADGE, BADGE + HANGS)), alpha)
	# The arrows run down one after the other, under the lock.
	for i in 3:
		var y := top.y + 14.0 + i * 7.0
		if y < top.y + pull * HANGS + 11.0:
			continue
		var lit := 0.5 + 0.5 * maxf(0.0, sin(_held * 6.0 - i * 1.1))
		_picture("lock_way", Vector2(foot.x, y), alpha * lit)
	_picture("work_lock_open", top.lerp(foot, pull), alpha)


func _plate(r: Rect2, alpha: float) -> void:
	draw_set_transform(Vector2.ZERO)
	if alpha >= 1.0:
		draw_style_box(UiStyle.panel(Vector4.ZERO), r)
	else:
		draw_rect(r.grow(-1), Color(UiStyle.PANEL, UiStyle.PANEL.a * alpha))


## Icon `name` with its middle at `at`.
func _picture(name: String, at: Vector2, alpha := 1.0) -> void:
	var t := UiStyle.icon(name)
	draw_texture(t, (at - t.get_size() * 0.5).round(), Color(1, 1, 1, alpha))


## The lights running round the button's edge, each brightest at its head.
func _draw_lights() -> void:
	var cut := 9.0
	var w := size.x
	var h := size.y
	var way := PackedVector2Array([Vector2(cut, 1), Vector2(w - cut, 1), Vector2(w - 1, cut), Vector2(w - 1, h - cut),
		Vector2(w - cut, h - 1), Vector2(cut, h - 1), Vector2(1, h - cut), Vector2(1, cut), Vector2(cut, 1)])
	var long := 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	for n in LIGHTS:
		var head := fposmod(_run * LIGHT_PACE + long * n / LIGHTS, long)
		var back := 0.0
		while back < LIGHT_LONG:
			var p := _along(way, fposmod(head - back, long))
			draw_rect(Rect2((p - Vector2.ONE).round(), Vector2(2, 2)), Color(LIGHT, 1.0 - back / LIGHT_LONG))
			back += 2.0


static func _along(way: PackedVector2Array, d: float) -> Vector2:
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if d <= l:
			return way[i].lerp(way[i + 1], d / l)
		d -= l
	return way[-1]
