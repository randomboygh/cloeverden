extends Node3D
## Small effects on the water (the user's pick, 2026-11-15): rings spreading where a fish
## jumps, a thing shot or thrown lands, one wades or swims; a splash where a body comes
## into the water from a fall or a jump; steam rising off open water on cold mornings
## and in frost; fires, torches and lamps glittering on the water in a path towards the
## viewer (water.gdshader `fire_glints`); and the people and the beasts by the water
## mirrored in it (sprite_mirror.gdshader), and on the beach in the sea's surf and the wet
## sand it leaves, and in the puddles after rain; and the way the wind's ripples and waves
## run (water.gdshader `waves`, wind_waves; how rough they are is Sky.wave_rough); and in
## autumn the fallen leaves floating on it, carried by the rivers (WaterLeaves); and the bubbles,
## glints and rings of a spring's pool (SpringEffects), and those over a sunken boat (WreckBubbles); and the splashes and wakes of the fish (FishSplashes). Held
## by Effects (`water`), stepped by Sky.
## The setting «Вода» (Settings `water_fx`): 0 none, 1 all but the mirroring, 2 all; each
## can be hidden on its own in «Что рисуется» (parts). Cheap: rings and splashes come
## from a small pool of emitters used in turn, the steam is one emitter whose spots are
## picked again only when the view has moved, the glints are a few lines of the water's
## shader, and at most MIRRORS figures are mirrored.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const MirrorShader := preload("res://shaders/sprite_mirror.gdshader")
const Grass := preload("res://src/shared/world/grass.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")
const WaterLeaves := preload("res://src/client/view/effects/water_leaves.gd")
const SpringEffects := preload("res://src/client/view/effects/spring_effects.gd")
const WreckBubbles := preload("res://src/client/view/effects/wreck_bubbles.gd")
const FishSplashes := preload("res://src/client/view/effects/fish_splashes.gd")
const CastNet := preload("res://src/client/view/models/cast_net.gd")
const FishingFloat := preload("res://src/client/view/models/fishing_float.gd")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## Rings and splashes at once (emitters used in turn): enough for a boat's two oars a
## stroke and the bodies round them.
const RINGS := 10
## The splashes (splash): RING rings only (one wading, swimming); DROPS a few drops
## besides (an oar's blade going in); BIG drops thrown up (a fish, a thing landing, a
## fall); DEEP a jump into deep water, the drops more, higher and wider; SIDE drops
## thrown out low to the sides (landing in shallow water or a puddle after rain).
enum {RING, DROPS, BIG, DEEP, SIDE}
## Each splash's [slowest and fastest throw (world units a second), spread (degrees),
## how long they fly (seconds)], by kind (RING none).
const SPLASHES := {
	DROPS: [0.6, 1.0, 30.0, 0.4],
	BIG: [1.0, 2.0, 35.0, 0.55],
	DEEP: [1.8, 3.0, 28.0, 0.8],
	SIDE: [1.1, 1.7, 80.0, 0.45],
}
## How many drops a splash throws: DROPS few, the others many.
const SMALL_DROPS := 7
const SPLASH_DROPS := 20
## How far from the middle of the view (screen-plane units) a fish may jump, and the
## seconds between two jumps.
const FISH_REACH := 12.0
const FISH_GAP := Vector2(3.0, 10.0)
## Only a fish no deeper than this under the surface (world units) jumps.
const FISH_JUMP_DEPTH := 0.4
## How far from the view's middle (world units) a fish's leap still splashes.
const SPLASH_REACH := 30.0
## The feet of a bird no higher than this over the water (its middle, world units) are in it.
const FEET_LOW := 0.55
## One touch in so many is heard: a flock running over the water makes dozens.
const FEET_HEARD := 3
## Splashes round the rim of a cast net as it falls.
const NET_SPLASHES := 9
## Seconds from the strike of a leister to the fish out of the water.
const LIFTED := 0.12
## World units walked in shallow water from one ring to the next, seconds between two
## rings of one swimming.
const WADE_STEP := 0.9
const SWIM_RING := 1.1
## The glowing wake: a point of it every WAKE_STEP units swum, at most WAKE_POINTS, each
## fading out over WAKE_LIFE seconds.
const WAKE_STEP := 0.4
const WAKE_POINTS := 8
const WAKE_LIFE := 2.2
## The wakes of this many vessels at once (water.gdshader `boat_wake`, WAKE_POINTS each).
const BOAT_WAKES := 2
## Falling this fast (world units a second) into the water splashes, or onto the bed of
## shallow water or a puddle; water deeper than SPLASH_DEEP (world units) takes the
## bigger splash of a jump into deep water.
const SPLASH_FALL := 3.0
const SPLASH_DEEP := 0.6
## The points round the feet (world units) any of which in a puddle splashes it.
const PUDDLE_FEET: Array[Vector2] = [Vector2.ZERO, Vector2(0.12, 0.0), Vector2(-0.12, 0.0), Vector2(0.0, 0.12), Vector2(0.0, -0.12)]
## The steam: emitter spots looked for again when the view moved this far, from this many
## columns; it rises at this many degrees and below in full, none over STEAM_MILD.
const STEAM_MOVE := 4.0
const STEAM_TRIES := 90
const STEAM_COLD := 2.0
const STEAM_MILD := 9.0
## In a frost the open water smokes (2д.5): from FROST_STEAM degrees the steam lies on the
## water in wisps drifting downwind (water.gdshader steam_haze) and rises off it in
## puffs (`wisps`), thicker down to FROST_FULL; by day, past the morning, DAY_SHARE of it.
## The polynyas and holes of icy water smoke too: their spots are looked for again every
## ICE_LOOK seconds while there is ice, the holes near the view (HOLE_SPOTS each) first.
const FROST_STEAM := -3.0
const FROST_FULL := -20.0
const DAY_SHARE := 0.6
const ICE_LOOK := 3.0
const HOLE_SPOTS := 4
const HOLE_REACH := 14.0
## The spots the puffs rise from (the first of the steam's).
const WISP_SPOTS := 8
## How far from the view the puffs' spots may be, world units across and up the screen.
const WISP_BOX := Vector2(9.0, 6.0)
## The lights that glitter on the water at once, how far from the view they may be, and the
## colour a common flame does it in, between its heart's and its tips' (Effects.FLAME_RAMP).
const GLINTS := 4
const GLINT_REACH := 16.0
const FLAME_GLINT := Color(1.0, 0.62, 0.28)
## Figures mirrored at once, the nearest the view within MIRROR_REACH; a figure is
## mirrored while there is open water within MIRROR_LOOK cells round its feet, it stands
## on the sand the sea's surf runs up (the sea within SURF_LOOK cells), or puddles stand.
const MIRRORS := 8
const MIRROR_REACH := 14.0
const MIRROR_LOOK := 3
## How far over the feet the water may come (a swimmer's feet hang under it) and how
## far under them it may lie (one standing up the bank), world units.
const MIRROR_DEEP := 1.6
const MIRROR_HIGH := 1.2
## How far from the sea's water a figure on the sand level with it may stand to be
## mirrored in the surf, in cells (WaterMesher.SWASH_REACH and the shortest figure's
## reflection beyond it).
const SURF_LOOK := 7

## Seconds between two looks at the steam and the glints (every frame while a torch is
## carried, see _torch_lit).
const SLOW_LOOK := 0.2
## The waves run one of 8 ways; they turn to the wind's way once it is this far off (in
## radians, past halfway to the next way, so a wind between two does not flip them), over
## WAVE_TURN seconds.
const WAVE_OFF := deg_to_rad(30.0)
const WAVE_TURN := 3.0
## A wind weaker than this (Sky.wind_now's length) turns no waves.
const WAVE_LULL := 0.2

## The parts as «Что рисуется» names them (RenderToggles).
const RINGS_PART := "effects: rings and splashes"
const STEAM_PART := "effects: steam over water"
const GLINTS_PART := "effects: lights glittering on water"
const MIRRORS_PART := "effects: reflections in water"
const WAVES_PART := "effects: waves on water"
const BOAT_WAKES_PART := "effects: waves behind boats"
const LEAVES_PART := "effects: leaves on water"
const SPRINGS_PART := "effects: springs bubbling"
const WRECKS_PART := "effects: bubbles over sunken boats"
var hidden := {}

var game
var fx
## The setting «Вода»: 0 none, 1 all but the mirroring, 2 all.
var level := 2
var _rings: Array[CPUParticles3D] = []
var _splashes: Array[CPUParticles3D] = []
var _small: Array[CPUParticles3D] = []
var _ring_next := 0
var _fish_in := 2.0
## Each one watched (by key): {"was": [in water, swimming], "fall": the speed it fell,
## "walked": world units walked in water since its last ring, "last": where it was}.
var _bodies := {}
## How brightly the plankton glows at the swimmer, 0..1, by their speed, smoothed, and
## the points of the way they swam, newest first (see _wake).
var _wake_k := 0.0
var _trail: Array[Vector4] = []
var _trail_sent := false
var steam: CPUParticles3D
## The puffs of a frost's steam rising off open water (see FROST_STEAM).
var wisps: CPUParticles3D
## Seconds to the next look at the icy water's spots.
var _ice_look := 0.0
## The fallen leaves floating on the water in autumn (WaterLeaves).
var leaves: MultiMeshInstance3D
## The bubbles, glints and rings over the springs near the player (SpringEffects).
var springs: Node3D
## The bubbles over a sunken boat near the player (WreckBubbles).
var wrecks: Node3D
## The splashes of the fish (FishSplashes).
var fish: MultiMeshInstance3D
var _steam_home := Vector2.INF
## Each figure mirrored: its sprite -> its mirror (MeshInstance3D).
var _mirrors := {}
## Each mirror: the sprite's material its picture was last taken from.
var _from := {}
var _look := 0.0
## How much water stands in puddles after rain (Clock.puddles, none in winter).
var _puddles := 0.0
## How far ice has grown over the puddles (Sky.puddle_ice), and how deep into a puddle
## it reaches when it has grown all over (common.gdshaderinc's PUDDLE_ICE_REACH).
var _puddle_ice := 0.0
const PUDDLE_ICE_REACH := 0.3
var _slow := 0.0
var _set := {}
## The waves' way now and the one before (0..7, 0 east, 2 south), and how far they have
## turned from the one to the other (0..1; -1 before the first look).
var _wave_way := 0
var _wave_was := 0
var _wave_turn := -1.0


func _init(g, effects) -> void:
	game = g
	fx = effects


func _ready() -> void:
	if game.creatures != null:
		game.creatures.splashed.connect(_on_fish)
		game.creatures.touched.connect(_on_feet)
	steam = fx._emitter(48, 4.5, Vector2(2.0 * PX, 2.0 * PX), 1.0)
	fx.remove_child(steam)
	add_child(steam)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	steam.direction = Vector3.UP
	steam.spread = 20.0
	steam.initial_velocity_min = 0.08
	steam.initial_velocity_max = 0.18
	steam.gravity = Vector3(0.0, 0.02, 0.0)
	steam.scale_amount_min = 1.0
	steam.scale_amount_max = 2.0
	steam.scale_amount_curve = fx._curve([0.5, 1.0])
	(steam.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	wisps = fx._emitter(120, 5.0, Vector2(PX, PX), 1.0)
	fx.remove_child(wisps)
	add_child(wisps)
	wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	wisps.direction = Vector3.UP
	wisps.spread = 4.0
	wisps.initial_velocity_min = 0.12
	wisps.initial_velocity_max = 0.2
	wisps.damping_min = 0.02
	wisps.damping_max = 0.05
	wisps.scale_amount_min = 2.0
	wisps.scale_amount_max = 4.0
	wisps.scale_amount_curve = fx._curve([0.6, 1.0, 1.4])
	(wisps.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	leaves = WaterLeaves.new(game, self)
	add_child(leaves)
	springs = SpringEffects.new(game, self)
	add_child(springs)
	wrecks = WreckBubbles.new(game, self)
	add_child(wrecks)
	fish = FishSplashes.new(game, self)
	add_child(fish)


## The parts of the picture this draws, for «Что рисуется»: [name, Callable(hide)].
func parts() -> Array:
	var out := []
	for name: String in [RINGS_PART, STEAM_PART, GLINTS_PART, MIRRORS_PART, WAVES_PART, BOAT_WAKES_PART, LEAVES_PART, SPRINGS_PART, WRECKS_PART]:
		out.append([name, func(hide: bool) -> void:
			if hide:
				hidden[name] = true
			else:
				hidden.erase(name)])
	return out


func _on(part: String) -> bool:
	return level > 0 and game.player != null and not hidden.has(part) and (part != MIRRORS_PART or level >= 2)


## Steps the effects by `delta` seconds (`sky` Sky, `clock` Clock).
func update(delta: float, sky, clock, indoor: bool) -> void:
	_puddles = 0.0 if clock == null or clock.season == Clock.WINTER or clock.snow > 0.0 else clock.puddles
	_puddle_ice = sky.puddle_ice if sky != null else 0.0
	_watch_bodies(delta)
	_fish(delta)
	# The steam and the glints change slowly: looked at a few times a second.
	_slow -= delta
	if _slow <= 0.0:
		_slow = SLOW_LOOK
		_steam(clock, indoor)
		_glints(sky)
	elif _torch_lit() or not _lanterns().is_empty():
		# A torch carried and a sky lantern move every frame: their glint on the water keeps up with them.
		_glints(sky)
	_waves(delta, sky)
	_mirror(delta)
	leaves.step(delta, _on(LEAVES_PART) and not indoor, clock, sky, _light())
	springs.step(delta, _on(SPRINGS_PART) and not indoor)
	wrecks.step(delta, _on(WRECKS_PART) and not indoor)
	fish.step(delta, _on(RINGS_PART), _light())


## Which way the wind's waves run on the water (water.gdshader `waves`): the nearest of 8
## ways to the wind's, turned to over WAVE_TURN seconds, dithered.
func _waves(delta: float, sky) -> void:
	var mat: ShaderMaterial = game.water_mat
	if mat == null:
		return
	var w: Vector2 = sky.wind_now
	# A lull between the gusts of a calm turns the wind round for a moment (Sky._update_wind): the waves keep their way.
	if w.length() > WAVE_LULL:
		var a := w.angle()
		var way := posmod(roundi(a / (PI / 4.0)), 8)
		if _wave_turn < 0.0:
			_wave_way = way
			_wave_was = way
			_wave_turn = 1.0
		elif way != _wave_way and _wave_turn >= 1.0 and absf(angle_difference(a, _wave_way * PI / 4.0)) > WAVE_OFF:
			_wave_was = _wave_way
			_wave_way = way
			_wave_turn = 0.0
	var turn := 1.0
	if _wave_turn >= 0.0:
		_wave_turn = minf(1.0, _wave_turn + delta / WAVE_TURN)
		turn = snappedf(_wave_turn, 0.05)
	var v := Vector4(_wave_was, _wave_way, turn, 1.0 if _on(WAVES_PART) else 0.0)
	if _set.get("waves") != v:
		_set["waves"] = v
		mat.set_shader_parameter("waves", v)


## The top of the open water of column (x, z) of cells at or under level `y` + 2, world
## units; -INF when there is none.
func water_top(x: int, z: int, y := 1 << 20) -> float:
	var w = game.world
	if w == null or w.frozen_at(x, z):
		return -INF
	var bits: int = w.water_col(x, z)
	if y < (1 << 20):
		bits &= (1 << mini(y + 3, 62)) - 1
	if bits == 0:
		return -INF
	var top: int = w.top_level(bits)
	if w.get_cell(x, top + 1, z) != Mat.AIR:
		return -INF
	return (top + w.water_top(top)) * CELL


## Rings spreading from world point `at` on the water's surface (its height is found),
## `big` with a splash of drops thrown up (a fall, a jump of a fish, a thing landing).
## Nothing where there is no open water.
func ring(at: Vector3, big := false) -> void:
	splash(at, BIG if big else RING)


## A splash of kind `kind` (RING, DROPS, BIG, DEEP, SIDE) at world point `at` on the
## water's surface, its height found; or on a puddle whose top is `top` (world units).
## Nothing where there is no open water and no `top`.
func splash(at: Vector3, kind: int, top := -INF) -> void:
	if not _on(RINGS_PART):
		return
	if top == -INF:
		top = water_top(floori(at.x / CELL), floori(at.z / CELL), floori(at.y / CELL))
	if top == -INF:
		return
	if _rings.size() < RINGS:
		var r: CPUParticles3D = fx._emitter(24, 1.2, Vector2(PX, PX), 1.0)
		fx.remove_child(r)
		add_child(r)
		r.one_shot = true
		r.explosiveness = 1.0
		r.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
		r.direction = Vector3(1.0, 0.0, 0.0)
		r.spread = 180.0
		r.flatness = 1.0
		r.gravity = Vector3.ZERO
		r.damping_min = 0.5
		r.damping_max = 0.5
		r.color_ramp = fx._ramp(FishSplashes.RING_FADE)
		(r.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
		_rings.append(r)
		_splashes.append(_drops_emitter(SPLASH_DROPS))
		_small.append(_drops_emitter(SMALL_DROPS))
	var r := _rings[_ring_next]
	var s := _small[_ring_next] if kind == DROPS else _splashes[_ring_next]
	_ring_next = (_ring_next + 1) % RINGS
	var light := _light()
	var surface := Vector3(at.x, top + 0.02, at.z)
	r.initial_velocity_min = 0.75 if kind == BIG or kind == DEEP else (0.6 if kind == SIDE else 0.45)
	r.initial_velocity_max = r.initial_velocity_min
	(r.mesh as QuadMesh).material.set_shader_parameter("light", light)
	r.position = surface
	r.restart()
	if SPLASHES.has(kind):
		var k: Array = SPLASHES[kind]
		s.initial_velocity_min = k[0]
		s.initial_velocity_max = k[1]
		s.spread = k[2]
		s.lifetime = k[3]
		# Thrown to the sides: from a little ring round the feet, none straight up.
		s.emission_sphere_radius = 0.18 if kind == SIDE else (0.14 if kind == DEEP else 0.08)
		s.flatness = 0.0
		(s.mesh as QuadMesh).material.set_shader_parameter("light", light)
		s.position = surface
		s.restart()


## Whether a puddle after rain stands under feet at world point `at`: the patches
## world.gdshader draws (its noise, a little deeper in the low cells), on open level
## ground that keeps water (the roof map's NO_PUDDLE), looked at round the feet.
func puddle_at(at: Vector3) -> bool:
	if _puddles <= 0.0 or game.world == null:
		return false
	var c := Vector3i((at / CELL).floor())
	var land := _land_top(c.x, c.z, c.y)
	if land == -INF or absf(land - at.y) > 0.3 or game.world.roof_level(c.x, c.z) > c.y:
		return false
	var roof = game.roof
	if roof != null and roof.image != null \
			and roundi(roof.image.get_pixel(c.x & RoofMap.MASK, c.z & RoofMap.MASK).g * 255.0) & RoofMap.NO_PUDDLE != 0:
		return false
	var around := 0.0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var t := _land_top(c.x + d.x, c.z + d.y, c.y + 1)
		around += (t if t != -INF else land) * 0.25
	var low := clampf((around - land) / CELL, 0.0, 1.0) * 0.1
	var edge := 1.0 - 0.24 * sqrt(_puddles)
	# Not where a frosty night's ice covers it (world.gdshader's PUDDLE_ICE_REACH).
	var ice := _puddle_ice * PUDDLE_ICE_REACH
	for off: Vector2 in PUDDLE_FEET:
		var n := Grass.ground_patch((Vector2(at.x, at.z) + off) * 2.2, 17.0) + low
		if n > edge and n - edge >= ice:
			return true
	return false


## An emitter of `amount` drops thrown up from the water (splash).
func _drops_emitter(amount: int) -> CPUParticles3D:
	var s: CPUParticles3D = fx._emitter(amount, 0.55, Vector2(PX, PX), 1.0)
	fx.remove_child(s)
	add_child(s)
	s.one_shot = true
	s.explosiveness = 0.9
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.08
	s.direction = Vector3.UP
	s.gravity = Vector3(0.0, -9.0, 0.0)
	s.color_ramp = fx._ramp(FishSplashes.DROP_FADE)
	(s.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
	return s


func _light() -> float:
	return maxf(_sky(), 0.25)


## How lit the open sky is, a flash of lightning too: 0 a night with no moon .. 1 the day.
func _sky() -> float:
	var sky = game.sky
	return 1.0 if sky == null else clampf(maxf(sky.sky_light, sky.flash), 0.0, 1.0)


## The float of the line figure `fig` has in the water: lit as the water's own rings are, a ring round it as it bobs at a
## bite and a splash as it is pulled under (FishingFloat.made).
func _watch_float(fig) -> void:
	var bob = fig.fishing_line.bob
	bob.light = _light()
	fig.fishing_line.light = _sky()
	if bob.made == FishingFloat.PLUNGE:
		fish.add(FishSplashes.DIP, fig.line_at)
	elif bob.made == FishingFloat.RING:
		splash(fig.line_at, RING)
	bob.made = FishingFloat.NONE


## The cast net figure `fig` has out: lit as a line is, splashes round its rim as it falls, by it at each pull and as it leaves the
## water (CastNet.made).
func _watch_net(fig) -> void:
	var net = fig.cast_net
	net.light = _sky()
	var made: int = net.made
	net.made = CastNet.NONE
	if made == CastNet.FELL:
		for k in NET_SPLASHES:
			fish_splash(FishSplashes.DIP, fig.line_at + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / NET_SPLASHES) * fig.net_look.radius)
	elif made != CastNet.NONE:
		fish_splash(FishSplashes.LEAP if made == CastNet.LIFTED else FishSplashes.DIP, net.middle)
	if made != CastNet.NONE and game.sound != null:
		game.sound.play("splash" if made != CastNet.PULLED else "step_water", net.middle, 0.35, 1.2)


## The player and the other players: a splash where one falls or jumps into the water,
## rings as one wades or swims, those their floats make.
func _watch_bodies(delta: float) -> void:
	var figures := [["me", game.player]]
	if game.others != null:
		for id in game.others.people:
			figures.append([id, game.others.people[id].figure])
	var seen := {}
	for f: Array in figures:
		var fig = f[1]
		if fig == null or not is_instance_valid(fig) or fig.body == null:
			continue
		var key = f[0]
		seen[key] = true
		if fig.fishing_line.visible:
			_watch_float(fig)
		if fig.net_away():
			_watch_net(fig)
		var b = fig.body
		var at: Vector3 = fig.position
		var st: Dictionary = _bodies[key] if _bodies.has(key) else {"was": false, "walked": 0.0, "last": at, "fall": 0.0}
		var wet: bool = b.water_depth > 0.0 or b.swimming
		var deep: bool = b.swimming or b.water_depth > SPLASH_DEEP
		var fall: float = (st.last.y - at.y) / maxf(delta, 0.001)
		if fig == game.player:
			# The player's own body knows how fast it falls (others are only seen moving).
			fall = -b.velocity_y
		if deep and not st.was and maxf(fall, st.fall) > SPLASH_FALL:
			splash(at + Vector3(0.0, 0.5, 0.0), DEEP)
		elif not deep and st.fall > SPLASH_FALL and fall < 0.5:
			# Landed from a jump or a fall: in shallow water, or in a puddle after rain.
			if wet:
				splash(at + Vector3(0.0, 0.5, 0.0), SIDE)
			elif puddle_at(at):
				splash(at, SIDE, at.y)
		# A diver going under or coming up breaks the surface; between the two nothing of theirs is on it.
		var down: bool = fig.dived()
		if down != st.get("down", false):
			st.down = down
			splash(Vector3(at.x, b.water_level * CELL - 0.25, at.z), DROPS)
		if wet and not down:
			st.walked += Vector2(at.x - st.last.x, at.z - st.last.z).length()
			if st.walked > (WADE_STEP if not b.swimming else SWIM_RING * 0.8):
				st.walked = 0.0
				ring(at + Vector3(0.0, 0.5, 0.0))
		if fig == game.player:
			_wake(at, Vector2(at.x - st.last.x, at.z - st.last.z), delta, wet and not down)
		st.was = wet
		st.fall = fall
		st.last = at
		_bodies[key] = st
	if _bodies.size() > seen.size():
		for key in _bodies.keys():
			if not seen.has(key):
				_bodies.erase(key)


## The waves spreading behind the vessels going (Boats): for each of at most BOAT_WAKES,
## the points of the way its bow went, newest (the bow now) first, [x, z, how strong,
## the water's height] (water.gdshader `boat_wake`). An empty `list` clears them.
func boat_wakes(list: Array) -> void:
	var mat: ShaderMaterial = game.water_mat
	if mat == null:
		return
	if not _on(BOAT_WAKES_PART):
		list = []
	if list.is_empty() and _set.get("boat_wake", false) == false:
		return
	_set["boat_wake"] = not list.is_empty()
	var points := PackedVector4Array()
	for i in BOAT_WAKES:
		var trail: Array = list[i] if i < list.size() else []
		for k in WAKE_POINTS:
			points.append(trail[k] if k < trail.size() else Vector4(0.0, 0.0, 0.0, -1000.0))
	mat.set_shader_parameter("boat_wake", points)


## The glowing plankton's wake along the way the player swam (water.gdshader
## wake_trail): a point left every WAKE_STEP units moved in the water, each fading out
## over WAKE_LIFE seconds; how bright at the swimmer by how fast they go, eased.
func _wake(at: Vector3, moved: Vector2, delta: float, wet: bool) -> void:
	var speed := moved.length() / maxf(delta, 0.001)
	var want := clampf(speed / 2.0, 0.0, 1.0) if wet else 0.0
	_wake_k = move_toward(_wake_k, want, delta * 2.0)
	for i in range(_trail.size() - 1, -1, -1):
		var p: Vector4 = _trail[i]
		p.z -= delta / WAKE_LIFE
		if p.z <= 0.0:
			_trail.remove_at(i)
		else:
			_trail[i] = p
	var water_y := at.y + 0.25
	if wet and _wake_k > 0.05:
		if _trail.is_empty() or Vector2(_trail[0].x, _trail[0].y).distance_to(Vector2(at.x, at.z)) >= WAKE_STEP:
			_trail.insert(0, Vector4(at.x, at.z, _wake_k, water_y))
			if _trail.size() > WAKE_POINTS:
				_trail.resize(WAKE_POINTS)
	if _trail.is_empty() and not _trail_sent and _wake_k <= 0.0 and _set.get("wake_now", 0.0) == 0.0:
		return
	_trail_sent = not _trail.is_empty()
	var points := PackedVector4Array(_trail)
	while points.size() < WAKE_POINTS:
		points.append(Vector4(0.0, 0.0, 0.0, -1000.0))
	game.water_mat.set_shader_parameter("wake_trail", points)
	var now := snappedf(_wake_k, 0.05)
	if _set.get("wake_now", 0.0) != now:
		_set["wake_now"] = now
		game.water_mat.set_shader_parameter("wake_now", now)


## Now and then a fish near the view jumps: a splash over it. (The salmon on their run leap for all to see, _on_fish.)
func _fish(delta: float) -> void:
	_fish_in -= delta
	if _fish_in > 0.0:
		return
	_fish_in = randf_range(FISH_GAP.x, FISH_GAP.y)
	var creatures = game.creatures
	if creatures == null or creatures.wildlife == null or game.view == null:
		return
	var view: Vector2 = game.view.cam_target
	var near := []
	for a in creatures.wildlife.animals:
		if not AiRules.SPECIES.get(a.kind, {}).get("swims", false):
			continue
		# Only one swimming near the surface jumps out (Creatures.depth_of; a duck or a
		# frog is not a fish and swims on it).
		var depth: float = creatures.depth_of(a)
		if depth > FISH_JUMP_DEPTH or creatures.leaps(a):
			continue
		if PixelView.screen_plane(a.pos).distance_to(view) < FISH_REACH:
			near.append(a)
	if not near.is_empty():
		var a = near.pick_random()
		fish_splash(FishSplashes.DIP, a.pos + Vector3(0.0, maxf(creatures.depth_of(a), 0.0), 0.0))


## A splash of the fish (FishSplashes, its kinds) at world point `at` in `delay` seconds.
func fish_splash(kind: int, at: Vector3, delay := 0.0) -> void:
	if _on(RINGS_PART):
		fish.add(kind, at, delay)


## A leister comes down on the water at world point `at` in `delay` seconds (WorldActions.thrust): a splash, and another as a
## fish struck (`caught`) is lifted out of it.
func thrust(at: Vector3, delay: float, caught := false) -> void:
	fish_splash(FishSplashes.DIP, at, delay)
	if caught:
		fish_splash(FishSplashes.LEAP, at, delay + LIFTED)


## A fish leaps out of the water at `at` or falls back `down` into it (Creatures.splashed): the water thrown up as it breaks
## the surface, a splash and its sound where it falls.
func _on_fish(at: Vector3, down: bool) -> void:
	if game.view == null or PixelView.screen_plane(at).distance_to(game.view.cam_target) > SPLASH_REACH:
		return
	fish_splash(FishSplashes.PLUNGE if down else FishSplashes.LEAP, at)
	if down and game.sound != null:
		game.sound.play("splash", at, 0.45, 1.5)


## A bird of a flock touches the water at `at` with its feet, or comes down on it with all of itself (`down`,
## Creatures.touched): drops at each touch, a splash and its sound as it sits down. Nothing over land.
func _on_feet(at: Vector3, down: bool) -> void:
	if game.view == null or PixelView.screen_plane(at).distance_to(game.view.cam_target) > SPLASH_REACH:
		return
	var top := water_top(floori(at.x / CELL), floori(at.z / CELL), floori(at.y / CELL))
	if top == -INF or at.y - top > FEET_LOW:
		return
	fish_splash(FishSplashes.PLUNGE if down else FishSplashes.LEAP, Vector3(at.x, top, at.z))
	if game.sound != null and (down or randi() % FEET_HEARD == 0):
		game.sound.play("splash" if down else "step_water", at, 0.4 if down else 0.3, 1.2)


## Steam rising thinly off the open water near the view on cold mornings and in a frost
## (`steam`), and in a frost lying on it in drifting wisps and rising in puffs (`wisps`),
## over the polynyas and the holes of icy water too.
func _steam(clock, indoor: bool) -> void:
	var k := 0.0
	var frost := 0.0
	if _on(STEAM_PART) and not indoor:
		var air := Warmth.air(game.world, clock, game.player.position)
		k = clampf((STEAM_MILD - air) / (STEAM_MILD - STEAM_COLD), 0.0, 1.0)
		frost = steam_strength(air)
		var since: float = fposmod(clock.time_of_day - clock.sunrise() / 24.0 + 0.04, 1.0)
		if since > 0.16:
			k *= 0.5
			frost *= DAY_SHARE
	var view: Vector2 = game.view.cam_target
	_ice_look -= SLOW_LOOK
	var icy: bool = game.world.icy()
	var stale := _steam_home.distance_to(view) >= STEAM_MOVE or steam.emission_points.is_empty() \
		or icy and _ice_look <= 0.0
	if k > 0.05 and stale:
		_ice_look = ICE_LOOK
		_place_steam(view, game.player.position.y)
	var on := k > 0.05 and not steam.emission_points.is_empty()
	var light := _light()
	if on:
		var a := 0.5 * k
		var c := Color(0.92, 0.95, 1.0)
		var key := snappedf(a, 0.02)
		if _set.get("steam") != key:
			_set["steam"] = key
			steam.color_ramp = fx._ramp([Color(c, 0.0), Color(c, key), Color(c, key * 0.7), Color(c, 0.0)])
		(steam.mesh as QuadMesh).material.set_shader_parameter("light", light)
		var dir: Vector2 = clock.wind_dir()
		steam.gravity = Vector3(dir.x * 0.05, 0.02, dir.y * 0.05)
		var drift := 0.04 + 0.12 * minf(clock.storm_wind, 1.0)
		wisps.gravity = Vector3(dir.x * drift, 0.0, dir.y * drift)
	if steam.emitting != on:
		steam.emitting = on
	var puffs := on and frost > 0.05
	if puffs:
		var key := snappedf(0.25 * frost + 0.15, 0.02)
		if _set.get("wisps") != key:
			_set["wisps"] = key
			var c := Color(0.93, 0.95, 0.99)
			wisps.color_ramp = fx._ramp([Color(c, 0.0), Color(c, key), Color(c, key * 0.6), Color(c, 0.0)])
		(wisps.mesh as QuadMesh).material.set_shader_parameter("light", light)
	if wisps.emitting != puffs:
		wisps.emitting = puffs
	var haze := snappedf(frost if on else 0.0, 0.02)
	if game.water_mat != null and _set.get("haze") != haze:
		_set["haze"] = haze
		game.water_mat.set_shader_parameter("steam_haze", haze)


## How thick a frost's steam over open water is in air of `air` degrees, 0..1.
static func steam_strength(air: float) -> float:
	return clampf((FROST_STEAM - air) / (FROST_STEAM - FROST_FULL), 0.0, 1.0)


## Picks the steam's spots: on open water round the screen-plane point `view`, and over
## the open holes in the ice near it.
func _place_steam(view: Vector2, ground: float) -> void:
	_steam_home = view
	var at := PixelView.world_at(view, ground)
	steam.position = at
	wisps.position = at
	var spots := PackedVector3Array()
	var w = game.world
	for col: Vector2i in w.ice_holes:
		if spots.size() >= STEAM_TRIES or w.ice_holes[col] < 0.0:
			continue
		var mid := Vector2(col.x + 0.5, col.y + 0.5) * CELL
		if mid.distance_to(Vector2(at.x, at.z)) > HOLE_REACH:
			continue
		var top := water_top(col.x, col.y)
		if top == -INF:
			continue
		for i in HOLE_SPOTS:
			spots.append(Vector3((col.x + randf_range(0.2, 0.8)) * CELL, top + 0.05, (col.y + randf_range(0.2, 0.8)) * CELL) - at)
	# While the water freezes the open water left is small: more tries find it.
	var tries := STEAM_TRIES * (3 if w.icy() else 1)
	for i in tries:
		var x := floori((at.x + randf_range(-16.0, 16.0)) / CELL)
		var z := floori((at.z + randf_range(-10.0, 12.0)) / CELL)
		var top := water_top(x, z)
		if top == -INF:
			continue
		spots.append(Vector3((x + randf()) * CELL, top + 0.05, (z + randf()) * CELL) - at)
	steam.emission_points = spots
	# The puffs rise from a few of them on the screen (the holes' first), so they stand in streams.
	var near := PackedVector3Array()
	for v in spots:
		if near.size() < WISP_SPOTS and absf(v.x) < WISP_BOX.x and absf(v.z) < WISP_BOX.y:
			near.append(v)
	wisps.emission_points = near


## Whether a torch is burning in someone's hands (Effects.torch_flames).
func _torch_lit() -> bool:
	for flame: CPUParticles3D in fx.torch_flames:
		if flame.emitting:
			return true
	return false


## The GLINTS lights nearest the view glitter on the water, each in its own colour
## (glint_color): the fires, the lights set down and the torches in the player's hands,
## brighter the darker it is.
func _glints(sky) -> void:
	var mat: ShaderMaterial = game.water_mat
	if mat == null:
		return
	var glints := PackedVector4Array()
	var colors := PackedVector3Array()
	if _on(GLINTS_PART):
		var view: Vector2 = game.view.cam_target
		var dark := clampf(1.0 - sky.sun_light * 1.3, 0.15, 1.0)
		var lights := []
		for f: Dictionary in fx.fires:
			lights.append([f.at, clampf(f.base / fx.FIRE_ENERGY, 0.3, 1.0), null])
		for rec: Dictionary in fx.lamps:
			if rec.light.visible:
				lights.append([rec.at, 0.6, rec.flame])
		for flame: CPUParticles3D in fx.torch_flames:
			if flame.emitting:
				lights.append([flame.position, 0.7, flame])
		var near := []
		for l: Array in lights:
			var d := PixelView.screen_plane(l[0]).distance_to(view)
			if d < GLINT_REACH:
				near.append([d, l])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for n: Array in near.slice(0, GLINTS):
			var p: Vector3 = n[1][0]
			glints.append(Vector4(snappedf(p.x, 0.05), snappedf(p.z, 0.05), snappedf(p.y, 0.05), snappedf(n[1][1] * dark, 0.05)))
			colors.append(glint_color(fx.flame_color(n[1][2]) if n[1][2] != null else null))
		# The sky lanterns in what room the others leave, always the same ones, so that no glitter leaps between them.
		for l: Array in _lanterns():
			if glints.size() < GLINTS:
				glints.append(Vector4(l[0].x, l[0].z, l[0].y, l[1] * dark))
				colors.append(glint_color(l[2]))
	while glints.size() < GLINTS:
		glints.append(Vector4(0.0, 0.0, -1000.0, 0.0))
		colors.append(Vector3.ONE)
	if _set.get("glints") != glints:
		_set["glints"] = glints
		mat.set_shader_parameter("fire_glints", glints)
	if _set.get("glint_colors") != colors:
		_set["glint_colors"] = colors
		mat.set_shader_parameter("fire_glint_colors", colors)
	# The way from the world toward the viewer along the ground: the glitter runs that way.
	var toward := Vector2(-PixelView.up.x, -PixelView.up.y)
	if _set.get("toward") != toward:
		_set["toward"] = toward
		mat.set_shader_parameter("glint_toward", toward)


## The sky lanterns that glitter (SkyLanternView.glints).
func _lanterns() -> Array:
	return fx.lanterns.glints() if fx.lanterns != null else []


## The colour a light shining in `tint` (Effects.flame_color, null: a common flame) glitters on
## the water in: its hue, as bright as a common flame's whatever the light's own (the brightest
## channel 1). A Vector3: a Color the Mobile renderer would make linear, darker than on a PC.
static func glint_color(tint: Variant) -> Vector3:
	var c: Color = tint if tint is Color else FLAME_GLINT
	return Vector3(c.r, c.g, c.b) / maxf(maxf(c.r, maxf(c.g, c.b)), 0.01)


## A player's looks' colours and their clothes' (Figure.paint) from their figure's
## material to its mirror.
static func _copy_looks(from: ShaderMaterial, to: ShaderMaterial) -> void:
	to.set_meta("painted", from.get_meta("painted", 0))
	var dyes = from.get_shader_parameter("dye_to")
	if dyes != null:
		to.set_shader_parameter("dye_to", dyes)
	var n = from.get_shader_parameter("swap_count")
	to.set_shader_parameter("swap_count", n if n != null else 0)
	if n != null and n > 0:
		to.set_shader_parameter("swap_from", from.get_shader_parameter("swap_from"))
		to.set_shader_parameter("swap_to", from.get_shader_parameter("swap_to"))


## The MIRRORS figures nearest the view standing by the water are mirrored in it: the
## player, the other players and the beasts but the birds in the air and the fish.
func _mirror(delta: float) -> void:
	_look -= delta
	var on := _on(MIRRORS_PART)
	if _look <= 0.0 or not on:
		_look = 0.25
		var want := {}
		if on:
			want = _mirrored()
		for sprite in _mirrors.keys():
			if not want.has(sprite) or not is_instance_valid(sprite):
				_from.erase(_mirrors[sprite])
				_mirrors[sprite].queue_free()
				_mirrors.erase(sprite)
		for sprite in want:
			if not _mirrors.has(sprite):
				var m := MeshInstance3D.new()
				var mat := ShaderMaterial.new()
				mat.shader = MirrorShader
				# Over the part of the body under the water (Player.underwater, 1), so the
				# legs in the water do not cover their mirrored picture.
				mat.render_priority = 2
				m.material_override = mat
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(m)
				_mirrors[sprite] = m
			_mirrors[sprite].set_meta("level", want[sprite].x)
			_mirrors[sprite].set_meta("sea", want[sprite].y)
	# Darker than the rings and the steam at night: the mirror is only a pale copy of a figure.
	var light := pow(_light(), 1.6)
	for sprite in _mirrors.keys():
		var m: MeshInstance3D = _mirrors[sprite]
		# A sprite freed between the looks (an animal gone) takes its mirror along.
		if not is_instance_valid(sprite):
			_from.erase(m)
			m.queue_free()
			_mirrors.erase(sprite)
			continue
		var level_y: float = m.get_meta("level")
		m.visible = sprite.is_visible_in_tree()
		m.mesh = sprite.mesh
		var mat: ShaderMaterial = m.material_override
		var from: ShaderMaterial = sprite.material_override
		if from != null and _from.get(m) != from:
			_from[m] = from
			mat.set_shader_parameter("sprite_texture", from.get_shader_parameter("sprite_texture"))
			mat.set_shader_parameter("frame_uv", from.get_shader_parameter("frame_uv"))
			var tint = from.get_shader_parameter("tint")
			mat.set_shader_parameter("tint", tint if tint != null else Vector3.ONE)
			_copy_looks(from, mat)
		elif from != null:
			# The player's own material changes its frame in place, its sheet (what the hands hold) and its looks' colours.
			PixelView.give(mat, &"sprite_texture", from.get_shader_parameter(&"sprite_texture"))
			mat.set_shader_parameter("frame_uv", from.get_shader_parameter("frame_uv"))
			if from.get_meta("painted", 0) != mat.get_meta("painted", 0):
				_copy_looks(from, mat)
		mat.set_shader_parameter("level", level_y)
		mat.set_shader_parameter("sea", m.get_meta("sea", 0.0))
		mat.set_shader_parameter("light", light)
		var p: Vector3 = sprite.global_position
		var at := Vector3(p.x, 2.0 * level_y - p.y, p.z)
		# The box follows the shear too: turning or tilting the camera moves the picture.
		var view := Vector3(PixelView.up.x, PixelView.up.y, PixelView.slope)
		if at != m.position or m.scale.x != sprite.scale.x or m.get_meta("view", Vector3.ZERO) != view:
			m.set_meta("view", view)
			m.position = at
			m.scale = Vector3(sprite.scale.x, -1.0, 1.0)
			# Its box where the shear draws it (the shear moves a point by its height), as
			# the sprites' (Creatures._fit): the box in the world, back into the node's own.
			var world_box := PixelView.sheared_box(AABB(at - Vector3(1.0, 2.0, 1.0), Vector3(2.0, 2.0, 2.0)), 0.5)
			m.custom_aabb = m.transform.affine_inverse() * world_box


## The sprites to mirror now: sprite -> Vector2(the level of the water it stands by, 1
## when that water is the sea's, so its surf may mirror on the sand, else 0). A lake or
## a pond as high as the sea is not the sea: no surf runs up its shore.
func _mirrored() -> Dictionary:
	var view: Vector2 = game.view.cam_target
	var found := []
	var sprites := [game.player.sprite]
	if game.others != null:
		for id in game.others.people:
			sprites.append(game.others.people[id].figure.sprite)
	var creatures = game.creatures
	if creatures != null and creatures.wildlife != null:
		for a in creatures.wildlife.animals:
			var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
			if spec.get("swims", false) or a.flying:
				continue
			var s = creatures.sprite_of(a)
			if s != null:
				sprites.append(s)
	for s in sprites:
		if s == null or not is_instance_valid(s) or not s.is_visible_in_tree():
			continue
		var p: Vector3 = s.global_position
		var d := PixelView.screen_plane(p).distance_to(view)
		if d < MIRROR_REACH:
			found.append([d, s])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out := {}
	for one: Array in found:
		if out.size() >= MIRRORS:
			break
		var p: Vector3 = one[1].global_position
		var c := Vector3i((p / CELL).floor())
		# On the sand level with the sea by its surf: mirrored at the feet, in the sheet.
		var land := _land_top(c.x, c.z, c.y)
		var on_land := land != -INF and absf(land - p.y) < 0.3
		if on_land and _by_surf(c, land):
			out[one[1]] = Vector2(land, 1.0)
			continue
		# The nearest open water round the feet, any way the camera looks: from a swimmer
		# (the feet deep under it) to one a cell or two up the bank.
		for r in range(0, MIRROR_LOOK + 1):
			var top := _water_ring(c, r, p.y)
			if top.x != -INF:
				out[one[1]] = top
				break
		# Puddles after rain: mirrored at the feet, where the ground keeps a puddle.
		if not out.has(one[1]) and on_land and _puddles > 0.0:
			out[one[1]] = Vector2(land, 0.0)
	return out


## The top of the dry ground in column `x`, `z` at level `y` or a little over, -INF where
## water lies on it or there is none.
func _land_top(x: int, z: int, y: int) -> float:
	var w = game.world
	if w == null:
		return -INF
	var water: int = w.water_col(x, z)
	var bits: int = ~(w.air_col(x, z) | water | w.leaf_col(x, z)) & w.all_bits & ((1 << mini(y + 2, 62)) - 1)
	if bits == 0:
		return -INF
	var top: int = w.top_level(bits)
	if water & (1 << mini(top + 1, 62)) != 0:
		return -INF
	return (top + 1) * CELL


## Whether ground with its top at `land` by cell `c` is the sand the sea's surf runs up:
## level with the sea, its water within SURF_LOOK cells.
func _by_surf(c: Vector3i, land: float) -> bool:
	var w = game.world
	var lv: int = w.sea_level
	if lv < 0 or absf(land - (lv + 1) * CELL) > 0.01 or w.water_frozen:
		return false
	for dz in range(-SURF_LOOK, SURF_LOOK + 1):
		for dx in range(-SURF_LOOK, SURF_LOOK + 1):
			if w.water_col(c.x + dx, c.z + dz) & (1 << lv) != 0 and w.sea(c.x + dx, lv, c.z + dz):
				return true
	return false


## The top of open water among the cells `r` from cell `c` (a square ring), within
## reach of feet at height `feet`, and 1 when it is the sea's (else 0); x -INF when there
## is none.
func _water_ring(c: Vector3i, r: int, feet: float) -> Vector2:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if maxi(absi(dx), absi(dz)) != r:
				continue
			var top := water_top(c.x + dx, c.z + dz, c.y + 2)
			if top != -INF and top <= feet + MIRROR_DEEP and top > feet - MIRROR_HIGH:
				var w = game.world
				var y := floori(top / CELL - 0.01)
				return Vector2(top, 1.0 if w.sea(c.x + dx, y, c.z + dz) else 0.0)
	return Vector2(-INF, 0.0)
