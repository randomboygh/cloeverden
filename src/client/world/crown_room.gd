extends RefCounted
## Crowns make room for each other (decision 455): where the crowns of two trees would stand in one another, each is
## drawn in as far as the plane between them, so neither's leaves and boughs come out of the other. Only the drawing
## changes (TreeVolumes._lay): the crown's cells, its shade for the plants and its trunk are as they were.
##
## A crown's round is cut into SECTORS (a power of two) by BANDS of height (`room_of`, of its rings: TreeVolumes._rings). For a tree with
## crowned neighbours `limits` works out how far from its trunk it may reach in each of them, and `press` moves what
## stands farther in to there: a leaf clump or a bunch whole, a frond shortened, wood corner by corner. What lies in a
## sector of a band is listed once a look (`_cells`), so a tree pays only for what is moved.

const SECTORS := 16
const BANDS := 6
## Sectors to a radian.
const TURN := SECTORS / TAU
## How far apart (world units) two crowns are kept, each half of it back from the plane between them: a clump's or a
## frond's own leaves reach on past its place.
const GAP := 0.5
## A crown keeps at least this share of its own reach on every side, however near the next trunk.
const LEAST := 0.35
## How much more room a wider crown takes from a narrower one: the root of how many times it is wider, this at most.
const WIDER := 2.0
## A frond is never shorter than this share of its length.
const FROND_LEAST := 0.3
## No crown reaches farther than this from its trunk (cells): the trees looked at round one.
const REACH := 10
## The kinds of quads (CUSTOM0.x % 8, tree_volume.gdshader) moved whole (a clump, a willow's bunch), a frond, a palm's leaf.
const CLUMP := 0
const FROND := 1
const BUNCH := 6
const PALM := 7
const TEXELS := 16.0


## What look `lk` needs to make room, kept in it: {low, step: its bands' bottom and height (world units, as the look is
## drawn), r: its reach in each, most: the largest}; {} for a look with no crown. `rings` are its crown's.
static func room_of(lk: Dictionary, rings: PackedFloat32Array) -> Dictionary:
	if lk.has("room"):
		return lk.room
	var out := {}
	if rings.size() > 2:
		var r := PackedFloat32Array()
		r.resize(BANDS)
		var n := rings.size() - 2
		for i in n:
			var b := mini(i * BANDS / n, BANDS - 1)
			r[b] = maxf(r[b], rings[i + 2])
		# A crown lower than BANDS rings leaves bands between them empty.
		for b in range(1, BANDS):
			if r[b] <= 0.0:
				r[b] = r[b - 1]
		var most := 0.0
		for v in r:
			most = maxf(most, v)
		var palm := false
		var custom: PackedFloat32Array = lk.parts[0].custom
		for q in int(lk.parts[0].quads):
			palm = palm or int(custom[q * 16]) & 7 == PALM
		out = {"low": rings[0], "step": n * rings[1] / BANDS, "r": r, "most": most, "palm": palm}
	lk.room = out
	return out


## How far (world units, as its look is drawn) the crown `me` may reach where others stand in its way: pairs of a sector of
## a band (band x SECTORS + sector) and the reach there; empty when nothing does. `me` and each of `near`: [trunk (Vector2), foot's height, times its own
## height, room_of]; `turned`: the way the tree is turned.
static func limits(me: Array, near: Array, turned: Basis) -> PackedFloat32Array:
	# The nearest reach of each cell so far, and the cells met.
	var reach := PackedFloat32Array()
	var met := PackedInt32Array()
	var mine: Dictionary = me[3]
	if mine.palm:
		return PackedFloat32Array()
	reach.resize(BANDS * SECTORS)
	var own: float = me[2]
	var back := turned.inverse()
	for o: Array in near:
		var way: Vector2 = o[0] - me[0]
		var apart := way.length()
		var theirs: Dictionary = o[3]
		if apart < 0.01 or apart >= mine.most * own + theirs.most * o[2]:
			continue
		var w3 := back * Vector3(way.x, 0.0, way.y)
		var at := atan2(w3.z, w3.x) * TURN
		var weight := clampf(sqrt(theirs.most * o[2] / (mine.most * own)), 1.0 / WIDER, WIDER)
		for b in BANDS:
			var y: float = me[1] + (mine.low + (b + 0.5) * mine.step) * own
			var i := floori(((y - o[1]) / o[2] - theirs.low) / theirs.step)
			if i < 0 or i >= BANDS:
				continue
			var ri: float = mine.r[b] * own
			var rj: float = theirs.r[i] * o[2]
			if ri + rj <= apart or ri <= 0.0:
				continue
			# The plane between them, as the two reach there.
			var plane := maxf(apart * ri / (ri + rj * weight) - GAP * 0.5, ri * LEAST)
			if plane >= ri:
				continue
			# Only as far round as the plane cuts into its reach.
			var wide := acos(plane / ri) * TURN
			plane /= own
			var row := b * SECTORS
			for k in range(ceili(at - wide), floori(at + wide) + 1):
				var c := row + (k & SECTORS - 1)
				var to := plane / cos((k - at) / TURN)
				if reach[c] == 0.0:
					met.append(c)
					reach[c] = to
				elif to < reach[c]:
					reach[c] = to
	var out := PackedFloat32Array()
	for c in met:
		out.append(c)
		out.append(reach[c])
	return out


## Moves what of `part` of a look (its room_of `room`) stands past `limit` (limits) in `pos` and `custom`, where the
## part's corners begin at `from`, round the trunk at `foot`; `frond`: a frond's length (px).
static func press(part: Dictionary, room: Dictionary, limit: PackedFloat32Array, pos: PackedVector3Array,
		custom: PackedFloat32Array, from: int, foot: Vector2, frond: float) -> void:
	if not part.has("room_cells"):
		part.room_cells = _cells(part, room, frond)
	var starts: PackedInt32Array = part.room_cells[0]
	var items: PackedInt32Array = part.room_cells[1]
	var far: PackedFloat32Array = part.room_cells[2]
	for l in range(0, limit.size(), 2):
		var c := int(limit[l])
		var most := limit[l + 1]
		# The farthest of a cell come first.
		for j in range(starts[c], starts[c + 1]):
			if far[j] <= most:
				break
			var s := most / far[j]
			var i := from + (items[j] >> 2)
			var how := items[j] & 3
			if how == 2:
				var v := custom[i * 4 + 1] * maxf(s, FROND_LEAST)
				for k in 4:
					custom[(i + k) * 4 + 1] = v
				continue
			var p := pos[i]
			p.x = foot.x + (p.x - foot.x) * s
			p.z = foot.y + (p.z - foot.y) * s
			pos[i] = p
			if how == 1:
				pos[i + 1] = p
				pos[i + 2] = p
				pos[i + 3] = p


## What of `part` lies in each sector of each band: [where each's begins, its corners x 4 + how it moves (0 a corner, 1 a
## quad whole, 2 a frond shortened), how far out they are, the farthest first].
static func _cells(part: Dictionary, room: Dictionary, frond: float) -> Array:
	var pos: PackedVector3Array = part.pos
	var nrm: PackedVector3Array = part.nrm
	var custom: PackedFloat32Array = part.custom
	var lists := []
	lists.resize(SECTORS * BANDS)
	for q in int(part.quads):
		var i := q * 4
		var word := int(custom[i * 4])
		var kind := word & 7
		if kind == CLUMP or kind == BUNCH:
			_put(lists, room, pos[i], i * 4 + 1)
		elif kind == FROND:
			# A pine's tuft (its bits' 4) stands on a bough's end and moves with it; any other frond reaches out from the trunk.
			if (word >> 3) & 4 != 0:
				_put(lists, room, pos[i], i * 4 + 1)
			else:
				_put(lists, room, pos[i] + nrm[i].normalized() * (frond * custom[i * 4 + 1] / TEXELS), i * 4 + 2)
		else:
			for k in 4:
				_put(lists, room, pos[i + k], (i + k) * 4)
	var starts := PackedInt32Array()
	var items := PackedInt32Array()
	var far := PackedFloat32Array()
	for l: Variant in lists:
		starts.append(items.size())
		if l == null:
			continue
		(l as Array).sort()
		for v: Vector2 in l:
			items.append(int(v.y))
			far.append(-v.x)
	starts.append(items.size())
	return [starts, items, far]


static func _put(lists: Array, room: Dictionary, p: Vector3, item: int) -> void:
	var r := Vector2(p.x, p.z).length()
	# What is nearer than any limit never moves.
	if r <= room.most * LEAST * 0.5:
		return
	var band := clampi(floori((p.y - room.low) / room.step), 0, BANDS - 1)
	var c := band * SECTORS + (roundi(atan2(p.z, p.x) * TURN) & SECTORS - 1)
	if lists[c] == null:
		lists[c] = []
	lists[c].append(Vector2(-r, item))
