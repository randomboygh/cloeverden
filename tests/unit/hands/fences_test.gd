extends "res://tests/unit/test_case.gd"
## Fences, wickets and gates, hatches and ladders (stage 1, building): fences join, keep
## bodies and animals out, are built by line; a gate takes a fence's place; a hatch lies in
## a floor; a body climbs a ladder.

const Gates := preload("res://src/shared/game/placed/gates.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")


func run() -> void:
	_test_fence_joins()
	_test_fence_line()
	_test_gate_in_fence()
	_test_shuts_behind()
	_test_shuts_with_others()
	_test_door_shuts_behind()
	_test_hatch()
	_test_ladder()
	_test_ladder_under_hatch()
	_test_ladder_behind_door()
	_test_ladder_in_shaft()


func _test_fence_joins() -> void:
	var w := _flat()
	var placed := _placed(w)
	var lone := placed.put("tools:fence", Vector3i(30, 1, 30))
	_check(lone.join == 10 and Placed.is_fence(lone) and Placed.is_part(lone), "a fence alone has rails across its front: %s" % [lone])
	var a := placed.put("tools:fence", Vector3i(10, 1, 10))
	var b := placed.put("tools:fence", Vector3i(11, 1, 10))
	var c := placed.put("tools:fence", Vector3i(11, 1, 11))
	_check(a.join == 2 and b.join == 12 and c.join == 1, "fences beside each other join: %d %d %d" % [a.join, b.join, c.join])
	_check(w.blocker_part(10, 2, 10, 0.4, 0.6, 0.4, 0.6) > 0.5 and is_equal_approx(w.blocker_part(10, 1, 10, 0.0, 0.3, 0.0, 0.3), 0.0),
		"solid by its post and rails over a cell high, open in the corners")
	placed.take_up(_who(placed), b)
	_check(a.join == 10 and c.join == 10, "one taken up, those beside it are alone again: %d %d" % [a.join, c.join])
	# A row along x at z 20: a body walking north stops at it and does not jump it.
	for x in range(5, 15):
		placed.put("tools:fence", Vector3i(x, 1, 20))
	_check(not _goes_north(w, Vector3(9.5, 1.0, 21.5), 20.0, false), "a body walking into a fence stops")
	_check(not _goes_north(w, Vector3(9.5, 1.0, 21.5), 20.0, true), "and does not jump it")
	_check(not _goes_north(w, Vector3(10.0, 1.0, 21.5), 20.0, false), "not where two segments meet either")
	var wild := Wildlife.new()
	wild.world = w
	var y := 1.0 * WorldData.CELL
	_check(wild._fenced(y, 9.5 * WorldData.CELL, 20.6 * WorldData.CELL) > y + WorldData.CELL
		and is_equal_approx(wild._fenced(y, 9.5 * WorldData.CELL, 21.5 * WorldData.CELL), y),
		"an animal comes up to the fence, not over it")
	placed.put("tools:chest", Vector3i(30, 1, 10))
	_check(is_equal_approx(wild._fenced(y, 30.5 * WorldData.CELL, 10.5 * WorldData.CELL), y), "a low chest it walks over, as before")


func _test_fence_line() -> void:
	var w := _flat()
	var placed := _placed(w)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := _who(placed)
	who.position = Vector3(12.5, 1.0, 14.5) * WorldData.CELL
	who.item = "tools:fence"
	_check(Plans.drawn_with("tools:fence") and not Plans.drawn_with("tools:wicket"), "a fence is drawn as a blueprint, a wicket is not")
	_check(plans.draw(actions, who, "cube", Vector3i(10, 1, 10), Vector3i(13, 1, 12), 5) == 0, "no room of fence")
	var n := plans.draw(actions, who, "line", Vector3i(10, 1, 10), Vector3i(14, 1, 10), 4, 3)
	_check(n == 5 and plans.cells.size() == 5, "a line of fence is one segment high and thick: %d" % n)
	_check(plans.builds(who), "the action button builds it with a fence in hand")
	who.inventory.add("tools:fence", 3)
	for i in 6:
		plans.build(actions, who)
	_check(placed.things.size() == 3 and plans.cells.size() == 2 and who.inventory.count("tools:fence") == 0,
		"a segment for each fence in the bag, the rest waits: %d %d" % [placed.things.size(), plans.cells.size()])
	who.inventory.add("tools:fence", 2)
	for i in 3:
		actions.act_in_front(who, 40)
	_check(placed.things.size() == 5 and plans.cells.is_empty(), "the action button builds the rest")
	var joined := true
	for e: Dictionary in placed.things:
		joined = joined and e.join & 10 != 0
	_check(joined, "joined along the line")


func _test_gate_in_fence() -> void:
	var w := _flat()
	var placed := _placed(w)
	for x in range(5, 15):
		placed.put("tools:fence", Vector3i(x, 1, 20))
	var who := _who(placed)
	who.position = Vector3(9.5, 1.0, 22.5) * WorldData.CELL
	who.inventory.add("tools:wicket", 1)
	_check(placed.put_at(who, "tools:wicket", Vector3i(9, 1, 20), 40), "a wicket tapped onto a fence is set down")
	var gate: Dictionary = placed.things[-1]
	_check(gate.item == "tools:wicket" and gate.cell == Vector3i(9, 1, 20) and who.inventory.count("tools:fence") == 1
		and placed.things.size() == 10, "in the fence's place, the segment back in the bag: %s" % [gate])
	_check(placed.at(Vector3i(8, 1, 20)).join & 2 != 0 and placed.at(Vector3i(10, 1, 20)).join & 8 != 0, "the fence joins it")
	_check(not _goes_north(w, Vector3(9.5, 1.0, 21.5), 20.0, true), "shut, nobody gets through or over")
	var wild := Wildlife.new()
	wild.world = w
	_check(wild._fenced(WorldData.CELL, 9.5 * WorldData.CELL, 20.5 * WorldData.CELL) > WorldData.CELL * 2.0, "nor an animal")
	_check(placed.swing(who, gate) and gate.open and _goes_north(w, Vector3(9.5, 1.0, 21.5), 19.5, false), "open, it is walked through")
	_check(Placed.swung_voxels("tools:wicket", [Vector3i(0, 0, 3), Vector3i(7, 5, 4)])
		== [Vector3i(0, 0, 4), Vector3i(1, 5, 11)], "its leaf swings out on the hinge at its west end")
	who.inventory.add("tools:gate", 1)
	_check(placed.put_at(who, "tools:gate", Vector3i(6, 1, 20), 40) and placed.things[-1].item == "tools:gate"
		and placed.cells_of(placed.things[-1]).size() == 2 and who.inventory.count("tools:fence") == 3,
		"a gate takes two segments: %s" % [placed.things[-1]])
	_check(Placed.size_of("tools:door_3x3") == 3, "the big gates for a wall are three cells wide")
	# A gate that cannot be set leaves the fence standing (2026-12-03 audit GAME-108).
	var things := placed.things.size()
	who.inventory.add("tools:wicket", 1)
	who.vitals.fatigue = true
	who.vitals.stamina = 0.0
	_check(not placed.put_at(who, "tools:wicket", Vector3i(12, 1, 20), 40) and placed.things.size() == things
		and placed.at(Vector3i(12, 1, 20)).item == "tools:fence" and who.inventory.count("tools:fence") == 3,
		"too tired, the wicket is not set and the fence stays")
	who.vitals.stamina = Vitals.MAX
	who.inventory.add("tools:gate", 1)
	var free := who.inventory.slots.find(null)
	while free >= 0:
		who.inventory.slots[free] = ["resources:stone", Items.stack_size("resources:stone")]
		free = who.inventory.slots.find(null)
	for slot: Variant in who.inventory.slots:
		if slot != null and slot[0] == "tools:fence":
			slot[1] = Items.stack_size("tools:fence") - 1
	var fences := who.inventory.count("tools:fence")
	_check(not placed.put_at(who, "tools:gate", Vector3i(12, 1, 20), 40) and placed.things.size() == things
		and who.inventory.count("tools:fence") == fences, "with room in the bag for one segment of two, nothing is taken")


## One with a number, as the players of a session.
class Person extends Builder:
	var id := 1


func _person(placed: Placed, id := 1) -> Person:
	var who := Person.new()
	who.placed = placed
	who.id = id
	return who


## The rule of gates over things `placed`, those by it `players`.
func _gates(placed: Placed) -> Gates:
	var gates := Gates.new()
	gates.placed = placed
	placed.opened.connect(gates.swung)
	return gates


## `who` walks from where they are to `to` (cells) at a run, `gates` minding them and `all` the others.
func _walks(gates: Gates, who, to: Vector3, all: Array) -> void:
	var goal := to * WorldData.CELL
	while who.position != goal:
		who.position = who.position.move_toward(goal, 0.2)
		gates.step(all, 0.05)


## A wicket and a gate shut behind the one who went through, not before they are away; one nobody went through stays open,
## one opened from outside too, whichever way it is turned.
func _test_shuts_behind() -> void:
	for turn in 4:
		for item: String in ["tools:wicket", "tools:gate"]:
			var w := _flat()
			var placed := _placed(w)
			var gates := _gates(placed)
			var gate := placed.put(item, Vector3i(20, 1, 20), {"turn": turn})
			var who := _person(placed)
			var mid := Placed.center(gate) / WorldData.CELL
			mid.y = 1.0
			var on := Vector3(0.0, 0.0, 1.0) if turn % 2 == 0 else Vector3(1.0, 0.0, 0.0)
			# From within the gate's own cell, up to the leaf.
			who.position = (mid - on * 0.45) * WorldData.CELL
			gates.step([who], 0.05)
			_check(placed.swing(who, gate) and gate.open, "%s turned %d opens at a tap" % [item, turn])
			_walks(gates, who, mid - on * 6.0, [who])
			_check(gate.open, "%s turned %d, not gone through, stays open" % [item, turn])
			_walks(gates, who, mid + on * 3.0, [who])
			_check(gate.open, "%s turned %d waits till they are away" % [item, turn])
			_walks(gates, who, mid + on * 4.0, [who])
			_check(not gate.open and w.blockers.size() > 0 and gates.passed.is_empty(), "%s turned %d shuts behind them" % [item, turn])
			_walks(gates, who, mid + on * 1.5, [who])
			_check(placed.swing(who, gate), "it opens again")
			_walks(gates, who, mid + on * 9.0, [who])
			_check(gate.open, "opened from outside it is left open")


## It waits for another person by it, for a beast in the opening and for the animal that goes with its person, that one not
## for ever; one who may not open it here does not shut it.
func _test_shuts_with_others() -> void:
	var w := _flat()
	var placed := _placed(w)
	var gates := _gates(placed)
	var gate := placed.put("tools:wicket", Vector3i(20, 1, 20))
	var ann := _person(placed)
	var bob := _person(placed, 2)
	var out := Vector3(20.5, 1.0, 26.5)
	var inside := Vector3(20.5, 1.0, 17.5)
	ann.position = inside * WorldData.CELL
	bob.position = Vector3(20.5, 1.0, 19.0) * WorldData.CELL
	placed.swing(ann, gate)
	var both := [ann, bob]
	_walks(gates, ann, out, both)
	_check(gate.open, "another by the gate keeps it open")
	_walks(gates, bob, inside, both)
	_check(not gate.open, "it shuts as they go")
	var life := Wildlife.new()
	life.world = w
	gates.wildlife = life
	var sheep := life._add("animals:sheep", Vector3(20.5, 1.0, 20.5) * WorldData.CELL, 0)
	ann.position = inside * WorldData.CELL
	gates.step(both, 0.05)
	bob.position = Vector3(40.0, 1.0, 40.0) * WorldData.CELL
	placed.swing(ann, gate)
	_walks(gates, ann, out, both)
	for i in 300:
		gates.step(both, 0.05)
	_check(gate.open, "a sheep in the opening keeps it open")
	sheep.pos = Vector3(17.5, 1.0, 17.5) * WorldData.CELL
	gates.step(both, 0.05)
	_check(not gate.open, "it shuts once the sheep is out of it")
	var dog := life._add("animals:dog", inside * WorldData.CELL, 0)
	dog.owner = ann.id
	ann.position = inside * WorldData.CELL
	gates.step(both, 0.05)
	placed.swing(ann, gate)
	_walks(gates, ann, out, both)
	for i in 60:
		gates.step(both, 0.05)
	_check(gate.open, "it waits for the dog that goes with them")
	for i in 200:
		gates.step(both, 0.05)
	_check(not gate.open, "but not for ever")
	life._remove(dog)
	life._remove(sheep)
	# One who leaves the world by the gate: it shuts without them.
	placed.swing(ann, gate)
	_walks(gates, ann, Vector3(20.5, 1.0, 18.5), both)
	gates.step([bob], 0.05)
	_check(not gate.open, "it shuts behind one who left the world")
	# On another's land only those let open doors shut them.
	placed.territory = _held(ann.id, Vector2i(10, 10), Vector2i(31, 31))
	bob.position = inside * WorldData.CELL
	ann.position = Vector3(40.0, 1.0, 40.0) * WorldData.CELL
	gates.step(both, 0.05)
	placed.swing(ann, gate)
	_walks(gates, bob, out, both)
	_check(gate.open, "a stranger who may not open it does not shut themselves out")


## A door of a house walked into opens and shuts behind them, sooner than a gate; a hatch does not.
func _test_door_shuts_behind() -> void:
	var w := _flat()
	for x in range(10, 31):
		for y in range(1, 4):
			if x != 20 or y == 3:
				w.set_cell(x, y, 20, Mat.STONE)
	var placed := _placed(w)
	var gates := _gates(placed)
	var door := placed.put("tools:door", Vector3i(20, 1, 20))
	var hatch := placed.put("tools:hatch", Vector3i(20, 1, 24), {"open": true})
	var who := _person(placed)
	who.position = Vector3(20.5, 1.0, 25.5) * WorldData.CELL
	gates.step([who], 0.05)
	_check(placed.swing(who, door), "a door opens")
	_walks(gates, who, Vector3(20.5, 1.0, 18.5), [who])
	_check(door.open, "it waits while they stand by it")
	_walks(gates, who, Vector3(20.5, 1.0, 17.5), [who])
	_check(not door.open and w.blockers.has(door.cell), "and shuts behind them")
	_check(hatch.open, "a hatch walked over stays as it was")


func _test_hatch() -> void:
	var w := _flat()
	# A floor of planks two levels up over a cellar, on walls.
	for z in range(8, 15):
		for x in range(8, 15):
			w.set_cell(x, 3, z, Mat.STONE)
	var placed := _placed(w)
	var who := _who(placed)
	who.position = Vector3(11.5, 4.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:hatch", 1)
	_check(placed.put_at(who, "tools:hatch", Vector3i(11, 3, 11), 40), "a hatch tapped into a floor is set down")
	var hatch: Dictionary = placed.things[-1]
	_check(hatch.cell == Vector3i(11, 3, 11) and w.get_cell(11, 3, 11) == Mat.AIR and is_equal_approx(w.blocker_top(11, 3, 11), 1.0),
		"in place of the block, solid as a floor: %s" % [hatch])
	var body := Body.new()
	body.world = w
	_check(body.standing(Vector3(11.5, 4.0, 11.5) * WorldData.CELL), "it is stood on")
	_check(placed.swing(who, hatch) and hatch.open and not w.blockers.has(Vector3i(11, 3, 11)), "a tap opens it")
	_check(Placed.swung_voxels("tools:hatch", [Vector3i(2, 7, 0), Vector3i(2, 7, 7)]) == [Vector3i(2, 8, 6), Vector3i(2, 15, 0)]
		or Placed.swung_voxels("tools:hatch", [Vector3i(2, 7, 0)]) == [Vector3i(2, 8, 0)], "its lid stands up over the hole")
	# Up a ladder under it, through the open hatch, onto the floor.
	placed.put("tools:ladder", Vector3i(11, 1, 11))
	placed.put("tools:ladder", Vector3i(11, 2, 11))
	var at := Vector3(11.5, 1.0, 11.5) * WorldData.CELL
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	var up := false
	for i in 120:
		at = body.step(at, 1.0 / 60.0, false)
		up = up or is_equal_approx(at.y / WorldData.CELL, 4.0) and at.z / WorldData.CELL < 11.0
	_check(up, "a ladder under it climbs through the hole onto the floor: %s" % [at / WorldData.CELL])
	at = _push(body, Vector3(11.7, 4.0, 9.5), Vector2(0.0, 1.0), 0.6)
	_check(at.y < 3.0, "open, the stick away from the ladder takes a body from the floor down it: %s" % [at])
	_check(placed.swing(who, hatch) and not hatch.open, "shut again")
	at = _push(body, Vector3(11.7, 4.0, 9.5), Vector2(0.0, 1.0), 0.6)
	_check(at.y == 4.0 and at.z > 12.0, "it is walked over: %s" % [at])
	who.inventory.add("tools:hatch_2x2", 1)
	_check(placed.put_at(who, "tools:hatch_2x2", Vector3i(9, 3, 9), 40) and placed.cells_of(placed.things[-1]).size() == 4,
		"a wide hatch takes two by two cells of the floor")
	_check(not placed.put_at(_with(who, "tools:hatch"), "tools:hatch", Vector3i(30, 1, 30), 40), "nothing to set a hatch in on open ground")


func _test_ladder() -> void:
	var w := _flat()
	# A wall four high along x at z 9.
	for x in range(8, 13):
		for y in range(1, 5):
			w.set_cell(x, y, 9, Mat.STONE)
	var placed := _placed(w)
	var who := _who(placed)
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:ladder", 4)
	_check(placed.put_at(who, "tools:ladder", Vector3i(10, 1, 10), 40), "a ladder is set down against a wall")
	_check(w.ladders.get(Vector3i(10, 1, 10)) == 0 and not w.blockers.has(Vector3i(10, 1, 10)),
		"leaning on it, its back to the north, not solid: %s" % [w.ladders])
	_check(not placed.put_at(who, "tools:ladder", Vector3i(20, 3, 20), 40) or not w.ladders.has(Vector3i(20, 3, 20)),
		"not on air")
	for y in range(2, 5):
		who.position = Vector3(10.5, float(y) - 1.0, 12.5) * WorldData.CELL
		_check(placed.put_at(who, "tools:ladder", Vector3i(10, y, 10), 40) and w.ladders.has(Vector3i(10, y, 10)),
			"segment over segment, level %d" % y)
	var body := Body.new()
	body.world = w
	var at := Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	_check(body.on_ladder(at), "a body in its cell is on it")
	var over := false
	for i in 240:
		at = body.step(at, 1.0 / 60.0, false)
		over = over or at.y / WorldData.CELL > 4.99 and at.z / WorldData.CELL < 9.5 and body.on_ground
	_check(over, "the stick toward it climbs it and steps off onto the top of the wall: %s" % [at / WorldData.CELL])
	var high := [0.0]
	_push(body, Vector3(10.5, 1.0, 12.5), Vector2(0.0, -1.0), 1.5, func(p: Vector3) -> bool:
		high[0] = maxf(high[0], p.y)
		return false)
	_check(is_equal_approx(high[0], 5.0), "off the top it goes level, with no hop: up to %.2f" % high[0])
	# The stick aslant: up to about 50 degrees off the ladder it climbs, further round it goes off it sideways.
	var climbed := {}
	for deg: int in [-65, -45, -20, 20, 45, 65]:
		var stick := Vector2(0.0, -1.0).rotated(deg_to_rad(deg))
		climbed[deg] = _push(body, Vector3(10.5, 1.0, 11.0) - Vector3(stick.x, 0.0, stick.y) * 1.5, stick, 2.5,
			func(p: Vector3) -> bool: return p.y > 4.99).y > 4.99
	_check(climbed == {-65: false, -45: true, -20: true, 20: true, 45: true, 65: false}, "a stick aslant climbs too: %s" % [climbed])
	# Down: back into the ladder from the top, the stick away from it.
	at = Vector3(10.5, 3.0, 10.5) * WorldData.CELL
	body.move_input = Vector2.ZERO
	for i in 30:
		at = body.step(at, 1.0 / 60.0, false)
	_check(is_equal_approx(at.y / WorldData.CELL, 3.0), "let go of the stick, it holds on: %s" % [at / WorldData.CELL])
	body.move_input = Vector2(0.0, 1.0)
	for i in 32:
		at = body.step(at, 1.0 / 60.0, false)
	_check(at.y / WorldData.CELL < 1.01 and at.z / WorldData.CELL < 11.0, "away from it climbs down: %s" % [at / WorldData.CELL])
	for i in 30:
		at = body.step(at, 1.0 / 60.0, false)
	_check(at.z / WorldData.CELL > 11.0, "and at the foot walks off: %s" % [at / WorldData.CELL])
	# The server climbs where the client says it went (Body.climb).
	at = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	body.move_input = Vector2.ZERO
	body.climb = 1.0
	for i in 15:
		at = body.step(at, 1.0 / 60.0, false)
	_check(at.y / WorldData.CELL > 1.5, "climbs on the server's word")
	body.climb = NAN
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	_check(not placed.put_at(_with(who, "tools:stool"), "tools:stool", Vector3i(10, 1, 10), 40) or placed.things[-1].cell != Vector3i(10, 1, 10),
		"nothing is set down in a ladder's cell")


## A ladder under a one-cell hatch by the stick alone (Body._climb), whichever way it is turned, with a floor or a wall
## behind it upstairs: up through the hole however far off its middle and aslant it is walked to, off it onto the floor
## above, down again from there.
func _test_ladder_under_hatch() -> void:
	var stuck := []
	var barred := []
	for turn in 4:
		for walled: bool in [false, true]:
			var w := _flat(24)
			for z in range(4, 19):
				for x in range(4, 19):
					if x != 11 or z != 11:
						w.set_cell(x, 3, z, Mat.STONE)
			var side: Vector3i = Placed.SIDES[turn]
			if walled:
				for y in [1, 2, 4, 5]:
					w.set_cell(11 + side.x, y, 11 + side.z, Mat.STONE)
			var placed := _placed(w)
			for y in [1, 2]:
				placed.put("tools:ladder", Vector3i(11, y, 11), {"turn": turn})
			placed.put("tools:hatch", Vector3i(11, 3, 11), {"open": true})
			barred.append_array(_ladders_barred(w))
			var back := Vector2(side.x, side.z)
			for slant: int in [-45, -20, 0, 20, 45]:
				for aside: float in [-0.4, 0.0, 0.3]:
					# To the point `aside` of the middle of the near edge of its cell.
					var stick := back.rotated(deg_to_rad(slant))
					var from := Vector2(11.5, 11.5) - back * 0.5 + back.orthogonal() * aside - stick * 1.5
					var body := Body.new()
					body.world = w
					body.on_ground = true
					var at := _push(body, Vector3(from.x, 1.0, from.y), stick, 2.0, func(p: Vector3) -> bool: return p.y > 3.5)
					if at.y <= 3.5:
						stuck.append("turn %d, %.1f aside, %d degrees: %s" % [turn, aside, slant, at])
	_check(stuck.is_empty(), "walked to off its middle and aslant, it is climbed through the hatch: %s" % [stuck])
	_check(barred.is_empty(), "up it, off onto the floor above and down again by the stick alone: %s" % [barred])


## A ladder right behind a door: the body is caught by it half under the lintel and is drawn in from under it.
func _test_ladder_behind_door() -> void:
	var w := _flat(24)
	for y in range(1, 5):
		for x in range(8, 15):
			w.set_cell(x, y, 10, Mat.STONE)
			if x != 11 or y > 2:
				w.set_cell(x, y, 12, Mat.STONE)
		w.ladders[Vector3i(11, y, 11)] = 0
	var barred := _ladders_barred(w)
	_check(barred.is_empty(), "from the doorway up it, past the lintel, and down again: %s" % [barred])


## A ladder in a shaft one cell wide, its top level with the floor round it: walked over toward the ladder and sideways as
## the floor is, down it with the stick away from it, and up out of it onto each side.
func _test_ladder_in_shaft() -> void:
	var w := _flat(24)
	for z in range(4, 19):
		for x in range(4, 19):
			for y in range(1, 4):
				if x != 11 or z != 11:
					w.set_cell(x, y, z, Mat.STONE)
	for y in range(1, 4):
		w.ladders[Vector3i(11, y, 11)] = 0
	var wrong := []
	for way: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
		var body := Body.new()
		body.world = w
		body.on_ground = true
		var levels := [4.0, 4.0]
		var from := Vector2(11.7, 11.7) - way * 2.0
		var at := _push(body, Vector3(from.x, 4.0, from.y), way, 0.8, func(p: Vector3) -> bool:
			levels[0] = minf(levels[0], p.y)
			levels[1] = maxf(levels[1], p.y)
			return false)
		if way == Vector2(0, 1):
			if at.y > 3.0:
				wrong.append("the stick away from it does not go down: %s" % [at])
			at = _push(body, Vector3(11.5, 1.0, 11.5), -way, 1.2)
			if at.y != 4.0 or at.z > 10.5:
				wrong.append("up out of it it stops at %s" % [at])
		elif levels != [4.0, 4.0] or (Vector2(at.x, at.z) - from).dot(way) < 6.3:
			wrong.append("walked over toward %s it goes from level %.2f to %.2f, to %s" % [way, levels[0], levels[1], at])
	_check(wrong.is_empty(), "a ladder in a shaft level with the floor is walked over, down it and out of it: %s" % [wrong])


## True when a body standing at `from` (cells) walking north for two seconds, jumping all
## the way with `jump`, gets north of z `past`.
func _goes_north(w: WorldData, from: Vector3, past: float, jump: bool) -> bool:
	var body := Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	var at := from * WorldData.CELL
	for i in 120:
		at = body.step(at, 1.0 / 60.0, jump and i % 2 == 0)
	return at.z / WorldData.CELL < past


func _who(placed: Placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.facing = Vector2i(0, -1)
	return who


