extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Water := preload("res://src/client/world/water_mesher.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var cx := int(args[0])
	var cz := int(args[1])
	var y := int(args[2])
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(826736555, 48, opts)
	gen.generate_area(Vector2i(floori(cx / 16.0) - 2, floori(cz / 16.0) - 2), Vector2i(floori(cx / 16.0) + 2, floori(cz / 16.0) + 2))
	var w: WorldData = gen.world
	var cells := {}
	for c in args.slice(3):
		var xz := c.split(",")
		var x := int(xz[0])
		var z := int(xz[1])
		var p := w.surface_patch(x, y, z)
		print("cell ", x, ",", z, " shape ", w.shape_now(x, y, z) & 15, " below ", w.shape_now(x, y - 1, z) & 15, " patch ", p)
		var b := Water.bank_cell(w, x, y, z, cells)
		if b.is_empty():
			print("  not a bank")
			continue
		var segs: PackedVector2Array = b[0]
		var ways: PackedVector2Array = b[1]
		print("  reach ", b[2], " over ", b[3])
		for k in ways.size():
			print("  seg ", segs[2 * k] - Vector2(x, z), " -> ", segs[2 * k + 1] - Vector2(x, z), " way ", ways[k])
	quit()
