extends "res://tests/unit/test_case.gd"
## The light of lava and crystals on the ground round them (GlowSkin): how far it goes, that walls stop it, whose faces it
## takes, the plants' picture of it, and when a chunk is worked out anew.

const GlowSkin := preload("res://src/client/view/light/glow_skin.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const FLOOR := 5
const KEY := Vector2i(1, 1)


## The chunks kept, as ChunkStreamer gives them.
class _Chunks:
	var grounds := {}

	func ground_of(key: Vector2i) -> RefCounted:
		return grounds.get(key)


func run() -> void:
	_test_reach()
	_test_wall()
	_test_faces()
	_test_owner()
	_test_shaders()


## Level stone up to FLOOR over the chunk and those round it, a crystal on it at `at`.
func _world_with(at: Vector3i, walls := []) -> WorldData:
	var w := WorldData.new(32, Vector2i(48, 48))
	for x in 48:
		for z in 48:
			for y in FLOOR:
				w.set_cell(x, y, z, Mat.STONE)
	for c: Vector3i in walls:
		w.set_cell(c.x, c.y, c.z, Mat.STONE)
	w.set_cell(at.x, at.y, at.z, _crystal())
	return w


func _crystal() -> int:
	return Mat.index("resources:crystal")


func _built(w: WorldData, key := KEY) -> ChunkMesher.Job:
	var job := ChunkMesher.start(w, key.x * WorldData.CHUNK, key.y * WorldData.CHUNK, WorldData.CHUNK)
	while not ChunkMesher.step(job, 1 << 30):
		pass
	return job


func _lay(w: WorldData, key := KEY) -> GlowSkin.Lay:
	var source := _built(w)
	var lay := GlowSkin.Lay.new(w, key, _built(w, key).solid)
	lay.add_sources(source.glows, source.glow_mats)
	while not lay.step(0):
		pass
	return lay


func _test_reach() -> void:
	var lay := _lay(_world_with(Vector3i(24, FLOOR, 24)))
	var near: Color = lay.floors.get(Vector2i(25, 24), Color.BLACK)
	var far: Color = lay.floors.get(Vector2i(28, 24), Color.BLACK)
	_check(near.v > far.v and far.v > 0.0, "the light falls with the distance: %.2f, %.2f" % [near.v, far.v])
	_check(not lay.floors.has(Vector2i(31, 24)), "and goes no farther than its reach")
	_check(roundi(near.a * 255.0) == FLOOR, "a column of the plants' picture knows its level")
	# A chunk beside has the light that comes over the border.
	var beside := _lay(_world_with(Vector3i(30, FLOOR, 24)), Vector2i(2, 1))
	_check(beside.floors.has(Vector2i(33, 24)) and not beside.floors.has(Vector2i(31, 24)), "the chunk beside takes its own part of the light")


func _test_wall() -> void:
	var walls := []
	for z in 48:
		for y in range(FLOOR, FLOOR + 12):
			walls.append(Vector3i(26, y, z))
	var lay := _lay(_world_with(Vector3i(24, FLOOR, 24), walls))
	_check(lay.floors.has(Vector2i(25, 24)), "before a wall the floor is lit")
	_check(not lay.floors.has(Vector2i(27, 24)), "no light comes through a wall")
	var on_wall := false
	var behind := false
	for i in lay.faces.verts.size():
		var x := lay.faces.verts[i].x / WorldData.CELL
		on_wall = on_wall or (is_equal_approx(x, 26.0) and lay.faces.normals[i].x < -0.5)
		behind = behind or x > 26.5
	_check(on_wall and not behind, "the wall's lit side is drawn, nothing behind it")


func _test_faces() -> void:
	var lay := _lay(_world_with(Vector3i(24, FLOOR, 24)))
	var f := lay.faces
	_check(not f.verts.is_empty() and f.verts.size() == f.colors.size() and f.index.size() % 3 == 0, "the lit faces are whole")
	var widest := 0.0
	for i in range(0, f.index.size(), 3):
		widest = maxf(widest, absf(f.verts[f.index[i]].x - f.verts[f.index[i + 2]].x))
	_check(widest <= WorldData.CELL + 0.01, "a row of plain tops is drawn cell by cell")
	_check(f.verts.size() / 4 < 200, "only the ground the light comes to is drawn: %d faces" % (f.verts.size() / 4))
	# The light a corner has is the same from every face that meets there.
	var seen := {}
	var same := true
	for i in f.verts.size():
		if f.normals[i].y > 0.9:
			same = same and seen.get(f.verts[i], f.colors[i]).is_equal_approx(f.colors[i])
			seen[f.verts[i]] = f.colors[i]
	_check(same, "the faces round a corner have one light there")


func _test_owner() -> void:
	var w := _world_with(Vector3i(24, FLOOR, 24))
	var chunks := _Chunks.new()
	var skin := GlowSkin.new()
	skin.setup(chunks, w)
	var job := _built(w)
	skin.set_spots(KEY, job.glows, job.glow_mats)
	_work(skin)
	_check(skin._nodes.is_empty(), "nothing is drawn while the ground is not kept")
	chunks.grounds[KEY] = job.solid
	skin.on_ground(KEY)
	_work(skin)
	_check(skin._nodes.size() == 1 and skin._nodes[KEY].layers == PixelView.LAYER_UNLIT, "the ground kept, its light is drawn")
	_check(skin._picture.get_pixel(25, 24).v > 0.0, "and is in the plants' picture")
	_check(is_equal_approx(skin._open, 1.0), "whole by night")
	skin.update(Vector2.ZERO, 1.0)
	_check(is_equal_approx(skin._open, GlowSkin.BY_DAY), "less by day under the open sky")
	var had: Node = skin._nodes[KEY]
	skin.set_spots(KEY, job.glows, job.glow_mats)
	_work(skin)
	_check(skin._nodes[KEY] == had, "the same cells told again change nothing")
	skin.on_cell_changed(Vector3i(33, FLOOR, 24))
	_check(skin._stale.has(KEY), "a cell changed near the light has it worked out anew")
	_work(skin)
	skin.on_cell_changed(Vector3i(116, FLOOR, 116))
	_check(skin._stale.is_empty(), "one far off does not")
	skin.set_spots(KEY, PackedVector3Array(), PackedByteArray())
	_work(skin)
	_check(skin._nodes.is_empty() and skin._picture.get_pixel(25, 24).v == 0.0 and skin._open == 0.0, "the crystal gone, its light goes")
	skin.free()


func _work(skin: Node) -> void:
	var guard := 0
	while (skin._lay != null or not skin._stale.is_empty() or guard == 0) and guard < 5000:
		guard += 1
		skin.update(Vector2.ZERO, 0.0)


func _test_shaders() -> void:
	for path in ["res://shaders/glow_skin.gdshader", "res://shaders/grass.gdshader"]:
		_check(("GLOW_FULL = %s;" % GlowSkin.FULL) in FileAccess.get_file_as_string(path), path + " takes a full light as GlowSkin does")
	_check(("ivec2(%d)" % (GlowSkin.MAP - 1)) in FileAccess.get_file_as_string("res://shaders/grass.gdshader"), "the plants' picture is as wide")
