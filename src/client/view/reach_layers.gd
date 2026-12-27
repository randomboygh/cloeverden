extends RefCounted
## Keeps a fire or a light set down with a real shadow to what its light reaches in the world.
##
## The world is drawn sheared (PixelView), so a light's range in the drawn world is PixelView.light_reach (1.6) times as
## far as it lights in the world, every way. The renderer goes by that range: it lit all the ground and the things in it
## in a pass of the light's own, every frame (Compatibility gives one to each light with a shadow after the first), and
## drew them and the trees into the light's cube at every redrawing, three times what the light touches. So each such
## light has a layer of its own (PixelView.LAYERS_REACH), which what stands within its reach is on beside the layer it is
## on anyway (PixelView.REACHABLE), and lights and casts from that one alone (PixelView.within). By a campfire and two
## lanterns among a base's things a frame of a phone's picture took 491 draw calls instead of 562 and a redrawing of the
## campfire's shadow 154 instead of 215 (2026-12-25), the picture the same.
##
## A node is on every light's layer from when it enters the tree (PixelView.unlit): what nobody puts in order is lit as
## it was, only drawn needlessly. A light taken puts in order what stands round it (take), a chunk's part built anew is
## put in order by itself (fit_part).

const PixelView := preload("res://src/client/common/pixel_view.gd")

## What stands this little past a light's reach is still on its layer (world units): a plant sways, a light moves a little
## (STILL) before what stands round it is put in order again.
const MARGIN := 0.5
const STILL := 0.25

## What tells what stands in a rectangle of the world (its two corners, x and z) that such a light may light or cast from:
## [[GeometryInstance3D, the box of what it draws in the world], …] (Main sets the chunks' and the things'). With none no
## light is given a layer.
var standing: Array[Callable] = []

## The lights that have a layer: light -> [the layer, where it stands in the world, how far it reaches there].
var _kept := {}
## How many more lights may be taken in this look round (begin).
var _left := 0


## A look round for the lights with a real shadow begins (Effects.pick_shadow_fires, some 11 a second). In each one more
## light is taken at most: to put in order the 250 nodes round one among a base's things takes 0.6 ms of a PC, several of a
## phone. Till its turn a light lights and casts by its range, as one without a layer does.
func begin() -> void:
	_left = 1
	for light in _kept.keys():
		if not is_instance_valid(light):
			_kept.erase(light)


## The layer of `light`, which stands at world point `at` and reaches `reach` world units from it; 0 while it has none
## (all are given, or its turn has not come).
func take(light: OmniLight3D, at: Vector3, reach: float) -> int:
	var has: Array = _kept.get(light, [])
	if not has.is_empty() and has[1].distance_to(at) < STILL and absf(has[2] - reach) < STILL:
		return has[0]
	_kept.erase(light)
	var layer := _free_layer()
	if _left <= 0 or layer == 0 or standing.is_empty():
		return 0
	_left -= 1
	_kept[light] = [layer, at, reach]
	# As far as the renderer looks for what it lights: what is out of its reach there leaves its layer.
	var far := Vector2.ONE * PixelView.light_range(reach)
	for told: Callable in standing:
		for one: Array in told.call(Vector2(at.x, at.z) - far, Vector2(at.x, at.z) + far):
			PixelView.reach_by(one[0], reach_of(one[1]))
	return layer


## `light` no longer casts a real shadow: its layer is free for another.
func drop(light: OmniLight3D) -> void:
	_kept.erase(light)


## Part `n` of a chunk was built anew and draws `box` of the world (ChunkStreamer.part_fitted): on the layers of the lights
## that reach it now.
func fit_part(n: GeometryInstance3D, box: AABB) -> void:
	if not _kept.is_empty():
		PixelView.reach_by(n, reach_of(box))


## The layers of the lights that reach `box` of the world, with those no light has now: the next to take one looks over
## what stands round it itself.
func reach_of(box: AABB) -> int:
	var layers := PixelView.LAYERS_REACH
	for k: Array in _kept.values():
		var at: Vector3 = k[1]
		var far: float = k[2] + MARGIN
		if at.clamp(box.position, box.end).distance_squared_to(at) > far * far:
			layers &= ~k[0]
	return layers


## The first layer no light has, 0 when all are given.
func _free_layer() -> int:
	var given := 0
	for k: Array in _kept.values():
		given |= k[0]
	for i in PixelView.REACH_LIGHTS:
		if given & (PixelView.REACH_FIRST << i) == 0:
			return PixelView.REACH_FIRST << i
	return 0
