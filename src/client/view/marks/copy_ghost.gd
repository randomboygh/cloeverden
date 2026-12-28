extends MeshInstance3D
## The copy of a building held in the build mode (the shape «copy», backlog 2з item 7; a ready blueprint) drawn as its
## ghost will stand: its blocks with their forms in the blueprint's see-through look (PlanBlocks.ghost_material),
## meshed a few columns a frame (BUDGET, as the blueprint's chunks) in a world of their own, its things' cells as the
## white bodies of a stroke (PlanGhost.bodies), all moved under the finger by its place alone. The blocks are meshed in
## two parts, so the finger going over uneven ground neither hides the ghost nor starts it anew: the body once for each
## copy and turn, from the moment that one is chosen (prepare); the foot, the levels of its «down» blocks with the piles
## that run from them to the ground (Plans.piles), again whenever the piles are others, the foot before it shown
## meanwhile. What is not meshed yet as the finger comes down shows as it is done, the things first. BuildMode shows and
## hides it (show_copy); the cells it cannot go on are the cursor's boxes. `game` is the Main node.

const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PlanBlocks := preload("res://src/client/view/marks/plan_blocks.gd")
const PlanGhost := preload("res://src/client/view/marks/plan_ghost.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
## How long a frame meshes for at most (µs), and while the finger holds a copy that does not show whole yet.
const BUDGET := 1500
const BUDGET_HELD := 4000
## The copy's lowest level stands this many levels up in its own world: the deepest pile stands on level 1 (a mesher
## reads the level under it).
const BASE := Plans.DOWN_MOST + 1
## Blocks put into that world between two looks at the clock.
const PUT := 32

var game
## Whether a copy is held under the finger (show_copy).
var held := false
## The copy in `_world` (the very dictionary, null for none) and how many of its blocks are put there.
var _copy = null
var _world: WorldData
var _put := 0
## The levels of `_world` under this one are the foot's (0: a copy without «down» blocks is all body).
var _foot_top := 0
## The piles in `_world`, and those it is to have.
var _piles: Array = []
var _piles_due: Array = []
## The body (`mesh`) and the foot still to be meshed, the job of the one being meshed; whether the foot has been.
var _body_due := false
var _foot_due := false
var _job: ChunkMesher.Job
var _footed := false
var _foot := MeshInstance3D.new()
## Its things' cells.
var _things := MeshInstance3D.new()
var _material: ShaderMaterial


func _init(g) -> void:
	game = g
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: MeshInstance3D in [_foot, _things]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	_things.position.y = BASE * CELL


## Shows copy `copy` (Plans.capture or ready_copy, turned) with its lowest corner at cell `at` and its piles `piles`
## (Plans.piles there); hides it when `at` is null.
func show_copy(copy: Dictionary, at: Variant, piles: Array = []) -> void:
	held = at != null and copy.has("blocks")
	visible = held
	if not held:
		return
	prepare(copy)
	if _foot_top > 0 and piles != _piles_due:
		_piles_due = piles
		_foot_due = true
	position = Vector3(at - Vector3i(0, BASE, 0)) * CELL
	# The shaders draw it its height times PixelView.slope north: the margin covers that, as the cursor's does.
	extra_cull_margin = 16.0 + (at.y + copy.size.y) * CELL * maxf(PixelView.slope, 1.0)
	_foot.extra_cull_margin = extra_cull_margin
	_things.extra_cull_margin = extra_cull_margin


## Whether the copy held shows whole.
func shown() -> bool:
	return held and not _body_due and (_footed or _foot_top == 0)


## Begins meshing copy `copy`, standing on flat ground, unless it is the one meshed: the build mode asks as soon as
## one is chosen or turned, so that it shows at once when the finger comes down.
func prepare(copy: Dictionary) -> void:
	if is_same(copy, _copy) or not copy.has("blocks"):
		return
	_copy = copy
	var size: Vector3i = copy.size
	_world = WorldData.new(size.y + BASE + 2)
	# The mesher keeps the sea's level of the last world it drew, and the chunks' workers read it.
	_world.sea_level = game.world.sea_level
	for kx in range(0, size.x / WorldData.CHUNK + 1):
		for kz in range(0, size.z / WorldData.CHUNK + 1):
			_world.add_chunk(Vector2i(kx, kz))
	_put = 0
	_piles = []
	_piles_due = []
	_foot_top = 0
	for e: Array in copy.get("down", []):
		_foot_top = maxi(_foot_top, e[0].y + BASE + 1)
	# Both are see-through, and the body may hide the foot, never the other way (the view goes down): drawn after the
	# body, the foot does not show through it, tinted twice.
	_foot.sorting_offset = _world.size_y * CELL
	mesh = null
	_foot.mesh = null
	_things.mesh = _thing_bodies()
	_job = null
	_body_due = true
	_foot_due = _foot_top > 0
	_footed = false


func _process(_delta: float) -> void:
	if not (_body_due or _foot_due) or not _materials():
		return
	var budget := BUDGET_HELD if held and not shown() else BUDGET
	var t0 := Time.get_ticks_usec()
	while (_body_due or _foot_due) and Time.get_ticks_usec() - t0 < budget:
		_work()


func _materials() -> bool:
	if _material == null and game.world_mat != null:
		_material = PlanBlocks.ghost_material(game.world_mat)
		material_override = _material
		_foot.material_override = _material
	return _material != null


## A step of the meshing: the copy's blocks put into its world, then the body's columns, then the foot's. A foot begun
## is done before the next, so it goes on changing under a finger that does not stop.
func _work() -> void:
	if _put < _copy.blocks.size():
		for i in range(_put, mini(_put + PUT, _copy.blocks.size())):
			_set_block(_copy.blocks[i])
		_put += PUT
		return
	if _job == null:
		if not _body_due:
			_set_piles()
		var foot := (1 << _foot_top) - 1
		_job = ChunkMesher.start_rect(_world, 0, 0, _copy.size.x, _copy.size.z)
		# The world's walls cut for a door held (ChunkStreamer.set_holes) are not this world's.
		_job.holes = {}
		_job.levels = ~foot if _body_due else foot
		return
	if not ChunkMesher.step(_job, 1):
		return
	var made: ArrayMesh = ChunkMesher.finish(_job)[0]
	_job = null
	if _body_due:
		mesh = made
		_body_due = false
	else:
		_foot.mesh = made
		_footed = true
		_foot_due = _piles != _piles_due


## The bodies of the cells the copy's things take, null for none: over the cells it cannot go on (the cursor's).
func _thing_bodies() -> ArrayMesh:
	var cells: Array[Vector3i] = []
	for t: Array in _copy.get("things", []):
		if Placed.is_light_item(t[0]):
			cells.append(t[1])
		else:
			cells.append_array(game.placed.volume_of(t[0], t[1], t[2]))
	var material := PlanGhost.stroke_material()
	material.render_priority += 1
	return PlanGhost.bodies([[cells, PlanGhost.FIT]], material)


## Puts block `e` of the copy (or of its piles) into its world.
func _set_block(e: Array) -> void:
	var m := Mat.index(Items.get_item(e[1]).get("place", ""))
	if m <= Mat.AIR:
		return
	var o: Vector3i = e[0]
	_world.set_cell(o.x, o.y + BASE, o.z, m)
	if int(e[2]) != 0:
		_world.set_form(o.x, o.y + BASE, o.z, e[2])


## Stands the copy on the piles it is to have (`_piles_due`): those no longer there taken out, the new ones put in.
func _set_piles() -> void:
	var gone := {}
	for e: Array in _piles:
		gone[e[0]] = true
	for e: Array in _piles_due:
		if not gone.erase(e[0]):
			_set_block(e)
	for o: Vector3i in gone:
		_world.set_cell(o.x, o.y + BASE, o.z, Mat.AIR)
	_piles = _piles_due


## The copy being meshed meshed now (tools/shot.gd before a picture).
func finish() -> void:
	while (_body_due or _foot_due) and _materials():
		_work()
