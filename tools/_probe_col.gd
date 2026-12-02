extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var cx := int(args[0])
	var cz := int(args[1])
	var r := 6
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(826736555, 48, opts)
	var k0 := Vector2i(floori((cx - r) / 16.0) - 1, floori((cz - r) / 16.0) - 1)
	var k1 := Vector2i(floori((cx + r) / 16.0) + 2, floori((cz + r) / 16.0) + 2)
	gen.generate_area(k0, k1)
	var w: WorldData = gen.world
	for y in range(24, 16, -1):
		var line := "y%2d  " % y
		for x in range(cx - r, cx + r + 1):
			var m: int = w.get_cell(x, y, cz)
			var s: int = w.shape_now(x, y, cz)
			var ch := "."
			if m == Mat.WATER:
				ch = "~"
			elif m == Mat.AIR:
				ch = " "
			else:
				ch = "#"
			line += "%s%-3s " % [ch, ("%x" % s) if s != 0 else ""]
		print(line)
	quit()
