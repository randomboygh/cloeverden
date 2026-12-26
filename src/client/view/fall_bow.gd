extends MeshInstance3D
## The small rainbow in the spray of the nearest waterfall on a sunny day (fall_bow.gdshader). It stands over the foam on the
## side away from the sun and goes along the fall with the one who looks, as a rainbow does; none over an ice-bound river,
## under clouds, in rain or fog, nor with the sun down.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Falls := preload("res://src/shared/world/falls.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const BowShader := preload("res://shaders/fall_bow.gdshader")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## Its picture in pixels: half its width and its height; it reaches a little under the water's line.
const HALF := 50
const HIGH := 37
## How far (cells) a fall is looked for, and how often (seconds).
const REACH := 22
const LOOK := 0.7
## How far out from the step it stands, over the spray, and how far off the player's side away from the sun (world units).
const OUT := 0.7
const AWAY := 1.0
## The feet of the fall that count for its place (world units from the nearest).
const NEAR := 6.0
## How fast it comes and goes (a second), and how fast it follows along the fall.
const EASE := 0.4
const FOLLOW := 1.6
## None from clouds this thick on (all of it under x), and how low the sun may stand.
const CLOUDS := Vector2(0.35, 0.6)
## What is left of it at noon.
const NOON := 0.6

## How strong it is now, 0..1.
var level := 0.0
## Held this strong whatever the weather (the tests, the benchmark), below 0 not.
var pin := -1.0
var _mat := ShaderMaterial.new()
var _falls: Array = []
var _look := 0.0
var _at := Vector3.INF
var _goal := Vector3.INF


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(HALF * 2, HIGH) * PX
	quad.center_offset = Vector3(0.0, HIGH * PX * 0.5, 0.0)
	_mat.shader = BowShader
	_mat.render_priority = 1
	quad.material = _mat
	mesh = quad
	extra_cull_margin = 32.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Steps it for the one at `who` (world units) in `world`; `lit` how lit the open sky is.
func update(delta: float, who: Vector3, world, sky, clock, lit: float, on: bool) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		_falls = Falls.near(world, Vector3i((who / CELL).floor()), REACH) if on and _weather(sky, clock) > 0.0 else []
		_goal = _spot(who, sky)
	var want := _weather(sky, clock) if _goal.is_finite() and on else 0.0
	# Another fall: it goes out here first.
	if _at.is_finite() and _goal.is_finite() and (absf(_goal.y - _at.y) > 0.3 or _goal.distance_to(_at) > 6.0):
		want = 0.0
	if level <= 0.0:
		_at = _goal
	level = move_toward(level, want, delta * EASE)
	visible = level > 0.0
	if level <= 0.0:
		return
	if _goal.is_finite() and want > 0.0:
		_at = _at.lerp(_goal, 1.0 - exp(-delta * FOLLOW))
	position = PixelView.snap(_at)
	PixelView.give(_mat, &"strength", snappedf(level, 0.02))
	PixelView.give(_mat, &"light", snappedf(lit, 0.02))


## How strong the weather lets it be.
func _weather(sky, clock) -> float:
	if pin >= 0.0:
		return pin
	if clock.ice() > 0.0:
		return 0.0
	var h: float = sky.sun_height
	return smoothstep(0.03, 0.15, h) * lerpf(1.0, NOON, smoothstep(0.4, 1.0, h)) * smoothstep(CLOUDS.y, CLOUDS.x, clock.clouds) \
		* clampf(1.0 - (clock.rain + clock.hail + clock.snowing) * 4.0, 0.0, 1.0) * clampf(1.0 - clock.fog * 1.5, 0.0, 1.0)


## Where along the falls found it stands: the middle of those nearest the player's side away from the sun (INF for none).
func _spot(who: Vector3, sky) -> Vector3:
	if _falls.is_empty():
		return Vector3.INF
	var side := Vector2(-sky.to_sun.x, -sky.to_sun.z).normalized() * AWAY
	var p := Vector2(who.x, who.z) + side
	var best: Array = []
	var best_d := INF
	for f: Array in _falls:
		var d := Vector2(f[0].x, f[0].z).distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = f
	# The middle of the feet round there, the nearer the more: it glides along a jagged step and keeps off the fall's ends.
	var sum := Vector3.ZERO
	var out := Vector3.ZERO
	var all := 0.0
	for f: Array in _falls:
		if is_equal_approx(f[0].y, best[0].y) and f[0].distance_to(best[0]) < NEAR:
			var share := exp((best_d - Vector2(f[0].x, f[0].z).distance_squared_to(p)) / 8.0)
			sum += f[0] * share
			out += f[1] * share
			all += share
	return sum / all + out.normalized() * OUT
