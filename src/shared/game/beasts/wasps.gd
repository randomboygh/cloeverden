extends RefCounted
## Wasps (backlog 2г.2): a nest shaken off a tree (an item that is `shaken_off`, ActionsGather._shake_tree)
## lets its swarm out, once it has landed (WAKE), for its item's `swarm.time` seconds. The swarm flies from the nest at the nearest one
## within CHASE of the nest who is alive and not swimming, a little slower than one walks (SPEED), and stings
## one it reaches (within REACH) once in its item's `swarm.gap` seconds: `swarm.hurt` health and its
## `swarm.stung` illness. One who runs past CHASE or swims leaves it behind: it whirls back over its nest.
## The flight is a pure function of where the swarm is, its nest and the bodies round it (`fly`), so the
## client's copy (src/client/game/wasps.gd) flies its own swarm the same way from the nests it sees lying.
## A rule of the server: it takes the one acting as `who` and tells what changed by its signals.

const Items := preload("res://src/shared/content/items.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const BodyBase := preload("res://src/shared/game/player/body_base.gd")

const CELL := WorldData.CELL
## How far from its nest the swarm chases one (world units), and how near it must come to sting.
const CHASE := 8.0 * CELL
const REACH := 0.9 * CELL
## How fast the swarm flies (world units a second): a little slower than one walks, so walking off saves one.
const SPEED := BodyBase.SPEED * 0.6
## How high over the ground (world units) the swarm flies round a head, and over its nest.
const HEAD := 1.6 * CELL
const OVER_NEST := 0.6 * CELL
## Seconds the wasps stay in a nest that fell before they come out: it is seen falling off the crown and
## landing first (Props._drop_from), the swarm its consequence.
const WAKE := 1.3
## Swarms out at once at most (a nest more drives out the oldest).
const MOST := 16

## The swarm of thing `id` stung `who` at `at` (world units).
signal stung(who, id: String, at: Vector3)

## The swarms out: {"id": the nest's item, "nest": where it lies, "at": where the swarm is, "left": seconds
## it stays out, "stung": {one's instance id: seconds when last stung}}.
var swarms: Array = []
var _t := 0.0


## Whether item `id` lets a swarm out when it falls (its `swarm.time`).
static func swarming(id: String) -> bool:
	return float(Items.get_item(id).get("swarm", {}).get("time", 0.0)) > 0.0


## A nest of item `id` fell at `nest` (world units, on the ground): its swarm comes out.
func stir(id: String, nest: Vector3) -> void:
	if not swarming(id):
		return
	if swarms.size() >= MOST:
		swarms.pop_front()
	swarms.append({"id": id, "nest": nest, "at": nest + Vector3(0.0, OVER_NEST, 0.0),
		"left": float(Items.get_item(id).swarm.time), "wake": WAKE, "stung": {}})


## Where the swarm at `at` of the nest at `nest` is `d` seconds later, flying at the nearest of `bodies`
## (world points of the feet of those it may chase) within CHASE of its nest, else back over its nest.
static func fly(at: Vector3, nest: Vector3, bodies: Array, d: float) -> Vector3:
	var goal := nest + Vector3(0.0, OVER_NEST, 0.0)
	var best := INF
	for p: Vector3 in bodies:
		var off := Vector2(p.x - nest.x, p.z - nest.z).length()
		if off > CHASE:
			continue
		var near := Vector2(p.x - at.x, p.z - at.z).length()
		if near < best:
			best = near
			goal = p + Vector3(0.0, HEAD, 0.0)
	var way := goal - at
	var step := SPEED * d
	return goal if way.length() <= step else at + way.normalized() * step


## Whether one with feet at `feet` is within the sting of a swarm at `at`.
static func reaches(at: Vector3, feet: Vector3) -> bool:
	return Vector2(feet.x - at.x, feet.z - at.z).length() <= REACH and absf(at.y - feet.y - HEAD) < HEAD


## The swarms fly and sting `players` (Session.step_things).
func step(d: float, players: Array) -> void:
	if swarms.is_empty():
		return
	_t += d
	var chased: Array = []
	var bodies: Array = []
	for p in players:
		if p == null or p.is_dead() or p.body == null or p.body.swimming:
			continue
		chased.append(p)
		bodies.append(p.position)
	for i in range(swarms.size() - 1, -1, -1):
		var s: Dictionary = swarms[i]
		if s.wake > 0.0:
			s.wake -= d
			continue
		s.left -= d
		if s.left <= 0.0:
			swarms.remove_at(i)
			continue
		s.at = fly(s.at, s.nest, bodies, d)
		for p in chased:
			if reaches(s.at, p.position):
				_sting(s, p)


func _sting(s: Dictionary, who) -> void:
	var rec := Items.get_item(s.id)
	var key: int = who.get_instance_id()
	if _t - float(s.stung.get(key, -INF)) < float(rec.get("swarm", {}).get("gap", 3.0)):
		return
	s.stung[key] = _t
	if "vitals" in who:
		who.vitals.wound(float(rec.get("swarm", {}).get("hurt", 2.0)), "wasps")
		var ill := Illnesses.get_record(rec.get("swarm", {}).get("stung", ""))
		if not ill.is_empty():
			who.vitals.fall_ill(ill.id, float(ill.time), float(ill.hunger), float(ill.effort))
	who.say("[wasps_stung]")
	stung.emit(who, s.id, s.at)
