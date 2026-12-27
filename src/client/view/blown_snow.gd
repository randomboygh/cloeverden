extends MeshInstance3D
## The ground blizzard (the user's pick, 2026-12-26): trickles of snow that a strong winter wind drives along the ground
## (Clock.blown_snow), round the snowdrifts, curling in their lee and at the foot of walls. A trickle's way is worked
## out once, as it is born (`Way`), a few points a frame, and laid as a ribbon into its own place of one mesh, so all of
## them are one draw; the shader (blown_snow.gdshader) runs the snow along it. A picture of the client only (each player
## sees their own). Held and stepped by NatureEffects; hidden in «Что рисуется» as its `effects: ground blizzard`.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Drifts := preload("res://src/shared/world/drifts.gd")
const BlownShader := preload("res://shaders/blown_snow.gdshader")

const CELL := WorldData.CELL
## Trickles at most, the points of a way, how many of them it runs before a curl, and the world units between two.
const MOST := 100
const POINTS := 46
const RUN := 30
const STEP := 0.6
## A turn of a curl goes in steps this share of STEP long.
const CURL_STEP := 0.32
## Bytes of a vertex's place and of its attributes (COLOR, UV, UV2) in the mesh's buffers.
const PLACE := 12
const ATTR := 20
## Seconds between two breaths of the wind, in a full wind, and the trickles a breath brings.
const BREATH := Vector2(0.06, 0.16)
const BREATH_BRINGS := Vector2i(2, 4)
## With this many trickles waiting to be laid (a slow device lays fewer than the wind brings) no more are asked for.
const WAITING := 6
## What a trickle is: its pace (world units a second), the length of the snow running along it, half its width, how thick.
const PACE := Vector2(4.6, 7.0)
const LENGTH := Vector2(6.0, 12.0)
const WIDTH := Vector2(0.7, 1.3)
const THICK := Vector2(0.7, 1.0)
## Points of a way worked out a frame: a phone is some ten times slower than a PC, where a whole way takes half a millisecond.
const POINTS_A_FRAME := 14
## The share of the trickles that take a way another has run already (the snow keeps to its channels, and a way worked out
## anew costs far more), not sooner than REST seconds after it; the last WAYS ways are kept.
const AGAIN := 0.65
const REST := 3.0
const WAYS := 36
## The pace and the length are told in a byte as a share of this (blown_snow.gdshader TOLD).
const TOLD := 16.0
## A trickle starts this far upwind of where it is to be seen.
const UPWIND := 7.0
## How high a ledge the snow is blown over, world units; a higher one is a wall. How fast it comes down behind a crest.
const CLIMB := 0.65
const SINKS := 0.35
## Drifts turn a trickle aside from this many times their size off, those higher than LOW (world units).
const ROUND := 2.4
const LOW := 0.12
## The share of the trickles passing a drift that curl in its lee.
const CURLS := 0.6
## How far aside of its way, straight with the wind, a trickle may come (world units).
const BESIDE := 2.0
## The drifts read of a chunk are read anew after this many seconds, those of KEPT chunks kept at most.
const FRESH := 40.0
const KEPT := 96

var game
## Blowing at its fullest whatever the weather and the season (the benchmark's novelties).
var held := false
## The trickles' own clock, seconds; it starts anew with each ground blizzard.
var _now := 0.0
## When each trickle of the mesh is over.
var _ends := PackedFloat32Array()
var _wait := 0.0
## The trickles still to be laid: [where from (x, z), seconds till it starts], and the wind they go with.
var _to_lay: Array[Array] = []
var _dir := Vector2.RIGHT
## The ways worked out last: [points, when one may take it again], and those taken again, still to be laid: [points,
## seconds till the snow sets out].
var _ways: Array[Array] = []
var _again: Array[Array] = []
## The way being worked out now and the seconds till its snow sets out, null for none.
var _way: Way = null
var _later := 0.0
var _mat := ShaderMaterial.new()
var _mesh := ArrayMesh.new()
var _rng := RandomNumberGenerator.new()
## The drifts of a chunk: [when they were read, the drifts], each drift [middle (x, z), half its
## length, half its width, the way its length lies, height, the square of how far off it is felt].
var _drifts := {}
## The chunks whose drifts are to be read (a band a frame), and what is read so far of the first of them.
var _asked: Array[Vector2i] = []
var _bands := 0
var _reading := []


func _init(g) -> void:
	game = g


func _ready() -> void:
	_mat.shader = BlownShader
	_ends.resize(MOST)
	_ends.fill(-1.0)
	var count := MOST * POINTS * 2
	var verts := PackedVector3Array()
	verts.resize(count)
	var uvs := PackedVector2Array()
	uvs.resize(count)
	var colors := PackedColorArray()
	colors.resize(count)
	var index := PackedInt32Array()
	for slot in MOST:
		for p in POINTS - 1:
			var a := (slot * POINTS + p) * 2
			index.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uvs.duplicate()
	arrays[Mesh.ARRAY_INDEX] = index
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	# It lies round the player wherever they go: never culled.
	_mesh.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	mesh = _mesh
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Steps the trickles by `delta` seconds: `power` 0..1 how hard the snow is blown (Clock.blown_snow), `wind` where it
## blows and its gusts (Sky.wind_now), `sky` Sky.
func update(delta: float, power: float, wind: Vector2, sky) -> void:
	if power <= 0.0 or game.world == null or game.player == null or game.view == null:
		if visible:
			visible = false
			_forget()
		return
	visible = true
	_now += delta
	if wind.length() > 0.01:
		_dir = wind.normalized()
	_mat.set_shader_parameter(&"now", _now)
	PixelView.give(_mat, &"strength", snappedf(0.6 + 0.4 * power, 0.02))
	PixelView.give(_mat, &"light", snappedf(clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0), 0.01))
	# Which side of a ribbon the viewer is on: across it is the wind turned a quarter (_lay).
	PixelView.give(_mat, &"near_side", signf(Vector2(-_dir.y, _dir.x).dot(PixelView.up)))
	_wait -= delta * power * clampf(wind.length() / 2.2, 0.35, 1.6)
	if _wait <= 0.0:
		_wait = _rng.randf_range(BREATH.x, BREATH.y)
		if _to_lay.size() < WAITING:
			_breathe()
	if not _asked.is_empty():
		_read_band()
	if _way == null and not _to_lay.is_empty():
		var next: Array = _to_lay.pop_back()
		_later = next[1]
		_way = Way.new(self, next[0], _dir)
	if _way != null and _way.go(POINTS_A_FRAME):
		var slot := _free()
		if slot >= 0:
			_lay(slot, _way.points, _later)
		if _way.points.size() > RUN / 2:
			_ways.append([_way.points, _now + REST])
			if _ways.size() > WAYS:
				_ways.pop_front()
		_way = null
	elif not _again.is_empty():
		var one: Array = _again.pop_back()
		var slot := _free()
		if slot >= 0:
			_lay(slot, one[0], one[1])


## The mesh with no trickle on it, for the next ground blizzard.
func _forget() -> void:
	_now = 0.0
	_ends.fill(-1.0)
	_to_lay.clear()
	_ways.clear()
	_again.clear()
	_way = null
	_asked.clear()
	_bands = 0
	_reading = []
	_drifts.clear()
	var none := PackedByteArray()
	none.resize(MOST * POINTS * 2 * PLACE)
	_mesh.surface_update_vertex_region(0, 0, none)


## A breath of the wind somewhere on the screen: a few trickles side by side, one a little behind another.
func _breathe() -> void:
	var half := Vector2(game.view.image_size) / PixelView.PIXELS_PER_UNIT * 0.5
	var reach := maxf(half.x, half.y) + 3.0
	var spot := Vector2(game.player.position.x, game.player.position.z) - _dir * UPWIND \
		+ PixelView.right * _rng.randf_range(-1.0, 1.0) * (half.x + 3.0) + PixelView.up * _rng.randf_range(-1.35, 1.35) * (half.y + 2.0)
	var side := Vector2(-_dir.y, _dir.x)
	for i in _rng.randi_range(BREATH_BRINGS.x, BREATH_BRINGS.y):
		if _rng.randf() < AGAIN:
			var points := _run_before(reach)
			if not points.is_empty():
				_again.append([points, _rng.randf_range(0.0, 0.5)])
				continue
		_to_lay.append([spot + side * i * _rng.randf_range(0.5, 1.1) - _dir * _rng.randf_range(0.0, 3.0), _rng.randf_range(0.0, 0.5)])


## A way run before by the player (its middle within `reach` world units) that has rested, empty for none.
func _run_before(reach: float) -> PackedVector3Array:
	if _ways.is_empty():
		return PackedVector3Array()
	var from := _rng.randi() % _ways.size()
	for k in _ways.size():
		var one: Array = _ways[(from + k) % _ways.size()]
		var mid: Vector3 = one[0][one[0].size() / 2]
		if one[1] <= _now and Vector2(mid.x - game.player.position.x, mid.z - game.player.position.z).length() < reach:
			one[1] = _now + REST
			return one[0]
	return PackedVector3Array()


## A place in the mesh whose trickle is over, -1 for none.
func _free() -> int:
	for slot in MOST:
		if _ends[slot] < _now:
			return slot
	return -1


## Lays a ribbon along `points` into place `slot` of the mesh, its snow setting out `later` seconds from now.
func _lay(slot: int, points: PackedVector3Array, later: float) -> void:
	var n := points.size()
	if n < 8:
		return
	var far := PackedFloat32Array([0.0])
	for i in n - 1:
		far.append(far[i] + points[i].distance_to(points[i + 1]))
	var length := far[n - 1]
	var pace := _rng.randf_range(PACE.x, PACE.y)
	var size := minf(_rng.randf_range(LENGTH.x, LENGTH.y), length)
	var width := _rng.randf_range(WIDTH.x, WIDTH.y)
	var born := _now + later
	_ends[slot] = born + (length + size) / pace
	var told := Color(_rng.randf(), pace / TOLD, size / TOLD, _rng.randf_range(THICK.x, THICK.y)).to_abgr32()
	var verts := PackedVector3Array()
	verts.resize(POINTS * 2)
	var attr := PackedByteArray()
	attr.resize(n * 2 * ATTR)
	var k := 0
	# The points past its end all lie on the last one: nothing of them is drawn.
	verts.fill(points[n - 1])
	for j in n:
		var a := points[maxi(j - 1, 0)]
		var b := points[mini(j + 1, n - 1)]
		var along := Vector2(b.x - a.x, b.z - a.z).normalized()
		# Drawn together towards its end, where it curls.
		var w := width * (1.0 if j < n - 15 else lerpf(1.0, 0.4, (j - n + 15) / 14.0))
		var out := Vector3(-along.y, 0.0, along.x) * w
		for side in 2:
			var edge := side * 2.0 - 1.0
			verts[j * 2 + side] = points[j] + out * edge
			attr.encode_u32(k, told)
			attr.encode_float(k + 4, far[j])
			attr.encode_float(k + 8, edge)
			attr.encode_float(k + 12, born)
			attr.encode_float(k + 16, length)
			k += ATTR
	_mesh.surface_update_vertex_region(0, slot * POINTS * 2 * PLACE, verts.to_byte_array())
	_mesh.surface_update_attribute_region(0, slot * POINTS * 2 * ATTR, attr)


## The way of a trickle from a point (x, z) with the wind: points on the ground, in world units, that wave a little, go
## round the drifts and curl behind some of them or before a wall; it ends at open water and where no land is made.
class Way:
	var points := PackedVector3Array()
	var _of
	var _dir: Vector2
	var _side: Vector2
	var _at: Vector2
	## How high it is now, world units, and where it heads.
	var _y: float
	var _head: Vector2
	var _phase: float
	var _wave: float
	var _sway: float
	## How sharply it curls (0: it runs on), how far round it has come and is to come, how far the wind carries it meanwhile.
	var _curl := 0.0
	var _turned := 0.0
	var _turns: float
	var _loose: float
	## The drifts it may come by, and those it has passed.
	var _near: Array
	var _passed := {}

	func _init(of, from: Vector2, dir: Vector2) -> void:
		_of = of
		_at = from
		_dir = dir
		_side = Vector2(-dir.y, dir.x)
		_head = dir
		_y = of._ground(from)
		var rng: RandomNumberGenerator = of._rng
		_phase = rng.randf() * TAU
		_wave = rng.randf_range(0.35, 0.7) * STEP
		_sway = rng.randf_range(0.15, 0.4)
		_turns = rng.randf_range(0.55, 1.1) * TAU
		_loose = rng.randf_range(0.22, 0.5)
		_near = of._drifts_near(from, dir)

	## Works out the next `count` points; true once the way is whole.
	func go(count: int) -> bool:
		for i in count:
			if is_nan(_y) or points.size() >= POINTS or (_curl == 0.0 and points.size() >= RUN):
				return true
			points.append(Vector3(_at.x, _y + 0.04, _at.y))
			if not (_run() if _curl == 0.0 else _turn()):
				return true
		return false

	## A step of a curl, tighter and tighter, the wind carrying it on as it turns: a curl drawn out, no snail. False at its end.
	func _turn() -> bool:
		_head = _head.rotated(_curl * CURL_STEP)
		_turned += absf(_curl) * CURL_STEP
		_curl *= 1.02
		_y += 0.005
		_at += (_head * 0.85 + _dir * _loose) * STEP * CURL_STEP
		return _turned <= _turns

	## A step along the ground; false where the way ends.
	func _run() -> bool:
		var i := points.size()
		var want := _dir.rotated(_sway * sin(i * _wave + _phase) + 0.12 * sin(i * _wave * 3.6 + _phase * 2.0))
		var top := 0.0
		var aside := 0.0
		for n in _near.size():
			var m: Array = _near[n]
			var q: Vector2 = _at - m[0]
			if q.length_squared() > m[5]:
				continue
			var lies: Vector2 = m[3]
			var r := Vector2(q.dot(lies) / m[1], (lies.x * q.y - lies.y * q.x) / m[2]).length()
			if r < 1.0:
				top = maxf(top, m[4] * Drifts.profile(r))
			if r < ROUND and m[4] > LOW:
				var hand := 1.0 if q.dot(_side) >= 0.0 else -1.0
				var ahead := q.dot(_dir)
				# Pushed aside before it, drawn in again behind it.
				aside += hand * (1.0 - r / ROUND) * (1.5 if ahead < 0.1 else -1.2)
				if ahead > m[1] * 0.35 and not _passed.has(n):
					_passed[n] = true
					if i > 5 and _of._rng.randf() < CURLS:
						_curl = -hand * _of._rng.randf_range(0.42, 0.6)
		# Never more across the wind than along it, however many drifts lie together.
		want += _side * clampf(aside, -0.8, 0.8)
		_head = _head.lerp(want.normalized(), 0.55).normalized()
		var next := _at + _head * STEP
		var ground: float = _of._ground(next)
		if is_nan(ground):
			return false
		if ground > _y + CLIMB:
			# A wall or a trunk: past it where there is a way, else it curls back at its foot.
			for turn: float in [0.9, -0.9]:
				var beside: float = _of._ground(_at + (next - _at).rotated(turn))
				if not is_nan(beside) and beside <= _y + CLIMB:
					_head = _head.rotated(turn)
					next = _at + _head * STEP
					ground = beside
					break
			if ground > _y + CLIMB:
				_curl = 0.5 if _of._rng.randf() < 0.5 else -0.5
				_head = -_head
				return true
		_at = next
		_y = maxf(ground + top, _y - SINKS * STEP)
		return true


## The top of the ground at `p` (x, z), world units; NAN over open water and where no land is made.
func _ground(p: Vector2) -> float:
	var x := p.x / CELL
	var z := p.y / CELL
	if game.world.chunk_at(floori(x), floori(z)) == null:
		return NAN
	var top: float = game.world.ground_height(x, z)
	return top * CELL if top >= 0.0 else NAN


## The drifts a trickle from `from` with the wind `dir` may come by, in the chunks read already; the others are asked for.
func _drifts_near(from: Vector2, dir: Vector2) -> Array:
	var out := []
	var size := WorldData.CHUNK * CELL
	var side := Vector2(-dir.y, dir.x)
	var box := Rect2(from, Vector2.ZERO).expand(from + dir * RUN * STEP).grow(BESIDE)
	for cz in range(floori(box.position.y / size), floori(box.end.y / size) + 1):
		for cx in range(floori(box.position.x / size), floori(box.end.x / size) + 1):
			var key := Vector2i(cx, cz)
			var known: Array = _drifts.get(key, [])
			if (known.is_empty() or _now - known[0] > FRESH) and not _asked.has(key):
				_asked.append(key)
			if known.is_empty():
				continue
			for m: Array in known[1]:
				var off: Vector2 = m[0] - from
				if absf(off.dot(side)) < BESIDE + m[1]:
					out.append(m)
	return out


## Reads a band of the drifts of the chunk asked for first (Drifts.shared_band, the ones the bodies stand on).
func _read_band() -> void:
	var key := _asked[0]
	if _bands < Drifts.BANDS and game.world.chunk_at(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK) != null:
		var buf: PackedFloat32Array = Drifts.shared_band(game.world, key, _bands)[1]
		for i in range(0, buf.size(), 12):
			# The rows of the mound's transform (Drifts._put).
			var along := Vector2(buf[i], buf[i + 8])
			_reading.append([Vector2(buf[i + 3], buf[i + 11]), along.length() * 0.5, Vector2(buf[i + 2], buf[i + 10]).length() * 0.5,
				along.normalized(), buf[i + 5], pow(ROUND * maxf(along.length(), Vector2(buf[i + 2], buf[i + 10]).length()) * 0.5, 2.0)])
		_bands += 1
		if _bands < Drifts.BANDS:
			return
	_asked.pop_front()
	if _drifts.size() >= KEPT:
		_drifts.erase(_drifts.keys()[0])
	# Last in the order again, so the ones read long ago are dropped first.
	_drifts.erase(key)
	_drifts[key] = [_now, _reading]
	_reading = []
	_bands = 0
