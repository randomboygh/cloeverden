extends MultiMeshInstance3D
## The shadows on the ground of the birds of one kind flying high (Creatures, Wings), the softer the higher the bird: far from
## the ground it throws no sharp one (the user's ask, 2026-12-23). The map of the sun's shadows has only sharp ones, so a bird
## that is out of focus casts none in it and is given here each frame (begin, add, finish): its picture from above, blurred
## (flock_shade.gdshader), laid where the sun or the moon throws it. All of a kind are one MultiMesh, not drawn at all with none.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ShadeShader := preload("res://shaders/flock_shade.gdshader")

const CELL := WorldData.CELL
const MOST := 48
## How blurred a shadow is: pixels a world unit of height, and at most.
const BLUR_RISE := 1.5
const BLUR_MOST := 7.7
## The energies of the sun and the moon their shadows are full at (Sky), and how dark the moon's are beside the sun's.
const SUN_FULL := 0.85
const MOON_FULL := 0.35
const MOON_DARK := 0.9
## Under a closed sky the shadows all but melt (KiteView.shadow_sun).
const CLOUDS_MELT := 0.8
## Lower than this over the horizon (the sine of its height) the light throws none here: too far off.
const LOW := 0.2
## The ground is taken as the lower of two columns so many cells apart: a trunk stands in one of them at most.
const BESIDE := 4

var _n := 0
var _light := Vector3.UP
var _dark := 0.0
var _world


## For a kind with the picture `tex` of `frames` frames across and `rows` rows.
func _init(tex: Texture2D, frames: int, rows: int) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = ShadeShader
	# Over the water and what swims in it, under the birds.
	mat.render_priority = 2
	mat.set_shader_parameter("sprite_texture", tex)
	mat.set_shader_parameter("frames", Vector2(frames, rows))
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	visible = false
	# They are put in world coordinates anywhere round the view.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))


## A new frame: the light as `sky` (Sky) has it now, over `world`.
func begin(sky, world) -> void:
	_n = 0
	_world = world
	_light = PixelView.light_dir(sky.to_sun)
	var full: float = SUN_FULL if sky.sun_height > 0.0 else MOON_FULL / MOON_DARK
	_dark = clampf(sky.sun.light_energy / full, 0.0, 1.0) * sky.sun.shadow_opacity * (1.0 - CLOUDS_MELT * sky.game.clock.overcast())
	if _light.y < LOW or not sky.sun.shadow_enabled:
		_dark = 0.0


## The shadow of a bird whose middle is at world point `at`, `high` world units over the ground: frame `col` of row `row`,
## mirrored with `flip`.
func add(at: Vector3, high: float, col: int, row: int, flip: bool) -> void:
	if _dark <= 0.02 or _n >= MOST:
		return
	# The light shines in the drawn world: down along it to the ground there, looked at twice, for the land is not flat.
	var from := PixelView.shear(at)
	var ground := at.y - high
	var spot := Vector3.ZERO
	for i in 2:
		spot = PixelView.unshear_dir(from - _light * ((at.y - ground) / _light.y))
		ground = ground_at(_world, spot.x, spot.z)
	spot = PixelView.unshear_dir(from - _light * ((at.y - ground) / _light.y))
	multimesh.set_instance_transform(_n, Transform3D(Basis.IDENTITY, spot))
	var blur := minf((at.y - ground) * BLUR_RISE, BLUR_MOST)
	multimesh.set_instance_custom_data(_n, Color(col, row, blur, -_dark if flip else _dark))
	_n += 1


## The frame's shadows are all given (none when it did not begin).
func finish() -> void:
	multimesh.visible_instance_count = _n
	visible = _n > 0
	_n = 0


## The height of the ground at world point (x, z) of `world`, or of the water over it (world units); beside a tree's trunk.
static func ground_at(world, x: float, z: float) -> float:
	var cx := floori(x / CELL)
	var cz := floori(z / CELL)
	return minf(_top(world, cx, cz), _top(world, cx + BESIDE, cz))


static func _top(world, cx: int, cz: int) -> float:
	var y: int = world.surface_y(cx, cz)
	if y >= 0:
		return y * CELL
	var top: int = world.top_level(world.water_col(cx, cz))
	return (top + world.water_top(top)) * CELL
