extends Node2D
## The picture under the water (diving, the user's pick 2026-12-27 «Светлая вода»): the light coming down in shafts, the blue
## of the water thicker to the edges, one rectangle over the 3D view in its own viewport as RainWall (dive_view.gdshader), and
## over it the diver's bubbles, which stay in the world (DiveBubbles). The shaders of the world read the global `dive` (x: how far under, 0..1, y: the water's surface): the
## water over the diver turns clear with a net of light on it, the land over it goes dark (veil_ahead of common.gdshaderinc).
## The CameraRig sways the picture a little (SWAYS). Drawn and told only while one dives.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const DiveBubbles := preload("res://src/client/view/camera/dive_bubbles.gd")
const DiveShader := preload("res://shaders/dive_view.gdshader")

const CELL := 0.5
## Seconds the picture takes to change going under and coming up.
const COMES := 0.45
const SWAYS := 0.3
## The middle of the body over the feet, world units (roll_card of common.gdshaderinc turns it about that).
const MIDDLE := 0.56
## How high the bubbles rise where there is no water (the benchmark's novelties), world units.
const DRY := 3.0
## The part's name in «Что рисуется» (parts).
const PART := "effects: under the water"

var game
## How far under the picture is, 0..1.
var amount := 0.0
## Under the water wherever the player is (the benchmark's novelties).
var held := false
var put_out := false
var _top := 0.0
var _told := Vector2.ZERO
var _time := 0.0
var _mat := ShaderMaterial.new()
var bubbles := DiveBubbles.new()


func _init(g) -> void:
	game = g
	_mat.shader = DiveShader
	material = _mat
	add_child(bubbles)
	visible = false


func parts() -> Array:
	return [[PART, func(hide_it: bool) -> void: put_out = hide_it]]


func update(delta: float, light: float) -> void:
	var p = game.player
	if p == null:
		return
	var under: bool = held or p.body.under() and p.riding == "" and not game.view.perspective
	if under:
		_top = p.body.water_level * CELL if p.body.water_level > -INF else p.position.y + 1.0
	amount = move_toward(amount, 1.0 if under else 0.0, delta / COMES)
	var told := Vector2(smoothstep(0.0, 1.0, amount), _top) if amount > 0.0 else Vector2.ZERO
	if told != _told:
		_told = told
		RenderingServer.global_shader_parameter_set("dive", told)
	var wet: bool = p.body.water_level > -INF
	var air := clampf(game.character.air_left() / 5.0, 0.0, 1.0) if game.character != null else 1.0
	bubbles.step(delta, under, _mouth(p), _top if wet or not held else p.position.y + DRY, air)
	visible = (amount > 0.0 or not bubbles.all.is_empty()) and not put_out and not game.view.perspective
	if not visible:
		return
	_time += delta
	light = clampf(light, 0.12, 1.0)
	bubbles.show_by(game.view, told.x, light)
	_mat.set_shader_parameter("amount", told.x)
	_mat.set_shader_parameter("time", _time)
	_mat.set_shader_parameter("light", light)
	_mat.set_shader_parameter("size", Vector2(game.view.image_size))
	_mat.set_shader_parameter("mouth", game.view.image_of(p.position + Vector3(0.0, MIDDLE, 0.0)) + p.mouth_off)
	queue_redraw()


## Where the diver's mouth is in the world: as drawn, in the plane of the picture.
func _mouth(p) -> Vector3:
	var off: Vector2 = p.mouth_off / PixelView.PIXELS_PER_UNIT
	return p.position + Vector3(PixelView.right.x * off.x, MIDDLE - off.y / maxf(PixelView.slope, 0.2), PixelView.right.y * off.x)


## How much the picture sways now.
func sway() -> float:
	return amount * SWAYS


func _draw() -> void:
	if amount <= 0.0:
		# Only the bubbles left behind are still on their way up.
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(game.view.image_size)), Color.WHITE)
