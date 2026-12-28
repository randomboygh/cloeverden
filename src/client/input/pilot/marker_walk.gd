extends "res://src/client/input/pilot/tap_walk.gd"
## Walking to a marker far off (backlog 2к item 8): «Идти сюда» in the window of a marker, a place
## discovered or a sign on the map makes the body walk there by itself, a leg at a time: each leg
## is a way found as TapWalk's to a point about LEG cells on along the straight line (dry ground, _aim), the next one
## looked for while the body still walks the last (_leg_ahead), and where none reaches it, the column found nearest it,
## when that brings the body MIN_GAIN cells nearer; where that is little, the way is looked for farther round first. Not a jump (decision 95): the body walks every cell,
## at the stick's full pace. It keeps out of water deeper than WADE cells and off drops deeper
## than TapWalk.DROP, and stops by itself: there (a toast), at water, a cliff or a wall it finds no
## way round (a toast of which), when a beast comes near (BEAST_NEAR), when it is hurt, and, as
## TapWalk's walk, at any touch of the stick, a walking key, a jump or a tap. Land not built yet
## ahead is waited for (WAIT_MS). Taps beyond the reach walk as TapWalk's (`far` is INF then).

const Lang := preload("res://src/shared/content/lang.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## The farthest point of one leg, in cells along the straight line to the goal.
const LEG := 32
## How near the goal the walk ends, in cells across the ground.
const ARRIVE := 1.5
## A leg that cannot reach its point walks to the column nearest it, if that is this many cells nearer.
const MIN_GAIN := 4.0
## A leg's point is moved so many cells on or back along the line, and aside, till it is dry ground.
const ALONG := [0, -5, 5, -10]
const ASIDE := [0, 6, -6, 12, -12]
## The next leg is looked for once so many points of the way are left at most, asked every AHEAD_EVERY ms.
const AHEAD := 24
const AHEAD_EVERY := 200
## Cells round the straight line's box a leg's way is looked for (round a pond, a house).
const LEG_ROOM := 14
## A beast on the ground heavier than BEAST_MASS kg coming within BEAST_NEAR cells stops the walk; the
## beasts are looked at every LOOK_EVERY seconds. Those near when the walk began (one's own dog, a horse
## led) do not.
const BEAST_NEAR := 8.0
const BEAST_MASS := 4.0
const LOOK_EVERY := 0.3
## What a beast that means to bite is at (Wildlife.Animal.state).
const ANGRY := ["hunt", "warn", "charge", "circle", "stalk", "windup", "rush", "bite", "spent"]
## Night falling (the day's light dropping under DUSK) stops a walk begun by day (the user's pick 2026-12-21); one
## begun at night goes on.
const DUSK := 0.3
## The longest wait for the land ahead to be built, ms.
const WAIT_MS := 15000
## How often the others are told that the way is still looked for, ms: before the last telling is over (Gestures.THINK.time).
const THINK_EVERY := 800

## The goal of a far walk (world units, the column's middle; its height the ground's when known), INF
## for none; what it is called and its pin (shown by the HUD's WalkPanel).
var far := Vector3.INF
var far_name := ""
var far_pin: Texture2D = null
## The walk to `far` began or stopped (WalkPanel shows itself).
signal far_changed
var _beasts := {}
var _look_clock := 0.0
var _health := 0.0
var _waited_from := 0
var _light := 1.0
## The leg walked (or looked for) ends at the far goal; the next one was looked for from its end in vain; when it is
## asked about next.
var _last_leg := false
var _no_ahead := false
var _ahead_at := 0
## When the others are told next that the way is looked for (THINK_EVERY).
var _tell_at := 0


func daylight() -> float:
	return game.clock.daylight() if game.get("clock") != null else 1.0


func health_now() -> float:
	var c = game.character
	return c.vitals.health


func walking_far() -> bool:
	return far.is_finite()


## Whether the body goes after another player (FollowWalk, the walk the game has).
func following() -> bool:
	return false


## Cells left to the far goal across the ground.
func far_left() -> float:
	if not walking_far():
		return 0.0
	return _flat(game.player.position, far) / CELL


## Whether the body can walk by itself now (not in a vessel, on a horse, in the first-person view, dead).
func can_walk() -> bool:
	return game.world != null and not game.view.first_person and game.character.vessel == 0 \
			and game.character.riding == "" and not game.character.is_dead()


## Walks to column `cell` far off, called `name` (shown with `pin`). False when it cannot walk now.
func go_to(cell: Vector2i, name: String, pin: Texture2D = null) -> bool:
	if not can_walk():
		game.hud.toast("[cant_walk_there_now]")
		return false
	stop()
	far = Vector3((cell.x + 0.5) * CELL, game.player.position.y, (cell.y + 0.5) * CELL)
	far_name = name
	far_pin = pin
	frame_goal = false
	_watch()
	if far_left() <= ARRIVE:
		_arrived()
		return true
	far_changed.emit()
	_leg()
	return true


func stop() -> void:
	var was := walking_far()
	far = Vector3.INF
	frame_goal = true
	super.stop()
	if was:
		far_changed.emit()


func move(delta: float) -> Vector2:
	if not walking_far():
		if _wide and looking():
			_think()
		return super.move(delta)
	if not can_walk():
		stop()
		return Vector2.ZERO
	if _alarmed(delta):
		return Vector2.ZERO
	if _waited_from > 0:
		# The land ahead is being built: the body waits, then looks for the way again.
		if Time.get_ticks_msec() - _waited_from > WAIT_MS:
			_give_up("[cant_get_there]")
		elif _built(goal):
			_waited_from = 0
			_find()
		else:
			_think()
		return Vector2.ZERO
	if not _search.is_empty() and not _ahead:
		_think()
	elif not _ahead and not _last_leg and not _no_ahead and _way.size() - _next <= AHEAD and Time.get_ticks_msec() >= _ahead_at:
		_leg_ahead()
	return super.move(delta)


## Notes what _alarmed goes by as the body sets out: its health, the beasts near and the light there are already.
func _watch() -> void:
	_health = health_now()
	_beasts = _beasts_minded()
	_light = daylight()
	_look_clock = 0.0


## A wound, a beast come near or night falling stops the walk, saying why. True when it did.
func _alarmed(delta: float) -> bool:
	if health_now() < _health - 0.01:
		_stop_saying("[walk_stopped_hurt]")
		return true
	_health = health_now()
	_look_clock -= delta
	if _look_clock > 0.0:
		return false
	_look_clock = LOOK_EVERY
	var near := _beasts_minded()
	for id in near:
		if not _beasts.has(id):
			_stop_saying("[walk_stopped_beast]")
			return true
	_beasts = near
	var light := daylight()
	if light < DUSK and _light >= DUSK and _minds_night():
		_stop_saying("[walk_stopped_night]")
		return true
	_light = light
	return false


## The beasts near that a far walk stops at (_alarmed), and whether nightfall stops it.
func _beasts_minded() -> Dictionary:
	return beasts_near()


func _minds_night() -> bool:
	return true


## Starts the next leg from where the body stands.
func _leg() -> void:
	_aim(game.player.position)
	_tries = 0
	_no_ahead = false
	_waited_from = 0
	if not _built(goal):
		_waited_from = Time.get_ticks_msec()
		return
	_find()


## Looks for the next leg from the end of the one the body walks, if the land there is built.
func _leg_ahead() -> void:
	_ahead_at = Time.get_ticks_msec() + AHEAD_EVERY
	if _way.is_empty():
		return
	_aim(_way[-1])
	if not _built(goal):
		_to_way_end(_leg)
		return
	_think()
	_ahead = true
	_look(_way[-1])


## Sets the goal of the leg from `p` (world units): the far goal when within a leg, else a point LEG cells on toward it.
func _aim(p: Vector3) -> void:
	var on := Vector2(far.x - p.x, far.z - p.z)
	_last_leg = on.length() <= LEG * CELL
	var to := far if _last_leg else _dry_point(p, on.normalized())
	var h: float = game.world.ground_height(to.x / CELL, to.z / CELL)
	to.y = h * CELL if h >= 0.0 else p.y
	goal = to
	_reach = (ARRIVE if _last_leg else 1.0) * CELL
	_cell = Vector3i(floori(to.x / CELL), floori(to.y / CELL) - 1, floori(to.z / CELL))
	_then = _arrived if _last_leg else _leg


## The point LEG cells from `p` the way `dir`, or the dry ground nearest it (ALONG, ASIDE): one in a lake is not come to,
## and is looked for all round it.
func _dry_point(p: Vector3, dir: Vector2) -> Vector3:
	for along: int in ALONG:
		for aside: int in ASIDE:
			var by := (dir * (LEG + along) + dir.orthogonal() * aside) * CELL
			var to := p + Vector3(by.x, 0.0, by.y)
			if not _built(to) or game.world.ground_height(to.x / CELL, to.z / CELL) >= 0.0:
				return to
	return p + Vector3(dir.x, 0.0, dir.y) * LEG * CELL


## A leg's point reached: the walk goes on (the next leg or _arrived ends it).
func _reached() -> void:
	if walking_far():
		super.stop()
	else:
		super._reached()


## A far walk goes on from the ground the body gets out to.
func _out_first() -> void:
	if not walking_far():
		super._out_first()
		return
	var cell := Vector2i(floori(far.x / CELL), floori(far.z / CELL))
	var on := go_to.bind(cell, far_name, far_pin)
	stop()
	_to_safety()
	if walking():
		_then = on


func _arrived() -> void:
	var name := far_name
	stop()
	game.hud.toast(Lang.line("[walk_arrived]", [name]) if name != "" else "[walk_arrived_here]")


## A leg's point near across the ground, whatever its height (the ground's height there is a guess
## while far).
func _near(p: Vector3) -> bool:
	if not walking_far():
		return super._near(p)
	return _flat(p, goal) <= _reach


## (A leg's way ends in the middle of a column, a hair out of reach of a point in its corner.)
func _at_end(p: Vector3) -> bool:
	return super._at_end(p) or walking_far() and _search.is_empty() and not _way.is_empty() and _next == _way.size() - 1 \
		and _flat(_way[-1], p) <= 2.0 * AT * CELL


func _room() -> int:
	return LEG_ROOM if walking_far() else super._room()


## No way to the leg's point: to the column found nearest it, when that is MIN_GAIN cells nearer; else
## the walk stops, saying what is in the way.
func _fail() -> void:
	if not walking_far():
		super._fail()
		return
	if not _search.is_empty() and _gain() >= MIN_GAIN:
		var c: Vector3i = _search.nearest
		var ends := _last_leg and _wider > 0
		_no_ahead = true
		if _ahead:
			_found(c)
			_to_way_end(_stop_short if ends else _leg)
			return
		goal = Vector3((c.x + 0.5) * CELL, _search.feet[c], (c.z + 0.5) * CELL)
		_reach = PASS * CELL
		_then = _stop_short if ends else _leg
		_last_leg = false
		_found(c)
		return
	if _ahead:
		# The body comes to the end of its way first.
		_ahead = false
		_no_ahead = true
		_search = {}
		_to_way_end(_stop_short)
		return
	_give_up(_what_blocks())


## The body walks to the end of its way as it is known, and does `then` there.
func _to_way_end(then: Callable) -> void:
	goal = _way[-1]
	_reach = PASS * CELL
	_then = then
	_last_leg = false


## How many cells nearer the leg's point the search came than where it began.
func _gain() -> float:
	var c: Vector3i = _search.nearest
	var from: Vector3i = _search.start
	return (_flat((Vector3(from) + Vector3(0.5, 0.0, 0.5)) * CELL, goal) - _flat((Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL, goal)) / CELL


## As near the far goal as the body gets: the walk ends, saying what is in the way.
func _stop_short() -> void:
	goal = far
	_give_up(_what_blocks())


## (On the way, a leg that comes a good deal nearer is walked first.)
func _widest() -> int:
	if not walking_far() or _refuge:
		return super._widest()
	return WIDER.size() if _last_leg or _gain() < MIN_GAIN * 2.0 else 0


func _stop_saying(text: String) -> void:
	stop()
	game.hud.toast(text)


## What stands in the way on the straight line to the leg's point, a toast's key: water, a drop, else a wall.
func _what_blocks() -> String:
	var p: Vector3 = game.player.position
	var dir := Vector2(goal.x - p.x, goal.z - p.z).normalized()
	for i in range(1, 8):
		var at := Vector3(floorf(p.x / CELL + dir.x * i) + 0.5, p.y / CELL, floorf(p.z / CELL + dir.y * i) + 0.5) * CELL
		var top: float = game.world.ground_height(at.x / CELL, at.z / CELL) * CELL
		if top < 0.0:
			# Open water: down to its bed, -INF where that lies deeper than is looked.
			top = _probe.ground_between(at, p.y - DROP * CELL, p.y + CLIMB * CELL)
		if top == -INF or _probe.depth_at(Vector3(at.x, top, at.z)) > WADE:
			return "[walk_stopped_water]"
		if p.y - top > DROP * CELL:
			return "[walk_stopped_cliff]"
	return "[cant_get_there]"


## Whether the walk goes into no water deeper than WADE: a far one, and one up to a thing (_dry).
func _keeps_dry() -> bool:
	return (walking_far() or _dry) and not _refuge


## Deeper water than WADE is not a column to walk into then; a body in it already swims on in it, out of it.
func _stand(here: Vector3, x: int, z: int) -> float:
	var top := super._stand(here, x, z)
	if top != -INF and _keeps_dry() and _depth(Vector3((x + 0.5) * CELL, top, (z + 0.5) * CELL)) > WADE \
			and _depth(here) <= WADE:
		return -INF
	return top


## Looks for the way anew, the figure thinking it over.
func _find() -> void:
	_think()
	super._find()


## A far walk, or a long way of the button locked, is worked out at this moment: a cloud over the player's head
## (Player.think), and over the figure the others see (Gestures.THINK, told every THINK_EVERY ms while it goes on).
func _think() -> void:
	if not walking_far() and not _wide:
		return
	game.player.think(daylight())
	var now := Time.get_ticks_msec()
	if now >= _tell_at:
		_tell_at = now + THINK_EVERY
		game.net.request(Protocol.GESTURE, [Gestures.THINK.name])


## Whether the land round point `at` (world units) is there to walk on.
func _built(at: Vector3) -> bool:
	return game.world.chunk_at(floori(at.x / CELL), floori(at.z / CELL)) != null


## The ids of the beasts on the ground heavier than BEAST_MASS within `within` cells; `angry`, only of the wild ones that
## bite and are about to (ANGRY).
func beasts_near(angry := false, within := BEAST_NEAR) -> Dictionary:
	var out := {}
	if game.wildlife == null:
		return out
	var p: Vector3 = game.player.position
	for a in game.wildlife.animals:
		if a.gone or a.aloft() or _flat(a.pos, p) > within * CELL:
			continue
		var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
		if angry and (a.owner >= 0 or not a.state in ANGRY or float(spec.get("bite", 0.0)) <= 0.0):
			continue
		if float(spec.get("mass", 0.0)) >= BEAST_MASS and not spec.get("dives", false):
			out[a.id] = true
	return out
