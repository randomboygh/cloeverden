extends Node2D
## The front of a downpour coming with the wind (the user's pick, decision 323, item 7): drawn over the 3D view inside its
## own viewport (rain_wall.gdshader), as NearAir. Held by Effects (`wall`), stepped by Sky.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WallShader := preload("res://shaders/rain_wall.gdshader")

## Seconds the thick rain behind the line takes to thin out to the weather's own once the line has left the view.
const FADES := 7.0
const PX := 1.0 / 16.0
const STRENGTH := 1.0

var game
var fx
## Where the front is: the way it goes (x east, y south, of length 1) and how far along it its line is (world units); off with INF.
var way := Vector2.RIGHT
var at := INF
var _amount := 0.0
var _time := 0.0
var _mat := ShaderMaterial.new()


func _init(g, effects) -> void:
	game = g
	fx = effects
	_mat.shader = WallShader
	material = _mat
	visible = false


## How far ahead of the line the point `p` lies (world units), below 0 behind it.
func ahead(p: Vector3) -> float:
	return Vector2(p.x, p.z).dot(way) - at


## How hard it rains anywhere in the view: behind the line as hard as the downpour coming, before the clock says so.
func rain(clock) -> float:
	return maxf(clock.rain, STRENGTH) if visible else clock.rain


## Tells the rain's particles and splashes where the line is.
func _tell(v: Vector3) -> void:
	for p: GeometryInstance3D in [fx.rain, fx.downpour]:
		((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("rain_front", v)
	if fx.splashes != null:
		for m: MultiMeshInstance3D in [fx.splashes.splashes, fx.splashes.drips]:
			(m.multimesh.mesh as QuadMesh).material.set_shader_parameter("rain_front", v)


func update(delta: float, sky, clock, indoor: bool) -> void:
	var view = game.view
	_tell(Vector3(way.x, way.y, at) if at < INF else Vector3(0.0, 0.0, 1.0))
	if view == null or game.player == null or at == INF or view.perspective or not fx.enabled:
		visible = false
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
	visible = least < 6.0 + maxf(0.0, -lifted * 9.0) and _amount > 0.0 and not indoor
	if not visible:
		return
	var lean: Vector2 = way * fx.rain_lean(clock.storm_wind)
	var falls := Vector2(lean.dot(PixelView.right), PixelView.slope - lean.dot(PixelView.up) * PixelView.squash)
	_mat.set_shader_parameter("ahead_of", Vector3(a.x, a.y, c))
	_mat.set_shader_parameter("along_of", Vector3(l.x, l.y, here.dot(side) - l.dot(mid)))
	_mat.set_shader_parameter("place", at)
	_mat.set_shader_parameter("lifted", lifted)
	_mat.set_shader_parameter("falls", falls.normalized())
	_mat.set_shader_parameter("pace", falls.length() * 16.0 * 16.0)
	_mat.set_shader_parameter("time", _time)
	_mat.set_shader_parameter("light", clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0))
	_mat.set_shader_parameter("amount", _amount)
	_mat.set_shader_parameter("damp", 1.0 - clock.wet)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(game.view.image_size)), Color.WHITE)
