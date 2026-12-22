extends "res://tests/unit/test_case.gd"
## Things of wood and iron grow old as they stand: the game day each was set down on is kept through saves, a move and
## whatever sets it down anew (Placed.put), told to the client from afar too, and goes to the world shader as the scale of its
## node (Props._worn_scale); and the shader knows its boards by a byte of every face (VoxelBoards), of its own wood alone.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Props := preload("res://src/client/game/props.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const Relocation := preload("res://src/shared/game/relocation.gd")
const VoxelBoards := preload("res://src/client/view/voxel_boards.gd")
const VoxelContour := preload("res://src/client/view/voxel_contour.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")

const CHEST := "tools:chest"


class Game:
	var world
	var placed


func run() -> void:
	_test_day()
	_test_told()
	_test_scale()
	_test_stuffs()
	_test_faces()


## A thing keeps the day it was set down on; one of a save from before is of no day.
func _test_day() -> void:
	var w := _flat()
	var placed := _placed(w)
	_check(not placed.put(CHEST, Vector3i(4, 1, 4)).has("set_day"), "where no day is counted a thing has none")
	w.build_day = 12
	var chest := placed.put(CHEST, Vector3i(8, 1, 8), {"by": 1})
	var table := placed.put("tools:table", Vector3i(12, 1, 12))
	_check(chest.set_day == 12 and table.set_day == 12, "a thing set down keeps the day")
	w.build_day = 40
	placed._renew(table, 1, "")
	placed._renew_with(chest, "turn", 2)
	_check(placed.at(Vector3i(12, 1, 12)).set_day == 12 and placed.at(Vector3i(8, 1, 8)).set_day == 12 and placed.at(Vector3i(8, 1, 8)).turn == 2,
		"set down anew where it stands it grows no younger")
	var saved: Array = JSON.parse_string(JSON.stringify(placed.to_list()))
	for d: Dictionary in saved:
		if d.cell == [12.0, 1.0, 12.0]:
			d.erase("set_day")
	var again := _placed(_flat())
	again.world.build_day = 50
	again.from_list(saved)
	_check(again.at(Vector3i(8, 1, 8)).set_day == 12, "a save brings the day back")
	_check(not again.at(Vector3i(12, 1, 12)).has("set_day") and not Placed.record(again.at(Vector3i(12, 1, 12))).has("set_day"),
		"a thing of a save from before the days were kept is of no day")
	var bundle := Relocation.gather(w, placed, Vector3i(8, 1, 8), 3, 1)
	_check(bundle.things.size() == 1 and not bundle.things[0].has("set_day"), "a day of one world is not taken to another")


## The client's copy knows the day from afar already, so nothing is drawn anew for it when the chunk comes.
func _test_told() -> void:
	var w := _flat()
	w.build_day = 7
	var chest := _placed(w).put(CHEST, Vector3i(8, 1, 8), {"by": 1})
	var copy := RemotePlaced.new()
	copy.world = _flat()
	copy.world.build_day = 30
	var again := []
	copy.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	copy.take_props([Placed.far_record(chest, true)], true)
	copy.take_props([Placed.record(chest)], false)
	_check(copy.at(Vector3i(8, 1, 8)).set_day == 7 and again.is_empty(), "the client knows the day a thing was set down on")
	copy.take_props([{"item": CHEST, "cell": [8, 1, 8]}], false)
	_check(not copy.at(Vector3i(8, 1, 8)).has("set_day") and again == [CHEST], "and that it is not known")


## The scale of a thing's node: a hair over a sixteenth, more with every step of its age.
func _test_scale() -> void:
	var game := Game.new()
	game.world = _flat()
	game.world.build_day = 100
	var props = Props.new(game)
	var steps := func(e: Dictionary) -> Vector3i:
		return Vector3i(((props._worn_scale(e) * 16.0 - Vector3.ONE) / Props.WEAR_SCALE).round())
	var cell := Vector3i(3, 13, 3)
	_check(steps.call({"cell": cell, "set_day": 100}) == Vector3i(0, 1, 5), "a new thing: the first step, and its level's last bits")
	_check(steps.call({"cell": cell, "set_day": 100 - int(WorldData.WEAR_DAYS)}).y == 1 + WorldData.WEAR_STEPS, "worn all it can be")
	_check(steps.call({"cell": cell, "set_day": 0}).y == 1 + WorldData.WEAR_STEPS, "no older than that")
	_check(steps.call({"cell": cell}).y == 1 + WorldData.OLD_WEAR, "of no day: a little worn")
	# As the shader reads it off the node's matrix, in floats of 32 bits.
	var node := Node3D.new()
	var told := true
	for step in WorldData.WEAR_STEPS + 1:
		for level in 8:
			node.scale = props._worn_scale({"cell": Vector3i(0, level, 0), "set_day": 100 - ceili(step * WorldData.WEAR_DAYS / WorldData.WEAR_STEPS)})
			var up := (node.transform.basis.y.length() * 16.0 - 1.0) / Props.WEAR_SCALE
			var along := (node.transform.basis.z.length() * 16.0 - 1.0) / Props.WEAR_SCALE
			told = told and absf(up - (1 + step)) < 0.1 and absf(along - level) < 0.1
	_check(told, "every step and level is told apart")
	node.free()


## What of a thing's model is wood and iron: its own browns and greys, by what its item says it is made of.
func _test_stuffs() -> void:
	var stuff := VoxelBoards.colours(VoxelProps.prop("chest"), Items.get_item(CHEST).weathers)
	_check(VoxelBoards.WOOD in stuff.values() and VoxelBoards.IRON in stuff.values(), "a chest is of boards and iron")
	for id: String in ["tools:hide_tent", "tools:kiln", "tools:stone_table", "tools:bell"]:
		_check(Items.get_item(id).weathers == [], "%s: its browns and greys are neither wood nor iron" % id)
	var props = Props.new(Game.new())
	_check(props._model("hide_tent").boards.is_empty() and not props._model("chest").boards.is_empty()
		and VoxelProps.prop("chest").boards.is_empty(), "the model a thing is drawn with has them, the one it is taken from none")
	# Bread on the table is as brown as its boards.
	var laid = props._model("table", 0, false, -1, 0, "", ["cooking:bread" if Items.has("cooking:bread") else "tools:table_jug"])
	var own := {}
	for p: Vector3i in VoxelProps.prop("table").voxels:
		own[VoxelProps.prop("table").voxels[p]] = true
	var strange := 0
	for p: Vector3i in laid.voxels:
		var c: Color = laid.voxels[p]
		strange += 1 if not own.has(c) and laid.boards.has(Color(c.r, c.g, c.b)) else 0
	_check(laid.voxels.size() > VoxelProps.prop("table").voxels.size() and strange == 0, "what lies on a table is not of its wood")


## The faces of wood and iron carry their board in the alpha, merged or not (the heat's mesh), the others a half, and a board
## is told by one byte along its whole length.
func _test_faces() -> void:
	var props = Props.new(Game.new())
	for kind: String in ["chest", "table", "fence", "cupboard"]:
		var model = props._model(kind)
		var merged := _bytes(model.build_merged_mesh(false, VoxelContour.NONE))
		var whole := _bytes(model.build_mesh(null, VoxelContour.EACH))
		var codes := {}
		var ok := true
		for at in whole:
			codes[whole[at]] = true
			ok = ok and merged.get(at) == whole[at]
		_check(ok and merged.size() == whole.size(), "%s: a face has the same board merged and not" % kind)
		var ranges := codes.keys().all(func(b: int) -> bool: return b == VoxelBoards.IRON or b == 127 or b == 128 or b > 64)
		_check(codes.size() > 4 and ranges, "%s: its boards are told apart: %d" % [kind, codes.size()])
		var ghost := _bytes(model.build_mesh(null, VoxelContour.NONE))
		_check(ghost.values().all(func(b: int) -> bool: return b == 127 or b == 128), "%s: a ghost of it is drawn plain" % kind)
	# A plank eight long and three across, by itself: one board, along its grain.
	var stuff := {Color(0.5, 0.3, 0.15): VoxelBoards.WOOD}
	var cells := {}
	for u in 8:
		for v in 3:
			cells[Vector2i(u, v + 5)] = Color(0.5, 0.3, 0.15, 64.0)
	var plank := VoxelBoards.of(cells, stuff)
	_check(plank.size() == 24 and plank.values().all(func(b: int) -> bool: return b == VoxelBoards.ALONG_U * 64 + 1 + 5),
		"a plank is one board, along its grain from its first row")


## The byte in the alpha of each voxel's face of `mesh` (a merged quad's faces one by one, its contour left out): [its
## corner, its way] -> byte.
static func _bytes(mesh: ArrayMesh) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var words: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var out := {}
	for q in pts.size() / 4:
		if int(words[q * 4].x) >> 14 & ChunkMesher.CONTOUR != 0:
			continue
		var box := AABB(pts[q * 4], Vector3.ZERO)
		for k in range(1, 4):
			box = box.expand(pts[q * 4 + k])
		var n := Vector3i(ways[q * 4].round())
		var size := Vector3i(box.size.round())
		for x in maxi(size.x, 1):
			for y in maxi(size.y, 1):
				for z in maxi(size.z, 1):
					out[[Vector3i(box.position.round()) + Vector3i(x, y, z), n]] = roundi(colours[q * 4].a * 255.0 - 0.01)
	return out
