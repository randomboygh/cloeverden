extends "res://tools/shot.gd"
## The shot tool, and with each shot the same standing frame twice more: its colour before the grade and its depth
## (12 bits, a bit a channel, four passes, so no colour conversion can spoil them).

const Tack := preload("res://src/shared/game/beasts/tack.gd")

const CODE := "shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform int part = 0;
uniform float near_at = 0.0;
uniform float far_at = 1.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	float z = clamp((-v.z / v.w - near_at) / (far_at - near_at), 0.0, 1.0);
	int n = int(z * 65535.0 + 0.5);
	int b = part * 3;
	ALBEDO = vec3(float((n >> b) & 1), float((n >> (b + 1)) & 1), float((n >> (b + 2)) & 1));
	ALPHA = 1.0;
}"


## How many frames are drawn before a picture is taken: a software renderer takes a second or two over each, so all
## those a scene settles in go by undrawn.
const DRAWN := 8

## Frames gone by since nothing of the land round the view is left to build.
var _still := 0


func _initialize() -> void:
	super()
	RenderingServer.render_loop_enabled = false


## Drawing begins again in time for the picture (Shot._take_pictures waits 30 frames once the land is built).
func _wake() -> void:
	_still = _still + 1 if main.chunks.left_to_build() == 0 else 0
	if _still >= 30 - DRAWN:
		RenderingServer.render_loop_enabled = true


## The one filmed does not burn or drown: a death's screen would stand over this shot and the next ones.
func _set_view(shot_name: String, shot: Dictionary) -> void:
	main.host.player.vitals.harm = false
	super(shot_name, shot)


## `pool`: the spot in a cave found by the shot tool is changed for the bank of the widest water of that cave.
func _go_to_place(shot: Dictionary) -> void:
	super(shot)
	if not shot.get("pool", false):
		return
	var w = main.world
	var from := Vector3i((main.player.position / CELL).floor())
	# The cells of open water under the earth, by squares of four cells and levels.
	var open := {}
	for z in range(from.z - 60, from.z + 61):
		for x in range(from.x - 60, from.x + 61):
			for y in range(2, w.surface_y(x, z) - 5):
				if w.get_cell(x, y, z) == Mat.WATER and w.get_cell(x, y + 1, z) == Mat.AIR:
					var key := Vector3i(x >> 2, y, z >> 2)
					open[key] = open.get(key, 0) + 1
	# The widest of them with a bank to stand on, best beside the middle of the water.
	var most := -INF
	for key: Vector3i in open:
		var n := 0
		for dz in range(-2, 2):
			for dx in range(-2, 3):
				n += open.get(key + Vector3i(dx, 0, dz), 0)
		if n < 40 or n < most:
			continue
		var bank := _bank_by(w, key.x * 4 + 2, key.y, key.z * 4 + 2)
		var score := n - 8.0 * Vector2(bank.x - key.x * 4 - 2, bank.z - key.z * 4 - 2).length()
		if bank != Vector3i.ZERO and score > most:
			most = score
			main.player.position = (Vector3(bank) + Vector3(0.5, 0.0, 0.5)) * CELL
			print("pool of %d cells at %s, its bank %s" % [n, key * Vector3i(4, 1, 4), bank])


## The nearest cell to stand on by the water at x, y, z, north of it for choice (the water lies before the one filmed).
func _bank_by(w, x: int, y: int, z: int) -> Vector3i:
	var best := Vector3i.ZERO
	var near := INF
	for dz in range(-9, 7):
		for dx in range(-9, 10):
			for dy in range(0, 4):
				var far := Vector2(dx, dz * (1.0 if dz < 0 else 1.6)).length()
				if far < near and w.get_cell(x + dx, y + dy, z + dz) == Mat.AIR and w.get_cell(x + dx, y + dy + 1, z + dz) == Mat.AIR \
						and w.get_cell(x + dx, y + dy + 2, z + dz) == Mat.AIR and Mat.is_solid(w.get_cell(x + dx, y + dy - 1, z + dz)):
					near = far
					best = Vector3i(x + dx, y + dy, z + dz)
	return best


## All that is laid out before the picture goes by undrawn too.
func _settle(shot: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	await super(shot)


func _take_pictures(shot_name: String, shot: Dictionary) -> void:
	if shot.has("steed"):
		_mount(shot.steed)
	if shot.has("hall"):
		_stage_hall(shot.hall)
	if shot.has("moor"):
		# A vessel lies on the water: [what, cells east and south of the one filmed, how it is turned].
		var at: Vector3 = main.player.position + Vector3(shot.moor[1], 0.0, shot.moor[2]) * CELL
		at.y = main.session.wildlife.water_top(at.x, at.z)
		main.session.actions.vessels.launch(shot.moor[0], at, shot.moor[3], 0)
	# No sign over a beast (what it wants, how far it trusts).
	main.props.yard_marks._look_at = INF
	main.props.yard_marks.marks.clear()
	_still = 0
	process_frame.connect(_wake)
	await super(shot_name, shot)
	process_frame.disconnect(_wake)
	if shot.has("hall"):
		# The lamps set down are lit with the next flicker, which a still picture holds back.
		main.effects.flicker_clock = 1.0
	if shot.get("beasts_held", false):
		_hold_beasts(shot.beasts)
	if shot.has("strides"):
		# Caught walking: `strides` [east, south] is the way.
		var walker := Walker.new(main)
		walker.way = Vector2(shot.strides[0], shot.strides[1]).normalized()
		main.bot = walker
		RenderingServer.render_loop_enabled = false
		for i in 10:
			await process_frame
		RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	if shot.has("wedge"):
		# The flock of the shot itself is far gone by now. In focus, however high it is (Creatures._focus).
		var sky = main.creatures.sky
		main.creatures.sky = null
		await _fly_over(shot)
		main.creatures.sky = sky
	main.hud.visible = false
	Engine.time_scale = 0.0
	paused = true
	if shot.get("beasts_held", false):
		# A beast is drawn looking the way it moved last, and these were moved.
		for look in main.creatures._shown:
			look.sprite.scale.x = -signf(look.animal.pos.x - main.player.position.x)
	if shot.get("whole_crowns", false):
		# No crown gives way over the one filmed (see_through of common.gdshaderinc).
		RenderingServer.global_shader_parameter_set("player_pos", Vector3(0.0, -1000.0, 0.0))
	for i in 3:
		await process_frame
	await _pair(shot_name)
	if shot.has("hero"):
		var names := []
		for g: Array in main.render_toggles.groups():
			names.append(g[0])
			for h: String in shot.hero:
				if String(g[0]).begins_with(h):
					main.render_toggles.set_hidden(g[0], true)
		print("GROUPS ", ", ".join(names.filter(func(n: String) -> bool: return not n.begins_with("shader") and not n.begins_with("screen"))))
		for i in 4:
			await process_frame
		await _pair(shot_name + "-back")
	paused = false
	main.bot = null
	Engine.time_scale = 1.0
	main.hud.visible = true
	main.render_toggles.show_all()
	await process_frame
	RenderingServer.render_loop_enabled = false


## The hall of a cave with its beasts, all standing still: `hall` {"beasts": [kind, cells east and south, state, how many cells
## up it flies], "lamps": [cells east and south], "lamp": the item, "home": [the item, cells east and south]}.
func _stage_hall(hall: Dictionary) -> void:
	var life = main.session.wildlife
	var from: Vector3 = main.player.position
	main.session._wild = false
	for a in life.animals.duplicate():
		life._remove(a)
	var floor_at := func(x: float, z: float) -> float:
		life._hall_y = from.y
		var y: float = life._hall_level(floori(from.x / CELL + x), floori(from.z / CELL + z), floori(from.y / CELL + 0.1)) * CELL
		life._hall_y = INF
		return y
	for l: Array in hall.get("lamps", []):
		var y: float = floor_at.call(l[0], l[1])
		var c := Vector3i(floori(from.x / CELL + l[0]), floori(y / CELL + 0.1), floori(from.z / CELL + l[1]))
		if c.y > 0 and life.placed.light_at(c).is_empty():
			life.placed.put_light(hall.get("lamp", "tools:lantern"), c)
		else:
			print("no place for the lamp ", l)
	if hall.has("home"):
		var c := Vector3i(floori(from.x / CELL) + int(hall.home[1]), floori(from.y / CELL + 0.1), floori(from.z / CELL) + int(hall.home[2]))
		life.lay_home(hall.home[0], c).turn = 0
	for b: Array in hall.beasts:
		var up: float = b[4] if b.size() > 4 else 0.0
		var one = life._add(b[0], from + Vector3(b[1], 0.0, b[2]) * CELL, 0)
		one.pos.y = floor_at.call(b[1], b[2]) + up * CELL
		one.target = one.pos
		one.state = b[3]
		one.flying = up > 0.0
		one.think = 1000.0
		one.facing = -signf(b[1]) if b[1] != 0 else 1.0


## The one filmed rides: `steed` [kind, breed, the saddle].
func _mount(steed: Array) -> void:
	var who = main.session.players[0]
	var one = main.session.wildlife._add(steed[0], who.position, steed[1])
	one.owner = main.session.actions.owner_id(who)
	one.think = 100000.0
	Tack.put_on(one, Inventory.stack(steed[2], 1))
	if not main.session.riding.mount(who, one):
		printerr("nobody rides ", steed[0])


## The beasts have been about their life since they were put there: put back where the shot has them, stirring no more.
func _hold_beasts(beasts: Array) -> void:
	main.session._wild = false
	var life = main.session.wildlife
	var free: Array = life.animals.duplicate()
	for i in range(beasts.size() - 1, -1, -1):
		var b: Array = beasts[i]
		while not free.is_empty() and free[-1].kind != b[0]:
			free.pop_back()
		if free.is_empty():
			return
		var one = free.pop_back()
		var at: Vector3 = main.player.position + Vector3(b[1], 0.0, b[2]) * CELL
		one.pos = Vector3(at.x, life.ground(at.x, at.z), at.z)
		one.vel = Vector2.ZERO
		one.moving = false
		one.state = b[3]


func _pair(shot_name: String) -> void:
	var vp: SubViewport = main.view.viewport
	root.get_texture().get_image().save_png(out_dir.path_join(shot_name + "-shown.png"))
	vp.get_texture().get_image().save_png(out_dir.path_join(shot_name + "-raw.png"))
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	quad.mesh = mesh
	quad.extra_cull_margin = 16000.0
	quad.ignore_occlusion_culling = true
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CODE
	mat.render_priority = 127
	quad.material_override = mat
	quad.process_mode = Node.PROCESS_MODE_ALWAYS
	main.view.camera.add_child(quad)
	quad.position = Vector3(0, 0, -main.view.camera.near - 1.0)
	mat.set_shader_parameter("near_at", main.view.camera.near)
	mat.set_shader_parameter("far_at", main.view.camera.far)
	# The depth is the same without the shadows, which are most of a frame's time in a software renderer.
	var lamps := root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	for l: Light3D in lamps:
		l.shadow_enabled = false
	var parts: Array[Image] = []
	for part in 6:
		mat.set_shader_parameter("part", part)
		for i in 2:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		parts.append(img)
	for l: Light3D in lamps:
		l.shadow_enabled = true
	var w := parts[0].get_width()
	var h := parts[0].get_height()
	# Bits put together: high byte in red, low byte in green.
	var bytes := PackedByteArray()
	bytes.resize(w * h * 3)
	var data: Array[PackedByteArray] = []
	for p in parts:
		data.append(p.get_data())
	for i in w * h:
		var n := 0
		for part in 6:
			for c in 3:
				if data[part][i * 3 + c] > 127:
					n |= 1 << (part * 3 + c)
		bytes[i * 3] = (n >> 8) & 255
		bytes[i * 3 + 1] = n & 255
	Image.create_from_data(w, h, false, Image.FORMAT_RGB8, bytes).save_png(out_dir.path_join(shot_name + "-depth.png"))
	print("DEPTH %s viewport %dx%d at %s scale %s near %s far %s size %s" % [shot_name, w, h, main.view.container.global_position,
			main.view.view_scale, main.view.camera.near, main.view.camera.far, main.view.camera.size])
	quad.queue_free()
	await process_frame
