extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
func _initialize() -> void:
	var opts := {"biomes": 1, "cave_shape": 1, "caves": 0, "climate": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 1, "slopes": 1, "water": 1, "hillsides": 1, "edges": 1, "grounds": 1, "boulders": 1}
	var g := WorldGen.new(826736555, 48, opts, false)
	for what in ["forest", "taiga", "meadow", "stony_tundra", "alpine_meadow", "steppe", "rocky_desert"]:
		var p: Vector2i = g.find_place(what, Vector2i.ZERO)
		var lay: Dictionary = g.lay_out(p.x - 40, p.y - 40, 80, 80, 1)
		var cnt := 0
		var big := Vector2i(-99999, 0)
		var bigh := 0
		var bd := 1e9
		for j in lay.rock.size():
			if lay.rock[j] > 0:
				cnt += 1
				var c := Vector2i(p.x - 40 + j % 80, p.y - 40 + j / 80)
				var d := (c - p).length()
				if lay.rock[j] >= 2 and d < bd:
					bd = d
					big = c
					bigh = lay.rock[j]
		print("%s place %s rock cols %d nearest big %s h%d d%.0f" % [what, p, cnt, big, bigh, bd])
	quit()
