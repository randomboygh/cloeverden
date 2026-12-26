extends MultiMeshInstance3D
## One dust devil as it is drawn: a small column of dust that winds over dry land on a hot day, or a whirl of fallen
## leaves in autumn. Its specks are laid out once; how they wind, climb and lean is whirl.gdshader's, by the time. Where
## it stands and how strong it is, is told each frame (`stand`).

const PixelView := preload("res://src/client/view/pixel_view.gd")
const TreeHits := preload("res://src/client/view/tree_hits.gd")
const WhirlShader := preload("res://shaders/whirl.gdshader")

## The specks of a column of dust and of a whirl of leaves: [puffs, grains, leaves, puffs round the foot, shade].
const DUST := [330, 170, 0, 46, 40]
const LEAVES := [24, 44, 160, 16, 26]
## The autumn's leaves lying on the ground, and how many of each.
const LEAF_COLOURS := [Color(0.98, 0.60, 0.16), Color(1.0, 0.82, 0.28), Color(0.90, 0.36, 0.14), Color(0.80, 0.56, 0.26)]
## How far the top hangs behind the foot for a world unit a second of its walk (seconds), and the most (world units).
const LAG := 0.75
const LAG_MOST := 1.6

var _mat := ShaderMaterial.new()
var _lag := Vector2.ZERO
var _seconds := 0.0


## A whirl `high` and `wide` world units, of leaves if `leafy`, its dust in the light `dust` and in the shade `shade`.
func dress(high: float, wide: float, leafy: bool, dust: Color, shade: Color, dice: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var counts: Array = LEAVES if leafy else DUST
	var kinds := PackedInt32Array()
	# The shade first: drawn under all the rest.
	for k: int in [4, 3, 0, 1, 2]:
		for i in int(counts[k]):
			kinds.append(k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.material = _mat
	mm.mesh = quad
	mm.instance_count = kinds.size()
	for i in kinds.size():
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, LEAF_COLOURS[rng.randi() % LEAF_COLOURS.size()])
		# Evenly up the column, so that the strands of dust have no gaps.
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618034, 1.0), rng.randf(), rng.randf(), float(kinds[i])))
	multimesh = mm
	custom_aabb = AABB(Vector3(-10.0, -8.0, -20.0), Vector3(20.0, 30.0, 40.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = WhirlShader
	_mat.set_shader_parameter("high", high)
	_mat.set_shader_parameter("girth", wide)
	_mat.set_shader_parameter("dust", dust)
	_mat.set_shader_parameter("shade", shade)
	_mat.set_shader_parameter("dense", 0.45 if leafy else 0.58)
	_mat.set_shader_parameter("spin", 0.6 if leafy else 0.75)
	_mat.set_shader_parameter("leaf", TreeHits.leaf_shapes())


## It stands at `foot` (world), walks `way` world units a second, is `power` strong (0..1), under a sky lit `light`.
func stand(delta: float, foot: Vector3, way: Vector2, power: float, light: float) -> void:
	_seconds += delta
	position = foot
	_lag = _lag.lerp((way * LAG).limit_length(LAG_MOST), 1.0 - exp(-delta * 1.5))
	_mat.set_shader_parameter("seconds", _seconds)
	_mat.set_shader_parameter("lag", _lag)
	_mat.set_shader_parameter("power", power)
	_mat.set_shader_parameter("light", light)
