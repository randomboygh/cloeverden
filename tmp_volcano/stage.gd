extends "res://tools/shot.gd"
## The mock-up pictures of the volcano's things: quick stops in the test world (the names begin with ground-).

const MatV := preload("res://src/shared/content/materials.gd")
const ItemsV := preload("res://src/shared/content/items.gd")

const BASE := {"time": 0.42, "season": 1, "weather": "clear", "hud": false, "xray": false, "settings": {"pixel_scale": 3}}

var stops := {
	"ground-obsidian": {"at": [203, 77], "turn": 0, "stage": "shards", "settings": {"pixel_scale": 4}, "hands": {"tool": "tools:obsidian_sword", "other": "tools:obsidian_knife", "facing": "s", "stay": true}},
	"ground-tower": {"at": [205, 104], "turn": 0, "stage": "towers", "hide": ["chunks: grass"]},
	"ground-tower-turn": {"at": [205, 104], "turn": 1, "stage": "towers", "hide": ["chunks: grass"]},
	"ground-ash": {"at": [205, 104], "turn": 0, "stage": "beds", "settings": {"pixel_scale": 4}},
	"ground-sulfur": {"at": [209, 89], "turn": 0, "stage": "none", "settings": {"pixel_scale": 4}},
	"ground-sulfur-night": {"at": [209, 89], "turn": 0, "stage": "none", "time": 0.0, "moon": 0.0, "settings": {"pixel_scale": 4}, "hands": {"tool": "tools:sulfur_torch", "other": "resources:sulfur", "facing": "s", "stay": true}},
	"ground-crater-night": {"at": [201, 71], "turn": 0, "stage": "none", "time": 0.0, "moon": 0.0, "settings": {"pixel_scale": 4}, "fires": true},
	"ground-lights": {"at": [205, 104], "turn": 0, "stage": "lights", "time": 0.0, "moon": 0.0, "settings": {"pixel_scale": 4}, "lamps": true, "hands": {"tool": "tools:sulfur_lantern", "other": "tools:sulfur_torch", "facing": "s", "stay": true}},
	"ground-lights-day": {"at": [205, 104], "turn": 0, "stage": "lights", "settings": {"pixel_scale": 4}, "lamps": true, "hands": {"tool": "tools:sulfur_torch", "facing": "s", "stay": true}},
	"ground-crater-dusk": {"at": [201, 71], "turn": 0, "stage": "none", "time": 0.79, "moon": 0.0, "settings": {"pixel_scale": 4}},
	"ground-crater-far": {"at": [205, 78], "turn": 0, "stage": "none", "time": 0.0, "moon": 0.0, "settings": {"pixel_scale": 3}},
	"ground-pumice": {"at": [201, 71], "turn": 0, "stage": "none", "settings": {"pixel_scale": 4}},
	"ground-mirror": {"at": [150, 122], "turn": 0, "stage": "mirror", "settings": {"pixel_scale": 4}},
}


func _initialize() -> void:
	extra = {}
	for k in stops:
		extra[k] = (BASE as Dictionary).merged(stops[k], true)
	super()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	super()


func _lay_out_ground(shot: Dictionary, spawn: Vector3) -> void:
	await super(shot, spawn)
	var w = main.world
	var feet := Vector3i((main.player.position / CELL).floor())
	match shot.get("stage", "none"):
		"shards":
			_print_relief(w, feet)
		"towers":
			_towers(w, feet)
			if shot.get("turn", 0) == 1:
				main.player.position = (Vector3(feet.x - 5, w.surface_y(feet.x - 5, feet.z + 1), feet.z + 1) + Vector3(0.5, 0.0, 0.5)) * CELL
		"beds":
			_beds(w, feet)
		"mirror":
			_mirrors(w)
		"lights":
			_lights(w, feet)
	_build_all()


func _build_all() -> void:
	main.chunks.build_around()
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	_build_all()
	for i in shot.get("wait", 40):
		await process_frame
	if shot.get("lamps", false):
		var plane: Vector2 = main.view.cam_target
		main.effects.pick_shadow_fires(plane)
		main.effects._light_lamps(plane, main.sky)
	print("most ", main.effects.crater_fires.glow.most, " warm ", main.effects.warm_lights(main.view.cam_target), " lamps ", main.effects.lamps.size(), " near ", main.effects._near_lamps(main.view.cam_target).map(func(r): return r.at), " cam ", main.view.cam_target)
	print("fires ", main.effects.crater_fires.spots.size(), " places ", main.effects.vents.places, " rims ", main.effects.vents.rims,
		" lights ", main.effects.crater_fires.glow.places, " night ", main.sky.daylight)
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await super(shot_name, shot)
	RenderingServer.render_loop_enabled = false


func _print_relief(w, feet: Vector3i) -> void:
	for z in range(60, 96, 2):
		var row := ""
		for x in range(195, 217, 3):
			var h: int = w.surface_y(x, z)
			row += "%d:%s " % [h, str(MatV.IDS[w.get_cell(x, h - 1, z)]).get_slice(":", 1).left(5)]
		print(z, "  ", row)


func _put(w, x: int, y: int, z: int, m: int) -> void:
	w.set_cell(x, y, z, m)


## Three small buildings side by side on level ground north of the player: a tower of cut stone, a tower of hewn
## basalt and a white house on basalt corners, a paved yard of the same block before each.
func _towers(w, feet: Vector3i) -> void:
	var h: int = w.surface_y(feet.x, feet.z)
	var stone := MatV.index("materials:cut_stone")
	var basalt := MatV.index("resources:cut_basalt")
	var white := MatV.index("materials:whitewash")
	var area := Rect2i(feet.x - 24, feet.z - 18, 48, 26)
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			w.remove_tree(x, z) if w.trees.has(Vector2i(x, z)) else null
			for y in range(maxi(h - 6, 0), h + 14):
				_put(w, x, y, z, MatV.DIRT if y < h - 1 else (MatV.GRASS if y == h - 1 else MatV.AIR))
				w.set_natural(x, y, z, true)
	for b: Vector3i in w.bushes.keys():
		if area.has_point(Vector2i(b.x, b.z)):
			w.remove_bush(b)
	_tower(w, Vector3i(feet.x - 14, h, feet.z - 6), stone, stone)
	_tower(w, Vector3i(feet.x - 3, h, feet.z - 6), basalt, basalt)
	_house(w, Vector3i(feet.x + 7, h, feet.z - 6), white, basalt)
	for z in range(area.position.y - 8, area.end.y + 8, 8):
		for x in range(area.position.x - 8, area.end.x + 8, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	main.roof.build(w)


## A tower 7 by 6 and 5 high with battlements, a doorway to the south and a yard 7 by 4 before it.
func _tower(w, at: Vector3i, wall: int, floor_m: int) -> void:
	for z in 6:
		for x in 7:
			var edge: bool = x == 0 or x == 6 or z == 0 or z == 5
			_put(w, at.x + x, at.y - 1, at.z + z, floor_m)
			for y in 5:
				if edge and not (z == 5 and x == 3 and y < 2):
					_put(w, at.x + x, at.y + y, at.z + z, wall)
			_put(w, at.x + x, at.y + 4, at.z + z, wall)
			if edge and (x + z) % 2 == 0:
				_put(w, at.x + x, at.y + 5, at.z + z, wall)
	for z in range(6, 10):
		for x in 7:
			_put(w, at.x + x, at.y - 1, at.z + z, floor_m)


## A white house 9 by 7 and 4 high with corners, a plinth, a flat roof's edge and a yard of `trim`.
func _house(w, at: Vector3i, wall: int, trim: int) -> void:
	for z in 6:
		for x in 9:
			var edge: bool = x == 0 or x == 8 or z == 0 or z == 5
			_put(w, at.x + x, at.y - 1, at.z + z, trim)
			for y in 5:
				if edge and not (z == 5 and x == 4 and y < 2):
					var corner: bool = (x == 0 or x == 8) and (z == 0 or z == 5)
					_put(w, at.x + x, at.y + y, at.z + z, trim if corner or y == 0 or y == 4 else wall)
			_put(w, at.x + x, at.y + 4, at.z + z, trim)
	for z in range(6, 10):
		for x in range(2, 7):
			_put(w, at.x + x, at.y - 1, at.z + z, trim)


## Lights set down in a row: a torch, a sulphur torch, a lantern, a sulphur lantern, an empty one of each.
func _lights(w, feet: Vector3i) -> void:
	var h: int = w.surface_y(feet.x, feet.z)
	for z in range(feet.z - 8, feet.z + 5):
		for x in range(feet.x - 12, feet.x + 13):
			if w.trees.has(Vector2i(x, z)):
				w.remove_tree(x, z)
			for y in range(maxi(h - 4, 0), h + 8):
				_put(w, x, y, z, MatV.DIRT if y < h - 1 else (MatV.GRASS if y == h - 1 else MatV.AIR))
				w.set_natural(x, y, z, true)
	for z in range(feet.z - 16, feet.z + 16, 8):
		for x in range(feet.x - 24, feet.x + 32, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
	var p = main.session.placed
	var i := 0
	for id: String in ["tools:torch", "tools:sulfur_torch", "tools:lantern", "tools:sulfur_lantern", "tools:lantern_empty", "tools:sulfur_lantern_empty"]:
		p.put_light(id, Vector3i(feet.x - 9 + i * 3 + (2 if i > 2 else 0), h, feet.z - 4), 0.0, 0, 0)
		i += 1


## The mirrors' room with the obsidian one in the middle, where the glass one hangs.
func _mirrors(w) -> void:
	main.player.position = places.mirror_room(w, main.player.position, 3.0)
	var p = main.session.placed
	for e: Dictionary in p.things.duplicate():
		if e.item == "tools:mirror_glass":
			var cell: Vector3i = e.cell
			p.take_away(e)
			if e.turn == 0:
				p.put("tools:mirror_obsidian", cell, {"turn": 0})
	# Aside of it, so the glass shows as it is.
	main.player.position += Vector3(2.0, 0.0, 0.0) * CELL


## Five plots of the same crops: plain, compost, ash, pumice, ash and pumice; from the south: bare, just sown, half grown, ripe.
func _beds(w, feet: Vector3i) -> void:
	var h: int = w.surface_y(feet.x, feet.z)
	var bed := MatV.index("core:bed_wet") if MatV.index("core:bed_wet") >= 0 else MatV.BED_WET
	for z in range(feet.z - 9, feet.z + 3):
		for x in range(feet.x - 16, feet.x + 17):
			for y in range(maxi(h - 4, 0), h + 8):
				_put(w, x, y, z, MatV.DIRT if y < h else MatV.AIR)
				w.set_natural(x, y, z, true)
			if w.trees.has(Vector2i(x, z)):
				w.remove_tree(x, z)
	var c: Dictionary = Plants.BY_ID["plants:carrot"]
	for plot in 5:
		for dz in 6:
			for dx in 4:
				var cell := Vector3i(feet.x - 14 + plot * 6 + dx, h - 1, feet.z - 8 + dz)
				w.set_cell(cell.x, cell.y, cell.z, bed)
				var part: float = [1.05, 1.05, 0.5, 0.5, 0.01, 0.0][dz]
				var record := [c.id if dz < 5 else "", float(c.grow_days) * part, 1.0e9]
				record.append_array([[], ["", 50.0, 1.5], ["", 50.0, 1.5, 0, 0.0, 0.0, 3], ["", 50.0, 1.0, 0, 0.0, 0.0, 0, 2.0], ["", 50.0, 1.5, 0, 0.0, 0.0, 2, 2.0]][plot])
				w.set_field(cell, record)
	for z in range(feet.z - 16, feet.z + 16, 8):
		for x in range(feet.x - 24, feet.x + 32, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
