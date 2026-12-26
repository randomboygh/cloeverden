extends MeshInstance3D
## The falling snow: one mesh of flakes, each worked out by the shader (snowfall.gdshader) from the snow's own clock and
## how far the wind has carried it, so the CPU moves none. How many fall goes by how hard it snows (`fall`).

const SnowfallShader := preload("res://shaders/snowfall.gdshader")

## Flakes at most, and how high over the player's feet they come from (world units).
const MOST := 1400
const HIGH := 10.0
## The snow is carried this fast by a still air and by a wind of 1, world units a second.
const CARRIED := Vector2(0.1, 0.55)
const LAMPS := 4
## Flakes over a unit of the ground in the thickest snow, and how far past the view's edges they fall (world units).
const THICK := 1.6
const PAST := 3.0

var _now := 0.0
var _carried := Vector2.ZERO
var _mat := ShaderMaterial.new()


func _ready() -> void:
	_mat.shader = SnowfallShader
	# After the trees, which are drawn among the transparent things too and would cover the flakes before them.
	_mat.render_priority = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var places := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in MOST:
		var place := Vector2(rng.randf(), rng.randf())
		var own := Color(rng.randf(), rng.randf(), rng.randf(), float(i) / MOST)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(Vector3(c.x - 0.5, 0.5 - c.y, 0.0))
			uvs.append(c)
			places.append(place)
			colors.append(own)
		index.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = places
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var flakes := ArrayMesh.new()
	flakes.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	flakes.custom_aabb = AABB(Vector3(-1e6, -1e3, -1e6), Vector3(2e6, 2e3, 2e6))
	mesh = flakes
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Moves the snow on: `fall` how many of the flakes fall (0..1), `view` the screen plane's middle, `ground` the height the
## player stands on, `wind` its way and strength, `light` of the sky, `lamps` the fires near ([place, reach, power]).
func update(delta: float, fall: float, view: Vector2, ground: float, wind: Vector2, light: float, lamps: Array, seen: Vector2) -> void:
	visible = fall > 0.0
	if not visible:
		return
	_now += delta
	var drift := wind.normalized() * CARRIED.x + wind * CARRIED.y
	_carried += drift * delta
	var top := ground + HIGH
	var box := seen + Vector2(PAST, PAST + HIGH)
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("carried", _carried)
	_mat.set_shader_parameter("drift", drift)
	_mat.set_shader_parameter("middle", Vector3(view.x, top, view.y + ground + HIGH * 0.4))
	_mat.set_shader_parameter("share", fall * minf(box.x * box.y * THICK / MOST, 1.0))
	_mat.set_shader_parameter("box", box)
	_mat.set_shader_parameter("light", light)
	var at := PackedVector4Array()
	var power := Vector4.ZERO
	for i in LAMPS:
		if i < lamps.size():
			var p: Vector3 = lamps[i][0]
			at.append(Vector4(p.x, p.y, p.z, lamps[i][1]))
			power[i] = lamps[i][2]
		else:
			at.append(Vector4.ZERO)
	_mat.set_shader_parameter("lamps", at)
	_mat.set_shader_parameter("lamp_power", power)


## The look of the flakes: the shares of big and middling ones, how fast and how wide they come down.
func set_flakes(sizes: Vector2, falls: Vector2, sways: Vector2) -> void:
	_mat.set_shader_parameter("sizes", sizes)
	_mat.set_shader_parameter("falls", falls)
	_mat.set_shader_parameter("sways", sways)
