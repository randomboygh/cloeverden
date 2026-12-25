extends MultiMeshInstance3D
## PROTOTYPE. The float of a fishing line on the water: still while nothing bites, pulled about while a fish does (BITE).

const PixelView := preload("res://src/client/view/pixel_view.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
const WIDE := 12
const TALL := 14
const OVER := 9
const LEANS := 5
const DIPS := 11
const LEAN_FROM := -2
const DIP_FROM := -2
const CELLS := LEANS * DIPS * 2
const STEPS := 12.0
enum {NONE, RINGS, PLUNGE}
## [rows deeper, lean, pixels aside, what the water does]
const BITE := [
	[2, 1, 0, RINGS], [1, 1, 0, NONE], [-1, 0, 0, NONE], [0, -1, 0, NONE], [3, -1, 0, RINGS], [2, -1, 0, NONE],
	[-1, 0, 0, NONE], [1, 1, 0, NONE], [4, 1, 1, PLUNGE], [7, 1, 1, NONE], [8, 0, 1, NONE], [8, 0, 2, NONE],
	[8, 0, 2, NONE], [6, 0, 2, NONE], [3, -1, 1, NONE], [-2, -2, 1, RINGS], [-1, -2, 1, NONE], [1, -1, 0, NONE],
	[0, 1, 0, NONE], [5, 1, -1, PLUNGE], [8, 1, -1, NONE], [8, 0, -1, NONE], [8, 0, -2, NONE], [8, 0, -2, NONE],
	[6, 0, -1, NONE], [2, 1, 0, NONE], [-1, 2, 0, RINGS], [-1, 1, 0, NONE], [1, -1, 0, NONE], [2, 0, 0, NONE],
]
const SETTLE := [[-1, 1, 0, RINGS], [-1, -1, 0, NONE], [1, -1, 0, NONE], [1, 0, 0, NONE], [0, 1, 0, NONE], [0, 0, 0, NONE]]
const CALM := [0, 0, 0, NONE]
const UNDER := Color(0.62, 0.86, 0.92, 0.5)

static var look := "A"
static var sheets := {}
static var rows_over := {"A": 5, "B": 5, "C": 5, "D": 5}
var light := 1.0
var pose: Array = CALM
var splashes: Array[int] = []
var _t := 0.0
var _step := -1
var _biting := false
var _settling := false
var _mat: ShaderMaterial


func _init() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16.0
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL) * PX
	_mat = ShaderMaterial.new()
	_mat.shader = ParticleShader
	_mat.render_priority = 3
	_mat.set_shader_parameter("sky_only", 0.0)
	_mat.set_shader_parameter("frames", CELLS)
	_mat.set_shader_parameter("flips", float(CELLS))
	quad.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 2
	mm.set_instance_color(0, UNDER)
	mm.set_instance_color(1, Color.WHITE)
	multimesh = mm


## The step of its moves now, by `delta` seconds on; `bite` whether a fish bites.
func step(delta: float, bite: bool) -> void:
	if bite != _biting:
		_biting = bite
		_settling = not bite
		_t = 0.0
		_step = -1
	else:
		_t += delta
	var table: Array = BITE if _biting else SETTLE
	if not _biting and not _settling:
		pose = CALM
		return
	var n := int(_t * STEPS)
	if _settling and n >= table.size():
		_settling = false
		pose = CALM
		return
	while _step < n:
		_step += 1
		var made: int = table[_step % table.size()][3]
		if made != NONE:
			splashes.append(made)
	pose = table[n % table.size()]
	if _biting and int(n / table.size()) % 2 == 1:
		pose = [pose[0], -pose[1], -pose[2], pose[3]]


## Lays it on the water at world point `at`; returns the point its line is tied to.
func lay(at: Vector3) -> Vector3:
	var c := PixelView.snap_grid(PixelView.screen_plane(at) - Vector2(0.5 * PX, 0.0)) + Vector2(pose[2] * PX, 0.0)
	var mid := PixelView.world_at(c, at.y)
	if not sheets.has(look):
		sheets[look] = ImageTexture.create_from_image(Image.load_from_file("/tmp/float/sheets/%s.png" % look))
	if _mat.get_shader_parameter("shape") != sheets[look]:
		_mat.set_shader_parameter("shape", sheets[look])
	PixelView.give(_mat, &"light", lerpf(0.8, 1.0, light))
	multimesh.set_instance_color(0, Color(UNDER, UNDER.a - 0.04 * maxf(pose[0], 0.0)))
	global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var where := Transform3D(Basis.IDENTITY, mid + PixelView.up_drawn((OVER - TALL * 0.5) * PX))
	var cell: int = ((pose[1] - LEAN_FROM) * DIPS + pose[0] - DIP_FROM) * 2
	for part in 2:
		multimesh.set_instance_transform(part, where)
		multimesh.set_instance_custom_data(1 - part, Color(0.0, (cell + part + 0.5) / CELLS, 0.0))
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * PX
	var up: float = maxf(rows_over[look] - pose[0], 0.0)
	return mid + side * (0.5 + (pose[1] if up > 0.0 else 0)) + PixelView.up_drawn(up * PX)
