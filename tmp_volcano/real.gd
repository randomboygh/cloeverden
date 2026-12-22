extends SceneTree
## What a real world's volcano holds: seed, cells round the crater.
const Mat := preload("res://src/shared/content/materials.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const LavaVents := preload("res://src/client/view/lava_vents.gd")
const CraterFires := preload("res://src/client/view/crater_fires.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var gen := WorldGen.new(int(args[0]), 48, {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "islands": 1})
	var at: Vector2i = gen.find_place(args[1] if args.size() > 1 else "crater", Vector2i.ZERO, 9000, 32)
	print("seed %s: place %s, %d ms" % [args[0], at, Time.get_ticks_msec() - t0])
	if at == Vector2i.ZERO:
		quit()
		return
	var n := int(args[2]) if args.size() > 2 else 48
	var from := Vector2i((at.x - n) >> WorldData.SHIFT, (at.y - n) >> WorldData.SHIFT)
	var to := Vector2i((at.x + n) >> WorldData.SHIFT, (at.y + n) >> WorldData.SHIFT) + Vector2i.ONE
	gen.generate_area(from, to)
	var w: WorldData = gen.world
	var mats := {}
	var finds := {}
	var pools := {}
	var most := Vector2i.ZERO
	for z in range(from.y << WorldData.SHIFT, to.y << WorldData.SHIFT):
		for x in range(from.x << WorldData.SHIFT, to.x << WorldData.SHIFT):
			var y := w.roof_level(x, z)
			var m := w.get_cell(x, y, z)
			var id: String = Mat.IDS[m]
			if w.get_cell(x, y + 1, z) == Mat.WATER:
				id = "water"
			mats[id] = mats.get(id, 0) + 1
			if Mat.shader_bits[m] & Mat.MOLTEN:
				var key := WorldData.chunk_key(x, z)
				if not pools.has(key):
					pools[key] = PackedVector3Array()
				pools[key].append(Vector3(x + 0.5, y + 1, z + 0.5) * 0.5)
			if Grass.deposit_ground(m) and w.get_cell(x, y + 1, z) == Mat.AIR:
				for p: String in Grass.plants_on(w, x, y, z):
					if not Plants.BY_ID[p].get("breaks_to", {}).is_empty():
						finds[p] = finds.get(p, 0) + 1
	print("  tops ", mats)
	print("  deposits ", finds, "  ", Time.get_ticks_msec() - t0, " ms")
	var v := LavaVents.new()
	for key: Vector2i in pools:
		var of := PackedByteArray()
		for p in pools[key]:
			of.append(Mat.index("resources:lava"))
		v.set_spots(key, pools[key], of)
	var view := PixelView.screen_plane(Vector3(at.x, 20, at.y) * 0.5)
	for c: Array in v._craters(view, w):
		var f := CraterFires.new()
		f._add_squares(c)
		var squares := f._squares.size()
		for s: Array in f._squares:
			f._look_at(s, w)
		print("  crater ", c, " squares ", squares, " fires ", f._found.size())
	quit()
