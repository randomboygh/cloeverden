extends "res://src/client/input/pilot/pilot_hands.gd"
## The fifth part of the autopilot: how a thing is come by (_get). It is worked out anew each time, from what the bag and
## the chests near hold: what can be made at once is made; what lacks is made first in its turn or looked for in the world,
## all the things that lack at once, the nearest first; a tool or a station it takes comes before it.

const FirstDay := preload("res://src/client/game/first_day.gd")

## How many makings deep a thing is taken apart, and the most runs of a recipe asked for at once.
const DEEP_MOST := 7
## How far a station set down is gone back to rather than another one made, cells.
const STATION_FAR := 60.0
## What is found nearer than this is told of as at hand, world units.
const AT_HAND := 2.0

## The ids looked for in the world by the present plan, and what is not found round here: id -> till when (_leave_alone).
var _wanted := {}
## The columns the house takes with two cells round it (PilotHouse): nothing is set down there.
var _site_rect := Rect2i()
## The recipe what is asked for now is made by (_plan), "" for a thing found.
var _way_now := ""


## Works at having `n` of item `id` at hand: "have" when they are there, "busy" when a job was taken up or the look for it
## goes on, "no" when it cannot be come by now.
func _get_thing(id: String, n: int) -> String:
	id = _canon(id)
	var stock = game.workshop.stock()
	if stock.count(id) >= n:
		return "have"
	_wanted = {}
	if _plan(id, n, stock, []):
		return "busy"
	if _wanted.is_empty():
		return "no"
	return _seek(_wanted.keys())


## Looks for the nearest of `ids` and takes up the work at it; with none in sight goes into new land for them.
func _seek(ids: Array) -> String:
	ids = ids.filter(func(id: String) -> bool: return not _left_alone(id))
	if ids.is_empty():
		return "no"
	_tell("[pilot_looks_for]", ids[0])
	var job: Variant = _look(ids)
	if job == null:
		return "busy"
	if not job.is_empty():
		if job.what != "take":
			var far := _flat(job.at, _feet())
			_think("[pilot_th_found]" if far > AT_HAND else "[pilot_th_at_hand]", [job.get("item", ids[0]), far] if far > AT_HAND else [job.get("item", ids[0])])
		_take_up(job)
		return "busy"
	var to := _leg_end()
	if _legs >= LEGS or not to.is_finite():
		_legs = 0
		for id: String in ids:
			_leave_alone(id)
		return "no"
	_legs += 1
	_think("[pilot_th_none]", [ids[0]])
	_take_up({"what": "leg", "at": to, "cell": Vector3i((to / CELL).floor()), "item": ids[0], "reach": 3.0})
	return "busy"


## Takes up the first job on the way to `n` of `id`, true; false with none to do now: what is to be found in the world
## first is in _wanted then, nothing there when it cannot be come by.
func _plan(id: String, n: int, stock, trail: Array) -> bool:
	if id in trail or trail.size() > DEEP_MOST:
		return false
	var best := {}
	var best_cost := INF
	for r: Dictionary in _ways_to(id):
		var cost := _cost(r, n, stock, trail)
		if cost < best_cost:
			best = r
			best_cost = cost
	var there := not sources(id).is_empty() and not _left_alone(id)
	# What only a making away is made; what the world gives is taken from it.
	if trail.is_empty() and not best.is_empty():
		_way_now = best.id
	if not best.is_empty() and (best_cost <= 0.0 or not there):
		return _make(best, n - stock.count(id), stock, trail + [id])
	if there:
		var tool := _tool_first(id)
		if tool != "":
			_think("[pilot_th_tool]", [id, tool])
			return _plan(tool, 1, stock, trail + [id])
		_wanted[id] = true
	return false


## The recipes that make `id` and can be tried: known or of a level reached, their season on.
func _ways_to(id: String) -> Array:
	var skills = game.character.skills
	var season: int = game.workshop.season()
	sources(id)
	return _made_by.get(id, []).filter(func(r: Dictionary) -> bool:
		return not _left_alone(r.id) and Crafting.level_reached(r, skills) and Crafting.in_season(r, season))


## How much there is to bring for recipe `r`: 0 with all at hand, more the more kinds of things lack; INF when it goes round.
func _cost(r: Dictionary, n: int, stock, trail: Array) -> float:
	var cost := 0.0
	var lacks := Crafting.missing(r, stock)
	for key: String in lacks:
		var ways: Array = Crafting.items_for(key).map(_canon)
		if ways.all(func(id: String) -> bool: return id in trail or sources(id).is_empty() and _ways_to(id).is_empty()):
			return INF
		cost += 3.0 if ways.any(func(id: String) -> bool: return not sources(id).is_empty()) else 12.0
	if r.at != "" and not game.workshop.stations().has(r.at) and _station(r.at).is_empty():
		cost += 20.0
	if Crafting.lacks_tool(r, game.character.inventory) != "":
		cost += 15.0
	return cost


## Works at recipe `r` until it has given `n`.
func _make(r: Dictionary, n: int, stock, trail: Array) -> bool:
	var runs := clampi(ceili(float(n) / maxi(1, int(r.count))), 1, 20)
	var kind := Crafting.lacks_tool(r, game.character.inventory)
	if kind != "":
		var tool := _simplest_tool(kind)
		if tool != "":
			_think("[pilot_th_tool]", [_canon(r.makes), tool])
		return tool != "" and _plan(tool, 1, stock, trail)
	var lacks := false
	for key: String in Crafting.takes(r):
		var need: int = int(r.needs.get(key, r.get("any", {}).get(key.trim_prefix(Crafting.GROUP), 0))) * runs
		var have: int = Crafting.group_count(r, key.trim_prefix(Crafting.GROUP), stock) if key.begins_with(Crafting.GROUP) else stock.count(key)
		if have >= need:
			continue
		var ids: Array = Crafting.items_for(key).map(_canon)
		if not lacks:
			_think("[pilot_th_lacks]", [_canon(r.makes), ids[0], have, need])
		lacks = true
		# Of a group whatever the world gives nearest; else the first that can be made.
		var wild := ids.filter(func(id: String) -> bool: return not sources(id).is_empty() and not _left_alone(id) and _tool_first(id) == "")
		if ids.size() > 1 and not wild.is_empty():
			for id: String in wild:
				_wanted[id] = true
			continue
		for id: String in ids:
			if _plan(id, stock.count(id) + need - have, stock, trail):
				return true
	if lacks:
		return false
	if r.at != "" and not _by_station(r.at, stock, trail):
		return not _job.is_empty()
	return _start_making(r, runs)


func _start_making(r: Dictionary, runs: int) -> bool:
	var why: String = game.workshop.why_not(r)
	if why != "":
		Journal.info("game", "autopilot: %s not made: %s" % [r.id, why], true)
		_leave_alone(r.id, 60000)
		return false
	var job := {"what": "craft", "recipe": r.id, "runs": runs, "item": _canon(r.makes), "proud": Items.get_item(r.makes).get("tool", "none") != "none"}
	if game.workshop.works_alone(r):
		var e: Dictionary = game.workshop.alone_station(r)
		if e.is_empty():
			return false
		job.merge({"alone": true, "station": e.cell, "at": Placed.center(e)})
		job.runs = mini(runs, 3)
	_take_up(job)
	return true


## The station set down nearest the body that works what `id` works, {} for none within STATION_FAR.
func _station(id: String) -> Dictionary:
	return _placed_near(func(e: Dictionary) -> bool:
		return (e.item == id or id in Items.get_item(e.item).serves) and game.placed.lets(game.character, e, "chests", true), STATION_FAR)


## Whether the body stands by station `id` with its fire burning; else takes up the job that brings it nearer to that.
func _by_station(id: String, stock, trail: Array) -> bool:
	var e := _station(id)
	if e.is_empty():
		var have := _canon(id)
		_think("[pilot_th_station]", [trail[-1] if not trail.is_empty() else have, have])
		if _has(have) > 0:
			_set_down(have)
		else:
			_plan(have, 1, stock, trail)
		return false
	if not _within(Placed.center(e), BY_THING * CELL):
		_take_up({"what": "station", "at": Placed.center(e), "cell": e.cell, "item": e.item, "reach": BY_THING - 0.6})
		return false
	if Placed.is_fire(e) and not e.lit:
		return _kindle(e, stock, trail)
	return true


## Lights fire `e`, bringing fuel for it first: false, as the fire does not burn yet.
func _kindle(e: Dictionary, stock, trail: Array) -> bool:
	if _fuel_slot(e) < 0:
		_plan(_simplest_fuel(e), 2, stock, trail)
	else:
		_take_up({"what": "fire", "at": Placed.center(e), "cell": e.cell, "item": e.item})
	return false


func _fuel_slot(e: Dictionary) -> int:
	return _slot(func(id: String) -> float: return 1.0 if Items.feeds(id, e.item) and Items.fuel_time(id) > 0.0 else 0.0)


## What the world gives by hand that burns in fire `e`, "" for nothing.
func _simplest_fuel(e: Dictionary) -> String:
	for id: String in _sources:
		var s := sources(id)
		if (s.has("twigs") or s.has("bush_twigs")) and Items.feeds(id, e.item):
			return id
	return ""


## The tool to be had before the world gives `id`: "" when the hands or the bag do.
func _tool_first(id: String) -> String:
	var s := sources(id)
	var inv = game.character.inventory
	if s.has("twigs") or s.has("bush_twigs") or s.has("fruits") or s.has("plants") or s.has("mow"):
		return ""
	if s.has("dig"):
		var hardest := ""
		for m: int in s.dig:
			if _digger(m) != "-":
				return ""
			hardest = Mat.RECORDS[m].dig
		if hardest in ["pickaxe", "shovel"]:
			return _simplest_tool(hardest)
	if s.has("logs"):
		return "" if Tools.best_of(inv, "axe") != "" else _simplest_tool("axe")
	if s.has("beasts") and _weapon() == "":
		return _simplest_tool("knife")
	return ""


## The tool of class `kind` that is easiest to make: of those a recipe of the levels reached makes, the weakest.
func _simplest_tool(kind: String) -> String:
	var best := ""
	var best_rank := INF
	sources("")
	for id: String in _of_class.get(kind, []):
		var ways := _ways_to(id)
		if ways.is_empty():
			continue
		var rank: float = float(Tools.of(id).power) * 100.0 + ways[0].needs.size()
		if rank < best_rank:
			best = id
			best_rank = rank
	return best


# --- Setting things down ------------------------------------------------------------------


## Sets thing `id` of the bag down by the camp, or where the body is when there is none yet.
func _set_down(id: String) -> bool:
	if _left_alone("put " + id):
		return false
	var spot: Variant = _free_spot()
	if spot == null:
		_leave_alone("put " + id, 30000)
		_wander()
		return false
	_take_up({"what": "put", "item": id, "cell": spot, "at": _top_of(spot + Vector3i.DOWN) + Vector3(CELL, 0.0, CELL) * 0.5})
	return true


## Level dry ground for a thing two cells across, 3 to 9 cells from the camp (the body, when it is far from it): its
## north-west cell, null for none.
func _free_spot() -> Variant:
	var mid := _col()
	if _camp.is_finite() and _flat(_camp, _feet()) < 40.0 * CELL:
		mid = Vector2i(floori(_camp.x / CELL), floori(_camp.z / CELL))
	for ring in range(3, 10):
		var begin := _rng.randi() % (8 * ring)
		for i in range(0, 8 * ring, 2):
			var col := mid + WorkField.ring_col(ring, (begin + i) % (8 * ring))
			var y := _level_ground(col, 3)
			if y > 0 and not _left_alone(Vector3i(col.x, y, col.y)):
				return Vector3i(col.x, y, col.y)
	return null


## The level things stand on at the square of `n` cells whose north-west one is `col`, all of it even, dry and free; 0 for
## none such.
func _level_ground(col: Vector2i, n: int) -> int:
	var w = game.world
	var y: int = w.surface_y(col.x, col.y)
	if y < 2 or absf(y - _feet().y / CELL) > 6.0:
		return 0
	for dz in n:
		for dx in n:
			var x := col.x + dx
			var z := col.y + dz
			if _site_rect.has_point(Vector2i(x, z)) or w.surface_y(x, z) != y or w.trees.has(Vector2i(x, z)) or w.bushes.has(Vector3i(x, y, z)) or Vector2i(x, z) == _col() \
					or not Mat.is_solid(w.get_cell(x, y - 1, z)) or not game.placed.at(Vector3i(x, y, z)).is_empty():
				return 0
	# (The whole square out of the land kept round a server's start, not its corner alone.)
	var peace = game.land.peace
	if peace.keeps_any(Vector3i(col.x, y, col.y), Vector3i(col.x + n - 1, y, col.y + n - 1)):
		return 0
	return y if _may(Vector3i(col.x, y, col.y), "build") else 0


## A walk with nothing asked for: into land not seen yet.
func _wander() -> bool:
	var to := _leg_end()
	if not to.is_finite():
		_wait = 2.0
		return false
	_take_up({"what": "stroll", "at": to, "cell": Vector3i((to / CELL).floor()), "reach": 3.0})
	return true
