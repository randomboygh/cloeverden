extends Node3D
## A stone falls from the sky (Meteorites, Protocol.METEOR): what is seen and heard of it from where the player stands. The
## view looks down on the land and shows no sky, so it passes between the eye and the ground, toward the place where it comes
## down; its light takes over the moon's (Sky.bolide), and the shadows run round the trees as it flies by. Far off it goes
## over the edge of the picture and lights the land once more from beyond it, the thunder comes after. Told that it strikes
## near by, it comes down there: a flash, a ring of dust, earth thrown up, the wood going down in a wave. The hot stone in
## its crater, wherever a chunk that shows it is drawn (set_spots, as GlowLights `lit`), smokes and glows till it is cold.
## Held by Effects (`meteor`), moved by Sky before it works out the light.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const MeteorShader := preload("res://shaders/meteor.gdshader")
## The burning stone as it turns (tools/art/meteor/meteor.py).
const Stone := preload("res://assets/meteor.png")

const CELL := WorldData.CELL
const PX := 1.0 / PixelView.PIXELS_PER_UNIT
## World units it flies a second, how far before the player it is first seen and how far past them it goes.
const SPEED := 12.5
const BEFORE := 46.0
const PAST := 58.0
## How far aside of the player it passes, and how high over the land there (world units).
const ASIDE := -3.2
const HEIGHT := 13.0
## One that strikes near by comes from so far and so high (world units), as fast as the server counts (Meteorites.DROPS): from
## behind the player, turned so much aside (radians), so that it goes over their picture from edge to edge before it strikes.
const DROP_FROM := 40.0
const DROP_HIGH := 14.0
const DROP_SPEED := 24.0
const ASLANT := 0.4
## Its light at its nearest (the midday sun is 0.85), how far its light falls by half (world units), and how high over the
## land it shines at the least (up for one aside): lower, the land would lie in the dark under it.
const LIGHT := 2.1
const LIGHT_HALF := 23.0
const LIGHT_LOW := 0.7
## Its colours far off, by the horizon, and overhead.
const FAR_COLOR := Color(1.0, 0.5, 0.26)
const NEAR_COLOR := Color(0.95, 1.0, 0.93)
## The glow from beyond the horizon as it bursts there: the seconds it takes to come up and to die down, and how bright. One, and
## soft: three flashes one after another read as the light blinking (the user, 2026-12-29).
const BURST := [0.85, 2.6, 3.0]
## Its thunder comes after the last of them, the later the farther off it struck: so many world units a second, between so many
## seconds; the picture trembles with it (pixels, seconds) and a gust goes over the wood.
const SOUND_SPEED := 60.0
const SOUND_LATE := Vector2(1.4, 3.6)
const FAR_QUAKE := Vector2(3.0, 1.6)
const FAR_GUST := 1.7
## How long the smoke stays (seconds).
const LASTS := 48.0
## How far the dust of the strike runs (pixels).
const BLAST_REACH := 420.0
## The earth and the embers thrown up as it strikes before the eye: how many, how long they fly (seconds), how fast they go up
## (world units a second) and how fast they are drawn down again.
const CLODS := [130, 2.3, Vector2(6.0, 15.0), 11.0]
const EMBERS := [90, 1.7, Vector2(5.0, 14.0), 6.5]
## How the picture trembles as it strikes before the eye (pixels, seconds), and the blow of air it sends over the land.
const QUAKE := Vector2(7.0, 1.1)
const GUST := 3.2
## The light, the noise and the trembling of the strike fall by half so far off (world units).
const STRIKE_HALF := 26.0
## How fast the blow goes over the wood round the strike and how far (world units a second, world units; Meteor.WAVE,
## SPARED), how many chunks of it are looked over a frame and in how many of them trees go down in one, how often each is
## looked over and for how long after the blow reached it (seconds): the server may take longer over the trees, and the word
## of them comes later still.
const WAVE := Vector2(17.0, 23.0)
const WOOD_LOOKS := 6
const WOOD_FALLS := 2
const WOOD_AGAIN := 0.12
const WOOD_LATE := 2.5
## The hot stone's light on the crater: its colour, how bright and how far (world units); how high over its foot it hangs.
const GLOW := Color(1.0, 0.5, 0.2)
const GLOW_ENERGY := 2.0
const GLOW_REACH := 6.5
const GLOW_HIGH := 1.4
## The hot cells within so far of each other are one stone (world units); so many of them give all its smoke and light, fewer
## less. One farther than this from the middle of the picture shows none. It kindles and dies down in so many seconds.
const STONE := 2.0
const WHOLE := 4.0
const STONE_NEAR := 26.0
const KINDLES := 2.0
## Its sounds: how loud it flies over, how far into that sound it starts where it strikes near by (the roar is loudest as it
## strikes), how loud the far thunder is; how much of them comes through a roof, and how far the rest is held down and for how
## long under the thunder. The iron ticks as it cools, so often (seconds), so loud, heard so near (world units).
const FLY_LOUD := 0.75
const FLY_PEAK := 3.6
const BOOM_LOUD := 0.9
const MUFFLED := 0.4
const DUCK := Vector2(0.35, 2.5)
const TICK_EVERY := Vector2(0.35, 1.5)
const TICK_LOUD := Vector2(0.18, 0.36)
const TICK_NEAR := 9.0
## Water poured on it goes up as steam: how many specks, how long they rise (seconds), how fast at first (world units a
## second) and how fast they are drawn up on; how loud it hisses.
const STEAM := [190, 2.0, Vector2(0.6, 3.6), -0.5]
const STEAM_LOUD := 0.8
## How long one held (hold) goes on before it comes again (seconds): the way down and the first of the blow.
const HELD := 3.0

var game
var _fx
## The flight going on: {place, way (over the ground, a unit), near, eye (where the player stood), seconds, struck (seconds since
## the strike, below 0 before it), boom (when its thunder is heard)}; {} for none.
var fall := {}
var _trail: MeshInstance3D
var _blast: MeshInstance3D
var _plume: MeshInstance3D
var _clods: CPUParticles3D
var _embers: CPUParticles3D
var _steam: CPUParticles3D
var _glow: OmniLight3D
var _rising: CPUParticles3D
## The chunks of the wood the blow goes over: [how far their nearest and their farthest point lie from the strike, the
## chunk's key, when it was last looked over], the nearest first.
var _wood: Array = []
## The hot cells each chunk shows (set_spots), the stone nearest the picture's middle: its foot (INF for none), how many
## cells it has, how hot it is drawn now; the clock of its smoke, and seconds till the next tick of its iron.
var _hot := {}
var _stone_at := Vector3.INF
var _stone_cells := 0
var _shown := 0.0
var _smoked := 0.0
var _tick_in := 0.0
## Where one comes down again and again (hold), INF for none.
var _held := Vector3.INF
var _hot_mat: int = Mat.BY_ROLE.get("meteorite_hot", -1)


## `fx` (Effects) makes the emitters.
func _init(g, fx) -> void:
	game = g
	_fx = fx
	_trail = _quad(100)
	_blast = _quad(101)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"blast", 1.0)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"head", BLAST_REACH)
	_plume = _quad(20)
	(_plume.material_override as ShaderMaterial).set_shader_parameter(&"blast", 2.0)
	_clods = _thrown(CLODS, 3.0)
	_clods.color_ramp = _fx._ramp([Color(0.42, 0.27, 0.17, 1.0), Color(0.34, 0.22, 0.15, 1.0), Color(0.24, 0.16, 0.13, 1.0),
		Color(0.2, 0.14, 0.12, 0.0)])
	_glow = OmniLight3D.new()
	_glow.light_color = GLOW
	_glow.visible = false
	add_child(_glow)
	# Embers that rise off the hot stone.
	_rising = _fx._emitter(16, 2.6, Vector2(2.0, 2.0) * PX, 1.0)
	_rising.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rising.emission_sphere_radius = 0.8
	_rising.direction = Vector3.UP
	_rising.spread = 24.0
	_rising.initial_velocity_min = 0.5
	_rising.initial_velocity_max = 1.4
	_rising.gravity = Vector3(0.1, 0.25, 0.0)
	_rising.color_ramp = _fx._ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.6, 0.2, 1.0), Color(0.95, 0.3, 0.08, 0.9), Color(0.6, 0.12, 0.05, 0.0)])
	_embers = _thrown(EMBERS, 2.0)
	_embers.color_ramp = _fx._ramp([Color(1.0, 1.0, 0.85, 1.0), Color(1.0, 0.82, 0.32, 1.0), Color(1.0, 0.45, 0.12, 1.0),
		Color(0.7, 0.16, 0.06, 0.0)])
	_steam = _thrown(STEAM, 2.0)
	_steam.explosiveness = 0.7
	_steam.spread = 28.0


## An emitter of what is thrown up at once as `what` says (CLODS), specks of `px` pixels.
func _thrown(what: Array, px: float) -> CPUParticles3D:
	var p: CPUParticles3D = _fx._emitter(what[0], what[1], Vector2(px, px) * PX, 1.0)
	p.one_shot = true
	p.explosiveness = 0.94
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.3
	p.direction = Vector3.UP
	p.spread = 46.0
	p.initial_velocity_min = what[2].x
	p.initial_velocity_max = what[2].y
	p.gravity = Vector3(0.0, -what[3], 0.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	return p


func _quad(priority: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = MeteorShader
	mat.set_shader_parameter(&"stone", Stone)
	mat.render_priority = priority
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = PixelView.LAYER_UNLIT
	m.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
	m.visible = false
	add_child(m)
	return m


## One comes down at world point `place`: there, `near` by, or far off on that side.
func begin(place: Vector3, near: bool) -> void:
	var p: Vector3 = game.player.position
	var to := Vector2(place.x - p.x, place.z - p.z)
	var way := to.normalized() if to.length() > 0.01 else Vector2.UP
	if near:
		way = way.rotated(ASLANT if posmod(hash(place), 2) == 0 else -ASLANT)
	fall = {"place": place, "near": near, "way": way, "seconds": 0.0, "struck": -1.0, "eye": p}
	fall.boom = INF if near else (BEFORE + PAST) / SPEED + BURST[0] + clampf(to.length() / SOUND_SPEED, SOUND_LATE.x, SOUND_LATE.y)
	var mat := _trail.material_override as ShaderMaterial
	mat.set_shader_parameter(&"lasts", LASTS)
	mat.set_shader_parameter(&"speed", _speed() / PX)
	_trail.visible = true
	_blast.visible = false
	if _held == Vector3.INF:
		_sound("meteor_fly", FLY_LOUD, FLY_PEAK - DROP_FROM / DROP_SPEED if near else 0.0)


## Has one come down at world point `place` again and again, and a hot stone lie there: drawn as ever, with no sound, no
## trembling and nothing done to the wood (the benchmark's case `meteor`); Vector3.INF lets it go.
func hold(place: Vector3) -> void:
	_held = place
	if place != Vector3.INF:
		begin(place, true)
		return
	fall = {}
	_trail.visible = false
	_blast.visible = false
	game.sky.bolide = []
	show_stone(Vector3.ZERO, 0.0, 0.0)


## Sound `id` of it from all round, `loud`, from the second `from` of it; less under a roof.
func _sound(id: String, loud: float, from := 0.0) -> Dictionary:
	if game.get("sound") == null:
		return {}
	return game.sound.play(id, Vector3.INF, loud * (MUFFLED if _indoors() else 1.0), 1.0, "Nature", -1, from)


func _indoors() -> bool:
	return game.get("chunks") != null and game.chunks.indoor


func _speed() -> float:
	return DROP_SPEED if fall.near else SPEED


## Where its head is `s` seconds after it was first seen, in the world.
func _at(s: float) -> Vector3:
	if fall.near:
		var left: float = maxf(0.0, DROP_FROM - DROP_SPEED * s)
		return fall.place + Vector3(-fall.way.x * left, left * DROP_HIGH / DROP_FROM, -fall.way.y * left)
	var gone := SPEED * s - BEFORE
	var side := Vector2(-fall.way.y, fall.way.x) * ASIDE
	var g: Vector2 = Vector2(fall.eye.x, fall.eye.z) + side + fall.way * gone
	return Vector3(g.x, fall.eye.y, g.y)


## Goes on for `delta` seconds: the flight and the hot stone.
func step(delta: float) -> void:
	if game.get("player") == null:
		return
	if not fall.is_empty():
		_fly(delta)
	if _held == Vector3.INF:
		_smoke(delta)
		return
	_smoked += delta
	show_stone(_held, 1.0, _smoked)
	if fall.seconds > HELD:
		begin(_held, true)


## Runs the flight on and draws it.
func _fly(delta: float) -> void:
	fall.seconds += delta
	var s: float = fall.seconds
	var mat := _trail.material_override as ShaderMaterial
	# Two points of its way on the picture: where it is first seen and where it goes.
	var length: float = DROP_FROM if fall.near else BEFORE + PAST
	var a := _at(0.0)
	var b := _at(length / _speed())
	var way := PixelView.screen_plane(b) - PixelView.screen_plane(a)
	way.y = -way.y
	var px := way.length() / PX
	_trail.position = PixelView.snap(a)
	# Drawn in the plane of the picture: from the player's own eyes (the test views) only its light is seen.
	_trail.visible = not game.view.perspective
	mat.set_shader_parameter(&"way", way.normalized())
	mat.set_shader_parameter(&"speed", px / length * _speed())
	mat.set_shader_parameter(&"span", Vector2(-40.0, px + 80.0))
	mat.set_shader_parameter(&"gone", px / length * _speed() * s)
	mat.set_shader_parameter(&"stop", px)
	mat.set_shader_parameter(&"seconds", s)
	mat.set_shader_parameter(&"smoke", PixelView.paint3(smoke_color()))
	if fall.near and fall.struck < 0.0 and s >= length / DROP_SPEED:
		fall.struck = 0.0
		_blast.position = fall.place
		_blast.visible = true
		_hit()
	elif fall.struck >= 0.0:
		fall.struck += delta
		if not _wood.is_empty():
			_sweep()
	if s >= fall.boom:
		fall.boom = INF
		_felt(FAR_QUAKE, 1.0)
		game.sky.blow = -fall.way * FAR_GUST
		if not _sound("meteor_boom", BOOM_LOUD).is_empty():
			game.sound.duck(DUCK.x, DUCK.y)
	if _blast.visible:
		var bm := _blast.material_override as ShaderMaterial
		bm.set_shader_parameter(&"seconds", maxf(fall.struck, 0.0))
		bm.set_shader_parameter(&"smoke", PixelView.paint3(smoke_color()))
		_blast.visible = fall.struck < 7.0
	game.sky.bolide = _light(s)
	if s > length / _speed() + LASTS:
		fall = {}
		_trail.visible = false


## The picture trembles as `quake` says (pixels, seconds), `part` of it, unless the settings keep it still.
func _felt(quake: Vector2, part: float) -> void:
	if game.settings.value("shake") and quake.x * part >= 0.5:
		game.view.shake(quake.x * part, quake.y)


## How much of the strike comes as far as the player, 0..1.
func _reached() -> float:
	var d := Vector2(fall.place.x - game.player.position.x, fall.place.z - game.player.position.z).length()
	return 1.0 / (1.0 + pow(d / STRIKE_HALF, 2.0))


## It strikes near by: earth and embers fly, the picture trembles, the trees bow away from it and go down.
func _hit() -> void:
	for p: CPUParticles3D in [_clods, _embers]:
		p.position = fall.place + Vector3(0.0, 0.3, 0.0)
		p.restart()
		p.emitting = true
	if _held != Vector3.INF:
		return
	var part := _reached()
	_felt(QUAKE, part)
	Vibration.play(game, "strike", 0.0, part)
	if not _sound("meteor_strike", sqrt(part)).is_empty():
		game.sound.duck(DUCK.x, DUCK.y)
	var away := Vector2(game.player.position.x - fall.place.x, game.player.position.z - fall.place.z)
	game.sky.blow = away.normalized() * GUST * part
	_fx.blown_from(fall.place)
	_wood = []
	var at := Vector2(fall.place.x, fall.place.z) / CELL
	var far := WAVE.y / CELL
	for z in range(floori((at.y - far) / WorldData.CHUNK), floori((at.y + far) / WorldData.CHUNK) + 1):
		for x in range(floori((at.x - far) / WorldData.CHUNK), floori((at.x + far) / WorldData.CHUNK) + 1):
			var low := Vector2(x, z) * WorldData.CHUNK
			var high := low + Vector2.ONE * WorldData.CHUNK
			var near := (at.clamp(low, high) - at).length() * CELL
			if near < WAVE.y:
				var most := Vector2(maxf(absf(low.x - at.x), absf(high.x - at.x)), maxf(absf(low.y - at.y), absf(high.y - at.y)))
				_wood.append([near, minf(most.length() * CELL, WAVE.y), Vector2i(x, z), -1.0])
	_wood.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## The wood goes down as the blow goes over it: the trees the server felled fall at once, their chunks are drawn again after.
func _sweep() -> void:
	var looks := WOOD_LOOKS
	var falls := WOOD_FALLS
	var over := true
	for e: Array in _wood:
		if fall.struck > e[1] / WAVE.x + WOOD_LATE:
			continue
		over = false
		if e[0] > fall.struck * WAVE.x or looks == 0 or falls == 0:
			break
		if e[3] < 0.0 or fall.struck - e[3] >= WOOD_AGAIN:
			e[3] = fall.struck
			looks -= 1
			falls -= int(game.chunks.fell_trees(e[2]))
	if over:
		_wood = []


## The cells of chunk `key` that cast light, of materials `mats` (Effects.set_lights): the hot stone's are kept.
func set_spots(key: Vector2i, at: PackedVector3Array, mats: PackedByteArray) -> void:
	var mine := PackedVector3Array()
	if _hot_mat >= 0 and mats.has(_hot_mat):
		for i in at.size():
			if mats[i] == _hot_mat:
				mine.append(at[i])
	if not mine.is_empty():
		_hot[key] = mine
	elif not _hot.erase(key):
		return
	_find_stone()


## Finds the hot stone nearest the player among the cells known.
func _find_stone() -> void:
	var first := Vector3.INF
	var eye: Vector3 = game.player.position if game.get("player") != null else Vector3.ZERO
	for at: PackedVector3Array in _hot.values():
		for p in at:
			if first == Vector3.INF or p.distance_squared_to(eye) < first.distance_squared_to(eye):
				first = p
	var was := _stone_cells
	_stone_cells = 0
	if first == Vector3.INF:
		# Where it was it dies down (_smoke).
		if was > 0 and _is_cold(_stone_at):
			_quenched()
		return
	var middle := Vector3.ZERO
	var low := INF
	for at: PackedVector3Array in _hot.values():
		for p in at:
			if p.distance_to(first) < STONE:
				middle += p
				low = minf(low, p.y)
				_stone_cells += 1
	middle /= _stone_cells
	_stone_at = Vector3(middle.x, low + 0.1, middle.z - 0.1)


## Whether a cold stone lies about `at`, where the hot one did (its chunk may have gone too).
func _is_cold(at: Vector3) -> bool:
	var c := Vector3i((at / CELL).floor())
	var cold: int = Mat.BY_ROLE.get("meteorite", -1)
	for x in range(-2, 3):
		for y in range(-1, 3):
			for z in range(-2, 3):
				if cold >= 0 and game.world.get_cell(c.x + x, c.y + y, c.z + z) == cold:
					return true
	return false


## The hot stone went cold under water: it hisses and steam goes up.
func _quenched() -> void:
	if _stone_at.distance_to(game.player.position) >= STONE_NEAR:
		return
	var color := smoke_color().lerp(Color.WHITE, 0.25)
	_steam.color_ramp = _fx._ramp([color, color, color.darkened(0.12), Color(color.darkened(0.2), 0.0)])
	_steam.position = _stone_at + Vector3(0.0, 0.6, 0.0)
	_steam.restart()
	_steam.emitting = true
	if game.get("sound") != null:
		game.sound.play("meteor_hiss", _stone_at, STEAM_LOUD)


## The hot stone smokes and glows, ever less as it dies down, and ticks.
func _smoke(delta: float) -> void:
	if _stone_at == Vector3.INF:
		return
	var eye: Vector3 = game.player.position
	var hot := minf(_stone_cells / WHOLE, 1.0)
	_shown = move_toward(_shown, hot, delta / KINDLES)
	_smoked += delta
	var d := _stone_at.distance_to(eye)
	show_stone(_stone_at, _shown if d < STONE_NEAR else 0.0, _smoked)
	if _shown <= 0.0 and _stone_cells == 0:
		_stone_at = Vector3.INF
		return
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = randf_range(TICK_EVERY.x, TICK_EVERY.y)
		if d < TICK_NEAR and hot > 0.0 and game.get("sound") != null:
			game.sound.play("meteor_tick", _stone_at, randf_range(TICK_LOUD.x, TICK_LOUD.y))


## Whether the hot stone's light is on the picture round screen-plane point `view` (Effects shares out the lights a phone has).
func shines(view: Vector2) -> bool:
	return _glow.visible and PixelView.screen_plane(_stone_at).distance_to(view) < STONE_NEAR


## The hot stone at `foot` (world units), as hot as `hot` (0..1): its smoke, its light on the crater and the embers off it.
func show_stone(foot: Vector3, hot: float, seconds: float) -> void:
	_plume.visible = hot > 0.0
	_glow.visible = hot > 0.0
	_rising.emitting = hot > 0.35
	if hot <= 0.0:
		return
	_plume.position = PixelView.snap(foot)
	_rising.position = foot + Vector3(0.0, 0.8, 0.0)
	var mat := _plume.material_override as ShaderMaterial
	mat.set_shader_parameter(&"seconds", seconds)
	mat.set_shader_parameter(&"power", hot)
	mat.set_shader_parameter(&"smoke", PixelView.paint3(smoke_color()))
	var wind: Vector2 = game.sky.wind_now
	mat.set_shader_parameter(&"lean", clampf(wind.dot(PixelView.right) * 0.16, -0.7, 0.7))
	_glow.position = PixelView.shear(foot + Vector3(0.0, GLOW_HIGH, 0.0))
	PixelView.set_light_range(_glow, PixelView.light_range(GLOW_REACH))
	_glow.light_energy = GLOW_ENERGY * hot * (0.9 + 0.07 * sin(seconds * 1.9) + 0.03 * sin(seconds * 7.3))


## The smoke's colour: as the sky lights it now, pale by the moon, and the meteor while it burns.
func smoke_color() -> Color:
	var light: Array = game.sky.bolide
	var lit: float = light[2] if not light.is_empty() else 0.0
	return Color(0.27, 0.31, 0.44).lerp(Color(0.74, 0.73, 0.71), clampf(maxf(game.sky.sky_light, lit * 0.45), 0.0, 1.0))


## Its light on the land (Sky.bolide) after `s` seconds, empty for none.
func _light(s: float) -> Array:
	var eye: Vector3 = game.player.position
	if fall.near:
		return _drop_light(s, eye)
	var gone := SPEED * s - BEFORE
	if gone < PAST:
		var at := _at(s)
		var aside := Vector2(at.x - eye.x, at.z - eye.z)
		var far := Vector2(aside.length(), HEIGHT).length()
		var to := Vector3(aside.x, maxf(HEIGHT, aside.length() * LIGHT_LOW), aside.y)
		var e := LIGHT / (1.0 + pow(maxf(far - HEIGHT, 0.0) / LIGHT_HALF, 2.0))
		e *= smoothstep(0.0, 1.1, s) * (1.0 + 0.03 * sin(s * 31.0) * sin(s * 13.0))
		e *= 1.0 - 0.75 * smoothstep(PAST - 14.0, PAST, gone)
		var near := clampf(1.0 - (far - HEIGHT) / 34.0, 0.0, 1.0)
		return [to.normalized(), FAR_COLOR.lerp(NEAR_COLOR, near), e]
	# It bursts beyond the horizon: the land is lit from there once more.
	var after := s - (BEFORE + PAST) / SPEED
	var e: float = BURST[2] * smoothstep(0.0, BURST[0], after) * (1.0 - smoothstep(BURST[0], BURST[0] + BURST[1], after))
	if e < 0.02:
		return []
	return [Vector3(fall.way.x, 0.9, fall.way.y).normalized(), Color(1.0, 0.72, 0.42), e]


## The light of one that comes down before the eye: ever brighter till it strikes, then the flash of that.
func _drop_light(s: float, eye: Vector3) -> Array:
	if fall.struck < 0.0:
		var at := _at(s)
		var to := at - eye
		to.y = maxf(to.y, 3.0)
		var k := clampf(s * DROP_SPEED / DROP_FROM, 0.0, 1.0)
		var e := lerpf(0.5, LIGHT, k * k) * smoothstep(0.0, 0.25, s) * lerpf(1.0, _reached(), k)
		return [to.normalized(), FAR_COLOR.lerp(NEAR_COLOR, k), e]
	var e: float = 3.4 * exp(-fall.struck * 2.6) * minf(_reached() * 1.1, 1.0)
	if e < 0.05:
		return []
	var to: Vector3 = fall.place - eye
	return [Vector3(to.x, 5.0, to.z).normalized(), Color(1.0, 0.6, 0.3).lerp(Color(1.0, 0.98, 0.9), exp(-fall.struck * 5.0)), e]
