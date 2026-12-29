extends Node3D
## The sign of a sunken boat (Wrecks; the user's pick 6А, 2026-12-29): now and then a few bubbles come up and burst on the
## water over the nearest one near the player, with a small ring. Nothing on ice. Held by WaterEffects (its part
## WRECKS_PART), stepped with it; the boats near are looked for only as the next bubbles are due.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## How near the player (cells) a boat bubbles.
const NEAR := 28.0
## Seconds between two handfuls of bubbles, from-to, and how long one goes on.
const GAP := Vector2(3.0, 7.0)
const LASTS := 1.4

var game
## WaterEffects: its emitters' maker (fx) and its rings.
var water
## Where the bubbles come up now, world units on the water (INF for none).
var at := Vector3.INF
var _bubbles: CPUParticles3D
var _wait := GAP.x
var _left := 0.0


func _init(g, w) -> void:
	game = g
	water = w


func _ready() -> void:
	var fx = water.fx
	_bubbles = fx._emitter(7, 0.9, Vector2(2.0 * PX, 2.0 * PX), 1.4)
	fx.remove_child(_bubbles)
	add_child(_bubbles)
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bubbles.emission_box_extents = Vector3(CELL * 0.5, 0.02, CELL * 0.5)
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 10.0
	_bubbles.initial_velocity_min = 0.08
	_bubbles.initial_velocity_max = 0.18
	_bubbles.gravity = Vector3.ZERO
	_bubbles.color_ramp = fx._ramp([Color(0.85, 0.95, 1.0, 0.0), Color(0.88, 0.97, 1.0, 0.9), Color(0.95, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	((_bubbles.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("sky_only", 0.0)
	_bubbles.emitting = false


## Steps them by `delta` seconds; `on` false stops them (the part hidden, the effects off, indoors).
func step(delta: float, on: bool) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0 or not on:
			_left = 0.0
			_bubbles.emitting = false
		return
	_wait -= delta
	if _wait > 0.0 or not on:
		return
	_wait = randf_range(GAP.x, GAP.y)
	at = _found()
	if at.is_finite():
		_left = LASTS
		_bubbles.position = at - Vector3(0.0, 0.03, 0.0)
		_bubbles.emitting = true
		water.ring(at)


## A place on the open water over the nearest sunken boat within NEAR of the player; INF for none.
func _found() -> Vector3:
	if game.player == null or game.placed == null:
		return Vector3.INF
	var best := Vector3.INF
	var least := NEAR * CELL
	for e: Dictionary in game.placed.wrecks:
		var c := Placed.center(e)
		var d := Vector2(c.x - game.player.position.x, c.z - game.player.position.z).length()
		if d < least:
			least = d
			best = c
	if not best.is_finite():
		return best
	var top: float = water.water_top(floori(best.x / CELL), floori(best.z / CELL))
	return Vector3(best.x, top, best.z) if top != -INF else Vector3.INF
