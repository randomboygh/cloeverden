extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var cx := int(args[0])
	var cz := int(args[1])
	var r := 10
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(int(args[2]) if args.size() > 2 else 826736555, 48, opts)
	var k0 := Vector2i(floori((cx - r) / 16.0) - 1, floori((cz - r) / 16.0) - 1)
	var k1 := Vector2i(floori((cx + r) / 16.0) + 2, floori((cz + r) / 16.0) + 2)
	gen.generate_area(k0, k1)
	var w: WorldData = gen.world
	print("sea ", w.sea_level)
	# per column: top level of ground (not air/water), water top level
	var header := "      "
	for x in range(cx - r, cx + r + 1):
		header += "%5d" % (x % 1000)
	print(header)
	for z in range(cz - r, cz + r + 1):
		var line := "%5d " % z
		for x in range(cx - r, cx + r + 1):
			var g := -1
			var wt := -1
			for y in range(40, 0, -1):
				var m := w.get_cell(x, y, z)
				if m == Mat.WATER and wt < 0:
					wt = y
				if m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and Mat.is_solid(m):
					g = y
					break
			var s := w.shape_now(x, g, z) & 15
			var d := w.shape_now(x, g - 1, z) & 15
			var code := "%d" % (g - w.sea_level)
			if wt >= 0:
				code = "w" + code
			code += ("%x" % s) if s != 0 else "."
			code += ("%x" % d) if d != 0 else "."
			line += "%5s" % code
		print(line)
	quit()
