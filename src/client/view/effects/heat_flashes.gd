extends RefCounted
## Heat lightning on the screen: the edge of the picture on the storm's side lights up without a sound (HeatLightning tells
## how near the storm is, grade.gdshader `far_flash` draws it). Held and stepped by Sky.

const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

## Seconds between two flashes while the storm is far and as it is about to come, each up to half as long again.
const REST := Vector2(16.0, 4.0)
## How bright a flash is then.
const BRIGHT := Vector2(0.55, 1.0)
## A flash flickers this many times at most, this many seconds apart, and dies away at this rate (a second).
const FLICKERS := 4
const APART := Vector2(0.07, 0.2)
const FADES := 4.5
## What of it shows at noon.
const BY_DAY := 0.45

var game
var rng := RandomNumberGenerator.new()
## The flash now, 0..1, what it is on its way up to, and where along the edge it stands (-1..1).
var glow := 0.0
## The benchmark holds a flash at its brightest.
var held := false
## The flash asked for by hand (flash) flickers still.
var _asked := false
var _to := 0.0
var _place := 0.0
var _left := 0
var _next := 3.0
var _shown := Vector4.ZERO


func _init(g) -> void:
	game = g


## One flash now, whatever the weather («Эффекты и явления»).
func flash() -> void:
	_asked = true
	_left = FLICKERS
	_next = 0.0
	_place = rng.randf_range(-0.7, 0.7)


## The flashes `delta` seconds on, by the clock; fainter in the `daylight` (0..1).
func step(delta: float, clock, daylight: float) -> void:
	var near := 0.0
	if game.player != null and not game.chunks.indoor and not game.view.perspective and not clock.dry_in(clock.biome):
		near = HeatLightning.near(clock, game.player.position)
	if _asked:
		near = 1.0
	_next -= delta
	if near <= 0.0:
		_left = 0
		_next = maxf(_next, 1.0)
	elif _next <= 0.0:
		if _left <= 0:
			_left = rng.randi_range(2, FLICKERS)
			_place = rng.randf_range(-0.7, 0.7)
		_left -= 1
		_asked = _asked and _left > 0
		_to = lerpf(BRIGHT.x, BRIGHT.y, near) * rng.randf_range(0.6, 1.0)
		_next = rng.randf_range(APART.x, APART.y) if _left > 0 else lerpf(REST.x, REST.y, near) * rng.randf_range(1.0, 1.5)
	if _to > glow:
		glow = move_toward(glow, _to, delta * 20.0)
	else:
		_to = 0.0
		glow *= exp(-FADES * delta)
		if glow < 0.01:
			glow = 0.0
	if held:
		glow = 1.0
	var way: Vector2 = HeatLightning.side(clock)
	way = Vector2(way.dot(PixelView.right), -way.dot(PixelView.up)).normalized()
	var f := Vector4(way.x, way.y, _place, glow * lerpf(1.0, BY_DAY, daylight * daylight)) if glow > 0.0 else Vector4.ZERO
	if f != _shown:
		_shown = f
		var grade: ShaderMaterial = game.view.grade_mat
		grade.set_shader_parameter("far_flash", f)
