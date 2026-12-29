extends "res://tests/unit/test_case.gd"
## The chunk streamer's scheduler (ChunkStreamer.run_jobs with ChunkJob, REND-2) over a small
## world, with a stand-in for Main: the ground first and the plants after while the screen
## has a hole, an edit while a far chunk is streamed (set aside and taken up where it
## stopped), an edit of the chunk being streamed, and a chunk the server forgets while it is
## built. After every step the job and the target agree (see ChunkStreamer.has_target).
## Most steps are taken one at a time: run_jobs given more than its budget as spent takes
## exactly one step (a column of the chunk, or one finishing part). Then the same chunks
## built in worker threads (ChunkWorkers): the same buffers, an edit and a reload of the
## tables under a thread's job.

const ChunkJob := preload("res://src/client/world/chunk_job.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const StreamSlack := preload("res://src/client/world/stream_slack.gd")
const ChunkWorkers := preload("res://src/client/world/chunk_workers.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")

## What run_jobs is told the frame spent already: over any budget, so it takes one step.
const ONE_STEP := 1 << 30
## Steps a chunk takes at most, one at a time (its columns, then its finishing parts).
const CHUNK_STEPS := 2 * WorldData.CHUNK * WorldData.CHUNK + 64


## As much of Main as the streamer reads while it builds and frees chunks.
class FakeMain extends RefCounted:
	var ready_to_play := true
	var player := FakePlayer.new()
	var view := FakeView.new()
	var world_root := Node3D.new()
	var drifts_root := Node3D.new()
	var hud := FakeHud.new()
	var perf := FakePerf.new()
	var props := FakeProps.new()
	var roof := FakeRoof.new()
	var world_maker := FakeMaker.new()
	var mirror := FakeMirror.new()
	## Null: the drifts are built with each chunk (_test_drifts_later sets one).
	var clock = null
	var world_mat: Material = null
	var water_mat: Material = null
	var grass_mat: Material = null
	var leaves_mat: Material = null
	var leaf_shadow_mat: Material = null
	var bush_mat: Material = null
	var low_mat: Material = null
	var volume_mat: Material = null
	var volume_caster_mat: Material = null
	var grass_mesh: Mesh = null
	var clump_mesh: Mesh = null
	var disc_mesh: Mesh = null
	var bush_mesh: Mesh = null

	func free_nodes() -> void:
		world_root.free()
		drifts_root.free()


class FakePlayer extends RefCounted:
	var position := Vector3.ZERO
	var at_level := 0

	func level() -> int:
		return at_level


## A screen of 6 × 6 world units: only the player's chunk is on it.
class FakeView extends RefCounted:
	var camera := FakeCamera.new()
	var image_size := Vector2(1, 1)
	var viewport = null
	var first_person := false


class FakeCamera extends RefCounted:
	var size := 6.0


class FakeHud extends RefCounted:
	var perf := FakePerf.new()
	var minimap = null


class FakePerf extends RefCounted:
	var chunks := 0

	func mark(_what: String) -> void:
		pass


class FakeProps extends RefCounted:
	var drop_nodes := {}
	var rebuilt := 0

	func show_drops(_key: Vector2i, _a := false, _b := false) -> void:
		pass

	func hide_drops(_key: Vector2i) -> void:
		pass

	func fed_shown(_key: Vector2i) -> bool:
		return false

	func show_fed(_key: Vector2i) -> void:
		pass

	func hide_fed(_key: Vector2i) -> void:
		pass

	func drops_rebuilt() -> void:
		rebuilt += 1

	func on_cell_changed(_cell: Vector3i) -> void:
		pass

	func refit_boxes() -> void:
		pass


class FakeRoof extends RefCounted:
	func fill_chunk(_w, _key: Vector2i, _part := 0) -> void:
		pass

	func touch(_w, _cell: Vector3i) -> void:
		pass

	func owns(_key: Vector2i) -> bool:
		return true

	func flush() -> void:
		pass


## The session's maker: the test world is made beforehand, nothing more is.
class FakeMaker extends RefCounted:
	var gen_us := 0

	func make_chunk(_key: Vector2i) -> void:
		pass

	func forget_far(_n: int) -> void:
		pass


class FakeClock extends RefCounted:
	var snow := 0.0
	var snowing := 0.0


class FakeMirror extends RefCounted:
	func send_input() -> void:
		pass


var game: FakeMain
var streamer
var gen: WorldGen
var home: Vector2i
## The chunks made (SHAPED): 3 × 3 round `home`.
var made: Array[Vector2i] = []
## Steps after which the job and the target did not agree, with what was wrong.
var _broken: Array[String] = []


func run() -> void:
	_setup()
	_test_ground_first()
	_test_edit_while_streaming()
	_test_edit_of_streamed()
	_test_edit_beside_streamed()
	_test_trunk_beside()
	_test_keep_job()
	_test_grow_again()
	_test_unload_during_job()
	_test_drifts_later()
	_test_pick_order()
	_test_stream_slack()
	_test_plants_parked()
	_test_parts_told()
	_test_phone()
	_test_phone_turned()
	_test_loading()
	_test_due()
	_test_due_job()
	_test_one_by_one()
	_test_threads()
	_test_build_around()
	_check(_broken.is_empty(), "the job and the target agree after every step: %s" % [_broken.slice(0, 5)])
	game.free_nodes()


func _setup() -> void:
	gen = WorldGen.new(20261128, 40)
	home = WorldData.chunk_key(gen.spawn_guess.x, gen.spawn_guess.z)
	gen.generate_area(home - Vector2i(1, 1), home + Vector2i(2, 2))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			made.append(home + Vector2i(dx, dz))
	game = FakeMain.new()
	var mid := (Vector2(home) + Vector2(0.5, 0.5)) * (WorldData.CHUNK * WorldData.CELL)
	game.player.position = Vector3(mid.x, 20.0, mid.y)
	game.player.at_level = gen.world.surface_y(int(mid.x / WorldData.CELL), int(mid.y / WorldData.CELL))
	streamer = ChunkStreamer.new(game)
	# The steps are counted here: the stepped path (the browser's); _test_threads turns the
	# worker threads on.
	streamer.threads = false
	streamer.prepare(gen)


## One step of run_jobs, then the agreement of the job and the target.
func _step(spent := ONE_STEP) -> void:
	streamer.run_jobs(spent)
	_agree("run_jobs")


func _agree(after: String) -> void:
	var s = streamer
	var j: ChunkJob = s.job
	if j != null:
		if s.has_target != (not j.edit and not j.keep):
			_broken.append("%s: has_target %s with a job edit %s keep %s" % [after, s.has_target, j.edit, j.keep])
		elif s.has_target and s.target != j.key:
			_broken.append("%s: target %s, job %s" % [after, s.target, j.key])
	if s.stashed != null and s.stashed.edit:
		_broken.append("%s: an edit set aside" % after)
	if s.stashed != null and s.stashed == j:
		_broken.append("%s: the job set aside is built too" % after)


## Steps until `done` holds (true) or `most` steps pass (false).
func _steps_until(done: Callable, most: int, spent := ONE_STEP) -> bool:
	for i in most:
		if done.call():
			return true
		_step(spent)
	return done.call()


func _all_built() -> bool:
	for key in made:
		if not streamer.chunk_nodes.has(key) or streamer.bare.has(key):
			return false
	return streamer.job == null and streamer.dirty_chunks.is_empty() and streamer.stashed == null


## Optimization row 25 (WORLD-7B): a chunk beyond PLANTS_MARGIN chunks of the screen shows its
## ground and its plants wait (parked, not pending); once the screen comes near they are built.
func _test_plants_parked() -> void:
	var s = streamer
	for key in made:
		s.unload_chunk(key)
	# Seen from 4 chunks west of `home`: the column west of it is within the margin (3 chunks
	# off), `home` and the column east of it are not.
	var size := WorldData.CHUNK * WorldData.CELL
	var from := (Vector2(home + Vector2i(-4, 0)) + Vector2(0.5, 0.5)) * size
	s.set_focus(Vector3(from.x, 20.0, from.y))
	var near: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for key in made:
		(near if key.x < home.x else far).append(key)
	var settled := func() -> bool:
		for key in made:
			if not s.chunk_nodes.has(key):
				return false
		for key in far:
			if not s.parked.has(key):
				return false
		return s.job == null and near.all(func(k: Vector2i) -> bool: return not s.bare.has(k))
	_check(_steps_until(settled, CHUNK_STEPS * 12),
		"far from the screen a chunk shows its ground and its plants wait (parked %s, bare %s)" % [s.parked.keys(), s.bare.keys()])
	_check(far.all(func(k: Vector2i) -> bool: return s.bare.has(k) and s.plants_wait.has(k) and not s.pending_chunks.has(k)),
		"a parked chunk is bare and not pending")
	# All near chunks are built before play on a PC, 3 × 3 of them made here: nobody sees the plants that wait.
	var side: int = 2 * ChunkStreamer.NEAR_CHUNKS + 1
	_check(s.near_left() == side * side - made.size(), "and play does not wait for its plants (%d of %d near chunks left, %d stand)" % [
		s.near_left(), side * side, made.size()])
	s.set_focus(Vector3.INF)
	_check(_steps_until(_all_built, CHUNK_STEPS * 12) and s.parked.is_empty(),
		"the screen near again, the parked chunks get their plants (parked %s)" % [s.parked.keys()])


## What a light with a real shadow may light or cast from is told with the box it draws in (ChunkStreamer.standing_in), and a
## part built anew tells of itself (part_fitted): the lights' layers go by both (ReachLayers).
func _test_parts_told() -> void:
	var s = streamer
	var size := WorldData.CHUNK * WorldData.CELL
	var from := Vector2(home) * size
	var inside := Vector2(0.1, 0.1)
	var told: Array = s.standing_in(from + inside, from + Vector2(size, size) - inside)
	var parts: Array = s.chunk_nodes[home]
	var boxes := {}
	for one: Array in told:
		boxes[one[0]] = one[1]
	_check(boxes.get(parts[0]) == parts[0].get_aabb() and boxes[parts[0]].size.x > 0.0, "a chunk's ground is told, with its box: %s" % [boxes.get(parts[0])])
	_check(told.all(func(one: Array) -> bool: return one[0].layers & PixelView.REACHABLE != 0) and not boxes.has(parts[1]),
		"not its water, nor what casts from the sun alone")
	var wide: Array = s.standing_in(from - inside, from + inside).map(func(one: Array) -> Node: return one[0])
	_check([Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)].all(func(d: Vector2i) -> bool:
		return wide.has(s.chunk_nodes[home + d][0])) and not wide.has(s.chunk_nodes[home + Vector2i(1, 0)][0]),
		"of every chunk the rectangle touches, and of no other")
	var fitted := {}
	var note := func(n: GeometryInstance3D, box: AABB) -> void: fitted[n] = box
	s.part_fitted.connect(note)
	s.on_cell_changed(Vector3i(home.x * WorldData.CHUNK + 8, game.player.at_level, home.y * WorldData.CHUNK + 8))
	_check(_steps_until(func() -> bool: return _all_built() and not fitted.is_empty(), CHUNK_STEPS * 4, 0)
		and fitted.get(parts[0]) == parts[0].get_aabb() and not fitted.has(s.chunk_nodes[home + Vector2i(1, 0)][0]),
		"a chunk built again after an edit tells of its ground, the chunk beside does not")
	s.part_fitted.disconnect(note)


## A phone builds a reach of PHONE_REACH (the benchmark's «as before» the zone) and before play
## only the chunks on its screen (WORLD-7A, WORLD-9A).
func _test_phone() -> void:
	var s = streamer
	var near := func() -> int:
		var n := 0
		for dz in range(-ChunkStreamer.NEAR_CHUNKS, ChunkStreamer.NEAR_CHUNKS + 1):
			for dx in range(-ChunkStreamer.NEAR_CHUNKS, ChunkStreamer.NEAR_CHUNKS + 1):
				if s._is_near(home + Vector2i(dx, dz), home):
					n += 1
		return n
	var side: int = 2 * ChunkStreamer.NEAR_CHUNKS + 1
	_check(s.reach() == ChunkStreamer.LOAD_RANGE and near.call() == side * side, "a PC builds the zone, and all near chunks before play")
	s.phone = true
	var phone_reach: int = s.reach()
	var phone_near: int = near.call()
	s.as_before = true
	var before_reach: int = s.reach()
	s.as_before = false
	s.phone = false
	_check(phone_reach == ChunkStreamer.PHONE_REACH and before_reach == ChunkStreamer.LOAD_RANGE,
		"a phone builds a reach of %d, as before %d (%d, %d)" % [ChunkStreamer.PHONE_REACH, ChunkStreamer.LOAD_RANGE, phone_reach, before_reach])
	# The stand-in's screen is 6 units square: with SEEN_MARGIN the 3 × 3 round the player.
	_check(phone_near == 9, "before play a phone builds only the chunks on its screen (%d)" % phone_near)


## A phone held the other way (or its view turned) while its world loads: play waits for the chunks on the screen as it
## is then, no matter what it showed as the loading began or as each chunk was built (a count of those never ended).
func _test_phone_turned() -> void:
	var s = ChunkStreamer.new(game)
	s.threads = false
	s.phone = true
	s.load_steps = true
	game.ready_to_play = false
	# Two units west of the chunk's middle: the wide screen reaches the chunks east of it, the narrow one does not.
	game.player.position.x -= 2.0
	s.prepare(gen)
	var wide: Vector2 = game.view.image_size
	var build := func(left: int) -> int:
		for i in CHUNK_STEPS * 12:
			if s.near_left() <= left:
				break
			s.run_jobs(ONE_STEP)
		return s.near_left()
	var some: int = build.call(5)
	game.view.image_size = Vector2(0.1, 1.0)
	var shown := made.filter(func(k: Vector2i) -> bool: return s._is_near(k, home))
	var none: int = build.call(0)
	_check(s.near_total == 9 and some == 5 and shown.size() == 6 and none == 0 and shown.all(_stands.bind(s)),
		"a phone turned while its world loads waits for the %d chunks it shows now (%d of %d were left, %d are)" % [
			shown.size(), some, s.near_total, none])
	game.view.image_size = wide
	var more: int = s.near_left()
	none = build.call(0)
	_check(more > 0 and none == 0 and made.all(_stands.bind(s)), "and turned back for the rest (%d, %d left)" % [more, none])
	game.player.position.x += 2.0
	game.ready_to_play = true
	gen.made.disconnect(s._on_generated)
	for key: Vector2i in s.chunk_nodes.keys():
		s.unload_chunk(key)


## Behind the loading screen of a browser the session makes what the chunks play starts with need and nothing else, the
## nearest first, and building gets more of a frame; where threads help both go as before.
func _test_loading() -> void:
	var s = ChunkStreamer.new(game)
	s.threads = false
	s.phone = true
	s.load_steps = true
	game.ready_to_play = false
	s.prepare(gen)
	var threads: bool = gen.threads
	gen.threads = false
	var corner := home + Vector2i(1, 1)
	for key in made:
		gen.stages[key] = WorldGen.SHAPED if key != home and key != corner else WorldGen.TERRAIN
	_check(s.wanted() == [home, corner] and s.near_first, "the near chunks not made yet, the nearest first: %s" % [s.wanted()])
	_check(is_equal_approx(s.near_progress(), 1.0 - (9.0 + 4.0) / 36.0), "the strip counts their stages and their meshes: %.3f" % s.near_progress())
	gen.threads = true
	_check(s.wanted().is_empty() and not s.near_first, "a worker thread makes the terrain by its own rings")
	gen.threads = false
	for key in made:
		gen.stages[key] = WorldGen.SHAPED
	_check(s.wanted().is_empty() and s.near_first and is_equal_approx(s.near_progress(), 0.75), "all made, and still nothing else till they are built")
	# A chunk of the save comes back SHAPED at once, with nothing round it yet: what it stands among is made too.
	var beyond := corner + Vector2i(1, 1)
	var had: Variant = gen.stages.get(beyond)
	gen.stages.erase(beyond)
	_check(s.wanted() == [corner] and gen.needed(corner) == [beyond, WorldGen.TERRAIN], "a chunk of the save waits for its neighbours, and they are asked for: %s" % [s.wanted()])
	if had != null:
		gen.stages[beyond] = had
	for i in CHUNK_STEPS * 12:
		if s.near_left() == 0:
			break
		s.run_jobs(ONE_STEP)
	s.wanted()
	_check(not s.near_first and is_equal_approx(s.near_progress(), 1.0), "built: the session goes on by rings")
	gen.threads = threads
	var times := [1000, 10000, 100000, 400000, 5000000].map(s._load_time)
	_check(times == [s.LOAD_BUDGET_US, 40000, s.LOAD_LONG_US, 400000, s.LOAD_MAX_US], "four times the rest of the frame, never too long: %s" % [times])
	s.unseen = true
	_check(s._load_time(1000) == s.UNSEEN_BUDGET_US, "more in a frame nobody sees")
	s.unseen = false
	s.threads = true
	times = [1000, 40000, 5000000].map(s._load_time)
	_check(times == [s.LOAD_BUDGET_US, 40000, s.LOAD_MAX_US], "beside worker threads as long as the rest of the frame: %s" % [times])
	game.ready_to_play = true
	gen.made.disconnect(s._on_generated)
	for key: Vector2i in s.chunk_nodes.keys():
		s.unload_chunk(key)


## Where one thread both makes the world and builds it (the browser), what the player's way brings onto the screen first
## comes first: how soon a chunk is due there, the order of them, and what the session makes at what budget.
func _test_due() -> void:
	var s = ChunkStreamer.new(game)
	s.threads = false
	s.phone = true
	s.prepare(gen)
	var threads: bool = gen.threads
	var stages: Dictionary = gen.stages.duplicate()
	gen.threads = false
	var both := Vector2i(s.EDIT_BUDGET_US, s.stream_budget())
	_check(s.gen_budgets() == both, "a client over a socket asks for no chunks: those that came are restored at the budgets as they are")
	s.hold = true
	_check(s.gen_budgets().x < 0, "the world held for the benchmark: not a step of making")
	s.hold = false
	# A phone held upright, 10 world units across and 18 along, the player in the middle of `home` on its way north.
	var image: Vector2 = game.view.image_size
	var size: float = game.view.camera.size
	game.view.image_size = Vector2(10, 18)
	game.view.camera.size = 18.0
	s.way = Vector2(0, -1)
	s.lead = Vector2(0, -6)
	var after := func(d: Vector2i) -> float: return s._seen_after(home + d, s._at(), s.way, s._screen_half())
	var ways := [Vector2i(0, 0), Vector2i(1, -2), Vector2i(-1, -3), Vector2i(0, -4), Vector2i(2, -1), Vector2i(0, 3)].map(after)
	_check(ways == [0.0, 0.0, 7.0, 15.0, INF, INF], "how far the player is from having a chunk on the screen: %s" % [ways])
	var here := home + Vector2i(0, -2)
	var next := home + Vector2i(0, -3)
	var aside := home + Vector2i(2, 0)
	_check([here, next, aside].map(s._due) == [s.SOON, s.BY_THE_WAY, s.ASIDE], "due soon, by the way, never")
	var known: Dictionary = s._scores_by(s._score_context())
	var order := [Vector2i(2, 0), Vector2i(0, 3), Vector2i(0, -4), Vector2i(1, -3), Vector2i(0, -3), Vector2i(0, 0)]
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return s._score_of(home + a, known) < s._score_of(home + b, known))
	_check(order == [Vector2i(0, 0), Vector2i(0, -3), Vector2i(1, -3), Vector2i(0, -4), Vector2i(0, 3), Vector2i(2, 0)],
		"the screen, then what the way brings there, the sooner the earlier, the player's row before those beside it, then the rest: %s" % [order])
	# The player `by` units farther on its way, 7 from having `next` on the screen, which has `beside` there all the time.
	var beside := home + Vector2i(1, 0)
	var sooner := func(by: float) -> bool:
		game.player.position.z -= by
		var ctx: Array = s._score_context()
		game.player.position.z += by
		return s._build_score(next, ctx) < s._build_score(beside, ctx)
	_check([2.0, 3.5].map(sooner) == [false, true],
		"where not all can be built in time the land ahead of the player comes before the screen's sides, AHEAD_OF_SIDES before it is seen")
	# What the session is asked for with the chunks `unmade` not shaped yet, of those that wait `pending`.
	var ask := func(pending: Array[Vector2i], unmade: Array) -> Array:
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				gen.stages[home + Vector2i(dx, dz)] = WorldGen.SHAPED
		for key: Vector2i in unmade:
			gen.stages[key] = WorldGen.PLANTED
		s.pending_chunks.assign(pending)
		return s.wanted()
	var ahead := Vector2i(s.stream_budget(), s.stream_budget())
	var few := Vector2i(s.ASIDE_BUDGET_US, s.ASIDE_BUDGET_US)
	_check(ask.call([aside, next, here] as Array[Vector2i], [aside, here]) == [here, aside] and s.gen_budgets() == both,
		"what the screen waits for is made at the near budget")
	_check(ask.call([aside, next, here] as Array[Vector2i], [aside, next]) == [next, aside] and s.gen_budgets() == Vector2i.ZERO,
		"a step a frame while a chunk made already waits for the screen")
	_check(ask.call([aside, next] as Array[Vector2i], [aside, next]) == [next, aside] and s.gen_budgets() == ahead,
		"what the way brings later at the far budget")
	_check(ask.call([aside, next] as Array[Vector2i], [aside]) == [aside] and s.gen_budgets() == few,
		"the land aside comes before the meshes nobody waits for yet, a little a frame of a walk")
	s.lead = Vector2.ZERO
	_check(s.gen_budgets() == ahead, "and at the far budget once the player stands")
	s.lead = Vector2(0, -6)
	_check(ask.call([aside, next, here] as Array[Vector2i], []).is_empty() and s.made_first and s.gen_budgets() == Vector2i.ZERO,
		"with all made the building has the frame")
	# A chunk begun, which the screen does not wait for yet.
	s.has_target = true
	s.target = next
	_check(ask.call([aside, here] as Array[Vector2i], [aside, here]) == [here, aside] and s.gen_budgets() == Vector2i.ZERO,
		"a chunk begun is built to the end before the one the screen waits for behind it is made")
	_check(ask.call([aside] as Array[Vector2i], [aside]) == [aside] and s.gen_budgets() == few, "and waits for the land aside as one not begun")
	s.has_target = false
	s.target = Vector2i.ZERO
	# The screen has a hole.
	s.lagging = true
	var most := Vector2i(s.lag_budget(), s.stream_budget())
	_check(ask.call([aside, here] as Array[Vector2i], [aside, here]) == [here, aside] and s.gen_budgets() == most,
		"a hole on the screen: its land is made with the whole of the larger budget")
	s.plants_wait[here] = null
	_check(ask.call([here, beside] as Array[Vector2i], [beside]) == [beside] and s.gen_budgets() == most, "and before the plants of what is shown")
	s.lagging = false
	_check(ask.call([here, beside] as Array[Vector2i], [beside]) == [beside] and s.gen_budgets() == Vector2i.ZERO, "which come in their turn without one")
	s.plants_wait.clear()
	ask.call([here] as Array[Vector2i], [])
	gen.stages[here + Vector2i(1, 0)] = WorldGen.TERRAIN
	_check(s.wanted() == [here] and s.gen_budgets() == both, "a chunk made whose neighbour was forgotten since is asked for again")
	var due: int = s._due_waiting()
	s._first_frame = -2
	_check(due == s.SOON and s._due_waiting() == due, "the first of those that wait is due soon, found anew where wanted() was not asked")
	gen.threads = true
	ask.call([aside, next] as Array[Vector2i], [aside])
	_check(s.gen_budgets() == both, "a worker thread makes the terrain: the budgets as they are")
	gen.threads = threads
	gen.stages = stages
	game.view.image_size = image
	game.view.camera.size = size
	gen.made.disconnect(s._on_generated)


## A chunk begun goes on at the budget of how soon it is due: little a frame while the way leaves it aside, the near one
## once the way turns to it, or once another due soon waits behind it.
func _test_due_job() -> void:
	var s = ChunkStreamer.new(game)
	s.threads = false
	s.prepare(gen)
	var image: Vector2 = game.view.image_size
	var size: float = game.view.camera.size
	game.view.image_size = Vector2(0.2, 1.0)
	game.view.camera.size = 1.0
	# Two units west of the middle of `home`: the chunk east of it is past the screen's margin.
	game.player.position.x -= 2.0
	var east := home + Vector2i(1, 0)
	s._list_pending()
	s.pending_chunks.assign([east])
	s._track_motion()
	var go := func(way: Vector2) -> int:
		s.way = way if way != Vector2.ZERO else s.way
		s.lead = way * 6.0
		s.run_jobs(ONE_STEP)
		return s.job_budget
	_check(go.call(Vector2(0, -1)) == s.ASIDE_BUDGET_US and s.job != null and s.job.key == east and s.job.far, "aside of a walk, little a frame")
	_check(go.call(Vector2.ZERO) == s.stream_budget() and s.job.far, "the player stands: the far budget")
	_check(go.call(Vector2(1, 0)) == s.EDIT_BUDGET_US and not s.job.far, "the way turned to it: the near budget")
	_check(go.call(Vector2(0, -1)) == s.ASIDE_BUDGET_US and s.job.far, "and away from it again")
	s.pending_chunks.append(home)
	_check(go.call(Vector2(0, -1)) == s.EDIT_BUDGET_US, "another that the screen waits for is behind it: done with sooner")
	s.threads = true
	s.pending_chunks.erase(home)
	_check(s._far_budget(s.ASIDE) == s.stream_budget(), "worker threads build aside of the frame: no less for it")
	s.threads = false
	for i in CHUNK_STEPS * 2:
		if s.job == null:
			break
		s.run_jobs(ONE_STEP)
	_check(_stands(east, s), "and it is built whole")
	game.player.position.x += 2.0
	game.view.image_size = image
	game.view.camera.size = size
	gen.made.disconnect(s._on_generated)
	for key: Vector2i in s.chunk_nodes.keys():
		s.unload_chunk(key)


## One thread makes the chunks and builds them, one at a time (_one_by_one): while the first is not made the frame is left
## to the making, no lesser one is begun, and one begun is done with at the larger budget once the screen has a hole. A
## client over a socket, which asks its session for no chunks, builds what came meanwhile.
func _test_one_by_one() -> void:
	var s = ChunkStreamer.new(game)
	s.threads = false
	s.prepare(gen)
	var threads: bool = gen.threads
	gen.threads = false
	var image: Vector2 = game.view.image_size
	var size: float = game.view.camera.size
	game.view.image_size = Vector2(0.2, 1.0)
	game.view.camera.size = 1.0
	# On its way east from the north-west of `home`: the chunk east of it is due soon, the one south of it never.
	var from: Vector3 = game.player.position
	game.player.position = from + Vector3(-2, 0, -2)
	s.way = Vector2(1, 0)
	s.lead = Vector2(6, 0)
	var east := home + Vector2i(1, 0)
	var south := home + Vector2i(0, 1)
	gen.stages[east] = WorldGen.PLANTED
	s._list_pending()
	s._track_motion()
	s.pending_chunks.assign([south, east])
	# A frame of the building (its way kept as it is), `asked` with the session asked for chunks before it.
	var frame := func(asked: bool) -> bool:
		s.waiting.clear()
		s._first_frame = -2
		if asked:
			s.wanted()
		s.lead = Vector2(6, 0)
		s.run_jobs(ONE_STEP)
		return s.job != null
	_check(not frame.call(true) and s.pending_chunks == [south, east] and s.wanted() == [east] and not s.made_first,
		"the first is not made: nothing lesser is begun, the session has the frame")
	_check(frame.call(false) and s.job.key == south, "a client over a socket builds what came meanwhile")
	s.pending_chunks.append(home)
	_check(frame.call(false) and s.lagging and s.job.key == south and s.job_budget == s.EDIT_BUDGET_US, "and its hole waits behind that at the near budget")
	_check(frame.call(true) and s.lagging and s.job.key == south and s.job_budget == s.lag_budget(), "one at a time: the chunk begun is done with at the larger budget")
	gen.stages[east] = WorldGen.SHAPED
	for i in CHUNK_STEPS * 4:
		if s.job == null and s.pending_chunks.is_empty():
			break
		frame.call(true)
	_check([south, home, east].all(_stands.bind(s)), "and all are built whole")
	gen.threads = threads
	game.player.position = from
	game.view.image_size = image
	game.view.camera.size = size
	gen.made.disconnect(s._on_generated)
	for key: Vector2i in s.chunk_nodes.keys():
		s.unload_chunk(key)


## Whether `s` built chunk `key` whole, its plants with it.
func _stands(key: Vector2i, s) -> bool:
	return s.chunk_nodes.has(key) and not s.bare.has(key)


## The chunk on the screen comes first, its ground shown before its plants are built;
## while the screen has a hole (lagging) its plants wait (plants_wait) and are built once
## it has its ground, the job then building the plants only (ChunkJob.PLANTS_ONLY).
func _test_ground_first() -> void:
	var plants_waited := false
	var plants_only := false
	var first_shown := Vector2i(1 << 20, 0)
	for i in CHUNK_STEPS * 2:
		_step()
		if streamer.plants_wait.has(home):
			plants_waited = true
		var j: ChunkJob = streamer.job
		if j != null and j.key == home and j.part == ChunkJob.PLANTS_ONLY:
			plants_only = true
		if first_shown.x == 1 << 20 and not streamer.chunk_nodes.is_empty():
			first_shown = streamer.chunk_nodes.keys()[0]
		if streamer.chunk_nodes.has(home) and not streamer.bare.has(home):
			break
	_check(first_shown == home, "the chunk on the screen is shown first: %s, home %s" % [first_shown, home])
	_check(plants_waited, "its plants wait while the screen has no ground (plants_wait)")
	_check(plants_only, "they are built by a job of the plants only (ChunkJob.PLANTS_ONLY)")
	_check(streamer.chunk_nodes.has(home) and not streamer.bare.has(home) and not streamer.plants_wait.has(home),
		"the chunk on the screen gets its plants")
	_check(_steps_until(_all_built, CHUNK_STEPS * made.size() * 2, 0), "every chunk made is built")
	_check(streamer.kept.has(home) and streamer.kept.has(made[0]), "the chunks near the player keep their jobs (kept)")


## Lists `key` again for streaming after the server forgot it (as a long walk does).
func _restream(key: Vector2i) -> void:
	streamer.unload_chunk(key)
	_agree("unload_chunk")
	streamer.load_home = Vector2i(-1000000, 0)


## Steps until chunk `key` is being streamed and has built `columns` columns.
func _stream_into(key: Vector2i, columns: int) -> bool:
	var started := _steps_until(func() -> bool:
		return streamer.job != null and not streamer.job.edit and streamer.job.key == key, CHUNK_STEPS)
	for i in columns:
		_step()
	return started and streamer.job != null and streamer.job.key == key and streamer.job.part == ChunkJob.BUILD


## An edit while a far chunk is streamed: the far chunk is set aside (stashed), the edit is
## built at once by patching the kept jobs, and the far chunk goes on where it stopped.
func _test_edit_while_streaming() -> void:
	var far := made[0]
	_restream(far)
	_check(_stream_into(far, 20), "a far chunk is streamed again")
	var streamed: ChunkJob = streamer.job
	var mesh_job: ChunkMesher.Job = streamed.mesh
	var patches: int = streamer.patches
	var cell := Vector3i(home.x * WorldData.CHUNK + 8, game.player.at_level, home.y * WorldData.CHUNK + 8)
	streamer.on_cell_changed(cell)
	_agree("on_cell_changed")
	_check(streamer.dirty_chunks.has(home) and not streamer.dirty_chunks.has(far), "the edit marks the player's chunk only")
	_step()
	_check(streamer.stashed == streamed and streamer.last_stashed == far, "the far chunk is set aside for the edit")
	_check(streamer.job != null and streamer.job.edit and streamer.job.key == home and streamer.job.patching(),
		"the edit is built at once, patching the kept jobs")
	_check(_steps_until(func() -> bool: return streamer.job == streamed, CHUNK_STEPS), "the far chunk is taken up again")
	_check(streamed.mesh == mesh_job and streamed.part == ChunkJob.BUILD and not streamed.edit,
		"where it stopped (the same mesh job), still a stream")
	_check(streamer.patches == patches + 1 and not streamer.edited.has(home), "the edit is built by patching")
	_check(_steps_until(_all_built, CHUNK_STEPS * 2, 0), "the far chunk is built after it")


## An edit of the chunk being streamed while its ground is shown and its plants are built:
## its job is dropped and the chunk is built whole as an edit.
func _test_edit_of_streamed() -> void:
	var far := made[2]
	_restream(far)
	var ground := _steps_until(func() -> bool:
		var j: ChunkJob = streamer.job
		return j != null and j.key == far and j.part == ChunkJob.PLANTS_ONLY, CHUNK_STEPS * 2)
	_check(ground and streamer.bare.has(far) and streamer.chunk_nodes.has(far),
		"a chunk new on screen shows its ground first, then builds its plants")
	streamer.on_cell_changed(Vector3i(far.x * WorldData.CHUNK + 8, 10, far.y * WorldData.CHUNK + 8))
	_agree("on_cell_changed")
	_check(streamer.job == null and streamer.has_target and streamer.target == far, "its job is dropped, it stays the target")
	_step()
	_check(streamer.job != null and streamer.job.edit and streamer.job.key == far and not streamer.has_target,
		"it is built again as an edit")
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0), "and shown whole with its plants")
	_check(streamer.pending_chunks.count(far) == 0, "and not listed to stream again")


## An edit beside a chunk being streamed, not on screen yet: its job is dropped (the edit
## reaches its columns) and it goes back into the queue, or it would never be built (the
## bug client-world-2 of an earlier audit).
func _test_edit_beside_streamed() -> void:
	var far := made[8]
	_restream(far)
	_check(_stream_into(far, 10) and not streamer.chunk_nodes.has(far), "a chunk is streamed, not shown yet")
	var corner := Vector3i(far.x * WorldData.CHUNK - 1, game.player.at_level, far.y * WorldData.CHUNK - 1)
	streamer.on_cell_changed(corner)
	_agree("on_cell_changed")
	_check(streamer.job == null and streamer.has_target and streamer.target == far
		and not streamer.dirty_chunks.has(far), "an edit at its corner drops its job")
	_step()
	_check(streamer.job != null and streamer.job.edit and streamer.pending_chunks.has(far),
		"the edit is built, the chunk is back in the queue")
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0), "and it is built after")


## A fallen trunk whose shadow lies over the border of its chunk (WoodShade): the ground beside is built again with it once
## it is laid there, once it comes with its chunk sent again (a storm's, over a socket), and once it is chopped up.
func _test_trunk_beside() -> void:
	var w: WorldData = gen.world
	# What is chopped up here leaves nothing on the ground for the tests after.
	var drops: Dictionary = w.drops.duplicate(true)
	var beside := home + Vector2i(1, 0)
	var kind := Trees.index("plants:oak")
	var bare := _mesh_hash(_whole(beside))
	var cell := Vector3i.ZERO
	for i in 64:
		var at := (home + Vector2i(1, 0)) * WorldData.CHUNK + Vector2i(-1 - i % 4, i / 4)
		if w.trees.has(at) or Growth.piece_dir(at).x < 0.8:
			continue
		cell = Vector3i(at.x, w.surface_y(at.x, at.y), at.y)
		Growth.place_piece(w, cell.x, cell.y, cell.z, kind, Growth.PIECE_FALLEN)
		if _mesh_hash(_whole(beside)) != bare:
			break
		Felling.fell(w, cell, Vector2(1, 0))
		cell = Vector3i.ZERO
	_check(cell != Vector3i.ZERO, "a trunk by the border shades the ground of the chunk beside")
	if cell == Vector3i.ZERO:
		return
	streamer.on_cell_changed(cell)
	_check(streamer.dirty_chunks.has(beside) and _steps_until(_all_built, CHUNK_STEPS * 4, 0) and _as_whole(),
		"laid there, both chunks are built again with its shadow")
	Felling.fell(w, cell, Vector2(1, 0))
	streamer.on_cell_changed(cell)
	_check(streamer.dirty_chunks.has(beside) and _steps_until(_all_built, CHUNK_STEPS * 4, 0) and _as_whole(),
		"chopped up, its shadow goes from both")
	_check(_mesh_hash(streamer.kept[beside][0]) == bare, "the ground beside is as before it")
	# Over a socket the cell comes first, the record of what lies there with the chunk.
	w.set_cell(cell.x, cell.y, cell.z, Mat.LOG)
	streamer.on_cell_changed(cell)
	_steps_until(_all_built, CHUNK_STEPS * 4, 0)
	Growth.place_piece(w, cell.x, cell.y, cell.z, kind, Growth.PIECE_FALLEN)
	streamer.remesh_chunk(home)
	_check(streamer.dirty_chunks.has(beside) and _steps_until(_all_built, CHUNK_STEPS * 4, 0) and _as_whole(),
		"come with its chunk sent again, it shades the chunk beside")
	streamer.remesh_chunk(home)
	_check(not streamer.dirty_chunks.has(beside), "known already, it does not have it built again")
	Felling.fell(w, cell, Vector2(1, 0))
	streamer.on_cell_changed(cell)
	_steps_until(_all_built, CHUNK_STEPS * 4, 0)
	w.drops = drops


## The mesh job of chunk `key` built whole now.
func _whole(key: Vector2i) -> ChunkMesher.Job:
	var job := ChunkMesher.start(gen.world, key.x * WorldData.CHUNK, key.y * WorldData.CHUNK, WorldData.CHUNK)
	while not ChunkMesher.step(job, 1 << 30):
		pass
	return job


## Whether the kept meshes of the player's chunk and the one east of it are what building them whole now makes.
func _as_whole() -> bool:
	for key: Vector2i in [home, home + Vector2i(1, 0)]:
		if _mesh_hash(streamer.kept[key][0]) != _mesh_hash(_whole(key)):
			return false
	return true


## A chunk near the player shown without its jobs kept is built again in idle frames to
## keep them (ChunkJob.keep, no target); an edit sets it aside like a streamed one, and it
## is taken up again still to keep, not to stream.
func _test_keep_job() -> void:
	var near := made[1]
	# Idle frames: nothing is left to stream (here the ring round the chunks made never
	# comes, so it is let go of; listing the chunks again brings it back).
	streamer.pending_chunks.clear()
	streamer.kept.erase(near)
	streamer.kept_home = Vector2i(-1000000, 0)
	var keeping := _steps_until(func() -> bool:
		return streamer.job != null and streamer.job.keep and streamer.job.key == near, CHUNK_STEPS)
	_check(keeping and not streamer.has_target, "a chunk near the player is built again to keep its jobs")
	for i in 10:
		_step()
	streamer.on_cell_changed(Vector3i(home.x * WorldData.CHUNK + 8, game.player.at_level, home.y * WorldData.CHUNK + 8))
	_step()
	_check(streamer.stashed != null and streamer.stashed.keep and streamer.stashed.key == near,
		"an edit sets it aside")
	_check(_steps_until(func() -> bool: return streamer.job != null and streamer.job.key == near, CHUNK_STEPS),
		"it is taken up again after the edit")
	_check(streamer.job != null and streamer.job.keep and not streamer.has_target, "still to keep its jobs")
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0) and streamer.kept.has(near), "and its jobs are kept")


## A rare phenomenon began (the steppe in bloom): the chunks with its biome get their plants built again, their ground
## left as it is, a chunk at a time after everything else to build; an edit meanwhile goes first; when it ends the
## plants are as they were.
func _test_grow_again() -> void:
	var s = streamer
	var key := made[4]
	var other := made[0]
	var steppe := Biomes.index("biomes:steppe")
	var c: WorldData.Chunk = gen.world.chunks[key]
	var was := c.biome.duplicate()
	c.biome.fill(steppe)
	_check(_steps_until(func() -> bool: return _all_built() and s.pending_chunks.is_empty(), CHUNK_STEPS * 4, 0), "all is built before")
	s.regrow[key] = true
	_check(_steps_until(func() -> bool: return s.regrow.is_empty() and s.job == null, CHUNK_STEPS * 2, 0), "a chunk's plants are built again")
	var grass: int = s.PARTS.find("grass")
	var plain: int = s.chunk_nodes[key][grass].multimesh.instance_count
	var ground: Mesh = s.chunk_nodes[key][0].mesh
	var beside: MultiMesh = s.chunk_nodes[other][grass].multimesh
	gen.world.phenomena = PackedInt32Array([0])
	s.grow_again({steppe: true})
	_check(s.regrow.keys() == [key] and s.left_to_build() >= 1, "only the chunk with the steppe is to grow again: %s" % [s.regrow.keys()])
	_check(_steps_until(func() -> bool: return s.job != null and s.job.again, 50) and s.job.key == key and not s.has_target,
		"its plants are built with nothing else to do")
	_step()
	s.on_cell_changed(Vector3i(other.x * WorldData.CHUNK + 8, game.player.at_level, other.y * WorldData.CHUNK + 8))
	_step()
	_check(s.stashed != null and s.stashed.again and s.job != null and s.job.edit, "an edit sets it aside")
	_check(_steps_until(func() -> bool: return s.regrow.is_empty() and s.job == null and s.stashed == null, CHUNK_STEPS * 4, 0), "and it is built after")
	var bloom: int = s.chunk_nodes[key][grass].multimesh.instance_count
	_check(bloom > plain and s.chunk_nodes[key][0].mesh == ground, "the steppe is thick with flowers on the same ground: %d cards, %d before" % [bloom, plain])
	_check(s.chunk_nodes[other][grass].multimesh != null and beside != null, "the chunk beside keeps its plants")
	gen.world.phenomena = PackedInt32Array()
	s.grow_again({steppe: true})
	_check(_steps_until(func() -> bool: return s.regrow.is_empty() and s.job == null, CHUNK_STEPS * 2, 0)
		and s.chunk_nodes[key][grass].multimesh.instance_count == plain, "after it the plants are as they were")
	c.biome = was
	s.grow_again({was[0]: true})
	_check(_steps_until(func() -> bool: return s.regrow.is_empty() and s.job == null, CHUNK_STEPS * 20, 0), "and the land is itself again")


## A chunk the server forgets while it is built: its job goes, it is not built again
## until it is listed again; forgotten while its plants are built, its nodes go too.
func _test_unload_during_job() -> void:
	var far := made[6]
	_restream(far)
	_check(_stream_into(far, 10), "a chunk is streamed")
	streamer.unload_chunk(far)
	_agree("unload_chunk")
	_check(streamer.job == null and not streamer.has_target and not streamer.pending_chunks.has(far),
		"forgotten while it is built, its job and its place in the queue go")
	for i in CHUNK_STEPS:
		_step(0)
	_check(not streamer.chunk_nodes.has(far) and (streamer.job == null or streamer.job.key != far),
		"and it is not built again")
	streamer.load_home = Vector2i(-1000000, 0)
	var plants := _steps_until(func() -> bool:
		var j: ChunkJob = streamer.job
		return j != null and j.key == far and j.part == ChunkJob.PLANTS_ONLY, CHUNK_STEPS * 2)
	_check(plants and streamer.bare.has(far), "listed again, it is streamed and its ground shown")
	streamer.unload_chunk(far)
	_agree("unload_chunk")
	_check(streamer.job == null and not streamer.chunk_nodes.has(far) and not streamer.bare.has(far)
		and not streamer.plants_wait.has(far), "forgotten while its plants are built, its nodes go")
	streamer.load_home = Vector2i(-1000000, 0)
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0), "listed again, it is built whole")


## Without snow a chunk is built without its snowdrifts (REND-101): its finishing takes
## no drift parts and it waits in _no_drifts; when snow comes they are built a band a
## paint, the same drifts as built with the chunk.
func _test_drifts_later() -> void:
	var s = streamer
	var key := made[4]
	var slot: int = s.PARTS.find("drifts")
	var with := _mounds(s.chunk_nodes[key][slot])
	_check(with == Foliage.Drifts.build(gen.world, key.x * WorldData.CHUNK, key.y * WorldData.CHUNK)[0],
		"without a clock the drifts are built with the chunk (%d)" % with)
	game.clock = FakeClock.new()
	_step(0)
	_check(not s.drifts_on, "no snow lying or falling: drifts off")
	_restream(key)
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0), "the chunk is built again")
	_check(s._no_drifts.has(key) and s.chunk_nodes[key][slot].mesh == null,
		"built without its drifts")
	game.clock.snowing = 0.4
	var painted := _steps_until(func() -> bool: return not s._no_drifts.has(key), Foliage.Drifts.BANDS * 20, 0)
	_check(painted and _mounds(s.chunk_nodes[key][slot]) == with and with > 0,
		"when snow falls they are built a band a paint: %d of %d" % [_mounds(s.chunk_nodes[key][slot]), with])
	game.clock = null
	_step(0)


## How many mounds the drifts' node of a chunk draws.
func _mounds(node: MeshInstance3D) -> int:
	if node.mesh == null:
		return 0
	return node.mesh.surface_get_array_len(0) / Foliage.Drifts.mesh_of(1, PackedFloat32Array([
		1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0])).surface_get_array_len(0)


## The pending chunks picked one after another in a frame (the ones before not made yet,
## see waiting) come in the order of building (ChunkStreamer._build_score) as one pick each
## did; the waited-for ones are passed over, and a chunk no longer pending is not picked
## (next_chunk sorts the rest at the second pick of a frame, WA-034).
func _test_pick_order() -> void:
	var s = streamer
	var saved: Array[Vector2i] = s.pending_chunks.duplicate()
	var keys: Array[Vector2i] = []
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			keys.append(home + Vector2i(dx, dz))
	s.pending_chunks.assign(keys)
	# A new list, as _list_pending makes it.
	s._order_frame = -1
	s._picked_frame = -1
	s.waiting.clear()
	s.waiting[home + Vector2i(1, 0)] = true
	var ctx: Array = s._score_context()
	var want: Array[Vector2i] = []
	for k in keys:
		if not s.waiting.has(k):
			want.append(k)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return ChunkStreamer._build_score(a, ctx) < ChunkStreamer._build_score(b, ctx))
	# A chunk taken out of the queue meanwhile (made, or forgotten) is not picked.
	var gone: Vector2i = want[5]
	var got: Array[Vector2i] = []
	for i in 3:
		got.append(s.next_chunk())
	s.pending_chunks.erase(gone)
	want.erase(gone)
	while got.size() < want.size():
		got.append(s.next_chunk())
	var scores := func(list: Array[Vector2i]) -> Array:
		return list.map(func(k: Vector2i) -> float: return ChunkStreamer._build_score(k, ctx))
	_check(scores.call(got) == scores.call(want) and not got.has(gone) and not got.has(home + Vector2i(1, 0)),
		"the chunks picked in a frame come in the order of building, the waited-for and the gone passed over")
	_check(s.pending_chunks.size() == 1 and s.pending_chunks[0] == home + Vector2i(1, 0), "only the waited-for chunk is left")
	_check(s.next_chunk() == home + Vector2i(1, 0) and s.pending_chunks.is_empty(), "then it is picked, all being waited for")
	s.pending_chunks.assign(saved)
	s.waiting.clear()


## The far chunks' budget (StreamSlack): the phones' where it is off; on a frame that waits
## (25 ms, 8 of them busy) it grows while the building uses it all, up to MOST_US, not while it
## does not; it shrinks back when the room is gone, when the frame grew past the frame at the
## phones' budget, and by half on a freeze.
func _test_stream_slack() -> void:
	var s := StreamSlack.new()
	for i in 50:
		s.full = true
		s.note(25.0, 8.0)
	_check(s.budget_us == StreamSlack.BASE_US and not s.boosted(), "off (a phone), the far chunks keep the phones' budget")
	s.on = true
	for i in 10:
		s.full = false
		s.note(25.0, 8.0)
	_check(s.budget_us == StreamSlack.BASE_US, "a frame with room, but nothing far to build: the budget stays")
	var grew := 0
	for i in 200:
		s.full = true
		var before := s.budget_us
		s.note(25.0, 8.0 + s.budget_us / 1000.0)
		grew = maxi(grew, s.budget_us - before)
	_check(s.boosted() and s.budget_us <= StreamSlack.MOST_US and grew <= StreamSlack.GROW_MOST_US,
		"room in the frame and the building using it all: the budget grows, a little a frame, up to the most (%d us)" % s.budget_us)
	var high := s.budget_us
	_check(high > 2 * StreamSlack.BASE_US, "it grows into the room the frame waited for (%d us)" % high)
	for i in 60:
		s.full = true
		s.note(25.0, 24.0)
	_check(s.budget_us == StreamSlack.BASE_US, "no room left: back to the phones' budget (%d us)" % s.budget_us)
	var g := StreamSlack.new()
	g.on = true
	for i in 30:
		g.full = false
		g.note(16.7, 5.0)
	for i in 100:
		g.full = true
		g.note(16.7, 5.0)
	var up := g.budget_us
	for i in 30:
		g.full = true
		g.note(25.0, 5.0)
	_check(up > StreamSlack.BASE_US and g.grown() and g.budget_us < up, "the frame grew past the frame at the phones' budget: the budget shrinks (%d → %d us)" % [up, g.budget_us])
	var f := StreamSlack.new()
	f.on = true
	f.budget_us = StreamSlack.BASE_US + 4000
	f.note(StreamSlack.FREEZE_MS + 10.0, 5.0)
	_check(f.budget_us == StreamSlack.BASE_US + 2000, "a freeze halves what it grew by")


## What a kept mesh job and plant job hold, hashed.
func _kept_hash(key: Vector2i) -> int:
	var jp: Foliage.Job = streamer.kept[key][1]
	return hash([_mesh_hash(streamer.kept[key][0]), jp.grass, jp.clumps, jp.shadows, jp.ends])


func _mesh_hash(jm: ChunkMesher.Job) -> int:
	return hash([jm.solid.verts, jm.solid.normals, jm.solid.uvs, jm.solid.uv2s, jm.solid.colors, jm.solid.indices,
		jm.water.verts, jm.water.indices, jm.water.colors, jm.ends])


## Runs frames (run_jobs with nothing spent) until `done` holds or `ms` pass: a thread's work
## takes time, not steps.
func _frames_until(done: Callable, ms := 20000) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t0 < ms:
		_step(0)
		OS.delay_msec(1)
	return done.call()


## The columns built in worker threads (ChunkWorkers, optimization row 12a): the chunk gets
## the same buffers as built in steps and its kept jobs read the real world again; an edit
## in a chunk whose job a thread builds drops that job, and the edit is built in steps; a
## reload of the tables under a thread's job starts it anew.
func _test_threads() -> void:
	if not ChunkWorkers.available():
		return
	var far := made[0]
	var stepped := _kept_hash(far)
	streamer.threads = true
	var before: int = streamer.workers.started
	_restream(far)
	_check(_frames_until(_all_built), "a chunk is built in worker threads")
	_check(streamer.workers.started == before + 2, "its mesh and its plants each in a task (%d)" % (streamer.workers.started - before))
	_check(streamer.kept.has(far) and _kept_hash(far) == stepped, "the same buffers as built in steps")
	_check(streamer.kept[far][0].w == gen.world and streamer.kept[far][1].w == gen.world, "its kept jobs read the real world again")
	# The chunk goes while threads build it (the threads are kept waiting: TableLock.pause).
	var dropped: int = streamer.workers.dropped
	var both := func() -> bool:
		var j: ChunkJob = streamer.job
		return j != null and j.key == far and j.mesh_task != null and j.plants_task != null
	TableLock.pause()
	_restream(far)
	var away := _frames_until(both)
	_check(away, "threads build the chunk streamed again")
	streamer.unload_chunk(far)
	_agree("unload_chunk")
	TableLock.resume()
	_check(streamer.job == null and streamer.workers.dropped == dropped + 2, "the chunk gone, its job is dropped and its threads are told to stop")
	streamer.load_home = Vector2i(-1000000, 0)
	_check(_frames_until(_all_built) and _kept_hash(far) == stepped, "listed again, it is built whole, the same buffers")
	# A reload of the tables under the threads' jobs.
	before = streamer.workers.started
	TableLock.pause()
	_restream(far)
	away = _frames_until(both)
	TableLock.begin_change()
	TableLock.end_change()
	TableLock.resume()
	_check(away and _frames_until(_all_built), "after the tables changed under its threads the chunk is still built")
	_check(streamer.workers.started == before + 4, "its two tasks started anew (%d)" % (streamer.workers.started - before))
	_check(_kept_hash(far) == stepped, "the same buffers")
	streamer.workers.finish_all()
	_check(streamer.workers.has_room(), "no thread is left at work")
	streamer.threads = false


## All the land in reach built at once (build_around: a shot's) while an edit is under way: the edit's chunk, let go half
## built, is still to be built again (a tree a shot had cleared stood on in the picture).
func _test_build_around() -> void:
	var cell := Vector3i(home.x * WorldData.CHUNK + 8, 0, home.y * WorldData.CHUNK + 8)
	cell.y = gen.world.surface_y(cell.x, cell.z) - 1
	gen.world.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	streamer.on_cell_changed(cell)
	var under := func() -> bool: return streamer.job != null and streamer.job.edit and streamer.job.key == home
	_check(_steps_until(under, CHUNK_STEPS) and not streamer.dirty_chunks.has(home), "an edit is under way")
	streamer.build_around()
	_agree("build_around")
	_check(streamer.job == null and streamer.dirty_chunks.has(home), "with the land built at once its chunk still waits")
	_check(_steps_until(_all_built, CHUNK_STEPS * 4, 0) and _as_whole(), "and it is built as it is now")
