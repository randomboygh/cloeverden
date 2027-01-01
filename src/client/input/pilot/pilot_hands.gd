extends "res://src/client/input/pilot/pilot_look.gd"
## The fourth part of the autopilot: the work itself. A job (PilotBase._job) is brought to its end a frame at a time (_run):
## the body comes up to the thing, takes the tool for it and works as long as something comes of it.


## How near its middle the hands work a thing, cells: a trunk, a bush, a plant, the ground, a thing set down; a beast, world
## units (less than a fist reaches, Tools.blow_reach). (The walk comes a little nearer than asked, TapWalk.NEAR: to the cells two off a
## trunk, whose own stand too close to a thick one.)
const BY_TRUNK := 3.0
const BY_BUSH := 2.6
const BY_PLANT := 2.4
const BY_GROUND := 3.0
const BY_THING := 4.0
const BY_DROP := 2.2
const BY_BEAST := 1.0
## Blows that change nothing before a thing is left alone.
const VAIN := 4
## Places in a row that do not take a thing before it is kept in the bag for a while.
const NO_PUTS := 5
## The longest a beast is run after, seconds; a thing made is waited for so long.
const HUNT_MOST := 26.0
const MAKE_MOST := 150.0
## Seconds a tree takes to fall before what lies of it is picked up, and how long things lying about are looked for.
const FALLS := 1.2
const LITTER_MS := 14000
const LITTER_FAR := 7.0
## How far round a hole the ground is looked at for the level it lies at, cells.
const RIM := 5

## Blows in a row that came to nothing, and the count of works before the last (Controls.works).
var _vain := 0
var _works_were := 0
var _no_put := 0
## Till when what lies about here is picked up (Time.get_ticks_msec).
var _litter_until := 0
## The runs of work a request asked for: the reply, null till it comes.
var _reply: Variant = null
var _asked := false


## Takes up job `job` and tells what it is.
func _take_up(job: Dictionary) -> void:
	_job = job
	_spent = 0.0
	_vain = 0
	_asked = false
	_reply = null
	_works_were = game.controls.works
	var say := {"take": "[pilot_picks]", "tree": "[pilot_gathers]", "bush": "[pilot_gathers]", "mow": "[pilot_gathers]",
		"fell": "[pilot_fells]", "dig": "[pilot_digs]", "hunt": "[pilot_hunts]", "put": "[pilot_sets]", "craft": "[pilot_makes]",
		"cook": "[pilot_waits_for]", "fire": "[pilot_fire]", "leg": "[pilot_explores]", "stroll": "[pilot_strolls]", "station": "[pilot_goes]",
		"stow": "[pilot_stows]", "climb": "[pilot_climbs]", "drink": "[pilot_drinks]", "home": "[pilot_home]", "build": "[pilot_builds]", "sack": "[pilot_sack]"}
	_tell(say.get(job.what, ""), job.get("item", ""))
	if job.what != "craft":
		_shuts_bag(job.what != "stow")
	if job.what != "leg":
		_legs = 0
	Journal.info("game", "autopilot: %s %s at %s" % [job.what, job.get("item", ""), job.get("cell", "")], true)


## A frame of the job.
func _run(delta: float) -> void:
	match _job.what:
		"take":
			_run_take(delta)
		"tree", "bush":
			_run_gather(delta)
		"mow":
			_run_mow(delta)
		"fell":
			_run_fell(delta)
		"dig":
			_run_dig(delta)
		"hunt":
			_run_hunt(delta)
		"put":
			_run_put(delta)
		"craft":
			_run_craft()
		"cook":
			_run_cook(delta)
		"fire":
			_run_fire(delta)
		"stow":
			_run_stow(delta)
		"climb":
			_run_climb()
		"leg", "stroll", "home", "station", "sack":
			if _go(_job.at, _job.get("reach", 2.0) * CELL, _job.cell, delta):
				_done()


## Whether the hands are free for the next blow, and whether the last ones changed anything: after VAIN of them that did
## not, the job is given up.
func _ready_to_strike() -> bool:
	if game.controls.cooldown > 0.0:
		return false
	_vain = 0 if game.controls.works != _works_were else _vain + 1
	_works_were = game.controls.works
	if _vain > VAIN:
		_give_up("nothing comes of it, held %s" % game.controls.held())
		return false
	return true


func _run_take(delta: float) -> void:
	var key := WorldData.chunk_key(_job.cell.x, _job.cell.z)
	var lies := -1
	var drops: Array = game.world.drops_at(key)
	for i in drops.size():
		if drops[i][1].distance_to(_job.at) < CELL * 0.5:
			lies = i
			break
	if lies < 0:
		# Picked up by the way (Gathering.update).
		_done(0.05)
	elif _go(_job.at + HANDS_UP, BY_DROP * CELL, _job.cell, delta) and _ready_to_strike():
		# What is not picked up by itself (heavy things) is taken by hand.
		game.controls.use_thing({"drop": [key, lies], "at": _job.at})
		_wait = 0.3


func _run_gather(delta: float) -> void:
	var tree: bool = _job.what == "tree"
	if not _go(_job.at, (BY_TRUNK if tree else BY_BUSH) * CELL, _job.cell, delta):
		return
	_face(_job.at)
	if not _able("gather") or not _ready_to_strike():
		return
	if tree and (not _trees().has(_job.col) or _twigs_on(_job.col) <= 0) \
			or not tree and (not _bushes().has(_job.cell) or not game.actions.ripe(_job.cell, Bushes.TYPES[game.world.bushes[_job.cell]]) \
			and game.actions.twigs_left(_job.cell, Bushes.TYPES[game.world.bushes[_job.cell]]) <= 0):
		_litter_until = Time.get_ticks_msec() + LITTER_MS
		_done()
		return
	_hold("")
	game.controls.use_thing({"tree": _job.col, "at": _job.at} if tree else {"bush": _job.cell, "at": _job.at})


func _run_mow(delta: float) -> void:
	if not _go(_job.at, BY_PLANT * CELL, _job.cell, delta):
		return
	_face(_job.at)
	if not game.actions.can_mow(_job.cell, Tools.HAND):
		_litter_until = Time.get_ticks_msec() + LITTER_MS
		_done(0.1)
	elif _able("gather") and _ready_to_strike():
		_hold("")
		game.controls.dig_at(_job.cell, Vector3i.UP)


func _run_fell(delta: float) -> void:
	if not _go(_job.at, BY_TRUNK * CELL, _job.cell, delta):
		return
	_face(_job.at)
	if game.world.log_col(_job.col.x, _job.col.y) == 0 or not _trees().has(_job.col) or not game.actions.has_crown(_job.col):
		_litter_until = Time.get_ticks_msec() + LITTER_MS
		_leave_alone(_job.cell)
		_done(FALLS)
	elif _able("chop") and _ready_to_strike():
		_hold(Tools.best_of(game.character.inventory, "axe"))
		game.controls.dig_at(game.actions.trunk_cell(game.character, _job.col), Vector3i.UP)


func _run_dig(delta: float) -> void:
	if not _go(_job.at, BY_GROUND * CELL, _job.cell, delta):
		return
	var c := Vector3i(_job.cell.x, game.world.surface_y(_job.cell.x, _job.cell.z) - 1, _job.cell.z)
	var feet := _col()
	if c.y < _job.to.y or c.y < 1:
		_litter_until = Time.get_ticks_msec() + LITTER_MS
		_done(0.3)
		return
	if feet == Vector2i(c.x, c.z):
		# Not the ground it stands on: a step aside first.
		var aside := _leg_end_near(2)
		_job.asides = int(_job.get("asides", 0)) + 1
		if _job.asides > 3:
			_give_up("no way off it")
			_no_ways = 2
		elif aside.is_finite():
			_walk().start(aside + HANDS_UP, 0.6 * CELL, Vector3i((aside / CELL).floor()), Callable(), true, false, false)
			_wait = 0.8
		else:
			_give_up("no place beside")
		return
	c = _dug_first(c)
	if c.y < 0:
		_give_up("no way out of the pit would be left")
		return
	_face(_top_of(c))
	var m: int = game.world.get_cell(c.x, c.y, c.z)
	var with := _digger(m)
	if with == "-" or game.actions.water_holds(c):
		_give_up("the tools do not dig it")
	elif _able("dig") and _ready_to_strike():
		_hold(with)
		game.controls.dig_at(c, Vector3i.UP)


## The level a body stands at round column `col`, out of any pit there: the middle one of those of a ring round it.
func _rim(col: Vector2i) -> int:
	var levels := []
	for i in range(0, 8 * RIM, 2):
		var c := col + WorkField.ring_col(RIM, i)
		levels.append(game.world.surface_y(c.x, c.y))
	levels.sort()
	return levels[levels.size() / 2]


## How high a body standing in cell `from` climbs with the cells `gone` dug out, level `top` at the most.
func _climbs_to(from: Vector3i, top: int, gone: Array) -> int:
	return WorkSearch.climbs_to(game.world, from, top, gone).y


## The cell the body stands in.
func _stands_in() -> Vector3i:
	var at := Vector3i(_col().x, floori(_feet().y / CELL + 0.01), _col().y)
	# On a slope it stands within the cell of the ground: over it then.
	return at + Vector3i.UP if Mat.is_solid(game.world.get_cell(at.x, at.y, at.z)) else at


## The cell to dig for coming down to `c`: itself, or first a step beside it for the way out; its y is -1 for none.
func _dug_first(c: Vector3i) -> Vector3i:
	var top := _rim(Vector2i(c.x, c.z))
	# On a hillside no way may lead up to that level from the first.
	top = mini(top, _climbs_to(c + Vector3i.UP, top, []))
	if _climbs_to(c, top, [c]) >= top and _climbs_to(_stands_in(), top, [c]) >= top:
		return c
	for s in WorkSearch.SIDES:
		if s.y != 0:
			continue
		var y: int = game.world.surface_y(c.x + s.x, c.z + s.z) - 1
		var n := Vector3i(c.x + s.x, y, c.z + s.z)
		if y > c.y and game.world.is_natural(n.x, y, n.z) and not _trees().has(Vector2i(n.x, n.z)) and Vector2i(n.x, n.z) != _col() \
				and _digger(game.world.get_cell(n.x, y, n.z)) != "-" and _climbs_to(n, top, [n]) >= top:
			return n
	return Vector3i(c.x, -1, c.z)


## Takes up the way out of a pit; the one taken last having led nowhere, a step is cut whatever way there seems to be.
func _climb_up() -> void:
	var at := _stands_in()
	_take_up({"what": "climb", "cell": at, "cuts": Time.get_ticks_msec() < _climbed_until and at.y <= _climbed_from})
	_climbed_from = at.y
	_climbed_until = Time.get_ticks_msec() + 30000


## Where the way out of a pit goes on from cell `at`: [the side cell to stand in next (rank 0) or the one to cut, its rank],
## y -1 for none. A step a cell high not tried yet comes first, then a wall, then a step the body did not get up (the slopes
## round it made it too steep): dug away, the pit is wider by it. Of a wall higher than the hands reach a niche is cut, and
## from there its roof. `tried`: cell -> blows given to it, [cell] -> a walk to it has been begun.
func _way_up(at: Vector3i, tried: Dictionary) -> Array:
	var w = game.world
	var best := [Vector3i(0, -1, 0), 100]
	var roof: int = w.surface_y(at.x, at.z) - 1
	if roof > at.y + 1:
		var over := at + Vector3i(0, 2, 0)
		return [over, 1] if _cuts(over, tried) else best
	for s in WorkSearch.SIDES:
		var col := Vector2i(at.x + s.x, at.z + s.z)
		if s.y != 0 or _trees().has(col) or not Mat.is_solid(w.get_cell(col.x, at.y, col.y)):
			continue
		var step := Vector3i(col.x, at.y + 1, col.y)
		var c := Vector3i(col.x, w.surface_y(col.x, col.y) - 1, col.y)
		var rank: int = c.y - at.y + 1
		if c.y - at.y >= HANDS_REACH:
			c.y = at.y + 2 if Mat.is_solid(w.get_cell(col.x, at.y + 2, col.y)) else at.y + 1 if Mat.is_solid(w.get_cell(col.x, at.y + 1, col.y)) else at.y
		if c.y == at.y:
			rank = 50 if tried.has([step]) else 0
			c = step if rank == 0 else c
		if rank < best[1] and (rank == 0 or _cuts(c, tried)):
			best = [c, rank]
	return best


## Whether the hands cut ground cell `c`, not struck in vain too often.
func _cuts(c: Vector3i, tried: Dictionary) -> bool:
	return tried.get(c, 0) < CUTS and game.world.is_natural(c.x, c.y, c.z) and _digger(game.world.get_cell(c.x, c.y, c.z)) != "-"


## The cell of a wide pit's floor nearest `at` with a side to go up or to cut; one at random near by with none.
func _wall_foot(at: Vector3i, tried: Dictionary) -> Vector3i:
	for ring in range(1, PIT_WIDE + 1):
		for i in 8 * ring:
			var col := Vector2i(at.x, at.z) + WorkField.ring_col(ring, i)
			var c := Vector3i(col.x, game.world.surface_y(col.x, col.y), col.y)
			if absi(c.y - at.y) <= 1 and not tried.has([c]) and _way_up(c, tried)[0].y >= 0:
				return c
	return at + Vector3i(_rng.randi_range(-2, 2), 0, _rng.randi_range(-2, 2))


## How many cells off a wall to cut is looked for on a wide pit's floor.
const PIT_WIDE := 5
## How many cells over the feet a wall is cut out of a pit, and how many blows are given to one cell of it at the most.
const HANDS_REACH := 3
const CUTS := 40
## The level the last way out was begun from, and till when it counts as the last (Time.get_ticks_msec).
var _climbed_from := 0
var _climbed_until := 0


## Out of a pit with no way up: a step is cut into the side that is lowest, and the body goes up it, till a way leads out.
func _run_climb() -> void:
	var w = game.world
	var at := _stands_in()
	# (At the foot of a slope the body jumps from where its feet are.)
	at.y = mini(at.y, roundi(_feet().y / CELL))
	var top := _rim(_col())
	if at.y >= top or not _job.cuts and _climbs_to(at, top, []) >= top or _spent > 40.0:
		_no_ways = 0
		_done()
		return
	if game.controls.cooldown > 0.0 or _walk().walking():
		return
	var tried: Dictionary = _job.get_or_add("tried", {})
	var found := _way_up(at, tried)
	var best: Vector3i = found[0]
	if best.y < 0:
		# Across a wide pit to the foot of a wall the hands reach.
		var foot := _wall_foot(at, tried)
		tried[[foot]] = 1
		_walk().start(_top_of(foot + Vector3i.DOWN) + HANDS_UP, 0.5 * CELL, foot, Callable(), true, false, false)
	elif found[1] == 0:
		tried[[best]] = 1
		_walk().start(_top_of(best + Vector3i.DOWN) + HANDS_UP, 0.5 * CELL, best, Callable(), true, false, false)
	elif _able("dig"):
		tried[best] = int(tried.get(best, 0)) + 1
		_face(_top_of(best))
		_hold(_digger(w.get_cell(best.x, best.y, best.z)))
		game.controls.dig_at(best, Vector3i.DOWN if best.x == at.x and best.z == at.z else Vector3i.UP)


## Dry ground `far` cells off to stand on, Vector3.INF for none.
func _leg_end_near(far: int) -> Vector3:
	var begin := _rng.randi() % 8
	for i in 8:
		var step: Vector2i = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1),
			Vector2i(1, -1)][(begin + i) % 8]
		var col := _col() + step * far
		var y: int = game.world.surface_y(col.x, col.y)
		if y > 1 and absf(y - _feet().y / CELL) <= 1.5 and game.world.get_cell(col.x, y - 1, col.y) != Mat.WATER and not _trees().has(col):
			return _top_of(Vector3i(col.x, y - 1, col.y))
	return Vector3.INF


func _run_hunt(delta: float) -> void:
	var a = game.wildlife.by_id(_job.id)
	if a == null or a.gone:
		_litter_until = Time.get_ticks_msec() + LITTER_MS
		_done()
		return
	if _spent > HUNT_MOST or a.aloft():
		_give_up("it got away")
		return
	if _flat(a.pos, _feet()) > BY_BEAST:
		var walk = game.controls.tap_walk
		if not _walking or not walk.walking() or _flat(_job.at, a.pos) > 1.5 * CELL and _walked > 0.4:
			_job.at = a.pos
			_walking = true
			_walked = 0.0
			walk.start(a.pos, BY_BEAST * 0.8, Vector3i((a.pos / CELL).floor()), Callable(), true, false, false)
		_walked += delta
		return
	_stop_walk()
	_face(a.pos)
	_hold(_weapon())
	if game.controls.cooldown <= 0.0 and _able("swing"):
		game.controls.act_in_front()


func _run_put(delta: float) -> void:
	if not _go(_job.at, 3.0 * CELL, _job.cell, delta):
		return
	if not _asked:
		_asked = true
		_face(_job.at)
		game.land.expect_post(_job.item)
		game.net.request(Protocol.PROP_PUT_AT, [_job.item, _job.cell, game.props.view_turn()]).then(func(v: Variant) -> void: _reply = v)
		_wait = 0.5
	elif _reply is bool and _reply:
		if not _camp.is_finite():
			_camp = _job.at
		_no_put = 0
		_glad()
		_done(0.8)
	else:
		_no_put += 1
		if _no_put >= NO_PUTS:
			# No place here takes it: it is asked again later.
			_no_put = 0
			_leave_alone("put " + _job.item, 120000)
		_give_up("it cannot be set down there")


## Where the camp is, INF before anything stands there.
var _camp := Vector3.INF


func _queue() -> Array:
	var queue = game.workshop.queue
	return queue.jobs


func _run_craft() -> void:
	_stop_walk()
	if not _job.has("shown"):
		# The recipe looked at first, then its button pressed.
		_job.shown = true
		_opens_craft(_job.recipe)
		return
	_opens_bag_on()
	var queue: Array = _queue()
	if not _asked:
		_asked = true
		_think("[pilot_th_all]", [_job.item])
		if _bag_mine:
			_bag_window().craft.show_pressed()
		game.net.request(Protocol.CRAFT, [_job.recipe, _job.runs]).then(func(v: Variant) -> void: _reply = v)
		_wait = 0.3
	elif _reply is int and _reply <= 0 or _spent > MAKE_MOST:
		if _spent > MAKE_MOST:
			game.net.request(Protocol.CRAFT_CANCEL_ALL, [])
		_leave_alone(_job.recipe, 60000)
		_give_up("it is not made")
	elif _reply is int and queue.is_empty():
		if _job.get("alone", false):
			_take_up({"what": "cook", "cell": _job.station, "at": _job.at, "item": _job.item})
			return
		_think("[pilot_th_done]", [_job.item])
		if _job.get("proud", false):
			_glad()
		_done(0.5)


## A small sign of joy at a thing done, now and then.
func _glad() -> void:
	if _rng.randf() < 0.5:
		_gesture(["clap", "yes", "whistle"][_rng.randi() % 3])


func _gesture(id: String) -> void:
	game.player.set_gesture(id)
	game.net.request(Protocol.GESTURE, [id])


## Waits by the fire for what is on it and takes it off.
func _run_cook(delta: float) -> void:
	if not _go(_job.at, BY_THING * CELL, _job.cell, delta):
		return
	var e: Dictionary = game.placed.at(_job.cell)
	if e.is_empty() or not e.has("items") or e.items == null or _spent > MAKE_MOST:
		_give_up("the station is gone")
		return
	var slots: Array = e.items.slots
	var busy := false
	for i in slots.size():
		if slots[i] is Array:
			if _canon(slots[i][0]) == _job.item:
				game.net.request(Protocol.BAG_MOVE, [e.key, i, null])
				_wait = 0.4
				return
			busy = true
	if not busy:
		_glad()
		_done(0.4)
	elif _job.has("sits"):
		_wait = 0.5
	else:
		_job.sits = true
		_face(_job.at)
		_gesture("sit")
		if Placed.is_fire(e) and not e.lit:
			game.net.request(Protocol.PROP_FIRE, [e.key, true])


func _run_fire(delta: float) -> void:
	if not _go(_job.at, BY_THING * CELL, _job.cell, delta):
		return
	_face(_job.at)
	if not _asked:
		_asked = true
		game.net.request(Protocol.PROP_FIRE, [game.placed.at(_job.cell).get("key", _job.cell), true]).then(func(v: Variant) -> void: _reply = v)
		_wait = 0.6
	elif _reply is bool and _reply:
		_done(0.5)
	else:
		_give_up("the fire is not fed")


func _run_stow(delta: float) -> void:
	if not _go(_job.at, BY_THING * CELL, _job.cell, delta):
		return
	if not _job.has("shown"):
		# The chest looked into under the bag, and what goes into it seen going.
		_job.shown = true
		var e: Dictionary = game.placed.at(_job.cell)
		if _opens_bag("bag") and not e.is_empty() and e.get("items") != null:
			_bag_window().show_chest(e)
		return
	if not _asked:
		_asked = true
		game.net.request(Protocol.BAG_SPREAD, [0, _job.stays, false]).then(func(v: Variant) -> void: _reply = v)
		_wait = 0.6
	elif _reply is Array and not _reply[0].is_empty():
		_done(0.6)
	else:
		_give_up("the chest is full")
