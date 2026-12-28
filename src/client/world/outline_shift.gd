extends RefCounted
## Works out how far the corners of a chunk's columns are drawn from their places so that the outlines of the land run
## smooth (GroundShift): with the chunk's mesh, in a worker thread too, so it reads the job's world only.
##
## An outline is a line along the columns' sides between those higher than a level and the rest. The land over the level
## is blurred (SIGMA cells) and each corner of the outline goes to where the blur is one half, MOST of a cell at most.
## Two outlines of different heights may run through one corner: the highest step there and the next one over it. The
## corners beside an outline go along with it, less and less over FADE cells.
## What people changed keeps its squares: a column with a built cell or a dug one holds the corners round it (GroundShift.HOLD).

const WorldData := preload("res://src/shared/world/world_data.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")

const CHUNK := WorldData.CHUNK
const SIGMA := 1.8
const MOST := 0.55
## How far (columns) the blur looks each way from a corner.
const REACH := 5
## Up to where (cells) an outline takes the corners beside it along, and over how much of that its hold thins out.
const FADE := Vector2(3.4, 2.2)
const RING := 3
## Columns round the chunk whose heights are read: an outline's corner RING out looks REACH further.
const PAD := RING + REACH
const WIDE := CHUNK + 2 * PAD
## A straight diagonal's corners lie this far (cells) off its middle line on either side: taken off, else its wall is in stripes.
const DIAGONAL := 0.354
const N := GroundShift.N
const BYTES := GroundShift.BYTES
## The corners an outline is looked for at, RING round the chunk's own.
const OWN := N + 2 * RING

## For the ten columns of a row the blur sees, as bits: the blur's sum over those set and their pull along the row.
static var _sums := _row_sums(false)
static var _pulls := _row_sums(true)
## By row of the blur: its weight and how far it lies from the corner.
static var _rows := _row_weights()
## The blur of a land that is high everywhere.
static var _whole := _whole_blur()
## The steps to the corners within FADE of one, and for each the weight of the outline there and how far it is.
static var _round_steps := _steps_around()
static var _round_weights := _weights_around()


static func _row_sums(pull: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(1 << (2 * REACH))
	for bits in out.size():
		for i in 2 * REACH:
			if bits & (1 << i):
				var x := i - REACH + 0.5
				out[bits] += exp(-x * x / (2.0 * SIGMA * SIGMA)) * (x if pull else 1.0)
	return out


static func _row_weights() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 2 * REACH:
		var z := i - REACH + 0.5
		out.append(Vector2(exp(-z * z / (2.0 * SIGMA * SIGMA)), z))
	return out


static func _whole_blur() -> float:
	var row := _row_sums(false)
	return row[row.size() - 1] * row[row.size() - 1]


static func _steps_around() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dz in range(-RING, RING + 1):
		for dx in range(-RING, RING + 1):
			var far := Vector2(dx, dz).length()
			if far > 0.0 and far < FADE.x:
				out.append(Vector2i(dx, dz))
	return out


static func _weights_around() -> PackedVector2Array:
	var out := PackedVector2Array()
	for o in _steps_around():
		out.append(Vector2(pow(o.length(), -4.0), o.length()))
	return out


## A chunk's record being made, a part a step (`step`).
class Work extends RefCounted:
	var w: WorldData
	var x0: int
	var z0: int
	## The parts done.
	var at := 0
	## Twice the level of the top of each column's ground, one less for a slope: it is a step of its own, as a waterline may
	## lie at its foot. The lowest and the highest of them.
	var tops := PackedInt32Array()
	var least := 1 << 30
	var most := -1
	## The columns people changed, from the chunk's first.
	var fixed: Array[Rect2i] = []
	## The columns higher than each height from `least` on, a row of them a number.
	var over := PackedInt64Array()
	## The outlines' corners: whether one runs through, its move, the upper one's, and the level from which that goes on.
	var has := PackedByteArray()
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	var split := PackedByteArray()
	## The corners taken along: the outlines' moves by weight, the weights, how far the nearest is.
	var sums := PackedVector2Array()
	var weights := PackedFloat32Array()
	var near := PackedFloat32Array()
	## The record as the land alone has it, and with the ground held by `fixed` (GroundShift); empty while nothing moves.
	var bare := PackedByteArray()
	var record := PackedByteArray()


	func _init(world: WorldData, x: int, z: int) -> void:
		w = world
		x0 = x
		z0 = z


	## What `again` needs of it alone.
	func kept() -> Work:
		var out := Work.new(null, x0, z0)
		out.bare = bare
		out.record = record
		out.fixed = fixed
		return out


## The rows of columns whose heights a step reads, the rows of corners whose outlines it finds, and the rows of the outlines'
## corners it has take along those beside: the parts, each some half a millisecond on a PC.
const TOP_ROWS := 11
const LINE_ROWS := 6
const FIRST_LINES := 4
const FIRST_FADES := FIRST_LINES + 4
const STEPS := FIRST_FADES + 4 + 1


## The record of the chunk whose first column is x0, z0 in world `w` at once; empty when nothing moves.
static func of_chunk(w: WorldData, x0: int, z0: int) -> PackedByteArray:
	var work := Work.new(w, x0, z0)
	while not step(work):
		pass
	return work.record


## The work of the chunk at x0, z0 after an edit in the columns `rect`, from what it was (`bare`, `fixed`): the outlines stay
## as the land had them, and the columns changed there hold the ground round them, or no more.
static func again(w: WorldData, x0: int, z0: int, bare: PackedByteArray, fixed: Array[Rect2i], rect: Rect2i) -> Work:
	var work := Work.new(w, x0, z0)
	if bare.is_empty():
		return work
	var land := Vector2i(x0, z0)
	var part := rect.grow(int(GroundShift.HOLD))
	for r in fixed:
		if not part.has_point(r.position + land):
			work.fixed.append(r)
	for z in range(part.position.y, part.end.y):
		for x in range(part.position.x, part.end.x):
			var c: WorldData.Chunk = w.chunk_at(x, z)
			if c == null:
				continue
			var col := WorldData.col_of(x, z)
			var light := c.leaf[col] | c.logs[col]
			var made: int = ~c.wild[col] & ~light & w.all_bits
			if made == 0:
				continue
			var top := maxi(WorldData.top_level(~(c.air[col] | c.water[col] | light) & w.all_bits), 0)
			if made & ((2 << top) - 1) != 0 or _dug(w, c, x, z, top):
				work.fixed.append(Rect2i(x - x0, z - z0, 1, 1))
	work.w = null
	work.bare = bare
	work.record = GroundShift.hold(bare, Vector2i.ZERO, work.fixed)
	return work


## Does the next part of `work` (STEPS of them at most); true once its record is made.
static func step(work: Work) -> bool:
	var i := work.at
	work.at += 1
	if i < FIRST_LINES - 1:
		_heights(work, i * TOP_ROWS, mini((i + 1) * TOP_ROWS, WIDE))
	elif i == FIRST_LINES - 1:
		if work.least == work.most:
			return true
		_levels(work)
	elif i < FIRST_FADES:
		_lines(work, (i - FIRST_LINES) * LINE_ROWS, mini((i - FIRST_LINES + 1) * LINE_ROWS, OWN))
		return i == FIRST_FADES - 1 and work.has.count(1) == 0
	elif i < STEPS - 1:
		_take_along(work, (i - FIRST_FADES) * LINE_ROWS, mini((i - FIRST_FADES + 1) * LINE_ROWS, OWN))
	else:
		_record(work)
		return true
	return false


## The heights of the rows `from` to `to` of the columns round the chunk, and which of them people changed.
static func _heights(work: Work, from: int, to: int) -> void:
	var w := work.w
	if from == 0:
		work.tops.resize(WIDE * WIDE)
	var tops := work.tops
	var least := work.least
	var most := work.most
	var all: int = w.all_bits
	for cz in range(-1, 2):
		var z_from := maxi(from - PAD - cz * CHUNK, 0)
		var z_to := mini(to - PAD - cz * CHUNK, CHUNK)
		if z_from >= z_to:
			continue
		for cx in range(-1, 2):
			var c: WorldData.Chunk = w.chunk_at(work.x0 + cx * CHUNK, work.z0 + cz * CHUNK)
			var lx0 := maxi(0, -PAD - cx * CHUNK)
			var lx1 := mini(CHUNK, CHUNK + PAD - cx * CHUNK)
			if c == null:
				work.fixed.append(Rect2i(cx * CHUNK + lx0, cz * CHUNK + z_from, lx1 - lx0, z_to - z_from))
				least = 0
				most = maxi(most, 0)
				continue
			var airs := c.air
			var waters := c.water
			var leaves := c.leaf
			var trunks := c.logs
			var slopes := c.sloped
			var wilds := c.wild
			for lz in range(z_from, z_to):
				var at := (lz + cz * CHUNK + PAD) * WIDE + PAD + cx * CHUNK
				var col := lz << WorldData.SHIFT | lx0
				# (The level of the column before most often holds: looked up only where it does not.)
				var top := 0
				for lx in range(lx0, lx1):
					var light := leaves[col] | trunks[col]
					var ground := ~(airs[col] | waters[col] | light) & all
					if ground >> top != 1:
						top = maxi(WorldData.top_level(ground), 0)
					var h := top * 2 - (slopes[col] >> top & 1)
					var made := ~wilds[col] & ~light & all
					if made != 0 and (made & ((2 << top) - 1) != 0
							or _dug(w, c, work.x0 + cx * CHUNK + lx, work.z0 + cz * CHUNK + lz, top)):
						work.fixed.append(Rect2i(cx * CHUNK + lx, cz * CHUNK + lz, 1, 1))
					tops[at + lx] = h
					if h < least:
						least = h
					if h > most:
						most = h
					col += 1
	work.tops = tops
	work.least = least
	work.most = most


## The columns over each height as bits (Work.over).
static func _levels(work: Work) -> void:
	var tops := work.tops
	var least := work.least
	var over := PackedInt64Array()
	over.resize((work.most - least + 1) * WIDE)
	var i := 0
	for z in WIDE:
		var before := least
		var run := 0
		for x in WIDE:
			# A run of columns of one height at once.
			var h := tops[i]
			i += 1
			if h != before:
				if before > least:
					over[(before - 1 - least) * WIDE + z] |= run
				before = h
				run = 0
			run |= 1 << x
		if before > least:
			over[(before - 1 - least) * WIDE + z] |= run
	for k in range((work.most - least) * WIDE - 1, -1, -1):
		over[k] |= over[k + WIDE]
	work.over = over
	work.has.resize(OWN * OWN)
	work.split.resize(OWN * OWN)
	work.low.resize(OWN * OWN)
	work.high.resize(OWN * OWN)
	work.sums.resize(N * N)
	work.weights.resize(N * N)
	work.near.resize(N * N)
	work.near.fill(9.0)


## Finds the outlines' corners in the rows `from` to `to` and how far they move.
static func _lines(work: Work, from: int, to: int) -> void:
	var tops := work.tops
	var over := work.over
	var least := work.least
	for z in range(from, to):
		for x in OWN:
			var i := (z + PAD - RING) * WIDE + x + PAD - RING
			var a := tops[i - WIDE - 1]
			var b := tops[i - WIDE]
			var c := tops[i]
			var d := tops[i - 1]
			if a == b and b == c and c == d:
				continue
			# The highest step between the four, and the highest one over it: two outlines through one corner.
			var s := PackedInt32Array([a, b, c, d])
			s.sort()
			var g := 0
			for k in range(1, 3):
				if s[k + 1] - s[k] > s[g + 1] - s[g]:
					g = k
			var u := -1
			for k in range(g + 1, 3):
				if s[k + 1] > s[k] and (u < 0 or s[k + 1] - s[k] > s[u + 1] - s[u]):
					u = k
			var one := _to_line(over, (s[g] - least) * WIDE, x + PAD - RING, z + PAD - RING)
			var two := _to_line(over, (s[u] - least) * WIDE, x + PAD - RING, z + PAD - RING) if u >= 0 else Vector2.INF
			if one == Vector2.INF and two == Vector2.INF:
				continue
			var j := z * OWN + x
			work.has[j] = 1
			work.low[j] = one if one != Vector2.INF else two
			work.high[j] = two if two != Vector2.INF else one
			work.split[j] = (s[u if u >= 0 else g] >> 1) + 1


## Whether the ground of column x, z was dug: over its top `top` lies air somebody left, with ground of the land's own beside
## it (none where a tree stood).
static func _dug(w: WorldData, c: WorldData.Chunk, x: int, z: int, top: int) -> bool:
	var bit := 2 << top
	var col := WorldData.col_of(x, z)
	if c.wild[col] & bit != 0 or (c.air[col] | c.water[col]) & bit == 0:
		return false
	for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var by: WorldData.Chunk = w.chunk_at(x + o.x, z + o.y)
		if by != null:
			var j := WorldData.col_of(x + o.x, z + o.y)
			if ~(by.air[j] | by.water[j] | by.leaf[j] | by.logs[j]) & bit != 0:
				return true
	return false


## How far the corner before column x, z goes to the smoothed outline of the columns of `over` from `at` on (a row each),
## Vector2.INF where it runs through no such outline or knows no way.
static func _to_line(over: PackedInt64Array, at: int, x: int, z: int) -> Vector2:
	var up := over[at + z - 1] >> (x - 2)
	var down := over[at + z] >> (x - 2)
	var count := (up >> 1 & 1) + (up >> 2 & 1) + (down >> 1 & 1) + (down >> 2 & 1)
	if count == 0 or count == 4 or count == 2 and (up >> 1 & 1) == (down >> 2 & 1):
		return Vector2.INF
	var blur := 0.0
	var way := Vector2.ZERO
	var from := x - REACH
	for r in 2 * REACH:
		var bits := over[at + z - REACH + r] >> from & 1023
		if bits != 0:
			var e := _rows[r]
			var sum := _sums[bits] * e.x
			blur += sum
			way.x += _pulls[bits] * e.x
			way.y += sum * e.y
	var far := way.length()
	if far < 0.05 * _whole * SIGMA:
		return Vector2.INF
	blur = clampf(blur / _whole, 0.08, 0.92)
	var raw := 0.0
	if count != 2 and _turns(over, at, x, z):
		raw = -DIAGONAL if count == 1 else DIAGONAL
	# How far inside the smoothed outline it lies (the normal curve's quantile).
	return way * (clampf(raw - SIGMA * log(blur / (1.0 - blur)) / 1.65, -MOST, MOST) / far)


## Whether the outline turns at both corners beside this one too: a straight diagonal.
static func _turns(over: PackedInt64Array, at: int, x: int, z: int) -> bool:
	# The rows round the corner, the column before it but one lowest.
	var r0 := over[at + z - 2] >> (x - 2)
	var r1 := over[at + z - 1] >> (x - 2)
	var r2 := over[at + z] >> (x - 2)
	var r3 := over[at + z + 1] >> (x - 2)
	var up := (r1 >> 1 ^ r1 >> 2) & 1
	var down := (r2 >> 1 ^ r2 >> 2) & 1
	var left := (r1 >> 1 ^ r2 >> 1) & 1
	var right := (r1 >> 2 ^ r2 >> 2) & 1
	return not (up != 0 and _two(r0 >> 1, r1 >> 1) or down != 0 and _two(r2 >> 1, r3 >> 1)
		or left != 0 and _two(r1, r2) or right != 0 and _two(r1 >> 2, r2 >> 2))


static func _two(a: int, b: int) -> bool:
	return (a & 1) + (a >> 1 & 1) + (b & 1) + (b >> 1 & 1) == 2


## Has the outlines' corners in the rows `from` to `to` take along the corners of the chunk beside them.
static func _take_along(work: Work, from: int, to: int) -> void:
	var has := work.has
	var tops := work.tops
	var sums := work.sums
	var weights := work.weights
	var near := work.near
	for z in range(from, to):
		for x in OWN:
			var j := z * OWN + x
			if has[j] == 0:
				continue
			var lo := work.low[j]
			var up := work.high[j]
			var one := lo == up
			var above := work.split[j] * 2
			for n in _round_steps.size():
				var o := _round_steps[n]
				var tx := x + o.x
				var tz := z + o.y
				if tx < RING or tx >= N + RING or tz < RING or tz >= N + RING or has[tz * OWN + tx] != 0:
					continue
				var t := (tz - RING) * N + tx - RING
				var e := _round_weights[n]
				sums[t] += (lo if one or tops[(tz - RING + PAD) * WIDE + tx - RING + PAD] + 2 <= above else up) * e.x
				weights[t] += e.x
				if e.y < near[t]:
					near[t] = e.y
	work.sums = sums
	work.weights = weights
	work.near = near


## The record: the outlines' corners and those beside them taken along; then with the ground held by what people changed.
static func _record(work: Work) -> void:
	var tops := work.tops
	var has := work.has
	var low := work.low
	var high := work.high
	var split := work.split
	var sums := work.sums
	var weights := work.weights
	var near := work.near
	var out := PackedByteArray()
	out.resize(N * N * BYTES)
	var moved := false
	for t in N * N:
		var j := (t / N + RING) * OWN + t % N + RING
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		if has[j] != 0:
			a = low[j]
			b = high[j]
		elif weights[t] > 0.0:
			a = sums[t] / weights[t] * clampf((FADE.x - near[t]) / FADE.y, 0.0, 1.0)
			b = a
		var k := GroundShift.STEPS
		var i := t * BYTES
		out[i] = 128 + roundi(a.x * k)
		out[i + 1] = 128 + roundi(a.y * k)
		out[i + 2] = 128 + roundi(b.x * k)
		out[i + 3] = 128 + roundi(b.y * k)
		out[i + 4] = split[j] if has[j] != 0 else 0
		var c := (t / N + PAD) * WIDE + t % N + PAD
		out[i + 5] = mini(mini(tops[c], tops[c - 1]), mini(tops[c - WIDE], tops[c - WIDE - 1])) >> 1
		moved = moved or out.decode_u32(i) != GroundShift.NONE
	if moved:
		work.bare = out
		work.record = GroundShift.hold(out, Vector2i.ZERO, work.fixed)
