extends "res://src/shared/game/hands/actions_pond.gd"
## Rafts and boats (plan/backlog.md; decision 178, answer 4Б). An item with `vessel` held
## in the hand is launched by the action button facing open water near the feet: it
## leaves the bag and floats there (Vessels), and the one who held it sits in it and rows
## (Character.riding, vessel, seat 0; Body.vessel: afloat at the item's share of the
## walking pace, its oars come with it). The action button facing a vessel with a seat free boards it: the first aboard
## rows, a second is carried (seat 1) wherever the rower takes it. The action button
## facing the shore steps ashore and leaves the vessel moored where it floats (a rower
## leaving hands the oars to the one carried). A tap on a vessel with a seat free sits in it
## (board_vessel, decision 293: walked up to first, FarTap); one no one sits in is taken back
## up into the bag from its card or the bag's window (take_vessel), with what it carries as a chest with things
## (its `cargo` slots, Vessels, put in and taken out like a chest's: cargo, the bag window),
## and launched again it carries them still. Water freezing under a vessel puts its
## riders on the nearest shore (step_boats); a death leaves the vessel where it floats.
## The jump button afloat leaps off (jump_off, plan/backlog.md answer 3): onto the shore
## near, else into the open water beside, the vessel left moored where it floats; the
## action button facing it from the water boards it again.
## A river's current (Currents, answer 5А) carries a body in its water or afloat
## (Character.flow, Body.flow: a raft rows up it slowly, a boat well), and the
## things lying in its water near the players (step_drift).

const Body := preload("res://src/shared/game/player/body.gd")
const VesselsScript := preload("res://src/shared/game/placed/vessels.gd")

## How far ahead of the body water is looked for to launch on (cells, half a cell at a
## time), and how far the water's surface may be under or over the feet.
const LAUNCH_REACH := 2.0
const LAUNCH_DROP := 1.6
## How far from the point a cell ahead of the body a vessel can be boarded (world units),
## and how far from the body one can be taken up, and sat in by a tap (its hull, board_vessel).
const BOARD_REACH := 0.9
const TAKE_REACH := 2.0
## Where the one carried sits behind the rower, in cells along the vessel.
const BACK_SEAT := 0.6
## How far past the edge of a vessel's hull in front (Body.hull_reach) the shore is looked
## for (cells), and how far round it when the vessel no longer floats.
const ASHORE_PAST := [0.55, 1.05, 1.55]
const ASHORE_ROUND := 3
## How far round the vessel's hull (cells, past Body.HULL round its middle) a jump off it
## finds the shore, and how far past the hull's edge a jump into open water lands.
const JUMP_SHORE := 2
const JUMP_OUT := 1.0
## A spot in the shallows counts this much farther (cells) than one on dry ground.
const WADE_FARTHER := 1.0
## Seconds between two looks at whether the vessels still float (step_boats), and
## between two moves of the things the rivers carry (step_drift).
const BOATS_EVERY := 0.5
const DRIFT_EVERY := 0.5
## The things lying in a river this many chunks round a player drift.
const DRIFT_CHUNKS := 1

## The vessels on the water (Vessels), the session's.
var vessels = VesselsScript.new()
## A body the rules ask where a hull floats and where one stands (its world is the
## world's), made when first asked for.
var _probe_body = null
var _boats_wait := 0.0
var _drift_wait := 0.0
## The currents of the rivers (Currents), null where none run (a client's copy).
var currents = null


## The share of the walking pace vessel item `id` goes at, 0 for a thing that is no vessel.
static func vessel_of(id: String) -> float:
	return float(Items.get_item(id).get("vessel", {}).get("speed", 0.0)) if id != "" and Items.has(id) else 0.0


## The id of the vessel `who` sits in, 0 on foot (or for one who cannot ride).
static func vessel_id(who) -> int:
	var v: Variant = who.get("vessel")
	return v if v is int else 0


func _probe():
	if _probe_body == null:
		_probe_body = Body.new()
	_probe_body.world = world
	return _probe_body


## The probe body (_probe) holding the hull of vessel item `item` pointing `turn` (radians).
func _hull_probe(item: String, turn: float):
	var probe = _probe()
	probe.hull = VesselsScript.hull_of(item)
	probe.heading = turn
	return probe


## Whether vessel `v` floats where it is, its whole hull on the water.
func _afloat(v: Dictionary) -> bool:
	return _hull_probe(v.item, v.turn).floats(v.at)


## The way `who` faces, of length 1 (ZERO for none).
static func _way(who) -> Vector2:
	var dir := Vector2(who.facing_step())
	return dir.normalized() if dir != Vector2.ZERO else Vector2.ZERO


## What the action button does about a vessel: "launch" (a vessel in the hand, open water
## in front), "board" (a vessel with a seat free in front), "ashore" (afloat, ground in
## front), "" for nothing.
func boat_kind(who) -> String:
	if vessel_id(who) != 0:
		return "ashore" if ashore_spot(who).is_finite() else ""
	if vessel_of(who.held()) > 0.0 and who.inventory.count(who.held()) > 0 and launch_spot(who).is_finite():
		return "launch"
	if not boarded(who).is_empty():
		return "board"
	return ""


## Where a vessel launched by `who` floats (the rower's feet, world units): the first
## spot ahead on the half-cell grid, the vessel held pointing that way (LAUNCH_REACH past
## the hull's half length), with its whole hull on open water whose surface is within
## LAUNCH_DROP of the feet; INF for none.
func launch_spot(who, way := Vector2.ZERO, item := "") -> Vector3:
	var dir := way.normalized() if way != Vector2.ZERO else _way(who)
	if dir == Vector2.ZERO:
		return Vector3.INF
	if item == "":
		item = who.held()
	var probe = _hull_probe(item, atan2(dir.x, dir.y))
	var p: Vector3 = who.position / CELL
	var seen := {}
	for i in range(1, int((LAUNCH_REACH + probe.hull.y) * 2.0) + 1):
		var c := (Vector2(p.x, p.z) + dir * (i * 0.5)).snapped(Vector2(0.5, 0.5))
		if seen.has(c):
			continue
		seen[c] = true
		var x := floori(c.x)
		var z := floori(c.y)
		var bits: int = world.water_col(x, z)
		if bits == 0:
			continue
		var top := WorldData.top_level(bits)
		if world.get_cell(x, top + 1, z) != Mat.AIR:
			continue
		var surface: float = top + world.water_top(top)
		if absf(surface - p.y) > LAUNCH_DROP:
			continue
		var at := Vector3(c.x, surface - Body.DECK, c.y) * CELL
		if probe.floats(at) and not probe.blocked(at + Vector3(0.0, 0.05 * CELL, 0.0)) \
				and vessels.near(at, CELL).is_empty():
			return at
	return Vector3.INF


## Where `who` can launch a vessel from the bag (the inventory's button): the water in
## front first, else the nearest way round of the eight, for vessel item `item` (the one
## held for ""); [spot, way] or [] for none.
func launch_near(who, item := "") -> Array:
	var ways: Array[Vector2] = [_way(who)]
	for i in 8:
		ways.append(Vector2.from_angle(i * PI / 4.0))
	for w: Vector2 in ways:
		if w == Vector2.ZERO:
			continue
		var at := launch_spot(who, w, item)
		if at.is_finite():
			return [at, w.normalized()]
	return []


## Launches vessel `item` from `who`'s bag on the water nearest (launch_near) and sits
## them in it; false when it cannot be (none in the bag, no water near, already afloat).
func launch_from_bag(who, item: String) -> bool:
	if vessel_of(item) <= 0.0 or vessel_id(who) != 0 or who.is_dead() or who.inventory.count(item) < 1:
		return false
	var near := launch_near(who, item)
	if near.is_empty() or not _may(who, _cell_of(near[0]), "build"):
		return false
	_launch(who, item, near[0], near[1])
	return true


## The vessel in front of `who` (a cell ahead, within BOARD_REACH) with a seat free that
## still floats, {} for none.
func boarded(who) -> Dictionary:
	var dir := _way(who)
	if dir == Vector2.ZERO:
		return {}
	var ahead: Vector3 = who.position + Vector3(dir.x, 0.0, dir.y) * CELL
	var v: Dictionary = vessels.near(ahead, BOARD_REACH)
	if v.is_empty() or riders(v.id).size() >= VesselsScript.seats(v) or not _afloat(v):
		return {}
	return v


## Sits `who` on foot in vessel `id`, tapped (decision 293), its hull within TAKE_REACH of them; false when it does not float
## or has no seat free.
func board_vessel(who, id: int) -> bool:
	var v: Dictionary = vessels.of(id)
	if v.is_empty() or vessel_id(who) != 0 or who.is_dead() or not in_step(v, who.position):
		return false
	return riders(id).size() < VesselsScript.seats(v) and _afloat(v) and _take_seat(who, v)


## Whether one whose feet are at `from` (world units) steps into vessel `v` from there.
static func in_step(v: Dictionary, from: Vector3) -> bool:
	return VesselsScript.far_to(v, from) <= TAKE_REACH and absf(v.at.y - from.y) <= 2.0


## Sits `who` on the free seat of vessel `v`: the rower's, else behind them; false where they may not.
func _take_seat(who, v: Dictionary) -> bool:
	var seat := 0 if riders(v.id).is_empty() else 1
	# Rowing a vessel off another's land is taking it: the rower's seat needs the
	# right to build there; a passenger beside its rower needs none.
	if seat == 0 and not _may(who, _cell_of(v.at), "build"):
		return false
	_sit(who, v, seat)
	return true


## The ones sitting in vessel `id`, the rower first.
func riders(id: int) -> Array:
	var out := []
	for p in people:
		if vessel_id(p) == id and not p.is_dead():
			if p.seat == 0:
				out.push_front(p)
			else:
				out.append(p)
	return out


## Where `who` afloat steps ashore (feet, world units): ground in front, just past the
## hull's edge that way (ASHORE_PAST), a body stands on, up to two levels over the water;
## INF for none.
func ashore_spot(who) -> Vector3:
	var dir := _way(who)
	if dir == Vector2.ZERO:
		return Vector3.INF
	var p: Vector3 = who.position / CELL
	var mid := Vector2(p.x, p.z)
	var reach := Body.HULL
	var v: Dictionary = vessels.of(vessel_id(who))
	if not v.is_empty():
		mid = Vector2(v.at.x, v.at.z) / CELL
		reach = _hull_probe(v.item, v.turn).hull_reach(dir, v.turn)
	for past: float in ASHORE_PAST:
		var c := mid + dir * (reach + past)
		var at := _stand_at(floori(c.x), floori(c.y), p.y)
		if at.is_finite():
			return at
	return Vector3.INF


## Where a body stands in column x, z (feet, world units) on ground from a level under
## `y` (cells) to two over it, not in water; INF for none.
func _stand_at(x: int, z: int, y: float) -> Vector3:
	var probe = _probe()
	var mid := Vector3(x + 0.5, y, z + 0.5)
	var top: float = probe._ground_top(mid, y - 0.5, y + 2.5)
	if top == -INF:
		return Vector3.INF
	var at := Vector3(mid.x, top, mid.z) * CELL
	if world.get_cell(x, floori(top + 0.001), z) == Mat.WATER or probe.blocked(at) or not probe.standing(at):
		return Vector3.INF
	return at


## Where `who` afloat leaps by the jump button (feet, world units): the shore in front
## (ashore_spot), else the nearest ground a body stands on, dry or in the shallows,
## within JUMP_SHORE columns round the hull, else open water JUMP_OUT cells past its edge the way they face (or any
## way round); INF for none.
func jump_spot(who) -> Vector3:
	if vessel_id(who) == 0:
		return Vector3.INF
	var at := ashore_spot(who)
	if at.is_finite():
		return at
	var p: Vector3 = who.position / CELL
	var v: Dictionary = vessels.of(vessel_id(who))
	var probe = _hull_probe(v.get("item", ""), v.get("turn", 0.0))
	var mid := Vector2(v.at.x, v.at.z) / CELL if not v.is_empty() else Vector2(p.x, p.z)
	var ring := JUMP_SHORE + ceili(maxf(probe.hull.x, probe.hull.y) - Body.HULL)
	var best := INF
	for dz in range(-ring, ring + 1):
		for dx in range(-ring, ring + 1):
			var spot := _wade_at(floori(mid.x) + dx, floori(mid.y) + dz, p.y)
			if not spot.is_finite():
				continue
			# Dry ground before the shallows a little farther.
			var far: float = spot.distance_to(who.position) / CELL + (WADE_FARTHER if _probe().depth_at(spot) > 0.0 else 0.0)
			if far < best:
				best = far
				at = spot
	if at.is_finite():
		return at
	var ways: Array[Vector2] = [_way(who)]
	for i in 8:
		ways.append(Vector2.from_angle(i * PI / 4.0))
	for w: Vector2 in ways:
		if w == Vector2.ZERO:
			continue
		var c: Vector2 = mid + w * (probe.hull_reach(w, probe.heading) + JUMP_OUT)
		var x := floori(c.x)
		var z := floori(c.y)
		var bits: int = world.water_col(x, z)
		if bits == 0 or world.frozen_at(x, z):
			continue
		var top := WorldData.top_level(bits)
		var surface: float = top + world.water_top(top)
		if absf(surface - p.y) > LAUNCH_DROP or world.get_cell(x, top + 1, z) != Mat.AIR:
			continue
		var spot := Vector3(c.x, p.y, c.y) * CELL
		if not _probe().blocked(spot):
			return spot
	return Vector3.INF


## Where a body lands in column x, z (feet, world units) leaping off a vessel whose deck
## is at `y` (cells): on ground from a level under it to two over it, in water no deeper
## than wading (Body.WADE: the shallows count as the shore); INF for none.
func _wade_at(x: int, z: int, y: float) -> Vector3:
	var probe = _probe()
	var mid := Vector3(x + 0.5, y, z + 0.5)
	var top: float = probe._ground_top(mid, y - 0.5, y + 2.5)
	if top == -INF:
		return Vector3.INF
	var at := Vector3(mid.x, top, mid.z) * CELL
	if probe.blocked(at) or not probe.standing(at) or probe.depth_at(at) > Body.WADE:
		return Vector3.INF
	return at


## The jump button afloat: `who` leaps off the vessel they sit in to jump_spot, which
## stays moored where it floats (leave_boat); false when not afloat or nowhere to land.
func jump_off(who) -> bool:
	if vessel_id(who) == 0 or who.is_dead():
		return false
	var at := jump_spot(who)
	if not at.is_finite():
		return false
	leave_boat(who, at)
	return true


## The action button about a vessel (see boat_kind): launches the one in the hand and
## sits `who` in it, boards the one in front, or puts them ashore. {} for nothing.
func boat(who) -> Dictionary:
	match boat_kind(who):
		"launch":
			var item: String = who.held()
			var at := launch_spot(who)
			if not _may(who, _cell_of(at), "build") or not _launch(who, item, at, _way(who)):
				return {}
			return _work(board_swing(item), "", at)
		"board":
			var v := boarded(who)
			return _work(board_swing(v.item), "", v.at) if _take_seat(who, v) else {}
		"ashore":
			var at := ashore_spot(who)
			var swing := board_swing(who.riding)
			leave_boat(who, at)
			return _work(swing, "", at)
	return {}


## Seconds of the hands a launch, a boarding or a step ashore of vessel item `item` takes
## (its `vessel.board_swing`).
static func board_swing(item: String) -> float:
	return Items.get_item(item).get("vessel", {}).get("board_swing", ContentSchema.default_of("items", "vessel.board_swing"))


## Puts vessel `item` out of `who`'s bag on the water at `at`, turned along `dir`, and
## sits them in it to row; false when the bag has none.
func _launch(who, item: String, at: Vector3, dir: Vector2) -> bool:
	# The first of them in the bag; one taken up laden carries its things again.
	var inv = who.inventory
	var k: int = inv.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == item)
	var taken = inv.take_slot(k, 1) if k >= 0 else null
	if taken == null:
		return false
	var v: Dictionary = vessels.launch(item, at, atan2(dir.x, dir.y), _number(who))
	if v.items != null and Inventory.held(taken) is Dictionary:
		v.items.from_dict(Inventory.held(taken))
	_sit(who, v, 0)
	return true


## The cell a vessel at `at` (world units) floats in: the land rights there are its.
static func _cell_of(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x / CELL), floori(at.y / CELL), floori(at.z / CELL))


## Sits `who` in vessel `v` on seat `seat`, their body where that seat is.
func _sit(who, v: Dictionary, seat: int) -> void:
	who.riding = v.item
	who.vessel = v.id
	who.seat = seat
	if seat == 0:
		_row(who, v)
	who.move_to(seat_at(v, seat))
	_set_off(who, v)
	_told(who)


## `who` rows vessel `v` now: it is theirs, on their map wherever it is (Vessels.take_oars).
func _row(who, v: Dictionary) -> void:
	vessels.take_oars(v, _number(who))


## The number of `who` for whose a vessel is; a figure without one rows nobody's.
static func _number(who) -> int:
	return who.get("id") if who.get("id") is int else VesselsScript.NOBODY


## The body of `who` sits still in vessel `v`, pointing its way (Body.heading).
static func _set_off(who, v: Dictionary) -> void:
	if who.body != null:
		who.body.heading = v.turn
		who.body.glide = Vector2.ZERO


## Vessel `v` where `who` has rowed it, pointing the way they row it (Body.heading).
func _rowed(who, v: Dictionary) -> void:
	vessels.move(v, who.position, who.body.heading if who.body != null else v.turn)


## Tells the client of `who` at once that the vessel they sit in changed (Character.riding,
## vessel and seat come in their state): else they would row on over the ground.
static func _told(who) -> void:
	if who.has_signal("state_changed"):
		who.state_changed.emit()


## Where the feet of the one on seat `seat` of vessel `v` are (world units).
static func seat_at(v: Dictionary, seat: int) -> Vector3:
	if seat == 0:
		return v.at
	return v.at - Vector3(sin(v.turn), 0.0, cos(v.turn)) * BACK_SEAT * CELL


## Puts `who` off their vessel at `at` (world units); the vessel stays moored where it
## floats, a rower leaving hands it to the one carried.
func leave_boat(who, at: Vector3) -> void:
	var id := vessel_id(who)
	var v: Dictionary = vessels.of(id)
	var rowed: bool = who.seat == 0
	if rowed and not v.is_empty():
		_rowed(who, v)
	who.riding = ""
	who.vessel = 0
	who.seat = 0
	who.move_to(at)
	_told(who)
	if rowed and not v.is_empty():
		for p in riders(id):
			p.seat = 0
			_row(p, v)
			_set_off(p, v)
			_told(p)
			p.say("[now_you_are_rowing]")
			break


## Takes vessel `id` no one sits in, a step off `who` on foot (in_step), back up into the
## bag (on the ground there when the bag is full), laden with what it carries as a chest
## with things (user 2026-12-20: «берётся как сундук»; not when the bag is full then);
## false when it cannot be.
func take_vessel(who, id: int) -> bool:
	var v: Dictionary = vessels.of(id)
	if v.is_empty() or vessel_id(who) != 0 or who.is_dead() or not riders(id).is_empty():
		return false
	var p: Vector3 = who.position
	if not in_step(v, p):
		return false
	if not _may(who, _cell_of(v.at), "build"):
		return false
	if VesselsScript.laden(v):
		if who.inventory.add(v.item, 1, 0, v.items.to_dict()) < 1:
			who.nag("full", "[the_bag_is_full]")
			return false
		vessels.remove(id)
		who.say(Lang.line("[1_with_things]", [Items.title(v.item)]))
		return true
	vessels.remove(id)
	if who.give(v.item, 1) < 1:
		world.heap_drop(v.item, p, 1, 0.0)
		drops_changed.emit(WorldData.chunk_key(floori(p.x / CELL), floori(p.z / CELL)))
	return true


## The cargo (an Inventory) of vessel `id` when `who` may reach into it: alive, sitting in
## it or within a store's reach (STORE_REACH) of its hull (Vessels.far_to), with the right to the chests
## where it floats (Territory "chests"); null otherwise or for a vessel that carries nothing.
func cargo(who, id: int):
	var v: Dictionary = vessels.of(id)
	if v.is_empty() or v.get("items") == null or who.is_dead():
		return null
	if vessel_id(who) != id and (VesselsScript.far_to(v, who.position) > STORE_REACH + REACH_SLACK
			or absf(v.at.y - who.position.y) > 2.0):
		return null
	if not _may(who, _cell_of(v.at), "chests"):
		return null
	return v.items


## The vessels over `seconds` of play: each rowed goes where its rower is, turned the way
## they go; every BOATS_EVERY one that no longer floats (the water froze) puts its riders
## on the nearest shore (ASHORE_ROUND columns round), and the seats are put right (a
## rower gone hands the vessel to the one carried; a vessel gone, or too many aboard,
## leaves them in the water).
func step_boats(seconds: float, players: Array) -> void:
	for who in players:
		_feel_flow(who)
	step_drift(seconds, players)
	for v: Dictionary in vessels.list.values():
		var aboard := riders(v.id)
		if not aboard.is_empty() and aboard[0].seat == 0:
			# It goes where its rower goes, slower by what it carries (Character.vessel_pace).
			var rower = aboard[0]
			rower.cargo_kg = v.items.carried() if VesselsScript.laden(v) else 0.0
			_rowed(rower, v)
	_boats_wait -= seconds
	if _boats_wait > 0.0:
		return
	_boats_wait = BOATS_EVERY
	var seats := {}
	for who in players:
		var id := vessel_id(who)
		if id == 0 or who.is_dead():
			continue
		var v: Dictionary = vessels.of(id)
		var taken: Array = seats.get(id, [])
		seats[id] = taken
		if v.is_empty() or taken.size() >= VesselsScript.seats(v):
			who.riding = ""
			who.vessel = 0
			who.seat = 0
			_told(who)
			continue
		var was: int = who.seat
		who.seat = 1 if 0 in taken else (0 if who.seat == 0 or taken.has(1) else who.seat)
		if who.seat != was:
			_told(who)
		taken.append(who.seat)
		if not _afloat(v):
			leave_boat(who, _shore_near(who.position))
	for id: int in seats:
		if not 0 in seats[id]:
			for p in riders(id):
				p.seat = 0
				if not vessels.of(id).is_empty():
					_row(p, vessels.of(id))
					_set_off(p, vessels.of(id))
				_told(p)
				break


## The nearest place round `at` (world units, ASHORE_ROUND columns) a body stands on, `at`
## itself for none.
func _shore_near(at: Vector3) -> Vector3:
	var p := at / CELL
	var best := Vector3.INF
	for dz in range(-ASHORE_ROUND, ASHORE_ROUND + 1):
		for dx in range(-ASHORE_ROUND, ASHORE_ROUND + 1):
			var spot := _stand_at(floori(p.x) + dx, floori(p.z) + dz, p.y)
			if spot.is_finite() and (not best.is_finite() or spot.distance_to(at) < best.distance_to(at)):
				best = spot
	return best if best.is_finite() else at


## Sets the current `who` feels (Character.flow and their body's): the river's where
## their body is in the water or afloat, none elsewhere. The water is looked up where
## they are, not only taken from the body's last step: a player's body here is stepped
## only on the moves their client tells (Player.check_moves), so between them it may
## stand where the last move left it.
func _feel_flow(who) -> void:
	var f := Vector2.ZERO
	var body = who.get("body")
	if currents != null and body != null and not who.is_dead() \
			and not world.frozen_at(floori(who.position.x / CELL), floori(who.position.z / CELL)) \
			and (vessel_id(who) != 0 or body.afloat or body.water_depth > 0.0 \
				or (body.world != null and body.depth_at(who.position) > 0.0)):
		f = currents.at_point(who.position, CELL)
	who.flow = f
	if body != null:
		body.flow = f


## The things lying in open water within DRIFT_CHUNKS of a player, every DRIFT_EVERY:
## what lies over the bottom (left on the ice, which has thawed since: the owner's pick,
## 2026-12-03 audit SIM-112) sinks to it, and in a river each heap is carried along by
## the current at its column, as far as the water goes, and lies on the bottom where it
## comes to (frozen water holds them). A death's sack is not left to the water: Sacks.
func step_drift(seconds: float, players: Array) -> void:
	_drift_wait -= seconds
	if _drift_wait > 0.0:
		return
	_drift_wait = DRIFT_EVERY
	if world.water_frozen:
		return
	var keys := {}
	for who in players:
		var c := WorldData.chunk_key(floori(who.position.x / CELL), floori(who.position.z / CELL))
		for dz in range(-DRIFT_CHUNKS, DRIFT_CHUNKS + 1):
			for dx in range(-DRIFT_CHUNKS, DRIFT_CHUNKS + 1):
				keys[c + Vector2i(dx, dz)] = true
	var moves := []
	var changed := {}
	for key: Vector2i in keys:
		var list: Array = world.drops.get(key, [])
		for i in range(list.size() - 1, -1, -1):
			var d: Array = list[i]
			var p: Vector3 = d[1]
			var x := floori(p.x / CELL)
			var z := floori(p.z / CELL)
			if world.water_col(x, z) == 0 or world.frozen_at(x, z) or (d[0] == Items.SACK and d.size() > 4):
				continue
			# Anything (a sack of an old save, without its day, too) sinks straight down: the drop keeps its chunk.
			var bottom := floor_under(Vector3i(x, floori(p.y / CELL + 0.01), z))
			if p.y > bottom.y + CELL * 0.01:
				d[1] = Vector3(p.x, bottom.y, p.z)
				world.note_drop(x, z, d)
				changed[key] = true
				continue
			# Things lying loose drift (a heap of a quality too), not a sack or a worn tool.
			if currents == null or not (d[3] is int or d[3] is Dictionary and not d[3].has("worn")) or d.size() > 4:
				continue
			var v: Vector2 = currents.at(x, z)
			if v == Vector2.ZERO:
				continue
			var to := p + Vector3(v.x, 0.0, v.y) * DRIFT_EVERY * CELL
			var nx := floori(to.x / CELL)
			var nz := floori(to.z / CELL)
			if world.water_col(nx, nz) == 0 or world.frozen_at(nx, nz):
				continue
			var lie := floor_under(Vector3i(nx, floori(p.y / CELL + 0.01) + 1, nz))
			if absf(lie.y - p.y) > CELL * 1.01:
				continue
			moves.append([key, i, Vector3(to.x, lie.y, to.z)])
	for m: Array in moves:
		var key: Vector2i = m[0]
		var d: Array = world.take_drop(key, m[1])
		world.add_drop(d[0], m[2], d[2], d[3])
		changed[key] = true
		changed[WorldData.chunk_key(floori(m[2].x / CELL), floori(m[2].z / CELL))] = true
	for key: Vector2i in changed:
		drops_changed.emit(key)

