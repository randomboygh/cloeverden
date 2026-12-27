extends "res://src/client/ui/bench/bench_put.gd"
## The benchmark's part (Benchmark) that brings the player to a case's place and waits until the world there is built.

const Phenomena := preload("res://src/shared/content/phenomena.gd")
## Frames in a row with nothing left to build before a case is timed (_built): what is within
## reach is listed again a frame or more after a setting changed the picture's size, and the
## user saw cases timed with the world not whole (2026-12-13).
const BUILT_STEADY_FRAMES := 3
## The longest a case waits for the creatures of the phenomenon it holds to come (_come), and how near the player those in
## the air are timed (world units): most of a screen's height, so they stay on it as long as a case lasts.
const COME_MOST_MS := 30000
const COME_NEAR := 8.0
## The longest wait for the shaders a case's settings need, built before it is timed (_warm).
const WARM_MOST_MS := 120000

## Where it was started from, gone back to after the run: a world of this device (true) or
## the main menu.
static var _back_in := false
## What was still left to build when the case's wait for it ran out (_built): chunks, paints
## (ChunkStreamer.paint_queue: the maps, the trees in 3D); said in the case's line.
var _unbuilt := Vector2i.ZERO
var _plan_list: Array = []
var _let_be := 0
var _building_till := 0


## Whether case `at` is left out for the quick check to be through in time (Quick.is_late): the way back to a world played
## takes as long as the way in did; the time the game spent in the background is not counted.
func _late(at: int) -> bool:
	return _quick() and Quick.is_late(_plan_list, at, Time.get_ticks_msec() - _started + _came_ms - _time_away(),
		_came_ms if _back_in else Quick.BACK_MS)


## Builds what the case's settings need of the shaders before it is timed (ShaderWarmup.rush: a kind a frame),
## for WARM_MOST_MS at most. Left to the game, a kind every ShaderWarmup.PACE ms, they were built in the case's
## own frames: a phone's first case with the sun's shadow on (a torch in hand at night, «низкое») came out at 500 ms
## a frame, each frame building the next kind, and the cases after a setting tried had stops «after warm-up»
## (2026-12-12).
func _warm() -> void:
	var shaders = game.get("shaders")
	if shaders == null or not shaders.pending():
		return
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	shaders.rush = true
	while shaders.pending() and Time.get_ticks_msec() - from - (_time_away() - gone) < WARM_MOST_MS and _in_world() \
			and not _stop:
		# Said over the screen: on a PC's first start after an update a kind took 15 s, the picture standing (Windows:
		# «not responding»), and the run was taken for hung (2026-12-16).
		_show_line(-1, shaders.left())
		_building_till = Engine.get_process_frames() + 1
		await get_tree().process_frame
	shaders.rush = false
	_show_line()
	_warm_ms += Time.get_ticks_msec() - from - (_time_away() - gone)


## Takes the player to place `place` of the benchmark's world (BenchLand.place; «here»
## stays): false when its world has no such place (its cases are left out).
func _go(place: String) -> bool:
	_new_place = true
	if place == "here":
		_place = place
		return true
	if not game.gen.has_method("place") or not place in game.gen.place_names():
		var note := "No place %s in this world: its cases left out." % place
		if not note in _notes:
			_notes.append(note)
		return false
	_place = place
	var c = game.character
	game.chunks.hold = false
	c.travel_to_column(game.gen.place(place))
	var from := Time.get_ticks_msec()
	await get_tree().process_frame
	while (game.trip.going() or c.arriving != null) and Time.get_ticks_msec() - from < TRIP_MOST_MS and not _stop:
		await get_tree().process_frame
	if place == Quick.CAMP and _in_world():
		_stand(place)
	return true


## Puts the player on the very column of place `place`: a trip comes down on the nearest grass (WorldGen.find_spawn), eight
## cells from the camp's sand.
func _stand(place: String) -> void:
	var cell: Vector2i = game.gen.place(place)
	var at := Vector3(cell.x + 0.5, game.gen.ground_at(cell.x, cell.y) + 1, cell.y + 0.5) * WorldData.CELL
	game.character.teleport(at)
	game.settings.send_cheats({"at": at})


## The way on the screen from where the player is to place `place` (as WALK_WAY).
func _way_to(place: String) -> Vector2:
	var at: Vector3 = game.player.position / WorldData.CELL
	var cell: Vector2i = game.gen.place(place)
	return PixelView.screen_dir((Vector2(cell) + Vector2(0.5, 0.5) - Vector2(at.x, at.z)).normalized())


## Builds the chunks within reach (or waits `most` ms), the game paused meanwhile: they are
## built then on the loading budget, as behind the menu. Done once nothing was left to build
## for BUILT_STEADY_FRAMES frames in a row and the screen has no hole (ChunkStreamer.lagging);
## what was still left when `most` ran out is told in the case's line (_unbuilt). Then holds
## the world as it is (ChunkStreamer.hold) for the case to be timed. The quick check waits for a place once: what a slow
## device had not built by then is let be for the other cases there (_let_be), the screen's holes not.
func _built(most: int) -> void:
	var chunks = game.chunks
	var tree := get_tree()
	chunks.hold = false
	_unbuilt = Vector2i.ZERO
	var was := tree.paused
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	var steady := 0
	var shown := -1
	var least := 0 if _new_place else _let_be
	var most_left := 0
	while steady < BUILT_STEADY_FRAMES and not _stop and _in_world():
		# A frame of building first: what is within reach is listed anew (a smaller pixel).
		await tree.process_frame
		var left := _left_to_build()
		most_left = maxi(most_left, chunks.left_to_build())
		if left <= least and not chunks.lagging:
			steady += 1
			continue
		steady = 0
		if Time.get_ticks_msec() - from - (_time_away() - gone) >= most:
			_unbuilt = Vector2i(chunks.left_to_build(), chunks.paints_left())
			break
		_building_till = Engine.get_process_frames() + 1
		tree.paused = true
		if left != shown:
			shown = left
			_show_line(left)
	tree.paused = was
	if shown >= 0:
		_show_line()
	if not _in_world():
		return
	if _quick():
		_let_be = _left_to_build()
		if _new_place:
			_places_built.append([_place, most_left - chunks.left_to_build(), Time.get_ticks_msec() - from - (_time_away() - gone)])
	chunks.drop_beyond_reach()
	chunks.hold = true


## What is left to build before a case is timed: the chunks within reach not built yet,
## the chunks edited, the paints waiting (the trees drawn again for «light trees»).
func _left_to_build() -> int:
	return game.chunks.left_to_build() + game.chunks.paints_left()


## The game is in the background now (Away): a case timed meanwhile stands (_measure).
func _away() -> bool:
	var a = game.get("away")
	return a != null and a.away


## Waits till `n` of the creatures phenomenon `id` brings (its `runs`, its `flocks`) are about, COME_MOST_MS at the longest.
func _come(id: String, n: int) -> void:
	var kinds := Phenomena.kinds_of(Phenomena.get_record(id))
	var from := Time.get_ticks_msec()
	while _in_world() and Time.get_ticks_msec() - from < COME_MOST_MS and _about(kinds) < n:
		await _wait(250)


## How many creatures of `kinds` are about; of those in the air only the ones overhead (COME_NEAR), as they are soon gone by.
func _about(kinds: Array) -> int:
	var n := 0
	var at := Vector2(game.player.position.x, game.player.position.z)
	for a in game.wildlife.animals:
		if a.kind in kinds and (not a.flying or Vector2(a.pos.x, a.pos.z).distance_to(at) < COME_NEAR):
			n += 1
	return n


## The time the game has spent in the background so far, ms (Away.time_away): left out of the cases' and the waits'
## clocks.
func _time_away() -> int:
	var a = game.get("away")
	return a.time_away() if a != null else 0


func _wait(ms: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < ms and not _stop:
		await get_tree().process_frame
