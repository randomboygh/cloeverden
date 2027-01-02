extends "res://src/client/view/effects/effects_wildfire.gd"
## Pixel particle effects and lights: campfires (moths round them), rain, downpours, hail, snow,
## blizzards, blowing sand, lightning, fireflies, falling leaves, leaves torn off by
## an autumn gale and floating pollen. The weather's particles fly with the wind
## (Clock.wind_dir).
## Everything is drawn with particle.gdshader as 1-2 px squares (a lightning bolt as
## 1 px lines). Weather emitters follow the view; `update()` switches them by weather,
## season and time of day.
## It is a chain of parts: effects_base.gd (the helpers, the anchored lights) <-
## effects_weather.gd (weather, leaves, fireflies, lightning) <- effects_fires.gd
## (campfires, lamps, torches, fire shadows) <- effects_sparks.gd (bursts, puffs, dust,
## sparkles) <- effects_wildfire.gd (the forest fire, lightning where it struck) <- effects.gd (_ready, update and the child modules); each part calls only
## itself and the parts before it, and callers preload this one.

const HailGround := preload("res://src/client/view/effects/hail_ground.gd")
const AshFall := preload("res://src/client/view/effects/ash_fall.gd")
const NearFall := preload("res://src/client/view/effects/near_fall.gd")

## The pools of light round the glowing mushrooms (GlowLights).
var glows: Node3D
## The pools of light round the cells that cast light: lava, crystals (GlowLights `lit`).
var lit: Node3D
## The light they cast on the ground and the walls, without lamps (GlowSkin).
var skin: Node3D
## The will-o'-the-wisps over the swamps at night (Wisps, moved by Sky).
var wisps: Node3D
## The sparks and black smoke over a crater's lava (LavaVents), and the blue fires round it by night (CraterFires).
var vents: Node3D
var crater_fires: Node3D
## The windows lit from inside by the fires and lights in their rooms (WindowGlow).
var windows := WindowGlow.new()
## The heat shimmer, the drops on the screen, the breath and the sun's path on water
## (AirEffects); the rings, splashes, steam, glints and reflections on the water
## (WaterEffects); the fluff, midges, dragonflies and dust (NatureEffects). Made by Main,
## moved by Sky.
var air
var water
var nature
## What flies by right before the lens (NearAir).
var near
## The picture under the water (DiveView).
var dive
## The front of a downpour coming with the wind (RainWall).
var wall
## A tree's crown shaking and dropping leaves under the axe (TreeHits).
var trees
## A bush swaying and shedding a leaf, drops or snow as someone walks through it (BushBrush).
var bushes
## The stone that falls from the sky, and the hot one in its crater (MeteorView).
var meteor
## The whales about (WhaleView).
var whales
## The rain breaking on the ground and the roofs, and the drops off roofs and crowns in it and after it (RainSplashes).
var splashes
## The steam off the wet land and the roofs in the sun after a summer rain (Steam).
var land_steam
## The steam over the hot springs, and the bare ground round them in the snow (HotSprings).
var hot_springs
## The hail lying on the land and the stones hopping off it (HailGround).
var hail_ground
var hail_hops: CPUParticles3D
## The ash falling and lying by a volcano (AshFall).
var ash_fall
## The rain, hail, sand and ash nearer the viewer than the player, by kind (NearFall).
var near_falls := {}
## What falls near the viewer is drawn too, big and soft (set_deep, the setting «Объёмные осадки»).
var deep := true
## The whirls of wind round the view: dust devils, whirls of leaves (WhirlAir).
var whirls := WhirlAir.new()
## The rain's lean last given to the weather's particles' materials (with _light_given):
## set again only when it changes (a material set is sent to the renderer, every frame
## for each of a dozen emitters standing still, WA-032).
var _lean_given := Vector2.INF
## The wind (its way and Clock.storm_wind) the weather's emitters were last pointed along.
var _blow_given := Vector3.INF
## The small rainbow in the spray of the waterfall near (FallBow).
var fall_bow := FallBow.new()


func _ready() -> void:
	rng.seed = 99
	add_child(whirls)
	add_child(fall_bow)
	rain = _emitter(420, 0.9, Vector2(PX, 4.0 * PX), 1.2)
	rain.direction = Vector3(0.15, -1.0, 0.0)
	rain.spread = 3.0
	rain.initial_velocity_min = 14.0
	rain.initial_velocity_max = 16.0
	rain.gravity = Vector3.ZERO
	rain.color = Color(0.75, 0.85, 1.0, 0.75)
	rain.emission_box_extents = Vector3(22.0, 0.5, 26.0)

	downpour = _emitter(520, 0.7, Vector2(PX, 5.0 * PX), 1.1)
	downpour.direction = Vector3(0.3, -1.0, 0.0)
	downpour.spread = 4.0
	downpour.initial_velocity_min = 18.0
	downpour.initial_velocity_max = 21.0
	downpour.gravity = Vector3.ZERO
	downpour.color = Color(0.7, 0.8, 0.95, 0.7)
	downpour.emission_box_extents = Vector3(22.0, 0.5, 26.0)

	hail = _emitter(260, 0.8, Vector2(PX, PX), 1.4)
	hail.direction = Vector3(0.2, -1.0, 0.0)
	hail.spread = 4.0
	hail.initial_velocity_min = 11.0
	hail.initial_velocity_max = 14.0
	hail.gravity = Vector3(0.0, -8.0, 0.0)
	hail.color = Color(0.92, 0.96, 1.0, 1.0)
	hail.scale_amount_min = 1.0
	hail.scale_amount_max = 2.0
	hail.emission_box_extents = Vector3(22.0, 0.5, 26.0)

	blizzard = _emitter(700, 2.5, Vector2(PX, PX), 1.0)
	blizzard.direction = Vector3(1.0, -0.25, 0.1)
	blizzard.spread = 12.0
	blizzard.initial_velocity_min = 7.0
	blizzard.initial_velocity_max = 11.0
	blizzard.gravity = Vector3(0.0, -0.5, 0.0)
	blizzard.color = Color(0.95, 0.97, 1.0, 0.9)
	blizzard.emission_box_extents = Vector3(30.0, 3.0, 30.0)

	sand = _emitter(600, 2.5, Vector2(PX, PX), 1.0)
	sand.direction = Vector3(1.0, 0.05, 0.1)
	sand.spread = 8.0
	sand.initial_velocity_min = 8.0
	sand.initial_velocity_max = 12.0
	sand.gravity = Vector3.ZERO
	sand.emission_box_extents = Vector3(30.0, 2.0, 30.0)
	sand.color_initial_ramp = _ramp([Color(0.85, 0.66, 0.4, 0.9), Color(0.72, 0.52, 0.3, 0.9), Color(0.93, 0.78, 0.52, 0.8)])

	snowfall = Snowfall.new()
	add_child(snowfall)
	for kind: String in NearFall.KINDS:
		near_falls[kind] = NearFall.new(kind)
		add_child(near_falls[kind])

	fireflies = _emitter(40, 5.0, Vector2(PX, PX), 1.6)
	fireflies.direction = Vector3(0.0, 1.0, 0.0)
	fireflies.spread = 180.0
	fireflies.initial_velocity_min = 0.1
	fireflies.initial_velocity_max = 0.35
	fireflies.gravity = Vector3.ZERO
	fireflies.emission_box_extents = Vector3(18.0, 1.0, 12.0)
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	fireflies.color_ramp = _ramp([Color(0.8, 1.0, 0.45, 0.0), Color(0.85, 1.0, 0.5, 1.0), Color(0.85, 1.0, 0.5, 1.0), Color(0.8, 1.0, 0.45, 0.0)])

	leaves = LeafFall.new()
	add_child(leaves)

	gale = _emitter(80, 3.0, LEAF_QUAD, 1.0)
	gale.direction = Vector3(1.0, -0.1, 0.1)
	gale.spread = 15.0
	gale.initial_velocity_min = 4.0
	gale.initial_velocity_max = 7.0
	gale.gravity = Vector3(0.0, -0.4, 0.0)
	gale.emission_box_extents = Vector3(26.0, 2.5, 28.0)
	gale.color_initial_ramp = _ramp([Color(0.85, 0.55, 0.2), Color(0.8, 0.35, 0.15), Color(0.9, 0.75, 0.3)])
	_leafy(gale)

	pollen = _emitter(24, 6.0, Vector2(PX, PX), 1.0)
	pollen.direction = Vector3(1.0, 0.2, 0.0)
	pollen.spread = 60.0
	pollen.initial_velocity_min = 0.1
	pollen.initial_velocity_max = 0.3
	pollen.gravity = Vector3.ZERO
	pollen.emission_box_extents = Vector3(18.0, 1.5, 12.0)
	pollen.color_ramp = _ramp([Color(1, 1, 0.85, 0.0), Color(1, 1, 0.85, 0.7), Color(1, 1, 0.85, 0.0)])
	_make_diamond_dust()
	torn = _emitter(120, 3.5, LEAF_QUAD, 1.0)
	torn.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	torn.spread = 25.0
	torn.initial_velocity_min = 2.0
	torn.initial_velocity_max = 4.5
	torn.gravity = Vector3(0.0, -0.5, 0.0)
	torn.damping_min = 0.2
	torn.damping_max = 0.5
	torn.tangential_accel_min = -1.0
	torn.tangential_accel_max = 1.0
	torn.lifetime_randomness = 0.4
	_leafy(torn)
	_make_petals()
	_make_dew()
	# Off the crowns, under the sky or not (the crowns are a roof to rain, roof_map).
	for p: CPUParticles3D in [torn, petals]:
		(p.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
		(p.mesh as QuadMesh).material.set_shader_parameter("behind", -PETAL_FRONT if p == petals else -TORN_FRONT)
	weather_emitters = [rain, downpour, hail, blizzard, sand, gale, torn, petals]

	bolt_mesh = ImmediateMesh.new()
	bolt = MeshInstance3D.new()
	bolt.mesh = bolt_mesh
	var bolt_mat := ShaderMaterial.new()
	bolt_mat.shader = ParticleShader
	bolt_mat.set_shader_parameter("brightness", 2.0)
	bolt.material_override = bolt_mat
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.extra_cull_margin = 64.0
	bolt.visible = false
	add_child(bolt)
	bolt_light = OmniLight3D.new()
	bolt_light.light_color = Color(0.8, 0.88, 1.0)
	PixelView.set_light_range(bolt_light, PixelView.light_range(BOLT_RANGE))
	bolt_light.light_energy = 0.0
	# Shown only while it flashes: a light of no energy still takes one of the few lights a
	# phone gives each mesh (PixelView.MOBILE_LIGHTS).
	bolt_light.visible = false
	add_child(bolt_light)

	for i in 2:
		torch_flames.append(torch_flame())
	glows = GlowLights.new()
	add_child(glows)
	lit = GlowLights.new()
	lit.lit = true
	add_child(lit)
	skin = GlowSkin.new()
	add_child(skin)
	wisps = Wisps.new()
	add_child(wisps)
	vents = LavaVents.new()
	add_child(vents)
	vents.setup(self)
	crater_fires = CraterFires.new()
	add_child(crater_fires)
	crater_fires.setup(self)
	burning_shots = BurningShots.new()
	add_child(burning_shots)
	burning_shots.setup(self)
	lanterns = SkyLanternView.new()
	lanterns.fx = self
	add_child(lanterns)
	windows.fire_full = FIRE_ENERGY



## A sky lantern was let go near: `flight` as SkyLanterns.let_go gives it.
func lantern_flies(flight: Array) -> void:
	lanterns.add(flight)


## Takes the sky lanterns away (the benchmark's).
func clear_lanterns() -> void:
	lanterns.clear()


## The figure `key` holds a burning shot drawn, its head at world point `at`, INF for none (BurningShots.nock).
func nock_shot(key: Variant, at: Vector3) -> void:
	burning_shots.nock(key, at)


## Holds burning shots lying round `at`, or lets them go when it is INF (BurningShots.hold).
func hold_burning(at: Vector3) -> void:
	burning_shots.hold(at)


## Shot model `node` flies burning to `to` and burns on there for `seconds` (BurningShots.fly).
func fly_burning(node: Node3D, head: Vector3, to: Vector3, seconds: float) -> void:
	burning_shots.fly(node, head, to, seconds)


## Dresses emitter `p` in the leaves the axe strikes off (TreeHits.LEAF_SHAPES), turning over as they fly.
func _leafy(p: CPUParticles3D) -> void:
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("shape", TreeHits.leaf_shapes())
	mat.set_shader_parameter("frames", TreeHits.LEAF_SHAPES[0].size())
	mat.set_shader_parameter("rows", TreeHits.LEAF_SHAPES.size())
	mat.set_shader_parameter("flips", TreeHits.LEAF_FLIPS)


## What lights the falling snow round the view (Snowfall.light_up): the torch in the player's hand, the fires and the lamps
## set down, the nearest Snowfall.LAMPS of them, how bright each is as a share of a campfire.
func _snow_lamps(view: Vector2, sky) -> Array:
	var out := []
	var player = sky.game.player
	if player != null and player.torch_lit:
		out.append([player.position + Vector3(0.0, 1.0, 0.0), 0.6])
	for f in fires:
		out.append([f.at + Vector3(0.0, 0.6, 0.0), minf(fire_energy(f, sky) / FIRE_ENERGY, 1.0)])
	for rec: Dictionary in _near_lamps(view):
		out.append([rec.at, 0.6])
	var far := func(l: Array) -> float: return PixelView.screen_plane(l[0]).distance_squared_to(view)
	out.sort_custom(func(a: Array, b: Array) -> bool: return far.call(a) < far.call(b))
	return out.slice(0, Snowfall.LAMPS)


## Moves the rain, hail, sand and ash before the viewer (NearFall) the way those round the player go over the picture.
func _fall_near(delta: float, view: Vector2, ground: float, sky, clock, outside: bool) -> void:
	var dir: Vector2 = clock.wind_dir()
	var wind: float = clock.storm_wind
	var across := Vector2(dir.dot(PixelView.right), -dir.dot(PixelView.up) * PixelView.squash)
	var down := Vector2(0.0, PixelView.slope)
	var rains: float = wall.rain(clock) if wall != null else clock.rain
	var front := Vector3(0.0, 0.0, 1.0)
	if wall != null and wall.at < INF:
		front = Vector3(wall.way.x, wall.way.y, wall.at)
	var light := maxf(_light_given, 0.0)
	var given := {
		"rain": [rains if rains > 0.15 else 0.0, (across * rain_lean(wind) + down) * 16.0],
		"hail": [clock.hail if clock.hail > 0.3 else 0.0, (across * rain_lean(wind) * 0.8 + down) * 13.0],
		"sand": [clock.sand if clock.sand > 0.3 else 0.0, across * 10.0 + down * 0.3],
		"ash": [ash_fall.ash if ash_fall.ash > 0.03 else 0.0, across * 0.25 * (1.0 + wind) + down * 0.8],
	}
	for kind: String in given:
		near_falls[kind].update(delta, given[kind][0] if outside and deep else 0.0, view, given[kind][1], light, sky.game.view, front if kind == "rain" else Vector3(0.0, 0.0, 1.0), ground)


## Draws what falls and flies near the viewer (`deep_fall` of Settings) or only the small ones round the player.
func set_deep(on: bool) -> void:
	deep = on
	snowfall.deep = on
	if near != null:
		near.deep = on


## The benchmark holds a snowfall whatever the weather (Snowfall.held).
func hold_snow(on: bool) -> void:
	snowfall.held = on


## The benchmark holds the rain, the hail, the sand and the ash before the viewer all at once (NearFall.held).
func hold_falls(on: bool) -> void:
	for kind: String in near_falls:
		near_falls[kind].held = on


## The benchmark holds as many flakes before the lens as there may be (NearAir.held).
func hold_near(on: bool) -> void:
	near.held = on


## The benchmark holds the front of a downpour crossing the view (RainWall.held).
func hold_wall(on: bool) -> void:
	wall.held = on


## The benchmark holds the thickest steam off the wet land and the roofs (Steam.held).
func hold_land_steam(on: bool) -> void:
	land_steam.held = on


## The benchmark's steam of a hot spring round the player (HotSprings.held).
func hold_spring_steam(on: bool) -> void:
	hot_springs.held = on


## The spring's petals: the emitter of the falling ones and the MultiMesh of the lying ones (see
## _place_petals).
func _make_petals() -> void:
	# Petals drifting down off the blossoming crowns, fluttering as they fall.
	petals = _emitter(PETALS_FEW, 6.0, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	petals.spread = 40.0
	petals.initial_velocity_min = 0.2
	petals.initial_velocity_max = 0.6
	petals.gravity = Vector3(0.0, -0.3, 0.0)
	petals.damping_min = 0.1
	petals.damping_max = 0.3
	petals.tangential_accel_min = -0.6
	petals.tangential_accel_max = 0.6
	petals.lifetime_randomness = 0.3
	petals.scale_amount_min = 0.5
	petals.scale_amount_max = 1.0
	petals.color_ramp = _ramp([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	# The petals lying under the crowns: upright pixels as the particles are, the same material.
	var lying := MultiMesh.new()
	lying.transform_format = MultiMesh.TRANSFORM_3D
	lying.use_colors = true
	lying.use_custom_data = true
	var dot := QuadMesh.new()
	dot.size = Vector2(2.0 * PX, 2.0 * PX)
	var dot_mat: ShaderMaterial = (petals.mesh as QuadMesh).material.duplicate()
	dot_mat.set_shader_parameter("shown", 0.0)
	dot.material = dot_mat
	lying.mesh = dot
	petals_lying = MultiMeshInstance3D.new()
	petals_lying.multimesh = lying
	petals_lying.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petals_lying.extra_cull_margin = 64.0
	petals_lying.visible = false
	add_child(petals_lying)
	hail_hops = _emitter(HailGround.HOPS, 0.36, Vector2(PX, PX), 1.0)
	weather_emitters.append(hail_hops)
	hail_ground = HailGround.new(hail_hops)
	add_child(hail_ground)
	var ash_fine := _emitter(AshFall.FINE, AshFall.FINE_LIFE, Vector2(AshFall.FINE_SIZE) * PX, 1.45)
	var ash_large := _emitter(AshFall.LARGE, AshFall.LARGE_LIFE, Vector2(AshFall.FLAKE_SIZE) * PX, 1.45)
	weather_emitters.append_array([ash_fine, ash_large])
	ash_fall = AshFall.new(ash_fine, ash_large)
	add_child(ash_fall)


## Moves the weather emitters over the view and turns them on and off by the weather
## of `clock` (Clock) and the light of `sky` (sky.gd). `view` is the screen-plane
## centre; `ground` the height the player stands on. The emitters follow the view every frame; with `slow` (Sky.update,
## SLOW_STEP seconds apart) they are also turned on and off and lit, and the fires fanned and their shadows dimmed.
func update(delta: float, view: Vector2, ground: float, sky, clock, indoor: bool, slow := true) -> void:
	var top := ground + 7.0
	rain.position = PixelView.world_at(view, top)
	downpour.position = rain.position
	hail.position = rain.position
	# Storms blow low over the ground, so they start upwind of the view.
	var dir: Vector2 = clock.wind_dir()
	var wind: float = clock.storm_wind
	var low := ground + 1.5
	blizzard.position = PixelView.world_at(view, low) - Vector3(dir.x, 0.0, dir.y) * 10.0
	sand.position = blizzard.position
	gale.position = blizzard.position
	# A strong wind drives the rain far sideways, the streaks leaning with it; the
	# drops start upwind so they still fall over the view.
	var gust := rain_lean(wind)
	# Pointed again only when the wind changed: it holds for minutes.
	var blowing := Vector3(dir.x, dir.y, wind) != _blow_given
	_blow_given = Vector3(dir.x, dir.y, wind)
	if blowing:
		_blow(rain, dir, gust, -1.0)
		_blow(downpour, dir, gust * 1.1, -1.0)
		_blow(hail, dir, gust * 0.8, -1.0)
	var leaning := dir * gust != _lean_given
	_lean_given = dir * gust
	for p: CPUParticles3D in [rain, downpour]:
		var lean := dir * gust * (1.1 if p == downpour else 1.0)
		p.position -= Vector3(lean.x, 0.0, lean.y) * (top - ground) * 0.5
		if leaning:
			((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("lean", lean)
	if blowing:
		_blow(blizzard, dir, 1.0, -0.25)
		_blow(sand, dir, 1.0, 0.05)
		_blow(gale, dir, 1.0, -0.1)
		# Pushed down enough that none flies up over the crown it left (spread 25 and 30 degrees).
		_blow(torn, dir, 1.0, -0.5)
		_blow(pollen, dir, 1.0, 0.2)
		_blow(diamond, dir, 1.0, -0.3)
		_blow(petals, dir, 0.4 + 0.3 * wind, -0.6)
	_place_fireflies(view, ground)
	whirls.update(delta, view, ground, world, clock, enabled and not indoor)
	fall_bow.update(delta, PixelView.world_at(view, ground), world, sky, clock, whirls.light, enabled and not indoor)
	if slow:
		fan_fires(dir, wind, clock.rain_coming())
	step_wildfire(delta, view, clock, sky)
	for i in range(_burst_wait.size() - 1, -1, -1):
		var b: Array = _burst_wait[i]
		b[0] -= delta
		if b[0] <= 0.0:
			_burst_now(b[1], b[2])
			_burst_wait.remove_at(i)
	if not _tuft_wait.is_empty():
		_tufts_step(delta)
	pollen.position = PixelView.world_at(view, ground + 1.5)
	diamond.position = PixelView.world_at(view, ground + 2.0)
	var outside := enabled and not indoor
	snowfall.update(delta, clock.snowing if outside else 0.0, view, ground, clock.wind_dir() * wind, sky.game.view)
	var season: int = clock.season
	var daylight: float = sky.daylight
	var calm: bool = clock.rain < 0.15 and clock.snowing < 0.15 and clock.sand < 0.3 and clock.storm_wind < 1.5
	if slow:
		var falls: float = wall.rain(clock) if wall != null else clock.rain
		rain.emitting = outside and falls > 0.15
		downpour.emitting = outside and falls > 0.7
		hail.emitting = outside and clock.hail > 0.3
		blizzard.emitting = outside and clock.snowing > 0.8
		sand.emitting = outside and clock.sand > 0.3
		gale.emitting = outside and season == 2 and wind > 0.8 and sky.leaf_amount > 0.57
		fireflies.emitting = enabled and clock.fireflies_out() and not fireflies.emission_points.is_empty()
		pollen.emitting = outside and daylight > 0.6 and (season == 0 or season == 1) and calm
		diamond.emitting = outside and sky.diamond_dust > 0.0
		_show_share(diamond, sky.diamond_dust)
		_slow_light(view, sky)
		_fill_falling()
	hail_ground.world = world
	hail_ground.fires = fires
	hail_ground.update(delta, view, ground, clock, _light_given, enabled, outside)
	ash_fall.world = world
	ash_fall.fires = fires
	ash_fall.update(delta, view, ground, clock, _light_given, enabled, outside)
	_fall_near(delta, view, ground, sky, clock, outside)
	var tearing: bool = outside and wind > TORN_WIND and sky.leaf_amount > 0.3
	var shedding: bool = outside and season == Clock.AUTUMN and sky.leaf_amount > 0.1
	if tearing or shedding:
		_place_torn(view, sky)
	if tearing:
		torn.speed_scale = 0.6 + 0.4 * clampf((wind - TORN_WIND) / (TORN_FULL - TORN_WIND), 0.0, 1.0)
	_show_share(torn, wind_share(wind, TORN_SHARE))
	_show_share(gale, wind_share(wind, GALE_WIND))
	torn.emitting = tearing and not torn.emission_points.is_empty()
	leaves.world = world
	leaves.step(shadow_refresh.time, wind_share(wind, LEAVES_WIND) if shedding else 0.0, dir * wind, maxf(_light_given, 0.0), view)
	_update_petals(view, sky, clock, outside)
	dew.world = world
	dew.clock = clock
	_show_share(_dew_glints, sky.dew)
	dew.update(delta, sky.dew, sky.sun_light, PixelView.world_at(view, ground), enabled)
	step_moths(delta, view, sky, clock, enabled and calm)
	bolt_time -= delta
	if bolt_time <= 0.0 and bolt.visible:
		bolt.visible = false
		bolt_light.light_energy = 0.0
		bolt_light.visible = false
	for f in fires:
		f.light.shadow_opacity = lamp_opacity
	flicker_clock += delta
	if flicker_clock > 0.09:
		flicker_clock = 0.0
		# Fires matter at night, the more the darker round them (Sky.lamp_gain); by day
		# they only warm the ground a little.
		pick_shadow_fires(view)
		for f in fires:
			var energy := fire_energy(f, sky) * rng.randf_range(0.8, 1.1)
			f.light.light_energy = energy
			f.light.light_color = FIRE_COLOR.lerp(SNOW_FLAME, over_snow)
			if f.light.shadow_enabled:
				# The twin lights the rest as a fire without a shadow does.
				PixelView.twin_follow(f.light, energy / shadow_energy)
		_light_lamps(view, sky)
	burning_shots.update(delta, sky)
	lanterns.update(delta, world, clock, sky.daylight)
	refresh_shadows(delta)
	# The glows take what the fires, the lights set down and the torch leave of the lights
	# a phone gives each mesh (PixelView.MOBILE_LIGHTS), the cells that cast light first, then a crater's fires.
	var room := maxi(PixelView.MOBILE_LIGHTS - warm_lights(view) - int(meteor != null and meteor.shines(view)), 0)
	lit.most = mini(GlowLights.LIGHTS, room)
	crater_fires.glow.most = mini(GlowLights.LIGHTS, room - lit.most)
	glows.most = mini(GlowLights.LIGHTS, room - lit.most - mini(crater_fires.spots.size(), crater_fires.glow.most))
	glows.update(delta, view, sky, clock)
	lit.update(delta, view, sky, clock)
	skin.update(view, sky.daylight)
	if world != null:
		vents.update(delta, view, world)
		crater_fires.update(delta, view, vents, world, sky, clock)
	windows.update(delta, sky, fires, lamps, roofed)


## The light of the sky (sky.gd) on the weather's particles and on the shadows of the fires and the lights set down
## (update, with its slow part).
## The dew's webs and glints (Dew): few and slow stars, each at a point of the grass it is given.
func _make_dew() -> void:
	var stars := _emitter(Dew.GLINTS, 1.1, Vector2(SMALL_STAR.size(), SMALL_STAR.size()) * PX, 1.5)
	stars.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	stars.gravity = Vector3.ZERO
	stars.initial_velocity_min = 0.0
	stars.initial_velocity_max = 0.0
	stars.lifetime_randomness = 0.5
	stars.color_ramp = _ramp([Color(1.0, 0.97, 0.88, 0.0), Color(1.0, 0.97, 0.88, 1.0), Color(0.9, 0.96, 1.0, 0.0)])
	(stars.mesh as QuadMesh).material.set_shader_parameter("shape", _star(SMALL_STAR))
	dew = Dew.new(stars)
	_dew_glints = stars
	add_child(dew)


## The spiders' webs seen now (Dew.webs), for a tap on one.
func webs_shown() -> Array:
	return dew.webs


## The diamond dust's emitter (see `diamond`): 1 px specks drifting slowly down and with the
## breeze, each flashing on and off a few times over its life (a ramp of hard steps) in one of
## DUST_COLORS, brighter than the snow under it.
func _make_diamond_dust() -> void:
	diamond = _emitter(DUST_SPECKS, DUST_LIFE, Vector2(PX, PX), 1.25)
	diamond.spread = 40.0
	diamond.initial_velocity_min = 0.05
	diamond.initial_velocity_max = 0.25
	diamond.gravity = Vector3(0.0, -0.03, 0.0)
	diamond.emission_box_extents = Vector3(18.0, 2.5, 12.0)
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray(DUST_COLORS)
	diamond.color_initial_ramp = colors
	var flashes := Gradient.new()
	flashes.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var on := Color(1, 1, 1, 1)
	var off := Color(1, 1, 1, 0)
	flashes.offsets = PackedFloat32Array([0.0, 0.1, 0.16, 0.38, 0.43, 0.62, 0.66, 0.85, 0.9])
	flashes.colors = PackedColorArray([off, on, off, on, off, on, off, on, off])
	diamond.color_ramp = flashes


func _slow_light(view: Vector2, sky) -> void:
	# Particles are unshaded: on a dark night rain shows only near the torch light.
	var light := clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0)
	if light != _light_given:
		_light_given = light
		for p in weather_emitters:
			var m: ShaderMaterial = (p.mesh as QuadMesh).material
			m.set_shader_parameter("light", light)
		whirls.light = light
		(petals_lying.multimesh.mesh as QuadMesh).material.set_shader_parameter("light", light)
	if snowfall.visible:
		snowfall.light_up(light, _snow_lamps(view, sky))
	shadow_energy = lerpf(SHADOW_ENERGY.x, SHADOW_ENERGY.y, clampf(sky.sky_light / 0.45, 0.0, 1.0))
	dark = sky.sun_light < SHADOW_SKY
	# At dusk the shadows darken in over a short while instead of popping in.
	var opacity := clampf((SHADOW_SKY - sky.sun_light) / 0.08, 0.0, 1.0)
	# The lights set down: their real shadow (pick_shadow_fires) and the drawn ones (FireShadows); the fires' every
	# frame (update), a fire made since included.
	if opacity != lamp_opacity:
		lamp_opacity = opacity
		for rec: Dictionary in lamps:
			rec.light.shadow_opacity = opacity


## The spring's petals (see _place_petals): falling off the blossoming crowns while `sky`'s
## blossom is out, more as it goes, and lying under the crowns as petals_lying_at says.
func _update_petals(view: Vector2, sky, clock, outside: bool) -> void:
	var part: float = clock.season_part()
	var lying := petals_lying_at(clock.season, part, sky.BLOSSOM_END) if enabled else 0.0
	var blossom: float = sky.blossom_amount
	var falling := outside and blossom > 0.05
	if falling or lying > 0.0:
		_place_petals(view)
	elif _petals_shown != 0.0:
		_show_petals(0.0)
		petals.emission_points = PackedVector3Array()
	_show_petals(lying)
	# The blossom going: the most petals in the air.
	var many: bool = clock.season == Clock.SPRING and part > sky.BLOSSOM_END - 0.15
	var amount := PETALS_MANY if many else PETALS_FEW
	if petals.amount != amount:
		petals.amount = amount
	_show_share(petals, wind_share(clock.storm_wind, PETALS_WIND))
	petals.emitting = falling and not petals.emission_points.is_empty()


## The cells of chunk `key` glowing faintly (ChunkStreamer.glows_found), under the sea's
## surface dimmed (GlowLights.sea_top).
func set_glows(key: Vector2i, at: PackedVector3Array) -> void:
	glows.sea_top = (world.sea_level + 1) * CELL
	glows.set_spots(key, at)


## The cells of chunk `key` that cast light, of materials `mats` (ChunkStreamer.lights_found).
func set_lights(key: Vector2i, at: PackedVector3Array, mats: PackedByteArray) -> void:
	lit.set_spots(key, at, mats)
	skin.set_spots(key, at, mats)
	vents.set_spots(key, at, mats)
	if meteor != null:
		meteor.set_spots(key, at, mats)


# --- What the other modules ask of the effects' parts (UI-4: one step, not the parts) ------

## A glowing window of a placed thing (WindowGlow.add).
func add_window(cell: Vector3i, node: MeshInstance3D, model) -> void:
	windows.add(cell, node, model)


## The window at `cell` is gone (WindowGlow.remove).
func remove_window(cell: Vector3i) -> void:
	windows.remove(cell)


## How much the ground's air trembles in the heat now (AirEffects.haze, the shaders'
## heat_ground), 0 when it does not.
func heat_haze() -> float:
	return air.haze if air != null else 0.0


## The windows' models are made anew (WindowGlow.forget_models).
func forget_window_models() -> void:
	windows.forget_models()


## A ring on the water (WaterEffects.ring).
func ring(at: Vector3, big := false) -> void:
	water.ring(at, big)


## A splash of `kind` (WaterEffects.splash).
func splash(at: Vector3, kind: int, top := -INF) -> void:
	water.splash(at, kind, top)


## A leister coming down on the water (WaterEffects.thrust).
func thrust(at: Vector3, delay: float, caught := false) -> void:
	water.thrust(at, delay, caught)


## The boats' wakes this frame (WaterEffects.boat_wakes).
func boat_wakes(list: Array) -> void:
	water.boat_wakes(list)


## A tree struck at `at` after `delay` s, from `from`; `leads`: by the one whose blows decide the way it
## falls (TreeHits.hit).
func tree_hit(at: Vector3, delay: float, from: Vector3, leads := true) -> void:
	trees.hit(at, delay, from, leads)


## Hands shake the tree whose trunk holds `at` in `delay` seconds, from `from` (TreeHits.shake_by_hand).
func tree_shaken(at: Vector3, delay: float, from: Vector3) -> void:
	trees.shake_by_hand(at, delay, from)


## Hands shake the tree of column `col` (a tap on its crown), as tree_shaken.
func tree_shaken_at(col: Vector2i, delay: float, from: Vector3) -> void:
	trees.shake_by_hand(trees.trunk_point(col), delay, from)


## The stone in the sky and the hot one in its crater go on for `delta` seconds (MeteorView.step), before the sky works
## out its light (Sky.update).
func step_meteor(delta: float) -> void:
	if meteor != null:
		meteor.step(delta)


## The whales go on for `delta` seconds (WhaleView.step).
func step_whales(delta: float) -> void:
	if whales != null:
		whales.step(delta)


## A humpback goes by the player over and over (the benchmark's), or none any more.
func hold_whale(on: bool) -> void:
	if whales == null:
		return
	if on:
		whales.go_round()
	else:
		whales.clear()


## A meteor struck at `at`: the trees that go down now fall away from there (TreeHits.blown_from).
func blown_from(at: Vector3) -> void:
	trees.blown_from(at)


## Holds the air's effect `key` at `value` whatever the weather and the land (AirEffects.held, as «Эффекты и явления»
## holds it; the benchmark's novelties), or lets it go when `value` is negative.
func hold_air(key: String, value: float) -> void:
	if air == null:
		return
	if value < 0.0:
		air.held.erase(key)
	else:
		air.held[key] = value


## Holds the fires round a crater (CraterFires.held) burning round world point `at` on any ground, whatever lies there
## (the benchmark's case `crater`), or lets them go when it is Vector3.INF.
func hold_crater(at: Vector3) -> void:
	crater_fires.held = at


## How hard ash falls where the view is, 0..1 (Sky dims the day by it).
func ash_now() -> float:
	return ash_fall.ash


## How much ash lies on the trees in the view, 0..1 (the shaders' global `ash_lies`).
func ash_on_trees() -> float:
	return ash_fall.on_trees()


## Ash falling and lying at its fullest on any land, or no longer (the benchmark's case `ash`, a shot).
func hold_ash(on: bool) -> void:
	ash_fall.held = on


## The ground blizzard blowing at its fullest whatever the weather, or no longer (the benchmark's novelty).
func hold_blown(on: bool) -> void:
	nature.blown.held = on


## Has a stone from the sky come down at world point `at` again and again, its hot stone smoking there (MeteorView.hold; the
## benchmark's case `meteor`), or lets it go when it is Vector3.INF.
func hold_meteor(at: Vector3) -> void:
	meteor.hold(at)


## Holds whirls of dust and of leaves going round world point `at` whatever the weather and the land (WhirlAir.held; the
## benchmark's case `whirls`), or lets them go when it is Vector3.INF.
func hold_whirls(at: Vector3) -> void:
	whirls.held = at


## Will-o'-the-wisps hang round the player whatever the hour and the ground (Wisps.held), or no longer.
func hold_wisps(on: bool) -> void:
	wisps.held = on


## Holds a waterfall's rainbow standing at world point `at` (FallBow.held; the benchmark's case `fall_bow`), or lets it go when
## it is Vector3.INF.
func hold_fall_bow(at: Vector3) -> void:
	fall_bow.held = at


## The next slow step fills the air with the weather falling now at once, as if it had fallen a while
## (the photo mode's sky, PhotoMode): snow takes seconds to come down from the top of the view.
var fill_next := false
## The emitters restarted to fill the air, whose preprocess is let go on the slow step after.
var _filled_air: Array[CPUParticles3D] = []


func _fill_falling() -> void:
	for p in _filled_air:
		p.preprocess = 0.0
	_filled_air.clear()
	if not fill_next:
		return
	fill_next = false
	for p: CPUParticles3D in [rain, downpour, hail, blizzard, sand]:
		if p != null and p.emitting:
			p.preprocess = p.lifetime
			p.restart()
			_filled_air.append(p)


## The photo mode holds the screen's glass while `on`: only `glass` is on it ({"drops",
## "frost": 0..1}; empty: clear), not the weather's drops and frost.
func clear_screen(on: bool, glass := {}) -> void:
	if air != null:
		air.screen_clear = on
		air.glass = glass


## How much the picture sways under the water, 0..1 (CameraRig.sway).
func dive_sway() -> float:
	return dive.sway() if dive != null else 0.0


## The picture as under the water wherever the player is (`on`; the benchmark's novelties).
func hold_dive(on: bool) -> void:
	if dive != null:
		dive.held = on
