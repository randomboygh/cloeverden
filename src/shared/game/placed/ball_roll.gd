extends RefCounted
## How a ball (an item's `ball`, Balls) rolls once it is kicked. The server reckons it by its rule and each client for
## what it draws, both from the same place and speed and by the same steps (STEP), so a kick is one message (Protocol.BALL)
## and nothing is told while it rolls. It goes as a body walks (Body): over slopes but not up a step, round trunks, off an
## edge down to the ground, where it hops; a wall, a shut door, a chest throw it back. The water's edge and the brink of a
## drop deeper than FALL_MOST stop it, so that it is never lost.

const Body := preload("res://src/shared/game/player/body.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Seconds of one step, and the most of them reckoned at once (a long frame).
const STEP := 1.0 / 40.0
const STEPS_MOST := 20
## How fast it slows, cells a second each second: on the ground and on ice; under SLOW cells a second it stops.
const DRAG := 6.5
const DRAG_ICE := 1.5
const SLOW := 0.8
## How much more it slows for each cell up a slope to a cell along it (less down one), and the least and the most of it.
const UPHILL := 2.0
const DRAG_LEAST := 0.4
const DRAG_MOST := 4.0
## What is left of its speed off a wall, and off the water's edge or a brink.
const BOUNCE := 0.6
const BOUNCE_EDGE := 0.2
## What is left of the speed of its fall as it hops off the ground, and the least such speed it hops at (cells a second).
const HOP := 0.45
const HOP_LEAST := 6.0
## How far ahead of its middle it looks for the water's edge (cells), and how deep it falls at most.
const AHEAD := 0.45
const FALL_MOST := 12
## The slowest it strikes a wall or the ground at to be heard (cells a second).
const HEARD := 1.5

var world
## Where it is (world units, its middle on the ground) and how fast it goes (cells a second, x east, y south).
var at := Vector3.ZERO
var speed := Vector2.ZERO
## Whether it still rolls.
var rolling := true
## Seconds since the kick.
var age := 0.0
## How fast it went (cells a second) at each thing it struck since they were looked at last; the one who hears empties it.
var struck: PackedFloat32Array = []
var _body
var _was := Vector3.ZERO
var _left := 0.0


func _init(land, from: Vector3, way: Vector2) -> void:
	world = land
	at = from
	_was = from
	speed = way
	# (Of its own, without a clock: the weather does not reach it, and the client's clock is not quite the server's.)
	_body = Body.new()
	_body.world = land
	_body.on_ground = true


## Rolls on for `seconds`, by whole steps.
func step(seconds: float) -> void:
	_left = minf(_left + seconds, STEP * STEPS_MOST)
	while _left >= STEP and rolling:
		_left -= STEP
		age += STEP
		_was = at
		_go()


## Where it is drawn between two steps.
func shown() -> Vector3:
	return _was.lerp(at, clampf(_left / STEP, 0.0, 1.0)) if rolling else at


func _go() -> void:
	var fast := speed.length()
	var way := speed / maxf(fast, 0.001)
	if fast > 0.0 and _barred(at / CELL + Vector3(way.x, 0.0, way.y) * AHEAD):
		speed *= -BOUNCE_EDGE
		way = -way
		fast *= BOUNCE_EDGE
	_body.move_input = way
	_body.speed_scale = fast / Body.SPEED
	# (On ice a body gathers speed little by little: a ball has it.)
	_body.glide = speed
	var fell: float = _body.velocity_y
	var grounded: bool = _body.on_ground
	at = _body.step(at, STEP, false)
	for axis in 2:
		# A wall stopped the body along this axis (Body._move_flat).
		if speed[axis] != 0.0 and _body.glide[axis] == 0.0:
			_strike(absf(speed[axis]))
			speed[axis] *= -BOUNCE
	if _body.on_ground and not grounded and fell < -HOP_LEAST:
		_strike(-fell)
		_body.velocity_y = -fell * HOP
		_body.on_ground = false
	elif _body.on_ground:
		var run := Vector2(at.x - _was.x, at.z - _was.z).length()
		var slope := (at.y - _was.y) / run if grounded and run > 0.001 else 0.0
		var drag: float = DRAG_ICE if _body.on_ice(at / CELL) else DRAG * clampf(1.0 + UPHILL * slope, DRAG_LEAST, DRAG_MOST)
		speed = speed.move_toward(Vector2.ZERO, drag * STEP)
		rolling = speed.length() > SLOW


func _strike(how_fast: float) -> void:
	if how_fast >= HEARD and struck.size() < 8:
		struck.append(how_fast)


## Whether the ball does not go on to `p` (cells): water that is not frozen there or down there, a drop deeper than
## FALL_MOST, land not in memory.
func _barred(p: Vector3) -> bool:
	var x := floori(p.x)
	var z := floori(p.z)
	var chunk = world.chunk_at(x, z)
	if chunk == null or not chunk.final:
		return true
	for y in range(floori(p.y + 0.01), maxi(floori(p.y) - FALL_MOST, 0) - 1, -1):
		if world.get_cell(x, y, z) == Mat.WATER:
			return not world.frozen_at(x, z)
		if world.is_solid(x, y, z):
			return false
	return true
