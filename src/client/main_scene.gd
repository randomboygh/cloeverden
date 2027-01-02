extends "res://src/client/main_base.gd"
## The game's scene, part 2 (see main.gd): the interface, the materials and meshes the
## views draw with, and the 3D scene built around the world.

const PlanBlocks := preload("res://src/client/view/marks/plan_blocks.gd")
const TableLock := preload("res://src/shared/content/table_lock.gd")
const Content := preload("res://src/shared/content/content.gd")

## The 3D scene, inside the view's SubViewport, and the snowdrifts of every chunk,
## shown with the snow cover.
var world_root: Node3D
var drifts_root: Node3D
var atlas: Texture2D
var world_mat: ShaderMaterial
## The world shader marked low (2) in the stencil, for what stands in water or snow: the
## boats and their oars, a thing set down in water (a fish trap), the snowdrifts. The
## player's reflection (drawn with no depth test) and silhouette keep off them by that mark,
## and a fire's drawn shadow lies over them lifted (FireShadows.over_low). The other low
## things (chests, campfires, lamps, drops) are drawn with world_mat since 2026-12-15: this
## copy is a Shader of its own, so the browser built its programs apart (some 11 at a
## phone's start), for a silhouette on a chest's lid right in front of the player.
var low_mat: ShaderMaterial
## The look of the blueprint's ghosts (PlanBlocks.ghost_material), for the shaders' warm-up; each ghost has a copy of its own.
var ghost_mat: ShaderMaterial
var water_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var leaves_mat: ShaderMaterial
var leaf_shadow_mat: ShaderMaterial
var bush_mat: ShaderMaterial
var grass_mesh: ArrayMesh
var clump_mesh: ArrayMesh
var disc_mesh: ArrayMesh
var bush_mesh: ArrayMesh
## The trees drawn in 3D (TreeVolumes, tree_volume.gdshader): their crowns,
## their wood (its TUBES copy, its outline the next pass) and their shadows (its CASTER copy).
var volume_mat: ShaderMaterial
var volume_wood_mat: ShaderMaterial
var volume_caster_mat: ShaderMaterial


# --- Setup -----------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	# The interface keeps running while the pause menu stops the game.
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	hud = Hud.new(self)
	layer.add_child(hud)
	hud.set_touch(controls.touch)
	SettingsScript.size_hud(hud, settings.values)
	var over := CanvasLayer.new()
	over.layer = layer.layer
	over.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(over)
	var beside := KitScreen.new(hud)
	over.add_child(beside)
	play_log = PlayLog.new(self)
	death_screen = DeathScreen.new(self)
	beside.add_child(death_screen)
	draw_census = DrawCensus.new(self)
	add_child(draw_census)
	benchmark = Benchmark.new(self)
	add_child(benchmark)
	render_toggles = RenderToggles.new(self)
	add_child(render_toggles)
	freeze_log = FreezeLog.new(self)
	add_child(freeze_log)
	# The buttons' hints over everything, the main menu too (with a mouse).
	var tips := CanvasLayer.new()
	tips.layer = 3
	tips.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tips)
	tips.add_child(ButtonTips.new(self))


## How many of the parts of materials_step are made, and the load of the mods' data (Content.generation) they were made of.
var _materials_made := 0
var _materials_of := -1


## The materials the world is drawn with, what the main menu has not made of them (WorldAhead).
func _build_materials() -> void:
	while materials_step():
		pass


## Makes the next part of the materials and of the meshes the views draw with; false once all are there. Behind the main menu
## a part is a frame's. The mods read again since (one edited or brought in the menu), all are made anew.
func materials_step() -> bool:
	if _materials_of != Content.generation:
		_materials_of = Content.generation
		_materials_made = 0
	var parts: Array[Callable] = [_make_atlas, _make_ground, _make_grass, _make_leaves, _make_trees, _dress_trees, _make_ghost]
	if _materials_made == parts.size():
		return false
	# What the chunk workers read (the barks' numbers, which young trees are drawn) is set here.
	TableLock.begin_change()
	parts[_materials_made].call()
	TableLock.end_change()
	_materials_made += 1
	return true


func _make_atlas() -> void:
	atlas = PixelTextures.build_atlas()
	PixelTextures.set_global("terrain_atlas", atlas)
	hud.set_block_icons(atlas, PixelTextures.TILE, PixelTextures.TILES)


func _make_ground() -> void:
	PixelTextures.set_global("cloud_noise", PixelTextures.build_cloud_noise())
	world_mat = _material(WorldShader)
	var shapes := PackedInt32Array()
	var bits := PackedInt32Array()
	var most := PixelTextures.MOST_MATERIALS
	shapes.resize(most)
	bits.resize(most)
	for m in mini(Mat.TILED, most):
		shapes[m] = Mat.corner_shape[m]
		bits[m] = Mat.shader_bits[m]
	# The barks of the trees are materials to the shader too, like the log; both clear
	# round the player like crowns (TRUNK in world.gdshader).
	if Mat.LOG >= 0 and Mat.LOG < most:
		bits[Mat.LOG] |= Mat.TRUNK
	for m in range(Mat.TILED, mini(PixelTextures.material_count(), most)):
		shapes[m] = Mat.corner_shape[Mat.LOG] if Mat.LOG >= 0 else 0
		bits[m] = Mat.shader_bits[Mat.LOG] | Mat.TRUNK if Mat.LOG >= 0 else 0
	world_mat.set_shader_parameter("corner_shapes", shapes)
	world_mat.set_shader_parameter("material_bits", bits)
	low_mat = _material(low_variant(WorldShader))
	low_mat.set_shader_parameter("corner_shapes", shapes)
	low_mat.set_shader_parameter("material_bits", bits)
	water_mat = _material(WaterShader)


func _make_grass() -> void:
	grass_mat = _material(GrassShader)
	grass_mat.set_shader_parameter("plant_texture", PixelTextures.build_plants())
	grass_mat.set_shader_parameter("season_flowers", float(PixelTextures.PLANTS + Plants.custom_frames()))
	grass_mesh = Foliage.plant_mesh(Foliage.PLANT_W, Foliage.PLANT_H)


func _make_leaves() -> void:
	leaves_mat = _material(LeavesShader)
	var clumps := PixelTextures.build_clumps()
	leaves_mat.set_shader_parameter("clump_texture", clumps)
	leaves_mat.set_shader_parameter("row_reach", PixelTextures.row_reach(PixelTextures.image_of(clumps), PixelTextures.CLUMP))
	leaves_mat.set_shader_parameter("clump_size", Foliage.CLUMP_SIZE)
	leaves_mat.set_shader_parameter("clump_rows", PixelTextures.CLUMP_ROWS)
	leaves_mat.set_shader_parameter("branch_row", PixelTextures.BRANCH_ROW)
	var blossoms := PackedVector3Array()
	blossoms.resize(Trees.BLOSSOMS + 1)
	for s: Dictionary in Trees.SPECIES:
		if s.blossom_slot > 0:
			var c: Color = s.blossom
			blossoms[s.blossom_slot] = Vector3(c.r, c.g, c.b)
	leaves_mat.set_shader_parameter("blossom_colors", blossoms)
	leaf_shadow_mat = _material(LeafShadowShader)
	bush_mat = _material(bush_variant(LeavesShader))
	bush_mat.set_shader_parameter("clump_texture", PixelTextures.build_bush_clumps(Foliage.BUSH_CLUMP))
	bush_mat.set_shader_parameter("clump_size", Foliage.BUSH_CLUMP / 16.0)
	bush_mat.set_shader_parameter("clump_rows", PixelTextures.BUSH_ROWS)
	bush_mat.set_shader_parameter("branch_row", PixelTextures.BUSH_TWIG_ROW)
	var berry_colors := PackedVector3Array()
	for b: Dictionary in Bushes.TYPES:
		var c: Color = b.berries
		berry_colors.append(Vector3(c.r, c.g, c.b))
	bush_mat.set_shader_parameter("berry_colors", berry_colors)
	clump_mesh = Foliage.quad_mesh(Foliage.CLUMP_SIZE, true)
	disc_mesh = Foliage.disc_mesh(Foliage.SHADOW_DISC)
	bush_mesh = Foliage.quad_mesh(Foliage.BUSH_CLUMP / 16.0, true)


func _make_trees() -> void:
	volume_mat = _material(TreeVolumeShader)
	volume_wood_mat = _material(TreeVolumes.variant(TreeVolumeShader, ["TUBES"]))
	volume_wood_mat.next_pass = _material(TreeVolumes.variant(TreeVolumeShader, ["TUBES", "OUTLINE"]))
	volume_caster_mat = _material(TreeVolumes.caster(TreeVolumeShader))


## Their drawings are read now.
func _dress_trees() -> void:
	TreeVolumes.use_materials([volume_mat, volume_wood_mat, volume_caster_mat])


## The look of the blueprint's ghosts, so that its shader is built with the world's (ShaderWarmup), not in the build mode.
func _make_ghost() -> void:
	ghost_mat = PlanBlocks.ghost_material(world_mat)


## The copies of the shaders made (_copy), by the shader and what the copy is.
static var _copies := {}


## A copy of `shader` (world or leaves, which mark what they draw as solid or as a
## crown in the stencil buffer) that marks it low (2), so the player's silhouette
## (sprite_xray) does not show behind it.
static func low_variant(shader: Shader) -> Shader:
	return _copy(shader, "low", _low_code)


## The bushes' copy of `shader` (leaves), low (low_variant). They take the shade of their own shadow at their foot,
## which sets them on the ground; the crowns skip that pass (see leaves.gdshader).
static func bush_variant(shader: Shader) -> Shader:
	return _copy(shader, "low, a bush's", func(code: String) -> String:
		return _low_code(code).replace(", shadows_disabled", "") \
			.replace("const bool LOW_PLANT = false;", "const bool LOW_PLANT = true;"))


static func _low_code(code: String) -> String:
	return code.replace("stencil_mode write, compare_always, 1;", "stencil_mode write, compare_always, 2;") \
		.replace("stencil_mode write, compare_always, 3;", "stencil_mode write, compare_always, 2;")


## The copy `what` of `shader`, its code as `changed` makes it. Kept, so that a scene started again draws with the same one
## and the renderer builds nothing of it anew.
static func _copy(shader: Shader, what: String, changed: Callable) -> Shader:
	var key := [shader, what]
	if not _copies.has(key):
		var copy := Shader.new()
		copy.code = changed.call(shader.code)
		copy.resource_name = "%s %s" % [shader.resource_path.get_file(), what]
		_copies[key] = copy
	return _copies[key]


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


func _build_scene() -> void:
	if sky.sun == null:
		sky.build(world_root)
	view.build_camera()
	sound.build(world_root)
	instruments = InstrumentsScript.new(self, world_root)

	drifts_root = Node3D.new()
	drifts_root.visible = false
	world_root.add_child(drifts_root)
	player = PlayerScript.new()
	player.body.world = world
	player.body.clock = clock
	character.body = player.body
	world_root.add_child(player)
	# A guess from the laid-out columns; the exact spot is found once the ground is made.
	player.position = (Vector3(gen.spawn_guess) + Vector3(0.5, 0.0, 0.5)) * CELL
	view.look_at_player()

	tracks = TracksScript.new()
	tracks.world = world
	world_root.add_child(tracks)
	footfalls = Footfalls.new(tracks)

	creatures = CreaturesScript.new()
	creatures.tracks = tracks
	creatures.world = world
	creatures.clock = clock
	creatures.perf = perf
	world_root.add_child(creatures)
	ice_view = IceViewScript.new(self)
	world_root.add_child(ice_view)
	ai_debug = AiDebugScript.new(self)
	world_root.add_child(ai_debug)
	others = OthersScript.new(self)
	others.perf = perf
	world_root.add_child(others)
	sign_labels = SignLabelsScript.new(self)
	world_root.add_child(sign_labels)
	sign_labels.watch(placed)
	wall_mirrors = WallMirrorsScript.new(self)
	world_root.add_child(wall_mirrors)
	wall_mirrors.watch(placed)
	boats = BoatsScript.new(self)
	world_root.add_child(boats)
	creatures.boats = boats
	player.perf = perf

	effects = EffectsScript.new()
	effects.world = world
	effects.perf = perf
	world_root.add_child(effects)
	effects.air = AirEffectsScript.new(self, effects)
	effects.add_child(effects.air)
	effects.water = WaterEffectsScript.new(self, effects)
	effects.add_child(effects.water)
	effects.nature = NatureEffectsScript.new(self, effects)
	effects.add_child(effects.nature)
	# Over the 3D view in its own viewport, so the grade takes it as the land.
	effects.wall = RainWall.new(self, effects)
	view.viewport.add_child(effects.wall)
	effects.dive = DiveView.new(self)
	view.viewport.add_child(effects.dive)
	effects.near = NearAir.new(self, effects)
	view.viewport.add_child(effects.near)
	fight_fx = FightFx.new(self)
	view.viewport.add_child(fight_fx)
	effects.trees = TreeHitsScript.new(self, effects)
	effects.add_child(effects.trees)
	effects.bushes = BushBrushScript.new(self, effects)
	effects.add_child(effects.bushes)
	effects.meteor = MeteorView.new(self, effects)
	effects.add_child(effects.meteor)
	effects.whales = WhaleView.new(self, effects)
	effects.add_child(effects.whales)
	player.body.whales = effects.whales.solid
	effects.splashes = RainSplashes.new(self, effects)
	effects.add_child(effects.splashes)
	effects.land_steam = Steam.new(self, effects)
	effects.add_child(effects.land_steam)
	effects.hot_springs = HotSprings.new(self, effects)
	effects.add_child(effects.hot_springs)
	tracks.strode.connect(effects.bushes.stride)
	creatures.effects = effects
	creatures.sky = sky
	creatures.player = player
	fire_shadows = FireShadowsScript.new(self)
	world_root.add_child(fire_shadows)
	sun_rays = SunRaysScript.new(self)
	world_root.add_child(sun_rays)
	cursor = CursorScript.new()
	cursor.world = world
	world_root.add_child(cursor)
	aim_marks = AimMarks.new()
	world_root.add_child(aim_marks)
	world_root.add_child(LandView.new(self))
	peace_view = PeaceView.new(self)
	world_root.add_child(peace_view)
	plan_view = PlanView.new(self)
	world_root.add_child(plan_view)
	_connect_chunks()
	_reach(Phase.WORLD)


## Hands what the streamer finds to the modules that show it (ChunkStreamer's signals,
## REND-11): the streamer reaches into none of them.
func _connect_chunks() -> void:
	chunks.counted.connect(perf.set_chunks)
	if hud.minimap != null:
		chunks.painted.connect(hud.minimap.paint_chunk)
		chunks.touched.connect(hud.minimap.touch)
	chunks.glows_found.connect(effects.set_glows)
	chunks.lights_found.connect(effects.set_lights)
	chunks.tree_felled.connect(effects.trees.fall)
	chunks.trees_drawn.connect(props.seat_hung)
	props.rehung.connect(sign_labels.renew)
	props.rehung.connect(wall_mirrors.renew)
	chunks.cell_changed.connect(props.on_cell_changed)
	chunks.cell_changed.connect(peace_view.on_cell_changed)
	chunks.painted.connect(peace_view.on_painted)
	placed.added.connect(peace_view.on_thing)
	placed.removed.connect(peace_view.on_thing)
	chunks.chunk_freed.connect(peace_view.on_freed)
	chunks.chunk_freed.connect(props.hide_drops)
	chunks.chunk_freed.connect(props.hide_fed)
	chunks.chunk_shown.connect(props.floor_shade.on_shown)
	chunks.chunk_freed.connect(props.floor_shade.on_freed)
	chunks.boxes_refit.connect(peace_view.refit)
	chunks.boxes_refit.connect(props.refit_boxes)
	chunks.boxes_refit.connect(effects.skin.refit)
	effects.skin.setup(chunks, world)
	chunks.ground_kept.connect(effects.skin.on_ground)
	chunks.cell_changed.connect(effects.skin.on_cell_changed)
	chunks.chunk_freed.connect(effects.skin.on_freed)
	chunks.boxes_refit.connect(plan_view.things.refit_boxes)
	chunks.part_fitted.connect(effects.reach_layers.fit_part)
	effects.reach_layers.standing.assign([chunks.standing_in, props.standing_in])
