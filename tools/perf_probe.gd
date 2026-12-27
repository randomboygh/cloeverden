extends SceneTree
## The numbers the CI's `perf` job sets a pull request against main by (tools/perf_compare.py, the user's ask
## 2026-12-17: each feature's cost to the frame and to the start known before it is released). Without a screen, in
## the benchmark's world (BenchLand: the same land on every machine), each a least or a middle of several so one
## stall of the machine does not move it:
## - content: the mods' data read and loaded (Content, Mods.rescan), ms;
## - gen terrain / gen planted / gen shaped: a chunk made, stage by stage, round the forest and the novelties, ms a chunk;
## - mesh / plants: a chunk's meshes (ChunkMesher) and plants (Foliage) built there, ms a chunk;
## - scripts: every script of the game compiled, with the engine's own start and the probe's preloads (which of the
##   game's scripts those bring is chance, so they are counted too), ms;
## - start: the game from its scene made to the world ready to play (the world made and built round the player), ms;
## - novelties day / night: a frame of the game standing among the novelties (BenchLand `novelties`, the run
##   «Новинки»: what the latest things cost every frame), the middle frame and the 95th percentile, ms, the world
##   built round the player and held as it is (ChunkStreamer.hold, as the benchmark times its cases: the far chunks
##   building on made the frames of one tree differ by half);
## - forest day: the same in the forest, the control;
## - walk: a frame of walking from the forest through new land as in the browser, whose build has no worker threads
##   (TableLock.threads_off: the land and its meshes are made in the frame), at the pace of a screen (WALK_FPS), the
##   average and the 95th percentile, ms. What stands costs nothing to build, so only this one tells what a step does.
## Prints a line `PERF <name> <ms>` each. Run:
## godot --headless --path . --script res://tools/perf_probe.gd

const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const BenchLand := preload("res://src/shared/world/bench_land.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const SaveGame := preload("res://src/client/save_game.gd")
const SettingsFile := preload("res://src/client/ui/settings/settings.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const CHUNK := 16
## The chunks made and built round each place: a square this many chunks wide.
const SIDE := 3
## Frames timed at each place, after the settling ones.
const FRAMES := 1200
const SETTLE := 120
## The longest wait for a place's chunks, ms.
const BUILT_MOST_MS := 120000
## The walk's frames, and how many of them a second: one done sooner waits, so as much is walked and built whatever
## the machine, and the budgets (ChunkStreamer, by the clock) come as often as on a phone.
const WALK_FRAMES := 1200
const WALK_FPS := 60

var main
## The engine started and the probe compiled with what it preloads, msec of the engine's clock.
var _began := 0.0


func _initialize() -> void:
	_began = Time.get_ticks_usec() / 1000.0
	OS.low_processor_usage_mode_sleep_usec = 0
	SettingsFile.path = "user://perf_settings.cfg"
	DirAccess.remove_absolute(SettingsFile.path)
	seed(20261217)
	_content()
	_chunks()
	_game()


func _out(name: String, ms: float) -> void:
	print("PERF %s %.3f" % [name, ms])


## The mods' data read and loaded, the least of three.
func _content() -> void:
	var best := INF
	for i in 3:
		var t := Time.get_ticks_usec()
		Content.refresh()
		Mods.rescan()
		best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	_out("content", best)


## A chunk made stage by stage, then its meshes and plants, round the forest and the novelties: ms a chunk, each
## stage's total over both places.
func _chunks() -> void:
	var gen = BenchLand.new()
	var stages := [WorldGen.TERRAIN, WorldGen.PLANTED, WorldGen.SHAPED]
	var times := [0, 0, 0]
	var counts := [0, 0, 0]
	var homes: Array[Vector2i] = []
	for place: String in ["forest", "novelties"]:
		var p := BenchLand.place(place)
		homes.append(Vector2i(p.x >> 4, p.y >> 4))
	for home: Vector2i in homes:
		for si in stages.size():
			# Each stage reaches one chunk further than the next needs round it (WorldGen.start).
			var reach: int = SIDE / 2 + stages.size() - si
			for dz in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var job = gen.start(home + Vector2i(dx, dz), stages[si])
					var t := Time.get_ticks_usec()
					while not job.done:
						gen.step(job, 1)
					times[si] += Time.get_ticks_usec() - t
					counts[si] += 1
	for si in stages.size():
		_out("gen %s" % ["terrain", "planted", "shaped"][si], times[si] / 1000.0 / maxi(1, counts[si]))
	var w = gen.world
	var mesh := 0
	var plants := 0
	var n := 0
	for home: Vector2i in homes:
		for dz in range(-(SIDE / 2), SIDE / 2 + 1):
			for dx in range(-(SIDE / 2), SIDE / 2 + 1):
				var c := (home + Vector2i(dx, dz)) * CHUNK
				var t := Time.get_ticks_usec()
				ChunkMesher.build_chunk(w, c.x, c.y, CHUNK)
				var t2 := Time.get_ticks_usec()
				Foliage.build_chunk(w, c.x, c.y, CHUNK)
				plants += Time.get_ticks_usec() - t2
				mesh += t2 - t
				n += 1
	_out("mesh", mesh / 1000.0 / maxi(1, n))
	_out("plants", plants / 1000.0 / maxi(1, n))


## The game started in the benchmark's world, then a frame at the novelties by day and at night, and in the forest.
func _game() -> void:
	SaveGame.bench_next = true
	var t := Time.get_ticks_usec()
	var scene: PackedScene = load("res://scenes/main.tscn")
	_out("scripts", _began + (Time.get_ticks_usec() - t) / 1000.0)
	t = Time.get_ticks_usec()
	main = scene.instantiate()
	main.skip_setup = true
	root.add_child(main)
	while not main.ready_to_play:
		await process_frame
	_out("start", (Time.get_ticks_usec() - t) / 1000.0)
	Engine.max_fps = 0
	await _frames_at("novelties", 12.0, "novelties day")
	await _frames_at("novelties", 0.0, "novelties night")
	await _frames_at("forest", 12.0, "forest day")
	await _walk("walk")
	quit()


## Goes to `place` at `hour`, waits for its chunks and holds them, then times FRAMES frames: their middle one and
## 95th percentile.
func _frames_at(place: String, hour: float, name: String) -> void:
	main.chunks.hold = false
	main.character.travel_to_column(BenchLand.place(place))
	main.settings.set_hour(hour)
	var from := Time.get_ticks_msec()
	await process_frame
	while (main.trip.going() or main.chunks.left_to_build() > 0) and Time.get_ticks_msec() - from < BUILT_MOST_MS:
		await process_frame
	main.chunks.drop_beyond_reach()
	main.chunks.hold = true
	for i in SETTLE:
		await process_frame
	var times := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	_out(name, times[times.size() / 2])
	_out(name + " p95", times[int(times.size() * 0.95)])


## Walks up the screen from where the player stands (_frames_at) for WALK_FRAMES frames, through everything
## (Body.noclip, as the benchmark's walk), nothing made or built in worker threads: what the game's code took of a
## frame, its wait for the pace not counted.
func _walk(name: String) -> void:
	TableLock.threads_off = true
	main.chunks.threads = false
	main.gen.threads = false
	main.chunks.hold = false
	main.settings.noclip = true
	main.settings.apply()
	var from: Vector3 = main.player.position
	var tasks: int = main.chunks.workers.started
	main.controls.bench_move = Vector2(0, -1)
	var times := PackedFloat32Array()
	var sum := 0.0
	var last := Time.get_ticks_usec()
	for i in WALK_FRAMES:
		await process_frame
		var took := Time.get_ticks_usec() - last
		times.append(took / 1000.0)
		sum += took / 1000.0
		OS.delay_usec(maxi(0, 1000000 / WALK_FPS - took))
		last = Time.get_ticks_usec()
	main.controls.bench_move = Vector2.ZERO
	times.sort()
	print("%s: %.0f cells, %d chunks left to build, %d tasks in worker threads" % [name,
		(main.player.position - from).length() / main.CELL, main.chunks.left_to_build(), main.chunks.workers.started - tasks])
	_out(name, sum / times.size())
	_out(name + " p95", times[int(times.size() * 0.95)])
