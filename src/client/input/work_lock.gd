extends RefCounted
## The lock on the action button (the setting «Продолжать действие», `work_lock`, on by default): held and pulled down
## (TouchButton.pulled; a PC's key `work_lock`), the button stays pressed with a lock on it (LockMark) and the work it
## was at goes on by itself till the lock is opened. A tree felled, the body walks along what fell off it (the pickup
## takes it) and to the nearest tree next; ore is taken layer by layer, all that shows first, then what that laid bare;
## a bush picked, the nearest with ripe berries is next. Any other work goes on where the body stands, as under a finger
## held down (HOLD). What is next is found by WorkSearch, the way there by TapWalk, and the hands ask the server as a
## tap does, so it sees a player at work and nothing new. A bag that takes no more is emptied of what the work brought into
## the nearest chest of one's own, and the body comes back to the work. The stick leads: while it is pushed the work waits,
## then goes on from where the body is. It ends by itself, saying why: nothing left near, no tool for it, a full bag with
## no chest near, a beast near, a wound, nightfall (as a walk to a marker, MarkerWalk). `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const WorldActions := preload("res://src/shared/game/world_actions.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Phrases := preload("res://src/client/common/phrases.gd")
const Body := preload("res://src/shared/game/body.gd")
const TapWalk := preload("res://src/client/input/tap_walk.gd")
const WorkSearch := preload("res://src/client/input/work_search.gd")

const CELL := WorldData.CELL
## The works that go on to the next thing by themselves, and any other, done where the body stands.
const TREES := "trees"
const ORE := "ore"
const BERRIES := "berries"
const HOLD := "hold"
## What the button did last tells its work for this long, ms.
const JUST_MS := 4000
## How near the middle of a trunk, an ore or a bush the body comes to work it, cells, where the way lets it.
const BY_TRUNK := 2.4
const BY_ORE := 3.6
const BY_BUSH := 2.6
## How near the middle of the body comes to where it would be, out of the pit, and to where it left its work, cells.
const BY_EDGE := 1.0
const BY_WORK := 2.0
## How near a chest's middle the body comes to put things into it, cells past half its width: it stands right by it, never
## behind the wall it stands at.
const BY_CHEST := 1.5
## The body's middle over its feet, world units (as WorldActions.too_far).
const BODY_MIDDLE := Vector3(0.0, 0.5, 0.0)
## Things that fell off a tree are walked to this near (world units, inside the pickup's reach), as far from its trunk
## as this many cells.
const BY_THING := 1.1
const FELL_FAR := 16.0
## Seconds after the last blow before the body goes for what fell (the tree lies down first), and how long a thing it
## stands by may stay lying before it is left.
const FALLS := 1.1
const LEAVE_AFTER := 0.9
## The tool in the hand tells the work by what is this near the body, cells.
const BESIDE := 4.0
## Blows with nothing done before a thing is left for the next, and the seconds a way to it is looked for (an open way is
## found at once; that there is none takes a phone half a minute to find out).
const VAIN := 4
const WAY_MOST := 2.5
## The farthest chest gone to, cells, and the seconds a way to it is looked for: it is longer, and there are fewer chests
## than trees.
const CHEST_FAR := 96.0
const CHEST_WAY := 10.0
## Seconds the server is waited for as the bag is emptied.
const ANSWER := 5.0
## The work keeps this near the place the lock was shut at, cells across the ground: the body does not wander off.
const ROUND := 60.0
## Tired out, the body rests till it has this share of the most strength it can have now.
const REST_TO := 0.6
## Seconds of the button held with nothing before it to do, in HOLD, before the lock opens.
const IDLE := 2.0

var game
var search: WorkSearch
var on := false
var kind := ""
## How many trees were felled, ores dug, bushes picked since the lock was shut.
var count := 0
## The lock was shut or opened.
signal changed

## What the body is about now: {"what": "trunk", "lying", "ore", "bush", "chest", or "out" and "back" (to be somewhere: out
## of the pit, at the work again), "cell", "at" (world units)}, {} for nothing yet.
var _job := {}
## Things not reached or not done, by cell, left alone till the lock is opened.
var _skip := {}
var _vain := 0
var _wait := 0.0
var _way_time := 0.0
## Where the body stood as the lock was shut.
var _home := Vector3.ZERO
var _by := 0.0
var _idle := 0.0
var _resting := false
var _down := false
## The walk going on is the lock's own (a tap's walk is the player's), and it was tried from the tool's whole reach.
var _walking := false
var _from_afar := false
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
## The claim the lock was shut in ({} for none): trees and ore of any other claim, one's own too, are left alone.
var _claim := {}
## How many of each thing the bag held as the lock was shut: what there is more of the work brought (_brought).
var _had := {}
## The things lying by the work with no room for them in the bag (_fallen), as a set of ids.
var _over := {}
## The bag is being emptied (_carry): where the body left the work for it, why the last chest tried did not take it, the
## server was asked.
var _carrying := false
var _left_at := Vector3.ZERO
var _why_not := ""
var _asked := false
## The way walked to a chest last (TapWalk.trod) and the chest's cell: back by it, and on to it the next time.
var _trail: Array[Vector3] = []
var _trail_to := Vector3i.ZERO
var _health := 0.0
var _beasts := {}
var _light := 1.0
var _look_clock := 0.0


func _init(g) -> void:
	game = g
	search = WorkSearch.new(g)


## Whether the setting is on.
func allowed() -> bool:
	return game.settings == null or bool(game.settings.value("work_lock", true))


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
	_down = true
	_claim = _claim_at(work.cell)
	_home = game.player.position
	_carrying = false
	_over = {}
	_had = {}
	var inv = game.character.inventory
	for s in inv.slots:
		if s != null:
			_had[s[0]] = _had.get(s[0], 0) + s[1]
	if kind == ORE:
		_begin_vein(work.cell)
		_look_round()
	var walk = game.controls.tap_walk
	_health = walk._health_now()
	_beasts = walk._beasts_near()
	_light = walk._daylight()
	Vibration.play(game, "lock")
	changed.emit()
	return true


## Shuts the lock or opens it (a PC's key).
func toggle() -> void:
	if on:
		open()
	else:
		shut()


## Opens the lock: the work ends. With `text`, by itself, saying why.
func open(text := "") -> void:
	if not on:
		return
	on = false
	_leave()
	if text != "":
		game.hud.toast(text)
	Vibration.play(game, "unlock")
	changed.emit()


## The work the button is at, {"kind", "cell"}: the last tree, ore or bush the hands worked at, a moment ago; else the one
## the tool in the hand is for, close by (the button may have struck the stone beside the ore first); else whatever is
## before the body now. {} when it would only swing at the air.
func at_work() -> Dictionary:
	for work: Dictionary in game.controls.last_works:
		if Time.get_ticks_msec() - int(work.ms) > JUST_MS:
			break
		var cell := Vector3i((Vector3(work.at) / CELL).floor())
		var what := kind_of(int(work.stuff), cell)
		if what != HOLD:
			return {"kind": what, "cell": cell}
	var who = game.character
	var beside := _beside()
	if not beside.is_empty():
		return beside
	return {} if game.actions.front_kind(who) == "" else {"kind": HOLD, "cell": who.feet()}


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
	if game.character.is_dead() or game.controls.mode().on or not allowed():
		open()
		return false
	if _alarm(delta):
		return false
	if kind == HOLD:
		return _hold(delta)
	if game.controls.steered():
		_leave()
		return false
	var walk = game.controls.tap_walk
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


## Lets go of the thing worked now and of the way to it.
func _leave() -> void:
	var walk = game.controls.tap_walk
	if _walking:
		walk.stop()
	_walking = false
	_from_afar = false
	_job = {}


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
				_job = _fallen()
				if _job.is_empty() and not _over.is_empty():
					_carry()
				if not _job.is_empty() or not on:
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
	if cell == null or cell.y != _level:
		_job = _fallen()
		if not _job.is_empty():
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
	_top = _stands_at()
	_steps = {}


func _look_round() -> void:
	_looked = true
	search.look_for_ore()


## The level the body's feet are at.
func _stands_at() -> int:
	return floori(game.player.position.y / CELL + 0.01)


## The cell the body stands in: of those under it the nearest that holds it up, as at the brink of a pit its middle is over
## the pit; in the air the one under its middle.
func _foothold() -> Vector3i:
	var p: Vector3 = game.player.position / CELL
	var y := _stands_at()
	for aside in [0.0, Body.HALF_WIDTH - 0.01]:
		for s in TapWalk.STEPS:
			var c := Vector3i(floori(p.x + s.x * aside), y, floori(p.z + s.y * aside))
			if WorkSearch.floor_under(game.world, c.x, y, c.z, []) == y:
				return c
	return game.character.feet()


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


static func _middle(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL


## Whether the tree in column `col` is felled next: a standing one the axe takes, not a young one, a stump or a trunk
## lying, in no claim but the one begun in, with no cup on it.
func _tree_fits(col: Vector2i) -> bool:
	var w = game.world
	var acts = game.actions
	if w.log_col(col.x, col.y) == 0 or Growth.stump_look(w, col) >= 0 or Growth.piece_look(w, col) >= 0:
		return false
	if not acts.has_crown(col) and not Trees.SPECIES[w.trees[col]].get("dead", false):
		return false
	var cell: Vector3i = acts.trunk_cell(game.character, col)
	return _round_home(cell) and not acts.too_hard(cell, _power("axe")) and not acts.young_tree(cell) \
		and _mine(cell, "harvest") and not _hung(col)


func _bush_fits(cell: Vector3i) -> bool:
	return _round_home(cell) and game.actions.ripe(cell, Bushes.TYPES[game.world.bushes[cell]]) and _mine(cell, "harvest")


func _ore_fits(cell: Vector3i) -> bool:
	return _round_home(cell) and Tools.can_dig(_tool("pickaxe"), game.world.get_cell(cell.x, cell.y, cell.z)) and _mine(cell, "build") \
		and not game.actions.water_holds(cell)


## Whether `cell` is near enough to where the lock was shut, and not one left alone.
func _round_home(cell: Vector3i) -> bool:
	return not _skip.has(cell) and Vector2(cell.x - _home.x / CELL, cell.z - _home.z / CELL).length() <= ROUND


## Whether the bush in `cell` bears berries this season, picked already or not.
func _bears(cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[game.world.bushes[cell]]
	return b.fruit != "" and Bushes.ripe_share(b, game.clock.season) > 0.0


## The best tool of class `what` at hand: the one held, or the bag's best when the setting takes it (AutoTool).
func _tool(what: String) -> Dictionary:
	var c = game.controls
	var held: Dictionary = c.tool_record()
	var id := Tools.best_of(game.character.inventory, what) if c.auto_tool.on() else ""
	if id != "" and (held.tool != what or int(Tools.of(id).power) > int(held.power)):
		return Tools.of(id)
	return held


func _power(what: String) -> int:
	var t := _tool(what)
	return int(t.power) if t.tool == what else -1


func _claim_at(cell: Vector3i) -> Dictionary:
	var land = game.actions.territory
	return land.claim_at(cell) if land != null else {}


## Whether the player may do `action` at `cell` and it is in no claim but the one the lock was shut in: one's own garden
## is not felled by the way.
func _mine(cell: Vector3i, action: String) -> bool:
	var claim := _claim_at(cell)
	if claim.is_empty():
		return true
	var land = game.actions.territory
	return is_same(claim, _claim) and land.allowed(claim, int(game.character.id), action)


## Whether a cup for sap hangs on the trunk in column `col`.
func _hung(col: Vector2i) -> bool:
	for e: Dictionary in game.placed.things:
		if Placed.rest_of(e.item) == Placed.ON_TRUNK and absi(e.cell.x - col.x) + absi(e.cell.z - col.y) == 1:
			return true
	return false


# --- What fell off a tree, and a full bag -------------------------------------------------


## The nearest thing that fell off the tree felled last, or lies about the vein, and that the pickup takes, {} for none
## left; what of it has no room in the bag, or is too heavy for it, is known then (_over).
func _fallen() -> Dictionary:
	_over = {}
	var v: Dictionary = game.settings.values
	var inv = game.character.inventory
	var from: Vector3 = game.player.position
	var middle := Vector2i(_vein.x, _vein.z) if kind == ORE else _felled
	var far := (float(WorkSearch.VEIN) + 3.0 if kind == ORE else FELL_FAR) * CELL
	var trunk := (Vector2(middle) + Vector2(0.5, 0.5)) * CELL
	var best := {}
	var best_way := INF
	var home := WorldData.chunk_key(middle.x, middle.y)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for d: Array in game.world.drops_at(home + Vector2i(dx, dz)):
				var at: Vector3 = d[1]
				if Vector2(at.x, at.z).distance_to(trunk) > far or _skip.has(_cell_of(at)):
					continue
				var id: String = Items.get_item(d[0]).get("id", d[0])
				if d[0] == Items.SACK or WorldActions.is_body(d) or not WorldActions._wanted(inv, id, int(v.pickup)) \
						or v.pickup_skip.has(id):
					continue
				if inv.room_for(id) == 0 or not bool(v.pickup_heavy) and WorldActions._light_enough(inv, id) == 0:
					_over[id] = true
					continue
				var way := at.distance_to(from)
				if way < best_way:
					best_way = way
					best = {"what": "lying", "cell": _cell_of(at), "at": at, "id": d[0]}
	return best


static func _cell_of(at: Vector3) -> Vector3i:
	return Vector3i((at / CELL).floor())


## The bag takes no more: on to the nearest chest there is; with none left the lock opens.
func _carry() -> void:
	var begins := not _carrying
	if begins:
		_carrying = true
		_why_not = "[lock_bag_full]"
		_left_at = game.player.position
	var e := _chest()
	if e.is_empty():
		open(_why_not)
		return
	if begins:
		game.hud.toast("[lock_to_chest]")
		changed.emit()
	_asked = false
	var walk = game.controls.tap_walk
	walk.trod = [] as Array[Vector3]
	_job = {"what": "chest", "cell": e.cell, "at": Placed.center(e)}


## The nearest chest of the player's own within CHEST_FAR with room for something the work brought, {} for none.
func _chest() -> Dictionary:
	var stays := _stays()
	var inv = game.character.inventory
	var goes: Dictionary = inv.going(0, stays)
	if goes.is_empty() or stays.size() > Inventory.FAVOURITES_MAX:
		return {}
	for e: Dictionary in game.placed.stores_near(game.player.position, CHEST_FAR * CELL, game.character, true):
		if not _skip.has(e.cell) and not game.placed.strangers(game.character, e) \
				and goes.keys().any(func(id: String) -> bool: return e.items.room_for(id) > 0):
			return e
	return {}


## The ids of what stays in the bag as it is emptied: all the work did not bring, and the favourites the bag's own lock
## keeps there.
func _stays() -> Array:
	var inv = game.character.inventory
	var out: Array = game.settings.bag_liked().duplicate()
	for s in inv.slots:
		if s != null and not out.has(s[0]) and not _over.has(s[0]) and inv.count(s[0]) <= int(_had.get(s[0], 0)):
			out.append(s[0])
	return out


## What the work brought goes from the bag into the chest the body stands by and those round it, each thing to its like
## (the button «Разложить по сундукам» does the same with the whole bag).
func _empty_bag() -> void:
	_asked = true
	_by = 0.0
	var walk = game.controls.tap_walk
	_trail = walk.trod
	_trail_to = _job.cell
	game.net.request(Protocol.BAG_SPREAD, [0, _stays(), false]).then(_emptied.bind(_job.cell))


## The server's answer (`v`: what went, id -> how many, and what found no room) to _empty_bag at the chest at `cell`.
func _emptied(v: Variant, cell: Vector3i) -> void:
	if not on or _job.get("what", "") != "chest" or _job.cell != cell:
		return
	_job = {}
	if not v is Array or v[0].is_empty():
		_skip[cell] = true
		_why_not = "[lock_chests_full]"
		return
	game.hud.toast(Phrases.naming(["[put_away]", "[put_away_two]", "[put_away_and_more]"],
		v[0].keys().map(func(id: String) -> Array: return [Items.title(id), v[0][id]])))
	_carrying = false
	_over = {}
	_job = {"what": "back", "cell": _cell_of(_left_at), "at": _left_at + BODY_MIDDLE}
	changed.emit()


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
			_fallen()
			if not _over.is_empty():
				_carry()
	if job.what in ["trunk", "ore", "bush"]:
		count += 1
		changed.emit()


## The way to the chest from its end, [] where it goes down deeper than the body climbs.
func _way_back() -> Array[Vector3]:
	for i in range(1, _trail.size()):
		if _trail[i - 1].y - _trail[i].y > TapWalk.CLIMB * CELL:
			return []
	var back := _trail.duplicate()
	back.reverse()
	return back


func _near() -> bool:
	if _job.is_empty():
		return true
	if _job.what == "lying":
		var feet: Vector3 = game.player.position
		return feet.distance_to(_job.at) <= BY_THING + 0.1
	return _away() <= _reach() * CELL


## From the body's middle to the thing worked, world units.
func _away() -> float:
	return (game.player.position + BODY_MIDDLE).distance_to(_job.at)


## How near the thing worked must be to work it, cells.
func _reach() -> float:
	match _job.what:
		"trunk":
			return float(_tool("axe").reach) if _from_afar else BY_TRUNK
		"ore":
			return float(_tool("pickaxe").reach) if _from_afar else BY_ORE
		"out":
			return BY_EDGE
		"back":
			return BY_WORK
		"chest":
			return WorldActions.HAND_REACH / CELL if _from_afar else BY_CHEST + Placed.size_of(game.placed.at(_job.cell).item) * 0.5
	return float(game.controls.tool_record().reach) if _from_afar else BY_BUSH


func _go() -> void:
	_walking = true
	_way_time = 0.0
	var walk = game.controls.tap_walk
	var along: Array[Vector3] = []
	if _job.what == "back":
		along = _way_back()
	elif _job.what == "chest" and _job.cell == _trail_to:
		along = _trail
	walk.start(_job.at, BY_THING if _job.what == "lying" else _reach() * CELL, _job.cell, _arrived, true,
		kind == ORE and _job.what != "chest", _job.what in ["chest", "back"], along)


func _arrived() -> void:
	pass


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


func _work(delta: float) -> void:
	var c = game.controls
	if _job.what == "lying":
		# The pickup takes it as the body comes near (Gathering.update).
		_by += delta
		if _by > LEAVE_AFTER:
			_skip[_job.cell] = true
			_job = {}
		return
	if _job.what == "chest":
		_by += delta
		if not _asked:
			_empty_bag()
		elif _by > ANSWER:
			_emptied(null, _job.cell)
		return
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
			var inv = game.character.inventory
			if inv.room_for(fruit) == 0:
				_over = {fruit: true}
				_carry()
				return
			c._gather({"bush": cell, "at": _job.at})
	_vain = _vain + 1 if c.works == struck else 0


## Whether the hand holds a tool of class `what` for `cell`, taking it out of the bag when it does not (AutoTool).
func _takes(cell: Vector3i, what: String) -> bool:
	var c = game.controls
	if c.tool_record().tool != what:
		c.auto_tool.for_cell(cell)
	return c.tool_record().tool == what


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


## Any other work: the button counts as held while there is something before the body for the hand to do.
func _hold(delta: float) -> bool:
	if game.controls.cooldown <= 0.0:
		_idle = _idle + delta if game.actions.front_kind(game.character) == "" else 0.0
	if _idle > IDLE:
		open("[lock_nothing_left]")
		return false
	return true


## Tired out, the body stands and rests.
func _rests() -> bool:
	var v = game.character.vitals
	if _resting:
		_resting = v.stamina < v.stamina_cap() * REST_TO
	elif not v.can({TREES: "chop", ORE: "dig"}.get(kind, "gather")):
		_resting = true
		changed.emit()
	return _resting


func resting() -> bool:
	return on and _resting


## Whether what the work brought is on its way to a chest.
func carrying() -> bool:
	return on and _carrying


# --- What stops it ------------------------------------------------------------------------


## A wound, a beast come near or night falling opens the lock (the same as stops a walk to a marker). True when it did.
func _alarm(delta: float) -> bool:
	var walk = game.controls.tap_walk
	var health: float = walk._health_now()
	if health < _health - 0.01:
		open("[walk_stopped_hurt]")
		return true
	_health = health
	_look_clock -= delta
	if _look_clock > 0.0:
		return false
	_look_clock = walk.LOOK_EVERY
	var near: Dictionary = walk._beasts_near()
	for id in near:
		if not _beasts.has(id):
			open("[walk_stopped_beast]")
			return true
	_beasts = near
	var light: float = walk._daylight()
	if light < walk.DUSK and _light >= walk.DUSK:
		open("[walk_stopped_night]")
		return true
	_light = light
	return false
