extends RefCounted
## «Предел FPS → ровно» (Settings.STEADY_FPS; optimization row 23, PLATFORM-7B and 2C): a device that cannot keep
## the screen's rate shows its frames for one, two or three refreshes in turn, a judder; held to a divisor of the
## screen's rate (60 Hz: 30, 20; 120 Hz: 60, 40, 30) every frame stays on the screen as long, and the device rests
## between them (cooler, the throttling later). AutoQuality counts the windows of the game's frames and gives each
## to window(): under FULL of the screen's rate the frames are held to the highest divisor the window reached; while
## held, a window under HOLD of it goes a divisor lower; after TRY_AFTER windows held, the next divisor up is tried
## for one window and kept if reached, else the wait before the next try doubles (up to TRY_MOST). The cap is
## Engine.max_fps: on Android it sets the swap interval (Swappy), in the browser it skips the screen's callbacks,
## on a computer it waits before the frame. The screen's rate is the system's, or in the browser (which tells
## none) the highest usual rate the frames' own spacing came near: a divisor of a lower rate is one of the real
## rate too.

const Journal := preload("res://src/shared/log/journal.gd")

## The screens' usual rates, which the spacing of frames is snapped to where the system tells none (the browser).
const USUAL_RATES := [30.0, 48.0, 50.0, 60.0, 72.0, 75.0, 90.0, 100.0, 120.0, 144.0, 165.0, 240.0]
## How near a frame's spacing must come to a usual rate to count for it.
const NEAR := 0.05
## A window's share of a rate's frames that must come that near for the rate to be the screen's.
const SEEN := 0.05
## Under this share of the screen's rate (48 on 60 Hz, 96 on 120 Hz) the frames are held to a divisor.
const FULL := 0.8
## A cap is kept while the windows reach this share of it.
const HOLD := 0.9
## The lowest divisor the frames are held to.
const LOWEST := 15.0
## Windows held (5 s each, AutoQuality.WINDOW_MS) before the next divisor up is tried, and the most the wait grows to
## after tries that failed.
const TRY_AFTER := 6
const TRY_MOST := 48

## On while the setting is «ровно» (Settings.apply sets it).
var on := false
## The frames a second asked of Engine.max_fps (0 none).
var cap := 0
## The last change, for the statistics panel.
var last_change := ""
## The screen's rate found from the frames' spacing (0 none yet).
var seen_rate := 0.0
## Frames of the window coming near each usual rate, and all frames of the window.
var _near := {}
var _frames := 0
var _held := 0
var _wait := TRY_AFTER
## The cap to go back to when the try up fails (-1 no try).
var _back := -1


## Turns it on or off; off, nothing is held.
func set_on(value: bool) -> void:
	if value == on:
		return
	on = value
	_held = 0
	_wait = TRY_AFTER
	_back = -1
	if not on:
		cap = 0


## The screen's rate: the system's, else the one seen in the frames' spacing, else 60.
func screen_rate() -> float:
	var told := DisplayServer.screen_get_refresh_rate()
	if told > 0.0:
		return told
	return seen_rate if seen_rate > 0.0 else 60.0


## The rates the frames may be held to, highest first: the screen's (no cap) and its divisors down to LOWEST.
static func divisors(rate: float) -> Array:
	var out := []
	for n in range(1, 17):
		var d := rate / n
		if d < LOWEST:
			break
		out.append(roundi(d))
	return out


## One frame `us` microseconds after the one before (AutoQuality.update): its spacing counts for the rate it nears.
func frame(us: int) -> void:
	if not on or us <= 0:
		return
	_frames += 1
	var hz := 1000000.0 / us
	for usual: float in USUAL_RATES:
		if absf(hz - usual) <= usual * NEAR:
			_near[usual] = _near.get(usual, 0) + 1
			return


## One window of the game's frames counted at `fps` a second: moves the cap when it is time.
func window(fps: float) -> void:
	if not on:
		return
	_learn_rate()
	var steps := divisors(screen_rate())
	if steps.is_empty():
		return
	var at := _index(steps)
	if _back >= 0:
		var back := _back
		_back = -1
		if fps >= _target(steps, at) * HOLD:
			_held = 0
			_wait = TRY_AFTER
			_note("kept %s at %d FPS" % [_name(cap), roundi(fps)])
		else:
			_wait = mini(_wait * 2, TRY_MOST)
			_cap_to(back, "back to %s at %d FPS" % [_name(back), roundi(fps)])
		return
	if at == 0:
		if fps >= steps[0] * FULL:
			return
		var to := steps.size() - 1
		for i in range(1, steps.size()):
			if fps >= steps[i] * 0.98:
				to = i
				break
		_wait = TRY_AFTER
		_cap_to(steps[to], "held to %d at %d FPS" % [steps[to], roundi(fps)])
		return
	if fps < steps[at] * HOLD:
		if at + 1 < steps.size():
			_cap_to(steps[at + 1], "down to %d at %d FPS" % [steps[at + 1], roundi(fps)])
		return
	_held += 1
	if _held >= _wait:
		_back = cap
		var up: int = 0 if at - 1 == 0 else steps[at - 1]
		_cap_to(up, "trying %s" % _name(up))


## The screen's rate taken from the window's frames: the highest usual rate enough of them came near, kept if higher
## than the one before.
func _learn_rate() -> void:
	for usual: float in _near:
		if usual > seen_rate and _near[usual] >= maxf(3.0, _frames * SEEN):
			seen_rate = usual
	_near = {}
	_frames = 0


## Where the cap stands among `steps` (0 none); a cap no longer among them (the rate found anew) counts as none.
func _index(steps: Array) -> int:
	if cap == 0:
		return 0
	var i := steps.find(cap)
	if i <= 0:
		cap = 0
		Engine.max_fps = 0
		return 0
	return i


## The frames a second the window should reach at step `at`: the cap, or the screen's rate's FULL share uncapped.
static func _target(steps: Array, at: int) -> float:
	return steps[at] if at > 0 else steps[0] * FULL / HOLD


func _cap_to(to: int, why: String) -> void:
	cap = to
	_held = 0
	Engine.max_fps = cap
	_note(why)


func _note(why: String) -> void:
	last_change = why
	Journal.info("perf", "steady frames: " + why)


static func _name(c: int) -> String:
	return "no cap" if c == 0 else str(c)


## A line for the statistics panel, "" off.
func summary() -> String:
	if not on:
		return ""
	return "steady frames: %s of %.0f Hz%s" % [_name(cap), screen_rate(), (", last " + last_change) if last_change != "" else ""]
