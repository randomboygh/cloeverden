extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Mat := preload("res://src/shared/content/materials.gd")
func _initialize() -> void:
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": 1, "edges": 1, "grounds": 1, "boulders": 1}
	var g := WorldGen.new(826736555, 48, opts, false)
	g.generate_area(Vector2i(36, -36), Vector2i(39, -33))
	print("BOULDER mat ", Mat.BOULDER, " slope ", Mat.can_slope(Mat.BOULDER))
	for z in range(-552, -536):
		var row := ""
		for x in range(596, 616):
			var f := "."
			for y in 48:
				if g.world.get_cell(x, y, z) == Mat.BOULDER:
					f = "%x" % (g.world.slope_mask(x, y, z) if g.world.get_cell(x, y + 1, z) != Mat.BOULDER else 15)
			row += f
		print(row)
	quit()
