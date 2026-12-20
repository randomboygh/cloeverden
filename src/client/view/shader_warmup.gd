extends RefCounted
## The first time a thing is drawn under lights it was not drawn under before (the
## torch at dusk, the shadow of the nearest fire), the renderer builds the shaders for
## it, and on a phone that stops the game for 100 ms or more (2026-10-24; under software
## GL the first night took 10 s). So a small view no one sees draws one of each kind of
## thing in the world under each mix of those lights, and the shaders are built before
## they are needed. Things that are not there yet at the start are drawn too: the
## particles (dust, rain, sparks) as one particle each, the lightning's material on a
## face, a label and a letter "z" over a figure, and a line and a polygon of the
## interface (the wind's arrow, the sound marks, the joystick), which the canvas builds
## its own shaders for.
##
## Ahead, behind the loading screen (step): every mix the settings may need, the fire's
## shadow too, each mix's kinds shown a few more a frame (1, then twice as many after each
## quick frame or one the browser built no program in, up to MOST, back to 1 after a slow one), so no frame builds them all: in a phone's
## browser the first mix, every kind at once, was one frame of 24 s (2026-12-04), with the
## loading screen's strip standing still. Each slow frame is noted with the kinds it showed
## and what the browser's WebGL spent building (GlWatch's totals), in `summary`. Since 2026-11-08 a light with a real
## shadow lights only the ground (PixelView.real_shadow), so the shadow's mixes build a
## few shaders more, not as many again as the day's: until then they were left to the
## game (dozens of stops of 150-1150 ms on a phone at dusk, or when a torch lit a cave).
## Later, in the game (update): a mix the settings asked for that was not built yet (the
## sun's shadow or the fires' switched), a kind at a time so each stop is short; one the settings
## no longer ask for is left (a setting tried and put back).
## The night's mixes (a fire's real shadow, the sun put out: night_mix) are left out ahead while the night is not near
## (night_near): fires cast and the sun goes out only at night, and in a phone's browser they were 6.5 of the 15 s left
## ahead (2026-12-16, the user's pick «А+Б»). The game builds them later (update): every frame while a menu or the
## settings are open, a kind every PACE ms while the player stands still or once the evening comes.
## The snowdrifts are left out while no snow lies or falls (drifts_held): none is drawn then, and
## their kind was some 13 of a phone browser's 98 programs, 2-3 s of its 25 s warm-up, built at
## every start in summer too (2026-12-15). The first snow builds them under each mix, a mix a step
## (update; the user's pick: a few stops at the first snow, a shorter start the rest of the year).

const Journal := preload("res://src/shared/log/journal.gd")
const MirrorShader := preload("res://shaders/sprite_mirror.gdshader")
const WallMirrorShader := preload("res://shaders/sprite_wall_mirror.gdshader")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const PlayerView := preload("res://src/client/view/player.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Effects := preload("res://src/client/view/effects.gd")
const WindowGlow := preload("res://src/client/view/window_glow.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const SkyView := preload("res://src/client/view/sky.gd")

## The mixes of lights: [the sun's shadow, a light without a shadow (the torch, the far
## fires), the layers the nearest fire's real shadow falls from (0 without one), whether
## that shadow lights the things too (PixelView.shadow_on_things), whether the sun is out],
## under the sun as the settings have it. The sun alone (the land beyond the torch's glow)
## was once left to the first frames of the game, but the world is not drawn behind the
## menu, so it came mid-game (six shaders of up to 370 ms on a phone, 2026-11-01). Dimmed
## to 0 at dusk the sun picks the same shaders (measured 2026-11-06); put out (on a
## moonless night on Compatibility, Sky.hide_dark) it picks others, and the mixes without
## it were a quarter more of the warm-up then (wanted). The layers the shadow falls from pick which things' shadow shaders are
## built: the player's alone with the fire shadows setting on "mixed".
## How far apart the copies stand, in world units, and the lights' reach over them all.
const SPACING := 4.0
const REACH := 64.0
## In the game, ms between two kinds drawn.
const PACE := 400
## The sun's time (Clock.sun_time) from which the night is near (night_near), till MORNING: a fire's real shadow comes
## at 0.735 in clear weather and 0.715 under clouds (Effects.dark), 2-4 minutes of a 40-minute day later by the
## season, so the night's kinds (~70 s at PACE with their stops, a fire's first) are built before it.
const EVENING := 0.64
const MORNING := 0.25
## By day, seconds the player stands still (CameraRig.idle) before the night's kinds are built: a stop is not in the
## way then as it is on the move.
const STILL_S := 3.0
## Ahead: a frame under this many ms lets the next one show twice as many kinds.
const QUICK_MS := 120.0
## Ahead: at most this many kinds a frame. Doubling without a cap put 32 kinds in one frame
## once the cheap ones had passed: on a PC's first start after an update (a GTX 1650, cold
## shader cache) that frame stood 29 s, ~0.9 s a kind, and Windows took the window for hung
## (2026-12-11). Off the web nothing tells whether a frame built shaders, so only the cap
## keeps one frame to a few seconds at worst.
const MOST := 4
## Ahead: a frame at least this long is noted (summary, the log), with the kinds it showed.
const SLOW_MS := 250.0
## How many of the slowest frames the summary names.
const SLOWEST := 6
## The page's counters of the shader programs its WebGL built (GlWatch's script, which
## the freezes' log installs): "programs,ms in the calls,parallel compile 1/0,stubs,stubs
## drawn" (tools/web_patch.py STUBS), or "".
const GL_TOTALS := "window.cloeverden_gl && window.cloeverden_gl.totals ? window.cloeverden_gl.totals() : ''"

## The last warm-up ahead in one line, for «Подробные данные», and in short for the
## starts kept (StartTimes.add_to_kept); "" before one is done.
static var summary := ""
static var short := ""

var game
var viewport: SubViewport
var sun: DirectionalLight3D
var lamp: OmniLight3D
var fire: OmniLight3D
## A second light with a real shadow beside `fire` in its mixes (see _build).
var fire2: OmniLight3D
## The copies, one of each kind, in the hidden view.
var copies: Array[GeometryInstance3D] = []
## The interface's line and polygon, drawn on the world's canvas with no colour.
var canvas: RID
## The mixes built (see wanted).
var done := {}
## Ahead: the mixes left to draw, a frame each; how many there were.
var ahead: Array = []
var ahead_total := 0
## The frame start() ran in: the first mix is drawn at its end, so step() then waits.
var start_frame := -1
## Ahead: the kinds of the mix under way shown so far, how many the next frame adds,
## and the first kind the frame being drawn added.
var shown := 0
var batch := 1
## Ahead: every kind of a mix in one frame (start's `software`).
var all_at_once := false
var shown_from := 0
## Ahead: when the warm-up began and the last step ran (usec); the frames it took, the
## slow ones ([ms, what it showed, programs built, ms in the calls]); the page's counters
## at the start and the last step ([programs, ms]; empty off the web).
var began_us := 0
var step_us := 0
var frames := 0
var slow: Array = []
var gl_start := PackedFloat64Array()
var gl_last := PackedFloat64Array()
var parallel := false
## The page's programs given a stub (no draw uses them, tools/web_patch.py) and stubs drawn.
var stubs := PackedFloat64Array([0.0, 0.0])
## Ahead a kind a frame, each named in the log first, to find a thing a graphics driver
## crashes on while its shaders are built (the Adreno 840's GL driver, 2026-11-12: the log
## tells which thing it was drawing); off unless set for that. The kind shown now.
var one_by_one := false
var ahead_kind := 0
## Later: the mix being built a kind at a time, the next kind, when the last was drawn.
## `rush`: a kind every frame, as with update's `hurry` (the benchmark, before it times a case: left at a kind
## every PACE ms, the kinds a setting tried needed stood in the case's frames, a phone's at 500 ms each, 2026-12-12).
var rush := false
var mix_later: Array = []
var next_kind := 0
var drawn_at := 0
## The snowdrifts' kind (ChunkStreamer's part «drifts»: the low things' material on many mounds) is
## left out while this is true: set by start while no snow lies or falls, put off for good once it
## does (_snowy). The mixes it was drawn under; its copy in the hidden view (null while left out or
## where no chunk has one); the mix update drew it under last, alone.
var drifts_held := false
var drifts_done := {}
var drift_copy: GeometryInstance3D = null
var drift_mix: Array = []


func _init(g) -> void:
	game = g


## The mixes the settings need: without the fires' light, with the torch's or a far
## fire's, and with the nearest fire's real shadow too where the fire shadows setting
## gives one (Effects.shadows).
## Last, where the sun is put out on a moonless night (Sky.hide_dark), the same without the sun (the fifth value
## true, the first false): the renderer builds other shaders for a world without a directional light. With the sun's
## shadow on, a fire's real shadow picks the shaders it picks with the sun (the sun's shadow is drawn in a pass of
## its own after the fire's), so those mixes are left out then.
## Where a light of no energy is always there (Sky.ever_light, Compatibility) nothing is drawn without a light beside
## it, so only the mixes with the torch's light are built, half as many (2026-12-16).
func wanted() -> Array:
	var shadow: bool = game.sky.sun_shadows()
	var ever = game.sky.get("ever_light")
	var torch: Array = [true] if ever != null and ever.visible else [true, false]
	var mixes: Array = []
	for lit: bool in torch:
		mixes.append([shadow, lit, 0, false, false])
	var casters: int = Effects.FIRE_CASTERS | PixelView.plant_casters
	var things: bool = PixelView.shadow_on_things
	if game.effects.shadows:
		for lit: bool in torch:
			mixes.append([shadow, lit, casters, things, false])
	# The moon gives up its shadow beside a fire's real one (Sky.moon_yields, on «среднее»: moon_gives): the moon lit
	# without a shadow and the fire's shadow, both in the base pass.
	if game.sky.moon_yields and game.sky.moon_gives and game.effects.shadows and shadow:
		for lit: bool in torch:
			mixes.append([false, lit, casters, things, false])
	if game.sky.hide_dark:
		for lit: bool in torch:
			mixes.append([false, lit, 0, false, true])
		if game.effects.shadows and not shadow:
			for lit: bool in torch:
				mixes.append([false, lit, casters, things, true])
	return mixes


## Starts the warm-up ahead, when the world is ready: the mixes the moment needs. With
## `software` (the browser draws without the graphics card: CI's smoke test) every kind of a
## mix at once, a frame a mix as before 2026-12-04: there each frame takes a second or more,
## and the steps made the warm-up 126 frames.
func start(software := false) -> void:
	ahead = ahead_mixes()
	ahead_total = ahead.size()
	start_frame = Engine.get_process_frames()
	drifts_held = not _snowy()
	_build()
	_mix(ahead[0])
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.perf.mark("warm-up")
	_say()
	for copy in copies:
		copy.visible = false
	shown = 0
	all_at_once = software
	batch = copies.size() if software else 1
	began_us = Time.get_ticks_usec()
	step_us = began_us
	gl_start = _gl_totals()
	gl_last = gl_start
	_show_more()


## Builds the hidden view in a world of its own, with a copy of one thing of each kind
## found under the main view (the same mesh and material, so the same shaders).
func _build() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(64, 64)
	viewport.own_world_3d = true
	viewport.msaa_3d = game.view.msaa()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.world_root.add_child(viewport)
	var kinds := {}
	_collect(game.view.world_root, kinds)
	# What may not be around yet: the ground's and water's material on a face like the chunks have,
	# a window's glass lit from inside (WindowGlow), and the fog over the edge of the world built
	# (EdgeHaze: first seen after a jump, when a stop hurts most).
	# The ground's material is on the things set down too, where no fire's shadow falls, and on
	# the drops, on their own layer (PixelView.LAYER_THINGS), where a fire's real shadow falls too
	# (PixelView.shadow_on_things). Its copy marked low (Main.low_mat: the boats, a fish trap, the
	# snowdrifts) is not on a face: the browser builds a Shader's programs apart, the same GLSL
	# too, and these were some 11 of a phone's at every start (2026-12-15, the user's pick): they
	# are built ahead where such a thing is around, else at its first drawing.
	for m: Array in [[game.world_mat, PixelView.LAYER_GROUND], [game.world_mat, 1], [game.water_mat, 1],
			[game.world_mat, PixelView.LAYER_THINGS], [WindowGlow.shared_material(), PixelView.LAYER_THINGS]] \
			+ ([[game.chunks.haze_material(), 1]] if game.chunks != null and game.chunks.haze_material() != null else []):
		var face := MeshInstance3D.new()
		face.mesh = _face()
		face.material_override = m[0]
		face.layers = m[1]
		var key := _key(face)
		if not kinds.has(key):
			kinds[key] = face
		else:
			# Never in the tree: left, it outlives the game (leaks reported at exit).
			face.free()
	# The trees drawn in 3D (TreeVolumes): their chunks' meshes are the paint queue's last step, so none is drawn yet
	# when the warm-up looks; left, the phone's browser built their 25 shaders in the game (1.4 s stops, 2026-11-30).
	# One tree's mesh as a felled tree's (the chunks' materials, crowns and wood), and its shadow.
	if not TreeVolumes.looks.is_empty() and game.get("volume_caster_mat") != null:
		var species: int = TreeVolumes.looks.keys()[0]
		var standing := Node3D.new()
		var tree := MeshInstance3D.new()
		tree.mesh = TreeVolumes.falling_mesh(species, 0, Vector3.ZERO, 0, 0, 0)
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		standing.add_child(tree)
		var shade := MeshInstance3D.new()
		shade.mesh = tree.mesh
		shade.material_override = game.volume_caster_mat
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.layers = PixelView.LAYER_SUN_CASTER | PixelView.LAYER_TREE_CASTER
		standing.add_child(shade)
		_collect(standing, kinds)
		standing.free()
	# An animal, which may not be around yet: the player's figure on the animals' layer (PixelView.LAYER_MOVING, lit
	# by a real shadow's twin; the same shader and the same kind of mesh).
	var figure: MeshInstance3D = game.player.sprite if game.player != null and "sprite" in game.player else null
	if figure != null and figure.mesh != null:
		var animal := MeshInstance3D.new()
		animal.mesh = figure.mesh
		animal.material_override = figure.material_override
		animal.layers = PixelView.LAYER_MOVING
		var key := _key(animal)
		if not kinds.has(key):
			kinds[key] = animal
		else:
			animal.free()
	# A fish under the water (Creatures): the player's under-water shader on the
	# animals' layer, casting its shadow.
	var under: MeshInstance3D = game.player.underwater if game.player != null and "underwater" in game.player else null
	if under != null and under.mesh != null:
		var fish := MeshInstance3D.new()
		fish.mesh = under.mesh
		fish.material_override = under.material_override
		fish.layers = PixelView.LAYER_MOVING
		var fish_key := _key(fish)
		if not kinds.has(fish_key):
			kinds[fish_key] = fish
		else:
			fish.free()
	# A figure mirrored in the water (WaterEffects), shown only by the water.
	if figure != null and figure.mesh != null:
		var mirror := MeshInstance3D.new()
		mirror.mesh = figure.mesh
		var mirror_mat := ShaderMaterial.new()
		mirror_mat.shader = MirrorShader
		mirror_mat.render_priority = 2
		mirror.material_override = mirror_mat
		mirror.scale = Vector3(1.0, -1.0, 1.0)
		var mirror_key := _key(mirror)
		if not kinds.has(mirror_key):
			kinds[mirror_key] = mirror
		else:
			mirror.free()
	# A figure seen in a mirror on a wall (WallMirrors), shown only in front of one.
	if figure != null and figure.mesh != null:
		var seen := MeshInstance3D.new()
		seen.mesh = figure.mesh
		var seen_mat := ShaderMaterial.new()
		seen_mat.shader = WallMirrorShader
		seen.material_override = seen_mat
		seen.layers = PixelView.LAYER_UNLIT
		var seen_key := _key(seen)
		if not kinds.has(seen_key):
			kinds[seen_key] = seen
		else:
			seen.free()
	# The names over the others and the letters "z" over a sleeper, shown only later.
	var label := Label3D.new()
	label.font = UiStyle.font()
	label.outline_size = 4
	label.pixel_size = 1.0 / PixelView.PIXELS_PER_UNIT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.shaded = false
	label.render_priority = 2
	label.text = "z"
	kinds["label"] = label
	var z: Sprite3D = PlayerView.snore_letter()
	z.modulate.a = 0.5
	kinds["snore"] = z
	# On the world's own canvas: the interface is hidden behind the menu while the
	# warm-up runs, and nothing under it is drawn.
	var world_2d: World2D = game.get_viewport().find_world_2d()
	if world_2d != null:
		var clear := Color(0, 0, 0, 0)
		canvas = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(canvas, world_2d.canvas)
		RenderingServer.canvas_item_add_line(canvas, Vector2.ZERO, Vector2(2.0, 0.0), clear, 1.0)
		RenderingServer.canvas_item_add_polygon(canvas, PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(0, 2)]),
			PackedColorArray([clear, clear, clear]))
	var side := ceili(sqrt(kinds.size()))
	var i := 0
	copies.clear()
	drift_copy = null
	for copy: GeometryInstance3D in kinds.values():
		copy.extra_cull_margin = 16384.0
		viewport.add_child(copy)
		copy.position = Vector3((i % side) * SPACING, 0.0, (i / side) * SPACING)
		copies.append(copy)
		if copy is MultiMeshInstance3D and _is_drift(copy.multimesh):
			drift_copy = copy
		i += 1
	var middle := Vector3(side, 0.0, side) * SPACING * 0.5
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = side * SPACING + 8.0
	camera.near = 1.0
	camera.far = 200.0
	camera.environment = game.sky.env
	viewport.add_child(camera)
	camera.look_at_from_position(middle + Vector3(0.0, 100.0, 0.01), middle)
	camera.current = true
	# The sun's decoy as in the world (Sky._decoy): the Mobile renderer picks its shaders by the
	# number of directional lights, one or more.
	if SkyView.needs_decoy(RenderingServer.get_current_rendering_method()):
		viewport.add_child(SkyView.make_decoy())
	sun = DirectionalLight3D.new()
	var sky_sun: DirectionalLight3D = game.sky.sun
	sun.shadow_enabled = sky_sun.shadow_enabled
	sun.directional_shadow_mode = sky_sun.directional_shadow_mode
	viewport.add_child(sun)
	sun.look_at_from_position(middle + Vector3(1.0, 10.0, 1.0), middle)
	lamp = _light(middle + Vector3(-2.0, 3.0, 0.0))
	fire = _light(middle + Vector3(2.0, 3.0, 0.0))
	PixelView.real_shadow(fire, true)
	# Two lights with a real shadow at once (a fire and the player's torch at dusk, a fire and a
	# lantern): the renderer lights a thing in a pass of its own for each, and the second pass
	# (an omni light's without the base) has shaders of its own. With one light here they were
	# left to the game: the ground's and the grass's built at the first dusk by a fire, a stop
	# of 1.5 s on a PC (GTX 1650, 2026-12-11), 3 s under software GL.
	fire2 = _light(middle + Vector3(0.0, 3.0, 2.0))
	PixelView.real_shadow(fire2, true)


## A unit face on the ground, like the chunks' cells have.
static func _face() -> ArrayMesh:
	var b := MeshBuffers.new()
	b.quad([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)], Vector3.UP,
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Color.WHITE, Vector2.ZERO)
	return b.to_mesh()


func _light(at: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	PixelView.set_light_range(light, REACH)
	viewport.add_child(light)
	light.position = at
	return light


func _mix(m: Array) -> void:
	sun.shadow_enabled = m[0]
	sun.visible = not m[4]
	lamp.visible = m[1]
	for light in [fire, fire2]:
		light.visible = m[2] != 0
		if m[2] != 0 and light.shadow_caster_mask != m[2]:
			light.shadow_caster_mask = m[2]
		# What the shadow lights (the mix asks for the setting as it is now).
		if m[2] != 0:
			PixelView.real_shadow(light, true)


## A copy of each thing under `node` that differs from the ones in `kinds` in what
## picks its shaders: how it is drawn (a mesh, many instances, with colours or custom
## data) and its materials.
func _collect(node: Node, kinds: Dictionary) -> void:
	for child in node.get_children():
		if child == viewport:
			continue
		if child is GeometryInstance3D and child.name == &"Caster" and not child.visible:
			# A plant's shadow twin while «realistic» shadows are off (ChunkStreamer._caster_twin): its
			# shadow pass is built when they are turned on.
			continue
		if child is MeshInstance3D and child.mesh != null:
			var mi: MeshInstance3D = child
			var key := _key(mi)
			if not kinds.has(key):
				var copy := MeshInstance3D.new()
				# A mesh drawn later (the lightning's) has no surfaces yet: its material on a face.
				copy.mesh = mi.mesh if mi.mesh.get_surface_count() > 0 or mi.material_override == null else _face()
				copy.material_override = mi.material_override
				for s in mi.get_surface_override_material_count():
					copy.set_surface_override_material(s, mi.get_surface_override_material(s))
				copy.cast_shadow = mi.cast_shadow
				copy.layers = mi.layers
				kinds[key] = copy
		elif child is MultiMeshInstance3D and child.multimesh != null and child.multimesh.mesh != null:
			var mmi: MultiMeshInstance3D = child
			var mm := mmi.multimesh
			if drifts_held and _is_drift(mm):
				continue
			var key := ["multimesh", mmi.material_override, mm.mesh, mm.use_colors, mm.use_custom_data, mm.transform_format,
				mmi.layers]
			if not kinds.has(key):
				var copy := MultiMeshInstance3D.new()
				var one := MultiMesh.new()
				one.transform_format = mm.transform_format
				one.use_colors = mm.use_colors
				one.use_custom_data = mm.use_custom_data
				one.mesh = mm.mesh
				one.instance_count = 1
				if mm.use_colors:
					one.set_instance_color(0, Color.WHITE)
				copy.multimesh = one
				copy.material_override = mmi.material_override
				copy.cast_shadow = mmi.cast_shadow
				copy.layers = mmi.layers
				kinds[key] = copy
		elif child is CPUParticles3D and child.mesh != null:
			# Drawn as instances of its mesh once it emits: one particle, there from the start.
			var cp: CPUParticles3D = child
			var key := ["particles", cp.mesh, cp.mesh.surface_get_material(0) if cp.mesh.get_surface_count() > 0 else null,
				cp.cast_shadow, cp.layers]
			if not kinds.has(key):
				var copy := CPUParticles3D.new()
				copy.mesh = cp.mesh
				copy.amount = 1
				copy.lifetime = 60.0
				copy.explosiveness = 1.0
				copy.preprocess = 1.0
				copy.local_coords = cp.local_coords
				copy.cast_shadow = cp.cast_shadow
				copy.layers = cp.layers
				copy.emitting = true
				kinds[key] = copy
		_collect(child, kinds)


func _key(mi: MeshInstance3D) -> Array:
	var key := ["mesh", mi.material_override, mi.mesh.get_surface_count(), mi.layers]
	for s in mi.mesh.get_surface_count():
		key.append(mi.get_active_material(s))
		key.append(mi.mesh.surface_get_format(s) if mi.mesh is ArrayMesh else 0)
	return key


## How far the warm-up ahead has gone, 0 to 1 (the loading screen's strip).
func progress() -> float:
	var part := float(shown) / maxi(copies.size(), 1) if not ahead.is_empty() else 0.0
	return clampf((ahead_total - ahead.size() + part) / maxi(ahead_total, 1), 0.0, 1.0)


## Shows the next `batch` kinds of the mix under way (one, named in the log, with
## one_by_one).
func _show_more() -> void:
	shown_from = shown
	var count := 1 if one_by_one else batch
	for i in range(shown, mini(shown + count, copies.size())):
		if one_by_one:
			_show_kind(i)
		else:
			copies[i].visible = true
	shown = mini(shown + count, copies.size())


## The page's counters of the programs built ([programs, ms], see GL_TOTALS), empty off
## the web or before the freezes' log installed them.
func _gl_totals() -> PackedFloat64Array:
	if not OS.has_feature("web"):
		return PackedFloat64Array()
	var text := str(JavaScriptBridge.eval(GL_TOTALS, true))
	var nums := text.split_floats(",")
	if nums.size() < 5:
		return PackedFloat64Array()
	parallel = nums[2] > 0.0
	stubs = PackedFloat64Array([nums[3], nums[4]])
	return PackedFloat64Array([nums[0], nums[1]])


## Times the frame the last kinds were drawn in, notes it when slow and picks how many
## kinds the next frame shows.
func _time_frame() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - step_us) / 1000.0
	step_us = now
	frames += 1
	var gl := _gl_totals()
	var built := PackedFloat64Array([0.0, 0.0])
	if gl.size() == 2 and gl_last.size() == 2:
		built = PackedFloat64Array([gl[0] - gl_last[0], gl[1] - gl_last[1]])
		gl_last = gl
	if ms >= SLOW_MS:
		var what := "mix %d kinds %d-%d" % [ahead_total - ahead.size() + 1, shown_from, shown - 1]
		if shown - shown_from == 1:
			what += " " + _describe(copies[shown_from])
		slow.append([ms, what, built[0], built[1]])
		Journal.info("view", "warm-up: %d ms, %s, %d programs in %d ms" % [roundi(ms), what, roundi(built[0]), roundi(built[1])])
	# A frame that built no program is quick however long it was: under software GL (CI's
	# browser) every frame takes a second or more, and kinds a frame one at a time made
	# the warm-up 126 frames (2026-12-05).
	var quick := ms < QUICK_MS or (gl.size() == 2 and built[0] == 0.0)
	batch = copies.size() if all_at_once else (mini(batch * 2, MOST) if quick else 1)


## The warm-up ahead in one line (summary): its time and frames, what the browser's WebGL
## built in it, and the slowest frames.
func _summarize() -> void:
	var total := (Time.get_ticks_usec() - began_us) / 1000000.0
	var line := "Warm-up: %.1f s, %d mixes x %d kinds in %d frames" % [total, ahead_total, copies.size(), frames]
	if gl_start.size() == 2 and gl_last.size() == 2:
		line += "; browser built %d programs, %.1f s of it in WebGL calls, parallel compile %s" % [
			roundi(gl_last[0] - gl_start[0]), (gl_last[1] - gl_start[1]) / 1000.0, "yes" if parallel else "no"]
		line += "; stubs %d so far, drawn %d" % [roundi(stubs[0]), roundi(stubs[1])]
	slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var worst := []
	for f: Array in slow.slice(0, SLOWEST):
		worst.append("%d ms %s (%d programs, %d ms)" % [roundi(f[0]), f[1], roundi(f[2]), roundi(f[3])])
	if not worst.is_empty():
		line += "; slowest: " + "; ".join(worst)
	summary = line
	short = ", warm-up %.1f s" % total
	if gl_start.size() == 2 and gl_last.size() == 2:
		short += " (%d programs, %.1f s in WebGL)" % [roundi(gl_last[0] - gl_start[0]), (gl_last[1] - gl_start[1]) / 1000.0]
	Journal.info("view", line)


## Called every frame of the warm-up ahead; true once every mix it had was drawn (the
## hidden view then waits, empty, for what is built later, see update).
func step() -> bool:
	# Called in the frame start() ran in too, before its mix was drawn (until 2026-11-06
	# the first mix was never drawn).
	if Engine.get_process_frames() == start_frame:
		return false
	# The freeze log names these frames: their shaders are the warm-up's own, built
	# behind the loading screen (a phone's log showed them as if missed, 2026-11-15).
	game.perf.mark("warm-up")
	_time_frame()
	if one_by_one:
		copies[ahead_kind].visible = false
	if shown < copies.size():
		_show_more()
		return false
	var built: Array = ahead.pop_front()
	done[built] = true
	if drift_copy != null:
		drifts_done[built] = true
	for copy in copies:
		copy.visible = false
	if not ahead.is_empty():
		_mix(ahead[0])
		_say()
		shown = 0
		batch = copies.size() if all_at_once else 1
		_show_more()
		return false
	_summarize()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return true


## Called every frame of the game: builds a kind at a time of the mixes the settings
## need and were not built yet (see wanted), and lets the hidden view go once all are; the night's mixes
## (night_mix) only while _night_now.
## A kind every PACE ms while playing; every frame with `hurry` (a menu or the settings
## open, where a stop is not in the way): turning the sun's shadows off in the settings left
## some 20 stops of 100-450 ms to the game in a phone's browser (2026-12-05).
func update(hurry := false) -> void:
	if drifts_held and _snowy():
		drifts_held = false
		Journal.info("view", "warm-up: snow came, the snowdrifts' shaders are built now")
	if not mix_later.is_empty() and not wanted().has(mix_later):
		# The settings asked for it and went back since (a setting tried and put back, the benchmark's
		# cases): it is not built on for nothing, a kind every PACE ms.
		if next_kind > 0 and next_kind <= copies.size():
			copies[next_kind - 1].visible = false
		mix_later = []
	var night := _night_now(hurry)
	if mix_later.is_empty():
		mix_later = next_mix(night)
		next_kind = 0
		if mix_later.is_empty():
			_drifts_step(hurry)
			return
	var now := Time.get_ticks_msec()
	if not (hurry or rush) and now - drawn_at < PACE:
		return
	if not night and night_mix(mix_later):
		# The player walks on by day: the rest of the night's mix waits (a stop on the move is in the way).
		return
	drawn_at = now
	if viewport == null:
		_build()
		for copy in copies:
			copy.visible = false
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if next_kind > 0:
		copies[next_kind - 1].visible = false
	if next_kind >= copies.size():
		done[mix_later] = true
		if drift_copy != null:
			drifts_done[mix_later] = true
		mix_later = []
		return
	_mix(mix_later)
	copies[next_kind].visible = true
	next_kind += 1
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	game.perf.mark("warm-up")


## Whether mix `m` (see wanted) is the night's: a fire's real shadow falls in it, or the sun is out.
static func night_mix(m: Array) -> bool:
	return m[2] != 0 or m[4]


## The mixes built ahead (start): all the settings need while the night is near, else the day's alone.
func ahead_mixes() -> Array:
	var mixes := wanted()
	if night_near():
		return mixes
	return mixes.filter(func(m: Array) -> bool: return not night_mix(m))


## The first mix the settings need that is not built yet and may be built now (update): the night's only with
## `night` (_night_now); [] when none.
func next_mix(night: bool) -> Array:
	for m: Array in wanted():
		if not done.has(m) and (night or not night_mix(m)):
			return m
	return []


## Whether the night is near: from EVENING (the sun's time) till MORNING. True without a clock (tests, tools: every
## mix ahead, as before) or before the server's first snapshot set it (RemoteClock.synced).
func night_near() -> bool:
	var clock = game.get("clock")
	if clock == null or not clock.has_method("sun_time") or (clock.has_method("synced") and not clock.synced()):
		return true
	var t: float = clock.sun_time()
	return t >= EVENING or t < MORNING


## Whether the night's mixes may be built in the game now: a menu or the settings open (`hurry`), the benchmark
## (`rush`), the night near, or the player standing still STILL_S seconds by day (CameraRig.idle).
func _night_now(hurry: bool) -> bool:
	if hurry or rush or night_near():
		return true
	var view = game.get("view")
	var idle = view.get("idle") if view != null else null
	return idle != null and float(idle) >= STILL_S


## Whether a mix the settings need now is not built yet, or the snowdrifts under it once snow came
## (update builds them).
func pending() -> bool:
	var drifts := not drifts_held or _snowy()
	for m: Array in wanted():
		if not done.has(m) or (drifts and not drifts_done.has(m)):
			return true
	return false


## The kinds still to build for the mixes the settings need now (the benchmark's line over the screen): none counted
## before the hidden view is made (the first step), the snowdrifts' kind left out.
func left() -> int:
	var n := 0
	for m: Array in wanted():
		if not done.has(m):
			n += copies.size() - (next_kind if m == mix_later else 0)
	return n


## Each step of update once every mix is built: the snowdrifts' kind under the next mix built without it, once snow
## came (drifts_held), a mix every PACE ms or every frame with `hurry`, alone in the hidden view; the view is let go
## once none is left.
func _drifts_step(hurry: bool) -> void:
	if drift_mix.is_empty() and (drifts_held or _drift_mix().is_empty()):
		_free()
		return
	var now := Time.get_ticks_msec()
	if not (hurry or rush) and now - drawn_at < PACE:
		return
	drawn_at = now
	if not drift_mix.is_empty():
		drifts_done[drift_mix] = true
		drift_mix = []
		if drift_copy != null:
			drift_copy.visible = false
	var next := _drift_mix()
	if next.is_empty():
		_free()
		return
	if drift_copy == null:
		# The view was built while the drifts were left out (or was let go): built again with them.
		_free()
		_build()
		for copy in copies:
			copy.visible = false
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if drift_copy == null:
			# No chunk has its snowdrifts' node (tests, tools): nothing to build.
			for m: Array in wanted():
				drifts_done[m] = true
			_free()
			return
	_mix(next)
	drift_copy.visible = true
	drift_mix = next
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	game.perf.mark("warm-up")


## The first mix built without the snowdrifts that the settings need, [] when none (or while they are left out).
func _drift_mix() -> Array:
	if drifts_held:
		return []
	for m: Array in wanted():
		if done.has(m) and not drifts_done.has(m):
			return m
	return []


## Whether snow lies or falls, so the chunks build their snowdrifts (ChunkStreamer._drifts_wanted); always without
## a clock (tests, tools).
func _snowy() -> bool:
	var clock = game.get("clock")
	return clock == null or clock.snow > 0.0 or clock.snowing > 0.0


## Whether `mm` draws the snowdrifts (their mound's mesh, Main.drift_mesh).
func _is_drift(mm: MultiMesh) -> bool:
	var mound = game.get("drift_mesh")
	return mound != null and mm != null and mm.mesh == mound


## Prints the mix about to be drawn ahead: a phone app that crashes while the shaders are
## built leaves it as the last line of its log (LastLog).
func _say() -> void:
	Journal.info("view", "warm-up: mix %d of %d %s, %d kinds" % [ahead_total - ahead.size() + 1, ahead_total, str(ahead[0]), copies.size()])


## Shows kind `i` alone (one_by_one) and names it in the log before it is drawn.
func _show_kind(i: int) -> void:
	ahead_kind = i
	copies[i].visible = true
	Journal.info("view", "warm-up: kind %d: %s" % [i, _describe(copies[i])])


## A copy's node, mesh and the shaders of its materials, for the log.
static func _describe(copy: GeometryInstance3D) -> String:
	var mats := []
	var mesh: Mesh = null
	if copy is MeshInstance3D:
		mesh = copy.mesh
		for i in mesh.get_surface_count() if mesh != null else 0:
			mats.append(copy.get_active_material(i))
	elif copy is MultiMeshInstance3D:
		mesh = copy.multimesh.mesh
		mats.append(copy.material_override)
	elif copy is CPUParticles3D:
		mesh = copy.mesh
		mats.append(copy.mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null)
	if copy.material_override != null and not copy is MultiMeshInstance3D:
		mats = [copy.material_override]
	var names := []
	for m in mats:
		if m is ShaderMaterial and m.shader != null:
			var code: String = m.shader.code
			var mode := code.substr(code.find("render_mode"), 60).get_slice(";", 0) if code.contains("render_mode") else ""
			names.append(m.shader.resource_path.get_file() if m.shader.resource_path != "" \
					else "shader %d chars %s" % [code.length(), mode])
		elif m != null:
			names.append(m.get_class())
		else:
			names.append("none")
	return "%s %s layers %d shadow %d [%s]" % [copy.get_class(), mesh.get_class() if mesh != null else "-",
		copy.layers, copy.cast_shadow, ", ".join(names)]


## Lets the hidden view go.
func _free() -> void:
	if viewport != null:
		viewport.queue_free()
		viewport = null
	copies.clear()
	drift_copy = null
	drift_mix = []
	if canvas.is_valid():
		RenderingServer.free_rid(canvas)
		canvas = RID()


## A warm-up let go before it ended (the game closed or left during it) frees its canvas item.
func _notification(what: int) -> void:
	# Inline: no method of its own can be called on an object being deleted.
	if what == NOTIFICATION_PREDELETE and canvas.is_valid():
		RenderingServer.free_rid(canvas)
