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
##   case, and each turn is set against the two right beside it, its frames' time and what they asked of the processor by
##   its own yardstick (`change`). A turn the device was slow in as a whole is left out (_slowed): in the second run on that
##   phone the small lights came out at 6.9 ±6.0 ms, as if one turn of the nine had been, the parts beside them within ±1.6.

## The yardstick's name among the parts of a frame's code (PerfPanel.note).
const YARDSTICK := "yardstick"
## One frame of so many has it, by turns each. A browser's clock goes in steps of 0.1 ms, so it is long enough to be more
## than a few of them (some 0.4 ms of a good phone, 0.2 of a PC) and its average over a case is taken.
const EVERY := 2
const ROUNDS := 400
const KEYS := ["game", "engine", "draw", "rest"]
## A yardstick so many times longer than the middle one was broken into (the system, a garbage collection), and fewer than
## so many tell nothing.
const BROKEN := 4.0
const LEAST := 8
## The turns' frames told: a turn of fewer says nothing.
const TURN_LEAST := 4
## A turn is slowed that is off the middle one of its side by more than so many times what they are off it, and by more than
## such a share of it; among fewer of a side than SIDE_LEAST none can be told so.
const SLOWED := 4.5
const SLOWED_SHARE := 0.15
const SIDE_LEAST := 4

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


## How long the yardstick took on average in the frames `rows` (Benchmark._rows: its last field), us; 0 where fewer than
## `fewest` had it.
static func yard(rows: Array, fewest := LEAST) -> float:
	var took := PackedFloat32Array()
	for row: Array in rows:
		if row.size() > 11 and row[11] > 0:
			took.append(row[11])
	if took.size() < fewest:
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


## How much longer a frame of case `r` is than one of what it is set against (`ref`), ms: by its turns (`change`) where it
## went by enough of them.
static func longer(r: Dictionary) -> float:
	if r.has("change") and r.change.frame[1] >= 0.0:
		return r.change.frame[0]
	return r.ms - r.ref.ms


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


## What the part hidden by `turns` changes in the frames `rows` of its case: {frame: the ms a frame, work: what they asked of
## the processor, in the yardstick's times}, each [how much, how far that is off] (_apart), {turns: the ms a frame of each
## turn (NAN: too few frames), slowed: those of them left out, bare: whether the first is one with the part hidden}; a frame
## over `freeze_at` ms is no part of it.
static func change(rows: Array, turns: Array, freeze_at: float) -> Dictionary:
	var ms := []
	var work := []
	for i in turns.size():
		var smooth := _settled(rows, turns, i).filter(func(row: Array) -> bool: return row[0] <= freeze_at)
		var took := yard(smooth, TURN_LEAST)
		var told := smooth.size() >= TURN_LEAST
		ms.append(_mean(smooth.map(func(row: Array) -> float: return row[0])) if told else NAN)
		work.append(_mean(smooth.map(_asked)) * 1000.0 / took if told and took > 0.0 else NAN)
	return {"frame": _apart(ms, turns), "work": _apart(work, turns), "turns": ms, "slowed": _slowed(ms),
		"bare": turns[0][1]}


## The turns among `each` (one side's and the other's in turn; NAN: a turn that says nothing) the device was slow in, or
## quick, as a whole: off the middle one of their side by more than SLOWED times the middle of what those are off it.
static func _slowed(each: Array) -> Array:
	var out := []
	for side in 2:
		var told := range(side, each.size(), 2).filter(func(i: int) -> bool: return not is_nan(each[i]))
		if told.size() < SIDE_LEAST:
			continue
		var middle := _middle(told.map(func(i: int) -> float: return each[i]))
		var off := _middle(told.map(func(i: int) -> float: return absf(each[i] - middle)))
		out.append_array(told.filter(func(i: int) -> bool:
			return absf(each[i] - middle) > maxf(off * SLOWED, middle * SLOWED_SHARE)))
	return out


## The middle one of `of`, between the two of them where they are even.
static func _middle(of: Array) -> float:
	var sorted := of.duplicate()
	sorted.sort()
	return (sorted[(sorted.size() - 1) / 2] + sorted[sorted.size() / 2]) * 0.5


## What the turns with the part hidden have less or more of than those with it shown, by `each` of theirs (NAN: a turn that
## says nothing), and how far that is off (twice its standard error): every turn between two of the other side is set
## against those two, so a device slowing down as the case goes on is in both; one it was slow in as a whole (_slowed) is
## no part of it. [0, -1] where too few say.
static func _apart(each: Array, turns: Array) -> Array:
	var slowed := _slowed(each)
	var gaps := []
	for i in range(1, turns.size() - 1, 2):
		if slowed.has(i - 1) or slowed.has(i) or slowed.has(i + 1):
			continue
		var gap: float = (each[i] - (each[i - 1] + each[i + 1]) * 0.5) * (1.0 if turns[i][1] else -1.0)
		if not is_nan(gap):
			gaps.append(gap)
	if gaps.size() < 2:
		return [0.0, -1.0]
	var mean := _mean(gaps)
	var square := 0.0
	for gap: float in gaps:
		square += (gap - mean) * (gap - mean)
	return [mean, 2.0 * sqrt(square / (gaps.size() - 1) / gaps.size())]


static func _mean(of: Array) -> float:
	var sum := 0.0
	for x: float in of:
		sum += x
	return sum / of.size()


## What a frame asked of the processor, ms (asked()).
static func _asked(row: Array) -> float:
	return row[1][0] + row[1][1] + (row[8] if row[8] > 0.0 else row[1][2])
