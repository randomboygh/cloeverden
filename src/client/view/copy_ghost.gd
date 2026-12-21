extends MeshInstance3D
## The copy of a building held in the build mode (the shape «copy», backlog 2з item 7) drawn as its ghost will stand:
## its blocks with their forms in the blueprint's see-through look (PlanBlocks.ghost_material), meshed once for each
## copy and turn in a world of their own (a few columns a frame, BUDGET, as the blueprint's chunks) and moved under
## the finger by its place alone. BuildMode shows and hides it (show_copy); the cells it cannot go on and its things
## are the cursor's boxes. `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PlanBlocks := preload("res://src/client/view/plan_blocks.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
## How long a frame meshes for at most (µs).
const BUDGET := 1500
## The copy's lowest level stands this many levels up in its own world (a mesher reads the level under it).
const BASE := 1

var game
## The copy meshed (the very dictionary), the one meshing, its job and its own world.
var _meshed = null
var _meshing = null
var _job: ChunkMesher.Job
var _world: WorldData
var _material: ShaderMaterial


func _init(g) -> void:
	game = g
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16.0


## Shows copy `copy` (Plans.capture, turned) with its lowest corner at cell `at`; hides it when `at` is null.
func show_copy(copy: Dictionary, at: Variant) -> void:
	if at == null or not copy.has("blocks"):
		visible = false
		return
	if not is_same(copy, _meshed) and not is_same(copy, _meshing):
		_begin(copy)
	position = Vector3(at - Vector3i(0, BASE, 0)) * CELL
	visible = is_same(copy, _meshed)


## Takes copy `copy` into a world of its own and begins meshing it.
func _begin(copy: Dictionary) -> void:
	var size: Vector3i = copy.size
	_world = WorldData.new(maxi(size.y + BASE + 2, 8))
	for kx in range(0, size.x / WorldData.CHUNK + 1):
		for kz in range(0, size.z / WorldData.CHUNK + 1):
			_world.add_chunk(Vector2i(kx, kz))
	for e: Array in copy.blocks:
		var m := Mat.index(Items.get_item(e[1]).get("place", ""))
		if m <= Mat.AIR:
			continue
		var o: Vector3i = e[0]
		_world.set_cell(o.x, o.y + BASE, o.z, m)
		if int(e[2]) != 0:
			_world.set_form(o.x, o.y + BASE, o.z, e[2])
	_meshing = copy
	_job = ChunkMesher.start_rect(_world, 0, 0, size.x, size.z)


func _process(_delta: float) -> void:
	if _job == null:
		return
	if _material == null:
		if game.world_mat == null:
			return
		_material = PlanBlocks.ghost_material(game.world_mat)
		material_override = _material
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < BUDGET:
		if ChunkMesher.step(_job, 1):
			mesh = ChunkMesher.finish(_job)[0]
			_job = null
			_meshed = _meshing
			_meshing = null
			return


## The copy being meshed meshed now (tools/shot.gd before a picture).
func finish() -> void:
	while _job != null:
		_process(0.0)
