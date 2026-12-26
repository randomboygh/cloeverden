extends Node3D
## A meteor falls (Meteor): what is seen and heard of it from where the player stands. The view looks down on the land and
## shows no sky, so it passes between the eye and the ground, out of focus, toward the place where it comes down; its light
## takes over the moon's (Sky.bolide), and the shadows run round the trees as it flies by. Far off it goes over the edge of
## the picture and lights the land once more from beyond it, the thunder comes after. Where the place itself is on the
## picture it strikes there: a flash, a ring of dust, earth thrown up.

const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const MeteorShader := preload("res://shaders/meteor.gdshader")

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
## Its light at its nearest (the midday sun is 0.85), and how far its light falls by half (world units).
const LIGHT := 2.1
const LIGHT_HALF := 23.0
## Its colours far off, by the horizon, and overhead.
const FAR_COLOR := Color(1.0, 0.5, 0.26)
const NEAR_COLOR := Color(0.95, 1.0, 0.93)
## The flash from beyond the horizon as it bursts there: its beats [seconds after it is gone, how bright, how long].
const BURSTS := [[0.0, 1.9, 0.7], [0.5, 1.2, 0.5], [0.85, 2.6, 2.0]]
## How long the smoke stays (seconds).
const LASTS := 48.0
## How far the dust of the strike runs (pixels).
const BLAST_REACH := 420.0

var game
## The flight going on: {place, from (where it is at 0), way (ground, a unit), near, seconds, struck (seconds since, -1)}.
var fall := {}
var _trail: MeshInstance3D
var _blast: MeshInstance3D


func setup(g) -> void:
	game = g
	_trail = _quad(100)
	_blast = _quad(101)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"blast", 1.0)
	(_blast.material_override as ShaderMaterial).set_shader_parameter(&"head", BLAST_REACH)


func _quad(priority: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = MeteorShader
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
	elif fall.struck >= 0.0:
		fall.struck += delta
	if _blast.visible:
		var bm := _blast.material_override as ShaderMaterial
		bm.set_shader_parameter(&"seconds", maxf(fall.struck, 0.0))
		bm.set_shader_parameter(&"smoke", smoke_color())
		_blast.visible = fall.struck < 7.0
	game.sky.bolide = _light(s)
	if s > length / _speed() + LASTS:
		fall = {}
		_trail.visible = false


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
		# Lower the farther off it is, so its light comes in low from behind and leaves low.
		var high := HEIGHT - maxf(0.0, absf(gone) - 6.0) * 0.13
		var to := Vector3(at.x - eye.x, high, at.z - eye.z)
		var far := to.length()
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
	return [Vector3(fall.way.x, 0.2, fall.way.y).normalized(), Color(1.0, 0.72, 0.42), e]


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
