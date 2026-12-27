extends RefCounted
## Keeps the real (cube) shadows of fires, lights set down and torches between refreshes.
##
## Godot draws an omni light's shadow again only when something changed (the light moved, a caster
## moved or came in, a shadow parameter changed), unless a caster's shader reads TIME: then it is
## drawn again every frame, six passes over everything it lights (Godot 4.5 RendererSceneCull,
## animated materials). The world's shaders read the global `game_time` instead (tick), so a still
## light's shadow is kept, and the plants swaying in it are caught up every REFRESH seconds (user
## pick 2026-12-11: about 10 times a second). A torch carried still moves every frame (user pick
## 2026-12-11): a moved light costs Godot two passes, a tight one and a full one, so moving it less
## often saved little and made its light step.
## A player's figure moving in such a light has its shadow drawn again every frame (follow; the user's ask 2026-12-25): ten
## times a second it stood for up to six frames while the feet went on. Marked frame after frame a light costs one pass a
## frame, the tight one, so its shadow in every second frame would cost no less.

const PixelView := preload("res://src/client/common/pixel_view.gd")

## How often a light's kept shadow is drawn again for the swaying plants, in seconds.
const REFRESH := 0.1
## game_time goes round after this many seconds, as TIME does (rendering/limits/time/time_rollover_secs).
const WRAP := 3600.0
## A light's shadow is drawn again when its normal bias changes (a new version of the light): it goes
## from BIAS (Godot's default for an omni light, which ours keep) to BIAS + NUDGE and back, too little to see.
const BIAS := 1.0
const NUDGE := 0.001

## Of the lights a moving figure stands in so many, the nearest, are drawn again every frame, the others one a frame in turn:
## each takes six small passes, however little it draws, and on «очень высокое» a yard may hold MAX_REAL of them (Effects).
const NEAREST := 2
## How far from its feet a figure's shadow begins at most (world units).
const FIGURE := 1.0

## The shaders' clock, in seconds (the global shader parameter `game_time`).
var time := 0.0
## The shadows are kept as they are, not drawn again (the benchmark's case of their share, Benchmark._fire_cases).
var held := false
## The figures are followed as if each walked all the time (the benchmark's case of what that costs, Benchmark._fire_cases).
var always := false
## The seconds till each light's shadow is drawn again, by light.
var _due := {}
var _rng := RandomNumberGenerator.new()


## Moves the shaders' clock on by `delta` seconds (the game's, scaled as TIME is).
func tick(delta: float) -> void:
	time = fmod(time + delta, WRAP)
	RenderingServer.global_shader_parameter_set("game_time", time)


## Draws the shadow of each light of `lights` that casts one again every REFRESH seconds, each at its
## own moment so that they share the frames; forgets the lights not given.
func step(delta: float, lights: Array) -> void:
	if held:
		return
	var due := {}
	for light in lights:
		if not is_instance_valid(light) or not (light as OmniLight3D).shadow_enabled:
			continue
		var left: float = _due.get(light, _rng.randf() * REFRESH) - delta
		if left <= 0.0:
			left = fmod(left, REFRESH) + REFRESH
			redraw(light)
		due[light] = left
	_due = due


## The figures as follow last saw them: their sprite -> [where it stood, its frame], [] for one not shown.
var _seen := {}
## Whose turn it is among the lights after the NEAREST.
var _turn := 0


## Draws again this frame the shadows of those of `lights` that one of `figures` (the sprites of the players' figures, which
## stand in the world by themselves: top_level) stands in and casts from, when it has moved or changed its frame since the
## last call.
func follow(lights: Array, figures: Array) -> void:
	var seen := {}
	var moved := []
	for f: GeometryInstance3D in figures:
		var now := [f.position, (f.material_override as ShaderMaterial).get_shader_parameter(&"frame_uv")] \
			if f.is_visible_in_tree() else []
		seen[f] = now
		if always or _seen.get(f, []) != now:
			moved.append(f)
	_seen = seen
	if held or moved.is_empty():
		return
	# [how far from the light the nearest of them stands, the light]
	var near := []
	for light in lights:
		if not is_instance_valid(light) or not (light as OmniLight3D).shadow_enabled:
			continue
		# (Out of the tree, in tests, there is no global position.)
		var at := PixelView.unshear_dir(light.global_position if light.is_inside_tree() else light.position)
		var d := INF
		for f: GeometryInstance3D in moved:
			if light.shadow_caster_mask & f.layers != 0:
				d = minf(d, at.distance_to(f.position))
		if d < light.omni_range / PixelView.light_reach + FIGURE:
			near.append([d, light])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(near.size(), NEAREST):
		redraw(near[k][1])
	if near.size() > NEAREST:
		_turn = (_turn + 1) % (near.size() - NEAREST)
		redraw(near[NEAREST + _turn][1])


## Marks the cube shadow of `light` to be drawn again this frame.
static func redraw(light: OmniLight3D) -> void:
	light.shadow_normal_bias = BIAS + NUDGE if light.shadow_normal_bias == BIAS else BIAS
