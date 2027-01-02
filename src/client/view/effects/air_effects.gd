extends Node3D
## Small effects of the air and the light (the user's pick, 2026-11-15): the air
## trembling over burning fires and, in a hot noon, over the open ground (grade.gdshader
## `heat_*`); drops of rain on the screen's edges in a downpour and for a while after
## coming out of water (GlassDrops, grade.gdshader `glass_drops`), the glass misted by the rain; breath steaming from the player, other
## players and the beasts in a frost and on cold mornings (puffs of particles); and the
## sun's path glittering on the water from the player towards a low sun at sunrise and
## sunset (water.gdshader `sun_path`). Held by Effects (`air`) and stepped by Sky, like
## Wisps. All of it stops with the effects setting, and each can be hidden on its own in
## «Тестирование» → «Отладка» → «Что рисуется» (parts). A rainbow stands away from the
## sun once rain stops and the sun comes out (grade.gdshader `rainbow`), and the northern
## lights hang over a polar land on a clear winter night (grade.gdshader `aurora`). Cheap: the
## shimmer, the drops, the rainbow, the northern lights and the sun's path are a few lines in passes the
## picture makes anyway, set only when they change; the breath is a few short puffs from a small pool of emitters, looked for five
## times a second and only in the cold.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const GlassDrops := preload("res://src/client/view/effects/glass_drops.gd")
const GlassFrost := preload("res://assets/glass_frost.png")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Tilt := preload("res://src/client/common/tilt.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const PX := 1.0 / 16.0
## The fires whose air trembles at once (grade.gdshader heat_spots), the nearest to the
## middle of the view; how far from it a fire may be, screen-plane units.
const HEAT_FIRES := 4
const HEAT_REACH := 16.0
## The trembling air over a fire, world units: as wide each way from its middle, as high
## over its flames.
const HEAT_HALF := 0.7
const HEAT_HIGH := 2.4
## How long (ms) whether a fire is under a roof (ChunkStreamer.covered) is kept: a ray
## up through the column every frame was most of the trembling air's cost (WA-032).
const COVER_KEEP := 500
## The ground's air trembles at noon from this many degrees, in full at HAZE_FULL,
## only over sand and the sea (a desert, a beach): over HOT_GROUND of the columns round
## the player (HOT_LOOK columns each way, HOT_STEP apart) in full.
const HAZE_FROM := 30.0
const HAZE_FULL := 36.0
const HOT_GROUND := 0.6
const HOT_LOOK := 3
const HOT_STEP := 4
## Drops come on the screen in rain this strong (Clock.rain: a downpour or a storm),
## come and go thicker and thinner at DROPS_RATE a second; out of the water they stay
## WET_TIME seconds. When they stop, no more come and the ones on the screen dry away
## (GlassDrops). The rain mists the glass from its edges at MIST_COMES a second, and it clears
## at MIST_GOES.
const DROPS_RAIN := 0.7
const DROPS_RATE := 0.5
const MIST_COMES := 0.12
const MIST_GOES := 0.3
## How long the rain has been on the glass that the photo mode shows, seconds.
const PHOTO_RAIN := 14.0
const SWIM_LEFT := 0.6
const WET_TIME := 5.0
## Frost on the screen (grade.gdshader frost_state) creeps in from the edges in air
## colder than FROST_FROM degrees, full at FROST_FULL, growing at FROST_GROW a second
## and thawing at FROST_THAW. Snow settles on the hotbar (hotbar_snow), full after
## HOTBAR_FILL seconds of a heavy snowfall, melting in HOTBAR_MELT seconds in the warm
## or under a roof.
const FROST_FROM := -2.0
const FROST_FULL := -15.0
const FROST_GROW := 0.02
const FROST_THAW := 0.08
const HOTBAR_FILL := 120.0
## The frost shimmers in the sun (the user's ask, 2026-12-26): its flashes run over it as the phone is tilted (Tilt),
## a turn of the phone moving them by TILT_SHIFT of their rounds; where no tilt is told they wander by themselves, once
## round in about SHINE_ROUND seconds. The light on it comes and goes at SHINE_EASE a second.
const TILT_SHIFT := 1.6
const TILT_EASE := 10.0
const SHINE_ROUND := 14.0
const SHINE_EASE := 0.5
const HOTBAR_MELT := 45.0
## Breath steams at this many degrees and below in full, fading out up to BREATH_MILD;
## on a morning (from an hour before sunrise to MORNING_SPAN of a day after it) up to
## BREATH_MORNING degrees, fainter.
const BREATH_COLD := 2.0
const BREATH_MILD := 7.0
const BREATH_MORNING := 12.0
const MORNING_SPAN := 0.1
## The puffs in the air at once (emitters used in turn), how many breathe (the nearest
## to the view, within BREATH_REACH screen-plane units), how often they are looked for.
const PUFFS := 8
const BREATHERS := 6
const BREATH_REACH := 12.0
const BREATH_LOOK := 0.2
## Seconds between two breaths standing and moving, and the beasts lighter than this
## (kg) breathe out too little to see.
const BREATH_REST := 3.4
const BREATH_RUN := 1.7
const BREATH_MASS := 1.5
## The sun's path shows while the sun is lower than this (Sky.sun_height), and fades in
## as it rises; the moon's is this strong under a full moon.
const PATH_HIGH := 0.35
## The sun's path moves slowly: looked at this often, seconds.
const PATH_LOOK := 0.25
const MOON_PATH := 0.6
## The rainbow (grade.gdshader rainbow): it comes as the rain thins (gone in rain of
## RAINBOW_RAIN and more) while Sky.after_rain lasts, fading out over its last
## RAINBOW_FADE; only with the sun out (clouds thinner than RAINBOW_CLOUDS.x, none from
## .y) and up (Sky.sun_height). Its top stands RAINBOW_TOP of the way from the middle
## of the screen to its edge with a low sun, sinking to RAINBOW_NOON at noon, where it is
## RAINBOW_NOON_DIM fainter. It comes and goes at RAINBOW_EASE a second.
const RAINBOW_RAIN := 0.3
const RAINBOW_FADE := 0.5
const RAINBOW_CLOUDS := Vector2(0.55, 0.72)
const RAINBOW_TOP := 0.65
const RAINBOW_NOON := 0.0
const RAINBOW_NOON_DIM := 0.5
const RAINBOW_EASE := 0.15

## The northern lights (grade.gdshader aurora, queue 2г item 22, only for beauty): over a
## biome with `aurora` (Sky.aurora_land) in winter, once the sun's light is gone (Sky.sun_light
## under AURORA_DARK.y, full under .x), with clouds thinner than AURORA_CLOUDS.x (none from
## .y), nothing falling and no fog; a full moon dims them to AURORA_MOON. Each night is its
## own (Clock.northern_lights): some nights have none, the others are as strong as their roll,
## and they breathe slowly over AURORA_BREATH seconds. They come and go at
## AURORA_EASE a second; their curtains fold at AURORA_PACE of their clock a second.
const AURORA_DARK := Vector2(0.02, 0.12)
const AURORA_CLOUDS := Vector2(0.4, 0.6)
const AURORA_MOON := 0.7
const AURORA_BREATH := 40.0
const AURORA_EASE := 0.1
const AURORA_PACE := 1.0

## The parts as «Что рисуется» names them (RenderToggles), and the ones hidden there.
const HEAT := "effects: heat shimmer"
const DROPS := "effects: drops on the screen"
const FROST := "effects: frost on the screen"
const BREATH := "effects: breath steam"
const SUN_PATH := "effects: sun path on water"
const RAINBOW := "effects: rainbow"
const AURORA := "effects: northern lights"
var hidden := {}
## Effects held on by the developer's «Эффекты и явления» window (ScreenEffects), whatever the
## weather: "drops", "frost", "rainbow", "aurora", "heat" (each 0..1).
var held := {}
## The settings of each (see Settings.apply).
var heat_on := true
var drops_on := true
var breath_on := true
var path_on := true

var game
## The effects (Effects): the setting, the fires, the emitter maker.
var fx
var _puffs: Array[CPUParticles3D] = []
var _puff_next := 0
var _look := 0.0
## Each one breathing (by key): where in its breath it was when last looked at, 0..1.
var _breaths := {}
var _breath := 0.0
var _now := false
## The air where the player is (Warmth.air), looked at every BREATH_LOOK seconds.
var _air := 15.0
## The share of the ground round the player that is sand or the sea (see hot_ground).
var _hot := 0.0
## The heat_ground last given to the shaders (Props draws its things unmerged while above 0,
## PropMeshes).
var haze := 0.0
## Seconds to the next look at the sun's path, and whether heat spots were given.
var _path_in := 0.0
var _heat_shown := true
## How strong the rainbow is now (0..1), eased towards what the weather allows.
var rainbow := 0.0
## How strong the northern lights are now (0..1), eased like the rainbow, and their clock.
var aurora := 0.0
var aurora_clock := 0.0
var _drops := 0.0
## The drops themselves (made with the first), and how far the rain has misted the glass, 0..1.
var _glass: GlassDrops
var _mist := 0.0
var _wet := 0.0
var _was_swimming := false
## Seconds since the player was last swimming.
var _out_for := 100.0
## How fast the wind on the screen's glass follows the wind outside, a second.
const GLASS_WIND_EASE := 0.15

## Frost on the screen: its clock and how far it has crept in (0..1), and how deep the snow lies on
## the hotbar (0..1, the HUD draws it).
var _frost_clock := 0.0
var _frost := 0.0
## How strongly the sun plays in the frost (0..1), and where its flashes are now, in rounds.
var _shine := 0.0
var _shine_at := Vector2.ZERO
var hotbar_snow := 0.0
## The wind on the screen's glass now (see _glass_wind).
var _wind := 0.0
## What was last given to the shaders, so they are set only on a change.
var _set := {}
## Whether each fire near the view is covered, by its place: [covered, Time.get_ticks_msec
## when looked at] (see COVER_KEEP).
var _covered := {}


func _init(g, effects) -> void:
	game = g
	fx = effects


## The world left: the page's sensor is not listened to for nothing.
func _exit_tree() -> void:
	Tilt.listen(false)


## The parts of the picture this draws, for «Что рисуется»: [name, Callable(hide)].
func parts() -> Array:
	var out := []
	for name: String in [HEAT, DROPS, FROST, BREATH, SUN_PATH, RAINBOW, AURORA]:
		out.append([name, func(hide: bool) -> void:
			if hide:
				hidden[name] = true
			else:
				hidden.erase(name)])
	return out


## Steps the effects by `delta` seconds: `sky` (Sky) gives the light and the sun, `clock`
## (Clock) the weather and the time; `indoor` is true under a roof or in a cave.
func update(delta: float, sky, clock, indoor: bool) -> void:
	if game.player == null:
		return
	_heat(heat_on and not hidden.has(HEAT), sky, clock, indoor)
	_glass_wind(delta, clock, indoor)
	_rain_drops(delta, drops_on and not hidden.has(DROPS), clock, indoor)
	_screen_frost(delta, drops_on and not hidden.has(FROST), clock, indoor)
	_frost_shine(delta, sky, clock, indoor)
	_rainbow(delta, not hidden.has(RAINBOW), sky, clock, indoor)
	_aurora(delta, not hidden.has(AURORA), sky, clock, indoor)
	_path_in -= delta
	if _path_in <= 0.0:
		_path_in = PATH_LOOK
		_sun_path(path_on and not hidden.has(SUN_PATH), sky, clock, indoor)
	_breathe(delta, breath_on and not hidden.has(BREATH), sky, clock)


## The rainbow after rain: how strong it may be now (see RAINBOW_*), where it stands on
## the screen (away from the sun, turned with the view) and how high.
func _rainbow(delta: float, on: bool, sky, clock, indoor: bool) -> void:
	var h: float = sky.sun_height
	var want := 0.0
	var flat := Vector2(-sky.to_sun.x, -sky.to_sun.z)
	# None but after rain (its last factor): nothing else is worked out before it.
	if on and not indoor and h > 0.0 and sky.after_rain > 0.0 and flat.length() > 0.01:
		var falling: float = clock.rain + clock.hail + clock.snowing
		want = clampf(1.0 - falling / RAINBOW_RAIN, 0.0, 1.0)
		want *= smoothstep(0.0, RAINBOW_FADE, sky.after_rain)
		want *= smoothstep(RAINBOW_CLOUDS.y, RAINBOW_CLOUDS.x, clock.clouds)
		want *= smoothstep(0.02, 0.12, h) * (1.0 - RAINBOW_NOON_DIM * smoothstep(0.4, 1.0, h))
		want *= clampf(1.0 - clock.fog * 1.5, 0.0, 1.0)
	if held.has("rainbow"):
		# Held on: at once, and across the view when the sun gives it no side.
		want = held.rainbow
		rainbow = want
		if flat.length() <= 0.01:
			flat = Vector2(0.0, 1.0)
	rainbow = move_toward(rainbow, want, delta * RAINBOW_EASE)
	var view = game.view
	if view == null:
		return
	if rainbow <= 0.0:
		_give(view.grade_mat, "rainbow", Vector4.ZERO)
		return
	var d := PixelView.screen_dir(flat).normalized()
	var top := lerpf(RAINBOW_TOP, RAINBOW_NOON, clampf(h, 0.0, 1.0))
	_give(view.grade_mat, "rainbow", Vector4(snappedf(rainbow, 0.01), snappedf(top, 0.01),
		snappedf(d.x, 0.01), snappedf(d.y, 0.01)))


## The northern lights: how strong they may be now (see AURORA_*), their clock, the view's
## turn and the night's salt.
func _aurora(delta: float, on: bool, sky, clock, indoor: bool) -> void:
	var want := 0.0
	var land: float = sky.aurora_land
	var night := Clock.night_of(clock.day, clock.time_of_day)
	var roll := Clock.northern_lights(night)
	if on and not indoor and land > 0.0 and clock.season == Clock.WINTER and roll > 0.0:
		want = land * roll
		want *= 1.0 - smoothstep(AURORA_DARK.x, AURORA_DARK.y, sky.sun_light)
		want *= smoothstep(AURORA_CLOUDS.y, AURORA_CLOUDS.x, clock.clouds)
		want *= clampf(1.0 - (clock.rain + clock.hail + clock.snowing + clock.sand) * 3.0, 0.0, 1.0)
		want *= clampf(1.0 - clock.fog * 1.5, 0.0, 1.0)
		want *= lerpf(1.0, AURORA_MOON, sky.moon)
		want *= 0.8 + 0.2 * sin(aurora_clock * TAU / AURORA_BREATH)
	if held.has("aurora"):
		want = held.aurora
		aurora = want
	aurora = move_toward(aurora, want, delta * AURORA_EASE)
	var view = game.view
	if view == null:
		return
	if aurora <= 0.0:
		_give(view.grade_mat, "aurora", Vector4.ZERO)
		return
	aurora_clock = fmod(aurora_clock + delta * AURORA_PACE, 100000.0)
	_give(view.grade_mat, "aurora", Vector4(snappedf(aurora, 0.01), aurora_clock, view.turn, float(night % 97) * 0.173))


## Gives a shader parameter to `mat` only when it changed.
func _give(mat: ShaderMaterial, key: String, value) -> void:
	if mat == null or _set.get(key) == value:
		return
	_set[key] = value
	mat.set_shader_parameter(key, value)


## The share (0..1) of the ground round world point `p` that is sand (a material whose
## `ground` is sand) or the sea: (HOT_LOOK * 2 + 1)² columns HOT_STEP apart.
static func hot_ground(w, p: Vector3) -> float:
	if w == null:
		return 0.0
	var cx := floori(p.x / WorldData.CELL)
	var cz := floori(p.z / WorldData.CELL)
	var hot := 0
	var all := 0
	for i in range(-HOT_LOOK, HOT_LOOK + 1):
		for j in range(-HOT_LOOK, HOT_LOOK + 1):
			var x := cx + i * HOT_STEP
			var z := cz + j * HOT_STEP
			all += 1
			var y: int = w.surface_y(x, z)
			if y < 0:
				var level: int = w.sea_level
				if w.sea(x, level - 1, z) or w.sea(x, level, z):
					hot += 1
			elif y > 0:
				var m: int = w.get_cell(x, y - 1, z)
				if m > 0 and m < Mat.RECORDS.size() and Mat.RECORDS[m].get("ground", "") == "sand":
					hot += 1
	return float(hot) / float(all)


## The air over the HEAT_FIRES burning fires nearest the view trembles, and in a hot
## clear noon under the open sky over sand or the sea the air over the ground in patches.
func _heat(on: bool, sky, clock, indoor: bool) -> void:
	var view = game.view
	if view == null or view.camera == null:
		return
	var mat: ShaderMaterial = view.grade_mat
	var spots := PackedVector4Array()
	var power := Vector4.ZERO
	var phase := Vector4.ZERO
	if on and not fx.fires.is_empty():
		var at: Vector2 = view.cam_target
		var near: Array = []
		for f: Dictionary in fx.fires:
			var d := PixelView.screen_plane(f.at).distance_to(at)
			if d < HEAT_REACH:
				near.append([d, f])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var cam: Camera3D = view.camera
		for n: Array in near:
			if spots.size() >= HEAT_FIRES:
				break
			var f: Dictionary = n[1]
			# A fire the eye does not see (a hearth under its roof) makes no trembling
			# over what covers it.
			if not view.first_person and _is_covered(f.at + Vector3(0.0, 0.25, 0.0)):
				continue
			# The flames' base and the top of the trembling air, as pixels of the picture
			# (a world unit is PIXELS_PER_UNIT of them across).
			# The more wood in it, the stronger, higher and wider the air trembles over it
			# (Effects.fire_strength keeps its fuel share; a fire without one is full).
			var fuel: float = f.get("fuel", 1.0)
			var high := HEAT_HIGH * lerpf(0.35, 1.3, fuel)
			var base: Vector2 = cam.unproject_position(PixelView.shear(f.at + Vector3(0.0, 0.25, 0.0)))
			var top: Vector2 = cam.unproject_position(PixelView.shear(f.at + Vector3(0.0, 0.25 + high, 0.0)))
			if fuel <= 0.02:
				continue
			phase[spots.size()] = fposmod(floorf(f.at.x) * 1.7 + floorf(f.at.z) * 2.9, TAU)
			power[spots.size()] = snappedf(lerpf(0.15, 1.0, fuel), 0.05)
			spots.append(Vector4(roundf(base.x), roundf(base.y), roundf(HEAT_HALF * lerpf(0.6, 1.2, fuel) * PixelView.PIXELS_PER_UNIT),
				roundf(maxf(3.0, base.y - top.y))))
	if held.has("fire") and spots.size() < HEAT_FIRES:
		# Held on: the air trembles over the player as over a full fire.
		var cam: Camera3D = view.camera
		var at: Vector3 = game.player.position
		var base: Vector2 = cam.unproject_position(PixelView.shear(at + Vector3(0.0, 0.25, 0.0)))
		var top: Vector2 = cam.unproject_position(PixelView.shear(at + Vector3(0.0, 0.25 + HEAT_HIGH * 1.3, 0.0)))
		power[spots.size()] = 1.0
		spots.append(Vector4(roundf(base.x), roundf(base.y), roundf(HEAT_HALF * 1.2 * PixelView.PIXELS_PER_UNIT),
			roundf(maxf(3.0, base.y - top.y))))
	# No fire near: the spots are cleared once.
	if not spots.is_empty() or _heat_shown:
		_heat_shown = not spots.is_empty()
		while spots.size() < HEAT_FIRES:
			spots.append(Vector4(-1000.0, -1000.0, 1.0, 1.0))
		_give(mat, "heat_spots", spots)
		_give(mat, "heat_power", power)
		_give(mat, "heat_phase", phase)
	# The air is looked at with the breath (BREATH_LOOK), not every frame.
	var heat := 0.0
	if on and not indoor:
		heat = clampf((_air - HAZE_FROM) / (HAZE_FULL - HAZE_FROM), 0.0, 1.0) * clampf(_hot / HOT_GROUND, 0.0, 1.0) \
			* smoothstep(0.6, 0.95, sky.sun_light) * (1.0 - clampf(clock.clouds, 0.0, 1.0)) * (1.0 - clock.rain)
	heat = snappedf(maxf(heat, held.get("heat", 0.0)), 0.02)
	if heat != haze:
		haze = heat
		RenderingServer.global_shader_parameter_set("heat_ground", heat)


## Whether the flames at `at` are under a roof the view shows (ChunkStreamer.covered),
## looked at again after COVER_KEEP ms; the places not asked for since are forgotten.
func _is_covered(at: Vector3) -> bool:
	var now := Time.get_ticks_msec()
	var was: Array = _covered.get(at, [])
	if not was.is_empty() and now - int(was[1]) < COVER_KEEP:
		return was[0]
	if _covered.size() > HEAT_FIRES * 4:
		_covered.clear()
	var covered: bool = game.chunks.covered(at)
	_covered[at] = [covered, now]
	return covered


## Drops on the screen in a downpour under the open sky, and for WET_TIME seconds after
## the player comes out of the water.
func _rain_drops(delta: float, on: bool, clock, indoor: bool) -> void:
	var view = game.view
	if view == null:
		return
	# Out of the water only after SWIM_LEFT seconds out: a jump in the water is still a swim.
	if game.player.swimming():
		_out_for = 0.0
	else:
		_out_for += delta
	var swimming := _out_for < SWIM_LEFT
	if _was_swimming and not swimming:
		_wet = WET_TIME
	_was_swimming = swimming
	_wet = maxf(0.0, _wet - delta)
	var want := 0.0
	var mist := 0.0
	if on and not swimming:
		if not indoor and clock.rain > DROPS_RAIN:
			want = clampf((clock.rain - DROPS_RAIN) / (1.0 - DROPS_RAIN) + 0.4, 0.0, 1.0)
			mist = want
		if _wet > 0.0:
			want = maxf(want, 0.8)
	want = maxf(want, held.get("drops", 0.0))
	mist = maxf(mist, held.get("drops", 0.0))
	var at_once := false
	if screen_clear:
		# The photo mode's glass, at once: no drops coming thin or drying away.
		want = glass.get("drops", 0.0)
		mist = want
		at_once = want != _drops
		_drops = want
		_mist = mist
	_drops = move_toward(_drops, want, delta * DROPS_RATE) if want > 0.0 else 0.0
	_mist = move_toward(_mist, mist, delta * (MIST_COMES if mist > _mist else MIST_GOES))
	if _glass == null:
		if _drops <= 0.0:
			return
		_glass = GlassDrops.new()
	if at_once:
		_glass.clear()
	if _drops <= 0.0 and _mist <= 0.0 and not _glass.any():
		_give(view.grade_mat, "drop_state", Vector4.ZERO)
		return
	_glass.fit(view.image_size - Vector2i.ONE * 2 * PixelView.MARGIN)
	if at_once and want > 0.0:
		_glass.fill(want, PHOTO_RAIN)
	_glass.update(delta, _drops, _wind)
	_give(view.grade_mat, "glass_drops", _glass.texture)
	_give(view.grade_mat, "drop_state", Vector4(snappedf(_glass.stamp(), 0.5), snappedf(_mist, 0.01), 1.0 if _glass.any() else 0.0, 0.0))
	_give(view.grade_mat, "view_margin", float(PixelView.MARGIN))


## The wind across the screen's glass (GlassDrops.update, -1..1, + to the right): what
## of the wind blows across the view (PixelView.up turns with the camera), stronger in a
## storm, none under a roof; eased by GLASS_WIND_EASE a second so the drops
## it carries do not jump when it turns.
func _glass_wind(delta: float, clock, indoor: bool) -> void:
	var view = game.view
	if view == null:
		return
	var right := Vector2(-PixelView.up.y, PixelView.up.x)
	var want := 0.0 if indoor else clampf(clock.wind_dir().dot(right) * (0.35 + clock.storm_wind), -1.0, 1.0)
	_wind = move_toward(_wind, want, delta * GLASS_WIND_EASE)


## The sun's path on the water: from the player towards the sun along the ground, while
## it is low, the sky clear enough and the water not frozen; at night the moon's, silver
## and fainter, by how full it is.
func _sun_path(on: bool, sky, clock, indoor: bool) -> void:
	var mat: ShaderMaterial = game.water_mat
	var path := Vector4.ZERO
	var h: float = sky.sun_height
	var c := Color(1.0, 0.82, 0.5)
	if on and not indoor:
		var k := 0.0
		if h > 0.0:
			k = smoothstep(0.0, 0.05, h) * smoothstep(PATH_HIGH, PATH_HIGH * 0.5, h)
			# Golden higher up, red as it touches the horizon, redder yet with the sun itself before a storm.
			c = Color(1.0, 0.45, 0.25).lerp(Color(1.0, 0.82, 0.5), clampf(h / PATH_HIGH, 0.0, 1.0)).lerp(sky.RED_SUN, sky.sun_red)
		else:
			k = smoothstep(-0.1, -0.3, h) * MOON_PATH * sky.moon
			c = Color(0.72, 0.8, 1.0)
		k *= (1.0 - 0.9 * clampf(clock.clouds, 0.0, 1.0)) * (1.0 - clock.ice()) * (1.0 - clock.rain)
		var flat := Vector2(sky.to_sun.x, sky.to_sun.z)
		if k > 0.02 and flat.length() > 0.01:
			# How steeply the light comes down, for what stands in its way (water.gdshader).
			var rise: float = maxf(sky.to_sun.y, 0.0) / flat.length()
			flat = flat.normalized()
			path = Vector4(snappedf(flat.x, 0.01), snappedf(flat.y, 0.01), snappedf(k, 0.02), snappedf(rise, 0.02))
	_give(mat, "sun_path", path)
	if path.z > 0.0:
		_give(mat, "sun_path_color", Vector3(snappedf(c.r, 0.02), snappedf(c.g, 0.02), snappedf(c.b, 0.02)))


## The photo mode holds the screen's glass (Effects.clear_screen): only what it picks (`glass`:
## "drops", "frost", each 0..1) is on it, at once, whatever the weather.
var screen_clear := false
var glass := {}


## Frost creeping in from the screen's edges in a hard frost, and snow settling on the
## hotbar while it snows outside; both thaw slowly in the warm.
func _screen_frost(delta: float, on: bool, clock, indoor: bool) -> void:
	var view = game.view
	if view == null:
		return
	if screen_clear:
		_frost = glass.get("frost", 0.0)
	else:
		var cold := clampf((FROST_FROM - _air) / (FROST_FROM - FROST_FULL), 0.0, 1.0) if on else 0.0
		if indoor:
			cold *= 0.4
		cold = maxf(cold, held.get("frost", 0.0))
		_frost = move_toward(_frost, cold, delta * (FROST_GROW if cold > _frost else FROST_THAW))
		if not on:
			hotbar_snow = 0.0
		elif not indoor and clock.snowing > 0.15:
			hotbar_snow = minf(1.0, hotbar_snow + delta * clock.snowing / HOTBAR_FILL)
		elif indoor or _air > 0.0:
			hotbar_snow = maxf(0.0, hotbar_snow - delta / HOTBAR_MELT)
	_frost_clock = fmod(_frost_clock + delta, 1000.0) if _frost > 0.0 else 0.0
	if _frost > 0.0:
		_give(view.grade_mat, "glass_frost", GlassFrost)
		_give(view.grade_mat, "view_margin", float(PixelView.MARGIN))
	_give(view.grade_mat, "frost_state", Vector2(_frost_clock, snappedf(_frost, 0.01)) if _frost > 0.0 else Vector2.ZERO)


## The sun's play in the frost on the glass: how strong (a clear day under the open sky), and where the flashes are.
func _frost_shine(delta: float, sky, clock, indoor: bool) -> void:
	var view = game.view
	if view == null:
		return
	var sun := 0.0
	if _frost > 0.0 and not indoor:
		sun = smoothstep(0.1, 0.6, sky.sun_light) * (1.0 - smoothstep(0.4, 0.9, clock.clouds)) * (1.0 - clampf(clock.fog, 0.0, 1.0))
	_shine = move_toward(_shine, sun, delta * SHINE_EASE)
	Tilt.listen(_shine > 0.0)
	if _shine <= 0.0:
		_give(view.grade_mat, "frost_shine", Vector3.ZERO)
		return
	_shine_at = shine_at(_shine_at, Tilt.down(), _frost_clock, delta)
	_give(view.grade_mat, "frost_shine", Vector3(snappedf(_shine_at.x, 0.002), snappedf(_shine_at.y, 0.002), snappedf(_shine, 0.02)))


## Where the flashes go from `was` in `delta` seconds: after the phone, its way down `down`, or by the clock `now` where
## that is ZERO.
static func shine_at(was: Vector2, down: Vector3, now: float, delta: float) -> Vector2:
	var want := Vector2(sin(now * TAU / SHINE_ROUND), 0.6 * sin(now * TAU / (SHINE_ROUND * 1.618) + 1.0)) * 0.7
	if down != Vector3.ZERO:
		# Upright the pull's own height hardly changes, lying its depth: the two together tell a nod either way.
		want = Vector2(down.x, down.z - down.y) * TILT_SHIFT
	return was.lerp(want, minf(1.0, delta * TILT_EASE))


## How much breath steams now, 0..1, in air `air` (degrees), more on a morning.
func breath_strength(clock, air: float) -> float:
	var k := clampf((BREATH_MILD - air) / (BREATH_MILD - BREATH_COLD), 0.0, 1.0)
	var since: float = fposmod(clock.time_of_day - clock.sunrise() / 24.0 + 0.04, 1.0)
	if since < 0.04 + MORNING_SPAN:
		k = maxf(k, 0.6 * clampf((BREATH_MORNING - air) / (BREATH_MORNING - BREATH_COLD), 0.0, 1.0))
	return k


## The breath of the BREATHERS nearest the view: each breathes out every BREATH_REST
## seconds (BREATH_RUN on the move) on a clock of its own, a puff from its mouth.
func _breathe(delta: float, on: bool, sky, clock) -> void:
	_look -= delta
	if _look > 0.0:
		return
	var step := BREATH_LOOK - _look
	_look = BREATH_LOOK
	_air = Warmth.air(game.world, clock, game.player.position)
	_hot = hot_ground(game.world, game.player.position) if _air > HAZE_FROM else 0.0
	_breath = breath_strength(clock, _air) if on else 0.0
	if _breath <= 0.0:
		_breaths.clear()
		return
	var light := clampf(maxf(sky.sky_light, sky.flash), 0.25, 1.0)
	var view: Vector2 = game.view.cam_target
	var found := []
	_figure_mouths(found, view)
	_beast_mouths(found, view)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var kept := {}
	for one: Array in found.slice(0, BREATHERS):
		var key = one[1]
		var strength := _breath_at(one[5], clock)
		if strength <= 0.0:
			continue
		var period: float = BREATH_RUN if one[4] else BREATH_REST
		var was: float = _breaths.get(key, randf())
		var now := was + step / period
		kept[key] = fposmod(now, 1.0)
		if (now >= 1.0 or _now) and one[2].is_finite():
			_puff(one[2], one[3], one[6], light, strength)
	_breaths = kept
	_now = false


## How much the breath of one standing at `feet` steams, 0..1: none in a warm room
## (Warmth.warm_room), else by the air where the player is, warmer under a roof
## (Warmth.ROOF) and by a burning fire or a lamp that warms (Warmth.fire_heat, lamp_heat) as the body feels them.
func _breath_at(feet: Vector3, clock) -> float:
	if not feet.is_finite():
		return _breath
	var placed = game.placed
	if Warmth.warm_room(game.world, placed, feet):
		return 0.0
	var air := _air + maxf(Warmth.fire_heat(placed, feet), Warmth.lamp_heat(placed, feet))
	var c := (feet / WorldData.CELL).floor()
	if game.world != null and game.world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1:
		air += Warmth.ROOF
	return minf(_breath, breath_strength(clock, air))


## Everyone near breathes out at the next look (tools/shot.gd).
func breathe_now() -> void:
	_now = true
	_look = 0.0


## The mouths of the player and the other players: [distance from the view, key, mouth
## (world), way it faces (world xz), moving, feet (world), how high over them the mouth is].
func _figure_mouths(out: Array, view: Vector2) -> void:
	var figures := [["me", game.player]]
	if game.others != null:
		for id in game.others.people:
			figures.append([id, game.others.people[id].figure])
	for f: Array in figures:
		var fig = f[1]
		if fig == null or not is_instance_valid(fig) or not fig.visible:
			continue
		var d := PixelView.screen_plane(fig.position).distance_to(view)
		if d > BREATH_REACH:
			continue
		var turn: float = SpriteSheet.COMPASS.find(fig.facing) / 8.0 * TAU
		var face := Vector2(-sin(turn), cos(turn))
		var high := 0.25 if fig.anim == "sleep" else 0.74
		var mouth: Vector3 = fig.position + Vector3(face.x * 0.2, high, face.y * 0.2)
		out.append([d, f[0], mouth, face, fig.anim == "walk" or fig.anim == "swim" or fig.anim == "jump",
			fig.position, high])


## The mouths of the beasts drawn (Creatures.muzzle), as _figure_mouths; not birds, fish
## nor the small.
func _beast_mouths(out: Array, view: Vector2) -> void:
	var creatures = game.creatures
	if creatures == null or creatures.wildlife == null:
		return
	for a in creatures.wildlife.animals:
		var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
		if spec.is_empty() or spec.get("flies", false) or spec.get("swims", false) or spec.get("mass", 0.0) < BREATH_MASS:
			continue
		var d := PixelView.screen_plane(a.pos).distance_to(view)
		if d > BREATH_REACH:
			continue
		var m: Array = creatures.muzzle(a)
		if m.is_empty():
			continue
		out.append([d, "a%d" % a.id, m[0], m[1], a.moving, a.pos, m[2]])


## A puff of breath out of `mouth` (world), `high` over the feet of whom it is, the way `face` (world xz), lit by `light`.
func _puff(mouth: Vector3, face: Vector2, high: float, light: float, strength: float) -> void:
	if _puffs.size() < PUFFS:
		var e: CPUParticles3D = fx._emitter(8, 1.6, Vector2(PX, PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 0.75
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		e.emission_sphere_radius = 0.02
		e.spread = 35.0
		e.initial_velocity_min = 0.5
		e.initial_velocity_max = 0.85
		e.damping_min = 0.6
		e.damping_max = 0.9
		e.gravity = Vector3(0.0, 0.1, 0.0)
		e.scale_amount_min = 1.0
		e.scale_amount_max = 3.0
		e.scale_amount_curve = fx._curve([0.5, 1.0])
		(e.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
		_puffs.append(e)
	var p := _puffs[_puff_next]
	_puff_next = (_puff_next + 1) % PUFFS
	var a := 0.75 * strength
	p.color_ramp = fx._ramp([Color(0.94, 0.96, 1.0, 0.0), Color(0.94, 0.96, 1.0, a), Color(0.92, 0.94, 0.98, a * 0.6),
		Color(0.9, 0.92, 0.96, 0.0)])
	(p.mesh as QuadMesh).material.set_shader_parameter("light", light)
	(p.mesh as QuadMesh).material.set_shader_parameter("over_feet", high)
	p.direction = Vector3(face.x, 0.35, face.y)
	p.position = mouth
	p.restart()
