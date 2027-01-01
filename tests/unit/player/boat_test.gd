extends "res://tests/unit/test_case.gd"
## Rafts and boats (WorldActions part actions_boat.gd, Vessels, Body.vessel): a vessel in
## the hand is launched on the water in front and rowed, afloat it keeps to the water at
## its pace, a second boards it and is carried, the shore is stepped onto and the vessel
## stays moored there until taken up into the bag, the boat's oars come with it (old
## oars in a save are planks), the jump button leaps off onto the shore or into the water, ice
## puts the riders ashore, the saves keep who rides what and where the vessels float, and
## a vessel's cargo rides with it (backlog 2к item 3).

const RAFT := "tools:raft"
const BOAT := "tools:boat"
const OLD_OARS := "tools:oars"
const FISH := "animals:roach"
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Currents := preload("res://src/shared/world/currents.gd")
const Boats := preload("res://src/client/view/models/boats.gd")
const HullShade := preload("res://src/client/view/light/hull_shade.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")


func run() -> void:
	_test_content()
	_test_launch_sail_ashore()
	_test_boat_hull()
	_test_launch_from_bag()
	_test_sea_level()
	_test_rowing_feel()
	_test_stroke_pace()
	_test_wind_and_bump()
	_test_two_aboard()
	_test_board_by_tap()
	_test_oars_and_save()
	_test_jump_off()
	_test_ice_and_death()
	_test_currents()
	_test_land_rights()
	_test_cargo()
	_test_hull_shade()
	_test_cull_boxes()
	_test_left_as_rowed()
	_test_covers()


## A character who looks where it is told and is put where a rule puts it.
class Rower extends Survivor:
	var facing := Vector2i(1, 0)

	func facing_step() -> Vector2i:
		return facing

	func _came_back(to: Vector3) -> void:
		back_at = to
		at = to


## A lake along x on a stone floor: water in levels 1..2 (open surface at 2.5) over x
## 4..17, banks of stone up to level 2 (the feet at 3) at x <= 3 and x >= 18.
func _lake() -> WorldData:
	var w := WorldData.new(8, Vector2i(24, 16))
	for z in 16:
		for x in 24:
			w.set_cell(x, 0, z, Mat.STONE)
			for y in range(1, 3):
				w.set_cell(x, y, z, Mat.WATER if x >= 4 and x <= 17 else Mat.STONE)
	return w


func _rower(w: WorldData, item: String, z := 8.5) -> Rower:
	var ch := Rower.new()
	ch.world = w
	ch.clock = Clock.new()
	ch.body = Body.new()
	ch.body.world = w
	ch.vitals.thirst = false
	ch.at = Vector3(2.5, 3.0, z) * WorldData.CELL
	if item != "":
		ch.give(item, 1)
		ch.hands = [item, ""]
	return ch


func _actions(w: WorldData, people: Array) -> WorldActions:
	var actions := WorldActions.new(w, Clock.new(), Rules.new())
	actions.people = people
	return actions


func _test_content() -> void:
	_check(WorldActions.vessel_of(RAFT) > 0.0 and WorldActions.vessel_of(BOAT) > WorldActions.vessel_of(RAFT)
		and Items.get_item(BOAT).vessel.oars == 2 and Items.get_item(RAFT).vessel.oars == 1 and not Items.has(OLD_OARS),
		"a raft and a faster boat are vessels, the boat rowed with a pair of oars, the raft with one")


func _test_launch_sail_ashore() -> void:
	var w := _lake()
	var ch := _rower(w, RAFT)
	var actions := _actions(w, [ch])
	ch.facing = Vector2i(0, 1)
	_check(actions.boat_kind(ch) == "", "no launching with no water in front")
	ch.facing = Vector2i(1, 0)
	ch.hands = ["", ""]
	_check(actions.boat_kind(ch) == "", "no launching with no vessel in the hand")
	ch.hands = [RAFT, ""]
	_check(actions.boat_kind(ch) == "launch", "a raft in the hand facing the water is launched")
	var done := actions.boat(ch)
	var surface := 2.0 + WorldData.WATER_TOP
	_check(not done.is_empty() and ch.riding == RAFT and ch.vessel != 0 and ch.seat == 0 and ch.inventory.count(RAFT) == 0
		and actions.vessels.list.size() == 1, "launched, the raft leaves the bag, floats and is rowed")
	_check(is_equal_approx(ch.at.y / WorldData.CELL, surface - Body.DECK) and ch.at.x / WorldData.CELL > 4.0,
		"the rower sits on the water in front: %s" % ch.at)
	# Afloat the body goes at the raft's pace along the water and stops at the far bank.
	ch.update(0.1)
	var body: Body = ch.body
	_check(is_equal_approx(body.vessel, WorldActions.vessel_of(RAFT)), "the body rides at the raft's pace")
	_check(is_equal_approx(body.speed_at(ch.at), Body.SPEED * WorldActions.vessel_of(RAFT)), "its pace on water is the raft's share of walking")
	body.move_input = Vector2(1.0, 0.0)
	var p := ch.at
	var low := INF
	for i in 200:
		p = body.step(p, 0.05, true)
		low = minf(low, p.y)
	_check(body.afloat and not body.swimming and is_equal_approx(low / WorldData.CELL, surface - Body.DECK),
		"afloat it neither swims, sinks nor jumps")
	var hull := Vessels.hull_of(RAFT)
	_check(is_equal_approx(body.hull.y, hull.y) and hull.y > Body.HULL, "the body keeps the raft's whole hull to the water")
	_check(p.x / WorldData.CELL > 16.0 and p.x / WorldData.CELL <= 18.0 - hull.y + 0.01,
		"it goes the length of the lake and stops at the bank, its bow short of it: %s" % (p / WorldData.CELL))
	body.move_input = Vector2(0.0, 1.0)
	var q := p
	for i in 100:
		q = body.step(q, 0.05, false)
	_check(q.z / WorldData.CELL <= 16.0 - hull.y + 0.01 and q.z / WorldData.CELL > 14.0 and body.afloat,
		"turned beside the bank it pushes off it, and the hull keeps to the water: %s" % (q / WorldData.CELL))
	p = q
	ch.at = p
	actions.step_boats(0.1, [ch])
	var v: Dictionary = actions.vessels.of(ch.vessel)
	_check(v.at == p and absf(v.turn - body.heading) < 0.01 and absf(body.heading) < 0.01,
		"the raft goes where its rower goes, pointing the way it was last rowed (south)")
	_check(actions.boat_kind(ch) == "ashore", "the bank in front: the rower can step ashore")
	actions.boat(ch)
	_check(ch.riding == "" and ch.vessel == 0 and is_equal_approx(ch.at.y / WorldData.CELL, 3.0)
		and ch.at.x / WorldData.CELL >= 18.0, "ashore on the bank: %s" % (ch.at / WorldData.CELL))
	_check(ch.inventory.count(RAFT) == 0 and actions.vessels.list.size() == 1 and v.at == p, "the raft stays moored where it floats")
	ch.update(0.1)
	_check(body.vessel == 0.0, "on foot again")
	ch.facing = Vector2i(-1, 0)
	_check(actions.boat_kind(ch) == "board", "the raft in front can be boarded again")
	_check(actions.take_vessel(ch, v.id) and ch.inventory.count(RAFT) == 1 and actions.vessels.list.is_empty(),
		"a moored raft is taken back up into the bag")
	_check(not actions.take_vessel(ch, v.id), "and only once")


## A boat's whole hull (its item's `hull`, 2 cells by 4.5) keeps to the water (user
## 2026-12-17: a boat by a steep bank sat cut into it): launched far enough out, its bow
## stops short of the bank, it turns beside the bank only by pushing off it, and one
## standing on the bank boards it and steps ashore from its middle.
func _test_boat_hull() -> void:
	var w := _lake()
	var ch := _rower(w, BOAT)
	var actions := _actions(w, [ch])
	var hull := Vessels.hull_of(BOAT)
	_check(hull.y > 2.0 and hull.x > 0.8 and hull.z > 0.0, "the boat's hull is long and wide, its bow narrows: %s" % hull)
	_check(actions.boat_kind(ch) == "launch" and not actions.boat(ch).is_empty() and ch.vessel != 0, "the boat is launched")
	_check(ch.at.x / WorldData.CELL >= 4.0 + hull.y - 0.01, "far enough out for its stern to clear the bank: %s" % (ch.at / WorldData.CELL))
	ch.update(0.1)
	var body: Body = ch.body
	_check(body.hull == hull, "the rower's body keeps the boat's hull")
	var p := ch.at
	var whole := true
	body.move_input = Vector2(1.0, 0.0)
	for i in 200:
		p = body.step(p, 0.05, false)
		whole = whole and _on_water(w, p, body)
	_check(p.x / WorldData.CELL <= 18.0 - hull.y + 0.01 and p.x / WorldData.CELL > 18.0 - hull.y - 0.3,
		"rowed at the bank, the bow stops short of it: %s" % (p / WorldData.CELL))
	body.move_input = Vector2(0.0, 1.0)
	for i in 200:
		p = body.step(p, 0.05, false)
		whole = whole and _on_water(w, p, body)
	_check(absf(body.heading) < 0.05 and p.z / WorldData.CELL > 12.0, "it turned beside the bank and rowed on: %s" % (p / WorldData.CELL))
	_check(whole and body.afloat, "and no part of the hull was ever over the bank")
	ch.at = p
	actions.step_boats(0.1, [ch])
	ch.facing = Vector2i(1, 0)
	_check(actions.boat_kind(ch) == "ashore", "the bank beside its middle: the rower can step ashore")
	actions.boat(ch)
	_check(ch.vessel == 0 and ch.at.x / WorldData.CELL >= 18.0, "ashore on the bank: %s" % (ch.at / WorldData.CELL))
	ch.facing = Vector2i(-1, 0)
	_check(actions.boat_kind(ch) == "board", "from the bank the boat beside it can be boarded")


## Whether every corner and middle of the hull of `body` at `p` (world units) is over water.
func _on_water(w: WorldData, p: Vector3, body: Body) -> bool:
	var c := p / WorldData.CELL
	var ahead := Vector2(sin(body.heading), cos(body.heading))
	var across := Vector2(ahead.y, -ahead.x)
	for a: float in [-1.0, 0.0, 1.0]:
		for b: float in [-1.0, 0.0, 1.0]:
			var q := Vector2(c.x, c.z) + ahead * (a * body.hull.y) + across * (b * body.hull.x * (1.0 if a < 1.0 else 0.0))
			if w.get_cell(floori(q.x), floori(c.y - 0.1), floori(q.y)) != Mat.WATER:
				return false
	return true


## Counts what a character tells of its state (Character.state_changed).
class Told extends RefCounted:
	var n := 0

	func count() -> void:
		n += 1


## The bag's button launches a vessel on the water nearest round the character, whichever
## way it faces, and tells the client at once that it sits in it, and again ashore.
func _test_launch_from_bag() -> void:
	var w := _lake()
	var ch := _rower(w, RAFT)
	ch.hands = ["", ""]
	var actions := _actions(w, [ch])
	var told := Told.new()
	ch.state_changed.connect(told.count)
	ch.facing = Vector2i(0, 1)
	var near := actions.launch_near(ch)
	_check(near.size() == 2 and near[1] == Vector2(1, 0), "the water is found to the east, though it faces south: %s" % [near])
	_check(not actions.launch_from_bag(ch, "materials:planks"), "planks are not launched")
	_check(actions.launch_from_bag(ch, RAFT) and ch.riding == RAFT and ch.seat == 0 and ch.inventory.count(RAFT) == 0,
		"the raft in the bag is launched and boarded")
	_check(told.n > 0, "the client is told it sits afloat")
	_check(not actions.launch_from_bag(ch, RAFT), "not twice")
	var dry := _rower(w, BOAT)
	dry.at = Vector3(0.5, 3.0, 8.5) * WorldData.CELL
	dry.hands = ["", ""]
	actions.people = [ch, dry]
	_check(actions.launch_near(dry).is_empty() and not actions.launch_from_bag(dry, BOAT) and dry.inventory.count(BOAT) == 1,
		"no water near: nothing launched, the boat stays in the bag")
	# Ashore again: told at once, so the client stops drawing it in the raft.
	ch.at = Vector3(17.0, 2.0 + WorldData.WATER_TOP - Body.DECK, 8.5) * WorldData.CELL
	actions.step_boats(0.1, [ch])
	ch.facing = Vector2i(1, 0)
	var before := told.n
	actions.boat(ch)
	_check(ch.riding == "" and told.n > before, "stepping ashore is told at once")


## On water at the sea's level, flush with the top of its cell (WorldCells.water_top),
## a vessel is launched, from the bank and from the water, floats and is rowed.
func _test_sea_level() -> void:
	var w := _lake()
	w.sea_level = 2
	var ch := _rower(w, BOAT)
	var actions := _actions(w, [ch])
	_check(actions.boat_kind(ch) == "launch", "a boat in the hand facing the sea is launched")
	ch.at = Vector3(6.5, 2.2, 8.5) * WorldData.CELL
	_check(not actions.launch_near(ch).is_empty(), "the bag's button finds the sea round one swimming in it")
	ch.at = Vector3(2.5, 3.0, 8.5) * WorldData.CELL
	_check(not actions.boat(ch).is_empty() and ch.riding == BOAT and is_equal_approx(ch.at.y / WorldData.CELL, 3.0 - Body.DECK),
		"launched, the rower sits on the sea's surface: %s" % (ch.at / WorldData.CELL))
	ch.update(0.1)
	var body: Body = ch.body
	body.move_input = Vector2(1.0, 0.0)
	var p := ch.at
	for i in 40:
		p = body.step(p, 0.05, true)
	_check(body.afloat and p.x > ch.at.x + WorldData.CELL and is_equal_approx(p.y / WorldData.CELL, 3.0 - Body.DECK),
		"rowed along the sea, it keeps to its surface: %s" % (p / WorldData.CELL))
	ch.at = p
	actions.step_boats(0.6, [ch])
	_check(ch.riding == BOAT and actions.vessels.list.size() == 1, "it stays afloat")


## The strokes go as fast as the vessel (Boats.stroke_pace): its own pace strokes once a
## ROW_PERIOD, half its pace half as fast, a standstill and a jump kept within bounds, and
## setting off the strokes start at once at the pace it goes.
func _test_stroke_pace() -> void:
	var own := Body.SPEED * float(Items.get_item(BOAT).vessel.speed)
	var one := {"pace": 1.0, "rowed": false}
	_check(is_equal_approx(Boats.stroke_pace(one, BOAT, own * 0.5, true, 0.016), 0.5), "setting off at half the pace strokes half as fast")
	for i in 120:
		Boats.stroke_pace(one, BOAT, own, true, 1.0 / 60.0)
	_check(absf(one.pace - 1.0) < 0.01, "at the vessel's own pace a stroke takes ROW_PERIOD")
	for i in 120:
		Boats.stroke_pace(one, BOAT, own * 10.0, true, 1.0 / 60.0)
	_check(absf(one.pace - Boats.STROKE_MOST) < 0.01, "a jump of the vessel does not spin the oars")
	for i in 120:
		Boats.stroke_pace(one, BOAT, 0.0, true, 1.0 / 60.0)
	_check(absf(one.pace - Boats.STROKE_LEAST) < 0.01, "held still it still rows, slowly")
	var raft := {"pace": 1.0, "rowed": false}
	var raft_own := Body.SPEED * float(Items.get_item(RAFT).vessel.speed)
	_check(is_equal_approx(Boats.stroke_pace(raft, RAFT, raft_own, true, 0.016), 1.0), "a raft's own pace is its own")
	_check(is_equal_approx(Boats.stroke(1.25), 0.25) and is_equal_approx(Boats.paddle_stroke(3.0), 0.5),
		"the stroke and the paddle's two strokes read the phase")


## A vessel speeds up rowed, coasts on let go, turns gradually and carves its turn; an
## overloaded bag slows it, less than it slows walking.
func _test_rowing_feel() -> void:
	var w := _lake()
	var b := Body.new()
	b.world = w
	b.vessel = WorldActions.vessel_of(BOAT)
	b.heading = PI / 2.0
	var pace := Body.SPEED * b.vessel
	var p := Vector3(5.5, 2.0 + WorldData.WATER_TOP - Body.DECK, 8.5) * WorldData.CELL
	p = _went(b, p, Vector2(1.0, 0.0), 0.3)
	_check(b.afloat and b.glide.x > 0.0 and b.glide.x < pace * 0.5, "it picks up speed gradually: %.2f of %.2f" % [b.glide.x, pace])
	p = _went(b, p, Vector2(1.0, 0.0), 1.5)
	_check(b.glide.x > pace * 0.95, "and soon goes at its pace: %.2f" % b.glide.x)
	p = _went(b, p, Vector2.ZERO, 0.5)
	_check(b.glide.x > pace * 0.5, "let go, it coasts on: %.2f" % b.glide.x)
	p = _went(b, p, Vector2.ZERO, 3.0)
	_check(b.glide.length() < 0.01, "then comes to rest")
	b.heading = PI / 2.0
	b.glide = Vector2(pace, 0.0)
	p = Vector3(5.5, p.y / WorldData.CELL, 4.5) * WorldData.CELL
	_went(b, p, Vector2(0.0, 1.0), 0.25)
	_check(b.heading < PI / 2.0 - 0.2 and b.heading > 0.5, "it turns towards the stick gradually: %.2f" % b.heading)
	_check(absf(b.glide.angle_to(Vector2(sin(b.heading), cos(b.heading)))) < 0.3, "and goes the way it points, not sliding sideways")
	var ch := _rower(w, BOAT)
	ch.riding = BOAT
	var light := ch.vessel_pace()
	ch.give("resources:stone", ceili(Inventory.WEIGHT_LIMIT * 1.25 / Items.weight("resources:stone")))
	var slow := ch.inventory.speed_factor()
	_check(slow < 1.0 and ch.vessel_pace() < light and ch.vessel_pace() > light * slow,
		"overloaded it goes slower, less so than on foot: %.2f of %.2f (walking %.2f)" % [ch.vessel_pace(), light, slow])


## The wind drives a raft along it, a boat less, a breeze a little; a hull rowed fast into
## the bank bumps back off it and tells how hard, one coming slowly just stops.
func _test_wind_and_bump() -> void:
	var w := _lake()
	var clock := Clock.new()
	var deck := Vector3(10.5, 2.0 + WorldData.WATER_TOP - Body.DECK, 8.5) * WorldData.CELL
	var drift := {}
	for item: String in [RAFT, BOAT]:
		for wind: float in [0.0, Body.WIND_FELT * 0.5, Body.WIND_FULL]:
			clock.storm_wind = wind
			var b := Body.new()
			b.world = w
			b.clock = clock
			b.vessel = WorldActions.vessel_of(item)
			b.windage = float(Items.get_item(item).vessel.windage)
			drift["%s %s" % [item, wind]] = _went(b, deck, Vector2.ZERO, 1.0).distance_to(deck) / WorldData.CELL
	var still: float = drift["%s %s" % [RAFT, 0.0]]
	var breeze: float = drift["%s %s" % [RAFT, Body.WIND_FELT * 0.5]]
	var gale: float = drift["%s %s" % [RAFT, Body.WIND_FULL]]
	var boat: float = drift["%s %s" % [BOAT, Body.WIND_FULL]]
	_check(still < 0.001 and breeze > 0.05 and gale > breeze * 2.0 and boat > 0.0 and boat < gale * 0.6,
		"the wind drives a raft, a breeze a little, a boat less: %s" % drift)
	var b := Body.new()
	b.world = w
	b.vessel = WorldActions.vessel_of(BOAT)
	b.heading = PI / 2.0
	var p := _went(b, Vector3(14.5, deck.y / WorldData.CELL, 8.5) * WorldData.CELL, Vector2(1.0, 0.0), 3.0)
	_check(b.bump > Body.SAIL_BUMP, "rowed fast into the bank, the boat bumps: %.2f" % b.bump)
	b.bump = 0.0
	b.move_input = Vector2.ZERO
	b.glide = Vector2(Body.SAIL_BUMP * 2.0, 0.0)
	b.step(p, 0.05, false)
	_check(b.bump > 0.0 and b.glide.x < 0.0, "and bounces back off it: %s" % b.glide)
	b.bump = 0.0
	b.glide = Vector2(Body.SAIL_BUMP * 0.5, 0.0)
	b.step(p, 0.05, false)
	_check(b.bump == 0.0 and b.glide.x <= 0.0, "drifting slowly into it, it just stops")


func _test_two_aboard() -> void:
	var w := _lake()
	var a := _rower(w, RAFT)
	var b := _rower(w, "", 9.5)
	var c := _rower(w, "", 7.5)
	var actions := _actions(w, [a, b, c])
	actions.boat(a)
	var v: Dictionary = actions.vessels.of(a.vessel)
	b.at = a.at - Vector3(1.0, 0.0, 0.0) * WorldData.CELL
	b.at = Vector3(3.0, 3.0, a.at.z / WorldData.CELL) * WorldData.CELL
	_check(actions.boat_kind(b) == "board", "a second one facing the raft can board it")
	actions.boat(b)
	_check(b.vessel == v.id and b.seat == 1 and b.riding == RAFT, "and is carried, the rower rowing")
	_check(b.at.distance_to(WorldActions.seat_at(v, 1)) < 0.001, "sitting behind the rower")
	c.at = b.at - Vector3(1.0, 0.0, 0.0) * WorldData.CELL
	c.at.y = 3.0 * WorldData.CELL
	_check(actions.boat_kind(c) != "board", "a third finds no seat")
	_check(is_equal_approx(b.vessel_pace(), WorldActions.vessel_of(RAFT)), "the one carried goes at the vessel's pace")
	a.facing = Vector2i(-1, 0)
	a.at = Vector3(5.0, 2.5, a.at.z / WorldData.CELL) * WorldData.CELL
	_check(actions.boat_kind(a) == "ashore", "the rower near the bank can step ashore")
	actions.boat(a)
	_check(a.vessel == 0 and b.vessel == v.id and b.seat == 0, "the rower ashore, the one carried rows now")
	_check(not actions.take_vessel(a, v.id), "a vessel someone sits in is not taken up")


## A tap on a vessel sits in it (ActionsBoat.board_vessel, decision 293), whichever way the body faces: a step off its hull,
## with a seat free, afloat; the first aboard rows, the next is carried. A long boat is as near from its bow as from its side.
func _test_board_by_tap() -> void:
	var w := _lake()
	var a := _rower(w, "")
	var b := _rower(w, "", 9.5)
	var c := _rower(w, "", 7.5)
	var actions := _actions(w, [a, b, c])
	a.facing = Vector2i(-1, 0)
	var v: Dictionary = actions.vessels.launch(BOAT, Vector3(8.0, 2.875, 8.5) * WorldData.CELL, PI * 0.5, 0)
	_check(actions.boat_kind(a) == "" and WorldActions.in_step(v, a.at), "a boat four cells off, its bow to the bank, is a step from the feet: %.2f" % actions.VesselsScript.far_to(v, a.at))
	_check(not actions.board_vessel(a, v.id + 7), "no vessel of that number, no seat")
	a.at.x = 0.5 * WorldData.CELL
	_check(not actions.board_vessel(a, v.id) and a.vessel == 0, "nor in one farther off")
	a.at = Vector3(2.5, 8.0, 8.5) * WorldData.CELL
	_check(not actions.board_vessel(a, v.id), "nor off a high cliff over it")
	a.at.y = 3.0 * WorldData.CELL
	_check(actions.board_vessel(a, v.id) and a.vessel == v.id and a.seat == 0 and a.riding == BOAT and a.at == v.at, "the first aboard rows")
	_check(not actions.board_vessel(a, v.id), "one aboard sits already")
	_check(actions.board_vessel(b, v.id) and b.vessel == v.id and b.seat == 1, "the next is carried")
	_check(not actions.board_vessel(c, v.id) and c.vessel == 0, "a third finds no seat")
	actions.leave_boat(b, Vector3(2.5, 3.0, 9.5) * WorldData.CELL)
	actions.leave_boat(a, Vector3(2.5, 3.0, 8.5) * WorldData.CELL)
	b.die()
	_check(b.is_dead() and not actions.board_vessel(b, v.id), "nor do the dead")
	w.water_frozen = true
	_check(not actions.board_vessel(a, v.id) and a.vessel == 0, "nor anyone in one held by the ice")


func _test_oars_and_save() -> void:
	var w := _lake()
	var ch := _rower(w, BOAT)
	var actions := _actions(w, [ch])
	actions.boat(ch)
	_check(ch.riding == BOAT, "a boat is launched like a raft")
	_check(is_equal_approx(ch.vessel_pace(), WorldActions.vessel_of(BOAT)), "its oars come with it: it goes at its pace")
	# Old oars (the item before 2026-12) are planks now, three a pair, in the bag and on the ground.
	var bag := Inventory.new()
	bag.from_dict({"slots": [[OLD_OARS, 1], [OLD_OARS, 2]]})
	_check(bag.count("materials:planks") == 9 and bag.count(OLD_OARS) == 0, "old oars in a bag are 3 planks each: %d" % bag.count("materials:planks"))
	_check(Items.canon_count("materials:planks", 4) == 4 and Items.canon_count(BOAT, 1) == 1, "other things keep their count")
	var copy := Rower.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(ch.to_dict())))
	_check(copy.riding == BOAT and copy.vessel == ch.vessel and copy.seat == 0, "the save keeps the vessel ridden")
	var again := Vessels.new()
	again.from_list(JSON.parse_string(JSON.stringify(actions.vessels.to_list())))
	var v: Dictionary = again.of(ch.vessel)
	_check(not v.is_empty() and v.item == BOAT and v.at.distance_to(ch.at) < 0.001, "the world's save keeps where the boats float")
	_check(again.launch(RAFT, Vector3.ZERO, 0.0, 1).id > ch.vessel, "a new one gets a new number")


## The jump button afloat (answer 3 of plan/backlog.md): by the shore onto it, in open
## water into the water beside; the vessel stays where it floats and is boarded again
## from the water.
func _test_jump_off() -> void:
	var w := _lake()
	var ch := _rower(w, RAFT)
	var actions := _actions(w, [ch])
	_check(not actions.jump_off(ch), "on foot there is nothing to leap off")
	actions.boat(ch)
	var id := ch.vessel
	var deck := ch.at
	ch.facing = Vector2i(0, 1)
	var spot := actions.jump_spot(ch)
	_check(spot.is_finite() and spot.x / WorldData.CELL < 4.0 and is_equal_approx(spot.y / WorldData.CELL, 3.0),
		"by the bank the leap lands on it, whichever way the rower faces: %s" % (spot / WorldData.CELL))
	_check(actions.jump_off(ch) and ch.vessel == 0 and ch.riding == "" and ch.at == spot, "leapt ashore")
	var v: Dictionary = actions.vessels.of(id)
	_check(not v.is_empty() and v.at == deck, "the raft stays where it floats")
	# Rowed out to the middle of the lake, the leap is into the water beside.
	ch.facing = Vector2i(1, 0)
	actions.boat(ch)
	_check(ch.vessel == id, "boarded again from the bank")
	ch.at = Vector3(11.0, deck.y / WorldData.CELL, 8.5) * WorldData.CELL
	actions.step_boats(0.1, [ch])
	ch.facing = Vector2i(0, 1)
	spot = actions.jump_spot(ch)
	_check(spot.is_finite() and is_equal_approx(spot.z / WorldData.CELL, 8.5 + Vessels.hull_of(RAFT).x + WorldActions.JUMP_OUT)
		and w.water_col(floori(spot.x / WorldData.CELL), floori(spot.z / WorldData.CELL)) != 0,
		"in open water the leap is into the water the way the rower faces: %s" % (spot / WorldData.CELL))
	_check(actions.jump_off(ch) and ch.vessel == 0 and actions.vessels.of(id).at.x / WorldData.CELL > 10.0,
		"in the water, the raft left afloat where it was")
	ch.facing = Vector2i(0, -1)
	ch.at = spot - Vector3(0.0, 0.0, 0.3) * WorldData.CELL
	_check(actions.boat_kind(ch) == "board" and not actions.boat(ch).is_empty() and ch.vessel == id,
		"from the water the action button boards it again")


func _test_ice_and_death() -> void:
	var w := _lake()
	var ch := _rower(w, RAFT)
	var actions := _actions(w, [ch])
	actions.boat(ch)
	var id := ch.vessel
	actions.step_boats(1.0, [ch])
	_check(ch.vessel == id, "on open water the rower stays afloat")
	w.water_frozen = true
	actions.step_boats(1.0, [ch])
	_check(ch.vessel == 0 and ch.at.x / WorldData.CELL < 4.0 and actions.vessels.list.has(id),
		"the water frozen, the rower is put on the shore near, the raft stays: %s" % (ch.at / WorldData.CELL))
	w.water_frozen = false
	ch.facing = Vector2i(1, 0)
	actions.boat(ch)
	_check(ch.vessel == id, "boarded again")
	ch.die()
	_check(ch.vessel == 0 and actions.vessels.list.has(id), "a death leaves the vessel where it floats")
	ch.vessel = 999
	ch.riding = RAFT
	ch.death = {}
	actions.step_boats(1.0, [ch])
	_check(ch.vessel == 0 and ch.riding == "", "one in a vessel that is gone is in the water")


## A river running one way at `speed` cells a second everywhere (for Currents).
class Stream:
	var v := Vector2.ZERO

	func _init(to: Vector2) -> void:
		v = to

	func at(_x: int, _z: int) -> Vector2:
		return v

	func at_point(_p: Vector3, _cell: float) -> Vector2:
		return v


## Where `body` gets from `from` in `seconds` with the stick at `stick`.
func _went(body: Body, from: Vector3, stick: Vector2, seconds: float) -> Vector3:
	body.move_input = stick
	var p := from
	for i in int(seconds / 0.05):
		p = body.step(p, 0.05, false)
	return p


## Which way a river runs does not depend on where it was asked first (the server and the clients ask in an order of their
## own), and on flat water it is one way all along. (World 99: this river turned back and forth every few steps before.)
func _test_currents_agree() -> void:
	var gen := WorldGen.new(99)
	var down := Currents.new(gen)
	var up := Currents.new(gen)
	down.budget_us = 1 << 30
	up.budget_us = 1 << 30
	var line: Array[Dictionary] = []
	var p := Vector2(-5913, 7955)
	for i in 24:
		var here := down.middle(p)
		if here.is_empty() or here.water < 0:
			break
		line.append(here)
		p = here.at + here.tangent * 24.0
	var told := {}
	for here: Dictionary in line:
		var c := Vector2i((here.at as Vector2).floor())
		told[c] = down.at(c.x, c.y)
	var apart := 0
	var ways := {}
	for i in range(line.size() - 1, -1, -1):
		var c := Vector2i((line[i].at as Vector2).floor())
		var alone := Currents.new(gen)
		alone.budget_us = 1 << 30
		if up.at(c.x, c.y) != told[c] or alone.at(c.x, c.y) != told[c]:
			apart += 1
		if told[c] != Vector2.ZERO:
			ways[(told[c] as Vector2).dot(line[i].tangent) > 0.0] = true
	_check(line.size() > 15 and apart == 0, "a river runs one way wherever it was asked first: %d of %d places differ" % [apart, line.size()])
	_check(ways.size() == 1, "flat water runs one way all along")


func _test_currents() -> void:
	# A world laid out has rivers that run, and the sea and dry land stand still.
	var gen := WorldGen.new(12345)
	var flows := Currents.new(gen)
	var river: Vector2i = gen.find_place("river", Vector2i.ZERO)
	# A river's ends are looked for a little each frame; till then it stands still.
	var slow := Currents.new(gen)
	slow.budget_us = 0
	_check(slow.at(river.x, river.y) == Vector2.ZERO and slow.at(river.x, river.y) == Vector2.ZERO,
		"while its ends are looked for the river stands still")
	flows.budget_us = 1 << 30
	var v := flows.at(river.x, river.y)
	_check(v.length() >= Currents.SPEED * Currents.AT_BANK - 0.01 and v.length() <= Currents.SPEED + 0.01,
		"a river runs: %s at %s" % [v, river])
	_check(flows.at(river.x, river.y) == v and Currents.new().at(river.x, river.y) == Vector2.ZERO,
		"the same each time asked; no layout, no current")
	# Downstream all along: followed with its current, the river never turns back.
	var walk := Vector2(river) + Vector2(0.5, 0.5)
	var back := 0
	var went := 0
	var last := v
	for i in 200:
		walk += last.normalized() * 3.0
		var here := flows.at(floori(walk.x), floori(walk.y))
		if here == Vector2.ZERO:
			break
		went += 1
		if here.dot(last) < 0.0:
			back += 1
		last = here
	_check(back == 0 and went > 10, "a river runs one way along it: %d turns back in %d steps" % [back, went])
	_test_currents_agree()
	# By a waterfall the river runs down it, not up (it used to take one way for the
	# whole river from its ends, though a river climbs a mountain and comes down again).
	# (World 99: its first fall ran up before.)
	var hills := WorldGen.new(99)
	var falls := Currents.new(hills)
	falls.budget_us = 1 << 30
	var fall: Vector2i = hills.find_place("waterfall", Vector2i.ZERO, 3000)
	var lay: Dictionary = hills.lay_out(fall.x - 6, fall.y - 6, 13, 13)
	var down := 0
	var up := 0
	for j in 169:
		if lay.falls[j] != 2 or lay.feature[j] != WorldGen.RIVER:
			continue
		var fx: int = fall.x - 6 + j % 13
		var fz: int = fall.y - 6 + j / 13
		var fv := falls.at(fx, fz)
		if fv == Vector2.ZERO:
			continue
		var d := fv.normalized() * 6.0
		var wa: int = hills.lay_out(floori(fx + 0.5 + d.x), floori(fz + 0.5 + d.y), 1, 1).water[0]
		var wb: int = hills.lay_out(floori(fx + 0.5 - d.x), floori(fz + 0.5 - d.y), 1, 1).water[0]
		if wa >= 0 and wb >= 0 and wa != wb:
			if wa < wb:
				down += 1
			else:
				up += 1
	_check(down > 5 and up * 10 <= down, "a river runs down its falls at %s: %d down, %d up" % [fall, down, up])
	var far := gen.lay_out(river.x + 200, river.y + 200, 1, 1)
	_check(far.feature[0] == WorldGen.RIVER or flows.at(river.x + 200, river.y + 200) == Vector2.ZERO, "off a river the water stands")
	# The current carries a swimmer and a vessel; a raft rows up it slowly, a boat well.
	var w := _lake()
	var ch := _rower(w, RAFT)
	var actions := _actions(w, [ch])
	actions.currents = Stream.new(Vector2(-3.0, 0.0))
	var swim := Body.new()
	swim.world = w
	swim.flow = Vector2(2.0, 0.0)
	var start := Vector3(8.5, 1.0, 8.5) * WorldData.CELL
	var p := _went(swim, start, Vector2.ZERO, 1.0)
	_check(p.x - start.x > 1.5 * WorldData.CELL, "a swimmer is carried along: %.2f cells" % ((p.x - start.x) / WorldData.CELL))
	var dry := Body.new()
	dry.world = w
	dry.flow = Vector2(2.0, 0.0)
	var bank := Vector3(1.5, 3.0, 8.5) * WorldData.CELL
	_check(_went(dry, bank, Vector2.ZERO, 0.5).distance_to(bank) < 0.01, "on dry ground nothing carries the body")
	actions.boat(ch)
	actions.step_boats(0.1, [ch])
	_check(ch.flow == Vector2(-3.0, 0.0) and ch.body.flow == ch.flow, "afloat, the rower feels the river: %s" % ch.flow)
	# From beside the bank, which the current cannot push them onto.
	var deck := Vector3(4.5, ch.at.y / WorldData.CELL, 8.5) * WorldData.CELL
	var raft := Body.new()
	raft.world = w
	raft.vessel = WorldActions.vessel_of(RAFT)
	raft.flow = Vector2(-3.0, 0.0)
	raft.heading = PI / 2.0
	var up_raft := _went(raft, deck, Vector2(1.0, 0.0), 2.0).x - deck.x
	var boat := Body.new()
	boat.world = w
	boat.vessel = WorldActions.vessel_of(BOAT)
	boat.flow = Vector2(-3.0, 0.0)
	boat.heading = PI / 2.0
	var up_boat := _went(boat, deck, Vector2(1.0, 0.0), 2.0).x - deck.x
	_check(up_raft > 0.0 and up_boat > up_raft * 2.0,
		"upstream a raft rows slowly, a boat well: %.2f, %.2f" % [up_raft / WorldData.CELL, up_boat / WorldData.CELL])
	ch.at = Vector3(1.5, 3.0, 8.5) * WorldData.CELL
	ch.vessel = 0
	ch.riding = ""
	ch.body.vessel = 0.0
	ch.body.afloat = false
	ch.body.water_depth = 0.0
	actions.step_boats(0.1, [ch])
	_check(ch.flow == Vector2.ZERO, "ashore, no current")
	# The server's own player (over the loop) moves on the client: its body here is never
	# stepped, yet in the river it is carried all the same.
	ch.at = Vector3(8.5, 1.0, 8.5) * WorldData.CELL
	actions.step_boats(0.1, [ch])
	_check(ch.flow == Vector2(-3.0, 0.0) and ch.body.flow == ch.flow,
		"a swimmer whose body was not stepped feels the river: %s" % ch.flow)
	ch.at = Vector3(1.5, 3.0, 8.5) * WorldData.CELL
	actions.step_boats(0.1, [ch])
	_check(ch.flow == Vector2.ZERO, "out of it again, no current")
	# The things lying in the river's water drift; on the bank, and against it, they stay.
	ch.at = Vector3(8.5, 3.0, 8.5) * WorldData.CELL
	actions.currents = Stream.new(Vector2(2.0, 0.0))
	w.add_drop("resources:stone", Vector3(8.5, 1.0, 8.5) * WorldData.CELL, 0.0, 3)
	w.add_drop("resources:stone", Vector3(2.5, 3.0, 8.5) * WorldData.CELL, 0.0, 1)
	w.add_drop("resources:stone", Vector3(17.7, 1.0, 6.5) * WorldData.CELL, 0.0, 2)
	var told := []
	actions.drops_changed.connect(func(k: Vector2i) -> void: told.append(k))
	actions.step_drift(WorldActions.DRIFT_EVERY, [ch])
	var at := {}
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			at[d[3]] = d[1] / WorldData.CELL
	_check(is_equal_approx(at[3].x, 9.5) and is_equal_approx(at[3].y, 1.0), "a heap in the river drifts a cell downstream: %s" % at[3])
	_check(at[1] == Vector3(2.5, 3.0, 8.5) and is_equal_approx(at[2].x, 17.7), "on the bank and against it nothing drifts: %s, %s" % [at[1], at[2]])
	_check(not told.is_empty(), "the clients are told")
	w.water_frozen = true
	actions.step_drift(WorldActions.DRIFT_EVERY, [ch])
	var still := Vector3.INF
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[3] == 3:
				still = d[1] / WorldData.CELL
	_check(is_equal_approx(still.x, 9.5), "ice holds them")
	# At the thaw what was left lying on the ice sinks to the bottom (the owner's pick,
	# 2026-12-03 audit SIM-112), but a death's sack, which goes ashore (Sacks); on the bank nothing moves.
	w.add_drop("resources:stone", Vector3(9.5, 2.5, 8.5) * WorldData.CELL, 0.0, 4)
	w.add_drop(Items.SACK, Vector3(10.5, 2.5, 8.5) * WorldData.CELL, 0.0, [["resources:stone", 1]], 5.0)
	actions.currents = null
	actions.step_drift(WorldActions.DRIFT_EVERY, [ch])
	_check(w.get_cell(9, 2, 8) == Mat.WATER or w.get_cell(9, 1, 8) == Mat.WATER, "the heaps lie over water")
	var y := {}
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			y[d[0] + str(d[3])] = d[1].y / WorldData.CELL
	_check(is_equal_approx(y.get("resources:stone4", -1.0), 2.5) and is_equal_approx(y.get(Items.SACK + str([["resources:stone", 1]]), -1.0), 2.5),
		"while frozen they stay on the ice")
	w.water_frozen = false
	told.clear()
	actions.step_drift(WorldActions.DRIFT_EVERY, [ch])
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			y[d[0] + str(d[3])] = d[1].y / WorldData.CELL
	_check(y.get("resources:stone4", 9.0) < 2.0 and is_equal_approx(y.get(Items.SACK + str([["resources:stone", 1]]), 9.0), 2.5)
		and is_equal_approx(y.get("resources:stone1", -1.0), 3.0) and not told.is_empty(),
		"thawed, they sink to the bottom, the sack does not, and the clients are told: %s" % [y])


## Land where only `owner` may build (Territory.may for the rules).
class OwnersWater extends RefCounted:
	var owner

	func may(who, _c: Vector3i, action: String) -> bool:
		return action != "build" or who == owner


## On another's land a vessel is theirs (the weekly audit's WA-012): a stranger may not
## launch one there, row one off, or take one up; they may ride beside its rower.
func _test_land_rights() -> void:
	var w := _lake()
	var a := _rower(w, RAFT)
	var b := _rower(w, RAFT, 9.5)
	var actions := _actions(w, [a, b])
	var land := OwnersWater.new()
	land.owner = a
	actions.territory = land
	_check(actions.boat(b).is_empty() and b.vessel == 0 and b.inventory.count(RAFT) == 1
		and not actions.launch_from_bag(b, RAFT), "a stranger launches no vessel on another's water")
	actions.boat(a)
	var v: Dictionary = actions.vessels.of(a.vessel)
	b.at = Vector3(3.0, 3.0, a.at.z / WorldData.CELL) * WorldData.CELL
	_check(actions.boat_kind(b) == "board" and not actions.boat(b).is_empty() and b.vessel == v.id and b.seat == 1,
		"but rides beside its owner rowing")
	actions.leave_boat(b, Vector3(2.5, 3.0, 9.5) * WorldData.CELL)
	a.facing = Vector2i(-1, 0)
	a.at = Vector3(5.0, 2.5, a.at.z / WorldData.CELL) * WorldData.CELL
	actions.boat(a)
	b.at = Vector3(3.0, 3.0, v.at.z / WorldData.CELL) * WorldData.CELL
	_check(a.vessel == 0 and actions.boat_kind(b) == "board" and actions.boat(b).is_empty() and not actions.board_vessel(b, v.id) and b.vessel == 0,
		"a vessel moored on another's land is not rowed off by a stranger")
	_check(not actions.take_vessel(b, v.id) and actions.vessels.list.size() == 1, "nor taken up")
	a.facing = Vector2i(1, 0)
	_check(actions.take_vessel(a, v.id) and a.inventory.count(RAFT) == 1, "its owner takes it up")



## The cargo of a vessel (backlog 2к item 3): a raft 2 slots, a boat 6 (`cargo`); its things
## ride with it, stay in it moored, keep in the world's save and reach the clients; it goes
## back into the bag only empty; reaching in needs the hand's reach (or a seat in it) and the
## right to the chests where it floats; what it carries spoils as in the open.
func _test_cargo() -> void:
	_check(Vessels.cargo_of(RAFT) == 2 and Vessels.cargo_of(BOAT) == 6, "a raft carries 2 slots, a boat 6")
	var w := _lake()
	var ch := _rower(w, BOAT)
	var actions := _actions(w, [ch])
	var told := []
	actions.vessels.loaded.connect(func(id: int) -> void: told.append(id))
	actions.boat(ch)
	var v: Dictionary = actions.vessels.of(ch.vessel)
	var hold = actions.cargo(ch, v.id)
	_check(hold != null and hold.slots.size() == 6 and hold.is_empty(), "the boat launched carries 6 empty slots")
	_check(hold.add("materials:planks", 5) == 5 and told.has(v.id), "things put in it are told to the clients")
	# Rowed away, the things go with it.
	ch.body.move_input = Vector2(1.0, 0.0)
	var p: Vector3 = ch.at
	for i in 40:
		p = ch.body.step(p, 0.05, true)
	ch.at = p
	actions.step_boats(0.1, [ch])
	_check(actions.vessels.of(v.id).items.count("materials:planks") == 5 and v.at.distance_to(p) < 0.01,
		"the cargo rides with the boat")
	_check(actions.cargo(ch, v.id) == hold, "the rower reaches into it")
	# A stranger far on the bank cannot; one near on another's water cannot either.
	var far := _rower(w, "", 1.5)
	far.at = Vector3(1.0, 3.0, 1.0) * WorldData.CELL
	_check(actions.cargo(far, v.id) == null, "out of reach, no hand in the cargo")
	var record := Vessels.cargo_record(v)
	_check(record[0] == v.id and record[1] is Dictionary and record[1].slots.size() == 6, "the clients are told [id, slots]")
	# The save keeps it; a raft still empty is saved without it.
	var again := Vessels.new()
	again.from_list(JSON.parse_string(JSON.stringify(actions.vessels.to_list())))
	_check(again.of(v.id).items.count("materials:planks") == 5, "the world's save keeps what a boat carries")
	var raft := again.launch(RAFT, Vector3.ZERO, 0.0, 1)
	_check(raft.items.slots.size() == 2 and not again.to_list().back().has("items"), "an empty raft is saved without cargo")
	# A laden chest goes into a cargo, a laden raft does not, nor a bag that holds one (WA-082): else they nest without end.
	var stones := Inventory.new(2)
	stones.add("resources:stone", 3)
	var things: Dictionary = stones.to_dict()
	var hands := Inventory.new(3)
	hands.add("tools:chest", 1, 0, things)
	hands.add(RAFT, 1, 0, things)
	var packed := Inventory.new(2)
	packed.add(RAFT, 1, 0, things)
	hands.add("tools:chest", 1, 0, packed.to_dict())
	_check(hands.put_into(0, raft.items, 0) and raft.items.contents(0) != null, "a laden chest goes into a raft's cargo")
	_check(not hands.put_into(1, raft.items, 1) and hands.move_slot(1, raft.items) == 0 and hands.contents(1) != null
		and raft.items.slots[1] == null, "a laden raft does not, and stays in the bag")
	_check(not hands.put_into(2, raft.items, 1) and hands.move_slot(2, raft.items) == 0, "nor what holds a laden raft")
	_check(not raft.items.put_into(0, hands, 1) and raft.items.contents(0) != null, "nor by a swap")
	_check(hands.add(RAFT, 1) == 1 and hands.slots[0][0] == RAFT and hands.move_slot(0, raft.items) == 1, "an empty raft does")
	raft.items.slots = [null, null]
	# A load slows it (user 2026-12-20): planks weigh, the pace is lower, never below the share.
	ch.cargo_kg = hold.weight()
	var full: float = Items.get_item(BOAT).cargo.full
	_check(ch.cargo_kg > 0.0 and ch.vessel_pace() < WorldActions.vessel_of(BOAT)
		and is_equal_approx(ch.cargo_slow(BOAT, full * 3.0), 1.0 - Items.get_item(BOAT).cargo.slow),
		"a laden boat goes slower: %.2f of %.2f" % [ch.vessel_pace(), WorldActions.vessel_of(BOAT)])
	actions.step_boats(0.1, [ch])
	_check(is_equal_approx(ch.cargo_kg, hold.weight()), "the rules keep what the rower's vessel carries")
	# Laden it is taken up like a chest with things, and launched again it carries them.
	ch.facing = Vector2i(1, 0)
	actions.boat(ch)
	ch.update(0.1)
	_check(ch.vessel == 0, "ashore")
	ch.at = Vector3(v.at.x, ch.at.y, v.at.z) + Vector3(1.5, 0.0, 0.0) * WorldData.CELL
	_check(actions.take_vessel(ch, v.id) and actions.vessels.list.is_empty() and ch.inventory.count(BOAT) == 1,
		"a laden boat is taken into the bag")
	var at_bag: int = ch.inventory.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == BOAT)
	var inside = ch.inventory.open(at_bag)
	_check(inside != null and inside.count("materials:planks") == 5 and ch.inventory.slot_weight(at_bag) > Items.weight(BOAT),
		"with its things in it, which weigh with it")
	ch.at = Vector3(2.5, 3.0, 8.5) * WorldData.CELL
	ch.hands = [BOAT, ""]
	ch.facing = Vector2i(1, 0)
	actions.boat(ch)
	var again2: Dictionary = actions.vessels.of(ch.vessel)
	_check(not again2.is_empty() and again2.items.count("materials:planks") == 5 and ch.inventory.count(BOAT) == 0,
		"launched again it carries them")
	# Another's water: the stranger may not reach into a vessel moored there.
	var w2 := _lake()
	var a := _rower(w2, RAFT)
	var b := _rower(w2, "", 9.5)
	var acts := _actions(w2, [a, b])
	var land := OwnersChests.new()
	land.owner = a
	acts.territory = land
	acts.boat(a)
	var r: Dictionary = acts.vessels.of(a.vessel)
	b.at = a.at + Vector3(0.0, 0.0, 1.0) * WorldData.CELL
	_check(acts.cargo(a, r.id) != null and acts.cargo(b, r.id) == null, "on the owner's water only the owner reaches into it")
	# The cargo spoils as in the open.
	var fish := FISH
	r.items.add(fish, 1)
	var k: int = r.items.slots.find_custom(func(x: Variant) -> bool: return x != null)
	var fresh: float = r.items.freshness(k)
	acts.vessels.spoil(0.5, false)
	_check(fresh > 0.0 and r.items.freshness(k) < fresh, "what a vessel carries spoils: %.2f -> %.2f" % [fresh, r.items.freshness(k)])


class OwnersChests extends RefCounted:
	var owner

	func may(who, _c: Vector3i, _action: String) -> bool:
		return who == owner


## A vessel's shadows on itself (HullShade, drawn as ChunkMesher.SHADED_VOXEL): an 8 by 8 floor with a wall 3 high
## along its east edge. The sun 45° up in the east shades the floor up to 3 voxels from the wall and no farther; from
## the west it shades nothing (the wall's inside faces it, nothing stands before it); straight up nothing; the
## wall's outside and its top can never be shaded; a way is worked out a few faces a call to the same faces.
func _test_hull_shade() -> void:
	var m = VoxelModel.new()
	for x in 8:
		for z in 8:
			m.set_voxel(Vector3i(x, 0, z), Color(0.5, 0.3, 0.1))
	for z in 8:
		for y in range(1, 4):
			m.set_voxel(Vector3i(7, y, z), Color(0.5, 0.3, 0.1))
	var h = HullShade.new(m, 1.0)
	_check(h.low == 1.0 and h.top == 4.0, "the lowest face it may shade is the floor's top, over the water")
	# The mesh's faces: which quad is each voxel's top, the wall's outside (+x) and its inside (-x).
	var face := {}
	for i in h._faces.size():
		face[h._faces[i]] = i
	var east := HullShade.key_of(Vector3(1.0, 1.0, 0.0).normalized())
	_check(HullShade.way_of(east).distance_to(Vector3(1.0, 1.0, 0.0).normalized()) < 0.001, "a way keeps to its key")
	var shaded: PackedInt32Array = h.shaded(east)
	var near_ok := true
	var far_ok := true
	for x in 7:
		var top: int = face[Vector4i(x, 0, 4, 2)]
		if x >= 4:
			near_ok = near_ok and shaded.has(top)
		else:
			far_ok = far_ok and not shaded.has(top)
	_check(near_ok, "the sun from the east shades the floor beside the wall")
	_check(far_ok, "and not the floor farther than the wall's shadow reaches")
	_check(not h._open.has(face[Vector4i(7, 2, 4, 0)]) and not h._open.has(face[Vector4i(7, 3, 4, 2)])
		and not h._open.has(face[Vector4i(7, 2, 4, 1)]), "the wall's outside, its top and its inside are never shaded")
	_check(h.shaded(HullShade.key_of(Vector3(-1.0, 1.0, 0.0).normalized())).is_empty(), "the sun from the west shades nothing")
	_check(h.shaded(HullShade.key_of(Vector3.UP)).is_empty(), "the sun straight up shades nothing")
	_check(h.shaded(HullShade.key_of(Vector3(0.0, -1.0, 0.0))).is_empty(), "nor a light under the horizon")
	var g = HullShade.new(m, 1.0)
	var calls := 0
	var part = null
	while part == null and calls < 100:
		part = g.shaded(east, 5)
		calls += 1
	_check(calls > 1 and part == shaded, "a way worked out a few faces a call comes to the same faces")
	var arrays: Array = h.shaded_arrays(shaded)
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var flag := int(uv2[shaded[0] * 4].x) / 16384
	_check((flag & ChunkMesher.SHADED_VOXEL) != 0, "a shaded face carries the flag the world shader reads")


## What Boats reads of the game: no vessel of the player's own, the sun in the south-east.
class BoatsGame extends RefCounted:
	var low_mat: Material = null
	var sky := {"to_sun": Vector3(0.4, 0.8, 0.4).normalized()}
	var character := {"vessel": 0}
	var player := {"position": Vector3.ZERO}
	var effects = self

	func boat_wakes(_list: Array) -> void:
		pass


## Every mesh of a vessel (the hull, the copies casting its shadow, the oars, the sack or the bundle of its cargo) is
## culled by a box round where the shaders draw it, on a lake 10 world units up, in the default view and in a turned
## and a low one: moored, rowed straight and turning a quarter, moored again as the sun sets, borne up. The boxes of one
## lying still are not fitted again. The sack at the bow and the oars were culled on a phone held across, whose picture
## shows less than the lake's height under the vessel (2026-12-22).
func _test_cull_boxes() -> void:
	var hold := Inventory.new(6)
	hold.add("materials:planks", 2)
	var game := BoatsGame.new()
	var boats = Boats.new(game)
	for item: String in [BOAT, RAFT]:
		var at := Vector3(4.0, 10.44, 6.0)
		var turn := 0.0
		boats.take([1, item, at, turn, 1])
		boats.take_cargo([1, hold.to_dict()])
		var one: Dictionary = boats.vessels[1]
		_check(one.sack.visible and _out_of_box(one.node).is_empty(), "%s: the cargo has its box as soon as it is told" % item)
		for view: Vector2 in [Vector2.ZERO, Vector2(PI * 0.75, 0.25), Vector2(-PI / 4.0, -1.0)]:
			PixelView.set_view(view.x, view.y)
			PixelView.box_views = [PixelView.view_of(view.x, view.y)]
			var out := {}
			# Under a stroke long: the oars' splash at the next one needs the scene.
			one.phase = 0.0
			one.stroke = 0.0
			for i in 90:
				if i in range(1, 7):
					at += Vector3(0.1, 0.0, 0.05)
					turn += PI / 6.0 if i >= 4 else 0.0
				elif i == 80:
					at.y += 2.0
				boats.take([1, item, at, turn, 1])
				game.sky.to_sun = Vector3(0.4, 0.8 - 0.013 * clampi(i - 6, 0, 65), 0.4).normalized()
				boats._process(0.05)
				out.merge(_out_of_box(one.node))
			_check(one.phase > 0.0 and out.is_empty(), "%s, view %s: drawn outside their cull boxes: %s" % [item, view, out.keys()])
			var fitted: Array = one.fitted
			boats._process(0.05)
			_check(is_same(fitted, one.fitted), "%s, view %s: lying still its boxes are kept" % [item, view])
		boats.take_gone(1)
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]
	game.effects = null
	boats.free()


## The meshes of `part` (lying at `parent`) and under it that the shaders draw, sheared, outside the box they are
## culled by: {their name: their box}.
func _out_of_box(part: Node3D, parent := Transform3D.IDENTITY) -> Dictionary:
	var out := {}
	var to_world := parent * part.transform
	var m := part as MeshInstance3D
	if m != null:
		var own := m.mesh.get_aabb()
		var box := (to_world * (m.custom_aabb if m.custom_aabb.has_volume() else own).grow(m.extra_cull_margin)).grow(0.001)
		for i in 8:
			if not box.has_point(PixelView.shear(to_world * own.get_endpoint(i))):
				out[str(part.name)] = own
	for c: Node3D in part.get_children():
		out.merge(_out_of_box(c, to_world))
	return out


## A boat stays the way it was last rowed when its rower leaves it, though its record follows them but twice a second; in
## one's own world too, where the server takes the body told as it is and is told the way it is turned (LocalHost.steer).
func _test_left_as_rowed() -> void:
	var w := _lake()
	var ch := _rower(w, BOAT)
	var actions := _actions(w, [ch])
	actions.boat(ch)
	var v: Dictionary = actions.vessels.of(ch.vessel)
	ch.at = Vector3(11.0, ch.at.y / WorldData.CELL, 8.5) * WorldData.CELL
	ch.body.heading = 2.0
	_check(absf(v.turn - 2.0) > 0.1, "rowed on, its record is behind: %.2f" % v.turn)
	var at := ch.at
	actions.leave_boat(ch, Vector3(2.5, 3.0, 8.5) * WorldData.CELL)
	_check(is_equal_approx(v.turn, 2.0) and v.at == at, "left, it lies the way it was rowed: %.2f" % v.turn)
	var host := LocalHost.new(Session.new(w, null, Clock.new(), Rules.new(), Placed.new()))
	host.join()
	host.check_own_moves(false)
	host.steer(1.2)
	_check(is_equal_approx(host.player.body.heading, 1.2), "a body told is turned as the client's is")
	host.check_own_moves(true)
	host.steer(0.3)
	_check(is_equal_approx(host.player.body.heading, 1.2), "one walked again on the server is turned there")


## What lies by a hull (Boats.keels, covers): as far past its side as asked, whichever way it points, and what stands up the
## screen into it from below.
func _test_covers() -> void:
	var game := BoatsGame.new()
	var boats = Boats.new(game)
	boats.take([1, BOAT, Vector3(4.0, 1.0, 4.0), PI * 0.5, 0])
	boats.take([2, RAFT, Vector3(200.0, 1.0, 4.0), 0.0, 0])
	var by: Array = boats.keels()
	_check(by.size() == 1, "the hulls near the player: %d" % by.size())
	var hull := Vessels.hull_of(BOAT) * WorldData.CELL
	var up := Vector3(PixelView.up.x, 0.0, PixelView.up.y)
	var mid := Vector3(4.0, 0.5, 4.0)
	for r: Array in [[Vector3.ZERO, 0.0, 0.0, true], [Vector3(hull.y - 0.05, 0.0, 0.0), 0.0, 0.0, true], [Vector3(hull.y + 0.1, 0.0, 0.0), 0.0, 0.0, false],
			[Vector3(hull.y + 0.1, 0.0, 0.0), 0.2, 0.0, true], [-up * (hull.x + 0.5), 0.0, 0.0, false], [-up * (hull.x + 0.5), 0.0, 1.0, true],
			[up * (hull.x + 0.5), 0.0, 1.0, false], [-up * (hull.x + 1.5), 0.0, 1.0, false]]:
		_check(Boats.covers(by, mid + r[0], r[1], r[2]) == r[3], "%s off its middle, %.1f past it, %.1f tall: %s" % r)
	_check(not Boats.covers([], mid, 1.0), "no hull covers nothing")
	boats.free()
