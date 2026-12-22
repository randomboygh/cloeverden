extends SceneTree
## Draws every shader of the game once and fails on any the renderer does not build. A headless run builds none, and
## Android draws with another renderer (Mobile, Vulkan) than the browser and the PC (Compatibility, OpenGL): a shader
## only that one refused left the APK without a particle from v0.6.1643 to v0.6.1652, with every check green. Needs a
## screen (xvfb) and Mesa's software drivers (tests/run_all.sh tells which); the renderer wanted is given, so that
## Godot falling back to the other one is no pass:
##     tests/run_all.sh shaders_android shaders_gl
## Each of shaders/*.gdshader is drawn, a 3D one on a box and on a MultiMesh under a sun and a fire that cast shadows,
## a 2D one on a rectangle; then those the game makes in its scripts (_made: a new one goes there). A name Android
## mixes up without an error is found by tools/lint.py (shader_name_clashes).

const DIR := "res://shaders"
## Frames each is shown: what does not build is told as it is first drawn.
const FRAMES := 3
## Frames to the end after the last one, for what the renderer builds beside the frames.
const LAST_FRAMES := 20
## A shader no renderer builds, drawn first: a run that does not notice it would notice nothing.
const BROKEN := "shader_type spatial;\nvoid fragment() { ALBEDO = 1; }\n"


## Every error the engine reports, from any thread: a shader's own, and what comes of it as it is drawn.
class Errors extends Logger:
	var lines: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := rationale if rationale != "" else code
		# The driver's words come with the whole shader after them: the lines that name the fault.
		var told: PackedStringArray = []
		for l in text.split("\n"):
			if l.strip_edges() != "" and told.size() < 4 and not l.contains(" | "):
				told.append(l.strip_edges())
		_mutex.lock()
		lines.append("%s (%s:%d)" % [" ".join(told).left(400), file, line])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	## Those told since the last call.
	func take() -> PackedStringArray:
		_mutex.lock()
		var out := lines
		lines = []
		_mutex.unlock()
		return out


var _errors := Errors.new()
var _view: SubViewport
var _box := BoxMesh.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var wanted := args[0] if args.size() > 0 else ""
	var method := RenderingServer.get_current_rendering_method()
	print("%s, %s, %s" % [method, RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	if wanted != method:
		printerr("FAIL: drawn by the renderer \"%s\", \"%s\" was wanted: is its driver there (mesa-vulkan-drivers, libgl1-mesa-dri)?" % [method, wanted])
		quit(1)
		return
	_build_view()
	OS.add_logger(_errors)
	if (await _show(_shader(BROKEN))).is_empty():
		printerr("FAIL: a broken shader is drawn with no error: this run sees none")
		quit(1)
		return
	var shaders := _all()
	var bad := 0
	for name: String in shaders:
		var began := Time.get_ticks_msec()
		var told := await _show(shaders[name])
		print("%s: %d ms" % [name, Time.get_ticks_msec() - began])
		if not told.is_empty():
			bad += 1
			# The first says what was not built, the second why, in the driver's words.
			printerr("FAIL: %s: %s (%d errors)" % [name, " ".join(told.slice(0, 2)), told.size()])
	for i in LAST_FRAMES:
		await process_frame
	var late := _errors.take()
	OS.remove_logger(_errors)
	if not late.is_empty():
		bad += 1
		printerr("FAIL: after the last shader: %s" % late[0])
	print("%d shaders, %d do not compile" % [shaders.size(), bad])
	quit(1 if bad > 0 else 0)


## Name → shader: the files, then those made in scripts.
func _all() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".gdshader"):
			out[f] = load(DIR.path_join(f))
	out.merge(_made())
	return out


## The shaders the game makes in its scripts, by the functions that make them: the copies of a file with other code (a
## copy with only another stencil_mode builds as its file does) and the interface's own.
func _made() -> Dictionary:
	var trees: GDScript = load("res://src/client/world/tree_volumes.gd")
	var tree: Shader = load("res://shaders/tree_volume.gdshader")
	var label := Label.new()
	var glint = load("res://src/client/ui/menu_glint.gd").new(label)
	var out := {
		"tree_volume (TUBES)": trees.variant(tree, ["TUBES"]),
		"tree_volume (TUBES, OUTLINE)": trees.variant(tree, ["TUBES", "OUTLINE"]),
		"tree_volume (CASTER)": trees.caster(tree),
		"world (ghost)": load("res://src/client/view/plan_blocks.gd").ghost_shader(),
		"leaves (bush)": load("res://src/client/main_scene.gd").bush_variant(load("res://shaders/leaves.gdshader")),
		"menu_glint (name)": glint.name_material.shader,
		"menu_glint (glow)": glint.material.shader,
		"vitals_panel (grey)": _shader(load("res://src/client/ui/vitals_panel.gd").GREY_SHADER),
	}
	glint.free()
	label.free()
	return out


static func _shader(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


## Draws `shader` for a few frames, alone; what the engine told meanwhile.
func _show(shader: Shader) -> PackedStringArray:
	var things: Array[Node] = []
	var mat := ShaderMaterial.new()
	mat.shader = shader
	if shader.get_mode() == Shader.MODE_SPATIAL:
		var one := MeshInstance3D.new()
		one.mesh = _box
		one.material_override = mat
		var many := MultiMeshInstance3D.new()
		many.multimesh = _many()
		many.material_override = mat
		things = [one, many]
		for g: GeometryInstance3D in things:
			g.extra_cull_margin = 16384.0
	else:
		var rect := ColorRect.new()
		rect.size = _view.size
		rect.material = mat
		things = [rect]
	for t in things:
		_view.add_child(t)
	for i in FRAMES:
		await process_frame
	for t in things:
		t.queue_free()
	await process_frame
	return _errors.take()


func _many() -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _box
	mm.instance_count = 1
	mm.set_instance_color(0, Color.WHITE)
	return mm


## A small hidden view from above, under a sun and a fire that both cast shadows.
func _build_view() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(64, 64)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 10.0, 0.01), Vector3.ZERO)
	camera.current = true
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	_view.add_child(sun)
	sun.look_at_from_position(Vector3(1.0, 10.0, 1.0), Vector3.ZERO)
	var fire := OmniLight3D.new()
	fire.omni_range = 20.0
	fire.shadow_enabled = true
	fire.position = Vector3(0.0, 3.0, 0.0)
	_view.add_child(fire)
