extends "res://tests/unit/test_case.gd"
## The view's effects: fire shadows, glow and window lights, two-faced cut walls, small effects,
## hot ground and the sun rays.

const ScriptErrors := preload("res://tests/script_errors.gd")
const FireShadows := preload("res://src/client/view/light/fire_shadows.gd")
const AirEffects := preload("res://src/client/view/effects/air_effects.gd")
const WaterEffects := preload("res://src/client/view/effects/water_effects.gd")
const WaterLeaves := preload("res://src/client/view/effects/water_leaves.gd")
const NatureEffects := preload("res://src/client/view/effects/nature_effects.gd")
const SettingsScript := preload("res://src/client/ui/settings/settings.gd")
const HailGround := preload("res://src/client/view/effects/hail_ground.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const GlowLights := preload("res://src/client/view/light/glow_lights.gd")
const SkyScript := preload("res://src/client/view/light/sky.gd")
const WindowGlow := preload("res://src/client/view/light/window_glow.gd")
const SunRays := preload("res://src/client/view/light/sun_rays.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const BushBrush := preload("res://src/client/view/effects/bush_brush.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const ShadowRefresh := preload("res://src/client/view/light/shadow_refresh.gd")
const ReachLayers := preload("res://src/client/view/light/reach_layers.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Props := preload("res://src/client/game/props.gd")
const ClamBubbles := preload("res://src/client/game/clam_bubbles.gd")
const Shellfish := preload("res://src/shared/game/nature/shellfish.gd")
const SeaBottles := preload("res://src/client/game/sea_bottles.gd")
const KiteView := preload("res://src/client/view/models/kite_view.gd")
const Tumbleweeds := preload("res://src/client/view/effects/tumbleweeds.gd")
const CameraRig := preload("res://src/client/view/camera/camera_rig.gd")
const BlownSnow := preload("res://src/client/view/effects/blown_snow.gd")


## Ground all of one material (or all sea), for AirEffects.hot_ground.
class FakeGround:
	var sea_level := 10
	var top := 0
	var water := false

	func surface_y(_x: int, _z: int) -> int:
		return -1 if water else 11

	func get_cell(_x: int, _y: int, _z: int) -> int:
		return top

	func sea(_x: int, _y: int, _z: int) -> bool:
		return water


## Night and snow for GlowLights.
class FakeSky:
	var daylight := 0.0


class FakeClock:
	var snow := 0.0


## A fire's sky and clock for Effects.step_wildfire: still air, and a sky that leaves a
## fire's light as it is.
class FireSky:
	func lamp_gain(_y: float, _roofed: bool, _day := 0.0) -> float:
		return 1.0


## Roofs over a rectangle of columns (a room, or a room and its eaves) for Effects.sheltered.
class RoofWorld:
	var roof := Rect2i()
	var level := 5

	func roof_level(x: int, z: int) -> int:
		return level if roof.has_point(Vector2i(x, z)) else 0


class FireClock:
	var storm_wind := 0.0

	func wind_dir() -> Vector2:
		return Vector2.RIGHT


## How light it is round a window, for WindowGlow.
class WindowSky:
	var sky_light := 0.0

	func charge_gain(_left: float) -> float:
		return 1.0


## A game with only the water's material and a player, and a sky with only its wind, for
## WaterEffects._waves.
class WaveGame:
	var water_mat := ShaderMaterial.new()
	var player = 1


class WindSky:
	var wind_now := Vector2.ZERO


## A world that counts how many of its columns were asked for their top, and a game with only what ClamBubbles needs.
class AskedWorld extends WorldData:
	var asked := 0

	func surface_y(x: int, z: int) -> int:
		asked += 1
		return super(x, z)


class ShoreGame:
	var world: WorldData
	var clock := ShoreClock.new()
	var player := Node3D.new()
	var world_root := Node3D.new()


class ShoreClock:
	var day := 0

	func daylight() -> float:
		return 1.0


## The sea east of x = 4 (columns), an island in it across the way out of z = 0, ice on it south of z = 40, for
## SeaBottles.
class IslandSea:
	var sea_level := 10

	func sea(x: int, _y: int, z: int) -> bool:
		return x >= 4 and not (x >= 14 and x < 20 and absi(z) < 5)

	func frozen_at(_x: int, z: int) -> bool:
		return z >= 40


class SeaClock:
	var storm_wind := 0.0
	var wind_angle := 0.0


class SeaGame:
	var world := IslandSea.new()
	var clock := SeaClock.new()
	var world_root := Node3D.new()
	var world_mat: Material = null


## WaveGame looking at the world's middle, for WaterEffects._glints, and a clear day of open water for
## AirEffects._sun_path.
class GlintGame extends WaveGame:
	var view := {"cam_target": Vector2.ZERO}


class ClearClock:
	var clouds := 0.0
	var rain := 0.0

	func ice() -> float:
		return 0.0


## A lake of water 4 levels deep (x < 20, columns) frozen over west of x = 10, with the holes cut
## in its ice (all open water east of 10), for WaterEffects' frost steam.
class IcyLake:
	var ice_holes := {}

	# As WorldCells.frozen_at: a hole crusted over (-1) is ice again.
	func frozen_at(x: int, z: int) -> bool:
		return x < 10 and ice_holes.get(Vector2i(x, z), -1.0) < 0.0

	func water_col(x: int, _z: int) -> int:
		return 0b1111 if x < 20 else 0

	func top_level(bits: int) -> int:
		return 3 if bits != 0 else -1

	func get_cell(_x: int, _y: int, _z: int) -> int:
		return 0

	func water_top(_y: int) -> float:
		return 0.5

	func icy() -> bool:
		return true


class LakeGame:
	var world := IcyLake.new()


## A pond (x < `bank`, columns) open to the sky with a wood round it, for WaterLeaves; `sea`
## makes it the sea's, `frozen` frozen over; `trees` the blossoming ones by it (column -> species).
class Pond:
	var bank := 24
	var sea_water := false
	var frozen := false
	var trees := {}

	func surface_y(x: int, _z: int) -> int:
		return -1 if x < bank else 12

	func sea(_x: int, _y: int, _z: int) -> bool:
		return sea_water

	func leaf_col(_x: int, _z: int) -> int:
		return 1

	func frozen_at(_x: int, _z: int) -> bool:
		return frozen

	func water_top(x: int, _z: int) -> float:
		return 5.25 if x < bank else -INF


## A river running east at `flow` cells a second (Currents.at).
class Flow:
	var flow := Vector2.ZERO

	func at(_x: int, _z: int) -> Vector2:
		return flow


class LeafView:
	var cam_target := Vector2.ZERO
	var camera := Camera3D.new()
	var image_size := Vector2i(180, 390)


## The blossoming trees round the view, as Effects tells them.
class Orchards:
	var game

	func _init(g) -> void:
		game = weakref(g)

	func blossoming() -> Array:
		return game.get_ref().world.trees.keys()


class LeafGame:
	var world := Pond.new()
	var view := LeafView.new()
	var player := Node3D.new()
	var gen = null
	var effects := Orchards.new(self)


class LeafClock:
	var season := Clock.AUTUMN
	var part := 0.0
	var snow := 0.0

	func season_part() -> float:
		return part

	func ice() -> float:
		return 0.0


## Flat ground at level 11 with the trees `trees` (column -> species), their crowns at levels 14..20 round them
## and their trunks in their own columns, for Effects' petals.
class Orchard:
	var trees := {}

	func surface_y(_x: int, _z: int) -> int:
		return 11

	func leaf_col(x: int, z: int) -> int:
		for col: Vector2i in trees:
			if absi(col.x - x) <= 3 and absi(col.y - z) <= 3:
				return 0x7f << 14
		return 0

	func log_col(x: int, z: int) -> int:
		return 1 if trees.has(Vector2i(x, z)) else 0


class LeafSky:
	var leaf_amount := 0.6
	var wind_now := Vector2.ZERO


## A fire burning by a wall at night, the shadows setting not «drawn» (FireShadows.enabled
## false), for _test_walls_any_setting.
class WallsEffects:
	var dark := true
	var fires := []
	var lamps := []
	var other_torches := []
	var FIRE_ENERGY := 1.0
	var shadow_energy := 1.0

	func roofed(_at: Vector3) -> bool:
		return false


class WallsPerf:
	func note(_part: String, _t: int) -> void:
		pass

	func mark(_part: String) -> void:
		pass


class WallsPlayer:
	var position := Vector3.ZERO
	var body := {"on_ground": true, "swimming": false}
	var torch := OmniLight3D.new()
	var torch_lit := false
	var HEIGHT := 1.6


class WallsGame:
	var ready_to_play := true
	var world
	var effects := WallsEffects.new()
	var sky := {"sky_light": 0.0, "ground_fog": 0.0}
	var player := WallsPlayer.new()
	var perf := WallsPerf.new()
	var placed = null
	var actions = null
	var wildlife := {"animals": []}


func run() -> void:
	_test_blown_snow()
	_test_fire_shadows_blank()
	_test_walls_any_setting()
	_test_walls_mended()
	_test_drawn_beside_real()
	_test_trunk_shadow_width()
	_test_standing_shadows()
	_test_shadow_lights()
	_test_two_real()
	_test_shadow_refresh()
	_test_shadow_follow()
	_test_reach_layers()
	_test_own_layers()
	_test_light_ranges()
	_test_flames_indoors()
	_test_hearth_light()
	_test_moving_layer()
	_test_near_lamps()
	_test_sheltered()
	_test_roof_warmth()
	_test_moths()
	_test_high_up()
	_test_glow_lights()
	_test_window_glow()
	_test_lamp_open()
	_test_two_faced_and_cut()
	_test_layer_marks()
	_test_flight_box()
	_test_lights_inside()
	_test_merged_things()
	_test_small_effects()
	_test_water_leaves()
	_test_frost_steam()
	_test_clam_bubbles()
	_test_sea_bottles()
	_test_petals()
	_test_hail_ground()
	_test_wind_share()
	_test_hot_ground()
	_test_rays_dissolve()
	_test_rays_work()
	_test_bush_brush()
	_test_wildfire_flames()


## The glowing mushrooms nearest the view get a light at night, one a group; none by
## day or under snow, and none once their chunk is gone.
func _test_glow_lights() -> void:
	var g = GlowLights.new()
	g._ready()
	var sky := FakeSky.new()
	var clock := FakeClock.new()
	# A group of three mushrooms close together, two lone ones, one far off.
	g.set_spots(Vector2i(0, 0), PackedVector3Array([Vector3(1.0, 0.0, 1.0), Vector3(1.5, 0.0, 1.2),
		Vector3(1.2, 0.0, 1.8), Vector3(5.0, 0.0, 1.0), Vector3(1.0, 0.0, 6.0)]))
	g.set_spots(Vector2i(5, 0), PackedVector3Array([Vector3(45.0, 0.0, 1.0)]))
	g.update(0.1, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	var lit: Array = g.lights.filter(func(l: OmniLight3D) -> bool: return l.visible)
	_check(lit.size() == 3 and lit.all(func(l: OmniLight3D) -> bool: return l.light_energy > 0.0),
		"three groups of glowing mushrooms near the view are lit at night, the far one not (%d)" % lit.size())
	sky.daylight = 1.0
	g.update(0.1, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	_check(g.lights.all(func(l: OmniLight3D) -> bool: return not l.visible), "no mushroom lights by day")
	sky.daylight = 0.0
	clock.snow = 1.0
	g.update(0.1, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	_check(g.lights.all(func(l: OmniLight3D) -> bool: return not l.visible), "no mushroom lights under snow")
	clock.snow = 0.0
	g.update(0.1, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	# A chunk built beside them: its mushrooms get lights within PICK_SOON, not in the frame
	# it comes (chunks streaming in after a jump picked every frame, WA-034).
	g.set_spots(Vector2i(1, 0), PackedVector3Array([Vector3(3.0, 0.0, 4.0)]))
	g.update(0.05, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	var shown := func() -> int: return g.lights.filter(func(l: OmniLight3D) -> bool: return l.visible).size()
	var before: int = shown.call()
	g.update(GlowLights.PICK_SOON, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	_check(before == 3 and shown.call() == 4, "a chunk's new mushrooms are lit soon after it comes, not at once (%d, then %d)" % [
		before, shown.call()])
	g.set_spots(Vector2i(0, 0), PackedVector3Array())
	_check(shown.call() == 1, "the lights of a chunk gone go out at once (%d left)" % shown.call())
	g.set_spots(Vector2i(1, 0), PackedVector3Array())
	g.update(0.1, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	_check(g.lights.all(func(l: OmniLight3D) -> bool: return not l.visible), "no lights once the chunk is gone")
	# Fires near take the place of the glows (Effects.warm_lights): Android lights a mesh by
	# 8 lights at most, and the player by a campfire was lit by the mushrooms, not the fire.
	g.set_spots(Vector2i(0, 0), PackedVector3Array([Vector3(1.0, 0.0, 1.0), Vector3(5.0, 0.0, 1.0),
		Vector3(1.0, 0.0, 6.0), Vector3(5.0, 0.0, 6.0)]))
	g.update(GlowLights.PICK_SOON, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	var all_four: int = shown.call()
	g.most = 1
	g.update(0.01, PixelView.screen_plane(Vector3(2.0, 0.0, 2.0)), sky, clock)
	_check(all_four == 4 and shown.call() == 1, "with fires near only the glows left room for are lit (%d, then %d)" % [
		all_four, shown.call()])
	g.free()


## A new scene's fire shadows draw nothing until there are shadows: hidden, every
## instance zeroed (a phone drew an unwritten buffer as long coloured wedges).
## Which light throws the real shadow (Effects.pick_shadow_fires): on «среднее» a light set down nearer the view than
## the campfire, its shadow falling from all but the lights set down (their tops threw a dark ring round them); a candle
## on a table never; on «высокое» the others the player's alone, on «очень высокое» from everything; none by day.
## A kept real shadow is drawn again every ShadowRefresh.REFRESH seconds (its light's normal bias
## nudged), not every frame; a light without a shadow is left alone; the shaders' clock wraps.
func _test_shadow_refresh() -> void:
	var r := ShadowRefresh.new()
	var lit := OmniLight3D.new()
	lit.shadow_enabled = true
	var plain := OmniLight3D.new()
	var changes := 0
	var last := lit.shadow_normal_bias
	for i in 60:
		r.step(1.0 / 60.0, [lit, plain])
		if lit.shadow_normal_bias != last:
			changes += 1
			last = lit.shadow_normal_bias
	_check(changes >= 9 and changes <= 11, "a kept shadow is drawn again about 10 times a second, not every frame: %d" % changes)
	_check(absf(lit.shadow_normal_bias - ShadowRefresh.BIAS) <= ShadowRefresh.NUDGE * 1.01,
		"the normal bias only goes from BIAS to BIAS + NUDGE and back")
	_check(plain.shadow_normal_bias == ShadowRefresh.BIAS, "a light without a shadow is not touched")
	r.time = ShadowRefresh.WRAP - 0.01
	r.tick(0.02)
	_check(r.time < 0.02, "the shaders' clock goes round as TIME does")
	lit.free()
	plain.free()


## A player's figure that moves or changes its frame has the shadows it stands in drawn again that very frame
## (ShadowRefresh.follow; user 2026-12-25), one that stands does not.
func _test_shadow_follow() -> void:
	var r := ShadowRefresh.new()
	var figure := MeshInstance3D.new()
	figure.layers = PixelView.LAYER_PLAYER
	figure.material_override = ShaderMaterial.new()
	var lights: Array = []
	# Lights that reach 4 units of the world, the last two farther than that.
	for x: float in [1.0, -2.0, 3.0, -4.0, 9.0, 40.0]:
		var light := OmniLight3D.new()
		light.shadow_enabled = true
		light.shadow_caster_mask = Effects.PLAYER_CASTERS
		PixelView.set_light_range(light, PixelView.light_range(4.0))
		light.position = PixelView.shear(Vector3(x, 0.5, 0.0))
		lights.append(light)
	# How often each light's shadow was drawn again in so many calls, the figure going `step` between them.
	var drawn := func(calls: int, step: Vector3) -> Array:
		var times := lights.map(func(_l: OmniLight3D) -> int: return 0)
		for i in calls:
			var was := lights.map(func(l: OmniLight3D) -> float: return l.shadow_normal_bias)
			figure.position += step * (1.0 if i % 2 == 0 else -1.0)
			r.follow(lights, [figure])
			for k in lights.size():
				times[k] += int(lights[k].shadow_normal_bias != was[k])
		return times
	drawn.call(1, Vector3.ZERO)
	_check(drawn.call(10, Vector3.ZERO) == [0, 0, 0, 0, 0, 0], "one that stands leaves them kept")
	var walking: Array = drawn.call(10, Vector3(0.1, 0.0, 0.0))
	_check(walking == [10, 10, 5, 5, 0, 0],
		"one that walks has the two nearest drawn every frame, the others it stands in by turns, those out of reach never: %s" % [walking])
	figure.material_override.shader = Shader.new()
	figure.material_override.shader.code = "shader_type spatial;\nuniform vec4 frame_uv;"
	drawn.call(1, Vector3.ZERO)
	figure.material_override.set_shader_parameter(&"frame_uv", Vector4(0.5, 0.0, 0.5, 1.0))
	var framed: Array = drawn.call(5, Vector3.ZERO)
	_check(framed[0] == 1, "a new frame of its animation is drawn once: %s" % [framed])
	figure.visible = false
	var gone: Array = drawn.call(5, Vector3(0.1, 0.0, 0.0))
	_check(gone[0] == 1, "one gone out of sight takes its shadow away, then moves unseen: %s" % [gone])
	figure.visible = true
	lights[0].shadow_caster_mask = PixelView.LAYER_OTHERS
	lights[1].shadow_enabled = false
	var left: Array = drawn.call(10, Vector3(0.1, 0.0, 0.0))
	_check(left == [0, 0, 10, 10, 0, 0], "a light that casts from others alone, or from nothing, is left out: %s" % [left])
	r.always = true
	_check(drawn.call(4, Vector3.ZERO)[2] == 4, "for the benchmark one that stands is followed as one that walks")
	r.held = true
	_check(drawn.call(4, Vector3(0.1, 0.0, 0.0)) == [0, 0, 0, 0, 0, 0], "and none is drawn again while they are held")
	for light: OmniLight3D in lights:
		light.free()
	figure.free()


## A light with a real shadow gets a layer of its own, on which only what its light reaches in the world stays
## (ReachLayers): one more light a look, each layer free again once its light throws none.
func _test_reach_layers() -> void:
	var layers := ReachLayers.new()
	var lights: Array = range(10).map(func(_k: int) -> OmniLight3D: return OmniLight3D.new())
	layers.begin()
	_check(layers.take(lights[0], Vector3.ZERO, 4.0) == 0, "with none to tell what stands round it a light gets no layer")
	var asked := []
	layers.standing.assign([func(lo: Vector2, hi: Vector2) -> Array:
		asked.append([lo, hi])
		return []])
	var first: int = layers.take(lights[0], Vector3.ZERO, 4.0)
	_check(first == PixelView.REACH_FIRST and asked.size() == 1 and asked[0][1].x >= PixelView.light_range(4.0),
		"else its own, once all in the light's drawn range is looked over: %s" % [asked])
	_check(layers.take(lights[1], Vector3(20.0, 0.0, 0.0), 4.0) == 0 and layers.take(lights[0], Vector3(0.1, 0.0, 0.0), 4.0) == first
		and asked.size() == 1, "one light a look, and one that stands keeps its layer with no look round")
	layers.begin()
	var second: int = layers.take(lights[1], Vector3(20.0, 0.0, 0.0), 4.0)
	_check(second == PixelView.REACH_FIRST << 1, "the other at the next look")
	var free := PixelView.LAYERS_REACH & ~(first | second)
	var by_first := AABB(Vector3(2.0, -1.0, 2.0), Vector3.ONE)
	_check(layers.reach_of(by_first) == free | first, "what the first alone reaches is on its layer and on those no light has")
	_check(layers.reach_of(AABB(Vector3(-8.0, -1.0, -8.0), Vector3(40.0, 1.0, 16.0))) == PixelView.LAYERS_REACH,
		"the ground under both is on both")
	_check(layers.reach_of(AABB(Vector3(10.0, 0.0, 0.0), Vector3.ONE)) == free, "what neither reaches is on neither")
	layers.drop(lights[0])
	layers.begin()
	_check(layers.take(lights[2], Vector3(-20.0, 0.0, 0.0), 4.0) == first and layers.reach_of(by_first) == free,
		"a light that throws no shadow any more leaves its layer to the next")
	layers.begin()
	layers.take(lights[1], Vector3(30.0, 0.0, 0.0), 4.0)
	_check(layers.reach_of(AABB(Vector3(20.0, 0.0, 0.0), Vector3.ONE)) == free
		and layers.reach_of(AABB(Vector3(30.0, 0.0, 0.0), Vector3.ONE)) == free | second, "one moved looks round itself again")
	lights[2].free()
	for k in range(3, 10):
		layers.begin()
		layers.take(lights[k], Vector3(0.0, 0.0, 20.0 * k), 4.0)
	_check(layers._kept.size() == PixelView.REACH_LIGHTS and layers._kept.has(lights[8]) and not layers._kept.has(lights[9]),
		"a freed light's layer is given too, and past the last one a light gets none: %d" % layers._kept.size())
	for light in lights:
		if is_instance_valid(light):
			light.free()


## A fire or a light set down with a real shadow lights and casts from its own layer (Effects._own_layer) where it lights the
## things too; one without a real shadow lights all in its range again.
func _test_own_layers() -> void:
	var things_were: bool = PixelView.shadow_on_things
	PixelView.shadow_on_things = true
	var e = Effects.new()
	e.shadows = true
	e.dark = true
	e.real_all = true
	e.reach_layers.standing.assign([func(_lo: Vector2, _hi: Vector2) -> Array: return []])
	var near: Dictionary = e.add_lamp(Vector3(1.0, 0.5, 0.0), 4.0, {"cell": Vector3i(2, 1, 0), "item": "tools:lantern"})
	var next: Dictionary = e.add_lamp(Vector3(-3.0, 0.5, 0.0), 4.0, {"cell": Vector3i(-6, 1, 0), "item": "tools:lantern"})
	e.pick_shadow_fires(Vector2.ZERO)
	e.pick_shadow_fires(Vector2.ZERO)
	var lit := PixelView.lit_by_shadow(true)
	var own: int = near.light.light_cull_mask & PixelView.LAYERS_REACH
	var other: int = next.light.light_cull_mask & PixelView.LAYERS_REACH
	_check(own != 0 and other != 0 and own != other, "each has a layer of its own: %x, %x" % [own, other])
	_check(near.light.light_cull_mask == PixelView.within(lit, own) and near.light.light_cull_mask & PixelView.REACHABLE == 0
		and near.light.shadow_caster_mask == PixelView.within(Effects.LAMP_CASTERS | PixelView.plant_casters, own)
		and near.light.shadow_caster_mask & PixelView.LAYER_PLAYER != 0,
		"it lights and casts from the ground, the things and the trees by that alone, from the player as before")
	_check(next.light.shadow_caster_mask == Effects.PLAYER_CASTERS and next.light.light_cull_mask == PixelView.within(lit, other),
		"one that casts the player's alone lights by its own")
	e.nearest_alone(true)
	e.pick_shadow_fires(Vector2.ZERO)
	var one: bool = near.light.shadow_enabled and not next.light.shadow_enabled
	e.nearest_alone(false)
	e.pick_shadow_fires(Vector2.ZERO)
	_check(one and near.light.shadow_enabled and next.light.shadow_enabled, "the nearest keeps its real shadow alone, and the others get theirs back")
	var twin := near.light.get_node(^"Twin") as OmniLight3D
	_check(twin.light_cull_mask == PixelView.LIT_BY_FIRES & ~lit, "its twin lights the rest, as before")
	PixelView.shadow_on_things = false
	e.pick_shadow_fires(Vector2.ZERO)
	_check(near.light.light_cull_mask == PixelView.lit_by_shadow(false), "where its twin lights the things it has none")
	PixelView.shadow_on_things = true
	e.dark = false
	e.pick_shadow_fires(Vector2.ZERO)
	_check(not near.light.shadow_enabled and near.light.light_cull_mask == PixelView.LIT_BY_FIRES and e.reach_layers._kept.is_empty(),
		"by day it throws none and lights all in its range, its layer free")
	e.free()
	PixelView.shadow_on_things = things_were


## On «высокое» two lights cast a real shadow (Effects.NEAR_REAL, user 2026-12-27), the player's own torch among them; one too
## far to light the view takes no place of theirs, and the second keeps its own till another is nearer by REAL_KEEPS.
func _test_two_real() -> void:
	var e = Effects.new()
	e.shadows = true
	e.dark = true
	e.real_all = true
	var lamps := []
	for x: float in [1.0, 3.0, -3.2]:
		lamps.append(e.add_lamp(Vector3(x, 0.0, 0.0), 8.0, {"cell": Vector3i(int(x * 2.0), 0, 0), "item": "tools:lantern"}).light)
	var small: OmniLight3D = e.add_lamp(Vector3(-2.6, 0.0, 0.0), 0.5, {"cell": Vector3i(-6, 0, 0), "item": "tools:lantern"}).light
	var real := func(x: float) -> Array:
		e.pick_shadow_fires(Vector2(x, 0.0))
		return lamps.map(func(l: OmniLight3D) -> bool: return l.shadow_enabled)
	_check(real.call(0.0) == [true, true, false] and not small.shadow_enabled,
		"the two nearest that light the view, not a small light between them")
	_check(real.call(-0.2) == [true, true, false], "the second keeps its own where another is hardly nearer")
	_check(real.call(-0.7) == [true, false, true], "and gives it up to one nearer by far")
	_check(real.call(0.0) == [true, false, true], "which keeps it in turn")
	e.torch_lit = true
	_check(real.call(20.0) == [false, false, false], "with the player's torch lit no light out of reach has one")
	e.torch_lit = false
	e.all_real = true
	_check(real.call(0.0) == [true, true, true] and small.shadow_enabled, "on very high all of them")
	e.free()


func _test_shadow_lights() -> void:
	var e = Effects.new()
	e.shadows = true
	e.dark = true
	var fire := {"unit": Vector3i(6, 0, 0), "at": Vector3(6.5, 0.0, 0.5), "light": OmniLight3D.new()}
	# A campfire's reach, as Effects.add_fire anchors it.
	PixelView.set_light_range(fire.light, PixelView.light_range(8.0))
	e.fires.append(fire)
	var lamp: Dictionary = e.add_lamp(Vector3(1.0, 0.5, 0.0), 4.0, {"cell": Vector3i(2, 1, 0), "item": "tools:lantern"})
	var candle: Dictionary = e.add_lamp(Vector3(0.0, 0.5, 0.0), 4.0)
	e.pick_shadow_fires(Vector2.ZERO)
	_check(lamp.light.shadow_enabled and not candle.light.shadow_enabled and not fire.light.shadow_enabled
		and e.fire_shadowing, "on medium the light set down nearest the view throws the shadow, not a candle on a table")
	_check(lamp.light.shadow_caster_mask == Effects.LAMP_CASTERS
		and Effects.LAMP_CASTERS & PixelView.LAYER_LAMP == 0 and Effects.LAMP_CASTERS & PixelView.LAYER_TREE_CASTER != 0,
		"its shadow falls from the trees, not from the lights set down")
	# «Высокое» (user 2026-12-08): the nearest light throws its own, the next the player's alone, the others none
	# (user 2026-12-27); the candle on a table still none. A light in another player's hand too (user 2026-12-11), after
	# the fires and the lights set down.
	var other := OmniLight3D.new()
	var figure := Node3D.new()
	figure.position = Vector3(2.0, 0.0, 0.0)
	e.other_torches = [[other, figure, 7]]
	e.real_all = true
	e.pick_shadow_fires(Vector2.ZERO)
	_check(fire.light.shadow_enabled and lamp.light.shadow_enabled and not candle.light.shadow_enabled
		and lamp.light.shadow_caster_mask == Effects.LAMP_CASTERS and fire.light.shadow_caster_mask == Effects.PLAYER_CASTERS,
		"on high the nearest light throws a real shadow, the next the player's")
	_check(not other.shadow_enabled, "and a third one, nearer but in another player's hand, none")
	e.fires.clear()
	e.pick_shadow_fires(Vector2.ZERO)
	fire.light.shadow_enabled = false
	_check(other.shadow_enabled and other.shadow_caster_mask == Effects.PLAYER_CASTERS,
		"on high a light in another player's hand near one set down throws the player's real shadow, the rest drawn")
	e.fires.append(fire)
	# Far from the fires and the lights set down the nearest light in another's hand throws its own, and the
	# player's torch keeps its own (no fire_shadowing); with the player's torch lit, theirs the player's alone.
	figure.position = Vector3(200.0, 0.0, 0.0)
	var far := PixelView.screen_plane(figure.position)
	e.pick_shadow_fires(far)
	_check(other.shadow_enabled and other.shadow_caster_mask == Effects.OTHERS_TORCH_CASTERS | PixelView.plant_casters
		and not fire.light.shadow_enabled and not e.fire_shadowing,
		"on high with no fire near another's torch throws a real shadow of all but the other players")
	e.torch_lit = true
	e.pick_shadow_fires(far)
	_check(other.shadow_enabled and other.shadow_caster_mask == Effects.PLAYER_CASTERS and not e.fire_shadowing,
		"with the player's own torch lit it goes first: another's throws the player's real shadow alone")
	# The player's torch gives its own to a fire only where the player stands in the fire's light (user 2026-12-11):
	# a campfire 24 units off took it a step or two on, and the grass round the player lost its shadows. Out of its
	# light the fire throws none (the player's shadow alone from it showed nowhere), nor the light set down out of the
	# reach of its own; with no torch lit the fire near takes it as before.
	var inside := Vector2(6.0 + 8.0 - 1.0, 0.0)
	e.pick_shadow_fires(inside)
	_check(Effects.lights_view(fire.light, 49.0) and not Effects.lights_view(fire.light, 81.0),
		"a campfire lights 8 world units round it")
	_check(fire.light.shadow_enabled and fire.light.shadow_caster_mask == Effects.FIRE_CASTERS | PixelView.plant_casters
		and e.fire_shadowing, "in the fire's light it takes the real shadow from the player's torch")
	var outside := Vector2(6.0 + 8.0 + 1.0, 0.0)
	e.pick_shadow_fires(outside)
	_check(not fire.light.shadow_enabled and not lamp.light.shadow_enabled and not e.fire_shadowing,
		"a step out of its light the torch keeps its own, the fire and the light set down none")
	# «Среднее» the same, though the fire is within SHADOW_FIRE_REACH.
	e.real_all = false
	e.pick_shadow_fires(outside)
	var medium_out: bool = not fire.light.shadow_enabled and not e.fire_shadowing
	e.pick_shadow_fires(inside)
	_check(medium_out and fire.light.shadow_enabled and e.fire_shadowing,
		"on medium too the fire takes it from the torch only in its light")
	e.real_all = true
	e.torch_lit = false
	e.pick_shadow_fires(outside)
	_check(fire.light.shadow_enabled and fire.light.shadow_caster_mask == Effects.FIRE_CASTERS | PixelView.plant_casters
		and e.fire_shadowing, "with no torch lit the fire near takes it as before")
	figure.position = Vector3(2.0, 0.0, 0.0)
	# «Очень высокое» (user 2026-12-11): every light near throws its own from everything.
	e.all_real = true
	e.pick_shadow_fires(Vector2.ZERO)
	_check(fire.light.shadow_enabled and lamp.light.shadow_enabled and not candle.light.shadow_enabled
		and lamp.light.shadow_caster_mask == Effects.LAMP_CASTERS and fire.light.shadow_caster_mask == Effects.FIRE_CASTERS,
		"on very high every light near throws a real shadow of everything")
	# A light in another player's hand too (user 2026-12-11), of all but the other players, the one holding it among
	# them (PixelView.LAYER_OTHERS); taken back once it no longer burns.
	_check(other.shadow_enabled and other.shadow_caster_mask == Effects.OTHERS_TORCH_CASTERS
		and Effects.OTHERS_TORCH_CASTERS & PixelView.LAYER_OTHERS == 0 and Effects.OTHERS_TORCH_CASTERS & PixelView.LAYER_PLAYER != 0,
		"and a light in another player's hand, of all but the other players")
	e.other_torches = []
	e.pick_shadow_fires(Vector2.ZERO)
	_check(not other.shadow_enabled, "taken back once it no longer burns")
	other.free()
	figure.free()
	e.all_real = false
	e.real_all = false
	e.dark = false
	e.pick_shadow_fires(Vector2.ZERO)
	_check(not fire.light.shadow_enabled and not lamp.light.shadow_enabled and not e.fire_shadowing,
		"and none by day")
	fire.light.free()
	e.free()


## Every light the shaders light by falls off as the square of the distance and carries its range
## in its specular (PixelView.set_light_range, light_share in common.gdshaderinc): a light set down,
## its twin with the real shadow, and the anchored ones again once the view tilts.
func _test_light_ranges() -> void:
	var e = Effects.new()
	var lamp: Dictionary = e.add_lamp(Vector3(1.0, 0.5, 0.0), 4.0, {"cell": Vector3i(2, 1, 0), "item": "tools:lantern"})
	var light: OmniLight3D = lamp.light
	PixelView.real_shadow(light, true)
	var twin := light.get_node(^"Twin") as OmniLight3D
	var carries := func(l: OmniLight3D, drawn: float) -> bool:
		return l.omni_attenuation == PixelView.LIGHT_DECAY and is_equal_approx(l.omni_range, drawn) \
			and is_equal_approx(l.light_specular * PixelView.RANGE_CODE, drawn)
	_check(carries.call(light, PixelView.light_range(4.0)) and carries.call(twin, PixelView.light_range(4.0)),
		"a light set down and its twin fall off by the square and carry their range (%.3f, %.3f)" % [
			light.light_specular, twin.light_specular])
	PixelView.set_view(0.0, -0.5)
	e.reanchor()
	PixelView.twin_follow(light, 1.0)
	_check(carries.call(light, 4.0 * PixelView.reach_of(1.5)) and carries.call(twin, 4.0 * PixelView.reach_of(1.5)),
		"with the camera lower the range is longer, and so is what the specular carries")
	PixelView.set_view(0.0, 0.0)
	e.free()


## A fire burns under a roof as in the open: the flames and sparks of a hearth and of a campfire, and a torch's flame, are
## not the weather's (particle.gdshader `sky_only`, an emitter's default), and the cut takes a flame by its foot. The
## smoke stays out of a room.
func _test_flames_indoors() -> void:
	var e = Effects.new()
	var param := func(p: CPUParticles3D, name: String) -> float:
		return ((p.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter(name)
	var campfire: Dictionary = e.add_campfire(Vector3.ZERO, null)
	var hearth: Dictionary = e.add_campfire(Vector3.ZERO, null, Vector3(0.5, 0.15, 0.5))
	var hidden := []
	for p: CPUParticles3D in [campfire.flames, campfire.sparks, hearth.flames, hearth.sparks, e.torch_flame()]:
		if param.call(p, "sky_only") > 0.5 or param.call(p, "foot_cut") < 0.5:
			hidden.append(p)
	_check(hidden.is_empty(), "flames and sparks burn under a roof too (%d hidden)" % hidden.size())
	_check(param.call(campfire.smoke, "sky_only") > 0.5, "a campfire's smoke shows under the open sky only")
	e.free()


## A hearth's light hangs where its owner says, off its flames (Props._add_fire, an item's `light_lift` and `light_out`),
## and stays there as the hearth is dragged about.
func _test_hearth_light() -> void:
	var e = Effects.new()
	var off := Vector3(0.2, 0.7, -0.1)
	var hearth: Dictionary = e.add_campfire(Vector3.ZERO, null, Vector3(0.5, 0.15, 0.5), off)
	var light: OmniLight3D = hearth.fire.light
	_check(light.position.is_equal_approx(PixelView.shear(Vector3(0.5, 0.15, 0.5) + off)), "off its flames: %s" % light.position)
	e.shift_fire(hearth, Vector3(3.0, 0.0, 1.0))
	_check(light.position.is_equal_approx(PixelView.shear(Vector3(3.5, 0.15, 1.5) + off)), "carried with it: %s" % light.position)
	e.free()


## What moves on its own (PixelView.LAYER_MOVING: animals, boats, tumbleweeds, the thing held for placing) is lit by
## a real shadow's twin, never by the light with the shadow, whose cube the engine would draw again each frame one of
## them moves (optimization row 24); it still casts from it. The benchmark's «as before» (moving_lit) lights it again.
func _test_moving_layer() -> void:
	var e = Effects.new()
	var lamp: Dictionary = e.add_lamp(Vector3(1.0, 0.5, 0.0), 4.0, {"cell": Vector3i(2, 1, 0), "item": "tools:lantern"})
	var light: OmniLight3D = lamp.light
	var things_were: bool = PixelView.shadow_on_things
	PixelView.shadow_on_things = true
	PixelView.real_shadow(light, true)
	var twin := light.get_node(^"Twin") as OmniLight3D
	var M := PixelView.LAYER_MOVING
	_check(light.light_cull_mask & M == 0 and twin.light_cull_mask & M != 0 and Effects.FIRE_CASTERS & M != 0
		and light.light_cull_mask & PixelView.LAYER_THINGS != 0,
		"a real shadow lights the things set down, its twin what moves, which still casts (%x, %x)" % [
			light.light_cull_mask, twin.light_cull_mask])
	PixelView.moving_lit = true
	PixelView.real_shadow(light, true)
	_check(light.light_cull_mask & M != 0 and twin.light_cull_mask & M == 0, "as before, the real shadow lights it")
	PixelView.moving_lit = false
	PixelView.shadow_on_things = things_were
	light.free()
	e.free()


## The lamps that light the world are the LAMP_LIGHTS nearest the view, nearest first, as
## a sort of every lamp gives them, picked in one pass (2026-12-03 audit REND-102); a lamp
## added or taken out is in the next answer.
func _test_near_lamps() -> void:
	var e = Effects.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 102
	for i in 16:
		e.add_lamp(Vector3(rng.randf_range(-30.0, 30.0), 0.5, rng.randf_range(-30.0, 30.0)), 4.0)
	var bad := []
	for i in 20:
		var view := Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-20.0, 20.0))
		var sorted: Array = e.lamps.duplicate()
		sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return PixelView.screen_plane(a.at).distance_squared_to(view) < PixelView.screen_plane(b.at).distance_squared_to(view))
		if e._near_lamps(view) != sorted.slice(0, Effects.LAMP_LIGHTS):
			bad.append(view)
	_check(bad.is_empty(), "the nearest lamps are those a sort of all of them gives: %s" % [bad])
	var spot := Vector3(55.0, 0.5, 55.0)
	var view := PixelView.screen_plane(spot)
	e._near_lamps(view)
	var here: Dictionary = e.add_lamp(spot, 4.0)
	var near: Array = e._near_lamps(view)
	_check(near.has(here), "a lamp set down at the view lights at once")
	e.remove_lamp(here)
	_check(not e._near_lamps(view).has(here), "and one taken out no more")
	e.free()


## A light in a room or a cave is sheltered (burns as at dusk by day, Sky.lamp_gain); one
## under a porch's eaves over sunlit ground, or in the open, is not (the lantern that lit
## the yard yellow at noon).
func _test_sheltered() -> void:
	var e = Effects.new()
	var w := RoofWorld.new()
	e.world = w
	# A cabin's walls on x 0..9, z 0..5, its roof's eaves a cell out round them.
	w.roof = Rect2i(-1, -1, 12, 8)
	var at := func(x: int, z: int) -> Vector3: return Vector3(x + 0.5, 1.0, z + 0.5) * Effects.CELL
	_check(e.sheltered(at.call(4, 3)), "a lamp in the middle of a room is sheltered")
	_check(e.sheltered(at.call(1, 1)), "and one in its corner (walls and roof all round)")
	_check(e.roofed(at.call(3, 6)) and not e.sheltered(at.call(3, 6)), "a lantern under the eaves by the door is roofed but not sheltered")
	_check(not e.sheltered(at.call(3, 9)), "nor one in the open yard")
	_check(not e.sheltered(at.call(4, 3) + Vector3(0.0, 6.0 * Effects.CELL, 0.0)), "nor one on the roof")
	e.free()


## A fire burning in a room warms the roof over it (b of the heat map: the bare spots the
## world shader draws there, fire_warmth); one in the open yard warms only the ground round it.
func _test_roof_warmth() -> void:
	var e = Effects.new()
	var w := RoofWorld.new()
	e.world = w
	w.roof = Rect2i(-1, -1, 12, 8)
	var room := Vector3(4.5, 1.0, 3.5) * Effects.CELL
	var yard := Vector3(3.5, 1.0, 30.5) * Effects.CELL
	e.fires = [{"unit": Vector3i(room.floor()), "at": room}, {"unit": Vector3i(yard.floor()), "at": yard}]
	var img: Image = e.heat_map(64).get_image()
	var over_room := img.get_pixel(int(room.x), int(room.z))
	var by_yard := img.get_pixel(int(yard.x), int(yard.z))
	_check(over_room.r > 0.9 and over_room.b > 0.9, "a fire in a room warms the ground round it and the roof over it")
	_check(by_yard.r > 0.9 and by_yard.b == 0.0, "one in the open yard only the ground")
	var edge := img.get_pixel(int(room.x) + 3, int(room.z))
	_check(edge.b > 0.25 and is_equal_approx(edge.b, edge.r) and img.get_pixel(int(room.x) + 4, int(room.z)).b == 0.0,
		"the roof's warmth falls off as the ground's")
	e.free()


## Moths circle a light on a warm summer night, the nearest lights first, and keep away by
## day, in another season, in cold air and from lights too far.
func _test_moths() -> void:
	var e = Effects.new()
	var clock = load("res://src/shared/game/nature/clock.gd").new()
	clock.season = 1
	clock.air_pin = 25.0
	clock.time_of_day = 0.95
	var sky := FakeSky.new()
	# Only some lights draw moths: the test lamps stand where they do.
	var like := func(x: float) -> float:
		while not Effects.moths_like(Vector3(x, 0.5, x)):
			x += 1.0
		return x
	var lx: float = like.call(1.0)
	var lamp: Dictionary = e.add_lamp(Vector3(lx, 0.5, lx), 4.0)
	var fx: float = like.call(80.0)
	var far: Dictionary = e.add_lamp(Vector3(fx, 0.5, fx), 4.0)
	var plain := Vector3(lx + 2.0, 0.5, lx)
	while Effects.moths_like(plain):
		plain.x += 1.0
	e.add_lamp(plain, 4.0)
	var view := PixelView.screen_plane(lamp.at)
	var on := func() -> int:
		e._moth_look = 0.0
		e.step_moths(0.1, view, sky, clock, true)
		return e.moths.filter(func(m: Node3D) -> bool: return m.visible).size()
	_check(on.call() == 1 and e.moths[0].position == lamp.at, "moths round the one lamp near on a summer night")
	sky.daylight = 0.8
	_check(on.call() == 0, "none by day")
	sky.daylight = 0.0
	clock.season = 3
	_check(on.call() == 0, "none in winter")
	clock.season = 1
	clock.air_pin = 5.0
	_check(on.call() == 0, "none in cold air")
	clock.air_pin = 25.0
	var made := 0
	var gx := lx
	while made < Effects.MOTH_SPOTS + 2:
		gx += 0.4
		var at := Vector3(gx, 0.5, lx)
		if Effects.moths_like(at):
			e.add_lamp(at, 4.0)
			made += 1
	_check(on.call() == Effects.MOTH_SPOTS, "at most MOTH_SPOTS lights have moths")
	_check(not e.moths.any(func(m: Node3D) -> bool: return m.position == far.at), "and never the far one")
	e.free()


## How many leaves, petals and torn leaves fly grows with the wind (Effects.wind_share): a few in a
## calm, all of them at the curve's full wind, never more.
func _test_wind_share() -> void:
	for curve: Array in [Effects.LEAVES_WIND, Effects.GALE_WIND, Effects.TORN_SHARE, Effects.PETALS_WIND]:
		var calm := Effects.wind_share(0.0, curve)
		var mid := Effects.wind_share((float(curve[0]) + float(curve[1])) * 0.5, curve)
		var storm := Effects.wind_share(2.5, curve)
		_check(calm > 0.0 and calm < 0.35 and calm < mid and mid < storm and is_equal_approx(storm, 1.0)
			and is_equal_approx(Effects.wind_share(9.0, curve), 1.0), "the wind's share grows with it (%s)" % [curve])


## A bottle thrown into the sea (SeaBottles): unseen till it comes down, then it comes up out of the plunge and floats
## at the water's top with its neck up, drifting out and round an island on its way, never onto the land, and in its
## time it is gone; none floats on ice or land.
func _test_sea_bottles() -> void:
	var game := SeaGame.new()
	var sea := SeaBottles.new(game)
	var top := (game.world.sea_level + 1) * WorldData.CELL
	var step := 1.0 / 24.0
	var from := Vector3(1.0, top + 0.5, 0.25)
	var to := Vector3(3.25, top, 0.25)
	sea.add(BoxMesh.new(), from, to, 0.5)
	for i in 6:
		sea.update(step)
	_check(sea.list.size() == 1 and not sea.list[0].node.visible, "in the air it is not on the water yet")
	var node: MeshInstance3D = sea.list[0].node
	var deepest := INF
	var ashore := 0
	var low := INF
	var high := -INF
	var neck := INF
	var secs := 0.0
	while secs < 40.0:
		sea.update(step)
		secs += step
		if not node.visible:
			continue
		var b: Dictionary = sea.list[0]
		var middle: float = (node.transform * SeaBottles.LINE).y - top
		var col := SeaBottles.column(b.at)
		ashore += int(not game.world.sea(col.x, 10, col.y))
		if b.age < 1.0:
			deepest = minf(deepest, middle)
		elif b.age > 3.0:
			low = minf(low, middle)
			high = maxf(high, middle)
			neck = minf(neck, (node.transform * (SeaBottles.LINE + Vector3(4.0, 0.0, 0.0))).y - top)
	_check(deepest < -0.2, "it plunges as it comes down: %.2f" % deepest)
	_check(low > -0.2 and high < 0.2 and high - low > 0.1, "then it rocks at the water's top: %.2f..%.2f" % [low, high])
	_check(neck > 0.0, "its neck stays over the water: %.2f" % neck)
	_check(ashore == 0, "it never drifts onto the island in its way (%d frames)" % ashore)
	_check(sea.list[0].at.x > 20 * WorldData.CELL, "and goes round it, out to sea: %s" % [sea.list[0].at])
	while secs < SeaBottles.AFLOAT + 1.0:
		sea.update(step)
		secs += step
	_check(sea.list.is_empty() and node.is_queued_for_deletion(), "in its time it is gone")
	# A wind to the shore stops it short of the land at most.
	game.clock.storm_wind = 2.0
	game.clock.wind_angle = PI
	sea.add(BoxMesh.new(), from, Vector3(2.1, top, 0.25), 0.0)
	for i in 240:
		sea.update(step)
	_check(sea.list[0].at.x > to.x, "against a storm it still makes its way out: %s" % [sea.list[0].at])
	sea.list.clear()
	sea.add(BoxMesh.new(), from, Vector3(3.25, top, 21.0), 0.0)
	sea.add(BoxMesh.new(), from, Vector3(1.25, top, 0.25), 0.0)
	_check(sea.list.is_empty(), "none floats on ice or on the land")
	game.world_root.free()


## The spring's petals: falling off a blossoming crown and lying strewn round it, as many shown as have fallen
## (Effects.petals_lying_at: a few as the trees blossom, all as the blossom goes, gone a while after); none
## for a tree that does not blossom, none on its trunk.
func _test_petals() -> void:
	var end := 0.6
	_check(Effects.petals_lying_at(Clock.AUTUMN, 0.1, end) == 0.0 and Effects.petals_lying_at(Clock.SPRING, 0.0, end) == 0.0,
		"no petals lie out of spring nor as it starts")
	var early := Effects.petals_lying_at(Clock.SPRING, end - 0.2, end)
	_check(early > 0.1 and early < 0.4, "a few lie while the trees blossom (%.2f)" % early)
	_check(Effects.petals_lying_at(Clock.SPRING, end, end) > 0.95, "all of them as the blossom goes")
	_check(Effects.petals_lying_at(Clock.SPRING, end + Effects.PETALS_LIE, end) == 0.0, "gone PETALS_LIE later")
	var bloom := -1
	var bare := -1
	for i in Trees.SPECIES.size():
		var sp: Dictionary = Trees.SPECIES[i]
		if sp.dead:
			continue
		if sp.blossom != null and bloom < 0:
			bloom = i
		elif sp.blossom == null and bare < 0:
			bare = i
	if bloom < 0 or bare < 0:
		_check(false, "a species that blossoms and one that does not")
		return
	var e = Effects.new()
	e._make_petals()
	var w := Orchard.new()
	w.trees[Vector2i(0, 0)] = bloom
	w.trees[Vector2i(30, 0)] = bare
	e.world = w
	for i in 200:
		e._place_petals(Vector2.ZERO)
	var mm: MultiMesh = e.petals_lying.multimesh
	_check(e.petals.emission_points.size() == Effects.PETALS_FALLING, "petals fall off the blossoming crown only")
	_check(mm.instance_count > Effects.PETALS_LYING / 2 and mm.instance_count <= Effects.PETALS_LYING,
		"and lie round it (%d)" % mm.instance_count)
	# Read from the strewn buffers (a headless MultiMesh keeps no transforms).
	var on_trunk := 0
	for buf: PackedFloat32Array in e._petal_strewn.values():
		for k in range(0, buf.size(), Effects.PETAL_FLOATS):
			var at := Vector3(buf[k + 3], buf[k + 7], buf[k + 11])
			if floori(at.x / Effects.CELL) == 0 and floori(at.z / Effects.CELL) == 0 or at.y < 11 * Effects.CELL \
					or Vector2(at.x, at.z).length() > Effects.PETAL_SPREAD + Effects.PETAL_AHEAD + 0.5:
				on_trunk += 1
	_check(on_trunk == 0, "on the ground round the trunk, none on it (%d)" % on_trunk)
	e._show_petals(0.5)
	_check(e.petals_lying.visible and is_equal_approx(float((mm.mesh as QuadMesh).material.get_shader_parameter("shown")), 0.5),
		"half of them shown")
	e._show_petals(0.0)
	_check(not e.petals_lying.visible, "none once they are gone")
	e.free()


## The hail on the ground (HailGround): clumps on open land, the same each time, none where the surf runs nor
## by a burning fire, and nothing kept once it has melted.
func _test_hail_ground() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var hops := CPUParticles3D.new()
	var g = HailGround.new(hops)
	g._ready()
	g.world = w
	var strewn := func() -> PackedFloat32Array:
		g._buf = PackedFloat32Array()
		for z in range(8, 40):
			for x in range(8, 40):
				g._strew(x, z)
		return g._buf
	var open: PackedFloat32Array = strewn.call()
	_check(open.size() / 20 > 300, "hail lies on open land (%d clumps)" % (open.size() / 20))
	_check(strewn.call() == open, "the same clumps each time")
	g.fires = [{"at": Vector3(24, 1, 24) * WorldData.CELL}]
	var by_fire: PackedFloat32Array = strewn.call()
	var near := 0
	for k in range(0, by_fire.size(), 20):
		if Vector2(by_fire[k + 3], by_fire[k + 11]).distance_to(Vector2(24, 24) * WorldData.CELL) < (HailGround.WARM - 1.5) * WorldData.CELL:
			near += 1
	_check(near == 0 and by_fire.size() < open.size(), "none by a burning fire (%d)" % near)
	g.fires = []
	w.sea_level = 0
	w.set_cell(24, 0, 24, Mat.WATER)
	_check(g._washed(27, 1, 24) and not g._washed(27, 2, 24) and not g._washed(45, 1, 40), "the surf's strip is by the sea, level with it")
	var clock := Clock.new()
	clock.hail_lies = 0.5
	g.budget = 1000000
	g.update(0.1, Vector2(12, 12), 0.5, clock, 1.0, true, true)
	_check(g.visible and not g._laid.is_empty(), "the chunks round the view are strewn")
	clock.hail_lies = 0.0
	g.update(0.1, Vector2(12, 12), 0.5, clock, 1.0, true, true)
	_check(not g.visible and g._laid.is_empty(), "nothing is kept once it has melted")
	g.free()
	hops.free()


func _test_fire_shadows_blank() -> void:
	var f = FireShadows.new()
	f._ready()
	var b: PackedFloat32Array = f.multimesh.buffer
	_check(not f.visible and b.size() == FireShadows.MAX_SHADOWS * 20 and b.count(0.0) == b.size(),
		"fire shadows start hidden with every instance zeroed")
	f.free()


## The walls keep a fire's light in whatever the shadows setting: the map of the cells round
## each light is made and handed to the shaders (light_spots, light_blocks) also when the
## shadows are not drawn («real», where only one light has a cube shadow, or none): the torch,
## the other fires and the lamps shone through walls there (2026-12-08).
func _test_walls_any_setting() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 4, z, Mat.STONE)
	w.set_cell(20, 5, 24, Mat.STONE)
	var g := WallsGame.new()
	g.world = w
	var light := OmniLight3D.new()
	light.omni_range = 8.0
	light.light_energy = 1.0
	var at := Vector3(24.5, 5.0, 24.5) * WorldData.CELL
	g.effects.fires.append({"light": light, "at": at, "unit": Vector3i(24, 5, 24)})
	g.player.position = at + Vector3(1.0, 0.0, 0.0)
	var f = FireShadows.new(g)
	f._ready()
	f.enabled = false
	for i in FireShadows.MAP / FireShadows.MAP_ROWS + 2:
		f._process(0.0)
	var spots: PackedFloat32Array = f._spots_for
	_check(spots.size() == FireShadows.MAX_LIGHTS * 12 and spots[FireShadows.MAX_LIGHTS * 4 + 3] == 2.0,
		"the fire's map is handed to the shaders with no shadows drawn")
	var m: Dictionary = f._maps.get(Vector3i(24, 5, 24), {})
	var y: int = 5 - (m.get("level", 0) - FireShadows.BELOW)
	var o: Vector2i = Vector2i(20, 24) - m.get("origin", Vector2i.ZERO)
	_check(m.has("data") and m.data[(y >> 3) * FireShadows.MAP * FireShadows.MAP + o.y * FireShadows.MAP + o.x] & (1 << (y & 7)) != 0,
		"and holds the wall beside it")
	_check(not f.visible, "while no wedge is drawn")
	f.free()
	light.free()
	g.player.torch.free()
	# The torch gives way to a fire near (Effects.torch_off), not to one behind a wall.
	var e = Effects.new()
	e.world = w
	e.fires = [{"at": at, "light_off": Vector3(0.0, 0.6, 0.0)}]
	var by := at + Vector3(-3.0, 0.0, 0.0)
	_check(e.torch_off(by) > 0.9, "the torch gives way to a fire in the open")
	for up in range(5, 8):
		w.set_cell(22, up, 24, Mat.STONE)
	_check(e.torch_off(by) == 0.0, "and burns whole with a wall between them")
	e.free()


## A cell dug or built by a fire is on its map in the next frame, not once the map is made anew row by row (rock laid
## bare by a blow was black for some frames), and a change while the map is being made is not lost: each time the map
## is the one made from nothing.
func _test_walls_mended() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			for y in range(3, 6 + (x + z) % 3):
				w.set_cell(x, y, z, Mat.STONE if x > 20 else Mat.DIRT)
	w.blockers[Vector3i(26, 7, 24)] = AABB(Vector3.ZERO, Vector3(1.0, 2.0, 1.0))
	var g := WallsGame.new()
	g.world = w
	var light := OmniLight3D.new()
	light.omni_range = 8.0
	light.light_energy = 1.0
	var at := Vector3(24.5, 7.0, 24.5) * WorldData.CELL
	g.effects.fires.append({"light": light, "at": at, "unit": Vector3i(24, 7, 24)})
	g.player.position = at
	var f = FireShadows.new(g)
	f._ready()
	f.enabled = false
	f._campfires_known = true
	for i in FireShadows.MAP / FireShadows.MAP_ROWS + 2:
		f._process(0.0)
	var held: Dictionary = f._maps.get(Vector3i(24, 7, 24), {})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wrong := 0
	for i in 40:
		if i == 20:
			# From here on the map is being made anew meanwhile.
			held.stale = true
		var c := Vector3i(rng.randi_range(6, 42), rng.randi_range(4, 9), rng.randi_range(6, 42))
		w.set_cell(c.x, c.y, c.z, Mat.AIR if i % 3 < 2 else Mat.DIRT)
		f._on_cell_changed(c)
		f._process(0.0)
		var whole := {"origin": held.origin, "level": held.level, "data": PackedByteArray()}
		whole.data.resize(FireShadows.MAP * FireShadows.MAP_ROWS_TALL)
		for row in FireShadows.MAP:
			f._map_row(w, whole, row)
		f._map_blockers(w, whole)
		wrong += int(whole.data != held.data or f._atlas_for[0] != held.data)
	_check(wrong == 0, "a fire's map is mended in the frame a cell changes (%d of 40 differ)" % wrong)
	_check(not held.has("next"), "and the one being made meanwhile is done")
	f.free()
	light.free()
	g.player.torch.free()


## On «real» and «realistic» only the nearest light has a cube shadow; the other fires, the lamps and the
## torch beside it draw the player's, the animals', the campfires' and the trunks' shadows on the ground as on
## «drawn» (user 2026-12-08), and the real one draws none, as it throws them itself.
func _test_drawn_beside_real() -> void:
	var g := WallsGame.new()
	g.world = WorldData.new(40, Vector2i(16, 16))
	var f = FireShadows.new(g)
	f._ready()
	f._campfires_known = true
	f._ground_y = 0.0
	g.player.position = Vector3(2.0, 0.0, 0.0)
	var l := {"id": Vector3i(0, 0, 0), "at": Vector3.ZERO, "height": FireShadows.FIRE_HEIGHT, "range": 6.0,
		"strength": 1.0, "torch": false, "held": false, "real": false, "player_real": false, "index": 0}
	_check(f._cast_all(l, 0) == 1, "a fire with no real shadow draws the player's")
	l.player_real = true
	_check(f._cast_all(l, 0) == 0, "nor one with the player's real shadow («realistic»)")
	l.real = true
	_check(f._cast_all(l, 0) == 0, "the fire with a real shadow draws none")
	# A light in a hand: the player's own throws no shadow of them, another player's does (user 2026-12-11).
	l.real = false
	l.player_real = false
	l.torch = true
	l.held = true
	_check(f._cast_all(l, 0) == 0, "the player's own torch draws no shadow of them")
	l.held = false
	_check(f._cast_all(l, 0) == 1, "a light in another player's hand draws the player's")
	# An animal's fades out short of the light's edge, ANIMAL_SPREAD times as wide at most, as its picture turned to
	# the light throws its real one: a fox by a torch threw a wedge to the edge four times as wide (2026-12-11). A
	# caster as tall as the light still throws its shadow to the edge. (A headless run keeps no instance colours.)
	l.torch = false
	f._wedges.clear()
	var fox := 0.875
	f._cast(l, Vector3(1.5, 0.0, 0.0), fox * FireShadows.ANIMAL_TALL, fox, 0, null, fox * FireShadows.ANIMAL_DEPTH,
		FireShadows.ANIMAL_SPREAD)
	f._cast(l, Vector3(1.5, 0.0, 0.0), 1.0, 0.4, 1, null)
	var reach := sqrt(l.range * l.range - l.height * l.height) - 1.5
	_check(f._wedges.size() == 2 and f._wedges[0][3] < reach - 0.5
		and f._wedges[0][5] <= f._wedges[0][4] * FireShadows.ANIMAL_SPREAD + 0.001,
		"an animal's drawn shadow fades out short of the light's edge: %s" % [f._wedges])
	_check(f._wedges.size() == 2 and absf(f._wedges[1][3] - reach) < 0.001,
		"a caster as tall as the light throws it to the edge: %s" % [f._wedges])
	f.free()
	g.player.torch.free()


## A torch's or a fire's drawn shadow of a trunk is as wide as the trunk drawn in 3D low down (between its foot and the
## fire's height), whatever the tree's size: it took the species' grown girth (Growth.trunk_box), twice a middling
## birch's width (user 2026-12-05).
func _test_trunk_shadow_width() -> void:
	var bad := []
	for species in Trees.SPECIES.size():
		if Trees.SPECIES[species].pictures.is_empty():
			continue
		for scale: float in [0.6, 0.8, 1.0]:
			var col := Vector2i(25, 25)
			var w := WorldData.new(48, Vector2i(64, 64))
			for z in range(col.y - 14, col.y + 15):
				for x in range(col.x - 14, col.x + 15):
					w.set_cell(x, 0, z, Mat.GRASS)
			Growth.place(w, col.x, 1, col.y, species, scale)
			var look: Dictionary = w.trunk_look(col)
			if not look.has("rings"):
				continue
			var f = FireShadows.new({"world": w})
			var width: float = f._girth(Vector3((col.x + 0.5) * WorldData.CELL, WorldData.CELL, (col.y + 0.5) * WorldData.CELL))
			f.free()
			var grown := Growth.own_scale(col) if look.get("grows", false) else 1.0
			var foot := 2.0 * TreeLooks.ring_at(look.rings, 0.0).z * WorldData.CELL * grown
			var up := 2.0 * TreeLooks.ring_at(look.rings, FireShadows.FIRE_HEIGHT / WorldData.CELL).z * WorldData.CELL * grown
			if width > maxf(up, foot) + 0.001 or width < minf(up, foot) - 0.001:
				bad.append([Trees.SPECIES[species].id, scale, width, up, foot])
	_check(bad.is_empty(), "a trunk's drawn shadow is as wide as its bark low down: %s" % [bad])


## The bushes and the wood lying by a fire draw their shadows, from a slope too; one behind another only what is past its
## sides, as two wedges of a light over each other would take its light back twice; a log's falls from along it, not from
## its column as a standing trunk's.
func _test_standing_shadows() -> void:
	var g := {"world": WorldData.new(48, Vector2i(64, 64)), "sky": {"leaf_amount": 1.0}, "actions": null}
	var w: WorldData = g.world
	for z in range(10, 40):
		for x in range(10, 40):
			w.set_cell(x, 0, z, Mat.GRASS)
	var f = FireShadows.new(g)
	f._ready()
	var cell := WorldData.CELL
	var l := {"id": Vector3i(0, 0, 0), "at": Vector3(25.5, 1.0, 25.5) * cell, "height": FireShadows.FIRE_HEIGHT, "range": 6.0,
		"strength": 1.0, "torch": false, "held": false, "real": false, "player_real": false, "index": 0}
	var tall := 0
	for i in Bushes.TYPES.size():
		if FireShadows._bush_size(i, Vector2i(29, 25)).y > FireShadows._bush_size(tall, Vector2i(29, 25)).y:
			tall = i
	w.add_bush(Vector3i(29, 1, 25), tall)
	_check(f._cast_standing(l, 0) == 1 and absf(f._wedges[0][2].angle()) < 0.01,
		"a bush by a fire draws its shadow away from it: %s" % [f._wedges])
	f._wedges.clear()
	w.add_bush(Vector3i(33, 1, 25), tall)
	_check(f._cast_standing(l, 0) == 1, "one right behind it draws none of its own: %s" % [f._wedges])
	w.add_bush(Vector3i(25, 3, 29), tall)
	_check(f._cast_standing(l, 0) == 2, "one up a slope does")
	f._wedges.clear()
	var oak := Trees.index("plants:oak")
	w.set_cell(18, 1, 25, Mat.LOG)
	w.add_tree(18, 25, oak)
	w.tree_pieces[Vector2i(18, 25)] = 0
	var lying: Array = f._lying(Vector2i(18, 25), Vector3(18.5, 1.0, 25.5) * cell)
	_check(not lying.is_empty() and lying.all(func(c: Array) -> bool: return c[1] < 1.5 and c[3] > 0.0),
		"a log's shadow falls from along its bark, as high as it lies: %s" % [lying])
	f.free()


## Every placed thing's merged mesh (VoxelModel.build_merged_mesh, optimization row 16) covers
## the very faces of its unmerged one with their colours and flags, cut by the floors' cut too,
## and its caster (shape only) the same faces but the glass's; and it is far lighter.
func _test_merged_things() -> void:
	var bad := []
	var tris := [0, 0, 0]
	var kinds := {}
	for id: String in Items.IDS:
		var kind: String = Items.get_item(id).get("prop", "none")
		if kind != "none":
			kinds[kind] = true
	_check(kinds.size() > 20, "the things to merge are found: %d" % kinds.size())
	for kind: String in kinds:
		var models := [VoxelProps.prop(kind)]
		models.append(models[0].cut_below(maxi(1, models[0].top() / 2)))
		for model in models:
			if model.voxels.is_empty():
				continue
			var whole: ArrayMesh = model.build_mesh(null, VoxelContour.NONE)
			var merged: ArrayMesh = model.build_merged_mesh(false, VoxelContour.NONE)
			var shape: ArrayMesh = model.build_merged_mesh(true)
			var faces: Variant = _unit_faces(whole, false)
			if _unit_faces(merged, false) != faces:
				bad.append(kind)
			# Glass casts no shadow: the caster is the shape of the rest.
			var opaque = model.get_script().new()
			for p: Vector3i in model.voxels:
				if not model.glass.has(p):
					opaque.set_like(p, model, p)
			if _unit_faces(shape, true) != _unit_faces(opaque.build_mesh(null, VoxelContour.NONE), true):
				bad.append(kind + " (caster)")
			tris[0] += whole.surface_get_array_index_len(0) / 3
			tris[1] += merged.surface_get_array_index_len(0) / 3
			tris[2] += shape.surface_get_array_index_len(0) / 3
	_check(bad.is_empty(), "merged things cover their faces as before: %s" % [bad])
	_check(tris[1] * 2 < tris[0] and tris[2] <= tris[1], "merged things are lighter: %s" % [tris])


## The unit squares a mesh's quads cover: a key per voxel face (its normal and corner) -> its
## colour and packed word (`shape` only the face), each covered once at most (else null).
static func _unit_faces(mesh: ArrayMesh, shape: bool) -> Variant:
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var out := {}
	for q in verts.size() / 4:
		var lo := verts[q * 4]
		var hi := lo
		for k in 4:
			lo = lo.min(verts[q * 4 + k])
			hi = hi.max(verts[q * 4 + k])
		var n := normals[q * 4]
		var what: Variant = true if shape else [colors[q * 4], uv2s[q * 4]]
		for x in range(int(lo.x), maxi(int(hi.x), int(lo.x) + 1)):
			for y in range(int(lo.y), maxi(int(hi.y), int(lo.y) + 1)):
				for z in range(int(lo.z), maxi(int(hi.z), int(lo.z) + 1)):
					var key := [n, Vector3(x, y, z)]
					if out.has(key):
						return null
					out[key] = what
	return out


## A door and a window look alike from both sides (user 2026-11-27: the back had no handle),
## and a thing cut by the build mode's cut of the floors is closed by dark caps, not hollow.
func _test_two_faced_and_cut() -> void:
	var door = VoxelProps.prop("door")
	var drawn = VoxelProps.of_item(Items.get_item("tools:door"), false)
	var back := 0
	var same := true
	for p: Vector3i in door.voxels:
		var twin := Vector3i(p.x, p.y, 1 - p.z)
		if not door.voxels.has(twin) or door.voxels[twin] != door.voxels[p]:
			same = false
		if p.z < 0:
			back += 1
	var handles := 0
	for p: Vector3i in drawn.voxels:
		if p.z > 1:
			handles += 1
	_check(same and back == handles and back > 0, "a door's back is its front mirrored, its handle too: %d, %d" % [back, handles])
	var window = VoxelProps.prop("window_1x2")
	var mirrored := true
	for p: Vector3i in window.voxels:
		var twin := Vector3i(p.x, p.y, 7 - p.z)
		if not window.voxels.has(twin) or window.voxels[twin] != window.voxels[p]:
			mirrored = false
	_check(mirrored, "a window's two faces are alike")
	var cut = door.cut_below(8)
	var over := 0
	for p: Vector3i in cut.voxels:
		if p.y >= 8:
			over += 1
	var capped := 0
	for p: Vector3i in door.voxels:
		if p.y == 7 and door.voxels.has(p + Vector3i.UP):
			capped += 1
	_check(over == 0 and cut.top() == 8 and door.top() == 16 and cut.capped.size() == capped and capped > 0,
		"cut at a cell's height it keeps its voxels below, each cut over capped: %d of %d" % [cut.capped.size(), capped])
	var colours := {}
	for v in door.cut_below(8).build_mesh().surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		colours[v] = true
	var dark := 0
	for v: Color in colours:
		if v.r < 0.2 and v.g < 0.2:
			dark += 1
	_check(dark > 0, "the caps are darker than the wood")
	# Of one that hangs over the cut nothing is left.
	var heard := ScriptErrors.new()
	OS.add_logger(heard)
	var none: Array = [door.cut_below(0).build_merged_mesh(), door.cut_below(0).build_mesh()]
	OS.remove_logger(heard)
	_check(none.all(func(m: ArrayMesh) -> bool: return m.get_surface_count() == 0) and heard.engine.is_empty(),
		"a thing wholly over the cut is a mesh with nothing in it, and no error of the engine's: %s" % [heard.engine])


## How the view in layers takes each thing set down goes by a flag on every face of its mesh (VoxelModel.marks,
## layer_keeps_thing in layers.gdshaderinc; user 2026-12-22: lamps under a ceiling and a mirror's top were cut to scraps a step
## from the wall): a light has a light's, standing, hung or turned; a thing of a room a room's, cut by the build mode's
## cut too; a door, a window, a hatch or a ladder, which goes with its building, none. The models read are left
## without: what lies on the ground or is held is drawn from them.
func _test_layer_marks() -> void:
	var props = Props.new({})
	var wrong := []
	var parts := []
	var things := 0
	var lights := 0
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		var kind: String = item.get("prop", "none")
		if kind != "none" and Items.with_prop(kind) == id and not Props._campfire(id):
			var part := Items.prop_category(item) == "building"
			if part:
				parts.append(kind)
			things += 1
			if props._model(kind).marks != (0 if part else ChunkMesher.ROOM_VOXEL) or VoxelProps.prop(kind).marks != 0:
				wrong.append(id)
		if not Placed.is_light_item(id):
			continue
		lights += 1
		var drawn := [props._standing_turned(id, 0), props._standing_turned(id, 1)]
		for hang: int in [1, 2, Placed.HANG_CEILING]:
			if Placed.hangs_on(id, hang):
				drawn.append(props._hung(id, hang, 0, false).mesh)
		if drawn.any(func(mesh: ArrayMesh) -> bool: return _marks_of(mesh) != [ChunkMesher.LIGHT_VOXEL]) \
				or VoxelProps.standing(item).marks != 0 or VoxelProps.drop(item) != null and VoxelProps.drop(item).marks != 0:
			wrong.append(id)
	_check(wrong.is_empty(), "each thing and light is marked for the view in layers, the models read are not: %s" % [wrong])
	_check(things > 50 and lights > 10 and ["door", "window_1x2", "hatch", "ladder"].all(func(k: String) -> bool: return k in parts),
		"the things looked over: %d, lights %d, parts of a building %s" % [things, lights, parts])
	var chest = props._model("chest", 1)
	_check(_marks_of(chest.build_mesh()) == [ChunkMesher.ROOM_VOXEL] and _marks_of(chest.build_merged_mesh()) == [ChunkMesher.ROOM_VOXEL]
		and _marks_of(chest.cut_below(4).build_mesh()) == [ChunkMesher.ROOM_VOXEL]
		and _marks_of(props._model("door").build_mesh()) == [0], "every face of its mesh has the mark, merged or cut")
	# The two hold each other: let go, or its meshes stay past the end.
	props.decor = null
	var bits := [ChunkMesher.FOLIAGE_VOXEL, ChunkMesher.GLOW_VOXEL, ChunkMesher.GLASS_VOXEL, ChunkMesher.ROOM_VOXEL,
		ChunkMesher.SHADED_VOXEL, ChunkMesher.LIGHT_VOXEL]
	var all := 0
	for bit: int in bits:
		_check(bit & all == 0, "a voxel's flag %d is a bit of its own" % bit)
		all |= bit


## The marks (ROOM_VOXEL, LIGHT_VOXEL) the faces of voxel mesh `mesh` carry, each found once.
static func _marks_of(mesh: ArrayMesh) -> Array:
	var out := {}
	for uv2: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
		out[(int(uv2.x) / 16384) & (ChunkMesher.ROOM_VOXEL | ChunkMesher.LIGHT_VOXEL)] = true
	return out.keys()


## What flies (a shot, a thing taken up from the ground on its way to the player: Props.fly_shot, fly) is culled by a box
## that holds what the shaders draw all along its way, high over the sea's level too, where only its shadow showed.
func _test_flight_box() -> void:
	var node := MeshInstance3D.new()
	node.scale = Vector3.ONE / 16.0
	var from := Vector3(3.0, 30.0, -4.0)
	var to := Vector3(4.5, 30.6, -5.0)
	node.position = from
	Props._fit_way(node, from, to, 0.5)
	var held := true
	for i in 9:
		node.position = from.lerp(to, i / 8.0) + Vector3(0.0, sin(i / 8.0 * PI) * 0.5, 0.0)
		held = held and (node.transform * node.custom_aabb).has_point(PixelView.shear(node.position))
	_check(held, "the box of a thing in flight holds what is drawn of it all the way")
	node.free()


## A light that burns inside its model (`glow_inside`: a lantern, a pumpkin lantern) shines through voxels of its own
## that glow, for a light set down does not light its own model (user 2026-12-22: a burning lantern's glass was dark
## blue); burnt out it has none. From a ceiling a light hangs on a chain alone, up to the top of its cell: seen from
## above, the ceiling cut away, a plate there was a black square over it.
func _test_lights_inside() -> void:
	var wrong := []
	var inside := 0
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		if not item.get("glow_inside", false):
			continue
		inside += 1
		var burnt := Items.get_item(item.get("burns_to", ""))
		if VoxelProps.standing(item).glowing.is_empty() or not burnt.is_empty() and not VoxelProps.standing(burnt).glowing.is_empty():
			wrong.append(id)
	_check(inside >= 3 and wrong.is_empty() and Items.get_item("tools:lantern").glow_inside,
		"what burns inside shines through its glass, burnt out it does not (%d): %s" % [inside, wrong])
	var over := []
	for p: Vector3i in VoxelProps.hung(Items.get_item("tools:lantern"), true, false).model.voxels:
		if p.y > VoxelProps.CELL_VOXELS / 2:
			over.append(p)
	over.sort()
	_check(over == [Vector3i(0, 5, 0), Vector3i(0, 6, 0), Vector3i(0, 7, 0)], "a chain alone holds a light under the ceiling: %s" % [over])


## A room's lamp shows out in the open at full from dusk on and a little by day, less and less as the sky lights up.
func _test_lamp_open() -> void:
	_check(SkyScript.lamp_open(0.0) == 1.0 and SkyScript.lamp_open(0.4) == 1.0, "a lamp lights the street by night and at dusk")
	_check(is_equal_approx(SkyScript.lamp_open(1.0), SkyScript.LAMP_OPEN_DAY), "a window lays no yellow on a sunny meadow")
	var mid: float = SkyScript.lamp_open(0.5)
	_check(mid < 1.0 and mid > SkyScript.LAMP_OPEN_DAY, "between the two it goes down smoothly (%.2f)" % mid)


## A window glows at night with a light lit under the roof of its room, from the side
## away from the light; not by day, not for a light out in the open, not for one far off,
## and not once it is taken away; its glass alone (not the frame) is drawn.
func _test_window_glow() -> void:
	var g = WindowGlow.new()
	var model = VoxelProps.prop("window_1x2")
	var node := MeshInstance3D.new()
	node.mesh = model.build_mesh()
	node.scale = Vector3.ONE / 16.0
	var cell := Vector3i(10, 4, 10)
	g.add(cell, node, model)
	var sky := WindowSky.new()
	var mid: Vector3 = g.windows[cell].mid
	var inside := mid + Vector3(0.0, -0.3, -2.0)
	var lamps: Array = [{"at": inside, "placed": {}, "reach": 7.0}]
	var roofed := func(p: Vector3) -> bool: return p.z < mid.z
	for i in 20:
		g.update(0.1, sky, [], lamps, roofed)
	var w: Dictionary = g.windows[cell]
	_check(w.amount > 0.3 and w.glow != null and w.glow.visible, "a window glows at night with a lamp in its room (%.2f)" % w.amount)
	var mat: ShaderMaterial = w.glow.material_override
	_check((mat.get_shader_parameter("source") as Vector3).is_equal_approx(inside), "its glass glows away from the lamp")
	var glass: ArrayMesh = w.glow.mesh
	_check(glass.get_aabb().size.z < 4.0 and glass.get_aabb().size.x < node.mesh.get_aabb().size.x,
		"only the glass glows, not the frame")
	sky.sky_light = 1.0
	g._wait = 0.0
	for i in 40:
		g.update(0.1, sky, [], lamps, roofed)
	_check(w.amount == 0.0 and not w.glow.visible, "no glow by day")
	sky.sky_light = 0.0
	lamps[0].at = mid + Vector3(0.0, -0.3, 2.0)
	g._wait = 0.0
	g.update(0.1, sky, [], lamps, roofed)
	_check(w.target == 0.0, "a lamp out in the open does not light the glass")
	lamps[0].at = mid + Vector3(0.0, -0.3, -9.0)
	g._wait = 0.0
	g.update(0.1, sky, [], lamps, roofed)
	_check(w.target == 0.0, "a lamp beyond its reach does not either")
	g.remove(cell)
	_check(g.windows.is_empty(), "a window taken away is forgotten")
	node.free()
	# Windows whose nodes were freed before `remove` (a thing taken away and freed in
	# the same frame) are let go while glowing, and the others still glow (REND-9).
	var nodes: Array[MeshInstance3D] = []
	for i in 6:
		var n := MeshInstance3D.new()
		n.mesh = model.build_mesh()
		nodes.append(n)
		g.add(cell + Vector3i(i, 0, 0), n, model)
	lamps[0].at = mid + Vector3(2.0, -0.3, -2.0)
	g._wait = 0.0
	g.update(0.1, sky, [], lamps, roofed)
	for i in [0, 2, 3]:
		nodes[i].free()
	for i in 5:
		g.update(0.1, sky, [], lamps, roofed)
	_check(g.windows.size() == 3 and g.windows.keys().all(func(c: Vector3i) -> bool: return c.x - cell.x in [1, 4, 5])
		and g.windows.values().all(func(v: Dictionary) -> bool: return v.amount > 0.0),
		"windows freed before they were taken away are let go, the others glow on: %s" % [g.windows.keys()])
	for i in [1, 4, 5]:
		nodes[i].free()


## The rainbow (AirEffects._rainbow): it comes after rain with the sun out by day, and
## not in the rain, under thick clouds, at night, under a roof or long after the rain.
func _test_rainbow() -> void:
	var air = AirEffects.new({"view": null}, null)
	var sky := {"sun_height": 0.2, "to_sun": Vector3(0.6, 0.4, 0.5), "after_rain": 1.0}
	var clock := {"rain": 0.0, "hail": 0.0, "snowing": 0.0, "clouds": 0.3, "fog": 0.0}
	var after := func(changes: Dictionary, indoor := false) -> float:
		var s := sky.duplicate()
		var c := clock.duplicate()
		for k: String in changes:
			if s.has(k):
				s[k] = changes[k]
			else:
				c[k] = changes[k]
		air.rainbow = 0.0
		for i in 100:
			air._rainbow(1.0, true, s, c, indoor)
		return air.rainbow
	_check(after.call({}) > 0.9, "rainbow: after rain with the sun out")
	_check(after.call({"rain": 0.5}) == 0.0, "rainbow: none in the rain")
	_check(after.call({"clouds": 0.8}) == 0.0, "rainbow: none under thick clouds")
	_check(after.call({"sun_height": -0.3}) == 0.0, "rainbow: none at night")
	_check(after.call({"after_rain": 0.0}) == 0.0, "rainbow: none long after the rain")
	_check(after.call({}, true) == 0.0, "rainbow: none under a roof")
	_check(after.call({"sun_height": 1.0}) < after.call({"sun_height": 0.2}), "rainbow: fainter at noon")
	air.free()


## The northern lights (AirEffects._aurora): over a land with `aurora` on a dark clear winter
## night; none by day, out of winter, under clouds, in snowfall, under a roof or over other land;
## a full moon dims them; some nights have none, the same night on both sides of midnight.
func _test_aurora() -> void:
	var air = AirEffects.new({"view": null}, null)
	var night := 0
	for n in range(1, 40):
		if Clock.northern_lights(n) > 0.0:
			night = n
			break
	var sky := {"aurora_land": 1.0, "sun_light": 0.0, "moon": 0.0}
	var clock := {"rain": 0.0, "hail": 0.0, "snowing": 0.0, "sand": 0.0, "clouds": 0.2, "fog": 0.0,
		"season": Clock.WINTER, "day": night, "time_of_day": 0.1}
	var after := func(changes: Dictionary, indoor := false) -> float:
		var s := sky.duplicate()
		var c := clock.duplicate()
		for k: String in changes:
			if s.has(k):
				s[k] = changes[k]
			else:
				c[k] = changes[k]
		air.aurora = 0.0
		for i in 40:
			air._aurora(1.0, true, s, c, indoor)
		return air.aurora
	_check(night > 0, "aurora: some nights have it")
	_check(after.call({}) > 0.2, "aurora: on a dark clear winter night over a polar land")
	_check(after.call({"day": night - 1, "time_of_day": 0.9}) == after.call({}), "aurora: the same night before midnight")
	_check(after.call({"sun_light": 1.0}) == 0.0, "aurora: none by day")
	_check(after.call({"season": 1}) == 0.0, "aurora: none out of winter")
	_check(after.call({"clouds": 0.8}) == 0.0, "aurora: none under clouds")
	_check(after.call({"snowing": 0.5}) == 0.0, "aurora: none in snowfall")
	_check(after.call({"aurora_land": 0.0}) == 0.0, "aurora: none over other land")
	_check(after.call({}, true) == 0.0, "aurora: none under a roof")
	_check(after.call({"moon": 1.0}) < after.call({}), "aurora: a full moon dims it")
	var none := false
	for n in range(1, 60):
		none = none or Clock.northern_lights(n) == 0.0
	_check(none, "aurora: some nights have none")
	air.free()


## The wind's waves run the nearest of 8 ways to the wind at once at first; later they
## turn only once it is well off their way (not back and forth for a wind between two),
## dithered over WAVE_TURN seconds; hidden with their part.
func _test_wave_ways() -> void:
	var water = WaterEffects.new(WaveGame.new(), null)
	var sky := WindSky.new()
	sky.wind_now = Vector2(0.0, 2.0)
	water._waves(0.1, sky)
	var v: Vector4 = water.game.water_mat.get_shader_parameter("waves")
	_check(v == Vector4(2.0, 2.0, 1.0, 1.0), "a wind to the south runs the waves south at once (%s)" % v)
	sky.wind_now = Vector2(1.0, 1.4)
	water._waves(0.1, sky)
	v = water.game.water_mat.get_shader_parameter("waves")
	_check(v.x == 2.0 and v.y == 1.0 and v.z < 0.1, "a wind turned well to the south-east starts turning them (%s)" % v)
	for i in 40:
		water._waves(0.1, sky)
	v = water.game.water_mat.get_shader_parameter("waves")
	_check(v.y == 1.0 and v.z == 1.0, "and they have turned after WAVE_TURN seconds (%s)" % v)
	sky.wind_now = Vector2(cos(deg_to_rad(70.0)), sin(deg_to_rad(70.0))) * 2.0
	water._waves(0.1, sky)
	v = water.game.water_mat.get_shader_parameter("waves")
	_check(v.y == 1.0 and v.z == 1.0, "a wind nearer south but not well off keeps them (%s)" % v)
	# The gust is over and a lull blows the other way: the waves still there run on as they ran.
	sky.wind_now = Vector2(-0.1, -0.1)
	for i in 40:
		water._waves(0.1, sky)
	v = water.game.water_mat.get_shader_parameter("waves")
	_check(v.y == 1.0 and v.z == 1.0, "a lull never turns the waves a gust left (%s)" % v)
	water.hidden[WaterEffects.WAVES_PART] = true
	water._waves(0.1, sky)
	v = water.game.water_mat.get_shader_parameter("waves")
	_check(v.w == 0.0, "hidden, the shader is told so (%s)" % v)
	water.free()


## The wakes of the vessels going (WaterEffects.boat_wakes): each its WAKE_POINTS points
## in its own half of `boat_wake`, the rest marked past the last; cleared once when none
## goes, and when their part is hidden.
func _test_boat_wakes() -> void:
	var water = WaterEffects.new(WaveGame.new(), null)
	var mat: ShaderMaterial = water.game.water_mat
	var trail: Array[Vector4] = [Vector4(1.0, 2.0, 1.0, 5.0), Vector4(1.0, 1.5, 0.8, 5.0)]
	water.boat_wakes([trail])
	var p: PackedVector4Array = mat.get_shader_parameter("boat_wake")
	_check(p.size() == WaterEffects.BOAT_WAKES * WaterEffects.WAKE_POINTS, "a point for each of the wakes' places (%d)" % p.size())
	_check(p[0] == trail[0] and p[1] == trail[1] and p[2].w < -999.0 and p[WaterEffects.WAKE_POINTS].w < -999.0,
		"the one wake first, its end and the second wake marked empty (%s)" % [p.slice(0, 3)])
	water.boat_wakes([])
	p = mat.get_shader_parameter("boat_wake")
	_check(p[0].w < -999.0, "none going clears it (%s)" % p[0])
	water.hidden[WaterEffects.BOAT_WAKES_PART] = true
	water.boat_wakes([trail])
	p = mat.get_shader_parameter("boat_wake")
	_check(p[0].w < -999.0, "hidden, none is drawn (%s)" % p[0])
	water.free()


## The trails of lights on the water (WaterEffects._glints) are each of its light's colour: a campfire's and a torch's
## the common flame's, sulphur's blue, mushrooms' teal, and the one in the hand another as the light there changes.
func _test_glint_colors() -> void:
	var e = Effects.new()
	var water = WaterEffects.new(GlintGame.new(), e)
	var held: CPUParticles3D = e.torch_flame()
	held.emitting = true
	e.torch_flames.append(held)
	e.add_lamp(Vector3(1.0, 0.0, 0.0), 6.0, {}, "tools:sulfur_lantern").light.visible = true
	e.add_lamp(Vector3(2.0, 0.0, 0.0), 6.0, {}, "tools:glow_lamp").light.visible = true
	e.add_campfire(Vector3.ZERO, null, Vector3(3.0, 0.0, 0.0))
	var trails := func() -> PackedVector3Array:
		water._glints({"sun_light": 0.0})
		return water.game.water_mat.get_shader_parameter("fire_glint_colors")
	var c: PackedVector3Array = trails.call()
	var common: Color = WaterEffects.FLAME_GLINT
	_check(c.size() == WaterEffects.GLINTS and c[0] == Vector3(common.r, common.g, common.b) and c[3] == c[0],
		"a torch and a campfire glitter in a common flame's colour: %s" % [c])
	_check(c[1].z > c[1].y and c[1].y > c[1].x and c[2].y > c[2].z and c[2].z > c[2].x, "burning sulphur in blue, mushrooms in teal: %s" % [c])
	e.flame_style(held, "tools:firefly_jar")
	var jar: PackedVector3Array = trails.call()
	_check(jar[0] == WaterEffects.glint_color(Items.light_tint("tools:firefly_jar")) and jar[0] != c[0] and jar[3] == c[3],
		"a jar of fireflies taken in the hand for the torch glitters in theirs: %s" % [jar])
	var bad := []
	for id: String in Items.IDS:
		var tint: Variant = Items.light_tint(id)
		if tint is Color:
			var g := WaterEffects.glint_color(tint)
			if absf(Color(g.x, g.y, g.z).h - tint.h) > 0.01 or not is_equal_approx(maxf(g.x, maxf(g.y, g.z)), 1.0):
				bad.append([id, tint, g])
	_check(bad.is_empty(), "every light's own colour keeps its hue on the water, as bright as a common flame's: %s" % [bad])
	water.free()
	e.free()


## The sun's path on the water (AirEffects._sun_path) is golden, and goes red with the sun itself on the evening before a
## storm (Sky.sun_red).
func _test_sun_path_color() -> void:
	var air = AirEffects.new(WaveGame.new(), null)
	var path := func(red: float) -> Vector3:
		air._sun_path(true, {"sun_height": 0.12, "to_sun": Vector3(0.3, 0.3, 0.9), "moon": 0.0, "sun_red": red, "RED_SUN": SkyScript.RED_SUN},
			ClearClock.new(), false)
		return air.game.water_mat.get_shader_parameter("sun_path_color")
	var plain: Vector3 = path.call(0.0)
	var red: Vector3 = path.call(0.6)
	_check(plain.y > 0.5 and red.y < plain.y - 0.1 and red.z < plain.z, "the sun's path is redder under a red sun: %s, %s" % [plain, red])
	air.free()


## Leaves on the water (WaterLeaves): only in autumn, by the leaf fall; they come on open
## fresh water by the trees, never on the sea or on land, turn round in circles on still
## water, go with a river's current and stop at its bank, fade when the effect is off and
## are let go when the water freezes.
func _test_water_leaves() -> void:
	var clock := LeafClock.new()
	var sky := LeafSky.new()
	_check(WaterLeaves.share(clock, sky) > 0.5, "autumn: leaves on the water (%s)" % WaterLeaves.share(clock, sky))
	clock.season = Clock.SPRING + 1
	_check(WaterLeaves.share(clock, sky) == 0.0, "summer: none")
	clock.season = Clock.AUTUMN
	var game := LeafGame.new()
	game.view.camera.size = 22.0
	game.player.position = Vector3(5.0, 6.0, 5.0)
	game.view.cam_target = PixelView.screen_plane(game.player.position)
	var leaves = WaterLeaves.new(game, game.world)
	leaves.currents = Flow.new()
	for i in 200:
		leaves.step(0.1, true, clock, sky, 1.0)
	var n: int = leaves._centre.size()
	_check(n == ceili(WaterLeaves.MOST * WaterLeaves.share(clock, sky)), "as many leaves as the leaf fall gives (%d)" % n)
	var on_water := true
	for c: Vector2 in leaves._centre:
		on_water = on_water and c.x < game.world.bank * WorldData.CELL
	_check(on_water, "all on the water")
	_check(leaves.multimesh.visible_instance_count == n, "each one drawn")
	var was: Array = leaves._centre.duplicate()
	for i in 50:
		leaves.step(0.1, true, clock, sky, 1.0)
	var still := true
	for i in mini(n, was.size()):
		still = still and leaves._centre[i].distance_to(was[i]) < 0.05
	_check(still, "on still water they keep their place, turning round in circles")
	leaves.currents.flow = Vector2(2.0, 0.0)
	for i in leaves._ask.size():
		leaves._ask[i] = 0.0
	for i in 600:
		leaves.step(0.1, true, clock, sky, 1.0)
	var east := 0.0
	for c: Vector2 in leaves._centre:
		east = maxf(east, c.x)
	_check(east > game.world.bank * WorldData.CELL - 1.0 and east < game.world.bank * WorldData.CELL,
		"a river carries them east to its bank, where they stop (%s)" % east)
	for i in 40:
		leaves.step(0.1, false, clock, sky, 1.0)
	_check(leaves._centre.is_empty(), "turned off, they fade away")
	_check(leaves._buffer.size() == WaterLeaves.MOST * WaterLeaves.FLOATS, "an empty draw keeps the full-size buffer")
	var empty = WaterLeaves.new(game, game.world)
	empty._draw()
	_check(empty._buffer.size() == WaterLeaves.MOST * WaterLeaves.FLOATS, "no leaf placed: the buffer still fits the MultiMesh")
	empty.free()
	game.world.sea_water = true
	for i in 40:
		leaves.step(0.1, true, clock, sky, 1.0)
	_check(leaves._centre.is_empty(), "none on the sea")
	game.world.sea_water = false
	for i in 40:
		leaves.step(0.1, true, clock, sky, 1.0)
	_check(not leaves._centre.is_empty(), "back on the pond")
	game.world.frozen = true
	leaves.step(0.1, true, clock, sky, 1.0)
	_check(leaves._centre.is_empty(), "frozen over: gone")
	game.world.frozen = false
	leaves.free()
	_test_water_petals(game, clock, sky)
	game.view.camera.free()
	game.player.free()


## In spring the petals of the blossoming trees lie on the water by them (`game`'s pond), as many as on the ground.
func _test_water_petals(game: LeafGame, clock: LeafClock, sky: LeafSky) -> void:
	clock.season = Clock.SPRING
	_check(WaterLeaves.share(clock, sky) == 0.0, "the first day of spring: no petals yet")
	clock.part = WaterLeaves.SkyView.BLOSSOM_END
	_check(WaterLeaves.share(clock, sky) > 0.95, "the blossom gone: all its petals on the water")
	var petals = WaterLeaves.new(game, game.world)
	petals.currents = Flow.new()
	for i in 100:
		petals.step(0.1, true, clock, sky, 1.0)
	_check(petals._centre.is_empty(), "none where no tree blossoms")
	var pink := -1
	for i in Trees.SPECIES.size():
		if pink < 0 and Trees.SPECIES[i].blossom != null:
			pink = i
	var tree := Vector2i(game.world.bank, 10)
	game.world.trees[tree] = pink
	for i in 200:
		petals.step(0.1, true, clock, sky, 1.0)
	var foot := (Vector2(tree) + Vector2(0.5, 0.5)) * WorldData.CELL
	var by_it := true
	for i in petals._centre.size():
		by_it = by_it and petals._centre[i].distance_to(foot) <= WaterLeaves.PETALS_ROUND + 0.5 \
			and petals._centre[i].x < game.world.bank * WorldData.CELL and petals._frame[i] * (WaterLeaves.FLAT.size() + WaterLeaves.PETAL_SHAPES.size()) > WaterLeaves.FLAT.size()
	_check(petals._centre.size() == ceili(WaterLeaves.MOST * WaterLeaves.share(clock, sky)) and by_it,
		"handfuls of petals lie on the water by the blossoming tree alone (%d)" % petals._centre.size())
	petals.free()
	game.world.trees.clear()


## The small effects (AirEffects, WaterEffects, NatureEffects): each part can be hidden
## in «Что рисуется» on its own by a name of its own, the low preset turns them all off
## and the medium one the costliest (the mirroring and the heat), and a dragonfly's
## picture is its pixels.
func _test_small_effects() -> void:
	var names := {}
	var all := []
	for script in [AirEffects, WaterEffects, NatureEffects]:
		var part = script.new(null, null)
		for p: Array in part.parts():
			all.append(p[0])
			names[p[0]] = part
			p[1].call(true)
		_check(part.hidden.size() == part.parts().size(), "%s: each part hides" % script.resource_path.get_file())
		for p: Array in part.parts():
			p[1].call(false)
		_check(part.hidden.is_empty(), "%s: and shows again" % script.resource_path.get_file())
		if part is Node:
			part.free()
	_check(names.size() == all.size() and all.size() == 22, "twenty-two parts, each named once: %s" % [all])
	_test_rainbow()
	_test_aurora()
	_test_wave_ways()
	_test_boat_wakes()
	_test_glint_colors()
	_test_sun_path_color()
	var low: Dictionary = SettingsScript.QUALITIES[0]
	var medium: Dictionary = SettingsScript.QUALITIES[1]
	_check(low.water_fx == 0 and not low.nature_fx and not low.body_fx and not low.heat_fx and not low.drops_fx,
		"the low preset draws none of the small effects")
	_check(medium.water_fx == 1 and not medium.heat_fx and medium.drops_fx, "the medium one leaves out the mirroring and the heat")
	var fly: ImageTexture = NatureEffects._shape(NatureEffects.FLY_UP)
	_check(fly.get_width() == 5 and fly.get_height() == 3 and fly.get_image().get_pixel(0, 0).a > 0.5,
		"a dragonfly is five pixels long with its wings up")


## The air trembles over the ground only over sand and the sea.
func _test_hot_ground() -> void:
	var sand := -1
	for i in Mat.RECORDS.size():
		if Mat.RECORDS[i].get("ground", "") == "sand":
			sand = i
			break
	var w := FakeGround.new()
	w.top = Mat.GRASS
	_check(AirEffects.hot_ground(w, Vector3.ZERO) == 0.0, "no heat haze over grass")
	w.top = sand
	_check(sand < 0 or AirEffects.hot_ground(w, Vector3.ZERO) == 1.0, "heat haze over sand")
	w.water = true
	_check(AirEffects.hot_ground(w, Vector3.ZERO) == 1.0, "heat haze over the sea")


## New sun light dissolves in while the old dissolves out, one change at a time; the
## same light again changes nothing; a screenshot's light is shown at once.
func _test_rays_dissolve() -> void:
	var r = SunRays.new()
	r._ready()
	var one := PackedFloat32Array()
	SunRays._put(one, Vector3(1, 2, 3), Color(0.5, 4.0, 0.1, 1.0))
	var two := PackedFloat32Array()
	SunRays._put(two, Vector3(5, 2, 3), Color(0.5, 4.0, 0.1, 1.0))
	r._show(one, PackedFloat32Array())
	var front: int = r._front
	_check(r._fade == 0.0 and r.beams[front].multimesh.visible_instance_count == 1,
		"new light starts dissolving in")
	_check(r._mats[(1 - front) * 2].get_shader_parameter("fade_out") == true, "and the old dissolving out")
	r._show(two, PackedFloat32Array())
	_check(r._front == front and r._waiting.size() == 2, "the next change waits for this one")
	r._dissolve(1.0)
	_check(r._front != front and r._fade == 0.0 and r.beams[r._front].multimesh.visible_instance_count == 1,
		"then dissolves in in its turn")
	r._dissolve(1.0)
	_check(r.beams[front].multimesh.visible_instance_count == 0, "the old light is gone when done")
	var now: int = r._front
	r._show(two, PackedFloat32Array())
	_check(r._front == now and r._fade == 1.0, "the same light again changes nothing")
	r._show(one, PackedFloat32Array(), true)
	_check(r._front == now and r._fade == 1.0 and r.beams[now].multimesh.visible_instance_count == 1,
		"a screenshot's light is shown at once")
	r.free()


## A game with only a world, for SunRays._work_out.
class RaysGame:
	var world


## A world of 2 x 2 squares of SunRays (4 x 4 chunks) of grass, `trees` trees in its first one.
func _rays_world(trees: int) -> WorldData:
	var w := WorldData.new(48, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 0, z, Mat.GRASS)
	for i in trees:
		w.add_tree(6 + (i % 3) * 9, 8 + i / 3 * 9, 0)
	for z in 4:
		for x in 4:
			w.chunk_at(x * 16, z * 16).final = true
	return w


## A wood has a group of beams in a square, the same every time, each beam's foot and patch on the ground; a few trees have
## none. A square is worked out once its land is laid out, the nearest first, and again when its trees change. The world
## counts each change of its trees, which is what makes the rays look at them.
func _test_rays_work() -> void:
	var r = SunRays.new()
	var g := RaysGame.new()
	g.world = _rays_world(SunRays.WOOD + 1)
	r.game = g
	var way: Vector2 = SunRays._beam_way(Vector3(0.6, 0.5, 0.6).normalized())
	var group = r._group(g.world, Vector2i.ZERO, way)
	var n: int = group.beams.size() / SunRays.INSTANCE_FLOATS
	_check(n >= SunRays.BEAMS.x and n <= SunRays.BEAMS.y and not group.patches.is_empty(),
		"a wood has a group of beams with patches of sun (%d beams)" % n)
	var again = r._group(g.world, Vector2i.ZERO, way)
	_check(again.beams == group.beams and again.patches == group.patches, "the same one every time")
	var grounded := true
	for data: PackedFloat32Array in [group.beams, group.patches]:
		for i in range(0, data.size(), SunRays.INSTANCE_FLOATS):
			grounded = grounded and is_equal_approx(data[i + 7], WorldData.CELL)
	_check(grounded, "the beams and the patches stand on the ground")
	_check(r._group(_rays_world(SunRays.WOOD - 1), Vector2i.ZERO, way).beams.is_empty(), "a few trees are no wood")
	var near := Vector2i.ZERO
	var far := Vector2i(1, 0)
	var chunk: WorldData.Chunk = g.world.chunk_at(48, 0)
	chunk.final = false
	r._laid_view = [Vector2.UP, 1.0, 1.0, Vector2i.ZERO]
	r._laid_way = way
	r._squares.assign([near, far])
	r._work_out(Time.get_ticks_usec(), 1 << 40)
	_check(r._groups.has(near) and not r._groups.has(far) and r._again_at > 0,
		"a square whose land is not laid out yet waits to be looked at again")
	chunk.final = true
	r._next = 0
	r._work_out(Time.get_ticks_usec(), 1 << 40)
	var kept = r._groups[near]
	g.world.add_tree(28, 28, 0)
	r._next = 0
	r._work_out(Time.get_ticks_usec(), 1 << 40)
	_check(r._groups.has(far) and r._groups[near] != kept, "then has its group; a new tree has its square worked out anew")
	kept = r._groups[near]
	r._next = 0
	r._work_out(Time.get_ticks_usec(), 1 << 40)
	_check(r._groups[near] == kept, "and nothing else does")
	r.free()
	# The beams come down the picture from the sun's side whatever its height, never level across it.
	var least := 1.0
	var from_sun := true
	for azimuth in range(-90, 91, 10):
		for height in range(10, 56, 5):
			var a := deg_to_rad(azimuth)
			var sun := Vector3(sin(a) * cos(deg_to_rad(height)), sin(deg_to_rad(height)), cos(a) * cos(deg_to_rad(height)))
			var run: Vector2 = SunRays._beam_way(sun)
			least = minf(least, -run.dot(PixelView.up))
			from_sun = from_sun and run.dot(PixelView.right) * Vector2(sun.x, sun.z).dot(PixelView.right) <= 0.0001
	_check(least > sin(deg_to_rad(9.0)) and from_sun, "the beams slant down from the sun's side (%.2f at least)" % least)
	var world := WorldData.new(40, Vector2i(48, 48))
	var counts := [world.trees_changed]
	world.add_tree(5, 5, 0)
	counts.append(world.trees_changed)
	world.remove_tree(5, 5)
	counts.append(world.trees_changed)
	world.add_tree(6, 6, 0)
	world.remove_chunk(Vector2i(2, 2))
	counts.append(world.trees_changed)
	world.remove_chunk(Vector2i(6 >> WorldData.SHIFT, 6 >> WorldData.SHIFT))
	counts.append(world.trees_changed)
	_check(counts == [0, 1, 2, 3, 4], "the world counts each change of its trees: %s" % [counts])


## The game and the effects as BushBrush and TreeHits see them, the particles off.
class FakeBushGame:
	var world
	var clock := FakeClock.new()


class FakeBushFx:
	var enabled := false
	var trees


## A stride through a bush sways it (TreeHits.sway): its foot, first away from the walker
## along the screen; a stride again soon keeps the sway going instead of starting it over; a
## stride beside the bush leaves it alone; the shaders hold as many shakes as TreeHits keeps.
func _test_bush_brush() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	var cell := Vector3i(10, 5, 10)
	w.bushes[cell] = 0
	var game := FakeBushGame.new()
	game.world = w
	var fx := FakeBushFx.new()
	fx.trees = TreeHits.new(game, fx)
	var brush = BushBrush.new(game, fx)
	var foot: Vector3 = Foliage.bush_foot(w, cell)
	brush.stride(foot + Vector3(0.2, 0.0, 0.0), Vector2(1.0, 0.0), 1.0)
	var shaking: Array = fx.trees._shaking
	_check(shaking.size() == 1 and (shaking[0][0] as Vector3).is_equal_approx(foot),
		"a stride through a bush shakes it, at its foot (%d)" % shaking.size())
	if shaking.size() == 1:
		var away := signf(Vector2(1.0, 0.0).dot(PixelView.right))
		_check(signf(shaking[0][1]) == (away if away != 0.0 else 1.0), "the bush leans away from the walker first")
		shaking[0][2] = 0.2
		brush.stride(foot + Vector3(0.3, 0.0, 0.0), Vector2(1.0, 0.0), 1.0)
		_check(shaking.size() == 1 and is_equal_approx(shaking[0][2], 0.2),
			"a stride again soon keeps the bush swaying, not started over")
	brush.stride(foot + Vector3(0.0, 0.0, 1.2), Vector2(1.0, 0.0), 1.0)
	_check(shaking.size() <= 1, "a stride beside a bush leaves it alone")
	for path in ["res://shaders/tree_volume.gdshader", "res://shaders/leaves.gdshader"]:
		var code := FileAccess.get_file_as_string(path)
		_check(code.contains("uniform vec4 shakes[%d];" % TreeHits.SHAKES), "%s holds TreeHits.SHAKES shakes" % path)
	brush.free()
	fx.trees.free()


## The forest fire drawn with a campfire's flames: a burning tree's tongues stand on its
## crown's leaves open to the air, spread apart; four cells of grass share an emitter, a
## cell going out leaves the others theirs (its points out of sight); no more trees and
## cells burn with flames than the bounds say, the nearest; all gone once it is out.
func _test_wildfire_flames() -> void:
	var w := WorldData.new(40, Vector2i(64, 64))
	for z in 64:
		for x in 64:
			w.set_cell(x, 0, z, Mat.GRASS)
	# A tree at 10, 10: a trunk four high, a crown of leaves 5 x 5 from level 4 to 6.
	for y in range(1, 5):
		w.set_cell(10, y, 10, Mat.LOG)
	for y in range(4, 7):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if w.get_cell(10 + dx, y, 10 + dz) == Mat.AIR:
					w.set_cell(10 + dx, y, 10 + dz, Mat.LEAVES)
	var e = Effects.new()
	e.world = w
	var sky := FireSky.new()
	var clock := FireClock.new()
	e.fire_at(Vector2i(10, 10), [0, 1, false])
	var tree: Dictionary = e.wildfire[Vector2i(10, 10)]
	var spots: Array = tree.spots
	var highest := 0.0
	var apart := INF
	for i in spots.size():
		highest = maxf(highest, spots[i].y)
		for j in i:
			apart = minf(apart, (spots[i] - spots[j]).length())
	_check(spots.size() == Effects.TREE_FLAMES and is_equal_approx(highest, 7.0 * WorldData.CELL) and apart >= WorldData.CELL * 0.99,
		"a tree's tongues stand on its crown, from its top, a cell apart at least: %d, top %.2f, %.2f apart" % [spots.size(), highest, apart])
	var tongues: Array = Effects._tongues(spots)
	var joined := 0
	var most := 0
	for t: Array in tongues:
		joined += t[1]
		most = maxi(most, t[1])
	_check(tongues.size() == Effects.TREE_TONGUES and joined == Effects.TREE_FLAMES and most > 1,
		"neighbouring flames on a crown join into tongues: %d tongues of %d" % [tongues.size(), joined])
	var view := PixelView.screen_plane(Vector3(10.0, 0.5, 10.0) * WorldData.CELL)
	# Two squares of grass, a row of cells burning in each.
	var join := Effects.GRASS_JOIN
	var row: Array[Vector2i] = []
	for i in 2 * join:
		row.append(Vector2i(7 * join + i, 7 * join))
		e.fire_at(row[-1], [1, 1, false])
	e.step_wildfire(0.1, view, clock, sky)
	var flames := func(p: CPUParticles3D) -> Dictionary:
		var ways := {}
		for i in p.emission_points.size():
			var key := "hidden" if p.emission_points[i] == Effects.HIDDEN else "%.2f" % p.emission_normals[i].length()
			ways[key] = ways.get(key, 0) + 1
		return ways
	var tree_flames: CPUParticles3D = tree.set.flames if tree.set != null else null
	_check(tree_flames != null and tree_flames.emitting and tree_flames.emission_shape == CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		and tree_flames.emission_points.size() == Effects.TREE_FLAMES * Effects.FLAME_POINTS
		and tree_flames.emission_normals.size() == tree_flames.emission_points.size()
		and not flames.call(tree_flames).has("hidden") and flames.call(tree_flames).keys().any(func(k: String) -> bool: return float(k) > 1.01),
		"the tree burns with its tongues' flames, joined ones rising faster")
	_check(e._grass_sets.size() == 1 and e._squares.size() == 2 and (e._grass_sets[0].flames as CPUParticles3D).amount == Effects.CAMP_FLAMES * Effects.GRASS_HOLDS,
		"two squares of grass burn as two flames in one set with room for %d campfires' flames" % Effects.GRASS_HOLDS)
	var g: Dictionary = e._grass_sets[0]
	_check(flames.call(g.flames) == {"%.2f" % sqrt(join): 2 * join * Effects.FLAME_POINTS, "hidden": (Effects.GRASS_HOLDS - 2 * join) * Effects.FLAME_POINTS},
		"neighbouring cells burn as one flame grown, the room left out of sight: %s" % flames.call(g.flames))
	var made: Array = g.made
	e._fire_wait = 0.0
	e.step_wildfire(0.1, view, clock, sky)
	_check(is_same(g.made, made), "a look with nothing changed makes no points again")
	e.fire_at(row.pop_back(), [])
	e.step_wildfire(0.1, view, clock, sky)
	_check(flames.call(g.flames) == {"%.2f" % sqrt(join): join * Effects.FLAME_POINTS, "%.2f" % sqrt(join - 1): (join - 1) * Effects.FLAME_POINTS,
		"hidden": (Effects.GRASS_HOLDS - 2 * join + 1) * Effects.FLAME_POINTS} and (g.flames as CPUParticles3D).emitting,
		"a cell going out leaves the rest of its square a smaller flame: %s" % flames.call(g.flames))
	for col: Vector2i in row:
		e.fire_at(col, [])
	e.step_wildfire(0.1, view, clock, sky)
	_check(not (g.flames as CPUParticles3D).emitting and e._squares.is_empty(), "a set with no grass burning stops")
	# Far more than the bounds: the nearest have flames, the rest none. Grass burning in
	# full squares, more cells than all the sets hold; eight trees.
	var whole := 0
	while whole * join * join <= Effects.GRASS_HOLDS * Effects.GRASS_SETS:
		whole += 1
	for dz in join:
		for dx in whole * join:
			e.fire_at(Vector2i(join + dx, 13 * join + dz), [1, 1, false])
	for i in 8:
		var col := Vector2i(30 + (i % 4) * 6, 50 + (i / 4) * 6)
		w.set_cell(col.x, 1, col.y, Mat.LOG)
		e.fire_at(col, [0, 1, false])
	e.step_wildfire(0.1, view, clock, sky)
	var trees := 0
	var cells := 0
	for f: Dictionary in e.wildfire.values():
		trees += 1 if f.set != null else 0
		cells += 1 if f.lit else 0
	_check(trees == Effects.TREE_EMITTERS and cells > 0 and cells <= Effects.GRASS_HOLDS * Effects.GRASS_SETS
		and cells % (join * join) == 0 and tree.set != null
		and e._tree_sets.size() == Effects.TREE_EMITTERS and e._grass_sets.size() == Effects.GRASS_SETS,
		"only the nearest trees and cells have flames, from emitters handed round: %d trees, %d cells" % [trees, cells])
	_check(e._fire_light.visible and not e._fire_light.shadow_enabled, "one light, without a shadow")
	for col: Vector2i in e.wildfire.keys():
		e.fire_at(col, [])
	e.step_wildfire(0.1, view, clock, sky)
	_check(e.wildfire.is_empty() and not e._fire_light.visible
		and e._tree_sets.all(func(t: Dictionary) -> bool: return not (t.flames as CPUParticles3D).emitting)
		and e._grass_sets.all(func(h: Dictionary) -> bool: return not (h.flames as CPUParticles3D).emitting),
		"out, nothing burns and the light goes")
	e.free()


## A frost's steam over open water (2д.5): none from FROST_STEAM up, all at FROST_FULL; its spots
## on open water only, an open hole in the ice near the view among the puffs' first, a crusted one not.
func _test_frost_steam() -> void:
	_check(WaterEffects.steam_strength(WaterEffects.FROST_STEAM) == 0.0 and WaterEffects.steam_strength(5.0) == 0.0,
		"no frost steam in mild air")
	_check(WaterEffects.steam_strength(WaterEffects.FROST_FULL) == 1.0 and WaterEffects.steam_strength(-40.0) == 1.0,
		"all of it in a hard frost")
	var mid := WaterEffects.steam_strength((WaterEffects.FROST_STEAM + WaterEffects.FROST_FULL) * 0.5)
	_check(absf(mid - 0.5) < 0.01, "half of it halfway (%s)" % mid)
	var game := LakeGame.new()
	game.world.ice_holes[Vector2i(4, 2)] = 1.0
	game.world.ice_holes[Vector2i(6, 2)] = -1.0
	var fx := WaterEffects.new(game, null)
	fx.steam = CPUParticles3D.new()
	fx.wisps = CPUParticles3D.new()
	fx._place_steam(Vector2(2.5, 1.5), 0.0)
	var at := fx.steam.position
	var on_open := true
	for v: Vector3 in fx.steam.emission_points:
		var c := Vector2i(floori((v.x + at.x) / WorldData.CELL), floori((v.z + at.z) / WorldData.CELL))
		on_open = on_open and c.x < 20 and (c.x >= 10 or c == Vector2i(4, 2))
	_check(not fx.steam.emission_points.is_empty() and on_open, "the steam's spots on open water only")
	var hole := false
	for v: Vector3 in fx.wisps.emission_points:
		hole = hole or Vector2i(floori((v.x + at.x) / WorldData.CELL), floori((v.z + at.z) / WorldData.CELL)) == Vector2i(4, 2)
	_check(hole and fx.wisps.emission_points.size() <= WaterEffects.WISP_SPOTS, "steam puffs over the open hole")
	fx.steam.free()
	fx.wisps.free()
	fx.free()


## The bubbles over the shellfish: the cells of a shore that breathe are all found, and then the land is not looked over
## again till the player goes on (a phone's frame lost 1 ms to it, 2026-12-23); land with no water is never looked over
## column by column; over a cell dug out they stop at once.
func _test_clam_bubbles() -> void:
	var game := ShoreGame.new()
	var w := AskedWorld.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.BEACH if x < 24 else Mat.WATER)
			w.set_natural(x, 1, z, true)
	game.world = w
	var middle := Vector2i(18, 24)
	game.player.position = Vector3(middle.x + 0.5, 2.0, middle.y + 0.5) * WorldData.CELL
	var there := {}
	while there.size() < 2:
		game.clock.day += 1
		there.clear()
		for z in range(middle.y - ClamBubbles.REACH, middle.y + ClamBubbles.REACH + 1):
			for x in range(middle.x - ClamBubbles.REACH, middle.x + ClamBubbles.REACH + 1):
				if Shellfish.at(w, x, 1, z, game.clock.day) != "":
					there[Vector3i(x, 1, z)] = true
	var fx := ClamBubbles.new(game)
	var frames := ceili(float(2 * ClamBubbles.REACH + 1) / ClamBubbles.ROWS)
	for i in frames:
		fx.update()
	var found := {}
	for c: Vector3i in fx.spots:
		found[c] = true
	_check(found == there, "every cell of the shore that breathes today is found: %s of %s" % [found.keys(), there.keys()])
	w.asked = 0
	for i in 40:
		fx.update()
	_check(w.asked == 0, "standing there the land is not looked over again every frame: %d columns" % w.asked)
	var drawn: int = fx._node.multimesh.visible_instance_count
	w.set_cell(fx.spots[0].x, 1, fx.spots[0].z, Mat.AIR)
	fx.update()
	_check(fx._node.multimesh.visible_instance_count == drawn - ClamBubbles.BUBBLES - ClamBubbles.PORES.size(),
		"a cell dug out bubbles no more: %d dots of %d" % [fx._node.multimesh.visible_instance_count, drawn])
	game.player.position.z += ClamBubbles.STEP * WorldData.CELL
	fx.update()
	_check(w.asked > 0, "the player gone on, the shore round them is looked over anew")
	# Inland: the same sand, and not a drop of water near.
	for z in 48:
		for x in range(24, 48):
			w.set_cell(x, 1, z, Mat.BEACH)
	var dry := ClamBubbles.new(game)
	w.asked = 0
	for i in 3 * frames:
		dry.update()
	_check(w.asked == 0 and dry.spots.is_empty(), "far from water no column is looked at: %d" % w.asked)
	game.player.free()
	game.world_root.free()


## Level land for BlownSnow's ways: a wall `wall` world units east, open water past `shore`.
class BlownLand:
	var wall := 1e9
	var shore := 1e9

	func chunk_at(_x: int, _z: int) -> Variant:
		return self

	func ground_height(x: float, _z: float) -> float:
		if x * 0.5 > shore:
			return -1.0
		return 30.0 if x * 0.5 > wall else 10.0


class BlownGame:
	var world := BlownLand.new()


## The trickles of a ground blizzard (BlownSnow): they run with the wind on the ground, go round a drift, some curl in its
## lee, all at a wall, and end at open water; a way is worked out some points at a time.
func _test_blown_snow() -> void:
	var game := BlownGame.new()
	var blown := BlownSnow.new(game)
	blown._rng.seed = 7
	# Every chunk's drifts are read already: none anywhere.
	for z in range(-6, 7):
		for x in range(-6, 7):
			blown._drifts[Vector2i(x, z)] = [0.0, []]
	var free := BlownSnow.Way.new(blown, Vector2.ZERO, Vector2.RIGHT)
	_check(not free.go(5) and free.points.size() == 5 and free.go(99), "a way is worked out some points at a time")
	var end := free.points[free.points.size() - 1]
	_check(free.points.size() == BlownSnow.RUN and end.x > 12.0 and absf(end.z) < 5.0
		and Array(free.points).all(func(p: Vector3) -> bool: return absf(p.y - 5.04) < 0.01), "over open land it runs with the wind on the ground: %s" % end)
	# A drift 3 long, 2 wide and 0.4 high on the way.
	var drift := [Vector2(8.0, 0.0), 1.5, 1.0, Vector2.RIGHT, 0.4, pow(BlownSnow.ROUND * 1.5, 2.0)]
	blown._drifts[Vector2i(1, 0)] = [0.0, [drift]]
	var curled := 0
	var crossed := 0
	for n in 60:
		var way := BlownSnow.Way.new(blown, Vector2(0.0, 0.3 if n % 2 == 0 else -0.3), Vector2.RIGHT)
		way.go(99)
		curled += int(way._turned > 0.0)
		crossed += int(Array(way.points).any(func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_to(drift[0]) < 0.4))
	_check(curled > 15 and curled < 55, "some curl in a drift's lee, some run on: %d of 60" % curled)
	_check(crossed < 25, "most go round it, not over its top: %d of 60" % crossed)
	game.world.wall = 6.0
	var stopped := 0
	for n in 20:
		var way := BlownSnow.Way.new(blown, Vector2(0.0, 0.1 * n - 6.0), Vector2.RIGHT)
		way.go(99)
		stopped += int(way._turned > 0.0 and Array(way.points).all(func(p: Vector3) -> bool: return p.x < 9.0 and p.y < 5.5))
	_check(stopped >= 18, "before a wall they curl, none climbs it: %d of 20" % stopped)
	game.world.wall = 1e9
	game.world.shore = 6.0
	var wet := BlownSnow.Way.new(blown, Vector2(0.0, -6.0), Vector2.RIGHT)
	_check(wet.go(99) and Array(wet.points).all(func(p: Vector3) -> bool: return p.x <= 6.0), "a way ends at open water")
	blown.free()


## What stands or flies high up is culled by a box that holds where the shaders draw it in the lowest view: a fixed
## margin lost campfires, the kite, a tumbleweed and the plan's ghosts in the mountains.
func _test_high_up() -> void:
	_check(is_equal_approx(PixelView.STEEPEST, 1.0 + CameraRig.LOWER * PixelView.TILT_STEP), "STEEPEST is the lowest view's slope")
	var top := 24.0
	var e = Effects.new()
	var corner := Vector3(3.0, top, 5.0)
	var fire: Dictionary = e.add_campfire(corner, null)
	var lamp: Dictionary = e.add_lamp(corner, 4.0, {"cell": Vector3i(6, 48, 10), "item": "tools:lantern"})
	var dragged: Dictionary = e.add_campfire(Vector3(3.0, 0.0, 5.0), null)
	e.shift_fire(dragged, Vector3(0.0, top, 0.0))
	var kite := KiteView.new()
	var weed := MeshInstance3D.new()
	weed.material_override = ShaderMaterial.new()
	Tumbleweeds._place({"node": weed, "at": corner, "roll": 0.0})
	var nodes: Array = [fire.model, fire.flames, fire.sparks, fire.smoke, lamp.flame, dragged.flames, dragged.smoke, weed]
	nodes.append_array(kite.get_children())
	PixelView.set_view(0.0, -CameraRig.LOWER * PixelView.TILT_STEP)
	var lost := []
	for i in nodes.size():
		var n: GeometryInstance3D = nodes[i]
		# (The kite's parts are laid each frame: up there too.)
		var at := Transform3D(n.transform.basis, corner if n.get_parent() == kite else n.position)
		if not (at * AABB(Vector3.ZERO, Vector3.ZERO).grow(n.extra_cull_margin)).has_point(PixelView.shear(at.origin)):
			lost.append(i)
	PixelView.set_view(0.0, 0.0)
	_check(lost.is_empty(), "high up in the lowest view all is drawn (lost: %s)" % [lost])
	kite.free()
	weed.free()
	e.free()
