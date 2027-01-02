extends RefCounted
## The first part of the chunk streamer (chunk_streamer.gd is the last; callers load that one):
## the order the chunks are built in. Which chunks are wanted around the player (reach, the
## pending list), which come first (on the screen, along the player's way, see _build_score),
## and whether the player has outrun the building (_check_lag). Holds the streamer's
## constants and the state the later parts share.

const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const CrownRoom := preload("res://src/client/world/crown_room.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const SolidMap := preload("res://src/client/world/solid_map.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Session := preload("res://src/shared/game/session.gd")
const EdgeHaze := preload("res://src/client/world/edge_haze.gd")
const ChunkJob := preload("res://src/client/world/chunk_job.gd")

## What the streamer tells the modules round it (connected in Main._connect_chunks, REND-11):
## the chunks shown counted again (PerfPanel)...
signal counted(chunks: int)
## ...a chunk's map to paint (Minimap.paint_chunk), a changed cell to repaint (Minimap.touch)...
signal painted(w: WorldData, key: Vector2i, leaves_only: bool)
signal touched(w: WorldData, cell: Vector3i)
## ...the cells of a chunk glowing faintly (Effects' glows) and those that cast light (lit),
## empty when it goes...
signal glows_found(key: Vector2i, at: PackedVector3Array)
signal lights_found(key: Vector2i, at: PackedVector3Array, mats: PackedByteArray)
## ...a tree shown standing gone to a stump: it falls (TreeHits.fall)...
signal tree_felled(col: Vector2i, piece: int, foot: Vector3)
## ...the trees of a chunk drawn anew (Props.seat_hung: what hangs on their trunks)...
signal trees_drawn(key: Vector2i)
## ...a cell changed after the streamer queued its chunks (Props.on_cell_changed), a chunk's nodes made (FloorShade)
## or freed (Props.hide_drops), the boxes of what is shown to fit again (Props, PlanThings).
signal cell_changed(cell: Vector3i)
signal chunk_shown(key: Vector2i)
signal chunk_freed(key: Vector2i)
## ...the ground of a chunk near the player as built last, kept from now on (ground_of; GlowSkin).
signal ground_kept(key: Vector2i)
signal boxes_refit
## ...and a chunk's part that the fires light or cast from built anew, with the box of what it draws in the world
## (ReachLayers.fit_part).
signal part_fitted(n: GeometryInstance3D, box: AABB)


## Chunk size in cells.
const CHUNK := WorldData.CHUNK
const CELL := WorldData.CELL
## Play starts when the chunks within NEAR_CHUNKS of the spawn are built; on a phone only
## those of them on the screen (SEEN_MARGIN round it, see _is_near): a phone's browser stood
## 16 s at the loading screen for 49 chunks with their plants, where its screen shows ~15
## (WORLD-9A, optimization row 25). The rest come in the first seconds of play.
const NEAR_CHUNKS := 3
## Chunks within this many chunks of the player are built at least: the session's zone,
## which it makes; a larger screen builds farther (reach, Session.reach_for). Beyond
## UNLOAD_EXTRA more their meshes are freed.
const LOAD_RANGE := Session.ZONE
const UNLOAD_EXTRA := 3
## A phone builds the meshes of a reach of 4 round the player, not the session's zone of 5
## (which it still makes and plays): its screen held either way sees ~2 chunks round the
## player, and the 121 chunks of a zone of 5 cost a third more building than 81 after a
## stop or a jump (WORLD-7A, optimization row 25). The edge haze covers the farther land.
const PHONE_REACH := 4
## The plants (grass, young crowns, 3D trees) of a chunk are built only within this many
## chunks of the screen (seen from the player or where it is going, see _plants_near): the
## farther ones show their ground and wait (`parked`) until the screen comes near them,
## 40 % of a chunk's building saved where nobody looks (WORLD-7B, optimization row 25).
const PLANTS_MARGIN := 2
## While the game is paused (its menu open) the chunks are built this much farther, as
## the session makes them then, still within the unload range.
const PAUSE_EXTRA := Session.PAUSE_ZONE - Session.ZONE
const PAUSE_RANGE := LOAD_RANGE + PAUSE_EXTRA
## World units past the screen's edge the server counts as seen (Mirror.SEEN_MARGIN):
## the reach is worked out from the same screen the server is told.
const SEEN_MARGIN := 4.0
## How far (world units) the player, or where it is going, may move before the kept
## build scores are worked out anew (see _score_of): a chunk is 8 across.
const SCORE_DRIFT := 1.0
## And how far the camera may turn (the cosine, about 6°).
const SCORE_TURN := 0.995
## How soon a chunk is due on the screen (_due): the player's way never shows it, brings it there, has it there within
## LOOK_AHEAD seconds.
enum { ASIDE, BY_THE_WAY, SOON }
## What the order of building (see _build_score) counts a world unit of the way for, before it brings a chunk onto the
## screen; the chunks beside the player's row come as if AHEAD_OF_SIDES units later for each row, so where the building
## cannot keep up the hole is at the screen's side, not in front of the player.
const COMING_UNIT := 10.0
const AHEAD_OF_SIDES := 4.0
## What it adds to a chunk that is there later than in LOOK_AHEAD seconds, and to one the way never brings there.
const COMING := 50000.0
const OFF_SCREEN := 100000.0
## How many chunks the session is told to make first at most (see wanted).
const WANTED_MOST := 4
const COMPASS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

var game
var world: WorldData
var gen: WorldGen
var chunk_nodes := {}
## Chunks within reach still to build, and the chunk they were listed around
## (the player's, see focus).
var pending_chunks: Array[Vector2i] = []
var load_home := Vector2i(-1000000, 0)
## Pending chunks whose cells (or their neighbours') have not been made yet: next_chunk
## passes them over until the generator makes something (_on_generated). Over a socket
## the server sends only its zone, so a ring past it never comes: the best one
## on the screen, waited for, kept the near chunks at the sides from being built and the
## loading screen stood at half on a phone held upright (2026-11-10).
var waiting := {}
var unload_queue: Array[Vector2i] = []
## The game is paused: run_jobs builds within PAUSE_RANGE on PAUSE_BUDGET_US a frame.
var paused := false
## The menu over the paused game is in use or something moves in it (Calm): nothing is made or built in its frame.
var yields := false
## The benchmark runs (Benchmark): a pause builds within the reach of play, not farther,
## so the world it times stays the same from case to case, and paints the maps and the
## trees while the loading budget lasts, not one a frame (run_jobs): all of it is waited for.
var steady := false
var load_reach := LOAD_RANGE
## While the character lies dead, the respawn point the death screen offers first
## (world units), else Vector3.INF: the chunks are built around it instead of around
## the body, so coming back there lands in a world already made, and none are freed
## meanwhile (the place of death stays behind the screen). See set_focus.
var focus := Vector3.INF
## The chunk being built a column at a time (see run_jobs), null for none.
var job: ChunkJob
## A chunk being streamed (or built to keep its jobs) set aside for an edit, to go on
## where it stopped once the edits are built; null for none. Before 2026-11-08 the edit
## waited for it: a far chunk at the stream budget kept a felled tree standing for seconds
## on a phone.
var stashed: ChunkJob
## The chunk being streamed: picked by next_chunk, built by `job` once the session has
## made it. An edit may drop its job, and it is started again. While a job is built,
## has_target is true exactly when the job is neither an edit nor built to keep, and
## `target` is then its key (tests/unit/world/chunk_job_test.gd checks this every step).
var has_target := false
var target := Vector2i.ZERO
## Chunks whose ground and water are shown and whose plants are still to be built
## (ChunkJob.ground).
var bare := {}
## Chunks of `bare` whose plants wait while the screen has a hole (see _finish_part):
## the job that built their meshes, kept for patching once the plants are built too.
var plants_wait := {}
## Chunks of plants_wait whose plants wait for the screen to come within PLANTS_MARGIN
## (see _plants_near): not pending until then (_unpark).
var parked := {}
## A phone or a tablet (CameraRig.turns, set by ChunkStreamer._init; tools set it to look
## as a phone): builds a reach of PHONE_REACH and starts play with the screen's chunks.
var phone := false
## The benchmark's «as before» (Benchmark, «far chunks built again, …as before»): the zone of
## LOAD_RANGE on a phone too and every chunk's plants, as before optimization row 25.
var as_before := false
## Where the player is going: world units (x, z) ahead of it, LOOK_AHEAD seconds of its
## way, smoothed (see _track_motion).
var lead := Vector2.ZERO
## The way the player went last (a unit vector on the ground, x z; zero before it has
## moved): the chunks along it come first, then those beside them (see _way_score).
var way := Vector2.ZERO
## A chunk on the screen has no ground yet (see _check_lag): building gets lag_budget().
var lagging := false
## Behind the loading screen a chunk play starts with is not built yet (wanted): the session then makes what those need
## and nothing else (Session.wanted_only). By rings round the player it made the whole zone first, twice as much on a
## phone, whose screen shows some 15 chunks of it (2026-12-23).
var near_first := false
## Where one thread makes the world and builds it (_one_by_one): how soon the first chunk the session is to make (wanted)
## is due on the screen (_due), and whether the building goes before the making: the screen waits for a chunk made already
## or for the one being built; else the land of the whole reach comes before the meshes, for the small map shows it.
## Worked out by wanted() for the budgets of both (gen_budgets, run_jobs).
var wanted_due := ASIDE
var made_first := false
## How soon the first of all the chunks that wait to be built is due, and the frame wanted() found it in (_due_waiting).
var _first_due := ASIDE
var _first_frame := -2
## The chunks play starts with, and the place and the screen they were picked for (_near_chunks).
var _near: Array[Vector2i] = []
var _near_ctx: Array = []
## The build scores of chunks (_build_score) and the context they were worked out in
## (_score_context; see _score_of): after a jump a thousand chunks wait, and scoring them
## all for each chunk picked took 4-8 ms of every other frame on a desktop (WA-034).
var _scores := {}
var _scores_ctx: Array = []
## The frame next_chunk last picked in, and the one it sorted the rest in (_order: the
## pending chunks not waited for, as Vector3(score, x, z), the best last).
var _picked_frame := -1
var _order_frame := -1
var _order: Array[Vector3] = []
## True once every chunk within reach of the player is built.
var map_done := false
## The solid cells round the player, for the rock the view in layers fills in.
var solid := SolidMap.new()


func _player_chunk_pos() -> Vector2:
	return Vector2(game.player.position.x, game.player.position.z) / (CHUNK * CELL)


func _player_chunk() -> Vector2i:
	return Vector2i(_player_chunk_pos().floor())


## The chunk the chunks are built around: the player's, or the focus.
func _load_chunk() -> Vector2i:
	if not focus.is_finite():
		return _player_chunk()
	return Vector2i((Vector2(focus.x, focus.z) / (CHUNK * CELL)).floor())


## Builds the chunks around `at` (world units) instead of the player's, Vector3.INF
## for the player again (see focus).
func set_focus(at: Vector3) -> void:
	if at == focus:
		return
	focus = at
	load_home = Vector2i(-1000000, 0)
	_unpark_ctx = []


## Whether chunk `key` is built before play (within NEAR_CHUNKS of `home`, the player's
## chunk; on a phone only those on its screen, see NEAR_CHUNKS).
func _is_near(key: Vector2i, home: Vector2i) -> bool:
	if maxi(absi(key.x - home.x), absi(key.y - home.y)) > NEAR_CHUNKS:
		return false
	if not phone or game.player == null:
		return true
	return _in_view(key, _at(), _screen_half() + Vector2.ONE * SEEN_MARGIN)


## Whether the plants of chunk `key` are built now: within PLANTS_MARGIN chunks of the
## screen, seen from the player or from where it is going (or from the focus).
func _plants_near(key: Vector2i) -> bool:
	if as_before or game.player == null or game.view == null:
		return true
	var half := _screen_half() + Vector2.ONE * (PLANTS_MARGIN * CHUNK * CELL)
	if focus.is_finite():
		return _in_view(key, Vector2(focus.x, focus.z), half)
	var here := _at()
	return _in_view(key, here, half) or _in_view(key, here + lead, half)


## The parked chunks the screen has come near go back into the queue for their plants
## (see parked). Looked at again only when the screen, the camera's turn, the player or the
## focus has moved (the build scores' context, _score_context, and PixelView.right).
var _unpark_ctx: Array = []
var _unpark_turn := Vector2.ZERO


func _unpark() -> void:
	if parked.is_empty():
		return
	var ctx := _score_context()
	if _contexts_match(_unpark_ctx, ctx) and _unpark_turn == PixelView.right:
		return
	_unpark_ctx = ctx
	_unpark_turn = PixelView.right
	for key: Vector2i in parked.keys():
		if _plants_near(key):
			parked.erase(key)
			if not pending_chunks.has(key) and not (has_target and key == target):
				pending_chunks.append(key)
				map_done = false


## Lists the chunks within reach of the player (or the focus) that have no
## meshes yet, and queues the ones beyond the unload range (UNLOAD_EXTRA past reach) to lose theirs.
func _list_pending() -> void:
	var home := _load_chunk()
	var far := reach() + (PAUSE_EXTRA if paused and not steady else 0)
	if home == load_home and far == load_reach:
		return
	load_home = home
	load_reach = far
	pending_chunks.clear()
	waiting.clear()
	_order_frame = -1
	_picked_frame = -1
	for cz in range(home.y - far, home.y + far + 1):
		for cx in range(home.x - far, home.x + far + 1):
			var key := Vector2i(cx, cz)
			if (not chunk_nodes.has(key) or bare.has(key)) and not parked.has(key) \
					and not (has_target and key == target):
				pending_chunks.append(key)
	unload_queue.clear()
	if focus.is_finite():
		if not pending_chunks.is_empty():
			map_done = false
		return
	for key: Vector2i in chunk_nodes:
		if maxi(absi(key.x - home.x), absi(key.y - home.y)) > reach() + UNLOAD_EXTRA:
			unload_queue.append(key)
	if not pending_chunks.is_empty():
		map_done = false


## The pending chunks the session has not made yet, in the order they are built (see
## _build_score), the one being built first, WANTED_MOST at most: the session makes them
## first (Session.wanted). Walking into new land a phone needs about a second of
## building a second for the whole zone round the player and has a third of it
## (2026-11-15): the screen comes first, the way ahead on it first, the rest of the zone
## when the player stops.
func wanted() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	wanted_due = ASIDE
	made_first = false
	# In the browser alone: elsewhere the terrain has a thread of its own.
	near_first = not game.ready_to_play and not gen.threads and game.player != null and near_left() > 0
	if near_first:
		return _near_wanted()
	if not game.ready_to_play or paused or focus.is_finite() or game.player == null:
		return out
	if has_target and not gen.needed(target).is_empty():
		out.append(target)
	var shaped := WorldGen.SHAPED
	var keys: Array[Vector2i] = []
	var scores := PackedFloat32Array()
	var known := _scores_by(_score_context())
	var first := Vector2i.ZERO
	var first_score := INF
	for k in pending_chunks:
		var score := _score_of(k, known)
		if lagging and plants_wait.has(k):
			# As next_chunk takes them.
			score += OFF_SCREEN * 10.0
		# A chunk made to the end needs nothing more (gen.needed looks at its neighbours).
		if gen.stages.get(k, 0) < shaped:
			keys.append(k)
			scores.append(score)
		if score < first_score:
			first = k
			first_score = score
	_first_due = ASIDE if first_score >= OFF_SCREEN else _due(first)
	_first_frame = Engine.get_process_frames()
	# The best few, a pass for each (a sort of all of them every frame costs more).
	var tries := 0
	while out.size() < WANTED_MOST and tries < WANTED_MOST * 3 and not keys.is_empty():
		tries += 1
		var best := 0
		for i in scores.size():
			if scores[i] < scores[best]:
				best = i
		var k := keys[best]
		keys.remove_at(best)
		scores.remove_at(best)
		if not gen.needed(k).is_empty():
			out.append(k)
	var ready := first_score < INF and gen.needed(first).is_empty()
	if first_score < INF and not ready and not out.has(first):
		# Made once, but what lies round it was forgotten since.
		out.push_front(first)
	if out.is_empty():
		made_first = has_target or ready
		return out
	wanted_due = _due(out[0])
	if has_target:
		made_first = maxi(_first_due, _due(target)) == SOON
	else:
		made_first = ready and _first_due == SOON
	return out


## How many near chunks (_is_near) are still to be built, with their plants, before play: of those the screen shows
## now, for a phone may be held the other way while its world loads. A count taken as the loading began and lowered with
## each chunk built if it was on the screen then never came to nothing once the screen had turned meanwhile, and the
## loading had no end (a slow phone's, where the view left alone a minute drifted round, 2026-12-22). The plants that
## wait for the screen to come near (`parked`: a PC builds all near chunks, its small window sees fewer) are not
## waited for.
func near_left() -> int:
	var left := 0
	for key in _near_chunks():
		if not chunk_nodes.has(key) or (bare.has(key) and not parked.has(key)):
			left += 1
	return left


## How far the chunks play starts with are, 0 to 1: each has the stages of its generation to go through, then its meshes.
func near_progress() -> float:
	var near := _near_chunks()
	var left := near_left()
	for key in near:
		left += WorldGen.SHAPED - mini(gen.stage_of(key), WorldGen.SHAPED)
	return 1.0 - left / maxf(near.size() * (WorldGen.SHAPED + 1.0), 1.0)


## The chunks play starts with that the session has not made to the end, the nearest first. Then those of the save: they are
## SHAPED at once, but built only among neighbours with their trees, and left out, the neighbours beyond the screen's edge
## were never made and the loading had no end (2026-12-28).
func _near_wanted() -> Array[Vector2i]:
	var near := _near_chunks()
	var out := near.filter(func(key: Vector2i) -> bool: return gen.stages.get(key, 0) < WorldGen.SHAPED)
	if out.is_empty():
		out = near.filter(func(key: Vector2i) -> bool: return not chunk_nodes.has(key) and not gen.needed(key).is_empty())
	return out


## The chunks play starts with (_is_near), the nearest first. Picked again only once the player or the screen has moved:
## the loading asks for them several times a frame, and picking them takes a phone near a millisecond.
func _near_chunks() -> Array[Vector2i]:
	var home := _player_chunk()
	var ctx := [home, _at(), _screen_half(), PixelView.right, phone]
	if ctx == _near_ctx:
		return _near
	_near_ctx = ctx
	_near.clear()
	for dz in range(-NEAR_CHUNKS, NEAR_CHUNKS + 1):
		for dx in range(-NEAR_CHUNKS, NEAR_CHUNKS + 1):
			var key := home + Vector2i(dx, dz)
			if _is_near(key, home):
				_near.append(key)
	_near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - home).length_squared() < (b - home).length_squared())
	return _near


## Whether chunk `k` is on the screen, seen from the player or from where it is going.
func _on_screen(k: Vector2i) -> bool:
	var half := _screen_half()
	var here := _at()
	return minf(_screen_score(k, here, half), _screen_score(k, here + lead, half)) <= 0.0


## Whether a pending chunk on the screen can be built now (the session has made it).
func _ready_on_screen() -> bool:
	for k in pending_chunks:
		if not waiting.has(k) and not plants_wait.has(k) and _on_screen(k):
			return true
	return false


## The pending chunk to build next: the one first in the order of building (see
## _build_score) the session has made, of all of them waited for (see waiting) the first;
## around the focus, the nearest. Behind the player's walk (lagging) the chunks whose
## ground is shown and whose plants wait (plants_wait) go last.
## Picked again in the same frame (the one before was not made yet, see run_jobs), the
## rest come in the order sorted then (_order): each made stage of the generator clears
## `waiting`, and the next frame went through the pending chunks once for each of them,
## 3-5 ms every other frame on a desktop after a jump into a cave (WA-034).
func next_chunk() -> Vector2i:
	var frame := Engine.get_process_frames()
	if frame == _order_frame:
		while not _order.is_empty():
			var o: Vector3 = _order[_order.size() - 1]
			_order.remove_at(_order.size() - 1)
			var k := Vector2i(int(o.y), int(o.z))
			var i := pending_chunks.find(k)
			if i >= 0 and not waiting.has(k):
				pending_chunks.remove_at(i)
				return k
	var at := _load_chunk()
	var all_wait := true
	for k in pending_chunks:
		if not waiting.has(k):
			all_wait = false
			break
	var known := _scores_by(_score_context())
	var best := 0
	var best_d := INF
	var sort := frame == _picked_frame and not all_wait
	_picked_frame = frame
	_order.clear()
	for i in pending_chunks.size():
		var k := pending_chunks[i]
		if not all_wait and waiting.has(k):
			continue
		var d: float
		if focus.is_finite():
			d = maxi(absi(k.x - at.x), absi(k.y - at.y))
		else:
			d = _score_of(k, known)
			if lagging and plants_wait.has(k):
				# The holes on the screen first (see plants_wait).
				d += OFF_SCREEN * 10.0
		if sort:
			_order.append(Vector3(d, k.x, k.y))
		if d < best_d:
			best_d = d
			best = i
	if sort and not _order.is_empty():
		# Last first, so each pick takes the end of the list; the best is taken now (of
		# equal scores, the one the sort put last).
		_order.sort()
		_order.reverse()
		_order_frame = frame
		var o: Vector3 = _order[_order.size() - 1]
		_order.remove_at(_order.size() - 1)
		best = pending_chunks.find(Vector2i(int(o.y), int(o.z)))
	return pending_chunks.pop_at(best)


## What _build_score looks from: the middle of the player's chunk, the player, where it is
## going, the screen's half, the way, whether the game is played and the camera's turn.
func _score_context() -> Array:
	if game.player == null:
		return []
	var size := CHUNK * CELL
	var c := _player_chunk()
	var mid := (Vector2(c) + Vector2(0.5, 0.5)) * size
	return [mid, _at(), _at() + lead, _screen_half(), way, game.view != null and game.ready_to_play, PixelView.right]


## The scores of the chunks (_build_score) in context `ctx` (_score_context) worked out so far, by key: kept while the
## context stays as it was when they were worked out: the same chunk of the player's,
## way and screen, the camera turned no more than SCORE_TURN, and the player and where it is
## going within SCORE_DRIFT world units of where they were. Standing or walking a little the
## order stays; a step into another chunk or a turn of the way or of the camera scores them anew.
func _scores_by(ctx: Array) -> Dictionary:
	if not _contexts_match(_scores_ctx, ctx):
		_scores.clear()
		_scores_ctx = ctx
	return _scores


## The score of chunk `key` among `known` (_scores_by), worked out where it is not there yet.
func _score_of(key: Vector2i, known: Dictionary) -> float:
	var s: Variant = known.get(key)
	if s == null:
		s = _build_score(key, _scores_ctx)
		known[key] = s
	return s


static func _contexts_match(was: Array, ctx: Array) -> bool:
	if was.size() != ctx.size() or ctx.is_empty():
		return was.size() == ctx.size()
	return was[0] == ctx[0] and was[3] == ctx[3] and was[4] == ctx[4] and was[5] == ctx[5] \
			and Vector2(was[1]).distance_to(ctx[1]) <= SCORE_DRIFT and Vector2(was[2]).distance_to(ctx[2]) <= SCORE_DRIFT \
			and Vector2(was[6]).dot(ctx[6]) >= SCORE_TURN


## Where chunk `key` comes in the order of building (lower first), user 2026-11-15: what the player's way has on the
## screen within LOOK_AHEAD seconds, then what it brings there later (COMING), in both the sooner the earlier (_seen_after)
## and the rows beside the player's later (AHEAD_OF_SIDES); then the rest (OFF_SCREEN), in the order of the way (see
## _way_score). With all of the screen before the ground in front of it, a phone too slow for a walk built the screen's
## far sides while the land the player walked onto waited (2026-12-25).
static func _build_score(key: Vector2i, ctx: Array) -> float:
	if ctx.is_empty():
		return 0.0
	var score := _way_score(key, ctx[0], ctx[4])
	if not ctx[5]:
		return score
	var after := _seen_after(key, ctx[1], ctx[4], ctx[3])
	if after == INF:
		return OFF_SCREEN + score
	var row := floorf(score / 1000.0)
	var order := (after + row * AHEAD_OF_SIDES) * COMING_UNIT + score - row * 1000.0
	return order if after <= Vector2(ctx[1]).distance_to(ctx[2]) else COMING + order


## How far (world units) the player at `from`, going `dir`, is from having some of chunk `key` on the screen (`half`, and
## SEEN_MARGIN past its edges: the crowns of the trees below it reach up into it): 0 where it is there now, INF where
## that way never brings it there. The chunk's own square against the screen's rectangle, however the camera is turned.
static func _seen_after(key: Vector2i, from: Vector2, dir: Vector2, half: Vector2) -> float:
	var d := (Vector2(key) + Vector2(0.5, 0.5)) * (CHUNK * CELL) - from
	var enter := 0.0
	var leave := INF
	for axis in 2:
		var side := PixelView.right if axis == 0 else PixelView.up
		var most := half[axis] + SEEN_MARGIN + CHUNK * CELL * 0.5 * (absf(side.x) + absf(side.y))
		var off := d.dot(side)
		var pace := dir.dot(side)
		if absf(pace) < 0.001:
			if absf(off) >= most:
				return INF
			continue
		enter = maxf(enter, minf((off - most) / pace, (off + most) / pace))
		leave = minf(leave, maxf((off - most) / pace, (off + most) / pace))
	return enter if enter < leave else INF


## How soon chunk `key` is due on the screen (ASIDE, BY_THE_WAY, SOON): by `lead`, LOOK_AHEAD seconds of the player's way.
## Round the focus the chunks near it are due.
func _due(key: Vector2i) -> int:
	if focus.is_finite():
		var at := _load_chunk()
		return SOON if maxi(absi(key.x - at.x), absi(key.y - at.y)) <= Session.NEAR else BY_THE_WAY
	var after := _seen_after(key, _at(), way, _screen_half())
	return SOON if after <= lead.length() else (ASIDE if after == INF else BY_THE_WAY)


## Whether one thread makes this game's land and builds it (the browser): a chunk at a time then, the most needed first,
## its land made with the whole budget of the frame and then built with it. While the two went on side by side, the making
## of the chunks to come left the one being built a step a frame, and where a phone could not keep up with a walk one left
## behind held up the ground beside the player for seconds (2026-12-25). A client over a socket asks its session for no
## chunks (wanted): what came is restored beside the building.
func _one_by_one() -> bool:
	return not gen.threads and not focus.is_finite() and _first_frame >= Engine.get_process_frames() - 1


## The same of the first of the chunks that wait to be built, the one being built aside: as wanted() found it at the
## end of the frame before, where it was asked (a client over a socket does not).
func _due_waiting() -> int:
	if _first_frame >= Engine.get_process_frames() - 1:
		return _first_due
	var known := _scores_by(_score_context())
	var best := INF
	var first := Vector2i.ZERO
	for k in pending_chunks:
		var score := _score_of(k, known)
		if score < best:
			best = score
			first = k
	return ASIDE if best >= OFF_SCREEN else _due(first)


## Where chunk `key` comes along the way, seen from `from` (world units x, z: the middle
## of the player's chunk, so its row is the way's) going `dir`: the chunks along the way first, from the player's onwards, those ahead
## before those behind as far, then the row beside them on either side, and so on out
## (1000 a row); before the player has moved, ring by ring round it, nearest first.
static func _way_score(key: Vector2i, from: Vector2, dir: Vector2) -> float:
	var size := CHUNK * CELL
	var d := (Vector2(key) + Vector2(0.5, 0.5)) * size - from
	if dir == Vector2.ZERO:
		return floorf(maxf(absf(d.x), absf(d.y)) / size + 0.5) * 1000.0 + d.length() / size
	var across := floorf(absf(d.cross(dir)) / size + 0.5)
	var along := d.dot(dir) / size
	return across * 1000.0 + (along if along >= 0.0 else 0.5 - along)


## The player's place on the ground plane (world units x, z).
func _at() -> Vector2:
	return Vector2(game.player.position.x, game.player.position.z)


## Half the width and the height of the world the camera shows, in world units (along
## PixelView.right and up).
func _screen_half() -> Vector2:
	var view = game.view
	if view == null or view.camera == null:
		return Vector2(32.0, 18.0)
	var size: float = view.camera.size
	return Vector2(size * view.image_size.x / maxf(1.0, view.image_size.y), size) * 0.5


## How many chunks around the player's are built for the screen as it is now: the
## session's zone (PHONE_REACH on a phone), farther for a larger window (Session.reach_for);
## the caps over the cut reach as far.
func reach() -> int:
	var least := PHONE_REACH if phone and not as_before else LOAD_RANGE
	var view = game.view
	if view == null or view.viewport == null:
		return least
	return Session.reach_for(Vector2(view.viewport.size) / PixelView.PIXELS_PER_UNIT * 0.5 + Vector2.ONE * SEEN_MARGIN, least)


## How far chunk `key` lies outside the screen seen from `from` (world units x, z), in
## screens: 0 or less where some of it is on the screen. The ground is taken as level
## with the player's (the shear of heights moves it a little up the image).
static func _screen_score(key: Vector2i, from: Vector2, half: Vector2) -> float:
	var d := (Vector2(key) + Vector2(0.5, 0.5)) * (CHUNK * CELL) - from
	# Half a chunk's diagonal: a chunk partly on the screen counts.
	var r := CHUNK * CELL * 0.71
	return maxf((absf(d.dot(PixelView.right)) - r) / half.x, (absf(d.dot(PixelView.up)) - r) / half.y)


## Whether some of chunk `key` lies within `half` (world units along PixelView.right and up)
## of `from`. Not _screen_score <= 0, which holds only within half a chunk's diagonal of
## `from` whatever the half (its «screens» start at the middle, not the edge).
static func _in_view(key: Vector2i, from: Vector2, half: Vector2) -> bool:
	return _screen_score(key, from, half) <= 1.0


## Whether a chunk is being streamed or built to keep its jobs (a job that is not an
## edit), or picked to be streamed and waiting for its job: _streamed() is its key.
func _streams() -> bool:
	return has_target or (job != null and not job.edit)


func _streamed() -> Vector2i:
	return job.key if job != null and not job.edit else target


## Whether a chunk on the screen has no ground yet (pending, or being built new).
func _check_lag() -> void:
	lagging = false
	if not game.ready_to_play or paused or focus.is_finite() or game.player == null:
		return
	var half := _screen_half()
	var here := _at()
	if _streams() and not chunk_nodes.has(_streamed()) and _screen_score(_streamed(), here, half) <= 0.0:
		lagging = true
		return
	if stashed != null and not chunk_nodes.has(stashed.key) \
			and _screen_score(stashed.key, here, half) <= 0.0:
		lagging = true
		return
	# So near lie only the player's chunk and those round it (_screen_score).
	var home := _player_chunk()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := home + Vector2i(dx, dz)
			if not chunk_nodes.has(k) and _screen_score(k, here, half) <= 0.0 and pending_chunks.has(k):
				lagging = true
				return


## Whether chunk `key` is shown (has its nodes).
func is_shown(key: Vector2i) -> bool:
	return chunk_nodes.has(key)
