extends RefCounted
## The ways the wild beasts came by (BeastWay), for the trails hunters read (SkillSet.trail_reach); PlayerLink tells
## each player as much of them as their skill shows. A way is kept from when the first hunter near is to be told of the
## beast (of): from then on where it sets its feet, and before that a way it would have come by, made up a few points a
## tick (step), as it lived here before anyone looked: from the side the people are on, so the trail passes them by. The
## mates of a flock came along with its first one. Only of species that leave a `track`, and only of the wild ones.

const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## How many points of a way are made up a tick (each looks up the ground once or a few times).
const MADE := 8

## The way of beast `a` is another from its point numbered `from` on, told only once it is whole.
signal changed(a, from: int)

## The animals (Wildlife); set by the session, which passes their steps on (stepped, forget).
var wildlife

var _ways := {}
## The beasts whose past is still to be made up, by id, and the one it is being made up for now.
var _asked := {}
var _of = null
var _past: BeastWay.Past = null
## Its own chance, from the first way made up on: the beasts' own (Wildlife.rng) goes on as if nobody read a trail.
var _rng: RandomNumberGenerator = null


## Whether beast `a` leaves a trail to read.
static func leaves(a) -> bool:
	return a.owner < 0 and not a.gone and AiRules.SPECIES[a.kind].track != ""


## The way of beast `a`, or null while it is not whole (`changed` tells when it is) and when it leaves no trail.
func of(a) -> BeastWay:
	if not leaves(a):
		forget(a)
		return null
	var way: BeastWay = _ways.get(a.id)
	if way == null:
		way = BeastWay.new()
		way.add(a.pos)
		_ways[a.id] = way
		_asked[a.id] = a
	return way if way.whole else null


## Beast `a` set a foot down at `at` (Wildlife.stepped).
func stepped(a, at: Vector3, _dir: Vector2, _left: bool, _size: float) -> void:
	var way: BeastWay = _ways.get(a.id)
	if way == null:
		return
	var from := way.add(at)
	if from >= 0 and way.whole:
		changed.emit(a, from)


## Beast `a` limps, or no more (Wildlife.limped): its way from here on is one everybody reads (BeastWay.hurt_from).
func limped(a) -> void:
	if not a.limps or not leaves(a):
		return
	var way := of(a)
	if way == null:
		way = _ways[a.id]
	way.hurt_from = way.end() - 1


## Beast `a` is out of the world (Wildlife.gone), or leaves no trail any more.
func forget(a) -> void:
	_ways.erase(a.id)
	_asked.erase(a.id)
	if _of == a:
		_of = null
		_past = null


## Makes up a few points of the past asked for.
func step() -> void:
	if _past == null and not _begin():
		return
	if not _past.make(MADE):
		return
	var a = _of
	var way: BeastWay = _ways[a.id]
	way.before(_past.back)
	_asked.erase(a.id)
	_of = null
	_past = null
	changed.emit(a, way.first)


## Takes up the next of those asked for: the one nearest to the people, but the first of its flock before it, as the
## mates go by its way. False when there is none.
func _begin() -> bool:
	var least := INF
	for a in _asked.values():
		var far := _side(a.pos).length_squared()
		if far < least or _of == null:
			least = far
			_of = a
	if _of == null:
		return false
	if _rng == null:
		_rng = Dice.fresh()
	var lead = _of.lead
	if lead != null and leaves(lead) and of(lead) == null:
		_of = lead
		lead = null
	var spec: Dictionary = AiRules.SPECIES[_of.kind]
	var way: BeastWay = _ways[_of.id]
	_past = BeastWay.Past.new(way.points[0], BeastWay.MOST - way.points.size(), _rng, _floor_at.bind(spec), wildlife.MAX_STEP)
	if lead != null and leaves(lead):
		_past.with(_ways[lead.id].points)
	else:
		_past.from_side(_side(_of.pos))
	return true


## The way from `at` to the nearest of the people (x east, y south).
func _side(at: Vector3) -> Vector2:
	var side := Vector2.ZERO
	for who in wildlife.people:
		var to := Vector2(who.position.x - at.x, who.position.z - at.z)
		if side == Vector2.ZERO or to.length_squared() < side.length_squared():
			side = to
	return side


func _floor_at(x: float, z: float, spec: Dictionary) -> float:
	return wildlife._floor(spec, x, z)
