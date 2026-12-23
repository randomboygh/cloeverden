extends SceneTree
## Draws one 3D shader of shaders/ on a box under two suns that cast shadows, as the game has on Android, so that the driver
## must compile it. Run by tools/shader_registers.py, which reads what the driver says of it:
##
##     godot … --script res://tools/shader_registers.gd -- <shader>[:DEFINE …]
##
## With defines it is the copy of the shader the game makes of them in a script (tree_volume:TUBES).


func _initialize() -> void:
	_run()


func _run() -> void:
	var asked := OS.get_cmdline_user_args()[0]
	var parts := asked.split(":")
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	camera.transform = Transform3D(Basis.IDENTITY.rotated(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, 10.0, 0.0))
	camera.environment = Environment.new()
	view.add_child(camera)
	camera.current = true
	for i in 2:
		var sun := DirectionalLight3D.new()
		sun.shadow_enabled = true
		sun.rotation = Vector3(-1.0, 0.3, 0.0)
		view.add_child(sun)
	var shader: Shader = load("res://shaders/%s.gdshader" % parts[0])
	if parts.size() > 1:
		var defines := "shader_type spatial;"
		for i in range(1, parts.size()):
			defines += "\n#define " + parts[i]
		var copy := Shader.new()
		copy.code = shader.code.replace("shader_type spatial;", defines)
		shader = copy
	var material := ShaderMaterial.new()
	material.shader = shader
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = material
	box.extra_cull_margin = 16384.0
	view.add_child(box)
	for i in 40:
		await process_frame
	print("drawn: ", asked)
	quit()
