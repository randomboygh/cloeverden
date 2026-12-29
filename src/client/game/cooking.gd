extends RefCounted
## What cooks at the fires set down (a campfire, a fireplace: StationLoads), drawn at them as it goes on: the pieces on
## their sticks brown, the pot fills with the colour of its dish (CookingModel). Owned by Props, which tells it of the
## fires as they come and go; drawn anew only when what is seen changes (a slot laid, taken or a step browner).

const CookingModel := preload("res://src/client/view/models/cooking_model.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

## How far from over a campfire's flames towards the eye, and how much higher, its light shines while something hangs
## round them (Effects.light_before), in world units. It keeps over the fire's own stones (half a unit): past them
## someone right at the fire stood beside the light, not before it, and threw their shadow aside. LOW with a ceiling two
## cells up, which would shut it in.
const BEFORE := Vector2(0.45, 0.5)
const BEFORE_LOW := Vector2(0.45, 0.15)

var game
## The fires watched, by cell: {e, node (null for nothing seen), seen (CookingModel.foods as drawn), turn (as drawn)}.
var _fires := {}


func _init(g) -> void:
	game = g


## Whether what lies in thing `e` is drawn at it: a fire things cook at in a moment (Items.quick).
static func shows(e: Dictionary) -> bool:
	return e.get("items") != null and Items.quick(e.item) and Placed.is_fire(e)


func add(e: Dictionary) -> void:
	if not shows(e):
		return
	remove(e.key)
	_fires[e.key] = {"e": e, "node": null, "seen": [], "turn": int(e.get("turn", 0))}
	var tell := _on_changed.bind(e.key)
	if not e.items.changed.is_connected(tell):
		e.items.changed.connect(tell)
	_on_changed(e.key)


func remove(cell: Vector3i) -> void:
	if _fires.has(cell):
		if _fires[cell].node != null:
			_fires[cell].node.queue_free()
		_fires.erase(cell)


## Carries what cooks at the fire of `cell` by `by` from where it stands, turned `turn`, with the fire dragged about
## (Props.hold_at).
func shift(cell: Vector3i, by: Vector3, turn: int) -> void:
	var f: Dictionary = _fires.get(cell, {})
	if f.is_empty():
		return
	var turned: bool = f.turn != turn
	f.turn = turn
	if f.node != null:
		f.node.position = Vector3(f.e.cell) * WorldData.CELL + by
		if turned:
			f.node.mesh = _mesh(f)


## The fire of `cell` was lit again: its new light falls on what hangs there as the one before did.
func relit(cell: Vector3i) -> void:
	if _fires.has(cell):
		_light(_fires[cell])


## A block came or went at `cell`: a ceiling over a fire lowers its light.
func on_cell_changed(cell: Vector3i) -> void:
	for x in 2:
		for z in 2:
			relit(cell - Vector3i(x, 2, z))


## The contour of things switched on or off (Props.recontour): what cooks is drawn with it or without.
func recontour() -> void:
	for f: Dictionary in _fires.values():
		if f.node != null:
			f.node.mesh = _mesh(f)


func _mesh(f: Dictionary) -> ArrayMesh:
	return CookingModel.mesh(f.seen, Placed.is_hearth(f.e), f.turn)


func _on_changed(cell: Vector3i) -> void:
	var f: Dictionary = _fires.get(cell, {})
	if f.is_empty():
		return
	var seen := CookingModel.foods(f.e)
	if seen == f.seen:
		return
	f.seen = seen
	_light(f)
	if seen.is_empty():
		if f.node != null:
			f.node.queue_free()
			f.node = null
		return
	if f.node == null:
		f.node = MeshInstance3D.new()
		f.node.material_override = game.world_mat
		f.node.scale = Vector3.ONE / 16.0
		f.node.position = Vector3(f.e.cell) * WorldData.CELL
		f.node.layers = PixelView.LAYER_COOKING
		# (In the model's 1/16 scale.)
		f.node.extra_cull_margin = PixelView.cull_margin(f.node.position.y) * 16.0
		game.world_root.add_child(f.node)
	f.node.mesh = _mesh(f)


## The light of campfire `f` falls on what hangs round its flames from the eye's side (Effects.light_before): right over
## them it left the near side of a pot black.
func _light(f: Dictionary) -> void:
	var rec: Dictionary = game.props.fire_at(f.e.key)
	if rec.get("fire") != null and not Placed.is_hearth(f.e):
		game.effects.light_before(rec.fire.light, before(game.world, f.e.cell) if not f.seen.is_empty() else Vector2.ZERO)


## BEFORE for a campfire at `cell` of world `w`, or BEFORE_LOW under a low ceiling.
static func before(w, cell: Vector3i) -> Vector2:
	for x in 2:
		for z in 2:
			if w.is_solid(cell.x + x, cell.y + 2, cell.z + z):
				return BEFORE_LOW
	return BEFORE
