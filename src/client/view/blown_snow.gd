extends MeshInstance3D
## The ground blizzard: trickles of snow that run over the ground with the wind, flow round the snowdrifts and curl in
## their lee and at the foot of walls. A trickle's way is worked out once, as it is born (`_way`), and laid as a ribbon
## into its own place of one mesh; the shader (blown_snow.gdshader) runs the snow along it.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Drifts := preload("res://src/shared/world/drifts.gd")
const BlownShader := preload("res://shaders/blown_snow.gdshader")

const CELL := WorldData.CELL
## Trickles at most, points of a way, world units between two points.
const MOST := 130
const POINTS := 64
const STEP := 0.4
## Bytes of a vertex's attributes: COLOR, UV, UV2.
const ATTR := 20

var game
var clock_now := 0.0
var _born := PackedFloat32Array()
var _ends := PackedFloat32Array()
var _wait := 0.0
var _mat := ShaderMaterial.new()
var _mesh := ArrayMesh.new()
var _rng := RandomNumberGenerator.new()
## The mounds round the way being laid: [middle, half length (x), half width (y), turn, height].
var _mounds := {}


func _init(g) -> void:
	game = g
	_rng.seed = 4242


func _ready() -> void:
	_mat.shader = BlownShader
	_ends.resize(MOST)
	_ends.fill(-1.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var n := MOST * POINTS * 2
	var verts := PackedVector3Array()
	verts.resize(n)
	var uv := PackedVector2Array()
	uv.resize(n)
	var col := PackedColorArray()
	col.resize(n)
	var index := PackedInt32Array()
	for s in MOST:
		for p in POINTS - 1:
			var a := (s * POINTS + p) * 2
			index.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv.duplicate()
	arrays[Mesh.ARRAY_INDEX] = index
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	_mesh.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	mesh = _mesh
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `power` 0..1: how hard the snow blows; `wind` its way and gusts (Sky.wind_now).
func update(delta: float, power: float, wind: Vector2, light: Color) -> void:
	visible = power > 0.0
	if not visible or game.world == null or game.player == null:
		return
	clock_now += delta
	_mat.set_shader_parameter("now", clock_now)
	_mat.set_shader_parameter("strength", 0.75 + 0.25 * power)
	_mat.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	# The side the viewer is on: the ribbon's across is the wind turned a quarter to the right (see _lay).
	var across := Vector2(-wind.y, wind.x).normalized()
	_mat.set_shader_parameter("near_side", 0.1 * signf(across.dot(PixelView.up)))
	_wait -= delta * power * clampf(wind.length() / 2.2, 0.35, 1.6)
	if _wait <= 0.0:
		_wait += _rng.randf_range(0.055, 0.14)
		_gust(wind.normalized())


## A breath of wind: a few trickles side by side, one a little behind another.
func _gust(dir: Vector2) -> void:
	var half := Vector2(game.view.image_size) / PixelView.PIXELS_PER_UNIT * 0.5
	var at := Vector2(game.player.position.x, game.player.position.z)
	var reach := Vector2(half.x + 3.0, half.y * 1.35 + 3.0)
	var spot := at + PixelView.right * _rng.randf_range(-reach.x, reach.x) + PixelView.up * _rng.randf_range(-reach.y, reach.y) - dir * 7.0
	var side := Vector2(-dir.y, dir.x)
	for i in _rng.randi_range(2, 4):
		var s := _free()
		if s < 0:
			return
		_lay(s, spot + side * (i * _rng.randf_range(0.5, 1.1)) - dir * _rng.randf_range(0.0, 3.0), dir, _rng.randf_range(0.0, 0.5))


func _free() -> int:
	for s in MOST:
		if _ends[s] < clock_now:
			return s
	return -1


func _lay(slot: int, from: Vector2, dir: Vector2, later: float) -> void:
	var way := _way(from, dir)
	var n := way.size()
	if n < 8:
		return
	var pace := _rng.randf_range(4.6, 7.0)
	var far := PackedFloat32Array([0.0])
	for i in n - 1:
		far.append(far[i] + way[i].distance_to(way[i + 1]))
	var length := far[n - 1]
	var size := minf(_rng.randf_range(6.0, 12.0), length)
	var width := _rng.randf_range(0.7, 1.3)
	var born := clock_now + later
	_ends[slot] = born + (length + size) / pace
	var col := Color(_rng.randf(), pace / 16.0, size / 16.0, _rng.randf_range(0.7, 1.0))
	var verts := PackedVector3Array()
	var attr := PackedByteArray()
	attr.resize(POINTS * 2 * ATTR)
	verts.resize(POINTS * 2)
	var k := 0
	for i in POINTS:
		var j := mini(i, n - 1)
		var a: Vector3 = way[maxi(j - 1, 0)]
		var b: Vector3 = way[mini(j + 1, n - 1)]
		var d := Vector2(b.x - a.x, b.z - a.z).normalized()
		var w := width * (1.0 if j < n - 20 else lerpf(1.0, 0.4, (j - n + 20) / 19.0))
		var out := Vector3(-d.y, 0.0, d.x) * w
		for side in 2:
			var e: float = side * 2.0 - 1.0
			verts[i * 2 + side] = way[j] + out * e
			attr.encode_u8(k, col.r8)
			attr.encode_u8(k + 1, col.g8)
			attr.encode_u8(k + 2, col.b8)
			attr.encode_u8(k + 3, col.a8)
			attr.encode_float(k + 4, far[j])
			attr.encode_float(k + 8, e)
			attr.encode_float(k + 12, born)
			attr.encode_float(k + 16, length)
			k += ATTR
	_mesh.surface_update_vertex_region(0, slot * POINTS * 2 * 12, verts.to_byte_array())
	_mesh.surface_update_attribute_region(0, slot * POINTS * 2 * ATTR, attr)


## The way of a trickle from `from` with the wind `dir`: points STEP apart on the ground.
func _way(from: Vector2, dir: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var p := from
	var h := _ground(p)
	if is_nan(h):
		return out
	var y := h
	var phase := _rng.randf() * TAU
	var wave := _rng.randf_range(0.35, 0.7)
	var sway := _rng.randf_range(0.15, 0.4)
	var side := Vector2(-dir.y, dir.x)
	var curl := 0.0
	var turned := 0.0
	var turns := _rng.randf_range(0.55, 1.1)
	var loose := _rng.randf_range(0.22, 0.5)
	var head := dir
	var near := _near_mounds(p + dir * 9.0, 11.0)
	var may_curl := {}
	for i in POINTS:
		if curl == 0.0 and i > 46:
			break
		out.append(Vector3(p.x, y + 0.04, p.y))
		if curl != 0.0:
			# Round and round, tighter and tighter, the air lifting it a little.
			head = head.rotated(curl * 0.4)
			turned += absf(curl) * 0.4
			curl *= 1.02
			y += 0.005
			# Carried on downwind as it turns: a curl drawn out, no snail.
			p += (head * 0.85 + dir * loose) * STEP * 0.4
			if turned > TAU * turns:
				break
			continue
		var want := dir.rotated(sway * sin(i * STEP * wave + phase) + 0.12 * sin(i * STEP * 1.9 + phase * 2.0))
		var top := 0.0
		var aside := 0.0
		for m: Array in near:
			var q: Vector2 = p - m[0]
			var a := q.dot(m[3])
			var b := q.dot(Vector2(-m[3].y, m[3].x))
			var r := sqrt(a * a / (m[1] * m[1]) + b * b / (m[2] * m[2]))
			if r < 1.0:
				top = maxf(top, m[4] * Drifts.profile(r))
			if r < 2.4 and m[4] > 0.12:
				var across := q.dot(side)
				var ahead := q.dot(dir)
				# Round it: pushed aside before it, drawn in again behind it.
				var push := (1.0 - r / 2.4) * 1.5 * (1.0 if ahead < 0.1 else -0.8)
				aside += (1.0 if across >= 0.0 else -1.0) * push
				if ahead > m[1] * 0.35 and not may_curl.has(m):
					may_curl[m] = true
					if _rng.randf() < 0.6 and i > 6 and i < POINTS - 26:
						curl = -(1.0 if across >= 0.0 else -1.0) * _rng.randf_range(0.42, 0.6)
		# Never more across the wind than along it, however many drifts lie together.
		want += side * clampf(aside, -0.8, 0.8)
		head = head.lerp(want.normalized(), 0.55).normalized()
		var next := p + head * STEP
		h = _ground(next)
		if is_nan(h):
			break
		if h > y + CELL * 1.3:
			# A wall or a trunk: aside where the way is open, else it curls at its foot.
			var open := false
			for t: float in [0.9, -0.9]:
				var way := next - p
				var h2 := _ground(p + way.rotated(t))
				if not is_nan(h2) and h2 <= y + CELL * 1.3:
					head = head.rotated(t)
					next = p + head * STEP
					h = h2
					open = true
					break
			if not open or _rng.randf() < 0.12:
				curl = 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0)
				if not open:
					head = -head
					continue
		p = next
		# Blown off a crest it comes down slowly.
		y = maxf(h + top, y - 0.35 * STEP)
	return out


## The ground's top at `p`, world units; NAN over open water and where nothing is made.
func _ground(p: Vector2) -> float:
	var w = game.world
	var x := p.x / CELL
	var z := p.y / CELL
	if w.chunk_at(floori(x), floori(z)) == null:
		return NAN
	var top: float = w.ground_height(x, z)
	if w.get_cell(floori(x), floori(top - 0.01), floori(z)) == Mat.WATER and w.surface_y(floori(x), floori(z)) <= 0:
		return NAN
	return top * CELL


func _near_mounds(mid: Vector2, reach: float) -> Array:
	var out := []
	var size: float = WorldData.CHUNK * CELL
	for cz in range(floori((mid.y - reach) / size), floori((mid.y + reach) / size) + 1):
		for cx in range(floori((mid.x - reach) / size), floori((mid.x + reach) / size) + 1):
			for m: Array in _mounds_of(Vector2i(cx, cz)):
				if m[0].distance_to(mid) < reach + m[1]:
					out.append(m)
	return out


func _mounds_of(key: Vector2i) -> Array:
	if _mounds.has(key):
		return _mounds[key]
	var out := []
	if game.world.chunk_at(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK) == null:
		return out
	for b in Drifts.BANDS:
		var buf: PackedFloat32Array = Drifts.shared_band(game.world, key, b)[1]
		for i in range(0, buf.size(), 12):
			var x := Vector2(buf[i], buf[i + 8])
			var z := Vector2(buf[i + 2], buf[i + 10])
			out.append([Vector2(buf[i + 3], buf[i + 11]), x.length() * 0.5, z.length() * 0.5, x.normalized(), buf[i + 5]])
	_mounds[key] = out
	return out
