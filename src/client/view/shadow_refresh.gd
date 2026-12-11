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

## How often a light's kept shadow is drawn again for the swaying plants, in seconds.
const REFRESH := 0.1
## game_time goes round after this many seconds, as TIME does (rendering/limits/time/time_rollover_secs).
const WRAP := 3600.0
## A light's shadow is drawn again when its normal bias changes (a new version of the light): it goes
## from BIAS (Godot's default for an omni light, which ours keep) to BIAS + NUDGE and back, too little to see.
const BIAS := 1.0
const NUDGE := 0.001

## The shaders' clock, in seconds (the global shader parameter `game_time`).
var time := 0.0
## The shadows are kept as they are, not drawn again (the benchmark's case of their share, Benchmark._fire_cases).
var held := false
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


## Marks the cube shadow of `light` to be drawn again this frame.
static func redraw(light: OmniLight3D) -> void:
	light.shadow_normal_bias = BIAS + NUDGE if light.shadow_normal_bias == BIAS else BIAS
