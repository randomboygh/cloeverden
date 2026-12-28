extends Node3D
## The glow round the storages that hold what the search in the bag looks for (decision 236, queue 2у item 6; the look is
## the user's pick, 2026-12-25): a soft amber light on the picture round each, breathing slowly, that begins outside the
## contour of things and leaves it as it is. A storage something hides from the eye glows through all of it, paler. Which
## glow, and whether they do now, is told by ChestMarks (put, drop, step).
##
## Each has a twin with a mesh of its own, the strips of its model's contour (VoxelContour.lay) and the corners between
## them, which found_glow.gdshader moves out of the thing as world.gdshader moves the contour's, once for each ring of the
## light (`rings_of`): a draw call a storage, no pass more and no picture read back, and nothing at all with no search. A
## mesh is made once a model, one a frame, and kept: there are a few dozen storages in the game.

const GlowShader := preload("res://shaders/found_glow.gdshader")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")

const COLOR := Color("#ffd76a")
## How far out of the thing it goes (pixels of the picture, a ring each), and how much of it is left a pixel farther out.
const WIDE := 6
const FALL := 0.62
## How strong it is through what hides the storage.
const HIDDEN := 0.65
## How long a breath takes (seconds) and how much of the light is gone in the middle of it.
const BREATH := 1.8
const DIM := 0.32
## How fast it comes and goes (a second): with the pins (ChestMarks.FADE_SPEED).
const FADE := 7.0
## World units round the box of what is drawn: the glow and the half pixel snap of the shaders.
const ROOM := (WIDE + 1.0) / PixelView.PIXELS_PER_UNIT
## The colours of a corner's triangle (mesh_of).
const CORNER := [Color(0.0, 1.0, 0.0), Color(0.0, 1.0, 0.0), Color(1.0, 1.0, 0.0)]

## The storages that glow, by the key ChestMarks gives each: {"twin": its MultiMeshInstance3D, "node": what draws the
## storage, "model", "sunk": how many of its lowest rows are in the water, "moves": it goes about (a boat)}.
var _all := {}
## What the twins draw (`rings_of`) by model and by how many rows are in the water; the keys of the twins that wait for theirs.
var _meshes := {}
var _due: Array = []
var _seen := glow_material()
var _hidden := glow_material()
## How far it has come (0 to 1) and where in a breath it is (seconds).
var _shown := 0.0
var _breath := 0.0
## The views the twins' culling boxes were made for (PixelView.box_views).
var _views: Array = []


func _init() -> void:
	_hidden.set_shader_parameter(&"over_all", 1.0)


## The material of the glow (ShaderWarmup draws a copy with one).
static func glow_material() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = GlowShader
	# Over the frame of the cursor.
	out.render_priority = 2
	out.set_shader_parameter(&"fall", FALL)
	return out


## The storage `key`, drawn by `node` from `model` (VoxelModel) with its `sunk` lowest rows in the water, glows, `hidden`
## or in sight; `moves`: it goes about, and its glow with it.
func put(key: Variant, node: Node3D, model, hidden: bool, sunk := 0, moves := false) -> void:
	var one: Dictionary = _all.get(key, {})
	if one.is_empty():
		var twin := MultiMeshInstance3D.new()
		twin.top_level = true
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# No fire lights it: with the layer it is drawn by the program the warm-up built.
		twin.layers = PixelView.LAYER_UNLIT
		add_child(twin)
		one = {"twin": twin, "node": null, "model": null, "sunk": 0, "moves": moves}
		_all[key] = one
	var look := _hidden if hidden else _seen
	if one.twin.material_override != look:
		one.twin.material_override = look
	var other: bool = one.model != model or one.sunk != sunk
	if other:
		one.model = model
		one.sunk = sunk
		one.twin.multimesh = _meshes.get([model, sunk])
		if one.twin.multimesh == null and not key in _due:
			_due.append(key)
	one.node = node
	_follow(one, other)


## The storage `key` glows no more.
func drop(key: Variant) -> void:
	if _all.has(key):
		_all[key].twin.queue_free()
		_all.erase(key)


## Whether storage `key` glows.
func has(key: Variant) -> bool:
	return _all.has(key)


## A frame `delta` seconds long, the search going on (`on`) or over: the glow comes or goes, and once it is gone there is
## nothing of it.
func step(delta: float, on: bool) -> void:
	if _shown <= 0.0:
		_breath = 0.0
	_shown = move_toward(_shown, 1.0 if on else 0.0, delta * FADE)
	if _shown <= 0.0:
		if not _all.is_empty():
			_clear()
		return
	_breath = fmod(_breath + delta, BREATH)
	var strength := _shown * (1.0 - DIM * (0.5 - 0.5 * cos(_breath / BREATH * TAU)))
	# A Vector4: a Color is made linear on its way to the Mobile renderer's shaders, which make it so themselves (COMPAT_ALBEDO).
	PixelView.give(_seen, &"color", Vector4(COLOR.r, COLOR.g, COLOR.b, strength))
	PixelView.give(_hidden, &"color", Vector4(COLOR.r, COLOR.g, COLOR.b, strength * HIDDEN))
	# With the contour off it begins at the thing itself.
	for m: ShaderMaterial in [_seen, _hidden]:
		PixelView.give(m, &"inner", 1.0 if VoxelContour.on else 0.0)
	_make_next()
	var turned := not is_same(_views, PixelView.box_views)
	_views = PixelView.box_views
	for one: Dictionary in _all.values():
		if one.moves or turned:
			_follow(one, turned)


## Puts the twin of `one` where its storage is drawn, culled by the box of what it draws there; `anew`, though it has not
## moved.
func _follow(one: Dictionary, anew: bool) -> void:
	var twin: MultiMeshInstance3D = one.twin
	if not is_instance_valid(one.node) or not one.node.is_inside_tree():
		return
	var at: Transform3D = one.node.global_transform
	if not anew and twin.transform == at:
		return
	twin.transform = at
	if twin.multimesh != null:
		twin.custom_aabb = at.affine_inverse() * PixelView.sheared_box(at * twin.multimesh.mesh.get_aabb(), ROOM)


## Makes the mesh the first twin waiting needs.
func _make_next() -> void:
	while not _due.is_empty():
		var one: Dictionary = _all.get(_due.pop_front(), {})
		if one.is_empty() or one.twin.multimesh != null:
			continue
		var name := [one.model, one.sunk]
		var made := not _meshes.has(name)
		if made:
			_meshes[name] = rings_of(mesh_of(one.model, one.sunk))
		one.twin.multimesh = _meshes[name]
		_follow(one, true)
		if made:
			return


func _clear() -> void:
	for one: Dictionary in _all.values():
		one.twin.queue_free()
	_all.clear()
	_due.clear()


## `mesh` as many times over, all in one place, as the glow has rings: found_glow.gdshader draws a ring with each, from
## the thing outwards (ShaderWarmup's copy is one too: the program of a mesh drawn many times is another).
static func rings_of(mesh: Mesh) -> MultiMesh:
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.mesh = mesh
	out.instance_count = WIDE
	for i in WIDE:
		out.set_instance_transform(i, Transform3D.IDENTITY)
	return out


## The mesh of the glow round `model` with its `sunk` lowest rows in the water: the strips of its contour, and at each end
## of one where the outline may turn a corner (UV.y) a triangle for the half of it next to the strip. COLOR.g tells the
## triangles, COLOR.r their corner past the end.
static func mesh_of(model, sunk := 0) -> ArrayMesh:
	var buf := MeshBuffers.new()
	VoxelContour.lay(model, buf, VoxelContour.LONG, sunk)
	var strips := buf.verts.size()
	if strips == 0:
		return ArrayMesh.new()
	buf.colors.fill(Color(0.0, 0.0, 0.0))
	for i in range(0, strips, 4):
		# The strip's corners at the edge are 0 and 1, those that go out 3 and 2.
		for k in 2:
			var end := buf.uvs[i + k]
			if end.y != 0.0:
				var at := buf.verts[i + k]
				var out := buf.uvs[i + 3 - k]
				buf.tri([at, at, at], buf.normals[i], [end, out, out], Color(), buf.uv2s[i], CORNER)
	return buf.to_mesh()
