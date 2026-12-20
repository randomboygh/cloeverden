extends "res://tools/shot.gd"
## Local only: the voxel man (model PNG in MAN_PNG) set beside the player, turned round;
## env SQUASH < 1 shortens its depth on screen (the mesh's world z scaled after the turn).

const VoxelModel := preload("res://src/client/view/voxel_model.gd")
const MAN_PNG := "/tmp/voxel_man/man.png"
const STEPS := 32
const MORE := {"man": {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "hide": ["chunks: grass"],
		"settings": {"pixel_scale": 4}}}


func _initialize() -> void:
	extra = MORE
	super._initialize()


func _take_pictures(shot_name: String, _shot: Dictionary) -> void:
	var squash := float(OS.get_environment("SQUASH")) if OS.has_environment("SQUASH") else 1.0
	var model = VoxelModel.from_image(Image.load_from_file(MAN_PNG), true)
	var arrays: Array = (model.build_mesh() as ArrayMesh).surface_get_arrays(0)
	var node := MeshInstance3D.new()
	node.material_override = main.world_mat
	node.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	main.world_root.add_child(node)
	var p: Vector3 = main.player.position
	var cx := floori(p.x / CELL) - 3
	var cz := floori(p.z / CELL)
	node.position = Vector3((cx + 0.5) * CELL, main.world.surface_y(cx, cz) * CELL, (cz + 0.5) * CELL)
	for i in STEPS:
		var b := Basis.from_scale(Vector3(1, 1, squash)) * Basis(Vector3.UP, TAU * i / STEPS) * Basis.from_scale(Vector3.ONE / 16.0)
		var a := arrays.duplicate()
		var v := PackedVector3Array()
		for q: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			v.append(b * q)
		var n := PackedVector3Array()
		for q: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			n.append((Basis(Vector3.UP, TAU * i / STEPS) * q).normalized())
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		node.mesh = mesh
		for k in (60 if i == 0 else 4):
			await process_frame
		root.get_texture().get_image().save_png(out_dir.path_join("%s-%02d.png" % [shot_name, i]))
