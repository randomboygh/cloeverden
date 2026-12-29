extends "res://tests/unit/test_case.gd"
## The blueprint (Plans): its shapes, drawing and taking off the ghost, building it cell by
## cell from the bag with the action button, and its save.

const Plans := preload("res://src/shared/game/plans/plans.gd")
const PlanHistory := preload("res://src/shared/game/plans/plan_history.gd")
const PLANKS := "materials:planks"
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")


## One drawing and building with the things it sets down (Plans.put_thing: Placed.ghost_spot).
func run() -> void:
	_test_shapes()
	_test_build()
	_test_build_from_chests()
	_test_forms()
	_test_flights()
	_test_bands()
	_test_turn_form()
	_test_flatten()
	_test_earthwork()
	_test_legs()
	_test_into_slope()
	_test_replace()
	_test_take_down()
	_test_stroke_base()
	_test_ghost_things()
	_test_ghost_hung()
	_test_room_door()
	_test_erase_apart()
	_test_ghost_campfire()
	_test_undo()
	_test_roofs()
	_test_roofs_built()
	_test_copy()
	_test_copy_openings()
	_test_copy_sunk()
	_test_copy_of_demo()
	_test_copy_reads_back()
	_test_held_copy()
	_test_copy_ground()
	_test_ready_built()
	_test_ready_blueprints()


func _test_shapes() -> void:
	var wall := Plans.shape("line", Vector3i(2, 1, 3), Vector3i(6, 1, 4), 2)
	_check(wall.size() == 10 and wall.has(Vector3i(6, 2, 3)) and not wall.has(Vector3i(6, 1, 4)),
		"a wall goes along the way the stroke went farthest, two levels high: %s" % [wall])
	_check(Plans.shape("line", Vector3i(0, 1, 0), Vector3i(0, 1, 0), 9).size() == Plans.MAX_HEIGHT,
		"a wall is at most MAX_HEIGHT levels high")
	var thick := Plans.shape("line", Vector3i(2, 1, 3), Vector3i(6, 1, 3), 1, Vector2(4.5, 9.0) * WorldData.CELL, 2)
	_check(thick.size() == 10 and thick.has(Vector3i(4, 1, 2)) and not thick.has(Vector3i(4, 1, 4)),
		"a wall two cells thick grows away from the one drawing it")
	var floor := Plans.shape("plane", Vector3i(5, 1, 5), Vector3i(3, 1, 6), 1, Vector2.INF, 3)
	_check(floor.size() == 6 and floor.has(Vector3i(3, 1, 6)), "a plane one high is the rectangle, one level, whatever the thickness")
	var deep := Plans.shape("plane", Vector3i(5, 2, 5), Vector3i(3, 2, 6), 2)
	_check(deep.size() == 12 and deep.has(Vector3i(3, 3, 6)) and not deep.has(Vector3i(3, 1, 6)),
		"a higher plane goes up from the level it is laid on (2026-11-07: on the ground, as walls)")
	var square := Plans.shape("square", Vector3i(0, 1, 0), Vector3i(4, 1, 4), 3)
	_check(square.size() == 16 * 3 and square.has(Vector3i(2, 1, 4)) and not square.has(Vector3i(2, 1, 2)),
		"a square is walls round the rectangle, no gap: %d" % square.size())
	_check(Plans.shape("square", Vector3i(0, 1, 0), Vector3i(4, 1, 4), 1, Vector2.INF, 2).size() == 24,
		"walls two cells thick grow inward")
	var cube := Plans.shape("cube", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 4)
	_check(cube.size() == 16 + 16 + 12 * 2 and cube.has(Vector3i(1, 1, 1)) and cube.has(Vector3i(1, 4, 1))
		and cube.has(Vector3i(0, 3, 2)) and not cube.has(Vector3i(1, 2, 1)) and not cube.has(Vector3i(1, 5, 1)),
		"a cube four high is a floor, two levels of walls on it and a ceiling over them: %d" % cube.size())
	_check(Plans.shape("cube", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 1).size() == 16 + 16 + 12,
		"a cube is at least a floor, one level of walls and a ceiling")
	_check(Plans.erase_box("line", Vector3i(0, 1, 0), Vector3i(3, 1, 0), 2, Vector2(1.0, 9.0) * WorldData.CELL, 2).size() == 16,
		"the ghost is taken off the box round the shape")
	_check(Plans.shape("dome", Vector3i.ZERO, Vector3i.ONE, 1).is_empty(), "a shape of no known kind has no cells")


func _test_build() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	_check(plans.draw(actions, who, "line", Vector3i(12, 2, 8), Vector3i(12, 2, 12), 2) == 0 and plans.cells.is_empty(),
		"no ghost is drawn without a block in hand")
	who.item = PLANKS
	_check(plans.draw(actions, who, "line", Vector3i(12, 2, 8), Vector3i(12, 2, 12), 2) == 10 and plans.cells.get(Vector3i(12, 3, 8)) == PLANKS,
		"a wall's ghost is drawn with the block in hand")
	_check(plans.draw(actions, who, "plane", Vector3i(8, 1, 9), Vector3i(9, 1, 10), 1) == 4,
		"a floor's ghost goes on the ground")
	_check(actions.front_kind(who) == "build", "the action button builds with a block in hand by the ghost")
	var swing := actions.act_in_front(who, 40)
	_check(swing.is_empty() or not swing.has("placed"), "with no planks in the bag nothing is built")
	_check(who.said.any(func(s: String) -> bool: return s.contains("Not in the bag")), "and the player is told so")
	who.inventory.add(PLANKS, 20)
	var built: Array[Vector3i] = []
	for i in 14:
		var before: Dictionary = plans.cells.duplicate()
		# The level cut under the wall's top (inside a house: under its ceiling) does not
		# keep it from being built.
		swing = actions.act_in_front(who, 2)
		if not swing.has("placed"):
			break
		for c: Vector3i in before:
			if not plans.cells.has(c):
				built.append(c)
	_check(built.size() == 14 and plans.cells.is_empty() and who.inventory.count(PLANKS) == 6,
		"the ghost is built cell by cell, a plank each: %d" % built.size())
	_check(built[0].y == 1 and w.get_cell(8, 1, 9) == Mat.index("materials:planks") and who.inventory.count(Mat.RECORDS[Mat.DIRT].item) == 4,
		"the floor first, flush with the ground, the dirt it takes the place of into the bag")
	var lowest := true
	for i in range(1, built.size()):
		lowest = lowest and built[i].y >= built[i - 1].y
	_check(lowest and w.get_cell(12, 3, 12) == Mat.index("materials:planks"), "lower cells before higher, the wall stands")
	var in_turn := true
	for i in range(1, built.size()):
		if built[i].y == built[i - 1].y:
			in_turn = in_turn and Vector3(built[i]).distance_to(built[i - 1]) <= 1.01
	_check(in_turn, "on a level one cell after another, each beside the one before (2026-11-26): %s" % [built])
	# Erasing, a stroke takes the ghost off.
	plans.draw(actions, who, "line", Vector3i(20, 2, 8), Vector3i(24, 2, 8), 1)
	_check(plans.draw(actions, who, "line", Vector3i(22, 2, 8), Vector3i(24, 2, 8), 1, 1, true) == 3 and plans.cells.size() == 2,
		"an erasing stroke takes the ghost off")
	var copy := Plans.new()
	copy.from_list(plans.to_list())
	_check(copy.cells == plans.cells, "the ghost is saved and read back")
	_check(plans.draw(actions, who, "plane", Vector3i(0, 1, 0), Vector3i(40, 1, 40), 1) == 0, "a shape too big is not drawn")
	_check(plans.clear(actions, who) == 2 and plans.cells.is_empty(), "the ghost near is cleared at once")
	# Uneven ground: a floor is not drawn under a bump, a wall over a dip is told.
	w.set_cell(30, 2, 12, Mat.DIRT)
	var block := Mat.index("materials:planks")
	var sorted: Dictionary = plans.sort(actions, who, "plane", Vector3i(29, 1, 12),
		Plans.shape("plane", Vector3i(29, 1, 12), Vector3i(31, 1, 12), 1), block)
	_check(sorted.fit.size() == 2 and sorted.blocked == [Vector3i(30, 1, 12)], "a floor's cell under a bump is blocked: %s" % [sorted])
	sorted = plans.sort(actions, who, "line", Vector3i(29, 2, 12), Plans.shape("line", Vector3i(29, 2, 12), Vector3i(31, 2, 12), 2), block)
	_check(sorted.blocked == [Vector3i(30, 2, 12)] and sorted.hanging.is_empty(), "a wall's cell inside the bump is blocked")
	sorted = plans.sort(actions, who, "line", Vector3i(29, 3, 14), Plans.shape("line", Vector3i(29, 3, 14), Vector3i(31, 3, 14), 1), block)
	_check(sorted.hanging.size() == 3, "a wall over open air hangs")
	_check(plans.draw(actions, who, "plane", Vector3i(29, 1, 12), Vector3i(31, 1, 12), 1) == 2 and not plans.cells.has(Vector3i(30, 1, 12)),
		"and the blocked cells are not drawn")


## A line, a plane or a square drawn with slopes or stairs is a flight (Plans.flight):
## from the first corner one level high to the last `height` levels high, an upturned one
## hanging from the top; a room stays cubes.
func _test_flights() -> void:
	var ramp := WorldData.FORM_RAMP
	var east := ramp | 1 << 2
	var up := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(5, 1, 0), 6, Vector2.INF, 1, ramp)
	var right := up.size() == 21
	for x in 6:
		right = right and up.get(Vector3i(x, 1 + x, 0)) == east and not up.has(Vector3i(x, 2 + x, 0)) \
			and (x == 0 or up.get(Vector3i(x, x, 0)) == 0)
	_check(right, "a line of ramps climbs a level a column from the first corner to the height at the last: %s" % [up])
	var back := Plans.flight("line", Vector3i(5, 1, 0), Vector3i(0, 1, 0), 6, Vector2.INF, 1, ramp)
	_check(back.get(Vector3i(5, 1, 0)) == ramp | 3 << 2 and back.get(Vector3i(0, 6, 0)) == ramp | 3 << 2
		and not back.has(Vector3i(5, 2, 0)), "drawn the other way it climbs the other way")
	var long := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(8, 1, 0), 3, Vector2.INF, 2, WorldData.FORM_STAIRS)
	var formed := 0
	for c: Vector3i in long:
		formed += 1 if long[c] != 0 else 0
	_check(long.has(Vector3i(8, 3, 0)) and long.has(Vector3i(8, 3, 1)) and not long.has(Vector3i(8, 4, 0))
		and long.get(Vector3i(0, 1, 0)) == WorldData.FORM_STAIRS | 1 << 2 and not long.has(Vector3i(0, 2, 0))
		and formed == 6, "a long flight goes up in even steps, with flat cubes between, each row the same: %s" % [long])
	var upper := WorldData.FORM_UPPER | 1 << 2
	var under := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(5, 1, 0), 6, Vector2.INF, 1, WorldData.FORM_UPPER)
	right = under.size() == 21
	for x in 6:
		right = right and under.get(Vector3i(x, 6 - x, 0)) == upper and under.get(Vector3i(x, 6, 0)) != null \
			and not under.has(Vector3i(x, 5 - x, 0))
	_check(right, "an upturned flight hangs from the height at the first corner down to the ground at the last: %s" % [under])
	var square := Plans.flight("square", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 4, Vector2.INF, 1, WorldData.FORM_STAIRS)
	_check(square.get(Vector3i(0, 1, 0)) == WorldData.FORM_STAIRS | 1 << 2 and not square.has(Vector3i(0, 2, 0))
		and square.has(Vector3i(3, 4, 3)) and not square.has(Vector3i(3, 5, 3))
		and square.get(Vector3i(3, 3, 0)) == WorldData.FORM_STAIRS | 1 << 2 and not square.has(Vector3i(3, 4, 0))
		and square.get(Vector3i(0, 3, 3)) == WorldData.FORM_STAIRS | 2 << 2
		and square.get(Vector3i(0, 2, 1)) == WorldData.FORM_STAIRS | 2 << 2
		and not square.has(Vector3i(1, 1, 1)), "a square climbs along both sides from the first corner to the far one: %s" % [square])
	var lone := Plans.flight("line", Vector3i(2, 1, 2), Vector3i(2, 1, 2), 2, Vector2.INF, 1, ramp | 3 << 2)
	_check(lone == {Vector3i(2, 1, 2): 0, Vector3i(2, 2, 2): ramp | 3 << 2}, "a lone column rises to the side given: %s" % [lone])
	var plane := Plans.flight("plane", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 2, Vector2.INF, 1, ramp)
	right = plane.size() == 24
	for z in 4:
		right = right and plane.get(Vector3i(0, 1, z)) == east and plane.get(Vector3i(2, 2, z)) == east \
			and plane.get(Vector3i(3, 2, z)) == 0 and plane.get(Vector3i(3, 1, z)) == 0 and not plane.has(Vector3i(1, 2, z))
	_check(right and Plans.shape("plane", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 2, Vector2.INF, 1, east).size() == 24,
		"a plane climbs along the way the stroke went, all across its width: %s" % [plane])
	_check(Plans.shape("cube", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 4, Vector2.INF, 1, east)
			== Plans.shape("cube", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 4)
		and Plans.flight("cube", Vector3i(0, 1, 0), Vector3i(3, 1, 3), 2, Vector2.INF, 1, east).is_empty(),
		"a room takes no slopes or stairs")
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	who.item = PLANKS
	_check(plans.draw(actions, who, "plane", Vector3i(12, 1, 9), Vector3i(13, 1, 10), 1, 1, false, east) == 4
		and plans.forms == {Vector3i(12, 1, 9): east, Vector3i(12, 1, 10): east},
		"a plane drawn with a ramp chosen is a flight of them")
	plans.erase(actions, who, plans.cells.keys())
	_check(plans.draw(actions, who, "line", Vector3i(14, 1, 9), Vector3i(17, 1, 9), 4, 1, false, WorldData.FORM_UPPER) == 10
		and plans.forms.get(Vector3i(14, 4, 9)) == upper and plans.forms.get(Vector3i(17, 1, 9)) == upper
		and plans.forms.size() == 4, "an upturned flight is drawn with its forms")
	var sorted := plans.sort(actions, who, "line", Vector3i(14, 1, 12),
		Plans.shape("line", Vector3i(14, 1, 12), Vector3i(17, 1, 12), 4, Vector2.INF, 1, WorldData.FORM_UPPER),
		Mat.index(Plans.Items.get_item(PLANKS).get("place", "")), true)
	_check(sorted.fit.size() == 10 and sorted.hanging.is_empty(), "and its hanging cells are not told as uneven ground")


## A double tap on the ghost of a slope turns it (Plans.turn_form, the user's pick of
## 2026-11-26 in place of the turn button): every formed cell of the column joined to the
## cell tapped turns a quarter, the copies hear of it; a column of cubes, one out of reach
## and one apart over a gap do not.
func _test_turn_form() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	who.item = PLANKS
	var east := WorldData.FORM_RAMP | 1 << 2
	_check(plans.draw(actions, who, "line", Vector3i(12, 1, 9), Vector3i(12, 1, 9), 3, 1, false, east) == 3
		and plans.forms == {Vector3i(12, 3, 9): east}, "a lone column of a ramp three high: %s" % [plans.forms])
	# A second column apart, over a gap of air in the same column.
	plans.cells[Vector3i(12, 5, 9)] = PLANKS
	plans.forms[Vector3i(12, 5, 9)] = east
	var heard := []
	plans.changed.connect(func(cells: Array, item: String) -> void: heard.append([cells, item]))
	_check(plans.formed_at(Vector3i(12, 1, 9)) and plans.column_of(Vector3i(12, 1, 9)).size() == 3,
		"the column of the cell tapped holds the ramp, the cells over the gap apart")
	_check(plans.turn_form(actions, who, Vector3i(12, 1, 9)) == 1
		and plans.forms[Vector3i(12, 3, 9)] == WorldData.FORM_RAMP | 2 << 2 and plans.forms[Vector3i(12, 5, 9)] == east
		and heard.size() == 1 and heard[0][0] == [Vector3i(12, 3, 9)] and heard[0][1] == PLANKS,
		"a tap twice on its foot turns its top a quarter, the column over the gap stays: %s" % [plans.forms])
	for i in 3:
		plans.turn_form(actions, who, Vector3i(12, 3, 9))
	_check(plans.forms[Vector3i(12, 3, 9)] == east, "four quarters bring it back")
	var band := WorldData.FORM_RAMP | 1 << 2
	var under := WorldData.FORM_UPPER | 3 << 2
	plans.cells[Vector3i(20, 1, 9)] = PLANKS
	plans.cells[Vector3i(20, 2, 9)] = PLANKS
	plans.forms[Vector3i(20, 2, 9)] = band
	plans.forms[Vector3i(20, 1, 9)] = under
	plans.turn_form(actions, who, Vector3i(20, 2, 9))
	_check(plans.forms[Vector3i(20, 2, 9)] == WorldData.FORM_RAMP | 2 << 2 and plans.forms[Vector3i(20, 1, 9)] == WorldData.FORM_UPPER,
		"a band's underside turns with its top, still the other way: %s" % [plans.forms])
	plans.draw(actions, who, "line", Vector3i(14, 1, 12), Vector3i(14, 1, 12), 2, 1, false, 0)
	_check(not plans.formed_at(Vector3i(14, 1, 12)) and plans.turn_form(actions, who, Vector3i(14, 1, 12)) == 0,
		"a column of cubes has nothing to turn")
	who.position = Vector3(100.5, 1.0, 100.5) * WorldData.CELL
	_check(plans.turn_form(actions, who, Vector3i(12, 3, 9)) == 0 and plans.forms[Vector3i(12, 3, 9)] == east,
		"nor is a ghost out of reach turned")


## A flight drawn as a band (Plans.BAND): one block thick along its slope, the underside
## a slope turned the other way, or notches under stairs, so it steps as the top does.
func _test_bands() -> void:
	var east := 1 << 2
	var west := 3 << 2
	var ramps := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(5, 1, 0), 6, Vector2.INF, 1,
		WorldData.FORM_RAMP | Plans.BAND)
	var right := ramps.size() == 11
	for x in 6:
		right = right and ramps.get(Vector3i(x, 1 + x, 0)) == WorldData.FORM_RAMP | east \
			and (x == 0 or ramps.get(Vector3i(x, x, 0)) == WorldData.FORM_UPPER | west) \
			and not ramps.has(Vector3i(x, x - 1, 0))
	_check(right, "a band of ramps is a ramp over an upturned one turned back, a column each: %s" % [ramps])
	var stairs := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(5, 1, 0), 6, Vector2.INF, 1,
		WorldData.FORM_STAIRS | Plans.BAND)
	right = stairs.size() == 11
	for x in range(1, 6):
		right = right and stairs.get(Vector3i(x, 1 + x, 0)) == WorldData.FORM_STAIRS | east \
			and stairs.get(Vector3i(x, x, 0)) == WorldData.FORM_NOTCH | east
	_check(right, "a band of stairs has a notch under each step: %s" % [stairs])
	var under := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(5, 1, 0), 6, Vector2.INF, 1,
		WorldData.FORM_UPPER | Plans.BAND)
	right = under.size() == 11
	for x in 6:
		right = right and under.get(Vector3i(x, 6 - x, 0)) == WorldData.FORM_UPPER | east \
			and (x == 0 or under.get(Vector3i(x, 7 - x, 0)) == WorldData.FORM_RAMP | west) \
			and not under.has(Vector3i(x, 8 - x, 0))
	_check(right, "an upturned band hangs from the height with a ramp over each column: %s" % [under])
	var flat := Plans.flight("line", Vector3i(0, 1, 0), Vector3i(8, 1, 0), 3, Vector2.INF, 1,
		WorldData.FORM_RAMP | Plans.BAND)
	_check(flat.size() == 11 and flat.get(Vector3i(8, 3, 0)) == 0 and not flat.has(Vector3i(8, 2, 0)),
		"a long band goes one block thick between its steps: %s" % [flat])
	_check(Plans.hangs_by_shape(WorldData.FORM_RAMP | Plans.BAND) and not Plans.hangs_by_shape(WorldData.FORM_RAMP),
		"a band hangs by its shape")
	var notch := WorldData.FORM_NOTCH
	_check(WorldData.form_kind(notch | east) == notch and WorldData.form_kind(WorldData.FORM_STAIRS | east) == WorldData.FORM_STAIRS
		and is_equal_approx(WorldData.form_top(notch, 0.0, 1.0, 0.6, 1.0), 1.0)
		and is_equal_approx(WorldData.form_top(notch, 0.0, 1.0, 0.0, 0.4), 0.0),
		"a notch is flat on top over the half away from the side it faces")
	var w := WorldData.new(40, Vector2i(16, 16))
	w.set_cell(3, 2, 3, Mat.STONE)
	w.set_form(3, 2, 3, notch | east)
	var copy := Plans.new()
	copy.from_list([[Vector3i(1, 1, 1), PLANKS, notch | west]])
	_check(w.form_at(3, 2, 3) == notch | east and copy.forms.get(Vector3i(1, 1, 1)) == notch | west,
		"a notch is kept by the world and by a saved blueprint")


## The blueprint's blocks come from the bag first, then from the chests near that the builder
## may open (Plans.stock_of, as crafting: the user's pick, 2026-12-19, decision 219): the
## nearest chest first; a chest beyond Stock.REACH or in someone's claim gives nothing.
func _test_build_from_chests() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.territory = _held(9, Vector2i(30, 0), Vector2i(47, 47))
	var plans := Plans.new()
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	var near := placed.put("tools:chest", Vector3i(22, 1, 20))
	var nearer := placed.put("tools:chest", Vector3i(20, 1, 21))
	var far := placed.put("tools:chest", Vector3i(20, 1, 40))
	var kept := placed.put("tools:chest", Vector3i(30, 1, 20))
	near.items.add(PLANKS, 5)
	nearer.items.add(PLANKS, 1)
	far.items.add(PLANKS, 5)
	kept.items.add(PLANKS, 5)
	who.item = PLANKS
	who.inventory.add(PLANKS, 1)
	_check(plans.draw(actions, who, "line", Vector3i(18, 1, 18), Vector3i(18, 1, 21), 1) == 4, "a wall of four is drawn")
	_check(Plans.stock_of(who).chests.size() == 2 and Plans.stock_of(who).count(PLANKS) == 7,
		"the chests near count, not the one far away nor the one in someone's claim")
	var built := 0
	for i in 6:
		if plans.build(actions, who).has("placed"):
			built += 1
	_check(built == 4 and plans.cells.is_empty() and who.inventory.count(PLANKS) == 0
		and nearer.items.count(PLANKS) == 0 and near.items.count(PLANKS) == 3
		and far.items.count(PLANKS) == 5 and kept.items.count(PLANKS) == 5,
		"the bag is spent first, then the nearest chest, then the next: %d built" % built)
	who.inventory.add(PLANKS, 1)
	_check(plans.draw(actions, who, "line", Vector3i(16, 1, 17), Vector3i(16, 1, 21), 1) == 5, "a wall of five is drawn")
	for i in 8:
		plans.build(actions, who)
	_check(plans.cells.size() == 1 and near.items.count(PLANKS) == 0
		and who.said.any(func(s: String) -> bool: return s.contains("chests near")),
		"what the bag and the chests near lack waits, and the player is told so")
	who.position = Vector3(20.5, 1.0, 38.5) * WorldData.CELL
	_check(Plans.stock_of(who).chests == [far.items], "the chests near the builder where they stand now")
	var bare := Who.new()
	bare.inventory.add(PLANKS, 2)
	_check(Plans.stock_of(bare).chests.is_empty() and Plans.stock_of(bare).count(PLANKS) == 2,
		"one with no placed things builds from the bag alone")


## Slopes and stairs (WorldData.forms): drawn as a form of the ghost, built so, saved
## with the chunk, walked up, and a cube again once the cell changes.
func _test_forms() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	who.item = PLANKS
	who.inventory.add(PLANKS, 10)
	var ramp := WorldData.FORM_RAMP | 1 << 2
	# A stroke of one column rises to the side it is given (away from the player, turned).
	_check(plans.draw(actions, who, "line", Vector3i(12, 2, 9), Vector3i(12, 2, 9), 1, 1, false, ramp) == 1
		and plans.draw(actions, who, "line", Vector3i(12, 2, 10), Vector3i(12, 2, 10), 1, 1, false, ramp) == 1
		and plans.forms.get(Vector3i(12, 2, 9)) == ramp, "a ramp's ghost keeps its form")
	var copy := Plans.new()
	copy.from_list(plans.to_list())
	_check(copy.forms == plans.forms, "and the form is saved with the ghost")
	# A world's file is JSON (WorldStore.write_json): a cell comes back as "(x, y, z)", a form as a float.
	var saved := Plans.new()
	saved.from_list(JSON.parse_string(JSON.stringify(plans.to_list(), "\t")))
	_check(saved.cells == plans.cells and saved.forms == plans.forms and not saved.cells.is_empty(),
		"the ghost and its forms come back from the world's file: %s" % [saved.cells])
	_check(Plans.cell_of("(-3, 2, 7)") == Vector3i(-3, 2, 7) and Plans.cell_of([4.0, -1.0, 0.0]) == Vector3i(4, -1, 0)
		and Plans.cell_of("(1, 2)") == null and Plans.cell_of("(a, 2, 3)") == null and Plans.cell_of(5) == null,
		"a cell is read from the words JSON keeps it as, not from others")
	for i in 2:
		actions.act_in_front(who, 2)
	_check(plans.cells.is_empty() and plans.forms.is_empty() and w.form_at(12, 2, 9) == ramp and w.form_at(12, 2, 10) == ramp,
		"the ramps are built so")
	_check(is_equal_approx(w.ground_height(12.0, 9.5), 2.0) and is_equal_approx(w.ground_height(12.75, 9.5), 2.75),
		"the ground rises along the ramp to the side it faces: %s, %s" % [w.ground_height(12.0, 9.5), w.ground_height(12.75, 9.5)])
	_check(is_equal_approx(WorldData.form_top(WorldData.FORM_STAIRS, 0.0, 1.0, 0.6, 1.0), 0.5)
		and is_equal_approx(WorldData.form_top(WorldData.FORM_STAIRS, 0.0, 1.0, 0.0, 0.4), 1.0),
		"stairs are two steps rising north")
	var packed := w.pack_chunk(Vector2i.ZERO)
	var again := WorldData.new(40, Vector2i(16, 16))
	again.unpack_chunk(packed)
	_check(again.form_at(12, 2, 9) == ramp and again.form_chunks.size() == 1, "the forms are saved with the chunk")
	again.remove_chunk(Vector2i.ZERO)
	_check(again.forms.is_empty(), "and forgotten with it")
	w.set_cell(12, 2, 9, Mat.AIR)
	_check(w.form_at(12, 2, 9) == WorldData.FORM_CUBE and w.forms.size() == 1, "a cell dug out forgets its form")
	w.set_form(12, 2, 9, ramp)
	_check(w.forms.size() == 1, "air takes no form")


## Flattening (the build mode's «выровнять»): the natural ground over the level is dug
## out with the best tool in the bag, the holes under it filled with soil from the bag;
## what players built stays.
func _test_flatten() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	# A bump of two levels, a hole of one, a built block on the ground.
	for y in [2, 3]:
		w.set_cell(12, y, 10, Mat.DIRT)
		w.set_natural(12, y, 10, true)
	w.set_cell(13, 1, 10, Mat.AIR)
	w.set_cell(11, 2, 11, Mat.STONE)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(10.5, 2.0, 10.5) * WorldData.CELL
	var n := plans.draw(actions, who, "flatten", Vector3i(10, 1, 9), Vector3i(13, 1, 11), 1)
	var soil: String = Mat.RECORDS[Mat.DIRT].item
	_check(n == 3 and plans.cells.get(Vector3i(12, 2, 10)) == Plans.CUT and plans.cells.get(Vector3i(12, 3, 10)) == Plans.CUT
		and plans.cells.get(Vector3i(13, 1, 10)) == soil and not plans.cells.has(Vector3i(11, 2, 11)),
		"the bump is marked to dig, the hole to fill, the built block left: %s" % [plans.cells])
	var copy := Plans.new()
	copy.from_list(plans.to_list())
	_check(copy.cells == plans.cells, "and it is saved")
	var done := plans.build(actions, who)
	_check(done.has("swing") and w.get_cell(12, 3, 10) == Mat.AIR and w.get_cell(12, 2, 10) == Mat.DIRT,
		"the top of the bump is dug first")
	plans.build(actions, who)
	_check(w.get_cell(12, 2, 10) == Mat.AIR and plans.cells.size() == 1, "then the rest of it")
	plans.build(actions, who)
	_check(w.get_cell(13, 1, 10) == Mat.AIR and who.said.any(func(t: String) -> bool: return t.contains("Not in the bag")),
		"with no soil in the bag the hole waits")
	who.inventory.add(soil, 1)
	plans.build(actions, who)
	_check(w.get_cell(13, 1, 10) == Mat.DIRT and plans.cells.is_empty() and who.inventory.count(soil) == 0,
		"and is filled with soil from the bag")
	_check(Plans.best_tool(who, Mat.DIRT) == "", "bare hands dig soil when the bag has no shovel")
	who.inventory.add("tools:wooden_shovel", 1)
	_check(Plans.best_tool(who, Mat.DIRT) == "tools:wooden_shovel", "a shovel in the bag digs it faster")
	_check(Plans.best_tool(who, Mat.STONE) == null, "nothing in the bag digs stone")


## A figure drawn on uneven ground with `level` (the user's item 11 of 2026-11-26 and picks of 2026-12-22): the natural
## bump in its footprint over its level is dug out (the figure's own cells in it are dug, then built), under a line only
## its own cells; over a dip it stands on legs of its own block, so it does not hang; a deeper dip is left; a flight has
## only its legs; the eraser takes the earth's ghost with the figure. Slopes: _test_legs, _test_into_slope.
func _test_earthwork() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	# Along the wall at z 10: a stone bump two high at x 11, a dip one deep at x 13, a hole
	# deeper than FLAT_DOWN at x 15.
	for y in [2, 3]:
		w.set_cell(11, y, 10, Mat.STONE)
		w.set_natural(11, y, 10, true)
	w.set_cell(13, 1, 10, Mat.AIR)
	for y in range(0, 2):
		w.set_cell(15, y, 10, Mat.AIR)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(12.5, 2.0, 12.5) * WorldData.CELL
	who.item = PLANKS
	var a := Vector3i(10, 2, 10)
	var b := Vector3i(15, 2, 10)
	var flat := Plans.new()
	var as_is := flat.sort(actions, who, "line", a, Plans.shape("line", a, b, 1), Mat.index(PLANKS))
	_check(as_is.blocked.has(Vector3i(11, 2, 10)) and as_is.hanging.has(Vector3i(13, 2, 10)),
		"without levelling the bump blocks the wall and it hangs over the dip")
	var n := plans.draw(actions, who, "line", a, b, 1, 1, false, 0, true)
	_check(plans.cells.get(Vector3i(11, 2, 10)) == PLANKS and not plans.cells.has(Vector3i(11, 3, 10))
		and plans.cells.get(Vector3i(13, 1, 10)) == PLANKS and plans.cells.get(Vector3i(13, 2, 10)) == PLANKS
		and not plans.cells.has(Vector3i(15, 1, 10)) and not plans.cells.has(Vector3i(15, 0, 10)) and n == 7,
		"the wall's cell in the bump is drawn, the bump over the wall's top left, a leg in the dip, the deep hole left: %s" % [plans.cells])
	var tall := plans.earthwork(actions, who, "line", a, b, Plans.shape("line", a, b, 2))
	_check(tall.dig.has(Vector3i(11, 3, 10)) and tall.cut.is_empty(), "a wall two high digs the bump to its top")
	var work := plans.earthwork(actions, who, "line", a, b, Plans.shape("line", a, b, 1))
	var sorted := plans.sort(actions, who, "line", a, Plans.shape("line", a, b, 1), Mat.index(PLANKS), false, work)
	_check(sorted.hanging.size() == 0 and sorted.blocked.size() == 0,
		"what is drawn already is in none; nothing hangs over a leg: %s" % [sorted])
	who.inventory.add(PLANKS, 7)
	who.inventory.add("tools:stone_pickaxe", 1)
	for i in 20:
		plans.build(actions, who)
	_check(w.get_cell(11, 3, 10) == Mat.STONE and w.get_cell(11, 2, 10) == Mat.index(PLANKS)
		and w.get_cell(13, 1, 10) == Mat.index(PLANKS) and w.get_cell(13, 2, 10) == Mat.index(PLANKS),
		"building digs the wall's cell in the bump, sets its leg in the dip and the wall")
	_check(plans.cells.keys().all(func(c: Vector3i) -> bool: return c == Vector3i(15, 2, 10)),
		"all is built but, maybe, the cell over the deep hole: %s" % [plans.cells])
	# A square levels the ground inside its walls too; the eraser takes the earth's ghost.
	w.set_cell(22, 2, 22, Mat.DIRT)
	w.set_natural(22, 2, 22, true)
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	plans.draw(actions, who, "square", Vector3i(20, 2, 20), Vector3i(24, 2, 24), 1, 1, false, 0, true)
	_check(plans.cells.get(Vector3i(22, 2, 22)) == Plans.CUT, "a square levels the ground inside its walls")
	plans.cells[Vector3i(22, 6, 22)] = PLANKS
	plans.draw(actions, who, "square", Vector3i(20, 2, 20), Vector3i(24, 2, 24), 1, 1, true, 0, true)
	_check(not plans.cells.has(Vector3i(22, 2, 22)) and not plans.cells.has(Vector3i(20, 2, 20))
		and plans.cells.get(Vector3i(22, 6, 22)) == PLANKS,
		"the eraser takes the figure and its earthwork, a ghost block over it stays")
	# A flight only has legs: the bump at its foot is not cut.
	w.set_cell(31, 2, 30, Mat.DIRT)
	w.set_natural(31, 2, 30, true)
	w.set_cell(33, 1, 30, Mat.AIR)
	who.position = Vector3(31.5, 2.0, 31.5) * WorldData.CELL
	var ramp := WorldData.FORM_RAMP
	var fw := plans.earthwork(actions, who, "line", Vector3i(30, 2, 30), Vector3i(34, 2, 30),
		Plans.shape("line", Vector3i(30, 2, 30), Vector3i(34, 2, 30), 3, Vector2.INF, 1, ramp), ramp)
	_check(fw.cut.is_empty() and fw.dig.is_empty() and fw.legs == [Vector3i(33, 1, 30)],
		"a flight stands on legs over a dip, the ground over it not cut: %s" % [fw])
	# What hangs by its shape stays open underneath: over flat ground nothing is under a band or an upturned flight.
	for form: int in [ramp | Plans.BAND, WorldData.FORM_STAIRS | Plans.BAND, WorldData.FORM_UPPER, WorldData.FORM_UPPER | Plans.BAND]:
		for of: int in [Mat.index(PLANKS), Mat.DIRT]:
			var open := plans.earthwork(actions, who, "line", Vector3i(20, 2, 34), Vector3i(26, 2, 34),
				Plans.shape("line", Vector3i(20, 2, 34), Vector3i(26, 2, 34), 5, Vector2.INF, 1, form), form, of)
			_check(open.legs.is_empty() and open.fill.is_empty(), "nothing goes under a flight of form %d over flat ground: %s" % [form, open])
	# A ceiling over walls (built or ghost) has nothing under it; a floor on a paved path
	# (natural ground right under the path) still has its legs.
	for x in range(36, 41):
		for z in range(36, 41):
			if x == 36 or x == 40 or z == 36 or z == 40:
				for y in [2, 3]:
					w.set_cell(x, y, z, Mat.index(PLANKS))
					w.set_natural(x, y, z, false)
	who.position = Vector3(38.5, 4.0, 38.5) * WorldData.CELL
	var lid_a := Vector3i(36, 4, 36)
	var lid_b := Vector3i(40, 4, 40)
	var lid := plans.earthwork(actions, who, "plane", lid_a, lid_b, Plans.shape("plane", lid_a, lid_b, 1))
	_check(lid.legs.is_empty() and lid.cut.is_empty(), "a ceiling over walls has nothing under it: %s" % [lid])
	var lid_sorted := plans.sort(actions, who, "plane", lid_a, Plans.shape("plane", lid_a, lid_b, 1),
		Mat.index(PLANKS), false, lid)
	_check(lid_sorted.hanging.is_empty() and lid_sorted.fit.size() == 25,
		"a ceiling over walls is not told as hanging: %s" % [lid_sorted.hanging])
	for c: Vector3i in Plans.shape("line", Vector3i(42, 2, 36), Vector3i(42, 3, 40), 2):
		plans.cells[c] = PLANKS
	var ghost_lid := plans.earthwork(actions, who, "plane", Vector3i(41, 4, 36), Vector3i(43, 4, 40),
		Plans.shape("plane", Vector3i(41, 4, 36), Vector3i(43, 4, 40), 1))
	_check(ghost_lid.legs.is_empty(), "a ceiling over ghost walls has nothing: %s" % [ghost_lid])
	var ghost_sorted := plans.sort(actions, who, "plane", Vector3i(41, 4, 36),
		Plans.shape("plane", Vector3i(41, 4, 36), Vector3i(43, 4, 40), 1), Mat.index(PLANKS), false, ghost_lid)
	_check(ghost_sorted.hanging.is_empty(), "nor is a ceiling over ghost walls: %s" % [ghost_sorted.hanging])
	for c: Vector3i in Plans.shape("line", Vector3i(42, 2, 36), Vector3i(42, 3, 40), 2):
		plans.cells.erase(c)
	w.set_cell(30, 2, 40, Mat.index(PLANKS))
	w.set_natural(30, 2, 40, false)
	w.set_cell(32, 1, 40, Mat.AIR)
	who.position = Vector3(31.5, 3.0, 41.5) * WorldData.CELL
	var path := plans.earthwork(actions, who, "plane", Vector3i(30, 3, 40), Vector3i(32, 3, 41),
		Plans.shape("plane", Vector3i(30, 3, 40), Vector3i(32, 3, 41), 1))
	_check(path.legs.has(Vector3i(32, 1, 40)) and path.legs.has(Vector3i(32, 2, 40)),
		"a floor on a paved path still has its legs: %s" % [path])
	# Nor is a dip filled before (soil players put, two deep) a structure.
	w.set_cell(30, 2, 40, Mat.AIR)
	for y in [1, 2]:
		w.set_cell(30, y, 41, Mat.DIRT)
		w.set_natural(30, y, 41, false)
	var filled := plans.earthwork(actions, who, "plane", Vector3i(30, 3, 40), Vector3i(32, 3, 41),
		Plans.shape("plane", Vector3i(30, 3, 40), Vector3i(32, 3, 41), 1))
	_check(filled.legs.has(Vector3i(32, 1, 40)), "a floor over a dip filled before still has its legs: %s" % [filled])


## A hillside of earth: flat at level 12 up to z 20, then a level lower each cell down to level 4 at z 28.
func _hillside() -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in clampi(32 - z, 4, 12):
				w.set_cell(x, y, z, Mat.DIRT if y > 0 else Mat.STONE)
				w.set_natural(x, y, z, true)
	return w


## A figure drawn out from a slope stands on legs of its own block (Plans.earthwork; the user's pick, 2026-12-22):
## solid under walls and a room, posts under the edges of a floor, whose rim closes only a gap one level high; through
## water; none where it joins a house; a drop deeper than DOWN_MOST is left; loose ground gets a heap of soil. The legs
## are built as whole blocks, go with the figure under the eraser and stay legs through a save.
func _test_legs() -> void:
	var w := _hillside()
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(13.5, 12.0, 19.5) * WorldData.CELL
	who.item = PLANKS
	var block := Mat.index(PLANKS)
	var a := Vector3i(10, 12, 18)
	var b := Vector3i(17, 12, 26)
	var work_of := func(kind: String, height: int, of: int) -> Dictionary:
		return plans.earthwork(actions, who, kind, a, b, Plans.shape(kind, a, b, height), 0, of)
	var floor: Dictionary = work_of.call("plane", 1, block)
	_check(floor.cut.is_empty() and floor.fill.is_empty() and floor.legs.size() == 24, "a floor's posts: %s" % [floor.legs])
	for post: Array in [[10, 21, 1], [10, 22, 2], [10, 23, 0], [10, 26, 6], [14, 26, 6], [17, 26, 6], [13, 26, 0], [13, 22, 0]]:
		var tall: int = floor.legs.filter(func(c: Vector3i) -> bool: return c.x == post[0] and c.z == post[1]).size()
		_check(tall == post[2], "a leg %d high at %d, %d: %d" % [post[2], post[0], post[1], tall])
	var sorted := plans.sort(actions, who, "plane", a, Plans.shape("plane", a, b, 1), block, false, floor)
	_check(sorted.hanging.is_empty() and sorted.blocked.is_empty() and sorted.legs.size() == 24,
		"a floor on its posts does not hang: %s" % [sorted.hanging])
	_check(work_of.call("cube", 5, block).legs.size() == 78 and work_of.call("square", 3, block).legs.size() == 78,
		"a room and walls stand on a solid foundation all round")
	var line := plans.earthwork(actions, who, "line", a, Vector3i(10, 12, 26), Plans.shape("line", a, Vector3i(10, 12, 26), 3), 0, block)
	_check(line.legs.size() == 21, "a wall down the slope stands on its foundation: %d" % line.legs.size())
	var heap: Dictionary = work_of.call("plane", 1, Mat.DIRT)
	_check(heap.legs.is_empty() and heap.fill.size() == 8 * (1 + 2 + 3 + 4), "earth lies on a heap at most four high: %d" % heap.fill.size())
	# Deeper than DOWN_MOST: a hole eight levels deep takes a leg, one of nine is left.
	for hole: Array in [[30, 8], [31, 9]]:
		for y in range(12 - hole[1], 12):
			w.set_cell(hole[0], y, 10, Mat.AIR)
	var over := plans.earthwork(actions, who, "line", Vector3i(29, 12, 10), Vector3i(32, 12, 10),
		Plans.shape("line", Vector3i(29, 12, 10), Vector3i(32, 12, 10), 1), 0, block)
	_check(over.legs.size() == 8 and over.legs[0].x == 30, "a leg reaches %d levels down, no deeper: %s" % [Plans.DOWN_MOST, over.legs])
	# Water is no ground; the wall of a house beside the floor holds that side of it, a wall there keeps its foundation.
	for x in range(20, 24):
		for y in range(4, 9):
			w.set_cell(x, y, 28, Mat.WATER)
	var pier := plans.earthwork(actions, who, "line", Vector3i(20, 9, 28), Vector3i(23, 9, 28),
		Plans.shape("line", Vector3i(20, 9, 28), Vector3i(23, 9, 28), 1), 0, block)
	_check(pier.legs.size() == 20, "legs go down through water to its bed: %d" % pier.legs.size())
	for z in range(18, 27):
		w.set_cell(9, 12, z, block)
		w.set_natural(9, 12, z, false)
	floor = work_of.call("plane", 1, block)
	_check(floor.legs.size() == 15 and not floor.legs.any(func(c: Vector3i) -> bool: return c.x == 10),
		"a floor joined to a house needs no posts on that side: %s" % [floor.legs])
	_check(work_of.call("square", 1, block).legs.size() == 78, "walls beside a house keep their foundation")
	for z in range(18, 27):
		w.set_cell(9, 12, z, Mat.AIR)
	# Drawn, saved and read back, taken off, built.
	_check(plans.draw(actions, who, "plane", a, b, 1, 1, false, 0, true) == 72 + 24 and plans.form_at(Vector3i(10, 6, 26)) == 0
		and plans.legs_under(Vector3i(10, 12, 26)).size() == 6, "the floor and its posts are drawn")
	var kept := Plans.new()
	kept.from_list(JSON.parse_string(JSON.stringify(plans.to_list())))
	_check(kept.cells == plans.cells and kept.legs_under(Vector3i(14, 12, 26)).size() == 6, "legs stay legs through a save")
	_check(plans.draw(actions, who, "plane", a, b, 1, 1, true) == 96 and plans.cells.is_empty() and plans.forms.is_empty(),
		"the eraser takes the legs with the figure: %s" % [plans.cells])
	var near := Vector3i(10, 12, 23)
	who.position = Vector3(12.5, 12.0, 21.5) * WorldData.CELL
	plans.draw(actions, who, "plane", a, near, 1, 1, false, 0, true)
	who.inventory.add(PLANKS, 20)
	for i in 40:
		plans.build(actions, who)
	_check(plans.cells.is_empty() and w.get_cell(10, 9, 23) == block and w.form_at(10, 9, 23) == 0 and w.get_cell(10, 11, 22) == Mat.AIR,
		"the posts are built as whole blocks, the rim between them open: %s" % [plans.cells])


## A figure drawn into a slope: the natural ground over its footprint is cut to the open sky (the user's pick, 2026-12-22,
## in place of 2Б) where it stands at most FLAT_UP levels over the figure's level; a higher hill stays over the figure's
## top; a wall alone cuts only its own cells.
func _test_into_slope() -> void:
	var w := _hillside()
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(13.5, 5.0, 26.5) * WorldData.CELL
	who.item = PLANKS
	var block := Mat.index(PLANKS)
	var a := Vector3i(10, 4, 27)
	var b := Vector3i(14, 4, 20)
	var work := plans.earthwork(actions, who, "plane", a, b, Plans.shape("plane", a, b, 1), 0, block)
	# Over the figure's own cells the ground is from 0 (z 27) to 7 (z 20) levels high.
	_check(work.dig.size() == 5 * 8 and work.cut.size() == 5 * (7 * 8 / 2) and work.legs.is_empty(),
		"a floor into a slope cuts the ground over it whole: %d, %d" % [work.dig.size(), work.cut.size()])
	var sorted := plans.sort(actions, who, "plane", a, Plans.shape("plane", a, b, 1), block, false, work)
	_check(sorted.fit.size() == 40 and sorted.blocked.is_empty(), "and lies there whole: %s" % [sorted.blocked])
	for x in range(10, 15):
		w.set_cell(x, 12, 20, Mat.DIRT)
		w.set_natural(x, 12, 20, true)
	work = plans.earthwork(actions, who, "plane", a, b, Plans.shape("plane", a, b, 1), 0, block)
	_check(work.cut.size() == 5 * (6 * 7 / 2) and work.dig.size() == 40, "a hill over %d levels high stays over it: %d" % [Plans.FLAT_UP, work.cut.size()])
	var wall := plans.earthwork(actions, who, "line", a, Vector3i(10, 4, 20), Plans.shape("line", a, Vector3i(10, 4, 20), 2), 0, block)
	_check(wall.cut.is_empty() and wall.dig.size() == 8 + 7, "a wall cuts only its own cells: %s" % [wall])


## Replacing the material (the user's idea 6, 2026-11-26): a stroke over a wall players built
## marks its blocks of another material with the block in hand, keeping their forms; natural
## ground and blocks of that material are left; ghost blocks in the box are repainted. The
## action button swaps an old block (to the bag) for the new one in one work, with the new one
## in the bag and a tool for the old.
func _test_replace() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	# The wall is of brick (knocked out with a pickaxe), replaced by planks (`fresh`).
	var old := Mat.index("materials:brick")
	var fresh := PLANKS
	# A brick wall two high along z 10, x 10..13, its top east cell a ramp; a natural stone
	# at x 14; a planks block at x 12 level 2; a ghost of brick over the wall.
	for x in range(10, 14):
		for y in [2, 3]:
			w.set_cell(x, y, 10, old)
	w.set_form(13, 3, 10, WorldData.FORM_RAMP)
	w.set_cell(12, 2, 10, Mat.index(fresh))
	w.set_cell(14, 2, 10, Mat.STONE)
	w.set_natural(14, 2, 10, true)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(12.5, 2.0, 12.5) * WorldData.CELL
	who.item = fresh
	plans.cells[Vector3i(11, 4, 10)] = "materials:brick"
	var n := plans.draw(actions, who, "line", Vector3i(10, 2, 10), Vector3i(14, 2, 10), 3, 1, false, 0, false, true)
	_check(n == 8 and plans.cells.get(Vector3i(10, 2, 10)) == fresh and plans.cells.get(Vector3i(13, 3, 10)) == fresh
		and plans.cells.get(Vector3i(11, 4, 10)) == fresh and not plans.cells.has(Vector3i(12, 2, 10))
		and not plans.cells.has(Vector3i(14, 2, 10)) and not plans.cells.has(Vector3i(10, 1, 10)),
		"the brick blocks and the ghost are marked planks; planks, natural stone and ground left: %d %s" % [n, plans.cells])
	_check(plans.forms.get(Vector3i(13, 3, 10)) == WorldData.FORM_RAMP and not plans.forms.has(Vector3i(10, 2, 10)),
		"a replaced slope keeps its form: %s" % [plans.forms])
	plans.build(actions, who)
	_check(w.get_cell(10, 2, 10) == old, "with no planks in the bag nothing is swapped")
	who.inventory.add(fresh, 10)
	for i in 3:
		plans.build(actions, who)
	_check(w.get_cell(10, 2, 10) == old and who.inventory.count(fresh) == 9,
		"with no tool for brick nothing is swapped (the ghost over the wall is built): %d" % who.inventory.count(fresh))
	who.inventory.add("tools:stone_pickaxe", 1)
	var hole := false
	for i in 30:
		plans.build(actions, who)
		for x in range(10, 14):
			hole = hole or w.get_cell(x, 2, 10) == Mat.AIR or w.get_cell(x, 3, 10) == Mat.AIR
	_check(not hole, "each block is swapped in one work: no hole is left in the wall")
	_check(w.get_cell(10, 2, 10) == Mat.index(fresh) and w.get_cell(13, 3, 10) == Mat.index(fresh)
		and w.form_at(13, 3, 10) == WorldData.FORM_RAMP and w.get_cell(14, 2, 10) == Mat.STONE,
		"the wall is rebuilt of planks, the slope a planks slope")
	_check(who.inventory.count("materials:brick") == 7 and plans.cells.is_empty(),
		"the old blocks went to the bag, the ghost over the wall built too: %d %s"
		% [who.inventory.count("materials:brick"), plans.cells])


## The eraser takes off the ghost and marks the blocks built in its box to be taken down
## (the user's ask, 2026-11-30): natural ground is left, the action button digs them out
## into the bag, and erasing the marks takes them off again.
func _test_take_down() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	var planks := Mat.index(PLANKS)
	# A planks wall two high along z 10, x 10..12; a natural stone at x 13; a ghost at x 14.
	for x in range(10, 13):
		for y in [2, 3]:
			w.set_cell(x, y, 10, planks)
	w.set_cell(13, 2, 10, Mat.STONE)
	w.set_natural(13, 2, 10, true)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(12.5, 2.0, 12.5) * WorldData.CELL
	who.item = PLANKS
	plans.cells[Vector3i(14, 2, 10)] = PLANKS
	var n := plans.draw(actions, who, "line", Vector3i(10, 2, 10), Vector3i(14, 2, 10), 2, 1, true)
	var marked := plans.cells.keys().filter(func(c: Vector3i) -> bool: return plans.cells[c] == Plans.CUT)
	_check(marked.size() == 6 and not plans.cells.has(Vector3i(14, 2, 10)) and not plans.cells.has(Vector3i(13, 2, 10))
		and not plans.cells.has(Vector3i(10, 1, 10)) and n == 7,
		"the eraser takes the ghost off and marks the built blocks, not the natural stone: %d %s" % [n, plans.cells])
	who.inventory.add("tools:stone_axe", 1)
	who.inventory.add("tools:stone_pickaxe", 1)
	for i in 20:
		plans.build(actions, who)
	_check(w.get_cell(10, 2, 10) == Mat.AIR and w.get_cell(12, 3, 10) == Mat.AIR and w.get_cell(13, 2, 10) == Mat.STONE
		and plans.cells.is_empty() and who.inventory.count(PLANKS) == 6,
		"the action button takes the marked blocks down into the bag: %d %s" % [who.inventory.count(PLANKS), who.inventory.slots])
	w.set_cell(10, 2, 10, planks)
	plans.draw(actions, who, "line", Vector3i(10, 2, 10), Vector3i(10, 2, 10), 1, 1, true)
	plans.draw(actions, who, "line", Vector3i(10, 2, 10), Vector3i(10, 2, 10), 1, 1, true)
	_check(plans.cells.is_empty() and w.get_cell(10, 2, 10) == planks, "erased again, the mark goes and the block stays")


## Where a stroke of walls begins (Plans.stroke_base, the user's ask 2026-12-07): on an
## unfinished wall at its foot, on a ghost wall at the ghost's foot, on blocks marked to be
## taken down at their height; on the ground, a floor laid in the ground or a ceiling over a
## room one cell over what is tapped.
func _test_stroke_base() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 1, z, true)
	var planks := Mat.index(PLANKS)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var up := Vector3i.UP
	# A wall three high on the ground at x 10, an unfinished one a high at x 11.
	for y in [2, 3, 4]:
		w.set_cell(10, y, 10, planks)
	w.set_cell(11, 2, 10, planks)
	_check(plans.stroke_base(actions, Vector3i(10, 4, 10), up) == Vector3i(10, 2, 10),
		"a stroke begun on top of a wall begins at its foot: %s" % plans.stroke_base(actions, Vector3i(10, 4, 10), up))
	_check(plans.stroke_base(actions, Vector3i(10, 3, 10), Vector3i(0, 0, 1)) == Vector3i(10, 2, 10),
		"a stroke begun on the side of a wall begins at its foot")
	_check(plans.stroke_base(actions, Vector3i(11, 2, 10), up) == Vector3i(11, 3, 10),
		"a lone block: on top of it, as ever")
	_check(plans.stroke_base(actions, Vector3i(20, 1, 20), up) == Vector3i(20, 2, 20), "the ground: on top of it")
	# A ghost wall over the built one: its foot is the built wall's.
	plans.cells[Vector3i(10, 5, 10)] = PLANKS
	plans.cells[Vector3i(10, 6, 10)] = PLANKS
	_check(plans.stroke_base(actions, Vector3i(10, 6, 10), up) == Vector3i(10, 2, 10),
		"a stroke begun on a ghost wall begins at the blueprint's plane")
	# A ghost wall alone on the ground.
	plans.cells[Vector3i(15, 2, 10)] = PLANKS
	plans.cells[Vector3i(15, 3, 10)] = PLANKS
	_check(plans.stroke_base(actions, Vector3i(15, 3, 10), up) == Vector3i(15, 2, 10), "a ghost wall alone: at its foot")
	# Blocks marked to be taken down: at their height.
	for y in [2, 3]:
		w.set_cell(18, y, 10, planks)
		plans.cells[Vector3i(18, y, 10)] = Plans.CUT
	_check(plans.stroke_base(actions, Vector3i(18, 3, 10), up) == Vector3i(18, 2, 10),
		"a stroke begun on blocks to be taken down begins at their height")
	# A wall on a floor laid in place of the ground: on the floor.
	for x in range(24, 30):
		w.set_cell(x, 1, 20, planks)
		w.set_natural(x, 1, 20, false)
	w.set_cell(24, 2, 20, planks)
	w.set_cell(24, 3, 20, planks)
	_check(plans.stroke_base(actions, Vector3i(24, 3, 20), up) == Vector3i(24, 2, 20),
		"a wall on a floor in the ground begins on the floor: %s" % plans.stroke_base(actions, Vector3i(24, 3, 20), up))
	# A wall on a ceiling over a room: on the ceiling.
	for x in range(30, 34):
		w.set_cell(x, 5, 30, planks)
	w.set_cell(30, 6, 30, planks)
	w.set_cell(30, 7, 30, planks)
	_check(plans.stroke_base(actions, Vector3i(30, 7, 30), up) == Vector3i(30, 6, 30),
		"a wall on a ceiling begins on the ceiling")
	# A stroke round the unfinished wall: what is built of the block already is neither to
	# build nor in the way.
	var who := Who.new()
	who.position = Vector3(12.5, 2.0, 12.5) * WorldData.CELL
	var line := Plans.shape("line", Vector3i(10, 2, 10), Vector3i(12, 2, 10), 3)
	var sorted := plans.sort(actions, who, "line", Vector3i(10, 2, 10), line, planks)
	_check(sorted.blocked.is_empty() and sorted.fit.size() == 5 and not sorted.fit.has(Vector3i(11, 2, 10)),
		"a stroke over a wall built of its block: only the missing cells fit: %s" % sorted)


## Doors, windows and furniture set down by the blueprint (the user's picks, 2026-11-26,
## 1А, 2А): their ghosts are set where the thing would go in the world as the blueprint will
## stand (a door into a ghost wall takes its ghost blocks' place), saved, moved, turned and
## taken off like things, and built by the action button after the blocks, from the bag.
func _test_ghost_things() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(14.5, 1.0, 14.5) * WorldData.CELL
	_check(not plans.put_thing(actions, who, "tools:stool", Vector3i(14, 1, 16)) and plans.things.is_empty()
		and who.said.any(func(s: String) -> bool: return s.contains("Not in the bag")),
		"no ghost of a thing the bag does not hold")
	who.inventory.add("tools:stool", 1)
	who.inventory.add("tools:door", 1)
	_check(plans.put_thing(actions, who, "tools:stool", Vector3i(14, 1, 16)) and plans.things.size() == 1,
		"a ghost stool is set where the stool would go")
	var stool: Dictionary = plans.things[0]
	_check(stool.cell == Vector3i(14, 1, 16) and stool.cells == [Vector3i(14, 1, 16)] and placed.things.is_empty()
		and not w.blockers.has(stool.cell) and who.inventory.count("tools:stool") == 1,
		"it fills its cell in the blueprint only: nothing is set down, nothing leaves the bag")
	_check(plans.put_thing(actions, who, "tools:stool", Vector3i(14, 1, 16)) and plans.things.size() == 2
		and plans.things[1].cell != stool.cell, "a second ghost goes beside the first, not into it")
	_check(plans.erase_thing(actions, who, plans.things[1].cell) and plans.things.size() == 1, "a ghost thing is taken off")
	_check(not plans.put_thing(actions, who, "tools:stool", Vector3i(14, 1, 90)) and plans.things.size() == 1,
		"not out of reach")
	# A ghost wall of planks along x at z 20, three high; the wall drawn through the stool goes round it.
	who.item = PLANKS
	_check(plans.draw(actions, who, "line", Vector3i(8, 1, 20), Vector3i(20, 1, 20), 3) == 39, "(a ghost wall)")
	_check(plans.draw(actions, who, "line", Vector3i(12, 1, 16), Vector3i(16, 1, 16), 1) == 4 and not plans.cells.has(stool.cell),
		"ghost blocks are not drawn where a ghost thing stands")
	plans.erase(actions, who, [Vector3i(12, 1, 16), Vector3i(13, 1, 16), Vector3i(15, 1, 16), Vector3i(16, 1, 16)])
	# A door into the ghost wall, the face of it looking north tapped.
	_check(plans.put_thing(actions, who, "tools:door", Vector3i(12, 1, 20), -1, false, 0) and plans.things.size() == 2,
		"a ghost door goes into the ghost wall")
	var door: Dictionary = plans.things[1]
	_check(door.cells.has(Vector3i(12, 1, 20)) and door.cells.has(Vector3i(12, 2, 20)) and door.cells.size() == 2
		and door.turn % 2 == 0, "in the wall's plane, where it was pressed: %s" % [door])
	_check(not plans.cells.has(Vector3i(12, 1, 20)) and not plans.cells.has(Vector3i(12, 2, 20)) and plans.cells.has(Vector3i(12, 3, 20))
		and door.wall.size() == 2 and door.wall.values().all(func(v: String) -> bool: return v == PLANKS),
		"its ghost blocks are taken off and kept by it (1А): %s" % [door.wall])
	# Saved and read back, through the JSON of a world's file.
	var copy := Plans.new()
	copy.from_list(JSON.parse_string(JSON.stringify(plans.to_list())))
	_check(copy.things.size() == 2 and copy.cells == plans.cells and copy.thing_at(Vector3i(12, 2, 20)).get("cell") == door.cell
		and copy.thing_at(Vector3i(12, 2, 20)).turn == door.turn and copy.thing_at(Vector3i(12, 2, 20)).wall == door.wall,
		"the ghost things are saved with the blueprint and read back")
	var told: Array = []
	var copy2 := Plans.new()
	copy2.thing_changed.connect(func(t: Dictionary, came: bool) -> void: told.append([t.cell, came]))
	copy2.take_thing(Plans.thing_record(door))
	copy2.take_thing_gone(door.cell)
	_check(told == [[door.cell, true], [door.cell, false]] and copy2.things.is_empty(), "a client's copy takes them as told")
	# Two ghosts with one north-west cell, a double door in an east wall and a stool by it: each is told of by its own name.
	var by_door := Plans.new()
	var corner := Vector3i(20, 1, 20)
	var stand: Dictionary = by_door.add_thing("tools:stool", corner, 0, [corner])
	var gate: Dictionary = by_door.add_thing("tools:door_2x2", corner, 1, placed.volume_of("tools:door_2x2", corner, 1))
	copy2.take_thing(Plans.thing_record(stand))
	copy2.take_thing(Plans.thing_record(gate))
	_check(copy2.things.size() == 2 and gate.key != stand.key and is_same(by_door.thing_at(gate.key), gate), "two ghosts of one corner are two in the copy")
	copy2.take_thing_gone(stand.key)
	_check(copy2.things.size() == 1 and copy2.things[0].item == "tools:door_2x2", "and one gone leaves the other")
	copy2.take_thing_gone(gate.key)
	# Moved along the wall: its ghost wall goes back into its old cells.
	_check(plans.move_thing(actions, who, Vector3i(12, 1, 20), Vector3i(14, 1, 20), door.turn, 0), "a ghost door is moved along the wall")
	door = plans.thing_at(Vector3i(14, 1, 20))
	_check(not door.is_empty() and door.cells.has(Vector3i(14, 2, 20)) and plans.cells.get(Vector3i(12, 1, 20)) == PLANKS
		and plans.cells.get(Vector3i(12, 2, 20)) == PLANKS and not plans.cells.has(Vector3i(14, 1, 20)) and door.wall.size() == 2,
		"its old place is a ghost wall again, the new one taken off")
	var cells_before: Array = door.cells.duplicate()
	cells_before.sort()
	var turn_before: int = door.turn
	_check(plans.move_thing(actions, who, door.cell, door.cell, (door.turn + 2) % 4, -1), "a ghost door is turned the other way round")
	door = plans.thing_at(Vector3i(14, 1, 20))
	var cells_after: Array = door.cells.duplicate()
	cells_after.sort()
	_check(door.turn == (turn_before + 2) % 4 and cells_after == cells_before and door.wall.size() == 2, "where it stands")
	_check(plans.move_thing(actions, who, stool.cell, Vector3i(16, 1, 16), 0) and not plans.thing_at(Vector3i(16, 1, 16)).is_empty()
		and plans.thing_at(Vector3i(14, 1, 16)).is_empty(), "a ghost stool is moved")
	stool = plans.thing_at(Vector3i(16, 1, 16))
	_check(plans.move_thing(actions, who, stool.cell, stool.cell, (stool.turn + 1) % 4)
		and plans.thing_at(stool.cell).turn == (stool.turn + 1) % 4, "and turned a quarter where it stands")
	stool = plans.thing_at(Vector3i(16, 1, 16))
	# On a ghost block: it rests on it, as on the floor that will be built.
	plans.cells[Vector3i(30, 3, 30)] = PLANKS
	_check(plans.put_thing(actions, who, "tools:stool", Vector3i(30, 4, 30)) and plans.thing_at(Vector3i(30, 4, 30)).get("cell") == Vector3i(30, 4, 30),
		"a ghost thing stands on a ghost floor")
	var raised: Dictionary = plans.thing_at(Vector3i(30, 4, 30))
	plans.drop_thing(raised)
	plans.cells.erase(Vector3i(30, 3, 30))
	# Built: the blocks first, then the things, from the bag.
	who.inventory.add(PLANKS, 60)
	who.item = PLANKS
	var things_while_blocks := false
	for i in 60:
		var cells_left := plans.cells.size()
		var things_left := plans.things.size()
		var done := plans.build(actions, who)
		if not done.has("placed"):
			break
		if plans.things.size() < things_left and cells_left > 0:
			things_while_blocks = true
	_check(plans.cells.is_empty() and plans.things.is_empty() and not things_while_blocks,
		"the action button builds the blocks, then the things: %d cells, %d things left" % [plans.cells.size(), plans.things.size()])
	var real_door: Dictionary = placed.at(Vector3i(14, 1, 20))
	_check(not real_door.is_empty() and real_door.item == "tools:door" and real_door.cell == door.cell and real_door.turn == door.turn
		and w.get_cell(14, 1, 20) == Mat.AIR and w.get_cell(14, 3, 20) == Mat.index(PLANKS),
		"the door stands where its ghost was, in the wall built round it")
	_check(real_door.get("cut", {}).size() == 2 and real_door.cut.values().all(func(v: String) -> bool: return v == Mat.IDS[Mat.index(PLANKS)]),
		"remembering the ghost blocks it took the place of as cut, to wall them up when moved: %s" % [real_door.get("cut")])
	_check(placed.at(stool.cell).get("item", "") == "tools:stool" and placed.at(stool.cell).turn == stool.turn
		and who.inventory.count("tools:stool") == 0 and who.inventory.count("tools:door") == 0, "the stool too, as it was turned")
	# A ghost thing with nothing to build it with waits; one where a thing is set down for real goes.
	_check(plans.put_thing(actions, who, "tools:door", Vector3i(20, 1, 12)) == false, "(the bag holds no door now)")
	who.inventory.add("tools:stool", 2)
	plans.put_thing(actions, who, "tools:stool", Vector3i(10, 1, 12))
	var ghost: Dictionary = plans.thing_at(Vector3i(10, 1, 12))
	_check(not ghost.is_empty() and placed.put_at(who, "tools:stool", Vector3i(10, 1, 12), 40) and plans.thing_at(Vector3i(10, 1, 12)).is_empty(),
		"a thing set down for real where a ghost thing stands takes its place")
	plans.put_thing(actions, who, "tools:stool", Vector3i(6, 1, 12))
	_check(plans.clear(actions, who) >= 1 and plans.things.is_empty(), "clearing the blueprint takes the ghost things off")
	plans.put_thing(actions, who, "tools:stool", Vector3i(6, 1, 12))
	who.item = PLANKS
	_check(plans.draw(actions, who, "line", Vector3i(4, 1, 12), Vector3i(8, 1, 12), 1, 1, true) >= 1 and plans.things.is_empty(),
		"and so does an erasing stroke over them")


## A note hung by the blueprint has its back to the wall it goes to, wherever the one setting it stands: it hung in the air
## when set from the side. A ghost wall is a wall too, and so is the one a note is moved to.
func _test_ghost_hung() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	for y in range(1, 4):
		w.set_cell(20, y, 20, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.inventory.add("tools:note", 3)
	# South of the post, set from the east: turned to the one setting it, its back would be to the air in the west.
	who.position = Vector3(24.5, 1.0, 22.5) * WorldData.CELL
	var south := Vector3i(20, 1, 21)
	_check(plans.put_thing(actions, who, "tools:note", south, -1, false, 2) and plans.thing_at(south).get("turn") == 0,
		"a ghost note hangs on the post, set from the side: %s" % [plans.thing_at(south)])
	# Moved round to the post's east side, asked to keep its turn; turned there, it stays on its wall.
	var east := Vector3i(21, 1, 20)
	_check(plans.move_thing(actions, who, south, east, 0) and plans.thing_at(east).get("turn") == 3
		and not plans.move_thing(actions, who, east, east, 0), "moved to another side it hangs there: %s" % [plans.thing_at(east)])
	# On a ghost wall, a post built farther on its other side.
	who.item = PLANKS
	plans.draw(actions, who, "line", Vector3i(26, 1, 24), Vector3i(27, 1, 24), 1)
	var by_ghost := Vector3i(27, 1, 25)
	_check(plans.put_thing(actions, who, "tools:note", by_ghost, -1, false, 2) and plans.thing_at(by_ghost).get("turn") == 0,
		"a ghost note hangs on a ghost wall: %s" % [plans.thing_at(by_ghost)])
	# One of a save made before, its back to the air: built, it hangs on the wall there is.
	plans.add_thing("tools:note", Vector3i(19, 1, 20), 0, [Vector3i(19, 1, 20)])
	who.inventory.add(PLANKS, 4)
	for i in 12:
		plans.build(actions, who)
	_check(plans.things.is_empty() and placed.at(east).get("turn") == 3 and placed.at(by_ghost).get("turn") == 0
		and placed.at(Vector3i(19, 1, 20)).get("turn") == 1,
		"built, they hang so: %s" % [placed.things.map(func(e: Dictionary) -> Array: return [e.cell, e.turn])])


## A campfire set down by the blueprint as every other thing (user 2026-11-27): its ghost is
## set, moved and taken off; it cooks nothing and does not burn until built from the bag.
## A room drawn with the door flag (Plans.room_door): the smallest door of the bag in the
## middle of the wall on the player's side, nothing without a door or with walls too low.
func _test_room_door() -> void:
	var w := _flat()
	var placed := _placed(w)
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.item = PLANKS
	# The player stands south of a room from x 10..16, z 10..15.
	who.position = Vector3(13.5, 1.0, 19.5) * WorldData.CELL
	plans.draw(actions, who, "cube", Vector3i(10, 1, 10), Vector3i(16, 1, 15), 5)
	_check(not plans.room_door(actions, who, Vector3i(10, 1, 10), Vector3i(16, 1, 15), 5) and plans.things.is_empty(),
		"no door in the bag: the room stays as drawn")
	who.inventory.add("tools:door_2x2", 1)
	who.inventory.add("tools:door", 1)
	_check(plans.room_door(actions, who, Vector3i(10, 1, 10), Vector3i(16, 1, 15), 5) and plans.things.size() == 1,
		"with doors in the bag the room gets a ghost door")
	var door: Dictionary = plans.things[0]
	_check(door.item == "tools:door" and door.cells.has(Vector3i(13, 2, 15)) and door.cells.has(Vector3i(13, 3, 15))
		and door.turn % 2 == 0 and not plans.cells.has(Vector3i(13, 2, 15)) and plans.cells.has(Vector3i(13, 4, 15)),
		"the smallest door, in the middle of the south wall, on the floor, the blocks over it kept: %s" % [door])
	_check(who.inventory.count("tools:door") == 1, "nothing leaves the bag")
	# The player inside, nearest the west wall of another room: the door goes there.
	plans.draw(actions, who, "cube", Vector3i(24, 1, 10), Vector3i(30, 1, 16), 4)
	who.position = Vector3(25.5, 2.0, 13.5) * WorldData.CELL
	_check(plans.room_door(actions, who, Vector3i(24, 1, 10), Vector3i(30, 1, 16), 4) and plans.things.size() == 2,
		"(a door in the second room)")
	var west: Dictionary = plans.things[1]
	_check(west.cells.has(Vector3i(24, 2, 13)) and west.turn % 2 == 1, "from inside, in the nearest wall: %s" % [west])
	# Walls one level high (a room of 3) take no door two high; a wall two cells long none.
	who.position = Vector3(13.5, 1.0, 30.5) * WorldData.CELL
	plans.draw(actions, who, "cube", Vector3i(10, 1, 22), Vector3i(16, 1, 26), 3)
	plans.draw(actions, who, "cube", Vector3i(20, 1, 22), Vector3i(21, 1, 26), 5)
	_check(not plans.room_door(actions, who, Vector3i(10, 1, 22), Vector3i(16, 1, 26), 3)
		and not plans.room_door(actions, who, Vector3i(20, 1, 22), Vector3i(21, 1, 26), 5) and plans.things.size() == 2,
		"no door where the walls are too low or too short")


## The eraser by the build mode's tab (Plans.ONLY_BLOCKS, ONLY_THINGS, and the tab; the user's
## asks, 2026-12-10, 2026-12-20): «blocks» takes off only the ghost blocks, a things' tab only
## the ghost things of that tab.
func _test_erase_apart() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(14.5, 1.0, 14.5) * WorldData.CELL
	who.inventory.add("tools:stool", 1)
	who.item = PLANKS
	plans.put_thing(actions, who, "tools:stool", Vector3i(16, 1, 16))
	plans.draw(actions, who, "line", Vector3i(10, 1, 16), Vector3i(13, 1, 16), 1)
	_check(plans.things.size() == 1 and plans.cells.size() == 4, "(a ghost stool beside a ghost row of planks)")
	var a := Vector3i(10, 1, 16)
	var b := Vector3i(16, 1, 16)
	_check(plans.draw(actions, who, "line", a, b, 1, 1, true, 0, false, false, Plans.ONLY_BLOCKS) == 4
		and plans.cells.is_empty() and plans.things.size() == 1, "a block in the hand erases the ghost blocks, the thing stays")
	plans.draw(actions, who, "line", Vector3i(10, 1, 16), Vector3i(13, 1, 16), 1)
	_check(plans.draw(actions, who, "line", a, b, 1, 1, true, 0, false, false, Plans.ONLY_THINGS) == 1
		and plans.cells.size() == 4 and plans.things.is_empty(), "a thing in the hand erases the ghost thing, the blocks stay")
	plans.put_thing(actions, who, "tools:stool", Vector3i(16, 1, 16))
	_check(plans.draw(actions, who, "line", a, b, 1, 1, true, 0, false, false, Plans.ONLY_THINGS, "decor") == 0
		and plans.things.size() == 1, "under another tab (decor) the ghost stool stays")
	_check(plans.draw(actions, who, "line", a, b, 1, 1, true, 0, false, false, Plans.ONLY_THINGS, "furniture") == 1
		and plans.things.is_empty() and plans.cells.size() == 4, "under its own tab (furniture) it goes, the blocks stay")
	_check(Plans.tab_of(PLANKS) == "blocks" and Plans.tab_of("tools:fence") == "building" and Plans.in_tab("tools:fence", "")
		and not Plans.in_tab("tools:fence", "furniture"), "a fence is under «building»; no tab takes any thing")
	_check(Plans.is_fence("tools:fence") and Plans.erases(Plans.ONLY_THINGS, "tools:fence")
		and Plans.erases(Plans.ONLY_BLOCKS, PLANKS) and not Plans.erases(Plans.ONLY_THINGS, PLANKS),
		"a fence's ghost is a thing's, a block's a block's")


func _test_ghost_campfire() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(14.5, 1.0, 14.5) * WorldData.CELL
	who.inventory.add(Placed.CAMPFIRE, 1)
	_check(plans.put_thing(actions, who, Placed.CAMPFIRE, Vector3i(16, 1, 14)) and plans.things.size() == 1
		and placed.things.is_empty() and who.inventory.count(Placed.CAMPFIRE) == 1,
		"a ghost campfire goes into the blueprint: nothing is set down, nothing leaves the bag")
	var fire: Dictionary = plans.things[0]
	var at := (Vector3(fire.cell) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	_check(placed.stations_near(at, 3.0 * WorldData.CELL).is_empty() and not placed.burns(at),
		"a ghost campfire lets nothing be made at it and does not burn")
	_check(plans.move_thing(actions, who, fire.cell, Vector3i(12, 1, 14), 0) and not plans.thing_at(Vector3i(12, 1, 14)).is_empty()
		and plans.thing_at(Vector3i(16, 1, 14)).is_empty(), "a ghost campfire is moved")
	_check(plans.erase_thing(actions, who, Vector3i(12, 1, 14)) and plans.things.is_empty(), "and taken off")
	plans.put_thing(actions, who, Placed.CAMPFIRE, Vector3i(16, 1, 14))
	fire = plans.things[0]
	for i in 4:
		if not plans.build(actions, who).has("placed"):
			break
	var real: Dictionary = placed.at(fire.cell)
	_check(plans.things.is_empty() and real.get("item", "") == Placed.CAMPFIRE and who.inventory.count(Placed.CAMPFIRE) == 0
		and placed.stations_near(at, 3.0 * WorldData.CELL).has(Placed.CAMPFIRE) == bool(real.get("lit", false)),
		"built from the bag, it stands where its ghost was, a station once it burns: %s" % [real])


## Undo and redo of the blueprint (PlanHistory; the user's picks of 2026-11-26, 1А 2А).
func _test_undo() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(14.5, 1.0, 14.5) * WorldData.CELL
	who.item = PLANKS
	var h := PlanHistory.new(plans)
	var step := func(work: Callable) -> Variant:
		h.begin()
		var out: Variant = work.call()
		h.end()
		return out
	_check(h.undo(actions, who) == 0 and h.redo(actions, who) == 0, "nothing to undo or redo at first")
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(10, 1, 20), Vector3i(14, 1, 20), 2))
	_check(plans.cells.size() == 10 and h.undos.size() == 1, "a wall drawn is one step")
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(30, 1, 20), Vector3i(30, 1, 20), 1, 1, true))
	_check(h.undos.size() == 1, "a request that changed nothing is no step")
	_check(h.undo(actions, who) == 10 and plans.cells.is_empty() and h.redos.size() == 1, "undone: its ghost goes")
	_check(h.redo(actions, who) == 10 and plans.cells.size() == 10 and h.undos.size() == 1 and h.redos.is_empty(),
		"redone: it comes back")
	# Erasing part of it, undone, brings that part back.
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(10, 1, 20), Vector3i(11, 1, 20), 2, 1, true))
	_check(plans.cells.size() == 6, "(part erased)")
	_check(h.undo(actions, who) == 4 and plans.cells.size() == 10, "an erase undone puts the ghost back")
	_check(h.redo(actions, who) == 4 and plans.cells.size() == 6, "and redone takes it off again")
	h.undo(actions, who)
	# A cell built meanwhile (gone from the blueprint) and one drawn over by someone else stay.
	plans.erase(actions, who, [Vector3i(14, 1, 20)])
	w.set_cell(14, 1, 20, Mat.index(Items.get_item(PLANKS).place))
	plans.cells[Vector3i(14, 2, 20)] = "materials:cobblestone"
	_check(h.undo(actions, who) == 8 and plans.cells.size() == 1 and plans.cells.get(Vector3i(14, 2, 20)) == "materials:cobblestone",
		"undo leaves a cell built meanwhile and one changed since: %s" % [plans.cells])
	plans.cells.clear()
	plans.forms.clear()
	_check(h.redo(actions, who) == 9 and plans.cells.size() == 9, "redo puts back what is still as it was undone, not a ghost on the block built")
	# A new step lets the undone ones go.
	h.undo(actions, who)
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(10, 1, 22), Vector3i(12, 1, 22), 1))
	_check(h.redos.is_empty(), "a new step lets the steps undone go")
	# At most MAX steps.
	for i in PlanHistory.MAX + 5:
		var x := 2 + i % 30
		var z := 2 + 2 * (i / 30)
		step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(x, 1, z), Vector3i(x, 1, z), 1))
	_check(h.undos.size() == PlanHistory.MAX, "at most %d steps are kept: %d" % [PlanHistory.MAX, h.undos.size()])
	h.undos.clear()
	plans.cells.clear()
	plans.forms.clear()
	# A slope turned, undone.
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(20, 1, 10), Vector3i(20, 1, 10), 1, 1, false,
		WorldData.FORM_RAMP))
	var slope := Vector3i(20, 1, 10)
	var form0: int = plans.forms.get(slope, 0)
	step.call(func() -> int: return plans.turn_form(actions, who, slope))
	_check(form0 != 0 and plans.forms[slope] != form0, "(a slope drawn and turned)")
	_check(h.undo(actions, who) == 1 and plans.forms[slope] == form0, "a slope's turn is undone")
	_check(h.redo(actions, who) == 1 and plans.forms[slope] != form0, "and redone")
	# Ghost things: a door set into a ghost wall, moved, taken off; «clear».
	who.inventory.add("tools:door", 1)
	who.inventory.add("tools:stool", 1)
	step.call(func() -> int: return plans.draw(actions, who, "line", Vector3i(8, 1, 30), Vector3i(20, 1, 30), 3))
	var wall: Dictionary = plans.cells.duplicate()
	step.call(func() -> bool: return plans.put_thing(actions, who, "tools:door", Vector3i(12, 1, 30), -1, false, 0))
	var door: Dictionary = plans.thing_at(Vector3i(12, 1, 30))
	_check(not door.is_empty() and not plans.cells.has(Vector3i(12, 1, 30)), "(a ghost door in the ghost wall)")
	_check(h.undo(actions, who) == 3 and plans.things.is_empty() and plans.cells == wall, "a ghost door undone: the wall is whole again")
	_check(h.redo(actions, who) == 3 and plans.things.size() == 1 and not plans.cells.has(Vector3i(12, 1, 30))
		and plans.thing_at(Vector3i(12, 2, 30)).wall.size() == 2, "redone: it is back in the wall, its wall kept")
	door = plans.thing_at(Vector3i(12, 1, 30))
	step.call(func() -> bool: return plans.move_thing(actions, who, door.cell, Vector3i(15, 1, 30), door.turn, 0))
	_check(not plans.thing_at(Vector3i(15, 1, 30)).is_empty() and plans.cells.has(Vector3i(12, 1, 30)), "(moved along the wall)")
	_check(h.undo(actions, who) > 0 and not plans.thing_at(Vector3i(12, 1, 30)).is_empty() and plans.thing_at(Vector3i(15, 1, 30)).is_empty()
		and plans.cells.has(Vector3i(15, 1, 30)) and not plans.cells.has(Vector3i(12, 1, 30)), "a move undone puts it back where it was")
	step.call(func() -> bool: return plans.put_thing(actions, who, "tools:stool", Vector3i(14, 1, 16)))
	var cells_before: Dictionary = plans.cells.duplicate()
	var things_before := plans.things.map(func(t: Dictionary) -> String: return str([t.item, t.cell, t.turn]))
	step.call(func() -> int: return plans.clear(actions, who))
	_check(plans.cells.is_empty() and plans.things.is_empty(), "(cleared)")
	h.undo(actions, who)
	var things_after := plans.things.map(func(t: Dictionary) -> String: return str([t.item, t.cell, t.turn]))
	things_before.sort()
	things_after.sort()
	_check(plans.things.size() == 2 and things_after == things_before and plans.cells == cells_before,
		"«clear» undone brings every ghost back")
	# Out of reach: the step stays, the player is told.
	who.position = Vector3(14.5, 1.0, 400.5) * WorldData.CELL
	var steps := h.redos.size()
	_check(h.redo(actions, who) == -1 and h.redos.size() == steps and who.said.any(func(s: String) -> bool: return s.contains("closer")),
		"a step far off is not done; it waits, and the player is told")


## A roof over a rectangle (Plans.roof, backlog 2з item 6): a shed, a gable, a hipped roof of
## ramps rising a level a cell, its gable ends walled in; drawn on walls and built.
func _test_roofs() -> void:
	var ramp := WorldData.FORM_RAMP
	var a := Vector3i(0, 5, 0)
	# A gable over 5 × 3 rising along z (side south): two rows of ramps, a ridge of cubes flush with their tops.
	var gable := Plans.roof(a, Vector3i(4, 5, 2), Plans.ROOF_GABLE | 2 << 2)
	_check(gable.get(Vector3i(2, 5, 0)) == ramp | 2 << 2 and gable.get(Vector3i(2, 5, 2)) == ramp | 0 << 2
		and gable.get(Vector3i(2, 5, 1)) == 0 and not gable.has(Vector3i(2, 6, 1)),
		"a gable's slopes rise from both edges to a ridge: %s" % [gable])
	_check(gable.get(Vector3i(0, 5, 1)) == 0 and gable.get(Vector3i(4, 5, 1)) == 0 and gable.size() == 15,
		"and its gable ends are walled in under the ridge: %d cells" % gable.size())
	# Even across: two ramps meet at the ridge.
	var even := Plans.roof(a, Vector3i(3, 5, 3), Plans.ROOF_GABLE | 1 << 2)
	_check(even.get(Vector3i(1, 6, 1)) == ramp | 1 << 2 and even.get(Vector3i(2, 6, 1)) == ramp | 3 << 2,
		"over an even width two ramps meet at the ridge")
	# A shed over 3 × 3 rising east: its high edge walled down to the level drawn on.
	var shed := Plans.roof(a, Vector3i(2, 5, 2), Plans.ROOF_SHED | 1 << 2)
	_check(shed.get(Vector3i(0, 5, 1)) == ramp | 1 << 2 and shed.get(Vector3i(2, 7, 1)) == ramp | 1 << 2
		and shed.get(Vector3i(2, 5, 1)) == 0 and shed.get(Vector3i(2, 6, 1)) == 0,
		"a shed rises across to its high edge, walled under it")
	# A hipped roof over 5 × 5: hip corners on the diagonals, its top a cube flush with the ramps.
	var hip := Plans.roof(a, Vector3i(4, 5, 4), Plans.ROOF_HIP)
	_check(hip.get(Vector3i(0, 5, 0)) == WorldData.FORM_HIP | 1 << 2 and hip.get(Vector3i(4, 5, 0)) == WorldData.FORM_HIP | 2 << 2
		and hip.get(Vector3i(4, 5, 4)) == WorldData.FORM_HIP | 3 << 2 and hip.get(Vector3i(0, 5, 4)) == WorldData.FORM_HIP | 0 << 2
		and hip.get(Vector3i(2, 5, 0)) == ramp | 2 << 2 and hip.get(Vector3i(0, 5, 2)) == ramp | 1 << 2
		and hip.get(Vector3i(2, 6, 2)) == 0 and not hip.has(Vector3i(2, 7, 2)) and hip.size() == 25,
		"a hipped roof rises from all four edges, hip corners on its diagonals: %s" % [hip])
	# Over 7 × 5 its ridge is flat to its ends, flush with the slopes, none rising past it.
	var long_hip := Plans.roof(a, Vector3i(6, 5, 4), Plans.ROOF_HIP)
	_check(long_hip.get(Vector3i(2, 6, 2)) == 0 and long_hip.get(Vector3i(3, 6, 2)) == 0 and long_hip.get(Vector3i(4, 6, 2)) == 0
		and long_hip.get(Vector3i(1, 6, 2)) == ramp | 1 << 2 and long_hip.get(Vector3i(5, 6, 2)) == ramp | 3 << 2
		and long_hip.keys().all(func(c: Vector3i) -> bool: return c.y <= 6),
		"a long hipped roof's ridge is flat and flush: %s" % [long_hip])
	# A hip corner is the lower of its two slopes.
	var corner := WorldData.FORM_HIP
	_check(is_equal_approx(WorldData.form_top(corner, 0.9, 0.9, 0.1, 0.1), 0.9)
		and is_equal_approx(WorldData.form_top(corner, 0.2, 0.2, 0.1, 0.1), 0.2)
		and is_equal_approx(WorldData.form_top(corner, 0.9, 0.9, 0.7, 0.7), 0.3),
		"a hip corner rises to its north-east corner")
	_check(Plans.too_big("roof", a, Vector3i(30, 5, 30), 1, 1, Plans.ROOF_GABLE) and not Plans.too_big("roof", a,
		Vector3i(9, 5, 7), 1, 1, Plans.ROOF_HIP), "a roof over too wide a rectangle is too big")
	# Drawn on four walls and built.
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	for x in range(10, 15):
		for z in range(10, 13):
			if x == 10 or x == 14 or z == 10 or z == 12:
				for y in range(2, 5):
					w.set_cell(x, y, z, Mat.index("materials:planks"))
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := Who.new()
	who.position = Vector3(12.5, 2.0, 15.5) * WorldData.CELL
	who.item = PLANKS
	who.inventory.add(PLANKS, 40)
	var drawn := plans.draw(actions, who, "roof", Vector3i(10, 5, 10), Vector3i(14, 5, 12), 1, 1, false,
		Plans.ROOF_GABLE | 2 << 2, true)
	_check(drawn == 15 and plans.form_at(Vector3i(12, 5, 10)) == ramp | 2 << 2 and plans.cells.get(Vector3i(12, 5, 11)) == PLANKS,
		"a roof is drawn on the walls whole, nothing levelled: %d" % drawn)
	who.position = Vector3(12.5, 5.0, 14.5) * WorldData.CELL
	for i in 40:
		actions.act_in_front(who, 2)
	_check(plans.cells.is_empty() and w.form_at(12, 5, 10) == ramp | 2 << 2 and w.form_at(12, 5, 12) == ramp
		and w.get_cell(12, 5, 11) == Mat.index("materials:planks"), "and built so: %d ghost cells left" % plans.cells.size())


## A roof of each kind drawn over walls, with and without eaves, is built to its last block by the action button: each
## ring of a hipped one touches the ring under it, and eaves the wall's top, along an edge alone. By hand a block goes
## only where a face of it touches something solid.
func _test_roofs_built() -> void:
	var left: Array = []
	for size: Vector2i in [Vector2i(4, 4), Vector2i(5, 5), Vector2i(7, 5), Vector2i(7, 6)]:
		for kind: int in [Plans.ROOF_SHED | 1 << 2, Plans.ROOF_GABLE | 2 << 2, Plans.ROOF_HIP]:
			for eaves in 2:
				var w := _flat(16)
				for x in size.x:
					for z in size.y:
						if x in [0, size.x - 1] or z in [0, size.y - 1]:
							for y in range(1, 4):
								w.set_cell(4 + x, y, 4 + z, Mat.index(PLANKS))
				var rules := Rules.new()
				rules.free_build = true
				var actions := WorldActions.new(w, {"season": 1, "day": 0}, rules)
				var plans := Plans.new()
				actions.plans = plans
				var who := Who.new()
				who.position = Vector3(4.0 + size.x / 2.0, 4.0, 4.0 + size.y / 2.0) * WorldData.CELL
				who.item = PLANKS
				var drawn := plans.draw(actions, who, "roof", Vector3i(4 - eaves, 4, 4 - eaves),
					Vector3i(3 + size.x + eaves, 4, 3 + size.y + eaves), 1, 1, false, kind, true)
				for k in drawn:
					plans.build(actions, who)
				if drawn == 0 or not plans.cells.is_empty():
					left.append("%s over %s, eaves %d: %d of %d" % [kind & 3, size, eaves, plans.cells.size(), drawn])
	_check(left.is_empty(), "a roof of every kind is built whole: %s left" % [left])
	var bare := _flat(16)
	bare.set_cell(8, 1, 8, Mat.STONE)
	bare.set_cell(8, 2, 8, Mat.STONE)
	var hands := WorldActions.new(bare, {"season": 1, "day": 0}, Rules.new())
	var one := Who.new()
	one.position = Vector3(8.5, 1.0, 10.5) * WorldData.CELL
	one.item = PLANKS
	one.inventory.add(PLANKS, 9)
	_check(not hands.can_place(one, Vector3i(9, 3, 8), 40) and hands.place_at(one, Vector3i(9, 3, 8), Vector3i.UP, 40).is_empty()
		and hands.can_place(one, Vector3i(8, 3, 8), 40), "by hand a block touching another along an edge alone is not placed")
	_check(hands.can_put(one, Vector3i(9, 3, 8), 40, true) and not hands.can_put(one, Vector3i(9, 3, 9), 40, true),
		"the blueprint's is, one touching a corner alone is not")


## The copy of a building (Plans.capture, turned, pack, read_copy, paste; backlog 2з item 7): what players built in
## a box and the ghost over it taken with their forms and the things in it, turned a quarter, sent as a request's
## args and laid elsewhere as a ghost; the natural ground is not taken.
func _test_copy() -> void:
	var w := WorldData.new(40, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
			w.set_natural(x, 0, z, true)
			w.set_natural(x, 1, z, true)
	var planks := Mat.index("materials:planks")
	# A hut 3 × 2 of planks two high, a ramp rising north on its north-west corner, a ghost block on top.
	for x in range(10, 13):
		for z in range(10, 12):
			for y in range(2, 4):
				w.set_cell(x, y, z, planks)
	w.set_cell(10, 4, 10, planks)
	w.set_form(10, 4, 10, WorldData.FORM_RAMP | 0 << 2)
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var plans := Plans.new()
	placed.plans = plans
	plans.cells[Vector3i(12, 4, 11)] = "materials:brick"
	placed.put("tools:chest", Vector3i(14, 2, 10), {"turn": 1})
	var got := Plans.capture(w, placed, plans, Vector3i(9, 1, 9), Vector3i(15, 1, 12))
	_check(got.get("blocks", []).size() == 14 and got.things.size() == 1 and got.size == Vector3i(6, 3, 2),
		"the blocks built, the ghost and the chest are taken, not the ground: %s" % [got.get("size")])
	_check(got.blocks.any(func(e: Array) -> bool: return e[0] == Vector3i(0, 2, 0) and e[2] == WorldData.FORM_RAMP)
		and got.blocks.any(func(e: Array) -> bool: return e[0] == Vector3i(2, 2, 1) and e[1] == "materials:brick"),
		"with the forms and the ghost blocks")
	_check(Plans.capture(w, placed, plans, Vector3i(30, 1, 30), Vector3i(33, 1, 33)).is_empty(), "an empty box takes nothing")
	_check(Plans.capture(w, placed, plans, Vector3i(0, 1, 0), Vector3i(60, 1, 2)).get("big", false), "too wide a box is too big")
	# Turned a quarter clockwise: x across becomes z, a slope rising north rises east.
	var turned := Plans.turned(got, 1, placed)
	_check(turned.size == Vector3i(2, 3, 6) and turned.blocks.any(func(e: Array) -> bool:
		return e[0] == Vector3i(1, 2, 0) and e[2] == WorldData.FORM_RAMP | 1 << 2), "turned, the slopes turn with it")
	_check(Plans.turned(Plans.turned(turned, 3, placed), 0, placed).blocks.has([Vector3i(0, 2, 0), "materials:planks",
		WorldData.FORM_RAMP]), "and four quarters bring it back")
	# Mirrored east for west: the ramp in the west corner goes east, still rising north; twice, as it was.
	var mirror := Plans.mirrored(got, placed)
	_check(mirror.blocks.has([Vector3i(5, 2, 0), "materials:planks", WorldData.FORM_RAMP])
		and Plans.mirrored(mirror, placed).blocks.has([Vector3i(0, 2, 0), "materials:planks", WorldData.FORM_RAMP])
		and mirror.things[0][1] == Vector3i(0, 0, 0) and mirror.things[0][2] == 3, "mirrored, the slopes and things with it: %s" % [mirror.things])
	var east := WorldData.FORM_RAMP | 1 << 2
	var hip := WorldData.FORM_HIP | 1 << 2
	var one := {"blocks": [[Vector3i.ZERO, PLANKS, east], [Vector3i(1, 0, 0), PLANKS, hip]], "things": [], "size": Vector3i(2, 1, 1)}
	var m: Array = Plans.mirrored(one, placed).blocks
	_check(m.has([Vector3i(1, 0, 0), PLANKS, WorldData.FORM_RAMP | 3 << 2]) and m.has([Vector3i.ZERO, PLANKS, WorldData.FORM_HIP | 2 << 2]),
		"a slope rising east rises west, a hip rising east and south rises south and west: %s" % [m])
	_check(Plans.copy_from_plain(JSON.parse_string(JSON.stringify(Plans.copy_to_plain(got)))).blocks == got.blocks,
		"kept as plain data it reads back the same")
	# Sent and laid elsewhere.
	var packed := Plans.pack(got)
	var copy := Plans.read_copy(packed[0], packed[1], packed[2], placed)
	_check(copy.blocks.size() == 14 and copy.things.size() == 1, "the request's args read back")
	_check(Plans.read_copy(PackedStringArray(["materials:planks"]), PackedInt32Array([0, 0, 0, 0, 99]), [], placed).is_empty()
		and Plans.read_copy(PackedStringArray(["tools:chest"]), PackedInt32Array([0, 0, 0, 0, 0]), [], placed).is_empty()
		and Plans.read_copy(PackedStringArray(["materials:planks"]), PackedInt32Array([0, 0, 900, 0, 0]), [], placed).is_empty()
		and Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:torch", Vector3i.ZERO, 0, 9]], placed).is_empty(),
		"a form, an item, an offset, a thing that is no block or ghost thing or a light hung no way is refused")
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(25.5, 2.0, 25.5) * WorldData.CELL
	var laid := plans.paste(actions, who, Vector3i(30, 2, 30), copy)
	_check(laid == 15 and plans.cells.get(Vector3i(30, 4, 30)) == PLANKS and plans.form_at(Vector3i(30, 4, 30)) == WorldData.FORM_RAMP
		and plans.cells.get(Vector3i(32, 4, 31)) == "materials:brick" and plans.things.size() == 1
		and plans.things[0].cell == Vector3i(34, 2, 30) and plans.things[0].turn == 1, "laid as a ghost, forms and the chest: %d" % laid)
	_check(plans.paste(actions, who, Vector3i(30, 2, 30), copy) == 0, "laid again on itself, nothing more goes")
	who.position = Vector3(1.5, 2.0, 60.5) * WorldData.CELL
	_check(plans.paste(actions, who, Vector3i(60, 2, 1), copy) == 0, "nor out of reach")


## A house with a double window set from outside in each wall and a wide door (a thing wider than deep stands on the
## east or the south side of its square in two of its turns, so its north-west cell lies outside the walls): copied, it
## is laid whole turned any way and mirrored, each opening in its gap of the wall, and built so.
func _test_copy_openings() -> void:
	var w := _flat(64)
	var placed := _placed(w)
	var low := Vector3i(10, 1, 10)
	var size := Vector3i(9, 4, 7)
	for x in size.x:
		for z in size.z:
			for y in size.y:
				if x in [0, size.x - 1] or z in [0, size.z - 1]:
					w.set_cell(low.x + x, low.y + y, low.z + z, Mat.index(PLANKS))
	# Each as one standing outside sets it: [item, the corner of its cells, its turn].
	for o: Array in [["tools:window_2x2", Vector3i(5, 1, 0), 2], ["tools:window_2x2", Vector3i(8, 1, 3), 3],
			["tools:window_3x2", Vector3i(2, 1, 6), 0], ["tools:window_2x2", Vector3i(0, 1, 2), 1], ["tools:door_2x3", Vector3i(2, 0, 0), 2]]:
		var probe: Array = placed.volume_of(o[0], Vector3i.ZERO, o[2])
		var cell: Vector3i = low + o[1] - probe.min()
		for c: Vector3i in placed.volume_of(o[0], cell, o[2]):
			w.set_cell(c.x, c.y, c.z, Mat.AIR)
		# The door stands open: it is copied as it stands shut.
		placed.put(o[0], cell, {"turn": o[2], "open": o[0] == "tools:door_2x3"})
	var got := Plans.capture(w, placed, null, low - Vector3i(1, 1, 1), low + Vector3i(size.x, -1, size.z))
	_check(got.size == size and got.things.size() == 5, "the house is taken with its four windows and its open door: %s, %d things"
		% [got.get("size"), got.get("things", []).size()])
	var wrong: Array = []
	for mirror in [false, true]:
		for turns in 4:
			var copy := Plans.turned(Plans.mirrored(got, placed) if mirror else got, turns, placed)
			var packed := Plans.pack(copy)
			var laid := Plans.read_copy(packed[0], packed[1], packed[2], placed)
			var name := "%s%d" % ["mirrored " if mirror else "", turns * 90]
			if laid.is_empty():
				wrong.append("%s: refused" % name)
				continue
			# Laid as a ghost on clear ground, then its walls built and its openings set from the bag.
			var lw := _flat(64)
			var lp := _placed(lw)
			var plans := Plans.new()
			lp.plans = plans
			var actions := WorldActions.new(lw, {"season": 1, "day": 0}, Rules.new())
			actions.plans = plans
			var who := Builder.new()
			who.placed = lp
			who.position = Vector3(5.5, 1.0, 5.5) * WorldData.CELL
			var at := Vector3i(20, 1, 20)
			var count := plans.paste(actions, who, at, laid)
			if count != got.blocks.size() + 5 or plans.things.size() != 5:
				wrong.append("%s: %d of %d laid" % [name, count, got.blocks.size() + 5])
				continue
			var top: Vector3i = copy.size
			for t: Dictionary in plans.things:
				for c: Vector3i in t.cells:
					var o := c - at
					if not (o.x in [0, top.x - 1] or o.z in [0, top.z - 1]) or o != o.clamp(Vector3i.ZERO, top - Vector3i.ONE) \
							or plans.cells.has(c):
						wrong.append("%s: %s out of its gap at %s" % [name, t.item, o])
			for c: Vector3i in plans.cells:
				lw.set_cell(c.x, c.y, c.z, Mat.index(plans.cells[c]))
			for t: Dictionary in plans.things:
				who.inventory.add(t.item, 1)
				if lp.put_ghost(who, t) != 1:
					wrong.append("%s: %s is not built" % [name, t.item])
	_check(wrong.is_empty(), "turned any way and mirrored it is laid whole and built: %s" % [wrong])


## A copy of a floor that lies in the ground, in place of its top, goes into the ground again however big the floor is
## (its inner cells have no ground beside them), of one on the ground onto it. What no one sets down (a drum lying in the
## demo world) is left out, or the server would refuse the whole copy.
func _test_copy_sunk() -> void:
	for level in [SOIL, SOIL + 1]:
		var w := _soil(24)
		for x in range(6, 18):
			for z in range(6, 14):
				w.set_cell(x, level, z, Mat.index(PLANKS))
		var placed := _placed(w)
		placed.put("tools:drum", Vector3i(8, level + 1, 8))
		placed.put("tools:chest", Vector3i(12, level + 1, 8))
		var got := Plans.capture(w, placed, null, Vector3i(5, SOIL, 5), Vector3i(18, SOIL, 14))
		var packed := Plans.pack(got)
		_check(got.blocks.size() == 96 and got.sunk == SOIL + 1 - level and got.things.map(func(t: Array) -> String: return t[0]) == ["tools:chest"]
			and not Plans.read_copy(packed[0], packed[1], packed[2], placed).is_empty(),
			"a floor %s copied: %d levels in the ground, things %s" % ["in the ground" if level == SOIL else "on it", got.sunk, got.things])


## Houses of the demo world copied as a player does, the box drawn round their eaves: each goes into the ground as it
## stood and is built to its last block and thing, its stairs (a thing no one can make until 2026-12-22) blocks climbed.
func _test_copy_of_demo() -> void:
	var gen = load("res://src/shared/world/demo_world.gd").new(WorldStore.DEMO_SEED, 48, {})
	var w: WorldData = gen.world
	var things: Array = gen.plan_things()
	var wrong: Array = []
	for use: String in ["home", "inn", "bell_tower"]:
		var h: Dictionary = gen.parts.filter(func(p: Dictionary) -> bool: return p.get("use", "") == use and p.storeys > 1)[0]
		var box: Rect2i = h.box
		gen.generate_area(WorldData.chunk_key(box.position.x, box.position.y), WorldData.chunk_key(box.end.x, box.end.y) + Vector2i.ONE)
		var placed := _placed(w)
		for t: Array in things:
			if box.has_point(Vector2i(t[1].x, t[1].z)):
				placed.put_plan(t)
		var level: int = gen.ground_at(box.get_center().x, box.get_center().y)
		var got := Plans.capture(w, placed, null, Vector3i(box.position.x, level, box.position.y),
			Vector3i(box.end.x - 1, level, box.end.y - 1))
		var packed := Plans.pack(got)
		var copy := Plans.read_copy(packed[0], packed[1], packed[2], placed)
		if copy.is_empty():
			wrong.append("%s refused" % use)
			continue
		var laid := _setting(_soil(maxi(got.size.x, got.size.z) + 20))
		laid.plans.paste(laid.actions, laid.who, Vector3i(10, SOIL + 1 - int(got.sunk), 10), copy, true, int(got.sunk))
		var steps := {}
		for c: Vector3i in laid.plans.cells:
			if laid.plans.form_at(c) & 3 == WorldData.FORM_STAIRS:
				steps[c] = laid.plans.form_at(c) >> 2 & 3
		var left := _build_out(laid)
		if got.sunk != 1 or not left.is_empty() or steps.is_empty() or not laid.who.said.is_empty():
			wrong.append("%s: %d levels in the ground, %d steps, left %s, said %s" % [use, got.sunk, steps.size(), left, laid.who.said])
		wrong.append_array(_unclimbed(laid.world, steps).map(func(f: String) -> String: return "%s: no way up its %s" % [use, f]))
	_check(wrong.is_empty(), "houses copied from the demo world are laid as they stood and built to the end: %s" % [wrong])


## Whatever a copy takes the server reads back (Plans.read_copy): every thing that can be set down, by itself, set any
## way round, the copy turned any way and mirrored, its cells where the copy says.
func _test_copy_reads_back() -> void:
	var w := _flat(8)
	var placed := _placed(w)
	var wrong := {}
	for id: String in Items.IDS:
		if Items.get_item(id).get("prop", "none") == "none" or Plans.is_fence(id):
			continue
		for turn in 4:
			var cells: Array = placed.cells_of({"item": id, "cell": Vector3i.ZERO, "turn": turn})
			var low: Vector3i = cells.min()
			for c: Vector3i in cells:
				low = low.min(c)
			var top := Vector3i.ZERO
			for c: Vector3i in cells:
				top = top.max(c - low)
			var one := {"blocks": [], "things": [[id, -low, turn, cells.map(func(c: Vector3i) -> Vector3i: return c - low)]],
				"size": top + Vector3i.ONE, "sunk": 0}
			for k in 8:
				var copy := Plans.turned(Plans.mirrored(one, placed) if k >= 4 else one, k % 4, placed)
				var packed := Plans.pack(copy)
				var back := Plans.read_copy(packed[0], packed[1], packed[2], placed)
				if back.is_empty():
					wrong[id] = "refused"
					continue
				var t: Array = back.things[0]
				var stands: Array = placed.cells_of({"item": id, "cell": t[1], "turn": t[2]})
				var says: Array = copy.things[0][3].duplicate()
				stands.sort()
				says.sort()
				if stands != says:
					wrong[id] = "%s, not %s" % [stands, says]
	_check(wrong.is_empty(), "every thing copied reads back turned any way: %s" % [wrong])
	# A thing that would begin outside the copy is no copy's; nor is one higher than a copy may be taken.
	_check(Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:chest", Vector3i(-1, 0, 0), 0, 0]], placed).is_empty()
		and Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:window_2x2", Vector3i(-1, 0, 0), 0, 0]], placed).is_empty()
		and Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:window_2x2", Vector3i(-2, 0, 0), 1, 0]], placed).is_empty()
		and Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:window_2x2", Vector3i(2147483647, 0, 0), 1, 0]], placed).is_empty()
		and not Plans.read_copy(PackedStringArray(), PackedInt32Array(), [["tools:window_2x2", Vector3i(-1, 0, 0), 1, 0]], placed).is_empty(),
		"a thing is in the copy by the cells it fills, not by its north-west cell")
	var tower := WorldData.new(60, Vector2i(16, 16))
	for y in range(1, 2 + Plans.COPY_HIGH):
		tower.set_cell(5, y, 5, Mat.index(PLANKS))
	_check(Plans.capture(tower, null, null, Vector3i(4, 1, 4), Vector3i(6, 12, 6)).get("big", false),
		"a building higher than a copy holds is told too big when taken, not refused when laid")
	tower.set_cell(5, 1 + Plans.COPY_HIGH, 5, Mat.AIR)
	_check(Plans.capture(tower, null, null, Vector3i(4, 1, 4), Vector3i(6, 12, 6)).get("size") == Vector3i(1, Plans.COPY_HIGH, 1),
		"one as high as a copy holds is taken")


## What a copy held finds at a cell (BuildMode._found_at), as the server lays it: the piles its «down» blocks stand on
## (Plans.piles, founded), and the cells it cannot go on (Plans.unfit). A ready blueprint standing on the ground is the
## very copy it was: a new one at each asking kept its ghost from ever being meshed under the finger (2026-12-22).
func _test_held_copy() -> void:
	# Soil up to level 4, a trench with water at its bottom across it, a bank two levels higher beside.
	var w := _flat(64)
	for z in 64:
		for x in 64:
			var trench := x >= 26 and x < 30
			for y in range(1, 2 if trench else 7 if x >= 36 else 5):
				w.set_cell(x, y, z, Mat.DIRT)
			if trench:
				w.set_cell(x, 2, z, Mat.WATER)
	var placed := _placed(w)
	var house := Plans.ready_copy(Blueprints.get_record("core:house"), 1, {}, false, placed)
	var on_ground := Vector3i(8, 5 - int(house.sunk), 8)
	_check(is_same(Plans.founded(w, house, on_ground), house), "a blueprint standing on the ground is the same copy, not a new one")
	var wrong: Array = []
	for r: Dictionary in Blueprints.ALL:
		for turn in [0, 1]:
			var copy := Plans.turned(Plans.ready_copy(r, 1, {}, false, placed), turn, placed)
			if turn == 1:
				copy = Plans.mirrored(copy, placed)
			var at := Vector3i(22, 5 - int(copy.sunk), 8)
			var laid := Plans.founded(w, copy, at)
			var item_at := {}
			for e: Array in copy.blocks:
				item_at[e[0]] = e[1]
			var piles: Array = laid.blocks.slice(copy.blocks.size())
			for e: Array in piles:
				# Each pile goes on down the block over it, through air and water, never into the copy's own blocks.
				var m := w.get_cell(at.x + e[0].x, at.y + e[0].y, at.z + e[0].z)
				if item_at.has(e[0]) or item_at.get(e[0] + Vector3i.UP) != e[1] or m != Mat.AIR and m != Mat.WATER:
					wrong.append([r.id, turn, e])
				item_at[e[0]] = e[1]
			for e: Array in copy.down:
				var under: Vector3i = e[0]
				while item_at.has(under - Vector3i(0, 1, 0)):
					under.y -= 1
				if w.get_cell(at.x + under.x, at.y + under.y - 1, at.z + under.z) in [Mat.AIR, Mat.WATER] and e[0].y - under.y < Plans.DOWN_MOST:
					wrong.append([r.id, turn, "hangs", e])
			if r.id == "core:house" and piles.is_empty():
				wrong.append([r.id, turn, "no piles over the trench"])
	_check(wrong.is_empty(), "the piles go from the «down» blocks to the ground, turned and mirrored too: %s" % [wrong.slice(0, 5)])
	# Red are just the cells the server leaves out: in the bank, by a chest set down or in the blueprint, on another's land.
	placed.put("tools:chest", Vector3i(20, 5, 11))
	w.ladders[Vector3i(21, 6, 12)] = 0
	var land := Territory.new()
	land.rules = Rules.new()
	land.teams = Teams.new()
	land.add_claim(7, {"cell": Vector3i(24, 5, 14)}, "Anya")
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(22.5, 5.0, 20.5) * WorldData.CELL
	var red_ever := 0
	for id: String in ["core:house", "core:bridge", "core:inn", "core:cellar"]:
		for turn in 2:
			var copy := Plans.turned(Plans.ready_copy(Blueprints.get_record(id), 1, {}, false, placed), turn, placed)
			for at: Vector3i in [Vector3i(17, 5 - int(copy.sunk), 8), Vector3i(29, 5 - int(copy.sunk), 9), Vector3i(40, 3, 9)]:
				for claimed in [false, true]:
					actions.territory = land if claimed else null
					var plans := Plans.new()
					actions.plans = plans
					plans.add_thing("tools:chest", Vector3i(23, 6, 12), 0, [Vector3i(23, 6, 12)])
					var laid := Plans.founded(w, copy, at)
					var red := plans.unfit(actions, who, at, laid)
					plans.paste(actions, who, at, Plans.laid_copy(laid), false, int(copy.sunk))
					var left: Array[Vector3i] = []
					for e: Array in laid.blocks:
						var c: Vector3i = at + e[0]
						if not plans.cells.has(c) and w.get_cell(c.x, c.y, c.z) != Mat.index(Items.get_item(e[1]).get("place", "")):
							left.append(c)
					red.sort()
					left.sort()
					red_ever += red.size()
					if red != left:
						wrong.append([id, turn, at, claimed, red.size(), left.size()])
	_check(wrong.is_empty() and red_ever > 0, "the red cells of a copy held are those not laid: %s" % [wrong.slice(0, 5)])
	# Built, it is no bar to itself; past the reach the far cells are red.
	actions.territory = null
	var bare := Plans.new()
	for e: Array in house.blocks:
		var c: Vector3i = on_ground + e[0]
		w.set_cell(c.x, c.y, c.z, Mat.index(Items.get_item(e[1]).get("place", "")))
		w.set_form(c.x, c.y, c.z, e[2])
	_check(bare.unfit(actions, who, on_ground, house).is_empty(), "a copy held over the same building has no red cell")
	who.position = Vector3(8.0 + Plans.PLAN_REACH + 2.0, 5.0, 10.0) * WorldData.CELL
	var far := {}
	for c: Vector3i in bare.unfit(actions, who, on_ground + Vector3i(0, 20, 0), house):
		far[c.x] = true
	_check(far.has(8) and far.has(9) and not far.has(12), "the cells past the reach are red, those within are not: %s" % [far.keys()])


## The ground under a copy laid with it levelled (Plans.paste, `level`): the copy goes into it only under its own cells,
## so the lawn round four posts sunk a level stays; a room dug into it keeps its chest; a bump goes whole over a low
## copy, a high hill stays over it; a dip under it is filled.
func _test_copy_ground() -> void:
	var canopy := {"blocks": {}, "things": [["tools:chest", Vector3i(2, 1, 2), 0, 0]]}
	for x in 5:
		for z in 5:
			canopy.blocks[Vector3i(x, 4, z)] = [PLANKS, 0]
			for y in (4 if x in [0, 4] and z in [0, 4] else 0):
				canopy.blocks[Vector3i(x, y, z)] = [PLANKS, 0]
	var laid := _on_soil(canopy, {Vector2i(12, 12): 2, Vector2i(11, 11): -2})
	var cut: Array = laid.plans.cells.keys().filter(func(c: Vector3i) -> bool: return laid.plans.cells[c] == Plans.CUT)
	var soil: Array = laid.plans.cells.keys().filter(func(c: Vector3i) -> bool: return Plans.is_earth(laid.plans.cells[c]) and c not in cut)
	_check(laid.who.said.is_empty() and laid.plans.things.size() == 1, "a canopy is laid whole: %s" % [laid.who.said])
	cut.sort()
	soil.sort()
	_check(cut == [Vector3i(12, 7, 12), Vector3i(12, 8, 12)] and soil == [Vector3i(11, 5, 11), Vector3i(11, 6, 11)],
		"only the bump under its roof is dug away and the dip filled, the lawn stays: %s, %s" % [cut, soil])
	_check(_build_out(laid).is_empty() and laid.world.get_cell(13, 6, 11) == Mat.DIRT and laid.world.get_cell(12, 7, 12) != Mat.DIRT,
		"and it is built")
	# A cellar of walls three levels deep under a floor, with a chest inside.
	var cellar := {"blocks": {}, "things": [["tools:chest", Vector3i(1, 1, 1), 0, 0]]}
	for x in 4:
		for z in 4:
			for y in 4:
				if x in [0, 3] or z in [0, 3] or y in [0, 3]:
					cellar.blocks[Vector3i(x, y, z)] = ["materials:cut_stone", 0]
	laid = _on_soil(cellar, {}, 4)
	_check(laid.who.said.is_empty() and laid.plans.things.size() == 1, "a room in the ground keeps its chest: %s" % [laid.who.said])
	_check(_build_out(laid).is_empty() and laid.who.placed.things.size() == 1 and laid.world.get_cell(12, 5, 12) == Mat.AIR,
		"dug out, walled and furnished")
	# A chest that stood in a hole of its own, with no floor under it: the hole is dug for it.
	laid = _on_soil({"blocks": {Vector3i(2, 0, 0): [PLANKS, 0]}, "things": [["tools:chest", Vector3i.ZERO, 0, 0]]})
	_check(laid.who.said.is_empty() and laid.plans.cells.get(Vector3i(10, 6, 10)) == Plans.CUT and _build_out(laid).is_empty()
		and laid.who.placed.things[0].cell == Vector3i(10, 6, 10), "a thing sunk in the ground is dug in")
	# A floor of one level under bumps: one of five levels goes whole, one of eleven only over the floor's own level.
	var floor_of := {"blocks": {}, "things": []}
	for x in 3:
		for z in 3:
			floor_of.blocks[Vector3i(x, 0, z)] = [PLANKS, 0]
	laid = _on_soil(floor_of, {Vector2i(10, 10): 5, Vector2i(12, 12): 11}, true)
	cut = laid.plans.cells.keys().filter(func(c: Vector3i) -> bool: return laid.plans.cells[c] == Plans.CUT)
	_check(cut.size() == 5 and cut.all(func(c: Vector3i) -> bool: return c.x == 10 and c.z == 10),
		"a bump over a low copy goes whole, a hill stays: %s" % [cut])
	_check(_build_out(laid).is_empty() and laid.world.get_cell(12, 7, 12) == Mat.DIRT and laid.world.get_cell(12, 6, 12) == Mat.index(PLANKS),
		"and the floor is laid under both")


## Each of the ready blueprints, furnished, turned and mirrored one way or another, is laid whole on natural ground (the
## water's over a stream) and built to its last block and thing, each where it was drawn; a body climbs its ladders and
## walks up its stairs.
func _test_ready_built() -> void:
	var wrong: Array = []
	for i in Blueprints.ALL.size():
		var r: Dictionary = Blueprints.ALL[i]
		var got := Blueprints.cells(r, 1, {}, true)
		var side := maxi(got.size.x, got.size.z) + 8
		# The well house stands on the ground, though its tab is the water's.
		var stream := side / 2 - 2 if r.kind == "water" and r.id != "core:well_roof" else side
		var w := _soil(side, {}, stream)
		var laid := _setting(w)
		laid.who.skills = Levels.new()
		laid.who.skills.at = 10
		# The steps of the embankment go down into the stream, east of it.
		var turn := 3 if r.id == "core:embankment" else i % 4
		laid.plans.lay_ready(laid.actions, laid.who, Vector3i(4, SOIL + 1 - int(got.sunk), 4), r.id, turn, i % 3 == 0, 1, {}, true, true)
		laid.who.skills = null
		if not laid.who.said.is_empty() or laid.plans.things.size() < got.things.size():
			wrong.append("%s: %d of %d things laid, %s" % [r.id, laid.plans.things.size(), got.things.size(), laid.who.said])
		var drawn: Dictionary = laid.plans.cells.duplicate()
		var forms := {}
		var steps := {}
		for c: Vector3i in drawn:
			forms[c] = laid.plans.form_at(c)
			if forms[c] & 3 == WorldData.FORM_STAIRS:
				steps[c] = forms[c] >> 2 & 3
		var left := _build_out(laid)
		if not left.is_empty():
			wrong.append("%s: %s left of %d cells" % [r.id, left, drawn.size()])
		wrong.append_array(_ladders_wrong(laid).map(func(l: String) -> String: return "%s: ladder at %s" % [r.id, l]))
		for c: Vector3i in drawn:
			var block := Mat.index(Items.get_item(drawn[c]).get("place", "")) if drawn[c] != Plans.CUT else Mat.AIR
			if block >= 0 and (w.get_cell(c.x, c.y, c.z) != block or w.form_at(c.x, c.y, c.z) != forms[c]):
				wrong.append("%s: %s of form %d at %s" % [r.id, Mat.IDS[w.get_cell(c.x, c.y, c.z)], w.form_at(c.x, c.y, c.z), c])
				break
		for e: Dictionary in laid.who.placed.things:
			laid.who.placed.swing(laid.who, e)
		wrong.append_array(_unclimbed(w, steps).map(func(f: String) -> String: return "%s: no way up its %s" % [r.id, f]))
	_check(wrong.is_empty(), "every ready blueprint is laid whole and built to its end, its stairs and ladders climbed with the furniture in: %s" % [wrong])


## The ladders of the building built from `laid` (_setting) that do not do, its doors and hatches open meanwhile: the
## stick alone does not take a body up and down them (_ladders_barred), or held on a moment at the top it walks the
## body off an edge.
func _ladders_wrong(laid: Dictionary) -> Array:
	var placed: Placed = laid.who.placed
	if laid.world.ladders.is_empty():
		return []
	# Out of the doorways, or a door would not shut.
	laid.who.position = Vector3(1.5, SOIL + 1.0, 1.5) * WorldData.CELL
	var doors := placed.things.filter(func(e: Dictionary) -> bool: return Placed.is_door(e) and not e.open)
	for e: Dictionary in doors:
		placed.swing(laid.who, e)
	var out := _ladders_barred(laid.world)
	for l: Array in _ladders(laid.world):
		var at: Vector3 = _up_ladder(laid.world, l, (l[1] - l[0].y) / Body.CLIMB_SPEED + 0.8)[1]
		if at.y < l[1]:
			out.append("%s: held on, the stick leads off an edge to %s" % [l[0], at])
	for e: Dictionary in doors:
		placed.swing(laid.who, e)
	return out


## The top level of the natural ground of _soil.
const SOIL := 6


## A world `side` cells square of natural earth up to level SOIL over stone, the columns `bumps` so many levels higher
## (or, below 0, lower), a stream five wide and two deep along z from column `stream` on.
func _soil(side: int, bumps := {}, stream := 1 << 20) -> WorldData:
	var w := WorldData.new(40, Vector2i(side, side))
	for z in side:
		for x in side:
			var wet := x >= stream and x < stream + 5
			for y in SOIL + 1 + int(bumps.get(Vector2i(x, z), 0)) - (3 if wet else 0):
				w.set_cell(x, y, z, Mat.STONE if y == 0 else Mat.DIRT)
				w.set_natural(x, y, z, true)
			for y in (range(SOIL - 2, SOIL) if wet else []):
				w.set_cell(x, y, z, Mat.WATER)
	return w


## The rules, a blueprint and one hovering beside, building free, in world `w`: {"world", "actions", "plans", "who"}.
func _setting(w: WorldData) -> Dictionary:
	var rules := Rules.new()
	rules.free_build = true
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, rules)
	var plans := Plans.new()
	actions.plans = plans
	var who := Skilled.new()
	who.placed = _placed(w)
	who.placed.plans = plans
	who.position = Vector3(6.5, SOIL + 1.0, 6.5) * WorldData.CELL
	who.item = PLANKS
	return {"world": w, "actions": actions, "plans": plans, "who": who}


## `copy` (as Plans.read_copy gives it), its `sunk` lowest levels in the ground, laid at column 10, 10 of _soil with
## `bumps`, the ground levelled (_setting).
func _on_soil(copy: Dictionary, bumps := {}, sunk = 1) -> Dictionary:
	var laid := _setting(_soil(24, bumps))
	laid.plans.paste(laid.actions, laid.who, Vector3i(10, SOIL + 1 - int(sunk), 10), copy, true, sunk)
	return laid


## Builds the blueprint of `laid` (_setting) as the action button would, hovering beside each ghost cell from the bottom
## up, by the parts of Plans.build (which looks through every ghost near at each block: seconds for a big one), then its
## things. What is left of it: item → how many.
func _build_out(laid: Dictionary) -> Dictionary:
	var plans: Plans = laid.plans
	var who = laid.who
	for tool in ["tools:iron_pickaxe", "tools:iron_shovel"]:
		who.inventory.add(tool, 1)
	var stock = Plans.stock_of(who)
	var worked := true
	while worked:
		worked = false
		var at: Array = plans.cells.keys()
		at.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y)
		for c: Vector3i in at:
			if not plans.cells.has(c):
				continue
			who.position = (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
			var item: String = plans.cells[c]
			var dig: bool = item == Plans.CUT or plans._buried(laid.actions, c, item)
			if plans._build_cell(laid.actions, who, c, {"to_dig": {c: true} if dig else {}, "swap": {}}, stock).has("work"):
				worked = true
	worked = true
	while worked:
		worked = false
		for t: Dictionary in plans.things.duplicate():
			who.position = (Vector3(t.cell) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
			who.inventory.add(t.item, 1)
			if plans._build_thing(laid.actions, who, t).has("work"):
				worked = true
	var left := {}
	for item: String in plans.cells.values() + plans.things.map(func(t: Dictionary) -> String: return t.item):
		left[item] = left.get(item, 0) + 1
	return left


## The ready blueprints (Blueprints, Plans.ready_copy, founded, lay_ready; decision 231): fifty, ten of each kind over
## the levels of building, read whole; stretched, swapped, run down to the ground, laid only when opened.
func _test_ready_blueprints() -> void:
	_check(Blueprints.check().is_empty(), "the ready blueprints read whole: %s" % [Blueprints.check()])
	_check(Blueprints.ALL.size() == 50, "fifty ready blueprints: %d" % Blueprints.ALL.size())
	for kind: String in Blueprints.KINDS:
		var list := Blueprints.of_kind(kind)
		_check(list.size() == 10 and int(list[0].level) <= 1 and int(list[-1].level) >= 9,
			"ten of kind %s from the first levels to the last: %s" % [kind, list.map(func(r: Dictionary) -> int: return r.level)])
	var hut := Blueprints.get_record("core:hut")
	var cabin := Blueprints.get_record("core:cabin")
	_check(Blueprints.cells(hut).blocks.size() == 30, "the shelter's cells: %d" % Blueprints.cells(hut).blocks.size())
	var foot := Blueprints.get_record("core:footbridge")
	_check(Blueprints.cells(foot).size.x == 9 and Blueprints.cells(foot, 3).size.x == 15 and Blueprints.cells(foot, 0).size.x == 6,
		"a footbridge stretched: its middle laid again or left out")
	var steps := Blueprints.get_record("core:stairs")
	_check(Blueprints.cells(steps, 3).size == Vector3i(2, 8, 7), "stairs stretched rise as they go: %s" % [Blueprints.cells(steps, 3).size])
	var swapped := Blueprints.cells(cabin, 1, {"wall": "materials:brick"})
	_check(swapped.blocks.any(func(e: Array) -> bool: return e[1] == "materials:brick")
		and not swapped.blocks.any(func(e: Array) -> bool: return e[1] == "materials:log_wall"), "a part swapped")
	_check(Blueprints.swaps_fit(cabin, {"roof": "materials:roof_tiles"}) and not Blueprints.swaps_fit(cabin, {"roof": "tools:chest"})
		and not Blueprints.swaps_fit(cabin, {"floor": "materials:brick"}), "only to a block its list holds")
	var pier := Plans.ready_copy(Blueprints.get_record("core:pier"))
	_check(pier.things.size() == 1 and pier.things[0][0] == "tools:lantern", "a light is a ghost light")
	# Every light of every blueprint stands or hangs on something once its blocks are built.
	var hanging: Array = []
	for r: Dictionary in Blueprints.ALL:
		var bw := _flat(64)
		var bp := _placed(bw)
		var ready := Plans.ready_copy(r, 1, {}, true, bp)
		# Its lowest level on the ground (y 0 the ground's top), or its `sunk` levels in it: the ground round it
		# raised to there.
		var at := Vector3i(8, 7 - int(ready.sunk), 8)
		var cols := {}
		for e: Array in ready.blocks:
			cols[Vector2i(e[0].x, e[0].z)] = true
		for x in 64:
			for z in 64:
				for y in range(1, 7 if not cols.has(Vector2i(x - at.x, z - at.z)) else at.y):
					bw.set_cell(x, y, z, Mat.DIRT)
		var built := Plans.founded(bw, ready, at)
		for e: Array in built.blocks:
			var c: Vector3i = at + e[0]
			bw.set_cell(c.x, c.y, c.z, Mat.index(Items.get_item(e[1]).get("place", "")))
			bw.set_form(c.x, c.y, c.z, e[2])
		for t: Array in built.things:
			if Placed.is_light_item(t[0]) and not bp.stands_light(at + t[1], false, t[4]):
				hanging.append("%s %s at %s hang %d" % [r.id, t[0], t[1], t[4]])
	_check(hanging.is_empty(), "every blueprint's light has its ground, wall or ceiling: %s" % [hanging])
	_check(Plans.ready_copy(cabin, 1, {}, true).things.size() == 4 and Plans.ready_copy(cabin).things.size() == 2,
		"the furniture only when asked")
	# Laid on a flat world: the floor's «down» blocks run down to the ground, the cabin opens at building 2.
	var w := _flat(64)
	var placed := _placed(w)
	var plans := Plans.new()
	placed.plans = plans
	var copy := Plans.ready_copy(cabin, 1, {}, false, placed)
	var raised := Plans.founded(w, copy, Vector3i(20, 3, 20))
	_check(raised.blocks.size() == copy.blocks.size() + 2 * 25, "a floor two over the ground stands on a foundation: %d" % (raised.blocks.size() - copy.blocks.size()))
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.plans = plans
	var who := Skilled.new()
	who.placed = placed
	who.position = Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	who.skills = Levels.new()
	who.skills.at = 1
	_check(plans.lay_ready(actions, who, Vector3i(22, 1, 22), "core:cabin", 0, false, 1, {}, false, false) == 0 and plans.cells.is_empty(),
		"not laid before building 2")
	who.skills.at = 2
	var laid := plans.lay_ready(actions, who, Vector3i(22, 1, 22), "core:cabin", 1, true, 1, {"roof": "materials:roof_tiles"}, false, false)
	_check(laid == copy.blocks.size() + 2 and plans.things.size() == 2 and plans.cells.values().has("materials:roof_tiles")
		and not plans.cells.values().has("materials:roof_slate"), "laid at building 2, turned, mirrored, its roof swapped: %d" % laid)
	# A ghost light: kept with how it hangs, built from the bag once its wall stands.
	var lw := _flat(32)
	var lp := _placed(lw)
	var lplans := Plans.new()
	lp.plans = lplans
	var lactions := WorldActions.new(lw, {"season": 1, "day": 0}, Rules.new())
	lactions.plans = lplans
	var lwho := Builder.new()
	lwho.placed = lp
	lwho.position = Vector3(12.5, 1.0, 12.5) * WorldData.CELL
	lplans.add_thing("tools:oil_lamp", Vector3i(10, 2, 10), 0, [Vector3i(10, 2, 10)], {}, 1)
	var again := Plans.new()
	again.from_list(JSON.parse_string(JSON.stringify(lplans.to_list())))
	_check(again.things.size() == 1 and int(again.things[0].get("hang", 0)) == 1, "a ghost light is saved with how it hangs")
	lwho.inventory.add("tools:oil_lamp", 1)
	lplans.build(lactions, lwho)
	_check(lp.lights.is_empty() and lplans.things.size() == 1, "not built while its wall is not there")
	lw.set_cell(10, 2, 9, Mat.STONE)
	lplans.build(lactions, lwho)
	_check(lp.lights.size() == 1 and Placed.hang_of(lp.lights[0]) == 1 and lplans.things.is_empty()
		and lwho.inventory.count("tools:oil_lamp") == 0, "built on its wall from the bag")


## The one acting with a Placed and skills of its own.
class Skilled extends Builder:
	var skills


## Skills at one level for every role.
class Levels:
	var at := 0

	func level_of(_role: String) -> int:
		return at
