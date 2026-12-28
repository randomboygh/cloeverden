extends "res://tests/unit/test_case.gd"
## The session of a world (the server's tick): the rules of play, and a tick that runs
## the clock, every character with their workshop, the animals around all the players
## and the wind around each of them.

const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const Crews := preload("res://src/shared/game/hands/crews.gd")
const Peace := preload("res://src/shared/game/people/peace.gd")
const Trades := preload("res://src/shared/game/people/trades.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Runner := preload("res://src/server/runner.gd")
## The most a tick of _test_load may cost on average, ms: CI's machines are about 10×
## a phone, a server's tick runs 20 a second (50 ms) and must leave room for the sockets.
const LOAD_TICK_MS := 15.0


func run() -> void:
	_test_rules()
	_test_session()
	_test_making()
	_test_away()
	_test_late_crowns()
	_test_lead()
	_test_ahead()
	_test_wanted()
	_test_reach()
	_test_way_order()
	_test_saved()
	_test_old_stairs()
	_test_notice_seen()
	_test_crews()
	_test_trades()
	_test_duels()
	_test_waiting()
	_test_yard_ways()
	_test_load()
	_test_close()


func _test_rules() -> void:
	var r = Rules.of({"free_build": true, "instant_craft": true})
	_check(r.free_build and r.tool_wear and r.instant_craft, "rules come from a dictionary, the rest by default (wear is on)")
	var again = Rules.new()
	again.from_dict(r.to_dict())
	_check(again.to_dict() == r.to_dict(), "rules go through to_dict and back")
	var w := WorldData.new(8, Vector2i(16, 16))
	for z in 16:
		for x in 16:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var who := Who.new()
	who.position = Vector3(8.5, 2.0, 8.5) * WorldData.CELL
	var free := WorldActions.new(w, Clock.new(), r)
	free.dig_at(who, Vector3i(8, 1, 7), Vector3i.UP)
	_check(w.get_cell(8, 1, 7) == Mat.AIR and not w.drops.is_empty(), "under free building a block dug still gives what it is")
	w.drops.clear()
	WorldActions.new(w, Clock.new(), Rules.new()).dig_at(who, Vector3i(8, 1, 9), Vector3i.UP)
	_check(w.get_cell(8, 1, 9) == Mat.AIR and not w.drops.is_empty(), "as by the default rules")


## Two characters far apart play in one session: a tick runs the clock, both of them
## and their workshops; the animals come around both; the wind works around each in
## turn; the pushes of the animals are each one's own.
func _test_session() -> void:
	var size := WorldData.CHUNK * 11
	var w := WorldData.new(8, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	var clock := Clock.new()
	var placed := Placed.new()
	var s := Session.new(w, null, clock, Rules.of({"instant_craft": true}), placed)
	_check(placed.world == w and clock.world == w and s.actions.world == w and s.wildlife.clock == clock,
		"the session fits the clock, the things, the actions and the animals to the world")
	s.step_players(0.5)
	_check(clock.ran == 0.5, "the seconds the world has run are counted with nobody in it (Clock.ran): %.2f" % clock.ran)
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(20.5, 6.0, 20.5) * WorldData.CELL
	var b := Survivor.new()
	b.body = Body.new()
	b.at = Vector3(size - 20.5, 6.0, size - 20.5) * WorldData.CELL
	var shop_a := Workshop.new(a, placed, s.rules)
	var shop_b := Workshop.new(b, placed, s.rules)
	s.add_player(a, shop_a)
	s.add_player(b, shop_b)
	_check(a.world == w and b.clock == clock and a.placed == placed and s.wildlife.people == [a, b],
		"a player added is fitted to the world and seen by the animals as people")
	for who in [a, b]:
		who.inventory.add("resources:fiber", 3)
	var cord := Crafting.get_recipe("materials:cord")
	_check(shop_a.start(cord) == 1 and shop_b.start(cord) == 1, "both start a cord by hand")
	var time := clock.time_of_day
	s.tick(0.5)
	_check(clock.time_of_day > time, "a tick passes the time")
	_check(a.born >= 0.0 and b.born >= 0.0, "a tick runs every character")
	_check(a.inventory.count("materials:cord") == 1 and b.inventory.count("materials:cord") == 1,
		"a tick runs every workshop")
	var near_a := 0
	var near_b := 0
	var farthest := 0.0
	# Five starts: by one of them alone one of the two has no animals once in six.
	for seed_value in range(7, 12):
		for animal in s.wildlife.animals.duplicate():
			s.wildlife._remove(animal)
		s.wildlife._settled.clear()
		s.start_wildlife(seed_value)
		s.tick(0.1)
		for animal in s.wildlife.animals:
			var da: float = animal.pos.distance_to(a.position)
			var db: float = animal.pos.distance_to(b.position)
			if da < db:
				near_a += 1
			else:
				near_b += 1
			farthest = maxf(farthest, minf(da, db) / WorldData.CELL)
	_check(near_a > 0 and near_b > 0 and farthest < Wildlife.SPAWN_REACH * 1.5,
		"the animals come around both players (%d and %d, the farthest %.0f cells from one)" % [near_a, near_b, farthest])
	_check(s.push_on(a) == Vector3.ZERO and s.push_on(Who.new()) == Vector3.ZERO,
		"no animal pushed anyone yet; one who is not playing is not pushed")
	clock.storm_wind = Storms.FULL
	var seen := {}
	for i in 4:
		s.step_storms(Storms.TICK)
		seen[s.storms.last_at] = true
	_check(seen.has(a.position) and seen.has(b.position) and seen.size() == 2, "the wind works around each player in turn")
	s.remove_player(a)
	_check(s.players == [b] and s.workshops == [shop_b], "a player removed leaves the rest")
	s.tick(0.1)
	_check(s.wildlife.people == [b], "the animals see only those still playing")
	# A slow phone's long frame counts in full (in short steps of the body); a pause of
	# seconds counts only CATCH_UP of them.
	var fed := b.vitals.satiety
	s.step_players(0.5)
	var long_frame := fed - b.vitals.satiety
	fed = b.vitals.satiety
	for i in 10:
		s.step_players(0.05)
	var short_frames := fed - b.vitals.satiety
	_check(long_frame > 0.0 and absf(long_frame - short_frames) < 1e-6,
		"a frame of 0.5 s starves as ten of 0.05 s (%.6f vs %.6f)" % [long_frame, short_frames])
	fed = b.vitals.satiety
	var ran := clock.ran
	s.step_players(30.0)
	_check(absf((fed - b.vitals.satiety) - long_frame * Session.CATCH_UP / 0.5) < 1e-6 and is_equal_approx(clock.ran - ran, Session.CATCH_UP),
		"a pause of 30 s counts as CATCH_UP, for the seconds the world has run too")
	# The spring reset is the session's: the server's clock turning to spring clears what
	# was picked, a few chunks a step (audit SIM-104); a clock restored in spring (from_dict)
	# does not.
	var bush := Vector3i(30, 6, 30)
	w.add_bush(bush, 0)
	w.add_tree(30, 30, 0)
	w.bush_picked[bush] = 1
	w.tree_fruits[Vector2i(30, 30)] = 3
	var springs := clock.springs
	clock.season = Clock.WINTER
	clock.next_season()
	_check(clock.springs == springs + 1 and w.spring == clock.springs and w.bush_picked.has(bush),
		"spring is counted by the clock and the world, and nothing is cleared in that frame")
	for i in ceili(w.chunks.size() / float(WorldActions.SPRING_CHUNKS)):
		s.step_things(0.1)
	_check(clock.season == Clock.SPRING and not w.bush_picked.has(bush), "the session's steps then clear the picked bushes")
	_check(not w.tree_fruits.has(Vector2i(30, 30)), "and the fruit picked off trees")
	w.bush_picked[bush] = 1
	clock.from_dict(clock.to_dict())
	_check(w.bush_picked.has(bush), "a clock restored in spring clears nothing")


## The session makes the chunks within reach of each player a step at a time within a
## budget, nearest first, keeps a job across calls, makes a chunk whole on demand and
## forgets the chunks far from everyone; the counts of the work and the stages left go
## with it.
func _test_making() -> void:
	var gen := WorldGen.new(42, 40)
	# Counted by steps: with the generator's worker the terrain is not a job of the frame's (see _test_away).
	gen.threads = false
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(8.0, 20.0, 8.0) * WorldData.CELL
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	var zones: Array[Vector2i] = s.zones()
	_check(zones.size() == 1 and zones[0] == Vector2i.ZERO, "the zone of a player is their chunk")
	var made: Array = []
	gen.made.connect(func(key: Vector2i, stage: int) -> void: made.append([key, stage]))
	var spent: int = s.make_chunks(1, 1, 1)
	_check(spent > 0 and s._gen_job != null and made.is_empty(), "a step is taken on a tiny budget, and the job waits for the next call")
	var row: int = s._gen_job.row
	_check(s.make_chunks(-1, -1, 1) == 0 and s._gen_job.row == row, "none while the benchmark holds the world")
	var calls := 1
	while s.stages_left(1) > 0 and calls < 100000:
		s.make_chunks(2000, 500, 1)
		calls += 1
	_check(s.stages_left(1) == 0 and gen.around(Vector2i.ZERO, 1, WorldGen.SHAPED) and gen.around(Vector2i.ZERO, 2, WorldGen.PLANTED)
		and gen.stages.size() == 25, "within reach 1 the chunks are shaped, around them planted, nothing past those (%d calls)" % calls)
	_check(made[0][0] == Vector2i.ZERO and made[0][1] == WorldGen.TERRAIN
		and made.any(func(m: Array) -> bool: return m[0] == Vector2i.ZERO and m[1] == WorldGen.SHAPED),
		"the player's own chunk is made first, and every stage is told")
	var work: Dictionary = s.take_work()
	_check(work.get("terrain", 0) > 0 and work.get("trees", 0) >= 0 and work.get("shapes", 0) > 0 and s.take_work().is_empty(),
		"the work is counted by kind and taken once")
	s.make_chunks(2000, 500, 1)
	_check(s._all_made and s._gen_job == null, "nothing is left to make around the player")
	var far := Vector2i(6, 6)
	s.make_chunk(far)
	_check(gen.needed(far).is_empty() and gen.stage_of(far) == WorldGen.SHAPED, "a chunk asked for is made whole with what it needs")
	s.forget_far(100)
	_check(gen.stage_of(far) == WorldGen.SHAPED and gen.stage_of(Vector2i.ZERO) == WorldGen.SHAPED,
		"nothing within Session.DROP of the player is forgotten")
	a.at = Vector3(16.0 * (Session.DROP + 2) + 8.0, 20.0, 8.0) * WorldData.CELL
	s.forget_far(100)
	_check(gen.stage_of(Vector2i.ZERO) == 0, "a player moved away: the chunk they left beyond DROP is forgotten")
	_check(gen.stage_of(Vector2i(Session.DROP + 2, 0)) == 0 and s.stages_left(1) > 0, "and the new place is still to make")
	s.remove_player(a)
	s.make_chunks(2000, 500, 1)
	_check(s.zones().is_empty() and s._all_made and s._gen_job == null, "with no player there is nothing to make")


## A chunk's cells and columns as one number.
static func _chunk_hash(c: WorldData.Chunk) -> int:
	var h := 0
	for a: Variant in [c.cells, c.natural, c.shapes, c.air, c.water, c.leaf, c.logs, c.wild, c.sloped, c.corner, c.biome, c.frost]:
		h = hash([h, hash(a)])
	return h


## Where the build has threads the terrain of new chunks is made by the generator's worker
## (WorldGen.Away, optimization row 12b): the session keeps it fed and the main thread plants
## and shapes beside it, the world comes out the same to the bit, a chunk the worker is at is
## neither forgotten nor started twice, and a task begun before the content tables changed
## is made again on the main thread.
func _test_away() -> void:
	var plain := WorldGen.new(42, 40)
	plain.threads = false
	plain.generate_area(Vector2i(-2, -2), Vector2i(3, 3))
	var gen := WorldGen.new(42, 40)
	if not gen.threads:
		_check(not gen.has_room(), "without threads the generator has no worker")
		return
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(8.0, 20.0, 8.0) * WorldData.CELL
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	# The worker waits at the lock: what the session does with a task away is seen step by step.
	TableLock.pause()
	s.make_chunks(1, 1, 2)
	var away: WorldGen.Job = s._away_job
	_check(away != null and away.key == Vector2i.ZERO and away.away != null and s._gen_job == null and not gen.has_room(),
		"the first chunk's terrain goes to the worker, and the frame has no job yet")
	_check(not gen.landed(away) and not gen.step(away, 1) and gen.stage_of(Vector2i.ZERO) == 0,
		"a step of a job the worker is at does nothing")
	_check(not gen.forget(Vector2i.ZERO) and gen.missing(Vector2i.ZERO, 0, WorldGen.TERRAIN, null, WorldGen.READY_AWAY) == null,
		"its chunk is not forgotten, and nothing else starts its terrain")
	TableLock.resume()
	var t0 := Time.get_ticks_msec()
	while s.stages_left(2) > 0 and Time.get_ticks_msec() - t0 < 120000:
		if s.make_chunks(2000, 2000, 2) < 200:
			OS.delay_usec(200)
	_check(s.stages_left(2) == 0 and gen.away_made >= 49 and gen.away_failed == 0,
		"the zone is made with the worker's terrain (%d chunks of it)" % gen.away_made)
	s.make_chunks(2000, 2000, 2)
	s.make_chunks(2000, 2000, 2)
	_check(s._all_made and s._gen_job == null and s._away_job == null and gen.has_room(), "and then nothing is left to make")
	var same := true
	for cz in range(-2, 3):
		for cx in range(-2, 3):
			var k := Vector2i(cx, cz)
			same = same and _chunk_hash(gen.world.chunks[k]) == _chunk_hash(plain.world.chunks[k])
	_check(same and gen.world.trees.size() > 0 and gen.world.trees.keys().all(func(t: Vector2i) -> bool:
		return not plain.world.chunks.has(WorldData.chunk_key(t.x, t.y)) or plain.world.trees.has(t)),
		"the world is the same to the bit as the one made by the main thread alone")
	# A chunk asked for at once waits for the worker.
	var far := Vector2i(9, 0)
	var job: WorldGen.Job = gen.start(far, WorldGen.TERRAIN, true)
	_check(job.away != null and gen.step(job, WorldGen.AT_ONCE) and gen.stage_of(far) == WorldGen.TERRAIN and gen.has_room(),
		"a job asked to finish waits for the worker")
	# The tables changed while a task was away: its job is made here, the same.
	var late := Vector2i(30, 30)
	TableLock.pause()
	job = gen.start(late, WorldGen.TERRAIN, true)
	TableLock.begin_change()
	TableLock.end_change()
	TableLock.resume()
	while not gen.step(job, WorldGen.AT_ONCE):
		pass
	plain.run(late, WorldGen.TERRAIN)
	_check(gen.away_failed == 1 and _chunk_hash(gen.world.chunks[late]) == _chunk_hash(plain.world.chunks[late]),
		"a task begun before the content tables changed is made again by the main thread, the same")
	# A generator let go with a task away waits for it.
	job = gen.start(Vector2i(20, 20), WorldGen.TERRAIN, true)
	_check(job.away != null, "a task is away as the generator is let go")
	job = null
	s = null
	gen = null


## A chunk's trees grow before the land round it is made (WorldGen.needed): their crowns come into a chunk made later with
## its terrain, wherever in their growing the worker brings it, and the two are as if all the land had been there first.
func _test_late_crowns() -> void:
	var plain := WorldGen.new(42, 40)
	plain.threads = false
	var from := WorldData.chunk_key(plain.spawn_guess.x, plain.spawn_guess.z) - Vector2i(2, 2)
	# Of a few chunks the one whose trees reach farthest into the chunk east of it, and the steps they grow in.
	var key := from
	var most := 0
	var steps := 0
	for i in 8:
		var k := from + Vector2i(2 * (i % 2), i / 2)
		plain.run(k, WorldGen.TERRAIN)
		plain.run(k + Vector2i(1, 0), WorldGen.TERRAIN)
		var before := _leaf_columns(plain.world, k + Vector2i(1, 0))
		var job: WorldGen.Job = plain.start(k, WorldGen.PLANTED)
		var n := 1
		while not plain.step(job, 1):
			n += 1
		if _leaf_columns(plain.world, k + Vector2i(1, 0)) - before > most:
			most = _leaf_columns(plain.world, k + Vector2i(1, 0)) - before
			key = k
			steps = n
	var east := key + Vector2i(1, 0)
	var whole := WorldGen.new(42, 40)
	whole.run(key, WorldGen.TERRAIN)
	whole.run(east, WorldGen.TERRAIN)
	whole.run(key, WorldGen.PLANTED)
	if not whole.threads:
		return
	var differ: Array[int] = []
	for part in 7:
		var gen := WorldGen.new(42, 40)
		gen.run(key, WorldGen.TERRAIN)
		TableLock.pause()
		var away: WorldGen.Job = gen.start(east, WorldGen.TERRAIN, true)
		var trees: WorldGen.Job = gen.start(key, WorldGen.PLANTED)
		var grown := false
		for i in steps * part / 6:
			grown = grown or gen.step(trees, 1)
		TableLock.resume()
		while not gen.step(away, WorldGen.AT_ONCE):
			pass
		while not grown:
			grown = gen.step(trees, 1)
		for k: Vector2i in [key, east]:
			if _chunk_hash(gen.world.chunks[k]) != _chunk_hash(whole.world.chunks[k]) or gen.world.trees != whole.world.trees:
				differ.append(steps * part / 6)
	_check(most > 0 and differ.is_empty(), "crowns grown before the land beside was there reach into it all the same (%d columns; other when it came after %s of %d steps)" % [
		most, differ, steps])


static func _leaf_columns(w: WorldData, key: Vector2i) -> int:
	return Array(w.chunks[key].leaf).filter(func(levels: int) -> bool: return levels != 0).size()


## A player on the move has the chunks ahead made first: the rings of chunks to make go
## round where they will be (Session._update_leads), still within reach of their own.
func _test_lead() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(8.0, 20.0, 8.0) * WorldData.CELL
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	var east := Vector2i(1, 0)
	var calls := 0
	while gen.stage_of(east) < WorldGen.SHAPED and calls < 100000:
		# Walking east at 24 cells a second, as far as the session can tell.
		s._motion[a] = [Vector2(8.0 - 12.0, 8.0), Time.get_ticks_msec() - 500, Vector2.ZERO]
		s.make_chunks(2000, 2000, 2)
		calls += 1
	_check(s._leads.get(Vector2i.ZERO, Vector2i.ZERO) == east, "a player going east looks a chunk ahead (%s)" % s._leads)
	_check(gen.stage_of(east) == WorldGen.SHAPED and gen.stage_of(Vector2i(-1, 0)) < WorldGen.SHAPED,
		"the chunk ahead is made before the one behind")
	s._motion.clear()
	s._update_leads()
	_check(s._leads.is_empty(), "a player standing looks nowhere ahead")


## Everything round the player made, the chunks a ring past the zone's edge on the side
## they went last are made too (Session.AHEAD), not the others; turned another way, that
## way's.
func _test_ahead() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(8.0, 20.0, 8.0) * WorldData.CELL
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	var calls := 0
	# Walking east, then standing (the session keeps the way).
	for i in 3:
		s._motion[a] = [Vector2(8.0 - 12.0, 8.0), Time.get_ticks_msec() - 500, Vector2.ZERO]
		s.make_chunks(2000, 2000, 1)
	while not s._all_made and calls < 100000:
		s.make_chunks(2000, 2000, 1)
		calls += 1
	var far := 1 + Session.AHEAD
	_check(s._ways.get(Vector2i.ZERO, Vector2.ZERO) == Vector2(1, 0), "the player went east (%s)" % s._ways)
	_check(gen.stage_of(Vector2i(far, 0)) == WorldGen.SHAPED and gen.stage_of(Vector2i(far, far)) == WorldGen.SHAPED
		and gen.stage_of(Vector2i(1, -far)) == WorldGen.SHAPED, "the ring past the zone is made on the east (%d calls)" % calls)
	_check(gen.stage_of(Vector2i(-far, 0)) < WorldGen.SHAPED and gen.stage_of(Vector2i(0, far)) < WorldGen.SHAPED,
		"not behind nor beside")
	# Turned north while standing: that way's chunks. Standing, nothing is ahead: the east walk's
	# look ahead fades for half a second (_update_leads), and left over 4 cells (WAY_FROM) when
	# the making took less, it turned the way back east (CI, 2026-12-13).
	s._motion[a][2] = Vector2.ZERO
	s._motion[a][3] = Vector2(0, -1)
	calls = 0
	s.make_chunks(2000, 2000, 1)
	while not s._all_made and calls < 100000:
		s.make_chunks(2000, 2000, 1)
		calls += 1
	_check(gen.stage_of(Vector2i(0, -far)) == WorldGen.SHAPED and gen.stage_of(Vector2i(0, far)) < WorldGen.SHAPED,
		"turned north, the ring past the zone is made there")
	# A paused game's wider zone (PAUSE_ZONE) leaves its terrain within DROP: no ring past it.
	_check(s._ahead_needed(Session.PAUSE_ZONE).is_empty(), "no ring past a paused game's zone")


## A client's screen comes first (Session.wanted, ChunkStreamer.wanted): the chunks it
## waits for are made before the rings round the player, and while it lags behind
## (wanted_only) nothing else is made.
func _test_wanted() -> void:
	var gen := WorldGen.new(42, 40)
	gen.threads = false
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(8.0, 20.0, 8.0) * WorldData.CELL
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	var made: Array = []
	gen.made.connect(func(key: Vector2i, _stage: int) -> void: made.append(key))
	var want := Vector2i(3, 0)
	s.wanted = [want]
	s.wanted_only = true
	var calls := 0
	while not gen.needed(want).is_empty() and calls < 100000:
		s.make_chunks(2000, 2000, 4)
		calls += 1
	_check(gen.stage_of(want) == WorldGen.SHAPED and made.all(func(k: Vector2i) -> bool: return maxi(absi(k.x - want.x), absi(k.y)) <= 1),
		"a wanted chunk is made first, with only what it needs (%d chunks)" % made.size())
	made.clear()
	s.make_chunks(2000, 2000, 4)
	_check(made.is_empty() and s._gen_job == null and gen.stage_of(Vector2i(-1, 0)) == 0,
		"while the client lags nothing but the wanted chunks is made")
	s.wanted_only = false
	s.make_chunks(2000, 2000, 4)
	_check(s._gen_job != null or not made.is_empty(), "then the rings round the player are made again")


## The zones reach as far as the widest screen of the players needs (a wide window on a
## computer), never less than ZONE nor more than ZONE_MOST.
func _test_reach() -> void:
	_check(Session.reach_for(Vector2.ZERO) == Session.ZONE, "a screen not told is a zone of ZONE")
	_check(Session.reach_for(Vector2(24.0, 11.0)) == Session.ZONE, "a phone's screen needs no more than ZONE")
	_check(Session.reach_for(Vector2(79.0, 20.0)) == Session.ZONE_MOST, "a wide window reaches farther, at most ZONE_MOST")
	_check(Session.reach_for(Vector2(1e9, 1e9)) == Session.ZONE_MOST and Session.reach_for(Vector2(INF, 0.0)) == Session.ZONE,
		"a screen too large or not finite is bounded")
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	_check(s.reach() == Session.ZONE and s.drop() == Session.DROP, "a phone's zone and drop as before")
	a.view_half = Vector2(50.0, 20.0)
	_check(s.reach() == Session.reach_for(a.view_half) and s.reach() > Session.ZONE and s.drop() == s.reach() + 4,
		"a wider screen moves the zone and the drop out")


## The order the session makes chunks in (Session._way_score, user 2026-11-15): going
## north, the row along the way first, ahead before behind, then the rows beside it;
## standing, ring by ring, the middles of a ring's sides before its corners.
func _test_way_order() -> void:
	var S := load("res://src/shared/game/session.gd")
	var north := Vector2(0, -1)
	_check(S._way_score(Vector2(0, -2), north) < S._way_score(Vector2(0, 2), north)
		and S._way_score(Vector2(0, 2), north) < S._way_score(Vector2(1, 0), north)
		and S._way_score(Vector2(1, -4), north) < S._way_score(Vector2(2, 0), north),
		"going, the way's row first from the player, ahead before behind as far, then the rows beside it")
	_check(S._way_score(Vector2(0, 1), Vector2.ZERO) < S._way_score(Vector2(1, 1), Vector2.ZERO)
		and S._way_score(Vector2(1, 1), Vector2.ZERO) < S._way_score(Vector2(2, 0), Vector2.ZERO),
		"standing, ring by ring round the player, a ring's corners last, never from a corner of the square")


## The session writes and reads its own part of world.json, the same for single player and
## the server (audit GAME-3/UI-1/DATA-5): what one session saved comes back whole into a
## fresh one; the fights only on a server, the teams written by it alone; a save from before things could be
## placed gets its chest and campfire back on either; a world with nothing saved gets the
## camp of the start.
func _test_saved() -> void:
	var gen := WorldGen.new(42, 40)
	var clock := Clock.new()
	var s := Session.new(gen.world, gen, clock, Rules.new(), Placed.new())
	var key := WorldData.chunk_key(gen.spawn_guess.x, gen.spawn_guess.z)
	s.make_chunk(key)
	var spot := WorldGen.find_spawn(gen.world, gen.spawn_guess)
	clock.day = 7
	clock.season = 2
	s.placed.put(Placed.CAMPFIRE, spot)
	s.teams.from_dict({"teams": [{"id": 1, "name": "Fox", "lead": 2, "members": [2, 3]}], "names": {"2": "Ann", "3": "Bob"}, "next": 2})
	s.decay.on = false
	s.peace.spots = [Vector2(spot.x + 0.5, spot.z + 0.5)]
	var info := {"seed": 42, "settings": {}, "mods": ["core"]}
	var saved: Dictionary = s.to_saved(info, "2026-01-01 10:00:00", 12.0, true)
	_check(saved.get("created") == "2026-01-01 10:00:00" and saved.get("played") == 12.0 and saved.has("teams")
		and saved.has("fights") and saved.get("seed") == 42 and saved.get("numberings") == gen.numberings,
		"a session's save names the world and holds its parts, the teams on a server")
	_check(saved.get("spawn") == gen.start_to_saved() and saved.spawn.size() == 3, "and the start of the world")
	_check(saved.get("start") == [spot.x + 0.5, spot.z + 0.5], "and where newcomers come in")
	var alone: Dictionary = s.to_saved(info, "", 0.0, false)
	_check(not alone.has("teams") and not alone.has("start"), "single player's save leaves the teams to the server's")
	var json: Dictionary = JSON.parse_string(JSON.stringify(saved))
	var clock2 := Clock.new()
	Session.read_clock(clock2, json)
	var gen2 := WorldGen.new(42, 40)
	var s2 := Session.new(gen2.world, gen2, clock2, Rules.new(), Placed.new())
	s2.make_chunk(key)
	s2.from_saved(json, Vector3.ZERO, true)
	var again: Dictionary = s2.to_saved(info, str(json.created), float(json.played), true)
	var a: Dictionary = JSON.parse_string(JSON.stringify(saved))
	var b: Dictionary = JSON.parse_string(JSON.stringify(again))
	a.erase("saved")
	b.erase("saved")
	_check(clock2.day == 7 and s2.placed.things.size() == 1 and not s2.decay.on and s2.teams.names.size() == 2,
		"a fresh session gets the clock, the things, the decay and the teams back")
	_check(a == b, "what a session saved comes back whole: saved again it is the same")
	_check(s2.peace.spots[0] == Vector2(spot.x + 0.5, spot.z + 0.5), "it starts where it did, wherever the ground is free by now")
	var s3 := Session.new(gen2.world, gen2, Clock.new(), Rules.new(), Placed.new())
	s3.from_saved(json, Vector3.ZERO, false)
	_check(s3.teams.names.size() == 2 and s3.teams.together(2, 3), "single player knows a server's teams: whose land one may work on")
	_check(s3.peace.spots.is_empty(), "but has no peaceful circle: its start is one's own")
	var c := [spot.x, spot.y, spot.z]
	for server in [true, false]:
		var old := Session.new(gen2.world, gen2, Clock.new(), Rules.new(), Placed.new())
		var format_1 := {"format": 1, "seed": 1.0, "props": {"chest": c}, "chest": {"slots": []}}
		old.from_saved(WorldStore.SaveMigrations.world(format_1), Vector3.ZERO, server)
		_check(old.placed.things.size() == 1 and old.placed.things[0].item == WorldStore.SaveMigrations.OLD_CHEST,
			"a save from before things could be placed gets its chest back (%s)" % ("server" if server else "single player"))
	var fresh := Session.new(gen2.world, gen2, Clock.new(), Rules.new(), Placed.new())
	fresh.from_saved({}, (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL, true)
	_check(not fresh.placed.things.is_empty(), "a world with nothing saved gets the camp of the start")
	var camp: Array[Vector2] = [Vector2(spot.x + 0.5, spot.z + 0.5)]
	for e: Dictionary in fresh.placed.things:
		camp.append(Peace.spot_of(e))
	_check(fresh.peace.spots == camp, "and a server's knows them for the start's: %s" % [fresh.peace.spots])
	json.erase("start")
	for junk: Variant in [null, [1.0], ["a", 2.0], {"x": 1}, 7]:
		if junk != null:
			json.start = junk
		var before := Session.new(gen2.world, gen2, Clock.new(), Rules.new(), Placed.new())
		before.from_saved(json, (Vector3(spot) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL, true)
		_check(before.peace.spots[0] == camp[0], "a save that says no start (%s) starts where the ground is free" % [junk])


## A demo or test world saved when the stairs of its houses were things: they are gone where the generator lays them as
## blocks now (Session.still_set), but not on a chunk the player changed, whose cells come from the save, nor any a
## player set down.
func _test_old_stairs() -> void:
	for gen in [TestGround.new(), load("res://src/shared/world/demo_world.gd").new(WorldStore.DEMO_SEED, 48, {})]:
		var old: Array = gen.old_stairs()
		var columns: Array = old[1].keys()
		var put := func(item: String, at: Vector2i, more := {}) -> Dictionary:
			return {"item": item, "cell": [at.x, 24, at.y], "turn": 0}.merged(more)
		var list: Array = columns.map(func(at: Vector2i) -> Dictionary: return put.call(old[0], at))
		var kept := [put.call(old[0], columns[0] + Vector2i(0, 40)), put.call(old[0], columns[0], {"by": 3}), put.call("tools:chest", columns[1])]
		var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
		s.from_saved(JSON.parse_string(JSON.stringify({"placed": list + kept})), Vector3.INF, false)
		_check(columns.size() >= 8 and s.placed.things.size() == kept.size(),
			"the %d old stairs of the plan are gone from an older save, a player's stay: %s" % [columns.size(), s.placed.things.size()])
		var key := WorldData.chunk_key(columns[0].x, columns[0].y)
		gen.saved = Changed.new()
		gen.saved.keys = [key]
		var mine := columns.filter(func(at: Vector2i) -> bool: return WorldData.chunk_key(at.x, at.y) == key).size()
		_check(mine > 0 and Session.still_set(list + kept, gen).size() == mine + kept.size() and Session.still_set(list, WorldGen.new(42, 40)).size() == list.size(),
			"those on a chunk the player changed stay (%d of %d), and all of another world" % [mine, columns.size()])


## A store that has only the chunks `keys` (WorldGen.saved).
class Changed extends RefCounted:
	var keys: Array = []

	func has_chunk(key: Vector2i) -> bool:
		return keys.has(key)


## The things first seen are noted as events (a campfire, a station, a fossil) when they
## come into the knowledge, not by a look over every item seen once a second (2026-12-03
## audit GAME-110); a knowledge read anew is looked at whole again.
func _test_notice_seen() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 2, z, Mat.GRASS)
	var s := Session.new(w, null, Clock.new(), Rules.of({}), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	a.at = Vector3(10.5, 3.0, 10.5) * WorldData.CELL
	var shop := Workshop.new(a, s.placed, s.rules)
	s.add_player(a, shop)
	var knows = shop.knowledge
	for id: String in ["resources:fiber", "resources:stone", "resources:branch"]:
		knows.seen[id] = true
	s.notice._events(a, knows, null)
	_check(not knows.events.has("fossil") and s.notice._looked[knows.get_instance_id()][0] == knows.seen.size(),
		"nothing of note among the first things seen")
	knows.seen["materials:ammonite"] = true
	s.notice._events(a, knows, null)
	_check(knows.events.has("fossil"), "a fossil seen after is noted")
	# Another player's knowledge as big, the fossil first, read into the same object.
	var d: Dictionary = knows.to_dict()
	d.seen = ["materials:ammonite", "resources:stone", "resources:branch", "resources:fiber"]
	knows.from_dict(d)
	knows.events = {}
	s.notice._events(a, knows, null)
	_check(knows.events.has("fossil"), "the knowledge read anew is looked at whole again")


## A server's world that waits for its players while nobody is in it (Runner.waiting, Config.wait_empty): its time stands,
## and goes on from there.
func _test_waiting() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 5, z, Mat.GRASS)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var run := Runner.new(s)
	run.pausable = false
	run.playing = true
	run.waiting = true
	var at := [s.clock.now(), s.clock.ran]
	for i in 60:
		run._process(0.05)
	_check([s.clock.now(), s.clock.ran] == at, "a world that waits stands still: %s" % [[s.clock.now(), s.clock.ran]])
	run.waiting = false
	for i in 60:
		run._process(0.05)
	_check(absf(s.clock.ran - at[1] - 3.0) < 0.06, "and goes on without the time it waited: %.2f s" % (s.clock.ran - at[1]))
	run.free()


class Way extends RefCounted:
	var looked := 0

	func look(cells: int) -> void:
		looked += cells


## A way in a yard (a wolf's in, a sheep's home) is looked for with every tick of the animals, not with the yard's own
## steps, two a second: a beast of the night would not find its way in before it goes home.
func _test_yard_ways() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	s.start_wildlife(5)
	var way := Way.new()
	s.yard._out[0] = {"beast": {"raid_way": way}}
	for i in 10:
		s.step_wildlife(0.05)
	_check(way.looked == 10 * s.yard.WAY_LOOKS, "a yard's ways are looked for every tick (%d cells in 10)" % way.looked)
	s.yard._out.clear()
	s.close()


## The server's tick under a load (audit TEST-109): 8 players apart, 1,000 things set down
## (chests, fires, beds, torches), animals round them, 300 ticks of 0.05 s. A generous
## limit, to see a step grow with the world (each part's mean is printed when it fails).
func _test_load() -> void:
	var gen := WorldGen.new(42, 40)
	var s := Session.new(gen.world, gen, Clock.new(), Rules.new(), Placed.new())
	gen.generate_area(Vector2i.ZERO, Vector2i(12, 12))
	for i in 8:
		var who := Survivor.new()
		who.body = Body.new()
		var at := Vector3(32.5 + (i % 4) * 40.0, 0.0, 32.5 + (i / 4) * 40.0)
		who.at = Vector3(at.x, gen.world.surface_y(floori(at.x), floori(at.z)) + 1.0, at.z) * WorldData.CELL
		s.add_player(who, Workshop.new(who, s.placed, s.rules))
	var kinds := ["tools:chest", "tools:wooden_bed", "tools:stool", "tools:workbench"]
	var n := 0
	for i in 1000:
		var x := 20 + (i % 40) * 4
		var z := 20 + (i / 40) * 4
		if not s.placed.put(kinds[i % kinds.size()], Vector3i(x, gen.world.surface_y(x, z) + 1, z)).is_empty():
			n += 1
	s.start_wildlife(5)
	var parts := {"clock": 0, "players": 0, "things": 0, "wildlife": 0, "storms": 0}
	for i in 300:
		var t := Time.get_ticks_usec()
		s.step_clock(0.05)
		var t2 := Time.get_ticks_usec()
		parts.clock += t2 - t
		s.step_players(0.05)
		t = Time.get_ticks_usec()
		parts.players += t - t2
		s.step_things(0.05)
		t2 = Time.get_ticks_usec()
		parts.things += t2 - t
		s.step_wildlife(0.05)
		t = Time.get_ticks_usec()
		parts.wildlife += t - t2
		s.step_storms(0.05)
		parts.storms += Time.get_ticks_usec() - t
	var total := 0
	for k: String in parts:
		total += parts[k]
	var mean := total / 300.0 / 1000.0
	var said := []
	for k: String in parts:
		said.append("%s %.2f" % [k, parts[k] / 300.0 / 1000.0])
	_check(n > 600 and mean < LOAD_TICK_MS, "8 players and %d things: a tick %.2f ms at most %.0f (%s)" % [n, mean, LOAD_TICK_MS, ", ".join(said)])



## A session closed lets its players go, and with them the whole session (a character holds
## the session's wildfire, whose actions see the players as people: a cycle that would leak
## the world at every exit or return to the menu without Session.close).
func _test_close() -> void:
	var refs := _closed_session(true)
	_check(refs.all(func(r: WeakRef) -> bool: return r.get_ref() == null),
		"a closed session and its player are freed once let go")
	refs = _closed_session(false)
	_check(refs.any(func(r: WeakRef) -> bool: return r.get_ref() != null),
		"(an unclosed one is still held by the cycle, which this test proves)")
	# The cycle left above is broken here, so the run ends with nothing leaked.
	for r: WeakRef in refs:
		var o: Object = r.get_ref()
		if o != null and o.get_script() == Session:
			o.close()


func _closed_session(close: bool) -> Array:
	var w := WorldData.new(8, Vector2i(WorldData.CHUNK, WorldData.CHUNK))
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var a := Survivor.new()
	a.body = Body.new()
	s.add_player(a, Workshop.new(a, s.placed, s.rules))
	if close:
		s.close()
	return [weakref(s), weakref(a), weakref(s.wildfire)]


## A character with a server's id, as Crews asks of the players.
class Mate extends "res://tests/unit/test_case.gd".Survivor:
	var id := 0
	var nags: Array[String] = []
	var tool_uses := 0

	func nag(_reason: String, text: String) -> void:
		nags.append(text)

	func use_tool() -> void:
		tool_uses += 1


## Work in a group (Crews, decision 210): one near with an axe joins a tree being felled, the
## lead's swing comes back ×2.2 shorter for two, ×3.3 for three, up to ×5.5 for five; each
## helper pays stamina and the axe's wear and learns chopping, its figure swings along; no
## axe, too far, a full group, one's own work or a group of one's own are refused; the
## same button leaves; the lead stopping ends it. A station's job goes the group's pace faster.
func _test_crews() -> void:
	var w := WorldData.new(8, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.GRASS)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.placed.world = w
	var crews = s.crews
	var people: Array = []
	for i in 7:
		var m := Mate.new()
		m.id = 10 + i
		m.body = Body.new()
		m.at = Vector3(20.5 + i * 0.5, 2.0, 20.5) * WorldData.CELL
		m.inventory.add("tools:stone_axe", 1)
		m.hands = ["tools:stone_axe", ""]
		s.add_player(m, Workshop.new(m, s.placed, s.rules))
		people.append(m)
	var lead: Mate = people[0]
	var tree := Vector3(19.5, 2.5, 19.5) * WorldData.CELL
	var told: Array = []
	crews.helped.connect(func(id: int, kind: String, seconds: float, at: Vector3) -> void: told.append([id, kind, seconds, at]))
	var now := 100.0
	_check(is_equal_approx(crews.worked(lead, "chop", tree, 0.9, now, s.players), 1.0) and crews.works.has(lead.id),
		"one alone at a tree works at their own pace, and the work may be joined")
	_check(is_equal_approx(crews.worked(lead, "mow", tree, 0.9, now, s.players), 1.0) and crews.works[lead.id].kind == "chop",
		"mowing is no work for a group")
	var b: Mate = people[1]
	_check(crews.joinable(b, now).size() == 1 and crews.joinable(b, now)[0] == [lead.id, "chop", tree]
		and crews.joinable(lead, now).is_empty(), "the one near sees the work to join, the lead not their own")
	b.hands = ["", ""]
	_check(not crews.join(b, lead, now) and b.nags.has("[you_need_the_tool_of_this_work]"), "bare hands do not join a felling")
	b.hands = ["tools:stone_axe", ""]
	var far: Mate = people[6]
	far.at = Vector3(40.5, 2.0, 40.5) * WorldData.CELL
	_check(not crews.join(far, lead, now) and crews.joinable(far, now).is_empty(), "one far away neither sees nor joins it")
	_check(not crews.join(lead, lead, now) and not crews.join(b, null, now), "nobody joins themself or nobody")
	var stamina: float = b.vitals.stamina
	var points: float = b.skills.points_of(Skills.of_role("chop").id)
	_check(crews.join(b, lead, now) and crews.helps[b.id] == lead.id, "one near with an axe joins")
	var pace: float = crews.worked(lead, "chop", tree, 0.9, now, s.players)
	_check(is_equal_approx(pace, 2.2), "two at it work ×2.2: %s" % pace)
	_check(b.vitals.stamina < stamina and b.skills.points_of(Skills.of_role("chop").id) > points
		and b.tool_uses == 1,
		"the helper pays the stamina and the axe's wear and learns chopping")
	_check(told.size() == 1 and told[0][0] == b.id and is_equal_approx(told[0][2], 0.9 / 2.2) and told[0][3] == tree,
		"the helper's figure swings along, as quick as the lead's swing: %s" % [told])
	_check(not crews.join(lead, b, now), "the lead of a group helps nobody else")
	for i in range(2, 5):
		_check(crews.join(people[i], lead, now), "the %d-th joins" % (i + 1))
	_check(not crews.join(people[5], lead, now) and crews.joinable(people[5], now).is_empty(),
		"a group of five is full: the sixth neither sees nor joins it")
	_check(is_equal_approx(crews.worked(lead, "chop", tree, 0.9, now, s.players), 5.5), "five at it work ×5.5")
	_check(crews.join(people[4], lead, now) and not crews.helps.has(people[4].id), "the same button leaves")
	_check(is_equal_approx(crews.worked(lead, "chop", tree, 0.9, now, s.players), 4.4), "four at it work ×4.4")
	people[3].vitals.stamina = 0.0
	_check(is_equal_approx(crews.worked(lead, "chop", tree, 0.9, now, s.players), 3.3) and not crews.helps.has(people[3].id),
		"a helper with no strength left drops out: three work ×3.3")
	people[2].hands = ["", ""]
	crews.step(s.players, s.workshops, s.placed, now + 0.5, 0.5)
	_check(not crews.helps.has(people[2].id) and crews.helps.has(b.id), "a helper who put the axe away drops out")
	crews.step(s.players, s.workshops, s.placed, now + 0.9 + Crews.LINGER + 0.1, 0.5)
	_check(crews.works.is_empty() and crews.helps.is_empty(), "the lead stopped: the group breaks up")
	crews.worked(lead, "chop", tree, 0.9, now, s.players)
	crews.join(b, lead, now)
	crews.finish(lead.id)
	_check(crews.helps.is_empty(), "the tree down ends the help")
	# A build teaches by the piece: the helper learns the points the lead's swing taught, whatever it lasted.
	crews.worked(lead, "build", tree, 0.3, now, s.players)
	crews.join(b, lead, now)
	var learnt: Array[float] = []
	for taught: float in [1.0, 0.0]:
		var was: float = b.skills.points_of(Skills.of_role("build").id)
		crews.worked(lead, "build", tree, 0.3, now, s.players, taught)
		learnt.append(b.skills.points_of(Skills.of_role("build").id) - was)
	_check(learnt == [1.0, 0.0], "the helper of a build learns what the lead did, a point a new block: %s" % [learnt])
	crews.finish(lead.id)
	# At a station: the lead's job goes the group's pace faster; the helper at it learns.
	lead.inventory.add("tools:workbench", 1)
	_check(s.placed.put_from_bag(lead, "tools:workbench", -1, 40), "a workbench stands by the lead")
	var axe := Crafting.get_recipe("tools:stone_axe")
	for id in ["resources:flint", "materials:cord"]:
		lead.inventory.add(id, 1)
	lead.inventory.add("resources:branch", 2)
	var shop = s.workshops[0]
	var alone: float = shop.time_of(axe)
	_check(shop.start(axe) == 1, "the lead starts an axe at it")
	crews.step(s.players, s.workshops, s.placed, now + 10.0, 0.1)
	_check(crews.works.get(lead.id, {}).get("kind", "") == "craft", "a job at a station may be joined")
	b.hands = ["", ""]
	b.at = lead.at
	var craft_points: float = b.skills.points_of(Skills.of_role("craft").id)
	_check(crews.join(b, lead, now + 10.0), "bare hands join a station's job")
	crews.step(s.players, s.workshops, s.placed, now + 10.5, 1.0)
	_check(is_equal_approx(lead.crew_pace, 2.2) and is_equal_approx(shop.time_of(axe), alone / 2.2),
		"the job goes ×2.2 (%.2f s, alone %.2f s)" % [shop.time_of(axe), alone])
	_check(b.skills.points_of(Skills.of_role("craft").id) > craft_points and told[-1][0] == b.id and told[-1][1] == "reach",
		"the helper learns the craft and their figure works at the station")
	shop.cancel_all()
	crews.step(s.players, s.workshops, s.placed, now + 11.0, 0.5)
	crews.step(s.players, s.workshops, s.placed, now + 11.0 + Crews.LINGER + 0.1, 0.5)
	_check(crews.helps.is_empty() and is_equal_approx(lead.crew_pace, 1.0), "the job done, the help ends and the pace is the lead's own")
	# What lies in a kiln is fired by itself (Items.alone): nobody's work to join.
	var kiln: Dictionary = s.placed.put("tools:kiln", Vector3i(22, 2, 22), {"fuel": 3000.0})
	var brick := Crafting.get_recipe("tools:brick")
	lead.skills.gain("craft", 100000.0)
	lead.inventory.add("resources:clay", 3)
	_check(shop.start(brick) == 1 and kiln.items.works.size() == 1 and shop.queue.jobs.is_empty(), "a brick is laid into the kiln")
	crews.step(s.players, s.workshops, s.placed, now + 20.0, 0.1)
	_check(not crews.works.has(lead.id), "and is no work to join")
	s.remove_player(lead)
	_check(not crews.works.has(lead.id), "a player gone leaves no work behind")


## A character with a server's id and name, as Trades asks of the players.
class Trader extends Mate:
	var player_name := ""


## Duels (Duels, queue 2ж item 8): only one near is challenged; turned down, the same challenge
## waits; agreed, no blow lands while it counts down; then the two hit each other with PvP off,
## in one team and under a newcomer's protection, no fight tag and no protection lost; the blow
## that would take the last unit of health ends it, the striker the winner, and both get their
## health back; the end is told to those near; a third player still may not hit a duellist;
## giving up, running off, time and leaving end it; duels off on the server refuse a challenge.
func _test_duels() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var rules = Rules.of({"pvp": "off", "newcomer_minutes": 120})
	var s := Session.new(w, null, Clock.new(), rules, Placed.new())
	var du = s.duels
	var people: Array = []
	for i in 3:
		var m := Trader.new()
		m.id = 1 + i
		m.player_name = ["Аня", "Боря", "Вова"][i]
		m.body = Body.new()
		m.at = Vector3(4.0 + i * 2.0, 1.0, 4.0)
		s.add_player(m, Workshop.new(m, s.placed, s.rules))
		people.append(m)
	var a: Trader = people[0]
	var b: Trader = people[1]
	var c: Trader = people[2]
	var heard: Array = []
	du.ended.connect(func(how: String, names: Array, ids: Array, _at: Vector3) -> void: heard.append([how, names, ids]))
	var overs := {}
	du.over.connect(func(id: int, outcome: String) -> void: overs[id] = outcome)
	var now := Time.get_ticks_msec() / 1000.0
	c.at = Vector3(60.0, 1.0, 60.0)
	_check(not du.ask(a, c, now) and a.nags.has("[come_closer_to_challenge]") and not du.ask(a, a, now),
		"one far away or oneself is not challenged")
	c.at = Vector3(8.0, 1.0, 4.0)
	_check(du.ask(a, b, now) and du.view(b.id, s.players, now)[0] == [[a.id, "Аня"]] and du.view(a.id, s.players, now)[2] == b.id,
		"one near is challenged: the challenge waits for them")
	_check(du.answer(b, a, a.id, false, now) and not du.in_duel(a.id) and not du.ask(a, b, now + 1.0),
		"turned down, the same challenge waits a little")
	du.declined.clear()
	du.ask(a, b, now)
	_check(du.answer(b, a, a.id, true, now) and du.in_duel(a.id) and du.in_duel(b.id), "accepted, the duel begins")
	var health: float = b.vitals.health
	_check(not s.fights.strike(a, b, 2, a.position) and b.vitals.health == health, "no blow lands while it counts down")
	# Its first blow is now.
	du.duels[a.id].start = now - 0.1
	_check(s.fights.strike(a, b, 2, a.position) and b.vitals.health < health,
		"then they hit each other with PvP off and Боря under a newcomer's protection")
	_check(s.fights.tag_left(a.id) == 0.0 and s.fights.protection_left(a.id) > 0.0, "with no fight tag and no protection lost")
	_check(not s.fights.strike(c, b, 2, c.position) and not s.fights.strike(a, c, 2, a.position),
		"a third player is still out of it as PvP says")
	var v: Array = du.view(a.id, s.players, now)
	_check(v[1][0] == b.id and v[1][1] == "Боря" and v[1][4] == ceili(b.vitals.health) and v[1][5] == ceili(b.vitals.most),
		"each sees the other's health and its most")
	b.vitals.health = 5.0
	_check(s.fights.strike(a, b, 2, a.position) and not du.in_duel(a.id) and not b.is_dead() and b.vitals.health == health,
		"the blow that would take the last unit ends it, and Боря gets his health back")
	_check(heard.size() == 1 and heard[0][0] == "[s_won_the_duel_against]" and heard[0][1] == ["Аня", "Боря"],
		"the winner is told to those near")
	_check(overs == {a.id: "won", b.id: "lost"}, "and each duellist how it ended for them")
	# One team duels too; giving up ends it.
	s.teams.invite(a.id, "Аня", b.id, now)
	s.teams.accept(b.id, "Боря", a.id, now)
	du.ask(a, b, now)
	du.answer(b, a, a.id, true, now)
	du.duels[a.id].start = now - 0.1
	_check(s.teams.together(a.id, b.id) and s.fights.why_not(a, b).is_empty(), "two of one team duel too")
	_check(du.give_up(b, s.players) and not du.in_duel(a.id) and heard[-1][0] == "[s_gave_up_the_duel_to]", "giving up ends it")
	# Running off is giving up; time's end is a draw; leaving breaks it off.
	du.ask(a, b, now)
	du.answer(b, a, a.id, true, now)
	b.at = Vector3(4.0 + Duels.SLACK * 2.0 + 4.0, 1.0, 4.0)
	du.step(s.players, now + 5.0)
	_check(not du.in_duel(a.id) and heard[-1][1] == ["Боря", "Аня"] and overs == {a.id: "won", b.id: "lost"},
		"the one who ran off gives it up")
	b.at = Vector3(6.0, 1.0, 4.0)
	du.ask(a, b, now)
	du.answer(b, a, a.id, true, now)
	du.step(s.players, now + Duels.COUNTDOWN + Duels.LENGTH + 1.0)
	_check(not du.in_duel(a.id) and heard[-1][0] == "[the_duel_of_s_and_s_is_a_draw]" and overs[a.id] == "draw",
		"time's end is a draw")
	du.ask(a, b, now)
	du.answer(b, a, a.id, true, now)
	s.remove_player(b)
	_check(not du.in_duel(a.id) and a.said[-1] == "[the_duel_broke_off]" and overs[a.id] == "off", "one leaving breaks it off")
	rules.duels = false
	_check(not du.ask(a, c, now) and a.nags.has("[duels_are_off_on_this_server]"), "a server with duels off refuses a challenge")


## Trading (Trades, queue 2ж item 7): only one near is asked; turned down, the same asking waits;
## agreed, each offers slots of their own bag, any change takes both agreements back, both agreeing
## swap the things whole; a bag without room stops the swap with nothing moved; a stack offered
## that leaves its slot leaves the offer; parted too far, the trade breaks off; leaving ends it.
func _test_trades() -> void:
	var w := WorldData.new(8, Vector2i(16, 16))
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var tr = s.trades
	var people: Array = []
	for i in 3:
		var m := Trader.new()
		m.id = 1 + i
		m.player_name = ["Аня", "Боря", "Вова"][i]
		m.body = Body.new()
		m.at = Vector3(4.0 + i * 2.0, 1.0, 4.0) if i < 2 else Vector3(60.0, 1.0, 60.0)
		s.add_player(m, Workshop.new(m, s.placed, s.rules))
		people.append(m)
	var a: Trader = people[0]
	var b: Trader = people[1]
	var far: Trader = people[2]
	var told: Array = []
	tr.changed.connect(func(ids: Array) -> void: told.append(ids))
	var now := 100.0
	_check(not tr.ask(a, far, now) and a.nags.has("[come_closer_to_trade]"), "one far away is not asked to trade")
	_check(not tr.ask(a, a, now), "nor is oneself")
	_check(tr.ask(a, b, now) and tr.view(b.id, s.players)[0] == [[a.id, "Аня"]] and tr.view(a.id, s.players)[2] == b.id,
		"one near is asked: the asking waits for them, the asker waits for the answer")
	_check(tr.answer(b, a, a.id, false, now) and not tr.trading(a.id) and a.said.size() == 1, "turned down, the asker is told")
	_check(not tr.ask(a, b, now + 1.0), "and may not ask again at once")
	_check(tr.ask(a, b, now + Trades.DECLINE_WAIT + 1.0), "but a little later")
	_check(not tr.answer(b, a, 999, true, now), "an asking nobody made is not answered")
	_check(tr.answer(b, a, a.id, true, now + Trades.DECLINE_WAIT + 2.0) and tr.trading(a.id) and tr.trading(b.id)
		and tr.view(b.id, s.players)[0].is_empty(), "agreed, the trade starts and the asking is gone")
	a.inventory.add("resources:stone", 10)
	b.inventory.add("tools:stone_axe", 1)
	var stone := a.inventory.slots.find(a.inventory.slots.filter(func(x: Variant) -> bool: return x != null and x[0] == "resources:stone")[0])
	var axe := b.inventory.slots.find(b.inventory.slots.filter(func(x: Variant) -> bool: return x != null and x[0] == "tools:stone_axe")[0])
	_check(not tr.ready(a, true, s.players), "nothing offered by anyone: nothing to agree to")
	_check(tr.put(a, stone, 999) and tr.view(a.id, s.players)[1][2] == [[stone, 10]], "an offer counts at most the stack")
	_check(not tr.put(a, 15, 1), "an empty slot is not offered")
	_check(tr.put(a, stone, 6) and tr.put(b, axe, 1), "each offers from their own bag")
	_check(tr.view(a.id, s.players)[1][3][0][0] == "tools:stone_axe", "each sees what the other offers")
	_check(tr.ready(a, true, s.players) and tr.view(b.id, s.players)[1][5], "one agrees, the other sees it")
	tr.put(b, axe, 0)
	_check(not tr.view(b.id, s.players)[1][5], "a change of an offer takes the agreement back")
	tr.put(b, axe, 1)
	# A stack offered that leaves its slot leaves the offer.
	var stones = a.inventory.take_slot(stone, 10)
	tr.step(s.players, now + 30.0)
	_check(tr.view(a.id, s.players)[1][2].is_empty(), "the stack gone from its slot is gone from the offer")
	a.inventory.slots[stone] = stones
	tr.put(a, stone, 6)
	# Боря's bag full, his axe kept: nothing moves.
	tr.put(b, axe, 0)
	var room: Array = []
	for i in b.inventory.slots.size():
		if b.inventory.slots[i] == null:
			b.inventory.slots[i] = ["resources:log", 1]
			room.append(i)
	a.said.clear()
	tr.ready(a, true, s.players)
	tr.ready(b, true, s.players)
	_check(tr.trading(a.id) and a.inventory.count("resources:stone") == 10 and b.inventory.count("tools:stone_axe") == 1
		and a.said.size() == 1 and not tr.view(a.id, s.players)[1][4], "no room in a bag: nothing moves, both are told and asked again")
	for i: int in room:
		b.inventory.slots[i] = null
	tr.put(b, axe, 1)
	tr.ready(b, true, s.players)
	_check(tr.ready(a, true, s.players) and not tr.trading(a.id) and not tr.trading(b.id), "both agreeing end the trade")
	_check(a.inventory.count("resources:stone") == 4 and a.inventory.count("tools:stone_axe") == 1
		and b.inventory.count("resources:stone") == 6 and b.inventory.count("tools:stone_axe") == 0, "and swap the things whole")
	# A chest offered with things in it: emptied in the bag after the other agreed, it is another offer.
	var packed := Inventory.new(16)
	packed.add("materials:iron_bar", 5)
	packed.add("resources:stone", 1)
	a.inventory.add("tools:chest", 1, 0, packed.to_dict())
	tr.ask(a, b, now + 100.0)
	tr.answer(b, a, a.id, true, now + 100.0)
	var chest: int = a.inventory.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == "tools:chest")
	var paid: int = b.inventory.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == "resources:stone")
	_check(tr.put(a, chest, 1) and tr.put(b, paid, 6) and tr.ready(b, true, s.players), "a chest with iron in it is offered and agreed to")
	a.inventory.close(chest, a.inventory.open(chest))
	tr.step(s.players, now + 101.0)
	_check(tr.view(a.id, s.players)[1][5], "looked into, it is the same offer")
	var inside = a.inventory.open(chest)
	inside.remove("materials:iron_bar", 5)
	a.inventory.close(chest, inside)
	_check(tr.ready(a, true, s.players) and tr.trading(a.id) and a.inventory.count("tools:chest") == 1
		and b.inventory.count("resources:stone") == 6 and not tr.view(a.id, s.players)[1][5],
		"the iron taken out of it, the other's agreement is taken back and nothing is swapped")
	tr.cancel(a, s.players)
	# Parted too far, the trade breaks off; leaving the world ends the next one.
	tr.ask(a, b, now + 200.0)
	tr.answer(b, a, a.id, true, now + 200.0)
	b.at = Vector3(4.0 + Trades.SLACK + 6.0, 1.0, 4.0)
	tr.step(s.players, now + 201.0)
	_check(not tr.trading(a.id) and b.said.has("[too_far_apart_to_trade]"), "parted too far, the trade breaks off")
	b.at = Vector3(6.0, 1.0, 4.0)
	tr.ask(a, b, now + 300.0)
	tr.answer(b, a, a.id, true, now + 300.0)
	s.remove_player(a)
	_check(not tr.trading(b.id) and not tr.trading(a.id), "one leaving the world ends their trade")
	_check(not told.is_empty(), "the changes are told")
