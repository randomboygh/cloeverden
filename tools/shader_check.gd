extends SceneTree
## Draws every shader of the game once and fails on any the renderer does not build. A headless run builds none, and
## Android draws with another renderer (Mobile, Vulkan) than the browser and the PC (Compatibility, OpenGL): a shader
## only that one refused left the APK without a particle from v0.6.1643 to v0.6.1652, with every check green. Needs a
## screen (xvfb) and Mesa's software drivers (tests/run_all.sh tells which); the renderer wanted is given, so that
## Godot falling back to the other one is no pass:
##     tests/run_all.sh shaders_android shaders_gl
## Each of shaders/*.gdshader is drawn, a 3D one on a box and on a MultiMesh under a sun and a fire that cast shadows,
## a 2D one on a rectangle; then those the game makes in its scripts (_made: a new one goes there). A name Android
## mixes up without an error is found by tools/lint.py (shader_name_clashes). On Android's renderer the programs the
## shaders are built into are looked over by Vulkan's own rules as well (_unlawful). Last, the one picture looked at:
## the plants' cards with their edges in the middles of pixels, each showing its own plant alone (_plants).

const DIR := "res://shaders"
## Frames each is shown: what does not build is told as it is first drawn.
const FRAMES := 3
## Frames to the end after the last one, for what the renderer builds beside the frames.
const LAST_FRAMES := 20
## After how many seconds a program found against Vulkan's rules is looked at once more (_unlawful).
const AGAIN := 1.0
## A shader no renderer builds, drawn first: a run that does not notice it would notice nothing.
const BROKEN := "shader_type spatial;\nvoid fragment() { ALBEDO = 1; }\n"
## A shader that is built with no error into a program against Vulkan's rules (a branch inside a texture call, tools/lint.py
## shader_branches), drawn second for the same reason.
const UNLAWFUL := "shader_type spatial;\nuniform sampler2D map;\nvoid fragment() {\n" \
	+ "\tALBEDO = texelFetch(map, ivec2(UV.x < 0.5 ? int(UV.x * 7.0) : int(UV.y * 5.0), 0), 0).rgb;\n}\n"
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const Grass := preload("res://src/shared/world/grass.gd")
## The plants' cards of _plants: how many across and down, the pixels each has to itself, and how far off the middles
## of the pixels their edges stand, in pixels, by turns: what a card's corner loses to rounding, either way.
const CARDS := Vector2i(32, 11)
const CARD_ROOM := Vector2i(16, 32)
const CARD_OFF: Array[float] = [0.0, -0.001, 0.001]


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
## The folder Mesa writes the programs it is given into (tests/run_all.sh), "" for none; each file there → its shader.
var _dump := OS.get_environment("MESA_SPIRV_DUMP_PATH")
var _programs := {}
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
	if _dump != "":
		_name_programs("Godot")
		await _show(_shader(UNLAWFUL))
		_name_programs("UNLAWFUL")
	var shaders := _all()
	var bad := 0
	for name: String in shaders:
		var began := Time.get_ticks_msec()
		var told := await _show(shaders[name])
		_name_programs(name)
		print("%s: %d ms" % [name, Time.get_ticks_msec() - began])
		if not told.is_empty():
			bad += 1
			# The first says what was not built, the second why, in the driver's words.
			printerr("FAIL: %s: %s (%d errors)" % [name, " ".join(told.slice(0, 2)), told.size()])
	var astray := await _plants()
	if astray != "":
		printerr("FAIL: grass.gdshader: " + astray)
	for i in LAST_FRAMES:
		await process_frame
	var late := _errors.take()
	OS.remove_logger(_errors)
	if not late.is_empty():
		bad += 1
		printerr("FAIL: after the last shader: %s" % late[0])
	if _dump != "":
		_name_programs("one built late")
		var unlawful := await _unlawful()
		if not unlawful.erase("UNLAWFUL"):
			unlawful["UNLAWFUL"] = "spirv-val finds no fault in a program that has one: this run sees none"
		for name: String in unlawful:
			bad += 1
			printerr("FAIL: %s (or a shader drawn just before it): its program breaks Vulkan's rules, a phone may draw anything with it: %s" % [name, unlawful[name]])
		print("%d programs looked over by Vulkan's rules" % _programs.size())
	print("%d shaders, %d do not compile" % [shaders.size(), bad])
	quit(1 if bad > 0 or astray != "" else 0)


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
	var logo := Control.new()
	var glint = load("res://src/client/ui/menu/menu_glint.gd").new(logo)
	var out := {
		"tree_volume (TUBES)": trees.variant(tree, ["TUBES"]),
		"tree_volume (TUBES, OUTLINE)": trees.variant(tree, ["TUBES", "OUTLINE"]),
		"tree_volume (CASTER)": trees.caster(tree),
		"world (ghost)": load("res://src/client/view/marks/plan_blocks.gd").ghost_shader(),
		"leaves (bush)": load("res://src/client/main_scene.gd").bush_variant(load("res://shaders/leaves.gdshader")),
		"menu_glint (logo)": glint.logo_material.shader,
		"menu_glint (glow)": glint.material.shader,
		"vitals_panel (grey)": _shader(load("res://src/client/ui/hud/vitals_panel.gd").GREY_SHADER),
	}
	glint.free()
	logo.free()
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


## Takes the programs written since the last call as those of the shader `name` (a long one may be built only as the
## next shaders are drawn).
func _name_programs(name: String) -> void:
	if _dump != "":
		for f in DirAccess.get_files_at(_dump):
			if not _programs.has(f):
				_programs[f] = name


## The shaders whose programs break the rules of Vulkan (spirv-val), with what is wrong in the words of the first. Godot
## does not look and Mesa draws such a one as it was meant, but a phone's driver may do anything with it: the ground's
## was one from v0.6.1696 on, when it flickered on an Adreno 840, and no picture made here showed it.
func _unlawful() -> Dictionary:
	# Mesa writes a program anew for each pipeline built of it, the last of them beside the frames: one looked at in the
	# middle of that is an empty file, which is against the rules too ("Invalid SPIR-V magic number"). A second later it
	# is whole again, and one that is wrong is wrong still.
	var told := _look_over(_programs.keys())
	await create_timer(AGAIN).timeout
	told = _look_over(told.keys())
	var wrong := {}
	for f: String in told:
		if not wrong.has(_programs[f]):
			wrong[_programs[f]] = "%s: %s" % [f, told[f]]
	return wrong


## Those of the programs `files` spirv-val finds a fault in → its first words about it.
func _look_over(files: Array) -> Dictionary:
	var told: Array[String] = []
	told.resize(files.size())
	var look := func(i: int) -> void:
		var out := []
		if OS.execute("spirv-val", ["--target-env", "vulkan1.1", _dump.path_join(files[i])], out, true) != 0:
			told[i] = String(out[0]).strip_edges().get_slice("\n", 0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(look, files.size(), -1, true))
	var wrong := {}
	for i in files.size():
		if told[i] != "":
			wrong[files[i]] = told[i]
	return wrong


## Draws plants with grass.gdshader so that the edges of their cards run through the very middles of pixels, as a gust
## leaves them (its tips lean by a pixel and a half): there the place in the picture comes out a hair outside it. A
## texel taken from there is another plant's or one of the looks under the plants (PixelTextures.build_plants), which
## drew black and violet dots over every meadow (v0.6.1700) with every check green. What is wrong with the picture, or
## "".
func _plants() -> String:
	var card := Vector2i(PixelTextures.PLANT_W, PixelTextures.PLANT_H)
	# The plants' texture in three rows, painted to tell where a texel is from: the plants drawn green, those beside
	# them red, the looks under them all blue, with no plant folding, swaying or lying down by them.
	var sheet := Image.create_empty(card.x * PixelTextures.PLANT_ROW, (card.y + 1) * 3, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.BLUE)
	for v in PixelTextures.PLANT_ROW * 3:
		var at := PixelTextures.plant_at(v)
		sheet.fill_rect(Rect2i(at, card), Color.GREEN if v % 2 == 0 else Color.RED)
		sheet.set_pixelv(at + Vector2i(0, card.y), Color(0.0, 0.0, 1.0, 0.5))
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR.path_join("grass.gdshader"))
	mat.set_shader_parameter("plant_texture", ImageTexture.create_from_image(sheet))
	var plants := Foliage.multimesh(Foliage.plant_mesh(Foliage.PLANT_W, Foliage.PLANT_H), mat, false, true)
	plants.multimesh.instance_count = CARDS.x * CARDS.y
	plants.extra_cull_margin = 16384.0
	# Over the sea, under which the shader darkens them.
	var ground := 32.0
	for i in plants.multimesh.instance_count:
		var corner := Vector2(Vector2i(i % CARDS.x, i / CARDS.x) * CARD_ROOM) + Vector2.ONE * (4.5 + CARD_OFF[i % 3])
		var foot := (corner + Vector2(card.x * 0.5, card.y)) / PixelView.PIXELS_PER_UNIT
		plants.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(foot.x, ground, foot.y + ground)))
		plants.multimesh.set_instance_custom_data(i, Color(Grass.CUSTOM + i * 2, 1.0, 0.0, 0.0))
	var view := SubViewport.new()
	view.size = CARDS * CARD_ROOM
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = PixelView.camera_size(view.size.y)
	camera.transform = PixelView.camera_transform(Vector2(view.size) / 2.0 / PixelView.PIXELS_PER_UNIT)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	view.add_child(camera)
	camera.current = true
	view.add_child(plants)
	for i in FRAMES:
		await process_frame
	var img := view.get_texture().get_image()
	view.queue_free()
	await process_frame
	var drawn := 0
	var edge := 0
	var stray := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			drawn += 1
			# The row of pixels the top edges run through, or, where a renderer leaves it out, the bottom ones.
			var row := y % CARD_ROOM.y - 4
			if row == 0 or row == card.y:
				edge += 1
			if c.g < 0.2 or c.r > 0.1 or c.b > 0.1:
				stray += 1
	print("plants: %d pixels drawn, %d of them on the edges of the cards, %d astray" % [drawn, edge, stray])
	if edge == 0:
		return "no plant's card has a pixel on its edge: this run sees no fault there"
	return "%d of %d pixels of the plants show texels outside their own pictures" % [stray, drawn] if stray > 0 else ""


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
