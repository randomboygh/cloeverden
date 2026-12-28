extends RefCounted
## The graphics quality chosen by the game itself («Качество → Авто»): while the world is
## played it counts the frames on the clock and moves the graphics settings a step along
## STEPS, down when the game runs below DOWN_FPS for a while, up (a try) when it has
## stayed near the screen's rate for a minute. A try that brings the frames down again is
## taken back, and the step stays the highest the device is let have («auto_ceiling»,
## until «Авто» is picked again). Any graphics setting changed by hand turns it off
## (Settings.set_value). Frames longer than GAP_MS (a freeze, a hidden tab), the loading,
## the shader warm-up, the menu and the death screen are not counted, nor a game the
## tests and the tools run (Main not the current scene: they keep the settings they set).
## `game` is the Main node; Main calls update() every frame of the game.

const Journal := preload("res://src/shared/log/journal.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const FramePace := preload("res://src/client/view/shaders/frame_pace.gd")

## The steps from the best picture to the lightest to draw, each what it changes from
## the one before; the first is the «высокое» preset (Settings.QUALITIES[2]) and the
## whole list passes through «среднее» (3) and ends at «низкое» (8). First go the things
## least missed: the real shadows (the lights' and the plants', «Качество теней» down to
## «низкое»), the sun's rays and the figures mirrored in the water, the air trembling
## over fires, the fog on the ground; then a larger
## pixel (a smaller image); the shadows («выкл») and the effects last. The pixel never gets
## smaller than the normal one by itself, nor the shadows higher than «высокое».
const STEPS := [
	{},
	{"shadow_quality": Settings.SHADOWS_LOW},
	{"sun_rays": false, "water_fx": 1},
	{"heat_fx": false},
	{"fog": false},
	{"pixel_scale": 3},
	{"pixel_scale": 4},
	{"shadow_quality": Settings.SHADOWS_OFF},
	{"effects": false, "water_fx": 0, "nature_fx": false, "body_fx": false, "drops_fx": false},
]
## The game's frames are counted in windows this long (ms of the clock).
const WINDOW_MS := 5000
## A frame longer than this is a freeze or a hidden tab: left out of the count.
const GAP_MS := 250
## Below this many frames a second (or 80 % of the FPS limit, if lower) the game is too
## slow; DOWN_WINDOWS such windows in a row bring the graphics a step down.
const DOWN_FPS := 28.0
const DOWN_WINDOWS := 2
## Far too slow: a window cut short after SEVERE_MS at under this share of the down rate
## brings the step down at once. A phone at 13 FPS by a fire with real shadows (Mali-G76,
## 2026-12-10) waited the two whole windows, ten seconds of it, before the first step.
const SEVERE := 0.6
const SEVERE_MS := 2500
## At this many (or 90 % of the screen's rate or the FPS limit, if lower) for UP_WINDOWS
## windows in a row the next step up is tried.
const UP_FPS := 50.0
const UP_WINDOWS := 12
## For this many windows after a try up, one slow window takes it back.
const TRY_WINDOWS := 4

var game
## Whether the last change of step was down: told on the screen (Hud.toast) and in the
## statistics.
var last_change := ""
var _start := 0
var _last := 0
var _frames := 0
var _slow := 0
var _fast := 0
## Windows left in which a try up is still watched (0 none).
var _trying := 0
## The frames a second of the last window counted (0 none yet).
var fps := 0.0
## «Предел FPS → ровно»: the frames held to a divisor of the screen's rate, given the same windows.
var pace := FramePace.new()
## The last frame's clock in microseconds, for the pace's spacing of frames (0 none).
var _last_us := 0


func _init(main) -> void:
	game = main


## The graphics settings of step `i`: the «высокое» preset with every change up to `i`.
static func step_values(i: int, high: Dictionary) -> Dictionary:
	var v := high.duplicate()
	for k in range(1, i + 1):
		v.merge(STEPS[k], true)
	return v


## The step the settings are on (an index into STEPS), or -1 when they are a mix of
## their own.
static func step_of(values: Dictionary, high: Dictionary) -> int:
	for i in STEPS.size():
		var v := step_values(i, high)
		if v.keys().all(func(k: String) -> bool: return values[k] == v[k]):
			return i
	return -1


func _settings():
	return game.settings


func _high() -> Dictionary:
	return Settings.QUALITIES[2]


## The step the game is on now (-1 a mix of the player's own).
func step() -> int:
	return step_of(_settings().values, _high())


## The rate the frames are held to: the player's own FPS limit, else the screen's (60 where unknown). Not the cap of
## «ровно» (FramePace): held there, the frames reach the cap and nothing more, so the graphics would climb a step
## each minute against the device's real pace; against the screen's rate they climb only where it is kept.
func _cap() -> float:
	var limit: int = Settings.FPS_LIMITS[_settings().values.fps_limit]
	if limit > 0:
		return float(limit)
	return pace.screen_rate()


func down_fps() -> float:
	return minf(DOWN_FPS, _cap() * 0.8)


func up_fps() -> float:
	return minf(UP_FPS, _cap() * 0.9)


## Whether the frames now are the game's own: the world drawn and played.
func _counting() -> bool:
	if not (_settings().values.auto_quality or pace.on) or not game.ready_to_play or game.warmup != null:
		return false
	if game.menu != null and game.menu.is_open:
		return false
	if game.get_tree().current_scene != game:
		return false
	# Behind a card on the whole screen the world is not drawn: such frames say nothing of what it costs.
	if game.hud != null and game.hud.card_covers():
		return false
	return game.character == null or not game.character.is_dead()


## Called every frame of the game.
func update() -> void:
	var now := Time.get_ticks_msec()
	if not _counting():
		_restart()
		return
	if _last == 0:
		_last = now
		_start = now
		_last_us = Time.get_ticks_usec()
		return
	var ms := now - _last
	_last = now
	var us := Time.get_ticks_usec()
	pace.frame(us - _last_us)
	_last_us = us
	if ms > GAP_MS:
		# Not the game's pace: the window goes on as if the frame was not there.
		_start += ms
		return
	_frames += 1
	var span := now - _start
	if span >= WINDOW_MS or (span >= SEVERE_MS and _frames * 1000.0 / span < down_fps() * SEVERE):
		window(_frames * 1000.0 / span)
		_frames = 0
		_start = now
		if game.hud != null:
			game.perf.auto_quality = "\n".join([summary(), pace.summary()].filter(func(t: String) -> bool: return t != ""))


## Forgets the window being counted (the next frame starts a new one).
func _restart() -> void:
	_last = 0
	_frames = 0


## One window counted at `rate` frames a second: moves the step when it is time, and the pace's cap.
func window(rate: float) -> void:
	fps = rate
	pace.window(rate)
	if not _settings().values.auto_quality:
		return
	var at := step()
	if at < 0:
		return
	if rate < down_fps():
		_fast = 0
		_slow += 1
		if _trying > 0:
			# The try up was too much: back, and no higher from now on.
			_settings().values.auto_ceiling = at + 1
			_move(at + 1, rate)
		elif _slow >= DOWN_WINDOWS or rate < down_fps() * SEVERE:
			_move(at + 1, rate)
		return
	_slow = 0
	if _trying > 0:
		_trying -= 1
	if rate >= up_fps():
		_fast += 1
		if _fast >= UP_WINDOWS and at - 1 >= clampi(int(_settings().values.auto_ceiling), 0, STEPS.size() - 1):
			_move(at - 1, rate)
			_trying = TRY_WINDOWS
	else:
		_fast = 0


func _move(to: int, rate: float) -> void:
	_slow = 0
	_fast = 0
	_trying = 0
	if to < 0 or to >= STEPS.size():
		return
	var down := to > step()
	var s = _settings()
	s.values.merge(step_values(to, _high()), true)
	s.apply()
	s.save()
	last_change = "%s to step %d at %d FPS" % ["down" if down else "up", to, roundi(rate)]
	Journal.info("perf", "auto quality: " + last_change)
	_restart()
	if game.hud != null:
		game.hud.toast(Lang.line("[graphics_lowered_fps]" if down else "[graphics_raised_fps]", [roundi(rate)]))


## «Авто» picked: from the step the settings are nearest to (the «высокое» preset when
## they are a mix of their own), with no ceiling and the count from the start.
func turn_on() -> void:
	var s = _settings()
	s.values.auto_quality = true
	s.values.auto_ceiling = 0
	if step() < 0:
		s.values.merge(_high(), true)
	_slow = 0
	_fast = 0
	_trying = 0
	_restart()
	s.apply()
	s.save()


## A line for the statistics panel: the step and the last count.
func summary() -> String:
	if not _settings().values.auto_quality:
		return ""
	return "auto quality: step %d/%d, %d FPS%s" % [step(), STEPS.size() - 1, roundi(fps),
		(", last " + last_change) if last_change != "" else ""]
