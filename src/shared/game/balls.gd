extends RefCounted
## Balls (backlog 2х item 3, content/tools/rubber): an item with `ball` set down lies on the ground, its cell taken but
## stopping nobody (Placed.is_soft). Whoever walks or runs into it kicks it the way they go, the faster the harder, at
## most `ball` world units a second; it rolls and bounces by itself (BallRoll) and comes to rest in the middle of a free
## cell, where its record goes only then (Placed.roll_to). One met while it rolls is kicked on; off one who stands still
## it bounces softly, so it is passed from hand to hand. A stranger kicks on another's land where they may open doors, its
## owner everywhere. A rule of the server; the clients hear of each kick (Placed.kicked) and roll it the same way.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed_kinds.gd")
const BallRoll := preload("res://src/shared/game/ball_roll.gd")

const CELL := WorldData.CELL
## How near (cells, flat) the ball's middle is to the one who touches it, and how far their feet are above or below it at most.
const REACH := 0.85
const LEVEL := 1.2
## The pace (cells a second) from which one kicks, not merely stands in the way; how fast they and the ball must close
## up for a touch; the longest step (cells a second) that is walking, not a jump from place to place.
const WALKING := 1.5
const CLOSING := 0.5
const LEAP := 40.0
## The ball's speed for the kicker's, the least speed of a kick (cells a second), and how much the way they go tells
## beside the way from them to the ball.
const KICK := 1.5
const KICK_LEAST := 3.0
const LEAD := 0.8
## What is left of the ball's speed off one who stands still.
const SOFT := 0.4
## Seconds a ball just kicked is not touched again.
const REST := 0.15
## How quickly the pace of a player is taken over from where they were told to be: the share of a step.
const PACE_EASE := 0.5

var world
var placed
## The balls that roll: the cell of the record → {e, roll (BallRoll)}.
var rolls := {}
## The players at the last step: id of the object → [where (cells), pace (cells a second)].
var _seen := {}


## The balls over `delta` seconds among `players`.
func step(delta: float, players: Array) -> void:
	if placed == null or placed.balls.is_empty():
		_seen.clear()
		rolls.clear()
		return
	var seen := {}
	for who in players:
		var p: Vector3 = who.position / CELL
		var was: Array = _seen.get(who.get_instance_id(), [])
		var pace := Vector2.ZERO
		if not was.is_empty() and delta > 0.0:
			pace = Vector2(p.x - was[0].x, p.z - was[0].z) / delta
			pace = Vector2.ZERO if pace.length() > LEAP else (was[1] as Vector2).lerp(pace, PACE_EASE)
		seen[who.get_instance_id()] = [p, pace]
		if not who.is_dead() and who.riding == "" and not who.asleep() and not (who.body != null and who.body.swimming):
			_meet(who, p, pace)
	_seen = seen
	for cell: Vector3i in rolls.keys():
		var r: Dictionary = rolls[cell]
		if not is_same(placed.balls.get(cell), r.e):
			# Taken up, or gone with its ground, while it rolled.
			rolls.erase(cell)
			continue
		r.roll.step(delta)
		r.roll.struck.clear()
		if not r.roll.rolling:
			rolls.erase(cell)
			placed.roll_to(r.e, resting(r.e, r.roll.at / CELL))


## Where ball `e` is now (world units, its middle on the ground).
func where(e: Dictionary) -> Vector3:
	return rolls[e.cell].roll.at if rolls.has(e.cell) else placed.ball_rest(e.cell)


## `who` at `p` (cells) going at `pace` kicks the balls they touch: those lying round them and those that roll.
func _meet(who, p: Vector3, pace: Vector2) -> void:
	var c := Vector3i(floori(p.x), floori(p.y + 0.01), floori(p.z))
	var near: Array = []
	if pace.length() >= WALKING:
		for y in range(-1, 2):
			for z in range(-1, 2):
				for x in range(-1, 2):
					var e: Variant = placed.balls.get(c + Vector3i(x, y, z))
					if e != null and not rolls.has(e.cell):
						near.append(e)
	for r: Dictionary in rolls.values():
		if r.roll.age >= REST:
			near.append(r.e)
	for e: Dictionary in near:
		var way := touch(p, pace, where(e) / CELL, rolls[e.cell].roll.speed if rolls.has(e.cell) else Vector2.ZERO,
			float(Items.get_item(e.item).ball) / CELL)
		if way != Vector2.ZERO and (_owns(who, e) or placed.lets(who, e, "doors", true)):
			kick(e, way)


static func _owns(who, e: Dictionary) -> bool:
	return who.get("id") is int and who.id != 0 and int(e.get("by", 0)) == who.id


## The speed (cells a second) a ball at `b` going at `speed` gets from one at `p` going at `pace`, `most` at most; none
## when they do not meet: ZERO.
static func touch(p: Vector3, pace: Vector2, b: Vector3, speed: Vector2, most: float) -> Vector2:
	var to := Vector2(b.x - p.x, b.z - p.z)
	if to.length() > REACH or absf(b.y - p.y) > LEVEL:
		return Vector2.ZERO
	var out := to.normalized() if to.length() > 0.05 else (pace - speed).normalized()
	if (pace - speed).dot(out) < CLOSING:
		return Vector2.ZERO
	if pace.length() < WALKING:
		# Off the legs of one who stands: back where it came from, softly.
		return (speed - 2.0 * speed.dot(out) * out) * SOFT if speed.dot(out) < -CLOSING else Vector2.ZERO
	return (out + pace.normalized() * LEAD).normalized() * clampf(pace.length() * KICK, KICK_LEAST, maxf(most, KICK_LEAST))


## Ball `e` starts to roll from where it is at `way` (cells a second); told (Placed.kicked).
func kick(e: Dictionary, way: Vector2) -> void:
	var from := where(e)
	rolls[e.cell] = {"e": e, "roll": BallRoll.new(world, from, way)}
	placed.kicked.emit(e, from, way)


## The free cell ball `e` that stopped at `p` (cells) comes to rest in: its own or the nearest round it, else the one it
## was kicked from.
func resting(e: Dictionary, p: Vector3) -> Vector3i:
	var c := Vector3i(floori(p.x), floori(p.y + 0.01), floori(p.z))
	var best: Vector3i = e.cell
	var best_d := INF
	for z in range(-2, 3):
		for x in range(-2, 3):
			var d := Vector2(c.x + x + 0.5 - p.x, c.z + z + 0.5 - p.z).length()
			if d >= best_d:
				continue
			for y: int in [1, 0, -1]:
				var at := c + Vector3i(x, y, z)
				if at == e.cell or _free(at):
					best = at
					best_d = d
					break
	return best


## Whether a ball may lie in cell `c`: bare ground (Placed.bare), no bed, no bush, no tree's foot.
func _free(c: Vector3i) -> bool:
	return placed.bare(c) and not world.bushes.has(c) and not world.get_cell(c.x, c.y - 1, c.z) in [Mat.BED, Mat.BED_WET]
