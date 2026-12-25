extends RefCounted
## The hand that plays a clip of the interface (the shot key `film`, tools/promo/README.md): a function of the
## shots' script, `film.call(this, i)`, called before each frame of `frames_every`, first for `film_lead` frames
## that are not kept (i below 0; `first` is true at the very first one, to set the stage). With this it does what a
## player's hand does: pushes the stick, taps (a real finger's events; a mark shows where, as a phone's «show
## taps» does), moves a PC's pointer. It also sets the day's time, keeps the interface's sparks on the clip's own
## clock, and takes a moment twice, in two looks of the interface, with a line of light running between them.

const WorldData := preload("res://src/shared/world/world_data.gd")
const UiLight := preload("res://src/client/common/ui_light.gd")
const IdleScreen := preload("res://src/client/ui/idle_screen.gd")
const Cards := preload("res://src/shared/content/cards.gd")

const CELL := WorldData.CELL
## Screen pixels of a pixel of the marks (an interface pixel on a phone 1200 pixels wide).
const PX := 3
## The frames a tap's mark comes in before the tap, and the ones it fades in after it.
const MARK_IN := 5
const MARK_OUT := 9

var tool: SceneTree
var main: Node
var shot: Dictionary
## The frame's number, below 0 before the kept ones.
var frame := 0
## Whether this is the very first call of the clip's function: the stage is set in it.
var first := true
var marks: Marks
## Where the player stood at the first call (world units).
var home := Vector3.ZERO
## Whatever the clip's function keeps from one frame to the next.
var memo := {}
## Seconds a frame takes (`--fixed-fps`).
var step := 1.0 / 24.0
## The frame the interface's sparks began at, and the stamp they had then (UiLight.spark_ms).
var _spark_from := -1000000
var _spark_ms := 0
## The wipe of this frame ({} for none): the interface's other look and how far the line has gone.
var _wipe := {}
## The fog this clip holds (`fog`): how thick and how deep, how far its ring has closed in; below 0 for the weather's.
var _fog := Vector2(-1.0, 0.0)
var _ring := 0.0
## Whether the clip makes the day pass (`day`).
var _passing := false


func _init(t: SceneTree, s: Dictionary) -> void:
	tool = t
	main = t.main
	shot = s
	step = maxf(t.root.get_process_delta_time(), 0.001)
	home = main.player.position
	_spark_ms = UiLight.spark_ms
	# The light, the grade and the fog worked out each frame, not ten times a second, the sun and the glint on the
	# interface without their steps: a day in seconds goes smoothly.
	main.sky.every_frame = true
	main.sky.sun_steps = 0
	UiLight.smooth = true
	# What the figure does brings no part of a collectible card: no message about one on the screen.
	Cards.WAYS = {}
	RenderingServer.frame_pre_draw.connect(_before_draw)


## The frames before the kept ones, the first setting the stage.
func start() -> void:
	var over := CanvasLayer.new()
	over.layer = 120
	marks = Marks.new()
	over.add_child(marks)
	tool.root.add_child(over)
	for i in range(-int(shot.get("film_lead", 24)), 0):
		play(i)
		tool._tell_clock(shot)
		await tool.process_frame


## The clip's function called for frame `i`.
func play(i: int) -> void:
	frame = i
	_wipe = {}
	marks.clear()
	# The camera left alone would begin to drift round, and the interface to fade (`leave_alone` makes it).
	main.view.wake()
	shot.film.call(self, i)
	first = false
	# The sparks along the frames (UiLight) run on the machine's clock: held to the clip's.
	if UiLight.spark_ms != _spark_ms:
		_spark_from = i
	UiLight.spark_ms = Time.get_ticks_msec() - int((i - _spark_from) * step * 1000.0)
	_spark_ms = UiLight.spark_ms
	marks.queue_redraw()


## The frame as it is kept: once, or in the interface's two looks with the line between them (`wipe`).
func picture() -> Image:
	var img := tool.root.get_texture().get_image()
	if _wipe.is_empty():
		return img
	Engine.time_scale = 0.0
	(_wipe.to as Callable).call()
	await tool.process_frame
	var other := tool.root.get_texture().get_image()
	(_wipe.from as Callable).call()
	Engine.time_scale = 1.0
	for y in range(0, img.get_height(), PX):
		var x := clampi(marks.line_x(y), 0, img.get_width())
		if x > 0:
			img.blit_rect(other, Rect2i(0, y, x, PX), Vector2i(0, y))
	return img


func end() -> void:
	RenderingServer.frame_pre_draw.disconnect(_before_draw)
	main.sky.every_frame = false
	main.sky.sun_steps = main.sky.SUN_STEPS
	RenderingServer.global_shader_parameter_set(&"sun_view", main.sky._light_view)
	UiLight.smooth = false
	Cards.refresh()
	marks.get_parent().queue_free()
	main.hud.stick._finger = main.hud.stick.NONE
	main.hud.stick.value = Vector2.ZERO


# --- What the clip's function calls ------------------------------------------------


## The interface laid out as on a phone whose shorter side is 1200 pixels, a whole ×3, whatever the picture's size.
func phone() -> void:
	var screen := Vector2(tool.root.size)
	main.hud.fit(Rect2(Vector2.ZERO, screen), true, screen * (1200.0 / minf(screen.x, screen.y)))


## The messages on the screen taken off, so the clip begins with none.
func no_toasts() -> void:
	for t in main.hud.toasts.shown():
		main.hud.toasts.drop(t)


## The stick pushed `way` (x to the right, y down the screen; length 1 is a run), held by a finger while it is not zero.
func stick(way: Vector2) -> void:
	var s = main.hud.stick
	s.value = way.limit_length(1.0)
	s._finger = 9 if way != Vector2.ZERO else s.NONE
	s.queue_redraw()


## 0 before frame `a`, 1 from frame `b`, eased between.
func ease_in_out(a: float, b: float) -> float:
	return smoothstep(a, b, float(frame))


## A value going through `points` ([[frame, value], ...]) at frame `i`, smooth at each.
static func along(points: Array, i: float) -> float:
	if i <= points[0][0]:
		return points[0][1]
	for k in points.size() - 1:
		var a: Array = points[k]
		var b: Array = points[k + 1]
		if i < b[0]:
			return cubic_interpolate_in_time(a[1], b[1], points[maxi(k - 1, 0)][1], points[mini(k + 2, points.size() - 1)][1],
				inverse_lerp(a[0], b[0], i), b[0] - a[0], points[maxi(k - 1, 0)][0] - a[0], points[mini(k + 2, points.size() - 1)][0] - a[0])
	return points[-1][1]


## The middle of control `c` on the screen.
static func middle(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


## A finger taps screen point `at` at frame `when`; its mark is shown from a little before.
func tap(when: int, at: Vector2) -> void:
	if frame < when - MARK_IN or frame > when + MARK_OUT:
		return
	marks.touch(at, frame - when)
	if frame == when:
		_finger(true, at)
		_finger(false, at)


## A finger rests on screen point `at` from frame `from` to frame `to` (a button held).
func hold(from: int, to: int, at: Vector2) -> void:
	if frame < from - MARK_IN or frame > to + MARK_OUT:
		return
	marks.touch(at, mini(frame - from, 0) if frame < to else frame - to + 1)
	if frame == from or frame == to:
		_finger(frame == from, at)


func _finger(down: bool, at: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = at
	ev.pressed = down
	Input.parse_input_event(ev)


## A key of the keyboard pressed or let go.
func key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


## A click of the mouse at screen point `at` at frame `when`, its mark round the pointer's tip.
func click(when: int, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	if frame > when and frame <= when + MARK_OUT:
		marks.touch(at, frame - when + 1)
	if frame != when:
		return
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)


## The screen point of the spot `cells` (x east, y up, z south) off where the player stood at the first call.
func spot(cells: Vector3) -> Vector2:
	return main.view.screen_of(home + cells * CELL)


## The trunk, a cell and a half up, of the tree nearest `x`, `z` cells off where the player stood at the first call
## (world units); a stump and a shrub's low stem are none.
func trunk(x: float, z: float) -> Vector3:
	var aim := Vector2(home.x, home.z) / CELL + Vector2(x, z)
	var best := Vector2i.ZERO
	var best_d := INF
	for col: Vector2i in main.world.trees:
		var d := (Vector2(col) + Vector2(0.5, 0.5)).distance_squared_to(aim)
		var stem: int = main.world.log_col(col.x, col.y)
		if d < best_d and stem != 0 and WorldData.top_level(stem) - WorldData.level_of(stem & -stem) >= 2:
			best_d = d
			best = col
	var logs: int = main.world.log_col(best.x, best.y)
	return Vector3(best.x + 0.5, WorldData.level_of(logs & -logs) + 1.5, best.y + 0.5) * CELL


## The PC's pointer at screen point `at` (the arrow drawn: the game leaves it to the system).
func point(at: Vector2) -> void:
	main.controls.mouse_pos = at
	marks.pointer = at


## The time of the day, 0..1, on this frame: a day passing within the clip, the clock under the hotbar running with it.
func day(t: float) -> void:
	main.session.clock.time_of_day = fposmod(t, 1.0)
	# The client's copy too: the server tells it the time four times a second, and the light would go in steps.
	main.clock.time_of_day = main.session.clock.time_of_day
	main.hud._clock_left = 0.0
	_passing = true


## The fog `thick` (0..1) and `deep` (world units) on this frame, whatever the weather is on its way to.
func fog(thick: float, deep: float) -> void:
	_fog = Vector2(thick, deep)


## What the game's step has just set, put as the clip has it before the frame is drawn.
func _before_draw() -> void:
	if _fog.x >= 0.0:
		_hold_fog()
	if _passing:
		_hold_faces()


## The faces of the land, the trees and the figures take the sun by bands (toon_light in common.gdshaderinc): as it
## climbs past a band's edge all flat ground brightens at once, and where the moon gives way to the sun the lit side of
## every crown jumps over. In a day of seconds that flickers: the way to the light the faces go by (sun_view) stays
## within one band, its side coming in as the light does, and the light itself is as much dimmer while it is low.
func _hold_faces() -> void:
	var sky = main.sky
	var to: Vector3 = sky._light_view
	var aside := clampf(to.x, -0.67, 0.67) * smoothstep(0.0, 0.35, absf(sky.sun_height))
	RenderingServer.global_shader_parameter_set(&"sun_view", Vector3(aside, -0.25, 0.7))
	sky.sun.light_energy *= lerpf(0.7, 1.0, smoothstep(0.4, 0.7, to.z))


## The game's step has eased the fog towards its weather's: set as the clip has it, the ring at the screen's edges
## closing at its own pace (Sky._update_fog), else both twitch.
func _hold_fog() -> void:
	var sky = main.sky
	var clock = main.session.clock
	clock.fog = _fog.x
	clock.fog_depth = _fog.y
	if Engine.time_scale > 0.0:
		_ring = move_toward(_ring, smoothstep(sky.FOG_RING_FROM, sky.FOG_RING_FULL, _fog.x), step * sky.FOG_RING_EASE)
	sky.fog_ring = _ring
	sky.update(0.0)


## The game left alone: `stage` 1 the interface fades, 2 the screen with the clock comes (HudFade; the setting
## `fade_hud`), the view standing still (left alone for real, it would begin to drift round); 0 not.
func leave_alone(stage: int) -> void:
	var held := {}
	if stage >= 1:
		held.film = true
	if stage >= 2:
		held.aod = true
	main.hud.fader.held = held


## The time the screen with the clock shows, whatever the device's is.
func device_time(hour: int, minute: int) -> void:
	IdleScreen.film_time = {"hour": hour, "minute": minute}


## Between frames `a` and `b` a line of light runs across the screen from the top left, the interface behind it
## as `to` makes it, before it as `from` does; from `b` on it is `to`'s.
func wipe(a: int, b: int, from: Callable, to: Callable) -> void:
	if frame == b:
		to.call()
	if frame < a or frame >= b:
		return
	marks.line = smoothstep(0.0, 1.0, float(frame - a + 1) / float(b - a + 1))
	_wipe = {"from": from, "to": to}


## The marks over the picture: a finger's touch, the pointer, the wipe's line; in pixels of the interface (PX).
class Marks extends Control:
	## The mark's own pixels: the circle's radius as it lands, and as it goes.
	const LAND := 9
	const GONE := 15
	## How much the wipe's line leans: pixels across for one down.
	const LEAN := 0.5
	const ARROW := ["X          ", "XX         ", "X.X        ", "X..X       ", "X...X      ", "X....X     ",
		"X.....X    ", "X......X   ", "X.......X  ", "X........X ", "X.....XXXXX", "X..X..X    ", "X.X X..X   ",
		"XX  X..X   ", "X    X..X  ", "     X..X  ", "      XX   "]

	var pointer := Vector2.INF
	## How far the wipe's line has gone, 0..1, or below 0 for none.
	var line := -1.0
	## The touches of this frame: [where, frames since the tap].
	var _touches: Array = []


	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func clear() -> void:
		pointer = Vector2.INF
		line = -1.0
		_touches.clear()


	func touch(at: Vector2, since: int) -> void:
		_touches.append([at, since])


	## Where the wipe's line is on the screen's row `y`, in whole marks' pixels.
	func line_x(y: int) -> int:
		var all := size.x + size.y * LEAN + 60.0
		return roundi((line * all - 30.0 - y * LEAN) / PX) * PX


	func _draw() -> void:
		if line >= 0.0:
			for y in range(0, int(size.y), PX):
				var x := line_x(y)
				draw_rect(Rect2(x - 4 * PX, y, 3 * PX, PX), Color(1.0, 1.0, 1.0, 0.25))
				draw_rect(Rect2(x - PX, y, 2 * PX, PX), Color(1.0, 1.0, 1.0, 0.9))
		for t: Array in _touches:
			_draw_touch(t[0], t[1])
		if pointer.is_finite():
			var at := (pointer / PX).round() * PX
			for y in ARROW.size():
				for x in ARROW[y].length():
					var c: String = ARROW[y][x]
					if c != " ":
						draw_rect(Rect2(at + Vector2(x, y) * PX, Vector2(PX, PX)), Color("#16130f") if c == "X" else Color.WHITE)


	## A finger's mark `since` frames after its tap (below 0 before it): a pale disc closing on the place, then a
	## ring widening from it.
	func _draw_touch(at: Vector2, since: int) -> void:
		if since <= 1:
			var k := clampf(float(since + MARK_IN + 1) / (MARK_IN + 1), 0.0, 1.0)
			_ring(at, roundi(lerpf(LAND + 5, LAND, k)), Color(1.0, 1.0, 1.0, 0.45 * k), Color(1.0, 1.0, 1.0, 0.95 * k))
			return
		var k := float(since - 1) / MARK_OUT
		_ring(at, roundi(lerpf(LAND, GONE, 1.0 - (1.0 - k) * (1.0 - k))), Color.TRANSPARENT, Color(1.0, 1.0, 1.0, 0.95 * (1.0 - k)))


	## A pixel circle of radius `r` round `at`: its line in `edge`, dark outside it, its inside in `fill`.
	func _ring(at: Vector2, r: int, fill: Color, edge: Color) -> void:
		var c := (at / PX).floor()
		var dark := Color(0.09, 0.07, 0.06, edge.a * 0.6)
		for y in range(-r - 1, r + 2):
			for x in range(-r - 1, r + 2):
				var d := Vector2(x, y).length()
				var ink := Color.TRANSPARENT
				if d < r - 1.0:
					ink = fill
				elif d < r + 0.5:
					ink = edge
				elif d < r + 1.5:
					ink = dark
				if ink.a > 0.0:
					draw_rect(Rect2((c + Vector2(x, y)) * PX, Vector2(PX, PX)), ink)
