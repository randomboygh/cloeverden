extends SceneTree
## Draws each 3D shader of the game once and writes down the names of the files the engine keeps their programs in
## (ShaderEntries.NAMES), so that a PC's game can lay an empty one for each before the engine builds four programs of it
## that nothing is drawn with (ShaderEntries says why). A name is a hash of the GLSL the engine makes of a shader, the
## same on Windows and Linux; it needs a real OpenGL driver, any one: CI has Mesa's under xvfb. CI runs it before the
## export of the PC builds, beside tools/content_cache.gd.
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shader_names.gd
## The engine's files of 3D shaders already in user:// are taken away first (a cache: the game builds them again).
## First the engine is shown to take an empty entry (_trial); where it does not (another version of the engine), no list
## is written, the exit code is 1 and the game builds its shaders as it did without one.
## What is drawn: every kind of the warm-up's (ShaderWarmup) in the benchmark's world, then the materials and the shader
## files it has none of. A shader left out only costs its four programs, at its first drawing.

const SaveGame := preload("res://src/client/save_game.gd")
const SettingsFile := preload("res://src/client/ui/settings/settings.gd")
const ShaderEntries := preload("res://src/client/view/shader_entries.gd")
const ShaderWarmup := preload("res://src/client/view/shader_warmup.gd")
const PlanBlocks := preload("res://src/client/view/plan_blocks.gd")
const SHADERS := "res://shaders"
## Drawn to see what the engine does with an empty entry.
const TRIAL := "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { ALBEDO = vec3(0.25, 0.5, 0.125); }\n"
## Frames a new thing is given to be drawn in.
const FRAMES := 3

## The engine's folder of the 3D shaders' programs for this driver, and what every file in it starts with.
var dir := ""
var version := 0
var variants := 0


func _initialize() -> void:
	SettingsFile.path = "user://shader_names_settings.cfg"
	DirAccess.remove_absolute(SettingsFile.path)
	_run()


func _run() -> void:
	var drivers := DirAccess.get_directories_at(ShaderEntries.CACHE) if DirAccess.dir_exists_absolute(ShaderEntries.CACHE) \
		else PackedStringArray()
	if drivers.size() != 1:
		printerr("%d drivers' folders of the engine's for the 3D shaders' programs, not one (%s)" % [drivers.size(), DisplayServer.get_name()])
		quit(1)
		return
	dir = ShaderEntries.CACHE.path_join(drivers[0])
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	if not await _trial():
		printerr("the engine does not take an empty entry: no list of shaders for it")
		quit(1)
		return
	await _draw_all()
	var names := []
	for file in DirAccess.get_files_at(dir):
		names.append(file.trim_suffix(ShaderEntries.ENDING))
	names.sort()
	var f := FileAccess.open(ShaderEntries.NAMES, FileAccess.WRITE)
	f.store_string("%d %d\n%s\n" % [version, variants, "\n".join(names)])
	f.close()
	print("%s: %d shaders" % [ShaderEntries.NAMES, names.size()])
	quit()


## Whether the engine, finding an empty entry of a shader, builds only the programs it draws with: a shader is drawn
## with no file of it there, then a second one of the same code with an empty entry.
func _trial() -> bool:
	var view := SubViewport.new()
	view.size = Vector2i(16, 16)
	view.own_world_3d = true
	root.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 10.0, 0.01), Vector3.ZERO)
	camera.current = true
	await _draw(view)
	var before := DirAccess.get_files_at(dir)
	var path := ""
	var built := []
	for i in 2:
		if i == 1:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_buffer(ShaderEntries.entry(version, variants))
			f.close()
		var shader := Shader.new()
		shader.code = TRIAL
		var m := ShaderMaterial.new()
		m.shader = shader
		_stand(view, m)
		await _draw(view)
		for file in DirAccess.get_files_at(dir):
			if not before.has(file):
				path = dir.path_join(file)
		if path == "":
			return false
		built.append(_programs(path))
	view.queue_free()
	DirAccess.remove_absolute(path)
	print("programs built for a shader: %d with no file of it, %d with an empty entry" % built)
	return built[1] > 0 and built[1] < built[0]


## Draws every 3D shader the game has.
func _draw_all() -> void:
	# Nothing is drawn while the world is made: only the kinds of things in it are wanted.
	RenderingServer.render_loop_enabled = false
	SaveGame.bench_next = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.skip_setup = true
	root.add_child(main)
	while main.shaders == null:
		await process_frame
	main.set_process(false)
	main.view.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var seen := {}
	for copy: GeometryInstance3D in main.shaders.copies:
		copy.visible = true
		for m: Material in ShaderWarmup.materials_of(copy):
			if m is ShaderMaterial:
				seen[m.shader.code] = true
	for m: Material in _others(main):
		if m is ShaderMaterial and not seen.has(m.shader.code):
			_stand(main.shaders.viewport, m)
	RenderingServer.render_loop_enabled = true
	await _draw(main.shaders.viewport)


## The game's materials the warm-up may have no kind of: the scene's own, a blueprint's ghost, and one of each file of a
## 3D shader.
func _others(main: Node) -> Array:
	var out := []
	for p in main.get_property_list():
		if p.type == TYPE_OBJECT and main.get(p.name) is Material:
			var m: Material = main.get(p.name)
			out.append(m)
			if m.next_pass != null:
				out.append(m.next_pass)
	out.append(PlanBlocks.ghost_material(main.world_mat))
	for file in DirAccess.get_files_at(SHADERS):
		if file.ends_with(".gdshader"):
			var shader: Shader = load(SHADERS.path_join(file))
			if shader.get_mode() == Shader.MODE_SPATIAL:
				var m := ShaderMaterial.new()
				m.shader = shader
				out.append(m)
	return out


## A face of material `m` in `view`.
func _stand(view: SubViewport, m: Material) -> void:
	var face := MeshInstance3D.new()
	face.mesh = ShaderWarmup.face_mesh()
	face.material_override = m
	face.extra_cull_margin = 16384.0
	view.add_child(face)


func _draw(view: SubViewport) -> void:
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in FRAMES:
		await process_frame


## How many programs the engine's file `path` holds; notes what a file starts with.
func _programs(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	f.seek(ShaderEntries.MAGIC.length())
	version = f.get_32()
	variants = f.get_32()
	var n := 0
	for variant in variants:
		for i in f.get_32():
			f.get_64()
			var size := f.get_32()
			if size > 0:
				f.seek(f.get_position() + 4 + size)
				n += 1
	return n
