extends RefCounted
## The currents of the rivers (decision 178, answer 5А): the water of a river column
## runs along the river (across the slope of its distance from the river's middle,
## `side` of the layout) one way from its source to its mouth, the same all along it,
## downhill from the mountains to the sea (_way). A lake and the sea stand still; so does
## a world without a layout of rivers (the test world: its rivers are none). The bodies
## in a river are carried by it (Body.flow), so are the things lying in its water
## (ActionsBoat.step_drift). Asked column by column, each laid out once (LandLayout.lay_out
## of the three columns across it each way) and kept.
##
## The way it runs belongs to the river's own line, never to where it was asked first: the
## server and each client ask in an order of their own and must be told the same. The middle
## line is where the river's noise is zero; it is taken through a net of squares NET cells
## wide laid over the whole world, as links from one crossed side of a square to the next
## (_next), the noise's high side always on the left. So a link and its two ends (_node) are
## the same from anywhere on the river. Where the water at a link's ends stands at two
## levels it runs down (a river climbs mountains by falls, and down again beyond a ridge).
## Where it stands at one level, the whole flat stretch round the link is followed both ways
## (_trace_step), through lakes and over gaps shorter than DRY_GAP nodes, to where its water
## steps up or down, meets the sea or dries up, and it runs from the one towards the other
## (_way): to the sea, else to lower water, else to where it dries up, never up; between two
## ends of a kind, by where they are. The way found is kept for every link of the stretch.
## In a world with a net of rivers (setting nets 1) the net itself tells the way (_by_net), at once.
## The search takes a layout a node, so it runs BUDGET_US a frame (_follow), one stretch at
## a time; till it ends that river stands still (a second or so on a phone for a long one).

const LandLayout := preload("res://src/shared/world/land_layout.gd")

## How fast a river runs in its middle, in cells a second, and the share of that at a
## bank, BANK cells from the middle or more.
const SPEED := 2.0
## Cells up and down the river where its water's own level is looked at first: by a
## fall it runs to the lower water, whatever its link says.
const LEVEL_LOOK := 3.0
const AT_BANK := 0.5
const BANK := 6.0
## How far up and down the river the way to its mouth is looked for where no link of its
## line is found (_aimed), in cells.
const LOOK := 128.0
## Columns kept at most; then the cache starts again.
const KEEP := 4096
## The net a river's middle line is taken through: the side of its squares in cells, and the
## nodes followed at most each way (the longest flat stretch met had 123); the ways found and
## the noise at the net's corners are kept for at most KEEP_WAYS links and corners.
const NET := 32
const TRACE := 1024
const KEEP_WAYS := 8192
## Nodes in a row with no water there that end a river: a shorter gap is bridged.
const DRY_GAP := 3
## Microseconds a frame spent looking for the ends of rivers (a step is a layout of
## one column: about 0.15 ms on a desktop, ten times that in a phone's browser).
const BUDGET_US := 1500
## Looks at a river's middle line at most (middle), each this many cells nearer it at most.
const MIDDLE_LOOKS := 8
const MIDDLE_STEP := 24.0
## What the end of a flat stretch is, by how much its water wants to go there (_way): the
## water steps up from it, there is none farther, it steps down, the sea.
const UP := 0
const DRIES := 1
const DOWN := 2
const INTO_SEA := 3
## The squares beyond the sides of a square (_side).
const BEYOND: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## The world's generator (a LandLayout), null for none: no currents.
var gen
## Microseconds a frame the ends of rivers may be looked for (see _way); tests and tools
## that ask in one frame give more.
var budget_us := BUDGET_US
var _kept := {}
## Which way the river runs (see _way) by links of its middle line, each named by the side it
## starts from (_side): 1 the way the links go, -1 against it.
var _ways := {}
## The river's noise at the corners of the net.
var _corners := {}
## Columns of a river whose way is being found: [along, its current that way, its link].
var _waiting := {}
## The stretch being followed to its ends: {"link", "ahead", "behind"} (traces, see
## _trace_start), {} for none.
var _job := {}
## The frame the budget was last spent in, and how much of it.
var _frame := -1
var _spent := 0


func _init(g = null) -> void:
	gen = g


## The current at column x, z, in cells a second (x east, y south): zero off a river, and
## for a moment on one whose ends are still being looked for.
func at(x: int, z: int) -> Vector2:
	var col := Vector2i(x, z)
	if _kept.has(col):
		return _kept[col]
	var v := Vector2.ZERO
	if _waiting.has(col):
		var w: Array = _waiting[col]
		if not _ways.has(w[2]):
			_follow(w[2])
			if not _ways.has(w[2]):
				return Vector2.ZERO
		_waiting.erase(col)
		v = _aimed(w[0], w[1], _ways[w[2]], col)
	else:
		v = _lay(x, z)
		if _waiting.has(col):
			return Vector2.ZERO
	if _kept.size() >= KEEP:
		_kept.clear()
	_kept[col] = v
	return v


## Whether the ends of the river at column x, z are still being looked for (`at` is zero there meanwhile).
func waits(x: int, z: int) -> bool:
	return _waiting.has(Vector2i(x, z))


## The current at world point `p` (world units), in cells a second.
func at_point(p: Vector3, cell: float) -> Vector2:
	return at(floori(p.x / cell), floori(p.z / cell))


func _lay(x: int, z: int) -> Vector2:
	if gen == null:
		return Vector2.ZERO
	if gen.net != null:
		return _by_net(x, z)
	var row: Dictionary = gen.lay_out(x - 1, z, 3, 1)
	if row.feature[1] != LandLayout.RIVER:
		return Vector2.ZERO
	var col: Dictionary = gen.lay_out(x, z - 1, 1, 3)
	for s: float in [row.side[0], row.side[2], col.side[0], col.side[2]]:
		if absf(s) >= 1e5:
			# The river noise is flat here: no way to tell which way it runs.
			return Vector2.ZERO
	# Along the river: across the slope of the distance from its middle.
	var across := Vector2(row.side[2] - row.side[0], col.side[2] - col.side[0])
	if across.length() < 1e-4:
		return Vector2.ZERO
	var along := Vector2(-across.y, across.x).normalized()
	var speed := SPEED * lerpf(1.0, AT_BANK, clampf(float(row.river[1]) / BANK, 0.0, 1.0))
	# By a fall or a rapid: to the lower water.
	var mid := Vector2(x + 0.5, z + 0.5)
	var up := mid + along * LEVEL_LOOK
	var down := mid - along * LEVEL_LOOK
	var wa: int = gen.lay_out(floori(up.x), floori(up.y), 1, 1).water[0]
	var wb: int = gen.lay_out(floori(down.x), floori(down.y), 1, 1).water[0]
	if wa >= 0 and wb >= 0 and wa != wb:
		return along * (-1.0 if wa > wb else 1.0) * speed
	var link := _link_by(mid)
	if link == Vector3i.MAX:
		return _aimed(along, speed, 0, Vector2i(x, z))
	if not _ways.has(link):
		_follow(link)
		if not _ways.has(link):
			_waiting[Vector2i(x, z)] = [along, speed, link]
			return Vector2.ZERO
	return _aimed(along, speed, _ways[link], Vector2i(x, z))


## The current at column x, z of a world with a net of rivers (LandLayout.net): down the piece of river it lies in.
func _by_net(x: int, z: int) -> Vector2:
	if gen.lay_out(x, z, 1, 1).feature[0] != LandLayout.RIVER:
		return Vector2.ZERO
	var here: PackedFloat32Array = gen.net.at(x, z)
	var line: Dictionary = gen.net.line_by(Vector2(x + 0.5, z + 0.5), true)
	if line.is_empty():
		return Vector2.ZERO
	# A narrow stream has its banks nearer.
	return line.tangent * SPEED * lerpf(1.0, AT_BANK, clampf(here[0] / clampf(here[1], 1.0, BANK), 0.0, 1.0))


## The current `speed` along `along` the way `way` (1 along, -1 against); with way 0 (no
## link of its line found) downstream is the way the distance to the sea or a lake falls, looked
## at LOOK cells up and down the river from column `col`.
func _aimed(along: Vector2, speed: float, way: int, col: Vector2i) -> Vector2:
	if way == 0:
		var mid := Vector2(col) + Vector2(0.5, 0.5)
		var ahead := mid + along * LOOK
		var behind := mid - along * LOOK
		way = -1 if _mouth_at(floori(ahead.x), floori(ahead.y)) > _mouth_at(floori(behind.x), floori(behind.y)) else 1
	return along * way * speed


## The way up the river along `along` at point `p` of its middle where its water stands far and wide: from where the sea or a
## lake is nearer (_aimed).
func rises(p: Vector2, along: Vector2) -> Vector2:
	if gen.net != null:
		var line: Dictionary = gen.net.line_by(p)
		if not line.is_empty():
			return along * (-1.0 if along.dot(line.tangent) > 0.0 else 1.0)
	return -_aimed(along, 1.0, 0, Vector2i(p.floor()))


## Follows the flat stretch round `link` to its ends, or goes on with the one being
## followed, within the frame's budget: one at a time, the others wait their turn. Once both
## ends are found the way (_way) is kept for every link of the stretch.
func _follow(link: Vector3i) -> void:
	if _job.is_empty():
		_job = {"link": link, "ahead": _trace_start(_next(link, true), true), "behind": _trace_start(link, false)}
	var ahead: Dictionary = _job.ahead
	var behind: Dictionary = _job.behind
	var frame := Engine.get_process_frames()
	if frame != _frame:
		_frame = frame
		_spent = 0
	var t0 := Time.get_ticks_usec()
	while _spent + (Time.get_ticks_usec() - t0) < budget_us:
		if ahead.first >= 0 and behind.first >= 0 and ahead.first != behind.first:
			# The water steps within the link itself.
			ahead.done = true
			behind.done = true
		var trace := ahead
		# By turns, so that a step within the link is seen at once.
		if ahead.done or not behind.done and behind.steps < ahead.steps:
			trace = behind
		if trace.done:
			break
		_trace_step(trace)
	_spent += Time.get_ticks_usec() - t0
	if not (ahead.done and behind.done):
		return
	var way := _way(ahead, behind)
	if _ways.size() >= KEEP_WAYS:
		_ways.clear()
	_ways[_job.link] = way
	if ahead.first == behind.first:
		for trace: Dictionary in [ahead, behind]:
			for i: int in trace.wet:
				_ways[trace.path[i]] = way
	_job = {}


## Which way the water of a link runs from the ends of its flat stretch, `ahead` the way the
## links go and `behind` against it: 1 ahead, -1 behind.
static func _way(ahead: Dictionary, behind: Dictionary) -> int:
	if ahead.first >= 0 and behind.first >= 0 and ahead.first != behind.first:
		return 1 if ahead.first < behind.first else -1
	if ahead.loop or behind.loop:
		return 1
	if ahead.end != behind.end:
		return 1 if ahead.end > behind.end else -1
	# Two ends alike: by where they are, the same from anywhere on the stretch.
	var a: Vector2 = ahead.last if ahead.first >= 0 or behind.first < 0 else behind.from
	var b: Vector2 = behind.last if behind.first >= 0 or ahead.first < 0 else ahead.from
	return 1 if a.x < b.x or (a.x == b.x and a.y < b.y) else -1


## A trace of the middle line from side `side` on, `ahead` the way the links go or against
## it, stepped by _trace_step to the stretch's end: "first" the level of the first water met
## (-1 for none yet) and "from" where, "last" the last point with water at that level, "end"
## what the end is, "loop" whether it came round to its start, "path" the links passed and
## "wet" how many of them lead to water at that level, "done".
func _trace_start(side: Vector3i, ahead: bool) -> Dictionary:
	return {"side": side, "start": side, "ahead": ahead, "steps": 0, "dry": 0, "first": -1, "from": Vector2.ZERO,
		"last": Vector2.ZERO, "end": DRIES, "loop": false, "path": [], "wet": 0, "done": false}


## One node of trace `tr` (see _trace_start): looks at the one it stands at, then goes on.
func _trace_step(tr: Dictionary) -> void:
	var node := _node(tr.side)
	var level := node.z
	tr.steps += 1
	if level < 0:
		tr.dry += 1
		if tr.dry >= DRY_GAP:
			tr.done = true
			return
	else:
		if tr.first < 0:
			tr.first = level
			tr.from = Vector2(node.x, node.y)
		if level != tr.first:
			tr.end = UP if level > tr.first else DOWN
			tr.done = true
			return
		tr.dry = 0
		tr.last = Vector2(node.x, node.y)
		tr.wet = tr.path.size()
		if node.w == LandLayout.OCEAN:
			tr.end = INTO_SEA
			tr.done = true
			return
	var to := _next(tr.side, tr.ahead)
	tr.path.append(tr.side if tr.ahead else to)
	tr.side = to
	if to == tr.start:
		tr.loop = tr.first >= 0
		tr.wet = tr.path.size()
		tr.done = true
	elif tr.steps >= TRACE:
		tr.done = true


## Side `i` of square `s` of the net, going round it from the top (from corner i to corner
## i + 1 of _corner): the net's corner it starts from, west or north, and 1 for one that
## goes south, 0 for one that goes east.
static func _side(s: Vector2i, i: int) -> Vector3i:
	match i:
		0:
			return Vector3i(s.x, s.y, 0)
		1:
			return Vector3i(s.x + 1, s.y, 1)
		2:
			return Vector3i(s.x, s.y + 1, 0)
	return Vector3i(s.x, s.y, 1)


## Corner `i` of square `s` of the net, going round it from the north-west one.
static func _corner(s: Vector2i, i: int) -> Vector2i:
	return s + Vector2i(1 if i == 1 or i == 2 else 0, 1 if i >= 2 else 0)


## The river's noise at corner `c` of the net.
func _noise_at(c: Vector2i) -> float:
	if not _corners.has(c):
		if _corners.size() >= KEEP_WAYS:
			_corners.clear()
		_corners[c] = gen.river_slope(c.x * NET, c.y * NET).z
	return _corners[c]


## The far corner of side `side`.
static func _far(side: Vector3i) -> Vector2i:
	return Vector2i(side.x, side.y) + (Vector2i(0, 1) if side.z == 1 else Vector2i(1, 0))


## The side the river's line comes to next from side `side` it crosses, the way the links go
## (`ahead`) or against it: the other crossed side of the square there. Of a square crossed
## twice (two bends of the line close by) the one the noise's mean in it joins to it.
func _next(side: Vector3i, ahead: bool) -> Vector3i:
	var high := _noise_at(Vector2i(side.x, side.y)) > 0.0
	# The square the line goes into: the high side stays on its left.
	var s := Vector2i(side.x, side.y)
	var i := 3 if side.z == 1 else 0
	if (high == (side.z == 1)) != ahead:
		s += Vector2i(-1, 0) if side.z == 1 else Vector2i(0, -1)
		i = 1 if side.z == 1 else 2
	var highs: Array[bool] = []
	var mean := 0.0
	for k in 4:
		var v := _noise_at(_corner(s, k))
		highs.append(v > 0.0)
		mean += v
	if highs[0] == highs[2] and highs[1] == highs[3]:
		return _side(s, (i + 1) % 4 if highs[(i + 1) % 4] != (mean > 0.0) else (i + 3) % 4)
	for k in range(1, 4):
		if highs[(i + k) % 4] != highs[(i + k + 1) % 4]:
			return _side(s, (i + k) % 4)
	return side


## Where the river's line crosses side `side`, in cells.
func _crossing(side: Vector3i) -> Vector2:
	var a := Vector2i(side.x, side.y)
	var from := Vector2(a * NET)
	var to := Vector2(_far(side) * NET)
	var va := _noise_at(a)
	var vb := _noise_at(_far(side))
	var p := from
	for i in 4:
		p = from.lerp(to, clampf(va / (va - vb), 0.0, 1.0)).round()
		if p == from or p == to:
			break
		var v: float = gen.river_slope(int(p.x), int(p.y)).z
		if (v > 0.0) == (va > 0.0):
			from = p
			va = v
		else:
			to = p
			vb = v
	return p


## The node of the river's line on side `side`: the column there (x, y), the level of its
## water (z, -1 for none) and its feature (w).
func _node(side: Vector3i) -> Vector4i:
	var p := Vector2i(_crossing(side))
	var lay: Dictionary = gen.lay_out(p.x, p.y, 1, 1)
	return Vector4i(p.x, p.y, lay.water[0], lay.feature[0])


## The link of the river's line nearest to its middle by point `p`, by the side it starts
## from: in the square of the net there, or in those round it; Vector3i.MAX for none.
func _link_by(p: Vector2) -> Vector3i:
	var at := _line_by(p)
	if at == Vector2.INF:
		return Vector3i.MAX
	var here := Vector2i((at / NET).floor())
	var best := Vector3i.MAX
	var least := INF
	for ring in 2:
		for n in (1 if ring == 0 else 8):
			var s := here if ring == 0 else here + BEYOND[n % 4] + (BEYOND[(n + 1) % 4] if n >= 4 else Vector2i.ZERO)
			for i in 4:
				if _noise_at(_corner(s, i)) > 0.0 or _noise_at(_corner(s, (i + 1) % 4)) <= 0.0:
					continue
				# The line comes into the square by this side.
				var side := _side(s, i)
				var d := Geometry2D.get_closest_point_to_segment(at, _crossing(side), _crossing(_next(side, true))).distance_squared_to(at)
				if d < least:
					least = d
					best = side
		if best != Vector3i.MAX:
			break
	return best


## The river's middle line near point `p`: the point on it, Vector2.INF where the river's
## noise has no slope at all, or no line is found in MIDDLE_LOOKS looks.
func _line_by(p: Vector2) -> Vector2:
	for i in MIDDLE_LOOKS:
		var s: Vector3 = gen.river_slope(floori(p.x), floori(p.y))
		var g := Vector2(s.x, s.y)
		if g.length_squared() < 1e-14:
			return Vector2.INF
		var to := -g * s.z / g.length_squared()
		p = Vector2(floori(p.x) + 0.5, floori(p.y) + 0.5) + to.limit_length(MIDDLE_STEP)
		if to.length() <= 1.0:
			return p
	return Vector2.INF


## The river's middle line near point `p`: {"at": the point on it, "tangent": the way along
## it (across the slope of the river's noise, the same way all along one river), "feature":
## OCEAN where any of the two by two columns there is the sea, "water": the highest water of
## a river or a lake on them (-1 for none)}; {} where none is found (_line_by). Told also
## where the river's noise is nearly flat (its wide bends and where two rivers meet) and no
## current is: for what follows a river's line itself (the runs of fish, WildlifeRun).
func middle(p: Vector2) -> Dictionary:
	if gen.net != null:
		var line: Dictionary = gen.net.line_by(p)
		if line.is_empty():
			return {}
		line.merge({"feature": LandLayout.DRY, "water": -1})
		_water_by(line, gen.lay_out(floori(line.at.x), floori(line.at.y), 2, 2))
		return line
	p = _line_by(p)
	if p == Vector2.INF:
		return {}
	var s: Vector3 = gen.river_slope(floori(p.x), floori(p.y))
	var out := {"at": p, "tangent": Vector2(-s.y, s.x).normalized(), "feature": LandLayout.DRY, "water": -1}
	_water_by(out, gen.lay_out(floori(p.x), floori(p.y), 2, 2))
	return out


## Tells in `out` of a place (middle) what water the two by two columns laid out there, `lay`, hold.
static func _water_by(out: Dictionary, lay: Dictionary) -> void:
	for j in 4:
		match int(lay.feature[j]):
			LandLayout.OCEAN:
				out.feature = LandLayout.OCEAN
			LandLayout.RIVER, LandLayout.LAKE:
				out.water = maxi(out.water, lay.water[j])


## How far column x, z is from the sea or a lake, in cells (only the slow noises of the
## layout: LandLayout._lattice_row).
func _mouth_at(x: int, z: int) -> float:
	var lay: Dictionary = gen._window(x, z, 1, 1)
	gen._lattice(lay)
	gen._lattice_row(lay, 0)
	return _mouth(lay, 0)


## How far column j of laid-out window `lay` is from the sea or a lake, in cells.
static func _mouth(lay: Dictionary, j: int) -> float:
	return minf(lay.coast[j], -lay.lake[j])
