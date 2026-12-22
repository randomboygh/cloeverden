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
	_build_all()


func _build_all() -> void:
	main.chunks.build_around()
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	_build_all()
	if shot.get("fires", false):
		_sulfur_fires()
	for i in 20:
		await process_frame
	_blue_flames()
	for i in 20:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await super(shot_name, shot)
	RenderingServer.render_loop_enabled = false


## The cold lights' motes made flames of burning sulphur.
func _blue_flames() -> void:
	for p: Node in root.find_children("*", "CPUParticles3D", true, false):
		if p.has_meta(&"cold") and p.get_meta(&"cold") is Array:
			_blue(p)


func _blue(p: CPUParticles3D) -> void:
	p.amount = 10
	p.lifetime = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.03
	p.spread = 15.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.0, 0.4, 0.0)
	p.color_ramp = main.effects._ramp([Color("e4f4ff"), Color("58a0ff"), Color(0.14, 0.28, 0.95, 0.0)])


## Blue fires over the ash round the crater, as sulphur burns there by night.
func _sulfur_fires() -> void:
	var w = main.world
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	for z in range(56, 76):
		for x in range(192, 219):
			var h: int = w.surface_y(x, z)
			if h < 2 or w.get_cell(x, h - 1, z) != MatV.index("resources:ash") or rng.randf() > 0.085:
				continue
			n += 1
			var f: CPUParticles3D = main.effects.torch_flame()
			f.position = (Vector3(x, h, z) + Vector3(rng.randf(), 0.1, rng.randf())) * CELL
			(main.world_root as Node).add_child(f)
			_blue(f)
			f.amount = 46
			f.lifetime = 0.55
			f.emission_sphere_radius = 0.17
			f.initial_velocity_min = 0.5
			f.initial_velocity_max = 1.5
			f.emitting = true
			if n % 2 == 0:
				var l := OmniLight3D.new()
				l.position = f.position + Vector3(0.0, 0.4, 0.0)
				l.light_color = Color("4f86ff")
				l.omni_range = 2.2
				l.light_energy = 1.3
				main.world_root.add_child(l)
	print("fires ", n)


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


## Two plots of the same crops sown the same day: plain on the west, fed with ash on the east.
func _beds(w, feet: Vector3i) -> void:
	# The crumbs are the first fertiliser's: the ash's here.
	ItemsV.get_item("plants:compost")["fertilises"] = 0.0
	var h: int = w.surface_y(feet.x, feet.z)
	var bed := MatV.index("core:bed_wet") if MatV.index("core:bed_wet") >= 0 else MatV.BED_WET
	for z in range(feet.z - 9, feet.z + 3):
		for x in range(feet.x - 12, feet.x + 13):
			for y in range(maxi(h - 4, 0), h + 8):
				_put(w, x, y, z, MatV.DIRT if y < h else MatV.AIR)
				w.set_natural(x, y, z, true)
			if w.trees.has(Vector2i(x, z)):
				w.remove_tree(x, z)
	var crops := ["plants:sown_wheat", "plants:cabbage", "plants:carrot"]
	var known := []
	for c: Dictionary in Plants.CUSTOM:
		if c.kind == Plants.KINDS.CROP:
			known.append(c.id)
	print("crops ", known)
	crops = ["plants:" + ("wheat" if "plants:wheat" in known else "cabbage"), "plants:cabbage", "plants:carrot"]
	for side in 2:
		for dz in 6:
			var c: Dictionary = Plants.BY_ID[crops[dz / 2]]
			for dx in 6:
				var cell := Vector3i(feet.x + dx + (2 if side == 1 else -7), h - 1, feet.z - 8 + dz)
				w.set_cell(cell.x, cell.y, cell.z, bed)
				var part := 1.05 if side == 1 else 0.62
				if dz == 5:
					# Just sown: the dust lies open.
					part = 0.01
				var record := [c.id, float(c.grow_days) * part, 1.0e9]
				if side == 1:
					record.append_array(["", 50.0, 1.5])
				w.set_field(cell, record)
	for z in range(feet.z - 16, feet.z + 16, 8):
		for x in range(feet.x - 16, feet.x + 24, 8):
			main.chunks.on_cell_changed(Vector3i(x, h, z))
