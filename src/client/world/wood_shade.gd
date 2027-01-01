extends "res://src/client/world/mesh_faces.gd"
## The contact shadow on the ground round the wood that draws a body of its own in its cells of log: a tree's trunk, a
## stump, a broken trunk, a young tree's stem (TreeVolumes), a log or a fallen trunk lying in the woods, a player's
## pillar of logs (TrunkMesher). The bark stands far inside its cell when it is thin and fills the cells round it when it
## is thick, so the shadow goes by the bark, not by the cell's sides: ChunkMesher keeps such cells out of the walls that
## cast one (`Job.open`) and marks the tops round them with where the bark is (`mark`), and world.gdshader counts the
## texels from it (wood_gap).
##
## A mark lies over the top's UV (0..1 on its cell): 2 * code + 0.5 more, Y's code 2 more still, so a top with UV.y over
## 3 is a marked one. X holds the wood nearest the top's middle, Y the next one, 0 for none; a lying piece takes both.
## A standing one's code (`_round`): 1 + its column from the top's, -3..3 each way + 3, x + 7 * z, + 49 * its radius in
## quarter texels (none: a pillar, a square). A lying piece's (`_long`): X from LONG on.

const Growth := preload("res://src/shared/world/growth.gd")
const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")

## How far out from the bark the shadow goes, texels (world.gdshader's wood_tone_gap, the same numbers there): OUT_MIN and
## OUT_BY more for each texel of its radius (`fade`), OUT at most. A thin one's is paler, by PALE and PALE_BY (`tone_gap`).
const OUT := 10.5
const OUT_MIN := 2.2
const OUT_BY := 0.6
const PALE := 2.4
const PALE_BY := 0.4
## How far out from a wall its contact shadow goes, texels (world.gdshader's CONTACT_REACH).
const WALL := 7.0
## The most columns from a standing trunk's own its shadow reaches (a trunk 20 texels in radius, the thickest of the
## game's has 17): ChunkMesher.reach draws as many anew round a changed trunk.
const REACH := 3
## The same of a lying piece, which goes out from its column (Growth.piece_reach, 13 at most); less than a chunk.
const LYING_REACH := 14
## The thickest trunk (texels at its foot) whose whole shadow lies within REACH; a great tree's thicker one has the shadow
## of such a trunk, which its bark covers the darkest of, so it runs out before the columns looked at end.
const MOST_R := (REACH + 1) * TEXELS_CELL - 4.0 - OUT
const TEXELS_CELL := TreeLooks.TEXELS_CELL
## The code of a pillar of logs for the ground under it: over it, no radius; and that ground's mark.
const PILLAR_CODE := 1 + 3 + 7 * 3
const UNDER_PILLAR := Vector2(PILLAR_CODE * 2.0 + 0.5, 4.5)
## How high (cells) the bark of a lying piece may be over the ground and still shade it.
const LIFTED := 0.25
## From here on X's code is a lying piece's (_long).
const LONG := 4096
## The pieces of wood taken in a step of a job (`take`): some 0.03 ms each on a desktop.
const TAKES := 3


## One piece of wood that draws its own body by the columns of a job.
class Wood extends RefCounted:
	var col: Vector2i
	## The levels of its first and last cell of log.
	var foot := 0
	var top := 0
	## Its radius at the foot, texels, and its rings (TreeLooks.rings_of) grown `grown` times, for ground beside it over
	## its foot; no rings: as thick all the way (a young tree's stem).
	var r := 0.0
	var rings := PackedFloat32Array()
	var grown := 1.0
	## A lying piece's stretches: [its two ends (texels from the world's corner), its radius, the two ends of the
	## run of stretches it belongs to].
	var lines := []


## How far out from the bark of wood `r` texels in radius its shadow goes, texels.
static func fade(r: float) -> float:
	return minf(OUT_MIN + OUT_BY * r, OUT)


## How far from a wall, texels, its shadow is as dark as that of wood `r` texels in radius is `gap` texels from its bark;
## inside the bark the gap itself (under 0).
static func tone_gap(gap: float, r: float) -> float:
	if gap < 0.0:
		return gap
	var pale := clampf(PALE - PALE_BY * r, 0.0, 2.0)
	return pale + gap * (WALL - pale) / fade(r)


## Lists the columns of the trees whose shadow may reach the job's (`Job.wood_cols`).
static func find(job) -> void:
	var w = job.w
	var pieces: Dictionary = w.tree_pieces
	var far := REACH if pieces.is_empty() else LYING_REACH
	for kz in range((job.z0 - far) >> WorldData.SHIFT, ((job.z1 - 1 + far) >> WorldData.SHIFT) + 1):
		for kx in range((job.x0 - far) >> WorldData.SHIFT, ((job.x1 - 1 + far) >> WorldData.SHIFT) + 1):
			for col: Vector2i in w.tree_chunks.get(Vector2i(kx, kz), {}):
				var m := LYING_REACH if pieces.has(col) else REACH
				if col.x >= job.x0 - m and col.x < job.x1 + m and col.y >= job.z0 - m and col.y < job.z1 + m:
					job.wood_cols.append(col)
	job.open = job.c if job.wood_cols.is_empty() else job.c.duplicate()


## Takes the wood of the next TAKES of `Job.wood_cols` into the job: `woods`, `near` (a column's index -> the woods whose
## shadow reaches it, for each its index and its code at its foot's level, LONG for a lying one), `open` (the job's cells,
## the wood's own as air) and `lying`; and out of what casts a cell's contact shadow.
static func take(job) -> void:
	for i in mini(TAKES, job.wood_cols.size()):
		var wood := _wood_at(job.w, job.wood_cols.pop_back())
		if wood == null:
			continue
		job.own_wood[wood.col] = true
		_open(job, wood)
		job.woods.append(wood)
		if wood.lines.is_empty():
			_reach(job, wood)
		else:
			_reach_lying(job, wood)


## The wood in tree column `col` that draws its own body, null for none (logs in cells).
static func _wood_at(w: WorldData, col: Vector2i) -> Wood:
	var foot := [0]
	var wood := Wood.new()
	wood.col = col
	var look := w.trunk_look(col, foot)
	if not look.is_empty():
		wood.rings = look.rings
		wood.grown = Growth.own_scale(col) if look.get("grows", false) else 1.0
		wood.r = minf(TreeLooks.ring_at(wood.rings, 0.0).z * TEXELS_CELL * wood.grown, MOST_R)
	elif Trunks.young_3d.has(w.trees.get(col, -1)) and Growth.young_look(w, col, foot) >= 0:
		wood.r = Trunks.young_3d[w.trees[col]] * Growth.own_scale(col)
	else:
		wood.lines = _lines(w, col, foot)
		if wood.lines.is_empty():
			return null
	wood.foot = foot[0]
	wood.top = foot[0]
	var bits := w.log_col(col.x, col.y)
	while wood.top < 62 and bits & (1 << (wood.top + 1)) != 0:
		wood.top += 1
	return wood


## The stretches (Wood.lines) of the bark of the log or fallen trunk lying from column `col` that lie on the ground, [] for
## no such piece there; its level in `foot`.
static func _lines(w: WorldData, col: Vector2i, foot: Array) -> Array:
	var kind := Growth.piece_look(w, col, foot)
	if kind < 0:
		return []
	var axis: PackedFloat32Array = Trees.SPECIES[w.trees[col]].pictures.pieces[TreeLooks.PIECES[kind]].get("axis",
		PackedFloat32Array())
	var turn := Growth.turn_of(col)
	var mid := Vector2(col) + Vector2(0.5, 0.5)
	var out := []
	# The stretches of the run gone through now: they go on from each other, down to where the bark lifts off or ends.
	var run := []
	for i in range(4, axis.size(), 4):
		var r := (axis[i - 1] + axis[i + 3]) * 0.5
		if (axis[i - 3] + axis[i + 1]) * 0.5 - r > LIFTED:
			_end_run(run)
			run = []
			continue
		var a := (mid + TreeLooks.to_world(Vector2(axis[i - 4], axis[i - 2]), turn)) * TEXELS_CELL
		var b := (mid + TreeLooks.to_world(Vector2(axis[i], axis[i + 2]), turn)) * TEXELS_CELL
		run.append([a, b, r * TEXELS_CELL])
		out.append(run[-1])
	_end_run(run)
	return out


## Gives the stretches of `run` (_lines) the ends of the whole of it.
static func _end_run(run: Array) -> void:
	for l: Array in run:
		l.append(run[0][0])
		l.append(run[-1][1])


## Makes the cells of log of `wood` air in the job's `open` and in its masks, and nothing that casts a shadow in `lean`.
static func _open(job, wood: Wood) -> void:
	var x: int = wood.col.x - job.x0 + PAD
	var z: int = wood.col.y - job.z0 + PAD
	if x < 0 or x >= job.x1 - job.x0 + 2 * PAD or z < 0 or z >= job.z1 - job.z0 + 2 * PAD:
		return
	for y in range(wood.foot, wood.top + 1):
		var i: int = (y + 1) * job.dy + z * job.dz + x
		job.open[i] = AIR
		job.lean[i] = 15
	# The masks reach a column out of the job.
	x += 1 - PAD
	z += 1 - PAD
	var wide: int = job.x1 - job.x0 + 2
	if x >= 0 and x < wide and z >= 0 and z < job.z1 - job.z0 + 2:
		var bits := (2 << wood.top) - (1 << wood.foot)
		job.open_cols[z * wide + x] |= bits
		job.whole_cols[z * wide + x] &= ~bits


## Notes standing `wood`, the last of the job's, for the columns whose nearest point lies within `fade` of its bark.
static func _reach(job, wood: Wood) -> void:
	var at: int = job.woods.size() - 1
	var wide: int = job.x1 - job.x0
	var cx: int = wood.col.x - job.x0
	var cz: int = wood.col.y - job.z0
	var far := wood.r + fade(wood.r)
	var half := TEXELS_CELL * 0.5
	var m := mini(ceili((far + half) / TEXELS_CELL) - 1, REACH)
	var code := _round(0, 0, wood.r)
	for z in range(maxi(cz - m, 0), mini(cz + m + 1, job.z1 - job.z0)):
		var gz := maxf(absi(z - cz) * TEXELS_CELL - half, 0.0)
		var mx := mini(ceili((sqrt(maxf(far * far - gz * gz, 0.0)) + half) / TEXELS_CELL) - 1, REACH)
		for x in range(maxi(cx - mx, 0), mini(cx + mx + 1, wide)):
			_note(job, z * wide + x, at, code + cx - x + 7 * (cz - z))


## Notes lying `wood`, the last of the job's, for the columns its shadow may reach, and the rect of those in `lying` if
## it lies from one of the job's columns.
static func _reach_lying(job, wood: Wood) -> void:
	var at: int = job.woods.size() - 1
	var wide: int = job.x1 - job.x0
	var own := Rect2i(job.x0, job.z0, wide, job.z1 - job.z0)
	if own.has_point(wood.col):
		job.lying[wood.col] = _rect(wood.lines)
	for l: Array in wood.lines:
		var part := _rect([l]).intersection(own)
		for z in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				# No point of a column lies farther than 6 texels from its middle.
				if _line_gap(l, x, z) < fade(l[2]) + 6.0:
					_note(job, (z - job.z0) * wide + x - job.x0, at, LONG)


## Notes wood `at` of the job, its code `code`, for column `j`, once.
static func _note(job, j: int, at: int, code: int) -> void:
	var by: Variant = job.near.get(j)
	if by == null:
		job.near[j] = PackedInt32Array([at, code])
	elif by[-2] != at:
		by.append(at)
		by.append(code)


## The columns the shadow of stretches `lines` (Wood) may reach.
static func _rect(lines: Array) -> Rect2i:
	var a := Vector2(INF, INF)
	var b := -a
	for l: Array in lines:
		var far: float = l[2] + fade(l[2])
		var ring := Vector2(far, far)
		a = a.min(l[0] - ring).min(l[1] - ring)
		b = b.max(l[0] + ring).max(l[1] + ring)
	var from := Vector2i((a / TEXELS_CELL).floor())
	return Rect2i(from, Vector2i((b / TEXELS_CELL).ceil()) - from)


## The columns the shadow of the log or fallen trunk lying in column `col` of `w` may reach, no area for none there.
static func lying_rect(w: WorldData, col: Vector2i) -> Rect2i:
	if not w.tree_pieces.has(col) or not w.trunk_look(col).is_empty():
		return Rect2i()
	var lines := _lines(w, col, [0])
	return Rect2i() if lines.is_empty() else _rect(lines)


## How far (texels) the middle of column x, z lies from stretch `l` (Wood.lines).
static func _line_gap(l: Array, x: int, z: int) -> float:
	var q := (Vector2(x, z) + Vector2(0.5, 0.5)) * TEXELS_CELL
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[0], l[1])) - l[2]


## Marks the tops among the vertices of `buf` from `from` on, the faces of cell x, y, z, with the woods of `by` (a
## column's of `near`) that stand on its level and a player's pillar of logs over it (`pillar`).
static func mark(job, buf: MeshBuffers, from: int, x: int, y: int, z: int, by: PackedInt32Array, pillar: bool) -> void:
	var first := PILLAR_CODE if pillar else 0
	var second := 0
	if by.size() == 2 and by[1] < LONG and job.woods[by[0]].foot == y + 1:
		# One trunk alone, on its foot's level: most tops by a trunk.
		second = first
		first = by[1]
	else:
		var gap := 0.0 if pillar else INF
		var next := INF
		var lying: Wood = null
		for k in range(0, by.size(), 2):
			var wood: Wood = job.woods[by[k]]
			if y + 1 > wood.top or y + 1 < wood.foot and not _goes_down(job, wood, x, y, z):
				continue
			var g := INF
			var code := by[k + 1]
			if code < LONG:
				var r := wood.r
				var dx := wood.col.x - x
				var dz := wood.col.y - z
				if y + 1 > wood.foot and not wood.rings.is_empty():
					r = TreeLooks.ring_at(wood.rings, (y + 1 - wood.foot) / wood.grown).z * TEXELS_CELL * wood.grown
					code = _round(dx, dz, r)
				g = tone_gap(sqrt(dx * dx + dz * dz) * TEXELS_CELL - r, r)
			else:
				for l: Array in wood.lines:
					g = minf(g, tone_gap(_line_gap(l, x, z), l[2]))
			if g < gap:
				second = first
				next = gap
				first = code
				gap = g
				lying = wood if code == LONG else null
			elif g < next:
				second = code
				next = g
		if first == 0:
			return
		if lying != null:
			var long := _long(lying, x, z)
			first = long.x
			second = long.y
		elif second == LONG:
			second = 0
	buf.shift_tops(from, Vector2(first * 2.0 + 0.5, second * 2.0 + 4.5))


## Whether the top of cell x, y, z, lower than the foot of `wood`, is ground going on down from it in a slope: a thick
## trunk's shadow goes on over it; ground at the foot of a step beside the trunk has the step's.
static func _goes_down(job, wood: Wood, x: int, y: int, z: int) -> bool:
	if wood.foot - y - 1 > REACH:
		return false
	var i: int = (y + 1) * job.dy + (z - job.z0 + PAD) * job.dz + PAD + x - job.x0
	if job.sh[i] & 15 != 0:
		return true
	var ox := signi(wood.col.x - x)
	var oz: int = signi(wood.col.y - z) * job.dz
	return (job.sh[i + job.dy + ox] | job.sh[i + job.dy + oz] | job.sh[i + job.dy + ox + oz]) & 15 != 0


## The code of standing wood `r` texels in radius, `dx`, `dz` columns from the top (see the head).
static func _round(dx: int, dz: int, r: float) -> int:
	return 1 + dx + REACH + 7 * (dz + REACH) + 49 * clampi(roundi(r * 4.0), 1, 80)


## The codes of lying `wood` for a top in column x, z, by its stretch nearest the column's middle and the nearer end of
## the run that goes on in: X = LONG + the way toward that end in 64ths of a turn + 64 * how far along it the end lies
## from the middle, half texels + 40 (63: farther than the top), Y = how far beside the middle the axis goes, half
## texels + 64, + 128 * its radius in half texels.
static func _long(wood: Wood, x: int, z: int) -> Vector2i:
	var l: Array = wood.lines[0]
	var best := INF
	for s: Array in wood.lines:
		var g := _line_gap(s, x, z)
		if g < best:
			best = g
			l = s
	var q := (Vector2(x, z) + Vector2(0.5, 0.5)) * TEXELS_CELL
	var a: Vector2 = l[0]
	var b: Vector2 = l[1]
	var on := q.distance_squared_to(l[4]) < q.distance_squared_to(l[3])
	var turn := posmod(roundi((b - a if on else a - b).angle() / TAU * 64.0), 64)
	var way := Vector2.from_angle(turn * TAU / 64.0)
	var along := ((l[4] if on else l[3]) as Vector2 - q).dot(way)
	# By the axis at its point nearest the column's middle: its way is rounded to 64ths.
	var side := (Geometry2D.get_closest_point_to_segment(q, a, b) - q).dot(way.orthogonal())
	return Vector2i(LONG + turn + 64 * clampi(roundi(along * 2.0) + 40, 0, 63),
		clampi(roundi(side * 2.0) + 64, 0, 127) + 128 * clampi(roundi(float(l[2]) * 2.0), 0, 31))
