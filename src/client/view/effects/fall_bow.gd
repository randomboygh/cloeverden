extends MeshInstance3D
## The small rainbow in the spray of the nearest waterfall on a sunny day (SprayBow.strength; fall_bow.gdshader). It stands over the foam on the
## side away from the sun and goes along the fall with the one who looks, as a rainbow does; none over an ice-bound river,
## under clouds, in rain or fog, nor with the sun down.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Falls := preload("res://src/shared/world/falls.gd")
const SprayBow := preload("res://src/shared/game/nature/spray_bow.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const BowShader := preload("res://shaders/fall_bow.gdshader")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## Its picture in pixels: half its width and its height; it reaches a little under the water's line.
const HALF := 50
const HIGH := 37
## How far (cells) a fall is looked for, how many rows of cells a frame, and the seconds from one look round to the next.
const REACH := 22
const ROWS := 2
const LOOK := 0.5
## How far out from the step it stands, over the spray, and how far off the player's side away from the sun (world units).
const OUT := 0.7
const AWAY := 1.0
## The feet of the fall that count for its place (world units from the nearest).
const NEAR := 8.0
## How fast it comes and goes (a second), and how fast it follows along the fall.
const EASE := 0.4
const FOLLOW := 1.6

## How strong it is now, 0..1.
var level := 0.0
## Held standing at this world point whatever the weather and the land (the benchmark), or INF.
var held := Vector3.INF
var _mat := ShaderMaterial.new()
var _falls: Array = []
var _look := 0.0
## The look round going on: about which cell, the row it is at, what it has found.
var _cell := Vector3i.ZERO
var _row := REACH + 1
var _found: Array = []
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
	extra_cull_margin = PixelView.CULL_ANYWHERE
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Steps it for the one at `who` (world units) in `world`; `lit` how lit the open sky is.
func update(delta: float, who: Vector3, world, sky, clock, lit: float, on: bool) -> void:
	var strong := SprayBow.strength(clock) if on and clock != null else 0.0
	if held.is_finite():
		strong = 1.0
		_goal = held
	elif strong > 0.0 and world != null:
		_look_round(delta, who, world, sky)
	elif level <= 0.0:
		_falls = []
		_goal = Vector3.INF
		_row = REACH + 1
		visible = false
		return
	var want := strong if _goal.is_finite() else 0.0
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


## Looks for the falls round `who`, some rows a frame, and says where it is to stand once all are looked at.
func _look_round(delta: float, who: Vector3, world, sky) -> void:
	if _row > REACH:
		_look -= delta
		if _look > 0.0:
			return
		_look = LOOK
		_row = -REACH
		_cell = Vector3i((who / CELL).floor())
		_found = []
	Falls.look(world, _cell, REACH, _row, mini(_row + ROWS, REACH + 1), _found)
	_row += ROWS
	if _row > REACH:
		_falls = _found
		_goal = _spot(who, sky)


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
			var share := exp((best_d - Vector2(f[0].x, f[0].z).distance_squared_to(p)) / 20.0)
			sum += f[0] * share
			out += f[1] * share
			all += share
	return sum / all + out.normalized() * OUT
