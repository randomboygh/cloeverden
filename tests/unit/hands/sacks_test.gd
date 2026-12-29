extends "res://tests/unit/test_case.gd"
## Sacks of deaths lying where nobody gets to them (src/shared/game/placed/sacks.gd, backlog 2р item 3): laid on
## the floor at the feet, taken on from deep water, from under the ice, from lava and from cells built over
## to the nearest dry cell a way leads to, or onto the land over the walls round them; floating where no
## land is near. The search goes a share of a frame at a time, behind the death screen too, and the marks
## of the owner follow the sack.
## Then the way back to one's own (item 5): what is said of a sack (SackWay: metres and kilometres, lower or higher, how
## long it lies), which sacks have a mark and which the player put away (Markers.put_sack_off, kept in the save), where a
## mark stands at the screen's edge and which way its tip looks (WayMarks), the light and the sparks of the first
## minutes after a death (WayBack, Effects.lead). In the game itself: save_test, _sack_way.

const Sacks := preload("res://src/shared/game/placed/sacks.gd")
const Runner := preload("res://src/server/runner.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PointWay := preload("res://src/client/ui/map/point_way.gd")
const SackWay := preload("res://src/client/ui/map/sack_way.gd")
const WayMarks := preload("res://src/client/ui/map/way_marks.gd")
const WayBack := preload("res://src/client/view/marks/way_back.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const CELL := WorldData.CELL
const LOOT := "resources:branch"
## The level of the feet on the ground of `_stone`: its top cell is one lower.
const TOP := 10
## A screen and the room a mark takes round its middle (the way back).
const SCREEN := Vector2(400, 800)
const LO := Vector2(-18, -30)
const HI := Vector2(18, 30)


func run() -> void:
	_test_floor()
	_test_lake()
	_test_shallow()
	_test_sea()
	_test_lava()
	_test_walls()
	_test_built_over()
	_test_shut_in()
	_test_ice()
	_test_shares()
	_test_marks()
	_test_taken()
	_test_unmade()
	_test_void()
	_test_way_words()
	_test_way_marked()
	_test_way_put_off()
	_test_pins()
	_test_way_edge()
	_test_way_parts()
	_test_way_tip()
	_test_way_light()
	_test_way_sparks()
	_test_way_in_the_world()


## Ground of stone `size` cells square, one stands on it at level TOP, all of it made (Chunk.final).
func _stone(size: int) -> WorldData:
	var w := WorldData.new(40, Vector2i(size, size))
	_fill(w, func(_x: int, _z: int) -> bool: return true, 0, TOP - 1, Mat.STONE)
	# As the generator leaves it: its own ground, not built.
	for c: WorldData.Chunk in w.chunks.values():
		c.final = true
		c.wild.fill(w.all_bits)
	return w


## Puts material `m` into the levels `from`..`to` of the columns `inside` (x, z) takes.
func _fill(w: WorldData, inside: Callable, from: int, to: int, m: int) -> void:
	for key: Vector2i in w.chunks:
		for col in WorldData.LAYER:
			var x := (key.x << WorldData.SHIFT) + (col & WorldData.MASK)
			var z := (key.y << WorldData.SHIFT) + (col >> WorldData.SHIFT)
			if inside.call(x, z):
				for y in range(from, to + 1):
					w.set_cell(x, y, z, m)


## The columns within `r` cells of column x0, z0.
static func _round(x0: int, z0: int, r: float) -> Callable:
	return func(x: int, z: int) -> bool: return Vector2(x - x0, z - z0).length() < r


## The columns x0..x1, z0..z1 (ends in).
static func _box(x0: int, z0: int, x1: int, z1: int) -> Callable:
	return func(x: int, z: int) -> bool: return x >= x0 and x <= x1 and z >= z0 and z <= z1


## A session of world `w` with a player, number 1, standing at `at` (cells).
func _play(w: WorldData, at: Vector3) -> Array:
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.placed.read_footprints()
	var link := PlayerLink.new(s)
	link.who.id = 1
	link.who.player_name = "Аня"
	link.who.teleport(at * CELL)
	return [s, link]


## The player of `link` dies with a thing in the bag, in the tick of session `s`.
func _die(s: Session, link: PlayerLink) -> void:
	link.who.inventory.add(LOOT, 3)
	# Fed, the body would mend itself before it is looked at.
	link.who.vitals.satiety = 0.0
	link.who.vitals.health = 0.0
	s.step_players(0.05)


## The searches of session `s` go on till none is left.
func _search(s: Session) -> void:
	for i in 100000:
		s.sacks.step(2000)
		if not s.sacks.searching():
			return
	_check(false, "a search ends")


## The sacks are looked at (Session.step_things), and the searches go on to their end.
func _look(s: Session) -> void:
	s.look_at_sacks()
	_search(s)


## Where the sacks of world `w` lie, in cells.
static func _lying(w: WorldData) -> Array:
	var out := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			if d[0] == Items.SACK:
				out.append(d[1] / CELL)
	return out


## Whether the one sack of `w` lies at `at` (cells), and the marks of `who` say so.
func _lies(w: WorldData, who, at: Vector3) -> bool:
	var all := _lying(w)
	return all.size() == 1 and all[0].is_equal_approx(at) and who.sacks.size() == 1 and (who.sacks[0] / CELL).is_equal_approx(at) \
		and (not who.is_dead() or Vector3(who.death.sack[0], who.death.sack[1], who.death.sack[2]).is_equal_approx(at * CELL))


## In a house and in a cave the sack (and anything laid down) lies on the floor at the feet, not on the
## roof or on the hill over them.
func _test_floor() -> void:
	var w := _stone(48)
	_fill(w, _box(10, 10, 14, 14), TOP + 3, TOP + 3, Mat.STONE)
	_fill(w, _box(30, 30, 40, 40), TOP, TOP + 12, Mat.STONE)
	_fill(w, _box(32, 32, 34, 34), TOP, TOP + 2, Mat.AIR)
	var p := _play(w, Vector3(12.5, TOP, 12.5))
	var s: Session = p[0]
	var link: PlayerLink = p[1]
	_die(s, link)
	_search(s)
	_check(_lies(w, link.who, Vector3(12.5, TOP, 12.5)), "in a house the sack lies on its floor: %s" % [_lying(w)])
	link.who.revive(Vector3(12.5, TOP, 12.5) * CELL)
	s.actions.pick_up_near(link.who, s.actions.PICKUP_ALL)
	_check(link.who.inventory.count(LOOT) == 3 and _lying(w).is_empty() and link.who.sacks.is_empty(), "and is taken there")
	link.who.teleport(Vector3(33.5, TOP, 33.5) * CELL)
	_check((link.who.lay(LOOT, 1) / CELL).is_equal_approx(Vector3(33.5, TOP, 33.5)), "a thing laid in a cave lies on its floor")
	link.who.teleport(Vector3(33.5, TOP + 13, 33.5) * CELL)
	_check((link.who.lay(LOOT, 1) / CELL).is_equal_approx(Vector3(33.5, TOP + 13, 33.5)), "and on the hill over it, on the hill")
	link.leave()


## In a lake deeper than a man the sack goes to the nearest shore, with its day and whose it is; the owner's
## marks, the death screen and the clients are told of the new place, and it is taken there.
func _test_lake() -> void:
	var w := _stone(64)
	_fill(w, _round(30, 30, 12.0), TOP - 6, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(25.5, TOP - 1.4, 30.5))
	var s: Session = p[0]
	var link: PlayerLink = p[1]
	link.flush()
	_die(s, link)
	_search(s)
	var at := Vector3(18.5, TOP, 30.5)
	_check(_lies(w, link.who, at), "drowned in a lake, the sack lies on the nearest shore: %s, marked at %s" % [_lying(w), link.who.sacks])
	var d: Array = w.drops.get(WorldData.chunk_key(18, 30), [[]])[0]
	_check(d.size() == 6 and is_equal_approx(d[4], link.who.sack_ends[0]) and d[5].get("by") == 1 and d[5].get("name") == "Аня"
		and d[3] == [[LOOT, 3, 0, null, Items.NORMAL_QUALITY, ""]] or d.size() == 6 and d[3][0][0] == LOOT and d[3][0][1] == 3,
		"with what it holds, its day and whose it is: %s" % [d])
	var told := {}
	for bytes: PackedByteArray in link.flush():
		var m: Array = Protocol.decode(bytes)
		if m[0] == Protocol.YOU:
			told = m[1]
	_check(str(told.get("state", {}).get("death", {}).get("sack")) == str([at.x * CELL, at.y * CELL, at.z * CELL]), "the client is told where it lies: %s" % [
		told.get("state", {}).get("death", {}).get("sack")])
	var again := Survivor.new()
	again.from_dict(JSON.parse_string(JSON.stringify(link.who.to_dict())))
	_check(again.sacks.size() == 1 and (again.sacks[0] / CELL).is_equal_approx(at), "the save keeps the new place")
	link.who.revive(at * CELL)
	s.actions.pick_up_near(link.who, s.actions.PICKUP_ALL)
	_check(link.who.inventory.count(LOOT) == 3 and link.who.sacks.is_empty(), "taken there, it is no longer marked")
	# A bank two levels over the water is no shore for a swimmer, but the land over it takes the sack.
	_fill(w, _round(30, 30, 12.0), TOP - 2, TOP - 1, Mat.AIR)
	link.who.teleport(Vector3(25.5, TOP - 3.4, 30.5) * CELL)
	_die(s, link)
	_search(s)
	_check(_lies(w, link.who, at), "over a bank of two levels it lies on the land: %s" % [_lying(w)])
	link.leave()


## In water no deeper than a man the sack lies on the bottom, where it is waded to.
func _test_shallow() -> void:
	var w := _stone(48)
	_fill(w, _round(24, 24, 9.0), TOP - 2, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(24.5, TOP - 1.4, 24.5))
	_die(p[0], p[1])
	_search(p[0])
	_check(_lies(w, p[1].who, Vector3(24.5, TOP - 2, 24.5)), "in the shallows it lies on the bottom: %s" % [_lying(w)])
	_look(p[0])
	_check(_lies(w, p[1].who, Vector3(24.5, TOP - 2, 24.5)), "and stays there")
	p[1].leave()


## Out at sea, no land near, the sack floats where the bag was lost, and is not searched for again at every
## look; once there is land it goes there.
func _test_sea() -> void:
	var w := _stone(160)
	_fill(w, func(_x: int, _z: int) -> bool: return true, TOP - 6, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(80.5, TOP - 1.4, 80.5))
	var s: Session = p[0]
	var who = p[1].who
	_die(s, p[1])
	_search(s)
	var top: float = TOP - 1 + w.water_top(TOP - 1)
	_check(_lies(w, who, Vector3(80.5, top, 80.5)), "out at sea it floats: %s" % [_lying(w)])
	s.look_at_sacks()
	s.sacks.step(0)
	_check(not s.sacks.searching(), "it is not searched for again at every look")
	who.revive(Vector3(80.5, TOP - 1.4, 80.5) * CELL)
	s.actions.pick_up_near(who, s.actions.PICKUP_ALL)
	_check(who.inventory.count(LOOT) == 3, "one swimming by takes it")
	_die(s, p[1])
	_search(s)
	_fill(w, _box(90, 78, 95, 83), TOP - 6, TOP - 1, Mat.STONE)
	s.sacks._rest.clear()
	_look(s)
	_check(_lies(w, who, Vector3(90.5, TOP, 80.5)), "once there is land near it goes there: %s" % [_lying(w)])
	p[1].leave()


## On lava, where nobody stands, it goes to the nearest ground that does not burn.
func _test_lava() -> void:
	var w := _stone(48)
	_fill(w, _round(24, 24, 7.0), TOP - 1, TOP - 1, Mat.index("resources:lava"))
	var p := _play(w, Vector3(27.5, TOP, 24.5))
	_die(p[0], p[1])
	_search(p[0])
	_check(_lies(w, p[1].who, Vector3(31.5, TOP, 24.5)), "from lava it goes to the ground beside: %s" % [_lying(w)])
	p[1].leave()


## Shut in by walls (a well, a lake under cliffs) it goes up to the land over them, the lowest near one; a
## level up counts for UP_COST cells of way, so a low shore farther off is taken before a high cliff.
func _test_walls() -> void:
	var w := _stone(64)
	_fill(w, _box(20, 20, 20, 20), TOP - 8, TOP - 1, Mat.AIR)
	_fill(w, _box(20, 20, 20, 20), TOP - 8, TOP - 6, Mat.WATER)
	var p := _play(w, Vector3(20.5, TOP - 6.4, 20.5))
	_die(p[0], p[1])
	_search(p[0])
	var at: Vector3 = _lying(w)[0]
	_check(at.y == TOP and absf(at.x - 20.5) + absf(at.z - 20.5) == 1.0 and _lies(w, p[1].who, at), "from a well it goes to its edge: %s" % at)
	p[1].leave()
	# A lake three levels under the land, but for a low landing on its east side.
	w = _stone(64)
	_fill(w, _round(30, 30, 10.0), TOP - 9, TOP - 1, Mat.AIR)
	_fill(w, _round(30, 30, 10.0), TOP - 9, TOP - 4, Mat.WATER)
	p = _play(w, Vector3(26.5, TOP - 4.4, 30.5))
	_die(p[0], p[1])
	_search(p[0])
	_check(_lies(w, p[1].who, Vector3(20.5, TOP, 30.5)), "from a lake under cliffs to the land over them: %s" % [_lying(w)])
	p[1].leave()
	w = _stone(64)
	_fill(w, _round(30, 30, 10.0), TOP - 9, TOP - 1, Mat.AIR)
	_fill(w, _round(30, 30, 10.0), TOP - 9, TOP - 4, Mat.WATER)
	_fill(w, _box(40, 28, 44, 32), TOP - 3, TOP - 1, Mat.AIR)
	p = _play(w, Vector3(26.5, TOP - 4.4, 30.5))
	_die(p[0], p[1])
	_search(p[0])
	_check(_lies(w, p[1].who, Vector3(40.5, TOP - 3, 30.5)), "to a low landing before them, a little farther: %s" % [_lying(w)])
	p[1].leave()


## A sack built over lies on the block over it, or beside a wall built there; the ground dug out from under
## it lets it fall; a chest set down on it leaves it beside.
func _test_built_over() -> void:
	var w := _stone(48)
	var p := _play(w, Vector3(24.5, TOP, 24.5))
	var s: Session = p[0]
	var who = p[1].who
	_die(s, p[1])
	_look(s)
	_check(_lies(w, who, Vector3(24.5, TOP, 24.5)), "on open ground the sack lies where they fell")
	w.set_cell(24, TOP, 24, Mat.STONE)
	_look(s)
	_check(_lies(w, who, Vector3(24.5, TOP + 1, 24.5)), "a block built there lifts it on its top: %s" % [_lying(w)])
	w.set_cell(24, TOP, 24, Mat.AIR)
	_look(s)
	_check(_lies(w, who, Vector3(24.5, TOP, 24.5)), "taken away again, it falls")
	_fill(w, _box(24, 20, 24, 28), TOP, TOP + 4, Mat.STONE)
	_look(s)
	var at: Vector3 = _lying(w)[0]
	_check(at.y == TOP and absf(at.x - 24.5) == 1.0 and _lies(w, who, at), "a wall built there leaves it beside: %s" % at)
	var cell := Vector3i(at.floor())
	s.placed.put("tools:chest", cell, {})
	_check(w.blockers.has(cell), "a chest stands on the sack's cell")
	_look(s)
	var by: Vector3 = _lying(w)[0]
	_check(by.y == TOP and not w.blockers.has(Vector3i(by.floor())) and by.distance_to(at) < 3.0 and _lies(w, who, by),
		"a chest set down there leaves it beside: %s, was at %s" % [by, at])
	p[1].leave()


## A pool in a house shut by its door: the sack comes out on the house's own floor, not on the nearer
## ground behind the wall; a pool with no floor round it keeps it floating, not on the roof.
func _test_shut_in() -> void:
	for floor_round: bool in [true, false]:
		var w := _stone(48)
		_fill(w, _box(18, 18, 30, 30), TOP, TOP + 3, Mat.STONE)
		_fill(w, _box(19, 19, 29, 29), TOP, TOP + 2, Mat.AIR)
		# Built, not the land's own.
		for x in range(18, 31):
			for z in range(18, 31):
				w.chunk_at(x, z).wild[WorldData.col_of(x, z)] = (1 << TOP) - 1
		_fill(w, _box(19, 19, 24, 29) if floor_round else _box(19, 19, 29, 29), TOP - 5, TOP - 1, Mat.WATER)
		var p := _play(w, Vector3(19.5, TOP - 1.4, 24.5))
		var s: Session = p[0]
		_fill(w, _box(18, 24, 18, 24), TOP, TOP + 1, Mat.AIR)
		s.placed.put("tools:door", Vector3i(18, TOP, 24), {"turn": 1})
		_check(w.blockers.has(Vector3i(18, TOP, 24)), "a door stands in the wall")
		_die(s, p[1])
		_search(s)
		if floor_round:
			_check(_lies(w, p[1].who, Vector3(25.5, TOP, 24.5)), "from a pool in a house it goes to its floor, through no door: %s" % [_lying(w)])
		else:
			_check(_lies(w, p[1].who, Vector3(19.5, TOP - 1 + w.water_top(TOP - 1), 24.5)), "with no floor in there it floats: %s" % [_lying(w)])
		p[1].leave()


## Left on the ice a sack stays there; at the thaw it goes ashore instead of sinking (WorldActions.step_drift
## leaves it be). One under the ice goes ashore too.
func _test_ice() -> void:
	var w := _stone(64)
	_fill(w, _round(30, 30, 12.0), TOP - 6, TOP - 1, Mat.WATER)
	w.water_frozen = true
	var ice: float = TOP - 1 + w.water_top(TOP - 1)
	var p := _play(w, Vector3(25.5, ice, 30.5))
	var s: Session = p[0]
	var who = p[1].who
	_die(s, p[1])
	_look(s)
	_check(_lies(w, who, Vector3(25.5, ice, 30.5)), "on the ice the sack lies: %s" % [_lying(w)])
	w.water_frozen = false
	s.actions.step_drift(WorldActions.DRIFT_EVERY, s.players)
	_check(_lies(w, who, Vector3(25.5, ice, 30.5)), "the thaw does not sink it")
	_look(s)
	_check(_lies(w, who, Vector3(18.5, TOP, 30.5)), "but it goes ashore: %s" % [_lying(w)])
	# Sunk in a version before, now under the ice.
	var d: Array = w.take_drop(WorldData.chunk_key(18, 30), 0)
	w.add_drop(d[0], Vector3(25.5, TOP - 6, 30.5) * CELL, d[2], d[3], d[4], d[5])
	w.water_frozen = true
	_look(s)
	_check(_lies(w, who, Vector3(18.5, TOP, 30.5)), "from under the ice too: %s" % [_lying(w)])
	p[1].leave()


## The search takes a share of a frame at a time, and goes on while the death screen holds the world.
func _test_shares() -> void:
	var w := _stone(160)
	_fill(w, _round(80, 80, 50.0), TOP - 6, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(80.5, TOP - 1.4, 80.5))
	var s: Session = p[0]
	w.add_drop(Items.SACK, Vector3(80.5, TOP - 1.4, 80.5) * CELL, 0.0, [[LOOT, 1]], s.clock.now() + 1.0, {"by": 1, "name": "Аня"})
	s.look_at_sacks()
	s.sacks.step(0)
	_check(s.sacks.searching(), "a look at a sack in the middle of a lake starts a search")
	s.sacks.step(0)
	_check(s.sacks.searching() and s.sacks._searches[0].columns == 8, "a step without time goes over a few columns only: %d" % s.sacks._searches[0].columns)
	var run := Runner.new(s)
	run.playing = true
	run.held = true
	var now := s.clock.now()
	var steps := 0
	while s.sacks.searching() and steps < 100000:
		run._process(0.016)
		steps += 1
	_check(steps > 1 and s.clock.now() == now, "the runner goes on with it while the death screen holds the world, in %d frames" % steps)
	var at: Vector3 = _lying(w)[0]
	_check(at.y == TOP and absf(at.distance_to(Vector3(80.5, TOP, 80.5)) - 50.0) < 1.5, "and it comes to the shore: %s" % at)
	run.free()
	p[1].leave()


## The marks of the owner follow the sack: of one who was away when it moved too, by whose it is and its
## day; in single player, where a sack has no owner's number, by its day. Another's marks stay.
func _test_marks() -> void:
	var w := _stone(64)
	_fill(w, _round(30, 30, 12.0), TOP - 6, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(25.5, TOP - 1.4, 30.5))
	var s: Session = p[0]
	var who = p[1].who
	var other := PlayerLink.new(s)
	other.who.id = 2
	other.who.teleport(Vector3(50.5, TOP, 50.5) * CELL)
	_die(s, p[1])
	other.who.sacks.append(Vector3.ONE)
	other.who.sack_ends.append(who.sack_ends[0])
	_search(s)
	_check(other.who.sacks[0] == Vector3.ONE, "another's mark of the same day stays")
	# Their record says the old place, as one who left before the sack was moved.
	who.sacks[0] = Vector3(25.5, TOP - 6, 30.5) * CELL
	who.death.sack = [who.sacks[0].x, who.sacks[0].y, who.sacks[0].z]
	var record: Dictionary = JSON.parse_string(JSON.stringify(who.to_dict()))
	p[1].leave()
	var back := PlayerLink.new(s)
	back.who.id = 1
	back.who.from_dict(record)
	_look(s)
	_check(_lies(w, back.who, Vector3(18.5, TOP, 30.5)), "coming back, their marks show where it lies now: %s" % [back.who.sacks])
	back.leave()
	other.leave()
	var alone := _play(w, Vector3(35.5, TOP - 1.4, 30.5))
	alone[1].who.id = 0
	w.drops.clear()
	_die(alone[0], alone[1])
	_search(alone[0])
	_check(_lies(w, alone[1].who, Vector3(42.5, TOP, 30.5)), "in single player too: %s, marked %s" % [_lying(w), alone[1].who.sacks])
	alone[1].leave()


## A sack taken while dry ground is looked for does not come back.
func _test_taken() -> void:
	var w := _stone(64)
	_fill(w, _round(30, 30, 20.0), TOP - 6, TOP - 1, Mat.WATER)
	var p := _play(w, Vector3(30.5, TOP - 1.4, 30.5))
	var s: Session = p[0]
	w.add_drop(Items.SACK, p[1].who.position, 0.0, [[LOOT, 1, 0, null, Items.NORMAL_QUALITY, ""]], s.clock.now() + 1.0, {"by": 1})
	s.look_at_sacks()
	s.sacks.step(0)
	s.actions.pick_up_near(p[1].who, s.actions.PICKUP_ALL)
	_check(s.sacks.searching() and _lying(w).is_empty() and p[1].who.inventory.count(LOOT) == 1, "a swimmer takes the sack while its search goes on")
	_search(s)
	_check(_lying(w).is_empty(), "it does not come back: %s" % [_lying(w)])
	p[1].leave()


## Land not made yet, or not to its end, takes no sack; it is searched for again soon.
func _test_unmade() -> void:
	var w := _stone(64)
	_fill(w, _round(30, 30, 12.0), TOP - 6, TOP - 1, Mat.WATER)
	for c: WorldData.Chunk in w.chunks.values():
		c.final = false
	var p := _play(w, Vector3(25.5, TOP - 1.4, 30.5))
	var s: Session = p[0]
	_die(s, p[1])
	_search(s)
	var top: float = TOP - 1 + w.water_top(TOP - 1)
	_check(_lies(w, p[1].who, Vector3(25.5, top, 30.5)), "with the land round it still being made it floats: %s" % [_lying(w)])
	var rests: Array = s.sacks._rest.values()
	_check(rests.size() == 1 and rests[0] <= Time.get_ticks_msec() + Sacks.AGAIN_MS, "and is searched for again soon: %s" % [rests])
	for c: WorldData.Chunk in w.chunks.values():
		c.final = true
	s.sacks._rest.clear()
	_look(s)
	_check(_lies(w, p[1].who, Vector3(18.5, TOP, 30.5)), "made, it takes the sack: %s" % [_lying(w)])
	p[1].leave()


## Nobody dies on land not made yet, where the sack would have nowhere to lie and be lost: they do once it is.
func _test_void() -> void:
	var w := _stone(32)
	var p := _play(w, Vector3(40.5, TOP, 8.5))
	var who = p[1].who
	_die(p[0], p[1])
	_check(not who.is_dead() and who.inventory.count(LOOT) == 3, "on land not made yet the bag is not lost")
	var c := w.add_chunk(Vector2i(2, 0))
	c.final = true
	for x in range(32, 48):
		for z in 16:
			for y in TOP:
				w.set_cell(x, y, z, Mat.STONE)
	who.vitals.health = 0.0
	p[0].step_players(0.05)
	_check(who.is_dead() and _lies(w, who, Vector3(40.5, TOP, 8.5)), "made, it takes the sack: %s" % [_lying(w)])
	p[1].leave()


## What the way back reads of the game; the walk and the sparks only write down what they were asked.
class Game extends RefCounted:
	var character := Owner.new()
	var player := {"position": Vector3(10, 5, 10)}
	var clock := Clock.new()
	var markers := Markers.new()
	var effects := Sparks.new()
	var controls := {"tap_walk": Walk.new()}

	func call_point(cell: Vector2i) -> Vector3:
		return Vector3(cell.x + 0.5, 10.0, cell.y + 0.5) * Vector3(WorldData.CELL, 1.0, WorldData.CELL)


class Owner extends RefCounted:
	var sacks: Array[Vector3] = []
	var sack_ends: Array = []
	var deaths := 0
	var born := 0.0
	var dead := false

	func is_dead() -> bool:
		return dead

	func leave(at: Vector3, ends: float) -> void:
		sacks.append(at)
		sack_ends.append(ends)


class Sparks extends RefCounted:
	var to := Vector3.INF
	var share := 0.0

	func lead(_from: Vector3, there: Vector3, much: float, _delta: float) -> void:
		to = there
		share = much


class Walk extends RefCounted:
	var asked := []

	func go_to(cell: Vector2i, name: String) -> bool:
		asked = [cell, name]
		return true


func _game(day := 3, time := 0.5) -> Game:
	var g := Game.new()
	g.clock.day = day
	g.clock.time_of_day = time
	return g


func _test_way_words() -> void:
	var g := _game()
	var way := SackWay.new(g)
	var was := Lang.code
	Lang.use("ru")
	g.character.leave(Vector3(113, 5, 10), 8.35)
	g.character.leave(Vector3(10, -15, 14), 3.75)
	g.character.leave(Vector3(10, 45, 1240), INF)
	g.character.leave(Vector3(10, 9, 110), 3.0)
	_check(way.facts(0) == "103 м · пролежит ещё 4 дн 20 ч", "how far a sack is and for how long it lies: " + way.facts(0))
	_check(way.facts(1) == "4 м · 20 м ниже · пролежит ещё 6 ч 0 мин", "one in a cave underfoot is told lower: " + way.facts(1))
	_check(way.facts(2) == "1,23 км", "a sack of an old save has no end, a hill on a long way is no «higher»: " + way.facts(2))
	_check(way.facts(3) == "100 м · пролежит ещё 0 мин", "one about to go lies no less than nothing: " + way.facts(3))
	Lang.use("en")
	_check(way.far(2) == "1.23 km" and way.level(1) == "20 m lower", "the same in English: %s, %s" % [way.far(2), way.level(1)])
	_check(way.walk(0) and g.controls.tap_walk.asked == [Vector2i(226, 20), "Your sack"],
		"«walk to the sack» walks to its column: %s" % [g.controls.tap_walk.asked])
	if was != "":
		Lang.use(was)
		return
	TranslationServer.remove_translation(Lang._table)
	Lang._table = null
	Lang.code = ""


func _test_way_marked() -> void:
	var g := _game()
	var way := SackWay.new(g)
	_check(way.lying().is_empty() and way.marked().is_empty(), "no sack, no mark")
	for i in 5:
		g.character.leave(Vector3(100 + i, 5, 10), 5.0 + i)
	_check(way.lying() == [4, 3, 2, 1, 0] and way.marked() == [4, 3, 2], "the newest three sacks have a mark: %s" % [way.marked()])
	way.put_off(3)
	_check(way.marked() == [4, 2, 1] and way.is_off(3) and not way.is_off(4), "one put away gives its place to an older one")
	# The oldest is gone: the others move up the list, and the one put away stays so.
	g.character.sacks.remove_at(0)
	g.character.sack_ends.remove_at(0)
	_check(way.is_off(2) and way.marked() == [3, 1, 0] and way.of_day(8.0) == 2 and way.of_day(5.0) == -1,
		"a sack is known by its last day, not by its place in the list: %s" % [way.marked()])
	way.put_off(2, false)
	_check(way.marked() == [3, 2, 1], "brought back, it has its mark again")
	g.player.position = g.character.sacks[3] + Vector3(0, 0, SackWay.FOUND - 0.5)
	_check(way.found(3) and not way.found(0), "by the sack it is found")
	g.player.position.y += SackWay.FOUND
	_check(not way.found(3), "over it, a floor higher, it is not")


func _test_way_put_off() -> void:
	var m := Markers.new()
	var told := [0]
	m.changed.connect(func() -> void: told[0] += 1)
	m.hidden["tomb 4 5"] = true
	m.put_sack_off(7.123456, true, [7.123456, 9.5])
	m.put_sack_off(7.123456, true, [7.123456, 9.5])
	_check(told[0] == 1 and m.sack_off(7.123456) and not m.sack_off(9.5), "a sack put away is told of once")
	var read := Markers.new()
	read.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	_check(read.sack_off(7.123456) and read.hidden.has("tomb 4 5"), "it is kept in the save beside the places taken off the map")
	read.put_sack_off(9.5, true, [9.5])
	_check(read.sack_off(9.5) and read.hidden.size() == 2, "of a sack that lies no more nothing is kept: %s" % [read.hidden.keys()])
	read.put_sack_off(9.5, false, [9.5])
	_check(read.hidden.keys() == ["tomb 4 5"], "one brought back leaves nothing either")


## The points of the map kept on the screen (PointWay, Markers.pinned): markers and places, so many at the most, kept in
## the save, gone with their marker or place.
func _test_pins() -> void:
	var m := Markers.new()
	for i in Markers.PINNED_MOST:
		m.add(Vector2i(100 + i * 50, 7), 0, "home", "Дом %d" % i)
	m.add(Vector2i(20, 60), 4)
	var cave := ["grotto", 40, 50]
	_check(m.pinned().is_empty() and m.pin(5, true) and m.pin_place(cave, true) and m.is_pinned_place(cave), "a marker and a place are kept")
	for i in Markers.PINNED_MOST - 2:
		m.pin(i, true)
	_check(m.pins_full() and not m.pin(4, true) and not m.list[4].pinned and not m.pin_place(["grotto", 1, 2], true), "no more than so many")
	var read := Markers.new()
	read.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	_check(read.pinned().map(func(p: Array) -> String: return p[0]) == m.pinned().map(func(p: Array) -> String: return p[0])
		and read.is_pinned_place(cave), "they are kept in the save: %s" % [read.pinned()])
	read.from_dict({"list": [[1, 2, 0, "home", "", true]], "pins": [1, ["grotto"], ["grotto", "a", 2], [3, 4, 5]]})
	_check(read.pinned().is_empty() and read.list.size() == 1, "an old save has none, a broken one harms nothing")
	var g := _game()
	g.markers = m
	var way := PointWay.new(g)
	_check(way.marked().size() == Markers.PINNED_MOST, "each has a mark")
	var i := way.of_key("marker 20 60")
	_check(way.cell(i) == Vector2i(20, 60) and way.title(i) == Lang.t("[marker]") and way.tint(i) == Markers.COLORS[4][1], "a marker with no name nor picture")
	_check(way.title(0) == "Дом 0" and way.face(0).get_size() == Vector2(7, 7), "one with both")
	g.player.position = way.at(i) + Vector3(PointWay.FOUND - 0.5, 30.0, 0.0)
	_check(way.found(i) and not way.found(0), "by the point, however high its ground, it is found")
	way.put_off(i)
	_check(way.of_key("marker 20 60") == -1 and not m.list[5].pinned, "put away, it is kept no more")
	m.hide_place(cave)
	m.remove(0)
	_check(way.marked().size() == Markers.PINNED_MOST - 3, "a marker taken off the map and a place hidden have no mark")


## Where the way out of the screen ends for a mark LO..HI round its middle.
func _out(dir: Vector2, parts: Array[Rect2] = [], from := SCREEN * 0.5) -> Vector2:
	dir = dir.normalized()
	return from + dir * WayMarks.free_way(from, dir, LO, HI, SCREEN, parts)


func _test_way_edge() -> void:
	var whole := Rect2(Vector2.ZERO, SCREEN).grow(-WayMarks.INSET + 0.01)
	for i in 32:
		var p := _out(Vector2.from_angle(TAU * i / 32.0))
		var box := Rect2(p + LO, HI - LO)
		_check(whole.encloses(box) and not whole.grow(-0.1).encloses(box), "a mark stands at the edge, whole on the screen: %s" % box)
	_check(_out(Vector2.RIGHT).is_equal_approx(Vector2(SCREEN.x - WayMarks.INSET - HI.x, 400.0)), "straight to the right")
	_check(_out(Vector2.RIGHT, [], Vector2(395, 400)).is_equal_approx(Vector2(395, 400)), "from the edge itself it goes nowhere")


func _test_way_parts() -> void:
	var map: Array[Rect2] = [Rect2(300, 60, 90, 90)]
	var free := _out(Vector2(0.5, -1.0))
	var kept := _out(Vector2(0.5, -1.0), map)
	_check(map[0].grow(-1.0).intersects(Rect2(free + LO, HI - LO)) or free.y < kept.y, "the way there runs over the map: %s" % free)
	for i in 64:
		var p := _out(Vector2.from_angle(TAU * i / 64.0), map)
		_check(not map[0].grow(WayMarks.KEEP - 0.1).intersects(Rect2(p + LO, HI - LO)), "a mark keeps off a part of the HUD: %s" % p)
	_check(_out(Vector2.DOWN, map) == _out(Vector2.DOWN), "a part out of the way changes nothing")
	var under: Array[Rect2] = [Rect2(100, 300, 200, 200)]
	_check(_out(Vector2.DOWN, under) == _out(Vector2.DOWN), "a part over the player themselves holds nothing")


func _test_way_tip() -> void:
	for t: Array in [[Vector2.UP, 0], [Vector2.RIGHT, 16], [Vector2.DOWN, 32], [Vector2.LEFT, 48], [Vector2(1, -1), 8],
			[Vector2(-0.001, -1), 0]]:
		_check(WayMarks.turn_of(t[0]) == t[1], "the tip along %s is turn %d" % [t[0], WayMarks.turn_of(t[0])])
	_check(WayMarks.direction(Vector3(0, 50, 0)) == Vector2.DOWN, "a sack right under the feet is shown below")
	_check(WayMarks.direction(Vector3(9, -40, 3)) == WayMarks.direction(Vector3(9, 0, 3)), "how deep it lies does not turn the mark")
	for way in [SackWay.new(null), PointWay.new(null)]:
		_check(way.sheet.get_size() == Vector2(WayMarks.ROW, WayMarks.TURNS / WayMarks.ROW) * way.side, "the picture holds every turn")


func _test_way_light() -> void:
	var g := _game()
	var back := WayBack.new(g)
	_check(back.step(0.1, 1.0) == 0.0, "one who never died has no light of their own")
	g.character.deaths = 1
	g.character.dead = true
	g.character.born = 3.5
	_check(back.step(0.1, 1.0) == 0.0, "nor has the dead one")
	g.character.dead = false
	_check(back.step(0.1, 1.0) == 1.0 and absf(back.left - WayBack.TIME) < 1.0, "come back, they have it: %s s" % back.left)
	back.step(WayBack.TIME - WayBack.FADE * 0.5, 1.0)
	_check(absf(back.step(0.0, 1.0) - 0.5) < 0.05, "it goes out over the last seconds: %s" % back.step(0.0, 1.0))
	back.step(WayBack.FADE, 1.0)
	_check(back.step(0.1, 1.0) == 0.0 and back.left == 0.0, "and is gone")
	# A game entered two minutes of play after a death goes on with what is left.
	g.clock.time_speed = 0.1
	var later := _game()
	later.clock.time_speed = 0.1
	later.character.deaths = 2
	later.character.born = 3.5 - later.clock.days(120.0)
	var entered := WayBack.new(later)
	entered.step(0.0, 1.0)
	_check(absf(entered.left - (WayBack.TIME - 120.0)) < 1.0, "a game entered later has the rest of it: %s s" % entered.left)
	later.character.born = 0.5
	entered.step(0.0, 1.0)
	_check(entered.left == 0.0, "and nothing of a death of days ago")


func _test_way_sparks() -> void:
	var g := _game()
	g.character.deaths = 1
	g.character.born = 3.5
	var back := WayBack.new(g)
	var lead: Sparks = g.effects
	back.step(0.1, 1.0)
	_check(lead.to == Vector3.INF, "no sack, no sparks")
	g.character.leave(Vector3(60, 5, 10), 7.0)
	g.character.leave(Vector3(10, 5, 90), 8.0)
	back.step(0.1, 1.0)
	_check(lead.to == Vector3(10, 5, 90) and lead.share == 1.0, "the sparks fly to the newest sack: %s" % lead.to)
	g.markers.put_sack_off(8.0, true, g.character.sack_ends)
	back.step(0.1, 1.0)
	_check(lead.to == Vector3(60, 5, 10), "to the one before it when its mark is put away")
	back.step(0.1, WayBack.DARK * 0.5)
	_check(lead.to == Vector3.INF, "none by day")
	g.player.position = Vector3(58, 5, 10)
	back.step(0.1, 1.0)
	_check(lead.to == Vector3.INF, "none by the sack")
	g.player.position = Vector3(10, 5, 10)
	g.clock.day = 5
	back.left = 0.0
	back.pin = Vector3(9, 9, 9)
	_check(back.step(0.1, 0.0) == 1.0 and lead.to == back.pin, "held on for the benchmark whatever the hour")
	back.pin = Vector3.INF
	back.step(0.1, 1.0)
	_check(lead.to == Vector3.INF, "and let go of")


## The sparks stay in the world where they were lit, not on the player (the user's word 2026-12-23): round one who
## stands, at the back of one who walks, who leaves them behind as a tail; all of them are drawn towards the sack.
func _test_way_in_the_world() -> void:
	var e = Effects.new()
	var at := Vector3(10, 5, 10)
	var sack := at + Vector3(0, 0, -50)
	e.lead(at, Vector3.INF, 1.0, 0.1)
	_check(e._lead.is_empty(), "none are made before they lead anywhere")
	e.lead(at, sack, 1.0, 0.1)
	var p: CPUParticles3D = e._lead[0]
	_check(e._lead.all(func(l: CPUParticles3D) -> bool: return l.emitting and not l.local_coords and l.gravity.z < -0.5),
		"the sparks stay in the world and are drawn towards the sack")
	_check(p.position.distance_to(at) < 1.0 and is_equal_approx(p.emission_sphere_radius, Effects.LEAD_RING)
		and is_equal_approx(e._shares[p], snappedf(Effects.LEAD_STILL * Effects.LEAD_FEW, 0.02)), "one who stands has a ring of them: %s" % (p.position - at))
	for i in 20:
		at.x += 0.4
		e.lead(at, sack, 1.0, 0.1)
	var back := at.x - p.position.x
	_check(absf(back - Effects.LEAD_BACK) < 0.05 and p.position.x + p.emission_sphere_radius < at.x + 0.05 and is_equal_approx(e._shares[p], snappedf(Effects.LEAD_FEW, 0.02)),
		"one who walks has more of them, lit at the back: %s" % back)
	# The nearer the sack, the more of them, yet few by it too (the user's word 2026-12-29).
	var shares: Array = [60.0, 24.0, Effects.LEAD_CLOSE].map(func(far: float) -> float:
		e.lead(at, at + Vector3(0, 0, -far), 1.0, 0.0)
		return e._shares[p])
	_check(shares[0] < shares[1] and shares[1] < shares[2] and shares[2] < 0.5, "more of them near the sack: %s" % [shares])
	e.lead(at, sack, 1.0, 0.0)
	var pull := Vector3(p.gravity.x, 0.0, p.gravity.z)
	_check(pull.normalized().dot((sack - at).normalized()) > 0.99 and absf(pull.length() - 2.0 * Effects.LEAD_PULL) < 0.05,
		"and drawn to the sack still, not after the walker, twice as hard: %s" % pull)
	for i in 20:
		e.lead(at, sack, 1.0, 0.1)
	_check(p.position.distance_to(at) < 1.0 and is_equal_approx(p.emission_sphere_radius, Effects.LEAD_RING)
		and is_equal_approx(e._shares[p], snappedf(Effects.LEAD_STILL * Effects.LEAD_FEW, 0.02)), "one who stops has the ring again: %s" % (p.position - at))
	at.x += 300.0
	e.lead(at, sack, 1.0, 0.1)
	_check(at.x - p.position.x < 1.0, "one put elsewhere has them there: %s" % (at.x - p.position.x))
	e.lead(at, Vector3.INF, 1.0, 0.1)
	_check(not p.emitting, "the last of them fly out")
	e.free()
