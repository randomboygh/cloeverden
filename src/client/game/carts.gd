extends Node
## The carts behind the animals put to them (Tack.CARTED, docs/systems/wildlife/riding.md), as drawn. A cart is the client's alone: the
## server knows of a cart only what is in it, so it stands in nobody's way and nothing stands in its. It goes after its animal
## on the shafts, turned as Creatures steers it (`heading`): the axle REACH behind the animal's middle, on the ground there, the shafts
## tipped to the ground under the animal; its wheels turn by the way they roll, and what lies in it shows how full it is. Its parts
## are models of the item that is a `cart`: `<model>_body`, `_wheel`, `_load_1` to `_load_3` (tools/art/voxels/voxel_cart_art.gd).

const Items := preload("res://src/shared/content/items.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

const CELL := WorldData.CELL
## A voxel of its models in world units: 8 a cell.
const VOXEL := CELL / 8.0
## How far the axle is behind the middle of the animal, the wheels' radius and how far from the middle each stands.
const REACH := 17.0 * VOXEL
const WHEEL := 6.0
const WHEELS := [-9.0, 8.0]
## Where the driver sits: ahead of the axle, and how many pixels over the ground.
const SEAT := 5.0 * VOXEL
const SEAT_UP := 11
## The middle of the cart over the ground, for a tap on it.
const MIDDLE := 0.45
## The steepest it tips, and how fast it settles on ground of another height (a second).
const TIPS := 0.45
const SETTLES := 9.0
## The culling box is as much larger than the cart (Boats.FIT_MARGIN).
const FIT_MARGIN := 0.2

var game
## By the animal's number.
var _rigs := {}
var _meshes := {}


class Rig:
	var node: Node3D
	var wheels: Array[Node3D] = []
	var parts: Array[MeshInstance3D] = []
	var cargo: MeshInstance3D = null
	var fill := -1
	## The height it stands at, NAN till first set down.
	var high := NAN
	var axle := Vector2.ZERO
	var spun := 0.0
	var fitted: Array = []


## `g` is the Main node.
func _init(g = null) -> void:
	game = g
	# After the animals under their drivers have gone where they are this frame (Horseback).
	process_priority = 2


func _process(delta: float) -> void:
	if game == null or game.wildlife == null or game.creatures == null or not game.ready_to_play:
		return
	for id: int in _rigs.keys():
		var a = game.wildlife.by_id(id)
		if a == null or a.gone or a.tack < Tack.CARTED:
			_drop(id)
	for a in game.wildlife.animals:
		if a.tack >= Tack.CARTED and not a.gone and a.near:
			_draw(a, delta)


## Forgets the models read, for a reload of the mods.
func reread() -> void:
	for id: int in _rigs.keys():
		_drop(id)
	_meshes = {}


## Where in the world the middle of the cart behind animal `a` is, Vector3.INF for none drawn.
func middle(a) -> Vector3:
	var r: Rig = _rigs.get(a.id)
	return Vector3.INF if r == null else Vector3(r.axle.x, r.high + MIDDLE, r.axle.y)


## Where the driver of animal `a` sits, from its middle on the ground (world units).
func seat(a) -> Vector3:
	var back: Vector2 = game.creatures.heading(a) * (SEAT - REACH)
	var r: Rig = _rigs.get(a.id)
	return Vector3(back.x, 0.0 if r == null else r.high - a.pos.y, back.y)


func _draw(a, delta: float) -> void:
	var sprite: MeshInstance3D = game.creatures.sprite_of(a)
	if sprite == null:
		return
	var r: Rig = _rigs.get(a.id)
	if r == null:
		r = _make()
		_rigs[a.id] = r
	_fill(r, a.tack - Tack.CARTED)
	r.node.visible = sprite.visible
	var way: Vector2 = game.creatures.heading(a)
	var axle := Vector2(a.pos.x, a.pos.z) - way * REACH
	var under := _ground(a, axle)
	r.spun += (axle - r.axle).dot(way) / (WHEEL * VOXEL) if r.high == r.high and axle.distance_to(r.axle) < 1.0 else 0.0
	r.high = lerpf(r.high, under, 1.0 - exp(-SETTLES * delta)) if r.high == r.high and absf(under - r.high) < 1.5 else under
	r.axle = axle
	var tip := clampf(atan2(a.pos.y - r.high, REACH), -TIPS, TIPS)
	var stands := Transform3D((Basis(Vector3.UP, atan2(way.x, way.y)) * Basis(Vector3.RIGHT, -tip)).scaled(Vector3.ONE * VOXEL), Vector3(axle.x, r.high, axle.y))
	var now := [stands, PixelView.box_views]
	if now == r.fitted:
		return
	r.fitted = now
	r.node.transform = stands
	for w in r.wheels:
		w.rotation.x = fposmod(r.spun, TAU)
	_fit(r)


## The height of the ground under `axle`, near that under its animal `a`: the floor there, not the roof over it.
func _ground(a, axle: Vector2) -> float:
	var y: float = game.world.ground_height(axle.x / CELL, axle.y / CELL, floori(a.pos.y / CELL) + 1) * CELL
	return a.pos.y if y < 0.0 else clampf(y, a.pos.y - 1.0, a.pos.y + 1.0)


func _make() -> Rig:
	var r := Rig.new()
	r.node = Node3D.new()
	add_child(r.node)
	r.parts.append(_part(_mesh("_body"), r.node))
	for x: float in WHEELS:
		var pivot := Node3D.new()
		pivot.position = Vector3(x, WHEEL, 0.0)
		r.node.add_child(pivot)
		r.wheels.append(pivot)
		var wheel := _part(_mesh("_wheel"), pivot)
		wheel.position.y = -WHEEL
		r.parts.append(wheel)
	r.cargo = _part(null, r.node)
	return r


func _part(mesh: Mesh, on: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = game.low_mat
	m.layers = PixelView.LAYER_MOVING
	on.add_child(m)
	return m


## Shows in `r` what lies in it, `fill` of Tack.FILLS.
func _fill(r: Rig, fill: int) -> void:
	if fill == r.fill:
		return
	r.fill = fill
	r.cargo.mesh = _mesh("_load_%d" % fill) if fill > 0 else null
	r.cargo.visible = fill > 0
	r.fitted = []


func _mesh(part: String) -> Mesh:
	if not _meshes.has(part):
		var id: String = Tack.cart_item()
		var model = VoxelProps.of_item(Items.get_item(id), true, part) if id != "" else null
		_meshes[part] = model.build_mesh() if model != null else null
	return _meshes[part]


## Sets the boxes the parts are culled by to where the shaders draw them (as Boats._fit): the whole cart's for each.
func _fit(r: Rig) -> void:
	var body: Mesh = r.parts[0].mesh
	if body == null:
		return
	var whole := body.get_aabb()
	if r.cargo.mesh != null:
		whole = whole.merge(r.cargo.mesh.get_aabb())
	# The wheels stand out past the sides, down to the ground.
	whole = whole.merge(AABB(Vector3(WHEELS[0], 0.0, -WHEEL), Vector3(WHEELS[1] + 1.0 - WHEELS[0], WHEEL * 2.0, WHEEL * 2.0)))
	var box := PixelView.sheared_box(r.node.transform * whole, FIT_MARGIN)
	for m: MeshInstance3D in r.parts + [r.cargo]:
		m.custom_aabb = _to_node(r, m).affine_inverse() * box


static func _to_node(r: Rig, m: MeshInstance3D) -> Transform3D:
	var on := m.get_parent() as Node3D
	return r.node.transform * m.transform if on == r.node else r.node.transform * on.transform * m.transform


func _drop(id: int) -> void:
	var r: Rig = _rigs[id]
	_rigs.erase(id)
	r.node.queue_free()
