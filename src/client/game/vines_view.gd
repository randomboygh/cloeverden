extends RefCounted
## The grape vines on the trellises (Vines) and the little fruit trees in the tubs (TubTrees) as they are drawn: which model each
## has now, worked out from its record and the clock. They grow, ripen and turn by the days with nothing told, so all are looked at every LOOK seconds and those that
## changed are drawn anew. Owned by Props, which tells it of the things as they come and go.

const Vines := preload("res://src/shared/game/placed/vines.gd")
const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const LOOK := 1.0
## The middle of a tub, in voxels from its corner: a tree's model stands about its own middle, its crown reaches past the tub.
const TUB_MIDDLE := 8

var game
var props
## The trellises with a vine and the tubs with a tree, by key: [their record, the end of the model's name each is drawn with].
var _grown := {}
var _wait := 0.0


func _init(g, p) -> void:
	game = g
	props = p


func add(e: Dictionary) -> void:
	if Vines.is_trellis(e) and Vines.grape_on(e) != "" or TubTrees.is_tub(e) and TubTrees.fruit_on(e) != "":
		_grown[e.key] = [e, look_of(e)]


func remove(key: Vector3i) -> void:
	_grown.erase(key)


## The end of the name of the model trellis or tub `e` is drawn as now ("" bare, and with no clock).
func look_of(e: Dictionary) -> String:
	if game.clock != null and TubTrees.is_tub(e):
		return TubTrees.look(e, TubTrees.stage_by(e, game.clock))
	return "" if game.clock == null or not Vines.is_trellis(e) else Vines.look(e, Vines.stage_by(e, game.clock))


func update(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _grown.is_empty():
		return
	_wait = LOOK
	for g: Array in _grown.values():
		var now := look_of(g[0])
		if now != g[1]:
			g[1] = now
			props.look_changed(g[0])


## The model of tub `rec` with the tree whose model ends with `end` (TubTrees.look) in it.
static func in_tub(rec: Dictionary, end: String) -> VoxelModel:
	var tub := VoxelProps.of_item(rec, false)
	var tree := VoxelProps.of_item(rec, true, "", TubTrees.MODEL + end)
	if tub == null or tree == null:
		return tub
	var out := VoxelModel.new()
	out.foot = 2 * TUB_MIDDLE
	for p: Vector3i in tub.voxels:
		out.set_voxel(p, tub.voxels[p])
	for p: Vector3i in tree.voxels:
		out.set_voxel(p + Vector3i(TUB_MIDDLE, 0, TUB_MIDDLE), tree.voxels[p])
	return out
