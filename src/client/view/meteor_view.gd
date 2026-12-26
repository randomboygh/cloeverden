extends Node3D
## A meteor falls (Meteor): what is seen and heard of it from where the player stands. The view looks down on the land and
## shows no sky, so it passes between the eye and the ground, out of focus, toward the place where it comes down; its light
## takes over the moon's (Sky.bolide), and the shadows run round the trees as it flies by. Far off it goes over the edge of
## the picture and lights the land once more from beyond it, the thunder comes after. Where the place itself is on the
## picture it strikes there: a flash, a ring of dust, earth thrown up.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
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
## Nearer than this (world units) the place is on the picture: it comes down there before the eye, from so far and so high.
const NEAR := 30.0
const DROP_FROM := 40.0
const DROP_HIGH := 34.0
const DROP_SPEED := 24.0
## Its light at its nearest (the midday sun is 0.85), how far its light falls by half (world units), and how high over the
## land it shines at the least (up for one aside): lower, the land would lie in the dark under it.
const LIGHT := 2.1
const LIGHT_HALF := 23.0
const LIGHT_LOW := 0.7
## Its colours far off, by the horizon, and overhead.
const FAR_COLOR := Color(1.0, 0.5, 0.26)
const NEAR_COLOR := Color(0.95, 1.0, 0.93)
## The flash from beyond the horizon as it bursts there: its beats [seconds after it is gone, how bright, how long].
const BURSTS := [[0.0, 2.6, 0.6], [0.45, 1.8, 0.5], [0.85, 4.4, 2.3]]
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
## How fast the blow goes over the wood round the strike and how far (world units a second, world units; Meteor.WAVE,
## SPARED), how many chunks of it are looked over a frame and how often each (seconds).
const WAVE := Vector2(17.0, 23.0)
const WOOD_A_FRAME := 3
const WOOD_AGAIN := 0.15
## The hot stone's light on the crater: its colour, how bright and how far (world units); how high over its foot it hangs.
const GLOW := Color(1.0, 0.5, 0.2)
const GLOW_ENERGY := 2.0
const GLOW_REACH := 6.5
const GLOW_HIGH := 1.4

var game
## The flight going on: {place, from (where it is at 0), way (ground, a unit), near, seconds, struck (seconds since, -1)}.
var fall := {}
var _trail: MeshInstance3D
var _blast: MeshInstance3D
var _plume: MeshInstance3D
var _clods: CPUParticles3D
var _embers: CPUParticles3D
var _glow: OmniLight3D
var _rising: CPUParticles3D
## The chunks of the wood the blow goes over: [how far their nearest and their farthest point lie from the strike, the
## chunk's key, when it was last looked over], the nearest first.
var _wood: Array = []


func setup(g) -> void:
	game = g
	_trail = _quad(100)
	_blast = _quad(101)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"blast", 1.0)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"head", BLAST_REACH)
	_plume = _quad(20)
	(_plume.material_override as ShaderMaterial).set_shader_parameter(&"blast", 2.0)
	var fx = game.effects
	_clods = _thrown(CLODS, 3.0)
	_clods.color_ramp = fx._ramp([Color(0.42, 0.27, 0.17, 1.0), Color(0.34, 0.22, 0.15, 1.0), Color(0.24, 0.16, 0.13, 1.0),
		Color(0.2, 0.14, 0.12, 0.0)])
	_glow = OmniLight3D.new()
	_glow.light_color = GLOW
	_glow.visible = false
	add_child(_glow)
	# Embers that rise off the hot stone.
	_rising = fx._emitter(16, 2.6, Vector2(2.0, 2.0) * PX, 1.0)
	_rising.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rising.emission_sphere_radius = 0.8
	_rising.direction = Vector3.UP
	_rising.spread = 24.0
	_rising.initial_velocity_min = 0.5
	_rising.initial_velocity_max = 1.4
	_rising.gravity = Vector3(0.1, 0.25, 0.0)
	_rising.color_ramp = fx._ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.6, 0.2, 1.0), Color(0.95, 0.3, 0.08, 0.9), Color(0.6, 0.12, 0.05, 0.0)])
	_embers = _thrown(EMBERS, 2.0)
	_embers.color_ramp = fx._ramp([Color(1.0, 1.0, 0.85, 1.0), Color(1.0, 0.82, 0.32, 1.0), Color(1.0, 0.45, 0.12, 1.0),
		Color(0.7, 0.16, 0.06, 0.0)])


## An emitter of what is thrown up at once as `what` says (CLODS), specks of `px` pixels.
func _thrown(what: Array, px: float) -> CPUParticles3D:
	var p: CPUParticles3D = game.effects._emitter(what[0], what[1], Vector2(px, px) * PX, 1.0)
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


## A meteor comes down at world point `place`, flying over the ground the way `way` (x east, y south) where that is near.
func begin(place: Vector3, way: Vector2) -> void:
	var p: Vector3 = game.player.position
	var to := Vector2(place.x - p.x, place.z - p.z)
	var near := to.length() < NEAR
	fall = {"place": place, "near": near, "way": way.normalized() if near else to.normalized(), "seconds": 0.0, "struck": -1.0, "eye": p}
	fall.boom = INF if near else (BEFORE + PAST) / SPEED + BURSTS[-1][0] + clampf(to.length() / SOUND_SPEED, SOUND_LATE.x, SOUND_LATE.y)
	var mat := _trail.material_override as ShaderMaterial
	mat.set_shader_parameter(&"lasts", LASTS)
	mat.set_shader_parameter(&"speed", _speed() / PX)
	_trail.visible = true
	_blast.visible = false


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


## Runs it on for `delta` seconds and draws it.
func step(delta: float) -> void:
	if fall.is_empty():
		return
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
	mat.set_shader_parameter(&"way", way.normalized())
	mat.set_shader_parameter(&"speed", px / length * _speed())
	mat.set_shader_parameter(&"span", Vector2(-40.0, px + 80.0))
	mat.set_shader_parameter(&"gone", px / length * _speed() * s)
	mat.set_shader_parameter(&"stop", px)
	mat.set_shader_parameter(&"seconds", s)
	mat.set_shader_parameter(&"smoke", smoke_color())
	if fall.near and fall.struck < 0.0 and s >= length / DROP_SPEED:
		fall.struck = 0.0
		_blast.position = fall.place
		_blast.visible = true
		_hit()
	elif fall.struck >= 0.0:
		fall.struck += delta
		if fall.struck < WAVE.y / WAVE.x + 1.0:
			_sweep()
	if s >= fall.boom:
		fall.boom = INF
		if game.settings.value("shake"):
			game.view.shake(FAR_QUAKE.x, FAR_QUAKE.y)
		game.sky.blow = -fall.way * FAR_GUST
	if _blast.visible:
		var bm := _blast.material_override as ShaderMaterial
		bm.set_shader_parameter(&"seconds", maxf(fall.struck, 0.0))
		bm.set_shader_parameter(&"smoke", smoke_color())
		_blast.visible = fall.struck < 7.0
	game.sky.bolide = _light(s)
	if s > length / _speed() + LASTS:
		fall = {}
		_trail.visible = false


## It strikes before the eye: earth and embers fly, the picture trembles, the trees bow away from it.
func _hit() -> void:
	for p: CPUParticles3D in [_clods, _embers]:
		p.position = fall.place + Vector3(0.0, 0.3, 0.0)
		p.restart()
		p.emitting = true
	if game.settings.value("shake"):
		game.view.shake(QUAKE.x, QUAKE.y)
	var away := Vector2(game.player.position.x - fall.place.x, game.player.position.z - fall.place.z)
	game.sky.blow = away.normalized() * GUST
	game.effects.trees.blown_from(fall.place)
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
				_wood.append([near, most.length() * CELL, Vector2i(x, z), -1.0])
	_wood.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## The wood goes down as the blow goes over it: the trees the server felled fall at once, their chunks are drawn again after.
func _sweep() -> void:
	var reach: float = minf(fall.struck * WAVE.x, WAVE.y)
	var left := WOOD_A_FRAME
	for e: Array in _wood:
		if e[0] > reach or left == 0:
			return
		if fall.struck - e[3] < WOOD_AGAIN or e[3] >= 0.0 and reach > e[1] + 4.0:
			continue
		e[3] = fall.struck
		game.chunks.fell_trees(e[2])
		left -= 1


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
	mat.set_shader_parameter(&"smoke", smoke_color())
	mat.set_shader_parameter(&"lean", clampf(game.sky.wind_now.dot(PixelView.right) * 0.16, -0.7, 0.7))
	_glow.position = PixelView.shear(foot + Vector3(0.0, GLOW_HIGH, 0.0))
	PixelView.set_light_range(_glow, PixelView.light_range(GLOW_REACH))
	_glow.light_energy = GLOW_ENERGY * hot * (0.9 + 0.07 * sin(seconds * 1.9) + 0.03 * sin(seconds * 7.3))


## The smoke's colour: as the sky lights it now, pale by the moon, and the meteor while it burns.
func smoke_color() -> Color:
	var lit: float = game.sky.bolide[2] if not game.sky.bolide.is_empty() else 0.0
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
		e *= smoothstep(0.0, 1.1, s) * (1.0 + 0.09 * sin(s * 31.0) * sin(s * 13.0))
		e *= 1.0 - 0.75 * smoothstep(PAST - 14.0, PAST, gone)
		var near := clampf(1.0 - (far - HEIGHT) / 34.0, 0.0, 1.0)
		return [to.normalized(), FAR_COLOR.lerp(NEAR_COLOR, near), e]
	# It bursts beyond the horizon: the land is lit from there once more, in beats.
	var after := s - (BEFORE + PAST) / SPEED
	var e := 0.0
	for b: Array in BURSTS:
		if after >= b[0]:
			e = maxf(e, b[1] * exp(-(after - b[0]) / b[2] * 3.0) * smoothstep(0.0, 0.05, after - b[0]))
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
		var e := lerpf(0.5, LIGHT, k * k) * smoothstep(0.0, 0.25, s)
		return [to.normalized(), FAR_COLOR.lerp(NEAR_COLOR, k), e]
	var e: float = 3.4 * exp(-fall.struck * 2.6)
	if e < 0.05:
		return []
	var to: Vector3 = fall.place - eye
	return [Vector3(to.x, 5.0, to.z).normalized(), Color(1.0, 0.6, 0.3).lerp(Color(1.0, 0.98, 0.9), exp(-fall.struck * 5.0)), e]
