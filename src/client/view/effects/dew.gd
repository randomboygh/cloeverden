extends Node3D
## A clear morning's dew (the user's pick, decision 323, item 13): the spiders' webs between the bushes, strung with
## drops, and the brightest glints over the grass. The drops on the grass itself are grass.gdshader's (`dew`); how much
## of it all there is says Sky.dew. Held and stepped by Effects.
## Where webs hang and which are torn is the rule's (src/shared/game/nature/dew.gd). All of them are one MultiMesh (web.gdshader):
## those of the chunks round the view, looked for anew as it comes to another chunk and every LOOK seconds; one torn before
## the eyes (seen within TEAR_LOOK) parts in the middle, hangs down to its bushes and is gone in PARTS seconds.

const DewRule := preload("res://src/shared/game/nature/dew.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WebShader := preload("res://shaders/web.gdshader")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
const LOOK := 4.0
const TEAR_LOOK := 0.1
const PARTS := 1.1
const MOST := 48
## How far from the view's middle webs are looked for, in chunks.
const REACH := 2
## The pictures: PICTURES of them one under another, SIZE texels each.
const SIZE := Vector2i(80, 20)
const PICTURES := 8
## How dense a spoke and a ring of a web are (the picture's alpha; a drop's is 1).
const SPOKE := 0.3
const RING := 0.55
## The brightest glints at once with all the dew lying (fewer as it dries, Effects), and the sun's light they need. Few and
## small (the user's pick, 2026-12-28): more of them, or bigger, read as signs on the ground.
const GLINTS := 5
const SUNNY := 0.25

## The world the webs hang in (WorldData) and its clock, given by Effects.
var world
var clock
## The webs shown now (DewRule.webs_of).
var webs := []
## Those that part now: [the web, how far it has come, 0..1].
var parting := []
var _webs: MultiMeshInstance3D
var _glints: CPUParticles3D
var _near := []
var _home := Vector2i.MAX
var _look := 0.0
var _tear := 0.0


## `glints` an emitter of stars (Effects).
func _init(glints: CPUParticles3D) -> void:
	_glints = glints


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WebShader
	mat.set_shader_parameter("webs", _pictures())
	mat.set_shader_parameter("size", Vector2(SIZE))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, SIZE.y * PX)
	quad.center_offset = Vector3(0.0, SIZE.y * 0.5 * PX, 0.0)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	_webs = MultiMeshInstance3D.new()
	_webs.multimesh = mm
	_webs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_webs.extra_cull_margin = 64.0
	add_child(_webs)


## `dew` how much of it lies, `sun` the sun's light, `at` the world point the view looks at.
func update(delta: float, dew: float, sun: float, at: Vector3, on: bool) -> void:
	on = on and dew > 0.02 and world != null
	_webs.visible = on
	_glints.emitting = on and sun > SUNNY and not _glints.emission_points.is_empty()
	if not on:
		webs = []
		parting = []
		_home = Vector2i.MAX
		return
	_look -= delta
	_tear -= delta
	var home := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	if _look <= 0.0 or home != _home:
		_look = LOOK
		_home = home
		_near = []
		for z in range(-REACH, REACH + 1):
			for x in range(-REACH, REACH + 1):
				_near.append_array(DewRule.webs_of(world, home + Vector2i(x, z)))
		_strew(at)
		_tear = 0.0
	if _tear <= 0.0:
		_tear = TEAR_LOOK
		var whole := _near.filter(func(web: Array) -> bool: return not DewRule.torn(world, clock, web[0]))
		if whole != webs:
			var left := {}
			for web: Array in whole:
				left[web[0]] = true
			for web: Array in webs:
				if not left.has(web[0]) and DewRule.torn(world, clock, web[0]):
					parting.append([web, 0.0])
			webs = whole
			_hang()
	if not parting.is_empty():
		for one: Array in parting:
			one[1] += delta / PARTS
		parting = parting.filter(func(one: Array) -> bool: return one[1] < 1.0)
		_hang()


func _hang() -> void:
	var mm := _webs.multimesh
	# The parting ones first: they are the ones looked at.
	var n := mini(parting.size() + webs.size(), MOST)
	for i in n:
		var parted: float = parting[i][1] if i < parting.size() else 0.0
		var web: Array = parting[i][0] if i < parting.size() else webs[i - parting.size()]
		var way: Vector3 = web[2] - web[1]
		var foot: Vector3 = (web[1] + web[2]) * 0.5
		foot.y = minf(web[1].y, web[2].y) + PX
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(way.x, 0.0, way.z), Vector3.UP, Vector3(-way.z, 0.0, way.x).normalized()), foot))
		mm.set_instance_custom_data(i, Color(minf(floorf(web[3] * PICTURES), PICTURES - 1), web[3], parted, Vector2(way.x, way.z).length() / PX))
	mm.visible_instance_count = n


## The points the brightest glints may come up at: over the grass round `at`.
func _strew(at: Vector3) -> void:
	var points := PackedVector3Array()
	for i in 60:
		var p := Vector2(at.x + randf_range(-11.0, 11.0), at.z + randf_range(-14.0, 14.0))
		var x := floori(p.x / CELL)
		var z := floori(p.y / CELL)
		var y: int = world.surface_y(x, z)
		if absf(y * CELL - at.y) < 3.0 and Mat.GRASS == world.get_cell(x, y - 1, z):
			points.append(Vector3(p.x, y * CELL + randf_range(0.15, 0.4), p.y))
	_glints.emission_points = points


## A web's pictures: an orb hung on long threads that run on into the bushes at both its sides, no two alike.
static func _pictures() -> ImageTexture:
	var img := Image.create_empty(SIZE.x, SIZE.y * PICTURES, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for n in PICTURES:
		var part := Rect2i(0, n * SIZE.y, SIZE.x, SIZE.y)
		var c := Vector2(floorf(SIZE.x * 0.5) + rng.randi_range(-1, 1), 9.0)
		var rim: float = [8.0, 7.0, 8.0, 9.0][n % 4]
		var ends: Array[Vector2] = []
		for i in 8:
			# Eight spokes, the slanting ones true diagonals: so small a picture reads as a web by its even lines.
			var a := TAU * i / 8.0
			var e := (Vector2(cos(a), sin(a)) * rim * (1.0 if i % 2 == 0 else 0.99)).round()
			ends.append(e + Vector2(rng.randi_range(0, 1) * signf(e.x), 0.0))
			_thread(img, part, c, c + e, SPOKE)
		# The threads it hangs on, from the rim down to the bushes at both sides.
		for i: int in [0, 1, 3, 4, 5, 7]:
			var e := ends[i]
			var far := signf(e.x) * 30.0
			_thread(img, part, c + e, c + Vector2(far, e.y * 0.4 + 7.0 + rng.randi_range(-1, 1)), SPOKE)
		# The rings, a thread's width of the land between them; here and there a piece is torn.
		var r := rim
		while r > 1.5:
			for i in 8:
				if rng.randf() > 0.07:
					var p := (ends[i] / rim * r).round()
					var q := (ends[(i + 1) % 8] / rim * r).round()
					_thread(img, part, c + p, c + q, RING)
					img.set_pixelv(part.position + Vector2i(c + p), Color(1, 1, 1, 1.0 if rng.randf() < 0.75 else RING))
			r -= 3.0
	return ImageTexture.create_from_image(img)


## A thread from `a` to `b` in part `part` of `img`.
static func _thread(img: Image, part: Rect2i, a: Vector2, b: Vector2, alpha: float) -> void:
	var steps := maxi(1, ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in steps + 1:
		var p := part.position + Vector2i(a.lerp(b, float(i) / steps).round())
		if part.has_point(p) and img.get_pixelv(p).a < alpha:
			img.set_pixelv(p, Color(1, 1, 1, alpha))
