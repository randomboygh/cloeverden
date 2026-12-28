extends "res://tests/unit/test_case.gd"
## The build view: the plan ghost's bodies and what a blueprint still needs.

const PlanGhost := preload("res://src/client/view/marks/plan_ghost.gd")
const CursorScript := preload("res://src/client/input/cursor.gd")
const BuildModeScript := preload("res://src/client/input/building/build_mode.gd")
const PlansScript := preload("res://src/shared/game/plans/plans.gd")
const CopyGhost := preload("res://src/client/view/marks/copy_ghost.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")


func run() -> void:
	_test_plan_bodies()
	_test_farm_sheets()
	_test_blueprint_need()
	_test_palette_tabs()
	_test_things_tab()
	_test_shapes_of_roads()
	_test_copy_ghost()


## The palette's tabs (BuildMode.tab_of, passes; queue 2з item 2): blocks, furniture with the
## stations, decor, lights and parts of a building each under their own tab, every item
## built with under exactly one; a light (a torch, set down where tapped) under «light».
func _test_palette_tabs() -> void:
	var cases := {"materials:planks": "blocks", "tools:table": "furniture", "tools:chest": "furniture",
		"tools:workbench": "furniture", "tools:rug": "decor", "tools:tallow_candle": "light", "tools:torch": "light",
		"tools:door": "building", "tools:fence": "building"}
	for id: String in cases:
		_check(BuildModeScript.tab_of(id) == cases[id], "%s is under the tab %s: %s" % [id, cases[id], BuildModeScript.tab_of(id)])
	for id: String in Items.IDS:
		if not BuildModeScript.on_palette(id):
			continue
		var under := BuildModeScript.FILTERS.filter(func(f: String) -> bool: return BuildModeScript.passes(id, f))
		_check(under.size() == 1, "%s is under exactly one tab: %s" % [id, under])
	_check(BuildModeScript.FILTERS.all(func(f: String) -> bool: return not BuildModeScript.passes("plants:bouquet", f)),
		"a thing not built with is under no tab")


## Under a things' tab the panel and the strokes keep to what works on things (the user's ask,
## 2026-12-20): drawing ↔ erasing with no replacing, a fence drawn as a line or around, the
## eraser a plane box THINGS_ERASE_HEIGHT levels high whatever shape is chosen.
func _test_things_tab() -> void:
	var b = BuildModeScript.new(null)
	b.filter = "blocks"
	b.kind = "cube"
	b.height = 5
	_check(b.stroke_kind() == "cube" and b.stroke_height() == 5, "under «blocks» the shape chosen is drawn")
	b.next_mode()
	b.next_mode()
	_check(b.replacing, "under «blocks» the mode button reaches replacing")
	b.next_mode()
	b.filter = "furniture"
	_check(b.things_tab(), "furniture is a things' tab")
	_check(b.stroke_kind() == "line", "a fence is drawn as a line when the shape is a room: %s" % b.stroke_kind())
	b.next_mode()
	_check(b.erasing and b.stroke_kind() == "plane" and b.stroke_height() == BuildModeScript.THINGS_ERASE_HEIGHT,
		"under a things' tab the eraser is a plane box: %s %d" % [b.stroke_kind(), b.stroke_height()])
	b.next_mode()
	_check(not b.erasing and not b.replacing, "under a things' tab the mode button goes back to drawing, not replacing")
	b.kind = "flatten"
	_check(b.stroke_kind() == "line", "flattening is not drawn under a things' tab")


## What a stroke asks of the game (BuildMode.stroke_cells): where the player stands and what they hold.
class _Holding extends RefCounted:
	var player := {"position": Vector3.ZERO}
	var controls := _Hand.new()


class _Hand extends RefCounted:
	var id := ""

	func held() -> String:
		return id


## A road is drawn as a line, a plane or a square, a fence as a line or a square: any other shape chosen covers no cells
## (a road drawn as a room: hands_test, 2026-12-26).
func _test_shapes_of_roads() -> void:
	var g := _Holding.new()
	var b = BuildModeScript.new(g)
	for case: Array in [["materials:boardwalk", ["line", "plane", "square"]], ["tools:fence", ["line", "square"]]]:
		g.controls.id = case[0]
		var drawn := BuildModeScript.SHAPES.filter(func(kind: String) -> bool:
			return not b.stroke_cells({"plan": kind, "first": Vector3i(2, 1, 2), "last": Vector3i(4, 1, 4)}).is_empty())
		_check(drawn == case[1], "%s is drawn as %s: %s" % [case[0], case[1], drawn])


## The build mode's strokes (PlanGhost.bodies): a wall of five cells is one body, no
## faces between its cells and a rim only along its outer edges.
## What the blueprint near needs (BuildMode.count_need, the palette's need): a block for each
## ghost cell within PLAN_REACH, none for digging out or a farm mark, one for each ghost thing.
func _test_blueprint_need() -> void:
	var plans = PlansScript.new()
	for x in 3:
		plans.cells[Vector3i(x, 1, 0)] = "materials:planks"
	plans.cells[Vector3i(0, 1, 1)] = "materials:cut_stone"
	plans.cells[Vector3i(1, 0, 1)] = PlansScript.CUT
	plans.cells[Vector3i(2, 0, 1)] = PlansScript.TILL
	plans.cells[Vector3i(PlansScript.PLAN_REACH + 5, 1, 0)] = "materials:planks"
	plans.things.append({"item": "tools:table", "cell": Vector3i(1, 1, 2), "turn": 0})
	var need: Dictionary = BuildModeScript.count_need(plans, Vector3(0.5, 1.0, 0.5))
	_check(need == {"materials:planks": 3, "materials:cut_stone": 1, "tools:table": 1},
		"the blueprint near needs a block a ghost cell and a thing a ghost thing: %s" % need)


func _test_plan_bodies() -> void:
	var wall: Array = []
	for x in 5:
		wall.append(Vector3i(x, 1, 0))
	var mesh := PlanGhost.bodies([[wall, Color.WHITE]], StandardMaterial3D.new())
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# Two long sides, the top and the bottom five faces each, and the two ends: 22 quads.
	_check(verts.size() == 22 * 6, "a wall of five cells is one body with no faces inside: %d" % verts.size())
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var middle_top := -1
	for i in verts.size() / 6:
		var mid := Vector3.ZERO
		for k in 6:
			mid += verts[i * 6 + k] / 6.0
		if is_equal_approx(mid.y, 2.0 * WorldData.CELL) and is_equal_approx(mid.x, 2.5 * WorldData.CELL):
			middle_top = int(marks[i * 6].x)
	# The top of the middle cell: rims only toward north and south, the long edges.
	_check(middle_top >= 0 and _bits(middle_top) == 2, "the middle cell's top has a rim on its two long edges only: %d" % middle_top)
	_check(PlanGhost.bodies([[[], Color.WHITE]], StandardMaterial3D.new()) == null, "no cells, no body")
	# A stroke let go ends with the frame cleared (BuildMode.end_stroke): its body goes too.
	var cursor := CursorScript.new()
	cursor.show_boxes(wall, [])
	_check(cursor._bodies.visible, "a stroke's cells show as a body")
	cursor.show_cells([], true)
	_check(not cursor._bodies.visible, "the stroke's body goes once the frame is cleared (user 2026-11-23)")
	cursor._bodies.free()
	cursor.free()


## The farming mode's strokes (PlanGhost.sheets, user 2026-12-19): flat on the tops of the
## ground cells with no height, a rim only along the row's outer edges.
func _test_farm_sheets() -> void:
	var row: Array = []
	for x in 3:
		row.append(Vector3i(x, 1, 0))
	var mesh := PlanGhost.sheets([[row, Color.WHITE]], StandardMaterial3D.new(), null)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var flat := true
	for v in verts:
		flat = flat and is_equal_approx(v.y, (2.0 + PlanGhost.ROAD_LIFT) * WorldData.CELL)
	_check(flat and verts.size() == 3 * 6, "a farming stroke is a flat sheet on the ground's top, a quad a cell, no sides: %d" % verts.size())
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var middle := -1
	for i in range(0, verts.size(), 3):
		var x := (verts[i].x + verts[i + 1].x + verts[i + 2].x) / 3.0
		if x > WorldData.CELL and x < 2.0 * WorldData.CELL:
			middle = int(marks[i].x)
	_check(middle >= 0 and _bits(middle) == 2, "the middle cell's sheet has a rim on its two long edges only: %d" % middle)
	_check(PlanGhost.sheets([[[], Color.WHITE]], StandardMaterial3D.new(), null) == null, "no cells, no sheet")
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			for y in 2 + int(x >= 8):
				w.set_cell(x, y, z, Mat.DIRT)
				w.set_natural(x, y, z, true)
	w.refresh_shapes()
	var slope := Vector3i.ZERO
	for x in range(6, 10):
		var c := Vector3i(x, w.surface_y(x, 8) - 1, 8)
		if w.shape_now(c.x, c.y, c.z) & 15 != 0:
			slope = c
	var bent: PackedVector3Array = PlanGhost.sheets([[[slope], Color.WHITE]], StandardMaterial3D.new(), w).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(slope != Vector3i.ZERO and bent.size() == PlanGhost.ROAD_STEPS * PlanGhost.ROAD_STEPS * 6,
		"on a slope it is laid in small quads that follow it: %d" % bent.size())
	var cursor := CursorScript.new()
	cursor.show_sheets(row, [])
	_check(cursor._bodies.visible, "a farming stroke's cells show as a sheet")
	cursor.show_cells([], true)
	_check(not cursor._bodies.visible, "the sheet goes once the frame is cleared")
	cursor._bodies.free()
	cursor.free()


static func _bits(v: int) -> int:
	var n := 0
	while v > 0:
		n += v & 1
		v >>= 1
	return n


## What CopyGhost asks of the Main node.
class Stage extends RefCounted:
	var world: WorldData
	var placed
	var world_mat := ShaderMaterial.new()


## A copy held under the finger (CopyGhost), a ready blueprint on a foundation: its doors and windows show at once, its
## blocks once meshed; the finger going on over uneven ground, where its piles are others, takes nothing of it off the
## screen, and one that stays has nothing meshed again (2026-12-22: it was begun anew each frame and never showed).
func _test_copy_ghost() -> void:
	var game := Stage.new()
	game.world = _flat(16)
	game.placed = _placed(game.world)
	var ghost := CopyGhost.new(game)
	var copy := PlansScript.ready_copy(Blueprints.get_record("core:house"), 1, {}, false, game.placed)
	ghost.prepare(copy)
	_check(not ghost.visible and not ghost.shown(), "a copy only chosen does not show")
	ghost.show_copy(copy, Vector3i(10, 5, 10))
	_check(ghost.visible and not ghost.shown() and ghost._things.mesh != null, "held, its doors and windows show at once")
	ghost.finish()
	var body: Mesh = ghost.mesh
	var foot: Mesh = ghost._foot.mesh
	_check(ghost.shown() and body != null and foot != null, "then its blocks")
	# A cell on, a ditch three deep under its west side.
	var piles: Array = []
	for e: Array in copy.down:
		if e[0].x < 2:
			for d in range(1, 4):
				piles.append([e[0] - Vector3i(0, d, 0), e[1], 0])
	ghost.show_copy(copy, Vector3i(11, 5, 10), piles)
	_check(ghost.visible and ghost.shown() and ghost.mesh == body and ghost._foot.mesh == foot and ghost.position.x == 11 * WorldData.CELL,
		"a cell on, it all shows on while its foot is meshed for the piles there")
	var frames := 0
	while ghost._foot_due and frames < 2000:
		ghost._process(0.016)
		frames += 1
	_check(ghost.mesh == body and ghost._foot.mesh != foot and ghost.shown(), "then the foot stands on its piles, the body as it was")
	_check(is_equal_approx(ghost._foot.mesh.get_aabb().position.y, foot.get_aabb().position.y - 3 * WorldData.CELL),
		"three levels deeper: %s, %s" % [ghost._foot.mesh.get_aabb(), foot.get_aabb()])
	foot = ghost._foot.mesh
	ghost.show_copy(copy, Vector3i(11, 5, 10), piles.duplicate())
	_check(not ghost._foot_due and not ghost._body_due, "held where it was, nothing is meshed again")
	ghost.show_copy(copy, Vector3i(12, 5, 10))
	ghost.finish()
	_check(is_equal_approx(ghost._foot.mesh.get_aabb().position.y, foot.get_aabb().position.y + 3 * WorldData.CELL),
		"back on flat ground the piles are gone")
	ghost.show_copy({}, null)
	_check(not ghost.visible and not ghost.held, "let go, it goes")
	ghost.free()
