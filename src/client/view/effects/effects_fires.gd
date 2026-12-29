extends "res://src/client/view/effects/effects_weather.gd"
## Effects, part 3 (see effects.gd): campfires and their lights, the warmth round them
## (heat_map), the lights set down, the torches' flames in the hands, and which fire or
## light casts shadows (pick_shadow_fires); the moths round them on summer nights
## (step_moths).

const Body := preload("res://src/shared/game/player/body.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const VoxelRaycast := preload("res://src/shared/world/voxel_raycast.gd")
const Placed := preload("res://src/shared/game/placed/placed_kinds.gd")
const ShadowRefresh := preload("res://src/client/view/light/shadow_refresh.gd")
const ReachLayers := preload("res://src/client/view/light/reach_layers.gd")

## World units around a fire where snow melts and the ground stays dry.
const HEAT_RADIUS := 3.0
## On «среднее» and «высокое» one light at a time casts a real shadow of everything: the fire or the light set down
## nearest to the view within this many world units of it, else the torch; the player's own lit torch keeps it but
## where the view stands in that light (lights_view; user 2026-12-11). Each light with shadows draws what is
## around it into a shadow map whenever something there moves, and lights it again in a pass of its own; on the
## phone two of them took the frame from 60 to about 30 FPS.
const SHADOW_FIRE_REACH := 10.0
## On «высокое» (real_all) the nearest NEAR_REAL lights within this many world units of the view cast a real shadow, the
## nearest of everything, the next, if its light reaches the view, of the player alone (from everything it cost as much as
## the first: ~+200 draw calls on a meadow, more in a wood); the rest throw drawn ones (FireShadows). It was every light near:
## each draws all it lights once more, so by four of them a phone's night took 61 FPS where it had 81 with the lights out
## (user 2026-12-27, of all, two and one). On «очень высокое» (all_real) the nearest MAX_REAL cast it from everything.
const REAL_ALL_REACH := 24.0
const NEAR_REAL := 2
const MAX_REAL := 8
## The light after the nearest keeps its real shadow till another is nearer by this much (their squared distances' ratio):
## between two as far off the ground's brightness would jump at every step, a real shadow lighting it more.
const REAL_KEEPS := 1.5
## What the real shadow of the lights after the nearest falls from on «высокое»: the player alone.
const PLAYER_CASTERS := PixelView.LAYER_PLAYER
## What a fire's real shadow falls from: all but the shadow discs under crowns and
## bushes (see PixelView.LAYER_SUN_CASTER).
const FIRE_CASTERS := 0xFFFFF & ~(PixelView.LAYER_SUN_CASTER | PixelView.LAYER_PLANT_CASTER | PixelView.LAYER_COOKING
	| PixelView.LAYERS_REACH)
## What a light set down's real shadow falls from: not the lights set down (PixelView.LAYER_LAMP).
const LAMP_CASTERS := FIRE_CASTERS & ~PixelView.LAYER_LAMP
## What a light in another player's hand throws a real shadow of (from «высокое»): all but the other players'
## figures (PixelView.LAYER_OTHERS), the one holding it among them, as the player's own torch leaves the player out.
const OTHERS_TORCH_CASTERS := FIRE_CASTERS & ~PixelView.LAYER_OTHERS
## A light with shadows is added to the picture in a pass of its own, in screen colours
## rather than in light, and comes out brighter over the ambient light and the moon
## than the same light drawn with the rest: such a fire or torch burns lower, by the
## first factor on a dark night and by the second under a full moon or by day
## (see shadow_energy).
const SHADOW_ENERGY := Vector2(0.8, 0.6)
## Fires cast shadows only while the sun's light (sky.gd sun_light) is below this: by
## day their faint light, drawn in a pass of its own, would glare yellow over the sunlit
## ground. The moon does not count, so they come in at sunset (about 18:00 at the
## equinox, later in summer and sooner in winter) under a full moon too.
const SHADOW_SKY := 0.5
## Around a fire the torch goes out (see torch_off), world units from the fire.
## How many of the lights set down light the world at once (see lamps), how bright.
const LAMP_LIGHTS := 6
const LAMP_ENERGY := 1.3
## By day fires and lights set down burn at this share of their light (Sky.lamp_gain).
const DAY_LAMP := 0.15
## Flames of lights set down farther than this from the view (screen-plane units) stop:
## off the screen, their particles would still cost the phone's processor.
const LAMP_FLAME_REACH := 24.0
const TORCH_OFF_NEAR := 3.0
const TORCH_OFF_FAR := 5.5
## World units over the feet a torch is held, where torch_off looks for a wall toward a fire.
const TORCH_OFF_HAND := 0.8

## The performance statistics (PerfPanel), told when a fire's shadow moves to another.
var perf
## The flames of the torches in the player's hands (see hold_flames).
var torch_flames: Array[CPUParticles3D] = []
## Each fire: {"light": OmniLight3D, "base": float, "unit": Vector3i (the world unit it
## stands in), "at": Vector3 (its middle on the ground)}
var fires: Array = []
## The world units (x, z) with a hot spring's water near the view -> the unit its surface lies in (HotSprings gives them).
var warm_water := {}
## The texture of heat_map, made once and drawn again in place: a new texture for each
## fire that came made the shaders' global swap textures every frame of a joining,
## which Vulkan on Android can draw after they are freed (PixelTextures.set_global).
var _heat_texture: ImageTexture
## Each light set down (a torch, a candle, a lantern; Placed.lights): {"light":
## OmniLight3D, "flame": CPUParticles3D, "at": Vector3}. Only the LAMP_LIGHTS nearest the
## view light the world, the rest show their flame alone (a field of torches on a phone).
var lamps: Array = []
## The shadow opacity the lamps' lights have now (Effects sets it on a change, not every
## frame: audit REND-102).
var lamp_opacity := 1.0
## How much of a night over snow it is now, 0..1 (Sky._update_light).
var over_snow := 0.0
## The last look for the nearest lamps (_near_lamps): the frame, the point, the lamps and
## each lamp's squared distance on the screen plane, in the order of `lamps`.
var _near_frame := -1
var _near_view := Vector2.INF
var _near: Array = []
var _lamp_d2 := PackedFloat32Array()
## «Качество теней» from «среднее» (Settings `shadow_quality`): the nearest fire, light set down or the torch casts
## a real shadow (see SHADOW_FIRE_REACH).
var shadows := true
## From «высокое»: the light after the nearest casts the player's real shadow too (see pick_shadow_fires).
var real_all := false
## The nearest alone casts a real shadow all the same (nearest_alone).
var real_alone := false
## «Очень высокое»: every light near casts a real shadow of everything, the torch beside a fire too (Sky._update_torch).
var all_real := false
## True while a fire or a light set down casts a real shadow, and the torch then casts none (a light in another's hand
## leaves it its own).
var fire_shadowing := false
## True while any fire, light set down or light in another's hand casts a real shadow, whole or the player's alone
## (pick_shadow_fires; the torch's own: casting).
var real_any := false
## The player holds a light that burns (hold_flames): on «высокое» it goes before the lights in the others' hands.
var torch_lit := false
## The lights in the other players' hands that burn now (Others._light_hands): [the light, the figure holding it, the
## player's id]. Their shadows are drawn as the torch's (FireShadows) and, from «высокое» (real_all), real as the other
## lights' near (pick_shadow_fires; user 2026-12-11).
var other_torches: Array = []
## The lights in the others' hands given a real shadow at the last pick, to take it back once they are not picked.
var _others_real: Array = []
## The shaders' clock and the kept real shadows of the lights (ShadowRefresh; refresh_shadows).
var shadow_refresh := ShadowRefresh.new()
## The fires and the lights set down with a real shadow light and cast from what they reach alone (ReachLayers).
var reach_layers := ReachLayers.new()
## The light round the player (Player.torch), its kept shadow refreshed with the rest (set by Sky).
var own_torch: OmniLight3D
## What a fire or the torch with shadows burns at, as a share (see SHADOW_ENERGY).
var shadow_energy := SHADOW_ENERGY.x
## True while the sky is dark enough for fires to cast shadows (see SHADOW_SKY).
var dark := true
var flicker_clock := 0.0


## The colours of a flame from its heart to the tips of its tongues.
const FLAME_RAMP := [Color(1.0, 0.95, 0.65, 1.0), Color(1.0, 0.65, 0.22, 1.0), Color(0.8, 0.28, 0.08, 0.0)]
## The light of a flame set down (Player.TORCH_COLOR: of one in a hand).
const FLAME_COLOR := Color(1.0, 0.55, 0.25)
## The light of a campfire, and of any flame set down on a night over snow (over_snow): yellower, as an orange one on blue
## snow comes out pink.
const FIRE_COLOR := Color(1.0, 0.47, 0.18)
const SNOW_FLAME := Color(1.0, 0.62, 0.27)


## The colours (FLAME_RAMP) of a flame shining in `tint` (an item's `flame_tint`, burning sulphur's blue): a heart near
## white, tongues deeper than their light, their tips deeper still.
func flame_ramp(tint: Color) -> Gradient:
	return _ramp([Color(tint.lightened(0.8), 1.0), Color.from_hsv(tint.h, minf(tint.s * 1.3, 1.0), tint.v),
		Color.from_hsv(tint.h, minf(tint.s * 1.7, 1.0), tint.v, 0.0)])


## The flame of a torch in a hand (the player's, see hold_flames, or another player's,
## see Others) or of a light set down.
func torch_flame() -> CPUParticles3D:
	var torch_flame := _emitter(10, 0.35, Vector2(PX, PX), 1.0)
	torch_flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	torch_flame.emission_sphere_radius = 0.03
	torch_flame.direction = Vector3.UP
	torch_flame.spread = 15.0
	torch_flame.initial_velocity_min = 0.4
	torch_flame.initial_velocity_max = 0.8
	torch_flame.gravity = Vector3(0.0, 0.4, 0.0)
	torch_flame.color_ramp = _ramp(FLAME_RAMP)
	_fogged(torch_flame)
	_indoors(torch_flame)
	return torch_flame


## What the flame of light `id` looks like (flame_style): [the colour of a cold light or null, whether its motes blink,
## whether it is a candle's, the colour its flame burns in or null for the common one].
static func _flame_look(id: String) -> Array:
	return [Items.cold_light(id), Items.blinks(id), Items.candle_flame(id), Items.flame_tint(id)]


## The colour `flame` (a torch_flame) burns or glows in as the light it burns as (flame_style) shines (Items.light_tint:
## burning sulphur, glowing mushrooms, fireflies), null for a common flame's.
static func flame_color(flame: CPUParticles3D) -> Variant:
	return Items.light_tint(flame.get_meta(&"burns", ""))


## Makes `flame` (a torch_flame) burn as light `id` does ("": as a torch): tongues of flame, of its own colour for one
## with a `flame_tint` (burning sulphur's blue); a candle's teardrop (`hand`: of one held); of a cold light (an item's
## `cold_light`: glowing mushrooms in a jar) a few slow motes of its glow drifting up round it, those of live things
## (Items.blinks: fireflies) crawling on the jar's glass and blinking on and off instead. Changed only when it differs
## from what it shows (the light in its meta `burns`, none for a flame as torch_flame made it).
func flame_style(flame: CPUParticles3D, id: String, hand := false) -> void:
	var was: String = flame.get_meta(&"burns", "")
	if was == id:
		return
	flame.set_meta(&"burns", id)
	var look := _flame_look(id)
	if look == _flame_look(was):
		return
	var cold: Variant = look[0]
	var candle: bool = look[2] and not cold is Color
	_candle_look(flame, candle, candle and hand)
	if candle:
		# A candle's: one still teardrop over the wick flickering through CANDLE_FLAME's pictures, a new one
		# (a picture of its own to start at) as the last goes.
		flame.amount = 1
		flame.lifetime = CANDLE_FLICKER * CANDLE_FLAME.size()
		flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
		flame.spread = 0.0
		flame.initial_velocity_min = 0.0
		flame.initial_velocity_max = 0.0
		flame.gravity = Vector3.ZERO
		flame.color_ramp = _ramp([Color.WHITE, Color.WHITE])
		return
	if not cold is Color:
		flame.amount = 10
		flame.lifetime = 0.35
		flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		flame.emission_sphere_radius = 0.03
		flame.spread = 15.0
		flame.initial_velocity_min = 0.4
		flame.initial_velocity_max = 0.8
		flame.gravity = Vector3(0.0, 0.4, 0.0)
		flame.color_ramp = flame_ramp(look[3]) if look[3] is Color else _ramp(FLAME_RAMP)
		return
	var c: Color = cold
	if look[1]:
		flame.amount = 7
		flame.lifetime = 2.2
		flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		flame.emission_sphere_radius = COLD_MOTES * 0.8
		flame.spread = 180.0
		flame.initial_velocity_min = 0.0
		flame.initial_velocity_max = 0.03
		flame.gravity = Vector3.ZERO
		flame.color_ramp = _ramp([Color(c.lightened(0.5), 0.0), Color(c.lightened(0.5), 1.0), Color(c, 0.15),
			Color(c.lightened(0.4), 1.0), Color(c, 0.0)])
		return
	flame.amount = 12
	flame.lifetime = 1.4
	# On a shell round the jar, so the jar's own body does not hide them.
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	flame.emission_sphere_radius = COLD_MOTES
	flame.spread = 70.0
	flame.initial_velocity_min = 0.04
	flame.initial_velocity_max = 0.12
	flame.gravity = Vector3(0.0, 0.04, 0.0)
	flame.color_ramp = _ramp([Color(c.lightened(0.6), 1.0), Color(c.lightened(0.3), 0.9), Color(c, 0.0)])


## A candle's flame (Items.candle_flame), pictures of it as letters, its foot on the wick, two pixels wide at
## heart over a candle two voxels across (a flame held in a hand stands half a pixel aside, its spot being a
## pixel's middle, Player.flames_at): `w` its white heart,
## `y` yellow, `o` orange, `r` its dim foot; shown one after another in turn, CANDLE_FLICKER seconds each.
const CANDLE_FLAME := [
	["....", ".o..", ".yo.", "oyyo", "owwo", ".yy.", ".rr."],
	[".o..", ".o..", ".yo.", "oyyo", "owwo", ".yy.", ".rr."],
	["o...", ".o..", ".yo.", "oyyo", "owwo", ".yy.", ".rr."],
	["....", "..o.", ".oy.", "oyyo", "owwo", ".yy.", ".rr."],
	["...o", "..o.", ".oy.", "oyyo", "owwo", ".yy.", ".rr."],
	["....", "....", ".oo.", "oyyo", "owwo", ".yy.", ".rr."],
]
const CANDLE_FLICKER := 0.12
const CANDLE_COLORS := {"w": Color(1.0, 1.0, 0.88), "y": Color(1.0, 0.86, 0.4), "o": Color(1.0, 0.56, 0.16),
	"r": Color(0.8, 0.3, 0.1)}

## The pictures of CANDLE_FLAME side by side (made once).
static var _candle_shape: ImageTexture = null


## Gives `flame` a candle's look (CANDLE_FLAME's pictures on a quad standing on its point, half a pixel aside in a
## `hand`) or back a torch's (a pixel speck), its quad and material changed in place: each flame has its own (flame_behind).
func _candle_look(flame: CPUParticles3D, candle: bool, hand: bool) -> void:
	var quad := flame.mesh as QuadMesh
	var mat := quad.material as ShaderMaterial
	var rows: Array = CANDLE_FLAME[0]
	if candle:
		if _candle_shape == null:
			var w: int = rows[0].length()
			var img := Image.create_empty(w * CANDLE_FLAME.size(), rows.size(), false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			for f in CANDLE_FLAME.size():
				for y in rows.size():
					for x in w:
						var c: String = CANDLE_FLAME[f][y][x]
						if CANDLE_COLORS.has(c):
							img.set_pixel(f * w + x, y, CANDLE_COLORS[c])
			_candle_shape = ImageTexture.create_from_image(img)
		quad.size = Vector2(rows[0].length() * PX, rows.size() * PX)
		quad.center_offset = Vector3(PX * 0.5 if hand else 0.0, rows.size() * PX * 0.5, 0.0)
		mat.set_shader_parameter(&"shape", _candle_shape)
		mat.set_shader_parameter(&"frames", CANDLE_FLAME.size())
		mat.set_shader_parameter(&"flips", float(CANDLE_FLAME.size()))
		flame.anim_offset_min = 0.0
		flame.anim_offset_max = 1.0
	elif mat.get_shader_parameter(&"frames") != 1:
		quad.size = Vector2(PX, PX)
		quad.center_offset = Vector3.ZERO
		mat.set_shader_parameter(&"shape", null)
		mat.set_shader_parameter(&"frames", 1)
		mat.set_shader_parameter(&"flips", 0.0)
		flame.anim_offset_max = 0.0


## How far from a cold light's middle its motes of glow start (flame_style), world units: just outside its jar.
const COLD_MOTES := 0.22


## The light of a campfire burning in full (see fire_strength).
const FIRE_ENERGY := 2.1

## The radius the sparks of a campfire start in, world units: about the fire's own.
const SPARK_START := 0.4


## A campfire one world unit square with its north-west corner at `corner`: stones,
## logs, flames, sparks, smoke and a flickering light, the model drawn with `material`.
## Returns its record for put_out and remove_campfire: {"model" (null in a hearth),
## "parts" (what burns), "fire" (its entry in fires, null once put out)}. With `hearth`
## (a world point) the fire burns there in a hearth drawn by its owner (a fireplace,
## Placed.is_hearth): no stones nor logs of its own, low flames that stay inside, no
## smoke (it goes up the chimney), unless `smoke_at` (a world point) says where it comes out of
## its owner's model (a smokehouse's ridge).
## `light_off` is where its light hangs from its flames: over them, before the mouth of a hearth.
func add_campfire(corner: Vector3, material: Material, hearth := Vector3.INF, light_off := Vector3(0.0, 0.6, 0.0),
		smoke_at := Vector3.INF) -> Dictionary:
	var model: MeshInstance3D = null
	var c := corner + Vector3(0.5, 0.15, 0.5)
	if hearth.is_finite():
		c = hearth
	else:
		model = MeshInstance3D.new()
		model.mesh = campfire_model().build_mesh()
		model.material_override = material
		model.scale = Vector3.ONE / 16.0
		model.position = corner
		# (In the model's 1/16 scale.)
		model.extra_cull_margin = PixelView.cull_margin(corner.y) * 16.0
		add_child(model)

	var flames := _emitter(36, 0.7, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	flames.local_coords = false
	flames.position = c
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.14
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.initial_velocity_min = 0.5
	flames.initial_velocity_max = 0.9
	flames.gravity = Vector3(0.0, 0.6, 0.0)
	flames.scale_amount_min = 0.5
	flames.scale_amount_max = 1.0
	flames.scale_amount_curve = _curve([1.0, 0.5])
	flames.color_ramp = _ramp([Color(1.0, 0.95, 0.65, 1.0), Color(1.0, 0.7, 0.25, 1.0), Color(0.9, 0.32, 0.1, 1.0), Color(0.5, 0.15, 0.08, 0.0)])
	flames.emitting = true

	var sparks := _emitter(8, 1.6, Vector2(PX, PX), 1.0)
	sparks.position = c + Vector3(0.0, 0.3, 0.0)
	# Start over the fire's ring of stones, not a box two units wide; the spread is the same.
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = SPARK_START
	sparks.direction = Vector3.UP
	sparks.spread = 35.0
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.6
	sparks.gravity = Vector3(0.3, 0.2, 0.0)
	sparks.color_ramp = _ramp([Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.55, 0.2, 1.0), Color(0.8, 0.3, 0.1, 0.0)])
	sparks.emitting = true

	var smoke := _emitter(14, 3.5, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	smoke.position = c + Vector3(0.0, 0.7, 0.0)
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.gravity = Vector3(0.25, 0.05, 0.0)
	smoke.scale_amount_curve = _curve([0.5, 1.0])
	smoke.color_ramp = _ramp([Color(0.5, 0.5, 0.52, 0.0), Color(0.55, 0.55, 0.58, 0.45), Color(0.6, 0.6, 0.62, 0.0)])
	smoke.emitting = true

	for p: CPUParticles3D in [flames, sparks, smoke]:
		p.extra_cull_margin = PixelView.cull_margin(p.position.y)
	_fogged(flames)
	_fogged(sparks)
	_fogged(smoke, 1.0)
	_indoors(flames)
	_indoors(sparks)
	if model == null:
		flames.lifetime = 0.35
		smoke.emitting = smoke_at.is_finite()
		if smoke_at.is_finite():
			# A thick plume out of a smokehouse's ridge, drifting off as it rises.
			smoke.position = smoke_at
			smoke.extra_cull_margin = PixelView.cull_margin(smoke_at.y)
			smoke.amount = 28
			smoke.lifetime = 4.5
			smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			smoke.emission_sphere_radius = 0.1
			smoke.spread = 25.0
			smoke.initial_velocity_min = 0.25
			smoke.initial_velocity_max = 0.4
			smoke.gravity = Vector3(0.3, 0.02, 0.2)
			smoke.scale_amount_curve = _curve([1.0, 2.0])
			(smoke.mesh as QuadMesh).size = Vector2(3.0 * PX, 3.0 * PX)
			smoke.color_ramp = _ramp([Color(0.6, 0.6, 0.62, 0.0), Color(0.68, 0.68, 0.7, 0.75), Color(0.74, 0.74, 0.76, 0.0)])
		sparks.lifetime = 0.5
	var light := OmniLight3D.new()
	light.light_color = FIRE_COLOR
	# The reach in the world, made the drawn range by anchor.
	light.omni_range = 8.0
	light.shadow_caster_mask = FIRE_CASTERS
	add_child(light)
	anchor(light, c + light_off)
	var fire := {"light": light, "base": FIRE_ENERGY, "unit": Vector3i(c.floor()), "at": c, "light_off": light_off, "fan": 0.0,
		"blown": {flames: flames.gravity, sparks: sparks.gravity, smoke: smoke.gravity} if model != null else {}}
	# A fire in the open (not a hearth's): moths come to it (see _moth_spots).
	if model != null:
		fire["smoke"] = smoke
	fires.append(fire)
	return {"model": model, "parts": [flames, sparks, smoke, light], "fire": fire, "flames": flames, "sparks": sparks,
		"smoke": smoke, "lift": 1.0 if model != null else 0.5}


## How much brighter a campfire burns fanned by a full wind (fan_fires).
const FAN_BRIGHT := 0.3
## How far a full wind bends a campfire's flames, sparks and smoke downwind, as a pull
## sideways (the particles' gravity) in world units a second squared.
const FAN_LEAN := Vector3(5.0, 4.0, 2.5)
## Before rain (Clock.rain_coming, a sign of nature) a campfire's smoke lies low: it rises
## slower, sinks back (the pull down, world units a second squared) and drifts off along
## the ground downwind (the pull sideways in still air).
const SMOKE_LOW_RISE := 0.6
const SMOKE_LOW_SINK := 0.16
const SMOKE_LOW_DRIFT := 0.35
const SMOKE_LOW_PUFF := 1.8
const SMOKE_LOW_SPREAD := 35.0
const SMOKE_LOW_MORE := 2


## Campfires under the open sky in a wind of `wind` (Clock.storm_wind) blowing to `dir`
## (Clock.wind_dir): from Body.WIND_FELT on their flames, sparks and smoke lean downwind
## and they burn brighter (fire_energy), fully at Body.WIND_FULL; a hearth's (a
## fireplace, a furnace) and one under a roof stand still. The server burns them faster
## then (Placed.step). `low`: rain is coming, their smoke lies low (SMOKE_LOW_RISE).
func fan_fires(dir: Vector2, wind: float, low := false) -> void:
	var k := clampf((wind - Body.WIND_FELT) / (Body.WIND_FULL - Body.WIND_FELT), 0.0, 1.0)
	for f: Dictionary in fires:
		var blown: Dictionary = f.get("blown", {})
		if blown.is_empty():
			continue
		# (No wind fans none, under a roof or not: the roof is looked at only in a wind.)
		var fan := 0.0 if k <= 0.0 or roofed(f.at) else k
		var lies := low and (k <= 0.0 or not roofed(f.at))
		if fan == f.fan and lies == f.get("low", false):
			continue
		f.fan = fan
		f["low"] = lies
		var lean := [FAN_LEAN.x, FAN_LEAN.y, FAN_LEAN.z]
		var i := 0
		for p: CPUParticles3D in blown:
			if is_instance_valid(p):
				p.gravity = blown[p] + Vector3(dir.x, 0.0, dir.y) * lean[i] * fan
				if i == 2:
					_lay_smoke(p, dir, lies)
			i += 1


## Smoke `smoke` (a campfire's, rising by its own gravity) lying low before rain
## (`low`, see SMOKE_LOW_RISE) or rising as it does.
func _lay_smoke(smoke: CPUParticles3D, dir: Vector2, low: bool) -> void:
	if not smoke.has_meta("rise"):
		smoke.set_meta("rise", Vector2(smoke.initial_velocity_min, smoke.initial_velocity_max))
		smoke.set_meta("puff", (smoke.mesh as QuadMesh).size)
		smoke.set_meta("ramp", smoke.color_ramp)
		smoke.set_meta("way", [smoke.direction, smoke.spread, smoke.amount])
	var rise: Vector2 = smoke.get_meta("rise")
	var way: Array = smoke.get_meta("way")
	smoke.initial_velocity_min = rise.x * (SMOKE_LOW_RISE if low else 1.0)
	smoke.initial_velocity_max = rise.y * (SMOKE_LOW_RISE if low else 1.0)
	# Lying low it spreads out along the ground downwind into a thicker, wider haze, so the
	# sign is seen (rising, a campfire's smoke is a few faint specks).
	smoke.direction = Vector3(dir.x, 0.25, dir.y) if low else way[0]
	smoke.spread = SMOKE_LOW_SPREAD if low else way[1]
	var amount: int = way[2] * SMOKE_LOW_MORE if low else way[2]
	if smoke.amount != amount:
		smoke.amount = amount
	(smoke.mesh as QuadMesh).size = smoke.get_meta("puff") * (SMOKE_LOW_PUFF if low else 1.0)
	smoke.color_ramp = _low_smoke_ramp() if low else smoke.get_meta("ramp")
	if low:
		smoke.gravity += Vector3(dir.x * SMOKE_LOW_DRIFT, -SMOKE_LOW_SINK - maxf(smoke.gravity.y, 0.0), dir.y * SMOKE_LOW_DRIFT)


var _low_ramp: Gradient = null


## The colours of smoke lying low: greyer and thicker than a campfire's rising smoke.
func _low_smoke_ramp() -> Gradient:
	if _low_ramp == null:
		_low_ramp = _ramp([Color(0.6, 0.6, 0.63, 0.0), Color(0.7, 0.7, 0.74, 0.85), Color(0.7, 0.7, 0.73, 0.0)])
	return _low_ramp


## How strongly campfire `rec` (see add_campfire) burns, from what it has left to burn
## (`share` 0..1, Placed.fuel_share): a full one burns wide, high and bright with sparks
## flying and lights far; one running low is a few low dim flames, no sparks, a short
## light (Placed.fire_strength, fire_light).
func fire_strength(rec: Dictionary, share: float) -> void:
	if rec.fire == null:
		return
	var k := Placed.fire_strength(share)
	var flames: CPUParticles3D = rec.flames
	flames.emission_sphere_radius = lerpf(0.05, 0.2, k)
	# A hearth's flames rise half as fast, staying under its mantel.
	var lift: float = rec.get("lift", 1.0)
	flames.initial_velocity_min = 0.7 * k * lift
	flames.initial_velocity_max = 1.5 * k * lift
	flames.scale_amount_min = 0.6 * k
	flames.scale_amount_max = lerpf(0.55, 1.9, k)
	_brightness(flames, lerpf(0.6, 1.3, k))
	var sparks: CPUParticles3D = rec.sparks
	sparks.emitting = k > 0.45
	sparks.initial_velocity_max = lerpf(1.0, 2.0, k)
	_brightness(sparks, lerpf(1.0, 1.6, k))
	(rec.smoke as CPUParticles3D).scale_amount_max = k
	var light: OmniLight3D = rec.fire.light
	# Through the anchor, so a turn or tilt of the view keeps the short light short.
	set_reach(light, Placed.fire_light(share))
	rec.fire.base = FIRE_ENERGY * lerpf(0.35, 1.0, k)
	# What it has left to burn, as it is: the air over it trembles by it (AirEffects).
	rec.fire.fuel = clampf(share, 0.0, 1.0)


## A light set down with its flame at world point `at`, lighting `reach` world units
## round (an item's `light`): a small flame and a flickering light. Returns its record
## for remove_lamp. `placed` is its record in Placed.lights: the less of it is left to
## burn, the dimmer (Sky.charge_gain). It burns as light `id` does, else as the one of `placed` (flame_style), in its
## colour (Items.light_tint); a cold light's (`cold_light`, glowing mushrooms) shines steady.
func add_lamp(at: Vector3, reach: float, placed := {}, id := "") -> Dictionary:
	if id == "":
		id = placed.get("item", "")
	var flame := torch_flame()
	flame_style(flame, id)
	flame.position = at
	flame.extra_cull_margin = PixelView.cull_margin(at.y)
	flame.emitting = true
	var light := OmniLight3D.new()
	var tint: Variant = Items.light_tint(id)
	light.light_color = tint if tint is Color else FLAME_COLOR
	# The reach in the world, made the drawn range by anchor.
	light.omni_range = reach
	light.light_energy = 0.0
	light.visible = false
	light.shadow_opacity = lamp_opacity
	add_child(light)
	anchor(light, at)
	var rec := {"light": light, "flame": flame, "at": at, "placed": placed, "reach": reach, "cold": Items.cold_light(id) is Color,
		"plain": not tint is Color}
	lamps.append(rec)
	_near_frame = -1
	return rec


## Carries the flame and light of lamp `rec` (see add_lamp) by `by` from where it stands,
## while it is dragged about (BuildMode); a zero `by` puts them back.
func shift_lamp(rec: Dictionary, by: Vector3) -> void:
	var flame: CPUParticles3D = rec.flame
	flame.position = rec.at + by
	flame.extra_cull_margin = PixelView.cull_margin(flame.position.y)
	move_anchor(rec.light, rec.at + by)


## Takes light `rec` (see add_lamp) out of the world.
func remove_lamp(rec: Dictionary) -> void:
	rec.flame.queue_free()
	rec.light.queue_free()
	lamps.erase(rec)
	_near_frame = -1


## The LAMP_LIGHTS lights set down nearest the screen-plane point `view` light the world,
## flickering, dimmer by day; the rest are dark but for their flames, and those far off
## the screen not even those. Brighter the darker round them (Sky.lamp_gain), dimmer as
## they burn down (Sky.charge_gain).
func _light_lamps(view: Vector2, sky) -> void:
	if lamps.is_empty():
		return
	var near := _near_lamps(view)
	var reach2 := LAMP_FLAME_REACH * LAMP_FLAME_REACH
	for i in lamps.size():
		var rec: Dictionary = lamps[i]
		var on: bool = near.has(rec)
		var flame: CPUParticles3D = rec.flame
		var burns := _lamp_d2[i] < reach2
		if flame.emitting != burns:
			flame.emitting = burns
		var light: OmniLight3D = rec.light
		if light.visible != on:
			light.visible = on
		if on:
			if rec.plain:
				light.light_color = FLAME_COLOR.lerp(SNOW_FLAME, over_snow)
			var e: Dictionary = rec.placed
			var left := 1.0
			if not e.is_empty() and Items.burns(e.item) > 0.0:
				left = 1.0 - float(e.burnt) / Items.burns(e.item)
			var energy: float = LAMP_ENERGY * sky.lamp_gain(rec.at.y, sheltered(rec.at), DAY_LAMP) \
					* sky.charge_gain(left) * (1.0 if rec.cold else rng.randf_range(0.85, 1.05))
			# With a real shadow (pick_shadow_fires) it burns lower, its twin lighting the rest.
			light.light_energy = energy * (shadow_energy if light.shadow_enabled else 1.0)
			if light.shadow_enabled:
				PixelView.twin_follow(light, energy)


## The lights set down that light the world now: the LAMP_LIGHTS nearest the screen-plane
## point `view` (see _light_lamps).
## One pass, each lamp's distance once, the few nearest kept in order (not a sort of every
## lamp with two screen_plane calls a comparison: audit REND-102); the same frame and point
## give the last answer.
func _near_lamps(view: Vector2) -> Array:
	var frame := Engine.get_process_frames()
	if frame == _near_frame and view == _near_view:
		return _near
	_near_frame = frame
	_near_view = view
	_lamp_d2.resize(lamps.size())
	var best: Array = []
	var best_d := PackedFloat32Array()
	for i in lamps.size():
		var d := PixelView.screen_plane(lamps[i].at).distance_squared_to(view)
		_lamp_d2[i] = d
		if best.size() == LAMP_LIGHTS and d >= best_d[LAMP_LIGHTS - 1]:
			continue
		var at := best.size()
		while at > 0 and d < best_d[at - 1]:
			at -= 1
		best.insert(at, lamps[i])
		best_d.insert(at, d)
		if best.size() > LAMP_LIGHTS:
			best.resize(LAMP_LIGHTS)
			best_d.resize(LAMP_LIGHTS)
	_near = best
	return best


## How far from the screen-plane point `view` a burning fire counts as near the
## meshes drawn (warm_lights), world units: the screen's half and a fire's reach.
const WARM_NEAR := 30.0


## How many fires and lights set down burn near the screen-plane point `view`, and the
## player's light: the lights the meshes drawn may need of the few a phone gives each
## (PixelView.MOBILE_LIGHTS). A fire with a real shadow counts once: its light lights
## the ground, its twin the rest.
func warm_lights(view: Vector2) -> int:
	var n := 0
	for f in fires:
		var light: OmniLight3D = f.light
		if light.visible and light.light_energy > 0.01 \
				and PixelView.screen_plane(f.at).distance_squared_to(view) < WARM_NEAR * WARM_NEAR:
			n += 1
	# The nearest lamps may be far off still, lighting nothing here.
	for rec: Dictionary in _near_lamps(view):
		if rec.light.visible and PixelView.screen_plane(rec.at).distance_squared_to(view) < WARM_NEAR * WARM_NEAR:
			n += 1
	return n + (burning_shots.lights() if burning_shots != null else 0) + 1


## Puts out campfire `rec` (see add_campfire): the flames, smoke and light go, its warmth
## too (the caller remakes the heat map), and grey ash lies on the cold logs.
func put_out(rec: Dictionary) -> void:
	for node: Node in rec.parts:
		node.queue_free()
	rec.parts = []
	fires.erase(rec.fire)
	rec.fire = null
	lay_logs(rec)


## The stones and logs of campfire `rec` (see add_campfire; a hearth's owner draws its own) as they are now: burning,
## or cold under grey ash; with the contour or without (VoxelContour.on).
func lay_logs(rec: Dictionary) -> void:
	if rec.model != null:
		(rec.model as MeshInstance3D).mesh = campfire_model(rec.fire != null).build_mesh()


## Carries the flames, sparks, smoke and light of campfire `rec` (see add_campfire) by `by`
## from where they burn, while its owner is dragged about (BuildMode); a zero `by` puts them
## back. Only the drawing moves: the warmth (heat_map) stays until the thing is set down.
func shift_fire(rec: Dictionary, by: Vector3) -> void:
	if rec.fire == null:
		return
	if not rec.has("home"):
		rec["home"] = {}
		for part: Node in rec.parts:
			if part is Node3D and not part is Light3D:
				rec.home[part] = (part as Node3D).position
	for part: Node in rec.home:
		if is_instance_valid(part):
			(part as Node3D).position = rec.home[part] + by
			(part as GeometryInstance3D).extra_cull_margin = PixelView.cull_margin((part as Node3D).position.y)
	move_anchor(rec.fire.light, rec.fire.at + rec.fire.light_off + by)


## Takes campfire `rec` (see add_campfire) out of the world.
func remove_campfire(rec: Dictionary) -> void:
	put_out(rec)
	if rec.model != null:
		rec.model.queue_free()


## Warmth around the fires for the shaders (heat_map, see ground.gdshaderinc): one
## texel per world unit, r = heat falling off over HEAT_RADIUS units, g = the height of
## the fire's unit. Snow melts and rain dries there. b = the same heat of a fire that
## burns under a roof (sheltered: a hearth or a stove in a house): the roof over it shows
## small bare spots instead (fire_warmth). Like the roof map it repeats every
## `size` units (see RoofMap.WRAP). The same texture each time, drawn anew.
func heat_map(size: int) -> ImageTexture:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	var r := ceili(HEAT_RADIUS)
	for f in fires:
		var c: Vector3i = f.unit
		var under_roof := sheltered(f.at)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var x := posmod(c.x + dx, size)
				var z := posmod(c.z + dz, size)
				var heat := clampf(1.3 - Vector2(dx, dz).length() / HEAT_RADIUS, 0.0, 1.0)
				var was := img.get_pixel(x, z)
				var roof_heat := heat if under_roof else 0.0
				if heat > was.r or roof_heat > was.b:
					img.set_pixel(x, z, Color(maxf(heat, was.r), c.y / 64.0 if heat > was.r else was.g, maxf(roof_heat, was.b), 1.0))
	# The ground beside a hot spring (HotSprings) is warm a unit round it and thaws in ragged spots a unit farther.
	for u: Vector2i in warm_water:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var x := posmod(u.x + dx, size)
				var z := posmod(u.y + dz, size)
				var heat := clampf(1.0 - Vector2(dx, dz).length() * 0.3, 0.0, 1.0)
				var was := img.get_pixel(x, z)
				if heat > was.r:
					img.set_pixel(x, z, Color(heat, warm_water[u] / 64.0, was.b, 1.0))
	if _heat_texture != null and _heat_texture.get_size() == Vector2(size, size):
		_heat_texture.update(img)
	else:
		_heat_texture = ImageTexture.create_from_image(img)
	return _heat_texture


## How bright fire `f` (see add_campfire) burns now, without its flicker: by its fuel
## (`base`), brighter the darker round it (Sky.lamp_gain), less with a shadow
## (shadow_energy).
func fire_energy(f: Dictionary, sky) -> float:
	return f.base * (1.0 + FAN_BRIGHT * f.get("fan", 0.0)) * sky.lamp_gain(f.at.y + 0.6, sheltered(f.at), DAY_LAMP) \
			* (shadow_energy if f.light.shadow_enabled else 1.0)


## True when a roof stands over world point `at` (WorldCells.roof_level); Others asks it
## too, for the lights in other players' hands.
func roofed(at: Vector3) -> bool:
	return world != null and world.roof_level(floori(at.x / CELL), floori(at.z / CELL)) > floori(at.y / CELL)


## How far round a light (cells) sheltered looks for the roof going on.
const SHELTER_REACH := 2
## How many of the eight cells SHELTER_REACH round a light must be roofed too for it to
## be sheltered: a room's walls and roof all are, a porch's eaves only those behind.
const SHELTER_MIN := 6


## True when world point `at` is under a roof that goes on round it (a room, a cave),
## not under eaves over sunlit ground: there a light burns as in the open (lamp_gain).
## Others asks it too, for the lights in other players' hands.
func sheltered(at: Vector3) -> bool:
	if not roofed(at):
		return false
	var x := floori(at.x / CELL)
	var y := floori(at.y / CELL)
	var z := floori(at.z / CELL)
	var n := 0
	for i in 8:
		var d: Vector2i = SHELTER_RING[i] * SHELTER_REACH
		if world.roof_level(x + d.x, z + d.y) > y:
			n += 1
			if n >= SHELTER_MIN:
				return true
		elif i + 1 - n > 8 - SHELTER_MIN:
			return false
	return false


const SHELTER_RING := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
		Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


## Draws `flame` (see torch_flame) behind the picture of the body that holds it while
## `away` (the hand holds it behind the body: seen from behind, or the far hand seen
## from the side), so the body hides its sparks.
func flame_behind(flame: CPUParticles3D, away: bool) -> void:
	var mat := (flame.mesh as QuadMesh).material as ShaderMaterial
	# Set only when it changes (asked every frame, mostly the same).
	var behind := FLAME_BEHIND if away else 0.0
	if mat.get_shader_parameter(&"behind") != behind:
		mat.set_shader_parameter(&"behind", behind)


## How far behind the body's picture (world units) flames of a light held ahead of a
## figure seen from behind are drawn: more than their spread reaches.
const FLAME_BEHIND := 0.3


## The torches' flames burn at world points `at` (where the sprite draws their
## brightest pixels, see Player.flames_at) while `lit`, those of `behind` behind the
## body (Player.flames_behind); they burn as the light held, `id`, does (flame_style).
func hold_flames(at: Array, lit: bool, behind: Array = [], id := "") -> void:
	torch_lit = lit
	for i in torch_flames.size():
		var flame := torch_flames[i]
		flame_style(flame, id, true)
		var on: bool = lit and i < at.size() and at[i].is_finite()
		flame_behind(flame, i < behind.size() and behind[i])
		if on:
			flame.position = at[i]
		if flame.emitting != on:
			flame.emitting = on


## How much the torch gives way to the fires around world point `p`: 1 within
## TORCH_OFF_NEAR world units of a burning fire, 0 beyond TORCH_OFF_FAR. A light with
## shadows is added to the picture in a pass of its own, in screen colours rather than in
## light, so where the torch and a fire overlap they would glare twice as bright. A fire
## behind a wall lights nothing on this side of it (FireShadows' maps), so the torch burns
## whole there (`walled`).
func torch_off(p: Vector3) -> float:
	var off := 0.0
	for f in fires:
		var d := Vector2(p.x - f.at.x, p.z - f.at.z).length()
		if absf(p.y - f.at.y) < 3.0 and d < TORCH_OFF_FAR and not walled(p + Vector3(0.0, TORCH_OFF_HAND, 0.0), f.at + f.light_off):
			off = maxf(off, clampf((TORCH_OFF_FAR - d) / (TORCH_OFF_FAR - TORCH_OFF_NEAR), 0.0, 1.0))
	return off


## True when a solid cell stands on the way from world point `p` to a flame at `flame`, as
## the shaders find a light kept out (light_blocked in lamp_shadows.gdshaderinc), the last half
## cell before the flame left out.
func walled(p: Vector3, flame: Vector3) -> bool:
	if world == null:
		return false
	var from := p / CELL
	var way := flame / CELL - from
	var length := way.length()
	if length < 1.0:
		return false
	return not VoxelRaycast.cast(world, from, way / length, length - 0.5, 1 << 20).is_empty()


## Lets the fire or the light set down that lights the world now (_light_lamps) nearest to the screen-plane point
## `view`, if within SHADOW_FIRE_REACH, cast shadows, a fire's falling from all but the shadow discs (FIRE_CASTERS),
## a light set down's from all but the lights set down (LAMP_CASTERS); with the player's torch lit only one whose light
## reaches the view (lights_view, user 2026-12-11), else the torch keeps its own (Sky._update_torch). On «высокое»
## (real_all, user 2026-12-08) the next fire within REAL_ALL_REACH or light set down that lights the world, whose
## light reaches the view, casts the player's real shadow alone (PLAYER_CASTERS; NEAR_REAL with real shadows in all, the
## player's torch among them, user 2026-12-27); FireShadows draws the rest of theirs and those of the others. The lights in
## the other players' hands near (other_torches, OTHERS_TORCH_CASTERS) are in the running from «высокое» too (user
## 2026-12-11), after the fires and the lights set down and after the player's own torch, as the player's torch gives
## way to a fire (Sky._update_torch): with none of those, the nearest of them casts from everything. On «очень высокое»
## (all_real, user 2026-12-11) all those near cast theirs from everything, as the nearest does; below «высокое» the
## others' are drawn.
func pick_shadow_fires(view: Vector2) -> void:
	reach_layers.begin()
	var real := {}
	var others := []
	var fire_real := false
	if shadows and dark:
		# [how far from the view, squared; the light; 0 a fire, 1 a light set down, 2 one in another's hand]
		var near: Array = []
		var reach := (REAL_ALL_REACH if real_all else SHADOW_FIRE_REACH)
		for f in fires:
			var d := PixelView.screen_plane(f.unit).distance_squared_to(view)
			if d < reach * reach:
				near.append([d, f.light, 0])
		for rec: Dictionary in _near_lamps(view):
			# A candle lit on a table (Props._add_top_lamps) is drawn by the table's model, whose candle would
			# throw its top's dark ring round it (PixelView.LAYER_LAMP): only a light set down with its own.
			if rec.placed.is_empty():
				continue
			var d := PixelView.screen_plane(rec.at).distance_squared_to(view)
			if d < reach * reach:
				near.append([d, rec.light, 1])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		if not all_real and torch_lit and (near.is_empty() or not lights_view(near[0][1], near[0][0])):
			# The player's own torch casts from everything (Sky), and gives way only to a fire or a light set down
			# whose light the player stands in (user 2026-12-11): a campfire 24 units off, out of the screen, took
			# it away a step or two on, and the grass round the player lost its shadows.
			near.push_front([0.0, null, 3])
		if real_all:
			var torches: Array = []
			for t: Array in other_torches:
				if is_instance_valid(t[0]) and is_instance_valid(t[1]):
					var d := PixelView.screen_plane(t[1].position).distance_squared_to(view)
					if d < reach * reach:
						torches.append([d, t[0], 2])
			torches.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			near.append_array(torches)
			if not all_real:
				_keep_next(near)
		var left := 1 if real_alone or not real_all else (MAX_REAL if all_real else NEAR_REAL)
		for k in near.size():
			if left <= 0:
				break
			var light = near[k][1]
			if light == null:
				left -= 1
				continue
			var whole: bool = k == 0 or all_real
			# The player's shadow alone falls only where the light reaches: from one whose light does not reach
			# the view it showed nowhere, and its pass was drawn for nothing.
			if not whole and not lights_view(light, near[k][0]):
				continue
			left -= 1
			real[light] = whole
			if near[k][2] == 2:
				others.append(light)
			elif whole:
				fire_real = true
	# Written only on a change: each write marks the light's cube shadow dirty.
	for f in fires:
		_set_real(f.light, real.has(f.light), FIRE_CASTERS, not real.get(f.light, true))
	for rec: Dictionary in lamps:
		_set_real(rec.light, real.has(rec.light), LAMP_CASTERS, not real.get(rec.light, true))
	for light in _others_real:
		if is_instance_valid(light) and not others.has(light):
			_set_real(light, false, OTHERS_TORCH_CASTERS, false)
	for light: OmniLight3D in others:
		_set_real(light, true, OTHERS_TORCH_CASTERS, not real[light])
	_others_real = others
	# The player's torch gives way to a fire or a light set down, not to another's (Sky._update_torch).
	fire_shadowing = fire_real
	real_any = not real.is_empty()


## Puts the light after the nearest of `near` (pick_shadow_fires) that has a real shadow now before those of its kind (in
## another's hand or not) that are not nearer by REAL_KEEPS.
func _keep_next(near: Array) -> void:
	var first := -1
	for k in range(1, near.size()):
		var light = near[k][1]
		if light == null or not lights_view(light, near[k][0]):
			continue
		if first < 0:
			first = k
		if light.shadow_enabled:
			if k != first and (near[k][2] == 2) == (near[first][2] == 2) and near[k][0] < near[first][0] * REAL_KEEPS:
				near.insert(first, near.pop_at(k))
			return


## True while a light casts a real shadow: a fire, a light set down or one in another's hand (real_any), or the
## torch of `player` (Player.torch, Sky._update_torch). The moon then gives up its own (Sky.moon_yields).
func casting(player) -> bool:
	if real_any:
		return true
	return player != null and player.torch.shadow_enabled and player.torch.visible


## Keeps the real shadows of the lights as they are, not drawn again for the swaying plants (`on`), or draws
## them again as before (the benchmark's case of their share).
func hold_shadows(on: bool) -> void:
	shadow_refresh.held = on


## Draws the shadows the players' figures stand in again every frame though nobody walks (`on`), or only as one moves, as
## before (the benchmark's case of what following them costs).
func follow_always(on: bool) -> void:
	shadow_refresh.always = on


## Leaves the real shadow of the nearest light alone where more cast one (`on`), or gives the others theirs back (the
## benchmark's case of what theirs cost).
func nearest_alone(on: bool) -> void:
	real_alone = on


## Moves the shaders' clock (game_time) on by `delta` seconds (ShadowRefresh.tick).
func tick_clock(delta: float) -> void:
	shadow_refresh.tick(delta)


## Draws the kept real shadows of the fires, the lights set down and the torches again, each every
## ShadowRefresh.REFRESH seconds, so the plants in them sway (their shaders read game_time, not TIME).
func refresh_shadows(delta: float) -> void:
	shadow_refresh.step(delta, _real_lights())


## Draws the kept real shadows that `player` or one of the `others` (Others) stands in again this very frame, when the
## figure has moved or changed its frame (ShadowRefresh.follow): Main asks once the camera has placed the player's figure.
func follow_figures(player, others) -> void:
	if not casting(player):
		return
	var figures: Array = others.sprites() if others != null else []
	if player != null:
		figures.append(player.sprite)
	shadow_refresh.follow(_real_lights(), figures)


## The lights that may cast a real shadow now: the fires, the lights set down and those in the players' hands.
func _real_lights() -> Array:
	var lights: Array = _others_real.duplicate()
	for f in fires:
		if f.light.shadow_enabled:
			lights.append(f.light)
	for rec: Dictionary in lamps:
		if rec.light.shadow_enabled:
			lights.append(rec.light)
	if own_torch != null:
		lights.append(own_torch)
	return lights


## True when the view stands in `light`'s light, `d2` the square of its screen-plane distance from it: within the
## reach of its light in the world (anchor, PixelView.light_range: its drawn range is the world's times light_reach).
static func lights_view(light: OmniLight3D, d2: float) -> bool:
	var r: float = light.omni_range / PixelView.light_reach
	return d2 < r * r


## Gives `light` a real shadow or takes it away, falling from `casters` and the grass on «очень высокое»
## (PixelView.plant_casters; see pick_shadow_fires); `player` (the lights after the nearest on «высокое»): from the
## player alone (PLAYER_CASTERS). One that stands keeps to what it reaches (_own_layer).
func _set_real(light: OmniLight3D, on: bool, casters: int, player: bool) -> void:
	var own := 0
	if not on:
		reach_layers.drop(light)
	elif casters != OTHERS_TORCH_CASTERS:
		own = _own_layer(light)
	if on and not light.shadow_enabled and perf != null:
		perf.mark("fire shadow")
	if light.shadow_enabled != on \
			or (on and light.light_cull_mask != PixelView.within(PixelView.lit_by_shadow(PixelView.shadow_on_things), own)):
		PixelView.real_shadow(light, on, own)
	if on:
		var mask: int = PLAYER_CASTERS if player else PixelView.within(casters | PixelView.plant_casters, own)
		if light.shadow_caster_mask != mask:
			light.shadow_caster_mask = mask


## The layer of its own that the anchored `light` lights and casts from (ReachLayers), 0 while it has none and where a real
## shadow leaves the things to the twin.
func _own_layer(light: OmniLight3D) -> int:
	if not PixelView.shadow_on_things or not light.has_meta(&"anchor"):
		return 0
	var a: Array = light.get_meta(&"anchor")
	return reach_layers.take(light, _stand(a), a[2])


## The stones and logs of a campfire with glowing embers, or `lit` false cold with ash
## and charred logs.
func campfire_model(lit := true) -> VoxelModel:
	var m := VoxelModel.new()
	var stone := Color(0.55, 0.55, 0.58)
	var log_color := Color(0.45, 0.3, 0.2) if lit else Color(0.22, 0.18, 0.16)
	var ember := Color(1.0, 0.5, 0.2) if lit else Color(0.62, 0.6, 0.58)
	for a in 16:
		var ang := a * TAU / 16.0
		var p := Vector2(7.5, 7.5) + Vector2(cos(ang), sin(ang)) * 5.5
		var s := stone * (0.8 if a % 3 == 0 else 1.0)
		m.set_voxel(Vector3i(roundi(p.x), 0, roundi(p.y)), s)
	for i in range(4, 12):
		m.set_voxel(Vector3i(i, 1, 7), log_color)
		m.set_voxel(Vector3i(i, 1, 8), log_color * 0.85)
		m.set_voxel(Vector3i(7, 2, i), log_color)
		m.set_voxel(Vector3i(8, 2, i), log_color * 0.85)
	for p in [Vector3i(6, 0, 6), Vector3i(9, 0, 9), Vector3i(7, 0, 9), Vector3i(9, 0, 6), Vector3i(6, 1, 9)]:
		m.set_voxel(p, ember)
	return m


# --- Moths round the lights on summer nights ------------------------------------------

## How many lights have moths round them at once (the nearest the view), how many moths
## each, and how far from the view (screen-plane units) a light may be.
const MOTH_SPOTS := 4
const MOTH_REACH := 16.0
## Seconds between two looks for the lights with moths and the air they fly in.
const MOTH_LOOK := 0.5
## Moths fly when the air is this warm (degrees) or warmer.
const MOTH_AIR := 12.0
## The sky's light (Sky.daylight) under which they come to the lights.
const MOTH_DARK := 0.3
## One light in this many draws moths, the same ones every night (a hash of where it stands).
const MOTH_SHARE := 3
## How high over a fire's middle on the ground they circle, world units.
const MOTH_OVER_FIRE := 0.7

## A moth's wings spread and folded (o: a pixel), and how often they beat a second (the
## range of a moth's own pace).
const MOTH_SPREAD := ["o.o", ".o."]
const MOTH_FOLDED := [".o.", ".o."]
const MOTH_BEAT_MIN := 12.0
const MOTH_BEAT_MAX := 24.0
## The flight: how far from the light a moth likes to keep (the range of its own), the speed
## it never passes, the sideways pull round the light, and how long it flies straight
## between two sudden turns (seconds).
const MOTH_ORBIT := Vector2(0.45, 1.1)
const MOTH_SPEED := 2.4
const MOTH_SWIRL := 1.8
const MOTH_TURN := Vector2(0.08, 0.5)

## The holders of the moths, one for each light with moths (MOTH_SPOTS): a holder sits on its
## light and shows 2 or 3 moths (`moths[i].visible`).
var moths: Array[Node3D] = []
## What each of `moths` circles: a torch's flame it follows each frame, or null.
var _moth_follow: Array = []
## The moths of each holder: {"quad": MeshInstance3D, "mat": ShaderMaterial, "at": Vector3 (from
## the light), "v": Vector3, "turn": float (left till the next turn), "wish": Vector3 (its
## push), "orbit": float, "side": float (1 or -1, which way round), "beat": float (a wing
## beat a second), "wing": float (the beat's clock), "spread": bool}.
var _moth_flies: Array = []
var _moth_look := 0.0
static var _moth_wings: Array = []


## A holder with a few moths: pale specks that flit round the light on no fixed track, drawn
## in to it and flung off again, their wings flickering.
func _moth_holder(count: int) -> Node3D:
	if _moth_wings.is_empty():
		var pale := Color(0.95, 0.93, 0.86, 1.0)
		_moth_wings = [_pixels(MOTH_SPREAD, pale), _pixels(MOTH_FOLDED, pale)]
	var holder := Node3D.new()
	holder.visible = false
	add_child(holder)
	var flies: Array = []
	for i in count:
		var quad := QuadMesh.new()
		quad.size = Vector2(3.0 * PX, 2.0 * PX)
		var mat := ShaderMaterial.new()
		mat.shader = ParticleShader
		mat.set_shader_parameter("brightness", 1.5)
		# Under a roof too: a lantern on a porch.
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("fogged", FLAME_FOG)
		mat.set_shader_parameter("shape", _moth_wings[0])
		quad.material = mat
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = PixelView.CULL_ANYWHERE
		holder.add_child(node)
		var a := randf() * TAU
		var orbit := randf_range(MOTH_ORBIT.x, MOTH_ORBIT.y)
		flies.append({"quad": node, "mat": mat, "at": Vector3(cos(a), randf_range(-0.2, 0.5), sin(a)) * orbit,
			"v": Vector3.ZERO, "turn": randf() * MOTH_TURN.y, "wish": Vector3.ZERO, "orbit": orbit,
			"side": 1.0 if randf() < 0.5 else -1.0, "beat": randf_range(MOTH_BEAT_MIN, MOTH_BEAT_MAX),
			"wing": randf(), "spread": true})
	_moth_flies.append(flies)
	return holder


## Moves the moths of one holder by `delta`: each flies on a push that changes at random
## moments (a sudden turn, now a dart at the light), pulled to its own distance from the light
## and round it, and a bit up and down; it never holds a straight line for long.
func _fly_moths(flies: Array, delta: float) -> void:
	for f: Dictionary in flies:
		var at: Vector3 = f.at
		var v: Vector3 = f.v
		f.turn = float(f.turn) - delta
		if f.turn <= 0.0:
			f.turn = randf_range(MOTH_TURN.x, MOTH_TURN.y)
			var dart := randf() < 0.2
			var way := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)).normalized()
			if dart:
				# At the light, or hard off it.
				way = (-at.normalized() if randf() < 0.6 else at.normalized()) + way * 0.4
			f.wish = way * (randf_range(6.0, 12.0) if dart else randf_range(2.0, 6.0))
			if randf() < 0.25:
				f.side = -float(f.side)
				f.orbit = randf_range(MOTH_ORBIT.x, MOTH_ORBIT.y)
		var flat := Vector3(at.x, 0.0, at.z)
		var dist := flat.length()
		var out := flat / maxf(dist, 0.001)
		var acc: Vector3 = f.wish
		acc -= out * (dist - float(f.orbit)) * 5.0
		acc += Vector3(-out.z, 0.0, out.x) * MOTH_SWIRL * float(f.side)
		acc.y -= (at.y - 0.2) * 4.0
		v += acc * delta
		v *= exp(-1.4 * delta)
		if v.length() > MOTH_SPEED:
			v = v.normalized() * MOTH_SPEED
		at += v * delta
		f.at = at
		f.v = v
		# The wings beat at the moth's own pace, faster after a dart.
		f.wing = float(f.wing) + delta * float(f.beat) * (1.0 + v.length() * 0.3)
		var spread := fmod(float(f.wing), 1.0) < 0.5
		if spread != bool(f.spread):
			f.spread = spread
			(f.mat as ShaderMaterial).set_shader_parameter("shape", _moth_wings[0 if spread else 1])


## Moths circle the MOTH_SPOTS lights nearest the screen-plane point `view` (burning fires
## under the sky, flames of lights set down, the torches in the player's hands) on warm calm
## summer nights (`on`: the effects on, the weather calm), by `sky` (Sky) and `clock` (Clock).
func step_moths(delta: float, view: Vector2, sky, clock, on: bool) -> void:
	if moths.is_empty():
		for i in MOTH_SPOTS:
			# Two moths round a light, three round every other one.
			moths.append(_moth_holder(3 if i % 2 == 0 else 2))
			_moth_follow.append(null)
	for i in moths.size():
		var m := moths[i]
		if not m.visible:
			continue
		var flame = _moth_follow[i]
		if flame != null and is_instance_valid(flame):
			m.position = (flame as Node3D).position
		_fly_moths(_moth_flies[i], delta)
		for f: Dictionary in _moth_flies[i]:
			(f.quad as Node3D).position = f.at
	_moth_look -= delta
	if _moth_look > 0.0:
		return
	_moth_look = MOTH_LOOK
	var spots: Array = []
	if on and clock.season == 1 and sky.daylight < MOTH_DARK \
			and Warmth.air(world, clock, PixelView.world_at(view, 0.0)) >= MOTH_AIR:
		spots = _moth_spots(view)
	for i in moths.size():
		var m := moths[i]
		var burns := i < spots.size()
		if burns:
			var spot: Array = spots[i]
			m.position = spot[0]
			_moth_follow[i] = spot[1]
		else:
			_moth_follow[i] = null
		if m.visible != burns:
			m.visible = burns


## Whether the light standing at `at` is one of those that draw moths (not every one does).
static func moths_like(at: Vector3) -> bool:
	var c := at.floor()
	return posmod(hash(Vector3i(c)), MOTH_SHARE) == 0


## The lights moths may circle, nearest the screen-plane point `view` first, at most
## MOTH_SPOTS within MOTH_REACH: [world point, the torch flame to follow or null] each.
func _moth_spots(view: Vector2) -> Array:
	var found: Array = []
	for f: Dictionary in fires:
		# A hearth's fire (a fireplace, a furnace) has no "smoke": its flames stay inside.
		if f.has("smoke") and not roofed(f.at) and moths_like(f.at):
			found.append([f.at + Vector3(0.0, MOTH_OVER_FIRE, 0.0), null])
	for rec: Dictionary in lamps:
		if (rec.flame as CPUParticles3D).emitting and moths_like(rec.at):
			found.append([rec.at, null])
	for flame in torch_flames:
		# A torch in a hand moves: it has moths or not by the flame itself.
		if flame.emitting and flame.get_instance_id() % MOTH_SHARE == 0:
			found.append([flame.position, flame])
	var reach2 := MOTH_REACH * MOTH_REACH
	var near: Array = []
	for s: Array in found:
		var d := PixelView.screen_plane(s[0]).distance_squared_to(view)
		if d < reach2:
			near.append([d, s])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	for i in mini(near.size(), MOTH_SPOTS):
		out.append(near[i][1])
	return out


## A picture of pixels from `rows` of letters (o: a white pixel, else clear), for a
## particle's `shape`.
static func _pixels(rows: Array, color := Color(1, 1, 1, 1)) -> ImageTexture:
	var img := Image.create_empty((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "o":
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)
