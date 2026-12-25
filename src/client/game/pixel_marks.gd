extends RefCounted
## Small upright pictures hanging in the world: the marks over the beds (BedMarks) and over the animals of
## the yard (YardMarks). One MultiMesh on the particle shader, its `shape` the pictures (frames) side by side,
## drawn nearer the camera in depth alone than what they hang over, so it does not hide them. Each stands where its thing
## does: as many pixels over it at any tilt of the camera, and left out by the cut of the levels only with it.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
## World units a mark is drawn nearer the camera (particle.gdshader `behind`).
const NEAR := 3.0
## How far marks bob (pixels) and how fast (bobs a second).
const BOB_PX := 1.0
const BOB_SPEED := 0.9
## The middle of a mark's quad on the quad's own axes: off along the third, which lifts it (place).
const MIDDLE := Vector3(0.0, 0.0, 1.0)

var game
var _shape: Texture2D
var _frames := 1
var _node: MultiMeshInstance3D


## Marks of `frames` pictures side by side in `shape` (texture_of).
func _init(g, shape: Texture2D, frames: int) -> void:
	game = g
	_shape = shape
	_frames = frames


## Draws `list`, each mark [the world point its thing stands at, frame, how bright (1 as drawn), how high over that point
## its middle hangs (world units up the picture)]; none hides them.
func draw(list: Array) -> void:
	if list.is_empty():
		if _node != null:
			_node.visible = false
		return
	_ensure()
	var mm := _node.multimesh
	if mm.instance_count < list.size():
		mm.instance_count = maxi(list.size(), 16)
	for i in list.size():
		var m: Array = list[i]
		var glow: float = m[2]
		mm.set_instance_transform(i, place(m))
		mm.set_instance_color(i, Color(glow, glow, glow))
		# The frame by the custom data's z (particle.gdshader: z × frames).
		mm.set_instance_custom_data(i, Color(0.0, 0.0, (float(m[1]) + 0.5) / _frames, 0.0))
	mm.visible_instance_count = list.size()
	_node.visible = true


## Where the quad of mark `m` (draw) stands: at its thing's own point, its middle as high over it as the rows of a beast's
## picture are over its feet. So the shader draws it as many pixels up at any tilt (stand_tall), and the cut of the levels
## takes it by that point (`foot_cut`), whole or not at all.
static func place(m: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0.0, m[3], 0.0)), m[0])


## How high a mark bobs at `time` (seconds), `phase` (0..1) its own: whole pixels, in world units.
static func bob(time: float, phase: float) -> float:
	return roundf(sin((time * BOB_SPEED + phase) * TAU) * BOB_PX) * PX


## The MultiMesh of the marks, made the first time any is drawn.
func _ensure() -> void:
	if _node != null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(_shape.get_width() / float(_frames), _shape.get_height()) * PX
	quad.center_offset = MIDDLE
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("brightness", 1.0)
	mat.set_shader_parameter("shape", _shape)
	mat.set_shader_parameter("frames", _frames)
	mat.set_shader_parameter("behind", -NEAR)
	mat.set_shader_parameter("foot_cut", 1.0)
	quad.material = mat
	mm.mesh = quad
	mm.instance_count = 16
	mm.visible_instance_count = 0
	_node = MultiMeshInstance3D.new()
	_node.multimesh = mm
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.extra_cull_margin = 64.0
	_node.layers = PixelView.LAYER_THINGS
	game.world_root.add_child(_node)


## The pictures of `frames` (rows of letters, a colour of `inks` each, any other letter clear) side by side; with
## `edges` (a colour a frame) a dark edge is filled in round the drawn pixels, so they read over light ground and snow.
static func texture_of(frames: Array, inks: Dictionary, edges: Array = []) -> ImageTexture:
	var h: int = frames[0].size()
	var w: int = frames[0][0].length()
	var img := Image.create_empty(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in frames.size():
		var rows: Array = frames[f]
		for y in h:
			for x in w:
				var ch: String = rows[y][x]
				if inks.has(ch):
					img.set_pixel(f * w + x, y, inks[ch])
					continue
				if edges.is_empty():
					continue
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p := Vector2i(x, y) + o
					if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h and inks.has(rows[p.y][p.x]):
						img.set_pixel(f * w + x, y, edges[f])
						break
	return ImageTexture.create_from_image(img)
