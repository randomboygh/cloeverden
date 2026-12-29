extends Node2D
## The front of a downpour coming with the wind (the user's pick, decision 323, item 7): drawn over the 3D view inside its
## own viewport (rain_wall.gdshader), as NearAir. Held by Effects (`wall`), stepped by Sky.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const RainFront := preload("res://src/shared/game/nature/rain_front.gd")
const EffectsWeather := preload("res://src/client/view/effects/effects_weather.gd")
const WallShader := preload("res://shaders/rain_wall.gdshader")

## Seconds the thick rain behind the line takes to thin out to the weather's own once the line has left the view.
const FADES := 7.0
const PX := 1.0 / 16.0
## World units a second a drop falls (as Effects.rain).
const DROPS_FALL := 16.0
## World units past which the line drawn jumps to where the server has it, and how fast it is drawn to it (a second).
const JUMP := 3.0
const DRAWN := 0.8
## The benchmark's front (`held`) crosses the view again and again, from this far before the player to as far behind.
const HELD_REACH := 14.0
## The part's name in «Что рисуется» (parts).
const PART := "effects: front of a downpour"

var game
var fx
## Where the front is: the way it goes (x east, y south, of length 1) and how far along it its line is (world units); off with INF (_go).
var way := Vector2.RIGHT
var at := INF
## The line is so near the view that the splashes behind it are to be laid out already.
var near := false
var held := false
var put_out := false
## How far the front has gone as it is drawn: the snapshots bring its way by jerks (_go).
var _gone := -1.0
## How hard the rain it brings falls.
var _strength := 1.0
var _crosses := false
var _amount := 0.0
var _time := 0.0
var _mat := ShaderMaterial.new()


func _init(g, effects) -> void:
	game = g
	fx = effects
	_mat.shader = WallShader
	material = _mat
	visible = false


func parts() -> Array:
	return [[PART, func(hide_it: bool) -> void: put_out = hide_it]]


## Moves the line by the clock's front (RainFront): the one of its lines that comes to the player.
func _go(delta: float, clock) -> void:
	if game.player == null:
		at = INF
		return
	var p: Vector3 = game.player.position
	if held:
		way = Vector2.RIGHT
		_strength = 1.0
		_gone = fposmod(maxf(_gone, 0.0) + RainFront.PACE * delta, HELD_REACH * 2.0)
		at = p.x - HELD_REACH + _gone
		return
	if put_out or not RainFront.on(clock) or clock.dry_in(clock.biome):
		_gone = -1.0
		at = INF
		return
	var gone: float = clock.front_gone
	_gone += RainFront.PACE * delta
	_gone = gone if absf(gone - _gone) > JUMP else lerpf(_gone, gone, minf(1.0, DRAWN * delta))
	way = Vector2.from_angle(clock.front_way)
	at = RainFront.along(clock, p) - RainFront.ahead(clock, p) + _gone - gone
	_strength = clock.WEATHERS[clock.weather].get("rain", 0.0)


## How the drops fall on the picture in a wind of strength `wind` along `dir`: pixels of it a second.
static func falls(dir: Vector2, wind: float) -> Vector2:
	var lean: Vector2 = dir * EffectsWeather.rain_lean(wind)
	return Vector2(lean.dot(PixelView.right), PixelView.slope - lean.dot(PixelView.up) * PixelView.squash) * DROPS_FALL / PX


## How hard it rains anywhere in the view: behind the line as hard as the downpour coming, before the clock says so.
func rain(clock) -> float:
	return maxf(clock.rain, _strength) if visible or near else clock.rain


## How hard it rains over the whole of the view: not yet while the line crosses it.
func everywhere(clock) -> float:
	return clock.rain if _crosses else rain(clock)


## Tells the rain's particles and splashes where the line is.
func _tell(v: Vector3) -> void:
	for p: GeometryInstance3D in [fx.rain, fx.downpour]:
		PixelView.give((p.mesh as QuadMesh).material, &"rain_front", v)
	if fx.splashes != null:
		for m: MultiMeshInstance3D in [fx.splashes.splashes, fx.splashes.drips]:
			PixelView.give((m.multimesh.mesh as QuadMesh).material, &"rain_front", v)


func update(delta: float, sky, clock, indoor: bool) -> void:
	var view = game.view
	_go(delta, clock)
	_tell(Vector3(way.x, way.y, at) if at < INF else Vector3(0.0, 0.0, 1.0))
	if view == null or game.player == null or at == INF or view.perspective or not fx.enabled:
		visible = false
		near = false
		return
	_time += delta
	var size := Vector2(view.image_size)
	# The ground at the player's height under a pixel, as two linear functions of it.
	var y: float = game.player.position.y
	var mid: Vector2 = view.image_of(Vector3(game.player.position.x, y, game.player.position.z))
	var here := Vector2(game.player.position.x, game.player.position.z)
	var east := PixelView.right * PX
	var south := -PixelView.up * PX / PixelView.squash
	var side := Vector2(-way.y, way.x)
	var a := Vector2(east.dot(way), south.dot(way))
	var l := Vector2(east.dot(side), south.dot(side))
	var c := here.dot(way) - at - a.dot(mid)
	# The nearest and the farthest corner of the view from the line.
	var least := INF
	var most := -INF
	for k in 4:
		var d := a.dot(Vector2(size.x * (k & 1), size.y * (k >> 1))) + c
		least = minf(least, d)
		most = maxf(most, d)
	_amount = move_toward(_amount, 0.0, delta / FADES) if most < -2.0 else 1.0
	var lifted := south.dot(way) / PX * PixelView.slope
	_crosses = most > 0.0
	near = least < 14.0 and _amount > 0.0 and not indoor
	visible = least < 6.0 + maxf(0.0, -lifted * 9.0) and _amount > 0.0 and not indoor
	if not visible:
		return
	var falling := falls(way, clock.storm_wind)
	_mat.set_shader_parameter("ahead_of", Vector3(a.x, a.y, c))
	_mat.set_shader_parameter("along_of", Vector3(l.x, l.y, here.dot(side) - l.dot(mid)))
	_mat.set_shader_parameter("place", at)
	_mat.set_shader_parameter("lifted", lifted)
	_mat.set_shader_parameter("falls", falling.normalized())
	_mat.set_shader_parameter("pace", falling.length())
	_mat.set_shader_parameter("time", _time)
	_mat.set_shader_parameter("light", clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0))
	_mat.set_shader_parameter("amount", _amount)
	_mat.set_shader_parameter("damp", 0.0 if held else 1.0 - clock.wet)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(game.view.image_size)), Color.WHITE)
