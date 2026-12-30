extends RefCounted
## The music boxes that play (Placed `tunes`, the server's MusicBoxes) as they are seen and heard: the bird that turns in one
## open on its table (its item's `_turns` model; the open box itself is part of the table's, Props._top_look), and its melody,
## which Instruments plays from its place while the player is near enough to hear it, from the step it is at by the server's
## clock. The bird hangs on the table's node, so it goes with it as the build mode carries it.
## Owned by Props, which tells it of the things as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Boxes := preload("res://src/shared/game/placed/music_boxes.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

## What the model of a box playing ends with, and that of what turns in it.
const OPEN := "_open"
const TURNS := "_turns"
## Seconds the bird stands in each of its four turns.
const QUARTER := 0.35
## One heard is let go of this much farther than where it began to be heard, so that it does not stutter at the edge.
const PAST := 1.1
## The box the bird is culled by, in voxels: wide, for the view's shear (as Props.VANE_BOX).
const BOX := AABB(Vector3(-320.0, -320.0, -320.0), Vector3(640.0, 640.0, 640.0))

var game
## Props' meshes of models (PropMeshes).
var meshes
## The boxes playing, by [their table's key, the place on it]: {at: its second of the server, node: the bird, point (world units),
## tune, item, heard: whether Instruments has it now}.
var _boxes := {}
## The birds' models by item, marked as things of a room.
var _models := {}


func _init(g, m) -> void:
	game = g
	meshes = m


## Table `e`, drawn as `node`, was set down, or something on it changed.
func add(e: Dictionary, node: Node3D) -> void:
	for slot in e.get("tunes", []).size():
		var key := [e.key, slot]
		var tune: Dictionary = e.tunes[slot]
		var was: Dictionary = _boxes.get(key, {})
		if not was.is_empty():
			if is_instance_valid(was.node):
				was.node.queue_free()
			if was.at != tune.get("at"):
				_hush(key)
			_boxes.erase(key)
		if tune.has("at"):
			var item := Placed.top_thing(e, slot)
			_boxes[key] = {"at": tune.at, "node": _hang(e, node, slot, item), "point": Placed.top_point(e, slot), "item": item,
				"tune": Boxes.melody_in(e, slot), "heard": was.get("heard", false) and was.get("at") == tune.at}


## The thing at `cell` was taken away (its node goes with what hangs on it), or is drawn anew.
func remove(cell: Vector3i) -> void:
	for key: Array in _boxes.keys():
		if key[0] == cell:
			_hush(key)
			_boxes.erase(key)


## Each frame: the birds turn; a box come near enough is heard, one left behind is not.
func update() -> void:
	if _boxes.is_empty():
		return
	var turn := int(Time.get_ticks_msec() / 1000.0 / QUARTER) % 4
	for key: Array in _boxes:
		var b: Dictionary = _boxes[key]
		if is_instance_valid(b.node):
			b.node.rotation.y = -turn * PI / 2.0
		if game.player == null or game.get("instruments") == null:
			continue
		var far: float = b.point.distance_to(game.player.position)
		var near := Music.HEARD * WorldData.CELL
		if not b.heard and far <= near:
			b.heard = game.instruments.box_heard(key, b.item, b.tune, b.at, b.point)
		elif b.heard and far > near * PAST:
			_hush(key)


func _hush(key: Array) -> void:
	var b: Dictionary = _boxes.get(key, {})
	if b.get("heard", false):
		b.heard = false
		game.instruments.box_stopped(key)


## The bird of box `item` on place `slot` of table `e`, on its node.
func _hang(e: Dictionary, node: Node3D, slot: int, item: String) -> MeshInstance3D:
	var bird := MeshInstance3D.new()
	if not _models.has(item):
		var m = VoxelProps.of_item(Items.get_item(item), true, TURNS)
		_models[item] = m.marked(ChunkMesher.ROOM_VOXEL) if m != null else null
	if _models[item] != null:
		bird.mesh = meshes.of(_models[item])
	bird.material_override = game.world_mat
	bird.layers = PixelView.LAYER_THINGS
	bird.set_meta("own_box", true)
	bird.custom_aabb = BOX
	var n := Placed.size_of(e.item)
	var levels := Placed.top_levels(e.item)
	var s := slot % (n * n)
	var at := Vector3((s % n) * 8 + 4, levels[slot / (n * n)], (s / n) * 8 + 4)
	# (Turned with the table as Placed.turn_voxels turns its model, about the middle of its square.)
	for i in posmod(int(e.get("turn", 0)), 4):
		at = Vector3(n * 8 - at.z, at.y, at.x)
	bird.position = at
	node.add_child(bird)
	return bird
