extends MultiMeshInstance3D
## The autumn's falling leaves (the user's ask, 2026-12-26): each comes off the crown of a tree that sheds, in the colour
## that crown has now, flutters down to a place of its own under it, lies there among the leaves the ground is strewn with
## (world.gdshader `leaf_litter`, the same leaf of 3 by 3 pixels on the same grid of texels), dries and is gone into them.
## One MultiMesh of particle.gdshader (`drops` 2): a leaf's way is worked out in the vertex shader from the moment it came
## off, so a frame costs the CPU nothing but the few that come off in it. Held by Effects (`leaves`), stepped by it; the
## trees come of its search (EffectsWeather._place_torn, `shedding`).

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## The most leaves in the air and on the ground at once.
const MOST := 420
## Leaves off the trees round the view a second in the strongest wind (Effects.wind_share takes its part of it).
const RATE := 9.0
## How fast a leaf falls (world units a second; particle.gdshader LEAF_SPEED), and the seconds it lies after it.
const SPEED := 0.95
const LIES := Vector2(18.0, 38.0)
## A leaf's moment and how long it lies are shares of ROUND seconds (particle.gdshader LEAF_ROUND, a part of
## ShadowRefresh.WRAP): it is done and its place free before the clock comes round to it again.
const ROUND := 60.0
## Where a leaf comes off: this share of the crown's width there to either side of the trunk, before it and behind it, at
## this share of the crown's height.
const WIDE := 0.85
const DEEP := 0.7
const HIGH := Vector2(0.1, 0.7)
## How far the wind carries a leaf for each world unit it falls, for a wind of 1.
const CARRIED := 0.35
## Leaves come off the trees this near the view's middle (world units, along the screen and into it).
const NEAR := Vector2(11.0, 14.0)

## The trees that shed round the view: [column, the height of its foot (world units), TreeVolumes.crown_rings, colour].
var trees := []
var world
## None are drawn (pictures without them).
var held := false
var _rng := RandomNumberGenerator.new()
var _due := 0.0
var _next := 0
## When each place is free again (seconds of the shaders' clock counted on without its wrap), 0 for a free one.
var _ends := PackedFloat64Array()
var _clock := 0.0
var _last := -1.0
var _light := -1.0


func _init() -> void:
	_rng.seed = 7
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("drops", 2.0)
	mat.set_shader_parameter("shape", TreeHits.leaf_shapes())
	mat.set_shader_parameter("frames", TreeHits.LEAF_SHAPES[0].size())
	mat.set_shader_parameter("rows", TreeHits.LEAF_SHAPES.size())
	var quad := QuadMesh.new()
	quad.size = Vector2(TreeHits.LEAF_PX, TreeHits.LEAF_PX) * PX
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MOST
	multimesh = mm
	# The leaves are put in world coordinates anywhere round the view.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	_ends.resize(MOST)
	for i in MOST:
		_free(i)


func _free(i: int) -> void:
	_ends[i] = 0.0
	multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, -1.0))


## Steps the leaves: `time` the shaders' clock (ShadowRefresh.time), `share` of RATE coming off now, `wind` its way times
## its strength, `view` the ground in its middle.
func step(time: float, share: float, wind: Vector2, light: float, view: Vector2) -> void:
	var delta := fposmod(time - _last, ROUND) if _last >= 0.0 else 0.0
	_last = time
	_clock += delta
	var any := false
	for i in MOST:
		if _ends[i] > 0.0:
			if _clock >= _ends[i]:
				_free(i)
			else:
				any = true
	if share > 0.0 and not trees.is_empty() and world != null:
		_due += delta * RATE * share
		while _due >= 1.0:
			_due -= 1.0
			var near := trees.filter(func(tree: Array) -> bool:
				var off := (Vector2(tree[0]) + Vector2(0.5, 0.5)) * CELL - view
				return absf(off.dot(PixelView.right)) < NEAR.x and absf(off.dot(PixelView.up)) < NEAR.y)
			if near.is_empty():
				_due = 0.0
				break
			any = _drop(near[_rng.randi() % near.size()], 0.0, wind * CARRIED) or any
	visible = any and not held
	if any and light != _light:
		_light = light
		(multimesh.mesh as QuadMesh).material.set_shader_parameter("light", light)
	if any:
		(multimesh.mesh as QuadMesh).material.set_shader_parameter("lean", wind * CARRIED)


## A leaf of `tree` comes off, `ago` seconds ago, blown aside by `blown` a unit of its fall; false where it finds no ground to land on.
func _drop(tree: Array, ago: float, blown: Vector2) -> bool:
	var col: Vector2i = tree[0]
	var rings: PackedFloat32Array = tree[2]
	var ring := int(_rng.randf_range(HIGH.x, HIGH.y) * (rings.size() - 2))
	var wide := rings[2 + ring]
	var deep := _rng.randf_range(-DEEP, DEEP) * wide
	# One that comes off nearer the camera does so as much higher: out of the crown as it is seen.
	var from: float = tree[1] + rings[0] + ring * rings[1] + maxf(deep, 0.0)
	var at := (Vector2(col) + Vector2(0.5, 0.5)) * CELL + PixelView.right * _rng.randf_range(-WIDE, WIDE) * wide \
		- PixelView.up * deep + blown * (from - float(tree[1]))
	# On the grid of the ground's texels, as the leaves lying there.
	at = ((at / PX).floor() + Vector2(0.5, 0.5)) * PX
	var x := floori(at.x / CELL)
	var z := floori(at.y / CELL)
	var y: int = world.surface_y(x, z)
	if y <= 0 or world.log_col(x, z) != 0:
		return false
	var land := y * CELL
	if world.slope_mask(x, y - 1, z) != 0 or world.form_at(x, y - 1, z) != WorldData.FORM_CUBE:
		land = world.ground_height(at.x / CELL, at.y / CELL) * CELL
		if land < 0.0:
			return false
	var high := from - land
	if high < CELL:
		return false
	var lies := _rng.randf_range(LIES.x, LIES.y)
	var i := _next
	_next = (_next + 1) % MOST
	_ends[i] = _clock - ago + high / SPEED + lies
	var c: Color = tree[3]
	var shade := _rng.randf_range(-0.12, 0.2)
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, land + 0.02, at.y)))
	multimesh.set_instance_color(i, c.lightened(shade) if shade > 0.0 else c.darkened(-shade))
	multimesh.set_instance_custom_data(i, Color(fposmod(_last - ago, ROUND) / ROUND, _rng.randf(), lies / ROUND, high))
	return true


## Lets `n` leaves be on their way or lying already, as if they had been falling a while (pictures).
func fill(n: int) -> void:
	if trees.is_empty():
		return
	for i in n:
		_drop(trees[_rng.randi() % trees.size()], _rng.randf_range(0.0, LIES.x), Vector2.ZERO)
