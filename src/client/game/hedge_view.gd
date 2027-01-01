extends RefCounted
## The living hedges (Hedges) as they are drawn: those of a chunk in one mesh of leaves and stems and one of their shadow
## (HedgeModel, in the materials of the trees and bushes, TreeVolumes), made a few cells a frame, anew when one of them or of
## its neighbours comes, goes or is trimmed, on a day one grows or gets shaggy, and as the leaves come and go. The old mesh
## stays until the new one is ready. Owned by Props, which tells it of the things as they come and go.

const Hedges := preload("res://src/shared/game/placed/hedges.gd")
const HedgeModel := preload("res://src/client/view/models/hedge_model.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CHUNK := WorldData.CHUNK
## Microseconds a frame for the hedges being made, and while the world loads.
const BUDGET := 700
const LOAD_BUDGET := 8000
## How far the wind moves them (world units), for the boxes they are culled by.
const SWAY := 1.0
## The part of the summer the roses are in flower: from, to; and the steps they come and go in.
const FLOWERS := [0.0, 0.6]
const FLOWER_STEPS := 6
## How much nearer to the eye the flowers are drawn (world units).
const NEARER := 0.35

var game
## The hedges by chunk: Vector2i -> {cell: record}.
var _hedges := {}
## The nodes by chunk: [leaves and stems, their shadow, flowers], each with its own box as meta "whole".
var _nodes := {}
var _queue := {}
var _job
var _key: Vector2i
var _left: Array = []
var _flowers := {}
## What all were asked for last: the day, whether the leaves hang (TreeVolumes.stage), how much is in flower.
var _day := -1
var _stage := -1
var _bloom := -1


func _init(g) -> void:
	game = g


static func _chunk(c: Vector3i) -> Vector2i:
	return Vector2i(floori(c.x / float(CHUNK)), floori(c.z / float(CHUNK)))


func add(e: Dictionary) -> void:
	_hedges.get_or_add(_chunk(e.cell), {})[e.cell] = e
	changed(e.cell)


func remove(e: Dictionary) -> void:
	var key := _chunk(e.cell)
	if _hedges.has(key) and _hedges[key].erase(e.cell):
		changed(e.cell)


## A thing came or went in `cell`: the hedges there and beside it are made anew.
func changed(cell: Vector3i) -> void:
	for d: Vector3i in [Vector3i.ZERO] + Hedges.SIDES:
		var key := _chunk(cell + d)
		if _hedges.has(key):
			_ask(key)


func _ask(key: Vector2i) -> void:
	_queue[key] = true
	if _job != null and _key == key:
		_job = null


func update() -> void:
	if _hedges.is_empty() or game.world == null or game.clock == null:
		return
	_follow_year()
	var till := Time.get_ticks_usec() + (BUDGET if game.ready_to_play else LOAD_BUDGET)
	while _job != null or _begin():
		if not _step(till):
			return


## Those a day changed, and all as their leaves come and go or the roses flower, are drawn anew.
func _follow_year() -> void:
	var day: int = game.clock.day
	if day != _day:
		if game.host == null:
			game.world.build_day = day
		game.placed.grow_hedges()
		for key: Vector2i in _hedges:
			for e: Dictionary in _hedges[key].values():
				if _day < 0 or Hedges.age(e, _day) != Hedges.age(e, day) or Hedges.shag(e, _day) != Hedges.shag(e, day):
					_ask(key)
					break
		_day = day
	var bloom := bloom_now(game.clock)
	if TreeVolumes.stage != _stage or bloom != _bloom:
		_stage = TreeVolumes.stage
		_bloom = bloom
		for key: Vector2i in _hedges:
			_ask(key)


## How much of the roses is in flower by clock `clock`, 0 to FLOWER_STEPS.
static func bloom_now(clock) -> int:
	if clock.season != 1:
		return 0
	var part: float = clock.season_part()
	var at := inverse_lerp(FLOWERS[0], FLOWERS[1], part)
	return 0 if at < 0.0 or at > 1.0 else ceili(clampf(minf(at, 1.0 - at) * 4.0, 0.1, 1.0) * FLOWER_STEPS)


## Begins the chunk nearest to the player of those asked for; false when there is none.
func _begin() -> bool:
	if _queue.is_empty() or TreeVolumes.bush_looks.is_empty():
		return false
	var at := _chunk(Vector3i((game.player.position / WorldData.CELL).floor())) if game.player != null else Vector2i.ZERO
	var best: Vector2i = _queue.keys()[0]
	for key: Vector2i in _queue:
		if (key - at).length_squared() < (best - at).length_squared():
			best = key
	_queue.erase(best)
	_key = best
	_left = _hedges.get(best, {}).values()
	_flowers = {}
	_job = TreeVolumes.PairJob.new()
	return true


## Lays cells of the job until `till`; true once it is shown.
func _step(till: int) -> bool:
	while not _left.is_empty():
		var e: Dictionary = _left.pop_back()
		var s := HedgeModel.spec(game.placed, e, _day)
		var petal: Variant = Items.get_item(e.item).get("hedge", {}).get("flower")
		HedgeModel.lay(_job, s, e.cell, _bloom > 0 and petal is Color)
		if _bloom > 0 and petal is Color and s.stage == 2:
			_flowers[e.cell] = [s, petal]
		if Time.get_ticks_usec() >= till:
			return false
	_show()
	return true


func _show() -> void:
	var meshes := TreeVolumes.finish_pair(_job)
	_job = null
	if _hedges.get(_key, {}).is_empty():
		_hedges.erase(_key)
		for n: Node in _nodes.get(_key, []):
			n.queue_free()
		_nodes.erase(_key)
		return
	if not _nodes.has(_key):
		_nodes[_key] = _make_nodes()
	var nodes: Array = _nodes[_key]
	for i in 2:
		_give(nodes[i], meshes[i])
	_give(nodes[2], _flower_mesh(nodes[2]))


func _give(n: MeshInstance3D, mesh: ArrayMesh) -> void:
	n.mesh = mesh
	n.visible = mesh != null
	if mesh != null:
		var box := n.transform * mesh.get_aabb()
		if n != _nodes[_key][2]:
			box = box.grow(TreeVolumes.CARD_ROOM)
			if n.layers == PixelView.LAYER_SUN_CASTER:
				box = box.merge(AABB(box.position - Vector3(0.0, box.size.y, 0.0), box.size))
		n.set_meta("whole", box)
		_fit(n)


func _make_nodes() -> Array:
	var leaves := MeshInstance3D.new()
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := MeshInstance3D.new()
	shade.material_override = game.volume_caster_mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.layers = PixelView.LAYER_SUN_CASTER
	var flowers := MeshInstance3D.new()
	flowers.material_override = game.world_mat
	flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flowers.layers = PixelView.LAYER_THINGS
	var out := [leaves, shade, flowers]
	for n: MeshInstance3D in out:
		game.world_root.add_child(n)
	return out


## The flowers of the chunk in one model, null for none.
func _flower_mesh(node: MeshInstance3D) -> ArrayMesh:
	if _flowers.is_empty():
		return null
	var from: Vector3i = _flowers.keys()[0]
	for c: Vector3i in _flowers:
		from = from.min(c)
	var m := VoxelModel.new()
	for c: Vector3i in _flowers:
		HedgeModel.flower(m, _flowers[c][0], c, from, _bloom / float(FLOWER_STEPS) * 0.45, _flowers[c][1])
	node.set_meta("from", Vector3(from) * WorldData.CELL)
	_draw_near(node)
	return m.build_mesh()


## The flowers are drawn a little nearer to the eye than the leaves they are on, which lie before their own places too.
func _draw_near(node: MeshInstance3D) -> void:
	var eye := Vector3(-PixelView.up.x * PixelView.slope, 1.0, -PixelView.up.y * PixelView.slope)
	node.transform = Transform3D(Basis.from_scale(Vector3.ONE / 16.0), node.get_meta("from") + eye * NEARER)


func _fit(n: MeshInstance3D) -> void:
	n.custom_aabb = n.transform.affine_inverse() * PixelView.sheared_box(n.get_meta("whole"), SWAY)


## The boxes the hedges are culled by follow the view (Props.refit_boxes).
func refit() -> void:
	for nodes: Array in _nodes.values():
		for n: MeshInstance3D in nodes:
			if n.mesh != null:
				if n.has_meta("from"):
					_draw_near(n)
				_fit(n)
