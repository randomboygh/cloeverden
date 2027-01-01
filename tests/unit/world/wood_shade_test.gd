extends "res://tests/unit/test_case.gd"
## The contact shadow round the wood that draws a body of its own (WoodShade): the marks the ground's tops carry, read
## as world.gdshader reads them (wood_gap), against the bark as it stands or lies there, texel by texel.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const WoodShade := preload("res://src/client/world/wood_shade.gd")
const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")

## The test's ground, columns each way: flat, its top at level 1.
const SIDE := 48
const TEXELS := 8
const MID := Vector2(0.5, 0.5)


func run() -> void:
	_test_trunks()
	_test_young()
	_test_two()
	_test_lying()
	_test_reach()
	_test_fade()
	_test_pillar()
	_test_bank()
	_test_not_marked()


## Flat natural ground of grass.
func _ground() -> WorldData:
	var w := WorldData.new(24, Vector2i(SIDE, SIDE))
	for z in SIDE:
		for x in SIDE:
			w.set_cell(x, 0, z, Mat.GRASS)
			w.set_natural(x, 0, z, true)
	return w


func _job(w: WorldData) -> ChunkMesher.Job:
	var job := ChunkMesher.start(w, 0, 0, SIDE)
	while not ChunkMesher.step(job, 1 << 20):
		pass
	return job


## The marks of the job's tops at `level`: column -> its two codes (Vector2i).
func _marks(job: ChunkMesher.Job, level := 1.0) -> Dictionary:
	var out := {}
	var b = job.solid
	for v in b.verts.size():
		if b.normals[v].y > 0.5 and b.uvs[v].y > 3.0 and absf(b.verts[v].y - level) < 0.01:
			var k := Vector2i((b.uvs[v] * 0.5).floor())
			var uv: Vector2 = b.uvs[v] - Vector2(k) * 2.0 - MID
			var col := Vector2i((Vector2(b.verts[v].x, b.verts[v].z) - uv).round())
			if out.get(col, k) != k:
				_check(false, "top %s carries two marks" % col)
			out[col] = k
	return out


## Texels from point `p` (texels from the corner of a top) to the wood of the top's codes `k`: wood_gap of
## world.gdshader before wood_tone_gap.
func _gap(k: Vector2i, p: Vector2) -> float:
	if k.x < WoodShade.LONG:
		return minf(_round_gap(k.x, p), _round_gap(k.y - 2, p))
	var kx := k.x - WoodShade.LONG
	var ky := k.y - 2
	var way := Vector2.from_angle((kx % 64) * TAU / 64.0)
	var q := p - MID * TEXELS
	var along := -1000.0 if kx / 64 == 63 else q.dot(way) - (kx / 64 - 40) * 0.5
	var side := absf(q.dot(Vector2(way.y, -way.x)) - (ky % 128 - 64) * 0.5) - ky / 128 * 0.5
	return Vector2(maxf(along, 0.0), maxf(side, 0.0)).length()


func _round_gap(k: int, p: Vector2) -> float:
	if k == 0:
		return INF
	var q := p - (Vector2((k - 1) % 7, (k - 1) / 7 % 7) - Vector2(2.5, 2.5)) * TEXELS
	var r := (k - 1) / 49
	return (q.abs() - Vector2(3, 3)).max(Vector2.ZERO).length() if r == 0 else q.length() - r * 0.25


## How the marks tell the gap to the bark, `truth` (of a point, texels from the world's corner), of wood whose shadow goes
## `fade` texels out (WoodShade.fade): [texels nearer than that on tops with no mark, the most a marked top's texel is off where either gap is in the shadow, how many].
func _errors(marks: Dictionary, truth: Callable, fade: float) -> Array:
	var missing := 0
	var off := 0.0
	var seen := 0
	for z in SIDE:
		for x in SIDE:
			var at := Vector2(x, z) * TEXELS
			if not marks.has(Vector2i(x, z)) and truth.call(at + MID * TEXELS) > fade + 6.0:
				continue
			for i in TEXELS * TEXELS:
				var p := Vector2(i % TEXELS, i / TEXELS) + MID
				var want: float = maxf(truth.call(at + p), 0.0)
				if not marks.has(Vector2i(x, z)):
					missing += int(want < fade)
					continue
				var got := maxf(_gap(marks[Vector2i(x, z)], p), 0.0)
				if minf(got, want) < fade:
					seen += 1
					off = maxf(off, absf(got - want))
	return [missing, off, seen]


## The gap to a round trunk `r` texels thick in column `col`.
func _to_trunk(col: Vector2i, r: float) -> Callable:
	return func(p: Vector2) -> float: return p.distance_to((Vector2(col) + MID) * TEXELS) - r


## A tree of species `kind` and look size `size` (0 thin .. 2 thick) in the middle of `w`: its column.
func _tree(w: WorldData, kind: int, size: int) -> Vector2i:
	var s: Dictionary = Trees.SPECIES[kind]
	for i in 64:
		var col := Vector2i(17 + i % 8 * 2, 17 + i / 8 * 2)
		if Growth.look_index(s, col, 1.0) / int(s.pictures.get("variants", TreeLooks.VARIANTS)) == size:
			Growth.place(w, col.x, 1, col.y, kind)
			return col
	return Vector2i.ZERO


## Grown trees thin to thick, and the stumps they leave: the shadow goes by the bark, not by the trunk's cell, and no
## top takes the cell for a wall.
func _test_trunks() -> void:
	for size in 3:
		var w := _ground()
		var col := _tree(w, Trees.index("plants:birch"), size)
		for stump in 2:
			if stump == 1:
				Felling.fell(w, Vector3i(col.x, 1, col.y), Vector2(1, 0))
			var what := "a birch of size %d%s" % [size, "'s stump" if stump == 1 else ""]
			var look := w.trunk_look(col)
			_check(not look.is_empty(), "%s stands there" % what)
			if look.is_empty():
				continue
			var r: float = TreeLooks.ring_at(look.rings, 0.0).z * TEXELS * Growth.own_scale(col)
			var job := _job(w)
			var e := _errors(_marks(job), _to_trunk(col, r), WoodShade.fade(r))
			_check(e[0] == 0 and e[1] < 0.2 and e[2] > 60,
				"%s, %.1f texels thick: the ground's shadow starts at its bark (%d texels bare, off by %.2f)" % [what, r, e[0], e[1]])
			_check(_walls(job) == 0, "%s: its cell casts no shadow of a wall" % what)


## The tops of the ground of `job`, off its rim, shaded or outlined along an edge or a corner.
func _walls(job: ChunkMesher.Job) -> int:
	var n := 0
	for v in range(0, job.solid.verts.size(), 4):
		var p: Vector3 = job.solid.verts[v]
		if job.solid.normals[v].y > 0.5 and p.y == 1.0 and p.x > 1.5 and p.z > 1.5 and p.x < SIDE - 1.5 and p.z < SIDE - 1.5:
			# The edges, and the code of the corners in the colour's blue (MeshFaces.shaded).
			n += int(int(roundf(job.solid.uv2s[v].x)) / 64 != 0 or job.solid.colors[v].b < 1.0)
	return n


## A young tree drawn in 3D: by its stem's thickness (Trunks.young_3d), grown as the tree's own height is.
func _test_young() -> void:
	var kind := Trees.index("plants:oak")
	var had: Variant = Trunks.young_3d.get(kind)
	Trunks.young_3d[kind] = 2.4
	var w := _ground()
	var col := Vector2i(21, 23)
	w.set_field(Vector3i(col.x, 0, col.y), ["plants:oak_sapling", 0.0, 1.0, "plants:oak"])
	Growth.place_young(w, col.x, 1, col.y, kind)
	var r := 2.4 * Growth.own_scale(col)
	var e := _errors(_marks(_job(w)), _to_trunk(col, r), WoodShade.fade(r))
	_check(e[0] == 0 and e[1] < 0.2 and e[2] > 60, "a young oak's shadow starts at its stem (%d bare, off by %.2f)" % [e[0], e[1]])
	Trunks.young_3d.erase(kind)
	_check(_marks(_job(w)).is_empty(), "a young tree drawn by its cells is a wall as before")
	if had != null:
		Trunks.young_3d[kind] = had


## Two trunks two columns apart: the tops between them count from the nearer one at each texel.
func _test_two() -> void:
	var w := _ground()
	var kind := Trees.index("plants:pine")
	var cols: Array[Vector2i] = [Vector2i(21, 21), Vector2i(23, 21)]
	var r := []
	for col in cols:
		w.add_tree(col.x, col.y, kind)
		w.set_cell(col.x, 1, col.y, Mat.LOG)
		r.append(TreeLooks.ring_at(w.trunk_look(col).rings, 0.0).z * TEXELS * Growth.own_scale(col))
	var a := _to_trunk(cols[0], r[0])
	var b := _to_trunk(cols[1], r[1])
	var e := _errors(_marks(_job(w)), func(p: Vector2) -> float: return minf(a.call(p), b.call(p)),
		WoodShade.fade(minf(r[0], r[1])))
	_check(e[0] == 0 and e[1] < 0.2, "two stumps side by side shade the ground between them together (%d bare, off by %.2f)" % [e[0], e[1]])


## Logs and fallen trunks: along the bark that lies on the ground, round its cut ends; they are told to the edits
## (Job.lying) with all the columns they shade.
func _test_lying() -> void:
	for id in ["plants:birch", "plants:oak"]:
		for piece in [Growth.PIECE_LOG, Growth.PIECE_FALLEN]:
			var w := _ground()
			var col := Vector2i(23, 25)
			Growth.place_piece(w, col.x, 1, col.y, Trees.index(id), piece)
			var job := _job(w)
			var marks := _marks(job)
			var lines: Array = job.woods[0].lines if job.woods.size() == 1 else []
			var what := "%s's %s" % [id, TreeLooks.PIECES[piece]]
			_check(not lines.is_empty(), "%s lies on the ground" % what)
			var e := _errors(marks, _to_lines.bind(lines),
				WoodShade.fade(lines.reduce(func(least: float, l: Array) -> float: return minf(least, l[2]), INF)))
			_check(e[0] == 0 and e[1] < 1.5 and e[2] > 300,
				"%s: the shadow goes along its bark (%d bare, off by %.2f, %d texels)" % [what, e[0], e[1], e[2]])
			var rect: Rect2i = job.lying.get(col, Rect2i())
			var inside := rect == WoodShade.lying_rect(w, col)
			for m: Vector2i in marks:
				inside = inside and rect.has_point(m)
			_check(rect.has_area() and inside, "%s: the edits know the ground it shades (%s)" % [what, rect])


## The gap from `p` to stretches `lines` (WoodShade.Wood) with flat ends.
func _to_lines(p: Vector2, lines: Array) -> float:
	var best := INF
	for l: Array in lines:
		var way: Vector2 = (l[1] - l[0]).normalized()
		var along := maxf((l[0] - p).dot(way), (p - l[1]).dot(way))
		var side: float = absf((p - l[0]).cross(way)) - l[2]
		best = minf(best, Vector2(maxf(along, 0.0), maxf(side, 0.0)).length())
	return best


## A thicker trunk's shadow is wider and darker than a thinner one's, and each ends as a wall's does.
func _test_fade() -> void:
	_check(WoodShade.fade(1.4) < 3.5 and WoodShade.fade(8.0) > 6.5 and WoodShade.fade(17.0) == WoodShade.OUT,
		"a twig's shadow is a narrow rim, the thickest trunk's the widest")
	for r: float in [1.4, 3.0, 8.0, 17.0]:
		_check(is_equal_approx(WoodShade.tone_gap(WoodShade.fade(r), r), WoodShade.WALL), "the shadow round %.1f texels runs out" % r)
	_check(WoodShade.tone_gap(0.0, 1.4) > 1.5 and WoodShade.tone_gap(0.0, 8.0) == 0.0,
		"a twig's shadow is pale at its bark, a thick trunk's as dark as a wall's")


## No trunk's shadow goes farther than the columns looked at for it (REACH, LYING_REACH), whichever way it lies, and a
## fallen one's reaches no chunk past the ones beside (WorldData.snapshot).
func _test_reach() -> void:
	var out := 0.0
	var lying := 0.0
	for s: Dictionary in Trees.SPECIES:
		var p: Dictionary = s.pictures
		for l: Dictionary in Array(p.get("looks", [])) + Array(p.get("stumps", [])):
			out = maxf(out, TreeLooks.ring_at(l.rings, 0.0).z * TEXELS * (1.0 + Growth.OWN_SPREAD))
		for piece in [Growth.PIECE_LOG, Growth.PIECE_FALLEN]:
			var axis: PackedFloat32Array = p.get("pieces", {}).get(TreeLooks.PIECES[piece], {}).get("axis", PackedFloat32Array())
			for i in range(0, axis.size(), 4):
				lying = maxf(lying, (Vector2(axis[i], axis[i + 2]).length() + axis[i + 3]) * TEXELS + WoodShade.fade(axis[i + 3] * TEXELS))
	out = minf(out, WoodShade.MOST_R)
	_check(out > 10.0 and ceili((out + WoodShade.OUT + 4.0) / TEXELS) - 1 <= WoodShade.REACH,
		"the thickest trunk (%.1f texels) shades no column past REACH" % out)
	_check(lying > 40.0 and ceili((lying + 4.0) / TEXELS) - 1 <= WoodShade.LYING_REACH,
		"the longest fallen trunk (its shadow %.1f texels out) shades no column past LYING_REACH" % lying)
	_check(WoodShade.LYING_REACH < WorldData.CHUNK, "a fallen trunk shades the chunks beside its own at most")


## A pillar of logs a player set up: a texel narrower than its cell all round, so the ground under it is shaded from
## its sides; the tops beside it have its cell for a wall.
func _test_pillar() -> void:
	var w := _ground()
	w.set_cell(20, 1, 20, Mat.LOG)
	w.set_cell(20, 2, 20, Mat.LOG)
	var job := _job(w)
	var marks := _marks(job)
	_check(marks.keys() == [Vector2i(20, 20)] and _gap(marks[Vector2i(20, 20)], Vector2(0.5, 4.5)) == 0.5
		and _gap(marks[Vector2i(20, 20)], Vector2(4.5, 4.5)) == 0.0, "the ground under a pillar of logs is shaded from its sides (%s)" % marks)
	_check(_walls(job) == 8, "the eight tops round the pillar have it for a wall (%d)" % _walls(job))
	# Beside a tree the pillar's own ground is still its own.
	w.add_tree(21, 21, Trees.index("plants:birch"))
	w.set_cell(21, 1, 21, Mat.LOG)
	var both: Vector2i = _marks(_job(w)).get(Vector2i(20, 20), Vector2i.ZERO)
	_check(both.x > WoodShade.PILLAR_CODE and both.y - 2 == WoodShade.PILLAR_CODE, "beside a stump it has both (%s)" % both)


## Ground a level up beside a tree has the shadow of the trunk as thick as it is there; ground at the foot of a step has
## the step's alone; the bank's side beside the thin trunk is not outlined by it.
func _test_bank() -> void:
	var w := _ground()
	for z in SIDE:
		for x in range(24, SIDE):
			w.set_cell(x, 1, z, Mat.GRASS)
	var kind := Trees.index("plants:birch")
	var col := Vector2i(23, 23)
	Growth.place(w, col.x, 1, col.y, kind, 0.6)
	var look := w.trunk_look(col)
	var grown := Growth.own_scale(col)
	var marks := _marks(_job(w), 2.0)
	_check(marks.has(Vector2i(24, 23)), "the bank's top beside a tree is shaded by its trunk (%s)" % marks)
	var r: float = TreeLooks.ring_at(look.rings, 1.0 / grown).z * TEXELS * grown
	if marks.has(Vector2i(24, 23)):
		_check(absf(_gap(marks[Vector2i(24, 23)], Vector2(0.5, 4.5)) - (Vector2(4.5, 0.5).length() - r)) < 0.2,
			"as thick as the trunk is at its height")
	# A tree on the bank, the ground at the bank's foot.
	w = _ground()
	for z in SIDE:
		for x in range(24, SIDE):
			w.set_cell(x, 1, z, Mat.GRASS)
	Growth.place(w, 25, 2, 23, kind, 0.6)
	_check(_marks(_job(w)).is_empty(), "a tree on a bank casts no shadow at the bank's foot")


## What is no ground carries no mark: a voxel model or a block's face with no texture would be drawn as a snowdrift
## (world.gdshader is_drift), the cut end of a log in its cells loses its rings.
func _test_not_marked() -> void:
	var w := _ground()
	var kind := Trees.index("plants:birch")
	w.add_tree(21, 21, kind)
	w.set_cell(21, 1, 21, Mat.LOG)
	# A log of a player's by the stump, its cut end up.
	w.set_cell(22, 1, 21, Mat.LOG)
	var job := _job(w)
	var fine := true
	for v in job.solid.verts.size():
		if job.solid.uvs[v].y > 3.0:
			fine = fine and job.solid.verts[v].y < 1.01 and int(roundf(job.solid.uv2s[v].x)) % 64 != ChunkMesher.NO_MATERIAL
	_check(fine, "only the ground's tops are marked, not a log's end")
