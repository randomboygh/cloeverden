extends "res://src/shared/game/beasts/wildlife_spawn.gd"
## Wildlife, the hulls on the water: what swims keeps clear of the rafts and boats by the people (Vessels), moored or under
## way. One whose way leads into a hull turns late and no more than it must, round it by the shorter side, and passes close by
## its side; before a bow coming at it it darts ahead and aside, so a shoal parts round a boat rowed into it; none leaps
## across one. A fish with no water to go round in (a bank by the hull's side), and one on its way to a float or a trap, swims
## on beneath the hull, which hides it (Creatures).

const Vessels := preload("res://src/shared/game/placed/vessels.gd")

## How near its flank it lets a hull (world units): within the reach of a leister from the boat (ActionsLeister).
const HULL_CLEAR := 0.15
## How many seconds before they would meet it begins to give way, and how much of that time it takes to turn all aside.
const HULL_AHEAD := 0.35
const HULL_TURN := 0.5
## Before a hull coming at it it goes this many times as fast as the hull, as far as it can; out from under one it swims
## so many world units a second for each world unit it lies under it.
const HULL_DART := 1.2
const HULL_OUT := 6.0
## A leap keeps so much farther from a hull than its flank (world units).
const HULL_LEAP := 0.5
## Seconds a fish that found no water to go round a hull in swims on beneath it.
const HULL_BENEATH := 1.5
## How quickly the speed a hull is known to go at follows the way it goes (a share a second), and the most that may be (world
## units a second): past it it was put elsewhere.
const HULL_EASE := 8.0
const HULL_FASTEST := 24.0


## A vessel on the water: the line of its keel, `keel` to each side of its middle `at` along `ahead`, and its half width
## `wide` round that (all world units), going at `vel` a second, `fast` of it.
class Hull:
	var vessel: Dictionary
	var at := Vector2.INF
	var ahead := Vector2.DOWN
	var vel := Vector2.ZERO
	var fast := 0.0
	var keel := 0.0
	var wide := 0.0

	## The way from the keel to `p`.
	func off(p: Vector2) -> Vector2:
		var d := p - at
		return d - ahead * clampf(d.dot(ahead), -keel, keel)


## The vessels on the water (Vessels), null for none, and the hulls of those by the people (_find_hulls).
var vessels
var _hulls: Array[Hull] = []


## Notes the hulls by the people, looked for as often as the fires.
func _find_hulls() -> void:
	var were := _hulls
	_hulls = []
	if vessels == null:
		return
	for v: Dictionary in vessels.list.values():
		if not _near_people(v.at, NEAR):
			continue
		var known := were.find_custom(func(h: Hull) -> bool: return is_same(h.vessel, v))
		var h: Hull = were[known] if known >= 0 else Hull.new()
		if known < 0:
			var size: Vector3 = Vessels.hull_of(v.item) * CELL
			h.vessel = v
			h.wide = size.x
			h.keel = maxf(0.0, size.y - size.x)
		_hulls.append(h)


## Where the hulls are now: a rowed one where its rower is, whom its record follows but twice a second (ActionsBoat.step_boats).
func _step_hulls(delta: float) -> void:
	for h: Hull in _hulls:
		var at: Vector3 = h.vessel.at
		var turn: float = h.vessel.turn
		for who in people:
			if who.get("vessel") == h.vessel.id and who.seat == 0:
				at = who.position
				if who.body != null:
					turn = who.body.heading
		var now := Vector2(at.x, at.z)
		if h.at.is_finite():
			h.vel = h.vel.lerp(((now - h.at) / delta).limit_length(HULL_FASTEST), minf(1.0, delta * HULL_EASE))
			h.fast = h.vel.length()
		h.at = now
		h.ahead = Vector2(sin(turn), cos(turn))


## The way animal `a` that swims goes for `want` (world units a second) with the hulls about: `want` itself where none is in it.
func _round_hulls(a: Animal, spec: Dictionary, want: Vector2, delta: float) -> Vector2:
	if a.beneath > 0.0:
		a.beneath -= delta
		return want
	var at := Vector2(a.pos.x, a.pos.z)
	var pace := want.length()
	for h: Hull in _hulls:
		var d := at - h.at
		# As near as they could come together from in the time it looks ahead.
		var reach := h.keel + h.wide + a.radius + HULL_CLEAR + (pace + h.fast) * HULL_AHEAD
		if d.length_squared() > reach * reach:
			continue
		var off := h.off(at)
		var far := off.length()
		# One right over the keel, and one right in its way, goes to the side its number says: a shoal parts in two.
		var side := 1.0 if a.id % 2 == 0 else -1.0
		var out := off / far if far > 0.001 else Vector2(-h.ahead.y, h.ahead.x) * side
		var gap := far - h.wide - a.radius - HULL_CLEAR
		# Its way as the hull sees it, and how fast the two come together.
		var past := want - h.vel
		var closing := maxf(0.0, -past.dot(out))
		if gap >= closing * HULL_AHEAD:
			continue
		# How far off the middle that way leads by: far enough, and it swims on close by the hull's side.
		var across := Vector2(-past.y, past.x).normalized()
		var by := across.dot(d)
		if gap >= 0.0 and absf(by) >= h.keel * absf(h.ahead.dot(across)) + h.wide + a.radius + HULL_CLEAR:
			continue
		var near := 1.0 if gap <= 0.0 else minf(1.0, (1.0 - gap / (closing * HULL_AHEAD)) / HULL_TURN)
		# Round it on the side of its middle it would pass by.
		var along := Vector2(-out.y, out.x)
		by *= along.dot(across)
		if absf(by) > 0.05:
			side = signf(by)
		if h.vel.dot(out) > 0.0:
			pace = maxf(pace, minf(spec.speed, h.fast * HULL_DART))
		if gap < 0.0:
			var rise := minf(spec.speed, -gap * HULL_OUT)
			want += out * rise
			pace = maxf(pace, rise)
		want = (want + (out * closing + along * side * pace) * near).limit_length(pace)
	return want


## Where flyer `a` comes down on the water: its target, or the water by the side of a hull that lies there.
func _beside_hulls(a: Animal) -> Vector3:
	var p := Vector2(a.target.x, a.target.z)
	for h: Hull in _hulls:
		var off := h.off(p)
		var least := h.wide + a.radius + HULL_CLEAR
		if off.length() >= least:
			continue
		var out := off.normalized() if off.length() > 0.001 else Vector2(-h.ahead.y, h.ahead.x)
		var free := p + out * (least + 0.01 - off.length())
		if water_top(free.x, free.y) > -INF and _beside(free, a.radius):
			return Vector3(free.x, a.target.y, free.y)
	return a.target


## Whether no hull is over point `p` for a body `radius` wide.
func _beside(p: Vector2, radius: float) -> bool:
	return _hulls.all(func(h: Hull) -> bool: return h.off(p).length() >= h.wide + radius)


## Whether a leap of `a` by `by` (world units over the ground) that takes `seconds` would come over a hull.
func _over_hull(a: Animal, by: Vector2, seconds: float) -> bool:
	for h: Hull in _hulls:
		for i in 5:
			var p := Vector2(a.pos.x, a.pos.z) + (by - h.vel * seconds) * (i / 4.0)
			if h.off(p).length() < h.wide + a.radius + HULL_LEAP:
				return true
	return false
