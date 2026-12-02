extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Mat := preload("res://src/shared/content/materials.gd")
func _initialize() -> void:
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": 1, "edges": 1, "grounds": 1, "boulders": 1}
	var g := WorldGen.new(826736555, 48, opts, false)
	for what in ["forest", "taiga", "meadow", "stony_tundra", "alpine_meadow", "rocky_desert"]:
		var p: Vector2i = g.find_place(what, Vector2i.ZERO)
		var k := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
		g.generate_area(k - Vector2i(3, 3), k + Vector2i(3, 3))
		var found := []
		for z in range(p.y - 40, p.y + 40):
			for x in range(p.x - 40, p.x + 40):
				var hb := 0
				for y in 48:
					if g.world.get_cell(x, y, z) == Mat.BOULDER:
						hb += 1
				if hb < 2:
					continue
				var clear := true
				for dz in range(-6, 7):
					for dx in range(-5, 6):
						for y in 48:
							var m := g.world.get_cell(x + dx, y, z + dz)
							if m == Mat.LOG or m == Mat.LEAVES:
								clear = false
								break
						if not clear: break
					if not clear: break
				if clear:
					found.append(Vector2i(x, z))
		print(what, " ", p, " ", found.slice(0, 4))
	quit()
