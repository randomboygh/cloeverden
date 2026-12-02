extends SceneTree
const DIFF := 1
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")

func _init() -> void:
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1,
		"relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1}
	var gen := WorldGen.new(403722506, 48, opts)
	print("sea ", gen.sea, " spawn ", gen.spawn if "spawn" in gen else "")
	# scan for river cells with a diagonal bank one level over the water
	var found := 0
	for by in range(-12, 12):
		for bx in range(-12, 12):
			var x0 := bx * 64
			var z0 := by * 64
			var lay: Dictionary = gen.lay_out(x0, z0, 64, 64)
			var n := 0
			var lv := -1
			for j in 64 * 64:
				if lay.feature[j] == LandLayout.RIVER and lay.water[j] >= gen.sea:
					var lx := j % 64
					var lz := j / 64
					if lx < 1 or lz < 1 or lx > 62 or lz > 62:
						continue
					# diagonal step: land at h == water+1 on two sides of a corner
					var w: int = lay.water[j]
					var e: int = lay.heights[j + 1]
					var s: int = lay.heights[j + 64]
					var wv: int = lay.water[j + 1]
					if wv < 0 and lay.water[j + 64] < 0 and e - w == DIFF and s - w == DIFF:
						n += 1
						lv = w
						if n == 6: print("cell ", Vector2i(x0 + lx, z0 + lz))
			if n > 0 and found < 30:
				found += 1
				print("block ", Vector2i(x0 + 32, z0 + 32), " n ", n, " level ", lv, " above sea ", lv - gen.sea)
	quit()
