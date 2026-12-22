extends "res://tests/unit/test_case.gd"
## Sacks of deaths lying where nobody gets to them (src/shared/game/sacks.gd, backlog 2р item 3): laid on
## the floor at the feet, taken on from deep water, from under the ice, from lava and from cells built over
## to the nearest dry cell a way leads to, or onto the land over the walls round them; floating where no
## land is near. The search goes a share of a frame at a time, behind the death screen too, and the marks
## of the owner follow the sack.

const Sacks := preload("res://src/shared/game/sacks.gd")
const Runner := preload("res://src/server/runner.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const CELL := WorldData.CELL
const LOOT := "resources:branch"
## The level of the feet on the ground of `_stone`: its top cell is one lower.
const TOP := 10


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
