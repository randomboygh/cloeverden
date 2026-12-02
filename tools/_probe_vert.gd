extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Water := preload("res://src/client/world/water_mesher.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var cx := int(args[0])
	var cz := int(args[1])
	var r := 6
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(int(args[2]) if args.size() > 2 else 826736555, 48, opts)
	var k0 := Vector2i(floori((cx - r) / 16.0) - 1, floori((cz - r) / 16.0) - 1)
	var k1 := Vector2i(floori((cx + r) / 16.0) + 2, floori((cz + r) / 16.0) + 2)
	gen.generate_area(k0, k1)
	var w: WorldData = gen.world
	var cells := {}
	var points := {}
	var ys := {}
	for z in range(cz - r, cz + r + 1):
		for x in range(cx - r, cx + r + 1):
			for y in range(5, 60):
				if not Water.bank_cell(w, x, y, z, cells).is_empty():
					ys[y] = ys.get(y, 0) + 1
	print("bank levels ", ys)
	for y: int in ys:
		print("level ", y)
		for z in range(cz - r, cz + r + 1):
			var line := "%5d " % z
			for x in range(cx - r, cx + r + 1):
				var b := Water.bank_cell(w, x, y, z, cells)
				line += "  B  " if not b.is_empty() else "  .  "
			print(line)
		print("E / reach / over / way")
		for z in range(cz - r, cz + r + 2):
			var line := "%5d " % z
			for x in range(cx - r, cx + r + 2):
				var p := Water.bank_point(w, y, float(x), float(z), cells, points)
				line += "%5.2f/%4.2f/%3.1f/(%4.1f,%4.1f) " % [p[0], p[3], p[4], p[1], p[2]]
			print(line)
	quit()
