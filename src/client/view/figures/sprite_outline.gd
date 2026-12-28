extends MeshInstance3D
## The line round a figure (sprite_outline.gdshader): a twin of its sprite, kept on it each frame by `follow`. The one a
## weapon is aimed at has it (AimMarks), and a player nobody may hit now, in blue (Others).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const OutlineShader := preload("res://shaders/sprite_outline.gdshader")


func _init() -> void:
	var material := ShaderMaterial.new()
	material.shader = OutlineShader
	# Over the cursor's frame.
	material.render_priority = 2
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	# The shader draws it where the sheared sprite stands, not where its mesh lies: never culled (one thing).
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	visible = false


## Keeps the line round `sprite` in `color`: its mesh, place, frame, depth and water; hidden with it (null: none).
func follow(sprite: MeshInstance3D, color: Color) -> void:
	visible = sprite != null and color.a > 0.0 and sprite.is_inside_tree() and sprite.is_visible_in_tree()
	if not visible:
		return
	var m := sprite.material_override as ShaderMaterial
	if mesh != sprite.mesh:
		mesh = sprite.mesh
	var at := sprite.global_transform
	if sprite.material_overlay != null:
		# A fish in the water: its scale along y tells how deep it swims (Creatures._sink), its picture is as tall as ever.
		at.basis.y = at.basis.y.normalized()
	global_transform = at
	PixelView.give(material_override, &"outline", PixelView.paint4(color))
	for what: StringName in [&"sprite_texture", &"frame_uv", &"depth_lift", &"water_line"]:
		var value: Variant = m.get_shader_parameter(what)
		if value != null:
			PixelView.give(material_override, what, value)
