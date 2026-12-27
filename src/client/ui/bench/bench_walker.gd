extends RefCounted
## The benchmark's beast walking round the player by the campfire at night (Benchmark, `walker`; optimization row 24,
## DRAW-5A): a copy of the player's figure on the layer of what moves on its own (PixelView.LAYER_MOVING), casting
## its shadow, a step round a circle each frame. A light with a real shadow draws its shadow again whenever a
## shadow-casting thing it lights moves (Godot 4.5.1 renderer_scene_cull.cpp, pairing by the light's cull mask): on
## its own layer the figure is lit by the light's twin and the campfire's cube is drawn ShadowRefresh's 10 times a
## second; with `PixelView.moving_lit` (the case «as before») the real shadow lights it and the cube is drawn every
## frame, as when the animals stood on LAYER_THINGS.

const PixelView := preload("res://src/client/common/pixel_view.gd")

## How far from where the player stands it walks, and how long a round takes.
const RADIUS := 1.5
const ROUND_MS := 4000.0

var node: MeshInstance3D
var _centre := Vector3.ZERO


## The walker by the player of `game`, null where the player has no figure.
static func make(game) -> RefCounted:
	var figure: MeshInstance3D = game.player.sprite if game.player != null and "sprite" in game.player else null
	if figure == null or figure.mesh == null or not figure.is_inside_tree():
		return null
	var w := new()
	w.node = MeshInstance3D.new()
	w.node.mesh = figure.mesh
	w.node.material_override = figure.material_override
	w.node.layers = PixelView.LAYER_MOVING
	w._centre = figure.global_position
	game.world_root.add_child(w.node)
	w.step()
	return w


## The next step round, by the clock (the same pace at any frame rate).
func step() -> void:
	var a := Time.get_ticks_msec() / ROUND_MS * TAU
	node.global_position = PixelView.snap(_centre + Vector3(cos(a), 0.0, sin(a)) * RADIUS)


func drop() -> void:
	if is_instance_valid(node):
		node.queue_free()
