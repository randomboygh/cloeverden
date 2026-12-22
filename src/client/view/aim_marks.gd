extends Node3D
## What shows a weapon's aim (the user's ask 2026-12-21; WeaponAim decides it): the wedge a drawn shot flies within,
## on the ground from the shooter's feet (aim_wedge.gdshader: as long as the shot reaches now, as wide as its
## scatter), and the outline of the beast or the player aimed at (sprite_outline.gdshader: a twin of its sprite,
## kept on it each frame by `follow`), and the arc of a sword's or a knife's blow held on (aim_blow.gdshader, filled
## as it gathers, drawn over the beast). main_scene makes it beside the cursor.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WedgeShader := preload("res://shaders/aim_wedge.gdshader")
const OutlineShader := preload("res://shaders/sprite_outline.gdshader")
const BlowShader := preload("res://shaders/aim_blow.gdshader")

## The fan's rings along and its slices across (the mesh is made once; the shader lays it out), and how far across
## it goes: ±1 the wedge, past it the shade outside its edges.
const RINGS := 10
const SLICES := 64
const ACROSS := 4.0
## The wedge's colour by how true the aim is (show_wedge's `true_share`): a wide scatter (red), a middling (yellow) and a true one (pale blue, which reads over grass).
const WIDE := Color(0.95, 0.32, 0.22)
const MIDDLING := Color(1.0, 0.82, 0.3)
const TRUE := Color(0.55, 0.95, 1.0)

var _wedge := MeshInstance3D.new()
var _wedge_material := ShaderMaterial.new()
## The arc of a blow held on (show_arc, aim_blow.gdshader).
var _arc := MeshInstance3D.new()
var _arc_material := ShaderMaterial.new()
var _outline := MeshInstance3D.new()
var _outline_material := ShaderMaterial.new()
## The sprite outlined (its twin follows it), null for none.
var _of: MeshInstance3D


func _init() -> void:
	_wedge.mesh = fan()
	_wedge_material.shader = WedgeShader
	# Over the cursor's frame.
	_wedge_material.render_priority = 2
	_wedge.material_override = _wedge_material
	_wedge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader lays the fan out anywhere: never culled.
	_wedge.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	_wedge.visible = false
	add_child(_wedge)
	_arc.mesh = _wedge.mesh
	_arc_material.shader = BlowShader
	# Over the figures and their outline.
	_arc_material.render_priority = 3
	_arc.material_override = _arc_material
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.custom_aabb = _wedge.custom_aabb
	_arc.visible = false
	add_child(_arc)
	_outline_material.shader = OutlineShader
	_outline_material.render_priority = 2
	_outline.material_override = _outline_material
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outline.top_level = true
	# The shader draws it where the sheared sprite stands, not where its mesh lies: never culled (one thing).
	_outline.custom_aabb = _wedge.custom_aabb
	_outline.visible = false
	add_child(_outline)


## A unit fan: UV.x along (0 the apex .. 1 the far rim), UV.y across (-ACROSS .. ACROSS), RINGS × SLICES quads.
static func fan() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for r in RINGS + 1:
		for s in SLICES + 1:
			verts.append(Vector3.ZERO)
			uvs.append(Vector2(float(r) / RINGS, (float(s) / SLICES * 2.0 - 1.0) * ACROSS))
	for r in RINGS:
		for s in SLICES:
			var a := r * (SLICES + 1) + s
			var b := a + SLICES + 1
			index.append_array([a, b, b + 1, a, b + 1, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Shows the wedge from `apex` (world units) along `way` (over the ground) `reach` far and `half` radians to each
## side, coloured by how true the aim is (`true_share`, 0 the widest scatter .. 1 the truest: WIDE, MIDDLING, TRUE).
func show_wedge(apex: Vector3, way: Vector2, reach: float, half: float, true_share: float) -> void:
	var k := clampf(true_share, 0.0, 1.0)
	var c := WIDE.lerp(MIDDLING, k * 2.0) if k < 0.5 else MIDDLING.lerp(TRUE, k * 2.0 - 1.0)
	PixelView.give(_wedge_material, &"color", Color(c, 0.7))
	PixelView.give(_wedge_material, &"apex", apex)
	PixelView.give(_wedge_material, &"way", way.normalized())
	PixelView.give(_wedge_material, &"reach", reach)
	PixelView.give(_wedge_material, &"half_angle", half)
	_wedge.visible = true


func hide_wedge() -> void:
	_wedge.visible = false
	_arc.visible = false


## Shows the arc of a blow held on from `apex` along `way`, `reach` far and `half` radians to each side, filled
## across as far as `fill` (0..1, how strong the blow has grown), coloured from red to pale blue by it.
func show_arc(apex: Vector3, way: Vector2, reach: float, half: float, fill: float) -> void:
	var k := clampf(fill, 0.0, 1.0)
	var c := WIDE.lerp(MIDDLING, k * 2.0) if k < 0.5 else MIDDLING.lerp(TRUE, k * 2.0 - 1.0)
	PixelView.give(_arc_material, &"color", Color(c, 0.5))
	PixelView.give(_arc_material, &"apex", apex)
	PixelView.give(_arc_material, &"way", way.normalized())
	PixelView.give(_arc_material, &"reach", reach)
	PixelView.give(_arc_material, &"half_angle", half)
	PixelView.give(_arc_material, &"fill", k)
	_arc.visible = true


## Whether the wedge shows (a test, a shot).
func wedge_shown() -> bool:
	return _wedge.visible


## Outlines `sprite` (an animal's or a player's, null: none) from now on: the twin follows it each frame.
func outline(sprite: MeshInstance3D) -> void:
	_of = sprite
	follow()


## The sprite outlined now, null for none.
func outlined() -> MeshInstance3D:
	return _of if is_instance_valid(_of) else null


## Keeps the outline's twin on the sprite outlined: its mesh, place, frame and depth; hidden with it.
func follow() -> void:
	if not is_instance_valid(_of) or not _of.is_inside_tree() or not _of.is_visible_in_tree():
		_outline.visible = false
		return
	var m := _of.material_override as ShaderMaterial
	if m == null:
		_outline.visible = false
		return
	if _outline.mesh != _of.mesh:
		_outline.mesh = _of.mesh
	var at := _of.global_transform
	if _of.material_overlay != null:
		# A fish in the water: its scale along y tells how deep it swims (Creatures._sink), its picture is as tall as ever.
		at.basis.y = at.basis.y.normalized()
	_outline.global_transform = at
	PixelView.give(_outline_material, &"sprite_texture", m.get_shader_parameter(&"sprite_texture"))
	PixelView.give(_outline_material, &"frame_uv", m.get_shader_parameter(&"frame_uv"))
	var lift: Variant = m.get_shader_parameter(&"depth_lift")
	PixelView.give(_outline_material, &"depth_lift", float(lift) if lift != null else 0.0)
	_outline.visible = true


func _process(_delta: float) -> void:
	if _of != null:
		follow()
