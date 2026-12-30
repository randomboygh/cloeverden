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
## shadow too, each mix's kinds shown a few more a frame, so no frame builds them all: in a phone's
## browser the first mix, every kind at once, was one frame of 24 s (2026-12-04), with the
## loading screen's strip standing still. What a frame shows goes by the code of the shaders it is the first to draw
## with (_weigh, _frame_end): a large shader's kind is alone in its frame and is drawn a program more each frame
## (_stages), small ones go together while the frames are quick, a kind whose shaders are built already goes beside any.
## Each slow frame is noted with the kinds it showed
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

const Journal := preload("res://src/shared/log/journal.gd")
const MirrorShader := preload("res://shaders/sprite_mirror.gdshader")
const WallMirrorShader := preload("res://shaders/sprite_wall_mirror.gdshader")
const WhaleShader := preload("res://shaders/whale.gdshader")
const WhaleFoamShader := preload("res://shaders/whale_foam.gdshader")
const OutlineShader := preload("res://shaders/sprite_outline.gdshader")
const SoftShader := preload("res://shaders/sprite_soft.gdshader")
const CardShader := preload("res://shaders/card.gdshader")
const MapShader := preload("res://shaders/map_ground.gdshader")
const MapSkyShader := preload("res://shaders/map_sky.gdshader")
const FigureShader := preload("res://shaders/figure_preview.gdshader")
const DiveShader := preload("res://shaders/dive_view.gdshader")
const WallShader := preload("res://shaders/rain_wall.gdshader")
const GradeShader := preload("res://shaders/grade.gdshader")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const PlayerView := preload("res://src/client/view/figures/player.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const FloorShadeMesh := preload("res://src/client/view/light/floor_shade_mesh.gd")
const SkyLanternView := preload("res://src/client/view/effects/sky_lantern_view.gd")
const GlowSkin := preload("res://src/client/view/light/glow_skin.gd")
const WindowGlow := preload("res://src/client/view/light/window_glow.gd")
const FoundGlow := preload("res://src/client/view/effects/found_glow.gd")
const ShaderEntries := preload("res://src/client/view/shaders/shader_entries.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const SkyView := preload("res://src/client/view/light/sky.gd")
const BuildQueue := preload("res://src/client/view/shaders/build_queue.gd")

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
## The frames a large kind is drawn in (_stages): its shadow alone, itself with the nearest fire's shadow, with a
## second fire's, and as the mix has it.
enum { SHADOW, FIRE, FIRES, WHOLE }
## The sun's time (Clock.sun_time) from which the night is near (night_near), till MORNING: a fire's real shadow comes
## at 0.735 in clear weather and 0.715 under clouds (Effects.dark), 2-4 minutes of a 40-minute day later by the
## season, so the night's kinds (~70 s at PACE with their stops, a fire's first) are built before it.
const EVENING := 0.64
const MORNING := 0.25
## By day, seconds the player stands still (CameraRig.idle) before the night's kinds are built: a stop is not in the
## way then as it is on the move.
const STILL_S := 3.0
## Ahead: after a frame under this many ms the next one may build several small shaders, else one.
const QUICK_MS := 120.0
## Ahead: the most characters of shader code a frame draws with for the first time; a shader longer than that is
## alone in its frame. A shader takes about as long to build as its code is long (the trees' 123 thousand
## characters, the ground's 75, the water's 52, the grass's 29, the particles' 4; a GTX 1650's driver, 2026-12-22), and
## Windows takes a window that stands 5 s for hung: kinds were counted before, not code, and on a PC's first start
## after an update a frame of four kinds stood 7 s, one of the trees' crown and wood 14 (2026-12-17). Off the web nothing
## tells whether a frame built shaders, so a frame is kept small beforehand.
const MOST_CODE := 16000
## What a program costs beside its shader's own code (the engine's part of it), in characters of code.
const PROGRAM_CODE := 4000
## Ahead: at most this many kinds a frame, the ones that build nothing too.
const MOST := 8
## Ahead, with every program built before (ShaderQueue): how many kinds the first frame draws; each next one twice as many
## while the frames stay under QUICK_MS, half after a longer one.
const FEW := 8
## Ahead: a frame at least this long is noted (summary, the log), with the kinds it showed.
const SLOW_MS := 250.0
## How many of the slowest frames the summary names.
const SLOWEST := 6
## The shaders of the interface's windows, and whether what is first drawn with it there is a line, not a rectangle (a
## program each): a card of the knowledge book, a line over the map's ground, the bag's figure; and the front of a downpour (RainWall). Left to the window's first
## opening, the book's stopped a phone's browser for 0.45 s (2026-12-23).
const WINDOWS := [[CardShader, false], [MapShader, true], [FigureShader, false], [WallShader, false], [DiveShader, false]]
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
## Ahead: the windows' shaders (WINDOWS), each on a dot of that canvas, drawn in a frame of the warm-up each ([the canvas
## item, its material]); how many were, and the one the frame being drawn builds.
var windows: Array = []
var windows_drawn := 0
var window_named := ""
## The mixes built (see wanted).
var done := {}
## Ahead: the mixes left to draw, a frame each; how many there were.
var ahead: Array = []
var ahead_total := 0
## The frame start() ran in: the first mix is drawn at its end, so step() then waits.
var start_frame := -1
## The shader code each copy is the first to draw with, in characters, 0 for a kind whose shaders an earlier one
## draws with in the same way (_weigh), and all of it.
var code := PackedInt32Array()
var code_total := 0
## Ahead: the kinds of the mix under way shown so far, their code, how much code the next frame may add (_frame_end),
## and the first kind the frame being drawn added.
var shown := 0
var code_shown := 0
var code_limit := 0
var shown_from := 0
## Whether the renderer draws each light with a real shadow in a pass of its own (Compatibility; Mobile draws them all
## in one), set by start.
var passes := true
## The frames the large kind shown is still to be drawn in (_stages), how many they were, and the shadow it casts of
## itself.
var stages: Array = []
var stages_total := 0
var stage_cast := 0
## On Mobile (start, ask): the engine builds the kinds' shaders on its worker threads, hidden as they are, and none is drawn
## till it has come to the last one (_built_beside), so the picture goes on meanwhile. Null once they are built.
var beside: BuildQueue
var beside_ms := 0
## Ahead: every kind of a mix in one frame (start's `software`), or `batch` of them (FEW), 0 for by their code.
var all_at_once := false
var batch := 0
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
## tells which thing it was drawing); off unless set for that.
var one_by_one := false
## Later: the mix being built a kind at a time (`shown` and the rest as ahead), when the last was drawn.
## `rush`: a kind every frame, as with update's `hurry` (the benchmark, before it times a case: left at a kind
## every PACE ms, the kinds a setting tried needed stood in the case's frames, a phone's at 500 ms each, 2026-12-12).
var rush := false
var mix_later: Array = []
var drawn_at := 0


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
	# Before a world (WorldAhead) there are no effects yet.
	var fires: bool = game.effects.shadows if game.effects != null else game.settings.fires_cast()
	if fires:
		for lit: bool in torch:
			mixes.append([shadow, lit, casters, things, false])
	# The moon gives up its shadow beside a fire's real one (Sky.moon_yields, on «среднее»: moon_gives): the moon lit
	# without a shadow and the fire's shadow, both in the base pass.
	if game.sky.moon_yields and game.sky.moon_gives and fires and shadow:
		for lit: bool in torch:
			mixes.append([false, lit, casters, things, false])
	if game.sky.hide_dark:
		for lit: bool in torch:
			mixes.append([false, lit, 0, false, true])
		if fires and not shadow:
			for lit: bool in torch:
				mixes.append([false, lit, casters, things, true])
	return mixes


## Starts the warm-up ahead, when the world is ready: the mixes the moment needs. With
## `software` (the browser draws without the graphics card: CI's smoke test) every kind of a
## mix at once, a frame a mix as before 2026-12-04: there each frame takes a second or more,
## and the steps made the warm-up 126 frames. With `anew` (the first start since the shaders changed, on a device that
## keeps them built, StartTimes.shaders_anew) every mix, the night's too: it is once an update there, and left to the
## game they were a dozen stops of up to 5 s in its first minutes (2026-12-22, a model of the user's PC). With `built`
## the programs are there already (ShaderQueue): as many kinds a frame as it takes.
func start(software := false, anew := false, built := false) -> void:
	ahead = wanted() if anew else ahead_mixes()
	ahead_total = ahead.size()
	start_frame = Engine.get_process_frames()
	passes = RenderingServer.get_current_rendering_method() != "mobile"
	_build()
	_make_windows()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.perf.mark("warm-up")
	all_at_once = software
	batch = FEW if built else 0
	began_us = Time.get_ticks_usec()
	gl_start = _gl_totals()
	gl_last = gl_start
	if passes:
		_begin()
	else:
		_build_beside()


## On Mobile: nothing is drawn yet, the view neither: its first drawing asks for the programs of all the kinds, and waits for
## the code of those shaders that are new.
func _build_beside() -> void:
	beside = BuildQueue.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Whether the engine's threads have come to all the kinds of the hidden view, asked every frame: first to their shaders'
## code, then, the view drawn with nothing shown, to the driver's programs. At once where there is nothing to wait for.
func _built_beside() -> bool:
	if beside == null:
		return true
	if not beside.passed():
		return false
	if viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return false
	beside = null
	return true


## Ahead: the first kinds of the first mix.
func _begin() -> void:
	start_frame = Engine.get_process_frames()
	step_us = Time.get_ticks_usec()
	_next_window()
	_say()
	_begin_mix(ahead[0])
	_show_more(ahead[0], all_at_once)


## For the programs built while the world is made (ShaderQueue): the hidden view with the kinds known before any chunk is
## built and those the chunks will bring, none shown yet, and the mixes they are to be drawn under (ask_for), the
## night's too. The windows' shaders, the map's ground and its sky with them, are drawn in the first frame; behind the menu (`apart`,
## WorldAhead) one a frame that asks for it (ask_window), and the last pass over the picture with them.
func ask(apart := false) -> Array:
	passes = RenderingServer.get_current_rendering_method() != "mobile"
	_build(true)
	all_at_once = not apart
	_make_windows([[MapShader, false], [MapSkyShader, false]] + ([[GradeShader, false]] if apart else []))
	if not apart:
		_next_window()
	elif not passes:
		_build_beside()
	return wanted()


## Draws the next of the windows' shaders (`ask`, `apart`), and nothing else, once what is built beside is there; false when
## none is left.
func ask_window() -> bool:
	return not _built_beside() or _next_window()


## Draws nothing till it is asked again (ask_for, ask_window).
func rest() -> void:
	_hide()
	for w: Array in windows:
		RenderingServer.canvas_item_set_visible(w[0], false)


## Draws `count` kinds from the `from`th on under mix `m`, and nothing else.
func ask_for(m: Array, from: int, count: int) -> void:
	_free_windows()
	_begin_mix(m)
	shown_from = from
	shown = mini(from + count, copies.size())
	for i in range(from, shown):
		copies[i].visible = true


## The hidden view goes (`ask`).
func leave() -> void:
	_free()


## Every kind once more under the mixes the warm-up ahead has drawn (step): some were left out, their programs still being
## built (ShaderQueue).
func again() -> void:
	ahead = done.keys()
	ahead_total = ahead.size()
	start_frame = Engine.get_process_frames()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_begin_mix(ahead[0])
	_show_more(ahead[0], all_at_once)


## The kinds the chunks will bring: a chunk's nodes, a face for its ground and its water.
func _add_chunk_kinds(kinds: Dictionary) -> void:
	var chunk := Node3D.new()
	for part: GeometryInstance3D in game.chunks.make_parts():
		if part is MeshInstance3D and part.material_override != null and not part.has_meta("volume"):
			part.mesh = face_mesh()
		chunk.add_child(part)
	_collect(chunk, kinds)
	chunk.free()


## What may not be around yet: the ground's and water's material on a face like the chunks have,
## a window's glass lit from inside (WindowGlow), and the fog over the edge of the world built
## (EdgeHaze: first seen after a jump, when a stop hurts most).
## The ground's material is on the things set down too, where no fire's shadow falls, and on
## the drops, on their own layer (PixelView.LAYER_THINGS), where a fire's real shadow falls too
## (PixelView.shadow_on_things). Its copy marked low (Main.low_mat) is on the ground's layer only, for the
## snowdrifts, which come with the first snow: a Shader of its own, but the same GLSL, which the browser finds built
## (9 ms a program on a phone, 2026-12-23). A boat or a fish trap has it on the things' layer: built ahead where one
## is around, else at its first drawing.
## The fog over the edge as EdgeHaze draws it: on the layer of the unlit, with no shadow. On a lit one, casting, it
## had another program built, and its own stopped a phone for 0.13 s as the edge first showed (2026-12-24). So the shade on
## the floor at the feet of what is set down (FloorShadeMesh), which a new world has none of, the light round lava and crystals
## (GlowSkin) and a sky lantern's on the ground (SkyLanternView).
## The blueprint's ghosts (PlanBlocks.ghost_material) are seen in the build mode alone and cast nothing.
func _add_faces(kinds: Dictionary) -> void:
	var faces := [[game.world_mat, PixelView.LAYER_GROUND], [game.world_mat, 1], [game.water_mat, 1],
		[game.world_mat, PixelView.LAYER_THINGS], [game.low_mat, PixelView.LAYER_GROUND | PixelView.LAYER_DRIFTS],
		[WindowGlow.shared_material(), PixelView.LAYER_THINGS], [game.ghost_mat, 1]]
	if game.chunks != null and game.chunks.haze_material() != null:
		faces.append([game.chunks.haze_material(), PixelView.LAYER_UNLIT])
	var drawn: Array[MeshInstance3D] = []
	for m: Array in faces:
		var face := MeshInstance3D.new()
		face.mesh = face_mesh()
		face.material_override = m[0]
		face.layers = m[1]
		if m[1] == PixelView.LAYER_UNLIT or m[0] == game.ghost_mat:
			face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drawn.append(face)
	drawn.append(FloorShadeMesh.sample())
	drawn.append(GlowSkin.sample())
	drawn.append(SkyLanternView.sample())
	for face in drawn:
		var key := _key(face)
		if not kinds.has(key):
			kinds[key] = face
		else:
			# Never in the tree: left, it outlives the game (leaks reported at exit).
			face.free()


## Builds the hidden view in a world of its own, with a copy of one thing of each kind
## found under the main view (the same mesh and material, so the same shaders); `early` (ask), of the kinds the chunks
## will bring too.
func _build(early := false) -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(64, 64)
	viewport.own_world_3d = true
	viewport.msaa_3d = game.view.msaa()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.world_root.add_child(viewport)
	var kinds := {}
	# First, so that a chunk's trees, crown and wood in one mesh, build nothing more.
	_add_trees(kinds)
	if early:
		_add_chunk_kinds(kinds)
	_collect(game.view.world_root, kinds)
	_add_faces(kinds)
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
		# As it is drawn: casting nothing, on the layer of the unlit (PixelView.unlit).
		mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mirror.layers = PixelView.LAYER_UNLIT
		mirror.scale = Vector3(1.0, -1.0, 1.0)
		var mirror_key := _key(mirror)
		if not kinds.has(mirror_key):
			kinds[mirror_key] = mirror
		else:
			mirror.free()
	# A whale (WhaleView), which comes up once in years, and its froth: their shaders on whatever mesh.
	if figure != null and figure.mesh != null:
		for shader: Shader in [WhaleShader, WhaleFoamShader]:
			var whale := MeshInstance3D.new()
			whale.mesh = figure.mesh
			var whale_mat := ShaderMaterial.new()
			whale_mat.shader = shader
			whale.material_override = whale_mat
			whale.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var whale_key := _key(whale)
			if not kinds.has(whale_key):
				kinds[whale_key] = whale
			else:
				whale.free()
	# A figure seen in a mirror on a wall (WallMirrors), shown only in front of one.
	if figure != null and figure.mesh != null:
		var seen := MeshInstance3D.new()
		seen.mesh = figure.mesh
		var seen_mat := ShaderMaterial.new()
		seen_mat.shader = WallMirrorShader
		seen.material_override = seen_mat
		seen.layers = PixelView.LAYER_UNLIT
		seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var seen_key := _key(seen)
		if not kinds.has(seen_key):
			kinds[seen_key] = seen
		else:
			seen.free()
	# The line round a figure (SpriteOutline), shown only round one aimed at and round a player nobody may hit.
	if figure != null and figure.mesh != null:
		var line := MeshInstance3D.new()
		line.mesh = figure.mesh
		var line_mat := ShaderMaterial.new()
		line_mat.shader = OutlineShader
		line.material_override = line_mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kinds[_key(line)] = line
	# The glow round the storages that hold what the search in the bag looks for (FoundGlow), there only with one.
	var glow := MultiMeshInstance3D.new()
	glow.multimesh = FoundGlow.rings_of(face_mesh())
	glow.material_override = FoundGlow.glow_material()
	glow.layers = PixelView.LAYER_UNLIT
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kinds["found glow"] = glow
	# A bird high in the air, out of focus (Creatures, Wings.soft), shown only while flocks fly; their shadows are in the
	# view already (FlockShades).
	if figure != null and figure.mesh != null:
		var bird := MeshInstance3D.new()
		bird.mesh = figure.mesh
		var bird_mat := ShaderMaterial.new()
		bird_mat.shader = SoftShader
		bird.material_override = bird_mat
		bird.layers = PixelView.LAYER_MOVING
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kinds[_key(bird)] = bird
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
	for copy: GeometryInstance3D in kinds.values():
		copy.extra_cull_margin = 16384.0
		copy.visible = false
		viewport.add_child(copy)
		copy.position = Vector3((i % side) * SPACING, 0.0, (i / side) * SPACING)
		copies.append(copy)
		i += 1
	_weigh()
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


## The windows' shaders, and `more` like them, on dots of the warm-up's canvas, behind the loading screen, none of them
## shown yet.
func _make_windows(more := []) -> void:
	windows_drawn = 0
	if not canvas.is_valid():
		return
	for w: Array in WINDOWS + more:
		var mat := ShaderMaterial.new()
		mat.shader = w[0]
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, canvas)
		RenderingServer.canvas_item_set_material(item, mat.get_rid())
		RenderingServer.canvas_item_set_visible(item, false)
		if w[1]:
			RenderingServer.canvas_item_add_line(item, Vector2.ZERO, Vector2(2.0, 0.0), Color.WHITE, 1.0)
		else:
			RenderingServer.canvas_item_add_rect(item, Rect2(0.0, 0.0, 2.0, 2.0), Color.WHITE)
		windows.append([item, mat])


## Draws with the next window's shader in the frame that comes (with all of them where the kinds come at once); true while
## one is drawn.
func _next_window() -> bool:
	window_named = ""
	for i in windows.size():
		RenderingServer.canvas_item_set_visible(windows[i][0], i == windows_drawn or all_at_once and windows_drawn == 0)
	if windows_drawn >= windows.size():
		return false
	window_named = _shader_name(windows[windows_drawn][1])
	windows_drawn = windows.size() if all_at_once else windows_drawn + 1
	return true


func _free_windows() -> void:
	for w: Array in windows:
		RenderingServer.free_rid(w[0])
	windows.clear()


## The trees drawn in 3D (TreeVolumes): their chunks' meshes are the paint queue's last step, so none is drawn yet
## when the warm-up looks; left, the phone's browser built their 25 shaders in the game (1.4 s stops, 2026-11-30).
## One tree's mesh as a felled tree's (the chunks' materials), its crown, its wood's outline and its wood each a kind of
## its own, and its shadow: they are the game's largest shaders, and in one frame they stood a PC's window for 14 s on its
## first start after an update (2026-12-17).
func _add_trees(kinds: Dictionary) -> void:
	if TreeVolumes.looks.is_empty() or game.get("volume_caster_mat") == null:
		return
	var species: int = TreeVolumes.looks.keys()[0]
	var standing := Node3D.new()
	for part: ShaderMaterial in [game.volume_mat, game.volume_wood_mat]:
		var mesh := TreeVolumes.falling_mesh(species, 0, Vector3.ZERO, 0, 0, 0)
		for s in range(mesh.get_surface_count() - 1, -1, -1):
			if mesh.surface_get_material(s) != part:
				mesh.surface_remove(s)
		if mesh.get_surface_count() == 0:
			continue
		for over: Material in ([part.next_pass, null] if part.next_pass != null else [null]):
			var tree := MeshInstance3D.new()
			tree.mesh = mesh
			tree.material_override = over
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			standing.add_child(tree)
	var shade := MeshInstance3D.new()
	shade.mesh = TreeVolumes.falling_mesh(species, 0, Vector3.ZERO, 0, 0, 0)
	shade.material_override = game.volume_caster_mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.layers = PixelView.LAYER_SUN_CASTER | PixelView.LAYER_TREE_CASTER
	standing.add_child(shade)
	_collect(standing, kinds)
	standing.free()


## A unit face on the ground, like the chunks' cells have.
static func face_mesh() -> ArrayMesh:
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
				copy.mesh = mi.mesh if mi.mesh.get_surface_count() > 0 or mi.material_override == null else face_mesh()
				copy.material_override = mi.material_override
				for s in mi.get_surface_override_material_count():
					copy.set_surface_override_material(s, mi.get_surface_override_material(s))
				copy.cast_shadow = mi.cast_shadow
				copy.layers = mi.layers
				kinds[key] = copy
		elif child is MultiMeshInstance3D and child.multimesh != null and child.multimesh.mesh != null:
			var mmi: MultiMeshInstance3D = child
			var mm := mmi.multimesh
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


## Every material `copy` is drawn with, its surfaces' and their next passes'.
static func materials_of(copy: GeometryInstance3D) -> Array:
	var mesh: Mesh = null
	if copy is MeshInstance3D or copy is CPUParticles3D:
		mesh = copy.mesh
	elif copy is MultiMeshInstance3D:
		mesh = copy.multimesh.mesh
	var out := []
	for s in (1 if copy.material_override != null else mesh.get_surface_count()) if mesh != null else 0:
		var m: Material = copy.material_override
		if m == null:
			m = copy.get_active_material(s) if copy is MeshInstance3D else mesh.surface_get_material(s)
		while m != null:
			out.append(m)
			m = m.next_pass
	return out


## How much shader code each copy is the first to draw with (`code`). The programs built go by the shader, whether it
## draws one thing or many instances, the layers (which lights reach it) and whether it casts a shadow.
func _weigh() -> void:
	code = PackedInt32Array()
	code_total = 0
	var built := {}
	for copy in copies:
		var n := 0
		var mats := materials_of(copy)
		for m: Material in (mats if not mats.is_empty() else [null]):
			var shader: Shader = m.shader if m is ShaderMaterial else null
			var what = shader if shader != null else (m if m != null else copy.get_class())
			var lit := copy.layers if copy.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else 0
			var key := [what, copy is MultiMeshInstance3D or copy is CPUParticles3D, lit, copy.cast_shadow]
			if not built.has(key):
				built[key] = true
				n += PROGRAM_CODE + (shader.code.length() if shader != null else 0)
		code.append(n)
		code_total += n


## The kinds one frame draws from kind `from` on, up to the one returned: with small shaders new under the mix, `limit`
## characters of their code at most but one kind of them at least; with a larger one (over MOST_CODE) that kind alone;
## and with kinds that build nothing, MOST of them all at most.
func _frame_end(from: int, limit: int) -> int:
	var i := from
	var sum := 0
	while i < copies.size() and i - from < MOST and sum <= MOST_CODE:
		if i > from and code[i] > 0 and (code[i] > MOST_CODE or sum > 0 and sum + code[i] > limit):
			break
		sum += code[i]
		i += 1
	return i


## How far the warm-up ahead has gone, 0 to 1 (the loading screen's strip): by the code of the shaders, a kind that
## builds nothing counted as a little of it.
func progress() -> float:
	var each := PROGRAM_CODE / 10.0
	var part := 0.0
	if not ahead.is_empty() and not copies.is_empty():
		var later := code[shown_from] * stages.size() / float(stages_total) if not stages.is_empty() else 0.0
		part = (code_shown - later + each * shown) / (code_total + each * copies.size())
	return clampf((ahead_total - ahead.size() + part) / maxi(ahead_total, 1), 0.0, 1.0)


## A mix begins: none of its kinds shown yet.
func _begin_mix(m: Array) -> void:
	_hide()
	_mix(m)
	shown = 0
	shown_from = 0
	code_shown = 0
	code_limit = 0


## Hides the kinds the last frame drew.
func _hide() -> void:
	for i in range(shown_from, mini(shown, copies.size())):
		copies[i].visible = false
	if not stages.is_empty():
		copies[shown_from].cast_shadow = stage_cast
		stages = []


## Whether every kind of the mix under way was drawn.
func _all_shown() -> bool:
	return shown >= copies.size() and stages.is_empty()


## Shows what the next frame draws of mix `m`: the kind under way with a program more (_stages), else the next kinds
## (_frame_end; one, named in the log, with one_by_one), or all of them with `at_once`.
func _show_more(m: Array, at_once := false) -> void:
	if not stages.is_empty():
		_stage(m)
	elif at_once:
		_show(m, shown, copies.size())
	elif batch > 0:
		_show(m, shown, mini(shown + batch, copies.size()))
	elif one_by_one:
		Journal.info("view", "warm-up: kind %d: %s" % [shown, _describe(copies[shown])])
		_show(m, shown, shown + 1)
	else:
		_show(m, shown, _frame_end(shown, code_limit))


## Shows kinds `from` to `to` (without it) of mix `m` alone in the hidden view; a large one by itself in _stages.
func _show(m: Array, from: int, to: int) -> void:
	_hide()
	shown_from = from
	shown = to
	stages_total = 0
	for i in range(from, to):
		code_shown += code[i]
		copies[i].visible = true
	if to - from == 1 and code[from] > MOST_CODE:
		stages = _stages(m, copies[from])
		stages_total = stages.size()
		stage_cast = copies[from].cast_shadow
		_stage(m)


## The frames a large kind is drawn in under mix `m`, so that each builds one program, two at most: the shadow it casts
## has a program of its own, and so has each light with a real shadow where the renderer draws it in a pass of its own
## (`passes`; the first beside the lights without one). In one frame the ground's four under two fires stood a GTX 1650
## for 5.4 s (2026-12-16).
func _stages(m: Array, copy: GeometryInstance3D) -> Array:
	var out := []
	var by_sun: bool = m[0] and not m[4]
	var by_fire: bool = passes and m[2] != 0 and copy.layers & fire.light_cull_mask != 0
	var casts := copy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
		or copy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if casts and (by_sun or copy.layers & m[2] != 0):
		out.append(SHADOW)
	if by_fire:
		out.append(FIRE)
		if by_sun:
			out.append(FIRES)
	out.append(WHOLE)
	return out


## Sets mix `m` and the kind shown for the next of its _stages.
func _stage(m: Array) -> void:
	var stage: int = stages.pop_front()
	copies[shown_from].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if stage == SHADOW else stage_cast
	# A sun without a shadow is in the first pass, with the lights without one.
	sun.visible = not m[4] and (not m[0] or stage == SHADOW or stage == WHOLE)
	fire2.visible = m[2] != 0 and stage != FIRE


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


## Times the frame the last kinds were drawn in, notes it when slow and picks how much the next frame may build.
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
			if stages_total > 1:
				what += " frame %d of %d" % [stages_total - stages.size(), stages_total]
		else:
			# The ones drawn for the first time; with none of them (a driver busy with an earlier one), all.
			var new := range(shown_from, shown).filter(func(i: int) -> bool: return code[i] > 0)
			var names := []
			for i: int in (new if not new.is_empty() else range(shown_from, shown)):
				names.append_array(materials_of(copies[i]).map(_shader_name))
			what += (" [%s]" if not new.is_empty() else " built before [%s]") % ", ".join(names)
		if window_named != "":
			what += " and " + window_named
		slow.append([ms, what, built[0], built[1]])
		Journal.info("view", "warm-up: %d ms, %s, %d programs in %d ms" % [roundi(ms), what, roundi(built[0]), roundi(built[1])])
	# A frame that built no program is quick however long it was: under software GL (CI's
	# browser) every frame takes a second or more, and kinds a frame one at a time made
	# the warm-up 126 frames (2026-12-05).
	var quick := ms < QUICK_MS or (gl.size() == 2 and built[0] == 0.0)
	code_limit = MOST_CODE if quick else 0
	if batch > 0:
		batch = clampi(batch * 2 if ms < QUICK_MS else batch / 2, 1, copies.size())


## The warm-up ahead in one line (summary): its time and frames, what the browser's WebGL
## built in it, and the slowest frames.
func _summarize() -> void:
	var total := (Time.get_ticks_usec() - began_us) / 1000000.0
	var line := "Warm-up: %.1f s, %d mixes x %d kinds in %d frames" % [total, ahead_total, copies.size(), frames]
	if beside_ms > 0:
		line += ", %.1f s of it waiting for the engine's threads" % (beside_ms / 1000.0)
	var entries := ShaderEntries.told()
	if entries != "":
		line += "; " + entries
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
	if beside != null:
		if _built_beside():
			beside_ms = (Time.get_ticks_usec() - began_us) / 1000
			_begin()
		return false
	_time_frame()
	var window := _next_window()
	if not _all_shown():
		_show_more(ahead[0], all_at_once)
		return false
	if window:
		return false
	var built: Array = ahead.pop_front()
	done[built] = true
	if not ahead.is_empty():
		_say()
		_begin_mix(ahead[0])
		_show_more(ahead[0], all_at_once)
		return false
	_hide()
	_free_windows()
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
	if not mix_later.is_empty() and not wanted().has(mix_later):
		# The settings asked for it and went back since (a setting tried and put back, the benchmark's
		# cases): it is not built on for nothing, a kind every PACE ms.
		_hide()
		mix_later = []
	var night := _night_now(hurry)
	if mix_later.is_empty():
		mix_later = next_mix(night)
		if mix_later.is_empty():
			_free()
			return
		_hide()
		shown = 0
	var now := Time.get_ticks_msec()
	if not (hurry or rush) and now - drawn_at < PACE:
		return
	if not night and night_mix(mix_later):
		# The player walks on by day: the rest of the night's mix waits (a stop on the move is in the way).
		return
	drawn_at = now
	if viewport == null:
		_build()
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if shown == 0:
		# One kind that builds something a step (code_limit 0), so the stop is short.
		_begin_mix(mix_later)
	elif _all_shown():
		_hide()
		done[mix_later] = true
		mix_later = []
		return
	_show_more(mix_later)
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


## Whether the night is near: from EVENING (the sun's time) till MORNING, and an eclipse told of (fires cast in its
## dark). True without a clock (tests, tools: every
## mix ahead, as before) or before the server's first snapshot set it (RemoteClock.synced).
func night_near() -> bool:
	var clock = game.get("clock")
	if clock == null or not clock.has_method("sun_time") or (clock.has_method("synced") and not clock.synced()):
		return true
	var t: float = clock.sun_time()
	return t >= EVENING or t < MORNING or clock.eclipse_at >= 0.0


## Whether the night's mixes may be built in the game now: a menu or the settings open (`hurry`), the benchmark
## (`rush`), the night near, or the player standing still STILL_S seconds by day (CameraRig.idle).
func _night_now(hurry: bool) -> bool:
	if hurry or rush or night_near():
		return true
	var view = game.get("view")
	var idle = view.get("idle") if view != null else null
	return idle != null and float(idle) >= STILL_S


## Whether a mix the settings need now is not built yet (update builds it).
func pending() -> bool:
	return wanted().any(func(m: Array) -> bool: return not done.has(m))


## The kinds still to build for the mixes the settings need now (the benchmark's line over the screen): none counted
## before the hidden view is made (the first step).
func left() -> int:
	var n := 0
	for m: Array in wanted():
		if not done.has(m):
			n += copies.size() - (shown if m == mix_later else 0)
	return n


## Prints the mix about to be drawn ahead: a phone app that crashes while the shaders are
## built leaves it as the last line of its log (LastLog).
func _say() -> void:
	Journal.info("view", "warm-up: mix %d of %d %s, %d kinds" % [ahead_total - ahead.size() + 1, ahead_total, str(ahead[0]), copies.size()])


## A copy's node, mesh and the shaders of its materials, for the log.
static func _describe(copy: GeometryInstance3D) -> String:
	var mesh: Mesh = null
	if copy is MeshInstance3D or copy is CPUParticles3D:
		mesh = copy.mesh
	elif copy is MultiMeshInstance3D:
		mesh = copy.multimesh.mesh
	return "%s %s layers %d shadow %d [%s]" % [copy.get_class(), mesh.get_class() if mesh != null else "-",
		copy.layers, copy.cast_shadow, ", ".join(materials_of(copy).map(_shader_name))]


## The file of a material's shader, or the name a copy of one was given (TreeVolumes.variant, Main.low_variant).
static func _shader_name(m: Material) -> String:
	if not (m is ShaderMaterial and m.shader != null):
		return m.get_class()
	if m.shader.resource_path != "":
		return m.shader.resource_path.get_file()
	return m.shader.resource_name if m.shader.resource_name != "" else "shader %d chars" % m.shader.code.length()


## Lets the hidden view go.
func _free() -> void:
	if viewport != null:
		viewport.queue_free()
		viewport = null
	copies.clear()
	code.clear()
	stages = []
	shown = 0
	shown_from = 0
	_free_windows()
	if canvas.is_valid():
		RenderingServer.free_rid(canvas)
		canvas = RID()


## A warm-up let go before it ended (the game closed or left during it) frees its canvas item.
func _notification(what: int) -> void:
	# Inline: no method of its own can be called on an object being deleted.
	if what == NOTIFICATION_PREDELETE and canvas.is_valid():
		for w: Array in windows:
			RenderingServer.free_rid(w[0])
		RenderingServer.free_rid(canvas)
