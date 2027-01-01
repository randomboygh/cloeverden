extends "res://tests/unit/test_case.gd"
## The client view: the pixel view, tracks, the level cut, light maps, the edge haze, auto quality
## and the global textures. Its other topics have files of their own: view_trees, view_build,
## view_sprites, view_camera, view_effects, view_creatures and sound.

const ShuttersLook := preload("res://src/client/view/models/shutters_look.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const CaveLayers := preload("res://src/client/world/cave_layers.gd")
const FireShadows := preload("res://src/client/view/light/fire_shadows.gd")
const EdgeHaze := preload("res://src/client/world/edge_haze.gd")
const AutoQuality := preload("res://src/client/ui/settings/auto_quality.gd")
const FramePace := preload("res://src/client/view/shaders/frame_pace.gd")
const SettingsScript := preload("res://src/client/ui/settings/settings.gd")
const Others := preload("res://src/client/view/figures/others.gd")
const AimMarks := preload("res://src/client/view/marks/aim_marks.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const Trample := preload("res://src/client/world/trample.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SkyScript := preload("res://src/client/view/light/sky.gd")
const FloorShadeMesh := preload("res://src/client/view/light/floor_shade_mesh.gd")
const ShaderEntries := preload("res://src/client/view/shaders/shader_entries.gd")
const ShaderWarmup := preload("res://src/client/view/shaders/shader_warmup.gd")
const ShaderQueue := preload("res://src/client/view/shaders/shader_queue.gd")
const WorldAhead := preload("res://src/client/view/shaders/world_ahead.gd")
const BuildQueue := preload("res://src/client/view/shaders/build_queue.gd")
const Calm := preload("res://src/client/common/calm.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Tracks := preload("res://src/client/world/tracks.gd")
const Footfalls := preload("res://src/client/world/footfalls.gd")
const Drifts := preload("res://src/client/world/drifts.gd")
const IceView := preload("res://src/client/view/effects/ice_view.gd")
const Placing := preload("res://src/shared/world/drifts.gd")
const ChunkStreamer := preload("res://src/client/world/chunk_streamer.gd")


## Settings that keep values alone, for AutoQuality.
class FakeSettings:
	var values := {}
	var applied := 0

	func apply() -> void:
		applied += 1

	func save() -> void:
		pass


## The game as AutoQuality asks it whether a frame counts, its own tree and HUD too; `card`: a card covers the world.
class FakeCoveredGame:
	extends RefCounted
	var settings
	var hud
	var menu = null
	var warmup = null
	var character = null
	var ready_to_play := true
	var current_scene = self
	var card := false

	func get_tree():
		return self

	func card_covers() -> bool:
		return card


## The link and the game's parts the others' view asks of, for the own balloon.
class FakeLink:
	var welcome := {"id": 5}

	func my_id(none := -1) -> int:
		return int(welcome.get("id", none))


class FakeGame:
	var link := FakeLink.new()
	var hud = null
	var player = null
	var view = null


## A world with every chunk there, its ground 4 cells high, that counts the heights asked
## of it (EdgeHaze.land_height); the game's parts the edge fog asks of.
class FakeLand:
	var sea_level := 1
	var asked := 0

	func chunk_at(_x: int, _z: int) -> Object:
		return self

	func ground_height(_x: float, _z: float) -> float:
		asked += 1
		return 4.0


## The view and the game the sun is built by (Sky.build).
class FakeSkyView:
	var CAMERA_HEIGHT := 48.0


class FakeSkyGame:
	var view := FakeSkyView.new()
	var effects = null
	var player = null


## The lights' real shadows as Effects.casting tells them, for the moon giving its up (Sky.moon_yields).
class FakeCasting:
	var on := true

	func casting(_player) -> bool:
		return on


class FakeWarmSky:
	var shadows := true
	var hide_dark := true
	var ever_light: OmniLight3D = null
	var moon_yields := true
	var moon_gives := true

	func sun_shadows() -> bool:
		return shadows


class FakeWarmGame:
	var sky := FakeWarmSky.new()
	var effects := {"shadows": true}


## The page's part of ShaderQueue and WorldAhead (tools/web_programs.js): what is asked for while `on` is put off, `build`
## builds it. `most` is what `behind` was told last, -1 at full speed (`begin`).
class FakePage:
	var on := false
	var asking := false
	var died := false
	var most := -1
	var unseen := false
	var building := false
	var asked := 0
	var built := 0
	var failed := 0
	var forced := 0
	var skipped := 0
	var began := 0.0
	var ended := 0.0
	var held := 0.0
	var weight := 0.0
	var done := 0.0
	var kept := 0
	var early := 0
	var used := 0
	var others := 0
	var shipped := false
	var light := false
	## What it was told: how often a loading began and a world was there, and whether the game has more to do behind the menu.
	var begins := 0
	var keeps := 0
	var works := false

	func begin() -> void:
		most = -1
		begins += 1

	func behind(ms: int, also := false) -> void:
		most = ms
		works = also

	func keep() -> void:
		keeps += 1

	func left() -> int:
		return asked - built

	func ask(n: int) -> void:
		asked += n if on else 0
		weight = asked

	func build(n: int) -> void:
		built += n
		done = built


class FakeChunks:
	var unseen := false
	var near := 0

	func near_left() -> int:
		return near


## A warm-up of 30 kinds under two mixes as ShaderQueue drives it; each frame of its own (step) asks for `brings` programs.
class FakeAsker:
	var page: FakePage
	var copies := []
	var drawn := []
	var gone := false
	var brings := 0
	var started := []
	var left := 0
	## For WorldAhead: the mixes the settings need, the windows' shaders still to be drawn, and how often it drew nothing.
	var mixes := [["day"], ["night"]]
	var windows := 0
	var rests := 0

	func _init(p: FakePage) -> void:
		page = p
		copies.resize(30)

	func wanted() -> Array:
		return mixes

	func ask(apart := false) -> Array:
		windows = 2 if apart else 0
		gone = false
		return mixes

	func ask_window() -> bool:
		windows -= 1
		return windows >= 0

	func rest() -> void:
		rests += 1

	func ask_for(mix: Array, from: int, count: int) -> void:
		drawn.append([mix[0], from, count])
		page.ask(5)

	func leave() -> void:
		gone = true

	func start(software: bool, anew: bool, built: bool) -> void:
		started.append([software, anew, built])
		left = 2

	func again() -> void:
		started.append("again")
		left = 2
		brings = 0

	func step() -> bool:
		page.ask(brings)
		left -= 1
		return left == 0


## The main scene as WorldAhead finds it in the menu: `parts` of the materials to make, the sky and the settings.
class FakeMenuGame:
	var parts := 0
	var world_root := Node3D.new()
	var sky := FakeMenuSky.new()
	var settings := FakeMenuSettings.new()

	## Longer than a microsecond, as the real ones are: WorldAhead tells by their time that it had begun.
	func materials_step() -> bool:
		OS.delay_usec(5)
		parts -= 1
		return parts >= 0


class FakeMenuSky:
	var sun = null

	func build(root: Node3D) -> void:
		sun = DirectionalLight3D.new()
		root.add_child(sun)


class FakeMenuSettings:
	var applied := 0

	func apply() -> void:
		applied += 1


## The client's clock as the warm-up reads it: the sun's time, and whether the server's first snapshot came.
class FakeNightClock:
	var t := 0.5
	var ok := true
	var eclipse_at := -1.0
	var snow := 0.0
	var snowing := 0.0

	func sun_time() -> float:
		return t

	func synced() -> bool:
		return ok


class FakeStill:
	var idle := 0.0


class FakeNightGame:
	var sky := FakeWarmSky.new()
	var effects := {"shadows": true}
	var clock := FakeNightClock.new()
	var view := FakeStill.new()


class FakeFaceChunks:
	var haze: Material = null

	func haze_material() -> Material:
		return haze


class FakeFaceGame:
	var world_mat := ShaderMaterial.new()
	var low_mat := ShaderMaterial.new()
	var water_mat := ShaderMaterial.new()
	var ghost_mat := ShaderMaterial.new()
	var chunks := FakeFaceChunks.new()


class FakeHazeGame:
	var world := FakeLand.new()
	var world_root := Node3D.new()
	var sky = null
	var view = null


func run() -> void:
	_test_pixel_view()
	_test_season_flowers()
	_test_sun_heads()
	_test_crops_stand()
	_test_tracks()
	_test_tracks_wash()
	_test_tracks_skates()
	_test_chips()
	_test_drifts()
	_test_torn_ice()
	_test_hidden()
	_test_cave_layers()
	_test_cut_afloat()
	_test_things_shown()
	_test_other_bundles()
	_test_light_maps()
	_test_shutters_look()
	_test_edge_haze()
	_test_auto_quality()
	_test_frame_pace()
	_test_own_balloon()
	_test_others_come_and_go()
	_test_others_safe()
	_test_names_hidden()
	_test_global_textures()
	_test_noise_texels()
	_test_shadow_decoy()
	_test_ever_light()
	_test_night_mixes_later()
	_test_warmup_frames()
	_test_warmup_stages()
	_test_shader_queue()
	_test_world_ahead()
	_test_build_queue()
	_test_shader_entries()
	_test_shaders_anew()
	_test_dark_sun()
	_test_drift_mesh()
	_test_faces_as_drawn()
	_test_moon_yields()
	_test_plant_shadow_twins()
	_test_moon_casters()
	_test_snowy_night_lamps()


func _test_pixel_view() -> void:
	var screens := [Vector2(1280, 720), Vector2(1366, 768), Vector2(1920, 1080), Vector2(2532, 1170),
		Vector2(1170, 2532), Vector2(2400, 1008), Vector2(375, 667), Vector2(3840, 2160)]
	var whole := true
	for screen in screens:
		var view: Array = PixelView.layout(screen)
		var scale: float = view[0]
		var image: Vector2i = view[1]
		var covered := Vector2(image * scale)
		whole = whole and image.x % 2 == 0 and image.y % 2 == 0 \
			and covered.x >= screen.x and covered.y >= screen.y \
			and covered.x - screen.x < 2 * scale and covered.y - screen.y < 2 * scale \
			and absf(image.y - PixelView.TARGET_HEIGHT) <= PixelView.TARGET_HEIGHT * 0.25
	_check(whole, "low-res image is scaled by a whole number and covers the screen")
	# On a computer each pixel size is a scale of its own on a common window (it was not:
	# a fraction of the height rounded two sizes to the same scale).
	for height in [960, 1009, 1080, 1440]:
		var scales := []
		for k in [0.75, 0.875, 1.0, 1.25, 1.5]:
			scales.append(PixelView.layout(Vector2(1920, height), PixelView.TARGET_HEIGHT / k)[0])
		var apart := true
		for i in range(1, scales.size()):
			apart = apart and scales[i] > scales[i - 1]
		_check(apart, "every pixel size differs on a %d px window: %s" % [height, scales])
	_check(PixelView.layout(Vector2(1200, 2608), PixelView.TARGET_HEIGHT, true)[0]
		== PixelView.layout(Vector2(2608, 1200), PixelView.TARGET_HEIGHT, true)[0],
		"a phone shows the world as large held either way")
	# Any phone shows as many cells across as the reference one, by a fraction of a scale.
	var phones := [Vector2(1200, 2608), Vector2(1080, 2400), Vector2(720, 1600), Vector2(1440, 3200)]
	var across := true
	for screen in phones:
		var view: Array = PixelView.layout(screen, PixelView.TARGET_HEIGHT, true)
		var image: Vector2i = view[1]
		var covered: Vector2 = Vector2(image) * float(view[0])
		across = across and absi(image.x - 172) <= 2 and covered.x >= screen.x and covered.y >= screen.y
	_check(across, "every phone shows as many cells across as the reference one")
	_check(is_equal_approx(PixelView.camera_size(360), 22.5), "16 pixels per world unit")
	# A cell's top and its south wall both cover 16 x 16 pixels on screen.
	var top := PixelView.screen_plane(Vector3(3, 2, 5)) - PixelView.screen_plane(Vector3(3, 2, 4))
	var wall := PixelView.screen_plane(Vector3(3, 1, 5)) - PixelView.screen_plane(Vector3(3, 2, 5))
	_check(top == Vector2(0, 1) and wall == Vector2(0, 1), "top and wall of a cell are equally tall on screen")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var on_grid := true
	for i in 50:
		var p := Vector3(rng.randf_range(-100, 100), rng.randf_range(0, 20), rng.randf_range(-100, 100))
		var c := PixelView.screen_plane(PixelView.snap(p)) * PixelView.PIXELS_PER_UNIT
		on_grid = on_grid and absf(c.x - roundf(c.x)) < 0.001 and absf(c.y - roundf(c.y)) < 0.001
		on_grid = on_grid and PixelView.snap(p).distance_to(p) < 0.06
	_check(on_grid, "snapped points land on whole pixels")
	# A view ray through a pixel passes every point drawn on that pixel.
	var cell := Vector3(10.5, 4.0, 20.25)
	var ray: Array = PixelView.view_ray(PixelView.screen_plane(cell), Vector2.ZERO, 30.0)
	var t: float = (ray[0].y - cell.y) / -ray[1].y
	_check((ray[0] + ray[1] * t).distance_to(cell) < 0.001, "view ray hits the point under the pixel")
	var sun := Vector3(-0.3, 0.7, 0.5).normalized()
	_check(PixelView.light_dir(sun).is_equal_approx(sun), "the default view keeps the sun where it is")
	# A shader whose copies differ in render_mode (tree_volume: only CASTER is unshaded) is lit; one all unshaded is not.
	var copies := ShaderMaterial.new()
	copies.shader = Shader.new()
	copies.shader.code = "shader_type spatial;\n#ifdef CASTER\nrender_mode unshaded;\n#else\nrender_mode cull_disabled;\n#endif\n"
	var plain := ShaderMaterial.new()
	plain.shader = Shader.new()
	plain.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\n"
	_check(not PixelView._material_unshaded(copies) and PixelView._material_unshaded(plain),
		"a shader is unshaded only when all its render_modes are")
	# A turned and tilted camera: rays still hit what is drawn under them, boxes hold
	# what their meshes draw, shadows fall where they fall in the default view, and
	# the camera shows the point it is put over in the middle.
	var turned := true
	var box := AABB(Vector3(-3, 1, 7), Vector3(4, 6, 2))
	for view: Vector2 in [Vector2(PI / 12.0, 0.0), Vector2(PI * 0.75, 0.25), Vector2(-PI / 3.0, -0.5)]:
		PixelView.set_view(view.x, view.y)
		PixelView.box_views = [PixelView.view_of(view.x, view.y)]
		ray = PixelView.view_ray(PixelView.screen_plane(cell), Vector2.ZERO, 30.0)
		t = (ray[0].y - cell.y) / -ray[1].y
		turned = turned and (ray[0] + ray[1] * t).distance_to(cell) < 0.001
		var drawn := PixelView.sheared_box(box, 0.0).grow(0.001)
		for i in 8:
			turned = turned and drawn.has_point(PixelView.shear(box.get_endpoint(i)))
		var foot := Vector3(4, 2, 9)
		var tip := foot + Vector3(0, 3, 0)
		var lit := PixelView.light_dir(sun)
		var hit := PixelView.shear(tip) - lit * (3.0 / lit.y)
		# In the default view the shadow of the tip lands 3 units of height north too.
		var fall := Vector3(tip.x - sun.x * 3.0 / sun.y, foot.y, tip.z - sun.z * 3.0 / sun.y - 3.0)
		turned = turned and hit.is_equal_approx(PixelView.shear(fall))
		var middle := PixelView.camera_transform(Vector2(5, -2)).origin
		turned = turned and PixelView.plane_of(Vector2(middle.x, middle.z)).is_equal_approx(Vector2(5, -2))
		turned = turned and PixelView.screen_dir(PixelView.world_dir(Vector2(0.3, -1))).is_equal_approx(Vector2(0.3, -1))
	PixelView.set_view(0.0, 0.0)
	PixelView.box_views = [PixelView.view_of(0.0, 0.0)]
	_check(turned, "a turned and tilted view draws, picks, culls and shades consistently")
	# The lit edges keep their side of the sky until the light is well past its border.
	var sky = SkyScript.new(null)
	var sides := []
	for azimuth: float in [-20.0, -29.0, -31.0, -20.0, -15.0, 60.0, -115.0]:
		sky._light_side(azimuth)
		sides.append(sky.light_side)
	_check(sides == [0, 0, 7, 7, 0, 1, 5], "the lit edges of the cells turn with the light without flicker")
	# The surf's waves come oftener the rougher the sea, which follows the weather's wind
	# slowly, and their clock never jumps.
	var calm = SkyScript.new(null)
	var storm = SkyScript.new(null)
	calm.update_surf(0.0, 0.0)
	storm.update_surf(0.0, SkyScript.SEA_STORM_WIND)
	for i in 100:
		calm.update_surf(0.1, 0.0)
		storm.update_surf(0.1, SkyScript.SEA_STORM_WIND)
	_check(is_equal_approx(calm.surf_clock, 10.0 / SkyScript.SURF_PERIOD)
		and is_equal_approx(storm.surf_clock, 10.0 / SkyScript.SURF_PERIOD_STORM)
		and calm.sea_rough == 0.0 and storm.sea_rough == 1.0,
		"the surf's waves come every %.1f s on a calm sea, every %.1f s in a storm (%.2f, %.2f waves)" % [
		SkyScript.SURF_PERIOD, SkyScript.SURF_PERIOD_STORM, calm.surf_clock, storm.surf_clock])
	var was: float = calm.surf_clock
	calm.update_surf(1.0, SkyScript.SEA_STORM_WIND)
	var step: float = calm.surf_clock - was
	_check(calm.sea_rough > 0.0 and calm.sea_rough < 0.1 and step > 0.0 and step < 0.2,
		"a wind rising makes the sea rougher only slowly, its waves never jump (%.3f, %.3f)" % [calm.sea_rough, step])
	calm.surf_clock = SkyScript.SURF_WRAP - 0.01
	calm.update_surf(0.5, 0.0)
	_check(calm.surf_clock >= 0.0 and calm.surf_clock < 0.1, "the surf's clock goes back round long before a float blurs it")
	# The wind's own waves on the water: raised within seconds by a gust, still there well after it.
	var water = SkyScript.new(null)
	water.wind_now = Vector2(0.0, SkyScript.WAVE_WIND.y)
	water.update_waves(0.0)
	_check(water.wave_rough == 1.0, "the first look at the water has the waves of the wind blowing at once (%.2f)" % water.wave_rough)
	water.wind_now = Vector2.ZERO
	var most := 0.0
	for i in 60:
		was = water.wave_rough
		water.update_waves(1.0 / 60.0)
		most = maxf(most, was - water.wave_rough)
	_check(water.wave_rough > 0.8 and most < 0.005,
		"a second after the gust the water is still rough, no frame calms it much (%.2f, %.4f a frame)" % [water.wave_rough, most])
	for i in 60 * 30:
		water.update_waves(1.0 / 60.0)
	_check(water.wave_rough < 0.03, "half a minute of calm smooths it (%.3f)" % water.wave_rough)
	water.wind_now = Vector2(SkyScript.WAVE_WIND.y, 0.0)
	for i in 60 * 4:
		water.update_waves(1.0 / 60.0)
	_check(water.wave_rough > 0.8 and water.wave_rough <= 1.0, "a gale raises the waves within seconds (%.2f)" % water.wave_rough)
	water.wind_now = Vector2.ZERO
	water.update_waves(100.0)
	_check(water.wave_rough == 0.0, "a long step never takes them past the wind's (%.3f)" % water.wave_rough)


## Snowdrifts: banks along the open foot of a wall, the biggest on its lee (east), none
## on a slope's top, and a collar round a tree's trunk on level open ground.
func _test_drifts() -> void:
	var w := WorldData.new(12, Vector2i(16, 16))
	var ground := 7
	for z in 16:
		for x in 16:
			for y in ground:
				w.set_cell(x, y, z, Mat.DIRT)
	var bare: Array = Drifts.build(w)
	var buf := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	_check(Placing._walls(w, buf, rng, 0, 0, 16, 16) == 0, "no banks without a wall")
	for z in range(2, 14):
		for y in 2:
			w.set_cell(8, ground + y, z, Mat.STONE)
	var banks := Placing._walls(w, buf, rng, 0, 0, 16, 16)
	_check(banks >= 6, "banks along both sides of a wall (%d)" % banks)
	var east := 0.0
	var west := 0.0
	for i in range(0, buf.size(), 12):
		var x: float = buf[i + 3] / WorldData.CELL
		_check(absf(x - 8.5) < 0.6 and absf(buf[i + 7] - ground * WorldData.CELL) < 0.01, "a bank lies on the wall's face, on the ground")
		if x > 8.5:
			east += buf[i + 5]
		else:
			west += buf[i + 5]
	_check(east > west, "the banks on the lee are higher (%.2f > %.2f)" % [east, west])
	_check(Placing._trunks(w, buf, rng, 0, 0, 16, 16) == 0, "no collars without trees")
	for y in 4:
		w.set_cell(3, ground + y, 3, Mat.LOG)
	w.add_tree(3, 3, 0)
	_check(Placing._trunks(w, buf, rng, 0, 0, 16, 16) == 1, "a collar round a trunk")
	w.set_cell(3, ground, 4, Mat.DIRT)
	_check(Placing._trunks(w, buf, rng, 0, 0, 16, 16) == 0, "none where the ground by the trunk is not level")
	var all: Array = Drifts.build(w)
	_check(all[0] > bare[0], "the chunk's drifts take the banks (%d > %d)" % [all[0], bare[0]])
	# REND-101: built a band of rows at a time, the bands make the same drifts.
	var joined := PackedFloat32Array()
	var count := 0
	for b in Drifts.BANDS:
		var band: Array = Drifts.build_band(w, 0, 0, 16, b)
		count += band[0]
		joined.append_array(band[1])
	var sums := [0.0, 0.0]
	for i in all[1].size():
		sums[0] += all[1][i]
		sums[1] += joined[i] if i < joined.size() else 0.0
	_check(count == all[0] and joined.size() == all[1].size() and is_equal_approx(sums[0], sums[1]),
		"the chunk's drifts band by band are the same drifts (%d of %d)" % [count, all[0]])


## Wood chips (Tracks.chips): a patch in the map with its bare ground, kept by a foot's print, laid
## again when the window comes back to it, cleared after CHIP_DAYS of the game's days.
func _test_chips() -> void:
	var w := WorldData.new(8, Vector2i(4, 4))
	for z in 4:
		for x in 4:
			w.set_cell(x, 0, z, Mat.DIRT)
	var t := Tracks.new()
	t.world = w
	t._ready()
	var at := Vector3(1.0, WorldData.CELL, 1.0)
	t.chips(at, 20, 1.0, Vector2(1, 0), 0.5)
	_check(t._chips.size() == 1, "a patch of chips is kept")
	var texels: Array = t._chips[0][3] if t._chips.size() == 1 else []
	var chips := 0
	var bare := 0
	for c: Vector3i in texels:
		var px := t.image.get_pixel(posmod(c.x, Tracks.MAP), posmod(c.y, Tracks.MAP))
		chips += 1 if roundi(px.b * 255.0) > Tracks.CHIP_BARE else 0
		bare += 1 if roundi(px.b * 255.0) == Tracks.CHIP_BARE else 0
	_check(chips >= 20 and bare > 20, "chips and the bare ground round them are in the map (%d, %d)" % [chips, bare])
	var one: Vector3i = texels[0] if not texels.is_empty() else Vector3i.ZERO
	t.leave(Vector3((one.x + 0.5) / Tracks.TEXELS, WorldData.CELL, (one.y + 0.5) / Tracks.TEXELS), Vector2(0, 1), true, true, 1.0)
	_check(t._living.size() == 1, "a print beside the chips")
	_check(Tracks._is_chip(t.image.get_pixel(posmod(one.x, Tracks.MAP), posmod(one.y, Tracks.MAP))),
		"a foot leaves the chips lying")
	t.focus = Vector3(Tracks.REACH * 3.0, 0.0, 0.0)
	t._follow()
	t.focus = Vector3.ZERO
	t._follow()
	_check(Tracks._is_chip(t.image.get_pixel(posmod(one.x, Tracks.MAP), posmod(one.y, Tracks.MAP))),
		"chips are laid again when the player comes back")
	t.days += Tracks.CHIP_DAYS + 0.01
	t._expire()
	_check(t._chips.is_empty() and not Tracks._is_chip(t.image.get_pixel(posmod(one.x, Tracks.MAP), posmod(one.y, Tracks.MAP))),
		"chips are gone after their days")
	t.free()


## A print in the sand the surf runs up carries how far up from the waterline it lies (Tracks.WASH),
## for the shader to wash it off with the waves that run over it; one farther up, or not at
## the sea's level, carries none.
func _test_tracks_wash() -> void:
	var w := WorldData.new(8, Vector2i(48, 16))
	w.sea_level = 2
	for z in 16:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.STONE)
			w.set_cell(x, 2, z, Mat.DIRT if x < 24 else Mat.WATER)
			if x >= 24:
				w.chunk_at(x, z).natural[(2 << 8) | ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)] \
					|= WorldData.SEA_WATER
	var t := Tracks.new()
	t.world = w
	t._ready()
	var b_at := func(cx: float) -> int:
		var feet := Vector3(cx * WorldData.CELL, 3.0 * WorldData.CELL, 8.5 * WorldData.CELL)
		return t._wash(feet, feet)
	var near: int = b_at.call(21.5)
	var nearer: int = b_at.call(23.25)
	_check(near >= Tracks.WASH and absf((near - Tracks.WASH) / Tracks.WASH_STEP - 2.5) < 0.15,
		"a print two and a half cells up the beach carries its distance from the waterline (%d)" % near)
	_check(nearer >= Tracks.WASH and nearer < near, "nearer the water, a shorter distance (%d)" % nearer)
	_check(b_at.call(8.5) == 0, "a print beyond the surf's reach carries none")
	t.leave(Vector3(21.5 * WorldData.CELL, 3.0 * WorldData.CELL, 8.5 * WorldData.CELL), Vector2(0, 1), true, true, 1.0)
	var texels: PackedInt32Array = t._living[-1][2] if not t._living.is_empty() else PackedInt32Array()
	var b := roundi(t.image.get_pixel(texels[0] % Tracks.MAP, texels[0] / Tracks.MAP).b * 255.0) if not texels.is_empty() else 0
	_check(b >= Tracks.WASH and not Tracks._is_chip(t.image.get_pixel(texels[0] % Tracks.MAP, texels[0] / Tracks.MAP)) if not texels.is_empty() else false,
		"a print left in the surf's sand is marked to be washed (%d)" % b)
	t.free()


## Skates on ice (Tracks.skate) leave lines a texel wide: coasting two side by side, pushing one a stride that runs out
## to its foot's side, the feet in turn. The others' skates do as one's own (Others._leave_prints); boots leave prints.
func _test_tracks_skates() -> void:
	var w := WorldData.new(8, Vector2i(48, 16))
	for z in 16:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.WATER)
	w.water_frozen = true
	var t := Tracks.new()
	t.world = w
	t._ready()
	var at := Vector3(2.0, (1.0 + w.ice_top(4, 1, 8)) * WorldData.CELL, 4.0)
	_check(t._kind(at) == Tracks.ICE, "the frozen water is ice (%d)" % t._kind(at))
	# How far each line of the last bit lies from the way, in texels (north less than 0).
	var aside := func() -> Array:
		var rows := {}
		for packed: int in (t._living_snow[-1][2] if not t._living_snow.is_empty() else PackedInt32Array()):
			rows[packed / Tracks.MAP - floori(at.z * Tracks.TEXELS)] = true
		return rows.keys()
	var gait := [0.0, false]
	var step := Vector3(Tracks.SCRATCH_STEP, 0.0, 0.0)
	t.skate(at, at + step, false, gait)
	var gap := Tracks.SKATE_GAP * Tracks.TEXELS
	_check(t._living_snow.size() == 2 and aside.call().size() == 1 and absf(absf(aside.call()[0]) - gap) <= 1.0 and gait == [0.0, false],
		"coasting draws two lines, one blade's each side (%s)" % [aside.call()])
	var most := 0
	var least := 0
	for i in ceili(2.0 * Tracks.SKATE_STRIDE / Tracks.SCRATCH_STEP):
		t.skate(at + step * i, at + step * (i + 1), true, gait)
		for row: int in aside.call():
			most = maxi(most, row)
			least = mini(least, row)
	var out := Tracks.SKATE_SPREAD * Tracks.TEXELS
	_check(most >= out - 1.5 and most <= out + 1.0 and least <= 1.5 - out and least >= -out - 1.0,
		"pushing, a line runs out to each foot's side in turn (%d..%d texels)" % [least, most])
	# Another player over the same ice, on skates and in boots.
	var others := Others.new()
	others.game = OthersGame.new()
	others.game.tracks = t
	others.game.world = w
	var one := {"figure": Skater.new(), "feet": Footfalls.new(t), "col": Vector2i(4, 8)}
	one.feet.rest(at)
	var laid: int = t._living_snow.size()
	var on := at + step * 1.5
	others._leave_prints(one, on, true, true, false, 0.05)
	_check(t._living_snow.size() == laid + 2 and one.feet.at == on, "another player's skates leave their two lines (%d)" % (t._living_snow.size() - laid))
	one.figure.on = false
	others._leave_prints(one, on + step * 1.5, true, true, true, 0.05)
	_check(t._living_snow.size() == laid + 2, "in boots a step so short leaves nothing")
	others._leave_prints(one, on + Vector3(Footfalls.STRIDE * 1.1, 0.0, 0.0), true, true, true, 0.05)
	_check(t._living_snow.size() == laid + 3 and one.feet.left, "and a stride one boot's print")
	others.game.free()
	others.free()
	t.free()


## What Others._leave_prints asks of the game and of a figure.
class OthersGame:
	extends Node
	var tracks
	var world
	var clock = null


class Skater:
	var on := true

	func skating() -> bool:
		return on


## Footprints: stone takes them only under a roof (the dust of a cave floor); a print is
## a kind, a level and a time in the map of the ground, cleared when its time is over and
## when the player has gone so far that its place comes back as other ground.
func _test_tracks() -> void:
	var w := WorldData.new(8, Vector2i(4, 4))
	for z in 4:
		for x in 4:
			w.set_cell(x, 0, z, Mat.STONE)
	var t := Tracks.new()
	t.world = w
	t._ready()
	var feet := Vector3(0.75, WorldData.CELL, 0.75)
	t.leave(feet, Vector2(0, 1), true, true, 1.0)
	_check(t._living.is_empty(), "no prints on stone in the open")
	w.set_cell(1, 3, 1, Mat.STONE)
	t.leave(feet, Vector2(0, 1), true, true, 1.0)
	_check(t._living.size() == 1, "prints on the stone floor of a cave")
	var texels: PackedInt32Array = t._living[0][2] if t._living.size() == 1 else PackedInt32Array()
	_check(texels.size() == 5, "a boot is five texels (%d)" % texels.size())
	var first := texels[0] if not texels.is_empty() else 0
	var mark := t.image.get_pixel(first % Tracks.MAP, first / Tracks.MAP)
	var r := roundi(mark.r * 255.0)
	_check(r >> 5 == Tracks.DUST and r & 31 == 1, "the print names its kind and level (%d)" % r)
	t.elapsed += Tracks.LIFE[Tracks.DUST] + 1.0
	t._expire()
	_check(t._living.is_empty() and t.image.get_pixel(first % Tracks.MAP, first / Tracks.MAP).r == 0.0,
		"a print is cleared when its time is over")
	t.leave(feet, Vector2(1, 0), false, false, 1.0)
	_check(t._living.size() == 1, "a paw print on the cave floor")
	t.focus = Vector3(Tracks.REACH * 3.0, 0.0, 0.0)
	t._follow()
	var any := false
	for packed: int in t._living[0][2]:
		any = any or t.image.get_pixel(packed % Tracks.MAP, packed / Tracks.MAP).r > 0.0
	_check(not any, "the map is cleared where the player has gone far from")
	# Falling snow fills prints in snow sooner than their life: they age on a faster clock.
	t.focus = Vector3.ZERO
	t._follow()
	t.snow = 1.0
	t.leave(Vector3(1.75, WorldData.CELL, 0.25), Vector2(0, 1), true, true, 1.0)
	_check(t._living_snow.size() == 1, "a print in snow ages on the snow's clock")
	var in_snow: PackedInt32Array = t._living_snow[0][2] if t._living_snow.size() == 1 else PackedInt32Array()
	var rims := 0
	for packed: int in in_snow:
		rims += 1 if t.image.get_pixel(packed % Tracks.MAP, packed / Tracks.MAP).b > 0.5 else 0
	_check(rims > 5 and rims < in_snow.size(), "a print in snow has a rim of snow round it (%d of %d)" % [rims, in_snow.size()])
	_check(t._kind(Vector3(1.75, 2.3 * WorldData.CELL, 0.25)) == Tracks.SNOW and t._kind(Vector3(1.75, 4.5 * WorldData.CELL, 0.25)) == Tracks.NONE,
		"feet up on a snowdrift over a level high leave a print in its snow; feet far over the ground none")
	t.snowing = 1.0
	t._process(Tracks.LIFE[Tracks.SNOW] / (1.0 + Tracks.FILL) + 1.0)
	_check(t._living_snow.is_empty(), "a blizzard fills a print in snow before its life is over")
	# Grass is trodden down by the same strides, on any ground (trample.gd).
	var tr = t.trample
	tr.focus = Vector3.ZERO
	tr._follow()
	w.set_cell(1, 3, 1, Mat.AIR)
	t.focus = Vector3.ZERO
	t._follow()
	var trodden: int = tr._living.size()
	var printed: int = t._living.size()
	t.leave(feet, Vector2(1, 0), true, true, 1.0)
	_check(tr._living.size() == trodden + 1 and t._living.size() == printed,
		"a stride treads the grass, though the stone takes no print")
	var trod: PackedInt32Array = tr._living[-1][2] if not tr._living.is_empty() else PackedInt32Array()
	_check(trod.size() >= 8, "a person treads a disc of grass (%d texels)" % trod.size())
	var centre := Vector2i(posmod(floori(feet.x * Trample.TEXELS), Trample.MAP), posmod(floori(feet.z * Trample.TEXELS), Trample.MAP))
	var push: Color = tr.image.get_pixelv(centre)
	var g := roundi(push.g * 255.0)
	_check(push.a > 0.5 and g / Trample.DIRS >= 2 and g % Trample.DIRS in [0, 1, Trample.DIRS - 1],
		"the middle of the path is laid hard the way it was walked, east (%d)" % g)
	tr.elapsed += Trample.LIFE + 2.0
	tr._expire()
	_check(tr._living.is_empty() and tr.image.get_pixelv(centre).a == 0.0, "trodden grass stands up again")
	# On the water a swimmer or a boat parts the lilies (Trample.part): pushed straight aside,
	# hardest on the path, and a texel passed again keeps its strength.
	var swim := Vector3(1.0, feet.y, 1.0)
	tr.part(swim, Vector2(0, 1), 0.5)
	var at_map := func(x: float, z: float) -> Color:
		return tr.image.get_pixel(posmod(floori(x * Trample.TEXELS), Trample.MAP), posmod(floori(z * Trample.TEXELS), Trample.MAP))
	var east: Color = at_map.call(1.3, 1.0)
	var west: Color = at_map.call(0.7, 1.0)
	var near: Color = at_map.call(1.05, 1.0)
	var ge := roundi(east.g * 255.0)
	var gw := roundi(west.g * 255.0)
	_check(east.a > 0.5 and ge % Trample.DIRS == 0 and gw % Trample.DIRS == Trample.DIRS / 2,
		"a lane on the water is pushed aside, east of the path east, west of it west (%d, %d)" % [ge, gw])
	_check(roundi(near.g * 255.0) / Trample.DIRS == 3 and ge / Trample.DIRS < 3, "the lilies on the path are pushed hardest")
	tr.part(Vector3(1.3, feet.y, 1.0), Vector2(0, 1), 0.5)
	_check(roundi(at_map.call(1.05, 1.0).g * 255.0) / Trample.DIRS == 3, "a pad pushed hard a moment ago keeps its push when passed again")
	# A pad glides aside, never jumps: passed again half way out it goes on from there.
	_check(Trample.parted(0.0) == 0.0 and absf(Trample.parted(Trample.PART_IN) - 1.0) < 0.001
		and Trample.parted(Trample.LIFE) < 0.001, "a parted pad starts home, is out after PART_IN and back by LIFE")
	_check(absf(Trample.parted(Trample.gliding(0.4)) - 0.4) < 0.01, "gliding undoes parted")
	var half: Color = at_map.call(0.7, 1.0)
	var gh := roundi(half.g * 255.0)
	tr.elapsed += Trample.PART_IN * 0.5
	var before: float = Trample.parted(tr._age(half)) * float(gh / Trample.DIRS)
	tr.part(Vector3(0.75, feet.y, 1.0), Vector2(0, 1), 0.5)
	var again: Color = at_map.call(0.7, 1.0)
	var ga := roundi(again.g * 255.0)
	var after: float = Trample.parted(tr._age(again)) * float(ga / Trample.DIRS)
	_check(ga % Trample.DIRS == gh % Trample.DIRS and absf(after - before) < 0.25,
		"a pad passed again while gliding keeps its way and goes on from where it is (%.2f, %.2f)" % [before, after])
	# A floating lantern reads the same push at its place (Trample.parted_at): out east of the path, none a level up.
	var drift: Vector2 = tr.parted_at(Vector3(1.3, feet.y, 1.0))
	_check(drift.x > 0.1 and absf(drift.y) < 0.01 and tr.parted_at(Vector3(1.3, feet.y + 3.0, 1.0)) == Vector2.ZERO,
		"a floating lantern east of a boat's path drifts east, as the lilies there (%s)" % drift)
	tr.elapsed += Trample.LIFE + 2.0
	_check(tr.parted_at(Vector3(1.3, feet.y, 1.0)) == Vector2.ZERO, "a parted lantern floats back by LIFE")
	tr._expire()
	_check(tr._living.is_empty(), "parted lilies float back")
	# A new print and its trodden grass go to the renderer within SOON, not with the next
	# FLUSH: the print shows the moment the foot comes down.
	w.set_cell(1, 3, 1, Mat.STONE)
	t._process(Tracks.FLUSH)
	tr.step(Trample.FLUSH)
	t.leave(feet, Vector2(1, 0), true, true, 1.0)
	t._process(Tracks.SOON * 0.5)
	tr.step(Trample.SOON * 0.5)
	_check(t._dirty and tr._dirty, "maps just sent wait a moment for the next print")
	t._process(Tracks.SOON * 0.5)
	tr.step(Trample.SOON * 0.5)
	_check(not t._dirty and not tr._dirty, "a new print and its grass are sent within SOON (%s, %s)" % [t._dirty, tr._dirty])
	t.free()


## The cut finds earth that hides the player from the camera: the near wall of a
## ravine running diagonally across the view, not a wall the head looks over.
func _test_hidden() -> void:
	var cs := ChunkStreamer.new(null)
	cs.world = WorldData.new(12, Vector2i(32, 32))
	# Ground up to level 7 except a ravine one cell wide along x == z, floor level 1.
	for z in 32:
		for x in 32:
			for y in (1 if x == z else 7):
				cs.world.set_cell(x, y, z, Mat.STONE)
	_check(cs._hiding_level(16, 1, 16) == 3, "the near wall of a diagonal ravine hides the player")
	# Two levels deep: the head shows over the wall.
	cs.world = WorldData.new(12, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			for y in (1 if x == z else 3):
				cs.world.set_cell(x, y, z, Mat.STONE)
	_check(cs._hiding_level(16, 1, 16) == -1, "a wall the head looks over does not cut the view")
	# A trench running north to south: open toward the camera in the default view, its
	# side wall in front of the player once the camera is turned a quarter.
	cs.world = WorldData.new(12, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			for y in (1 if x == 16 else 7):
				cs.world.set_cell(x, y, z, Mat.STONE)
	var along := cs._hiding_level(16, 1, 16)
	PixelView.set_view(PI / 2.0, 0.0)
	var across := cs._hiding_level(16, 1, 16)
	PixelView.set_view(0.0, 0.0)
	_check(along == -1 and across == 3, "the cut finds what hides the player in a turned view")
	# Slopes lay their tiles by the step the camera is nearest to, which holds still
	# while it turns or tilts between steps (rest_view in common.gdshaderinc).
	var rest := PixelView.rest_of(0.3, 0.1)
	var turned := PixelView.rest_of(0.5, -0.2)
	_check(rest.is_equal_approx(Vector3(0.0, -1.0, 1.0)), "a slight turn keeps the slopes' rest view")
	_check(turned.is_equal_approx(Vector3(-sqrt(0.5), -sqrt(0.5), 1.25)), "past halfway the slopes take the next step's view")


## The sounds load (loops looping), nothing sounds before the browser lets it, the
## hands' work sounds by what it strikes, and a piece of music stays in its range.
## The view in layers: behind the player and below their feet all stays; in front the
## first slices keep the density, then fade out over the stretch; the levels over the
## head the same; on a diagonal view a step along either axis is a slice.
func _test_cave_layers() -> void:
	var up := PixelView.up
	PixelView.up = Vector2(0.0, -1.0)
	var base := Vector3i(10, 20, 10)
	var fade := Vector4i(1, 2, 1, 4)
	var at := func(dx: int, dy: int, dz: int) -> float: return CaveLayers.share(base + Vector3i(dx, dy, dz), base, fade, 0.5)
	_check(at.call(0, 0, -3) == 1.0 and at.call(0, 1, -1) == 1.0 and at.call(3, 0, 0) == 1.0,
		"layers: behind and beside the player all stays")
	_check(at.call(0, -1, 5) == 1.0, "layers: the floor in front stays (the line at the feet)")
	_check(at.call(0, 0, 1) == 0.5 and at.call(0, 1, 2) == 0.25 and at.call(0, 0, 3) == 0.0,
		"layers: slices in front fade out past the first")
	_check(at.call(0, 2, -2) == 1.0 and at.call(0, 9, 0) == 1.0, "layers: over the player and behind all stays")
	_check(at.call(0, 0, 1) == 0.5 and at.call(0, 2, 1) == 0.25 and at.call(0, 4, 1) == 0.0,
		"layers: levels in front fade out up from the line past the first")
	_check(CaveLayers.share(base + Vector3i(0, 1, 1), base, fade, 0.5, 2) == 1.0
		and CaveLayers.share(base + Vector3i(0, 2, 1), base, fade, 0.5, 2) == 0.5,
		"layers: the line at the head keeps the legs whole")
	_check(at.call(0, 2, 2) == 0.25, "layers: the less of the two")
	_check(is_equal_approx(CaveLayers.layer_share(1, -2, 4, 0.5), 0.125) and CaveLayers.layer_share(2, -2, 4, 0.5) == 0.0,
		"layers: first layers below 0 start the fade before the first")
	_check(CaveLayers.share(base + Vector3i(0, 0, -2), base, fade, 0.5, 0, 3) == 0.5
		and CaveLayers.share(base + Vector3i(0, 0, -3), base, fade, 0.5, 0, 3) == 1.0
		and CaveLayers.share(base + Vector3i(0, -1, -2), base, fade, 0.5, 0, 3) == 1.0,
		"layers: the cut moved back thins the slices behind the player, not below the line")
	PixelView.up = Vector2(-1.0, -1.0).normalized()
	_check(at.call(1, 0, 0) == 0.5 and at.call(1, 0, 1) == 0.25, "layers: a diagonal view slices diagonally")
	_test_ceiling_tapped()
	PixelView.up = up


class _LayerSettings:
	func layer_fade() -> Vector4i:
		return Vector4i(0, 1, 0, 1)

	func layer_density() -> float:
		return 0.25

	func layer_line() -> int:
		return 1

	func layer_back() -> int:
		return 3


## Which of the things set down are drawn (ChunkStreamer.shows_thing, as layer_keeps in layers.gdshaderinc has them): none
## over the cut; in the view in layers those it leaves alone, and of those it thins out the player's own room behind
## their slice, no floor between.
## The level the cut goes by (ChunkStreamer.level_kept): a jump leaves it, water and a boat take it up with the body.
func _test_cut_afloat() -> void:
	var body := Body.new()
	body.on_ground = false
	_check(ChunkStreamer.level_kept(20, 21, body) == 20 and ChunkStreamer.level_kept(20, 17, body) == 17
		and ChunkStreamer.level_kept(20, 23, body) == 22, "a jump leaves the cut, a fall takes it down, a climb in the air a level behind")
	body.swimming = true
	_check(ChunkStreamer.level_kept(15, 16, body) == 16, "come up from a dive the cut is at the swimmer's own level")
	body.swimming = false
	body.afloat = true
	_check(ChunkStreamer.level_kept(15, 16, body) == 16, "in a boat too")
	# The water's surface round the swimmer, in the cell over the feet's, stays whole by the settings the game starts with.
	var s = SettingsScript.new(null)
	var base := Vector3i(10, 16, 10)
	var whole := func(from: Vector3i) -> bool:
		return CaveLayers.share(base + Vector3i(0, 1, 0), from, s.layer_fade(), s.layer_density(), s.layer_line(), s.layer_back()) == 1.0
	_check(whole.call(base) and not whole.call(base - Vector3i(0, 1, 0)), "the layers leave the water round a swimmer")
	if s is Node:
		s.free()


func _test_things_shown() -> void:
	var up := PixelView.up
	PixelView.up = Vector2(0.0, -1.0)
	var s = load("res://src/client/world/chunk_streamer.gd").new({"settings": _LayerSettings.new()})
	s.world = _flat(24)
	s.cut_level = 30
	var shown := func(dx: int, dy: int, dz: int) -> bool: return s.shows_thing(Vector3i(10 + dx, 1 + dy, 10 + dz))
	_check(shown.call(0, 5, 4) and not shown.call(0, 30, 0), "all is drawn under the cut, nothing over it")
	s.layers_on = true
	s.layer_base = Vector3i(10, 1, 10)
	_check(shown.call(0, 0, 5) and shown.call(0, 6, -4), "layers: what stands at the feet in front and what is far behind are drawn")
	_check(not shown.call(0, 1, 1) and not shown.call(0, 3, 4), "layers: what is before the player and over their feet is not")
	_check(shown.call(0, 1, 0) and shown.call(0, 3, -2), "layers: of their own room, behind them, it is")
	s.world.set_cell(10, 4, 8, Mat.STONE)
	_check(not shown.call(0, 4, -2) and shown.call(1, 4, -2), "layers: on the storey over that room it is not")
	PixelView.up = up


## In the view in layers the dark slice over the wall at the back of a tunnel is the tunnel's ceiling to a finger, from
## whichever side the camera looks: the rock over the first open cell toward the eye. Rock all the way, a hollow open to
## the sky, a crown and one too high are none. (PixelView.up is put back by _test_cave_layers.)
func _test_ceiling_tapped() -> void:
	var w := WorldData.new(40, Vector2i(24, 24))
	for z in 24:
		for x in 24:
			for y in 12:
				w.set_cell(x, y, z, Mat.STONE)
	# A tunnel along x at z 10, two high (its head's level 5), a wider hall three high at its end, a pit to the sky.
	for x in range(4, 10):
		w.set_cell(x, 4, 10, Mat.AIR)
		w.set_cell(x, 5, 10, Mat.AIR)
	for y in range(4, 7):
		for z in range(8, 12):
			w.set_cell(14, y, z, Mat.AIR)
	for y in range(4, 12):
		w.set_cell(19, y, 10, Mat.AIR)
	PixelView.up = Vector2(0.0, -1.0)
	_check(CaveLayers.ceiling_at(w, Vector3i(6, 5, 9), 3) == Vector3i(6, 6, 10), "the slice over the wall behind is the tunnel's ceiling")
	_check(CaveLayers.ceiling_at(w, Vector3i(6, 5, 7), 3) == Vector3i(6, 6, 10) and CaveLayers.ceiling_at(w, Vector3i(6, 5, 6), 3) == null,
		"so is the slice farther up, as far as the hand reaches")
	_check(CaveLayers.ceiling_at(w, Vector3i(6, 5, 11), 3) == null and CaveLayers.ceiling_at(w, Vector3i(11, 5, 10), 3) == null,
		"the wall before the player and the tunnel's end have none")
	_check(CaveLayers.ceiling_at(w, Vector3i(14, 5, 7), 3) == Vector3i(14, 7, 8), "a hall's is as high as it goes")
	_check(CaveLayers.ceiling_at(w, Vector3i(19, 5, 9), 3) == null and CaveLayers.ceiling_at(w, Vector3i(19, 5, 9), 9) == null,
		"a pit under the sky has none")
	w.set_cell(5, 6, 10, Mat.LEAVES)
	_check(CaveLayers.ceiling_at(w, Vector3i(5, 5, 9), 3) == null, "a crown is no ceiling")
	PixelView.up = Vector2(1.0, 0.0)
	_check(CaveLayers.ceiling_at(w, Vector3i(10, 5, 10), 3) == Vector3i(9, 6, 10), "seen from the west the tunnel's east end has it")
	PixelView.up = Vector2(-1.0, -1.0).normalized()
	_check(CaveLayers.ceiling_at(w, Vector3i(6, 5, 9), 3) == Vector3i(7, 6, 10), "on a diagonal view it is a step along the diagonal")


## A world of other bundles after this one (the scene started again: static vars stay):
## once forgotten, the atlas's colours and the meshers' materials are the new numbering's,
## so the biomes' tints of sand stay sand's and do not turn it purple (2026-11-02).
func _test_other_bundles() -> void:
	var before := Content.BUNDLES.duplicate()
	var full: Array = Mods.resolve(Mods.all()).order
	Mods.activate(full)
	PixelTextures.forget()
	var sand := Mat.index("resources:sand")
	var own := PixelTextures.tint(sand)
	# A set without one mod that comes before sand, so sand's number moves, when there is one.
	var fewer: Array = full
	for mod: String in Mods.available():
		if mod == "core" or mod == "resources":
			continue
		var without: Array = Mods.resolve(full.filter(func(b: String) -> bool: return Mods.mod_of(b) != mod)).order
		Mods.activate(without)
		if Mat.index("resources:sand") >= 0 and Mat.index("resources:sand") != sand:
			fewer = without
			break
	Mods.activate(fewer)
	var moved := Mat.index("resources:sand")
	PixelTextures.forget()
	MeshFaces.forget()
	_check(moved >= 0 and PixelTextures.tint(moved).is_equal_approx(own) and MeshFaces.LEAVES == Mat.LEAVES
		and MeshFaces.WATER == Mat.WATER and MeshFaces.covers_table()[Mat.AIR] == 0,
		"after other bundles sand keeps its colour at its new number (%d -> %d) and the meshers their materials" % [sand, moved])
	Mods.activate(before)
	PixelTextures.forget()
	MeshFaces.forget()


## The maps the drawn fire shadows look up (FireShadows._map_blockers): a shut door keeps
## the light out up its whole height, a window lets it through, an open door too.
func _test_light_maps() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var door: Dictionary = placed.put("tools:door", Vector3i(10, 4, 10))
	placed.put("tools:window_1x2", Vector3i(14, 5, 10))
	_check(not Placed.lets_light(door) and Placed.lets_light(placed.things[-1]), "a window lets the light through, a door not")
	var shadows = FireShadows.new()
	shadows.game = {"placed": placed}
	var m := {"origin": Vector2i(0, 0), "level": 4, "data": PackedByteArray()}
	m.data.resize(FireShadows.MAP * FireShadows.MAP_ROWS_TALL)
	shadows._map_blockers(w, m)
	var solid := func(c: Vector3i) -> bool:
		var y: int = c.y - (m.level - FireShadows.BELOW)
		return m.data[(y >> 3) * FireShadows.MAP * FireShadows.MAP + c.z * FireShadows.MAP + c.x] & (1 << (y & 7)) != 0
	_check(solid.call(Vector3i(10, 4, 10)) and solid.call(Vector3i(10, 5, 10)) and not solid.call(Vector3i(10, 6, 10)),
		"a shut door two cells tall keeps the light out of both")
	_check(not solid.call(Vector3i(14, 5, 10)) and not solid.call(Vector3i(14, 6, 10)), "a window lets it through")
	placed.swing(null, door)
	m.data.fill(0)
	shadows._map_blockers(w, m)
	_check(door.open and not solid.call(Vector3i(10, 4, 10)), "an open door lets it through")
	placed.things[-1].shutters = Placed.shutters_of({"id": "tools:carved_shutters_sun", "shut": true})
	m.data.fill(0)
	shadows._map_blockers(w, m)
	_check(solid.call(Vector3i(14, 5, 10)), "a window with its shutters shut does not")
	shadows.free()


## Shutters (ShuttersLook) lie on the wall beside their window open, stand out from it where another opening or its
## shutters or a wall coming up leave no room, and cover the window shut; alike whichever way it is turned.
func _test_shutters_look() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	var on := {"id": "tools:carved_shutters_sun"}
	var word := func(e: Dictionary) -> String: return ShuttersLook.look_of(e, placed, w).get_slice("|", 4)
	var a := placed.put("tools:window_2x2", Vector3i(10, 4, 10), {"shutters": on})
	_check(word.call(a) == "0", "alone on its wall both lie on it")
	var b := placed.put("tools:window_2x2", Vector3i(14, 4, 10), {"shutters": on})
	_check(word.call(a) == "0" and word.call(b) == "0", "two cells between two windows are enough")
	var c := placed.put("tools:window_2x2", Vector3i(17, 4, 10))
	_check(word.call(b) == "0", "one beside a window with none too")
	c.shutters = Placed.shutters_of(on)
	_check(word.call(b) == "2" and word.call(c) == "1", "one between two with shutters is not: %s %s" % [word.call(b), word.call(c)])
	c.shutters = Placed.shutters_of({"id": on.id, "back": true})
	_check(word.call(b) == "0" and word.call(c) == "0", "on the two sides of the wall they are not in each other's way")
	w.set_cell(9, 4, 11, Mat.STONE)
	_check(word.call(a) == "1", "a wall coming up beside it")
	# The same along the other axis, a window turned: its unturned west is the north.
	var d := placed.put("tools:window_2x2", Vector3i(30, 4, 30), {"turn": 1, "shutters": on})
	placed.put("tools:door", Vector3i(31, 4, 32), {"turn": 1})
	_check(word.call(d) == "2", "a door right beside a window turned: %s" % [word.call(d)])
	for kind: String in ["window", "window_1x2", "window_2x1", "window_2x2", "window_3x2"]:
		var plain := VoxelProps.prop(kind)
		var size := ShuttersLook.window_size("tools:" + kind)
		var shut = ShuttersLook.hung(plain, "tools:carved_shutters_vine||0|1|0")
		var open = ShuttersLook.hung(plain, "tools:carved_shutters_vine||0|0|0")
		var covered := true
		for x in size.x:
			for y in size.y:
				covered = covered and shut.voxels.has(Vector3i(x, y, 8)) and not open.voxels.has(Vector3i(x, y, 8))
		_check(covered and open.voxels.has(Vector3i(-1, 0, 8)) and open.voxels.has(Vector3i(size.x, 0, 8)), "leaves of the size of %s" % kind)


## The fog over the chunks not built (EdgeHaze): a missing chunk's fog is whole at once,
## a built one's dissolves over DISSOLVE and is dropped; the quad covers the fog and a
## chunk round it, on the plane of the ground.
func _test_edge_haze() -> void:
	var amounts := {}
	var a := Vector2i(0, 0)
	var b := Vector2i(1, 0)
	_check(EdgeHaze.step(amounts, [a, b] as Array[Vector2i], 0.0) and amounts == {a: 1.0, b: 1.0},
		"the chunks missing are covered whole at once")
	EdgeHaze.step(amounts, [a] as Array[Vector2i], EdgeHaze.DISSOLVE * 0.5)
	_check(amounts[a] == 1.0 and is_equal_approx(amounts[b], 0.5), "a chunk built dissolves: %s" % [amounts])
	EdgeHaze.step(amounts, [a] as Array[Vector2i], EdgeHaze.DISSOLVE)
	_check(amounts == {a: 1.0}, "and is dropped once clear")
	_check(EdgeHaze.cover([a, b]) == Rect2i(-1, -1, 4, 3), "the quad covers the fog and a chunk round it")
	var mesh := EdgeHaze.build_mesh(Rect2i(0, 0, 1, 1), 1.0)
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ok := verts.size() == 6
	for v in verts:
		ok = ok and v.y == 1.0 and v.x >= 0.0 and v.x <= 8.0 and v.z >= 0.0 and v.z <= 8.0
	_check(ok, "one quad over the chunks, on the plane of the ground")
	# A frame with nothing changed asks little (2026-12-02: the land's 25 heights and the look
	# over the screen's chunks, every frame, were some 0.12 ms of an idle frame's 1.1 on a PC).
	var g := FakeHazeGame.new()
	var haze := EdgeHaze.new(g)
	_check(is_equal_approx(EdgeHaze.land_height(g.world, Vector2i(3, -2)), 4.0 * EdgeHaze.CELL) and g.world.asked == 25,
		"the plane follows the mean of the ground of the 25 chunks round")
	g.world.asked = 0
	var built := {}
	for z in range(-12, 13):
		for x in range(-12, 13):
			built[Vector2i(x, z)] = true
	var at := Vector2(1.0, 1.0)
	var half := Vector2(10.0, 10.0)
	haze.update(built, at, half, 0.0, 7)
	# Taken away with the count of changes kept: a look over the chunks would see it missing.
	built.erase(Vector2i(0, 0))
	haze.update(built, at, half, 0.0, 7)
	haze.update(built, at, half, 0.0, 7)
	_check(not haze.node.visible, "with no fog the chunks are not looked over again while nothing changed")
	_check(g.world.asked < 75, "nor the land round about in the same chunk: %d heights in 3 frames" % g.world.asked)
	haze.update(built, at, half, 0.0, 8)
	_check(haze.node.visible, "a change of the chunks built is looked over: the missing one is covered")
	var asked: int = g.world.asked
	haze.update(built, at + Vector2(EdgeHaze.CHUNK * EdgeHaze.CELL, 0.0), half, 0.0, 8)
	_check(g.world.asked == asked + 25, "and the land again in another chunk")
	g.world_root.free()


## The graphics quality the game picks itself: the steps run from «высокое» through
## «среднее» to «низкое»; slow windows step down, a minute of fast ones tries a step up,
## a try that slows the game is taken back and becomes the ceiling.
func _test_auto_quality() -> void:
	var high: Dictionary = SettingsScript.QUALITIES[2]
	_check(AutoQuality.step_values(0, high) == high, "the first step is the high preset")
	_check(AutoQuality.step_values(3, high) == SettingsScript.QUALITIES[1], "a step on the way is the medium preset")
	_check(AutoQuality.step_values(AutoQuality.STEPS.size() - 1, high) == SettingsScript.QUALITIES[0],
		"the last step is the low preset")
	for st in AutoQuality.STEPS:
		for k in st:
			_check(high.has(k), "a step changes graphics settings alone: %s" % k)
	# «Качество теней» of five steps (user 2026-12-11): the defaults and the high preset at «высокое», the medium
	# preset at «низкое», the low one off; the switches saved before it come to its steps; «очень высокое» draws the
	# sun's map at 2048 at the least.
	_check(SettingsScript.DEFAULTS.shadow_quality == SettingsScript.SHADOWS_HIGH and high.shadow_quality == SettingsScript.SHADOWS_HIGH
		and SettingsScript.QUALITIES[1].shadow_quality == SettingsScript.SHADOWS_LOW
		and SettingsScript.QUALITIES[0].shadow_quality == SettingsScript.SHADOWS_OFF, "the shadows of the defaults and presets")
	var old := [SettingsScript.old_shadow_quality(false, 2, true), SettingsScript.old_shadow_quality(true, 0, false),
		SettingsScript.old_shadow_quality(true, 1, false), SettingsScript.old_shadow_quality(true, 2, false),
		SettingsScript.old_shadow_quality(true, 3, false), SettingsScript.old_shadow_quality(true, 2, true)]
	_check(old == [0, 1, 1, 2, 2, 3], "the shadow switches saved before come to their step: %s" % [old])
	_check(SettingsScript.map_side(1, SettingsScript.SHADOWS_HIGH) == 1024 and SettingsScript.map_side(0, SettingsScript.SHADOWS_HIGH) == 512
		and SettingsScript.map_side(0, SettingsScript.SHADOWS_VERY_HIGH) == 2048
		and SettingsScript.map_side(3, SettingsScript.SHADOWS_VERY_HIGH) == 4096, "very high shadows draw the sun's map at 2048 at least")
	var s := FakeSettings.new()
	s.values = SettingsScript.DEFAULTS.duplicate()
	s.values.merge(high, true)
	var auto := AutoQuality.new({"settings": s, "hud": null})
	_check(auto.step() == 0, "the defaults are the first step")
	# Behind a card on the whole screen the world is not drawn (Hud.card_covers): such frames are not counted.
	var covered := FakeCoveredGame.new()
	covered.settings = s
	covered.hud = covered
	auto.game = covered
	var counted: Array = [auto._counting()]
	covered.card = true
	counted.append(auto._counting())
	auto.game = {"settings": s, "hud": null}
	# It holds itself: let go of, or it would never be freed.
	covered.hud = null
	covered.current_scene = null
	_check(counted == [true, false], "frames behind a card do not count for the quality chosen by itself: %s" % [counted])
	# The light trees on by default and in every preset, «высокое» too (user 2026-12-11); a file saved before that
	# with them off (v0.5.1241's «высокое») loads them on, else «Авто» found the settings on none of its steps; one
	# saved after keeps the player's «подробные».
	_check(SettingsScript.DEFAULTS.light_trees
		and SettingsScript.QUALITIES.all(func(q: Dictionary) -> bool: return q.light_trees == true),
		"the light trees are on by default and in every preset")
	var was_path: String = SettingsScript.path
	SettingsScript.path = "user://test_light_trees.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("game", "light_trees", false)
	cfg.save(SettingsScript.path)
	var before = SettingsScript.new(null)
	before.load()
	cfg.set_value("game", "light_trees_default", true)
	cfg.save(SettingsScript.path)
	var after = SettingsScript.new(null)
	after.load()
	_check(before.values.light_trees and not after.values.light_trees,
		"the light trees saved off before they were in every preset load on, saved off after stay off")
	DirAccess.remove_absolute(SettingsScript.path)
	SettingsScript.path = was_path
	var slow := auto.down_fps() - 5.0
	var fast := auto.up_fps() + 1.0
	auto.window(slow)
	_check(auto.step() == 0, "one slow window is not enough")
	auto.window(slow)
	_check(auto.step() == 1, "two slow windows step down: %d" % auto.step())
	for i in AutoQuality.DOWN_WINDOWS * 3:
		auto.window(slow)
	_check(auto.step() == 4, "and on: %d" % auto.step())
	var ok := (auto.down_fps() + auto.up_fps()) / 2.0
	for i in AutoQuality.UP_WINDOWS * 2:
		auto.window(ok)
	_check(auto.step() == 4, "between the two it stays")
	for i in AutoQuality.UP_WINDOWS - 1:
		auto.window(fast)
	_check(auto.step() == 4, "not up before a minute")
	auto.window(fast)
	_check(auto.step() == 3, "a minute fast tries a step up")
	auto.window(slow)
	_check(auto.step() == 4 and s.values.auto_ceiling == 4, "a slow window in the try takes it back: %d, ceiling %d" % [auto.step(), s.values.auto_ceiling])
	for i in AutoQuality.UP_WINDOWS * 3:
		auto.window(fast)
	_check(auto.step() == 4, "and it does not go over the ceiling again")
	s.values.pixel_scale = 0
	_check(auto.step() == -1, "a mix of the player's own is no step")
	for i in AutoQuality.DOWN_WINDOWS * 2:
		auto.window(slow)
	_check(s.values.pixel_scale == 0, "and is left alone")
	auto.turn_on()
	_check(auto.step() == 0 and s.values.auto_ceiling == 0 and s.values.auto_quality, "«Авто» picked starts from the top")
	auto.window(auto.down_fps() * AutoQuality.SEVERE - 1.0)
	_check(auto.step() == 1, "one window far too slow steps down at once: %d" % auto.step())


## «Предел FPS → ровно» (optimization row 23): the frames held to a divisor of the screen's rate the device keeps,
## lowered when it is not kept, a try up after a while, back (and a longer wait) when the try fails; the screen's rate
## learnt from the frames' spacing where the system tells none; the old FPS limits taken over.
func _test_frame_pace() -> void:
	_check(FramePace.divisors(60.0) == [60, 30, 20, 15] and FramePace.divisors(120.0) == [120, 60, 40, 30, 24, 20, 17, 15],
		"the divisors of 60 and 120 Hz: %s" % [FramePace.divisors(120.0)])
	var pace := FramePace.new()
	pace.window(30.0)
	_check(pace.cap == 0, "off, nothing is held")
	pace.set_on(true)
	if DisplayServer.screen_get_refresh_rate() <= 0.0:
		# 120 Hz learnt from frames 8.3 ms apart, a few twice as far.
		for i in 40:
			pace.frame(8333 if i % 4 else 16667)
		pace.window(110.0)
		_check(pace.seen_rate == 120.0 and pace.cap == 0, "120 Hz learnt from the frames, 110 FPS kept uncapped: %.0f, %d" % [pace.seen_rate, pace.cap])
	var steps := FramePace.divisors(pace.screen_rate())
	var r: float = steps[0]
	pace.window(r * 0.95)
	_check(pace.cap == 0, "near the screen's rate nothing is held")
	pace.window(steps[2] * 1.1)
	_check(pace.cap == steps[2], "between divisors held to the lower: %d" % pace.cap)
	pace.window(steps[2] * 0.7)
	_check(pace.cap == steps[3], "the cap not kept goes a divisor down: %d" % pace.cap)
	for i in FramePace.TRY_AFTER - 1:
		pace.window(steps[3])
	_check(pace.cap == steps[3], "held until the try")
	pace.window(steps[3])
	_check(pace.cap == steps[2], "a try at the next divisor up: %d" % pace.cap)
	pace.window(steps[2] * 0.8)
	_check(pace.cap == steps[3], "a try not kept goes back: %d" % pace.cap)
	for i in FramePace.TRY_AFTER * 2 - 1:
		pace.window(steps[3])
	_check(pace.cap == steps[3], "the next try waits twice as long")
	pace.window(steps[3])
	pace.window(steps[2])
	_check(pace.cap == steps[2], "a try kept stays: %d" % pace.cap)
	pace.set_on(false)
	_check(pace.cap == 0, "turned off, the cap goes")
	Engine.max_fps = 0
	# Saved before «ровно», 20, 40 and 45: none, 30 and 60 at 0..2.
	var was_path: String = SettingsScript.path
	SettingsScript.path = "user://test_fps_steps.cfg"
	var cfg := ConfigFile.new()
	var got := []
	for old in 3:
		cfg.set_value("game", "fps_limit", old)
		cfg.save(SettingsScript.path)
		var loaded = SettingsScript.new(null)
		loaded.load()
		got.append(SettingsScript.FPS_LIMITS[loaded.values.fps_limit])
	cfg.set_value("game", "fps_steps_default", true)
	cfg.set_value("game", "fps_limit", 1)
	cfg.save(SettingsScript.path)
	var after = SettingsScript.new(null)
	after.load()
	_check(got == [0, 30, 60] and SettingsScript.FPS_LIMITS[after.values.fps_limit] == SettingsScript.STEADY_FPS,
		"the old FPS limits are taken over, a new file keeps «ровно»: %s" % [got])
	# Saved before the maps left out what matters little: what the player hid stays hidden, the rest is added once.
	cfg.set_value("game", "map_hidden", "trail,lairs")
	cfg.save(SettingsScript.path)
	var older = SettingsScript.new(null)
	older.load()
	cfg.set_value("game", "map_hidden_default", true)
	cfg.set_value("game", "map_hidden", "")
	cfg.save(SettingsScript.path)
	var newer = SettingsScript.new(null)
	newer.load()
	_check(older.values.map_hidden == "trail,lairs,parts,decor" and newer.values.map_hidden == "",
		"the small things go off the maps once, and come back as the player asks: «%s», «%s»" % [older.values.map_hidden, newer.values.map_hidden])
	DirAccess.remove_absolute(SettingsScript.path)
	SettingsScript.path = was_path


## A line the player says (their own id from the server, -1 in single player) hangs in a
## balloon over their own head; one of nobody known shows none.
func _test_own_balloon() -> void:
	var others = Others.new()
	others.game = FakeGame.new()
	others.speak(7, "who?")
	_check(others._own.is_empty(), "a line of one not seen makes no balloon")
	others.speak(5, "hello")
	_check(not others._own.is_empty() and others._own.line.visible and others._own.said.text == "hello",
		"the player's own line on a server shows over their head")
	others._own.line.visible = false
	others.speak(-1, "alone")
	_check(others._own.line.visible and others._own.said.text == "alone", "and in single player")
	others.free()


## Another player's figure as the test of its coming and going reads it.
class FakeFigure:
	var position := Vector3.ZERO


## The game's parts Others asks what hides a player of: the drawn chunks, the player looking.
class FakeSeeing:
	var chunks
	var player := FakeFigure.new()
	var world


## A figure comes into sight and goes out of it in half a second, going back from as much as showed; one gone walks on
## the way they went, up to what stops a body; a shape known by name is the same figure.
func _test_others_come_and_go() -> void:
	var one := {"born": 10.0, "gone": INF}
	var half := Others.SHOW_TIME * 0.5
	_check(Others._shown(one, 10.0) == 0.0 and is_equal_approx(Others._shown(one, 10.0 + half), 0.5) and Others._shown(one, 11.0) == 1.0,
		"a figure comes into sight in half a second")
	one.gone = 20.0
	_check(Others._shown(one, 20.0) == 1.0 and is_equal_approx(Others._shown(one, 20.0 + half), 0.5) and Others._shown(one, 21.0) == 0.0,
		"and goes out of it")
	var others = Others.new()
	var seeing := FakeSeeing.new()
	seeing.world = _flat(48)
	others.game = seeing
	var entry := func(x: float, moving: bool) -> Array:
		return [2, "", Vector3(x, 0.5, 5.25), Vector2i(1, 0), ["", ""], 0, moving, false, true, "", 0.0, 0, Vector3.INF]
	var figure := FakeFigure.new()
	one = {"figure": figure, "gone": 5.2, "snaps": [[5.0, entry.call(4.0, true)], [5.1, entry.call(4.2, true)], [5.2, entry.call(4.4, true)]]}
	var on: Vector3 = others._walked_on(one, Vector3(4.4, 0.5, 5.25), 0.25)
	_check(on.is_equal_approx(Vector3(4.9, 0.5, 5.25)), "one gone walks on as they went: %s" % on)
	figure.position = on
	seeing.world.set_cell(10, 1, 10, Mat.STONE)
	on = others._walked_on(one, Vector3(4.4, 0.5, 5.25), 0.35)
	_check(on == figure.position, "not into a wall: %s" % on)
	one.snaps[-1] = [5.2, entry.call(4.4, false)]
	_check(others._walked_on(one, Vector3(4.4, 0.5, 5.25), 0.25) == Vector3(4.4, 0.5, 5.25), "one who stood stays")
	others.people = {1 << 30: one, 7: {"figure": figure}}
	others.known_as(1 << 30, 2)
	_check(others.people.has(2) and is_same(others.people[2], one) and not others.people.has(1 << 30), "a shape known by name is the same figure")
	others.people.clear()
	others.free()


## A figure of a sprite alone.
class FakeDrawn extends Node3D:
	var sprite := MeshInstance3D.new()

	func _init() -> void:
		add_child(sprite)


## One nobody may hit now has a line round their figure for as long (it is seen on them in server_test); the outline of
## the one a weapon is aimed at lets go of a figure freed.
func _test_others_safe() -> void:
	var others = Others.new()
	var figure := FakeDrawn.new()
	var one := {"figure": figure, "born": 1.0, "gone": INF, "safe": false, "contour": null}
	others._draw_contour(one, 9.0)
	_check(one.contour == null, "one who may be hit has no line")
	one.safe = true
	others._draw_contour(one, 9.0)
	var line: MeshInstance3D = one.contour
	_check(line != null and line.get_parent() == figure and not line.visible, "one nobody may hit has it, hidden with their figure")
	others._draw_contour(one, 9.1)
	_check(one.contour == line, "the same one from frame to frame")
	one.safe = false
	others._draw_contour(one, 9.2)
	_check(one.contour == null, "it goes once they may be hit")
	var marks := AimMarks.new()
	marks.outline(figure.sprite)
	_check(marks.outlined() == figure.sprite, "the one aimed at is outlined")
	marks.show_wedge(Vector3.ZERO, Vector2.RIGHT, 5.0, 0.3, 0.5)
	marks.show_arc(Vector3.ZERO, Vector2.RIGHT, 2.0, 0.6, 0.5)
	for given: Array in [[marks._wedge_material, "color"], [marks._arc_material, "color"]]:
		_check(given[0].get_shader_parameter(given[1]) is Vector4,
			"its %s is given as a vector: Android makes a Color linear twice" % given[1])
	figure.free()
	marks._process(0.02)
	_check(marks.outlined() == null, "gone, no more")
	marks.free()
	others.free()


## The name of another player does not show, nor does a tap find them, while a roof, a wall or the ground hides them from
## the eye; a trunk or a post does not, nor the leaves of a crown near by; one's own team shows through all.
func _test_names_hidden() -> void:
	var w := _flat(48)
	var cs := ChunkStreamer.new(null)
	cs.world = w
	cs.cut_level = w.size_y
	var others = Others.new()
	var seeing := FakeSeeing.new()
	seeing.chunks = cs
	others.game = seeing
	# The eye looks from the south (z) and from above.
	var feet := Vector3(20.5, 1.0, 20.5) * WorldData.CELL
	seeing.player.position = feet + Vector3(0.0, 0.0, 4.0) * WorldData.CELL
	var fill := func(x: Array, y: Array, z: Array, m: int) -> void:
		for cy: int in y:
			for cz: int in z:
				for cx: int in x:
					w.set_cell(cx, cy, cz, m)
	_check(not others._hidden(feet), "in the open one is seen")
	fill.call(range(15, 27), [1], [21], Mat.STONE)
	_check(not others._hidden(feet), "behind a low wall too")
	fill.call(range(15, 27), range(1, 6), [21], Mat.STONE)
	_check(others._hidden(feet), "not behind a high one")
	cs.cut_level = 1
	_check(not others._hidden(feet), "but where the view cuts it away")
	cs.cut_level = w.size_y
	fill.call(range(15, 27), range(1, 6), [21], Mat.AIR)
	fill.call([20], range(1, 6), [21], Mat.STONE)
	_check(not others._hidden(feet), "a post does not hide one")
	fill.call([20], range(1, 6), [21], Mat.AIR)
	fill.call(range(15, 27), [4], range(15, 27), Mat.STONE)
	_check(others._hidden(feet), "nor under a roof")
	fill.call(range(15, 27), [4], range(15, 27), Mat.LEAVES)
	_check(not others._hidden(feet), "under a crown near by one is seen")
	seeing.player.position = feet + Vector3(0.0, 0.0, 12.0) * WorldData.CELL
	_check(others._hidden(feet), "under one far off not")
	var of := func(known: bool, mate: bool, behind: int) -> bool: return Others._named({"known": known, "mate": mate, "behind": behind})
	_check(of.call(true, false, 0) and of.call(true, false, 1) and not of.call(true, false, 2) and of.call(true, true, 2) and not of.call(false, false, 0),
		"a name shows of one known and not hidden, of the team always")
	others.people = {3: {"known": false, "mate": false, "behind": 0}, 4: {"known": true, "mate": false, "behind": 2}}
	_check(others.person_at(Vector3.ZERO, Vector3.DOWN).is_empty(), "a tap finds neither a shape nor one behind a wall")
	others.people.clear()
	others.free()


## A global texture replaced lives on a while (Vulkan can still draw with it), and the
## fires' heat map is drawn again in its own texture rather than a new one each time.
func _test_global_textures() -> void:
	var e = Effects.new()
	var first: ImageTexture = e.heat_map(16)
	e.fires.append({"unit": Vector3i(3, 2, 3), "at": Vector3(3.5, 2.0, 3.5)})
	var second: ImageTexture = e.heat_map(16)
	_check(first == second,
		"the heat map is drawn again in the same texture")
	e.free()
	var a := ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_R8))
	var b := ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_R8))
	var c := ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_R8))
	var held := PixelTextures._replaced.size()
	PixelTextures.set_global("heat_map", a)
	PixelTextures.set_global("heat_map", b)
	PixelTextures.set_global("heat_map", c)
	var kept := PixelTextures._replaced.slice(held).map(func(r: Array) -> Texture2D: return r[0])
	_check(kept.has(a) and kept.has(b), "a global texture replaced twice in a row is still held")
	PixelTextures.begin_scene()
	_check(PixelTextures._replaced.any(func(r: Array) -> bool: return r[0] == a),
		"a texture replaced lives on through the next scene")
	for i in PixelTextures.HOLD_SCENES:
		PixelTextures.begin_scene()
	_check(not PixelTextures._replaced.any(func(r: Array) -> bool: return r[0] == a),
		"and goes %d scenes later" % (PixelTextures.HOLD_SCENES + 1))


## The shaders' noise holds the four values they blend between in one texel (noise_at in noise.gdshaderinc, worked out
## here the same way), and gives what the scripts read of it, also over the picture's edges and far off either way.
func _test_noise_texels() -> void:
	var img := PixelTextures.build_cloud_noise().get_image()
	var worst := 0.0
	for i in 400:
		var uv := Vector2(sin(i * 12.9898), cos(i * 78.233)) * (1.0 if i < 200 else 90.0)
		if i < 8:
			uv = Vector2(i & 1, (i >> 1) & 1) + Vector2(0.001, -0.001) * (i - 4)
		var p := uv * 128.0 - Vector2(0.5, 0.5)
		var v := img.get_pixel(int(floor(p.x)) & 127, int(floor(p.y)) & 127)
		p -= p.floor()
		worst = maxf(worst, absf(lerpf(lerpf(v.r, v.g, p.x), lerpf(v.b, v.a, p.x), p.y) - Grass.cloud_sample(uv)))
	_check(img.get_size() == Vector2i(128, 128) and worst < 0.004,
		"a texel of the noise holds its neighbours' values too: %.4f off at most" % worst)


## The sun's decoy on the GPU renderers (Sky._decoy): a shadowed directional light that casts
## and lights nothing, joined to the world before the sun so its empty shadow pass comes first;
## none in Compatibility.
## «Качество теней»: the crowns' and bushes' own sun shadows from «высокое», the tall grass's and the ears' in the
## lights' maps only on «очень высокое» (user 2026-12-11), the lights casting from the grass then alone
## (PixelView.plant_casters); a chunk drawn later takes them as they are.
func _test_plant_shadow_twins() -> void:
	var cs := ChunkStreamer.new(null)
	var tufts := MultiMeshInstance3D.new()
	var crowns := MultiMeshInstance3D.new()
	cs._caster_twin(tufts, PixelView.LAYER_PLANT_CASTER)
	cs._caster_twin(crowns, PixelView.LAYER_SUN_CASTER)
	cs.chunk_nodes[Vector2i.ZERO] = [tufts, crowns]
	var shown := func() -> Array:
		return [crowns.get_node(^"Caster").visible, tufts.get_node(^"Caster").visible, PixelView.plant_casters]
	var before := PixelView.plant_casters
	cs.set_shadows_all(true, false)
	var high: Array = shown.call()
	cs.set_shadows_all(true, true)
	var very_high: Array = shown.call()
	cs.set_shadows_all(false, false)
	var medium: Array = shown.call()
	_check(high == [true, false, 0] and very_high == [true, true, PixelView.LAYER_PLANT_CASTER]
		and medium == [false, false, 0], "the crowns cast from high, the grass only on very high: %s, %s, %s" % [
			high, very_high, medium])
	cs.set_shadows_all(true, false)
	var later := MultiMeshInstance3D.new()
	cs._caster_twin(later, PixelView.LAYER_PLANT_CASTER)
	var bushes := MultiMeshInstance3D.new()
	cs._caster_twin(bushes, PixelView.LAYER_SUN_CASTER)
	_check(not later.get_node(^"Caster").visible and bushes.get_node(^"Caster").visible,
		"a chunk drawn later on high: its bushes cast, its grass not")
	PixelView.plant_casters = before
	for n in [tufts, crowns, later, bushes]:
		n.free()


func _test_shadow_decoy() -> void:
	_check(SkyScript.needs_decoy("mobile") and SkyScript.needs_decoy("forward_plus")
		and not SkyScript.needs_decoy("gl_compatibility") and not SkyScript.needs_decoy("dummy"),
		"the decoy only on the renderers that draw through the RenderingDevice")
	var holder := Node3D.new()
	var sky = SkyScript.new(FakeSkyGame.new())
	sky.build(holder, "mobile")
	var decoy: DirectionalLight3D = sky._decoy
	_check(decoy != null and decoy.get_parent() == holder and decoy.get_index() < sky.sun.get_index(),
		"the decoy joins the world before the sun")
	_check(decoy != null and decoy.shadow_enabled and decoy.shadow_caster_mask == 0 and decoy.light_cull_mask == 0
		and decoy.light_energy == 0.0 and decoy.sky_mode == DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		and decoy.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL,
		"the decoy draws a shadow pass with nothing in it and lights nothing")
	_check(sky.sun.shadow_enabled and sky.sun.shadow_caster_mask == SkyScript.SUN_CASTERS
		and sky.sun.shadow_caster_mask & PixelView.LAYER_PLANT_CASTER == 0, "the sun casts all but the grass")
	holder.free()
	holder = Node3D.new()
	sky = SkyScript.new(FakeSkyGame.new())
	sky.build(holder, "gl_compatibility")
	_check(sky._decoy == null and holder.get_child_count() == 3, "no decoy in Compatibility")
	_check(sky.env.tonemap_mode == Environment.TONE_MAPPER_LINEAR,
		"the light goes to the picture as it is: the browser's programs are built without the other curves (tools/web_programs.js)")
	holder.free()


## On Compatibility a light of no energy is always there (Sky.ever_light), reaching all the world and lighting what a
## torch lights, so nothing is drawn without an omni light beside it and the warm-up builds only the mixes with the
## torch's light (ShaderWarmup.wanted); none on the Mobile renderer.
func _test_ever_light() -> void:
	_check(SkyScript.keeps_ever_light("gl_compatibility") and not SkyScript.keeps_ever_light("mobile")
		and not SkyScript.keeps_ever_light("forward_plus"), "the light of no energy only on Compatibility")
	var holder := Node3D.new()
	var sky = SkyScript.new(FakeSkyGame.new())
	sky.build(holder, "gl_compatibility")
	var ever: OmniLight3D = sky.ever_light
	_check(ever != null and ever.get_parent() == holder and ever.light_energy == 0.0 and not ever.shadow_enabled
		and ever.light_cull_mask == PixelView.LIT_BY_FIRES and ever.omni_range >= SkyScript.EVER_REACH
		and ever.position.y < -10000.0,
		"no energy, no shadow, all the world in its reach from under it, lighting what a torch lights")
	var on_mobile = SkyScript.new(FakeSkyGame.new())
	on_mobile.build(holder, "mobile")
	_check(on_mobile.ever_light == null, "none on the Mobile renderer")
	holder.free()
	var g := FakeWarmGame.new()
	var warm = ShaderWarmup.new(g)
	var both: Array = warm.wanted()
	g.sky.ever_light = OmniLight3D.new()
	var lit: Array = warm.wanted()
	_check(lit.size() * 2 == both.size() and lit.all(func(m: Array) -> bool: return m[1])
		and both.filter(func(m: Array) -> bool: return m[1]) == lit,
		"with it, only the mixes with the torch's light, in the same order: %s" % [lit])
	g.sky.ever_light.visible = false
	_check(warm.wanted() == both, "put out (the benchmark's case), the mixes without a light beside again")
	g.sky.ever_light.free()


## The heads of the sunflowers (Sky.heads_way): to the east with the sunrise, on evenly to the west through the south, back
## to the east by night, no more than a step at a time.
func _test_sun_heads() -> void:
	var at := func(t: float) -> float: return rad_to_deg(Vector2.DOWN.angle_to(SkyScript.heads_way(t)))
	# (Vector2.DOWN is the south here, x the east: an angle to the right of it, west, is above zero.)
	var rise: float = at.call(0.25)
	var set_: float = at.call(0.7499)
	_check(absf(rise - SkyScript.HEADS_FROM) < 0.6 and absf(set_ - SkyScript.HEADS_TO) < 0.6 and rise < -45.0 and set_ > 30.0,
		"to the east at sunrise, to the west at sunset: %.1f, %.1f" % [rise, set_])
	var noon: float = at.call(0.5)
	_check(absf(noon - (rise + set_) / 2.0) < 1.0, "half the way at noon: %.1f" % noon)
	var most := 0.0
	var turns_on := true
	var was: float = at.call(0.0)
	for i in range(1, 2001):
		var t := fposmod(i / 2000.0, 1.0)
		var now: float = at.call(t)
		most = maxf(most, absf(now - was))
		if t > 0.25 and t < 0.75:
			turns_on = turns_on and now >= was - 0.01
		elif t > 0.76 or t < 0.25:
			turns_on = turns_on and now <= was + 0.01
		was = now
	_check(turns_on and most < 2.0, "on through the day, back through the night, never a jump (%.2f degrees at most)" % most)
	_check(absf(float(at.call(0.24)) - SkyScript.HEADS_FROM) < 0.6, "they wait for the sun where it will rise")


## Spring's and autumn's flowers (PixelTextures.season_flowers) after the mods' plants, each drawn; the season's set
## (Sky.flower_target): none in winter, spring's coming up early in spring, summer's from the end of spring, autumn's
## from the end of summer.
func _test_season_flowers() -> void:
	var img: Image = PixelTextures.build_plants().get_image()
	var first: int = PixelTextures.PLANTS + Plants.custom_frames()
	_check(img.get_width() <= 2048 and img.get_height() <= 2048 and Rect2i(Vector2i.ZERO, img.get_size()).encloses(
		Rect2i(PixelTextures.plant_at(first + PixelTextures.SEASON_FLOWERS - 1), Vector2i(PixelTextures.PLANT_W, PixelTextures.PLANT_H + 1))),
		"the plant texture has room for the season's flowers and is no wider than any GPU takes (%s)" % img.get_size())
	var drawn := 0
	for k in PixelTextures.SEASON_FLOWERS:
		var px := 0
		for y in PixelTextures.PLANT_H:
			for x in PixelTextures.PLANT_W:
				if img.get_pixelv(PixelTextures.plant_at(first + k) + Vector2i(x, y)).a > 0.5:
					px += 1
		if px >= 6:
			drawn += 1
	_check(drawn == PixelTextures.SEASON_FLOWERS, "every flower of spring and autumn is drawn")
	_check(SkyScript.flower_target(SkyScript.Clock.WINTER, 0.5) < 0.0 and SkyScript.flower_target(SkyScript.Clock.SPRING, 0.0) < 0.0
		and is_equal_approx(SkyScript.flower_target(SkyScript.Clock.SPRING, 0.4), 0.0)
		and is_equal_approx(SkyScript.flower_target(1, 0.0), 1.0)
		and is_equal_approx(SkyScript.flower_target(1, 1.0), 2.0)
		and is_equal_approx(SkyScript.flower_target(SkyScript.Clock.AUTUMN, 0.5), 2.0), "each season has its own flowers")


## A crop's stages tell the grass shader how tall they are drawn, which are of straw the wind may lay and which may be a stage
## behind (PixelTextures.crop_texel); one drawn two cells across and what is no crop tell nothing.
func _test_crops_stand() -> void:
	var frame := Image.create_empty(PixelTextures.PLANT_W, PixelTextures.PLANT_H, false, Image.FORMAT_RGBA8)
	frame.fill_rect(Rect2i(3, 6, 4, PixelTextures.PLANT_H - 6), Color.GREEN)
	_check(PixelTextures.crop_texel(frame, 1, 4, true) == Color(18.0 / 24.0, 0.0, 1.0), "a young stage: its height, and it may lag behind")
	_check(PixelTextures.crop_texel(frame, 3, 4, true) == Color(18.0 / 24.0, 1.0, 0.0), "grown straw may lie laid over")
	_check(PixelTextures.crop_texel(frame, 3, 4, false) == Color(18.0 / 24.0, 0.0, 0.0), "grown leaves may not")
	var img: Image = PixelTextures.build_plants().get_image()
	var wrong := []
	for c: Dictionary in Plants.CUSTOM:
		var tells: bool = c.kind == Plants.KINDS.CROP and int(c.get("across", 1)) == 1
		for k in Plants.columns(c):
			var t := img.get_pixelv(PixelTextures.plant_at(PixelTextures.PLANTS + c.first + k) + Vector2i(3, PixelTextures.PLANT_H))
			if (t.r > 0.0) != tells:
				wrong.append([c.id, k, t])
	_check(wrong.is_empty(), "every stage of a crop tells its height, no other plant: %s" % [wrong.slice(0, 6)])


## The thin ice given way under the feet opens holes beside each other, drawn torn as one
## (IceView: w 1); a hole cut alone stays round (w 0), the nearest first.
func _test_torn_ice() -> void:
	var game := {"world": WorldData.new(8, Vector2i(4, 4))}
	game.world.ice_holes[Vector2i(2, 2)] = 0.0
	game.world.ice_holes[Vector2i(3, 2)] = 0.0
	game.world.ice_holes[Vector2i(9, 9)] = -1.0
	var view := IceView.new(game)
	var holes := view._near_holes(Vector3(1.25, 0.0, 1.25))
	_check(holes.size() == 3 and holes[0].w == 1.0 and holes[1].w == 1.0, "holes side by side are torn as one")
	_check(holes[2].w == 0.0 and holes[2].z == 0.5, "a lone hole stays round, a crust grey")
	view.free()


## The sun is put out while it gives no light only on Compatibility (Sky.hide_dark: there a light with a shadow costs
## a pass of its own after the first, whatever its energy), and the warm-up builds the mixes without it last.
func _test_dark_sun() -> void:
	_check(SkyScript.hides_dark_sun("gl_compatibility") and not SkyScript.hides_dark_sun("mobile")
		and not SkyScript.hides_dark_sun("forward_plus") and not SkyScript.hides_dark_sun("dummy"),
		"the dark sun is put out on Compatibility alone")
	var holder := Node3D.new()
	var sky = SkyScript.new(FakeSkyGame.new())
	sky.build(holder, "gl_compatibility")
	var on_mobile = SkyScript.new(FakeSkyGame.new())
	on_mobile.build(holder, "mobile")
	on_mobile.set_shadows(true, true)
	_check(sky.hide_dark and not sky.dark and sky.sun.visible and not on_mobile.hide_dark, "the sun is lit at first")
	holder.free()
	var g := FakeWarmGame.new()
	var warm = ShaderWarmup.new(g)
	var mixes: Array = warm.wanted()
	var out := mixes.filter(func(m: Array) -> bool: return m[4])
	_check(mixes.size() == 8 and out.size() == 2 and out.all(func(m: Array) -> bool: return m[2] == 0 and not m[0])
		and not mixes[0][4] and mixes[mixes.size() - 1][4],
		"with the sun's shadow, the mixes without the sun come last and leave the fires' shadow out: %s" % [mixes])
	_check(mixes.filter(func(m: Array) -> bool: return not m[0] and not m[4] and m[2] != 0).size() == 2,
		"the moon lit without its shadow beside a fire's real one is built too: %s" % [mixes])
	g.sky.shadows = false
	mixes = warm.wanted()
	_check(mixes.size() == 8 and mixes.filter(func(m: Array) -> bool: return m[4] and m[2] != 0).size() == 2,
		"without the sun's shadow, the fires' shadow is built without the sun too: %s" % [mixes])
	g.sky.hide_dark = false
	_check(warm.wanted().all(func(m: Array) -> bool: return not m[4]), "never without the sun where it is not put out")
	g.sky.shadows = true
	g.sky.moon_gives = false
	_check(warm.wanted().all(func(m: Array) -> bool: return m[0]), "from «высокое» the moon keeps its shadow")
	g.sky.moon_gives = true
	g.sky.moon_yields = false
	_check(warm.wanted().all(func(m: Array) -> bool: return m[0]), "the moon keeps its shadow where it does not give it up")


## By day the night's mixes (a fire's real shadow, the sun put out) are left out of the warm-up ahead and built in the
## game only with a menu open, the player standing still or the evening near (ShaderWarmup.night_near; the user's pick
## «А+Б», 2026-12-16).
func _test_night_mixes_later() -> void:
	var g := FakeNightGame.new()
	g.sky.ever_light = OmniLight3D.new()
	var warm = ShaderWarmup.new(g)
	var all: Array = warm.wanted()
	var day: Array = all.filter(func(m: Array) -> bool: return not ShaderWarmup.night_mix(m))
	_check(all.size() == 4 and day == [all[0]],
		"one day's mix, then a fire's shadow, the moon yielding and the sun out: %s" % [all])
	_check(not warm.night_near() and warm.ahead_mixes() == day, "at noon only the day's mix is built ahead")
	g.clock.t = ShaderWarmup.EVENING
	_check(warm.night_near() and warm.ahead_mixes() == all, "from the evening every mix ahead")
	g.clock.t = 0.1
	_check(warm.ahead_mixes() == all, "and at night")
	g.clock.t = 0.5
	g.clock.eclipse_at = 3.4
	_check(warm.night_near(), "and by day with an eclipse coming, fires cast in its dark")
	g.clock.eclipse_at = -1.0
	g.clock.ok = false
	_check(warm.ahead_mixes() == all, "every mix ahead before the server's clock came")
	g.clock.ok = true
	warm.done[all[0]] = true
	_check(not warm._night_now(false) and warm.next_mix(warm._night_now(false)).is_empty(),
		"by day on the move nothing more is built")
	_check(warm.next_mix(warm._night_now(true)) == all[1], "with a menu open the night's mixes, a fire's shadow first")
	g.view.idle = ShaderWarmup.STILL_S
	_check(warm._night_now(false), "and while the player stands still")
	g.view.idle = 0.0
	warm.rush = true
	_check(warm._night_now(false), "and for the benchmark")
	warm.rush = false
	g.clock.t = 0.7
	_check(warm._night_now(false) and warm.pending(), "and once the evening comes; still wanted till built")
	g.sky.ever_light.free()


## What a frame of the warm-up ahead builds goes by the length of the shader code it draws with for the first time
## (ShaderWarmup._weigh, _frame_end): kinds counted instead, a PC's first start after an update had frames of 14 and 7 s.
func _test_warmup_frames() -> void:
	var warm = ShaderWarmup.new(FakeWarmGame.new())
	var small := _shader_of(100)
	var large := _shader_of(ShaderWarmup.MOST_CODE)
	for like: Array in [[large, 1], [large, 1], [large, 32], [small, 1], [small, 1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = like[0]
		mi.layers = like[1]
		warm.copies.append(mi)
	warm._weigh()
	var whole: int = large.shader.code.length() + ShaderWarmup.PROGRAM_CODE
	var part: int = small.shader.code.length() + ShaderWarmup.PROGRAM_CODE
	_check(Array(warm.code) == [whole, 0, whole, part, 0] and warm.code_total == 2 * whole + part,
		"a shader counts once for the lights that reach it: %s" % [warm.code])
	for mi: Node in warm.copies:
		mi.free()
	warm.copies.clear()
	warm.copies.resize(20)
	warm.code = PackedInt32Array([whole, 0, 0, part, part, part, part, whole, 0, 0, 0, 0, 0, 0, 0, 0, 0, part, whole, 0])
	var frames := func(limit: int) -> Array:
		var ends := []
		while ends.is_empty() or ends[-1] < warm.copies.size():
			ends.append(warm._frame_end(ends[-1] if not ends.is_empty() else 0, limit))
		return ends
	_check(frames.call(ShaderWarmup.MOST_CODE) == [1, 6, 7, 8, 16, 18, 19, 20],
		"a large shader alone, small ones together to the limit, at most MOST kinds: %s" % [frames.call(ShaderWarmup.MOST_CODE)])
	_check(frames.call(0) == [1, 4, 5, 6, 7, 8, 16, 18, 19, 20], "after a slow frame one shader a frame: %s" % [frames.call(0)])
	# With every program built before (ShaderQueue) by the time the frames take.
	warm.copies.resize(40)
	warm.batch = ShaderWarmup.FEW
	var batches := []
	for ms: int in [20, 20, 200, 20, 20, 20]:
		warm.step_us = Time.get_ticks_usec() - ms * 1000
		warm._time_frame()
		batches.append(warm.batch)
	_check(batches == [16, 32, 16, 32, 40, 40], "twice as many kinds after a quick frame, half after a long one: %s" % [batches])
	warm.copies.clear()


func _shader_of(length: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; // %s" % "-".repeat(length)
	return m


## A large shader is drawn a program more each frame (ShaderWarmup._stages): the shadow it casts, then each light with a
## real shadow where the renderer draws them in passes, and the mix as it is last.
func _test_warmup_stages() -> void:
	var warm = ShaderWarmup.new(FakeWarmGame.new())
	warm.fire = OmniLight3D.new()
	warm.fire.light_cull_mask = PixelView.LAYER_GROUND
	var ground := MeshInstance3D.new()
	ground.layers = PixelView.LAYER_GROUND
	var day := [true, true, 0, false, false]
	var by_fire := [true, true, PixelView.LAYER_GROUND, false, false]
	var moonless := [false, true, 0, false, true]
	_check(warm._stages(day, ground) == [ShaderWarmup.SHADOW, ShaderWarmup.WHOLE], "by day its shadow, then itself")
	_check(warm._stages(by_fire, ground) == [ShaderWarmup.SHADOW, ShaderWarmup.FIRE, ShaderWarmup.FIRES, ShaderWarmup.WHOLE],
		"by two fires a frame for each of them more")
	_check(warm._stages([false, true, PixelView.LAYER_GROUND, false, false], ground)
		== [ShaderWarmup.SHADOW, ShaderWarmup.FIRE, ShaderWarmup.WHOLE], "the second fire with the sun where it has no shadow")
	_check(warm._stages(moonless, ground) == [ShaderWarmup.WHOLE], "no light with a shadow: one frame")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_check(warm._stages(day, ground) == [ShaderWarmup.WHOLE], "nor for what casts none")
	ground.layers = 1
	_check(warm._stages(by_fire, ground) == [ShaderWarmup.WHOLE], "nor where no fire's shadow falls")
	ground.layers = PixelView.LAYER_GROUND
	warm.passes = false
	_check(warm._stages(by_fire, ground) == [ShaderWarmup.WHOLE], "nor on Mobile, whose lights share one pass")
	warm.fire.free()
	ground.free()


## In the browser the shaders are asked for as the making of the world begins and built beside it (ShaderQueue): a few kinds
## a frame under every mix, then the loading waits for the last program; the warm-up asks for what the world brought.
func _test_shader_queue() -> void:
	var g := {"chunks": FakeChunks.new(), "sky": FakeWarmSky.new()}
	var page := FakePage.new()
	var asker := FakeAsker.new(page)
	var queue = ShaderQueue.new(g, page, asker)
	page.unseen = true
	queue.step()
	_check(asker.drawn.is_empty() and not page.on and queue.progress() == 0.0 and RenderingServer.render_loop_enabled and not g.chunks.unseen,
		"the first frame draws the windows' shaders, which are not put off, seen or not")
	queue.made_frame -= 1
	for i in 6:
		page.unseen = i > 3
		queue.step()
		_check(page.on and page.asking and not queue.done() and RenderingServer.render_loop_enabled and not g.chunks.unseen,
			"what a frame asks for is put off, and nothing is drawn with it; seen or not, it asks by drawing")
	page.unseen = false
	_check(asker.drawn == [["day", 0, 12], ["day", 12, 12], ["day", 24, 12], ["night", 0, 12], ["night", 12, 12], ["night", 24, 12]],
		"a few kinds a frame, every mix, the day's first: %s" % [asker.drawn])
	page.build(15)
	queue.step()
	_check(not page.on and not page.asking and asker.gone and not queue.done() and is_equal_approx(queue.progress(), 0.5),
		"all asked for, half of them built")
	page.unseen = true
	queue.step()
	page.build(15)
	_check(g.chunks.unseen and not RenderingServer.render_loop_enabled and not queue.done(), "a frame nobody sees is not drawn, and nothing begins in it")
	page.unseen = false
	queue.step()
	_check(queue.done() and queue.progress() == 1.0 and not g.chunks.unseen and RenderingServer.render_loop_enabled, "all built")
	var warmup := FakeAsker.new(page)
	warmup.brings = 3
	queue.warm(warmup, false)
	_check(page.on and not page.asking and warmup.started == [[false, true, true]],
		"then the warm-up draws every kind, under the night's mixes too")
	_check(not queue.warmed() and not queue.warmed() and not page.on and queue.waits, "what the world brought by then is put off too")
	_check(not queue.warmed() and warmup.started.size() == 1, "and waited for")
	page.build(6)
	_check(not queue.warmed() and warmup.started[-1] is String, "then it draws once more")
	g.sky.shadows = false
	_check(not queue.warmed() and page.keeps == 0 and queue.warmed() and page.keeps == 1 and page.light,
		"and the loading is over: what it asked for is kept for the next start, with the shadows on or off")
	queue.close()
	_check(page.most == 0 and not page.on and ShaderQueue.summary.begins_with("Shaders beside the world: 36 of 36 programs")
		and not ShaderQueue.summary.contains("the last start"), ShaderQueue.summary)
	page.kept = 40
	page.early = 12
	page.used = 39
	page.others = 2
	queue.close()
	_check(ShaderQueue.summary.ends_with("of the last start's 40 programs 12 were given to the browser before the menu, 39 were asked for, and 2 others"),
		ShaderQueue.summary)
	page.shipped = true
	queue.close()
	_check(ShaderQueue.summary.contains("; of the build's 40 programs 12 were given"), "those of a first start come with the build")
	ShaderQueue.summary = ""
	# A loading left on its way.
	var other := FakePage.new()
	asker = FakeAsker.new(other)
	g.chunks.near = 5
	queue = ShaderQueue.new(g, other, asker)
	queue.made_frame -= 1
	other.unseen = true
	queue.step()
	queue.close()
	_check(asker.gone and other.most == 0 and not other.on and not other.asking and RenderingServer.render_loop_enabled and not g.chunks.unseen
		and other.keeps == 0, "a loading left lets the view go and the menu be drawn, and nothing is kept of it")
	_check(ShaderQueue.summary.contains("programs built, the loading was left after"), ShaderQueue.summary)
	ShaderQueue.summary = ""


## Behind the menu let be, what every world needs is made a part a frame (WorldAhead): the materials, then in the browser the
## shaders they bring, under every mix the settings need; a world asked for leaves the rest to its loading.
func _test_world_ahead() -> void:
	_check(Calm.patience(100) == 0 and Calm.patience(300) == 150 and Calm.patience(5000) == 1500
		and Calm.patience(60000) >= 5000, "the longer the menu is let be, the more a program may take")
	WorldAhead.asked.clear()
	var g := FakeMenuGame.new()
	g.parts = 3
	var page := FakePage.new()
	var asker := FakeAsker.new(page)
	var ahead = WorldAhead.new(g, page, asker)
	ahead.behind(0)
	_check(g.parts == 3 and page.most == 0, "nothing is made while the menu is in use")
	Calm.move()
	ahead.behind(60000)
	_check(g.parts == 3 and page.most == 0, "nor while something moves in it, however long it is let be")
	Calm._moved_in = -10
	for i in 3:
		ahead.behind(300)
	_check(g.parts == 0 and page.most == 150 and g.sky.sun == null and not asker.gone and WorldAhead.summary == "", "the materials first, a part a frame")
	ahead.behind(300)
	_check(g.sky.sun != null and g.settings.applied == 1 and page.most == 150 and not page.on, "then the sky's lights and the settings, for the mixes they need")
	ahead.behind(300)
	ahead.behind(300)
	_check(asker.drawn.is_empty() and not page.on, "the windows' shaders one by one, which are not put off")
	for i in 15:
		ahead.behind(300)
		_check(page.on and page.asking, "what a frame asks for is put off")
	_check(asker.drawn[0] == ["day", 0, 2] and asker.drawn[-1] == ["day", 28, 2], "a few kinds a frame: %s" % [asker.drawn])
	ahead.behind(0)
	_check(not page.on and not page.asking and page.most == 0 and asker.drawn.size() == 15 and asker.rests > 0, "the menu in use again, nothing is asked for or drawn")
	for i in 15:
		ahead.behind(3500)
	ahead.behind(3500)
	_check(asker.drawn.size() == 30 and asker.drawn[-1] == ["night", 28, 2] and asker.gone and not page.on and page.most == 1500,
		"the night's mixes after the day's, then the view goes")
	ahead.behind(3500)
	_check(not ahead.made and WorldAhead.summary == "", "the page still builds them")
	page.build(150)
	ahead.behind(3500)
	_check(ahead.made and WorldAhead.summary.contains("150 of 150 programs"), WorldAhead.summary)
	# Other shadows chosen in the menu's settings, then a world asked for in the middle.
	asker.mixes = [["day"], ["shadows"]]
	asker.drawn.clear()
	for i in 5:
		ahead.behind(300)
	_check(asker.drawn == [["shadows", 0, 2], ["shadows", 2, 2]] and page.on, "a mix the settings need now is asked for too: %s" % [asker.drawn])
	ahead.close(true)
	_check(asker.gone and page.most == -1 and not page.on and not page.asking and WorldAhead.summary.contains("150 of 160 programs"),
		"a world asked for has the page build the rest at full speed: %s" % WorldAhead.summary)
	# The menu again after that world (or a loading left): what was not asked for to the end is asked for, no more.
	asker.drawn.clear()
	ahead = WorldAhead.new(g, page, asker)
	for i in 30:
		ahead.behind(300)
	_check(asker.drawn.size() == 15 and asker.drawn[-1] == ["shadows", 28, 2] and WorldAhead.asked == [["day"], ["night"], ["shadows"]],
		"back in the menu only that mix is asked for again: %s" % [WorldAhead.asked])
	WorldAhead.asked.clear()
	WorldAhead.summary = ""
	# A page that died over a program behind the menu, and no page at all (a PC, a phone's own game).
	var weak := FakePage.new()
	weak.died = true
	for its_page in [weak, null]:
		var other := FakeMenuGame.new()
		other.parts = 2
		var its_asker := FakeAsker.new(weak)
		ahead = WorldAhead.new(other, its_page, its_asker)
		for i in 5:
			ahead.behind(5000)
		_check(other.parts < 0 and other.sky.sun == null and its_asker.drawn.is_empty() and ahead.made
			and WorldAhead.summary.contains("no shaders") == (its_page != null), "the materials alone: %s" % WorldAhead.summary)
		ahead.close(false)
		WorldAhead.summary = ""
		other.world_root.free()
	_check(weak.most == 0, "and a scene that goes leaves the page building nothing")
	g.world_root.free()
	_test_world_ahead_threaded()


## Android's renderer builds the shaders on its worker threads: the next part waits till they have come to the last one's, and
## the hidden view is made once, no kind drawn.
func _test_world_ahead_threaded() -> void:
	WorldAhead.asked.clear()
	var g := FakeMenuGame.new()
	g.parts = 2
	var idle := FakePage.new()
	var asker := FakeAsker.new(idle)
	var ahead = WorldAhead.new(g, null, asker)
	ahead.threaded = true
	ahead.behind(300)
	_check(g.parts == 2, "no part is made before the threads have come to what they were given")
	_settle(ahead)
	_check(g.parts < 0 and g.sky.sun != null and ahead.made and asker.gone and asker.drawn.is_empty() and idle.asked == 0,
		"the materials, the sky, then the hidden view, no kind drawn: %s, %s" % [g.parts, asker.drawn])
	_check(WorldAhead.summary.contains("the shaders built") and WorldAhead.asked == asker.mixes, WorldAhead.summary)
	ahead = WorldAhead.new(g, null, asker)
	ahead.threaded = true
	asker.gone = false
	_settle(ahead)
	_check(ahead.made and not asker.gone, "back in the menu nothing is asked for again")
	WorldAhead.asked.clear()
	WorldAhead.summary = ""
	g.world_root.free()


## The menu let be till `ahead` has made all, a second at most.
func _settle(ahead) -> void:
	for i in 200:
		if ahead.made:
			return
		ahead.behind(300)
		OS.delay_msec(5)


## BuildQueue tells when the worker threads have come to what they were given before it was first asked.
func _test_build_queue() -> void:
	var done := [false]
	var slow := func() -> void:
		OS.delay_msec(60)
		done[0] = true
	var id := WorkerThreadPool.add_group_task(func(_i: int) -> void: slow.call(), OS.get_processor_count() * 2, -1, true)
	var queue := BuildQueue.new()
	_check(not queue.passed(), "asked just now, the threads have not come to it")
	var till := Time.get_ticks_msec() + 3000
	while not queue.passed() and Time.get_ticks_msec() < till:
		OS.delay_msec(2)
	_check(done[0] and Time.get_ticks_msec() < till, "it passes behind those given before")
	WorkerThreadPool.wait_for_group_task_completion(id)
	_check(not queue.passed(), "asked again, it waits anew")
	while not queue.passed() and Time.get_ticks_msec() < till + 3000:
		OS.delay_msec(2)


## A PC's engine finds a file of no programs for each of the game's 3D shaders, so it builds only those it draws with
## (ShaderEntries); a file it has already is left as it is.
func _test_shader_entries() -> void:
	var empty: PackedByteArray = ShaderEntries.entry(3, 4)
	_check(empty.size() == 28 and empty.slice(0, 4).get_string_from_ascii() == "GLSC" and empty.decode_u32(4) == 3
		and empty.decode_u32(8) == 4 and Array(empty.slice(12)).max() == 0, "an entry: the engine's header, four empty lists")
	var list: Dictionary = ShaderEntries.read("3 4\nabc\ndef\n")
	_check(list == {"version": 3, "variants": 4, "names": PackedStringArray(["abc", "def"])}, "the list read: %s" % [list])
	_check(ShaderEntries.read("").is_empty() and ShaderEntries.read("abc\ndef\n").is_empty(), "no list, or not one")
	var dir := "user://test_shader_entries"
	DirAccess.make_dir_recursive_absolute(dir)
	var kept := FileAccess.open(dir.path_join("abc.cache"), FileAccess.WRITE)
	kept.store_string("programs")
	kept.close()
	_check(ShaderEntries.lay_in(dir, list) == 1 and ShaderEntries.lay_in(dir, list) == 0, "one laid, none the second time")
	_check(FileAccess.get_file_as_string(dir.path_join("abc.cache")) == "programs"
		and FileAccess.get_file_as_bytes(dir.path_join("def.cache")) == empty, "the engine's own file left as it was")
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)


## The first start since the shaders changed (StartTimes.shaders_anew) is told from the next ones, and the loading
## screen's strip keeps the shares of such a loading apart from the usual one's.
func _test_shaders_anew() -> void:
	var before := FileAccess.get_file_as_bytes(StartTimes.PARTS_FILE)
	DirAccess.remove_absolute(StartTimes.PARTS_FILE)
	var parts := ["setup", "build", "warm", "settle"]
	StartTimes._anew = null
	_check(StartTimes.shaders_anew(), "nothing kept: the shaders are built anew")
	_check(not StartTimes.keep_shaders(), "none kept before them")
	_check(not StartTimes.shaders_anew(), "built: not in the next world of this run")
	StartTimes._anew = null
	_check(not StartTimes.shaders_anew(), "nor at the next start")
	var cfg := ConfigFile.new()
	cfg.load(StartTimes.PARTS_FILE)
	cfg.set_value("shaders", "key", "an older build's")
	cfg.save(StartTimes.PARTS_FILE)
	StartTimes._anew = null
	_check(StartTimes.shaders_anew(), "but after an update of the shaders")
	_check(StartTimes.part_shares(parts, true).warm > 0.6 and StartTimes.part_shares(parts).warm < 0.2,
		"the warm-up takes most of such a loading, little of a usual one")
	StartTimes.keep_parts({"setup": 100, "build": 200, "warm": 600, "settle": 100}, true)
	StartTimes.keep_parts({"setup": 100, "build": 700, "warm": 100, "settle": 100})
	_check(is_equal_approx(StartTimes.part_shares(parts, true).warm, 0.6) and is_equal_approx(StartTimes.part_shares(parts).warm, 0.1),
		"each kind of loading keeps its own shares")
	cfg = ConfigFile.new()
	cfg.load(StartTimes.PARTS_FILE)
	_check(cfg.get_value("shaders", "key", "") == "an older build's", "and the shaders' mark stays beside them")
	_check(StartTimes.keep_shaders() and not StartTimes.keep_shaders(), "the update is told as its shaders are kept, once")
	StartTimes.forget_shaders()
	StartTimes._anew = null
	_check(StartTimes.shaders_anew() and not StartTimes.keep_shaders(), "built anew too once they are gone, but no update")
	StartTimes._anew = null
	DirAccess.remove_absolute(StartTimes.PARTS_FILE)
	if not before.is_empty():
		var f := FileAccess.open(StartTimes.PARTS_FILE, FileAccess.WRITE)
		f.store_buffer(before)
		f.close()


## A chunk's snowdrifts drawn as one mesh (Drifts.mesh_of), so that they need no program but the ground's: every mound
## where its transform puts it, with the marks the terrain shader knows it by.
func _test_drift_mesh() -> void:
	_check(Drifts.mesh_of(0, PackedFloat32Array()) == null, "a chunk with no drifts has no mesh for them")
	var places := [Transform3D(Basis.from_scale(Vector3(2.0, 0.25, 1.0)), Vector3(5.0, 3.0, -4.0)),
		Transform3D(Basis(Vector3.UP, 0.7).scaled_local(Vector3(1.0, 0.5, 3.0)), Vector3(-1.0, 2.5, 8.0))]
	var buffer := PackedFloat32Array()
	for at: Transform3D in [Transform3D.IDENTITY] + places:
		for row in 3:
			buffer.append_array([at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]])
	var mound: Array = Drifts.mesh_of(1, buffer.slice(0, 12)).surface_get_arrays(0)
	var both: Array = Drifts.mesh_of(2, buffer.slice(12)).surface_get_arrays(0)
	var n: int = mound[Mesh.ARRAY_VERTEX].size()
	var there: bool = n > 0 and both[Mesh.ARRAY_VERTEX].size() == n * 2
	var marked := there
	for i in (n * 2 if there else 0):
		there = there and both[Mesh.ARRAY_VERTEX][i].is_equal_approx(places[i / n] * mound[Mesh.ARRAY_VERTEX][i % n])
		for kind: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			marked = marked and both[kind][i] == mound[kind][i % n]
	_check(there, "the mounds joined lie where their transforms put them (%d corners)" % both[Mesh.ARRAY_VERTEX].size())
	_check(marked, "each keeps the marks of a mound")


## What the warm-up builds ahead on a face is what the game then draws: the fog over the world's edge on the layer of the
## unlit and with no shadow (on a lit one another program was built and its own stopped the walk to the edge), the
## snowdrifts' material on the ground's layer. What is drawn with the particles' shader leaves its layer to
## PixelView.unlit: put on the things' layer by hand, the bees, the wasps, the clams' bubbles and the marks had a program
## of their own, built as the first of them showed (0.25 s on a phone, 2026-12-24).
func _test_faces_as_drawn() -> void:
	var land := FakeHazeGame.new()
	var haze = EdgeHaze.new(land)
	PixelView.unlit(haze.node)
	var g := FakeFaceGame.new()
	g.chunks.haze = haze.material
	var warm = ShaderWarmup.new(g)
	var kinds := {}
	warm._add_faces(kinds)
	var fog: Array = kinds.values().filter(func(f: MeshInstance3D) -> bool: return f.material_override == haze.material)
	_check(fog.size() == 1 and fog[0].layers == haze.node.layers and fog[0].cast_shadow == haze.node.cast_shadow
		and fog[0].layers == PixelView.LAYER_UNLIT, "the edge's fog is built ahead as it is drawn")
	_check(kinds.values().any(func(f: MeshInstance3D) -> bool:
		return f.material_override == g.low_mat and f.layers == PixelView.LAYER_GROUND | PixelView.LAYER_DRIFTS), "and the snowdrifts' material")
	# A new world has none of it, and the first chest set down must build no shader.
	_check(kinds.values().any(func(f: MeshInstance3D) -> bool:
		return f.material_override == FloorShadeMesh._look() and f.layers == PixelView.LAYER_UNLIT and f.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),
		"and the shade on the floor round the things")
	for face: Node in kinds.values():
		face.free()
	haze.free_node()
	land.world_root.free()
	var by_hand := []
	for dir: String in ["res://src/client/game", "res://src/client/view"]:
		for file in DirAccess.get_files_at(dir):
			var text := FileAccess.get_file_as_string(dir.path_join(file)) if file.ends_with(".gd") else ""
			if "particle.gdshader" in text and "layers = PixelView.LAYER_THINGS" in text:
				by_hand.append(file)
	_check(by_hand.is_empty(), "nothing drawn with particle.gdshader is put on the things' layer: %s" % [by_hand])


## On Compatibility, under «высокое», the moon gives up its shadow while a light casts a real one (Sky.moon_yields,
## the user's picks 2026-12-13): it fades out over MOON_FADE, is put off, and comes back once none does or by day; never on Mobile.
func _test_moon_yields() -> void:
	var holder := Node3D.new()
	var g := FakeSkyGame.new()
	g.effects = FakeCasting.new()
	var sky = SkyScript.new(g)
	sky.build(holder, "gl_compatibility")
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 2.0)
	_check(sky.moon_yields and sky.sun.shadow_enabled and sky.sun.shadow_opacity == 1.0,
		"from «высокое» (moon_gives false) the moon keeps its shadow")
	sky.set_shadows(true, true)
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 0.5)
	_check(sky.sun.shadow_enabled and is_equal_approx(sky.sun.shadow_opacity, 0.5) and not sky.moon_yielded,
		"beside a fire's real shadow the moon's fades out first")
	sky._yield_moon(-0.5, SkyScript.MOON_FADE)
	_check(not sky.sun.shadow_enabled and sky.moon_yielded and sky.sun_shadows(), "then it is put off; the setting stays on")
	sky.set_shadows(true, true)
	_check(not sky.sun.shadow_enabled, "the settings applied again leave it off")
	g.effects.on = false
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 0.25)
	_check(sky.sun.shadow_enabled and is_equal_approx(sky.sun.shadow_opacity, 0.25), "with no real shadow it fades back in")
	g.effects.on = true
	sky._yield_moon(-0.5, SkyScript.MOON_FADE)
	sky._yield_moon(0.5, 0.01)
	_check(sky.sun.shadow_enabled and sky.sun.shadow_opacity == 1.0, "the sun by day casts at once")
	sky.keep_moon_shadow = true
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 2.0)
	_check(sky.sun.shadow_enabled, "the benchmark's case keeps the moon's shadow")
	sky.keep_moon_shadow = false
	sky.set_shadows(false)
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 2.0)
	sky._yield_moon(-0.5, SkyScript.MOON_FADE * 2.0)
	_check(not sky.sun.shadow_enabled and not sky.moon_yielded, "shadows off: off, nothing given up")
	var mobile_game := FakeSkyGame.new()
	mobile_game.effects = FakeCasting.new()
	var on_mobile = SkyScript.new(mobile_game)
	on_mobile.build(holder, "mobile")
	on_mobile._yield_moon(-0.5, SkyScript.MOON_FADE * 2.0)
	_check(on_mobile.sun.shadow_enabled and on_mobile.sun.shadow_opacity == 1.0, "the Mobile renderer keeps the moon's shadow")
	holder.free()


## By a full moon over snow a fire burns as by night, not as by day, while it is still light enough to see by.
func _test_snowy_night_lamps() -> void:
	var clock := Clock.new()
	clock.snow = 1.0
	clock.clouds = 0.0
	var moonlight := clock.moonlight(1.0)
	var sky = SkyScript.new(FakeSkyGame.new())
	sky.sky_light = 0.45 * moonlight
	sky.lamp_sky = SkyScript.lamps_sky(0.0, moonlight, 0.0)
	_check(SkyScript._gain(sky.sky_light, false, 0.0) == 0.0 and SkyScript._gain(sky.lamp_sky, false, 0.0) > 0.35,
		"a full moon over snow does not put the fires out (%.2f)" % SkyScript._gain(sky.lamp_sky, false, 0.0))
	_check(SkyScript.lamp_open(sky.lamp_sky) > 0.9, "a lamp lights the snow before the house")
	_check(SkyScript.lamps_sky(1.0, moonlight, 0.0) == 1.0 and SkyScript.lamps_sky(0.0, 0.0, 0.0) == 0.0,
		"a snowy day is a day, a moonless night is dark")


## A sun or a moon too dim for its shadow to show casts from nothing (Sky.sun_casters): the pass
## of a moonless night drew the whole wood's casters into a map no shadow came from.
func _test_moon_casters() -> void:
	# Day 6 of the game the moon is new, day 2 full (Clock.moon_phase_light).
	_check(Clock.moon_phase_light(6.0) == 0.0 and Clock.moon_phase_light(2.0) == 1.0, "a new moon on day 6, a full one on day 2")
	_check(SkyScript.sun_casters(SkyScript.moon_energy(1.0, Clock.moon_phase_light(6.0))) == 0,
		"a moonless night: nothing casts into the moon's map")
	_check(SkyScript.sun_casters(SkyScript.moon_energy(0.0, 1.0)) == 0, "a full moon on the horizon: nothing casts yet")
	_check(SkyScript.sun_casters(SkyScript.moon_energy(1.0, Clock.moon_phase_light(2.0))) == SkyScript.SUN_CASTERS,
		"a full moon high: what the sun casts")
	_check(SkyScript.sun_casters(SkyScript.moon_energy(1.0, 0.25 * 0.25)) == SkyScript.SUN_CASTERS,
		"a thin moon behind thick clouds still casts")
	_check(SkyScript.sun_casters(0.85) == SkyScript.SUN_CASTERS, "the sun by day casts")
