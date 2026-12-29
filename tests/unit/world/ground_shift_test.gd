extends "res://tests/unit/test_case.gd"
## The smooth outlines of the ground (OutlineShift works them out, GroundShift holds them for the shaders and the code):
## a slanting shore runs straighter, level ground and what people build stay as the cells lie, no long quad of the mesh
## lies along corners that move, an edit changes only the ground round it, and two chunks draw the corners between them alike.

const GroundShift := preload("res://src/client/common/ground_shift.gd")
const OutlineShift := preload("res://src/client/world/outline_shift.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")

const N := GroundShift.N
## The chunk looked at: the middle one of three by three.
const AT := 16
const KEY := Vector2i(1, 1)
const HIGH := 6


func run() -> void:
	var was := GroundShift.strength
	RoofMap.new().prepare()
	GroundShift.held = Callable()
	GroundShift.set_strength(2)
	_test_level()
	_test_shore()
	_test_built()
	_test_edits()
	_test_rows()
	_test_way()
	_test_things()
	_test_edges()
	GroundShift.strength = was
	GroundShift.prepare(RoofMap.tints())


## Natural ground 48 by 48 columns, 3 levels high and HIGH where `high` says so of (x, z).
func _steps(high: Callable) -> WorldData:
	var w := WorldData.new(12, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in HIGH if high.call(x, z) else 3:
				w.set_cell(x, y, z, Mat.STONE)
	for key: Vector2i in w.chunks:
		(w.chunks[key] as WorldData.Chunk).natural.fill(WorldData.WILD)
	w.rebuild_columns()
	w.refresh_shapes()
	return w


## A shore a column aside every three rows.
func _slant() -> WorldData:
	return _steps(func(x: int, z: int) -> bool: return x * 3 > z + 48)


static func _move(rec: PackedByteArray, x: int, z: int) -> Vector2:
	var i := (z * N + x) * GroundShift.BYTES
	return Vector2(rec[i] - 128, rec[i + 1] - 128) / GroundShift.STEPS


func _test_level() -> void:
	_check(OutlineShift.of_chunk(_steps(func(_x: int, _z: int) -> bool: return false), AT, AT).is_empty(), "level ground is not moved")
	_check(OutlineShift.of_chunk(_steps(func(x: int, _z: int) -> bool: return x < 2), AT, AT).is_empty(),
		"nor is ground far from an outline")


func _test_shore() -> void:
	var rec := OutlineShift.of_chunk(_slant(), AT, AT)
	_check(not rec.is_empty(), "a slanting shore is moved")
	if rec.is_empty():
		return
	# How far the shore's corners lie from the straight line it is a stair of, before and after.
	var most := 0.0
	var n := Vector2(3.0, -1.0).normalized()
	var lie: Array[float] = []
	var lay: Array[float] = []
	for z in range(1, 16):
		for x in range(0, N):
			var gx := AT + x
			var gz := AT + z
			var hs := [(gx - 1) * 3 > gz - 1 + 48, gx * 3 > gz - 1 + 48, (gx - 1) * 3 > gz + 48, gx * 3 > gz + 48]
			most = maxf(most, _move(rec, x, z).length())
			if hs.count(true) in [0, 4]:
				continue
			lay.append(n.dot(Vector2(gx, gz)))
			lie.append(n.dot(Vector2(gx, gz) + _move(rec, x, z)))
	var before: float = lay.max() - lay.min()
	var after: float = lie.max() - lie.min()
	_check(after < before * 0.5, "its corners lie near one line (%.2f cells wide before, %.2f after)" % [before, after])
	_check(most > 0.1 and most < OutlineShift.MOST + 0.01, "no corner goes farther than MOST (%.2f)" % most)


func _test_built() -> void:
	var w := _slant()
	var c := Vector3i(AT + 6, 3, AT + 6)
	while w.get_cell(c.x + 1, c.y, c.z) == Mat.AIR:
		c.x += 1
	w.set_cell(c.x, c.y, c.z, Mat.STONE)
	w.refresh_shapes()
	var rec := OutlineShift.of_chunk(w, AT, AT)
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		_check(_move(rec, c.x - AT + o.x, c.z - AT + o.y) == Vector2.ZERO, "the corner %s of a built block stands" % o)
	_check(rec.count(128) < rec.size() * 4 / 6, "the shore far from it is smooth still")


## The job of the chunk built whole, its outlines smooth.
func _built(w: WorldData) -> ChunkMesher.Job:
	var job := ChunkMesher.start(w, AT, AT, 16)
	ChunkMesher.smoothen(job)
	while not ChunkMesher.step(job, 1 << 30):
		pass
	return job


func _edited(w: WorldData, was: ChunkMesher.Job, c: Vector3i, m: int) -> ChunkMesher.Job:
	w.set_cell(c.x, c.y, c.z, m)
	w.refresh_shapes()
	var rect := ChunkMesher.around(w, c).intersection(Rect2i(AT, AT, 16, 16))
	var part := ChunkMesher.start_rect(w, rect.position.x, rect.position.y, rect.end.x, rect.end.y, true)
	ChunkMesher.smoothen(part, was)
	while not ChunkMesher.step(part, 1 << 30):
		pass
	return ChunkMesher.patch(was, part)


func _test_edits() -> void:
	var w := _slant()
	var first := _built(w)
	var c := Vector3i(AT + 6, 3, AT + 6)
	while w.get_cell(c.x + 1, c.y, c.z) == Mat.AIR:
		c.x += 1
	var put := _edited(w, first, c, Mat.STONE)
	_check(_move(put.shift, c.x - AT, c.z - AT) == Vector2.ZERO and _move(put.shift, c.x + 1 - AT, c.z + 1 - AT) == Vector2.ZERO,
		"a block put down holds its corners")
	_check(put.shift.slice(0, N * 6) == first.shift.slice(0, N * 6), "the ground far from the edit lies as it lay")
	_check(_long_quads_lie(put), "no long quad bends after an edit")
	# (One by the shore's own wall cannot be told from a hole dug into it; two columns off it stands apart.)
	w = _slant()
	var off := _edited(w, first, c - Vector3i(2, 0, 0), Mat.STONE)
	_check(off.shift != first.shift, "a block two columns off the shore holds the ground too")
	_check(_edited(w, off, c - Vector3i(2, 0, 0), Mat.AIR).shift == first.shift, "and lets go of it")
	w = _slant()
	# A pit dug beside the shore keeps its square corners.
	var pit := _edited(w, first, Vector3i(c.x - 1, 2, c.z), Mat.AIR)
	_check(_move(pit.shift, c.x - 1 - AT, c.z - AT) == Vector2.ZERO and _move(pit.shift, c.x - AT, c.z + 1 - AT) == Vector2.ZERO,
		"a pit keeps its corners")


## Whether every corner of the columns along the tops of `job` drawn as one long quad lies still.
func _long_quads_lie(job: ChunkMesher.Job) -> bool:
	var v := job.solid.verts
	for i in range(0, job.solid.indices.size(), 6):
		var a := v[job.solid.indices[i]]
		var b := v[job.solid.indices[i + 1]]
		var c := v[job.solid.indices[i + 2]]
		var box := AABB(a, Vector3.ZERO).expand(b).expand(c)
		if job.solid.normals[job.solid.indices[i]].y < 0.99 or box.size.x < 1.5:
			continue
		for x in range(int(box.position.x), int(box.end.x)):
			if GroundShift.cell_moves(job.shift, x - AT, int(box.position.z) - AT):
				return false
	return true


func _test_rows() -> void:
	var w := _slant()
	var job := _built(w)
	_check(_long_quads_lie(job), "no long quad lies along corners that move")
	var plain := ChunkMesher.start(w, AT, AT, 16)
	while not ChunkMesher.step(plain, 1 << 30):
		pass
	_check(plain.shift.is_empty() and plain.solid.verts.size() < job.solid.verts.size(), "without the setting the rows are whole")


func _test_way() -> void:
	var w := _slant()
	var rec := OutlineShift.of_chunk(w, AT, AT)
	GroundShift.set_chunk(KEY, rec)
	var most := 0.0
	var worst := 0
	for z in range(4, 60):
		for x in range(4, 60):
			var p := Vector3((AT + x / 4.0) * 0.5, 1.5, (AT + z / 4.0) * 0.5)
			var way := GroundShift.way(p)
			worst += int((GroundShift.undone(p + way) - p).length() > 0.04)
			most = maxf(most, way.length())
	_check(most > 0.05, "what stands by the shore is drawn with it")
	_check(worst < 31, "a finger's place finds the cell drawn there (%d of 3136 off)" % worst)
	var corner := Vector3(AT + 5, 3, AT + 5) * 0.5
	_check((GroundShift.way(corner) / 0.5 - Vector3(_move(rec, 5, 5).x, 0.0, _move(rec, 5, 5).y)).length() < 0.01
		or rec[(5 * N + 5) * 6 + 4] < 3, "at a corner it is the corner's own move")
	_check(GroundShift.way(Vector3(AT + 5, 0, AT + 5) * 0.5) == Vector3.ZERO, "deep under the ground nothing moves")
	GroundShift.set_strength(0)
	_check(GroundShift.way(corner) == Vector3.ZERO, "switched off nothing moves")
	_check(GroundShift.set_strength(1) and not GroundShift.set_strength(2), "only switching it on asks for the chunks anew")


func _test_things() -> void:
	GroundShift.set_chunk(KEY, OutlineShift.of_chunk(_slant(), AT, AT))
	var spot := Vector2i.ZERO
	for x in range(AT + 1, AT + 15):
		if GroundShift.way(Vector3(x, 3, AT + 8) * 0.5).length() > 0.05:
			spot = Vector2i(x, AT + 8)
	_check(spot != Vector2i.ZERO, "a moved corner is there")
	var things: Array = [Rect2i(spot, Vector2i.ONE)]
	GroundShift.held = func(_lo: Vector2i, _hi: Vector2i) -> Array: return things
	GroundShift.thing_changed(things[0])
	var on := Vector3(spot.x + 0.5, 3, spot.y + 0.5) * 0.5
	_check(GroundShift.way(on) == Vector3.ZERO, "under a thing set down the ground lies straight")
	var gone: Rect2i = things.pop_back()
	GroundShift.thing_changed(gone)
	_check(GroundShift.way(on).length() > 0.01, "and moves again once it is taken away")
	GroundShift.held = Callable()
	GroundShift.forget(KEY)
	_check(GroundShift.way(on) == Vector3.ZERO, "a chunk let go of is forgotten")


## Two chunks beside each other whose records differ along their edge (one built before the other's slopes were known, or
## before an edit): both draw the stiller corners, whichever came last. Else a crack shows between them.
func _test_edges() -> void:
	GroundShift.held = Callable()
	var rec := OutlineShift.of_chunk(_steps(func(x: int, z: int) -> bool: return x * 3 > z + 72), AT, AT)
	var row := -1
	for z in range(1, 16):
		if _move(rec, 16, z).length() > 0.05:
			row = z
	_check(row > 0, "a corner on the edge moves")
	var by := KEY + Vector2i(1, 0)
	var edge := Vector3(AT + 16, 5, AT + row) * 0.5
	var beside := edge + Vector3(0.001, 0.0, 0.0)
	GroundShift.set_chunk(KEY, rec)
	_check(GroundShift.way(edge - Vector3(0.001, 0.0, 0.0)).length() > 0.01, "alone the chunk draws it moved")
	for last: Vector2i in [by, KEY]:
		GroundShift.forget(KEY)
		GroundShift.forget(by)
		var recs := {KEY: rec, by: PackedByteArray()}
		GroundShift.set_chunk(KEY if last == by else by, recs[KEY if last == by else by])
		GroundShift.set_chunk(last, recs[last])
		_check(_map_at(AT + 16, AT + row) == GroundShift.NONE, "by a chunk with level rows it stands (%s last)" % last)
		_check(GroundShift.way(edge - Vector3(0.001, 0.0, 0.0)).length() < 0.01, "for what stands on it too")
	# Both move it, one less.
	var less := PackedByteArray()
	less.resize(rec.size())
	less.fill(128)
	var i := (row * N) * GroundShift.BYTES
	for b in 4:
		less[i + b] = 130
	less[i + 4] = 0
	less[i + 5] = 0
	GroundShift.set_chunk(by, less)
	_check(_map_at(AT + 16, AT + row) == less.decode_u32(i), "of two moves the smaller one is drawn")
	_check(GroundShift.way(edge - Vector3(0.001, 0.0, 0.0)).distance_to(GroundShift.way(beside)) < 0.002, "on both sides alike")
	GroundShift.set_chunk(by, PackedByteArray())
	GroundShift.forget(by)
	GroundShift.set_chunk(KEY, rec)
	_check(_map_at(AT + 16, AT + row) == rec.decode_u32((row * N + 16) * GroundShift.BYTES), "with the other gone it moves whole again")
	GroundShift.forget(KEY)


## The four bytes of the map's corner x, z.
static func _map_at(x: int, z: int) -> int:
	var c := GroundShift._images[z / 64 * 8 + x / 64].get_pixel(x % 64, z % 64)
	return c.r8 | c.g8 << 8 | c.b8 << 16 | c.a8 << 24
