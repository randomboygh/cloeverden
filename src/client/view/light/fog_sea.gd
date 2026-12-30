extends RefCounted
## The sea of fog of a foggy morning: from a height the low land round lies under fog to one level top, the heights stand
## out of it and the summit itself is clear (`fog_fill` in common.gdshaderinc, fog_at). Only this player's picture: it comes
## as they climb out of the low land, goes as they come down, and lies at a height told from the land about them.

const RoofMap := preload("res://src/client/world/roof_map.gd")
const CELL := 0.5

## How far round the player the land is looked at, in blocks of RoofMap.LOW columns (some 28 cells: about a phone's view).
const LOOK := 7
## The low land is as high as the lowest share of the blocks.
const LOW_SHARE := 0.25
## How many levels over it the sea's top lies, and how many under the feet it stays.
const FILL := 6.0
const UNDER_FEET := 4.0
## How many levels over the low land one stands for the sea to begin, and to be whole.
const RISE := Vector2(8.0, 11.0)
## The morning fog (Clock.morning_mist) it begins with, and is whole with.
const MIST := Vector2(0.1, 0.4)
## How fast it comes and goes, a share a second, and its top moves, in world units a second.
const EASE := 0.35
const TOP_EASE := 1.0
## Seconds between looks at the land.
const EVERY := 0.5

## The height of its top in the world and how much of it there is, 0..1: the shaders' `fog_fill`.
var top := 0.0
var share := 0.0
var _low := -1.0
var _look_in := 0.0


## `delta` seconds on: `mist` is the morning fog now, `feet` where the player stands, in world units, `lows` the coarse map
## of the land (RoofMap.low_image); `open` false where nothing of it may show (under a roof, the levels cut), at once.
func step(delta: float, mist: float, feet: Vector3, lows: Image, open := true) -> Vector2:
	if not open or mist <= 0.0:
		share = 0.0
		_look_in = 0.0
		return Vector2.ZERO
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = EVERY
		_low = low_land(lows, feet)
	var level := feet.y / CELL
	var want := 0.0
	if _low >= 0.0:
		want = smoothstep(RISE.x, RISE.y, level - _low) * smoothstep(MIST.x, MIST.y, mist)
	if want > 0.0:
		var to := minf(_low + FILL, level - UNDER_FEET) * CELL
		top = to if share <= 0.0 else move_toward(top, to, delta * TOP_EASE)
	share = move_toward(share, want, delta * EASE)
	return Vector2(top, share)


## The level of the low land round `feet`: the lowest quarter of the blocks known there; -1 when too few are.
static func low_land(lows: Image, feet: Vector3) -> float:
	var at := Vector2i(floori(feet.x / CELL / RoofMap.LOW), floori(feet.z / CELL / RoofMap.LOW))
	var tops := PackedInt32Array()
	for z in range(at.y - LOOK, at.y + LOOK + 1):
		for x in range(at.x - LOOK, at.x + LOOK + 1):
			var h := lows.get_pixel(x & (RoofMap.LOW_SIZE - 1), z & (RoofMap.LOW_SIZE - 1)).r8
			if h > 0:
				tops.append(h)
	if tops.size() < LOOK * LOOK:
		return -1.0
	tops.sort()
	return float(tops[int(tops.size() * LOW_SHARE)])
