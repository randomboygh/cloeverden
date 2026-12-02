extends SceneTree
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const Currents := preload("res://src/shared/world/currents.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")

func _init() -> void:
	var bad := 0
	var total := 0
	for seed in [12345, 777, 4242, 99, 31337]:
		var gen := WorldGen.new(seed)
		var flows := Currents.new(gen)
		flows.budget_us = 1 << 30
		var near := Vector2i.ZERO
		for k in 6:
			var f: Vector2i = gen.find_place("waterfall", near, 3000, 16)
			if f == near and k > 0:
				break
			near = f + Vector2i(300, 170 * (k + 1))
			# columns round the fall
			var lay: Dictionary = gen.lay_out(f.x - 6, f.y - 6, 13, 13)
			for j in 169:
				if lay.falls[j] != 2 or lay.feature[j] != LandLayout.RIVER:
					continue
				var x: int = f.x - 6 + j % 13
				var z: int = f.y - 6 + j / 13
				var v := flows.at(x, z)
				if v == Vector2.ZERO:
					continue
				var d := v.normalized() * 6.0
				var a := gen.lay_out(floori(x + 0.5 + d.x), floori(z + 0.5 + d.y), 1, 1)
				var b := gen.lay_out(floori(x + 0.5 - d.x), floori(z + 0.5 - d.y), 1, 1)
				if a.water[0] < 0 or b.water[0] < 0 or a.water[0] == b.water[0]:
					continue
				total += 1
				if a.water[0] > b.water[0]:
					bad += 1
					var r: Dictionary = gen.lay_out(x - 1, z, 3, 1)
					var c: Dictionary = gen.lay_out(x, z - 1, 1, 3)
					print("up at ", seed, " ", Vector2i(x, z), " ", a.water[0], " > ", b.water[0], " here ", lay.water[j], " climb ", r.climb, c.climb, " v ", v)
	print("UPHILL ", bad, " of ", total)
	quit()
