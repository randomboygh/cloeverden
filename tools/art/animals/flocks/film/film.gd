extends "res://tools/shot.gd"
## Films flocks going over and coming down, by the game's own rules: a frame of the film is a frame of the game (--fixed-fps 30).

const Phenomena := preload("res://src/shared/content/phenomena.gd")
var began := 0


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	await super()


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	main.chunks.build_around()
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())
	var guard := 0
	while (main.chunks.left_to_build() > 0 or main.warmup != null) and guard < 3600:
		guard += 1
		main.view.wake()
		await process_frame
	print("ready after ", guard, " player at ", main.player.position / CELL)
	var life = main.session.wildlife
	var record: Dictionary = Phenomena.get_record("animals:flight_south" if shot.get("south", true) else "animals:flight_north").duplicate(true)
	life.rng.seed = int(shot.get("seed", 5))
	var film: Dictionary = shot.get("film", {})
	var who = main.host.player
	for i in int(film.get("wait", 0)):
		main.view.wake()
		await process_frame
	for s: Array in film.get("send", []):
		# [kind, how many, whether it comes down, how far off its way it is already, sway, aside]
		var f = life.send_flock(record, who, s[0], s[1], s[2])
		print("FLOCK ", f.kind, " ", f.birds.size(), " to ", f.to / CELL if f.to.is_finite() else f.to, " way ", f.way)
		var way: Vector2 = Vector2(s[4], s[5]).normalized() if s.size() > 5 else f.way
		if f.to.is_finite() and not film.has("to"):
			pass
		f.way = way
		var over := Vector2(who.position.x, who.position.z) + Vector2(s[6], s[7]) if s.size() > 7 else Vector2(who.position.x, who.position.z)
		f.at = over - way * float(s[3])
		if f.to.is_finite() and s.size() > 9:
			var p := Vector2(who.position.x, who.position.z) + Vector2(s[8], s[9])
			f.to = Vector3(p.x, life._floor(AiRules.SPECIES[f.kind], p.x, p.y), p.y)
			print("  water there ", f.to, " top ", life.water_top(p.x, p.y))
		f.high = life._over_ground(f) + life.FLOCK_HIGH
		life._step_flock(f, 0.0)
	for i in int(film.get("lead", 0)):
		main.view.wake()
		await process_frame
	if film.has("rest"):
		# The flocks are down: seconds they rest yet, and the way they go on.
		for f in life.flocks:
			print("REST ", f.state, " ", f.birds.size())
			f.rest = float(film.rest)
			f.state = "rest"
			if film.has("way"):
				f.way = Vector2(film.way[0], film.way[1]).normalized()
	if film.has("fire"):
		var pl = main.host.session.placed
		var e: Dictionary = pl.put("campfire", pl.spot_near(who.position + Vector3(film.fire[0], 0.0, film.fire[1])))
		who.inventory.add("resources:branch", 6)
		pl.light(who, e)
		for i in 30:
			main.view.wake()
			await process_frame
	RenderingServer.render_loop_enabled = true
	main.sound.unlocked = true
	for i in 4:
		main.view.wake()
		await process_frame
	DirAccess.make_dir_recursive_absolute(out_dir.path_join(shot_name))
	began = Engine.get_process_frames()
	print("BEGAN ", began)
	var frames := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 330
	var every := int(OS.get_environment("EVERY")) if OS.get_environment("EVERY") != "" else 1
	for i in frames:
		if every > 2:
			RenderingServer.render_loop_enabled = i % every == 0
		main.view.wake()
		await process_frame
		if i % every == 0:
			root.get_texture().get_image().save_jpg(out_dir.path_join(shot_name).path_join("%04d.jpg" % (i / every)), 0.93)
	for f in life.flocks:
		print("END ", f.state, " ", f.birds.size(), " at ", f.at / CELL, " high ", f.high)
	print("DONE")
