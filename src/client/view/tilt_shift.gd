extends RefCounted
## The tilt shift (setting «Tilt shift» of «Графика»): the world sharp in a band across the middle, where the player is,
## and blurred towards the top and the bottom of the screen, as in a photo of a toy town.
##
## Two passes (shaders/tilt_blur.gdshader: across, then down) over the 3D view's small picture, before the colour grade,
## which then reads theirs instead of the view's own, so it goes with every screen effect but the LCD's; the pixels melt
## together on the way up to the screen (tilt_uv in tilt.gdshaderinc: in tilt_glass.gdshader, or in the grade while it
## runs on the screen's pixels). The interface and what lies on the glass stay sharp. Off, nothing of it is drawn.

const BlurShader := preload("res://shaders/tilt_blur.gdshader")
const GlassShader := preload("res://shaders/tilt_glass.gdshader")

## By the setting's index (off, weak, strong; the user's picks 2026-12-26): the blur's sigma at the edges in the
## picture's pixels, how far from the middle the picture is sharp and where the blur is whole (0..1 of the way to an
## edge), and how much richer the colours are.
const LEVELS := [
	{},
	{"sigma": 2.2, "sharp": 0.22, "whole": 0.95, "rich": 0.0},
	{"sigma": 3.8, "sharp": 0.16, "whole": 0.85, "rich": 0.22},
]

## The passes' viewports, one in the other: a viewport inside another is drawn before it. Then the 3D view is inside
## `across`, `across` inside `down`, and `down` inside the graded picture's.
var across := SubViewport.new()
var down := SubViewport.new()
var glass_mat := ShaderMaterial.new()
## The level drawn now (an index into LEVELS).
var level := 0
var _rects: Array[TextureRect] = []


## Puts the passes between the graded picture's viewport `into` and the 3D view `from`, not yet in the tree.
func build(into: SubViewport, from: SubViewport) -> void:
	into.add_child(down)
	down.add_child(across)
	across.add_child(from)
	_pass(across, from, Vector2(1.0, 0.0))
	_pass(down, across, Vector2(0.0, 1.0))
	glass_mat.shader = GlassShader
	glass_mat.set_shader_parameter("picture", into.get_texture())


func _pass(vp: SubViewport, from: SubViewport, along: Vector2) -> void:
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rect := TextureRect.new()
	rect.texture = from.get_texture()
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = ShaderMaterial.new()
	rect.material.shader = BlurShader
	rect.material.set_shader_parameter("along", along)
	vp.add_child(rect)
	_rects.append(rect)


func resize(size: Vector2i) -> void:
	across.size = size
	down.size = size
	for rect in _rects:
		rect.size = Vector2(size)


## Draws level `i` (an index into LEVELS) from now on, 0 nothing; `melt` false leaves the pixels square where they are
## blurred too. `grade` is the colour grade's material, which reads the picture by the same numbers.
func show(i: int, melt: bool, grade: ShaderMaterial) -> void:
	level = clampi(i, 0, LEVELS.size() - 1)
	var l: Dictionary = LEVELS[level]
	var tilt := Vector4(l.sigma, l.sharp, l.whole, 1.0 if melt else 0.0) if level > 0 else Vector4.ZERO
	for vp in [across, down]:
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if level > 0 else SubViewport.UPDATE_DISABLED
	for rect in _rects:
		rect.material.set_shader_parameter("tilt", tilt)
	# Once, in the last pass.
	_rects[1].material.set_shader_parameter("rich", l.get("rich", 0.0))
	glass_mat.set_shader_parameter("tilt", tilt)
	grade.set_shader_parameter("tilt", tilt)
