extends "res://src/client/input/work_haul.gd"
## The lock on the action button (the setting «Продолжать действие», `work_lock`, on by default): held and pulled down
## (TouchButton.pulled; a PC's key `work_lock`), the button stays pressed with a lock on it (LockMark) and the work it
## was at goes on by itself till the lock is opened. A tree felled, the body walks along what fell off it (the pickup
## takes it) and to the nearest tree next; ore is taken layer by layer, all that shows first, then what that laid bare;
## a bush picked, the nearest with ripe berries is next. Any other work of the land goes on where the body stands, as under
## a finger held down (HOLD). What is next is found by WorkSearch, the way there by TapWalk, and the hands ask the server as
## a tap does, so it sees a player at work and nothing new. A full bag is emptied into a chest (work_haul). The stick leads:
## while it is pushed the work waits, then goes on from where the body is. It ends by itself, saying why: nothing left
## near, no tool for it, a full bag with no chest near, or what work_base watches. `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const Body := preload("res://src/shared/game/body.gd")

## What the button does (WorldActions.front_kind) that goes on as under a finger held down, in HOLD: works of the land, not
## a blow, a shot, a cast of the rod, a drink, a thing set down, a boat, a beast tended.
const HOLDS := ["chop", "dig", "mow", "gather", "reap", "weed", "till", "water", "plant", "pan", "catch"]
## What the button did last tells its work for this long, ms.
const JUST_MS := 4000
## The tool in the hand tells the work by what is this near the body, cells.
const BESIDE := 4.0
## How near the middle of a trunk, an ore or a bush the body comes to work it, cells.
const BY_TRUNK := 2.4
const BY_ORE := 3.6
const BY_BUSH := 2.6
## How near the middle of the body comes to where it would be, out of the pit, and to where it left its work, cells.
const BY_EDGE := 1.0
const BY_WORK := 2.0
## How near a chest's middle the body comes to put things into it, cells past half its width: it stands right by it, never
## behind the wall it stands at.
const BY_CHEST := 1.5
## Things lying about are walked to this near (world units, inside the pickup's reach), what fell off a tree this many
## cells round its trunk, and what lies this many cells round a vein.
const BY_THING := 1.1
const FELL_FAR := 16.0
const VEIN_FAR := float(WorkSearch.VEIN) + 3.0
## Seconds after the last blow before the body goes for what fell (the tree lies down first), and how long a thing it
## stands by may stay lying before it is left.
const FALLS := 1.1
const LEAVE_AFTER := 0.9
## Blows with nothing done before a thing is left for the next, and the seconds a way to it is looked for (an open way is
## found at once; that there is none takes a phone half a minute to find out), and one to a chest and back from it: it is
## longer, and there are fewer chests than trees.
const VAIN := 4
const WAY_MOST := 2.5
const CHEST_WAY := 10.0
## Seconds of the button held with nothing before it to do, in HOLD, before the lock opens.
const IDLE := 2.0

var _vain := 0
var _wait := 0.0
var _way_time := 0.0
var _by := 0.0
var _idle := 0.0
## The button was held a frame ago: the press that shut the lock goes on, the next one opens it.
var _down := false
## The column of the tree felled last, whose things are walked along.
var _felled := Vector2i.ZERO
var _looting := false
## The vein worked: its first cell, the level dug now, the level the body stood at beside it (it must be able to climb back
## there), the ore whose digging would have shut it in the pit (tried once more at the end of its level), and whether
## the ore round the body was looked over since the last one was dug.
var _vein := Vector3i.ZERO
var _level := 0
var _top := 0
var _steps := {}
var _looked := false


## Shuts the lock on the work the button is at (at_work). False when there is none to go on with.
func shut() -> bool:
	if on or not allowed() or game.world == null or game.character.is_dead():
		return false
	_skip = {}
	var work := at_work()
	if work.is_empty():
		return false
	on = true
	kind = work.kind
	count = 0
	_job = {}
	_vain = 0
	_wait = 0.0
	_idle = 0.0
	_resting = false
	_looting = false
	_walking = false
	_down = game.controls.acts()
	_claim = _claim_at(work.cell)
	_home = game.player.position
	_begin_bag()
	if kind == ORE:
		_begin_vein(work.cell)
		_look_round()
	_watch()
	Vibration.play(game, "lock")
	changed.emit()
	return true


## Shuts the lock or opens it (a PC's key).
func toggle() -> void:
	if on:
		open()
	elif not shut() and allowed():
		game.hud.toast("[lock_no_work]")


## The work the button is at, {"kind", "cell"}: the last tree, ore or bush the thing in the hand worked at, a moment ago;
## else the one it is for, close by (the button may have struck the stone beside the ore first); else whatever work of the
## land is before the body now, as anything is where the body cannot walk by itself (on a horse, in a boat, seeing with its
## own eyes). {} when it would only swing at the air, or do what is no such work.
func at_work() -> Dictionary:
	var does: String = game.actions.front_kind(game.character)
	if does != "" and not does in HOLDS:
		return {}
	var walk = game.controls.tap_walk
	if walk.can_walk():
		for work: Dictionary in game.controls.last_works:
			if Time.get_ticks_msec() - int(work.ms) > JUST_MS or work.by != game.controls.held():
				break
			var cell := _cell_of(work.at)
			var what := kind_of(int(work.stuff), cell)
			if what != HOLD:
				return {"kind": what, "cell": cell}
		var beside := _beside()
		if not beside.is_empty():
			return beside
	return {} if does == "" else {"kind": HOLD, "cell": game.character.feet()}


## The nearest tree, ore or bush within BESIDE of the body that the tool in the hand is for, as at_work; {} for none.
func _beside() -> Dictionary:
	_home = game.player.position
	_claim = _claim_at(game.character.feet())
	var t: Dictionary = game.controls.tool_record()
	var found: Variant = null
	match t.tool:
		"axe":
			var col: Variant = search.tree(_tree_fits, BESIDE)
			if col != null:
				found = game.actions.trunk_cell(game.character, col)
		"pickaxe":
			found = search.ore_beside(BESIDE, _ore_fits)
		"hand":
			found = search.bush(_bush_fits, BESIDE)
	return {} if found == null else {"kind": {"axe": TREES, "pickaxe": ORE, "hand": BERRIES}[t.tool], "cell": found}


## The work done with a blow that struck bits of `stuff` off at `cell`.
func kind_of(stuff: int, cell: Vector3i) -> String:
	if stuff == Mat.LOG:
		return TREES
	if stuff > 0 and stuff < Mat.RECORDS.size() and Mat.RECORDS[stuff].get("role", "none") == "ore":
		return ORE
	var w = game.world
	if stuff == Mat.LEAVES and w.bushes.has(cell) and _bears(cell):
		return BERRIES
	return HOLD


## A frame of the lock (`down`: the button or its key is held): what is next of the work is done. True when the button
## counts as held (HOLD).
func step(down: bool, delta: float) -> bool:
	if down and not _down:
		# Pressed anew, the button opens it.
		open()
		game.controls.hold_off_action()
		return false
	_down = down
	var walk = game.controls.tap_walk
	if game.character.is_dead() or game.controls.mode().on or not allowed() or kind != HOLD and not walk.can_walk():
		open()
		return false
	if _alarm(delta):
		return false
	if kind == HOLD:
		return _hold(delta)
	if game.controls.steered():
		_leave()
		return false
	if _walking and not walk.walking():
		_walking = false
		if not _near():
			_not_reached()
			return false
	if _walking and _job.what != "out" and _near():
		# Near enough to work: the walk's own last steps are not waited for.
		walk.stop()
		_walking = false
	if walk.walking():
		_way_time = _way_time + delta if _walking and walk.looking() else 0.0
		if _way_time > (CHEST_WAY if _job.get("what", "") in ["chest", "back"] else WAY_MOST):
			walk.stop()
			_walking = false
			_not_reached()
		return false
	_wait -= delta
	if _wait > 0.0 or _rests():
		return false
	if _job.is_empty():
		_next()
	elif not _there():
		_done()
	elif not _near():
		_go()
	else:
		_work(delta)
	return false


# --- What is next -------------------------------------------------------------------------


## Finds the next thing to work; with none left near, opens the lock.
func _next() -> void:
	_vain = 0
	_by = 0.0
	_from_afar = false
	if _carrying:
		_carry()
		return
	match kind:
		TREES:
			if _looting:
				if _takes_up():
					return
				_looting = false
			var col: Variant = search.tree(_tree_fits)
			if col == null:
				open("[lock_no_trees]")
				return
			var cell: Vector3i = game.actions.trunk_cell(game.character, col)
			_job = {"what": "trunk", "cell": cell, "at": _middle(cell)}
		BERRIES:
			var cell: Variant = search.bush(_bush_fits)
			if cell == null:
				open("[lock_no_berries]")
				return
			_job = {"what": "bush", "cell": cell, "at": (Vector3(cell) + Vector3(0.5, 0.4, 0.5)) * CELL}
		ORE:
			_next_ore()


## What fell off the tree felled last, or lies about the vein (_fallen).
func _lying_about() -> Dictionary:
	return _fallen(Vector2i(_vein.x, _vein.z), VEIN_FAR) if kind == ORE else _fallen(_felled, FELL_FAR)


## On to what lies about, or, when the bag takes no more of it, to a chest. False with nothing left lying.
func _takes_up() -> bool:
	_job = _lying_about()
	if _job.is_empty() and not _over.is_empty():
		_carry()
	return not _job.is_empty() or not on


## The next ore of the vein, level by level; between two levels what lies about is picked up. The vein dug out, the body
## climbs out of the pit and goes to the nearest other ore that shows.
func _next_ore() -> void:
	if search.looking():
		search.step()
		return
	var cell: Variant = search.next_ore(_vein, _level, _skip, _steps)
	while cell != null and not _ore_fits(cell):
		_skip[cell] = true
		cell = search.next_ore(_vein, _level, _skip, _steps)
	if (cell == null or cell.y != _level) and _takes_up():
		return
	if cell == null:
		_job = _way_out()
		if not _job.is_empty():
			return
		cell = search.nearest_ore(_skip)
		if cell == null:
			if _looked:
				open("[lock_no_ore]")
			else:
				_look_round()
			return
		_begin_vein(cell)
	_level = cell.y
	_job = {"what": "ore", "cell": cell, "at": _middle(cell)}


func _begin_vein(cell: Vector3i) -> void:
	_vein = cell
	_level = cell.y
	_top = _foothold().y
	_steps = {}


func _look_round() -> void:
	_looked = true
	search.look_for_ore()


# --- The way out of a pit -----------------------------------------------------------------


## The level the body's feet are at.
func _stands_at() -> int:
	return floori(game.player.position.y / CELL + 0.01)


## The cell the body stands in: of those under it the nearest that holds it up, as at the brink of a pit its middle is over
## the pit; in the air (a jump) the one it comes down to.
func _foothold() -> Vector3i:
	var p: Vector3 = game.player.position / CELL
	var y := _stands_at()
	for aside in [0.0, Body.HALF_WIDTH - 0.01]:
		for s in TapWalk.STEPS:
			var c := Vector3i(floori(p.x + s.x * aside), y, floori(p.z + s.y * aside))
			if WorkSearch.floor_under(game.world, c.x, y, c.z, []) == y:
				return c
	var feet: Vector3i = game.character.feet()
	var under := WorkSearch.floor_under(game.world, feet.x, feet.y, feet.z, [])
	return Vector3i(feet.x, under, feet.z) if under >= 0 else feet


## The way up out of the pit the vein left, to the nearest place as high as the body stood before it, {} when it is there
## already or no way leads higher.
func _way_out() -> Dictionary:
	if _stands_at() >= _top:
		return {}
	var out := WorkSearch.climbs_to(game.world, _foothold(), _top, [])
	if out.y <= _stands_at() or _skip.has(out):
		return {}
	# The body's middle as it stands there (TapWalk measures from it).
	return {"what": "out", "cell": out, "at": (Vector3(out) + Vector3(0.5, 0.0, 0.5)) * CELL + BODY_MIDDLE}


## Whether the pit can still be climbed out of with ore `cell` dug through `face`, or as high as it can now, both from where
## the body stands and from where the ore is (the body goes there for what it gave): else the ore is left as a step.
func _leaves_a_way(cell: Vector3i, face: Vector3i) -> bool:
	# (The cells the server digs with this blow: of those round `cell` as many as the tool takes and can dig.)
	var gone: Array = game.actions.dig_targets(game.character, Tools.area_cells(cell, face), game.controls.tool_record())
	for from: Vector3i in [_foothold(), cell + Vector3i.UP]:
		var then := WorkSearch.climbs_to(game.world, from, _top, gone).y
		if then < _top and then < WorkSearch.climbs_to(game.world, from, _top, []).y:
			return false
	return true


# --- The work -----------------------------------------------------------------------------


## Whether the thing worked now is there still.
func _there() -> bool:
	var w = game.world
	var c: Vector3i = _job.cell
	match _job.what:
		"trunk":
			return w.trees.has(Vector2i(c.x, c.z)) and Growth.stump_look(w, Vector2i(c.x, c.z)) < 0 \
				and w.log_col(c.x, c.z) != 0
		"ore":
			return WorkSearch.is_ore(w, c)
		"bush":
			return w.bushes.has(c) and game.actions.ripe(c, Bushes.TYPES[w.bushes[c]])
		"chest":
			return not game.placed.at(c).is_empty()
		"out", "back":
			return not _near()
	return w.drops_at(WorldData.chunk_key(c.x, c.z)).any(func(d: Array) -> bool: return d[1] == _job.at)


## The thing worked is felled, dug out, picked or taken, or the body is where it was to be.
func _done() -> void:
	var job := _job
	_job = {}
	match job.what:
		"trunk":
			_felled = Vector2i(job.cell.x, job.cell.z)
			_looting = true
			_wait = FALLS
		"ore":
			search.dug_out(job.cell)
			_looked = false
			_lying_about()
			if not _over.is_empty():
				_carry()
	if job.what in ["trunk", "ore", "bush"]:
		count += 1
		changed.emit()


## Whether the body is near enough to the thing worked.
func _near() -> bool:
	if _job.is_empty():
		return true
	var feet: Vector3 = game.player.position
	if _job.what == "lying":
		return feet.distance_to(_job.at) <= BY_THING + 0.1
	return (feet + BODY_MIDDLE).distance_to(_job.at) <= _reach() * CELL


## How near the thing worked must be to work it, cells.
func _reach() -> float:
	match _job.what:
		"trunk":
			return BY_TRUNK
		"ore":
			return float(_tool("pickaxe").reach) if _from_afar else BY_ORE
		"out":
			return BY_EDGE
		"back":
			return BY_WORK
		"chest":
			return WorldActions.HAND_REACH / CELL if _from_afar else BY_CHEST + Placed.size_of(game.placed.at(_job.cell).item) * 0.5
	return BY_BUSH


func _go() -> void:
	_walking = true
	_way_time = 0.0
	var walk = game.controls.tap_walk
	var along: Array[Vector3] = []
	if _job.what == "back":
		along = _way_back()
	elif _job.what == "chest" and _job.cell == _trail_to:
		along = _trail
	walk.start(_job.at, BY_THING if _job.what == "lying" else _reach() * CELL, _job.cell, Callable(), true,
		kind == ORE and _job.what != "chest", _job.what in ["chest", "back"], along)


## No way as near as the work is best done: ore is dug, and a chest filled, from the whole reach then; with none there
## either the thing is left alone. With no way back to the work, it is over.
func _not_reached() -> void:
	if not _from_afar and _job.what in ["ore", "chest"]:
		_from_afar = true
		return
	if _job.what == "back":
		open("[cant_get_there]")
		return
	if _job.what == "chest":
		_why_not = "[lock_no_way_to_chest]"
	_skip[_job.cell] = true
	_job = {}


## A frame by the thing worked: a blow at it once the hands are free.
func _work(delta: float) -> void:
	match _job.what:
		"chest":
			_empty_bag(delta)
			return
		"lying":
			# The pickup takes it as the body comes near (Gathering.update).
			_by += delta
			if _by > LEAVE_AFTER:
				_skip[_job.cell] = true
				_job = {}
			return
	var c = game.controls
	if c.cooldown > 0.0:
		return
	var cell: Vector3i = _job.cell
	if _vain >= VAIN:
		_skip[cell] = true
		_job = {}
		return
	var struck: int = c.works
	match _job.what:
		"trunk":
			if not _takes(cell, "axe"):
				open("[lock_no_axe]")
				return
			c.dig_at(cell, Vector3i.UP)
		"ore":
			if not _takes(cell, "pickaxe"):
				open("[lock_no_pickaxe]")
				return
			var face := _face(cell)
			if not _leaves_a_way(cell, face):
				(_skip if _steps.has(cell) else _steps)[cell] = true
				_job = {}
				return
			c.dig_at(cell, face)
		"bush":
			if not Tools.can_gather(c.tool_record()):
				open("[lock_no_hands]")
				return
			var fruit: String = Bushes.TYPES[game.world.bushes[cell]].fruit
			if _takes_no_more(fruit):
				_over = {fruit: true}
				_carry()
				return
			c._gather({"bush": cell, "at": _job.at})
	_vain = _vain + 1 if c.works == struck else 0


## The face of ore `cell` to strike: the one across which the tool takes the most ore with it (Tools.area_cells).
func _face(cell: Vector3i) -> Vector3i:
	var w = game.world
	var area: int = int(game.controls.tool_record().area)
	var best := Vector3i.UP
	var best_n := -1
	for normal in [Vector3i.UP, Vector3i(1, 0, 0), Vector3i(0, 0, 1)]:
		var n := 0
		for c in Tools.area_cells(cell, normal).slice(0, area):
			n += int(WorkSearch.is_ore(w, c))
		if n > best_n:
			best_n = n
			best = normal
	return best


## Any other work: the button counts as held while there is something of the land before the body for the hand to do.
func _hold(delta: float) -> bool:
	if game.controls.cooldown > 0.0:
		return true
	if _rests():
		return false
	var works: bool = game.actions.front_kind(game.character) in HOLDS
	_idle = 0.0 if works else _idle + delta
	if _idle > IDLE:
		open("[lock_nothing_left]")
	return works and on
