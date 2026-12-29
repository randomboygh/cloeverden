extends RefCounted
## How a beast is drawn on ground that rises under its length. Its picture is a flat card upright over the middle of its feet
## and is hidden by what is nearer the camera, by the height: a slope going up to its side, or the bank beside one lying in the
## water, covered that end of a long body (a crocodile's tail in the sand). So the ends of the card are drawn nearer by as much
## as the ground under them is higher than its feet (PixelView.incline_sprite); what stands before it still covers it.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CELL := WorldData.CELL
## The ground is asked every so many cells along the body.
const ASK_EVERY := 0.75
## A rise of more than this in a cell is no slope but a wall, a roof or a cliff: the body is behind it, as it was.
const WALL := 1.6
## How much over the ground the lifted card is (world units).
const OVER := 1.0 / 16.0
## Laid anew once it went so far (world units), and after so many seconds in any case (the ground under it dug).
const AGAIN_AFTER := 0.2
const AGAIN_IN := 2.0


## The lifts (PixelView.incline_sprite) of a body with its feet's middle at `at`, `half` world units long to each side of it on
## the screen, in a picture `wide` world units to each side.
static func lifts(world, at: Vector3, half: float, wide: float) -> Vector3:
	if half <= 0.0:
		return Vector3.ZERO
	var left := _side(world, at, -PixelView.right, half, wide)
	var right := _side(world, at, PixelView.right, half, wide)
	return Vector3(left.y, maxf(left.x, right.x), right.y)


## The lifts at the middle and at the end of the picture that keep the body's side along `way` over the ground: never more than
## the ground's own rise, so a step near its middle lifts the middle too.
static func _side(world, at: Vector3, way: Vector2, half: float, wide: float) -> Vector2:
	var n := maxi(1, ceili(half / (CELL * ASK_EVERY)))
	var from := maxf(at.y, _surface(world, at.x, at.z))
	var rises := PackedFloat32Array()
	var most := 0.0
	for i in range(1, n + 1):
		var far := half * i / n
		var x := at.x + way.x * far
		var z := at.z + way.y * far
		var top := _ground(world, x, z)
		if top - from > WALL * maxf(CELL, half / n):
			break
		from = maxf(top, _surface(world, x, z))
		rises.append(top - at.y)
		most = maxf(most, top - at.y)
	if most <= 0.01:
		return Vector2.ZERO
	most += OVER
	var middle := 0.0
	for i in rises.size():
		var part := float(i + 1) / n
		if part < 1.0:
			middle = maxf(middle, (rises[i] + OVER - most * part) / (1.0 - part))
	return Vector2(middle, maxf(0.0, middle + (most - middle) * wide / half))


## The ground at a world point, the bed under water, in world units.
static func _ground(world, x: float, z: float) -> float:
	var y: float = world.ground_height(x / CELL, z / CELL)
	if y > 0.0:
		return y * CELL
	var bits: int = world.water_col(floori(x / CELL), floori(z / CELL))
	if bits == 0:
		return 0.0
	return (WorldData.top_level(~bits & ((1 << WorldData.top_level(bits)) - 1)) + 1) * CELL


## The surface of the water at a world point, -INF where there is none.
static func _surface(world, x: float, z: float) -> float:
	var bits: int = world.water_col(floori(x / CELL), floori(z / CELL))
	return (WorldData.top_level(bits) + 1) * CELL if bits != 0 else -INF
