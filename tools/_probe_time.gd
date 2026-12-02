extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mesher := preload("res://src/client/world/chunk_mesher.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var cx := int(args[0])
	var cz := int(args[1])
	var seed := int(args[2])
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(seed, 48, opts)
	var k0 := Vector2i(floori(cx / 16.0) - 3, floori(cz / 16.0) - 3)
	gen.generate_area(k0, k0 + Vector2i(7, 7))
	var w: WorldData = gen.world
	var total := 0
	var verts := 0
	for rep in 3:
		total = 0
		verts = 0
		for kz in range(-2, 3):
			for kx in range(-2, 3):
				var x0 := (floori(cx / 16.0) + kx) * 16
				var z0 := (floori(cz / 16.0) + kz) * 16
				var t := Time.get_ticks_usec()
				var out := Mesher.build_chunk(w, x0, z0, 16)
				total += Time.get_ticks_usec() - t
				for m in out:
					if m is ArrayMesh and m.get_surface_count() > 0:
						verts += m.surface_get_array_len(0)
	print("mesh 25 chunks: ", total / 1000.0, " ms, verts ", verts)
	var Wm = load("res://src/client/world/water_mesher.gd")
	print("cells ", Wm.n_cell, " ", Wm.t_cell / 1000.0, " ms; points ", Wm.n_point, " ", Wm.t_point / 1000.0, " ms")
	quit()
