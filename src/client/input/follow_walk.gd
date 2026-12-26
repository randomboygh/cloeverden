extends "res://src/client/input/marker_walk.gd"
## Following another player (the user's pick 2026-12-25): «Идти следом» on their card (PersonCard, the setting
## `follow_player`) makes the body go after them by itself, in their own steps: where they went is noted (`_trail`) and
## walked after them, so round a house and over a bridge as they did, and the way to that trail is found as TapWalk's. The
## body stands while they are within KEEP cells, sets out once they are AWAY and slows down as it comes up. It stops as a
## walk to a marker does (the stick, a jump, a tap, a wound, a cross on the HUD's WalkPanel), at a beast that means to bite,
## and when they are out of sight for LOST seconds or there is no way to them (over deep water, up a cliff): none found
## FAILS times in a row, or no headway for VAIN seconds. Nightfall does not stop it, nor a herd they pass: they lead. The
## server sees a body walking as by the stick.

## The body stands this near them, in cells across the ground (LEVEL up or down), and sets out when they are this far;
## between the two it walks slower, no slower than SLOWEST of its pace.
const KEEP := 2.5
const AWAY := 4.0
const LEVEL := 2.0
const SLOWEST := 0.35
## Their trail has a point this often, in cells, and TRAIL of them at most (then the last TRAIL_LEFT); one farther than STRIDE
## from the last is a leap over a gap or a step not seen: the trail begins anew there.
const STEP := 1.0
const TRAIL := 400
const TRAIL_LEFT := 200
const STRIDE := 3.0
## Seconds they may be out of sight, how many times in a row no way to them is found, the seconds between, and the seconds
## it is looked for in all (that there is none takes a phone far longer to find out than a computer).
const LOST := 5.0
const FAILS := 4
const AGAIN := 2.5
const VAIN := 20.0
## The body gone this far (cells) is getting on: the tries and the seconds are counted anew from there.
const ON := 4.0

## The number of the player followed (Others.people), 0 for none; their name is `far_name`.
var leader := 0
## Where they went (world units, the feet), the last point nearest them, and which point is in a column.
var _trail: Array[Vector3] = []
var _trail_at := {}
## They are over water or a gap: the ground they come to next begins the trail anew.
var _gap := false
## The way found was put to the trail (_join), and grows with it: each step of theirs is one more point of it.
var _joined := false
var _grows := false
var _seen_at := Vector3.INF
var _unseen := 0.0
var _fails := 0
var _wait := 0.0
var _vain := 0.0
var _on_from := Vector3.INF


func following() -> bool:
	return leader != 0


## Following, the body is at it while it stands by them too: the stick, a jump and a tap end it.
func walking() -> bool:
	return following() or super.walking()


## Goes after player `id`, called `name`. False when it cannot walk now or does not see them.
func follow(id: int, name: String) -> bool:
	if not can_walk():
		game.hud.toast("[cant_walk_there_now]")
		return false
	var at: Vector3 = game.others.position_of(id) if game.others != null else Vector3.INF
	if not at.is_finite():
		return false
	stop()
	leader = id
	far_name = name
	far_pin = null
	frame_goal = false
	_gap = false
	_seen_at = at
	_unseen = 0.0
	_fails = 0
	_wait = 0.0
	_vain = 0.0
	_on_from = game.player.position
	_watch()
	far_changed.emit()
	return true


func stop() -> void:
	var was := following()
	leader = 0
	_trail = []
	_trail_at = {}
	_joined = false
	_grows = false
	super.stop()
	if was:
		far_changed.emit()


func move(delta: float) -> Vector2:
	if not following():
		return super.move(delta)
	if not can_walk():
		stop()
		return Vector2.ZERO
	if _alarmed(delta):
		return Vector2.ZERO
	var at: Vector3 = game.others.position_of(leader)
	if at.is_finite():
		_unseen = 0.0
		_seen_at = at
		_note(at)
	elif not goal.is_finite():
		# (Walking, the body comes to where they were seen last first.)
		_unseen += delta
		if _unseen >= LOST:
			_stop_saying(Lang.f("[follow_lost]", [far_name]))
			return Vector2.ZERO
	var p: Vector3 = game.player.position
	var off := _flat(p, _seen_at) / CELL
	var behind := off > AWAY or absf(p.y - _seen_at.y) > LEVEL * CELL
	_vain = _vain + delta if behind else 0.0
	if _flat(p, _on_from) > ON * CELL:
		_on_from = p
		_vain = 0.0
		_tries = 0
		_fails = 0
	if _vain > VAIN:
		goal = _seen_at
		_stop_saying(_what_blocks())
		return Vector2.ZERO
	if not goal.is_finite():
		_wait -= delta
		if _wait <= 0.0 and behind:
			_set_after()
		return Vector2.ZERO
	goal = _seen_at
	var dir := super.move(delta)
	if following() and goal.is_finite() and _search.is_empty() and not _way.is_empty():
		if not _joined:
			_join()
		elif _next == _way.size() - 1 and _flat(_way[_next], p) < PASS * CELL and _flat(_way[_next], goal) > AWAY * CELL:
			# The end of their trail on this side of a gap.
			_fail()
			return Vector2.ZERO
	return dir * clampf((off - KEEP) / (AWAY - KEEP), SLOWEST, 1.0)


## Sets out after them.
func _set_after() -> void:
	goal = _seen_at
	_reach = KEEP * CELL
	_then = Callable()
	_tries = 0
	_find()


## The way is looked for to them or to the nearest of their trail; from its end, only to them.
func _find() -> void:
	if following():
		_along = []
		_along_at = {}
		if _trail_at.get(_column(game.player.position), -1) != _trail.size() - 1:
			_along = _trail
			_along_at = _trail_at
		_joined = false
		_grows = false
	super._find()


## Notes where they are, `at` (world units): the next point of their trail, once they are STEP from the last.
func _note(at: Vector3) -> void:
	if not _trail.is_empty() and _flat(_trail[-1], at) < STEP * CELL:
		return
	if _probe == null:
		_probe = Body.new()
	_probe.world = game.world
	var top: float = _probe.ground_between(at, at.y - DROP * CELL, at.y + STEP_UP * CELL)
	if top == -INF or _probe.depth_at(Vector3(at.x, top, at.z)) > WADE:
		_gap = true
		return
	var point := Vector3(at.x, top, at.z)
	if _gap or not _trail.is_empty() and _flat(_trail[-1], point) > STRIDE * CELL:
		_gap = false
		_grows = false
		_begin_trail([])
	var column := _column(point)
	var been: int = _trail_at.get(column, _trail.size())
	if been < _trail.size() - 2:
		_cut_loop(been)
		return
	if _trail.size() >= TRAIL:
		_begin_trail(_trail.slice(-TRAIL_LEFT))
	_trail_at[column] = _trail.size()
	_trail.append(point)
	if _grows:
		_lengthen(point)


## They came back to where they were, the point `been` of their trail: what lies between is not walked after them.
func _cut_loop(been: int) -> void:
	var there := _trail[been]
	_begin_trail(_trail.slice(0, been + 1))
	var on := _way.find(there, _next) if _grows else -1
	if on >= 0:
		_way.resize(on + 1)
		_straight = mini(_straight, on)
		_tried = {}
	elif goal.is_finite():
		_find()


func _begin_trail(points: Array[Vector3]) -> void:
	_trail = points
	_trail_at = {}
	for i in points.size():
		_trail_at[_column(points[i])] = i


## The way found goes on by the trail, from its point nearest the way's end, if it is there.
func _join() -> void:
	_joined = true
	var from := -1
	var best := STRIDE * CELL
	for i in range(_trail.size() - 1, -1, -1):
		var d := _trail[i].distance_to(_way[-1])
		if d < best:
			best = d
			from = i
	_grows = from >= 0
	for i in range(from + 1, _trail.size()) if _grows else []:
		_lengthen(_trail[i])


## One more point of the way. (What is left is told by its points, TapWalk.move: longer by one, it is not stuck for that.)
func _lengthen(point: Vector3) -> void:
	_way.append(point)
	_best += POINT


## They are come up with: the body stands, and goes on as they do.
func _reached() -> void:
	if not following():
		super._reached()
		return
	_fails = 0
	_halt()


## The body stands, and follows on.
func _halt() -> void:
	super.stop()
	frame_goal = false
	_joined = false
	_grows = false


## No way to them: it is looked for again a little later, FAILS times.
func _fail() -> void:
	if not following():
		super._fail()
		return
	_fails += 1
	if _fails >= FAILS:
		_stop_saying(_what_blocks())
		return
	_halt()
	_wait = AGAIN


func _near(p: Vector3) -> bool:
	if not following():
		return super._near(p)
	return _flat(p, goal) <= KEEP * CELL and absf(p.y - goal.y) <= LEVEL * CELL


func _room() -> int:
	return LEG_ROOM if following() else super._room()


## Their steps are gone after on foot: deeper water than WADE is no column to stand in here either.
func _stand_new(here: Vector3, x: int, z: int) -> float:
	var top := super._stand_new(here, x, z)
	if top != -INF and following() and _probe.depth_at(Vector3((x + 0.5) * CELL, top, (z + 0.5) * CELL)) > WADE:
		return -INF
	return top


func _beasts_minded() -> Dictionary:
	return beasts_near(following())


func _minds_night() -> bool:
	return not following()
