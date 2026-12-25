extends "res://src/client/input/work_field.gd"
## The lock on the action button (the setting «Продолжать действие», `work_lock`, on by default): held and pulled down
## (TouchButton.pulled; a PC's key `work_lock`), the button stays pressed with a lock on it (LockMark) and the work it
## was at goes on by itself till the lock is opened. A tree felled, the body walks along what fell off it (the pickup
## takes it) and to the nearest tree next; ore is taken layer by layer, all that shows first, then what that laid bare;
## a bush picked, the nearest with ripe berries is next. Any other work of the land goes on where the body stands, as under
## a finger held down (HOLD). What is next is found by WorkSearch, the way there by TapWalk, and the hands ask the server as
## a tap does, so it sees a player at work and nothing new. A full bag is emptied into a chest (work_haul). The stick leads:
## while it is pushed the work waits, then goes on from where the body is. It ends by itself, saying why: nothing left
## near, no tool for it, a full bag with no chest near, or what work_base watches. `game` is the Main node.

## What the button does (WorldActions.front_kind) that goes on as under a finger held down, in HOLD: works of the land, not
## a blow, a shot, a cast of the rod, a drink, a thing set down, a boat, a beast tended.
const HOLDS := ["chop", "dig", "mow", "gather", "reap", "weed", "till", "water", "plant", "pan", "catch"]
## What the button did last tells its work for this long, ms.
const JUST_MS := 4000
## The tool in the hand tells the work by what is this near the body, cells.
const BESIDE := 4.0
## How near the middle of a trunk, an ore, a bush or a cell of ground the body comes to work it, cells.
const BY_TRUNK := 2.4
const BY_ORE := 3.6
const BY_BUSH := 2.6
const BY_GROUND := 3.0
## How near the middle of the body comes to where it would be, out of the pit, and to where it left its work, cells.
const BY_EDGE := 1.0
const BY_WORK := 2.0
## How near a chest's middle the body comes to put things into it, cells past half its width: it stands right by it, never
## behind the wall it stands at.
const BY_CHEST := 1.5
## Things lying about are walked to this near (world units, inside the pickup's reach), and what fell off a tree this many
## cells round its trunk.
const BY_THING := 1.1
const FELL_FAR := 16.0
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
## The walk begun last came to where it was to (the body may have dropped a step from there since).
var _came := false
var _by := 0.0
var _idle := 0.0
## The button was held a frame ago: the press that shut the lock goes on, the next one opens it.
var _down := false
## The column of the tree felled last is walked along for what fell off it.
var _looting := false
## The work the button was found to be at during this press (offers), {} for none: a quarry is laid where that was.
var _offer := {}


## Shuts the lock on the work the button is at (at_work). False when there is none to go on with.
func shut() -> bool:
	if on or not allowed() or game.world == null or game.character.is_dead():
		return false
	_skip = {}
	var work := at_work()
	if work.is_empty():
		return false
	if work.kind == QUARRY and _offer.get("kind", "") == QUARRY:
		# The one the finger saw round it as it pulled the lock down.
		work = _offer
		_begin_quarry(work.cell)
	# A walk to a marker or after a player ends where the work begins.
	var walk = game.controls.tap_walk
	walk.stop()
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
	match kind:
		ORE:
			_begin_vein(work.cell)
			_look_round()
		PLANTS:
			_begin_plants(work.plant)
		FISH:
			_begin_fishing()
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


## Whether there is work for the lock to go on with while the button is held (LockMark asks); the quarry begun where that
## was found is the one the lock takes.
func offers() -> bool:
	_skip = {}
	_offer = at_work()
	return not _offer.is_empty()


## The button was let go: what was found for that press is forgotten.
func let_go() -> void:
	_offer = {}


## The edge of the ground dug (WorkDig.rim) to be marked: of the quarry the lock digs, or of the one it would, while the
## finger pulls it down. [] for none.
func marks() -> Array:
	var button = game.hud.action_button
	var digs: bool = kind == QUARRY if on else _offer.get("kind", "") == QUARRY and button.pull > 0.0
	return rim if digs else []


## The work the button is at, {"kind", "cell"}: what the thing in the hand worked at a moment ago, a tree, ore or a bush
## before the ground they stand in; ore close by before the stone beside it, struck first; with nothing worked yet, what
## that thing is for, close by, or lies before the body; else whatever work of the land is before it now, as anything is
## where the body cannot walk by itself (on a horse, in a boat, seeing with its own eyes). {} when it would only swing at
## the air, or do what is no such work.
func at_work() -> Dictionary:
	var does: String = game.actions.front_kind(game.character)
	if does == "fish" and _goes_on(FISH) and _can_fish():
		return {"kind": FISH, "cell": game.character.feet()}
	if does != "" and not does in HOLDS or does == "pan" and not _goes_on(FISH):
		return {}
	var walk = game.controls.tap_walk
	if walk.can_walk():
		_home = game.player.position
		_claim = _claim_at(game.character.feet())
		var work := _struck()
		if work.is_empty() or work.kind == QUARRY and game.controls.tool_record().tool == "pickaxe":
			var beside := _beside()
			if not beside.is_empty():
				return beside
		if work.is_empty():
			work = _before(does)
		if not work.is_empty() and (work.kind != QUARRY or _begin_quarry(work.cell)):
			return work
	return {} if does == "" else {"kind": HOLD, "cell": game.character.feet()}


## What the thing in the hand worked at last, JUST_MS ago at the most, as at_work; {} for none that goes on by itself.
func _struck() -> Dictionary:
	var ground := {}
	for work: Dictionary in game.controls.last_works:
		if Time.get_ticks_msec() - int(work.ms) > JUST_MS or work.by != game.controls.held():
			break
		var cell := _cell_of(work.at)
		# (What is dug out is told of by its middle, what is cut on the ground by the top of it.)
		var what := kind_of(int(work.stuff), cell, absf(fposmod(work.at.y / CELL, 1.0) - 0.5) < 0.1)
		if what == QUARRY:
			if ground.is_empty():
				ground = {"kind": what, "cell": cell}
		elif what != HOLD:
			return {"kind": what, "cell": cell}
		else:
			var under := cell + Vector3i.DOWN
			var cut := _cut_there(under, _grew(under)) if int(work.stuff) in [Mat.GRASS, Mat.LEAVES] else {}
			if not cut.is_empty():
				return cut
	return ground


## The plant gathered on ground `cell`, `grew` what was on it, as at_work; {} for none that goes on by itself.
func _cut_there(cell: Vector3i, grew: Array) -> Dictionary:
	var plant := _plant_of(cell, grew) if _goes_on(PLANTS) and Tools.mows(game.controls.tool_record()) else ""
	return {} if plant == "" else {"kind": PLANTS, "cell": cell, "plant": plant}


## The nearest tree, ore or bush within BESIDE of the body that the tool in the hand is for, as at_work; {} for none.
func _beside() -> Dictionary:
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


## The ground the button would dig or the plant it would cut now (`does`, WorldActions.front_kind), as at_work; {} for
## anything else.
func _before(does: String) -> Dictionary:
	if not does in ["dig", "mow"]:
		return {}
	var ahead: Dictionary = game.actions.front_choice(game.character)
	if ahead.has("mow") and not ahead.mow.is_empty():
		var top: Vector3i = ahead.mow[0]
		if game.actions.snow_gathered(top, game.controls.tool_record()) != "":
			return {}
		return _cut_there(top, Grass.plants_on(game.world, top.x, top.y, top.z))
	if not ahead.has("dig"):
		return {}
	var cell: Vector3i = ahead.dig[0]
	var what := kind_of(game.world.get_cell(cell.x, cell.y, cell.z), cell, true)
	return {"kind": what, "cell": cell} if what != HOLD else {}


## The work done with a blow that struck bits of `stuff` off at `cell` (`dug`: dug it out).
func kind_of(stuff: int, cell: Vector3i, dug := false) -> String:
	if stuff == Mat.LOG:
		return TREES
	if stuff > 0 and stuff < Mat.RECORDS.size() and Mat.RECORDS[stuff].get("role", "none") == "ore":
		return ORE
	var w = game.world
	if stuff == Mat.LEAVES and w.bushes.has(cell) and _bears(cell):
		return BERRIES
	# (What the ground is made of has marks strewn over it, a bed those of its own.)
	if dug and _goes_on(QUARRY) and not Mat.RECORDS[stuff].marks in ["none", "bed"]:
		return QUARRY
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
	if game.character.is_dead() or game.controls.mode().on or not allowed() or walk.following() \
			or kind != HOLD and not _goes_on(kind) or not kind in [HOLD, FISH] and not walk.can_walk():
		open()
		return false
	if _alarm(delta):
		return false
	if kind == HOLD:
		return _hold(delta)
	if game.controls.steered():
		_leave()
		return false
	_look_ahead()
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
		_next(delta)
	elif not _there():
		_done()
	elif not _near():
		_go()
	else:
		_work(delta)
	return false


# --- What is next -------------------------------------------------------------------------


## Finds the next thing to work; with none left near, opens the lock.
func _next(delta: float) -> void:
	_vain = 0
	_by = 0.0
	_from_afar = false
	if _carrying:
		_carry()
		return
	match kind:
		TREES:
			if _looting:
				# (A seed of its kind the bag has goes in while the body stands by the stump, one that fell off it after that.)
				_job = _seed_by(_litter, true)
				if not _job.is_empty() or _takes_up():
					return
				_looting = false
				_job = _seed_by(_litter)
				if not _job.is_empty():
					return
			var col: Variant = search.tree(_tree_fits)
			if col == null:
				open("[lock_no_trees]")
				return
			var cell: Vector3i = game.actions.trunk_cell(game.character, col)
			_felled = game.world.trees[col]
			_job = {"what": "trunk", "cell": cell, "at": _middle(cell)}
		BERRIES:
			var cell: Variant = search.bush(_bush_fits)
			if cell == null:
				open("[lock_no_berries]")
				return
			_job = {"what": "bush", "cell": cell, "at": (Vector3(cell) + Vector3(0.5, 0.4, 0.5)) * CELL}
		ORE:
			_next_ore()
		QUARRY:
			_next_ground()
		PLANTS:
			_next_plant()
		FISH:
			_fish(delta)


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
		"ground":
			return _stands(w.get_cell(c.x, c.y, c.z))
		"bush":
			return w.bushes.has(c) and game.actions.ripe(c, Bushes.TYPES[w.bushes[c]])
		"plant":
			return _grows(c)
		"seed":
			var inv = game.character.inventory
			return inv.count(_job.item) > 0 and game.actions.can_sow(Items.get_item(_job.item), c)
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
			_litter = Vector2i(job.cell.x, job.cell.z)
			_litter_far = FELL_FAR
			_looting = true
			_sown = false
			_wait = FALLS
		"seed":
			_sown = true
		"ore", "ground":
			if job.what == "ore":
				search.dug_out(job.cell)
				_looked = false
			_lying_about()
			if not _over.is_empty():
				_carry()
	if job.what in ["trunk", "ore", "bush", "ground", "plant"]:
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
		"ground":
			return float(game.controls.tool_record().reach) if _from_afar else BY_GROUND
		"plant":
			return BY_PLANT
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
	_came = false
	walk.start(_job.at, BY_THING if _job.what == "lying" else _reach() * CELL, _job.cell, _on_came, true,
		kind in [ORE, QUARRY] and _job.what != "chest", _job.what in ["chest", "back"], along)


func _on_came() -> void:
	_came = true


## No way as near as the work is best done: ore and ground are dug, and a chest filled, from the whole reach then; with
## none there either the thing is left alone. With no way back to the work, it is over.
func _not_reached() -> void:
	if not _from_afar and _job.what in ["ore", "ground", "chest"]:
		_from_afar = true
		if _job.what == "ground" and not _came:
			_afar = mini(_afar, _job.cell.y)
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
			_dig(cell, _face(cell))
		"ground":
			if not _digs(cell):
				open("[lock_no_pickaxe]" if _with == "pickaxe" else "[lock_no_shovel]")
				return
			_dig(cell, _bare_side(cell))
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
		"plant":
			if not Tools.mows(c.tool_record()):
				open("[lock_no_hands]")
				return
			c.dig_at(cell, Vector3i.UP)
		"seed":
			_plant_seed()
	_vain = _vain + 1 if c.works == struck else 0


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
