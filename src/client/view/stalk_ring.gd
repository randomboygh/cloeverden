extends Node3D
## The hearing contour of stalking (plan/design/ui.md «Шум шагов», decided: seen only in
## the quiet mode, a dashed contour round the character): while the player steps quietly
## (Character.quiet: a slow stick, or a stop between slow steps) and a beast that fears
## people is near, a dashed circle on the ground round their feet shows how near that
## beast lets them come before it notices them (Wildlife.notice: WARY × QUIET_NOTICE of
## its sight). The beast taken is the nearest one in its own sight that is not fleeing
## already (the client's copy does not know which are tamed). The circle fades in and out
## (FADE); after a stop it stays for LINGER seconds, then goes, so it is not there all the
## time the player stands. The dashes are strips WIDTH world pixels wide through
## PixelView.shear, as AiDebug's lines: they lie where the shaders draw the world. `game` is the Main node.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WildlifeBase := preload("res://src/shared/game/wildlife_base.gd")

## Segments of the circle, every other one drawn (the dashes).
const ROUND := 48
## How white the dashes are at full show, and how wide (world pixels: a dash is a strip
## on the ground, so it is as thick as the picture's pixels at any zoom).
const COLOR := Color(1.0, 1.0, 1.0, 0.7)
const WIDTH := 1.5
## Seconds the contour takes to come and to go.
const FADE := 0.25
## Seconds it stays after the stick is let go.
const LINGER := 1.5
## How high over the feet it lies (world units).
const LIFT := 0.04
## How fast its radius follows a change of the beast taken (a share a second).
const FOLLOW := 8.0

var game
## How shown it is now, 0..1, and its radius (world units).
var shown := 0.0
var radius := 0.0
## Seconds since the stick was last pushed.
var _still := INF
var _mesh := ImmediateMesh.new()
var _lines: MeshInstance3D
var _material := StandardMaterial3D.new()


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


func _ready() -> void:
	_lines = MeshInstance3D.new()
	_lines.mesh = _mesh
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true
	_material.render_priority = 1
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lines.material_override = _material
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.top_level = true
	_lines.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	_lines.visible = false
	add_child(_lines)


func _process(delta: float) -> void:
	if game == null or game.character == null or game.player == null:
		return
	var feet: Vector3 = game.player.position
	_still = 0.0 if game.player.body.move_input.length() > 0.1 else _still + delta
	var want := 0.0
	if game.character.quiet() and _still < LINGER:
		var r := heard_at(feet, game.wildlife.animals if game.wildlife != null else [])
		if r > 0.0:
			want = 1.0
			radius = r if shown <= 0.0 else lerpf(radius, r, minf(1.0, FOLLOW * delta))
	shown = move_toward(shown, want, delta / FADE)
	_lines.visible = shown > 0.0
	if shown > 0.0:
		_draw(feet)


## The radius within which the beast nearest `feet` among `animals` (RemoteWildlife or
## Wildlife animals) that fears people and has them in sight notices one stalking; 0 for
## none such.
static func heard_at(feet: Vector3, animals: Array) -> float:
	var best := INF
	var r := 0.0
	for a in animals:
		if a.gone or a.state == "flee" or not AiRules.is_threat(a.kind, AiRules.HUMAN):
			continue
		var sight: float = AiRules.SPECIES.get(a.kind, {}).get("sight", 0.0)
		var d: float = a.pos.distance_to(feet)
		if d <= sight and d < best:
			best = d
			r = sight * WildlifeBase.WARY * WildlifeBase.QUIET_NOTICE
	return r


func _draw(feet: Vector3) -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(COLOR.r, COLOR.g, COLOR.b, COLOR.a * shown)
	var at := feet + Vector3(0.0, LIFT, 0.0)
	var half := WIDTH * 0.5 / PixelView.PIXELS_PER_UNIT
	for i in range(0, ROUND, 2):
		var a0 := Vector3(cos(TAU * i / ROUND), 0.0, sin(TAU * i / ROUND))
		var a1 := Vector3(cos(TAU * (i + 1) / ROUND), 0.0, sin(TAU * (i + 1) / ROUND))
		var p := [at + a0 * (radius - half), at + a0 * (radius + half), at + a1 * (radius + half), at + a1 * (radius - half)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			_mesh.surface_set_color(c)
			_mesh.surface_add_vertex(PixelView.shear(p[k]))
	_mesh.surface_end()
