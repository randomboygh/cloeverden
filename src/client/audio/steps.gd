extends RefCounted
## What the player's body sounds like: a step every stride on what the feet stand on
## (the material's `step`; on the open ground snow when it lies, fallen leaves, mud after rain; a splash in shallow
## water; on skates on ice a blade's push a stride), thin ice cracking under the feet (WorldCells.thin_ice) every CRACK seconds,
## strokes when swimming, a jump, a landing as hard as the fall (softer in snow), a splash into
## deep water. `game` is the Main node; Sound runs it each frame.

const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

const CELL := WorldData.CELL
## World units walked from one step to the next (two a walk cycle of the figure).
const STRIDE := 1.0
## World units skated on ice from one push's sound ("skate") to the next; coasting is quiet.
const SKATE_STRIDE := 2.6
## Seconds between two cracks of thin ice under the feet.
const CRACK := 0.9
## Seconds between strokes while swimming.
const STROKE := 1.1
## How loud a step is at the slowest pace, of one at a run.
const CREEP := 0.5
## Falling this fast (cells a second) lands with a thud; MAX_FALL is the loudest.
const LAND_SPEED := 9.0
## Snow lying this deep sounds under the feet on the open ground.
const SNOW_UNDERFOOT := 0.5
## Fallen leaves this thick (Sky.litter) rustle under the feet.
const LEAVES_UNDERFOOT := 0.35
## Bare earth this wet, by the rain itself or the puddles left of it, is mud under the feet.
const MUDDY := 0.4
## Open ground snow lies on: the core's, and the materials of the landscape roles.
static func _snowy(m: int) -> bool:
	return m in [Mat.GRASS, Mat.DIRT, Mat.STONE, Mat.BEACH, Mat.BANK, Mat.SCREE, Mat.PEAT, Mat.BED, Mat.BED_WET]

var game
var _last := Vector3.INF
var _walked := 0.0
var _stroke := 0.0
var _was_on_ground := true
var _was_in_water := false
var _fall := 0.0
var _crack := 0.0
var _was_under := false
var _was_swimming := false


func _init(g) -> void:
	game = g


func update(delta: float) -> void:
	var player = game.player
	var body = player.body
	var p: Vector3 = player.position
	if _last == Vector3.INF or game.character.is_dead():
		_last = p
		return
	var moved := Vector2(p.x - _last.x, p.z - _last.z).length()
	_last = p
	var sound = game.sound
	if body.jumped:
		sound.play("jump", p)
	if body.bump > 0.0:
		# The hull ran into the bank or a rock: a knock as hard as it went.
		sound.play("knock", p, clampf(body.bump / (Body.SPEED * 0.8), 0.4, 1.0))
		body.bump = 0.0
	var in_water: bool = body.water_depth > 0.0
	if body.on_ground and not _was_on_ground and _fall > LAND_SPEED:
		var hard := clampf((_fall - LAND_SPEED) / (Body.MAX_FALL - LAND_SPEED), 0.0, 1.0)
		var id := "splash" if in_water else "land_snow" if _underfoot(p, false) == "step_snow" else "land"
		sound.play(id, p, 0.5 + 0.5 * hard)
		# Felt too: a splash, or a landing the harder the higher (a hurt buzzes itself).
		Vibration.play(game, "splash" if in_water else "land", 0.0, 1.0 if in_water else 0.5 + hard)
	elif in_water and not _was_in_water and _fall > LAND_SPEED:
		sound.play("splash", p)
		Vibration.play(game, "splash")
	elif body.swimming and not _was_swimming and _was_on_ground \
			and game.world.holed(floori(p.x / CELL), floori(p.z / CELL)):
		# Through the ice that gave way (Ice.step_thin): into the water at once.
		sound.play("splash", p)
		Vibration.play(game, "splash")
	var down: bool = body.under()
	if down != _was_under:
		_was_under = down
		sound.play("splash", p, 0.45)
	_fall = -body.velocity_y if not body.on_ground else 0.0
	_was_on_ground = body.on_ground
	_was_in_water = in_water
	_was_swimming = body.swimming
	_crack -= delta
	if body.on_ground and _crack <= 0.0 and game.world.thin_ice(floori(p.x / CELL), floori(p.z / CELL)):
		_crack = CRACK
		sound.play("ice_crack", p)
		Vibration.play(game, "land", 0.0, 0.3)
	if body.swimming:
		_stroke -= delta
		if moved > 0.0 and _stroke <= 0.0:
			_stroke = STROKE
			sound.play("swim", p)
		return
	# Under a rider the hooves are heard (Horseback), their splashes as anybody's.
	if not body.on_ground or game.character.steed != 0 and not in_water:
		return
	_walked += moved
	if body.skate > 0.0 and body.on_ice(p / CELL):
		# On skates: a blade's push every SKATE_STRIDE while the stick pushes, not a step a cell.
		if _walked >= SKATE_STRIDE and body.move_input.length() > 0.1:
			_walked = 0.0
			sound.play("skate", p)
		return
	if _walked < STRIDE:
		return
	_walked = 0.0
	var id := _underfoot(p, in_water)
	if id != "":
		# The slower the walk, the softer the foot comes down.
		sound.play(id, p, lerpf(CREEP, 1.0, clampf(moved / (Body.SPEED * CELL * maxf(delta, 0.001)), 0.0, 1.0)))


## The step sound of what the feet at `p` stand on.
func _underfoot(p: Vector3, in_water: bool) -> String:
	if in_water:
		return "step_water"
	var c := Vector3i((p / CELL + Vector3(0.0, -0.1, 0.0)).floor())
	var m: int = game.world.get_cell(c.x, c.y, c.z)
	if m <= 0 or m >= Mat.COUNT:
		return ""
	var rec: Dictionary = Mat.RECORDS[m]
	if game.chunks.indoor:
		return rec.step
	if game.clock.snow > SNOW_UNDERFOOT and _snowy(m):
		return "step_snow"
	if game.sky.litter > LEAVES_UNDERFOOT and game.roof.leafy(c):
		return "step_leaves"
	# (In winter what is left of the puddles is ice.)
	if rec.step == "step_dirt" and game.clock.season != Clock.WINTER and maxf(game.clock.wet, game.clock.puddles) > MUDDY:
		return "step_mud"
	return rec.step
