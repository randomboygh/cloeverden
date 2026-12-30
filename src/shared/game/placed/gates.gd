extends RefCounted
## Doors, wickets and gates shut behind the one who went through (decision 404, plan/backlog.md 2аг item 18). They open as
## ever, at a tap (Placed.swing) or walked into (Placed.walk_open). Once a person the land lets open one has crossed its line it
## is theirs to shut, and it swings to by itself when they are away from it. It waits while anybody else is near it, while a
## beast stands in the opening, and up to WAITS seconds for the animals that go with its person. One opened and not gone through
## stays open: so it is left open on purpose, by a tap once outside. A hatch is none of these.
## A rule of the session (step), not saved: a door open in a save waits for the next one through it.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")

const CELL := WorldData.CELL
## How far (cells) from the middle of it its person must be: of a wicket or a gate, and of a door in a wall (rooms are
## small); how near another one keeps it open.
const AWAY := 3.5
const AWAY_DOOR := 2.5
const NEAR := 2.0
## How far (cells) from it the animals that go with its person are waited for, and how many seconds at most.
const FOLLOWS := 14.0
const WAITS := 8.0
## How near (cells) to the middle of a cell of the opening a beast is in the way of the leaf.
const IN_WAY := 0.9

var placed
var wildlife
## Those somebody went through: key -> {e, by: the person's number, waited}.
var passed := {}
## Each person by their number: [where they were at the last step, the open door in whose cells that is ({} for none)].
var _at := {}
## A door swung since the last step: what stands open is looked up anew.
var _swung := false


func swung(_e: Dictionary) -> void:
	_swung = true


## A dog drove the flock of person number `by` through gate `e` (WildlifeDrive): it is theirs to shut, as if they had gone through.
func behind(e: Dictionary, by: int) -> void:
	if e.open:
		passed[e.key] = {"e": e, "by": by, "waited": 0.0}


func step(players: Array, seconds: float) -> void:
	var here := {}
	for who in players:
		if who.is_dead():
			continue
		var id := int(who.get("id")) if "id" in who else 0
		here[id] = who
		var was: Array = _at.get(id, [])
		if not was.is_empty() and was[0] == who.position and not _swung:
			continue
		var c := _cell(who.position)
		var e: Dictionary = _open_door(c) if was.is_empty() or _swung or _cell(was[0]) != c else was[1]
		_at[id] = [who.position, e]
		if was.is_empty():
			continue
		var through: Dictionary = e if not e.is_empty() else was[1]
		if through.get("open", false) and _across(was[0], who.position, through) and placed.lets(who, through, "doors", true):
			passed[through.key] = {"e": through, "by": id, "waited": 0.0}
	_swung = false
	if _at.size() > here.size():
		for id: int in _at.keys():
			if not here.has(id):
				_at.erase(id)
	for key: Vector3i in passed.keys():
		var p: Dictionary = passed[key]
		if not p.e.open or not is_same(placed.by_key(key, p.e.item), p.e):
			passed.erase(key)
		elif _clear(p, here, seconds):
			passed.erase(key)
			placed.shut(p.e)


## The door, wicket or gate standing open whose opening holds cell `c`, {} for none.
func _open_door(c: Vector3i) -> Dictionary:
	for e: Dictionary in placed.near(Vector2i(c.x, c.z), Vector2i(c.x, c.z)):
		if e.get("open", false) and e.cell.y == c.y and Placed.is_door(e) and not Items.get_item(e.item).get("hatch", false) \
				and _opening(e).has(c):
			return e
	return {}


## Whether door `p` (of `passed`) may swing to now: its person is away or gone, nobody else (`here`, by number) near, no
## beast in the opening nor coming after them.
func _clear(p: Dictionary, here: Dictionary, seconds: float) -> bool:
	var mid := Placed.center(p.e)
	var away := AWAY if Items.get_item(p.e.item).get("fence", false) else AWAY_DOOR
	for id: int in here:
		if here[id].position.distance_to(mid) < (away if id == p.by else NEAR) * CELL:
			return false
	p.waited += seconds
	if wildlife == null:
		return true
	var cells := _opening(p.e)
	var by = here.get(p.by)
	for a in wildlife.animals:
		var off := Vector2(a.pos.x - mid.x, a.pos.z - mid.z).length() / CELL
		if off > FOLLOWS or absf(a.pos.y - mid.y) > 2.0 * CELL:
			continue
		for c in cells:
			if Vector2(a.pos.x / CELL - c.x - 0.5, a.pos.z / CELL - c.z - 0.5).length() < IN_WAY:
				return false
		if by != null and p.waited < WAITS and a.owner == p.by and not a.stay.is_finite() and _across(a.pos, by.position, p.e):
			return false
	return true


## Whether `a` and `b` lie on the two sides of door `e`'s line.
static func _across(a: Vector3, b: Vector3, e: Dictionary) -> bool:
	var mid := Placed.center(e)
	if int(e.get("turn", 0)) % 2 == 0:
		return (a.z < mid.z) != (b.z < mid.z)
	return (a.x < mid.x) != (b.x < mid.x)


## The cells door `e` fills when shut.
func _opening(e: Dictionary) -> Array[Vector3i]:
	return placed.cells_of({"item": e.item, "cell": e.cell, "turn": e.get("turn", 0)})


static func _cell(at: Vector3) -> Vector3i:
	return Vector3i((at / CELL + Vector3(0.0, 0.01, 0.0)).floor())
