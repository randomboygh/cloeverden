extends "res://tools/shot.gd"
## Fast pictures of natural ground: the player taken from spot to spot, the drawing off but for the last frames.
const G := ["chunks: grass"]
const BASE := {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "wind": 0.0, "clear_trees": [-34, -26, 34, 30], "clear_leaves": true}
const STOPS := {
	"cliffs": {"at": [846, -96]},
	"canyon": {"at": [688, -751]},
	"red": {"at": [-3840, -1503]},
	"desert": {"at": [-2992, -1726]},
	"beach": {"at": [1309, -161]},
	"tundra": {"at": [3696, 1809]},
	"swamp": {"at": [-944, -1519]},
	"crater": {"at": [940, -1358]},
	"peak": {"at": [608, -1087]},
	"mountain": {"at": [512, -783]},
	"gallery": {"at": [624, -848], "gallery": true, "pixel": 0, "clear_trees": [-56, -40, 56, 46]},
	"ravine": {"at": [796, -1040]},
	"river": {"at": [-10, 12]},
	"cave": {"search_from": [624, -848], "underground": true, "time": 0.42},
	"fungus": {"search_from": [624, -848], "cave_kind": "mushroom_cave", "cave_mark": "mycelium"},
	"meadow": {"at": [624, -848]},
}


var _kept: Shader


## `SHARE=0.5,0.5` in the environment: that share of the grid's squares marked instead (the variants shown).
func _initialize() -> void:
	var share := OS.get_environment("SHARE")
	if share != "":
		_kept = load("res://shaders/world.gdshader")
		assert("MARKS_SHARE = vec2(0.26, 0.3)" in _kept.code)
		_kept.code = _kept.code.replace("MARKS_SHARE = vec2(0.26, 0.3)", "MARKS_SHARE = vec2(%s)" % share)
	# `PATCH=file.json`: pairs of texts swapped in the ground's shader (to look at what it works with).
	var patch := OS.get_environment("PATCH")
	if patch != "":
		_kept = load("res://shaders/world.gdshader")
		var code := _kept.code
		for p: Array in JSON.parse_string(FileAccess.get_file_as_string(patch)):
			assert(p[0] in code)
			code = code.replace(p[0], p[1])
		_kept.code = code
	super()


## The kinds shown side by side: a block of each, 14 by 5 cells and 4 high, on a levelled meadow.
const ROWS := [["core:stone", "resources:basalt", "resources:clay", "resources:sand", "core:dirt"],
	["core:grass", "plants:moss_ground", "resources:peat", "resources:scree", "resources:ash"],
	["resources:snow", "resources:ice", "resources:salt", "resources:mycelium", "resources:deepstone"]]


func _gallery(at: Vector2i) -> void:
	var w = main.world
	var h: int = w.surface_y(at.x, at.y)
	var x0 := at.x - 41
	var z0 := at.y - 24
	for z in range(z0 - 6, z0 + 60):
		for x in range(x0 - 6, x0 + 90):
			for y in range(h, h + 24):
				if w.get_cell(x, y, z) != Mat.AIR:
					w.set_cell(x, y, z, Mat.AIR)
			for y in range(h - 5, h):
				w.set_cell(x, y, z, Mat.GRASS if y == h - 1 else Mat.DIRT)
	for r in ROWS.size():
		for i in ROWS[r].size():
			var m := Mat.index(ROWS[r][i])
			for dz in 6:
				for dx in 14:
					for dy in 5:
						var under: int = Mat.DIRT if dy < 4 and ROWS[r][i] in ["core:grass", "plants:moss_ground"] else m
						w.set_cell(x0 + 1 + i * 16 + dx, h + dy, z0 + 3 + r * 14 + dz, under)
	for key: Vector2i in w.built.keys():
		w.built[key].clear()
	for z in range(z0 - 6, z0 + 60, 8):
		for x in range(x0 - 6, x0 + 90, 8):
			main.chunks.remesh_chunk(WorldData.chunk_key(x, z))
	main.player.position = Vector3(at.x + 0.5, h, at.y + 0.5) * CELL


func _run() -> void:
	while not main.ready_to_play:
		await process_frame
	main.host.trust_client()
	var t0 := Time.get_ticks_msec()
	for full: String in names:
		var bits := full.split("@")
		var shot: Dictionary = BASE.merged(STOPS[bits[0]], true) if STOPS.has(bits[0]) else BASE.duplicate()
		for b in bits.slice(1):
			# name@x,z (cells aside), @tN a turn, @gN grass shown, @lN the tilt.
			if b.begins_with("t"):
				shot["turn"] = int(b.substr(1))
			elif b.begins_with("l"):
				shot["tilt"] = int(b.substr(1))
			elif b.begins_with("g"):
				shot["grass"] = true
			elif b.begins_with("c"):
				shot["time"] = float(b.substr(1))
			elif b.begins_with("s"):
				shot["season"] = int(b.substr(1))
			elif b.begins_with("p"):
				shot["pixel"] = int(b.substr(1))
			elif b.begins_with("w"):
				shot.erase("clear_trees")
			elif b.contains(","):
				var o: Array = shot.get("at", [0, 0])
				shot["at"] = [int(o[0]) + int(b.split(",")[0]), int(o[1]) + int(b.split(",")[1])]
		RenderingServer.render_loop_enabled = false
		_set_sky(shot)
		_go_to_place(shot)
		await _lay_out_ground(shot, main.player.position)
		if shot.get("gallery", false):
			_gallery(Vector2i(shot.at[0], shot.at[1]))
		main.settings.values.pixel_scale = shot.get("pixel", 4)
		_set_view(full, shot)
		main.view.on_screen_resized()
		main.render_toggles.set_hidden("chunks: grass", not shot.get("grass", false))
		main.hud.visible = false
		await process_frame
		main.chunks.build_around()
		for key: Vector2i in main.chunks.dirty_chunks.keys():
			main.chunks.build_chunk(key)
		if shot.get("gallery", false):
			for z in range(-3, 4):
				for x in range(-4, 5):
					var key := WorldData.chunk_key(shot.at[0], shot.at[1]) + Vector2i(x, z)
					main.chunks.remesh_chunk(key)
					main.chunks.build_chunk(key)
		while not main.chunks.paint_queue.is_empty():
			main.chunks._paint(main.chunks._next_paint())
		for i in 40:
			await process_frame
			main.session.clock.snow = 1.0 if main.session.clock.season == 3 else 0.0
			main.session.clock.settle_weather()
			main.session.clock.clouds = 0.0
			main.session.clock.wet = 0.0
			main.sky.foliage = main.sky.FOLIAGE[main.session.clock.season]
			main.sky.grass = main.sky.GRASS[main.session.clock.season]
			main.sky.grass_wither = main.sky.wither_target(main.session.clock)
			main.sky.leaf_amount = main.sky.LEAF_AMOUNT[main.session.clock.season]
		if main.sun_rays != null and main.sun_rays.finish():
			await process_frame
		RenderingServer.render_loop_enabled = true
		main.view.wake()
		for i in 5:
			await process_frame
		var file := full.replace("@", "_").replace(",", ".")
		root.get_texture().get_image().save_png(out_dir.path_join(file + ".png"))
		print("saved ", file, " at ", Vector3i((main.player.position / CELL).floor()), " ", Time.get_ticks_msec() - t0, " ms scale ", main.view.view_scale)
	quit()
