extends RefCounted
## What keeps the benchmark's numbers from the device's moods. A phone changes the speed of its processor as the game runs,
## within seconds: to keep cool, to save its battery, for want of work. In the first run of the quick check on one (a phone's
## browser, 2026-12-26) the same code of the game took from 6.1 to 10.3 ms a frame in one night at the camp, and that night
## came out 1.6 ms a frame dearer without its small lights than with them. Against it:
## - the yardstick (`work`): a fixed piece of the game's kind of code timed beside the frames, in one of every EVERY
##   (Benchmark._take_yardstick). A case whose yardstick took longer had a slower processor; its line says how fast that went
##   and the processor's part of its frames is told as at the best speed of the run (`even`), so it can be set beside another
##   case's, and another version's;
## - the turns (the quick check, Benchmark._by_turns): a part of the picture is hidden and shown again several times in one
##   case, and the frames without it are set against those with it right beside them (`sides`), with how far their
##   differences lie apart (`spread`).

## The yardstick's name among the parts of a frame's code (PerfPanel.note).
const YARDSTICK := "yardstick"
## One frame of so many has it. A browser's clock goes in steps of 0.1 ms, so it is long enough to be more than a few of
## them (some 0.4 ms of a good phone, 0.15 of a PC) and its average over a case is taken.
const EVERY := 2
const ROUNDS := 800
const KEYS := ["game", "engine", "draw", "rest"]
## A yardstick so many times longer than the middle one was broken into (the system, a garbage collection), and fewer than
## so many tell nothing.
const BROKEN := 4.0
const LEAST := 8
## The turns' frames told: a turn of fewer says nothing.
const TURN_LEAST := 4

static var _kept := {"game": 1.0, "engine": 2.0, "draw": 3.0, "rest": 4.0}


## The yardstick: what the game's code does all the time, always the same and as much of it.
static func work() -> void:
	var at := Vector3.ZERO
	for i in ROUNDS:
		var key: String = KEYS[i & 3]
		_kept[key] = _step(_kept[key], i)
		at = at * 0.5 + Vector3(_kept[key], i & 7, 1.0)


static func _step(was: float, i: int) -> float:
	return was * 0.75 + float(i & 15)


## How long the yardstick took on average in the frames `rows` (Benchmark._rows: its last field), us; 0 where too few had it.
static func yard(rows: Array) -> float:
	var took := PackedFloat32Array()
	for row: Array in rows:
		if row.size() > 11 and row[11] > 0:
			took.append(row[11])
	if took.size() < LEAST:
		return 0.0
	took.sort()
	var most := took[took.size() / 2] * BROKEN
	var sum := 0.0
	var n := 0
	for us in took:
		if us <= most:
			sum += us
			n += 1
	return sum / n


## The least time the yardstick took in a case of `results`, us: the processor's best speed of the run; 0 where none has it.
static func best(results: Array) -> float:
	var out := 0.0
	for r: Dictionary in results:
		if r.get("yard", 0.0) > 0.0 and (out <= 0.0 or r.yard < out):
			out = r.yard
	return out


## What case `r` asked of the processor, ms a frame: the game's code, the engine's work, the renderer's on the CPU (all of
## the drawing where that is not timed).
static func asked(r: Dictionary) -> float:
	return r.parts[0] + r.parts[1] + (r.draw_cpu if r.get("draw_cpu", 0.0) > 0.0 else r.parts[2])


## The same had the processor gone at the run's best speed all along (`least`: best()); as timed where no yardstick says.
static func even(r: Dictionary, least: float) -> float:
	var took: float = r.get("yard", 0.0)
	return asked(r) * (least / took if took > 0.0 and least > 0.0 else 1.0)


## The frames `rows` of a case timed by `turns`, [the row a turn begins with, whether the part is hidden, the row its picture
## had settled at (-1: it never had)] each: [the frames with the part hidden, those with it shown], the settled ones.
static func sides(rows: Array, turns: Array) -> Array:
	var out := [[], []]
	for i in turns.size():
		out[0 if turns[i][1] else 1].append_array(_settled(rows, turns, i))
	return out


## The settled frames of turn `i` of `turns`, none of a turn cut short.
static func _settled(rows: Array, turns: Array, i: int) -> Array:
	var from: int = turns[i][2]
	var till: int = turns[i + 1][0] if i + 1 < turns.size() else rows.size()
	return rows.slice(from, till) if from >= 0 and till - from >= TURN_LEAST else []


## How far the difference a hidden part makes is off, ms (twice its standard error): each turn between two of the other
## side is set against those two, right before and after it, so a device slowing down as the case goes on is in both. A
## frame over `freeze_at` ms is no part of it. -1 where the turns are too few to say.
static func spread(rows: Array, turns: Array, freeze_at: float) -> float:
	var means := []
	for i in turns.size():
		var sum := 0.0
		var n := 0
		for row: Array in _settled(rows, turns, i):
			if row[0] <= freeze_at:
				sum += row[0]
				n += 1
		means.append(sum / n if n >= TURN_LEAST else -1.0)
	var apart := PackedFloat32Array()
	for i in range(1, turns.size() - 1, 2):
		if means[i - 1] >= 0.0 and means[i] >= 0.0 and means[i + 1] >= 0.0:
			apart.append((means[i] - (means[i - 1] + means[i + 1]) * 0.5) * (1.0 if turns[i][1] else -1.0))
	if apart.size() < 2:
		return -1.0
	var mean := 0.0
	for d in apart:
		mean += d / apart.size()
	var square := 0.0
	for d in apart:
		square += (d - mean) * (d - mean)
	return 2.0 * sqrt(square / (apart.size() - 1) / apart.size())
