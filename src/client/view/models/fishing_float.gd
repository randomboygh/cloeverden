extends MultiMeshInstance3D
## The float of a fishing line on the water (held and stepped by FishingLine), one of the four a rod may have (`look`,
## 1..Fishing.FLOATS). It lies quite still until a fish bites; then it goes by the poses of BITE: bobs, is pulled under and
## aside, comes up leaning, is pulled under again. The bite over, it bobs once more (SETTLE) and lies still. The rings and
## the splashes round it are the water's own: `made` says which the last step made, WaterEffects draws them.
##
## A pose is a cell of the sheet (assets/fishing_float.png, a row of cells for each look, drawn by
## tools/art/animals/fishing_float.py: the constants here say the same as there): how far the float leans, by how many rows it
## is deeper than when calm; what of it is over the water and what is under it lie in cells of their own, so the part under
## the water is drawn dim like the fish there. Both are one MultiMesh with particle.gdshader, as the fish's splashes
## (FishSplashes), so there is no shader of its own to build at the first cast.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")
const Sheet := preload("res://assets/fishing_float.png")

const PX := 1.0 / PixelView.PIXELS_PER_UNIT
## The sheet's cells: their size in pixels, the row of them the water's surface is over, how many rows of the float are over
## the water when calm; the first lean and the first depth it has and how many of each.
const WIDE := 12
const TALL := 14
const WATER := 9
const OVER := 5
const LEAN_FROM := -2
const LEANS := 5
const DEEP_FROM := -2
const DEEPS := 11
const CELLS := LEANS * DEEPS * 2

## What a step does to the water.
enum {NONE, RING, PLUNGE}
## Steps a second, and the poses: [rows deeper than when calm, pixels its top leans to the right, pixels aside, what it does
## to the water]. A bite lasts Fishing.BITE seconds, just the steps of BITE; a longer one goes through them again, mirrored.
const STEPS := 12.0
const CALM := [0, 0, 0, NONE]
const BITE := [
	[2, 1, 0, RING], [1, 1, 0, NONE], [-1, 0, 0, NONE], [0, -1, 0, NONE], [3, -1, 0, RING], [2, -1, 0, NONE],
	[-1, 0, 0, NONE], [1, 1, 0, NONE], [4, 1, 1, PLUNGE], [7, 1, 1, NONE], [8, 0, 1, NONE], [8, 0, 2, NONE],
	[8, 0, 2, NONE], [6, 0, 2, NONE], [3, -1, 1, NONE], [-2, -2, 1, RING], [-1, -2, 1, NONE], [1, -1, 0, NONE],
	[0, 1, 0, NONE], [5, 1, -1, PLUNGE], [8, 1, -1, NONE], [8, 0, -1, NONE], [8, 0, -2, NONE], [8, 0, -2, NONE],
	[6, 0, -1, NONE], [2, 1, 0, NONE], [-1, 2, 0, RING], [-1, 1, 0, NONE], [1, -1, 0, NONE], [2, 0, 0, NONE],
]
const SETTLE := [[-1, 1, 0, RING], [-1, -1, 0, NONE], [1, -1, 0, NONE], [1, 0, 0, NONE], [0, 1, 0, NONE], [0, 0, 0, NONE]]
## The colour what is under the water is drawn with, and how much of it goes with each row deeper.
const UNDER := Color(0.62, 0.86, 0.92, 0.5)
const FADES := 0.04
## The float is never drawn darker than this, however dark the night: it is what the angler watches.
const DARKEST := 0.8

## Which float it is, how lit the water is (WaterEffects._light, 0..1) and what its last step did to the water (taken by
## WaterEffects, which sets it back to NONE).
var look := 1
var light := 1.0
var made := NONE
## The pose it is in.
var pose: Array = CALM
var _time := 0.0
var _step := -1
var _biting := false
var _settling := false
## The cell drawn now, -1 before the first.
var _cell := -1
var _mat := ShaderMaterial.new()


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = PixelView.CULL_ANYWHERE
	_mat.shader = ParticleShader
	# Over the fish that bites and the splashes.
	_mat.render_priority = 3
	_mat.set_shader_parameter("sky_only", 0.0)
	_mat.set_shader_parameter("shape", Sheet)
	_mat.set_shader_parameter("frames", CELLS)
	_mat.set_shader_parameter("flips", float(CELLS))
	_mat.set_shader_parameter("rows", Fishing.FLOATS)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL) * PX
	quad.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	# What is under the water, then what is over it.
	mm.instance_count = 2
	for i in 2:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.set_instance_color(1, Color.WHITE)
	multimesh = mm


## Goes on by `delta` seconds; `bite` whether a fish bites.
func step(delta: float, bite: bool) -> void:
	if bite != _biting:
		_biting = bite
		_settling = not bite
		_time = 0.0
		_step = -1
	elif not _biting and not _settling:
		return
	else:
		_time += delta
	var poses: Array = BITE if _biting else SETTLE
	var n := int(_time * STEPS)
	if _settling and n >= poses.size():
		rest()
		return
	while _step < n:
		_step += 1
		made = maxi(made, poses[_step % poses.size()][3])
	pose = poses[n % poses.size()]
	@warning_ignore("integer_division")
	if n / poses.size() % 2 == 1:
		pose = [pose[0], -pose[1], -pose[2], pose[3]]


## Lies still at once, as one just cast.
func rest() -> void:
	_biting = false
	_settling = false
	made = NONE
	pose = CALM


## Puts it on the water at world point `at`, on whole pixels; the point its line is tied to back: its top, or the water where
## it was pulled under.
func lay(at: Vector3) -> Vector3:
	var on := PixelView.world_at(PixelView.snap_grid(PixelView.screen_plane(at) - Vector2(0.5 * PX, 0.0)) + Vector2(pose[2] * PX, 0.0), at.y)
	var middle := on + PixelView.up_drawn((WATER - TALL * 0.5) * PX)
	if position != middle:
		position = middle
	PixelView.give(_mat, &"row", clampi(look, 1, Fishing.FLOATS) - 1)
	PixelView.give(_mat, &"light", lerpf(DARKEST, 1.0, light))
	var cell: int = ((pose[1] - LEAN_FROM) * DEEPS + pose[0] - DEEP_FROM) * 2
	if cell != _cell:
		_cell = cell
		multimesh.set_instance_color(0, Color(UNDER, UNDER.a - FADES * maxi(pose[0], 0)))
		for i in 2:
			multimesh.set_instance_custom_data(1 - i, Color(0.0, (cell + i + 0.5) / CELLS, 0.0))
	var up := maxi(OVER - pose[0], 0)
	var aside: float = 0.5 + (pose[1] if up > 0 else 0)
	return on + Vector3(PixelView.right.x, 0.0, PixelView.right.y) * aside * PX + PixelView.up_drawn(up * PX)
