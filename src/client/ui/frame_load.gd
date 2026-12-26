extends RefCounted
## How the game keeps up on this device, for the page that a tap on the statistics opens (StatsPage;
## docs/systems/ui/maps-settings-debug.md «Game statistics»): the last minutes of play second by second, an ordinary frame of
## the last seconds and what it went on, the share of the time the world's rules take where the server is in the game.
## PerfPanel tells it of every frame of the running game (`note`) and of the steps of the server's tick before it (`rules`,
## Runner.took_us). What a frame went on is added up only while somebody looks at the statistics (`parts`): the seconds alone
## cost next to nothing to keep.

## Seconds kept, one by one (the page's graph), and how many of the last ones what is told as now is taken over.
const KEPT := 300
const NOW := 10

## Whether what the frames went on is added up (the statistics are shown).
var parts := false:
	set(on):
		if on != parts:
			parts = on
			_seconds.clear()
			_start()
## Bytes sent and got till now, asked at each second's end: () → [sent, got]; none in single player, whose server is here.
var counts := Callable()
## The last seconds, rings of KEPT with `_filled` of them told: the average frame of each and its longest one, ms.
var _means := PackedFloat32Array()
var _longest := PackedFloat32Array()
var _at := 0
var _filled := 0
## The last NOW seconds, the newest last: [ms, frames, the game's code by part (us), ms of the engine, of the drawing, of what
## the renderer worked in it and of the wait outside it, the rules by step (us), bytes sent and got till then].
var _seconds: Array[Array] = []
## The second that goes on, in the same.
var _ms := 0.0
var _frames := 0
var _most := 0.0
var _work := {}
var _split := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _steps := {}


func _init() -> void:
	_means.resize(KEPT)
	_longest.resize(KEPT)


## Lets go of all it kept: what is told begins now (PerfPanel.reset, the world built).
func reset() -> void:
	_filled = 0
	_seconds.clear()
	_start()


func _start() -> void:
	_ms = 0.0
	_frames = 0
	_most = 0.0
	_work = {}
	_split.fill(0.0)
	_steps = {}


## A frame of `ms` is over: `six` its parts (PerfPanel._parts), `work` the game's code in it by part (us), `rendered` the
## renderer's own work as it was told last (PerfPanel.rendered), maybe that of a frame before.
func note(ms: float, six: PackedFloat32Array, work: Dictionary, rendered: float) -> void:
	_ms += ms
	_frames += 1
	_most = maxf(_most, ms)
	if parts:
		for what: String in work:
			_work[what] = _work.get(what, 0) + work[what]
		_split[0] += six[1] + six[3] + six[5]
		_split[1] += six[2]
		_split[2] += rendered
		_split[3] += six[4]
	if _ms >= 1000.0:
		_end_second()


## The server's tick in the frame that goes on took `took` (us by step, Runner.took_us).
func rules(took: Dictionary) -> void:
	if parts:
		for step: String in took:
			_steps[step] = _steps.get(step, 0) + took[step]


func _end_second() -> void:
	_means[_at] = _ms / _frames
	_longest[_at] = _most
	_at = (_at + 1) % KEPT
	_filled = mini(KEPT, _filled + 1)
	if parts:
		_seconds.append([_ms, _frames, _work, _split.duplicate(), _steps] + (counts.call() if counts.is_valid() else [0, 0]))
		if _seconds.size() > NOW:
			_seconds.pop_front()
	_start()


## What the page shows: "ms" and "fps" of an ordinary frame of the last NOW seconds and "busy", the share of it the game, the
## engine and the renderer worked; "work" (part → ms a frame), "engine", "drawing" (the renderer's work in it) and "wait" (what
## the drawing waited too) in ms a frame; "rules" (step → share of the time); "sent" and "got" (bytes a second) with "sent_all"
## and "got_all"; "graph" and "peaks" (ms, the average and the longest frame of each second kept, the newest last), "average"
## (frames a second over them) and "most" (ms). With no second over yet "fps" is 0.
func told() -> Dictionary:
	var out := {"ms": 0.0, "fps": 0.0, "busy": 0.0, "work": {}, "engine": 0.0, "drawing": 0.0, "wait": 0.0, "rules": {},
		"sent": 0.0, "got": 0.0, "sent_all": 0, "got_all": 0, "average": 0.0, "most": 0.0}
	var graph := PackedFloat32Array()
	var peaks := PackedFloat32Array()
	var frames := 0.0
	for i in _filled:
		var k := posmod(_at - _filled + i, KEPT)
		graph.append(_means[k])
		peaks.append(_longest[k])
		frames += 1000.0 / _means[k]
		out.most = maxf(out.most, _longest[k])
	out.merge({"graph": graph, "peaks": peaks})
	if _filled > 0:
		out.average = frames / _filled
	if _seconds.is_empty():
		return out
	var ms := 0.0
	var n := 0
	var rendered := 0.0
	for s: Array in _seconds:
		ms += s[0]
		n += s[1]
		for what: String in s[2]:
			out.work[what] = out.work.get(what, 0.0) + s[2][what]
		out.engine += s[3][0]
		out.drawing += s[3][1]
		rendered += s[3][2]
		out.wait += s[3][3]
		for step: String in s[4]:
			out.rules[step] = out.rules.get(step, 0.0) + s[4][step]
	for what: String in out.work:
		out.work[what] /= 1000.0 * n
	for step: String in out.rules:
		out.rules[step] /= 1000.0 * ms
	out.wait += maxf(out.drawing - rendered, 0.0)
	out.drawing = minf(out.drawing, rendered)
	for key: String in ["engine", "drawing", "wait"]:
		out[key] /= n
	out.ms = ms / n
	out.fps = 1000.0 / out.ms
	out.busy = clampf(1.0 - out.wait / out.ms, 0.0, 1.0)
	out.sent_all = _seconds.back()[5]
	out.got_all = _seconds.back()[6]
	if _seconds.size() > 1:
		var over: float = (ms - _seconds[0][0]) / 1000.0
		out.sent = (out.sent_all - _seconds[0][5]) / over
		out.got = (out.got_all - _seconds[0][6]) / over
	return out
